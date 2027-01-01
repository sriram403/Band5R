extends RefCounted
## List 13, points 11 to 17: the jams P1 meets alone, in the game itself.
##   PLACE   two and no other before P2 is met: by P1's drive and past the station; an old save past the station gets none at home
##   HOME    the one before P1's gate, by a scripted newcomer who does every wrong thing first; also in the traffic gym
##   SECOND  the one after the station: the last one in the row first; also in the gym
##   SAYS    every easy one: who refuses names only the one he sees (List 14, 40), the one in the wrong lane goes back into his
##           own; nobody pushy or arrogant stands in a wrong lane
##   PHONE   the lit phone, what the others say, knock and horn
## L13_ONLY picks one. GYM=traffic_yard: HOME and SECOND there.

const Ways := preload("res://scripts/dev/tests/t1_three.gd")
const Bubble := preload("res://scripts/dev/tests/t1_bubble.gd")
var pt: PlayTest
var tr: Traffic
var ev: KnotEvents
var st: Story
var y: TrafficYard
var gym := false


func _van(i: float, speed := 0.0) -> void:
	var lane: Route = (tr.turnings["home"] as Turning).road
	var c := pt.camper()
	var f := lane.forward(int(i))
	c.freeze = false
	c.global_transform = Transform3D(Basis.looking_at(Vector3(f.x, 0, f.z), Vector3.UP), lane.point(int(i)) - lane.right(int(i)) * 2.4 + Vector3.UP * 0.8)
	c.linear_velocity = f * speed
	c.angular_velocity = Vector3.ZERO
	c.set_parking_brake(speed == 0.0)
	c.snap_visuals()
	c.reset_physics_interpolation()


func _says(j: KnotPuzzle) -> Dictionary:
	var d := {}
	for c: KnotPuzzle.Piece in j.cars:
		if CarBubble.read(c) != "":
			d[c] = CarBubble.read(c)
	return d


func _names() -> Array:
	return ev.standing.map(func(j: KnotPuzzle) -> String: return j.turning.key)


func _wipe() -> void:
	for j: KnotPuzzle in ev.standing + ev._old:
		tr.drop_jam(j)
	ev.standing.clear()
	ev._old.clear()
	ev._of.clear()
	ev.now = null


## How everybody stands, for a fault.
func _dump(j: KnotPuzzle) -> void:
	for c: KnotPuzzle.Piece in j.cars:
		if c.knot:
			var w := j._in_his_way(c)
			pt.log_line("  %s %s mind %d at %d/%d order %d speed %.2f clear %.1f gap %.2f stray %s, in his way: %s, free ahead %s, follows %s" % [c.who, c.kind, c.mind, c.at, c.out_no, c.order, c.speed, c.clear_t, c.gap_m, c.strayed, w, j._open(c, c.at + 1), j._may_follow(c)])
	pt.log_line("  van %.1f m off, P1 %.1f m" % [pt.camper().global_position.distance_to(j.spot(0, 0)), pt.p1().global_position.distance_to(j.spot(0, 0))])


func _place() -> void:
	tr.flow = true
	st.opening_mode = true
	st.opening_steps = [1, 1]
	for k: String in ["knot_seen", "knot_drive", "knot_fields", "knot_birch", "knot_gate", "windmill_power"]:
		st.flags.erase(k)
	await pt.seat_p1_driver()
	await pt.place_player(pt.p2(), pt.boot.builder.poi["p2_home"] + Vector3(3, 1.0, 3), 0.0)
	# the van where a new game has it: in P1's drive
	var road: Route = (tr.turnings["home"] as Turning).road
	pt.log_line("the van starts %.1f m from where the first jam comes" % pt.camper().global_position.distance_to(road.point(KnotEvents.HOME_AT)))
	ev._deal_all()
	for at: String in KnotEvents.MAY:     # the worst dice
		ev._due[at] = true
	ev._on_t = 0.0
	ev.on = true
	for k in 10:
		await pt.wait(0.3)
		pt.log_line("%.1f s: %s, %s" % [ev._on_t, _names(), ev.why])
	await pt.wait(2.0)
	var up := _names()
	up.sort()
	pt.log_line("why none: %s" % ev.why)
	if ev.standing_at("drive") == null or ev.standing_at("fields") == null:
		pt.check(false, "two jams stand on P1's way, and no other (%s)" % [up])
		ev.on = false
		_wipe()
		return
	pt.check(up == ["drive", "fields"], "a new game: two jams stand on P1's way and no other (%s)" % [up])
	pt.check(ev.standing_at("fields") != null and ev.standing_at("fields").cars.all(func(c: KnotPuzzle.Piece) -> bool: return c.mind != TrafficCar.Mind.CARELESS or c.tail), "nobody on his phone at the second one")
	for k in 12:
		pt.check(not KnotEvents._phones("easy", ev.draw("easy", true, true)), "drawn for P1 alone: nobody on his phone")
	for at: String in ["drive", "fields"]:
		var j := ev.standing_at(at)
		j.moved = 1
		for c in j.cars:
			j._store(c)
		j.on = false
		await pt.wait(1.0)
	await pt.wait(12.0)
	up = _names().filter(func(k: String) -> bool: return tr.turnings[k].i < (tr.turnings["p2"] as Turning).i)
	pt.check(st.flags.has("knot_drive") and st.flags.has("knot_fields") and up.is_empty(), "both solved: no more before P2 (%s)" % [up])
	_wipe()
	st.opening_steps = [2, 1]
	st.flags.erase("knot_drive")
	st.flags.erase("knot_fields")
	ev._on_t = 0.0
	await pt.wait(3.0)
	pt.check(_names() == ["fields"], "an old save, at the station already: none behind them at home (%s)" % [_names()])
	ev.on = false
	_wipe()
	await pt._l6_only([])


func _gate_up() -> KnotGate:
	var j: KnotGate
	if gym:
		j = y.gate()
		await pt.wait(0.8)
	else:
		if pt.p1().seat != null:
			pt.p1().exit_vehicle()
		j = ev.set_up("first", 0, KnotEvents.HOME, false) as KnotGate
		var x := j.from_van()
		pt.boot.dev_menu.van_to(x.origin, x.basis.get_euler().y)
		await pt.wait(0.3)
		await pt.seat_p1_driver()
	pt.camper().engine_on = true
	return j


func _heard(j: KnotGate, key: String, secs: float) -> bool:
	return await pt.until(func() -> bool: return key in j.told, secs)


## Before his bonnet, by the walk round it a player takes; the hand by keys and mouse.
func _before(c: KnotPuzzle.Piece) -> void:
	var p := pt.p1()
	await pt.place_player(p, c._pos + c._heading * (c.body_half + 1.4) + c._heading.cross(Vector3.UP) * 0.9 + Vector3.UP * 0.3, 0.0)
	await pt.look_at_point(p, c._pos + c._heading * c.body_half * 0.7 + Vector3.UP * 1.0)
	await pt.wait(0.5)


func _sign(up: bool) -> void:
	pt.key(KEY_E, true)
	await pt.wait(0.4)
	pt.mouse(Vector2(0, -90 if up else 90))
	await pt.wait(0.3)
	pt.key(KEY_E, false)
	await pt.wait(0.3)


func _free(j: KnotGate) -> void:
	var k := 0
	while j.on and k < 1100:             # List 14: the truck, not waved on, waits 30 s on a clear road before he goes alone
		await pt.wait(0.1)
		k += 1
	pt.check(not j.on, "the road is free %.0f s after the wave%s" % [float(k) * 0.1, "" if not j.on else " (left: %s)" % [j.cars.filter(func(c: KnotPuzzle.Piece) -> bool: return c.knot).map(func(c: KnotPuzzle.Piece) -> String: return "%s at %d order %d, before him %s" % [c.who, c.at, c.order, j._in_his_way(c)])]])


## Somebody who has never played: does each wrong thing first, and hears each time what to do.
func _home() -> void:
	if not gym:
		st.opening_mode = true
		st.opening_steps = [1, 1]
		for k: String in ["knot_seen", "knot_drive", "knot_fields"]:
			st.flags.erase(k)
	var p := pt.p1()
	var tag := "l13_gym" if gym else "l13_game"
	var j := await _gate_up()
	var h := j.hatch()
	var e := j.estate()
	pt.check(await _heard(j, "1 ask", 4.0) and j._near_t < 2.6, "he calls %.1f s after they see each other: '%s'" % [j._near_t, CarBubble.read(h)])
	await pt.wait(1.6)                       # List 14, 5: first he calls, the goal comes 1.2 s after (JamGoal)
	await pt.shot(tag + "_1_ask")
	var goal: Control = pt.boot.huds[0].get_node_or_null("JamGoal")
	pt.check(goal != null and goal.visible, "the goal line is up")
	pt.check(await _heard(j, "1 again", 9.0), "waiting: he asks again: '%s'" % CarBubble.read(h))
	await pt.wait(0.4)
	pt.check(h.sent_t > 0.0 and h.blocker.distance_to(j._here()) < 0.1, "and points at the place before his bonnet")
	await pt.shot(tag + "_2_wait")
	pt.check(await _heard(j, "2 again", 9.0), "then the other one says it too: '%s'" % CarBubble.read(e))
	await pt.shot(tag + "_2_wait_other")
	await pt.wait(2.3)
	await pt.tap(KEY_H)
	pt.check(await _heard(j, "1 horn", 1.5), "the horn: '%s'" % CarBubble.read(h))
	await pt.wait(2.6)
	pt.camper().set_parking_brake(false)     # straight at them
	pt.key(KEY_W, true)
	var hit := await _heard(j, "1 push", 9.0) or "2 push" in j.told
	pt.log_line("the van went to %.1f m from the middle of the lane, told: %s" % [(pt.camper().global_position - j.gate()).length(), j.told])
	await pt.shot(tag + "_3_push")
	await pt.wait(3.0)
	pt.key(KEY_W, false)
	pt.check(hit or "1 round" in j.told, "pushing or squeezing through is answered (%s)" % [j.told.slice(-2)])
	pt.check(h.at == h.begins and e.at == e.begins, "and moves nobody")
	var n := j.road_dist(pt.camper().global_position)
	pt.check(n > 1.0, "the van does not get through (%.1f m from the middle of the lane)" % n)
	pt.key(KEY_S, true)
	await pt.wait(2.0)
	pt.key(KEY_S, false)
	await pt.wait(0.2)              # in the same tick S, still down, let the handbrake off again and she rolled down the drive
	pt.camper().set_parking_brake(true)
	for i in 50:                 # nobody gets out while she rolls
		if pt.camper().linear_velocity.length() < 0.2:
			break
		await pt.wait(0.1)
	await pt.wait(0.4)
	await pt.tap(KEY_E)
	await pt.wait(0.8)
	pt.check(p.seat == null, "out of the van (%.2f m/s, looks at '%s', thinks '%s')" % [pt.camper().linear_velocity.length(), p.cab_hover, p.thought])
	var r := h._heading.cross(Vector3.UP)
	await pt.place_player(p, h._pos + r * (h.half_width + 0.9) + h._heading * 0.2 + Vector3.UP * 0.3, 0.0)
	await pt.look_at_point(p, h.man.global_position)
	await pt.wait(0.5)
	pt.check(p.prompt_text.contains("Knock"), "at his door: '%s'" % p.prompt_text)
	await pt.shot(tag + "_4_door")
	await pt.tap(KEY_E)
	pt.check(await _heard(j, "1 knock", 1.0), "knocking: '%s'" % CarBubble.read(h))
	await pt.wait(2.0)
	await _before(h)
	pt.check(p.prompt_text.contains("ignal"), "before his bonnet: '%s'" % p.prompt_text)
	pt.check(await _heard(j, "1 front", 4.0) and h.man.poised, "he sees you: '%s'" % CarBubble.read(h))
	await pt.shot(tag + "_5_front")
	await _sign(false)
	pt.check("1 on" in j.told and h.order == JunctionJam.NONE and h.sent == e, "waved the wrong way: '%s', points at the other one" % CarBubble.read(h))
	await pt.shot(tag + "_6_wrong")
	await pt.wait(1.5)
	await _before(h)
	var signs := j.signs
	await _sign(true)
	pt.check(j.signs == signs + 1 and h.order == JunctionJam.BACK, "one wave and he backs up: '%s'" % CarBubble.read(h))
	await pt.wait(0.5)
	await pt.shot(tag + "_7_backs")
	# still standing where they waved, in the estate's way: he waits, and says so
	# (his words are gone sooner since 2027-01-01, before the other one is all the way back: heard from the wave on)
	var said := ""
	for k in 90:
		await pt.wait(0.1)
		if CarBubble.read(e) != "":
			said = CarBubble.read(e)
		if said != "" and h.order == JunctionJam.NONE:
			break
	pt.check(said != "" and p.knocked_t <= 0.0, "standing in the estate's way: '%s'" % said)
	await pt.look_at_point(p, e.man.global_position)
	await pt.wait(1.2)
	await pt.shot(tag + "_8_in_the_way")
	await pt.place_player(p, j.spot(KnotGate.GATE_X + 2.5, -6.2) + Vector3.UP * 1.0, 0.0)
	await pt.look_at_point(p, j.spot(KnotGate.GATE_X - 3.0, 0.0) + Vector3.UP)
	await pt.wait(2.5)
	await pt.shot(tag + "_9_passes")
	await _free(j)
	pt.check(j.signs == signs + 1, "that one sign was enough")
	if not gym:
		await pt.wait(1.0)
		pt.check(st.flags.has("knot_drive"), "remembered")
	# the other way round: the estate makes the room
	j = await _gate_up()
	h = j.hatch()
	e = j.estate()
	await pt.wait(1.0)
	p.exit_vehicle()
	await pt.wait(0.5)
	await _before(e)
	await _sign(true)
	pt.check(e.order == JunctionJam.BACK, "the estate backs up as well when told: '%s'" % CarBubble.read(e))
	await pt.seat_p1_driver()
	await _free(j)
	pt.check(j.signs == 1, "that counts too, one sign")


## His words from where players are: in the van at the gate, on foot at 3, 8 and 20 m looking level, in every layout.
func _bubbles() -> void:
	var j := await _gate_up()
	j.set_physics_process(false)
	var h := j.hatch()
	var p := pt.p1()
	var was: int = pt.boot.layout
	for k in 3:
		pt.boot._set_layout(k)
		if p.seat == null:
			await pt.seat_p1_driver()
		CarBubble.hush(h)
		CarBubble.say(h, KnotGate.HATCH["ask"][0], 30.0, Vector3.ZERO, 3)
		await pt.wait(2.8)
		var name_: String = ["side", "stacked", "solo"][k]
		pt.check(Bubble.fits(Bubble.layer(pt), h), "%s, from the driver's seat: his words are in the picture (%s of %s)" % [name_, Bubble.layer(pt).plate, Bubble.layer(pt).size])
		await pt.shot("l13_bubble_%s_seat" % name_)
		p.exit_vehicle()
		await pt.wait(0.4)
		for m: float in [3.0, 8.0, 20.0]:
			var way := (h._heading.cross(Vector3.UP) * 0.8 + h._heading * 0.6).normalized() if m < 10.0 else h._heading.cross(Vector3.UP)
			for q in pt.boot.players.size():
				await pt.place_player(pt.boot.players[q], h._pos + way * (m + h.half_width) + h._heading * 1.2 * float(q) + Vector3.UP * 0.4, 0.0)
				await pt.look_at_point(pt.boot.players[q], Vector3(h._pos.x, pt.boot.players[q].head.global_position.y, h._pos.z))
			await pt.wait(0.7)
			for q in (1 if k == 2 else 2):
				var l := Bubble.layer(pt, q)
				pt.check(Bubble.fits(l, h), "%s, P%d on foot %d m off: in the picture (%s of %s, mouth at %s)" % [name_, q + 1, int(m), l.plate, l.size, l.tip])
			await pt.shot("l13_bubble_%s_%d" % [name_, int(m)])
	pt.boot._set_layout(was)
	CarBubble.hush(h)
	j.set_physics_process(true)


## After the station: the last one in the row has to go first.
func _second() -> void:
	var p := pt.p1()
	if p.seat != null:
		p.exit_vehicle()
	var j: KnotPuzzle
	if gym:
		y.junction("second", 0)
		j = tr.jam as KnotPuzzle
	else:
		_van(230.0)
		j = ev.set_up("second", 0, KnotEvents.FIRST, false)
	await pt.place_player(p, j.spot(-15.0, -5.6) + Vector3.UP * 1.5, 0.0)
	await pt.look_at_point(p, j.spot(-3.0, 1.0) + Vector3.UP)
	await pt.wait(0.8)
	var t := 0.8
	while _says(j).is_empty() and t < 6.0:
		await pt.wait(0.1)
		t += 0.1
	pt.check(t < 2.5, "second: asked for help after %.1f s: %s" % [t, _says(j).values()])
	await pt.shot("l13_second")
	await pt.wait(2.0)
	var a := j.car("1") as KnotPuzzle.Piece
	var b := j.car("2") as KnotPuzzle.Piece
	pt.check(j.first_to_go() == b, "second: the last one in the row has to go first")
	j._wave(p, a, JunctionJam.BACK)
	await pt.wait(1.4)
	pt.check(a.order == JunctionJam.NONE and JunctionJam.looks(b) in CarBubble.read(a).to_lower() and a.blocker.distance_to(JunctionJam.box_mid(b)) < 0.3, "second: the one in front says who stands behind him and points: '%s'" % CarBubble.read(a))
	await pt.shot("l13_second_points")
	pt._ts_set(3.0)
	for c: KnotPuzzle.Piece in [b, a]:
		j._wave(p, c, JunctionJam.BACK)
		var k := 0
		while (c.order != JunctionJam.NONE or c.speed > 0.05) and k < 200:
			await pt.wait(0.1)
			k += 1
		pt.check(not c.strayed, "second: %s is back in his own lane" % c.who)
	var k := 0
	while j.on and k < 600:
		await pt.wait(0.1)
		k += 1
	pt._ts_set(1.0)
	if j.on:
		_dump(j)
	pt.check(not j.on and j.signs == 3, "second: two waves and everybody gets away (%.0f s)" % (float(k) * 0.1))


func _all_easy() -> void:
	var p := pt.p1()
	if p.seat != null:
		p.exit_vehicle()
	var w := Ways.new()
	w.pt = pt
	_van(230.0)
	# backed off the end of the side road is not gone: he stands there and shuts it (three of the easy ones, Dec 29)
	for lv: String in KnotLevels.ALL:
		for n in KnotLevels.ALL[lv].size():
			pt.check(KnotLevels.ALL[lv][n]["cars"].all(func(c: Array) -> bool: return int(c[3]) >= int(c[6])), "%s %d: nobody can back further than his road goes" % [lv, n])
	pt._ts_set(3.0)
	for n in KnotLevels.ALL["easy"].size():
		var j := ev.set_up("easy", n, KnotEvents.FIRST, false)
		w.j = j
		await pt.place_player(p, j.spot(-6.0, 10.0) + Vector3.UP * 2.0, 0.0)
		await pt.wait(4.0)
		var first := j.first_to_go()
		var way: String = KnotLevels.ALL["easy"][n]["way"]
		pt.check(first != null, "easy %d: it is known who has to go first (%s, way %s)" % [n, first.who if first != null else "nobody", way])
		for c: KnotPuzzle.Piece in j.cars:
			pt.check(not c.strayed or c.mind in [TrafficCar.Mind.PASSIVE, TrafficCar.Mind.CAREFUL, TrafficCar.Mind.CARELESS], "easy %d: whoever stands in the wrong lane does as told" % n)
			if c == first or c.tail or not c.mind in [TrafficCar.Mind.ARROGANT, TrafficCar.Mind.AGGRESSIVE]:
				continue
			j._wave(p, c, JunctionJam.BACK)
			await pt.wait(0.4)
			var said := CarBubble.read(c).to_lower()
			# List 14, 40: he names whom he sees, no longer the one who has to go first
			var others := j.cars.filter(func(o: KnotPuzzle.Piece) -> bool: return o != c and JunctionJam.looks(o).to_lower() in said)
			pt.check(said != "" and (others.is_empty() or others.any(func(o: KnotPuzzle.Piece) -> bool: return j.sees(c, o))), "easy %d: %s refuses and names nobody he can't see: '%s'" % [n, c.who, said])
		var strays := j.cars.filter(func(c: KnotPuzzle.Piece) -> bool: return c.strayed)
		for s: String in way.split(" "):
			var c := j.car(s.substr(0, 1)) as KnotPuzzle.Piece
			if not c.knot or s[1] == "*":
				continue
			var was := c.strayed
			w._do(int(c.who), {"k": 0, "+": JunctionJam.ON, "-": JunctionJam.BACK}[s[1]])
			await w._still()
			if was and s[1] == "-":
				pt.check(not c.strayed, "easy %d: %s goes back into his own lane when told" % [n, c.who])
		var left := 45.0
		while j.on and left > 0.0:
			await pt.wait(0.5)
			left -= 0.5
		if j.on:
			_dump(j)
		pt.check(not j.on, "easy %d: solved (%d in the wrong lane)" % [n, strays.size()])
	pt._ts_set(1.0)


func _phone() -> void:
	var p := pt.p1()
	if p.seat != null:
		p.exit_vehicle()
	var n := 0
	while not (KnotLevels.ALL["easy"][n]["way"] as String).substr(1, 1) == "k":      # one where he has to wake up before anybody can go
		n += 1
	var j := ev.set_up("easy", n, KnotEvents.FIRST, false)
	_van(230.0)
	var c: KnotPuzzle.Piece = j.cars.filter(func(q: KnotPuzzle.Piece) -> bool: return not q.tail and q.mind == TrafficCar.Mind.CARELESS)[0]
	var r := c._heading.cross(Vector3.UP)
	await pt.place_player(p, c._pos + c._heading * 6.0 + r * 4.0 + Vector3.UP * 0.4, 0.0)
	await pt.look_at_point(p, c.man.global_position)
	await pt.wait(1.5)
	pt.check(c.man.phone.is_visible_in_tree(), "his phone is up")
	await pt.shot("l13_phone_6m")
	var heard := {}
	for k in 250:
		await pt.wait(0.1)
		for w: String in _says(j).values():
			heard[w] = true
	pt.log_line("at the one on his phone: %s" % [" | ".join(heard.keys())])
	pt.check(heard.keys().any(func(w: String) -> bool: return "phone" in w.to_lower()), "the others say he is on his phone")
	await pt.place_player(p, c._pos + r * (c.half_width + 1.6) + c._heading * 0.6 + Vector3.UP * 0.3, 0.0)
	await pt.look_at_point(p, c.man.global_position)
	await pt.wait(0.5)
	pt.check(p.prompt_text.contains("Knock"), "at his window: '%s'" % p.prompt_text)
	await pt.shot("l13_phone_window")
	await pt.tap(KEY_E)
	await pt.wait(0.4)
	pt.check(c.awake, "a knock wakes him")
	j = ev.set_up("easy", n, KnotEvents.FIRST, false)
	pt.check(not c.awake, "asleep again")
	_van(float(j.turning.i) - 16.0)
	await pt.seat_p1_driver()
	await pt.wait(1.0)
	pt.key(KEY_H, true)
	await pt.wait(0.4)
	pt.key(KEY_H, false)
	await pt.wait(0.5)
	pt.log_line("horn from %.1f m, sounded: %s" % [pt.camper().global_position.distance_to(c._pos), pt.camper().attack.last_honk_ms > 0])
	pt.check(c.awake, "the van's horn wakes him")


func run(t: PlayTest) -> void:
	pt = t
	gym = pt.boot.world.has_node("TrafficYard")
	var only := OS.get_environment("L13_ONLY")
	if gym:
		y = pt.boot.world.get_node("TrafficYard") as TrafficYard
		tr = y.traffic
	else:
		await pt._l6_only([])
		tr = pt.boot.builder.traffic
		ev = tr.events
		st = pt.boot.story
	if not gym and (only == "" or "PLACE" in only):
		await _place()
	if only == "" or "HOME" in only:
		await _home()
	if only == "" or "BUBBLE" in only:
		await _bubbles()
	if only == "" or "SECOND" in only:
		await _second()
	if not gym and (only == "" or "SAYS" in only):
		await _all_easy()
	if not gym and (only == "" or "PHONE" in only):
		await _phone()
