extends RefCounted
## The skips beside the road (the user, List 7): where they stand, a tyre in with E, one thrown in, one out again.


func run(pt: PlayTest) -> void:
	var p := pt.p1()
	var q := pt.p2()
	for who in [p, q]:
		if who.seat != null:
			who.force_exit = true
			await pt.physics_frames(3)
		who.drop_held()
	var bins := pt.get_tree().get_nodes_in_group("waste_bin")
	pt.check(bins.size() >= 6 and bins.size() <= 8, "6 to 8 bins along the route (%d)" % bins.size())
	for n in bins:
		var b := n as WasteBin
		var tag := String(b.name).trim_prefix("WasteBin_")
		var at := b.global_position
		var place := at
		for row: Array in WasteBin.AT:
			if row[0] == tag:
				place = Vector3(row[2].x, at.y, row[2].y)
		if tag == "roadworks":        # it is placed from the road works, not from the table's point
			place = (b.get_parent().get_node("RoadworksNails") as Node3D).global_position
		pt.check(at.distance_to(place) < 170.0, "%s: near its place (%.0f m)" % [tag, at.distance_to(place)])
		var gap := 0.0
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var g := b.to_global(Vector3(c.x * 0.85, 0, c.y * 0.75))
			gap = maxf(gap, absf(g.y - Landscape.ground(g.x, g.z)))
		pt.check(gap < 0.35, "%s: stands on the ground (corner off by %.2f m)" % [tag, gap])
		var near := INF
		for sx: float in [-1.2, 1.2]:
			for sz: float in [-0.85, 0.85]:
				var g := b.to_global(Vector3(sx, 0, sz))
				near = minf(near, Landscape.road_distance(g.x, g.z))
		pt.check(near > Landscape.ROAD_HALF + 0.8, "%s: off the asphalt (nearest corner %.1f m from the middle)" % [tag, near])
		var stand := b.to_global(Vector3(0.2, 0, 2.6))
		stand.y = Landscape.ground(stand.x, stand.z) + 0.1
		await pt.place_player(p, stand, 0.0)
		await pt.wait(1.2)
		var shape := BoxShape3D.new()
		shape.size = Vector3(2.4, 0.8, 1.6)
		var qq := PhysicsShapeQueryParameters3D.new()
		qq.shape = shape
		qq.transform = Transform3D(b.global_basis.orthonormalized(), b.to_global(Vector3(0, 0.95, 0)))
		qq.collision_mask = 1 | 8
		qq.exclude = [(b.get_node("Skip") as StaticBody3D).get_rid()]
		var hits := b.get_world_3d().direct_space_state.intersect_shape(qq).map(func(h): return String(h["collider"].name))
		pt.check(hits.is_empty(), "%s: nothing else stands in it %s" % [tag, hits])
		await pt.look_at_point(p, b.to_global(Vector3(0, 0.7, 0)))
		var front := b.to_global(Vector3(0.2, 0, 1.45))
		await pt._key_walk(p, front, 4.0)
		var got := b.to_local(p.global_position)
		pt.check(absf(got.x) < 1.4 and got.z < 2.1 and got.z > 0.7, "%s: walked up to it (%s)" % [tag, got])
		var back := b.to_global(Vector3(1.6, 0, 5.0))
		back.y = Landscape.ground(back.x, back.z) + 0.1
		await pt.place_player(p, back, 0.0)
		await pt.look_at_point(p, b.to_global(Vector3(0, 0.9, 0)))
		await pt.wait(0.6)
		await pt.shot("l7_bin_" + tag)
	# the wheels, at the skip by the road works
	var b: WasteBin = null
	for n in bins:
		if String(n.name) == "WasteBin_roadworks":
			b = n
	await _wheel(pt, p, b, SpareWheel.make_flat(), "BinFlatA", -0.4, 1.35)
	var a := b.get_parent().get_node("BinFlatA") as SpareWheel
	await pt.look_at_point(p, b.to_global(Vector3(-0.3, 0.6, 0)))
	await pt.wait(0.3)
	pt.check("Throw the tyre in" in p.prompt_text, "the prompt offers it (%s)" % p.prompt_text)
	await pt.shot("l7_bin_prompt")
	await pt.tap(KEY_E)
	await pt.wait(2.5)
	pt.check(p.held == null and b.holds(a), "E: the flat tyre lies in the bin (%s)" % b.to_local(a.global_position))
	await _wheel(pt, p, b, SpareWheel.make_flat(), "BinFlatB", 0.4, 2.3)
	var c := b.get_parent().get_node("BinFlatB") as SpareWheel
	await pt.look_at_point(p, b.to_global(Vector3(0.4, 1.9, 0)))
	await pt.wait(0.4)
	p.throw_held()
	await pt.wait(3.0)
	pt.check(b.holds(c), "thrown: the second one lies in the bin (%s)" % b.to_local(c.global_position))
	pt.check(b.holds(a), "the first one is still in it")
	await _stand(pt, p, b, 0.0, 1.35)
	await pt.look_at_point(p, b.to_global(Vector3(0, 0.3, 0)))
	await pt.wait(0.4)
	await pt.shot("l7_bin_inside")
	# a save knows what lies in it
	var saved := SaveGame.collect(pt.boot)
	c.global_position = b.to_global(Vector3(0, 0.6, 4.0))
	await pt.wait(1.0)
	pt.check(not b.holds(c), "moved out by hand, the bin knows it is gone")
	SaveGame.apply(pt.boot, saved)
	await pt.wait(2.0)
	pt.check(b.holds(a) and b.holds(c), "after loading the save both lie in it again")
	await _stand(pt, p, b, 0.0, 1.35)
	# out again: nothing is lost in there
	await pt.look_at_point(p, c.global_position)
	await pt.wait(0.3)
	await pt.tap(KEY_E)
	await pt.wait(0.8)
	var out := p.held
	pt.check(out == a or out == c, "a tyre is picked out again (%s)" % p.prompt_text)
	await pt.hold_physics(KEY_S, 1.2)
	pt.check(p.held != null and p.held == out and absf(b.to_local(p.held.global_position).z) > 0.9, "and carried away from it")
	p.drop_held()


func _stand(pt: PlayTest, p: PlayerRig, b: WasteBin, x: float, z: float) -> void:
	var at := b.to_global(Vector3(x, 0, z))
	at.y = Landscape.ground(at.x, at.z) + 0.1
	await pt.place_player(p, at, 0.0)
	await pt.wait(0.5)


func _wheel(pt: PlayTest, p: PlayerRig, b: WasteBin, w: SpareWheel, nm: String, x: float, z: float) -> void:
	await _stand(pt, p, b, x, z + 1.5)
	w.name = nm
	b.get_parent().add_child(w)
	w.global_position = p.global_position + Vector3.UP * 1.2
	p.pick_up(w)
	await _stand(pt, p, b, x, z)
