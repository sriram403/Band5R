extends RefCounted
## Every junction of KnotLevels solved by real cars with the solver's own solution (`way`): in the traffic yard at D, or in
## the world at one of the side roads (R3_AT). R3_FROM / R3_TO: which numbers of R3_KIND ("easy", "medium", "hardest").
## Nobody touches anybody, everybody gets away, the queues behind too. Bad ones are listed as BAD <kind> <number>.

const Watch := preload("res://scripts/dev/tests/t1_three.gd")


func run(pt: PlayTest) -> void:
	var w := Watch.new()
	w.pt = pt
	var gym: bool = pt.boot.world.has_node("TrafficYard")
	var tr: Traffic
	var at := OS.get_environment("R3_AT")
	if gym:
		w.y = pt.boot.world.get_node("TrafficYard") as TrafficYard
		tr = w.y.traffic
	else:
		await pt._l6_only([])
		tr = pt.boot.builder.traffic
	pt._ts_set(3.0)
	pt.get_tree().physics_frame.connect(w._watch)
	var kind := OS.get_environment("R3_KIND")
	var bad := []
	var from := int(OS.get_environment("R3_FROM"))
	var to := mini(int(OS.get_environment("R3_TO")), KnotLevels.ALL[kind].size() - 1)
	for n in range(from, to + 1):
		var bumps := w.bumps.size()
		var t0 := Time.get_ticks_usec()
		if gym:
			w.y.junction(kind, n)
		else:
			tr.events.set_up(kind, n, at, false)
		var ms := float(Time.get_ticks_usec() - t0) / 1000.0
		var j := tr.jam as KnotPuzzle
		w.j = j
		await pt.place_player(pt.p1(), j.spot(-6.0, 10.0) + Vector3.UP * 0.4, 0.0)
		await pt.wait(1.0)
		var stays: bool = j.cars.all(func(c: KnotPuzzle.Piece) -> bool: return c.at == c.begins)
		if OS.get_environment("R3_SHOT") != "":
			await w._view("r3_%s_%d_%s" % [kind, n, at])
		var trace := []
		for s: String in String(KnotLevels.ALL[kind][n]["way"]).split(" "):
			var c := j.car(s.substr(0, 1)) as KnotPuzzle.Piece
			if not c.knot or s[1] == "*":
				continue
			w._do(int(c.who), {"k": 0, "+": JunctionJam.ON, "-": JunctionJam.BACK}[s[1]])
			await w._still()
			trace.append("%s>%d" % [s, c.at - KnotPuzzle.EXTRA if c.knot else -1])
		var left := 45.0
		while j.on and left > 0.0:
			await pt.wait(0.5)
			left -= 0.5
			if left < 40.0 and is_zero_approx(fmod(left, 5.0)):
				pt.log_line("%s %d, %.0f s after the last sign: %s" % [kind, n, 45.0 - left, ", ".join(j.cars.filter(func(c: KnotPuzzle.Piece) -> bool: return c.active and c.visible).map(func(c: KnotPuzzle.Piece) -> String: return "%s %s at %.0f m of %.0f, %.1f m/s, free %.1f, order %d%s" % [c.who, "in" if c.knot else "out", c._line_s, c.out_at if c.knot else c._line_end, c.speed, c.gap_m, c.order, " waits" if c.waiting else ""]))])
		var ok: bool = stays and not j.on and w.bumps.size() == bumps
		pt.check(ok, "%s %d%s: solved by real cars (%d signs, set up in %.0f ms)" % [kind, n, "" if at == "" else " at " + at, j.signs, ms])
		if not ok:
			bad.append("%s %d" % [kind, n])
			pt.log_line("BAD %s %d: stays %s, over %s, bumps %d, left %s, %s" % [kind, n, stays, not j.on, w.bumps.size() - bumps,
				", ".join(j.cars.filter(func(c: KnotPuzzle.Piece) -> bool: return c.knot).map(func(c: KnotPuzzle.Piece) -> String: return "%s at %d order %d" % [c.who, c.at - KnotPuzzle.EXTRA, c.order])), " ".join(trace)])
			await w._view("r3_bad_%s_%d" % [kind, n])
	pt.log_line("ALL BAD: %s" % str(bad))
