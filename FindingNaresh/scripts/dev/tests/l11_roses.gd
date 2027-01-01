extends RefCounted
## Roses only for saving (the user, 2026-12-24): no free save in the pause menu, the journal takes a rose, leaving
## writes a bookmark, Continue on the title goes on from it, a new game asks first. Real keys, two real loads.


func _pick(pt: PlayTest, what: String) -> void:
	var b := pt.boot
	var to: int = b._menu_items().find(what)
	pt.check(to >= 0, "the %s menu offers '%s': %s" % [b.menu, what, b._menu_items()])
	for i in 12:
		if b.menu_sel == to or to < 0:
			break
		await pt.tap(KEY_DOWN)
	await pt.tap(KEY_ENTER)


## Until the scene that comes after a load stands and (`playing`) has been entered.
func _next_scene(pt: PlayTest, was: int, playing: bool) -> void:
	for i in 3600:
		await pt.get_tree().process_frame
		var sc := pt.get_tree().current_scene
		if sc is Boot and sc.get_instance_id() != was and (sc as Boot).builder != null and (sc as Boot).players.size() == 2 \
				and ((sc as Boot).started if playing else (sc as Boot).menu == "title"):
			pt.boot = sc
			for k in 60:
				await pt.get_tree().process_frame
			return
	pt.check(false, "the game came back after the load")


func run(pt: PlayTest) -> void:
	await pt.fresh_hands()
	Boot.with_continue = true                    # off in the game since 2027-01-01 (Boot.CONTINUE); it must still work
	var mark := ProjectSettings.globalize_path(SaveGame.path(SaveGame.BOOKMARK))
	DirAccess.remove_absolute(mark)
	for i in SaveGame.SLOTS:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path(i)))
	var boot := pt.boot
	pt.check(not "Continue" in _title_items(boot), "no bookmark: the title has no Continue")
	var st: Story = boot.story
	st.fragments = 5
	st.collected = ["dock", "tent", "loft", "silo", "p2_garage"]
	st.roses_spent = 0
	for f in pt.get_tree().get_nodes_in_group("memory_fragment"):
		if f.fragment_id in st.collected:
			f.queue_free()
	await pt.van_to(boot.builder.poi["j2"])
	var c := pt.camper()
	c.set_parking_brake(true)
	c.fuel = 21.5
	await pt.place_player(pt.p2(), boot.builder.poi["j2"] + Vector3(7, 1, 7), 0.6)
	await pt.seat_p1_driver()
	await pt.wait(1.5)

	# the journal: a practice map or an online game takes no rose for nothing
	boot.gym = "x"
	await pt.tap(KEY_J)
	await pt.tap(KEY_ENTER)
	pt.check(pt.p1().journal_note.contains("practice map") and st.roses() == 1, "where nothing can be saved the journal keeps your rose")
	boot.gym = ""
	await pt.tap(KEY_J)
	# with a rose: Enter, Enter
	await pt.tap(KEY_J)
	await pt.tap(KEY_ENTER)
	await pt.tap(KEY_ENTER)
	await pt.wait(0.2)
	pt.check(SaveGame.exists(0) and st.roses() == 0 and st.petals() == 2, "one rose writes one entry, the two loose petals stay")
	var entry := FileAccess.get_file_as_string(SaveGame.path(0))

	# go on a little, then leave by the pause menu
	c.fuel = 17.25
	st.fragments = 6
	st.collected.append("wreck")
	await pt.tap(KEY_ESCAPE)                     # the first one puts the message away
	if boot.menu != "pause":
		await pt.tap(KEY_ESCAPE)
	await pt.wait(0.3)
	pt.check(boot.menu == "pause" and not "Save game" in boot._menu_items(), "no free save in the pause menu")
	pt.check(boot.overlay._saving().contains("1 save left, 3 more petals"), "it says what you have: %s" % boot.overlay._saving())
	await pt.shot("l11_pause")
	var van := c.global_position
	var feet := pt.p2().global_position
	Boot.as_player = true
	pt.reparent(pt.get_tree().root)              # this test outlives the scene
	var old := boot.get_instance_id()
	await _pick(pt, "Main menu")
	pt.check(FileAccess.file_exists(mark), "leaving wrote the bookmark, and asked nothing")
	await _next_scene(pt, old, false)
	boot = pt.boot
	pt.check(boot._menu_items()[0] == "Continue" and boot.menu_sel == 0, "the title starts on Continue")
	for i in 240:
		await pt.get_tree().process_frame
	await pt.shot("l11_title")
	await _pick(pt, "New game")
	pt.check(boot.menu == "fresh_confirm" and not boot.started, "a new game asks before it leaves the other behind")
	await pt.shot("l11_fresh")
	for l in boot.overlay._page.get_children():
		if l is Label and l.autowrap_mode != TextServer.AUTOWRAP_OFF:
			pt.check(l.position.x + l.size.x <= boot.overlay._panel.size.x, "the note stays on the panel: %d of %d" % [l.position.x + l.size.x, boot.overlay._panel.size.x])
	await pt.tap(KEY_ENTER)
	pt.check(boot.menu == "title" and boot._menu_items()[boot.menu_sel] == "New game", "Back is the first answer")
	old = boot.get_instance_id()
	await _pick(pt, "Continue")
	await _next_scene(pt, old, true)
	boot = pt.boot
	st = boot.story
	c = boot.camper
	pt.check(c.global_position.distance_to(van) < 0.5 and absf(c.fuel - 17.25) < 0.3, "Continue: the van where you left it (%.2f m, %.2f l)" % [c.global_position.distance_to(van), c.fuel])
	pt.check(pt.p2().global_position.distance_to(feet) < 0.8 and pt.p1().seat_role == "driver", "Continue: both players where they were")
	pt.check(st.fragments == 6 and st.roses() == 1, "Continue: the petals and the rose picked up after the entry are there")
	var back := pt.get_tree().get_nodes_in_group("memory_fragment").filter(func(f): return f.fragment_id in st.collected and not f.is_queued_for_deletion())
	pt.check(back.is_empty(), "no petal lies there a second time (%d)" % back.size())
	pt.check(FileAccess.get_file_as_string(SaveGame.path(0)) == entry, "the journal's entry is untouched")
	# leave again somewhere else: the bookmark is the new place, the old one is gone
	c.fuel = 3.5
	pt.check(boot.bookmark() and absf(float(SaveGame.read(SaveGame.BOOKMARK)["camper"]["fuel"]) - 3.5) < 0.3, "leaving again writes over it")
	# the window's cross, as Windows sends it
	pt.check(not pt.get_tree().auto_accept_quit, "the window's cross waits for the bookmark too")
	DirAccess.remove_absolute(mark)
	var closed := [0]
	boot.on_closed = func() -> void: closed[0] += 1 if FileAccess.file_exists(mark) else 100
	c.fuel = 11.0
	pt.get_tree().root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	pt.check(closed[0] == 1 and absf(float(SaveGame.read(SaveGame.BOOKMARK).get("camper", {}).get("fuel", 0.0)) - 11.0) < 0.3,
		"the cross writes the bookmark first, then closes (%d)" % closed[0])
	pt.get_tree().auto_accept_quit = true
	Boot.as_player = false
	Boot.with_continue = Boot.CONTINUE
	DirAccess.remove_absolute(mark)
	pt.reparent(boot)


func _title_items(b: Boot) -> Array:
	var was := b.menu
	b.menu = "title"
	var out := b._menu_items()
	b.menu = was
	return out
