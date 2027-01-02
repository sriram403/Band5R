extends RefCounted
## The snowball on a rope behind the van (toys/BallRope): tied with one press, it grows as it is pulled, the van does not
## feel it, the red ring in the cab lets it go and it rolls on into the snowmen.


func run(pt: PlayTest) -> void:
	var y = pt.boot.world.get_node("BallRope")
	var p := pt.p1()
	var q := pt.p2()
	var c := pt.camper()
	pt.plain_e = true
	await pt.p2_pad()
	await pt.wait(0.6)
	var b: GiantSnowball = y.balls[0]
	pt.check(y.balls.size() == 3 and y.pins.size() == 10, "three balls, ten snowmen")
	await pt.look_at_point(p, y.hook.global_position)
	await pt.look_at_point(q, b.global_position)
	await pt.shot("r2_rope_start")
	pt.check(p.current_target == y.hook, "the hook can be reached from where P1 stands ('%s')" % p.prompt_text)
	await pt.tap(KEY_E)
	pt.check(y.tied == 0, "one press ties it")
	if y.tied != 0:
		return
	await pt.shot("r2_rope_tied")
	await pt.seat_p1_driver()
	await pt.engine_on()
	var r := b.r
	var far := 0.0
	var start := c.global_position
	pt.key(KEY_W, true)
	for i in 1500:
		await pt.physics_frames(1)
		if not is_instance_valid(b) or b.burst or y.tied < 0:
			break
		far = maxf(far, y._gap(0))
		if i == 300:
			await pt.shot("r2_rope_drive")
		if start.distance_to(c.global_position) > 72.0:
			break
	pt.key(KEY_W, false)
	var ok: bool = is_instance_valid(b) and not b.burst and y.tied == 0
	pt.check(ok, "still on the rope after %.0f m" % start.distance_to(c.global_position))
	if not ok:
		return
	pt.check(b.r > r + 0.3, "it has grown: %.1f to %.1f m across, on snow %s" % [r * 2.0, b.r * 2.0, b.on_snow])
	pt.check(far < y.LENGTH + 1.5, "the rope holds: at most %.1f m" % far)
	pt.check(absf(c.rotation.z) < 0.1 and absf(c.global_position.x - start.x) < 3.0, "the van runs straight")
	await _at_ring(pt, p, y.ring)
	pt.check(p.prompt_text.contains("Let it go"), "the ring in the cab: '%s'" % p.prompt_text)
	await pt.shot("r2_rope_ring")
	# out of its way, then let go
	pt.key(KEY_D, true)
	pt.key(KEY_W, true)
	await pt.physics_frames(50)
	pt.key(KEY_D, false)
	pt.key(KEY_W, false)
	await _at_ring(pt, p, y.ring)
	var v := b.vel.length()
	await pt.tap(KEY_E)
	pt.check(y.tied < 0 and y.let_loose == 1, "the ring lets it go")
	var gone := b.gone
	var was: int = y.down
	for i in 600:
		await pt.physics_frames(1)
		if not is_instance_valid(b) or b.burst:
			break
		gone = maxf(gone, b.gone)
		was = y.down
	pt.log_line("let go at %.1f m/s it went on, %.0f m in all; %d snowmen down (van's included)" % [v, gone, was])
	# straight into them, by itself
	var n: int = y.down
	var g: GiantSnowball = y.balls[1]
	if is_instance_valid(g) and y.pins.size() > 0:
		var to: Node3D = y.pins[0]
		g.put(to.global_position + Vector3(0, 0, 14), 1.0)
		g.vel = Vector3(0, 0, -9)
		await pt.physics_frames(150)
		await pt.shot("r2_rope_pins")
		pt.check(y.down > n, "a ball bowls the snowmen over: %d" % (y.down - n))


## The head turned in the seat until the ring is in the middle of the view.
func _at_ring(pt: PlayTest, p: PlayerRig, ring: Node3D) -> void:
	for k in 4:
		var d: Vector3 = p.seat.global_transform.affine_inverse() * ring.global_position - VanMirrors.seat_view(p, p._seat_yaw, p.pitch).origin
		p._seat_yaw = atan2(-d.x, -d.z) + VanMirrors.aside(p)
		p.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		await pt.physics_frames(1)
