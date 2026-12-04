class_name NavBench
extends RefCounted

## Idea test 1 (TEST CODE): Godot's own navigation at the coast tower's chimney.
## Spec: notes/idea_tests/nav_spec.md; its REVIEW AMENDMENTS A1-A10 override the rest. Builder task:
## notes/idea_tests/build_nav1.md. Result page: notes/idea_tests/nav_result.md.
##
## One local patch round the chimney / B3 / the shell stand / S3's pairs is baked ONCE per game process, with one
## conservative clearance profile (radius 0.40 = the player's 0.34 + 6 cm, height 2.6 = the keeper's), on its own
## navigation map (nothing in the game uses it). The bot drives P1 with real inputs only: the mouse to turn (at most
## 180 deg/s), W to walk, Ctrl to crouch; one path per fixed goal, one re-plan on a stall, then STUCK.
##
## The bench's stall rule is its OWN rule (A5: not MoverWatch's): outside the arrive radius, less than 0.3 m from an
## anchor in 2.0 game s = a stall; the anchor moves only when the body has moved 0.3 m from it (a new waypoint never
## resets it).
##
## Declared setup (never claimed as proven): the Puzzles jump to the tower, then the keeper made dormant (or placed and
## sent into TAKE for S4), P1 / P2 / the near box put where job 4's take 2 had them at step 12 (frozen in
## notes/idea_tests/nav_cases.json). Only the movement after that is measured.
##
## Run: tools/run_test.sh nav_bake | nav_s1 | nav_s2 | nav_s3 | nav_s4 | nav_s8 (their own list, not in smoke), or
## several joined with commas in one launch (the bake is done once per game process, ~30 ms).
## Results: one JSON line per case run in user://nav/result.jsonl (appdata/playtest/FindingNaresh/nav/), pictures in
## user://nav/shots/.

const RADIUS := 0.40
const HEIGHT := 2.6
const CLIMB := 0.35
const SLOPE := 40.0
const CELL := 0.2
const CELL_H := 0.05              ## (run 1: 0.1 floored the 0.35 m climb to 0.3, with an engine warning)
const HALF := 26.0                ## the patch: 52 x 52 m round the middle of B1 and B3
const TURN_MAX := deg_to_rad(3.0) ## per physics tick (180 deg/s), the bot's human turn cap
const WALK_CONE := deg_to_rad(35.0)  ## W held only while the next point is within this of the view
const WP_R := 0.3                 ## a path point counts as reached within this (XZ)
const STALL_D := 0.3
const STALL_S := 2.0

var t: PlayTest
var map := RID()
var region := RID()
var navmesh: NavigationMesh = null
var patch := AABB()
var centre := Vector3.ZERO
var info := {}                    ## bake facts (ms, polygons, ...)
var cases := {}                   ## notes/idea_tests/nav_cases.json
var out_dir := "user://nav"


func _init(pt: PlayTest) -> void:
	t = pt


func run(which: String) -> void:
	_load_cases()
	await _setup_world()
	# the loose box and the players where take 2 had them at step 12 (before the bake: the box is in it)
	await _place_s2_scene()
	if navmesh == null:
		await _bake()
	if navmesh == null:
		t.check(false, "nav %s: the bake made a navigation mesh" % which)
		return
	match which:
		"bake":
			await _case_bake()
			await _case_trees()
		"calib":
			await _case_calib()
		"clear":
			await _case_clear()
		"held":
			await _case_held()
		"lastbit":
			await _case_lastbit()
		"s1":
			await _case_s1()
		"s2":
			await _case_s2()
		"s3":
			await _case_s3()
		"s4":
			await _case_s4()
		"s8":
			await _case_s8()


# --- setup ----------------------------------------------------------------------------------------------------------

func _cases_path() -> String:
	return ProjectSettings.globalize_path("res://").path_join("../notes/idea_tests/nav_cases.json").simplify_path()


func _load_cases() -> void:
	var f := FileAccess.open(_cases_path(), FileAccess.READ)
	if f == null:
		t.log_line("nav: no cases file at %s" % _cases_path())
		cases = {}
		return
	var d = JSON.parse_string(f.get_as_text())
	cases = d if d is Dictionary else {}
	t.log_line("nav: cases file %s (%d keys, modified %s)" % [_cases_path(), cases.size(),
		Time.get_datetime_string_from_unix_time(FileAccess.get_modified_time(_cases_path()))])


static func _v(a) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


func _setup_world() -> void:
	var cw := t._cw()
	await t._cw_jump()
	await t.wait(1.5)
	if cw.creature == null:
		cw.spawn()
		await t.physics_frames(3)
	var cr := cw.creature
	cr.dormant = true            # declared: out of the traversal cases (S4 wakes it itself)
	cr.nav_agent = null
	await t.physics_frames(2)
	var b3: Vector3 = cw.spots["B3"]["centre"]
	t.log_line("nav setup: the keeper dormant at %s, %.1f m from B3" % [_s(cr.global_position), _flat(cr.global_position, b3)])


## The chimney (and the barrel beside it): the clutter the trial is about.
func _piece(nm: String) -> Dictionary:
	for p in t._cw().pieces:
		var nd := p["node"] as Node3D
		if nd != null and is_instance_valid(nd) and String(nd.name).begins_with(nm):
			return p
	return {}


## XZ distance from `w` to a placed box piece's footprint (0 inside).
func _rect_gap(pc: Dictionary, w: Vector3) -> float:
	if pc.is_empty():
		return INF
	# the piece's real ground footprint (a lying log by its length axis: CoastWatch.piece_foot)
	var ft := CoastWatch.piece_foot(pc)
	if ft.is_empty():
		return INF
	var off := w - (ft["o"] as Vector3)
	off.y = 0.0
	var dx := maxf(absf(off.dot(ft["ax"] as Vector3)) - float(ft["hx"]), 0.0)
	var dz := maxf(absf(off.dot(ft["az"] as Vector3)) - float(ft["hz"]), 0.0)
	return Vector2(dx, dz).length()


func _barrel_gap(w: Vector3) -> float:
	var pc := _piece("Barrel")
	if pc.is_empty():
		return INF
	return _flat(w, (pc["node"] as Node3D).global_position) - 0.33


# --- the bake --------------------------------------------------------------------------------------------------------

## adoption A2 / A6: the bench now uses the GAME's bake (NavPatch via CoastWatch.nav_patch(): the same parse, the
## scatter trunks in, loose boxes out, ready = changed + probe, freed on reset). The player profile (0.45) is `map`.
## The idea-test-1 bake below stays as `_bake_old` for the record (not called).
var np: NavPatch = null


func _bake() -> void:
	np = await t.nav_player_patch()
	if np == null:
		navmesh = null
		return
	centre = np.centre
	patch = np.patch
	map = np.map_of("player")
	navmesh = np.navmesh_of("player")
	var pr: Dictionary = np.profiles["player"]
	info = {"parse_ms": np.parse_ms, "bake_ms": pr["bake_ms"], "sync_ms": pr["sync_ms"], "faces": np.faces,
		"polygons": navmesh.get_polygon_count(), "static_bodies": np.static_bodies, "scatter": np.scatter.size(),
		"radius": pr["radius"]}
	t.log_line("nav bake (NavPatch): parse %.1f ms (%d faces, %d static bodies, %d scatter shapes), player bake %.1f ms, %d polygons, ready in %.1f ms" % [
		np.parse_ms, np.faces, np.static_bodies, np.scatter.size(), float(pr["bake_ms"]), navmesh.get_polygon_count(), float(pr["sync_ms"])])


## The keeper's profile on the same patch, ready.
func keeper_map() -> RID:
	np.profile("keeper", NavPatch.KEEPER_R)
	var w0 := GameClock._ms
	while not np.ready("keeper") and GameClock._ms - w0 < 3000:
		await t.get_tree().physics_frame
	return np.map_of("keeper") if np.ready("keeper") else RID()


func _bake_old() -> void:
	var cw := t._cw()
	var b1: Vector3 = cw.spots["B1"]["centre"]
	var b3: Vector3 = cw.spots["B3"]["centre"]
	centre = (b1 + b3) * 0.5
	var lo := INF
	var hi := -INF
	for i in 27:
		for j in 27:
			var x := centre.x - HALF + i * 2.0
			var z := centre.z - HALF + j * 2.0
			var g := Landscape.ground(x, z)
			lo = minf(lo, g)
			hi = maxf(hi, g)
	# from 2 m under the lowest ground to 6 m over the highest: the deck (16 m up) stays out
	patch = AABB(Vector3(centre.x - HALF, lo - 2.0, centre.z - HALF), Vector3(HALF * 2.0, hi - lo + 8.0, HALF * 2.0))
	navmesh = NavigationMesh.new()
	navmesh.agent_radius = RADIUS
	navmesh.agent_height = HEIGHT
	navmesh.agent_max_climb = CLIMB
	navmesh.agent_max_slope = SLOPE
	navmesh.cell_size = CELL
	navmesh.cell_height = CELL_H
	navmesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	navmesh.geometry_collision_mask = 1
	navmesh.filter_baking_aabb = patch
	# Run 1 parsed the whole world root: 3.3 s, 14.8 M faces (the map-wide height map; the AABB filter applies only at
	# the bake). Now: only the static bodies near the patch (a group, parsed with the engine's own parser) and a copy of
	# the height map cut to the patch (the same 5 m grid, the same parser, so the same triangles).
	var src := NavigationMeshSourceGeometryData3D.new()
	var root := t.get_tree().get_first_node_in_group("world_root") as Node
	var t0 := Time.get_ticks_usec()
	var grp := "nav_bench_src"
	var near := patch.grow(20.0)
	var bodies: Array[Node] = []
	var terrain_cs: CollisionShape3D = null
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is CollisionShape3D and String(n.name) == "TerrainCollision":
			terrain_cs = n
		elif n is StaticBody3D and String(n.name) != "Terrain" and near.has_point((n as Node3D).global_position):
			bodies.append(n)
	for b in bodies:
		b.add_to_group(grp)
	var cut: StaticBody3D = null
	var had_cut := terrain_cs != null
	if terrain_cs != null:
		cut = _terrain_cut(terrain_cs)
		root.add_child(cut)
		cut.add_to_group(grp)
	navmesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_EXPLICIT
	navmesh.geometry_source_group_name = grp
	var walk_ms := (Time.get_ticks_usec() - t0) / 1000.0
	NavigationServer3D.parse_source_geometry_data(navmesh, src, root)
	for b in bodies:
		b.remove_from_group(grp)
	if cut != null:
		root.remove_child(cut)   # gone before the next physics step (it doubled the ground for this one frame only)
		cut.free()
	var parse_ms := (Time.get_ticks_usec() - t0) / 1000.0
	var faces := src.get_vertices().size() / 9
	t.log_line("nav bake: %d static bodies near the patch + the terrain cut (%s); tree walk %.0f ms" % [bodies.size(),
		"yes" if had_cut else "NO TERRAIN FOUND", walk_ms])
	# the loose box near the chimney (a RigidBody: the static parse skips it): its footprint as an obstruction
	var boxes := 0
	for bx in cw.boxes:
		if not is_instance_valid(bx) or not patch.grow(2.0).has_point(bx.global_position):
			continue
		var pts := PackedVector3Array()
		var ymin := INF
		var ymax := -INF
		var hs := CardboardBox.SIZE * 0.5
		for sx in [-1, 1]:
			for sy in [-1, 1]:
				for sz in [-1, 1]:
					var w: Vector3 = bx.global_transform * Vector3(hs.x * sx, hs.y * sy, hs.z * sz)
					pts.append(Vector3(w.x, 0, w.z))
					ymin = minf(ymin, w.y)
					ymax = maxf(ymax, w.y)
		var hull := Geometry2D.convex_hull(PackedVector2Array(Array(pts).map(func(q): return Vector2(q.x, q.z))))
		var outline := PackedVector3Array()
		for q in hull:
			outline.append(Vector3(q.x, 0, q.y))
		src.add_projected_obstruction(outline, ymin, ymax - ymin, false)
		boxes += 1
		t.log_line("nav bake: box %s at %s as an obstruction (%.2f..%.2f m)" % [bx.name, _s(bx.global_position), ymin, ymax])
	t0 = Time.get_ticks_usec()
	NavigationServer3D.bake_from_source_geometry_data(navmesh, src)
	var bake_ms := (Time.get_ticks_usec() - t0) / 1000.0
	map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_up(map, Vector3.UP)
	NavigationServer3D.map_set_cell_size(map, CELL)
	NavigationServer3D.map_set_cell_height(map, CELL_H)
	NavigationServer3D.map_set_active(map, true)
	region = NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(region, map)
	NavigationServer3D.region_set_navigation_mesh(region, navmesh)
	# synced = the map answers with the patch (run 1: the iteration id moved after 2 frames while a closest-point
	# query still gave the origin): wait for a point in the patch's middle to come back from the map close to itself
	t0 = Time.get_ticks_usec()
	var probe := t.p1().global_position
	var frames := 0
	while frames < 300 and NavigationServer3D.map_get_closest_point(map, probe).distance_to(probe) > 2.0:
		await t.get_tree().physics_frame
		frames += 1
	var sync_ms := (Time.get_ticks_usec() - t0) / 1000.0
	info = {"parse_ms": parse_ms, "bake_ms": bake_ms, "sync_ms": sync_ms, "sync_frames": frames, "faces": faces,
		"polygons": navmesh.get_polygon_count(), "vertices": navmesh.get_vertices().size(), "boxes": boxes,
		"patch": [_r(patch.position.x), _r(patch.position.y), _r(patch.position.z), _r(patch.size.x), _r(patch.size.y), _r(patch.size.z)],
		"iteration": NavigationServer3D.map_get_iteration_id(map)}
	t.log_line("nav bake: parse %.0f ms (%d faces), bake %.0f ms, %d polygons, map synced in %d frames (%.0f ms), iteration %d" % [
		parse_ms, faces, bake_ms, navmesh.get_polygon_count(), frames, sync_ms, info["iteration"]])
	if navmesh.get_polygon_count() == 0:
		navmesh = null


## The game's height map (one map-wide HeightMapShape3D, 5 m cells, scaled by STEP) cut to the patch: a temporary
## static body with a HeightMapShape3D holding the same heights for the cells under the patch, placed so its vertices
## sit exactly on the original's.
func _terrain_cut(cs: CollisionShape3D) -> StaticBody3D:
	var hm := cs.shape as HeightMapShape3D
	var n := hm.map_width
	var m := hm.map_depth
	var xf := cs.global_transform
	var inv := xf.affine_inverse()
	var a := inv * patch.position
	var b := inv * (patch.position + patch.size)
	# shape-local vertex k sits at k - (n - 1) / 2
	var i0 := clampi(int(floor(minf(a.x, b.x) + (n - 1) * 0.5)) - 1, 0, n - 1)
	var i1 := clampi(int(ceil(maxf(a.x, b.x) + (n - 1) * 0.5)) + 1, 0, n - 1)
	var j0 := clampi(int(floor(minf(a.z, b.z) + (m - 1) * 0.5)) - 1, 0, m - 1)
	var j1 := clampi(int(ceil(maxf(a.z, b.z) + (m - 1) * 0.5)) + 1, 0, m - 1)
	var w := i1 - i0 + 1
	var d := j1 - j0 + 1
	var data := PackedFloat32Array()
	data.resize(w * d)
	var src := hm.map_data
	for j in d:
		for i in w:
			data[j * w + i] = src[(j0 + j) * n + (i0 + i)]
	var sub := HeightMapShape3D.new()
	sub.map_width = w
	sub.map_depth = d
	sub.map_data = data
	var body := StaticBody3D.new()
	body.name = "NavBenchTerrainCut"
	body.collision_layer = 1
	var c2 := CollisionShape3D.new()
	c2.shape = sub
	body.add_child(c2)
	# the sub-map's middle, in the original shape's local frame (the scale stays on the shape, as in Landscape.gd)
	var mid := Vector3((i0 + i1) * 0.5 - (n - 1) * 0.5, 0.0, (j0 + j1) * 0.5 - (m - 1) * 0.5)
	body.transform = Transform3D(Basis(), xf * mid)
	c2.transform = Transform3D(xf.basis, Vector3.ZERO)
	t.log_line("nav bake: terrain cut %d x %d cells of %d x %d (scale %s)" % [w, d, n, m, str(xf.basis.get_scale())])
	return body


## A path from `a` to `b` on the map, or an empty array.
func path(a: Vector3, b: Vector3) -> PackedVector3Array:
	return NavigationServer3D.map_get_path(map, a, b, true)


func path_len(p: PackedVector3Array) -> float:
	var l := 0.0
	for i in range(1, p.size()):
		l += p[i - 1].distance_to(p[i])
	return l


func on_mesh(w: Vector3) -> float:
	return NavigationServer3D.map_get_closest_point(map, w).distance_to(w)


# --- the bot (P1, real inputs) -----------------------------------------------------------------------------------

## Walk P1 to `goal` along ONE path (re-planned once on a stall). Returns the case's facts.
func follow(goal: Vector3, arrive: float, max_s: float, crouch: bool, tag: String) -> Dictionary:
	var p := t.p1()
	var r := {"tag": tag, "goal": _a(goal), "start": _a(p.global_position), "arrive": arrive}
	var pth := path(p.global_position, goal)
	r["path_n"] = pth.size()
	r["path_len"] = _r(path_len(pth))
	r["straight"] = _r(_flat(p.global_position, goal))
	var end_gap := pth[pth.size() - 1].distance_to(goal) if pth.size() > 0 else INF
	r["path_end_gap"] = _r(end_gap)
	r["path"] = Array(pth).map(func(q): return _a(q))
	var t0 := Time.get_ticks_usec()
	if pth.size() < 2 or end_gap > arrive + 0.5:
		r["verdict"] = "NO PATH"
		r["refuse_ms"] = (Time.get_ticks_usec() - t0) / 1000.0
		r["inputs"] = 0
		t.log_line("nav %s: NO PATH (path %d points, its end %.2f m from the goal); no input sent" % [tag, pth.size(), end_gap])
		return r
	# run 3 (S2 leg A): the shell stand sits against the chimney, inside the bake's 0.40 m margin (the player is 0.34): the
	# path ends ~0.5 m short of it and the bot stood at that end. Like a person, the last bit (<= arrive + 0.5 m) off the
	# mesh is walked straight to the true goal
	if end_gap > 0.05:
		pth.append(goal)
		r["last_bit_off_mesh"] = _r(end_gap)
	if crouch:
		t.key(KEY_CTRL, true)
		await t.physics_frames(6)
	var i := 1
	var g0 := GameClock._ms
	var anchor := p.global_position
	var anchor_ms := g0
	var replans := 0
	var stalls: Array = []
	var trail: Array = []
	var inputs := 0
	var first_unix := 0.0
	var w_down := false
	var sent_yaw := NAN          # the yaw when the last mouse move was sent (the look lands in the next drawn frame)
	var ticks_since := 1
	var min_chim := INF
	var min_bar := INF
	var closest := Vector3.INF
	var touched := {}
	var chim := _piece("Chimney")
	var verdict := "TIMEOUT"
	while (GameClock._ms - g0) < max_s * 1000.0:
		await t.get_tree().physics_frame
		var pos := p.global_position
		if trail.is_empty() or _flat(pos, _v(trail[-1])) > 0.25:
			trail.append(_a(pos))
		var cg := _rect_gap(chim, pos) - 0.34
		if cg < min_chim:
			min_chim = cg
			closest = pos
		min_bar = minf(min_bar, _barrel_gap(pos) - 0.34)
		for k in p.get_slide_collision_count():
			var c := p.get_slide_collision(k)
			if c.get_normal().y < 0.7 and c.get_collider() is Node:
				var nm := String((c.get_collider() as Node).name)
				touched[nm] = int(touched.get(nm, 0)) + 1
		if _flat(pos, goal) < arrive:
			verdict = "ARRIVED"
			break
		while i < pth.size() - 1 and _flat(pos, pth[i]) < WP_R:
			i += 1
		var d := pth[i] - pos
		var want := atan2(-d.x, -d.z)
		var err := wrapf(want - p.yaw, -PI, PI)
		# send a turn only once the last one has landed (the look applies per drawn frame)
		if is_nan(sent_yaw) or absf(p.yaw - sent_yaw) > 1e-6 or ticks_since > 4:
			var turn := clampf(err, -TURN_MAX * ticks_since, TURN_MAX * ticks_since)
			if absf(turn) > 0.002:
				var k_px := 0.0022 * p.dev.look_sensitivity / maxf(p.zoom, 0.01)
				t.mouse(Vector2(-turn / k_px, 0.0))
				inputs += 1
				if first_unix == 0.0:
					first_unix = Time.get_unix_time_from_system()
				sent_yaw = p.yaw
				ticks_since = 1
			else:
				sent_yaw = NAN
		else:
			ticks_since += 1
		var go := absf(err) < WALK_CONE
		if go != w_down or (go and not Input.is_physical_key_pressed(KEY_W)):
			t.key(KEY_W, go)
			w_down = go
			if go:
				inputs += 1
				if first_unix == 0.0:
					first_unix = Time.get_unix_time_from_system()
		# the bench's own stall rule (A5)
		if _flat(pos, anchor) > STALL_D:
			anchor = pos
			anchor_ms = GameClock._ms
		elif GameClock._ms - anchor_ms > STALL_S * 1000.0:
			var blk := _blocker(touched)
			stalls.append({"at": _a(pos), "t": _r((GameClock._ms - g0) / 1000.0), "blocker": blk})
			t.log_line("nav %s: stall at %s (%.1f s), touching %s" % [tag, _s(pos), (GameClock._ms - g0) / 1000.0, blk])
			if replans == 0:
				replans = 1
				pth = path(pos, goal)
				if pth.size() > 0 and pth[pth.size() - 1].distance_to(goal) > 0.05:
					pth.append(goal)
				i = 1
				anchor = pos
				anchor_ms = GameClock._ms
				t.log_line("nav %s: re-planned once from %s: %d points, %.1f m" % [tag, _s(pos), pth.size(), path_len(pth)])
				if pth.size() < 2:
					verdict = "STUCK"
					break
			else:
				verdict = "STUCK"
				break
	t.key(KEY_W, false)
	var el := (GameClock._ms - g0) / 1000.0
	var pos2 := p.global_position
	r["verdict"] = verdict
	r["time_s"] = _r(el)
	r["stalls"] = stalls
	r["replans"] = replans
	r["inputs"] = inputs
	r["first_input_unix"] = first_unix
	t.log_line("nav %s: first input at unix %.2f" % [tag, first_unix])
	r["end"] = _a(pos2)
	r["end_gap"] = _r(_flat(pos2, goal))
	r["min_chimney"] = _r(min_chim)
	r["min_barrel"] = _r(min_bar)
	r["touched"] = touched
	r["trail"] = trail
	r["expect_s"] = _r(path_len(pth) / (2.1 if crouch else 4.3))
	if closest != Vector3.INF and not chim.is_empty():
		var l := (chim["node"] as Node3D).global_transform.affine_inverse() * closest
		r["chimney_local_closest"] = [_r(l.x), _r(l.z)]
	if verdict == "STUCK":
		var blk2 := _blocker(touched)
		var bpos := pos2 + Vector3(-sin(p.yaw), 0, -cos(p.yaw))
		var pc := _piece(blk2) if blk2 != "" else {}
		if not pc.is_empty():
			bpos = (pc["node"] as Node3D).global_position
		r["shot_side"] = await t.shot_side("nav_%s_stuck" % tag, pos2, bpos, Vector3(-sin(p.yaw), 0, -cos(p.yaw)),
			_shots().path_join("%s_stuck_side.png" % tag), "nav %s STUCK: touching %s" % [tag, blk2])
	t.log_line("nav %s: %s in %.1f s (path %.1f m, %d points; straight %.1f m), end %.2f m from the goal, stalls %d, re-plans %d, inputs %d, min gap to chimney %.2f m, barrel %.2f m, touched %s" % [
		tag, verdict, el, float(r["path_len"]), int(r["path_n"]), float(r["straight"]), float(r["end_gap"]), stalls.size(), replans,
		inputs, min_chim, min_bar, str(touched)])
	return r


func _blocker(touched: Dictionary) -> String:
	var best := ""
	var n := 0
	for k in touched:
		if int(touched[k]) > n:
			n = int(touched[k])
			best = String(k)
	return best


# --- placing the frozen setups -------------------------------------------------------------------------------------

func _place_s2_scene() -> void:
	var s2: Dictionary = cases.get("s2", {})
	var cw := t._cw()
	var bx: Dictionary = s2.get("box", {})
	for b in cw.boxes:
		if is_instance_valid(b) and String(b.name) == String(bx.get("name", "")):
			var q: Array = bx["quat"]
			b.global_transform = Transform3D(Basis(Quaternion(float(q[0]), float(q[1]), float(q[2]), float(q[3])).normalized()), _v(bx["pos"]))
			b.linear_velocity = Vector3.ZERO
			b.angular_velocity = Vector3.ZERO
			b.reset_physics_interpolation()
	await t.place_player(t.p2(), _v(s2["p2"]) + Vector3(0, 0.05, 0), float(s2["p2_yaw"]))
	await t.place_player(t.p1(), _v(s2["p1"]) + Vector3(0, 0.05, 0), float(s2["p1_yaw"]))
	await t.wait(0.5)


# --- the cases -------------------------------------------------------------------------------------------------------

func _case_bake() -> void:
	var cw := t._cw()
	# a known connected pair: 3 m apart on open ground beside the S2 start, both on the mesh, and the path must end at
	# the target (an iteration id alone can't show the geometry is in the map: A4)
	var a := t.p1().global_position
	var away := (a - cw.tower_xf.origin)
	away.y = 0.0
	var pa := a + away.normalized() * 3.0
	pa.y = Landscape.ground(pa.x, pa.z)
	var pb := pa + away.normalized().cross(Vector3.UP) * 3.0
	pb.y = Landscape.ground(pb.x, pb.z)
	var kp := path(pa, pb)
	var ok_pair := kp.size() >= 2 and kp[kp.size() - 1].distance_to(pb) < 0.3 and on_mesh(pa) < 0.3
	t.log_line("nav bake: known pair %s -> %s: %d points, end %.2f m off, start %.2f m off the mesh" % [_s(pa), _s(pb), kp.size(),
		kp[kp.size() - 1].distance_to(pb) if kp.size() > 0 else INF, on_mesh(pa)])
	t.check(ok_pair, "nav bake: a known connected pair on open ground routes end to end on the synced map")
	# where everything is (for freezing the cases)
	var shell := t.tw_shell_stand()
	var facts := {"tower": _a(cw.tower_xf.origin), "B3_hide": _a(cw.spots["B3"]["hide"]), "B3_centre": _a(cw.spots["B3"]["centre"]),
		"shell_stand": _a(shell), "shell_at": _a(t.tw_shell_at()), "chimney": _a((_piece("Chimney")["node"] as Node3D).global_position),
		"barrel": _a((_piece("Barrel")["node"] as Node3D).global_position)}
	for nm in ["H1", "H2", "B1", "B2", "A1", "A2"]:
		if cw.spots.has(nm):
			facts[nm + "_centre"] = _a(cw.spots[nm]["centre"])
	t.log_line("nav facts: " + JSON.stringify(facts))
	# S3 candidates (frozen into nav_cases.json BEFORE any S3 run): one line across each cover in the patch (through its
	# middle, 4 m each side: the straight line crosses the clutter), then seeded random pairs; never filtered by the
	# planner
	var pairs: Array = []
	for nm in ["H2", "B1", "B3", "A1", "H1", "B2", "A2"]:
		if not cw.spots.has(nm) or pairs.size() >= 5:
			continue
		var c: Vector3 = cw.spots[nm]["centre"]
		if absf(c.x - centre.x) > HALF - 6.0 or absf(c.z - centre.z) > HALF - 6.0:
			continue
		var best: Dictionary = {}
		var bd := INF
		for pc in cw.pieces:
			var nd := pc["node"] as Node3D
			if nd != null and is_instance_valid(nd) and nd.global_position.distance_to(c) < bd:
				bd = nd.global_position.distance_to(c)
				best = pc
		var nd2 := best["node"] as Node3D
		var sz: Vector3 = best["size"]
		var short_ax := nd2.global_transform.basis.z if sz.x >= sz.z else nd2.global_transform.basis.x
		short_ax.y = 0.0
		short_ax = short_ax.normalized()
		var e1 := c + short_ax * 4.0
		var e2 := c - short_ax * 4.0
		e1.y = Landscape.ground(e1.x, e1.z)
		e2.y = Landscape.ground(e2.x, e2.z)
		pairs.append({"why": "across %s (%s)" % [nm, nd2.name], "a": _a(e1), "b": _a(e2)})
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var tries := 0
	while pairs.size() < 10 and tries < 500:
		tries += 1
		var p1 := Vector3(centre.x + rng.randf_range(-HALF + 6.0, HALF - 6.0), 0, centre.z + rng.randf_range(-HALF + 6.0, HALF - 6.0))
		var ang := rng.randf_range(0.0, TAU)
		var dist := rng.randf_range(10.0, 25.0)
		var p2 := p1 + Vector3(cos(ang), 0, sin(ang)) * dist
		if absf(p2.x - centre.x) > HALF - 6.0 or absf(p2.z - centre.z) > HALF - 6.0:
			continue
		p1.y = Landscape.ground(p1.x, p1.z)
		p2.y = Landscape.ground(p2.x, p2.z)
		pairs.append({"why": "random (seed 7)", "a": _a(p1), "b": _a(p2)})
	t.log_line("nav S3 candidates: " + JSON.stringify(pairs))
	# S8 candidates: the tops of the big pieces in the patch (on the mesh, and is the ground's mesh connected to them?)
	var s8: Array = []
	for pc in cw.pieces:
		var nd := pc["node"] as Node3D
		if nd == null or not is_instance_valid(nd) or not patch.has_point(nd.global_position):
			continue
		var sz: Vector3 = pc["size"]
		if minf(sz.x, sz.z) < 0.9:
			continue
		var top := nd.global_position + nd.global_transform.basis.y * (sz.y * 0.5)
		var cm := NavigationServer3D.map_get_closest_point(map, top)
		var pp := path(pa, cm)
		s8.append({"piece": String(nd.name), "top": _a(top), "closest": _a(cm), "off": _r(cm.distance_to(top)),
			"path_end_gap": _r(pp[pp.size() - 1].distance_to(cm) if pp.size() > 0 else INF)})
	t.log_line("nav S8 candidates: " + JSON.stringify(s8))
	_row({"case": "bake", "info": info, "known_pair": ok_pair, "facts": facts})
	await top_view("bake_patch", centre, HALF * 2.0, [], [], [])
	var ch := (_piece("Chimney")["node"] as Node3D).global_position
	await top_view("bake_chimney", ch, 14.0, [], [], [])


## ---- adoption part A cases (the real walk helpers; checks named cw_nav_* for tools/method/prove_cw.py) ------------

## A2: every scatter trunk in the patch, found INDEPENDENTLY (a physics query of the live shapes, not NavPatch's own
## walk), has no map within (its radius + the profile's radius - 0.05) of its centre at walkable height, for both
## profiles; a nearby walkable control (r + R + 1.2 m out, 8 ways) is on the map for at least one trunk, so an empty
## or disconnected map cannot pass; and the count is >= 1. Plant nav_no_trees (the scatter skipped) -> FAIL.
func _case_trees() -> void:
	var space := t.get_tree().get_first_node_in_group("world_root").get_viewport().find_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var bxs := BoxShape3D.new()
	bxs.size = Vector3(patch.size.x + 4.0, patch.size.y, patch.size.z + 4.0)
	q.shape = bxs
	q.transform = Transform3D(Basis(), patch.get_center())
	q.collision_mask = 1
	var hits := space.intersect_shape(q, 4096)
	var trunks: Array = []
	var seen := {}
	for h in hits:
		var col = h["collider"]
		if not (col is StaticBody3D) or not String((col as Node).name).begins_with("Tile"):
			continue
		var sb := col as StaticBody3D
		var si := int(h["shape"])
		var ow := sb.shape_find_owner(si)
		var key := "%d/%d" % [sb.get_instance_id(), ow]
		if seen.has(key):
			continue
		seen[key] = true
		var sh := sb.shape_owner_get_shape(ow, 0)
		if not (sh is CylinderShape3D):
			continue
		var o := (sb.global_transform * sb.shape_owner_get_transform(ow)).origin
		var rr := (sh as CylinderShape3D).radius
		# edge overlap by the trunk's actual extent
		if o.x + rr < patch.position.x or o.x - rr > patch.end.x or o.z + rr < patch.position.z or o.z - rr > patch.end.z:
			continue
		trunks.append({"pos": o, "r": rr, "tile": String(sb.name)})
	await keeper_map()
	var ok := trunks.size() >= 1
	var lines: Array[String] = []
	var controls := {"player": 0, "keeper": 0}
	for tr in trunks:
		var o: Vector3 = tr["pos"]
		var g := Landscape.ground(o.x, o.z)
		var at := Vector3(o.x, g, o.z)
		var parts: Array[String] = []
		for prof in ["player", "keeper"]:
			var rad := float(np.profiles[prof]["radius"])
			var cp := np.closest(prof, at)
			var dd := _flat(cp, o)
			var need := float(tr["r"]) + rad - 0.05
			if dd < need:
				ok = false
			var ctl := 0
			for k in 8:
				var a := TAU * k / 8.0
				var c := o + Vector3(cos(a), 0, sin(a)) * (float(tr["r"]) + rad + 1.2)
				c.y = Landscape.ground(c.x, c.z)
				var cc := np.closest(prof, c)
				if _flat(cc, c) < 0.3 and absf(cc.y - c.y) < 0.6:
					ctl += 1
			if ctl > 0:
				controls[prof] = int(controls[prof]) + 1
			parts.append("%s map %.2f m off (need >= %.2f)%s, controls %d/8" % [prof, dd, need, "" if dd >= need else " FAIL", ctl])
		lines.append("%s r %.2f at (%.1f, %.1f): %s" % [tr["tile"], float(tr["r"]), o.x, o.z, "; ".join(parts)])
	for l in lines:
		t.log_line("nav trees: " + l)
	ok = ok and int(controls["player"]) >= 1 and int(controls["keeper"]) >= 1
	_row({"case": "trees", "trunks": trunks.size(), "lines": lines, "controls": controls, "navpatch_scatter": np.scatter.size()})
	t.check(ok, "cw_nav_trees_in: %d scatter trunk(s) in the patch (a live physics query), each with no map within its radius + the profile's - 0.05 for both profiles; walkable controls player %d / keeper %d trunks (>= 1 each)" % [
		trunks.size(), int(controls["player"]), int(controls["keeper"])])
	await top_view("bake_patch", centre, HALF * 2.0, [], [], [])
	if not trunks.is_empty():
		var o0: Vector3 = trunks[0]["pos"]
		await top_view("bake_trunk", o0, 10.0, [], [], [o0])


## A3 calibration (testing §1: the judge on the reference first): S1 and S3's ten frozen pairs with the REAL P1 routed
## helper and the player profile (0.45): every leg ARRIVED with 0 contacts expected; any contact gets its picture.
func _case_calib() -> void:
	var pairs: Array = []
	var s1: Dictionary = cases.get("s1", {})
	pairs.append({"why": "S1 open ground", "a": s1["a"], "b": s1["b"]})
	for pr in cases.get("s3", []):
		pairs.append(pr)
	var clean := 0
	var rows: Array[String] = []
	for k in pairs.size():
		var pr: Dictionary = pairs[k]
		var a := _v(pr["a"])
		var b := _v(pr["b"])
		a.y = Landscape.ground(a.x, a.z)
		b.y = Landscape.ground(b.x, b.z)
		await t.place_player(t.p1(), a + Vector3(0, 0.05, 0), atan2(-(b - a).x, -(b - a).z))
		await t.wait(0.3)
		var r := await t.nav_walk_to(t.p1(), b, "calib %d" % k, 0.5, maxf(20.0, _flat(a, b) / 4.3 * 3.0 + 5.0))
		var good := String(r["verdict"]) == "ARRIVED"
		if good:
			clean += 1
		rows.append("%d %s: %s, contacts %d, loose %d, last_bit %.2f" % [k, pr.get("why", ""), r["verdict"], (r["contacts"] as Array).size(),
			(r["loose"] as Array).size(), float(r["last_bit"])])
		_row({"case": "calib", "pair": k, "why": pr.get("why", ""), "verdict": r["verdict"], "contacts": _eps(r["contacts"]),
			"loose": _eps(r["loose"]), "last_bit": _r(float(r["last_bit"])), "time_s": _r(float(r["time_s"]) if r.has("time_s") else -1.0)})
		if not good:
			await top_view("calib_%d" % k, (a + b) * 0.5, maxf(14.0, _flat(a, b) + 6.0), Array(r.get("path", [])).map(func(v): return _a(v)), [], [a, b])
	for l in rows:
		t.log_line("nav calib: " + l)
	t.check(clean == pairs.size(), "cw_nav_calib: the reference legs (S1 + S3's ten frozen pairs) with the real routed helper and the 0.45 profile: %d / %d ARRIVED with 0 contacts" % [clean, pairs.size()])


func _eps(a: Array) -> Array:
	return a.map(func(e): return {"body": e["body"], "ticks": e["ticks"], "point": _a(e["point"]), "normal": _a(e["normal"]),
		"tick0": e["tick0"], "tick1": e["tick1"], "ms0": e["ms0"], "ms1": e["ms1"]})


## A3: S2 chained: leg A (step 11's end -> the shell stand) then leg B FROM LEG A'S REAL END (-> the throw stand), the
## real P1 routed helper, crouched; then P2's real routed pad helper on its own leg; then P2 carrying the box (handed
## at its hold point: declared) back round. Plant nav_tight (player profile 0.30 < the body 0.34) -> ARRIVED WITH
## CONTACT.
func _case_clear() -> void:
	var s2: Dictionary = cases.get("s2", {})
	await _place_s2_scene()
	var stand := t.tw_shell_stand()
	var throw := t.tw_throw_stand()
	var sh := t._tw_shell()
	t.log_line("nav clear: shell %s at %s, stand %s, throw stand %s" % [sh.name if sh else "none", _s(t.tw_shell_at()), _s(stand), _s(throw)])
	t.key(KEY_CTRL, true)
	await t.physics_frames(6)
	var ra := await t.nav_walk_to(t.p1(), stand, "s2 leg A", float(s2.get("arrive", 0.4)), 15.0)
	var rb := await t.nav_walk_to(t.p1(), throw, "s2 leg B", 0.5, 15.0)
	t.key(KEY_CTRL, false)
	await t.physics_frames(6)
	for r in [ra, rb]:
		_row({"case": "clear", "leg": r["what"], "verdict": r["verdict"], "contacts": _eps(r["contacts"]), "loose": _eps(r["loose"]),
			"last_bit": _r(float(r.get("last_bit", 0.0))), "time_s": _r(float(r.get("time_s", -1.0))), "start": _a(r["start"]),
			"end": _a(r.get("end", Vector3.ZERO)), "shot": r.get("shot", "")})
	await top_view("clear_p1", (stand + throw) * 0.5, 14.0, Array(rb.get("path", [])).map(func(v): return _a(v)), [], [stand, throw])
	t.check(String(ra["verdict"]) == "ARRIVED" and String(rb["verdict"]) == "ARRIVED",
		"cw_nav_clear: P1's real routed helper, leg A then leg B from A's real end, crouched: %s / %s (contacts %d / %d, loose %d / %d)" % [
		ra["verdict"], rb["verdict"], (ra["contacts"] as Array).size(), (rb["contacts"] as Array).size(), (ra["loose"] as Array).size(), (rb["loose"] as Array).size()])
	# P2, its real routed pad helper: its step-12 spot -> beside the throw stand (round the chimney's side)
	var p2 := t.p2()
	var p2_goal := throw + (throw - stand).normalized().cross(Vector3.UP) * 1.5
	p2_goal.y = Landscape.ground(p2_goal.x, p2_goal.z)
	var rc := await t.nav_walk_to(p2, p2_goal, "s2 P2 pad", 0.6, 15.0, true)
	_row({"case": "clear", "leg": "P2 pad", "verdict": rc["verdict"], "contacts": _eps(rc["contacts"]), "loose": _eps(rc["loose"])})
	t.check(String(rc["verdict"]) == "ARRIVED", "cw_nav_clear_p2: P2's real routed pad helper round the chimney's side: %s (contacts %d, loose %d)" % [
		rc["verdict"], (rc["contacts"] as Array).size(), (rc["loose"] as Array).size()])
	# P2 carries the box back to its step-12 spot (a clean control: an item held out in front on a routed leg)
	var bx: CardboardBox = null
	for b in t._cw().boxes:
		if is_instance_valid(b) and String(b.name) == "TowerBox2":
			bx = b
	if bx != null:
		# F2: picked up by P2's own input (the box set on the ground in front of it: declared), was: put in its hands
		await _hand(p2, bx)
		var back := _v(s2["p2"])
		# C1: the carry routed on the "carry" profile (the box's reach in front); F2 saw the player profile's route brush
		# the barrel with the box every run (plant carry_profile_off brings that back)
		var rd := await t.nav_walk_to(p2, back, "s2 P2 carry", 0.6, 15.0, true, "carry")
		_row({"case": "clear", "leg": "P2 carry", "verdict": rd["verdict"], "contacts": _eps(rd["contacts"]), "loose": _eps(rd["loose"]),
			"item_lost": rd["item_lost"]})
		await top_view("clear_p2", (p2_goal + back) * 0.5, 14.0, Array(rd.get("path", [])).map(func(v): return _a(v)), [], [p2_goal, back])
		t.check(String(rd["verdict"]) == "ARRIVED" and not bool(rd["item_lost"]) and p2.held == bx,
			"cw_nav_carry: P2 carrying the box on a routed leg round the chimney: %s, box still held %s (contacts %d, held contacts %d; profile %s r %.2f)" % [
			rd["verdict"], p2.held == bx, (rd["contacts"] as Array).size(), (rd.get("held_contacts", []) as Array).size(), rd.get("profile", "?"),
			float(rd.get("radius", -1.0))])
		t.log_line("nav clear: before the drop")
		if p2.held != null:
			p2.drop_held()
		await t.wait(0.5)
		t.log_line("nav clear: 0.5 s after the drop")


## F1 (notes/adopt/build_F1.md): the LIVE routed step (LiveControl._do "walk" with "route": "nav", the entry a walk
## step uses) with the held / worn box observed every tick. Declared setup (never claimed as proven): the players and a
## loose box placed by code; F2: the box set on the ground in front of P2 (code), then picked up by P2's own input
## (look by stick, the pad's X: _hand). The controls:
##  1 a box-only brush: P2 carrying, a straight line 0.70 m off the chimney's face with the chimney on P2's right (the
##    body clears it by 0.36 m; the box, held 0.42 m to the right and 0.95 m wide, overlaps the face by ~0.2 m): the
##    step FAILS on the box's own contact with the chimney (plant box_contact_ignored: never counted)
##  2 a loose blocker: P1 on S1's open line with a loose box on it: the step FAILS (loose), and every re-contact with
##    that box (pushed ahead, caught up with) is its own episode: >= 2 episodes
##  3 a clean carry + turn + ramp: P2 carrying from beside the ramp's foot, turning onto it and up: exact ARRIVED
##    (F1 run 1 found the tower ramp scrapes; the clean leg became a ground slope, 70 deg turn first)
##  4 (F2) the tower ramp carry: the box caught on the ramp's side, flagged OBSTRUCTED (plant box_obstruct_ignored)
## Every leg: ticks observed == elapsed (plant observe_skip_on_shot: the first contact's picture pauses the observer).
## F2: every leg and pickup turns the player only by its look input (cw_nav_turn_input; plant instant_turn).
func _case_held() -> void:
	var cw := t._cw()
	var lc := LiveControl.new(t)
	var p2 := t.p2()
	await t.p2_pad()                           # F2: P2 is the pad player from the start (the pickups use its X button)
	hand_turns.clear()
	var np2 := await t.nav_player_patch()      # the player's map ready BEFORE a loose box moves (loose boxes are never in it)
	var far := cw.tower_xf.origin + (cw.layby - cw.tower_xf.origin).normalized() * 60.0
	far.y = Landscape.ground(far.x, far.z)
	await t.place_player(t.p1(), far + Vector3(0, 0.3, 0), 0.0)
	await t.place_player(p2, far + Vector3(3.0, 0.3, 0), 0.0)
	var bx := _tower_box("TowerBox2")
	var ticks: Array[String] = []
	var ticks_ok := true
	var leg_turns: Array = []                  # F2: each live leg's turn watch [leg, summary]
	# --- 1: the box-only brush
	var br := _brush_line(np2)
	if br.is_empty() or bx == null:
		t.check(false, "cw_nav_held_brush: a clear line along the chimney's face found, and TowerBox2 (%s)" % [bx != null])
	else:
		var a: Vector3 = br["a"]
		var b: Vector3 = br["b"]
		var dir: Vector3 = br["dir"]
		await t.place_player(p2, a + Vector3(0, 0.05, 0), atan2(-dir.x, -dir.z))
		await t.wait(0.3)
		await _hand(p2, bx)
		var r1: Dictionary = await lc._do({"do": "walk", "who": 2, "route": "nav", "to": _a(b), "arrive": 0.6, "max": 15.0})
		var n1: Dictionary = r1.get("nav", {})
		var chim := false
		for s in n1.get("held_bodies", []):
			if String(s).begins_with("held:contact:Chimney"):
				chim = true
		t.log_line("nav held: brush reply %s" % str(r1))
		_row({"case": "held", "leg": "brush", "reply": r1})
		t.check(not bool(r1.get("ok", true)) and chim and int(n1.get("contacts", -1)) == 0,
			"cw_nav_held_brush: P2 carrying the box 0.70 m off the chimney's face (the body clear, the box over the face): the live step FAILS on the box's own contact: ok %s, %s, box contacts %s, the player's contacts %d" % [
			r1.get("ok"), n1.get("verdict", "-"), str(n1.get("held_bodies", [])), int(n1.get("contacts", -1))])
		ticks.append("brush %s" % str(n1.get("ticks", [])))
		leg_turns.append(["brush", n1.get("turn", {})])
		ticks_ok = ticks_ok and _ticks_eq(n1)
		if p2.held != null:
			p2.drop_held()
		await t.wait(0.3)
	# --- 2: a loose blocker on P1's open line (S1), its re-contacts each an episode
	var s1: Dictionary = cases.get("s1", {})
	var lb := _tower_box("TowerBox1")
	if s1.is_empty() or lb == null:
		t.check(false, "cw_nav_held_loose: S1 and TowerBox1 found")
	else:
		var la := _v(s1["a"])
		var lz := _v(s1["b"])
		la.y = Landscape.ground(la.x, la.z)
		lz.y = Landscape.ground(lz.x, lz.z)
		await t.place_player(p2, far + Vector3(3.0, 0.3, 0), 0.0)
		if lb.stowed_in != null:
			lb.unstow()
		var mid := la.lerp(lz, 0.5)
		mid.y = Landscape.ground(mid.x, mid.z) + 0.03
		var yaw := atan2(-(lz - la).x, -(lz - la).z)
		lb.global_transform = Transform3D(Basis(Vector3.UP, yaw), mid)
		lb.linear_velocity = Vector3.ZERO
		lb.angular_velocity = Vector3.ZERO
		lb.reset_physics_interpolation()
		await t.place_player(t.p1(), la + Vector3(0, 0.05, 0), yaw)
		await t.wait(0.5)
		var r2: Dictionary = await lc._do({"do": "walk", "who": 1, "route": "nav", "to": _a(lz), "arrive": 0.5, "max": 20.0})
		var n2: Dictionary = r2.get("nav", {})
		var eps: Dictionary = n2.get("episodes_by_body", {})
		var n_box := int(eps.get("player:TowerBox1", 0))
		t.log_line("nav held: loose reply %s; TowerBox1 now %s" % [str(r2), _s(lb.global_position)])
		_row({"case": "held", "leg": "loose", "reply": r2})
		t.check(not bool(r2.get("ok", true)) and int(n2.get("loose", 0)) >= 1,
			"cw_nav_held_loose: a loose box on P1's open line: the live step FAILS (%s, loose episodes %d)" % [n2.get("verdict", "-"), int(n2.get("loose", 0))])
		t.check(n_box >= 2, "cw_nav_held_repeat: each re-contact with the same loose box is its own episode: %d episodes with TowerBox1 (>= 2)" % n_box)
		ticks.append("loose %s" % str(n2.get("ticks", [])))
		leg_turns.append(["loose", n2.get("turn", {})])
		ticks_ok = ticks_ok and _ticks_eq(n2)
		await t.place_player(t.p1(), far + Vector3(0, 0.3, 0), 0.0)
	# --- 3: the clean carry + turn + slope. (Run 1 tried the tower's ramp: carried up it from beside its foot, the box,
	# held 0.42 m right and 0.95 m wide, scrapes the ramp's side for ~1.2 s: a REAL scrape, kept below as a logged
	# finding for part C, not a check.) The clean control: up a ground slope (>= 1 m up), starting turned 70 deg off.
	var sl := _slope_leg(np2)
	if sl.is_empty() or bx == null:
		t.check(false, "cw_nav_held_clean: a clear uphill line (>= 0.5 m up over 9 m) on the player's map found")
	else:
		var st: Vector3 = sl["start"]
		var go: Vector3 = sl["goal"]
		var hd := go - st
		hd.y = 0.0
		var yaw0 := atan2(-hd.x, -hd.z) + deg_to_rad(70.0)
		await t.place_player(p2, st + Vector3(0, 0.05, 0), yaw0)
		await t.wait(0.3)
		await _hand(p2, bx)
		var r3: Dictionary = await lc._do({"do": "walk", "who": 2, "route": "nav", "to": _a(go), "arrive": 0.6, "max": 20.0})
		var n3: Dictionary = r3.get("nav", {})
		t.log_line("nav held: clean carry reply %s; P2 at %s, holds %s" % [str(r3), _s(p2.global_position),
			p2.held.name if p2.held != null else "nothing"])
		_row({"case": "held", "leg": "clean carry", "reply": r3})
		await t.shot("nav_held_clean_end")
		t.check(bool(r3.get("ok", false)) and String(n3.get("verdict", "")) == "ARRIVED" and int(n3.get("held", -1)) == 0 \
				and not bool(n3.get("item_lost", true)) and p2.held == bx,
			"cw_nav_held_clean: P2 carrying the box, turning 70 deg and up a ground slope (%.1f m up over %.1f m): the live step %s, box contacts %d, item kept %s, hold gap max %.2f m" % [
			go.y - st.y, _flat(st, go), n3.get("verdict", "-"), int(n3.get("held", -1)), p2.held == bx, float(n3.get("hold_gap_max", -1.0))])
		ticks.append("clean %s" % str(n3.get("ticks", [])))
		leg_turns.append(["clean", n3.get("turn", {})])
		ticks_ok = ticks_ok and _ticks_eq(n3)
	# --- 4: the tower ramp carry (F1: a logged finding, the box scrapes the ramp's side). F2: with the turn made by the
	# stick it is also the held box OBSTRUCTED control: the box caught on the ramp's side, held back far from the hands
	# and not closing in (run 2: 1.58 m, run 3: 1.22 m, both flagged; plant box_obstruct_ignored: never flagged). A scatter
	# trunk was tried first (F2 run 3): the box slid off its round side, 0.57 m at most, never held back.
	var rp := _ramp_leg(np2)
	if rp.is_empty() or bx == null:
		t.check(false, "cw_nav_held_obstruct: the tower ramp's carry leg found, and TowerBox2 (%s)" % [bx != null])
	else:
		var st2: Vector3 = rp["start"]
		var foot: Vector3 = rp["foot"]
		await t.place_player(p2, st2 + Vector3(0, 0.05, 0), atan2(-(foot - st2).x, -(foot - st2).z))
		await t.wait(0.3)
		var got := await _hand(p2, bx)
		var r4: Dictionary = await lc._do({"do": "walk", "who": 2, "route": "nav", "to": _a(rp["goal"]), "arrive": 0.6, "max": 20.0})
		var n4: Dictionary = r4.get("nav", {})
		t.log_line("nav held: FINDING (C's step 10 risk): the box carried up the tower's ramp from beside its foot (turn %.0f deg): %s" % [
			float(rp["turn"]), str(n4)])
		_row({"case": "held", "leg": "ramp obstruct", "reply": r4})
		t.check(got and bool(n4.get("obstructed", false)) and not bool(r4.get("ok", true)),
			"cw_nav_held_obstruct: P2 carrying the box up the tower's ramp from beside its foot (turn %.0f deg): the box caught on the ramp's side, held back far from the hands and not closing in: obstructed %s, the step %s (%s), hold gap max %.2f m, item lost %s, picked up by input %s" % [
			float(rp["turn"]), n4.get("obstructed", false), "FAILS" if not bool(r4.get("ok", true)) else "passes", n4.get("verdict", "-"),
			float(n4.get("hold_gap_max", -1.0)), n4.get("item_lost", "-"), got])
		ticks.append("ramp %s" % str(n4.get("ticks", [])))
		ticks_ok = ticks_ok and _ticks_eq(n4)
		leg_turns.append(["ramp", n4.get("turn", {})])
	if p2.held != null:
		p2.drop_held()
	# the live controller's helpers hold it back (ResumeV1 / StageV2 .lc): break the cycle or they leak at exit
	# (run 4: "10 ObjectDB instances were leaked at exit" failed cw_nav_no_engine_errors)
	lc.rv = null
	lc.sv = null
	lc.mw = null
	t.check(ticks_ok and ticks.size() == 4, "cw_nav_every_tick: every live routed leg observed every physics tick (observed / elapsed): %s" % ", ".join(ticks))
	# F2: the facing changed only by look input, on every live leg and every pickup look; the clean carry's 70 deg turn
	# and the pickups' look-downs made by input (plant instant_turn: the yaw written, no input)
	var tt: Array[String] = []
	var turn_ok := leg_turns.size() == 4 and hand_turns.size() == 3     # legs: brush, loose, clean, ramp; pickups: all but loose
	var clean_deg := 0.0
	for lt in leg_turns + hand_turns.map(func(h): return [h.get("what", "pickup"), h]):
		var s: Dictionary = lt[1]
		var ok := not s.is_empty() and bool(s.get("ok", false))
		turn_ok = turn_ok and ok
		if String(lt[0]) == "clean":
			clean_deg = float(s.get("total_deg", 0.0))
		tt.append("%s: %s %.1f deg, max %.2f a tick, %d sends, %d not from input, %d over cap%s" % [lt[0], "ok" if ok else "BAD",
			float(s.get("total_deg", -1.0)), float(s.get("max_deg", -1.0)), int(s.get("sends", -1)), int(s.get("unexplained", -1)),
			int(s.get("over_cap", -1)), (" (" + String(s.get("first_bad", "")) + ")") if String(s.get("first_bad", "")) != "" else ""])
	for h in hand_turns:
		turn_ok = turn_ok and bool(h.get("picked", false)) and bool(h.get("aimed", false))
	turn_ok = turn_ok and clean_deg >= 55.0
	t.check(turn_ok, "cw_nav_turn_input: every live leg and pickup turned the player only by its own look input (<= %.0f deg a tick, every change explained by a mouse move or the stick), the clean carry's turn %.0f deg (>= 55), %d / 3 pickups by input: %s" % [
		rad_to_deg(PlayTest.TURN_TICK_CAP), clean_deg, hand_turns.filter(func(h): return bool(h.get("picked", false))).size(), "; ".join(tt)])


func _ticks_eq(n: Dictionary) -> bool:
	var tk: Array = n.get("ticks", [])
	return tk.size() == 2 and int(tk[0]) == int(tk[1]) and int(tk[0]) > 0


func _tower_box(nm: String) -> CardboardBox:
	for b in t._cw().boxes:
		if is_instance_valid(b) and String(b.name) == nm:
			return b
	return null


## F2: the box picked up by the player's own input from a declared reachable start. Declared (code): the box set
## upright on the ground 1.3 m in front of the player, square to its view, settled 0.6 s. Real input: the player looks
## at it by its own mouse / right stick (look_at_input, watched) and presses interact (E, or a pad player's X).
## The look's turn watch goes into hand_turns (cw_nav_turn_input). Returns true when the box is in the hands.
var hand_turns: Array = []


func _hand(p: PlayerRig, b: CardboardBox) -> bool:
	if p.held != null:
		p.drop_held()
	if b.stowed_in != null:
		b.unstow()
	var fwd := Vector3(-sin(p.yaw), 0, -cos(p.yaw))
	var at := p.global_position + fwd * 1.3
	at.y = Landscape.ground(at.x, at.z) + 0.02
	b.global_transform = Transform3D(Basis(Vector3.UP, p.yaw), at)
	b.linear_velocity = Vector3.ZERO
	b.angular_velocity = Vector3.ZERO
	b.reset_physics_interpolation()
	await t.wait(0.6)
	var lt: Dictionary = await t.look_at_input(p, b.global_position + Vector3.UP * CardboardBox.SIZE.y * 0.5)
	if p.dev.kind == InputDevice.Kind.PAD:
		await t.pad_tap(JOY_BUTTON_X)
	else:
		await t.tap(KEY_E)
	await t.wait(1.0)
	lt["what"] = "P%d picks up %s" % [p.index + 1, b.name]
	lt["picked"] = p.held == b
	hand_turns.append(lt)
	t.log_line("nav held: P%d picked up %s by input (%s): %s" % [p.index + 1, b.name, "pad X" if p.dev.kind == InputDevice.Kind.PAD else "E",
		p.held == b])
	return p.held == b


## F1 control 1's line: along a chimney face, 0.70 m off it, the chimney on the walker's right, 2.5 m before and 2 m
## past the face; clear of anything but the chimney and the ground (a 1.6 m wide, 1.8 m tall box swept along it), both
## ends on the player's map.
func _brush_line(np2: NavPatch) -> Dictionary:
	var chp := _piece("Chimney")
	if chp.is_empty() or np2 == null:
		return {}
	var nd := chp["node"] as Node3D
	var sz: Vector3 = chp["size"]
	var space := nd.get_world_3d().direct_space_state
	for ax in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var nw: Vector3 = nd.global_transform.basis * ax
		nw.y = 0.0
		nw = nw.normalized()
		var half_out: float = absf(ax.x) * sz.x * 0.5 + absf(ax.z) * sz.z * 0.5
		var half_len: float = absf(ax.z) * sz.x * 0.5 + absf(ax.x) * sz.z * 0.5
		var face: Vector3 = nd.global_position + nw * half_out
		var dir := nw.cross(Vector3.UP).normalized()
		var a := face + nw * 0.7 - dir * (half_len + 2.5)
		var b := face + nw * 0.7 + dir * (half_len + 2.0)
		a.y = Landscape.ground(a.x, a.z)
		b.y = Landscape.ground(b.x, b.z)
		var bad: Array[String] = []
		var n := int(a.distance_to(b) / 0.5)
		var bs := BoxShape3D.new()
		bs.size = Vector3(1.6, 1.8, 0.5)
		for k in n + 1:
			var w := a.lerp(b, float(k) / float(n)) - nw * 0.1
			w.y = Landscape.ground(w.x, w.z) + 1.1
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = bs
			q.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), w)
			for h in space.intersect_shape(q, 8):
				var hn := String((h["collider"] as Node).name) if h["collider"] is Node else "?"
				if not hn.begins_with("Chimney") and hn != "Terrain" and not bad.has(hn):
					bad.append(hn)
		var on_a := _flat(np2.closest("player", a), a)
		var on_b := _flat(np2.closest("player", b), b)
		t.log_line("nav held: brush face %s: face half length %.2f, line %s -> %s, in the way %s, off the map %.2f / %.2f m" % [
			str(ax), half_len, _s(a), _s(b), str(bad), on_a, on_b])
		if bad.is_empty() and half_len >= 0.4 and on_a < 0.25 and on_b < 0.25:
			return {"a": a, "b": b, "dir": dir, "face": face, "nw": nw}
	return {}


## F1 control 3: the steepest clear uphill line in the patch: starts every 6 m within 18 m of the patch's middle, 8
## ways, 9 m long, >= 1 m up; both ends on the player's map, the path ending at the goal and no longer than 1.15 x the
## line; nothing but the ground in a 2.0 m wide, 1.7 m tall box swept along it (shifted 0.3 m right: the held box).
func _slope_leg(np2: NavPatch) -> Dictionary:
	if np2 == null:
		return {}
	var space := t.p2().get_world_3d().direct_space_state
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.0, 1.7, 0.5)
	var best := {}
	var tried := 0
	var top := -INF
	for i in range(-3, 4):
		for j in range(-3, 4):
			var st := np2.centre + Vector3(i * 6.0, 0, j * 6.0)
			st.y = Landscape.ground(st.x, st.z)
			if _flat(np2.closest("player", st), st) > 0.2:
				continue
			for k in 8:
				var dir := Vector3(cos(k * PI / 4.0), 0, sin(k * PI / 4.0))
				var go := st + dir * 9.0
				go.y = Landscape.ground(go.x, go.z)
				var gain := go.y - st.y
				top = maxf(top, gain)
				if gain < 0.5 or (not best.is_empty() and gain <= float(best["gain"])):
					continue
				tried += 1
				if _flat(np2.closest("player", go), go) > 0.2:
					continue
				var pth := np2.path("player", st, go)
				if pth.size() < 2 or _flat(pth[pth.size() - 1], go) > 0.3:
					continue
				var plen := 0.0
				for m in range(1, pth.size()):
					plen += _flat(pth[m - 1], pth[m])
				if plen > 9.0 * 1.15:
					continue
				var clear := true
				var right := dir.cross(Vector3.UP)
				for m in 19:
					var w := st.lerp(go, m / 18.0) + right * 0.3
					w.y = Landscape.ground(w.x, w.z) + 1.15
					var q := PhysicsShapeQueryParameters3D.new()
					q.shape = bs
					q.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), w)
					for h in space.intersect_shape(q, 8):
						var hn := String((h["collider"] as Node).name) if h["collider"] is Node else "?"
						if hn != "Terrain":
							clear = false
					if not clear:
						break
				if clear:
					best = {"start": st, "goal": go, "gain": gain}
	t.log_line("nav held: slope leg: the steepest 9 m line in the patch %.2f m up; %d lines >= 0.5 m tried, picked %s" % [top, tried, "none" if best.is_empty() else "%s -> %s, %.2f m up" % [
		_s(best["start"]), _s(best["goal"]), float(best["gain"])]])
	return best


## F1 control 3's leg: from 3.5 m beside the ramp's foot (and 2 m beyond it) to 18 % of the way up the ramp; the side
## whose start is on the player's map and whose path ends at the goal; the turn = the angle between the first heading
## (start -> foot) and the ramp's way up.
func _ramp_leg(np2: NavPatch) -> Dictionary:
	var cw := t._cw()
	if np2 == null:
		return {}
	var foot := cw.ramp_point(1.0)
	var goal := cw.ramp_point(0.82)
	var upw := goal - foot
	upw.y = 0.0
	upw = upw.normalized()
	var side := upw.cross(Vector3.UP).normalized()
	for s in [1.0, -1.0]:
		var st: Vector3 = foot - upw * 2.0 + side * 3.5 * s
		st.y = Landscape.ground(st.x, st.z)
		var pth := np2.path("player", st, goal)
		var eg := _flat(pth[pth.size() - 1], goal) if pth.size() > 0 else INF
		var on_s := _flat(np2.closest("player", st), st)
		var h0 := foot - st
		h0.y = 0.0
		var turn := rad_to_deg(h0.normalized().angle_to(upw))
		t.log_line("nav held: ramp leg side %+.0f: start %s, foot %s, goal %s (%.1f m up), path %d points ending %.2f m off, start off the map %.2f m, turn %.0f deg" % [
			s, _s(st), _s(foot), _s(goal), goal.y - st.y, pth.size(), eg, on_s, turn])
		if pth.size() >= 2 and eg < 0.3 and on_s < 0.25:
			return {"start": st, "goal": goal, "foot": foot, "turn": turn}
	return {}


## A5: S8 (the boat top: on the map, its own island) refused by the real helper before any input, timed from BEFORE
## the query; a reachable near-edge goal (inside the map's margin by the chimney) needs the straight finish.
## Plants: nav_lastbit_any (the finish at any distance: S8 walks) / nav_lastbit_off (no finish: the near goal SHORT).
func _case_lastbit() -> void:
	var s8: Dictionary = cases.get("s8", {})
	var a := _v(s8["a"])
	var b := _v(s8["b"])
	a.y = Landscape.ground(a.x, a.z)
	await t.place_player(t.p1(), a + Vector3(0, 0.05, 0), 0.0)
	await t.wait(0.4)
	var m0 := t.p1().global_position
	var r := await t.nav_walk_to(t.p1(), b, "s8 boat top", 0.4, 10.0)
	var w_after := Input.is_physical_key_pressed(KEY_W)
	await t.wait(0.5)
	var moved := _flat(t.p1().global_position, m0)
	t.key(KEY_W, false)
	_row({"case": "lastbit", "leg": "s8", "verdict": r["verdict"], "refuse_ms": r.get("refuse_ms", -1.0), "refuse_game_ms": r.get("refuse_game_ms", -1),
		"moved": _r(moved), "path_end_gap": _r(float(r.get("path_end_gap", INF)))})
	t.check(String(r["verdict"]) == "NO PATH" and int(r.get("refuse_game_ms", 99)) == 0 and moved < 0.05 and not w_after,
		"cw_nav_no_path: the boat top refused by the real helper in the query's own tick (%s ms wall, %s game ms from before the query), no input, %.2f m moved" % [
		str(r.get("refuse_ms", "-")), str(r.get("refuse_game_ms", "-")), moved])
	# the near-edge goal: off the chimney's open face, inside the map's margin. The live player map (the bench's own
	# handle was freed with the last patch: every query on it answered nothing)
	np = await t.nav_player_patch()
	var chp := _piece("Chimney")
	var nd := chp["node"] as Node3D
	var sz: Vector3 = chp["size"]
	var pick := {}
	for ax in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var nw: Vector3 = nd.global_transform.basis * ax
		nw.y = 0.0
		nw = nw.normalized()
		var face: Vector3 = nd.global_position + nw * (absf(ax.x) * sz.x * 0.5 + absf(ax.z) * sz.z * 0.5)
		# the map's edge sits ~0.6 m off a face (the 0.45 profile radius is ceiled to the 0.2 m cell); the body (0.34 m)
		# can still stand 0.36 m off it: goals in that band are reachable only by the straight finish
		var d := 0.44
		var seen: Array = []
		while d >= 0.355:
			var g := face + nw * d
			g.y = Landscape.ground(g.x, g.z)
			var st := face + nw * 4.5
			st.y = Landscape.ground(st.x, st.z)
			var cg := _flat(np.closest("player", g), g)
			var pth := np.path("player", st, g)
			var eg := _flat(pth[pth.size() - 1], g) if pth.size() > 0 else INF
			seen.append("%.2f:%.2f/%.2f" % [d, cg, eg])
			if cg >= 0.18 and eg >= 0.18 and eg <= 0.65 and _flat(np.closest("player", st), st) < 0.2:
				pick = {"goal": g, "start": st, "d": d, "gap": eg}
				break
			d -= 0.01
		t.log_line("nav lastbit: face %s, d:closest/path-end gaps %s" % [str(ax), str(seen)])
		if not pick.is_empty():
			break
	if pick.is_empty():
		t.check(false, "cw_nav_lastbit: a near-edge goal by the chimney (0.36-0.44 m off a face, 0.18-0.65 m off the map) exists")
		return
	await t.place_player(t.p1(), (pick["start"] as Vector3) + Vector3(0, 0.05, 0), 0.0)
	await t.wait(0.3)
	var r2 := await t.nav_walk_to(t.p1(), pick["goal"], "near edge", 0.15, 10.0)
	_row({"case": "lastbit", "leg": "near edge", "verdict": r2["verdict"], "d": pick["d"], "gap": _r(float(pick["gap"])),
		"last_bit": _r(float(r2.get("last_bit", 0.0))), "contacts": _eps(r2["contacts"])})
	await top_view("lastbit_near", pick["goal"], 8.0, Array(r2.get("path", [])).map(func(v): return _a(v)), [], [pick["start"], pick["goal"]])
	t.check(String(r2["verdict"]) == "ARRIVED" and float(r2.get("last_bit", 0.0)) > 0.05,
		"cw_nav_lastbit: a reachable goal %.2f m off the chimney's face (the path ends %.2f m short) reached by the straight finish: %s, last_bit %.2f, contacts %d" % [
		float(pick["d"]), float(pick["gap"]), r2["verdict"], float(r2.get("last_bit", 0.0)), (r2["contacts"] as Array).size()])


func _case_s1() -> void:
	var s1: Dictionary = cases.get("s1", {})
	if s1.is_empty():
		t.check(false, "nav S1: frozen in nav_cases.json")
		return
	var a := _v(s1["a"])
	var b := _v(s1["b"])
	a.y = Landscape.ground(a.x, a.z)
	b.y = Landscape.ground(b.x, b.z)
	for mode in ["NAV", "BASELINE"]:
		await t.place_player(t.p1(), a + Vector3(0, 0.05, 0), atan2(-(b - a).x, -(b - a).z) + 0.6)
		await t.wait(0.4)
		var r: Dictionary
		if mode == "NAV":
			r = await follow(b, 0.5, 20.0, false, "s1_nav")
		else:
			r = await baseline_walk(b, 0.5, 20.0, false, "s1_base")
		r["case"] = "S1"
		r["mode"] = mode
		_row(r)
		t.check(r["verdict"] == "ARRIVED", "nav S1 %s: the open leg beside B3 arrives within the deadline" % mode)
		await top_view("s1_" + mode.to_lower(), (a + b) * 0.5, 16.0, r.get("path", []), r.get("trail", []), [a, b])


func _case_s2() -> void:
	var s2: Dictionary = cases.get("s2", {})
	var goal := t.tw_shell_stand()
	t.log_line("nav S2: shell %s, stand %s (frozen: %s)" % [_s(t.tw_shell_at()), _s(goal), str(s2.get("shell_stand", "-"))])
	if s2.has("shell_stand") and _flat(goal, _v(s2["shell_stand"])) > 0.05:
		t.check(false, "nav S2: the shell stand matches the frozen one (%s vs %s)" % [_s(goal), str(s2["shell_stand"])])
		return
	var a := _v(s2["p1"])
	var throw := t.tw_throw_stand()
	var sh := t._tw_shell()
	if sh != null:
		var chp := _piece("Chimney")
		var sl := (chp["node"] as Node3D).global_transform.affine_inverse() * sh.global_position
		t.log_line("nav S2: the shell %s is %.2f m outside the chimney's footprint (0 = inside), chimney-local (%.2f, %.2f, %.2f), chimney size %s" % [
			sh.name, _rect_gap(chp, sh.global_position), sl.x, sl.y, sl.z, str(chp["size"])])
	t.log_line("nav S2: the shell %s; leg A %s -> the shell stand %s (%.1f m); leg B the shell stand -> the throw stand %s (%.1f m)" % [
		sh.name if sh != null else "none", _s(a), _s(goal), _flat(a, goal), _s(throw), _flat(goal, throw)])
	# leg A (A7 as written): step 11's real end -> the shell stand, arrive 0.4 (make_tower.py step 12's first walk)
	# leg B (the leg take 2 really stuck on, from its log): the shell stand -> the throw stand, arrive 0.5
	for leg in ["A", "B"]:
		var from := a if leg == "A" else goal
		var to := goal if leg == "A" else throw
		var arr := float(s2.get("arrive", 0.4)) if leg == "A" else 0.5
		for mode in ["BASELINE", "NAV"]:
			await _place_s2_scene()
			if leg == "B":
				await t.place_player(t.p1(), from + Vector3(0, 0.05, 0), atan2(-(to - from).x, -(to - from).z))
				await t.wait(0.3)
			t.log_line("nav S2%s %s: P1 at %s yaw %.3f (%.2f m from the chimney), P2 at %s; goal %s (%.1f m straight)" % [leg, mode,
				_s(t.p1().global_position), t.p1().yaw, _rect_gap(_piece("Chimney"), t.p1().global_position) - 0.34,
				_s(t.p2().global_position), _s(to), _flat(t.p1().global_position, to)])
			var tag := "s2%s_%s" % [leg.to_lower(), "nav" if mode == "NAV" else "base"]
			var r: Dictionary
			if mode == "NAV":
				r = await follow(to, arr, float(s2.get("max_s", 15.0)), true, tag)
			else:
				r = await baseline_walk(to, arr, float(s2.get("max_s", 15.0)), true, tag)
			t.key(KEY_CTRL, false)
			r["case"] = "S2" + leg
			r["mode"] = mode
			_row(r)
			await top_view(tag, (from + to) * 0.5, 14.0, r.get("path", []), r.get("trail", []), [from, to])
			if mode == "NAV":
				t.check(r["verdict"] == "ARRIVED" and (r["stalls"] as Array).is_empty(),
					"nav S2%s NAV: crouched to %s within %.1f m, no stall, no hand detour" % [leg, "the shell stand" if leg == "A" else "the throw stand", arr])


## Today's walk helper as the tower walk runs it (LiveControl "walk", who 1): straight at the goal, and on a stall up to
## three 1 s side-steps (D, A, D) before giving up. The first stall = "first obstruction" (the raw helper's result).
func baseline_walk(goal: Vector3, arrive: float, max_s: float, crouch: bool, tag: String) -> Dictionary:
	var p := t.p1()
	var r := {"tag": tag, "goal": _a(goal), "start": _a(p.global_position), "straight": _r(_flat(p.global_position, goal))}
	if crouch:
		t.key(KEY_CTRL, true)
		await t.physics_frames(6)
	var g0 := GameClock._ms
	var trail: Array = []
	var stop := [false]          # (a lambda captures a bool by value: an array is shared)
	var tracker := func() -> void:
		while not stop[0]:
			await t.get_tree().physics_frame
			var q := p.global_position
			if trail.is_empty() or _flat(q, _v(trail[-1])) > 0.25:
				trail.append(_a(q))
	tracker.call()
	var first := {}
	var sidesteps := 0
	var ok := false
	var chim := _piece("Chimney")
	r["first_input_unix"] = Time.get_unix_time_from_system()   # walk_to presses W at once
	t.log_line("nav %s: first input at unix %.2f" % [tag, float(r["first_input_unix"])])
	for k in 4:
		ok = await t.walk_to(p, goal, tag, arrive, max_s)
		if ok:
			break
		if first.is_empty():
			first = {"at": _a(p.global_position), "t": _r((GameClock._ms - g0) / 1000.0), "chimney_gap": _r(_rect_gap(chim, p.global_position) - 0.34)}
			# the side view AT the stall (run 4's was taken after the walk ended: P1 was gone from the spot)
			r["shot_side"] = await t.shot_side("nav_%s_first" % tag, p.global_position, (chim["node"] as Node3D).global_position if not chim.is_empty() else Vector3.INF,
				Vector3(-sin(p.yaw), 0, -cos(p.yaw)), _shots().path_join("%s_side.png" % tag), "nav %s: straight walk, first obstruction at %.1f s" % [tag, float(first["t"])])
		if k == 3:
			break
		await t.hold_physics(KEY_D if k % 2 == 0 else KEY_A, 1.0)
		sidesteps = k + 1
	stop[0] = true
	var min_chim := INF
	for q in trail:
		min_chim = minf(min_chim, _rect_gap(chim, _v(q)) - 0.34)
	r["verdict"] = "ARRIVED" if ok else "STUCK"
	r["first_obstruction"] = first
	r["sidesteps"] = sidesteps
	r["time_s"] = _r((GameClock._ms - g0) / 1000.0)
	r["end"] = _a(p.global_position)
	r["end_gap"] = _r(_flat(p.global_position, goal))
	r["min_chimney"] = _r(min_chim)
	r["trail"] = trail
	t.log_line("nav %s (BASELINE): %s in %.1f s, first obstruction %s, side-steps %d, end %.2f m from the goal, min gap to chimney %.2f m" % [
		tag, r["verdict"], float(r["time_s"]), str(first), sidesteps, float(r["end_gap"]), min_chim])
	return r


func _case_s3() -> void:
	var pairs: Array = cases.get("s3", [])
	if pairs.size() != 10:
		t.check(false, "nav S3: ten pairs frozen in nav_cases.json (found %d)" % pairs.size())
		return
	var arrived := 0
	var space := t.get_tree().get_first_node_in_group("world_root").get_viewport().find_world_3d().direct_space_state
	for k in pairs.size():
		var pr: Dictionary = pairs[k]
		var a := _v(pr["a"])
		var b := _v(pr["b"])
		var row := {"case": "S3", "mode": "NAV", "pair": k + 1, "why": pr.get("why", ""), "a": pr["a"], "b": pr["b"]}
		var oa := on_mesh(a)
		var ob := on_mesh(b)
		row["a_off_mesh"] = _r(oa)
		row["b_off_mesh"] = _r(ob)
		if oa > 0.5 or ob > 0.5:
			# rejected endpoint: what is physically there? (a solid within the player's capsule at that spot)
			var why := []
			for e in [[a, oa, "start"], [b, ob, "end"]]:
				if float(e[1]) <= 0.5:
					continue
				var q := PhysicsShapeQueryParameters3D.new()
				var cap := CapsuleShape3D.new()
				cap.radius = 0.34
				cap.height = 1.72
				q.shape = cap
				q.transform = Transform3D(Basis(), (e[0] as Vector3) + Vector3(0, 0.9, 0))
				q.collision_mask = 1
				var hits := space.intersect_shape(q, 4)
				var names := []
				for h in hits:
					names.append(String((h["collider"] as Node).name))
				why.append("%s %.2f m off the mesh, solid there: %s" % [e[2], e[1], str(names)])
			row["verdict"] = "REJECTED ENDPOINT"
			row["reason"] = "; ".join(why)
			t.log_line("nav S3 pair %d (%s): REJECTED ENDPOINT: %s" % [k + 1, pr.get("why", ""), row["reason"]])
			_row(row)
			continue
		await t.place_player(t.p1(), a + Vector3(0, 0.05, 0), atan2(-(b - a).x, -(b - a).z))
		await t.wait(0.3)
		var r := await follow(b, 0.5, maxf(20.0, _flat(a, b) / 4.3 * 3.0 + 5.0), false, "s3_%d" % (k + 1))
		r.merge(row)
		r["level_ok"] = absf(t.p1().global_position.y - b.y) < 1.0
		if r["verdict"] == "ARRIVED" and r["level_ok"]:
			arrived += 1
		_row(r)
		await top_view("s3_%d" % (k + 1), (a + b) * 0.5, maxf(14.0, _flat(a, b) + 6.0), r.get("path", []), r.get("trail", []), [a, b])
	t.log_line("nav S3: %d / 10 arrived" % arrived)
	t.check(arrived == 10, "nav S3: all ten frozen pairs arrive (%d / 10)" % arrived)


func _case_s4() -> void:
	var s4: Dictionary = cases.get("s4", {})
	var cw := t._cw()
	var cr := cw.creature
	var p2 := t.p2()
	var chim := _piece("Chimney")
	for mode in ["BASELINE", "NAV"]:
		await _place_s2_scene()
		# P1 kept away (A7): 40 m off, behind the keeper's back
		var far := cw.tower_xf.origin + (cw.layby - cw.tower_xf.origin).normalized() * 60.0
		far.y = Landscape.ground(far.x, far.z)
		await t.place_player(t.p1(), far + Vector3(0, 0.3, 0), 0.0)
		await t.place_player(p2, _v(s4["p2"]) + Vector3(0, 0.05, 0), float(s4.get("p2_yaw", 0.0)))
		var agent: NavigationAgent3D = null
		if mode == "NAV":
			agent = NavigationAgent3D.new()
			agent.name = "NavBenchAgent"
			agent.path_desired_distance = 0.5
			agent.target_desired_distance = 0.3
			agent.radius = RADIUS
			agent.height = HEIGHT
			agent.avoidance_enabled = false
			cr.add_child(agent)
			agent.set_navigation_map(await keeper_map())
		cr.nav_agent = agent
		var ks := _v(s4["keeper"])
		cr.global_position = ks + Vector3(0, 0.05, 0)
		var to := p2.global_position - ks
		cr.rotation.y = atan2(-to.x, -to.z)
		cr.velocity = Vector3.ZERO
		cr.reset_physics_interpolation()
		cr.dormant = false
		cr.target = p2
		cr.suspicion = 1.0
		cr.last_noticed = p2.global_position
		cr.state = Creature.State.TAKE
		cr.set("_lost_t", 0.0)
		var side0 := cr.unstick_sidesteps
		var hop0 := cr.unstick_hops
		var caught := [false]
		var cb := func(pl: PlayerRig) -> void:
			if pl == p2:
				caught[0] = true
		cr.took.connect(cb)
		var g0 := GameClock._ms
		var trail: Array = []
		var min_gap := INF
		var states := []
		var lost := ""
		var stall_shot := ""
		var anchor := cr.global_position
		var anchor_ms := g0
		var stalls := 0
		var verdict := "TIMEOUT"
		while (GameClock._ms - g0) < 12000:
			await t.get_tree().physics_frame
			var q := cr.global_position
			if trail.is_empty() or _flat(q, _v(trail[-1])) > 0.25:
				trail.append(_a(q))
			min_gap = minf(min_gap, _rect_gap(chim, q) - Creature.BODY_R)
			var st := "%s target=%s goal=%s" % [Creature.State.keys()[cr.state], (cr.target.name if cr.target != null else "none"), _s(cr.goal_now)]
			if states.is_empty() or String(states[-1]["s"]).get_slice(" ", 0) != st.get_slice(" ", 0):
				states.append({"t": _r((GameClock._ms - g0) / 1000.0), "s": st})
			if caught[0] or p2.taken_grace > 0.0:
				verdict = "CAUGHT"
				break
			if cr.state != Creature.State.TAKE:
				lost = "left TAKE at %.1f s: %s" % [(GameClock._ms - g0) / 1000.0, st]
				verdict = "LOST PURSUIT"
				break
			if cr.unstick_sidesteps > side0 and stall_shot == "":
				# the meaningful stall: _unstick gave up pressing on (1.5 s < 0.4 m) and side-steps now: the picture now
				stall_shot = await t.shot_side("nav_s4_%s_sidestep" % mode.to_lower(), q, (chim["node"] as Node3D).global_position,
					Vector3.FORWARD, _shots().path_join("s4_%s_sidestep_side.png" % mode.to_lower()),
					"nav S4 %s: the keeper's first side-step at %.1f s (TAKE, after P2)" % [mode, (GameClock._ms - g0) / 1000.0])
			if _flat(q, anchor) > STALL_D:
				anchor = q
				anchor_ms = GameClock._ms
			elif GameClock._ms - anchor_ms > STALL_S * 1000.0:
				stalls += 1
				anchor_ms = GameClock._ms
				if stall_shot == "":
					stall_shot = await t.shot_side("nav_s4_%s_stall" % mode.to_lower(), q, (chim["node"] as Node3D).global_position,
						Vector3.FORWARD, _shots().path_join("s4_%s_stall_side.png" % mode.to_lower()),
						"nav S4 %s: the keeper (TAKE, after P2) not moving 2 s" % mode)
		var el := (GameClock._ms - g0) / 1000.0
		cr.took.disconnect(cb)
		var r := {"case": "S4", "mode": mode, "verdict": verdict, "time_s": _r(el), "sidesteps": cr.unstick_sidesteps - side0,
			"hops": cr.unstick_hops - hop0, "stalls_2s": stalls, "min_chimney": _r(min_gap), "states": states, "lost": lost,
			"keeper_start": s4["keeper"], "p2": _a(p2.global_position), "end": _a(cr.global_position), "trail": trail,
			"shot_side": stall_shot}
		t.log_line("nav S4 %s: %s in %.1f s, side-steps %d, hops %d, 2 s stalls %d, min gap to chimney %.2f m; states %s %s" % [
			mode, verdict, el, r["sidesteps"], r["hops"], stalls, min_gap, str(states), lost])
		_row(r)
		var pth: Array = []
		if agent != null:
			pth = Array(agent.get_current_navigation_path()).map(func(v): return _a(v))
		await top_view("s4_" + mode.to_lower(), (ks + _v(s4["p2"])) * 0.5, 16.0, pth, trail, [ks, _v(s4["p2"])])
		# put things back: the keeper asleep, no agent, P2 untaken
		cr.dormant = true
		cr.nav_agent = null
		if agent != null:
			agent.queue_free()
		await t.wait(1.0)
		if mode == "NAV":
			t.check(verdict == "CAUGHT" and r["sidesteps"] == 0 and r["hops"] == 0,
				"nav S4 NAV: the keeper in TAKE goes round the chimney and catches P2, no side-step, no hop")
		# taken: wait the white-out out, then (declared) clear P2's 120 s grace so the next mode can catch it again
		var w0 := GameClock._ms
		while not t.get_tree().get_nodes_in_group("taken").is_empty() and GameClock._ms - w0 < 10000:
			await t.wait(0.25)
		p2.taken_grace = 0.0
		p2.taken_hold = 0.0
		p2.whiteout = 0.0


func _case_s8() -> void:
	var s8: Dictionary = cases.get("s8", {})
	if s8.is_empty():
		t.check(false, "nav S8: frozen in nav_cases.json")
		return
	var a := _v(s8["a"])
	var b := _v(s8["b"])
	a.y = Landscape.ground(a.x, a.z)
	await t.place_player(t.p1(), a + Vector3(0, 0.05, 0), 0.0)
	await t.wait(0.4)
	# the target lies on its intended surface (a ray down hits that piece) and on the mesh
	var space := t.get_tree().get_first_node_in_group("world_root").get_viewport().find_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(b + Vector3(0, 1.0, 0), b - Vector3(0, 1.0, 0), 1))
	var surf := String((hit["collider"] as Node).name) if not hit.is_empty() else "nothing"
	var ob := on_mesh(b)
	var oa := on_mesh(a)
	t.log_line("nav S8: start %s (%.2f m off the mesh), target %s on %s (%.2f m off the mesh; meant: %s)" % [_s(a), oa, _s(b), surf, ob, s8.get("surface", "?")])
	var w0 := Input.is_physical_key_pressed(KEY_W)
	var m0 := t.p1().global_position
	var r := await follow(b, 0.4, 10.0, false, "s8_nav")
	await t.wait(0.5)
	var moved := _flat(t.p1().global_position, m0)
	r["case"] = "S8"
	r["mode"] = "NAV"
	r["surface"] = surf
	r["target_off_mesh"] = _r(ob)
	r["moved"] = _r(moved)
	_row(r)
	t.check(String(surf).begins_with(String(s8.get("surface", "?"))) and ob < 0.3 and oa < 0.3,
		"nav S8: start and target each on their intended surface and on the mesh")
	t.check(r["verdict"] == "NO PATH" and int(r["inputs"]) == 0 and float(r.get("refuse_ms", 999.0)) < 500.0 and moved < 0.05 and not w0,
		"nav S8: a target with no route is refused within 0.5 s, no input sent, no movement")
	await top_view("s8", (a + b) * 0.5, maxf(14.0, _flat(a, b) + 6.0), r.get("path", []), [], [a, b])


# --- pictures and rows ------------------------------------------------------------------------------------------------

func _shots() -> String:
	var d := ProjectSettings.globalize_path(out_dir.path_join("shots"))
	DirAccess.make_dir_recursive_absolute(d)
	return d


func _row(r: Dictionary) -> void:
	r["unix"] = Time.get_unix_time_from_system()
	r["game_ms"] = GameClock._ms
	var path_s := ProjectSettings.globalize_path(out_dir.path_join("result.jsonl"))
	DirAccess.make_dir_recursive_absolute(path_s.get_base_dir())
	var f := FileAccess.open(path_s, FileAccess.READ_WRITE if FileAccess.file_exists(path_s) else FileAccess.WRITE)
	f.seek_end()
	f.store_line(JSON.stringify(r))
	f.close()


## A top-down picture: the baked mesh (cyan), the real footprints of the pieces (yellow), the planned path (red), what
## the mover really did (green), the endpoints (white, magenta). Camera just above the ground (trees above it clipped).
func top_view(tag: String, at: Vector3, size: float, pth: Array, trail: Array, ends: Array) -> String:
	if t.headless:
		return ""
	var world: World3D = t.boot.viewports[0].find_world_3d()
	var im := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var lift := 0.15
	var box := AABB(at - Vector3(size, 50, size) * 0.6, Vector3(size, 100, size) * 1.2)
	var verts := navmesh.get_vertices()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, mat)
	var any := false
	for i in navmesh.get_polygon_count():
		var poly := navmesh.get_polygon(i)
		for k in range(1, poly.size() - 1):
			for v in [verts[poly[0]], verts[poly[k]], verts[poly[k + 1]]]:
				im.surface_set_color(Color(0.1, 0.85, 1.0, 0.28))
				im.surface_add_vertex((v as Vector3) + Vector3.UP * lift)
				any = true
	_ribbon(im, pth.map(func(q): return _v(q)), 0.09, Color(1, 0.1, 0.1, 0.95), lift + 0.05)
	_ribbon(im, trail.map(func(q): return _v(q)), 0.06, Color(0.1, 1, 0.2, 0.95), lift + 0.1)
	for k in ends.size():
		var e: Vector3 = ends[k]
		var col := Color.WHITE if k == 0 else Color(1, 0.2, 1)
		_ribbon(im, [e + Vector3(-0.4, 0, -0.4), e + Vector3(0.4, 0, 0.4)], 0.08, col, lift + 0.15)
		_ribbon(im, [e + Vector3(-0.4, 0, 0.4), e + Vector3(0.4, 0, -0.4)], 0.08, col, lift + 0.15)
	if not any:
		im.surface_add_vertex(at)
		im.surface_add_vertex(at)
		im.surface_add_vertex(at)
	im.surface_end()
	# outlines: the mesh's polygon edges (dark blue), the pieces' real footprints (yellow)
	im.surface_begin(Mesh.PRIMITIVE_LINES, mat)
	for i in navmesh.get_polygon_count():
		var poly := navmesh.get_polygon(i)
		for k in poly.size():
			im.surface_set_color(Color(0.0, 0.2, 0.6, 0.7))
			im.surface_add_vertex(verts[poly[k]] + Vector3.UP * lift)
			im.surface_add_vertex(verts[poly[(k + 1) % poly.size()]] + Vector3.UP * lift)
	for pc in t._cw().pieces:
		var nd := pc["node"] as Node3D
		if nd == null or not is_instance_valid(nd) or not box.has_point(nd.global_position):
			continue
		var sz: Vector3 = pc["size"]
		var cs: Array = [Vector3(-sz.x, 0, -sz.z), Vector3(sz.x, 0, -sz.z), Vector3(sz.x, 0, sz.z), Vector3(-sz.x, 0, sz.z)]
		for k in 4:
			var w1: Vector3 = nd.global_transform * ((cs[k] as Vector3) * 0.5)
			var w2: Vector3 = nd.global_transform * ((cs[(k + 1) % 4] as Vector3) * 0.5)
			im.surface_set_color(Color(1, 0.9, 0.1, 1))
			im.surface_add_vertex(Vector3(w1.x, nd.global_position.y + sz.y * 0.5 + 0.3, w1.z))
			im.surface_add_vertex(Vector3(w2.x, nd.global_position.y + sz.y * 0.5 + 0.3, w2.z))
	# adoption A2: the scatter trunks / rocks NavPatch put in (orange circles, their real radius)
	if np != null:
		for s in np.scatter:
			var o: Vector3 = s["pos"]
			if not box.has_point(o):
				continue
			var rr := float(s["r"])
			for k in 16:
				var a1 := TAU * k / 16.0
				var a2 := TAU * (k + 1) / 16.0
				im.surface_set_color(Color(1, 0.5, 0.0, 1) if s["kind"] == "trunk" else Color(0.8, 0.8, 0.8, 1))
				im.surface_add_vertex(Vector3(o.x + cos(a1) * rr, Landscape.ground(o.x, o.z) + 0.4, o.z + sin(a1) * rr))
				im.surface_add_vertex(Vector3(o.x + cos(a2) * rr, Landscape.ground(o.x, o.z) + 0.4, o.z + sin(a2) * rr))
	im.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var root := t.get_tree().get_first_node_in_group("world_root") as Node
	root.add_child(mi)
	var sv := SubViewport.new()
	sv.size = Vector2i(1024, 1024)
	sv.world_3d = world
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cam := Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = size
	cam.near = 0.05
	cam.far = 40.0
	sv.add_child(cam)
	var lb := Label.new()
	lb.text = "%s  (%.0f m across; cyan = baked mesh, yellow = real pieces, red = path, green = what it did)" % [tag, size]
	lb.position = Vector2(10, 8)
	lb.add_theme_font_size_override("font_size", 18)
	lb.add_theme_color_override("font_color", Color.WHITE)
	lb.add_theme_color_override("font_outline_color", Color.BLACK)
	lb.add_theme_constant_override("outline_size", 6)
	sv.add_child(lb)
	t.add_child(sv)
	var hi := -INF
	for i in 9:
		for j in 9:
			hi = maxf(hi, Landscape.ground(at.x - size * 0.5 + i * size / 8.0, at.z - size * 0.5 + j * size / 8.0))
	cam.global_transform = Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.FORWARD), Vector3(at.x, hi + 6.0, at.z))
	cam.current = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image()
	sv.queue_free()
	mi.queue_free()
	var out := _shots().path_join("%s_top.png" % tag)
	img.save_png(out)
	t.log_line("nav top view: %s" % out)
	return out


func _ribbon(im: ImmediateMesh, pts: Array, w: float, col: Color, lift: float) -> void:
	for k in range(1, pts.size()):
		var a: Vector3 = pts[k - 1]
		var b: Vector3 = pts[k]
		var d := Vector3(b.x - a.x, 0, b.z - a.z)
		if d.length() < 0.001:
			continue
		var n := Vector3(-d.z, 0, d.x).normalized() * w
		var up := Vector3.UP * lift
		for v in [a - n, a + n, b + n, a - n, b + n, b - n]:
			im.surface_set_color(col)
			im.surface_add_vertex((v as Vector3) + up)


# --- small helpers ------------------------------------------------------------------------------------------------------

static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func _r(x: float) -> float:
	return snappedf(x, 0.01) if is_finite(x) else -1.0


static func _a(v: Vector3) -> Array:
	return [_r(v.x), _r(v.y), _r(v.z)]


static func _s(v: Vector3) -> String:
	return "(%.2f, %.2f, %.2f)" % [v.x, v.y, v.z]
