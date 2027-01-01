extends RefCounted
## The bathtub down the long slide (world/LongSlide.gd), with the players' own keys: in at the top, over the road three times,
## the end; off at a run; the van under the first jump; what the drivers say. Drawn it takes pictures.
## PART=ride+roof+cars+again+drive runs only these ("drive": the van's own way down, to compare; only by name).

var pt
var s: LongSlide
var t: Bathtub
var p: PlayerRig
var _down := {}


func run(test) -> void:
	pt = test
	p = pt.p1()
	s = pt.boot.world.get_node_or_null("LongSlide")
	pt.check(s != null and s.crossings.size() == 3, "the slide crosses the road three times %s" % [s.crossings if s != null else []])
	if s == null:
		return
	t = s.tub
	await pt.wait(1.0)
	var want := OS.get_environment("PART")
	for part: String in ["ride", "roof", "cars", "again", "drive"]:
		if want == "" and part != "drive" or part in want.split("+"):
			pt.log_line("---- " + part)
			await call("_" + part)
			_up()
	pt.check(t.lifted_out == 0, "never under the ground (%d)" % t.lifted_out)


func _hold(k: Key, on: bool) -> void:
	if _down.get(k, false) != on:
		_down[k] = on
		pt.key(k, on)


func _up() -> void:
	for k in _down.keys():
		_hold(k, false)


func _get_in() -> void:
	await pt.place_player(p, t.global_position + t.global_basis.x * 1.35 + Vector3.UP * 0.2, 0.0)
	await pt.look_at_point(p, t.global_position + Vector3.UP * 0.45)
	await pt.wait(0.2)
	pt.log_line("at the tub: '%s'" % p.prompt_text)
	await pt.tap(KEY_E)


## Steers for the middle a little ahead, like a person: late, and not for small things.
func _ride_to(z_end: float, max_s: float, pics := false) -> Dictionary:
	var r := {"t": 0.0, "top": 0.0, "air": [], "over": [], "off": 0.0, "slow": 0.0}
	var was_z := t.global_position.z
	var air := 0.0
	var n := 0
	var shots := [[1560.0, "a"], [s.crossings[0] - 9.0, "b"], [s.crossings[0], "c"], [s.crossings[1] - 1.0, "d"], [s.crossings[2] - 1.0, "e"]]
	while r["t"] < max_s and p.bench == t:
		await pt.get_tree().physics_frame
		n += 1
		r["t"] += 1.0 / 60.0
		var at := t.global_position
		var v := t.linear_velocity.length()
		r["top"] = maxf(r["top"], v)
		r["slow"] += 1.0 / 60.0 if v < 1.0 else 0.0
		r["off"] = maxf(r["off"], absf(at.x - s.middle(at.z).x))
		if t.air_t > 0.0:
			air = t.air_t
		elif air > 0.0:
			if air > 0.3:
				(r["air"] as Array).append(snappedf(air, 0.01))
			air = 0.0
		for k in s.crossings.size():
			if was_z < s.crossings[k] and at.z >= s.crossings[k]:
				(r["over"] as Array).append("%.1f s: %.1f m over the road, %.1f m/s" % [r["t"], at.y - s.road_y[k], v])
		was_z = at.z
		if n % 120 == 0:
			pt.log_line("  %.0f s: z %.1f, %.1f m beside, %.2f over the snow, %.1f m/s, yaw %.0f, grounded %s" % [r["t"], at.z, at.x - s.middle(at.z).x,
				at.y - LongSlide.ground(at.x, at.z), v, t.global_rotation_degrees.y, t.grounded])
		if n % 4 == 0:
			var to := s.middle(minf(at.z + 5.0 + v * 0.7, LongSlide.TO - 1.0)) - at
			var f := -t.global_basis.z
			var turn := wrapf(atan2(-f.x, -f.z) - atan2(-to.x, -to.z), -PI, PI)      # + = it points too far left
			_hold(KEY_D, turn > 0.10)
			_hold(KEY_A, turn < -0.10)
			_hold(KEY_W, v < 3.0)
		if pics and not shots.is_empty() and at.z > float(shots[0][0]):
			var tag: String = shots.pop_front()[1]
			await pt.shot("m1_tub_%s" % tag)
			if tag in ["b", "c"]:
				await pt.obs_shot("m1_tub_%s_side" % tag, t.global_position + Vector3(-11, 1.5, 9), t.global_position)
		if at.z > z_end:
			break
	_up()
	return r


func _ride() -> void:
	if DisplayServer.get_name() != "headless":
		await pt.obs_shot("m1_tub_top", t.global_position + Vector3(-2.6, 1.7, -2.4), t.global_position + Vector3(0, 0.3, 0.4))
		await pt.obs_shot("m1_tub_run", s.middle(1700) + Vector3(-75, 30, 45), s.middle(1660))
	await _get_in()
	pt.check(p.bench == t, "E: in the bathtub")
	await pt.wait(0.3)
	var r := await _ride_to(LongSlide.TO - 14.0, 60.0, DisplayServer.get_name() != "headless")
	pt.log_line("down in %.1f s, top %.1f m/s, flights %s, %.1f m off the middle at most, stood %.1f s, spins %d, bounces %d\n  %s" % [r["t"], r["top"], r["air"], r["off"], r["slow"], t.spins, t.bounces, "\n  ".join(r["over"])])
	pt.check(p.bench == t and t.global_position.z > LongSlide.TO - 15.0, "from the top to the bottom, still in it (z %.0f)" % t.global_position.z)
	pt.check((r["over"] as Array).size() == 3, "over all three roads")
	pt.check(r["slow"] < 3.0, "never stuck (%.1f s slower than a walk)" % r["slow"])
	var n := 0
	while t.linear_velocity.length() > 3.5 and n < 900:
		n += 1
		await pt.get_tree().physics_frame
	pt.log_line("runs out to %s" % t.global_position)
	await pt.tap(KEY_SPACE)
	pt.check(p.bench == null, "jump: out of it")
	await pt.wait(1.5)
	pt.check(p.global_position.y > Landscape.ground(p.global_position.x, p.global_position.z) - 0.15, "on the snow, not in it")
	# and out of it at full speed
	t.put(Transform3D(Basis(Vector3.UP, PI), s.middle(1560) + Vector3.UP * 0.1))
	await _get_in()
	t.linear_velocity = Vector3(0, -2, 12)
	t._was = t.linear_velocity
	await pt.wait(0.3)
	await pt.tap(KEY_SPACE)
	pt.check(p.bench == null, "out of it at 12 m/s")
	await pt.wait(2.5)
	pt.check(p.knocked_t <= 0.0, "and up again")


## The van stands under the first jump: fast it flies over, slow it comes down on the roof and off over the glass.
func _roof() -> void:
	var z := s.crossings[0]
	var hits := [0]
	var heard := func(_v: Camper, _h: float) -> void: hits[0] += 1
	t.van_roof.connect(heard)
	await pt.van_to(Vector3(s.middle(z).x - 1.0, 0, z))
	var van: Camper = pt.camper()
	var roof := van.global_position.y + 2.7 - s.road_y[0]
	for v: float in [16.0, 11.5, 10.5, 9.0]:
		hits[0] = 0
		t.put(Transform3D(Basis(Vector3.UP, PI), s.middle(z - 16.0) + Vector3.UP * 0.1))
		await _get_in()
		t.linear_velocity = Vector3(0, -0.5, v)
		t._was = t.linear_velocity
		var low := INF
		var shot := false
		for i in 300:
			await pt.get_tree().physics_frame
			if absf(t.global_position.z - z) < 1.5:
				low = minf(low, t.global_position.y - s.road_y[0])
				if not shot and DisplayServer.get_name() != "headless":
					shot = true
					await pt.obs_shot("m1_tub_roof%d" % int(v), van.global_position + Vector3(-9, 3.0, 9), van.global_position + Vector3.UP * 2.0)
			if i > 150 and t.linear_velocity.length() < 1.0:
				break
		var l := van.to_local(t.global_position)
		pt.log_line("%.1f m/s at the heap: %.1f m over the road (roof %.1f), on the roof %d times, ends %s from the van, %.1f m/s, P1 %s, snow on the glass %s" % [v, low, roof, hits[0], l.snapped(Vector3.ONE * 0.1), t.linear_velocity.length(), "in it" if p.bench == t else "out", van.has_node("RoofSnow")])
		pt.check(not (absf(l.x) < 1.2 and absf(l.z) < 3.2), "%.1f m/s: it does not stay on or in the van" % v)
		if v == 16.0:
			pt.check(hits[0] == 0 and low > roof, "fast: clean over the van")
		if p.bench == t:
			await pt.tap(KEY_F)
		await pt.wait(1.5)
		if hits[0] > 0:
			_landed += 1
	t.van_roof.disconnect(heard)
	pt.check(_landed > 0, "slower it lands on the roof (%d of 3)" % _landed)

var _landed := 0


func _cars() -> void:
	RoadTalk.luck = 0.0
	var car: TrafficCar = null
	for c: TrafficCar in pt.get_tree().get_nodes_in_group("traffic_car"):
		if c.active and c.visible and c.wreck == TrafficCar.Wreck.NONE and car == null:
			car = c
	pt.check(car != null, "there is a car")
	if car == null:
		return
	var f := car._heading
	var at := car._pos + f * 24.0 + f.cross(Vector3.UP) * 9.0
	at.y = Landscape.ground(at.x, at.z) + 0.3
	t.put(Transform3D(Basis.looking_at(f, Vector3.UP), at))
	s.met.clear()
	await _get_in()
	t.linear_velocity = f * 7.0
	t._was = t.linear_velocity
	var before := s.greeted
	await pt.wait(1.5)
	pt.check(s.greeted > before, "a driver who sees the tub reacts (%d), says: %s" % [s.greeted - before, CarBubble.read(s.met.keys()[0]) if not s.met.is_empty() else "-"])
	await pt.tap(KEY_E)


func _again() -> void:
	if p.bench != null:                # still in it from the part before
		t.stand(p)
	# both up by the house with their backs to the slide, the tub where a ride ends
	for k in 2:
		var at := Vector3(-228.0 + 3.0 * k, 0, 1556)
		at.y = Landscape.ground(at.x, at.z) + 0.2
		await pt.place_player(pt.boot.players[k], at, -PI * 0.5)
	t.put(Transform3D(Basis(Vector3.UP, PI), s.middle(1843) + Vector3.UP * 0.1))
	await pt.wait(5.0)
	pt.check(t.global_position.z > 1835.0, "the tub lies below (z %.0f)" % t.global_position.z)
	await pt.wait(LongSlide.BACK_S + 4.0)
	pt.check(t.global_position.distance_to(t.home.origin) < 1.0, "left alone it lies at the top again")


## The van's way between the first and the last crossing, by the test's driver, against the tub.
func _drive() -> void:
	var lane: Route = pt.boot.builder.network.road("home_lane")
	var a := int(lane.nearest(s.middle(s.crossings[2]).x, s.crossings[2])["index"])
	var b := int(lane.nearest(s.middle(s.crossings[0]).x, s.crossings[0])["index"])
	pt.log_line("the road between the last and the first crossing: %.0f m" % (absi(b - a) * Route.SAMPLE_SPACING))
	await pt.van_to(lane.point(a))
	await pt.seat_p1_driver()
	await pt.engine_on()
	await pt.drive_until(lane, b, func() -> bool: return false, 120.0)
