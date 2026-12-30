extends RefCounted
## One key for one purpose (List 14, 15 to 17, 24, 26, 27): E never drops, X does; F in and out of a seat; B the bonnet;
## a hold that is done stays done until the key is let go; E puts a thing on a table; Space jumps into the open back.

const TAPE := preload("res://scripts/items/TapeRoll.gd")

var pt: PlayTest
var c: Camper
var p: PlayerRig


func run(t: PlayTest) -> void:
	pt = t
	c = pt.camper()
	p = pt.p1()
	pt.plain_e = true                # this test is about which key does what
	pt.boot.builder.traffic.flow = false
	await pt.fresh_hands()
	c.repair_all()
	await pt.reset_camper(60)
	await _drop()
	await _seat()
	await _bonnet()
	await _done()
	await _back()
	await _torch()
	pt.plain_e = false


func _w(at: Vector3) -> Vector3:
	return c._body_root.global_transform * at


func _look(at: Vector3) -> void:
	for k in 3:
		var d := at - p.head.global_position
		p.yaw = atan2(-d.x, -d.z)
		p.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		await pt.physics_frames(4)


func _tape() -> Carryable:
	var it := TAPE.new()
	pt.boot.world.add_child(it)
	it.global_position = p.head.global_position
	p.pick_up(it)
	return it


func _drop() -> void:
	await pt.place_player(p, pt._on_ground(_w(Vector3(6, 0, 0))), 0.0)
	var brace: Carryable = c.tyre.brace
	if brace.stowed_in != null:
		brace.unstow()
	c.tyre._take(p, brace)           # as the game does: into the hand at once, not 6 m away (out of reach it is dropped)
	p.pitch = -0.4
	await pt.physics_frames(10)
	pt.check(p.prompt_text.contains("[X]  Drop") and not p.prompt_text.contains("[E]"), "the brace in hand: '%s'" % p.prompt_text)
	await pt.tap(KEY_E)
	pt.check(p.held == brace, "E keeps it in the hand")
	await pt.tap(KEY_X)
	pt.check(p.held == null, "X drops it")
	# on a table top, out in the open
	var top := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.2, 0.8, 0.8)
	cs.shape = box
	top.add_child(cs)
	pt.boot.world.add_child(top)
	var ahead := p.global_position + Vector3(0, 0.4, -1.3)
	top.global_position = ahead
	var it := _tape()
	await _look(ahead + Vector3.UP * 0.4)
	pt.check(p.prompt_text.contains("[E]  Put"), "at a table: '%s'" % p.prompt_text)
	await pt.tap(KEY_E)
	await pt.wait(0.8)
	pt.check(p.held == null and it.global_position.distance_to(ahead + Vector3.UP * 0.4) < 0.25, "E puts it there (%.2f m off)" % it.global_position.distance_to(ahead + Vector3.UP * 0.4))
	it.queue_free()
	top.queue_free()


func _seat() -> void:
	c.door_locks.set_lock("driver", false)
	c.door_locks.set_lock("passenger", false)
	await pt.place_player(p, pt._on_ground(_w(Vector3(2.9, 0, -1.8))), 0.0)
	await _look(_w(Vector3(1.27, 1.74, -1.8)))
	pt.check(p.prompt_text.begins_with("[F]"), "at the cab door: '%s'" % p.prompt_text)
	await pt.tap(KEY_E)
	pt.check(p.seat == null, "E does not get in")
	await pt.tap(KEY_F)
	pt.check(p.seat != null, "F gets in")
	await pt.wait(0.4)
	await pt.tap(KEY_E)
	pt.check(p.seat != null, "E does not throw them out")
	await pt.tap(KEY_F)
	await pt.wait(0.3)
	pt.check(p.seat == null, "F gets out")


func _bonnet() -> void:
	await pt.place_player(p, pt._on_ground(_w(Vector3(0, 0, -5.4))), 0.0)
	await _look(_w(Vector3(0, 1.45, -4.0)))
	var was: bool = c.bonnet.open
	pt.check(p.prompt_text.begins_with("[B]"), "at the bonnet: '%s'" % p.prompt_text)
	await pt.tap(KEY_E)
	pt.check(c.bonnet.open == was, "E leaves it shut")
	await pt.tap(KEY_B)
	pt.check(c.bonnet.open != was, "B opens it")
	c.bonnet.set_open(false)


## The tarp, whatever its key: held on after it is over the van it stays there; let go and held again it comes off.
func _done() -> void:
	var zone := c._body_root.get_node_or_null("TarpCornerR") as Node3D
	if zone == null:
		pt.log_line("no TarpCornerR: the hold is not tried")
		return
	var k: Key = InputDevice.KEYS[Hands.act_of(zone)]
	await pt.place_player(p, pt._on_ground(_w(Vector3(3.2, 0, 2.85))), 0.0)
	await _look(zone.global_position)
	pt.key(k, true)
	await pt.wait(0.1)
	var flips := 0
	var last: bool = c.attack.tarped
	for i in 60 * 14:
		await pt.physics_frames(1)
		if c.attack.tarped != last:
			last = c.attack.tarped
			flips += 1
			if flips == 1:
				i = 0
		if flips == 1 and p.dev.held("interact" if k == KEY_E else "tarp"):
			flips = 9
	pt.key(k, false)
	pt.check(flips == 1 and c.attack.tarp_work == 0.0, "held on for 14 s: %d change, nothing begun again" % flips)
	await pt.wait(0.2)
	pt.key(k, true)
	await pt.wait(0.6)
	pt.check(c.attack.tarp_work > 0.0, "let go and held again, it goes on")
	pt.key(k, false)
	c.attack.set_tarp(false)


func _back() -> void:
	c.back_doors.set_open(true, true)
	await pt.place_player(p, pt._on_ground(_w(Vector3(0, 0, 3.9))), 0.0)
	await _look(_w(Vector3(0, 1.4, 1.0)))
	pt.check(not p.prompt_text.contains("Step into"), "no button at the open back: '%s'" % p.prompt_text)
	await pt.tap(KEY_SPACE)
	await pt.wait(0.6)
	pt.check(p.inside == c.cabin, "Space jumps in")
	if p.inside == null:
		return
	var it := _tape()
	c.cabin.riders[p].at = Vector3(0.0, 0.78, 1.4)
	await _look(_w(Vector3(-0.75, 1.465, 1.6)))
	pt.check(p.prompt_text.contains("[E]  Put"), "at the van's table: '%s'" % p.prompt_text)
	await pt.shot("l14_keys_table")
	await pt.tap(KEY_E)
	await pt.wait(0.4)
	var l := c._body_root.global_transform.affine_inverse() * it.global_position
	pt.check(p.held == null and l.y > 1.40 and l.x < -0.5, "E lays it on the table (%s)" % l)
	await pt.shot("l14_keys_laid")
	var place: String = c.cabin.place_of(it)
	it.unstow()
	c.cabin.put(it, place)
	l = c._body_root.global_transform.affine_inverse() * it.global_position
	pt.check(l.y > 1.40 and l.x < -0.5, "saved and loaded it lies there too (%s, %s)" % [place, l])
	await pt.physics_frames(4)
	await pt.tap(KEY_E)
	await pt.physics_frames(4)
	pt.check(p.held == it, "and E takes it again: '%s'" % p.prompt_text)
	p.drop_held()
	c.cabin.step_out(p)
	it.queue_free()
	c.back_doors.set_open(false, true)


func _torch() -> void:
	await pt.place_player(p, pt._on_ground(_w(Vector3(8, 0, 0))), 0.0)
	p.yaw = atan2(-c.global_basis.x.x, -c.global_basis.x.z)
	p.pitch = 0.6
	p.flashlight_seconds = 600.0
	p._torch_offs = 0
	if p.flashlight.visible:
		p.toggle_flashlight()
	await pt.tap(KEY_L)
	await pt.physics_frames(4)
	pt.check(p.prompt_text == "[L]  Torch off", "the torch on: '%s'" % p.prompt_text)
	await pt.shot("l14_keys_torch")
	await pt.tap(KEY_L)
	await pt.physics_frames(4)
	pt.check(not p.flashlight.visible and p.prompt_text == "", "L puts it out")
