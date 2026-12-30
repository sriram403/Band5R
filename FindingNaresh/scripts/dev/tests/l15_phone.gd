extends RefCounted
## List 15, 1 to 3: at the very start only the tarp; then the phone's line comes and stays. The phone's list of chats, one
## person each, read one by one. The wheel brace and the jack go to their places at the van's back, which show themselves.

var pt: PlayTest
var c: Camper
var p: PlayerRig
var st: Story


func _hud(q: PlayerRig) -> PlayerHUD:
	return pt.boot.huds.filter(func(h: PlayerHUD) -> bool: return h.player == q)[0]


func _row(part: String) -> Variant:
	for r: Array in _hud(p).checklist.rows:
		if String(r[0]).contains(part):
			return r
	return null


func _tap(k: Key) -> void:
	await pt.tap(k)
	await pt.get_tree().process_frame
	await pt.wait(0.3)


func _pad(b: JoyButton) -> void:
	await pt.pad_tap(b)
	await pt.get_tree().process_frame
	await pt.wait(0.3)


func _footer(q: PlayerRig) -> String:
	return _hud(q).phone_panel._footer.text.replace("\u00a0", " ").replace("\u2011", "-")


func _look(at: Vector3) -> String:
	for k in 2:
		await pt.look_at_point(p, at)
		await pt.wait(0.25)
	return p.prompt_text


func run(t: PlayTest) -> void:
	pt = t
	c = pt.camper()
	p = pt.p1()
	st = pt.boot.story
	pt.plain_e = true
	await pt.until(func() -> bool: return int(st.flags.get("home_start", 0)) == 2, 12.0)
	await pt.wait(0.5)
	await _start()
	await _chats()
	await _saves()
	await _pad_and_flat()
	await _tools()
	pt.plain_e = false


func _start() -> void:
	var badge: Label = _hud(p).phone_panel._badge
	pt.check(_hud(p).checklist.rows.size() == 1 and _row("tarp") != null and not badge.visible, "P1 at the start: only the tarp, no phone line ('%s' %s)" % [badge.text, badge.visible])
	pt.check(_hud(pt.p2()).phone_panel._badge.visible, "P2 has the phone line from the start")
	await pt.shot("l15_phone_0_start")
	var tent := pt.boot.world.get_node("Homestead/VanTent") as Node3D
	var at := tent.to_global(Vector3(-1.7, 0, 6.0))
	at.y = Landscape.ground(at.x, at.z) + 0.1
	await pt.place_player(p, at, 0.0)
	await _look(c._body_root.global_transform * Vector3(1.2, 1.2, -3.9))
	pt.key(KEY_T, true)
	await pt.wait(2.6)
	pt.key(KEY_T, false)
	await pt.wait(0.5)
	pt.check(not c.attack.tarped and badge.visible and _row("Read the message") != null, "the tarp off: the phone line comes with its row ('%s')" % badge.text)
	c.attack.set_tarp(true)
	await pt.wait(0.4)
	pt.check(badge.visible, "the tarp on again: the phone line stays")
	c.attack.set_tarp(false)
	await pt.wait(6.0)
	pt.log_line("row: '%s'" % _row("Read the message")[0])
	await pt.shot("l15_phone_1_list")


func _chats() -> void:
	await _tap(KEY_UP)
	pt.check(p.phone_open and p.phone_mode == "chats" and p.phone_contact == "P2", "unread texts: it opens on the list, the newest marked (%s, %s)" % [p.phone_mode, p.phone_contact])
	var rows := PhonePanel.chat_rows(st, 0)
	pt.check(rows.map(func(r: Array) -> Array: return [r[0], r[3]]) == [["P2", 1], ["Naresh's mother", 1]] and st.phone_unread(0) == 2, "one row each, newest on top, one unread each")
	pt.check(_footer(p) == "[Up / Down] Choose · [Right] Open · [Left] Back", "list: '%s'" % _footer(p))
	await pt.shot("l15_phone_2_chats")
	await _tap(KEY_DOWN)
	pt.check(p.phone_contact == "Naresh's mother" and st.phone_unread(0) == 2, "Down chooses the mother, nothing is read by that")
	await _tap(KEY_RIGHT)
	pt.check(p.phone_mode == "messages" and p.phone_contact == "Naresh's mother", "Right opens her chat")
	pt.check(PhonePanel.unseen(st, 0, "Naresh's mother") == 0 and PhonePanel.unseen(st, 0, "P2") == 1 and st.opening_steps[0] == 0, "only hers is read")
	await pt.shot("l15_phone_3_chat")
	await _tap(KEY_LEFT)
	pt.check(p.phone_mode == "chats" and p.phone_contact == "Naresh's mother", "Left: the list again, the mark on her")
	await pt.shot("l15_phone_4_one_read")
	await _tap(KEY_LEFT)
	pt.check(p.phone_mode == "home", "Left: home")
	await _tap(KEY_LEFT)
	await pt.wait(0.4)
	var r: Array = _row("Read the message")
	pt.check(not p.phone_open and not r[1] and String(r[0]).ends_with("from P2"), "put away: the row says who is left ('%s')" % r[0])


func _saves() -> void:
	var kept: Dictionary = JSON.parse_string(JSON.stringify(st.to_dict()))
	st.from_dict(kept)
	pt.check(st.phone_unread(0) == 1 and PhonePanel.unseen(st, 0, "P2") == 1, "saved and loaded: P2's is still the unread one")
	var old: Dictionary = kept.duplicate(true)
	for m: Dictionary in old["phone_threads"][0]:
		for k: String in ["seen", "n", "at"]:
			m.erase(k)
	old["phone_seen"] = [2, 0]
	st.from_dict(old)
	pt.check(st.phone_unread(0) == 0, "a save from before chats knew it: two seen are two read")
	st.from_dict(kept)
	await _tap(KEY_UP)
	await _tap(KEY_RIGHT)
	pt.check(p.phone_contact == "P2" and st.phone_unread(0) == 0, "P2's chat opened: all read")
	await _tap(KEY_UP if not p.phone_older else KEY_LEFT)
	p.set_phone_open(false)
	await pt.wait(0.5)
	pt.check(_row("Read the message")[1] and st.opening_steps[0] >= 1, "the row is ticked")
	st._send_phone(0, "P2", "Found the torch batteries. I'll get the can ready.")
	await pt.wait(0.5)
	pt.check(_row("Read the message")[1] and _hud(p).phone_panel._badge.text.contains("1 new"), "a later text: the phone line says so, the tick stays")


func _pad_and_flat() -> void:
	var q := pt.p2()
	pt.boot._on_joy_changed(0, true)
	pt.boot._set_layout(Boot.Layout.STACKED)
	await pt.wait(0.4)
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	pt.check(q.phone_mode == "chats" and q.phone_contact == "P1", "pad: D-Right takes it out on the list (%s, %s)" % [q.phone_mode, q.phone_contact])
	await pt.shot("l15_phone_5_flat")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_A)
	pt.check(q.phone_mode == "messages" and q.phone_contact == "Naresh's mother" and st.phone_unread(1) == 1, "pad: down and A open the mother's, P1's stays unread")
	await pt.shot("l15_phone_6_flat_chat")
	await _pad(JOY_BUTTON_B)
	pt.check(q.phone_mode == "chats", "pad: B goes back to the list")
	await _pad(JOY_BUTTON_DPAD_UP)
	await _pad(JOY_BUTTON_A)
	pt.check(q.phone_contact == "P1" and st.phone_unread(1) == 0 and st.opening_steps[1] >= 1, "pad: up and A open P1's, all read")
	await _pad(JOY_BUTTON_B)
	await _pad(JOY_BUTTON_B)
	pt.check(q.phone_mode == "home", "pad: B, B: home")
	await _pad(JOY_BUTTON_B)
	pt.check(not q.phone_open, "pad: B puts it away")
	pt.boot._set_layout(Boot.Layout.SIDE_BY_SIDE)
	await pt.wait(0.3)


## Into the hands as in the game; the thing is brought to the player first, it would hang behind the bench otherwise.
func _into_hands(it: Carryable) -> void:
	if p.held != null:
		p.drop_held()
	it.global_position = p.global_position + Vector3.UP * 1.1 - p.global_basis.z * 0.7
	p.pick_up(it)
	await pt.wait(0.3)


func _hang(it: Carryable, kind: String, says: String) -> void:
	var slot := VanStore.slot(c, kind)
	var ghost := slot.get_node("Outline") as Node3D
	pt.check(not ghost.visible, "%s: nobody carries it, no outline" % kind)
	await pt.place_player(p, c._body_root.global_transform * Vector3(-0.5, 0.2, 5.6), 0.0)
	await _into_hands(it)
	await _look(slot.global_position)
	pt.check(p.held == it and ghost.visible, "%s in the hands behind the van: its place shows" % kind)
	await pt.shot("l15_phone_%s_a_shut" % kind)
	pt.check(not _row(says)[1], "'%s' is on the list, not done" % says)
	await pt.place_player(p, c._body_root.global_transform * Vector3(-0.45, 0.2, 4.45), 0.0)
	var door := await _look(c._body_root.global_transform * Vector3(-0.5, 1.45, 2.99))
	if not c.back_doors.open:
		await pt.tap(KEY_E)
		await pt.wait(1.2)
		pt.check(c.back_doors.open, "E opens the back doors with it in the hands ('%s')" % door)
	var word := await _look(slot.global_position + slot.global_basis * (Vector3(0.12, 0.16, 0) if kind == "wheel_brace" else Vector3(0, 0.06, 0)))
	await pt.shot("l15_phone_%s_b_open" % kind)
	await pt.tap(KEY_E)
	await pt.wait(0.6)
	pt.check(it.stowed_in == slot and _row(says)[1] and not ghost.visible, "E hangs it up ('%s'), '%s' is ticked, the outline is gone" % [word, says])


func _tools() -> void:
	var ty: Variant = c.tyre
	var names: Array = _hud(p).checklist.rows.map(func(r: Array) -> String: return r[0])
	var at := func(part: String) -> int: return names.find_custom(func(n: String) -> bool: return n.contains(part))
	pt.check(at.call("nuts") >= 0 and at.call("nuts") + 1 == at.call("wheel brace") and at.call("wheel brace") < at.call("Hang the jack"), "after the nuts the brace, then the jack: %s" % [names])
	await _into_hands(ty.brace)
	pt.check(p.held == ty.brace, "the brace in the hands")
	pt.check(not (VanStore.slot(c, "wheel_brace").get_node("Outline") as Node3D).visible, "the nuts not done: the brace's place keeps quiet")
	p.drop_held()
	var wheel := pt.boot.world.find_child("HomeWheel", true, false) as Carryable
	await _into_hands(wheel)
	ty.fit_wheel(p, wheel)
	for k in 5:
		ty.nuts[k] = 0.0
	ty._changed()
	await pt.wait(0.3)
	await _hang(ty.brace, "wheel_brace", "Hang the wheel brace")
	ty.crank(-1.0, 10.0)
	ty._changed()
	await pt.wait(1.0)
	c.back_doors.set_open(false)
	await pt.wait(1.0)
	ty.jack.unstow()
	await _hang(ty.jack, "jack", "Hang the jack")
