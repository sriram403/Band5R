extends RefCounted
## Round of 2027-01-02, 7: the players write to each other in the phone's chat. Keyboard: letters and Enter, or ready words;
## controller: ready words. Letters go nowhere but into the text, the other player plays on, the story never waits for it.

var pt: PlayTest
var st: Story
var p: PlayerRig
var q: PlayerRig
var pings: Array = []


func _tap(k: Key) -> void:
	await pt.tap(k)
	await pt.get_tree().process_frame
	await pt.physics_frames(2)


func _pad(b: JoyButton) -> void:
	await pt.pad_tap(b)
	await pt.get_tree().process_frame
	await pt.physics_frames(2)


## A letter as the keyboard sends it: with its sign.
func _letter(ch: String, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = OS.find_keycode_from_string(ch.to_upper()) if ch.to_upper() != ch.to_lower() else ch.unicode_at(0) as Key
	e.physical_keycode = e.keycode
	e.unicode = ch.unicode_at(0) if down else 0
	e.pressed = down
	Input.parse_input_event(e)


func _write(text: String) -> void:
	for ch in text:
		var n := p.phone_draft.length()
		var f0 := Engine.get_process_frames()
		var t0 := Engine.get_physics_frames()
		_letter(ch, true)
		await pt.physics_frames(2)
		_letter(ch, false)
		await pt.physics_frames(2)
	await _read()


## What was pressed or let go has arrived and been read, however slow a drawn frame is.
func _read() -> void:
	await pt.get_tree().process_frame
	await pt.get_tree().process_frame
	await pt.physics_frames(3)


func _panel(r: PlayerRig) -> PhonePanel:
	return pt.boot.huds.filter(func(h: PlayerHUD) -> bool: return h.player == r)[0].phone_panel


func _footer(r: PlayerRig) -> String:
	return _panel(r)._footer.text.replace("\u00a0", " ").replace("\u2011", "-")


func _last(who: int) -> String:
	return "" if st.phone_threads[who].is_empty() else String(st.phone_threads[who].back()["body"])


func run(t: PlayTest) -> void:
	pt = t
	st = pt.boot.story
	p = pt.p1()
	q = pt.p2()
	pt.plain_e = true
	await pt.until(func() -> bool: return int(st.flags.get("home_start", 0)) == 2, 12.0)
	await pt.wait(0.5)
	var heard0 := Sfx.heard
	Sfx.heard = func(a: Array) -> void:
		if a[0] == Story.PING:
			pings.append(a[1])
	await _story_goes_on()
	await _keyboard()
	await _shared_keyboard()
	await _driver()
	await _controller()
	await _saved()
	Sfx.heard = heard0
	pt.plain_e = false


func _story_goes_on() -> void:
	pt.check(st.opening_steps == [0, 0], "a new game: both have their first texts to read")
	st.send_text(1, "hello?")
	pt.check(st.phone_unread(0) == 3 and st.story_unread(0) == 2, "a text from the partner counts as new, not for the story")
	st.mark_phone_read(0, st.phone_threads[0].filter(func(m: Dictionary) -> bool: return not m.get("typed", false)))
	await pt.wait(0.8)
	pt.check(st.phone_unread(0) == 1 and st.opening_steps[0] >= 1, "the story's texts read, the partner's not: the story goes on (%s)" % [st.opening_steps])
	st.mark_phone_read(0, st.phone_threads[0])


func _keyboard() -> void:
	pings.clear()
	await _tap(KEY_UP)
	pt.check(p.phone_mode == "home", "nothing new: home")
	await _tap(KEY_RIGHT)
	while p.phone_contact != "P2":
		await _tap(KEY_DOWN)
	await _tap(KEY_RIGHT)
	pt.check(p.phone_mode == "messages" and p.phone_contact == "P2" and _footer(p).contains("[Enter] Write"), "P2's chat: '%s'" % _footer(p))
	pt.key(KEY_W, true)
	await pt.wait(0.3)
	pt.check(p.dev.move().y > 0.5, "the phone up, not writing: W still walks")
	await _tap(KEY_ENTER)
	pt.check(p.phone_mode == "write" and p.dev.typing and p.dev.move() == Vector2.ZERO, "Enter: the write page, and W held down walks no more")
	pt.key(KEY_W, false)
	await pt.wait(0.3)
	var at := p.global_position
	var torch := p.flashlight.visible
	var sens: float = pt.boot.settings.get("mouse_sens") if "mouse_sens" in pt.boot.settings else 0.0
	var mode := [p.crouching, p.journal_open, p.map_open, p.wheel_open, p.whistle_count]
	await _write("wait, who ate my [pie]? l m p v q c")
	pt.check(p.phone_draft == "wait, who ate my [pie]? l m p v q c", "every letter is in the text ('%s')" % p.phone_draft)
	pt.check(p.global_position.distance_to(at) < 0.05 and p.flashlight.visible == torch and p.phone_open and mode == [p.crouching, p.journal_open, p.map_open, p.wheel_open, p.whistle_count],
		"and nothing else happened: no step, torch, map, whistle, phone still up (%.2f m)" % p.global_position.distance_to(at))
	if "mouse_sens" in pt.boot.settings:
		pt.check(is_equal_approx(sens, pt.boot.settings.get("mouse_sens")), "[ did not touch the mouse setting")
	await pt.shot("r2_phone_1_typing")
	for i in 13:
		await _tap(KEY_BACKSPACE)
	pt.check(p.phone_draft == "wait, who ate my [pie]", "Backspace rubs out, one each ('%s')" % p.phone_draft)
	var before := [st.phone_threads[1].size(), st.phone_unread(1)]
	_letter("w", true)
	await _read()
	await _tap(KEY_ENTER)
	pt.check(p.phone_mode == "messages" and _last(1) == "wait, who ate my [pie]w" and p.phone_draft == "", "Enter sends it ('%s')" % _last(1))
	pt.check(st.phone_threads[1].size() == before[0] + 1 and st.phone_unread(1) == before[1] + 1, "one new unread text on P2's phone")
	pt.check(pings.size() == 1 and (pings[0] as Vector3).distance_to(q.head.global_position) < 1.0, "one ping, at P2 (%s)" % pings.size())
	pt.check(p.dev.move() == Vector2.ZERO and not p.dev.typing, "the last letter still held down does not walk")
	_letter("w", false)
	await _read()
	pt.key(KEY_W, true)
	await _read()
	pt.check(p.dev.move().y > 0.5, "pressed anew it walks again")
	pt.key(KEY_W, false)
	await pt.wait(0.3)
	await pt.shot("r2_phone_2_sent")
	# an empty text goes nowhere; a ready word with the arrows
	var n: int = st.phone_threads[1].size()
	await _tap(KEY_ENTER)
	await _tap(KEY_ENTER)
	pt.check(p.phone_mode == "write" and st.phone_threads[1].size() == n, "nothing written, nothing sent")
	await _tap(KEY_DOWN)
	pt.check(p.phone_pick == 0 and p.phone_quick.size() == 8 and p.phone_quick.has("Where are you?"), "ready words, far apart: %s" % [p.phone_quick])
	p.phone_pick = p.phone_quick.find("Where are you?")
	await _tap(KEY_RIGHT)
	pt.check(_last(1) == "Where are you?", "a ready word goes with Right")
	await _tap(KEY_ENTER)
	await _write("later")
	await _tap(KEY_LEFT)
	pt.check(p.phone_mode == "messages" and p.phone_draft == "later", "Left: back to the chat, the words are kept")
	p.phone_draft = ""


func _shared_keyboard() -> void:
	if not pt.boot.keyboard_shared():
		pt.check(false, "one keyboard for both (the test needs it)")
		return
	await _tap(KEY_ENTER)
	await _tap(KEY_TAB)
	pt.check(pt.boot.kbm_owner == 1 and q.dev.active and p.dev.typing, "TAB while P1 writes: the keyboard is P2's")
	pt.key(KEY_W, true)
	await _read()
	pt.check(q.dev.move().y > 0.5 and p.phone_draft == "", "P2 walks, P1's text gets no letters")
	pt.key(KEY_W, false)
	await _read()
	await _tap(KEY_TAB)
	await _write("ok")
	pt.check(p.phone_draft == "ok", "TAB back: P1 writes on")
	p.phone_draft = ""
	p.set_phone_open(false)
	pt.check(not p.dev.typing, "the phone put away: the keys are the player's again")


func _driver() -> void:
	var c := pt.camper()
	p.enter_seat(c, c.seat_nodes["driver"], "driver")
	await pt.wait(0.3)
	p.set_phone_open(true)
	p.phone_mode = "messages"
	p.phone_contact = "P2"
	await _read()
	await _tap(KEY_ENTER)
	var was := [c.engine_on, c.parking_brake]
	_letter("w", true)
	await _read()
	pt.check(p.phone_mode == "write" and p.dev.throttle() == 0.0 and p.dev.steer() == 0.0, "at the wheel: W is a letter, no gas")
	_letter("w", false)
	await _write("qh ad s")
	pt.check(was == [c.engine_on, c.parking_brake] and p.seat != null and p.phone_draft == "wqh ad s", "engine and handbrake as they were ('%s')" % p.phone_draft)
	p.phone_draft = ""
	p.set_phone_open(false)
	p.exit_vehicle()
	await pt.wait(0.3)


func _controller() -> void:
	pt.boot._on_joy_changed(0, true)
	pt.boot._set_layout(Boot.Layout.SIDE_BY_SIDE)
	await pt.wait(0.4)
	pings.clear()
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	pt.check(q.phone_mode == "chats", "P2's controller: texts wait, the list is up")
	await pt.shot("r2_phone_3_unread")
	while q.phone_contact != "P1":
		await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_A)
	pt.check(_footer(q).contains("[A] Write"), "P1's chat on the pad: '%s'" % _footer(q))
	await _pad(JOY_BUTTON_A)
	pt.check(q.phone_mode == "write" and not q.dev.typing and q.phone_pick == 0 and q.phone_quick.size() == 8, "A: eight ready words %s" % [q.phone_quick])
	pt.check(q.phone_quick[0] == "At home", "asked where they are: the answer comes first")
	# P1 on the keyboard is free while P2 has the page up
	pt.key(KEY_W, true)
	await _read()
	pt.check(p.dev.move().y > 0.5, "P1 walks meanwhile")
	pt.key(KEY_W, false)
	await pt.wait(0.3)
	p.set_phone_open(true)
	p.phone_mode = "messages"
	p.phone_contact = "P2"
	await pt.wait(0.3)
	await pt.shot("r2_phone_4_both")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	var words: String = q.phone_quick[1]
	await _pad(JOY_BUTTON_A)
	pt.check(_last(0) == words and q.phone_mode == "messages" and pings.size() == 1, "down and A send '%s'" % words)
	await pt.wait(0.3)
	pt.check(st.phone_unread(0) == 0, "P1 has the chat up: read at once")
	p.set_phone_open(false)
	# at a flat tyre
	var c := pt.camper()
	c.tyre_flat = true
	st.flags["opening_puncture_done"] = true
	p.global_position = c.global_position + Vector3(3, 0.5, 0)
	pt.check(PhonePanel.quick(p, st).slice(0, 2) == ["By the van", "Flat tyre, bring the wheel"] and PhonePanel.quick(q, st).has("I'm bringing the wheel"), "at the flat tyre both have words for it %s %s" % [PhonePanel.quick(p, st), PhonePanel.quick(q, st)])
	pt.boot._set_layout(Boot.Layout.STACKED)
	await pt.wait(0.3)
	await _pad(JOY_BUTTON_A)
	p.set_phone_open(true)
	p.phone_mode = "messages"
	p.phone_contact = "P2"
	await _read()
	await _tap(KEY_ENTER)
	await _write("a long text that does not fit on one line, its end has to stay in sight while I write")
	await pt.shot("r2_phone_5_flat")
	for r: PlayerRig in [p, q]:
		var pp := _panel(r)
		pt.check(pp._phone.size.y <= pp.size.y and pp._page.get_global_rect().end.y <= pp._phone.get_global_rect().end.y and pp.least_px >= 13, "lying on its side all of it is inside the view")
	p.phone_draft = ""
	p.set_phone_open(false)
	q.set_phone_open(false)


func _saved() -> void:
	# nobody wrote yet: the partner is in the list all the same
	var kept: Dictionary = JSON.parse_string(JSON.stringify(st.to_dict()))
	var n: int = st.phone_threads[0].size()
	st.send_text(1, "one more")
	st.from_dict(kept)
	pt.check(st.phone_threads[0].size() == n and st.phone_threads[1].any(func(m: Dictionary) -> bool: return m["body"] == "Where are you?" and m.get("typed", false)), "saved and loaded with the chats")
	st.phone_threads = [[], []]
	st.phone_seen = [0, 0]
	p.set_phone_open(true)
	p.phone_mode = "chats"
	await pt.wait(0.3)
	pt.check(p.phone_contact == "P2" and PhonePanel.chat_rows(st, 0).size() == 1, "an empty phone still has the partner in it")
	p.set_phone_open(false)
	st.from_dict(kept)
