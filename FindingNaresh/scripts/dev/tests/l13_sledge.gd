extends RefCounted
## The sledge in its own yard (GYM=sledge): all of it through the players' own keys and stick.
## PART=a,b,... runs only these: look, ride, heels, brake, bail, two, load, wheel, crash, many, fps.

var pt: PlayTest
var y: SledgeYard
var s: Sledge
var p: PlayerRig
var q: PlayerRig
var cam: Camera3D
var _down := {}
var _pad := Vector2.ZERO


func run(t: PlayTest) -> void:
	pt = t
	y = pt.boot.world.get_node_or_null("SledgeYard") as SledgeYard
	pt.check(y != null, "the sledge's yard stands")
	if y == null:
		return
	s = y.sledge
	p = pt.p1()
	q = pt.p2()
	pt._ts_set(1.0)
	await pt.p2_pad()
	cam = Camera3D.new()
	cam.far = 1500.0
	cam.fov = 60.0
	pt.boot.viewports[0].add_child(cam)
	await pt.wait(1.5)
	var want := OS.get_environment("PART")
	for part: String in ["look", "ride", "heels", "brake", "bail", "two", "load", "wheel", "crash", "many", "bank", "react", "off", "fps", "film"]:
		if (want == "" and part != "film") or part in want.split(","):
			await _again()
			pt.log_line("---- %s" % part)
			await call("_" + part)
			_keys_up()
	pt.check(s.lifted_out == 0, "never had to be fetched from under the ground (%d)" % s.lifted_out)


# --- hands ------------------------------------------------------------------------

func _hold(k: Key, on: bool) -> void:
	if _down.get(k, false) != on:
		_down[k] = on
		pt.key(k, on)


func _stick(v: Vector2) -> void:
	if v != _pad:
		_pad = v
		pt.pad_axis(JOY_AXIS_LEFT_X, v.x)
		pt.pad_axis(JOY_AXIS_LEFT_Y, -v.y)


func _keys_up() -> void:
	for k in _down:
		if _down[k]:
			pt.key(k, false)
	_down = {}
	_stick(Vector2.ZERO)


func _again() -> void:
	_keys_up()
	p.cam.current = true
	await pt.tap(KEY_R)
	await pt.wait(0.6)


func _over(at: Vector3, to: Vector3) -> void:
	cam.global_position = at
	cam.look_at(to)
	cam.current = true
	await pt.wait(0.12)


## P1 sits down by looking at it and pressing E.
func _sit_p1() -> bool:
	await pt.place_player(p, s.global_position + s.global_basis.x * 1.25 + Vector3.UP * 0.1, 0.0)
	await pt.look_at_point(p, s.global_position + Vector3.UP * 0.25)
	await pt.wait(0.15)
	if not p.prompt_text.contains("Sit on it"):
		pt.log_line("prompt: '%s'" % p.prompt_text)
	await pt.tap(KEY_F)
	return s.riders[0] == p


func _sit_p2() -> bool:
	await pt.place_player(q, s.global_position - s.global_basis.x * 1.25 + Vector3.UP * 0.1, 0.0)
	await pt.look_at_point(q, s.global_position + Vector3.UP * 0.25)
	await pt.wait(0.15)
	await pt.pad_tap(JOY_BUTTON_Y)
	pt.check(q in s.riders, "P2 sits with Y from the side")
	return q in s.riders


## A rider who looks ahead down the run. `off`: m he aims beside its middle. Returns what the ride was like.
func _down_run(max_s := 45.0, off := 0.0, pics := "", by_pad := false, lazy := 0.10) -> Dictionary:
	var out := {"t": 0.0, "top": 0.0, "air": 0.0, "off": 0.0, "end": false, "fell": false}
	var who: PlayerRig = s.riders[0]
	var t := 0.0
	var shots := [2.5, 5.0, 7.5, 10.0, 12.5]
	while t < max_s:
		await pt.get_tree().physics_frame
		t += 1.0 / 60.0
		var at := s.global_position
		var v := s.linear_velocity.length()
		out["top"] = maxf(out["top"], v)
		out["air"] = maxf(out["air"], s.air_t)
		if at.z < 22.0:
			out["off"] = maxf(out["off"], absf(SledgeYard.on_run(at.x, at.z).y))
		if s.riders[0] != who:
			out["fell"] = true
			break
		var z := at.z + 3.5 + v * 0.75
		var to := Vector3(SledgeYard.run_x(z) + off, 0, z) if z < 40.0 else Vector3(0, 0, 44)
		var f := -s.global_basis.z
		var turn := wrapf(atan2(-f.x, f.z) - atan2(-(to.x - at.x), to.z - at.z), -PI, PI)      # + = it lies to the left
		if at.z > 34.0:
			turn = 0.0
		if by_pad:
			_stick(Vector2(clampf(-turn * 3.0, -1, 1), 1.0 if v < 2.5 else 0.0))
		else:
			_hold(KEY_A, turn > lazy)
			_hold(KEY_D, turn < -lazy)
			_hold(KEY_W, (v < 2.5 or (absf(turn) < 0.15 and at.z < 10.0)) and not out["end"])
		if pics != "" and not shots.is_empty() and t > shots[0]:
			await pt.shot("l13_%s_%02d" % [pics, int(shots.pop_front() * 10)])
		if at.z > 28.0 and not out["end"]:
			out["end"] = true
			out["t"] = t
			_keys_up()
		if out["end"] and v < 0.6:
			break
	_keys_up()
	out["rest"] = s.global_position
	out["whole"] = t
	return out


func _in_bowl() -> bool:
	return Vector2((s.global_position.x - SledgeYard.BOWL.x) / 24.0, (s.global_position.z - SledgeYard.BOWL.y) / 19.0).length() < 1.0


# --- the parts ----------------------------------------------------------------------

func _look() -> void:
	await pt.shot("l13_start")
	await _over(Vector3(-60, 48, 40), Vector3(2, 6, -8))
	await pt.shot("l13_whole")
	await _over(Vector3(30, 14, 62), Vector3(-6, 0, 38))
	await pt.shot("l13_bowl")
	await _over(s.global_position + Vector3(-2.2, 1.6, 2.6), s.global_position + Vector3.UP * 0.2)
	await pt.shot("l13_sledge")
	await _over(Vector3(SledgeYard.run_x(-24) - 9, SledgeYard.height(-9, -24) + 3.0, -24), Vector3(0, SledgeYard.height(0, -15) + 0.5, -15))
	await pt.shot("l13_kicker")
	p.cam.current = true


func _ride() -> void:
	pt.check(await _sit_p1(), "E at its side: P1 sits on it")
	await pt.wait(0.3)
	await pt.shot("l13_sat")
	var r := await _down_run(45.0, 0.0, "eye")
	pt.log_line("down in %.1f s, top %.1f m/s, %.2f s in the air, up to %.1f m off the middle, rests at %s after %.1f s" % [r["t"], r["top"], r["air"], r["off"], r.get("rest"), r.get("whole", 0.0)])
	pt.check(r["end"] and not r["fell"], "P1 rides it down to the bowl by keys")
	pt.check(_in_bowl(), "and it comes to rest in the bowl")
	await pt.shot("l13_rest")
	# off, take the rope, and up the path again
	await pt.tap(KEY_F)
	await pt.wait(0.4)
	pt.log_line("off it: %.2f m over the ground, %s" % [p.global_position.y - Landscape.ground(p.global_position.x, p.global_position.z), p.bench])
	pt.check(p.bench == null and p.global_position.y > Landscape.ground(p.global_position.x, p.global_position.z) - 0.1, "E: off it again, on his feet")
	var nose := s.to_global(Vector3(0, 0, -2.0))
	await pt.place_player(p, nose, 0.0)
	await pt.look_at_point(p, s.to_global(Vector3(0, 0.3, -0.9)))
	await pt.wait(0.15)
	pt.log_line("at its nose: '%s'" % p.prompt_text)
	await pt.tap(KEY_E)
	pt.check(s.tower == p, "E at its nose: the rope is in his hand")
	var way := [Vector2(15, 36), Vector2(23, 26), Vector2(23, 6), Vector2(15, -26), Vector2(9, -56), Vector2(1, -61)]
	var t0 := pt.gms()
	var pic := false
	for w: Vector2 in way:
		var n := 0
		while Vector2(p.global_position.x, p.global_position.z).distance_to(w) > 1.6 and n < 900:
			n += 1
			p.yaw = atan2(-(w.x - p.global_position.x), -(w.y - p.global_position.z))
			_hold(KEY_W, true)
			_hold(KEY_SHIFT, true)
			await pt.get_tree().physics_frame
			if not pic and p.global_position.z < 0.0:
				pic = true
				await _over(p.global_position + Vector3(-5.5, 1.8, 2.5), p.global_position + Vector3(0, 0.7, 1.0))
				await pt.shot("l13_up")
				p.cam.current = true
	_keys_up()
	var up := (pt.gms() - t0) / 1000.0
	pt.log_line("back up in %.1f s, the sledge %.1f m behind" % [up, s.global_position.distance_to(p.global_position)])
	pt.check(s.tower == p and s.global_position.z < -52.0, "the sledge came all the way up on the rope")
	pt.check(up < 20.0, "back at the top in under 20 s (%.1f)" % up)
	await pt.tap(KEY_X)
	pt.check(s.tower == null and p.towing == null, "X lets the rope go")


## The same start three times: straight, left heel, right heel.
func _set_going(v: float, at := Vector3(0, 0, 0)) -> void:
	if at != Vector3.ZERO:
		var f := Vector3(SledgeYard.run_dx(at.z), 0, 1).normalized()
		s.put(Transform3D(Basis.looking_at(f, Vector3.UP), Vector3(at.x, SledgeYard.height(at.x, at.z) + 0.05, at.z)))
	s.linear_velocity = -s.global_basis.z * v
	s._was = s.linear_velocity
	s._yaw_seen = s.global_rotation.y


func _heels() -> void:
	var ends := []
	for k: Key in [KEY_NONE, KEY_A, KEY_D]:
		await _again()
		await _sit_p1()
		_set_going(7.0, Vector3(SledgeYard.run_x(-46), 0, -46))
		await pt.get_tree().physics_frame
		var yaw := s.global_rotation.y
		if k != KEY_NONE:
			_hold(k, true)
		for i in 80:
			await pt.get_tree().physics_frame
			if i == 34 and k == KEY_A:
				await pt.shot("l13_heel_eye")
				await _over(s.to_global(Vector3(-4.0, 1.5, 3.6)), s.global_position + Vector3.UP * 0.5)
				await pt.shot("l13_heel_side")
				p.cam.current = true
		_keys_up()
		ends.append([s.global_position, rad_to_deg(wrapf(s.global_rotation.y - yaw, -PI, PI))])
	pt.log_line("after 1.3 s: no heel %.0f deg, left %.0f, right %.0f; ends %.1f m apart" % [ends[0][1], ends[1][1], ends[2][1], (ends[1][0] as Vector3).distance_to(ends[2][0])])
	pt.check(ends[1][1] > ends[0][1] + 20.0 and ends[2][1] < ends[0][1] - 20.0, "left heel turns it left, right heel right")
	pt.check((ends[1][0] as Vector3).distance_to(ends[2][0]) > 4.0, "different lines")


func _brake_from(v: float, load_it: bool) -> float:
	await _again()
	if load_it:
		s.tie(y.wheel)
	await _sit_p1()
	_set_going(v, Vector3(SledgeYard.run_x(-30), 0, -30))
	_hold(KEY_S, true)
	var from := s.global_position
	var n := 0
	while s.linear_velocity.length() > 0.4 and n < 600:
		n += 1
		await pt.get_tree().physics_frame
	var stay := s.global_position
	await pt.wait(1.0)
	var d := from.distance_to(stay)
	pt.check(n < 600 and s.global_position.distance_to(stay) < 0.4, "both heels stop it on the hill, and hold it (%.1f m)" % d)
	_keys_up()
	return d


func _brake() -> void:
	await _brake_from(8.0, false)


func _bail() -> void:
	await _sit_p1()
	_set_going(8.0, Vector3(SledgeYard.run_x(-34), 0, -34))
	await pt.wait(0.3)
	await pt.tap(KEY_SPACE)
	pt.check(p.bench == null, "jump: off it at 8 m/s")
	var n := 0
	while p.knocked_t > 0.0 and n < 300:
		n += 1
		await pt.get_tree().physics_frame
	pt.check(n < 150, "up again after %.1f s" % (n / 60.0))
	await pt.wait(1.0)
	pt.check(s.linear_velocity.length() > 2.0 or s.global_position.distance_to(p.global_position) > 8.0, "the empty sledge ran on (%.1f m/s, %.0f m away)" % [s.linear_velocity.length(), s.global_position.distance_to(p.global_position)])
	await pt.wait(18.0)
	pt.log_line("the empty sledge lies at %s, %.2f m/s" % [s.global_position, s.linear_velocity.length()])
	pt.check(s.linear_velocity.length() < 0.3, "and settles still")


func _two() -> void:
	# P1 sits in front, P2 pushes from behind with the stick and jumps on
	await _sit_p1()
	await pt.place_player(q, s.to_global(Vector3(0, 0.1, 1.9)), s.global_rotation.y)
	await pt.look_at_point(q, s.to_global(Vector3(0, 0.3, 1.0)))
	await pt.wait(0.15)
	pt.log_line("behind it: '%s'" % q.prompt_text)
	await pt.pad_tap(JOY_BUTTON_X)
	pt.check(s.pusher == q, "X behind it: P2 pushes")
	_stick(Vector2(0, 1))
	pt.pad_button(JOY_BUTTON_LEFT_STICK, true)
	await pt.wait(0.7)
	await _over(s.to_global(Vector3(-4.2, 1.5, 0.6)), s.global_position + Vector3.UP * 0.6)
	await pt.shot("l13_push")
	p.cam.current = true
	await pt.wait(0.3)
	var v := s.linear_velocity.length()
	pt.check(s.pusher == q and "[Y]  Jump on" in q.prompt_text, "the push still offers Y to jump on (%s)" % q.prompt_text)
	pt.pad_button(JOY_BUTTON_LEFT_STICK, false)
	_stick(Vector2.ZERO)
	await pt.pad_tap(JOY_BUTTON_Y)
	pt.check(s.riders[1] == q, "Y: he is on it, at %.1f m/s" % v)
	pt.check(v > 3.0, "the push gave it a real start (%.1f m/s)" % v)
	await pt.wait(1.6)
	await _over(s.to_global(Vector3(-3.6, 1.3, -3.0)), s.global_position + Vector3.UP * 0.6)
	await pt.shot("l13_two")
	p.cam.current = true
	await pt.shot("l13_two_eyes")
	var r := await _down_run()
	pt.log_line("two on it: down in %.1f s, top %.1f m/s" % [r["t"], r["top"]])
	pt.check(r["end"] and not r["fell"], "two ride it down")


func _load() -> void:
	# by hand: pick the wheel up, look at the sledge, E
	await pt.place_player(p, y.wheel.global_position + Vector3(-1.0, 0.0, 1.0), 0.0)
	await pt.look_at_point(p, y.wheel.global_position)
	await pt.wait(0.15)
	await pt.tap(KEY_E)
	pt.check(p.held == y.wheel, "P1 has the wheel")
	await pt.place_player(p, s.to_global(Vector3(1.7, 0.1, 0.6)), 0.0)
	await pt.wait(0.6)
	await pt.look_at_point(p, s.to_global(Vector3(0, 0.25, 0.5)))
	await pt.wait(0.2)
	pt.log_line("with the wheel at the sledge: '%s'" % p.prompt_text)
	await pt.tap(KEY_E)
	pt.check(s.load_item() == y.wheel, "E ties it on")
	await _over(s.to_global(Vector3(-2.2, 1.4, 2.6)), s.global_position + Vector3.UP * 0.3)
	await pt.shot("l13_tied")
	p.cam.current = true
	await _sit_p1()
	var r := await _down_run()
	pt.log_line("with the wheel: down in %.1f s, top %.1f m/s, up to %.1f m off the middle" % [r["t"], r["top"], r["off"]])
	pt.check(r["end"] or r["fell"], "loaded it goes down too")
	var a := await _brake_from(8.0, false)
	var b := await _brake_from(8.0, true)
	pt.check(b > a * 1.2, "loaded it brakes longer: %.1f m against %.1f" % [b, a])
	var turned := []
	for loaded in [false, true]:
		await _again()
		if loaded:
			s.tie(y.wheel)
		await _sit_p1()
		_set_going(9.0, Vector3(SledgeYard.run_x(-46), 0, -46))
		var yaw := s.global_rotation.y
		_hold(KEY_D, true)
		await pt.physics_frames(50)
		turned.append(absf(rad_to_deg(wrapf(s.global_rotation.y - yaw, -PI, PI))))
		_keys_up()
	pt.check(turned[1] < turned[0] * 0.92, "and turns wider: %.0f deg against %.0f" % [turned[1], turned[0]])


func _wheel() -> void:
	var w := y.wheel
	await pt.place_player(p, w.global_position + Vector3(-1.0, 0.0, 1.0), 0.0)
	await pt.look_at_point(p, w.global_position)
	await pt.wait(0.15)
	await pt.tap(KEY_E)
	await pt.place_player(p, Vector3(-1.5, SledgeYard.height(-1.5, -55) + 0.1, -55), PI + 0.3)
	await pt.wait(0.8)
	await pt.tap(KEY_G)
	await pt.wait(2.0)
	await _over(w.global_position + Vector3(-4, 1.5, 1), w.global_position)
	await pt.shot("l13_wheel")
	p.cam.current = true
	var ran := 2.0
	while ran < 50.0 and (ran < 12.0 or w.linear_velocity.length() > 0.3):      # it may roll 40 s (SpareWheel), then it has to lie
		await pt.wait(0.5)
		ran += 0.5
	pt.log_line("the thrown wheel lies at %s after %.0f s, %.2f m/s" % [w.global_position, ran, w.linear_velocity.length()])
	pt.check(w.global_position.z > -25.0, "thrown down the hill by itself the wheel rolls on")
	pt.check(w.linear_velocity.length() < 0.5 and w.global_position.y > Landscape.ground(w.global_position.x, w.global_position.z) - 0.2, "and lies down in the end")


func _crash() -> void:
	# straight at a tree, and at the wall
	var tree: Node3D = null
	for n in y.get_children():
		if n.name.begins_with("Tree") and n.has_node("Trunk") and n.position.z > -45 and n.position.z < 10 and absf(n.position.x) < 30:
			tree = n
			break
	for at: Vector3 in [tree.position, Vector3(4, 0, 60.6)]:
		await _again()
		await _sit_p1()
		await _sit_p2()
		var from := at - Vector3(0, 0, 4.0)
		s.put(Transform3D(Basis(Vector3.UP, PI), Vector3(from.x, SledgeYard.height(from.x, from.z) + 0.1, from.z)))
		s.linear_velocity = Vector3(0, 0, 10.0)
		s._was = s.linear_velocity
		var n := 0
		while p.bench != null and n < 240:
			n += 1
			if n % 4 == 0 and n < 80:
				pt.log_line("  z %.2f, %.2f over the snow, v %s, on the snow %s" % [s.global_position.z, s.global_position.y - Landscape.ground(s.global_position.x, s.global_position.z), s.linear_velocity.snapped(Vector3.ONE * 0.1), s.grounded])
			await pt.get_tree().physics_frame
		pt.check(p.bench == null and q.bench == null, "a hard hit throws both off")
		await pt.wait(0.15)
		await _over(p.global_position + Vector3(-4.5, 2.4, -3.0), p.global_position)
		await pt.shot("l13_crash%d" % int(at.z))
		p.cam.current = true
		n = 0
		while (p.knocked_t > 0.0 or q.knocked_t > 0.0) and n < 400:
			n += 1
			await pt.get_tree().physics_frame
		pt.check(n < 180, "both up again within %.1f s" % (n / 60.0 + 0.3))
		for pl: PlayerRig in [p, q]:
			var g := Landscape.ground(pl.global_position.x, pl.global_position.z)
			pt.check(pl.global_position.y > g - 0.15 and pl.global_position.y < g + 2.5, "P%d stands on the snow (%.2f m)" % [pl.index + 1, pl.global_position.y - g])
		var was := p.global_position
		var far := 0.0
		for way: Key in [KEY_S, KEY_W]:          # back, then forward: the wall may stand right behind him
			_hold(way, true)
			await pt.wait(0.8)
			_keys_up()
			far = maxf(far, p.global_position.distance_to(was))
			was = p.global_position
		pt.log_line("  walked from %s to %s, knocked %.2f, bench %s, touches %s" % [was, p.global_position, p.knocked_t, p.bench, range(p.get_slide_collision_count()).map(func(i): return p.get_slide_collision(i).get_collider().name)])
		pt.check(far > 1.0, "and can walk (%.1f m)" % far)


func _many() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var home := 0
	var fell := 0
	var lost := 0
	var stuck := 0
	var times := []
	for k in 20:
		await _again()
		if k % 5 == 4:
			s.tie(y.wheel)
		await _sit_p1()
		if k % 3 == 1:
			await _sit_p2()
		if k % 2 == 1:
			_set_going(rng.randf_range(2, 7))
		var r := await _down_run(40.0, rng.randf_range(-4.5, 4.5), "", false, rng.randf_range(0.05, 0.5))
		var n := 0
		while (p.knocked_t > 0.0 or q.knocked_t > 0.0) and n < 400:
			n += 1
			await pt.get_tree().physics_frame
		stuck += int(n > 180)
		await pt.wait(1.0)
		var at := s.global_position
		var gone := absf(at.x) > 100 or at.z < -110 or at.z > 118 or at.y < SledgeYard.height(at.x, at.z) - 0.4 or at.y > SledgeYard.height(at.x, at.z) + 2.5
		lost += int(gone)
		fell += int(r["fell"])
		home += int(r["end"])
		if r["end"]:
			times.append(snappedf(r["t"], 0.1))
		pt.log_line("run %d: %s, top %.1f, off %.1f, at %s" % [k + 1, "down" if r["end"] else ("FELL OFF" if r["fell"] else "not down"), r["top"], r["off"], at.snapped(Vector3.ONE * 0.1)])
	pt.log_line("20 runs: %d down, %d thrown off, times %s" % [home, fell, times])
	pt.check(lost == 0, "20 varied runs, the sledge never left the world")
	pt.check(stuck == 0, "nobody lay longer than 3 s")
	pt.check(home >= 12, "most of them get down (%d)" % home)


## The shovel: heap a ramp up on the run, ride over it; a steep one met square bursts and nobody is hurt.
func _bank() -> void:
	await pt.place_player(p, y.shovel.global_position + Vector3(-1.0, 0.05, 1.0), 0.0)
	await pt.look_at_point(p, y.shovel.global_position)
	await pt.wait(0.15)
	pt.log_line("at the shovel: '%s'" % p.prompt_text)
	await pt.tap(KEY_E)
	pt.check(p.held == y.shovel, "P1 has the shovel")
	for turned in [false, true]:
		var z := -30.0
		var spot := Vector3(SledgeYard.run_x(z), SledgeYard.height(SledgeYard.run_x(z), z), z)
		var f := Vector3(SledgeYard.run_dx(z), 0, 1).normalized() * (-1.0 if turned else 1.0)
		var stand := spot - f * 1.9
		await pt.place_player(p, Vector3(stand.x, SledgeYard.height(stand.x, stand.z) + 0.1, stand.z), 0.0)
		await pt.wait(0.5)
		await pt.look_at_point(p, spot)
		await pt.wait(0.1)
		if not turned:
			pt.log_line("the shovel over the snow: '%s'" % p.prompt_text)
		await pt.hold_physics(KEY_E, 1.8)
		var heaps := y.get_tree().get_nodes_in_group("snow_bank")
		pt.check(heaps.size() == 1 and heaps[0].tall > 0.7, "holding E heaps the snow up (%s)" % [heaps.map(func(h): return snappedf(h.tall, 0.01))])
		if heaps.is_empty():
			return
		await _over(spot + Vector3(-5, 1.8, 2.5), spot + Vector3.UP * 0.4)
		await pt.shot("l13_bank%d" % int(turned))
		p.cam.current = true
		await _sit_p2()
		var start := spot - Vector3(SledgeYard.run_dx(z), 0, 1).normalized() * 6.0
		s.put(Transform3D(Basis.looking_at(Vector3(spot.x - start.x, 0, spot.z - start.z)), Vector3(start.x, SledgeYard.height(start.x, start.z) + 0.1, start.z)))
		s.linear_velocity = -s.global_basis.z * 9.0
		s._was = s.linear_velocity
		await pt.place_player(p, stand + Vector3(7, 2, 0), 0.0)
		var air := 0.0
		var near := INF
		for i in 80:
			await pt.get_tree().physics_frame
			near = minf(near, Vector2(s.global_position.x - spot.x, s.global_position.z - spot.z).length())
			if s.global_position.z < -20.0:          # before the run's own jump
				air = maxf(air, s.air_t)
		pt.check(near < 0.8, "it met the heap in the middle (%.2f m)" % near)
		var left := y.get_tree().get_nodes_in_group("snow_bank").size()
		pt.log_line("%s: %.2f s in the air, heaps left %d, %.1f m/s, rider %s" % ["from its steep side" if turned else "up the ramp", air, left, s.linear_velocity.length(), "on" if q in s.riders else "off"])
		if turned:
			pt.check(left == 0 and q in s.riders, "a heap met square bursts, still sitting")
		else:
			pt.check(air > 0.3 and q in s.riders, "the heap is a ramp: it flies")
		if q in s.riders:
			await pt.pad_tap(JOY_BUTTON_Y)
			await pt.wait(1.4)
		for h in y.get_tree().get_nodes_in_group("snow_bank"):
			h.queue_free()
		s.put(s.home)


## What the hollow answers: the tree's snow, the crows, the shape in the snow, the snow on the head, the van.
func _react() -> void:
	var a := y.answers
	var tree: Node3D = null
	for t in a.trees:
		if t.position.z > -45 and t.position.z < 12 and absf(t.position.x) < 30:
			tree = t
			break
	var had: Dictionary = a.done.duplicate()       # the crashes of the parts before count on
	pt.check(tree.get_node("SnowCap").visible, "after R the tree has its snow again")
	await _sit_p1()
	var from := tree.position - Vector3(0, 0, 4.0)
	s.put(Transform3D(Basis(Vector3.UP, PI), Vector3(from.x, SledgeYard.height(from.x, from.z) + 0.1, from.z)))
	s.linear_velocity = Vector3(0, 0, 10.0)
	s._was = s.linear_velocity
	await _over(tree.position + Vector3(-9, 4.0, -7.0), tree.position + Vector3.UP * 2.0)
	await pt.wait(0.95)
	await pt.shot("l13_tree_snow")
	pt.check(not tree.get_node("SnowCap").visible and a.done["tree"] == had["tree"] + 1, "a tree that is hit drops its snow")
	pt.check(a.done["crows"] == had["crows"] + 1, "the crows go up")
	await pt.wait(1.1)
	pt.check(a.done["hole"] > had["hole"] and a.done["head"] > had["head"], "a shape in the snow (%d) and snow on the head (%d)" % [a.done["hole"] - had["hole"], a.done["head"] - had["head"]])
	await _over(p.global_position + Vector3(-2.2, 2.6, -2.6), p.global_position + Vector3.UP * 0.7)
	await pt.shot("l13_shape")
	p.cam.current = true
	await pt.wait(7.0)
	pt.check(a._heads.is_empty() and a.holes.size() >= 1, "the snow slid off by itself, the shape stays")
	# the empty sledge into the van
	var van: Camper = pt.boot.camper
	var side := van.global_transform * Vector3(-4.5, 0, 0)
	s.put(Transform3D(Basis.looking_at(van.global_basis.x, Vector3.UP), Vector3(side.x, SledgeYard.height(side.x, side.z) + 0.1, side.z)))
	s.linear_velocity = -s.global_basis.z * 8.0
	s._was = s.linear_velocity
	var tilt := 0.0
	for i in 70:
		await pt.get_tree().physics_frame
		if i % 6 == 0 and i < 50:
			pt.log_line("  van: sledge %s in its frame, %.1f m/s, frozen %s, hits %d" % [van.to_local(s.global_position).snapped(Vector3.ONE * 0.01), s.linear_velocity.length(), van.freeze, a.done["van"]])
		tilt = maxf(tilt, rad_to_deg(van.global_basis.y.angle_to(Vector3.UP)))
	await _over(van.global_position + Vector3(-7, 2.5, 7), van.global_position)
	await pt.shot("l13_van")
	pt.check(a.done["van"] > had["van"] and tilt > 0.8, "the empty sledge rocks the van (%.1f degrees)" % tilt)


## Getting off anywhere: feet on the snow, never in it.
func _off() -> void:
	var worst := 0.0
	for at: Vector2 in [Vector2(-1.7, 48.1), Vector2(-1, 46), Vector2(3, 41), Vector2(0, 52), Vector2(-11, -38), Vector2(11, 4), Vector2(1, -16), Vector2(-25, -10), Vector2(9, 44)]:
		s.put(Transform3D(Basis(Vector3.UP, 1.1), Vector3(at.x, SledgeYard.height(at.x, at.y) + 0.06, at.y)))
		await pt.wait(0.2)
		await _sit_p1()
		_hold(KEY_S, true)
		await pt.wait(0.4)
		_hold(KEY_S, false)
		await pt.tap(KEY_F)
		var line := ""
		for i in 40:
			await pt.get_tree().physics_frame
			var h := p.global_position.y - Landscape.ground(p.global_position.x, p.global_position.z)
			worst = minf(worst, h)
			if i % 8 == 0:
				line += " %.2f%s" % [h, "" if p.is_on_floor() else "*"]
		pt.log_line("off at %s:%s  sledge %.2f" % [at, line, s.global_position.y - Landscape.ground(s.global_position.x, s.global_position.z)])
	pt.check(worst > -0.08, "getting off, his feet never sink in (%.2f m)" % worst)


## PART=film with ENGINE_ARGS="--write-movie <file>.avi --fixed-fps 30": left the rider's eyes, right from outside.
func _film() -> void:
	var out := Camera3D.new()
	out.far = 1500.0
	out.fov = 58.0
	pt.boot.viewports[1].add_child(out)
	out.current = true
	var follow := func() -> void:
		var v := s.linear_velocity
		v.y = 0.0
		var side := (v.normalized() if v.length() > 1.5 else -s.global_basis.z).cross(Vector3.UP)
		var want := s.global_position - side * 6.0 + Vector3.UP * 2.0 + v * 0.10
		want.y = maxf(want.y, Landscape.ground(want.x, want.z) + 1.2)
		out.global_position = out.global_position.lerp(want, 0.10) if out.global_position.distance_to(want) < 30.0 else want
		out.look_at(s.global_position + Vector3.UP * 0.5)
	pt.get_tree().physics_frame.connect(follow)
	await _sit_p1()
	await _down_run()
	await pt.wait(1.0)
	await _again()
	await _two()
	await pt.wait(1.0)
	pt.get_tree().physics_frame.disconnect(follow)
	q.cam.current = true


func _fps() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await _sit_p1()
	await _sit_p2()
	var n0 := Engine.get_frames_drawn()
	var t0 := Time.get_ticks_usec()
	var draws := 0.0
	await _down_run(20.0)
	draws = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	pt.log_line("fps over a ride, both views: %.0f (window %s, %d draws)" % [(Engine.get_frames_drawn() - n0) * 1e6 / (Time.get_ticks_usec() - t0), DisplayServer.window_get_size(), draws])
