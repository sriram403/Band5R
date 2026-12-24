extends RefCounted
## List 8: a tractor stands before the parked van with two cars close behind it. Hand signals alone must clear the road.
## Then drivers coming towards the van overtake: an arrogant one cuts it fine but leaves 2 s, a careful one waits.


func run(pt: PlayTest) -> void:
	var cars: Array = await pt._l6_only(["SlowCar1", "TownCar1", "TownCar2"])
	var tr: Traffic = pt.boot.builder.traffic
	pt._ts_set(1.0)
	var lane: Route = pt.boot.builder.network.road("home_lane")
	var p := pt.p1()
	await pt.place_player(pt.p2(), lane.point(405) - lane.right(405) * 9.0 + Vector3.UP * 0.4, 0.0)
	var big: TrafficCar = cars[0]
	var at := 405.0
	for k in 3:
		var c: TrafficCar = cars[k]
		c.enter_lane(at, 1, tr.turnings["home"], tr.turnings["mill"])
		c.speed = 0.0
		if k < 2:
			at -= (c.body_half + (cars[k + 1] as TrafficCar).body_half + 0.8) / Route.SAMPLE_SPACING
	var h := big._heading
	var left := Vector3(h.z, 0.0, -h.x)
	pt.boot.dev_menu.van_to(big._pos + h * (big.body_half + TrafficCar.VAN_HALF + 2.0) + Vector3.UP * 0.4, atan2(-h.x, -h.z))
	pt.camper().set_parking_brake(true)
	await pt.place_player(p, big._pos + h * (big.body_half + 1.0) - left * 2.2 + Vector3.UP * 0.3, 0.0)
	pt.look_at_point(p, big._pos + Vector3.UP * 1.2)
	await pt.wait(1.0)
	var from := big._pos
	pt.log_line("before: %s prompt '%s'" % [big.wave_state(p), p.prompt_text])
	await pt.shot("l8_drivers_before")
	pt.check(bool(big.wave_state(p)["back"]), "a car behind it: it can still be sent back")
	await pt.tap(KEY_E, 0.6)
	var least := 9.0
	for k in 24:
		await pt.wait(0.5)
		least = minf(least, minf(_air(big, cars[1]), _air(cars[1], cars[2])))
	var back := (from - big._pos).dot(h)
	pt.log_line("after back: %s" % [big.wave_state(p)])
	await pt.shot("l8_drivers_back")
	pt.check(back > 3.0, "sent back once: the tractor backs up, the cars behind it make room (%.1f m)" % back)
	pt.check(least > 0.0, "they never touch (%.2f m)" % least)
	# and on, round the van
	await pt.place_player(p, big._pos + h * (big.body_half + 2.0) - left * 2.6 + Vector3.UP * 0.3, 0.0)
	pt.look_at_point(p, big._pos + Vector3.UP * 1.2)
	await pt.wait(0.4)
	await pt.tap(KEY_E, 0.1)
	await pt.wait(0.6)
	await pt.place_player(p, big._pos + left * 8.0 + Vector3.UP * 0.4, 0.0)
	var past := await pt.until(func() -> bool: return (big._pos - pt.camper().global_position).dot(h) > 5.0, 16.0)
	await pt.shot("l8_drivers_past")
	pt.check(past, "waved on once: it gets round the van (%.1f m past)" % (big._pos - pt.camper().global_position).dot(h))
	(cars[2] as TrafficCar).set_active(false)
	pt.camper().set_parking_brake(false)
	for mind: int in [TrafficCar.Mind.ARROGANT, TrafficCar.Mind.CAREFUL]:
		await _oncoming(pt, cars[0], cars[1], mind, tr, lane)
	pt._l6_all_back()


func _air(a: TrafficCar, b: TrafficCar) -> float:
	return absf((a._pos - b._pos).dot(a._heading)) - a.body_half - b.body_half


## The van comes at 11 m/s, its driver brakes 0.8 s after the other one is in its lane.
func _oncoming(pt: PlayTest, slow: TrafficCar, fast: TrafficCar, mind: int, tr: Traffic, lane: Route) -> void:
	slow.enter_lane(380.0, 1, tr.turnings["home"], tr.turnings["mill"])
	fast.enter_lane(380.0 - 16.0 / Route.SAMPLE_SPACING, 1, tr.turnings["home"], tr.turnings["mill"])
	fast.mind = mind as TrafficCar.Mind
	fast.set_temper(TrafficCar.Temper.FAST)
	fast.mind = mind as TrafficCar.Mind
	fast._over_rest = 0.0
	slow.speed = 4.0
	fast.speed = 6.0
	var van := pt.camper()
	var i := 380 + int(260.0 / Route.SAMPLE_SPACING)
	var f := -lane.forward(i)
	pt.boot.dev_menu.van_to(lane.point(i) + lane.right(i) * 2.2 + Vector3.UP * 0.4, atan2(-f.x, -f.z))
	await pt.get_tree().physics_frame
	var up := van.global_position.y - lane.point(i).y
	var s := float(i)
	var warn := INF
	var near := INF
	var v := 11.0
	var out_t := 0.0
	for k in 700:
		await pt.get_tree().physics_frame
		var d := (van.global_position - fast._pos).dot(fast._heading) - fast.body_half - TrafficCar.VAN_HALF
		if d < 0.0:
			break
		var out := fast._over >= 2 and fast._dodge < -1.5
		if fast._over == 2 and warn == INF:
			warn = d / maxf(fast.speed + v, 1.0)
		out_t = out_t + 1.0 / 60.0 if out else 0.0
		v = maxf(v - 6.0 / 60.0, 0.0) if out_t > 0.8 else minf(v + 2.0 / 60.0, 11.0)
		if out:
			near = minf(near, d)
		s -= v / 60.0 / Route.SAMPLE_SPACING      # along its own lane, bends and all
		var a := int(s)
		var on := lane.point(a).lerp(lane.point(a + 1), s - float(a)) + lane.right(a).lerp(lane.right(a + 1), s - float(a)) * 2.2
		var dir := -lane.forward(a).lerp(lane.forward(a + 1), s - float(a)).normalized()
		van.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), on + Vector3.UP * up)
		van.linear_velocity = dir * v
		van.angular_velocity = Vector3.ZERO
	pt.log_line("mind %d: pulled out %.1f s before meeting, nearest while in the van's lane %.1f m" % [mind, warn, near])
	if mind == TrafficCar.Mind.ARROGANT:
		pt.check(warn != INF, "an arrogant one overtakes towards the van")
		pt.check(warn >= 2.0 and near > 0.5, "and leaves time to brake (%.1f s, %.1f m)" % [warn, near])
	else:
		pt.check(warn == INF, "a careful one waits until the van is past")
