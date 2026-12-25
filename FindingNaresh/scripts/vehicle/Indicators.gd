class_name Indicators
extends Node3D
## Bessi's indicators (List 6 no. 2): the stalk on the steering column, amber lamps on the four corners and
## both flanks, two arrow lamps in the binnacle, the tick-tock. `Camper.indicator` is the one state (0 off, 1 right,
## 2 left, 3 hazards). Everything is in the van body's frame.

const PERIOD := 0.66               ## s, on and off once: about 1.5 a second
const AMBER := Color(1.0, 0.40, 0.0)
const STALK_THROW := deg_to_rad(13.0)
## Self-cancelling, as the cam on a real column: the wheel turned well over to that side while the van came
## round this far, then straight again. A lane change comes round less, so it keeps blinking.
const TURNED := deg_to_rad(30.0)
const WHEEL_OVER := 0.35           ## of the lock at this speed
const WHEEL_BACK := 0.10
const DRAIN := 0.0005              ## battery a second with the engine off, as the cabin light

var lit := false                   ## the lamps are on this moment (traffic and the tests may read it)
var ticks := 0                     ## clicks of the relay so far

var _c: Camper
var _t := 0.0
var _was := 0
var _came_round := 0.0
var _stalk: Node3D
var _side_mats := {}               ## 1 right, 2 left -> StandardMaterial3D (lamps)
var _arrow_mats := {}
var _click: AudioStreamPlayer3D


func setup(c: Camper) -> void:
	_c = c
	name = "Indicators"
	var housing := ToonMat.make(Color(0.13, 0.13, 0.15), 0.0)
	for side: int in [1, 2]:
		var s := 1.0 if side == 1 else -1.0
		var m := _lamp_mat()
		_side_mats[side] = m
		# [place, size]: the front on the bumper's ends, the back over the tail lights, the flank before the door
		for l: Array in [[Vector3(s * 0.99, 0.955, -3.80), Vector3(0.20, 0.10, 0.07)],
				[Vector3(s * 0.88, 1.565, 2.99), Vector3(0.32, 0.12, 0.06)],
				[Vector3(s * 1.19, 1.29, -2.77), Vector3(0.05, 0.09, 0.17)]]:
			var size: Vector3 = l[1]
			var at: Vector3 = l[0]
			add_child(Build.box(size, m, at, Vector3.ZERO, "Amber"))
			var back := Vector3(0, 0, -signf(at.z) * 0.012) if absf(at.z) > 2.8 else Vector3(-s * 0.012, 0, 0)
			var rim := Vector3(size.x + 0.03, size.y + 0.03, size.z) if absf(at.z) > 2.8 else Vector3(size.x, size.y + 0.03, size.z + 0.03)
			add_child(Build.box(rim, housing, at + back, Vector3.ZERO, "Housing"))
	_build_arrows()
	_build_stalk()
	_click = AudioStreamPlayer3D.new()
	_click.name = "Relay"
	_click.stream = _click_sound()
	_click.position = Vector3(-0.62, 1.6, -2.5)
	_click.unit_size = 1.2
	_click.max_distance = 9.0
	_click.volume_db = -6.0
	add_child(_click)


func _lamp_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.50, 0.25, 0.04)
	m.roughness = 0.6
	m.emission = AMBER
	m.emission_energy_multiplier = 0.0
	m.emission_enabled = true
	return m


## Two small arrows in the corners between the round dials, facing out.
func _build_arrows() -> void:
	var b := _c.cab.get_node("Binnacle") as Node3D
	for side: int in [1, 2]:
		var s := 1.0 if side == 1 else -1.0
		var m := _lamp_mat()
		m.albedo_color = Color(0.10, 0.07, 0.03)
		_arrow_mats[side] = m
		var tip := PrismMesh.new()
		tip.size = Vector3(0.026, 0.020, 0.004)
		b.add_child(Build.node(tip, m, Transform3D(Basis(Vector3.BACK, -s * PI * 0.5), Vector3(s * 0.092, 0.069, 0.004)), "Arrow"))


## The stalk stands out of the column on the door side, just under the wheel's rim, in the wheel's own plane:
## up for right, down for left.
func _build_stalk() -> void:
	var col := Node3D.new()
	col.position = Vector3(-0.62, 1.462, -2.20)
	col.rotation_degrees = Vector3(-28, 0, 0)       # square to the column, facing the driver
	add_child(col)
	_stalk = Node3D.new()
	_stalk.name = "Stalk"
	col.add_child(_stalk)
	_stalk.add_child(Build.box(Vector3(0.20, 0.014, 0.014), ToonMat.make(Color(0.13, 0.13, 0.15), 0.004), Vector3(-0.13, 0, 0), Vector3.ZERO, "Arm"))
	_stalk.add_child(Build.box(Vector3(0.075, 0.034, 0.020), ToonMat.make(Color(0.20, 0.20, 0.22), 0.004), Vector3(-0.262, 0, 0), Vector3.ZERO, "Paddle"))
	for up: float in [1.0, -1.0]:
		var id := "blink_r" if up > 0.0 else "blink_l"
		# aimed at a little above and below the paddle, so the two can be told apart
		var h: Node3D = _c.cab.call("_holder", _stalk, id, "", Vector3(-0.262, up * 0.032, 0.012))
		_c.cab.call("_cap", h)
		var m: StandardMaterial3D = _c.cab.call("_mat", Color(0.93, 0.93, 0.91))
		h.set_meta("mat", m)
		var tri := PrismMesh.new()
		tri.size = Vector3(0.020, 0.010, 0.003)
		_stalk.add_child(Build.node(tri, m, Transform3D(Basis(Vector3.BACK, 0.0 if up > 0.0 else PI), Vector3(-0.262, up * 0.009, 0.0115)), "Mark"))


## A relay's click: a short burst with a hard start, made here.
func _click_sound() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.035)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 62
	for i in n:
		var t := float(i) / rate
		var v := sin(TAU * 1500.0 * t) * exp(-t * 190.0) * 0.6 + sin(TAU * 420.0 * t) * exp(-t * 120.0) * 0.35 \
			+ rng.randf_range(-1.0, 1.0) * exp(-t * 700.0) * 0.5
		data.encode_s16(i * 2, int(clampf(v, -0.95, 0.95) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


# --- working it ------------------------------------------------------------------

func powered() -> bool:
	return _c.engine_on or _c.battery > 0.02


## A side pressed (1 right, 2 left, 3 hazards): on, or off again if it was on already.
func press(side: int) -> void:
	_c.indicator = 0 if _c.indicator == side or not powered() else side
	_came_round = 0.0


## On a pad the D-pad's left and right are also the lights and the phone. Under way (handbrake off) they are
## the driver's indicators; standing with the handbrake on they are what they always were.
func owns_dpad(p: PlayerRig) -> bool:
	return p != null and p == _c.driver and Gearbox.on_pad(p.dev) and not _c.parking_brake and not p.phone_open


## The driver's shortcuts, once a physics tick. A racing wheel's buttons have no other job: they always count.
func controls(p: PlayerRig) -> void:
	if p.seat_role != "driver":
		return
	var rim := p.phone_open or (Gearbox.on_pad(p.dev) and not owns_dpad(p))      # only the wheel's
	var r := p.dev.rim_pressed("blink_r") if rim else p.dev.just_pressed("blink_r")
	var l := p.dev.rim_pressed("blink_l") if rim else p.dev.just_pressed("blink_l")
	var r_on := p.dev.rim_held("blink_r") if rim else p.dev.held("blink_r")
	var l_on := p.dev.rim_held("blink_l") if rim else p.dev.held("blink_l")
	if (r and l_on) or (l and r_on):
		_c.indicator = 3 if powered() else 0
	elif r:
		press(1)
	elif l:
		press(2)


func label(id: String) -> String:
	match id:
		"blink_r": return "Indicator off" if _c.indicator == 1 else "Indicate right"
		"blink_l": return "Indicator off" if _c.indicator == 2 else "Indicate left"
	return "Hazard lights off" if _c.indicator == 3 else "Hazard lights"


func tick(delta: float) -> void:
	if not powered():
		_c.indicator = 0
	elif _c.indicator != 0 and not _c.engine_on:
		_c.battery = maxf(0.0, _c.battery - DRAIN * delta)
	_self_cancel(delta)
	display(delta)


func _self_cancel(delta: float) -> void:
	if _c.indicator != 1 and _c.indicator != 2:
		_came_round = 0.0
		return
	var side := 1.0 if _c.indicator == 1 else -1.0
	var lock := lerpf(Camper.STEER_MAX, Camper.STEER_MIN, clampf(_c.linear_velocity.length() / 24.0, 0.0, 1.0))
	var over := _c._steer * side / lock          # 1 = full lock to the side it blinks
	if over > WHEEL_OVER:
		_came_round += -_c.angular_velocity.y * side * delta
	elif over < WHEEL_BACK and _came_round > TURNED:
		press(_c.indicator)


## Lamps, stalk and sound (also run on its own by the online joiner, whose van does not think for itself).
func display(delta: float) -> void:
	var now := _c.indicator
	if now != _was:
		_was = now
		_t = 0.0
		lit = false
	var on := false
	if now != 0:
		on = fmod(_t, PERIOD) < PERIOD * 0.5
		_t += delta
	if on != lit:
		lit = on
		if now != 0:
			ticks += 1
			if not Sfx.muted:
				_click.pitch_scale = 1.0 if on else 0.78      # tick, tock
				_click.play()
	for side: int in [1, 2]:
		var glow := on and (now == side or now == 3)
		var m: StandardMaterial3D = _side_mats[side]
		if (m.emission_energy_multiplier > 0.0) != glow:
			m.emission_energy_multiplier = 1.3 if glow else 0.0
			m.albedo_color = AMBER if glow else Color(0.50, 0.25, 0.04)
			(_arrow_mats[side] as StandardMaterial3D).emission_energy_multiplier = 2.0 if glow else 0.0
	var tilt := -STALK_THROW if now == 1 else (STALK_THROW if now == 2 else 0.0)
	_stalk.rotation.z = lerpf(_stalk.rotation.z, tilt, 1.0 - exp(-22.0 * delta))
