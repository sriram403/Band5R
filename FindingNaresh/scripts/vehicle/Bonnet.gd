extends Node3D
## The van's bonnet: a lid hinged at the windscreen, and under it the radiator with its cap, the engine and a see-through
## tank that shows how much coolant there is. Opened by hand, or by whoever pours; the wind shuts it when the van drives off.

const HINGE := Vector3(0, 1.645, -3.17)
const OPEN_DEG := 62.0
const TANK_H := 0.20

var c: Camper
var open := false
var _lid: Node3D
var _prop: Node3D
var _level: MeshInstance3D
var _swing := 0.0


func setup(van: Camper, shell: Node3D, red: Material, black: Material, steel: Material) -> void:
	c = van
	name = "BonnetLid"
	var white := ToonMat.make(Color(0.93, 0.93, 0.94), 0.0)
	var grey := ToonMat.make(Color(0.40, 0.41, 0.44), 0.006)
	# the nose, hollow from the lamps up
	shell.add_child(Build.box(Vector3(1.96, 0.36, 0.90), red, Vector3(0, 1.12, -3.32), Vector3.ZERO, "Bonnet"))
	for s in [-1.0, 1.0]:
		shell.add_child(Build.box(Vector3(0.10, 0.355, 0.90), red, Vector3(s * 0.93, 1.475, -3.32), Vector3.ZERO, "Bonnet"))
	shell.add_child(Build.box(Vector3(1.96, 0.20, 0.06), red, Vector3(0, 1.40, -3.74), Vector3.ZERO, "Bonnet"))
	shell.add_child(Build.box(Vector3(1.96, 0.355, 0.30), black, Vector3(0, 1.475, -3.02), Vector3.ZERO, "Bonnet"))
	shell.add_child(Build.box(Vector3(1.76, 0.012, 0.54), black, Vector3(0, 1.306, -3.44), Vector3.ZERO, "BayFloor"))
	shell.add_child(Build.box(Vector3(0.62, 0.17, 0.26), grey, Vector3(0.05, 1.39, -3.33), Vector3.ZERO, "Engine"))
	shell.add_child(Build.box(Vector3(0.50, 0.05, 0.16), steel, Vector3(0.05, 1.50, -3.33), Vector3.ZERO, "RockerCover"))
	shell.add_child(Build.box(Vector3(1.00, 0.24, 0.09), black, Vector3(0, 1.42, -3.62), Vector3.ZERO, "Radiator"))
	shell.add_child(Build.cyl(0.050, 0.05, steel, Vector3(0, 1.56, -3.62), Vector3.ZERO, 14, "RadiatorNeck"))
	shell.add_child(Build.cyl(0.062, 0.022, ToonMat.make(Color(0.80, 0.07, 0.10), 0.004), Vector3(0, 1.59, -3.62), Vector3.ZERO, 14, "RadiatorLid"))
	shell.add_child(Build.box(Vector3(0.24, 0.20, 0.17), grey, Vector3(0.66, 1.41, -3.36), Vector3.ZERO, "Battery"))
	shell.add_child(Build.cyl(0.030, 0.30, black, Vector3(0.40, 1.50, -3.50), Vector3(62, 25, 0), 10, "Hose"))
	# the tank, its level seen through the front
	shell.add_child(Build.box(Vector3(0.24, TANK_H + 0.02, 0.15), white, Vector3(-0.62, 1.42, -3.36), Vector3.ZERO, "Tank"))
	shell.add_child(Build.cyl(0.035, 0.03, black, Vector3(-0.62, 1.545, -3.36), Vector3.ZERO, 10, "TankCap"))
	_level = Build.box(Vector3(0.18, TANK_H, 0.012), ToonMat.make(Color(0.80, 0.07, 0.10), 0.0), Vector3(-0.62, 1.42, -3.438), Vector3.ZERO, "TankLevel")
	add_child(_level)
	# the lid
	_lid = Node3D.new()
	_lid.name = "Lid"
	_lid.position = HINGE
	add_child(_lid)
	var put := func(n: Node3D) -> void:
		n.position -= HINGE
		_lid.add_child(n)
	put.call(Build.box(Vector3(1.76, 0.030, 0.60), red, Vector3(0, 1.645, -3.47), Vector3.ZERO, "Lid"))
	put.call(Build.cyl(0.08, 1.80, red, Vector3(0, 1.58, -3.77), Vector3(0, 0, 90), 14, "BonnetLip"))
	put.call(Build.box(Vector3(1.72, 0.014, 0.02), black, Vector3(0, 1.495, -3.77), Vector3.ZERO, "BonnetSeam"))
	put.call(Build.box(Vector3(0.50, 0.05, 0.46), red, Vector3(0, 1.665, -3.42), Vector3.ZERO, "Scoop"))
	put.call(Build.box(Vector3(0.42, 0.018, 0.02), black, Vector3(0, 1.674, -3.65), Vector3.ZERO, "ScoopMouth"))
	for s in [-1.0, 1.0]:
		put.call(Build.box(Vector3(0.07, 0.13, 0.03), steel, Vector3(s * 0.62, 1.50, -3.845), Vector3.ZERO, "BonnetClip"))
	Build.join(_lid)
	_prop = Build.cyl(0.009, 0.52, steel, Vector3(0.80, 1.87, -3.52), Vector3(6, 0, 0), 8, "Prop")
	_prop.visible = false
	add_child(_prop)


func toggle() -> void:
	set_open(not open)


func set_open(on: bool) -> void:
	if on == open:
		return
	open = on
	_prop.visible = false
	Sfx.play3d("latch" if on else "hit_metal", global_transform * HINGE, -4.0)


func _process(delta: float) -> void:
	var to := 1.0 if open else 0.0
	if open and c.linear_velocity.length() > 2.0:
		set_open(false)
	if _swing != to:
		_swing = move_toward(_swing, to, delta / 0.45)
		_lid.rotation.x = deg_to_rad(OPEN_DEG) * smoothstep(0.0, 1.0, _swing)
		_prop.visible = _swing >= 1.0
	if _swing > 0.0:
		var k := clampf(c.coolant, 0.02, 1.0)
		_level.scale.y = k
		_level.position.y = 1.42 - TANK_H * 0.5 * (1.0 - k)
