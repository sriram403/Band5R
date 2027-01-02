class_name RoadTalk
extends Node
## Notices what happens between the drivers and the players while everybody moves, and lets the driver say something
## about it (RoadWords). One node for the whole traffic, child of Traffic, beside CarTalk (who tells why a car stands).
##   happened(car, "touched")      something that is over in a moment: the van ran into him, he hit somebody ...
##   out_of_jam(car)               he got away: now and then an afterthought a little down the road
## The rest it sees for itself: overtaking both ways, the van too slow, too close, too fast, on the wrong side, its horn,
## people on foot, what they are doing.
## Each driver remembers what he has spoken of: once in full, a second time short, then not for a long while. What is no
## longer true goes away at once (the user, 2026-12-25: "bubbles don't pop up when they don't have to").

const EVERY := 0.2
const HEARD := 40.0              ## m from a player, on foot or in the van
const MOST := 2                  ## bubbles at once in the whole traffic
const REST := 9.0                ## s until the same driver speaks again
const QUIET := 2.0               ## s between two drivers
const FORGETS := 150.0           ## s until he may speak of the same thing as if new
const SECS := 3.2
const INVITED := 60.0            ## s he remembers that he told them to go past
const AFTER_JAM := 0.4           ## of those out of a jam
const PLAIN := 0.4               ## of those who pass somebody who just stands there
const NOW := ["touched", "crashed", "hit_person", "hit_van", "swerved", "snowball", "giant", "tub", "sledge"]      ## said at once, whoever else is talking

static var luck := -1.0          ## tests: the dice always fall like this (below 0: real dice)

var said := {}                   ## car -> what it last spoke of
## Who opens his mouth first when the players leave them stuck: the friendly ones ask, the others make fun of them.
const CALLS := 16.0              ## s the players are there and nobody helps
const CALL_REST := 15.0

var _idle := 0.0
var _left: Array = []            ## those still to shout after the van: [car, s]
var _left_rest := 0.0
var _t := 0.0
var _now := 0.0
var _quiet := 0.0
var _spoke := {}                 ## car -> when it spoke, while it is still to be quiet around there
var _of := {}                    ## car -> its notes, see _notes


func _init() -> void:
	name = "RoadTalk"
	process_physics_priority = 11        # after CarTalk
	add_child(VanSignal.new())


static func of(c: TrafficCar) -> RoadTalk:
	return c.traffic.get_node_or_null("RoadTalk") as RoadTalk if c.traffic != null else null


static func happened(c: TrafficCar, about: String) -> void:
	var talk := of(c)
	if talk != null:
		talk._speak(c, about)


static func out_of_jam(c: TrafficCar) -> void:
	var talk := of(c)
	if talk != null:
		talk._notes(c)["after"] = 5.0 if _dice() < AFTER_JAM else 0.0


static func _dice() -> float:
	return luck if luck >= 0.0 else randf()


func _notes(c: TrafficCar) -> Dictionary:
	if not _of.has(c):
		_of[c] = {"van": 0.0, "slow": 0.0, "close": 0.0, "heard": c._heard_ms, "rest": 0.0, "after": 0.0, "stood": 0.0,
			"past": {}, "times": {}, "up": "", "who": null}
	return _of[c]


func _physics_process(delta: float) -> void:
	_t += delta
	if _t < EVERY:
		return
	var dt := _t
	_t = 0.0
	_now += dt
	_quiet -= dt
	if _quiet <= 0.0:
		_spoke.clear()
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van != null and (van.driver == null or not is_instance_valid(van.driver)):
		van = null                       # nobody drives it: CarTalk tells about a standing van
	for c: TrafficCar in (get_parent() as Traffic).get_node("CarTalk")._cars():
		if not c.active or not c.visible or c.spur == TrafficCar.Spur.AWAY:
			_of.erase(c)
			continue
		if _ear(c) > HEARD + 15.0:
			_of.erase(c) if not _of.has(c) or (_of[c]["times"] as Dictionary).is_empty() else _far(c)
			continue
		var n := _notes(c)
		n["rest"] = float(n["rest"]) - dt
		_still_true(c, n, van)
		if van != null:
			_passed_by(c, n, van)
		if CarTalk.in_knot(c) or c.wreck != TrafficCar.Wreck.NONE:
			n["van"] = 0.0
			continue
		_jam(c, n, dt)
		if van != null and c.spur == TrafficCar.Spur.NONE and c._turn < 0.0:
			_with_van(c, n, van, dt)
		else:
			n["van"] = 0.0
		_on_foot(c, n)
	_calls(dt)


## Far away he keeps only what he has said.
func _far(c: TrafficCar) -> void:
	var n: Dictionary = _of[c]
	n["van"] = 0.0
	n["slow"] = 0.0
	n["close"] = 0.0
	n["after"] = 0.0
	n["stood"] = 0.0
	(n["past"] as Dictionary).clear()


## m to the nearest player.
func _ear(c: TrafficCar) -> float:
	var best := INF
	for p in get_tree().get_nodes_in_group("player"):
		best = minf(best, (p as Node3D).global_position.distance_to(c._pos))
	return best


# --- stuck, and the players don't help

## Players near a knot who do nothing: one of them calls, now and then.
func _calls(dt: float) -> void:
	var jam := (get_parent() as Traffic).jam
	_left_rest -= dt
	for row: Array in _left:
		row[1] = float(row[1]) - dt
	if not _left.is_empty() and float(_left[0][1]) <= 0.0:
		var c: TrafficCar = _left[0][0]      # somebody else still talks: he waits for it, a little
		if c.speed > 0.5 or not _leaves(c) or _speak(c, "left") or float(_left[0][1]) < -2.5:
			_left.pop_front()
	if jam == null or not jam.on or jam.knotted() == 0 or jam.idle < _idle:      # `idle` starts again at every sign
		_idle = 0.0 if jam == null or not jam.on else jam.idle
		return
	var near: Array = jam.cars.filter(func(c: JunctionJam.Car) -> bool:
		return c.knot and not c.get("parked") and jam.get("level") != "first" and not _on_phone(c) and c.speed < 0.5 and CarBubble.near(c) and CarBubble.read(c) == "")
	if near.is_empty() or jam.idle - _idle < CALLS:
		return
	_idle = jam.idle + CALL_REST - CALLS
	near.shuffle()
	near.sort_custom(func(a: TrafficCar, b: TrafficCar) -> bool: return _told(a) < _told(b))      # who hasn't yet
	if not _speak(near[0], "call_van" if listener(near[0]).seat != null else "call"):
		_idle = jam.idle + 2.0 - CALLS       # somebody else was talking: soon again


## The one in the knot who has not looked up yet: `awake` means only him, nobody ever sets it for the others.
static func _on_phone(c: TrafficCar) -> bool:
	return CarTalk.in_knot(c) and c.mind == TrafficCar.Mind.CARELESS and not (c as JunctionJam.Car).awake


## Still stuck, the van really drives off, and nobody is helping.
func _leaves(c: TrafficCar) -> bool:
	var van := get_tree().get_first_node_in_group("camper") as Camper
	var jam := (get_parent() as Traffic).jam
	return van != null and van.driver != null and van.linear_velocity.length() > 2.0 \
		and van.linear_velocity.dot(van.global_position - c._pos) > 0.0 \
		and (jam.idle > 5.0 if CarTalk.in_knot(c) else c.is_stuck())


func _told(c: TrafficCar) -> int:
	var times: Dictionary = _notes(c)["times"]
	return int(times.get("call", [0])[0]) + int(times.get("call_van", [0])[0])


## The van drives past somebody who is stuck: on the road, over the grass, however.
func _passed_by(c: TrafficCar, n: Dictionary, van: Camper) -> void:
	var stuck := CarTalk.in_knot(c) or c.is_stuck()
	var d := van.global_position - c._pos
	var side := signf(d.dot(c._heading))
	var was := float(n.get("by", 0.0))
	n["by"] = side if stuck and d.length() < 25.0 else 0.0
	if was == 0.0 or not stuck or side == was or d.length() > 18.0 or van.linear_velocity.length() < 2.5 or _left_rest > 0.0:
		return
	var jam := (get_parent() as Traffic).jam
	if _on_phone(c) or (CarTalk.in_knot(c) and jam != null and jam.idle < 5.0):
		return                           # has not noticed; or they are at it, only making room
	_left_rest = 40.0
	var all: Array = (get_parent() as Traffic).get_node("CarTalk")._cars().filter(func(o: TrafficCar) -> bool:
		return o != c and o.visible and not _on_phone(o) and (CarTalk.in_knot(o) or o.is_stuck()) and o._pos.distance_to(c._pos) < 30.0)
	all.shuffle()
	_left = [[c, 0.4]]
	if not all.is_empty():
		_left.append([all[0], 3.0])      # and one more: the others heard it


# --- what he notices

## Out of a queue he stood in for long: an afterthought.
func _jam(c: TrafficCar, n: Dictionary, dt: float) -> void:
	if c.speed < 0.3:
		n["stood"] = float(n["stood"]) + dt
	elif c.speed > 4.0:
		if float(n["stood"]) > 14.0 and not Spite.busy(c):
			out_of_jam(c)
		n["stood"] = 0.0
	if float(n["after"]) > 0.0 and c.speed > 1.5:
		n["after"] = float(n["after"]) - dt
		if float(n["after"]) <= 0.0:
			_speak(c, "after")


## `van` is being driven, on the same road.
func _with_van(c: TrafficCar, n: Dictionary, van: Camper, dt: float) -> void:
	if int(n["heard"]) != c._heard_ms:           # HornReply heard it: the van's nose points at him
		var before := int(n["heard"])
		n["heard"] = c._heard_ms
		if c._heard_ms - before > 900 and GameClock.ms() - c._heard_ms < 600 and _faces(van, c):
			_speak(c, "honked")
	if Spite.flees(c):
		if c.spite._chased:
			_speak(c, "chased")
		return
	if c._van_sample(van) < 0 or absf(van.global_position.y - c._pos.y) > 4.0:
		n["van"] = 0.0
		return
	var along := c._along_to(van)
	var v := van.linear_velocity.length()
	var same := -van.global_basis.z.dot(c._heading)
	if same < -0.6:
		n["van"] = 0.0
		if along > 8.0 and along < 45.0 and v > 5.0:      # he may have stopped for it already
			if c._over == 2:
				_speak(c, "my_fault")
			elif absf(c._side_of(van) - c.lane_offset) < 1.4 and not (c.reply is HeadOn and (c.reply as HeadOn).gave_up):
				_speak(c, "chicken" if c.reply is HeadOn and (c.reply as HeadOn).bluffs else "wrong_side")
		return
	if same < 0.6:
		n["van"] = 0.0
		return
	# the same way: who was ahead, who is now
	var clear := c.body_half + TrafficCar.VAN_HALF
	var was := float(n["van"])
	if along > clear:
		if was < 0.0 and v > c.speed and v > 3.0:
			if _now - float(n.get("invited", -INF)) < INVITED and not Plant.on("past_scolds"):
				n.erase("invited")           # his own idea: thanks, and not a word about how fast
				_speak(c, "let_past")
			else:
				_speak(c, "speeding" if v > Traffic.WILD_FROM else "overtaken")
		n["van"] = 1.0
	elif along < -clear:
		if was > 0.0 and c.speed > v and v > 1.0:
			_speak(c, "overtakes")
		n["van"] = -1.0
	n["slow"] = float(n["slow"]) + dt if c._lead == van and v > 0.8 and v < 6.0 and c.speed < 7.0 else 0.0
	if float(n["slow"]) > 5.0:
		n["slow"] = -12.0
		_speak(c, "slow")
	n["close"] = float(n["close"]) + dt if along < 0.0 and -along - clear < 6.0 and v > 4.0 and c.speed > 4.0 \
		and absf(c._side_of(van) - c.lane_offset) < 1.2 else 0.0
	if float(n["close"]) > 2.5:
		n["close"] = -12.0
		_speak(c, "close_behind")


static func _faces(van: Camper, c: TrafficCar) -> bool:
	var to := c._pos - van.global_position
	return to.length() < 35.0 and -van.global_basis.z.dot(to.normalized()) > 0.8


## Drives past somebody on foot. Who does the oddest thing is the one he sees.
func _on_foot(c: TrafficCar, n: Dictionary) -> void:
	if c.speed < 3.0 or c.mood != null or Spite.flees(c):
		return
	var past: Dictionary = n["past"]
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		var d := p.global_position - c._pos
		var along := d.dot(c._heading)
		if p.seat != null or absf(d.y) > 3.0 or along < 0.0 or along > 40.0:
			past.erase(p)
			continue
		if past.has(p) or along > 6.0 + c.speed * 1.1:      # about a second before he is there
			continue
		var beside := absf(d.x * c._heading.z - d.z * c._heading.x)
		if beside > 9.0:
			continue
		past[p] = true
		var doing := doing_of(p)
		var holds := doing.begins_with("carrying ")
		if doing != "" and not holds:
			_speak(c, "odd", p)
		elif beside < c.half_width + 1.6 and _stands_on_road(c, p) and not c._turns_before(p):
			_speak(c, "in_road", p)
		elif holds:
			_speak(c, "carries", p)
		elif _dice() < PLAIN:
			_speak(c, "by_van" if _by_the_van(p) else "passes", p)


## The one he speaks to: whoever is nearest to him.
func listener(c: TrafficCar) -> PlayerRig:
	var best: PlayerRig = null
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		if best == null or p.global_position.distance_to(c._pos) < best.global_position.distance_to(c._pos):
			best = p
	return best


static func _by_the_van(p: PlayerRig) -> bool:
	var van := p.get_tree().get_first_node_in_group("camper") as Camper
	return van != null and van.driver == null and van.linear_velocity.length() < 0.5 and van.global_position.distance_to(p.global_position) < 6.0


## On the tarmac, not on the grass beside it: `beside` is measured from the car, and that reached a metre over the edge
## (2026-12-25, a driver told somebody on the verge to get off the road).
static func _stands_on_road(c: TrafficCar, p: PlayerRig) -> bool:
	var i := int(c.route.nearest(p.global_position.x, p.global_position.z)["index"])
	return i >= 0 and absf(c._lat_of(p.global_position, i)) < Landscape.ROAD_HALF


## What somebody on foot does that a driver would wonder about, "" for nothing.
static func doing_of(p: PlayerRig) -> String:
	if p.knocked_t > 0.0:
		return "lying there"
	if p.in_box:
		return "hiding in a box"
	if p.crouching:
		return "crouching there"
	if not p.is_on_floor() and p.velocity.y > 0.5:
		return "jumping around"
	if is_instance_valid(p.held) and p.held.item_name != "" and p.held.item_name != "item":
		var thing := p.held.item_name.trim_prefix("the ").to_lower()
		if thing == "van's wheel":
			thing = "wheel"
		return "carrying " + ("those " if thing.ends_with("batteries") and not thing.begins_with("box") else "that ") + thing
	return ""


## Only what really falls or blows here.
func weather_at(p: Vector3) -> String:
	for s in get_tree().get_nodes_in_group("storm"):
		for q in get_tree().get_nodes_in_group("player"):
			if (q as Node3D).global_position.distance_to(p) < 60.0 and (s as Storm).local(q) > 0.4:
				return " in this storm"
	var w := get_tree().get_first_node_in_group("weather") as Weather
	if w == null:
		return ""
	if maxf(w.falling, w.heavy) > 0.08:
		return " in this snow"
	return " in this cold" if w.snow_cover > 0.3 else ""


# --- what he says

func _speak(c: TrafficCar, about: String, who: PlayerRig = null) -> bool:
	var n := _notes(c)
	var at_once := about in NOW
	if (_ear(c) > HEARD) if at_once else not CarBubble.near(c):
		return false                           # nobody is near enough to read it: he keeps it for later
	if who != null and who.seat != null:
		return false
	if not at_once:
		if about in ["call", "call_van", "left"] or (about == "let_past" and CarBubble.read(c) in ["", String(n.get("words", ""))]):
			CarBubble.hush(c)                # more to say than whose way he is in
		elif float(n["rest"]) > 0.0 or _too_soon(c) or CarTalk.in_knot(c) or CarBubble.read(c) != "" \
				or (Spite.busy(c) and about != "chased"):
			return false
		var up := 0
		for o: TrafficCar in (get_parent() as Traffic).get_node("CarTalk")._cars():
			up += 1 if CarBubble.read(o) != "" and _same_ears(c, o) else 0
		if up >= MOST:
			return false
	var times: Dictionary = n["times"]
	var last: Array = times.get(about, [0, -INF])
	if at_once and _now - float(last[1]) < 5.0:
		return false                           # still the same bump
	var turn: int = last[0] if _now - float(last[1]) < FORGETS else 0
	var words := RoadWords.line(c.mind, about, turn, doing_of(who) if who != null else "", weather_at(c._pos), CarTalk.noun(c))
	if words == "" and at_once:
		words = RoadWords.line(c.mind, about, 0, "", "", CarTalk.noun(c))
	if words == "":
		return false
	times[about] = [turn + 1, _now]
	said[c] = about
	n["rest"] = REST
	n["up"] = about
	n["who"] = who
	n["words"] = words
	if about == "close_behind" and RoadWords.invites(words):
		n["invited"] = _now
	n["since"] = _now
	n["doing"] = doing_of(who) if who != null else ""
	_quiet = QUIET
	_spoke[c] = _now
	CarBubble.say(c, words, 4.0 if at_once else SECS)
	if CarTalk.in_knot(c):               # the knot's own talk keeps quiet meanwhile
		var j := c as JunctionJam.Car
		j.said_t = SECS
		j.about = ""
		var jam := (get_parent() as Traffic).jam
		jam._talk_t = maxf(jam._talk_t, SECS + 0.5)
	print("[road] %s, %s: %s" % [c.name, about, words])
	return true


## Is there a player who hears both of them?
func _same_ears(a: TrafficCar, b: TrafficCar) -> bool:
	for p: Node3D in get_tree().get_nodes_in_group("player"):
		if p.global_position.distance_to(a._pos) < HEARD and p.global_position.distance_to(b._pos) < HEARD + 5.0:
			return true
	return false


## Somebody has just spoken where this one would be heard.
func _too_soon(c: TrafficCar) -> bool:
	if _quiet > 0.0:
		for o: TrafficCar in _spoke:
			if _now - float(_spoke[o]) < QUIET and _same_ears(c, o):
				return true
	return false


## A bubble of ours whose reason is over goes away.
func _still_true(c: TrafficCar, n: Dictionary, van: Camper) -> void:
	var about := String(n["up"])
	if about == "":
		return
	if CarBubble.read(c) != String(n["words"]):      # gone, or he says something else by now
		n["up"] = ""
		return
	var over := false
	match about:
		"slow":
			over = van == null or (c._lead != van and c._over == 0) or van.linear_velocity.length() > 8.0
		"close_behind":
			over = van == null or c._along_to(van) < -16.0 or c._along_to(van) > -c.body_half - TrafficCar.VAN_HALF \
				or absf(c._side_of(van) - c.lane_offset) > 1.8
		"wrong_side", "chicken":
			over = van == null or c._along_to(van) < -6.0 or absf(c._side_of(van) - c.lane_offset) > 2.0 \
				or (about == "chicken" and (not c.reply is HeadOn or (c.reply as HeadOn).gave_up))
		"call", "call_van":
			over = (listener(c).seat != null) != (about == "call_van") or (get_parent() as Traffic).jam.idle < 1.0 or not CarTalk.in_knot(c)      # somebody helps
		"left":
			over = not _leaves(c)
		"passes", "by_van", "in_road":
			over = not is_instance_valid(n["who"]) or (n["who"] as PlayerRig).seat != null
		"odd", "carries":
			var p := n["who"] as PlayerRig
			# what he saw is over, but long enough to be read
			over = p == null or p.seat != null or (p.global_position - c._pos).dot(c._heading) < -8.0 \
				or (doing_of(p) != String(n["doing"]) and _now - float(n["since"]) > 1.2)
		"after":
			over = c.speed < 0.3             # stuck again: that is what he talks about now
	if over:
		n["up"] = ""
		CarBubble.hush(c)
