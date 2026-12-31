extends "res://scripts/dev/tests/l16_headon.gd"
## Run undrawn. The queue at the nails must never keep the van out of P2's drive (whole drive of 2026-12-31): the wreck as it
## lay there, a queue towards it, cars going round it the other way, a file behind the van, and the van turns in.
## L17_SEED (1): other drivers, other gaps. Plants: `p2_mouth`, `nails_box`.

const AWAY := [574.0, 579.0, 602.0, 607.0, 612.0, 617.0, 622.0]       # towards the nails
const BEHIND := [578.0, 573.5, 569.0, 564.5]                          # behind the van
const ROUND := [532.0, 527.5, 523.0, 518.5]                           # coming round the wreck

var cars: Array[TrafficCar] = []
var _still := 0.0
var _still_most := 0.0
var _across := {}
var _across_most := 0.0
var _going := true
var turn_i := 0


func run(p_: PlayTest) -> void:
	pt = p_
	van = pt.camper()
	lane = pt.boot.builder.network.road("home_lane")
	tr = pt.boot.builder.traffic
	seed(_num("L17_SEED", 1))
	await pt.fresh_hands()
	for j in tr.jams.duplicate():
		tr.drop_jam(j)
	tr.flow = false
	for e in tr.entries:
		var k: TrafficCar = e["car"]
		if k.route == lane and cars.size() < AWAY.size() + BEHIND.size() + ROUND.size() and not k is NailTruck:
			cars.append(k)
		else:
			k.set_active(false)
	cars.shuffle()
	var nails: NailAccident = pt.boot.world.get_node("RoadworksNails")
	pt.boot.story.flags["opening_puncture_done"] = true
	nails.place(56.0)
	await pt.seat_p1_driver()
	turn_i = pt.p2_drive_path()["turn_i"]
	van.set_parking_brake(true)
	_put(turn_i - 6, -2.0)
	pt.log_line("%d cars, the nails at %.0f, P2's drive at %d" % [cars.size(), NailStop.at(), turn_i])
	NailStop._turn_way = 0
	NailStop._gone = 0
	for i in cars.size():
		var c := cars[i]
		c.mind = (randi() % 5) as TrafficCar.Mind
		c.set_temper(c.temper)
		var towards := i < AWAY.size()
		var spot: float = AWAY[i] if towards else (BEHIND + ROUND)[i - AWAY.size()]
		c.set_active(true)
		c.enter_lane(spot + randf_range(-0.7, 0.7), -1 if towards else 1, tr.turnings["home"], tr.turnings["mill"])
		c.speed = 0.0 if spot in BEHIND else 3.0 if spot < 590.0 and towards else 7.0
	_watch()
	await pt.wait(16.0)
	_who("before it turns")
	await pt.tap(KEY_PERIOD, 0.2)
	var before := _hits()
	var up := pt.p2_drive_path()
	var t0 := Engine.get_physics_frames()
	await pt.turn_up_p2_drive(up)
	var s := float(Engine.get_physics_frames() - t0) / 60.0
	_who("after %.0f s" % s)
	var off := van.global_position.distance_to(up["top"])
	pt.check(off < 7.0 and s < 60.0, "up P2's drive past the queue in %.0f s (%.1f m from its top)" % [s, off])
	pt.check(_hits() == before, "no dents (%d)" % (_hits() - before))
	await pt.wait(25.0)
	_going = false
	pt.check(_still_most < 20.0, "nobody moves at all for %.0f s at most" % _still_most)
	pt.check(_across_most < 5.0, "nobody stands across P2's drive (%.1f s at most: %s)" % [_across_most, _across])


func _watch() -> void:
	while _going:
		await pt.wait(0.25)
		var moves := van.linear_velocity.length() > 0.5
		for c in cars:
			moves = moves or (c.active and c.speed > 0.5)
			var m := (c.progress - float(turn_i)) * Route.SAMPLE_SPACING
			if c.active and c.route == lane and c.direction == -1 and c.speed < 0.2 and m - c.body_half < 1.5 and m + c.body_half > -8.0:
				_across[c.name] = float(_across.get(c.name, 0.0)) + 0.25
				_across_most = maxf(_across_most, _across[c.name])
		_still = 0.0 if moves else _still + 0.25
		_still_most = maxf(_still_most, _still)


## Who waits for whom.
func _who(when: String) -> void:
	for c in cars:
		if not c.active or c.speed > 0.5:
			continue
		var on: Array = []
		if c.nails != null and c.nails.wheel:
			for h in c._hits(c._probe_pose(5.0), Vector3(c._probe_width(), 1.1, 5.0), false):
				on.append(h.name)
			if on.is_empty():
				on.append("the verge")
		pt.log_line("%s: %s way %d at %.0f, %.0f m from the nails%s waits for %s" % [when, c.name, c.direction, c.progress, NailStop.along(c),
			" on the verge" if c.nails != null and c.nails._goes else "", on if not on.is_empty() else [c._lead.name if is_instance_valid(c._lead) else "nobody"]])
