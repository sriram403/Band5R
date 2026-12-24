class_name LevelBuilder
extends "res://scripts/world/LevelLandmarks.gd"

## Assembles the world: terrain, roads, water, scatter, landmarks, sky.
##
## A 4 x 4 km map (design/map_plan_v1.png, checked by tools/gen/layout_check.py,
## which holds a copy of this layout: keep the two in step). x east, z south.
##   Opening: P1's homestead (SW) -> Homestead Lane east through the town ->
##     P2's home -> north to Windmill Junction (J1).
##   The way out: J1 -> Valley Road (long: Mirror Lake, billboard, barn) or
##     Ridge Track (short, steep gravel: lookout, wreck) -> J2 Last Fuel ->
##     Pump House Road -> water works -> the bridge (the gate) -> J3 ->
##     Ghat Road hairpins up to the pass -> Beach Road past the coast
##     watchtower down to Bessi beach and the Five Roses (on the Bessi loop).
##   The way back: Coast Road north (fishing village, salt pans, estuary
##     bridge), west across the north through the old rail tunnel, past the
##     radio mast to Naresh's home.
##   The drive home: West Road south to the homestead; Tower Road branches
##     past the ending watchtower to P2's home.
##
## Placements live in const tables (LevelLayout.gd), so the layout is handcrafted
## data rather than procedural generation. Only the small scatter (trees,
## rocks, bushes) uses a fixed-seed RNG, so the world is identical on every
## run - remembering the route has to be rewarding.
##
## The code is split by job over five files, each extending the one before:
## LevelLayout (the data, shared state, helpers) -> LevelScatter (trees, rocks,
## backdrop) -> LevelPlaces (the greybox places) -> LevelLandmarks (the
## Milestone A landmarks, signs) -> this file (the build order, roads,
## environment, spawns, items).


func build() -> Node3D:
	var t := Time.get_ticks_msec()
	_build_roads()
	t = _lap("roads", t)
	world = Node3D.new()
	world.name = "World"
	world.add_to_group("world_root")
	if grew.is_valid():
		world.child_order_changed.connect(grew)

	world.add_child(_environment())
	world.add_child(_sun())
	var reuse := _kept.size() > 0 and float(_kept["extent"]) == Landscape.EXTENT
	if reuse:
		_restore_grid()
		world.add_child(_kept["terrain"])
	else:
		_kept = {}
		Landscape.cache_open()
		t = _lap("disk cache (%s)" % ("used" if Landscape.cache_hit else "not used"), t)
		world.add_child(Landscape.build_terrain(grew))
	t = _lap("terrain (kept)" if reuse else "terrain", t)
	var lift := 0.0
	for r in network.roads:
		world.add_child(Landscape.build_road(r, lift))
		lift += 0.004
	world.add_child(Landscape.build_river())
	world.add_child(Landscape.build_sea())
	for p in PONDS:
		world.add_child(_pond(p))
	t = _lap("road meshes", t)

	if reuse:
		for n in _kept["scatter_nodes"]:
			world.add_child(n)
		scatter = _kept["scatter"]
		Landscape.scatter_pines = _kept["pines"]
		Landscape.scatter_blobs = _kept["blobs"]
		_kept = {}               # the nodes belong to this world now
	else:
		_scatter()
		Landscape.cache_close()
	t = _lap("scatter (kept)" if reuse else "scatter", t)
	_backdrop()
	_landmarks()
	_signage()
	_items()
	_spawns()
	var wind := NoiseLoop.new()
	wind.name = "Wind"
	wind.kind = NoiseLoop.Kind.WIND
	wind.positional = false
	wind.volume_db = -20.0
	wind.target = 1.0
	world.add_child(wind)
	# forest bed, birds, and water you can hear from the bank
	var amb := Ambience.new()
	amb.name = "Ambience"
	world.add_child(amb)
	for k in range(0, RIVER.size(), 2):
		var rp: Vector2 = RIVER[k]
		amb.add_water(Vector3(rp.x, Landscape.ground(rp.x, rp.y) + 1.0, rp.y), world)
	# lapping all round Mirror Lake's shore (it is too big for one emitter)
	var lake: Vector3 = PONDS[0]["pos"]
	var shore_r := Landscape.pond_water_radius(float(PONDS[0]["radius"]))
	for k in 6:
		var a := TAU * k / 6.0
		var sp := lake + Vector3(cos(a), 0, sin(a)) * shore_r * 0.85
		amb.add_water(Vector3(sp.x, Landscape.ground(sp.x, sp.z) + 1.0, sp.z), world)
	t = _lap("landmarks", t)
	# F7: the mast's finale (after every place its dishes point at exists)
	var mast: RadioMast = CallHome.new() if CallHome.call_home() else RadioMast.new()
	mast.name = "RadioMastFinale"
	world.add_child(mast)
	mast.setup(self)
	# where a creature leaves someone it took (Taken: 150-400 m off): the
	# world never had any, so taken players woke where they stood ("by
	# here"), found walking the F test sheet (2026-10-02). By named places,
	# on the ground 8 m off each.
	var drops := [["windmill", "the windmill"], ["barn", "the old barn"], ["lookout_deck", "the ridge lookout"], ["j2", "Last Fuel"],
		["facility", "the water works"], ["bridge", "the old bridge"], ["j3", "the foot of the ghat"], ["ghat_pass", "the pass"],
		["coast_tower", "the coast watchtower"], ["roses", "the Five Roses"], ["fishing_village", "the fishing village"],
		["salt_gantry", "the salt works gantry"], ["estuary_bridge", "the estuary bridge"], ["tunnel_portal", "the tunnel mouth"],
		["radio_mast", "the radio mast"], ["naresh_home", "Naresh's house"], ["end_tower", "the old watchtower"],
		["p2_home", "P2's house"], ["town_fuel", "the town fuel station"], ["homestead", "the homestead"]]
	for d in drops:
		if not poi.has(d[0]):
			continue
		var at: Vector3 = poi[d[0]] + Vector3(8, 0, 8)
		at.y = _h(at.x, at.z)
		drop_points.append({"pos": at, "near": d[1]})
	# F8: Naresh's home, the tracker, the ending watchtower's lights, the end
	var home := Homecoming.new()
	home.name = "Homecoming"
	world.add_child(home)
	home.setup(self)
	var mood := Mood.new()
	mood.name = "Mood"
	world.add_child(mood)
	var weather := Weather.new()
	weather.name = "Weather"
	world.add_child(weather)
	# spare rolls of tape where people mend things: one roll is used up on one lot of damage (TapeRoll)
	var roll := preload("res://scripts/items/TapeRoll.gd")
	roll.lay(world, world.find_child("HutBench", true, false) as Node3D, Vector3(0.82, 0.89, -0.12), "HutTape")
	for n in world.find_children("BenchTop", "", true, false):
		if n.get_parent().name == "Yard":
			roll.lay(world, n as Node3D, Vector3(-0.44, 0.08, 0.24), "WindmillTape")
			break
	var far := FarDetail.new()
	far.name = "FarDetail"
	world.add_child(far)
	_lap("mast, home, weather", t)
	t = Time.get_ticks_msec()
	far.setup(world)
	_lap("far detail", t)
	t = Time.get_ticks_msec()
	var joined := FarJoin.new()
	joined.name = "FarJoin"
	joined.setup(world)
	world.add_child(joined)
	_lap("far joined", t)
	return world


## D11: the creature, cover and boxes round the coast watchtower.
func _coast_watch() -> void:
	var at: Vector3 = poi["coast_tower"]
	var face := ROSE_CENTRE - at
	face.y = 0.0
	var xf := Transform3D(Basis.looking_at(face, Vector3.UP), at)
	var foot: Vector3 = poi["coast_tower_ramp_foot"]
	var road := network.road("beach_road")
	# the nearest bit of road to the tower (by hand: `nearest` only searches
	# the cells round the point, and the tower stands well off the road)
	var best_i := 0
	for i in road.point_count():
		if road.point(i).distance_to(at) < road.point(best_i).distance_to(at):
			best_i = i
	var arrive := road.point(best_i)
	var off := at - arrive
	off.y = 0.0
	arrive += off.normalized() * (Landscape.ROAD_HALF + 3.0)     # the verge, not the road
	arrive.y = _h(arrive.x, arrive.z)
	poi["coast_arrive"] = arrive
	poi["coast_road_stop"] = road.point(best_i)
	# #7 (spec L0): the lay-by ~90 m out, on the PASS side of the nearest stop (the way you come from), the road
	# sample whose flat distance to the tower is closest to 90 m. The pass side is the end of the road nearer the pass.
	var pass_at: Vector3 = poi.get("ghat_pass", Vector3(1050, 0, -80))
	var step := -1 if road.point(0).distance_to(pass_at) < road.point(road.point_count() - 1).distance_to(pass_at) else 1
	var lay_i := best_i
	var i := best_i
	while i >= 0 and i < road.point_count():
		var dd := Vector2(road.point(i).x - at.x, road.point(i).z - at.z).length()
		var db := Vector2(road.point(lay_i).x - at.x, road.point(lay_i).z - at.z).length()
		if absf(dd - 90.0) < absf(db - 90.0):
			lay_i = i
		if dd > 130.0:
			break
		i += step
	var lay := road.point(lay_i)
	poi["coast_layby"] = lay
	# the way down the road towards the tower (away from the pass) at the lay-by
	var fw := road.forward(lay_i) * float(-step)
	fw.y = 0.0
	poi["coast_layby_fwd"] = fw.normalized()
	var ll := xf.affine_inverse() * lay
	print("[World] coast_layby world (%.1f, %.1f), local (%.1f, %.1f), %.1f m from the tower (road sample %d, pass side step %d)" % [
		lay.x, lay.z, ll.x, ll.z, Vector2(lay.x - at.x, lay.z - at.z).length(), lay_i, step])
	var cw := CoastWatch.new()
	cw.name = "CoastWatch"
	world.add_child(cw)
	cw.layby = lay
	cw.layby_fwd = fw.normalized()
	cw.road = road
	cw.road_from = best_i
	cw.road_dir = -step
	cw.setup(xf, foot, arrive, _h)


## The ground and the scatter (trees, rocks, bushes, their colliders) come out the same on every build, and making
## them is most of the ~4.5 s rebuild (measured 2026-12-19: terrain 1.0 s, scatter 1.9 s). So before the world is
## freed (Main menu, Leave, Load), keep_scenery() lifts them out of it, and the next main-world build puts them
## straight back. A gym in between (the online map) leaves them waiting. Every other part is still built fresh.
const KEPT_SCATTER := ["Trunks", "Pines", "Canopies", "Rocks", "Bushes", "FallenLogs", "Reeds", "Wildflowers",
	"TreeColliders"]
static var _kept: Dictionary = {}


## Called by Boot just before a rebuild. Only a main-world builder keeps anything (a gym's ground is its own).
func keep_scenery() -> void:
	if get_script() != LevelBuilder or world == null:
		return
	var terrain := world.get_node_or_null("Terrain")
	var nodes: Array[Node] = []
	for nm in KEPT_SCATTER:
		var n := world.get_node_or_null(nm)
		if n != null:
			nodes.append(n)
	if terrain == null or nodes.size() != KEPT_SCATTER.size():
		return                   # not a whole set: build fresh next time
	world.remove_child(terrain)
	for n in nodes:
		world.remove_child(n)
	_kept = {"extent": Landscape.EXTENT, "terrain": terrain, "scatter_nodes": nodes, "scatter": scatter,
		"pines": Landscape.scatter_pines, "blobs": Landscape.scatter_blobs,
		# copies: packed arrays are shared, and a gym's build_terrain() resizes these very arrays in place
		"grid": [Landscape.grid_n, Landscape.grid_h.duplicate(), Landscape.grid_road_d.duplicate(),
			Landscape.grid_road_h.duplicate(), Landscape.grid_river_d.duplicate(), Landscape.grid_river_h.duplicate(),
			Landscape.grid_gravel.duplicate(), Landscape.grid_tunnel.duplicate()]}


## The ground's height grid that build_terrain() would have worked out (a gym may have replaced it meanwhile).
func _restore_grid() -> void:
	var g: Array = _kept["grid"]
	Landscape.grid_n = g[0]
	Landscape.grid_h = g[1]
	Landscape.grid_road_d = g[2]
	Landscape.grid_road_h = g[3]
	Landscape.grid_river_d = g[4]
	Landscape.grid_river_h = g[5]
	Landscape.grid_gravel = g[6]
	Landscape.grid_tunnel = g[7]


func _lap(what: String, since: int) -> int:
	var now := Time.get_ticks_msec()
	print("[World] %s %d ms" % [what, now - since])
	# the window answers Windows between the pieces: silent for 5 s it counts as frozen, and Windows lays an
	# empty picture over the loading page (List 6, point 1)
	DisplayServer.force_process_and_drop_events()
	_grew_now()
	return now


func _build_roads() -> void:
	network = RoadNetwork.new()
	Landscape.height_fn = Callable()     # a gym may have set its own ground
	Landscape.EXTENT = WORLD_EXTENT
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--extent="):
			Landscape.EXTENT = a.get_slice("=", 1).to_float()
	Landscape.coast = PackedVector2Array(COAST)
	# Landscape needs ponds and mounds before any road can sample the ground.
	Landscape.setup(null, null, PONDS, MOUNDS + CoastWatch.dune_mounds(COAST_TOWER, ROSE_CENTRE, BEACH_ROAD))
	var base := Landscape.base_height
	_grew_now()

	var loop_pts := PackedVector2Array()
	for p in BESSI_LOOP_SHAPE:
		loop_pts.append(BESSI_CENTRE + p * BESSI_SCALE)
	route = network.add(Route.new(loop_pts, true, base, NAN, NAN, 0, 120.0), "bessi_loop")
	_grew_now()

	var j1h := _pin_height(J1)
	var j2h := _pin_height(J2)
	var j3h := _pin_height(J3)
	var pass_h := _pin_height(GHAT_PASS, 30.0)
	var nar_h := _pin_height(NARESH_JN)
	_grew_now()
	_road("home_lane", HOME_LANE, NAN, j1h)
	_road("valley_road", VALLEY_ROAD, j1h, j2h)
	_road("ridge_track", RIDGE_TRACK, j1h, j2h, "gravel")
	_road("pump_house_road", PUMP_HOUSE_ROAD, j2h, j3h)
	_road("ghat_road", GHAT_ROAD, j3h, pass_h, "asphalt", GHAT_GRADE)
	# Beach Road ends on the Bessi loop: snap its last point to the nearest
	# loop sample and pin the height there so the two meet flush.
	var beach := PackedVector2Array(BEACH_ROAD)
	var jp := _snap(route, beach[beach.size() - 1])
	_grew_now()
	beach.append(Vector2(jp.x, jp.z))
	_road("beach_road", beach, pass_h, jp.y)
	poi["bessi_join"] = jp

	# The Coast Road leaves the loop's north side and runs under Tunnel Hill
	# rather than over it: its profile ignores that hill.
	var coast_r := PackedVector2Array(COAST_ROAD)
	var cp := _snap(route, coast_r[0])
	coast_r.insert(0, Vector2(cp.x, cp.z))
	var th: Dictionary = MOUNDS[TUNNEL_HILL]
	var no_hill := func(x: float, z: float) -> float:
		return base.call(x, z) - _one_mound(th, x, z)
	var cr := network.add(Route.new(coast_r, false, no_hill, cp.y, nar_h, 0, ROAD_SMOOTH_M, ROAD_GRADE), "coast_road")
	_grew_now()
	cr.tunnel.resize(cr.point_count())
	for i in cr.point_count():
		var q := cr.point(i)
		cr.tunnel[i] = 1 if base.call(q.x, q.z) - q.y > TUNNEL_COVER else 0

	var west := PackedVector2Array(WEST_ROAD)
	var wp := _snap(network.road("home_lane"), west[west.size() - 1])
	west.append(Vector2(wp.x, wp.z))
	_road("west_road", west, nar_h, wp.y)
	var tower := PackedVector2Array(TOWER_ROAD)
	var tp0 := _snap(network.road("west_road"), tower[0])
	var tp1 := _snap(network.road("home_lane"), tower[tower.size() - 1])
	tower.insert(0, Vector2(tp0.x, tp0.z))
	tower.append(Vector2(tp1.x, tp1.z))
	_road("tower_road", tower, tp0.y, tp1.y)

	Turning.lay(self)                   # where the lane's cars come from and go to

	var rv := Route.new(PackedVector2Array(RIVER), false, base, NAN, NAN, 40)
	rv.make_monotonic_descending()
	river = rv
	Landscape.setup(network, river, PONDS, MOUNDS + CoastWatch.dune_mounds(COAST_TOWER, ROSE_CENTRE, BEACH_ROAD))
	# + flat ground for the rail tunnel gallery's side passages (they reach past the tunnel's slot)
	Landscape.set_pads(PADS + RailTunnel.fork_pads(network.road("coast_road")))

	poi["j1"] = Vector3(J1.x, j1h, J1.y)
	poi["j2"] = Vector3(J2.x, j2h, J2.y)
	poi["j3"] = Vector3(J3.x, j3h, J3.y)
	poi["ghat_pass"] = Vector3(GHAT_PASS.x, pass_h, GHAT_PASS.y)


func _road(nm: String, pts, pin_a: float, pin_b: float, surface := "asphalt", grade := 0.0) -> Route:
	_grew_now()
	var gravel := surface == "gravel"
	var r := Route.new(PackedVector2Array(pts), false, Landscape.base_height, pin_a, pin_b, 0,
		GRAVEL_SMOOTH_M if gravel else ROAD_SMOOTH_M, grade if grade > 0.0 else (GRAVEL_GRADE if gravel else ROAD_GRADE))
	return network.add(r, nm, surface)


## A junction's level: the mean ground over a disk, so no road has to climb to
## meet a bump the others smooth away.
func _pin_height(p: Vector2, r := 50.0) -> float:
	var tot := 0.0
	var cnt := 0
	for dx in range(-int(r), int(r) + 1, 10):
		for dz in range(-int(r), int(r) + 1, 10):
			if dx * dx + dz * dz <= r * r:
				tot += Landscape.base_height(p.x + dx, p.y + dz)
				cnt += 1
	return tot / cnt


func _one_mound(m: Dictionary, x: float, z: float) -> float:
	var c: Vector3 = m["pos"]
	var d := Vector2(x - c.x, z - c.z).length()
	return float(m["height"]) * (1.0 - smoothstep(0.0, float(m["radius"]), d)) if d < float(m["radius"]) else 0.0


func _spawns() -> void:
	# the van stands under the canvas garage beside the house, nose to the lane
	var home := (world.get_node("Homestead") as Node3D).transform
	var at := home * (HomeYard.TENT + Vector3(0, 0, 0.6))
	at.y = _h(at.x, at.z) + 0.80
	camper_spawn = Transform3D(Basis.looking_at(home.basis.z, Vector3.UP), at)
	poi["camper_spawn"] = camper_spawn.origin

	# the title menu's view: the van under its canvas, right of the menu
	var eye := home * Vector3(-9.5, 0, 29.5)
	eye.y = _h(eye.x, eye.z) + 1.75
	poi["title_eye"] = eye
	poi["title_look"] = home * Vector3(-13.6, 2.2, 13.0)

	# Out on the yard in front of it: the van, the house and the porch in view.
	var look_at := home * Vector3(-8.6, 0, 9.0)
	for k in 2:
		var pos := home * Vector3(-6.6 + k * 1.8, 0, 26.5 + k * 0.8)
		pos.y = _h(pos.x, pos.z) + 0.25
		var to := look_at - pos
		to.y = 0.0
		player_spawns.append(Transform3D(Basis.looking_at(to, Vector3.UP), pos))


## The two roads that lead the wrong way at the start (world/RoadBlock.gd).
## Fence corners are in each block's own frame: [across, along].
func _road_blocks() -> void:
	RoadBlock.place(self, network.road("west_road"), network.road("west_road").point_count() - 22, -1, RoadBlock.TREE, "RoadBlockWest",
		[[[-7.8, 0.6], [-30.0, 4.0], [-78.0, 2.0], [-132.0, 10.0]], [[8.6, 0.4], [34.0, 1.5], [80.0, 2.0], [135.0, 1.0]]])
	var tower := network.road("tower_road")
	RoadBlock.place(self, tower, tower.point_count() - 26, -1, RoadBlock.TRUCK, "RoadBlockTower",
		[[[-7.8, 0.4], [-34.0, 3.0], [-62.0, 0.0]], [[7.8, 0.4], [32.0, 1.5], [70.0, 1.0]]], 1)   # that end stands in plain sight of the lane: fence, no clump (List 4, 33)


func _environment() -> WorldEnvironment:
	var env := Environment.new()
	var sky := Sky.new()
	# clouds from the start (puzzle #3's weather): world/CloudSky.gd; the
	# radiance is redrawn every frame (the clouds drift), kept small
	sky.sky_material = CloudSky.material()
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	# Pure sky ambient, boosted by the saturation grade, turned every large
	# shadow (the plaza under the roses) a deep blue that read as water.
	env.ambient_light_sky_contribution = 0.6
	env.ambient_light_color = Color(0.66, 0.64, 0.62)
	env.ambient_light_energy = 0.55          # keep shadows readable, not milky

	# Linear tonemap plus a small grade keeps the cartoon palette saturated
	# instead of the pastel wash filmic curves give at this light level.
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 0.92
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.22
	env.adjustment_contrast = 1.07
	env.adjustment_brightness = 1.0

	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.68, 0.80, 0.90)
	env.fog_light_energy = 1.0
	env.fog_sun_scatter = 0.15
	env.fog_density = 0.55
	env.fog_sky_affect = 0.0
	env.fog_depth_begin = 260.0
	env.fog_depth_end = 1500.0
	env.fog_depth_curve = 1.6

	env.glow_enabled = true
	env.glow_intensity = 0.18
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.6

	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 1.1
	env.ssao_power = 2.0

	var we := WorldEnvironment.new()
	we.name = "Environment"
	we.environment = env
	return we


func _sun() -> DirectionalLight3D:
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = Color(1.0, 0.965, 0.88)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 150.0
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.045
	sun.shadow_normal_bias = 1.4
	sun.rotation_degrees = Vector3(-46, 128, 0)
	return sun


func _pond(p: Dictionary) -> MeshInstance3D:
	var c: Vector3 = p["pos"]
	var r: float = p["radius"]
	var level := 0.6
	var m := CylinderMesh.new()
	m.top_radius = Landscape.pond_water_radius(r, level)
	m.bottom_radius = m.top_radius
	m.height = 0.12
	m.radial_segments = 48
	# the bowl floor sits `depth` below the ground the lake was carved from
	var rim := Landscape.base_height(c.x, c.z) + float(p["depth"])
	var y := rim - float(p["depth"]) * level
	var mi := Build.node(m, ToonMat.water(), Transform3D(Basis(), Vector3(c.x, y, c.z)), "Pond")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _landmarks() -> void:
	_homestead()
	_windmill(WINDMILL)
	_junction_signpost()
	_mirror_lake_dock()
	_billboard()
	_barn(BARN)
	_lookout(LOOKOUT)
	_wreck()
	_gas_station(GAS_STATION)
	_water_facility(FACILITY)
	_radio_mast(RADIO_MAST)
	_broken_bridge()
	_bridge_hut_and_power()
	var ghat := Ghat.new()
	ghat.name = "Ghat"
	world.add_child(ghat)
	ghat.setup(self)
	_five_roses(ROSE_CENTRE)
	_p2_home()
	_town()
	_roadworks()
	_traffic()
	_lookout(COAST_TOWER, 16.0, "CoastTower", "COAST\nWATCHTOWER", ROSE_CENTRE, "coast_tower")
	_coast_watch()
	_lookout(END_TOWER, 22.0, "EndTower", "OLD\nWATCHTOWER", Vector3(400, 0, -300), "end_tower")
	_beach()
	var bessi := Bessi.new()
	bessi.name = "Bessi"
	world.add_child(bessi)
	bessi.setup(self)
	var ev := Evidence.new()
	ev.name = "Evidence"
	world.add_child(ev)
	ev.setup(self)
	var tasks := BessiTasks.new()
	tasks.name = "BessiTasks"
	world.add_child(tasks)
	tasks.setup(self)
	var storm := StormFront.new()
	storm.name = "StormFront"
	world.add_child(storm)
	storm.setup(self)
	_fishing_village()
	var village := FishingVillage.new()
	village.name = "FishingVillageR1"
	world.add_child(village)
	village.setup(self)
	if FishingVillage.use_harbour():
		world.add_child(preload("res://scripts/world/Harbour.gd").new())
	_salt_pans()
	var pans := SaltPans.new()
	pans.name = "SaltPansR2"
	world.add_child(pans)
	pans.setup(self)
	_road_bridge("coast_road", "estuary_bridge", true)
	_tunnel("coast_road")
	var rail := RailTunnel.new()
	rail.name = "RailTunnelR4"
	world.add_child(rail)
	rail.setup(self)
	_naresh_home()
	_road_blocks()
	_info_board("pump_house_road", 12, -9.0, "LAST FUEL - J2\nPump House Rd north to the\nwater works and the old bridge.\nBESSI is across the river.")
	_info_board("pump_house_road", 150, -10.0, "BESSI WATER CO.\nPump station & cooling works\nAuthorised visitors only")
	# #4: the patrol's pictures on the landmarks, once they all stand
	var relay := world.get_node_or_null("LookoutRelay") as LookoutRelay
	if relay != null:
		relay.mount_plates(self)


## Loose things to pick up. Fuel: one can by the homestead garage for the
## tutorial, and a stash behind the Last Fuel kiosk (the pumps are dead) -
## including one empty can, so players learn to check before lugging.
func _items() -> void:
	# Memory Fragments: one on each route (dock on the valley road, lookout
	# deck on the ridge) plus the shed roof at the water works - with the one
	# the cooling station gives, careful players reach a first Memory Rose.
	_place_fragment("dock", poi["dock"] + Vector3(0, 0.3, 0) + Basis.looking_at(-DOCK_DIR.normalized(), Vector3.UP) * Vector3(0, 0, -14.0))
	_place_fragment("lookout", poi["lookout_deck"] + Vector3(0, 0.25, 0))
	_place_fragment("shed", poi["shed_roof"] + Vector3(0, 0.25, 0), poi["shed_roof"].y - 0.5)
	# crates to stack for the shed roof
	var fac: Node3D = world.get_node("WaterFacility")
	for k in 4:
		var crate := Crate.new()
		crate.name = "Crate%d" % k
		world.add_child(crate)
		var at := fac.transform * Vector3(-1.0 + k * 1.3, 0, -1.9)
		crate.position = Vector3(at.x, _h(at.x, at.z) + 0.3, at.z)
		poi["crate%d" % k] = crate.position

	var home: Node3D = world.get_node("Homestead")
	_place_can(home.transform * Vector3(-6.2, 0, 4.6), FuelCan.CAPACITY, "home_can")
	var station: Node3D = world.get_node("LastFuel")
	_place_can(station.transform * Vector3(2.2, 0, -10.8), FuelCan.CAPACITY, "station_can_a")
	_place_can(station.transform * Vector3(2.8, 0, -10.6), FuelCan.CAPACITY, "station_can_b")
	_place_can(station.transform * Vector3(-3.4, 0, -10.9), 0.0, "station_can_empty")


func _place_fragment(id: String, at: Vector3, min_feet_y := -INF) -> void:
	var f := MemoryFragment.create(id)
	f.min_feet_y = min_feet_y
	world.add_child(f)
	f.position = at
	poi["fragment_" + id] = at


func _place_can(at: Vector3, fill: float, tag: String) -> FuelCan:
	var can := FuelCan.create(fill)
	can.name = "FuelCan_" + tag
	world.add_child(can)
	can.position = Vector3(at.x, _h(at.x, at.z) + 0.05, at.z)
	can.rotation.y = float(tag.length()) * 0.37
	poi[tag] = can.position
	return can
