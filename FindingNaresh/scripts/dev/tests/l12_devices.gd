extends RefCounted
## Who plays which half with what (the user, 2026-12-25: "like how it takes two does it"): everybody takes a side on their
## own device, mid-game too, on the page opened with real keys, pads and wheel. The pads (0, 1) and the wheel (7) are pretend.

const W := 7
const K := InputDevice.Kind.KBM
const P := InputDevice.Kind.PAD
const KEYS := SidePick.KEYS

var pt: PlayTest
var b: Boot


func run(t: PlayTest) -> void:
	pt = t
	b = pt.boot
	var file := FileAccess.get_file_as_string(GameSettings.PATH) if FileAccess.file_exists(GameSettings.PATH) else ""
	var s: GameSettings = b.settings
	var was := [s.controls, s.local_pads.duplicate(), s.alone_as, s.wheel, s.wheel_for, b.layout, b._only_test_pads, b._test_pads.duplicate(), b._test_wheels.duplicate()]
	_old_file()
	b._only_test_pads = true
	b._test_pads.clear()
	s.controls = 0
	b._use_devices(0)
	b._set_layout(Boot.Layout.SOLO)
	if b.kbm_owner != 0:
		await pt.tap(KEY_TAB)
	for p: PlayerRig in b.players:
		if p.seat != null:
			p.force_exit = true
	await pt.physics_frames(5)
	await _alone()
	await _swapped()
	await _held()
	await _same_and_resume()
	await _two_pads()
	await _lost()
	await _wheel()
	await _pad_alone()
	await _from_the_title()
	# everything back
	SaveGame.pending_load = -1
	Boot.sides_in_tests = false
	if b.paused:
		b._toggle_pause()
	for d in [0, 1]:
		_stick(d, 0.0)
	_axis(W, 0, 0.0)
	s.controls = was[0]
	s.local_pads.assign(was[1])
	s.alone_as = was[2]
	s.wheel = was[3]
	s.wheel_for = was[4]
	b._only_test_pads = was[6]
	b._test_pads.assign(was[7])
	b._test_wheels.assign(was[8])
	b._use_devices(s.controls)
	b._find_keyboard()
	b._set_layout(Boot.Layout.SOLO if b.keyboard_shared() else Boot.Layout.SIDE_BY_SIDE)
	if file != "":
		var f := FileAccess.open(GameSettings.PATH, FileAccess.WRITE)
		f.store_string(file)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameSettings.PATH))
	await pt.physics_frames(3)


# --- hands -----------------------------------------------------------------------

func _axis(dev: int, a: int, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = dev
	e.axis = a as JoyAxis
	e.axis_value = v
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _stick(dev: int, x: float) -> void:
	_axis(dev, JOY_AXIS_LEFT_X, x)


func _button(dev: int, i: int, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = dev
	e.button_index = i as JoyButton
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _press(dev: int, i: int) -> void:
	_button(dev, i, true)
	await pt.wait(0.05)
	_button(dev, i, false)
	await pt.wait(0.05)


## The pause menu by keyboard, and in it the page.
func _open() -> void:
	if not b.paused:
		await pt.tap(KEY_ESCAPE)
	if not b.paused:
		await pt.tap(KEY_ESCAPE)            # the first one put away a note
	await _pick(Boot.WHO)
	pt.check(b.menu == "sides" and b.sides != null, "the page opens from the pause menu ('%s')" % b.menu)


func _pick(what: String) -> void:
	var to: int = b._menu_items().find(what)
	pt.check(to >= 0, "'%s' is in the menu: %s" % [what, b._menu_items()])
	for i in 24:
		if b.menu_sel == to or to < 0:
			break
		await pt.tap(KEY_DOWN)
	await pt.tap(KEY_ENTER)


func _at(d: int) -> int:
	return b.sides.side.get(d, -1) if b.sides != null else -9


## Who has what: -1 the keyboard, else the pad.
func _have() -> Array:
	return b.devices.map(func(d: InputDevice) -> int: return d.pad if d.kind == P else KEYS)


func _playing(want: Array, what: String) -> void:
	pt.check(_have() == want and pt.p1().dev == b.devices[0] and pt.p2().dev == b.devices[1], "%s: %s" % [what, _have()])
	pt.check(not b.paused and b.menu == "", "and the game goes on at once ('%s')" % b.menu)


# --- the steps ---------------------------------------------------------------------

## A settings file from before the page, and rubbish in the new keys.
func _old_file() -> void:
	var s := GameSettings.new()
	for n in 3:
		var cfg := ConfigFile.new()
		cfg.set_value("input", "local_controls", n)
		cfg.set_value("input", "wheel_for", 2)
		cfg.save(GameSettings.PATH)
		s = GameSettings.new()
		s.load_file()
		pt.check(s.controls == n and s.wheel_for == 2 and s.local_pads == ["", ""] and s.alone_as == 0, "an old file, choice %d, reads as it was" % n)
	var bad := ConfigFile.new()
	bad.set_value("input", "local_controls", 99)
	bad.set_value("input", "local_pads", "x")
	bad.set_value("input", "alone_as", 7)
	bad.save(GameSettings.PATH)
	s = GameSettings.new()
	s.load_file()
	pt.check(s.controls == 3 and s.local_pads == ["", ""] and s.alone_as == 1, "rubbish in it harms nothing")


## One person, one keyboard: the page works, and TAB still does.
func _alone() -> void:
	await _open()
	await pt.tap(KEY_RIGHT)
	pt.check(_at(KEYS) == 1, "alone: the keyboard takes the right half")
	await pt.tap(KEY_ENTER)
	pt.check(b.keyboard_shared() and b.kbm_owner == 1 and b.views[1].visible and not b.views[0].visible, "one Enter: player 2 on the whole screen")
	pt.check(not b.paused, "and playing")
	await pt.tap(KEY_TAB)
	pt.check(b.kbm_owner == 0 and b.views[0].visible, "TAB: player 1")
	await _open()
	await pt.tap(KEY_ENTER)
	pt.check(b.keyboard_shared() and b.kbm_owner == 0 and b.settings.controls == 0, "Enter without choosing: as it was")


func _swapped() -> void:
	b._on_joy_changed(0, true)
	await pt.physics_frames(2)
	pt.check(_have() == [KEYS, 0], "a controller comes: it is player 2's")
	await _open()
	pt.check(b.sides.side.is_empty() and b.sides.usual(KEYS) == 0 and b.sides.usual(0) == 1, "both stand in the middle, each knows its half")
	await pt.shot("l12_devices_middle")
	await pt.tap(KEY_D)
	pt.check(_at(KEYS) == 1 and _at(0) == -1, "D moves the keyboard only")
	_stick(0, 1.0)
	await pt.wait(0.05)
	pt.check(_at(0) == -1 and b.sides.taken, "the stick to the same half: it is taken")
	await pt.shot("l12_devices_taken")
	_stick(0, 0.0)
	_stick(0, -1.0)
	await pt.wait(0.05)
	pt.check(_at(0) == 0, "to the other: it has it")
	_stick(0, -0.9)
	_stick(0, -1.0)
	pt.check(_at(0) == 0, "held there it is one press")
	_stick(0, 0.0)
	await pt.tap(KEY_ENTER)
	pt.check(b.menu == "sides" and b.sides.is_ready(1) and not b.sides.is_ready(0), "one ready: it waits for the other")
	await pt.tap(KEY_ENTER)
	pt.check(b.menu == "sides", "nobody can start over the other one's head")
	await pt.shot("l12_devices_ready")
	await pt.tap(KEY_ESCAPE)
	pt.check(b.menu == "sides" and not b.sides.is_ready(1), "Esc: not ready after all")
	await pt.tap(KEY_ENTER)
	await _press(0, JOY_BUTTON_A)
	_playing([0, KEYS], "swapped in the middle of the game")
	pt.check(b.kbm_owner == 1 and b.devices[1].active and b.devices[0].active, "the keyboard is player 2's")
	pt.check(pt.p1().dev.glyph("interact") == "X" and pt.p2().dev.glyph("interact") == "E", "the prompts name each one's own buttons")
	pt.check(b.views[0].visible and b.views[1].visible, "both halves are on")
	var y1: float = pt.p1().yaw
	var y2: float = pt.p2().yaw
	pt.mouse(Vector2(300, 0))
	await pt.wait(0.2)
	pt.check(absf(pt.p2().yaw - y2) > 0.1 and absf(pt.p1().yaw - y1) < 0.01, "the mouse turns player 2 only")
	y2 = pt.p2().yaw
	_axis(0, JOY_AXIS_RIGHT_X, 1.0)
	await pt.wait(0.3)
	_axis(0, JOY_AXIS_RIGHT_X, 0.0)
	pt.check(absf(pt.p1().yaw - y1) > 0.1 and absf(pt.p2().yaw - y2) < 0.01, "the stick turns player 1 only")
	var s := GameSettings.new()
	s.load_file()
	pt.check(s.controls == 1, "it is remembered (%d)" % s.controls)
	# left without a choice: nothing changes
	await _open()
	await pt.tap(KEY_A)
	await _press(0, JOY_BUTTON_B)
	pt.check(b.menu == "pause" and _have() == [0, KEYS] and b._menu_items()[b.menu_sel] == Boot.WHO, "B goes back and changes nothing")
	await pt.tap(KEY_ESCAPE)


## What is down while the devices change hands is no press for the new player.
func _held() -> void:
	await _open()
	await pt.tap(KEY_LEFT)
	await _press(0, JOY_BUTTON_DPAD_RIGHT)
	pt.key(KEY_F, true)
	_button(0, JOY_BUTTON_Y, true)
	await pt.tap(KEY_ENTER)
	var again := false
	_button(0, JOY_BUTTON_A, true)
	for i in 6:
		await pt.get_tree().physics_frame
		for d: InputDevice in b.devices:
			again = again or d.just_pressed("flashlight") or d.just_pressed("jump") or d.just_pressed("interact")
	_playing([KEYS, 0], "swapped back with keys held")
	pt.check(not again, "keys held during the swap are no new press")
	pt.key(KEY_F, false)
	_button(0, JOY_BUTTON_Y, false)
	_button(0, JOY_BUTTON_A, false)
	await pt.physics_frames(4)
	pt.key(KEY_F, true)
	var seen := false
	for i in 6:
		await pt.get_tree().physics_frame
		seen = seen or b.devices[0].just_pressed("flashlight")
	pt.key(KEY_F, false)
	pt.check(seen, "let go and pressed again it counts")
	await pt.physics_frames(3)


## The press that ends the pause does nothing in the game, for a player whose device stays too.
func _same_and_resume() -> void:
	var had := b.devices.duplicate()
	await _open()
	await _press(0, JOY_BUTTON_A)
	pt.key(KEY_ENTER, true)
	var acted := await _acted()
	pt.key(KEY_ENTER, false)
	_playing([KEYS, 0], "both keep what they had")
	pt.check(b.devices[0] == had[0] and b.devices[1] == had[1], "the same devices")
	pt.check(acted == "", "Enter that said ready does nothing in the game ('%s')" % acted)
	await _open()
	await pt.tap(KEY_ENTER)
	_button(0, JOY_BUTTON_A, true)
	acted = await _acted()
	_button(0, JOY_BUTTON_A, false)
	pt.check(not b.paused and acted == "", "nor does the controller's A ('%s')" % acted)
	# Resume, by each key that picks it; player 1 sits in the van, where E would get them out
	await pt.seat_p1_driver()
	for k: Key in [KEY_E, KEY_SPACE, KEY_ENTER]:
		await _to_resume()
		pt.key(k, true)
		acted = await _acted()
		pt.key(k, false)
		pt.check(not b.paused and acted == "", "Resume by %s does nothing else ('%s')" % [OS.get_keycode_string(k), acted])
		await pt.physics_frames(4)
	pt.check(pt.p1().seat != null, "player 1 still sits")
	await _to_resume()
	_button(0, JOY_BUTTON_A, true)
	acted = await _acted()
	_button(0, JOY_BUTTON_A, false)
	pt.check(not b.paused and acted == "", "Resume by the controller's A does nothing else ('%s')" % acted)
	await pt.physics_frames(4)
	await pt.tap(KEY_E)
	await pt.physics_frames(5)
	pt.check(pt.p1().seat == null, "pressed anew, E gets out")


func _to_resume() -> void:
	await pt.tap(KEY_ESCAPE)
	if not b.paused:
		await pt.tap(KEY_ESCAPE)
	pt.check(b.menu == "pause" and b._menu_items()[b.menu_sel] == "Resume", "paused, on Resume")


## The actions somebody freshly pressed in the next ticks.
func _acted() -> String:
	var out := ""
	for i in 6:
		await pt.get_tree().physics_frame
		for d: InputDevice in b.devices:
			for a: String in ["jump", "interact", "handbrake", "menu_ok", "phone_ok", "nav_swing"]:
				if d.just_pressed(a):
					out += a + " "
	return out


func _two_pads() -> void:
	b._on_joy_changed(1, true)
	await _open()
	await _press(0, JOY_BUTTON_DPAD_LEFT)
	await _press(1, JOY_BUTTON_DPAD_LEFT)
	pt.check(_at(0) == 0 and _at(1) == -1, "two controllers can't have the same half")
	await _press(1, JOY_BUTTON_DPAD_RIGHT)
	await _press(1, JOY_BUTTON_A)
	await pt.shot("l12_devices_two_pads")
	await _press(0, JOY_BUTTON_A)
	_playing([0, 1], "two controllers and no keyboard")
	await _open()
	await _press(1, JOY_BUTTON_DPAD_LEFT)
	await _press(0, JOY_BUTTON_DPAD_RIGHT)
	await _press(1, JOY_BUTTON_A)
	await _press(0, JOY_BUTTON_A)
	_playing([1, 0], "and the other way round")
	var s := GameSettings.new()
	s.load_file()
	var pads: Array[int] = [0, 1]
	var wish: Array[int] = [InputDevice.pad_called(s.local_pads[0], pads), InputDevice.pad_called(s.local_pads[1], pads)]
	var next := InputDevice.arrange(s.controls, pads, [], wish)
	pt.check(next[0].pad == 1 and next[1].pad == 0, "the next start gives each the same one again (%s)" % [s.local_pads])


func _lost() -> void:
	b._on_joy_changed(1, false)
	await pt.physics_frames(2)
	pt.check(b.paused and b.pause_note.begins_with("Player 1") and _have() == [KEYS, 0], "player 1's controller drops out: paused, the keyboard steps in")
	await _open()
	await _press(0, JOY_BUTTON_DPAD_LEFT)
	b._on_joy_changed(1, true)
	pt.check(_at(0) == 0 and b.sides.there == [KEYS, 0, 1], "a controller plugged in shows up, who had chosen keeps it")
	await _press(1, JOY_BUTTON_DPAD_RIGHT)
	b._on_joy_changed(1, false)
	pt.check(b.sides.on(1) == SidePick.NONE and b.menu == "sides", "pulled out again it leaves its half")
	await pt.tap(KEY_RIGHT)
	await pt.tap(KEY_ENTER)
	await _press(0, JOY_BUTTON_A)
	_playing([0, KEYS], "handed out anew")


## The wheel: turned, it goes to that side's player and then along with them.
func _wheel() -> void:
	var w := WheelInput.new()
	w.pinned = true
	w.id = W
	w.name = "Pretend wheel"
	w.axes = {"steer": [0, -1.0, 1.0], "gas": [1, -1.0, 1.0], "brake": [2, 1.0, -1.0]}
	w.gate = {1: 12}
	b.settings.wheel = w
	b.settings.wheel_for = 0
	b._test_wheels.assign([W])
	_axis(W, 0, 0.01)
	_axis(W, 1, -1.0)
	_axis(W, 2, 1.0)
	await _open()
	pt.check(not W in b.sides.there, "the wheel is no device of its own")
	await _press(W, JOY_BUTTON_A)
	pt.check(b.sides.wheel_side == 0 and b.sides.side.is_empty() and b.menu == "sides", "a button of it: the left player, and it chooses nothing else")
	await _press(W, 12)
	pt.check(b.sides.wheel_side == 0, "the gear stick is no button")
	_axis(W, 0, 0.6)
	await pt.wait(0.05)
	pt.check(b.sides.wheel_side == 1 and b.sides.side.is_empty(), "turned right: the right player")
	_axis(W, 0, 0.01)
	await pt.tap(KEY_RIGHT)
	pt.check(b.sides.wheel_with == KEYS, "whoever takes that half has it")
	await pt.shot("l12_devices_wheel")
	await pt.tap(KEY_LEFT)
	await pt.tap(KEY_LEFT)
	pt.check(_at(KEYS) == 0 and b.sides.wheel_side == 0, "they change halves: it goes along")
	await _press(0, JOY_BUTTON_DPAD_RIGHT)
	await pt.tap(KEY_ENTER)
	await _press(0, JOY_BUTTON_A)
	_playing([KEYS, 0], "keyboard and wheel left, controller right")
	pt.check(b.devices[0].wheel == w and b.devices[1].wheel == null and b.settings.wheel_for == 1, "player 1 has the wheel")
	# beside a pad
	await _open()
	_axis(W, 0, 0.7)
	await pt.wait(0.05)
	_axis(W, 0, 0.01)
	await pt.tap(KEY_ENTER)
	await _press(0, JOY_BUTTON_A)
	pt.check(b.devices[1].wheel == w and b.devices[1].kind == P and b.devices[0].wheel == null, "turned right: now it is beside player 2's controller")
	_axis(W, 1, 1.0)
	pt.check(b.devices[1].throttle() == 1.0 and b.devices[0].throttle() == 0.0, "its gas is player 2's only")
	_axis(W, 1, -1.0)
	# one keyboard for both: the wheel is with whoever TAB chose, whatever number is saved
	b.settings.wheel_for = 1
	b.settings.controls = 3
	b._use_devices(3)
	b._set_layout(Boot.Layout.SOLO)
	if b.kbm_owner == 0:
		await pt.tap(KEY_TAB)
	await _open()
	pt.check(b.sides.wheel_side == 1 and b.sides.wheel_with == KEYS, "after TAB the page shows the wheel with player 2, at the keyboard (%d)" % b.sides.wheel_side)
	await pt.tap(KEY_ENTER)
	await _press(0, JOY_BUTTON_A)
	_playing([0, KEYS], "a controller joins on the left")
	pt.check(b.devices[1].wheel == w and b.devices[0].wheel == null, "the wheel stays with the one at the keyboard")
	b.settings.wheel_for = 0
	b.settings.wheel = WheelInput.new()
	b._attach_wheel()


## Somebody alone, with a controller there: said twice.
func _pad_alone() -> void:
	await _open()
	await pt.tap(KEY_LEFT)
	await pt.tap(KEY_ENTER)
	pt.check(b.menu == "sides", "one ready, the other half empty: it asks first")
	await pt.shot("l12_devices_waiting")
	await pt.tap(KEY_ENTER)
	pt.check(b.keyboard_shared() and b.kbm_owner == 0 and not b.paused and b.settings.controls == 3, "Enter again: one keyboard for both, though a controller lies there")
	await pt.tap(KEY_TAB)
	pt.check(b.kbm_owner == 1, "TAB swaps")
	b._on_joy_changed(1, true)
	pt.check(b.keyboard_shared() and b.layout == Boot.Layout.SOLO, "another controller plugged in takes nobody's keyboard away")
	b._on_joy_changed(1, false)
	# by the Settings row, and the pad alone
	await pt.tap(KEY_ESCAPE)
	if not b.paused:
		await pt.tap(KEY_ESCAPE)
	await _pick("Settings")
	for i in Boot.WHO_ROW:
		await pt.tap(KEY_DOWN)
	await pt.tap(KEY_ENTER)
	pt.check(b.menu == "sides", "the Settings row opens it too")
	await pt.tap(KEY_ESCAPE)
	pt.check(b.menu == "settings" and b.menu_sel == Boot.WHO_ROW, "and Esc goes back there")
	await pt.tap(KEY_ENTER)
	await _press(0, JOY_BUTTON_DPAD_LEFT)
	await _press(0, JOY_BUTTON_A)
	await _press(0, JOY_BUTTON_A)
	pt.check(_have() == [0, KEYS] and b.menu == "settings", "a controller alone on the left: the right half is the keyboard's (%s, '%s')" % [_have(), b.menu])
	await pt.tap(KEY_ESCAPE)
	await pt.tap(KEY_ESCAPE)
	pt.check(not b.paused, "out again")


func _from_the_title() -> void:
	Boot.sides_in_tests = true
	b.show_title()
	await pt.wait(0.3)
	b.menu_sel = b._menu_items().find("New game")
	await pt.tap(KEY_ENTER)
	if b.menu == "fresh_confirm":
		await pt.tap(KEY_DOWN)
		await pt.tap(KEY_ENTER)
	pt.check(b.menu == "sides" and not b.started, "New game asks who plays with what first ('%s')" % b.menu)
	await pt.shot("l12_devices_title")
	await pt.tap(KEY_ESCAPE)
	pt.check(b.menu == "title" and b._menu_items()[b.menu_sel] == "New game", "Esc: the title again")
	await pt.tap(KEY_ENTER)
	if b.menu == "fresh_confirm":
		await pt.tap(KEY_DOWN)
		await pt.tap(KEY_ENTER)
	await pt.tap(KEY_ENTER)
	await _press(0, JOY_BUTTON_A)
	pt.check(b._glide >= 0.0 or b.started, "each one's Enter or A keeps their half, and the game begins")
	var t0 := Time.get_ticks_msec()
	while not b.started and Time.get_ticks_msec() - t0 < 8000:
		await pt.get_tree().process_frame
	await pt.physics_frames(3)
	pt.check(b.started, "it has begun")
	_playing([0, KEYS], "from the title")
