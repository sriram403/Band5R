extends "res://scripts/world/LevelLayout.gd"

## Part of LevelBuilder (see LevelLayout.gd): the scatter (trees, rocks, bushes,
## reeds, wildflowers and their colliders, in distance-culled tiles) and the
## backdrop beyond the map's edge.

const SCATTER_TILE := 500.0


## Every scatter collider as numbers, for the disk cache (Landscape.cache).
var _shape_log := PackedFloat32Array()      # tile x, z, sphere?, radius, height, position
var _link_log: Array[Transform3D] = []
var _link_len := PackedFloat32Array()


var grew := Callable()           ## called after each piece put into the world and from the long loops (the loading page draws)


func _grew_now() -> void:
	if grew.is_valid():
		grew.call()


func _scatter() -> void:
	var cached := Landscape.cache_hit
	var rng := RandomNumberGenerator.new()
	rng.seed = SCATTER_SEED

	var trunks: Array[Transform3D] = []
	var pines: Array[Transform3D] = []
	var pine_cols: Array[Color] = []
	var blobs: Array[Transform3D] = []
	var blob_cols: Array[Color] = []
	var rocks: Array[Transform3D] = []
	var rock_cols: Array[Color] = []
	var bushes: Array[Transform3D] = []
	var bush_cols: Array[Color] = []
	var reeds: Array[Transform3D] = []
	var flowers: Array[Transform3D] = []
	var flower_cols: Array[Color] = []
	var tree_pts := PackedVector3Array()     # every tree, for the undergrowth between them
	var petal_palette := [Color(0.95, 0.85, 0.30), Color(0.96, 0.96, 0.92), Color(0.78, 0.45, 0.85),
		Color(0.95, 0.55, 0.30), Color(0.55, 0.70, 0.98)]

	# colliders: one static body per scatter tile, so physics queries stay local
	var colliders := Node3D.new()
	colliders.name = "TreeColliders"
	var bodies := {}

	var half := Landscape.EXTENT * 0.5 - 15.0
	# the same density as the first 1.6 km valley, whatever the world size
	var attempts := 0 if cached else int(24000.0 * pow(Landscape.EXTENT / 1600.0, 2.0))
	# Hot loop (150 000 tries at 4 km): the grid lookups are done by hand, once
	# per try for all three layers, and the coastline is only asked about near
	# the coast. Same tests, same order, same random numbers: the same forest.
	var gn := Landscape.grid_n
	var g0 := -Landscape.EXTENT * 0.5
	var g_road := Landscape.grid_road_d
	var g_river := Landscape.grid_river_d
	var g_h := Landscape.grid_h
	var coast_x0 := 1e9               # west of this, nowhere is near the beach
	for cp in Landscape.coast:
		coast_x0 = minf(coast_x0, cp.x)
	coast_x0 -= Landscape.BEACH_W + 10.0
	_clear_setup()
	var dropped := {}                # places in tree_pts whose tree is left out
	for _i in attempts:
		if _i % 2000 == 0:
			_grew_now()
		var x := rng.randf_range(-half, half)
		var z := rng.randf_range(-half, half)
		var kind := rng.randf()
		var keep := rng.randf()
		# bilinear weights on the terrain grid (Landscape._grid_sample)
		var gfx := (x - g0) / Landscape.STEP
		var gfz := (z - g0) / Landscape.STEP
		var inside := gn > 0 and not (gfx < 0.0 or gfz < 0.0 or gfx > gn - 1 or gfz > gn - 1)
		var gk := 0
		var tx := 0.0
		var tz := 0.0
		var d: float
		if inside:
			var gix := mini(int(gfx), gn - 2)
			var giz := mini(int(gfz), gn - 2)
			tx = gfx - gix
			tz = gfz - giz
			gk = giz * gn + gix
			d = lerpf(lerpf(g_road[gk], g_road[gk + 1], tx), lerpf(g_road[gk + gn], g_road[gk + gn + 1], tx), tz)
		else:
			d = Landscape.road_distance(x, z)
		if d < 9.5:
			continue
		if x >= coast_x0 and Landscape.coast_inland(x, z) < Landscape.BEACH_W + 10.0:
			continue
		var rd: float
		if inside:
			rd = lerpf(lerpf(g_river[gk], g_river[gk + 1], tx), lerpf(g_river[gk + gn], g_river[gk + gn + 1], tx), tz)
		else:
			rd = Landscape.river_distance(x, z)
		if rd < Landscape.RIVER_HALF + 4.0:
			continue
		if _in_pond(x, z, 4.0):
			# reeds grow on the lake shore instead
			if kind < 0.5 and _near_pond_shore(x, z):
				var ys := rng.randf_range(0.7, 1.3)
				reeds.append(_xf(Vector3(x, _h(x, z) + 0.5 * ys, z), rng.randf_range(0, TAU), Vector3(1, ys, 1)))
			continue
		if _in_clearing(x, z):
			# a view lane's trees were felled: where one would stand, a stump
			if kind < 0.80 and in_view_lane(x, z) and keep <= _forest(x, z):
				var sy := rng.randf_range(0.0, TAU)
				var ss := rng.randf_range(0.9, 1.4)
				trunks.append(_xf(Vector3(x, _h(x, z) + 0.15, z), sy, Vector3(ss, 0.12, ss)))
			continue
		# thin the woods right beside the road so sightlines stay open, and
		# along the river so the water reads from a distance
		if d < 26.0 and keep < 0.62:
			continue
		if rd < 30.0 and keep < 0.5:
			continue
		# Woods and meadows: a slow noise field decides which is which, so the
		# land alternates between forest belts and open flowery clearings
		# instead of one uniform carpet of trees.
		var forest := _forest(x, z)
		if keep > forest:
			if kind < 0.35 and d > 8.0:
				# meadow: a little clump of wildflowers instead of a tree
				var col: Color = petal_palette[int(kind * 100.0) % petal_palette.size()]
				for f in 5:
					var fx := x + rng.randf_range(-2.5, 2.5)
					var fz := z + rng.randf_range(-2.5, 2.5)
					var fs := rng.randf_range(0.8, 1.3)
					if Mountain.snow(fx, fz, _h(fx, fz)) < 0.3 and not _in_bessi_carpark(fx, fz) and not _in_roses_corridor(fx, fz):
						flowers.append(_xf(Vector3(fx, _h(fx, fz) + 0.18, fz), 0.0, Vector3.ONE * fs))
						flower_cols.append(col)
			continue

		var skip_cp := _in_bessi_carpark(x, z) or _in_roses_corridor(x, z)
		var y := lerpf(lerpf(g_h[gk], g_h[gk + 1], tx), lerpf(g_h[gk + gn], g_h[gk + gn + 1], tx), tz) if inside else _h(x, z)
		# left out after its random numbers are drawn: every other tree stays put
		var size := 1.0
		if not skip_cp and kind < 0.80:
			size = 0.0 if _kept_clear(x, z, false) else _edge_size(x, z, d, forest)
			if size <= 0.0:
				dropped[tree_pts.size()] = true
		elif not skip_cp:
			skip_cp = _kept_clear(x, z, true)
		if kind < 0.46:
			var s := rng.randf_range(0.85, 1.5)
			var yaw := rng.randf_range(0, TAU)
			var pcol := C_LEAF_A.lerp(C_LEAF_C, rng.randf())
			s *= size
			if not skip_cp and size > 0.0:
				trunks.append(_xf(Vector3(x, y + 1.5 * s, z), yaw, Vector3(s, s, s)))
				pines.append(_xf(Vector3(x, y + 5.4 * s, z), yaw, Vector3(s, s, s)))
				pine_cols.append(pcol)
				_tile_shape(bodies, colliders, x, z, _cylinder(0.55 * s, 6.0 * s), Vector3(x, y + 3.0, z))
			if not skip_cp:
				tree_pts.append(Vector3(x, y, z))
		elif kind < 0.80:
			var s2 := rng.randf_range(0.9, 1.7)
			var yaw2 := rng.randf_range(0, TAU)
			var bcol := C_LEAF_B.lerp(C_LEAF_A, rng.randf())
			s2 *= size
			if not skip_cp and size > 0.0:
				trunks.append(_xf(Vector3(x, y + 1.6 * s2, z), yaw2, Vector3(s2, s2, s2)))
				blobs.append(_xf(Vector3(x, y + 4.2 * s2, z), yaw2, Vector3(s2, s2 * 0.85, s2)))
				blob_cols.append(bcol)
				_tile_shape(bodies, colliders, x, z, _cylinder(0.6 * s2, 6.0 * s2), Vector3(x, y + 3.0, z))
			if not skip_cp:
				tree_pts.append(Vector3(x, y, z))
		elif kind < 0.90:
			var s3 := rng.randf_range(0.5, 2.4)
			var ryaw := rng.randf_range(0, TAU)
			var rys := rng.randf_range(0.5, 0.9)
			var rzs := rng.randf_range(0.8, 1.2)
			var rcol := C_ROCK.lightened(rng.randf_range(-0.12, 0.12))
			if not skip_cp:
				rocks.append(_xf(Vector3(x, y + s3 * 0.25, z), ryaw, Vector3(s3, s3 * rys, s3 * rzs)))
				rock_cols.append(rcol)
				# A sphere rather than a box: the capsule can ride up over the low
				# ones instead of catching on a vertical edge.
				if s3 > 0.8:
					var sph := SphereShape3D.new()
					sph.radius = s3 * 0.72
					# top of the sphere matches the top of the (squashed) rock
					_tile_shape(bodies, colliders, x, z, sph, Vector3(x, y + s3 * 0.25 + s3 * rys - sph.radius, z))
		else:
			var s4 := rng.randf_range(0.7, 1.6)
			var byaw := rng.randf_range(0, TAU)
			var bscol := C_LEAF_C.lerp(C_LEAF_B, rng.randf())
			if not skip_cp:
				bushes.append(_xf(Vector3(x, y + 0.35 * s4, z), byaw,
					Vector3(s4, s4 * 0.8, s4)))
				bush_cols.append(bscol)

	var logs: Array[Transform3D] = []
	var t_under := Time.get_ticks_msec()
	if cached:
		var c: Array = Landscape.cache["scatter"]
		var lists: Array[Array] = [trunks, pines, pine_cols, blobs, blob_cols, rocks, rock_cols, bushes, bush_cols, reeds, flowers, flower_cols, logs]
		for i in lists.size():
			lists[i].assign(c[i])
		_replay_colliders(bodies, colliders, c[13], c[14], c[15])
	else:
		_undergrowth(tree_pts, colliders, bushes, bush_cols, logs, dropped)
		var singles := _first_trees(bodies, colliders, trunks, pines, pine_cols)
		print("[World] wood edge: %d trees left out, %d single ones added" % [dropped.size(), singles])
		Landscape.cache["scatter"] = [trunks, pines, pine_cols, blobs, blob_cols, rocks, rock_cols, bushes, bush_cols,
			reeds, flowers, flower_cols, logs, _shape_log, _link_log, _link_len]
	Landscape.scatter_pines = pines
	Landscape.scatter_blobs = blobs
	print("[World] undergrowth %d ms" % (Time.get_ticks_msec() - t_under))
	GameSettings.answer_windows()      # as in LevelBuilder._lap

	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.28
	trunk_mesh.bottom_radius = 0.42
	trunk_mesh.height = 3.2
	trunk_mesh.radial_segments = 7
	trunk_mesh.rings = 1

	var pine_mesh := CylinderMesh.new()
	pine_mesh.top_radius = 0.0
	pine_mesh.bottom_radius = 2.6
	pine_mesh.height = 7.4
	pine_mesh.radial_segments = 8
	pine_mesh.rings = 1

	var blob_mesh := SphereMesh.new()
	blob_mesh.radius = 2.7
	blob_mesh.height = 5.0
	blob_mesh.radial_segments = 9
	blob_mesh.rings = 5

	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 1.0
	rock_mesh.height = 2.0
	rock_mesh.radial_segments = 6
	rock_mesh.rings = 3

	var bush_mesh := SphereMesh.new()
	bush_mesh.radius = 1.1
	bush_mesh.height = 2.0
	bush_mesh.radial_segments = 7
	bush_mesh.rings = 4

	var flower_mesh := SphereMesh.new()
	flower_mesh.radius = 0.16
	flower_mesh.height = 0.2
	flower_mesh.radial_segments = 6
	flower_mesh.rings = 2

	var reed_mesh := CylinderMesh.new()
	reed_mesh.top_radius = 0.02
	reed_mesh.bottom_radius = 0.35
	reed_mesh.height = 1.0
	reed_mesh.radial_segments = 5
	reed_mesh.rings = 1

	# Each kind is split into SCATTER_TILE tiles that are culled on their own
	# and fade out with distance: a 4 km forest in one batch drew everything,
	# everywhere, every frame.
	world.add_child(_tiled("Trunks", trunk_mesh, ToonMat.make(C_TRUNK, 0.02), trunks, [], 1500.0))
	# SnowMat: snow settles on their tops as the world whitens (puzzle #3)
	world.add_child(_tiled("Pines", pine_mesh, SnowMat.tree(Color.WHITE), pines, pine_cols, 1500.0))
	world.add_child(_tiled("Canopies", blob_mesh, SnowMat.tree(Color.WHITE), blobs, blob_cols, 1500.0))
	world.add_child(_tiled("Rocks", rock_mesh, SnowMat.make(Color.WHITE, 0.02), rocks, rock_cols, 900.0))
	world.add_child(_tiled("Bushes", bush_mesh, SnowMat.tree(Color.WHITE, 0.02), bushes, bush_cols, 700.0))
	var log_mesh := CylinderMesh.new()
	log_mesh.top_radius = 0.26
	log_mesh.bottom_radius = 0.32
	log_mesh.height = 1.0
	log_mesh.radial_segments = 7
	log_mesh.rings = 1
	world.add_child(_tiled("FallenLogs", log_mesh, ToonMat.make(Color(0.40, 0.29, 0.20), 0.02), logs, [], 600.0))
	world.add_child(_tiled("Reeds", reed_mesh, ToonMat.make(Color(0.46, 0.58, 0.28), 0.0), reeds, [], 450.0))
	world.add_child(_tiled("Wildflowers", flower_mesh, ToonMat.make(Color.WHITE, 0.0), flowers, flower_cols, 350.0, false))
	world.add_child(colliders)


# --- kept clear: every place where a side road leaves another, and the truck's
# tracks. And how the wood begins along the lane up to the windmill.

const MOUTH_R := 24.0            ## m round a side road's mouth without a tree, bush or rock
const CROSSING_R := 16.0         ## the same at the big junctions, bushes and rocks only (their woods hold the van in)
const TRACK_R := 5.0             ## m either side of a truck track's middle
var _mouths: Array[Vector2] = []
var _crossings: Array[Vector2] = []
var _tracks := PackedVector2Array()
var _track_box := Rect2()
var _strips: Array[Transform3D] = []      ## where a van goes round a jam: on the lane, -Z along it
var _woods: Array[PackedVector2Array] = []
const STRIP := Vector2(56.0, 20.0)        ## m along the lane either way, and to its left


func _clear_setup() -> void:
	_mouths.clear()
	_crossings.clear()
	_tracks.clear()
	_strips.clear()
	for k: String in GO_ROUND:
		if not network.by_name.has(TURNINGS[k][0]):
			continue                     # a gym with only its own roads
		var r := network.road(TURNINGS[k][0])
		var f := r.forward(TURNINGS[k][1])
		_strips.append(Transform3D(Basis.looking_at(Vector3(f.x, 0.0, f.z), Vector3.UP), r.point(TURNINGS[k][1])))
	_woods = [PackedVector2Array(HOME_BOW), PackedVector2Array(BOW_WOOD)]
	var big: Array[Vector2] = [J1, J2, J3, GHAT_PASS, NARESH_JN]
	for r in network.roads:
		if r.closed:
			continue
		for e in [r.start_point(), r.end_point()]:
			var p := Vector2(e.x, e.z)
			if big.any(func(q: Vector2) -> bool: return q.distance_to(p) < 30.0):
				_crossings.append(p)
			else:
				_mouths.append(p)
	if not network.by_name.has("home_lane"):
		return
	var lane := network.road("home_lane")
	var at := int(lane.nearest(LORRY_AT.x, LORRY_AT.y)["index"])
	for c in Lorry.keeps_clear(lane, at, at + LORRY_RUN):
		var s := 0.0
		while s < c.get_baked_length():
			var q := c.sample_baked(s)
			_tracks.append(Vector2(q.x, q.z))
			s += 2.0
	_track_box = Rect2(_tracks[0], Vector2.ZERO)
	for q in _tracks:
		_track_box = _track_box.expand(q)
	_track_box = _track_box.grow(TRACK_R + 3.0)


const SNOW_WALL := Vector2(-247, 1638.5)      ## the garden wall and slate at the foot of P2's drive (SnowYard)
const SNOW_WALL_R := 9.0


## `small`: a bush or a rock, which the big junctions keep away too.
func _kept_clear(x: float, z: float, small: bool) -> bool:
	if Mountain.bare(x, z):
		return true
	var p := Vector2(x, z)
	for m in _mouths:
		if absf(m.x - x) < MOUTH_R and p.distance_to(m) < MOUTH_R:
			return true
	if absf(SNOW_WALL.x - x) < SNOW_WALL_R and p.distance_to(SNOW_WALL) < SNOW_WALL_R:
		return true
	if small:
		for m in _crossings:
			if absf(m.x - x) < CROSSING_R and p.distance_to(m) < CROSSING_R:
				return true
	if x > -300.0 and x < 60.0 and z > 940.0 and z < 1340.0:
		for s in _strips:
			var q := s.basis.inverse() * Vector3(x - s.origin.x, 0.0, z - s.origin.z)
			if absf(q.z) < STRIP.x and q.x < 0.0 and q.x > -STRIP.y:
				return true
	if _track_box.has_point(p):
		for q in _tracks:
			if p.distance_squared_to(q) < TRACK_R * TRACK_R:
				return true
	return false


## The land either side of the lane from P2's home to the windmill junction.
const EDGE_LAND := Rect2(-840, 790, 520, 880)


## A wood begins with single trees and saplings and thickens over 100 to 200 m
## (the user, 2026-12-23). 0 = no tree here after all, else its size.
func _edge_size(x: float, z: float, road_d: float, forest: float) -> float:
	if not EDGE_LAND.has_point(Vector2(x, z)) or (road_d > 22.0 and _in_bow_wood(x, z)):
		return 1.0
	var in_m := minf(minf(x - EDGE_LAND.position.x, EDGE_LAND.end.x - x), minf(z - EDGE_LAND.position.y, EDGE_LAND.end.y - z))
	var w := clampf(in_m / 60.0, 0.0, 1.0)
	var deep := smoothstep(0.25, 0.95, forest)
	var off := smoothstep(18.0, 110.0, road_d)
	var h := fposmod(sin(x * 12.9898 + z * 78.233) * 43758.5453, 1.0)
	if h > lerpf(1.0, lerpf(0.4, 1.0, deep) * lerpf(0.45, 1.0, off), w):
		return 0.0
	var h2 := fposmod(h * 97.31, 1.0)
	return lerpf(1.0, lerpf(0.45, 1.0, clampf(deep * off * 0.7 + h2 * 0.5, 0.0, 1.0)), w)


## The first single trees out in the open beside that lane, and the few that
## hide the end of the track the truck leaves by. Own random numbers.
func _first_trees(bodies: Dictionary, parent: Node3D, trunks: Array[Transform3D], pines: Array[Transform3D], cols: Array[Color]) -> int:
	if not network.by_name.has("home_lane"):
		return 0
	var rng := RandomNumberGenerator.new()
	rng.seed = SCATTER_SEED + 33
	var lane := network.road("home_lane")
	var a := int(lane.nearest(LORRY_AT.x, LORRY_AT.y)["index"])
	var spots: Array[Vector3] = []       # x, z, size
	for k in 560:
		var i := rng.randi_range(a - 50, lane.point_count() - 12)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var p := lane.point(i) + lane.right(i) * side * lerpf(12.0, 110.0, pow(rng.randf(), 0.8))
		var size := rng.randf_range(0.3, 0.75) if rng.randf() < 0.75 else rng.randf_range(0.8, 1.15)
		if rng.randf() < 0.12 + 0.75 * smoothstep(0.03, 0.6, _forest(p.x, p.z)):
			spots.append(Vector3(p.x, p.z, size))
	for c in [Vector2(47, -40), Vector2(66, -14)]:
		for k in 15:
			var q := Lorry._spot_at(lane, a + LORRY_RUN, c.x + rng.randf_range(-13, 13), c.y + rng.randf_range(-11, 11))
			spots.append(Vector3(q.x, q.z, rng.randf_range(0.75, 1.3)))
	var n := 0
	for s in spots:
		if Landscape.road_distance(s.x, s.y) < 11.0 or _in_clearing(s.x, s.y) or _kept_clear(s.x, s.y, false):
			continue
		var y := _h(s.x, s.y)
		var yaw := rng.randf_range(0, TAU)
		trunks.append(_xf(Vector3(s.x, y + 1.5 * s.z, s.y), yaw, Vector3.ONE * s.z))
		pines.append(_xf(Vector3(s.x, y + 5.4 * s.z, s.y), yaw, Vector3.ONE * s.z))
		cols.append(C_LEAF_A.lerp(C_LEAF_C, rng.randf()))
		_tile_shape(bodies, parent, s.x, s.y, _cylinder(0.55 * s.z, 6.0 * s.z), Vector3(s.x, y + 3.0 * s.z, s.y))
		n += 1
	return n


## Keep the Bessi south car park and its road-loop approach clear of scattered
## trees/rocks without shifting the scatter RNG anywhere else on the map.
static func _in_bessi_carpark(x: float, z: float) -> bool:
	if x < 1790.0 or x > 1910.0 or z < 715.0 or z > 910.0:
		return false
	var p := Vector2(x, z)
	if p.distance_to(Vector2(BESSI_CARPARK.x, BESSI_CARPARK.z)) < 32.0:
		return true
	# clean driveable corridor from the SE Bessi road loop down into the car park
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(1816.0, 730.0), Vector2(1840.0, 848.0))) < 15.0


## Keep Naresh's sandy footprint corridor from Bessi's photo spot up to the
## Five Roses east steps & dune plaza clear of scattered trees/rocks without
## shifting the scatter RNG anywhere else on the 4 km map.
static func _in_roses_corridor(x: float, z: float) -> bool:
	if Plant.on("r9_corridor_blocked"):
		return false
	if x < 1705.0 or x > 1898.0 or z < 605.0 or z > 668.0:
		return false
	var p := Vector2(x, z)
	var entry := Vector2(ROSE_CENTRE.x + 31.0, ROSE_CENTRE.z + 7.2)
	if p.distance_to(Geometry2D.get_closest_point_to_segment(p, Bessi.PHOTO_SPOT, Vector2(ROSE_CENTRE.x, ROSE_CENTRE.z))) < 12.0:
		return true
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, Bessi.PHOTO_SPOT, entry)) < 12.0


## Woods a van can't drive through (the user, 2026-10-07). Where trees stand
## close (a tree with three others within 12 m is in a wood, not alone in a
## meadow), neighbours up to 11 m apart are joined by undergrowth: a slab only
## the van collides with (VAN_BLOCK), and something you can see there
## (brambly bushes, now and then a fallen log), so the van always stops
## against growth, never an invisible wall. Never across a road or the river.
## Its own random numbers: the trees themselves stay exactly as before.
func _undergrowth(pts: PackedVector3Array, parent: Node3D, bushes: Array[Transform3D], bush_cols: Array[Color], logs: Array[Transform3D], dropped := {}) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SCATTER_SEED + 77
	const CELL := 12.0
	const LINK := 11.0
	var grid := {}
	for i in pts.size():
		var key := Vector2i(floori(pts[i].x / CELL), floori(pts[i].z / CELL))
		if not grid.has(key):
			grid[key] = PackedInt32Array()
		grid[key].append(i)
	var near: Array = []
	near.resize(pts.size())
	for i in pts.size():
		if i % 500 == 0:
			_grew_now()
		var p := pts[i]
		var c := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
		var mine := PackedInt32Array()
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				var k := Vector2i(c.x + dx, c.y + dz)
				if not grid.has(k):
					continue
				for j in grid[k]:
					if j != i and Vector2(pts[j].x - p.x, pts[j].z - p.z).length() < CELL:
						mine.append(j)
		near[i] = mine
	var bodies := {}
	var shapes := {}             # one box per length (to the half metre), shared
	var links := 0
	for i in pts.size():
		if i % 500 == 0:
			_grew_now()
		if (near[i] as PackedInt32Array).size() < 3:
			continue
		var a := pts[i]
		for j in near[i]:
			if j <= i or (near[j] as PackedInt32Array).size() < 3:
				continue
			var b := pts[j]
			var flat := Vector2(b.x - a.x, b.z - a.z)
			var len := flat.length()
			if len > LINK or len < 1.0:
				continue
			var clear := true
			for u in [0.2, 0.5, 0.8]:
				var x := lerpf(a.x, b.x, u)
				var z := lerpf(a.z, b.z, u)
				if Landscape.road_distance(x, z) < Landscape.ROAD_HALF + 3.5 or Landscape.river_distance(x, z) < Landscape.RIVER_HALF + 2.0 or _in_clearing(x, z):
					clear = false
					break
			if not clear:
				continue
			links += 1
			var mid := (a + b) * 0.5
			var q := snappedf(len, 0.5)
			# a tree of the pair left out, or a track between them: nothing here
			var gone: bool = dropped.has(i) or dropped.has(j)
			for u in [0.0, 0.25, 0.5, 0.75, 1.0]:
				gone = gone or _kept_clear(lerpf(a.x, b.x, u), lerpf(a.z, b.z, u), false)
			if not shapes.has(q):
				var box := BoxShape3D.new()
				box.size = Vector3(0.7, 1.8, q)
				shapes[q] = box
			var dir := Vector3(flat.x, 0, flat.y).normalized()
			if not gone:
				var sb := _van_body(bodies, parent, mid.x, mid.z)
				var owner_id := sb.create_shape_owner(sb)
				sb.shape_owner_add_shape(owner_id, shapes[q])
				var link_xf := Transform3D(Basis.looking_at(dir, Vector3.UP), mid + Vector3.UP * 0.7)
				sb.shape_owner_set_transform(owner_id, link_xf)
				_link_log.append(link_xf)
				_link_len.append(q)
			# what you see there: a bramble or two, a fallen log now and then
			var side := Vector3(-dir.z, 0, dir.x)
			var nb := 1 if len < 6.0 else 2
			for k in nb:
				var u := rng.randf_range(0.2, 0.8)
				var bp := a.lerp(b, u) + side * rng.randf_range(-0.6, 0.6)
				var s := rng.randf_range(0.7, 1.25)
				bp.y = Landscape.ground(bp.x, bp.z) + 0.3 * s
				var bxf := _xf(bp, rng.randf_range(0, TAU), Vector3(s * 1.1, s * 0.75, s))
				var bcol := C_LEAF_C.lerp(C_LEAF_B, rng.randf() * 0.7).darkened(rng.randf_range(0.0, 0.15))
				if not gone and not _kept_clear(bp.x, bp.z, true):
					bushes.append(bxf)
					bush_cols.append(bcol)
			if len > 4.0 and rng.randf() < 0.12:
				var lp := mid + side * rng.randf_range(-0.8, 0.8)
				lp.y = Landscape.ground(lp.x, lp.z) + 0.22
				var ll := len * rng.randf_range(0.6, 0.9)
				var lb := Basis.looking_at(dir.rotated(Vector3.UP, rng.randf_range(-0.25, 0.25)), Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5)
				if not gone:
					logs.append(Transform3D(lb.scaled_local(Vector3(1, ll, 1)), lp))
	print("[World] undergrowth: %d trees, %d links" % [pts.size(), links])


func _van_body(bodies: Dictionary, parent: Node3D, x: float, z: float) -> StaticBody3D:
	var t := _tile(x, z)
	if not bodies.has(t):
		var sb := StaticBody3D.new()
		sb.name = "Undergrowth%d" % t
		sb.collision_layer = VAN_BLOCK
		sb.collision_mask = 0
		bodies[t] = sb
		parent.add_child(sb)
	return bodies[t]


## A scatter collider: a shape straight on its tile's body, no node of its own
## (about 59 000 of them at 4 km; a CollisionShape3D each took ~0.7 s to make).
func _tile_shape(bodies: Dictionary, parent: Node3D, x: float, z: float, shape: Shape3D, at: Vector3) -> void:
	var ball := shape as SphereShape3D
	var tube := shape as CylinderShape3D
	_shape_log.append_array(PackedFloat32Array([x, z, 1.0 if ball != null else 0.0,
		ball.radius if ball != null else tube.radius, 0.0 if ball != null else tube.height, at.x, at.y, at.z]))
	var sb := _tile_body(bodies, parent, x, z)
	var owner_id := sb.create_shape_owner(sb)
	sb.shape_owner_add_shape(owner_id, shape)
	sb.shape_owner_set_transform(owner_id, Transform3D(Basis(), at))


## The same colliders again, from the disk cache's numbers.
func _replay_colliders(bodies: Dictionary, parent: Node3D, nums: PackedFloat32Array, links: Array, lens: PackedFloat32Array) -> void:
	for i in range(0, nums.size(), 8):
		if i % 8000 == 0:
			_grew_now()
		var shape: Shape3D
		if nums[i + 2] > 0.5:
			var ball := SphereShape3D.new()
			ball.radius = nums[i + 3]
			shape = ball
		else:
			shape = _cylinder(nums[i + 3], nums[i + 4])
		var sb := _tile_body(bodies, parent, nums[i], nums[i + 1])
		var owner_id := sb.create_shape_owner(sb)
		sb.shape_owner_add_shape(owner_id, shape)
		sb.shape_owner_set_transform(owner_id, Transform3D(Basis(), Vector3(nums[i + 5], nums[i + 6], nums[i + 7])))
	var van_bodies := {}
	var boxes := {}
	for i in links.size():
		if i % 1000 == 0:
			_grew_now()
		var q := lens[i]
		if not boxes.has(q):
			var box := BoxShape3D.new()
			box.size = Vector3(0.7, 1.8, q)
			boxes[q] = box
		var xf: Transform3D = links[i]
		var vb := _van_body(van_bodies, parent, xf.origin.x, xf.origin.z)
		var link_owner := vb.create_shape_owner(vb)
		vb.shape_owner_add_shape(link_owner, boxes[q])
		vb.shape_owner_set_transform(link_owner, xf)


func _cylinder(radius: float, height: float) -> CylinderShape3D:
	var sh := CylinderShape3D.new()
	sh.radius = radius
	sh.height = height
	return sh


func _tile_body(bodies: Dictionary, parent: Node3D, x: float, z: float) -> StaticBody3D:
	var t := _tile(x, z)
	if not bodies.has(t):
		var sb := StaticBody3D.new()
		sb.name = "Tile%d" % t
		bodies[t] = sb
		parent.add_child(sb)
	return bodies[t]


func _tile(x: float, z: float) -> int:
	var n := int(ceil(Landscape.EXTENT / SCATTER_TILE))
	var h := Landscape.EXTENT * 0.5
	return clampi(int((z + h) / SCATTER_TILE), 0, n - 1) * n + clampi(int((x + h) / SCATTER_TILE), 0, n - 1)


## One MultiMesh per scatter tile under a group node, each culled by distance.
func _tiled(nm: String, mesh: Mesh, mat: Material, xforms: Array, colors: Array, range_end: float, shadows := true) -> Node3D:
	scatter[nm] = xforms
	var group := Node3D.new()
	group.name = nm
	var by_tile := {}
	for i in xforms.size():
		var o: Vector3 = (xforms[i] as Transform3D).origin
		var t := _tile(o.x, o.z)
		if not by_tile.has(t):
			by_tile[t] = [[], []]
		by_tile[t][0].append(xforms[i])
		if colors.size() > 0:
			by_tile[t][1].append(colors[i])
	var keys := by_tile.keys()
	keys.sort()
	for t in keys:
		_grew_now()
		var mmi := _multi("%s%d" % [nm, t], mesh, mat, by_tile[t][0], by_tile[t][1])
		mmi.visibility_range_end = range_end
		# a tile that is fading is drawn see-through, all its trees at once: on
		# the far horizon a short fade keeps fewer tiles in that state
		mmi.visibility_range_end_margin = range_end * (0.04 if range_end >= 1500.0 else 0.1)
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		if not shadows:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.add_child(mmi)
	return group


## 0..1 chance a scatter spot is woodland rather than meadow. Hills and the
## land around them are wooded; the valley floor opens into meadows.
func _in_bow_wood(x: float, z: float) -> bool:
	if x < -600.0 or x > 10.0 or z < 770.0 or z > 1310.0:
		return false
	return _woods.any(func(w: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(Vector2(x, z), w))


func _forest(x: float, z: float) -> float:
	var up := Mountain.forest(x, z)
	if up >= 0.0:
		return up
	if _in_bow_wood(x, z):
		return 0.96
	var n := sin(x * 0.0061 + 0.8) * cos(z * 0.0053 - 1.3) + 0.55 * sin((x - z) * 0.0097 + 2.1)
	return clampf(0.5 + n * 0.7, 0.05, 0.98)


func _multi(nm: String, mesh: Mesh, mat: Material, xforms: Array, colors: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors.size() > 0
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		if colors.size() > 0:
			mm.set_instance_color(i, colors[i])
	var node := MultiMeshInstance3D.new()
	node.name = nm
	node.multimesh = mm
	var m := mat
	if colors.size() > 0 and m is ShaderMaterial:
		m = SnowMat.with_vcol(m as ShaderMaterial)
	elif colors.size() > 0 and m is StandardMaterial3D:
		var sm: StandardMaterial3D = (m as StandardMaterial3D).duplicate()
		sm.vertex_color_use_as_albedo = true
		m = sm
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return node


func _backdrop() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SCATTER_SEED + 7
	var root := Node3D.new()
	root.name = "Backdrop"
	var far := ToonMat.make(Color(0.46, 0.55, 0.60), 0.0, 1.0)
	var far2 := ToonMat.make(Color(0.55, 0.63, 0.68), 0.0, 1.0)
	var snow := ToonMat.make(Color(0.90, 0.92, 0.95), 0.0, 1.0)
	# Hazy blue-green, between the valley's greens and the far blue peaks: a
	# saturated green read as odd blobs floating on the horizon.
	var ridge_mat := ToonMat.make(Color(0.39, 0.50, 0.49), 0.0, 1.0)
	var ridge_trees: Array[Transform3D] = []
	for i in 64:
		var a := TAU * float(i) / 64.0 + rng.randf_range(-0.04, 0.04)
		var hgt := rng.randf_range(140.0, 330.0)
		if cos(a) > 0.2 and Landscape.coast.size() > 0:
			continue               # the east is open sea to the horizon
		var rad := hgt * rng.randf_range(0.7, 1.1)
		var style := i % 4
		# forested ridges are long and low: stretched along the horizon
		var stretch := 1.9 if style == 3 else 1.0
		# Every mountain stands wholly outside the playable map (its base
		# starts beyond the terrain's corner), so none can sit on a road.
		var dist := Landscape.EXTENT * 0.72 + rad * stretch + rng.randf_range(20.0, 260.0)
		var pos := Vector3(cos(a) * dist, hgt * 0.35 - 30.0, sin(a) * dist)
		var mi: MeshInstance3D
		if style == 3:
			# a long, low wooded ridge with a ragged line of tree tops, so it reads
			# as distant forest rather than a smooth green blob
			var dm := SphereMesh.new()
			dm.radius = rad
			dm.height = rad * 2.0
			dm.is_hemisphere = true
			dm.radial_segments = 24
			dm.rings = 8
			var ys := hgt * 0.42 / rad
			var xf := Transform3D(Basis(Vector3.UP, -a - PI * 0.5) * Basis.from_scale(Vector3(stretch, ys, 1.0)), Vector3(pos.x, -30.0, pos.z))
			mi = Build.node(dm, ridge_mat, xf, "Hill%d" % i)
			for k in 34:
				var u := rng.randf_range(-0.92, 0.92)
				var v := rng.randf_range(-0.55, 0.55)
				var top := sqrt(maxf(0.0, 1.0 - u * u - v * v))
				if top < 0.15:
					continue
				var at := xf * Vector3(u * rad, top * rad, v * rad)
				var th := rng.randf_range(55.0, 90.0)
				var tr := th * rng.randf_range(0.24, 0.30)
				ridge_trees.append(Transform3D(Basis.from_scale(Vector3(tr, th, tr)), at + Vector3.UP * (th * 0.38)))
		else:
			mi = Build.cone(rad, hgt, far2 if style == 0 else far, pos, Vector3(0, rng.randf_range(0, 360), 0), 6 + style * 2, "Peak%d" % i)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		if style == 1 and hgt > 200.0:
			# a twin summit: a smaller cone leaning off the shoulder
			var twin := Build.cone(rad * 0.6, hgt * 0.7, far, pos + Vector3(rad * 0.45, -hgt * 0.1, rad * 0.2), Vector3.ZERO, 7, "Twin%d" % i)
			twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(twin)
		if hgt > 250.0 and style != 3:
			# snow cap: the top quarter of the same cone
			var cap := Build.cone(rad * 0.25, hgt * 0.25, snow, pos + Vector3(0, hgt * 0.375 + 0.5, 0), Vector3.ZERO, 9, "Snow%d" % i)
			cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(cap)
	world.add_child(root)
	# the ridge tree tops: one multimesh, a single draw call
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 1.0
	cone.height = 1.0
	cone.radial_segments = 6
	cone.rings = 1
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = cone
	mm.instance_count = ridge_trees.size()
	for k in ridge_trees.size():
		mm.set_instance_transform(k, ridge_trees[k])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "BackdropTrees"
	mmi.multimesh = mm
	mmi.material_override = ToonMat.make(Color(0.31, 0.43, 0.42), 0.0, 1.0)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mmi)
	_world_edge()


## Invisible walls just inside the terrain's edge: the valley ends, you cannot
## walk or drive off the world into the backdrop.
func _world_edge() -> void:
	var body := StaticBody3D.new()
	body.name = "WorldEdge"
	# its own layer: it stops bodies (people, Naresh, creatures, the van, loose
	# things) but not eyes: looking, tags, Naresh's jobs and creatures' sight
	# go through it (the sea wall stood between the beach and the jetty)
	body.collision_layer = EDGE_LAYER
	var e := Landscape.EXTENT * 0.5 - 6.0
	for side in [[Vector3(e, 0, 0), Vector3(2, 400, e * 2)], [Vector3(-e, 0, 0), Vector3(2, 400, e * 2)],
			[Vector3(0, 0, e), Vector3(e * 2, 400, 2)], [Vector3(0, 0, -e), Vector3(e * 2, 400, 2)]]:
		body.add_child(_box_shape(side[1], Transform3D(Basis(), side[0])))
	# the sea: wade in knee-deep, no further (a gap where the village's jetty
	# goes out; its fenced sides close it)
	var gap_z := FISHING_VILLAGE.z + VILLAGE_JETTY_Z
	var gap := Vector2(gap_z - VILLAGE_JETTY_W * 0.5 - 0.05, gap_z + VILLAGE_JETTY_W * 0.5 + 0.05)
	for i in COAST.size() - 1:
		var a := Vector3(COAST[i].x + 18.0, 0, COAST[i].y)
		var b := Vector3(COAST[i + 1].x + 18.0, 0, COAST[i + 1].y)
		var parts := [[a, b]]
		var lo := minf(a.z, b.z)
		var hi := maxf(a.z, b.z)
		if not FishingVillage.use_harbour() and gap.x > lo and gap.y < hi:
			var ta := (gap.x - a.z) / (b.z - a.z)
			var tb := (gap.y - a.z) / (b.z - a.z)
			parts = [[a, a.lerp(b, minf(ta, tb))], [a.lerp(b, maxf(ta, tb)), b]]
		for pr in parts:
			var pa: Vector3 = pr[0]
			var pb: Vector3 = pr[1]
			var mid := (pa + pb) * 0.5
			var l := pa.distance_to(pb)
			if l < 0.5:
				continue
			body.add_child(_box_shape(Vector3(2, 400, l + (4.0 if parts.size() == 1 else 0.0)),
				Transform3D(Basis.looking_at(pb - pa, Vector3.UP), mid)))
	world.add_child(body)
