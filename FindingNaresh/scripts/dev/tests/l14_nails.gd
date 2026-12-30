extends RefCounted
## List 14, points 44, 45 and 37. The wreck lies there, the van stands behind it with its flat, and the ordinary traffic
## plus a queue from both sides comes: for minutes no two vehicles' boxes may overlap, anywhere, and the queue drains.
## Then something runs across the road and the car in front brakes hard for it.

var pt: PlayTest
var c: Camper
var a: NailAccident
var lane: Route
var tr: Traffic
var hits := {}                   ## pair -> [ticks, worst m, where]
var _was := {}


func run(t: PlayTest) -> void:
	pt = t
	c = pt.camper()
	await pt.fresh_hands()
	a = pt.boot.world.get_node("RoadworksNails")
	lane = a.lane
	tr = pt.boot.builder.traffic
	(pt.get_tree().get_first_node_in_group("mood") as Mood).set_now(1.0)
	for j in tr.jams.duplicate():
		tr.drop_jam(j)
	var part := OS.get_environment("L14_PART")      # each part a launch of its own, side by side
	if part == "long":
		for go in maxi(1, int(OS.get_environment("L14_ROUNDS"))):
			await _long()
		return
	if part == "leaves":
		await _leaves()
		return
	if part != "scare":
		await _queue(part != "before")
	if part == "" or part == "scare":
		await _scare()


## `behind`: the van stands behind the nails, else just before them, as the user's did.
func _queue(behind: bool) -> void:
	pt.boot.story.flags["opening_puncture_done"] = true
	a.place(60.0)
	var i := Roadworks.AT + int((a._near + (24.0 if behind else -9.0)) / 2.0)
	var f := lane.forward(i)
	c.global_transform = Transform3D(Basis.looking_at(Vector3(f.x, 0, f.z), Vector3.UP), lane.point(i) - lane.right(i) * 2.0 + Vector3.UP * 0.8)
	c.linear_velocity = Vector3.ZERO
	c.set_parking_brake(true)
	await pt.place_player(pt.p1(), pt._on_ground(Roadworks.p(lane, a._near - 16.0, -9.0)), 0.0)
	await pt.look_at_point(pt.p1(), Roadworks.p(lane, a._near, 2.0, 1.0))
	var at := int(NailStop.at())
	var out: Array[TrafficCar] = []
	for e in tr.entries:
		var k: TrafficCar = e["car"]
		if k.route == lane and out.size() < 10 and k.body_half < 4.5:
			out.append(k)
		elif k.route == lane and k.spur == TrafficCar.Spur.NONE:
			k.put_away(tr.turnings["mill"], 25.0)      # nobody where the test puts its queue; they come back by themselves
	for k in out.size():
		var way := 1 if k % 2 == 0 else -1
		out[k].set_active(true)
		out[k].enter_lane(float(at - way * (48 + 9 * int(k / 2.0))), way, tr.turnings["home"], tr.turnings["mill"])
	var past := {}
	var stood := {}
	var worst := 0.0
	var t := 0.0
	var pics := 0
	while t < 100.0:
		await pt.wait(0.1)
		t += 0.1
		_overlaps(t)
		for k in out:
			var s := NailStop.along(k)
			if s > 30.0 and not past.has(k.name):
				past[k.name] = snappedf(t, 0.1)
		for e in tr.entries:
			var k: TrafficCar = e["car"]
			var here: bool = k.active and k.route == lane and not k.off_road() and absf(NailStop.along(k)) < 130.0
			stood[k] = float(stood.get(k, 0.0)) + 0.1 if here and k.speed < 0.3 else 0.0
			worst = maxf(worst, stood[k])
		if fmod(t, 15.0) < 0.1:
			pt.log_line("%s, %.0f s: past %d of %d, longest stand %.0f s, overlaps %s" % ["behind" if behind else "before", t, past.size(), out.size(), worst, hits])
		if t > 12.0 * (pics + 1) and pics < 2:
			pics += 1
			await pt.shot("l14_queue_%s_%d" % ["behind" if behind else "before", pics])
	pt.log_line("past %d of %d: %s; longest stand %.0f s" % [past.size(), out.size(), past, worst])
	for k in hits:
		pt.log_line("OVERLAP %s: %s" % [k, hits[k]])
	pt.check(past.size() == out.size(), "the queue drains: %d of %d past the wreck" % [past.size(), out.size()])
	pt.check(worst < 45.0, "nobody stands longer than 45 s (%.0f s)" % worst)
	pt.check(hits.is_empty(), "no two vehicles overlap in %.0f s (%d pairs)" % [t, hits.size()])


## The wheel is changed, somebody sits down and drives off, while cars go round from both sides: nobody drives into the
## van, and it gets away. The driver looks first, as a person does (`PlayTest.road_clear`).
func _leaves() -> void:
	pt.boot.story.flags["opening_puncture_done"] = true
	a.place(60.0)
	var gone := 0
	for go in 4:
		c.repair_all()
		c.fuel = 40.0
		var i := Roadworks.AT + int((a._near + [24.0, 14.0][go % 2]) / 2.0)
		var f := lane.forward(i)
		c.global_transform = Transform3D(Basis.looking_at(Vector3(f.x, 0, f.z), Vector3.UP), lane.point(i) - lane.right(i) * 2.0 + Vector3.UP * 0.8)
		c.linear_velocity = Vector3.ZERO
		c.set_parking_brake(true)
		await pt.place_player(pt.p1(), pt._on_ground(Roadworks.p(lane, a._near - 16.0, -9.0)), 0.0)
		var at := int(NailStop.at())
		var n := 0
		for e in tr.entries:
			var k: TrafficCar = e["car"]
			if k.route != lane or k.body_half > 4.5 or n >= 8:
				continue
			var way := 1 if n % 4 == 0 else -1
			k.set_active(true)
			k.enter_lane(float(at - way * (44 + 9 * n)), way, tr.turnings["home"], tr.turnings["mill"])
			n += 1
		await pt.wait(12.0 + 1.5 * go)
		var before := c.global_position
		var dents: int = c.get_node("VanDamage").hits.size()
		hits.clear()
		await pt.seat_p1_driver()
		if not c.engine_on:
			c.toggle_engine()
		c.set_parking_brake(false)
		var looked := await pt.road_clear(25.0)
		var ad := PlayTest.AutoDriver.new(pt, lane, c)
		ad.lane = -2.0
		ad.careful = true
		var t := 0.0
		while t < 40.0 and c.global_position.distance_to(before) < 70.0:
			await pt.get_tree().physics_frame
			t += 1.0 / 60.0
			ad.step(12.0 if go < 2 else 25.0)
			if int(t * 60.0) % 6 == 0:
				_overlaps(t)
		ad.release()
		var with_van := hits.keys().filter(func(k: String) -> bool: return "van" in k)
		var bad: int = c.get_node("VanDamage").hits.size() - dents
		pt.log_line("go %d: looked %.1f s, %.0f m in %.0f s, dents %d, overlaps %s" % [go, looked, c.global_position.distance_to(before), t, bad, hits])
		gone += 1 if t < 40.0 and bad == 0 and with_van.is_empty() else 0
		pt.p1().exit_vehicle()
	pt.check(gone == 4, "off after the wheel change, nobody drives into the van: %d of 4" % gone)


## The van follows a car: something crosses, the car stands on its brakes and gets going again.
func _scare() -> void:
	Roadworks.spilled = false
	NailStop.pending = false
	hits.clear()
	var sc := pt.boot.world.get_node("RoadScare") as RoadScare
	tr.flow = false
	var out: Array[TrafficCar] = []
	for e in tr.entries:
		var k: TrafficCar = e["car"]
		if k.route == lane and out.size() < 3 and k.body_half < 2.6 and k.temper == TrafficCar.Temper.NORMAL:
			out.append(k)
		elif k.route == lane:
			k.put_away(tr.turnings["mill"], 999.0)
	for kind in RoadScare.What.size():
		var from := Roadworks.AT + 60
		for k in out.size():
			out[k].set_active(true)
			out[k].enter_lane(float(from - 13 * k), 1, tr.turnings["home"], tr.turnings["mill"])
			out[k].speed = 11.0
		var i := from - 48
		var f := lane.forward(i)
		c.global_transform = Transform3D(Basis.looking_at(Vector3(f.x, 0, f.z), Vector3.UP), lane.point(i) - lane.right(i) * 2.0 + Vector3.UP * 0.8)
		c.set_parking_brake(true)
		var car := out[0]
		await pt.place_player(pt.p1(), pt._on_ground(lane.point(from + 20) + lane.right(from + 20) * 6.5), 0.0)
		await pt.wait(1.0)
		sc.begin(car, kind)
		var top := car.speed
		var hard := 0.0
		var stopped := -1.0
		var on_again := false
		var lit := false
		var near := INF
		var pic := false
		var t := 0.0
		while t < 9.0:
			await pt.physics_frames(3)
			t += 0.05
			_overlaps(t)
			hard = maxf(hard, car._dec)
			lit = lit or car._braking
			if stopped < 0.0 and car.speed < 0.1:
				stopped = t
			on_again = on_again or (stopped > 0.0 and car.speed > 3.0)
			if sc.thing != null:
				var d := sc.thing.global_position - car._pos
				if absf(d.dot(car._heading.cross(Vector3.UP))) < car.half_width + 0.3:
					near = minf(near, d.dot(car._heading) - car.body_half)
				if not pic and absf(sc._x) < 0.6:
					pic = true
					await pt.look_at_point(pt.p1(), (car._pos + sc._mid) * 0.5 + Vector3.UP * 0.6)
					await pt.shot("l14_scare_%d" % kind)
		pt.log_line("%s: from %.1f m/s, brakes %.1f m/s2, stands after %.1f s, %.1f m short of it, tracks %d" % [RoadScare.What.keys()[kind], top, hard, stopped, near, sc._tracks.size()])
		pt.check(hard > 4.0 and stopped > 0.0 and lit, "%s: the car brakes hard, brake lights on" % RoadScare.What.keys()[kind])
		pt.check(near > 0.2, "and does not run it over (%.1f m)" % near)
		pt.check(on_again, "and drives on after it")
	for k in hits:
		pt.log_line("OVERLAP %s: %s" % [k, hits[k]])
	pt.check(hits.is_empty(), "nobody behind drives into it (%d)" % hits.size())


## Long after the wheel change: the van has left and drives on, the ordinary traffic and a queue from both sides go round
## the wreck for 3 minutes, trucks among them, and the Lorry comes up from behind on its way to its track, which leaves the
## lane right there (whole run of 17.31, 2026-12-30: both ways shut for minutes). L14_AT: where the nails lie.
func _long() -> void:
	randomize()
	pt.boot.story.flags["opening_puncture_done"] = true
	var s0 := float(OS.get_environment("L14_AT")) if OS.get_environment("L14_AT") != "" else [47.0, 60.0, 71.5, 20.0, -40.0].pick_random() as float
	if a.state == NailAccident.Is.DONE:      # a second round
		s0 = Roadworks.centre
		for p in [pt.p1(), pt.p2()]:
			if p.seat != null:
				p.exit_vehicle()
	hits.clear()
	a.place(s0)
	var lo := pt.boot.world.get_node("Lorry") as Lorry
	var at := int(NailStop.at())
	pt.log_line("long: nails at %.1f (sample %d), the Lorry's track leaves the lane at %.0f m" % [s0, at, float(lo.last - at) * 2.0])
	var i := Roadworks.AT + int((a._near + 24.0) / 2.0)
	var f := lane.forward(i)
	c.repair_all()
	c.fuel = 40.0
	c.global_transform = Transform3D(Basis.looking_at(Vector3(f.x, 0, f.z), Vector3.UP), lane.point(i) - lane.right(i) * 2.0 + Vector3.UP * 0.8)
	c.linear_velocity = Vector3.ZERO
	c.set_parking_brake(true)
	await pt.place_player(pt.p1(), pt._on_ground(Roadworks.p(lane, a._near - 12.0, -11.0)), 0.0)
	var out: Array[TrafficCar] = []
	var trucks := 0
	for big in [true, false]:
		for e in tr.entries:
			var k: TrafficCar = e["car"]
			if k.route != lane or (k.body_half > 2.6) != big or out.size() >= (2 if big else 10):
				continue
			out.append(k)
			trucks += 1 if big else 0
	out.shuffle()
	for e in tr.entries:
		var k: TrafficCar = e["car"]
		if k.route == lane and not k in out and k.spur == TrafficCar.Spur.NONE:
			k.put_away(tr.turnings["mill"], 25.0)
	for k in out.size():
		var way := 1 if k % 2 == 0 else -1
		out[k].set_active(true)
		out[k].enter_lane(float(at - way * (48 + 12 * int(k / 2.0))), way, tr.turnings["home"], tr.turnings["mill"])
		out[k].speed = 8.0            # a file that rolls up, nobody dropped in at full speed behind another
	pt.log_line("long: %d in the queue, %d of them big" % [out.size(), trucks])
	lo.reset()                       # it comes by itself, when the van drives off past its track
	lo._look_again = 0.0
	pt.p2().enter_seat(c, c.seat_nodes["passenger"], "passenger")
	var came := ""
	var past := {}
	var stood := {}
	var said := {}
	var worst := 0.0
	var who := ""
	var ad: PlayTest.AutoDriver = null
	var t := 0.0
	var leaves := 2.0 + randf() * 8.0
	while t < leaves + 180.0 and worst < 45.0:
		if ad == null and t > leaves:
			await pt.seat_p1_driver()
			if not c.engine_on:
				c.toggle_engine()
			c.set_parking_brake(false)
			pt.log_line("long: %.0f s, the van sets off after a look of %.1f s" % [t, await pt.road_clear(8.0)])
			ad = PlayTest.AutoDriver.new(pt, lane, c)
			ad.lane = -2.2
			ad.careful = true
		for k in 6:
			await pt.get_tree().physics_frame
			if ad != null:
				# briskly past the Lorry's track, then slowly on: never so far that the cars at the nails fall asleep
				ad.step(35.0 if c.global_position.distance_to(a.global_position) < 450.0 else 18.0 if c.global_position.distance_to(a.global_position) < 900.0 else 0.0)
		t += 0.1
		if came == "" and lo.phase != Lorry.Phase.PARKED:
			came = "at %.0f s from %.0f m after the nails, the van at %.0f m" % [t, NailStop.along(lo), Roadworks.where(lane, c.global_position).x - s0]
			pt.log_line("long: the Lorry comes " + came)
		_overlaps(t)
		for k in TrafficCar._all:
			var s := NailStop.along(k)
			if k in out and (s > 30.0 or k.spur != TrafficCar.Spur.NONE) and not past.has(k.name):
				past[k.name] = snappedf(t, 0.1)
			var here: bool = k.active and k.visible and k.route == lane and not k.off_road() and absf(s) < 130.0
			stood[k] = float(stood.get(k, 0.0)) + 0.1 if here and k.speed < 0.3 else 0.0
			if stood[k] > worst:
				worst = stood[k]
				who = k.name
			if stood[k] > 25.0 and t - float(said.get("t", -99.0)) > 20.0:
				said["t"] = t
				_print_all(t, stood)
				await pt.shot("l14_long_stand")
	ad.release()
	if worst >= 45.0:
		_print_all(t, stood)
	pt.log_line("LONG past %d of %d, longest stand %.0f s (%s), Lorry %s, passed %s" % [past.size(), out.size(), worst, who, Lorry.Phase.keys()[lo.phase], past])
	for k in hits:
		pt.log_line("OVERLAP %s: %s" % [k, hits[k]])
	pt.check(past.size() == out.size(), "everybody gets past the wreck: %d of %d" % [past.size(), out.size()])
	pt.check(lo.phase == Lorry.Phase.PARKED or lo.phase == Lorry.Phase.DONE, "the Lorry gets to its track, if it came (%s)" % Lorry.Phase.keys()[lo.phase])
	pt.check(worst < 45.0, "nobody stands longer than 45 s (%.0f s, %s)" % [worst, who])
	pt.check(hits.is_empty(), "no two vehicles overlap (%d pairs)" % hits.size())


func _print_all(t: float, stood: Dictionary) -> void:
	var near := TrafficCar._all.filter(func(k: TrafficCar) -> bool: return k.active and k.visible and k.route == lane and absf(NailStop.along(k)) < 130.0)
	near.sort_custom(func(p: TrafficCar, q: TrafficCar) -> bool: return p.progress < q.progress)
	pt.log_line("STANDING at %.0f s, turn_way %d gone %d, van v %.1f" % [t, NailStop._turn_way, NailStop._gone, c.linear_velocity.length()])
	for k: TrafficCar in near:
		var n := k.nails
		pt.log_line("   m %.0f lat %.1f %s stood %.0f %s%s | %s | hits4 %s lead %s" % [(k.progress - NailStop.at()) * 2.0, Roadworks.where(lane, k._pos).y, k.name, stood.get(k, 0.0), _say(k),
			" LORRY %s out %.1f" % [Lorry.Phase.keys()[(k as Lorry).phase], (k as Lorry)._out] if k is Lorry else "",
			"goes %s asked %.0f stood_t %.0f van_leaves %s line %s beside %s" % [n._goes, n._asked, n._stood_t, n._van_leaves(), n._van_on_line(), n._van_beside(NailStop.along(k))] if n != null and n.wheel and n.plan == NailStop.Plan.ROUND else "-",
			k._hits(k._probe_pose(4.0), Vector3(k._probe_width(), 1.1, 4.0), false).map(func(q: Node3D) -> String: return q.name), k._lead.name if is_instance_valid(k._lead) else "-"])


## Every pair of vehicles on the whole map, the van and the wreck too: their real boxes, 10 cm of paint allowed.
func _overlaps(t: float) -> void:
	var boxes := []
	for k in TrafficCar._all:
		if k.active and k.visible and k.spur != TrafficCar.Spur.AWAY:
			boxes.append([k.name, k._pos, Vector2(k._heading.x, k._heading.z).normalized(), k.body_half, k.half_width, k])
	var n := -c.global_basis.z
	boxes.append(["van", c.global_position + n * TrafficCar.VAN_MID, Vector2(n.x, n.z).normalized(), TrafficCar.VAN_HALF, 1.0, null])
	for x in boxes.size():
		for y in range(x + 1, boxes.size()):
			var p: Array = boxes[x]
			var q: Array = boxes[y]
			if (p[1] as Vector3).distance_squared_to(q[1]) > 150.0:
				continue
			var deep := _deep(p, q)
			if deep < 0.1:
				continue
			var key := "%s+%s" % [p[0], q[0]]
			if not hits.has(key):
				hits[key] = [0, 0.0, "t %.0f %s | %s" % [t, _say(p[5]), _say(q[5])]]
			hits[key][0] += 1
			hits[key][1] = maxf(hits[key][1], snappedf(deep, 0.01))


func _say(k: TrafficCar) -> String:
	if k == null:
		return "van"
	return "s %.0f way %d v %.1f wheel %s over %d turn %.1f spur %d wreck %d pass %s dodge %.1f far %s" % [NailStop.along(k), k.direction, k.speed, k.nails != null and k.nails.wheel, k._over, k._turn, k.spur, k.wreck, not k._pass.is_empty(), k._dodge, k._far]


## m two boxes go into each other (least of the four axes), below 0: apart.
func _deep(p: Array, q: Array) -> float:
	var d := Vector2((q[1] as Vector3).x - (p[1] as Vector3).x, (q[1] as Vector3).z - (p[1] as Vector3).z)
	var least := INF
	for ax: Vector2 in [p[2], (p[2] as Vector2).orthogonal(), q[2], (q[2] as Vector2).orthogonal()]:
		var r := 0.0
		for b: Array in [p, q]:
			r += float(b[3]) * absf(ax.dot(b[2])) + float(b[4]) * absf(ax.dot((b[2] as Vector2).orthogonal()))
		least = minf(least, r - absf(d.dot(ax)))
	return least
