extends RefCounted
## Walk the windmill (toys/WalkingWindmill), played by two: P1 at the lever on the keyboard, P2 at the legs on a controller.
## R3=<part> runs one part.
##   ALONE   one person: TAB leaves P1 at the lever, the wind stays gentle, P2 makes a leg step
##   STONES  walked home onto its four stones, the lamp is on
##   CABLE   walked only part of the way, P1 brings it the cable's end
##   RIDE    P2 climbs up and works the lever on the walkway, P1 walks the windmill with P2 on it; then full wind: P2 flies
##   SILLY   full wind: it runs, trips or falls, over the road and onto P2, who wakes beside it; then it is walked home
## The two play with 0.2 s of delay, and see only what is there: the lean at the lever, the feet at the legs.

const TOY := preload("res://scripts/world/toys/WalkingWindmill.gd")
const DT := 1.0 / 60.0
const LATE := 12                       ## ticks P1 is behind
const STAND := 1.35                    ## m before the shin P2 butts
enum Wind { NONE, GENTLE, FULL }

var pt: PlayTest
var y: Node3D
var p: PlayerRig
var q: PlayerRig
var wind := Wind.NONE
var _wants: Array[bool] = []
var _e_down := false
var _rb_down := false
var most_lean := 0.0
var wrong_feet := 0                    ## ticks the highest foot was on the side it leans to
var looked := 0
var butts := 0
var stopped := {}                      ## cars that stood for it while it lay on the road
var by_pad := false                    ## P2 has the lever, not P1
var presses := 0                       ## of the lever, and the longest time the hand did nothing new (s)
var same := 0.0
var longest := 0.0
var worst_stuck := 0.0                 ## s P2 pushed against something and did not get on


func run(t: PlayTest) -> void:
	pt = t
	pt.check(pt.boot.gym == "toy_walk", "the small map is up")
	p = pt.p1()
	q = pt.p2()
	pt.plain_e = true
	pt.get_tree().physics_frame.connect(_watch)
	var only := OS.get_environment("R3")
	var first := true
	for part: String in ["ALONE", "STONES", "CABLE", "RIDE", "SILLY"]:
		if only != "" and only != part:
			continue
		if not first:
			await _fresh()
		first = false
		y = pt.boot.world.get_node("WalkingWindmill")
		most_lean = 0.0
		wrong_feet = 0
		looked = 0
		butts = 0
		presses = 0
		same = 0.0
		longest = 0.0
		worst_stuck = 0.0
		stopped = {}
		if part == "ALONE":
			await pt._p2_on_keyboard()
		else:
			await pt.p2_pad()
		await pt.wait(0.5)
		pt.log_line("--- " + part)
		await call("_" + part.to_lower())
		await _let_go()
	pt.get_tree().physics_frame.disconnect(_watch)


## The whole toy again from its first moment; the cars belong to the map.
func _fresh() -> void:
	var cars: Array = y.cars.duplicate()
	y.queue_free()
	y = null
	for who: PlayerRig in [p, q]:
		who.knocked_t = 0.0
		who.taken_hold = 0.0
		who.whiteout = 0.0
	await pt.physics_frames(4)
	var c := pt.camper()
	c.linear_velocity = Vector3.ZERO
	c.angular_velocity = Vector3.ZERO
	c.global_transform = pt.boot.builder.camper_spawn
	c.set_parking_brake(true)
	c.reset_physics_interpolation()
	var toy := TOY.build(pt.boot.world, Transform3D.IDENTITY, pt.boot.builder.route)
	toy.cars.assign(cars)
	await pt.place_player(p, pt.boot.builder.player_spawns[0].origin, -PI * 0.5)
	await pt.place_player(q, pt.boot.builder.player_spawns[1].origin, -PI * 0.5)


func _let_go() -> void:
	wind = Wind.NONE
	await pt.physics_frames(2)
	_stick(Vector2.ZERO)
	_rb(false)
	await pt.physics_frames(2)


## Every tick: P1's hand on the lever, and what must always be true.
func _watch() -> void:
	if not is_instance_valid(y):
		return
	var w: Variant = y.walk
	var want: bool = wind == Wind.FULL or (wind == Wind.GENTLE and w.walks_now() and w.wants_wind())
	_wants.append(want)
	if _wants.size() > LATE:
		want = _wants.pop_front()
	if wind == Wind.NONE:
		want = false
		_wants.clear()
	if wind == Wind.GENTLE and w.walks_now():
		same += DT
		longest = maxf(longest, same)
	if want != _e_down:
		_e_down = want
		presses += int(want)
		same = 0.0
		if by_pad:
			pt.pad_button(JOY_BUTTON_X, want)
		else:
			pt.key(KEY_E, want)
	if w.walks_now():
		most_lean = maxf(most_lean, w.lean.length())
		var up: Vector3 = y.tower.global_basis.y
		if Vector2(up.x, up.z).length() > 0.04:
			looked += 1
			var high := 0
			for k in 4:
				if _foot(k).y > _foot(high).y:
					high = k
			var out: Vector3 = _foot(high) - y.frame.global_position
			if out.x * up.x + out.z * up.z > 0.0:
				wrong_feet += 1
	else:
		for car: TrafficCar in y.cars:
			if car.speed < 0.3 and float(y._stood.get(car, 0.0)) > 0.3:
				stopped[car] = true


# --- what a person does

func _foot(k: int) -> Vector3:
	return y.legs[k].to_global(Vector3(0, -4, 0))


## On the leg, about as high as a lowered head.
func _shin(k: int) -> Vector3:
	var leg: Node3D = y.legs[k]
	var up := leg.global_basis.y
	return leg.global_position + up * ((y.global_position.y + 1.0 - leg.global_position.y) / up.y)


func _world(v: Vector2) -> Vector3:
	return y.to_global(y._at(v))


func _dir(v: Vector2) -> Vector3:
	return y.global_basis * y._at(v)


## P2's left stick: x right, y forward, 0..1.
func _stick(v: Vector2) -> void:
	var l := minf(1.0, v.length())
	var raw := v.normalized() * (InputDevice.DEADZONE + l * (1.0 - InputDevice.DEADZONE)) if l > 0.02 else Vector2.ZERO
	pt.pad_axis(JOY_AXIS_LEFT_X, raw.x)
	pt.pad_axis(JOY_AXIS_LEFT_Y, -raw.y)


func _rb(down: bool) -> void:
	if down != _rb_down:
		_rb_down = down
		pt.pad_button(JOY_BUTTON_RIGHT_SHOULDER, down)


## P2 turns to where leg `k` shall go and steps to the place behind it. -> m still to go
func _behind(k: int, way: Vector2, aside := 0.0) -> float:
	var ahead := _dir(way)
	var shin := _shin(k)
	var d := shin - ahead * STAND - q.global_position
	d.y = 0.0
	q.yaw = atan2(-ahead.x, -ahead.z)
	q.rotation.y = q.yaw
	var eye := q.head.global_position
	q.pitch = atan2(shin.y - eye.y, Vector2(shin.x - eye.x, shin.z - eye.z).length())
	var b := Basis(Vector3.UP, q.yaw)
	var v := Vector2(d.dot(b.x), -d.dot(b.z)) / 0.6
	if aside != 0.0:
		v = v.limit_length(1.0) * 0.4 + v.normalized().orthogonal() * aside
	_stick(v if d.length() > 0.12 else Vector2.ZERO)
	return d.length()


## Which leg next: the one furthest from where it belongs, a near one sooner.
func _next(to: Array[Vector2]) -> int:
	var best := 0
	var most := -INF
	for k in 4:
		var far: float = to[k].distance_to(y.walk.feet[k])
		var much: float = far - 0.12 * y._flat(q.global_position).distance_to(y.walk.feet[k]) - (5.0 if far < 0.9 else 0.0)
		if much > most:
			most = much
			best = k
	return best


## P2 walks it there, leg by leg: waits behind one until it hangs in the air, butts it.
func _step_to(to: Array[Vector2], done: Callable, max_s: float) -> bool:
	var k := -1
	var way := Vector2.RIGHT
	var keep := 0.0
	var seen := 0.0
	var rest := 0.0
	var t := 0.0
	var mark := q.global_position
	var mark_t := 0.0
	var aside_t := 0.0
	var aside := 1.0
	var jam := 0.0
	while t < max_s and not done.call():
		await pt.get_tree().physics_frame
		t += DT
		rest -= DT
		if rest < 0.55:
			_rb(false)
		if fmod(t, 30.0) < DT:
			_tell("%.0f s" % t)
		var w: Variant = y.walk
		if not w.walks_now() or q.knocked_t > 0.0 or q.taken_hold > 0.0:
			_stick(Vector2.ZERO)
			seen = 0.0
			mark_t = t
			continue
		if k < 0 or (w.down[k] and not w.swung[k] and seen <= 0.0 and keep <= 0.0):
			k = _next(to)
			keep = 1.2
		keep -= DT
		var g: Vector2 = to[k] - w.feet[k]
		if g.length() > 0.05:
			way = g.normalized()
		aside_t -= DT
		var left := _behind(k, way, aside if aside_t > 0.0 else 0.0)
		if left < 0.6 or q.global_position.distance_to(mark) > 0.25:
			mark = q.global_position
			mark_t = t
			jam = 0.0
		elif t - mark_t > 0.7:                # against something: round it, the other side next time
			jam += t - mark_t
			worst_stuck = maxf(worst_stuck, jam)
			aside = -aside
			aside_t = 0.9
			mark_t = t
		seen = seen + DT if w.lift[k] > TOY.Walk.LIFT + 0.04 and not w.swung[k] else 0.0
		if seen > 0.2 and left < 0.45 and rest <= 0.0:
			if butts == 2:
				await pt.shot("r3_walk_up")       # a foot in the air: how the two see it
			_rb(true)
			rest = 0.66
			butts += 1
	_stick(Vector2.ZERO)
	_rb(false)
	var ok: bool = done.call()
	_tell("%s after %.0f s" % ["there" if ok else "NOT there", t])
	pt.log_line("the lever: %d presses, never the same for more than %.1f s; P2 against something for at most %.1f s" % [presses, longest, worst_stuck])
	pt.check(presses > t / 12.0 and longest < 8.0, "whoever is at the lever is busy all the time")
	pt.check(worst_stuck < 3.0, "P2 never gets stuck on a leg or the fence")
	return ok


func _tell(what: String) -> void:
	var w: Variant = y.walk
	pt.log_line("%s: middle %s, turned %.2f, lean %.3f, %d steps, %d butts, %d falls, %.1f m run, P2 at %s, feet to stones %s" % [
		what, w.c.snapped(Vector2.ONE * 0.1), w.yaw, w.lean.length(), w.steps, butts, w.falls, w.ran, q.global_position.snapped(Vector3.ONE * 0.1),
		range(4).map(func(k: int) -> float: return snappedf(w.feet[k].distance_to(w.stones[k]), 0.1))])


func _to_lever() -> void:
	await pt.walk_to(p, _world(TOY.LEVER + Vector2(-1.35, 0)), "the lever", 0.3)
	await pt.look_at_point(p, y.levers[0].global_position + Vector3.UP * 0.2)
	await pt.physics_frames(6)
	pt.check(p.current_target != null and p.current_target.name == "LeverArea", "P1 has the lever before them: '%s'" % p.prompt_text)


func _home() -> bool:
	return y.walk.state == TOY.Walk.Is.HOME


func _stone_spots() -> Array[Vector2]:
	return y.walk.stones


# --- the parts

func _alone() -> void:
	await _to_lever()
	pt.check(pt.boot.keyboard_shared(), "one keyboard for both")
	pt.key(KEY_E, true)
	await pt.wait(0.4)
	pt.check(y.walk.fan > 0.1, "P1 holds the lever, the fan turns: %.2f" % y.walk.fan)
	await pt.tap(KEY_TAB)
	pt.key(KEY_E, false)
	pt.check(pt.boot.kbm_owner == 1, "TAB: now P2")
	var lifts := 0
	most_lean = 0.0
	for i in 60 * 25:
		await pt.get_tree().physics_frame
		if y.walk.lift.max() > TOY.Walk.LIFT:
			lifts += 1
	pt.check(lifts > 60 * 5, "alone at the lever P1 goes on: a foot hangs in the air for %.0f of 25 s" % (lifts * DT))
	pt.check(y.walk.falls == 0 and most_lean < TOY.Walk.RUNS, "and it never runs: most lean %.3f" % most_lean)
	for n in 5:
		if y.walk.steps > 0:
			break
		var k := 3                            # the one nearest to P2, towards the stones
		await pt.walk_to(q, _shin(k) - _dir(Vector2.RIGHT) * STAND, "behind a leg", 0.3)
		await pt.until(func() -> bool: return y.walk.lift[k] <= TOY.Walk.LIFT, 5.0)
		await pt.until(func() -> bool: return y.walk.lift[k] > TOY.Walk.LIFT + 0.04, 8.0)
		await pt.look_at_point(q, _shin(k))
		await pt.tap(KEY_G)
		await pt.wait(3.0)
	pt.check(y.walk.steps > 0, "P2 makes it step, all by one person: %d" % y.walk.steps)
	await pt.tap(KEY_TAB)
	pt.check(pt.boot.kbm_owner == 0, "TAB: back to P1")


func _first_butt() -> void:
	# still, on all four feet: a butt only clonks
	for i in 60 * 12:
		await pt.get_tree().physics_frame
		if _behind(3, Vector2.RIGHT) < 0.3:
			break
	_stick(Vector2.ZERO)
	await pt.shot("r3_walk_leg")
	_rb(true)
	await pt.wait(0.1)
	_rb(false)
	await pt.wait(0.4)
	pt.check(y.walk.rate.length() > 0.0 or y.walk.lean.length() > 0.0, "P2's head met the leg: the windmill feels it")
	pt.check(not true in y.walk.swung and y.walk.steps == 0, "a leg that stands on the ground does not swing")


func _tells_later() -> bool:
	return not y._later.is_empty()


func _stones() -> void:
	await pt.shot("r3_walk_start")
	await _first_butt()
	await _to_lever()
	pt.check(not y.lit, "the lamp at the switch house is dark")
	wind = Wind.GENTLE
	var ok := await _step_to(_stone_spots(), _home, 420.0)
	wind = Wind.NONE
	pt.check(ok, "walked home onto its four stones: %d steps" % y.walk.steps)
	await pt.wait(1.0)
	pt.check(y.lit, "the lamp is on")
	pt.check(looked > 600 and wrong_feet < looked / 50, "the foot in the air is on the side it leans away from: wrong in %d of %d ticks" % [wrong_feet, looked])
	pt.check(y.flat > 0 and y.trail > 40, "it trod down %d spans of the fence and left %d footprints" % [y.flat, y.trail])
	await pt.look_at_point(q, y.tower.to_global(Vector3.UP * 6.0))
	await pt.shot("r3_walk_home")
	# once more, later: somebody on the road has a word about it
	await pt.pad_walk_to(q, _world(Vector2(10.5, 7.0)), 0.8)
	await pt.pad_walk_to(q, _world(Vector2(8.0, 11.0)), 0.8)
	pt.check(await pt.until(_tells_later, 90.0), "later a driver going by talks about it")
	await pt.shot("r3_walk_later")


func _cable() -> void:
	await _to_lever()
	# four fifths of the way will do: the leg with the socket comes near enough
	var to: Array[Vector2] = []
	for k in 4:
		to.append(TOY.START.lerp(TOY.HOME, 0.8) + TOY.Walk.turned(TOY.Walk.CORNER[k] * TOY.Walk.A, lerpf(TOY.START_YAW, TOY.HOME_YAW, 0.8)))
	var drum: Vector2 = TOY.HOUSE + TOY.DRUM
	wind = Wind.GENTLE
	var near := func() -> bool:
		return y.walk.down[TOY.SOCKET_LEG] and y.walk.feet[TOY.SOCKET_LEG].distance_to(drum) < 10.0
	pt.check(await _step_to(to, near, 360.0), "walked near enough for its cable")
	wind = Wind.NONE
	await pt.until(func() -> bool: return y.walk.fan <= 0.0 and y.walk.lean.length() < 0.02, 30.0)
	await pt.pad_walk_to(q, _world(y.walk.c + Vector2(-9, 0)), 1.0)      # out of the way
	pt.check(not _home() and not y.lit, "it is not on its stones, the lamp is dark")
	for spot: Vector2 in [Vector2(-11.9, 5.0), Vector2(0.0, 7.6), Vector2(11.5, 7.0), Vector2(14.6, -1.0)]:
		await pt.walk_to(p, _world(spot), "round to the cable", 0.5)
	await pt.look_at_point(p, y.plug.global_position)
	await pt.physics_frames(6)
	pt.check(p.prompt_text.contains("Take the cable"), "P1 sees the cable's end: '%s'" % p.prompt_text)
	await pt.tap(KEY_E)
	pt.check(y.carrier == p, "P1 has it in the hand")
	await pt.shot("r3_walk_cable")
	await pt.walk_to(p, _world(Vector2(16.3, -6.5)), "along the house", 0.5)
	var leg := Vector2(y.walk.feet[TOY.SOCKET_LEG])
	await pt.walk_to(p, _world(leg + (drum - leg).normalized() * 1.9), "the leg with the socket", 0.4)
	await pt.look_at_point(p, y._socket.global_position)
	await pt.physics_frames(6)
	pt.check(p.prompt_text.contains("Plug it in"), "P1 is before the socket with it: '%s'" % p.prompt_text)
	await pt.tap(KEY_E)
	await pt.wait(1.5)
	pt.check(y.plugged and y.lit and not _home(), "the cable is in, the lamp is on, and it never came to its stones")
	await pt.shot("r3_walk_plugged")
	await pt.wait(6.0)
	pt.check(y.plugged and y.lit and y.walk.walks_now(), "and it stays on")


func _on_top() -> bool:
	return y.riders.has(q)


func _ride() -> void:
	for spot: Vector2 in [Vector2(-7.0, 7.4), Vector2(2.4, 7.4)]:      # round the legs
		await pt.pad_walk_to(q, _world(spot), 0.5)
	await pt.pad_walk_to(q, y.ladder.to_global(Vector3(0, 0, 1.1)), 0.35)
	await pt.look_at_point(q, y.ladder.to_global(Vector3(0, 1.2, 0)))
	pt.check(q.prompt_text.contains("Climb the ladder"), "P2 is at the ladder: '%s'" % q.prompt_text)
	await pt.pad_tap(JOY_BUTTON_X)
	_stick(Vector2(0, 1))
	var up: bool = await pt.until(_on_top, 15.0)
	_stick(Vector2.ZERO)
	pt.check(up, "P2 is up on the walkway")
	await pt.pad_walk_to(q, y.tower.to_global(Vector3(1.2, TOY.TOP, 2.9)), 0.3, 4.0)
	await pt.look_at_point(q, y.levers[1].global_position + Vector3.UP * 0.2)
	pt.check(q.prompt_text.contains("Hold for wind"), "the lever up there is before P2: '%s'" % q.prompt_text)
	await pt.shot("r3_walk_top")
	# P1 at a leg on the ground, P2 makes the wind from up there
	for spot: Vector2 in [Vector2(-11.9, -4.4), Vector2(-9.0, -4.4)]:      # round the lever
		await pt.walk_to(p, _world(spot), "round the lever", 0.4)
	await pt.walk_to(p, _shin(3) - _dir(Vector2.RIGHT) * STAND, "behind a leg", 0.3)
	by_pad = true
	wind = Wind.GENTLE
	var from := Vector2(y.walk.c)
	for n in 6:
		await pt.until(func() -> bool: return y.walk.lift[3] <= TOY.Walk.LIFT, 6.0)
		await pt.until(func() -> bool: return y.walk.lift[3] > TOY.Walk.LIFT + 0.04, 8.0)
		await pt.look_at_point(p, _shin(3))
		await pt.tap(KEY_G)
		await pt.wait(1.5)
		await pt.walk_to(p, _shin(3) - _dir(Vector2.RIGHT) * STAND, "behind a leg", 0.3)
	await pt.shot("r3_walk_ride")
	pt.check(y.walk.steps >= 2, "P1 walks it with P2 on top: %d steps, %.1f m" % [y.walk.steps, from.distance_to(y.walk.c)])
	pt.check(_on_top() and y.tower.to_local(q.global_position).y > TOY.TOP - 0.3, "P2 is still up there")
	wind = Wind.FULL
	pt.check(await pt.until(func() -> bool: return y.walk.state == TOY.Walk.Is.FALLS, 45.0), "full wind: over it goes, with P2 on it")
	wind = Wind.NONE
	pt.check(await pt.until(func() -> bool: return y.shapes > 0, 8.0), "P2 flies off and lands in the snow")
	by_pad = false
	await pt.wait(4.0)
	pt.check(q.knocked_t <= 0.0 and q.taken_hold <= 0.0 and q.global_position.y < 1.0 and q.is_on_floor(), "and is on their feet again, at %s" % q.global_position.snapped(Vector3.ONE * 0.1))
	var at := q.global_position
	_stick(Vector2(0, -1))
	await pt.wait(0.8)
	_stick(Vector2.ZERO)
	pt.check(q.global_position.distance_to(at) > 0.8, "and walks")


func _silly() -> void:
	# P2 goes to stand just where it will come down, on the other side of the road
	for spot: Vector2 in [Vector2(-10.5, 8.0), Vector2(-9.0, 15.0), Vector2(0.0, 24.0), Vector2(12.5, 30.0)]:
		await pt.pad_walk_to(q, _world(spot), 0.7)
	await pt.look_at_point(q, y.tower.to_global(Vector3.UP * 12.0))
	await _to_lever()
	wind = Wind.FULL
	pt.check(await pt.until(func() -> bool: return y.walk.state == TOY.Walk.Is.FALLS, 45.0), "full wind: it runs and goes over")
	wind = Wind.NONE
	_tell("it falls")
	var car := _bring_car()
	await pt.wait(0.8)
	await pt.shot("r3_walk_falls")
	pt.check(await pt.until(func() -> bool: return y.crushed.has(q), 4.0), "it comes down on P2")
	var was := q.global_position
	pt.check(y.shapes > 0 and y.has_node("Shape1"), "P2's shape is in the snow")
	pt.check(await pt.until(func() -> bool: return y.crushed.is_empty(), 6.0), "P2 wakes up")
	await pt.physics_frames(4)
	pt.check(q.whiteout == 0.0 and q.taken_hold <= 0.0 and q.global_position.distance_to(was) > 1.0 and q.global_position.distance_to(was) < 9.0,
		"beside it, %.1f m from the shape" % q.global_position.distance_to(was))
	await pt.wait(1.2)                     # up on their feet again
	await pt.shot("r3_walk_shape")
	var before := q.global_position
	_stick(Vector2(0, -1))
	await pt.wait(0.8)
	_stick(Vector2.ZERO)
	pt.check(q.global_position.distance_to(before) > 0.8, "and walks: %.1f m" % q.global_position.distance_to(before))
	pt.check(y._blocked(0, y._flat(car.global_position)), "a foot cannot go where a car is")
	pt.check(await pt.until(func() -> bool: return y.walk.walks_now(), 16.0), "it stands up again by itself")
	pt.check(not stopped.is_empty(), "%d cars stood and waited for it" % stopped.size())
	# and nothing is lost: the same two walk it home from there
	for spot: Vector2 in [Vector2(14.0, 24.0), Vector2(13.0, 10.0)]:
		await pt.pad_walk_to(q, _world(spot), 1.0)
	wind = Wind.GENTLE
	pt.check(await _step_to(_stone_spots(), _home, 480.0), "after all that it still gets home")
	wind = Wind.NONE
	await pt.wait(1.0)
	pt.check(y.lit, "the lamp is on")


## Somebody is on the way: a car of the map, 70 m before the place it falls on (only who comes by when is arranged).
func _bring_car() -> TrafficCar:
	var w: Variant = y.walk
	var on: Vector2 = w.c + w.fall_to * ((TOY.ROAD_Z - w.c.y) / maxf(0.2, w.fall_to.y))
	var at := _world(on)
	var i := float(y.route.nearest(at.x, at.z)["index"])
	for car: TrafficCar in y.cars:            # one is coming already
		var m := (i - car.progress) * float(car.direction) * Route.SAMPLE_SPACING
		if car._turn < 0.0 and m > 35.0 and m < 90.0:
			return car
	for way: int in [1, -1]:
		var there := i - float(way) * 35.0
		if y.cars.any(func(c: TrafficCar) -> bool: return absf(c.progress - there) < 12.0):
			continue
		for car: TrafficCar in y.cars:
			if car.direction == way and car._turn < 0.0:
				car.progress = there
				car.speed = 12.0
				return car
	return y.cars[0]
