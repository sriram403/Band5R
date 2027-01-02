extends RefCounted

func run(pt: PlayTest) -> void:
	var c := pt.camper()
	var d := c.get_node("VanDamage")
	var p := pt.p1()
	c.set_parking_brake(true)
	c.coolant = 1
	c.fuel = 30
	await pt.seat_p1_driver()
	await pt.wait(1.2)
	d._open(0)
	d._open(1)
	await pt.wait(0.5)
	var start: float = d.holes[0].size
	await pt.shot("leak_cab")
	await pt.wait(1.5)
	pt.check(d.holes[0].puddle >= 0 and d.holes[0].size - start > 0.10, "puddle grows visibly in 1.5 seconds")
	var lamp := c.cab.find_child("LeakLamp", true, false) as Node3D
	var rear := c.back_doors.find_child("LeakPlate", true, false) as Node3D
	pt.check(lamp != null and rear != null, "matching leak lights")
	if lamp != null and rear != null:
		const GLASS := 2.995        # the face of the back window, which is joined to the door (VanDoors)
		var gap := INF
		for m: MeshInstance3D in rear.find_children("*", "MeshInstance3D", true, false):
			gap = minf(gap, _face(c, m).position.z - GLASS)
		var board := _face(c, rear.get_child(0) as MeshInstance3D)
		pt.check(gap > 0.0005, "the sign stands clear of the glass %.4f" % gap)
		pt.check(board.size.y > 0.5, "the sign is big enough for 10 m: %.2f" % board.size.y)
	p.exit_vehicle()
	await pt.wait(1.2)
	await pt.place_player(p, c.to_global(Vector3(0, 0, 13)), 0)
	await pt.look_at_point(p, c._body_root.to_global(Vector3(0, 1.45, 3)))
	await pt.shot("leak_rear")
	var tape := preload("res://scripts/items/TapeRoll.gd").new()
	pt.boot.world.add_child(tape)
	tape.global_position = p.global_position + Vector3.UP
	p.pick_up(tape)
	for i in 2:
		var h: Variant = d.holes[i]
		var at := Vector3(0.64, 0, -5.65) if i == 0 else Vector3(-2.7, 0, 0.75)
		await pt.place_player(p, c.to_global(at), 0)
		await pt.look_at_point(p, h.root.global_position)
		await pt.wait(0.4)
		await pt.shot("leak_%d" % i)
		# 2027-01-02 (the user): no running noise any more, each drop is heard as it lands
		var fell: int = h.drip.landed
		var plips: int = h.drip.heard
		await pt.wait(2.0)
		fell = h.drip.landed - fell
		plips = h.drip.heard - plips
		pt.check(h.drip.emitting and fell >= 4, "steady drops %d: %d in 2 s" % [i, fell])
		pt.check(plips == fell, "each heard where it lands %d: %d" % [i, plips])
		pt.check(p.prompt_text.contains("tape the leak"), "aim %d %s" % [i, p.prompt_text])
		await pt.hold_physics(KEY_E, 4.4)
		await pt.wait(0.8)
		plips = h.drip.heard
		await pt.wait(1.5)
		pt.check(h.state == 2 and not h.drip.emitting and h.drip.heard == plips, "taped and silent %d" % i)
		if lamp != null and rear != null:
			pt.check(lamp.get_node("Lit").visible == (i == 0) and rear.get_node("Lit").visible == (i == 0), "both warnings until last repair")
	var n: int = d._spot_n
	d._open(1)
	c.set_parking_brake(false)
	c.linear_velocity = -c.global_basis.z * 7
	await pt.wait(1.7)
	pt.check(d._spot_n - n >= 7, "moving leak leaves a trail %d" % (d._spot_n - n))
	await pt.look_at_point(p, c.global_position)
	await pt.shot("leak_trail")
	# it runs already before anybody sits down (the hose at the start): said once he does, and only once
	c.linear_velocity = Vector3.ZERO
	c.set_parking_brake(true)
	d._open(0)
	await pt.wait(0.5)
	await pt.seat_p1_driver()
	await pt.wait(0.6)
	pt.check(p.thought.contains("running out of the van"), "who sits down in a leaking van says so: '%s'" % p.thought)
	await pt.wait(8.0)
	pt.check(not p.thought.contains("running out of the van"), "and not again and again ('%s')" % p.thought)


func _face(c: Camper, m: MeshInstance3D) -> AABB:
	return (c._body_root.global_transform.affine_inverse() * m.global_transform) * m.get_aabb()
