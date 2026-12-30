extends RefCounted
## What a driver says fits what the player does right now (List 14, 34), he is read only from near by (36), and a truck is
## called a truck (9). One player is put into each situation; every line heard is looked up in the word lists, and none
## that belongs to another situation may be among them. GYM=traffic_yard.

const M := TrafficCar.Mind
const LANE := -2.2
## Lines only for somebody on foot / only for those who sit in the van.
const FOOT := ["r:passes", "r:odd", "r:in_road", "r:carries", "r:by_van", "r:call", "c:you", "c:you_behind",
	"b:tells", "b:honks", "b:rude", "b:again", "b:two", "b:change", "b:round", "b:wait", "b:push", "b:through", "b:ram", "b:nudge"]
const VAN := ["r:slow", "r:close_behind", "r:overtakes", "r:overtaken", "r:speeding", "r:wrong_side", "r:chicken", "r:honked",
	"r:my_fault", "r:call_van", "c:van_on", "c:van_off", "c:van_alone"]

var pt: PlayTest
var y: TrafficYard
var talk: RoadTalk
var car: TrafficCar
var van: Camper
var heard := {}                          ## words -> kinds of line it can be


## Which kinds of line this is: "r:passes" ... ; the blanks may hold anything.
static func kinds(words: String) -> Array:
	var out := []
	var books := {"r": RoadWords.LINES, "c": CarWords.LINES, "b": BlockWords.LINES}
	var blank := RegEx.create_from_string("\\{[a-z]+\\}")
	for b: String in books:
		for about: String in books[b]:
			for mind: int in books[b][about]:
				for t: String in books[b][about][mind]:
					var bare := t.to_lower()
					for q in [".", "?", "!", "(", ")", "+", "*"]:
						bare = bare.replace(q, "\\" + q)
					bare = blank.sub(bare, ".*", true)
					var r := RegEx.create_from_string("^(come on\\. |damn\\. |shit, |bloody hell\\. |fuck! )?" + bare + "$")
					if r.search(words.to_lower()) != null and not (b + ":" + about) in out:
						out.append(b + ":" + about)
	return out


func _note() -> void:
	var w := CarBubble.read(car)
	if w != "" and not heard.has(w):
		heard[w] = kinds(w)
		pt.log_line("   '%s' %s" % [w, heard[w]])


func _fresh(at: float, mind: int, v: float) -> void:
	car.spite = null
	car.mood = null
	car.wreck = TrafficCar.Wreck.NONE
	car._heal()
	car.reply = null
	car._touch_t = 0.0
	car.mind = mind as TrafficCar.Mind
	car.set_temper(TrafficCar.Temper.NORMAL)
	car.enter_lane(at, 1, y.traffic.turnings["home"], y.traffic.turnings["mill"])
	car.speed = v
	car.cruise = maxf(v, 8.0)
	CarBubble.hush(car)
	talk._of.clear()
	talk._quiet = 0.0
	RoadWords._spoken.clear()
	(y.traffic.get_node("CarTalk") as CarTalk)._forget(car)
	heard = {}


func _until(want: String, secs: float) -> void:
	for k in int(secs * 60.0):
		await pt.get_tree().physics_frame
		_note()
		if k % 60 == 0 and want.begins_with("c:"):
			var ct := y.traffic.get_node("CarTalk") as CarTalk
			pt.log_line("   still %s, why %s, reply %s, spite %s, busy %s, P1 %.1f m off, van %.2f m/s" % [ct._still.get(car), ct._why.get(car), ct._reply.get(car), car.spite, Spite.busy(car), pt.p1().global_position.distance_to(car._pos), van.linear_velocity.length()])
			pt.log_line("   %d s: at %.1f, speed %.2f, gap %.1f, waiting %s, scold %s, asleep %s, scare %.1f, mood %s, aside %.1f, pass %s, wreck %d, nails %s" % [k / 60, car.progress, car.speed, car._lead_gap, car.waiting, car.scold, car._asleep, car.scare, car.mood, car._aside_t, car._pass, car.wreck, car.nails])
		if heard.values().any(func(a: Array) -> bool: return want in a):
			await pt.wait(0.4)
			return
	pt.log_line("   not said: %s; why %s, speed %.1f, lead %s gap %.1f room %.1f, waiting %s, hush %s" % [want, CarTalk.why(car), car.speed, car._lead, car._lead_gap, car._lead_room, car.waiting, talk._quiet])


## `want` was said, and nothing that only fits one of `never`.
func _judge(what: String, want: String, never: Array) -> void:
	var wrong := heard.keys().filter(func(w: String) -> bool:
		return not heard[w].is_empty() and heard[w].all(func(a: String) -> bool: return a in never))
	pt.check(heard.values().any(func(a: Array) -> bool: return want in a), "%s: says a line of '%s' %s" % [what, want, heard.keys()])
	pt.check(wrong.is_empty(), "%s: no line of another situation %s" % [what, wrong])


func _park(at: int, side := LANE) -> void:
	van.linear_velocity = Vector3.ZERO
	van.parking_brake = true
	van.global_transform = Transform3D(Basis.looking_at(y.lane.forward(at), Vector3.UP), y.lane.point(at) + y.lane.right(at) * side + Vector3.UP * 0.9)
	van.reset_physics_interpolation()


func _stand(p: PlayerRig, at: int, side: float) -> void:
	await pt.place_player(p, y.lane.point(at) + y.lane.right(at) * side + Vector3.UP * 0.3, 0.0)
	await pt.look_at_point(p, y.lane.point(at - 8) + Vector3.UP * 1.4)


func _get_out(p: PlayerRig) -> void:
	p.force_exit = true
	await pt.physics_frames(3)


func run(p_: PlayTest) -> void:
	pt = p_
	y = pt.boot.world.get_node("TrafficYard") as TrafficYard
	talk = y.traffic.get_node("RoadTalk") as RoadTalk
	pt._ts_set(1.0)
	seed(5)
	y.names_on = false
	_names()
	for e in y.traffic.entries:
		(e["car"] as TrafficCar).put_away(y.traffic.turnings["home"], 300.0)
	car = y.traffic.entries[1]["car"]
	van = pt.camper()
	var p := pt.p1()
	await _stand(pt.p2(), 120, 40.0)
	RoadTalk.luck = 0.0
	_park(120, 25.0)
	await _on_foot(p)
	await _in_the_van(p)
	RoadTalk.luck = -1.0
	await _reach(p)


func _on_foot(p: PlayerRig) -> void:
	_fresh(170.0, M.PASSIVE, 9.0)
	await _stand(p, 205, 5.0)
	await _until("r:passes", 9.0)
	_judge("on foot beside the road", "r:passes", VAN + ["r:in_road", "r:by_van", "r:carries", "c:you"])

	var thing := Carryable.new()
	thing.item_name = "spare wheel"
	p.held = thing
	_fresh(170.0, M.PASSIVE, 9.0)
	await _until("r:carries", 9.0)
	p.held = null
	thing.free()
	_judge("carrying a wheel", "r:carries", VAN + ["r:in_road", "r:by_van", "r:passes", "c:you"])
	pt.check(heard.keys().any(func(w: String) -> bool: return w.to_lower().contains("that spare wheel")), "and he names it")

	_park(207, 8.5)                  # 5 m from him, not 6.9 (that counts as walking alone)
	_fresh(170.0, M.ARROGANT, 9.0)
	await _until("r:by_van", 9.0)
	_judge("beside the own van", "r:by_van", VAN + ["r:in_road", "r:passes", "r:carries", "c:you"])

	# standing in the road, then into the van: what he said to somebody on foot goes away
	_park(215, 12.0)
	_fresh(199.0, M.ARROGANT, 0.0)
	await _stand(p, 205, LANE)
	await _until("b:tells", 8.0)
	_judge("standing in the road", "b:tells", VAN + ["r:by_van", "r:passes", "r:carries"])
	await pt.shot("l14_talk_foot")
	await pt.seat_p1_driver()
	await pt.wait(0.6)
	var now := CarBubble.read(car)
	pt.check(now == "" or not kinds(now).any(func(a: String) -> bool: return a in FOOT),
		"in the van now: the words for somebody on foot are gone ('%s')" % now)


func _in_the_van(p: PlayerRig) -> void:
	for on: bool in [false, true]:
		_park(208)
		_fresh(199.0, M.ARROGANT, 0.0)
		van.engine_on = on
		var want := "c:van_on" if on else "c:van_off"
		await _until(want, 9.0)
		_judge("at the wheel, engine %s, in his way" % ("on" if on else "off"), want,
			FOOT + ["c:other", "c:van_alone", "c:van_off" if on else "c:van_on"])
		await pt.shot("l14_talk_%s" % ("on" if on else "off"))
	van.engine_on = false
	await _get_out(p)
	p.enter_seat(van, van.seat_nodes["passenger"], "passenger")
	await pt.physics_frames(2)
	_park(208)
	_fresh(199.0, M.PASSIVE, 0.0)
	await _until("c:van_alone", 9.0)
	_judge("passenger, nobody at the wheel", "c:van_alone", FOOT + ["c:other", "c:van_on", "c:van_off", "r:slow"])
	await _get_out(p)
	_park(208)
	_fresh(199.0, M.ARROGANT, 0.0)
	await _stand(p, 204, 6.0)
	await _until("c:other", 9.0)
	_judge("on foot, the empty van in his way", "c:other", VAN)

	# driving before him, slowly
	await pt.seat_p1_driver()
	van.engine_on = true
	_fresh(150.0, M.PASSIVE, 5.0)
	car._over_rest = 90.0
	var s := 162.0
	for k in 60 * 13:
		await pt.get_tree().physics_frame
		s += 3.0 / 60.0 / Route.SAMPLE_SPACING
		var a := int(s)
		var at := (y.lane.point(a) + y.lane.right(a) * LANE).lerp(y.lane.point(a + 1) + y.lane.right(a + 1) * LANE, s - float(a))
		van.global_transform = Transform3D(Basis.looking_at(y.lane.forward(a), Vector3.UP), at + Vector3.UP * 0.6)
		van.linear_velocity = y.lane.forward(a) * 3.0
		van.angular_velocity = Vector3.ZERO
		_note()
		if heard.values().any(func(b: Array) -> bool: return "r:slow" in b):
			break
	_judge("driving slowly before him", "r:slow", FOOT + ["c:van_off", "c:van_alone"])
	await _get_out(p)
	_park(120, 25.0)


## Read from near by only, fading before that.
func _reach(p: PlayerRig) -> void:
	_fresh(200.0, M.PASSIVE, 0.0)
	var seen := {}
	for m: float in [8.0, 18.5, 26.0]:
		var f := car._heading
		var side := Vector3(-f.z, 0, f.x)
		await pt.place_player(p, car._pos + side * m + Vector3.UP * 0.5, 0.0)
		await pt.look_at_point(p, car._pos + Vector3.UP * 1.3)
		for k in 45:
			await pt.get_tree().physics_frame
			car._touch_t = 1.0               # he stands
			CarBubble.say(car, "Can you hear me from there?", 5.0)
		var l: Control = pt.boot.huds[0].get_node_or_null("BubbleLayer")
		seen[m] = l.modulate.a if l != null and l.now == CarBubble.of(car) else 0.0
		await pt.shot("l14_talk_%d_m" % int(m))
	pt.log_line("how clear at 8, 18, 26 m: %s" % seen)
	pt.check(seen[8.0] > 0.95 and seen[18.5] > 0.05 and seen[18.5] < 0.8 and seen[26.0] == 0.0, "clear at 8 m, faint at 18 m, gone at 26 m")


## Trucks are trucks, in what he says about himself and about others.
func _names() -> void:
	var bad := []
	for e in y.traffic.entries:
		var c: TrafficCar = e["car"]
		var kind := c._kind()
		var want := "truck" if kind in ["truck", "tanker"] else "car" if kind in ["hatch", "estate"] else kind
		if CarTalk.noun(c) != want or not CarTalk.name_of(c).contains(want):
			bad.append([kind, CarTalk.noun(c), CarTalk.name_of(c)])
	for mind: int in M.values():
		for about in ["gap", "taken"]:
			for k in 6:
				var t := CarWords.line(mind, false, about, "truck", "left").to_lower()
				if t.contains("that car") or t.contains("a car"):
					bad.append(t)
		for about in ["touched", "crashed", "swerved", "snowball", "snowed"]:
			for t: String in RoadWords.LINES[about][mind]:
				var w := RoadWords.fill(mind, t, "", "", "truck").to_lower()
				if w.contains("my car") or w.contains("this car") or w.contains("fucking car") or w.contains("{"):
					bad.append(w)
	pt.check(bad.is_empty(), "truck, van and car named rightly %s" % [bad])
