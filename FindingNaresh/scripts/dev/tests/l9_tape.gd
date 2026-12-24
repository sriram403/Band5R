extends RefCounted
## One roll of tape mends what is broken when it is taken, four things at most, then it is used up (the user, 2026-12-24).
const Tape := preload("res://scripts/items/TapeRoll.gd")


func run(pt: PlayTest) -> void:
	await pt.fresh_hands()
	await pt.reset_camper(60)
	var c := pt.camper()
	c.set_parking_brake(true)
	var d: Node = c.get_node("VanDamage")
	var p := pt.p1()
	for nm in ["TownTape", "GarageTape", "HutTape", "WindmillTape"]:
		var t := pt.boot.world.find_child(nm, true, false) as Carryable
		pt.check(t != null, "a roll lies there: %s" % nm)
		if t == null or nm == "TownTape":
			continue
		var from := t.global_position
		var ray := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.02, from + Vector3.DOWN * 1.5, 1, [t.get_rid()])
		var hit: Dictionary = t.get_world_3d().direct_space_state.intersect_ray(ray)
		var gap: float = from.y - (hit["position"] as Vector3).y - 0.028 if not hit.is_empty() else INF
		pt.check(absf(gap) < 0.04, "%s lies on its shelf (%.3f m off)" % [nm, gap])
		await _pic(pt, "l9_tape_" + nm, from)
	for row: Array in [[2, 2, 0], [3, 3, 0], [4, 4, 0], [6, 4, 2]]:
		d.repair_all()
		for i in int(row[0]):
			d._break(i)
		var roll := Tape.new()
		pt.boot.world.add_child(roll)
		roll.global_position = p.global_position + Vector3.UP
		p.pick_up(roll)
		var mended := 0
		for i in int(row[0]):
			if not is_instance_valid(roll) or roll.is_queued_for_deletion():
				break
			d._tape_part(d.parts[i], p, roll, 5.0)
			mended += int(d.parts[i].state == 2)
			await pt.wait(0.1)
		pt.check(mended == int(row[1]) and d.broken() == int(row[2]), "%d broken: one roll mends %d, %d stay broken" % [row[0], mended, d.broken()])
		pt.check(not is_instance_valid(roll) and p.held == null, "%d broken: then it is used up, the hands are empty" % row[0])
	# a crash after it was taken and started on does not add to it; saved half used
	d.repair_all()
	d._break(0)
	d._break(1)
	var r2 := Tape.new()
	r2.name = "TestTape"
	pt.boot.world.add_child(r2)
	r2.global_position = p.global_position + Vector3.UP
	p.pick_up(r2)
	d._tape_part(d.parts[0], p, r2, 5.0)
	d._break(2)
	p.drop_held()
	p.pick_up(r2)
	pt.check(r2.left == 1, "started on, new damage does not add to it (%d left)" % r2.left)
	p.drop_held()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.collect(pt.boot)))
	r2.free()
	SaveGame.apply(pt.boot, saved)
	await pt.wait(0.5)
	var back: Node = pt.boot.world.find_child("TestTape", true, false)
	pt.check(back != null and back.left == 1 and back.took == 2, "a save keeps the half used roll")
	if back != null:
		back.queue_free()
	d.repair_all()


func _pic(pt: PlayTest, tag: String, at: Vector3) -> void:
	var space := pt.p1().get_world_3d().direct_space_state
	var from := at + Vector3(0.0, 0.6, 0.9)
	for k in 8:          # from a side nothing stands in the way of
		var way := Vector3(0, 0.6, 1.1).rotated(Vector3.UP, k * TAU / 8.0)
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.08, at + way, 1)).is_empty():
			from = at + way
			break
	var cam := Camera3D.new()
	cam.near = 0.05
	cam.fov = 60.0
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	pt.boot.viewports[0].add_child(cam)
	cam.global_transform = Transform3D(Basis.looking_at(at - from, Vector3.UP), from)
	cam.current = true
	await pt.wait(0.2)
	await pt.shot(tag)
	cam.queue_free()
	pt.p1().cam.current = true
