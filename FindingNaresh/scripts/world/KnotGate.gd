class_name KnotGate
extends KnotPuzzle

## The first jam of the game, right before P1's gate (the user approved it, 2026-12-28: design/opening_ideas, part D). It
## teaches the one thing all the others need: get out, stand where a driver sees you, wave.
## A hatch tried to overtake a truck in the near lane, an estate came the other way: he stopped with his nose across the truck's
## front corner (List 15, 7). The truck cannot move for the hatch, the hatch for the estate, the estate for the hatch. One wave
## and he backs in behind the truck; the truck drives off by himself with a toot, the estate passes, the rest follow, all in
## their own lane.
## Whatever a newcomer tries first gets an answer that leads on: waiting, the horn, driving round, pushing, knocking, waving
## the wrong way. Each shows with the arm what he means. If the estate is waved back far enough that counts as well.

const JamGoal := preload("res://scripts/ui/JamGoal.gd")
const GATE_X := -6.0              ## m along the lane from the junction's middle (KnotBarrier.GATE)
const SEEN := 27.0                ## m from the gate: from here they see each other
const CALLS := 17.5               ## m from the gate: at the road; now he calls (List 14, 5)
const FIRST_AFTER := 0.4          ## s until he does
const TRUCK_OFF := 0.7            ## s after his way is clear the truck sets off
const AGAIN_AFTER := 7.0
const WINDOW := 1.9               ## m from his door

## What he is about -> what he says, the first time and after that.
const HATCH := {
	"ask": ["Hey, red van! Is there anything behind my car? I can't see!"],
	"ask on foot": ["Hey! Is there anything behind my car? I can't see clearly!"],
	"again": ["I tried to overtake the truck. Now I'm stuck! Stand here and wave me back!", "I can't back up alone. Get out and wave me back, please!"],
	"horn": ["Honking won't help! Stand here, where I can see you!", "I hear you! But I need somebody to wave me back!"],
	"round": ["You won't fit through there! See me back first!", "No room! Get out and wave me back!"],
	"push": ["Hey! Give me room!", "Don't push! Get out and wave me back!"],
	"knock": ["Not here! Stand in front of my bonnet, where I can see you!", "Over there, in front of my car!"],
	"front": ["Is there anything behind my car? I can't see clearly."],
	"on": ["Forward? I can't! {who} is right there!", "I can't go forward, {who} is in the way!"],
	"back": ["Thank you! Backing up!"],
	"room": ["Oh, that works too! Thanks!"],
}
const ESTATE := {
	"again": ["Get in front of him and tell him to go back!", "Go and stand in front of {who}! Tell him to go back!"],
	"horn": ["Not me! {who} has to back up!"],
	"round": ["There's no room for you! Wave {who} back first!"],
	"push": ["Hey! Give me room!", "Careful, my car! Get out and wave {who} back!"],
	"knock": ["Not me! Go and stand in front of {who}!"],
	"on": ["I'd love to! But {who} is in my way. Wave him back!"],
	"back": ["Me? OK, I'll back up."],
}
const TRUCK := {
	"near": ["I can't move, he cut right in front of me! Get him to back up!"],
	"knock": ["I can't move, he cut right in front of me! Get him to back up!", "Not me! Go and wave {who} back!"],
	"back": ["Me? No, {who} has to back up! He's right in front of me!"],
	"on": ["I'd love to! But {who} is right in front of me. Wave him back!"],
	"go": ["Finally! Thank you!"],
}
## Any of them, when it is the players' own van that stands in the way.
const VAN := {
	"van_behind": ["Your van's behind me. Can you move it?", "I can't back up, your van's behind me. Can you move it?"],
	"van_beside": ["Your van's right beside me. Can you move it?", "I can't back up, your van's too close. Can you move it?"],
	"van_ahead": ["Your van's in my way. Can you move it?", "I'd love to go! But your van's in front of me. Can you move it?"],
}
const QUEUE := {
	"on": ["I can't! {who} is in the way!"],
	"back": ["Not me! {who} has to move first!"],
	"knock": ["I'm only waiting. {who} has to move first!"],
}

var _times := {}                  ## what about -> how often
var _quiet := 0.0                 ## s since anybody said anything
var _stands_t := 0.0
var _shoves_t := 0.0
var told: Array[String] = []      ## what was answered so far (tests)
var called_t := 0.0               ## s since he first called (JamGoal)
var _truck_t := 0.0               ## s the truck's way has been clear


func hatch() -> Piece:
	return cars[0]


func estate() -> Piece:
	return cars[1]


func truck() -> Piece:
	return cars[2]


## The two that everybody else waits for are out of it.
func _two_gone() -> bool:
	return not hatch().knot and not estate().knot


func gate() -> Vector3:
	return spot(GATE_X, 0.0)


## m from the middle of the lane, on the gate's side.
func road_dist(p: Vector3) -> float:
	return -(p - gate()).dot((spot(GATE_X, 5.0) - gate()).normalized())


## Where he wants you.
func _here() -> Vector3:
	var h := hatch()
	return h._pos + h._heading * (h.body_half + 1.3) + Vector3.UP * 0.4


func start_now() -> void:
	super()
	called_t = 0.0
	_truck_t = 0.0
	_times.clear()
	told.clear()
	_quiet = 0.0
	_stands_t = 0.0
	_shoves_t = 0.0


## `at`: what he points at, a car or a place.
func _tell(c: Piece, about: String, at: Variant, secs := 4.0) -> void:
	var from: Array = (HATCH if c == hatch() else ESTATE if c == estate() else TRUCK if c == truck() else QUEUE).get(about, VAN.get(about, []))
	var key := "%s %s" % [c.who, about]
	var n := int(_times.get(key, 0))
	_times[key] = n + 1
	told.append(key)
	var words: String = from[mini(n, from.size() - 1) if n < from.size() else n % from.size()]
	var who := looks(at as Node3D) if at is Node3D else looks(estate() if c == hatch() else hatch())
	var starts := words.contains("! {who}") or words.begins_with("{who}")
	words = words.format({"who": who[0].to_upper() + who.substr(1) if starts else who})
	for o in cars:
		if o != c:
			CarBubble.hush(o)
	secs = maxf(secs, CarBubble.time_for(words))
	CarBubble.say(c, words, secs, Vector3.ZERO, 3)
	c.about = "help"                      # gone as soon as he drives (STANDING)
	c.said_t = secs
	_quiet = -secs + 3.5                  # the quiet starts when it has been read
	if at != null:
		c.sent = at as Node3D if at is Node3D else null
		c.sent_at = at if at is Vector3 else Vector3.INF
		c.sent_t = secs
		c.arm_yes = false
		c.arm_t = secs
	print("[jam] gate, %s: %s" % [key, words])


## No chatter here: only what helps.
func _talk(delta: float) -> void:
	for c in cars:
		c.said_t -= delta


func _plead(delta: float) -> void:
	var h := hatch()
	var e := estate()
	_quiet += delta
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if called_t > 0.0:
		called_t += delta
	var near: PlayerRig
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		if p.global_position.distance_to(gate()) < (SEEN if called_t > 0.0 else CALLS) and (near == null or p.global_position.distance_to(gate()) < near.global_position.distance_to(gate())):
			near = p
		var huds: Variant = get_tree().current_scene.get("huds")
		if huds is Array and p.index < (huds as Array).size() and p.global_position.distance_to(gate()) < SEEN:
			JamGoal.put(p, self, huds[p.index])
	h.man.poised = false
	if near == null or not h.knot or h.order != NONE or not h.strayed:
		_near_t = _near_t if near != null else 0.0
		return
	_near_t += delta
	# he meets your eyes, his hand comes up a little
	var before: PlayerRig
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		if p.seat == null and _prompt(p, h) != "" and p.global_position.distance_to(_nose(h)) < REACH and not at_window(p, h):
			before = p
	h.man.poised = before != null
	_stands_t = _stands_t + delta if before != null else 0.0
	if _near_t > FIRST_AFTER and int(_times.get("1 ask", 0)) + int(_times.get("1 ask on foot", 0)) == 0:
		called_t = 0.01
		_tell(h, "ask" if near.seat != null else "ask on foot", null if near.seat != null else _here(), 5.0)
		return
	if e.order != NONE or e.speed > 0.05 or not _press.is_empty():
		return
	for c: Piece in [h, e]:
		if c.van_waits:                   # nothing else helps him now
			if _quiet > AGAIN_AFTER:
				_van_says(c)
			return
	if _shoved(van, delta) or _truck_says():
		return
	if before != null and _stands_t > 0.8 and _quiet > 1.5 and not _times.has("1 front"):
		if before.hand_free():
			_tell(h, "front", null, 5.0)
		else:
			_times["1 front"] = 1
			before.think("I need a free hand to wave. I'll put this down.", 5.0, before.dev.glyph("drop"), func() -> bool: return not before.hand_free())
	elif _near_t > FIRST_AFTER + 1.0 and _quiet > AGAIN_AFTER:
		if int(_times.get("1 again", 0)) > int(_times.get("2 again", 0)):
			_tell(e, "again", h)
		else:
			_tell(h, "again", _here())


## With the van against a car, or at a gap that is none.
func _shoved(van: Camper, delta: float) -> bool:
	if van == null or van.driver == null or van.global_position.distance_to(gate()) > 17.0:
		_shoves_t = 0.0
		return false
	var gas: float = van.driver.dev.throttle() if van.driver.dev != null else 0.0
	_shoves_t = _shoves_t + delta if gas > 0.2 and van.linear_velocity.length() < 1.2 else 0.0
	if _quiet < 2.2:
		return false
	for c: Piece in [hatch(), estate()]:
		if gap_of(box_of(van), box_of(c)) < 0.35 and (_shoves_t > 0.1 or van.linear_velocity.length() > 0.3):
			c._show_brakes(true)
			c._toot_t = 0.0
			c.honk()
			_tell(c, "push", null)
			return true
	if _shoves_t > 0.7:
		_tell(hatch(), "round", _here())
		return true
	return false


## The van's horn.
func _horn() -> void:
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van == null or van.attack == null or van.attack.last_honk_ms == _horn_ms:
		return
	var ms := van.attack.last_honk_ms
	var fresh := GameClock.ms() - ms < 500 and ms - _horn_ms > 900
	_horn_ms = ms
	if fresh and van.global_position.distance_to(gate()) < SEEN and hatch().knot and hatch().strayed and hatch().order == NONE and quiet():
		if hatch().van_waits:
			_van_says(hatch())
		elif int(_times.get("1 horn", 0)) == 1 and int(_times.get("2 horn", 0)) == 0:
			_tell(estate(), "horn", hatch())
		else:
			_tell(hatch(), "horn", _here())


# --- on foot

## At his door: there he only tells you where to stand.
func at_window(p: PlayerRig, car_: Car) -> bool:
	var c := car_ as Piece
	if not c.knot or p.seat != null or c.speed > 0.05 or c.order != NONE:
		return false
	var d := c.to_local(p.global_position)
	return d.x > 0.0 and d.x - c.half_width < WINDOW and d.z > -c.body_half + (0.3 if c.parked else 1.3) and d.z < (0.0 if c.parked else 1.6) and absf(d.y) < 2.5


func _knock_window(p: PlayerRig, car_: Car) -> void:
	idle = 0.0
	Sfx.play3d("hit_metal", car_.man.global_position, -6.0)
	print("[jam] P%d knocks on the window of the %s" % [p.index + 1, car_.who])
	_knocked(car_ as Piece)


func _knocked(c: Piece) -> void:
	if c.van_waits:
		_van_says(c)
	elif c == hatch():
		_tell(c, "knock", _here())
	elif c == truck():
		_tell(c, "knock", null)
	else:
		_tell(c, "knock", hatch() if hatch().knot else estate() if estate().knot and c != estate() else truck())


## His head against the car.
func _knock(p: PlayerRig, car_: Car) -> void:
	var c := car_ as Piece
	super(p, c)
	_knocked(c)


func _wave(p: PlayerRig, car_: Car, what: int) -> void:
	var c := car_ as Piece
	if not c.knot:
		return
	if c.tail:
		_wave_other(p, c, what)
		return
	idle = 0.0
	helped = true
	signs += 1
	_hand(p, "on" if what == ON else "back", c)
	var other := estate() if c == hatch() else hatch()
	if what == BACK and _can_back(c) and _van_shuts(c, _back_goal(c)):
		_wait_for_van(c)
		return
	if what == ON and _van_ahead(c):
		return
	var yes: bool = _open(c, c.at - c.spaces) and c.at > c.least if what == BACK else _on_way(c) == null
	print("[jam] P%d waves %s %s: %s" % [p.index + 1, c.who, "on" if what == ON else "back", "yes" if yes else "no"])
	if not yes:
		c._toot_t = 0.0
		c.honk()
		if what == ON:
			_tell(c, "on", other if other.knot else null)
		else:
			_speak(c, "back_end")
		_answer(c, false)
		c.arm_t = 4.0
		return
	moved += 1
	c.sent_t = 0.0
	_answer(c, true)
	c.help = "on"
	c.van_goal = _back_goal(c)
	_go(c, what)
	if what == BACK:
		_tell(c, "back", null, 3.0)
	else:
		_speak(c, "going")
	c.about = "backing" if what == BACK else "going"


func _van_says(c: Car) -> void:
	_tell(c as Piece, _van_where(c), _van())


func _says_backing(c: Car) -> void:
	moved += 1
	c.help = "on"
	_tell(c as Piece, "back", null, 3.0)
	c.about = "backing"


## Nobody else in his way, only the van: he says so, and goes by himself once it is gone (KnotPuzzle._mood).
func _van_ahead(c: Piece) -> bool:
	if _on_way(c) != null or not _in_his_way(c) is Camper:
		return false
	c._toot_t = 0.0
	c.honk()
	_answer(c, false)
	_tell(c, "van_ahead", _van())
	return true


func works(car_: Car, what: int) -> bool:
	var c := car_ as Piece
	if what == ON:
		return _in_his_way(c) == null and (not c.tail or _may_follow(c))
	return not c.tail and _can_back(c) and not _van_shuts(c, _back_goal(c))


## The truck and those behind the two: they tell who has to go first.
func _wave_other(p: PlayerRig, c: Piece, what: int) -> void:
	idle = 0.0
	helped = true
	signs += 1
	_hand(p, "on" if what == ON else "back", c)
	var o := _on_way(c)
	if what == ON and _van_ahead(c):
		return
	var yes := what == ON and _may_follow(c)
	print("[jam] P%d waves %s %s: %s" % [p.index + 1, c.who, "on" if what == ON else "back", "yes" if yes else "no"])
	_answer(c, yes)
	if yes:
		c.sent_t = 0.0
		c.help = "on"
		_go(c, ON)
		if c == truck():
			_truck_goes()
			return
		_speak(c, "going")
		c.about = "going"
		return
	c._toot_t = 0.0
	c.honk()
	if o == null:
		o = hatch() if hatch().knot else estate() if estate().knot else truck()
	_tell(c, "on" if what == ON else "back", null if o == c else o)
	c.arm_t = 4.0


## Somebody on foot comes near the truck: once its driver says why he stands there.
func _truck_says() -> bool:
	var t := truck()
	if _times.has("3 near") or _times.has("3 knock") or _quiet < 0.0 or called_t < 3.0:
		return false
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		var d := t.to_local(p.global_position)
		if p.seat == null and Vector2(maxf(0.0, absf(d.x) - t.half_width), maxf(0.0, absf(d.z) - t.body_half)).length() < 2.6:
			_tell(t, "near", hatch(), 4.0)
			return true
	return false


## The hatch is out of his way: he needs no sign.
func _mood(car_: Car, delta: float) -> void:
	var c := car_ as Piece
	if c == truck() and c.order == NONE:
		var free := _may_follow(c) and _clear(c) and _in_front(c) == null
		_truck_t = _truck_t + delta if free else 0.0
		if _truck_t > TRUCK_OFF:
			_go(c, ON)
			_truck_goes()
	super(c, delta)


func _truck_goes() -> void:
	_toots(truck())
	_tell(truck(), "go", null, 3.0)
	truck().about = "going"


func _toots(c: Piece) -> void:
	c._toot_t = 0.0
	c._toot = -1.0
	c.honk()


## Nose against nose: the hatch stands across the truck's corner, and before the hatch is the estate.
func _count() -> void:
	super()
	var h := hatch()
	var e := estate()
	if not h.knot or not h.strayed or _nose_at(h) < 12.5:
		return
	_seen[Vector2i(5, 0)] = h
	if e.knot and absf(_nose_at(e) - float(e.begins)) < 1.4:
		_seen[Vector2i(6, 0)] = e


## The hatch stands a hand's width from the truck, and gets out along it either way: there he only takes care not to touch.
func _squeeze(c: Car, box_there: Array, near: float) -> float:
	var t := box_of(truck())
	return 0.03 if c == hatch() and (box_there[0] as Vector2).distance_to(t[0]) < 0.2 else near


## Nothing to work out here.
func _think() -> void:
	pass


func first_to_go() -> Piece:
	return hatch() if hatch().knot and hatch().strayed else null


## The three that are stuck stand as people do who met there: the hatch aslant, the other two a little to the middle.
func _middles(c: Piece) -> PackedVector3Array:
	var over := c.who == "1" and c.track.has(Vector2i(1, 1))
	if not over and not c.who in ["2", "3"]:
		return super(c)
	var raw := PackedVector3Array()
	for k in (c.track.size() - 1) * FINE + 1:
		var n := float(k) / FINE
		var x := (float(c.track[0].x) + n * (1.0 if c.track[0].x < 0 else -1.0) - 7.5) * CELL
		var y := -2.4
		if over:                              # n 8.5: behind the truck, 13.5: stuck
			x = x if n < 8.5 else lerpf(-21.0, -9.0, (n - 8.5) / 5.0) if n < 13.5 else lerpf(-9.0, -1.5, (n - 13.5) / 3.5) if n < 17.0 else x - 2.0 * CELL
			y = 2.4 - 4.8 * smoothstep(-21.5, -14.0, x) + 4.8 * smoothstep(-14.7, -2.7, x)
		elif c.who == "2":
			y += 1.3 * smoothstep(-13.0, -5.5, x) * (1.0 - smoothstep(6.0, 14.0, x))
		else:
			x += 1.3
			y = 2.4 - 0.4 * smoothstep(-34.0, -20.0, x) * (1.0 - smoothstep(-8.0, 4.0, x))
		raw.append(spot(x, y))
	return raw


## Those who come up behind: from the west until the truck is away, from the east only until the overtaking is done.
func hold_off(o: TrafficCar) -> void:
	if o.direction < 0 and _two_gone() and not cars[3].knot:
		return
	super(o)


## West of the gate the estate goes down the side road by P1's house, as everybody does there.
func _release(car_: Car) -> void:
	var c := car_ as Piece
	var home: Turning = traffic.turnings["home"]
	var down: bool = c == estate() and home.road == turning.road and turning.i - home.i < 30 and turning.i > home.i
	if c == hatch():
		_toots(c)                         # two tiny toots
	super(c)
	if not down:
		return
	var line := home.line(c.direction, true)
	var best := 0
	for k in line.size():
		if line[k].distance_squared_to(c._pos) < line[best].distance_squared_to(c._pos):
			best = k
	c._at = home
	c._line = line
	c._line_s = float(best) * LEN
	c._line_end = float(line.size() - 1) * LEN - 1.5 - c.body_half
	c.spur = TrafficCar.Spur.ARRIVING
	c.ends = [home, traffic.turnings["mill"]]
	c.last = home.i
	c._shift = c._pos - line[best]
	c._shift_s = c._line_s
	c._stuck_t = 0.0
	home.moving = c


## The estate is out as soon as he is past the hatch: the side road is right there.
func _make() -> void:
	super()
	var e := estate()
	e.out_no = EXTRA + EAST - 3
	e.out_at = e.stands[e.out_no] - 0.2
	for c: Piece in [cars[2], cars[3], cars[4]]:       # no hazards; those behind wait and follow
		c.parked = false
		c.tuck = -1
	var own := spaces_of("W", "E", null, narrow)
	hatch().way0 = [hatch().track, hatch().out_no]
	hatch().home_way = [own, own.size() - 2]


## In P1's drive, behind the gate.
func from_van() -> Transform3D:
	var at := spot(GATE_X, -15.0)
	var f := spot(GATE_X, 0.0) - at
	f.y = 0.0
	return Transform3D(Basis.looking_at(f.normalized(), Vector3.UP), at)
