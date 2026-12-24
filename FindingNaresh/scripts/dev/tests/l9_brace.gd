extends RefCounted
## The user, 2026-12-24: the wheel brace dropped at the jack got stuck in it; only "Take the jack" was offered.


func run(pt: PlayTest) -> void:
	await pt.fresh_hands()
	var c := pt.camper()
	var t: Variant = c.tyre
	var p := pt.p1()
	var tr: Traffic = pt.boot.builder.traffic
	var was := tr.density
	tr.density = 0.0           # they stand in the road: a passing car threw them (2026-12-24)
	c.tyre_flat = false
	c.spare_available = true
	t.tools_home()
	c.refresh_tyre_visuals()
	await pt.van_to(pt.boot.builder.poi["town_fuel"])
	c.set_parking_brake(true)
	await pt.wait(1.5)
	c.puncture(true, c.to_global(Vector3(2.0, 0, -3.0)))
	t.place_jack()
	t.hub = "wheel"          # the spare is on, let down, its nuts still in the hand
	for k in t.nuts.size():
		t.nuts[k] = 1.0
	t._changed()
	await pt.wait(0.3)
	t.brace.unstow()
	t.brace.global_position = t._spot_at + Vector3.UP * 0.1
	t.brace.linear_velocity = Vector3.ZERO
	await pt.wait(1.0)
	await pt.face_point(p, t._spot_at + Vector3.UP * 0.15, 1.5, c.global_basis.x * t.jack_side)
	await pt.wait(0.4)
	await pt.shot("l9_brace_stuck")
	pt.log_line("prompt '%s', brace %.2f m from the jack" % [p.prompt_text, t.brace.global_position.distance_to(t._spot_at)])
	pt.check(p.prompt_text.contains("wheel brace"), "the brace in the jack is offered first: '%s'" % p.prompt_text)
	await pt.tap(KEY_E)
	await pt.wait(0.5)
	pt.check(p.held == t.brace, "E takes it into the hand")
	pt.check(t.jack_placed(), "the jack stays where it is")
	p.drop_held()
	t.brace.stow(t._brace_clamp)
	await pt.wait(0.4)
	pt.check(p.prompt_text.contains("jack"), "the brace away: the jack is offered again: '%s'" % p.prompt_text)
	t.nuts.fill(0.0)
	t._changed()
	t.tools_home()
	tr.density = was
