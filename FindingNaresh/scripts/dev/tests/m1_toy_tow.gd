extends RefCounted

func run(pt: PlayTest) -> void:
	var y = pt.boot.world.get_node("Tow")
	var p := pt.p1()
	var q := pt.p2()
	var c := pt.camper()
	pt.plain_e = true
	await pt.p2_pad()
	pt.boot._set_layout(Boot.Layout.SIDE_BY_SIDE)
	await pt.wait(0.6)
	await pt.look_at_point(p, y.eyes[0].global_position)
	await pt.look_at_point(q, y.eyes[1].global_position)
	await pt.shot("tow_hooks")
	pt.check(p.current_target == y.eyes[0] and q.current_target == y.eyes[1], "both ends reachable from spawn %s / %s" % [p.prompt_text, q.prompt_text])
	await pt.pad_tap(JOY_BUTTON_X)
	await pt.tap(KEY_E)
	pt.check(y.tied == [true, true], "pad first, keyboard second")
	if y.tied != [true, true]:
		return
	await pt.tap(KEY_E)
	pt.check(not y.tied[0], "can untie")
	await pt.tap(KEY_E)
	await pt.look_at_point(q, y.tub.global_position + Vector3.UP * 0.4)
	pt.log_line("mount: %s" % q.prompt_text)
	await pt.pad_tap(JOY_BUTTON_X)
	pt.check(q.bench == y.tub, "rider in")
	if q.bench == null:
		return
	await pt.pad_tap(JOY_BUTTON_LEFT_SHOULDER)
	pt.check(q.bench == null, "let go")
	await pt.look_at_point(q, y.tub.global_position + Vector3.UP * 0.4)
	await pt.pad_tap(JOY_BUTTON_X)
	pt.check(q.bench == y.tub, "back in")
	await pt.seat_p1_driver()
	await pt.engine_on()
	var start := c.global_position
	var gap := 0.0
	var peak := 0.0
	var high := 0.0
	var swing := 0.0
	var last: Vector3 = y.tub.global_position
	pt.key(KEY_W, true)
	for i in 840:
		await pt.physics_frames(1)
		var d := start.distance_to(c.global_position)
		gap = maxf(gap, y.eyes[0].global_position.distance_to(y.eyes[1].global_position))
		var now: float = last.distance_to(y.tub.global_position) * Engine.physics_ticks_per_second if last.is_finite() else 0.0
		if now > peak + 2:
			pt.log_line("faster at %d: %.1f, van %.1f, swing %.1f" % [i, now, c.linear_velocity.length(), c.to_local(y.tub.global_position).x])
		peak = maxf(peak, now)
		last = y.tub.global_position
		high = maxf(high, y.lift)
		swing = maxf(swing, absf(c.to_local(last).x))
		if i % 120 == 0:
			pt.log_line("tick %d d %.2f gap %.2f speed %.2f rider %s" % [i, d, gap, peak, c.to_local(last)])
		if i == 60 or i == 180:
			pt.pad_button(JOY_BUTTON_RIGHT_SHOULDER, true)
		if i == 66 or i == 186:
			pt.pad_button(JOY_BUTTON_RIGHT_SHOULDER, false)
		if d > 14 and y.hops == 0:
			pt.pad_button(JOY_BUTTON_A, true)
		elif y.hops == 1:
			pt.pad_button(JOY_BUTTON_A, false)
		if d > 38:
			pt.pad_axis(JOY_AXIS_LEFT_X, 1)
		if i == 168 or i == 288:
			await pt.shot("tow_drive%d" % i)
			last = Vector3.INF # frames went by during the picture
		if y.tub.spills > 0:
			break
		if i == 240 and d < 1:
			break
	pt.pad_axis(JOY_AXIS_LEFT_X, 0)
	pt.key(KEY_W, false)
	pt.key(KEY_S, true)
	pt.check(gap > 6.3 and gap < 6.85 and peak < 34, "taut, bounded %.2f m, %.2f m/s" % [gap, peak])
	pt.check(y.hits == 2 and y.coating > 6, "two windows hit, %d snow patches" % y.coating)
	pt.check(y.hops == 1 and high > 0.95, "hop %.2f" % high)
	pt.check(y.bursts > 0, "%d snowmen burst" % y.bursts)
	pt.check(swing > 4 and y.tub.spills == 1 and q.knocked_t > 1, "hard swing %.2f spilled rider" % swing)
	await pt.shot("tow_fall")
	await pt.wait(2.2)
	pt.check(q.knocked_t <= 0 and q.bench == null, "back up after 2 s")
	# The driver reverses at the empty tub: it is shoved along, never run through.
	var inside := 0
	last = y.tub.global_position
	peak = 0.0
	gap = 0.0
	for i in 240:
		await pt.physics_frames(1)
		var l := c.to_local(y.tub.global_position)
		if absf(l.x) < 1.9 and absf(l.z) < 4.0:
			inside += 1
		peak = maxf(peak, last.distance_to(y.tub.global_position) * Engine.physics_ticks_per_second)
		last = y.tub.global_position
		gap = maxf(gap, y.eyes[0].global_position.distance_to(y.eyes[1].global_position))
	pt.check(inside == 0 and peak < 20 and gap < 6.85, "reversing: inside %d, %.1f m/s, rope %.2f, van %.1f m/s" % [inside, peak, gap, c.linear_velocity.length()])
	await pt.shot("tow_reverse")
	pt.release_all()
