extends RefCounted
## Ordinary drivers say why they stand (CarTalk), each in his own voice (CarWords), show which way they want to
## turn, and the pushy one's engine.

const M := TrafficCar.Mind

var y: TrafficYard
var talk: CarTalk
var all: Array = []


func _car(n: int) -> TrafficCar:
	return all[n]


func _clear() -> void:
	for c: TrafficCar in all:
		c.put_away(y.traffic.turnings["home"], 90.0)


func _put(c: TrafficCar, at: float, to: String, mind: int, way := 1) -> void:
	c.spite = null                       # nobody he remembers
	c.mind = mind as TrafficCar.Mind
	c.enter_lane(at, way, y.traffic.turnings["home"], y.traffic.turnings[to])
	c.speed = 0.0


## Waits until `c` speaks about `about` (a key of CarWords.LINES) with `word` in it, at most `secs`.
func _hears(pt: PlayTest, c: TrafficCar, about: String, word: String, secs: float) -> bool:
	for k in int(secs * 10.0):
		var now := CarBubble.read(c)
		if now != "" and talk.said.get(c) == about and (word == "" or now.to_lower().contains(word)):      # contains("") is false
			pt.log_line("%s: '%s'" % [M.find_key(c.mind), now])
			return true
		await pt.wait(0.1)
	pt.log_line("%s says '%s', not about '%s' (%s, %.1f m/s, lead %s, stuck %.1f)" % [c.name, CarBubble.read(c), about, y.says(c), c.speed, c._lead, c.stuck_t])
	return false


func _bubbles() -> int:
	var n := 0
	for c: TrafficCar in all:
		n += 1 if CarBubble.read(c) != "" else 0
	return n


## Over a second and a half: which sides lit up, "R", "L" or both.
func _sides(pt: PlayTest, c: TrafficCar) -> String:
	var r := false
	var l := false
	for k in 15:
		r = r or c._blinks[0].visible
		l = l or c._blinks[2].visible
		await pt.wait(0.1)
	return ("R" if r else "") + ("L" if l else "")


func _beside(pt: PlayTest, p: PlayerRig, c: TrafficCar, ahead: float, side: float) -> void:
	var r := Vector3(-c._heading.z, 0, c._heading.x)
	await pt.place_player(p, c._pos + c._heading * ahead + r * side + Vector3.UP * 0.2, 0.0)
	await pt.look_at_point(p, c._pos + Vector3.UP * 1.4)


func run(pt: PlayTest) -> void:
	y = pt.boot.world.get_node("TrafficYard") as TrafficYard
	talk = y.traffic.get_node("CarTalk") as CarTalk
	pt._ts_set(1.0)
	y.names_on = false
	var p := pt.p1()
	var lane := y.lane
	_engine(pt)
	_voices(pt)
	for e in y.traffic.entries:
		all.append(e["car"])
	_clear()

	# a queue of four; somebody on foot before the first
	for k in 4:
		_put(_car(k), 205.0 - 5.0 * k, "mill", M.CAREFUL)
	for c in all:                        # somebody drove past while the test was starting and still speaks
		CarBubble.hush(c)
	var a := _car(0)
	await _beside(pt, p, a, a.body_half + 3.0, 0.0)
	var asks := ""                       # blocked by a player it is Spite that talks, no longer CarTalk
	for k in 70:
		asks = CarBubble.read(a)
		if asks != "":
			break
		await pt.wait(0.1)
	pt.log_line("held up by the player: '%s'" % asks)
	pt.check(asks != "", "held up by the player: he says so")
	await pt.shot("t1_say_player")
	var most := 0
	for k in 20:
		most = maxi(most, _bubbles())
		await pt.wait(0.1)
	pt.check(most == 1, "a queue of four, one bubble (%d)" % most)
	await pt.wait(4.0)                   # long enough to mind
	await _beside(pt, p, a, 6.0, 11.0)
	await pt.look_at_point(p, _car(1)._pos + Vector3.UP * 1.4)
	await pt.shot("t1_say_queue")
	var thanked := false
	for k in 60:
		thanked = thanked or CarBubble.read(a).to_lower().contains("thank")
		await pt.wait(0.1)
	pt.check(thanked, "the player steps aside: thanks")
	_clear()

	# the same, but the player stays where they are: he goes round them, and nobody is thanked for it
	for mind: int in [M.AGGRESSIVE, M.ARROGANT, M.PASSIVE]:
		var r := _car(6)
		_put(r, 205.0, "mill", mind)
		await _beside(pt, p, r, r.body_half + 3.0, 0.0)
		var stood := p.global_position
		var heard: Array[String] = []
		for k in 250:
			var about := "thanks" if CarBubble.read(r).to_lower().contains("thank") or CarBubble.read(r).to_lower().contains("finally") else CarBubble.read(r)
			if CarBubble.read(r) != "" and not about in heard:
				heard.append(about)
				pt.log_line("%s, player still there: %s '%s'" % [M.find_key(mind), about, CarBubble.read(r)])
			if (r._pos - stood).dot(y.lane.forward(205)) > 6.0:
				break
			await pt.wait(0.1)
		var past := (r._pos - stood).dot(y.lane.forward(205)) > 6.0
		pt.log_line("%s: past %s, the player moved %.2f m, said %s" % [M.find_key(mind), past, p.global_position.distance_to(stood), heard])
		pt.check(not "thanks" in heard, "%s: no thanks to somebody who did not move" % M.find_key(mind))
		pt.check(heard.size() > 1, "%s: he says what he is about to do" % M.find_key(mind))
		_clear()

	# an arrogant one behind the players' parked van: he says so before he drives round it
	var van := pt.camper()
	var i := 205
	van.linear_velocity = Vector3.ZERO
	van.parking_brake = true
	van.global_transform = Transform3D(Basis.looking_at(lane.forward(i), Vector3.UP), lane.point(i) - lane.right(i) * TrafficCar.LANE_OFFSET + Vector3.UP * 0.9)
	van.reset_physics_interpolation()
	await pt.wait(0.5)
	var b := _car(4)
	_put(b, 198.0, "mill", M.ARROGANT)
	await _beside(pt, p, b, 9.0, -9.0)
	pt.check(await _hears(pt, b, "other", "your van", 8.0), "behind the parked van: he says so")
	await pt.look_at_point(p, b._pos + Vector3.UP * 1.4)
	await pt.shot("t1_say_van")
	b.wave(false)
	pt.log_line("told to go back: '%s'" % CarBubble.read(b))
	pt.check(talk.said.get(b) == "ok_back" and CarBubble.read(b) != "", "told to go back: he answers")
	_clear()

	# the van in the mouth of side road D, a pushy one wants in
	var d: Turning = y.traffic.turnings["town_end"]
	var line := d.line(1, true)
	var s := 0
	while s < line.size() - 1 and absf(lane.right(d.i).dot(line[s] - lane.point(d.i))) < 9.5:
		s += 1
	var f := (line[s] - line[s - 4]).normalized()
	van.global_transform = Transform3D(Basis.looking_at(f, Vector3.UP), line[s] + Vector3.UP * 0.9)
	van.reset_physics_interpolation()
	var g := _car(5)
	_put(g, float(d.i) - 20.0, "town_end", M.AGGRESSIVE)
	await pt.place_player(p, lane.point(d.i - 4) + lane.right(d.i) * d.side * -8.0 + Vector3.UP * 0.2, 0.0)
	await pt.look_at_point(p, lane.point(d.i - 6) + Vector3.UP)
	pt.check(await _hears(pt, g, "other", "your van", 14.0), "the van in the side road: he says so")
	for k in 60:
		if g.is_stuck():
			break
		await pt.wait(0.1)
	await pt.look_at_point(p, g._pos + Vector3.UP * 1.4)
	var lit := await _sides(pt, g)
	var want := "R" if d.crosses(1) else "L"
	pt.log_line("stuck %s, blink %d, lit %s, wants %s" % [g.is_stuck(), g._blink, lit, want])
	pt.check(g.is_stuck() and lit == want, "stuck on his way in: the indicator of that side, no hazards")
	await pt.shot("t1_say_turn")

	# the pushy one's engine only while he is in the knot
	var j := y.traffic.jam
	_clear()
	j.start_now()
	await pt.wait(0.3)
	var note := j.car("estate").get_node_or_null("EngineNote") as EngineNote
	pt.check(note != null and note.target == 1.0, "in the knot his engine runs")
	j.clear_away()
	await pt.wait(0.3)
	pt.check(note != null and note.target == 0.0, "out of it: silent")


## Every driver has two lines or more for everything, none twice in a row, short, and in his own voice.
func _voices(pt: PlayTest) -> void:
	var bad: Array[String] = []
	for about: String in CarWords.LINES:
		for mind: int in M.values():
			var lines: Array = CarWords.LINES[about].get(mind, [])
			if lines.size() < 2:
				bad.append("%s %d: too few" % [about, mind])
				continue
			for l: String in lines:
				if about in ["other", "other_behind"] and not l.contains("{x}") or about in ["gap", "taken"] and not l.contains("{way}"):
					bad.append("says too little: " + l)
			var last := ""
			for k in 12:
				var t := CarWords.line(mind, k > 5, about, "truck" if about in ["gap", "taken"] else "the white car", "right")      # there the lines say "that {v}" (List 14, 9)
				var rude := t.to_lower().contains("fuck") or t.to_lower().contains("bloody") or t.to_lower().contains("shit")
				if t == last or t.contains("{") or t.split(" ").size() > 12:
					bad.append("twice or too long: " + t)
				if mind == M.AGGRESSIVE and t != t.to_upper() or mind == M.CARELESS and t != t.to_lower() \
						or mind in [M.PASSIVE, M.CAREFUL] and rude:
					bad.append("not his voice: " + t)
				last = t
	pt.log_line("voices: %s" % [bad])
	pt.check(bad.is_empty(), "every driver keeps to his own voice")


## The wave itself, as nobody hears a test: loud enough, no clipping, faster and louder with a rev.
func _engine(pt: PlayTest) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var got := []
	for revs: float in [1.0, 2.8]:
		var n := NoiseLoop.new()
		n.kind = NoiseLoop.Kind.ENGINE
		n.pitch = revs
		var peak := 0.0
		var sum := 0.0
		var bangs := 0
		var last := 0.0
		for k in int(NoiseLoop.MIX_RATE):
			var v := n.engine_sample(rng.randf_range(-1.0, 1.0))
			peak = maxf(peak, absf(v))
			sum += v * v
			bangs += 1 if fposmod(n._phase, 1.0) < last else 0
			last = fposmod(n._phase, 1.0)
		got.append([bangs, sqrt(sum / NoiseLoop.MIX_RATE), peak])
		n.free()
	pt.log_line("engine idle / revved [bangs a second, loudness, peak]: %s" % [got])
	pt.check(got[0][1] > 0.03 and got[1][2] < 1.0, "the engine is to be heard and does not clip")
	pt.check(got[1][0] > got[0][0] * 2.0 and got[1][1] > got[0][1] * 1.3, "a rev is faster and louder")
	var top := 0
	for k in 150:                        # 10 s at 15 a second: one vroom each 1.5 s, on the car's rocking
		top += 1 if EngineNote.rev(k / 15.0) > 1.0 and EngineNote.rev((k - 1) / 15.0) <= 1.0 else 0
	pt.check(top >= 6 and top <= 7, "about seven blips in 10 s (%d)" % top)
