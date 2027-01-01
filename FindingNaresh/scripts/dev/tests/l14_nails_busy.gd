extends "res://scripts/dev/tests/l13_nails.gd"
## The nails come although others are on the road (2026-12-30: in two of four whole drives a car was in between and the
## truck went by with its load on). Six drives, each time one car before the van in its lane and one coming before the truck.


func run(t: PlayTest) -> void:
	pt = t
	c = pt.camper()
	await pt.fresh_hands()
	a = pt.boot.world.get_node("RoadworksNails")
	lane = a.lane
	(pt.get_tree().get_first_node_in_group("mood") as Mood).set_now(1.0)
	var tr: Traffic = pt.boot.builder.traffic
	for j in tr.jams.duplicate():
		tr.drop_jam(j)
	pt.boot.story.flags["opening_puncture_armed"] = true
	if OS.get_environment("L15_WILD") != "":
		await _wild(tr)
		return
	var cars: Array[TrafficCar] = []
	for e in tr.entries:
		var k: TrafficCar = e["car"]
		if k.route == lane and k.body_half < 2.6 and cars.size() < 2:
			cars.append(k)
	var came := 0
	var said := []
	# from the seventh on as in the whole drive of List 15: once the truck is under way the van comes on slowly for a long
	# time (out of the jam), then at its old speed, and the car before the truck is a slow one
	var from := 6 if OS.get_environment("L15_SLOW") != "" else 0
	# L14_GO=7 or 0-3: only those drives, so that several can run side by side
	var to := 9
	if OS.get_environment("L14_GO") != "":
		var part := OS.get_environment("L14_GO").split("-")
		from = int(part[0])
		to = int(part[-1]) + 1
	for go in range(from, to):
		var slow := go >= 6
		if go == 6:
			a.missed = 0
		a.clear()
		var kmh: float = [50.0, 40.0, 60.0][go % 3]
		if OS.get_environment("L14_KMH") != "":
			kmh = float(OS.get_environment("L14_KMH"))
		var ad := await _set_off(-330.0, kmh)
		cars[0].set_active(true)
		cars[0].enter_lane(Roadworks.AT + (-330.0 + 28.0 + 8.0 * float(go % 3)) / 2.0, 1, tr.turnings["home"], tr.turnings["mill"])
		cars[0].speed = kmh / 3.6
		cars[0].cruise = kmh / 3.6
		var sent := false
		var t0 := 0.0
		while t0 < 90.0 and not c.tyre_flat and _s() < 230.0:
			await pt.get_tree().physics_frame
			t0 += 1.0 / 60.0
			ad.step(15.0 if slow and sent and _s() < -120.0 else kmh)
			if a.state == NailAccident.Is.COMING and not sent:
				sent = true
				if go == from:
					pt.log_line("no room on the verge at %s" % [range(-100, 200, 4).filter(func(m: int) -> bool: return not a._verge(m))])
				var there := (a.truck.progress - Roadworks.AT) * Route.SAMPLE_SPACING
				cars[1].set_active(true)
				cars[1].enter_lane(Roadworks.AT + (there - 30.0) / 2.0, -1, tr.turnings["mill"], tr.turnings["home"])
				cars[1].speed = NailAccident.PACE
				cars[1].cruise = 7.0 if slow else NailAccident.PACE
		ad.release()
		came += 1 if c.tyre_flat else 0
		said.append("%.0f km/h: %s at %.0f m" % [kmh, "flat" if c.tyre_flat else "NOTHING", _s()])
	pt.log_line("%s" % [said])
	pt.check(came == to - from, "the nails come with others on the road: %d of %d" % [came, to - from])
	pt.check(a.missed == 0, "and coming slowly out of the jam it is the first truck each time (%d went past)" % a.missed)
	a.clear()
	c.repair_all()


## The stretch from the second junction on, the traffic as it comes, the van driven as in the whole drive (List 15: the
## nails missed in 2 of 3 whole drives although the six arranged ones were fine). L15_WILD=1, side by side in several lanes.
func _wild(tr: Traffic) -> void:
	randomize()
	var came := 0
	var first := 0
	for go in 3:
		a.clear()
		a.missed = 0
		pt.boot.story.flags["opening_puncture_armed"] = true
		var ad := await _set_off(-390.0, 0.0)
		c.set_parking_brake(true)
		await pt.wait(3.0 + randf() * 4.0)      # the ordinary traffic comes to the place
		# and those the junction has just let go: a file before the van, one coming towards it
		var n := 0
		for e in tr.entries:
			var k: TrafficCar = e["car"]
			if k.route != lane or n >= 9 or k == a.truck or k._pos.distance_to(c.global_position) < 15.0:
				continue
			var m := -365.0 + 17.0 * n if n < 5 else -40.0 + 45.0 * (n - 5) + 20.0 * randf()
			k.set_active(true)
			k.enter_lane(Roadworks.AT + m / 2.0, 1 if n < 5 else -1, tr.turnings["home"], tr.turnings["mill"])
			k.speed = 6.0
			n += 1
		c.set_parking_brake(false)
		var t0 := 0.0
		while t0 < 100.0 and not c.tyre_flat and _s() < 195.0:
			await pt.get_tree().physics_frame
			t0 += 1.0 / 60.0
			ad.step(-1.0)
		ad.release()
		came += 1 if c.tyre_flat else 0
		first += 1 if c.tyre_flat and a.missed == 0 else 0
		pt.log_line("wild %d: %s at %.0f m after %.0f s, %d went past" % [go, "flat" if c.tyre_flat else "NOTHING", _s(), t0, a.missed])
	pt.log_line("WILD came %d first %d of 3" % [came, first])
	pt.check(came == 3, "with the traffic as it comes: a flat in %d of 3" % came)
