extends RefCounted
## The toll booth gone mad (toys/TollBooth): one and then the other plays it with real keys and a real pad.
## 1 the swap (a coin opens the other lane), the crank, the shoulder, a bonk, a bar on a roof; 2 the plugs swapped back;
## 3 the van through: paid for by somebody else; 4 rammed. Only by name: WRONG (through with the fault left in), BOOTH.
## Each rule with its fault put back (--plant=): toll_straight (a coin opens its own lane from the start: HANDS),
## toll_ghost (the bar falls through heads: HANDS), toll_lever (BOOTH), toll_blind (cars do not see the van: PLUGS),
## toll_steel (the bar never breaks: RAM).

var pt: PlayTest
var y
var p: PlayerRig
var q: PlayerRig
var c: Camper


func run(pt_: PlayTest) -> void:
	pt = pt_
	pt.check(pt.boot.gym == "toy_toll", "the small map is up")
	y = pt.boot.world.get_node("TollBooth")
	p = pt.p1()
	q = pt.p2()
	c = pt.camper()
	pt.plain_e = true
	await pt.p2_pad()
	await pt.wait(1.0)
	pt.get_tree().physics_frame.connect(_overlaps)
	await pt.shot("r3_toll_start")
	pt.check(y.first(0).z < 5.0 and y.bars[0].a < 1.0 and y.bars[1].a < 1.0, "both queues stand before closed bars")
	# each part stands alone, side by side: r3_toll:TOLL=HANDS r3_toll:TOLL=PLUGS r3_toll:TOLL=RAM
	var only := OS.get_environment("TOLL")
	if only in ["", "HANDS"]:
		await _hands()
	if only in ["", "PLUGS"]:
		await _plugs()
	if only == "WRONG":
		await _wrong_lane()
	if only == "BOOTH":
		await _booth()
	if only in ["", "RAM"]:
		await _ram()
	pt.check(_worst < 0.0, "no car was ever in another one, the van or a player (%s)" % _worst_who)
	pt.get_tree().physics_frame.disconnect(_overlaps)


func _hands() -> void:
	# --- a coin in the left lane, by P1
	var was: TrafficCar = y.first(1)
	await _walk(p, Vector3(1.6, 0, 7.9))
	await _walk(p, Vector3(1.6, 0, 2.6))
	await _walk(p, Vector3(-0.1, 0, 1.5))
	await _press(p, _slot(0))
	await pt.until(func() -> bool: return y.bars[1].a > 60.0 or y.bars[0].a > 60.0, 3.0)
	pt.check(y.bars[1].a > 60.0 and y.bars[0].a < 1.0, "paid left: the right bar goes up (%.0f / %.0f)" % [y.bars[0].a, y.bars[1].a])
	await pt.look_at_point(p, y.to_global(Vector3(3.5, 1.6, 1.0)))
	await pt.shot("r3_toll_wrong")
	await pt.until(func() -> bool: return y.first(1) != was, 7.0)
	pt.check(y.first(1) != was, "the one on the right drives off on somebody else's coin")
	await pt.until(func() -> bool: return y.bars[1].a < 1.0, 14.0)
	pt.check(y.bars[1].a < 1.0 and not y.trust[0] and not y.trust[1], "it comes down again, nobody trusts the machine")

	# --- the crank, by P1, and it sinks when let go
	was = y.first(0)
	await _walk(p, Vector3(-0.15, 0, 0.5))
	await pt.look_at_point(p, _crank(0))
	pt.check(p.prompt_text.contains("crank"), "the crank is in reach: '%s'" % p.prompt_text)
	pt.key(KEY_E, true)
	await pt.until(func() -> bool: return y.bars[0].a > 70.0, 6.0)
	var top: float = y.bars[0].a
	await pt.until(func() -> bool: return y.first(0) != was, 7.0)
	pt.key(KEY_E, false)
	pt.check(top > 70.0 and y.first(0) != was, "cranked up to %.0f, the first on the left is through" % top)
	await pt.until(func() -> bool: return y.bars[0].a < 1.0, 12.0)
	pt.check(y.bars[0].a < 1.0, "let go, it sinks")

	# --- a bar on the head: P2 stands under the right one while P1 pays left
	await _pad_walk(q, Vector3(1.6, 0, 7.9))
	await _pad_walk(q, Vector3(1.6, 0, 2.6))
	await _pad_walk(q, Vector3(0.9, 0, 0.6))
	await _walk(p, Vector3(-0.1, 0, 1.5))
	await _press(p, _slot(0))
	await pt.until(func() -> bool: return y.bars[1].a > 70.0, 4.0)
	await _pad_walk(q, Vector3(1.95, 0, -0.28), 0.2)
	await pt.look_at_point(q, y.to_global(Vector3(3.5, 1.5, 3.0)))
	await pt.until(func() -> bool: return y.bonks > 0, 14.0)
	pt.check(y.bonks > 0, "the bar comes down on P2's head")
	await pt.shot("r3_toll_bonk")
	await _pad_walk(q, Vector3(1.95, 0, -2.2))
	await pt.until(func() -> bool: return y.bars[1].a < 1.0, 8.0)

	# --- the shoulder, by P2 with the pad: nearer to the post, higher
	was = y.first(1)
	await _pad_walk(q, Vector3(3.6, 0, -1.3))
	await pt.look_at_point(q, y.to_global(Vector3(3.6, 1.0, -0.28)))
	pt.check(q.prompt_text.contains("shoulder"), "P2 can take the bar: '%s'" % q.prompt_text)
	await pt.pad_tap(JOY_BUTTON_X)
	await pt.physics_frames(30)
	var low: float = y.bars[1].a
	await _pad_walk(q, Vector3(4.95, 0, -0.9), 0.25)
	await pt.physics_frames(40)
	pt.check(y.bars[1].bearer == q and y.bars[1].a > low + 20.0, "on the shoulder: %.0f, by the post %.0f" % [low, y.bars[1].a])
	await pt.until(func() -> bool: return y.first(1) != was, 10.0)
	pt.check(y.first(1) != was, "one drives through under it")
	await pt.shot("r3_toll_shoulder")
	await pt.pad_tap(JOY_BUTTON_X)
	await pt.physics_frames(5)
	pt.check(y.bars[1].bearer == null, "and is let go")


## The plugs: P2 in the booth, P1 at the left machine.
func _plugs() -> void:
	if y.to_local(q.global_position).z < 4.0:
		await _pad_walk(q, Vector3(5.0, 0, -2.5))
		await _pad_walk(q, Vector3(0.0, 0, -2.5))
		await _pad_walk(q, Vector3(0.0, 0, 1.0))
		await _pad_walk(q, Vector3(1.55, 0, 2.6))
		await _pad_walk(q, Vector3(1.55, 0, 7.9))
	# in by the door at the back
	await _pad_walk(q, Vector3(0.0, 0, 7.9))
	await _pad_walk(q, Vector3(0.0, 0, 5.0))
	if y.to_local(p.global_position).z > 4.0:
		await _walk(p, Vector3(1.6, 0, 7.9))
		await _walk(p, Vector3(1.6, 0, 2.6))
	await _walk(p, Vector3(-0.1, 0, 1.5))
	await pt.look_at_point(q, y.board.to_global(Vector3.ZERO))
	await pt.shot("r3_toll_board")
	await _press(q, _sock(0))
	pt.check(y.socket_of == [1, -1], "the left plug is out: %s" % [y.socket_of])
	await _press(q, _sock(1))
	pt.check(y.socket_of == [-1, -1] and y.hands[q].size() == 2, "both in P2's hands")
	await pt.shot("r3_toll_plugs")
	# black first: it belongs on the right
	await _press(q, _sock(1))
	await _press(q, _sock(0))
	pt.check(y.socket_of == [0, 1], "black right, white left: %s" % [y.socket_of])
	if y.socket_of != [0, 1]:
		return                       # nothing after this can work: no waiting for it

	# --- now a coin opens its own bar, and the rest follows by itself
	await pt.until(func() -> bool: return y.bars[0].a < 1.0 and y.bars[0].motor <= 0.0, 10.0)
	await _press(p, _slot(0))
	await pt.until(func() -> bool: return y.bars[0].a > 60.0, 3.0)
	pt.check(y.bars[0].a > 60.0 and y.bars[1].a < 1.0, "paid left: the left bar goes up")
	await pt.until(func() -> bool: return y.trust[0], 3.0)
	pt.check(y.trust[0], "the drivers on the left trust it again")

	# --- the van, driven by P1 behind the last one; somebody in the queue pays
	await pt.seat_p1_driver()
	await pt.engine_on()
	await _drive_to(5.0)
	pt.log_line("the van at the bar: z %.1f" % y.to_local(c.global_position).z)
	await pt.until(func() -> bool: return y.treated > 0, 25.0)
	pt.check(y.treated > 0, "the next driver pays for the van")
	await pt.until(func() -> bool: return y.bars[0].a > 70.0, 6.0)
	await pt.shot("r3_toll_treat")
	await _drive_to(-16.0)
	pt.check(y.through == 1 and y.rammed == 0, "the van is through (%d), nothing broken (%d)" % [y.through, y.rammed])


## Nothing repaired: P2 pays in the right lane for each one on the left, the van too, P1 drives.
func _wrong_lane() -> void:
	await pt.seat_p1_driver()
	await pt.engine_on()
	await _pad_walk(q, Vector3(1.6, 0, 7.9))
	await _pad_walk(q, Vector3(1.6, 0, 2.6))
	await _pad_walk(q, Vector3(0.85, 0, 0.6))
	await _pad_walk(q, Vector3(0.85, 0, -2.5))
	await _pad_walk(q, Vector3(6.6, 0, -2.5))
	await _pad_walk(q, Vector3(6.6, 0, 2.3))
	for k in 2:
		var was: TrafficCar = y.first(0)
		await _press(q, _slot(1))
		await pt.until(func() -> bool: return y.first(0) != was, 8.0)
		await pt.until(func() -> bool: return y.bars[0].a < 1.0, 10.0)
	# gently against the closed bar: it holds
	await _drive_to(2.0, 9.0)
	var z: float = y.to_local(c.global_position).z
	pt.key(KEY_W, true)
	await pt.physics_frames(120)
	pt.key(KEY_W, false)
	# the low bonnet goes in under it, the windscreen stands against it: 2.7
	var z2: float = y.to_local(c.global_position).z
	pt.check(z2 > 2.3 and z < 4.6 and absf(z - z2) < 0.15 and y.rammed == 0, "pushed gently the bar holds the van (z %.2f, after 2 s more %.2f)" % [z, z2])
	await _press(q, _slot(1))
	await pt.until(func() -> bool: return y.bars[0].a > 70.0, 4.0)
	await pt.shot("r3_toll_wronglane")
	await _drive_to(-9.0)
	pt.check(y.through == 1 and y.rammed == 0 and y.socket_of == [1, 0], "through with the plugs still wrong, %d coins in the other lane" % y.coins)


## P2 in the booth with the lever and the microphone, P1 outside with the coins and his head.
func _booth() -> void:
	await _pad_walk(q, Vector3(0.0, 0, 7.9))
	await _pad_walk(q, Vector3(0.0, 0, 5.0))
	await _walk(p, Vector3(1.6, 0, 7.9))
	await _walk(p, Vector3(1.6, 0, 2.6))
	await _walk(p, Vector3(-0.1, 0, 1.5))
	await pt.look_at_point(q, y.to_global(Vector3(-3.0, 1.1, 2.5)))
	await pt.shot("r3_toll_window")
	var mic: Node3D = y.get_node("Booth").find_child("Mic", true, false)
	await _press(q, mic.global_position)
	await pt.wait(1.0)
	pt.check(y._count.get("voice", 0) == 1 and CarBubble.of(y.first(1)) != null, "spoken to the left, the one on the right answers")
	var lever: Node3D = y.get_node("Booth").find_child("LeverArea0", true, false)
	await pt.look_at_point(q, lever.global_position)
	pt.check(q.prompt_text.contains("Hold"), "the lever is in reach: '%s'" % q.prompt_text)
	pt.pad_button(JOY_BUTTON_X, true)
	await pt.wait(1.0)
	pt.check(y.bars[0].a < 1.0 and y.bars[1].a < 1.0, "the lever alone opens nothing")
	await _press(p, _slot(0))
	await pt.wait(10.0)
	pt.check(y.bars[1].a > 70.0, "held, the bar stays up after the coin's time (%.0f)" % y.bars[1].a)
	pt.pad_button(JOY_BUTTON_X, false)
	await pt.until(func() -> bool: return y.bars[1].a < 1.0, 14.0)
	pt.check(y.bars[1].a < 1.0, "let go, it comes down")
	# his head against the machine: that counts for a coin too
	var had: int = y.coins
	await pt.look_at_point(p, _slot(0))
	p.headbutt()
	await pt.wait(0.8)
	pt.check(y.coins == had + 1, "a head-butt pays as well")
	for k in 3:
		await _press(p, _slot(0))
	await pt.wait(0.5)
	pt.check(y._count.get("jackpot", 0) == 1, "the fifth coin: it pours out")
	await pt.look_at_point(p, y.to_global(Vector3(-2.0, 0.0, 2.3)))
	await pt.shot("r3_toll_jackpot")


## At the bar with a run-up. (The place for it is made by code: the queue moved back, the van put at 30 m.)
func _ram() -> void:
	await pt.seat_p1_driver()
	await pt.engine_on()
	for o in y.cars:
		if o.lane == 0 and o.z > 0.0:
			o.z = 70.0 + 9.0 * y.cars.find(o)
	c.global_transform = Transform3D(Basis(), Vector3(y.LANE[0], 0.8, 30.0))
	c.linear_velocity = Vector3.ZERO
	c.reset_physics_interpolation()
	y.bars[0].motor = 0.0
	await pt.wait(1.0)
	pt.key(KEY_W, true)
	await pt.until(func() -> bool: return y.rammed > 0 or c.global_position.z < -12.0, 12.0)
	await pt.physics_frames(12)
	await pt.shot("r3_toll_ram")
	if y.rammed == 0:
		pt.key(KEY_W, false)
		pt.check(false, "at speed the bar snaps")
		return
	await pt.until(func() -> bool: return c.global_position.z < -14.0, 5.0)
	pt.key(KEY_W, false)
	pt.check(y.rammed == 1 and c.global_position.z < -8.0, "at speed the bar snaps and the van goes on (z %.1f)" % c.global_position.z)
	pt.check(y._siren > 0.0 and y.bars[0].hang != null, "siren, and the rest hangs on a string")
	await pt.obs_shot("r3_toll_after", y.to_global(Vector3(-4.5, 1.7, -5.5)), y.to_global(Vector3(-1.2, 1.0, 0)))
	var n: int = y.cars.filter(func(o) -> bool: return o.lane == 0 and o.z < 0.0).size()
	await pt.wait(14.0)
	pt.check(y.cars.filter(func(o) -> bool: return o.lane == 0 and (o.z < 0.0 or o.round > 0)).size() > n, "the queue streams through the broken bar")


var _worst := -1.0
var _worst_who := "none"


## Cars, van and players as boxes on the ground: never one in another.
func _overlaps() -> void:
	for a in y.cars:
		if absf(a.z) > 90.0:
			continue
		for b in y.cars:
			if a != b and a.lane == b.lane and absf(a.z - b.z) < a.body_half + b.body_half:
				_bad("%s in %s" % [a.name, b.name])
		for who: PlayerRig in [p, q]:
			var l: Vector3 = y.to_local(who.global_position)
			if who.seat == null and absf(l.x - y.LANE[a.lane]) < a.half_width + 0.1 and absf(l.z - a.z) < a.body_half + 0.1:
				_bad("P%d in %s" % [who.index + 1, a.name])
		var v: Vector3 = y.to_local(c.global_position)
		if absf(v.x - y.LANE[a.lane]) < a.half_width + 1.0 and absf(v.z - 0.5 - a.z) < a.body_half + 3.3:
			_bad("the van in %s, %.1f / %.1f" % [a.name, v.z, a.z])


func _bad(what: String) -> void:
	if _worst < 0.0:
		_worst = 1.0
		_worst_who = what
		pt.log_line("OVERLAP %s" % what)


func _slot(k: int) -> Vector3:
	return y.to_global(Vector3(y.LANE[k] + y.PIVOT + 0.1, 1.05, y.SLOT_Z))


func _crank(k: int) -> Vector3:
	return y.to_global(Vector3(y.LANE[k] + y.PIVOT + 0.48, 0.98, 0))


func _sock(s: int) -> Vector3:
	return y.board.to_global(y._socket(s) + Vector3(-0.1, 0, 0))


func _walk(who: PlayerRig, to: Vector3, arrive := 0.3) -> void:
	pt.check(await pt.walk_to(who, y.to_global(to), "toll", arrive, 15.0), "P%d gets to %s" % [who.index + 1, to])


func _pad_walk(who: PlayerRig, to: Vector3, arrive := 0.35) -> void:
	pt.check(await pt.pad_walk_to(who, y.to_global(to), arrive, 15.0), "P%d gets to %s" % [who.index + 1, to])


func _press(who: PlayerRig, at: Vector3) -> void:
	await pt.look_at_point(who, at)
	pt.log_line("P%d looks: '%s'" % [who.index + 1, who.prompt_text])
	if who == p:
		await pt.tap(KEY_E)
	else:
		await pt.pad_tap(JOY_BUTTON_X)


## Forward in the lane behind whoever is before it, to this z: W, and S to stop.
func _drive_to(z: float, most := 30.0) -> void:
	var t := 0.0
	while t < most:
		await pt.physics_frames(1)
		t += 1.0 / 60.0
		var l: Vector3 = y.to_local(c.global_position)
		if l.z <= z:
			break
		var room := l.z - z
		for o in y.cars:
			if o.lane == 0 and o.z < l.z:
				room = minf(room, l.z - 3.1 - o.z - o.body_half - 1.5)
		var v := -c.linear_velocity.z
		var want := clampf(room * 0.7, 0.0, 3.4)
		pt.key(KEY_W, v < want - 0.2)
		pt.key(KEY_S, v > want + 0.5 and v > 0.3)
	pt.key(KEY_W, false)
	pt.key(KEY_S, true)
	await pt.until(func() -> bool: return c.linear_velocity.length() < 0.25, 4.0)
	pt.key(KEY_S, false)
