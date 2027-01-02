extends "res://scripts/dev/tests/r2_nails.gd"
## The user's play of 2027-01-02: after a real drive into the nails (they lay at -5 m, not at 60 as in r2_nails) the van
## stood in the road, P1 was far off on the mountain, and 12 cars stood behind it for ten minutes.
## R3_PART=drive: the van driven into the nails by hand, left where it stops, both players gone up the mountain.
## R3_PART=sweep: R3_AT=10+20 (m past the nails), every side and angle (R3_SIDE, R3_TURN: some of them); R3_NAILS: where the nails lie (-3.5: the user's).

const SIDES := [-5.0, -2.2, 0.0, 2.2, 5.5]
const TURNS := [0.0, 40.0, 90.0]


func run(t: PlayTest) -> void:
	pt = t
	c = pt.camper()
	await pt.fresh_hands()
	a = pt.boot.world.get_node("RoadworksNails")
	lane = a.lane
	tr = pt.boot.builder.traffic
	for j in tr.jams.duplicate():
		tr.drop_jam(j)
	tr.flow = false
	match OS.get_environment("R3_PART"):
		"where": _where()
		"sweep": await _sweep()
		"loose": await _loose()
		"speed": await _speed()
		_: await _drive()


func _nails_at() -> float:
	return float(OS.get_environment("R3_NAILS")) if OS.get_environment("R3_NAILS") != "" else -3.5


## Nothing drives: where does a car reckon the van to be, for every place it can stand in?
func _where() -> void:
	pt.boot.story.flags["opening_puncture_done"] = true
	a.place(_nails_at())
	for m in range(-60, 80, 5):
		var line := "%d:" % m
		for left: float in [-6.5, -3.0, 0.0, 3.0, 6.5]:
			_stand_van(m, left, 0.0)
			var w := Roadworks.where(lane, c.global_position)
			line += "  %.1f/%.1f" % [w.x - (NailStop.at() - Roadworks.AT) * 2.0, -w.y]
		pt.log_line(line)
	pt.check(true, "looked")


func _up_the_mountain() -> void:
	for p: PlayerRig in [pt.p1(), pt.p2()]:
		var at := c.global_position + Vector3(-330.0, 0.0, 120.0)
		await pt.place_player(p, pt._on_ground(at), 0.0)


## The queue from both sides: `n` cars, the first `first` m before the nails.
func _cars(n: int, first: float) -> Array[TrafficCar]:
	var at := int(NailStop.at())
	var out: Array[TrafficCar] = []
	for e in tr.entries:
		var k: TrafficCar = e["car"]
		if k.route == lane and out.size() < n and k.body_half < 4.5 and not k is NailTruck:
			out.append(k)
		elif not k is NailTruck:
			k.set_active(false)
	for k in out.size():
		var way := 1 if k % 2 == 0 else -1
		out[k].set_active(false)
		out[k].set_active(true)
		out[k].enter_lane(float(at - way * (int(first / 2.0) + 6 * int(k / 2.0))), way, tr.turnings["home"], tr.turnings["mill"])
		out[k].speed = 6.0
	return out


## Everybody past, nobody standing for a minute: what it says is the log's own line.
func _watch(nm: String, out: Array[TrafficCar], most: float) -> bool:
	hits.clear()
	var past := {}
	var stood := {}
	var was := {}                    # one that Traffic puts somewhere else meanwhile is past too
	var worst := 0.0
	var who: TrafficCar = null
	var t := 0.0
	while t < most and past.size() < out.size() and worst < 60.0:
		await pt.wait(0.1)
		t += 0.1
		_overlaps(t)
		if not pt.headless and int(t * 10.0) in [30, 90, 160]:
			await pt._van_pic("r3_%s_%d" % [nm.left(5), int(t)], Vector3(9.0, 6.0, 17.0), Vector3(0.0, 0.5, 3.0))
		if fmod(t, 5.0) < 0.1:
			var w := Roadworks.where(lane, c.global_position)
			pt.log_line("  %.0f s: van at %.1f m, %.1f left, %.2f m/s, frozen %s" % [t, w.x, -w.y, c.linear_velocity.length(), c.freeze]
				+ "; cars %s" % [out.filter(func(k: TrafficCar) -> bool: return not past.has(k.name)).slice(0, 4).map(func(k: TrafficCar) -> String: return "%.0f/%.1f%s%s" % [NailStop.along(k), k.lane_offset + k._dodge, " w%d" % k.wreck if k.wreck != 0 else "", " backs" if k.nails != null and k.nails._backs else " wheel" if k.nails != null and k.nails.wheel else ""])])
		for k in out:
			if NailStop.along(k) > 85.0 or not k.active or k.spur != TrafficCar.Spur.NONE or absf(k.progress - float(was.get(k, k.progress))) > 8.0:
				past[k.name] = true
			was[k] = k.progress
			stood[k] = float(stood.get(k, 0.0)) + 0.1 if k.speed < 0.3 and absf(NailStop.along(k)) < 130.0 and not past.has(k.name) else 0.0
			if stood[k] > worst:
				worst = stood[k]
				who = k
	var ok := past.size() == out.size() and worst < 60.0
	pt.log_line("%s: %s, past %d of %d in %.0f s, longest stand %.0f s, overlaps %s" % [nm, "ok" if ok else "STUCK", past.size(), out.size(), t, worst, hits])
	if not ok:
		_print_all(t, stood)
		for k in out:
			if k.nails != null and k.nails.wheel and not past.has(k.name):
				pt.log_line("   %s: %s" % [k.name, k.nails.tell()])
	return ok


## As the user did it: at 65 km/h into the nails, off the gas, handbrake, out, and away.
func _drive() -> void:
	(pt.get_tree().get_first_node_in_group("mood") as Mood).set_now(1.0)
	pt.boot.story.flags["opening_puncture_armed"] = true
	for e in tr.entries:
		(e["car"] as TrafficCar).set_active(false)
	var ways := OS.get_environment("R3_STOP") if OS.get_environment("R3_STOP") != "" else "brakes+seat+jump"
	for stop: String in ways.split("+"):
		a.clear()
		c.repair_all()
		c.freeze = false
		var i := Roadworks.AT - 165
		var f := lane.forward(i)
		c.global_transform = Transform3D(Basis.looking_at(Vector3(f.x, 0, f.z), Vector3.UP), lane.point(i) - lane.right(i) * 2.0 + Vector3.UP * 0.8)
		c.snap_visuals()
		c.angular_velocity = Vector3.ZERO
		await pt.seat_p1_driver()
		if not c.engine_on:
			c.toggle_engine()
		c.set_parking_brake(false)
		await pt.physics_frames(4)
		c.linear_velocity = f * 18.0
		var ad := PlayTest.AutoDriver.new(pt, lane, c)
		ad.lane = -2.2
		ad.careful = true
		var t := 0.0
		while t < 60.0 and not c.tyre_flat and Roadworks.where(lane, c.global_position).x < 230.0:
			await pt.get_tree().physics_frame
			t += 1.0 / 60.0
			ad.step(66.0)
		ad.release()
		if not c.tyre_flat:
			pt.check(false, "%s: the nails came" % stop)
			continue
		if stop == "brakes" or stop == "seat":
			pt.key(KEY_S, true)
		t = 0.0
		while c.linear_velocity.length() > 0.3 and t < 14.0:
			if stop == "jump" and t > 1.0:
				break                        # out while it still rolls, the brake pulled on the way
			await pt.get_tree().physics_frame
			t += 1.0 / 60.0
		pt.key(KEY_S, false)
		await pt.wait(0.2)
		if stop != "rolls":
			c.set_parking_brake(true)
		if stop != "seat":
			pt.p1().exit_vehicle()
			await pt.wait(1.0)
			await _up_the_mountain()
		else:
			await pt.wait(1.0)
		var w := Roadworks.where(lane, c.global_position)
		pt.log_line("%s: the nails at %.1f m, the van stands at %.1f m, %.1f m left, %.2f m/s, frozen %s, handbrake %s" % [stop, a._near, w.x, -w.y, c.linear_velocity.length(), c.freeze, c.parking_brake])
		NailStop._turn_way = 0
		NailStop._gone = 0
		pt.check(await _watch(stop, _cars(12, 64.0), 240.0), "%s: 12 cars get past the van that was left there" % stop)


## The road climbs there. With a flat and no handbrake the van rolls back, onto the nose of whoever comes up behind it, and
## the car holds it there. R3_LEFT: m left of the middle.
func _loose() -> void:
	pt.boot.story.flags["opening_puncture_done"] = true
	a.place(_nails_at())
	var left := float(OS.get_environment("R3_LEFT"))
	_stand_van(float(OS.get_environment("R3_M")) if OS.get_environment("R3_M") != "" else 56.0, left, 0.0)
	c.puncture(true, c.to_global(Vector3(-1.0, 0.0, -2.0)))
	c.engine_on = false
	await _up_the_mountain()
	var out := _cars(10, 40.0)
	for k in out.size():          # all from behind, as in the log
		out[k].enter_lane(float(int(NailStop.at()) - 10 - 6 * k), 1, tr.turnings["home"], tr.turnings["mill"])
		out[k].speed = 6.0
	NailStop._turn_way = 0
	NailStop._gone = 0
	var t := 0.0
	while t < 20.0 and NailStop.along(out[0]) < 22.0:
		await pt.wait(0.1)
		t += 0.1
	pt.log_line("let go at %.1f s, the first car at %.0f m" % [t, NailStop.along(out[0])])
	c.set_parking_brake(false)
	pt.check(await _watch("no handbrake, %.1f left" % left, out, 100.0), "no handbrake, %.1f left: everybody gets past" % left)


## The state the user's log proves: the first car is on its way round, the van has come back into its way and stays there,
## and reads more than 0.5 m/s towards it all the while (no parked van does: it was not frozen, it leaned on that car).
## The test holds the van so, tick by tick, as the car's bumper does.
func _speed() -> void:
	pt.boot.story.flags["opening_puncture_done"] = true
	a.place(_nails_at())
	_stand_van(62.0, 2.2, 0.0)
	await _up_the_mountain()
	var out := _cars(12, 40.0)
	for k in out.size():          # all from behind, as in the log
		out[k].enter_lane(float(int(NailStop.at()) - 10 - 6 * k), 1, tr.turnings["home"], tr.turnings["mill"])
		out[k].speed = 6.0
	NailStop._turn_way = 0
	NailStop._gone = 0
	var one := out[0]
	var t := 0.0
	while t < 40.0 and NailStop.along(one) < 36.0:
		await pt.wait(0.1)
		t += 0.1
	_stand_van(NailStop.along(one) + 14.0, one.lane_offset + one._dodge, 0.0)
	var held := c.global_transform
	var rolls := c.global_basis.z * 1.2
	var hold := func() -> void:
		c.global_transform = held
		c.linear_velocity = rolls
		c.angular_velocity = Vector3.ZERO
	pt.get_tree().physics_frame.connect(hold)
	pt.log_line("the van is back in the way of %s, wheel %s, goes %s" % [one.name, one.nails != null and one.nails.wheel, one.nails != null and one.nails._goes])
	await pt.wait(2.0)
	pt.check(one.nails != null and one.nails.wheel and not one.nails._van_gate(3.6).is_empty(), "the first car still reckons with the van right in front of it, and steers round")
	var ok := await _watch("leans", out, 75.0)
	pt.get_tree().physics_frame.disconnect(hold)
	pt.log_line("where they are: %s" % [out.map(func(k: TrafficCar) -> String: return "%s %.0f" % [k.name, NailStop.along(k)])])
	pt.check(ok, "the van stays where it is and reads 1.2 m/s: everybody gets past")
	pt.check(hits.is_empty(), "the van stays where it is: nobody drives into another one (%d pairs)" % hits.size())


func _sweep() -> void:
	pt.boot.story.flags["opening_puncture_done"] = true
	a.place(_nails_at())
	var bad := []
	var n := 0
	for m: String in OS.get_environment("R3_AT").split("+"):
		for left: float in (SIDES if OS.get_environment("R3_SIDE") == "" else Array(OS.get_environment("R3_SIDE").split("+")).map(func(x: String) -> float: return float(x))):
			for turn: float in (TURNS if OS.get_environment("R3_TURN") == "" else [float(OS.get_environment("R3_TURN"))]):
				_stand_van(float(m), left, turn)
				if n == 0:
					await _up_the_mountain()
				NailStop._turn_way = 0
				NailStop._gone = 0
				await pt.wait(0.5)
				n += 1
				var nm := "%s m, %.1f left, %.0f deg" % [m, left, turn]
				if not await _watch(nm, _cars(6, 64.0), 90.0):
					bad.append(nm)
				if not hits.is_empty():
					bad.append(nm + " overlap")
	pt.check(bad.is_empty(), "%d places of the van, everybody gets past: stuck %s" % [n, bad])
