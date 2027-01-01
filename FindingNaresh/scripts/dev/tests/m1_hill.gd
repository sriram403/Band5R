extends "res://scripts/dev/tests/wheel_drive.gd"
## Hills (2027-01-01), with the load of a 9 % slope: pulling away in first and second with W and a wheel's clutch,
## with and without the handbrake, how far it rolls back; what each gear holds up the hill; what stalls. GYM=base

const GRADE := 0.09
const KEYS := {0: KEY_0, 1: KEY_1, 2: KEY_2, 3: KEY_3, 4: KEY_4}
var foot: Transform3D


func run(t: PlayTest) -> void:
	_begin(t)
	await _rest()
	await pt._l6_ready(Vector3(-300, 0, 560))
	g.set_manual(true, false)
	# a hill without an end: the pull of 9 % on level ground, so every gear can reach its own speed
	foot = c.global_transform
	pt.p1().dev.wheel = null
	await _climb()
	for n: int in [1, 2, 3]:
		await _away(n, false)
	for n: int in [1, 2]:
		await _away(n, true)
	await _speeds()
	pt.p1().dev.wheel = w
	await _clutch()
	_hill(false)
	g.set_manual(false, false)
	await _end()


## The hill on or off: gravity turned so the nose points 9 % up.
func _hill(on: bool) -> void:
	var back := foot.basis.z.normalized()
	c.constant_force = (back * GRADE) * c.mass * 9.8 / sqrt(1.0 + GRADE * GRADE) if on else Vector3.ZERO


func _stand_on(n: int, brake := true) -> void:
	pt.key(KEY_W, false)
	_hill(false)
	pt._l6_put(foot)
	c.set_parking_brake(true)
	if not c.engine_on:
		await pt.tap(KEY_Q)
	await pt.tap(KEYS[0])
	await pt.wait(0.3)
	await pt.tap(KEYS[n])
	await pt.wait(0.8)
	c.set_parking_brake(true)           # the last of the gas before may have let it off
	_hill(true)
	c.sleeping = false
	if not brake:
		c.set_parking_brake(false)


func _up() -> float:
	return -(foot.affine_inverse() * c.global_position).z


## The ordinary route up: keep W down, change as the bend opens. At a stop use first again.
func _climb() -> void:
	await _stand_on(1)
	pt.key(KEY_W, true)
	for i in 180:
		await pt.physics_frames(1)
		if _fwd() * 3.6 >= 13.0:
			break
	var entry := _fwd() * 3.6
	await pt.tap(KEY_2)
	await pt.wait(3.0)
	pt.check(entry >= 13.0 and g.gear == 2 and c.engine_on and _fwd() * 3.6 > 27.0,
		"9 %%, first to second: %.1f to %.1f km/h" % [entry, _fwd() * 3.6])
	await pt.shot("m1_hill_second")
	pt.key(KEY_W, false)
	await _stand_on(2)
	var stalls := g.stalls
	pt.key(KEY_W, true)
	await pt.wait(2.0)
	pt.key(KEY_W, false)
	pt.check(not c.engine_on and g.stalls == stalls + 1 and _up() > -0.05 and _up() < 0.6,
		"second from idle stalls once and holds (%.2f m)" % _up())
	await pt.tap(KEY_1)
	await pt.tap(KEY_Q)
	pt.key(KEY_W, true)
	await pt.wait(2.5)
	pt.key(KEY_W, false)
	pt.check(g.gear == 1 and c.engine_on and _up() > 4.0, "restart in first: %.1f m up" % _up())


## W from standing. Second needs revs before engaging. Also try releasing the handbrake early.
func _away(n: int, loose: bool) -> void:
	await _stand_on(0 if n == 2 else n)
	var stalls := g.stalls
	var from := _up()
	if loose:
		await pt.tap(KEY_SPACE)
		await pt.wait(0.5)
	pt.key(KEY_W, true)
	if n == 2:
		await pt.wait(0.4)
		pt.check(g.gear == 0 and g._spin > 0.3 and (loose or c.parking_brake), "revs in neutral before second: %.2f, the handbrake holds" % g._spin)
		await pt.tap(KEY_2)
	var back := 0.0
	var line: Array[String] = []
	for i in 240:
		await pt.physics_frames(1)
		back = minf(back, _up() - from)
		if i % 30 == 29:
			line.append("%.0f/%.2f" % [_fwd() * 3.6, g._spin])
	pt.key(KEY_W, false)
	pt.log_line("9 %%, gear %d, %s: %s, back %.2f m, %.1f m up after 4 s, stalls %d" % [n, "handbrake let off first" if loose else "handbrake", "  ".join(line), -back, _up() - from, g.stalls - stalls])
	if n <= 2:
		pt.check(g.gear == n and c.engine_on and g.stalls == stalls and _up() - from > 4.0, "9 %%, gear %d, %s: it pulls away (%.1f m in 4 s)" % [n, "rolling" if loose else "handbrake", _up() - from])
		pt.check(back > (-1.2 if loose else -0.25), "and rolls back %.2f m" % -back)
	else:
		pt.check(g.stalls == stalls + 1 and back > -1.0, "third on the hill by itself: it dies, once (%d), and the gear holds the van (%.2f m back)" % [g.stalls - stalls, -back])


func _speeds() -> void:
	var holds := {}
	for n: int in [1, 2, 3, 4]:
		await _stand_on(n)
		c.set_parking_brake(false)
		c.linear_velocity = -foot.basis.z * float(Gearbox.TOP[n]) * 0.75
		pt.key(KEY_W, true)
		for i in 60 * 9:
			await pt.physics_frames(1)
			if not c.engine_on:
				break
		holds[n] = pt.kmh() if c.engine_on else 0.0
		pt.key(KEY_W, false)
		_hill(false)
	pt.log_line("full gas up 9 %% for 9 s: %s km/h" % [holds])
	pt.check(holds[1] > 15.0 and holds[2] > 27.0 and holds[2] < 42.0, "second climbs at %.0f km/h" % holds[2])
	pt.check(holds[3] > holds[2] + 3.0, "third holds more, at %.0f km/h" % holds[3])
	# the wrong gear is felt: from 20 km/h
	var gains := {}
	for n: int in [2, 3, 4]:
		await _stand_on(n)
		c.set_parking_brake(false)
		c.linear_velocity = -foot.basis.z * 20.0 / 3.6
		pt.key(KEY_W, true)
		var knock := 0.0
		for i in 60:   # one second: second is at its top speed (37) after two
			await pt.physics_frames(1)
			knock = maxf(knock, g.labour)
		gains[n] = [snappedf(pt.kmh() - 20.0, 0.1), snappedf(knock, 0.01), c.engine_on]
		pt.key(KEY_W, false)
		_hill(false)
	pt.log_line("from 20 km/h up 9 %%, 1 s of full gas: gained km/h, knocking, engine on: %s" % [gains])
	pt.check(gains[2][0] > gains[3][0] + 2.0 and gains[3][0] > gains[4][0] + 2.0, "the lower gear pulls harder (%s)" % [gains])


func _clutch() -> void:
	for how: Array in [[1, 0.5, 1.5], [2, 0.8, 2.0]]:
		_hill(false)
		pt._l6_put(foot)
		c.set_parking_brake(true)
		await _put("gas", 0.0)
		await _put("clutch", 1.0)
		await _gear(0)
		if not c.engine_on:
			c.toggle_engine()
		await _gear(how[0])
		await pt.wait(0.8)
		_hill(true)
		c.sleeping = false
		var from := _up()
		var stalls := g.stalls
		await _put("gas", how[1])
		await pt.wait(0.6)
		pt.check(c.parking_brake and absf(_up() - from) < 0.1, "clutch down, gas: the handbrake holds it on the hill")
		var back := 0.0
		for i in int(float(how[2]) * 60.0) + 120:
			_set_to("clutch", maxf(0.0, 1.0 - i / (float(how[2]) * 60.0)))
			await pt.physics_frames(1)
			back = minf(back, _up() - from)
		pt.log_line("9 %%, pedal let out over %.1f s in gear %d, gas %.1f: %.1f m up, back %.2f, engine %s" % [how[2], how[0], how[1], _up() - from, -back, c.engine_on])
		pt.check(c.engine_on and g.stalls == stalls and _up() - from > 2.5 and back > -0.3, "clutch pedal, gear %d: away up the hill (%.1f m)" % [how[0], _up() - from])
