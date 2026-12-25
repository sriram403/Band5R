extends RefCounted
## The pushy one of the knot and a player who won't move (the user, 2026-12-25). Holding him while his way is not free
## is how the knot is solved: he never touches them then. With a free way, only the player in it: he drives at them.


func _stand(pt: PlayTest, p: PlayerRig, c: JunctionJam.Car) -> void:
	await pt.place_player(p, c._pos + c._heading * (c.body_half + 0.8) + Vector3.UP * 0.2, 0.0)
	await pt.look_at_point(p, c._pos + Vector3.UP * 1.3)


func run(pt: PlayTest) -> void:
	var y := pt.boot.world.get_node("TrafficYard") as TrafficYard
	pt._ts_set(1.0)
	for e in y.traffic.entries:
		(e["car"] as TrafficCar).put_away(y.traffic.turnings["home"], 90.0)
	var j := y.traffic.jam
	var p := pt.p1()
	j.start_now()
	var c := j.car("estate")
	await _stand(pt, p, c)
	var stood := p.global_position
	await pt.wait(16.0)
	pt.check(p.global_position.distance_to(stood) < 0.4 and p.knocked_t <= 0.0 and not c.forcing, "held while the others stand there: he leaves you alone (%.2f m)" % p.global_position.distance_to(stood))

	j.start_now()
	for who: String in ["hatch", "lorry"]:
		j._store(j.car(who))
	await _stand(pt, p, c)
	stood = p.global_position
	var heard: Array[String] = []
	var touched := -1.0
	for k in 220:
		var now := CarBubble.read(c)
		if now != "" and not now in heard:
			heard.append(now)
		if touched < 0.0 and (p.knocked_t > 0.0 or p.global_position.distance_to(stood) > 0.4):
			touched = k * 0.1
			await pt.shot("t1_knot_spite")
		if not c.knot:
			break
		await pt.wait(0.1)
	pt.log_line("touched after %.1f s; he said %s" % [touched, heard])
	pt.check(touched > 5.0 and touched < 16.0, "his way free but for you: he drives through, after a warning")
	pt.check(not c.knot and Spite.flees(c), "and runs away")
	pt.check(not heard.any(func(t: String) -> bool: return t.contains("THANK")), "nobody is thanked for being run over")
	await pt.wait(3.0)
	pt.check(p.knocked_t <= 0.0 and absf(p.global_position.y - y.lane.point(232).y) < 1.0, "you are up again, on the ground")
