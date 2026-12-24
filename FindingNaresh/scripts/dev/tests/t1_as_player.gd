extends RefCounted
## A gym started the way the user starts it, not the way tests do (2026-12-25: the title's menu ran on unseen behind
## the traffic yard, W went up to Quit and E chose it). Any GYM.


func run(pt: PlayTest) -> void:
	Boot.as_player = true
	var was := pt.boot.get_instance_id()
	pt.reparent(pt.get_tree().root)              # this test outlives the scene
	pt.get_tree().reload_current_scene()
	for i in 3600:
		await pt.get_tree().process_frame
		var sc := pt.get_tree().current_scene
		if sc is Boot and sc.get_instance_id() != was and (sc as Boot).players.size() == 2 and (sc as Boot).started:
			break
	pt.boot = pt.get_tree().current_scene as Boot
	for i in 120:
		await pt.get_tree().process_frame
	var b := pt.boot
	pt.check(b.gym != "" and b.menu == "", "no menu listens behind the map: '%s'" % b.menu)
	if b.menu == "":
		var sel: int = b.menu_sel
		await pt.tap(KEY_W)
		await pt.tap(KEY_E)
		await pt.wait(0.5)
		pt.check(b.menu_sel == sel and pt.get_tree().current_scene == b, "W and E are the player's own, the game runs on")
		await pt.tap(KEY_ESCAPE)
		pt.check(b.menu == "pause", "Esc opens the pause menu")
		await pt.tap(KEY_ESCAPE)
		pt.check(b.menu == "" and not b.paused, "and closes it")
	Boot.as_player = false
	pt.get_tree().auto_accept_quit = true
	pt.reparent(b)
