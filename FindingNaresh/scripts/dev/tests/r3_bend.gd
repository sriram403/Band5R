extends RefCounted
## The timber lorry in the hairpin (toys/TightBend), easy, medium and hard: toy_bend_easy/r3_bend, r3_bend, toy_bend_hard/r3_bend.
## Nothing set: the geometry of that level (FIT), then it is played to its end (EASY, TIGHT, HARD).
## Other parts, each from a fresh map: PART=WIDE, FORCE, BACK, VAN, ONE (medium), LAZY (hard, one side cleared and
## only signs), ALL (hard, both sides cleared and the widest line, no hands).
## Planted faults: bend_ghost (he drives through things), bend_rigid (the trailer does not cut the corner),
## bend_anyway (told back he breaks what is before him), bend_spin (his wheels dig a heap away), bend_blind (he needs nobody
## in front), bend_no_haul (hard: he doesn't come along while hands push his tail).

var y
var pt: PlayTest
var p: PlayerRig
var q: PlayerRig
var c: Camper
var pushed_with := 0.0            ## m the tail went in one go, at most
var came_with := 0.0              ## m he came along meanwhile, without another sign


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
		if name in ["EASY", "TIGHT", "HARD"] and pt.shots_dir != "":       # as it stands, seen by one before him and one behind
			await pt.place_player(p, y.world(Vector2(15.5, -5.0), 0.1), 0.0)
			await pt.place_player(q, y.world(Vector2(-14.0, 2.6), 0.1), 0.0)
			await pt.look_at_point(p, y.cab.global_position + Vector3.UP * 1.2)
			await pt.look_at_point(q, y.tail.global_position + Vector3.UP * 1.6)
			await pt.shot("r3_bend_%s_view" % name.to_lower())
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
	if at_cab and what == "on":               # before him on the road, with room to walk back
		from = y.world(y.spot_on(y.along + 11.0, 0.3))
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
func _on(who: PlayerRig, most := 14, at_cab := false) -> bool:
	var same := 0
	for k in most:
		if y.state == 2:
			return true
		var from: float = y.along
		if y.has["eyes"] and not at_cab:
			await _walk_ahead(q if who == p else p)
		await _sign(who, "on", at_cab)
		await _stands()
		pt.log_line("on %d: %.1f m in, %.1f out, against %s: '%s'" % [k, y.along, y.off, y.against.name if y.against != null else "nothing", y.last_words])
		same = same + 1 if y.along - from < 0.1 and y.state != 2 else 0
		if same >= 3:
			return false
	return y.state == 2


## The other one, in the road before the bumper: walks on round the bend as he comes.
func _walk_ahead(who: PlayerRig) -> void:
	var to: Vector3 = y.world(y.spot_on(y.along + 11.0, 0.3), 0.1)
	if who.global_position.distance_to(to) > 7.5:
		await pt.place_player(who, to, 0.0)
	elif who.global_position.distance_to(to) > 0.8:
		await _walk(who, to, "ahead of the lorry")
	if not y.seen():                  # on the wide line his cab points outwards: over to where he looks
		var before: Vector3 = y.cab.to_global(Vector3(0, 0, -8.0))
		before.y = 0.1
		await _walk(who, before, "before his windscreen")


func _walk(who: PlayerRig, to: Vector3, what: String, near := 0.5) -> bool:
	return await pt.walk_to(who, to, what, near, 12.0) if who == p else await pt.pad_walk_to(who, to, near, 12.0)


## On the road round the bend from `a` to `b` degrees.
func _walk_round(who: PlayerRig, a: float, b: float, r: float) -> bool:
	var s := -signf(a - b) * 20.0
	var d := a
	while (d - b) * s < 0.0:
		if not await _walk(who, y.world(y.round_at(d, r), 0.1), "%.0f degrees round" % d, 0.7):
			return false
		d += s
	return true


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
	# on the outer side, by the rail: on hard the cab's nose stands against the car
	var there := await _walk_round(who, 170.0, 105.0, 9.5) if who.held == null else false
	there = there and await _walk(who, y.parked.to_global(Vector3(2.0, 0, -3.0)), "before the parked car") and await _walk(who, y.parked.to_global(Vector3(2.0, 0, 2.8)), "round its outer side") and await _walk(who, back, "behind the parked car")
	if who.held == null:
		pt.check(there, "one walks there, behind the parked car: %.1f m off" % who.global_position.distance_to(back))
	if not there:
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
	for k in 120:
		if y.parked.moved > 7.0:
			break
		await pt.look_at_point(who, y.parked.to_global(Vector3(0, 0.9, 1.9)))      # he keeps his eyes on its back
		await pt.physics_frames(8)
		if k % 15 == 0:
			pt.log_line("pushing: %.1f m, he at %s of the car, '%s'" % [y.parked.moved, y.parked.to_local(who.global_position).snappedf(0.1), who.prompt_text])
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
	var by: Vector3 = y.shovel.global_position + (y.world(Vector2(-9, -6)) - y.shovel.global_position).normalized() * 1.3
	pt.check(await _walk(q, by, "the shovel", 0.4), "P2 walks to the shovel: %.1f m off" % q.global_position.distance_to(by))
	await pt.look_at_point(q, y.shovel.global_position)
	await pt.physics_frames(4)
	await pt.pad_tap(JOY_BUTTON_X)
	await pt.physics_frames(20)
	pt.check(q.held == y.shovel, "P2 has the shovel ('%s')" % q.prompt_text)
	var n := 0
	var all: Array = y.heaps.duplicate()
	all.reverse()                     # the one nearest to the shovel first
	for h: Node3D in all:
		var far := maxf(2.3, h.big + 0.9)
		if h == all[0]:
			var deg := rad_to_deg(atan2(h.global_position.x, h.global_position.z))
			var ok := await _walk_round(q, 170.0, deg + 15.0, 8.0)
			var to := q.global_position - h.global_position
			to.y = 0.0
			var stand := h.global_position + to.normalized() * far
			ok = ok and await _walk(q, stand, "the first heap", 0.4)
			pt.check(ok, "P2 walks round to the first heap: %.1f m off" % Vector2(q.global_position.x - stand.x, q.global_position.z - stand.z).length())
			await pt.look_at_point(q, h.global_position + Vector3.UP * 0.4)
			await pt.physics_frames(4)
		else:
			await _before(q, h.global_position, far, h.global_position * 2.0, 0.4)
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
	var goal: float = y.off_goal
	var stood: Node3D = y.against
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
	var straight_on := _through(start, start[4], [] + y.queue)
	pt.check(not straight_on.begins_with("ROUND"), "doing nothing but 'on' does not do it: %s" % straight_on)
	match int(y.level):
		0:
			var h: Node3D = y.heaps[0]
			h.size = 0.6                  # as small as his wheels get it
			h._shape()
			await pt.physics_frames(2)
			var thin := []
			for k in 7:
				var r := _through(start, clampf(float(start[4]) + 0.9 * (k - 3), -2.7, 2.7), y.queue)
				if r.begins_with("ROUND"):
					thin.append(k)
			h.size = 1.0
			h._shape()
			await pt.physics_frames(2)
			pt.check(thin.is_empty(), "what his wheels leave of the heap still stops him on every line (%s)" % str(thin))
			pt.check(float(start[4]) in rounds["all clear"], "with the heap away it fits on the line he has (%s)" % str(rounds["all clear"]))
		1:
			pt.check(rounds["as it is"].is_empty(), "as it stands no line gets him round (%s)" % str(rounds["as it is"]))
			pt.check(not rounds["inside clear"].is_empty(), "with the bank away a tight line does (%s)" % str(rounds["inside clear"]))
			pt.check(not rounds["outside clear"].is_empty(), "with poles and car away a wide line does (%s)" % str(rounds["outside clear"]))
			pt.check(rounds["inside clear"] != rounds["outside clear"], "and they are not the same lines")
		2:
			pt.check((rounds["inside clear"] + rounds["outside clear"]).is_empty(), "one side cleared is not enough here, whatever the line (%s)" % str(rounds["inside clear"] + rounds["outside clear"]))
			pt.check(rounds["all clear"].size() in [1, 2, 3], "both sides cleared only the widest lines do (%s)" % str(rounds["all clear"]))
			for name: String in ["inside clear", "outside clear"]:
				var can := []
				for k in 7:
					var o := clampf(float(start[4]) + 0.9 * (k - 3), -2.7, 2.7)
					var r := _through(start, o, rows[name] + y.queue, true)
					pt.log_line("%s, %.1f m out, the tail pushed: %s" % [name, o, r])
					if r.begins_with("ROUND"):
						can.append(o)
				pt.check(not can.is_empty(), "%s and the tail pushed over by hand: it goes (%s)" % [name, str(can)])
	y._load(start)
	y.off_goal = goal
	y.against = stood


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
	var was: float = y.heaps[0].size
	await _sign(p, "back")
	await _stands()
	pt.check(y.heaps.size() == 1 and y.heaps[0].size > was - 0.01, "sent back he leaves what is before him alone")
	for k in 7:
		await _sign(p, "on")
		await _stands()
	pt.check(y.heaps.size() == 1 and y.state != 2, "signs alone never dig it away: %s left, '%s'" % [y.heaps[0].size if not y.heaps.is_empty() else 0.0, y.last_words])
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
	var from: float = y.along
	await _sign(p, "on")
	await _stands()
	pt.check(y.along - from < 0.1 and y.last_words.contains("in front"), "with nobody before the bumper he stays: '%s'" % y.last_words)
	await pt.place_player(q, y.world(Vector2(17, -4), 0.1), 0.0)
	for k in 3:
		await _sign(p, "back")
		await _stands()
	while y.off_goal > -0.4 and y.signs < 12:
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
		await _walk_ahead(q)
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
	while y.off_goal > -0.4 and y.signs < 12:
		await _sign(p, "left")
	pt.check(await _on(p, 24, true), "one alone gets him round, %d signs" % y.signs)


## Hard: only the outside cleared, wide; where the trailer meets the bank or the rock both put their hands on the tail.
func _hard() -> void:
	await _clear_outside()
	await _shunt(true)


## Both sides cleared: twice the work, then the widest line needs no hands.
func _all() -> void:
	await _shovel_out(q)
	await _clear_outside()
	await _shunt(false)
	pt.check(y.state == 2 and y.shoved < 0.01, "all cleared and widest: round by signs alone, %d signs (against %s)" % [y.signs, y.against.name if y.against != null else "nothing"])


## One side cleared and only signs: the rock stops him, and he says what to do.
func _lazy() -> void:
	await _shovel_out(q)
	await pt.place_player(q, y.world(Vector2(17.5, -4), 0.1), 0.0)
	await _sign(p, "back")
	await _stands()
	while y.off_goal > -0.4 and y.signs < 12:
		await _sign(p, "left")
	var ok := await _on(p)
	pt.check(not ok and String(y.against.name) == "Rock", "signs alone end at the rock: '%s'" % y.last_words)
	for k in 30:
		if y.state == 2:
			break
		if y.against != null:
			await _both_push()
		await _sign(p, "on")
		await _stands()
	pt.check(q.held == y.shovel and pushed_with > 0.5, "with the shovel in the hand one pushes all the same: both together %.2f m a go" % pushed_with)
	pt.check(y.state == 2, "and it is no dead end: hands on the tail get him round, %.1f m pushed (against %s)" % [y.shoved, y.against.name if y.against != null else "nothing"])


func _shunt(hands: bool) -> void:
	await _sign(p, "back")
	await _stands()
	while y.off_goal < 2.1 and y.signs < 12:
		await _sign(p, "right")
	pt.check(y.off_goal > 2.1 and y.signs > 2, "the wide line is given by hand: %.1f m out after %d signs" % [y.off_goal, y.signs])
	var pushes := 0
	var same := 0
	for k in 40:
		if y.state == 2:
			break
		var from: float = y.along
		await _sign(p, "on")
		await _stands()
		pt.log_line("on %d: %.1f m in, %.1f out, against %s: '%s'" % [k, y.along, y.off, y.against.name if y.against != null else "nothing", y.last_words])
		same = same + 1 if y.along - from < 0.05 else 0
		if same > 3:
			break
		if y.against != null and hands:
			pushes += 1
			await _both_push()
	if hands:
		pt.check(pushes > 0 and y.shoved > 0.3, "it took hands on the tail: %d times, %.1f m" % [pushes, y.shoved])
		pt.check(came_with > 2.0, "he comes along while they push, without another sign: %.1f m in one go" % came_with)
		pt.check(y.state == 2, "round, %d signs, %d scratches, swept %s" % [y.signs, y.scratches, y.swept])
		if y.state == 2:
			await _leaves_well()


## Both at the inner side of the tail's end, E and X held, for a second and a half.
func _both_push() -> void:
	var b: float = y.tail.body_half
	for who: PlayerRig in [p, q]:
		var z := b - (0.9 if who == p else 2.1)
		var at: Vector3 = y.tail.to_global(Vector3(-2.35, 0.1, z))
		at.y = Landscape.ground(at.x, at.z) + 0.1
		if who == p and y.shoved < 0.01:
			var ok := await _walk(p, y.tail.to_global(Vector3(-2.6, 0.1, b + 1.6)), "round the tail's end") and await _walk(p, at, "the inner side of the tail", 0.4)
			pt.check(ok, "P1 walks to the inner side of the tail")
		if who.global_position.distance_to(at) > 0.6:
			await pt.place_player(who, at, 0.0)
		await pt.look_at_point(who, y.tail.to_global(Vector3(-1.45, 1.3, z)))
	await pt.physics_frames(4)
	var was: float = y.shoved
	if pt.shots_dir != "" and was < 0.1:
		await pt.shot("r3_bend_both_push")
	var words := "%s / %s" % [p.prompt_text, q.prompt_text]
	var from: float = y.along
	pt.key(KEY_E, true)
	pt.pad_button(JOY_BUTTON_X, true)
	# he comes along while they push: both step after the tail's end, to their left, until they lose it
	var still := 0
	for k in 60:
		if y.state == 2 or still > 7:
			break
		var at: float = y.along
		for who: PlayerRig in [p, q]:
			var z := b - (0.9 if who == p else 2.1)
			var l: Vector3 = y.tail.to_local(who.global_position)
			await pt.look_at_point(who, y.tail.to_global(Vector3(-1.45, 1.3, z)))
			var side := clampf((l.z - z) * 1.2, -1.0, 1.0) if absf(l.z - z) > 0.2 else 0.0
			var close := 0.5 if l.x < -2.7 else 0.0
			if who == p:
				pt.key(KEY_A, side > 0.0)
				pt.key(KEY_D, side < 0.0)
				pt.key(KEY_W, close > 0.0)
			else:
				pt.pad_axis(JOY_AXIS_LEFT_X, -side)
				pt.pad_axis(JOY_AXIS_LEFT_Y, -close)
		await pt.physics_frames(6)
		still = still + 1 if y.along - at < 0.01 else 0
	for code: int in [KEY_E, KEY_A, KEY_D, KEY_W]:
		pt.key(code, false)
	pt.pad_button(JOY_BUTTON_X, false)
	pt.pad_axis(JOY_AXIS_LEFT_X, 0.0)
	pt.pad_axis(JOY_AXIS_LEFT_Y, 0.0)
	await pt.physics_frames(4)
	pushed_with = maxf(pushed_with, y.shoved - was)
	came_with = maxf(came_with, y.along - from)
	pt.log_line("pushed %.2f m, he came along %.1f m, against %s ('%s' -> '%s' / '%s')" % [y.shoved - was, y.along - from, y.against.name if y.against != null else "nothing", words, p.prompt_text, q.prompt_text])
