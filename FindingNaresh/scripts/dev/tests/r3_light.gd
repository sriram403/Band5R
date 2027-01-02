extends RefCounted
## The hand-worked light (toys/TrafficLight), played by two: P1 on the keyboard, P2 on a controller. R3=<part> runs one part.
##   SHOUT  one on the buttons, one on the bank; every car through, then the van, then the other one is picked up
##   SOON   the light turned too soon: nose to nose; the right colour gets them out again
##   WAVE   not one button: both only wave
##   SILLY  (those four: the medium map)
##   VANOUT the van left in the way out on the far side    CLOSE  the van close up behind the queue, a driver waved back
##   GONE   both have driven on and the light says red: they help themselves      (a second reader's three, 2027-01-02)
##   EASY   the easy map to its end    HARD  the hard one to its end    MANY  the hard one, too many let in: they back out
##          buttons mashed, the sack lifted, and still every car gets through (P2 on the buttons, P1 on the bank)

var pt: PlayTest
var y: Node3D
var p: PlayerRig
var q: PlayerRig
var worst := 9.0
var worst_who := ""
var stands := {}                       ## car -> ticks it has stood at a green it can read, with a free road
var stood := ""


func run(t: PlayTest) -> void:
	pt = t
	var level: int = pt.boot.builder.level()
	pt.check(pt.boot.gym in ["toy_light", "toy_light_easy", "toy_light_hard"], "the small map is up: %s" % pt.boot.gym)
	p = pt.p1()
	q = pt.p2()
	pt.plain_e = true
	await pt.p2_pad()
	pt.get_tree().physics_frame.connect(_watch)
	var only := OS.get_environment("R3")
	var first := true
	for part: String in [["EASY"], ["SHOUT", "SOON", "WAVE", "SILLY", "VANOUT", "CLOSE", "GONE"], ["HARD", "MANY"]][level]:
		if only != "" and only != part:
			continue
		if not first:
			await _fresh()
		first = false
		y = pt.boot.world.get_node("TrafficLight")
		worst = 9.0
		worst_who = ""
		await pt.wait(0.5)
		pt.log_line("--- " + part)
		var t0 := Engine.get_physics_frames()
		await call("_" + part.to_lower())
		pt.log_line("%s: played in %.0f s" % [part, (Engine.get_physics_frames() - t0) / 60.0])
		pt.check(stood == "", "%s: nobody stands at green with a free road %s" % [part, stood])
		pt.check(worst > -0.03, "%s: nobody is inside anybody: %.2f m (%s)" % [part, worst, worst_who])
	pt.get_tree().physics_frame.disconnect(_watch)


## The whole toy again from its first moment.
func _fresh() -> void:
	y.queue_free()
	y = null
	for who: PlayerRig in [p, q]:
		if who.seat != null:
			who.force_exit = true
	await pt.physics_frames(4)
	var c := pt.camper()
	c.linear_velocity = Vector3.ZERO
	c.angular_velocity = Vector3.ZERO
	c.global_transform = pt.boot.builder.camper_spawn
	c.set_parking_brake(true)
	c.reset_physics_interpolation()
	var r: Route = pt.boot.builder.route
	preload("res://scripts/world/toys/TrafficLight.gd").build(pt.boot.world, r, int(r.nearest(0, -20)["index"]), pt.boot.builder.level())
	await pt.place_player(p, pt.boot.builder.player_spawns[0].origin, -PI * 0.5)
	await pt.place_player(q, pt.boot.builder.player_spawns[1].origin, -PI * 0.5)


func _watch() -> void:
	if not is_instance_valid(y):
		return
	var all: Array[Node3D] = []
	for c in y.cars:
		if not c.gone:
			all.append(c)
		var idle: bool = not c.gone and c.order == 0 and c.speed < 0.05 and c.free > 14.0 and c.nose() > -y.STOP - 1.0 and c.nose() < -y.STOP + 0.4 and y.seen_by(c) == y.GREEN
		stands[c] = int(stands.get(c, 0)) + 1 if idle else 0
		if stands[c] == 60 * 6 and stood == "":
			stood = c.name
			_tell_all()
	all.append(pt.camper())
	for who: PlayerRig in [p, q]:
		if who.seat == null and who.global_position.y < 1.5:
			all.append(who)
	for i in all.size():
		for k in range(i + 1, all.size()):
			if all[i].global_position.distance_to(all[k].global_position) > 13.0 or not (all[i] is TrafficCar or all[k] is TrafficCar):
				continue
			var g := JunctionJam.gap_of(JunctionJam.box_of(all[i]), JunctionJam.box_of(all[k]))
			if all[k] is PlayerRig:
				g += 0.1                       # a person is round, not a box
			if g < worst:
				worst = g
				worst_who = "%s, %s" % [all[i].name, all[k].name]


# --- what a person does

## The places are given for the medium map; the others are shorter or longer.
func _at(x: float, side: float) -> Vector3:
	var m := absf(x)
	return y.spot(signf(x) * (m * y.NARROW / 22.0 if m <= 30.0 else y.STOP + m - 37.5), side)


func _side(who: PlayerRig) -> bool:
	return who == q                        # on the controller


func _walk(who: PlayerRig, to: Vector3, near := 0.5) -> bool:
	if _side(who):
		return await pt.pad_walk_to(who, to, near)
	return await pt.walk_to(who, to, "a spot", near, 40.0)


func _use(who: PlayerRig) -> void:
	if _side(who):
		await pt.pad_tap(JOY_BUTTON_X)
	else:
		await pt.tap(KEY_E)


## Before the cabinet, the button looked at and pressed.
func _to_buttons(who: PlayerRig) -> void:
	await _walk(who, _at(-44.1, 7.6), 0.3)


func _press(who: PlayerRig, k: int) -> bool:
	await pt.look_at_point(who, y.boxes[k].global_position)
	await pt.physics_frames(6)
	var ok: bool = who.current_target == y.boxes[k]
	if not ok:
		pt.log_line("looks at %s instead ('%s')" % [who.current_target, who.prompt_text])
	await _use(who)
	await pt.physics_frames(4)
	return ok and y.state == k


## Up the bank from outside, on the left (1) or right (-1) of the lane.
func _climb(who: PlayerRig, side: float) -> void:
	await _walk(who, _at(-46.0, side * 9.0), 1.0)
	await _walk(who, _at(-20.0, side * 14.5), 1.0)
	await _walk(who, _at(1.0, side * 13.0), 1.0)
	await _walk(who, _at(3.0, side * 4.9), 0.5)


## What the one on the bank sees: is anybody in the lane, or driving into it?
func _lane_free() -> bool:
	for c in y.cars:
		if not c.gone and c.nose() > -y.STOP + 0.5 and c.u() - c.body_half < y.NARROW + 4.0:
			return false
	return true


func _left(way: int) -> int:
	return y.cars.filter(func(c: Variant) -> bool: return not c.gone and c.way == way and c.trips == 0 and c.nose() < -y.STOP + 1.0).size()


func _knock(who: PlayerRig, way: int) -> bool:
	var h: Node3D = y.heads[way]
	await _walk(who, h.to_global(Vector3(0.9, 0, 1.3)), 0.4)      # on the road's side of it
	await pt.look_at_point(who, h.global_position + Vector3.UP * 1.9)
	await pt.physics_frames(6)
	var words := who.prompt_text
	await _use(who)
	await pt.physics_frames(5)
	pt.log_line("P%d at the head: '%s'" % [who.index + 1, words])
	return not h.covered


# --- the parts

## The van stands there, its nose the way the road goes, brake on, nobody in it.
func _van_at(x: float, side: float) -> void:
	var c := pt.camper()
	c.linear_velocity = Vector3.ZERO
	c.angular_velocity = Vector3.ZERO
	c.global_transform = Transform3D(Basis.looking_at(y.along(x), Vector3.UP), y.spot(x, side) + Vector3.UP * 0.8)
	c.set_parking_brake(true)
	c.reset_physics_interpolation()
	await pt.physics_frames(30)


## Of the three that began at this end (they come back from the other one later).
func _past(far: float) -> int:
	return y.cars.slice(0, 3).filter(func(c: Variant) -> bool: return c.trips > 0 or c.u() > far).size()


func _vanout() -> void:
	await _van_at(y.STOP + 14.0, y.LANE)
	await _to_buttons(p)
	# the far queue stands beside the van: no way past it, so nobody may fill the lane for good
	await _press(p, 2)
	await pt.wait(25.0)
	await _press(p, 0)
	await _far(q)
	if y.heads[-1].covered:
		await _walk(q, _at(36.0, -3.6), 0.6)
		await _knock(q, -1)
	await _walk(q, _at(39.5, -7.5), 0.8)
	var ok: bool = await pt.until(func() -> bool: return _left(-1) == 0 and _lane_free(), 75.0)
	pt.check(ok, "the far end gets through although the van shuts this end's way out")
	if not ok:
		_tell_all()
		return
	if y.heads[1].covered:                 # the bus again: nobody here can read it
		await _walk(p, _at(-44.0, 9.4), 0.5)
		await _walk(p, _at(-39.5, 7.6), 0.5)
		pt.check(await _knock(p, 1), "P1 knocks this one clean")
		await _walk(p, _at(-39.5, 7.6), 0.5)
		await _walk(p, _at(-44.0, 9.4), 0.5)
		await _to_buttons(p)
	await _press(p, 2)
	if await pt.until(func() -> bool: return y.cars.any(func(c: Variant) -> bool: return c.way > 0 and c.passing and c.u() > y.STOP + 8.0), 40.0):
		await pt.look_at_point(q, pt.camper().global_position + Vector3.UP)
		await pt.shot("r3_light_round_van")
	ok = await pt.until(func() -> bool: return _past(y.STOP + 22.0) == 3, 60.0)
	pt.check(ok, "then this end drives round the van on the other side: %d of 3 are past it" % _past(y.STOP + 22.0))
	if not ok:
		_tell_all()


func _close() -> void:
	var last: Variant = y.cars[2]
	await _van_at(last.u() - last.body_half - 0.9 - TrafficCar.VAN_HALF - TrafficCar.VAN_MID, y.LANE)
	var c: Variant = y.cars[0]
	await _walk(p, _at(-36.0, 4.0), 0.5)
	await pt.look_at_point(p, c._pos + c._heading * (c.body_half - 0.2) + Vector3.UP * 0.85)
	await pt.physics_frames(6)
	await _sign(p, -1.0)
	pt.check(c.order != 0, "the first one is waved back, the van close behind the last")
	await _walk(p, _at(-36.0, 7.6), 0.5)
	await _to_buttons(q)
	await _press(q, 2)
	var ok: bool = await pt.until(func() -> bool: return _left(1) == 0, 30.0)
	pt.check(ok, "green: all three drive off all the same")
	if not ok:
		_tell_all()


func _gone() -> void:
	await _to_buttons(p)
	await _press(p, 0)
	await pt.until(func() -> bool: return _left(-1) == 0 and _lane_free(), 60.0)
	pt.check(_left(1) == 3, "red here: three wait")
	# the two of them have driven on
	await _van_at(y.STOP + 130.0, 9.0)
	await pt.place_player(p, y.spot(y.STOP + 126.0, 12.0), 0.0)
	await pt.place_player(q, y.spot(y.STOP + 124.0, 12.0), 0.0)
	var ok: bool = await pt.until(func() -> bool: return y.out_first == 7, 90.0)
	pt.check(ok, "nobody is there any more: they help themselves, %d of 7" % y.out_first)
	if not ok:
		_tell_all()


func _shout() -> void:
	await pt.shot("r3_light_start")
	await _to_buttons(p)
	await pt.look_at_point(p, y.boxes[1].global_position)
	await pt.shot("r3_light_buttons")
	pt.check(y.cars.all(func(c: Variant) -> bool: return c.nose() < -y.STOP + 0.3), "while it only blinks nobody drives in")
	await _climb(q, 1.0)
	pt.check(q.global_position.y > 2.4, "P2 stands on the bank: %.1f m up" % q.global_position.y)
	await pt.look_at_point(q, y.get_node("Bench").global_position + Vector3.UP * 0.4)
	await pt.shot("r3_light_bench")
	await pt.look_at_point(q, _at(34.0, -1.0))
	await pt.shot("r3_light_bank")
	pt.check(_sees(q, _at(38.0, -2.4)) and _sees(q, _at(0, 0)) and not _sees(p, _at(38.0, -2.4)) and not _sees(p, _at(5, 0)),
		"from the bank the far end and the middle are seen, from the buttons neither")
	pt.check(await _press(p, 2), "P1 presses green")
	pt.check(y.shows(1) == y.GREEN and y.shows(-1) == y.RED, "green here is red there: %d and %d" % [y.shows(1), y.shows(-1)])
	await pt.wait(5.0)
	await pt.look_at_point(q, _at(-8.0, 0))
	await pt.shot("r3_light_goes")
	pt.check(y.cars.all(func(c: Variant) -> bool: return c.way > 0 or c.nose() < -y.STOP + 0.3), "the far end waits at red")
	pt.check(await pt.until(func() -> bool: return _left(1) == 0 and _lane_free(), 50.0), "this end's three are through")
	pt.check(y.heads[-1].covered, "the lorry has thrown slush over the far head")
	pt.check(await _press(p, 0), "P1 presses red")
	await pt.wait(6.0)
	pt.check(y.shows(-1) == y.GREEN and _left(-1) == 4, "green at the far end, but nobody can read it: %d wait" % _left(-1))
	await _walk(q, _at(4.0, 13.0), 1.0)
	await _walk(q, _at(30.0, 14.0), 1.0)
	await _walk(q, _at(44.0, 7.0), 1.0)
	await _walk(q, _at(43.0, 0.0), 1.0)
	await pt.look_at_point(q, y.heads[-1].global_position + Vector3.UP * 2.5)
	await pt.shot("r3_light_snow")
	await _walk(q, _at(36.5, -3.8), 0.5)
	pt.check(await _knock(q, -1), "P2 knocks it clean on the controller")
	await _walk(q, _at(39.5, -7.5), 0.8)
	await pt.look_at_point(q, _at(34.0, -2.4))
	await pt.wait(2.5)
	await pt.shot("r3_light_bus")
	var ok: bool = await pt.until(func() -> bool: return _left(-1) == 0 and _lane_free(), 90.0)
	pt.check(ok and y.out_first == 7, "all seven are through: %d" % y.out_first)
	pt.check(y.meets == 0, "nobody met anybody: %d" % y.meets)
	pt.check(y.heads[1].covered, "the bus has covered this end's head")
	pt.check(_reds() == 0, "nobody drove in at red: %d" % _reds())
	# now their own van: P2 takes the buttons
	await _walk(p, _at(-44.0, 9.4), 0.5)
	await _walk(p, _at(-39.5, 7.6), 0.5)
	pt.check(await _knock(p, 1), "P1 knocks this one clean")
	await _walk(p, _at(-39.5, 7.6), 0.5)
	await _walk(p, _at(-44.0, 9.4), 0.5)
	await _walk(p, _at(-52.0, 8.0), 0.8)
	await _walk(q, _at(39.0, 9.0), 1.0)
	await _walk(q, _at(20.0, 14.0), 1.0)
	await _walk(q, _at(-20.0, 14.5), 1.0)
	await _walk(q, _at(-46.0, 9.0), 0.6)
	await _to_buttons(q)
	pt.check(await _press(q, 2), "P2 presses green on the controller")
	await pt.until(_lane_free, 40.0)
	pt.check(await _drive_through(), "the van drives through: %d" % y.van_through)
	pt.check(y.finished, "that was everybody")
	await _walk(q, _at(-46.0, 9.0), 0.8)
	await _walk(q, _at(-20.0, 14.5), 1.0)
	await _walk(q, _at(20.0, 14.5), 1.0)
	await _walk(q, _at(44.0, 9.0), 1.0)
	var bus: TrafficCar = y.cars[3]
	pt.check(await pt.until(func() -> bool: return not bus.gone and bus.trips > 0, 60.0), "the bus comes back")
	pt.check(await pt.until(func() -> bool: return bus.trips > 0 and bus.tune >= 0.0, 100.0), "and plays its tune as it meets them again")
	await pt.look_at_point(q, bus.global_position + Vector3.UP * 1.5)
	await pt.shot("r3_light_again")
	pt.check(CarBubble.of(bus) != null and CarBubble.of(bus).text in y.SAYS["bus_again"], "the driver knows them: '%s'" % (CarBubble.of(bus).text if CarBubble.of(bus) != null else ""))


func _soon() -> void:
	await _to_buttons(p)
	await _climb(q, 1.0)
	await _press(p, 0)
	var bus: Variant = y.cars[3]
	pt.check(await pt.until(func() -> bool: return bus.u() > -14.0, 30.0), "the bus is in the lane")
	await _press(p, 2)
	pt.check(await pt.until(func() -> bool: return y.meets > 0, 25.0), "green too soon: nose to nose")
	await pt.wait(1.0)
	await pt.look_at_point(q, bus.global_position + bus._heading * 5.0 + Vector3.UP)
	await pt.shot("r3_light_nose")
	# green here: the bus and all behind it see red and go back
	pt.check(await pt.until(func() -> bool: return bus.nose() < -y.STOP + 0.3 and bus.speed < 0.05, 60.0), "the bus sees red and backs all the way out")
	pt.check(await pt.until(func() -> bool: return _left(1) == 0 and _lane_free(), 60.0), "and this end drives through")
	await _walk(q, _at(4.0, 13.0), 1.0)
	await _walk(q, _at(30.0, 14.0), 1.0)
	await _walk(q, _at(44.0, 7.0), 1.0)
	await _walk(q, _at(36.5, -3.8), 0.5)
	pt.check(await _knock(q, -1), "the far head is clean")
	await _press(p, 1)
	var yellow: bool = y.shows(1) == y.YELLOW and y.shows(-1) == y.YELLOW
	await pt.wait(4.0)
	pt.check(yellow and bus.nose() < -y.STOP + 0.3, "yellow at both ends, the bus driver waits")
	await _walk(q, _at(39.5, -7.5), 0.8)
	await _press(p, 0)
	var through: bool = await pt.until(func() -> bool: return y.out_first == 7, 90.0)
	pt.check(through, "then the other end: %d of 7" % y.out_first)
	if not through:
		_tell_all()


## Nobody touches a button: P1 waves at this end, P2 at the other.
func _wave() -> void:
	await _walk(q, _at(-46.0, 9.0), 1.0)
	await _walk(q, _at(-20.0, 14.5), 1.0)
	await _walk(q, _at(20.0, 14.5), 1.0)
	await _walk(q, _at(44.0, 9.0), 1.0)
	await _wave_all(p, 1)
	await _wave_all(q, -1)
	pt.check(y.out_first == 7 and y.state == -1, "without a button, only by waving: %d of 7 through" % y.out_first)


func _wave_all(who: PlayerRig, way: int) -> void:
	for n in 9:
		if _left(way) == 0:
			break
		var c: Variant = null
		for o in y.cars:
			if not o.gone and o.way == way and o.nose() < -y.STOP + 1.0 and (c == null or o.u() > c.u()):
				c = o
		await pt.until(func() -> bool: return c.speed < 0.05 and c.nose() > -y.STOP - 1.5, 15.0)
		await _walk(who, y.spot(-way * (y.STOP - 2.6), way * 4.0), 0.5)
		await pt.look_at_point(who, c._pos + c._heading * (c.body_half - 0.2) + Vector3.UP * 0.85)
		await pt.physics_frames(6)
		if n == 0:
			pt.log_line("P%d before %s: '%s'" % [who.index + 1, c.name, who.prompt_text])
			await pt.shot("r3_light_wave%d" % (who.index + 1))
		await _sign(who, 1.0)
		await _walk(who, y.spot(-way * (y.STOP - 1.5), way * 4.9), 0.4)      # out of his way
		await pt.until(func() -> bool: return c.nose() > -y.STOP + 2.0, 6.0)
		await pt.until(func() -> bool: return c.u() > y.NARROW, 25.0)
	await pt.until(_lane_free, 20.0)


## E (X) held, the hand drawn down: come on. Up: back.
func _sign(who: PlayerRig, down: float) -> void:
	if _side(who):
		pt.pad_button(JOY_BUTTON_X, true)
		await pt.wait(0.15)
		pt.pad_axis(JOY_AXIS_RIGHT_Y, down)
		await pt.wait(0.5)
		pt.pad_button(JOY_BUTTON_X, false)
		await pt.physics_frames(3)
		pt.pad_axis(JOY_AXIS_RIGHT_Y, 0.0)
	else:
		pt.key(KEY_E, true)
		await pt.wait(0.15)
		pt.mouse(Vector2(0, 90.0 * down) / p.dev.look_sensitivity)
		await pt.wait(0.4)
		pt.key(KEY_E, false)
	await pt.physics_frames(4)


func _silly() -> void:
	await _to_buttons(q)
	for k in 7:
		await pt.look_at_point(q, y.boxes[k % 3].global_position)
		await pt.physics_frames(2)
		await _use(q)
	pt.check(y.mad > 0.0, "mashed: it flickers")
	await pt.wait(1.6)
	pt.check(y.cars.any(func(c: Variant) -> bool: return CarBubble.of(c) != null and CarBubble.of(c).text in y.SAYS["mash"]), "the drivers have something to say about it")
	await pt.wait(3.0)
	# the sack
	await _walk(q, _at(-44.3, 6.4), 0.3)
	await pt.look_at_point(q, y._sack_area.global_position)
	await pt.physics_frames(6)
	await _use(q)
	pt.check(not y.sack_on, "P2 lifts the sack ('%s')" % q.prompt_text)
	var seen := {}
	for k in 50:
		await pt.physics_frames(6)
		seen["%d%d" % [y.shows(1), y.shows(-1)]] = true
	await pt.shot("r3_light_sack")
	pt.check(seen.size() > 3, "the automatic is mad: %d different pictures in 5 s" % seen.size())
	await _use(q)
	pt.check(y.sack_on, "the sack is back on")
	await _to_buttons(q)
	# whatever that did: the two of them sort it out, by looking
	pt.check(await _sort_out(), "still everybody gets through: %d of 7, %d times nose to nose" % [y.out_first, y.meets])


## P2 at the buttons, P1 goes round and keeps the heads clean.
func _sort_out() -> bool:
	var t0 := Engine.get_physics_frames()
	while y.out_first < 7 and Engine.get_physics_frames() - t0 < 60 * 260:
		var want: int = y.GREEN if _left(1) > 0 or y.cars.any(func(c: Variant) -> bool: return c.way == 1 and c.inside() and not c.gone) else y.RED
		if y.state != want:
			if want == y.RED:
				await pt.until(_lane_free, 40.0)
			await _press(q, want)
		var way := 1 if want == y.GREEN else -1
		if y.heads[way].covered:
			if way < 0 and y.x_of(p.global_position) < 30.0:
				await _walk(p, _at(-46.0, -9.0), 1.0)
				await _walk(p, _at(-20.0, -14.5), 1.0)
				await _walk(p, _at(20.0, -14.5), 1.0)
				await _walk(p, _at(37.0, -7.4), 0.6)
			await _knock(p, way)
			await _walk(p, y.spot(-way * 39.5, way * 7.8), 0.8)
		await pt.wait(1.0)
	return y.out_first == 7


func _easy() -> void:
	await pt.shot("r3_easy_start")
	await _to_buttons(p)
	pt.check(await _press(p, 0), "P1 presses red: green at the far end")
	await _far(q)
	await _walk(q, _at(36.0, -3.8), 0.5)
	await pt.look_at_point(q, y.heads[-1].global_position + Vector3.UP * 2.3)
	await pt.shot("r3_easy_snow")
	pt.check(_left(-1) == 1, "he waits: his head is under snow")
	pt.check(await _knock(q, -1), "P2 knocks it clean")
	await _walk(q, _at(39.5, -7.5), 0.8)
	pt.check(await pt.until(func() -> bool: return _left(-1) == 0 and _lane_free(), 40.0), "the far end is through")
	pt.check(await _press(p, 2), "P1 presses green")
	pt.check(await pt.until(func() -> bool: return y.out_first == 3, 40.0), "all three are through: %d" % y.out_first)
	pt.check(_reds() == 0 and y.meets == 0, "nobody at red, nobody nose to nose")
	pt.check(await _drive_through() and y.finished, "the van too: that was everybody")
	await pt.shot("r3_easy_end")


## Round the outside of the bank to the far end.
func _far(who: PlayerRig) -> void:
	await _walk(who, _at(-46.0, 9.0), 1.0)
	await _walk(who, _at(-20.0, 14.5), 1.0)
	await _walk(who, _at(20.0, 14.5), 1.0)
	await _walk(who, _at(44.0, 8.0), 1.0)
	await _walk(who, _at(43.0, 0.0), 1.0)


## Over the bank and down into the passing place, to the sign.
func _to_sign(who: PlayerRig) -> void:
	await _walk(who, _at(-46.0, 9.0), 1.0)
	await _walk(who, y.spot(-30.0, 16.5), 1.0)
	await _walk(who, y.spot(0.0, 17.5), 1.0)
	await _walk(who, y.spot(0.0, 9.5), 0.8)
	await pt.look_at_point(who, y.spot(0.0, 0.0) + Vector3.UP * 1.5)
	await pt.shot("r3_hard_bay")
	await _walk(who, y.spot(0.0, 1.0), 0.35)


func _turn(who: PlayerRig, to: int) -> bool:
	for k in 2:
		if y.sign_to == to:
			break
		await pt.look_at_point(who, y.sign_area.global_position)
		await pt.physics_frames(6)
		await _use(who)
		await pt.physics_frames(4)
	return y.sign_to == to


func _in(c: Variant) -> bool:
	return c.nose() > -y.STOP + 3.0


func _in_bay(c: Variant) -> bool:
	return absf(c.nose() - y.BAY_STOP) < 0.8 and c.speed < 0.05


func _hard() -> void:
	var truck: Variant = y.cars[0]
	var bus: Variant = y.cars[3]
	await pt.shot("r3_hard_start")
	await _to_buttons(p)
	await _to_sign(q)
	pt.check(q.global_position.distance_to(y.spot(0, 0)) < 1.6, "P2 stands at the sign in the passing place")
	await _press(p, 2)
	pt.check(await pt.until(func() -> bool: return _in(truck), 20.0), "green: the lorry goes in first")
	await _press(p, 0)
	pt.check(await pt.until(func() -> bool: return _in(bus), 25.0), "red at once: the bus comes in from the other end")
	await _press(p, 1)
	pt.check(await pt.until(func() -> bool: return _in_bay(truck) and _in_bay(bus), 50.0), "both wait in the passing place")
	pt.check(y.cars.filter(func(c: Variant) -> bool: return _in(c)).size() == 2, "yellow: nobody else came in")
	await pt.look_at_point(q, bus._pos + bus._heading * 4.0 + Vector3.UP * 1.5)
	await pt.shot("r3_hard_swap")
	pt.check(await _turn(q, 1), "P2 turns the sign on the controller")
	pt.check(await pt.until(func() -> bool: return truck.said_thanks, 40.0), "the lorry drives out at the far end")
	pt.check(_in_bay(bus), "the bus waits for the other side of the sign")
	pt.check(await _turn(q, -1), "and turns it round")
	pt.check(await pt.until(func() -> bool: return bus.said_thanks, 40.0), "the bus drives out at this end")
	pt.check(y.heads[1].covered and y.heads[-1].covered, "both heads are under slush")
	# the others, one end after the other
	await _walk(p, _at(-44.0, 9.4), 0.5)
	await _walk(p, _at(-39.5, 7.6), 0.5)
	pt.check(await _knock(p, 1), "P1 knocks this one clean")
	await _walk(p, _at(-39.5, 7.6), 0.5)
	await _walk(p, _at(-44.0, 9.4), 0.5)
	await _to_buttons(p)
	await _turn(q, 1)
	await _press(p, 2)
	pt.check(await pt.until(func() -> bool: return _left(1) == 0 and _lane_free(), 90.0), "this end is through")
	await _press(p, 0)
	await _turn(q, -1)
	await _walk(q, y.spot(12.0, 0.0), 1.0)
	await _walk(q, y.spot(30.0, 0.0), 1.0)
	await _walk(q, _at(36.0, -3.6), 0.6)
	pt.check(await _knock(q, -1), "P2 knocks the far one clean")
	await _walk(q, _at(39.5, -7.5), 0.8)
	pt.check(await pt.until(func() -> bool: return y.out_first == 6, 90.0), "all six are through: %d" % y.out_first)
	pt.check(_reds() == 0, "nobody drove in at red: %d" % _reds())
	pt.check(await _drive_through() and y.finished, "the van too: that was everybody")
	if not y.finished:
		_tell_all()


## The light stays green: lorry, hatch and estate all come in, and the bus cannot get past them.
func _many() -> void:
	var bus: Variant = y.cars[3]
	await _to_buttons(p)
	await _to_sign(q)
	await _press(p, 2)
	pt.check(await pt.until(func() -> bool: return y.cars.filter(func(c: Variant) -> bool: return c.way > 0 and _in(c)).size() == 3, 40.0), "green for too long: three are in")
	await _press(p, 0)
	pt.check(await pt.until(func() -> bool: return _in_bay(bus), 50.0), "the bus is in the passing place")
	await _turn(q, -1)
	pt.check(await pt.until(func() -> bool: return y.meets > 0, 40.0), "the bus meets the two behind the lorry")
	await pt.look_at_point(q, bus._pos + bus._heading * 5.0 + Vector3.UP * 1.5)
	await pt.shot("r3_hard_many")
	pt.check(await pt.until(func() -> bool: return bus.said_thanks, 90.0), "they see red, back out, and the bus gets through")
	if not bus.said_thanks:
		_tell_all()
	await _turn(q, 1)
	pt.check(await pt.until(func() -> bool: return y.cars[0].said_thanks or _left(-1) < 2, 60.0), "and it goes on from there")


func _tell_all() -> void:
	for c in y.cars:
		pt.log_line("%s way %d u %.1f speed %.1f order %d until %.1f sees %d free %.1f ahead %s let %.1f gone %s trips %d touch %.1f" % [
			c.name, c.way, c.u(), c.speed, c.order, c.until, c.sees, c.free, c.ahead, c.let, c.gone, c.trips, c._touch_t])
	pt.log_line("P1 %.1f  P2 %.1f %s  van %.1f  state %d" % [y.x_of(p.global_position), y.x_of(q.global_position), q.global_position, y.x_of(pt.camper().global_position), y.state])


func _reds() -> int:
	var n := 0
	for c in y.cars:
		n += c.through_red
	return n


func _sees(who: PlayerRig, at: Vector3) -> bool:
	var ask := PhysicsRayQueryParameters3D.create(who.head.global_position, at + Vector3.UP * 1.2, 1, [who.get_rid()])
	var hit := who.get_world_3d().direct_space_state.intersect_ray(ask)
	return hit.is_empty() or hit["collider"] is TrafficCar


## P1 gets in and steers through with the keys.
func _drive_through() -> bool:
	await pt.seat_p1_driver()
	await pt.engine_on()
	var c := pt.camper()
	c.set_parking_brake(false)
	var shot := false
	for i in 60 * 70:
		await pt.physics_frames(1)
		var x: float = y.x_of(c.global_position)
		if x > y.STOP + 14.0:
			break
		if x > -12.0 and not shot:
			shot = true
			await pt.shot("r3_light_van")
		var to: Vector3 = y.spot(x + 9.0, y.lane_at(x + 9.0)) - c.global_position
		var a := (-c.global_basis.z).signed_angle_to(to, Vector3.UP)
		pt.key(KEY_A, a > 0.05)
		pt.key(KEY_D, a < -0.05)
		var v := c.linear_velocity.length()
		pt.key(KEY_W, v < 6.0)
	for k: Key in [KEY_W, KEY_A, KEY_D]:
		pt.key(k, false)
	pt.key(KEY_S, true)
	await pt.until(func() -> bool: return c.linear_velocity.length() < 0.5, 6.0)
	pt.key(KEY_S, false)
	await pt.physics_frames(10)
	return y.van_through == 1
