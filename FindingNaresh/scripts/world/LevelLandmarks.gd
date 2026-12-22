extends "res://scripts/world/LevelPlaces.gd"

## Part of LevelBuilder (see LevelLayout.gd): the Milestone A landmarks (the
## homestead, windmill, Mirror Lake, barn, lookout towers, wreck, Last Fuel,
## the water works, the radio mast, the broken bridge, the Five Roses) and the
## road signs and info boards.

func _homestead() -> void:
	var lane := network.road("home_lane")
	var origin := HOMESTEAD
	origin.y = _h(origin.x, origin.z)
	var to_lane := lane.point(6) - origin
	to_lane.y = 0.0

	var root := Node3D.new()
	root.name = "Homestead"
	root.position = origin
	root.basis = Basis.looking_at(-to_lane, Vector3.UP)   # front door faces the lane

	var wall := ToonMat.make(Color(0.93, 0.88, 0.74))
	var roof := ToonMat.make(Color(0.78, 0.34, 0.26))
	var trim := ToonMat.make(Color(0.36, 0.52, 0.68))

	root.add_child(Build.solid_box(Vector3(11, 5, 8), wall, Vector3(0, 2.5, 0), Vector3.ZERO, "House"))
	root.add_child(Build.box(Vector3(12.6, 0.5, 5.4), roof, Vector3(0, 6.2, -1.55), Vector3(-34, 0, 0), "Roof1"))
	root.add_child(Build.box(Vector3(12.6, 0.5, 5.4), roof, Vector3(0, 6.2, 1.55), Vector3(34, 0, 0), "Roof2"))
	root.add_child(Build.box(Vector3(1.2, 2.6, 0.2), trim, Vector3(-2.5, 1.3, 4.05), Vector3.ZERO, "Door"))
	root.add_child(Build.box(Vector3(1.8, 1.4, 0.2), trim, Vector3(2.0, 3.0, 4.05), Vector3.ZERO, "Window"))
	root.add_child(Build.solid_cyl(0.5, 3.0, ToonMat.make(Color(0.6, 0.35, 0.3)), Vector3(3.6, 6.4, -1.0), Vector3.ZERO, "Chimney"))
	# porch
	root.add_child(Build.solid_box(Vector3(5.0, 0.25, 2.2), ToonMat.make(C_WOOD), Vector3(-1.5, 0.12, 5.2), Vector3.ZERO, "Porch"))
	for px in [-3.8, 0.8]:
		root.add_child(Build.cyl(0.1, 2.6, ToonMat.make(C_WOOD), Vector3(px, 1.3, 6.1), Vector3.ZERO, 6, "PorchPost"))
	root.add_child(Build.box(Vector3(5.4, 0.2, 2.6), roof, Vector3(-1.5, 2.7, 5.2), Vector3(8, 0, 0), "PorchRoof"))

	root.add_child(Build.solid_box(Vector3(7, 3.4, 6), ToonMat.make(Color(0.72, 0.70, 0.66)), Vector3(-10, 1.7, 1.0), Vector3.ZERO, "Garage"))
	root.add_child(Build.box(Vector3(7.6, 0.4, 6.6), roof, Vector3(-10, 3.6, 1.0), Vector3(-6, 0, 0), "GarageRoof"))
	# washing line and a vegetable patch make it look lived in
	for lx in [6.5, 12.5]:
		root.add_child(Build.cyl(0.06, 2.2, ToonMat.make(C_WOOD), Vector3(lx, 1.1, -2.0), Vector3.ZERO, 6, "LinePost"))
	root.add_child(Build.box(Vector3(6.0, 0.02, 0.02), ToonMat.make(Color(0.9, 0.9, 0.9)), Vector3(9.5, 2.1, -2.0), Vector3.ZERO, "Line"))
	var cloth := [Color(0.85, 0.35, 0.35), Color(0.95, 0.85, 0.40), Color(0.45, 0.65, 0.90)]
	for ci in 3:
		root.add_child(Build.box(Vector3(0.9, 0.9, 0.03), ToonMat.make(cloth[ci], 0.008), Vector3(7.8 + ci * 1.6, 1.6, -2.0), Vector3.ZERO, "Laundry"))
	root.add_child(Build.box(Vector3(5.0, 0.18, 3.0), ToonMat.make(Color(0.40, 0.30, 0.22)), Vector3(9.0, 0.09, 4.0), Vector3.ZERO, "VegPatch"))

	# the parents' letter, weighed down on a crate by the porch steps
	var crate_pos := Vector3(1.6, 0, 6.8)
	root.add_child(Build.solid_box(Vector3(0.7, 0.6, 0.6), ToonMat.make(C_WOOD), crate_pos + Vector3(0, 0.3, 0), Vector3.ZERO, "LetterCrate"))
	root.add_child(Build.box(Vector3(0.30, 0.01, 0.40), ToonMat.make(Color(0.97, 0.96, 0.90), 0.004), crate_pos + Vector3(0, 0.61, 0), Vector3(0, 12, 0), "Letter"))
	root.add_child(Build.box(Vector3(0.10, 0.08, 0.10), ToonMat.make(C_STONE), crate_pos + Vector3(0.08, 0.66, 0.1), Vector3.ZERO, "Paperweight"))
	var letter_area := Build.interact_area(Vector3(1.0, 1.0, 1.0), crate_pos + Vector3(0, 0.7, 0), "Read the letter", func(p):
		var st := p.get_tree().get_first_node_in_group("story") as Story
		if st != null:
			st.read_letter(p), "LetterArea")
	root.add_child(letter_area)

	var mb := Node3D.new()
	mb.name = "Mailbox"
	mb.position = Vector3(1.0, 0, 14.0)
	mb.add_child(Build.cyl(0.09, 1.3, ToonMat.make(C_WOOD), Vector3(0, 0.65, 0), Vector3.ZERO, 8, "Post"))
	mb.add_child(Build.box(Vector3(0.4, 0.35, 0.6), ToonMat.make(Color(0.85, 0.75, 0.30)), Vector3(0, 1.45, 0), Vector3.ZERO, "Box"))
	root.add_child(mb)
	world.add_child(root)
	poi["homestead"] = origin
	poi["letter"] = root.transform * (crate_pos + Vector3(0, 0.62, 0))


## Tall farm windmill at the route choice: the junction you describe to each
## other ("left at the windmill").
func _windmill(at: Vector3) -> void:
	var pos := at
	pos.y = _h(pos.x, pos.z)
	# the junction gate: across Home Lane, just before J1 (the windmill stands
	# on the near side, so you stop beside it)
	var lane: Route = network.road("home_lane")
	var want := Vector3(J1.x, 0, J1.y + 18.0)
	var gi := 0
	for i in lane.points.size():
		var q: Vector3 = lane.points[i]
		if Vector2(q.x, q.z).distance_to(Vector2(want.x, want.z)) < Vector2(lane.points[gi].x, lane.points[gi].z).distance_to(Vector2(want.x, want.z)):
			gi = i
	var g: Vector3 = lane.points[gi]
	var ahead: Vector3 = lane.points[mini(gi + 3, lane.points.size() - 1)] - lane.points[maxi(gi - 3, 0)]
	ahead.y = 0.0
	g.y = _h(g.x, g.z)
	var gate_xf := Transform3D(Basis.looking_at(ahead.normalized(), Vector3.UP), g)
	# the windmill faces the lane (its -Z, where the fan and the lever are)
	var to_lane := g - pos
	to_lane.y = 0.0
	var xf := Transform3D(Basis.looking_at(to_lane.normalized(), Vector3.UP), pos)
	# street lamps beyond the gate: up the lane to J1, then a little way
	# along both roads (S3: the power you made, lit one by one)
	var lane_lamps := []
	var right := gate_xf.basis.x
	for i in range(gi + 1, lane.points.size()):
		var q: Vector3 = lane.points[i]
		if lane_lamps.is_empty() and q.distance_to(g) < 12.0:
			continue
		if lane_lamps.is_empty() or q.distance_to(lane_lamps[lane_lamps.size() - 1] - right * 5.5) > 24.0:
			var lp := q - right * 5.5          # the windmill's side of the lane, where the wire comes from
			lp.y = _h(lp.x, lp.z)
			lane_lamps.append(lp)
	var road_lamps := {}
	for road_name in ["ridge_track", "valley_road"]:
		var r: Route = network.road(road_name)
		var last := Vector3(J1.x, 0, J1.y)
		var n := 0
		var list := []
		var wreck := []
		for q in r.points:
			if n >= 7:
				break
			var qq: Vector3 = q
			if qq.distance_to(last) > 25.0:
				var d: Vector3 = r.points[mini(r.points.find(q) + 1, r.points.size() - 1)] - qq
				var side := Vector3(-d.z, 0, d.x).normalized() * 5.5
				var lp := qq + side
				lp.y = _h(lp.x, lp.z)
				if n < 4:
					list.append(lp)
				else:
					wreck.append(lp)
				last = qq
				n += 1
		road_lamps[road_name] = list
		road_lamps[road_name + "_wreck"] = wreck
	var puzzle := WindmillPower.new()
	puzzle.name = "Windmill"
	# fences: 150 m west up the open hill, 80 m east into the trees
	puzzle.setup(xf, world, gate_xf, [150.0, 80.0], lane_lamps, road_lamps["ridge_track"], road_lamps["valley_road"])
	puzzle.wire.storm_wreck([road_lamps["ridge_track_wreck"], road_lamps["valley_road_wreck"]])
	# The windmill's meadow is fenced along the lane, from the gate down to
	# the woods (the user, 2026-10-07: you mustn't drive round the gate; the
	# meadow is open all the way to the valley road). A stile lets you in on
	# foot where the van stops; too narrow for the van.
	var verge := []
	var walked := 0.0
	var prev: Vector3 = lane.points[gi]
	var li := gi
	while li > 0 and walked < 230.0:
		var q: Vector3 = lane.points[li]
		walked += Vector2(q.x - prev.x, q.z - prev.z).length()
		prev = q
		var fwd: Vector3 = lane.points[mini(li + 1, lane.points.size() - 1)] - lane.points[maxi(li - 1, 0)]
		var vside := Vector3(fwd.z, 0, -fwd.x).normalized()      # the windmill's side of the lane
		if (pos - q).dot(vside) < 0.0:
			vside = -vside
		verge.append(q + vside * 4.9)
		li -= 3
	var stile_at := 22.0                          # m south of the gate: just behind where the van stops (14 m had the van parked across it)
	# the stile is the point stile_at metres along the fence (one measure for
	# both: picking it by distance from the gate and splitting the fence by
	# distance along it put a fence slab across the gap, 2026-10-07)
	var before := [gate_xf * Vector3(-WindmillPower.GATE_HALF - 0.75, 0, 0.2)]
	var after := []
	var s0: Vector3 = verge[verge.size() - 1]
	var along := Vector3.FORWARD
	var dist := 0.0
	var found := false
	for k in range(1, verge.size()):
		var seg: float = Vector2(verge[k].x - verge[k - 1].x, verge[k].z - verge[k - 1].z).length()
		if not found and dist + seg >= stile_at:
			found = true
			var u := (stile_at - dist) / seg
			s0 = (verge[k - 1] as Vector3).lerp(verge[k], u)
			along = (verge[k] as Vector3) - (verge[k - 1] as Vector3)
			along.y = 0.0
			along = along.normalized()
			before.append(s0 - along * 0.55)
			after.append(s0 + along * 0.55)
			if (1.0 - u) * seg > 1.2:
				after.append(verge[k])
		elif not found:
			before.append(verge[k])
		elif k > 0 and after.size() > 0 and (verge[k] as Vector3).distance_to(after[after.size() - 1]) > 0.5:
			after.append(verge[k])
		dist += seg
	Fence.build(world, before, 7401, "MeadowFenceNorth")
	Fence.build(world, after, 7402, "MeadowFenceSouth")
	_stile(s0, along)
	Thicket.grow(world, (after[after.size() - 1] as Vector3) + (pos - g).normalized() * 6.0, 8.0, 7403, "MeadowThicket")
	poi["windmill_stile"] = s0
	world.add_child(puzzle)
	poi["windmill"] = pos
	poi["windmill_gate"] = g
	poi["windmill_lever"] = puzzle.lever_spot()
	poi["windmill_ladder"] = xf * Vector3(0, 0, WindmillPower.LADDER_Z + 0.6)
	poi["windmill_top"] = xf * Vector3(0, WindmillPower.WALK_Y + 0.1, 1.2)

## A stile in the meadow fence: two stout posts a person-width apart, a
## worn step between them, a plank to steady yourself. People pass; the van
## (2.24 m wide) can't.
func _stile(at: Vector3, along: Vector3) -> void:
	var n := Node3D.new()
	n.name = "MeadowStile"
	n.position = Vector3(at.x, _h(at.x, at.z), at.z)
	n.basis = Basis.looking_at(Vector3(-along.z, 0, along.x), Vector3.UP)    # -Z across the fence, X along it
	world.add_child(n)
	var wood := ToonMat.make(Color(0.42, 0.31, 0.22), 0.012)
	for sx in [-0.62, 0.62]:
		n.add_child(Build.solid_box(Vector3(0.2, 1.45, 0.2), wood, Vector3(sx, 0.62, 0), Vector3(0, 0, sx * 2.5), "StilePost"))
	n.add_child(Build.box(Vector3(1.0, 0.07, 0.3), ToonMat.make(Color(0.5, 0.4, 0.3), 0.012), Vector3(0, 0.12, 0), Vector3(0, 4, 0), "Step"))
	n.add_child(Build.box(Vector3(1.45, 0.08, 0.1), wood, Vector3(0, 1.15, 0.05), Vector3(0, 0, -3), "Handrail"))
	n.add_child(Build.label3d("FOOTPATH", Vector3(-0.62, 1.05, 0.13), Vector3.ZERO, 0.06, Color(0.95, 0.92, 0.8)))


func _junction_signpost() -> void:
	var pos := Vector3(J1.x - 8.0, 0, J1.y + 9.0)
	pos.y = _h(pos.x, pos.z)
	var n := Node3D.new()
	n.name = "JunctionSign"
	n.position = pos
	n.add_child(Build.cyl(0.1, 3.4, ToonMat.make(C_WOOD), Vector3(0, 1.7, 0), Vector3.ZERO, 8, "Post"))
	var valley_dir := network.road("valley_road").forward(8)
	var ridge_dir := network.road("ridge_track").forward(8)
	_arrow_board(n, "VALLEY RD  >\nscenic, easy going", valley_dir, 2.9, Color(0.93, 0.90, 0.80))
	_arrow_board(n, "RIDGE TRACK  >\nshorter, steep gravel", ridge_dir, 2.3, Color(0.86, 0.72, 0.52))
	world.add_child(n)


func _arrow_board(parent: Node3D, text: String, dir: Vector3, y: float, col: Color) -> void:
	var holder := Node3D.new()
	var d := Vector3(dir.x, 0, dir.z).normalized()
	holder.basis = Basis.looking_at(Vector3(-d.z, 0, d.x), Vector3.UP)   # board runs along the road
	holder.position = Vector3(0, y, 0)
	holder.add_child(Build.box(Vector3(2.2, 0.55, 0.08), ToonMat.make(col, 0.01), Vector3(1.1, 0, 0), Vector3.ZERO, "Board"))
	holder.add_child(Build.label3d(text, Vector3(1.1, 0, 0.05), Vector3.ZERO, 0.16, Color(0.20, 0.22, 0.28)))
	var back := Build.label3d(text, Vector3(1.1, 0, -0.05), Vector3(0, 180, 0), 0.16, Color(0.20, 0.22, 0.28))
	holder.add_child(back)
	parent.add_child(holder)


func _mirror_lake_dock() -> void:
	var lake: Dictionary = PONDS[0]
	var c: Vector3 = lake["pos"]
	var shore_dir := DOCK_DIR.normalized()                    # west shore, toward the road
	var water_r := Landscape.pond_water_radius(float(lake["radius"]))
	var start := c + shore_dir * (water_r + 3.0)
	start.y = _h(start.x, start.z)
	var water_y := Landscape.base_height(c.x, c.z) + float(lake["depth"]) * 0.4
	var root := Node3D.new()
	root.name = "Dock"
	root.position = Vector3(start.x, maxf(start.y, water_y) + 0.35, start.z)
	root.basis = Basis.looking_at(-shore_dir, Vector3.UP)
	var wood := ToonMat.make(C_WOOD, 0.012)
	var body := StaticBody3D.new()
	root.add_child(body)
	var deck_len := 16.0
	root.add_child(Build.box(Vector3(2.4, 0.18, deck_len), wood, Vector3(0, 0, -deck_len * 0.5), Vector3.ZERO, "Deck"))
	body.add_child(_box_shape(Vector3(2.4, 0.18, deck_len), Transform3D(Basis(), Vector3(0, 0, -deck_len * 0.5))))
	for k in 5:
		for sx in [-1.1, 1.1]:
			root.add_child(Build.cyl(0.12, 3.0, wood, Vector3(sx, -1.4, -2.0 - k * 3.4), Vector3.ZERO, 6, "Pile"))
	# a rowboat tied at the end
	var boat := Node3D.new()
	boat.position = Vector3(2.4, water_y - root.position.y + 0.15, -deck_len + 2.0)
	boat.add_child(Build.box(Vector3(1.3, 0.45, 3.4), ToonMat.make(Color(0.30, 0.52, 0.66)), Vector3.ZERO, Vector3.ZERO, "Hull"))
	boat.add_child(Build.box(Vector3(1.1, 0.06, 0.3), wood, Vector3(0, 0.2, 0.3), Vector3.ZERO, "Seat"))
	root.add_child(boat)
	world.add_child(root)
	poi["dock"] = root.position


## Faded roadside billboard for the attraction: the first time the players
## see what Bessi was supposed to be.
func _billboard() -> void:
	var road := network.road("valley_road")
	var i := 250
	var p := road.point(i) - road.right(i) * 12.0
	p.y = _h(p.x, p.z)
	var root := Node3D.new()
	root.name = "Billboard"
	root.position = p
	# Basis.looking_at points -Z at the target; the lettering is on +Z, so aim
	# -Z away from the road to turn the face toward approaching drivers.
	root.basis = Basis.looking_at(-(road.right(i) - road.forward(i) * 0.6), Vector3.UP)
	var wood := ToonMat.make(C_WOOD)
	for sx in [-3.5, 3.5]:
		root.add_child(Build.cyl(0.18, 6.0, wood, Vector3(sx, 3.0, 0), Vector3.ZERO, 8, "Leg"))
	root.add_child(Build.box(Vector3(10.0, 4.4, 0.25), ToonMat.make(Color(0.96, 0.80, 0.82)), Vector3(0, 6.6, 0), Vector3.ZERO, "Panel"))
	root.add_child(Build.label3d("BESSI & THE 5 ROSES", Vector3(0, 7.7, 0.16), Vector3.ZERO, 0.85, Color(0.72, 0.12, 0.26)))
	root.add_child(Build.label3d("the wonder of the valley  -  1 km", Vector3(0, 6.6, 0.16), Vector3.ZERO, 0.45, Color(0.35, 0.22, 0.30)))
	root.add_child(Build.label3d("BRING A FRIEND!", Vector3(0, 5.5, 0.16), Vector3.ZERO, 0.55, Color(0.20, 0.45, 0.35)))
	for k in 5:
		root.add_child(Build.sphere(0.45, ToonMat.make(C_ROSE, 0.01), Vector3(-4.0 + k * 2.0, 8.55, 0.2), Vector3(1, 1, 0.4), "PaintedRose"))
	world.add_child(root)
	poi["billboard"] = p


func _barn(at: Vector3) -> void:
	var pos := at
	pos.y = _h(pos.x, pos.z)
	var root := Node3D.new()
	root.name = "Barn"
	root.position = pos
	root.rotation_degrees = Vector3(0, 28, 0)

	var red := ToonMat.make(Color(0.70, 0.24, 0.20))
	var white := ToonMat.make(Color(0.92, 0.90, 0.84))
	root.add_child(Build.solid_box(Vector3(16, 7, 11), red, Vector3(0, 3.5, 0), Vector3.ZERO, "BarnBody"))
	root.add_child(Build.box(Vector3(17.6, 0.6, 7.4), ToonMat.make(Color(0.42, 0.30, 0.26)), Vector3(0, 8.6, -2.1), Vector3(-38, 0, 0), "RoofA"))
	root.add_child(Build.box(Vector3(17.6, 0.6, 7.4), ToonMat.make(Color(0.42, 0.30, 0.26)), Vector3(0, 8.6, 2.1), Vector3(38, 0, 0), "RoofB"))
	root.add_child(Build.box(Vector3(4.4, 5.0, 0.2), white, Vector3(0, 2.5, 5.55), Vector3.ZERO, "Doors"))
	root.add_child(Build.solid_cyl(2.6, 13.0, ToonMat.make(Color(0.80, 0.78, 0.72)), Vector3(11.0, 6.5, -2.0), Vector3.ZERO, "Silo"))
	_silo_top(root, Vector3(11.0, 13.0, -2.0))
	# hay bales out front
	for hb in 4:
		root.add_child(Build.solid_cyl(0.8, 1.2, ToonMat.make(Color(0.86, 0.74, 0.40)), Vector3(-5.0 + hb * 1.9, 0.8, 9.0), Vector3(0, 0, 90), "Hay"))
	# W2: the loft door on the west gable, a balcony in front of it, a ladder
	# up to it, and the hay maze below it
	const LOFT_Y := 5.0
	var wood := ToonMat.make(C_WOOD, 0.012)
	var lbody := StaticBody3D.new()
	lbody.name = "LoftBody"
	root.add_child(lbody)
	root.add_child(Build.box(Vector3(0.1, 2.2, 2.4), ToonMat.make(Color(0.20, 0.14, 0.10)), Vector3(-8.03, LOFT_Y + 1.1, 0), Vector3.ZERO, "LoftDoor"))
	root.add_child(Build.box(Vector3(2.0, 0.15, 3.0), wood, Vector3(-9.0, LOFT_Y, 0), Vector3.ZERO, "Balcony"))
	lbody.add_child(_box_shape(Vector3(2.0, 0.15, 3.0), Transform3D(Basis(), Vector3(-9.0, LOFT_Y, 0))))
	for spec in [[Vector3(0.06, 1.0, 3.0), Vector3(-10.0, LOFT_Y + 0.55, 0)], [Vector3(2.0, 1.0, 0.06), Vector3(-9.0, LOFT_Y + 0.55, 1.5)],
			[Vector3(1.2, 1.0, 0.06), Vector3(-9.4, LOFT_Y + 0.55, -1.5)]]:
		var sz: Vector3 = spec[0]
		root.add_child(Build.box(Vector3(sz.x, 0.06, sz.z), wood, spec[1] + Vector3(0, 0.45, 0), Vector3.ZERO, "LoftRail"))
		lbody.add_child(_box_shape(sz, Transform3D(Basis(), spec[1])))
	for s in [Vector3(-9.9, 0, 1.4), Vector3(-9.9, 0, -1.4)]:
		root.add_child(Build.cyl(0.1, LOFT_Y, wood, s + Vector3(0, LOFT_Y * 0.5, 0), Vector3.ZERO, 6, "LoftPost"))
	# the ladder comes up at the balcony's open corner (-Z side, by the wall)
	Ladder.make(root, Vector3(-8.5, 0, -1.9), LOFT_Y + 0.08, Vector3(0, 0, 1), Vector3(-8.5, LOFT_Y + 0.1, -1.0), "LoftLadder")
	# puzzle #3: the hedge maze behind the barn, its way in by the silo
	var maze := BarnMaze.new()
	maze.name = "BarnMaze"
	root.add_child(maze)
	maze.setup(Transform3D(Basis(), MAZE_AT))
	_silo_sketch(root, maze)
	world.add_child(root)
	poi["barn"] = pos
	poi["loft"] = root.transform * Vector3(-9.0, LOFT_Y + 0.1, 0.3)
	poi["loft_ladder"] = root.transform * Vector3(-8.5, 0, -2.6)
	poi["maze"] = root.transform * MAZE_AT
	poi["maze_gate"] = root.transform * (MAZE_AT + maze.gate_spot())
	poi["maze_back"] = root.transform * (MAZE_AT + maze.back_spot())
	poi["silo_ladder"] = root.transform * Vector3(11.0, 0, -6.0)
	poi["barn_yard"] = root.transform * Vector3(2.0, 0, 24.0)   # clear of the hay bales, where the track starts
	poi["silo_top"] = root.transform * Vector3(11.0, 13.2, -3.2)


## Puzzle #3: the barn's silo is the guide's tower. A flat deck on top with a
## railing (a gap where the cage ladder comes up, on the maze side), a small
## vent hood in the middle.
const MAZE_AT := Vector3(6.0, 0.0, -43.0)     ## the maze's middle, in the barn's frame
const SILO_R := 2.6


func _silo_top(root: Node3D, top: Vector3) -> void:
	var steel := ToonMat.make(Color(0.60, 0.62, 0.64), 0.012)
	var deck := Build.solid_cyl(SILO_R + 0.3, 0.16, ToonMat.make(Color(0.52, 0.50, 0.46)), top + Vector3(0, 0.08, 0), Vector3.ZERO, "SiloDeck")
	root.add_child(deck)
	root.add_child(Build.dome(0.9, steel, top + Vector3(0, 0.16, 0), Vector3(1, 0.7, 1), "SiloVent"))
	var rail := StaticBody3D.new()
	rail.name = "SiloRail"
	root.add_child(rail)
	var r := SILO_R + 0.22
	var n := 16
	for k in n:
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n
		var mid := (a0 + a1) * 0.5
		# the ladder comes up on the -Z side (towards the maze): leave a gap
		if absf(wrapf(mid + PI * 0.5, -PI, PI)) < 0.3:
			continue
		var p0 := top + Vector3(cos(a0) * r, 0, sin(a0) * r)
		var p1 := top + Vector3(cos(a1) * r, 0, sin(a1) * r)
		var c := (p0 + p1) * 0.5
		var length := p0.distance_to(p1)
		var yaw := rad_to_deg(-atan2(p1.z - p0.z, p1.x - p0.x))
		root.add_child(Build.box(Vector3(length + 0.04, 0.06, 0.06), steel, c + Vector3(0, 1.16, 0), Vector3(0, yaw, 0), "Rail"))
		root.add_child(Build.box(Vector3(length + 0.04, 0.04, 0.04), steel, c + Vector3(0, 0.66, 0), Vector3(0, yaw, 0), "MidRail"))
		root.add_child(Build.cyl(0.03, 1.1, steel, p0 + Vector3(0, 0.71, 0), Vector3.ZERO, 5, "RailPost"))
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(length + 0.04, 1.1, 0.08)
		cs.shape = sh
		cs.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), c + Vector3(0, 0.71, 0))
		rail.add_child(cs)
	# the cage ladder up the maze side
	Ladder.make(root, top + Vector3(0, -13.0, -SILO_R - 0.08), 13.15, Vector3(0, 0, 1), top + Vector3(0, 0.2, -SILO_R + 0.9), "SiloLadder")
	for k in 9:
		var y := 2.5 + k * 1.3
		root.add_child(Build.box(Vector3(0.9, 0.04, 0.04), steel, top + Vector3(0, y - 13.0, -SILO_R - 0.85), Vector3.ZERO, "CageHoop"))
	for s in [-0.45, 0.45]:
		root.add_child(Build.box(Vector3(0.04, 10.6, 0.04), steel, top + Vector3(s, -5.2, -SILO_R - 0.85), Vector3.ZERO, "CageBar"))


## Naresh's half-finished sketch of the maze, on a board at the silo's rail.
## Round 3: it's the guide's plan; the maze draws it (E there opens it big).
func _silo_sketch(root: Node3D, maze: BarnMaze) -> void:
	const W := 0.9
	var board := Node3D.new()
	board.name = "MazeSketch"
	# on the rail by the ladder's gap, facing the deck (+Z): read it, then look out
	board.position = Vector3(11.0, 13.0, -2.0) + Vector3(1.73, 1.25, -2.07)
	board.rotation_degrees = Vector3(-15, -35, 0)
	root.add_child(board)
	board.add_child(Build.box(Vector3(W + 0.06, W + 0.06, 0.03), ToonMat.make(Color(0.45, 0.32, 0.22)), Vector3(0, 0, -0.02), Vector3.ZERO, "Backing"))
	board.add_child(Build.label3d("...the rest in the snow? - N.", Vector3(0, W * 0.5 - 0.03, 0.006), Vector3.ZERO, 0.022, Color(0.25, 0.25, 0.32)))
	maze.attach_board(board, W)
	NareshNote.make(root, "maze_silo", Vector3(11.0, 13.0, -2.0) + Vector3(-1.53, 0.95, -2.31), 33.5,
		"He says it snows here. In this valley. Draw the rest in as they find it - my sketch is only half. If you'd rather they find their own way, get the van round the track to the back gate, and honk. One honk: they're close.")


static func _px_line(img: Image, a: Vector2i, b: Vector2i, col: Color) -> void:
	var n := maxi(absi(b.x - a.x), absi(b.y - a.y))
	for i in n + 1:
		var t := float(i) / maxf(1.0, n)
		var x := int(lerpf(a.x, b.x, t))
		var y := int(lerpf(a.y, b.y, t))
		for o in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]:
			var p: Vector2i = Vector2i(x, y) + o
			if p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height():
				img.set_pixelv(p, col)


## Timber lookout tower on the crest of Pine Ridge: a deck 6 m up, reached by
## a walkable ramp, high enough to see over the trees to the river and the
## roses. The deck faces Bessi (-Z).
func _lookout(at: Vector3, DECK_H := 6.0, nm := "Lookout", label := "PINE RIDGE\nLOOKOUT", face := ROSE_CENTRE,
		key := "lookout") -> void:
	var pos := at
	pos.y = _h(pos.x, pos.z)
	var root := Node3D.new()
	root.name = nm
	root.position = pos
	var to_bessi := face - pos
	to_bessi.y = 0.0
	root.basis = Basis.looking_at(to_bessi, Vector3.UP)
	var wood := ToonMat.make(C_WOOD, 0.012)
	var dark := ToonMat.make(Color(0.40, 0.28, 0.18), 0.012)
	var body := StaticBody3D.new()
	root.add_child(body)
	# legs and cross braces
	for lx in [-2.8, 2.8]:
		for lz in [-2.3, 2.3]:
			root.add_child(Build.cyl(0.16, DECK_H + 0.4, dark, Vector3(lx, (DECK_H + 0.4) * 0.5 - 0.4, lz), Vector3.ZERO, 6, "Leg"))
			body.add_child(_cyl_shape(Vector3(lx, DECK_H * 0.5, lz), 0.16, DECK_H))
	for bz in [-2.3, 2.3]:
		root.add_child(Build.box(Vector3(5.6, 0.1, 0.1), dark, Vector3(0, DECK_H * 0.45, bz), Vector3(0, 0, 38), "Brace"))
	# deck
	root.add_child(Build.box(Vector3(6.4, 0.25, 5.2), wood, Vector3(0, DECK_H, 0), Vector3.ZERO, "Deck"))
	body.add_child(_box_shape(Vector3(6.4, 0.25, 5.2), Transform3D(Basis(), Vector3(0, DECK_H, 0))))
	# Ramp from the back of the deck down to the real ground at its foot, at a
	# walkable ~28 degrees. The crest falls away behind the tower, so the run is
	# solved against the actual ground height there, not the tower's base.
	var slope := tan(deg_to_rad(28.0))
	var run := DECK_H / slope
	var foot_rel := 0.0
	for _k in 4:
		var fw := root.transform * Vector3(0, 0, 2.6 + run)
		foot_rel = _h(fw.x, fw.z) - pos.y
		run = (DECK_H - foot_rel) / slope
	# the ramp's top surface meets the deck's top exactly at the deck's edge
	# (it used to stop 0.14 m short and stick out past the edge, a lip you
	# couldn't walk over); its foot runs on 0.8 m into the ground
	var top := Vector3(0, DECK_H + 0.125 - 0.1, 2.6)
	var bottom := Vector3(0, foot_rel - 0.1, 2.6 + run)
	var along := (bottom - top).normalized()
	var rise := top.y - bottom.y
	var ramp_len := top.distance_to(bottom) + 0.8
	var ang := atan2(rise, run)
	var ramp_xf := Transform3D(Basis(Vector3.RIGHT, ang), top + along * ramp_len * 0.5)
	var ramp := Build.box(Vector3(1.8, 0.2, ramp_len), wood)
	ramp.transform = ramp_xf
	root.add_child(ramp)
	body.add_child(_box_shape(Vector3(1.8, 0.2, ramp_len), ramp_xf))
	for sx in [-0.95, 0.95]:
		var rail_xf := Transform3D(Basis(Vector3.RIGHT, ang), top + along * ramp_len * 0.5 + Vector3(sx, 0.95, 0))
		var rail := Build.box(Vector3(0.08, 0.08, ramp_len), wood)
		rail.transform = rail_xf
		root.add_child(rail)
		body.add_child(_box_shape(Vector3(0.1, 1.0, ramp_len), rail_xf.translated_local(Vector3(0, -0.4, 0))))
	# open railing on the three outward sides of the deck
	var rail_y := DECK_H + 1.0
	root.add_child(Build.box(Vector3(6.4, 0.08, 0.08), wood, Vector3(0, rail_y, -2.6), Vector3.ZERO, "RailFront"))
	body.add_child(_box_shape(Vector3(6.4, 1.0, 0.1), Transform3D(Basis(), Vector3(0, DECK_H + 0.6, -2.6))))
	for sx in [-3.2, 3.2]:
		root.add_child(Build.box(Vector3(0.08, 0.08, 5.2), wood, Vector3(sx, rail_y, 0), Vector3.ZERO, "RailSide"))
		body.add_child(_box_shape(Vector3(0.1, 1.0, 5.2), Transform3D(Basis(), Vector3(sx, DECK_H + 0.6, 0))))
	for px in [-3.2, -1.1, 1.1, 3.2]:
		root.add_child(Build.box(Vector3(0.08, 1.0, 0.08), wood, Vector3(px, DECK_H + 0.55, -2.6), Vector3.ZERO, "RailPost"))
	root.add_child(Build.box(Vector3(2.2, 0.12, 0.5), wood, Vector3(-1.6, DECK_H + 0.5, 1.6), Vector3.ZERO, "Bench"))
	body.add_child(_box_shape(Vector3(2.2, 0.12, 0.5), Transform3D(Basis(), Vector3(-1.6, DECK_H + 0.5, 1.6))))
	if key == "lookout":
		# the binoculars (D2): on the bench, ridge route; Last Fuel has the backstop pair
		var bino := BinocularPickup.new()
		bino.name = "LookoutBinoculars"
		bino.tag = "lookout_binoculars"
		bino.position = Vector3(-1.3, DECK_H + 0.56, 1.6)
		bino.rotation.y = 0.4
		root.add_child(bino)
	root.add_child(Build.cyl(0.08, 1.2, ToonMat.make(C_STEEL), Vector3(1.8, DECK_H + 0.7, -1.9), Vector3.ZERO, 6, "ScopePost"))
	root.add_child(Build.cyl(0.14, 0.55, ToonMat.make(Color(0.30, 0.50, 0.40)), Vector3(1.8, DECK_H + 1.35, -2.05), Vector3(-80, 0, 0), 8, "Scope"))
	# pitched roof
	for rs in [-1.0, 1.0]:
		root.add_child(Build.box(Vector3(3.6, 0.15, 5.8), ToonMat.make(Color(0.36, 0.44, 0.30)), Vector3(rs * 1.6, DECK_H + 3.2, 0), Vector3(0, 0, -rs * 22), "Roof"))
	for lx in [-2.8, 2.8]:
		for lz in [-2.3, 2.3]:
			root.add_child(Build.cyl(0.08, 2.6, dark, Vector3(lx, DECK_H + 1.4, lz), Vector3.ZERO, 6, "RoofPost"))
	var sign_n := Node3D.new()
	sign_n.position = Vector3(2.2, foot_rel, 2.6 + run + 1.0)
	sign_n.add_child(Build.cyl(0.08, 2.0, wood, Vector3(0, 1.0, 0), Vector3.ZERO, 6, "Post"))
	sign_n.add_child(Build.box(Vector3(1.8, 0.6, 0.08), ToonMat.make(Color(0.34, 0.46, 0.30)), Vector3(0, 1.9, 0), Vector3.ZERO, "Board"))
	sign_n.add_child(Build.label3d(label, Vector3(0, 1.9, 0.05), Vector3.ZERO, 0.2, Color(0.95, 0.92, 0.80)))
	root.add_child(sign_n)
	# the legs of a tall tower need to reach the deck
	if DECK_H > 6.5:
		for lx in [-2.8, 2.8]:
			for lz in [-2.3, 2.3]:
				body.add_child(_cyl_shape(Vector3(lx, DECK_H * 0.5, lz), 0.2, DECK_H))
	world.add_child(root)
	poi[key] = pos
	poi[key + "_deck"] = root.transform * Vector3(0, DECK_H + 0.2, -0.5)
	if key == "lookout":
		poi["lookout_binoculars"] = root.transform * Vector3(-1.3, DECK_H + 0.56, 1.6)
	poi[key + "_ramp_foot"] = root.transform * Vector3(0, 0, 2.6 + run + 1.5)
	if key == "lookout":
		# W4: the supply box by the ramp's foot, its code out across the valley
		# out in the open past the ramp's foot (beside it, its railing got in
		# the way of the first dial), facing the tower
		var box_at := root.transform * Vector3(0.0, 0, 2.6 + run + 5.5)
		box_at.y = _h(box_at.x, box_at.z)
		var relay := LookoutRelay.new()
		relay.name = "LookoutRelay"
		world.add_child(relay)
		relay.setup(poi[key + "_deck"], relay_boards(), box_at, _h)
		poi["relay_box"] = box_at
		for k in relay.boards.size():
			poi["relay_board_%d" % (k + 1)] = relay.boards[k].position + Vector3.UP * 5.6


## A rusted car on its roof beside the ridge track: the track is not kind.
func _wreck() -> void:
	var road := network.road("ridge_track")
	var i := 250
	var p := road.point(i) + road.right(i) * 9.0
	p.y = _h(p.x, p.z)
	var root := Node3D.new()
	root.name = "Wreck"
	root.position = p
	root.basis = Basis(Vector3.UP, 0.7) * Basis(Vector3.FORWARD, PI * 0.92)
	var rust := ToonMat.make(C_RUST)
	root.add_child(Build.box(Vector3(1.8, 0.8, 4.2), rust, Vector3(0, -0.5, 0), Vector3.ZERO, "Body"))
	root.add_child(Build.box(Vector3(1.6, 0.6, 2.2), ToonMat.make(Color(0.45, 0.28, 0.20)), Vector3(0, -1.15, -0.2), Vector3.ZERO, "Cab"))
	for wx in [-0.95, 0.95]:
		for wz in [-1.4, 1.4]:
			root.add_child(Build.cyl(0.36, 0.25, ToonMat.make(Color(0.14, 0.14, 0.15)), Vector3(wx, 0.05, wz), Vector3(0, 0, 90), 10, "Wheel"))
	var body := StaticBody3D.new()
	body.add_child(_box_shape(Vector3(1.8, 1.4, 4.2), Transform3D(Basis(), Vector3(0, -0.8, 0))))
	root.add_child(body)
	world.add_child(root)
	poi["wreck"] = p


## Abandoned fuel station where the two routes rejoin.
func _gas_station(at: Vector3) -> void:
	var pos := at
	pos.y = _h(pos.x, pos.z)
	var root := Node3D.new()
	root.name = "LastFuel"
	root.position = pos
	var road := network.road("pump_house_road")
	var f := road.forward(6)
	root.basis = Basis.looking_at(Vector3(f.z, 0, -f.x), Vector3.UP)   # forecourt faces the road
	var white := ToonMat.make(Color(0.90, 0.88, 0.82))
	var red := ToonMat.make(Color(0.78, 0.22, 0.20))
	var body := StaticBody3D.new()
	root.add_child(body)
	root.add_child(Build.box(Vector3(14.0, 0.15, 10.0), ToonMat.make(Color(0.42, 0.42, 0.44)), Vector3(0, 0.08, 0), Vector3.ZERO, "Forecourt"))
	root.add_child(Build.box(Vector3(12.0, 0.5, 7.0), white, Vector3(0, 4.6, 0), Vector3.ZERO, "Canopy"))
	root.add_child(Build.box(Vector3(12.2, 0.3, 7.2), red, Vector3(0, 4.25, 0), Vector3.ZERO, "CanopyStripe"))
	for cx in [-5.0, 5.0]:
		root.add_child(Build.cyl(0.2, 4.4, white, Vector3(cx, 2.2, 0), Vector3.ZERO, 8, "Column"))
		body.add_child(_cyl_shape(Vector3(cx, 2.2, 0), 0.2, 4.4))
	for px in [-1.8, 1.8]:
		root.add_child(Build.box(Vector3(0.8, 1.6, 0.5), red, Vector3(px, 0.95, 0), Vector3.ZERO, "Pump"))
		root.add_child(Build.box(Vector3(0.6, 0.35, 0.02), ToonMat.flat(Color(0.12, 0.14, 0.14)), Vector3(px, 1.35, 0.26), Vector3.ZERO, "PumpDisplay"))
		body.add_child(_box_shape(Vector3(0.8, 1.6, 0.5), Transform3D(Basis(), Vector3(px, 0.95, 0))))
	root.add_child(Build.solid_box(Vector3(6.0, 3.2, 4.5), white, Vector3(0, 1.6, -8.0), Vector3.ZERO, "Kiosk"))
	root.add_child(Build.box(Vector3(2.4, 1.2, 0.05), ToonMat.make(Color(0.32, 0.46, 0.56)), Vector3(-1.2, 1.7, -5.73), Vector3.ZERO, "KioskWindow"))
	# a counter shelf under the window, and the binoculars on it (the backstop
	# pair for whoever came by the valley road)
	root.add_child(Build.box(Vector3(2.4, 0.08, 0.45), ToonMat.make(C_WOOD), Vector3(-1.2, 1.06, -5.52), Vector3.ZERO, "KioskCounter"))
	body.add_child(_box_shape(Vector3(2.4, 0.08, 0.45), Transform3D(Basis(), Vector3(-1.2, 1.06, -5.52))))
	var bino := BinocularPickup.new()
	bino.name = "KioskBinoculars"
	bino.tag = "kiosk_binoculars"
	bino.position = Vector3(-1.4, 1.1, -5.5)
	root.add_child(bino)
	# a note taped to the kiosk door: why the pumps are dead (D8)
	root.add_child(Build.box(Vector3(0.3, 0.4, 0.02), ToonMat.make(Color(0.95, 0.93, 0.85)), Vector3(1.4, 1.5, -5.74), Vector3.ZERO, "KioskNote"))
	root.add_child(Build.interact_area(Vector3(0.8, 0.9, 0.8), Vector3(1.4, 1.5, -5.4), "Read the note on the door", func(p):
		p.say("SORRY - NO FUEL

Power's been off since the turbine at the water works stopped. No power, no pumps. If you're heading north, the old lift bridge is out too. Has been for years.

- M.", 10.0), "KioskNoteArea"))
	var sign_n := Node3D.new()
	sign_n.position = Vector3(7.5, 0, 5.0)
	sign_n.add_child(Build.cyl(0.14, 7.0, ToonMat.make(C_STEEL), Vector3(0, 3.5, 0), Vector3.ZERO, 8, "Pole"))
	sign_n.add_child(Build.box(Vector3(3.2, 1.6, 0.25), red, Vector3(0, 7.2, 0), Vector3.ZERO, "Sign"))
	sign_n.add_child(Build.label3d("LAST FUEL", Vector3(0, 7.35, 0.14), Vector3.ZERO, 0.5, Color(0.98, 0.95, 0.85)))
	sign_n.add_child(Build.label3d("CLOSED", Vector3(0, 6.75, 0.14), Vector3.ZERO, 0.3, Color(0.98, 0.95, 0.85)))
	root.add_child(sign_n)
	world.add_child(root)
	poi["gas_station"] = pos
	poi["kiosk_binoculars"] = root.transform * Vector3(-1.4, 1.1, -5.5)


## The water works' pump house (G, the user's puzzle change, 2026-10-05): a
## room the pumper works in, with no window onto the yard, so the pumper
## can't see the tanks. Its door (with the padlock) belongs to the puzzle
## (`CoolingStation`); the doorway is in the side wall facing the tanks (the
## front, towards the river, has the intake pipes either side: a doorway
## there was boxed in by them, found by the walk, 2026-10-05).
## Lived in, as block-outs: a bench with a kettle and a mug, a chair, a coat
## on a hook, a calendar, a bare bulb.
const PH_DOOR_W := 2.2
const PH_DOOR_H := 2.6

func _pump_house(root: Node3D, brick: Material) -> void:
	var t := 0.25
	var h := 5.0
	# the doorway in the right-hand (tank yard) wall, z 1.0 .. 3.2
	var z0 := 1.0
	var z1 := z0 + PH_DOOR_W
	var rx := -0.5 - t * 0.5
	for w in [[Vector3(9.0, h, t), Vector3(-5.0, h * 0.5, 7.5 - t * 0.5), "PumpHouseBack"],
			[Vector3(t, h, 7.0), Vector3(-9.5 + t * 0.5, h * 0.5, 4.0), "PumpHouseLeft"],
			# the front, round the shutter's gap (x -6.0 .. -1.2, y 1.0 .. 2.5; CoolingStation hangs it)
			[Vector3(3.5, h, t), Vector3(-7.75, h * 0.5, 0.5 + t * 0.5), "PumpHouseFront"],
			[Vector3(0.7, h, t), Vector3(-0.85, h * 0.5, 0.5 + t * 0.5), "PumpHouseFrontR"],
			[Vector3(4.8, 1.0, t), Vector3(-3.6, 0.5, 0.5 + t * 0.5), "PumpHouseSill"],
			[Vector3(4.8, h - 2.5, t), Vector3(-3.6, (h + 2.5) * 0.5, 0.5 + t * 0.5), "PumpHouseHead"],
			[Vector3(t, h, z0 - 0.5), Vector3(rx, h * 0.5, (0.5 + z0) * 0.5), "PumpHouseRightA"],
			[Vector3(t, h, 7.5 - z1), Vector3(rx, h * 0.5, (z1 + 7.5) * 0.5), "PumpHouseRightB"],
			[Vector3(t, h - PH_DOOR_H, PH_DOOR_W), Vector3(rx, (h + PH_DOOR_H) * 0.5, (z0 + z1) * 0.5), "PumpHouseLintel"]]:
		root.add_child(Build.solid_box(w[0], brick, w[1], Vector3.ZERO, w[2]))
	root.add_child(Build.box(Vector3(8.5, 0.05, 6.5), ToonMat.make(Color(0.42, 0.40, 0.37)), Vector3(-5.0, 0.22, 4.0), Vector3.ZERO, "PumpHouseFloor"))
	var wood := ToonMat.make(Color(0.48, 0.34, 0.22))
	root.add_child(Build.solid_box(Vector3(0.8, 0.9, 2.4), wood, Vector3(-8.85, 0.45, 4.6), Vector3.ZERO, "Workbench"))
	root.add_child(Build.cyl(0.13, 0.22, ToonMat.make(Color(0.70, 0.72, 0.74), 0.01), Vector3(-8.85, 1.02, 4.25), Vector3.ZERO, 12, "Kettle"))
	root.add_child(Build.cyl(0.05, 0.1, ToonMat.make(Color(0.85, 0.85, 0.80)), Vector3(-8.75, 0.95, 4.9), Vector3.ZERO, 8, "Mug"))
	root.add_child(Build.box(Vector3(0.45, 0.28, 0.3), ToonMat.make(Color(0.70, 0.20, 0.16)), Vector3(-8.85, 1.04, 3.7), Vector3.ZERO, "ToolBox"))
	var chair := ToonMat.make(Color(0.40, 0.30, 0.20))
	root.add_child(Build.solid_box(Vector3(0.5, 0.06, 0.5), chair, Vector3(-7.7, 0.48, 3.6), Vector3.ZERO, "ChairSeat"))
	root.add_child(Build.box(Vector3(0.5, 0.55, 0.06), chair, Vector3(-7.95, 0.78, 3.6), Vector3(0, 90, 0), "ChairBack"))
	for lx in [-0.2, 0.2]:
		for lz in [-0.2, 0.2]:
			root.add_child(Build.box(Vector3(0.04, 0.45, 0.04), chair, Vector3(-7.7 + lx, 0.23, 3.6 + lz), Vector3.ZERO, "ChairLeg"))
	root.add_child(Build.box(Vector3(0.55, 1.0, 0.14), ToonMat.make(Color(0.22, 0.32, 0.24)), Vector3(-7.0, 1.55, 7.27), Vector3.ZERO, "Coat"))
	root.add_child(Build.cyl(0.03, 0.12, ToonMat.make(C_STEEL), Vector3(-7.0, 2.1, 7.32), Vector3(90, 0, 0), 6, "CoatHook"))
	root.add_child(Build.box(Vector3(0.5, 0.65, 0.02), ToonMat.flat(Color(0.95, 0.94, 0.88)), Vector3(-4.2, 1.85, 7.36), Vector3.ZERO, "Calendar"))
	root.add_child(Build.label3d("MARCH", Vector3(-4.2, 2.08, 7.34), Vector3(0, 180, 0), 0.07, Color(0.6, 0.15, 0.12)))
	var bulb := StandardMaterial3D.new()
	bulb.albedo_color = Color(1.0, 0.92, 0.70)
	bulb.emission_enabled = true
	bulb.emission = Color(1.0, 0.85, 0.55)
	bulb.emission_energy_multiplier = 3.0
	root.add_child(Build.cyl(0.01, 0.5, ToonMat.make(Color(0.1, 0.1, 0.1)), Vector3(-5.0, 4.6, 4.0), Vector3.ZERO, 4, "BulbFlex"))
	root.add_child(Build.sphere(0.08, bulb, Vector3(-5.0, 4.3, 4.0), Vector3.ONE, "Bulb"))
	var lamp := OmniLight3D.new()
	lamp.name = "PumpHouseLight"
	lamp.position = Vector3(-5.0, 4.15, 4.0)
	lamp.light_color = Color(1.0, 0.86, 0.62)
	lamp.light_energy = 1.4
	lamp.omni_range = 9.0
	root.add_child(lamp)


## A catwalk round the top of the water tower, with a ladder up to it on the
## road side: the pump house key hangs up there (`CoolingStation`). Railed all
## round except where the ladder comes up.
const TOWER_CATWALK_Y := 14.5

func _tower_catwalk(tower: Node3D, body: StaticBody3D) -> void:
	var steel := ToonMat.make(C_STEEL)
	var deck := ToonMat.make(Color(0.42, 0.44, 0.46), 0.01)
	var y := TOWER_CATWALK_Y
	var n := 24
	for k in n:
		var a := TAU * k / n
		var dir := Vector3(sin(a), 0, cos(a))
		var rot := Vector3(0, rad_to_deg(a), 0)    # local X along the ring, local Z outwards
		var seg := Build.box(Vector3(1.45, 0.15, 1.2), deck, dir * 5.2 + Vector3(0, y - 0.075, 0), rot, "Catwalk")
		tower.add_child(seg)
		body.add_child(_box_shape(Vector3(1.45, 0.15, 1.2), Transform3D(Basis.from_euler(Vector3(0, a, 0)), tower.position + dir * 5.2 + Vector3(0, y - 0.075, 0))))
		# the ladder comes up at a = 0 (towards +Z): no rail there
		if k == 0:
			continue
		tower.add_child(Build.box(Vector3(1.5, 0.05, 0.05), steel, dir * 5.75 + Vector3(0, y + 1.05, 0), rot, "Rail"))
		tower.add_child(Build.box(Vector3(1.5, 0.04, 0.04), steel, dir * 5.75 + Vector3(0, y + 0.55, 0), rot, "RailMid"))
		tower.add_child(Build.box(Vector3(0.05, 1.1, 0.05), steel, Vector3(sin(a + PI / n), 0, cos(a + PI / n)) * 5.75 + Vector3(0, y + 0.55, 0), Vector3.ZERO, "RailPost"))
		body.add_child(_box_shape(Vector3(1.5, 1.2, 0.1), Transform3D(Basis.from_euler(Vector3(0, a, 0)), tower.position + dir * 5.75 + Vector3(0, y + 0.6, 0))))
	body.add_child(_cyl_shape(tower.position + Vector3(0, 17.5, 0), 4.6, 6.0))
	Ladder.make(tower, Vector3(0, 0, 6.25), y + 0.1, Vector3(0, 0, -1), Vector3(0, y + 0.1, 5.2), "TowerLadder")
	poi["water_tower_catwalk"] = facility_xf * (tower.position + Vector3(0, y + 0.2, 5.2))


## White development blocks (the user, 2026-12-22): everything plain goes
## near-white or pale grey, so colour is left to what the puzzle uses.
func _dev_blocks(root: Node3D, keep: Node) -> void:
	const PALE := ["Yard", "PumpHouseFloor", "PumpHouseRoof", "ShedRoof", "TankRoof", "TankCap", "Rail", "RailMid", "RailPost", "Catwalk", "Intake", "TankFeed", "Leg0", "Leg1", "Leg2", "Leg3", "Workbench", "ToolShed"]
	for n in root.find_children("*", "MeshInstance3D", true, false):
		if keep.is_ancestor_of(n):
			continue
		var m := n as MeshInstance3D
		var nm := String(m.name) + "|" + String(m.get_parent().name)
		if nm.contains("Bulb") or nm.contains("Mug") or nm.contains("Kettle") or nm.contains("ToolBox"):
			continue
		var pale := false
		for k in PALE:
			pale = pale or nm.contains(k)
		m.material_override = ToonMat.dev(Color(0.80, 0.82, 0.85) if pale else Color(0.96, 0.96, 0.97))


## The Bessi water works: pump house, tanks and pipes down to the river. The
## cooling-station puzzle (A5) is built into this site.
func _water_facility(at: Vector3) -> void:
	var pos := at
	pos.y = _h(pos.x, pos.z)
	var root := Node3D.new()
	root.name = "WaterFacility"
	root.position = pos
	var rp := _snap(river, Vector2(at.x, at.z))
	var to_river := Vector3(rp.x - at.x, 0, rp.z - at.z)
	root.basis = Basis.looking_at(to_river, Vector3.UP)     # -Z points at the river
	facility_xf = root.transform
	var brick := ToonMat.make(Color(0.66, 0.40, 0.32))
	var concrete := ToonMat.make(Color(0.70, 0.70, 0.68))
	var pipe := ToonMat.make(Color(0.36, 0.52, 0.60), 0.012)
	var body := StaticBody3D.new()
	root.add_child(body)
	root.add_child(Build.box(Vector3(24.0, 0.2, 20.0), concrete, Vector3(0, 0.1, 0), Vector3.ZERO, "Yard"))
	_pump_house(root, brick)
	root.add_child(Build.box(Vector3(9.8, 0.4, 7.8), ToonMat.make(Color(0.36, 0.38, 0.42)), Vector3(-5.0, 5.2, 4.0), Vector3.ZERO, "PumpHouseRoof"))
	for t in 2:
		var tp := Vector3(5.0 + t * 5.5, 0, 5.0)
		root.add_child(Build.solid_cyl(2.2, 5.5, concrete, tp + Vector3(0, 2.75, 0), Vector3.ZERO, "Tank%d" % t))
		root.add_child(Build.dome(2.25, ToonMat.make(Color(0.56, 0.58, 0.60)), tp + Vector3(0, 5.5, 0), Vector3.ONE, "TankCap"))
	# intake pipes running from the pump house to the river
	for k in 2:
		var px := -6.0 + k * 2.0
		root.add_child(Build.cyl(0.35, 28.0, pipe, Vector3(px, 0.6, -14.0), Vector3(90, 0, 0), 10, "Intake"))
		body.add_child(_box_shape(Vector3(0.7, 0.7, 28.0), Transform3D(Basis(), Vector3(px, 0.6, -14.0))))
	root.add_child(Build.cyl(0.3, 7.0, pipe, Vector3(3.0, 3.0, 5.0), Vector3(0, 0, 90), 10, "TankFeed"))   # from the pump house wall (inside it is a room now)
	# the water tower from the prototype now belongs here
	var tower := Node3D.new()
	tower.position = Vector3(-12.0, 0, -6.0)
	for k in 4:
		var a := TAU * k / 4.0 + PI * 0.25
		var leg := Build.cyl(0.22, 15.0, ToonMat.make(C_STEEL), Vector3(cos(a) * 3.4, 7.0, sin(a) * 3.4), Vector3.ZERO, 8, "Leg%d" % k)
		leg.rotation_degrees = Vector3(sin(a) * 6.0, 0, -cos(a) * 6.0)
		tower.add_child(leg)
	tower.add_child(Build.cyl(4.6, 6.0, ToonMat.make(Color(0.86, 0.84, 0.78)), Vector3(0, 17.5, 0), Vector3.ZERO, 18, "Tank"))
	tower.add_child(Build.cone(4.9, 2.4, ToonMat.make(Color(0.72, 0.36, 0.30)), Vector3(0, 21.7, 0), Vector3.ZERO, 18, "TankRoof"))
	for side in [1.0, -1.0]:
		tower.add_child(Build.label3d("BESSI WATER CO.", Vector3(0, 17.8, 4.75 * side), Vector3(0, 0 if side > 0 else 180, 0), 0.9, Color(0.25, 0.30, 0.38)))
	body.add_child(_cyl_shape(Vector3(-12.0, 7.0, -6.0), 3.6, 14.0))
	root.add_child(tower)
	_tower_catwalk(tower, body)
	# the cooling-station puzzle lives in this yard
	var station := CoolingStation.new()
	station.name = "CoolingStation"
	root.add_child(station)
	cooling_station = station

	# a low tool shed, clear of the intake pipes; something glints on its
	# roof (optional: stack crates)
	# roof top at 1.31 m: one crate (0.45) is not enough to jump up, two stacked (0.9) are
	root.add_child(Build.solid_box(Vector3(3.0, 1.25, 2.4), ToonMat.make(Color(0.52, 0.46, 0.38)), Vector3(-1.8, 0.625, -7.5), Vector3.ZERO, "ToolShed"))
	root.add_child(Build.box(Vector3(3.3, 0.12, 2.7), ToonMat.make(Color(0.36, 0.38, 0.42)), Vector3(-1.8, 1.25, -7.5), Vector3.ZERO, "ShedRoof"))

	# visitor log by the pump house door
	root.add_child(Build.box(Vector3(0.45, 0.6, 0.12), ToonMat.make(Color(0.40, 0.30, 0.20)), Vector3(-7.8, 1.4, 0.4), Vector3.ZERO, "LogBox"))
	var log_area := Build.interact_area(Vector3(0.9, 1.0, 0.9), Vector3(-7.8, 1.4, 0.0), "Read the visitor log", func(p):
		p.say("VISITOR LOG - Bessi Water Co.\n\nThe last entry, nine days ago, in Naresh's handwriting:\n\"Naresh K.  -  passing through to Bessi  -  party of 2\"\n\nThe \"2\" has been scratched out and written over as a \"1\". Then scratched out again, and a \"2\" pressed so hard the pen went through the page.", 12.0), "LogArea")
	root.add_child(log_area)

	# a campsite down toward the river: one sleeping bag, two mugs
	var camp := Node3D.new()
	camp.name = "Campsite"
	camp.position = Vector3(3.0, 0, -18.0)
	root.add_child(camp)
	camp.add_child(Build.box(Vector3(0.8, 0.18, 2.0), ToonMat.make(Color(0.25, 0.45, 0.30)), Vector3(0, 0.09, 0), Vector3.ZERO, "SleepingBag"))
	for k in 5:
		var a := TAU * k / 5.0
		camp.add_child(Build.sphere(0.18, ToonMat.make(C_ROCK), Vector3(1.6 + cos(a) * 0.45, 0.08, sin(a) * 0.45), Vector3(1, 0.6, 1), "FireStone"))
	camp.add_child(Build.box(Vector3(0.5, 0.06, 0.5), ToonMat.make(Color(0.15, 0.13, 0.12)), Vector3(1.6, 0.03, 0), Vector3.ZERO, "Ashes"))
	for mx in [0.9, 1.1]:
		camp.add_child(Build.cyl(0.05, 0.1, ToonMat.make(Color(0.85, 0.3, 0.3) if mx < 1.0 else Color(0.3, 0.5, 0.85)), Vector3(mx, 0.05, 0.9), Vector3.ZERO, 8, "Mug"))
	var camp_area := Build.interact_area(Vector3(3.5, 1.2, 3.0), Vector3(0.8, 0.6, 0.3), "Look around the campsite", func(p):
		p.say("A cold fire ring. One sleeping bag, rolled out neatly - only one.\nTwo mugs, both used, set side by side as if for a conversation.\nScratched into a stone: N + ", 10.0), "CampArea")
	camp.add_child(camp_area)

	# chain-link fence on the road side, with a gate gap
	for fx in range(-11, 12, 2):
		if absf(fx) < 3:
			continue
		root.add_child(Build.cyl(0.05, 2.0, ToonMat.make(C_STEEL), Vector3(fx, 1.0, 10.0), Vector3.ZERO, 5, "FencePost"))
	_dev_blocks(root, station)
	world.add_child(root)
	poi["facility"] = pos
	poi["pump_handle"] = root.transform * (CoolingStation.PUMP_POS + Vector3(0, 0.9, 0))
	poi["valve_a"] = root.transform * (CoolingStation.A_POS + Vector3(0, 1.0, 0))
	poi["valve_b"] = root.transform * (CoolingStation.B_POS + Vector3(0, 1.0, 0))
	poi["shed_roof"] = root.transform * Vector3(-1.8, 1.31, -7.5)
	poi["radiator_yard"] = root.transform * Vector3(0, 0, -6.0)


func _radio_mast(at: Vector3) -> void:
	var pos := at
	pos.y = _h(pos.x, pos.z)
	var root := Node3D.new()
	root.name = "RadioMast"
	root.position = pos
	var steel := ToonMat.make(Color(0.80, 0.30, 0.26), 0.012)
	var white := ToonMat.make(Color(0.92, 0.92, 0.90), 0.012)
	var h := 42.0
	for seg in 7:
		root.add_child(Build.cyl(0.6 - seg * 0.06, h / 7.0, steel if seg % 2 == 0 else white, Vector3(0, h / 7.0 * (seg + 0.5), 0), Vector3.ZERO, 6, "Seg"))
	root.add_child(Build.solid_box(Vector3(4.0, 2.8, 3.0), ToonMat.make(Color(0.70, 0.70, 0.66)), Vector3(4.0, 1.4, 0), Vector3.ZERO, "Hut"))
	var beacon := Spinner.new()
	beacon.name = "Beacon"
	beacon.blink_period = 1.6
	beacon.position = Vector3(0, h + 0.4, 0)
	beacon.add_child(Build.sphere(0.5, ToonMat.make(Color(1.0, 0.2, 0.15), 0.0, 0.5, Color(1.0, 0.15, 0.1)), Vector3.ZERO, Vector3.ONE, "Light"))
	root.add_child(beacon)
	var body := StaticBody3D.new()
	body.add_child(_cyl_shape(Vector3(0, h * 0.5, 0), 0.6, h))
	root.add_child(body)
	world.add_child(root)
	poi["radio_mast"] = pos


## Where Pump House Road crosses the river: an old timber bridge whose middle
## span is gone. Decks either side are solid; `RampJump` (built with the huts
## in `_bridge_hut_and_power`) stands at the near edge of the gap.
func _broken_bridge() -> void:
	var road := network.road("pump_house_road")
	var root := Node3D.new()
	root.name = "BrokenBridge"
	world.add_child(root)
	var body := StaticBody3D.new()
	body.name = "BridgeDeck"
	root.add_child(body)
	var wood := ToonMat.make(Color(0.50, 0.36, 0.24), 0.012)
	var span_idx: Array[int] = []
	for i in road.point_count():
		var p := road.point(i)
		if Landscape.river_distance(p.x, p.z) < Landscape.RIVER_HALF + 7.0:
			span_idx.append(i)
	if span_idx.is_empty():
		push_warning("Pump House Road never crosses the river")
		return
	var first := span_idx[0]
	var last := span_idx[span_idx.size() - 1]
	var mid := (first + last) / 2
	# the deck starts two planks out on solid ground at each end (it used to
	# start over the bank's dip: a 0.4 m step nobody on foot could climb,
	# found walking onto it, 2026-10-18), with a ramp plate up from the road
	const EXTRA := 2
	const GAP_FAR := 5           # the far edge, samples past the middle: ~14 m of open river
	for e in [[first - 1 - EXTRA, 1.0], [last + 1 + EXTRA, -1.0]]:
		var ei: int = e[0]
		var dir: float = e[1]
		var top := road.point(ei) + Vector3.UP * 0.17      # the deck's top at its end
		var fw := road.forward(ei) * dir
		var foot := top - fw * 1.6
		foot.y = _h(foot.x, foot.z) + 0.02
		var rxf := Transform3D(Basis.looking_at(top - foot, Vector3.UP), (top + foot) * 0.5 + Vector3.DOWN * 0.05)
		var rsize := Vector3(Landscape.ROAD_HALF * 2.0 + 0.6, 0.1, top.distance_to(foot) + 0.1)
		var ramp := Build.box(rsize, ToonMat.make(Color(0.36, 0.36, 0.38), 0.012))
		ramp.transform = rxf
		root.add_child(ramp)
		body.add_child(_box_shape(rsize, rxf))
	for i in range(first - 1 - EXTRA, last + 1 + EXTRA):
		if i >= mid - 2 and i <= mid + GAP_FAR - 1:
			continue               # the missing middle span
		var a := road.point(i)
		var b := road.point(i + 1)
		var c := (a + b) * 0.5
		var xf := Transform3D(Basis.looking_at(b - a, Vector3.UP), c + Vector3.UP * 0.02)
		var plank := Build.box(Vector3(Landscape.ROAD_HALF * 2.0 + 0.6, 0.3, a.distance_to(b) + 0.05), wood)
		plank.transform = xf
		root.add_child(plank)
		body.add_child(_box_shape(Vector3(Landscape.ROAD_HALF * 2.0 + 0.6, 0.3, a.distance_to(b) + 0.05), xf))
		if i % 2 == 0:
			for s in [-1.0, 1.0]:
				var post := Build.cyl(0.12, 1.2, wood, c + road.right(i) * s * (Landscape.ROAD_HALF + 0.2) + Vector3.UP * 0.6, Vector3.ZERO, 6, "RailPost")
				root.add_child(post)
	# piers under the ends of the gap
	for gi in [mid - 3, mid + GAP_FAR + 1]:
		var gp := road.point(gi)
		var pier_h := gp.y - _h(gp.x, gp.z) + 0.5   # right down to the river bed (they stopped 7 m down, in mid air)
		root.add_child(Build.cyl(0.5, pier_h, wood, gp + Vector3.DOWN * pier_h * 0.5, Vector3.ZERO, 8, "Pier"))
	# a warning sign on each approach, beside the road (nobody bothered with
	# a barrier: the bridge has been out for years)
	for end in [[first - 14, 1.0], [last + 14, -1.0]]:
		var bi: int = end[0]
		var fwd := road.forward(bi) * float(end[1])
		var sign_n := Node3D.new()
		sign_n.transform = Transform3D(Basis.looking_at(fwd, Vector3.UP), road.point(bi) + road.right(bi) * 5.5)
		sign_n.add_child(Build.cyl(0.07, 2.4, ToonMat.make(C_STEEL), Vector3(0, 1.2, 0), Vector3.ZERO, 6, "Post"))
		sign_n.add_child(Build.box(Vector3(1.8, 1.0, 0.06), ToonMat.make(Color(0.98, 0.82, 0.20)), Vector3(0, 2.3, 0), Vector3.ZERO, "Plate"))
		sign_n.add_child(Build.label3d("BRIDGE\nOUT", Vector3(0, 2.3, 0.05), Vector3.ZERO, 0.32, Color(0.15, 0.12, 0.10)))
		root.add_child(sign_n)
	poi["bridge"] = road.point(mid)
	poi["ramp_approach"] = road.point(first - 14)
	bridge_span = Vector2i(first, last)
	bridge_mid = mid


## D8: the bridge's dead control hut on the near bank (the leaf it worked is
## worked from it) and the power line to it from the water works: a turbine
## where the intake pipes meet the river, poles in the yard, then a pole every
## 30 m along the road to the hut. `PowerLine` lights it when the blue tank fills.
func _bridge_hut_and_power() -> void:
	var road := network.road("pump_house_road")
	var hi := bridge_span.x - 9
	# the hut goes on the side of the road farther from the water works
	var fac := facility_xf.origin
	var s := 1.0 if (road.point(hi) + road.right(hi) * 10.0).distance_to(fac) > (road.point(hi) - road.right(hi) * 10.0).distance_to(fac) else -1.0
	var out := road.right(hi) * s
	out.y = 0.0
	out = out.normalized()
	var hp := road.point(hi) + out * (Landscape.ROAD_HALF + 4.5)
	var floor_y := road.point(hi).y + 0.25
	for c in [Vector2(-1.8, -1.8), Vector2(1.8, -1.8), Vector2(-1.8, 1.8), Vector2(1.8, 1.8)]:
		floor_y = maxf(floor_y, _h(hp.x + c.x, hp.z + c.y) + 0.15)
	hp.y = floor_y
	var hut := Node3D.new()
	hut.name = "BridgeHut"
	var z := out                            # +Z away from the road, the door on -Z
	var x := Vector3.UP.cross(z).normalized()
	hut.transform = Transform3D(Basis(x, Vector3.UP, z), hp)
	world.add_child(hut)
	var toward_bridge := signf(x.dot(road.forward(hi)))     # local X side that faces the bridge
	var wall := ToonMat.make(Color(0.78, 0.74, 0.62))
	var trim := ToonMat.make(Color(0.30, 0.44, 0.40))
	const W := 3.4
	const H := 2.6
	const T := 0.15
	hut.add_child(Build.solid_box(Vector3(W, 0.2, W), ToonMat.make(C_WOOD), Vector3(0, -0.1, 0), Vector3.ZERO, "HutFloor"))
	hut.add_child(Build.box(Vector3(W + 0.5, 0.18, W + 0.5), ToonMat.make(Color(0.36, 0.38, 0.42)), Vector3(0, H + 0.09, 0), Vector3.ZERO, "HutRoof"))
	var roof_body := StaticBody3D.new()
	roof_body.add_child(_box_shape(Vector3(W + 0.5, 0.18, W + 0.5), Transform3D(Basis(), Vector3(0, H + 0.09, 0))))
	hut.add_child(roof_body)
	# back wall, and the far side wall
	hut.add_child(Build.solid_box(Vector3(W, H, T), wall, Vector3(0, H * 0.5, W * 0.5), Vector3.ZERO, "WallBack"))
	hut.add_child(Build.solid_box(Vector3(T, H, W), wall, Vector3(-toward_bridge * W * 0.5, H * 0.5, 0), Vector3.ZERO, "WallSide"))
	# the bridge side: a wide window above waist height
	var bx := toward_bridge * W * 0.5
	hut.add_child(Build.solid_box(Vector3(T, 1.0, W), wall, Vector3(bx, 0.5, 0), Vector3.ZERO, "WallBridgeLow"))
	hut.add_child(Build.solid_box(Vector3(T, 0.5, W), wall, Vector3(bx, H - 0.25, 0), Vector3.ZERO, "WallBridgeHigh"))
	# an open window (no glass): a sill and a middle post
	hut.add_child(Build.box(Vector3(0.3, 0.06, W), trim, Vector3(bx, 1.03, 0), Vector3.ZERO, "WindowSill"))
	hut.add_child(Build.box(Vector3(0.1, 1.1, 0.1), trim, Vector3(bx, 1.55, 0), Vector3.ZERO, "WindowPost"))
	# the road side: a door gap in the middle
	for side in [-1.0, 1.0]:
		hut.add_child(Build.solid_box(Vector3(1.1, H, T), wall, Vector3(side * (W * 0.5 - 0.55), H * 0.5, -W * 0.5), Vector3.ZERO, "WallFront"))
	hut.add_child(Build.solid_box(Vector3(1.2, 0.5, T), wall, Vector3(0, H - 0.25, -W * 0.5), Vector3.ZERO, "WallDoorHead"))
	hut.add_child(Build.box(Vector3(1.4, 0.25, 0.05), trim, Vector3(0, H + 0.35, -W * 0.5 - 0.05), Vector3.ZERO, "HutSign"))
	hut.add_child(Build.label3d("BRIDGE CONTROL", Vector3(0, H + 0.35, -W * 0.5 - 0.09), Vector3(0, 180, 0), 0.16, Color(0.95, 0.92, 0.8)))
	# stilts down to the ground, and a ramp from the ground up to the door
	for c in [Vector2(-1.5, -1.5), Vector2(1.5, -1.5), Vector2(-1.5, 1.5), Vector2(1.5, 1.5)]:
		var g := hut.transform * Vector3(c.x, 0, c.y)
		var drop := floor_y - _h(g.x, g.z)
		if drop > 0.25:
			hut.add_child(Build.cyl(0.1, drop + 0.3, ToonMat.make(C_WOOD), Vector3(c.x, -drop * 0.5, c.y), Vector3.ZERO, 6, "Stilt"))
	var door_out := hut.transform * Vector3(0, 0, -W * 0.5 - 2.4)
	var rise := floor_y - _h(door_out.x, door_out.z)
	if rise > 0.12:
		var run := 2.4
		var ang := atan2(rise, run)
		var len := sqrt(rise * rise + run * run)
		var ramp := Build.solid_box(Vector3(1.2, 0.12, len + 0.2), ToonMat.make(C_WOOD), Vector3(0, -rise * 0.5 - 0.06, -W * 0.5 - run * 0.5), Vector3(-rad_to_deg(ang), 0, 0), "HutRamp")
		hut.add_child(ramp)
	poi["bridge_hut"] = hp
	poi["bridge_hut_door"] = hut.transform * Vector3(0, 0, -W * 0.5 - 1.2)

	# the poles: by the turbine, in the yard, then along the road on the hut's side
	var feet: Array[Vector3] = []
	var sides: Array[Vector3] = []
	var turbine_xf := facility_xf * Transform3D(Basis(), Vector3(-9.0, 0, -22.0))
	turbine_xf.origin.y = _h(turbine_xf.origin.x, turbine_xf.origin.z)
	for lp in [Vector3(-9.0, 0, -18.5), Vector3(-11.0, 0, 8.8)]:
		feet.append(facility_xf * lp)
	var gate := facility_xf * Vector3(0, 0, 10.0)
	var fi := int(road.nearest(gate.x, gate.z)["index"])
	var i := fi + 6
	while i < hi - 4:
		var r := road.right(i) * s
		r.y = 0.0
		feet.append(road.point(i) + r.normalized() * (Landscape.ROAD_HALF + 2.6))
		sides.append(-r.normalized())
		i += 15
	# the first two face the next pole
	for k in 2:
		var d := feet[k + 1] - feet[k]
		d.y = 0.0
		sides.insert(k, d.normalized())
	for k in feet.size():
		feet[k].y = _h(feet[k].x, feet[k].z)
	var line := PowerLine.new()
	line.name = "PowerLine"
	world.add_child(line)
	line.setup(cooling_station, turbine_xf, feet, sides, hut.transform * Vector3(0, H - 0.35, 0))

	# the ramp at the near edge of the gap, the hut on the far bank; the dead
	# lever panel in the near hut's window
	var pa := road.point(bridge_mid - 2)
	var pb := road.point(bridge_mid + 5)
	var fwd := (pb - pa).normalized()
	var bz := -fwd
	var bxa := Vector3.UP.cross(bz).normalized()
	var bxf := Transform3D(Basis(bxa, bz.cross(bxa), bz), pa + Vector3.UP * 0.17)
	var win := hut.transform.basis.x * toward_bridge   # from the hut out through its window
	var panel_xf := Transform3D(Basis.looking_at(win, Vector3.UP), hut.transform * Vector3(bx - toward_bridge * 0.55, 0, -0.5))
	var bank := _swim_out(road, range(bridge_span.x - 6, bridge_mid - 1), out, bridge_span.x - 8)
	var bank_far := _swim_out(road, range(bridge_span.y + 8, bridge_mid + 5, -1), out, bridge_span.y + 8)
	# the van's restart: a 100 m run-up to the ramp's foot; on the far side, on
	# the road away from the gap
	var r_i := bridge_mid - 2 - int(round((RampJump.RAMP_LEN + RampJump.RUNUP) / Route.SAMPLE_SPACING))
	var van_start := Transform3D(Basis.looking_at(road.forward(r_i), Vector3.UP), road.point(r_i) + Vector3.UP * 0.9)
	var f_i := bridge_span.y + 18
	var far_start := Transform3D(Basis.looking_at(road.forward(f_i), Vector3.UP), road.point(f_i) + Vector3.UP * 0.9)
	# the far bank's hut, on the hut side of the road, its door facing the road
	var h_i := bridge_span.y + 6
	var hp2 := road.point(h_i) + out * (Landscape.ROAD_HALF + 4.0)
	var h_y := road.point(h_i).y
	for c in [Vector2(-2.0, -2.0), Vector2(2.0, -2.0), Vector2(-2.0, 2.0), Vector2(2.0, 2.0)]:
		h_y = maxf(h_y, _h(hp2.x + c.x, hp2.z + c.y))
	hp2.y = h_y + 0.1
	var h_z := out
	var h_xa := Vector3.UP.cross(h_z).normalized()
	var far_hut_xf := Transform3D(Basis(h_xa, Vector3.UP, h_z), hp2)
	var rj := RampJump.new()
	rj.name = "RampJump"
	world.add_child(rj)
	rj.setup(bxf, pa.distance_to(pb), Landscape.ROAD_HALF * 2.0 + 0.6, panel_xf, far_hut_xf, bank, bank_far, van_start, far_start)
	poi["ramp_foot"] = bxf * Vector3(0, 0.1, RampJump.RAMP_LEN)
	poi["ramp_lip"] = bxf.origin
	poi["bridge_panel"] = panel_xf.origin
	poi["bridge_far"] = road.point(bridge_mid + 9)
	poi["bridge_bank"] = bank
	poi["van_start"] = van_start.origin
	poi["far_hut"] = hp2
	poi["turbine"] = turbine_xf.origin
	poi["power_line_first"] = feet[2]
	poi["power_line_last"] = feet[feet.size() - 1]


## Where a swimmer climbs out on one bank: dry, beside the deck, not too steep.
func _swim_out(road: Route, samples: Array, out: Vector3, fallback: int) -> Vector3:
	var pa := road.point(bridge_mid)
	var water_y := Landscape.river_water_level(int(Landscape.river.nearest(pa.x, pa.z)["index"]))
	for si in samples:
		for off in [Landscape.ROAD_HALF + 1.5, Landscape.ROAD_HALF + 3.5, Landscape.ROAD_HALF + 5.5]:
			var q: Vector3 = road.point(si) + out * float(off)
			var g := _h(q.x, q.z)
			if g < water_y + 0.25 or Landscape.river_distance(q.x, q.z) > Landscape.RIVER_HALF + 3.0:
				continue
			var slope := maxf(absf(_h(q.x + 1.0, q.z) - _h(q.x - 1.0, q.z)), absf(_h(q.x, q.z + 1.0) - _h(q.x, q.z - 1.0))) * 0.5
			if slope <= 0.45:
				return Vector3(q.x, g + 0.05, q.z)
	var at := road.point(fallback) + out * (Landscape.ROAD_HALF + 2.0)
	at.y = _h(at.x, at.z) + 0.05
	return at


## The destination silhouette: five giant stone-and-crimson rose monuments on the
## coastal sand-dune hill, with a weathered cracked stone plaza, east dune steps,
## driftwood entrance post with Naresh's note, and coastal rocks & sea-grass.
func _five_roses(at: Vector3) -> void:
	var root := Node3D.new()
	root.name = "FiveRoses"
	world.add_child(root)

	var centre := at
	centre.y = Landscape.plateau_height(MOUNDS[0])

	# Stone plaza, flush with the plateau: its top is a low 8 cm lip the
	# player's capsule rolls straight over.
	const PLAZA_R := 30.0
	const PLAZA_TOP := 0.08
	const ENTRY_ANGLE := 0.244346       # +14 deg (east-southeast, centered between star & windmill roses)
	var solid := StaticBody3D.new()
	solid.name = "RosesSolid"
	root.add_child(solid)
	var plaza_mat := ToonMat.make(Color(0.45, 0.43, 0.41), 0.025)
	var plaza_mi := Build.cyl(PLAZA_R, 0.6, plaza_mat, centre + Vector3(0, PLAZA_TOP - 0.3, 0), Vector3.ZERO, 40, "Plaza")
	plaza_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(plaza_mi)
	solid.add_child(_cyl_shape(centre + Vector3(0, PLAZA_TOP - 0.3, 0), PLAZA_R, 0.6))

	# Weathered cracked coastal stone paving overlays & dark fissure lines (flush, no shadows)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261209
	var slab_mats: Array[Material] = [
		ToonMat.make(Color(0.39, 0.37, 0.36), 0.0),
		ToonMat.make(Color(0.51, 0.48, 0.45), 0.0),
		ToonMat.make(Color(0.42, 0.41, 0.39), 0.0),
	]
	var crack_mat := ToonMat.flat(Color(0.18, 0.17, 0.18))
	for si in 20:
		var sa := TAU * float(si) / 20.0 + rng.randf_range(-0.12, 0.12)
		var sr := rng.randf_range(6.5, 25.5)
		var sw := rng.randf_range(2.4, 5.2)
		var sd := rng.randf_range(2.0, 4.4)
		var slab := Build.box(Vector3(sw, 0.012, sd), slab_mats[si % slab_mats.size()],
			centre + Vector3(cos(sa) * sr, PLAZA_TOP + 0.002, sin(sa) * sr),
			Vector3(0, rng.randf_range(0.0, 180.0), 0), "PlazaSlab%d" % si)
		slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		slab.visibility_range_end = 150.0
		root.add_child(slab)
	for ci in 14:
		var ca := TAU * float(ci) / 14.0 + rng.randf_range(-0.18, 0.18)
		var cr := rng.randf_range(5.0, 26.0)
		var clen := rng.randf_range(2.2, 5.8)
		var crack := Build.box(Vector3(clen, 0.010, rng.randf_range(0.05, 0.10)), crack_mat,
			centre + Vector3(cos(ca) * cr, PLAZA_TOP + 0.005, sin(ca) * cr),
			Vector3(0, rng.randf_range(0.0, 180.0), 0), "PlazaCrack%d" % ci)
		crack.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		crack.visibility_range_end = 120.0
		root.add_child(crack)

	# Segmented weathered stone rim curbing around the perimeter (wide open entrance on east side)
	var kerb_mats: Array[Material] = [
		ToonMat.make(Color(0.32, 0.31, 0.32), 0.016),
		ToonMat.make(Color(0.38, 0.36, 0.35), 0.016),
	]
	const RIM_SEGS := 32
	for ri in RIM_SEGS:
		var ra := TAU * float(ri) / float(RIM_SEGS)
		if absf(wrapf(ra - ENTRY_ANGLE, -PI, PI)) < deg_to_rad(13.5):
			continue
		var r_pos := centre + Vector3(cos(ra) * (PLAZA_R - 0.55), PLAZA_TOP + 0.06 + rng.randf_range(-0.02, 0.03), sin(ra) * (PLAZA_R - 0.55))
		var seg_len := TAU * (PLAZA_R - 0.55) / float(RIM_SEGS) - 0.22
		var kerb := Build.box(Vector3(0.88, 0.34, seg_len), kerb_mats[ri % 2], r_pos,
			Vector3(rng.randf_range(-1.5, 1.5), -rad_to_deg(ra), rng.randf_range(-1.5, 1.5)), "PlazaRim%d" % ri)
		kerb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		kerb.visibility_range_end = 180.0
		root.add_child(kerb)

	# Weathered stone steps on the east / beach-facing side descending cleanly onto the sandy trail
	var entry_dir := Vector3(cos(ENTRY_ANGLE), 0.0, sin(ENTRY_ANGLE)).normalized()
	var steps_node := Node3D.new()
	steps_node.name = "EastSteps"
	steps_node.position = centre + entry_dir * (PLAZA_R - 0.35)
	steps_node.basis = Basis.looking_at(entry_dir, Vector3.UP)     # -Z outward toward beach, +Z inward to plaza
	root.add_child(steps_node)
	var foot_world := centre + entry_dir * (PLAZA_R + 5.2)
	var y_top := centre.y + PLAZA_TOP
	var y_bot := _h(foot_world.x, foot_world.z) - 0.05
	var step_count := 5
	var total_run := 5.4
	var step_d := total_run / float(step_count)
	var step_mat := ToonMat.make(Color(0.42, 0.40, 0.38), 0.018)
	var cheek_mat := ToonMat.make(Color(0.30, 0.29, 0.30), 0.018)
	for si in step_count:
		var u := (float(si) + 0.5) / float(step_count)
		var sy := lerpf(y_top - 0.04, y_bot + 0.05, u) - steps_node.position.y
		var sz := -float(si + 1) * step_d + step_d * 0.5
		var step_w := 7.6 + float(si) * 0.22
		var st_mi := Build.box(Vector3(step_w, 0.42, step_d + 0.14), step_mat, Vector3(0, sy - 0.16, sz), Vector3.ZERO, "Step%d" % si)
		st_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		steps_node.add_child(st_mi)
	# Smooth walkable ramp collider under the steps so players never snag on stair lips
	var ramp_rise := y_top - y_bot
	var ramp_len := sqrt(total_run * total_run + ramp_rise * ramp_rise) + 0.5
	var ramp_ang := atan2(ramp_rise, total_run)
	var ramp_local := Transform3D(Basis(Vector3.RIGHT, -ramp_ang), Vector3(0, (y_top + y_bot) * 0.5 - steps_node.position.y - 0.12, -total_run * 0.5))
	solid.add_child(_box_shape(Vector3(8.2, 0.24, ramp_len), steps_node.transform * ramp_local))
	# Low weathered stone cheek walls flanking the east steps
	for sx in [-4.35, 4.35]:
		var cheek := Build.box(Vector3(0.62, 0.72, total_run + 0.6), cheek_mat,
			Vector3(sx, (y_top + y_bot) * 0.5 - steps_node.position.y + 0.14, -total_run * 0.5),
			Vector3(-rad_to_deg(ramp_ang) * 0.65, 0, 0), "StepCheek")
		cheek.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		steps_node.add_child(cheek)
	var entry_spot := centre + entry_dir * (PLAZA_R + 2.2)
	entry_spot.y = lerpf(y_top, y_bot, 2.55 / total_run) + 0.10
	poi["roses_entry"] = entry_spot

	# Driftwood entrance post + Naresh's note beside the north cheek of the east steps
	var post_world := steps_node.transform * Vector3(-4.85, 0.0, -1.6)
	post_world.y = _h(post_world.x, post_world.z)
	var post := Node3D.new()
	post.name = "DriftwoodPost"
	post.position = post_world
	# +Z faces outward (+entry_dir) toward arriving players
	post.basis = Basis.looking_at(-entry_dir, Vector3.UP)
	root.add_child(post)
	var drift_mat := ToonMat.make(Color(0.46, 0.41, 0.34), 0.016)
	post.add_child(Build.cyl(0.10, 2.15, drift_mat, Vector3(0, 0.92, 0), Vector3(0.0, 0, -3.5), 8, "Post"))
	post.add_child(Build.box(Vector3(0.58, 0.44, 0.06), drift_mat, Vector3(0, 1.38, 0.11), Vector3(0, 0, -2.5), "Board"))
	post.add_child(Build.sphere(0.32, cheek_mat, Vector3(-0.18, 0.10, 0.12), Vector3(1.2, 0.65, 1.0), "BaseRock1"))
	post.add_child(Build.sphere(0.24, cheek_mat, Vector3(0.22, 0.08, -0.08), Vector3(1.1, 0.6, 1.2), "BaseRock2"))
	var note_text := "Five stops on our road here. One stone won't stay lit unless someone holds the last one down till the next catches — good thing he's with me. - N"
	NareshNote.make(post, "roses_entry", Vector3(0.0, 1.38, 0.155), 0.0, note_text)
	poi["roses_entry_note"] = post.transform * Vector3(0.0, 1.38, 0.17)

	# Irregular natural coastal boulder clumps (half-sunk) & sea-grass tufts around the outer rim
	var rock_mats: Array[Material] = [
		ToonMat.make(Color(0.34, 0.33, 0.34), 0.02),
		ToonMat.make(Color(0.44, 0.42, 0.40), 0.02),
	]
	var grass_mats: Array[Material] = [
		ToonMat.make(Color(0.32, 0.43, 0.24), 0.0),
		ToonMat.make(Color(0.48, 0.47, 0.26), 0.0),
	]
	for cl in 14:
		var ca := TAU * float(cl) / 14.0 + rng.randf_range(-0.16, 0.16)
		if absf(wrapf(ca - ENTRY_ANGLE, -PI, PI)) < deg_to_rad(23.0):
			continue
		var cr := PLAZA_R + rng.randf_range(1.4, 4.6)
		var cx := centre.x + cos(ca) * cr
		var cz := centre.z + sin(ca) * cr
		var rocks_n := rng.randi_range(2, 4)
		for rk in rocks_n:
			var rx := cx + rng.randf_range(-1.6, 1.6)
			var rz := cz + rng.randf_range(-1.6, 1.6)
			var ry := _h(rx, rz)
			var rr := rng.randf_range(0.45, 1.25)
			var b_mi := Build.sphere(rr, rock_mats[(cl + rk) % 2], Vector3(rx, ry + rr * 0.22, rz),
				Vector3(rng.randf_range(0.9, 1.4), rng.randf_range(0.55, 0.85), rng.randf_range(0.85, 1.3)), "RimBoulder")
			b_mi.rotation_degrees.y = rng.randf_range(0.0, 360.0)
			b_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			b_mi.visibility_range_end = 150.0
			root.add_child(b_mi)
		for gi in rng.randi_range(3, 5):
			var gx := cx + rng.randf_range(-2.2, 2.2)
			var gz := cz + rng.randf_range(-2.2, 2.2)
			var gy := _h(gx, gz)
			var gh := rng.randf_range(0.55, 1.05)
			var tuft := Build.cone(rng.randf_range(0.14, 0.26), gh, grass_mats[(cl + gi) % 2],
				Vector3(gx, gy + gh * 0.42, gz), Vector3(rng.randf_range(-16, 16), rng.randf_range(0, 360), rng.randf_range(-16, 16)), 5, "SeaGrass")
			tuft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tuft.visibility_range_end = 110.0
			root.add_child(tuft)

	var rose_nodes: Array = []
	var rose_bodies: Array = []
	for k in 5:
		var a := TAU * float(k) / 5.0 - PI * 0.5
		var p := centre + Vector3(cos(a) * 22.0, PLAZA_TOP, sin(a) * 22.0)
		var sc := 2.4 + k * 0.10
		var rose := _rose_monument(p, sc, a)
		rose.name = "Rose%d" % k
		root.add_child(rose)
		# plinth and stem are solid (their own body, so the rose can sink and
		# rise with it: E4); the bloom overhead does not need to be
		var rb := StaticBody3D.new()
		rb.name = "RoseBody%d" % k
		rb.position = p
		var base_shape := _cyl_shape(Vector3(0, 0.5 * sc, 0), 1.65 * sc, 1.05 * sc)
		base_shape.name = "BaseShape"
		rb.add_child(base_shape)
		var stem := _cyl_shape(Vector3(0, 6.6 * sc, 0), 0.45 * sc, 12.0 * sc)
		stem.name = "StemShape"
		rb.add_child(stem)
		root.add_child(rb)
		rose_nodes.append(rose)
		rose_bodies.append(rb)
	var roses := Roses.new()
	roses.name = "Roses"
	world.add_child(roses)
	roses.setup(self, rose_nodes, rose_bodies, centre)

	# welcome sign on the side facing the road in from the bridge
	var join: Vector3 = poi["bessi_join"]
	var to_join := join - centre
	to_join.y = 0.0
	var sign_pos := centre + to_join.normalized() * 34.0
	sign_pos.y = _h(sign_pos.x, sign_pos.z)
	var s := Node3D.new()
	s.name = "WelcomeSign"
	s.position = sign_pos
	s.basis = Basis.looking_at(-to_join, Vector3.UP)
	s.add_child(Build.cyl(0.16, 4.0, ToonMat.make(C_WOOD), Vector3(-2.4, 2.0, 0), Vector3.ZERO, 8, "PostL"))
	s.add_child(Build.cyl(0.16, 4.0, ToonMat.make(C_WOOD), Vector3(2.4, 2.0, 0), Vector3.ZERO, 8, "PostR"))
	s.add_child(Build.box(Vector3(6.4, 2.2, 0.18), ToonMat.make(Color(0.93, 0.90, 0.80)), Vector3(0, 3.4, 0), Vector3.ZERO, "Board"))
	s.add_child(Build.label3d("BESSI\nand the 5 ROSES", Vector3(0, 3.5, 0.12), Vector3.ZERO, 0.52, Color(0.70, 0.16, 0.24)))
	root.add_child(s)
	poi["roses"] = centre


func _rose_monument(pos: Vector3, scale: float, yaw: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Rose"
	n.position = pos
	n.rotation.y = yaw
	n.scale = Vector3.ONE * scale

	# High-contrast dark weathered charcoal-slate stone for plinth, stem, thorns, leaves & calyx
	var stone_dark := ToonMat.make(Color(0.19, 0.18, 0.21), 0.032)
	var stone_mid := ToonMat.make(Color(0.24, 0.22, 0.26), 0.032)
	var stone_top := ToonMat.make(Color(0.28, 0.26, 0.29), 0.028)
	var stone_thorn := ToonMat.make(Color(0.16, 0.15, 0.18), 0.024)

	# Stepped octagonal dark stone plinth (retracted cleanly when 5th rose lowers)
	var base := Node3D.new()
	base.name = "Base"
	n.add_child(base)
	base.add_child(Build.cyl(1.78, 0.42, stone_dark, Vector3(0, 0.21, 0), Vector3.ZERO, 8, "Tier0"))
	base.add_child(Build.cyl(1.46, 0.38, stone_mid, Vector3(0, 0.61, 0), Vector3(0, 22.5, 0), 8, "Tier1"))
	base.add_child(Build.cyl(1.12, 0.28, stone_top, Vector3(0, 0.94, 0), Vector3.ZERO, 8, "Tier2"))

	# Tapered dark weathered stone stem
	var stem_mesh := CylinderMesh.new()
	stem_mesh.bottom_radius = 0.50
	stem_mesh.top_radius = 0.36
	stem_mesh.height = 12.0
	stem_mesh.radial_segments = 10
	stem_mesh.rings = 1
	n.add_child(Build.node(stem_mesh, stone_mid, Transform3D(Basis(), Vector3(0, 6.6, 0)), "Stem"))

	# Sharp sculpted stone thorns spiralling up the stem
	for ti in 8:
		var ta := float(ti) * 1.95
		var ty := 2.2 + float(ti) * 1.18
		var r_stem := lerpf(0.49, 0.37, (ty - 0.6) / 12.0)
		var th_holder := Node3D.new()
		th_holder.name = "Thorn%d" % ti
		th_holder.position = Vector3(cos(ta) * r_stem, ty, sin(ta) * r_stem)
		th_holder.basis = Basis.looking_at(Vector3(cos(ta), 0.0, sin(ta)), Vector3.UP)
		var thorn := Build.cone(0.20, 0.78, stone_thorn, Vector3(0, 0.16, -0.28), Vector3(-62.0, 0.0, 0.0), 6, "Spike")
		thorn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		th_holder.add_child(thorn)
		n.add_child(th_holder)

	# Sculpted dark-stone leaves along the stem (lean mesh, no shadow cast for high FPS)
	var leaf_mat := ToonMat.make(Color(0.29, 0.28, 0.32), 0.024)
	var leaf_mesh := SphereMesh.new()
	leaf_mesh.radius = 1.0
	leaf_mesh.height = 2.0
	leaf_mesh.radial_segments = 10
	leaf_mesh.rings = 5
	var leaf_specs := [
		[4.4, 0.35, 1.0],
		[5.2, 3.45, -1.0],
		[7.9, 1.85, 1.0],
		[8.7, 5.05, -1.0],
	]
	for li in leaf_specs.size():
		var ls: Array = leaf_specs[li]
		var ly: float = float(ls[0])
		var la: float = float(ls[1])
		var lh := Node3D.new()
		lh.name = "Leaf%d" % li
		lh.position = Vector3(cos(la) * 0.42, ly, sin(la) * 0.42)
		lh.basis = Basis.looking_at(Vector3(cos(la), 0.0, sin(la)), Vector3.UP)
		var stalk := Build.cyl(0.075, 0.72, stone_dark, Vector3(0, 0.18, -0.28), Vector3(-56.0, 0.0, 0.0), 6, "Stalk")
		stalk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lh.add_child(stalk)
		var blade := Build.node(leaf_mesh, leaf_mat, Transform3D(Basis.from_euler(Vector3(deg_to_rad(-28.0), 0.0, 0.0)).scaled(Vector3(0.52, 0.13, 1.18)), Vector3(0, 0.56, -1.18)), "Blade")
		blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lh.add_child(blade)
		n.add_child(lh)

	# Sculpted deep-crimson bloom centered at local (0, 12.2, 0) with per-rose materials
	# so each bloom visibly looms through swirling white sea-smoke and glows brighter as it opens.
	var bloom := Node3D.new()
	bloom.name = "Bloom"
	bloom.position = Vector3(0, 12.2, 0)
	n.add_child(bloom)

	# Dark-stone calyx / sepals cradling the base of the crimson bloom
	var calyx := Node3D.new()
	calyx.name = "Calyx"
	bloom.add_child(calyx)
	var cup := Build.node(leaf_mesh, stone_dark, Transform3D(Basis.from_scale(Vector3(1.08, 0.62, 1.08)), Vector3(0, -0.22, 0)), "Cup")
	cup.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	calyx.add_child(cup)
	for ci in 5:
		var ca := TAU * float(ci) / 5.0 + 0.3
		var ch := Node3D.new()
		ch.position = Vector3(cos(ca) * 0.72, -0.15, sin(ca) * 0.72)
		ch.basis = Basis.looking_at(Vector3(cos(ca), 0.0, sin(ca)), Vector3.UP)
		var sep := Build.cone(0.36, 1.65, stone_mid, Vector3(0, 0.25, -0.58), Vector3(-64.0, 0.0, 0.0), 6, "Sepal")
		sep.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ch.add_child(sep)
		calyx.add_child(ch)

	# Three per-rose crimson petal materials with subtle eerie crimson self-glow even when closed
	var petal_mats: Array[StandardMaterial3D] = []
	var mat_specs := [
		[Color(0.56, 0.04, 0.07), Color(0.62, 0.04, 0.06), 0.72, 0.032],
		[Color(0.76, 0.06, 0.10), Color(0.78, 0.05, 0.09), 0.92, 0.028],
		[Color(0.92, 0.11, 0.16), Color(0.92, 0.10, 0.14), 1.15, 0.022],
	]
	for ms in mat_specs:
		var pm := ToonMat.make(ms[0], float(ms[3]), 0.85, ms[1]).duplicate() as StandardMaterial3D
		pm.emission_energy_multiplier = float(ms[2])
		petal_mats.append(pm)
	bloom.set_meta("petal_mats", petal_mats)
	bloom.set_meta("base_y", 12.2)

	# Shared lean sculpted petal mesh (4x fewer triangles, crisp silhouette, high FPS)
	var petal_mesh := SphereMesh.new()
	petal_mesh.radius = 1.0
	petal_mesh.height = 2.0
	petal_mesh.radial_segments = 10
	petal_mesh.rings = 5

	# Radially-oriented overlapping crimson petals:
	# holder's -Z points radially outward, +Y points up, +X is tangential.
	# Rotating pivot by -tilt_deg around X folds +Y radially OUTWARD toward -Z!
	# Bowl angles (72..82 deg) form a lush ~0.55..0.70 m high rim so Naresh is clearly visible!
	var rings := [
		{"count": 10, "r0": 1.05, "r_bowl": 2.95, "y0": 0.00, "y_bowl": 0.08, "len": 3.85, "w": 1.85, "t0": 24.0, "t_open": 62.0, "t_bowl": 78.0, "mat": petal_mats[0], "phase": 0.0},
		{"count": 8,  "r0": 0.72, "r_bowl": 2.55, "y0": 0.42, "y_bowl": 0.10, "len": 3.30, "w": 1.62, "t0": 15.0, "t_open": 48.0, "t_bowl": 72.0, "mat": petal_mats[1], "phase": 0.35},
		{"count": 6,  "r0": 0.42, "r_bowl": 2.25, "y0": 0.80, "y_bowl": 0.04, "len": 2.55, "w": 1.42, "t0": 8.0,  "t_open": 32.0, "t_bowl": 82.0, "mat": petal_mats[2], "phase": 0.72},
	]
	for ring in rings:
		var cnt: int = int(ring["count"])
		var r0: float = float(ring["r0"])
		var y0: float = float(ring["y0"])
		var plen: float = float(ring["len"])
		var pw: float = float(ring["w"])
		var t0: float = float(ring["t0"])
		for pk in cnt:
			var a := TAU * float(pk) / float(cnt) + float(ring["phase"])
			var dir := Vector3(cos(a), 0.0, sin(a))
			var holder := Node3D.new()
			holder.name = "PetalHolder"
			holder.position = Vector3(dir.x * r0, y0, dir.z * r0)
			holder.basis = Basis.looking_at(dir, Vector3.UP)
			var pivot := Node3D.new()
			pivot.name = "Pivot"
			pivot.rotation_degrees = Vector3(-t0, 0.0, 0.0)
			var petal := Build.node(petal_mesh, ring["mat"], Transform3D(Basis.from_scale(Vector3(pw * 0.55, plen * 0.52, 0.28)), Vector3(0, plen * 0.48, 0)), "Petal")
			petal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pivot.add_child(petal)
			holder.add_child(pivot)
			holder.set_meta("dir", dir)
			holder.set_meta("r0", r0)
			holder.set_meta("r_bowl", float(ring["r_bowl"]))
			holder.set_meta("y0", y0)
			holder.set_meta("y_bowl", float(ring["y_bowl"]))
			holder.set_meta("t0", t0)
			holder.set_meta("t_open", float(ring["t_open"]))
			holder.set_meta("t_bowl", float(ring["t_bowl"]))
			bloom.add_child(holder)

	# Glowing inner crimson-gold heart bud (shrinks cleanly away when 5th rose lowers into the bowl)
	var core_mat := ToonMat.make(Color(0.95, 0.25, 0.20), 0.02, 0.55, Color(0.95, 0.22, 0.14)).duplicate() as StandardMaterial3D
	core_mat.emission_energy_multiplier = 1.4
	var core_mi := Build.node(petal_mesh, core_mat, Transform3D(Basis.from_scale(Vector3(0.95, 1.10, 0.95)), Vector3(0, 1.35, 0)), "Core")
	core_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bloom.add_child(core_mi)
	return n


func _info_board(road_name: String, i: int, offset: float, text: String) -> void:
	var road := network.road(road_name)
	var p := road.point(i)
	var r := road.right(i)
	var pos := p + r * offset
	pos.y = _h(pos.x, pos.z)
	var n := Node3D.new()
	n.name = "InfoBoard"
	n.position = pos
	n.basis = Basis.looking_at(r * signf(offset), Vector3.UP)   # faces the road
	n.add_child(Build.cyl(0.11, 2.4, ToonMat.make(C_WOOD), Vector3(-1.1, 1.2, 0), Vector3.ZERO, 8, "PostL"))
	n.add_child(Build.cyl(0.11, 2.4, ToonMat.make(C_WOOD), Vector3(1.1, 1.2, 0), Vector3.ZERO, 8, "PostR"))
	n.add_child(Build.box(Vector3(3.0, 1.9, 0.12), ToonMat.make(Color(0.90, 0.87, 0.78)), Vector3(0, 2.3, 0), Vector3(-14, 0, 0), "Board"))
	n.add_child(Build.label3d(text, Vector3(0, 2.36, 0.08), Vector3(-14, 0, 0), 0.16, Color(0.22, 0.26, 0.32)))
	# Reading a board sketches the surrounding area onto the shared paper map.
	var board_xz := Vector2(pos.x, pos.z)
	var area := Build.interact_area(Vector3(3.2, 2.4, 1.2), Vector3(0, 2.2, 0.3), "Read the board", func(p):
		var ms := p.get_tree().get_first_node_in_group("map_state") as MapState
		if ms != null:
			ms.reveal_around(board_xz, MapState.BOARD_REVEAL_M)
		var title := text.get_slice("\n", 0)
		var body := text.substr(title.length() + 1).replace("\n", " ")
		p.say(title + "\n" + body + "\n\n(The area around this board is now sketched on your map - M.)", 7.0), "ReadBoard")
	n.add_child(area)
	world.add_child(n)
	poi["info_" + road_name + str(i)] = pos


func _signage() -> void:
	var picks := [
		{"road": "home_lane", "i": 40, "text": "BESSI\n6 km", "side": 1.0},
		{"road": "home_lane", "i": 330, "text": "TOWN\nFUEL", "side": 1.0},
		{"road": "ghat_road", "i": 40, "text": "HAIRPIN\nBENDS", "side": 1.0},
		{"road": "beach_road", "i": 60, "text": "BESSI\nBEACH", "side": 1.0},
		{"road": "coast_road", "i": 300, "text": "FISHING\nVILLAGE", "side": -1.0},
		{"road": "coast_road", "i": 1500, "text": "TUNNEL\nLIGHTS ON", "side": 1.0},
		{"road": "west_road", "i": 60, "text": "HOMESTEAD\n3 km", "side": 1.0},
		{"road": "valley_road", "i": 60, "text": "MIRROR\nLAKE", "side": 1.0},
		{"road": "valley_road", "i": 330, "text": "SLOW\nCATTLE", "side": 1.0},
		{"road": "ridge_track", "i": 30, "text": "STEEP\nGRADE", "side": 1.0},
		{"road": "ridge_track", "i": 180, "text": "LOOKOUT", "side": -1.0},
		{"road": "pump_house_road", "i": 60, "text": "WATER\nWORKS", "side": 1.0},
		{"road": "bessi_loop", "i": 20, "text": "BEND\nAHEAD", "side": 1.0},
	]
	for s in picks:
		var road := network.road(s["road"])
		var i: int = mini(int(s["i"]), road.point_count() - 1)
		var p := road.point(i)
		var r := road.right(i)
		var side: float = s["side"]
		var pos := p + r * (6.4 * side)
		pos.y = _h(pos.x, pos.z)
		var n := Node3D.new()
		n.name = "Sign"
		n.position = pos
		n.basis = Basis.looking_at(road.forward(i), Vector3.UP)   # lettering (+Z) faces approaching drivers
		n.add_child(Build.cyl(0.08, 2.6, ToonMat.make(Color(0.60, 0.62, 0.64)), Vector3(0, 1.3, 0), Vector3.ZERO, 8, "Post"))
		n.add_child(Build.box(Vector3(1.7, 1.1, 0.1), ToonMat.make(Color(0.94, 0.92, 0.86)), Vector3(0, 2.5, 0), Vector3.ZERO, "Plate"))
		n.add_child(Build.label3d(str(s["text"]), Vector3(0, 2.5, 0.08), Vector3.ZERO, 0.30, Color(0.20, 0.24, 0.30)))
		world.add_child(n)
