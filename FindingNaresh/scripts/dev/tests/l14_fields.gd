extends RefCounted
## List 14, points 9, 39, 40, 41: the second jam and what every driver in a jam says (GYM=traffic_yard).
##   SEAT   the second jam: nobody has free road before him at the start; it can be solved from every state a player can bring about
##   WORDS  every level, every car, both signs: what he answers against the real positions; the checker is shown the old faults too
##   PLAY   the second jam: the van refuses with room behind it and shows it; two waves and everybody gets away

var pt: PlayTest
var y: TrafficYard
const ON := JunctionJam.ON
const BACK := JunctionJam.BACK


## [m of free road behind him, who ends it], by the bodies of the others, not by the puzzle's spaces.
func _behind(j: KnotPuzzle, c: KnotPuzzle.Piece) -> Array:
	var s := c._line_s
	while s > maxf(0.0, c._line_s - 6.0):
		s -= 0.25
		var b := j._box(c, s)
		for o: KnotPuzzle.Piece in j.cars:
			if o != c and JunctionJam.gap_of(b, JunctionJam.box_of(o)) < 0.1:
				return [c._line_s - s, o]
	return [6.0, null]


## "" or what is wrong with it.
func _lie(j: KnotPuzzle, c: KnotPuzzle.Piece, about: String, who: Node3D) -> String:
	var b := _behind(j, c)
	if about == "back_end":
		return "says he can't go back, %.1f m free behind him" % b[0]
	if about in ["room", "enough"] and b[0] < 1.5:
		return "speaks of room, %.1f m behind him" % b[0]
	if about == "no_room" and (b[1] != who or b[0] > 3.2):
		return "no room, but %.1f m free" % b[0]
	if about in KnotPuzzle.NAMES:
		if who == null or not who.visible or not (who as KnotPuzzle.Piece).active:
			return "names somebody who is not there"
		if not j.sees(c, who):
			return "names %s, whom he can't see" % JunctionJam.looks(who)
		if not about in ["no_room", "wrong_shut"] and j._on_way(c) != who:
			return "names %s, who is not in his way" % JunctionJam.looks(who)
	return ""


func _seat() -> void:
	y.junction("second", 0)
	var j := y.traffic.jam as KnotPuzzle
	await pt.wait(0.3)
	for c: KnotPuzzle.Piece in j.cars:
		var o := j._on_way(c)
		pt.check(not j._open(c, c.at + 1), "second: %s has somebody right before him (%s)" % [JunctionJam.looks(c), JunctionJam.looks(o) if o != null else "nobody"])
	var k := j.solver()
	var s0 := j.stand()
	var todo: Array = [s0]
	var no := {str(s0): 0}
	var from := {}
	var good: Array[int] = []
	var h := 0
	while h < todo.size() and h < 20000:
		var s: Array = todo[h]
		if s[0].all(func(p: int) -> bool: return p < 0):
			good.append(h)
		for i in s[0].size():
			for what: int in [KnotSolver.ON, KnotSolver.BACK, KnotSolver.KNOCK]:
				var n := k._after(s, i, what)
				if n.is_empty():
					continue
				if not no.has(str(n)):
					no[str(n)] = todo.size()
					todo.append(n)
				var to: int = no[str(n)]
				if not from.has(to):
					from[to] = []
				from[to].append(h)
		h += 1
	var ok := {}
	while not good.is_empty():
		var g: int = good.pop_back()
		if ok.has(g):
			continue
		ok[g] = true
		for b: int in from.get(g, []):
			good.append(b)
	pt.check(h == todo.size() and ok.size() == todo.size(), "second: %d states, %d of them can still be solved" % [todo.size(), ok.size()])
	pt.log_line("second, shortest way [car, sign]: %s" % [k.plan(s0[0], s0[1], s0[2])])


func _words() -> void:
	var said := 0
	var idle := []
	for lv: String in KnotLevels.ALL:
		if lv == "first":
			continue                          # JAM1's own words: KnotGate
		for n in KnotLevels.ALL[lv].size():
			y.junction(lv, n)
			var j := y.traffic.jam as KnotPuzzle
			await pt.wait(0.1)
			j.set_physics_process(false)
			j._count()
			var bad := []
			for c: KnotPuzzle.Piece in j.cars:
				if not c.tail and c.mind != TrafficCar.Mind.CARELESS and j._open(c, c.at + 1):
					idle.append("%s %d %s" % [lv, n, JunctionJam.looks(c)])
				for what: int in [ON, BACK]:
					for made: bool in [false, true]:
						j.made = made
						var about := j.honest(c, j._reply(c, what, j.will(c, what)))
						said += 1
						var lie := _lie(j, c, about, c.holder)
						if lie != "":
							bad.append("%s: %s" % [JunctionJam.looks(c), lie])
				j.made = false
				c.holder = j._in_his_way(c)
				var st := j.honest(c, j._state(c))
				var l := _lie(j, c, st, c.holder)
				if l != "":
					bad.append("%s unasked: %s" % [JunctionJam.looks(c), l])
			pt.check(bad.is_empty(), "%s %d: every answer fits the positions %s" % [lv, n, bad])
			j.set_physics_process(true)
	pt.log_line("%d answers looked at" % said)
	pt.log_line("LATER JAMS, free road before him at the start: %d %s" % [idle.size(), idle])
	# the old faults: does the checker see them?
	y.junction("second", 0)
	var j := y.traffic.jam as KnotPuzzle
	await pt.wait(0.2)
	var van := j.car("3") as KnotPuzzle.Piece
	var one := j.car("1") as KnotPuzzle.Piece
	var two := j.car("2") as KnotPuzzle.Piece
	pt.check(_lie(j, van, "back_end", null) != "", "planted, 39: %s" % _lie(j, van, "back_end", null))
	pt.check(_lie(j, van, "refuse", two) != "", "planted, 40: %s" % _lie(j, van, "refuse", two))
	one.visible = false
	pt.check(_lie(j, van, "blocked", one) != "", "planted, 41: %s" % _lie(j, van, "blocked", one))
	one.visible = true


func _rest(c: KnotPuzzle.Piece) -> void:
	var k := 0
	while (c.order != JunctionJam.NONE or c.speed > 0.05) and k < 200:
		await pt.wait(0.1)
		k += 1


func _play() -> void:
	y.junction("second", 0)
	var j := y.traffic.jam as KnotPuzzle
	var p := pt.p1()
	if p.seat != null:
		p.exit_vehicle()
	await pt.place_player(p, j.spot(-14.0, -6.5) + Vector3.UP * 1.5, 0.0)
	await pt.look_at_point(p, j.spot(2.0, 0.0) + Vector3.UP)
	await pt.wait(2.0)
	await pt.shot("l14_fields_whole")
	var a := j.car("1") as KnotPuzzle.Piece
	var b := j.car("2") as KnotPuzzle.Piece
	var van := j.car("3") as KnotPuzzle.Piece
	var side := van._heading.cross(Vector3.UP)
	await pt.place_player(p, van._pos + side * 4.2 + van._heading * 2.2 + Vector3.UP * 0.5, 0.0)
	await pt.look_at_point(p, van.man.global_position)
	await pt.wait(0.4)
	j._wave(p, van, BACK)
	pt.check(van.order == JunctionJam.NONE and van.about == "room", "the van won't go back and owns up to the room: '%s'" % CarBubble.read(van))
	for k in 3:
		await pt.wait([0.9, 0.9, 1.5][k])
		await pt.shot("l14_fields_snub_%d" % (k + 1))
	pt.check(van.man._glass.visible, "his window is up")
	await pt.wait(2.5)
	pt.check(not van.man._glass.visible, "and down again")
	j._wave(p, a, BACK)
	pt.check(a.about == "no_room" and JunctionJam.looks(b) in CarBubble.read(a).to_lower(), "the first one names who is behind him: '%s'" % CarBubble.read(a))
	await pt.place_player(p, j.spot(-14.0, -6.5) + Vector3.UP * 1.5, 0.0)
	pt._ts_set(3.0)
	for c: KnotPuzzle.Piece in [b, a]:
		j._wave(p, c, BACK)
		await _rest(c)
		pt.check(not c.strayed, "%s is back in his own lane" % JunctionJam.looks(c))
	var gone := []
	var t := 0
	while j.on and t < 500:
		await pt.wait(0.1)
		t += 1
		for c: KnotPuzzle.Piece in j.cars:
			if not c.knot and not c.who in gone:
				gone.append(c.who)
	pt._ts_set(1.0)
	pt.check(not j.on and j.signs == 4, "everybody gets away after two waves that count (%.0f s, in this order: %s)" % [float(t) * 0.1, gone])
	if j.on:
		for c: KnotPuzzle.Piece in j.cars:
			pt.log_line("%s knot %s at %d order %d strayed %s before him %s" % [c.who, c.knot, c.at, c.order, c.strayed, j._in_his_way(c)])


func run(t: PlayTest) -> void:
	pt = t
	y = pt.boot.world.get_node("TrafficYard") as TrafficYard
	await _seat()
	await _words()
	await _play()
