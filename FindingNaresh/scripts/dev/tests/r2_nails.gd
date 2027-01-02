extends "res://scripts/dev/tests/l14_nails.gd"
## The van stands without a driver near the nails and cars come from both sides (the user's play, 2027-01-02: 12 of them
## queued, the first with its nose in the van, 43 m past the nails). R2_CASES: some of CASES, by name, with "+".

## m past the nails (as the van drives), m left of the road's middle, degrees it is turned
const CASES := {
	"user": [44.0, 5.5, 65.0],         # askew, half on the verge the cars use
	"verge": [43.0, 6.5, 0.0],         # along that verge
	"half": [43.0, 4.4, 0.0],          # two wheels on the road
	"other": [43.0, -5.0, 0.0],        # the other verge
	"middle": [40.0, 0.0, 0.0],
	"across": [26.0, 0.0, 90.0],
	"before": [-43.0, 5.5, 65.0],      # before the nails
	"late": [44.0, 5.5, 65.0],         # it comes to stand there when cars are on their way round already
	"shut": [2.0, 7.2, 0.0],           # beside the nails: no way at all, until it is moved
}
const LINE := "Your van's in the way, can you move it?"

var said := 0


func run(t: PlayTest) -> void:
	pt = t
	c = pt.camper()
	await pt.fresh_hands()
	a = pt.boot.world.get_node("RoadworksNails")
	lane = a.lane
	tr = pt.boot.builder.traffic
	for j in tr.jams.duplicate():
		tr.drop_jam(j)
	tr.flow = false
	pt.boot.story.flags["opening_puncture_done"] = true
	a.place(60.0)
	var want := OS.get_environment("R2_CASES")
	for k: String in (want.split("+") if want != "" else CASES.keys()):
		await _case(k)


func _stand_van(m: float, left: float, yaw: float) -> void:
	var s := NailStop.at() + m / 2.0
	var i := int(s)
	var f := lane.forward(i)
	f.y = 0.0
	var at := Roadworks.p(lane, (s - Roadworks.AT) * 2.0, -left, 0.8)
	c.global_transform = Transform3D(Basis.looking_at(f, Vector3.UP) * Basis(Vector3.UP, deg_to_rad(yaw)), at)
	c.linear_velocity = Vector3.ZERO
	c.angular_velocity = Vector3.ZERO
	c.set_parking_brake(true)


func _case(nm: String) -> void:
	var v: Array = CASES[nm]
	hits.clear()
	said = 0
	var late := nm == "late"
	_stand_van(300.0 if late else v[0], 6.5 if late else v[1], 0.0 if late else v[2])
	NailStop._turn_way = 0
	NailStop._gone = 0
	var look := Roadworks.p(lane, NailStop.at() * 2.0 - Roadworks.AT * 2.0 + float(v[0]), 0.0, 1.0)
	await pt.place_player(pt.p1(), pt._on_ground(Roadworks.p(lane, NailStop.at() * 2.0 - Roadworks.AT * 2.0 + float(v[0]) - 22.0, -13.0)), 0.0)
	await pt.look_at_point(pt.p1(), look)
	var at := int(NailStop.at())
	var out: Array[TrafficCar] = []
	for e in tr.entries:
		var k: TrafficCar = e["car"]
		if k.route == lane and out.size() < 8 and k.body_half < 4.5 and not k is NailTruck:
			out.append(k)
		elif not k is NailTruck:
			k.set_active(false)
	for k in out.size():
		var way := 1 if k % 2 == 0 else -1
		out[k].set_active(false)
		out[k].set_active(true)
		out[k].enter_lane(float(at - way * (52 + 12 * int(k / 2.0))), way, tr.turnings["home"], tr.turnings["mill"])
		out[k].speed = 8.0
	var past := {}
	var stood := {}
	var worst := 0.0
	var who := ""
	var t := 0.0
	var moved := false
	var pic := 0
	while t < 150.0 and past.size() < out.size() and worst < 70.0:
		await pt.wait(0.1)
		t += 0.1
		_overlaps(t)
		if late and not moved and t > 5.0 and out.any(func(k: TrafficCar) -> bool: return k.direction > 0 and k.nails != null and k.nails._goes and NailStop.along(k) > 8.0):
			moved = true
			_stand_van(v[0], v[1], v[2])
			pt.log_line("late: the van stands there at %.1f s" % t)
		for k in out:
			if NailStop.along(k) > 85.0:
				past[k.name] = snappedf(t, 0.1)
			if k.active and CarBubble.of(k) != null and CarBubble.of(k).visible and CarBubble.of(k).text == LINE:
				said += 1
			stood[k] = float(stood.get(k, 0.0)) + 0.1 if k.speed < 0.3 and absf(NailStop.along(k)) < 130.0 else 0.0
			if stood[k] > worst:
				worst = stood[k]
				who = k.name
		if t > 14.0 * (pic + 1) and pic < 2:
			pic += 1
			await pt.shot("r2_%s_%d" % [nm, pic])
		if nm == "shut" and not moved and t > 40.0:
			moved = true
			pt.check(said > 0 and past.is_empty(), "shut: a driver asks for the van to be moved")
			_stand_van(300.0, 6.5, 0.0)
			stood.clear()
			worst = 0.0
		if fmod(t, 40.0) < 0.1:
			_print_all(t, stood)
	if past.size() < out.size():
		_print_all(t, stood)
	pt.log_line("%s: past %d of %d in %.0f s, longest stand %.0f s (%s), asked %s" % [nm, past.size(), out.size(), t, worst, who, said > 0])
	for k in hits:
		pt.log_line("OVERLAP %s: %s" % [k, hits[k]])
	pt.check(past.size() == out.size(), "%s: everybody gets past nails and van, %d of %d in %.0f s" % [nm, past.size(), out.size(), t])
	pt.check(worst < 60.0, "%s: nobody stands for a minute (%.0f s, %s)" % [nm, worst, who])
	pt.check(hits.is_empty(), "%s: no two vehicles overlap (%d pairs)" % [nm, hits.size()])
	if nm != "shut":
		pt.check(said == 0, "%s: nobody asks for the van to be moved, there is a way" % nm)
