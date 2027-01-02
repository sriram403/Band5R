extends RefCounted
## The timber lorry in the hairpin (toys/TightBend), easy, medium and hard: toy_bend_easy/r3_bend, r3_bend, toy_bend_hard/r3_bend.
## Nothing set: the geometry of that level (FIT), then it is played to its end (EASY, TIGHT, HARD).
## Other parts, each from a fresh map: PART=WIDE, FORCE, BACK, VAN, ONE (medium), LAZY (hard: only signs, no hands on the tail).
## Planted faults: bend_ghost (he drives through things), bend_rigid (the trailer does not cut the corner).

var y
var pt: PlayTest
var p: PlayerRig
var q: PlayerRig
var c: Camper


func run(test: PlayTest) -> void:
	pt = test
	y = pt.boot.world.get_node("TightBend")
	p = pt.p1()
	q = pt.p2()
	c = pt.camper()
	pt.plain_e = true
	await pt.p2_pad()
	await pt.until(func() -> bool: return y.ready_now, 5.0)
	pt.check(y.ready_now and y.against != null and y.state == 0, "he stands stuck against something real: %s" % (y.against.name if y.against != null else "nothing"))
	var level: int = y.level
	pt.check(level == (0 if pt.boot.gym.ends_with("_easy") else 2 if pt.boot.gym.ends_with("_hard") else 1), "level %d on %s" % [level, pt.boot.gym])
	var part := OS.get_environment("PART")
	for name: String in ([part] if part != "" else ["FIT", ["EASY", "TIGHT", "HARD"][level]]):
		pt.log_line("---- " + name)
		var t := pt.gms()
		await call("_" + name.to_lower())
		pt.log_line("%s took %.0f s of the game" % [name, (pt.gms() - t) / 1000.0])
	pt.release_all()


# --- with keys and stick, as the players do -------------------------------------

## Stands so that he sees it, points, lets go. "on" / "back" from beside the tail; the sides from behind it.
func _sign(who: PlayerRig, what: String, at_cab := false) -> void:
	var part: Node3D = y.cab if at_cab else y.tail
	var far := 3.1 if at_cab else 6.0
	var from: Vector3 = part.to_global(Vector3(0.5, 0, far + 2.6) if not at_cab else Vector3(0.5, 0, -far - 2.6))
	if what == "back" and not at_cab:          # not in his way
		from = part.to_global(Vector3(5.0, 0, 3.0))
	from.y = Landscape.ground(from.x, from.z) + 0.1
	if who.global_position.distance_to(from) > 0.8:
		await pt.place_player(who, from, 0.0)
	await pt.look_at_point(who, part.global_position + Vector3.UP * 1.7)
	await pt.physics_frames(6)
	if not who.prompt_text.contains("signal"):
		pt.log_line("no sign possible from there: '%s', he looks at %s" % [who.prompt_text, who.current_target])
	var dir: Vector2 = {"on": Vector2(0, 1), "back": Vector2(0, -1), "left": Vector2(-1, 0), "right": Vector2(1, 0)}[what]
	if who == p:
		pt.key(KEY_E, true)
		await pt.physics_frames(8)
		pt.mouse(dir * 90.0 / p.dev.look_sensitivity)
		await pt.physics_frames(8)
		pt.key(KEY_E, false)
	else:
		pt.pad_button(JOY_BUTTON_X, true)
		await pt.physics_frames(8)
		pt.pad_axis(JOY_AXIS_RIGHT_X, dir.x)
		pt.pad_axis(JOY_AXIS_RIGHT_Y, dir.y)
		await pt.physics_frames(18)
		pt.pad_button(JOY_BUTTON_X, false)
		await pt.physics_frames(2)
		pt.pad_axis(JOY_AXIS_RIGHT_X, 0.0)
		pt.pad_axis(JOY_AXIS_RIGHT_Y, 0.0)
	await pt.physics_frames(4)


func _stands() -> void:
	await pt.until(func() -> bool: return y.order == 0 or y.state == 2, 8.0)


## On, and on, until he is round or stands against the same thing for the third time.
func _on(who: PlayerRig, most := 14) -> bool:
	var same := 0
	for k in most:
		if y.state == 2:
			return true
		var from: float = y.along
		await _sign(who, "on")
		await _stands()
		pt.log_line("on %d: %.1f m in, %.1f out, against %s: '%s'" % [k, y.along, y.off, y.against.name if y.against != null else "nothing", y.last_words])
		same = same + 1 if y.along - from < 0.1 and y.state != 2 else 0
		if same >= 3:
			return false
	return y.state == 2


func _hold(who: PlayerRig, until_: Callable, most: float) -> bool:
	if who == p:
		pt.key(KEY_E, true)
	else:
		pt.pad_button(JOY_BUTTON_X, true)
	var ok: bool = await pt.until(until_, most)
	if who == p:
		pt.key(KEY_E, false)
	else:
		pt.pad_button(JOY_BUTTON_X, false)
	await pt.physics_frames(4)
	return ok


## To stand `d` m before `at`, coming from the middle of the road.
func _before(who: PlayerRig, at: Vector3, d: float, from: Vector3, up := 0.0) -> void:
	var w := from - at
	w.y = 0.0
	var s := at + w.normalized() * d
	s.y = Landscape.ground(s.x, s.z) + 0.1
	await pt.place_player(who, s, 0.0)
	await pt.look_at_point(who, at + Vector3.UP * up)
	await pt.physics_frames(4)


func _clear_outside() -> void:
	for pole: Carryable in y.poles:
		await _before(p, pole.global_position, 1.5, y.global_position)
		var word := p.prompt_text
		await pt.tap(KEY_E)
		await pt.physics_frames(10)
		pt.check(p.held == pole, "%s comes out in the hand ('%s')" % [pole.name, word])
		await pt.place_player(p, y.world(Vector2(16.5, 6.0 + randf()), 0.1), 0.0)
		await pt.tap(KEY_X)
		await pt.physics_frames(20)
	await _push_car(q)


func _push_car(who: PlayerRig) -> void:
	var back: Vector3 = y.parked.to_global(Vector3(0, 0, 3.0))
	back.y = 0.1
	await pt.place_player(who, back, 0.0)
	await pt.look_at_point(who, y.parked.to_global(Vector3(0, 0.9, 1.9)))
	await pt.physics_frames(4)
	pt.log_line("behind the parked car: '%s'" % who.prompt_text)
	# he walks after it while he pushes
	if who == p:
		pt.key(KEY_E, true)
		pt.key(KEY_W, true)
	else:
		pt.pad_button(JOY_BUTTON_X, true)
		pt.pad_axis(JOY_AXIS_LEFT_Y, -0.6)
	await pt.until(func() -> bool: return y.parked.moved > 7.0, 20.0)
	if who == p:
		pt.key(KEY_E, false)
		pt.key(KEY_W, false)
	else:
		pt.pad_button(JOY_BUTTON_X, false)
		pt.pad_axis(JOY_AXIS_LEFT_Y, 0.0)
	pt.check(y.parked.moved > 4.0, "the parked car rolls off: %.1f m" % y.parked.moved)


func _leaves_well() -> void:
	await pt.place_player(p, y.world(Vector2(-13.0, -0.6), 0.1), 0.0)      # out of the road, to watch
	await pt.place_player(q, y.world(Vector2(17.5, -4), 0.1), 0.0)
	await pt.look_at_point(p, y.tail.global_position)
	await pt.shot("r3_bend_off_he_goes")
	pt.check(y.gift != null and is_instance_valid(y.gift), "a log comes down as a present")
	await pt.wait(3.0)
	if y.gift != null:
		pt.check(y.gift.global_position.y < 1.2, "it lies on the ground: %.2f m" % y.gift.global_position.y)
	await pt.until(func() -> bool: return y.queue.all(func(w) -> bool: return w._line_s > 120.0 or not w.active), 45.0)
	var moved: Array = y.queue.map(func(w) -> String: return "%s %.0f" % [w.kind, w._line_s])
	await pt.shot("r3_bend_end")
	pt.check(y.queue.all(func(w) -> bool: return w._line_s > 120.0 or not w.active), "the cars flow: %s" % str(moved))
	pt.check(y.at.x < -40.0, "the lorry is off down the road: %.0f m" % y.at.x)


## P2 on the pad gets the shovel and digs every heap away.
func _shovel_out(q: PlayerRig) -> void:
	await _before(q, y.shovel.global_position, 1.3, y.world(Vector2(-9, -6)))
	await pt.pad_tap(JOY_BUTTON_X)
	await pt.physics_frames(20)
	pt.check(q.held == y.shovel, "P2 has the shovel ('%s')" % q.prompt_text)
	var n := 0
	for h: Node3D in y.heaps.duplicate():
		await _before(q, h.global_position, maxf(2.3, h.big + 0.9), h.global_position * 2.0, 0.4)
		if n == 2:
			await pt.shot("r3_bend_dig")
		var was: int = y.heaps.size()
		var word := q.prompt_text
		await _hold(q, func() -> bool: return y.heaps.size() < was, 7.0)
		n += 1 if y.heaps.size() < was else 0
		if y.heaps.size() >= was:
			pt.log_line("%s stays: '%s'" % [h.name, word])
	pt.check(y.heaps.is_empty(), "every heap dug away: %d" % n)


# --- the parts -------------------------------------------------------------------

## Does it truly not fit, and truly fit once the one or the other side is clear? Every line he could be told, no signs.
func _fit() -> void:
	var start: Array = y._save()
	pt.log_line("he stands %.1f m in, %.1f out, against %s" % [y.along, y.off, y.against.name])
	var inside: Array = y.heaps.duplicate()
	var outside: Array = y.poles + ([y.parked] if y.parked != null else [])
	var rows := {"as it is": [], "inside clear": inside, "outside clear": outside, "all clear": inside + outside}
	if y.level == 0:
		rows = {"as it is": [], "all clear": inside}
	var rounds := {}
	for name: String in rows:
		rounds[name] = []
		for k in 7:
			var o := clampf(float(start[4]) + 0.9 * (k - 3), -2.7, 2.7)      # what signs can give
			var r := _through(start, o, rows[name] + y.queue)
			pt.log_line("%s, %.1f m out: %s" % [name, o, r])
			if r.begins_with("ROUND"):
				rounds[name].append(o)
	var straight_on := _through(start, start[4], y.queue)
	pt.check(not straight_on.begins_with("ROUND"), "doing nothing but 'on' does not do it: %s" % straight_on)
	match int(y.level):
		0:
			pt.check(float(start[4]) in rounds["all clear"], "with the heap away it fits on the line he has (%s)" % str(rounds["all clear"]))
		1:
			pt.check(rounds["as it is"].is_empty(), "as it stands no line gets him round (%s)" % str(rounds["as it is"]))
			pt.check(not rounds["inside clear"].is_empty(), "with the bank away a tight line does (%s)" % str(rounds["inside clear"]))
			pt.check(not rounds["outside clear"].is_empty(), "with poles and car away a wide line does (%s)" % str(rounds["outside clear"]))
			pt.check(rounds["inside clear"] != rounds["outside clear"], "and they are not the same lines")
		2:
			pt.check(rounds["all clear"].is_empty(), "with everything cleared still no line alone does (%s)" % str(rounds["all clear"]))
			var can := []
			for name: String in ["inside clear", "outside clear", "all clear"]:
				for k in 7:
					var o := clampf(float(start[4]) + 0.9 * (k - 3), -2.7, 2.7)
					var r := _through(start, o, rows[name] + y.queue, true)
					pt.log_line("%s, %.1f m out, the tail pushed: %s" % [name, o, r])
					if r.begins_with("ROUND"):
						can.append("%s %.1f" % [name, o])
			pt.check(not can.is_empty(), "with the tail pushed over by hand it goes: %s" % str(can))
	y._load(start)


func _through(start: Array, o: float, without: Array, hands := false) -> String:
	var pushed := 0.0
	y._load(start)
	var touched := {}
	var track: Array = y.track
	# back to where the bend begins first, as he would be sent
	for k in range(track.size() - 1, -1, -1):
		if float(track[k][3]) < -6.0:
			y._load(track[k])
			break
	y.off_goal = o
	for k in 1500:
		var was: Array = y._save()
		y._roll(0.04)
		for h: Array in y._hits():
			var n: Node3D = h[0]
			if n in without or n is PlayerRig:
				continue
			if n.has_meta("swept"):
				touched[String(n.name)] = true
				continue
			if hands and String(h[1]) != "cab" and pushed < 9.0:       # out with the tail, as far as it takes
				var ok := false
				y._load(was)
				for j in 30:
					pushed += 0.06
					y.pull = y.pull.rotated(-0.06 / y.axle_m)
					if not _meets(without) and j > 5:
						ok = true
						break
				if ok:
					break
			return "%s (%s) at %.0f degrees, pushed %.1f m" % [n.name, h[1], rad_to_deg(y.along / y.R), pushed]
		if (y.at - y.pull * y.axle_m).x < -5.0 and (y.at - y.pull * y.axle_m).y < 0.0:
			return "ROUND " + str(touched.keys()) + (", pushed %.1f m" % pushed if hands else "")
	return "?"


func _meets(without: Array) -> bool:
	return y._hits().any(func(h: Array) -> bool: return not h[0] in without and not h[0] is PlayerRig and not h[0].has_meta("swept"))


## Easy: P2 takes the shovel to the one heap, P1 waves him on.
func _easy() -> void:
	await _sign(p, "on")
	await _stands()
	pt.check(y.state != 2 and y.against in y.heaps, "the heap stops him: '%s'" % y.last_words)
	await _shovel_out(q)
	await pt.place_player(q, y.world(Vector2(17, -4), 0.1), 0.0)
	var ok := await _on(p)
	pt.check(ok, "round after %d signs, swept %s" % [y.signs, y.swept])
	if ok:
		await _leaves_well()


## P1 on the keyboard pulls the poles, P2 on the pad rolls the car off and signs.
func _wide() -> void:
	await pt.shot("r3_bend_start")
	await _clear_outside()
	await pt.obs_shot("r3_bend_above", Vector3(22, 26, 14), Vector3(0, 0, 2))
	for k in 3:
		await _sign(q, "back")
		await _stands()
	pt.log_line("backed to %.1f m" % y.along)
	for k in 2:
		await _sign(q, "right")
	pt.check(y.off_goal > 1.5, "'Right' from behind the tail is wider: %.1f m" % y.off_goal)
	await pt.shot("r3_bend_guide")
	var ok := await _on(q)
	pt.check(ok, "round on the wide line, %d signs, %d scratches, swept %s" % [y.signs, y.scratches, y.swept])
	pt.check(y.scratches == 0, "without a scratch")
	if ok:
		await pt.obs_shot("r3_bend_free", Vector3(-22, 9, 6), Vector3(-6, 1, -7))
		await _leaves_well()


## P2 on the pad digs the bank away, P1 on the keyboard signs.
func _tight() -> void:
	await _shovel_out(q)
	await pt.place_player(q, y.world(Vector2(17, -4), 0.1), 0.0)
	for k in 3:
		await _sign(p, "back")
		await _stands()
	while y.off_goal > -0.5 and y.signs < 12:
		await _sign(p, "left")
	pt.check(y.off_goal < 0.0, "'Left' from behind the tail is tighter: %.1f m" % y.off_goal)
	var ok := await _on(p)
	pt.check(ok, "round on the tight line, %d signs, %d scratches, swept %s" % [y.signs, y.scratches, y.swept])
	if ok:
		await pt.shot("r3_bend_tight_free")
		await _leaves_well()


## The silly way: nothing is cleared, he is only told to go on. It costs paint and a snowman, and it ends.
func _force() -> void:
	var at := {}
	for k in 60:
		if y.state == 2:
			break
		await _sign(p, "on")
		await _stands()
		var n: String = y.against.name if y.against != null else "nothing"
		if not at.has(n):
			at[n] = y.last_words
			pt.log_line("against %s at %.1f m: '%s'" % [n, y.along, y.last_words])
	pt.check(y.scratches > 0 or y.heaps.size() < 6, "told on and on he pushes through: %d scratches, %d heaps left" % [y.scratches, y.heaps.size()])
	pt.check(y.state == 2, "and gets round in the end, %d signs (%.1f m in, against %s)" % [y.signs, y.along, y.against.name if y.against != null else "nothing"])
	pt.log_line("swept: %s" % str(y.swept))
	await pt.obs_shot("r3_bend_forced", Vector3(6, 16, -24), Vector3(0, 0, -2))


## Back, with cars behind him; the wrong signs; a person in the way; the tail shoved by hand.
func _back() -> void:
	var w = y.queue[0]
	var was: Vector3 = w.global_position
	var from: float = y.along
	for k in 4:
		await _sign(p, "back")
		await _stands()
		await pt.wait(3.5)
	pt.check(y.along < from - 2.0, "he backs: %.1f to %.1f m" % [from, y.along])
	pt.check(w.global_position.distance_to(was) > 1.0, "the one behind him makes room: %.1f m" % w.global_position.distance_to(was))
	var gap: float = JunctionJam.gap_of(JunctionJam.box_of(w), JunctionJam.box_of(y.tail))
	pt.check(gap > 0.0, "and never touches the logs: %.2f m" % gap)
	# somebody stands before the bumper
	await pt.place_player(q, y.cab.to_global(Vector3(0, 0.1, -4.3)), 0.0)
	var before: Vector3 = y.cab.global_position
	await _sign(p, "on")
	await pt.wait(2.0)
	pt.check(y.cab.global_position.distance_to(before) < 1.5 and y.last_words.contains("Somebody"), "nobody is run over: %.2f m, '%s'" % [y.cab.global_position.distance_to(before), y.last_words])
	await pt.place_player(q, y.world(Vector2(17, -4), 0.1), 0.0)
	# the tail, by hand
	var side: Vector3 = y.tail.to_global(Vector3(2.5, 0.1, 4.6))
	side.y = 0.1
	await pt.place_player(p, side, 0.0)
	await pt.look_at_point(p, y.tail.to_global(Vector3(1.45, 1.3, 4.6)))
	await pt.physics_frames(4)
	var word := p.prompt_text
	await pt.shot("r3_bend_shove")
	var end: Vector3 = y.tail.to_global(Vector3(0, 0, 6))
	await _hold(p, func() -> bool: return y.shoved > 0.45, 6.0)
	pt.check(y.tail.to_global(Vector3(0, 0, 6)).distance_to(end) > 0.3, "the tail slides over by hand ('%s'): %.2f m" % [word, y.tail.to_global(Vector3(0, 0, 6)).distance_to(end)])


## The van as a plough: P1 drives it into the bank.
func _van() -> void:
	await pt.place_player(p, y.world(Vector2(17, -4), 0.1), 0.0)
	await pt.seat_p1_driver()
	await pt.engine_on()
	var n: int = y.heaps.size()
	var h: Node3D = y.heaps[-1]
	# set back to a run-up in the free half of the exit (the drive there is not what is tested)
	c.freeze = false
	var from: Vector3 = y.world(Vector2(-9.0, -7.0), 0.75)
	var place := h.global_position
	var to := place - from
	to.y = 0.0
	c.global_transform = Transform3D(Basis.looking_at(to.normalized(), Vector3.UP), from)
	c.linear_velocity = Vector3.ZERO
	await pt.physics_frames(20)
	c.parking_brake = false
	pt.key(KEY_W, true)
	await pt.until(func() -> bool: return y.heaps.size() < n, 8.0)
	pt.key(KEY_W, false)
	pt.key(KEY_S, true)
	await pt.wait(1.0)
	pt.key(KEY_S, false)
	pt.check(y.heaps.size() < n, "the van takes a heap with it: %d of %d left, %.1f m/s" % [y.heaps.size(), n, c.linear_velocity.length()])
	await pt.obs_shot("r3_bend_van", Vector3(-14, 7, -16), place)


## Alone: one player does it all, by foot and hand.
func _one() -> void:
	for h: Node3D in y.heaps.duplicate():
		await _before(p, h.global_position, 2.2, h.global_position * 2.0, 0.12)
		var was: int = y.heaps.size()
		pt.log_line("before a heap: '%s', size %.2f" % [p.prompt_text, h.size])
		await _hold(p, func() -> bool: return y.heaps.size() < was, 9.0)
	pt.check(y.heaps.is_empty(), "the whole bank kicked away by foot: %d left" % y.heaps.size())
	for k in 3:
		await _sign(p, "back")
		await _stands()
	while y.off_goal > -0.5 and y.signs < 12:
		await _sign(p, "left")
	pt.check(await _on(p), "one alone gets him round, %d signs" % y.signs)


## Hard: bank and outside cleared, back as far as the cars behind let him, wide; where the trailer meets the rock both put
## their hands on the tail; then on.
func _hard() -> void:
	await _shovel_out(q)
	await _clear_outside()
	await _shunt(true)


func _lazy() -> void:
	await _shovel_out(q)
	await _clear_outside()
	await _shunt(false)


func _shunt(hands: bool) -> void:
	await _sign(p, "back")
	await _stands()
	while y.off_goal < 2.1 and y.signs < 12:
		await _sign(p, "right")
	var pushes := 0
	for k in 40:
		if y.state == 2:
			break
		var from: float = y.along
		await _sign(p, "on")
		await _stands()
		pt.log_line("on %d: %.1f m in, %.1f out, against %s: '%s'" % [k, y.along, y.off, y.against.name if y.against != null else "nothing", y.last_words])
		if y.against != null and String(y.against.name) == "Rock" and hands:
			pushes += 1
			await _both_push()
		elif y.along - from < 0.05 and y.state != 2 and not hands:
			break
	if hands:
		pt.check(pushes > 0 and y.shoved > 0.3, "it took hands on the tail: %d times, %.1f m" % [pushes, y.shoved])
		pt.check(y.state == 2, "round, %d signs, %d scratches, swept %s" % [y.signs, y.scratches, y.swept])
		if y.state == 2:
			await _leaves_well()
	else:
		pt.check(y.state != 2 and String(y.against.name) == "Rock", "signs alone end at the rock: '%s'" % y.last_words)


## Both at the inner side of the tail's end, E and X held, for a second and a half.
func _both_push() -> void:
	var b: float = y.tail.body_half
	for who: PlayerRig in [p, q]:
		var z := b - (0.9 if who == p else 2.1)
		var at: Vector3 = y.tail.to_global(Vector3(-2.35, 0.1, z))
		at.y = Landscape.ground(at.x, at.z) + 0.1
		await pt.place_player(who, at, 0.0)
		await pt.look_at_point(who, y.tail.to_global(Vector3(-1.45, 1.3, z)))
	await pt.physics_frames(4)
	var was: float = y.shoved
	if pt.shots_dir != "" and was < 0.1:
		await pt.shot("r3_bend_both_push")
	var words := "%s / %s" % [p.prompt_text, q.prompt_text]
	pt.key(KEY_E, true)
	pt.pad_button(JOY_BUTTON_X, true)
	await pt.wait(1.5)
	pt.key(KEY_E, false)
	pt.pad_button(JOY_BUTTON_X, false)
	await pt.physics_frames(4)
	pt.log_line("pushed %.2f m ('%s')" % [y.shoved - was, words])
