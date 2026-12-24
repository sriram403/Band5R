extends RefCounted
## The user, 2026-12-24: "the vehicle is only going backwards ... even on the auto gear. The brake works."
## Every state a new game's van can be in, W held, on the ground it starts on: it must never go backwards.


func run(pt: PlayTest) -> void:
	await pt.fresh_hands()
	pt.boot.builder.traffic.density = 0.0
	var c := pt.camper()
	var p := pt.p1()
	var home := c.global_transform
	var fuel0 := c.fuel
	pt.log_line("new game: %s" % _state(c))
	for how: String in ["auto", "auto_no_engine", "auto_no_fuel", "manual_then_auto", "manual_neutral", "reverse_then_auto"]:
		c.global_transform = home
		c.linear_velocity = Vector3.ZERO
		c.angular_velocity = Vector3.ZERO
		c.fuel = 0.0 if how == "auto_no_fuel" else maxf(fuel0, 5.0)
		c.engine_on = false
		c.set_parking_brake(true)
		c.gearbox.set_manual(how.begins_with("manual") or how.begins_with("reverse"), false)
		if p.seat == null:
			p.enter_seat(c, c.seat_nodes["driver"], "driver")
		await pt.wait(0.6)
		if how != "auto_no_engine":
			await pt.tap(KEY_X)
			await pt.wait(1.6)
		if how == "reverse_then_auto":
			await pt.tap(KEY_R)
			await pt.wait(0.5)
		if how.ends_with("then_auto"):
			c.gearbox.set_manual(false, false)
			await pt.wait(0.3)
		if c.parking_brake:
			await pt.tap(KEY_SPACE)
		var from := c.global_position
		var ahead := -c.global_basis.z
		pt.key(KEY_W, true)
		for i in 4:
			await pt.wait(1.0)
			pt.log_line("  %s %d s: %.2f m on, %s" % [how, i + 1, (c.global_position - from).dot(ahead), _state(c)])
		pt.key(KEY_W, false)
		pt.check((c.global_position - from).dot(ahead) > -0.3, "%s: W does not send it backwards (%.2f m)" % [how, (c.global_position - from).dot(ahead)])


func _state(c: Camper) -> String:
	return "engine %s, fuel %.2f, gear %d manual %s, handbrake %s, brake %.1f, force %.0f, forward %.2f m/s, soft %s, nose up %.1f deg" % [c.engine_on, c.fuel, c.gearbox.gear, c.gearbox.manual, c.parking_brake, c.brake, c.engine_force, -c.global_basis.z.dot(c.linear_velocity), c.grip.soft, rad_to_deg(asin(-c.global_basis.z.y))]
