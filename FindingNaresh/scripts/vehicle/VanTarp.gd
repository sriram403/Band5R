class_name VanTarp
extends Node3D

## The roller the van's cover lives on (List 14, 18 to 20): a drum along the roof, a black rod from it down the rear
## pillar, and at its foot the red folding crank that winds it. In the van's body frame; VanAttack says how far it is.

const CRANK := Vector3(1.50, 1.45, 2.92)     ## outside the cloth's folds, so it shows with the cover on too
const DRUM_Y := 3.56
const FRONT := -2.05
const BACK := 2.75
const FULL := 0.155                          ## radius with all the cloth on it
const BARE := 0.055
const REST := 1.2                            ## s unused until the crank folds up again

var _drum: Node3D
var _hub: Node3D
var _arm: Node3D
var _idle := 99.0
var _click := 0.0
var _snow: Array[CPUParticles3D] = []


func _init() -> void:
	var black := ToonMat.make(Color(0.10, 0.10, 0.12), 0.008)
	var steel := ToonMat.make(Color(0.66, 0.67, 0.70), 0.006)
	var red := ToonMat.make(Color(0.86, 0.07, 0.07), 0.010)
	var cloth := ToonMat.make(Color(0.44, 0.45, 0.48), 0.010)
	var mid := (FRONT + BACK) * 0.5
	var long := BACK - FRONT
	# the drum, held by three feet on the rack
	add_child(Build.cyl(0.045, long + 0.35, steel, Vector3(0, DRUM_Y, mid + 0.05), Vector3(90, 0, 0), 10, "Axle"))
	_drum = Node3D.new()
	_drum.name = "Drum"
	_drum.position = Vector3(0, DRUM_Y, mid)
	add_child(_drum)
	_drum.add_child(Build.cyl(1.0, long, cloth, Vector3.ZERO, Vector3(90, 0, 0), 14, "RolledCloth"))
	for z: float in [FRONT - 0.09, BACK + 0.09]:
		add_child(Build.box(Vector3(0.10, 0.34, 0.07), black, Vector3(0, DRUM_Y - 0.10, z), Vector3.ZERO, "Foot"))
		add_child(Build.cyl(0.19, 0.03, black, Vector3(0, DRUM_Y, z), Vector3(90, 0, 0), 14, "Cheek"))
	# across to the pillar and down to the crank
	var z := CRANK.z
	add_child(Build.box(Vector3(CRANK.x + 0.05, 0.06, 0.06), black, Vector3(CRANK.x * 0.5, DRUM_Y, z), Vector3.ZERO, "Across"))
	add_child(Build.box(Vector3(0.14, 0.14, 0.14), black, Vector3(CRANK.x, DRUM_Y, z), Vector3.ZERO, "Elbow"))
	add_child(Build.cyl(0.028, DRUM_Y - CRANK.y, steel, Vector3(CRANK.x, (DRUM_Y + CRANK.y) * 0.5, z), Vector3.ZERO, 8, "Rod"))
	for y: float in [CRANK.y, 2.45]:
		add_child(Build.box(Vector3(0.34, 0.05, 0.07), black, Vector3(CRANK.x - 0.17, y, z), Vector3.ZERO, "Bracket"))
	add_child(Build.box(Vector3(0.13, 0.20, 0.16), black, CRANK, Vector3.ZERO, "Gearbox"))
	_hub = Node3D.new()
	_hub.name = "CrankHub"
	_hub.position = CRANK + Vector3(0.09, 0, 0)
	add_child(_hub)
	_hub.add_child(Build.cyl(0.05, 0.06, steel, Vector3.ZERO, Vector3(0, 0, 90), 10, "Hub"))
	_arm = Node3D.new()
	_arm.name = "CrankArm"
	_hub.add_child(_arm)
	_arm.add_child(Build.box(Vector3(0.035, 0.36, 0.06), red, Vector3(0.02, 0.17, 0), Vector3.ZERO, "Arm"))
	_arm.add_child(Build.cyl(0.032, 0.19, red, Vector3(0.11, 0.33, 0), Vector3(0, 0, 90), 10, "Grip"))
	for s: float in [-1.0, 1.0]:
		_snow.append(_fall(s))
		add_child(_snow[-1])


## What slides off the roof to one side when the cover goes up.
func _fall(side: float) -> CPUParticles3D:
	var f := CPUParticles3D.new()
	f.name = "SnowOff"
	f.position = Vector3(side * 1.15, 3.1, 0.2)
	f.emitting = false
	f.one_shot = true
	f.explosiveness = 0.55
	f.amount = 90
	f.lifetime = 1.3
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	f.emission_box_extents = Vector3(0.25, 0.12, 2.6)
	f.direction = Vector3(side, 0.35, 0)
	f.spread = 22.0
	f.initial_velocity_min = 0.6
	f.initial_velocity_max = 1.9
	f.gravity = Vector3(0, -8.0, 0)
	f.scale_amount_min = 0.4
	f.scale_amount_max = 1.7
	var ball := SphereMesh.new()
	ball.radius = 0.07
	ball.height = 0.11
	ball.radial_segments = 6
	ball.rings = 3
	ball.material = ToonMat.make(Color(0.93, 0.94, 0.97), 0.0)
	f.mesh = ball
	return f


func dump_snow() -> void:
	for f in _snow:
		f.restart()
	Sfx.play3d("hit_soft", to_global(Vector3(0, 0.6, 0)), 0.0)


func crank_at() -> Vector3:
	return to_global(CRANK)


## 0 all of it on the drum .. 1 all of it over the van.
func show_cloth(out: float) -> void:
	var r := sqrt(lerpf(FULL * FULL, BARE * BARE, clampf(out, 0.0, 1.0)))
	_drum.scale = Vector3(r, r, 1.0)


func turn(dt: float) -> void:
	_idle = 0.0
	_hub.rotation.x += dt * 7.5
	_drum.rotation.z += dt * 5.0
	_click -= dt
	if _click <= 0.0:
		_click = 0.21
		Sfx.play3d("tick", crank_at(), -8.0)


## Left alone the arm comes to rest hanging and folds flat against the pillar; in use the grip stands out.
func _process(delta: float) -> void:
	if _idle > REST + 1.0:
		return
	_idle += delta
	var fold := smoothstep(REST, REST + 0.6, _idle)
	(_arm.get_node("Grip") as Node3D).position.x = lerpf(0.11, 0.05, fold)
	if fold > 0.0:
		_hub.rotation.x = lerp_angle(_hub.rotation.x, 0.0, clampf(delta * 6.0, 0.0, 1.0))
