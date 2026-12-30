extends RefCounted
## The van's back doors, the cargo space and walking about inside, also in bends (List 13, points 5, 6 and 9).
const JUG := preload("res://scripts/items/CoolantJug.gd")
const TAPE := preload("res://scripts/items/TapeRoll.gd")
const PACK := preload("res://scripts/items/BatteryPack.gd")
const BOX := preload("res://scripts/items/BrakeBox.gd")

var pt: PlayTest
var c: Camper


func run(t: PlayTest) -> void:
	pt = t
	c = pt.camper()
	await pt.fresh_hands()
	await pt.p2_pad()
	pt.boot.builder.traffic.flow = false
	await _home()
	for s in c.storage_slots:
		if c.stowed_item(s) != null:
			c.stowed_item(s).queue_free()
	c.repair_all()
	c.fuel = 40.0
	await pt.reset_camper(60)
	await _doors()
	await _stow_all()
	await _inside_still()
	await _drive()
	await _seats()
	await _crash_and_save()
	await _tyre()


## Where a new game begins: room behind the van for the doors and a person, the can by the garage carried in by hand.
func _home() -> void:
	var p := pt.p1()
	c.global_transform = pt.boot.builder.camper_spawn
	c.linear_velocity = Vector3.ZERO
	c.snap_visuals()
	c.set_parking_brake(true)
	await pt.wait(1.5)
	await _behind(0.0, 4.6, Vector3(-0.3, 1.4, 2.96))
	pt.log_line("at home behind the van: '%s', %s" % [p.prompt_text, _l(p.global_position)])
	await pt.tap(KEY_E)
	await pt.wait(1.0)
	pt.check(c.back_doors.open, "at home the back doors open")
	await pt.shot("l13_van_home")
	var can := pt.find_can("home_can")
	if can.stowed_in != null:
		can.unstow()
	can.global_position = p.global_position + Vector3.UP
	p.pick_up(can)
	await _look(p, Vector3(0, 1.4, 2.3))
	await pt.wait(0.4)
	pt.check(p.held == can and not p.prompt_text.contains("Step into"), "with the can at the opening: '%s'" % p.prompt_text)
	await pt.tap(KEY_SPACE)
	await pt.wait(0.8)
	pt.check(p.inside == c.cabin and p.held == can and _l(can.global_position).y > 0.75, "they step in with the can in the hand")
	await pt.shot("l13_van_home_carry")
	_to(p, Vector3(0.1, 0.78, 2.0))
	await _look(p, _place_of("can2"))
	var said := p.prompt_text
	await pt.tap(KEY_E)
	await pt.physics_frames(4)
	pt.check(can.stowed_in in [c.storage_slots[0], c.storage_slots[1]], "put on the shelf from inside: '%s'" % said)
	await pt.shot("l13_van_home_stowed")
	await _look(p, Vector3(0, 1.4, 6.0))
	await pt.hold_physics(KEY_W, 0.8)
	await pt.wait(0.6)
	pt.check(p.inside == null and p.is_on_floor(), "and out again at the back (%s)" % _l(p.global_position))
	can.unstow()
	can.global_position = p.global_position + Vector3(0, 0.3, 0) - c.global_basis.x * 1.2
	c.back_doors.set_open(false, true)


func _l(at: Vector3) -> Vector3:
	return c._body_root.global_transform.affine_inverse() * at


func _w(at: Vector3) -> Vector3:
	return c._body_root.global_transform * at


## P1 on the ground behind the van at body x, z, looking at `at` (body frame).
func _behind(x: float, z: float, at: Vector3) -> void:
	var p := pt.p1()
	var stand := pt._on_ground(_w(Vector3(x, 0, z)))
	await pt.place_player(p, stand, 0.0)
	await _look(p, at)


func _look(p: PlayerRig, at: Vector3) -> void:
	for k in 3:
		var d := _w(at) - p.head.global_position
		p.yaw = atan2(-d.x, -d.z)
		p.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		await pt.physics_frames(4)


func _doors() -> void:
	var p := pt.p1()
	pt.check(not c.back_doors.open, "the back doors are shut")
	await _behind(-0.4, 4.4, Vector3(-0.4, 1.3, 2.96))
	pt.check(p.prompt_text.contains("Open the back doors"), "at the shut doors: '%s'" % p.prompt_text)
	await pt.shot("l13_van_shut")
	await pt.tap(KEY_E)
	await pt.wait(1.0)
	pt.check(c.back_doors.u == 1.0, "E opens them")
	await _behind(0.0, 4.6, Vector3(0.0, 1.5, 2.4))
	pt.check(not p.prompt_text.contains("Step into"), "no button in the opening, Space jumps in (List 14): '%s'" % p.prompt_text)
	await pt.shot("l13_van_open")
	# with something in the hands
	var tape := TAPE.new()
	pt.boot.world.add_child(tape)
	tape.global_position = p.head.global_position
	p.pick_up(tape)
	await _look(p, _l((c.back_doors.side_of[-1.0] as Node3D).to_global(Vector3(0.45, 2.35, 0.03))))
	pt.check(p.prompt_text.contains("Shut the back doors"), "with the tape in the hand at a door: '%s'" % p.prompt_text)
	await pt.tap(KEY_E)
	await pt.wait(1.0)
	pt.check(c.back_doors.u == 0.0 and p.held == tape, "it shuts, the tape still in the hand")
	c.back_doors.set_open(true, true)
	p.drop_held()
	tape.queue_free()


func _make() -> Dictionary:
	var out := {}
	for row: Array in [["can1", FuelCan], ["can2", FuelCan], ["jug", JUG], ["rock", null], ["discs", BOX], ["tape", TAPE], ["batteries", PACK]]:
		var it: Carryable = preload("res://scripts/items/Rock.gd").create() if row[1] == null else row[1].new()
		it.name = "L13" + String(row[0])
		pt.boot.world.add_child(it)
		out[row[0]] = it
	return out


var things := {}

## Every kind by hand from outside: looked at, E, and out and in again.
func _stow_all() -> void:
	var p := pt.p1()
	things = _make()
	things["jack"] = c.tyre.jack
	things["brace"] = c.tyre.brace
	var place := {"can1": c.storage_slots[0], "can2": c.storage_slots[1], "jug": c.storage_slots[2], "rock": c.storage_slots[3], "discs": c.storage_slots[4],
		"tape": VanStore.slot(c, "tape"), "batteries": VanStore.slot(c, "batteries"), "jack": VanStore.slot(c, "jack"), "brace": VanStore.slot(c, "wheel_brace")}
	for k: String in place:
		var it: Carryable = things[k]
		var slot: Node3D = place[k]
		if it.stowed_in != null:
			it.unstow()
		await _behind(0.0, 3.75, Vector3(0, 1.4, 2.5))
		it.global_position = p.global_position + Vector3.UP
		p.pick_up(it)
		await pt.physics_frames(20)
		var at := _place_of(k)
		await _look(p, at)
		var said := p.prompt_text
		await pt.tap(KEY_E)
		await pt.physics_frames(3)
		var own: bool = it.stowed_in != null and it.stowed_in.get_meta("accepts", k) == slot.get_meta("accepts", k) and (slot.has_meta("accepts") or it.stowed_in == slot)
		pt.check(own, "%s: '%s' puts it in its place" % [k, said.get_slice("\n", 0)])
		if it.stowed_in != slot:
			p.drop_held()
			it.stow(slot)
		await _look(p, at)
		said = p.prompt_text
		await pt.tap(KEY_E)
		await pt.physics_frames(3)
		pt.check(p.held == it, "%s: '%s' takes it out" % [k, said.get_slice("\n", 0)])
		p.drop_held()
		it.stow(slot)
	await _behind(0.0, 4.5, Vector3(0, 1.5, 2.6))
	await pt.shot("l13_van_full")
	await _behind(0.25, 3.7, Vector3(-0.8, 1.5, 2.6))
	await pt.shot("l13_van_left")
	await _behind(-0.25, 3.7, Vector3(1.2, 1.7, 3.3))
	await pt.shot("l13_van_right_door")
	await _behind(0.3, 3.8, Vector3(-1.2, 1.6, 3.4))
	await pt.shot("l13_van_left_door")


## Where a person looks for it: the middle of its zone, wherever the door has swung it.
func _place_of(k: String) -> Vector3:
	var nm: String = {"can1": "RackSlot0", "can2": "RackSlot1", "jug": "RackSlot2", "rock": "RackSlot3", "discs": "RackSlot4", "tape": "StoreArea_tape",
		"batteries": "StoreArea_batteries", "jack": "StoreArea_jack", "brace": "StoreArea_wheel_brace"}[k]
	return (c._body_root.get_node(nm) as Node3D).position


func _inside_still() -> void:
	var p := pt.p1()
	await _behind(0.0, 3.6, Vector3(0, 1.5, 2.6))
	await pt.wait(1.5)
	var from := c.global_position
	await pt.tap(KEY_SPACE)
	await pt.wait(0.6)
	pt.check(p.inside == c.cabin and _l(p.global_position).distance_to(Vector3(0, 0.78, 2.45)) < 0.1, "Space at the opening: P1 stands in the van (%s)" % _l(p.global_position))
	pt.check(c.global_position.distance_to(from) < 0.03, "the van stands still under them (%.3f m, %.2f m/s)" % [c.global_position.distance_to(from), c.linear_velocity.length()])
	await _look(p, Vector3(0, 1.7, -2.0))
	await pt.shot("l13_van_inside_fwd")
	await pt.hold_physics(KEY_W, 1.6)
	pt.check(_l(p.global_position).z < -0.6, "W walks to the front (%s)" % _l(p.global_position))
	for turn: float in [0.6, 1.9, 3.1, 4.4, 5.6]:
		p.yaw = c.cabin._heading() + turn
		await pt.hold_physics(KEY_W, 0.8)
		var l := _l(p.global_position)
		pt.check(absf(l.x) < 0.82 and l.z > -0.92 and l.z < 2.7 and absf(l.y - 0.78) < 0.02, "into every wall they stay inside (%s)" % l)
	# the tape off the door's strip with the doors shut, and laid down
	c.back_doors.set_open(false, true)
	_to(p, Vector3(0, 0.78, 1.3))
	await pt.physics_frames(2)
	await _look(p, Vector3(0.26, 2.02, 2.85))
	await pt.shot("l13_van_inside_back")
	var said := p.prompt_text
	await pt.tap(KEY_E)
	await pt.physics_frames(4)
	pt.check(p.held == things["tape"], "from inside, doors shut: '%s'" % said)
	await _look(p, Vector3(0, 0.9, 0.4))
	await pt.tap(KEY_E)
	await pt.wait(0.3)
	pt.check(p.held == null and c.cabin.place_of(things["tape"]).begins_with("floor"), "put down, it lies on the van's floor")


func _to(p: PlayerRig, at: Vector3) -> void:
	c.cabin.riders[p].at = at


## P2 drives bends, P1 walks up and down.
func _drive() -> void:
	var p := pt.p1()
	var q := pt.p2()
	q.enter_seat(c, c.seat_nodes["driver"], "driver")
	c.engine_on = true
	c.parking_brake = false
	c.debug_throttle = 1.0
	await _look(p, Vector3(0, 1.6, -2.0))
	var worst := 0.0
	var top := 0.0
	var eye_jump := 0.0
	var away := 0.0
	var walked := 0.0
	var was_yaw := p.yaw - c.cabin._heading()
	var last := _l(p.global_position)
	for k in 540:
		c.debug_steer = 0.55 * sin(k * 0.035)
		if c.linear_velocity.length() > 14.0:
			c.debug_throttle = 0.0
		elif c.linear_velocity.length() < 11.0:
			c.debug_throttle = 1.0
		if k % 120 == 0:
			pt.key(KEY_W, true)
			pt.key(KEY_S, false)
		elif k % 120 == 60:
			pt.key(KEY_W, false)
			pt.key(KEY_S, true)
		await pt.get_tree().physics_frame
		var l := _l(p.global_position)
		var drawn := c._body_root.get_global_transform_interpolated().affine_inverse() * p.cam.global_position
		away = maxf(away, maxf(absf(drawn.x), absf(drawn.y - 0.78 - 1.56)))
		walked += l.distance_to(last)
		eye_jump = maxf(eye_jump, l.distance_to(last))
		last = l
		worst = maxf(worst, absf(l.y - 0.78))
		top = maxf(top, c.linear_velocity.length())
		if k == 300:
			await pt.shot("l13_van_drive")
	pt.key(KEY_W, false)
	pt.key(KEY_S, false)
	c.debug_throttle = 0.0
	c.debug_steer = 0.0
	pt.check(top > 8.0 and p.inside == c.cabin, "P2 drove bends at up to %.1f m/s, P1 is still inside" % top)
	pt.check(walked > 3.0 and worst < 0.35, "P1 walked %.1f m meanwhile (feet within %.2f m of the floor)" % [walked, worst])
	pt.check(eye_jump < 0.35 and away < 0.6, "nothing threw them about (largest step %.2f m a tick, the eyes at most %.2f m off)" % [eye_jump, away])
	pt.check(absf(wrapf(p.yaw - c.cabin._heading() - was_yaw, -PI, PI)) < 0.05, "their look turns with the van")
	# something in the hand at speed; the van put elsewhere, P1 comes along
	await pt.reset_camper(60)
	c.parking_brake = false
	pt.check(p.inside == c.cabin, "the van moved to another place, P1 with it")
	c.debug_throttle = 1.0
	await _look(p, c._body_root.get_node("FloorThing").position if c._body_root.has_node("FloorThing") else Vector3(0, 1, 0.8))
	await pt.tap(KEY_E)
	await pt.wait(2.0)
	pt.check(p.held == things["tape"] and c.linear_velocity.length() > 2.0 and _l(p.held.global_position).distance_to(_l(p.head.global_position)) < 1.2, "picked up at %.1f m/s it stays in the hand, %.2f m from the eyes: '%s'" % [c.linear_velocity.length(), _l(p.held.global_position).distance_to(_l(p.head.global_position)) if p.held != null else -1.0, p.prompt_text])
	_to(p, Vector3(0, 0.78, 1.5))
	await _look(p, _place_of("tape"))
	await pt.tap(KEY_E)
	await pt.physics_frames(4)
	pt.check(c.stowed_item(VanStore.slot(c, "tape")) == things["tape"], "and goes back on its peg while driving")
	c.debug_throttle = 0.0


func _seats() -> void:
	var p := pt.p1()
	var q := pt.p2()
	_to(p, Vector3(0, 0.78, -0.5))
	await _look(p, Vector3(0.62, 1.7, -1.15))
	await pt.shot("l13_van_to_seat")
	var said := p.prompt_text
	await pt.tap(KEY_F)
	await pt.wait(0.4)
	pt.check(p.seat_role == "passenger" and p.inside == null, "on the move into the passenger's seat: '%s'" % said)
	# back again, by looking between the seats
	p._seat_yaw = deg_to_rad(116.0)
	p.pitch = -0.1
	await pt.wait(0.3)
	said = p.prompt_text
	await pt.shot("l13_van_from_seat")
	await pt.tap(KEY_F)
	await pt.wait(0.4)
	pt.check(p.inside == c.cabin and p.seat == null and c.passenger == null, "and into the back: '%s'" % said)
	q.force_exit = true
	c.set_parking_brake(true)
	await pt.wait(3.0)
	await _look(p, Vector3(-0.62, 1.7, -1.15))
	await pt.tap(KEY_F)
	await pt.wait(0.4)
	pt.check(c.driver == p, "the driver's seat too")
	p._seat_yaw = deg_to_rad(-116.0)
	await pt.wait(0.3)
	await pt.tap(KEY_F)
	await pt.wait(0.4)
	pt.check(p.inside == c.cabin and c.driver == null, "and back")
	# out through the doors, on foot
	_to(p, Vector3(0, 0.78, 1.9))
	await _look(p, Vector3(0, 1.5, 2.9))
	said = p.prompt_text
	pt.log_line("inside, at the doors: looks at %s, stands %s, chair %s, eyes %s, held %s, doors %s" % [p.ray.get_collider(), _l(p.global_position),
		c.cabin.riders.get(p, {}).get("chair"), _l(p.head.global_position), p.held, c.back_doors.open])
	await pt.shot("l13_van_inside_doors")
	await pt.tap(KEY_E)
	await pt.wait(1.0)
	pt.check(c.back_doors.open, "the doors open from inside: '%s'" % said)
	await _look(p, Vector3(0, 1.5, 6.0))
	await pt.hold_physics(KEY_W, 0.8)
	await pt.wait(0.5)
	pt.check(p.inside == null and _l(p.global_position).z > 3.2 and p.is_on_floor(), "walking on, P1 stands on the road (%s)" % _l(p.global_position))


func _crash_and_save() -> void:
	c.back_doors.set_open(false, true)
	var at := {}
	for k: String in things:
		at[k] = things[k].stowed_in
	c.set_parking_brake(false)
	c.get_node("VanDamage").call("hit", 12.0, Vector3(0, 0, -2.9), 3500.0)
	c.apply_central_impulse(-c.global_basis.z * c.mass * 6.0 + Vector3.UP * c.mass * 3.0)
	c.apply_torque_impulse(Vector3(1500, 4000, 2500))
	await pt.wait(2.0)
	for k: String in things:
		pt.check(at[k] != null and things[k].stowed_in == at[k] and things[k].position.length() < 0.6, "%s is in its place after a crash" % k)
	# P1 inside with something on the floor, saved and loaded
	c.recover()
	c.repair_all()
	await pt.wait(1.5)
	var p := pt.p1()
	c.cabin.enter(p, Vector3(0, 0.78, 0.0))
	things["tape"].unstow()
	c.cabin.lay(things["tape"], Vector3(0.1, 0.78, 1.0))
	await pt.wait(0.2)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.collect(pt.boot)))
	for k: String in things:
		things[k].unstow()
	p.let_go_of_everything()
	await pt.wait(0.5)
	SaveGame.apply(pt.boot, saved)
	await pt.wait(1.0)
	for k: String in things:
		var it := pt.boot.world.find_child(String(things[k].name) if is_instance_valid(things[k]) else "L13" + k, true, false) as Carryable
		pt.check(it != null and it.stowed_in != null and (it.stowed_in.name.begins_with("FloorPlace") if k == "tape" else it.stowed_in == at[k]), "%s is back in its place after a load" % k)
	pt.check(p.inside == c.cabin, "P1 is in the van after a load")
	p.let_go_of_everything()
	await pt.wait(0.3)
	pt.check(p.inside == null and _l(p.global_position).z > 3.0, "a bookmark's 'let go' puts them out")
	pt.check(p.knocked_t <= 0.0 and c.linear_velocity.length() < 1.0, "and neither they nor the van are thrown (%.1f m/s)" % c.linear_velocity.length())


## The old wheel change, by one player, with the doors open (PlayTest's own steps).
func _tyre() -> void:
	await pt.reset_camper(60)
	c.set_parking_brake(true)
	c.repair_all()
	c.tyre.tools_home()
	c.puncture(true, c.to_global(Vector3(2.0, 0, -3.0)))
	c.back_doors.set_open(true, true)
	await pt.wait(1.0)
	await pt._change_tyre(pt.p1(), false)
