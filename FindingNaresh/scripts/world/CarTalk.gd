class_name CarTalk
extends Node

## Ordinary drivers say why they stand (the user, 2026-12-25: "a text bubble when they get stuck ... so it's clear
## whether they are gonna move, what's blocking them"), each in his own voice (CarWords). One node for the whole
## traffic, child of Traffic. Only near somebody on foot, only after a while, at most two at once. A queue: only its
## first car explains. Those in the knot (JunctionJam) speak for themselves.

const EVERY := 0.25              ## s between two looks round
const NEAR := CarBubble.SEEN     ## m from somebody on foot, or in the van that stands in his way
const AFTER := 3.0               ## s it has stood
const VAN_AFTER := 1.5           ## ... behind the players' van: after 3 s he drives round it, if there is room
const MOST := 2                 ## bubbles at once
const AGAIN := 7.0               ## s until he puts the same thing in other words
const PAINTS := ["white", "black", "grey", "dark grey", "silver"]      ## TrafficCar.PAINT, as it looks

var _t := 0.0
var _still := {}                 ## car -> s it has stood
var _why := {}                   ## car -> {"why": what holds him up, "words", "s": how long he has said it}
var _reply := {}                 ## car -> s its answer to a sign is still up
var said := {}                   ## car -> what it last spoke about, a key of CarWords.LINES


func _init() -> void:
	name = "CarTalk"
	process_physics_priority = 10        # after the cars


func _physics_process(delta: float) -> void:
	_t += delta
	if _t < EVERY:
		return
	var dt := _t
	_t = 0.0
	var feet: Array[Vector3] = []
	var sits: Array[Vector3] = []        # in the standing van
	for p in get_tree().get_nodes_in_group("player"):
		if p is PlayerRig and (p as PlayerRig).seat == null:
			feet.append((p as PlayerRig).global_position)
		elif p is PlayerRig and (p as PlayerRig).vehicle is Camper and ((p as PlayerRig).vehicle as Camper).linear_velocity.length() < 0.5:
			sits.append((p as PlayerRig).global_position)
	var near := []                       # [m, car], those with something to say perhaps
	var up := 0
	for c: TrafficCar in _cars():
		var m := INF
		if c.active and c.visible and c.spur != TrafficCar.Spur.AWAY and c.wreck == TrafficCar.Wreck.NONE:
			for f in feet:
				m = minf(m, f.distance_to(c._pos))
			_into_the_van(c)
		var on_foot := m <= NEAR
		if not on_foot:
			for f in sits:
				m = minf(m, f.distance_to(c._pos))
		if m > NEAR:
			_forget(c)
			continue
		if in_knot(c) or Spite.busy(c):      # those tell it themselves
			_forget(c)
			up += 1 if CarBubble.read(c) != "" else 0
			continue
		if _reply.has(c):
			_reply[c] = float(_reply[c]) - dt
			if float(_reply[c]) > 0.0:
				up += 1
			else:
				_reply.erase(c)
		# held up by somebody on foot he may edge about: that is no driving on
		# he rolls up to the van slowly and drives round it soon after he stands: waiting for a full stop he said nothing
		var stands := c.speed < 0.2 or (c.mood != null and c.speed < 1.5) or (c.waiting and c.speed < 1.2 and c._lead is Camper)
		_still[c] = float(_still.get(c, 0.0)) + dt if stands else 0.0
		if not stands:
			if _why.has(c) and c.speed > 0.6 and not c._backing:
				if c.mood != null and c.mood.state != DriverMood.Do.ROUND and not _made_way(c, _why[c]):
					continue             # edges up or charges at whoever stands there: he isn't past yet
				var w := parting(c, _why[c])
				var help := "" if w[0] != "thanks" else "aside" if _why[c]["why"][0] == "you" else "van"
				_why.erase(c)
				if not _reply.has(c) and up < MOST and Thanks.give(c, help):
					said[c] = "thanks"
					up += 1
				elif not _reply.has(c) and up < MOST:
					_speak(c, w, 2.5)
					up += 1
			continue
		if float(_still[c]) >= (VAN_AFTER if c._lead is Camper else AFTER) and not _reply.has(c):
			near.append([m - (3.0 if _why.has(c) else 0.0), c, on_foot])      # who is speaking goes on: no flicker between two
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for row: Array in near:
		var c: TrafficCar = row[1]
		var w := why(c) if up < MOST else []
		if not w.is_empty() and w[1] == "your van" and w[0] == "other":
			w[0] = van_word(get_tree().get_first_node_in_group("camper") as Camper)
		elif not row[2]:
			w = []                       # to those in the van he only talks about the van
		if w.is_empty():
			continue                     # `_why` stays until he drives: the way just got free, then he says thanks
		up += 1
		var now: Dictionary = _why.get(c, {})
		if now.is_empty() or now["why"] != w or float(now["s"]) > AGAIN:
			var by := _blocker(c, w)
			var fresh: bool = now.is_empty() or now["why"] != w or now["by"] != by
			now = {"why": w, "words": words(c, w), "s": 0.0, "by": by,
				"by_at": by.global_position if fresh and by != null else now.get("by_at", Vector3.ZERO),
				"at": c._pos if fresh else now["at"], "to": c._heading if fresh else now["to"]}
			_why[c] = now
			said[c] = w[0]
		now["s"] = float(now["s"]) + dt
		CarBubble.say(c, now["words"], EVERY * 3.0)


func _cars() -> Array:
	var t := get_parent() as Traffic
	var out := []
	for e in t.entries:
		out.append(e["car"])
	if t.jam != null:
		out.append_array(t.jam.cars)
	return out


## Who stood in his way sits in the van by now: what he said to somebody on foot is over (List 14, 34).
func _into_the_van(c: TrafficCar) -> void:
	var s := c.spite
	if s == null or s.fleeing or s.step < Spite.TELLS or not is_instance_valid(s._who) or s._who.seat == null or s._who.seat == c:
		return
	s.step = Spite.CALM
	s._talk_until = 0
	CarBubble.hush(c)


## The van stands in his way: which line fits, by who sits in it and whether it runs.
static func van_word(van: Camper) -> String:
	if van == null or (van.driver == null and van.passenger == null):
		return "other"                   # nobody in it
	if van.driver == null:
		return "van_alone"
	return "van_on" if van.engine_on else "van_off"


## Who holds him up, if it is one of the players or their van.
func _blocker(c: TrafficCar, w: Array) -> Node3D:
	if w[1] == "your van":
		return get_tree().get_first_node_in_group("camper") as Node3D
	if w[0] != "you":
		return null
	var best: Node3D = null
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		if p.seat == null and (best == null or p.global_position.distance_to(c._pos) < best.global_position.distance_to(c._pos)):
			best = p
	return best


## Did whoever held him up really get out of the way he wanted to go? Not when he goes round them (the user,
## 2026-12-25: "i haven't moved but the text box says so like i moved").
static func _made_way(c: TrafficCar, e: Dictionary) -> bool:
	var by: Node3D = e["by"] if is_instance_valid(e["by"]) else null
	if by == null:
		return false
	if by is PlayerRig and (by as PlayerRig).seat != null:
		return true
	if by.global_position.distance_to(e["by_at"]) < 0.8:
		return false
	var d: Vector3 = by.global_position - (e["at"] as Vector3)
	var to: Vector3 = e["to"]
	var along := d.x * to.x + d.z * to.z
	var beside := absf(d.x * to.z - d.z * to.x)
	var wide := c.half_width + (TrafficCar.VAN_HALF * 0.6 if by is Camper else 0.5)
	return along < 0.0 or along > 15.0 or beside > wide


## What he says as he drives on: thanks only to somebody who made way, else that he goes round them.
static func parting(c: TrafficCar, e: Dictionary) -> Array:
	var was: Array = e["why"]
	if was[0] != "you" and was[1] != "your van":
		return ["going"]
	return ["thanks"] if _made_way(c, e) else ["round", "you" if was[0] == "you" else "your van"]


func _forget(c: TrafficCar) -> void:
	_still.erase(c)
	_why.erase(c)
	_reply.erase(c)


## Something said once, over whatever he was saying.
func _speak(c: TrafficCar, w: Array, secs: float) -> void:
	CarBubble.say(c, words(c, w), secs)
	_reply[c] = secs
	said[c] = w[0]


static func words(c: TrafficCar, w: Array) -> String:
	var x := String(w[1]) if w.size() > 1 else ""
	if w[0] in ["gap", "taken"]:
		x = noun(_other(c, w[0] == "taken"))
	return CarWords.line(c.mind, c.temper == TrafficCar.Temper.FAST, w[0], x, w[2] if w.size() > 2 else "",
		RoadTalk.of(c).weather_at(c._pos) if RoadTalk.of(c) != null else "", look_of(c))


## The one he lets go first: the one in the side road's mouth, or the nearest that comes along the road.
static func _other(c: TrafficCar, inside: bool) -> Node3D:
	var t := c._mouth() if c.spur == TrafficCar.Spur.NONE else c._at
	if inside and t != null:
		return t.moving if t.moving != null else t.leaving
	var best: Node3D = null
	var best_m := 60.0
	for o in TrafficCar._all:
		if o != c and o.active and o.visible and o.route == c.route and not o.off_road() and o.speed > 1.0:
			var to := c._pos - o._pos
			if to.dot(o._heading) > 0.0 and to.length() < best_m:
				best = o
				best_m = to.length()
	return best


## What sort of vehicle: car, truck, van, pickup, tractor (the user, 2026-12-30: "they call trucks cars").
static func noun(n: Node3D) -> String:
	if n is Camper:
		return "van"
	var c := n as TrafficCar
	if c == null:
		return "car"
	var kind: String = (c as JunctionJam.Car).kind if c is JunctionJam.Car else c._kind()
	if c is Lorry or kind in ["truck", "tanker"]:
		return "truck"
	return "car" if kind in ["hatch", "estate"] else kind


## "white car", "truck": himself, for those who look for him in the mirror.
static func look_of(c: TrafficCar) -> String:
	return name_of(c).trim_prefix("the ").replace("tank truck", "truck")


static func in_knot(c: TrafficCar) -> bool:
	return c is JunctionJam.Car and (c as JunctionJam.Car).knot


# --- why it stands: [what it is about (CarWords), who is in the way, left or right]

## What it waits for; empty when there is nothing a player needs to know.
static func why(c: TrafficCar) -> Array:
	if c.nails != null or c._backing or c._aside_t > 0.0 or (c._sent and c._touch_t > 0.0):
		return []                        # busy, or standing where a player sent it
	if c._turn >= 0.0:
		return _by_whom(c) if c.waiting else []
	if c.spur != TrafficCar.Spur.NONE:
		if c.waiting:
			return _by_whom(c)
		if c.spur == TrafficCar.Spur.LEAVING and c._line_s < c._give_way + 0.1:
			return ["other", "your van", ""] if _van_on_way(c, c._at, false) else ["gap", "", _way(c, c._at)]
		return []
	var lead := c._lead
	if lead != null and is_instance_valid(lead) and (c.waiting or c.mood != null or c._lead_gap < c._lead_room + 2.0):
		var o := lead as TrafficCar
		if o == null:
			return in_way(lead)
		if o.direction == c.direction and o.spur == TrafficCar.Spur.NONE and o._turn < 0.0 and o._aside_t <= 0.0 \
				and o.wreck == TrafficCar.Wreck.NONE and not in_knot(o):
			return []                    # in a queue: the first one explains
		return in_way(o)
	var t := c._mouth()
	if t != null and absf(c.progress - float(t.i)) < 14.0:
		if _van_on_way(c, t, true):
			return ["other", "your van", ""]
		if not t.lets_in(c):
			return ["taken", "", _way(c, t)]
		return [] if t.gap(c, c.direction, false, 5.0) else ["gap", "", _way(c, t)]      # only with somebody really coming
	return []


static func _way(c: TrafficCar, t: Turning) -> String:
	return "right" if t.crosses(c.direction) else "left"


static func _by_whom(c: TrafficCar) -> Array:
	var says := []
	var there := c._in_the_way(true)
	if c._turn < 0.0:                    # what he brakes for (_drive_spur looks a little further than _in_the_way)
		there.append_array(c._hits(c._probe_pose(3.5), Vector3(c.half_width * 2.0, 1.1, 3.5), false))
	for n in there:
		if n is PlayerRig:
			return in_way(n)             # whatever else stands there too
		var o := n as TrafficCar
		if says.is_empty() and name_of(n) != "something" and not (o != null and o.spur == TrafficCar.Spur.AWAY and not o.visible):
			says = in_way(n)
	return says                          # nothing he could name: "get something out of my way" helps nobody


static func in_way(n: Node3D) -> Array:
	if n is PlayerRig:
		return ["you", "", ""] if (n as PlayerRig).seat == null else ["other", "your van", ""]
	return ["other", name_of(n), ""]


## Another one as it looks from outside.
static func name_of(n: Node3D) -> String:
	if n is Camper:
		return "your van"
	if n is Naresh:
		return "that man"
	var c := n as TrafficCar
	if c == null:
		return "something"
	var kind: String = (c as JunctionJam.Car).kind if c is JunctionJam.Car else c._kind()
	if c is Lorry and kind != "tanker":
		return "the truck"
	match kind:
		"truck": return "the truck"              # a white box behind a painted cab: no one colour
		"tanker": return "the tank truck"
		"hatch", "estate": kind = "car"
	var k := TrafficCar.PAINT.find(c._paint)
	return "the " + (PAINTS[k] + " " if k >= 0 else "") + kind


## Does the players' van stand on its way into (or out of) the side road?
static func _van_on_way(c: TrafficCar, t: Turning, into: bool) -> bool:
	var van := c.get_tree().get_first_node_in_group("camper") as Camper
	if van == null or van.linear_velocity.length() > 0.5 or van.global_position.distance_to(c._pos) > 30.0:
		return false
	var line := t.line(c.direction, into)
	for k in range(0, line.size(), 4):
		if absf(line[k].y - van.global_position.y) < 3.0:
			var p := van.to_local(line[k])
			if absf(p.x) < 1.1 + c.half_width and absf(p.z + TrafficCar.VAN_MID) < TrafficCar.VAN_HALF + 0.5 and line[k].distance_to(c._pos) < 22.0:
				return true
	return false


# --- after a sign from a player

## Called by TrafficCar._answer_wave: what the driver says to the sign.
static func answer(c: TrafficCar, yes: bool) -> void:
	var talk := c.traffic.get_node_or_null("CarTalk") as CarTalk if c.traffic != null else null
	if talk == null or in_knot(c):
		return
	talk._speak(c, reply_to(c, yes), 3.0)
	if yes:
		talk._why.erase(c)


static func reply_to(c: TrafficCar, yes: bool) -> Array:
	if c._waved == 0 and not c._undo:
		if c._plan_kind == TrafficCar.Plan.ROUND:
			return ["ok_round"]
		if c._plan_kind == TrafficCar.Plan.ASIDE:
			return ["ok_aside" if yes else "no_side"]
		return ["no_round"]
	var on := c._waved > 0
	if yes:
		if not c._room_to_go(on):
			return ["ok_later"]              # another one has to move first
		return ["ok_on" if on else "ok_back"]
	for n in c._in_the_way(on):
		if on:
			return in_way(n)
		return ["you_behind"] if n is PlayerRig else ["other_behind", name_of(n)]
	return ["no_front" if on else "no_back"]


# --- its lamps

## It wants into or out of a side road: then its indicator says which way, stuck or not.
static func turns_off(c: TrafficCar) -> bool:
	if c._blink != 1 and c._blink != 2:
		return false
	if c.spur != TrafficCar.Spur.NONE:
		return true
	var t := c._mouth()
	return t != null and c._turn < 0.0 and not c._backing and absf(c.progress - float(t.i)) * Route.SAMPLE_SPACING < 60.0
