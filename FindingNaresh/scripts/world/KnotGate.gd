class_name KnotGate
extends KnotPuzzle

## The first jam of the game, right before P1's gate (the user approved it, 2026-12-28: design/opening_ideas, part D). It
## teaches the one thing all the others need: get out, stand where a driver sees you, wave.
## A delivery truck stands parked in the far lane, a hatch has pulled round it into the near lane and faces a calm estate; the
## gap between the two lies before the gate, behind the hatch the road is free. One wave and he backs in behind the truck, the
## estate passes, he goes round the truck with two toots, and the truck's driver is done as well.
## Whatever a newcomer tries first gets an answer that leads on: waiting, the horn, driving round, pushing, knocking, waving
## the wrong way. Each shows with the arm what he means. If the estate is waved back far enough that counts as well.

const JamGoal := preload("res://scripts/ui/JamGoal.gd")
const GATE_X := -6.0              ## m along the lane from the junction's middle (KnotBarrier.GATE)
const SEEN := 27.0                ## m from the gate: from here they see each other
const FIRST_AFTER := 1.8          ## s until he calls
const AGAIN_AFTER := 7.0
const WINDOW := 1.9               ## m from his door

## What he is about -> what he says, the first time and after that.
const HATCH := {
	"ask": ["Red van! Can you get out and see me back?"],
	"ask on foot": ["Hello! Can you see me back? I can't see behind me!"],
	"again": ["Here! Stand here, where I can see you, and wave me back!", "I can't back up alone. Get out and wave me back, please!"],
	"horn": ["Honking won't help! Stand here, where I can see you!", "I hear you! But I need somebody to wave me back!"],
	"round": ["You won't fit through there! See me back first!", "No room! Get out and wave me back!"],
	"push": ["Hey! Give me room!", "Don't push! Get out and wave me back!"],
	"knock": ["Not here! Stand in front of my bonnet, where I can see you!", "Over there, in front of my car!"],
	"front": ["Yes, right there! Now wave me back!"],
	"on": ["Forward? I can't! {who} is right there!", "I can't go forward, {who} is in the way!"],
	"back": ["Thank you! Backing up!"],
	"room": ["Oh, that works too! Thanks!"],
}
const ESTATE := {
	"again": ["He can't see behind him. Can you wave him back?", "Somebody has to wave {who} back. He's got all that room!"],
	"horn": ["Not me! {who} has to back up!"],
	"round": ["There's no room for you! Wave {who} back first!"],
	"push": ["Hey! Give me room!", "Careful, my car! Get out and wave {who} back!"],
	"knock": ["Not me! Go and stand in front of {who}!"],
	"on": ["I'd love to! But {who} is in my way. Wave him back!"],
	"back": ["Me? OK, I'll back up."],
}

var _times := {}                  ## what about -> how often
var _quiet := 0.0                 ## s since anybody said anything
var _stands_t := 0.0
var _shoves_t := 0.0
var told: Array[String] = []      ## what was answered so far (tests)


func hatch() -> Piece:
	return cars[0]


func estate() -> Piece:
	return cars[1]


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
	_times.clear()
	told.clear()
	_quiet = 0.0
	_stands_t = 0.0
	_shoves_t = 0.0


## `at`: what he points at, a car or a place.
func _tell(c: Piece, about: String, at: Variant, secs := 4.0) -> void:
	var from: Array = (HATCH if c == hatch() else ESTATE)[about]
	var key := "%s %s" % [c.who, about]
	var n := int(_times.get(key, 0))
	_times[key] = n + 1
	told.append(key)
	var words: String = from[mini(n, from.size() - 1) if n < from.size() else n % from.size()]
	var who := looks(at as Node3D) if at is Node3D else looks(hatch() if c == estate() else estate())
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
	var near: PlayerRig
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		if p.global_position.distance_to(gate()) < SEEN and (near == null or p.global_position.distance_to(gate()) < near.global_position.distance_to(gate())):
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
		_tell(h, "ask" if near.seat != null else "ask on foot", null if near.seat != null else _here(), 5.0)
		return
	if e.order != NONE or e.speed > 0.05 or not _press.is_empty():
		return
	if _shoved(van, delta):
		return
	if before != null and _stands_t > 0.8 and _quiet > 1.5 and not _times.has("1 front"):
		if before.hand_free():
			_tell(h, "front", null, 5.0)
		else:
			_times["1 front"] = 1
			before.think("I need a free hand to wave. I'll put this down.", 5.0, before.dev.glyph("interact"))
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
	var fresh := Time.get_ticks_msec() - ms < 500 and ms - _horn_ms > 900
	_horn_ms = ms
	if fresh and van.global_position.distance_to(gate()) < SEEN and hatch().knot and hatch().strayed and hatch().order == NONE and quiet():
		if int(_times.get("1 horn", 0)) == 1 and int(_times.get("2 horn", 0)) == 0:
			_tell(estate(), "horn", hatch())
		else:
			_tell(hatch(), "horn", _here())


# --- on foot

## At his door: there he only tells you where to stand.
func at_window(p: PlayerRig, car_: Car) -> bool:
	var c := car_ as Piece
	if c.parked or not c.knot or p.seat != null or c.speed > 0.05 or c.order != NONE:
		return false
	var d := c.to_local(p.global_position)
	return d.x > 0.0 and d.x - c.half_width < WINDOW and d.z > -c.body_half + 1.3 and d.z < 1.6 and absf(d.y) < 2.5


func _knock_window(p: PlayerRig, car_: Car) -> void:
	idle = 0.0
	Sfx.play3d("hit_metal", car_.man.global_position, -6.0)
	print("[jam] P%d knocks on the window of the %s" % [p.index + 1, car_.who])
	_tell(car_ as Piece, "knock", _here() if car_ == hatch() else hatch())


## His head against the car.
func _knock(p: PlayerRig, car_: Car) -> void:
	var c := car_ as Piece
	if c.parked:
		Sfx.play3d("hit_metal", _nose(c) + Vector3.UP, 2.0)
		return
	super(p, c)
	_tell(c, "knock", _here() if c == hatch() else hatch())


func _prompt(p: PlayerRig, c: Car) -> String:
	return "" if (c as Piece).parked else super(p, c)


func _wave(p: PlayerRig, car_: Car, what: int) -> void:
	var c := car_ as Piece
	if not c.knot or c.parked:
		return
	idle = 0.0
	helped = true
	signs += 1
	_hand(p, "on" if what == ON else "back", c)
	var other := estate() if c == hatch() else hatch()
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
	_go(c, what)
	if what == BACK:
		_tell(c, "back", null, 3.0)
	else:
		_speak(c, "going")
	c.about = "backing" if what == BACK else "going"


## West of the gate the estate goes down the side road by P1's house, as everybody does there.
func _release(car_: Car) -> void:
	var c := car_ as Piece
	var home: Turning = traffic.turnings["home"]
	var down: bool = c == estate() and home.road == turning.road and turning.i - home.i < 30 and turning.i > home.i
	if c == hatch():
		c._toot_t = 0.0
		c._toot = -1.0
		c.honk()                          # two tiny toots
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


## In P1's drive, behind the gate.
func from_van() -> Transform3D:
	var at := spot(GATE_X, -15.0)
	var f := spot(GATE_X, 0.0) - at
	f.y = 0.0
	return Transform3D(Basis.looking_at(f.normalized(), Vector3.UP), at)
