extends RefCounted
## List 14, 1: where the frame's time goes in P1's yard, on the lane, at both jams and at P2's house. Counts and script
## microseconds, so it tells the truth on a busy PC too (frames per second would not).
## L14_FPS_HIDE=1: also each part of the world hidden in turn (what the draws are).

var pt: PlayTest


func _look(at: Vector3, to: Vector3) -> void:
	at.y = Landscape.ground(at.x, at.z) + 0.3
	await pt.place_player(pt.p1(), at, 0.0)
	await pt.look_at_point(pt.p1(), to)


func _draws(frames := 4) -> Array:
	var d := 0
	for k in frames:
		await pt.get_tree().process_frame
		d += int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	var sh := 0
	for v in pt.boot.viewports:
		sh += RenderingServer.viewport_get_render_info(v.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	return [d / frames, sh]


func _measure(where: String) -> Dictionary:
	await pt.wait(1.2)
	var d: Array = await _draws(8)
	pt._lag_cost = {}
	pt._lag_profile(true)
	await pt.wait(2.0)
	pt._lag_profile(false)
	var rows := []
	var sum := {"physics": 0.0, "frame": 0.0}
	for k: String in pt._lag_cost:
		var v: Array = pt._lag_cost[k]
		if v[2] > 0:
			var us: float = v[0] / v[2]
			sum[k.get_slice(" ", 1)] += us
			rows.append([us, k, v[3], v[1]])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	pt.log_line("FPS %s: %d draws (%d of them shadows), %d objects, scripts %.0f us a tick + %.0f us a frame, %d bodies awake, %d pairs" % [where, d[0], d[1],
		int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)), sum["physics"], sum["frame"],
		int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)), int(Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS))])
	for r in rows.slice(0, 16):
		pt.log_line("FPS   %6.0f us  %s, %d nodes, worst %.0f" % [r[0], r[1], r[2], r[3]])
	var late := pt.boot.world.get_node_or_null("FarDetail/LateDetail") as Node
	if late != null:                      # the same picture without LateDetail: before and after in the same seconds
		_undo(true)
		await pt.wait(0.2)
		var was: Array = await _draws(8)
		await pt.shot("l14_fps_%s_before" % where)
		_undo(false)
		await pt.wait(0.2)
		var now: Array = await _draws(8)
		pt.log_line("FPS   small late pieces: %d draws (%d shadows) before, %d (%d) now, %d pieces" % [was[0], was[1], now[0], now[1], int(late.get("quiet"))])
		pt.check(now[0] < was[0] or was[0] < 50, "%s: fewer draws than before (%d to %d)" % [where, was[0], now[0]])
	if OS.get_environment("L14_FPS_HIDE") == "1" and where in ["yard", "jam_drive"]:
		await _hide(d[0])
	await pt.shot("l14_fps_" + where)
	return {"draws": d[0], "scripts": sum}


## The pieces LateDetail has set, as they were without it.
func _undo(on: bool) -> void:
	for g: MeshInstance3D in pt.get_tree().root.find_children("*", "MeshInstance3D", true, false):
		if g.has_meta("late_quiet"):
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if g.has_meta("late_far"):
			if not g.has_meta("late_range"):
				g.set_meta("late_range", g.visibility_range_end)
			g.visibility_range_end = 0.0 if on else float(g.get_meta("late_range"))


func _hide(all: int) -> void:
	var out := []
	var todo: Array = pt.boot.world.get_children()
	todo.append_array(pt.boot.get_children())
	for big: String in ["Traffic", "HomeYard"]:
		var b: Node = pt.boot.world.get_node_or_null(big)
		if b != null:
			todo.append_array(b.get_children())
	for n: Node in todo:
		if n is Node3D and (n as Node3D).visible and (n is GeometryInstance3D or n.find_children("*", "GeometryInstance3D", true, false).size() > 7):
			(n as Node3D).visible = false
			await pt.get_tree().process_frame
			var d: Array = await _draws(2)
			(n as Node3D).visible = true
			if all - d[0] > 25:
				out.append([all - d[0], "%s/%s" % [n.get_parent().name, n.name]])
	var sun := pt.boot.world.get_node("Sun") as DirectionalLight3D
	sun.shadow_enabled = false
	await pt.get_tree().process_frame
	out.append([all - (await _draws(2))[0], "sun shadow"])
	sun.shadow_enabled = true
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for o in out.slice(0, 18):
		pt.log_line("FPS     %d draws: %s" % o)


func run(p: PlayTest) -> void:
	pt = p
	pt._viewer_off = true
	var far := pt.boot.world.get_node("FarDetail") as FarDetail
	if far.get_node_or_null("LateDetail") == null:       # still switched off in the game (FarDetail.LATE)
		var late: Node = load("res://scripts/world/LateDetail.gd").new()
		late.set("far", far)
		far.add_child(late)
	var tr: Traffic = pt.boot.builder.traffic
	var lane: Route = pt.boot.builder.network.road("home_lane")
	var van := pt.camper().global_position
	await pt.place_player(pt.p2(), pt.boot.builder.poi["p2_home"] + Vector3(3, 1.0, 3), 0.0)
	await _look(van + Vector3(5, 0, 7), van)
	await _measure("yard")
	var i := int(lane.nearest(van.x, van.z)["index"]) + int(190.0 / Route.SAMPLE_SPACING)
	await _look(lane.point(i), lane.point(i + int(40.0 / Route.SAMPLE_SPACING)))
	await _measure("lane")
	var p2h: Vector3 = pt.boot.builder.poi["p2_home"]
	await _look(p2h + Vector3(14, 0, 14), p2h)
	await _measure("p2")
	var ev := tr.get_node_or_null("KnotEvents")
	for n: Node in tr.find_children("*", "", true, false):
		if ev == null and n is KnotEvents:
			ev = n
	if ev != null:
		for at: String in ["drive", "fields"]:
			var j: KnotPuzzle = (ev as KnotEvents).set_up("first" if at == "drive" and KnotLevels.ALL.has("first") else "easy", 0, KnotEvents.HOME if at == "drive" else at, false)
			var c := j.spot(0, 0)
			await _look(c + Vector3(9, 0, 9), c)
			await _measure("jam_" + at)
	pt.check(true, "measured")
