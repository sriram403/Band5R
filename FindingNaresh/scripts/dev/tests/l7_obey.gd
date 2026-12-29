extends RefCounted
## Every car on the road does what a player's hand says, at the first wave: on, back, left and right (the user, List 7).


func run(pt: PlayTest) -> void:
	var cars: Array = await pt._l6_only(["SlowCar1", "TownCar1"])
	var tr: Traffic = pt.boot.builder.traffic
	pt._ts_set(1.0)
	var lane: Route = pt.boot.builder.network.road("home_lane")
	var verge := lane.point(405) - lane.right(405) * 9.0 + Vector3.UP * 0.4
	await pt.place_player(pt.p2(), verge, 0.0)
	var p := pt.p1()
	for c: TrafficCar in cars:
		c.mind = TrafficCar.Mind.AGGRESSIVE
		for o: TrafficCar in cars:
			o.set_active(o == c)
		for k: Key in [KEY_D, KEY_A]:
			await _stand(pt, c, tr)
			pt.check(p.prompt_text.contains("signal"), "%s can be waved: '%s'" % [c.name, p.prompt_text])
			var right := p.head.global_basis.x * (1.0 if k == KEY_D else -1.0)
			var from := c._pos
			await pt.shot("l7_obey_%s_before" % c.name)
			pt.key(KEY_E, true)
			await pt.wait(0.1)
			pt.mouse(Vector2(90.0 if k == KEY_D else -90.0, 0.0) / p.dev.look_sensitivity)
			await pt.wait(0.3)
			pt.key(KEY_E, false)
			await pt.wait(9.0)
			var side := (c._pos - from).dot(right)
			await pt.shot("l7_obey_%s_%s" % [c.name, "right" if k == KEY_D else "left"])
			pt.check(side > 1.4 and side < 2.8, "%s, sign %s: goes that way as the player sees it (%.2f m), speed %.2f" % [c.name, "right" if k == KEY_D else "left", side, c.speed])
			pt.check(p.knocked_t <= 0.0, "nobody knocked over")
		await _stand(pt, c, tr)
		var at := c.progress
		pt.key(KEY_E, true)
		await pt.wait(0.1)
		pt.mouse(Vector2(0, -90) / p.dev.look_sensitivity)
		await pt.wait(0.4)
		pt.key(KEY_E, false)
		await pt.wait(3.5)
		pt.check((at - c.progress) * Route.SAMPLE_SPACING > 2.0, "%s, the pushiest driver, backs at the first wave (%.1f m)" % [c.name, (at - c.progress) * Route.SAMPLE_SPACING])
	# the van parked right at the turning it wants: it must not wait for ever with its indicator on
	var car: TrafficCar = cars[1]
	var t: Turning = tr.turnings["mill"]
	await pt.place_player(p, verge, 0.0)
	car.enter_lane(float(t.i - Turning.LEAD) - 8.0, 1, tr.turnings["home"], t)
	car.speed = 0.0
	var v := lane.point(t.i) + lane.right(t.i) * 2.2
	pt.boot.dev_menu.van_to(v + Vector3.UP * 0.4, atan2(-lane.forward(t.i).x, -lane.forward(t.i).z))
	pt.camper().set_parking_brake(true)
	var s := 0.0
	var start := car._pos
	while s < 35.0 and car.spur == TrafficCar.Spur.NONE and car._mouth() == t and car._turn < 0.0:
		await pt.wait(0.5)
		s += 0.5
	pt.check(s < 35.0, "a car whose turning is blocked finds another way (%.0f s, spur %d, %.0f m on)" % [s, car.spur, car._pos.distance_to(start)])
	await pt.shot("l7_obey_mouth")
	pt._l6_all_back()


func _stand(pt: PlayTest, c: TrafficCar, tr: Traffic) -> void:
	c.enter_lane(405.0, 1, tr.turnings["home"], tr.turnings["mill"])
	c.speed = 0.0
	var h := c._heading
	await pt.place_player(pt.p1(), c._pos + h * (c.body_half + 3.0) + Vector3.UP * 0.3, atan2(h.x, h.z))
	await pt.wait(0.7)
