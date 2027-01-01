extends RefCounted

const LINE := "Wait for the truck to turn. Then you can go around me."

func run(pt: PlayTest) -> void:
	var c := pt.camper()
	var y := pt.boot.world.get_node("TrafficYard") as TrafficYard
	var car: TrafficCar = y.traffic.entries[1]["car"]
	car.set_physics_process(false)
	car.set_process(false)
	car.visible = true
	car.mind = TrafficCar.Mind.PASSIVE
	c.set_parking_brake(true)
	await pt.p2_pad()
	await pt.seat_p1_driver()
	pt.boot._set_layout(Boot.Layout.SIDE_BY_SIDE)
	await pt.wait(1.2)
	car.global_transform = c._body_root.global_transform * Transform3D(Basis.IDENTITY, Vector3(-0.6, 0.2, -10))
	car.reset_physics_interpolation()
	await pt.place_player(pt.p2(), c.to_global(Vector3(2.6, 0, -6)), 0)
	await pt.look_at_point(pt.p2(), car.global_position + Vector3.UP)
	await pt.tap(KEY_H)
	var b := CarBubble.say(car, LINE, 4, Vector3.ZERO, 8)
	await pt.wait(0.55)
	await pt.shot("bubble_first")
	for i in 2:
		var l: Control = pt.boot.huds[i].get_node("BubbleLayer")
		var road := Rect2(l.size * Vector2(0.28, 0.39), l.size * Vector2(0.44, 0.32))
		pt.check(l.now == b and l.is_visible_in_tree(), "speaker in view %d" % i)
		pt.check(l.plate.size.x < l.size.x * 0.31 and l._for.split(" ").size() <= 7, "compact phrase %s in %s '%s'" % [l.plate, l.size, l._for])
		if i == 0:
			pt.check(not road.intersects(l.plate), "road clear in driver view")
	await pt.wait(1.15)
	await pt.shot("bubble_last")
	var layer: Control = pt.boot.huds[0].get_node("BubbleLayer")
	pt.check(layer._for.ends_with("around me."), "complete final phrase")
	await pt.wait(1.8)
	pt.check(not b.visible, "gone by 3.5 seconds")
	# wherever the speaker is ahead, near or far, the road stays free
	var l0: Control = layer
	var clear := 0
	var seen := 0
	var worst := ""
	for at: Vector3 in [Vector3(0, 0.2, -9), Vector3(0, 0.2, -18), Vector3(3, 0.2, -12), Vector3(-3, 0.2, -12), Vector3(6, 0.2, -18)]:
		car.global_transform = c._body_root.global_transform * Transform3D(Basis.IDENTITY, at)
		car.reset_physics_interpolation()
		CarBubble.say(car, LINE, 4, Vector3.ZERO, 8)
		for k in 6:
			await pt.wait(0.1)
			if l0.now != b or not l0.is_visible_in_tree():
				continue
			seen += 1
			var free := Rect2(l0.size * Vector2(0.28, 0.39), l0.size * Vector2(0.44, 0.32))
			if free.intersects(l0.plate) or free.has_point(l0.tip):
				worst = "%s %s" % [at, l0.plate]
			else:
				clear += 1
		pt.check(l0.tip.distance_to(l0.tip.clamp(l0.plate.position, l0.plate.end)) > float(l0._fs) * 0.5, "its tail shows, speaker at %s" % at)
		if at.z == -18.0 and at.x == 0.0:
			await pt.shot("bubble_ahead")
	pt.check(seen >= 20 and clear == seen, "road free from every side: %d of %d %s" % [clear, seen, worst])
