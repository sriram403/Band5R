extends RefCounted
## The paper map (the user, List 8): opens on your home, dragged by hand, clear places, the partner looks on.


func run(pt: PlayTest) -> void:
	var p := pt.p1()
	var q := pt.p2()
	for who in [p, q]:
		if who.seat != null:
			who.force_exit = true
			await pt.physics_frames(3)
		who.drop_held()
	var b: LevelBuilder = pt.boot.builder
	var ms: MapState = pt.boot.map_state
	var home: Vector3 = b.player_spawns[0].origin
	await pt.place_player(p, home, 0.0)
	await pt.place_player(q, home + p.global_basis * Vector3(0.75, 0, 0.9), 0.0)
	ms.holder = 0
	ms.find_napin()
	ms.stamps.clear()
	for who in [p, q]:
		who.paper_map.homed = false      # the first look is what is checked: a scenario before this one may have had the map open
	var pm := p.paper_map
	await pt.tap(KEY_M)
	await pt.wait(0.6)
	var hp := pm.world_to_map(Vector2(b.poi["homestead"].x, b.poi["homestead"].z))
	pt.check(p.map_open and pm.shown_zoom > 3.0 and pm.paper_rect().has_point(hp), "P1's map opens close on P1's home (%.1fx)" % pm.shown_zoom)
	pt.check(q.paper_map.cursor.distance_to((Vector2(b.poi["p2_home"].x, b.poi["p2_home"].z) - MapState.BOUNDS.position) / MapState.BOUNDS.size) < 0.001,
		"P2's map waits on P2's home")
	await pt.shot("l8_map_open")
	# grab and drag
	var c0 := pm.cursor
	var v0 := pm.view_center
	pt.mouse_button(MOUSE_BUTTON_LEFT, true)
	await pt.physics_frames(3)
	for i in 10:
		pt.mouse(Vector2(-14, 9))
		await pt.get_tree().process_frame
	await pt.wait(0.1)
	pt.check(pm.view_center.distance_to(v0) > 0.02, "left mouse held drags the paper (%.3f)" % pm.view_center.distance_to(v0))
	pt.check(pm.cursor.distance_to(c0) < 0.004, "the point under the cursor stays under it (%.4f)" % pm.cursor.distance_to(c0))
	pt.mouse_button(MOUSE_BUTTON_LEFT, false)
	await pt.wait(0.2)
	pt.check(ms.stamps.is_empty(), "a drag pins nothing")
	pt.mouse_button(MOUSE_BUTTON_LEFT, true)
	await pt.wait(0.07)
	pt.mouse_button(MOUSE_BUTTON_LEFT, false)
	await pt.wait(0.2)
	pt.check(ms.stamps.size() == 1, "a click still pins")
	ms.stamps.clear()
	# out to the whole valley with the wheel, then in on the windmill
	for i in 5:
		pt.mouse_button(MOUSE_BUTTON_WHEEL_DOWN, true)
		await pt.physics_frames(2)
		pt.mouse_button(MOUSE_BUTTON_WHEEL_DOWN, false)
		await pt.physics_frames(4)
	await pt.wait(0.8)
	pt.check(is_equal_approx(pm.shown_zoom, 1.0), "the wheel zooms out to the whole valley")
	await pt.shot("l8_map_out")
	var kept := ms.to_dict()
	for m in ms.landmarks:
		ms.reveal_around(m["pos"], 150.0)
	await pt.wait(0.3)
	var clash := 0
	for i in pm.placed_labels.size():
		for j in i:
			clash += 1 if pm.placed_labels[i].intersects(pm.placed_labels[j]) else 0
	pt.check(pm.placed_labels.size() > 6 and clash == 0, "everything known, zoomed out: %d names, %d on top of another" % [pm.placed_labels.size(), clash])
	await pt.shot("l8_map_all")
	ms.from_dict(kept)
	pm.cursor = (Vector2(b.poi["windmill"].x, b.poi["windmill"].z) - MapState.BOUNDS.position) / MapState.BOUNDS.size
	for i in 5:
		pt.mouse_button(MOUSE_BUTTON_WHEEL_UP, true)
		await pt.physics_frames(2)
		pt.mouse_button(MOUSE_BUTTON_WHEEL_UP, false)
		await pt.physics_frames(4)
	await pt.wait(0.8)
	await pt.shot("l8_map_windmill")
	# P2 looks at the sheet in P1's hands, then at the map itself (P2's own key goes through the rig)
	await pt.look_at_point(q, p.head.global_position + p.global_basis * Vector3(0, -0.40, -0.56))
	await pt.wait(0.5)
	pt.log_line("P2's prompt: '%s'" % q.prompt_text.replace("\n", " / "))
	pt.check(q.prompt_text.contains("Look at the map"), "P2 is offered a look at the map")
	await pt.shot("l8_map_hands")
	await pt.p2_pad()
	pt.pad_button(PAD_MAP, true)
	await pt.wait(0.1)
	pt.pad_button(PAD_MAP, false)
	await pt.wait(0.5)
	pt.check(q.map_open and q.paper_map.looking and p.map_open and ms.holder == 0, "P2 looks at it too, P1 keeps it")
	pt.check(not q.paper_map.place_stamp() and ms.stamps.is_empty(), "looking on, P2 cannot pin")
	await pt.shot("l8_map_both")
	await pt.place_player(q, home + Vector3(0, 0, 9), 0.0)
	await pt.wait(0.3)
	pt.check(not q.map_open and p.map_open, "too far off, P2 sees it no longer")
	await pt.tap(KEY_M)


const PAD_MAP := JOY_BUTTON_DPAD_DOWN
