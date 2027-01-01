extends RefCounted
## List 14, no. 21 and 23: the checklist of the opening. P1: only the tarp, then the van's jobs, each ticked by what stands
## in the world, in any order, and unticked when it is undone. P2: only the phone, then the house.

var pt: PlayTest


func _hud(p: PlayerRig) -> PlayerHUD:
	return pt.boot.huds.filter(func(h: PlayerHUD) -> bool: return h.player == p)[0]


func _row(list: Control, part: String) -> Variant:
	for r: Array in list.rows:
		if String(r[0]).contains(part):
			return r[1]
	return null


func _says(list: Control) -> String:
	return "; ".join(list.rows.map(func(r: Array) -> String: return ("[x] " if r[1] else "[ ] ") + r[0]))


func run(t: PlayTest) -> void:
	pt = t
	var b := pt.boot
	var c := pt.camper()
	var ty: Variant = c.tyre
	var st: Story = b.story
	var dmg := c.get_node("VanDamage")
	await pt.until(func() -> bool: return int(st.flags.get("home_start", 0)) == 2, 12.0)
	await pt.wait(0.5)
	var one: Control = _hud(pt.p1()).checklist
	var two: Control = _hud(pt.p2()).checklist
	pt.check(one.rows.size() == 1 and one.rows[0][0].contains("tarp") and one.visible, "P1 first: only the tarp (%s)" % _says(one))
	pt.check(two.rows.size() == 1 and two.rows[0][0].contains("phone") and two.visible, "P2 first: only the phone (%s)" % _says(two))
	await pt.shot("l14_guide_0_first")
	# the cover off: the list; nothing on it is done but what is
	c.attack.set_tarp(false)
	await pt.wait(0.6)
	pt.log_line("P1: " + _says(one))
	pt.check(one.rows.size() > 6 and not one.rows.any(func(r: Array) -> bool: return r[1]), "the tarp off: P1's list, nothing ticked yet")
	# any order: the coolant and the tape before the wheel
	c.coolant = 1.0
	await pt.wait(0.4)
	pt.check(_row(one, "coolant") == true and _row(one, "front wheel") == false, "coolant first: only that one is ticked")
	var tape := b.world.get_node("HomeTape") as Carryable
	tape.grab(pt.p1())
	await pt.wait(0.4)
	pt.check(_row(one, "Take the tape") == true and _row(one, "hose") == false, "the tape in the hand is ticked, the hose not yet")
	await pt.shot("l14_guide_1_list")
	pt.p1().drop_held()
	dmg.call("repair_all")
	await pt.wait(0.4)
	pt.check(_row(one, "hose") == true, "hose whole: ticked")
	# the wheel, the nuts, the jack
	var wheel := b.world.find_child("HomeWheel", true, false) as Carryable
	wheel.grab(pt.p1())
	ty.fit_wheel(pt.p1(), wheel)
	await pt.wait(0.4)
	pt.check(_row(one, "front wheel") == true and _row(one, "nuts") == false and _row(one, "Let the van down") == false, "wheel on, nuts loose, still up (%s)" % _says(one))
	for k in 5:
		ty.nuts[k] = 0.0
	ty._changed()
	await pt.wait(0.4)
	pt.check(_row(one, "nuts") == true, "five nuts tight: ticked")
	ty.nuts[2] = 1.0
	await pt.wait(0.4)
	pt.check(_row(one, "nuts") == false, "one loosened again: the tick goes")
	ty.nuts[2] = 0.0
	ty.crank(-1.0, 10.0)
	ty._changed()
	await pt.wait(0.6)
	pt.check(_row(one, "Let the van down") == true, "cranked down: ticked (raised %.2f)" % ty.raised)
	pt.check(_row(one, "Hang the jack") == false, "the jack is not hung up yet")
	ty.tools_home()
	await pt.wait(0.4)
	pt.check(_row(one, "Hang the jack") == true, "the jack on the van: ticked")
	var can := b.world.find_child("FuelCan_home_can", true, false) as FuelCan
	pt.check(_row(one, "petrol") == false, "petrol still in the can")
	can.litres = 0.0
	await pt.wait(0.4)
	pt.check(_row(one, "petrol") == true, "the can is empty: ticked")
	# P2 opens the phone with the key
	await pt._p2_on_keyboard()
	b.kbm_owner = 1
	b._apply_kbm_owner()
	await pt.tap(KEY_UP, 0.2)
	await pt.wait(0.6)
	for k: Key in [KEY_ENTER, KEY_LEFT, KEY_DOWN, KEY_ENTER]:      # List 15: a list of chats, each read on its own
		await pt.tap(k, 0.2)
		await pt.wait(0.6)
	pt.check(pt.p2().phone_open and st.phone_unread(1) == 0, "P2 reads the message with the keys")
	pt.check(not two.visible, "the phone up: the list is out of its way")
	pt.p2().phone_open = false
	await pt.wait(0.8)
	pt.log_line("P2: " + _says(two))
	pt.check(two.rows.size() == 6 and two.visible and _row(two, "batteries") == false, "read: P2's list appears")
	b.map_state.holder = 1
	await pt.wait(0.4)
	pt.check(_row(two, "map") == true and _row(two, "red can") == false, "the map taken: ticked, before the rest")
	await pt.shot("l14_guide_2_p2")
	# away from home it is over
	c.global_position += Vector3(80, 0, 0)
	await pt.wait(0.4)
	pt.check(one.rows.is_empty(), "P1 on the way: the list is gone")
