extends RefCounted
## What the drivers say, in the player's view (ui/BubbleLayer): one look for each kind of driver, beside his head, whole inside
## the picture of somebody who looks level at the car, at 3, 8 and 20 m, on foot and from the van, in all three layouts.
## Changed on the user's word (2026-12-28): it hung over the roof, all of them at once; now one at a time at head height.

const WORDS := {
	TrafficCar.Mind.PASSIVE: "No rush. After the white car.",
	TrafficCar.Mind.CAREFUL: "Oh dear. Is it safe to turn right?",
	TrafficCar.Mind.CARELESS: "oh shit, sorry! was that my turn?",
	TrafficCar.Mind.ARROGANT: "Do you know who I am? Get that bloody truck out of my way.",
	TrafficCar.Mind.AGGRESSIVE: "ARE YOU FUCKING KIDDING ME?! MOVE!",
}


static func layer(pt: PlayTest, who := 0) -> Control:
	return pt.boot.huds[who].get_node_or_null("BubbleLayer")


## Whole inside, high enough to be seen and not over his face; `why` for the log.
static func fits(l: Control, c: TrafficCar) -> bool:
	if l == null or l.now != CarBubble.of(c):
		return false
	var r: Rect2 = l.plate
	return Rect2(Vector2.ZERO, l.size).encloses(r) and r.end.y < l.size.y * 0.72 and not r.has_point(l.tip) and l._fs >= 12 \
		and not l.taken().any(func(q: Rect2) -> bool: return q.intersects(r))


func run(pt: PlayTest) -> void:
	var y := pt.boot.world.get_node("TrafficYard") as TrafficYard
	var j := y.traffic.jam
	var p := pt.p1()
	j.few = false                 # all five, one of each kind
	j.start_now()
	j.set_physics_process(false)  # no words of their own
	for c in j.cars:
		for m: float in [3.0, 8.0, 20.0]:
			var r := c._heading.cross(Vector3.UP)
			var from := c._pos + (r * 0.75 + c._heading * 0.66).normalized() * (m + c.half_width)
			await pt.place_player(p, from + Vector3.UP * 0.3, 0.0)
			await pt.look_at_point(p, Vector3(c._pos.x, p.head.global_position.y, c._pos.z))
			await pt.wait(0.3)
			for o in j.cars:
				CarBubble.hush(o)
			CarBubble.say(c, WORDS[c.mind], 30.0)
			await pt.wait(0.35)
			var l := layer(pt)
			var early := CarBubble.of(c).typed
			# a long line comes a few words at a time: the plate keeps its size for as long as the same words stand on it
			var sizes := {l._for: l.plate.size}
			var steady := true
			for k in 26:
				await pt.wait(0.1)
				steady = steady and (sizes.get_or_add(l._for, l.plate.size) as Vector2).is_equal_approx(l.plate.size)
			pt.check(fits(l, c), "%s from %d m, looking level: his words are in the picture, beside him (%s of %s, tail at %s)" % [c.who, int(m), l.plate, l.size, l.tip])
			pt.check(early > 3.0 and early < float(WORDS[c.mind].length()) and int(CarBubble.of(c).typed) == WORDS[c.mind].length() and steady, "%s: typed out, the size as at the start" % c.who)
			if m != 20.0 or c.who == "hatch":
				await pt.shot("t1_bubble_%s_%d" % [c.who, int(m)])
	# five at once: one is shown, and somebody who matters more cuts in
	for c in j.cars:
		CarBubble.say(c, WORDS[c.mind], 30.0)
	await pt.wait(0.3)
	var l := layer(pt)
	var was: CarBubble = l.now
	pt.check(was != null, "five speak: one is shown")
	var o: TrafficCar = j.cars.filter(func(c: JunctionJam.Car) -> bool: return CarBubble.of(c) != was)[0]
	CarBubble.say(o, "Look out!", 5.0, Vector3.ZERO, 3)
	await pt.wait(0.2)
	pt.check(l.now == CarBubble.of(o), "what matters more cuts in")
	# out of view: at that edge, whole
	await pt.look_at_point(p, p.head.global_position * 2.0 - Vector3(o._pos.x, p.head.global_position.y, o._pos.z))
	await pt.wait(0.5)
	pt.check(l.now == CarBubble.of(o) and Rect2(Vector2.ZERO, l.size).encloses(l.plate), "with your back to him it waits at the edge (%s)" % l.plate)
	await pt.shot("t1_bubble_behind")
	j.set_physics_process(true)
