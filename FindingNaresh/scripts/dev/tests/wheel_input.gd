extends RefCounted
## The racing wheel in play (the user, 2026-12-25: a PXN V10 with pedals and a gear lever): what a learned wheel says, its
## tuning, how it is kept, whose it is, and what it must never do. The wheel is a pretend one, device 7.

const W := 7
const STUCK := 11                  ## the real one holds this button down for ever (a gamepad's D-pad up)
## A made-up mapping, on purpose with a gamepad's A, B and Start among the buttons.
const BUTTONS := {"gear_up": 4, "gear_down": 5, "horn": 0, "headlights": 6, "handbrake": 1, "ignition": 10}
const GATE := {1: 12, 2: 13, 3: 14, 4: 15, -1: 16}
## The tuning as agreed: [normal, least, most].
const FEEL := {"turn": [1.5, 1.0, 3.0], "steer_curve": [1.0, 1.0, 2.5], "steer_dead": [0.01, 0.0, 0.1],
	"gas_curve": [1.0, 0.5, 2.0], "brake_curve": [1.0, 0.5, 2.0], "pedal_dead": [0.04, 0.0, 0.2], "bite": [0.5, 0.3, 0.7]}

var pt: PlayTest
var b: Node


func run(t: PlayTest) -> void:
	pt = t
	b = pt.boot
	_unwoken()
	_button(STUCK, true)
	_mapping()
	_clutch_and_gate()
	_feel()
	_down_already()
	_kept()
	await _in_play()
	_let_go()


# --- the pretend wheel -----------------------------------------------------------

func _axis(a: int, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = W
	e.axis = a as JoyAxis
	e.axis_value = v
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _button(i: int, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = W
	e.button_index = i as JoyButton
	e.pressed = down
	e.pressure = 1.0 if down else 0.0
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _let_go() -> void:
	for i in 40:
		if Input.is_joy_button_pressed(W, i as JoyButton):
			_button(i, false)
	for a in 10:
		_axis(a, 0.0)


## Hands and feet off it: the wheel in the middle, the pedals up.
func _rest() -> void:
	_axis(0, 0.0)
	_axis(1, -1.0)
	_axis(2, 1.0)
	_axis(3, 1.0)


## A pedal pressed this far, 0..1.
func _foot(pedal: String, k: float) -> void:
	match pedal:
		"gas": _axis(1, lerpf(-1.0, 1.0, k))
		"brake": _axis(2, lerpf(1.0, -1.0, k))
		"clutch": _axis(3, lerpf(1.0, -1.0, k))


func _wheel() -> WheelInput:
	var w := WheelInput.new()
	w.pinned = true
	w.id = W
	w.name = "Pretend wheel"
	w.axes = {"steer": [0, -0.8, 0.8], "gas": [1, -1.0, 1.0], "brake": [2, 1.0, -1.0], "clutch": [3, 1.0, -1.0]}
	w.buttons = BUTTONS.duplicate()
	w.gate = GATE.duplicate()
	w.turn = 1.0
	return w


## The clutch counts only once it has been down.
func _clutch_once(w: WheelInput) -> WheelInput:
	_foot("clutch", 1.0)
	w.clutch()
	_foot("clutch", 0.0)
	return w


func _near(v: float, want: float, what: String, off := 0.03) -> void:
	pt.check(absf(v - want) <= off, "%s (%.3f, wanted %.3f)" % [what, v, want])


# --- what it says ----------------------------------------------------------------

## Axes 8 and 9 have never moved in this run: they read exactly 0.0, as a real wheel does until its first report.
func _unwoken() -> void:
	var w := _wheel()
	w.axes = {"steer": [8, -1.0, 0.5], "gas": [9, 1.0, -1.0], "brake": [9, -1.0, 1.0], "clutch": [9, 1.0, -1.0]}
	pt.check(w.throttle() == 0.0 and w.brake() == 0.0 and w.clutch() == -1.0, "no word from the wheel yet: every pedal is up")
	pt.check(w.steer() == 0.0, "and it is straight, though its middle is not 0")
	pt.check(w.gear() == WheelInput.NO_GATE, "and the lever says nothing, not neutral")
	_axis(8, 0.5)
	_axis(9, 1.0)
	_near(w.steer(), 1.0, "awake: full right")
	pt.check(w.throttle() == 0.0, "awake: the gas is up")
	pt.check(w.brake() == 1.0, "awake: the brake is down")
	pt.check(w.gear() == 0, "awake: the lever is in neutral")
	_axis(8, 0.0)
	_axis(9, 0.0)
	_near(w.throttle(), 0.5, "awake, 0 is half the gas")
	_near(w.brake(), 0.5, "awake, 0 is half the brake")
	_near(w.steer(), 1.0 / 3.0, "awake, 0 is right of a middle at -0.25")


func _mapping() -> void:
	var w := _wheel()
	_rest()
	pt.check(w.is_set_up() and w.present(), "steering, gas and brake known: set up, and plugged in")
	pt.check(w.steer() == 0.0, "straight")
	for row: Array in [[-0.8, -1.0], [0.8, 1.0], [0.4, 0.5], [-0.4, -0.5], [1.0, 1.0], [-1.0, -1.0]]:
		_axis(0, row[0])
		_near(w.steer(), row[1], "the wheel at %.1f" % row[0])
	_axis(0, 0.005)
	pt.check(w.steer() == 0.0, "a hair off the middle is straight")
	# sensitivity
	_axis(0, 0.2)
	var was := 0.0
	for turn: float in [1.0, 1.5, 2.0, 3.0]:
		w.turn = turn
		_near(w.steer(), 0.25 * turn, "a quarter turn at sensitivity %.1f" % turn)
		pt.check(w.steer() > was, "more sensitive steers more")
		was = w.steer()
	_axis(0, 0.6)
	pt.check(w.steer() == 1.0, "never more than full lock")
	w.turn = 1.0
	w.axes["steer"] = [0, 0.8, -0.8]
	_near(w.steer(), -0.75, "a wheel that counts the other way")
	# pedals: one that counts up, one that counts down
	for row: Array in [[0.0, 0.0], [0.03, 0.0], [0.5, 0.5], [0.97, 1.0], [1.0, 1.0]]:
		var off := 0.03 if row[0] == 0.5 else 0.001
		_foot("gas", row[0])
		_foot("brake", row[0])
		_near(w.throttle(), row[1], "gas pressed %d %%" % roundi(row[0] * 100.0), off)
		_near(w.brake(), row[1], "brake (upside down) pressed %d %%" % roundi(row[0] * 100.0), off)
	_rest()
	w.axes.erase("brake")
	pt.check(not w.is_set_up(), "without a brake it is not set up")
	pt.check(not WheelInput.new().is_set_up() and not WheelInput.new().present(), "a new one is neither set up nor there")


func _clutch_and_gate() -> void:
	var w := _wheel()
	_rest()
	pt.check(w.clutch() == -1.0, "a clutch never touched: automatic")
	_foot("clutch", 0.3)
	pt.check(w.clutch() == -1.0, "a foot resting on it is not using it")
	_foot("clutch", 1.0)
	pt.check(w.clutch() == 1.0, "clutch on the floor")
	_foot("clutch", 0.0)
	pt.check(w.clutch() == 0.0, "clutch up again: from now on it counts")
	_foot("clutch", 0.5)
	_near(w.clutch(), 0.5, "clutch halfway")
	_foot("clutch", 1.0)
	w.real_clutch = false
	pt.check(w.clutch() == -1.0, "automatic clutch chosen: no clutch")
	w.real_clutch = true
	w.id = -1
	pt.check(w.clutch() == -1.0 and w.gear() == WheelInput.NO_GATE, "unplugged: no clutch, no shifter")
	pt.check(w.throttle() == 0.0 and w.brake() == 0.0 and w.steer() == 0.0 and not w.held("horn"), "unplugged: nothing is pressed")
	_foot("clutch", 0.0)
	w.id = W
	pt.check(w.clutch() == -1.0, "plugged in again: it must be used first again")
	w.axes.erase("clutch")
	_foot("clutch", 1.0)
	pt.check(w.clutch() == -1.0, "no clutch pedal: no clutch")
	pt.check(w.gear() == 0, "the lever in no gear: neutral")
	for g: int in GATE:
		_button(GATE[g], true)
		pt.check(w.gear() == g, "the lever in gear %d (%d)" % [g, w.gear()])
		_button(GATE[g], false)
	pt.check(w.gear() == 0, "out again: neutral")
	# pulled out in third: Windows forgets the button, which must not read as neutral
	_button(GATE[3], true)
	w.watch()
	w.id = -1
	_button(GATE[3], false)
	w.id = W
	w.watch()
	pt.check(w.awake() and w.gear() == WheelInput.NO_GATE, "plugged in again after third: the lever says nothing, not neutral")
	_button(GATE[2], true)
	pt.check(w.gear() == 2, "until it goes into a gear")
	_button(GATE[2], false)
	pt.check(w.gear() == 0, "then neutral is neutral again")
	w.gate = {}
	_button(12, true)
	pt.check(w.gear() == WheelInput.NO_GATE, "no shifter learned: none, whatever is pressed")
	_button(12, false)
	for a: String in BUTTONS:
		_button(BUTTONS[a], true)
		pt.check(w.held(a) and w.action_of(BUTTONS[a]) == a, "button %d is %s" % [BUTTONS[a], a])
		_button(BUTTONS[a], false)
		pt.check(not w.held(a), "%s let go" % a)
	pt.check(w.action_of(33) == "" and not w.held("blink_l"), "an unknown button is nothing, an unlearned action is never held")
	# a player's device without a wheel, with one, and parked
	var d := InputDevice.keyboard()
	pt.check(d.clutch() == -1.0 and d.gate() == WheelInput.NO_GATE, "a keyboard alone has no clutch and no shifter")
	_foot("clutch", 0.0)
	d.wheel = _wheel()
	d.poll()
	pt.check(d.clutch() == -1.0, "with the wheel, its clutch not touched yet: automatic")
	_foot("clutch", 1.0)
	d.poll()                      # nobody asks for the clutch while it is down: it counts all the same
	_foot("gas", 1.0)
	_axis(0, 0.8)
	_foot("clutch", 0.5)
	_button(14, true)
	_near(d.throttle(), 1.0, "with the wheel: its gas")
	_near(d.steer(), 1.0, "its steering")
	_near(d.clutch(), 0.5, "its clutch")
	pt.check(d.gate() == 3, "its lever")
	d.active = false
	pt.check(d.throttle() == 0.0 and d.brake() == 0.0 and d.steer() == 0.0 and d.clutch() == -1.0 and d.gate() == WheelInput.NO_GATE,
		"a parked player's wheel does nothing")
	_button(14, false)
	_rest()


# --- the tuning ------------------------------------------------------------------

func _is_normal(w: WheelInput) -> bool:
	var ok := w.real_clutch
	for f: String in FEEL:
		ok = ok and is_equal_approx(float(w.get(f)), FEEL[f][0])
	return ok


func _feel() -> void:
	pt.check(_is_normal(WheelInput.new()), "a new wheel has the normal feel")
	# each one alone, at its least and most: the ends stay the ends
	for f: String in FEEL:
		for v: float in [FEEL[f][1], FEEL[f][2]]:
			var one := _clutch_once(_wheel())
			one.set(f, v)
			var ends := true
			for side: float in [-1.0, 1.0]:
				_axis(0, side * 0.8)
				ends = ends and is_equal_approx(one.steer(), side)
			_axis(0, 0.0)
			ends = ends and one.steer() == 0.0
			for k: float in [0.0, 1.0]:
				for pedal: String in ["gas", "brake", "clutch"]:
					_foot(pedal, k)
				ends = ends and is_equal_approx(one.throttle(), k) and is_equal_approx(one.brake(), k) and is_equal_approx(one.clutch(), k)
			pt.check(ends, "%s at %.2f: nothing stays nothing, all stays all" % [f, v])
	_rest()
	# steering
	var w := _wheel()
	w.steer_dead = 0.0
	for side: float in [-1.0, 1.0]:
		_axis(0, side * 0.4)
		w.steer_curve = 1.0
		_near(w.steer(), side * 0.5, "even steering: half is half", 0.001)
		w.steer_curve = 2.0
		_near(w.steer(), side * 0.25, "softer in the middle: half is a quarter", 0.001)
		w.steer_curve = 2.5
		_near(w.steer(), side * pow(0.5, 2.5), "softest", 0.001)
	w.steer_curve = 1.0
	w.steer_dead = 0.1
	_axis(0, 0.8 * 0.09)
	pt.check(w.steer() == 0.0, "a dead spot of a tenth: just inside it, straight")
	_axis(0, 0.8 * 0.12)
	pt.check(w.steer() > 0.0 and w.steer() < 0.1, "just outside it begins gently (%.3f)" % w.steer())
	# gas and brake, each its own
	w = _wheel()
	_rest()
	for heard: float in [w.throttle(), w.brake()]:      # the pedals have been heard: half way reads exactly 0.0
		pt.check(heard == 0.0, "at rest: nothing (%.3f)" % heard)
	w.pedal_dead = 0.0
	_foot("gas", 0.5)
	_foot("brake", 0.5)
	w.gas_curve = 0.5
	_near(w.throttle(), sqrt(0.5), "quick gas: half is more", 0.001)
	_near(w.brake(), 0.5, "and the brake is as it was", 0.001)
	w.gas_curve = 2.0
	w.brake_curve = 0.5
	_near(w.throttle(), 0.25, "gentle gas: half is a quarter", 0.001)
	_near(w.brake(), sqrt(0.5), "quick brake", 0.001)
	w.brake_curve = 2.0
	_near(w.brake(), 0.25, "gentle brake", 0.001)
	# the pedals' dead spot, at both ends of all three
	w = _clutch_once(_wheel())
	w.pedal_dead = 0.2
	for row: Array in [[0.19, 0.0], [0.5, 0.5], [0.81, 1.0]]:
		for pedal: String in ["gas", "brake", "clutch"]:
			_foot(pedal, row[0])
		_near(w.throttle(), row[1], "dead spot of a fifth, the gas at %.2f" % row[0], 0.001)
		_near(w.brake(), row[1], "the brake", 0.001)
		_near(w.clutch(), row[1], "the clutch", 0.001)
	# where the clutch bites: that place always reads one half, straight lines on both sides
	w = _clutch_once(_wheel())
	w.pedal_dead = 0.0
	for bite: float in [0.3, 0.5, 0.7]:
		w.bite = bite
		for row: Array in [[0.0, 0.0], [bite * 0.5, 0.25], [bite, 0.5], [(1.0 + bite) * 0.5, 0.75], [1.0, 1.0]]:
			_foot("clutch", row[0])
			_near(w.clutch(), row[1], "biting at %.1f, the pedal at %.2f" % [bite, row[0]], 0.001)
	_rest()
	# another wheel takes over the feel and only the feel; back to normal
	var other := _wheel()
	other.guid = "mine"
	other.axes["gas"] = [5, 0.0, 1.0]
	_tune(w)
	other.copy_feel(w)
	pt.check(_same_feel(w, other), "the feel is taken over")
	pt.check(other.guid == "mine" and other.axes["gas"][0] == 5 and other.id == W, "and nothing else")
	other.reset_feel()
	pt.check(_is_normal(other), "back to the normal feel")
	pt.check(other.axes["gas"][0] == 5 and other.gate.size() == 5 and other.buttons == BUTTONS, "what was learned stays")
	# kept within its limits
	for i: int in [1, 2]:
		var d := {}
		for f: String in FEEL:
			d[f] = -50.0 if i == 1 else 50.0
		other.from_dict(d)
		var ok := true
		for f: String in FEEL:
			ok = ok and is_equal_approx(float(other.get(f)), FEEL[f][i])
		pt.check(ok, "far too %s in the file: the end of what is allowed" % ["little", "much"][i - 1])
	var rubbish := ["x", null, [], {}, true, NAN, INF]
	var junk := {"real_clutch": "maybe"}
	for f: String in FEEL:
		junk[f] = rubbish[junk.size() - 1]
	other.from_dict(junk)
	pt.check(_is_normal(other), "rubbish in the file: the normal feel")


## Everything away from normal.
func _tune(w: WheelInput) -> void:
	w.turn = 2.2
	w.steer_curve = 1.7
	w.steer_dead = 0.05
	w.gas_curve = 0.7
	w.brake_curve = 1.6
	w.pedal_dead = 0.1
	w.bite = 0.35
	w.real_clutch = false


func _same_feel(a: WheelInput, c: WheelInput) -> bool:
	var ok := a.real_clutch == c.real_clutch
	for f: String in FEEL:
		ok = ok and is_equal_approx(float(a.get(f)), float(c.get(f)))
	return ok


# --- presses ---------------------------------------------------------------------

## A button that was down all along is no press: at the first report, on being lent, plugged in again, or taken over by TAB.
## Its own device, polled by hand.
func _down_already() -> void:
	var lamp: int = BUTTONS["headlights"]
	var d := InputDevice.keyboard()
	for moment: String in ["with its first report", "when it is lent", "when it is plugged in again", "when TAB takes it over"]:
		for a in 4:
			_axis(a, 0.0)
		if moment != "with its first report":
			_rest()
		var w := _wheel()
		d.wheel = null
		d.poll()
		match moment:
			"with its first report":
				d.wheel = w
				d.poll()
				_rest()
				_button(lamp, true)
			"when it is lent":
				_button(lamp, true)
				d.wheel = w
			"when it is plugged in again":
				d.wheel = w
				d.poll()
				w.id = -1
				d.poll()
				_button(lamp, true)
				w.id = W
			"when TAB takes it over":
				d.wheel = w
				d.active = false
				d.poll()
				_button(lamp, true)
				d.take_over()
		var seen := false
		for i in 3:
			d.poll()
			seen = seen or d.just_pressed("headlights") or d.held("headlights") or d.rim_pressed("headlights") or d.rim_held("headlights")
		pt.check(not seen, "down %s: no press" % moment)
		_button(lamp, false)
		d.poll()
		_button(lamp, true)
		d.poll()
		pt.check(d.just_pressed("headlights") and d.rim_pressed("headlights") and d.rim_held("headlights"), "let go and pressed: a press, from the wheel")
		d.poll()
		pt.check(d.held("headlights") and d.rim_held("headlights") and not d.just_pressed("headlights") and not d.rim_pressed("headlights"), "one press only")
		_button(lamp, false)
		d.poll()
	# the same action on the keyboard is not the wheel's
	pt.key(KEY_PAGEUP, true)
	Input.flush_buffered_events()
	d.poll()
	pt.check(d.just_pressed("gear_up") and not d.rim_pressed("gear_up") and not d.rim_held("gear_up"), "the key's gear up is not from the wheel")
	pt.key(KEY_PAGEUP, false)
	Input.flush_buffered_events()
	d.poll()
	_button(BUTTONS["gear_up"], true)
	d.poll()
	pt.check(d.just_pressed("gear_up") and d.rim_pressed("gear_up"), "the paddle's is")
	_button(BUTTONS["gear_up"], false)


# --- how it is kept --------------------------------------------------------------

func _same(a: WheelInput, c: WheelInput, what: String) -> void:
	pt.check(c.guid == a.guid and c.name == a.name and _same_feel(a, c), what + ": name and feel")
	var ok := c.axes.size() == a.axes.size() and c.buttons.size() == a.buttons.size() and c.gate.size() == a.gate.size()
	for k: String in a.axes:
		for i in 3:
			ok = ok and c.axes.has(k) and is_equal_approx(float(c.axes[k][i]), float(a.axes[k][i]))
	for k: String in a.buttons:
		ok = ok and c.buttons.get(k, -1) == a.buttons[k]
	for k: int in a.gate:
		ok = ok and c.gate.get(k, -1) == a.gate[k]
	pt.check(ok, what + ": every pedal, button and gear")
	c.pinned = true
	c.id = W
	_foot("gas", 1.0)
	_button(16, true)
	pt.check(c.is_set_up() and c.throttle() == 1.0 and c.gear() == -1, what + ": it works as before")
	_button(16, false)
	_rest()


func _kept() -> void:
	var w := _wheel()
	w.guid = "0300abcd"
	_tune(w)
	var d := w.to_dict()
	pt.check(not d.has("id"), "the device number is not kept: it changes with every plugging in")
	var again := WheelInput.new()
	again.from_dict(d)
	pt.check(again.id == -1, "loaded: not plugged in until found")
	_same(w, again, "kept and loaded")
	# through a settings file's text
	var cfg := ConfigFile.new()
	cfg.set_value("input", "wheel", d)
	var read := ConfigFile.new()
	pt.check(read.parse(cfg.encode_to_text()) == OK, "it can be written as text")
	again = WheelInput.new()
	again.from_dict(read.get_value("input", "wheel", {}))
	_same(w, again, "through a file")
	# the settings themselves
	var s: GameSettings = b.settings
	var was: WheelInput = s.wheel
	var who: int = s.wheel_for
	s.wheel = w
	s.wheel_for = 2
	s.save()
	var s2 := GameSettings.new()
	s2.load_file()
	pt.check(s2.wheel_for == 2, "whose it is, is saved")
	_same(w, s2.wheel, "in the settings")
	s.wheel = was
	s.wheel_for = who
	s.save()
	# rubbish in the file
	var n := 0
	for junk: Dictionary in [{}, {"axes": 5, "buttons": "x", "gate": [1], "turn": "fast", "real_clutch": null, "guid": 3, "name": []},
			{"axes": {"steer": [0, -1.0], "gas": "x", "brake": [2, 0.0, 1.0]}}, {"axes": {"steer": [0, "a", {}], "gas": [], "brake": null}},
			{"axes": {"steer": [500, -1.0, 1.0], "gas": [-3, 0.0, 1.0], "brake": [99, 0.0, 1.0]}, "buttons": {"horn": "no", 5: 5},
				"gate": {"one": 12, 2: null}, "turn": 99.0},
			{"axes": {"steer": [0, 0.5, 0.5], "gas": [1, -1.0, -1.0], "brake": [2, 1.0, 1.0]}, "turn": -4.0}]:
		n += 1
		var j := WheelInput.new()
		j.from_dict(junk)
		j.pinned = true
		j.id = W
		var sane := true
		for v: float in [j.steer(), j.throttle(), j.brake()]:
			sane = sane and is_finite(v) and absf(v) <= 1.0
		pt.check(sane and not j.held("horn") and j.gear() in [0, WheelInput.NO_GATE], "rubbish %d in the file harms nothing" % n)
		if n <= 4:
			pt.check(not j.is_set_up(), "and rubbish %d is not a wheel" % n)


# --- in the running game ---------------------------------------------------------

func _in_play() -> void:
	var s: GameSettings = b.settings
	var was: WheelInput = s.wheel
	var who: int = s.wheel_for
	var controls: int = s.controls
	var layout: int = b.layout
	var pads: Array[int] = b._test_pads.duplicate()
	var wheels: Array[int] = b._test_wheels.duplicate()
	var only: bool = b._only_test_pads
	b._test_pads.clear()
	b._only_test_pads = true
	s.controls = 0
	b._use_devices(0)
	b._set_layout(Boot.Layout.SOLO)
	if b.kbm_owner != 0:
		await pt.tap(KEY_TAB)
	_rest()
	s.wheel = _wheel()
	_used_by(1)
	await pt.physics_frames(2)
	await _whose()
	await _driving()
	await _on_foot()
	await _menus()
	await _unplugged()
	# everything back
	if b.paused:
		b._toggle_pause()
	_let_go()
	if b.keyboard_shared() and b.kbm_owner != 0:
		await pt.tap(KEY_TAB)
	b._test_pads = pads
	b._test_wheels = wheels
	b._only_test_pads = only
	s.wheel = was
	s.wheel_for = who
	s.controls = controls
	s.save()
	b._use_devices(controls)
	b._attach_wheel()
	b._set_layout(layout)
	await pt.physics_frames(3)


func _used_by(who: int) -> void:
	b.settings.wheel_for = who
	b._attach_wheel()


## Player i + 1 has the wheel and the other one hasn't.
func _has(i: int) -> bool:
	return b.devices[i].wheel != null and b.devices[1 - i].wheel == null


func _whose() -> void:
	pt.check(b.keyboard_shared() and _has(0), "alone at the keyboard as player 1: the wheel is player 1's")
	await pt.tap(KEY_TAB)
	pt.check(b.kbm_owner == 1 and _has(1), "TAB: the wheel goes along to player 2")
	_foot("gas", 1.0)
	pt.check(b.devices[1].throttle() == 1.0 and b.devices[0].throttle() == 0.0, "its gas is player 2's only")
	_foot("gas", 0.0)
	await pt.tap(KEY_TAB)
	pt.check(b.kbm_owner == 0 and _has(0), "TAB again: back to player 1")
	b._on_joy_changed(0, true)
	await pt.physics_frames(2)
	pt.check(not b.keyboard_shared() and _has(0), "player 2 has a controller, the wheel stays player 1's")
	_used_by(2)
	pt.check(_has(1) and b.devices[1].kind == InputDevice.Kind.PAD and b.devices[1].pad == 0, "set to player 2: beside their controller")
	_used_by(0)
	pt.check(b.devices[0].wheel == null and b.devices[1].wheel == null, "set to nobody: neither has it")
	_used_by(2)
	b._on_joy_changed(0, false)
	await pt.physics_frames(2)
	if b.paused:
		b._toggle_pause()
	b._set_layout(Boot.Layout.SOLO)
	pt.check(b.keyboard_shared() and _has(b.kbm_owner), "the controller is lost: the wheel is with whoever is at the keyboard")
	if b.kbm_owner != 0:
		await pt.tap(KEY_TAB)
	_used_by(1)
	await pt.physics_frames(2)


func _driving() -> void:
	var c := pt.camper()
	var p := pt.p1()
	for pl: PlayerRig in b.players:
		if pl.seat != null:
			pl.force_exit = true
	await pt.physics_frames(5)
	await pt.seat_p1_driver()
	pt.check(p.seat != null and c.driver == p, "player 1 at the wheel")
	_axis(0, 0.8)
	await pt.wait(0.8)
	var right: float = c.steering
	_axis(0, -0.8)
	await pt.wait(0.8)
	var left: float = c.steering
	_axis(0, 0.0)
	pt.check(absf(right) > 0.05 and absf(left) > 0.05 and signf(right) != signf(left),
		"the front wheels follow it, right %.2f and left %.2f" % [right, left])
	# keys still work beside it
	pt.key(KEY_D, true)
	await pt.physics_frames(4)
	pt.check(p.dev.steer() == 1.0, "D still steers")
	pt.key(KEY_D, false)
	await pt.physics_frames(4)
	# a tap between two ticks, and a long press: each is one press
	var lights: bool = c.headlights_on
	_button(BUTTONS["headlights"], true)
	_button(BUTTONS["headlights"], false)
	await pt.wait(0.2)
	pt.check(c.headlights_on != lights, "the shortest tap on the wheel's lights button is seen, once")
	_button(BUTTONS["headlights"], true)
	await pt.wait(0.4)
	pt.check(c.headlights_on == lights, "held down it is one press")
	_button(BUTTONS["headlights"], false)
	await pt.physics_frames(4)
	var hb: bool = c.parking_brake
	_button(BUTTONS["handbrake"], true)
	await pt.wait(0.15)
	_button(BUTTONS["handbrake"], false)
	pt.check(c.parking_brake != hb, "the wheel's handbrake button works it")
	await pt.wait(0.1)
	if c.parking_brake != hb:
		c.set_parking_brake(hb)
	if c.headlights_on != lights:
		c.set_headlights(lights)


func _on_foot() -> void:
	var p := pt.p1()
	if p.seat != null:
		p.force_exit = true
	await pt.wait(1.0)
	pt.check(p.seat == null, "player 1 on foot")
	var at: Vector3 = p.global_position
	var yaw: float = p.yaw
	var van: Vector3 = pt.camper().global_position
	_axis(0, 0.8)
	_foot("gas", 1.0)
	var acted := false
	for i: int in [0, 1, 4, 12]:          # on a gamepad: jump, crouch, view, the map
		_button(i, true)
		await pt.wait(0.15)
		for a: String in ["jump", "crouch", "interact", "map"]:
			acted = acted or p.dev.held(a)
		_button(i, false)
	pt.check(p.dev.move() == Vector2.ZERO and Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() < 0.05,
		"on foot the wheel and the gas walk nobody")
	pt.check(absf(p.yaw - yaw) < 0.005, "nor turn anybody's head")
	pt.check(not acted and not p.map_open, "its buttons are not a gamepad's")
	pt.check(pt.camper().global_position.distance_to(van) < 0.1, "and the empty van stays")
	_rest()
	pt.key(KEY_W, true)
	await pt.physics_frames(3)
	pt.check(p.dev.move().y == 1.0, "W still walks")
	pt.key(KEY_W, false)
	await pt.physics_frames(3)


## In a gamepad's numbers: A 0, B 1, Start 6, D-pad down 12, left 13, right 14 (up, 11, is the one held for ever).
func _menus() -> void:
	for i: int in [6, 0, 1]:
		_button(i, true)
		await pt.wait(0.05)
		_button(i, false)
	pt.check(not b.paused, "no button of the wheel pauses the game")
	await pt.tap(KEY_ESCAPE)
	if not b.paused:
		await pt.tap(KEY_ESCAPE)            # the first one put away a note
	pt.check(b.paused and b.menu == "pause", "Esc does")
	var sel: int = b.menu_sel
	for i: int in [12, 13, 14, 1, 6, 0]:
		_button(i, true)
		await pt.wait(0.05)
		pt.check(b.paused and b.menu == "pause" and b.menu_sel == sel, "in the menu the wheel's button %d does nothing" % i)
		_button(i, false)
		if not b.paused or b.menu != "pause":
			break
	if b.paused:
		sel = b.menu_sel
		await pt.tap(KEY_DOWN)
		pt.check(b.menu_sel == sel + 1, "the keyboard still moves in it")
		b._toggle_pause()
	await pt.physics_frames(2)


func _unplugged() -> void:
	pt.check(not b.paused, "playing on")
	b._on_joy_changed(W, false)
	await pt.physics_frames(2)
	pt.check(b.paused, "the wheel unplugged: the game pauses")
	pt.check(String(b.pause_note).to_lower().contains("wheel"), "and says that it was the wheel ('%s')" % b.pause_note)
	pt.check(b.devices[0].wheel == null and b.keyboard_shared() and b.devices[0].active, "player 1 keeps the keyboard")
	if b.paused:
		b._toggle_pause()
	await pt.physics_frames(2)
	pt.check(not b.paused, "and can play on without it")
	# back in, with the lights button leaned on
	await pt.seat_p1_driver()
	var c := pt.camper()
	var lights: bool = c.headlights_on
	_button(BUTTONS["headlights"], true)
	b._on_joy_changed(W, true)
	await pt.wait(0.2)
	pt.check(_has(0) and b.keyboard_shared(), "plugged in again: player 1's wheel, and nobody's controller")
	pt.check(c.headlights_on == lights, "a button down while it was plugged in is no press")
	_button(BUTTONS["headlights"], false)
	if c.headlights_on != lights:
		c.set_headlights(lights)
	pt.p1().force_exit = true
	await pt.physics_frames(3)
