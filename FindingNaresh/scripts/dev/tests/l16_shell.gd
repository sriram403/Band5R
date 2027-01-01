extends RefCounted
## List 16, 3: the back of the van is a real space. Things thrown in at the open doors with the throw key fly in and lie
## there, shut doors turn them away, a drive with bends and braking leaves all inside, they are taken out again from
## outside and inside, a rider's throw flies too, a save keeps the very place. Plant `van_box`: the one solid box again.
const TAPE := preload("res://scripts/items/TapeRoll.gd")
const BRACE := preload("res://scripts/items/WheelBrace.gd")

var pt: PlayTest
var c: Camper
var p: PlayerRig
var things: Array[Carryable] = []
var said := ""
var furthest := INF
var outside := 0
var moved: Array = []            ## what was taken out only to get at another


func run(t: PlayTest) -> void:
	pt = t
	c = pt.camper()
	p = pt.p1()
	pt.plain_e = true
	pt.boot.builder.traffic.flow = false
	await pt.fresh_hands()
	c.repair_all()
	c.fuel = 40.0
	await pt.reset_camper(60)
	c.set_parking_brake(true)
	await pt.wait(0.5)
	pt.log_line("turning weight, inverse: %s" % PhysicsServer3D.body_get_direct_state(c.get_rid()).inverse_inertia)
	var tape: Carryable = TAPE.new()
	var can := FuelCan.create(12.0)
	var brace: Carryable = BRACE.new()
	for it: Carryable in [tape, can, brace]:
		things.append(it)
		pt.boot.world.add_child(it)
		it.name = "L16_" + it.kind
	c.back_doors.set_open(false, true)
	await _throw(tape, 3.0, Vector3(0, 1.4, 2.0))
	# it falls down the outside of the leaves (z 2.93) and lies on the road, below the van's floor
	pt.check(_l(tape.global_position).z > 2.90 and _l(tape.global_position).y < 0.6, "shut doors: the tape bounces off (%s)" % _l(tape.global_position))
	c.back_doors.set_open(true, true)
	await _throw(tape, 4.0, Vector3(0.0, 0.8, 1.2))
	_inside(tape, "the tape from 4 m")
	if OS.get_environment("L16_GAP") != "":       # from close by, aimed at the gap between the seats
		pt.check(await _take(tape), "the tape in the hand again")
		await _throw(tape, 0.6, Vector3(0.0, 1.35, -1.6))
		pt.check(furthest < -1.4, "tape flew between the seat backs to z %.2f" % furthest)
		await _stand(0.45, Vector3(0, 1.15, -1.6))
		await pt.shot("l16_shell_gap")
		pt.check(await _take(tape), "recovered the tape from the aisle: %s" % said)
		return
	await _throw(can, 2.0, Vector3(0.0, 0.8, 1.4))
	_inside(can, "the can from 2 m")
	await _throw(brace, 3.0, Vector3(0.1, 0.8, 1.6))
	_inside(brace, "the wheel brace from 3 m")
	await _stand(2.0, Vector3(0.0, 0.9, 1.2))
	await pt.shot("l16_shell_thrown")
	if Plant.on("van_box"):
		return
	await _drive()
	await _again()
	await _from_inside()
	await _save()
	pt.check(c.shell.caught == 0, "nothing went through a wall or the floor (%d)" % c.shell.caught)
	pt.plain_e = false


func _l(at: Vector3) -> Vector3:
	return c._body_root.global_transform.affine_inverse() * at


func _w(at: Vector3) -> Vector3:
	return c._body_root.global_transform * at


func _look(at: Vector3) -> void:
	for k in 3:
		var d := _w(at) - p.head.global_position
		p.yaw = atan2(-d.x, -d.z)
		p.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		await pt.physics_frames(4)


func _stand(back: float, at: Vector3) -> void:
	await pt.place_player(p, pt._on_ground(_w(Vector3(0, 0, 2.9 + back))), 0.0)
	await _look(at)


func _click() -> void:
	pt.mouse_button(MOUSE_BUTTON_LEFT, true)
	await pt.wait(0.08)
	pt.mouse_button(MOUSE_BUTTON_LEFT, false)


func _throw(it: Carryable, back: float, at: Vector3) -> void:
	await _stand(back, at)
	if p.held != it:
		if it.stowed_in == null:
			it.global_position = p.global_position + Vector3.UP
		p.pick_up(it)
	await pt.wait(0.8)
	await _look(at)
	await _click()
	pt.check(p.held == null, "%s has left the hand" % it.item_name)
	furthest = INF
	var way := ""
	for k in 360:
		await pt.physics_frames(1)
		furthest = minf(furthest, _l(it.global_position).z)
		if k < 60 and k % 3 == 0:
			way += " (%.2f %.2f %.2f)" % [_l(it.global_position).x, _l(it.global_position).y, _l(it.global_position).z]
		if it.stowed_in != null:
			pt.check(k < 120, "%s settled within two seconds (%.2f s)" % [it.item_name, k / 60.0])
			way += " and lay after %.1f s" % (k / 60.0)
			break
	pt.log_line("%s flew%s" % [it.item_name, way])


func _in(it: Carryable) -> bool:
	var l := _l(it.global_position)
	return it.stowed_in != null and absf(l.x) < 1.05 and (l.z > -1.0 or (absf(l.x) < 0.33 and l.z > -2.37)) and l.z < 2.85 and l.y > 0.77 and l.y < 2.5


func _inside(it: Carryable, said: String) -> void:
	pt.check(_in(it), "%s lies in the van (%s, %s)" % [said, _l(it.global_position), "at rest" if it.stowed_in != null else "loose"])


func _drive() -> void:
	var q := pt.boot.players[1] as PlayerRig
	q.enter_seat(c, c.seat_nodes["driver"], "driver")
	c.engine_on = true
	c.set_parking_brake(false)
	# one more thrown in just before it drives off: it is still flying as the van moves
	var tape := things[0]
	pt.check(await _take(tape), "the tape is picked up again: '%s'" % said)
	await _stand(2.0, Vector3(0, 0.9, 0.8))
	await pt.wait(0.8)
	for it: Carryable in moved:      # what lay in front goes in first
		p.drop_held()
		await _throw(it, 1.2, Vector3(0, 0.9, 1.9))
	if not moved.is_empty():
		tape.global_position = p.global_position + Vector3.UP
		p.pick_up(tape)
		moved.clear()
		await pt.wait(0.8)
		await _stand(2.0, Vector3(0, 0.9, 0.8))
	await _look(Vector3(0, 0.9, 0.8))
	await _click()
	var from := c.global_position
	var far := 0.0
	var last := from
	var fast := 0.0
	var turned := 0.0
	var heading := c.global_basis.get_euler().y
	for k in 60 * 40:
		var i: int = pt.boot.builder.route.nearest(c.global_position.x, c.global_position.z)["index"]
		var to: Vector3 = c.global_transform.affine_inverse() * pt.boot.builder.route.point(i + 6)
		c.debug_steer = clampf(atan2(to.x, -to.z) * 2.0 + sin(k * 0.05) * 0.25, -1.0, 1.0)
		var hard := k % 300 > 250
		c.debug_throttle = 0.0 if hard else 1.0
		if hard != c.parking_brake:
			c.set_parking_brake(hard)
		await pt.physics_frames(1)
		far += c.global_position.distance_to(last)
		last = c.global_position
		fast = maxf(fast, c.linear_velocity.length())
		turned += absf(angle_difference(heading, c.global_basis.get_euler().y))
		heading = c.global_basis.get_euler().y
		if far > 200.0:
			break
	c.debug_throttle = 0.0
	c.debug_steer = 0.0
	c.linear_velocity = Vector3.ZERO
	c.set_parking_brake(true)
	await pt.wait(1.0)
	pt.check(far > 200.0 and fast > 6.0 and turned > 0.5, "drove %.0f m, up to %.1f m/s, %.1f rad of bends" % [far, fast, turned])
	for it in things:
		_inside(it, "after the drive the " + it.item_name)
	q.exit_vehicle()
	c.engine_on = false
	c.back_doors.set_open(true, true)
	await pt.wait(0.5)


## E on it from the road at the open doors; too far in, from the inside. In the hand, on the road again.
func _take(it: Carryable) -> bool:
	await _stand(0.4, _l(it.global_position))
	said = p.prompt_text
	await pt.tap(KEY_E)
	await pt.wait(0.2)
	if p.held != null and p.held != it:      # that one lay in front of it: out of the way first
		moved.append(p.held)
		p.drop_held()
		await _stand(0.4, _l(it.global_position))
		said = p.prompt_text
		await pt.tap(KEY_E)
		await pt.wait(0.2)
	if p.held == it:
		outside += 1
		return true
	if p.held != null:
		moved.append(p.held)
		p.drop_held()
	var stand: Vector3 = c.cabin._nearest(_l(it.global_position) + Vector3(0, 0, 0.7))
	c.cabin.enter(p, stand)
	await _look(_l(it.global_position))
	said = "inside: " + p.prompt_text
	await pt.tap(KEY_E)
	await pt.wait(0.2)
	var got := p.held == it
	c.cabin.step_out(p)
	await pt.wait(0.2)
	return got and p.held == it


func _back() -> void:
	for it: Carryable in moved:
		await _throw(it, 1.2, Vector3(0, 0.9, 1.9))
	moved.clear()


func _again() -> void:
	for it in things:
		pt.check(await _take(it), "the %s is picked up after the drive: '%s'" % [it.item_name, said])
		await _throw(it, 1.2, Vector3(0, 0.9, 1.9))
		_inside(it, "thrown in again the " + it.item_name)
		await _back()
	outside = 0
	for it in things:
		await _take(it)
		await _throw(it, 1.2, Vector3(0, 0.9, 1.9))
		await _back()
	pt.log_line("%d of 3 were within reach from the road" % outside)


func _from_inside() -> void:
	var tape := things[0]
	c.cabin.enter(p, Vector3(0, 0.78, 0.0))
	p.pick_up(tape)
	c.back_doors.set_open(false, true)      # open, it may well slide out over the edge, as it would
	await _look(Vector3(0.1, 0.8, 2.0))
	var from := _l(tape.global_position)
	await _click()
	await pt.wait(3.5)
	_inside(tape, "a rider's throw to the back")
	c.back_doors.set_open(true, true)
	pt.check(_l(tape.global_position).distance_to(from) > 1.0, "it flew %.1f m" % _l(tape.global_position).distance_to(from))
	p.pick_up(tape)
	await _look(Vector3(0, 1.4, 8.0))
	await _click()
	await pt.wait(1.5)
	pt.check(_l(tape.global_position).z > 4.0 and tape.stowed_in == null, "and out of the open doors onto the road (%s)" % _l(tape.global_position))
	c.cabin.step_out(p)
	await _throw(tape, 2.5, Vector3(0, 0.8, 1.3))
	_inside(tape, "the tape once more")


func _save() -> void:
	var was := {}
	for it in things:
		was[String(it.name)] = _body().affine_inverse() * it.global_transform
	var saved: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.collect(pt.boot)))
	for it in things:
		it.unstow()
		it.global_position = c.global_position + Vector3(6, 1, 0)
	await pt.wait(0.3)
	SaveGame.apply(pt.boot, saved)
	await pt.wait(1.0)
	for called: String in was:
		var it := pt.boot.world.find_child(called, true, false) as Carryable
		var now := _body().affine_inverse() * it.global_transform
		var off := now.origin.distance_to((was[called] as Transform3D).origin)
		var turn := (now.basis.orthonormalized().inverse() * (was[called] as Transform3D).basis.orthonormalized()).get_rotation_quaternion().get_angle()
		pt.check(it.stowed_in != null and off < 0.03 and minf(turn, TAU - turn) < 0.05, "%s lies where and how it lay after a load (%.3f m, %.3f rad)" % [called, off, turn])


func _body() -> Transform3D:
	return c._body_root.global_transform.orthonormalized()
