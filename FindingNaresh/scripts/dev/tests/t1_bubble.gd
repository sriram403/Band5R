extends RefCounted
## The text bubble over a car: readable near, a bit off and far, long and short.


func run(pt: PlayTest) -> void:
	var y := pt.boot.world.get_node("TrafficYard") as TrafficYard
	var j := y.traffic.jam
	var p := pt.p1()
	j.start_now()
	CarBubble.say(j.car("hatch"), "Sorry!", 30.0)
	CarBubble.say(j.car("estate"), "That white car is in my way! I want to go straight on.", 30.0)
	CarBubble.say(j.car("lorry"), "After you.", 30.0)
	for m: float in [5.0, 12.0, 30.0]:
		await pt.place_player(p, j.spot(6.0, m) + Vector3.UP * 0.3, 0.0)
		await pt.look_at_point(p, j.spot(0.0, -2.0) + Vector3.UP)
		await pt.wait(0.5)
		await pt.shot("t1_bubble_%d" % int(m))
	pt.check(CarBubble.read(j.car("hatch")) == "Sorry!", "the bubble is up")
