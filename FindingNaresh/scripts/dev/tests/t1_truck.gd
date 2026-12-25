extends RefCounted
## The road before the truck is clear for everybody to see, so he goes, and blames nobody (the user, 2026-12-25: "when
## the white car or grey car moved, the truck didn't move and he is still saying the grey or white car is blocking him").


func run(pt: PlayTest) -> void:
	var y := pt.boot.world.get_node("TrafficYard") as TrafficYard
	pt._ts_set(1.0)
	for e in y.traffic.entries:
		(e["car"] as TrafficCar).put_away(y.traffic.turnings["home"], 90.0)
	var j := y.traffic.jam
	var p := pt.p1()
	j.start_now()
	await pt.place_player(p, j.spot(9.0, 8.0) + Vector3.UP * 0.3, 0.0)
	await pt.look_at_point(p, j.spot(0.0, -2.0) + Vector3.UP)
	var truck := j.car("lorry")
	var white := j.car("hatch")
	j._store(j.car("estate"))                        # the pushy one is gone
	j._go(white, JunctionJam.BACK)                   # and the white one was waved back, out of the way
	var blamed := 0                                  # looks at which he blames a car though nothing is in his way
	var bend := false
	for k in 26:
		await pt.wait(1.0)
		if k == 9:
			white.awake = true               # till then he stands back there, in the truck's bend
		var at := truck._line_s + 0.25
		while at < j._limit(truck) and JunctionJam.gap_of(j._box(truck, at), JunctionJam.box_of(white)) >= 0.25:
			at += 0.25
		pt.log_line("%d: truck %.1f of %.1f order %d free for %.1f m, clear %.1f, holder %s, says '%s'; white %.1f order %d knot %s" % [k, truck._line_s, truck.out_at, truck.order,
			at - truck._line_s, truck.clear_t, truck.holder.name if truck.holder != null else "-", CarBubble.read(truck), white._line_s, white.order, white.knot])
		var says := CarBubble.read(truck).to_lower()
		blamed += 1 if truck.holder == null and says.contains("the white car") else 0
		bend = bend or says.contains("the turn")
		if k == 4:
			await pt.shot("t1_truck")
		if not truck.knot:
			break
	pt.check(not truck.knot, "the truck is through")
	pt.check(blamed == 0, "he never blames a car that is gone")
	pt.check(bend, "while the white car stood in his bend he said so")
