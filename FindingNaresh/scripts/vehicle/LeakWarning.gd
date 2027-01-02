class_name LeakWarning
extends Node
## The van says that it leaks (the user, 2027-01-01: "the leaking needs to be much more obvious"): a big triangle with a drop
## on the left back door, read from the road behind, and the same one on the dash. Dark while all is well; red and blinking
## while something runs out. Whoever drives says so once. And the drops themselves, each heard where and when it lands: `Drops`.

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
		(c.driver as PlayerRig).think("Something's running out of the van. Better stop and look." if news == 0 else "I smell petrol. It's running out somewhere. Better stop and look.", 5.0)
	_was = on
	if not on:
		_t = 0.0
	for s in _signs:
		(s.get_node("Lit") as Node3D).visible = on and not (on and fmod(_t, BLINK * 2.0) > BLINK * 1.45)


func _process(delta: float) -> void:
	_quiet -= delta
	if _was:
		_t += delta


# --- the drops

## The drops of one hole: each swells, lets go, falls and lands, and its "plip" is played there and then. So what is heard is
## what is seen (the user, 2027-01-02: the old endless trickle was ugly, and ran behind the title menu too).
class Drops extends Node3D:
	const SWELL := 0.16              ## s it hangs before it lets go
	const RING_S := 0.35
	const EARSHOT := 9.0             ## m; nobody on foot nearer: nobody sees it, nobody hears it
	var emitting := false
	var every := 0.32                ## s between two drops, about
	var petrol := false
	var landed := 0                  ## so far
	var heard := 0
	var played: Array = []           ## [ms, which sound] of the last ones heard
	var _next := 0.0
	var _free: Array[MeshInstance3D] = []
	var _hang: MeshInstance3D
	var _hung := 0.0
	var _falling: Array = []         ## [drop, speed, ground y]
	var _rings: Array = []           ## [ring, s]
	var _ring_mesh: Mesh
	var _ring_mat: StandardMaterial3D
	var _ears: Array[AudioStreamPlayer3D] = []
	var _van: RigidBody3D

	static func make(col: Color, r: float, petrol_: bool, van: RigidBody3D) -> Drops:
		var d := Drops.new()
		d.name = "Drip"
		d.petrol = petrol_
		d._van = van
		var ball := SphereMesh.new()
		ball.radius = r
		ball.height = r * 2.6
		ball.radial_segments = 8
		ball.rings = 4
		var mat := ToonMat.make(col, 0.0, 0.2)
		for k in 6:
			var m := Build.node(ball, mat, Transform3D.IDENTITY, "Drop%d" % k)
			d._loose(m)
			d._free.append(m)
		var t := TorusMesh.new()
		t.inner_radius = 0.80
		t.outer_radius = 1.0
		t.rings = 16
		t.ring_segments = 4
		d._ring_mesh = t
		for k in 3:
			var e := AudioStreamPlayer3D.new()
			e.name = "Plip%d" % k
			e.volume_db = -5.0
			e.unit_size = 2.0
			e.max_distance = EARSHOT
			d.add_child(e)
			e.top_level = true
			d._ears.append(e)
		d._ring_mat = StandardMaterial3D.new()
		d._ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		d._ring_mat.albedo_color = col.lightened(0.75)
		return d

	func _loose(m: Node3D) -> void:
		add_child(m)
		m.top_level = true
		m.visible = false
		m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	func _process(delta: float) -> void:
		for k in range(_rings.size() - 1, -1, -1):
			var r: Array = _rings[k]
			r[1] += delta
			(r[0] as Node3D).scale = Vector3(1, 0.25, 1) * lerpf(0.02, 0.11, r[1] / RING_S)
			if r[1] >= RING_S:
				(r[0] as Node3D).queue_free()
				_rings.remove_at(k)
		for k in range(_falling.size() - 1, -1, -1):
			var f: Array = _falling[k]
			var m: MeshInstance3D = f[0]
			f[1] += Vector3.DOWN * 9.8 * delta
			m.global_position += f[1] * delta
			if m.global_position.y <= f[2]:
				_falling.remove_at(k)
				_land(m, f[2])
		if not emitting or not is_visible_in_tree():
			if _hang != null:
				_hang.visible = false
				_free.append(_hang)
				_hang = null
			return
		var at := get_global_transform_interpolated().origin
		if _hang == null:
			_next -= delta
			if _next > 0.0 or _free.is_empty():
				return
			_hang = _free.pop_back()
			_hung = 0.0
			_hang.visible = true
		_hung += delta
		_hang.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * clampf(_hung / SWELL, 0.15, 1.0)), at)
		if _hung >= SWELL:
			_next = maxf(0.02, every * randf_range(0.7, 1.35) - SWELL)
			_falling.append([_hang, _van.linear_velocity, _ground(at)])
			_hang = null

	func _ground(at: Vector3) -> float:
		var q := PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 2.5, 1, [_van.get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		return at.y - 2.5 if hit.is_empty() else (hit["position"] as Vector3).y + 0.06      # on the puddle (VanDamage._spot)

	func _land(m: MeshInstance3D, y: float) -> void:
		m.visible = false
		_free.append(m)
		landed += 1
		var at := Vector3(m.global_position.x, y, m.global_position.z)
		var ring := Build.node(_ring_mesh, _ring_mat, Transform3D.IDENTITY, "Ring")
		_loose(ring)
		ring.global_position = at
		ring.scale = Vector3.ONE * 0.02
		ring.visible = true
		_rings.append([ring, 0.0])
		if not is_visible_in_tree() or not near(at) or Plant.on("leak_faint"):
			return
		var k := randi() % TONES
		heard += 1
		played.append([Time.get_ticks_msec(), k])
		if played.size() > 200:
			played.pop_front()
		if Sfx.muted:
			return
		var e := _ears[heard % _ears.size()]
		e.global_position = at
		e.stream = LeakWarning.plip(petrol, k)
		e.pitch_scale = randf_range(0.96, 1.04)
		e.play()

	## Somebody stands near enough to see it land. Behind the title menu nobody does.
	func near(at: Vector3) -> bool:
		if Plant.on("leak_title"):
			return true
		var boot := get_tree().current_scene
		if boot is Boot and not (boot as Boot).started:
			return false
		for p: PlayerRig in get_tree().get_nodes_in_group("player"):
			if p.seat == null and p.global_position.distance_to(at) < EARSHOT:
				return true
		return false


const TONES := 5
const RATE := 22050
static var _made := {}


## One drop into a puddle: a small bubble's round note, gliding up as it fades, and a fainter second one. Petrol lies lower.
static func plip(petrol: bool, k: int) -> AudioStreamWAV:
	var key := k + (TONES if petrol else 0)
	if _made.has(key):
		return _made[key]
	var n := int(RATE * 0.26)
	var base: float = [1.0, 1.125, 1.25, 1.5, 1.667][k] * (330.0 if petrol else 560.0)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for b: Array in [[0.0, 1.0, 1.0], [0.055, 1.5, 0.28]]:      # s later, higher, how loud
		var ph := 0.0
		for i in range(int(b[0] * RATE), n):
			var t := float(i) / RATE - float(b[0])
			ph += TAU * base * float(b[1]) * (1.0 + 0.45 * (1.0 - exp(-t * 30.0))) / RATE
			buf[i] += sin(ph) * float(b[2]) * 0.42 * smoothstep(0.0, 0.006, t) * exp(-t * (24.0 if petrol else 30.0))
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, int(clampf(buf[i] * minf(1.0, (n - i) / 400.0), -1, 1) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	_made[key] = w
	return w
