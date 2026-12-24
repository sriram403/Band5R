extends RefCounted
## The user, 2026-12-24: signs picked with the mouse, vehicles that steer instead of sliding, a turn round on command.
## A car (signs by mouse, the player before it) and a truck (told by code, nobody near it), at the same time.

const SIGN := {"right": Vector2(90, 0), "left": Vector2(-90, 0), "uright": Vector2(70, -70), "uleft": Vector2(-70, -70)}


func run(pt: PlayTest) -> void:
	var tr: Traffic = pt.boot.builder.traffic
	var big := ""
	for e in tr.entries:
		var k := e["car"] as TrafficCar
		if big == "" and k.name.begins_with("SlowCar") and k._kind() == "truck":
			big = k.name
	var cars: Array = await pt._l6_only(["TownCar1", big, "TownCar2", "TownCar3"])
	var car: TrafficCar = cars[0]
	var truck: TrafficCar = cars[1]
	for c: TrafficCar in [cars[2], cars[3]]:
		c.set_active(false)
	var lane: Route = pt.boot.builder.network.road("home_lane")
	await pt.place_player(pt.p2(), lane.point(405) - lane.right(405) * 11.0 + Vector3.UP * 0.4, 0.0)
	var p := pt.p1()
	for id: String in SIGN:
		pt._ts_set(1.0)
		for k in 2:
			var c: TrafficCar = [car, truck][k]
			c.enter_lane(405.0 + 35.0 * k, 1, tr.turnings["home"], tr.turnings["mill"])
			c.speed = 0.0
			c._touch_t = 5.0
		var h := car._heading
		await pt.place_player(p, car._pos + h * (car.body_half + 3.0) + Vector3.UP * 0.3, atan2(h.x, h.z))
		await pt.wait(0.5)
		var t0 := Time.get_ticks_usec()
		var none := truck._round_way(1.0, false).is_empty()
		pt.log_line("%s: working out a turn round takes %.1f ms, room %s" % [id, (Time.get_ticks_usec() - t0) / 1000.0, not none])
		var side := p.head.global_basis.x * (1.0 if id.ends_with("right") else -1.0)
		var stood := p.global_position
		var yaw := p.yaw
		pt.key(KEY_E, true)
		await pt.wait(0.1)
		pt.mouse((SIGN[id] as Vector2) / p.dev.look_sensitivity)
		pt.key(KEY_D, true)              # the feet stay put, whatever is pressed
		await pt.wait(0.4)
		await pt.shot("l10_guide_card_%s" % id)
		pt.check(p.guiding == car and p.global_position.distance_to(stood) < 0.03 and absf(p.yaw - yaw) < 0.01,
			"%s: the player stands still while guiding (%.2f m)" % [id, p.global_position.distance_to(stood)])
		pt.key(KEY_D, false)
		pt.key(KEY_E, false)
		var u := id.begins_with("u")
		if u:
			truck.wave_turn(side)
		else:
			truck.wave_side(side)
		await pt.wait(0.1)
		pt.check(p.guiding == null and car._turn >= 0.0, "%s: let go is the order" % id)
		pt._ts_set(2.0)
		await _watch(pt, [car, truck], id, u)
		for k in 2:
			var c: TrafficCar = [car, truck][k]
			var went := c._dodge * signf(side.dot(c._fl))      # across its own road: the road bends
			if u:
				pt.check(c.direction == -1 and c._heading.dot(h) < -0.6 and c._turn < 0.0, "%s %s: drives off the other way (way %d, speed %.1f)" % [c.name, id, c.direction, c.speed])
				pt.check(c._mouth() == tr.turnings["home"], "%s %s: on to the turning on that side" % [c.name, id])
			else:
				pt.check(went > 1.2 and went < 2.8 and absf(c._slope) < 0.12, "%s %s: to that side and straight (%.2f m, slope %.2f)" % [c.name, id, went, c._slope])
		pt.check(p.knocked_t <= 0.0, "nobody knocked over")
		if not u:                        # and back into the lane by themselves
			await pt.place_player(p, lane.point(405) - lane.right(405) * 12.0 + Vector3.UP * 0.4, 0.0)
			await pt.wait(0.3)
			for c: TrafficCar in [car, truck]:
				c.wave(true)
				c._keep_t = 0.0
			await _watch(pt, [car, truck], id + ", then on", true)
	# boxed in: one close in front, one close behind
	pt._ts_set(1.0)
	for id: String in ["right", "left"]:
		car.enter_lane(405.0, 1, tr.turnings["home"], tr.turnings["mill"])
		car.speed = 0.0
		car._touch_t = 9.0
		var h := car._heading
		var r := h.cross(Vector3.UP)
		for k in 2:
			var c: TrafficCar = cars[2 + k]
			c.set_active(true)
			var off := car.body_half + c.body_half + (1.7 if k == 0 else 0.7)
			c.enter_lane(405.0 + (off if k == 0 else -off) / Route.SAMPLE_SPACING, 1, tr.turnings["home"], tr.turnings["mill"])
			c.speed = 0.0
			c.set_physics_process(false)
		await pt.place_player(p, car._pos + h * (car.body_half + 0.6) + r * 3.0 + Vector3.UP * 0.3, 0.0)
		pt.look_at_point(p, car._pos + Vector3.UP)
		await pt.wait(0.3)
		var at := car._pos
		car.wave_side(r * (1.0 if id == "right" else -1.0))
		var far := 0.0
		var least := INF
		for k in 420:
			await pt.get_tree().physics_frame
			far = maxf(far, car._pos.distance_to(at))
			for o in 2:
				least = minf(least, _air(car, cars[2 + o]))
			if k > 30 and car._turn < 0.0:
				break
		pt.check(far > 0.3, "boxed in, %s: it tries (%.2f m)" % [id, far])
		pt.check(least > 0.0, "and touches nobody (%.2f m)" % least)
		pt.check(car._turn < 0.0 and car._pos.distance_to(at) < 0.3 and car._heading.dot(h) > 0.998, "and is back where it stood (%.2f m)" % car._pos.distance_to(at))
	for k in 2:
		(cars[2 + k] as TrafficCar).set_physics_process(true)
	pt._l6_all_back()


## Every tick: does the rear axle roll the way the body points? Until both have done what they were told.
func _watch(pt: PlayTest, cars: Array, id: String, u: bool) -> void:
	var worst := [0.0, 0.0]
	var hop := [0.0, 0.0]
	var gears := [0, 0]
	var way := [0.0, 0.0]
	var was := []
	for c: TrafficCar in cars:
		was.append([c._pos - c._heading * c._rear(), c._heading])
	var after := 0
	var pics := 0
	for tick in 1500:
		await pt.get_tree().physics_frame
		var busy := false
		for k in 2:
			var c: TrafficCar = cars[k]
			var h := Vector3(c._heading.x, 0, c._heading.z).normalized()
			var rear := c._pos - h * c._rear()
			var d := rear - (was[k][0] as Vector3)
			d.y = 0.0
			var mid := (h + (was[k][1] as Vector3)).normalized()
			hop[k] = maxf(hop[k], d.length())
			if d.length() > 0.004:
				var slip := rad_to_deg(asin(clampf(absf(d.normalized().cross(mid).y), 0.0, 1.0)))
				if slip > 8.0 and slip > float(worst[k]):
					pt.log_line("%s slips %.1f: turn %.2f, sample %.1f, speed %.2f, dodge %.2f, slope %.2f, pass %s, wreck %d, spur %d, nails %s, mood %s" % [
						c.name, slip, c._turn, c.progress, c.speed, c._dodge, c._slope, c._pass, c.wreck, c.spur, c.nails != null, c.mood != null])
				worst[k] = maxf(worst[k], slip)
				if signf(d.dot(mid)) != way[k]:
					way[k] = signf(d.dot(mid))
					gears[k] += 1
			was[k] = [rear, h]
			busy = busy or c._turn >= 0.0
		for k in 2:
			if pics == k and (cars[k] as TrafficCar)._turn > (0.45 if u else 0.5):
				pics = k + 1
				var c: TrafficCar = cars[k]
				await pt.obs_shot("l10_guide_%s_%s" % [id, "car" if k == 0 else "truck"], c._pos + Vector3(7, 11, 7), c._pos)
				for o in 2:               # the picture took some ticks
					var oc: TrafficCar = cars[o]
					was[o] = [oc._pos - oc._heading * oc._rear(), oc._heading]
		after = 0 if busy else after + 1
		if after > (90 if u else 5):
			break
	for k in 2:
		pt.check(worst[k] < 10.0 and hop[k] < 0.4, "%s %s: rolls, never slides (%.1f degrees, longest step %.2f m, %d gears)" % [cars[k].name, id, worst[k], hop[k], gears[k]])


## m of air between two boxes seen from above.
func _air(a: TrafficCar, b: TrafficCar) -> float:
	var best := -INF
	var d := b._pos - a._pos
	for n: Vector3 in [a._heading, a._heading.cross(Vector3.UP), b._heading, b._heading.cross(Vector3.UP)]:
		var g := absf(d.dot(n))
		for c: TrafficCar in [a, b]:
			g -= c.body_half * absf(c._heading.dot(n)) + c.half_width * absf(c._heading.cross(Vector3.UP).dot(n))
		best = maxf(best, g)
	return best
