extends RefCounted
## The jams of the game (KnotEvents) as they come on the drive: the easy one for P1 alone after the station, the next for both
## on the way to the windmill. It forms unseen, the driver thinks of helping, the drivers talk about who gets out, solving
## it is remembered. R4_ONLY: FIRST, SECOND, GATE.

const Ways := preload("res://scripts/dev/tests/t1_three.gd")

var pt: PlayTest
var tr: Traffic
var ev: KnotEvents
var w: RefCounted


func _van(i: float, speed: float, side := 2.4) -> void:
	var lane: Route = (tr.turnings["home"] as Turning).road
	var c := pt.camper()
	var f := lane.forward(int(i))
	c.freeze = false
	c.global_transform = Transform3D(Basis.looking_at(Vector3(f.x, 0, f.z), Vector3.UP), lane.point(int(i)) - lane.right(int(i)) * side + Vector3.UP * 0.8)
	c.linear_velocity = f * speed
	c.angular_velocity = Vector3.ZERO
	c.set_parking_brake(speed == 0.0)
	c.snap_visuals()
	c.reset_physics_interpolation()


## Comes along the lane from sample `a`; the sample at which a jam stands there, or -1.
func _come(a: int, b: int, at: String) -> int:
	for i in range(a, b, 4):
		for k in 3:
			_van(float(i) + float(k), 12.0)
			await pt.wait(0.14)
		if ev.standing_at(at) != null:
			return i
		pt.log_line("sample %d: %s" % [i, ev.why])
		if i in [200, 232, 252] and ev.standing_at(at) == null:
			await pt.shot("r4_view_%d" % i)
	return -1


func _one(tag: String, at: String, a: int, both: bool, flag: String) -> void:
	var st: Story = pt.boot.story
	if at in KnotEvents.STRETCH:          # one of them a drive: this time it is this one
		st.flags.erase("knot_now")
		st.flags.erase("knot_is")
		for k: String in KnotEvents.STRETCH:
			ev._ready_at.erase(k)
		ev._deal(at)
	var t: Turning = tr.turnings[at]
	var p := pt.p1()
	var i := await _come(a, t.i - 60, at)
	pt.check(i >= 0, "%s: a jam forms at %s, unseen, while the van is still %d m off" % [tag, at, (t.i - i) * 2])
	if i < 0:
		return
	var j := ev.standing_at(at)
	pt.log_line("%s: %s number %d, optional %s" % [tag, j.level, j.number, j.optional])
	pt.check(j.turning == t and not j.optional and j.level == ("medium" if both else "second"), "%s: the right kind, to be solved" % tag)
	_van(float(t.i) - 26.0, 0.0)
	await pt.wait(1.2)
	var thought := await pt.until(func() -> bool: return p.thought_t > 0.0, 6.0)
	pt.check(thought, "%s: the driver thinks '%s'" % [tag, p.thought])
	await pt.wait(0.4)
	await pt.shot("r4_%s_van" % tag)
	await pt.tap(KEY_E)
	await pt.wait(0.8)
	pt.check(p.seat == null, "%s: P1 gets out" % tag)
	await pt.place_player(p, j.spot(-9.0, 7.0) + Vector3.UP * 2.0, 0.0)
	await pt.look_at_point(p, j.spot(3.0, 0.0) + Vector3.UP)
	var heard := []
	for k in 100:
		await pt.wait(0.1)
		for c: KnotPuzzle.Piece in j.cars:
			var b := CarBubble.read(c)
			if b != "" and not b in heard:
				heard.append(b)
		if k == 25:
			await pt.shot("r4_%s_lines" % tag)
	pt.log_line("%s heard: %s" % [tag, " | ".join(heard)])
	pt.log_line("%s thoughts on foot: %s" % [tag, p.thought])
	pt.check(j.cars.any(func(c: KnotPuzzle.Piece) -> bool: return c.called > 0), "%s: the drivers talk about who got out" % tag)
	_van(float(t.i) - 40.0, 0.0)
	pt._ts_set(3.0)
	w.j = j
	for s: String in String(KnotLevels.ALL[j.level][j.number]["way"]).split(" "):
		var c := j.car(s.substr(0, 1)) as KnotPuzzle.Piece
		if c.knot and s[1] != "*":
			w._do(int(c.who), {"k": 0, "+": JunctionJam.ON, "-": JunctionJam.BACK}[s[1]])
			await w._still()
	var hero := []
	for k in 500:
		await pt.wait(0.1)
		for c: KnotPuzzle.Piece in j.cars:
			var b := CarBubble.read(c)
			if b != "" and not b in hero:
				hero.append(b)
		if not j.on:
			break
	await pt.wait(1.0)
	pt._ts_set(1.0)
	pt.log_line("%s at the end: %s" % [tag, " | ".join(hero)])
	pt.check(not j.on and st.flags.has(flag), "%s: solved and remembered" % tag)
	# List 15, no. 8 (the user): no more "You're welcome, everybody!", the bubble only says what to do next
	pt.check(p.thought.contains("Back to the van"), "%s: P1 knows what is next: '%s'" % [tag, p.thought])


func run(t: PlayTest) -> void:
	pt = t
	w = Ways.new()
	w.pt = pt
	await pt._l6_only([])
	tr = pt.boot.builder.traffic
	tr.flow = true
	ev = tr.events
	var st: Story = pt.boot.story
	var only := OS.get_environment("R4_ONLY")
	await pt.seat_p1_driver()
	pt.camper().engine_on = true
	ev._on_t = 99.0                       # not as after loading: unseen or not at all
	ev.on = true
	for e in tr.entries:
		(e["car"] as TrafficCar).set_active(true)
	if only == "" or only == "FIRST":
		st.opening_mode = true
		st.opening_steps = [3, 1]
		st.flags.erase("knot_seen")      # as if they had driven round the one at the gate (List 13)
		await pt.place_player(pt.p2(), pt.boot.builder.poi["p2_home"] + Vector3(3, 1.0, 3), 0.0)
		await _one("first", KnotEvents.FIRST, 50, false, "knot_fields")
		st.opening_mode = false
	if only == "" or only == "SECOND":
		st.opening_mode = false
		st.flags["knot_seen"] = true
		st.index = st.index_of("to_windmill")
		if pt.p1().seat == null:
			await pt.seat_p1_driver()
		pt.p2().enter_seat(pt.camper(), pt.camper().seat_nodes["passenger"], "passenger")
		await pt.wait(0.3)
		await _one("second", KnotEvents.SECOND, (tr.turnings[KnotEvents.SECOND] as Turning).i - 200, true, "knot_birch")
	if only == "" or only == "GATE":
		st.opening_mode = false
		st.flags["knot_seen"] = true
		st.flags.erase("knot_birch")      # one a drive (2027-01-02): with that one solved none would stand here
		st.index = st.index_of("to_windmill")
		if pt.p1().seat == null:
			await pt.seat_p1_driver()
		if pt.p2().seat == null:
			pt.p2().enter_seat(pt.camper(), pt.camper().seat_nodes["passenger"], "passenger")
		await pt.wait(0.3)
		await _one("gate", KnotEvents.GATE, (tr.turnings[KnotEvents.GATE] as Turning).i - 200, true, "knot_gate")
	ev.on = false
