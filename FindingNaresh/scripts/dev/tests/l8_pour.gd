extends RefCounted

## The fuel can at the van's filler from every side (List 8): lip at the neck, can out of the van, petrol going in.

const BODY := AABB(Vector3(-0.18, 0.0, -0.094), Vector3(0.36, 0.465, 0.188))   ## the can's own box, X ribs included
const FLANK := -1.195

var pt: PlayTest


func run(t: PlayTest) -> void:
	pt = t
	await pt.fresh_hands()
	pt.boot._on_joy_changed(0, true)      # split screen, Player 2 on the pad
	await pt.reset_camper(60)
	var c := pt.camper()
	c.set_parking_brake(true)
	var p := pt.p1()
	var can := FuelCan.create(20.0)
	pt.boot.world.add_child(can)
	can.global_position = p.global_position + Vector3.UP
	p.pick_up(can)
	# name, metres out of the flank, metres towards the rear, crouched, litres in the can, look at
	var rows := [
		["behind", 0.75, 1.3, false, 20.0, Vector3(-1.3, 1.3, 1.9)],
		["square", 1.0, 0.0, false, 14.0, Vector3(-1.22, 1.4, 1.9)],
		["tyre", 0.8, -0.9, false, 8.0, Vector3(-1.25, 1.08, 2.15)],
		["low", 0.9, 0.7, true, 8.0, Vector3(-1.3, 1.4, 1.9)],
		["far", 1.6, 0.35, false, 20.0, Vector3(-1.22, 1.4, 1.9)],
	]
	for r in rows:
		await _one(p, can, r)
	# beyond the arms, and round the other side with the key still down: nothing pours, the can stays in the hands
	c.fuel = 8.0
	can.litres = 12.0
	can._update_mass()
	await _stand(p, 2.3, 0.0, Vector3(-1.22, 1.4, 1.9))
	pt.key(KEY_E, true)
	await pt.wait(1.2)
	pt.log_line("too far: '%s', %.2f m from the eyes" % [p.prompt_text, can.global_position.distance_to(p.head.global_position)])
	pt.check(p.held == can and c.fuel < 8.01 and can.global_position.distance_to(p.head.global_position) < 1.7, "2.3 m off: no petrol, the can stays in the hands")
	await _stand(p, 1.0, 0.3, Vector3(-1.22, 1.4, 1.9))
	await pt.wait(1.0)
	pt.check(c.fuel > 8.5, "a step closer with the key still down: it pours")
	var had := c.fuel
	await _stand(p, -3.0, 0.0, Vector3(-1.22, 1.4, 1.9))
	await pt.wait(0.8)
	pt.check(c.fuel < had + 0.35, "other side of the van: no petrol (%.2f L more)" % (c.fuel - had))
	pt.key(KEY_E, false)
	await pt.wait(0.3)
	p.drop_held()
	await pt.physics_frames(2)
	pt.check(can.collision_layer == Carryable.LAYER and can.collision_mask != 0, "put down it is solid again")
	can.queue_free()


func _stand(p: PlayerRig, out: float, back: float, look: Vector3) -> void:
	var b: Transform3D = pt.camper()._body_root.global_transform
	var at := b * Vector3(FLANK - out, 0.0, 1.9 + back)
	at.y = Landscape.ground(at.x, at.z) + 0.1
	await pt.place_player(p, at, 0.0)
	await pt.look_at_point(p, b * look)


func _one(p: PlayerRig, can: FuelCan, r: Array) -> void:
	var c := pt.camper()
	var tag := String(r[0])
	if p.held != can:                    # each place on its own: one that failed must not spoil the next
		p.pick_up(can)
	can.litres = r[4]
	can._update_mass()
	c.fuel = 8.0
	if r[3]:
		pt.key(KEY_CTRL, true)
	await _stand(p, r[1], r[2], r[5])
	await pt.wait(0.5)
	await pt.look_at_point(p, c._body_root.global_transform * (r[5] as Vector3))
	# the partner, off to the other side, looking on
	var q := pt.p2()
	await _stand(q, 2.4, 1.4 if float(r[2]) <= 0.0 else -1.2, Vector3(-1.5, 1.3, 1.9))
	pt.key(KEY_E, true)
	var inside := INF
	var at_k := 0
	for k in 72:
		await pt.physics_frames(1)
		var d := _clear(can)
		if d < inside:
			inside = d
			at_k = k
	var gap := can._lip().distance_to(c.filler_point())
	pt.log_line("%s: nearest to the flank %.2f s after the key" % [tag, at_k / 60.0])
	pt.log_line("%s: '%s' lip %.3f m, nearest corner %.3f m off the flank, tank %.1f L, can %.1f L" % [tag, p.prompt_text, gap, inside, c.fuel, can.litres])
	pt.check(gap < 0.04, "%s: the lip is at the neck (%.1f cm)" % [tag, gap * 100.0])
	pt.check(inside > 0.0, "%s: no corner in the van, on the way or there (%.1f cm clear)" % [tag, inside * 100.0])
	pt.check(c.fuel > 9.0 and can._stream[0].visible, "%s: the petrol runs in (%.1f L)" % [tag, c.fuel - 8.0])
	await pt.shot("l8_pour_" + tag)
	pt.key(KEY_E, false)
	if r[3]:
		pt.key(KEY_CTRL, false)
	await pt.wait(0.6)
	pt.check(p.held == can and can._cap_k == 0.0 and can.global_basis.y.y > 0.9, "%s: let go, upright in the hand and shut" % tag)


func _clear(can: FuelCan) -> float:
	var inv: Transform3D = pt.camper()._body_root.global_transform.affine_inverse()
	var d := INF
	for i in 8:
		d = minf(d, FLANK - (inv * (can.global_transform * BODY.get_endpoint(i))).x)
	return d
