class_name LeakWarning
extends Node
## The van says that it leaks (the user, 2027-01-01: "the leaking needs to be much more obvious"): a big triangle with a drop
## on the left back door, read from the road behind, and the same one on the dash. Dark while all is well; red and blinking
## while something runs out. Whoever drives says so once. And the sound of the leak itself: `flow`, at the hole.

const ON_DOOR := Vector3(-0.52, 2.24, 3.003)      ## in front of the glass (its face: 2.995), or the two flicker through each other
const BLINK := 0.55

var c: Camper
var _signs: Array[Node3D] = []
var _was := false
var _told := [false, false]                ## the driver has said it: coolant, petrol
var _t := 0.0
var _quiet := 0.0


static func build(van: Camper) -> LeakWarning:
	var w := LeakWarning.new()
	w.name = "LeakWarning"
	w.c = van
	van.add_child.call_deferred(w)
	var plate := _sign(0.46)
	plate.name = "LeakPlate"
	plate.position = ON_DOOR
	if Plant.on("leak_sign_low"):
		plate.position.z = 2.985
		plate.scale = Vector3(0.87, 0.87, 1.0)
	van.back_doors.add_part(-1.0, plate)
	w._signs.append(plate)
	var bin := van.cab.get_node("Binnacle") as Node3D
	var lamp := _sign(0.042)
	lamp.name = "LeakLamp"
	lamp.position = Vector3(0.264, -0.050, 0.003)
	bin.add_child(lamp)
	w._signs.append(lamp)
	return w


## A triangle `high` tall with a drop in it, facing +Z; its child "Lit" is the glowing one.
static func _sign(high: float) -> Node3D:
	var n := Node3D.new()
	var black := ToonMat.make(Color(0.07, 0.07, 0.08), 0.0)
	var grey := ToonMat.make(Color(0.62, 0.63, 0.66), 0.0)
	var red := ToonMat.make(Color(0.95, 0.06, 0.04), 0.0, 0.8, Color(1.0, 0.05, 0.02) * 1.6)
	var white := ToonMat.make(Color.WHITE, 0.0, 0.8, Color(1, 1, 1) * 1.2)
	n.add_child(_tri(high * 1.16, 0.010, black, 0.0))
	n.add_child(_tri(high * 0.94, 0.012, grey, 0.002))
	_drop(n, high, black, 0.004)
	var lit := Node3D.new()
	lit.name = "Lit"
	lit.visible = false
	n.add_child(lit)
	lit.add_child(_tri(high * 0.96, 0.012, red, 0.004))
	_drop(lit, high, white, 0.008)
	return n


static func _tri(high: float, deep: float, mat: Material, z: float) -> MeshInstance3D:
	var p := PrismMesh.new()
	p.size = Vector3(high * 1.12, high, deep)
	return Build.node(p, mat, Transform3D(Basis(), Vector3(0, 0, z)), "Triangle")


static func _drop(to: Node3D, high: float, mat: Material, z: float) -> void:
	to.add_child(Build.cyl(high * 0.135, 0.012, mat, Vector3(0, -high * 0.24, z), Vector3(90, 0, 0), 18, "Drop"))
	var p := PrismMesh.new()
	p.size = Vector3(high * 0.235, high * 0.34, 0.012)
	to.add_child(Build.node(p, mat, Transform3D(Basis(), Vector3(0, -high * 0.02, z)), "DropTip"))


func show_it(coolant: bool, fuel: bool) -> void:
	var on := (coolant or fuel or (_was and Plant.on("leak_stays"))) and not Plant.on("leak_faint")
	_told = [_told[0] and coolant, _told[1] and fuel]
	var news := 0 if coolant and not _told[0] else (1 if fuel and not _told[1] else -1)
	if on and news >= 0 and c.attack != null and not c.attack.tarped and c.driver is PlayerRig and _quiet <= 0.0:
		_quiet = 6.0                # a second leak: one line after the other
		_told[news] = true          # only once it is said: the hose drips from the start, with nobody at the wheel
		(c.driver as PlayerRig).think("Something's running out of the van. Hear that? Better stop and look." if news == 0 else "I smell petrol. It's running out somewhere. Better stop and look.", 5.0)
	_was = on
	if not on:
		_t = 0.0
	for s in _signs:
		(s.get_node("Lit") as Node3D).visible = on and not (on and fmod(_t, BLINK * 2.0) > BLINK * 1.45)


func _process(delta: float) -> void:
	_quiet -= delta
	if _was:
		_t += delta


# --- its sound

static var _made := {}


## A thin stream and fast drops; petrol runs lower and thicker than water.
static func flow(petrol: bool) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.name = "Flow"
	p.stream = _sound(petrol)
	p.volume_db = 4.0
	p.unit_size = 3.2
	p.max_distance = 32.0
	p.attenuation_filter_cutoff_hz = 9000.0
	return p


static func _sound(petrol: bool) -> AudioStreamWAV:
	if _made.has(petrol):
		return _made[petrol]
	const RATE := 22050
	var n := RATE * 2
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8 if petrol else 3
	var low := 0.0
	for i in n:
		low = lerpf(low, rng.randf_range(-1, 1), 0.22 if petrol else 0.5)
		buf[i] = low * 0.07 * (1.0 + 0.5 * sin(TAU * 3.0 * i / RATE))
	for k in (15 if petrol else 23):
		var at := int(n * (k + rng.randf() * 0.7) / (15.0 if petrol else 23.0))
		var f := rng.randf_range(330, 560) if petrol else rng.randf_range(850, 1500)
		var loud := rng.randf_range(0.25, 0.6)
		var ph := 0.0
		for i in 1300:
			var t := float(i) / RATE
			ph += TAU * f * (1.0 + t * 14.0) / RATE
			buf[(at + i) % n] += sin(ph) * loud * minf(t * 900.0, 1.0) * exp(-t * (60.0 if petrol else 85.0))
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, int(clampf(buf[i], -1, 1) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	_made[petrol] = w
	return w
