extends RefCounted
## The text bubble over a car: one look for each kind of driver, readable near, a bit off and far.

const WORDS := {
	TrafficCar.Mind.PASSIVE: "No rush. After the white car.",
	TrafficCar.Mind.CAREFUL: "Oh dear. Is it safe to turn right?",
	TrafficCar.Mind.CARELESS: "oh shit, sorry! was that my turn?",
	TrafficCar.Mind.ARROGANT: "Do you know who I am? Get that bloody truck out of my way.",
	TrafficCar.Mind.AGGRESSIVE: "ARE YOU FUCKING KIDDING ME?! MOVE!",
}


func run(pt: PlayTest) -> void:
	var y := pt.boot.world.get_node("TrafficYard") as TrafficYard
	var j := y.traffic.jam
	var p := pt.p1()
	j.few = false                 # all five, one of each kind
	j.start_now()
	for m: float in [7.0, 14.0, 30.0]:
		await pt.place_player(p, j.spot(3.0, m) + Vector3.UP * 0.3, 0.0)
		await pt.look_at_point(p, j.spot(1.0, -2.0) + Vector3.UP)
		await pt.wait(0.4)
		for c in j.cars:                 # right before the picture: the knot has words of its own by now
			CarBubble.say(c, WORDS[c.mind], 30.0)
		await pt.wait(0.1)
		await pt.wait(0.5)
		var cam: Camera3D = pt.boot.viewports[0].get_camera_3d()
		var plates: Array[Rect2] = []
		for c in j.cars:
			var b := CarBubble.of(c)
			var r := b._on_screen(cam)
			if r.size != Vector2.ZERO:
				plates.append(Rect2(r.position + Vector2(0, b._lift), r.size))
		var over := 0
		for a in plates.size():
			for b in a:
				over += 1 if plates[a].intersects(plates[b]) else 0
		pt.check(plates.size() >= 3 and over == 0, "%d m off: %d bubbles, %d cover another" % [int(m), plates.size(), over])
		await pt.shot("t1_bubble_%d" % int(m))
	for c in j.cars:
		pt.check(CarBubble.read(c) == WORDS[c.mind], "%s: his words are up" % c.who)
