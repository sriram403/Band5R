extends RefCounted
## The mountain: the lane up it is driveable, in legs one over the other, nothing of the ground lies over it, the lane past it
## lies where it lay, P2's house stands on top, and its porch sees the road.  M1=LOOK also takes pictures (t.py --draw).

func run(pt) -> void:
	var b = pt.boot.builder
	var lane: Route = b.network.road("home_lane")
	var s := "lane %d samples" % lane.point_count()
	var steep := 0.0
	var sharp := INF
	for i in range(Mountain.LEAVES, Mountain.JOINS + Mountain.SHIFT):
		var p := lane.point(i)
		var q := lane.point(i + 1)
		steep = maxf(steep, absf(q.y - p.y) / Vector2(q.x - p.x, q.z - p.z).length())
		var f := lane.forward(i - 4)
		var g := lane.forward(i + 4)
		var turn := Vector2(f.x, f.z).angle_to(Vector2(g.x, g.z))
		if absf(turn) > 0.01:
			sharp = minf(sharp, 16.0 / absf(turn))
		if (i - Mountain.LEAVES) % 30 == 0:
			s += "\n%d  %.0f %.0f  h %.1f" % [i, p.x, p.z, p.y]
	pt.log_line(s)
	pt.check(steep < 0.105, "steepest bit of the mountain road %.1f %%" % (steep * 100.0))
	pt.check(sharp > 17.0, "tightest bend: radius %.1f m" % sharp)
	var old := Route.new(PackedVector2Array(b.HOME_LANE), false, func(_x: float, _z: float) -> float: return 0.0, NAN, NAN, 0)
	var off := 0.0
	for i in b.HOME_KEPT + 1:
		if i <= Mountain.LEAVES or i >= Mountain.JOINS:
			var p := lane.point(i if i <= Mountain.LEAVES else i + Mountain.SHIFT)
			off = maxf(off, Vector2(p.x - old.point(i).x, p.z - old.point(i).z).length())
	pt.check(off < 0.3, "before and after the mountain the lane lies where it was (at most %.2f m off)" % off)
	# the ground over the road
	var over := 0.0
	var where := 0
	for i in range(Mountain.LEAVES, Mountain.JOINS + Mountain.SHIFT):
		for x: float in [-3.8, -2.0, 0.0, 2.0, 3.8]:
			var p := lane.point(i) + lane.right(i) * x
			var up := Landscape.ground(p.x, p.z) - p.y
			if up > over:
				over = up
				where = i
	pt.check(over < 0.05, "the ground lies at most %.2f m over the road (sample %d)" % [over, where])
	var home: Vector3 = b.poi["p2_home"]
	var gate: Vector3 = b.poi["p2_gate"]
	pt.check(home.y - gate.y > 18.0, "the house stands %.1f m over the road, %.1f m above the sea" % [home.y - gate.y, home.y])
	# what the porch sees of the road: a van's roof, 2 m up
	var house: Node3D = pt.boot.world.get_node("P2Home")
	var eye := Vector3(Mountain.LOOKOUT.x, Landscape.ground(Mountain.LOOKOUT.x, Mountain.LOOKOUT.y) + 1.65, Mountain.LOOKOUT.y)
	var high: Vector3 = b.poi["p2_window"] + Vector3.UP * 0.5
	for e: Array in [["brow of the yard", eye], ["upstairs window", high]]:
		var seen := 0
		var all := 0
		var bits := ""
		for i in range(Mountain.LEAVES, 1040, 6):
			all += 1
			var q := PhysicsRayQueryParameters3D.create(e[1], lane.point(i) + Vector3.UP * 2.0)
			var hit: Dictionary = pt.boot.world.get_world_3d().direct_space_state.intersect_ray(q)
			var free: bool = hit.is_empty() or (hit["position"] as Vector3).distance_to(lane.point(i) + Vector3.UP * 2.0) < 1.5
			seen += 1 if free else 0
			bits += "o" if free else "."
		pt.log_line("%s sees %d of %d: %s" % [e[0], seen, all, bits])
		pt.check(seen > (all / 4 if e[0] == "brow of the yard" else all / 8),      # firs hide the road from the house since 2027-01-01 (the user): the brow is the place to look
			 "the %s sees %d %% of the road up" % [e[0], 100 * seen / all])
	if DisplayServer.get_name() != "headless":
		await _look(pt, eye, lane)
	s = "ground, x -600 .. 60 step 30"
	for z in range(1330, 1880, 25):
		s += "\n%d:" % z
		for x in range(-600, 80, 30):
			s += " %3.0f" % Landscape.ground(x, z)
	pt.log_line(s)


func _look(pt, eye: Vector3, lane: Route) -> void:
	await pt.place_player(pt.p2(), eye - Vector3.UP * 1.6, 0.0)
	for k: Array in [["leg1", 680], ["leg2", 800], ["leg3", 950]]:
		await pt.van_to(lane.point(k[1]))
		await pt.place_player(pt.p1(), lane.point(k[1]) + lane.right(k[1]) * 5.0 + Vector3.UP * 0.3, 0.0)
		await pt.look_at_point(pt.p2(), lane.point(k[1]) + Vector3.UP)
		await pt.look_at_point(pt.p1(), eye)
		await pt.wait(1.5)
		await pt.shot("m1_" + String(k[0]))
