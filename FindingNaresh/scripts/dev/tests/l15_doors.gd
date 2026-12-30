extends RefCounted
## List 15, 9: getting in and out of the cab is seen, by whoever does it and by the partner. No jump of the eyes, the door open
## while they pass and never through them, the seat theirs from the first moment, and every forced way out still at once.

var pt: PlayTest
var c: Camper
var p: PlayerRig
var q: PlayerRig


func run(t: PlayTest) -> void:
	pt = t
	c = pt.camper()
	p = pt.p1()
	q = pt.boot.players[1] as PlayerRig
	pt.plain_e = true
	pt.boot.builder.traffic.flow = false
	await pt.fresh_hands()
	c.repair_all()
	await pt.reset_camper(60)
	c.set_parking_brake(true)
	await pt.physics_frames(60)
	for side: String in ["driver", "passenger"]:
		await _over_and_back(side)
	if OS.get_environment("L15_ONLY") == "OVER":
		return
	for side: String in ["driver", "passenger"]:
		for at: Vector3 in [Vector3(2.9, 0, -1.8), Vector3(1.6, 0, -1.2)]:
			await _in_and_out(side, at)
	await _pictures("driver")
	await _pictures("passenger")
	await _at_once()
	pt.plain_e = false


func _w(at: Vector3) -> Vector3:
	return c._body_root.global_transform * at


func _l(at: Vector3) -> Vector3:
	return c._body_root.global_transform.affine_inverse() * at


func _look(at: Vector3) -> void:
	for k in 3:
		var d := _w(at) - p.head.global_position
		p.yaw = atan2(-d.x, -d.z)
		p.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		await pt.physics_frames(4)


func _stand(side: String, at: Vector3) -> void:
	var s := -1.0 if side == "driver" else 1.0
	await pt.place_player(p, pt._on_ground(_w(Vector3(at.x * s, 0, at.z))), 0.0)
	await _look(Vector3(s * 1.2, 1.74, clampf(at.z, -2.4, -1.2)))


## The view as the last physics tick left it (`late` 0) or the tick before (1). What PlayerRig draws lies between the two, so how
## busy the PC is does not matter.
func _view(late := 0) -> Transform3D:
	if p.climb != null:
		var m := p.climb
		var keep := [m.was, m.t]
		var when: float = keep[1 - late]
		m.was = when
		m.t = when
		var xf := m.view()
		m.was = keep[0]
		m.t = keep[1]
		return xf
	if p.seat != null:
		return p.seat.global_transform * Transform3D(Basis.from_euler(Vector3(p.pitch, p._seat_yaw, 0)), Vector3(0, PlayerRig.SEATED_EYE, 0))
	if p.inside != null:
		return p.inside.eye(p)
	return Transform3D(Basis.from_euler(Vector3(p.pitch, p.yaw, 0)), p.global_position + Vector3.UP * p.eye_height)


var _off := 0.0                  ## how far a drawn picture was from the path measured, m
var _off_turn := 0.0
var _drawn := 0


## Just before a picture is drawn: the camera stands on the way between the last two ticks and looks between their two ways.
func _drawing() -> void:
	if p.climb == null:
		return
	var a := _view(1)
	var b := _view(0)
	var at := p.cam.global_position
	_drawn += 1
	_off = maxf(_off, at.distance_to(Geometry3D.get_closest_point_to_segment(at, a.origin, b.origin)))
	var to := -p.cam.global_basis.z
	_off_turn = maxf(_off_turn, to.angle_to(-a.basis.z) + to.angle_to(-b.basis.z) - a.basis.z.angle_to(b.basis.z))


## Follows the eyes tick by tick until things are still: [greatest step a tick, nearest to the door's edge line, door angle as
## they pass the wall, eye height there, ticks until the climb is over]. No picture is taken meanwhile. The faults, put
## back by ARGS=--method-fixture=<name>: climb_jumps (0.1 s of the way left out), door_late (the door opens at a third of its speed).
func _follow(side: String, start: Callable, ticks: int) -> Dictionary:
	var s := -1.0 if side == "driver" else 1.0
	var out := {"step": 0.0, "door": 9.0, "open": -1.0, "high": 0.0, "ticks": 0, "turn": 0.0}
	await pt.physics_frames(1)
	var last := _view()
	var trace := []
	var jumped := false
	var door := 0.0
	_off = 0.0
	_off_turn = 0.0
	_drawn = 0
	RenderingServer.frame_pre_draw.connect(_drawing)
	start.call()
	for k in ticks:
		if k == 4:
			pt.key(KEY_F, false)
		await pt.physics_frames(1)
		if p.climb != null and p.climb.t > 0.3 and not jumped and Plant.on("climb_jumps"):
			jumped = true
			p.climb.t += 0.1
		if Plant.on("door_late") and c.cab_doors.angle[side] > door:
			c.cab_doors.angle[side] = lerpf(door, c.cab_doors.angle[side], 0.33)
			c.cab_doors.hinge[side].rotation.y = s * c.cab_doors.angle[side]
		door = c.cab_doors.angle[side]
		var now := _view()
		out.step = maxf(out.step, now.origin.distance_to(last.origin))
		out.turn = maxf(out.turn, (-last.basis.z).angle_to(-now.basis.z))
		trace.append("%.3f@%.2f" % [now.origin.distance_to(last.origin), p.climb.t if p.climb != null else -1.0])
		var a := _l(last.origin)
		var b := _l(now.origin)
		var turn := absf((c.cab_doors.hinge[side] as Node3D).rotation.y)
		var foot := Vector2(s * 1.12, -2.62)
		var tip := foot + Vector2(s * sin(turn), cos(turn)) * 1.5
		var e := Vector2(b.x, b.z)
		if turn > 0.05:
			out.door = minf(out.door, Geometry2D.get_closest_point_to_segment(e, foot, tip).distance_to(e))
		if (a.x * s - 1.12) * (b.x * s - 1.12) <= 0.0:
			out.open = rad_to_deg(turn)
			out.high = b.y
		last = now
		if p.climb != null:
			out.ticks = k + 1
	RenderingServer.frame_pre_draw.disconnect(_drawing)
	pt.log_line("%s, metres a tick@time %s" % [side, trace.slice(0, int(out.ticks) + 4)])
	if pt.headless:
		pt.log_line("%s: nothing is drawn here, the drawn camera is not judged" % side)
		return out
	pt.check(_drawn > 3 and _off < 0.03 and _off_turn < 0.03, "%s: %d pictures drawn, the camera never off that way (%.3f m, %.3f rad)" % [side, _drawn, _off, _off_turn])
	return out


func _watch(side: String) -> Dictionary:
	return await _follow(side, func() -> void: pt.key(KEY_F, true), 110)


func _in_and_out(side: String, at: Vector3) -> void:
	await _stand(side, at)
	var said := p.prompt_text
	var w := await _watch(side)
	var role_ok: bool = (c.driver if side == "driver" else c.passenger) == p
	pt.check(role_ok and p.get("climb") == null, "%s from %s: seated ('%s')" % [side, at, said])
	_good("in", side, at, w)
	await pt.wait(0.2)
	w = await _watch(side)
	pt.check(p.seat == null and p.get("climb") == null, "%s: out again" % side)
	_good("out", side, at, w)
	await pt.wait(0.3)
	pt.check(p.prompt_text.contains("Sit in"), "out, they look at the door: '%s'" % p.prompt_text)
	pt.check(c.cab_doors.angle[side] == 0.0, "and it has shut")


## From the back between the seats and back again: seen, no jump, and they end where they should.
func _over_and_back(side: String) -> void:
	c.cabin.enter(p, Vector3(0.0, 0.78, -0.3))
	p.yaw = c._body_root.global_basis.get_euler().y
	p.pitch = 0.0
	await pt.wait(0.8)
	var w := await _follow(side, func() -> void: c.cabin.to_seat(p, side), 70)
	pt.check((c.driver if side == "driver" else c.passenger) == p and p.climb == null, "%s: from the back into the seat" % side)
	pt.check(w.ticks > 30 and w.ticks < 60 and w.step < 0.16 and w.turn < 0.2, "%s over: %d ticks, %.3f m and %.2f rad a tick at most" % [side, w.ticks, w.step, w.turn])
	w = await _follow(side, func() -> void: c.cabin.from_seat(p), 70)
	pt.check(p.seat == null and p.inside == c.cabin and p.climb == null, "%s: and into the back again" % side)
	pt.check(w.ticks > 30 and w.ticks < 60 and w.step < 0.16 and w.turn < 0.2, "%s back: %d ticks, %.3f m and %.2f rad a tick at most" % [side, w.ticks, w.step, w.turn])
	await _over_pictures(side)
	# straight back again halfway
	c.cabin.to_seat(p, side)
	await pt.physics_frames(20)
	c.cabin.from_seat(p)
	await pt.physics_frames(15)
	c.cabin.to_seat(p, side)
	await pt.wait(1.0)
	pt.check(p.seat != null and p.climb == null, "%s: changing their mind twice ends in the seat" % side)
	p.exit_vehicle()
	await pt.wait(0.3)


## The same once more for the pictures alone: the world stands still for each.
func _over_pictures(side: String) -> void:
	for way: String in ["over", "back"]:
		if way == "over":
			c.cabin.to_seat(p, side)
		else:
			c.cabin.from_seat(p)
		while p.climb != null and p.climb.t <= 0.33:
			await pt.physics_frames(1)
		await pt.boot.get_tree().process_frame
		pt.boot.get_tree().paused = true
		await pt.shot("l15_doors_%s_%s" % [way, side])
		pt.boot.get_tree().paused = false
		await pt.wait(0.7)


func _good(way: String, side: String, at: Vector3, w: Dictionary) -> void:
	pt.check(w.step < 0.25 and w.turn < 0.35, "%s %s %s: no jump, %.3f m and %.2f rad a tick at most" % [side, way, at, w.step, w.turn])
	pt.check(w.open > 45.0 and w.high < 2.08, "%s %s: the door %.0f degrees open as they pass, eyes at %.2f" % [side, way, w.open, w.high])
	pt.check(w.door > 0.18, "%s %s: the door never nearer to the eyes than %.2f m" % [side, way, w.door])
	pt.check(w.ticks > 30 and w.ticks < 72, "%s %s: %d ticks" % [side, way, w.ticks])


func _pictures(side: String) -> void:
	var s := -1.0 if side == "driver" else 1.0
	await _stand(side, Vector3(2.5, 0, -1.7))
	await pt.place_player(q, pt._on_ground(_w(Vector3(s * 4.6, 0, -0.2))), 0.0)
	var d := _w(Vector3(s * 1.4, 1.4, -1.6)) - q.head.global_position
	q.yaw = atan2(-d.x, -d.z)
	q.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	await pt.physics_frames(5)
	for way: String in ["in", "out"]:
		await pt.tap(KEY_F)
		for part: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
			while p.climb != null and p.climb.t < p.climb.long * part:
				await pt.physics_frames(1)
			await pt.boot.get_tree().process_frame
			pt.boot.get_tree().paused = true
			await pt.shot("l15_doors_%s_%s_%03d" % [side, way, int(part * 100)])
			pt.boot.get_tree().paused = false
		await pt.wait(0.7)


## Called directly, everything is as it always was: at once.
func _at_once() -> void:
	p.enter_seat(c, c.seat_nodes["driver"], "driver")
	pt.check(p.climb == null and p.seat != null, "enter_seat: at once")
	p.exit_vehicle()
	pt.check(p.climb == null and p.seat == null, "exit_vehicle: at once")
	c.engine_on = false
	await _stand("driver", Vector3(2.5, 0, -1.7))
	await pt.tap(KEY_F)
	pt.check(c.driver == p and p.climb != null, "the seat is theirs from the first moment")
	q.global_position = p.global_position
	c._try_seat(q, "driver")
	pt.check(q.seat == null and c.driver == p, "nobody else gets it meanwhile")
	p.force_exit = true
	await pt.physics_frames(2)
	pt.check(p.seat == null and p.climb == null and p._mesh_root.transform.is_equal_approx(Transform3D.IDENTITY), "thrown out in the middle: out at once, the body with them")
	await _stand("driver", Vector3(2.5, 0, -1.7))
	await pt.tap(KEY_F)
	p.let_go_of_everything()
	pt.check(p.seat == null and p.climb == null, "a menu jump in the middle: clean")
	await _stand("driver", Vector3(2.5, 0, -1.7))
	await pt.tap(KEY_F)
	await pt.wait(1.2)
	await pt.tap(KEY_F)
	p.knock(Vector3(-6, 3, 0))
	await pt.physics_frames(3)
	pt.check(p.climb == null and p.knocked_t > 0.0, "knocked over on the way out: they fall")
	await pt.wait(3.0)
	await _stand("driver", Vector3(2.5, 0, -1.7))
	await pt.tap(KEY_F)
	await pt.wait(0.2)
	await pt.tap(KEY_F)
	await pt.wait(1.2)
	pt.check(p.seat == null and p.climb == null and _l(p.global_position).x < -1.6, "F again halfway: they step back out")
	# a rolling van takes them along
	await _stand("driver", Vector3(2.5, 0, -1.7))
	c.set_parking_brake(false)
	c.linear_velocity = -c.global_basis.z * 2.0
	await pt.tap(KEY_F)
	var far := 0.0
	for k in 70:
		await pt.physics_frames(1)
		far = maxf(far, _l(p._mesh_root.global_position).length())
	pt.check(p.seat != null and p.climb == null and far < 4.5, "into a rolling van: seated, never further than %.1f m from its middle" % far)
	c.linear_velocity = Vector3.ZERO
	c.set_parking_brake(true)
	p.exit_vehicle()
