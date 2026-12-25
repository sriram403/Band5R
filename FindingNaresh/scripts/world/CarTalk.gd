class_name CarTalk
extends Node

## Ordinary drivers say why they stand (the user, 2026-12-25: "a text bubble when they get stuck ... so it's clear
## whether they are gonna move, what's blocking them"), each in his own voice (CarWords). One node for the whole
## traffic, child of Traffic. Only near somebody on foot, only after a while, at most two at once. A queue: only its
## first car explains. Those in the knot (JunctionJam) speak for themselves.

const EVERY := 0.25              ## s between two looks round
const NEAR := 25.0               ## m from somebody on foot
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
	for p in get_tree().get_nodes_in_group("player"):
		if p is PlayerRig and (p as PlayerRig).seat == null:
			feet.append((p as PlayerRig).global_position)
	var near := []                       # [m, car], those with something to say perhaps
	var up := 0
	for c: TrafficCar in _cars():
		var m := INF
		if c.active and c.visible and c.spur != TrafficCar.Spur.AWAY and c.wreck == TrafficCar.Wreck.NONE:
			for f in feet:
				m = minf(m, f.distance_to(c._pos))
		if m > NEAR:
			_forget(c)
			continue
		if in_knot(c):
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
		var stands := c.speed < 0.2 or (c.mood != null and c.speed < 1.5)
		_still[c] = float(_still.get(c, 0.0)) + dt if stands else 0.0
		if not stands:
			if _why.has(c) and c.speed > 0.6 and not c._backing:
				var was: Array = _why[c]["why"]
				_why.erase(c)
				if not _reply.has(c) and up < MOST:
					_speak(c, ["thanks" if was[0] == "you" or was[1] == "your van" else "going"], 2.5)
					up += 1
			continue
		if float(_still[c]) >= (VAN_AFTER if c._lead is Camper else AFTER) and not _reply.has(c):
			near.append([m - (3.0 if _why.has(c) else 0.0), c])      # who is speaking goes on: no flicker between two
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for row: Array in near:
		var c: TrafficCar = row[1]
		var w := why(c) if up < MOST else []
		if w.is_empty():
			continue                     # `_why` stays until he drives: the way just got free, then he says thanks
		up += 1
		var now: Dictionary = _why.get(c, {})
		if now.is_empty() or now["why"] != w or float(now["s"]) > AGAIN:
			now = {"why": w, "words": words(c, w), "s": 0.0}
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
	return CarWords.line(c.mind, c.temper == TrafficCar.Temper.FAST, w[0], w[1] if w.size() > 1 else "", w[2] if w.size() > 2 else "")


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
		return ["gap" if t.lets_in(c) else "taken", "", _way(c, t)]
	return []


static func _way(c: TrafficCar, t: Turning) -> String:
	return "right" if t.crosses(c.direction) else "left"


static func _by_whom(c: TrafficCar) -> Array:
	for n in c._in_the_way(true):
		var o := n as TrafficCar
		if o != null and o.spur == TrafficCar.Spur.AWAY and not o.visible:
			continue
		return in_way(n)
	return ["other", "something", ""]


static func in_way(n: Node3D) -> Array:
	return ["you", "", ""] if n is PlayerRig else ["other", name_of(n), ""]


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
