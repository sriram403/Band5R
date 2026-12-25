extends RefCounted
## The van comes at them on their side of the road (HeadOn): every kind of driver, the van that moves over in time, and
## a wall beside the road. GYM=traffic_yard. T1_ONLY=PASSIVE,... runs some.

const M := TrafficCar.Mind
const OWN := -2.2                        ## m right of the middle: the van's own lane up the road

var pt: PlayTest
var y: TrafficYard
var car: TrafficCar
var van: Camper
var s := 0.0
var got := {}


func run(p_: PlayTest) -> void:
	pt = p_
	y = pt.boot.world.get_node("TrafficYard") as TrafficYard
	pt._ts_set(1.0)
	seed(5)
	y.names_on = false
	for e in y.traffic.entries:
		(e["car"] as TrafficCar).put_away(y.traffic.turnings["home"], 300.0)
	car = y.traffic.entries[1]["car"]
	van = pt.camper()
	await pt.place_player(pt.p2(), y.lane.point(200) - y.lane.right(200) * 30.0 + Vector3.UP * 0.4, 0.0)
	await pt.seat_p1_driver()
	var only := OS.get_environment("T1_ONLY")
	var want := func(k: String) -> bool: return only == "" or k in only.split(",")
	for k: String in ["PASSIVE", "CAREFUL", "CARELESS", "ARROGANT"]:
		if want.call(k):
			await _meet(k, M[k], false)
			pt.check(not got["hit"], "%s: no crash" % k)
			pt.check(got["off"] > 1.9, "%s: off the road (%.1f m)" % [k, got["off"]])
			pt.check((got["top"] > 9.5) == (k == "ARROGANT"), "%s: %s (%.1f m/s)" % [k, "speeds up first" if k == "ARROGANT" else "does not speed up", got["top"]])
			_after(k)
	if want.call("AGGRESSIVE"):
		await _meet("AGGRESSIVE", M.AGGRESSIVE, false)
		pt.check(got["hit"] and got["top"] > 9.5, "AGGRESSIVE: speeds up and hits the van (%.1f m/s)" % got["top"])
	for k: String in ["ARROGANT", "AGGRESSIVE"]:
		if want.call("OVER_" + k):
			await _meet("OVER_" + k, M[k], true)
			pt.check(not got["hit"], "the van moves over in time, %s: not hit" % k)
			_after("OVER_" + k)
	if want.call("OVER_CAREFUL"):          # he is on the grass already when it goes back: he comes back too
		await _meet("OVER_CAREFUL", M.CAREFUL, true)
		pt.check(not got["hit"], "the van moves over in time, CAREFUL: not hit")
		_after("OVER_CAREFUL")
	if want.call("WALL"):
		var wall := StaticBody3D.new()
		y.add_child(wall)
		for i in range(205, 270, 2):           # along the bend, never across his lane
			var sh := CollisionShape3D.new()
			sh.shape = BoxShape3D.new()
			(sh.shape as BoxShape3D).size = Vector3(0.4, 3.0, 4.0)
			wall.add_child(sh)
			sh.global_transform = Transform3D(Basis.looking_at(y.lane.forward(i), Vector3.UP), y.lane.point(i) + y.lane.right(i) * 5.2 + Vector3.UP)
		await _meet("WALL", M.CAREFUL, false, 3.0)
		# (not his speed at the end: once the van stands he rolls up to it)
		pt.check(got["off"] < 1.6 and got["least"] < 0.1 and not got["hit"], "a wall beside the road: he stops instead (%.1f m off, down to %.1f m/s while it still came)" % [got["off"], got["least"]])
		wall.queue_free()


func _after(k: String) -> void:
	pt.check(car.reply == null and absf(car._dodge) < 0.35 and car.speed > 3.0 and car.wreck == TrafficCar.Wreck.NONE,
		"%s: drives on in his lane (%.2f m off it, %.1f m/s, reply %s)" % [k, car._dodge, car.speed, car.reply])


func _meet(k: String, mind: int, moves_over: bool, stops_at := -1.0) -> void:
	s = 212.0
	car.put_away(y.traffic.turnings["home"], 300.0)
	for i in 20:                         # the van is there first, well away from him
		await pt.get_tree().physics_frame
		_van_at(2.2, 0.0)
	car.spite = null
	car.wreck = TrafficCar.Wreck.NONE
	car._dead = false
	car.mind = mind as TrafficCar.Mind
	car.set_temper(TrafficCar.Temper.NORMAL)
	car.enter_lane(262.0, -1, y.traffic.turnings["home"], y.traffic.turnings["mill"])
	car.speed = 8.0
	car.cruise = 8.0
	CarBubble.hush(car)
	got = {"hit": false, "off": 0.0, "top": 0.0, "least": 99.0}
	s = 212.0
	var side := 2.2
	var v := 9.0
	var free := false                    # let go: only its speed carries it on
	var shots := 0
	var after := 0.0
	pt.log_line("--- %s" % k)
	for i in 60 * 14:
		await pt.get_tree().physics_frame
		var gap := car._along_to(van) - car.body_half - TrafficCar.VAN_HALF
		var closing := car.speed + v
		if moves_over and gap / closing < 2.2:
			side = move_toward(side, OWN, 3.0 / 60.0)
		if stops_at > 0.0 and gap < 30.0:
			v = move_toward(v, 0.0, 7.0 / 60.0)
		if car.wreck != TrafficCar.Wreck.NONE or car._touch_t > 0.0:
			if not got["hit"]:
				got["hit"] = true
				pt.log_line("  met: gap %.1f, he did %.1f m/s, van %.1f, dodge %.2f" % [gap, got["last_v"], v, car._dodge])
				await pt.shot("t1_headon_%s_hit" % k)
		got["last_v"] = car.speed
		if mind == M.AGGRESSIVE and not moves_over and gap < 12.0:
			free = true
		if not free:
			s += v / 60.0 / Route.SAMPLE_SPACING
			_van_at(side, v)
		elif not got["hit"]:
			var on := y.lane.forward(int(s)) * v
			van.linear_velocity = Vector3(on.x, van.linear_velocity.y, on.z)
		if gap > -8.0:
			got["off"] = maxf(got["off"], car._dodge)
			got["top"] = maxf(got["top"], car.speed)
			if gap > 0.0 and v > 5.0:
				got["least"] = minf(got["least"], car.speed)
		if (shots == 0 and gap < 22.0) or (shots == 1 and gap < 7.0):
			shots += 1
			await pt.shot("t1_headon_%s_%d" % [k, shots])
		if i % 20 == 0 and gap > -30.0:
			pt.log_line("  %.1f s: gap %.1f, he %.1f m/s, %.2f m off (goal %.1f), lead %s, reply %s, '%s'" % [i / 60.0, gap, car.speed, car._dodge, car._goal,
				car._lead != null, car.reply != null, CarBubble.read(car)])
			if car._turn >= 0.0 or not car._pass.is_empty() or car.mood != null:
				pt.log_line("      turn %.1f at %.0f of %.0f, pass %s, mood %s" % [car._turn, car.progress, car._turn_at, car._pass, car.mood])
		if gap < -8.0 or got["hit"] or v < 0.1:
			after += 1.0 / 60.0
			if after > (2.0 if got["hit"] or v < 0.1 else 5.0):
				break


func _van_at(side: float, v: float) -> void:
	var a := int(s)
	var f := s - float(a)
	var on := y.lane.point(a).lerp(y.lane.point(a + 1), f) + y.lane.right(a).lerp(y.lane.right(a + 1), f) * side
	var dir := y.lane.forward(a).lerp(y.lane.forward(a + 1), f).normalized()
	van.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), on + Vector3.UP * 0.6)
	van.linear_velocity = dir * v
	van.angular_velocity = Vector3.ZERO
