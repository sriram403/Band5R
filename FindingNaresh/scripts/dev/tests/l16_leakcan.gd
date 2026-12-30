extends RefCounted

## List 16: a full can at the filler while the pipe beside it leaks. In one whole drive the can was gone from P1's hand:
## the van was shoved, he aimed beside the cap, and the test's E pressed the X the prompt named. E itself must do nothing there.

func run(pt: PlayTest) -> void:
	var p := pt.p1()
	var c := pt.camper()
	await pt.fresh_hands()
	pt.plain_e = true
	for shove: float in [0.0, 0.6, 1.5]:
		await pt.reset_camper(6)
		c.fuel = 20.0
		var d := c.get_node("VanDamage")
		d._set_hole(1, d.Leak.OPEN)
		var can := await pt.reset_can("station_can_a", FuelCan.CAPACITY)
		can.global_position = c.global_transform * Vector3(-2.4, 0.2, 1.0)
		can.reset_physics_interpolation()
		await pt.wait(1.2)
		await pt.face_point(p, can.global_position + Vector3.UP * 0.25, 1.8, -c.global_basis.x)
		await pt.tap(KEY_E)
		await pt.physics_frames(10)
		pt.check(p.held == can, "shoved %.1f m: the can is in hand" % shove)
		var inlet := c.global_transform * (Vector3(-1.2, 1.40, 1.9) + Vector3(0, Camper.BODY_Y, 0))
		await pt.go_to(p, inlet, 1.5, -c.global_basis.x)
		c.global_position += c.global_basis.z * shove
		await pt.wait(0.3)
		var f0 := c.fuel
		var said := p.prompt_text
		await pt.hold_physics(KEY_E, 4.0)
		pt.log_line("shoved %.1f m: '%s', poured %.1f L, holding %s, can %.1f m from him" % [shove, said, c.fuel - f0, p.held, can.global_position.distance_to(p.global_position)])
		pt.check(p.held == can, "shoved %.1f m: E at the van leaves the can in his hands" % shove)
		if shove == 0.0:
			pt.check(c.fuel - f0 > 5.0, "a leaking van still takes fuel")
		p.drop_held()
		d._set_hole(1, d.Leak.NONE)
