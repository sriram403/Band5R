extends RefCounted
## Junctions that jam: nobody gets the van round one that has to be solved (KnotBarrier), everybody on foot gets to every
## car; round an optional one the van does get, and left alone its drivers sort it out. The lorry waits for all of them.
## Parts (R2_ONLY): MAP (every way the van could take, by asking the world), LOOK (pictures), FOOT, VAN (with the keys), SOLVED,
## OPT (round an optional one), WAIT, LORRY. R2_AT: the side road.

const PATHS := {                      # [m along the lane, m left of it] ... , driven with W, A and D
	"along the left edge": [[-30.0, 4.2], [-10.0, 5.0], [40.0, 5.0]],
	"along the right edge": [[-30.0, -4.2], [-10.0, -5.0], [40.0, -5.0]],
	"at speed over the left bank": [[-52.0, 0.0], [-34.0, 14.0], [40.0, 14.0]],
	"at speed over the right bank": [[-52.0, 0.0], [-34.0, -14.0], [40.0, -14.0]],
	"a wide arc on the left": [[-90.0, 10.0], [-60.0, 40.0], [60.0, 40.0]],
	"a wide arc on the right": [[-90.0, -10.0], [-70.0, -75.0], [60.0, -75.0]],
}
var pt: PlayTest
var tr: Traffic
var j: KnotPuzzle


func _want(part: String) -> bool:
	var only := OS.get_environment("R2_ONLY")
	return only == "" or part in only


func _van_at(x: float, y: float) -> void:
	var p := _flat(x, y)
	var f := (_flat(x + 4.0, y) - p).normalized()
	pt.boot.dev_menu.van_to(p, atan2(-f.x, -f.z))
	await pt.physics_frames(4)
	await pt.seat_p1_driver()
	pt.camper().engine_on = true
	pt.camper().set_parking_brake(false)
	await pt.wait(0.3)


## Beyond the lane itself too: the ground, not the road's height.
func _flat(x: float, y: float) -> Vector3:
	var p := j.spot(x, y)
	p.y = Landscape.ground(p.x, p.z)
	return p


## [m along the lane from the side road, m left] of a place.
func _where(p: Vector3) -> Vector2:
	var r := j.turning.road
	var n := r.nearest(p.x, p.z)
	var k := int(n["index"])
	if k < 0:
		var o := p - r.point(j.turning.i)
		return Vector2(o.dot(r.forward(j.turning.i)), -o.dot(r.right(j.turning.i)))
	return Vector2(float(k - j.turning.i) * Route.SAMPLE_SPACING, -(p - r.point(k)).dot(r.right(k)))


## Drives the way with the keys. How far along the lane it got.
func _drive(way: Array, secs: float, tag := "", top := 99.0) -> float:
	var van := pt.camper()
	var best := -INF
	var k := 0
	var still := 0.0
	var t := 0.0
	var next := 5.0
	pt.key(KEY_W, true)
	while t < secs and k < way.size():
		await pt.get_tree().physics_frame
		t += 1.0 / 60.0
		best = maxf(best, _where(van.global_position).x)
		var to := _flat(way[k][0], way[k][1]) - van.global_position
		to.y = 0.0
		if to.length() < 5.0:
			k += 1
			continue
		var f := -van.global_basis.z
		var a := Vector2(f.x, f.z).angle_to(Vector2(to.x, to.z))
		pt.key(KEY_W, van.linear_velocity.length() < top)
		pt.key(KEY_D, a > 0.06)
		pt.key(KEY_A, a < -0.06)
		still = still + 1.0 / 60.0 if van.linear_velocity.length() < 0.4 else 0.0
		if t > next:
			next += 5.0
			pt.log_line("   %.0f s: at %s, %.1f m/s" % [t, _where(van.global_position).round(), van.linear_velocity.length()])
		if still > 4.0 and t > 6.0:
			var q := PhysicsShapeQueryParameters3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(2.7, 1.2, 8.8)
			q.shape = box
			q.transform = Transform3D(van.global_basis, van.global_position + Vector3.UP * 1.2)
			q.collision_mask = 1 | 64 | LevelBuilder.VAN_BLOCK
			q.exclude = [van.get_rid()]
			pt.log_line("   stopped by %s" % [van.get_world_3d().direct_space_state.intersect_shape(q, 8).map(func(h: Dictionary) -> String: return "%s of %s" % [h["collider"].name, h["collider"].get_parent().name])])
			break
	if tag != "":
		await pt.shot(tag)
	for q in [KEY_W, KEY_A, KEY_D]:
		pt.key(q, false)
	return best


## Everywhere a van could go, on a grid of 2 m, from one end of the banks to the other, without using the lane between.
func _map() -> void:
	var from := _flat(-66.0, 0.0)
	var goal := _flat(66.0, 0.0)
	var space := pt.camper().get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 1.05
	q.shape = ball
	q.collision_mask = 1 | 64 | LevelBuilder.VAN_BLOCK
	q.exclude = [pt.camper().get_rid()]
	var ground: Node = pt.boot.world.get_node("Terrain")
	for b in [ground] + ground.find_children("*", "CollisionObject3D", true, false):
		if b is CollisionObject3D:
			q.exclude = q.exclude + [(b as CollisionObject3D).get_rid()]
	var seen := {Vector2i.ZERO: Vector2i.ZERO}
	var line: Array[Vector2i] = [Vector2i.ZERO]
	var head := 0
	var end := Vector2i(roundi((goal.x - from.x) / 2.0), roundi((goal.z - from.z) / 2.0))
	var found := false
	while head < line.size() and head < 60000:
		var c := line[head]
		head += 1
		if head % 3000 == 0:
			await pt.get_tree().physics_frame
		if (c - end).length() < 2.0:
			found = true
			end = c
			break
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if seen.has(n) or absi(n.x) > 220 or absi(n.y) > 220:
				continue
			var p := from + Vector3(n.x, 0.0, n.y) * 2.0
			p.y = Landscape.ground(p.x, p.z) + 1.4
			var w := _where(p)
			if absf(w.x) < 34.0 and absf(w.y) < 4.6:
				continue
			q.transform = Transform3D(Basis.IDENTITY, p)
			if not space.intersect_shape(q, 1).is_empty():
				continue
			seen[n] = c
			line.append(n)
	var m := 0
	var told := []
	if found:
		var c := end
		while c != Vector2i.ZERO:
			if m % 20 == 0:
				told.append(_where(from + Vector3(c.x, 0.0, c.y) * 2.0).round())
			c = seen[c]
			m += 1
	pt.log_line("map at %s: %d places reached, way round: %s" % [j.turning.key, seen.size(), "%d m, %s" % [m * 2, told] if found else "none within 440 m"])
	pt.check(not found, "%s: no way round for the van within 440 m" % j.turning.key)


func _picture(tag: String, from: Vector3, to: Vector3, fov := 75.0) -> void:
	var cam := Camera3D.new()
	var was: Camera3D = pt.boot.viewports[0].get_camera_3d()
	pt.boot.viewports[0].add_child(cam)
	cam.global_position = from
	cam.look_at(to, Vector3.UP)
	cam.fov = fov
	cam.current = true
	await pt.wait(0.3)
	await pt.shot(tag)
	was.current = true
	cam.queue_free()


func _look(at: String) -> void:
	await _van_at(-62.0, 2.4)
	await pt.wait(0.6)
	await pt.shot("r2_%s_driver" % at)
	var up := Vector3.UP * 1.65
	var s := j.turning.side
	await _picture("r2_%s_walker_lane" % at, _flat(-46.0, 1.0) + up, _flat(-10.0, 0.0) + Vector3.UP)
	await _picture("r2_%s_walker_left" % at, _flat(-22.0, 17.0 * s) + up, _flat(-4.0, 9.0 * s) + Vector3.UP * 0.5)
	await _picture("r2_%s_walker_corner" % at, _flat(2.0, 3.0 * s) + up, _flat(9.0, -14.0 * s) + Vector3.UP * 0.5)
	await _picture("r2_%s_beside" % at, _flat(-18.0, 4.9 * s) + up, _flat(6.0, 5.2 * s) + Vector3.UP)
	await _picture("r2_%s_above" % at, _flat(-50.0, 30.0 * s) + Vector3.UP * 38.0, _flat(4.0, -12.0 * s), 65.0)
	await _picture("r2_%s_field" % at, _flat(-34.0, 46.0 * s) + up, _flat(-4.0, 40.0 * s) + Vector3.UP)


## From the field over the snow to every window that has room beside it.
func _foot() -> void:
	var p := pt.p1()
	var got := 0
	var all := 0
	for c: KnotPuzzle.Piece in j.cars:
		if not c.knot or not c.visible or absf(_where(c._pos).x) > KnotBarrier.LONG:
			continue
		all += 1
		var r := Vector3(-c._heading.z, 0.0, c._heading.x).normalized()
		if _where(c._pos + r * 3.0).y * signf(_where(c._pos).y) < absf(_where(c._pos).y) and absf(_where(c._pos).y) < 5.0:
			r = -r                                # the side away from the other lane
		elif absf(_where(c._pos).y) >= 5.0 and _where(c._pos + r).x * signf(_where(c._pos).x) < absf(_where(c._pos).x):
			r = -r
		var ok := false
		var back := false
		var prompt := ""
		# over the snow to the outer side, or to the other one, or along beside the cars (the windmill's meadow fence stands
		# at the lane's edge before "birch": nobody climbs that one, it was there before)
		for go: Array in [["over the snow", r, r * 9.5], ["from the other side", -r, -r * 9.5],
				["along the cars", r, r * (c.half_width + 0.6) - c._heading * 9.0], ["along the cars", r, r * (c.half_width + 0.6) + c._heading * 9.0]]:
			var side: Vector3 = go[1]
			var window: Vector3 = c._pos + side * (c.half_width + 0.6)
			var out: Vector3 = c._pos + (go[2] as Vector3)
			out.y = Landscape.ground(out.x, out.z) + 0.6
			await pt.place_player(p, out, 0.0)
			ok = await pt.walk_to(p, window, "car %s" % c.who, 0.45, 6.0)
			if ok:
				await pt.look_at_point(p, c._pos + Vector3.UP * 1.2 + side * c.half_width)
				await pt.wait(0.2)
				prompt = p.prompt_text
				back = await pt.walk_to(p, out, "back out", 0.8, 6.0)
			pt.log_line("car %s at %s, %s: %s, prompt '%s', back out %s" % [c.who, _where(c._pos).round(), go[0], ok, prompt, back])
			if ok and back:
				break
		var knock := c.mind == TrafficCar.Mind.CARELESS      # only at his window there is something to press
		got += 1 if ok and back and (prompt != "" or not knock or c.tail) else 0
	pt.check(got == all and all > 3, "on foot over the snow to every window and back (%d of %d)" % [got, all])


func _required(at: String) -> void:
	j = tr.events.set_up("easy" if at == KnotEvents.FIRST else "medium", 1, at, false)      # number 0 of the easy ones leaves a lane open: never drawn here
	await pt.place_player(pt.p1(), _flat(-60.0, 7.0) + Vector3.UP, 0.0)
	await pt.place_player(pt.p2(), _flat(-64.0, 12.0) + Vector3.UP, 0.0)
	await pt.wait(1.0)
	if _want("MAP"):
		await _map()
	if _want("LOOK"):
		await _look(at)
	if _want("FOOT"):
		await _foot()
	if _want("VAN"):
		var k := 0
		for nm: String in PATHS:
			var way: Array = PATHS[nm]
			k += 1
			if OS.get_environment("R2_WAY") != "" and str(k) not in OS.get_environment("R2_WAY"):
				continue
			await _van_at(-80.0 if k < 5 else -110.0, 0.0)
			var got := await _drive(way, 24.0, "r2_%s_way%d" % [at, k])
			var w := _where(pt.camper().global_position)
			pt.check(got < 26.0, "%s, %s: it does not get past (%.0f m, ends at %s)" % [at, nm, got, w.round()])


func _solved(at: String) -> void:
	j = tr.events.set_up("easy", 0, at, false)
	await pt.wait(0.5)
	j.clear_away()
	await _van_at(-80.0, 2.2)
	var got := await _drive([[-30.0, 2.2], [0.0, 2.2], [30.0, 2.2], [75.0, 2.2]], 24.0)
	pt.check(got > 68.0, "%s: once it is solved the lane is free between the banks (%.0f m)" % [at, got])


func _optional(at: String) -> void:
	j = tr.events.set_up("easy", 0, at, true)
	var talk := tr.get_node("RoadTalk") as RoadTalk
	talk.said.clear()
	j.idle = 20.0                         # they have stood there for a while
	await _van_at(-80.0, 1.0)
	var got := await _drive([[-56.0, 3.0], [-42.0, 9.5], [0.0, 10.0], [44.0, 9.5], [62.0, 3.0], [85.0, 2.2]], 60.0, "r2_%s_round" % at, 6.0)
	pt.check(got > 75.0, "%s, optional: the van gets round on the grass (%.0f m)" % [at, got])
	await pt.wait(2.0)
	pt.check(talk.said.values().has("left"), "and they call after it (%s)" % [talk.said.values()])
	pt.check(j.knotted() > 0, "and it still stands")


func _waits(at: String, level: String) -> void:
	j = tr.events.set_up(level, 0, at, true)
	await _van_at(-62.0, 2.2)
	pt.camper().set_parking_brake(true)
	await pt.place_player(pt.p2(), _flat(-36.0, 7.0) + Vector3.UP * 0.4, 0.0)
	await pt.wait(2.0)
	pt.check(j.knotted() == j._mains().size(), "%s: nobody has moved yet" % level)
	j.idle = KnotEvents.HELPLESS - 1.0    # the wait itself, shortened
	pt._ts_set(3.0)
	var free := await pt.until(func() -> bool: return j.knotted() == 0, 150.0)
	pt._ts_set(1.0)
	pt.check(free and j.signs == 0, "%s, %s: left alone the drivers sort it out (still %d, signs %d)" % [at, level, j.knotted(), j.signs])


func _lorry(at: String) -> void:
	var lo := pt.boot.world.get_node("Lorry") as Lorry
	j = tr.events.set_up("easy", 0, at, true)
	for on: bool in [true, false]:
		if not on:
			j.clear_away()
		lo.reset()
		var i := lo.first - 60
		var f := lo.route.forward(i)
		pt.boot.dev_menu.van_to(lo.route.point(i) - lo.route.right(i) * 2.2, atan2(-f.x, -f.z))
		await pt.physics_frames(4)
		var set_off := false
		for k in 90:
			await pt.get_tree().physics_frame
			var n := lo.route.nearest(pt.camper().global_position.x, pt.camper().global_position.z)
			pt.camper().set_parking_brake(false)
			pt.camper().linear_velocity = lo.route.forward(int(n["index"])) * 9.0
			set_off = set_off or lo.phase != Lorry.Phase.PARKED
		pt.check(set_off, "the lorry comes, %s" % ["the jam further on is none of its business" if on else "the road free"])
	lo.reset()


func run(t: PlayTest) -> void:
	pt = t
	tr = pt.boot.builder.traffic
	await pt._l6_only([])
	var at := OS.get_environment("R2_AT")
	for k: String in ([at] if at != "" else [KnotEvents.FIRST, KnotEvents.SECOND]):
		if ["MAP", "LOOK", "FOOT", "VAN"].any(_want):
			await _required(k)
		if _want("SOLVED"):
			await _solved(k)
	if _want("OPT"):
		await _optional(at if at != "" else "west_end")
	if _want("WAIT"):
		await _waits(at if at != "" else "west_end", "easy")
		await _waits(at if at != "" else "west_end", "medium")
	if _want("LORRY"):
		await _lorry("fields")
	pt._l6_all_back()
