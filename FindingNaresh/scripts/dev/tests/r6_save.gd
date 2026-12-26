extends RefCounted
## The user's own save of 2026-12-25, 19.26 (a copy: R6_SAVE): where they stand, and cars that wait for their side road.
## Start it with R6_SAVE=<full path of a copy of a save file> before tools/run_test.sh.
## A car may stand before its turning for a gap, but not because the dark road below is "full". And the pause page.


func run(pt: PlayTest) -> void:
	var boot := pt.boot
	var tr: Traffic = boot.builder.traffic
	tr.flow = true
	var from := OS.get_environment("R6_SAVE")
	var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(from)) if from != "" and FileAccess.file_exists(from) else null
	pt.check(read is Dictionary, "R6_SAVE names a save file ('%s')" % from)
	if not read is Dictionary:
		return
	var d: Dictionary = read
	SaveGame.apply(boot, d)
	for e in tr.entries:
		(e["car"] as TrafficCar).set_active(true)
	await pt.wait(1.5)
	var lane: Route = (tr.turnings["home"] as Turning).road
	var p := pt.p1()
	for q: Array in [["P1", p.global_position], ["P2", pt.p2().global_position], ["van", pt.camper().global_position], ["P2's house", boot.builder.poi["p2_home"]], ["P1's house", (boot.world.get_node("Homestead") as Node3D).global_position]]:
		pt.log_line("%s: sample %d, %.0f m from P1, %.1f m over the ground" % [q[0], int(lane.nearest(q[1].x, q[1].z)["index"]), q[1].distance_to(p.global_position), q[1].y - Landscape.ground(q[1].x, q[1].z)])
	await pt.shot("r6_first_look")
	await pt.look_at_point(p, pt.camper().global_position + Vector3.UP)
	await pt.shot("r6_to_van")
	var since := {}
	var worst := 0.0
	var full := 0
	for k in 150:
		await pt.wait(0.5)
		for e in tr.entries:
			var c: TrafficCar = e["car"]
			var t := c._mouth()
			if t == null or not c.active or c.spur != TrafficCar.Spur.NONE or c.speed > 0.3 or absf(c.progress - float(t.i)) > 14.0:
				since.erase(c)
				continue
			since[c] = float(since.get(c, 0.0)) + 0.5
			worst = maxf(worst, since[c])
			if t.parked.size() > 5:
				full += 1
			if is_equal_approx(fmod(since[c], 4.0), 0.0):
				var by := []
				for o in TrafficCar._all:
					if o != c and o.route == t.road and o.active and not o.off_road() and not t._lets(o.progress, o.speed * float(o.direction), c.direction, false, 5.0):
						by.append("%s %.0f m, %.1f m/s, %s" % [o.name, (o.progress - float(t.i)) * 2.0, o.speed, TrafficCar.Spur.keys()[o.spur]])
				pt.log_line("%s stands %.0f s before %s: %d down there, gap %s, room for him %s, kept by %s" % [c.name, since[c], t.key, t.parked.size(), t.gap(c, c.direction, false, 5.0), t.lets_in(c), by])
	pt.check(full == 0, "nobody waits because the dark road is full (%d looks, longest wait %.0f s)" % [full, worst])
	for q: Array in [[0, "r6_pause_none"], [5, "r6_pause_some"]]:
		boot.story.fragments = q[0]
		boot.menu = "pause"
		boot.overlay.visible = true
		boot.overlay.refresh()
		await pt.wait(0.3)
		await pt.shot(q[1])
	boot.menu = ""
	boot.overlay.visible = false
