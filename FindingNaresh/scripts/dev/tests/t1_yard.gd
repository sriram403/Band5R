extends RefCounted
## The traffic yard (GYM=traffic_yard): it stands, the desk works, and what the traffic does by itself for a while is
## in the log ([yard] lines). It judges the yard, not yet the traffic. YARD_S: seconds to watch, default 60.


func run(pt: PlayTest) -> void:
	var y := pt.boot.world.get_node("TrafficYard") as TrafficYard
	pt.check(y != null and y.traffic.entries.size() == 18, "18 cars in the yard")
	for k: String in y.traffic.turnings:             # its earth lay over the lane and the desk (2026-12-25)
		var t: Turning = y.traffic.turnings[k]
		var near := INF
		for j in range(Turning.MOUTH, t.track.point_count() + 11):
			var q: Vector3 = t._row(j)[0]
			near = minf(near, float(t.road.nearest(q.x, q.z)["dist"]))
		pt.check(near > 32.0, "%s: its tunnel keeps clear of the lane (%.0f m)" % [k, near])
	await pt.wait(2.0)
	await pt.shot("t1_start")
	var p := pt.p1()
	var desk := y.get_node("Desk") as Node3D
	await pt.look_at_point(p, desk.global_transform * Vector3(0.42 * 0 - 0.425, 1.0, 0))
	await pt.wait(0.3)
	pt.log_line("prompt at the desk: '%s'" % p.prompt_text)
	pt.check(p.prompt_text.contains("Stop / Go"), "the desk's buttons can be reached from where you start")
	await pt.tap(KEY_E)
	pt.check(y.held, "E on it stops them all")
	await pt.tap(KEY_E)
	pt.check(not y.held, "and again: they go on")
	pt._ts_set(1.0)
	var cam := Camera3D.new()
	cam.far = 900.0
	pt.boot.viewports[0].add_child(cam)
	var secs := float(OS.get_environment("YARD_S")) if OS.get_environment("YARD_S") != "" else 60.0
	for k in 4:
		await pt.wait(secs / 4.0)
		var t: Turning = y.traffic.turnings[["town_west", "town_east", "town_end", "town_end"][k]]
		var at := t.road.point(t.i)
		cam.global_position = at + Vector3(0, 34, 0.1) - t.road.right(t.i) * t.side * 26.0
		cam.look_at(at + t.road.right(t.i) * t.side * 6.0)
		cam.current = true
		await pt.wait(0.2)
		await pt.shot("t1_over_%d" % k)
		p.cam.current = true
	await pt.look_at_point(p, (y.get_node("Desk") as Node3D).global_transform * Vector3(-3.4, 1.6, 0))
	await pt.wait(0.3)
	await pt.shot("t1_end")
	y._change(-2.0 / 3.0)
	await pt.wait(0.5)
	var on := y.traffic.entries.filter(func(e: Dictionary) -> bool: return e["car"].active).size()
	pt.check(on == 6, "Fewer cars, twice: a third of them (%d)" % on)
	y._change(1.0)
	y._knot()
	await pt.wait(1.0)
	pt.check(y.traffic.jam.knotted() == 5, "the knot stands at D")
	y.restart()
	await pt.wait(1.0)
	pt.check(y.traffic.jam.knotted() == 0 and y.stuck_times == 0, "Start again clears it all")
	pt.log_line("after %.0f s: %s" % [secs, y._board.text.replace("\n", ", ")])
