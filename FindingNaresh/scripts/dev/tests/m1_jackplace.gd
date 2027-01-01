extends RefCounted

func run(pt: PlayTest) -> void:
	var c := pt.camper()
	var t: Variant = c.tyre
	var p := pt.p1()
	c.set_parking_brake(true)
	c.back_doors.set_open(true, true)
	await pt.wait(1.0)
	for s: float in [1.0, -1.0]:
		await pt.place_player(p, c.to_global(Vector3(-s * 0.22, 0, 3.85)), 0)
		await pt.look_at_point(p, c._body_root.to_global(Vector3(s * 1.2, 1.6, 3.45)))
		await pt.shot("van_door_%d" % s)
	var slot: Node3D = t._jack_clamp
	var zone: Area3D = c._body_root.get_node("StoreArea_jack")
	var centre := slot.to_local(zone.global_position)
	pt.check(centre.distance_to(Vector3(0.14, 0.065, 0)) < 0.02, "zone centred on folded jack including handle %s" % centre)
	for s: float in [-1.0, 1.0]:
		c.tyre_flat = false
		t.tools_home()
		c.refresh_tyre_visuals()
		await pt.wait(0.4)
		await pt.place_player(p, c.to_global(Vector3(0.1, 0, 3.85)), 0)
		await pt.look_at_point(p, slot.to_global(Vector3(0, 0.065, 0)))
		await pt.tap(KEY_E)
		await pt.wait(0.3)
		pt.check(p.held == t.jack, "take jack from hooks %s" % p.prompt_text)
		if p.held != t.jack:
			return
		if s < 0:
			await pt.shot("van_outline")
		c.puncture(true, c.to_global(Vector3(s * 2, 0, -3)))
		await pt.place_player(p, c.to_global(Vector3(s * 2.75, 0, -1.33)), 0)
		await pt.look_at_point(p, c._body_root.to_global(Vector3(1.20 * s, 1.12, -1.33)))
		pt.check(p.prompt_text.contains("red mark"), "arrow offers placement %s" % p.prompt_text)
		await pt.look_at_point(p, c._body_root.to_global(Vector3(s * 1.2, 0.7, -1.33)))
		await pt.tap(KEY_E)
		await pt.wait(0.4)
		pt.check(t.jack_placed(), "placed on side %d" % s)
		if not t.jack_placed():
			return
		await pt.look_at_point(p, t.jack.get_node("Saddle").global_position)
		await pt.shot("van_under_%d" % s)
		await pt.hold_physics(KEY_E, 3.8)
		await pt.wait(0.2)
		var saddle: Node3D = t.jack.get_node("Saddle")
		var miss := saddle.to_local(c._body_root.to_global(Vector3(s * 0.98, 0.40, -1.33))) - Vector3.UP * 0.0125
		pt.check(t.raised > 0 and miss.length() < 0.012, "loaded saddle side %d error %s lift %.2f" % [s, miss, t.raised])
		await pt.shot("van_up_%d" % s)
