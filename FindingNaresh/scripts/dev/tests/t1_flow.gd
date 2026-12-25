extends RefCounted
## How the ordinary cars flow (GYM=traffic_yard): 45 s with all 18, then the knot forms on a busy road, with cars at
## full speed on their way to it from both sides. Counts from the yard's own counters. FLOW_S: seconds of the first part.


func _ghosts(y: TrafficYard) -> int:       # its count and its body in two different places
	var n := 0
	for e in y.traffic.entries:
		var c: TrafficCar = e["car"]
		if c.active and c.visible and c.spur == TrafficCar.Spur.NONE and c._turn < 0.0 and c.wreck == TrafficCar.Wreck.NONE:
			var at := int(c.route.nearest(c._pos.x, c._pos.z)["index"])
			if absf(float(at) - c.progress) > 4.0:
				n += 1
	return n


func _watch(pt: PlayTest, y: TrafficYard, secs: float, trace: Array) -> int:
	var most := 0
	for k in int(secs * 2.0):
		await pt.wait(0.5)
		most = maxi(most, _ghosts(y))
		if k < 24:
			for c: TrafficCar in trace:
				pt.log_line("%.1f %s at %.1f v %.1f lead %s gap %.1f seen %.1f notice %.1f %s" % [k * 0.5, y._who(c), c.progress, c.speed, y._who(c._lead), c._lead_gap, c._lead_t, c._notice, y.says(c)])
	return most


func _all_away(y: TrafficYard) -> void:
	for e in y.traffic.entries:
		var c: TrafficCar = e["car"]
		c.put_away(c.ends[0], 90.0)


func run(pt: PlayTest) -> void:
	var y := pt.boot.world.get_node("TrafficYard") as TrafficYard
	seed(12)
	pt._ts_set(1.0)
	y.stuck_times = 0
	y.touches = 0
	y.longest = 0.0
	var secs := float(OS.get_environment("FLOW_S")) if OS.get_environment("FLOW_S") != "" else 45.0
	var ghosts := await _watch(pt, y, secs, [])
	pt.log_line("FLOW %.0f s: stuck %d, longest %.0f s, touches %d, in two places %d" % [secs, y.stuck_times, y.longest, y.touches, ghosts])
	pt.check(y.touches == 0, "nobody drives into another (%d)" % y.touches)
	var t: Turning = y.traffic.turnings["town_end"]
	var home: Turning = y.traffic.turnings["home"]
	var mill: Turning = y.traffic.turnings["mill"]
	var car := func(nm: String) -> TrafficCar: return y.traffic.entries.filter(func(e: Dictionary) -> bool: return e["car"].name == nm)[0]["car"]
	# one wants into D across a stream of oncoming ones that never ends, 2 s apart; the fourth is a careful driver
	_all_away(y)
	var turner: TrafficCar = car.call("TownCar6")
	turner.enter_lane(float(t.i - 20), 1, y.traffic.turnings["town_west"], t)
	var stream: Array = []
	for nm: String in ["TownCar3", "FastCar1", "TownCar2", "TownCar0", "FastCar2", "TownCar4"]:
		stream.append(car.call(nm))
	for k in stream.size():
		stream[k].enter_lane(float(t.i + 17 * (k + 1)), -1, home, mill)
		stream[k].cruise = 16.0
	y.touches = 0
	y.touching.clear()
	var stood := 0.0
	for k in 100:
		await pt.wait(0.2)
		if turner.spur != TrafficCar.Spur.NONE:
			break
		stood += 0.2 if turner.speed < 0.3 else 0.0
		for c: TrafficCar in stream:
			if c.progress < float(t.i - 2) and stream.all(func(o: TrafficCar) -> bool: return o == c or o.progress < float(t.i + 86)):
				c.enter_lane(float(t.i + 102), -1, home, mill)
				c.cruise = 16.0
	await pt.shot("t1_flow_lets_in")
	pt.log_line("INTO D across an endless stream: stood %.1f s, touches %d" % [stood, y.touches])
	pt.check(turner.spur == TrafficCar.Spur.ARRIVING, "it gets into D")
	pt.check(stood < 10.0, "somebody lets it in after a few seconds (%.1f)" % stood)
	await pt.wait(1.5)
	pt.check(y.touches == 0, "and nobody touches (%d)" % y.touches)
	pt.check(t.moving == turner, "it is on the side road's way in")
	y.traffic.density = 0.0
	pt.check(t.moving == null and t.leaving == null, "switched off half way in, it lets go of the side road")
	y.traffic.density = 1.0
	# a busy road: a file from the west and one from the east, at their own speed, the first 85 m off, a fast one last;
	# and one that belongs between C and E at D itself, so the knot puts it away
	_all_away(y)
	var on: Array = []
	for nm: String in ["TownCar0", "TownCar1", "TownCar2", "TownCar3", "TownCar4", "TownCar5", "FastCar1", "FastCar2"]:
		on.append(car.call(nm))
	for k in on.size():
		var way := 1 if k % 2 == 0 else -1
		(on[k] as TrafficCar).enter_lane(float(t.i - way * (43 + 11 * (k / 2) + (8 if k >= 6 else 0))), way, home, mill)
	(car.call("LaneCar0") as TrafficCar).enter_lane(float(t.i - 6), 1, y.traffic.turnings["town_east"], mill)
	y.stuck_times = 0
	y.touches = 0
	y.longest = 0.0
	y.touching.clear()
	y._knot()
	ghosts = await _watch(pt, y, 22.0, [on[0], on[2], on[6]])
	var p := pt.p1()
	await pt.place_player(p, y.traffic.jam.spot(-14.0, 9.0) + Vector3.UP * 0.3, 0.0)
	await pt.look_at_point(p, y.traffic.jam.spot(-2.0, 0.0) + Vector3.UP)
	await pt.wait(0.4)
	await pt.shot("t1_flow_knot")
	pt.log_line("KNOT 22 s: stuck %d, longest %.0f s, touches %d, in two places %d" % [y.stuck_times, y.longest, y.touches, ghosts])
	pt.check(y.touches == 0, "they queue behind the knot, nobody touches (%d)" % y.touches)
	pt.check(ghosts == 0, "every car is where its count says (%d)" % ghosts)
