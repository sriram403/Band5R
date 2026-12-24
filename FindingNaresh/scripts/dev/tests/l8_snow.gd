extends RefCounted
## Off the road in the snow the van is barely drivable (the user, List 8): it slides all over, but a light foot gets it back.

var _low := 1.0          # the least upright the van ever was
var _middle := 0.0       # the same slide measured at the van's middle


func run(pt: PlayTest) -> void:
	var c := pt.camper()
	var sky := pt.get_tree().get_first_node_in_group("weather") as Weather
	c.repair_all()
	sky.frozen = true
	sky.snow_cover = Weather.OLD_SNOW          # the thin snow the game starts with
	pt.boot.builder.traffic.flow = false
	var xf: Transform3D = pt._l6_meadow(56.0)
	pt.check(xf != Transform3D(), "found open snowy grass beside a road")
	var out := -xf.basis.z
	var road: Route = pt.boot.builder.network.nearest(xf.origin.x, xf.origin.z)["road"]
	var i: int = road.nearest(xf.origin.x, xf.origin.z)["index"]
	var along := (road.forward(i) * Vector3(1, 0, 1)).normalized()
	await pt.seat_p1_driver()
	if not c.engine_on:
		c.toggle_engine()
	var lane := Transform3D(Basis.looking_at(along, Vector3.UP), road.point(i) - road.right(i) * 2.5 + Vector3.UP * 0.9)
	var a: Vector2 = await _turn(pt, lane, 1.7, false)
	pt.log_line("asphalt: slip %.1f deg (middle %.1f), fastest %.1f mph" % [a.x, _middle, a.y])
	pt.check(a.x < 8.0, "asphalt: the same steering slides under 8 deg (%.1f)" % a.x)
	var b: Vector2 = await _turn(pt, _at(xf, out, 14.0, out), 5.0, true)
	pt.log_line("snow: slip %.1f deg (middle %.1f), fastest %.1f mph" % [b.x, _middle, b.y])
	pt.check(b.x > 25.0, "snow: full throttle and a turn slides over 25 deg (%.1f)" % b.x)
	pt.check(b.y > 6.0 and b.y < 25.0, "snow: it moves, under 25 mph (%.1f)" % b.y)
	# back to the road from 15 m off its edge, standing along it: tap the gas, steer by where the van really goes
	pt._l6_put(_at(xf, out, 15.0 + Landscape.ROAD_HALF - 2.0, along))
	await pt.wait(0.6)
	var t := 0.0
	var off := INF
	while t < 25.0 and off > 2.5:
		var way := c.linear_velocity * Vector3(1, 0, 1)
		var nose := -c.global_basis.z * Vector3(1, 0, 1)
		var go := (nose.normalized() + (way.normalized() if way.length() > 1.5 else Vector3.ZERO)).normalized()
		var turn := go.signed_angle_to((-out + along * 0.5).normalized(), Vector3.UP)      # + is to the left
		pt.key(KEY_A, turn > 0.12)
		pt.key(KEY_D, turn < -0.12)
		pt.key(KEY_W, fmod(t, 0.5) < 0.3 and pt.kmh() < 16.0)
		await pt.get_tree().physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
		_low = minf(_low, c.global_basis.y.y)
		off = Landscape.road_distance(c.global_position.x, c.global_position.z)
	for k: Key in [KEY_A, KEY_D, KEY_W]:
		pt.key(k, false)
	pt.check(off <= 2.5, "careful driving gets it back onto the road from 15 m off (%.1f s, %.1f m from its middle)" % [t, off])
	pt.check(_low > 0.85, "never near its side (least upright %.2f)" % _low)
	c.linear_velocity = Vector3.ZERO
	c.set_parking_brake(true)
	sky.frozen = false


func _at(xf: Transform3D, out: Vector3, d: float, face: Vector3) -> Transform3D:
	var p := xf.origin + out * d
	p.y = Landscape.ground(p.x, p.z) + 0.9
	return Transform3D(Basis.looking_at(face, Vector3.UP), p)


## Full throttle and full right from 30 km/h: x the most the back axle slides (deg; the van's middle always
## points outside a turn by geometry, 11 deg here with no sliding at all), y the fastest (mph) after the first second.
func _turn(pt: PlayTest, xf: Transform3D, s: float, pic: bool) -> Vector2:
	var c := pt.camper()
	pt._l6_put(xf)
	await pt.wait(0.8)
	c.linear_velocity = -c.global_basis.z * 8.5
	_middle = 0.0
	var most := 0.0
	var fast := 0.0
	var t := 0.0
	pt.key(KEY_W, true)
	pt.key(KEY_D, true)
	while t < s:
		await pt.get_tree().physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
		var v := c.linear_velocity * Vector3(1, 0, 1)
		_low = minf(_low, c.global_basis.y.y)
		_middle = maxf(_middle, rad_to_deg((-c.global_basis.z * Vector3(1, 0, 1)).angle_to(v)))
		v += (c.angular_velocity.cross(c.global_basis * Vector3(0, 0, c._wheel_anchor[2].z))) * Vector3(1, 0, 1)
		if v.length() > 2.0:
			most = maxf(most, rad_to_deg((-c.global_basis.z * Vector3(1, 0, 1)).angle_to(v)))
		if t > 1.0:
			fast = maxf(fast, v.length() * 2.237)
		if pic and most > 35.0:
			pic = false
			await pt._van_pic("l8_snow_sideways", Vector3(6.5, 2.6, 7.5), Vector3(0, 0.6, 1.0))
	pt.key(KEY_D, false)
	pt.key(KEY_W, false)
	return Vector2(most, fast)
