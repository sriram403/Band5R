extends RefCounted
## The van left in the road, a driver far over the limit, and the truck that cuts the van up (the user, List 8).


func run(pt: PlayTest) -> void:
	var b = pt.boot.builder
	var tr: Traffic = b.traffic
	var lane: Route = b.network.road("home_lane")
	var c := pt.camper()
	await pt.seat_p1_driver()
	c.fuel = 40.0
	await _truck(pt, c, lane)
	await _wild(pt, c, tr, lane)
	await _left(pt, c, tr, lane)


func _put(pt: PlayTest, c: Camper, lane: Route, i: int, v: float) -> void:
	var f := lane.forward(i)
	c.freeze = false
	c.global_transform = Transform3D(Basis(Vector3.UP, atan2(-f.x, -f.z)), lane.point(i) - lane.right(i) * 2.2 + Vector3.UP * 0.7)
	c.linear_velocity = f * v
	c.angular_velocity = Vector3.ZERO
	c.snap_visuals()


## The van slides along the lane at a set speed, so that the scene is the same each time.
func _truck(pt: PlayTest, c: Camper, lane: Route) -> void:
	var lo := pt.boot.world.get_node("Lorry") as Lorry
	lo.reset()
	pt.check(not lo.visible and lo.collision_layer == 0, "no truck stands waiting in the track")
	var at := float(lo.first - 135)
	pt.log_line("truck: mouths %d and %d, curve from %d" % [lo.first, lo.last, lo._start])
	var from := -1.0
	var speed := 0.0
	var seen_at := true
	var shown := 0
	var braked := false
	var t := 0.0
	while t < 24.0 and lo.phase < Lorry.Phase.TEAR_OFF:
		var gap := (lo.progress - at) * Route.SAMPLE_SPACING if lo.phase >= Lorry.Phase.AHEAD else 99.0
		var v := 15.0 if lo.phase < Lorry.Phase.AHEAD or gap > 24.0 else minf(15.0, lo.speed)
		at += v / 60.0 / Route.SAMPLE_SPACING
		_put(pt, c, lane, int(at), v)
		c.global_position += lane.forward(int(at)) * fposmod(at, 1.0) * Route.SAMPLE_SPACING
		await pt.get_tree().physics_frame
		t += 1.0 / 60.0
		if from < 0.0 and lo.phase != Lorry.Phase.PARKED:
			from = lo._pos.distance_to(c.global_position)
			speed = lo.speed
			seen_at = not lo._unseen(lo._pos)
			await pt.shot("l8_consequence_truck_0")
		if (shown == 0 and lo.phase == Lorry.Phase.PULL_OUT and lo._van_ahead().x < -6.0) or (shown == 1 and lo.phase == Lorry.Phase.BRAKE):
			shown += 1
			await pt.shot("l8_consequence_truck_%d" % shown)
		braked = braked or lo.phase == Lorry.Phase.BRAKE
	pt.check(from > 0.0 and speed > 6.0 and not seen_at, "the truck is driving, out of sight, when it first exists (%.0f m behind the van, %.1f m/s)" % [from, speed])
	pt.check(braked, "it gets in front of the van and brakes (%s after %.0f s)" % [Lorry.Phase.keys()[lo.phase], t])


func _part(tr: Traffic) -> float:
	var all := 0
	var w := 0
	for e in tr.entries:
		if e["car"].active:
			all += 1
			w += 1 if Traffic.is_wild(e["car"]) else 0
	return float(w) / maxf(1.0, float(all))


func _wild(pt: PlayTest, c: Camper, tr: Traffic, lane: Route) -> void:
	for e in tr.entries:
		e["car"].mind = TrafficCar.Mind.CAREFUL
	var changed_in_view := 0
	for kmh: float in [55.0, 70.0]:
		var at := 540.0
		for k in 300:
			var v := kmh / 3.6
			at += v / 60.0 / Route.SAMPLE_SPACING
			_put(pt, c, lane, int(at), v)
			var was := {}
			for e in tr.entries:
				was[e["car"]] = e["car"].mind
			await pt.get_tree().physics_frame
			for o: TrafficCar in was:
				if o.mind != was[o] and o.visible and not tr._hidden(o._pos, tr._eyes(c), 40.0):
					changed_in_view += 1
		if kmh < 60.0:
			pt.check(_part(tr) == 0.0, "55 on the dial: nobody drives differently")
		else:
			pt.check(_part(tr) > 0.35 and _part(tr) <= 0.6, "70 on the dial for 5 s: many arrogant drivers (%.0f%%)" % (_part(tr) * 100.0))
			await pt.shot("l8_consequence_fast")
	pt.check(changed_in_view == 0, "none of them changed in view (%d)" % changed_in_view)
	tr.wild = 0.0
	tr._fast_t = 0.0
	_put(pt, c, lane, 405, 0.0)
	await pt.wait(8.0)                 # those in view keep their driver until they are out of it
	pt.check(_part(tr) < 0.2, "slowed down: back to normal (%.0f%%)" % (_part(tr) * 100.0))


func _left(pt: PlayTest, c: Camper, tr: Traffic, lane: Route) -> void:
	var dmg = c.get_node("VanDamage")
	_put(pt, c, lane, 405, 0.0)
	c.set_parking_brake(true)
	tr.bump_dice = 0.0
	for e in tr.entries:                # the van was put into moving traffic: let that settle first
		e["car"].mind = TrafficCar.Mind.CAREFUL
	await pt.wait(4.0)
	var hits: int = dmg.hits.size()
	var p := pt.p1()
	p.force_exit = true
	await pt.wait(0.5)
	await pt.place_player(p, lane.point(405) + lane.right(405) * 9.0 + Vector3.UP * 0.6, 0.0)
	var t := 0.0
	var off := -1.0
	var h0 := tr.honks
	var h := 0
	var shot := false
	while t < 60.0 and dmg.hits.size() == hits:
		await pt.wait(0.25)
		t += 0.25
		if tr.held_by_van != null:
			if off < 0.0:
				off = tr.held_by_van._pos.distance_to(c.global_position)
				pt.log_line("left: after %.0f s %s, %.0f m off" % [t, tr.held_by_van.name, off])
			if tr.honks - h0 >= 2 and not shot:
				shot = true
				await pt.look_at_point(p, (tr.held_by_van._pos + c.global_position) * 0.5 + Vector3.UP)
				await pt.shot("l8_consequence_honk")
		h = tr.honks - h0
	pt.check(off > 0.0, "a car comes up behind the van left in the road (%.0f m off)" % off)
	pt.check(h >= 3, "it honks more than twice (%d)" % h)
	pt.check(dmg.hits.size() == hits + 1 and int(dmg.hits[-1][0]) <= 2, "the arrogant one bumps the van, a small hit (%s, %.0f s)" % [dmg.hits, t])
	await pt.wait(1.0)
	await pt.shot("l8_consequence_bump")
	tr.bump_dice = -1.0
