extends "res://scripts/dev/tests/wheel_drive.gd"
## Three pedals and a shifter, gears by hand: pulling away, stalling, slipping, changing with and without the clutch, the
## grind, matching the revs, the automatic clutch, and the wheel pulled out on the way. GYM=base

var flat: Transform3D


func run(t: PlayTest) -> void:
	_begin(t)
	await _rest()
	await pt._l6_ready(Vector3(-300, 0, 560))
	g.set_manual(true)
	await pt.wait(0.3)
	flat = c.global_transform
	pt.check(g.manual and g.gear == Gearbox.N, "by hand, the shifter in neutral")
	pt.check(g.get("_spin") != null, "the engine has a speed of its own")
	# ARGS="--half=1" and "--half=2" in two lanes at once: half the wait
	var args := OS.get_cmdline_user_args()
	if not "--half=2" in args:
		await _untouched()
		await _pulling_away()
		await _stalling()
	if not "--half=1" in args:
		await _changing()
		await _no_grind()
		await _seat_and_map()
		await _to_manual()
		await _first_press()
		await _automatic_clutch()
		await _replugged()
		await _lost()
	await _end()


## A pedal nobody has touched yet is no pedal: a player who shifts by the keys must not grind or stall.
func _untouched() -> void:
	var dev := pt.p1().dev
	pt.check(dev.wheel == w and dev.clutch() == -1.0, "the clutch never touched: it works by itself (%.1f)" % dev.clutch())
	var grinds := g.grinds
	var stalls := g.stalls
	await pt.tap(KEY_1)
	await pt.wait(0.4)
	pt.check(g.gear == 1, "the 1 key: first (%d)" % g.gear)
	await _put("gas", 0.6)
	await pt.wait(2.5)
	await pt.tap(KEY_2)
	await pt.wait(1.5)
	pt.check(g.gear == 2 and pt.kmh() > 8.0, "the 2 key: second, it drives (%.1f km/h)" % pt.kmh())
	await _put("gas", 0.0)
	await _put("brake", 1.0)
	await pt.wait(3.0)
	await _put("brake", 0.0)
	pt.check(c.engine_on and g.grinds == grinds and g.stalls == stalls and pt.kmh() < 0.5, "stopped in gear: no grind, no stall (%d, %d)" % [g.grinds - grinds, g.stalls - stalls])


# --- pulling away -------------------------------------------------------------------

func _pulling_away() -> void:
	# the pedal down: revs, no pull, and the handbrake stays on
	await _stand(1)
	pt.check(g.gear == 1 and g.grinds == int(_was["grinds"]), "clutch down: first goes in, no grind (%d)" % g.gear)
	c.set_parking_brake(true)
	await _put("gas", 1.0)
	await pt.wait(1.0)
	pt.check(c.parking_brake, "clutch down and full gas: the handbrake is not let off")
	c.set_parking_brake(false)
	var from := c.global_position
	await pt.wait(1.0)
	pt.check(_spin() > 0.7 and absf(c.engine_force) < 1.0 and c.global_position.distance_to(from) < 0.1,
		"the engine revs freely (%.2f), no pull (%.0f N), it stands (%.2f m)" % [_spin(), c.engine_force, c.global_position.distance_to(from)])
	# let out slowly without gas: it creeps
	for over: float in [0.5, 3.0]:
		await _stand(1)
		await _ease("clutch", 0.0, over)
		await pt.wait(2.0)
		pt.log_line("creep in first, let out in %.1f s: %.1f km/h, engine %.2f" % [over, _fwd() * 3.6, _spin()])
		pt.check(c.engine_on and _fwd() * 3.6 > 1.5 and _fwd() * 3.6 < 4.5, "let out in %.1f s without gas: it creeps (%.1f km/h)" % [over, _fwd() * 3.6])
	var died := g.stalls
	await _put("brake", 0.2)
	await pt.wait(4.0)
	pt.check(not c.engine_on and g.stalls == died + 1 and pt.kmh() < 0.5, "a light brake against the creep: it stops and stalls (%.1f km/h, %d)" % [pt.kmh(), g.stalls - died])
	# with gas
	await _stand(1)
	c.set_parking_brake(true)
	var stalls := g.stalls
	await _put("gas", 0.5)
	var pulls := await _let_out(1.5, 4.5)
	pt.log_line("clean start, half gas: %.1f km/h after 6 s, hardest pull %.1f m/s2" % [pt.kmh(), pulls["pull"]])
	pt.check(c.engine_on and g.stalls == stalls and _fwd() * 3.6 > 13.0 and _fwd() * 3.6 < 26.0 and not c.parking_brake, "gas and a slow clutch: a clean start, the handbrake goes off (%.1f km/h)" % pt.kmh())
	# dumped at full revs
	await _stand(1)
	await _put("gas", 1.0)
	await pt.wait(1.2)
	var revs := _spin()
	var dump := await _let_out(0.0, 2.0)
	pt.log_line("dumped at %.2f revs: pull %.1f m/s2, biggest step %.2f m/s in a tick, up %.2f m/s, leaning to %.2f, %.1f km/h after 2 s, engine on %s" % [revs, dump["pull"], dump["step"], dump["up"], dump["lean"], pt.kmh(), c.engine_on])
	pt.check(float(dump["pull"]) > 5.0 and float(dump["pull"]) < 14.0 and float(dump["pull"]) > float(pulls["pull"]) * 1.1, "dumped at full revs: it pulls harder (%.1f m/s2, a gentle start %.1f)" % [dump["pull"], pulls["pull"]])
	pt.check(float(dump["soon"]) < 0.2 and float(pulls["soon"]) > 0.5, "and all at once: a jolt (5 m/s2 after %.2f s, a gentle start %.2f s)" % [dump["soon"], pulls["soon"]])
	pt.check(c.global_position.is_finite() and float(dump["step"]) < 1.0 and float(dump["up"]) < 1.5 and float(dump["lean"]) > 0.95 and pt.kmh() < 30.0, "and nothing flies about")
	# up the 20 % hill
	await _rest()
	await _put("clutch", 1.0)
	await pt._l6_ready(pt.boot.builder.poi["slope_20"])
	await pt.wait(0.5)
	await _gear(0)
	await _gear(1)
	var foot := c.global_transform
	stalls = g.stalls
	await _put("gas", 0.7)
	await pt.wait(0.8)
	pt.check(c.parking_brake and foot.origin.distance_to(c.global_position) < 0.15, "on the hill, clutch down: the handbrake holds it")
	var hill := await _let_out(2.0, 2.0, foot)
	var up := -(foot.affine_inverse() * c.global_position).z
	pt.log_line("20 %% hill in 4 s: %.1f m up, rolled back %.2f m, engine on %s" % [up, -float(hill["back"]), c.engine_on])
	pt.check(c.engine_on and g.stalls == stalls and up > 3.0 and float(hill["back"]) > -0.6, "a clean start up the hill")


# --- stalling ------------------------------------------------------------------------

func _stalling() -> void:
	var stalls := g.stalls
	for over: float in [0.2, 0.0]:
		await _stand(1)
		stalls = g.stalls
		await _ease("clutch", 0.0, over)
		await pt.wait(2.0)
		pt.check(not c.engine_on and g.stalls == stalls + 1, "let out in %.1f s with no gas: it stalls, once (%d)" % [over, g.stalls - stalls])
	await _put("clutch", 1.0)
	await _press("ignition")
	await pt.wait(1.0)
	pt.check(c.engine_on and _spin() > 0.08, "clutch down, the ignition button: it runs again (%.2f)" % _spin())
	for down: bool in [false, true]:
		await _drive_in_first()
		stalls = g.stalls
		await _put("gas", 0.0)
		if down:
			await _put("clutch", 1.0)
		await _put("brake", 1.0)
		await pt.wait(3.0)
		if down:
			pt.check(c.engine_on and g.stalls == stalls and pt.kmh() < 0.5, "braked to a stop with the clutch down: it runs on (%.2f)" % _spin())
		else:
			pt.check(not c.engine_on and g.stalls == stalls + 1 and pt.kmh() < 0.5, "braked to a stop in gear without the clutch: it stalls")
	for how: Array in [[3, 0.3], [4, 0.3], [4, 1.5], [4, 3.0]]:
		var n: int = how[0]
		await _stand(n)
		stalls = g.stalls
		await _put("gas", 0.5)
		await _ease("clutch", 0.0, float(how[1]))
		await pt.wait(2.0)
		pt.check(not c.engine_on and g.stalls == stalls + 1, "half gas in gear %d, clutch let out in %.1f s: it stalls (%.1f km/h)" % [n, how[1], pt.kmh()])
	# slipped a lot
	await _stand(3)
	stalls = g.stalls
	await _put("gas", 0.5)
	await _ease("clutch", 0.0, 1.5)
	var knock := 0.0
	for i in 210:
		knock = maxf(knock, g.labour)
		await pt.physics_frames(1)
	pt.log_line("third, half gas, let out over 1.5 s, 5 s after: %.1f km/h, engine %.2f, hardest knocking %.2f" % [pt.kmh(), _spin(), knock])
	pt.check(knock > 0.3, "and it complains all the way: it knocks and shakes (%.2f)" % knock)
	pt.check(c.engine_on and g.stalls == stalls and pt.kmh() > 5.0, "third slipped a lot: it gets going (%.1f km/h)" % pt.kmh())


# --- changing gear --------------------------------------------------------------------

func _changing() -> void:
	# with the clutch
	await _drive_in_first()
	var grinds := g.grinds
	await _put("gas", 0.0)
	await _put("clutch", 1.0)
	await _gear(2)
	pt.check(g.gear == 2 and g.grinds == grinds, "first to second with the clutch: no grind")
	await _put("gas", 0.7)
	await _ease("clutch", 0.0, 0.5)
	var v0 := pt.kmh()
	await pt.wait(2.0)
	pt.check(c.engine_on and pt.kmh() > v0 + 3.0, "and it pulls on (%.1f to %.1f km/h)" % [v0, pt.kmh()])
	# without it, foot on the gas
	await _put("gas", 1.0)
	await _gear(3)
	pt.check(g.grinds == grinds + 1 and g.gear == Gearbox.N, "second to third without the clutch: a grind, thrown out (gear %d)" % g.gear)
	await _put("gas", 0.0)
	await pt.wait(1.5)
	pt.check(g.grinds == grinds + 1 and g.gear == Gearbox.N and c.engine_on, "the lever left there: no second grind (%d)" % (g.grinds - grinds))
	await _put("clutch", 1.0)
	await pt.wait(0.5)
	pt.check(g.gear == Gearbox.N, "the clutch alone does not put it in: the lever has to move")
	await _gear(3)
	pt.check(g.gear == 3 and g.grinds == grinds + 1, "out and in again with the clutch: third")
	# out of gear is always allowed
	await _put("clutch", 0.0)
	await _gear(0)
	pt.check(g.gear == Gearbox.N and g.grinds == grinds + 1, "out of gear without the clutch: no grind")
	# standing, engine idling, no clutch
	await _stand(0)
	await _put("clutch", 0.0)
	grinds = g.grinds
	await _gear(1)
	await pt.wait(1.0)
	pt.check(g.grinds == grinds + 1 and g.gear == Gearbox.N and c.engine_on, "standing, first without the clutch: one grind (%d)" % (g.grinds - grinds))
	# reverse while rolling forward
	await _drive_in_first()
	await _put("gas", 0.0)
	await _put("clutch", 1.0)
	grinds = g.grinds
	pt.check(_fwd() > Gearbox.ROLLS_ON, "rolling at %.1f km/h" % pt.kmh())
	await _gear(-1)
	await _put("brake", 1.0)
	await pt.wait(2.5)
	pt.check(g.grinds == grinds + 1 and g.gear == Gearbox.N, "R while rolling: one grind, not again when it stands (%d)" % (g.grinds - grinds))
	await _put("brake", 0.0)
	await _gear(-1)
	pt.check(g.gear == Gearbox.R and g.grinds == grinds + 1, "standing, clutch down: reverse goes in")
	var from := c.global_transform
	await _put("gas", 0.4)
	await _ease("clutch", 0.0, 1.5)
	await pt.wait(1.0)
	pt.check((from.affine_inverse() * c.global_position).z > 1.0, "and drives backwards (%.1f m)" % (from.affine_inverse() * c.global_position).z)


func _no_grind() -> void:
	# the revs matched in neutral, no clutch
	await _stand(0)
	await _put("clutch", 0.0)
	pt._l6_put(flat, 6.5)
	await pt.wait(0.2)
	var grinds := g.grinds
	var sum := 0.4
	var good := 0
	var off := 1.0
	for i in 60 * 5:
		off = _fwd() / float(Gearbox.TOP[2]) - _spin()
		sum = clampf(sum + off * 4.0 / 60.0, 0.0, 1.0)
		_set_to("gas", clampf(sum + off * 2.0, 0.0, 1.0))
		good = good + 1 if absf(off) < 0.02 else 0
		if good == 12:
			_button(SHIFTER[2], true)       # the foot keeps its place while the lever travels
			break
		await pt.get_tree().physics_frame
	await pt.wait(0.4)
	pt.log_line("revs matched to %.3f before second went in, engine %.2f, %.1f km/h" % [off, _spin(), pt.kmh()])
	pt.check(good >= 12, "(the test's foot matched the revs)")
	pt.check(g.gear == 2 and g.grinds == grinds, "revs matched: second goes in without the clutch (gear %d, grinds %d)" % [g.gear, g.grinds - grinds])
	# engine off
	await _stand(0)
	await _put("clutch", 0.0)
	await _press("ignition")
	grinds = g.grinds
	await _gear(1)
	pt.check(not c.engine_on and g.gear == 1 and g.grinds == grinds, "engine off: the lever goes in without the clutch")
	await _gear(2)
	pt.check(g.gear == 2 and g.grinds == grinds, "and from gear to gear")
	await _put("clutch", 1.0)
	await _press("ignition")


# --- other hands ------------------------------------------------------------------------

func _seat_and_map() -> void:
	var p := pt.p1()
	await _stand(1)
	c.set_parking_brake(true)
	var grinds := g.grinds
	p.set_map_open(true)
	await pt.wait(0.2)
	await _gear(2)
	pt.check(p.map_open and g.gear == 2, "the shifter works with the map open (gear %d)" % g.gear)
	p.set_map_open(false)
	# the lever moved while nobody drives counts once somebody does
	p.exit_vehicle()
	await pt.wait(0.2)
	await _gear(3)
	await _put("clutch", 1.0)
	pt.check(g.gear == 2, "nobody at the wheel: the gear stays (%d)" % g.gear)
	await pt.seat_p1_driver()
	await pt.wait(0.5)
	pt.check(g.gear == 3 and g.grinds == grinds, "sat down again: the gear is where the lever is (%d)" % g.gear)
	# sitting down in a van that runs in gear, foot off the clutch
	p.exit_vehicle()
	await pt.wait(0.2)
	await _put("clutch", 0.0)
	pt.check(c.engine_on, "nobody at the wheel: the engine runs on")
	var stalls := g.stalls
	await pt.seat_p1_driver()
	await pt.wait(2.0)
	pt.check(not c.engine_on and g.stalls == stalls + 1, "sat down in gear with the pedal up: it stalls, once (%d)" % (g.stalls - stalls))
	# the paddles
	await _stand(1)
	await _press("gear_up", 0.3)
	await pt.wait(0.3)
	pt.check(g.gear == 2, "a paddle: one gear up, once (%d)" % g.gear)
	await _press("gear_down")
	await pt.wait(0.3)
	pt.check(g.gear == 1, "and one down (%d)" % g.gear)


## AUTO switched off under way, clutch up: the lever standing in third already, then with no shifter at all.
func _to_manual() -> void:
	for lever: bool in [true, false]:
		await _stand(0)
		await _put("clutch", 0.0)
		g.set_manual(false)
		if lever:
			await _gear(3)
		else:
			w.gate = {}
		pt._l6_put(flat, 9.0)            # clear of 8.0, where second gives way to third
		await _put("gas", 0.3)
		var grinds := g.grinds
		var stalls := g.stalls
		var v0 := _fwd()
		g.set_manual(true)
		await pt.wait(1.0)
		pt.log_line("automatic to manual at %.1f m/s, %s: gear %d, engine %.2f, %.1f m/s a second later" % [v0, "lever in third" if lever else "no shifter", g.gear, _spin(), _fwd()])
		pt.check(v0 > 8.2 and g.grinds == grinds and g.stalls == stalls and c.engine_on and g.gear == 3, "manual while rolling, %s: third, no grind, no stall (gear %d, %d)" % ["lever in third" if lever else "no shifter", g.gear, g.grinds - grinds])
		w.gate = SHIFTER.duplicate()


## The clutch pressed for the first time in the middle of driving. The foot on the gas comes up as the clutch goes down and
## back with it, as anybody's does: held at half gas the engine races to the red line in between, and letting the clutch in on
## that pulls as hard as first can, also with a pedal long in use.
func _first_press() -> void:
	await _stand(0)
	await _put("clutch", 0.0)
	await _unplug()
	await _plug()
	await _rest()
	var dev := pt.p1().dev
	pt.check(dev.clutch() == -1.0, "plugged in anew, the clutch counts as untouched (%.1f)" % dev.clutch())
	await pt.tap(KEY_1)
	await pt.wait(0.4)
	await _put("gas", 0.5)
	await pt.wait(2.0)
	var gear := g.gear
	var grinds := g.grinds
	var stalls := g.stalls
	var v0 := pt.kmh()
	var hard := 0.0
	var step := 0.0
	var speeds: Array[float] = [_fwd()]
	for i in 60 * 2:
		var down := clampf(i / 18.0, 0.0, 1.0) if i < 60 else clampf(1.0 - (i - 60) / 48.0, 0.0, 1.0)
		_set_to("clutch", down)
		_set_to("gas", 0.5 * (1.0 - down))
		await pt.get_tree().physics_frame
		speeds.append(_fwd())
		step = maxf(step, absf(speeds[-1] - speeds[-2]))
		if speeds.size() > 6:
			hard = maxf(hard, absf(speeds[-1] - speeds[-7]) * 10.0)
	pt.log_line("first press at %.1f km/h: hardest %.1f m/s2, biggest step %.2f m/s, engine %.2f" % [v0, hard, step, _spin()])
	pt.check(v0 > 6.0 and dev.clutch() == 0.0, "from then on the pedal is real (%.1f)" % dev.clutch())
	pt.check(c.engine_on and g.stalls == stalls and g.grinds == grinds and g.gear == gear and gear == 1, "no stall, the gear stays (%d)" % g.gear)
	pt.check(hard < 5.0 and step < 0.3, "and no jolt (%.1f m/s2)" % hard)


## "Automatic clutch": as if there were no pedal, whatever the foot does on it.
func _automatic_clutch() -> void:
	var speeds := {}
	for how: String in ["keys", "wheel"]:
		w.real_clutch = false
		await _stand(0)
		c.set_parking_brake(true)
		await _put("clutch", 0.0)
		var grinds := g.grinds
		var stalls := g.stalls
		var dev := pt.p1().dev
		if how == "keys":
			dev.wheel = null
			await pt.tap(KEY_1)
			await pt.wait(0.5)
			pt.key(KEY_W, true)
		else:
			pt.check(dev.clutch() == -1.0, "automatic clutch: no pedal (%.1f)" % dev.clutch())
			await _gear(1)
			await pt.wait(0.25)
			_set_to("gas", 1.0)
		for i in 60:                      # both clocks start when the van gets the gas
			if dev.throttle() > 0.9:
				break
			await pt.physics_frames(1)
		pt.check(g.gear == 1 and g.grinds == grinds, "%s, automatic clutch: first goes in with the pedal up" % how)
		var line: Array[float] = []
		for _i in 5:
			await pt.wait(0.5)
			line.append(snappedf(pt.kmh(), 0.1))
		speeds[how] = line
		if how == "wheel":
			await _put("clutch", 1.0)
			var v0 := pt.kmh()
			await pt.wait(0.5)
			pt.check(g.gear == 1 and pt.kmh() > v0 - 0.5, "the pedal down makes no difference (%.1f to %.1f km/h)" % [v0, pt.kmh()])
			await _put("clutch", 0.0)
			await _put("gas", 0.0)
			await _put("brake", 1.0)
		else:
			pt.key(KEY_W, false)
			pt.key(KEY_S, true)
		await pt.wait(2.5)
		pt.key(KEY_S, false)
		pt.check(c.engine_on and g.stalls == stalls and pt.kmh() < 0.5, "%s, automatic clutch: braked to a stop in gear, no stall" % how)
		dev.wheel = w
		await _rest()
	var worst := 0.0
	for i in 5:
		worst = maxf(worst, absf(speeds["keys"][i] - speeds["wheel"][i]))
	pt.log_line("first gear each half second: keys %s, wheel %s km/h" % [speeds["keys"], speeds["wheel"]])
	pt.check(worst < 1.0, "it drives like without a pedal (%.1f km/h apart at most)" % worst)
	w.real_clutch = true


## Out and in again in second: Windows forgets what was pressed, and the lever says nothing until it moves.
func _replugged() -> void:
	await _drive_in_first()
	await _put("gas", 0.0)
	await _put("clutch", 1.0)
	await _gear(2)
	await _put("gas", 0.5)
	await _ease("clutch", 0.0, 0.5)
	pt.check(g.gear == 2, "(in second)")
	var grinds := g.grinds
	var stalls := g.stalls
	await _unplug()
	pt.check(g.gear == 2, "unplugged: second stays in (%d)" % g.gear)
	await _plug()
	await pt.wait(0.4)
	pt.check(g.gear == 2, "plugged in again, nothing reported yet: second (%d)" % g.gear)
	await _rest()
	await pt.wait(0.4)
	pt.check(g.gear == 2, "the pedals report, the lever has not moved: second (%d)" % g.gear)
	pt.check(c.engine_on and g.grinds == grinds and g.stalls == stalls, "no grind, no stall")
	await _put("clutch", 1.0)
	await _gear(3)
	pt.check(g.gear == 3 and g.grinds == grinds, "the lever moved: third (%d)" % g.gear)


## As Windows does it: gone, then every button up and every axis at nothing.
func _unplug() -> void:
	w.id = -1
	pt.boot._attach_wheel()
	for a: String in AXES:
		_axis(int(AXES[a][0]), 0.0)
		_at[a] = 0.0
	for b: int in BUTTONS.values() + SHIFTER.values():
		_button(b, false)
	await pt.wait(0.4)


func _plug() -> void:
	w.id = ID
	pt.boot._attach_wheel()
	await pt.wait(0.1)


## The plug pulled with the feet on the pedals.
func _lost() -> void:
	await _drive_in_first()
	await _put("clutch", 1.0)
	await _put("steer", 0.5)
	await _put("gas", 1.0)
	var gear := g.gear
	w.id = -1
	await pt.wait(0.3)
	var dev := pt.p1().dev
	pt.check(dev.clutch() == -1.0 and dev.gate() == WheelInput.NO_GATE and dev.throttle() == 0.0 and dev.steer() == 0.0, "the wheel is gone: no gas, no steering, no clutch pedal")
	pt.check(g.gear == gear, "the gear stays in (%d)" % g.gear)
	pt.key(KEY_S, true)
	await pt.wait(2.5)
	pt.key(KEY_S, false)
	pt.check(c.engine_on and pt.kmh() < 0.5, "S stops it, the engine runs on")
	var grinds := g.grinds
	await pt.tap(KEY_2)
	await pt.wait(0.4)
	pt.check(g.gear == 2, "the 2 key: second (%d)" % g.gear)
	await pt.tap(KEY_1)
	await pt.wait(0.4)
	pt.check(g.gear == 1 and g.grinds == grinds, "the 1 key: first, no grind (%d)" % g.gear)
	pt.key(KEY_W, true)
	await pt.wait(2.0)
	pt.key(KEY_D, true)
	await pt.wait(0.4)
	pt.check(pt.kmh() > 10.0 and c._steer > 0.1, "W and D drive it (%.1f km/h)" % pt.kmh())
	pt.key(KEY_W, false)
	pt.key(KEY_D, false)
	pt.key(KEY_S, true)
	await pt.wait(2.0)
	pt.key(KEY_S, false)
	c.set_parking_brake(true)


# --- helpers ------------------------------------------------------------------------------

## On the flat, engine idling, clutch down, handbrake off, this gear in.
func _stand(gear: int) -> void:
	for what: String in ["gas", "brake", "steer"]:
		_set_to(what, 0.0)
	await _put("clutch", 1.0)
	pt._l6_put(flat)
	await _gear(0)
	if not c.engine_on:
		c.toggle_engine()
	if gear != 0:
		await _gear(gear)
	await pt.wait(0.5)
	for i in 600:                        # revs left from the part before are a head start
		if g._spin < Gearbox.IDLE + 0.03:
			break
		await pt.physics_frames(1)


## Pulled away cleanly, in first, clutch up, still on the gas.
func _drive_in_first() -> void:
	await _stand(1)
	await _put("gas", 0.6)
	await _ease("clutch", 0.0, 1.5)
	await pt.wait(2.0)
	pt.check(c.engine_on and pt.kmh() > 8.0, "(under way in first, %.1f km/h)" % pt.kmh())


## The clutch let out over `over` s, then `more` s: hardest pull (m/s2 over a tenth of a second), biggest change of speed
## in one tick, fastest upwards, furthest over, seconds until it pulled 5 m/s2, and the furthest back from `foot`.
func _let_out(over: float, more: float, foot := Transform3D()) -> Dictionary:
	var out := {"pull": 0.0, "step": 0.0, "up": 0.0, "lean": 1.0, "back": 0.0, "soon": 99.0}
	var last := c.linear_velocity
	var speeds: Array[float] = []
	var n := int(over * 60.0)
	for i in n + int(more * 60.0):
		if i <= n:
			_set_to("clutch", 1.0 - (float(i) / n if n > 0 else 1.0))
		await pt.get_tree().physics_frame
		var v := c.linear_velocity
		out["step"] = maxf(out["step"], (v - last).length())
		last = v
		speeds.append(_fwd())
		if speeds.size() > 6:
			out["pull"] = maxf(out["pull"], (speeds[-1] - speeds[-7]) * 10.0)
			if float(out["pull"]) > 5.0:
				out["soon"] = minf(out["soon"], (i + 1) / 60.0)
		out["up"] = maxf(out["up"], v.y)
		out["lean"] = minf(out["lean"], c.global_basis.y.y)
		if foot != Transform3D():
			out["back"] = minf(out["back"], -(foot.affine_inverse() * c.global_position).z)
	return out


## The engine's own speed, 1 = red line.
func _spin() -> float:
	var s: Variant = g.get("_spin")
	return float(s) if s != null else g.rev
