extends RefCounted
## The van stood nose-up on the bank round the house, W held: how steep can it climb, on snow and on the drive?


func run(pt: PlayTest) -> void:
	await pt.fresh_hands()
	pt.boot.builder.traffic.density = 0.0
	var c := pt.camper()
	var p := pt.p1()
	var home := c.global_transform
	var o := home.origin
	p.enter_seat(c, c.seat_nodes["driver"], "driver")
	# the steepest places within 70 m of where it starts
	var spots: Array = []
	for a in 24:
		for r: float in [12.0, 18.0, 24.0, 30.0, 38.0, 46.0, 56.0, 68.0]:
			var at := o + Vector3(cos(a * TAU / 24.0), 0, sin(a * TAU / 24.0)) * r
			var g := Vector2(Landscape.ground(at.x + 2, at.z) - Landscape.ground(at.x - 2, at.z), Landscape.ground(at.x, at.z + 2) - Landscape.ground(at.x, at.z - 2)) / 4.0
			spots.append([g.length(), at, Vector3(g.x, 0, g.y).normalized(), Landscape.road_distance(at.x, at.z)])
	spots.sort_custom(func(x, y): return x[0] > y[0])
	var seen: Array = []
	for want: float in [0.6, 0.5, 0.42, 0.35, 0.28, 0.22, 0.16, 0.10]:
		for s: Array in spots:
			if absf(float(s[0]) - want) < 0.035 and not s in seen:
				seen.append(s)
				break
	pt.log_line("steepest %.2f, home at %s" % [spots[0][0], o])
	for s: Array in seen:
		var at: Vector3 = s[1]
		at.y = Landscape.ground(at.x, at.z) + 0.9
		var up := (Vector3(s[2].x, s[0], s[2].z)).normalized()
		c.global_transform = Transform3D(Basis.looking_at(up, Vector3.UP), at + Vector3.UP * 0.5)
		c.reset_physics_interpolation()
		c.linear_velocity = Vector3.ZERO
		c.angular_velocity = Vector3.ZERO
		c.engine_on = true
		c.set_parking_brake(true)
		await pt.wait(1.2)
		var from := c.global_position
		var ahead := -c.global_basis.z
		pt.key(KEY_W, true)
		await pt.wait(2.5)
		pt.log_line("grade %.2f (road %.0f m away): %.2f m on after 2.5 s, %.1f m/s, force %.0f, spin %.2f, soft %s, mud %s, snow %.1f wet %.1f, bogged %s, nose %.0f deg" % [s[0], s[3], (c.global_position - from).dot(ahead), -c.global_basis.z.dot(c.linear_velocity), c.engine_force, c.grip.spin, c.grip.soft, c.grip.mud, c.grip.snow, c.grip.wetness, c.grip.bogged, rad_to_deg(asin(-c.global_basis.z.y))])
		if absf(rad_to_deg(asin(-c.global_basis.z.y))) > 4.0:
			pt.check((c.global_position - from).dot(ahead) > 0.3, "grade %.2f: with W down it climbs, not back (%.2f m)" % [s[0], (c.global_position - from).dot(ahead)])
		if (c.global_position - from).dot(ahead) < 0.0:
			await pt.shot("l10_hill_%d" % int(s[0] * 100))
		pt.key(KEY_W, false)
		await pt.wait(0.2)
