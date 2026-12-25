extends RefCounted
## Stuck at the knot at D and the players do nothing: one driver calls, another one later; then the van drives past
## over the grass and one or two shout after it. GYM=traffic_yard.

var pt: PlayTest
var y: TrafficYard
var talk: RoadTalk
var heard: Array = []                    ## [s, who, about, words]
var t := 0.0


func _listen(shot := "") -> void:
	for c: TrafficCar in talk.said.keys():
		var about := String(talk.said[c])
		if not about in ["call", "left"]:
			continue
		talk.said.erase(c)
		heard.append([t, c.name, about, CarBubble.read(c)])
		pt.log_line("  %.1f s: %s, %s: '%s'" % [t, c.name, about, CarBubble.read(c)])
		if shot != "":
			if pt.p1().seat == null:
				await pt.look_at_point(pt.p1(), c._pos + Vector3.UP * 1.8)
			await pt.shot("%s_%d" % [shot, heard.size()])


func _count(about: String) -> int:
	return heard.filter(func(h: Array) -> bool: return h[2] == about).size()


func run(p_: PlayTest) -> void:
	pt = p_
	y = pt.boot.world.get_node("TrafficYard") as TrafficYard
	talk = y.traffic.get_node("RoadTalk") as RoadTalk
	pt._ts_set(1.0)
	seed(5)
	y.names_on = false
	for e in y.traffic.entries:
		(e["car"] as TrafficCar).put_away(y.traffic.turnings["home"], 300.0)
	var j := y.traffic.jam
	var p := pt.p1()
	j.start_now()
	await pt.place_player(p, j.spot(9.0, 8.0) + Vector3.UP * 0.3, 0.0)
	await pt.place_player(pt.p2(), j.spot(11.0, 9.0) + Vector3.UP * 0.3, 0.0)
	await pt.look_at_point(p, j.spot(0.0, -2.0) + Vector3.UP)
	for i in 60 * 42:                    # 5 + 16 + 15, and a little for the others to finish talking
		await pt.get_tree().physics_frame
		t += 1.0 / 60.0
		if i == 60 * 5:
			j.idle = 0.0                 # what a sign does: they are helping, so he waits again
		await _listen("t1_calls_call")
	pt.log_line("calls: %s" % [heard])
	pt.check(_count("call") == 2, "two calls in 42 s, a sign at 5 s (%d)" % _count("call"))
	if _count("call") >= 2:
		pt.check(heard[0][0] > 20.0 and heard[1][0] - heard[0][0] > 12.0, "the first ~16 s after the sign, the next ~15 s later")
		pt.check(heard[0][1] != heard[1][1], "another one the second time")
	pt.check(_count("left") == 0, "nobody drove past yet")
	heard.clear()
	var van := pt.camper()
	await pt.seat_p1_driver()
	await pt.place_player(pt.p2(), j.spot(9.0, 16.0) + Vector3.UP * 0.3, 0.0)      # not in the van's way
	var dir := (j.spot(1.0, 0.0) - j.spot(0.0, 0.0)).normalized()
	for lap in 2:                        # past them over the grass, and at once again
		for i in 60 * 7:
			await pt.get_tree().physics_frame
			t += 1.0 / 60.0
			var on := j.spot(-28.0, 9.0) + dir * 8.0 * float(i) / 60.0
			van.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), on + Vector3.UP * 0.8)
			van.linear_velocity = dir * 8.0
			van.angular_velocity = Vector3.ZERO
			await _listen("t1_calls_left")
	pt.log_line("left: %s" % [heard])
	pt.check(_count("left") in [1, 2], "past them: one or two shout after it, once in two laps (%d)" % _count("left"))
