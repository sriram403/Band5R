extends Node3D

## What a crash does to the van (the user, 2026-12-23: careless driving has to
## show). The Camper adds this as a child. A hit bends panels; a harder one
## splits the coolant hose at the nose or the fuel line on the left side; a very
## hard one does both and kills a headlamp. Both drip, leave a trail on the road
## (you see it in the mirrors) and a puddle where the van stands, and both are
## taped up by hand, at the hole.
## The story's own split hose is `camper.coolant_leak`; this never touches it.

const TOUCH := 2.8              ## m/s (10 km/h): less than this leaves nothing
const MEDIUM := 5.5             ## m/s: a leak
const HEAVY := 12.0             ## m/s: both leaks and a lamp
const FUEL_PER_S := 1.0 / 12.0  ## L a second out of the fuel line
const FUEL_HOLE := 6.0          ## L: the hole is above these last ones
const COOLANT_PER_S := 0.004    ## 0..1 of the cooling system a second
const COOLANT_HOLE := 0.45      ## what stays below the split: hot, but it still drives
const TAPE_S := 4.0             ## s of holding to wrap it
const WRAPS := 5
const SPOTS := 72               ## drips on the ground, the oldest used again
const SPOT_EVERY := 1.8         ## m driven between two drips of the trail
const PUDDLE := 0.85            ## m, as wide as a puddle gets
const HOSE := Vector3(0.72, 0.52, -3.90)       ## in the body's frame
const PIPE := Vector3(-1.10, 0.60, 0.75)
const COOLANT_COL := Color(0.80, 0.07, 0.10)
const FUEL_COL := Color(0.05, 0.05, 0.06)

enum Leak { NONE, OPEN, TAPED }

## One leaking place: 0 the coolant hose, 1 the fuel line.
class Hole:
	var state := Leak.NONE
	var taped := 0.0                  ## s of tape wound on so far
	var at := Vector3.ZERO
	var root: Node3D
	var wraps: Array[Node3D] = []
	var drip: CPUParticles3D
	var area: Area3D
	var last := Vector3.INF           ## where its last spot fell
	var puddle := -1                  ## the spot growing under the standing van
	var size := 0.0

var camper: Camper
var holes: Array[Hole] = []
var hits: Array = []                 ## [level, x, y, z] of each visible dent (saved)
var lamps_out: Array[bool] = [false, false]
var last_hit := 0.0                  ## m/s of the last one (tests, the log)
var _dents: Node3D
var _dead_lamps: Array[Node3D] = [null, null]
var _lamp_energy: Array[float] = [7.0, 7.0]
var _steam: CPUParticles3D
var _spots: MultiMesh
var _spot_n := 0
var _v1 := Vector3.ZERO              ## the van's speed one, two and three ticks ago
var _v2 := Vector3.ZERO
var _v3 := Vector3.ZERO
var _rest := 2.0                     ## s before the next hit counts
var _spot_t := 0.0


func _init() -> void:
	name = "VanDamage"


func _ready() -> void:
	camper = get_parent() as Camper
	# enough to know whether the hull touched something; no signals needed
	camper.max_contacts_reported = maxi(camper.max_contacts_reported, 4)
	_dents = Node3D.new()
	_dents.name = "Dents"
	camper._body_root.add_child(_dents)
	_build_hole(HOSE, COOLANT_COL, "CoolantLeak", Vector3(0.75, -0.02, -4.1), Vector3(0.8, 0.5, 0.7))
	_build_hole(PIPE, FUEL_COL, "FuelLeak", Vector3(-1.38, -0.02, 0.75), Vector3(0.7, 0.6, 0.7))
	_build_steam()
	_build_spots()


# --- being hit

func _physics_process(delta: float) -> void:
	_rest -= delta
	var v := camper.linear_velocity
	if _rest <= 0.0 and not camper.freeze:
		var dv := v - _v3
		var flat := Vector2(dv.x, dv.z).length()
		# a landing or a bump is mostly up and down; a stop put in by hand
		# (a teleport, a reset) touches nothing
		if flat > TOUCH and flat > absf(dv.y) * 1.2 and _touching():
			var away := camper.global_basis.inverse() * -dv
			away.y = 0.0
			var k := minf(1.12 / maxf(absf(away.x), 0.001), 2.9 / maxf(absf(away.z), 0.001))
			struck(flat, away * k)
	_v3 = _v2
	_v2 = _v1
	_v1 = v
	_leak(delta, v.length())


## Does the hull touch anything but a person?
func _touching() -> bool:
	var st := PhysicsServer3D.body_get_direct_state(camper.get_rid())
	if st == null:
		return false
	for i in st.get_contact_count():
		if not st.get_contact_collider_object(i) is CharacterBody3D:
			return true
	return false


## A hit felt by the van or told by a car: `speed` m/s closing, where in the van's frame.
func struck(speed: float, local_point: Vector3) -> void:
	if _rest > 0.0:
		return
	hit(speed, local_point)


func hit(speed: float, local_point: Vector3) -> void:
	if speed < TOUCH:
		return
	_rest = 0.7
	last_hit = speed
	var level := 1 if speed < MEDIUM else 2 if speed < HEAVY else 3
	var at := _on_skin(local_point)
	var front := at.z < -1.0
	print("[crash] the van was hit at %.1f m/s, level %d, at %s" % [speed, level, at])
	var where := camper._body_root.global_transform * at
	match level:
		1:
			Sfx.play3d("hit_metal", where, 2.0)
			Sfx.play3d("glass", where, -12.0)
		2:
			Sfx.play3d("hit_metal_heavy", where, 5.0)
			Sfx.play3d("bang", where, 1.0)
		_:
			Sfx.play3d("bang", where, 7.0)
			Sfx.play3d("hit_metal_heavy", where, 5.0)
			Sfx.play3d("glass", where, 2.0)
	if hits.size() < 10:
		var h := [level, at.x, at.y, at.z]
		hits.append(h)
		_build_dent(h)
	if level == 3 or (level == 2 and front):
		_open(0)
	if level == 3 or (level == 2 and not front):
		_open(1)
	if level == 3:
		_kill_lamp(0 if at.x < 0.0 else 1)


## The nearest place on the bodywork, in the body's frame.
func _on_skin(p: Vector3) -> Vector3:
	if p.z < -2.4:
		return Vector3(clampf(p.x, -0.95, 0.95), 0.95, -3.95)
	if p.z > 2.5:
		return Vector3(clampf(p.x, -0.95, 0.95), 1.0, 3.0)
	return Vector3(1.19 if p.x >= 0.0 else -1.19, 1.12, clampf(p.z, -2.6, 2.3))


func _build_dent(h: Array) -> void:
	var level := int(h[0])
	var at := Vector3(float(h[1]), float(h[2]), float(h[3]))
	var dark := ToonMat.make(Color(0.13, 0.13, 0.15))
	var bare := ToonMat.make(Color(0.62, 0.64, 0.67), 0.012, 0.4)
	var red := ToonMat.make(Color(0.74, 0.09, 0.12))
	var n := Node3D.new()
	n.position = at
	# its own +Z looks out of the bodywork
	if absf(at.z) < 2.9:
		n.rotation.y = PI * 0.5 * signf(at.x)
	elif at.z < 0.0:
		n.rotation.y = PI
	_dents.add_child(n)
	var tilt := -1.0 if hits.size() % 2 == 0 else 1.0
	for k in 3:
		n.add_child(Build.box(Vector3(0.75 - k * 0.17, 0.022, 0.02), bare, Vector3(k * 0.06 * tilt, 0.10 - k * 0.075, 0.04), Vector3(0, 0, tilt * (4.0 + k * 3.0)), "Scrape"))
	if level < 2:
		return
	n.add_child(Build.box(Vector3(0.85, 0.40, 0.04), dark, Vector3(0, 0.02, 0.0), Vector3(9, tilt * 7.0, tilt * 4.0), "Hollow"))
	n.add_child(Build.box(Vector3(0.62, 0.26, 0.03), red if absf(at.z) < 2.9 or at.z < 0.0 else bare, Vector3(tilt * 0.14, 0.22, 0.06), Vector3(-22, tilt * 10.0, tilt * 9.0), "BentPanel"))
	if absf(at.z) >= 2.9:
		# the bumper hangs from one end
		n.add_child(Build.box(Vector3(1.7, 0.14, 0.08), dark, Vector3(-at.x * (1.0 if at.z > 0.0 else -1.0) * 0.5, -0.38, 0.10), Vector3(0, tilt * 4.0, tilt * 9.0), "HangingBumper"))
	if level > 2:
		n.add_child(Build.box(Vector3(0.45, 0.30, 0.03), bare, Vector3(-tilt * 0.35, 0.12, 0.10), Vector3(16, -tilt * 26.0, -tilt * 14.0), "TornPanel"))


func _kill_lamp(i: int) -> void:
	if lamps_out[i] or i >= camper._lamp_faces.size():
		return
	lamps_out[i] = true
	var face := camper._lamp_faces[i]
	face.visible = false
	var light := camper._headlight_nodes[i] as SpotLight3D
	_lamp_energy[i] = light.light_energy
	light.light_energy = 0.0
	var broken := Node3D.new()
	broken.name = "BrokenLamp"
	broken.position = Vector3(face.position.x, face.position.y, face.position.z)
	_dents.add_child(broken)
	broken.add_child(Build.cyl(0.19, 0.06, ToonMat.make(Color(0.06, 0.06, 0.07)), Vector3.ZERO, Vector3(90, 0, 0), 14, "Socket"))
	for k in 4:          # what is left of the glass in its ring
		var a := TAU * (float(k) + 0.3) / 4.0
		broken.add_child(Build.box(Vector3(0.09, 0.07, 0.012), ToonMat.make(Color(0.80, 0.82, 0.85), 0.0, 0.2),
			Vector3(cos(a) * 0.14, sin(a) * 0.14, -0.045), Vector3(0, 0, rad_to_deg(a) + 20.0), "Shard"))
	_dead_lamps[i] = broken


# --- leaking

func _open(i: int) -> void:
	var h := holes[i]
	if h.state == Leak.OPEN:
		return
	h.taped = 0.0
	h.last = Vector3.INF
	h.puddle = -1
	_set_hole(i, Leak.OPEN)


func _set_hole(i: int, state: Leak) -> void:
	var h := holes[i]
	h.state = state
	h.root.visible = state != Leak.NONE
	h.drip.emitting = state == Leak.OPEN
	h.area.collision_layer = 4 if state == Leak.OPEN else 0
	_show_wraps(h)


func _show_wraps(h: Hole) -> void:
	var on := WRAPS if h.state == Leak.TAPED else floori(h.taped / TAPE_S * float(WRAPS))
	for k in h.wraps.size():
		h.wraps[k].visible = k < on


func _leak(delta: float, speed: float) -> void:
	var cool_open := holes[0].state == Leak.OPEN
	var fuel_open := holes[1].state == Leak.OPEN
	if cool_open and camper.coolant > COOLANT_HOLE:
		camper.coolant = maxf(COOLANT_HOLE, camper.coolant - COOLANT_PER_S * delta)
	if fuel_open and camper.fuel > FUEL_HOLE:
		camper.fuel = maxf(FUEL_HOLE, camper.fuel - FUEL_PER_S * delta)
	var steaming := cool_open and camper.temp > 75.0 and camper.coolant > COOLANT_HOLE
	if _steam.emitting != steaming:
		_steam.emitting = steaming
	if not cool_open and not fuel_open:
		return
	_spot_t -= delta
	if _spot_t > 0.0:
		return
	_spot_t = 0.1
	_drop(holes[0], cool_open and camper.coolant > COOLANT_HOLE, COOLANT_COL, speed)
	_drop(holes[1], fuel_open and camper.fuel > FUEL_HOLE, FUEL_COL, speed)


## A spot on the ground every couple of metres; standing, one that grows.
func _drop(h: Hole, running: bool, col: Color, speed: float) -> void:
	if h.drip.emitting != running:
		h.drip.emitting = running
	if not running:
		return
	var from := camper._body_root.global_transform * h.at
	var moved := INF if not h.last.is_finite() else h.last.distance_to(from)
	if moved > 0.5 and (speed < 0.6 or moved > SPOT_EVERY):
		h.last = from
		h.size = randf_range(0.10, 0.19)
		h.puddle = _spot(from, h.size, col)
	elif speed < 0.6 and h.puddle >= 0 and h.size < PUDDLE:
		h.size += 0.0018 * (2.0 - h.size)
		var xf := _spots.get_instance_transform(h.puddle)
		_spots.set_instance_transform(h.puddle, Transform3D(xf.basis.orthonormalized() * Basis.from_scale(Vector3(h.size, 1.0, h.size * 0.8)), xf.origin))


func _spot(from: Vector3, size: float, col: Color) -> int:
	var q := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.2, from + Vector3.DOWN * 2.5, 1, [camper.get_rid()])
	var hit_at := get_world_3d().direct_space_state.intersect_ray(q)
	if hit_at.is_empty():
		return -1
	var up: Vector3 = hit_at["normal"]
	var at: Vector3 = hit_at["position"]
	var side := up.cross(Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)).normalized()
	var i := _spot_n % SPOTS
	_spot_n += 1
	for h in holes:
		if h.puddle == i:
			h.puddle = -1
	_spots.set_instance_color(i, col)
	_spots.set_instance_transform(i, Transform3D(Basis(side, up, side.cross(up)) * Basis.from_scale(Vector3(size, 1.0, size * 0.8)),
		at + up * 0.055))
	return i


# --- mending

func _hold_tape(i: int, p: Node, dt: float) -> void:
	var h := holes[i]
	if h.state != Leak.OPEN or p.get("seat") != null or camper.linear_velocity.length() > 0.6:
		return
	var was := floori(h.taped / TAPE_S * float(WRAPS))
	h.taped += dt
	if floori(h.taped / TAPE_S * float(WRAPS)) != was:
		Sfx.play3d("paper_open", h.root.global_position, -4.0, 0.12, 1.5)
	if h.taped >= TAPE_S:
		_set_hole(i, Leak.TAPED)
		Sfx.play3d("latch", h.root.global_position, -8.0)
	else:
		_show_wraps(h)


## Everything as new (the developer menu; the Camper's own repair_all).
func repair_all() -> void:
	for i in holes.size():
		holes[i].taped = 0.0
		_set_hole(i, Leak.NONE)
	for i in 2:
		if lamps_out[i]:
			lamps_out[i] = false
			camper._lamp_faces[i].visible = true
			(camper._headlight_nodes[i] as SpotLight3D).light_energy = _lamp_energy[i]
		_dead_lamps[i] = null
	hits.clear()
	for c in _dents.get_children():
		c.queue_free()
	for i in SPOTS:
		_spots.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -500, 0)))
	_steam.emitting = false
	_rest = 0.5


func damage_state() -> Dictionary:
	return {"coolant": holes[0].state, "coolant_tape": holes[0].taped, "fuel": holes[1].state, "fuel_tape": holes[1].taped,
		"hits": hits.duplicate(true), "lamps": [lamps_out[0], lamps_out[1]]}


func restore(d: Dictionary) -> void:
	repair_all()
	_rest = 2.0
	var list: Array = d.get("hits", [])
	for e in list:
		var h: Array = e
		if h.size() == 4:
			hits.append(h.duplicate())
			_build_dent(h)
	var lamps: Array = d.get("lamps", [])
	for i in mini(2, lamps.size()):
		if bool(lamps[i]):
			_kill_lamp(i)
	for i in 2:
		var key := "coolant" if i == 0 else "fuel"
		holes[i].taped = float(d.get(key + "_tape", 0.0))
		holes[i].last = Vector3.INF
		holes[i].puddle = -1
		_set_hole(i, clampi(int(d.get(key, 0)), 0, 2) as Leak)


# --- building

## A stub of pipe low on the bodywork, its split, its drips and its tape.
func _build_hole(at: Vector3, col: Color, nm: String, reach_at: Vector3, reach: Vector3) -> void:
	var h := Hole.new()
	h.at = at
	h.root = Node3D.new()
	h.root.name = nm
	h.root.position = at
	camper._body_root.add_child(h.root)
	var along := Vector3(0, 0, 90) if at.z < -2.0 else Vector3(90, 0, 0)
	var way := Vector3.RIGHT if at.z < -2.0 else Vector3.BACK
	h.root.add_child(Build.cyl(0.045, 0.62, ToonMat.make(Color(0.20, 0.20, 0.22)), Vector3.ZERO, along, 10, "Pipe"))
	h.root.add_child(Build.cyl(0.049, 0.05, ToonMat.make(Color(0.74, 0.09, 0.12)), way * 0.02, along, 10, "Split"))
	for k in WRAPS:
		var w := Build.cyl(0.058 + 0.003 * float(k % 2), 0.055, ToonMat.make(Color(0.90, 0.90, 0.91)), way * (0.045 * (float(k) - 2.0) + 0.02), along, 12, "Tape")
		w.rotation_degrees += Vector3(0, 6.0 if k % 2 == 0 else -6.0, 0)
		w.visible = false
		h.root.add_child(w)
		h.wraps.append(w)
	var drip := CPUParticles3D.new()
	drip.name = "Drip"
	drip.emitting = false
	drip.amount = 8
	drip.lifetime = 0.45
	drip.position = way * 0.02 + Vector3.DOWN * 0.05
	drip.direction = Vector3.DOWN
	drip.spread = 6.0
	drip.initial_velocity_min = 0.1
	drip.initial_velocity_max = 0.3
	drip.gravity = Vector3(0, -7.0, 0)
	var ball := SphereMesh.new()
	ball.radius = 0.018
	ball.height = 0.05
	ball.radial_segments = 6
	ball.rings = 3
	ball.material = ToonMat.make(col, 0.0, 0.2)
	drip.mesh = ball
	h.root.add_child(drip)
	h.drip = drip
	var i := holes.size()
	h.area = Build.interact_area(reach, Vector3(reach_at.x, at.y + reach_at.y + 0.02, reach_at.z), "Hold to tape the leak", func(_p): pass, nm + "Tape")
	h.area.set_meta("prompt_fn", func(p) -> String:
		if p.get("seat") != null or camper.linear_velocity.length() > 0.6:
			return ""
		return "Hold to tape the leak")
	h.area.set_meta("hold_fn", func(p, dt: float): _hold_tape(i, p, dt))
	camper._body_root.add_child(h.area)
	holes.append(h)
	_set_hole(i, Leak.NONE)


func _build_steam() -> void:
	_steam = CPUParticles3D.new()
	_steam.name = "LeakSteam"
	_steam.position = HOSE + Vector3(0, 0.25, -0.1)
	_steam.emitting = false
	_steam.amount = 14
	_steam.lifetime = 1.3
	_steam.direction = Vector3(0, 1, -0.4)
	_steam.spread = 20.0
	_steam.initial_velocity_min = 0.5
	_steam.initial_velocity_max = 1.2
	_steam.gravity = Vector3(0, 0.8, 0)
	_steam.scale_amount_min = 0.4
	_steam.scale_amount_max = 1.0
	var puff := SphereMesh.new()
	puff.radius = 0.14
	puff.height = 0.28
	puff.radial_segments = 8
	puff.rings = 4
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 1, 1, 0.32)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material = m
	_steam.mesh = puff
	camper._body_root.add_child(_steam)


## All the spots on the ground are one draw; they stay where they fell.
func _build_spots() -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.006
	disc.radial_segments = 14
	disc.rings = 1
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.12
	disc.material = m
	_spots = MultiMesh.new()
	_spots.transform_format = MultiMesh.TRANSFORM_3D
	_spots.use_colors = true
	_spots.mesh = disc
	_spots.instance_count = SPOTS
	for i in SPOTS:
		_spots.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -500, 0)))
		_spots.set_instance_color(i, FUEL_COL)
	var n := MultiMeshInstance3D.new()
	n.name = "Spots"
	n.top_level = true
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.multimesh = _spots
	add_child(n)
	n.global_transform = Transform3D.IDENTITY
