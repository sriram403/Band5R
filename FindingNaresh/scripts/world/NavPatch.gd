class_name NavPatch
extends RefCounted

## One local navigation patch (GAME code; adoption part A, notes/adopt/adopt_spec.md §5 + its §12 amendments).
## The coast watchtower's keeper routes on it (CoastWatch.spawn), the test walk helpers and NavBench use the same
## code (no copy in test code).
##
## Parse ONCE per patch lifetime (R17): the static bodies on layer 1 whose origin is near the patch (the engine's own
## parser, as NavBench proved), a copy of the map-wide height map cut to the patch, and the scatter tile shapes (tree
## trunks, rocks) whose place lies in the patch grown by 2 m: each shape's place = its tile body's transform composed
## with the shape owner's transform (F1; a tile body sits at the world origin, so its origin says nothing). Loose
## items (boxes, shells) are never in it (Q4).
## Bake per PROFILE on demand (two sizes: the player 0.45 m, the keeper 0.40 m), each on its OWN navigation map.
## A map is READY only once the engine says it changed (NavigationServer3D.map_changed for that map) AND a probe
## query then answers from the patch: no query ever runs before that (A6: "query before first map synchronization"
## errors). free_all() frees every map and region RID (A6: no RID leaks at exit).
##
## Plants (core/Plant.gd): nav_no_trees (the scatter shapes skipped), nav_query_early (the probe queries before the
## map changed), nav_leak (free_all frees nothing).

const CELL := 0.2
const CELL_H := 0.05              ## (idea test 1: 0.1 floored the 0.35 m climb to 0.3, with an engine warning)
const CLIMB := 0.35
const SLOPE := 40.0
const HEIGHT := 2.6
const PLAYER_R := 0.45            ## the player's body is 0.34: 0.11 m spare (the bench's 0.40 left 0.06 and grazed)
const KEEPER_R := 0.40            ## the keeper's body (Creature.BODY_R) is 0.30
const SCATTER_TILE := 500.0       ## LevelScatter's tile size (its _tile())

var centre := Vector3.ZERO
var half := 26.0
var patch := AABB()
var src: NavigationMeshSourceGeometryData3D = null
var parse_ms := 0.0
var faces := 0
var static_bodies := 0
var scatter: Array = []           ## every scatter shape put in: {"tile", "kind", "pos", "r", "top"}
var profiles := {}                ## name -> {"radius", "navmesh", "map", "region", "bake_ms", "changed", "ready", "t0"}
var _probe := Vector3.ZERO
var _cb: Callable


## Parse round `c` (half-size `h`): static bodies near it, the terrain cut, the scatter shapes. ~20-40 ms.
static func make(root: Node, c: Vector3, h: float) -> NavPatch:
	var np := NavPatch.new()
	np.centre = c
	np.half = h
	np._parse(root)
	np._cb = np._on_map_changed
	NavigationServer3D.map_changed.connect(np._cb)
	return np


func _parse(root: Node) -> void:
	var t0 := Time.get_ticks_usec()
	var lo := INF
	var hi := -INF
	var n := int(ceil(half))
	for i in n + 1:
		for j in n + 1:
			var g := Landscape.ground(centre.x - half + i * 2.0, centre.z - half + j * 2.0)
			lo = minf(lo, g)
			hi = maxf(hi, g)
	# from 2 m under the lowest ground to 6 m over the highest (the watchtower's deck, 16 m up, stays out)
	patch = AABB(Vector3(centre.x - half, lo - 2.0, centre.z - half), Vector3(half * 2.0, hi - lo + 8.0, half * 2.0))
	_probe = Vector3(centre.x, Landscape.ground(centre.x, centre.z), centre.z)
	src = NavigationMeshSourceGeometryData3D.new()
	var nm := _navmesh(PLAYER_R)          # (the parse reads only the parse settings, the same for every profile)
	var grp := "nav_patch_src"
	var near := patch.grow(20.0)
	var bodies: Array[Node] = []
	var tiles: Array[StaticBody3D] = []
	var want_tiles := _tile_names()
	var terrain_cs: CollisionShape3D = null
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		for ch in nd.get_children():
			stack.append(ch)
		if nd is CollisionShape3D and String(nd.name) == "TerrainCollision":
			terrain_cs = nd
		elif nd is StaticBody3D:
			var sb := nd as StaticBody3D
			var nmn := String(sb.name)
			if want_tiles.has(nmn):
				tiles.append(sb)
			elif nmn != "Terrain" and (sb.collision_layer & 1) != 0 and near.has_point(sb.global_position) \
					and not nmn.begins_with("Tile") and not nmn.begins_with("Undergrowth"):
				bodies.append(sb)
	for b in bodies:
		b.add_to_group(grp)
	var cut: StaticBody3D = null
	if terrain_cs != null:
		cut = _terrain_cut(terrain_cs)
		root.add_child(cut)
		cut.add_to_group(grp)
	nm.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_EXPLICIT
	nm.geometry_source_group_name = grp
	NavigationServer3D.parse_source_geometry_data(nm, src, root)
	for b in bodies:
		b.remove_from_group(grp)
	if cut != null:
		root.remove_child(cut)        # gone before the next physics step
		cut.free()
	static_bodies = bodies.size()
	if not Plant.on("nav_no_trees"):
		_add_scatter(tiles)
	parse_ms = (Time.get_ticks_usec() - t0) / 1000.0
	faces = src.get_vertices().size() / 9
	var kinds := {}
	for s in scatter:
		kinds[s["kind"]] = int(kinds.get(s["kind"], 0)) + 1
	print("[nav] patch parsed round (%.1f, %.1f): %d static bodies + terrain cut %s + scatter %s (tiles %s); %d faces, %.1f ms" % [
		centre.x, centre.z, static_bodies, "yes" if terrain_cs != null else "NO TERRAIN", str(kinds),
		str(want_tiles.keys()), faces, parse_ms])


## The scatter tiles (LevelScatter: "Tile<n>", 500 m each) the patch (grown by 2 m) overlaps.
func _tile_names() -> Dictionary:
	var out := {}
	var nn := int(ceil(Landscape.EXTENT / SCATTER_TILE))
	var hh := Landscape.EXTENT * 0.5
	for x in [patch.position.x - 2.0, patch.end.x + 2.0]:
		for z in [patch.position.z - 2.0, patch.end.z + 2.0]:
			var t := clampi(int((z + hh) / SCATTER_TILE), 0, nn - 1) * nn + clampi(int((x + hh) / SCATTER_TILE), 0, nn - 1)
			out["Tile%d" % t] = true
	return out


## Each scatter shape (cylinder trunk, sphere rock) on the tiles whose place lies in the patch grown by 2 m: its real
## geometry (a mesh of the same size at the same transform), so the bake erodes it by the profile's radius like any
## other piece and a low rock stays climbable as the capsule rides it (LevelScatter's note).
func _add_scatter(tiles: Array[StaticBody3D]) -> void:
	var box := patch.grow(2.0)
	for sb in tiles:
		for owner_id in sb.get_shape_owners():
			var oxf: Transform3D = sb.global_transform * sb.shape_owner_get_transform(owner_id)
			var o := oxf.origin
			if o.x < box.position.x or o.x > box.end.x or o.z < box.position.z or o.z > box.end.z:
				continue
			for k in sb.shape_owner_get_shape_count(owner_id):
				var sh := sb.shape_owner_get_shape(owner_id, k)
				var mesh: Mesh = null
				var r := 0.0
				var top := o.y
				var kind := ""
				if sh is CylinderShape3D:
					var cy := sh as CylinderShape3D
					var cm := CylinderMesh.new()
					cm.top_radius = cy.radius
					cm.bottom_radius = cy.radius
					cm.height = cy.height
					cm.radial_segments = 12
					cm.rings = 1
					mesh = cm
					r = cy.radius
					top = o.y + cy.height * 0.5
					kind = "trunk"
				elif sh is SphereShape3D:
					var sp := sh as SphereShape3D
					var smh := SphereMesh.new()
					smh.radius = sp.radius
					smh.height = sp.radius * 2.0
					smh.radial_segments = 12
					smh.rings = 6
					mesh = smh
					r = sp.radius
					top = o.y + sp.radius
					kind = "rock"
				if mesh == null:
					continue
				src.add_mesh(mesh, oxf)
				scatter.append({"tile": String(sb.name), "kind": kind, "pos": o, "r": r, "top": top})


func _navmesh(radius: float) -> NavigationMesh:
	var nm := NavigationMesh.new()
	nm.agent_radius = radius
	nm.agent_height = HEIGHT
	nm.agent_max_climb = CLIMB
	nm.agent_max_slope = SLOPE
	nm.cell_size = CELL
	nm.cell_height = CELL_H
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	nm.filter_baking_aabb = patch
	return nm


## The game's height map (one map-wide HeightMapShape3D, 5 m cells) cut to the patch: a temporary static body whose
## vertices sit exactly on the original's (idea test 1: parsing the whole one took 3.3 s, 14.8 M faces).
func _terrain_cut(cs: CollisionShape3D) -> StaticBody3D:
	var hm := cs.shape as HeightMapShape3D
	var n := hm.map_width
	var m := hm.map_depth
	var xf := cs.global_transform
	var inv := xf.affine_inverse()
	var a := inv * patch.position
	var b := inv * (patch.position + patch.size)
	var i0 := clampi(int(floor(minf(a.x, b.x) + (n - 1) * 0.5)) - 1, 0, n - 1)
	var i1 := clampi(int(ceil(maxf(a.x, b.x) + (n - 1) * 0.5)) + 1, 0, n - 1)
	var j0 := clampi(int(floor(minf(a.z, b.z) + (m - 1) * 0.5)) - 1, 0, m - 1)
	var j1 := clampi(int(ceil(maxf(a.z, b.z) + (m - 1) * 0.5)) + 1, 0, m - 1)
	var w := i1 - i0 + 1
	var d := j1 - j0 + 1
	var data := PackedFloat32Array()
	data.resize(w * d)
	var srcd := hm.map_data
	for j in d:
		for i in w:
			data[j * w + i] = srcd[(j0 + j) * n + (i0 + i)]
	var sub := HeightMapShape3D.new()
	sub.map_width = w
	sub.map_depth = d
	sub.map_data = data
	var body := StaticBody3D.new()
	body.name = "NavPatchTerrainCut"
	body.collision_layer = 1
	var c2 := CollisionShape3D.new()
	c2.shape = sub
	body.add_child(c2)
	var mid := Vector3((i0 + i1) * 0.5 - (n - 1) * 0.5, 0.0, (j0 + j1) * 0.5 - (m - 1) * 0.5)
	body.transform = Transform3D(Basis(), xf * mid)
	c2.transform = Transform3D(xf.basis, Vector3.ZERO)
	return body


## Bake one profile on its own map (once; later calls return it). Not ready until `ready(name)` says so.
func profile(name: String, radius: float) -> Dictionary:
	if profiles.has(name):
		return profiles[name]
	var nm := _navmesh(radius)
	var t0 := Time.get_ticks_usec()
	NavigationServer3D.bake_from_source_geometry_data(nm, src)
	var bake_ms := (Time.get_ticks_usec() - t0) / 1000.0
	var map := NavigationServer3D.map_create()
	NavigationServer3D.map_set_up(map, Vector3.UP)
	NavigationServer3D.map_set_cell_size(map, CELL)
	NavigationServer3D.map_set_cell_height(map, CELL_H)
	var region := NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(region, map)
	NavigationServer3D.region_set_navigation_mesh(region, nm)
	NavigationServer3D.map_set_active(map, true)
	var pr := {"radius": radius, "navmesh": nm, "map": map, "region": region, "bake_ms": bake_ms, "changed": false,
		"ready": false, "t0": Time.get_ticks_usec(), "polygons": nm.get_polygon_count(), "sync_ms": -1.0}
	profiles[name] = pr
	print("[nav] profile '%s' (radius %.2f): bake %.1f ms, %d polygons" % [name, radius, bake_ms, nm.get_polygon_count()])
	return pr


func _on_map_changed(map: RID) -> void:
	for k in profiles:
		if profiles[k]["map"] == map:
			profiles[k]["changed"] = true


## True once the profile's map has synchronized (the engine's map_changed) AND a probe query answers from the patch.
## Call it as often as you like (each physics frame while waiting); it never queries a map before it changed.
func ready(name: String) -> bool:
	if not profiles.has(name):
		return false
	var pr: Dictionary = profiles[name]
	if pr["ready"]:
		return true
	if not pr["changed"] and not Plant.on("nav_query_early"):
		return false
	var map: RID = pr["map"]
	if NavigationServer3D.map_get_closest_point(map, _probe).distance_to(_probe) > 2.0:
		return false
	pr["ready"] = true
	pr["sync_ms"] = (Time.get_ticks_usec() - int(pr["t0"])) / 1000.0
	print("[nav] profile '%s' ready in %.1f ms (map changed, probe answered)" % [name, pr["sync_ms"]])
	return true


func map_of(name: String) -> RID:
	return profiles[name]["map"] if profiles.has(name) else RID()


func navmesh_of(name: String) -> NavigationMesh:
	return profiles[name]["navmesh"] if profiles.has(name) else null


## A path on a READY profile's map, or an empty array.
func path(name: String, a: Vector3, b: Vector3) -> PackedVector3Array:
	if not ready(name):
		return PackedVector3Array()
	return NavigationServer3D.map_get_path(map_of(name), a, b, true)


func closest(name: String, w: Vector3) -> Vector3:
	if not ready(name):
		return Vector3.INF
	return NavigationServer3D.map_get_closest_point(map_of(name), w)


## Free every map and region (the keeper's reset / departure, the walk's end, the bench's end).
func free_all() -> void:
	if _cb.is_valid() and NavigationServer3D.map_changed.is_connected(_cb):
		NavigationServer3D.map_changed.disconnect(_cb)
	if Plant.on("nav_leak"):
		print("[nav] (planted nav_leak) %d profile(s) NOT freed" % profiles.size())
		profiles.clear()
		return
	var n := 0
	for k in profiles:
		NavigationServer3D.free_rid(profiles[k]["region"])
		NavigationServer3D.free_rid(profiles[k]["map"])
		n += 1
	profiles.clear()
	print("[nav] patch freed (%d profile(s): map + region each)" % n)
