extends RefCounted

## Heads that follow people (List 8): the partner's, the drivers' behind the glass, somebody's who got out.

var pt: PlayTest


func run(t: PlayTest) -> void:
	pt = t
	await pt.fresh_hands()
	pt.boot._on_joy_changed(0, true)
	await pt.reset_camper(60)
	var r: Route = pt.boot.builder.route
	var at := r.point(40) + Vector3.UP * 0.1
	var f := (r.forward(40) * Vector3(1, 0, 1)).normalized()
	var side := f.cross(Vector3.UP)
	var yaw := atan2(-f.x, -f.z)
	var a := pt.p1()
	var b := pt.p2()
	# P2 looks along the road, P1 stands off to one side of it
	await pt.place_player(b, at, yaw)
	await pt.place_player(a, at + f * 1.7 + side * 1.7, yaw)
	await pt.look_at_point(a, b.head.global_position)
	await pt.wait(1.0)
	pt.check(b.body.glance.x < -0.6 and b.body.glance.x > -1.0, "P2's head turned 45 degrees to P1 (%.2f rad)" % b.body.glance.x)
	pt.check(absf(b.yaw - yaw) < 0.01, "P2's own view did not turn")
	await pt.shot("l8_looks_partner")
	b.pitch = -0.7
	await pt.wait(1.0)
	pt.check(absf(b.body.glance.x) < 0.05, "P2 looks at the ground: the head follows that (%.2f)" % b.body.glance.x)
	b.pitch = 0.0
	await pt.place_player(b, at, yaw + PI)
	await pt.wait(1.0)
	pt.check(absf(b.body.glance.x) < 0.05, "P1 behind P2: no head turned round (%.2f)" % b.body.glance.x)
	await _drivers()


func _drivers() -> void:
	var tr: Traffic = pt.boot.builder.traffic
	var heads := tr.get_node("DriverHeads") as DriverHeads
	tr.flow = false
	var lane: Route = (tr.turnings["home"] as Turning).road
	var mid := int(lane.point_count() * 0.5)
	var done := []
	for want in ["hatch", "van", "truck"]:
		for keen in [true, false]:
			if not keen and want != "hatch":
				continue
			var car: TrafficCar = null
			for c in TrafficCar._all:
				if c._kind() == want and c.route != null and not c is Lorry and not c is JunctionJam.Car and c.nails == null and not c in done:
					car = c
					break
			if car == null:
				pt.log_line("no %s" % want)
				continue
			done.append(car)
			if DriverHeads.curious(car) != keen:      # the name decides who is curious: another name, the other sort
				var k := 0
				while DriverHeads.curious(car) != keen:
					k += 1
					car.name = "LookCar%d%s" % [k, want]
			await _one(heads, car, lane, mid, want, keen)
	var draws := 0
	for c in heads.shown:
		draws += 1
	var far := 0
	for c: TrafficCar in heads.shown:
		if c.global_position.distance_to(pt.p1().global_position) > 90.0 and c.global_position.distance_to(pt.p2().global_position) > 90.0:
			far += 1
	pt.check(far == 0, "nobody is drawn far off (%d of %d drivers)" % [far, draws])


func _one(heads: DriverHeads, car: TrafficCar, lane: Route, mid: int, want: String, keen: bool) -> void:
	car.set_physics_process(false)
	car.sync_to_physics = false
	car.spur = TrafficCar.Spur.NONE
	car._turn = -1.0
	car.active = true
	car._show(true)
	car.speed = 0.0
	car.route = lane
	car.progress = float(mid)
	car._load_frame(car.progress)
	car._wp = car._fp + car._fl * 2.4
	car._wh = car._ff
	car.wreck = TrafficCar.Wreck.STAND
	car._position_on_road()
	car.reset_physics_interpolation()
	var p := pt.p1()
	var tag := "l8_looks_%s%s" % [want, "" if keen else "_other"]
	for q in [["near", Vector3(-2.6, 0, -2.6)], ["front", Vector3(-1.0, 0, -5.5)], ["15m", Vector3(-4.0, 0, -14.5)]]:
		var at := car.to_global(q[1])
		await pt.place_player(p, at + Vector3.UP * 0.2, 0.0)
		await pt.place_player(pt.p2(), car.to_global(Vector3(3.0, 0.3, 30.0)), 0.0)
		await pt.look_at_point(p, car.to_global((DriverHeads.SEATS[want][0] as Vector3) + Vector3(0, 0.1, 0)))
		await pt.wait(1.1)
		var d := car.to_local(p.head.global_position) - (DriverHeads.SEATS[want][0] as Vector3)
		var due := atan2(-d.x, -d.z)
		var got := heads.turned(car).x
		if keen:
			pt.check(heads.shown.has(car) and absf(got - due) < 0.12, "%s %s: the driver looks at the player (%.2f, due %.2f)" % [want, q[0], got, due])
		else:
			pt.check(heads.shown.has(car) and absf(got) < 0.05, "%s %s: another driver keeps his eyes on the road (%.2f)" % [want, q[0], got])
		if keen or q[0] == "near":
			await pt.shot(tag + "_" + q[0])
	car._show(false)
	car.wreck = TrafficCar.Wreck.NONE
	car.active = false
