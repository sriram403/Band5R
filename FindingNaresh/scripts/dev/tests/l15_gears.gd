extends RefCounted
## The manual gears as one real engine, clutch and gearbox (the user, List 15 no. 11: "I can't put second gear and then
## try to drive in a slow speed"). Every gear from rest on the flat and up the 20 % hill, up too early, down too early,
## lifting off, a proper run through the gears, the restart. Prints speed and revs over time. GYM=base

var pt: PlayTest
var c: Camper
var g: Gearbox
var flat: Transform3D
var hill: Transform3D
const KEYS := {0: KEY_0, 1: KEY_1, 2: KEY_2, 3: KEY_3, 4: KEY_4}


func run(t: PlayTest) -> void:
	pt = t
	c = pt.camper()
	g = c.gearbox
	await pt._l6_ready(pt.boot.builder.poi["slope_20"])
	hill = c.global_transform
	await pt._l6_ready(Vector3(-300, 0, 560))
	flat = c.global_transform
	g.set_manual(true, false)
	await _from_rest()
	await _on_the_hill()
	await _rolling()
	await _too_low()
	await _lifting()
	await _properly()
	pt.key(KEY_W, false)
	g.set_manual(false, false)
	c.set_parking_brake(true)


## Stood at a place (or rolling at `v` m/s) in this gear, engine running, no gas.
func _put(at: Transform3D, gear: int, v := 0.0) -> void:
	pt.key(KEY_W, false)
	pt._l6_put(at, 0.0)
	c.set_parking_brake(true)
	if not c.engine_on:
		await pt.tap(KEY_Q)
	await pt.tap(KEYS[0])
	await pt.wait(0.3)
	if v > 0.0:
		pt._l6_put(at, v)
		c.set_parking_brake(false)
	await pt.tap(KEYS[gear])
	await pt.wait(0.35)


## W down for `secs`: a line "speed km/h / revs" each half second; when it died (-1 = it did not).
func _gas(what: String, secs: float) -> Dictionary:
	var line: Array[String] = []
	var died := -1.0
	var low := 9.0
	var knock := 0.0
	pt.key(KEY_W, true)
	for i in int(secs * 60.0):
		await pt.get_tree().physics_frame
		if i % 30 == 29:
			line.append("%.0f/%.2f" % [pt.kmh(), g._spin])
		low = minf(low, g._spin)
		knock = maxf(knock, g.labour)
		if not c.engine_on:
			died = i / 60.0
			break
	var v := pt.kmh()
	pt.key(KEY_W, false)
	pt.log_line("%s: %s%s" % [what, "  ".join(line), "" if died < 0.0 else "  DIED at %.2f s, %.1f km/h" % [died, v]])
	return {"died": died, "kmh": v, "low": low, "knock": knock}


func _from_rest() -> void:
	await _put(flat, 1)
	var a := await _gas("flat, 1st from rest", 3.0)
	pt.check(a["died"] < 0.0 and a["kmh"] > 17.0, "first pulls away (%.1f km/h)" % a["kmh"])
	pt.key(KEY_S, true)
	await pt.wait(2.0)
	pt.key(KEY_S, false)
	pt.check(c.engine_on and pt.kmh() < 0.5, "braked to a stop in first, no gas: it runs on")
	# second pulls away too, as a light truck's does, only slower (2027-01-01; before that it died like third)
	await _put(flat, 2)
	var two := await _gas("flat, 2nd from rest", 2.0)
	pt.check(two["died"] < 0.0 and two["kmh"] > 12.0, "second pulls away with more revs (%.1f km/h)" % two["kmh"])
	for n: int in [3, 4]:
		await _put(flat, n)
		pt.p1().thought_t = 0.0
		var stalls := g.stalls
		if n == 3:
			pt.key(KEY_W, true)
			await pt.wait(0.75)
			await pt.shot("l15_gears_bog")
			pt.key(KEY_W, false)
			await _put(flat, n)
			stalls = g.stalls - g.stalls % 3
			g.stalls = stalls            # the thought comes on the first stall of three
		var b := await _gas("flat, gear %d from rest" % n, 3.0)
		pt.check(b["died"] > 0.0 and b["died"] < (1.6 if n == 3 else 1.0) and b["kmh"] < 4.0 and b["knock"] > 0.6 and g.stalls == stalls + 1,
			"gear %d from rest: it shudders and dies (%.2f s, %.1f km/h)" % [n, b["died"], b["kmh"]])
		if n == 3:
			pt.check(pt.p1().thought.begins_with("Too slow for third") and pt.p1().thought_t > 0.0, "and the driver knows why ('%s' [%s])" % [pt.p1().thought, pt.p1().thought_key])
			await pt.shot("l15_gears_stalled")
			await pt.tap(KEY_Q)
			await pt.tap(KEY_1)
			await pt.wait(0.4)
			var again := await _gas("started again, first", 2.0)
			pt.check(again["died"] < 0.0 and again["kmh"] > 10.0, "the key, first, and it drives (%.1f km/h)" % again["kmh"])
	# braked to a stop in third without gas, then gas from there
	await _put(flat, 3, 7.0)
	pt.key(KEY_S, true)
	await pt.wait(2.0)
	pt.key(KEY_S, false)
	pt.check(c.engine_on and pt.kmh() < 0.5, "braked to a stop in third, no gas: no stall")
	var d := await _gas("then gas in 3rd", 3.0)
	pt.check(d["died"] > 0.0, "but gas from there bogs it down")


func _on_the_hill() -> void:
	await _put(hill, 1)
	var from := c.global_transform
	var a := await _gas("20 % hill, 1st from rest", 2.0)
	pt.check(a["died"] < 0.0 and (from.affine_inverse() * c.global_position).z < -3.0, "up the hill in first (%.1f m)" % -(from.affine_inverse() * c.global_position).z)
	for n: int in [3, 4]:
		await _put(hill, n)
		var b := await _gas("20 %% hill, gear %d from rest" % n, 2.5)
		pt.check(b["died"] > 0.0, "gear %d on the hill: it dies" % n)
	# 30 km/h: fourth loses speed, second holds it
	var got := {}
	for n: int in [2, 4]:
		await _put(hill, n, 8.3)
		var v0 := pt.kmh()
		var b := await _gas("20 %% hill, gear %d at %.0f km/h" % [n, v0], 1.6)
		got[n] = float(b["kmh"]) - v0
	pt.check(got[2] > 1.0 and got[4] < -0.3, "up the hill at 30 km/h second gains (%+.1f), fourth loses (%+.1f)" % [got[2], got[4]])


func _rolling() -> void:
	# shifted up far too early
	await _put(flat, 1)
	await _gas("1st", 0.7)
	pt.key(KEY_W, true)
	await pt.tap(KEY_4)
	var a := await _gas("and straight into 4th", 4.0)
	pt.check(a["died"] > 0.0 and a["knock"] > 0.6, "from first at walking speed into fourth: it labours and dies (%.1f s)" % a["died"])
	await _put(flat, 2, 4.5)
	var b := await _gas("2nd at 16 km/h", 2.0)
	pt.check(b["died"] < 0.0 and b["kmh"] > 25.0, "rolling fast enough second pulls (%.1f km/h)" % b["kmh"])
	await _put(flat, 4, 4.7)
	var e := await _gas("4th at 17 km/h", 2.0)
	pt.check(e["died"] < 0.0 and e["knock"] > 0.1 and e["kmh"] < b["kmh"] - 5.0, "fourth at that speed knocks and hardly pulls (%.1f km/h)" % e["kmh"])


func _too_low() -> void:
	# down into first at 43 km/h: refused; into second at 45: it goes in with a jerk and screams
	await _put(flat, 4, 12.5)
	var grinds := g.grinds
	await pt.tap(KEY_1)
	await pt.wait(0.5)
	pt.check(g.gear == Gearbox.N and g.grinds == grinds + 1, "first at %.0f km/h: a grind, it does not go in" % pt.kmh())
	await _put(flat, 4, 13.4)         # 12.5 is only 42 km/h by the time the lever moves
	var v0 := pt.kmh()
	await pt.tap(KEY_2)
	var top := 0.0
	var hard := 0.0
	var was := c.linear_velocity.length()
	for i in 90:
		await pt.get_tree().physics_frame
		top = maxf(top, g._spin)
		if i % 6 == 5:
			hard = maxf(hard, (was - c.linear_velocity.length()) * 10.0)
			was = c.linear_velocity.length()
	pt.log_line("4th to 2nd at %.0f km/h: revs to %.2f, hardest %.1f m/s2, %.0f km/h after 1.5 s" % [v0, top, hard, pt.kmh()])
	pt.check(g.gear == 2 and top > 1.05 and hard > 2.5, "second at %.0f km/h: it jerks and screams (revs %.2f, %.1f m/s2)" % [v0, top, hard])


func _lifting() -> void:
	var lost := {}
	for n: int in [0, 4, 3, 2]:
		await _put(flat, n, 9.0)
		var v0 := pt.kmh()
		await pt.wait(1.5)
		lost[n] = v0 - pt.kmh()
	pt.log_line("foot off at 32 km/h, lost in 1.5 s: neutral %.1f, 4th %.1f, 3rd %.1f, 2nd %.1f km/h" % [lost[0], lost[4], lost[3], lost[2]])
	pt.check(lost[2] > lost[3] + 0.5 and lost[3] > lost[4] + 0.3 and lost[4] > lost[0] + 0.3, "the lower the gear the more it holds back, neutral least")


## Shifted near the red line, as a good driver does. The old gears' own times, measured with this same run: see OLD.
func _properly() -> void:
	await _put(flat, 1)
	pt.key(KEY_W, true)
	var t0 := 0
	var at := {}
	var n := 1
	for i in 60 * 25:
		await pt.get_tree().physics_frame
		var v := pt.kmh()
		for goal: int in [18, 32, 48, 60, 70]:
			if v >= goal and not at.has(goal):
				at[goal] = i / 60.0
		if n < 4 and v >= float(Gearbox.TOP[n]) * 3.6 * 0.93 and i > t0 + 30:
			n += 1
			t0 = i
			await pt.tap(KEYS[n])
		if at.has(70):
			break
	pt.key(KEY_W, false)
	pt.log_line("through the gears, km/h: seconds %s, engine %s, stalls %d" % [at, c.engine_on, g.stalls])
	pt.check(at.has(60) and float(at[60]) < 12.0 and c.engine_on, "shifted properly: 60 km/h in %.1f s" % at.get(60, -1.0))
