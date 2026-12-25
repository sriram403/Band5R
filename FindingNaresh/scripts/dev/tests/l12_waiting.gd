extends RefCounted
## What P2 does until P1 comes (list 12, SnowYard): snowballs at the pans by the door and at the traffic from behind the
## garden wall, on the keyboard and on a pad; the slate; a save; P1 hears of it; the van ends it.

const M := TrafficCar.Mind

var pt: PlayTest
var house: HouseInterior
var yard: SnowYard
var lane: Route
var traffic: Traffic
var pad := false


func run(p_: PlayTest) -> void:
	pt = p_
	house = pt.boot.world.get_node_or_null("P2Home") as HouseInterior
	yard = house.get_node_or_null("SnowYard") as SnowYard if house != null else null
	pt.check(yard != null, "the snow yard is there")
	if yard == null:
		return
	lane = pt.boot.builder.network.road("home_lane")
	traffic = pt.boot.builder.traffic
	await pt.fresh_hands()
	await pt.reset_camper(60)
	pt.check(pt.camper().global_position.distance_to(house.global_position) > 200.0, "the van is far off")
	yard.from_dict({})
	await _pictures("before")
	traffic.flow = false
	for on_pad: bool in [false, true]:
		pad = on_pad
		if pad:
			pt.boot._on_joy_changed(0, true)
			await pt.wait(0.3)
			if pt.boot.devices[1].kind != InputDevice.Kind.PAD:
				pt.boot._set_p2_device(InputDevice.gamepad(0))
		else:
			await pt._p2_on_keyboard()
		var who := "pad" if pad else "keyboard"
		await _pans(who)
		await _cars(who)
	await _miss()
	await _record()
	await _saved()
	await _p1_meets_him()
	await _live()
	await _arrival()
	traffic.flow = true


func _use() -> void:
	if pad:
		await pt.pad_tap(JOY_BUTTON_X)
	else:
		await pt.tap(KEY_E)


func _throw(down: bool) -> void:
	if pad:
		pt.pad_button(JOY_BUTTON_RIGHT_SHOULDER, down)
	else:
		pt.key(KEY_G, down)


## P2 at a heap makes a snowball with the use key.
func _ball(k: int, stand: Vector3) -> bool:
	var p := pt.p2()
	if p.held is Snowball:
		return true
	await pt.place_player(p, _ground(stand), 0.0)
	await pt.look_at_point(p, (yard.get_node("SnowHeap%d" % k) as Node3D).global_position + Vector3.UP * 0.35)
	await pt.physics_frames(4)
	var asked: String = p.prompt_text
	await _use()
	await pt.physics_frames(4)
	if not p.held is Snowball:
		pt.log_line("no snowball: prompt '%s', held %s" % [asked, p.held])
	return p.held is Snowball


func _ground(local: Vector3) -> Vector3:
	var w := house.to_global(local)
	w.y = Landscape.ground(w.x, w.z) + 0.15
	return w


func _pans(who: String) -> void:
	var n := yard.count
	for k in yard.pans.size():
		pt.check(await _ball(0, Vector3(-2.6, 0, 8.6)), "%s: a snowball from the heap by the door" % who)
		var body := yard.pans[k]["body"] as Node3D
		yard.pans[k]["swing"] = -1.0
		await pt.look_at_point(pt.p2(), body.global_position)
		await pt.physics_frames(12)
		_throw(true)
		var swung := false
		for i in 90:
			await pt.get_tree().physics_frame
			swung = swung or float(yard.pans[k]["swing"]) >= 0.0
			if i == 4:
				_throw(false)
		pt.check(swung, "%s: %s hit, it swings" % [who, ["the hub cap", "the pan", "the bell"][k]])
	pt.check(yard.count == n, "%s: pans make no strokes on the slate" % who)


## A car by itself on the lane, coming towards the wall, `m` along the road before it.
func _car(mind: int, m: float, v: float) -> TrafficCar:
	for e in traffic.entries:
		(e["car"] as TrafficCar).put_away(traffic.turnings["home"], 300.0)
	var car: TrafficCar = traffic.entries[0]["car"]
	(traffic.get_node("RoadTalk") as RoadTalk)._of.clear()      # a driver who has not met them yet
	car.spite = null
	car.mood = null
	car.wreck = TrafficCar.Wreck.NONE
	car.mind = mind as TrafficCar.Mind
	var w := house.to_global(Vector3(SnowYard.WALL_X.y, 0, SnowYard.WALL_Z))
	var at := float(lane.nearest(w.x, w.z)["index"])
	car.enter_lane(at - m / Route.SAMPLE_SPACING, 1, null, null)
	car.speed = v
	car.cruise = v
	return car


## Aims where the car will be when the ball gets there, as a player learns to, and throws.
func _throw_at(car: TrafficCar) -> void:
	var p := pt.p2()
	var t := 0.6
	for k in 4:
		t = p.head.global_position.distance_to(car._pos + car._heading * car.speed * t) / Snowball.SPEED + 0.1      # and the few ticks until it leaves the hand
	await pt.look_at_point(p, car._pos + car._heading * car.speed * t + Vector3.UP * 0.6)
	_throw(true)
	await pt.physics_frames(5)
	_throw(false)


func _cars(who: String) -> void:
	for mind: int in [M.PASSIVE, M.CAREFUL, M.CARELESS, M.ARROGANT, M.AGGRESSIVE]:
		pt.check(await _ball(1, Vector3(-5.7, 0, 32.6)), "%s: a snowball from the heap by the wall" % who)
		await pt.place_player(pt.p2(), _ground(Vector3(-5.4, 0, 33.4)), 0.0)
		var car := _car(mind, 26.0, 9.0)
		var before := yard.count
		await pt.physics_frames(20)
		await _throw_at(car)
		var said := ""
		var slowest := 99.0
		for i in 120:
			await pt.get_tree().physics_frame
			slowest = minf(slowest, car.speed)
			if yard.count > before and said == "":
				said = CarBubble.read(car)
				if said != "" and not pad:
					await pt.shot("l12_waiting_hit_%d" % mind)
		pt.check(yard.count == before + 1, "%s, driver %d: one hit, one stroke (%d to %d)" % [who, mind, before, yard.count])
		pt.check(car.get_children().any(func(n: Node) -> bool: return n.has_meta("snow_splat")), "  the snow is on his car")
		pt.check(said in RoadWords.LINES["snowball"][mind] or said == RoadWords.AGAIN["snowball"][mind], "  and he says so in his own way ('%s')" % said)
		pt.check(car.wreck == TrafficCar.Wreck.NONE and car.speed > 1.0, "  and drives on (slowest %.1f m/s)" % slowest)
	pt.check(yard._chalk.visible_instance_count == yard.count, "%s: the slate shows %d strokes" % [who, yard.count])


func _miss() -> void:
	var before := yard.count
	pt.check(await _ball(1, Vector3(-5.7, 0, 32.6)), "a snowball for the miss")
	var car := _car(M.PASSIVE, 60.0, 9.0)
	await pt.look_at_point(pt.p2(), lane.point(int(car.progress) + 24))
	_throw(true)
	await pt.physics_frames(5)
	_throw(false)
	await pt.wait(1.5)
	pt.check(yard.count == before and not is_instance_valid(pt.p2().held), "one beside the car: no stroke")


func _record() -> void:
	var story: Story = pt.boot.story
	var was := story.opening_mode
	story.opening_mode = true
	yard.from_dict({"count": SnowYard.NARESH})
	pt.check(not yard._strike.visible, "as many as Naresh: his row stands")
	var texts: int = story.phone_threads[0].size()
	var car := _car(M.PASSIVE, 10.0, 0.5)
	yard._hit_car(car, car._pos + Vector3.UP)
	await pt.wait(0.5)
	pt.check(yard._strike.visible and yard.count == SnowYard.NARESH + 1, "one more: his row is struck through")
	pt.check(story.phone_threads[0].size() == texts + 1, "and P1 gets a message about it")
	yard._hit_car(car, car._pos + Vector3.UP)
	pt.check(story.phone_threads[0].size() == texts + 1, "only one")
	story.opening_mode = was
	await _pictures("record")


func _saved() -> void:
	var n := yard.count
	var saved: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.collect(pt.boot)))
	yard.from_dict({})
	pt.check(yard.count == 0 and not yard._strike.visible, "wiped")
	SaveGame.apply(pt.boot, saved)
	await pt.wait(0.5)
	pt.check(yard.count == n and yard._chalk.visible_instance_count == n and yard._strike.visible and yard.told, "a save keeps the slate (%d)" % n)
	(saved["house"] as Dictionary).erase("snow")
	SaveGame.apply(pt.boot, saved)
	await pt.wait(0.3)
	pt.check(yard.count == 0, "a save from before the slate loads with an empty one")


## P1 on the road meets a car that wears P2's snow.
func _p1_meets_him() -> void:
	await pt.fresh_hands()
	var car := _car(M.PASSIVE, 400.0, 6.0)
	yard._splat(car, car._pos + Vector3.UP * 1.2)
	yard._snowed[car] = false
	await pt.seat_p1_driver()
	var i := int(car.progress) + 14
	var c := pt.camper()
	c.global_transform = Transform3D(Basis.looking_at(lane.forward(i), Vector3.UP), lane.point(i) + lane.right(i) * 9.0 + Vector3.UP * 0.9)
	c.linear_velocity = Vector3.ZERO
	(traffic.get_node("RoadTalk") as RoadTalk)._of.clear()
	var said := ""
	for k in 300:
		await pt.get_tree().physics_frame
		if CarBubble.read(car) in RoadWords.LINES["snowed"][M.PASSIVE]:
			said = CarBubble.read(car)
			break
	await pt.shot("l12_waiting_p1_meets")
	pt.check(said != "", "P1 meets the car: '%s'" % said)
	pt.p1().force_exit = true
	await pt.physics_frames(3)
	await pt.reset_camper(60)


## Ordinary traffic for a minute, somebody who aims a little off: does the game work as a game?
func _live() -> void:
	yard.from_dict({})
	traffic.flow = true
	await pt.place_player(pt.p2(), _ground(Vector3(-5.7, 0, 32.6)), 0.0)
	var thrown := 0
	var t := 0.0
	while t < 75.0:
		await _ball(1, Vector3(-5.7, 0, 32.6))
		var car: TrafficCar = null
		while t < 75.0 and car == null:
			await pt.get_tree().physics_frame
			t += 1.0 / 60.0
			for c: TrafficCar in pt.get_tree().get_nodes_in_group("traffic_car"):
				var to := pt.p2().global_position - c._pos
				if c.active and c.visible and to.length() < 22.0 and to.dot(c._heading) > 4.0:
					car = c
		if car == null:
			break
		await _throw_at(car)
		pt.p2().yaw += randf_range(-0.05, 0.05)
		thrown += 1
		await pt.wait(1.2)
		t += 1.4
	pt.log_line("a minute of ordinary traffic: %d thrown, %d hit" % [thrown, yard.count])
	pt.check(thrown >= 3 and yard.count >= 1, "there is something to throw at, and it can be hit")
	traffic.flow = false


func _arrival() -> void:
	pt.check(await _ball(1, Vector3(-5.7, 0, 32.6)), "a snowball in the hand as the van comes")
	var n := yard.count
	pt.check(not yard.closed, "open until then")
	await pt.seat_p1_driver()
	var c := pt.camper()
	var foot := house.to_global(Vector3(0, 0, 38.0))
	var up := house.to_global(Vector3(0, 0, 10.0)) - foot
	up.y = 0.0
	foot.y = Landscape.ground(foot.x, foot.z) + 1.0
	c.global_transform = Transform3D(Basis.looking_at(up.normalized(), Vector3.UP), foot)
	c.linear_velocity = Vector3.ZERO
	c.reset_physics_interpolation()
	await pt.wait(0.4)
	pt.check(yard.closed and yard._under.visible == (n > 0), "the van turns in: the row is closed at once")
	var p := pt.p2()
	pt.check(p.held is Snowball and p.seat == null and not p.map_open, "P2 is free, the snowball still in the hand")
	await pt.look_at_point(p, c.global_position + Vector3.UP * 0.4)
	await pt.physics_frames(10)
	_throw(true)
	await pt.physics_frames(5)
	_throw(false)
	await pt.wait(1.0)
	pt.check(yard.van_hit and yard._drawing.visible, "it hits the van: the slate gets a little van")
	var car := _car(M.PASSIVE, 10.0, 0.5)
	yard._hit_car(car, car._pos + Vector3.UP)
	pt.check(yard.count == n, "cars don't count any more")
	await _pictures("arrived")
	await pt.place_player(p, _ground(Vector3(-6.0, 0, 26.0)), house.global_rotation.y + PI)
	var from := p.global_position
	if pad:
		pt.pad_axis(JOY_AXIS_LEFT_Y, -1.0)
	else:
		pt.key(KEY_W, true)
	await pt.wait(0.8)
	if pad:
		pt.pad_axis(JOY_AXIS_LEFT_Y, 0.0)
	else:
		pt.key(KEY_W, false)
	pt.check(p.global_position.distance_to(from) > 1.0, "P2 walks off to the van")


func _pictures(tag: String) -> void:
	for row: Array in [["door", Vector3(0.0, 1.6, 4.6), Vector3(-6.0, -0.6, 13.0)], ["drive", Vector3(-1.0, -2.6, 24.0), Vector3(-9.0, -5.6, 34.0)],
			["slate", Vector3(-6.6, -4.7, 32.0), Vector3(-10.4, -5.2, 33.0)], ["from_lane", Vector3(2.0, -5.2, 45.0), Vector3(-9.0, -5.4, 33.5)]]:
		var cam := Camera3D.new()
		cam.near = 0.05
		cam.far = 3000.0
		cam.fov = 65.0
		cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		pt.boot.viewports[0].add_child(cam)
		var from := house.to_global(row[1])
		cam.global_transform = Transform3D(Basis.looking_at(house.to_global(row[2]) - from, Vector3.UP), from)
		cam.current = true
		await pt.wait(0.3)
		await pt.shot("l12_waiting_%s_%s" % [tag, row[0]])
		cam.queue_free()
	pt.p1().cam.current = true
