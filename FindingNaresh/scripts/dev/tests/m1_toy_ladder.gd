extends RefCounted

var l
var p: PlayerRig
var q: PlayerRig

func _both(pt, ticks: int, forward: bool) -> void:
	var k := KEY_W if forward else KEY_S
	pt.key(k,true)
	pt.pad_axis(JOY_AXIS_LEFT_Y,-1 if forward else 1)
	await pt.physics_frames(ticks)
	pt.key(k,false)
	pt.pad_axis(JOY_AXIS_LEFT_Y,0)
	await pt.physics_frames(10)
	_trace(pt)


func _trace(pt) -> void:
	pt.log_line("ladder %s span %s hands %d P %s Q %s [%s] [%s]" % [l.centre,l.axis,l.holders.size(),p.global_position,q.global_position,p.prompt_text,q.prompt_text])


func run(pt) -> void:
	l = pt.boot.world.get_node("LadderYard/OldLadder")
	p = pt.p1()
	q = pt.p2()
	await pt.p2_pad()
	await pt.physics_frames(30)
	await pt.look_at_point(p,Vector3(-2.2,0.05,0))
	await pt.look_at_point(q,Vector3(2.2,0.05,0))
	_trace(pt)
	await pt.shot("ladder_start")
	await pt.tap(KEY_E)
	await pt.pad_tap(JOY_BUTTON_X)
	await pt.physics_frames(30)
	_trace(pt)
	pt.check(p.held == l and q.held == l and l.centre.y > 0.85,"both lift their ends")
	if l.holders.size() != 2:
		return
	await pt.look_at_point(p,Vector3(-2.4,1.1,-4))
	await pt.look_at_point(q,Vector3(2.4,1.1,-4))
	await _both(pt,44,true)
	await pt.shot("ladder_shower")
	await pt.physics_frames(40)
	pt.check(l.bumps == 1 and l.caps.has(q) and not l.caps.has(p),"one trunk, snow on P2 only")
	await pt.look_at_point(p,q.global_position+Vector3.UP*1.7)
	await pt.shot("ladder_hat")
	await pt.physics_frames(38)
	await pt.look_at_point(p,p.global_position+Vector3(0,0.35,-2))
	await _both(pt,136,false)
	await pt.pad_tap(JOY_BUTTON_LEFT_SHOULDER)
	await pt.physics_frames(20)
	pt.check(l.holders == [p] and l.axis.y < -0.15,"P2 lets go, rail tips down")
	await pt.tap(KEY_X)
	await pt.physics_frames(30)
	_trace(pt)
	pt.check(l.deck.collision_layer == 1 and l.centre.z > 4 and l.centre.z < 10,"across the ditch")
	await pt.place_player(p,Vector3(-3,0.1,l.centre.z),-PI/2)
	await pt.look_at_point(p,l.centre)
	await pt.shot("ladder_bridge")
	pt.key(KEY_W,true)
	await pt.physics_frames(42)
	pt.check(absf(p.global_position.x)<0.6 and p.global_position.y > 0.08,"standing on the rungs over open air")
	await pt.physics_frames(42)
	pt.key(KEY_W,false)
	await pt.physics_frames(10)
	_trace(pt)
	pt.check(p.global_position.x > 2 and p.global_position.y >= -0.01 and l.caps.is_empty(),"crossed, snow slipped off")

	# Pull the bridge back, then turn the trailing end through the other player.
	await pt.place_player(p,Vector3(-2.4,0.1,l.centre.z+0.82),0)
	await pt.place_player(q,Vector3(2,0.1,l.centre.z-1.35),PI/2)
	await pt.look_at_point(p,Vector3(-2.4,0.05,l.centre.z))
	await pt.tap(KEY_E)
	await pt.physics_frames(32)
	var pivot := p.global_position
	for i in 24: # turns as a person does, not in one jump
		p.yaw += 0.037
		p.rotation.y = p.yaw
		await pt.physics_frames(1)
	_trace(pt)
	pt.check(l.bonks == 1 and q.knocked_t > 0 and p.global_position.distance_to(pivot)<0.05,"swing trips the partner without moving the carrier")
	await pt.shot("ladder_bonk")
	await pt.look_at_point(p,pivot+Vector3(-4,1,0))
	await pt.physics_frames(90)
	pt.check(q.knocked_t <= 0 and p.held == l,"partner gets back up")
	pt.key(KEY_D,true)
	await pt.physics_frames(44)
	pt.key(KEY_D,false)
	await pt.physics_frames(10)
	await pt.look_at_point(p,Vector3(-5.1,1.3,4))
	_trace(pt)
	await pt.tap(KEY_E)
	pt.check(l.leaning and p.held == null,"prop against pine")
	if not l.leaning:
		return
	await _up(pt,"pine")
	await pt.look_at_point(p,l.centre+l.axis*2.34)
	_trace(pt)
	await pt.tap(KEY_E)
	pt.check(p.ladder == l.climb,"back onto the rungs from the top")
	pt.key(KEY_S,true)
	for i in 200:
		await pt.physics_frames(1)
		if p.ladder == null and p.global_position.y < 0.2:
			break
	pt.key(KEY_S,false)
	await pt.physics_frames(10)
	pt.check(p.ladder == null and p.global_position.y < 0.2,"climb back down")
	await pt.look_at_point(p,l.climb.global_position+Vector3.UP*0.18)
	_trace(pt)
	await pt.tap(KEY_E)
	await pt.physics_frames(32)
	pt.check(p.held == l,"take down by foot")
	await pt.look_at_point(p,Vector3(-3.6,1,-1.6))
	pt.key(KEY_W,true)
	for i in 160:
		await pt.physics_frames(1)
		if p.global_position.z < -1.5:
			break
	pt.key(KEY_W,false)
	await pt.physics_frames(10)
	await pt.look_at_point(p,Vector3(-6,1.4,-2))
	_trace(pt)
	await pt.tap(KEY_E)
	pt.check(l.leaning and l.climb.position.x < -4,"prop against shed")
	if l.leaning:
		await _up(pt,"shed")
		await _apart(pt)


## Two friends pull different ways: the wood slips out of a hand, nobody is dragged.
func _apart(pt) -> void:
	await pt.place_player(p,l.climb.global_position+l.climb.global_basis.z*1.1,0)
	await pt.look_at_point(p,l.climb.global_position+Vector3.UP*0.18)
	await pt.tap(KEY_E)
	await pt.physics_frames(110)
	pt.check(p.held == l and l.lift < 0,"comes off the shed and sinks")
	await pt.tap(KEY_X)
	await pt.physics_frames(40)
	var side: Vector3 = l.axis.cross(Vector3.UP).normalized()
	var a: Vector3 = l.centre-l.axis*2.2
	var b: Vector3 = l.centre+l.axis*2.2
	await pt.place_player(p,a+side+Vector3.UP*0.1,0)
	await pt.place_player(q,b+side+Vector3.UP*0.1,0)
	await pt.look_at_point(p,a)
	await pt.look_at_point(q,b)
	await pt.tap(KEY_E)
	await pt.pad_tap(JOY_BUTTON_X)
	await pt.physics_frames(40)
	pt.check(l.holders.size() == 2,"both lift again")
	var stood := q.global_position
	pt.key(KEY_S,true)
	await pt.physics_frames(150)
	pt.key(KEY_S,false)
	_trace(pt)
	pt.check(l.holders.size() < 2 and q.global_position.distance_to(stood) < 0.05,"pulling apart: it slips, P2 is not dragged")


func _up(pt, where: String) -> void:
	await pt.look_at_point(p,l.centre)
	_trace(pt)
	await pt.tap(KEY_E)
	pt.check(p.ladder == l.climb,"on the rungs at "+where)
	pt.key(KEY_W,true)
	for i in 220:
		await pt.physics_frames(1)
		if p.ladder == null:
			break
	pt.key(KEY_W,false)
	await pt.physics_frames(20)
	_trace(pt)
	pt.check(p.ladder == null and p.is_on_floor() and p.global_position.y > 4.4,"standing on "+where)
	await pt.shot("ladder_"+where)
