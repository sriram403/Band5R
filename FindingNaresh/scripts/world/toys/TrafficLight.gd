extends Node3D
## Hand-worked light (design/TRAFFIC_NEXT.md, 1): a single lane between high snow banks, a queue at each end, and a signal
## whose automatic has lost its mind: somebody hung a sack over it. Three big buttons at one end work both heads: green here is
## red there. Who stands at the buttons cannot see the far end or the bend; the other one can, from the top of the bank, and
## shouts. Nothing follows a fixed order: every driver goes by what the head before him really shows him, and brakes for
## whatever really stands in his way.
##   too soon        nose to nose, horns; whoever now sees red backs out, and all behind him with him. A wave does it too.
##   yellow          the careful ones stop, the pushy and the sleepy ones step on it
##   lorry and bus   throw slush over the head they drive out past: nobody there can read it until it is knocked clean
##   mashed buttons  the light flickers and everybody has something to say about it
##   sack off        the automatic is back, as mad as ever
## Three levels, one table (LEVELS):
##   easy    a short lane, three cars, one thing to find out: green here is red there, and somebody has to look (and the far
##           head is under snow)
##   medium  the long bus, the lorry, the pushy ones
##   hard    a lorry and the bus have each swung out into the other side's way out: nobody leaves the lane past them. They have
##           to come in, both, and swap in the passing place half way; only so many fit there each way, so the
##           light must not let in the whole queue (yellow shuts both ends), and the other player turns the stop/go sign in the passing place.
## Nobody stands for ever (a second reader, 2027-01-02): your van left in the way out is driven round, or they say so, back out
## of the lane and wait outside; who has no room to back gives it up; with nobody near the buttons they help themselves.
## Plants: light_same (both ends show the same), light_blind (they drive whatever it shows), light_no_back (nobody backs out),
##         light_van_out (they stand behind your parked van), light_no_room (backs for ever), light_wait (waits for ever, nobody there).

const Man := preload("res://scripts/world/JamDriver.gd")
const LEN := 0.5                  ## m between two points of a car's line (Turning.STEP)
const LONG := 300.0               ## m from the middle to where a car comes from
const LANE := 2.4
const HIGH := 3.3                 ## m, the banks
enum { RED, YELLOW, GREEN }
enum { NONE, BACK }
const M := TrafficCar.Mind
const LAMPS := [Color(1.0, 0.05, 0.04), Color(1.0, 0.72, 0.05), Color(0.10, 0.95, 0.30)]

## half: m from the middle the single lane goes; curve: the road's bend; bay: the passing place, m from the middle to its end;
## cars: from, kind, paint, mind, swung out into the other lane
const LEVELS := [
	{"half": 11.0, "curve": [32.0, 5.0], "bay": 0.0, "bench": 3.0, "snow": true, "cars": [
		[1, "hatch", 0, M.PASSIVE], [1, "estate", 3, M.CAREFUL], [-1, "pickup", 1, M.PASSIVE]]},
	{"half": 22.0, "curve": [46.0, 7.0], "bay": 0.0, "bench": 6.0, "snow": false, "cars": [
		[1, "hatch", 0, M.PASSIVE], [1, "truck", 4, M.CAREFUL], [1, "estate", 3, M.AGGRESSIVE],
		[-1, "bus", 0, M.PASSIVE], [-1, "pickup", 1, M.AGGRESSIVE], [-1, "van", 2, M.CAREFUL], [-1, "hatch", 3, M.CARELESS]]},
	{"half": 42.0, "curve": [76.0, 12.0], "bay": 11.0, "bench": 27.0, "snow": false, "cars": [
		[1, "truck", 4, M.CAREFUL, true], [1, "hatch", 0, M.PASSIVE], [1, "estate", 3, M.AGGRESSIVE],
		[-1, "bus", 0, M.PASSIVE, true], [-1, "van", 2, M.CAREFUL], [-1, "pickup", 1, M.AGGRESSIVE]]}]
const BAY_STOP := 9.5             ## m past the middle: here they wait for the sign

const SAYS := {
	"wait": ["Anybody at the buttons?", "My tea's getting cold!", "Is it ever going to change?", "I can't see round the bend!"],
	"dark": ["Is that thing on?", "What does it want from me?"],
	"snow": ["I can't see the light! There's snow on it!", "Knock the snow off, will you?"],
	"snow_go": ["Can't see it, I'm going!"],
	"van_out": ["Your van's in the way!", "I can't get out, move your van!"],
	"alone": ["Nobody there? Then I'm going!"],
	"swung": ["I swung out too far. Let me in first!", "I'm blocking the way out, I know!"],
	"beside": ["Nobody gets out past him!", "He has to go in first!"],
	"shut": ["How do I get out? You're in my lane!", "I can't get out, he's in the way!"],
	"bay": ["Which way is the sign?", "Is it my turn or his?"],
	"green": ["Finally!", "Here we go!", "Green! Thank you!"],
	"rush": ["I can still make it!", "Yellow means faster!"],
	"careful": ["Yellow! I'm stopping!"],
	"mine": ["Hey! I had green!", "Back up! It's my turn!"],
	"yours": ["Where did you come from?", "I had green too!"],
	"unsure": ["So who goes back now?", "Well? Make up your mind!"],
	"van": ["Whoa! Back up, red van!", "Not you as well!"],
	"back": ["All right, all right!", "Fine, I'm backing up!"],
	"pushed": ["Hey! Don't push, I'm going!"],
	"behind": ["Your van's behind me!"],
	"person": ["Mind your toes!", "Off the road, please!"],
	"mash": ["Is this a disco?", "Red! Green! Red! What now?", "Stop playing with it!"],
	"mad": ["Oh no, not again!", "Put the sack back on!"],
	"thanks": ["Thanks, you two!", "You're better than the machine!"],
	"last": ["That's all of us! Thanks, you two!"],
	"again": ["You two again! Hello!", "Still at the buttons?"],
	"bus": ["Everybody say thank you!"],
	"bus_again": ["Look, it's our traffic lights!"],
	"on": ["If you say so!", "Coming!"],
	"no": ["How? Look ahead!"],
}


## A driver who goes by the light. One line from end to end; `u` is m along his own way, 0 in the middle.
class Car extends TrafficCar:
	var light: Node3D
	var kind := "hatch"
	var paint_no := 0
	var way := 1                   ## 1 the way the road goes, -1 against it
	var man: Man
	var order := NONE
	var until := 0.0               ## backs until its middle is here
	var gone := true               ## out of sight at one end
	var away := 0.0
	var trips := 0
	var sees := -1                 ## what it has understood of the light
	var _new := -1
	var _new_t := 0.0
	var wait_t := 0.0
	var let := 0.0                 ## s a wave still counts
	var rush := false
	var through_red := 0           ## drove in though the head showed red (tests)
	var went_on := -1              ## what it went in on
	var free := 20.0
	var ahead: Node3D
	var nose_t := 0.0              ## s nose to nose
	var arm_t := 0.0
	var arm_yes := false
	var quiet := 0.0
	var tune := -1.0
	var said_thanks := false
	var wrong := false             ## swung out into the lane the others come out by
	var _gate := INF
	var passing := false           ## round the parked van on the other side
	var stall := 0.0               ## s it should back and can't
	var no_room := 0.0             ## s it does not try again
	var block_t := 0.0             ## s it stands in the lane behind something that does not move
	var _plan_t := 0.0

	func _kind() -> String:
		return "truck" if kind == "bus" else kind

	func _build() -> void:
		_paint = PAINT[paint_no]
		var size: Vector3 = light.bus_body(self) if kind == "bus" else build_body(self, kind, _paint)
		mass_kg = 1250.0 if size.z < 4.8 else 3500.0 if kind != "bus" else 9000.0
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
		var eye := Vector3(half_width + 0.02, 1.24, -0.05)
		if kind == "truck":
			eye = Vector3(half_width + 0.04, 1.95, -body_half + 0.78)
		elif kind == "van":
			eye = Vector3(half_width + 0.02, 1.62, -body_half + 1.75)
		elif kind == "bus":
			eye = Vector3(half_width + 0.03, 1.85, -body_half + 1.1)
		man = Man.new()
		man.name = "Driver"
		man.position = eye
		man.build(mind, Color(0.86, 0.86, 0.88) if paint_no != 0 else Color(0.25, 0.25, 0.28))
		add_child(man)
		set_meta("on_headbutt", func(_p: PlayerRig) -> void:
			honk()
			tell("person", 3))

	func u() -> float:
		return _line_s - LONG

	func nose() -> float:
		return u() + body_half

	func inside() -> bool:
		return nose() > -light.STOP + 0.4 and u() - body_half < light.NARROW + 2.0

	func is_stuck() -> bool:
		return false

	func wave_prompt(p: PlayerRig) -> String:
		return "" if gone or nose() < -light.STOP - 25.0 or u() > light.NARROW else super(p)

	## On: he goes, whatever the light says. Back: out of the lane, or a car's length if he is not in it.
	func wave(on: bool) -> bool:
		var yes := false
		if on:
			yes = free > 1.5 or ahead is PlayerRig      # you will step aside
			if yes:
				order = NONE
				let = 14.0
				tell("on", 3)
			else:
				tell("no", 3)
		else:
			yes = light.send_back(self, minf(u() - 2.0, light.refuge(self)) if inside() else u() - 4.0)
		arm_yes = yes
		arm_t = 2.5
		if not yes:
			honk()
		return yes

	func wave_side(_to: Vector3) -> bool:
		return false

	func wave_turn(_to: Vector3) -> bool:
		return false

	func wave_state(_p: PlayerRig) -> Dictionary:
		return {"back": true, "on": free > 1.5 or ahead is PlayerRig, "left": false, "right": false, "uleft": false, "uright": false,
			"answer": "" if arm_t <= 0.0 else "ok" if arm_yes else "no room", "why": _why_not(true)}

	func _why_not(_on: bool) -> String:
		return "" if free > 1.5 or ahead == null else "your van is in front of it" if ahead is Camper else "somebody is in front of it" if ahead is PlayerRig else "a car is in front of it"

	func tell(about: String, rank := 1, least := 0.0) -> void:
		light.says(self, about, rank, least)

	## What the head before him shows him; he needs a moment to take it in.
	func _watch(dt: float) -> void:
		var now: int = light.seen_by(self)
		if now != _new:
			_new = now
			_new_t = 0.35 + float(SEES_SIGNAL[mind]) * 0.45
		_new_t -= dt
		if _new_t <= 0.0 and sees != _new:
			sees = _new
			if light.gate(self) - nose() < 16.0:
				if sees == GREEN and wait_t > 3.0:
					tell("green", 2)
				elif sees == YELLOW:
					tell("rush" if _pushes() else "careful", 2)
			wait_t = 0.0

	func _pushes() -> bool:
		return mind in [Mind.AGGRESSIVE, Mind.CARELESS]

	func _may() -> bool:
		if Plant.on("light_blind") or let > 0.0:
			return true
		if nose() < -light.STOP + 0.4 and light.after_him(self):
			return false
		if nose() < -light.STOP + 0.4 and light.exit_shut(self):
			if wait_t > 2.0:
				tell("van_out", 2, 14.0)
			return false
		if sees == GREEN:
			# the calm ones look first; round the bend nobody can
			return not (mind <= Mind.CAREFUL and ahead is TrafficCar and (ahead as TrafficCar)._heading.dot(_heading) < 0.0 and free < 12.0)
		if sees == YELLOW:
			return _pushes()
		if sees == -2 and mind == Mind.AGGRESSIVE and wait_t > 9.0:
			tell("snow_go", 2, 9.0)
			return true
		if (light.finished if Plant.on("light_wait") else light.alone_t > 20.0) and wait_t > 12.0 and not (ahead is Car and (ahead as Car).way != way):      # you two have driven on: they help themselves
			tell("alone", 2, 9.0)
			return true
		return false

	func _drive_spur(dt: float) -> void:
		if gone:
			away -= dt
			if away <= 0.0 and _looked:
				light.come(self)
			return
		_touch_t = maxf(0.0, _touch_t - dt)
		let = maxf(0.0, let - dt)
		arm_t = maxf(0.0, arm_t - dt)
		quiet -= dt
		no_room = maxf(0.0, no_room - dt)
		_watch(dt)
		if _looked:
			var r: Array = light.room(self, -1 if order == BACK else 1, 3.0 if order == BACK else 20.0)
			free = r[0]
			ahead = r[1]
		if order == BACK:
			_back_out(dt)
		else:
			_go_on(dt)
		_act(dt)

	func _back_out(dt: float) -> void:
		nose_t = 0.0
		if u() <= until + 0.05:
			if speed < 0.05:
				order = NONE
				_way = 1.0
				let = 0.0
				wait_t = 0.0
				return
		var top := minf(1.9 if kind == "bus" else 2.6, sqrt(2.4 * maxf(0.0, u() - until)) + 0.1)
		top = minf(top, sqrt(3.0 * maxf(0.0, free - 0.5)))
		if _way > 0.0 and speed > 0.05:
			top = 0.0
		else:
			_way = -1.0
		if u() <= until + 0.05:
			top = 0.0
		speed = move_toward(speed, top, (5.0 if top < speed else 1.6) * dt)
		_line_s += speed * dt * _way
		free -= speed * dt
		stall = stall + dt if speed < 0.05 and free < 0.8 and not Plant.on("light_no_room") else 0.0
		if stall > 3.0:                   # no room there: he gives it up, and the light counts again
			stall = 0.0
			no_room = 5.0
			order = NONE
			wait_t = 0.0
			return
		if speed < 0.05 and free < 0.8:
			if ahead is Camper:
				tell("behind", 3, 5.0)
			elif ahead is PlayerRig:
				honk()
				tell("person", 2, 4.0)

	func _go_on(dt: float) -> void:
		var gate: float = light.gate(self)
		if gate != _gate:                 # a wave is good for one line
			_gate = gate
			let = 0.0
			went_on = -1
		var d := gate - nose()
		var top := 11.0
		if absf(u()) < light.STOP + 14.0:
			top = 7.5 if rush else 4.3 if kind == "bus" else 5.4
		top = minf(top, sqrt(2.0 * 3.0 * maxf(0.0, free - 0.9)))
		if d < 900.0:                     # a line before him: the light counts, or the sign in the passing place
			rush = false
			if not _may() and d * 2.0 * HARD_BRAKE > speed * speed - 0.5:
				top = minf(top, sqrt(2.0 * 3.2 * maxf(0.0, d - 0.05)))
				if d < 0.5 and speed < 0.3:
					wait_t += dt
			elif d < 0.3 and speed > 0.3:
				if went_on < 0:
					went_on = maxi(sees, 0) if let <= 0.0 else 9
					if light.seen_by(self) == RED and sees == RED and let <= 0.0:
						through_red += 1
				rush = sees == YELLOW and _pushes()
			if d < 30.0 and speed < 0.3 and free < 2.0:
				wait_t += dt
		if _way < 0.0:
			_way = 1.0
		top = minf(top, _round_van(dt))
		if _touch_t > 0.0:
			top = 0.0
			if inside() and ahead is Camper and light.send_back(self, light.refuge(self)):
				tell("pushed", 3)        # the van shoves: that counts as well
		speed = move_toward(speed, top, (HARD_BRAKE if top < speed else 2.0) * dt)
		_line_s += speed * dt
		free -= speed * dt
		waiting = speed < 0.05
		_facing(dt)
		_chat()
		if u() > light.NARROW + 4.0 + body_half and not said_thanks:
			said_thanks = true
			light.out(self)
		if nose() > LONG - 3.0:
			light.leave(self)

	## Your van stands in his lane with nobody going anywhere in it: round it, if the other lane is free. Else he keeps
	## room to swing out, says so, and does not fill the single lane for good.
	func _round_van(dt: float) -> float:
		var d: float = light.gate(self) - nose()
		var top := INF
		if Plant.on("light_van_out"):
			return top
		_plan_t -= dt
		if passing:
			top = 4.2
		elif ahead is Camper and nose_t == 0.0 and light.parked(ahead as Camper, self):
			if _plan_t <= 0.0:
				_plan_t = 0.5
				var l: PackedVector3Array = light.way_round(self, u())
				if not l.is_empty():
					_line = l
					passing = true
					free = 3.0
					print("[light] %s drives round the van" % name)
					return 4.2
			if u() > 0.0:
				top = sqrt(6.0 * maxf(0.0, free - (14.0 if body_half > 2.6 else 11.0)))
		# the tail still where the road narrows: nobody gets in past him either
		var in_it: bool = nose() > -light.STOP + 0.4 and u() - body_half < light.WIDE + 1.0
		var stuck: bool = speed < 0.05 and nose_t == 0.0 and in_it and ahead != null and not ahead is PlayerRig and (d > 900.0 or ahead is Camper)
		block_t = block_t + dt if stuck else 0.0
		if block_t > 3.0 and ahead is Camper:
			if fmod(block_t, 6.0) < dt:
				honk()
			tell("van_out", 3, 6.0)
		if block_t > 8.0 and no_room <= 0.0 and light.van_in_way(way):
			light.shut[way] = true
			if light.send_back(self, light.refuge(self)):
				block_t = 0.0
		return top

	## Nose to nose with somebody, in the lane.
	func _facing(dt: float) -> void:
		var face := 0.0
		if ahead is TrafficCar:
			face = (ahead as TrafficCar)._heading.dot(_heading)
		elif ahead is Camper:
			face = (-ahead.global_basis.z).dot(_heading)
		if not inside() or free > 2.6 or speed > 0.1 or face > -0.3:
			nose_t = 0.0
			return
		if nose_t == 0.0:
			light.met(self, ahead)
			blare(1.1)
			tell("van" if ahead is Camper else "mine" if light.shows(way) == GREEN else "yours", 3)
		nose_t += dt
		if Plant.on("light_no_back") or no_room > 0.0:
			pass
		elif (nose_t > 2.0 and ahead is Car and (ahead as Car).no_room > 0.0) or (nose_t > 1.6 and light.shows(way) == RED) or (nose_t > 30.0 and (not ahead is Car or (ahead as Car).wrong or mind < (ahead as Car).mind or (mind == (ahead as Car).mind and way > 0))):
			if light.send_back(self, light.refuge(self)):      # he sees red; or nobody helps them, and the calmer one gives in
				return
		if fmod(nose_t, 8.0) < dt and nose_t > 1.0:
			honk()
			tell("unsure" if light.shows(way) != GREEN else "van" if ahead is Camper else "mine", 2)

	func _chat() -> void:
		if ahead is Car and (ahead as Car).wrong and (ahead as Car).way != way and free < 3.0 and speed < 0.1:
			tell("shut", 2, 9.0)
		var d: float = light.gate(self) - nose()
		if d < 9.0 and speed < 0.1:
			if nose() > -light.STOP + 1.0:
				if wait_t > 3.0:
					tell("bay", 1, 12.0)
			elif wrong and wait_t > 3.0 and sees != GREEN:
				tell("swung", 2, 14.0)
			elif light.after_him(self) and wait_t > 5.0:
				tell("beside", 1, 15.0)
			elif sees == -2 and wait_t > 2.0:
				tell("snow", 2, 9.0)
			elif sees < 0 and wait_t > 5.0:
				tell("dark", 1, 14.0)
			elif wait_t > 14.0:
				tell("wait", 1, 16.0)
				if quiet > 15.0:
					honk()
		if free < 1.6 and ahead is PlayerRig and speed < 0.3 and (_may() or inside()):
			tell("person", 2, 7.0)
			if quiet > 2.5:
				honk()

	## His arm, his head, and the bus's own tune.
	func _act(dt: float) -> void:
		if visible and not _far:
			var at := Vector3.INF
			for p: PlayerRig in get_tree().get_nodes_in_group("player"):
				if p.seat == null and p.head.global_position.distance_to(_pos) < 16.0:
					at = p.head.global_position
			man.tick(self, dt, at, ahead.global_position + Vector3.UP if nose_t > 0.0 and is_instance_valid(ahead) else Vector3.INF,
				0 if arm_t <= 0.0 else 1 if arm_yes else -1)
		if tune >= 0.0:
			var was := int(tune / 0.17)
			tune += dt
			var k := int(tune / 0.17)
			if _horn == null:
				honk()
			# five short, two long: everybody knows it
			const NOTES := [1.0, 0.0, 0.75, 0.75, 0.84, 0.0, 0.75, 0.0, 0.0, 0.94, 0.0, 1.0, 1.0, 0.0]
			if k >= NOTES.size():
				tune = -1.0
				_horn.pitch = 0.55
				_horn.target = 0.0
			elif k != was or was == 0:
				_horn.target = 1.0 if float(NOTES[k]) > 0.0 else 0.0
				_horn.pitch = maxf(0.5, float(NOTES[k]))


## A head on its post: red over yellow over green, and the same lamps small on the back for those in the lane.
class Head extends Node3D:
	var lamps: Array[MeshInstance3D] = []
	var backs: Array[MeshInstance3D] = []
	var lit := -1                  ## what really burns
	var behind := -1               ## the small ones on the back: the other end's colour
	var snow: Node3D
	var covered := false
	var flakes: CPUParticles3D

	func show_it(front: int, back: int) -> void:
		if front == lit and back == behind:
			return
		lit = front
		behind = back
		for k in 3:
			lamps[k].material_override = mat(k, k == front)
			backs[k].material_override = mat(k, k == back)

	static var _mats := {}

	static func mat(k: int, on: bool) -> StandardMaterial3D:
		var key := k + (10 if on else 0)
		if not _mats.has(key):
			_mats[key] = ToonMat.make(LAMPS[k], 0.0, 0.4, LAMPS[k] * 1.6) if on else ToonMat.make((LAMPS[k] as Color) * 0.16, 0.0, 0.5)
		return _mats[key]

	func cover(on: bool) -> void:
		if on == covered:
			return
		covered = on
		snow.visible = on
		flakes.restart()
		Sfx.play3d("splat", global_position + Vector3.UP * 2.6, 2.0)


## The wave card and the hands come from the jams; here it has no knot of its own.
class WaveHands extends JunctionJam:
	func _physics_process(dt: float) -> void:
		_hands_tick(dt)


var LEVEL := 1
var L := {}
var NARROW := 22.0                ## m from the middle the single lane goes
var WIDE := 36.0                  ## ... and from here on there are two again
var STOP := 37.5                  ## where they wait
var BAY := 0.0                    ## the passing place: as wide as the road, so far from the middle; 0: none
var sign_to := 0                  ## the stop/go sign there: green for those going this way, red for the others; 0: edge on
var sign_area: Area3D
var _sign: Node3D
var road: Route
var shut := {1: false, -1: false}       ## they came back because the van stands in that way out
var alone_t := 0.0                ## s no player has been near the buttons
var _plain := {}                  ## way -> the line without any swinging out
var _shut_t := 0.0
var _far_m := PackedFloat32Array()      ## m from the middle, for each sample
var mid := 0
var cars: Array[Car] = []
var heads := {}                   ## way -> Head: what those driving that way look at
var state := -1                   ## what the buttons chose for this end; -1: nobody has pressed yet, yellow blinks
var sack_on := true
var presses: Array[float] = []
var mad := 0.0                    ## s it still flickers from being mashed
var meets := 0                    ## how often it came to nose against nose
var out_first := 0                ## of the first queue, through
var van_through := 0
var finished := false
var boxes: Array[Area3D] = []
var _caps: Array[Node3D] = []
var _sack: Node3D
var _sack_area: Area3D
var _t := 0.0
var _mad_next := 0.0
var _mad_show := [0, 0]
var _said := {}
var _hush := 0.0
var _van_side := 0
var _rng := RandomNumberGenerator.new()
var black := ToonMat.make(Color(0.07, 0.07, 0.08))
var white := ToonMat.make(Color(0.93, 0.93, 0.94))
var grey := ToonMat.make(Color(0.42, 0.43, 0.45))
var snow_mat := ToonMat.make(Color(0.97, 0.97, 0.98), 0.0)


## Builds the whole small map: ground, road, cars, van and both players' places.
static func gym(b: GymBuilder) -> Node3D:
	Landscape.height_fn = func(_x: float, _z: float) -> float: return 0.0
	Landscape.EXTENT = 1200.0
	Landscape.setup(null, null, [], [])
	b.network = RoadNetwork.new()
	var way: Array = LEVELS[b.level()]["curve"]
	b.route = b._road("light_lane", [Vector2(-345, 0), Vector2(-170, 0), Vector2(-float(way[0]), 0), Vector2(0, -float(way[1])), Vector2(float(way[0]), 0), Vector2(170, 0), Vector2(345, 0)], NAN, NAN)
	b.river = Route.new(PackedVector2Array([Vector2(-420, -520), Vector2(-300, -400), Vector2(-180, -330)]), false, Landscape.base_height, NAN, NAN, 40)
	b.river.make_monotonic_descending()
	Landscape.setup(b.network, b.river, [], [])
	Landscape.set_pads([])
	b.world = Node3D.new()
	b.world.name = "World"
	b.world.add_to_group("world_root")
	b.world.add_child(b._environment())
	b.world.add_child(b._sun())
	b.world.add_child(Landscape.build_terrain())
	var field := ToonMat.make(Color(0.74, 0.75, 0.77), 0.0)
	for tile: MeshInstance3D in b.world.get_node("Terrain/TerrainMesh").get_children():
		tile.material_override = field
	b.world.add_child(Landscape.build_road(b.route, 0.0))
	b.world.add_child(Landscape.build_river())
	b._world_edge()
	var toy := build(b.world, b.route, int(b.route.nearest(0, -float(way[1]))["index"]), b.level())
	var s: float = toy.STOP
	b.camper_spawn = Transform3D(Basis.looking_at(toy.along(-s - 24.0), Vector3.UP), toy.spot(-s - 28.5, LANE) + Vector3.UP * 0.8)
	b.poi["camper_spawn"] = b.camper_spawn.origin
	for k in 2:
		b.player_spawns.append(Transform3D(Basis.looking_at(toy.along(-s - 12.0), Vector3.UP), toy.spot(-s - 16.5 - 1.5 * k, 6.4 + 1.3 * k) + Vector3.UP * 0.25))
	return b.world


## The same at any road: `i` is the sample in the middle of the narrow piece, 310 m of road on both sides.
static func build(parent: Node3D, r: Route, i: int, level := 1) -> Node3D:
	var t := new()
	t.LEVEL = level
	t.L = LEVELS[level]
	t.NARROW = t.L["half"]
	t.WIDE = t.NARROW + 14.0
	t.STOP = t.NARROW + 15.5
	t.BAY = t.L["bay"]
	t.name = "TrafficLight"
	t.road = r
	t.mid = i
	var m := 0.0
	t._far_m.append(0.0)
	for k in range(1, r.point_count()):
		m += Vector2(r.point(k).x - r.point(k - 1).x, r.point(k).z - r.point(k - 1).z).length()
		t._far_m.append(m)
	m = t._far_m[i]
	for k in t._far_m.size():
		t._far_m[k] -= m
	parent.add_child(t)
	return t


## x m along the road from the middle, y m to its left.
func spot(x: float, y: float) -> Vector3:
	var at := sample(x)
	var k := floori(at)
	var p := road.point(k).lerp(road.point(k + 1), at - float(k)) - road.right(k).lerp(road.right(k + 1), at - float(k)).normalized() * y
	if absf(y) > Landscape.ROAD_HALF:
		p.y = Landscape.ground(p.x, p.z)
	return p


## The road's sample x m from the middle (they are not exactly 2 m apart).
func sample(x: float) -> float:
	var k := clampi(_far_m.bsearch(x) - 1, 0, _far_m.size() - 2)
	return clampf(float(k) + (x - _far_m[k]) / maxf(0.01, _far_m[k + 1] - _far_m[k]), 0.0, float(_far_m.size()) - 1.001)


func along(x: float) -> Vector3:
	var f := spot(x + 1.0, 0.0) - spot(x - 1.0, 0.0)
	f.y = 0.0
	return f.normalized()


func _ready() -> void:
	_rng.seed = 7
	for w: int in [1, -1]:
		_bank(float(w))
		_head(w)
	_desk()
	_lived_in()
	if BAY > 0.0:
		_stop_go()
	var hands := WaveHands.new()
	hands.name = "LightHands"
	hands.process_physics_priority = 20
	hands.add_to_group("jam")
	add_child(hands)
	var at := {1: 0.0, -1: 0.0}
	for row: Array in L["cars"]:
		var c := Car.new()
		c.light = self
		c.name = "Light_%s%d" % [row[1], cars.size()]
		c.way = row[0]
		c.kind = row[1]
		c.paint_no = row[2]
		c.mind = row[3]
		c.configure(road, 4, road.point_count() - 4, mid, c.way)
		add_child(c)
		cars.append(c)
		c.wrong = row.size() > 4
		_place(c, -STOP - (0.0 if c.wrong else float(at[c.way])) - 0.1 - c.body_half)
		if not c.wrong:
			at[c.way] = float(at[c.way]) + c.body_half * 2.0 + 1.3
	if L["snow"]:
		(heads[-1] as Head).cover(true)
	_show()


## m left of the middle a car drives there.
func lane_at(x: float) -> float:
	var out := smoothstep(NARROW, WIDE, absf(x))
	# wider apart in the passing place: somebody stands between them, at the sign
	return maxf(LANE * out, 2.95 * (1.0 - smoothstep(BAY, BAY + 8.0, absf(x)))) if BAY > 0.0 else LANE * out


## The line before him he may not cross by himself (his nose, m along his way); INF: none any more.
func gate(c: Car) -> float:
	if c.nose() <= -STOP + 0.4:
		return -STOP
	return BAY_STOP if BAY > 0.0 and c.nose() <= BAY_STOP + 0.4 else INF


## Where he is out of everybody's way: back in the passing place, or behind the line he came over.
func refuge(c: Car) -> float:
	if BAY > 0.0 and c.nose() > BAY_STOP + 0.4:
		return BAY_STOP - 0.3 - c.body_half
	return -STOP - 1.5 - c.body_half


## Somebody swung out stands beside him at the line, or is just going in: he first.
func after_him(c: Car) -> bool:
	return not c.wrong and cars.any(func(o: Car) -> bool: return o.wrong and not o.gone and o.way == c.way and o.u() - o.body_half < -STOP + 3.0)


func _place(c: Car, u: float) -> void:
	c._line = _line_of(c.way, c.wrong)
	c.passing = false
	c.stall = 0.0
	c.no_room = 0.0
	c.block_t = 0.0
	c._line_end = LONG * 2.0
	c._line_s = u + LONG
	c.spur = TrafficCar.Spur.LEAVING
	c.gone = false
	c.order = NONE
	c._way = 1.0
	c.speed = 0.0
	c.let = 0.0
	c.wait_t = 0.0
	c.sees = -1
	c._new = -1
	c.rush = false
	c.went_on = -1
	c.said_thanks = false
	c._position_on_road()
	c.reset_physics_interpolation()
	c._show(true)


## `from`, `to`, `len`: on the other side between those two (m along his way), swinging over in so many metres.
func _line_of(way: int, wrong := false, from := 0.0, to := 0.0, swing := 0.0) -> PackedVector3Array:
	var l := PackedVector3Array()
	for k in int(LONG * 2.0 / LEN) + 1:
		var x := float(k) * LEN - LONG
		var side := lane_at(x) * (-1.0 if wrong and x < -NARROW else 1.0)
		if swing > 0.0:
			side *= 1.0 - 2.0 * smoothstep(from - swing, from, x) * (1.0 - smoothstep(to, to + swing, x))
		var p := spot(x * way, side * way)
		p.y = road.point(roundi(sample(x * way))).y + 0.05
		l.append(p)
	return l


func _van() -> Camper:
	return get_tree().get_first_node_in_group("camper") as Camper


## Left standing, not just waiting in the queue with somebody at the wheel.
func parked(van: Camper, c: Car) -> bool:
	return van.linear_velocity.length() < 0.4 and (van.driver == null or c.nose() > -STOP + 0.4)


## Does the van stand where those going that way come out?
func van_in_way(way: int) -> bool:
	var van := _van()
	if van == null or van.linear_velocity.length() > 0.4:
		return false
	var u := x_of(van.global_position) * way
	if u < -STOP or u > STOP + 60.0:
		return false
	if not _plain.has(way):
		_plain[way] = _line_of(way)
	var l: PackedVector3Array = _plain[way]
	var box := JunctionJam.box_of(van)
	for k in range(int((u - 7.0 + LONG) / LEN), int((u + 7.0 + LONG) / LEN)):
		var f := l[k + 1] - l[k]
		if JunctionJam.gap_of([Vector2(l[k].x, l[k].z), Vector2(f.x, f.z).normalized(), 0.5, 1.15], box) < 0.25:
			return true
	return false


## They have come back out because of the van, and there is still no way round it.
func exit_shut(c: Car) -> bool:
	if shut[c.way] and _t > _shut_t:
		_shut_t = _t + 0.5
		if not van_in_way(c.way) or not way_round(c, -STOP).is_empty():
			shut[c.way] = false
	return shut[c.way]


## His line from `at` on, round the parked van over the other lane; empty: not free, or too short to swing out.
func way_round(c: Car, at: float) -> PackedVector3Array:
	var none := PackedVector3Array()
	var van := _van()
	if van == null:
		return none
	var b := JunctionJam.box_of(van)
	var mid_u := x_of(Vector3(b[0].x, 0, b[0].y)) * c.way
	var f := along(mid_u * c.way)
	var turn := absf((b[1] as Vector2).dot(Vector2(f.x, f.z)))
	var half := float(b[2]) * turn + float(b[3]) * sqrt(maxf(0.0, 1.0 - turn * turn)) + 0.8
	var big := c.body_half > 2.6
	var from := mid_u - half
	var to := mid_u + half
	var swing := minf(14.0 if big else 10.0, from - at - c.body_half * 0.6)
	if swing < (9.0 if big else 6.0) or not (from - swing > WIDE - 4.0 or to + swing < -WIDE):
		return none
	var l := _line_of(c.way, false, from, to, swing)
	var others: Array = []
	for o in cars:
		if o == c or o.gone:
			continue
		if o.way == c.way:
			if o.speed < 0.5 and o.u() > at:
				others.append(JunctionJam.box_of(o))
			continue
		var his := -o.u()
		if his > at and his < to + swing + 45.0 and o.speed > 0.4:
			return none                       # somebody is coming
		others.append(JunctionJam.box_of(o))
	others.append(b)
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		if p.seat == null:
			others.append(JunctionJam.box_of(p))
	var was := c._line
	c._line = l
	var s := maxf(at, from - swing) + LONG
	var free := true
	while free and s < to + swing + LONG:
		var here := _box(c, s)
		free = not others.any(func(o: Array) -> bool: return JunctionJam.gap_of(here, o) < 0.25)
		s += 1.0
	c._line = was
	return l if free else none


# --- the light

## What the lamps of that end say by the buttons: 0 red, 1 yellow, 2 green, -1 nothing burns.
func shows(way: int) -> int:
	return (heads[way] as Head).lit


## What this driver can make out: the head at the line before him, in the lane the small lamps at its far end. -2: snow on it.
func seen_by(c: Car) -> int:
	if c.nose() > -STOP + 0.4 and gate(c) < 900.0:
		return -1 if sign_to == 0 else GREEN if sign_to == c.way else RED
	if c.nose() > -STOP + 0.4:
		return (heads[-c.way] as Head).behind
	if c.nose() < -STOP - 70.0:
		return -1
	var h: Head = heads[c.way]
	return -2 if h.covered else h.lit


func press(what: int) -> void:
	Sfx.play3d("stone_button_click", boxes[what].global_position, 3.0)
	_caps[what].position.z = 0.02
	_caps[what].create_tween().tween_property(_caps[what], "position:z", 0.07, 0.25).set_delay(0.08)
	presses.append(_t)
	presses = presses.filter(func(t: float) -> bool: return _t - t < 2.6)
	state = what
	print("[light] pressed %s" % ["red", "yellow", "green"][what])
	if presses.size() >= 6 and mad <= 0.0:
		mad = 3.5
		print("[light] mashed: it flickers")
		Sfx.play3d("crack", boxes[1].global_position, 2.0)
		var n := 0
		for c in cars:
			if not c.gone and CarBubble.near(c) and n < 3:
				_later(0.5 + n * 0.9, c, "mash")
				n += 1


func _later(secs: float, c: Car, about: String) -> void:
	get_tree().create_timer(secs, false, true).timeout.connect(func() -> void:
		c.honk()
		says(c, about, 3))


func toggle_sack() -> void:
	sack_on = not sack_on
	var down := sack_on
	Sfx.play3d("drop" if down else "pickup", _sack.global_position)
	var tw := _sack.create_tween()
	tw.tween_property(_sack, "position", Vector3(0, 0.62, 0) if down else Vector3(0.62, -0.28, 0.12), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not down:
		Sfx.play3d("bell", _sack.global_position)
		for c in cars:
			if not c.gone and CarBubble.near(c):
				_later(1.0, c, "mad")
				break
	print("[light] sack %s" % ("on: the buttons count" if down else "off: the automatic is mad"))


func _show() -> void:
	var a := state
	var b := [GREEN, YELLOW, RED][state] as int if state >= 0 else -1
	if Plant.on("light_same"):
		b = a
	if state < 0:
		a = YELLOW if fmod(_t, 1.1) < 0.55 else -1      # the sack over it, it only blinks
		b = a
	if not sack_on or mad > 0.0:
		if _t > _mad_next:
			_mad_next = _t + _rng.randf_range(0.12, 0.3 if mad > 0.0 else 0.9)
			_mad_show = [_rng.randi_range(-1, 2), _rng.randi_range(-1, 2)]
		a = _mad_show[0]
		b = _mad_show[1]
	(heads[1] as Head).show_it(a, b)
	(heads[-1] as Head).show_it(b, a)


func _physics_process(dt: float) -> void:
	_t += dt
	mad = maxf(0.0, mad - dt)
	_hush -= dt
	_show()
	_chain()
	var desk := spot(-STOP - 5.5, 7.6)
	var far := desk if finished else spot(STOP + 5.5, 7.6)      # both at the far end, 95 m from the buttons on hard: still at it, until their van is through
	var near := get_tree().get_nodes_in_group("player").any(func(n: Node) -> bool: return minf((n as Node3D).global_position.distance_to(desk), (n as Node3D).global_position.distance_to(far)) < 80.0)
	alone_t = 0.0 if near else alone_t + dt
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van == null:
		return
	var x := x_of(van.global_position)
	var side := 1 if x > STOP + 4.0 else -1 if x < -STOP - 4.0 else 0
	if side != 0:
		if _van_side != 0 and side != _van_side and van.driver != null:
			van_through += 1
			print("[light] the van is through")
			_maybe_done()
		_van_side = side


func x_of(p: Vector3) -> float:
	var i := int(road.nearest(p.x, p.z)["index"])
	return _far_m[i] + (p - road.point(i)).dot(road.forward(i))


# --- who stands where

func _box(c: Car, s: float) -> Array:
	var fore := c._line_point(c._line, s + c.body_half * 0.6)
	var aft := c._line_point(c._line, s - c.body_half * 0.6)
	return [Vector2(fore.x + aft.x, fore.z + aft.z) * 0.5, Vector2(fore.x - aft.x, fore.z - aft.z).normalized(), c.body_half, c.half_width]


## m it can go on (1) or back (-1) before something really stands there, and what.
func room(c: Car, way: int, upto: float) -> Array:
	var near: Array[Node3D] = []
	for o: TrafficCar in TrafficCar._all:
		if o != c and o.active and o.visible and o._pos.distance_to(c._pos) < upto + 14.0:
			near.append(o)
	for g: String in ["camper", "player"]:
		for n: Node3D in get_tree().get_nodes_in_group(g):
			if n.global_position.distance_to(c._pos) < upto + 12.0 and absf(n.global_position.y - c._pos.y) < 2.2 and not (n is PlayerRig and (n as PlayerRig).seat != null):
				near.append(n)
	var there := near.map(func(n: Node3D) -> Array: return JunctionJam.box_of(n))
	var here := _box(c, c._line_s)
	var now := there.map(func(b: Array) -> float: return JunctionJam.gap_of(here, b))
	var d := 0.25
	while d < upto:
		var b := _box(c, c._line_s + d * way)
		for k in near.size():
			var g := JunctionJam.gap_of(b, there[k])
			if g < 0.22 and g < float(now[k]) - 0.01:
				return [d - 0.25, near[k]]
		d += 0.25 if d < 4.0 else 0.75
	return [upto, null]


## Backs until its middle is at `to`. Those behind it have to as well (`_chain`).
func send_back(c: Car, to: float) -> bool:
	if c.order == BACK:
		return true
	if c.no_room > 0.0:
		return false
	var r := room(c, -1, 2.0)
	if float(r[0]) < 0.6 and not r[1] is Car:
		c.tell("behind" if r[1] is Camper else "person", 3)
		return false
	c.order = BACK
	c.until = to
	c.free = r[0]
	c.ahead = r[1]
	c.speed = 0.0
	c.let = 0.0
	c.went_on = -1
	c.tell("back", 3)
	print("[light] %s backs up" % c.name)
	return true


func _chain() -> void:
	for c in cars:
		if c.gone or c.order != BACK:
			continue
		for o in cars:
			if o == c or o.gone or o.way != c.way or o.u() > c.u() or o.no_room > 0.0:
				continue
			var to := c.until - c.body_half - o.body_half - 1.4
			if o.u() > to + 0.1 and c.u() - c.body_half - o.nose() < 4.0:
				if o.order != BACK:
					o.order = BACK
					o.until = to
					o.went_on = -1
				o.until = minf(o.until, to)


func met(c: Car, _o: Node3D) -> void:
	meets += 1
	print("[light] nose to nose: %s and %s" % [c.name, _o.name])


# --- out, away, back again

func out(c: Car) -> void:
	if c.kind in ["bus", "truck"]:
		var h: Head = heads[-c.way]
		_slush(c)
		h.cover(true)
		print("[light] slush over the head at the %s end" % ("far" if c.way > 0 else "near"))
	c.wrong = false
	if c.trips == 0:
		out_first += 1
	if c.trips == 0 and out_first == cars.size():
		c.tell("last", 3)
		c.honk()
	elif c.kind == "bus":
		c.tune = 0.0
		c.tell("bus" if c.trips == 0 else "bus_again", 3)
	else:
		if c.trips > 0 or _rng.randf() < 0.6:
			c.tell("again" if c.trips > 0 else "thanks", 2)
			c.honk()
	_maybe_done()


func _maybe_done() -> void:
	if finished or van_through == 0 or out_first < cars.size():
		return
	finished = true
	print("[light] everybody is through, the van too")
	for c in cars:                       # the bus is the first to come back, with its tune
		if c.kind == "bus" and c.gone:
			c.away = minf(c.away, 2.0)
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		p.think("We could do this for a living.", 3.0)


func leave(c: Car) -> void:
	c.gone = true
	c.trips += 1
	c.speed = 0.0
	c.away = _rng.randf_range(12.0, 30.0)
	c._show(false)
	CarBubble.hush(c)


## Back the other way, if the road there is free and not too many wait already.
func come(c: Car) -> void:
	c.away = 2.0
	if LEVEL != 1 and out_first < cars.size():
		return
	var wait := cars.filter(func(o: Car) -> bool: return not o.gone and o.way == -c.way and o.nose() < -STOP + 1.0).size()
	if wait >= 3 and c.kind != "bus":
		return
	var at := spot(-c.way * -1.0 * (LONG - 10.0), 0.0)
	for n: Node3D in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("camper") + cars.filter(func(o: Car) -> bool: return not o.gone):
		if n.global_position.distance_to(at) < 60.0:
			return
	c.way = -c.way
	c.direction = c.way
	_place(c, -LONG + 10.0)
	c.speed = 8.0


# --- words

func says(c: Car, about: String, rank: int, least := 0.0) -> void:
	var key := "%s %s" % [c.name, about]
	if c.gone or not CarBubble.near(c) or _t - float(_said.get(key, -99.0)) < maxf(least, 1.5):
		return
	if rank < 3 and (_hush > 0.0 or c.quiet > 0.0):
		return
	_said[key] = _t
	var n := int(_said.get(about, hash(c.name) % 3))
	_said[about] = n + 1
	var lines: Array = SAYS[about]
	var words: String = lines[n % lines.size()]
	var secs := maxf(3.0, CarBubble.time_for(words))
	c.quiet = secs
	_hush = 2.2
	CarBubble.say(c, words, secs, Vector3.ZERO, rank)
	print("[light] %s: %s" % [c.name, words])


# --- what stands there

## m from the road's middle to the foot of the snow.
func _foot(x: float) -> float:
	var w := lerpf(2.45, 5.6, smoothstep(NARROW - 1.0, NARROW + 11.0, absf(x)))
	return maxf(w, lerpf(5.3, 2.45, smoothstep(BAY + 1.0, BAY + 10.0, absf(x)))) if BAY > 0.0 else w


## The round sign on its pole in the middle of the passing place: one face green, the other red. Whoever holds it turns it.
func _stop_go() -> void:
	var at := spot(0.0, 0.0)
	var base := Node3D.new()
	base.name = "StopGo"
	add_child(base)
	base.global_transform = Transform3D(Basis.looking_at(along(0.0), Vector3.UP), at)
	base.add_child(Build.solid_cyl(0.035, 2.5, black, Vector3.UP * 1.25))
	base.add_child(Build.sphere(0.5, snow_mat, Vector3(0, 0.02, 0), Vector3(1, 0.5, 1)))
	_sign = Node3D.new()
	_sign.position = Vector3.UP * 2.25
	_sign.rotation.y = PI * 0.5
	base.add_child(_sign)
	_sign.add_child(Build.cyl(0.46, 0.05, black, Vector3.ZERO, Vector3(90, 0, 0), 24))
	for s: float in [1.0, -1.0]:          # +Z faces those who come along the road: green at 0 degrees
		var col: Color = LAMPS[GREEN] if s > 0.0 else LAMPS[RED]
		_sign.add_child(Build.cyl(0.41, 0.02, ToonMat.make(col, 0.0, 0.5, col * 0.35), Vector3(0, 0, 0.03 * s), Vector3(90, 0, 0), 24))
	sign_area = Build.interact_area(Vector3(0.5, 1.9, 0.5), Vector3(0, 1.6, 0), "Turn the sign", func(_p: PlayerRig) -> void: turn_sign(), "StopGoArea")
	base.add_child(sign_area)


func turn_sign() -> void:
	sign_to = 1 if sign_to <= 0 else -1
	Sfx.play3d("creak", _sign.global_position, 2.0)
	_sign.create_tween().tween_property(_sign, "rotation:y", 0.0 if sign_to > 0 else PI, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	print("[light] the sign: green for those going %s" % ("away from the buttons" if sign_to > 0 else "towards the buttons"))


## One snow bank: steep to the lane, broad on top, and on the outside a slope to walk up.
func _bank(side: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array[PackedVector3Array] = []
	var far := int(NARROW + 20.0)
	for k in far * 2 + 1:
		var x := float(k - far)
		var inner := _foot(x)
		# into the passing place one can walk down
		var soft := 1.0 - smoothstep(4.0, 8.0, absf(x)) if BAY > 0.0 and side > 0.0 else 0.0
		var bump := sin(x * 0.53 + side) * 0.5 + sin(x * 1.31 + side * 2.0) * 0.3
		var h := (HIGH + bump * 0.35) * (1.0 - smoothstep(NARROW + 2.0, NARROW + 19.0, absf(x)))
		var row := PackedVector3Array()
		for q: Array in [[0.0, -0.1], [0.22, 0.45], [0.6, 0.86], [1.2, 1.0], [3.4, 0.98 + bump * 0.02], [5.2, 0.72], [9.4 + bump, -0.06]]:
			var p := spot(x, side * (inner + float(q[0]) + soft * minf(float(q[0]) * 2.6, 3.2)))
			p.y = road.point(mid).y + h * float(q[1]) + (-0.06 if float(q[1]) <= 0.0 else 0.03)
			row.append(p)
		rows.append(row)
	for k in rows.size() - 1:
		for j in rows[k].size() - 1:
			var q := [rows[k][j], rows[k + 1][j], rows[k + 1][j + 1], rows[k][j + 1]]
			for n: int in ([0, 1, 2, 0, 2, 3] if side < 0.0 else [0, 2, 1, 0, 3, 2]):
				st.add_vertex(q[n])
	st.index()
	st.generate_normals()
	var mesh := st.commit()
	var body := StaticBody3D.new()
	body.name = "Bank"
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := ToonMat.make(Color(0.86, 0.87, 0.89), 0.0).duplicate() as StandardMaterial3D
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = true
	cs.shape = shape
	body.add_child(cs)
	add_child(body)


func _head(way: int) -> void:
	var h := Head.new()
	h.name = "Head%d" % way
	var at := spot(-way * (STOP - 2.5), way * 5.5)
	add_child(h)
	h.global_transform = Transform3D(Basis.looking_at(along(-way * STOP) * way, Vector3.UP), at)      # its -Z looks into the lane
	h.add_child(Build.solid_cyl(0.07, 3.4, black, Vector3.UP * 1.7))
	h.add_child(Build.solid_box(Vector3(0.62, 1.66, 0.34), black, Vector3(0, 2.75, 0.05)))
	for k in 3:
		var y := 3.28 - 0.53 * k
		var lamp := Build.cyl(0.205, 0.06, Head.mat(k, false), Vector3(0, y, 0.24), Vector3(90, 0, 0), 20, "Lamp%d" % k)
		h.add_child(lamp)
		h.lamps.append(lamp)
		h.add_child(Build.box(Vector3(0.5, 0.03, 0.24), black, Vector3(0, y + 0.23, 0.33), Vector3(8, 0, 0)))
		var small := Build.cyl(0.11, 0.05, Head.mat(k, false), Vector3(0, y, -0.14), Vector3(90, 0, 0), 14, "Back%d" % k)
		h.add_child(small)
		h.backs.append(small)
	h.add_child(Build.sphere(0.36, snow_mat, Vector3(0, 3.6, 0.05), Vector3(1, 0.35, 0.7)))
	h.snow = Node3D.new()
	h.snow.visible = false
	h.add_child(h.snow)
	for k in 9:
		h.snow.add_child(Build.sphere(_rng.randf_range(0.2, 0.3), snow_mat, Vector3(_rng.randf_range(-0.17, 0.17), 2.05 + 0.18 * k, 0.33), Vector3(1.1, 1.0, 0.55)))
	h.flakes = _flakes(46)
	h.flakes.position = Vector3(0, 2.7, 0.4)
	h.add_child(h.flakes)
	var clean := func(p: PlayerRig) -> void:
		if h.covered:
			h.cover(false)
			print("[light] P%d knocks the snow off" % (p.index + 1))
	var a := Build.interact_area(Vector3(0.8, 2.6, 0.8), Vector3(0, 1.5, 0.05), "", clean, "Knock%d" % way)
	a.set_meta("prompt_fn", func(_p: PlayerRig) -> String: return "Knock the snow off" if h.covered else "")
	a.set_meta("on_headbutt", clean)
	h.add_child(a)
	heads[way] = h


func _flakes(n: int) -> CPUParticles3D:
	var e := CPUParticles3D.new()
	e.emitting = false
	e.one_shot = true
	e.amount = n
	e.lifetime = 1.1
	e.explosiveness = 0.92
	e.direction = Vector3.UP
	e.spread = 75.0
	e.initial_velocity_min = 1.0
	e.initial_velocity_max = 4.0
	var m := SphereMesh.new()
	m.radius = 0.06
	m.height = 0.12
	m.radial_segments = 6
	m.rings = 3
	m.material = snow_mat
	e.mesh = m
	return e


func _slush(c: Car) -> void:
	var e := _flakes(110)
	e.initial_velocity_max = 8.0
	add_child(e)
	e.global_position = c._pos + Vector3.UP * 0.3
	e.emitting = true
	e.finished.connect(e.queue_free)
	Sfx.play3d("splat", c._pos, 5.0, 0.1, 0.7)


## The cabinet with the three buttons, and beside it the automatic under its sack.
func _desk() -> void:
	var d := Node3D.new()
	d.name = "Desk"
	add_child(d)
	d.global_transform = Transform3D(Basis.looking_at(along(-STOP - 6.5), Vector3.UP), spot(-STOP - 5.5, 7.6))      # you face the lane as you press
	d.add_child(Build.solid_box(Vector3(0.62, 1.15, 0.4), black, Vector3(0, 0.95, 0)))
	d.add_child(Build.solid_box(Vector3(0.16, 0.5, 0.16), grey, Vector3(0, 0.2, 0)))
	d.add_child(Build.sphere(0.4, snow_mat, Vector3(0, 1.53, 0), Vector3(1, 0.22, 0.6)))
	for k in 3:
		var at := Vector3(0, 1.36 - 0.33 * k, 0.2)
		d.add_child(Build.cyl(0.15, 0.05, white, at + Vector3(0, 0, 0.01), Vector3(90, 0, 0), 20))
		var cap := Node3D.new()
		cap.position = at + Vector3(0, 0, 0.07)
		var turn := Node3D.new()
		turn.position = at
		cap.position = Vector3(0, 0, 0.07)
		turn.add_child(cap)
		d.add_child(turn)
		cap.add_child(Build.cyl(0.118, 0.09, ToonMat.make(LAMPS[k], 0.008, 0.5, (LAMPS[k] as Color) * 0.25), Vector3.ZERO, Vector3(90, 0, 0), 20))
		_caps.append(cap)
		var what := k
		var a := Build.interact_area(Vector3(0.42, 0.3, 0.1), at + Vector3(0, 0, 0.06), ["Red here", "Yellow", "Green here"][k], func(_p: PlayerRig) -> void: press(what), "Button%d" % k)
		d.add_child(a)
		boxes.append(a)
	# the automatic: a tin box with a bell, knocked about, the sack tied over it
	var auto := Node3D.new()
	auto.position = Vector3(1.25, 0, 0.1)
	auto.rotation_degrees = Vector3(0, -12, 4)
	d.add_child(auto)
	auto.add_child(Build.solid_box(Vector3(0.5, 0.95, 0.34), grey, Vector3(0, 0.55, 0)))
	auto.add_child(Build.sphere(0.1, black, Vector3(0, 1.08, 0)))
	for k in 4:
		auto.add_child(Build.box(Vector3(0.3, 0.025, 0.02), black, Vector3(0, 0.5 + 0.08 * k, 0.18)))
	_sack = Node3D.new()
	_sack.name = "Sack"
	_sack.position = Vector3(0, 0.62, 0)
	auto.add_child(_sack)
	var cloth := ToonMat.make(Color(0.60, 0.58, 0.54))
	_sack.add_child(Build.sphere(0.42, cloth, Vector3(0, 0.06, 0), Vector3(0.95, 1.12, 0.78)))
	_sack.add_child(Build.cyl(0.36, 0.5, cloth, Vector3(0, -0.26, 0), Vector3.ZERO, 12))
	_sack.add_child(Build.cyl(0.375, 0.035, black, Vector3(0, -0.2, 0), Vector3(3, 0, 2), 12))
	_sack.add_child(Build.cone(0.13, 0.26, cloth, Vector3(0.05, 0.6, 0), Vector3(0, 0, -25), 8))
	_sack_area = Build.interact_area(Vector3(0.9, 1.3, 0.9), Vector3(0, 0.75, 0), "", func(_p: PlayerRig) -> void: toggle_sack(), "SackArea")
	_sack_area.set_meta("prompt_fn", func(_p: PlayerRig) -> String: return "Lift the sack" if sack_on else "Put the sack back")
	auto.add_child(_sack_area)


## Somebody has sat up there before: a bench in the snow over the bend, a shovel; poles along the lane, firs behind.
func _lived_in() -> void:
	var y := road.point(mid).y
	var wood := ToonMat.make(Color(0.34, 0.32, 0.31))
	var bench := Node3D.new()
	bench.name = "Bench"
	add_child(bench)
	bench.global_transform = Transform3D(Basis.looking_at(spot(L["bench"], 0) - spot(L["bench"], -5), Vector3.UP) * Basis(Vector3.UP, 0.14), spot(L["bench"], -5.3) * Vector3(1, 0, 1) + Vector3.UP * (y + HIGH - 0.02))
	bench.add_child(Build.solid_box(Vector3(1.7, 0.07, 0.42), wood, Vector3(0, 0.46, 0)))
	for s: float in [-0.68, 0.66]:
		bench.add_child(Build.box(Vector3(0.1, 0.5, 0.36), wood, Vector3(s, 0.22, 0)))
	bench.add_child(Build.sphere(0.4, snow_mat, Vector3(-0.5, 0.5, 0), Vector3(0.9, 0.16, 0.5)))
	bench.add_child(Build.cyl(0.05, 0.24, black, Vector3(0.45, 0.62, 0.04), Vector3.ZERO, 10))
	bench.add_child(Build.cyl(0.035, 1.25, wood, Vector3(1.35, 0.5, 0.25), Vector3(7, 0, -11), 8))
	bench.add_child(Build.box(Vector3(0.34, 0.07, 0.05), black, Vector3(1.48, 1.12, 0.3), Vector3(7, 0, -11)))
	for f: float in [-1.41, -0.89, -0.36, 0.25, 0.77, 1.39]:
		var x := f * NARROW
		for s: float in [1.0, -1.0]:
			var at := spot(x + s * 1.7, s * (_foot(x + s * 1.7) + 0.95))
			at.y = y + HIGH * (1.0 - smoothstep(NARROW + 2.0, NARROW + 19.0, absf(x + s * 1.7))) + 0.25
			add_child(Build.cyl(0.035, 1.5, black, at, Vector3(s * 4.0 + x * 0.1, 0, x * 0.2), 6, "SnowPole"))
	var fir := ToonMat.make(Color(0.20, 0.21, 0.21))
	for k in 46:
		var s := 1.0 if k % 2 == 0 else -1.0
		var p := spot(_rng.randf_range(-130, 130), s * _rng.randf_range(20, 62))
		var big := _rng.randf_range(0.8, 1.6)
		for j in 3:
			add_child(Build.cone((1.9 - 0.45 * j) * big, 2.6 * big, fir, p + Vector3.UP * (1.9 + 1.5 * j) * big, Vector3.ZERO, 8, "Fir"))
			add_child(Build.cone((1.25 - 0.32 * j) * big, 1.5 * big, snow_mat, p + Vector3.UP * (2.52 + 1.5 * j) * big, Vector3.ZERO, 8, "FirSnow"))


## A country bus: one long white box, black windows, its lamps where TrafficCar looks for them.
func bus_body(n: Node3D) -> Vector3:
	var l := 10.4
	var w := 2.3
	var glass := ToonMat.make(Color(0.15, 0.17, 0.20), 0.0, 0.3)
	var lamp := ToonMat.make(Color(1.0, 0.96, 0.82), 0.0, 0.4, Color(1.0, 0.92, 0.70))
	var tail := ToonMat.make(Color(0.62, 0.08, 0.09), 0.0, 0.4, Color(0.45, 0.02, 0.02))
	n.add_child(Build.box(Vector3(w, 2.2, l), white, Vector3(0, 1.62, 0), Vector3.ZERO, "Body"))
	n.add_child(Build.box(Vector3(w - 0.2, 0.16, l - 0.3), white, Vector3(0, 2.78, 0), Vector3.ZERO, "Roof"))
	n.add_child(Build.box(Vector3(w - 0.4, 0.4, l - 0.4), black, Vector3(0, 0.5, 0), Vector3.ZERO, "Under"))
	n.add_child(Build.box(Vector3(w + 0.03, 0.14, l + 0.03), black, Vector3(0, 1.18, 0), Vector3.ZERO, "Stripe"))
	n.add_child(Build.box(Vector3(w - 0.25, 0.95, 0.04), glass, Vector3(0, 2.0, -l * 0.5 - 0.01), Vector3.ZERO, "Windscreen"))
	n.add_child(Build.box(Vector3(w - 0.7, 0.7, 0.04), glass, Vector3(0, 2.05, l * 0.5 + 0.01), Vector3.ZERO, "RearGlass"))
	n.add_child(Build.box(Vector3(w + 0.02, 0.24, 0.16), black, Vector3(0, 0.48, -l * 0.5 - 0.02), Vector3.ZERO, "Bumper"))
	for s: float in [-1.0, 1.0]:
		for k in 6:
			n.add_child(Build.box(Vector3(0.03, 0.78, 1.28), glass, Vector3(s * w * 0.5, 2.02, -3.1 + 1.45 * k), Vector3.ZERO, "Window"))
		n.add_child(Build.box(Vector3(0.14, 0.5, 0.1), black, Vector3(s * (w * 0.5 + 0.14), 2.0, -l * 0.5 + 0.05), Vector3.ZERO, "Mirror"))
		for z: float in [-3.3, 3.0]:
			n.add_child(Build.cyl(0.47, 0.26, black, Vector3(s * (w * 0.5 - 0.11), 0.47, z), Vector3(0, 0, 90), 18, "Wheel"))
			n.add_child(Build.cyl(0.26, 0.28, grey, Vector3(s * (w * 0.5 - 0.105), 0.47, z), Vector3(0, 0, 90), 12, "Hub"))
		n.add_child(Build.box(Vector3(0.34, 0.2, 0.06), lamp, Vector3(s * 0.85, 0.74, -l * 0.5 - 0.03), Vector3.ZERO, "Lamp"))
		n.add_child(Build.box(Vector3(0.26, 0.2, 0.06), tail, Vector3(s * 0.9, 0.76, l * 0.5 + 0.03), Vector3.ZERO, "Tail"))
	n.add_child(Build.box(Vector3(0.03, 1.75, 0.9), glass, Vector3(-w * 0.5, 1.45, -4.45), Vector3.ZERO, "Door"))
	return Vector3(w, 2.9, l)
