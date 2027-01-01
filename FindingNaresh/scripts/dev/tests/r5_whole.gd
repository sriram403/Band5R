extends RefCounted
## All the jams of a drive together (KnotEvents), as in the game: which ones stand when, that one driven round doesn't
## keep the next from standing, a journal entry read beside one, the story going on without them, and the town's traffic
## while the first one waits.

var pt: PlayTest
var tr: Traffic
var ev: KnotEvents
var st: Story


func _van(i: int, side := 2.4) -> void:
	var lane: Route = (tr.turnings["home"] as Turning).road
	var c := pt.camper()
	var f := lane.forward(i)
	c.freeze = false
	c.global_transform = Transform3D(Basis.looking_at(Vector3(f.x, 0, f.z), Vector3.UP), lane.point(i) - lane.right(i) * side + Vector3.UP * 0.8)
	c.linear_velocity = Vector3.ZERO
	c.angular_velocity = Vector3.ZERO
	c.set_parking_brake(true)
	c.snap_visuals()
	c.reset_physics_interpolation()


func _names() -> Array:
	return ev.standing.map(func(j: KnotPuzzle) -> String: return j.turning.key)


func _solved(at: String) -> void:
	var j := ev.standing_at(at)
	j.moved = 1
	for c in j.cars:
		j._store(c)
	j.on = false
	await pt.wait(1.0)


func _ms(secs: float) -> float:
	var sum := 0.0
	var n := 0
	for k in int(secs * 60.0):
		await pt.get_tree().physics_frame
		sum += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		n += 1
	return sum / float(n)


func run(t: PlayTest) -> void:
	pt = t
	await pt._l6_only([])
	tr = pt.boot.builder.traffic
	tr.flow = true
	ev = tr.events
	st = pt.boot.story
	for e in tr.entries:
		(e["car"] as TrafficCar).set_active(true)
	st.opening_mode = true
	st.opening_steps = [3, 1]
	for k: String in ["knot_seen", "knot_drive", "knot_fields", "knot_birch", "knot_gate", "windmill_power"]:
		st.flags.erase(k)
	await pt.seat_p1_driver()
	await pt.place_player(pt.p2(), pt.boot.builder.poi["p2_home"] + Vector3(3, 1.0, 3), 0.0)
	_van(20)
	var before := await _ms(3.0)
	var t0 := Time.get_ticks_msec()
	if ev.on:                             # KNOT_GAME: built with the world, some stand already
		pt.log_line("at the start stand %s, ready %s" % [_names(), ev._ready_at])
		pt.check(not ev._made.is_empty() and ev._made.values().all(func(j: KnotPuzzle) -> bool: return j.is_inside_tree()), "those built with the world are in the world (%d)" % ev._made.size())
	else:
		ev._deal_all()
		# the optional two come by the dice: R5_WITH=orchard deals until that one is among them
		var want := OS.get_environment("R5_WITH")
		for k in 30:
			if want == "" or ev._due[want]:
				break
			ev._ready_at.clear()
			ev._deal_all()
	pt.log_line("built in %d ms: %s, optional ones this time %s" % [Time.get_ticks_msec() - t0, ev._ready_at, ev._due])
	ev.on = true
	await pt.wait(4.0)
	pt.check(_names() == ["fields"], "past the station the second one stands and no other: List 13, none on P1's way but the gate and this (%s)" % [_names()])
	# the town while it waits
	_van(190)
	var seen := {}
	for k in 45:
		await pt.wait(1.0)
		for e in tr.entries:
			var c: TrafficCar = e["car"]
			if c.active and c.visible and c.speed > 3.0 and c._pos.distance_to(pt.camper().global_position) < 120.0:
				seen[c.name] = true
	var line := tr.entries.filter(func(e: Dictionary) -> bool: return e["car"].active and e["car"].spur == TrafficCar.Spur.NONE and e["car"].speed < 0.5 and absf(e["car"].progress - 330.0) < 120.0).size()
	pt.log_line("45 s at the station: %d cars came past, %d wait at the jam" % [seen.size(), line])
	pt.check(seen.size() >= 3 and line <= Traffic.QUEUE + 4, "the town stays alive and the queue short")
	_van(300)
	await pt.wait(1.0)
	pt.check(ev.now == ev.standing_at("fields"), "the one nearest is the one they deal with")
	await _solved("fields")
	pt.check(st.flags.has("knot_fields") and ev.standing_at("fields") == null, "solved: remembered, and it doesn't come back")
	pt.check(_names().all(func(k: String) -> bool: return not k in KnotEvents.MAY), "no optional one before the two have met (%s)" % [_names()])
	st.opening_mode = false
	st.index = st.index_of("to_windmill")
	await pt.wait(14.0)                   # the optional ones come a little later (REST), one a second
	var up := _names()
	var may := up.filter(func(k: String) -> bool: return k in KnotEvents.MAY and k != "west_end")      # that one, behind them, comes by the dice
	pt.check("birch" in up and "gate" in up and may.size() == 2, "then both that have to be solved and two optional ones stand at once (%s; due %s, last no: %s)" % [up, ev._due, ev.why])
	var after := await _ms(3.0)
	pt.log_line("physics per tick: %.2f ms before, %.2f ms with all of them standing" % [before, after])
	pt.check(up.all(func(k: String) -> bool: return ev._of[ev.standing_at(k)].asleep == (ev.standing_at(k).away() > KnotEvents.AWAKE)) and up.any(func(k: String) -> bool: return ev._of[ev.standing_at(k)].asleep), "the far ones sleep, the one near P2 does not (%s)" % [up.map(func(k: String) -> int: return int(ev.standing_at(k).away()))])
	# round an optional one and on
	if not may.is_empty():
		var o: Turning = tr.turnings[may[0]]
		_van(o.i - 25)
		await pt.wait(1.5)
		var j := ev.standing_at(may[0])
		pt.check(ev.now == j and j.cars[0].is_physics_processing(), "%s wakes up as they come" % may[0])
		_van(o.i + 60)
		await pt.wait(2.0)
		pt.check(ev.standing_at("gate") != null and ev.standing_at("gate").on, "driven round %s: the gate still stands" % may[0])
	# a journal entry read right at the gate: a fresh world with nothing in it
	var g: Turning = tr.turnings["gate"]
	for j: KnotPuzzle in ev.standing + ev._old:
		tr.drop_jam(j)
	ev.standing.clear()
	ev._old.clear()
	ev._of.clear()
	ev._on_t = 0.0
	_van(g.i - 32)
	await pt.wait(1.5)
	pt.check(ev.standing_at("gate") != null, "read from the journal beside it, the gate stands there again (%s)" % ev.why)
	pt.check(pt.camper().linear_velocity.length() < 0.5, "and it doesn't touch the van")
	await pt.shot("r5_loaded")
	# the story goes on without them
	st.flags["windmill_power"] = true
	_van(200)
	await pt.wait(4.0)
	pt.check(ev.standing_at("gate") == null and ev.standing_at("birch") == null, "once the windmill runs nobody has to solve them (%s)" % [_names()])
	ev.on = false
