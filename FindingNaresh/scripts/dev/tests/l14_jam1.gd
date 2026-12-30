extends RefCounted
## The first jam, played in the traffic gym (GYM=traffic_yard):
##   CALL    nobody calls and no goal before P1 is at the road; then the call, then the goal
##   WHY     the truck is plainly stuck: the white car's nose is before its front corner, no crooked load, it never asks to be
##           waved on; near it, at its door or on a sign the driver says that the white car has to go back
##   ORDER   A: one sign, the white car backs, the truck goes by himself at once, everybody follows, nobody touches anybody
##           B: the black car back instead: solved as well
## L14_ONLY=A or B runs one part (CALL and WHY go with A).
## Changed for List 15, 7 (the user, 2026-12-30: "it has no reason ... remove the load and the asking"): it expected the
## truck to call for a sign and to wait for it, and a run in which he went alone after 30 s.

var pt: PlayTest
var y: TrafficYard
var j: KnotGate
var least := INF
var who := ""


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
	await pt.obs_shot("l14_jam1_2_above", j.spot(-2.0, -15.0) + Vector3.UP * 11.0, j.spot(-9.0, 0.0))
	# why the truck stands there
	var ahead := JunctionJam.box_of(k)
	ahead[0] += (ahead[1] as Vector2) * 1.5
	pt.check(JunctionJam.gap_of(JunctionJam.box_of(k), JunctionJam.box_of(h)) > 0.1 and JunctionJam.gap_of(ahead, JunctionJam.box_of(h)) < 0.0, "the white car's nose stands right before the truck (%.2f m between them, 1.5 m on: %.2f)" % [JunctionJam.gap_of(JunctionJam.box_of(k), JunctionJam.box_of(h)), JunctionJam.gap_of(ahead, JunctionJam.box_of(h))])
	pt.check(JunctionJam.gap_of(JunctionJam.box_of(h), JunctionJam.box_of(e)) < 2.5, "and the black car right before the white one (%.2f m)" % JunctionJam.gap_of(JunctionJam.box_of(h), JunctionJam.box_of(e)))
	await pt.wait(3.0)
	await pt.place_player(p, k._pos - k._heading.cross(Vector3.UP) * (k.half_width + 1.6) + k._heading * 2.0 + Vector3.UP * 0.5, 0.0)
	await pt.look_at_point(p, h._pos + h._heading * 1.5 + Vector3.UP * 1.0)
	pt.check(await pt.until(func() -> bool: return "3 near" in j.told, 6.0), "near the truck: '%s'" % CarBubble.read(k))
	await pt.shot("l14_jam1_2_truck")
	await _before(k)
	await _sign(false)
	# before the truck stands the white car's nose, so the sign may be read by him: either one says why he can't
	pt.check(k.order == JunctionJam.NONE and h.order == JunctionJam.NONE and ("3 on" in j.told or "1 on" in j.told), "waved on nobody can, and they say why: %s" % [j.told])
	pt.check(await pt.until(func() -> bool: return "2 again" in j.told, 25.0), "the black car: '%s'" % CarBubble.read(e))
	await pt.wait(5.5)
	await _before(h)
	pt.check(await pt.until(func() -> bool: return "1 front" in j.told, 8.0) and "anything behind my car" in str(KnotGate.HATCH["front"]), "the white car asks whether anything is behind him")

	# A: hatch back, the rest by themselves
	_watch()
	var signs := j.signs
	await _sign(true)
	pt.check(h.order == JunctionJam.BACK, "waved back, he backs up")
	await _aside()
	pt.check(await pt.until(func() -> bool: return h.order == JunctionJam.NONE and h.speed < 0.05, 15.0), "he is back behind the truck")
	pt.check(await pt.until(func() -> bool: return k.speed > 0.1, 2.5), "within 2.5 s the truck sets off by himself: '%s' %s" % [CarBubble.read(k), _state()])
	await pt.shot("l14_jam1_3_truck_goes")
	pt.check(await _gone(j.cars, 60.0) and not j.on and j.signs == signs + 1, "all away on one sign %s" % _state())
	pt.check(j.turning.moving == null and j.turning.leaving == null, "the side road is free again")
	pt.check(not j.told.any(func(w: String) -> bool: return w in ["3 ask", "3 again", "3 alone"]), "the truck never asked: %s" % [j.told])
	_touched()


## The smallest gap between any two of them, every tick from here on.
func _watch() -> void:
	least = INF
	if not pt.get_tree().physics_frame.is_connected(_gaps):
		pt.get_tree().physics_frame.connect(_gaps)


func _gaps() -> void:
	for a in j.cars.size():
		for b in range(a + 1, j.cars.size()):
			var c := j.cars[a]
			var o := j.cars[b]
			if c.active and o.active and c.visible and o.visible:
				var g := JunctionJam.gap_of(JunctionJam.box_of(c), JunctionJam.box_of(o))
				if g < least:
					least = g
					who = "%s and %s, %.1f m along" % [c.who, o.who, (c._pos - j.gate()).dot((j.spot(5.0, 0.0) - j.spot(0.0, 0.0)).normalized())]


func _touched() -> void:
	pt.get_tree().physics_frame.disconnect(_gaps)
	pt.check(least > 0.0, "nobody drives through anybody: %.2f m at the nearest (%s)" % [least, who])


func _part_b() -> void:
	await _up()
	var e := j.estate()
	await _before(e)
	_watch()
	await _sign(true)
	pt.check(e.order == JunctionJam.BACK, "B: the black car backs up instead")
	await _aside()
	pt.check(await pt.until(func() -> bool: return not j.on, 80.0), "B: and all get away %s" % _state())
	_touched()
