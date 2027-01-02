extends "res://scripts/dev/tests/t1_road.gd"
## The round of 2027-01-02, points 1 to 3 (GYM=traffic_yard; R2_ONLY=PAST,GATE,LATE,BESIDE,AHEAD,PUZZLE,CARD runs some):
##   PAST    a driver who told the van to go past says thanks or bye when it does, never that it is too fast
##   GATE    the van behind the white car of the first jam: "Your van's behind me", no "Backing up"; moved, he backs by himself
##   LATE    the van put behind him while he backs; BESIDE: at his side; AHEAD: before the one who could drive on
##   PUZZLE  the same in another jam
##   CARD    drawn are only the signs that work, and each of them does something

const ON := JunctionJam.ON
const BACK := JunctionJam.BACK
const NONE := JunctionJam.NONE

var g: KnotGate


func run(p_: PlayTest) -> void:
	pt = p_
	y = pt.boot.world.get_node("TrafficYard") as TrafficYard
	talk = y.traffic.get_node("RoadTalk") as RoadTalk
	pt._ts_set(1.0)
	seed(5)
	y.names_on = false
	RoadTalk.luck = 0.0
	_away()
	car = y.traffic.entries[1]["car"]
	van = pt.camper()
	var only := OS.get_environment("R2_ONLY")
	var want := func(k: String) -> bool: return only == "" or k in only.split(",")
	if want.call("PAST"):
		await pt.place_player(pt.p2(), y.lane.point(200) - y.lane.right(200) * 30.0 + Vector3.UP * 0.4, 0.0)
		await pt.seat_p1_driver()
		for mind: int in [M.PASSIVE, M.CARELESS, M.ARROGANT]:
			await _invited(mind)
		pt.p1().exit_vehicle()
		await pt.wait(0.5)
	if want.call("CARD"):
		await _card()
	if want.call("GATE"):
		await _gate()
	if want.call("LATE"):
		await _late()
	if want.call("BESIDE"):
		await _beside()
	if want.call("AHEAD"):
		await _ahead()
	if want.call("PUZZLE"):
		await _puzzle()


func _invited(mind: int) -> void:
	await _far()                         # the last part left the van ahead: set behind him it would read as if he had overtaken it
	await _road(190.0, 1, mind, 8.0, 8.0)
	for t: String in RoadWords.LINES["close_behind"][mind]:
		if not "go past" in t:
			RoadWords._spoken.append(t)        # only the invitation is left
	await _drive(190.0 - (car.body_half + TrafficCar.VAN_HALF + 3.0) / Route.SAMPLE_SPACING, 7.8, 7.0, LANE, 1, "close_behind")
	pt.check("go past" in String(heard.get("close_behind", "")).to_lower(), "%d: he tells them to go past: %s" % [mind, heard])
	await _drive(s, 19.0, 4.0, -LANE, 1, "let_past")
	await pt.shot("r2_words_past_%d" % mind)
	pt.check(heard.has("let_past") and not heard.has("speeding") and not heard.has("overtaken"), "%d: past him far too fast: thanks or bye, no complaint: %s" % [mind, heard])


# --- the van and the jams

func _put(at: Vector3, to: Vector3) -> void:
	to.y = 0.0
	van.global_transform = Transform3D(Basis.looking_at(to.normalized(), Vector3.UP), at - to.normalized() * TrafficCar.VAN_MID + Vector3.UP * up)
	van.linear_velocity = Vector3.ZERO
	van.angular_velocity = Vector3.ZERO
	van.reset_physics_interpolation()
	van.set_parking_brake(true)
	await pt.wait(0.8)


func _far() -> void:
	await _put(y.lane.point(60) + y.lane.right(60) * LANE, y.lane.forward(60))


func _before(c: TrafficCar) -> void:
	await pt.place_player(pt.p1(), c._pos + c._heading * (c.body_half + 1.5) + c._heading.cross(Vector3.UP) * 0.7 + Vector3.UP * 0.3, 0.0)
	await pt.look_at_point(pt.p1(), c._pos + c._heading * c.body_half * 0.7 + Vector3.UP * 1.1)
	await pt.wait(0.5)


func _sign(way: Vector2) -> void:
	pt.key(KEY_E, true)
	await pt.wait(0.4)
	pt.mouse(way * 90.0)
	await pt.wait(0.3)
	pt.key(KEY_E, false)
	await pt.wait(0.3)


func _gate_up() -> void:
	y.gate()
	g = y._puzzles["gate"] as KnotGate
	await pt.wait(0.8)
	if pt.p1().seat != null:
		pt.p1().exit_vehicle()
	await pt.wait(0.4)
	await _far()
	g.start_now()
	await pt.wait(0.5)


func _stuck_by_van(c: JunctionJam.Car, where: String, line: String) -> void:
	var at := c._line_s
	await _sign(Vector2.UP)
	pt.check(line in CarBubble.read(c).to_lower() and c.order == NONE and absf(c._line_s - at) < 0.05, "%s: he says it is the van and stays: '%s', order %d, %.2f m" % [where, CarBubble.read(c), c.order, c._line_s - at])


func _gate() -> void:
	await _gate_up()
	var h := g.hatch()
	var b := g._box(h, h.stands[h.tuck] - 1.0)
	await _put(Vector3((b[0] as Vector2).x, h._pos.y, (b[0] as Vector2).y), h._heading)
	await _before(h)
	await pt.wait(5.0)
	await _stuck_by_van(h, "GATE", "your van's behind me. can you move it?")
	var card: Control = pt.boot.huds[0].wave_card
	pt.check(card.visible and card.shown.keys().filter(func(k: String) -> bool: return card.shown[k]).all(func(k: String) -> bool: return k in ["on", "back"]) and card.shown["back"], "GATE: the card has only Back and Come on: %s" % card.shown)
	pt.check(not card.can["back"] and not card.can["on"], "GATE: neither is lit, neither works now: %s" % card.can)
	await pt.shot("r2_words_gate")
	g.told.clear()
	await pt.wait(13.0)
	pt.check("1 van_behind" in g.told and not "1 again" in g.told and not "1 back" in g.told, "GATE: he asks for that again and for nothing else: %s" % [g.told])
	g.told.clear()
	await _far()
	pt.check(await pt.until(func() -> bool: return h.order == BACK and h.speed > 0.2, 3.0), "GATE: the van gone, he backs up unasked: '%s'" % CarBubble.read(h))
	pt.check("1 back" in g.told, "GATE: and says so: %s" % [g.told])
	await pt.shot("r2_words_gate_backs")
	await pt.place_player(pt.p1(), g.spot(KnotGate.GATE_X + 2.5, -6.2) + Vector3.UP, 0.0)
	pt.check(await pt.until(func() -> bool: return not h.strayed, 15.0), "GATE: into his own lane")
	pt.check(await pt.until(func() -> bool: return not g.on, 60.0), "GATE: and everybody gets away")


func _late() -> void:
	await _gate_up()
	var h := g.hatch()
	await _before(h)
	await _sign(Vector2.UP)
	pt.check(h.order == BACK, "LATE: nothing there, he backs up: '%s'" % CarBubble.read(h))
	var b := g._box(h, h.stands[h.tuck] - 1.5)
	await _put(Vector3((b[0] as Vector2).x, h._pos.y, (b[0] as Vector2).y), h._heading)
	pt.check(await pt.until(func() -> bool: return h.van_waits, 12.0) and "your van's" in CarBubble.read(h).to_lower(), "LATE: the van comes behind him: '%s'" % CarBubble.read(h))
	pt.check(JunctionJam.gap_of(JunctionJam.box_of(h), JunctionJam.box_of(van)) > 0.0, "LATE: he did not hit it")
	await _far()
	pt.check(await pt.until(func() -> bool: return not h.strayed, 15.0), "LATE: gone again, he goes on back")


func _beside() -> void:
	await _gate_up()
	var h := g.hatch()
	# along his rear half, where he swings through
	var found := false
	var side := h._heading.cross(Vector3.UP)
	for out: float in [2.2, -2.2, 2.4, -2.4, 2.7, -2.7]:
		for back: float in [1.0, 2.0, 0.0]:
			await _put(h._pos + side * out - h._heading * back, h._heading)
			if JunctionJam.gap_of(JunctionJam.box_of(h), JunctionJam.box_of(van)) > 0.05 and g._van_shuts(h, g._back_goal(h)) and g._van_where(h) == "van_beside":
				found = true
				break
		if found:
			break
	pt.check(found, "BESIDE: a place at his side that shuts him in")
	await _before(h)
	await pt.wait(5.0)
	await _stuck_by_van(h, "BESIDE", "can you move it?")
	await pt.shot("r2_words_beside")
	await _far()
	pt.check(await pt.until(func() -> bool: return h.order == BACK and h.speed > 0.2, 3.0), "BESIDE: gone, he backs up")


func _ahead() -> void:
	await _gate_up()
	var e := g.estate()
	var h := g.hatch()
	await _before(h)
	await _sign(Vector2.UP)
	var room := func() -> Array: return g._box(e, e._line_s + e.body_half + TrafficCar.VAN_HALF + 1.5)
	await pt.until(func() -> bool:
		var a: Array = room.call()
		a[2] = TrafficCar.VAN_HALF
		a[3] = 1.12
		return JunctionJam.gap_of(a, JunctionJam.box_of(h)) > 0.3, 15.0)
	pt.check(e.knot, "AHEAD: the black car is still there")
	if e.knot:
		var b: Array = room.call()
		await _put(Vector3((b[0] as Vector2).x, e._pos.y, (b[0] as Vector2).y), e._heading)
		await pt.place_player(pt.p1(), e._pos + e._heading * (e.body_half + 1.0) + e._heading.cross(Vector3.UP) * 0.5 + Vector3.UP * 0.3, 0.0)
		await pt.look_at_point(pt.p1(), e._pos + e._heading * e.body_half * 0.7 + Vector3.UP * 1.1)
		await pt.until(func() -> bool: return not h.strayed and e.speed < 0.05, 15.0)
		await _sign(Vector2.DOWN)
		pt.check("your van's in" in CarBubble.read(e).to_lower() and e.speed < 0.05, "AHEAD: the van before the black car: '%s' order %d" % [CarBubble.read(e), e.order])
		await _far()
		await pt.place_player(pt.p1(), g.spot(KnotGate.GATE_X + 2.5, -6.2) + Vector3.UP, 0.0)      # out of his way
	pt.check(await pt.until(func() -> bool: return not e.knot, 20.0), "AHEAD: free, he drives on")


func _puzzle() -> void:
	y.junction("second", 0)
	var j: KnotPuzzle = y._puzzles["second 0"]
	await pt.wait(0.8)
	await _far()
	j.start_now()
	await pt.wait(1.0)
	var c: KnotPuzzle.Piece
	for k: KnotPuzzle.Piece in j.cars:
		if c == null and not k.tail and j.will(k, BACK) and j._can_back(k):
			c = k
	if not c:
		pt.check(false, "PUZZLE: nobody here can back up")
		return
	var b := j._box(c, c._line_s - c.body_half * 2.0 - 0.9)
	await _put(Vector3((b[0] as Vector2).x, c._pos.y, (b[0] as Vector2).y), c._heading)
	pt.check(j._van_shuts(c, j._back_goal(c)) and not j.works(c, BACK), "PUZZLE: %s is shut in by the van" % c.who)
	var at := c._line_s
	j._wave(pt.p1(), c, BACK)
	await pt.place_player(pt.p1(), c._pos + c._heading * (c.body_half + 1.5) + c._heading.cross(Vector3.UP) * 2.0 + Vector3.UP * 0.3, 0.0)
	j._wave(pt.p1(), c, BACK)
	await pt.wait(0.3)
	pt.check("van" in CarBubble.read(c).to_lower() and c.order == NONE and absf(c._line_s - at) < 0.05, "PUZZLE: '%s', order %d" % [CarBubble.read(c), c.order])
	await _far()
	pt.check(await pt.until(func() -> bool: return c._line_s < at - 1.0, 8.0), "PUZZLE: gone, he backs up by himself (%.1f m)" % (c._line_s - at))
	j.put_off()


# --- the card

func _stand(at: float) -> void:
	await pt.wait(0.3)
	car.mind = M.PASSIVE
	car.spite = null
	car.enter_lane(at, 1, y.traffic.turnings["home"], y.traffic.turnings["mill"])
	car.speed = 0.0
	car._touch_t = 5.0
	await pt.wait(0.2)                   # it stands there from the next tick on
	await _before(car)
	car._touch_t = 30.0
	await pt.wait(0.6)


func _card() -> void:
	var card: Control = pt.boot.huds[0].wave_card
	var moves := {"back": Vector2.UP, "on": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT, "uleft": Vector2(-0.8, -0.8), "uright": Vector2(0.8, -0.8)}
	await _far()
	await _stand(205.0)
	var some: Array = card.shown.keys().filter(func(k: String) -> bool: return card.shown[k])
	pt.check(card.visible and some.size() > 0, "CARD: an open road: %s" % [some])
	await pt.shot("r2_words_card_open")
	for k: String in some:
		await _stand(205.0)
		if not card.shown[k]:
			pt.log_line("%s is not offered this time" % k)
			continue
		var from := car._pos
		await _sign(moves[k])
		var did := await pt.until(func() -> bool: return car._pos.distance_to(from) > 0.3, 8.0)
		pt.check(did, "CARD: %s does something: '%s', %.1f m" % [k, CarBubble.read(car), car._pos.distance_to(from)])
		car.put_away(y.traffic.turnings["home"], 300.0)
	# the van right behind him
	await _stand(205.0)
	await _put(car._pos - car._heading * (car.body_half + TrafficCar.VAN_HALF + 0.5), car._heading)
	await pt.wait(0.8)
	pt.check(card.visible and not card.shown["back"], "CARD: the van behind him: no Back: %s" % card.shown)
	await pt.shot("r2_words_card_van")
	await _sign(Vector2.UP)
	pt.log_line("waved back all the same: '%s'" % CarBubble.read(car))
	pt.check("van" in CarBubble.read(car).to_lower(), "CARD: waved back all the same he says why: '%s'" % CarBubble.read(car))
	var t0 := Time.get_ticks_usec()
	for k in 8:
		car._state_ms = -1000
		car.wave_state(pt.p1())
	pt.log_line("one look at the signs: %.2f ms" % ((Time.get_ticks_usec() - t0) / 8000.0))
	_away()
