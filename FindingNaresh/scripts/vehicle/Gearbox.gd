class_name Gearbox
extends Node3D
## Bessi's gear lever (List 6 no. 14). In automatic (its own AUTO button, never a place of the
## lever: the user, List 8) the lever rests in neutral and does nothing at all to the driving.
## In manual the lever is moved through its gate by a hand (mouse, right stick) or by the shortcuts; what counts is
## where the lever is, not which key was pressed. Camper.drive_forces asks drive() for the pull and `drag`.
## One model for everybody (the user, List 15: "as physical and real as possible"): the engine turns on its own
## (`_spin`), its torque goes through the clutch and the gear to the wheels, and the wheels turn it back. Only who works
## the clutch differs: a racing wheel's pedal (0 or more), or by itself (-1) like a decent driver: he slips it to pull
## away in first and reverse, dips it before standing still without gas, and does not save anybody from a wrong gear.

const R := -1
const N := 0
## The gate: x across (left, middle, right), y forward.
const GATE := {1: Vector2(-1, 1), 2: Vector2(-1, -1), 3: Vector2(0, 1), 4: Vector2(0, -1), R: Vector2(1, -1), N: Vector2.ZERO}
const NAMES := {1: "1st", 2: "2nd", 3: "3rd", 4: "4th", R: "reverse", N: "neutral"}

const TOP := {R: 4.5, 1: 5.6, 2: 10.0, 3: 15.0, 4: 22.0}              ## m/s at the red line
## The engine's best torque at the red line's speed, N x m/s on each of the two driven wheels: a gear pulls with
## POWER / TOP, so what it gains in pull it loses in speed. The steps between the gears (3.9, 2.2, 1.5, 1) are close to a
## 1969 Bedford CF's (5.14, 2.26, 1.27, 1) and a VW bus's (4.6, 2.5, 1.5, 1). The engine is about twice a real one's
## 50-70 hp: the van's drag in the game is higher too, and it must still reach today's speeds.
const POWER := 64000.0
const GRIP := 8000.0               ## N: more than this a driven wheel never gets (first gear)
## revs -> torque, 1 = best: next to nothing near idle, flat in the middle, gone just past the red line
const TORQUE: Array[Vector2] = [Vector2(0.06, 0.0), Vector2(0.14, 0.10), Vector2(0.20, 0.25), Vector2(0.30, 0.65),
	Vector2(0.45, 1.0), Vector2(0.75, 1.0), Vector2(1.0, 0.88), Vector2(1.06, 0.0)]
const IDLE := 0.14
const LUG := 0.17                  ## revs below which it labours in 2nd and up with the foot down
const DYING := 0.115               ## ... and below which it is about to die in any gear
const LUG_STALL := {R: 0.9, 1: 0.9, 2: 0.8, 3: 0.4, 4: 0.3}           ## s of that until it does
const LUG_SLOW := 0.35             ## between the two it takes this much longer
const DIP := 0.17                  ## no gas and slower than this: the driver dips the clutch
const TAKES := Vector2(0.20, 0.35) ## s he lets it in: rolling, from standing
const SLIPS := Vector2(0.20, 0.45) ## revs between which he lets it bite, pulling away in first
const SLIPS_2 := Vector2(0.30, 0.60)    ## ... and in second, when it goes in from standing with the engine already revved up
const DEAD_HOLDS := 130.0          ## a dead engine in gear against rolling the other way: impulse on each wheel x the gear's top
const SYNCHRO := 1.35              ## a gear that would turn the engine faster than this does not go in
const CLUTCH := 0.14               ## s after the lever is home until it pulls again
const LEVER_SPEED := 14.0          ## gate units a second when a shortcut moves it
const HAND := 1.8                  ## gate units per radian of mouse at gear sensitivity 1: a step is about 250 px
const SLOT := 0.45                 ## this far forward or back it is in a slot: no more sideways
const LEFT := -0.4                 ## across: left of this is the 1-2 slot, right of RIGHT is reverse
const RIGHT := 0.7
const NO_REVERSE := 2.5            ## m/s forward: a hand cannot reach the reverse slot at all
const DEAD_S := 0.6               ## s of W in neutral until the driver wonders about it
const ROLLS_ON := 0.8              ## m/s forward: too fast for reverse
# the clutch pedal
const BITE := Vector2(0.25, 0.75)  ## pedal: all of it holds .. none of it
const SLIP_GAIN := 30.0            ## how hard the clutch pulls engine and wheels together
const CLUTCH_MAX := 1.2            ## the most it passes on, 1 = the engine's best
const ENGINE_LIGHT := 2.5          ## how quickly the engine's revs follow
const IDLE_HELP := 0.4             ## what it gives by itself to keep ticking over
const SPIN_LOW := 0.07             ## the last jerky turns before it dies
const SPIN_MAX := 1.6
const MATCHED := 0.06              ## revs this close: the gear goes in without the clutch
const EASE := 0.4                  ## s for the pedal to take over from the clutch that works by itself
const BITES := 0.15                ## from here the clutch moves the van

var manual := false
var gear := N                      ## R, N, 1..4: the gear that is in
var _revved := false               ## second is being slipped in from standing
var drag := 0.0                    ## engine braking this tick
var rev := 0.0                     ## 0 stopped, IDLE, 1 red line, above = screaming
var lever := Vector2.ZERO          ## where it stands in the gate
var hand_by: PlayerRig = null
var grinds := 0
var stalls := 0

var _c: Camper
var _want := N                     ## where a shortcut (or the stick) is moving it; NONE = the hand has it
const NONE := 99
var _cut := 0.0
var _rev_want := 0.0
var _lug_t := 0.0                  ## s it has been labouring
var _bite := 0.0                   ## how far the driver has let the clutch in, when it works by itself
var _jolted := true                ## the jerk of this gear change has been felt
var labour := 0.0                  ## 0..1 how hard it struggles: the knocking and the shake
var _kick_t := 0.0                 ## thrown out of reverse: nobody's hand counts for a moment
var _still_t := 0.0
var _grip := ""                    ## the action that keeps the hand on
var _rb_used := true
var _asked := false
var _flow := Vector2.ZERO          ## which way the hand has been going lately
var _aimed := false                ## it was moved sideways on purpose: it waits in front of that slot
var _seen := Vector2.ZERO          ## the lever as drawn: smooth, and never across the plate between two slots
var _held_t := 0.0
var _dead_t := 0.0                 ## s of W with nothing happening
var _dumped := false               ## the pedal was let go at once, no gas, van standing: the idle jet can't save it
var _clutch := -1.0                ## the pedal this tick, -1 = works by itself
var _spin := 0.0                   ## the engine's own revs with a clutch pedal (NetCoop reads and writes it)
var _spun := 0.0                   ## how much the driven wheels spin on soft ground (GroundGrip.spin, smoothed)
var _ease_t := 0.0
var _ask_clutch := -1.0            ## the pedal when the gear was asked for: the lever needs a moment to get there
var _gate_was := WheelInput.NO_GATE     ## the wheel's gear lever as last followed
var _gate_by: PlayerRig = null
var _shook := 0.0
var _shake_at := 0.0
var _pivot: Node3D
var _grind: AudioStreamPlayer3D


static func on_pad(dev: InputDevice) -> bool:
	return dev != null and dev.kind == InputDevice.Kind.PAD and not (dev is RemoteInput and (dev as RemoteInput).shown_kind == InputDevice.Kind.KBM)


# --- construction ----------------------------------------------------------------

func setup(c: Camper) -> void:
	_c = c
	name = "Gearbox"
	var cab := c.cab
	var black := ToonMat.make(Color(0.045, 0.045, 0.05), 0.0)
	var grey := ToonMat.make(Color(0.24, 0.24, 0.26), 0.006)
	var white := ToonMat.make(Color(0.93, 0.93, 0.91), 0.0)
	var steel := ToonMat.make(Color(0.62, 0.64, 0.67), 0.004, 0.4)
	# the tower between the seats, its top a white plate with the gate cut in
	var t := Node3D.new()
	t.name = "Tower"
	t.position = Vector3(-0.12, 1.15, -2.08)      # back far enough that the knob never hides the switches
	add_child(t)
	t.add_child(Build.box(Vector3(0.23, 0.37, 0.33), grey, Vector3(0, -0.186, 0.055), Vector3.ZERO, "Box"))
	t.add_child(Build.box(Vector3(0.20, 0.006, 0.19), white, Vector3(0, 0.002, 0), Vector3.ZERO, "Plate"))
	var sx := 0.16 * tan(0.24)
	var sz := 0.16 * tan(0.28)
	t.add_child(Build.box(Vector3(sx * 2.0 + 0.012, 0.004, 0.012), black, Vector3(0, 0.0045, 0), Vector3.ZERO, "Slot"))
	for g: int in [1, 2, 3, 4, R]:
		var at: Vector2 = GATE[g]
		if at.y > 0.0:
			t.add_child(Build.box(Vector3(0.012, 0.0036, sz * 2.0 + 0.012), black, Vector3(at.x * sx, 0.0045, 0), Vector3.ZERO, "Slot"))
		elif g == R:
			t.add_child(Build.box(Vector3(0.012, 0.0036, sz + 0.006), black, Vector3(at.x * sx, 0.0045, sz * 0.5), Vector3.ZERO, "Slot"))
		cab.call("_text", t, _short(g), Vector3(at.x * (sx + 0.022), 0.006, -at.y * (sz + 0.024)), 0.034, Color(0.05, 0.05, 0.05))
		(t.get_child(-1) as Label3D).rotation_degrees.x = -90.0
	_pivot = Node3D.new()
	_pivot.name = "Lever"
	_pivot.position = Vector3(0, -0.16, 0)
	t.add_child(_pivot)
	_pivot.add_child(Build.cyl(0.0075, 0.28, steel, Vector3(0, 0.15, 0), Vector3.ZERO, 10, "Rod"))
	# the knob, white so it stands out in the dark cab, the pattern on its top
	var h: Node3D = cab.call("_holder", _pivot, "gear", "", Vector3(0, 0.305, 0))
	cab.call("_cap", h)
	var m: StandardMaterial3D = cab.call("_mat", Color(0.93, 0.93, 0.91))
	h.set_meta("mat", m)
	h.add_child(Build.sphere(0.036, m, Vector3(0, -0.012, 0), Vector3(1, 0.9, 1), "Ball"))
	h.add_child(Build.cyl(0.034, 0.012, m, Vector3(0, 0.016, 0), Vector3.ZERO, 20, "Top"))
	h.add_child(Build.box(Vector3(0.032, 0.001, 0.0028), black, Vector3(0, 0.0226, 0), Vector3.ZERO, "Pattern"))
	for x: float in [-1.0, 0.0, 1.0]:
		var half := x > 0.0          # reverse only: nothing in front of it
		h.add_child(Build.box(Vector3(0.0028, 0.0012, 0.011 if half else 0.022), black, Vector3(x * 0.015, 0.0226, 0.0055 if half else 0.0), Vector3.ZERO, "Pattern"))
	for g: int in [1, 2, 3, 4, R]:
		var at: Vector2 = GATE[g]
		cab.call("_text", h, _short(g), Vector3(at.x * 0.015, 0.0232, -at.y * 0.019), 0.014, Color(0.05, 0.05, 0.05))
		(h.get_child(-1) as Label3D).rotation_degrees.x = -90.0
	# automatic and back, the only way: a button behind the lever, its strip lit in automatic
	var flat := Node3D.new()
	flat.position = Vector3(0, 0.0, 0.158)
	flat.rotation_degrees.x = -90.0
	t.add_child(flat)
	cab.call("_button", flat, "gear_mode", "AUTO", "", Vector3.ZERO, Color(0.045, 0.045, 0.05))
	# looked at, it lights red: in white its name was washed out
	((cab.get("buttons") as Array).back().get_meta("mat") as StandardMaterial3D).emission = Color(0.86, 0.10, 0.10)
	# the rev counter, a pod on the dash left of the dials
	var pod := Node3D.new()
	pod.name = "RevCounter"
	pod.position = Vector3(-0.945, 1.672, -2.45)
	pod.rotation_degrees = Vector3(-24, 16, 0)
	add_child(pod)
	pod.add_child(Build.cyl(0.074, 0.05, grey, Vector3(0, 0, -0.03), Vector3(90, 0, 0), 24, "Pod"))
	var d: Node3D = cab.call("_dial", pod, "revs", Vector3.ZERO, 0.068)
	for i in 7:
		var a := _rev_angle(i / 6.0)
		cab.call("_tick", d, a, 0.068, 0.012, Color(0.86, 0.10, 0.10) if i == 6 else Color(0.93, 0.93, 0.91))
		cab.call("_text", d, str(i), cab.call("_on_dial", a, 0.043, 0.006), 0.017)
	cab.call("_text", d, "REVS", Vector3(0, -0.036, 0.006), 0.012)
	_grind = AudioStreamPlayer3D.new()
	_grind.name = "Grind"
	_grind.stream = _grind_sound()
	_grind.position = Vector3(0, 0.9, -2.1)
	_grind.unit_size = 4.0
	_grind.max_distance = 40.0
	add_child(_grind)


func _short(g: int) -> String:
	return "R" if g == R else str(g)


func _rev_angle(r: float) -> float:
	return remap(clampf(r, 0.0, 1.15), 0.0, 1.0, 125.0, -115.0)


## Teeth that don't meet: a rattle of short hard bursts, made here.
func _grind_sound() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.55)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 14
	var lp := 0.0
	for i in n:
		var t := float(i) / rate
		var tooth := exp(-fmod(t * 92.0, 1.0) * 5.0)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.45)
		var v := (lp * 1.1 + sin(TAU * 610.0 * t) * 0.25 + sin(TAU * 1130.0 * t) * 0.18) * tooth
		v *= minf(t * 60.0, 1.0) * minf((0.55 - t) * 9.0, 1.0)
		data.encode_s16(i * 2, int(clampf(v, -0.95, 0.95) * 30000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


# --- automatic or manual -----------------------------------------------------------

func _settings() -> GameSettings:
	var boot := get_tree().current_scene if is_inside_tree() else null
	return boot.get("settings") as GameSettings if boot != null else null


func set_manual(on: bool, keep := true) -> void:
	if on == manual or (keep and not on and hand_by != null):      # never while a hand is moving the lever
		return
	manual = on
	hand_by = null
	_lug_t = 0.0
	labour = 0.0
	_bite = 0.0
	drag = 0.0
	_spin = 0.0
	_clutch = -1.0
	_gate_was = WheelInput.NO_GATE
	if on:
		_want = _fitting(_forward())
		_ask_clutch = 1.0             # switched over while rolling: this one goes in, whatever the pedal does
		if _want != N:
			_spin = clampf(_forward() / float(TOP[_want]), IDLE, 1.0)
	else:
		_want = N
		gear = N
		_c._audio.manual_rev = -1.0
	var s := _settings()
	if keep and s != null:
		s.manual_gears = on
		s.save()


## The gear for this speed: switched over while rolling, it goes on pulling.
func _fitting(v: float) -> int:
	if v < 1.0:
		return N
	for g: int in [1, 2, 3]:
		if v < float(TOP[g]) * 0.8:
			return g
	return 4


func _forward() -> float:
	return -_c.global_transform.basis.z.dot(_c.linear_velocity)


func label(id: String) -> String:
	if id == "gear_mode" or not manual:
		return "Switch to automatic gears" if manual else "Switch to manual gears"
	return "Hold and move the gear lever  (%s)" % NAMES[gear]


# --- hands and shortcuts --------------------------------------------------------------

## On a pad LB / RB also swap seats and open the journal. In manual they are the driver's gears, unless the van
## is parked (engine off and handbrake on).
func owns_bumpers(p: PlayerRig) -> bool:
	return manual and p != null and p == _c.driver and on_pad(p.dev) and (_c.engine_on or not _c.parking_brake)


## Once a physics tick for each seated player. `clicked`: they just pressed what they look at.
func controls(p: PlayerRig, clicked: bool) -> void:
	var dev := p.dev
	var pulled := (dev as RemoteInput).lever_step() if dev is RemoteInput else Vector2.ZERO
	# the wheel's paddles have no other job: with the map or phone up too, and never LB / RB
	if manual and p == _c.driver:
		if dev.rim_pressed("gear_up"):
			shift(1)
		if dev.rim_pressed("gear_down"):
			shift(-1)
	if p.map_open or p.phone_open or p.journal_open:
		if hand_by == p:
			hand_by = null
		return
	if clicked and p.cab_hover == "gear":
		if not manual:
			set_manual(true)
		_take(p, "interact")
	if manual and p == _c.driver:
		_shortcuts(p, dev)
	if hand_by == p and _grip == "gear_hand" and p != _c.driver:
		hand_by = null
	if hand_by != p:
		return
	var on := dev.held(_grip) or (_grip == "interact" and not on_pad(dev) and dev.held("map_place"))
	if not on:
		hand_by = null
		return
	_pull(pulled)
	if dev.kind == InputDevice.Kind.PAD:
		var v := _stick(p)
		if v.length() > 0.6 and _kick_t <= 0.0:
			var x := 0.0 if absf(v.x) < 0.38 else signf(v.x)
			var y := 0.0 if absf(v.y) < 0.35 else signf(v.y)
			for g: int in GATE:
				if y != 0.0 and GATE[g] == Vector2(x, y):
					_ask(g)
			if y == 0.0 and x == 0.0:
				_ask(N)


## The hand comes off, whatever is held (Boot: the window lost the focus, the pause page closed).
func let_go() -> void:
	hand_by = null
	_rb_used = true


func _take(p: PlayerRig, grip: String) -> void:
	hand_by = p
	_grip = grip
	_still_t = 0.0
	_flow = Vector2.ZERO
	_aimed = false


func _shortcuts(p: PlayerRig, dev: InputDevice) -> void:
	if on_pad(dev):
		if not owns_bumpers(p):
			_rb_used = true
			return
		# RB: a tap is a gear up; held with the right stick it is the hand on the lever
		if dev.just_pressed("gear_hand"):
			_rb_used = false
		if dev.held("gear_hand"):
			if hand_by == null and _stick(p).length() > 0.5:
				_rb_used = true
				_take(p, "gear_hand")
		elif not _rb_used:
			_rb_used = true
			shift(1)
	else:
		_rb_used = true              # RB may have been down when the pad was swapped for a keyboard
		if hand_by != p and dev.held("gear_hand"):       # held, not pressed: it may be down already on getting in
			_take(p, "gear_hand")
	if dev.just_pressed("gear_up") and not dev.rim_pressed("gear_up"):
		shift(1)
	if dev.just_pressed("gear_down") and not dev.rim_pressed("gear_down"):
		shift(-1)
	for g: int in [1, 2, 3, 4]:
		if dev.just_pressed("gear_%d" % g):
			_ask(g)
	if dev.just_pressed("gear_n"):
		_ask(N)
	if dev.just_pressed("gear_r") and _c.global_basis.y.y > 0.5:     # tipped over, R rights the van
		_ask(R)


## One gear up or down: R, N, 1, 2, 3, 4.
func shift(dir: int) -> void:
	var from := gear if _want == NONE else _want
	_ask(clampi(from + dir, R, 4))


func _ask(g: int) -> void:
	if g != _want:
		_ask_clutch = _clutch
	_want = g


## The racing wheel's gear lever: followed when it moves, and once when its player takes the wheel or manual comes on.
## Not every tick: after a grind it must be moved again.
func _follow_gate() -> void:
	var p := _c.driver
	if p != _gate_by:
		_gate_by = p
		_gate_was = WheelInput.NO_GATE
	var g: int = p.dev.gate() if manual and p != null and p.dev != null else WheelInput.NO_GATE
	if g == WheelInput.NO_GATE or g == _gate_was:      # paused or alt-tabbed there is none for a while: no move
		return
	var first := _gate_was == WheelInput.NO_GATE
	_gate_was = g
	hand_by = null
	_ask(g)
	var then := p.dev.gate_clutch()   # the pedal as the lever moved, when it is known
	if then >= 0.0:
		_ask_clutch = then
	if first and absf(_forward()) > 1.0:
		_ask_clutch = 1.0             # taken over while rolling: the gear it stands in goes in


func _stick(p: PlayerRig) -> Vector2:
	if p.dev.kind != InputDevice.Kind.PAD or p.dev.pad < 0:
		return Vector2.ZERO
	var v := Vector2(Input.get_joy_axis(p.dev.pad, JOY_AXIS_RIGHT_X), -Input.get_joy_axis(p.dev.pad, JOY_AXIS_RIGHT_Y))
	if p.seat_role == "passenger":       # X is held with the same thumb: the left stick is free over there
		var l := Vector2(Input.get_joy_axis(p.dev.pad, JOY_AXIS_LEFT_X), -Input.get_joy_axis(p.dev.pad, JOY_AXIS_LEFT_Y))
		if l.length() > v.length():
			v = l
	return v


## PlayerRig's look, every drawn frame: with the hand on the lever the mouse moves that and the view stays.
func takes_look(p: PlayerRig, d: Vector2) -> bool:
	if hand_by != p:
		return p == _c.driver and not _rb_used
	if p.dev.kind == InputDevice.Kind.KBM and d.length() > 0.0005:
		_pull(hand_step(p.dev, d))
	return true


## A look of the mouse as a move of the lever.
func hand_step(dev: InputDevice, d: Vector2) -> Vector2:
	# its own setting: a fast look must not make a jumpy lever
	var s := _settings()
	var k := HAND * (s.gear_sens if s != null else 1.0) / maxf(dev.look_sensitivity, 0.01)
	return Vector2(d.x, d.y if dev.invert_y else -d.y) * k


func _pull(by: Vector2) -> void:
	if by == Vector2.ZERO or _kick_t > 0.0:
		return
	_still_t = 0.0
	_want = NONE
	push(by)


## The hand pushes the lever, sloppily: in a slot only forward and back count, in neutral the way it mostly goes.
func push(by: Vector2) -> void:
	var n := maxi(1, ceili(by.length() / 0.08))
	for _i in n:
		_push_step(by / n)


func _push_step(s: Vector2) -> void:
	_flow = _flow * 0.85 + s
	if absf(lever.y) >= SLOT:
		lever.x = _slot(lever.x)
		lever.y = clampf(lever.y + s.y, -1.0, 1.0)
		_aimed = false
		return
	var ax := absf(_flow.x)
	var ay := absf(_flow.y)
	if ax > ay:
		# across: the slant hardly counts, and it settles on the neutral line
		lever.x = clampf(lever.x + s.x, -1.0, 1.0)
		lever.y = move_toward(lever.y + s.y * maxf(ay / ax, 0.2), 0.0, absf(s.x) * 0.3)
		_aimed = _aimed or ax > 0.15
	else:
		# into a slot: a slant may carry it to the next one, but never into reverse
		var x := lever.x + s.x * smoothstep(0.3, 0.75, ax / maxf(ay, 0.0001))
		lever.x = clampf(x, -1.0, maxf(lever.x, RIGHT))
		lever.y += s.y
	if absf(lever.y) >= SLOT:
		lever.x = _slot(lever.x)
		if lever.x > 0.5 and (lever.y > 0.0 or _forward() > NO_REVERSE):
			lever.x = 0.0            # nothing in front of reverse, and no reverse at speed: the nearest gear


## Which slot it falls into.
func _slot(x: float) -> float:
	return -1.0 if x < LEFT else (1.0 if x > RIGHT else 0.0)


# --- every tick -----------------------------------------------------------------------

func tick(delta: float) -> void:
	if not _asked:
		_asked = true
		var s := _settings()
		if s != null and s.manual_gears:
			set_manual(true, false)
	# (a hand by the driver's own button goes with the seat: seats swapped with it held)
	if hand_by != null and (hand_by.seat == null or hand_by.vehicle != _c or (_grip == "gear_hand" and hand_by != _c.driver)):
		hand_by = null
	_kick_t = maxf(0.0, _kick_t - delta)
	_follow_gate()
	_travel(delta)
	_read_gate()
	if manual and _c.engine_on:
		_c.rpm_norm = clampf(rev, 0.0, 1.0)
	display(delta)


func _travel(delta: float) -> void:
	if _want != NONE:
		var goal: Vector2 = GATE[_want]
		var step := LEVER_SPEED * delta
		if absf(lever.x - goal.x) > 0.01:
			if absf(lever.y) > 0.01:
				lever.y = move_toward(lever.y, 0.0, step)
			else:
				lever.x = move_toward(lever.x, goal.x, step)
		else:
			lever.y = move_toward(lever.y, goal.y, step)
		return
	# the hand rests or let go: it drops into the slot, or springs back to the middle of neutral
	_still_t += delta
	if _still_t > 0.10 or hand_by == null:
		if absf(lever.y) >= SLOT:
			lever.y = move_toward(lever.y, signf(lever.y), 8.0 * delta)
		else:
			lever.y = move_toward(lever.y, 0.0, 8.0 * delta)
			# moved across by hand it waits at the nearest slot; just out of a gear, or let go, it springs to the middle
			if hand_by != null and _aimed:
				lever.x = move_toward(lever.x, _slot(lever.x), 8.0 * delta)
			elif hand_by == null or _still_t > 0.45:
				lever.x = move_toward(lever.x, 0.0, 8.0 * delta)


## The gear is where the lever is.
func _read_gate() -> void:
	var at := N
	if absf(lever.y) >= 0.6:
		for g: int in GATE:
			if g != N and GATE[g] == Vector2(_slot(lever.x), signf(lever.y)):
				at = g
	if not manual or at == gear:
		return
	if _clutch >= 0.0 and _kick_t > 0.0 and at != N:
		return          # still on its way out
	if (at == R and _forward() > ROLLS_ON) or not _clutch_lets(at) or (at > N and _forward() / float(TOP[at]) > SYNCHRO):
		# the teeth don't meet: a grind, and it throws the lever back out
		grinds += 1
		_kick_t = 0.45
		_want = N
		gear = N
		if not Sfx.muted:
			_grind.play()
		return
	gear = at
	_cut = CLUTCH
	_lug_t = 0.0
	_jolted = false
	if at != N:
		if _c.driver != null:
			_c.driver.thought_t = 0.0
		Sfx.play3d("latch", _pivot.global_position, -12.0)


## With a clutch pedal: a gear goes in with the pedal down, the engine off or the revs just right. Out always.
func _clutch_lets(g: int) -> bool:
	if g == N or _clutch < 0.0 or not _c.engine_on:
		return true
	if maxf(_clutch, _ask_clutch if _want != NONE else -1.0) >= 0.5:
		return true
	return absf(_spin - _forward() * (-1.0 if g == R else 1.0) / float(TOP[g])) < MATCHED


## How much of the clutch holds, 0..1.
func _holds() -> float:
	return 1.0 if _clutch < 0.0 else 1.0 - smoothstep(BITE.x, BITE.y, _clutch)


## The clutch moves the van (always, when it works by itself): the handbrake may let go. Second slipped in from standing: once it bites.
func bites() -> bool:
	return _holds() >= BITES and not (gear == 2 and _clutch < 0.0 and _bite < 0.5 and _spin > SLIPS_2.y)


## The pull at each driven wheel, N forward. Sets `drag`. Called from Camper.drive_forces (also by the online joiner's
## prediction, where nothing else here runs: it changes only this box's own numbers, and the host says when it dies).
func drive(delta: float, throttle: float, fwd: float, clutch := -1.0) -> float:
	drag = 0.0
	labour = 0.0
	var was := _clutch
	_clutch = clutch
	_cut = maxf(0.0, _cut - delta)
	if not _c.engine_on or _c.fuel <= 0.0:
		_rev_want = 0.0
		_lug_t = 0.0
		_spin = 0.0
		_bite = 0.0
		_revved = false
		# a dead engine in gear holds the van on a hill, the lower the gear the harder; forward it still coasts as before
		if gear != N and fwd * (-1.0 if gear == R else 1.0) < 0.05 and not Plant.on("dead_rolls"):
			drag = DEAD_HOLDS / float(TOP[gear]) * _holds()
		return 0.0
	if _spin <= 0.0:
		_spin = IDLE                  # just started
	# a van that starts in neutral only howls at W (the user, 2026-12-24): the lever stays theirs, the driver wonders
	_wonder(delta, gear == N and throttle > 0.5 and hand_by == null and clutch < 0.5)
	var way := -1.0 if gear == R else 1.0
	var r := 0.0 if gear == N else fwd * way / float(TOP[gear])
	# the pedal comes in while driving (it counts from its first press): from the one to the other without a jolt
	_ease_t = 0.0 if clutch < 0.0 else EASE if was < 0.0 else maxf(0.0, _ease_t - delta)
	# second put in from standing with the foot down and the revs up: he keeps them and slips it. From idle it still dies.
	if gear != 2 or throttle < 0.1 or r > 0.32:
		_revved = false
	elif _cut > 0.0 and throttle > 0.5 and r < DIP and _spin > SLIPS_2.y and not Plant.on("second_dumps"):
		_revved = true
	var foot := throttle
	var e := 0.0
	if clutch < 0.0 or _ease_t > 0.0:
		e = _driver_clutch(delta, throttle, r)
		if gear != N and not _revved and _bite < 1.0 and (_cut > 0.0 or (gear > 1 and r < DIP)):
			foot = 0.0                # changing gear he lifts, and he does not rev it up for a start in second
	if clutch < 0.0 or clutch > 0.6 or throttle > 0.1 or r > DIP or gear == N:
		_dumped = false
	elif was - clutch > 2.5 * delta and _ease_t <= 0.0:
		_dumped = true
	if clutch >= 0.0:
		foot = lerpf(throttle, foot, _ease_t / EASE)
		e = lerpf(_holds(), e, _ease_t / EASE)
	if gear == N:
		e = 0.0
	return _turn_engine(delta, foot, r, e) * way


## The clutch by itself, 0..1: what a decent driver's left foot does.
func _driver_clutch(delta: float, throttle: float, r: float) -> float:
	if gear == N or _cut > 0.0:
		_bite = 0.0
		if gear != N and r > IDLE:
			# he gives the engine the revs the new gear needs; more than the red line it hasn't got
			_spin = move_toward(_spin, r if r <= 1.0 else 0.7, 4.0 * delta)
		return 0.0
	if throttle < 0.01 and r < DIP:
		_bite = 0.0
		return 0.0
	_bite = minf(1.0, _bite + delta / (TAKES.x if r > DIP else TAKES.y))
	if gear > 1 and not _revved:
		return _bite
	var s := SLIPS_2 if _revved else SLIPS
	return _bite * maxf(clampf((_spin - s.x) / (s.y - s.x), 0.0, 1.0), smoothstep(DIP, 0.32, r))


func _wonder(delta: float, dead: bool) -> void:
	_dead_t = _dead_t + delta if dead else 0.0
	if _dead_t > DEAD_S and _c.driver != null and _c.can_process():
		var p := _c.driver
		p.think("Hm... maybe it's in neutral?", 2.0, p.dev.glyph("gear_hand") if on_pad(p.dev) else "1", func() -> bool: return gear == N and _c.engine_on and _c.driver == p)


## Engine and wheels each have their revs (`_spin`, `r`), the clutch (`e`, 0..1) drags them together. What it passes on
## pulls the van, or, the other way, holds it back.
func _turn_engine(delta: float, foot: float, r: float, e: float) -> float:
	# wheels spinning in mud or snow turn faster than the van goes: the engine lives on while it is stuck
	_spun = lerpf(_spun, _c.grip.spin if gear != N else 0.0, 1.0 - exp(-12.0 * delta))
	var turning := maxf(r, lerpf(r, IDLE + 0.3 * foot, _spun))
	if not _jolted and e > 0.5:
		_jolted = true
		if turning - _spin > 0.2 and _c.can_process():       # far too early down: the whole van jerks
			Sfx.play3d("hit_soft", _c.global_transform * Vector3(0, 0.6, -1.0), -4.0)
	var pull := 0.0
	var dt := delta / 4.0
	for _i in 4:
		var passed := clampf((_spin - turning) * SLIP_GAIN, -1.0, 1.0) * e * CLUTCH_MAX
		var rubs := 0.08 + 0.2 * _spin * _spin
		var given := foot * (_torque(_spin) + rubs)
		# the idle jet keeps it ticking over, with the foot off
		given += clampf((IDLE + 0.02 - _spin) * 6.0, 0.0, IDLE_HELP) * clampf((_spin - 0.035) / (IDLE - 0.035), 0.0, 1.0) * (0.0 if _dumped and e > 0.3 else 1.0 - foot)
		rubs += maxf(_spin - 1.0, 0.0) * 0.8
		_spin = clampf(_spin + (given - rubs - passed) * dt * ENGINE_LIGHT, SPIN_LOW, SPIN_MAX)
		pull += passed * 0.25
	var strains := e > 0.4 and gear != N
	if strains and _spin < DYING:
		_lug_t += delta
	elif strains and _spin < LUG and gear > 1 and foot > 0.3:
		_lug_t += delta * LUG_SLOW
	else:
		_lug_t = maxf(0.0, _lug_t - delta * 2.0)
	if strains and (gear > 1 or _lug_t > 0.0):
		labour = clampf((0.30 - _spin) / 0.14, 0.0, 1.0) * maxf(foot, 1.0 if _spin < DYING else 0.0)
	_rev_want = _spin
	if _spin <= SPIN_LOW + 0.001 and strains:
		# hardly turning: it bucks, one weak stroke at a time
		var stroke := sin(_lug_t * 45.0)
		pull = minf(pull, 0.25 * maxf(stroke, 0.0))
		_rev_want += 0.03 * stroke
	if gear == N:
		return 0.0
	if _lug_t > float(LUG_STALL[gear]):
		_lug_t = float(LUG_STALL[gear])
		if _c.can_process() and _ease_t <= 0.0:
			_rev_want = 0.0
			_spin = 0.0
			labour = 0.0
			_stall()
			_stall_thought()
		return 0.0
	var n := pull * POWER / float(TOP[gear])
	if n < 0.0:
		drag = minf(-n * 2.0, GRIP) / 4.0 * delta      # as Camper.brake wants it: an impulse on each of the four wheels
		return 0.0
	return minf(n, GRIP)


func _torque(r: float) -> float:
	for i in range(1, TORQUE.size()):
		if r < TORQUE[i].x:
			return remap(maxf(r, TORQUE[0].x), TORQUE[i - 1].x, TORQUE[i].x, TORQUE[i - 1].y, TORQUE[i].y)
	return 0.0


## The driver knows why it died, the first time and now and then after.
func _stall_thought() -> void:
	var p := _c.driver
	if p == null:
		return
	var still := func() -> bool: return not _c.engine_on and _c.driver == p
	if _clutch >= 0.0:
		p.think("Oh... I think I stalled it. Clutch down, and try again.", 2.5, p.dev.glyph("ignition"), still)
	elif gear > 1 and stalls % 3 == 1:
		p.think("Too slow for %s. Maybe back to first." % {2: "second", 3: "third", 4: "fourth"}[gear], 3.0, p.dev.glyph("ignition"), still)


func _stall() -> void:
	stalls += 1
	_lug_t = 0.0
	_c.engine_on = false
	Sfx.play3d("hit_metal_heavy", _c.global_transform * Vector3(0, 0.6, -3.0), -9.0)
	Sfx.play3d("hit_soft", _c.global_transform * Vector3(0, 0.6, -3.0), -3.0)


## The online joiner's van: what the host says.
func net_set(on: bool, g: int) -> void:
	manual = on
	if gear != g:
		gear = g
		_cut = CLUTCH
	lever = lever.move_toward(GATE[g] if on else Vector2.ZERO, 0.12)


## The lever, the rev counter and the engine's voice.
func display(delta: float) -> void:
	if manual:
		rev = lerpf(rev, _rev_want if _c.engine_on else 0.0, 1.0 - exp(-11.0 * delta))
		_c._audio.manual_rev = rev
	else:
		rev = lerpf(rev, _c._audio._gear_rpm() if _c.engine_on else 0.0, 1.0 - exp(-8.0 * delta))
	var shake := 0.0
	if _c.engine_on:
		shake = lerpf(0.004, 0.026, labour) * sin(Time.get_ticks_msec() * 0.11)
	_shake_cab(delta)
	if _kick_t > 0.0:
		shake = 0.05 * sin(Time.get_ticks_msec() * 0.19)
	var off := absf(lever.x - _slot(lever.x))
	_seen = _seen.lerp(Vector2(lever.x, lever.y * (1.0 - 0.8 * smoothstep(0.1, 0.4, off))), 1.0 - exp(-30.0 * delta))
	_pivot.rotation = Vector3(-_seen.y * 0.28 + shake, 0, -_seen.x * 0.24 + shake * 0.6)
	_cards(delta)
	_c.cab.call("_turn", "revs", _rev_angle(rev), delta)


## A labouring engine shakes the whole cab, slowly and hard; one past the red line makes it buzz.
func _shake_cab(delta: float) -> void:
	var hard := labour if manual and _c.engine_on else 0.0
	_c._audio.labour = hard
	_shook = move_toward(_shook, maxf(hard, clampf((rev - 1.02) * 2.0, 0.0, 0.3) if manual else 0.0), 6.0 * delta)
	if _shook > 0.0:
		_shake_at += delta * TAU * (7.0 if hard > 0.0 else 17.0)
		_c._body_root.rotation.z = sin(_shake_at) * 0.008 * _shook
	elif _shake_at != 0.0:
		_shake_at = 0.0
		_c._body_root.rotation.z = 0.0


## The card in the view of whoever has a hand on the lever (ui/GearView.gd).
func _cards(delta: float) -> void:
	var boot := get_tree().current_scene if is_inside_tree() else null
	if boot == null or boot.get("huds") == null:
		return
	var d := _c.driver
	# a tap on RB is only a shift: on a pad it comes when RB stays down
	var asks := manual and d != null and d.dev.held("gear_hand") and (not on_pad(d.dev) or owns_bumpers(d))
	_held_t = _held_t + delta if asks else 0.0
	for i: int in mini(boot.huds.size(), boot.players.size()):
		var p: PlayerRig = boot.players[i]
		var on: bool = p != null and (hand_by == p or (p == d and asks and (not on_pad(p.dev) or _held_t > 0.2)))
		on = on and not p.map_open and not p.phone_open and not p.journal_open
		var hud: Control = boot.huds[i]
		var card := hud.get_node_or_null("GearView") as GearView
		if on:
			if card == null:
				card = GearView.new()
				hud.add_child(card)
			card.show_gate(_seen, gear, not manual)
		elif card != null:
			card.visible = false
