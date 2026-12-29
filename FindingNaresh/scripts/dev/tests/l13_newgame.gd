extends RefCounted
## New game the way a player starts it (the user, Dec 29: "the cam is not moving"): title, New game, who plays, the view
## glides into the player's eyes, then the mouse turns it and W walks. Tests start in the game and never came this way.


func run(pt: PlayTest) -> void:
	Boot.as_player = true
	Boot.sides_in_tests = true                   # the page "Who plays with what" too
	var was := pt.boot.get_instance_id()
	pt.boot.builder.keep_scenery()
	pt.reparent(pt.get_tree().root)              # this test outlives the scene
	pt.get_tree().reload_current_scene()
	for i in 7200:
		await pt.get_tree().process_frame
		var sc := pt.get_tree().current_scene
		if sc is Boot and sc.get_instance_id() != was and (sc as Boot).menu == "title" and (sc as Boot)._curtain == null:
			break
	pt.boot = pt.get_tree().current_scene as Boot
	var b := pt.boot
	await pt.wait(0.5)
	pt.check(b.menu == "title", "the title stands: '%s'" % b.menu)
	b.menu_sel = b._menu_items().find("New game")
	await pt.tap(KEY_ENTER)
	await pt.wait(0.4)
	pt.log_line("after New game: menu '%s'" % b.menu)
	for k in 4:
		if b.menu == "":
			break
		await pt.tap(KEY_ENTER)
		await pt.wait(0.6)
	var t := 0.0
	while not b.started and t < 12.0:
		await pt.wait(0.1)
		t += 0.1
	pt.check(b.started and b.menu == "", "in the game after %.1f s (menu '%s', glide %.2f)" % [t, b.menu, b._glide])
	for wait_s: float in [0.3, 3.0, 8.0]:
		await pt.wait(wait_s)
		var p: PlayerRig = b.players[b.kbm_owner]
		var view: Camera3D = b.viewports[b.kbm_owner].get_camera_3d()
		pt.log_line("player %d, devices %s, active %s, paused %s, title %s, mouse mode %d, view is his %s" % [b.kbm_owner + 1, b.devices.map(func(d: InputDevice) -> int: return d.kind),
			b.devices.map(func(d: InputDevice) -> bool: return d.active), pt.get_tree().paused, b.title_view != null and b.title_view.visible, Input.mouse_mode, view == p.cam])
		var yaw := p.yaw
		var look := -view.global_basis.z
		for k in 10:
			pt.mouse(Vector2(40, 0))
			await pt.get_tree().process_frame
		await pt.wait(0.2)
		pt.check(absf(wrapf(p.yaw - yaw, -PI, PI)) > 0.3, "%.1f s on: the mouse turns him (%.2f)" % [wait_s, p.yaw - yaw])
		pt.check(look.angle_to(-view.global_basis.z) > 0.3, "%.1f s on: and the picture with him (%.2f)" % [wait_s, look.angle_to(-view.global_basis.z)])
		var at := p.global_position
		pt.key(KEY_W, true)
		await pt.wait(0.6)
		pt.key(KEY_W, false)
		pt.log_line("W walks him %.2f m" % at.distance_to(p.global_position))
		await pt.shot("l13_newgame_%d" % int(wait_s))
	Boot.as_player = false
	Boot.sides_in_tests = false
	pt.get_tree().auto_accept_quit = true
	pt.reparent(b)
