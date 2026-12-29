extends RefCounted
## List 13, points 18 to 21. In the world: the van comes up the lane at 20, 50 and 80 km/h and each time a truck loses its
## load right in front of it, seen by the driver, and the left front tyre goes; who stops early or only stands there sees
## a truck drive past; the wreck stays, a save puts it back, and the cars go round it over the verge and say so.
## GYM=base: on a flat the van drifts to that side, more and more, and still steers both ways; the corner sinks; litres
## a km at 30, 50, 80 and flat out.

var pt: PlayTest
var c: Camper
var a: NailAccident
var lane: Route


func run(t: PlayTest) -> void:
	pt = t
	c = pt.camper()
	await pt.fresh_hands()
	if pt.boot.world.has_node("RoadworksNails"):
		a = pt.boot.world.get_node("RoadworksNails")
		lane = a.lane
		await _world()
	else:
		await _gym()


func _world() -> void:
	(pt.get_tree().get_first_node_in_group("mood") as Mood).set_now(1.0)
	var tr: Traffic = pt.boot.builder.traffic
	for j in tr.jams.duplicate():
		tr.drop_jam(j)
	pt.boot.story.flags["opening_puncture_armed"] = true
	await _stops_early()
	# the van's own speed: no other car it would have to follow
	tr.flow = false
	for e in tr.entries:
		(e["car"] as TrafficCar).set_active(false)
	for kmh: float in [20.0, 50.0, 80.0]:
		await _comes(kmh)
	# the ordinary traffic again
	tr.flow = true
	for e in tr.entries:
		(e["car"] as TrafficCar).set_active(true)
	await _brakes()
	await _cars(tr)
	await _saved()


func _set_off(s: float, kmh: float) -> PlayTest.AutoDriver:
	c.repair_all()
	c.fuel = 40.0
	c.freeze = false
	var i := Roadworks.AT + int(s / 2.0)
	var f := lane.forward(i)
	c.global_transform = Transform3D(Basis.looking_at(Vector3(f.x, 0, f.z), Vector3.UP), lane.point(i) - lane.right(i) * 2.0 + Vector3.UP * 0.8)
	c.snap_visuals()
	c.angular_velocity = Vector3.ZERO
	c.linear_velocity = Vector3.ZERO
	await pt.seat_p1_driver()
	pt.p1().yaw = 0.0
	pt.p1().pitch = 0.0
	if not c.engine_on:
		c.toggle_engine()
	c.set_parking_brake(false)
	await pt.physics_frames(4)
	c.linear_velocity = f * kmh / 3.6
	var ad := PlayTest.AutoDriver.new(pt, lane, c)
	ad.lane = -2.2
	ad.careful = true
	return ad


func _s() -> float:
	return Roadworks.where(lane, c.global_position).x


func _comes(kmh: float) -> void:
	a.clear()
	var ad := await _set_off({20.0: -170.0, 50.0: -280.0, 80.0: -330.0}[kmh], kmh)
	var pics := {}
	var in_view := -1.0
	var closest := 99.0
	var before := c.linear_velocity.length()
	var t := 0.0
	while t < 75.0 and not c.tyre_flat and _s() < 230.0:
		await pt.get_tree().physics_frame
		t += 1.0 / 60.0
		ad.step(kmh)
		if a.state == NailAccident.Is.COMING and a.truck._pos.distance_to(c.global_position) < 130.0 and not pics.has("before"):
			pics["before"] = true
			await pt.shot("l13_%d_a_before" % int(kmh))
		if a.state != NailAccident.Is.HAPPENS:
			before = c.linear_velocity.length()
			continue
		closest = minf(closest, a.truck._pos.distance_to(c.global_position))
		if in_view < 0.0:
			var cam: Camera3D = pt.boot.viewports[0].get_camera_3d()
			var d := cam.global_transform.affine_inverse() * (a.truck._pos + Vector3.UP * 1.5)
			in_view = rad_to_deg(Vector2(d.x, -d.z).angle_to(Vector2(0, 1)))
		for q: Array in [["swerve", 0.9], ["load", 1.4], ["burst", 1.9]]:
			if a._t > float(q[1]) and not pics.has(q[0]):
				pics[q[0]] = true
				await pt.shot("l13_%d_b_%s" % [int(kmh), q[0]])
	pt.log_line("%d km/h: %s, the truck %.0f deg off the middle of the view, %.1f m at its nearest" % [int(kmh), a.seen, in_view, closest])
	pt.check(c.tyre_flat and a.seen.has("lands"), "%d km/h: an accident in front of the van, and a flat" % int(kmh))
	if not c.tyre_flat or not a.seen.has("lands"):
		ad.release()
		return
	var warn: float = a.seen["flat"]
	pt.check(warn > 1.6 and warn < 3.6, "the driver sees it begin %.1f s before the bang" % warn)
	pt.check(float(a.seen["flat"]) - float(a.seen["lands"]) > 0.1, "the load is on the road before the van is there (%.1f s)" % (float(a.seen["flat"]) - float(a.seen["lands"])))
	pt.check(absf(in_view) < 30.0, "it is right in front of the driver")
	pt.check(absf(before * 3.6 - kmh) < 14.0, "the van really came at %.0f km/h" % (before * 3.6))
	pt.check(c.flat_index() == 0, "the left front tyre")
	pt.check(a.truck.wreck == TrafficCar.Wreck.NONE and closest > 3.0, "the truck does not touch the van (%.1f m)" % closest)
	await pt.wait(0.25)
	await pt.shot("l13_%d_c_bang" % int(kmh))
	ad.release()
	var sunk := INF
	for k in 150:
		await pt.get_tree().physics_frame
		sunk = minf(sunk, rad_to_deg(asin(c.global_basis.x.y)))
	await pt.shot("l13_%d_d_after" % int(kmh))
	pt.key(KEY_S, true)
	var w := 0.0
	while pt.kmh() > 0.8 and w < 5.0:
		await pt.get_tree().physics_frame
		w += 1.0 / 60.0
	pt.key(KEY_S, false)
	await pt.wait(0.2)              # S still read in the same tick would let the handbrake off again
	c.set_parking_brake(true)
	await pt.wait(1.0)
	pt.log_line("stands at %.0f m, the nails at %.0f m" % [_s(), a._near])
	await _stays(kmh)
	if kmh == 50.0:
		await _look_back()
		# and the wheel is changed right there, as a player does it
		await pt._change_tyre(pt.p1(), false)
		pt.check(not c.tyre_flat, "the wheel is changed where the van came to stand")


## On the handbrake with a flat, on the verge: it stands like a rock, or nobody can work at it.
func _stays(kmh: float) -> void:
	var from := c.global_position
	await pt.wait(3.0)
	var on := c._wheels.map(func(w: VehicleWheel3D) -> bool: return w.is_in_contact())
	pt.log_line("%d km/h, handbrake %s: crept %.3f m in 3 s, held %s, wheels on the ground %s, tilt %.1f deg" % [int(kmh), c.parking_brake, c.global_position.distance_to(from), c.freeze, on, rad_to_deg(c.global_basis.y.angle_to(Vector3.UP))])
	pt.check(c.freeze and c.global_position.distance_to(from) < 0.03, "%d km/h: with the flat the van stands still on its handbrake (%.3f m)" % [int(kmh), c.global_position.distance_to(from)])


## On foot: the wreck, and which tyre it is.
func _look_back() -> void:
	pt.p1().force_exit = true
	await pt.physics_frames(4)
	await pt.wait(5.0)
	var foot: Vector3 = c._wheel_meshes[0].global_position
	var out := c.global_basis.x * -1.0
	await pt.place_player(pt.p1(), pt._on_ground(foot + out * 2.4 - c.global_basis.z * 1.2), 0.0)
	await pt.look_at_point(pt.p1(), foot + Vector3.UP * 0.1)
	await pt.wait(0.3)
	await pt.shot("l13_flat_on_foot")
	await pt.place_player(pt.p1(), pt._on_ground(foot + c.global_basis.z * 14.0 + out * 1.5), 0.0)
	await pt.look_at_point(pt.p1(), foot + c.global_basis.z * 6.0)
	await pt.wait(0.3)
	await pt.shot("l13_track")
	await pt.place_player(pt.p1(), pt._on_ground(Roadworks.p(lane, a._near - 9.0, -2.0)), 0.0)
	await pt.look_at_point(pt.p1(), Roadworks.p(lane, a._near + 6.0, 1.5, 0.6))
	await pt.wait(0.4)
	await pt.shot("l13_wreck")
	var tr := a.truck
	await pt.place_player(pt.p1(), pt._on_ground(tr._pos + tr._wh * 7.0 + tr._wh.cross(Vector3.UP) * 3.5), 0.0)
	await pt.look_at_point(pt.p1(), tr._pos + Vector3.UP)
	await pt.wait(0.4)
	await pt.shot("l13_truck")
	pt.check(tr.nails == a.ride and a.ride.person != null, "the truck stands on the verge, its driver beside it")
	pt.check(CarBubble.read(tr) != "" or a.ride._said > 0, "and says he is sorry (%s)" % CarBubble.read(tr))


## Pulls up well before it, engine running: the truck just drives past.
func _stops_early() -> void:
	a.clear()
	var ad := await _set_off(-170.0, 30.0)
	var t := 0.0
	while t < 40.0 and a.state != NailAccident.Is.COMING:
		await pt.get_tree().physics_frame
		t += 1.0 / 60.0
		ad.step(30.0)
	ad.release()
	pt.check(a.state == NailAccident.Is.COMING, "a truck comes the other way")
	await pt.shot("l13_truck_coming")
	pt.key(KEY_S, true)
	while pt.kmh() > 0.8:
		await pt.get_tree().physics_frame
	pt.key(KEY_S, false)
	await pt.wait(0.2)              # S still read in the same tick would let the handbrake off again
	c.set_parking_brake(true)
	t = 0.0
	while t < 80.0 and a.state == NailAccident.Is.COMING:
		await pt.wait(0.25)
		t += 0.25
	pt.check(not c.tyre_flat and not Roadworks.spilled and a._past.size() <= 1, "the van stands: the truck drives past and away, nothing happens (%.0f s)" % t)


## Full brakes the moment the strap snaps.
func _brakes() -> void:
	a.clear()
	var ad := await _set_off(-280.0, 50.0)
	var t := 0.0
	while t < 60.0 and a.state != NailAccident.Is.HAPPENS and _s() < 230.0:
		await pt.get_tree().physics_frame
		t += 1.0 / 60.0
		ad.step(50.0)
	ad.release()
	await pt.wait(0.6)              # nobody brakes sooner
	pt.key(KEY_S, true)
	while pt.kmh() > 0.8:
		await pt.get_tree().physics_frame
	pt.key(KEY_S, false)
	await pt.wait(0.2)              # S still read in the same tick would let the handbrake off again
	c.set_parking_brake(true)
	await pt.wait(1.5)
	pt.log_line("full brakes 0.6 s after the strap: stands at %.1f m, the nails from %.1f m, flat %s" % [_s(), a._near, c.tyre_flat])
	pt.check(a.state == NailAccident.Is.DONE and a._near - _s() < 14.0, "braking hard, the nails still end up at the van's nose (%.1f m)" % (a._near - _s() - NailAccident.VAN_NOSE))
	await pt.shot("l13_braked")


## The van gone, somebody on foot: two cars each way.
func _cars(tr: Traffic) -> void:
	pt.p1().force_exit = true
	await pt.physics_frames(3)
	pt.c_away()
	tr.flow = false
	var out: Array[TrafficCar] = []
	for e in tr.entries:
		var k: TrafficCar = e["car"]
		if k.route != lane:
			continue
		if out.size() < 4 and k.body_half < 2.6 and k.temper == TrafficCar.Temper.NORMAL:
			out.append(k)
		else:
			k.set_active(false)
	await pt.place_player(pt.p1(), pt._on_ground(Roadworks.p(lane, a._near - 14.0, 6.5)), 0.0)
	await pt.look_at_point(pt.p1(), Roadworks.p(lane, a._near - 2.0, -6.0, 1.0))
	var at := int(NailStop.at())
	for k in 4:
		out[k].set_active(true)
		out[k].enter_lane(float(at + [-90, -108, 95, 118][k]), 1 if k < 2 else -1, tr.turnings["home"], tr.turnings["mill"])
	var over := {}
	var past := {}
	var said := {}
	var turned := {}
	var near := 99.0
	var pic := false
	var t := 0.0
	while t < 75.0 and past.size() < 4:
		await pt.wait(0.1)
		t += 0.1
		for k in 4:
			var car := out[k]
			var s := NailStop.along(car)
			var lat := absf(Roadworks.where(lane, car._pos).y)
			if absf(s) < 4.0:
				near = minf(near, lat)
				if lat < Roadworks.HALF + 0.9:
					over[k] = lat
			if s > 32.0:
				past[k] = snappedf(t, 0.1)
			if car._turn >= 0.0 and not past.has(k):
				turned[k] = true
			if CarBubble.read(car).to_lower().contains("round"):
				said[k] = CarBubble.read(car)
				if not pic and s > -26.0 and s < -12.0:
					pic = true
					await pt.look_at_point(pt.p1(), car._pos + Vector3.UP * 1.5)
					await pt.shot("l13_going_round")
	pt.log_line("past: %s, said: %s, nearest %.1f m from the middle at the nails" % [past, said, near])
	pt.check(past.size() == 4, "all four cars get past the wreck (%d)" % past.size())
	pt.check(over.is_empty() and turned.is_empty(), "round it over the verge: nobody through the nails %s, nobody turns back %s" % [over, turned])
	pt.check(said.size() >= 2, "and they say they go round (%d)" % said.size())
	for e in tr.entries:
		(e["car"] as TrafficCar).set_active(true)
	tr.flow = true


func _saved() -> void:
	var s0 := Roadworks.centre
	var truck := a.truck.global_position
	var was: Array = JSON.parse_string(JSON.stringify(pt.boot.story.flags["nails_truck"]))
	a.clear()
	pt.boot.story.flags["nails_truck"] = was
	pt.boot.story.flags["opening_puncture_done"] = true
	pt.boot.story.flags["nails_at"] = JSON.parse_string(JSON.stringify(s0))
	await pt.wait(1.0)
	pt.check(a.state == NailAccident.Is.DONE and a.truck.global_position.distance_to(truck) < 1.0 and Roadworks.spilled, "a save puts the wreck back where it was (%.1f m off)" % a.truck.global_position.distance_to(truck))
	pt.boot.story.flags.erase("opening_puncture_armed")


# --- the gym: the flat, the fuel ---------------------------------------------------------

func _gym() -> void:
	for flat: bool in [true, false]:
		await _out_at_once(flat)
	for left: bool in [true, false]:
		await _flat(left)
	await _fuel()


## Out of the door the moment the handbrake is on, as people do: the van is not kicked about and stands
## (the fault put back: --method-fixture=exit_kick).
func _out_at_once(flat: bool) -> void:
	c.repair_all()
	await _go(4.0)
	if flat:
		c.puncture(true, c.to_global(Vector3(-2.0, 0, -3.0)))
	await pt.wait(0.4)
	c.set_parking_brake(true)
	var w := 0.0
	while c.linear_velocity.length() > 0.2 and w < 4.0:
		await pt.get_tree().physics_frame
		w += 1.0 / 60.0
	var loose := not c.freeze
	var from := c.global_position
	pt.p1().force_exit = true
	var top := 0.0
	var far := 0.0
	var held := -1
	for k in 120:
		await pt.get_tree().physics_frame
		far = maxf(far, c.global_position.distance_to(from))
		if not c.freeze:
			top = maxf(top, c.linear_velocity.length())
		elif held < 0:
			held = k
	pt.log_line("out at once, flat %s: loose then %s, up to %.2f m/s and %.3f m, held after %d ticks" % [flat, loose, top, far, held])
	pt.check(loose and pt.p1().seat == null, "the driver is out before the van is locked in its place")
	pt.check(far < 0.05 and held >= 0 and held < 60, "getting out at once does not shove the van, flat %s (%.3f m, held after %d ticks)" % [flat, far, held])
	c.repair_all()


func _go(v: float) -> void:
	await pt._l6_ready(Vector3(-300, 0, 560))
	c.gearbox.set_manual(false)
	await pt.seat_p1_driver()
	c.freeze = false
	if not c.engine_on:
		c.toggle_engine()
	c.set_parking_brake(false)
	await pt.physics_frames(4)
	c.linear_velocity = -c.global_basis.z * v


func _flat(left: bool) -> void:
	var side := -1.0 if left else 1.0
	var word := "left" if left else "right"
	var went := {}
	for how: String in ["straight", "against", "with"]:
		c.repair_all()
		await _go(7.0)
		var level := rad_to_deg(asin(c.global_basis.x.y))
		c.puncture(true, c.to_global(Vector3(side * 2.0, 0, -3.0)))
		var from := c.global_transform
		var yaw := []
		var held := KEY_D if left == (how == "against") else KEY_A
		var turned := 0.0
		var was := c.global_basis
		pt.key(KEY_W, true)
		for k in 480:
			if how != "straight":
				pt.key(held, true)
			await pt.get_tree().physics_frame
			turned += was.z.signed_angle_to(c.global_basis.z, Vector3.UP) * -1.0      # + is right
			was = c.global_basis
			if k % 120 == 119:
				yaw.append(turned)
		pt.key(KEY_W, false)
		pt.key(held, false)
		went[how] = yaw
		pt.log_line("%s flat, %s: turned %s rad after 2, 4, 6, 8 s (+ right), now %.1f km/h, wheel %.2f" % [word, how, yaw.map(func(x: float) -> float: return snappedf(x, 0.01)), pt.kmh(), c._steer])
		if how == "straight":
			var lean := rad_to_deg(asin(c.global_basis.x.y)) - level
			pt.check(lean * side < -1.5, "the van sinks to the %s (%.1f deg)" % [word, absf(lean)])
			pt.check(c.flat_fx.flaps > 4 and c.flat_fx.scraped > 20, "the tyre slaps (%d) and scrapes a track (%d pieces)" % [c.flat_fx.flaps, c.flat_fx.scraped])
			await pt.shot("l13_flat_%s_seat" % word)
			await pt._van_pic("l13_flat_%s" % word, Vector3(side * 3.4, 1.4, -4.2), Vector3(side * 1.0, 0.5, -1.9))
	var y: Array = went["straight"]
	pt.check(y[0] * side > 0.0 and absf(y[1] - y[0]) > absf(y[0]) and absf(y[0]) < 0.5, "%s flat, hands off: it goes %s, gently, then more and more" % [word, word])
	pt.check(went["against"][3] * side < -0.4, "steered against it, it goes the other way")
	pt.check(went["with"][3] * side > 0.4, "and with it, that way")
	c.repair_all()


func _fuel() -> void:
	var lit := {}
	for kmh: float in [30.0, 50.0, 80.0, 999.0]:
		c.repair_all()
		await _go(minf(kmh, 80.0) / 3.6)
		var used := 0.0
		var m := 0.0
		var top := 0.0
		for k in 600:
			var ad := pt.kmh() < kmh
			pt.key(KEY_W, ad)
			await pt.get_tree().physics_frame
			if k == 60:
				used = c.fuel
			if k > 60:
				m += c.linear_velocity.length() / 60.0
				top = maxf(top, pt.kmh())
			if c.global_position.distance_to(Vector3(-300, 0, 560)) > 190.0:
				break
		pt.key(KEY_W, false)
		lit[kmh] = (used - c.fuel) / (m / 1000.0)
		pt.log_line("%s km/h: %.2f L a km (%.0f m, top %.0f km/h)" % ["flat out" if kmh > 100.0 else str(int(kmh)), lit[kmh], m, top])
	pt.check(lit[50.0] > lit[30.0] * 1.15 and lit[80.0] > lit[50.0] * 1.6 and lit[999.0] > lit[50.0] * 1.6, "fast costs clearly more than slow")
	pt.check(lit[30.0] > 0.8 and lit[50.0] < 3.6, "and an ordinary drive no more than before")
