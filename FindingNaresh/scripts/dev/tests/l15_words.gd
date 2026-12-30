extends RefCounted
## List 15, no. 8 and 12: the big jam after the petrol station is thought of as soon as the driver's own camera shows it
## (the van comes along the real lane at 14 m/s; the distance is printed), with another thought going on; a passenger and
## somebody on foot think of it too, nobody who looks away. And after a jam: what to do next, only for who is on foot.
## The rule of List 14 back: ARGS=--method-fixture=l15_sight. L15_LOOK=1: only pictures from many distances, to see where it can be made out.

var pt: PlayTest
var lane: Route
var ev: KnotEvents


## The van at `s` (samples, a fraction too) in its own half of the lane.
func _van(s: float, speed: float) -> void:
	var c := pt.camper()
	var i := int(s)
	var a := lane.point(i) - lane.right(i) * 2.4
	var b := lane.point(i + 1) - lane.right(i + 1) * 2.4
	var f := lane.forward(i).lerp(lane.forward(i + 1), s - i)
	c.freeze = false
	c.global_transform = Transform3D(Basis.looking_at(Vector3(f.x, 0, f.z), Vector3.UP), a.lerp(b, s - i) + Vector3.UP * 0.8)
	c.linear_velocity = f * speed
	c.angular_velocity = Vector3.ZERO
	c.set_parking_brake(speed == 0.0)


func _stand(s: float) -> void:
	_van(s, 0.0)
	pt.camper().snap_visuals()
	pt.camper().reset_physics_interpolation()
	await pt.wait(0.6)


## [m to its nearest car, that car's height in the picture in pixels of 1440]
func _far(j: KnotPuzzle, p: PlayerRig) -> Array:
	var m := INF
	for c in j.cars:
		if c.knot:
			m = minf(m, p.cam.global_position.distance_to(c._pos))
	return [m, 1.5 * 1440.0 / (2.0 * m * tan(deg_to_rad(p.cam.fov) * 0.5))]


func run(t: PlayTest) -> void:
	pt = t
	var c := pt.camper()
	var p := pt.p1()
	var q := pt.p2()
	await pt.fresh_hands()
	lane = pt.boot.builder.network.road("home_lane")
	ev = pt.get_tree().root.find_children("KnotEvents", "", true, false)[0] as KnotEvents
	pt.boot.story.opening_mode = false
	if p.seat == null:
		p.enter_seat(c, c.seat_nodes["driver"], "driver")
	var j := ev.set_up("second", 0, "fields", false)
	var i := j.turning.i
	var st: KnotEvents.Stand = ev._of[j]
	var town: Vector3 = pt.boot.builder.poi["town_fuel"]
	pt.log_line("junction at sample %d, the station at %d, %.0f m apart along the lane" % [i, int(lane.nearest(town.x, town.z)["index"]), (i - int(lane.nearest(town.x, town.z)["index"])) * Route.SAMPLE_SPACING])
	if OS.get_environment("L15_LOOK") == "1":
		for m in [600, 520, 450, 400, 350, 300, 260, 220, 180, 140]:
			await _stand(float(i) - m / Route.SAMPLE_SPACING)
			var clear := []
			for k in j.cars:
				if k.knot:
					var hit := p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p.cam.global_position, k._pos + Vector3.UP * 1.2, 1, [c.get_rid()] + j.cars.map(func(o: KnotPuzzle.Piece) -> RID: return o.get_rid())))
					clear.append("%s%s" % [("free" if not ev._trees("fields").hides(p.cam.global_position, k._pos + Vector3.UP * 1.2) else "crown") if hit.is_empty() else String(hit["collider"].name), "" if p.cam.is_position_in_frustum(k._pos) else " (outside)"])
			pt.log_line("%d m along: %s, fov %.0f, %s, in the picture at %s" % [m, _far(j, p), p.cam.fov, clear, p.cam.unproject_position(j.spot(0.0, 0.0))])
			p.thought_t = 0.0
			await pt.shot("l15_look_%d" % m)
		return
	# the real approach
	st.said.clear()
	var s := float(i) - 700.0 / Route.SAMPLE_SPACING
	await _stand(s)
	p.think("Hm... maybe it's in neutral?", 60.0)      # a lesser thought goes on all the way
	var came := []
	while s < i - 20.0 and came.is_empty():
		await pt.get_tree().physics_frame
		s += 14.0 / 60.0 / Route.SAMPLE_SPACING
		_van(s, 14.0)
		if p.thought.contains("big jam"):
			came = _far(j, p)
	pt.check(not came.is_empty(), "driving up to it the big jam is thought of")
	if not came.is_empty():
		pt.log_line("DISTANCE %.0f m to its nearest car, %.0f m along the lane to the junction, a car %.1f px high at 1440" % [came[0], (i - s) * Route.SAMPLE_SPACING, came[1]])
		pt.check(came[0] > 180.0, "from far away (%.0f m), over the lesser thought" % came[0])
	await _stand(s)
	var t0 := Time.get_ticks_usec()
	for k in 20:
		ev._makes_out(p, j)
		ev._trees("fields").hides(p.cam.global_position, p.cam.global_position + Vector3.UP * 300.0)      # nothing in the way: all of them
	pt.log_line("one look and one through all %d crowns: %.2f ms; the jam in the picture at %s" % [ev._trees("fields")._at.size(), (Time.get_ticks_usec() - t0) / 20000.0, p.cam.unproject_position(j.spot(0.0, 0.0))])
	await pt.wait(3.5)
	await pt.shot("l15_sight_driver")
	# the passenger, looking away and then at it
	st.said.clear()
	p.thought_t = 0.0
	q.enter_seat(c, c.seat_nodes["passenger"], "passenger")
	q.thought = ""
	q.thought_t = 0.0
	await _stand(s)
	q._seat_yaw = -PI * 0.5                # seated the head turns, not the body
	await pt.wait(0.2)
	q.thought = ""
	st.said.clear()
	await pt.wait(1.0)
	pt.check(not q.thought.contains("big jam"), "the passenger looks away: no thought ('%s')" % q.thought)
	q._seat_yaw = 0.0
	pt.check(await pt.until(func() -> bool: return q.thought.contains("big jam"), 2.0), "looks at it: '%s'" % q.thought)
	# on foot
	q.exit_vehicle()
	# walking up the road towards it: at 180 m a tree's crown is before all of it, so not everywhere, but well before they are there
	var seen_at := 0
	for m: int in [180, 160, 140, 120, 100, 80, 60]:
		await pt.place_player(q, lane.point(i - int(m / Route.SAMPLE_SPACING)) + Vector3.UP * 0.5, 0.0)
		q.thought = ""
		q.thought_t = 0.0
		st.said.clear()
		await pt.look_at_point(q, j.spot(0.0, 0.0) + Vector3.UP)
		if m == 180:
			await pt.shot("l15_sight_foot_180")
		if await pt.until(func() -> bool: return q.thought.contains("big jam"), 1.2):
			seen_at = m
			break
	pt.check(seen_at >= 100, "on foot, %d m before it: '%s'" % [seen_at, q.thought])
	for k in j.cars:
		if k.knot:
			var hit := q.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q.cam.global_position, k._pos + Vector3.UP * 1.2, 1, [q.get_rid()] + j.cars.map(func(o: KnotPuzzle.Piece) -> RID: return o.get_rid())))
			pt.log_line("on foot at %s, eyes %s, seat %s, fov %.0f, %s: %.0f m, before it: %s, crown %s, in view %s" % [q.global_position, q.cam.global_position, q.seat, q.cam.fov, k.name, q.cam.global_position.distance_to(k._pos), hit.get("collider"), ev._trees("fields").hides(q.cam.global_position, k._pos + Vector3.UP * 1.2), q.cam.is_position_in_frustum(k._pos + Vector3.UP)])
	await pt.wait(3.0)
	await pt.shot("l15_sight_foot")
	# over: who is on foot beside it knows what is next, who sits in the van needs nothing
	await _stand(i - 20.0)
	await pt.place_player(q, j.spot(-9.0, 7.0) + Vector3.UP * 2.0, 0.0)
	await pt.wait(0.5)
	p.thought = ""
	p.thought_t = 0.0
	q.thought = ""
	q.thought_t = 0.0
	j.moved = 1
	for k in j.cars:
		j._store(k)
	j.on = false
	pt.check(await pt.until(func() -> bool: return q.thought.contains("Back to the van"), 3.0), "after it, on foot: '%s'" % q.thought)
	pt.check(not p.thought.contains("Back to the van"), "at the wheel: nothing of that ('%s')" % p.thought)
	await pt.wait(3.0)
	await pt.shot("l15_over")
