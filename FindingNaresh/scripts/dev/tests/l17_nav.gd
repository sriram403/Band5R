extends RefCounted
## List 17: the nav screen hangs on an arm and swings; whoever it is not turned to cannot read it. Its map: traffic_yard.

var pt: PlayTest


## How squarely `p` looks at the screen's face: 1 straight on, 0 along its edge, below 0 its back.
func _faces(p: PlayerRig) -> float:
	var n: Node3D = pt.camper()._nav
	return n.global_basis.z.normalized().dot((p.cam.global_position - n.global_position).normalized())


func _look(tag: String) -> void:
	var at: Vector3 = pt.camper()._nav.global_position
	for p: PlayerRig in [pt.p1(), pt.p2()]:
		var d := p.seat.global_transform.affine_inverse() * at - VanMirrors.seat_view(p, 0.0, 0.0).origin
		p._seat_yaw = atan2(-d.x, -d.z) * 0.5 + VanMirrors.aside(p)
		p.pitch = atan2(d.y, Vector2(d.x, d.z).length()) * 0.6
	await pt.wait(0.3)
	await pt.shot("l17_nav_" + tag)


func run(t: PlayTest) -> void:
	pt = t
	var c := pt.camper()
	var b := pt.boot
	var p := pt.p1()
	var q := pt.p2()
	c.parking_brake = true
	b._set_layout(Boot.Layout.SIDE_BY_SIDE)
	await pt.seat_p1_driver()
	q.enter_seat(c, c.seat_nodes["passenger"], "passenger")
	await pt.wait(1.5)
	pt.check(not c.nav_aside, "it starts turned to the driver")
	pt.check(_faces(p) > 0.75, "the driver looks at its face (%.2f)" % _faces(p))
	pt.check(_faces(q) < 0.35, "the passenger sees little more than its edge (%.2f)" % _faces(q))
	await _look("driver")
	for to: bool in [true, false]:
		var was := c._nav.position
		var off := 0.0
		var step := 0.0
		pt.key(KEY_N, true)
		await pt.physics_frames(2)
		pt.key(KEY_N, false)
		var shown := false
		for i in 100:
			await pt.get_tree().physics_frame
			step = maxf(step, c._nav.position.distance_to(was))
			was = c._nav.position
			var joint: Vector3 = c._nav_arm.position + c._nav_arm.basis.z * Camper.NAV_ARM
			off = maxf(off, absf(c._nav.position.distance_to(joint) - 0.060))
			if c._nav_t > 0.4 and c._nav_t < 0.6 and not shown:
				shown = true
				await pt.shot("l17_nav_half_%s" % to)
		pt.check(c.nav_aside == to and absf(c._nav_t - (1.0 if to else 0.0)) < 0.001, "N swings it %s" % ("to the passenger" if to else "back"))
		pt.check(off < 0.002, "it stays on its arm all the way (%.4f m off)" % off)
		pt.check(step > 0.002 and step < 0.03, "it swings, no jump (at most %.3f m a tick)" % step)
		if to:
			pt.check(_faces(p) < -0.1, "the driver looks at its back (%.2f)" % _faces(p))
			pt.check(_faces(q) > 0.7, "the passenger at its face (%.2f)" % _faces(q))
			await _look("passenger")
	q.exit_vehicle()
