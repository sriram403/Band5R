class_name JunctionJam
extends Node

## The knot at a side road (the user, 2026-12-24: "whenever there is a traffic jam in a junction, I should be able
## to get out of the vehicle and clear the traffic"). Five cars of its own stand nosed into each other from three
## sides where the lane meets the turning `AT`; the players get out and wave the drivers back, on, or hold them.
##
## Seen from above, x along the lane, y to its left (the players come from the left):
##   lorry   from the west, wants to turn right into the side road, its nose over the middle
##   hatch   out of the side road, wants east, stuck between the lorry and the pickup
##   estate  going west, its nose at the hatch; van close behind it
##   pickup  overtook those two and now stands on the wrong side, facing the players
## Shortest way out: pickup back behind the queue, hatch out, lorry in, the rest go (searched on paper over all
## 5478 positions; none is a dead end). The estate pushes into any gap that opens, so somebody has to hold it.
##
## Drivers (`TrafficCar.Mind`): passive does as told; careful only drives when all the way is clear; careless
## is on his phone until somebody knocks on his window; arrogant moves once another one has made room; aggressive
## creeps into any gap unless somebody stands in front of him. `JamDriver` shows who is who.

const AT := "town_end"
const LEN := 0.5                  ## Turning.STEP: m between two points of a line
const WAIT_ALL := 240.0           ## s with nobody helping until they sort it out by themselves
const STUCK := 50.0               ## s without anybody getting anywhere: one gives way
const AGAIN := 900.0              ## s before another one may form
const CHANCE := 0.4               ## and then only on some drives past
const REMEMBER := 14.0            ## s a held driver waits after you turned away
const REACH := 8.0              ## m from the nose within which a raised hand counts
const SLOT := 33.0                ## m along the pickup's line where it is back behind the queue
const Man := preload("res://scripts/world/JamDriver.gd")
const Talk := preload("res://scripts/world/JamTalk.gd")
const FEW := ["lorry", "hatch", "estate"]      ## the first knot: calm, on his phone, pushy

enum { NONE, ON, BACK }

var traffic: Traffic
var turning: Turning
var cars: Array[Car] = []
var few := false                  ## the small knot of three
var on := false                   ## a knot stands there now
var calm := false                 ## they sort it out by themselves
var auto := false                 ## forms by itself. OFF until a test run has shown it solved (then: true)
var times := 0                    ## how many so far
var idle := 0.0                   ## s since anybody helped
var helped := false               ## a player gave a sign or knocked since it formed
var stuck := 0.0                  ## s since a car last got anywhere
var rest := 0.0
var _look_t := 0.0
var _alone := 0.0                 ## s nobody has been anywhere near
var _met := false                 ## the dice were thrown for this drive past
var _press := {}                  ## player -> [car, s held, the sign under the hand]
var given := {}                   ## player -> the last sign given (WaveCard)
const SIGN_FROM := 34.0           ## px the mouse goes before it means a sign
var _hands := {}                  ## player -> {"arm", "t", "kind", "car"}
var _step_t := 0.0
const HEARD := 32.0               ## m within which a player reads what they say, on foot or from the van
const PHONE_NEAR := 3.6           ## m from his window: close to the one on his phone
var _signed: Car                  ## the one last signalled: he always answers
var _signed_t := 0.0
var _talk_t := 0.0
var _last_said: Car


## One of the five. Once out of the knot it is an ordinary car until nobody sees it.
class Car extends TrafficCar:
	static var lamp_mat: StandardMaterial3D
	var jam: JunctionJam
	var knot := false
	var kind := "hatch"
	var paint_no := 0
	var who := ""
	var start := 0.0               ## m along its line where it stands in the knot
	var out_at := 0.0              ## m along its line where it is out of the knot
	var back_to := 0.0             ## m along its line, as far as it backs
	var lines: Array[PackedVector3Array] = []
	var merging := false           ## the pickup: behind the queue, on its way back in
	var order := NONE              ## what it does now
	var late := 0.0                ## s until a careless one has understood
	var next := NONE
	var until := 0.0               ## backs as far as this
	var gap_m := 0.0               ## m it can go
	var order_t := 0.0             ## s it has not got on with it
	var held_t := 0.0              ## s it still waits for a raised hand
	var held_by: PlayerRig
	var knocked := 0.0             ## s its driver still minds the knock on the bonnet
	var clear_t := 0.0             ## s the whole way has been clear
	var room_t := 0.0              ## s there has been a gap in front
	var toot_in := 3.0
	var man: Man
	var awake := false             ## the one on his phone: somebody knocked on his window
	var gave := false              ## backed to make room
	var help := ""                 ## what a player did for him, a key of Thanks.LINES
	var forcing := false           ## his way is free but for a player who won't move: at them (Spite)
	var blocker := Vector3.INF
	var arm_t := 0.0
	var arm_yes := false
	var holder: Node3D             ## who is in his way: a car or the van
	var sent: Node3D               ## who has to go first: he points there ...
	var sent_at := Vector3.INF     ## ... or at this place
	var sent_t := 0.0              ## ... for so long
	var say_next := ""             ## what he says after this (JamTalk)
	var about := ""                ## what he spoke of last
	var said := {}                 ## about what -> his last words on it
	var turns := 0
	var van_waits := false         ## told to back up, and the players' van stands there: goes as soon as it is gone
	var van_goal := 0.0            ## m along its line, as far back as he has to get
	var van_t := 0.0               ## s the way back has been free of it
	var said_t := 0.0              ## s his own words still stand: the others' turn does not wipe them

	## In the knot only the side he wants to go blinks: never all four, never forgotten.
	func is_stuck() -> bool:
		return not knot and super()

	func _show_blinkers(delta: float) -> void:
		if knot:
			_mute = false
			_blink_was = _blink
		super(delta)

	func _build() -> void:
		_paint = PAINT[paint_no]
		var size := build_body(self, kind, _paint)
		jam.dress(self)
		mass_kg = 1250.0 if size.z < 4.8 else 3500.0
		body_half = size.z * 0.5
		half_width = size.x * 0.5
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		cs.shape = box
		cs.position = Vector3(0, size.y * 0.5, 0)
		add_child(cs)

	func _ready() -> void:
		super()
		# the driver leans out of the right-hand window (after super: it joins what is there into the body)
		var eye := Vector3(half_width + 0.02, 1.24, -0.05)
		if kind == "truck":
			eye = Vector3(half_width + 0.04, 1.95, -body_half + 0.78)
		elif kind == "van":
			eye = Vector3(half_width + 0.02, 1.62, -body_half + 1.75)
		man = Man.new()
		man.name = "Driver"
		man.position = eye
		man.build(mind, Color(0.86, 0.86, 0.88) if paint_no != 0 else Color(0.25, 0.25, 0.28))
		add_child(man)
		if lamp_mat == null:             # which way he wants to go is read from these: big and bright
			lamp_mat = StandardMaterial3D.new()
			lamp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			lamp_mat.albedo_color = Color(1.0, 0.45, 0.0)
		for b in _blinks:
			b.material_override = lamp_mat
			b.scale = Vector3(2.2, 1.5, 2.2)
		if mind == Mind.AGGRESSIVE:      # his bumper has seen a few others
			add_child(Build.box(Vector3(half_width * 1.7, 0.16, 0.10), ToonMat.make(Color(0.10, 0.10, 0.11)), Vector3(0.05, 0.36, -body_half - 0.05), Vector3(0, 4, 9), "BentBumper"))
			add_child(EngineNote.new())

	## The pushy one's car rocks on its wheels and nudges forward: he can't wait.
	func _position_on_road() -> void:
		super()
		if knot and mind == Mind.AGGRESSIVE and speed < 0.05 and order != BACK:
			var t := float(Engine.get_physics_frames()) / 60.0
			var k := maxf(0.0, sin(t * 4.2))
			# from the line, not from global_basis: that still held the last rocking, and it added up until he stood on his tail
			var h := (_line_point(_line, _line_s + body_half * 0.6) - _line_point(_line, _line_s - body_half * 0.6)).normalized()
			global_transform = Transform3D(Basis.looking_at(h, Vector3.UP) * Basis(Vector3.RIGHT, 0.028 * k), _pos + _heading * 0.10 * k)

	func _drive_spur(delta: float) -> void:
		if knot:
			jam._drive(self, delta)
		else:
			super(delta)


# --- setting it up

static func open(t: Traffic) -> void:
	if not t.turnings.has(AT) or not t.turnings.has("mill") or not t.turnings.has("home"):
		return
	var j := JunctionJam.new()
	j.name = "JunctionJam"
	var heads := DriverHeads.new()
	heads.name = "DriverHeads"
	t.add_child(heads)
	j.traffic = t
	j.turning = t.turnings[AT]
	j.process_physics_priority = 20       # after the cars and the players
	for a in OS.get_cmdline_args() + Args.user():
		if a.begins_with("--playtest") or a == "--nettest" or a == "--shot":
			j.auto = false
	t.jam = j
	t.jams = [j]
	j.add_to_group("jam")
	t.add_child(j)
	j._make()


func _make() -> void:
	var into := turning.line(1, true)
	var out := turning.line(1, false)
	var end := float(out.size() - 1) * LEN
	var wrong := _along(func(_x: float) -> float: return 2.5)
	var tuck := _along(func(x: float) -> float: return lerpf(-2.4, 2.5, smoothstep(9.0, 24.0, x)))
	var west := _along(func(_x: float) -> float: return -2.4)
	#            who       kind      paint mind                            way start       out    back  lines
	for row in [["lorry", "truck", 4, TrafficCar.Mind.CAREFUL, 1, 23.5, 45.0, 3.0, [into]],
			["hatch", "hatch", 0, TrafficCar.Mind.CARELESS, 1, end - 26.0, end - 11.0, 7.0, [out]],
			["estate", "estate", 3, TrafficCar.Mind.AGGRESSIVE, -1, 53.4, 74.0, 4.5, [west]],
			["van", "van", 2, TrafficCar.Mind.PASSIVE, -1, 47.8, 74.0, 4.5, [west]],
			["pickup", "pickup", 1, TrafficCar.Mind.ARROGANT, -1, 57.0, 74.0, 24.0, [wrong, tuck]]]:
		var c := Car.new()
		c.jam = self
		c.name = "Jam_" + String(row[0])
		c.who = row[0]
		c.kind = row[1]
		c.paint_no = row[2]
		c.mind = row[3]
		c.start = row[5]
		c.out_at = row[6]
		c.back_to = c.start - float(row[7])
		for l in row[8]:
			c.lines.append(l)
		c.traffic = traffic
		c.configure(turning.road, 12, turning.road.point_count() - 12, turning.i, row[4])
		c.set_temper(TrafficCar.Temper.NORMAL)
		add_child(c)
		c.set_meta("prompt", "Wave")
		c.set_meta("prompt_fn", _prompt.bind(c))
		c.set_meta("callback", _pressed.bind(c))
		c.set_active(false)
		cars.append(c)


## A line going west along the lane: x from 60 to -40, `side` m left of the middle as you go east.
func _along(side: Callable) -> PackedVector3Array:
	var l := PackedVector3Array()
	for k in 201:
		var x := 60.0 - float(k) * LEN
		l.append(spot(x, side.call(x)))
	return l


## A point of the junction: x m on along the lane, y m to its left.
func spot(x: float, y: float) -> Vector3:
	var r := turning.road
	var at := float(turning.i) + x / Route.SAMPLE_SPACING
	var i := clampi(floori(at), 0, r.point_count() - 2)
	var p := r.point(i).lerp(r.point(i + 1), at - float(i)) - r.right(i).lerp(r.right(i + 1), at - float(i)).normalized() * y
	p.y = turning._height(p)
	return p


## The knot stands there from now on, whoever looks (tests, the test menu; else `_try`).
func start_now() -> void:
	clear_away()
	on = true
	calm = false
	idle = 0.0
	helped = false
	stuck = 0.0
	_alone = 0.0
	times += 1
	_met = true
	for e in traffic.entries:            # whoever was just there is somewhere else
		var o: TrafficCar = e["car"]
		if not o.active or o.route != turning.road:
			continue
		var m := (float(turning.i) - o.progress) * float(o.direction) * Route.SAMPLE_SPACING
		if o._at == turning or absf(m) < 80.0:
			# into a side road of its own, if it has one that isn't this one
			var to: Turning = o.ends[0] if o.ends[0] != null and o.ends[0] != turning else o.ends[1] if o.ends[1] != null and o.ends[1] != turning else traffic.turnings["home"]
			o.put_away(to, 4.0)
		elif m > 0.0 and o.spur == TrafficCar.Spur.NONE:      # on its way here: only as fast as it can still stop gently
			o.speed = minf(o.speed, sqrt(2.0 * 3.0 * (m - 45.0)))
	for c in cars:
		if few and not c.who in FEW:
			continue
		c.awake = false
		c.gave = false
		c.help = ""
		c.forcing = false
		c.spite = null
		c.man.visible = true
		c.knot = true
		c.jam_hold = true
		c.set_active(true)
		c.spur = TrafficCar.Spur.LEAVING
		c._at = turning
		c.merging = false
		c._line = c.lines[0]
		c._line_s = c.start
		c._line_end = float(c._line.size() - 1) * LEN
		c.speed = 0.0
		c.order = NONE
		c.next = NONE
		c.late = 0.0
		c.held_t = 0.0
		c.held_by = null
		c.knocked = 0.0
		c.van_waits = false
		c.clear_t = 0.0
		c.room_t = 0.0
		c.arm_t = 0.0
		c.holder = null
		c.say_next = ""
		c.said_t = 0.0
		c.sent_t = 0.0
		c.sent_at = Vector3.INF
		c._blink = 0
		c._blink = wants(c)
		c.toot_in = randf_range(0.5, 5.0)
		c._touch_t = 0.0
		c._turn = -1.0
		c.wreck = TrafficCar.Wreck.NONE
		c._show(true)
		c.set_meta("on_headbutt", _knock.bind(c))
		c._position_on_road()
		c.reset_physics_interpolation()
	if few:                              # the pushy one right up against the side of the one on his phone
		car("lorry")._line_s -= 1.0        # it stood 7 cm too close for the one on his phone to get out
		car("lorry")._position_on_road()
		car("lorry").reset_physics_interpolation()
		var e := car("estate")
		var h := _box(car("hatch"), car("hatch").start)
		while e._line_s < e.start + 9.0 and gap_of(_box(e, e._line_s + 0.1), h) > 1.3:          # room for somebody to stand between
			e._line_s += 0.1
		e.back_to = e._line_s - 8.0
		e._position_on_road()
		e.reset_physics_interpolation()
	print("[jam] a knot at %s" % AT)


## Something of its own on one of them, before its parts are joined (KnotGate).
func dress(_c: Car) -> void:
	pass


## All five gone at once: only where nobody looks, or before a new one.
func clear_away() -> void:
	for c in cars:
		_store(c)
	if turning.moving is Car:
		turning.moving = null
	on = false


func _store(c: Car) -> void:
	c.knot = false
	CarBubble.hush(c)
	if _signed == c:
		_signed = null
	c.jam_hold = false
	turning.parked.erase(c)
	if c._at != null:
		c._at.parked.erase(c)
		c._at.let_go(c)
	c._heal()
	c.wreck = TrafficCar.Wreck.NONE
	c.spur = TrafficCar.Spur.NONE
	c.set_active(false)


func knotted() -> int:
	var n := 0
	for c in cars:
		n += 1 if c.knot else 0
	return n


func car(who: String) -> Car:
	for c in cars:
		if c.who == who:
			return c
	return null


## Does one form now? When the van drives up, far off, and nobody can see the place.
func _try(van: Camper) -> void:
	if van.driver == null:
		return
	var n := turning.road.nearest(van.global_position.x, van.global_position.z)
	if int(n["index"]) < 0 or float(n["dist"]) > 9.0:
		return
	var x := float(int(n["index"]) - turning.i) * Route.SAMPLE_SPACING
	if absf(x) > 640.0 or absf(x) < 60.0:
		_met = false
		return
	# the first one on the drive on from Town Fuel, whatever happens
	var first := times == 0 and x < 0.0 and int(n["index"]) > 195
	if absf(x) < 160.0 or (_met and not first) or rest > 0.0 or (times == 0 and not first):
		return
	if van.linear_velocity.dot(turning.road.forward(int(n["index"]))) * -signf(x) < 3.0:
		return
	if not first and randf() > CHANCE:
		_met = true
		return
	var eyes := traffic._eyes(van)
	for q in [Vector2(0, 0), Vector2(11, -2), Vector2(4, 3), Vector2(-5, 1), Vector2(1, -9)]:
		if not traffic._hidden(spot(q.x, q.y), eyes, 150.0):
			return
	for e in traffic.entries:             # those near it must be out of sight as well: they are moved
		var o: TrafficCar = e["car"]
		if o.active and o.visible and o.route == turning.road and (o._at == turning or absf(o.progress - float(turning.i)) < 40.0):
			if not traffic._hidden(o._pos, eyes, 100.0):
				return
	start_now()


# --- every tick

func _physics_process(delta: float) -> void:
	rest -= delta
	if not on:
		_look_t -= delta
		if _look_t <= 0.0:
			_look_t = 0.5
			var van := get_tree().get_first_node_in_group("camper") as Camper
			if auto and van != null and traffic.density > 0.3 and traffic.flow:
				_try(van)
			_tidy()
		_hands_tick(delta)
		return
	_hands_tick(delta)
	for c in cars:
		if c.knot:
			_mood(c, delta)
	_talk(delta)
	# the side road is taken by whoever is in its mouth
	var hatch := car("hatch")
	var lorry := car("lorry")
	if hatch.knot and hatch._line_s < hatch.out_at - 5.0:
		turning.leaving = hatch
	elif turning.leaving == hatch:
		turning.leaving = null
	if lorry.knot:
		turning.moving = lorry
	var near := cars[0]._anyone_within(120.0)
	idle += delta if near else 0.0
	stuck += delta if near else 0.0
	if not calm and idle > WAIT_ALL:
		calm = true
		print("[jam] nobody helps: they sort it out")
	_step_t -= delta
	if _step_t <= 0.0:
		_step_t = 1.0
		if calm or not few and stuck > (STUCK if knotted() > 2 else 6.0):      # the last two work it out between them
			_give_way()
		_tidy()
	_alone = 0.0 if near or cars[0]._anyone_within(700.0) else _alone + delta
	if _alone > 20.0:
		clear_away()                     # everybody left: gone when they come back
		rest = AGAIN
	elif knotted() == 0:
		on = false
		rest = AGAIN
		print("[jam] the lane is free")


## Those out of the knot drive on until nobody can see them.
func _tidy() -> void:
	var van := get_tree().get_first_node_in_group("camper") as Camper
	for c in cars:
		if c.active and not c.knot and ((c.spur == TrafficCar.Spur.AWAY and not c.visible)
				or (van != null and not c._anyone_within(250.0) and traffic._hidden(c._pos, traffic._eyes(van), 250.0))):
			_store(c)


## What the driver wants by himself.
func _mood(c: Car, delta: float) -> void:
	c.knocked -= delta
	if c.late > 0.0:
		c.late -= delta
		if c.late <= 0.0:
			_go(c, c.next)
	if c.held_t > 0.0:
		var by := c.held_by
		var stands: bool = by != null and is_instance_valid(by) and by.seat == null and by.knocked_t <= 0.0 \
			and _hands.get(by, {}).get("car") == c and by.global_position.distance_to(_nose(c)) < REACH
		if not stands:
			c.held_t -= delta
			if c.held_t <= 0.0:
				c.held_by = null
	var stop := c.speed < 0.05
	c.arm_t = maxf(0.0, c.arm_t - delta)
	_act(c, delta)
	if not c._looked:
		return
	var dt := TrafficCar.LOOK_EVERY
	if _van_gone(c, dt):
		return
	var through := _clear(c)
	c.clear_t = c.clear_t + dt if through else 0.0
	var gap := _free(c, 1, 3.0, true)
	c.room_t = c.room_t + dt if gap > 1.6 and stop else 0.0
	if c.mind == TrafficCar.Mind.CARELESS and not c.awake and not calm:
		return                            # sees and hears nothing
	if stop and not through and c.arm_t <= 0.0:
		c.toot_in -= dt
		if c.toot_in <= 0.0 and c._anyone_within(90.0):
			c.toot_in = {TrafficCar.Mind.PASSIVE: 30.0, TrafficCar.Mind.CAREFUL: 22.0, TrafficCar.Mind.CARELESS: 17.0,
				TrafficCar.Mind.ARROGANT: 10.0, TrafficCar.Mind.AGGRESSIVE: 7.0}[c.mind] * randf_range(0.7, 1.3)
			c.honk()
	if c.held_t > 0.0 or c.order != NONE or c.late > 0.0 or calm:
		return
	# a clear way out: sooner or later they see it themselves
	var patience: float = {TrafficCar.Mind.PASSIVE: 14.0, TrafficCar.Mind.CAREFUL: 10.0, TrafficCar.Mind.CARELESS: 25.0,
		TrafficCar.Mind.ARROGANT: 3.0, TrafficCar.Mind.AGGRESSIVE: 1.5}[c.mind]
	if c._line_s > c.start + 4.0 or c.awake:
		patience = 1.5                    # once under way nobody needs telling
	elif few:
		patience = minf(patience, 2.5)    # a clear road before him and he sat there (the user, 2026-12-25)
	var p := _in_front(c)
	if p != null and c.clear_t > 0.0:
		_spited(c, p, dt)                 # only the player stops him: holding him while the others sort it out is no spite
		return
	if c.spite != null and not c.forcing:
		Spite.at_last(c)
	if c.clear_t > patience:
		_go(c, ON)
		_speak(c, "going")
	elif c.mind == TrafficCar.Mind.AGGRESSIVE and c.room_t > 4.0:
		_go(c, ON)                        # into any gap, and closes the knot again
		_speak(c, "gap")
		c.honk()
	elif c.mind == TrafficCar.Mind.ARROGANT and c._line_s < c.start - 6.0 and c.room_t > 10.0 and not _faces_hatch():
		_go(c, ON)                        # he waited long enough behind the others


## Somebody on foot right before his bumper.
func _in_front(c: Car) -> PlayerRig:
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		if p.seat != null or p.knocked_t > 0.0:
			continue
		var d := p.global_position - c._pos
		var on := d.dot(c._heading)
		if on > c.body_half - 0.5 and on < c.body_half + 3.5 and absf(d.x * c._heading.z - d.z * c._heading.x) < c.half_width + 0.4:
			return p
	return null


## He could go, if it weren't for `p` (the user, 2026-12-25: "standing in front just to be spiteful"). The kind ones wait;
## the one on his phone rolls into you, the arrogant one pushes, the pushy one drives through.
func _spited(c: Car, p: PlayerRig, dt: float) -> void:
	if Spite.anger(c, p, dt) == Spite.ACTS and c.mind >= TrafficCar.Mind.CARELESS:
		c.forcing = true
		Spite.own_way(c)
		_go(c, ON)


## Moves at whoever stands there; a touch is a touch: sorry, or away.
func _force(c: Car) -> void:
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		if p.seat != null or p.knocked_t > 0.0 or not Spite.shove(c, p):
			continue
		if c.mind == TrafficCar.Mind.AGGRESSIVE and c.speed > 1.5:
			Spite.throw(c, p, c.speed)
			Spite.did(c, "knock")
		elif c.speed > 0.1:
			Spite.did(c, "shove")


## The hatch is out and stands in the lane: up the wrong side again would only end nose to nose with it.
func _faces_hatch() -> bool:
	var h := car("hatch")
	return h.knot and h._line_s > h.start + 4.0


func _nose(c: Car) -> Vector3:
	return c._pos + c._heading * c.body_half


func _go(c: Car, what: int) -> void:
	c.next = NONE
	c.late = 0.0
	c.order = what
	if what == BACK:
		c.forcing = false
		c.gave = true
		c.until = c.back_to
		if c.who != "pickup" and not (few and c.who == "estate"):
			c.until = maxf(c.back_to, c._line_s - (4.5 if c.mind == TrafficCar.Mind.CARELESS else 3.0))
	elif what == ON and c.who == "pickup" and c._line_s < SLOT + 2.0:
		# behind the queue he picks his way: back in if he can, else up the wrong side once more
		c.merging = true
		c._line = c.lines[1]
		if not _clear(c):
			c.merging = false
			c._line = c.lines[0]
	c.gap_m = 0.0
	c.order_t = 0.0
	c._look_t = 0.0


## Drives along its line, only as far as there is room.
func _drive(c: Car, delta: float) -> void:
	c._touch_t = maxf(0.0, c._touch_t - delta)
	var way := 1 if c.order == ON else -1
	_van_came(c)
	if c._looked and c.order != NONE:
		c.gap_m = _free(c, way, 4.0, false)
	var top := 0.0
	if c.order == ON and (c.held_t <= 0.0 or calm):
		top = 3.4 if c.clear_t > 0.0 else 0.6 if c.mind == TrafficCar.Mind.AGGRESSIVE else 1.9      # he creeps
	elif c.order == BACK:
		top = 2.8 if c.who == "pickup" else 1.6
	if c.order == ON and c.forcing:
		top = 6.0 if Spite.flees(c) else [1.0, 1.0, 1.2, 1.1, 4.5][c.mind]
	if c.order != NONE and float(way) * c._way < 0.0 and c.speed > 0.05:
		top = 0.0                         # stops before it changes gear
	elif c.order != NONE:
		c._way = float(way)
	if c._touch_t > 0.0:
		top = 0.0
	top = minf(top, sqrt(3.0 * maxf(0.0, c.gap_m - 0.08)))
	c.speed = move_toward(c.speed, top, (6.0 if top < c.speed else 1.4) * delta)
	var step := c.speed * delta
	c._line_s += step * c._way
	if c.forcing:
		_force(c)
	c.gap_m -= step
	if step > 0.004:
		stuck = 0.0
	c.waiting = c.speed < 0.05
	c.order_t = c.order_t + delta if c.waiting else 0.0
	var there := c.order == BACK and c._line_s < c.until + 0.15
	if c.order != NONE and (there or c.order_t > ((15.0 if c._anyone_within(12.0) else 5.0) if c.order == ON else 2.0)):
		c.order = NONE                    # as far as it goes (told to come on, he waits until you step aside)
	if c.who == "pickup" and c.order == NONE and c._line_s < SLOT + 2.0:
		c.merging = false
		c._line = c.lines[1]              # behind the queue: both his ways start here
	var i := turning.i
	c.progress = clampf(float(i) + (c._pos - c.route.point(i)).dot(c.route.forward(i)) / Route.SAMPLE_SPACING, 0.0, float(c.route.point_count() - 2))
	c._slope = clampf(c._heading.signed_angle_to((c._line_point(c._line, c._line_s + 3.0) - c._line_point(c._line, c._line_s)).normalized(), Vector3.UP) * 1.6, -0.8, 0.8)
	c._blink = 2 if c.merging else wants(c)
	if c._line_s >= c.out_at:
		_release(c)


## Where his line goes from here, as an indicator: 1 right, 2 left, 0 straight on.
func wants(c: Car) -> int:
	var now: Vector2 = _box(c, c._line_s)[1]
	var then: Vector2 = _box(c, float(c._line.size() - 1) * LEN - c.body_half)[1]
	var a := rad_to_deg(now.angle_to(then))         # x east, z south: more is to the right
	var from := 12.0 if c._blink in [1, 2] else 25.0      # once on it stays on until he is nearly round
	return 1 if a > from else 2 if a < -from else 0


## As far as it may go on: the hatch leaves room for the pickup to come in in front of it.
func _limit(c: Car) -> float:
	if c.who == "hatch" and car("pickup").knot:
		return c.out_at - 7.6
	return c.out_at + 2.0


# --- room: cars as boxes seen from above

func _box(c: Car, s: float) -> Array:
	var fore := c._line_point(c._line, s + c.body_half * 0.6)
	var aft := c._line_point(c._line, s - c.body_half * 0.6)
	return [Vector2(fore.x + aft.x, fore.z + aft.z) * 0.5, Vector2(fore.x - aft.x, fore.z - aft.z).normalized(), c.body_half, c.half_width]


static func box_of(n: Node3D) -> Array:
	if n is Camper:
		var f := -n.global_basis.z
		var mid := n.global_position + f * TrafficCar.VAN_MID
		return [Vector2(mid.x, mid.z), Vector2(f.x, f.z).normalized(), TrafficCar.VAN_HALF, 1.12]
	if n is TrafficCar:
		var o := n as TrafficCar
		return [Vector2(o._pos.x, o._pos.z), Vector2(o._heading.x, o._heading.z).normalized(), o.body_half, o.half_width]
	return [Vector2(n.global_position.x, n.global_position.z), Vector2(1, 0), 0.35, 0.35]


## Metres between two boxes, below 0 when they overlap.
static func gap_of(a: Array, b: Array) -> float:
	var d: Vector2 = b[0] - a[0]
	var best := -INF
	for ax: Vector2 in [a[1], (a[1] as Vector2).orthogonal(), b[1], (b[1] as Vector2).orthogonal()]:
		var r := 0.0
		for o in [a, b]:
			r += float(o[2]) * absf((o[1] as Vector2).dot(ax)) + float(o[3]) * absf((o[1] as Vector2).orthogonal().dot(ax))
		best = maxf(best, absf(d.dot(ax)) - r)
	return best


func _others(c: Car, people: bool) -> Array:
	var out := []
	for o in TrafficCar._all:
		if o != c and o.active and o.visible and o._pos.distance_squared_to(c._pos) < 2500.0:
			out.append(box_of(o))
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van != null and van.global_position.distance_squared_to(c._pos) < 2500.0:
		out.append(box_of(van))
	if people:
		for p in get_tree().get_nodes_in_group("player"):
			if (p as PlayerRig).seat == null and (p as Node3D).global_position.distance_squared_to(c._pos) < 400.0:
				out.append(box_of(p))
	return out


## How far it can go on (`way` 1) or back (-1) from where it stands, at most `upto` m.
func _free(c: Car, way: int, upto: float, look_only: bool) -> float:
	var most := (_limit(c) - c._line_s) if way > 0 else (c._line_s - (c.back_to if look_only else c.until))
	upto = minf(upto, most)
	var near := 0.12 if c.mind == TrafficCar.Mind.CARELESS else 0.28
	var others := _others(c, not look_only and not c.forcing)
	var m := 0.0
	while m < upto:
		var b := _box(c, c._line_s + float(way) * (m + 0.25))
		for o in others:
			if gap_of(b, o) < _squeeze(c, o, near) and gap_of(b, o) < gap_of(_box(c, c._line_s), o):
				return m
		m += 0.25
	if not look_only and upto > 0.0:
		# anything else that stands there: a crate, a post
		var fore := c._pos + c._heading * float(way) * (c.body_half + 0.35) + Vector3.UP * 1.1
		for n in c._hits(Transform3D(Basis.looking_at(c._heading, Vector3.UP), fore), Vector3(c.half_width * 1.8, 1.0, 0.6), true):
			if not (n is TrafficCar or n is Camper or n is PlayerRig):
				return 0.0
	return maxf(0.0, upto)


## m he keeps from that box.
func _squeeze(_c: Car, _box_there: Array, near: float) -> float:
	return near


## The whole way out of the knot, people not counted.
func _clear(c: Car) -> bool:
	var to := _limit(c)
	if to - c._line_s < 0.5:
		return false
	if few and c.who == "hatch" and _crowded(c):
		return false
	var others := _others(c, false)
	var here := _box(c, c._line_s)
	var s := c._line_s + 0.75
	while s < to:
		var b := _box(c, s)
		for o in others:
			if gap_of(b, o) < 0.25 and not (few and gap_of(b, o) >= gap_of(here, o)):      # beside him already, he drives away from it
				return false
		s += 0.75
	return true


## With the pushy one at his door the one on his phone doesn't dare to move.
func _crowded(c: Car) -> bool:
	var e := car("estate")
	return e.knot and c._line_s < c.start + 1.0 and gap_of(_box(c, c._line_s), box_of(e)) < 3.0


## Out of the knot: an ordinary car from here on.
func _release(c: Car) -> void:
	c.knot = false
	c.man.visible = false                 # back in his seat (DriverHeads)
	c.jam_hold = false
	c.remove_meta("on_headbutt")
	c.order = NONE
	c.held_t = 0.0
	c._way = 1.0
	c._slope = 0.0
	print("[jam] %s is out" % c.who)
	c.say_next = ""
	c.forcing = false
	var thanked := Thanks.give(c, c.help)
	if thanked:
		c.about = "thanks"
	elif helped or c.about != "going":    # nobody lifted a finger: nobody to thank
		_speak(c, "thanks" if helped else "going", 3.0)
	if not thanked:
		RoadTalk.out_of_jam(c)
	if knotted() == 0 and not thanked:
		c._toot_t = 0.0
		c.honk()                          # thank you
	c.set_stretch(traffic.turnings["home"], traffic.through.end() if traffic.through != null else traffic.turnings["mill"])
	if c.who == "lorry":
		c.spur = TrafficCar.Spur.ARRIVING
		c.ends = [traffic.turnings["home"], turning]
		c.last = turning.i
		turning.moving = c
		c._shift = Vector3.ZERO
		c._shift_s = c._line_s
		c._stuck_t = 0.0
		var standing := 0
		for o in turning.parked:
			standing += 1 if o.visible else 0
		c._line_end = float(c._line.size() - 1) * LEN - 1.5 - c.body_half - Turning.SLOT * float(standing)
		return
	c.spur = TrafficCar.Spur.NONE
	c._at = null
	var i := int(c.route.nearest(c._pos.x, c._pos.z)["index"])
	c.progress = float(i)
	c._load_frame(c.progress)
	c.progress += (c._pos - c._fp).dot(c._ff) * float(c.direction) / Route.SAMPLE_SPACING
	c._load_frame(c.progress)
	c._dodge = (c._pos - c._fp).dot(c._fl) - c.lane_offset
	c._dodge_v = 0.0
	c._goal = 0.0
	c._blink = 0
	c._over = 0
	c._pass = {}
	c._forget()
	c._top = c._road_speed()


## Ordinary cars coming up from the east stay back and leave the pickup the room to get in behind the others.
func hold_off(o: TrafficCar) -> void:
	if not on or o is Car or o.direction > 0 or not car("pickup").knot:
		return
	var along := (o.progress - float(turning.i)) * Route.SAMPLE_SPACING - 27.0
	if along > o.body_half:
		o._consider(car("pickup"), along, o.lane_offset, 2.3, 0.9, 0.0, 10.0)


## By themselves, one at a time: who has a clear way goes, else one backs out of it.
func _give_way() -> void:
	for c in cars:
		if c.knot and (c.order != NONE or c.speed > 0.05):
			return
	var pick := car("pickup")
	var hatch := car("hatch")
	for who in ["hatch", "lorry", "estate", "van", "pickup"]:
		var c := car(who)
		if c.knot and _clear(c):
			_go(c, ON)
			stuck = STUCK - 6.0
			return
	var plan: Array[Car] = []
	if pick.knot and not pick.merging and pick._line_s > SLOT + 1.0:
		plan.append(pick)
	for who in ["van", "estate"]:
		plan.append(car(who))
	if hatch._line_s < hatch.start + 6.0:
		plan.append(hatch)
	plan.append(car("lorry"))
	plan.append(pick)
	for c in plan:
		if c.knot and _free(c, -1, 2.0, true) > 1.0:
			_go(c, BACK)
			stuck = STUCK - 6.0
			return


# --- the players: a wave, a raised hand, a knock on the bonnet

func _prompt(p: PlayerRig, c: Car) -> String:
	if not c.knot or p.seat != null:
		return ""
	if at_window(p, c):
		return "Knock on his window"
	if _phone_man_before(p) != null or (c.awake and c.say_next != ""):
		return ""                         # he comes first; and just woken he says sorry before he looks for signs
	if c.to_local(p.global_position).z > -c.body_half + 1.9:
		return ""                         # the driver doesn't see you there
	return "Hold and move the right stick: signal" if p.dev.kind == InputDevice.Kind.PAD and not (p.dev is RemoteInput) else "Hold and move the mouse: signal"


## The car of the knot this player looks at, from as far as a raised hand counts.
## Any other car or truck that stands in the road takes a wave too (TrafficCar.wave).
func waved_at(p: PlayerRig) -> TrafficCar:
	var from := p.head.global_position
	var man := _phone_man_before(p)
	if man != null:
		return man
	var q := PhysicsRayQueryParameters3D.create(from, from - p.head.global_basis.z * REACH, 1 | 4 | 8, [p.get_rid()])
	var c := p.get_world_3d().direct_space_state.intersect_ray(q).get("collider") as TrafficCar
	if c == null:                    # straight ahead goes over the roof of a low car: a little lower then
		q.to = from - p.head.global_basis.z * REACH - p.head.global_basis.y * REACH * 0.2
		c = p.get_world_3d().direct_space_state.intersect_ray(q).get("collider") as TrafficCar
	if c == null or prompt_for(p, c) == "":
		return null
	if not c.has_meta("callback"):
		c.set_meta("callback", _pressed.bind(c))
	return c


func prompt_for(p: PlayerRig, c: TrafficCar) -> String:
	return _prompt(p, c as Car) if c is Car and (c as Car).knot else c.wave_prompt(p)


## An ordinary driver, waved on or back: an arm up for him, his flash of the lights or his horn for you.
func _wave_any(p: PlayerRig, c: TrafficCar, what: int) -> void:
	if c is Car and (c as Car).knot:
		_wave(p, c as Car, what)
		return
	_hand(p, "on" if what == ON else "back", null)
	var yes := c.wave(what == ON)
	print("[wave] P%d waves %s %s: %s" % [p.index + 1, c.name, "on" if what == ON else "back", "yes" if yes else "no: " + c._why_not(what == ON)])


func _pressed(p: PlayerRig, c: TrafficCar) -> void:
	if c is Car and at_window(p, c as Car):
		_knock_window(p, c as Car)
		return
	_press[p] = [c, 0.0, ""]
	given[p] = ""
	p.guiding = c
	p.guide_cursor = Vector2.ZERO


## The sign the hand is at: six round the car, up is away from you. The knot's own cars only go on or back.
static func sign_at(cur: Vector2, knot: bool) -> String:
	if cur.length() < SIGN_FROM:
		return ""
	var a := rad_to_deg(atan2(-cur.y, cur.x))
	if knot:
		return "back" if a > 30.0 and a < 150.0 else "on" if a < -30.0 and a > -150.0 else ""
	if a > 67.5 and a < 112.5:
		return "back"
	if a >= 22.5 and a <= 67.5:
		return "uright"
	if a >= 112.5 and a <= 157.5:
		return "uleft"
	if a > -135.0 and a < -45.0:
		return "on"
	return "right" if absf(a) < 90.0 else "left"


## The hand comes down: whatever was picked is the order. `sign_` "": none.
func _let_go(p: PlayerRig, c: TrafficCar, sign_: String) -> void:
	given[p] = sign_
	match sign_:
		"": return
		"on": _wave_any(p, c, ON)
		"back": _wave_any(p, c, BACK)
		_:
			_hand(p, "on", null)
			var to := p.head.global_basis.x * (1.0 if sign_.ends_with("right") else -1.0)
			var yes := c.wave_turn(to) if sign_.begins_with("u") else c.wave_side(to)
			print("[wave] P%d waves %s %s: %s" % [p.index + 1, c.name, sign_, "yes" if yes else "no room"])


func _guide_ends(p: PlayerRig) -> void:
	_press.erase(p)
	if is_instance_valid(p):
		p.guiding = null


## The arrogant one moves once somebody else has made room for him.
func _made_room(c: Car) -> bool:
	return cars.any(func(o: Car) -> bool: return o != c and (o.gave or (o.active and not o.knot)))


## Close to the one on his phone: round either front window, as far as the corners of the bonnet.
func at_window(p: PlayerRig, c: Car) -> bool:
	if c.mind != TrafficCar.Mind.CARELESS or c.awake or not c.knot or p.seat != null:
		return false
	var d := c.to_local(p.global_position)
	return Vector2(absf(d.x) - c.half_width, d.z).length() < PHONE_NEAR and absf(d.y) < 2.5


## The one on his phone, close by and roughly looked at (also past the nose of the next car); null: not so.
func _phone_man_before(p: PlayerRig) -> Car:
	for c in cars:
		if at_window(p, c) and (-p.head.global_basis.z).angle_to(c.man.global_position - p.head.global_position) < deg_to_rad(30.0):
			return c
	return null


func by_phone_man(p: PlayerRig) -> bool:
	return cars.any(func(c: Car) -> bool: return at_window(p, c))


func _knock_window(p: PlayerRig, c: Car) -> void:
	idle = 0.0
	helped = true
	_wake(c)
	Sfx.play3d("hit_metal", c.man.global_position, -2.0)
	print("[jam] P%d knocks on the window of the %s" % [p.index + 1, c.who])


func _wake(c: Car) -> void:
	idle = 0.0
	helped = true
	c.awake = true
	_helps(c, "woke")
	c.help = "woke"
	c.man.startle()
	c.arm_yes = true
	c.arm_t = 1.8
	c.clear_t = -8.0                      # nobody in his way already: he still waits a moment for your sign
	_heed(c)
	_speak(c, "sorry", 2.4)
	c.say_next = "want"


func _wave(p: PlayerRig, c: Car, what: int) -> void:
	if not c.knot:
		return
	idle = 0.0
	helped = true
	_hand(p, "on" if what == ON else "back", c)
	_heed(c)
	if c.mind == TrafficCar.Mind.CARELESS and not c.awake:
		_speak(c, "asleep", 2.0)    # not a word for you
		print("[jam] P%d waves the %s: he is on his phone" % [p.index + 1, c.who])
		return
	var yes := true
	match c.mind:
		TrafficCar.Mind.CAREFUL:
			yes = _clear(c) if what == ON else _free(c, -1, 2.0, true) > 1.0
		TrafficCar.Mind.ARROGANT:
			yes = c.knocked > 0.0 or _made_room(c)
		TrafficCar.Mind.AGGRESSIVE:
			yes = _clear(c) or what == BACK
		TrafficCar.Mind.CARELESS:
			yes = what == BACK or not few or not _crowded(c)
	print("[jam] P%d waves the %s %s: %s" % [p.index + 1, c.who, "on" if what == ON else "back", "yes" if yes else "no"])
	if what == BACK and (yes or c.mind == TrafficCar.Mind.CAREFUL) and c._line_s - c.back_to > 0.6 and _van_shuts(c, _back_goal(c)):
		_wait_for_van(c)
		return
	_answer(c, yes)
	c.say_next = ""
	_speak(c, _reply(c, what, yes))
	c.clear_t = maxf(c.clear_t, 0.0)
	if not yes:
		c._toot_t = 0.0
		c.honk()
		if c.mind == TrafficCar.Mind.AGGRESSIVE and c.held_t <= 0.0 and _free(c, 1, 1.0, false) > 0.5:
			_go(c, ON)                    # lurches at you
			c.speed = 0.9
		return
	_helps(c, "other")
	if what == ON and not c.awake:
		c.help = "on"
	c.held_t = 0.0
	c.held_by = null
	c.van_goal = _back_goal(c)
	_go(c, what)


# --- the players' van behind him (the user, 2027-01-02: he said "backing up" and could not)

func _van() -> Camper:
	return get_tree().get_first_node_in_group("camper") as Camper


## m along his line: back to here at least, or it was no use.
func _back_goal(c: Car) -> float:
	return maxf(c.back_to, c._line_s - 1.0)


## Does the van stand where he has to back up to? By the same measure as `_free`.
func _van_shuts(c: Car, goal: float) -> bool:
	var van := _van()
	if van == null or van.global_position.distance_squared_to(c._pos) > 900.0 or Plant.on("van_unseen"):
		return false
	var b := box_of(van)
	var here := gap_of(_box(c, c._line_s), b)
	var near := _squeeze(c, b, 0.12 if c.mind == TrafficCar.Mind.CARELESS else 0.28)
	var s := c._line_s - 0.25
	while s > goal - 0.3:
		var g := gap_of(_box(c, s), b)
		if g < near and g < here:
			return true
		s -= 0.25
	return false


## "van_behind" or "van_beside": where he sees it.
func _van_where(c: Car) -> String:
	var b := box_of(_van())
	return "van_behind" if ((b[0] as Vector2) - Vector2(c._pos.x, c._pos.z)).dot(Vector2(c._heading.x, c._heading.z)) < -c.body_half else "van_beside"


## He would back up, but for the van: says so, points at it, and does it as soon as it has gone.
func _wait_for_van(c: Car) -> void:
	c.van_goal = _back_goal(c) if not c.van_waits and c.order != BACK else c.van_goal
	c.van_waits = true
	c.van_t = 0.0
	c.order = NONE
	c.say_next = ""
	_van_says(c)
	c.sent = _van()
	c.sent_at = Vector3.INF
	c.sent_t = 5.0
	_answer(c, false)
	c.arm_t = 4.0
	c._toot_t = 0.0
	c.honk()
	print("[jam] %s can't back up: the van is there" % c.who)


func _van_says(c: Car) -> void:
	_speak(c, _van_where(c))


## Driven behind him while he backs up.
func _van_came(c: Car) -> void:
	if c._looked and c.order == BACK and c._way < 0.0 and c.speed < 0.05 and c.order_t > 0.3 and c._line_s > c.van_goal + 0.3 and _van_shuts(c, c.van_goal):
		_wait_for_van(c)


## True: the van has gone, so he backs up now, unasked.
func _van_gone(c: Car, dt: float) -> bool:
	if not c.van_waits:
		return false
	if c.order != NONE or c._line_s <= c.van_goal + 0.1:
		c.van_waits = false               # it went another way
		return false
	c.van_t = 0.0 if _van_shuts(c, c.van_goal) else c.van_t + dt
	if c.van_t < 0.5 or not _can_back(c):
		return false
	c.van_waits = false
	c.sent_t = 0.0
	idle = 0.0
	_answer(c, true)
	_go(c, BACK)
	_says_backing(c)
	print("[jam] the van is gone: %s backs up by himself" % c.who)
	return true


func _can_back(_c: Car) -> bool:
	return true


func _says_backing(c: Car) -> void:
	_speak(c, "backing")


## Would this sign move him now? (WaveCard lights it.)
func works(c: Car, what: int) -> bool:
	if c.mind == TrafficCar.Mind.CARELESS and not c.awake:
		return false
	if what == BACK:
		return _free(c, -1, 2.0, true) > 0.6 and not _van_shuts(c, _back_goal(c)) and (c.mind != TrafficCar.Mind.ARROGANT or c.knocked > 0.0 or _made_room(c))
	match c.mind:
		TrafficCar.Mind.CAREFUL, TrafficCar.Mind.AGGRESSIVE: return _clear(c)
		TrafficCar.Mind.ARROGANT: return (c.knocked > 0.0 or _made_room(c)) and _free(c, 1, 2.0, true) > 0.6
		TrafficCar.Mind.CARELESS: return not (few and _crowded(c)) and _free(c, 1, 2.0, true) > 0.6
	return _free(c, 1, 2.0, true) > 0.6


## Whoever `c` stands in the way of remembers what the player did about it (Thanks).
func _helps(c: Car, what: String) -> void:
	for o in cars:
		if o != c and o.knot and o.holder == c and o.help != "woke":
			o.help = what


func _knock(p: PlayerRig, c: Car) -> void:
	idle = 0.0
	helped = true
	Sfx.play3d("hit_metal", _nose(c) + Vector3.UP, 2.0)
	ButtFx.impact(p.head.global_position - p.head.global_basis.z * 0.9, true, "KNOCK")
	c.knocked = 12.0
	if c.awake or c.mind != TrafficCar.Mind.CARELESS:
		_speak(c, "bump", 2.5)
	_answer(c, c.mind == TrafficCar.Mind.ARROGANT)
	c._toot_t = 0.0
	c.honk()


func _answer(c: Car, yes: bool) -> void:
	c.arm_yes = yes
	c.arm_t = 1.6


## The driver acts out who he is, looks at the nearest player and points at whoever is in his way.
func _act(c: Car, delta: float) -> void:
	c.sent_t -= delta
	var at := Vector3.INF
	for p in get_tree().get_nodes_in_group("player"):
		var eye: Vector3 = (p as PlayerRig).head.global_position
		if (p as PlayerRig).seat == null and eye.distance_to(c._pos) < 18.0 and (not at.is_finite() or eye.distance_to(c._pos) < at.distance_to(c._pos)):
			at = eye
	if c._looked:
		var was := c.holder
		c.holder = _in_his_way(c)
		if c.holder != was and c.about in BLAMES and c.said_t > 0.0:
			c.about = ""
			c.said_t = 0.0
			CarBubble.hush(c)                 # it moved: he doesn't go on blaming it
		c.blocker = box_mid(c.holder) if c.holder != null else Vector3.INF
		if c.sent_t > 0.0 and c.sent_at.is_finite():
			c.blocker = c.sent_at
		elif c.sent_t > 0.0 and is_instance_valid(c.sent):
			c.blocker = box_mid(c.sent)
		if c.said_t > 0.0 and _over(c):
			c.said_t = 0.0
			CarBubble.hush(c)
	c.man.tick(c, delta, at, c.blocker if c.speed < 0.05 else Vector3.INF, 0 if c.arm_t <= 0.0 else 1 if c.arm_yes else -1)


static func box_mid(n: Node3D) -> Vector3:
	return ((n as TrafficCar)._pos if n is TrafficCar else n.global_position) + Vector3.UP


## The first car (or the van) that keeps him from getting out, by the same measure as `_clear`; null: nobody.
func _in_his_way(c: Car) -> Node3D:
	if few and c.who == "hatch" and _crowded(c):
		return car("estate")
	var near: Array[Node3D] = []
	for o in TrafficCar._all:
		if o != c and o.active and o.visible and o._pos.distance_squared_to(c._pos) < 900.0:
			near.append(o)
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van != null and van.global_position.distance_squared_to(c._pos) < 900.0:
		near.append(van)
	var boxes := near.map(func(n: Node3D) -> Array: return box_of(n))
	var here := _box(c, c._line_s)
	var s := c._line_s + 0.75
	while s < _limit(c):
		var b := _box(c, s)
		for k in near.size():
			var g := gap_of(b, boxes[k])
			if g < 0.25 and not (few and g >= gap_of(here, boxes[k])):
				return near[k]
		s += 0.75
	return null


# --- what they say (the user, 2026-12-25: "clear whether they gonna move, what's blocking them")

## The one just signalled: his words come first for a while.
func _heed(c: Car) -> void:
	_signed = c
	_signed_t = 12.0


## m to the nearest player, those in the van too: they have to see that they are stuck (the user, 2026-12-28).
func _ear(c: Car) -> float:
	var best := INF
	for p in get_tree().get_nodes_in_group("player"):
		best = minf(best, (p as Node3D).global_position.distance_to(c._pos))
	return best


## Over his car now. At most two at once: he and the one last signalled.
const BLAMES := ["blocked", "turn_taken", "little", "close", "wrong_lane", "wrong_shut", "phone_again"]


## What only somebody who stands there says: gone as soon as he drives (the user, 2026-12-25: "when they already left,
## there shouldn't be any text related to confusion or doubt").
const STANDING := ["help", "help_again", "wrong_me", "wrong_shut", "wrong_lane", "phone_again", "want", "clear", "aside", "person", "refuse", "room", "enough", "queue", "no_room", "back_end", "asleep", "blocked", "turn_taken", "close", "van_behind", "van_beside"]


## Is what he is saying no longer true?
func _over(c: Car) -> bool:
	if not c.knot:
		return c.about not in ["thanks", "going", "hero", "works"]
	if c.speed > 0.5:
		return c.about in STANDING
	if c._looked and c.about in ["aside", "person"]:
		return not _person_ahead(c)         # you have stepped aside
	if c._looked and c.about == "clear":
		return not _clear(c)
	if c.about in ["van_behind", "van_beside"]:
		return not c.van_waits
	return c.about == "backing" and c.order != BACK and c.speed < 0.05


## `about`: a key of JamTalk.LINES; he puts it in his own words.
func _speak(c: Car, about: String, secs := 3.5) -> void:
	if about == "" or _ear(c) > HEARD or Spite.busy(c):      # in a rage, or on the run
		return
	var words := Talk.line(c.mind, about, looks(c.holder) if c.holder != null else "",
		["go straight on", "turn right", "turn left"][wants(c)], c.said.get(about, ""))
	c.said[about] = words
	c.about = about
	for o in cars:
		if o != c and o != _signed:
			CarBubble.hush(o)
	secs = maxf(secs, CarBubble.time_for(words))
	CarBubble.say(c, words, secs, Vector3.ZERO, 3 if c == _signed and _signed_t > 0.0 else 2)
	c.said_t = secs
	_last_said = c
	_talk_t = maxf(_talk_t, secs + 0.5)


## He drives and has said so: nothing to add until he stands again.
func _told(c: Car) -> bool:
	return c.speed > 0.05 and c.about in ["going", "backing", "thanks"] and _state(c) == c.about


## The nearest two take turns; the one last signalled keeps telling how it stands with him.
func _talk(delta: float) -> void:
	_signed_t -= delta
	_talk_t -= delta
	for c in cars:
		c.said_t -= delta
		if c.said_t <= 0.0 and c.say_next != "" and c.knot:
			var then := c.say_next
			c.say_next = ""
			_speak(c, then)
	if _signed != null and _signed_t > 0.0 and _signed.knot and _signed.said_t <= -0.3 and not _told(_signed):
		_speak(_signed, _state(_signed), 3.0)
	if _talk_t > 0.0:
		return
	_talk_t = 0.5
	var next: Array[Car] = []
	for c in cars:
		if c.knot and c.said_t <= 0.0 and _ear(c) < HEARD and not _told(c):
			next.append(c)
	next.sort_custom(func(a: Car, b: Car) -> bool: return _ear(a) < _ear(b))
	next.resize(mini(next.size(), 2))
	if next.size() > 1 and next[0] == _last_said:
		next.reverse()
	for c in next:
		var about := _state(c)
		if about in ["blocked", "turn_taken", "wrong_lane"]:
			c.turns += 1
			about = "want" if c.turns % 3 == 0 else about      # now and then where he wants to go
		if about != "":
			_speak(c, about)
			return


## A car in words you can check with your eyes.
static func looks(o: Node3D) -> String:
	if o is Camper:
		return "your van"
	var c := o as TrafficCar
	var kind: String = (c as Car).kind if c is Car else c._kind()
	if kind in ["truck", "tanker", "tractor"] or c is Lorry:
		return "the tractor" if kind == "tractor" else "the truck"
	var v := c._paint.v
	return "the %s %s" % ["white" if v > 0.85 else "light grey" if v > 0.5 else "grey" if v > 0.3 else "black",
		kind if kind in ["van", "pickup"] else "car"]


## Somebody on foot right before him.
func _person_ahead(c: Car) -> bool:
	for p in get_tree().get_nodes_in_group("player"):
		if (p as PlayerRig).seat != null or (p as Node3D).global_position.distance_to(c._pos) > 8.0:
			continue
		for m: float in [0.8, 1.6, 2.4]:
			if gap_of(_box(c, c._line_s + m), box_of(p)) < 0.3:
				return true
	return false


## How it stands with him now, as a key of JamTalk.LINES; "": nothing to tell.
func _state(c: Car) -> String:
	if c.mind == TrafficCar.Mind.CARELESS and not c.awake:
		return "asleep"
	if c.speed > 0.05:
		return "backing" if c.order == BACK else "going"
	if c.van_waits and _van() != null:
		return _van_where(c)
	if c.holder != null:
		if few and c.who == "hatch" and _crowded(c):
			return "close"
		return "turn_taken" if _further_on(c) else "blocked"
	if _person_ahead(c):
		return "person" if c.order == ON else "aside"
	return "clear" if _clear(c) else ""


## The road right before him looks free: whoever holds him stands in the bend he has to take, so he says that.
func _further_on(c: Car) -> bool:
	if wants(c) == 0 or c.holder == null:
		return false
	var d: Vector3 = box_mid(c.holder) - _nose(c)
	return absf(rad_to_deg(Vector2(c._heading.x, c._heading.z).angle_to(Vector2(d.x, d.z)))) > 30.0


## His answer to a sign.
func _reply(c: Car, what: int, yes: bool) -> String:
	c.holder = _in_his_way(c)
	if what == BACK:
		if c._line_s - c.back_to < 0.6:
			return "back_end"
		if _free(c, -1, 2.0, true) < 0.6:
			return "no_room"
		return "backing" if yes else "refuse"
	if c.holder == null:
		return "going" if yes else "refuse"
	if few and c.who == "hatch" and _crowded(c):
		return "close"
	return "little" if yes else "turn_taken" if _further_on(c) else "blocked"


## P's own arm: `kind` "on", "back", "stop" or "" for down.
func _hand(p: PlayerRig, kind: String, c: Car) -> void:
	var h: Dictionary = _hands.get(p, {})
	if h.is_empty():
		var arm := Node3D.new()
		arm.name = "WaveArm"
		var suit := ToonMat.make(p.body_color)
		var skin := ToonMat.make(Color(0.88, 0.70, 0.55))
		arm.add_child(Build.box(Vector3(0.10, 0.10, 0.42), suit, Vector3(0, 0, 0.24), Vector3.ZERO, "Sleeve"))
		arm.add_child(Build.box(Vector3(0.10, 0.035, 0.12), skin, Vector3(0, 0, -0.03), Vector3.ZERO, "Palm"))
		for k in 4:
			arm.add_child(Build.box(Vector3(0.021, 0.028, 0.09), skin, Vector3(-0.038 + 0.0253 * float(k), 0, -0.13), Vector3.ZERO, "Finger"))
		arm.add_child(Build.box(Vector3(0.026, 0.028, 0.08), skin, Vector3(-0.065, 0, -0.03), Vector3(0, 40, 0), "Thumb"))
		for m in arm.get_children():
			(m as MeshInstance3D).layers = 1 << (1 + (1 - p.index))      # only its owner sees this one
			(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.head.add_child(arm)
		h = {"arm": arm, "t": 0.0, "kind": "", "car": null, "up": 0.0, "wave": 0.0}
		_hands[p] = h
	if kind == "stop" or kind == "":
		h["car"] = c
		h["wave"] = 0.0
	else:
		h["kind"] = kind
		h["wave"] = 1.5
		if h["car"] == c:
			h["car"] = null


func _hands_tick(delta: float) -> void:
	for k: Variant in _press.keys():
		if not is_instance_valid(k):
			_press.erase(k)
			continue
		var p := k as PlayerRig
		var e: Array = _press[p]
		var c: TrafficCar = e[0] if is_instance_valid(e[0]) else null
		if c == null or not c.visible or c.wreck != TrafficCar.Wreck.NONE or p.seat != null or p.knocked_t > 0.0 \
				or not p.dev.active or p.global_position.distance_to(c.global_position) > REACH + c.body_half + 4.0:
			_guide_ends(p)
			continue
		var knot := c is Car and (c as Car).knot
		if p.dev.held("interact"):
			e[1] = float(e[1]) + delta
			e[2] = sign_at(p.guide_cursor, knot)
			continue
		var what := sign_at(p.guide_cursor, knot)
		_guide_ends(p)
		_let_go(p, c, what)                   # only held and moved: a tap says nothing (the user, 2026-12-25)
	for p: PlayerRig in _hands.keys():
		if not is_instance_valid(p):
			_hands.erase(p)
			continue
		var h: Dictionary = _hands[p]
		h["t"] = float(h["t"]) + delta
		h["wave"] = maxf(0.0, float(h["wave"]) - delta)
		var c: Car = h["car"]
		if c != null and (not c.knot or c.held_by != p or p.seat != null or p.global_position.distance_to(_nose(c)) > REACH):
			h["car"] = null
			c = null
		var waving := float(h["wave"]) > 0.0
		var up := move_toward(float(h["up"]), 1.0 if (waving or c != null) and p.seat == null else 0.0, delta * 5.0)
		h["up"] = up
		var arm: Node3D = h["arm"]
		arm.visible = up > 0.01
		if not arm.visible:
			continue
		var beat := sin(float(h["t"]) * 9.0)
		# seen by its owner: palm to the driver for stop, beckoning for on, pushing away for back
		var tilt := 1.45
		var at := Vector3(0.30, -0.12, -0.62)
		if waving and h["kind"] == "on":
			tilt = 1.75 + beat * 0.45
			at.y = -0.16
		elif waving:
			tilt = 1.15
			at.z -= 0.10 * beat
		arm.position = at + Vector3(0, -0.6 * (1.0 - up), 0)
		arm.rotation = Vector3(tilt, 0.0, 0.0)
		# seen by the other: the avatar's right arm
		var limb := p._mesh_root.get_node_or_null("ArmR") as Node3D
		if limb != null and p.seat == null and p.knocked_t <= 0.0:
			var a := lerpf(0.0, (2.9 if not waving else 2.0 + beat * 0.5), up)
			var b := Basis(Vector3.RIGHT, a)
			limb.transform = Transform3D(b, Vector3(0.34, 1.08, 0) + b * Vector3(0, -0.33, 0))


## Where the van stands to see it first (the test menu).
func from_van() -> Transform3D:
	var at := spot(-46.0, 2.4)
	var f := spot(-40.0, 2.4) - at
	f.y = 0.0
	return Transform3D(Basis.looking_at(f.normalized(), Vector3.UP), at)
