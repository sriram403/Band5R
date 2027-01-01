extends RefCounted
## The cave behind P2's house: the horn comes out beside the road, the pot falls once, drivers near the hole get a fright,
## the van's horn answers the other way, and with the torch off the road stands upside down on the wall.

func run(pt) -> void:
	var cave: EchoCave = pt.boot.world.get_node("EchoCave")
	var p2: PlayerRig = pt.p2()
	pt.check(cave.hole != null and cave.hole.global_position.distance_to(cave.global_position) > 100.0, "the hole is beside the road, %.0f m from the cave" % cave.hole.global_position.distance_to(cave.global_position))
	# walk in from the yard by key
	await pt.place_player(p2, cave.to_global(Vector3(0.7, 0.4, 3.5)), 0.0)
	await pt.place_player(pt.p1(), cave.to_global(Vector3(0.9, 0.3, -4.0)), 0.0)
	var p: PlayerRig = pt.p1()
	await pt.place_player(p, cave.to_global(Vector3(0.0, 0.4, 4.0)), 0.0)
	pt.key(KEY_W, true)
	await pt.wait(1.0)
	pt.key(KEY_W, false)
	pt.check(cave.to_local(p.global_position).z < 1.0, "walks up to the mouth: %s" % cave.to_local(p.global_position))
	await pt.place_player(p, cave.to_global(Vector3(2.3, 0.3, -3.95)), 0.0)
	# a car beside the hole
	var tr: Traffic = pt.boot.builder.traffic
	var lane: Route = pt.boot.builder.network.road("home_lane")
	var i := int(lane.nearest(cave.hole.global_position.x, cave.hole.global_position.z)["index"])
	var car: TrafficCar = get_first(pt)
	car.set_active(true)
	car.enter_lane(float(i - 8), 1, tr.turnings["home"], tr.turnings["mill"])
	var was := car.speed
	await pt.look_at_point(p, cave.to_global(Vector3(2.3, 1.1, -5.0)))
	await pt.physics_frames(3)
	pt.log_line("prompt: %s" % p.prompt_text)
	await pt.tap(KEY_E)
	await pt.wait(0.9)
	pt.check(cave.blown == 1, "E blows the horn")
	await pt.wait(1.2)
	pt.check(cave._pot_state == 2, "the tin pot came down")
	pt.check(cave._slow.has(car) or car.speed < was, "the car beside the hole brakes: %.1f -> %.1f m/s" % [was, car.speed])
	await pt.shot("m1_cave_horn")
	await pt.wait(2.5)
	pt.check(cave._seen > 0.5 and cave._wall.visible, "torch off: the picture is on the wall (%.2f)" % cave._seen)
	await pt.van_to(lane.point(900))
	await pt.place_player(p, cave.to_global(Vector3(-0.3, 0.3, -5.5)), 0.0)
	await pt.look_at_point(p, cave.to_global(Vector3(-0.5, 1.5, -11.0)))
	await pt.wait(2.5)
	await pt.shot("m1_cave_picture")
	# the other way
	await pt.van_to(lane.point(i - 2))
	pt.boot.camper.attack.honk_for(1.0) if pt.boot.camper.attack.has_method("honk_for") else null
	await pt.place_player(p, cave.hole.to_global(Vector3(6, 1, 9)), 0.0)
	await pt.look_at_point(p, cave.hole.global_position + Vector3.UP)
	await pt.wait(0.6)
	await pt.shot("m1_cave_hole")
	await pt.place_player(p, cave.to_global(Vector3(3, 0.6, 12)), 0.0)
	await pt.look_at_point(p, cave.to_global(Vector3(0, 1.4, 0)))
	await pt.wait(0.6)
	await pt.shot("m1_cave_mouth")


func get_first(pt) -> TrafficCar:
	for c: TrafficCar in pt.boot.get_tree().get_nodes_in_group("traffic_car"):
		if c._kind() not in ["truck", "tanker", "tractor"] and c.route.name == "home_lane":
			return c
	return null
