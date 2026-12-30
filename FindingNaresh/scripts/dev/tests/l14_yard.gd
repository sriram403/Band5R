extends RefCounted
## List 14, points 2 to 4, 13, 14 and 17 to 20: the tarp on its roller, wound with T from anywhere at the van, once per
## hold; nothing else on the van while it is on; and a free way out of P1's yard onto the lane.

var pt: PlayTest
var c: Camper
var p: PlayerRig


func _body(x: float, y: float, z: float) -> Vector3:
	return c._body_root.global_transform * Vector3(x, y, z)


## Standing at x, z of the van's own frame, looking at a point of it.
func _from(x: float, z: float, at: Vector3) -> String:
	var g := _body(x, 0, z)
	g.y = Landscape.ground(g.x, g.z) + 0.1
	await pt.place_player(p, g, 0.0)
	await pt.look_at_point(p, at)
	await pt.wait(0.25)
	await pt.look_at_point(p, at)
	await pt.wait(0.1)
	return p.prompt_text


func run(t: PlayTest) -> void:
	pt = t
	c = pt.camper()
	p = pt.p1()
	var a := c.attack
	await pt.wait(1.5)
	pt.check(a.tarped and a._tarp.visible and a.snow > 0.9, "the van starts under its cover, snow on it")
	for spot: Array in [["nose", 0.6, -5.4, Vector3(0.3, 1.3, -4.0)], ["door", 2.5, -1.8, Vector3(1.2, 1.7, -1.8)], ["filler", -2.4, 1.9, Vector3(-1.2, 1.4, 1.9)],
			["back", 0.3, 4.9, Vector3(0.2, 1.4, 3.4)], ["crank", 2.7, 2.9, VanTarp.CRANK]]:
		var says: String = await _from(spot[1], spot[2], _body(spot[3].x, spot[3].y, spot[3].z))
		pt.check(says.begins_with("[T]") and says.contains("wind the tarp off") and not says.contains("[E]"), "at the %s only the tarp: '%s'" % [spot[0], says])
	var view := Vector3(4.0, 0, -5.6)
	await _from(view.x, view.z, _body(0, 1.6, -0.6))
	await pt.shot("l14_tarp_100")
	await _from(2.7, 2.9, _body(1.3, 1.9, 2.6))
	await pt.shot("l14_tarp_crank")
	# E does nothing, T winds; half way up a look from the front
	await _from(2.7, 2.9, _body(VanTarp.CRANK.x, VanTarp.CRANK.y, VanTarp.CRANK.z))
	pt._e_is = KEY_E                 # really E, not the key the prompt names
	await pt.tap(KEY_E)
	await pt.wait(0.2)
	pt.check(a.tarped and a.tarp_work == 0.0 and p.seat == null, "E does nothing to it")
	pt.key(KEY_T, true)
	await pt.wait(1.0)
	pt.key(KEY_T, false)
	await pt.physics_frames(4)
	var part := a.tarp_work
	pt.check(part > 0.6 and a.tarped and a.snow == 0.0, "half wound: %.2f s, its snow is off" % part)
	await _from(view.x, view.z, _body(0, 1.6, -0.6))
	await pt.shot("l14_tarp_50")
	pt.check(absf(a.tarp_work - part) < 0.01, "let go it stays half way")
	await _from(2.7, 2.9, _body(VanTarp.CRANK.x, VanTarp.CRANK.y, VanTarp.CRANK.z))
	pt.key(KEY_T, true)
	await pt.wait(3.5)
	pt.check(not a.tarped and a.tarp_work == 0.0, "off, and still holding T nothing more happens (%.2f)" % a.tarp_work)
	pt.key(KEY_T, false)
	await _from(view.x, view.z, _body(0, 1.6, -0.6))
	await pt.shot("l14_tarp_0")
	var door := await _from(2.5, -1.8, _body(1.2, 1.7, -1.8))
	pt.check(not door.contains("tarp"), "with it off the door is a door: '%s'" % door)
	await _from(2.7, 2.9, _body(VanTarp.CRANK.x, VanTarp.CRANK.y, VanTarp.CRANK.z))
	pt.key(KEY_T, true)
	await pt.wait(6.5)
	pt.check(a.tarped and a.tarp_work == 0.0, "a new hold puts it on once, and it stays on")
	pt.key(KEY_T, false)
	a.set_tarp(false)
	# the way out
	var lane: Route = pt.boot.builder.network.road("home_lane")
	var home := (pt.boot.world.get_node("Homestead") as Node3D).global_transform
	var out := HomeYard.way_out(home, lane.point(LevelLandmarks_DRIVE_AT))
	var near := INF
	var what := ""
	for s in pt.boot.world.find_children("*", "CollisionShape3D", true, false):
		var path := String(s.get_path())
		if not (path.contains("KnotBarrier") or path.contains("Homestead") or path.contains("Fence")) or path.contains("Area") or not (s.get_parent() is StaticBody3D):
			continue
		var sp := (s as CollisionShape3D).global_position
		for q in out:
			var d := Vector2(sp.x - q.x, sp.z - q.z).length()
			if d < near:
				near = d
				what = path
	pt.check(near > 3.2, "nothing solid near the line it drives out on: %.1f m, %s" % [near, what])
	var gate := false
	for n in pt.boot.world.find_children("GatePost*", "", true, false):
		gate = gate or (n as Node3D).global_position.distance_to(out[-1]) < 40.0
	pt.check(not gate, "no gate at the end of the drive")
	var mid := out[out.size() / 2]
	await _look_out(home * Vector3(-12.0, 0, 22.5), out[-1], "l14_yard_way")
	await _look_out(out[-1], home * Vector3(-12, 1, 15), "l14_yard_mouth")
	await _look_out(home * Vector3(-9.6, 0, 19.0), home * Vector3(-15.0, 1.0, 13.0), "l14_yard_garage")
	pt.log_line("drive %d points, middle %s" % [out.size(), mid])
	# and it drives it
	pt.get_tree().call_group("home_start", "make_ready")
	await pt.enter_door(p, "driver")
	await pt.wait(0.8)
	if not c.engine_on:
		await pt.tap(KEY_Q)
		await pt.wait(1.0)
	c.contact_monitor = true
	c.max_contacts_reported = 12
	var hits := {}
	var watch := func() -> bool:
		for b in c.get_colliding_bodies():
			var n := String(b.get_path())
			if n.contains("Knot") or n.contains("Fence") or n.contains("Tent"):
				hits[n] = true
		return float(lane.nearest(c.global_position.x, c.global_position.z)["dist"]) < 5.0
	# down the drive itself, 2 m from point to point as a road has them
	var pts := PackedVector3Array()
	for k in 7:
		var q := home * Vector3(-12.0, 0, 9.5 + k * 2.0)
		pts.append(Vector3(q.x, Landscape.ground(q.x, q.z), q.z))
	for q in out:
		while pts[-1].distance_to(Vector3(q.x, pts[-1].y, q.z)) >= Route.SAMPLE_SPACING:
			var step := pts[-1].move_toward(Vector3(q.x, pts[-1].y, q.z), Route.SAMPLE_SPACING)
			step.y = Landscape.ground(step.x, step.z)
			pts.append(step)
	await pt.drive_until(Route.from_points(pts, false), pts.size() - 2, watch, 30.0, 12.0, 0.0)
	pt.check(float(lane.nearest(c.global_position.x, c.global_position.z)["dist"]) < 6.0, "the van is out on the lane")
	pt.check(hits.is_empty(), "it touched nothing on the way: %s" % [hits.keys()])
	await pt.shot("l14_yard_out")


const LevelLandmarks_DRIVE_AT := 17


func _look_out(from: Vector3, to: Vector3, nm: String) -> void:
	from.y = Landscape.ground(from.x, from.z) + 0.1
	await pt.place_player(p, from, 0.0)
	to.y = Landscape.ground(to.x, to.z) + 0.8
	await pt.look_at_point(p, to)
	await pt.wait(0.4)
	await pt.shot(nm)
