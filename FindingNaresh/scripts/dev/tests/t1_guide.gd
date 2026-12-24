extends RefCounted
## The traffic yard: E on every kind of thing you can press there (the user, 2026-12-25: "when I press E the game quits").


func run(pt: PlayTest) -> void:
	var y := pt.boot.world.get_node("TrafficYard") as TrafficYard
	pt._ts_set(1.0)
	var p := pt.p1()
	for name: String in ["TownCar0", "SlowCar0", "FastCar0"]:
		var c: TrafficCar
		for e in y.traffic.entries:
			if e["car"].name == name:
				c = e["car"]
		c.enter_lane(205.0, 1, y.traffic.turnings["home"], y.traffic.turnings["mill"])
		c.speed = 0.0
		c._touch_t = 5.0
		await pt.place_player(p, c._pos + c._heading * (c.body_half + 3.0) + Vector3.UP * 0.2, 0.0)
		await pt.look_at_point(p, c._pos + Vector3.UP * 1.0)
		await pt.wait(0.4)
		pt.log_line("%s: '%s' at %.1f m/s; %s" % [name, p.prompt_text, c.speed, y.says(c)])
		pt.key(KEY_E, true)
		await pt.wait(0.6)
		pt.log_line("%s: E held, guiding %s" % [name, p.guiding])
		pt.check(p.guiding == c, "%s: E on it starts the signs" % name)
		await pt.shot("t1_guide_" + name)
		pt.mouse(Vector2(0, -90))
		await pt.wait(0.3)
		pt.key(KEY_E, false)
		await pt.wait(1.5)
		pt.check(p.guiding == null, "%s: let go, the sign is given" % name)
		c.put_away(y.traffic.turnings["home"], 30.0)
	var desk := y.get_node("Desk") as Node3D
	for k in 6:
		await pt.place_player(p, desk.global_transform * Vector3((k - 2.5) * 0.85, 0.2, 1.4), 0.0)
		await pt.look_at_point(p, desk.global_transform * Vector3((k - 2.5) * 0.85, 1.0, 0))
		await pt.wait(0.3)
		pt.log_line("button %d: '%s'" % [k, p.prompt_text])
		await pt.tap(KEY_E)
		await pt.wait(1.0)
		if k == 2:
			await pt.tap(KEY_E)
	pt.check(true, "every button pressed, the game still runs")
