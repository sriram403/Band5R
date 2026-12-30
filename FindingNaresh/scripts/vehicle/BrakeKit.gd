class_name BrakeKit
extends Node3D

## The van's brakes. It starts on worn drums: firm, but long. A box of four discs with their callipers
## (items/BrakeBox.gd, the town petrol station's shop) goes on wheel by wheel, held against the wheel. Each one is a
## quarter of the way to strong brakes; more of them on one side and the van pulls that way when it brakes.
## The force is put down where each tyre stands, so what stops the van is known in g, not in engine units.

const WORN_G := 0.88             ## full pedal on dry road, all four worn: a little shorter than before List 8 (39 m from 60 mph)
const DISC_G := 1.25             ## all four on discs: about two thirds of the way the worn ones need
const HAND_OVER := 1.5           ## m/s: under this the wheels' own brake holds the van
const PULL := 0.008              ## rad the steering is drawn per pair of discs one side has more
const FIT_S := 2.2               ## s to fit one
const DIP := 0.030               ## rad the nose goes down at 1 g
const RED := Color(0.74, 0.09, 0.12)

static var fitting := false      ## fitting them is on hold (the user, 2026-12-28): the discs are found and stowed, no more
static var old_way := false      ## the check's "before": the engine's own brake, as it was

var c: Camper
var discs := [false, false, false, false]      ## FL, FR, RL, RR
var work := [0.0, 0.0, 0.0, 0.0]
var g_now := 0.0                 ## how hard the pedal brakes this tick, in g
var _dip := 0.0
var _areas: Array[Area3D] = []
var _disc: Array[Node3D] = []
var _calliper: Array[Node3D] = []
var _spokes: Array[Node3D] = []
var _dust: Array[CPUParticles3D] = []
var _tyres: NoiseLoop


## Called once, when the van is built.
static func setup(van: Camper) -> BrakeKit:
	var k := BrakeKit.new()
	k.name = "Brakes"
	k.c = van
	van.add_child(k)
	return k


func _ready() -> void:
	var steel := ToonMat.make(Color(0.80, 0.81, 0.83), 0.004, 0.6)
	var dark := ToonMat.make(Color(0.13, 0.13, 0.15), 0.0)
	var rim := ToonMat.make(Color(0.82, 0.80, 0.74), 0.008, 0.5)
	for i in 4:
		var s := -1.0 if i % 2 == 0 else 1.0
		var a := Build.interact_area(Vector3(0.44, 0.95, 0.95), Vector3.ZERO, "Wheel", func(_p): pass, "BrakeArea%d" % i)
		a.set_meta("prompt_fn", func(_p) -> String: return "")
		a.set_meta("blocked_fn", func(_p) -> String: return "Disc brake fitted" if discs[i] else "")
		a.set_meta("held_prompt_fn", func(p, item) -> String:
			return "Hold to fit a brake disc" if can_fit(i, p, item) else "")
		a.set_meta("progress_fn", func(_p) -> float: return work[i] / FIT_S)
		a.set_meta("held_action", func(p, item, dt: float, _first: bool): fit(i, p, item, dt))
		add_child(a)
		a.collision_layer = 0
		_areas.append(a)
		var d := Node3D.new()
		d.name = "Disc%d" % i
		add_child(d)
		dress_disc(d, s, steel, dark)
		_disc.append(d)
		var k := Node3D.new()
		k.name = "Calliper%d" % i
		add_child(k)
		k.add_child(Build.box(Vector3(0.10, 0.13, 0.075), ToonMat.make(RED, 0.004), Vector3(s * 0.085, 0.09, 0.115), Vector3(-38, 0, 0), "Calliper"))
		_calliper.append(k)
		# the wheel opened up: five spokes in place of the solid face, the nuts sit on them
		var o := Node3D.new()
		o.name = "Spokes"
		var ring := TorusMesh.new()
		ring.inner_radius = 0.178
		ring.outer_radius = 0.212
		o.add_child(Build.node(ring, rim, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(s * 0.150, 0, 0)), "RimRing"))
		for n in 5:
			var at := TAU * n / 5.0
			o.add_child(Build.box(Vector3(0.026, 0.19, 0.062), rim, Vector3(s * 0.163, sin(at) * 0.10, cos(at) * 0.10),
				Vector3(90.0 - rad_to_deg(at), 0, 0), "Spoke"))
		c._wheel_meshes[i].add_child(o)
		_spokes.append(o)
		_dust.append(_make_dust())
	_tyres = NoiseLoop.new()
	_tyres.kind = NoiseLoop.Kind.SQUEAL
	_tyres.pitch = 0.82
	_tyres.volume_db = -11.0
	add_child(_tyres)
	_show()


## One disc, its axle along X; `s` is the side it faces.
static func dress_disc(to: Node3D, s: float, steel: Material, dark: Material) -> void:
	to.add_child(Build.cyl(0.168, 0.022, steel, Vector3(s * 0.085, 0, 0), Vector3(0, 0, 90), 28, "Disc"))
	to.add_child(Build.cyl(0.075, 0.05, dark, Vector3(s * 0.09, 0, 0), Vector3(0, 0, 90), 18, "Bell"))
	for n in 10:
		var at := TAU * n / 10.0
		var r := 0.135 if n % 2 == 0 else 0.108
		to.add_child(Build.cyl(0.009, 0.026, dark, Vector3(s * 0.085, sin(at) * r, cos(at) * r), Vector3(0, 0, 90), 8, "Vent"))


func _make_dust() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = 14
	p.lifetime = 0.7
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 50.0
	p.gravity = Vector3(0, 0.4, 0)
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.9
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.8
	var puff := SphereMesh.new()
	puff.radius = 0.07
	puff.height = 0.14
	puff.radial_segments = 8
	puff.rings = 4
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.75, 0.75, 0.77, 0.22)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material = m
	p.mesh = puff
	add_child(p)
	return p


func count() -> int:
	return discs.count(true)


func can_fit(i: int, p, item) -> bool:
	return fitting and item != null and item.kind == "brake_kit" and p.seat == null and not discs[i] \
		and c.linear_velocity.length() < 0.6 and not (c.tyre_flat and i == c.flat_index())


func fit(i: int, p, item, dt: float) -> void:
	if not can_fit(i, p, item):
		return
	var was := floori(work[i] / 0.45)
	work[i] += dt
	if floori(work[i] / 0.45) != was:
		Sfx.play3d("hit_metal", c._wheel_meshes[i].global_position, -14.0, 0.15, 1.5)
	if work[i] >= FIT_S:
		discs[i] = true
		Sfx.play3d("hit_metal", c._wheel_meshes[i].global_position, -5.0, 0.03, 0.9)
		_show()


func _show() -> void:
	for i in 4:
		_disc[i].visible = discs[i]
		_calliper[i].visible = discs[i]
		_spokes[i].visible = discs[i]
		(c._wheel_meshes[i].get_node("Hub") as Node3D).visible = not discs[i]
	if is_inside_tree():
		get_tree().call_group("brake_box", "show_left", 4 - count())


## The pedal, from Camper.drive_forces. True: this did the braking; false: too slow, the wheels' own brake holds.
func press(pedal: float, fwd_speed: float) -> bool:
	if old_way or fwd_speed < HAND_OVER:
		return false
	var grip := lerpf(1.0, Camper.WET_BRAKE, c.wet)
	var fwd := -c.global_basis.z.normalized()
	var sum := 0.0
	var pull := 0.0
	for i in 4:
		var w := c._wheels[i]
		pull += (1.0 if i % 2 == 0 else -1.0) if discs[i] else 0.0
		if not w.is_in_contact():
			continue
		var g := DISC_G if discs[i] else WORN_G
		if c.tyre_flat and i == c.flat_index():
			g *= 0.4
		# snow and mud: the tyre slides long before the brake gives all it has
		g *= pedal * grip * lerpf(1.0, 0.28, c.grip.soft[i] * maxf(c.grip.snow, c.grip.wetness * 0.8))
		sum += g * 0.25
		c.apply_force(-fwd * g * 0.25 * c.mass * 9.81, w.get_contact_point() - c.global_position)
	g_now = sum
	c.steering += PULL * pull * 0.5 * pedal      # + is left
	return true


func _physics_process(delta: float) -> void:
	var hard := g_now
	g_now = 0.0
	var v := c.linear_velocity.length()
	_tyres.target = 1.0 if hard > 0.35 and v > 5.0 else 0.0
	var was := _dip
	_dip = lerpf(_dip, hard * DIP, 1.0 - exp(-9.0 * delta))
	if _dip < 0.0003:
		_dip = 0.0
	if _dip != was:
		c._body_root.rotation.x = -_dip
	var kit := false
	for b in get_tree().get_nodes_in_group("brake_box"):
		kit = kit or fitting and not (b as Carryable).holders.is_empty()
	var van := c.global_basis.orthonormalized()
	for i in 4:
		var at := c._wheel_meshes[i].global_transform
		_dust[i].emitting = hard > 0.35 and v > 6.0
		if _dust[i].emitting:
			_dust[i].global_position = at.origin - van.y * 0.38
		if discs[i]:
			_disc[i].global_transform = at
			_calliper[i].global_transform = Transform3D(van * Basis(Vector3.UP, c.steering if i < 2 else 0.0), at.origin)
		var layer := 4 if kit and not (c.tyre_flat and i == c.flat_index()) else 0
		if _areas[i].collision_layer != layer:
			_areas[i].collision_layer = layer
		if layer != 0:
			_areas[i].global_transform = Transform3D(van, at.origin)


func to_dict() -> Dictionary:
	return {"discs": discs.duplicate(), "work": work.duplicate()}


func from_dict(d: Dictionary) -> void:
	var on: Array = d.get("discs", [])
	var w: Array = d.get("work", [])
	for i in 4:
		discs[i] = i < on.size() and bool(on[i])
		work[i] = float(w[i]) if i < w.size() else 0.0
	_show()
