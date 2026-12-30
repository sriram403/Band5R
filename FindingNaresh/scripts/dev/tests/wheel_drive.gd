extends RefCounted
## A racing wheel beside player 1's keyboard, automatic gears: gas, brake, steering, its buttons, the keys still working,
## and the same buttons for a driver on a pad. A pretend wheel (device 7) with a made-up layout. GYM=base

const ID := 7
## what, axis, value at one end (full left, or let go), value at the other: on purpose uneven, two of them the wrong way round
const AXES := {"steer": [3, -0.8, 0.8], "gas": [5, 1.0, -1.0], "brake": [6, -1.0, 1.0], "clutch": [7, 1.0, -0.9]}
const BUTTONS := {"gear_up": 20, "gear_down": 21, "ignition": 22, "handbrake": 23, "horn": 24, "headlights": 25, "blink_l": 26, "blink_r": 27}
const SHIFTER := {1: 12, 2: 13, 3: 14, 4: 15, -1: 16}

var pt: PlayTest
var c: Camper
var g: Gearbox
var w: WheelInput
var _was := {}
var _at := {"gas": 0.0, "brake": 0.0, "clutch": 0.0, "steer": 0.0}      ## where feet and hands are, 0..1 (steer -1..1)


func run(t: PlayTest) -> void:
	_begin(t)
	var dev := pt.p1().dev
	pt.check(dev.kind == InputDevice.Kind.KBM and dev.active and dev.wheel == w, "player 1 is at the keyboard, with the wheel")
	await pt._l6_ready(Vector3(-300, 0, 560))
	g.set_manual(false)
	# nothing has reported yet: every axis says 0.0, which is no half pressed pedal
	pt.check(dev.throttle() == 0.0 and dev.brake() == 0.0 and dev.steer() == 0.0, "plugged in, not touched: no gas, no brake, straight (%.2f %.2f %.2f)" % [dev.throttle(), dev.brake(), dev.steer()])
	await pt.wait(0.8)
	pt.check(c.parking_brake and pt.kmh() < 0.3, "and the van stays where it is")
	await _rest()
	pt.check(dev.throttle() == 0.0 and dev.brake() == 0.0, "pedals let go: nothing (%.2f, %.2f)" % [dev.throttle(), dev.brake()])
	var road := c.global_transform

	# the gas
	var full := await _pull_away(road, 1.0)
	pt.check(not c.parking_brake, "the gas pedal lets the handbrake off")
	var half := await _pull_away(road, 0.5)
	pt.log_line("2.5 s of gas: full %.1f km/h, half %.1f km/h" % [full, half])
	pt.check(full > 15.0, "full gas moves the van (%.1f km/h)" % full)
	pt.check(half > full * 0.25 and half < full * 0.75, "half gas is gentler (%.1f of %.1f km/h)" % [half, full])

	# the brake, then the same pedal is reverse
	var stops := {}
	for much: float in [0.4, 1.0]:
		await _roll(road, 9.0)
		var from := c.global_position
		await _put("brake", much)
		for _i in 60 * 10:
			await pt.get_tree().physics_frame
			if _fwd() < 0.5:
				break
		stops[much] = c.global_position.distance_to(from)
		pt.check(_fwd() < 0.5, "brake at %.1f: it stops from 32 km/h (%.1f m)" % [much, stops[much]])
	pt.check(stops[1.0] < stops[0.4] * 0.85, "the pedal down stops sooner than half down (%.1f, %.1f m)" % [stops[1.0], stops[0.4]])
	await pt.wait(2.0)
	pt.check(_fwd() < -0.5, "the brake held on: backwards (%.1f km/h)" % (_fwd() * 3.6))
	await _put("brake", 0.0)

	# steering
	await _roll(road, 0.0)
	var lock := {}
	for s: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		await _put("steer", s)
		await pt.wait(0.6)
		lock[s] = c._steer / Camper.STEER_MAX
	pt.log_line("standing, wheel -1 / -0.5 / 0 / 0.5 / 1: front wheels %.2f %.2f %.2f %.2f %.2f of full lock" % [lock[-1.0], lock[-0.5], lock[0.0], lock[0.5], lock[1.0]])
	pt.check(lock[1.0] > 0.97 and lock[-1.0] < -0.97 and absf(lock[0.0]) < 0.02, "full left and right are full lock, the middle is straight")
	pt.check(absf(lock[0.5] - 0.5) < 0.04 and absf(lock[-0.5] + 0.5) < 0.04, "half a turn is half the lock")
	w.turn = 2.0
	await _put("steer", 0.25)
	await pt.wait(0.6)
	pt.check(absf(c._steer / Camper.STEER_MAX - 0.5) < 0.04, "steering set to 2: a quarter turn is half the lock (%.2f)" % (c._steer / Camper.STEER_MAX))
	w.turn = 1.0
	var came := {}
	for s: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		await _roll(road, 6.0)
		await _put("gas", 0.3)
		await _put("steer", s)
		await pt.wait(1.5)
		came[s] = -rad_to_deg(angle_difference(road.basis.get_euler().y, c.global_basis.get_euler().y))
	pt.log_line("1.5 s at about 20 km/h, wheel -1 / -0.5 / 0 / 0.5 / 1: came round %.1f %.1f %.1f %.1f %.1f degrees (+ is right)" % [came[-1.0], came[-0.5], came[0.0], came[0.5], came[1.0]])
	pt.check(came[-1.0] < -20.0 and came[1.0] > 20.0, "left goes left, right goes right")
	pt.check(came[-0.5] < -5.0 and came[0.5] > 5.0 and absf(came[-0.5]) < absf(came[-1.0]) * 0.85 and came[0.5] < came[1.0] * 0.85, "half a turn is a wider bend")
	pt.check(absf(came[1.0] + came[-1.0]) < 0.15 * absf(came[1.0]), "both sides alike")
	await _roll(road, 6.0)
	await _put("steer", 0.0)
	await _put("gas", 0.6)
	await pt.wait(3.0)
	var on := road.affine_inverse() * c.global_position
	pt.check(on.z < -10.0 and absf(on.x) < 0.02 * absf(on.z), "centred: straight on (%.2f m aside in %.0f m)" % [on.x, -on.z])

	# the keyboard beside it
	await _roll(road, 0.0)
	pt.key(KEY_W, true)
	await pt.wait(2.0)
	pt.check(pt.kmh() > 10.0, "W still drives (%.1f km/h)" % pt.kmh())
	await _put("gas", 0.4)
	pt.check(dev.throttle() == 1.0, "W and the pedal: the larger counts")
	pt.key(KEY_W, false)
	await pt.wait(0.1)
	pt.check(absf(dev.throttle() - 0.4) < 0.03, "W let go: the pedal goes on (%.2f)" % dev.throttle())
	await _put("gas", 0.0)
	pt.key(KEY_S, true)
	await pt.wait(1.0)
	pt.check(dev.brake() == 1.0, "S still brakes")
	pt.key(KEY_S, false)
	await _put("steer", -0.6)
	pt.key(KEY_D, true)
	await pt.wait(0.6)
	pt.check(c._steer > 0.1, "D steers right though the wheel is left (%.2f)" % c._steer)
	pt.key(KEY_D, false)
	await pt.wait(0.8)
	pt.check(c._steer < -0.1, "D let go: the wheel has it again (%.2f)" % c._steer)
	await _put("steer", 0.0)

	# the shifter in automatic
	await _roll(road, 0.0)
	await _gear(3)
	pt.check(not g.manual and g.gear == Gearbox.N and g.lever.length() < 0.05 and g.grinds == int(_was["grinds"]), "in automatic the shifter does nothing")
	await _gear(0)
	await _press("gear_up")
	pt.check(not g.manual and g.gear == Gearbox.N, "nor does a paddle")

	# the buttons, keyboard driver
	await _buttons("keyboard")
	pt.key(KEY_H, true)
	await pt.wait(0.1)
	pt.check(dev.held("horn") and not dev.rim_held("horn"), "H is the keyboard's horn, not the wheel's")
	pt.key(KEY_H, false)
	await pt.wait(0.1)
	_button(BUTTONS["ignition"], true)
	_button(BUTTONS["ignition"], false)
	await pt.wait(0.3)
	pt.check(not c.engine_on, "a press too short to be seen held still counts")
	await _press("ignition")

	# player 2 drives with a pad, the wheel is theirs
	pt.boot.settings.wheel_for = 2
	pt.boot._on_joy_changed(0, true)
	await pt._pad_let_go()
	pt.p1().exit_vehicle()
	await pt.physics_frames(3)
	var q := pt.p2()
	pt.check(q.dev.kind == InputDevice.Kind.PAD, "player 2 has the pad")
	pt.check(q.dev.wheel == w and pt.p1().dev.wheel == null, "and the wheel, player 1 no longer")
	await _rest()
	q.enter_seat(c, c.seat_nodes["driver"], "driver")
	await pt.wait(0.3)
	await _buttons("pad")
	var pad_full := await _pull_away(road, 1.0)
	pt.check(pad_full > 15.0, "pad driver: the gas pedal drives (%.1f km/h)" % pad_full)
	await _put("gas", 0.0)
	await _put("brake", 1.0)
	await pt.wait(1.5)
	await _put("brake", 0.0)
	q.exit_vehicle()
	await _end()


## Each button does its thing once, held or not.
func _buttons(who: String) -> void:
	if not c.engine_on:
		c.toggle_engine()
	c.set_parking_brake(true)
	c.indicator = 0
	await pt.wait(0.2)
	await _press("handbrake", 0.5)
	pt.check(not c.parking_brake, "%s: the handbrake button lets it off, once" % who)
	await _press("handbrake")
	pt.check(c.parking_brake, "%s: and pulls it" % who)
	await _press("ignition", 0.5)
	pt.check(not c.engine_on, "%s: the ignition button stops the engine" % who)
	await _press("ignition")
	pt.check(c.engine_on, "%s: and starts it" % who)
	for on: bool in [true, false]:
		c.set_parking_brake(on)
		await pt.wait(0.1)
		var with := "%s, handbrake %s" % [who, "on" if on else "off"]
		await _press("blink_l")
		pt.check(c.indicator == 2, "%s: left indicator (%d)" % [with, c.indicator])
		await _press("blink_r")
		pt.check(c.indicator == 1, "%s: right indicator (%d)" % [with, c.indicator])
		await _press("blink_r")
		pt.check(c.indicator == 0, "%s: again, off (%d)" % [with, c.indicator])
		var lit := c.headlights_on
		await _press("headlights")
		pt.check(c.headlights_on != lit and c.indicator == 0, "%s: headlights, nothing else" % with)
		await _press("headlights")
		pt.check(c.headlights_on == lit, "%s: and back" % with)
	_button(BUTTONS["horn"], true)
	await pt.wait(0.2)
	pt.check(c.driver != null and c.driver.dev.held("horn") and c.driver.dev.rim_held("horn"), "%s: the horn while it is held, known as the wheel's" % who)
	_button(BUTTONS["horn"], false)
	await pt.wait(0.2)
	pt.check(c.driver != null and not c.driver.dev.held("horn"), "%s: quiet when let go" % who)
	c.set_parking_brake(true)


## From standing on the handbrake, this much gas for 2.5 s: km/h.
func _pull_away(xf: Transform3D, gas: float) -> float:
	await _roll(xf, 0.0)
	c.set_parking_brake(true)
	await _put("gas", gas)
	await pt.wait(2.5)
	return pt.kmh()


# --- the pretend wheel ------------------------------------------------------------

func _begin(t: PlayTest) -> void:
	pt = t
	c = pt.camper()
	g = c.gearbox
	var seats: Array = []
	for p: PlayerRig in pt.boot.players:
		seats.append([p.seat_role if p.seat != null else "", p.global_position, p.yaw])
	var s: GameSettings = pt.boot.settings
	_was = {"wheel": s.wheel, "wheel_for": s.wheel_for, "xf": c.global_transform, "manual": g.manual, "setting": s.manual_gears, "engine": c.engine_on,
		"brake": c.parking_brake, "lights": c.headlights_on, "blink": c.indicator, "fuel": c.fuel, "battery": c.battery, "temp": c.temp,
		"seats": seats, "grinds": g.grinds, "stalls": g.stalls}
	w = WheelInput.new()
	w.pinned = true
	w.id = ID
	w.name = "test wheel"
	w.axes = AXES.duplicate(true)
	w.buttons = BUTTONS.duplicate()
	w.gate = SHIFTER.duplicate()
	w.turn = 1.0
	s.wheel = w
	s.wheel_for = 1
	pt.boot._attach_wheel()


## The wheel away, the van and the players back where they were.
func _end() -> void:
	for a: String in AXES:
		_axis(int(AXES[a][0]), 0.0)
	for b: int in BUTTONS.values() + SHIFTER.values():
		_button(b, false)
	await pt.wait(0.1)
	var set_was: GameSettings = pt.boot.settings
	set_was.wheel = _was["wheel"]
	set_was.wheel_for = int(_was["wheel_for"])
	pt.boot._attach_wheel()
	for p: PlayerRig in pt.boot.players:
		if p.seat != null:
			p.exit_vehicle()
	await pt.physics_frames(3)
	g.set_manual(bool(_was["manual"]))
	g.grinds = int(_was["grinds"])      # other tests count from a van that never ground its gears
	g.stalls = int(_was["stalls"])
	set_was.manual_gears = bool(_was["setting"])
	set_was.save()
	pt._l6_put(_was["xf"])
	c.set_parking_brake(bool(_was["brake"]))
	c.engine_on = bool(_was["engine"])
	c.set_headlights(bool(_was["lights"]))
	c.indicator = int(_was["blink"])
	c.fuel = float(_was["fuel"])
	c.battery = float(_was["battery"])
	c.temp = float(_was["temp"])
	for i in pt.boot.players.size():
		var p: PlayerRig = pt.boot.players[i]
		var s: Array = _was["seats"][i]
		if String(s[0]) != "":
			p.enter_seat(c, c.seat_nodes[s[0]], String(s[0]))
		else:
			await pt.place_player(p, s[1], float(s[2]))
	await pt.physics_frames(5)


## Delivered at once, not with the next picture: on a busy PC a pedal moved tick by tick came in lumps of ten ticks.
func _axis(axis: int, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = ID
	e.axis = axis as JoyAxis
	e.axis_value = v
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _button(b: int, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = ID
	e.button_index = b as JoyButton
	e.pressed = down
	e.pressure = 1.0 if down else 0.0
	Input.parse_input_event(e)
	Input.flush_buffered_events()


## A pedal 0..1 or the wheel -1..1, at once and without waiting.
func _set_to(what: String, v: float) -> void:
	_at[what] = v
	var row: Array = AXES[what]
	_axis(int(row[0]), lerpf(float(row[1]), float(row[2]), (v + 1.0) * 0.5 if what == "steer" else v))


func _put(what: String, v: float) -> void:
	_set_to(what, v)
	await pt.wait(0.1)


## Moved evenly over some seconds, like a foot.
func _ease(what: String, to: float, seconds: float) -> void:
	var from: float = _at[what]
	var n := maxi(1, int(seconds * 60.0))
	for i in n:
		_set_to(what, lerpf(from, to, (i + 1.0) / n))
		await pt.get_tree().physics_frame


## Hands and feet off. Also what wakes the wheel up: before any button, for one that is down in the wheel's first report
## is no press.
func _rest() -> void:
	for a: String in AXES:
		_set_to(a, 0.0)
	await pt.wait(0.15)


func _press(action: String, hold_s := 0.1) -> void:
	_button(BUTTONS[action], true)
	await pt.wait(hold_s)
	_button(BUTTONS[action], false)
	await pt.wait(0.2)


## The real lever: out of its gear, then into this one (0 = neutral).
func _gear(to: int) -> void:
	for b: int in SHIFTER.values():
		if Input.is_joy_button_pressed(ID, b as JoyButton):
			_button(b, false)
			await pt.wait(0.1)
	if to != 0:
		_button(SHIFTER[to], true)
	await pt.wait(0.4)


## Everything let go, the van here with the engine on and the handbrake off, rolling at v m/s.
func _roll(xf: Transform3D, v: float) -> void:
	await _rest()
	if not c.engine_on:
		c.toggle_engine()
	pt._l6_put(xf, v)
	await pt.wait(0.1 if v > 0.0 else 0.4)


func _fwd() -> float:
	return -c.global_basis.z.dot(c.linear_velocity)
