extends RefCounted
## Run undrawn (slotq.sh). The van and the oncoming traffic on P1's way (List 16, 1): the bends between the station and the second jam, and the turn
## across the road into P2's drive. Run parts side by side, L16_ONLY:
##   ROAD   L16_ROUNDS (5) times down the stretch 230 to 330 of home_lane in ordinary traffic: nobody meets head-on
##   TURN   L16_FROM..L16_TO of 12 cases before P2's drive, one coming towards it: up the drive within 60 s, no dents
##   PASS   a fast one from behind goes past the standing van with 0.3 m to spare: no crash (plant `passing_rams`)
## Plants: `driver_cuts` (the test driver aims through the bends as before), `turn_locked` (the oncoming one waits for ever).

var pt: PlayTest
var van: Camper
var lane: Route
var tr: Traffic


func run(p_: PlayTest) -> void:
	pt = p_
	van = pt.camper()
	lane = pt.boot.builder.network.road("home_lane")
	tr = pt.boot.builder.traffic
	pt.plain_e = true
	await pt.seat_p1_driver()
	van.fuel = 40.0
	var only := OS.get_environment("L16_ONLY")
	if only == "" or only == "ROAD":
		await _road()
	if only == "" or only == "PASS":
		await _drives_past()
	if only == "" or only == "TURN":
		await _turns()


func _num(what: String, or_else: int) -> int:
	var v := OS.get_environment(what)
	return int(v) if v != "" else or_else


func _put(i: int, side: float, yaw := 0.0) -> void:
	var f := lane.forward(i)
	van.freeze = false
	van.global_transform = Transform3D(Basis(Vector3.UP, atan2(-f.x, -f.z) - yaw), lane.point(i) + lane.right(i) * side + Vector3.UP * 0.7)
	van.linear_velocity = Vector3.ZERO
	van.angular_velocity = Vector3.ZERO
	van.snap_visuals()
	van.engine_on = true
	van.gearbox.manual = false       # once it stood there in neutral
	van.fuel = 40.0


## m right of the road's middle that the van's right side reaches, nose and tail; and where.
func _reach() -> Array:
	var best := -99.0
	var at := 0
	for z: float in [-3.95, 2.9]:
		var p := van.global_transform * Vector3(1.12, 0.0, z)
		var n := lane.nearest(p.x, p.z)
		var i := int(n["index"])
		var m := (p - lane.point(i)).dot(lane.right(i))
		if m > best:
			best = m
			at = i
	return [best, at]


func _hits() -> int:
	return van.get_node("VanDamage").hits.size()


# --- the bends

func _road() -> void:
	seed(_num("L16_SEED", 1))
	var rounds := _num("L16_ROUNDS", 5)
	var head_on := 0
	for r in rounds:
		van.set_parking_brake(true)
		for e in tr.entries:             # put down right before a fast one it was hit from behind
			var c: TrafficCar = e["car"]
			if c.route == lane and c.direction == 1 and c.progress > 150 and c.progress < 232:
				c.put_away(tr.turnings["home"], 60.0)
		_put(225, -2.0)
		await pt.wait(0.4)
		await pt.road_clear(20.0)
		van.set_parking_brake(false)
		var crashes := [0, ""]
		var over := {}
		var most := [-99.0, 0]
		var shot := [false]
		var was := {}
		var look := func() -> bool:
			var e := _reach()
			var b := int(e[1]) / 10 * 10
			if not over.has(b):
				pt.log_line("  at %d, %.0f km/h: right side %.1f m over the middle" % [e[1], pt.kmh(), e[0]])
			over[b] = maxf(float(over.get(b, -99.0)), float(e[0]))
			if float(e[0]) > float(most[0]):
				most[0] = e[0]
				most[1] = e[1]
			for k: TrafficCar in TrafficCar._all:
				if k.visible and k.active and k.direction == -1 and k.wreck != TrafficCar.Wreck.NONE and k._pos.distance_to(van.global_position) < 14.0 and not was.has(k):
					was[k] = true
					crashes[0] += 1
					crashes[1] = pt._car_says(k)
			return false
		var s := await pt.drive_until(lane, 332, look, 60.0)
		var line := ""
		for b: int in over:
			line += " %d:%.1f" % [b, over[b]]
		pt.log_line("round %d, %.0f s: the van's right side, m over the middle:%s" % [r, s, line])
		head_on += int(crashes[0])
		pt.check(int(crashes[0]) == 0, "round %d: nobody meets the van head-on (%s)" % [r, crashes[1]])
		pt.check(float(most[0]) < 0.0, "round %d: the van stays on its own side (%.1f m over the middle at %d)" % [r, most[0], most[1]])
		pt.check(van.global_position.distance_to(lane.point(330)) < 30.0, "round %d: it gets to the second junction" % r)
	pt.log_line("RESULT road: %d head-on in %d rounds" % [head_on, rounds])


# --- past the standing van

func _drives_past() -> void:
	var at := 500                    # the straightest bit before P2's drive
	var least := INF
	for i in range(480, 580):
		var bend := lane.forward(i - 8).angle_to(lane.forward(i + 8)) + lane.forward(i - 4).angle_to(lane.forward(i + 4))
		if bend < least:
			least = bend
			at = i
	for e in tr.entries:
		(e["car"] as TrafficCar).put_away(tr.turnings["home"], 240.0)
	var c: TrafficCar = pt.boot.world.get_node("FastCar2")
	van.set_parking_brake(true)
	_put(at, 1.12 + 0.3 - (c.lane_offset - c.half_width))
	await pt.wait(1.0)
	var before := _hits()
	c.enter_lane(float(at) - 20.0, 1, tr.turnings["home"], tr.turnings["mill"])
	c.speed = 20.0
	var spare := INF
	var top := 0.0
	var by := false
	for n in 480:
		await pt.get_tree().physics_frame
		var l := van.to_local(c._pos)
		if absf(l.z) < 3.0:
			spare = minf(spare, -l.x - 1.12 - c.half_width)
			top = maxf(top, c.speed)
		by = by or (l.z < -12.0 and c.wreck == TrafficCar.Wreck.NONE)
		if by or c.wreck != TrafficCar.Wreck.NONE:
			break
	pt.log_line("drives past at %d (bend %.3f): %.2f m beside the van, %.1f m/s" % [at, least, spare, top])
	pt.check(by and top > 12.0 and spare > 0.05 and spare < 0.4, "a fast one drives past the standing van, %.2f m to spare" % spare)
	pt.check(_hits() == before, "and leaves no dent (%d)" % (_hits() - before))
	c.put_away(tr.turnings["home"], 240.0)


# --- the turn

var _watch_on := false


## Whoever comes up fast behind the standing van: does he see it?
func _watch_behind() -> void:
	while _watch_on:
		await pt.wait(0.25)
		for k: TrafficCar in TrafficCar._all:
			var m := k._along_to(van) if k.visible and k.active and k.route == lane and k.direction == 1 else -1.0
			if m > 0.0 and m < 60.0 and k.speed > 8.0 and k._pos.distance_to(van.global_position) < 65.0:
				pt.log_line("  behind, %.0f m: %.1f m/s, lead %s for %.1f s, notice %.1f, over %d; van %.1f m to his left, nose %.2f right" % [m, k.speed,
					k._lead.name if is_instance_valid(k._lead) else "nobody", k._lead_t, k._notice, k._over, k._side_of(van), (-van.global_basis.z).dot(k._heading.cross(Vector3.UP))])


## L16_TRACE=1: twice a second where the van is, what it touches and who stands near (off the turn's line, over the road's middle).
func _trace(path: Route) -> void:
	var touched := {}
	var n := 0
	while _watch_on:
		await pt.get_tree().physics_frame
		n += 1
		var st := PhysicsServer3D.body_get_direct_state(van.get_rid())
		for i in st.get_contact_count():
			var o := st.get_contact_collider_object(i) as Node
			if o != null and not touched.has(o):
				touched[o] = true
				pt.log_line("  TOUCH %s at %s of the van, which is at %s" % [o.get_path(), van.to_local(st.get_contact_collider_position(i)), van.global_position])
		if n % 30 != 0:
			continue
		var on := path.nearest(van.global_position.x, van.global_position.z)
		var r := lane.nearest(van.global_position.x, van.global_position.z)
		var ri := int(r["index"])
		var near := ""
		for k: TrafficCar in TrafficCar._all:
			if k.visible and k.active and k._pos.distance_to(van.global_position) < 14.0:
				var l := van.to_local(k._pos)
				near += " | %s way %d ahead %.1f right %.1f, %.1f m/s, dodge %.1f, wait %.1f, gap %.1f, back %s, pass %s" % [k.name, k.direction, -l.z, l.x, k.speed, k._dodge, k._wait_t, k._lead_gap, k._backing, not k._pass.is_empty()]
		pt.log_line("  van line %d off %.1f, road %d right %.1f, nose %.2f right, %.1f km/h, wheels %.2f, brake %s%s" % [on["index"], on["dist"], ri,
			(van.global_position - lane.point(ri)).dot(lane.right(ri)), (-van.global_basis.z).dot(lane.right(ri)), pt.kmh(), van._steer, van.parking_brake, near])


func _turns() -> void:
	seed(_num("L16_SEED", 1))
	var up0 := pt.p2_drive_path()
	var turn_i: int = up0["turn_i"]
	pt.log_line("P2's drive leaves the road at %d" % turn_i)
	var good := 0
	var from := _num("L16_FROM", 0)
	var to := _num("L16_TO", 12)
	for k in range(from, to):
		var middle := k % 2 == 1                       # half over the middle, its nose already in his lane
		var blink := (k / 2) % 2 == 1
		var far: float = [16.0, 35.0, 70.0][k / 4]     # m from his nose to the van's as he comes
		for e in tr.entries:
			var c: TrafficCar = e["car"]
			if c.route == lane and c.progress > turn_i - 70 and c.progress < turn_i + 110 or c.spur != TrafficCar.Spur.NONE:
				c.put_away(tr.turnings["home"], 240.0)
		van.set_parking_brake(true)
		_put(turn_i - 6, 0.3 if middle else -2.0, 0.3 if middle else 0.0)
		van.indicator = 0
		van.reset_physics_interpolation()
		await pt.wait(0.8)
		if blink:
			await pt.tap(KEY_PERIOD, 0.2)
			await pt.wait(0.3)
		pt.check(van.indicator == (1 if blink else 0), "case %d: the indicator is %s" % [k, "on" if blink else "off"])
		var before := _hits()
		var mind := k * 2 % 5
		var cars: Array[TrafficCar] = []
		var at := float(turn_i - 6) + (far + 6.0) / Route.SAMPLE_SPACING
		# two come towards it, one comes up behind it
		for n in 3:
			# near the middle a wide slow one comes (SlowCar4, as in the whole run that locked): it can't slip past
			var c: TrafficCar = pt.boot.world.get_node("SlowCar4") if n == 0 and middle else tr.entries[[1, 2, 3][n]]["car"]
			c.mind = ((mind + n) % 5) as TrafficCar.Mind
			c.set_temper(c.temper)
			if n < 2:
				c.enter_lane(at + 9.0 * n, -1, tr.turnings["home"], tr.turnings["mill"])
				c.speed = minf(13.0, far / 2.6)      # he appears out of nothing: slow enough that anybody could still brake
			else:
				c.enter_lane(float(turn_i - 6) - 25.0, 1, tr.turnings["home"], tr.turnings["mill"])
				c.speed = 10.0
			cars.append(c)
		await pt.wait(2.5)                              # it waits there, foot on the brake
		pt.log_line("case %d, %s, %s, %.0f m, %s: %s" % [k, "near the middle" if middle else "in its lane", "blinks" if blink else "no blinker", far,
			TrafficCar.Mind.keys()[mind], pt._car_says(cars[0])])
		if k == from + 1:
			await pt.shot("l16_turn_wait")
		van.set_parking_brake(false)
		var t0 := Engine.get_physics_frames()
		var up := pt.p2_drive_path()
		_watch_on = true
		_watch_behind()
		if _num("L16_TRACE", 0) > 0:
			_trace(up["path"])
		await pt.turn_up_p2_drive(up)
		_watch_on = false
		var s := float(Engine.get_physics_frames() - t0) / 60.0
		var there := van.global_position.distance_to(up["top"]) < 7.0
		var dents := _hits() - before
		good += 1 if there and dents == 0 and s < 60.0 else 0
		pt.check(there and s < 60.0, "case %d: up P2's drive in %.0f s (%.1f m from its top)" % [k, s, van.global_position.distance_to(up["top"])])
		pt.check(dents == 0, "case %d: no dents (%d)" % [k, dents])
		for c in cars:
			c.put_away(tr.turnings["home"], 240.0)
	pt.log_line("RESULT turn: %d of %d" % [good, to - from])
