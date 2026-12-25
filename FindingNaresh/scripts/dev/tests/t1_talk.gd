extends RefCounted
## The knot talks (the user, 2026-12-25): close to the man on his phone only "[E]  Get his attention"; bubbles say what
## holds each of them and whether he moves; the indicators show where they want to go. Played with the keys.

var heard := {}


func _stand(pt: PlayTest, p: PlayerRig, c: JunctionJam.Car, side: float, on: float) -> void:
	var r := Vector3(-c._heading.z, 0, c._heading.x)
	await pt.place_player(p, c._pos + c._heading * on + r * side + Vector3.UP * 0.2, 0.0)
	await pt.look_at_point(p, c._pos + Vector3.UP * 1.2 + (r * c.half_width if side != 0.0 else Vector3.ZERO))
	await pt.wait(0.4)


func _sign(pt: PlayTest, dy: float) -> void:
	pt.key(KEY_E, true)
	await pt.wait(0.4)
	pt.mouse(Vector2(0, dy))
	await pt.wait(0.3)
	pt.key(KEY_E, false)
	await pt.wait(0.3)


## Listens for `secs`: every new bubble into the log; returns the most that were up at once.
func _listen(pt: PlayTest, j: JunctionJam, secs: float) -> int:
	var most := 0
	for k in int(secs / 0.2):
		var n := 0
		for c in j.cars:
			var t := CarBubble.read(c)
			n += 1 if t != "" else 0
			if t != "" and not heard.has(c.who + ": " + t):
				heard[c.who + ": " + t] = true
				pt.log_line("says  %s: %s" % [c.who, t])
				pt.check(t.split(" ").size() <= 10, "short enough: " + t)
		most = maxi(most, n)
		await pt.wait(0.2)
	return most


func _card(pt: PlayTest, p: PlayerRig) -> bool:
	for h in pt.get_tree().root.find_children("*", "PlayerHUD", true, false):
		if h.wave_card.player == p:
			return h.wave_card.visible
	pt.check(false, "found the player's sign card")
	return false


## Every line of every driver: short, in his voice, with what the player needs in it, and never twice running.
func _lines(pt: PlayTest) -> void:
	var talk := JunctionJam.Talk
	var foul := RegEx.create_from_string("(?i)fuck|shit|damn|hell\\b|bloody")
	for mind: int in talk.LINES:
		var swears := 0
		for what: String in talk.LINES[mind]:
			var lines: Array = talk.LINES[mind][what]
			var last := ""
			var twice := false
			for k in 20:
				var t: String = talk.line(mind, what, "the dark grey car", "turn right", last)
				twice = twice or t == last or t == ""
				last = t
			var must := "{who}" if what in ["blocked", "close", "little"] else "{way}" if what == "want" else ""
			var bad := lines.filter(func(t: String) -> bool: return t.split(" ").size() > 9 or (must != "" and not t.contains(must)))
			swears += lines.filter(func(t: String) -> bool: return foul.search(t) != null).size()
			if twice or not bad.is_empty() or lines.size() < 2:
				pt.check(false, "driver %d on '%s': twice running %s, wrong %s" % [mind, what, twice, bad])
		pt.log_line("driver %d swears in %d lines" % [mind, swears])
		if mind in [TrafficCar.Mind.PASSIVE, TrafficCar.Mind.CAREFUL]:
			pt.check(swears == 0, "driver %d never swears" % mind)
	pt.check(talk.line(TrafficCar.Mind.AGGRESSIVE, "blocked", "the white car", "", "").contains("THE WHITE CAR"), "the pushy one shouts")


func run(pt: PlayTest) -> void:
	_lines(pt)
	var y := pt.boot.world.get_node("TrafficYard") as TrafficYard
	pt._ts_set(1.0)
	var j := y.traffic.jam
	var p := pt.p1()
	# where each of the five goes, from the ground plan alone: his nose now and the last metres of his line
	j.few = false
	j.start_now()
	for c in j.cars:
		var l := c._line
		var turn := rad_to_deg(c._heading.signed_angle_to(l[l.size() - 1] - l[l.size() - 5], Vector3.UP))
		var right := 1 if turn < -25.0 else 2 if turn > 25.0 else 0
		pt.log_line("%s turns %.0f degrees (minus is right), blinks %d" % [c.who, turn, c._blink])
		pt.check(c._blink == right, "%s blinks the way he goes" % c.who)
	j.few = true
	j.start_now()
	var phone := j.car("hatch")
	var pushy := j.car("estate")
	var truck := j.car("lorry")
	for c: JunctionJam.Car in [phone, truck]:         # stuck for long: still only the side he wants
		c.stuck_t = 99.0
		var lit := [false, false, false, false]
		for k in 20:
			for b in 4:
				lit[b] = lit[b] or c._blinks[b].visible
			await pt.wait(0.05)
		pt.check(lit == [true, true, false, false], "%s: only the right-hand lamps blink %s" % [c.who, lit])

	await pt.place_player(p, j.spot(9.0, 8.0) + Vector3.UP * 0.3, 0.0)
	await pt.look_at_point(p, j.spot(0.0, -2.0) + Vector3.UP)
	var most := await _listen(pt, j, 9.0)
	pt.check(most == 1, "one speaks at a time (%d)" % most)
	while not (phone._blinks[0].visible or truck._blinks[0].visible):
		await pt.wait(0.05)
	await pt.shot("t1_talk_all")

	# from in front of him: the card, a sign he does not see; then walk up to him
	await _stand(pt, p, phone, 0.0, phone.body_half + 3.0)
	pt.check(_card(pt, p), "in front of him, further off: the sign card")
	while not phone._blinks[0].visible:
		await pt.wait(0.05)
	await pt.shot("t1_talk_front")
	await _sign(pt, 90)
	pt.check(phone.order == JunctionJam.NONE, "on his phone he sees no sign")
	var to_corner := phone._pos + phone._heading * (phone.body_half + 0.5) + Vector3(-phone._heading.z, 0, phone._heading.x) * (phone.half_width + 0.9)
	pt.key(KEY_W, true)
	for k in 40:
		await pt.look_at_point(p, to_corner + Vector3.UP * 1.2)
		if j.at_window(p, phone):
			break
		await pt.wait(0.05)
	pt.key(KEY_W, false)
	await pt.look_at_point(p, phone.man.global_position)
	await pt.wait(0.2)
	pt.log_line("walked up to him: '%s'" % p.prompt_text)
	pt.check(p.prompt_text == "[E]  Get his attention" and not _card(pt, p), "close to him: only E, no card, nothing lingers")
	await pt.shot("t1_talk_asleep")
	for at: Vector2 in [Vector2(1.6, 0.0), Vector2(2.9, 0.3), Vector2(1.0, 2.4)]:       # beside, 3 m off, front corner
		await _stand(pt, p, phone, phone.half_width + at.x, at.y)
		pt.check(p.prompt_text.ends_with("Get his attention") and not _card(pt, p), "only E at %s: '%s'" % [at, p.prompt_text])
	await _stand(pt, p, phone, phone.half_width + 1.6, 0.4)
	await pt.tap(KEY_E)
	await pt.wait(0.3)
	pt.check(phone.awake and CarBubble.read(phone).contains("sorry"), "he says sorry: '%s'" % CarBubble.read(phone))
	await pt.shot("t1_talk_sorry")
	await _listen(pt, j, 2.4)
	pt.check(CarBubble.read(phone).contains("turn right"), "then what he wants: '%s'" % CarBubble.read(phone))
	await _stand(pt, p, phone, 0.0, phone.body_half + 1.2)
	pt.check(_card(pt, p), "awake: the card works right before him")
	await _sign(pt, 90)
	pt.check(phone.about == "close" and CarBubble.read(phone).contains("the grey car"), "why he doesn't go: '%s'" % CarBubble.read(phone))
	await pt.shot("t1_talk_not_yet")

	await _stand(pt, p, pushy, 0.0, pushy.body_half + 0.65)
	await _sign(pt, 90)
	pt.log_line("pushy, come on: '%s'" % CarBubble.read(pushy))
	pt.check(CarBubble.read(pushy).contains("THE WHITE CAR"), "he names the white car")
	await pt.shot("t1_talk_blames")
	await _sign(pt, -90)
	pt.check(pushy.about == "backing" and CarBubble.read(pushy) != "", "sent back he says so: '%s'" % CarBubble.read(pushy))
	await _listen(pt, j, 3.0)
	# back before the white car, guide him out
	await _stand(pt, p, phone, -1.0, phone.body_half + 2.5)
	await _sign(pt, 90)
	pt.log_line("the white car, come on: '%s'" % CarBubble.read(phone))
	await pt.place_player(p, j.spot(9.0, 8.0) + Vector3.UP * 0.3, 0.0)
	await pt.look_at_point(p, j.spot(0.0, -2.0) + Vector3.UP)
	for k in 45:
		await _listen(pt, j, 1.0)
		if j.knotted() == 0:
			break
	await _listen(pt, j, 0.6)
	pt.check(j.knotted() == 0, "all three are away")
	pt.check(heard.keys().any(func(s: String) -> bool: return s.to_lower().contains("thank")),"a thank-you is heard")
	await pt.shot("t1_talk_thanks")
