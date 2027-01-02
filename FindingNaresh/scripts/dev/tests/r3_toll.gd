extends RefCounted
## The toll booth gone mad (toys/TollBooth): one and then the other plays it with real keys and a real pad.
## 1 the swap (a coin opens the other lane), the crank, the shoulder, a bonk, a bar on a roof; 2 the plugs swapped back;
## 3 the van through: paid for by somebody else; 4 rammed. Only by name: WRONG (through with the fault left in), BOOTH.
## Each rule with its fault put back (--plant=): toll_straight (a coin opens its own lane from the start: HANDS),
## toll_ghost (the bar falls through heads: HANDS), toll_lever (BOOTH), toll_blind (cars do not see the van: PLUGS),
## toll_steel (the bar never breaks: RAM).
## toy_toll_easy/r3_toll: dead machine, crank, van; :TOLL=SHOULDER the same with the bar on a shoulder.
## toy_toll_hard/r3_toll: the loose plug held, the plugs put right, the fuse and the kettle, the van; :TOLL=HEAVY the heavy bar.
## Their faults: toll_glued (the worn plug stays in), toll_nofuse, toll_light (HEAVY).

var pt: PlayTest
var y
var p: PlayerRig
var q: PlayerRig
var c: Camper


func run(pt_: PlayTest) -> void:
	pt = pt_
	pt.check(pt.boot.gym.begins_with("toy_toll"), "the small map is up")
	y = pt.boot.world.get_node("TollBooth")
	p = pt.p1()
	q = pt.p2()
	c = pt.camper()
	pt.plain_e = true
	await pt.p2_pad()
	await pt.wait(1.0)
	pt.get_tree().physics_frame.connect(_overlaps)
	await pt.shot("r3_toll_start")
	pt.check(y.first(0).z < 5.0 and y.bars.all(func(b) -> bool: return b.a < 1.0), "the queues stand before closed bars, level %d" % y.level)
	# each part stands alone, side by side: r3_toll:TOLL=HANDS r3_toll:TOLL=PLUGS r3_toll:TOLL=RAM
	var only := OS.get_environment("TOLL")
	var t0 := GameClock._ms
	if y.level == 0:
		if only == "SHOULDER":
			await _easy_shoulder()
		else:
			await _easy()
		only = "-"
	elif y.level == 2:
		if only == "HEAVY":
			await _heavy()
		else:
			await _hard()
		only = "-"
	# without a part: the booth, the plugs, the van, the ram; the others are in the list by name
	if only == "HANDS":
		await _hands()
	if only == "WRONG":
		await _wrong_lane()
	if only == "PAIR":
		await _pair()
	if only == "PAID":
		await _paid()
	if only in ["", "BOOTH"]:
		await _booth()
	if only in ["", "PLUGS"]:
		await _plugs()
	if only in ["", "RAM"]:
		await _ram()
	pt.check(_worst < 0.0, "no car was ever in another one, the van or a player (%s)" % _worst_who)
	pt.log_line("level %d played in %.0f s of game" % [y.level, (GameClock._ms - t0) / 1000.0])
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
	await _plugs_right()
	if y.socket_of == [0, 1]:
		await _van_treated()


func _plugs_right() -> void:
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


func _van_treated() -> void:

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


func _to_front(who: PlayerRig) -> void:
	for at: Vector3 in [Vector3(1.6, 0, 7.9), Vector3(1.6, 0, 2.6)]:
		if who == p: await _walk(who, at)
		else: await _pad_walk(who, at)


## Easy: the coin is for nothing, P2 turns the crank, P1 drives.
func _easy() -> void:
	await pt.seat_p1_driver()
	await pt.engine_on()
	await _to_front(q)
	await _pad_walk(q, Vector3(-0.1, 0, 1.5))
	await pt.look_at_point(q, _slot(0))
	await pt.shot("r3_toll_easy_slot")
	await _press(q, _slot(0))
	await pt.wait(2.0)
	pt.check(y.coins == 1 and y.bars[0].a < 1.0, "a coin: it falls through, nothing opens")
	await _pad_walk(q, Vector3(-0.15, 0, 0.5))
	await pt.look_at_point(q, _crank(0))
	pt.check(q.prompt_text.contains("crank"), "the crank: '%s'" % q.prompt_text)
	var was: TrafficCar = y.first(0)
	pt.pad_button(JOY_BUTTON_X, true)
	await pt.until(func() -> bool: return y.first(0) != was, 10.0)
	pt.check(y.first(0) != was, "cranked up, the first one drives")
	await _drive_to(4.0)
	await pt.shot("r3_toll_easy_crank")
	await _drive_to(-16.0)       # at -9 the next one stood behind it, under the bar: it rested on his roof, rightly
	pt.check(y.through == 1 and y.rammed == 0, "the van is through, nothing broken")
	pt.pad_button(JOY_BUTTON_X, false)
	await pt.until(func() -> bool: return y.bars[0].a < 1.0, 14.0)
	pt.check(y.bars[0].a < 1.0, "let go, it sinks")
	pt.check(y._count.get("bye easy", 0) >= 1, "the one behind asks who cranks for him now")
	# back in with P1
	await _pad_walk(q, Vector3(-0.3, 0, -2.5))
	pt.check(c.linear_velocity.length() < 0.5, "and the van waits for P2")


## Easy, another way: the bar on P2's shoulder, by the post, the van drives under it.
func _easy_shoulder() -> void:
	await pt.seat_p1_driver()
	await pt.engine_on()
	await _to_front(q)
	await _pad_walk(q, Vector3(0.6, 0, 0.6))
	await _pad_walk(q, Vector3(0.6, 0, -1.4))
	await _pad_walk(q, Vector3(-2.2, 0, -1.3))
	await pt.look_at_point(q, y.to_global(Vector3(-2.2, 1.0, -0.28)))
	await pt.pad_tap(JOY_BUTTON_X)
	var was: TrafficCar = y.first(0)
	await _pad_walk(q, Vector3(-1.6, 0, -0.8), 0.15)
	await pt.until(func() -> bool: return y.first(0) != was, 8.0)
	await _drive_to(4.0)
	await pt.shot("r3_toll_easy_shoulder")
	var hit := [false]                     # all the way through: two seconds later they are on their feet again
	var see := func() -> void: hit[0] = hit[0] or q.knocked_t > 0.0
	pt.get_tree().physics_frame.connect(see)
	await _drive_to(-9.0)
	pt.get_tree().physics_frame.disconnect(see)
	pt.check(y.through == 1 and y.rammed == 0 and y.bars[0].bearer == q, "the van is through under P2's shoulder (%.0f)" % y.bars[0].a)
	pt.check(not hit[0], "P2 was not run over")


## Hard: P2 in the booth, P1 outside from lane to lane.
func _hard() -> void:
	await _pad_walk(q, Vector3(0.0, 0, 7.9))
	await _pad_walk(q, Vector3(0.0, 0, 5.0))
	await _to_front(p)
	await _walk(p, Vector3(0.85, 0, 0.6))
	await _walk(p, Vector3(0.85, 0, -2.5))
	await _walk(p, Vector3(12.1, 0, -2.5))
	await _walk(p, Vector3(12.1, 0, 2.3))
	await pt.look_at_point(q, y.board.to_global(Vector3.ZERO))
	await pt.shot("r3_toll_hard_board")
	# the striped plug hangs down; in the white socket it opens the van's lane as long as it is held
	await _press(q, y.plugs[2].global_position + Vector3(-0.05, 0, 0))
	pt.check(y.hands.get(q, []) == [2], "the striped plug is in P2's hand")
	await pt.look_at_point(q, _sock(0))
	pt.pad_button(JOY_BUTTON_X, true)
	await pt.wait(3.5)
	pt.check(y.socket_of[2] == 0 and y.dropped == 0, "held, it stays in: %s" % [y.socket_of])
	await _press(p, _slot(2))
	await pt.wait(1.5)
	# iced up (16:03: the motor alone no longer opens it, somebody has to lift as well)
	pt.check(y.bars[0].a > 30.0 and y.bars[0].a < 37.0, "paid on the far right: the iced bar on the far left goes half up (%.0f)" % y.bars[0].a)
	pt.pad_button(JOY_BUTTON_X, false)
	await pt.until(func() -> bool: return y.dropped > 0, 5.0)
	pt.check(y.dropped == 1 and y.socket_of[2] == -1, "let go, it drops out")
	if y.dropped == 0:
		return
	await pt.until(func() -> bool: return y.bars[0].a < 1.0, 8.0)
	# white and black where they belong, the worn one left out: the lane to give up
	await _press(q, _sock(1))
	await _press(q, _sock(2))
	await _press(q, _sock(0))
	await _press(q, _sock(1))
	pt.check(y.socket_of == [0, 1, -1], "white and black are right: %s" % [y.socket_of])
	if y.socket_of != [0, 1, -1]:
		return
	await _walk(p, Vector3(12.1, 0, -2.5))
	await _pay_middle()
	pt.check(y.trust[1], "the middle lane runs")
	await _walk(p, Vector3(6.6, 0, -2.5))
	await _pay_left()
	# two lanes pay by themselves, the kettle is on: too much
	await pt.until(func() -> bool: return y.blown > 0, 30.0)
	pt.check(y.blown == 1 and not y.power, "two bars and the kettle: the fuse goes")
	if y.blown == 0:
		return
	await pt.wait(1.5)
	await pt.look_at_point(q, y._fuse.global_position)
	await pt.shot("r3_toll_hard_fuse")
	# the kettle off first: no current needed to see it; then the switch
	await _press(q, y._fuse.global_position)
	pt.check(y.power, "P2 pushes it up again")
	var kettle: Node3D = y.get_node("Booth").find_child("Kettle", true, false)
	await _press(q, kettle.global_position)
	pt.check(not y._kettle, "and takes the kettle off")
	await pt.until(func() -> bool: return y.bars[0].a < 1.0 and y.bars[1].a < 1.0, 15.0)
	if not y.trust[0]:
		await _press(p, _slot(0))
	await pt.wait(2.0)
	if not y.trust[1]:
		await _walk(p, Vector3(0.85, 0, 0.6))
		await _walk(p, Vector3(0.85, 0, -2.5))
		await _pay_middle()
	await pt.until(func() -> bool: return y.bars[0].motor > 0.0 and y.bars[1].motor > 0.0, 40.0)
	pt.check(y.bars[0].motor > 0.0 and y.bars[1].motor > 0.0 and y.power, "without tea both lanes run at once")
	pt.check(y.first(0).round == 0 and y.first(0).z > 2.0, "on the left nobody got through on the motor alone")
	# P2 out of the booth and under the iced bar, P1 into the van: shoulder and motor together
	await pt.seat_p1_driver()
	await pt.engine_on()
	await _pad_walk(q, Vector3(0.0, 0, 7.9))
	await _under_bar(q)
	pt.check(y.bars[0].bearer == q, "P2 has the iced bar")
	await _drive_to(5.0, 60.0)
	await pt.until(func() -> bool: return y.treated > 0, 20.0)
	pt.check(y.treated > 0, "the next driver pays for the van")
	await pt.until(func() -> bool: return y.bars[0].a > 70.0, 5.0)
	await pt.shot("r3_toll_hard_van")
	await _drive_to(-16.0)
	pt.check(y.through == 1 and y.rammed == 0 and y.blown == 1, "the van is through (fuse gone %d times)" % y.blown)
	pt.check(q.knocked_t <= 0.0, "P2 was not run over")


## From the front of the booth round the post, under the bar of lane 0 when it is down, then close to its post.
func _under_bar(who: PlayerRig) -> void:
	await _to_front(who)
	await _pad_walk(who, Vector3(0.6, 0, 0.6))
	await _pad_walk(who, Vector3(0.6, 0, -1.4))
	await _pad_walk(who, Vector3(-1.7, 0, -1.3), 0.2)
	await pt.until(func() -> bool: return y.bars[0].a < 1.0, 15.0)
	await pt.look_at_point(who, y.to_global(Vector3(-1.9, 1.0, -0.28)))
	pt.log_line("P2 looks: '%s'" % who.prompt_text)
	await pt.pad_tap(JOY_BUTTON_X)
	await _pad_walk(who, Vector3(-1.6, 0, -0.8), 0.15)


func _pay_middle() -> void:
	await _walk(p, Vector3(6.6, 0, -2.5))
	await _walk(p, Vector3(6.6, 0, 2.3))
	await _press(p, _slot(1))
	await pt.wait(2.0)


func _pay_left() -> void:
	await _walk(p, Vector3(0.85, 0, -2.5))
	await _walk(p, Vector3(0.85, 0, 0.6))
	await _walk(p, Vector3(-0.1, 0, 1.5))
	await _press(p, _slot(0))
	await pt.wait(2.0)


## Hard: the van's own bar is too heavy for one.
func _heavy() -> void:
	var was: TrafficCar = y.first(0)
	await _under_bar(q)
	await pt.wait(3.0)
	pt.check(y.bars[0].bearer == q and y.bars[0].a > 30.0 and y.bars[0].a < 36.0, "one gets it half up (%.0f)" % y.bars[0].a)
	pt.check(y.first(0) == was, "not enough for the one in front")
	# P1 from the other side: two shoulders do it, no current needed. Both stay until the two before the van are out.
	await _to_front(p)
	await _walk(p, Vector3(-0.1, 0, 1.5))
	await _walk(p, Vector3(-0.8, 0, 1.0), 0.2)
	await _walk(p, Vector3(-1.5, 0, 0.55), 0.2)
	await pt.look_at_point(p, y.bars[0].pivot.to_global(Vector3(-0.7, 0, 0)))
	pt.check(p.prompt_text.contains("friend"), "P1 can help: '%s'" % p.prompt_text)
	await pt.tap(KEY_E)
	await pt.until(func() -> bool: return y.bars[0].a > 60.0, 3.0)
	pt.check(y.bars[0].mate == p and y.bars[0].a > 60.0, "the two of them get it up (%.0f)" % y.bars[0].a)
	await pt.shot("r3_toll_hard_heavy")
	await pt.until(func() -> bool: return y.first(0) == null or y.first(0).z > 20.0, 25.0)
	pt.check(y.first(0).z > 20.0 and y.coins == 0, "both before the van drive out, nobody paid")
	# P1 lets go: too heavy for P2 alone again
	await pt.tap(KEY_E)
	await pt.wait(1.5)
	pt.check(y.bars[0].mate == null and y.bars[0].a < 37.0, "P1 lets go, it sinks half down on P2 (%.0f)" % y.bars[0].a)
	await pt.pad_tap(JOY_BUTTON_X)
	await _pad_walk(q, Vector3(0.0, 0, -2.5))
	# nobody left to lift while P1 drives: with a run-up through it
	await pt.seat_p1_driver()
	await pt.engine_on()
	pt.key(KEY_W, true)
	await pt.until(func() -> bool: return y.rammed > 0 or y.to_local(c.global_position).z < 2.0, 12.0)
	await pt.until(func() -> bool: return y.to_local(c.global_position).z < -6.0, 4.0)
	pt.key(KEY_W, false)
	pt.key(KEY_S, true)
	await pt.until(func() -> bool: return c.linear_velocity.length() < 0.25, 4.0)
	pt.key(KEY_S, false)
	pt.check(y.rammed == 1 and y.through == 1, "the van goes through the bar from where it stood")
	await pt.until(func() -> bool: return y.through == 1 and y.bars[0].hang != null, 2.0)
	pt.check(q.knocked_t <= 0.0, "P2 was not run over")


## Both pay at the same moment, the plugs still crossed: both bars go up, and neither driver may take it for his own coin.
func _pair() -> void:
	await _to_front(p)
	await _walk(p, Vector3(-0.1, 0, 1.5))
	await _to_front(q)
	await _pad_walk(q, Vector3(0.85, 0, 0.6))
	await _pad_walk(q, Vector3(0.85, 0, -2.5))
	await _pad_walk(q, Vector3(6.6, 0, -2.5))
	await _pad_walk(q, Vector3(6.6, 0, 2.3))
	await pt.look_at_point(p, _slot(0))
	await pt.look_at_point(q, _slot(1))
	pt.key(KEY_E, true)
	pt.pad_button(JOY_BUTTON_X, true)
	await pt.physics_frames(5)
	pt.key(KEY_E, false)
	pt.pad_button(JOY_BUTTON_X, false)
	await pt.until(func() -> bool: return y.bars[0].a > 60.0 and y.bars[1].a > 60.0, 4.0)
	pt.check(y.coins == 2 and y.bars[0].a > 60.0 and y.bars[1].a > 60.0, "two coins at once, both bars up")
	await pt.wait(2.0)
	pt.check(not y.trust[0] and not y.trust[1] and y._count.get("works", 0) == 0, "nobody takes it for repaired: %s" % [y.trust])


## He has paid, P1 stands before him until the bar is down again: he pays once more and drives.
func _paid() -> void:
	await _plugs_right()
	await pt.until(func() -> bool: return y.bars[0].a < 1.0 and y.bars[0].motor <= 0.0, 10.0)
	await _press(p, _slot(0))
	var was: TrafficCar = y.first(0)
	await pt.until(func() -> bool: return y.first(0) != was, 8.0)
	await _walk(p, Vector3(-0.8, 0, 1.0), 0.2)
	await _walk(p, Vector3(-3.3, 0, 0.55), 0.25)
	var next = y.first(0)
	await pt.until(func() -> bool: return next.paid, 20.0)
	pt.check(next.paid, "the next one pays by himself")
	await pt.until(func() -> bool: return y.bars[0].a > 60.0, 4.0)
	await pt.until(func() -> bool: return y.bars[0].a < 1.0, 15.0)
	pt.check(y.first(0) == next, "P1 stands in front of him until the bar is down")
	var had: int = y.coins
	await _walk(p, Vector3(-0.8, 0, 1.0), 0.3)
	await pt.until(func() -> bool: return next.z < -3.0, 15.0)
	pt.check(next.z < -3.0 and y.coins > had, "he pays again and is through (z %.1f)" % next.z)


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
	c.global_transform = Transform3D(Basis(), Vector3(y.lanes[0], 0.8, 30.0))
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
	pt.key(KEY_S, true)          # it is faster than the cars ahead: unbraked it ran into one from behind (join19, 2027-01-02)
	pt.check(y.rammed == 1 and c.global_position.z < -8.0, "at speed the bar snaps and the van goes on (z %.1f)" % c.global_position.z)
	pt.check(y._siren > 0.0 and y.bars[0].hang != null, "siren, and the rest hangs on a string")
	await pt.obs_shot("r3_toll_after", y.to_global(Vector3(-4.5, 1.7, -5.5)), y.to_global(Vector3(-1.2, 1.0, 0)))
	await pt.until(func() -> bool: return c.linear_velocity.length() < 0.25, 3.0)
	pt.key(KEY_S, false)
	# those that stand before the bar now: each of them has to get by it
	var before: Array = y.cars.filter(func(o) -> bool: return o.lane == 0 and o.z > 0.0)
	var rounds: Array = before.map(func(o) -> int: return o.round)
	var by := func() -> bool: return range(before.size()).all(func(i: int) -> bool: return before[i].z < 0.0 or before[i].round > rounds[i])
	await pt.until(by, 25.0)
	pt.check(before.size() > 0 and by.call(), "the %d before the broken bar all get by it" % before.size())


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
			if who.seat == null and absf(l.x - y.lanes[a.lane]) < a.half_width + 0.1 and absf(l.z - a.z) < a.body_half + 0.1:
				_bad("P%d in %s" % [who.index + 1, a.name])
		var v: Vector3 = y.to_local(c.global_position)
		if absf(v.x - y.lanes[a.lane]) < a.half_width + 1.0 and absf(v.z - 0.5 - a.z) < a.body_half + 3.3:
			_bad("the van in %s, %.1f / %.1f" % [a.name, v.z, a.z])


func _bad(what: String) -> void:
	if _worst < 0.0:
		_worst = 1.0
		_worst_who = what
		pt.log_line("OVERLAP %s" % what)


func _slot(k: int) -> Vector3:
	return y.to_global(Vector3(y.lanes[k] + y.PIVOT + 0.1, 1.05, y.SLOT_Z))


func _crank(k: int) -> Vector3:
	return y.to_global(Vector3(y.lanes[k] + y.PIVOT + 0.48, 0.98, 0))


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
