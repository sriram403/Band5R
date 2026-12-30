extends RefCounted

## List 14, 32 and 33: the busy road at the town's station, a patient one lets you over, and whoever looks one way only
## and walks out is hit from the other side, warned about 2 s before. The stone and the pump: l14_fuel.

var pt: PlayTest
var p: PlayerRig
var t: TownFuel
var tr: Traffic
var lane: Route


func run(test: PlayTest) -> void:
	pt = test
	p = pt.p1()
	await pt.fresh_hands()
	t = pt.boot.world.get_node("TownFuel")
	tr = pt.boot.builder.traffic
	if tr.foot == null:                      # still off in the game (StationRoad.ON)
		tr.foot = StationRoad.make(tr)
	lane = tr.foot.lane
	(pt.get_tree().get_first_node_in_group("mood") as Mood).set_now(1.0)
	for j in tr.jams.duplicate():            # solved: they shut the lane on either side of the town
		tr.drop_jam(j)
	await _hit()
	await _busy()


## Where the drive meets the road, `out` m from the lane's middle on the station's side.
func _road_spot(out: float) -> Vector3:
	var i := tr.foot.at
	var r := lane.right(i)
	var s := signf((t.global_position - lane.point(i)).dot(r))
	return pt._on_ground(lane.point(i) + r * s * out)


func _busy() -> void:
	var i := tr.foot.at
	tr.foot._wave_rest = 0.0
	await pt.place_player(p, _road_spot(6.0), 0.0)
	await pt.look_at_point(p, lane.point(i) + Vector3.UP * 1.5)
	var seen := {}
	var side := {}
	var fast := 0
	var bad := ""
	var pic := false
	for k in 45 * 60:
		await pt.physics_frames(1)
		for e in tr.entries:
			var c: TrafficCar = e["car"]
			if c.route != lane:
				continue
			var m := (c.progress - float(i)) * Route.SAMPLE_SPACING
			var s := signf(m)
			if c.active and c.visible and c.spur == TrafficCar.Spur.NONE:
				if side.has(c) and float(side[c][0]) != s and absf(m) < 12.0 and not seen.has(c):
					seen[c] = true
					fast += 1 if c.speed > 18.0 else 0
				if side.has(c) and absf(m - float(side[c][1])) > 20.0 and absf(m) < 150.0:
					bad = "%s at %.0f m" % [c.name, m]
				side[c] = [s, m]
			else:
				side.erase(c)
		if tr.foot.polite != null and tr.foot._said and not pic:
			pic = true
			side.clear()                 # the picture takes time: cars drive on meanwhile
			await pt.look_at_point(p, tr.foot.polite.global_position + Vector3.UP)
			await pt.shot("l14_waved")
			await pt.look_at_point(p, lane.point(i) + Vector3.UP * 1.5)
	pt.log_line("in 45 s: %d cars past, %d of them over 65 km/h, %d stopped to wave" % [seen.size(), fast, tr.foot.waved])
	pt.check(seen.size() >= 5, "busy: at least five cars in 45 s (%d)" % seen.size())
	pt.check(fast >= 1, "some fly by (%d)" % fast)
	pt.check(tr.foot.waved >= 1, "a patient one stops and waves you over")
	pt.check(bad == "", "no car appears within 150 m %s" % bad)


func _hit() -> void:
	var f := tr.foot
	var i := f.at
	for way: int in [1, -1]:
		f._let_go()
		f._rest = 0.0
		f._wave_rest = 999.0
		f.polite = null
		var was := f.hits
		await pt.place_player(p, _road_spot(9.5), 0.0)
		f._looks[p] = [99.0, 99.0]
		var got := false
		var t0 := 0.0
		while t0 < 25.0 and not got:             # looks one way, waits a moment
			await pt.look_at_point(p, lane.point(i + way * 30) + Vector3.UP * 1.4)
			await pt.physics_frames(6)
			t0 += 0.1
			got = f.coming != null and f._gap(f.coming, p) < 45.0      # he stands there a few seconds, like anybody
		pt.check(got, "looked one way only: one comes from the other side")
		if not got:
			continue
		var c := f.coming
		await pt.look_at_point(p, _road_spot(-9.5) + lane.forward(i) * float(way) * 4.0 + Vector3.UP * 1.5)
		pt.key(KEY_W, true)                      # and walks out
		for k in 300:
			await pt.physics_frames(1)
			if k % 20 == 0:
				pt.log_line("   %.1f s: %s gap %.1f, %.1f m/s, heard %.1f, he is %.1f m from the middle, walks %.1f, lead %s" % [k / 60.0, f.coming, f._gap(c, p), c.speed, f.heard_s, float(f._was.get(p, -1.0)), float(f._to_road.get(p, 0.0)), c._lead])
			if f.hits > was:
				break
		pt.key(KEY_W, false)
		pt.check(f.hits > was, "walking out: hit from the other side (%s)" % c.name)
		if f.hits > was:
			pt.check(f.warned >= 1.6, "heard and lit before: %.1f s" % f.warned)
			await pt.wait(0.3)
			await pt.shot("l14_hit_%d" % way)
			await pt.wait(4.0)
			var d := absf(f._lat(p.global_position, int(lane.nearest(p.global_position.x, p.global_position.z)["index"])))
			pt.check(p.knocked_t <= 0.0 and d > 4.0, "back on the feet, beside the road (%.1f m)" % d)
	# who looks both ways is left alone
	await pt.place_player(p, _road_spot(8.0), 0.0)
	for k in 2:
		await pt.look_at_point(p, lane.point(i + (30 if k % 2 == 0 else -30)) + Vector3.UP * 1.4)
		await pt.wait(0.2)
	f._let_go()
	f._rest = 0.0
	var was2 := f.hits
	var came := false
	for k in 20:
		await pt.look_at_point(p, lane.point(i + (30 if k % 2 == 0 else -30)) + Vector3.UP * 1.4)
		await pt.wait(0.2)
		came = came or f.coming != null
	pt.check(not came and f.hits == was2, "looked both ways: nobody comes for you")
