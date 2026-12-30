extends RefCounted
## The other drivers and MY indicator (List 15, 13): the van stands on the verge, first without, then with the right
## indicator on; one car of each character comes. Then it drives before one and blinks. GYM=traffic_yard.
## L15_ONLY=PASSIVE,...,BEHIND runs some, so that they can run side by side.

const M := TrafficCar.Mind

var pt: PlayTest
var y: TrafficYard
var van: Camper
var car: TrafficCar
var talk: RoadTalk


func _fresh(at: float, mind: int, v: float) -> void:
	car.spite = null
	car.mood = null
	car.reply = null
	car.wreck = TrafficCar.Wreck.NONE
	car._touch_t = 0.0
	car.mind = mind as TrafficCar.Mind
	car.set_temper(TrafficCar.Temper.NORMAL)
	car.enter_lane(at, 1, y.traffic.turnings["home"], y.traffic.turnings["mill"])
	car.speed = v
	car.cruise = v
	car.lets_van = false
	car.let_van = false
	car.flash_t = 0.0
	CarBubble.hush(car)
	talk._of.clear()
	talk._quiet = 0.0
	RoadWords._spoken.clear()


func _put(at: float, side: float, v := 0.0) -> void:
	var i := int(at)
	var p := (y.lane.point(i) + y.lane.right(i) * side).lerp(y.lane.point(i + 1) + y.lane.right(i + 1) * side, at - float(i))
	van.global_transform = Transform3D(Basis.looking_at(y.lane.forward(i), Vector3.UP), p + Vector3.UP * 0.7)
	van.linear_velocity = y.lane.forward(i) * v
	van.angular_velocity = Vector3.ZERO


func _beside(mind: int, sign_: int) -> Dictionary:
	van.parking_brake = true
	_put(215.0, -6.2)
	van.reset_physics_interpolation()
	van.indicator = 0
	await pt.wait(0.3)
	_fresh(168.0, mind, 13.0)
	van.indicator = sign_
	var s := {"least": 99.0, "most": 0.0, "dec": 0.0, "flash": false, "honk": false, "said": "", "stood": 0.0, "past": false}
	var shot := false
	for k in 60 * 24:
		await pt.get_tree().physics_frame
		s["least"] = minf(s["least"], car.speed)
		s["most"] = maxf(s["most"], car.speed)
		s["dec"] = maxf(s["dec"], car._dec)
		s["flash"] = s["flash"] or car.flash_t > 0.0
		s["honk"] = s["honk"] or car._toot >= 0.0 or car._long > 0.0
		s["stood"] += 1.0 / 60.0 if car.speed < 0.2 else 0.0
		if String(talk.said.get(car, "")) in ["let_in", "not_you"] and CarBubble.read(car) != "":
			s["said"] = CarBubble.read(car)
		if not shot and sign_ == 1 and car.flash_t > 0.2 and car.flash_t < 0.3 and car.speed < 0.5:
			shot = true
			await pt.shot("l15_flash")
		if car.progress > 224.0:
			s["past"] = true
			break
	pt.log_line("%s, indicator %d: %s" % [M.keys()[mind], sign_, s])
	return s


func run(p_: PlayTest) -> void:
	pt = p_
	y = pt.boot.world.get_node("TrafficYard") as TrafficYard
	talk = y.traffic.get_node("RoadTalk") as RoadTalk
	pt._ts_set(1.0)
	seed(5)
	y.names_on = false
	RoadTalk.luck = 1.0
	for e in y.traffic.entries:
		(e["car"] as TrafficCar).put_away(y.traffic.turnings["home"], 300.0)
	car = y.traffic.entries[1]["car"]
	van = pt.camper()
	await pt.seat_p1_driver()
	van.fuel = 40.0
	van.engine_on = true
	var hits: int = van.get_node("VanDamage").hits.size()
	var only := OS.get_environment("L15_ONLY")
	for mind: int in [M.PASSIVE, M.CAREFUL, M.CARELESS, M.ARROGANT, M.AGGRESSIVE]:
		if only != "" and not String(M.keys()[mind]) in only.split(","):
			continue
		var no: Dictionary = await _beside(mind, 0)
		var yes: Dictionary = await _beside(mind, 1)
		var who: String = M.keys()[mind]
		pt.check(no["least"] > 8.0 and not no["flash"] and no["said"] == "", "%s, no indicator: drives on past" % who)
		if mind < M.ARROGANT:
			pt.check(yes["least"] < 0.5 and yes["said"] != "", "%s, indicator: stops and lets the van in ('%s')" % [who, yes["said"]])
			pt.check(yes["flash"] == (mind == M.PASSIVE), "%s: headlights flashed %s" % [who, yes["flash"]])
			pt.check(yes["stood"] < 12.0, "%s: drives on when the van doesn't come (stood %.1f s)" % [who, yes["stood"]])
			if mind == M.CARELESS:
				pt.check(yes["dec"] > 4.5, "he brakes late and hard (%.1f m/s2)" % yes["dec"])
		else:
			pt.check(yes["most"] > float(no["most"]) + 1.0 and yes["honk"] and yes["said"] != "", "%s, indicator: speeds up, honks ('%s')" % [who, yes["said"]])
		pt.check(no["past"] and yes["past"], "%s: gets past both times" % who)
	if VanSignal.BEHIND and (only == "" or "BEHIND" in only):
		await _behind()
	if only == "" or "INSIDE" in only:
		await _inside()
	pt.check(van.get_node("VanDamage").hits.size() == hits, "nobody touched the van")
	van.indicator = 0
	RoadTalk.luck = -1.0


func _behind() -> void:
	# before him in the lane, blinking right; then the van stamps on the brake
	var gaps := {}
	for mind: int in [M.PASSIVE, M.AGGRESSIVE]:
		_put(170.0, -2.2, 8.0)
		van.parking_brake = false
		_fresh(162.0, mind, 8.0)
		car.cruise = 13.0
		car._over_rest = 90.0
		van.indicator = 1
		var at := 170.0
		var v := 8.0
		var least := 99.0
		for k in 60 * 11:
			await pt.get_tree().physics_frame
			if k > 60 * 8:
				v = maxf(0.0, v - 7.0 / 60.0)
			at += v / 60.0 / Route.SAMPLE_SPACING
			_put(at, -2.2, v)
			if k == 60 * 8:
				gaps[mind] = car._lead_gap
			least = minf(least, car._along_to(van) - TrafficCar.VAN_HALF - car.body_half)
		pt.check(least > 0.3, "%s behind the blinking van: never into it, even when it stamps on the brake (%.1f m)" % [M.keys()[mind], least])
	pt.check(gaps[M.PASSIVE] > gaps[M.AGGRESSIVE] + 3.0, "the kind one keeps back, the pushy one crowds %s" % gaps)


## On his way back into the lane after going round something, another one has run into his back: both get away.
func _inside() -> void:
	_put(120.0, -6.2)
	_fresh(200.0, M.CAREFUL, 0.0)
	car.cruise = 12.0
	car._pass = {"from": 0.0, "to": -3.0, "s": 18.5, "in": 4.0, "out": 18.0}
	car._dodge = car._pass_offset(18.5)
	var other: TrafficCar = y.traffic.entries[2]["car"]
	other.enter_lane(199.0, 1, y.traffic.turnings["home"], y.traffic.turnings["mill"])
	other.speed = 0.0
	other.cruise = 12.0
	other._dodge = car._dodge
	await pt.wait(9.0)
	pt.log_line("one inside the other: %.1f and %.1f, pass %s" % [car.progress, other.progress, car._pass])
	pt.check(car.progress > 206.0 and other.progress > 203.0, "one inside the other: both drive on")
	other.put_away(y.traffic.turnings["home"], 300.0)
