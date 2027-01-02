class_name CabToys
extends Node3D
## Beside the driver (the user, 2027-01-01: "are we there yet"): the passenger's window that whistles, mist to draw in,
## hands where they don't belong and the smack for them, tea, and the question. All in the van body's frame; nothing in here
## touches how the van drives. What is looked at comes through PlayerRig._find_cab_button, presses through `press`.

const MEDDLE: Array[String] = ["hazard", "wipers", "horn", "radio"]      ## the passenger reaches over for these
const ONLY_PASSENGER: Array[String] = ["crank", "flask", "cup"]
const WIND_S := 2.2               ## s of cranking from shut to open
const REACH_S := 0.35             ## the hand is on its way: smacked now, nothing gets pressed
const STAY_S := 1.3               ## and so long it lingers there
const SORE_S := 45.0
const SCALE := [0, 2, 4, 7, 9]    ## semitones: no speed sounds wrong
const KMH_FROM := 10.0
const KMH_NOTE := 5.0             ## km/h from one note to the next
const COASTER := Vector3(0.68, 1.606, -2.43)
const FLASK := Vector3(0.82, 1.60, -2.61)      # at 1.0 it stood before the driver's right mirror
const HEATER := Vector3(0.40, 1.665, -2.50)      ## on the dash before the passenger, in the driver's reach too
const HAND_S := 0.10               ## s from the lap to the glass
const ASKS: Array[String] = ["Are we there yet?", "Are we there yet?!", "How about now?", "And now?", "My bum's asleep.",
	"Are we there now, though?", "I need to pee.", "You said we were nearly there.", "Aaaare weeee theeeere yeeeet?", "I'm not going to stop, you know."]
const ANSWERS: Array[String] = ["Nope.", "Five minutes.", "Ask me again and you're walking.", "Yes. Get out.", "We passed it an hour ago.",
	"You've got the map. You tell me.", "Shh. I'm driving."]
const OWS: Array[String] = ["Ow!", "Hey!", "Ow! That one hurt!", "I wasn't doing anything!", "Okay, okay!"]
const SPILLS: Array[String] = ["Hot! Hot hot hot!", "That was my good leg.", "Can you drive round the corners slower?"]

var c: Camper
var open := 0.0                   ## the passenger's window: 0 shut, 1 down
var cold := 0.0                   ## the glass
var mist := 0.0
var demist := false
var note := -1                    ## the note it whistles, -1 none
var panes: Array[MistPane] = []   ## windscreen (passenger's half), side window
var dash: MistPane                ## what the tea leaves
var level := 0.0                  ## tea in the cup
var cup_by: PlayerRig = null
var station := 0                  ## 0 off
var hand := {}                    ## the reaching hand: {id, t, done, back}
var smacks := 0
var spilt := 0.0
var asked := 0
var drawn_back := 0               ## drivers who drew something back
var _sore := 0.0
var _offer := 0.0                 ## s the driver may still answer
var _later: Array = []            ## [s, Callable]
var _winds := 1.0
var _was_dry := true
var _drawn_s := 0.0
var _last_at := Vector2.INF
var _last_pane: MistPane
var _acc := Vector2.ZERO          ## m/s2 felt in the cab: right, forward
var _vel := Vector3.ZERO
var _drops: Array = []            ## running tea: [Vector2 on the dash, wet s]
var _spill_say := 0.0
var _near := {}                   ## TrafficCar -> s beside a drawing
var _replies := {}                ## TrafficCar -> [MistPane, s]
var _look_t := 0.0
var _glass: Node3D
var _crank: Node3D
var _flask: Node3D
var _cup: Node3D
var _tea: MeshInstance3D
var _stream: MeshInstance3D
var _coaster: Node3D
var _arm: Node3D
var _grip: Node3D
var _palm: StandardMaterial3D
var _draws: Node3D                ## the passenger's own hand on the glass: finger tip at its origin, +Z back to the wrist
var _sleeve: Array[Node3D] = []   ## its forearm and upper arm, each 1 m long, +Z away from the hand
var _skin: StandardMaterial3D
var _coat: StandardMaterial3D
var _cuff: StandardMaterial3D
var _hand_k := 0.0                ## 0 in the lap, 1 on the glass
var _touch := Transform3D.IDENTITY
var _body: PlayerBody             ## whose lap arm is away while it draws
var warmth := 0.0                 ## the heater: 0 cold, 1 hot; its knob glows by it
var _knob: Node3D
var _glow: StandardMaterial3D
var _whistle: AudioStreamPlayer3D
var _wind: NoiseLoop
var _steam: CPUParticles3D
var _snow: CPUParticles3D
var _music: AudioStreamPlayer3D
var _songs: Array = []
var _task := -1


func setup(van: Camper) -> void:
	c = van
	name = "CabToys"
	var white := ToonMat.make(Color(0.93, 0.93, 0.91), 0.003)
	var black := ToonMat.make(Color(0.045, 0.045, 0.05), 0.003)
	var grey := ToonMat.make(Color(0.40, 0.40, 0.43), 0.003)
	# the panes
	var ws := MistPane.make(Vector2(1.04, 0.98), false, 0.35)
	ws.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(18.0)), Vector3(0, 2.16, -2.96)) * Transform3D(Basis(), Vector3(0.53, 0, 0.036))
	add_child(ws)
	var side := MistPane.make(Vector2(1.38, 0.62))
	side.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-0.03, 1.825, 0.72))
	var door: Node3D = c.cab_doors.hinge["passenger"]
	door.add_child(side)
	_glass = door.get_node("Window")
	panes = [ws, side]
	dash = MistPane.make(Vector2(2.0, 0.46), true)
	dash.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 1.603, -2.61))
	add_child(dash)
	# the crank on the door
	_crank = _thing("crank", Vector3(1.02, 1.37, -2.28), Vector3(0, -90, 0), 0.0)
	var turn := _crank.get_meta("cap") as Node3D
	turn.add_child(Build.cyl(0.028, 0.03, grey, Vector3(0, 0, 0.015), Vector3(90, 0, 0), 14, "Hub"))
	turn.add_child(Build.box(Vector3(0.022, 0.13, 0.014), white, Vector3(0, 0.055, 0.032), Vector3.ZERO, "Lever"))
	turn.add_child(Build.cyl(0.015, 0.05, black, Vector3(0, 0.11, 0.06), Vector3(90, 0, 0), 10, "Knob"))
	# flask, cup, coaster
	_flask = _thing("flask", FLASK, Vector3.ZERO, 0.13)
	var f := _flask.get_meta("cap") as Node3D
	f.add_child(Build.cyl(0.042, 0.22, ToonMat.make(Color(0.80, 0.08, 0.09), 0.003), Vector3(0, -0.02, 0), Vector3.ZERO, 18, "Flask"))
	f.add_child(Build.cyl(0.030, 0.035, black, Vector3(0, 0.107, 0), Vector3.ZERO, 14, "Stopper"))
	_coaster = _thing("coaster", COASTER, Vector3.ZERO, 0.0)
	(_coaster.get_meta("cap") as Node3D).add_child(Build.cyl(0.055, 0.006, black, Vector3.ZERO, Vector3.ZERO, 20, "Coaster"))
	_cup = _thing("cup", COASTER, Vector3.ZERO, 0.04)
	var k := _cup.get_meta("cap") as Node3D
	k.add_child(Build.cyl(0.038, 0.066, white, Vector3.ZERO, Vector3.ZERO, 18, "Lid"))
	k.add_child(Build.cyl(0.033, 0.002, black, Vector3(0, 0.0335, 0), Vector3.ZERO, 18, "Inside"))
	_tea = Build.cyl(0.033, 0.003, ToonMat.make(Color(0.30, 0.15, 0.06), 0.0), Vector3(0, 0.035, 0), Vector3.ZERO, 18, "Tea")
	k.add_child(_tea)
	_stream = Build.cyl(0.005, 0.12, ToonMat.make(Color(0.30, 0.15, 0.06), 0.0), COASTER + Vector3(0, 0.12, 0), Vector3.ZERO, 8, "Stream")
	_stream.visible = false
	add_child(_stream)
	# the hand that reaches over, and the finger on the glass
	_palm = StandardMaterial3D.new()
	_palm.albedo_color = Color(0.72, 0.52, 0.40)
	_arm = Node3D.new()
	_arm.visible = false
	add_child(_arm)
	_arm.add_child(Build.box(Vector3(0.085, 0.085, 0.50), black, Vector3(0, 0, 0.34), Vector3.ZERO, "Sleeve"))
	_arm.add_child(Build.box(Vector3(0.085, 0.035, 0.10), _palm, Vector3(0, 0, 0.05), Vector3.ZERO, "Palm"))
	_arm.add_child(Build.box(Vector3(0.022, 0.022, 0.07), _palm, Vector3(-0.02, 0, -0.03), Vector3.ZERO, "Finger"))
	_grip = Node3D.new()                # the hand round the cup
	_grip.visible = false
	k.add_child(_grip)
	var skin := ToonMat.make(Color(0.72, 0.52, 0.40), 0.003)      # not `_palm`: that one goes red
	_grip.add_child(Build.box(Vector3(0.035, 0.045, 0.07), skin, Vector3(0.05, -0.005, 0.01), Vector3.ZERO, "Fist"))
	_build_hand()
	_build_heater(white, black)
	# sounds, steam, snow
	_whistle = _speaker(_tone(), Vector3(1.05, 1.95, -1.9))
	_wind = NoiseLoop.new()
	_wind.kind = NoiseLoop.Kind.WIND
	_wind.max_distance = 14.0
	_wind.volume_db = 2.0
	_wind.position = Vector3(1.05, 1.95, -1.9)
	add_child(_wind)
	_music = _speaker(null, Vector3(0.1, 1.5, -2.3))
	_music.volume_db = -12.0
	_steam = _puffs(Color(1, 1, 1, 0.22), 0.016, 7, 1.1)
	_steam.direction = Vector3.UP
	_steam.initial_velocity_min = 0.06
	_steam.initial_velocity_max = 0.12
	_snow = _puffs(Color(1, 1, 1, 0.95), 0.014, 26, 0.5)
	_snow.position = Vector3(1.04, 2.0, -2.0)
	_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snow.emission_box_extents = Vector3(0.01, 0.12, 0.4)
	_snow.direction = Vector3(-1, -0.2, 0.7)
	_snow.initial_velocity_min = 0.8
	_snow.initial_velocity_max = 1.8


func _thing(id: String, at: Vector3, rot: Vector3, lift: float) -> Node3D:
	var b: Node3D = c.cab._holder(c.cab, id, id, at + Vector3(0, lift, 0))
	b.rotation_degrees = rot
	c.cab._cap(b)
	b.set_meta("mat", StandardMaterial3D.new())
	return b


func _speaker(s: AudioStream, at: Vector3) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.position = at
	p.unit_size = 4.0
	p.max_distance = 25.0
	add_child(p)
	return p


func _puffs(col: Color, r: float, n: int, life: float) -> CPUParticles3D:
	var s := CPUParticles3D.new()
	s.mesh = SphereMesh.new()
	(s.mesh as SphereMesh).radius = r
	(s.mesh as SphereMesh).height = r * 2.0
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.material_override = m
	s.amount = n
	s.lifetime = life
	s.gravity = Vector3.ZERO
	s.spread = 20.0
	s.local_coords = true
	s.emitting = false
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)
	return s


func _own_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.roughness = 0.9
	return m


## A hand that points: the finger on the glass, three curled in, the thumb beside them, the cuff and the sleeve.
func _build_hand() -> void:
	_skin = _own_mat()
	_coat = _own_mat()
	_cuff = _own_mat()
	_draws = Node3D.new()
	_draws.name = "DrawHand"
	_draws.visible = false
	add_child(_draws)
	_draws.add_child(_rod(0.0095, 0.045, _skin, Vector3(0, 0, 0.026), 0.0, "FingerTip"))
	_draws.add_child(_rod(0.0110, 0.052, _skin, Vector3(0, 0.005, 0.068), 0.22, "FingerBase"))
	_draws.add_child(Build.box(Vector3(0.082, 0.032, 0.085), _skin, Vector3(0.024, 0.004, 0.130), Vector3(-6, 0, 0), "Back"))
	for k in 3:
		var x := 0.022 + 0.0205 * k
		_draws.add_child(_rod(0.0105, 0.046, _skin, Vector3(x, -0.006 - 0.003 * k, 0.082 + 0.004 * k), 0.75, "Knuckle%d" % k))
		_draws.add_child(_rod(0.0100, 0.040, _skin, Vector3(x, -0.030 - 0.002 * k, 0.088 + 0.004 * k), -1.0, "Curled%d" % k))
	var thumb := _rod(0.0115, 0.062, _skin, Vector3(-0.020, -0.018, 0.100), 0.15, "Thumb")
	thumb.rotation.y = -0.45
	_draws.add_child(thumb)
	for thick: Array in [[0.036, 0.047], [0.050, 0.060]]:
		var part := Node3D.new()
		part.name = "Sleeve%d" % _sleeve.size()
		_draws.add_child(part)
		part.top_level = true
		var arm := CylinderMesh.new()
		arm.bottom_radius = thick[0]
		arm.top_radius = thick[1]
		arm.height = 1.0
		part.add_child(Build.node(arm, _coat, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 0.5)), "Arm"))
		_sleeve.append(part)
	_draws.add_child(_rod(0.038, 0.030, _cuff, Vector3(0.022, 0, 0.180), 0.0, "Cuff"))
	_draws.add_child(_rod(0.026, 0.04, _skin, Vector3(0.023, 0.002, 0.165), 0.0, "Wrist"))


## Round, along Z, tipped by `tip` rad.
static func _rod(r: float, long: float, mat: Material, at: Vector3, tip: float, nm: String) -> MeshInstance3D:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = maxf(long + r, r * 2.0)
	m.radial_segments = 12
	m.rings = 4
	return Build.node(m, mat, Transform3D(Basis(Vector3.RIGHT, PI * 0.5 + tip), at), nm)


## The heater: a knob as big as a jam-jar lid before the passenger. Cold black, and the longer it runs the redder its ring.
func _build_heater(white: Material, black: Material) -> void:
	_knob = _thing("demist", HEATER, Vector3(-28, 0, 0), 0.0)
	_knob.add_child(Build.box(Vector3(0.150, 0.135, 0.07), black, Vector3(0, 0.004, -0.036), Vector3.ZERO, "Housing"))
	_glow = _own_mat()
	_glow.albedo_color = Color(0.20, 0.20, 0.21)
	_glow.emission_enabled = true
	_glow.emission = Color(1.0, 0.10, 0.03)
	_glow.emission_energy_multiplier = 0.0
	var ring := TorusMesh.new()
	ring.inner_radius = 0.041
	ring.outer_radius = 0.053
	_knob.add_child(Build.node(ring, _glow, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 0.002)), "Ring"))
	for s: float in [-1.0, 0.0, 1.0]:      # three waves of warm air, as on any dash
		for k in 3:
			_knob.add_child(Build.box(Vector3(0.0035, 0.0085, 0.002), white, Vector3(s * 0.011 + (0.0012 if k % 2 == 0 else -0.0012), 0.053 + 0.0065 * k, 0.001),
				Vector3(0, 0, 24.0 if k % 2 == 0 else -24.0), "Wave"))
	var cap := _knob.get_meta("cap") as Node3D
	cap.add_child(Build.cyl(0.036, 0.034, white, Vector3(0, 0, 0.018), Vector3(90, 0, 0), 24, "Knob"))
	cap.add_child(Build.box(Vector3(0.008, 0.032, 0.004), black, Vector3(0, 0.018, 0.0365), Vector3.ZERO, "Pointer"))


func _heater(delta: float) -> void:
	warmth = move_toward(warmth, 1.0 if demist else 0.0, delta / (2.0 if demist else 7.0))
	_glow.emission_energy_multiplier = 0.0 if Plant.on("heater_cold") else warmth * 2.2
	var cap := _knob.get_meta("cap") as Node3D
	cap.rotation.z = lerp_angle(cap.rotation.z, deg_to_rad(-120.0 if demist else 0.0), 1.0 - exp(-12.0 * delta))
	for m in panes:
		if not is_equal_approx(m.warm, warmth):
			m.warm = warmth


# --- what is looked at, and its words --------------------------------------------------

func other(p: PlayerRig) -> PlayerRig:
	return c.passenger if p == c.driver else c.driver


## Before the buttons: the hand in the way.
func look_first(p: PlayerRig, view: Transform3D) -> String:
	if p == c.driver and _out() and (-view.basis.z).angle_to(_arm.global_position - view.origin) < 0.6:
		return "hand"
	return ""


## After them.
func look(p: PlayerRig, view: Transform3D) -> String:
	var q := other(p)
	if q != null and (-view.basis.z).angle_to(q.seat.global_transform * Vector3(0, 0.55, 0) - view.origin) < 0.28:
		return "give" if cup_by == p else "answer" if p == c.driver and _offer > 0.0 else "ask" if p == c.passenger else ""
	if cup_by == p and level > 0.0 and (-view.basis.z).angle_to(_cup.global_position - view.origin) < 0.35:
		return "drink"
	if p == c.passenger and cup_by != p and p.current_target == null and mist > 0.3 and _drawn_s < 4.0 and _hand_k <= 0.0 and _pane(view) != null:
		return "mist"
	return ""


## Drawing or holding the cup: a click is no shove then.
func busy(p: PlayerRig) -> bool:
	return p == c.passenger and (cup_by == p or (mist > 0.3 and _drawn_s > 0.0))


func allowed(p: PlayerRig, id: String) -> bool:
	if id == "coaster":
		return cup_by == p
	if id == "cup":
		return p == c.passenger and cup_by == null
	return p == c.passenger or not id in ONLY_PASSENGER


func label(id: String) -> String:
	match id:
		"crank": return "Wind the window " + ("down" if _winds > 0.0 else "up")
		"flask": return "Pour some tea" if cup_by == null else "The cup's not on the dash"
		"cup": return "Take the cup"
		"coaster": return "Put the cup down"
		"give": return "Hand over the tea" if level > 0.0 else "Hand over the empty cup"
		"drink": return "Drink"
		"mist": return "Draw in the mist"
		"hand": return "Smack that hand"
		"ask": return "Are we there yet?"
		"answer": return "Answer"
		"radio": return ["Radio on", "Next station", "Radio off"][station]
		"demist": return "Window heater off" if demist else "Window heater on"
	return ""


func _pane(view: Transform3D) -> MistPane:
	for m in panes:
		if m.visible and m.hit(view.origin, -view.basis.z) != Vector2.INF:
			return m
	return null


# --- presses ------------------------------------------------------------------------

## The passenger's hand sets off for one of the driver's things. False: not his business, do it at once.
func meddle(p: PlayerRig, id: String) -> bool:
	if p != c.passenger or not id in MEDDLE or c.driver == null:
		return false
	if hand.is_empty():
		hand = {"id": id, "t": 0.0, "done": false, "back": 0.0}
	return true


func _out() -> bool:
	return not hand.is_empty() and hand.back <= 0.0


## The driver's own presses that come before any button: the smack, the answer. True: used up.
func first_press(p: PlayerRig) -> bool:
	if p != c.driver or not p.dev.just_pressed("interact"):
		return false
	if _out():
		_smack()
		return true
	if _offer > 0.0 and p.cab_hover in ["", "answer"]:
		_offer = 0.0
		p.thought_t = 0.0
		asked = 0
		var words := ANSWERS[randi() % ANSWERS.size()]
		_say(p, words)
		if words == "Five minutes.":
			_later.append([40.0, func() -> void:
				if c.passenger != null:
					c.passenger.think("That was never five minutes.", 3.0)])
		return true
	return false


func _smack() -> void:
	smacks += 1
	if hand.done and hand.id == "hazard" and c.indicator == 3:
		c.blinkers.press(3)
	hand.back = 0.001
	_sore = SORE_S
	Sfx.play3d("hit_soft", _arm.global_position, 3.0, 0.05, 1.5)
	if c.passenger != null:
		_say(c.passenger, OWS[(smacks - 1) % OWS.size()])
		_later.append([6.0, func() -> void:
			if c.passenger != null and hand.is_empty():
				c.passenger.think("Still worth it.", 2.0)])


func press(p: PlayerRig, id: String) -> void:
	match id:
		"cup":
			cup_by = p
			Sfx.play3d("pickup", _cup.global_position, -8.0)
		"coaster":
			cup_by = null
			Sfx.play3d("tick", _coaster.global_position, -4.0)
		"give":
			cup_by = other(p)
			Sfx.play3d("pickup", _cup.global_position, -8.0)
			if cup_by != null and level > 0.0:
				_later.append([1.0, func() -> void:
					if cup_by != null:
						_say(cup_by, "Ta." if cup_by == c.passenger else "Ooh, tea.")])
		"ask": _ask()
		"radio": _tune()
		"demist":
			demist = not demist
			Sfx.play3d("click", _knob.global_position, -8.0)
		"horn": c.attack.honk_for(0.1)


## Once a tick for whoever sits here.
func controls(p: PlayerRig) -> void:
	if p == c.passenger and p.dev.just_pressed("whistle") and not (p.map_open or p.phone_open or p.journal_open or p.wheel_open):
		_ask()


func _ask() -> void:
	if c.passenger == null or c.driver == null:
		return
	_say(c.passenger, ASKS[mini(asked, ASKS.size() - 1)] if asked < ASKS.size() else ASKS[2 + asked % (ASKS.size() - 2)])
	asked += 1
	if asked >= 3:
		_offer = 8.0
		c.driver.think("Right. Say something.", 5.0, c.driver.dev.glyph("interact"), func() -> bool: return _offer > 0.0)


func _say(p: PlayerRig, words: String) -> void:
	if other(p) != null:
		CarBubble.hush(other(p))         # the newest word is the one to read
	CarBubble.say(p, words, 2.5, Vector3(0, 0.56, -0.12), 3)


## Is this one holding the use key on a thing in here?
func _uses(p: PlayerRig) -> bool:
	return p != null and p.dev != null and not (p.map_open or p.phone_open or p.journal_open) \
		and (p.dev.held("interact") or (p.dev.kind == InputDevice.Kind.KBM and p.dev.held("map_place")))


# --- every tick ---------------------------------------------------------------------

func tick(delta: float) -> void:
	var v := c.linear_velocity
	var a := c.global_basis.inverse() * ((v - _vel) / maxf(delta, 0.001))
	_vel = v
	if a.length() < 60.0:                # a jump of place is no bend
		_acc = _acc.lerp(Vector2(a.x, -a.z), 1.0 - exp(-7.0 * delta))
	var p := c.passenger
	var kmh := v.length() * 3.6
	_sore = maxf(0.0, _sore - delta)
	_offer = maxf(0.0, _offer - delta)
	for l: Array in _later.duplicate():
		l[0] -= delta
		if l[0] <= 0.0:
			_later.erase(l)
			(l[1] as Callable).call()
	_window(delta, p, kmh)
	_heater(delta)
	_mist(delta, p)
	_reach(delta, p)
	_tea_time(delta)
	_neighbours(delta)
	_radio()


func _window(delta: float, p: PlayerRig, kmh: float) -> void:
	var winds := p != null and p.cab_hover == "crank" and _uses(p)
	if winds:
		var was := open
		open = clampf(open + _winds * delta / WIND_S, 0.0, 1.0)
		if open != was:
			(_crank.get_meta("cap") as Node3D).rotation.z -= _winds * delta * 9.0
			_glass.scale.y = 1.0 - open * 0.96
			_glass.position.y = 1.505 + 0.325 * _glass.scale.y
			panes[1].down = open * 0.60
			if int(open * 9.0) != int(was * 9.0):
				Sfx.play3d("creak", _crank.global_position, -16.0, 0.1, 1.6)
	elif _crank.has_meta("wound"):       # let go: the next time it goes the other way at the ends, else on
		_winds = -1.0 if open >= 0.99 else 1.0 if open <= 0.01 else -_winds
	if winds:
		_crank.set_meta("wound", true)
	else:
		_crank.remove_meta("wound")
	_wind.target = clampf(open * kmh / 45.0, 0.0, 1.0)
	# half open it sings; the gas pedal picks the note
	var loud := clampf(1.0 - absf(open - 0.5) / 0.3, 0.0, 1.0) * clampf((kmh - KMH_FROM) / 6.0, 0.0, 1.0)
	note = int((kmh - KMH_FROM) / KMH_NOTE) if loud > 0.02 else -1
	if note >= 0 and not Sfx.muted:
		if not _whistle.playing:
			_whistle.play()
		_whistle.volume_db = linear_to_db(loud) - 5.0
		_whistle.pitch_scale = lerpf(_whistle.pitch_scale, pitch_of(note), 1.0 - exp(-14.0 * delta))
	elif _whistle.playing:
		_whistle.stop()
	_snow.emitting = open > 0.15 and kmh > 12.0


static func pitch_of(n: int) -> float:
	return 0.5 * pow(2.0, (float(SCALE[n % 5]) + 12.0 * floorf(n / 5.0)) / 12.0)


func _mist(delta: float, p: PlayerRig) -> void:
	var people := c.driver != null or p != null
	cold = clampf(cold + (open * delta / 8.0 if open > 0.1 else -delta / 90.0), 0.0, 1.0)
	# warm breath on cold glass: wind the window up again and it mists over
	var want := 0.0 if open > 0.1 or demist or not people else maxf(0.25, minf(0.92, cold * 1.8))
	if want > mist:
		mist = minf(want, mist + delta * 0.10)
	else:
		mist = maxf(want, mist - delta * (0.02 + 0.07 * open + (0.07 if demist else 0.0)))
	if not is_equal_approx(panes[0].mist, mist):
		panes[0].mist = mist
		panes[1].mist = mist * 0.35      # the driver needs the mirror out there
	if mist < 0.05 and not _was_dry:
		for m in panes:
			m.fade(0.55)                # the grease of the finger stays
	_was_dry = mist < 0.05
	# the finger
	var on: MistPane = null
	if p != null and mist > 0.12 and cup_by != p and p.cab_hover in ["", "mist"] and p.current_target == null and _uses(p):
		var view := p.seat.global_transform * VanMirrors.seat_view(p, p._seat_yaw, p.pitch)
		on = _pane(view)
		if on != null:
			var at := on.hit(view.origin, -view.basis.z)
			_hand_k = minf(1.0, _hand_k + delta / HAND_S)
			_touch = on.global_transform * Transform3D(Basis(), Vector3(at.x, at.y, 0.002))
			if _hand_k < 0.7:            # the finger is not there yet
				at = Vector2.INF
				on = null
			elif at != _last_at or on != _last_pane:
				on.stroke(_last_at if on == _last_pane else at, at)
				if on == _last_pane and at.distance_to(_last_at) > 0.02:
					Sfx.play3d("creak", on.global_position, -26.0, 0.2, 2.6)
			_last_at = at
			_drawn_s += delta
			_show_hand(p)
			_last_pane = on
			return
	_last_pane = null
	_hand_k = maxf(0.0, _hand_k - delta / (HAND_S * 2.0))
	_show_hand(p)


## The passenger's hand and arm, in the colours of who sits there. The arm in the lap is away meanwhile: nobody has three.
func _show_hand(p: PlayerRig) -> void:
	var shown := _hand_k > 0.0 and p != null and not Plant.on("no_hand")
	_draws.visible = shown
	var mine := p.body if shown else null
	if mine != _body:
		for b: PlayerBody in [_body, mine]:
			if b != null and is_instance_valid(b.root):
				(b.root.get_node("ArmR") as Node3D).visible = b != mine
		_body = mine
	if not shown:
		return
	var first := p.index == 0
	_skin.albedo_color = (Color(0.86, 0.67, 0.52) if first else Color(0.62, 0.43, 0.31)).lerp(Color(0.90, 0.10, 0.10), clampf(_sore / 10.0, 0.0, 1.0))
	_coat.albedo_color = Color(0.90, 0.90, 0.91) if first else Color(0.09, 0.09, 0.10)
	_cuff.albedo_color = Color(0.09, 0.09, 0.10) if first else Color(0.52, 0.53, 0.56)
	var eye := VanMirrors.seat_view(p, 0.0, 0.0).origin
	var shoulder := p.seat.global_transform * (eye + Vector3(0.24, -0.34, -0.02))
	var up := c._body_root.global_basis.y
	var at := shoulder.lerp(_touch.origin, smoothstep(0.0, 1.0, _hand_k))
	# the elbow hangs low and out, so the eyes look over the sleeve at the hand
	var side := p.seat.global_basis.x.normalized()
	var elbow := shoulder.lerp(at, 0.55) - up * 0.24 * _hand_k + side * 0.07
	var back := (_touch.basis.z.normalized() * 0.35 + (elbow - at).normalized()).normalized()
	_draws.global_transform = Transform3D(Basis.looking_at(-back, up) * Basis.from_scale(Vector3.ONE * 1.15), at)
	var from := _draws.global_transform * Vector3(0.022, 0, 0.185)
	for k in 2:
		var to := elbow if k == 0 else shoulder
		var long := from.distance_to(to)
		_sleeve[k].visible = long > 0.03
		if long > 0.03:
			_sleeve[k].global_transform = Transform3D(Basis.looking_at(from - to, side) * Basis.from_scale(Vector3(1, 1, long)), from)
		from = to


func _reach(delta: float, p: PlayerRig) -> void:
	_palm.albedo_color = Color(0.72, 0.52, 0.40).lerp(Color(0.90, 0.10, 0.10), clampf(_sore / 10.0, 0.0, 1.0))
	_arm.visible = not hand.is_empty()
	if hand.is_empty():
		return
	if p == null:
		hand = {}
		return
	hand.t += delta
	var k := clampf(float(hand.t) / REACH_S, 0.0, 1.0)
	if hand.back > 0.0:
		hand.back += delta
		k = 1.0 - clampf(float(hand.back) / 0.12, 0.0, 1.0)
		if hand.back > 0.7:             # shakes it before the next try
			hand = {}
			return
	elif hand.t >= REACH_S and not hand.done:
		hand.done = true
		p._do_cab(hand.id)
		c.cab.press(hand.id)
		if hand.id in ["hazard", "horn"]:
			_later.append([2.5, _what_was_that])
	elif hand.done:
		if hand.id == "horn" and _uses(p) and p.cab_hover in ["horn", ""]:
			c.attack.honk_for(0.1)
			hand.t = REACH_S
		elif hand.t > REACH_S + STAY_S:
			hand.back = 0.5
	var to := Vector3(0, 1.4, -2.3)
	for b: Node3D in c.cab.buttons:
		if b.get_meta("cab_id") == hand.id:
			to = c._body_root.to_local(b.global_position) + Vector3(0, 0.03, 0.05)
	var from := Vector3(0.42, 1.62, -1.80)
	var at := from.lerp(to, k)
	_arm.transform = Transform3D(Basis.looking_at(to - from, Vector3.UP), at)


## Somebody beside or behind wonders about the lights or the horn.
func _what_was_that() -> void:
	var best: TrafficCar
	var near := 30.0
	for t: TrafficCar in TrafficCar._all:
		if t.active and t.is_visible_in_tree() and CarBubble.read(t) == "":
			var d := t.global_position.distance_to(c.global_position)
			if d < near:
				near = d
				best = t
	if best != null:
		CarBubble.say(best, ["What was THAT for?", "You lot alright in there?", "Make your mind up!"].pick_random(), 3.0)


# --- tea ------------------------------------------------------------------------------

func _tea_time(delta: float) -> void:
	_spill_say = maxf(0.0, _spill_say - delta)
	if cup_by != null and cup_by.vehicle != c:
		cup_by = null                  # got out: it stands on the dash again
	var p := c.passenger
	var pours := p != null and cup_by == null and p.cab_hover == "flask" and _uses(p)
	var f := _flask.get_meta("cap") as Node3D
	var tip := move_toward(float(_flask.get_meta("tip", 0.0)), 1.0 if pours else 0.0, delta * 3.5)
	_flask.set_meta("tip", tip)
	f.position = (COASTER + Vector3(0.10, 0.20, 0) - _flask.position) * tip
	f.rotation.z = tip * 2.0
	var runs := pours and tip >= 1.0
	_stream.visible = runs
	if runs:
		level += delta * 0.42
		if not p.has_meta("pour_s") or float(p.get_meta("pour_s")) < GameClock.ms():
			p.set_meta("pour_s", GameClock.ms() + 600.0)
			Sfx.play3d("gurgle", _cup.global_position, -14.0, 0.1, 1.8)
	# where the cup is
	_grip.visible = cup_by != null
	_grip.scale.x = -1.0 if cup_by == p else 1.0
	var drinks := cup_by != null and level > 0.0 and _uses(cup_by) and cup_by.cab_hover in ["", "drink"] and not (cup_by == c.driver and _out())
	if cup_by == null:
		_cup.position = COASTER + Vector3(0, 0.04, 0)
	else:
		var s := 1.0 if cup_by == c.driver else -1.0
		var at := cup_by.seat.position + (Vector3(0.03 * s, 0.53, -0.20) if drinks else Vector3(0.17 * s, 0.37, -0.44))
		_cup.position = _cup.position.lerp(at, 1.0 - exp(-12.0 * delta))
	if drinks:
		level = maxf(0.0, level - delta * 0.28)
		if int(level * 5.0) != int((level + delta * 0.28) * 5.0):
			Sfx.play3d("gulp", _cup.global_position, -12.0)
	# it leans out of the bend; over the rim is over the rim
	var lean := _acc / 9.8 * (1.7 if cup_by == null else 1.1)
	_tea.visible = level > 0.02
	_tea.position.y = lerpf(0.034, 0.0365, level)
	_tea.rotation = Vector3(clampf(lean.y, -0.3, 0.3), 0, clampf(lean.x, -0.3, 0.3))
	var over := level - (1.0 - clampf(lean.length() * 0.9 - 0.08, 0.0, 0.8))
	if over > 0.0:
		var gone := minf(over, delta * 1.2 + maxf(0.0, level - 1.0))
		level -= gone
		spilt += gone
		if cup_by == null:
			_drops.append([Vector2(COASTER.x + randf_range(-0.04, 0.04), randf_range(-0.03, 0.03) - 0.1), 3.0])
		elif _spill_say <= 0.0:
			_spill_say = 9.0
			_say(cup_by, SPILLS[randi() % SPILLS.size()])
			_drops.append([Vector2(clampf(_cup.position.x, -0.9, 0.9), -0.2), 2.0])
	for d: Array in _drops.duplicate():
		d[1] -= delta
		var was: Vector2 = d[0]
		d[0] = was + Vector2(-_acc.x, -_acc.y * 0.3) * 0.25 * delta
		dash.stroke(was, d[0], 0.010, clampf(0.25 + float(d[1]) * 0.25, 0.25, 0.9))
		if d[1] <= 0.0 or _drops.size() > 24:
			_drops.erase(d)
	var head: PlayerRig = cup_by if drinks else null
	_steam.emitting = (level > 0.05) or head != null
	_steam.position = _cup.position + Vector3(0, 0.05, 0)


# --- the others on the road --------------------------------------------------------------

## Somebody standing or driving beside a drawing looks at it, breathes on his own window and draws a face back.
func _neighbours(delta: float) -> void:
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = 0.5
		for t: Variant in _near.keys():
			if not is_instance_valid(t):
				_near.erase(t)
		if mist > 0.3 and panes[0].stamps + panes[1].stamps > 25:
			for t: TrafficCar in TrafficCar._all:
				if not t.active or not t.is_visible_in_tree() or _replies.has(t) or not DriverHeads.SEATS.has(t._kind()):
					continue
				if t.global_position.distance_to(c.global_position) < 8.0 and absf(t.speed - c.linear_velocity.length()) < 3.0 \
						and c.to_local(t.to_global(DriverHeads.SEATS[t._kind()][0])).z < -2.0:      # further back the door post hides him
					_near[t] = float(_near.get(t, 0.0)) + 0.5
					if _near[t] >= 2.0:
						_draw_back(t)
	for t: Variant in _replies.keys():
		if not is_instance_valid(t):
			_replies.erase(t)
			continue
		var r: Array = _replies[t]
		r[1] += delta
		var m: MistPane = r[0]
		m.mist = clampf(float(r[1]), 0.0, 0.8) if r[1] < 40.0 else maxf(0.0, m.mist - delta * 0.1)
		var i := int((float(r[1]) - 1.2) * 12.0)
		while m.stamps < mini(i, FACE.size() - 1):
			m.stroke(FACE[m.stamps] * 0.13, (FACE[m.stamps + 1] if (FACE[m.stamps + 1] as Vector2).distance_to(FACE[m.stamps]) < 0.6 else FACE[m.stamps]) * 0.13, 0.010)
		if r[1] > 60.0:
			m.queue_free()
			_replies.erase(t)


static var FACE: Array = _face()

static func _face() -> Array:
	var out: Array = []
	for k in 17:
		out.append(Vector2.from_angle(TAU * k / 16.0))
	out.append_array([Vector2(-0.35, 0.3), Vector2(-0.35, 0.25), Vector2(0.38, 0.3), Vector2(0.38, 0.25), Vector2(-0.5, -0.95)])
	for k in 7:
		out.append(Vector2.from_angle(PI + PI * k / 6.0) * 0.55 + Vector2(0, -0.05))
	out.append_array([Vector2(0.3, -0.5), Vector2(0.28, -0.75), Vector2(0.1, -0.75), Vector2(0.08, -0.55)])      # its tongue
	return out


func _draw_back(t: TrafficCar) -> void:
	var seat: Array = DriverHeads.SEATS[t._kind()]
	var s := signf(t.to_local(c.global_position).x)
	var m := MistPane.make(Vector2(0.46, 0.32))
	m.transform = Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * (maxf(float(seat[2].x), t.half_width) + 0.05),float(seat[0].y) + 0.17, float(seat[0].z)))
	t.add_child(m)
	_replies[t] = [m, 0.0]
	drawn_back += 1


# --- radio --------------------------------------------------------------------------------

func _tune() -> void:
	station = (station + 1) % 3
	if _songs.is_empty() and _task < 0:
		_task = WorkerThreadPool.add_task(func() -> void:
			var s := [_song([0, 4, 7, 4, 5, 9, 12, 9, 7, 11, 14, 11, 12, 7, 4, 0], 0.19, 262.0), _song([0, 3, 7, 10, 8, 7, 3, 2], 0.62, 196.0)]
			_got.call_deferred(s))
	_music.stop()


func _got(s: Array) -> void:
	_songs = s
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1


func _radio() -> void:
	var on := station > 0 and c.battery > 0.02 and not Sfx.muted
	if on and not _songs.is_empty() and not _music.playing:
		_music.stream = _songs[station - 1]
		_music.play()
	elif not on and _music.playing:
		_music.stop()


static func _wav(data: PackedByteArray, rate: int) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = data.size() / 2
	return w


## Oom-pah under a plucked tune, through a small tinny speaker.
static func _song(tune: Array, beat: float, base: float) -> AudioStreamWAV:
	const RATE := 11025
	var per := int(beat * RATE)
	var data := PackedByteArray()
	data.resize(per * tune.size() * 2)
	for n in tune.size():
		var f := base * pow(2.0, float(tune[n]) / 12.0)
		var g := base * 0.5 * pow(2.0, float(tune[n - n % 4]) / 12.0) * (1.0 if n % 2 == 0 else 1.5)
		for k in per:
			var t := float(k) / RATE
			var x := sin(TAU * f * t) * 0.5 + sin(TAU * f * 2.0 * t) * 0.25 + sin(TAU * f * 3.0 * t) * 0.12
			x = x * exp(-t * 4.0) + sin(TAU * g * t) * exp(-t * 7.0) * 0.5
			data.encode_s16((n * per + k) * 2, int(clampf(x * minf(1.0, t * 200.0) * 0.7, -1.0, 1.0) * 26000.0))
	return _wav(data, RATE)


## Wind over a gap: nearly a pure 880 Hz with some breath in it.
static func _tone() -> AudioStreamWAV:
	const RATE := 22050
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var data := PackedByteArray()
	data.resize(RATE * 2)
	var lp := 0.0
	for k in RATE:
		var t := float(k) / RATE
		lp = lerpf(lp, rng.randf_range(-1, 1), 0.3)
		var x := sin(TAU * 880.0 * t) * (0.55 + 0.08 * sin(TAU * 5.0 * t)) + sin(TAU * 1760.0 * t) * 0.07 + lp * 0.12
		data.encode_s16(k * 2, int(clampf(x * 0.7, -1.0, 1.0) * 30000.0))
	return _wav(data, RATE)


# --- saved: the stain and the drawing are still there tomorrow ------------------------------

func to_dict() -> Dictionary:
	return {"screen": panes[0].to_text(), "side": panes[1].to_text(), "dash": dash.to_text(), "level": level}


func restore(d: Dictionary) -> void:
	panes[0].from_text(String(d.get("screen", "")))
	panes[1].from_text(String(d.get("side", "")))
	dash.from_text(String(d.get("dash", "")))
	level = float(d.get("level", 0.0))
	cup_by = null
	_drops.clear()
