extends RefCounted
## The rhythm of the jams (the traffic round, 2027-01-02). R3_ONLY:
##   PICK    five drives from P2's house to the windmill: one jam each, never where the last one was, the rest just works,
##           and the next one not before two minutes of driving
##   SAVE    the choice in the save: not met = another one, met = the same again, over = none any more; an old save loads
##   DRIVE   the van really drives it: one jam on the way, then none; how long the road is clear, in driving time
##   REPEAT  the jam after the station may come again on a later drive
##   TWO     a friend at each of two jams: neither waits for ever
##   CLIMB   no side road for 1.9 km between "works" and P2's house: still somebody comes past on the climb
##   FAST    the fast car that comes while the driver looks away drives at its own pace again afterwards

const ROW := ["birch", "hill", "orchard", "ditch", "gate"]

var pt: PlayTest
var tr: Traffic
var ev: KnotEvents
var st: Story
var lane: Route


func run(t: PlayTest) -> void:
	pt = t
	await pt._l6_only([])
	tr = pt.boot.builder.traffic
	ev = tr.events
	st = pt.boot.story
	lane = (tr.turnings["home"] as Turning).road
	var only := OS.get_environment("R3_ONLY")
	for part: String in ["PICK", "SAVE", "DRIVE", "REPEAT", "TWO", "CLIMB", "FAST"]:
		if only == "" or only == part:
			pt.log_line("--- " + part)
			await call("_" + part.to_lower())
			ev.on = false
			_drop_all()
			ev._ready_at.clear()


func _i(key: String) -> int:
	return (tr.turnings[key] as Turning).i


func _van(i: int, speed := 0.0, side := 2.4) -> void:
	var c := pt.camper()
	var f := lane.forward(i)
	c.freeze = false
	c.global_transform = Transform3D(Basis.looking_at(Vector3(f.x, 0, f.z), Vector3.UP), lane.point(i) - lane.right(i) * side + Vector3.UP * 0.8)
	c.linear_velocity = f * speed
	c.angular_velocity = Vector3.ZERO
	c.set_parking_brake(speed == 0.0)
	c.snap_visuals()
	c.reset_physics_interpolation()


func _both_in() -> void:
	if pt.p1().seat == null:
		await pt.seat_p1_driver()
	if pt.p2().seat == null:
		pt.p2().enter_seat(pt.camper(), pt.camper().seat_nodes["passenger"], "passenger")
	await pt.wait(0.3)


func _up() -> Array:
	return ev.standing.map(func(j: KnotPuzzle) -> String: return j.turning.key).filter(func(k: String) -> bool: return k in ROW)


func _drop_all() -> void:
	for j: KnotPuzzle in ev.standing + ev._old:
		tr.drop_jam(j)
	ev.standing.clear()
	ev._old.clear()
	ev._of.clear()


## Over as if they had waved everybody out of it: only what comes after is asked here.
func _solved(at: String) -> void:
	var j := ev.standing_at(at)
	j.moved = 1
	for c in j.cars:
		j._store(c)
	j.on = false
	await pt.wait(1.0)


## On the way to the windmill, as the story has it after P2's house.
func _begin_way() -> void:
	st.opening_mode = false
	st.index = st.index_of("to_windmill")
	for k in ["knot_now", "knot_is", "knot_birch", "knot_gate", "windmill_power"]:
		st.flags.erase(k)
	for k in ["knot_seen", "knot_drive", "knot_fields"]:
		st.flags[k] = true
	_drop_all()
	ev._ready_at.clear()
	ev._again.clear()
	ev._rest = 0.0
	ev.set("driven", 999.0)
	ev._deal_all()
	tr.flow = true
	ev._on_t = 99.0
	ev.on = true


func _pick() -> void:
	await _both_in()
	_van(_i("p2") + 8)
	_begin_way()
	var last := ""
	var seen := {}
	for n in 5:
		_van(_i("p2") + 8)
		await pt.wait(6.0)
		var up := _up()
		pt.check(up.size() == 1, "drive %d: one jam stands between P2's house and the windmill (%s; %s)" % [n + 1, up, ev.why])
		if up.size() != 1:
			return
		pt.check(up[0] != last, "drive %d: at %s, last time at %s" % [n + 1, up[0], last])
		last = up[0]
		seen[last] = true
		var j := ev.standing_at(last)
		if n == 0:
			pt.check(j.optional == (last in KnotEvents.MAY), "the way to the windmill: %s %s" % [last, "may be driven round" if j.optional else "has to be solved"])
		_van(_i(last) - 30)
		await pt.wait(1.5)
		await pt.shot("r3_%d_jam_%s" % [n + 1, last])
		await _solved(last)
		pt.check(_up().is_empty(), "solved: none on the rest of the way (%s)" % [_up()])
		if last != "gate":
			_van(_i(ROW[ROW.find(last) + 1]) - 30)
			await pt.wait(1.5)
			await pt.shot("r3_%d_free_%s" % [n + 1, ROW[ROW.find(last) + 1]])
			pt.check(_up().is_empty(), "nor in front of the next side road (%s)" % [_up()])
		_van(_i("mill") - 4)
		await pt.wait(5.0)               # long enough to get the next one's cars ready
		if n == 0:
			_van(_i("p2") + 8)
			await pt.wait(8.0)
			pt.check(_up().is_empty(), "back at once: none before two minutes of driving (%.0f s so far)" % float(ev.get("driven")))
			_van(_i("mill") - 4)
			await pt.wait(1.0)
		ev.set("driven", 999.0)           # the two minutes, shortened
	pt.check(seen.size() >= 3, "five drives, %d different places: %s" % [seen.size(), seen.keys()])


## A page of the journal read: a fresh world, and what the save says.
func _read(flags: Dictionary, at: int) -> String:
	ev.on = false
	_drop_all()
	ev._ready_at.clear()
	_van(at)
	ev._deal_all()
	var d := st.to_dict()
	d["flags"] = flags
	d["opening_mode"] = false
	d["objective"] = "to_windmill"
	st.from_dict(JSON.parse_string(JSON.stringify(d)))
	ev.set("driven", 999.0)
	ev._on_t = 0.0
	ev.on = true
	await pt.wait(3.0)
	var up := _up()
	return "" if up.is_empty() else ",".join(up)


func _save() -> void:
	await _both_in()
	_begin_way()
	var base := {"knot_seen": true, "knot_drive": true, "knot_fields": true}
	var at := _i("p2") + 8
	var got := []
	for n in 6:
		got.append(await _read(base.merged({"knot_now": "hill", "knot_is": "ahead"}), at))
	pt.check(got.all(func(k: String) -> bool: return k in ROW and k != "hill"), "the same page six times: one each, never the one it remembers (%s)" % [got])
	pt.check(range(1, 6).all(func(n: int) -> bool: return got[n] != got[n - 1]), "and never twice running (%s)" % [got])
	for k: String in ["orchard", "birch"]:
		var same := await _read(base.merged({"knot_now": k, "knot_is": "met"}), _i(k) - 32)
		pt.check(same == k, "a page read beside %s: the same one stands there (%s; %s)" % [k, same, ev.why])
		if same == k:
			pt.check(ev.standing_at(k).optional == (k == "orchard"), "and it is the same kind of thing")
	pt.check(await _read(base.merged({"knot_now": "birch", "knot_is": "over", "knot_birch": true}), _i("hill")) == "", "solved on this drive: none when the page is read")
	pt.check(await _read(base.merged({"knot_birch": true}), _i("hill")) == "", "an old save, birch solved, on the way: that was it")
	pt.check(str(st.flags.get("knot_now", "")) == "birch", "and it is remembered as last time's (%s)" % [st.flags.get("knot_now", "-")])
	var old := await _read(base.duplicate(), at)
	pt.check(old in ROW, "an old save at P2's house knows of no jam yet: one stands (%s)" % old)
	var later := await _read(base.merged({"knot_birch": true, "knot_gate": true, "windmill_power": true}), at)
	pt.check(later == "" or (later in ROW and later != "gate"), "an old save after the windmill: at most one, not at the gate (%s)" % later)
	var kept: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.collect(pt.boot)))["story"]["flags"]
	pt.check(kept.get("knot_now") == st.flags.get("knot_now") and kept.get("knot_is") == st.flags.get("knot_is"), "what is written down: %s, %s" % [kept.get("knot_now"), kept.get("knot_is")])


func _drive() -> void:
	await _both_in()
	var c := pt.camper()
	c.fuel = 40.0
	if not c.engine_on:
		c.toggle_engine()
	for e in tr.entries:
		(e["car"] as TrafficCar).set_active(true)
	_van(_i("p2") + 8)
	_begin_way()
	for k: String in ev._ready_at.keys():         # the first of the row: the longest way after it
		if k in ROW:
			ev._ready_at.erase(k)
	ev._deal("birch")
	await pt.wait(3.0)
	pt.check(_up() == ["birch"], "the first junction it is (%s; %s)" % [_up(), ev.why])
	_van(_i("birch") - 45)
	await pt.wait(2.0)
	await pt.shot("r3_jam")
	await _solved("birch")
	await pt.wait(6.0)
	await pt.tap(KEY_SPACE)
	var t := {"s": 0.0, "moving": 0.0}
	var passed := {}
	var jams := {}
	var met := {}
	var look := func() -> bool:
		t["s"] += 1.0 / 60.0
		t["moving"] += 1.0 / 60.0 if c.linear_velocity.length() > 2.0 else 0.0
		for k: String in _up():
			jams[k] = true
		var i := int(lane.nearest(c.global_position.x, c.global_position.z)["index"])
		for k: String in ROW:
			if not passed.has(k) and i >= _i(k):
				passed[k] = t["moving"]
		for e in tr.entries:
			var o: TrafficCar = e["car"]
			if o.active and o.visible and o._pos.distance_to(c.global_position) < 40.0:
				met[o.name] = true
		return false
	await pt.drive_until(lane, _i("mill") - 20, look, 300.0)
	var end: float = t["moving"]
	var i := int(lane.nearest(c.global_position.x, c.global_position.z)["index"])
	pt.check(i >= _i("mill") - 24, "the van gets to the windmill (sample %d of %d)" % [i, _i("mill")])
	pt.check(jams.is_empty(), "no other jam all the way (%s)" % [jams.keys()])
	pt.check(met.size() >= 3, "the road is not empty: %d cars met" % met.size())
	for k: String in ROW:
		if passed.has(k):
			pt.log_line("CLEAR after %s: %.0f s of driving to the windmill (%d m)" % [k, end - float(passed[k]), (_i("mill") - _i(k)) * 2])
	pt.log_line("CLEAR from birch to the windmill %.0f s driving, %.0f s in all" % [end, t["s"]])
	await pt.shot("r3_clear")


func _repeat() -> void:
	_begin_way()
	var n := 0
	for k in 200:
		st.flags.erase("knot_fields")
		ev._due.erase("fields")
		_drop_all()
		ev._stand_up(ev._puzzle("easy", 0, "fields"), false)
		ev.on = false
		ev.standing_at("fields").on = false
		ev._tend()
		n += 1 if ev._due.get("fields", false) else 0
	pt.check(n > 50 and n < 110, "the jam after the station, solved for the first time: comes again on %d of 200 later drives (4 in 10)" % n)


func _two() -> void:
	_drop_all()
	ev._stand_up(ev._puzzle("medium", 0, "gate"), false)       # one that waits for the players, a friend beside it
	ev._stand_up(ev._puzzle("easy", 0, "hill"), true)
	var a := ev.standing_at("gate")
	var b := ev.standing_at("hill")
	await pt.place_player(pt.p1(), a.spot(-9.0, 9.0) + Vector3.UP * 2.0, 0.0)
	await pt.place_player(pt.p2(), b.spot(-9.0, 16.0) + Vector3.UP * 2.0, 0.0)
	a.idle = KnotEvents.HELPLESS - 5.0       # the wait itself, shortened
	b.idle = KnotEvents.HELPLESS - 5.0
	pt._ts_set(3.0)
	var s := 0
	while b.on and s < 90:
		await pt.wait(5.0)
		s += 5
	pt._ts_set(1.0)
	pt.check(ev.now == a or not b.on, "P1 is the nearer one to his jam")
	pt.check(not b.on, "P2's jam is sorted out by its drivers while P1 stands at another (%d s, still %d)" % [s, b.knotted()])
	pt.check(a.on, "P1's still waits for him: it has to be solved")


func _climb() -> void:
	await _both_in()
	tr.flow = true
	for e in tr.entries:
		(e["car"] as TrafficCar).set_active(true)
	for i: int in ([700, 1100, 1300] if OS.get_environment("R3_AT") == "" else [int(OS.get_environment("R3_AT"))]):
		_van(i)
		await pt.wait(8.0)
		var past := {}
		for k in 90:
			await pt.wait(0.5)
			for e in tr.entries:
				var o: TrafficCar = e["car"]
				if o.active and o.visible and o.speed > 3.0 and o._pos.distance_to(pt.camper().global_position) < 60.0:
					past[o.name] = true
		pt.log_line("CLIMB sample %d, %d m from works, %d m from P2's: %d cars past in 45 s" % [i, (i - _i("works")) * 2, (_i("p2") - i) * 2, past.size()])
		pt.check(past.size() >= 2, "sample %d: the road is not empty there (%d cars)" % [i, past.size()])


func _fast() -> void:
	await _both_in()
	var c := pt.camper()
	tr.flow = true
	for e in tr.entries:
		(e["car"] as TrafficCar).set_active(true)
	for way: float in ([0.9, -0.9] if OS.get_environment("R3_SIDE") == "" else [float(OS.get_environment("R3_SIDE"))]):
		tr._drive_t = 61.0
		tr._surprise_rest = 0.0
		tr.last_surprise = 0
		tr.surprise_car = null
		var i := 470.0
		for k in 300:                     # along at 11 m/s, a look to one side
			pt.p1()._seat_yaw = way
			_van(int(i), 11.0)
			await pt.wait(0.1)
			i += 0.55
			if tr.last_surprise != 0:
				break
		pt.p1()._seat_yaw = 0.0
		var car := tr.surprise_car
		pt.check(car != null, "a look to the %s: a fast one comes" % ["left" if way > 0.0 else "right"])
		if car == null:
			continue
		var fast := car.cruise
		var own := _own_pace(car)
		pt.log_line("%s: %.1f m/s, its own pace %.1f" % [car.name, fast, own])
		_van(int(i), 0.0, 8.0)                # beside the road: it only has to come by
		c.freeze = true
		var before := true
		var m := -999.0
		var s := 0.0
		while s < 85.0 and m < 150.0 and car.active and car.spur == TrafficCar.Spur.NONE:
			await pt.wait(0.5)
			s += 0.5
			m = (car.progress - float(lane.nearest(c.global_position.x, c.global_position.z)["index"])) * float(car.direction) * Route.SAMPLE_SPACING
			before = before and (m > 0.0 or absf(car.cruise - fast) < 0.01)
			if fmod(s, 10.0) < 0.1:
				pt.log_line("%2.0f s: %.0f m past the van, %.1f m/s, wants %.1f" % [s, m, car.speed, car.cruise])
		c.freeze = false
		await pt.wait(1.0)
		pt.check(m >= 150.0, "it came by and is %.0f m on after %.0f s" % [m, s])
		pt.check(before, "still at %.1f m/s until it had come by" % fast)
		pt.check(absf(car.cruise - _own_pace(car)) < 0.6, "past the van it drives at its own pace again (%.1f, own %.1f)" % [car.cruise, _own_pace(car)])


func _own_pace(c: TrafficCar) -> float:
	var was := c.cruise
	c.set_temper(c.temper)
	var own := c.cruise
	c.cruise = was
	return own
