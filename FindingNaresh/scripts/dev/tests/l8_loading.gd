extends RefCounted

## The loading page lives while the world is built: many pictures, no long still stretch, the bar only goes up on
## real steps, keys pressed meanwhile pick nothing. The old way (one go) is run too: the same checks must see it freeze.

const START := preload("res://scripts/core/Start.gd")


func _load(pt: PlayTest, frozen: bool) -> Dictionary:
	Boot.planted_frozen = frozen
	Boot.as_player = true
	Boot._opened = false
	var was := pt.boot
	Boot.load_log = {}
	pt.get_tree().change_scene_to_file("res://scenes/Start.tscn")
	var r := {"turns": 0, "bars": [], "shots": 0, "pressed": 0}
	var t0 := Time.get_ticks_msec()
	var turned := -1.0
	while Time.get_ticks_msec() - t0 < 60000:
		await RenderingServer.frame_post_draw
		var sc := pt.get_tree().current_scene
		if sc is Boot and sc != was and sc.is_node_ready() and int(Boot.load_log.get("ms", 0)) > 0:
			break
		var page := pt.get_tree().root.get_node_or_null(START.STAYS + "/StartPage")
		if page == null or not sc is Boot or sc == was:
			continue
		var wheel := page.get_node("Mark/Wheel") as Node2D
		if wheel.rotation != turned:
			r["turns"] += 1
		turned = wheel.rotation
		r["bars"].append((page.get_node("Mark/Bar") as Node2D).scale.x)
		if r["turns"] == 20 or r["turns"] == 100:
			pt.get_tree().root.get_texture().get_image().save_png(pt.shots_dir + "/test_l8_loading_%d.png" % r["turns"])
			for k in [KEY_ENTER, KEY_W, KEY_ESCAPE]:
				for down in [true, false]:
					var e := InputEventKey.new()
					e.keycode = k
					e.physical_keycode = k
					e.pressed = down
					Input.parse_input_event(e)
			r["pressed"] += 1
	r["log"] = Boot.load_log.duplicate()
	pt.boot = pt.get_tree().current_scene
	Boot.as_player = false
	Boot.planted_frozen = false
	return r


func run(pt: PlayTest) -> void:
	pt.log_line("first load of this run: %s" % Boot.load_log)
	pt.reparent(pt.get_tree().root)
	var old := await _load(pt, true)
	pt.log_line("old way: %s" % old["log"])
	await pt.get_tree().create_timer(1.0).timeout
	var now := await _load(pt, false)
	pt.log_line("new way: %s, %d turns" % [now["log"], now["turns"]])
	pt.check(old["log"]["gap"] > 1000, "the old way stood still (%d ms)" % old["log"]["gap"])
	pt.check(now["log"]["gap"] < 250, "longest still stretch now %d ms" % now["log"]["gap"])
	pt.check(now["turns"] > 60, "the wheel turned in %d pictures" % now["turns"])
	pt.check(now["log"]["ms"] < old["log"]["ms"] * 1.1, "whole build %d ms, old way %d ms" % [now["log"]["ms"], old["log"]["ms"]])
	var up := true
	for i in range(1, now["bars"].size()):
		up = up and now["bars"][i] >= now["bars"][i - 1]
	pt.check(up and now["log"]["steps"].size() >= 8, "the bar only goes up, over %d real steps" % now["log"]["steps"].size())
	pt.check(now["pressed"] > 0 and pt.boot.menu == "title" and not pt.boot.started and pt.boot._curtain != null,
		"keys pressed while loading picked nothing (%d times, menu '%s')" % [now["pressed"], pt.boot.menu])
	await pt.get_tree().create_timer(3.5).timeout
	pt.get_tree().root.get_texture().get_image().save_png(pt.shots_dir + "/test_l8_loading_title.png")
	pt.check(pt.boot._start_page() == null and pt.boot.overlay.visible, "the page is gone, the title is there")
	pt.boot._in_game()
