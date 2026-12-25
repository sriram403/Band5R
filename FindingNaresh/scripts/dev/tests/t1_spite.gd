extends RefCounted
## Standing in a driver's way out of spite, once for each mind (the user, 2026-12-25), and the running away after.
## GYM=traffic_yard. T1_ONLY="ARROGANT,van": only those.

const AT := 62                   ## sample P1 stands at, in the lane
const M := TrafficCar.Mind

var y: TrafficYard
var car: TrafficCar
var slow: TrafficCar
var coming: TrafficCar
var cam: Camera3D


func _ground(p: Vector3) -> float:
	var i := int(y.lane.nearest(p.x, p.z)["index"])
	return p.y - y.lane.point(i).y


func _look(pt: PlayTest, from: Vector3, to: Vector3, nm: String) -> void:
	cam.global_position = from
	cam.look_at(to)
	cam.reset_physics_interpolation()
	cam.current = true
	await pt.shot(nm)
	pt.p1().cam.current = true


## The driver comes up to P1 (and P2 beside, when `two`), who stands there until `secs` are over or he is past.
func _stand(pt: PlayTest, nm: String, mind: int, secs: float, opts := {}) -> Dictionary:
	var p := pt.p1()
	var at := y.lane.point(AT) - y.lane.right(AT) * 2.4
	var f := y.lane.forward(AT)
	await pt.place_player(p, at + Vector3.UP * 0.2, atan2(f.x, f.z))
	var by := at + y.lane.right(AT) * (-0.9 if opts.get("two", false) else 0.0) - (Vector3.ZERO if opts.get("two", false) else y.lane.right(AT) * 7.0)
	await pt.place_player(pt.p2(), by + Vector3.UP * 0.4, 0.0)
	if car.spite != null:
		car.spite._calm() if car.spite.fleeing else null
	if not opts.get("again", false):
		car.spite = null
	CarBubble.hush(car)
	car.mind = mind as TrafficCar.Mind
	car.enter_lane(float(AT) - 24.0, 1, car.ends[0], y.traffic.turnings["mill"])
	car.speed = 9.0
	slow.enter_lane(float(AT) + 70.0, 1, car.ends[0], y.traffic.turnings["mill"])
	slow.cruise = 7.0
	slow.speed = 7.0
	coming.enter_lane(float(AT) + 190.0, -1, car.ends[0], y.traffic.turnings["mill"])
	var o := {"said": [], "states": [],"touch": -1.0, "knock": false, "past": -1.0, "stood": -1.0,
		"low": 9.0, "gap": INF, "off": false, "in": 0.0}
	var t := 0.0
	var last := ""
	var st := -1
	var shots := {}
	while t < secs:
		await pt.boot.get_tree().physics_frame
		t += 1.0 / 60.0
		var w := CarBubble.read(car)
		if w != last and w != "":
			(o["said"] as Array).append("%.0f s '%s'" % [t, w])
		last = w
		if car.speed < 0.1 and o["stood"] < 0.0:
			o["stood"] = t
		var now := int(car.mood.state) if car.mood != null else -1
		if now != st:
			st = now
			(o["states"] as Array).append("%.1f %s" % [t, DriverMood.Do.keys()[now] if now >= 0 else "lane"])
			if now >= 0 and opts.has("rams"):
				car.mood.rams = opts["rams"]
			if car.mood != null and opts.has("hold"):
				car.mood._hold = opts["hold"]
		if opts.has("fight"):            # leans on the bonnet with all they have
			var push: bool = st == DriverMood.Do.PUSH
			if push != Input.is_physical_key_pressed(KEY_W):
				pt.key(KEY_W, push)
		if opts.has("steps") and o["stood"] > 0.0:      # walks out of his way after a while
			var walk: bool = t > float(o["stood"]) + 9.0 and t < float(o["stood"]) + 10.5
			if walk != Input.is_physical_key_pressed(KEY_D):
				pt.key(KEY_D, walk)
		o["off"] = o["off"] or st == DriverMood.Do.OFF
		var d := p.global_position - car._pos
		var on := absf(d.dot(car._heading)) - car.body_half
		var side := absf(d.dot(Vector3(-car._heading.z, 0, car._heading.x))) - car.half_width
		if absf(d.y) < 1.0:
			o["in"] = maxf(o["in"], -maxf(on, side))            # m his middle is inside the car
		if o["touch"] < 0.0 and maxf(on, side) < 0.45:
			o["touch"] = t
		if p.knocked_t > 0.0 and not o["knock"]:
			o["knock"] = true
			o["touch"] = t if o["touch"] < 0.0 else o["touch"]
		o["low"] = minf(o["low"], _ground(p.global_position))
		for c: TrafficCar in [slow, coming]:
			o["gap"] = minf(o["gap"], JunctionJam.gap_of(JunctionJam.box_of(car), JunctionJam.box_of(c)))
		var r := y.lane.right(AT)
		if opts.has("pics"):
			if o["touch"] > 0.0 and not shots.has("touch") and t > float(o["touch"]) + float(opts.get("late", 0.8)):
				shots["touch"] = true
				await pt.shot("t1_spite_%s_eyes" % nm)
				await _look(pt, p.global_position + r * 6.5 + f * 3.5 + Vector3.UP * 2.2, car._pos.lerp(p.global_position, 0.5) + Vector3.UP * 0.9, "t1_spite_%s_touch" % nm)
			if Spite.flees(car) and not shots.has("run") and t > float(o["touch"]) + 0.5 and car.speed > 9.0:
				shots["run"] = true
				await _look(pt, car._pos - car._heading * 11.0 + r * 3.5 + Vector3.UP * 2.0, car._pos + Vector3.UP * 1.6, "t1_spite_%s_run" % nm)
		if (car.progress - float(AT)) * Route.SAMPLE_SPACING > 14.0 and o["past"] < 0.0 and d.dot(car._heading) < -car.body_half:
			o["past"] = t
			if not Spite.flees(car) or opts.get("brief", false):
				secs = minf(secs, t + 2.0)
		if o["past"] > 0.0 and car.spur != TrafficCar.Spur.NONE:
			break
	await pt.wait(1.5)
	o["top"] = car.spite.top_seen if car.spite != null else 0.0
	o["free"] = p.knocked_t <= 0.0 and p.is_on_floor() and _ground(p.global_position) > -0.7
	pt.log_line("%s: stood at %.1f, touched at %.1f, past at %.1f, knocked %s, top %.1f, nearest car %.1f, inside %.2f, lowest %.2f" % [nm, o["stood"], o["touch"],
		o["past"], o["knock"], o["top"], o["gap"], o["in"], o["low"]])
	pt.log_line("  does: %s" % ", ".join(o["states"]))
	pt.log_line("  says: %s" % ", ".join(o["said"]))
	var thanks := false
	for line: String in o["said"]:
		thanks = thanks or line.contains(String(Spite.AT_LAST[mind]))
	if opts.has("steps"):
		pt.key(KEY_D, false)
		pt.check(thanks, "%s: you made way, he thanks you" % nm)
	else:
		pt.check(not thanks, "%s: you did not make way, he does not thank you" % nm)
	pt.check(o["free"], "%s: you end up free, on your feet, on the ground (%.2f m)" % [nm, _ground(p.global_position)])
	pt.check(float(o["in"]) < 0.1, "%s: never inside the car (%.2f m)" % [nm, o["in"]])
	pt.check(float(o["gap"]) > 0.0, "%s: he touches no other car (%.1f m)" % [nm, o["gap"]])
	return o


func _runs(pt: PlayTest, nm: String, o: Dictionary) -> void:
	pt.check(float(o["past"]) > 0.0, "%s: he gets by" % nm)
	pt.check(float(o["top"]) > float(TrafficCar.PACE[car.mind]) * 1.15, "%s: he races off, up to %.1f m/s" % [nm, o["top"]])


func run(pt: PlayTest) -> void:
	y = pt.boot.world.get_node("TrafficYard") as TrafficYard
	cam = Camera3D.new()
	cam.far = 900.0
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	pt.boot.viewports[0].add_child(cam)
	y.names_on = false
	for e in y.traffic.entries:
		var c: TrafficCar = e["car"]
		if c.ends[0].key == "home" and c.ends[1].key == "mill" and c._kind() not in ["truck", "tanker", "tractor"]:
			if car == null:
				car = c
				continue
			if slow == null:
				slow = c
				continue
			if coming == null:
				coming = c
				continue
		c.set_active(false)
	pt.log_line("he is %s, before him %s, coming %s" % [car.name, slow.name, coming.name])
	pt._ts_set(3.0)
	var only := OS.get_environment("T1_ONLY")
	var want := func(k: String) -> bool: return only == "" or k in only.split(",")
	var o := {}
	if want.call("ARROGANT"):
		o = await _stand(pt, "arrogant", M.ARROGANT, 45.0, {"pics": true, "late": 1.2})
		pt.check(o["touch"] > 0.0 and not o["knock"], "arrogant: pushes you, does not knock you over")
		pt.check(float(o["touch"]) - float(o["stood"]) > 6.0 and float(o["touch"]) - float(o["stood"]) < 20.0, "arrogant: after %.0f s" % (float(o["touch"]) - float(o["stood"])))
		_runs(pt, "arrogant", o)
	if want.call("FIGHT"):
		o = await _stand(pt, "fight", M.ARROGANT, 45.0, {"fight": true, "brief": true})
		pt.key(KEY_W, false)
		pt.check(o["past"] > 0.0, "arrogant, you push back: he still gets by")
	if want.call("PUSHY"):
		o = await _stand(pt, "pushy", M.AGGRESSIVE, 45.0, {"pics": true, "rams": true, "late": 0.12})
		pt.check(o["knock"], "pushy: goes through, you fly")
		pt.check(float(o["touch"]) - float(o["stood"]) > 6.0 and float(o["touch"]) - float(o["stood"]) < 20.0, "pushy: after %.0f s" % (float(o["touch"]) - float(o["stood"])))
		_runs(pt, "pushy", o)
	if want.call("SQUEEZE"):
		o = await _stand(pt, "squeeze", M.AGGRESSIVE, 40.0, {"rams": false})
		pt.check(o["past"] > 0.0 and o["touch"] < 0.0, "pushy, the other way: squeezes past you, a hand's width off")
	if want.call("CARELESS"):
		o = await _stand(pt, "careless", M.CARELESS, 40.0, {"pics": true, "late": 0.4})
		pt.check(o["touch"] > 0.0 and not o["knock"], "careless: rolls into you, nobody falls")
		pt.check(not Spite.flees(car) and o["past"] > 0.0, "careless: says sorry and drives on")
	if want.call("PASSIVE"):
		o = await _stand(pt, "passive", M.PASSIVE, 45.0, {"hold": false})
		pt.check(o["touch"] < 0.0 and o["past"] > 0.0, "passive: goes round you, does not touch you")
		o = await _stand(pt, "passive_waits", M.PASSIVE, 34.0, {"hold": true})
		pt.check(o["off"] and o["past"] < 0.0, "passive, the other way: switches off and waits")
	if want.call("STEPS"):
		o = await _stand(pt, "steps", M.PASSIVE, 30.0, {"steps": true})
		pt.check(o["touch"] < 0.0 and o["past"] > 0.0, "you step aside: he drives on")
	if want.call("CAREFUL"):
		o = await _stand(pt, "careful", M.CAREFUL, 45.0)
		pt.check(o["touch"] < 0.0 and (o["past"] > 0.0 or o["off"]), "careful: goes round or gives up, does not touch you")
	if want.call("TWO"):
		o = await _stand(pt, "two", M.AGGRESSIVE, 40.0, {"two": true, "rams": true, "brief": true, "pics": true, "late": 0.12})
		pt.check(o["past"] > 0.0, "two of you: he gets by")
		pt.check(o["knock"] or pt.p2().knocked_t > 0.0, "two of you: somebody flies")
		pt.check(pt.p2().is_on_floor() and _ground(pt.p2().global_position) > -0.7, "the second one is on the ground too")
		var first: float = float(o["touch"]) - float(o["stood"])
		await pt.wait(1.0)
		o = await _stand(pt, "again", M.AGGRESSIVE, 40.0, {"again": true, "rams": true, "brief": true})
		pt.check(o["knock"], "again: goes through, you fly")
		pt.check(float(o["touch"]) - float(o["stood"]) < first - 1.0, "he remembers you: after %.0f s instead of %.0f" % [float(o["touch"]) - float(o["stood"]), first])
	if want.call("VAN"):
		await _van(pt)


## He bumps the parked van at walking pace.
func _van(pt: PlayTest) -> void:
	var c := pt.camper()
	pt.check(c != null, "there is a van")
	if c == null:
		return
	var f := y.lane.forward(AT + 10)
	await pt.place_player(pt.p1(), y.lane.point(AT) - y.lane.right(AT) * 9.0 + Vector3.UP * 0.4, 0.0)
	await pt.place_player(pt.p2(), y.lane.point(AT) - y.lane.right(AT) * 11.0 + Vector3.UP * 0.4, 0.0)
	c.global_transform = Transform3D(Basis.looking_at(Vector3(f.x, 0, f.z), Vector3.UP), y.lane.point(AT + 10) - y.lane.right(AT + 10) * 2.2 + Vector3.UP * 0.8)
	c.linear_velocity = Vector3.ZERO
	c.angular_velocity = Vector3.ZERO
	c.freeze = false
	c.set_parking_brake(true)
	c.reset_physics_interpolation()
	await pt.wait(2.0)
	var was := c.global_position
	car.spite = null
	car.mind = M.ARROGANT
	var back := TrafficCar.VAN_HALF - TrafficCar.VAN_MID + car.body_half + 1.3
	car.enter_lane(float(AT + 10) - back / Route.SAMPLE_SPACING, 1, car.ends[0], y.traffic.turnings["mill"])
	car.speed = 2.4
	slow.enter_lane(float(AT) + 110.0, 1, car.ends[0], y.traffic.turnings["mill"])
	coming.enter_lane(float(AT) + 230.0, -1, car.ends[0], y.traffic.turnings["mill"])
	var ran := false
	var past := -1.0
	var fast := 0.0
	var trace := []
	var t := 0.0
	while t < 40.0 and (past < 0.0 or t < past + 5.0):
		await pt.boot.get_tree().physics_frame
		t += 1.0 / 60.0
		fast = maxf(fast, c.linear_velocity.length())
		if c.linear_velocity.length() > 0.2 and trace.size() < 24:
			trace.append("%.2f:%.1f/%.1f car %.1f" % [t, Vector2(c.linear_velocity.x, c.linear_velocity.z).length(), c.linear_velocity.y, car.speed])
		if Spite.flees(car) and not ran:
			ran = true
			await _look(pt, car._pos - car._heading * 7.0 + y.lane.right(AT) * 6.0 + Vector3.UP * 2.5, car._pos + Vector3.UP * 1.4, "t1_spite_van")
		if past < 0.0 and car.progress > float(AT + 14):
			past = t
	pt.log_line("the van: bumped %s, moved %.2f m, at most %.1f m/s; he is past after %.1f s, wreck %d, up to %.1f m/s" % [ran, c.global_position.distance_to(was), fast, past, car.wreck, car.spite.top_seen if car.spite != null else 0.0])
	pt.log_line("  the van's speed along / up: %s; it weighs %.0f, he %.0f kg" % [", ".join(trace), c.mass, car.mass_kg])
	pt.check(ran, "he runs after bumping the van")
	pt.check(c.global_position.distance_to(was) < 1.0 and fast < 2.5, "a light bump: the van moves %.2f m" % c.global_position.distance_to(was))
	pt.check(past > 0.0, "and gets away round it")
	pt.c_away()
