extends RefCounted
## The user, 2026-12-24: "I can't move the van at all". The van as a new game leaves it: sit down, start, W.
var pt: PlayTest


func run(t: PlayTest) -> void:
	pt = t
	await pt.fresh_hands()
	var c := pt.camper()
	var p := pt.p1()
	pt.log_line("as it stands: %s" % _state(c))
	for manual: bool in [false, true]:
		c.gearbox.set_manual(false, false)
		pt.boot.settings.manual_gears = manual
		c.gearbox._asked = false            # as when the game has just loaded
		if p.seat == null:
			p.enter_seat(c, c.seat_nodes["driver"], "driver")
		await pt.wait(1.0)
		if not c.engine_on:
			await pt.tap(KEY_X)
			await pt.wait(2.0)
		pt.log_line("%s, before W: %s" % ["manual" if manual else "automatic", _state(c)])
		var at := c.global_position
		pt.key(KEY_W, true)
		var seen := false
		for i in 3:
			await pt.wait(1.0)
			seen = seen or (p.thought_t > 0.0 and p.thought.contains("neutral"))
			if manual and i == 1:
				await pt.shot("l9_thought")
			pt.log_line("  W for %d s: %s" % [i + 1, _state(c)])
		pt.key(KEY_W, false)
		if manual:
			pt.check(c.gearbox.gear == Gearbox.N, "manual: nobody shifts for the driver")
			pt.check(seen, "manual: the driver thinks of neutral")
			await pt.tap(KEY_1)
			await pt.wait(0.4)
			pt.check(p.thought_t == 0.0, "in first: the thought is gone")
			pt.key(KEY_W, true)
			await pt.wait(3.0)
			pt.key(KEY_W, false)
		else:
			pt.check(not seen, "automatic: no such thought")
		pt.check(c.global_position.distance_to(at) > 4.0, "%s gears: it gets going (%.1f m)" % ["manual" if manual else "automatic", c.global_position.distance_to(at)])
		pt.key(KEY_S, true)
		await pt.wait(3.0)
		pt.key(KEY_S, false)
	pt.boot.settings.manual_gears = false
	c.gearbox.set_manual(false, false)


func _state(c: Camper) -> String:
	return "engine %s, fuel %.1f, gear %s manual %s, handbrake %s, brake %.1f, force %.0f, %.1f m/s, flat %s, frozen %s, asleep %s" % [c.engine_on, c.fuel, c.gearbox.gear, c.gearbox.manual, c.parking_brake, c.brake, c.engine_force, c.linear_velocity.length(), c.tyre_flat, c.freeze, c.sleeping]
