extends RefCounted

## The brakes: how far the van runs on from 40 and 60 mph, as it was, worn, with two discs on one side, with four;
## the box in the shop, a disc held on by hand, saved and loaded.

const MPH := 0.44704


## A level, straight 160 m of road: the first route index of it.
func _straight(r: Route) -> int:
	var best := 0
	var best_bad := 1e9
	for i in range(10, r.point_count() - 10, 5):
		var a := r.point(i)
		var f := r.forward(i)
		var bad := 0.0
		var j := i
		while j < r.point_count() and a.distance_to(r.point(j)) < 160.0:
			var d := r.point(j) - a
			bad = maxf(bad, absf(Vector3(f.x, 0, f.z).normalized().cross(Vector3(d.x, 0, d.z)).y) + absf(d.y) * 1.5)
			j += 4
			if bad > best_bad:
				break
		if j < r.point_count() - 5 and bad < best_bad:
			best_bad = bad
			best = i
	return best


func _fit(c: Camper, on: Array) -> void:
	c.brakes.from_dict({"discs": on})


## [metres to a stop, m off the line, most degrees turned, most degrees leaning]
func _stop(pt: PlayTest, at: int, mph: float, tag: String, pic := "") -> Array:
	var c := pt.camper()
	await pt.reset_camper(at)
	await pt.wait(0.5)
	c.freeze = false
	c.engine_on = true
	c.parking_brake = false
	var f := -c.global_basis.z
	c.linear_velocity = f * mph * MPH
	await pt.physics_frames(2)
	c.linear_velocity = f * mph * MPH
	var from := c.global_position
	pt.key(KEY_S, true)
	var turned := 0.0
	var lean := 0.0
	var n := 0
	while n < 600 and -c.global_basis.z.dot(c.linear_velocity) > 0.6:
		await pt.physics_frames(1)
		n += 1
		turned = maxf(turned, rad_to_deg(f.angle_to(-c.global_basis.z)))
		lean = maxf(lean, rad_to_deg(Vector3.UP.angle_to(c.global_basis.y)))
		if pic != "" and n == 40:
			await pt.shot(pic)
	pt.key(KEY_S, false)
	var d := c.global_position - from
	var flat := Vector3(f.x, 0, f.z).normalized()
	var off := flat.cross(Vector3(d.x, 0, d.z)).y
	pt.log_line("BRAKES %s from %d mph: %.1f m in %.2f s, %.2f m to the %s, turned %.1f, leaned %.1f" % [
		tag, int(mph), Vector2(d.x, d.z).length(), n / 60.0, absf(off), "left" if off > 0.0 else "right", turned, lean])
	return [Vector2(d.x, d.z).length(), off, turned, lean]


func run(pt: PlayTest) -> void:
	var p := pt.p1()
	var c := pt.camper()
	var t := pt.boot.world.get_node("TownFuel") as TownFuel
	var box := t.brakes
	await pt.fresh_hands()
	# the shop
	await pt.place_player(p, pt._on_ground(t.to_global(Vector3(-2.6, 0, -7.7))), 0.0)
	await pt.look_at_point(p, box.global_position)
	await pt.wait(0.8)
	pt.log_line("box at %s, prompt '%s'" % [t.to_local(box.global_position), p.prompt_text])
	pt.check(t.to_local(box.global_position).distance_to(TownFuel.BRAKES_AT) < 0.12, "the box of discs lies on its shelf")
	pt.check(p.prompt_text.contains("brake discs"), "in the shop the box says what it is")
	await pt.shot("l8_brakes_1_shop")
	await pt.tap(KEY_E)
	await pt.wait(0.2)
	pt.check(p.held == box, "the box is in the hands")
	# at the van's front left wheel
	var at := _straight(pt.boot.builder.route)
	await pt.reset_camper(at)
	await pt.wait(0.5)
	var wheel: Vector3 = c._wheel_meshes[0].global_position
	var out := -c.global_basis.x
	await pt.place_player(p, pt._on_ground(wheel + out * 1.5), 0.0)
	box.global_position = p.global_position + Vector3.UP * 1.1
	await pt.look_at_point(p, wheel + out * 0.17)
	await pt.wait(0.5)
	pt.log_line("at the wheel: held %s, '%s'" % [p.held, p.prompt_text])
	# the user, 2026-12-28: fitting is on hold, the discs are only stowed; the parked fitting is still checked below
	pt.check(not p.prompt_text.contains("fit a brake disc"), "the wheel does not ask for a disc (on hold)")
	BrakeKit.fitting = true
	await pt.wait(0.3)
	pt.check(p.prompt_text.contains("fit a brake disc"), "switched on again, the wheel takes a disc")
	pt.key(KEY_E, true)
	await pt.wait(1.0)
	pt.check(not c.brakes.discs[0], "not at a touch")
	await pt.wait(1.8)
	pt.key(KEY_E, false)
	pt.check(c.brakes.discs == [true, false, false, false], "held on, the front left has its disc, the others not")
	await pt.wait(0.2)
	await pt.shot("l8_brakes_2_fitted")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.collect(pt.boot)))
	pt.check((kept["camper"]["brakes"]["discs"] as Array) == [true, false, false, false], "it is in the save")
	_fit(c, [])
	c.brakes.from_dict(kept["camper"]["brakes"])
	pt.check(c.brakes.count() == 1 and c.brakes.discs[0], "and back from it")
	await pt.fresh_hands()
	BrakeKit.fitting = false
	# the road
	pt.boot.builder.traffic.flow = false
	await pt.seat_p1_driver()
	BrakeKit.old_way = true
	_fit(c, [])
	var was40 := await _stop(pt, at, 40.0, "as it was")
	var was60 := await _stop(pt, at, 60.0, "as it was")
	BrakeKit.old_way = false
	var w40 := await _stop(pt, at, 40.0, "worn")
	var w60 := await _stop(pt, at, 60.0, "worn", "l8_brakes_3_stop")
	_fit(c, [true, false, true, false])
	var h60 := await _stop(pt, at, 60.0, "two on the left")
	_fit(c, [true, true, true, true])
	var d40 := await _stop(pt, at, 40.0, "four")
	var d60 := await _stop(pt, at, 60.0, "four")
	pt.check(w40[0] < was40[0] and w60[0] < was60[0], "worn brakes stop shorter than before")
	pt.check(w40[0] < 31.0 and w60[0] < 68.0, "worn: 40 mph in %.1f m, 60 mph in %.1f m" % [w40[0], w60[0]])
	pt.check(d40[0] < 23.0 and d60[0] < 50.0, "four discs: 40 mph in %.1f m, 60 mph in %.1f m" % [d40[0], d60[0]])
	pt.check(h60[0] < w60[0] - 3.0 and h60[0] > d60[0] + 3.0, "two discs lie between (%.1f m)" % h60[0])
	pt.check(absf(w60[1]) < 1.5 and absf(d60[1]) < 1.5, "worn and four: straight (%.2f, %.2f m off)" % [w60[1], d60[1]])
	pt.check(h60[1] > 0.4 and h60[1] < 5.0 and h60[2] < 12.0, "discs on the left only: it pulls left, no spin (%.2f m, %.1f deg)" % [h60[1], h60[2]])
	for r: Array in [w40, w60, h60, d40, d60]:
		pt.check(r[3] < 8.0, "it stays on its wheels (%.1f deg)" % r[3])
