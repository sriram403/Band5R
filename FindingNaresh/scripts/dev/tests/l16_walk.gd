extends RefCounted
## List 16, 3 (walking): no jump of place into or out of the back of the van, into its chairs and out of them. From five
## places, walking and jumping, on level ground and on slopes, both players. The fault put back: --method-fixture=van_teleport.

const LIMIT := 0.12              ## m the eyes may move in one tick
const PLACES := [[0.0, 4.6, 0.0], [0.6, 4.2, 0.30], [-0.6, 4.2, -0.30], [0.35, 3.9, 0.55], [-0.75, 3.9, 0.0]]      ## body x, z, turned from straight in

var pt: PlayTest
var c: Camper
var done := 0


func run(t: PlayTest) -> void:
	pt = t
	c = pt.camper()
	pt.plain_e = true
	pt.boot.builder.traffic.flow = false
	await pt.fresh_hands()
	await pt.p2_pad()
	c.repair_all()
	var where := OS.get_environment("L16_ONLY")
	var spots := _spots()
	if where in ["", "LEVEL"]:
		await _park(spots["level"])
		await _both("level")
	if where in ["", "REST"]:
		await _park(spots["level"])
		await _shut()
		await _chairs()
		await _room()
		await _carry()
	for k: String in ["up", "down"]:
		if where in ["", "SLOPE", k.to_upper()]:
			await _park(spots[k])
			await _both(k)
	if where == "PICTURES":
		for k: String in ["level", "up"]:
			await _park(spots[k])
			await _pictures(k)
	pt.log_line("ways over the sill measured: %d" % done)
	pt.plain_e = false


## The flattest place on the road and the steepest up and down.
func _spots() -> Dictionary:
	var r: Route = pt.boot.builder.route
	var best := {"level": [9.0, 60], "up": [0.0, 60], "down": [0.0, 60]}
	for i in range(40, 330, 3):
		var a := r.point(i - 2)
		var b := r.point(i + 2)
		var g := (b.y - a.y) / maxf(0.1, Vector2(b.x - a.x, b.z - a.z).length())
		if absf(g) < best["level"][0]:
			best["level"] = [absf(g), i]
		if g > best["up"][0]:
			best["up"] = [g, i]
		if g < best["down"][0]:
			best["down"] = [g, i]
	pt.log_line("places: %s" % best)
	return {"level": best["level"][1], "up": best["up"][1], "down": best["down"][1]}


func _park(i: int) -> void:
	for n in 2:
		var who := pt.boot.players[n] as PlayerRig
		if who.inside != null:
			who.inside.step_out(who)
	await pt.reset_camper(i)
	c.set_parking_brake(true)
	c.back_doors.set_open(true, true)
	await pt.wait(1.5)
	pt.log_line("parked at %d, the van leans %.1f deg, the ground behind it at %.2f in its frame" % [i, rad_to_deg(asin(c.global_basis.z.y)), _l(pt._on_ground(_w(Vector3(0, 0, 3.6)))).y - 0.3])


func _l(at: Vector3) -> Vector3:
	return c._body_root.global_transform.affine_inverse() * at


func _w(at: Vector3) -> Vector3:
	return c._body_root.global_transform * at


func _put(p: PlayerRig, x: float, z: float, turn: float) -> void:
	await pt.place_player(p, pt._on_ground(_w(Vector3(x, 0, z))), c.cabin._heading() + turn)
	await pt.wait(0.35)


## `on`: forward, `back`: backwards; P1 has the keyboard, P2 the pad.
func _go(p: PlayerRig, way: float) -> void:
	if p.index == 0:
		pt.key(KEY_W, way > 0.0)
		pt.key(KEY_S, way < 0.0)
	else:
		pt.pad_axis(JOY_AXIS_LEFT_Y, -way)


func _space(p: PlayerRig) -> void:
	if p.index == 0:
		pt.key(KEY_SPACE, true)
		await pt.physics_frames(4)
		pt.key(KEY_SPACE, false)
	else:
		pt.pad_button(JOY_BUTTON_A, true)
		await pt.physics_frames(4)
		pt.pad_button(JOY_BUTTON_A, false)


## Greatest step a tick of the drawn eyes, of the head the partner sees, and turn of the view, until `end` says so.
func _watch(p: PlayerRig, end: Callable, most := 150) -> Dictionary:
	var out := {"step": 0.0, "body": 0.0, "turn": 0.0, "ticks": 0, "at": Vector3.ZERO, "sides": 0.0}
	await pt.boot.get_tree().process_frame
	var eye := p.cam.global_position
	var fwd := -p.cam.global_basis.z
	var feet := (p._mesh_root.get_node("Head") as Node3D).get_global_transform_interpolated().origin
	var tick := Engine.get_physics_frames()
	var first := tick
	var sum := Vector3.ZERO              # eyes, body, turn since the last tick
	var after := 12
	while Engine.get_physics_frames() - first < most and after > 0:
		await pt.boot.get_tree().process_frame
		var now := Engine.get_physics_frames()
		var e := p.cam.global_position
		var f := (p._mesh_root.get_node("Head") as Node3D).get_global_transform_interpolated().origin
		sum += Vector3(e.distance_to(eye), f.distance_to(feet), fwd.angle_to(-p.cam.global_basis.z))
		eye = e
		feet = f
		fwd = -p.cam.global_basis.z
		if now != tick:
			var each := sum / float(now - tick)
			if each.x > out.step:
				out.step = each.x
				out.at = _l(p.global_position)
			out.body = maxf(out.body, each.y)
			out.turn = maxf(out.turn, each.z)
			sum = Vector3.ZERO
			if end.call():
				after -= now - tick
			tick = now
	out.ticks = Engine.get_physics_frames() - first
	return out


func _judge(what: String, w: Dictionary, limit := LIMIT) -> void:
	done += 1
	pt.check(w.step < limit and w.body < limit + 0.03 and w.turn < 0.12, "%s: eyes %.3f m a tick at most (at %s), body %.3f, look %.3f rad, %d ticks" % [what, w.step, w.at, w.body, w.turn, w.ticks])


func _in(p: PlayerRig, jump: bool, name: String) -> bool:
	if jump:
		_space(p)
	else:
		_go(p, 1.0)
	var w := await _watch(p, func() -> bool: return p.inside != null and c.cabin.riders[p].way == null)
	_go(p, 0.0)
	_judge(name + " in", w)
	await pt.wait(0.15)
	var l := _l(p.global_position)
	var ok: bool = p.inside == c.cabin and l.z < 2.62 and absf(l.y - VanCabin.FLOOR_Y) < 0.02
	pt.check(ok, "%s: stands inside (%s)" % [name, l])
	return ok


func _out(p: PlayerRig, how: String, name: String) -> void:
	var turn := PI if how != "back" else 0.0
	p.yaw = c.cabin._heading() + turn + 0.1
	await pt.wait(0.1)
	if how == "jump":
		_go(p, 1.0)
		_space(p)
	else:
		_go(p, -1.0 if how == "back" else 1.0)
	var w := await _watch(p, func() -> bool: return p.inside == null and p.is_on_floor())
	_go(p, 0.0)
	_judge("%s out (%s)" % [name, how], w, LIMIT if how != "jump" else 0.14)      # a leap off that height falls so fast by itself
	await pt.wait(0.3)
	var l := _l(p.global_position)
	pt.check(p.inside == null and p.is_on_floor() and l.z > 3.2 and l.z < 6.5 and absf(l.x) < 1.6, "%s: stands behind the van (%s)" % [name, l])


func _both(ground: String) -> void:
	var from := c.global_position
	for p: PlayerRig in [pt.boot.players[0], pt.boot.players[1]]:
		if OS.get_environment("L16_P") in ["1", "2"] and int(OS.get_environment("L16_P")) != p.index + 1:
			continue
		await pt.place_player(pt.boot.players[1 - p.index], pt._on_ground(_w(Vector3(4.5, 0, 6.0))), 0.0)
		for i in PLACES.size():
			for jump: bool in [false, true]:
				var name := "%s P%d from %s %s" % [ground, p.index + 1, PLACES[i], "jumping" if jump else "walking"]
				await _put(p, PLACES[i][0], PLACES[i][1], PLACES[i][2])
				if await _in(p, jump, name):
					await _out(p, ["walk", "back", "jump"][(i + int(jump)) % 3], name)
	pt.check(c.global_position.distance_to(from) < 0.05, "%s: the van has not been pushed about (%.3f m)" % [ground, c.global_position.distance_to(from)])


## Shut doors: not in, not out; and open, not through the sides.
func _shut() -> void:
	var p := pt.p1()
	c.back_doors.set_open(false, true)
	for at: Array in PLACES:
		await _put(p, at[0], at[1], at[2])
		_go(p, 1.0)
		await pt.wait(0.7)
		await _space(p)
		await pt.wait(0.6)
		_go(p, 0.0)
		pt.check(p.inside == null and (_l(p.global_position).z > 3.0 or absf(_l(p.global_position).x) > 1.3), "doors shut, from %s: they stay out (%s)" % [at, _l(p.global_position)])
	c.cabin.enter(p, Vector3(0, 0.78, 1.5))
	p.yaw = c.cabin._heading() + PI
	_go(p, 1.0)
	await pt.wait(1.0)
	await _space(p)
	await pt.wait(0.3)
	_go(p, 0.0)
	pt.check(p.inside == c.cabin and _l(p.global_position).z < 2.65, "doors shut: nobody walks out through them (%s)" % _l(p.global_position))
	c.cabin.step_out(p)
	c.back_doors.set_open(true, true)
	await pt.wait(0.3)
	for x: float in [-2.4, 2.4]:
		for z: float in [2.4, 0.5]:
			await _put(p, x, z, PI * 0.5 * signf(x))
			_go(p, 1.0)
			await pt.wait(0.7)
			await _space(p)
			await pt.wait(0.6)
			_go(p, 0.0)
			pt.check(p.inside == null, "not in through the side (%s)" % _l(p.global_position))
	# only looking in: a short step against the sill leaves them outside
	await _put(p, 0.0, 3.45, 0.0)
	_go(p, 1.0)
	await pt.wait(0.12)
	_go(p, 0.0)
	await pt.wait(0.5)
	pt.check(p.inside == null, "a step up to the sill is not yet climbing in")


func _chairs() -> void:
	var p := pt.p1()
	for i in 2:
		for look: float in [-PI * 0.5, 0.3, 2.6]:
			c.cabin.enter(p, Vector3(-0.1, 0.78, 1.2))
			p.yaw = c.cabin._heading() + look
			await pt.wait(0.7)
			c.cabin.sit(p, i)
			var w := await _watch(p, func() -> bool: return c.cabin.riders[p].ease == null, 60)
			_judge("chair %d, looking %.1f: sits down" % [i, look], w)
			pt.check(c.cabin.riders[p].chair == i, "and sits")
			pt.key(KEY_F, true)
			w = await _watch(p, func() -> bool: return c.cabin.riders[p].chair < 0 and c.cabin.riders[p].ease == null, 60)
			pt.key(KEY_F, false)
			_judge("chair %d: gets up" % i, w)
			pt.check(c.cabin.riders[p].chair < 0, "and stands")
			c.cabin.step_out(p)


## Every wall and piece of furniture walked into from everywhere: never nearer than their body is wide, and all of the floor reached.
func _room() -> void:
	var p := pt.p1()
	c.back_doors.set_open(false, true)
	c.cabin.enter(p, Vector3(0, 0.78, 0.0))
	var near := 9.0
	var most := Rect2(0, 0, 0, 0)
	# first down the aisle and back on purpose (blind headings alone never turned into it), then into everything
	for k in 24:
		p.yaw = c.cabin._heading() + (PI * float((k + 1) % 2) if k < 2 else (k - 2) * 2.4)
		_go(p, 1.0)
		for j in 90 if k < 2 else 45:
			await pt.physics_frames(1)
			var l := _l(p.global_position)
			most = most.expand(Vector2(l.x, l.z))
			for f: Rect2 in VanCabin.THINGS:
				near = minf(near, Vector2(l.x, l.z).distance_to(Vector2(l.x, l.z).clamp(f.position, f.end)))
	_go(p, 0.0)
	pt.check(near > 0.22, "never nearer than %.2f m to the furniture" % near)
	pt.check(most.position.x < -0.7 and most.end.x > 0.45 and most.position.y < -0.8 and most.end.y > 2.4, "all of the free floor is walked on: %s" % most)
	c.cabin.step_out(p)
	c.back_doors.set_open(true, true)


## A full can and a wheel come along, in and out.
func _carry() -> void:
	var p := pt.p1()
	var can := FuelCan.create(20.0)
	pt.boot.world.add_child(can)
	for it: Carryable in [can, c.tyre.spare]:
		if it == null:
			pt.check(false, "no wheel to carry")
			continue
		var home := it.stowed_in
		await _put(p, 0.0, 4.2, 0.0)
		if it.stowed_in != null:
			it.unstow()
		it.global_position = p.global_position + Vector3(0, 1, 0)
		p.pick_up(it)
		await pt.wait(0.6)
		if await _in(p, false, "with the %s" % it.label()):
			pt.check(p.held == it and _l(it.global_position).y > 0.7, "the %s is in their hands inside (%s)" % [it.label(), _l(it.global_position)])
			await _out(p, "walk", "with the %s" % it.label())
			pt.check(p.held == it, "and outside again")
		p.drop_held()
		if home != null:
			it.stow(home)
	can.queue_free()


func _pictures(ground: String) -> void:
	var p := pt.p1()
	var q := pt.boot.players[1] as PlayerRig
	await pt.place_player(q, pt._on_ground(_w(Vector3(2.9, 0, 5.2))), 0.0)
	var d := _w(Vector3(0, 1.3, 3.0)) - q.head.global_position
	q.yaw = atan2(-d.x, -d.z)
	q.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	for how: String in ["walk", "jump"]:
		await _put(p, 0.0, 3.5 if how == "walk" else 4.4, 0.0)
		if how == "walk":
			_go(p, 1.0)
		else:
			_space(p)
		for part: float in [0.25, 0.5, 0.75]:
			for k in 90:
				if p.inside != null and (c.cabin.riders[p].way == null or c.cabin.riders[p].way.t >= c.cabin.riders[p].way.long * part):
					break
				await pt.physics_frames(1)
			await _still("l16_walk_%s_%s_in_%d" % [ground, how, int(part * 100)])
		_go(p, 0.0)
		await pt.wait(0.5)
		p.yaw = c.cabin._heading() + PI
		_go(p, 1.0)
		if how == "jump":
			_space(p)
		for k in 90:
			if p.inside == null or c.cabin.riders[p].out != null:
				break
			await pt.physics_frames(1)
		await _still("l16_walk_%s_%s_out" % [ground, how])
		await pt.physics_frames(6)
		await _still("l16_walk_%s_%s_out2" % [ground, how])
		_go(p, 0.0)
		await pt.wait(0.6)


func _still(tag: String) -> void:
	pt.boot.get_tree().paused = true
	await pt.shot(tag)
	pt.boot.get_tree().paused = false
