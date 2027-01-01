extends RefCounted
## The great wood behind P2's house (the user, 2027-01-01): from the front door round the back, through the gate (E), along the
## path to the shed, the red wheel in it, on to the cable lift; the fence holds, big trees stand all round and never on a path;
## P2 hears of the flat tyre and the list says what to do.   Parts, side by side: M1=LOOK (pictures, t.py --draw), M1=WALK, M1=FLAT, M1=FENCE, M1=NORTH

var pt: PlayTest
var house: HouseInterior
var wood: BigWood


func run(t: PlayTest) -> void:
	pt = t
	house = pt.boot.world.get_node("P2Home")
	wood = pt.boot.world.get_node("BigWood")
	pt.boot.builder.traffic.flow = false
	var p := pt.p2()
	if not pt.boot.players[1].dev.active:
		await pt.tap(KEY_TAB, 0.2)
	match OS.get_environment("M1"):
		"LOOK": await _looks()
		"WALK": await _walk(p)
		"FLAT": await _flat(p)
		"FENCE": await _hold(p)
		"NORTH": await _north(p)
		"FPS": await _fps(p)
		_:
			await _walk(p)
			await _flat(p)
			await _hold(p)
			await _north(p)


func _walk(p: PlayerRig) -> void:
	var tight := INF
	for tr in wood.trees:
		tight = minf(tight, BigWood.off_path(tr.x, tr.z))
	pt.check(wood.trees.size() > 350, "%d big trees" % wood.trees.size())
	pt.check(tight > 3.0, "none nearer than %.1f m to the middle of a path" % tight)
	for nm: String in BigWood.PATHS:
		var pts := BigWood.line(nm)
		var worst := 0.0
		var where := Vector2.ZERO
		for k in pts.size() - 1:
			var rise := absf(BigWood.at(pts[k + 1]).y - BigWood.at(pts[k]).y) / maxf(pts[k].distance_to(pts[k + 1]), 0.01)
			if rise > worst:
				worst = rise
				where = pts[k]
		pt.check(worst < (0.8 if nm == "north" else 0.5), "path %s: steepest %d degrees, at %s" % [nm, int(rad_to_deg(atan(worst))), where])
	pt.check(pt.boot.world.get_node_or_null("EchoCave") == null, "no cave")
	# the walk
	var st: Story = pt.boot.story
	house.front_open = true
	house._show_doors(true)
	await pt.place_player(p, house.to_global(Vector3(0, 0.05, 2.6)), PI)
	st.mark_phone_read(1, st.phone_threads[1])
	await _along("main", 0, 9)
	await pt.wait(0.5)
	pt.check(st.flags.has("round_the_back") and p.thought.contains("round the back"), "out of the door P2 thinks: '%s'" % p.thought)
	pt.check(_row(1, "Find the shed") == 0, "the list says to find the shed")
	await _along("main", 9, 19)
	var gate := house.get_node("WoodGate") as Node3D
	await pt.look_at_point(p, gate.to_global(Vector3(0.75, 1.1, 0)))
	await pt.wait(0.3)
	pt.key(KEY_W, true)
	await pt.wait(1.2)
	pt.key(KEY_W, false)
	pt.check(p.global_position.z > BigWood.GATE.y, "a shut gate holds (z %.1f)" % p.global_position.z)
	var said := p.prompt_text
	await pt.tap(KEY_E)
	await pt.wait(1.2)
	pt.check(house.gate_open, "E opens it ('%s')" % said)
	await _along("main", 19, 48)
	pt.check(p.global_position.distance_to(BigWood.at(BigWood.line("main")[48])) < 2.5, "through the gate and along the path to the shed")
	await _along("shed", 1, 6)
	await pt.look_at_point(p, house.to_global(house.shed + Vector3(-0.4, 1.2, 3.17)))
	await pt.wait(0.2)
	if not house.shed_open:
		await pt.tap(KEY_E)
	await pt.wait(1.2)
	pt.check(house.shed_open, "the shed opens")
	pt.check(_row(1, "Find the shed") == 1, "and the list ticks it")


func _flat(p: PlayerRig) -> void:
	var st: Story = pt.boot.story
	var said := ""
	house.gate_open = true
	house.shed_open = true
	house._show_doors(true)
	await pt.place_player(p, house.to_global(house.shed + Vector3(-0.4, 0.1, 4.4)), 0.0)
	await pt.wait(0.5)
	var store := house.get_node("WinterStore") as WinterStore
	if store.wheel == null:
		WinterStore.lay_wheel(pt.boot.world)
	await pt.look_at_point(p, store.wheel.global_position)
	await pt.shot("m1_wood_shed_open")
	# the flat tyre down on the road
	pt.get_tree().call_group("home_start", "make_ready")      # a new game's van stands at home on three wheels
	await pt.wait(0.5)
	pt.boot.camper.fuel = 30.0
	st.flags["town_fuel_filled"] = true
	st.opening_steps = [3, 4]
	var lane: Route = pt.boot.builder.network.road("home_lane")
	var c := pt.camper()
	c.global_transform = Transform3D(Basis.looking_at(lane.forward(Roadworks.AT), Vector3.UP), lane.point(Roadworks.AT) + Vector3.UP * 0.9)
	c.snap_visuals()
	c.set_parking_brake(true)
	st.flags["opening_puncture_done"] = true
	c.puncture(true, c.to_global(Vector3(-1.0, 0, -2.0)))
	await pt.wait(1.5)
	pt.check(p.thought.contains("bang"), "P2 hears it: '%s'" % p.thought)
	pt.check(str(st.phone_threads[1]).contains("red winter wheel"), "and gets P1's message")
	pt.check(_row(1, "Fetch the red wheel") == 0 and _row(0, "Get the red wheel") == 0, "both lists name the red wheel")
	await pt.go_to(p, store.wheel.global_position, 1.2, -house.global_basis.x)
	await pt.wait(0.2)
	said = p.prompt_text
	await pt.tap(KEY_E)
	pt.check(p.held == store.wheel, "E takes it ('%s')" % said)
	await pt.wait(2.6)
	pt.check(store._fell and _row(1, "Fetch the red wheel") == 1, "the skis fall, the list ticks")
	await pt.shot("m1_wood_wheel")
	await pt.place_player(p, BigWood.at(BigWood.line("shed")[5], 0.1), PI)
	await _along("main", 50, BigWood.line("main").size() - 1)
	pt.check(p.global_position.distance_to(BigWood.at(Vector2(-333, 1512))) < 3.0 and p.held == store.wheel, "on along the path to the lift with the wheel in hand (%.1f m off)" % p.global_position.distance_to(BigWood.at(Vector2(-333, 1512))))


func _hold(p: PlayerRig) -> void:
	for e in [[Vector2(-262, 1531), Vector2(-0.4, -1)], [Vector2(-222, 1530), Vector2(0.3, -1)]]:
		var d := (e[1] as Vector2).normalized()
		await pt.place_player(p, BigWood.at(e[0], 0.1), atan2(-d.x, -d.y))
		pt.key(KEY_SHIFT, true)
		pt.key(KEY_W, true)
		for k in 8:
			await pt.tap(KEY_SPACE, 0.1)
			await pt.wait(0.4)
		pt.key(KEY_W, false)
		pt.key(KEY_SHIFT, false)
		pt.check(BigWood._in_yard(Vector2(p.global_position.x, p.global_position.z)) and p.global_position.z > 1522.4, "running and jumping at the fence: still in the yard (%.1f, %.1f)" % [p.global_position.x, p.global_position.z])


func _along(nm: String, from: int, to: int) -> void:
	var pts := BigWood.line(nm)
	for k in range(from, to + 1, 3):
		await pt.walk_to(pt.p2(), BigWood.at(pts[mini(k, to)]), "path %s %d" % [nm, k])
	await pt.walk_to(pt.p2(), BigWood.at(pts[to]), "path %s %d" % [nm, to])


## 1 ticked, 0 open, -1 not on the list.
func _row(who: int, starts: String) -> int:
	for n in pt.boot.find_children("*Checklist*", "", true, false):
		if n.get("player") != null and n.player.index == who:
			for r: Array in n._rows(pt.boot.story):
				if String(r[0]).begins_with(starts):
					return 1 if r[1] else 0
	return -1


## Down the steep side path and back up, with the wheel in hand.
func _north(p: PlayerRig) -> void:
	var w := (house.get_node("WinterStore") as WinterStore).wheel
	var n := BigWood.line("north").size() - 1
	await pt.place_player(p, BigWood.at(BigWood.line("north")[1], 0.1), 0.0)
	w.freeze = false
	w.global_position = p.global_position + Vector3.UP
	p.pick_up(w)
	await pt.wait(0.3)
	pt.check(p.held == w, "the wheel is in hand")
	await _along("north", 3, n)
	pt.check(p.global_position.distance_to(BigWood.at(BigWood.line("north")[n])) < 2.5, "down the north path to its end")
	for k in range(n - 3, 2, -3):
		await pt.walk_to(p, BigWood.at(BigWood.line("north")[k]), "north back %d" % k)
	pt.check(p.global_position.distance_to(BigWood.at(BigWood.line("north")[3])) < 5.0, "and back up with the wheel")


func _looks() -> void:
	var p := pt.p2()
	var q := pt.p1()
	var main := BigWood.line("main")
	for e: Array in [["door", main[1], main[1] + Vector2(0, 20), main[10], main[18]], ["gate", main[17], main[30], main[24], main[40]], ["shed", main[40], BigWood.SHED, main[56], main[75]],
			["fork", main[66], main[80], main[95], main[112]], ["camp", BigWood.line("camp")[30], BigWood.line("camp")[50], BigWood.line("camp")[88], Vector2(-150, 1420)],
			["north", BigWood.line("north")[20], BigWood.line("north")[45], BigWood.line("north")[60], BigWood.line("north")[90]]]:
		await pt.place_player(p, BigWood.at(e[1], 0.1), 0.0)
		await pt.place_player(q, BigWood.at(e[3], 0.1), 0.0)
		await pt.look_at_point(p, BigWood.at(e[2], 2.2))
		await pt.look_at_point(q, BigWood.at(e[4], 2.2))
		await pt.wait(0.6)
		await pt.shot("m1_wood_" + String(e[0]))
	# from below: P1 on the road under the house and far off in the valley
	var lane: Route = pt.boot.builder.network.road("home_lane")
	await pt.place_player(p, lane.point(Roadworks.AT) + Vector3.UP * 0.1, 0.0)
	await pt.look_at_point(p, house.global_position + Vector3.UP * 5.0)
	await pt.place_player(q, lane.point(Mountain.LEAVES - 20) + Vector3.UP * 0.1, 0.0)
	await pt.look_at_point(q, house.global_position)
	await pt.wait(0.6)
	await pt.shot("m1_wood_from_below")


## How fast it is drawn in the thick of it, both looking into the wood: t.py --alone --draw --size=2560x1440 m1_wood:M1=FPS
func _fps(p: PlayerRig) -> void:
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var main := BigWood.line("main")
	for e: Array in [["yard", main[1], main[18]], ["gate", main[17], main[30]], ["shed", main[40], BigWood.SHED], ["fork", main[66], main[80]]]:
		for who: PlayerRig in [p, pt.p1()]:
			await pt.place_player(who, BigWood.at(e[1], 0.1), 0.0)
			await pt.look_at_point(who, BigWood.at(e[2], 2.2))
		await pt.wait(2.0)
		var ms: Array[float] = []
		var t0 := Time.get_ticks_usec()
		while ms.size() < 3000 and Time.get_ticks_usec() - t0 < 5000000:
			var was := Time.get_ticks_usec()
			await pt.get_tree().process_frame
			ms.append((Time.get_ticks_usec() - was) / 1000.0)
		ms.sort()
		pt.log_line("FPS %s: median %.1f ms = %.0f fps, slowest 1 in 20 %.1f ms, %d frames" % [e[0], ms[ms.size() / 2], 1000.0 / ms[ms.size() / 2], ms[int(ms.size() * 0.95)], ms.size()])
		pt.check(ms[ms.size() / 2] < 25.0, "the wood from the %s: at least 40 fps on the PC it is built on" % e[0])
