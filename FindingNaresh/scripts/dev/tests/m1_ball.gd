extends RefCounted
## The world's longest snowball (GiantSnowball, SnowballBrow, VanSnow): pushed off the lookout with real keys, how far and how
## big; a packed snowball rolled on; the van and its wipers, a car, a tree, somebody in its way; ten in a row.
## M1=PUSH, PACKED, BODY, VAN, CAR, TREE, TEN (joined with +) for some parts. Pictures with t.py --draw.

var pt: PlayTest
var brow: SnowballBrow
var lane: Route


func run(p_: PlayTest) -> void:
	pt = p_
	brow = SnowballBrow.now
	pt.check(brow != null, "the brow is there")
	if brow == null:
		return
	lane = pt.boot.builder.network.road("home_lane")
	var traffic: Traffic = pt.boot.builder.traffic
	traffic.flow = false
	for e in traffic.entries:
		(e["car"] as TrafficCar).put_away(traffic.turnings["home"], 300.0)
	await pt.fresh_hands()
	await pt.reset_camper(60)
	await pt.wait(0.3)
	var part := OS.get_environment("M1")
	for e: Array in [["PUSH", _push], ["PACKED", _packed], ["BODY", _rolled_up], ["VAN", _van], ["CAR", _car.bind(traffic)], ["TREE", _tree], ["TEN", _ten]]:
		if part == "" or e[0] in part.split("+"):
			await (e[1] as Callable).call()
	traffic.flow = true


func _balls(loose: bool) -> Array:
	return pt.get_tree().get_nodes_in_group("giant_snowball").filter(func(b: GiantSnowball) -> bool: return not b.burst and (b.stuck <= 0.0) == loose)


## Stands uphill of it and looks at it.
func _behind(p: PlayerRig, b: GiantSnowball, side := 0.0) -> void:
	var at := b.global_position + Vector3(side, 0, -(b.r + 0.75))
	at.y = Landscape.ground(at.x, at.z) + 0.1
	await pt.place_player(p, at, PI)
	await pt.look_at_point(p, b.global_position)
	await pt.physics_frames(3)


func _until_end(b: GiantSnowball, most := 90.0) -> Dictionary:
	var d := {"r": b.r, "gone": 0.0, "hops": 0, "fast": 0.0, "s": 0.0, "over": 0}
	var was := 0.0
	while is_instance_valid(b) and not b.burst and d["s"] < most:
		await pt.get_tree().physics_frame
		if not is_instance_valid(b):
			break
		d["s"] += 1.0 / 60.0
		d["r"] = b.r
		d["gone"] = b.gone
		d["hops"] = b.hops
		d["fast"] = b.fastest
		d["at"] = b.global_position
		var road := Landscape.road_distance(b.global_position.x, b.global_position.z)
		if road < 3.0 and was >= 3.0:
			d["over"] += 1
		was = road
	d["ended"] = not is_instance_valid(b) or b.burst
	return d


func _push() -> void:
	var p := pt.p1()
	var ready := _balls(false)
	pt.check(ready.size() == SnowballBrow.LUMPS.size(), "%d lumps lie ready on the edge" % ready.size())
	var b: GiantSnowball = ready[1]
	await _behind(p, b)
	pt.check(p.prompt_text.contains("Push it"), "looked at: '%s'" % p.prompt_text)
	await pt.shot("m1_ball_lump")
	await pt.tap(KEY_E)
	pt.check(p.towing == b, "E: both hands on it")
	pt.key(KEY_W, true)
	var loose := 0.0
	while b.stuck > 0.0 and loose < 8.0:
		await pt.physics_frames(1)
		loose += 1.0 / 60.0
	pt.check(loose > 1.5 and loose < 5.0, "it gives after %.1f s of shoving" % loose)
	var t := 0.0
	while p.towing == b and t < 20.0 and is_instance_valid(b):
		await pt.physics_frames(1)
		t += 1.0 / 60.0
	pt.key(KEY_W, false)
	pt.check(p.towing == null and is_instance_valid(b) and not b.burst, "%.1f s later it runs away from the hands (%.1f m/s)" % [t, b.vel.length() if is_instance_valid(b) else 0.0])
	if not is_instance_valid(b):
		return
	if not pt.headless:
		for k in 5:
			await pt.wait(2.5)
			if is_instance_valid(b):
				await pt.look_at_point(p, b.global_position)
				await pt.shot("m1_ball_from_brow_%d" % k)
	var d := await _until_end(b)
	pt.log_line("rolled %.0f m in about %.0f s to %s, %.1f m across, %d hops, over the road %d times, fastest %.1f m/s" % [d["gone"], d["s"], d["at"], d["r"] * 2.0, d["hops"], d["over"], d["fast"]])
	pt.check(d["ended"], "it ends by itself")
	pt.check(d["gone"] > 200.0, "it rolled %.0f m" % d["gone"])
	pt.check(d["r"] * 2.0 > 1.8, "it is taller than a man: %.1f m" % (d["r"] * 2.0))
	pt.check(not brow.heaps.is_empty(), "its heap stays")


func _packed() -> void:
	var p := pt.p1()
	await pt.fresh_hands()
	var drift := brow.get_node("Drift") as Node3D
	await pt.face_point(p, drift.global_position + Vector3.UP * 0.4, 1.9, Vector3(0.3, 0, 1))
	await pt.tap(KEY_E)
	pt.check(p.held is Snowball, "E at the drift: a snowball ('%s')" % p.prompt_text)
	# a free bit of the slope beside the lumps
	var at := brow.global_transform * Vector3(-4.6, 0, 3.0)
	await pt.place_player(p, Vector3(at.x, Landscape.ground(at.x, at.z) + 0.1, at.z), PI)
	p.pitch = -0.9
	await pt.physics_frames(10)
	var sb: Node3D = p.held
	await pt.tap(KEY_X)
	await pt.wait(0.5)
	if not is_instance_valid(sb):
		pt.check(false, "the snowball lies there")
		return
	await pt.look_at_point(p, sb.global_position)
	var asked := p.prompt_text
	await pt.tap(KEY_E)
	var b := p.towing as GiantSnowball
	pt.check(b != null, "E at it on the ground takes it with both hands ('%s')" % asked)
	if b == null:
		return
	var r := b.r
	p.yaw = PI
	await pt.hold_physics(KEY_W, 4.0)
	if is_instance_valid(b):
		pt.check(b.r > r + 0.05, "pushed on, it grows: %.2f to %.2f m across" % [r * 2.0, b.r * 2.0])
		var d := await _until_end(b)
		pt.check(d["ended"], "and ends by itself, %.1f m across after %.0f m" % [d["r"] * 2.0, d["gone"]])
	else:
		pt.check(false, "it is gone already")


## A big one on its way to `to`, started `m` before it.
func _send(to: Vector3, from: Vector3, r := 1.0, v := 9.0) -> GiantSnowball:
	var b := GiantSnowball.new()
	brow.add_child(b)
	b.put(from, r)
	var d := to - from
	d.y = 0.0
	b.vel = d.normalized() * v
	return b


func _rolled_up() -> void:
	var p := pt.p2()
	var at := brow.global_transform * Vector3(1.0, 0, 32.0)
	at.y = Landscape.ground(at.x, at.z) + 0.1
	await pt.place_player(p, at, 0.0)
	await pt.place_player(pt.p1(), at + Vector3(7, 1.5, 8), 0.0)
	var b := _send(at, at + Vector3(0, 0, -14))
	var t := 0.0
	while p.bench != b and t < 4.0:
		await pt.physics_frames(1)
		t += 1.0 / 60.0
	pt.check(p.bench == b, "who stands in its way is in it")
	var white := 0.0
	var clear := 1.0
	for k in 60:
		if not is_instance_valid(b) or b.burst:
			break
		await pt.physics_frames(2)
		white = maxf(white, p.whiteout)
		clear = minf(clear, p.whiteout)
		if k in [10, 13, 16, 19, 22, 25] and is_instance_valid(b):
			await pt.look_at_point(pt.p1(), b.global_position)
			await pt.shot("m1_ball_inside_%d" % k)
	pt.check(white > 0.8 and clear < 0.1, "he sees sky and snow in turn (%.2f to %.2f)" % [clear, white])
	if is_instance_valid(b):
		await _until_end(b)
	await pt.wait(2.5)
	pt.check(p.bench == null and p.whiteout == 0.0 and p.knocked_t <= 0.0, "out of it where it burst, on his feet")
	pt.check(absf(p.global_position.y - Landscape.ground(p.global_position.x, p.global_position.z)) < 0.6, "on the ground")
	var was := p.global_position
	await pt._p2_on_keyboard()
	pt.boot.kbm_owner = 1
	pt.boot._apply_kbm_owner()
	var far := 0.0
	for k: Key in [KEY_W, KEY_S]:
		await pt.hold_physics(k, 0.8)
		far = maxf(far, was.distance_to(p.global_position))
	pt.check(far > 1.0, "and can walk off (%.1f m)" % far)
	pt.boot.kbm_owner = 0
	pt.boot._apply_kbm_owner()


## The sample of the lane's third leg below the lookout.
func _leg() -> int:
	return int(lane.nearest(Mountain.LOOKOUT.x, 1650.0)["index"])


func _van() -> void:
	var c := pt.camper()
	var i := _leg()
	await pt.van_to(lane.point(i))
	await pt.seat_p1_driver()
	await pt.engine_on()
	await pt.wait(0.8)
	var damage := c.get_node_or_null("VanDamage")
	var marks: int = damage.get_child_count() if damage != null else 0
	var was := c.global_position
	var up := lane.point(i) + Vector3(0, 0, -16)
	var n: int = brow.bursts["van"]
	_send(c.global_position, up)
	var moved := 0.0
	for k in 240:
		await pt.physics_frames(1)
		moved = maxf(moved, c.global_position.distance_to(was))
	pt.check(brow.bursts["van"] == n + 1, "it bursts on the van")
	pt.check(moved > 0.02 and moved < 2.5, "the van is pushed %.2f m" % moved)
	pt.check((damage.get_child_count() if damage != null else 0) == marks and c.engine_on, "nothing on it is broken")
	var s := VanSnow.of(c)
	var full := s.left()
	pt.check(full > 0.9 and s.roof > 0.0, "the windscreen is full (%.0f %%), snow on the roof" % (full * 100.0))
	await pt.shot("m1_ball_windscreen_full")
	await pt.tap(KEY_B)
	var sweeps := 0.0
	# what lies straight ahead of the driver, where the blades reach
	var seen := func() -> float:
		var w := 0
		var all := 0
		for k in s.thick.size():
			var q := VanSnow._at(k)
			if q.x > -0.5 and q.x < 0.0 and q.y > -0.3 and q.y < 0.15:
				all += 1
				w += 1 if s.thick[k] > 0.12 else 0
		return float(w) / maxi(1, all)
	while seen.call() > 0.1 and sweeps < 12.0:
		await pt.physics_frames(6)
		sweeps += 0.1 / Camper.WIPE_PERIOD
		if absf(sweeps - 1.0) < 0.05:
			await pt.shot("m1_ball_windscreen_wiping")
	pt.check(sweeps > 1.2 and sweeps < 8.0, "the wipers need %.1f sweeps to clear the view" % sweeps)
	await pt.shot("m1_ball_windscreen_clear")
	pt.check(s.slid == "", "standing, the roof keeps its snow")
	# a bend: the van really moves in a curve
	c.parking_brake = false
	c.freeze = false
	c.linear_velocity = -c.global_basis.z * 9.0
	for k in 90:
		c.angular_velocity.y = 0.55
		c.linear_velocity = (-c.global_basis.z * 9.0) + Vector3.UP * c.linear_velocity.y
		await pt.physics_frames(1)
	pt.check(s.slid == "side", "in the bend it slides off ('%s')" % s.slid)
	c.linear_velocity = Vector3.ZERO
	await pt.tap(KEY_B)
	pt.p1().force_exit = true
	await pt.physics_frames(3)
	await pt.reset_camper(60)


func _car(traffic: Traffic) -> void:
	var car: TrafficCar = traffic.entries[0]["car"]
	(traffic.get_node("RoadTalk") as RoadTalk)._of.clear()
	car.spite = null
	car.mood = null
	car.wreck = TrafficCar.Wreck.NONE
	car.mind = TrafficCar.Mind.AGGRESSIVE
	var i := _leg()
	car.enter_lane(float(i - 12), 1, null, null)
	car.speed = 6.0
	car.cruise = 6.0
	var at := lane.point(i)
	await pt.place_player(pt.p1(), at + Vector3(4, 1, 9), 0.0)
	await pt.place_player(pt.p2(), at + Vector3(14, 1, 9), 0.0)
	await pt.physics_frames(4)
	var n: int = brow.bursts["car"]
	var b := _send(car._pos, car._pos + Vector3(0, 2, -12))
	var said := ""
	var blinks := 0
	var least := 99.0
	for k in 420:
		await pt.physics_frames(1)
		if is_instance_valid(b) and not b.burst:      # aimed as it goes: the hit is what counts here
			var d := car._pos + car._heading * car.speed * 0.3 - b.global_position
			b.vel = Vector3(d.x, 0, d.z).normalized() * 9.0 + Vector3.UP * b.vel.y
			if k == 40:
				await pt.look_at_point(pt.p1(), b.global_position)
				await pt.shot("m1_ball_from_road")
		elif brow.bursts["car"] > n:
			least = minf(least, car.speed)
			blinks += 1 if car._blink == 3 else 0
			if said == "":
				said = CarBubble.read(car)
				if said != "":
					await pt.look_at_point(pt.p1(), car._pos)
					await pt.shot("m1_ball_car")
	pt.check(brow.bursts["car"] == n + 1, "it bursts on the car")
	pt.check(least < 0.1 and blinks > 200, "it stops, hazards on (%d ticks)" % blinks)
	pt.check(said in RoadWords.LINES["giant"][TrafficCar.Mind.AGGRESSIVE] or said.length() > 5, "he says '%s'" % said)
	await pt.wait(5.0)
	pt.check(car.speed > 1.0 and car.get_node_or_null("RoofHeap") != null, "he drives on with the heap on his roof (%.1f m/s)" % car.speed)
	# later: he meets P1 in the van
	var c := pt.camper()
	var j := clampi(int(car.progress) + 14, 0, lane.point_count() - 2)
	c.freeze = false
	c.global_transform = Transform3D(Basis.looking_at(lane.forward(j), Vector3.UP), lane.point(j) + lane.right(j) * 7.0 + Vector3.UP * 1.2)
	c.linear_velocity = Vector3.ZERO
	await pt.seat_p1_driver()
	var told := false
	for k in 900:
		await pt.physics_frames(1)
		if not brow._tell.has(car):
			told = true
			break
	pt.check(told, "and tells P1 about it: '%s'" % CarBubble.read(car))
	pt.p1().force_exit = true
	await pt.physics_frames(3)
	car.put_away(traffic.turnings["home"], 300.0)
	await pt.reset_camper(60)


func _tree() -> void:
	var best := Vector3.INF
	for b: CollisionObject3D in pt.boot.world.get_node("TreeColliders").get_children():
		for o in b.get_shape_owners():
			if not b.shape_owner_get_shape(o, 0) is CylinderShape3D:
				continue
			var at := b.global_transform * b.shape_owner_get_transform(o).origin
			if Mountain.snow(at.x, at.z, at.y) > 0.5 and Landscape.road_distance(at.x, at.z) > 16.0 and at.distance_to(brow.global_position) < best.distance_to(brow.global_position):
				best = at
	pt.check(best != Vector3.INF, "there is a tree")
	var n: int = brow.bursts["tree"]
	await pt.place_player(pt.p1(), best + Vector3(6, 0, 5), 0.0)
	await pt.look_at_point(pt.p1(), best)
	var from := best + Vector3(0, 0, -7)
	_send(best, from)
	for k in 180:
		await pt.physics_frames(1)
		if brow.bursts["tree"] > n:
			await pt.physics_frames(15)
			await pt.shot("m1_ball_tree")
			break
	pt.check(brow.bursts["tree"] == n + 1, "it bursts on a tree")
	pt.check(pt.get_tree().get_nodes_in_group("giant_snowball").all(func(b: GiantSnowball) -> bool: return b.stuck > 0.0 or b.burst), "nothing of it rolls on")


func _ten() -> void:
	await pt.place_player(pt.p1(), SnowballBrow._ground(brow.global_position) + Vector3.UP * 0.2, PI)
	var before := await _tick_ms(60)
	for k in 10:
		var at := brow.global_transform * Vector3(-9.0 + k * 2.4, 0, 9.0)
		_send(at + Vector3.BACK * 9.0, at, 0.5, 4.0)
	await pt.wait(1.0)
	var alive := _balls(true).size()
	var with := await _tick_ms(120)
	pt.log_line("%d rolling: a tick takes %.2f ms, before %.2f ms" % [alive, with, before])
	pt.check(alive >= 8, "%d of ten are still rolling" % alive)
	pt.check(with - before < 1.5, "ten cost %.2f ms a tick" % (with - before))
	var t := 0.0
	while not _balls(true).is_empty() and t < 90.0:
		await pt.physics_frames(6)
		t += 0.1
	pt.check(_balls(true).is_empty(), "all have ended after %.0f s" % t)
	pt.check(brow.heaps.size() <= SnowballBrow.HEAPS, "%d heaps stay" % brow.heaps.size())


func _tick_ms(n: int) -> float:
	var sum := 0.0
	for k in n:
		await pt.physics_frames(1)
		sum += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	return sum / n * 1000.0
