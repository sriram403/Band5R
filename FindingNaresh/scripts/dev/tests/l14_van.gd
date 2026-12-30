extends RefCounted
## List 14, the van: put things down wherever you look inside, stacks, two chairs, jumping in at the back, no flicker.
const TAPE := preload("res://scripts/items/TapeRoll.gd")
const LOOK := preload("res://scripts/vehicle/VanLook.gd")

var pt: PlayTest
var c: Camper
var tape: Carryable
var cans: Array = []


func run(t: PlayTest) -> void:
	pt = t
	c = pt.camper()
	await pt.fresh_hands()
	await pt.reset_camper(60)
	c.set_parking_brake(true)
	pt.check(LOOK.found.is_empty(), "no two faces of the van in one plane: %d %s" % [LOOK.found.size(), "\n   ".join(LOOK.found)])
	await _outside()
	await _jump()
	await _put_down()
	await _chairs()
	await _ride_and_save()


func _l(at: Vector3) -> Vector3:
	return c._body_root.global_transform.affine_inverse() * at


func _w(at: Vector3) -> Vector3:
	return c._body_root.global_transform * at


func _look(p: PlayerRig, at: Vector3) -> void:
	for k in 3:
		var d := _w(at) - p.head.global_position
		p.yaw = atan2(-d.x, -d.z)
		p.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		await pt.physics_frames(3)


func _stand(x: float, z: float, at: Vector3) -> void:
	await pt.place_player(pt.p1(), pt._on_ground(_w(Vector3(x, 0, z))), 0.0)
	await _look(pt.p1(), at)


func _outside() -> void:
	for v: Array in [["front", -3.6, -7.4], ["side", -6.2, 0.4], ["back", 3.4, 6.4], ["close", -2.4, -4.2], ["arch", -2.6, 3.4]]:
		await _stand(v[1], v[2], Vector3(0, 1.4, 0) if v[0] in ["front", "side", "back"] else Vector3(-1.1, 0.9, signf(v[2]) * 2.2))
		await pt.shot("l14_van_" + String(v[0]))


func _jump() -> void:
	var p := pt.p1()
	c.back_doors.set_open(false, true)
	await _stand(0.0, 4.3, Vector3(0, 1.3, 2.0))
	pt.check(not c.can_jump_in(p), "shut doors: nobody jumps in")
	c.back_doors.set_open(true, true)
	await _stand(0.0, 4.3, Vector3(0, 1.3, 2.0))
	pt.check(c.can_jump_in(p) and not p.prompt_text.contains("Step into"), "at the open back they can jump in, no button: '%s'" % p.prompt_text)
	await pt.shot("l14_van_open")
	await _look(p, Vector3(0, 1.3, 9.0))
	pt.check(not c.can_jump_in(p), "not with their back to it")
	await _look(p, Vector3(0, 1.3, 2.0))
	pt.check(c.jump_in(p) and p.inside == c.cabin, "they jump in")
	await pt.wait(0.8)


func _put(it: Carryable, stand: Vector3, at: Vector3, said: String) -> void:
	var p := pt.p1()
	if not c.cabin.riders.has(p):
		pt.check(false, "%s: they are not in the van" % said)
		return
	c.cabin.riders[p].at = stand
	if p.held != it:
		p.pick_up(it)
	await _look(p, at)
	var words := p.prompt_text
	await pt.tap(KEY_E)
	await pt.physics_frames(4)
	pt.check(p.held == null and it.stowed_in != null and words.contains("here"), "%s: '%s', now at %s" % [said, words, _l(it.global_position)])


func _put_down() -> void:
	tape = TAPE.new()
	tape.name = "L14tape"
	pt.boot.world.add_child(tape)
	for k in 3:
		var can := FuelCan.create(5.0)
		can.name = "L14can%d" % k
		pt.boot.world.add_child(can)
		cans.append(can)
	await _put(tape, Vector3(0.0, 0.78, 1.0), Vector3(-0.75, 1.465, 1.9), "the tape on the table")
	pt.check(absf(_l(tape.global_position).y - 1.47) < 0.12 and _l(tape.global_position).x < -0.5, "it lies on the table")
	await _put(cans[0], Vector3(0.0, 0.78, -0.2), Vector3(-0.7, 0.78, -0.4), "a can on the floor")
	var one := _l(cans[0].global_position)
	await _put(cans[1], Vector3(0.0, 0.78, 0.0), one + Vector3(0, 0.3, 0), "a can on the can")
	var two := _l(cans[1].global_position)
	pt.check(two.y > one.y + 0.35 and Vector2(two.x - one.x, two.z - one.z).length() < 0.1, "stacked: %s on %s" % [two, one])
	await _put(cans[2], Vector3(0.0, 0.78, 0.4), Vector3(0.9, 1.48, 0.1), "a can on the cupboard")
	await _look(pt.p1(), Vector3(-0.7, 1.1, -0.2))
	await pt.shot("l14_van_stack")
	c.cabin.riders[pt.p1()].at = Vector3(0.2, 0.78, 0.6)
	await _look(pt.p1(), Vector3(-0.8, 1.4, 1.6))
	await pt.shot("l14_van_table")
	# the lower one taken away: the upper one comes down
	pt.p1().pick_up(cans[0])
	await pt.physics_frames(6)
	pt.check(absf(_l(cans[1].global_position).y - one.y) < 0.05, "the lower can taken, the upper one stands on the floor")
	await _put(cans[0], Vector3(0.0, 0.78, 0.0), _l(cans[1].global_position) + Vector3(0, 0.3, 0), "and back on top")


func _chairs() -> void:
	var p := pt.p1()
	c.cabin.riders[p].at = Vector3(-0.1, 0.78, 1.1)
	await _look(p, Vector3(0.9, 1.3, 1.18))
	await pt.shot("l14_van_chairs")
	await _look(p, VanCabin.CHAIRS[1] + Vector3(0, 0.05, 0))
	var said := p.prompt_text
	await pt.tap(KEY_F)
	await pt.wait(0.6)
	pt.check(c.cabin.riders[p].chair == 1, "F sits them in the chair: '%s'" % said)
	pt.check(c.bench.position.is_equal_approx(VanCabin.CHAIRS[0]), "the other one is free for Naresh")
	await pt.shot("l14_van_sitting")
	var q := pt.boot.players[1] as PlayerRig
	c.cabin.enter(q, Vector3(0.0, 0.78, 0.0))
	c.cabin.sit(q, 1)
	pt.check(c.cabin.riders[q].chair == -1, "nobody sits on somebody's lap")
	c.cabin.sit(q, 0)
	pt.check(c.cabin.riders[q].chair == 0, "side by side")
	p.yaw = c.cabin._heading() + 0.2
	await pt.wait(0.4)
	await pt.shot("l14_van_both")
	c.cabin.stand(q)


func _ride_and_save() -> void:
	var p := pt.p1()
	var q := pt.boot.players[1] as PlayerRig
	c.cabin.to_seat(q, "driver")
	pt.check(c.driver == q, "the partner drives")
	var was := {}
	for it: Carryable in cans + [tape]:
		was[it] = _l(it.global_position)
	c.set_parking_brake(false)
	var fast := 0.0
	for k in 90:
		c.apply_central_force(-c.global_basis.z * c.mass * 7.0)
		if k == 60:
			c.apply_torque_impulse(Vector3(0, 3500, 1500))
		await pt.physics_frames(1)
		fast = maxf(fast, c.linear_velocity.length())
	var still := true
	for it: Carryable in was:
		still = still and _l(it.global_position).distance_to(was[it]) < 0.01
	pt.check(fast > 3.0 and still and c.cabin.riders.has(p) and c.cabin.riders[p].chair == 1, "at %.1f m/s everything stays put and they stay in the chair" % fast)
	c.linear_velocity = Vector3.ZERO
	c.set_parking_brake(true)
	await pt.tap(KEY_F)
	await pt.wait(0.3)
	pt.check(c.cabin.riders.has(p) and c.cabin.riders[p].chair == -1, "F again: up")
	var places := {}
	for it: Carryable in was:
		places[it] = c.tyre.slot_of(it)
	for it: Carryable in was:
		it.unstow()
	await pt.physics_frames(2)
	for it: Carryable in was:
		c.tyre.put_tool(it, places[it])
	await pt.physics_frames(4)
	for it: Carryable in was:
		pt.check(_l(it.global_position).distance_to(was[it]) < 0.02, "%s is back where it stood after a save (%s)" % [it.name, places[it]])
	tape.unstow()
	c.cabin.put(tape, "floor:0.10:1.00")
	pt.check(absf(_l(tape.global_position).y - 0.8) < 0.15, "a place from an old save still loads")
