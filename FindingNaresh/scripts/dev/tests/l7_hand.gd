extends RefCounted
## The hand with the wheel nuts is plainly a LEFT hand on the left side (the user, List 7).


func run(pt: PlayTest) -> void:
	var c := pt.camper()
	var t: Variant = c.tyre
	var p := pt.p1()
	var q := pt.p2()
	for who in [p, q]:
		if who.seat != null:
			who.force_exit = true
			await pt.physics_frames(3)
		who.drop_held()
	c.tyre_flat = false
	c.spare_available = true
	t.tools_home()
	c.refresh_tyre_visuals()
	pt.boot.dev_menu.van_to(c.global_position, 0.0)
	c.set_parking_brake(true)
	await pt.wait(1.5)
	c.puncture(true, c.to_global(Vector3(2.0, 0, -3.0)))
	t.place_jack()
	t.raised = 1.0
	await pt.wait(0.4)
	p.pick_up(t.brace)
	for k in 3:
		await pt._at_tyre(p, "nut%d" % k)
		await pt.hold_physics(KEY_E, 1.3)
		await pt.wait(0.5)
	# the partner stands in front, looking at P1's hands
	var eye: Vector3 = p.head.global_position
	var at: Vector3 = eye - p.head.global_basis.x * 1.1 - p.head.global_basis.z * 0.5
	var to: Vector3 = eye - at
	await pt.place_player(q, Vector3(at.x, Landscape.ground(at.x, at.z) + 0.1, at.z), atan2(-to.x, -to.z))
	q.pitch = -0.35
	await pt.wait(0.6)
	pt.check(p.held == t.brace and pt._l6_in_hand(p) == 3, "P1 holds the brace and three nuts")
	var hand: Node3D = p.head.get_node("NutHand")
	var see := func(part: String) -> Vector3:       # where it is as the eyes see it: x right, y up, -z ahead
		return p.head.global_transform.affine_inverse() * (hand.get_node(part) as Node3D).global_position
	var palm: Vector3 = see.call("Palm")
	var thumb: Vector3 = see.call("Thumb")
	var little: Vector3 = see.call("Finger3")
	var index: Vector3 = see.call("Finger0")
	var arm: Vector3 = see.call("Forearm")
	pt.check(palm.x < -0.1, "the hand is on the left of the view (%.2f)" % palm.x)
	pt.check(hand.global_basis.y.dot(p.head.global_basis.y) > 0.5 and index.z < palm.z, "palm up, fingers away from the eyes")
	pt.check(thumb.x < palm.x - 0.03 and thumb.x < index.x and index.x < little.x, "a left hand: thumb on the outer side, then index .. little finger (%.3f, %.3f, %.3f)" % [thumb.x, index.x, little.x])
	pt.check(arm.z > palm.z and arm.y < palm.y and arm.x < palm.x, "the forearm comes from the lower left")
	await pt.shot("l7_hand_eyes")
	var b: Transform3D = c._body_root.global_transform.affine_inverse()      # _van_pic counts from the van
	var from: Vector3 = p.head.global_position - p.head.global_basis.x * 0.75 - p.head.global_basis.z * 0.7 + Vector3.UP * 0.25
	await pt._van_pic("l7_hand_side", b * from, b * hand.global_position)
