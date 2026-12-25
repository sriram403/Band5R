extends RefCounted
## What drivers say about what just happened with them (RoadTalk): both ways of overtaking, the van too slow, too close,
## on the wrong side, its horn, running into them, people on foot. And when they must keep quiet.
## GYM=traffic_yard. T1_ONLY=OVER,PAST,... runs some of the parts.

const M := TrafficCar.Mind
const LANE := -2.2                       ## m right of the middle: up the road one drives on the left

var pt: PlayTest
var y: TrafficYard
var talk: RoadTalk
var car: TrafficCar
var van: Camper
var s := 0.0                             ## the van's sample
var up := 0.6
var heard := {}                          ## about -> words, since the last _road


func _away() -> void:
	for e in y.traffic.entries:
		(e["car"] as TrafficCar).put_away(y.traffic.turnings["home"], 300.0)


## The car alone on the road, its driver new to the players.
func _road(at: float, way: int, mind: int, v: float, pace := 0.0) -> void:
	await pt.wait(0.3)
	car.spite = null
	car.wreck = TrafficCar.Wreck.NONE
	car._dead = false
	car._heal()                          # the last part may have crashed it
	car.reply = null
	car._touch_t = 0.0
	car.mind = mind as TrafficCar.Mind
	car.set_temper(TrafficCar.Temper.NORMAL)
	car.enter_lane(at, way, y.traffic.turnings["home"], y.traffic.turnings["mill"])
	car.speed = v
	if pace > 0.0:
		car.cruise = pace
	CarBubble.hush(car)
	talk._of.clear()
	talk.said.clear()
	talk._quiet = 0.0
	RoadWords._spoken.clear()
	heard = {}


## Drives the van along the road for `secs` at `v`, `side` m right of its middle, `way` +1 up the road; notes what is said.
func _drive(from: float, v: float, secs: float, side := LANE, way := 1, until := "") -> void:
	s = from
	for k in int(secs * 60.0):
		await pt.get_tree().physics_frame
		s += float(way) * v / 60.0 / Route.SAMPLE_SPACING
		_van_at(side, way, v)
		_note()
		if k % 60 == 0:
			pt.log_line("  %d s: van at %.0f, he %.0f, %.1f m on, side %.1f of %.1f, he does %.1f, lead %s, over %d, wreck %d, turn %.1f, sample %d, seen %s" % [k / 60, s, car.progress,
				car._along_to(van), car._side_of(van), car.lane_offset, car.speed, car._lead, car._over, car.wreck, car._turn, car._van_sample(van), van.driver != null])
		if until != "" and heard.has(until):
			for i in 20:
				await pt.get_tree().physics_frame
				s += float(way) * v / 60.0 / Route.SAMPLE_SPACING
				_van_at(side, way, v)
			return


func _van_at(side: float, way: int, v: float) -> void:
	var a := int(s)
	var f := s - float(a)
	var on := y.lane.point(a).lerp(y.lane.point(a + 1), f) + y.lane.right(a).lerp(y.lane.right(a + 1), f) * side
	var dir := y.lane.forward(a).lerp(y.lane.forward(a + 1), f).normalized() * float(way)
	van.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), on + Vector3.UP * up)
	van.linear_velocity = dir * v
	van.angular_velocity = Vector3.ZERO


func _note() -> void:
	var w := CarBubble.read(car)
	if w != "" and not heard.values().has(w):
		heard[String(talk.said.get(car, "spite"))] = w


func _has(about: String, what: String) -> void:
	pt.log_line("%s -> %s" % [what, heard])
	pt.check(heard.has(about), what)


func run(p_: PlayTest) -> void:
	pt = p_
	y = pt.boot.world.get_node("TrafficYard") as TrafficYard
	talk = y.traffic.get_node("RoadTalk") as RoadTalk
	pt._ts_set(1.0)
	seed(5)
	y.names_on = false
	RoadTalk.luck = 0.0
	_words()
	_away()
	car = y.traffic.entries[1]["car"]
	van = pt.camper()
	var only := OS.get_environment("T1_ONLY")
	var want := func(k: String) -> bool: return only == "" or k in only.split(",")
	await pt.place_player(pt.p2(), y.lane.point(200) - y.lane.right(200) * 30.0 + Vector3.UP * 0.4, 0.0)
	await pt.seat_p1_driver()

	if want.call("OVER"):                # he goes past the van
		await _road(150.0, 1, M.AGGRESSIVE, 14.0)
		await _drive(168.0, 7.0, 16.0, LANE, 1, "overtakes")
		await pt.shot("t1_road_overtakes")
		_has("overtakes", "he overtakes the van and says so")
	if want.call("PAST"):                # the van goes past him
		await _road(190.0, 1, M.ARROGANT, 6.0, 6.0)
		await _drive(170.0, 13.0, 8.0, -LANE, 1, "overtaken")
		await pt.shot("t1_road_overtaken")
		_has("overtaken", "the van overtakes him and he says so")
		pt.check(not heard.has("overtakes"), "and not that he overtook")
		await _road(200.0, 1, M.AGGRESSIVE, 6.0, 6.0)
		await _drive(165.0, 19.0, 6.0, -LANE, 1, "speeding")
		_has("speeding", "far too fast past him: he says that")
	if want.call("SLOW"):                # he is stuck behind it
		await _road(150.0, 1, M.PASSIVE, 5.0)
		car._over_rest = 90.0
		await _drive(162.0, 3.0, 13.0, LANE, 1, "slow")
		await pt.shot("t1_road_slow")
		_has("slow", "crawling before him: he says so")
	if want.call("CLOSE"):
		await _road(190.0, 1, M.CAREFUL, 8.0, 8.0)
		await _drive(190.0 - (car.body_half + TrafficCar.VAN_HALF + 3.0) / Route.SAMPLE_SPACING, 7.8, 7.0, LANE, 1, "close_behind")
		_has("close_behind", "on his bumper: he says so")
	if want.call("WRONG"):
		await _road(260.0, -1, M.CAREFUL, 8.0, 8.0)      # the pushy ones: t1_headon
		await _drive(210.0, 9.0, 6.0, -LANE, 1, "wrong_side")
		await pt.shot("t1_road_wrong")
		_has("wrong_side", "at him on his side: he says so")
		await _road(260.0, -1, M.AGGRESSIVE, 8.0, 8.0)
		await _drive(210.0, 9.0, 8.0, LANE, 1)
		pt.log_line("on its own side -> %s" % heard)
		pt.check(heard.is_empty(), "past him on the own side: not a word")
	if want.call("HORN"):
		await _road(190.0, 1, M.ARROGANT, 8.0, 8.0)
		HornReply.luck = 1.0
		await _drive(178.0, 8.0, 1.0)
		van.attack.last_honk_ms = Time.get_ticks_msec()
		await _drive(s, 8.0, 3.0, LANE, 1, "honked")
		HornReply.luck = -1.0
		_has("honked", "honked at: he answers")
	if want.call("HIT"):
		await _road(190.0, 1, M.AGGRESSIVE, 0.0, 0.1)
		s = 190.0 - (car.body_half + TrafficCar.VAN_HALF + 3.0) / Route.SAMPLE_SPACING
		_van_at(LANE, 1, 0.0)
		van.set_parking_brake(false)
		van.reset_physics_interpolation()
		for k in 240:
			await pt.get_tree().physics_frame
			car._touch_t = 1.0               # he stands
			if k < 150 and not heard.has("touched"):
				var a := int(s)
				van.linear_velocity = y.lane.forward(a) * 2.2 + Vector3.UP * van.linear_velocity.y
			_note()
			if k % 30 == 0:
				pt.log_line("  %d: he %.1f doing %.1f, van %.1f m on at %.1f m/s, touch %.1f wreck %d" % [k, car.progress, car.speed, car._along_to(van), van.linear_velocity.length(), car._touch_t, car.wreck])
		await pt.shot("t1_road_hit")
		pt.log_line("run into -> %s" % heard)
		pt.check(heard.has("touched") or heard.has("crashed"), "the van runs into him: he says so")
	if want.call("FOOT"):
		await _on_foot()
	RoadTalk.luck = -1.0


func _on_foot() -> void:
	var p := pt.p1()
	p._leave_seat()
	await pt.wait(0.5)
	van.global_position = y.lane.point(120) - y.lane.right(120) * 25.0 + Vector3.UP
	var at := 215
	for row: Array in [["passes", 5.0, false, 0.0], ["odd", 5.0, true, 1.0], ["", 5.0, false, 1.0]]:
		RoadTalk.luck = row[3]
		await _road(float(at) - 55.0, 1, M.AGGRESSIVE if row[0] == "odd" else M.PASSIVE, 10.0, 10.0)
		await pt.place_player(p, y.lane.point(at) + y.lane.right(at) * float(row[1]) + Vector3.UP * 0.3, 0.0)
		await pt.look_at_point(p, y.lane.point(at - 8) + Vector3.UP * 1.5)
		if row[2]:
			pt.key(KEY_CTRL, true)
		var shown := false
		for k in 840:
			await pt.get_tree().physics_frame
			_note()
			if not shown and not heard.is_empty():
				shown = true
				await pt.wait(0.35)
				await pt.shot("t1_road_%s" % row[0])
		if row[2]:
			pt.key(KEY_CTRL, false)
		pt.log_line("on foot, crouching %s -> %s" % [row[2], heard])
		if row[0] == "":
			pt.check(car.progress > float(at) + 3.0, "he did drive past (%.0f)" % car.progress)
			pt.check(heard.is_empty(), "somebody who just stands there: most say nothing")
		else:
			pt.check(heard.has(row[0]), "drives past somebody on foot: '%s'" % row[0])
	RoadTalk.luck = 0.0


## Every line there is, filled in: printed to be read, nothing left blank, and the second time is not the first.
func _words() -> void:
	var bad := 0
	var n := 0
	for about: String in RoadWords.LINES:
		for mind: int in RoadWords.LINES[about]:
			var all: Array = (RoadWords.LINES[about][mind] as Array) + ([RoadWords.AGAIN[about][mind]] if RoadWords.AGAIN.has(about) else [])
			for t: String in all:
				for d in (["crouching there", "hiding in a box", "jumping around", "lying there"] if t.contains("{do}") else [""]):
					var w := RoadWords.fill(mind, t, d, " in this snow")
					n += 1
					bad += 1 if w.contains("{") or w.length() > 62 else 0
					if t.contains("{"):
						print("[words] ", w)
	pt.check(bad == 0, "%d lines, none broken or too long (%d)" % [n, bad])
	RoadWords._spoken.clear()
	var a := RoadWords.line(M.ARROGANT, "slow", 0)
	var b := RoadWords.line(M.ARROGANT, "slow", 1)
	pt.check(a != b and b != "" and RoadWords.line(M.ARROGANT, "slow", 2) == "", "once in full, once short, then silence ('%s', '%s')" % [a, b])
