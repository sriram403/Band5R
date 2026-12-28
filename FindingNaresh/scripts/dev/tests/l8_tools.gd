extends RefCounted
## (List 13: the tape lives on the inside of the right back door now, the spare hangs on that door, the crate stands inside.)
## At the town's fuel station: the jacking mark, a flat hung on the back upright, the tape's place in the van (List 8).


func run(pt: PlayTest) -> void:
	var c := pt.camper()
	var t: Variant = c.tyre
	var p := pt.p1()
	(pt.boot.builder.traffic as Traffic).density = 0.0      # they stand in the road: a passing car threw them
	var town := pt.boot.world.get_node("TownFuel") as TownFuel
	c.tyre_flat = false
	c.spare_available = true
	t.flat_on_back = false
	t.tools_home()
	c.refresh_tyre_visuals()
	await pt.van_to(pt.boot.builder.poi["town_fuel"])
	c.set_parking_brake(true)
	await pt.wait(1.5)
	# 1: the jack in the hands
	c.puncture(true, c.to_global(Vector3(2.0, 0, -3.0)))
	var glow: Node3D = t._lit[1.0]
	pt.check(not glow.visible, "nobody carries the jack: the mark is only paint")
	p.pick_up(t.jack)
	await pt.face_point(p, c._body_root.to_global(Vector3(1.2, 0.85, -1.33)), 2.3, c.global_basis.x)
	await pt.wait(0.5)
	pt.check(glow.visible and not (t._lit[-1.0] as Node3D).visible, "jack in the hands: the arrow at the flat glows, only that one")
	await pt.shot("l8_tools_jack_mark")
	await pt.face_point(p, t.point("jack"), 1.5, -c.global_basis.x)
	await pt.face_point(p, c._body_root.to_global(Vector3(-1.2, 0.75, -1.33)), 1.5, -c.global_basis.x)
	await pt.wait(0.3)
	pt.check(p.prompt_text.contains("other side"), "the wrong sill points to the other: '%s'" % p.prompt_text)
	await pt.face_point(p, c._body_root.to_global(Vector3(1.2, 0.75, -1.33)), 1.5, c.global_basis.x)
	await pt.wait(0.3)
	pt.check(p.prompt_text.contains("red mark"), "the right one offers it: '%s'" % p.prompt_text)
	await pt.shot("l8_tools_jack_prompt")
	await pt.tap(KEY_E)
	await pt.wait(0.3)
	pt.check(t.jack_placed(), "E there puts the jack under")
	t.tools_home()
	# 2 and 3: the flat onto the empty mount
	c.tyre_flat = false
	c.spare_available = false
	c.refresh_tyre_visuals()
	var flat := SpareWheel.make_flat()
	pt.boot.world.add_child(flat)
	flat.global_position = p.global_position + Vector3.UP
	p.pick_up(flat)
	await pt.face_point(p, t.point("spare"), 1.6, c.global_basis.z)
	await pt.wait(0.6)
	pt.check(p.prompt_text.contains("Hold to hang"), "the mount offers it: '%s'" % p.prompt_text)
	pt.key(KEY_E, true)
	await pt.wait(0.8)
	var u: float = t.hang_u
	pt.check(u > 0.2 and u < 0.7 and t._hang_look.visible, "held: the wheel is on its way up (%.2f)" % u)
	await pt.shot("l8_tools_hang_half")
	pt.key(KEY_E, false)
	await pt.wait(0.5)
	pt.check(t.hang_u == 0.0 and p.held == flat and flat.visible, "let go early: it is in the hands again")
	pt.key(KEY_E, true)
	await pt.wait(1.65)
	await pt.shot("l8_tools_hang_strap")
	await pt.wait(0.8)
	pt.key(KEY_E, false)
	await pt.wait(0.3)
	pt.check(t.flat_on_back and p.held == null, "the flat hangs on the back")
	_upright(pt, "hung")
	await pt.shot("l8_tools_hung")
	# 4: the tape
	var tape: Carryable = town.tape
	p.pick_up(tape)
	tape.global_position = p.hold_point(tape)
	var slot := VanStore.slot(c, "tape")
	c.back_doors.set_open(false, true)
	pt.check((c._body_root.global_transform.affine_inverse() * slot.global_position).z < 2.9, "its place is inside the van")
	c.back_doors.set_open(true, true)
	await pt.physics_frames(3)
	var area := c._body_root.get_node("StoreArea_tape") as Node3D
	pt.check(not c._rack_takes(c.storage_slots[3], tape), "the crate at the back does not take it")
	await pt.face_point(p, area.global_position, 1.5, c.global_basis.z - c.global_basis.x)
	await pt.wait(0.5)
	pt.check(p.prompt_text.contains("Put the tape away"), "the peg on the open door offers itself: '%s'" % p.prompt_text)
	await pt.shot("l8_tools_tray_empty")
	await pt.tap(KEY_E)
	await pt.wait(0.4)
	pt.check(c.stowed_item(slot) == tape and p.held == null, "the tape is in its place")
	await pt.shot("l8_tools_tray_tape")
	c.get_node("VanDamage").call("hit", 12.0, Vector3(0, 0, -2.9), 3500.0)
	c.set_parking_brake(false)
	c.apply_central_impulse(-c.global_basis.z * c.mass * 4.0 + Vector3.UP * c.mass * 2.0)
	await pt.wait(1.5)
	pt.check(c.stowed_item(slot) == tape, "a crash and a jolt leave the tape there")
	_upright(pt, "after a crash")
	c.set_parking_brake(true)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.collect(pt.boot)))
	c._take_from(p, slot)
	p.drop_held()
	t.flat_on_back = false
	c.refresh_tyre_visuals()
	SaveGame.apply(pt.boot, saved)
	await pt.wait(1.0)
	pt.check(c.stowed_item(slot) != null and c.stowed_item(slot).kind == "tape", "after a load the tape is in its place")
	pt.check(t.flat_on_back, "after a load the flat still hangs")
	_upright(pt, "after a load")
	await pt.face_point(p, area.global_position, 1.5, c.global_basis.z - c.global_basis.x)
	await pt.wait(0.3)
	await pt.tap(KEY_E)
	await pt.wait(0.3)
	pt.check(p.held != null and p.held.kind == "tape", "E takes the tape out again: '%s'" % p.prompt_text)
	p.drop_held()
	# a wheel in the crate stands on the shelf
	var w := SpareWheel.make_flat()
	pt.boot.world.add_child(w)
	w.stow(c.storage_slots[3])
	await pt.wait(0.2)
	var low := (c._body_root.global_transform.affine_inverse() * w.global_position).y - 0.44 * SpareWheel.SAG
	pt.check(low > VanStore.SHELF - 0.02 and low < VanStore.SHELF + 0.08, "a flat in the crate stands on the shelf (its foot at %.2f, the shelf %.2f)" % [low, VanStore.SHELF])
	await pt.face_point(p, c._body_root.to_global(Vector3(0.2, 1.4, 3.2)), 2.6, c.global_basis.z)
	await pt.shot("l8_tools_back")


## The drawn wheel's axle runs level and along the van, against the doors.
func _upright(pt: PlayTest, when: String) -> void:
	var c := pt.camper()
	var m := c._spare_mesh
	var open: bool = c.back_doors.open
	c.back_doors.set_open(false, true)
	var axle := m.global_basis.x.normalized()
	pt.check(m.visible and absf(axle.dot(c.global_basis.z.normalized())) > 0.99 and m.position.distance_to(Vector3(c.back_doors.SPARE_X, 2.05, 3.17)) < 0.02,
		"%s: it hangs upright, flat against the doors (axle %.2f along the van)" % [when, absf(axle.dot(c.global_basis.z.normalized()))])
	c.back_doors.set_open(open, true)
