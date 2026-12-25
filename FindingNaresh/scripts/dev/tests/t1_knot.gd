extends RefCounted
## The small knot (the user, 2026-12-25): each driver from a player's eyes, then solved the way one player would.


func _to(pt: PlayTest, p: PlayerRig, c: JunctionJam.Car, side: float, on: float) -> void:
	var r := Vector3(-c._heading.z, 0, c._heading.x)
	await pt.place_player(p, c._pos + c._heading * on + r * side + Vector3.UP * 0.2, 0.0)
	await pt.look_at_point(p, c._pos + Vector3.UP * 1.2 + (r * c.half_width if side != 0.0 else Vector3.ZERO))
	await pt.wait(0.4)


func _sign(pt: PlayTest, dy: float) -> void:
	pt.key(KEY_E, true)
	await pt.wait(0.4)
	pt.mouse(Vector2(0, dy))
	await pt.wait(0.3)
	pt.key(KEY_E, false)
	await pt.wait(0.3)


func run(pt: PlayTest) -> void:
	var y := pt.boot.world.get_node("TrafficYard") as TrafficYard
	pt._ts_set(1.0)
	var j := y.traffic.jam
	var p := pt.p1()
	j.start_now()
	await pt.place_player(p, j.spot(9.0, 8.0) + Vector3.UP * 0.3, 0.0)
	await pt.look_at_point(p, j.spot(0.0, -2.0) + Vector3.UP)
	await pt.wait(1.5)
	await pt.shot("t1_knot_all")
	for who: String in ["lorry", "hatch", "estate"]:
		var c := j.car(who)
		await _to(pt, p, c, c.half_width + 1.6, c.body_half + 0.9)
		await pt.shot("t1_knot_" + who)
		pt.log_line("%s: clear %s, free ahead %.1f, back %.1f" % [who, j._clear(c), j._free(c, 1, 9.0, true), j._free(c, -1, 9.0, true)])
		if who == "estate":
			await pt.look_at_point(p, c.man.global_position)
			await pt.wait(0.2)
			await pt.shot("t1_knot_pushy")
	await pt.wait(8.0)
	pt.check(j.knotted() == 3, "nobody leaves by himself")
	var phone := j.car("hatch")
	var pushy := j.car("estate")
	await _to(pt, p, phone, 0.0, phone.body_half + 2.0)
	await _sign(pt, 90)
	pt.check(phone.order == JunctionJam.NONE, "on his phone: he sees no sign")
	await _to(pt, p, phone, phone.half_width + 0.9, 0.3)
	pt.log_line("at the window: '%s'" % p.prompt_text)
	await pt.tap(KEY_E)
	await pt.wait(0.5)
	pt.check(phone.awake, "a knock on the window wakes him")
	await pt.shot("t1_knot_awake")
	await _to(pt, p, pushy, 0.0, pushy.body_half + 0.65)
	pt.log_line("before the pushy one: '%s'" % p.prompt_text)
	await pt.tap(KEY_E)
	await pt.wait(0.4)
	pt.check(pushy.order == JunctionJam.NONE, "a tap is no sign")
	var was := pushy._line_s
	pt.check(pushy.global_basis.y.y > 0.98, "the pushy one rocks but stays on his wheels")
	await _sign(pt, -90)
	await pt.wait(3.0)
	pt.check(pushy._line_s < was - 2.0, "the pushy one backs off (%.1f m)" % (was - pushy._line_s))
	await pt.shot("t1_knot_backs")
	await pt.place_player(p, j.spot(9.0, 8.0) + Vector3.UP * 0.3, 0.0)
	for k in 45:
		await pt.wait(1.0)
		if j.knotted() == 0:
			break
	for c in j.cars:
		pt.log_line("%s: knot %s at %.1f of %.1f order %d" % [c.who, c.knot, c._line_s, c.out_at, c.order])
	pt.check(j.knotted() == 0, "all three are away")
