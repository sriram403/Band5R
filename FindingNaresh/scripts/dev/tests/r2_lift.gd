extends RefCounted
## The lift after the user's play of 2027-01-02: it goes round by itself, its baskets swing with floor, riders, chest and
## snowballs, the chest has its place in the van, the bathtub hangs on the lift.  Pictures with --draw.
## Parts side by side: R2L=RIDE, R2L=BALLS, R2L=VAN, R2L=TUB.  Plants: lift_level, lift_once, ball_rolls_off (RIDE), no_store_outline (VAN).

var l: CableLift
var draw := false


func run(pt) -> void:
	l = pt.boot.world.get_node("CableLift")
	draw = DisplayServer.get_name() != "headless"
	var part := OS.get_environment("R2L")
	if part in ["", "VAN"]:
		await _van(pt, pt.p1(), pt.p2())
	if part in ["", "TUB"]:
		await _tub(pt, pt.p1(), pt.p2())
	if part in ["", "BALLS"]:
		await _balls(pt, pt.p1())
	if part in ["", "RIDE"]:
		await _ride(pt, pt.p1(), pt.p2())


func _in(b: Node3D, at: Vector3) -> Vector3:
	return b.global_transform.affine_inverse() * at


func _stand_at(top: bool) -> void:
	l.going = 0
	l.halt = 0.0
	l.speed = 0.0
	l.at_m = 0.0 if top else l.far


func _ride(pt, p: PlayerRig, q: PlayerRig) -> void:
	_stand_at(true)
	await pt.physics_frames(3)
	var b := l.baskets[0]
	# a heap of snowballs and the chest
	var balls: Array[Snowball] = []
	for k in 14:
		var sb := Snowball.new()
		l.get_parent().add_child(sb)
		sb.global_position = b.global_transform * Vector3(0.45 + 0.05 * (k % 2), 0.15 + 0.12 * (k / 3), 0.55 + 0.19 * (k % 3))
		balls.append(sb)
		await pt.physics_frames(8)
	l.chest.freeze = false
	l.chest.global_transform = b.global_transform * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-0.5, 0.05, 0.6))
	l.chest.linear_velocity = Vector3.ZERO
	await pt.place_player(p, b.global_transform * Vector3(0.1, 0.05, -0.4), b.global_rotation.y)
	await pt.place_player(q, b.global_transform * Vector3(-0.45, 0.05, -1.05), b.global_rotation.y)
	await pt.wait(1.5)
	var held := balls.filter(func(s) -> bool: return l._loads.has(s)).size()
	pt.check(held == 14, "%d of 14 snowballs lie still in the basket" % held)
	var from := [_in(b, p.global_position), _in(b, q.global_position), _in(b, l.chest.global_position)]
	l.pull_cord(p)
	# down, the wait, and up again by itself; what the solid floor and everything on it does
	var tilt := 0.0
	var lost := [false, false]
	var gap := 0.0
	var walk := 0.0
	var side := 0.0
	var chest_off := 0.0
	var foot_at := -1.0
	var off_at := -1.0
	var t := 0.0
	var shots := 0
	while t < 150.0:
		if absf(l.at_m - 100.0) < 2.0 and l.speed > 5.0:
			l.at_m += 130.0              # the long even stretch is skipped, everything in it goes along
		elif absf(l.at_m - 230.0) < 2.0 and l.speed < -5.0:
			l.at_m -= 130.0
		await pt.physics_frames(1)
		t += 1.0 / 60.0
		tilt = maxf(tilt, rad_to_deg(b.global_basis.y.angle_to(Vector3.UP)))
		side = maxf(side, absf(b.rotation.z))
		for k in 2:
			var at := _in(b, ([p, q][k] as Node3D).global_position)
			gap = maxf(gap, absf(at.y))
			if not lost[k] and (absf(at.y) > 0.12 or Vector2(at.x - from[k].x, at.z - from[k].z).length() > 0.15):
				lost[k] = true
				pt.log_line("P%d left their place after %.1f s, %.0f m down: at %s, tilt %.2f / %.2f, v %s, touching %s" % [k + 1, t, l.at_m, at, b.rotation.x, b.rotation.z,
					[p, q][k].velocity, str(range([p, q][k].get_slide_collision_count()).map(func(i) -> String: return str([p, q][k].get_slide_collision(i).get_collider().name)))])
			walk = maxf(walk, Vector2(at.x - from[k].x, at.z - from[k].z).length())
		chest_off = maxf(chest_off, l.chest.global_basis.y.angle_to(b.global_basis.y))
		if draw and shots < 4 and l.at_m > 24.0 + shots * 60.0 and absf(b.rotation.x) > 0.12:
			shots += 1
			await pt.obs_shot("r2l_swing%d" % shots, b.global_position + b.global_basis.x * -7.0 + Vector3.UP * 1.6, b.global_position + Vector3.UP * 1.2)
			p.pitch = -0.35
			await pt.shot("r2l_eyes%d" % shots)
		if foot_at < 0.0 and l.halt > 0.0:
			foot_at = t
		elif foot_at > 0.0 and off_at < 0.0 and l.speed < -0.5:
			off_at = t
		if (off_at > 0.0 and l.at_m <= 0.0) or (l.going == 0 and t > 5.0):
			break
	pt.check(tilt > 8.0, "the floor itself swings, %.0f degrees at most (%.0f sideways)" % [tilt, rad_to_deg(side)])
	pt.check(gap < 0.12, "feet on the floor all the way (%.2f m off at most)" % gap)
	pt.check(walk < 0.15, "nobody slides or is thrown about in it (%.2f m)" % walk)
	pt.check(l.riders.get(p) == b and l.riders.get(q) == b, "both are still in it")
	pt.check(l._loads.has(l.chest) and chest_off < 0.06, "the chest leans with the floor (%.1f degrees off it)" % rad_to_deg(chest_off))
	pt.check(off_at > 0.0 and off_at - foot_at > 4.0 and off_at - foot_at < 9.0, "at the foot it waits %.1f s and goes up by itself" % (off_at - foot_at))
	pt.check(l.at_m <= 0.1 and l.going != 0, "at the top again after %.0f s, and it goes on" % t)
	var still := balls.filter(func(s) -> bool: return is_instance_valid(s) and l._inside(b, s.global_position)).size()
	pt.check(still == 14, "%d of 14 snowballs are still in the basket" % still)
	# off at the top while it waits, with the legs, and on again below is the same: P2 stays
	await pt._key_walk(p, l.deck_point(true))
	pt.check(not l.riders.has(p), "P1 walks off in the halt")
	await _into(pt, p, b)
	await pt.wait(maxf(0.0, l.halt) + 4.0)
	l.pull_cord(p)
	pt.check(l.going == 0, "the cord stops it")
	await pt.wait(5.0)
	pt.check(l.going == 0 and absf(l.speed) < 0.01, "and it stays stopped")
	pt.check(l.riders.get(p) == b, "P1 stands in the hanging basket")


## Out of the heap, thrown at the cars below.
func _balls(pt, p: PlayerRig) -> void:
	_stand_at(true)
	await pt.physics_frames(3)
	var b := l.baskets[0]
	var balls: Array[Snowball] = []
	for y in pt.get_tree().get_nodes_in_group("snow_target"):
		if y is SnowYard:
			for k in 5:
				y.make_snowball(p)
				balls.append(p.held)
				p.drop_held()
				balls[k].global_position = b.global_transform * Vector3(0.45, 0.15 + 0.2 * (k / 3), 0.55 + 0.25 * (k % 3))
				balls[k].linear_velocity = Vector3.ZERO
				await pt.physics_frames(10)
	await _into(pt, p, b)
	await pt.wait(1.0)
	l.pull_cord(p)
	l.at_m = 120.0
	await _throws(pt, p, b, balls)


func _into(pt, p: PlayerRig, b: Node3D) -> void:
	await pt.place_player(p, b.global_transform * Vector3(0.1, 0.05, -0.3), b.global_rotation.y)


func _throws(pt, p: PlayerRig, b: Node3D, balls: Array[Snowball]) -> void:
	var t := 0.0
	var hit := 0
	var gone := 0
	while t < 110.0 and gone < 4:
		await pt.physics_frames(1)
		t += 1.0 / 60.0
		if p.held == null:
			var pile := balls.filter(func(s) -> bool: return is_instance_valid(s) and l._loads.has(s))
			if pile.is_empty():
				break
			pile.sort_custom(func(x, y) -> bool: return x.global_position.y > y.global_position.y)
			p.pick_up(pile[0])
			await pt.wait(0.4)
			continue
		for c: TrafficCar in pt.get_tree().get_nodes_in_group("traffic_car"):
			var to := c._pos + Vector3.UP * 0.9 - p.head.global_position
			if not c.active or not c.visible or to.length() > 34.0 or to.length() < 9.0 or l.at_m < 12.0:
				continue
			await pt.look_at_point(p, c._pos + Vector3.UP * 0.9 + c._heading * c.speed * 4.0 / 60.0)
			var sb := p.held
			p.throw_held()
			gone += 1
			var on := [null]                 # read as it goes: it is gone within the tick it bursts
			sb.tree_exiting.connect(func() -> void: on[0] = sb.struck)
			for k in 150:
				await pt.physics_frames(1)
				if not is_instance_valid(sb):
					break
			var struck: Node = on[0]
			hit += 1 if struck is TrafficCar else 0
			pt.log_line("thrown at a car %.0f m off: it hit %s; it says \"%s\"" % [to.length(), struck.name if struck != null else "?", CarBubble.read(c)])
			if draw and struck is TrafficCar:
				await pt.shot("r2l_hit")
			break
	pt.check(gone > 0 and hit > 0, "%d of %d balls thrown from the basket hit a car below" % [hit, gone])


func _van(pt, p: PlayerRig, q: PlayerRig) -> void:
	var c: Camper = pt.camper()
	var mark: Node3D = c._body_root.get_node("ChestOutline")
	c.back_doors.set_open(true, true)
	await pt.place_player(q, c.to_global(Vector3(6, 0.3, 0)), 0.0)
	pt.check(not mark.visible, "nothing glows in the van without the chest")
	var at := c.to_global(Vector3(0, 0.0, 5.6))
	at.y = Landscape.ground(at.x, at.z) + 0.1
	await pt.place_player(p, at, c.global_rotation.y)
	l.chest.freeze = false
	l.chest.global_position = p.global_position + Basis(Vector3.UP, p.yaw) * Vector3(0, 0.6, -1.0)
	p.pick_up(l.chest)
	await pt.wait(0.8)
	pt.check(p.held == l.chest, "P1 has the chest")
	pt.check(mark.visible, "its place glows in the van's back (%s, body frame)" % mark.position)
	p.pitch = -0.12
	if draw:
		await pt.shot("r2l_van_far")
	await pt._key_walk(p, c.to_global(Vector3(0, 0, 4.0)))
	await pt.look_at_point(p, c._body_root.to_global(Vector3(-0.06, 1.15, 2.6)))
	await pt.tap(KEY_SPACE)
	await pt.wait(0.7)
	pt.check(not "Too big" in p.thought, "no line about climbing in (\"%s\")" % p.thought)
	await pt.look_at_point(p, c._body_root.to_global(Vector3(-0.06, 1.15, 2.6)))
	await pt.wait(0.2)
	pt.log_line("prompt at the open back: " + p.prompt_text)
	if draw:
		await pt.shot("r2l_van_near")
	await pt.tap(KEY_E)
	await pt.wait(0.4)
	pt.check(l.chest.stowed_in != null and p.held == null, "E puts it in the van")
	pt.check(not mark.visible, "the glow is gone")
	var was := c._body_root.to_local(l.chest.global_position)
	if draw:
		await pt.shot("r2l_van_in")
	var road := l._spot(228.0)
	await pt.van_to(Vector3(road.x, 0, road.z))
	pt.check(c._body_root.to_local(l.chest.global_position).distance_to(was) < 0.02, "it rides along with the van")
	c.cabin.c._take_from(p, l.chest.stowed_in)
	await pt.wait(0.3)
	p.drop_held()


func _tub(pt, p: PlayerRig, q: PlayerRig) -> void:
	_stand_at(false)
	await pt.physics_frames(3)
	var tub: Bathtub = (pt.boot.world.get_node("LongSlide") as LongSlide).tub
	var b := l.baskets[0]
	var by: Vector3 = b.global_transform * Vector3(-2.6, 0, 0.4)
	by.y = Landscape.ground(by.x, by.z) + 0.15
	tub.freeze = false
	tub.put(Transform3D(Basis(Vector3.UP, 0.7), by))
	await pt.wait(0.4)
	pt.log_line("the tub lies at %s in the basket's frame, %.1f m/s; ground there falls %.2f along, %.2f across" % [_in(b, tub.global_position), tub.linear_velocity.length(),
		Landscape.ground(by.x, by.z) - Landscape.ground(by.x + l._way.x, by.z + l._way.y), Landscape.ground(by.x, by.z) - Landscape.ground(by.x + b.global_basis.x.x, by.z + b.global_basis.x.z)])
	pt.check(tub.mount(q), "P2 sits in it")
	tub.stand(q)
	tub.tower = q                    # P2 has the rope: on a slope it would be off
	q.towing = tub
	var hook := b.get_node("HookZone") as Node3D
	await pt.place_player(p, b.global_transform * Vector3(0.1, 0.05, -0.5), 0.0)
	await pt.look_at_point(p, hook.global_position)
	await pt.wait(0.2)
	pt.log_line("prompt at the arm: " + p.prompt_text)
	await pt.tap(KEY_E)
	await pt.wait(1.5)
	pt.check(l._hung.has(tub), "E hangs the tub on the basket")
	if draw:
		await pt.obs_shot("r2l_tub_hang", b.global_transform * Vector3(-6, 2.5, -4), b.global_position + Vector3.UP)
	pt.check(tub.mount(q), "P2 gets in")
	l.pull_lever(p)
	var off := 0.0
	var t := 0.0
	while t < 60.0 and l.at_m > 60.0:
		await pt.physics_frames(1)
		t += 1.0 / 60.0
		off = maxf(off, (_in(b, tub.global_position) - Vector3(-1.47, 0.25, 0)).length())
		if draw and absf(l.at_m - 200.0) < 0.07:
			await pt.obs_shot("r2l_tub_ride", b.global_position + Vector3(-9, 1, 5), b.global_position + Vector3.UP)
	pt.check(off < 0.05 and tub.riders[0] == q, "it rides up with P2 in it (%.2f m off its hooks)" % off)
	var high := tub.global_position.y - Landscape.ground(tub.global_position.x, tub.global_position.z)
	await pt.look_at_point(p, hook.global_position)
	await pt.tap(KEY_E)
	pt.check(not l._hung.has(tub) and not tub.freeze, "let go %.1f m over the slope" % high)
	var start := tub.global_position
	await pt.wait(4.0)
	var end := tub.global_position
	pt.check(absf(end.y - Landscape.ground(end.x, end.z)) < 1.0, "it is down in the snow, %.0f m further, %.1f m/s at most, P2 %s" % [
		Vector2(end.x - start.x, end.z - start.z).length(), tub.top_speed, "still in it" if tub.riders[0] == q else "thrown out"])
	pt.check(l.riders.get(p) == b, "P1 rides on")
	if draw:
		await pt.obs_shot("r2l_tub_down", end + Vector3(5, 3, 5), end)
