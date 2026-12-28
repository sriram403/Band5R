extends RefCounted
## List 13, points 1 and 2 (the user, 2026-12-28): the mouse wheel only scrolls Settings and never changes a value; values
## change by the arrows, by dragging, by left / right on keys and pad. "Play together" asks: online or local co-op, and local
## co-op ends in the split screen. Everything by real mouse, key and pad events.

const W := 7                       ## the pretend racing wheel's joypad number

var pt: PlayTest
var b: Boot
var s: GameSettings


func run(t: PlayTest) -> void:
	pt = t
	b = pt.boot
	s = b.settings
	var file := FileAccess.get_file_as_string(GameSettings.PATH) if FileAccess.file_exists(GameSettings.PATH) else ""
	var was := [s.wheel, s.wheel_for, b._only_test_pads, b._test_pads.duplicate(), b._test_wheels.duplicate(), s.controls, b.layout]
	b._only_test_pads = true
	b._test_pads.assign([0])
	if not b.paused:
		await pt.tap(KEY_ESCAPE)
	if not b.paused:
		await pt.tap(KEY_ESCAPE)            # the first one put away a note
	await _settings()
	await _racing_wheel()
	await _controls()
	if b.paused:
		b._toggle_pause()
	await _together()
	# everything back
	SaveGame.pending_load = -1
	Boot.sides_in_tests = false
	if b.paused:
		b._toggle_pause()
	if file != "":
		var f := FileAccess.open(GameSettings.PATH, FileAccess.WRITE)
		f.store_string(file)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameSettings.PATH))
	s.wheel = was[0]
	s.wheel_for = was[1]
	b._only_test_pads = was[2]
	b._test_pads.assign(was[3])
	b._test_wheels.assign(was[4])
	s.controls = was[5]
	b._use_devices(s.controls)
	b._find_keyboard()
	b._set_layout(was[6])


# --- hands -----------------------------------------------------------------------

## A place on the page, in the window's own pixels, as the mouse reports it.
func _px(p: Vector2) -> Vector2:
	return b.get_viewport().get_final_transform() * p


func _point(p: Vector2, held := false) -> void:
	var e := InputEventMouseMotion.new()
	e.position = _px(p)
	e.global_position = e.position
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _mouse(p: Vector2, button: MouseButton, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.position = _px(p)
	e.global_position = e.position
	e.button_index = button
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _click(p: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	_point(p)
	_mouse(p, button, true)
	_mouse(p, button, false)
	await pt.get_tree().process_frame


func _drag(from: Vector2, to: Vector2) -> void:
	_point(from)
	_mouse(from, MOUSE_BUTTON_LEFT, true)
	for i in 6:
		_point(from.lerp(to, (i + 1) / 6.0), true)
		await pt.get_tree().process_frame
	_mouse(to, MOUSE_BUTTON_LEFT, false)
	await pt.get_tree().process_frame


func _stick(y: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = 0
	e.axis = JOY_AXIS_LEFT_Y
	e.axis_value = y
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _values() -> Array:
	return (b._wheel_rows() if b.menu == "wheel" else b._settings_rows()).map(func(r: Array) -> String: return str(r[1]))


func _pick(what: String) -> void:
	var to := -1
	for i in b._menu_items().size():
		if String(b._menu_items()[i]).begins_with(what):
			to = i
			break
	pt.check(to >= 0, "'%s' is in the menu: %s" % [what, b._menu_items()])
	for i in 24:
		if b.menu_sel == to or to < 0:
			break
		await pt.tap(KEY_DOWN, 0.03)
	await pt.tap(KEY_ENTER)


## The part of row i to click: its middle, brought into sight first.
func _see(i: int) -> MenuRows:
	b.menu_sel = i
	b.overlay.reveal()
	b._refresh_overlay()
	return b.overlay.list


func _part(i: int, what: String) -> Vector2:
	var l := _see(i)
	var r: Rect2 = l.row_rect(i)
	var at := r.get_center()
	match what:
		"label": at.x = r.position.x + 60.0
		"less": at = l._less(r).get_center()
		"more": at = l._more(r).get_center()
		"value": at.x = r.end.x - l.zone * 0.5
	return at + l.position


# --- the steps ---------------------------------------------------------------------

## The wheel over every row, on its name, its value and both arrows, up and down.
func _wheel_over_all(page: String) -> void:
	var rows := b._menu_items().size()
	var before := _values()
	var file := FileAccess.get_file_as_string(GameSettings.PATH)
	var over := {}
	for i in rows - 1:
		for part in ["label", "value", "less", "more"]:
			for button in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
				var at := _part(i, part)
				_point(at)
				if b.menu_sel == i:
					over[i] = b._row_kind(i)
				_mouse(at, button, true)
				_mouse(at, button, false)
				if _values() != before or b.menu != page:
					pt.check(false, "%s: the wheel over '%s' (%s) changed something: %s" % [page, b._menu_items()[i], part, _values()])
					return
	await pt.get_tree().process_frame
	pt.check(over.size() == rows - 1, "%s: every row was under the mouse (%d of %d: %s)" % [page, over.size(), rows - 1, over.values()])
	pt.check(_values() == before and FileAccess.get_file_as_string(GameSettings.PATH) == file, "%s: the mouse wheel over every row changed no value and no file" % page)


func _settings() -> void:
	await _pick("Settings")
	pt.check(b.menu == "settings", "Settings is open ('%s')" % b.menu)
	await pt.shot("l13_menu_settings")
	await _wheel_over_all("settings")
	# it does scroll
	_see(0)
	var l := b.overlay.list
	var mid := l.position + l.size * 0.5
	pt.check(l.most() > 0.0 and l.scroll == 0.0, "the list is longer than the page and starts at its top")
	for i in 20:
		_mouse(mid, MOUSE_BUTTON_WHEEL_DOWN, true)
		_mouse(mid, MOUSE_BUTTON_WHEEL_DOWN, false)
	l = b.overlay.list
	pt.check(is_equal_approx(l.scroll, l.most()) and b.overlay._rows[17].size.y > 38.0, "the wheel scrolls to the last row")
	await pt.shot("l13_menu_settings_end")
	# arrows step, the name and the other buttons don't
	var was := s.shadows
	await _click(_part(2, "label"))
	await _click(_part(2, "value"))
	await _click(_part(2, "more"), MOUSE_BUTTON_RIGHT)
	pt.check(s.shadows == was and b.menu_sel == 2, "a click beside the arrows only chooses the row")
	await _click(_part(2, "more"))
	pt.check(s.shadows == wrapi(was + 1, 0, 3), "the right arrow: one on")
	await _click(_part(2, "less"))
	pt.check(s.shadows == was, "the left arrow: one back")
	# every slider by dragging, to both ends
	for i in [4, 5, 6, 9, 10, 11, 13]:
		var now: int = b._slider(i)[0]
		var last: int = b._slider(i)[1]
		for to in [0.0, 1.0]:
			_see(i)
			l = b.overlay.list
			var t := l.track(i)
			t.position += l.position
			await _drag(Vector2(t.position.x + t.size.x * b.overlay.list.rows[i].k, t.get_center().y), Vector2(t.position.x + t.size.x * to, t.get_center().y + 60.0))
			pt.check(b._slider(i)[0] == roundi(to * last), "%s dragged to its %s: %s" % [b._settings_rows()[i][0], "end" if to > 0.5 else "start", b._settings_rows()[i][1]])
		b._row_adjust(i, now - last)
		pt.check(b._slider(i)[0] == now, "%s is back where it was" % b._settings_rows()[i][0])
	_point(Vector2(700, 300))
	pt.check(b._dragging == "", "let go: the mouse drags nothing any more")
	# the pad: D-pad and stick, a held stick goes on
	_see(13)
	var v := s.volume
	await pt.pad_tap(JOY_BUTTON_DPAD_LEFT)
	pt.check(is_equal_approx(s.volume, v - 0.1), "D-pad left turns the volume down one step (%.1f)" % s.volume)
	await pt.pad_tap(JOY_BUTTON_DPAD_RIGHT)
	_see(0)
	_stick(1.0)
	await pt.wait(0.1)
	pt.check(b.menu_sel == 1, "the stick pushed down: the next row (%d)" % b.menu_sel)
	await pt.wait(0.9)
	_stick(0.0)
	pt.check(b.menu_sel > 3, "held: it goes on (%d)" % b.menu_sel)
	await pt.wait(0.1)
	# scrolled away with the wheel, then a key: the row comes back into sight
	_see(0)
	b.overlay.scroll_by(20, Vector2(-5, -5))
	await pt.tap(KEY_RIGHT)
	pt.check(b.overlay._rows[0].has_area(), "a key on a row out of sight brings it back")
	await pt.tap(KEY_LEFT)
	await pt.tap(KEY_ESCAPE)


func _racing_wheel() -> void:
	await _pick("Settings")
	await _pick("Racing wheel")
	pt.check(b.menu == "wheel", "the racing wheel's page ('%s')" % b.menu)
	await pt.shot("l13_menu_wheel_none")
	b._menu_back()
	var w := WheelInput.new()
	w.name = "Test wheel"
	w.axes = {"steer": [0, -1.0, 1.0], "gas": [1, 1.0, -1.0], "brake": [2, 1.0, -1.0], "clutch": [3, 1.0, -1.0]}
	w.buttons = {"gear_up": 0, "gear_down": 1, "ignition": 5, "horn": 7}
	w.gate = {1: 12, 2: 13, 3: 14, 4: 15, -1: 16}
	w.pinned = true
	w.id = W
	b._test_wheels.assign([W])
	s.wheel = w
	b._refresh_overlay()
	b.menu_sel = Boot.WHEEL_ROW
	await pt.tap(KEY_ENTER)
	await _wheel_over_all("wheel")
	b.menu_sel = 1
	b._refresh_overlay()
	await pt.shot("l13_menu_wheel")
	await _click(_part(1, "more"))
	pt.check(is_equal_approx(w.turn, 1.6), "the arrow steps the steering amount (%.1f)" % w.turn)
	await _click(_part(Boot.WHEEL_RESET_ROW, "label"))
	pt.check(is_equal_approx(w.turn, 1.5), "a click on 'Back to normal feel' does it (%.1f)" % w.turn)
	await _click(b.overlay._rows[-1].get_center())
	pt.check(b.menu == "settings", "a click on Back")
	await pt.tap(KEY_ESCAPE)


func _controls() -> void:
	await _pick("Controls")
	pt.check(b.menu == "controls" and b.overlay.tab == 0, "Controls is open")
	await pt.shot("l13_menu_controls_foot")
	await _click(b.overlay._tabs[1].get_center())
	pt.check(b.overlay.tab == 1, "a click on 'In the van'")
	await pt.shot("l13_menu_controls_van")
	await pt.tap(KEY_LEFT)
	pt.check(b.overlay.tab == 0, "Left: on foot again")
	_mouse(Vector2(400, 400), MOUSE_BUTTON_WHEEL_DOWN, true)
	pt.check(b.menu == "controls" and b.overlay.tab == 0, "the mouse wheel does nothing here")
	await pt.tap(KEY_ESCAPE)
	await pt.shot("l13_menu_pause")


func _together() -> void:
	Boot.sides_in_tests = true
	b._on_joy_changed(0, true)
	b.show_title()
	await pt.wait(0.3)
	pt.check("Play together" in b._menu_items() and not "Play together online" in b._menu_items(), "the title says Play together: %s" % [b._menu_items()])
	await _pick("Play together")
	pt.check(b._menu_items() == ["Local co-op", "Online", "Back"], "inside: %s" % [b._menu_items()])
	await pt.shot("l13_menu_together")
	await _pick("Online")
	pt.check(b.menu == "online" and b._menu_items()[0] == "Host a game", "Online: host or join")
	await pt.shot("l13_menu_online")
	await pt.tap(KEY_ESCAPE)
	pt.check(b.menu == "together" and b.menu_sel == 1, "Esc: back on Online")
	b.menu_sel = 0
	await pt.tap(KEY_ENTER)
	pt.check(b.menu == "local", "Local co-op opens ('%s')" % b.menu)
	await pt.shot("l13_menu_local")
	await _pick("Load game")
	pt.check(b.menu == "load", "its Load game")
	await pt.tap(KEY_ESCAPE)
	pt.check(b.menu == "local" and b._menu_items()[b.menu_sel] == "Load game", "and back to Local co-op")
	await _new_game()
	pt.check(b.menu == "sides", "New game there asks who plays with what ('%s')" % b.menu)
	await pt.shot("l13_menu_sides")
	await pt.tap(KEY_ESCAPE)
	pt.check(b.menu == "local" and b._menu_items()[b.menu_sel] == "New game", "Esc: Local co-op again")
	await pt.tap(KEY_ESCAPE)
	await pt.tap(KEY_ESCAPE)
	pt.check(b.menu == "title" and b._menu_items()[b.menu_sel] == "Play together", "and out to the title, on Play together")
	await pt.tap(KEY_ENTER)
	await pt.tap(KEY_ENTER)
	await _new_game()
	await pt.tap(KEY_LEFT)
	await pt.pad_tap(JOY_BUTTON_DPAD_RIGHT)
	await pt.tap(KEY_ENTER)
	await pt.pad_tap(JOY_BUTTON_A)
	var t0 := Time.get_ticks_msec()
	while not b.started and Time.get_ticks_msec() - t0 < 8000:
		await pt.get_tree().process_frame
	await pt.wait(0.3)
	pt.check(b.started and b.menu == "" and b.layout != Boot.Layout.SOLO and b.views[0].visible and b.views[1].visible, "both ready: the game, in two views")
	pt.check(b.devices[0].kind == InputDevice.Kind.KBM and b.devices[1].kind == InputDevice.Kind.PAD, "Player 1 on the keyboard, Player 2 on the controller")
	await pt.tap(KEY_ESCAPE)
	await _pick("Settings")
	await pt.shot("l13_menu_split")
	b._toggle_pause()
	b._on_joy_changed(0, false)


func _new_game() -> void:
	await _pick("New game")
	if b.menu == "fresh_confirm":
		await pt.tap(KEY_DOWN)
		await pt.tap(KEY_ENTER)
