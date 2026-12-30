extends RefCounted
## List 10 (the user, 2026-12-24): the phone by arrows (Enter, Escape and P as extras; the arrows alone: l12_keys) / D-pad, A and B, and the door locks as a prank.
var pt: PlayTest


func _locks() -> DoorLocks:
	return pt.camper().door_locks


## A tap, then a drawn frame: what was pressed has arrived and been read, however slow the PC is just now.
func _tap(k: Key) -> void:
	await pt.tap(k)
	await pt.get_tree().process_frame
	await pt.physics_frames(2)


func _pad_tap(b: JoyButton) -> void:
	await pt.pad_tap(b)
	await pt.get_tree().process_frame
	await pt.physics_frames(2)


func _footer(who: int) -> String:
	return pt.boot.huds[who].phone_panel._footer.text.replace("\u00a0", " ").replace("\u2011", "-")


func run(t: PlayTest) -> void:
	pt = t
	await pt.fresh_hands()
	await pt.reset_camper(6)
	var c := pt.camper()
	var st: Story = pt.boot.story
	var layout0: int = pt.boot.layout
	var threads0: Array = st.phone_threads.duplicate(true)
	var seen0: Array = st.phone_seen.duplicate()
	pt.boot._on_joy_changed(0, true)
	pt.boot._set_layout(Boot.Layout.SIDE_BY_SIDE)
	c.set_parking_brake(true)
	_locks().restore({})
	var p := pt.p1()
	var q := pt.p2()
	await pt.place_player(p, c.global_transform * Vector3(-3.0, 0.3, -1.8), 0.0)
	await pt.place_player(q, c.global_transform * Vector3(3.0, 0.3, -1.8), 0.0)
	st.phone_threads = [[], []]
	st.phone_seen = [0, 0]
	for i in 9:
		st._send_phone(0, "Naresh's mother", "Text %d. Please find him and bring him home, he has not answered in four days." % (i + 1))
	st._send_phone(0, "P2", "I'm free. Come get me.")
	st._send_phone(1, "P1", "I'll come get you.")
	await pt.wait(0.3)
	# let go and pressed again within one slow frame: still a second press
	var d := InputDevice.keyboard()
	var e := InputEventKey.new()
	e.keycode = KEY_ENTER
	e.pressed = true
	var seen := []
	for i in 2:
		d.feed_event(e)
		d.poll()
		seen.append(d.just_pressed("phone_ok"))
	pt.check(seen == [true, true], "a press that comes in a slow frame is not lost %s" % [seen])
	await _keyboard(p, st)
	await _pad(p, q)
	await _prank(p, q)
	for pl: PlayerRig in [p, q]:
		pl.set_phone_open(false)
		pl.force_exit = pl.seat != null
	_locks().restore({})
	st.phone_threads = threads0
	st.phone_seen = seen0
	pt.boot._on_joy_changed(0, false)
	if pt.boot.paused:
		pt.boot._toggle_pause()
	pt.boot._set_layout(layout0)


func _keyboard(p: PlayerRig, st: Story) -> void:
	await _tap(KEY_UP)
	# List 15: with something new it opens on the list of chats, home is behind it
	pt.check(p.phone_open and p.phone_mode == "chats" and p.phone_contact == "P2", "Up takes the phone out on the list of chats (%s, mark %s)" % [p.phone_mode, p.phone_contact])
	await _tap(KEY_LEFT)
	pt.check(p.phone_mode == "home" and p.phone_pick == 0, "Left: the home page (%s, mark %d)" % [p.phone_mode, p.phone_pick])
	pt.check(PhonePanel.unseen(st, 0) == 10 and st.phone_unread(0) == 10, "the new texts are still unread there")
	await pt.wait(0.2)
	await pt.shot("l10_phone_home")
	pt.check(_footer(0) == "[Up / Down] Choose · [Right] Open · [Left] Put away", "home hints: %s" % _footer(0))
	var marks := []
	for k: Key in [KEY_DOWN, KEY_DOWN, KEY_DOWN, KEY_DOWN, KEY_UP, KEY_DOWN]:
		await _tap(k)
		marks.append(p.phone_pick)
	pt.check(marks == [1, 2, 3, 0, 3, 0], "Up and Down walk all four apps, round and round: %s" % [marks])
	await _tap(KEY_ESCAPE)
	pt.check(not p.phone_open and not pt.boot.paused, "Escape on the home page puts it away too, no pause menu")
	await _tap(KEY_UP)
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	await pt.wait(0.3)
	pt.check(p.phone_mode == "messages" and p.phone_contact == "Naresh's mother" and st.phone_unread(0) == 1, "Enter opens the chat, now it is read, P2's is not (%s)" % p.phone_contact)
	await pt.shot("l10_phone_chat")
	pt.check(_footer(0) == "[Right] Other chat · [Up / Down] Scroll · [Left] Back", "chat hints: %s" % _footer(0))
	for i in 3:
		await _tap(KEY_UP)
	pt.check(p.phone_mode == "messages" and p.phone_scroll == 3, "Up scrolls to older texts (%d back)" % p.phone_scroll)
	await pt.shot("l10_phone_chat_old")
	for i in 5:
		await _tap(KEY_DOWN)
	pt.check(p.phone_mode == "messages" and p.phone_scroll == 0, "Down comes back to the newest and stays in the chat")
	await _tap(KEY_RIGHT)
	pt.check(p.phone_contact == "P2", "Right shows the other chat (%s)" % p.phone_contact)
	await _tap(KEY_BACKSPACE)
	pt.check(p.phone_open and p.phone_mode == "chats", "Backspace goes back to the list")
	await _tap(KEY_BACKSPACE)
	pt.check(p.phone_open and p.phone_mode == "home", "and to the home page")
	# walking goes on with the phone up
	var at := p.global_position
	pt.key(KEY_S, true)
	await pt.wait(0.4)
	pt.key(KEY_S, false)
	pt.check(p.global_position.distance_to(at) > 0.2, "S still walks (%.2f m)" % p.global_position.distance_to(at))
	# camera and photos
	st.flags["photo_spot"] = true
	await _tap(KEY_DOWN)
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	pt.check(p.phone_mode == "camera", "Enter opens the camera")
	var n := p.photo_gallery.size()
	await _tap(KEY_ENTER)
	await pt.wait(0.7)
	pt.log_line("photo: %d kept, was %d, taking %s, wait %.2f, fps %d" % [p.photo_gallery.size(), n, p._snapping, p._shutter_cd, Engine.get_frames_per_second()])
	pt.check(p.photo_gallery.size() == n + 1, "Enter takes the photo")
	await pt.shot("l10_phone_camera")
	await _tap(KEY_ESCAPE)
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	pt.check(p.phone_mode == "gallery", "Escape leaves the camera, the photos open beside it")
	await pt.wait(0.2)
	await pt.shot("l10_phone_gallery")
	await _tap(KEY_ESCAPE)
	pt.check(p.phone_mode == "home" and not pt.boot.paused, "and Escape goes back from there")
	st.flags.erase("photo_spot")
	await _tap(KEY_P)
	pt.check(not p.phone_open, "P closes it")
	await _tap(KEY_P)
	pt.check(p.phone_open and p.phone_mode == "home", "P opens it, home page again")
	await _tap(KEY_P)
	if pt.boot.huds[0].dismiss_note():
		pt.log_line("a note was up: Escape would have put that away first")
	await _tap(KEY_ESCAPE)
	pt.check(pt.boot.paused, "with the phone away Escape pauses as always")
	await _tap(KEY_ESCAPE)
	await pt.wait(0.2)
	if pt.boot.paused:
		pt.boot._toggle_pause()


func _pad(p: PlayerRig, q: PlayerRig) -> void:
	var c := pt.camper()
	await _pad_tap(JOY_BUTTON_DPAD_RIGHT)
	pt.check(q.phone_open and q.phone_mode == "chats", "pad: D-Right takes it out on the list, there is a new text")
	await _pad_tap(JOY_BUTTON_B)
	pt.check(q.phone_open and q.phone_mode == "home" and q.phone_pick == 0, "pad: B: home, the mark stays on the first app (%d)" % q.phone_pick)
	var marks := []
	for b: JoyButton in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]:
		await _pad_tap(b)
		marks.append(q.phone_pick)
	pt.check(marks == [1, 2, 3, 0, 3, 0], "pad: the D-pad walks the list, round and round: %s" % [marks])
	await _pad_tap(JOY_BUTTON_A)
	await _pad_tap(JOY_BUTTON_A)
	pt.check(q.phone_mode == "messages" and absf(q.velocity.y) < 0.5, "pad: A opens the chat, no jump (%.1f m/s up)" % q.velocity.y)
	await _pad_tap(JOY_BUTTON_B)
	await _pad_tap(JOY_BUTTON_B)
	pt.check(q.phone_open and q.phone_mode == "home" and not q.crouching, "pad: B goes back, no crouch")
	pt.pad_button(JOY_BUTTON_B, true)
	await pt.wait(0.25)
	pt.check(not q.phone_open and not q.crouching, "pad: B on the home page puts it away, no crouch while it is held")
	pt.pad_button(JOY_BUTTON_B, false)
	await pt.wait(0.1)
	pt.pad_button(JOY_BUTTON_B, true)
	await pt.wait(0.15)
	pt.check(q.crouching, "pad: the next B crouches again")
	pt.pad_button(JOY_BUTTON_B, false)
	await pt.wait(0.1)
	# seated: the same buttons are the handbrake, the lights and the engine
	q.enter_seat(c, c.seat_nodes["driver"], "driver")
	await pt.wait(0.2)
	var was := [c.parking_brake, c.headlights_on, c.engine_on, q.map_open]
	await _pad_tap(JOY_BUTTON_DPAD_RIGHT)
	await _pad_tap(JOY_BUTTON_DPAD_DOWN)
	await _pad_tap(JOY_BUTTON_DPAD_LEFT)
	await _pad_tap(JOY_BUTTON_DPAD_UP)
	pt.check(q.phone_open and [c.parking_brake, c.headlights_on, c.engine_on, q.map_open] == was, "pad, driving seat: the D-pad only moves the mark")
	await _pad_tap(JOY_BUTTON_B)
	await pt.wait(0.1)
	pt.check(not q.phone_open and c.parking_brake == was[0], "pad, driving seat: B puts it away, the handbrake stays")
	await _pad_tap(JOY_BUTTON_B)
	pt.check(c.parking_brake != was[0], "pad, driving seat: the next B is the handbrake again")
	c.set_parking_brake(true)
	q.force_exit = true
	await pt.physics_frames(3)


func _prank(p: PlayerRig, q: PlayerRig) -> void:
	var c := pt.camper()
	var locks := _locks()
	p.enter_seat(c, c.seat_nodes["driver"], "driver")
	q.enter_seat(c, c.seat_nodes["passenger"], "passenger")
	await pt.wait(0.3)
	var b0 := locks.blinks
	for k: Key in [KEY_P, KEY_DOWN, KEY_ENTER, KEY_DOWN, KEY_ENTER]:
		await _tap(k)
	pt.check(p.phone_mode == "van" and locks.locked["passenger"] and not locks.locked["driver"], "P1 locks the passenger's door by arrows and Enter")
	await pt.wait(0.6)
	await pt.shot("l10_phone_van")
	pt.check(locks.blinks == b0 and locks.rattles == 0 and q.thought_t <= 0.0, "no lamp winks, nothing tells the passenger")
	await _tap(KEY_P)
	await _pad_tap(JOY_BUTTON_Y)
	pt.check(q.seat != null and locks.rattles == 1 and q.thought.contains("locked") and q.thought_t > 0.0, "the passenger pulls the handle: it rattles, they stay in ('%s')" % q.thought)
	await pt.shot("l10_locked_in")
	q._press_cab("get_out")
	pt.check(q.seat != null and locks.rattles == 2, "the Get out button does not open it either")
	c.push_out(q, p)
	pt.check(q.seat != null, "nor does a shove from the driver")
	# their own phone lets them out
	for b: JoyButton in [JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_A, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_A]:
		await _pad_tap(b)
	await pt.wait(0.7)
	pt.check(not locks.locked["passenger"] and locks.blinks > b0, "their own phone unlocks it, the lamps wink (%d)" % (locks.blinks - b0))
	await _pad_tap(JOY_BUTTON_B)
	await _pad_tap(JOY_BUTTON_B)
	await _pad_tap(JOY_BUTTON_Y)
	pt.check(q.seat == null, "and out they go")
	# locked out: every pull rattles, nothing opens it but the phone
	locks.set_lock("passenger", true)
	q.thought_t = 0.0
	await pt.place_player(q, c.global_transform * Vector3(3.0, 0.3, -1.8), 0.0)
	await pt.look_at_point(q, c.global_transform * Vector3(1.2, 1.4, -1.8))
	await pt.physics_frames(3)
	pt.check(q.prompt_text.contains("Sit in"), "outside nothing shows that it is locked ('%s')" % q.prompt_text)
	for i in 6:
		await _pad_tap(JOY_BUTTON_Y)
	pt.check(q.seat == null and locks.locked["passenger"] and q.prompt_text.contains("locked") and q.thought_t <= 0.0, "six pulls from outside do not open it ('%s')" % q.prompt_text)
	await pt.shot("l10_locked_out")
	# locked in: a forced exit is never stopped, saved and loaded, five pulls pop the button
	locks.set_lock("driver", true)
	var kept: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.collect(pt.boot)))["camper"]["door_locks"]
	pt.check(kept == {"driver": true, "passenger": true}, "the locks are in the save (%s)" % kept)
	for i in 4:
		await _tap(KEY_E)
	await pt.shot("l10_four_pulls")
	pt.check(p.seat != null and locks.locked["driver"], "four pulls: still shut in")
	await _tap(KEY_E)
	pt.check(p.seat != null and not locks.locked["driver"], "the fifth pops the button up")
	await _tap(KEY_E)
	pt.check(p.seat == null, "and the next pull opens the door")
	p.enter_seat(c, c.seat_nodes["driver"], "driver")
	locks.set_lock("driver", true)
	p.force_exit = true
	await pt.physics_frames(3)
	pt.check(p.seat == null and locks.locked["driver"], "a forced exit goes through a locked door")
