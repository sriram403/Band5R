extends "res://scripts/world/LevelScatter.gd"

## Part of LevelBuilder (see LevelLayout.gd): the places added with the 4 km
## greybox (Milestone B), as block-outs: houses, the town, P2's and Naresh's
## homes, Bessi beach, the coast places, the road bridges and the rail tunnel.

## A plain house block: walls, a pitched roof, a door facing `face`.
func _house(at: Vector3, face: Vector3, size: Vector3, wall_col: Color, roof_col: Color, nm: String) -> Node3D:
	var pos := at
	pos.y = _h(pos.x, pos.z)
	var root := Node3D.new()
	root.name = nm
	root.position = pos
	var to := face - pos
	to.y = 0.0
	root.basis = Basis.looking_at(-to, Vector3.UP)      # front (+Z) faces `face`
	# The floor lies level with the highest ground at the walls. Where the hill
	# climbs steeply behind, the house is dug into it, so the door stays near the
	# ground in front. A footing fills whatever is left open below.
	var foot := Vector2(size.x, size.z)
	var under := HomeYard.ground_under(self, root, Vector2.ZERO, foot)
	if under.y - under.x > 0.15:
		var ahead := HomeYard.ground_under(self, root, Vector2(0, size.z * 0.5 + 0.5), Vector2(size.x, 1.0))
		root.position.y += minf(under.y, ahead.y + 0.6) + 0.1
	HomeYard.footing(self, root, Vector2.ZERO, foot, 0.0)
	_door_steps(root, size.z * 0.5)
	root.add_child(Build.solid_box(size, ToonMat.make(wall_col), Vector3(0, size.y * 0.5, 0), Vector3.ZERO, "Walls"))
	HomeYard.roof(root, Vector3(0, size.y, 0), size.x, size.z, 0.5)
	var front := size.z * 0.5
	root.add_child(Build.box(Vector3(1.5, 2.5, 0.14), HomeYard.white(), Vector3(0, 1.25, front + 0.02), Vector3.ZERO, "DoorFrame"))
	root.add_child(Build.box(Vector3(1.2, 2.3, 0.2), HomeYard.coal(), Vector3(0, 1.15, front + 0.05), Vector3.ZERO, "Door"))
	root.add_child(Build.box(Vector3(0.15, 0.24, 0.13), HomeYard.lit(), Vector3(0.98, 2.05, front + 0.07), Vector3.ZERO, "DoorLamp"))
	root.add_child(Build.box(Vector3(2.4, 0.16, 1.5), HomeYard.coal(), Vector3(0, 2.75, front + 0.6), Vector3(9, 0, 0), "Hood"))
	for sx in [-1.0, 1.0]:
		HomeYard.window(root, Vector3(sx * size.x * 0.31, 1.55, front + 0.03), Vector2(1.2, 1.1))
		if size.y > 4.5:
			HomeYard.window(root, Vector3(sx * size.x * 0.22, size.y - 0.95, front + 0.03), Vector2(1.0, 0.9), 0.0, false)
	root.add_child(Build.box(Vector3(0.8, 2.6, 0.8), HomeYard.grey(), Vector3(size.x * 0.28 * (1.0 if roof_col.r > 0.5 else -1.0), size.y + 2.4, -0.8), Vector3.ZERO, "Chimney"))
	Build.join(root)
	world.add_child(root)
	return root


## Steps from the ground up to a door in the middle of the front (+Z), where
## the floor is above the ground there. You walk up a slope laid over them.
func _door_steps(root: Node3D, front: float) -> void:
	const TREAD := 0.32
	const LANDING := 1.1
	var n := 0
	var drop := 0.0
	for _k in 4:                       # the ground falls or climbs under the steps: settle on it
		drop = -HomeYard.ground_under(self, root, Vector2(0, front + LANDING + n * TREAD), Vector2(1.9, 0.2)).x
		n = clampi(ceili(drop / 0.18) - 1, 0, 24)
	if drop < 0.15:
		return
	var stone := ToonMat.make(Color(0.56, 0.57, 0.60))
	var rise := drop / (n + 1)
	root.add_child(Build.solid_box(Vector3(2.0, drop + 0.5, LANDING), stone,
		Vector3(0, -(drop + 0.5) * 0.5, front + LANDING * 0.5), Vector3.ZERO, "Landing"))
	for k in n:
		var top := -rise * (k + 1)
		var tall := drop + top + 0.5
		root.add_child(Build.box(Vector3(1.9, tall, TREAD), stone,
			Vector3(0, top - tall * 0.5, front + LANDING + TREAD * (k + 0.5)), Vector3.ZERO, "Step"))
	if n == 0:
		return
	var a := Vector3(0, 0, front + LANDING)
	var c := Vector3(0, -drop, front + LANDING + n * TREAD + 0.2)
	var slope := Basis.looking_at(c - a, Vector3.UP)
	var body := StaticBody3D.new()
	body.name = "StepsBody"
	body.add_child(_box_shape(Vector3(1.9, 0.3, a.distance_to(c)), Transform3D(slope, (a + c) * 0.5 - slope.y * 0.15)))
	root.add_child(body)


func _p2_home() -> void:
	var lane := network.road("home_lane")
	var near := _snap(lane, P2_GATE)
	poi["p2_gate"] = near
	var h := HouseInterior.new()
	h.name = "P2Home"
	h.position = Vector3(P2_HOME.x, _h(P2_HOME.x, P2_HOME.z) + 0.11, P2_HOME.z)   # the lawn behind lies 8 cm higher than here: it came through the floors
	var to := near - h.position
	to.y = 0.0
	h.basis = Basis.looking_at(-to, Vector3.UP)
	h.shed = h.transform.affine_inverse() * Vector3(BigWood.SHED.x, _h(BigWood.SHED.x, BigWood.SHED.y) + 0.11, BigWood.SHED.y)
	world.add_child(h)
	# under the house and the shed in the wood, just below their floors
	HomeYard.footing(self, h, Vector2.ZERO, Vector2(10.4, 8.4), -0.05)
	HomeYard.footing(self, h, Vector2(h.shed.x, h.shed.z), Vector2(5.2, 6.2), h.shed.y - 0.05)
	LongSlide.build(world)             # down the mountain in a bathtub
	SnowYard.build(h)                  # something to do until P1 comes
	SnowballBrow.build(world, Transform3D(Basis(), Vector3(Mountain.LOOKOUT.x, _h(Mountain.LOOKOUT.x, Mountain.LOOKOUT.y), Mountain.LOOKOUT.y)))
	poi["p2_home"] = h.position
	poi["p2_window"] = h.position + h.basis * Vector3(-2.5, 4.65, 4.0)
	# A constructed, drivable approach climbs roughly one metre in five (120 m of it since the mountain) from
	# the lane to the front door. It also gives the handbrake a clear job here.
	# the slab's top face (0.125 above its centre line) sits flush with the road
	# and with the ground at the front door, so there is no lip to walk into
	# it starts at the asphalt's edge: from the lane's middle it climbed half a metre over the lane the cars
	# coming the other way drive in (List 6, 16)
	var road_end := near + to.normalized() * -(Landscape.ROAD_HALF - 0.1) + Vector3.UP * -0.1
	var home_end := h.position + h.basis * Vector3(0, -0.1, 4.8)
	var climb := home_end - road_end
	var run := Vector2(climb.x, climb.z).length()
	var slope := atan2(climb.y, run)
	var along := Vector3(climb.x, 0, climb.z).normalized()
	var slab := Build.solid_box(Vector3(4.6, 0.25, climb.length()), ToonMat.make(Color(0.41, 0.43, 0.43)),
		Vector3.ZERO, Vector3.ZERO, "P2Driveway")
	slab.transform = Transform3D(Basis.looking_at(along, Vector3.UP) * Basis(Vector3.RIGHT, slope),
		(road_end + home_end) * 0.5)
	world.add_child(slab)
	# the flat bit before the door: between the wall and the slab's end lay a gap 0.15 m deep, and whoever came out caught on its edge
	var step := Build.solid_box(Vector3(4.6, 0.25, 0.72), ToonMat.make(Color(0.41, 0.43, 0.43)), Vector3.ZERO, Vector3.ZERO, "P2Doorstep")
	step.transform = Transform3D(h.basis, h.position + h.basis * Vector3(0, -0.11, 4.47))
	world.add_child(step)
	poi["p2_drive_mid"] = slab.position
	MountainEcho.build(self)
	BigWood.build(self, h)
	preload("res://scripts/world/toys/OldLadder.gd").in_wood(self, h)
	CableLift.build(self)


## A few houses along the lane and the town fuel station.
func _town() -> void:
	# someone is home: the lit panes of every house (one shared material) glow under the grey sky
	var pane := HomeYard.lit()
	pane.emission = Color(1.0, 0.64, 0.30)
	pane.emission_energy_multiplier = 0.85
	var lane := network.road("home_lane")
	var cols := [Color(0.90, 0.90, 0.91), Color(0.60, 0.61, 0.64), Color(0.80, 0.81, 0.83), Color(0.42, 0.43, 0.47)]
	var k := 0
	for i in range(82, 480, 22):
		if absi(i - 330) < 20:
			continue           # the town sign's stretch
		var side := 1.0 if k % 2 == 0 else -1.0
		var p := lane.point(i) + lane.right(i) * side * 20.0
		if Vector2(p.x - TOWN_FUEL.x, p.z - TOWN_FUEL.z).length() < 26.0:
			k += 1             # the fuel station's own ground
			continue
		_house(p, lane.point(i), Vector3(8, 5, 7), cols[k % cols.size()], Color(0.62, 0.30, 0.24) if k % 3 else Color(0.34, 0.36, 0.40), "TownHouse%d" % k)
		k += 1
	TownFuel.build(self)               # sets poi["town_fuel"]
	SpeedSign.build(self)
	# the town's cars come from the traffic table (_traffic)


## Every ordinary car from the table, and the one truck waiting in its track
## off the lane up to J1 (it cuts the van up once).
func _traffic() -> void:
	traffic = Traffic.build(world, network, TRAFFIC, self)
	var lane := network.road("home_lane")
	var at := int(lane.nearest(LORRY_AT.x, LORRY_AT.y)["index"])
	Lorry.place(world, lane, at, at + LORRY_RUN, "Lorry")
	poi["lorry"] = lane.point(at)


## The opening puncture, after Town Fuel and before P2's turning.
func _roadworks() -> void:
	Roadworks.build(self)
	WasteBin.build(self)            # the skips beside the road, all along the route


## Bessi beach: irregular coastal casuarina clumps behind the promenade
## (stalls, lamps, boats, car park, bollards, memorial, lighthouse, surf: world/Bessi.gd).
func _beach() -> void:
	var root := Node3D.new()
	root.name = "BessiBeach"
	world.add_child(root)
	var casu_mats: Array[Material] = [
		ToonMat.make(Color(0.24, 0.38, 0.26), 0.03),
		ToonMat.make(Color(0.28, 0.42, 0.28), 0.03),
		ToonMat.make(Color(0.21, 0.34, 0.25), 0.03),
	]
	var trunk := ToonMat.make(C_TRUNK)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261208
	# Natural clumps behind the promenade (never straight rows, clear of road loop,
	# ROSE_CENTRE dune path, and the south car park + approach).
	var clump_specs := [
		[338.0, 72.0, 4], [385.0, 84.0, 5], [435.0, 76.0, 4],
		[485.0, 86.0, 3], [540.0, 72.0, 4], [595.0, 78.0, 3],
		[655.0, 72.0, 4], [728.0, 74.0, 4], [785.0, 72.0, 5],
		[892.0, 68.0, 5],
	]
	for spec in clump_specs:
		var cz: float = float(spec[0])
		var base_in: float = float(spec[1])
		var count: int = int(spec[2])
		var shore := Landscape.coast_inland(0.0, cz)
		var cx := shore - base_in
		for j in count:
			var tx := cx + rng.randf_range(-9.0, 8.0)
			var tz := cz + rng.randf_range(-14.0, 14.0)
			# Keep road, roses dune, car park and approach clear
			if Landscape.road_distance(tx, tz) < 11.0:
				continue
			if Vector2(tx - ROSE_CENTRE.x, tz - ROSE_CENTRE.z).length() < 68.0:
				continue
			if Vector2(tx - BESSI_CARPARK.x, tz - BESSI_CARPARK.z).length() < 26.0:
				continue
			if Vector2(tx, tz).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(tx, tz), Vector2(1816.0, 730.0), Vector2(1840.0, 848.0))) < 14.0:
				continue
			# Keep Naresh's footprint corridor from photo spot to the Five Roses east steps clear
			if not Plant.on("r9_corridor_blocked"):
				var tp2 := Vector2(tx, tz)
				var r_entry := Vector2(ROSE_CENTRE.x + 31.0, ROSE_CENTRE.z + 7.2)
				if tp2.distance_to(Geometry2D.get_closest_point_to_segment(tp2, Bessi.PHOTO_SPOT, Vector2(ROSE_CENTRE.x, ROSE_CENTRE.z))) < 12.5:
					continue
				if tp2.distance_to(Geometry2D.get_closest_point_to_segment(tp2, Bessi.PHOTO_SPOT, r_entry)) < 12.5:
					continue
			var cp := Vector3(tx, _h(tx, tz), tz)
			var h_scale := rng.randf_range(0.75, 1.32)
			var r_scale := rng.randf_range(0.80, 1.25)
			var lean_x := rng.randf_range(-6.0, 6.0)
			var lean_z := rng.randf_range(-5.0, 7.0) # gentle coastal wind lean
			var tree := Node3D.new()
			tree.name = "Casuarina"
			tree.position = cp
			tree.rotation_degrees = Vector3(lean_x, rng.randf_range(0.0, 360.0), lean_z)
			var th := 4.8 * h_scale
			tree.add_child(Build.cyl(0.22 * r_scale, th + 0.6, trunk, Vector3(0, th * 0.5 - 0.3, 0), Vector3.ZERO, 6, "Trunk"))
			var cmat: Material = casu_mats[rng.randi() % casu_mats.size()]
			tree.add_child(Build.cone(1.55 * r_scale, 8.2 * h_scale, cmat, Vector3(0, th + 3.2 * h_scale, 0), Vector3.ZERO, 7, "Crown"))
			# second wispy tier for natural casuarina silhouette
			var ctop := Build.cone(1.15 * r_scale, 5.2 * h_scale, cmat, Vector3(0.15, th + 5.6 * h_scale, -0.1), Vector3(0, 28, 0), 7, "CrownTop")
			ctop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tree.add_child(ctop)
			root.add_child(tree)
	# the memorial, the promenade, the lights and the lighthouse: world/Bessi.gd (E2/E3)
	var bp0 := Vector3(Landscape.coast_inland(0.0, 620.0) - 48.0, 0, 620.0)
	bp0.y = _h(bp0.x, bp0.z)
	poi["beach"] = bp0


func _fishing_village() -> void:
	var root := Node3D.new()
	root.name = "FishingVillage"
	world.add_child(root)
	var c := FISHING_VILLAGE
	var road := network.road("coast_road")
	var face := _snap(road, Vector2(c.x, c.z))
	var cols := [Color(0.62, 0.78, 0.86), Color(0.90, 0.84, 0.64), Color(0.86, 0.62, 0.56)]
	var offs := [Vector3(-14, 0, -20), Vector3(-14, 0, 2), Vector3(-12, 0, 24), Vector3(10, 0, -14)]
	for i in offs.size():
		_house(c + offs[i], face, Vector3(6, 3.4, 5), cols[i % cols.size()], Color(0.40, 0.36, 0.30), "Hut%d" % i)
	# nets drying on poles (the net shed and the jetty: FishingVillage, F3)
	for k in 3:
		var np := c + Vector3(24, 0, -10 + k * 8)
		np.y = _h(np.x, np.z)
		root.add_child(Build.cyl(0.06, 2.4, ToonMat.make(C_WOOD), np + Vector3(0, 1.2, 0), Vector3.ZERO, 5, "NetPole"))
		root.add_child(Build.box(Vector3(0.04, 1.6, 6.0), ToonMat.make(Color(0.30, 0.45, 0.40)), np + Vector3(0, 1.4, 3.0), Vector3.ZERO, "Net"))
	var shore := Landscape.coast_inland(0.0, c.z)
	for k in 3:
		var bp := Vector3(shore - 10.0, 0, c.z - 20.0 + k * 16.0)
		bp.y = _h(bp.x, bp.z)
		root.add_child(Build.box(Vector3(1.8, 0.8, 6.5), ToonMat.make(Color(0.80, 0.30, 0.25) if k != 1 else Color(0.25, 0.45, 0.65)), bp + Vector3(0, 0.4, 0), Vector3(0, 10.0 * k, 0), "Boat"))
	poi["fishing_village"] = Vector3(c.x, _h(c.x, c.z), c.z)


## Salt pans: a grid of shallow white beds between low mud dikes.
func _salt_pans() -> void:
	var root := Node3D.new()
	root.name = "SaltPans"
	var c := SALT_PANS
	c.y = _h(c.x, c.z)
	root.position = c
	world.add_child(root)
	var salt := ToonMat.make(Color(0.93, 0.93, 0.90), 0.0)
	var brine := ToonMat.water(Color(0.62, 0.74, 0.80, 0.9))
	var dike := ToonMat.make(Landscape.MUD)
	for ix in 5:
		for iz in 5:
			var p := Vector3(-30 + ix * 15, 0.05, -30 + iz * 15)
			root.add_child(Build.box(Vector3(13, 0.06, 13), salt if (ix + iz) % 3 else brine, p, Vector3.ZERO, "Pan"))
	for k in 6:
		root.add_child(Build.box(Vector3(1.2, 0.7, 76), dike, Vector3(-37.5 + k * 15, 0.35, 0), Vector3.ZERO, "Dike"))
		root.add_child(Build.box(Vector3(76, 0.7, 1.2), dike, Vector3(0, 0.35, -37.5 + k * 15), Vector3.ZERO, "Dike"))
	# salt heaps and the watchman's hut
	for k in 3:
		root.add_child(Build.cone(2.5, 2.2, salt, HomeYard._g(self, root, 44, -20 + k * 12, 1.0), Vector3.ZERO, 8, "SaltHeap"))
	root.add_child(Build.solid_box(Vector3(3, 2.6, 3), ToonMat.make(Color(0.70, 0.64, 0.56)), Vector3(46, 1.3, 22), Vector3.ZERO, "Hut"))
	HomeYard.footing(self, root, Vector2(46, 22), Vector2(3, 3), 0.0)
	poi["salt_pans"] = c


## A whole road bridge where a road crosses the river (the estuary).
func _road_bridge(road_name: String, key: String, swing := false) -> void:
	var road := network.road(road_name)
	var root := Node3D.new()
	root.name = "Bridge_" + key
	world.add_child(root)
	var body := StaticBody3D.new()
	root.add_child(body)
	var deck_mat := ToonMat.make(Color(0.62, 0.62, 0.60), 0.012)
	var rail := ToonMat.make(C_STEEL)
	var span: Array[int] = []
	for i in road.point_count():
		if Landscape.over_river(road.point(i)):
			span.append(i)
	if span.is_empty():
		push_warning("%s never crosses the river" % road_name)
		return
	var mid_at := road.point(span[span.size() / 2])
	for i in range(span[0] - 1, span[span.size() - 1] + 1):
		var a := road.point(i)
		var b := road.point(i + 1)
		if swing and ((a + b) * 0.5).distance_to(mid_at) < SwingBridge.GAP_HALF:
			continue          # the swing span goes here (F5)
		var xf := Transform3D(Basis.looking_at(b - a, Vector3.UP), (a + b) * 0.5 + Vector3.UP * 0.02)
		var sz := Vector3(Landscape.ROAD_HALF * 2.0 + 1.0, 0.4, a.distance_to(b) + 0.05)
		var slab := Build.box(sz, deck_mat)
		slab.transform = xf
		root.add_child(slab)
		body.add_child(_box_shape(sz, xf))
		for sd in [-1.0, 1.0]:
			# Walk out onto the landing through the south rail.
			if swing and SwingBridge.boat_crossing() and sd > 0 and i < span[span.size() / 2] and b.distance_to(mid_at) < 16.0 and not Plant.on("estuary_rail"):
				continue
			var rx := xf.translated_local(Vector3(sd * (Landscape.ROAD_HALF + 0.35), 0.6, 0))
			var r := Build.box(Vector3(0.15, 0.9, sz.z), rail)
			r.transform = rx
			root.add_child(r)
			body.add_child(_box_shape(Vector3(0.2, 1.0, sz.z), rx))
	# ramps up onto the deck at both ends: by the riverbank the ground sags
	# under the slab's edge, and the van's wheels stopped dead on the step
	# (the end-to-end return drive, F9)
	for end in [[span[0] - 1, -1], [span[span.size() - 1] + 1, 1]]:
		var ei: int = end[0]
		var dir: int = end[1]
		var top := road.point(ei)
		top.y += 0.22
		var out := road.point(ei + dir * 3)
		out.y = minf(out.y, Landscape.ground(out.x, out.z)) + 0.02
		var along := top - out
		var rxf := Transform3D(Basis.looking_at(along, Vector3.UP), (top + out) * 0.5 + Basis.looking_at(along, Vector3.UP).y * -0.3)
		var rsz := Vector3(Landscape.ROAD_HALF * 2.0 + 1.0, 0.6, along.length() + 0.4)
		var ramp := Build.box(rsz, deck_mat)
		ramp.transform = rxf
		root.add_child(ramp)
		body.add_child(_box_shape(rsz, rxf))
	var mid := span[span.size() / 2]
	for gi in [span[0] + 2, mid, span[span.size() - 1] - 2]:
		root.add_child(Build.cyl(0.9, 9.0, deck_mat, road.point(gi) + Vector3.DOWN * 4.6, Vector3.ZERO, 10, "Pier"))
	poi[key] = road.point(mid)
	if swing:
		var sb: SwingBridge = load("res://scripts/puzzles/EstuaryBridge.gd").new() if SwingBridge.boat_crossing() else SwingBridge.new()
		sb.name = "SwingBridge_" + key
		world.add_child(sb)
		sb.setup(self, road, mid)


## Where a road runs through a tunnel: walls and a roof over its slot in the
## hill, earth heaped over the roof up to the hillside, and portal faces.
func _tunnel(road_name: String) -> void:
	var road := network.road(road_name)
	if road.tunnel.is_empty():
		return
	var root := Node3D.new()
	root.name = "Tunnel_" + road_name
	world.add_child(root)
	var body := StaticBody3D.new()
	root.add_child(body)
	var concrete := ToonMat.make(Color(0.50, 0.50, 0.48))
	var earth := ToonMat.make(Landscape.GRASS_DARK.lerp(Landscape.DRY, 0.3))
	var portal := ToonMat.make(Color(0.46, 0.40, 0.36))
	const IN_W := 5.4        # half-width inside
	const IN_H := 6.2        # clear height
	var gallery_doors := RailTunnel.door_indices(road)
	var slots := RailTunnel.last_lamp() and not gallery_doors.is_empty() and road_name == "coast_road"
	var runs: Array = []
	var start := -1
	for i in road.point_count() + 1:
		var t := i < road.point_count() and road.in_tunnel(i)
		if t and start < 0:
			start = i
		elif not t and start >= 0:
			runs.append([start, i - 1])
			start = -1
	for run in runs:
		var a0: int = run[0] - 3
		var a1: int = run[1] + 3
		var i := a0
		while i < a1:
			var j := mini(i + 4, a1)
			var a := road.point(i)
			var b := road.point(j)
			var xf := Transform3D(Basis.looking_at(b - a, Vector3.UP), (a + b) * 0.5)
			var seg_len := a.distance_to(b) + 0.3
			for sd in [-1.0, 1.0]:
				# F6: the right-hand wall is left open where the service gallery's
				# doors go (RailTunnel builds the doorways)
				var door := false
				for d in gallery_doors:
					door = door or (sd > 0.0 and d >= i and d < j)
				if door:
					continue
				if slots and sd > 0 and i > gallery_doors[0] and j <= gallery_doors[1]:
					# Eye-height sight slot. Even crouched (1.05 m) nobody fits.
					for span in [Vector2(0, 1.22), Vector2(2.12, IN_H)]:
						var size := Vector3(RailTunnel.WALL, span.y - span.x, seg_len)
						var part := Build.solid_box(size, concrete)
						part.transform = xf.translated_local(Vector3(IN_W + size.x * 0.5, (span.x + span.y) * 0.5, 0))
						root.add_child(part)
					var post := Build.solid_box(Vector3(RailTunnel.WALL, 0.92, 0.13), concrete)
					post.transform = xf.translated_local(Vector3(IN_W + 0.3, 1.67, (seg_len - 0.3) * 0.5))
					root.add_child(post)
					continue
				var wx := xf.translated_local(Vector3(sd * (IN_W + 0.3), IN_H * 0.5, 0))
				var w := Build.box(Vector3(0.6, IN_H, seg_len), concrete)
				w.transform = wx
				root.add_child(w)
				body.add_child(_box_shape(Vector3(0.6, IN_H, seg_len), wx))
			var rx := xf.translated_local(Vector3(0, IN_H + 0.3, 0))
			var roof := Build.box(Vector3(IN_W * 2.0 + 1.2, 0.6, seg_len), concrete)
			roof.transform = rx
			root.add_child(roof)
			body.add_child(_box_shape(Vector3(IN_W * 2.0 + 1.2, 0.6, seg_len), rx))
			# earth over the roof, up to the lower of the hillsides beside it
			var c := (a + b) * 0.5
			var r := road.right(i)
			var side_h := minf(Landscape.base_height(c.x + r.x * 17.0, c.z + r.z * 17.0), Landscape.base_height(c.x - r.x * 17.0, c.z - r.z * 17.0))
			var fill := side_h - (c.y + IN_H + 0.6)
			if fill > 0.5:
				var fx := xf.translated_local(Vector3(0, IN_H + 0.6 + fill * 0.5, 0))
				var e := Build.box(Vector3(34.0, fill, seg_len), earth)
				e.transform = fx
				root.add_child(e)
				body.add_child(_box_shape(Vector3(34.0, fill, seg_len), fx))
			i = j
		# Keep the two painted arrows and the winch bolted to solid wall.
		if slots and run[0] <= gallery_doors[0] and run[1] >= gallery_doors[1]:
			var gate_index := (int(gallery_doors[0]) + int(gallery_doors[1])) / 2
			var half := RailTunnel.DOOR_OUT / 2
			for idx in [gate_index - half, gate_index, gate_index + half]:
				var backing := Build.solid_box(Vector3(RailTunnel.WALL, 0.96, 1.8), concrete)
				var center := road.point(idx) + road.right(idx) * (IN_W + 0.3) + Vector3.UP * 1.67
				backing.transform = Transform3D(Basis.looking_at(road.forward(idx), Vector3.UP), center)
				root.add_child(backing)
		# portal faces at both ends
		for end in [[a0, 1.0], [a1, -1.0]]:
			var pi: int = end[0]
			var pp := road.point(pi)
			var f := road.forward(pi) * float(end[1])
			var face_h := maxf(Landscape.base_height(pp.x, pp.z) - pp.y, IN_H + 3.0) + 2.0
			var px := Transform3D(Basis.looking_at(f, Vector3.UP), pp)
			for sd in [-1.0, 1.0]:
				var side := px.translated_local(Vector3(sd * (IN_W + 5.5), face_h * 0.5, 0))
				var sb := Build.box(Vector3(10.0, face_h, 1.2), portal)
				sb.transform = side
				root.add_child(sb)
				body.add_child(_box_shape(Vector3(10.0, face_h, 1.2), side))
			var top_h := face_h - IN_H
			var top := px.translated_local(Vector3(0, IN_H + top_h * 0.5, 0))
			var tb := Build.box(Vector3(IN_W * 2.0 + 1.0, top_h, 1.2), portal)
			tb.transform = top
			root.add_child(tb)
			var lbl := Build.label3d("OLD RAIL TUNNEL  1911", Vector3.ZERO, Vector3.ZERO, 0.6, Color(0.92, 0.88, 0.78))
			lbl.transform = px.translated_local(Vector3(0, IN_H + 1.2, 0.65))
			root.add_child(lbl)
		poi["tunnel"] = road.point((run[0] + run[1]) / 2)
		poi["tunnel_portal"] = road.point(a1 + 12)


func _naresh_home() -> void:
	var face := Vector3(NARESH_JN.x, 0, NARESH_JN.y)
	var h := _house(NARESH_HOME, face, Vector3(12, 6, 9), Color(0.95, 0.88, 0.80), Color(0.55, 0.22, 0.22), "NareshHome")
	h.add_child(Build.solid_box(Vector3(1.2, 1.0, 12), ToonMat.make(Color(0.36, 0.55, 0.30)), Vector3(-8, 0.5, 4), Vector3.ZERO, "Hedge"))
	h.add_child(Build.box(Vector3(3.0, 0.12, 2.0), ToonMat.make(Color(0.40, 0.30, 0.22)), Vector3(5, 0.06, 8), Vector3.ZERO, "Garden"))
	poi["naresh_home"] = h.position
