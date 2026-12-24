extends RefCounted

## The players' own figures (List 7): each looks at the other standing, walking, crouching, holding, seated.

var pt: PlayTest


func run(t: PlayTest) -> void:
	pt = t
	await pt.fresh_hands()
	pt.boot._on_joy_changed(0, true)      # split screen, Player 2 on the pad
	await pt.wait(0.3)
	await pt.reset_camper(60)
	var r: Route = pt.boot.builder.route
	var at := r.point(40)
	var f := r.forward(40)
	f.y = 0.0
	f = f.normalized()
	for i in 2:
		await _pair(i, at, f)
	await _seated()


func _pair(i: int, at: Vector3, f: Vector3) -> void:
	var who: PlayerRig = pt.boot.players[i]
	var eye: PlayerRig = pt.boot.players[1 - i]
	var tag := "l7_body_p%d_" % (i + 1)
	var yaw := atan2(-f.x, -f.z)
	await pt.place_player(who, at + Vector3.UP * 0.1, yaw)
	await pt.place_player(eye, at + f * 2.6 + Vector3.UP * 0.1, yaw + PI)
	eye.pitch = -0.22
	await pt.wait(0.6)
	var own := 0
	for m in who.body.meshes():
		if m.layers & PlayerRig.cull_mask_for(i) != 0 or m.layers & PlayerRig.cull_mask_for(1 - i) == 0:
			own += 1
	pt.check(own == 0 and who.cam.cull_mask & (1 << (1 + i)) == 0, "P%d: own body hidden in own view, seen by the partner (%d wrong)" % [i + 1, own])
	pt.check(absf(_low(who)) < 0.06, "P%d standing: soles %.3f m from the ground" % [i + 1, _low(who)])
	pt.check(await _legs(who, 0.5) < 0.01, "P%d standing: the legs are still" % (i + 1))
	await _see(1 - i, tag + "stand")
	who.pitch = 0.5
	await pt.wait(0.3)
	pt.check((who._mesh_root.get_node("Head") as Node3D).rotation.x > 0.25, "P%d: the head follows the look up" % (i + 1))
	who.pitch = 0.0
	# from the side and back, 30 m off
	await pt.place_player(who, at + Vector3.UP * 0.1, yaw + 2.4)
	await _see(1 - i, tag + "back")
	await pt.place_player(who, at + Vector3.UP * 0.1, yaw)
	# walking, by the real walk code: sideways past the partner
	var side := f.cross(Vector3.UP)
	await pt.place_player(who, at - side * 1.5 + Vector3.UP * 0.1, atan2(-side.x, -side.z))
	var moved := await _step_on(who, tag, 1 - i)
	pt.check(moved > 0.3, "P%d walking: the legs swing %.2f rad" % [i + 1, moved])
	await pt.wait(0.8)
	pt.check(await _legs(who, 0.4) < 0.01, "P%d stopped: the legs are still again" % (i + 1))
	# crouching (the pose itself; the key belongs to P1 or the pad)
	await pt.place_player(who, at + Vector3.UP * 0.1, yaw + 0.5)
	who.set_physics_process(false)
	who.crouching = true
	for k in 20:
		who._pose_avatar(0.02)
	await pt.wait(0.1)
	pt.check(absf(_low(who)) < 0.08, "P%d crouched: soles %.3f m from the ground" % [i + 1, _low(who)])
	pt.check(_top(who) < 1.10, "P%d crouched: top %.2f m, under the box's 1.12" % [i + 1, _top(who)])
	await _see(1 - i, tag + "crouch")
	who.crouching = false
	who.set_physics_process(true)
	# a can in the hand
	var can: FuelCan = pt.boot.world.find_children("FuelCan_*", "", true, false)[0]
	can.global_position = who.global_position + Vector3.UP
	who.pick_up(can)
	await pt.wait(0.8)
	var arm := who._mesh_root.get_node("ArmR") as Node3D
	pt.check(arm.rotation.x > 0.8, "P%d holding: the right arm is forward (%.2f rad)" % [i + 1, arm.rotation.x])
	await _see(1 - i, tag + "hold")
	who.drop_held()
	await pt.wait(0.3)


func _step_on(who: PlayerRig, tag: String, viewer: int) -> float:
	if who.index == 0:
		pt.key(KEY_W, true)
	else:
		pt.pad_axis(JOY_AXIS_LEFT_Y, -1.0)
	await pt.wait(0.5)
	var m := await _legs(who, 0.25)
	pt.log_line("%s speed %.2f m/s" % [tag, Vector2(who.velocity.x, who.velocity.z).length()])
	await _see(viewer, tag + "walk")
	if who.index == 0:
		pt.key(KEY_W, false)
	else:
		pt.pad_axis(JOY_AXIS_LEFT_Y, 0.0)
	return m


func _seated() -> void:
	var c := pt.camper()
	pt.p1().enter_seat(c, c.seat_nodes["driver"], "driver")
	pt.p2().enter_seat(c, c.seat_nodes["passenger"], "passenger")
	await pt.wait(0.4)
	var roof := (c.global_transform * Vector3(0, Camper.BODY_Y + 2.56, 0)).y
	for p: PlayerRig in pt.boot.players:
		p.pitch = -0.1
		p._seat_yaw = 1.15 if p.index == 1 else -1.15
	await pt.wait(0.4)
	for p: PlayerRig in pt.boot.players:
		var top := _top(p) + p.global_position.y
		pt.check(top < roof - 0.03, "P%d seated: top %.2f m, roof %.2f m" % [p.index + 1, top, roof])
	await _see(1, "l7_body_p1_seated")
	await _see(0, "l7_body_p2_seated")
	pt.p1().exit_vehicle()
	pt.p2().exit_vehicle()


## The picture is of the whole window: both views side by side.
func _see(_viewer: int, tag: String) -> void:
	await pt.shot(tag)


func _legs(who: PlayerRig, s: float) -> float:
	var l := who._mesh_root.get_node("LegL") as Node3D
	var lo := INF
	var hi := -INF
	for k in int(s * 60.0):
		await pt.physics_frames(1)
		lo = minf(lo, l.rotation.x)
		hi = maxf(hi, l.rotation.x)
	return hi - lo


func _low(who: PlayerRig) -> float:
	var y := INF
	for m in who.body.meshes():
		y = minf(y, (m.global_transform * m.get_aabb()).position.y)
	return y - who.global_position.y


func _top(who: PlayerRig) -> float:
	var y := -INF
	for m in who.body.meshes():
		if m.is_visible_in_tree():
			y = maxf(y, (m.global_transform * m.get_aabb()).end.y)
	return y - who.global_position.y
