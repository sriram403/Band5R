extends RefCounted
## The round of 2027-01-02, points 14 and 15: the big snowball answers E at once, gives soon, runs by itself; and it bowls
## over either player whenever it touches them. R2=E, HANDS, HIT (joined with +) for some parts.
## Plants: ball_deaf (E only takes hold), ball_misses (the old reach of its hit).

var pt: PlayTest
var brow: SnowballBrow


func run(p_: PlayTest) -> void:
	pt = p_
	brow = SnowballBrow.now
	var traffic: Traffic = pt.boot.builder.traffic
	traffic.flow = false
	for e in traffic.entries:
		(e["car"] as TrafficCar).put_away(traffic.turnings["home"], 300.0)
	await pt.fresh_hands()
	await pt.wait(0.3)
	var line := ""
	for z in range(-2, 24, 2):
		line += " %d:%.1f" % [z, _ground(0.9, z).y - _ground(0.9, 0).y]
	pt.log_line("the slope from the edge down:" + line)
	var part := OS.get_environment("R2")
	for e: Array in [["E", _e_alone], ["HANDS", _hands_full], ["PARTNER", _partner], ["HIT", _hit], ["MOVING", _moving]]:
		if part == "" or e[0] in part.split("+"):
			await (e[1] as Callable).call()


func _ground(x: float, z: float) -> Vector3:
	return SnowballBrow._ground(brow.global_transform * Vector3(x, 0, z))


func _frozen() -> GiantSnowball:
	for b: GiantSnowball in pt.get_tree().get_nodes_in_group("giant_snowball"):
		if b.stuck >= 1.0:
			return b
	return null


func _behind(p: PlayerRig, b: GiantSnowball) -> void:
	var at := b.global_position + Vector3(0, 0, -(b.r + 0.75))
	at.y = Landscape.ground(at.x, at.z) + 0.1
	await pt.place_player(p, at, PI)
	await pt.look_at_point(p, b.global_position)
	await pt.physics_frames(3)


## How far the seen ball moves from its place within half a second.
func _stirs(b: GiantSnowball) -> float:
	var most := 0.0
	var was := b._look.global_position
	for k in 30:
		await pt.physics_frames(1)
		if is_instance_valid(b):
			most = maxf(most, b._look.global_position.distance_to(was))
	return most


func _e_alone() -> void:
	var p := pt.p1()
	var b := _frozen()
	await _behind(p, b)
	await pt.shot("r2_ball_before")
	pt.key(KEY_E, true)
	var moved := await _stirs(b)
	pt.check(moved > 0.04, "E alone: it stirs %.0f cm within half a second" % (moved * 100.0))
	await pt.shot("r2_ball_e")
	var t := 0.5
	while is_instance_valid(b) and b.stuck > 0.0 and t < 4.0:
		await pt.physics_frames(1)
		t += 1.0 / 60.0
	pt.check(t < 1.1, "E held: loose after %.1f s" % t)
	while is_instance_valid(b) and b.vel.length() < 3.0 and t < 12.0:
		await pt.physics_frames(1)
		t += 1.0 / 60.0
	pt.key(KEY_E, false)
	pt.check(t < 5.0, "and it runs by itself after %.1f s, %.1f m from its bed" % [t, b.gone])
	await pt.wait(1.0)
	await pt.look_at_point(p, b.global_position)
	await pt.shot("r2_ball_off")
	pt.check(is_instance_valid(b) and not b.burst and b.vel.length() > 4.0, "a second later it is off: %.1f m/s, %.1f m across" % [b.vel.length(), b.r * 2.0])
	pt.check(p.towing == null, "out of the hands")
	# W alone, as the key's hint says
	b = _frozen()
	await _behind(p, b)
	await pt.tap(KEY_E)
	pt.key(KEY_W, true)
	t = 0.0
	while is_instance_valid(b) and b.stuck > 0.0 and t < 4.0:
		await pt.physics_frames(1)
		t += 1.0 / 60.0
	pt.check(t < 0.9, "E, then W: loose after %.1f s" % t)
	pt.key(KEY_W, false)
	if p.towing != null:
		p.towing.let_go(p)


## Something in the hands: the shoulder does it, a press is never lost.
func _hands_full() -> void:
	var p := pt.p1()
	var b := _frozen()
	var ball := Snowball.new()
	pt.boot.world.add_child(ball)
	p.pick_up(ball)
	await _behind(p, b)
	pt.log_line("lump %s r %.2f stuck %.2f at %s, P1 %s knocked %.1f" % [b.name, b.r, b.stuck, b.position, brow.to_local(p.global_position), p.knocked_t])
	pt.check(p.held == ball, "a snowball in the hand ('%s')" % p.prompt_text)
	await pt.tap(KEY_E)
	var moved := await _stirs(b)
	pt.check(moved > 0.04 and p.held == ball, "E gives it the shoulder: %.0f cm, '%s'" % [moved * 100.0, p.prompt_text])
	p.drop_held()
	await pt.physics_frames(5)


## One pushes a lump onto the other, who stands below it with the back turned.
func _partner() -> void:
	var p := pt.p1()
	var q := pt.p2()
	var b := GiantSnowball.new()
	brow.add_child(b)
	b.put(_ground(-7.0, 1.0), 0.45, 1.0)
	await _behind(p, b)
	var at := b.global_position + Vector3(0.1, 0, 1.15)
	await pt.place_player(q, SnowballBrow._ground(at) + Vector3.UP * 0.1, PI)
	await pt.look_at_point(p, b.global_position)
	await pt.tap(KEY_E)
	pt.key(KEY_W, true)
	var down := false
	var touch := 0
	for k in 240:
		await pt.physics_frames(1)
		var l := q.global_position - b.global_position
		touch += 1 if b.stuck <= 0.0 and Vector2(l.x, l.z).length() < b.r + 0.5 else 0
		down = down or q.knocked_t > 0.0
		if down:
			break
	pt.key(KEY_W, false)
	pt.check(down and touch < 12, "P1 pushes it onto P2, who goes over at the first touch (%.2f s)" % (touch / 60.0))
	if p.towing != null:
		p.towing.let_go(p)
	if is_instance_valid(b) and not b.burst:
		b._burst(null, b.global_position)
	await pt.wait(2.5)


func _hit() -> void:
	# size, its speed, how far beside its middle, who
	var n := 0
	for e: Array in [[0.15, 3.0, 0.0], [0.3, 2.0, 0.0], [0.3, 6.0, 0.3], [0.6, 1.6, 0.0], [0.6, 5.0, 0.55], [0.8, 9.0, 0.7], [1.0, 2.0, 0.0], [1.0, 9.0, 0.9], [1.4, 14.0, 1.2]]:
		for who in 2:
			var p: PlayerRig = [pt.p1(), pt.p2()][who]
			var other: PlayerRig = [pt.p2(), pt.p1()][who]
			var at := _ground(1.0, 32.0)
			await pt.place_player(other, _ground(9.0, 28.0) + Vector3.UP * 0.1, 0.0)
			await pt.place_player(p, at + Vector3.UP * 0.1, 0.0)
			var b := GiantSnowball.new()
			brow.add_child(b)
			b.put(at + Vector3(e[2], 0, -(e[0] + 2.0)), e[0])
			b.vel = Vector3(0, 0, e[1])
			var down := false
			for k in 150:
				await pt.physics_frames(1)
				if p.knocked_t > 0.0 or p.bench == b:
					down = true
					break
				if not is_instance_valid(b) or b.burst:
					break
			n += 1 if down else 0
			pt.check(down, "P%d bowled over by %.1f m across at %.1f m/s, %.1f m beside its middle" % [who + 1, e[0] * 2.0, e[1], e[2]])
			if down and who == 1 and e[0] in [0.3, 0.8]:
				await pt.look_at_point(other, p.global_position + Vector3.UP * 0.5)
				await pt.shot("r2_ball_hit_%d" % int(e[0] * 10))
			if is_instance_valid(b) and not b.burst:
				b._burst(null, b.global_position)
			for k in 300:
				await pt.physics_frames(1)
				if p.knocked_t <= 0.0 and p.bench == null:
					break
	pt.log_line("%d of 18" % n)


## Who runs into it, along it, or pushed it and is overtaken: P1 with the real keys.
func _moving() -> void:
	var p := pt.p1()
	# name, size, speed, from where (beside, ahead), the way they look, sprint
	for e: Array in [["runs into it", 0.3, 3.0, Vector2(0, 7), 0.0, true], ["runs into a big one", 0.7, 3.0, Vector2(0, 7), 0.0, true],
			["walks across its way", 0.5, 2.0, Vector2(-3.4, 3.0), -PI / 2, false], ["walks down before it", 0.5, 6.0, Vector2(0, 2.5), PI, false],
			["leans against a slow one", 0.5, 1.3, Vector2(0, 1.2), 0.0, false]]:
		for k in 60:
			await pt.physics_frames(3)
			if p.knocked_t <= 0.0 and p.bench == null:
				break
		var at := _ground(1.0, 26.0)
		await pt.place_player(p, at + Vector3(e[3].x, 0.1 - 0.3 * e[3].y + 0.3, e[3].y), e[4])
		var b := GiantSnowball.new()
		brow.add_child(b)
		b.put(at, e[1])
		b.vel = Vector3(0, 0, e[2])
		if e[5]:
			pt.key(KEY_SHIFT, true)
		pt.key(KEY_W, true)
		var down := false
		var touched := 99.0
		for k in 200:
			await pt.physics_frames(1)
			if p.knocked_t > 0.0 or p.bench == b:
				down = true
				break
			if not is_instance_valid(b) or b.burst:
				break
			var l := p.global_position - b.global_position
			touched = minf(touched, Vector2(l.x, l.z).length() - b.r)
		pt.key(KEY_W, false)
		pt.key(KEY_SHIFT, false)
		pt.check(down, "who %s goes over (nearest %.2f m from its skin)" % [e[0], touched])
		if is_instance_valid(b) and not b.burst:
			b._burst(null, b.global_position)
