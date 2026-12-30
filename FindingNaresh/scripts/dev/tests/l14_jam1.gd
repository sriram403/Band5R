extends RefCounted
## List 14, the first jam, played in the traffic gym (GYM=traffic_yard):
##   CALL    nobody calls and no goal before P1 is at the road; then the call, then the goal
##   WORDS   the white car, the black car, the truck: what the user asked them to say
##   ORDER   A: hatch back, all pass, the queue follows, the truck waits for his sign and goes on it
##           B: the truck first, then the hatch: solved as well
## L14_ONLY=A, B or C runs one part (CALL and WORDS go with A).
##           C: nobody waves the truck: he goes by himself in the end, nobody is locked in

var pt: PlayTest
var y: TrafficYard
var j: KnotGate


func _before(c: KnotPuzzle.Piece) -> void:
	var p := pt.p1()
	await pt.place_player(p, c._pos + c._heading * (c.body_half + 1.5) + c._heading.cross(Vector3.UP) * 0.7 + Vector3.UP * 0.3, 0.0)
	await pt.look_at_point(p, c._pos + c._heading * c.body_half * 0.7 + Vector3.UP * 1.1)
	await pt.wait(0.5)


func _sign(up: bool) -> void:
	pt.key(KEY_E, true)
	await pt.wait(0.4)
	pt.mouse(Vector2(0, -90 if up else 90))
	await pt.wait(0.3)
	pt.key(KEY_E, false)
	await pt.wait(0.3)


func _aside() -> void:
	await pt.place_player(pt.p1(), j.spot(KnotGate.GATE_X + 2.5, -6.2) + Vector3.UP * 1.0, 0.0)
	await pt.look_at_point(pt.p1(), j.truck()._pos + Vector3.UP * 1.4)


func _up() -> void:
	y.gate()
	j = y._puzzles["gate"] as KnotGate
	await pt.wait(0.8)
	pt.camper().set_parking_brake(true)
	if pt.p1().seat != null:
		pt.p1().exit_vehicle()
	await pt.wait(0.4)


func _gone(cs: Array, secs: float) -> bool:
	return await pt.until(func() -> bool: return cs.all(func(c: KnotPuzzle.Piece) -> bool: return not c.knot), secs)


func _state() -> String:
	return str(j.cars.filter(func(c: KnotPuzzle.Piece) -> bool: return c.knot).map(func(c: KnotPuzzle.Piece) -> String: return "%s at %d order %d stray %s, before him %s" % [c.who, c.at, c.order, c.strayed, j._in_his_way(c)]))


func run(t: PlayTest) -> void:
	pt = t
	y = pt.boot.world.get_node("TrafficYard") as TrafficYard
	var only := OS.get_environment("L14_ONLY")
	if only in ["", "A"]:
		await _part_a()
	if only in ["", "B"]:
		await _part_b()
	if only in ["", "C"]:
		await _part_c()


func _part_a() -> void:
	var p := pt.p1()
	await _up()
	# back in the drive, out of the call's reach
	await pt.place_player(p, j.spot(KnotGate.GATE_X, -22.0) + Vector3.UP * 0.8, 0.0)
	j.start_now()
	await pt.wait(3.0)
	var goal: Control = pt.boot.huds[0].get_node_or_null("JamGoal")
	pt.check(j.told.is_empty() and (goal == null or not goal.visible), "22 m up the drive: nobody calls, no goal (%s)" % [j.told])
	await pt.place_player(p, j.spot(KnotGate.GATE_X + 0.5, -6.2) + Vector3.UP * 1.0, 0.0)
	await pt.look_at_point(p, j.hatch()._pos + Vector3.UP)
	var called := await pt.until(func() -> bool: return "1 ask on foot" in j.told or "1 ask" in j.told, 2.0)
	goal = pt.boot.huds[0].get_node_or_null("JamGoal")
	pt.check(called and (goal == null or not goal.visible), "at the road he calls at once, the goal not yet: '%s'" % CarBubble.read(j.hatch()))
	await pt.until(func() -> bool: return (pt.boot.huds[0].get_node_or_null("JamGoal") as Control) != null and (pt.boot.huds[0].get_node("JamGoal") as Control).visible, 6.0)
	goal = pt.boot.huds[0].get_node_or_null("JamGoal")
	pt.check(goal != null and goal.visible, "then the goal")
	await pt.shot("l14_jam1_1_call")
	var h := j.hatch()
	var e := j.estate()
	var k := j.truck()
	pt.check(JunctionJam.looks(e) == "the black car" and JunctionJam.looks(h) == "the white car" and JunctionJam.looks(k) == "the truck", "names: %s, %s, %s" % [JunctionJam.looks(h), JunctionJam.looks(e), JunctionJam.looks(k)])
	await pt.place_player(p, k._pos + k._heading.cross(Vector3.UP) * 6.5 + k._heading * 4.0 + Vector3.UP * 0.5, 0.0)
	await pt.look_at_point(p, k._pos + Vector3.UP * 1.4)
	await pt.wait(0.4)
	await pt.shot("l14_jam1_2_truck")
	pt.check(await pt.until(func() -> bool: return "2 again" in j.told, 25.0), "the black car: '%s'" % CarBubble.read(e))
	await pt.wait(5.5)
	await _before(h)
	pt.check(await pt.until(func() -> bool: return "1 front" in j.told, 8.0) and "anything behind my car" in str(KnotGate.HATCH["front"]), "the white car asks whether anything is behind him")

	# A: hatch back, the rest by themselves, the truck on his sign
	await _sign(true)
	pt.check(h.order == JunctionJam.BACK, "waved back, he backs up")
	await _aside()
	pt.check(await _gone([e, h], 60.0), "the black and the white car get away %s" % _state())
	pt.check(await _gone([j.cars[3], j.cars[4]], 40.0), "those queued behind follow %s" % _state())
	await pt.until(func() -> bool: return "3 ask" in j.told, 6.0)      # he calls once the others are gone, not in the same tick
	pt.check(k.knot and k.order == JunctionJam.NONE and "3 ask" in j.told, "the truck still waits and has asked: %s" % [j.told.slice(-2)])
	await pt.place_player(p, j.spot(-3.0, -3.6) + Vector3.UP * 0.5, 0.0)
	await pt.look_at_point(p, k._pos + Vector3.UP * 1.3)
	await pt.wait(0.4)
	await pt.shot("l14_jam1_3_waits")
	await _before(k)
	pt.check(p.prompt_text.contains("ignal"), "before the truck: '%s'" % p.prompt_text)
	await _sign(true)
	pt.check(k.order == JunctionJam.NONE and "3 back" in j.told, "backwards he refuses and says why: '%s'" % CarBubble.read(k))
	await _before(k)
	await _sign(false)
	pt.check(k.order == JunctionJam.ON, "waved on he goes: '%s'" % CarBubble.read(k))
	await _aside()
	pt.check(await _gone([k], 25.0) and not j.on, "the truck is away and the road is free %s" % _state())


func _part_b() -> void:
	await _up()
	var h := j.hatch()
	var k := j.truck()
	await _before(k)
	await _sign(false)
	pt.check(k.order == JunctionJam.ON, "B: the truck first, on one sign")
	await _aside()
	pt.check(await _gone([k], 25.0), "B: he gets away while the two still stand there %s" % _state())
	await _before(h)
	await _sign(true)
	await _aside()
	pt.check(await pt.until(func() -> bool: return not j.on, 80.0), "B: then the white car back, and all get away %s" % _state())


func _part_c() -> void:
	await _up()
	var h := j.hatch()
	await _before(h)
	await _sign(true)
	await _aside()
	pt.check(await pt.until(func() -> bool: return not j.on, 120.0), "C: the truck left alone goes in the end %s" % _state())
