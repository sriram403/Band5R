extends RefCounted
## Setting up a racing wheel: the learner driven by hands and feet like a person's (jerky, half presses, a foot on the gas, a
## wheel that wakes with a jump), then the whole way through the Settings by real keys, the tuning too. A pretend wheel, device 7.

const W := 7
const STUCK := 11                  ## the real one holds this button down for ever (a gamepad's D-pad up)
const DT := 1.0 / 60.0
## Where each step stands: left, right, gas, brake, clutch, gears 1 2 3 4 R, then the eight buttons.
const GAS := 2
const BRAKE := 3
const CLUTCH := 4
const GEARS := 5
const EXTRAS := 10
const ALL := 18
const FEET_OFF := 2.6              ## after the pedals it watches for a moment that they are let go
## The wheel's page, in its order; what a row's name begins with is enough.
const PAGE := ["Used by", "Steering amount", "Steering soft", "Steering dead", "Gas pedal", "Brake pedal", "Pedal dead", "Clutch",
	"Clutch bite", "Set up the wheel", "Back to normal", "Back"]
## The rows with a number: [row, field, step, normal]
const TUNING := [["Steering amount", "turn", 0.1, 1.5], ["Steering soft", "steer_curve", 0.1, 1.0], ["Steering dead", "steer_dead", 0.01, 0.01],
	["Gas pedal", "gas_curve", 0.1, 1.0], ["Brake pedal", "brake_curve", 0.1, 1.0], ["Pedal dead", "pedal_dead", 0.01, 0.04],
	["Clutch bite", "bite", 0.05, 0.5]]

var pt: PlayTest
var b: Node
var s: WheelSetup
var _sway := 0


func run(t: PlayTest) -> void:
	pt = t
	b = pt.boot
	_let_go()
	_by_a_clumsy_hand()
	_let_go()
	_only_what_is_needed()
	for patient: bool in [true, false]:
		_let_go()
		_foot_on_the_gas(patient)
	_let_go()
	await _through_the_settings()
	_let_go()


# --- the pretend wheel -----------------------------------------------------------

func _axis(a: int, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = W
	e.axis = a as JoyAxis
	e.axis_value = v
	if s != null and s != b._wheel_setup:
		s.feed(e)                          # Boot does so for its own learner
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


# --- the learner alone, its clock run by hand ------------------------------------

func _start(ids: Array[int]) -> void:
	s = WheelSetup.new()
	s.start(ids)


func _ticks(seconds: float) -> void:
	for i in ceili(seconds / DT):
		s.tick(DT)


## A hand holding still trembles a little.
func _hold(a: int, v: float, seconds: float) -> void:
	for i in ceili(seconds / DT):
		_sway += 1
		_axis(a, v + (0.004 if _sway % 2 == 0 else -0.004))
		s.tick(DT)


func _go(a: int, from: float, to: float, seconds := 0.3) -> void:
	var n := ceili(seconds / DT)
	for i in n:
		_axis(a, lerpf(from, to, (i + 1.0) / n))
		s.tick(DT)


func _press(i: int) -> void:
	_button(i, true)
	_ticks(0.3)
	_button(i, false)
	_ticks(0.1)


func _at(step: int, what: String) -> bool:
	pt.check(s.step == step, "%s (step %d, wanted %d)" % [what, s.step, step])
	return s.step == step


func _words() -> void:
	var said := (s.title() + " " + s.hint()).to_lower()
	var odd := ""
	for w: String in ["axis", "axes", "calibrat", "index", "input", "device", "null"]:
		if said.contains(w):
			odd = w
	pt.check(s.title() != "" and s.hint() != "" and odd == "", "step %d in plain words: '%s' / '%s'" % [s.step, s.title(), s.hint()])


func _by_a_clumsy_hand() -> void:
	pt.check(WheelSetup.STEPS.size() == ALL, "%d steps (%d)" % [ALL, WheelSetup.STEPS.size()])
	_start([6, W])
	_ticks(0.3)
	_at(0, "nothing heard from the wheel yet: it waits")
	_words()
	pt.check(not s.can_skip() and not s.done(), "the wheel itself can't be skipped")
	s.skip()
	_at(0, "skip does nothing there")
	# it wakes: the pedals jump from 0 to where they rest, and the stuck button comes down
	_button(STUCK, true)
	_axis(0, 0.05)
	_axis(1, 1.0)
	_axis(2, 1.0)
	_axis(3, -1.0)
	_ticks(4.0)
	_at(0, "waking up is no movement, however long the pedals rest")
	# a foot instead of the hands
	_go(1, 1.0, -1.0)
	_hold(1, -0.99, 5.0)
	_at(0, "a pedal held down is not the steering")
	_go(1, -1.0, 1.0)
	_ticks(6.0)
	_at(0, "nor is it when let go")
	# left in jerks
	_go(0, 0.05, -0.3)
	_hold(0, -0.3, 1.6)
	_at(0, "a little to the left and still: not yet")
	_go(0, -0.3, -0.7)
	_hold(0, -0.7, 0.6)
	_go(0, -0.7, -0.62, 0.1)
	_hold(0, -0.62, 0.6)
	_at(0, "a short rest on the way: not yet")
	_go(0, -0.62, -0.95)
	pt.check(s.level() > 0.4 and s.level() <= 1.0, "the bar is well up (%.2f)" % s.level())
	_hold(0, -0.95, 1.5)
	if not _at(1, "held fully left: learned"):
		return
	_words()
	_hold(0, -0.95, 2.0)
	_at(1, "still on the left: that is not the right side")
	_go(0, -0.95, 0.3, 0.6)
	_hold(0, 0.3, 1.5)
	_at(1, "a bit right of the middle: not yet")
	_go(0, 0.3, 0.9)
	_hold(0, 0.9, 1.5)
	if not _at(GAS, "held fully right: learned"):
		return
	_words()
	pt.check(not s.can_skip(), "the gas can't be skipped")
	_go(0, 0.9, 0.05, 0.6)
	_hold(0, 0.05, 0.6)
	_at(GAS, "turning the wheel back is no pedal")
	_go(1, 1.0, 0.6)
	_go(1, 0.6, 1.0)
	_ticks(0.8)
	_at(GAS, "a touch of the pedal is not enough")
	var up := s.level()
	_go(1, 1.0, 0.1)
	_go(1, 0.1, 1.0)
	_ticks(0.8)
	_at(GAS, "half a press, let go: asked once more")
	_words()
	_go(1, 1.0, 0.1)
	_hold(1, 0.1, 0.8)
	_at(GAS, "half pressed and held: it waits for the foot to come off")
	_go(1, 0.1, -1.0)
	pt.check(s.level() > up + 0.3, "the bar follows the foot (%.2f to %.2f)" % [up, s.level()])
	_go(1, -1.0, 0.0)
	_hold(1, 0.0, 0.8)
	_at(GAS, "half let go is not let go")
	_go(1, 0.0, 1.0)
	_ticks(0.6)
	if not _at(BRAKE, "let go: the gas is learned"):
		return
	_words()
	pt.check(not s.can_skip(), "the brake can't be skipped")
	_go(1, 1.0, -1.0)
	_go(1, -1.0, 1.0)
	_ticks(0.6)
	_at(BRAKE, "the gas again is not the brake")
	_go(2, 1.0, -1.0)
	_go(2, -1.0, 1.0)
	_ticks(0.6)
	if not _at(CLUTCH, "the brake is learned"):
		return
	_words()
	pt.check(s.can_skip(), "the clutch can be skipped")
	_go(3, -1.0, 1.0)
	_go(3, 1.0, -1.0)
	_ticks(0.6)
	if not _at(GEARS, "the clutch is learned"):
		return
	_words()
	pt.check(not s.can_skip(), "first it looks whether the feet are off: no skipping that")
	_ticks(FEET_OFF)
	_at(GEARS, "the button held down for ever is no gear")
	pt.check(s.title() == String(WheelSetup.STEPS[GEARS].title) and s.hint() == String(WheelSetup.STEPS[GEARS].hint),
		"nor does it change what the step says ('%s')" % s.hint())
	for g in 5:
		_words()
		pt.check(s.can_skip(), "gear step %d can be skipped" % (g + 1))
		if g > 0:
			_press(12 + g - 1)
			_at(GEARS + g, "the gear before, again, is not this one")
		_button(12 + g, true)
		_ticks(0.05)
		_button(12 + g, false)
		_ticks(0.1)
		_at(GEARS + g, "brushed past: not yet")
		_button(12 + g, true)
		_ticks(0.5)
		_at(GEARS + g + 1, "gear step %d learned" % (g + 1))
		_button(12 + g, false)
		_ticks(0.2)
	if not _at(EXTRAS, "letting the lever out is no press"):
		return
	# paddles, buttons already taken, the rest partly skipped
	_words()
	_press(4)
	_press(4)
	_at(EXTRAS + 1, "the up paddle can't be the down paddle too")
	_press(5)
	_at(EXTRAS + 2, "both paddles")
	_press(12)
	_at(EXTRAS + 2, "a gear is no button for the engine")
	_press(0)
	s.skip()                                 # handbrake
	_at(EXTRAS + 4, "the handbrake skipped")
	_press(2)                                # horn
	_press(6)                                # headlights
	s.skip()                                 # left indicator
	pt.check(not s.done(), "one to go")
	_press(9)                                # right indicator
	pt.check(s.done(), "done")
	var w := s.wheel
	pt.check(w.id == W and w.is_set_up(), "the wheel that moved is the one (%d)" % w.id)
	pt.check(w.buttons == {"gear_up": 4, "gear_down": 5, "ignition": 0, "horn": 2, "headlights": 6, "blink_r": 9}, "the buttons: %s" % [w.buttons])
	pt.check(w.gate == {1: 12, 2: 13, 3: 14, 4: 15, -1: 16}, "the lever: %s" % [w.gate])
	# turned less far to the right: straight must be straight all the same
	_judge(w, 0, [-0.95, 0.95], 1, [1.0, -1.0], 2, [1.0, -1.0])
	_axis(3, 1.0)
	pt.check(w.clutch() == 1.0, "clutch down (%.2f)" % w.clutch())
	_axis(3, -1.0)
	pt.check(w.clutch() == 0.0, "clutch up (%.2f)" % w.clutch())


## What was learned, by using it: the wheel's [left, right], each pedal's [up, down].
func _judge(w: WheelInput, wheel: int, sides: Array, gas: int, g: Array, brake: int, k: Array) -> void:
	w.reset_feel()
	w.turn = 1.0
	var got: Array[float] = []
	for v: float in [sides[0], sides[1], (sides[0] + sides[1]) * 0.5]:
		_axis(wheel, v)
		got.append(w.steer())
	pt.check(got[0] < -0.98 and got[1] > 0.98 and absf(got[2]) < 0.03, "left, right and straight: %s" % [got])
	_axis(gas, g[0])
	_axis(brake, k[0])
	pt.check(w.throttle() == 0.0 and w.brake() == 0.0, "feet off: no gas, no brake (%.2f, %.2f)" % [w.throttle(), w.brake()])
	_axis(gas, g[1])
	pt.check(w.throttle() == 1.0 and w.brake() == 0.0, "the gas to the floor (%.2f)" % w.throttle())
	_axis(gas, g[0])
	_axis(brake, k[1])
	pt.check(w.brake() == 1.0 and w.throttle() == 0.0, "the brake to the floor (%.2f)" % w.brake())
	_axis(brake, k[0])


## No clutch, no lever, no buttons; each axis wakes only when it is first touched, the wheel counts the other way round.
func _only_what_is_needed() -> void:
	_start([W])
	_ticks(0.2)
	_axis(4, -0.04)
	_ticks(0.5)
	var asked := s.title()
	_go(4, -0.04, 1.0)
	_hold(4, 0.99, 1.5)
	_at(0, "most wheels have right there: not taken for left in silence")
	pt.check(s.title() != asked, "it asks whether that was left ('%s')" % s.title())
	_words()
	_hold(4, 0.99, 3.0)
	_at(0, "going on holding is no answer")
	_go(4, 1.0, 0.0)
	_hold(4, 0.0, 0.5)
	_go(4, 0.0, 1.0)
	_hold(4, 0.99, 1.5)
	if not _at(1, "the same way once more: then this wheel counts the other way"):
		return
	_go(4, 1.0, -1.0, 0.5)
	_hold(4, -0.99, 1.5)
	if not _at(GAS, "and its right side"):
		return
	_axis(5, 0.97)
	_ticks(1.0)
	_at(GAS, "a pedal that wakes late has not been pressed")
	_go(5, 0.97, -1.0)
	_go(5, -1.0, 0.97)
	_ticks(0.6)
	_at(BRAKE, "then pressed: the gas")
	_axis(6, -0.98)                 # stomped on from sleep: where it rested and the floor come in one tick
	_axis(6, 1.0)
	_ticks(0.3)
	_go(6, 1.0, -0.98)
	_ticks(0.6)
	if not _at(CLUTCH, "the brake stomped on from sleep: one press is enough"):
		return
	s.skip()
	_at(GEARS, "no clutch")
	s.skip()
	pt.check(s.step == GEARS and not s.can_skip(), "feet off first, here too")
	_ticks(FEET_OFF)
	_press(12)
	_at(GEARS + 1, "first gear")
	s.skip()
	_at(EXTRAS, "skip skips all the other gears")
	for i in 8:
		pt.check(not s.done() and s.can_skip(), "button %d can be skipped" % (i + 1))
		s.skip()
	pt.check(s.done(), "done without any button")
	pt.check(s.wheel.is_set_up() and s.wheel.buttons.is_empty(), "steering, gas and brake are enough")
	pt.check(s.wheel.clutch() == -1.0, "no clutch pedal: automatic clutch")
	pt.check(s.wheel.gear() == WheelInput.NO_GATE, "one gear of five is no lever")
	_judge(s.wheel, 4, [1.0, -1.0], 5, [0.97, -1.0], 6, [-0.98, 1.0])
	var ids: Array[int] = [W]
	s.start(ids)
	pt.check(s.step == 0 and not s.done(), "it can start again")
	_ticks(0.3)
	_at(0, "and waits for the wheel again")


## The foot stands on the gas from the start until the gas is asked for: that must not be taken for where it rests. A patient
## player waits a while with the foot off, a hasty one presses again at once.
func _foot_on_the_gas(patient: bool) -> void:
	var who := "a patient foot" if patient else "a hasty foot"
	_axis(0, 0.02)
	_axis(1, -1.0)
	_axis(2, 1.0)
	_start([W])
	_ticks(2.5)
	_go(0, 0.02, -1.0)
	_hold(0, -0.99, 1.5)
	_go(0, -1.0, 1.0, 0.5)
	_hold(0, 0.99, 1.5)
	_go(0, 1.0, 0.0)
	if not _at(GAS, who + " on the gas all the while: the steering is learned"):
		return
	_go(1, -1.0, 1.0)
	_ticks(4.0 if patient else 0.2)
	_go(1, 1.0, -1.0)
	_ticks(0.6)
	_go(1, -1.0, 1.0)
	_ticks(0.6)
	if not _at(BRAKE, who + ": the gas"):
		return
	_go(2, 1.0, -1.0)
	_go(2, -1.0, 1.0)
	_ticks(0.6)
	if not _at(CLUTCH, who + ": the brake"):
		return
	s.skip()
	if not patient:
		_ticks(6.0)                     # feet off, as it asks: the gas reads pressed, so it is turned round
		_ticks(3.0)
		pt.check(s.step == GEARS and not s.can_skip(), who + ": the gas was upside down, it must be pressed once more")
		_words()
		_go(1, 1.0, -1.0)
		_go(1, -1.0, 1.0)
	_ticks(FEET_OFF)
	pt.check(s.can_skip(), who + ": feet off, on to the gears")
	s.skip()
	for i in 8:
		s.skip()
	pt.check(s.done(), who + ": done")
	_judge(s.wheel, 0, [-1.0, 1.0], 1, [1.0, -1.0], 2, [1.0, -1.0])


# --- by the Settings, with keys ---------------------------------------------------

## Down to the entry that begins so ("Back" is only itself), and Enter on it.
func _pick(begins: String, enter := true) -> bool:
	var items: Array = b._menu_items()
	for i in items.size() + 1:
		var at := String(items[b.menu_sel]) if b.menu_sel < items.size() else ""
		if at == begins or (begins != "Back" and at.begins_with(begins)):
			if enter:
				await pt.tap(KEY_ENTER)
			return true
		await pt.tap(KEY_DOWN, 0.03)
	pt.check(false, "the menu '%s' has '%s': %s" % [b.menu, begins, items])
	return false


func _glide(a: int, from: float, to: float) -> void:
	for i in 10:
		_axis(a, lerpf(from, to, (i + 1) / 10.0))
		await pt.wait(0.025)


func _learner_at_work() -> bool:
	s = b._wheel_setup
	pt.check(s != null, "the page has a learner at work")
	return s != null


func _reach(step: int, max_s: float) -> bool:
	var left := max_s
	while s.step < step and left > 0.0:
		await pt.wait(0.05)
		left -= 0.05
	return s.step >= step


## Steering, by a person in front of the page.
func _turn_both() -> bool:
	await _glide(0, 0.01, -1.0)
	if not await _reach(1, 2.5):
		return false
	await _glide(0, -1.0, 1.0)
	var ok := await _reach(2, 2.5)
	await _glide(0, 1.0, 0.01)
	return ok


func _through_the_settings() -> void:
	var g: GameSettings = b.settings
	var gears: Gearbox = pt.camper().gearbox
	var was: WheelInput = g.wheel
	var who: int = g.wheel_for
	var by_hand: bool = g.manual_gears
	var in_hand: bool = gears.manual
	var wheels: Array[int] = b._test_wheels.duplicate()
	# there and awake, but nothing learned
	_axis(0, 0.01)
	for a: int in [1, 2, 3]:
		_axis(a, 1.0)
	_button(STUCK, true)
	b._test_wheels.clear()
	b._test_wheels.append(W)
	g.wheel = WheelInput.new()
	g.wheel_for = 0                      # nobody's: the setup makes it player 1's
	g.manual_gears = false
	gears.set_manual(false, false)
	b._attach_wheel()
	await pt.physics_frames(2)
	await _walk_the_pages()
	if b.menu == "wheel_setup":
		b._menu_back()                      # broken off: no learner is left at work
	if b.paused:
		b._toggle_pause()
	_let_go()
	b._test_wheels = wheels
	g.wheel = was
	g.wheel_for = who
	g.manual_gears = by_hand
	gears.set_manual(in_hand, false)
	g.save()
	b._attach_wheel()
	await pt.physics_frames(3)


func _walk_the_pages() -> void:
	var g: GameSettings = b.settings
	await pt.tap(KEY_ESCAPE)
	if not b.paused:
		await pt.tap(KEY_ESCAPE)            # the first one put away a note
	pt.check(b.menu == "pause", "paused")
	if not await _pick("Settings"):
		return
	var rows: Array = b._settings_rows()
	pt.check(rows.size() == 19 and rows[14][0] == "Bessi's gears" and rows[15][0] == "Players use" and rows[16][0] == "Racing wheel" and rows[17][0] == "Split screen" and rows[18][0] == "Back",      # List 12 added "Split screen"
		"the wheel's row comes after 'Players use', the others stay where they were")
	pt.check(rows.size() > 16 and rows[16][1] == "Not set up", "it says that it is not set up")
	if not await _pick("Racing wheel", false):
		return
	await pt.shot("wheel_settings")
	await pt.tap(KEY_ENTER)
	pt.check(b.menu == "wheel", "its page opens ('%s')" % b.menu)
	if b.menu != "wheel":
		return
	var items: Array = b._menu_items()
	var ok := items.size() == PAGE.size()
	for i in mini(items.size(), PAGE.size()):
		ok = ok and String(items[i]).begins_with(PAGE[i])
	pt.check(ok, "the page: %s" % [items])
	# in and out: Esc and Back, to the settings and from there to the pause
	await pt.tap(KEY_ESCAPE)
	pt.check(b.menu == "settings", "Esc: the settings again")
	await _pick("Racing wheel")
	await _pick("Back")
	pt.check(b.menu == "settings", "Back: the settings again")
	await pt.tap(KEY_ESCAPE)
	pt.check(b.menu == "pause" and b.paused, "and from there the pause, not the title ('%s')" % b.menu)
	b._open_menu("settings", "title")          # as if it had been opened on the title
	await _pick("Racing wheel")
	await pt.tap(KEY_ESCAPE)
	await pt.tap(KEY_ESCAPE)
	pt.check(b.menu == "title", "opened from the title: back to the title ('%s')" % b.menu)
	b._open_menu("pause", "title")
	await _pick("Settings")
	await _pick("Racing wheel")
	# cancelled: nothing is kept
	await _pick("Set up the wheel")
	pt.check(b.menu == "wheel_setup", "the set-up page ('%s')" % b.menu)
	if b.menu != "wheel_setup" or not _learner_at_work():
		return
	items = b._menu_items()
	pt.check(not "Skip" in items and "Start again" in items and "Cancel" in items, "the first step can't be skipped: %s" % [items])
	pt.check(await _turn_both(), "it learns while the game is paused")
	pt.check(b.paused and b.menu == "wheel_setup", "turning the wheel leaves the page alone")
	# the plug pulled and put back: it goes on where it was
	var step := s.step
	b._on_joy_changed(W, false)
	await pt.wait(0.2)
	b._on_joy_changed(W, true)
	await pt.wait(0.2)
	pt.check(b.menu == "wheel_setup" and b._wheel_setup == s and s.step == step, "unplugged and plugged in again: the same step (%d)" % s.step)
	await _pick("Start again")
	pt.check(_learner_at_work() and s.step == 0 and b.menu == "wheel_setup", "start again: from the first step")
	await pt.tap(KEY_ESCAPE)
	pt.check(b.menu == "wheel", "Esc: out of the set-up ('%s')" % b.menu)
	await _pick("Set up the wheel")
	await _pick("Cancel")
	pt.check(b.menu == "wheel" and not g.wheel.is_set_up(), "cancelled: nothing changed")
	if not await _set_it_up():
		return
	await _tune_it()
	await pt.tap(KEY_ESCAPE)
	await pt.tap(KEY_ESCAPE)
	pt.check(b.menu == "pause", "and out again to the pause")
	await pt.tap(KEY_ESCAPE)
	pt.check(not b.paused, "Esc once more: playing")


## The whole of it, on a wheel already tuned: the feel stays.
func _set_it_up() -> bool:
	var g: GameSettings = b.settings
	g.wheel.turn = 2.1
	g.wheel.gas_curve = 1.4
	g.wheel.bite = 0.6
	await _pick("Set up the wheel")
	if b.menu != "wheel_setup" or not _learner_at_work():
		return false
	await pt.wait(0.2)
	if not await _turn_both():
		pt.check(false, "the steering learned (step %d)" % s.step)
		return false
	for a: int in [1, 2, 3]:
		await _glide(a, 1.0, -1.0)
		if a == 1:
			await pt.shot("wheel_setup_gas")
		await _glide(a, -1.0, 1.0)
		var learned := await _reach(GAS + a, 1.5)
		pt.check(learned, "pedal %d learned (step %d)" % [a, s.step])
		if not learned:
			return false
	await pt.wait(FEET_OFF)
	await pt.shot("wheel_setup_gear")
	# the lever, whose buttons are partly a gamepad's D-pad
	for i in 5:
		_button(12 + i, true)
		await pt.wait(0.3)
		_button(12 + i, false)
		await pt.wait(0.1)
	pt.check(s.step == EXTRAS and b.menu == "wheel_setup" and b.paused, "five gears, and none of them worked the menu (step %d, '%s')" % [s.step, b.menu])
	_button(0, true)                            # a gamepad's A
	await pt.wait(0.2)
	_button(0, false)
	await pt.wait(0.1)
	pt.check(s.step == EXTRAS + 1 and b.menu == "wheel_setup", "the up paddle (step %d, '%s')" % [s.step, b.menu])
	for i in 7:
		if b.menu != "wheel_setup":
			break
		await _pick("Skip")
	await pt.wait(0.2)
	pt.check(b.menu == "wheel", "all done: back on the wheel's page ('%s')" % b.menu)
	if b.menu != "wheel":
		return false
	pt.check(b.paused and b.menu_sel == PAGE.size() - 1, "still paused, 'Back' is chosen (%d)" % b.menu_sel)
	pt.check(g.wheel.is_set_up() and g.wheel.buttons == {"gear_up": 0} and g.wheel.gate.size() == 5, "the settings hold what was learned")
	pt.check(is_equal_approx(g.wheel.turn, 2.1) and is_equal_approx(g.wheel.gas_curve, 1.4) and is_equal_approx(g.wheel.bite, 0.6), "the feel stays as it was tuned")
	pt.check(g.wheel_for == 1, "it was nobody's: now it is player 1's")
	pt.check(b.devices[0].wheel == g.wheel or b.devices[1].wheel == g.wheel, "and a player has it at once")
	pt.check(g.manual_gears and pt.camper().gearbox.manual, "with a lever learned, Bessi's gears are by hand")
	var row: String = b._settings_rows()[16][1]
	pt.check(row.begins_with("Player 1"), "the settings say whose it is ('%s')" % row)
	var saved := GameSettings.new()
	saved.load_file()
	pt.check(saved.wheel.is_set_up() and saved.wheel.gate == g.wheel.gate and saved.wheel.buttons == g.wheel.buttons and saved.manual_gears, "and it is saved")
	saved.wheel.pinned = true
	saved.wheel.id = W
	_judge(saved.wheel, 0, [-1.0, 1.0], 1, [1.0, -1.0], 2, [1.0, -1.0])
	return true


func _normal(w: WheelInput) -> bool:
	var ok := w.real_clutch
	for row: Array in TUNING:
		ok = ok and is_equal_approx(float(w.get(row[1])), row[3])
	return ok


## Every row of the page by the arrow keys, each change saved at once; then back to normal.
func _tune_it() -> void:
	var g: GameSettings = b.settings
	await _pick("Back to normal")
	pt.check(b.menu == "wheel" and _normal(g.wheel), "back to the normal feel")
	pt.check(g.wheel.is_set_up() and g.wheel.gate.size() == 5, "what was learned stays")
	var saved := GameSettings.new()
	for row: Array in TUNING:
		if not await _pick(row[0], false):
			continue
		var others := g.wheel.to_dict()
		await pt.tap(KEY_RIGHT)
		pt.check(is_equal_approx(float(g.wheel.get(row[1])), row[3] + row[2]), "%s, right: a step up (%.2f)" % [row[0], g.wheel.get(row[1])])
		others.erase(row[1])
		var now := g.wheel.to_dict()
		now.erase(row[1])
		pt.check(now == others, "and nothing else changed")
		saved.load_file()
		pt.check(is_equal_approx(float(saved.wheel.get(row[1])), float(g.wheel.get(row[1]))), "saved")
	await _pick("Clutch:", false)
	await pt.tap(KEY_RIGHT)
	pt.check(not g.wheel.real_clutch, "the clutch row: automatic")
	await pt.tap(KEY_LEFT)
	pt.check(g.wheel.real_clutch, "and the pedal again")
	# a hand and both feet at work, second gear in: the picture shows the bars
	_axis(0, 0.35)
	_axis(1, 0.0)
	_axis(3, -0.2)
	_button(13, true)
	await pt.wait(0.2)
	await pt.shot("wheel_page")
	_axis(0, 0.01)
	_axis(1, 1.0)
	_axis(3, 1.0)
	_button(13, false)
	# down again, one row to its very end
	await _pick("Clutch bite", false)
	for i in 6:
		await pt.tap(KEY_LEFT, 0.03)
	pt.check(is_equal_approx(g.wheel.bite, 0.3), "left as often as you like: it stops at its end (%.2f)" % g.wheel.bite)
	await _pick("Back to normal")
	saved.load_file()
	pt.check(_normal(g.wheel) and _normal(saved.wheel), "all back to normal by one entry, and saved")
	await _pick("Used by", false)
	var used := {g.wheel_for: true}
	for i in 3:
		await pt.tap(KEY_RIGHT)
		used[g.wheel_for] = true
		saved.load_file()
		pt.check(saved.wheel_for == g.wheel_for, "used by %d, saved" % g.wheel_for)
	pt.check(used.size() == 3, "used by: nobody, player 1, player 2 (%s)" % [used.keys()])
