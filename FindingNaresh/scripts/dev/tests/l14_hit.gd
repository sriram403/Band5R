extends RefCounted
## List 14, points 42 and 43: the van scratches somebody's car. GYM=traffic_yard. L14_ONLY="mallet,gone": only those.

const AT := 70
const M := TrafficCar.Mind
var y: TrafficYard
var car: TrafficCar
var cam: Camera3D


func _look(pt: PlayTest, from: Vector3, to: Vector3, nm: String) -> void:
	cam.global_position = from
	cam.look_at(to)
	cam.reset_physics_interpolation()
	cam.current = true
	await pt.shot(nm)
	pt.p1().cam.current = true


## The van stands in the lane behind his standing car and drives into it at `v` m/s.
func _hit(pt: PlayTest, mind: int, v: float, end_at: Array, secs := 60.0, away := false, sorry := false) -> Dictionary:
	var c := pt.camper()
	var f := y.lane.forward(AT)
	f.y = 0.0
	f = f.normalized()
	if car.scold != null:
		car.scold.end()
	car.remove_meta("scolded") if car.has_meta("scolded") else null
	car.spite = null
	car.mind = mind as TrafficCar.Mind
	car.wreck = TrafficCar.Wreck.NONE
	car.enter_lane(float(AT), 1, car.ends[0], y.traffic.turnings["mill"])
	car.speed = 0.0
	car._touch_t = 4.0
	c.global_transform = Transform3D(Basis.looking_at(f, Vector3.UP), y.lane.point(AT) - y.lane.right(AT) * 2.0 - f * (car.body_half + 5.6) + Vector3.UP * 0.7)
	c.linear_velocity = Vector3.ZERO
	c.angular_velocity = Vector3.ZERO
	c.freeze = false
	c.set_parking_brake(false)
	c.reset_physics_interpolation()
	await pt.wait(0.6)
	var h: HitStop
	var o := {"steps": [], "said": [], "off": false, "inside": 0.0, "settled": "", "over": false, "dents": 0, "swings": 0}
	var before: int = c.get_node("VanDamage").hits.filter(func(e: Array) -> bool: return int(e[0]) == 9).size()
	var t := 0.0
	var last := ""
	var asked := false
	var pics := {}
	while t < secs:
		await pt.boot.get_tree().physics_frame
		t += 1.0 / 60.0
		if h == null:
			c.linear_velocity = f * v + Vector3.UP * c.linear_velocity.y
			h = car.scold
			if h != null:
				c.linear_velocity = Vector3.ZERO
				c.set_parking_brake(true)
			elif t > 6.0:
				break
			continue
		if car.scold != h:
			o["over"] = true
			break
		o["off"] = o["off"] or h.aside()
		if away and h.at == HitStop.At.LOOK and h.person != null and h._van_gap() < 30.0:      # they drive off
			c.global_position -= f * 45.0
			c.reset_physics_interpolation()
		if h.person != null:
			var w := CarBubble.read(h.person)
			if w != last and w != "":
				(o["said"] as Array).append(w)
			last = w
			for b: Array in h._boxes():
				var r := Vector3(-b[1].z, 0, b[1].x)
				var d: Vector3 = h.person.global_position - b[0]
				if h.at > HitStop.At.OUT and h.at != HitStop.At.BACK:
					o["inside"] = maxf(o["inside"], minf(float(b[2]) - absf(d.dot(r)), float(b[3]) - absf(d.dot(b[1]))))
			if sorry and h.at == HitStop.At.ASK and h._t > 1.0 and not asked:
				asked = true
				(h.person.get_node("Sorry").get_meta("callback") as Callable).call(pt.p1())
			var want := h.at == HitStop.At.LOOK and h._t > 1.2 or h.at == HitStop.At.SWING and h._t > 0.9 or h.at == HitStop.At.NOD and h._t > 0.3 or h.at == HitStop.At.FIST and h._t > 1.0
			if want and not pics.has(h.at):
				pics[h.at] = true
				var p := h.person.global_position
				var side: Vector3 = (y.lane.right(AT) * 0.8 - f * 0.6).normalized() if h.at != HitStop.At.SWING and h.at != HitStop.At.NOD else (p - c.global_position).slide(Vector3.UP).normalized() * 0.7 + f * 0.9
				await _look(pt, p + side * 3.8 + Vector3.UP * 1.7, p + Vector3.UP * 1.0, "l14_hit_%d_%s" % [mind, HitStop.At.keys()[h.at].to_lower()])
	if h != null:
		o["steps"] = h.seen.map(func(k: int) -> String: return HitStop.At.keys()[k])
		o["settled"] = h.settled
		o["swings"] = h.swings
	o["dents"] = c.get_node("VanDamage").hits.filter(func(e: Array) -> bool: return int(e[0]) == 9).size() - before
	pt.log_line("mind %d at %.1f m/s, %.0f s: %s | %s | says %s | inside %.2f m, off the road %s, dents %d" % [mind, v, t, ", ".join(o["steps"]), o["settled"], " / ".join(o["said"]), o["inside"], o["off"], o["dents"]])
	pt.check(h != null, "he stops for it")
	pt.check(o["over"], "it ends, he drives on")
	pt.check(o["off"], "his car stands off the road meanwhile")
	pt.check(float(o["inside"]) < 0.05, "he walks through no car (%.2f m)" % o["inside"])
	pt.check(o["settled"] in end_at, "it ends as it should: %s" % o["settled"])
	return o


func run(pt: PlayTest) -> void:
	y = pt.boot.world.get_node("TrafficYard") as TrafficYard
	cam = Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	pt.boot.viewports[0].add_child(cam)
	y.names_on = false
	for e in y.traffic.entries:
		var c: TrafficCar = e["car"]
		if car == null and c.ends[0].key == "home" and c.ends[1].key == "mill" and c._kind() not in ["truck", "tanker", "tractor"]:
			car = c
			continue
		c.set_active(false)
	HitStop.on = true
	pt._ts_set(3.0)
	await pt.place_player(pt.p1(), y.lane.point(AT) + y.lane.right(AT) * 7.0 + Vector3.UP * 0.4, 0.0)
	await pt.place_player(pt.p2(), y.lane.point(AT) + y.lane.right(AT) * 9.0 + Vector3.UP * 0.4, 0.0)
	var only := OS.get_environment("L14_ONLY")
	var want := func(k: String) -> bool: return only == "" or k in only.split(",")
	var o := {}
	if want.call("mallet"):
		o = await _hit(pt, M.ARROGANT, 1.6, ["mallet"])
		pt.check(o["swings"] == 1 and o["dents"] == 1, "arrogant: one swing, one dent")
		var d := pt.camper().get_node("VanDamage")
		var keep: Dictionary = d.call("damage_state")
		d.call("restore", keep)
		pt.check(d.hits.any(func(e: Array) -> bool: return int(e[0]) == 9), "the dent is in the save")
		pt.check(car.wreck == TrafficCar.Wreck.NONE and car.scold == null, "an ordinary car again")
		var from := car._pos
		await pt.wait(5.0)
		pt.check(car._pos.distance_to(from) > 8.0, "and really drives (%.0f m)" % car._pos.distance_to(from))
	if want.call("gone"):
		o = await _hit(pt, M.AGGRESSIVE, 1.6, ["gone"], 60.0, true)
		pt.check(o["swings"] == 0 and "FIST" in o["steps"], "you get away: his fist, no mallet")
	if want.call("sorry"):
		o = await _hit(pt, M.PASSIVE, 1.6, ["sorry"], 60.0, false, true)
		pt.check(o["swings"] == 0 and o["dents"] == 0, "calm: no mallet")
	if want.call("wait"):
		o = await _hit(pt, M.CAREFUL, 5.0, ["wait"])
