extends RefCounted
## The 3D picture has the window's real pixels, whatever its size (the user, 2026-12-25: "Make it sharp"), and the words
## and marks inside each view stay as large as they were.


func run(pt: PlayTest) -> void:
	var b := pt.boot
	var was: int = b.layout
	var win := DisplayServer.window_get_size()
	# at 1600x900 a blown-up picture and a sharp one are the same: the test makes its own window larger, and smaller
	for px in [Vector2i(2560, 1440), Vector2i(1280, 720)]:
		DisplayServer.window_set_size(px)
		await pt.wait(0.5)
		var big: float = pt.get_tree().root.get_final_transform().get_scale().x
		pt.check(big > 1.05 if px.x > 1600 else big < 0.95, "window %s: not at the size where nothing can be told (x%.2f)" % [DisplayServer.window_get_size(), big])
		await _views(pt, b, px.x)
	# the title gives its picture memory back in the game, and has the whole picture again when it returns
	DisplayServer.window_set_size(Vector2i(2560, 1440))
	await pt.wait(0.5)
	for turn in 2:
		b.show_title()
		await pt.wait(0.3)
		var t: SharpView = b.title_view
		var tk: float = pt.get_tree().root.get_final_transform().get_scale().x
		pt.check((Vector2(t.view.size) - t.size * tk).length() < 2.0, "title %d: has the window's real pixels (%s)" % [turn + 1, t.view.size])
		b._in_game()
		await pt.wait(0.3)
		pt.check(t.view.size == Vector2i(2, 2) and t.view.render_target_update_mode == SubViewport.UPDATE_DISABLED, "title %d: gives its memory back in the game" % (turn + 1))
	DisplayServer.window_set_size(win)
	b._set_layout(was)
	await pt.wait(0.3)


func _views(pt: PlayTest, b: Boot, w: int) -> void:
	for l in [Boot.Layout.SOLO, Boot.Layout.SIDE_BY_SIDE, Boot.Layout.STACKED]:
		b._set_layout(l)
		await pt.wait(0.3)
		var k: float = pt.get_tree().root.get_final_transform().get_scale().x
		for i in 2:
			var v: SharpView = b.views[i]
			var sv: SubViewport = b.viewports[i]
			if not v.is_visible_in_tree():
				pt.check(sv.render_target_update_mode == SubViewport.UPDATE_DISABLED, "layout %d: the hidden view %d is not drawn" % [l, i + 1])
				continue
			pt.log_line("layout %d view %d: %s on the page, %s drawn, window %s, x%.2f" % [l, i + 1, v.size, sv.size, DisplayServer.window_get_size(), k])
			pt.check((Vector2(sv.size) - v.size * k).length() < 2.0, "layout %d: view %d has the window's real pixels" % [l, i + 1])
			pt.check((sv.get_visible_rect().size - v.size).length() < 2.0, "layout %d: the words in view %d keep their size" % [l, i + 1])
			# the marks on the glass: the aiming dot is in the middle and the hints at the edge, not in a corner
			# (2026-12-25: every number above was right while the whole HUD sat in the upper left)
			var hud: PlayerHUD = b.huds[i]
			pt.log_line("layout %d view %d: HUD %s, dot at %s" % [l, i + 1, hud.size, hud._crosshair.get_global_rect().position])
			pt.check((hud.size - v.size).length() < 2.0, "layout %d: the HUD fills view %d" % [l, i + 1])
			pt.check((hud._crosshair.get_global_rect().position - v.size * 0.5).length() < 2.0, "layout %d: the aiming dot is in the middle of view %d" % [l, i + 1])
			var cam: Camera3D = b.players[i].cam
			var mid := cam.unproject_position(cam.global_position - cam.global_basis.z * 5.0)
			pt.check((mid - v.size * 0.5).length() < 2.0, "layout %d: marks in view %d sit where the thing is" % [l, i + 1])
		await pt.shot("sharp_%d_%d" % [w, l])
