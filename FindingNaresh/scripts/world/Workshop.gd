extends Node3D

## One pull lane. The drum takes up exactly the length lost by the moving leg.
const START := 4.4
const TRAVEL := 2.75
const TYRE := 0.21
const DRUM := 0.31
const RIM := 0.28
const BEND := Vector3(RIM, 0.46, -7)
const AXLE := Vector3(0, 1.3, 0)
const HALF_DECK := 0.96

var winch := Workable.new()
var drum := Node3D.new()
var pulley := Node3D.new()
var platform := AnimatableBody3D.new()
var wheels: Array[Node3D] = []
var line: MeshInstance3D
var steel := ToonMat.make(Color("273747"))
var teal := ToonMat.make(Color("138b93"))
var yellow := ToonMat.make(Color("ffb421"))
var rubber := ToonMat.make(Color("191f27"))
var rope := ToonMat.make(Color("ec5224"))


func _ready() -> void:
	_build_winch()
	_build_pulley()
	_build_platform()
	winch.on_amount = _pull
	_pull(0.0)


func _build_winch() -> void:
	winch.name = "Winch"
	winch.kind = "work"
	winch.label = "winch"
	winch.verb = "turn"
	winch.work_s = 6.0
	winch.position = AXLE
	winch.stand = Vector3(0.32, -AXLE.y, 1.25)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.1, 1.8, 0.8)
	shape.shape = box
	shape.position.y = -0.4
	winch.add_child(shape)
	winch.add_child(Build.box(Vector3(0.95, 0.12, 0.85), steel, Vector3(0, -1.24, 0)))
	for side in [-1, 1]:
		winch.add_child(Build.box(Vector3(0.1, 1.33, 0.36), teal, Vector3(side * 0.32, -0.52, 0)))
		drum.add_child(Build.cyl(0.37, 0.05, steel, Vector3(side * 0.24, 0, 0), Vector3(0, 0, 90)))
	drum.add_child(Build.cyl(DRUM, 0.45, rope, Vector3.ZERO, Vector3(0, 0, 90)))
	for i in 4:
		drum.add_child(Build.cyl(DRUM + 0.007, 0.016, steel, Vector3(i * 0.09 - 0.135, 0, 0), Vector3(0, 0, 90)))
	drum.add_child(Build.cyl(0.07, 0.86, steel, Vector3.ZERO, Vector3(0, 0, 90)))
	drum.add_child(Build.box(Vector3(0.07, 0.49, 0.08), yellow, Vector3(-0.43, 0.18, 0)))
	drum.add_child(Build.cyl(0.06, 0.28, yellow, Vector3(-0.55, 0.39, 0), Vector3(0, 0, 90)))
	winch.add_child(drum)
	add_child(winch)


func _build_pulley() -> void:
	add_child(Build.solid_cyl(0.22, 0.37, steel, Vector3(RIM, 0.185, BEND.z)))
	pulley.position = BEND
	for side in [-1, 1]:
		pulley.add_child(Build.cyl(0.32, 0.05, yellow, Vector3(0, side * 0.075, 0)))
	pulley.add_child(Build.cyl(RIM, 0.11, steel))
	pulley.add_child(Build.cyl(0.09, 0.26, steel))
	pulley.add_child(Build.box(Vector3(0.16, 0.015, 0.05), steel, Vector3(0.18, 0.105, 0)))
	add_child(pulley)
	# The fixed leg feeds the underside of the drum. Wrap around the far quarter.
	var entry := BEND + Vector3.LEFT * RIM
	var feed := AXLE + Vector3.DOWN * DRUM
	var cable := Build.box(Vector3(0.055, 0.055, entry.distance_to(feed)), rope, (entry + feed) / 2)
	cable.look_at_from_position(cable.position, entry)
	add_child(cable)
	for i in 8:
		var angle := (i + 0.5) * PI / 16
		var point := BEND + Vector3(-cos(angle), 0, -sin(angle)) * RIM
		add_child(Build.box(Vector3(0.055, 0.055, 0.06), rope, point, Vector3(0, -rad_to_deg(angle), 0)))
	line = Build.box(Vector3(1, 0.055, 0.055), rope)
	add_child(line)


func _build_platform() -> void:
	platform.name = "Platform"
	platform.position = Vector3(START, 0, BEND.z - RIM)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2 * HALF_DECK, 0.6, 1.46)
	shape.shape = box
	shape.position.y = 0.3
	platform.add_child(shape)
	platform.add_child(Build.box(Vector3(2 * HALF_DECK, 0.2, 1.46), teal, Vector3(0, 0.5, 0)))
	for i in 6:
		platform.add_child(Build.box(Vector3(0.3, 0.035, 1.4), steel, Vector3((i - 2.5) * 0.32, 0.61, 0)))
	for side in [-1, 1]:
		platform.add_child(Build.box(Vector3(0.18, 0.2, 1.48), yellow, Vector3(side * 0.86, 0.5, 0)))
		for end in [-1, 1]:
			var wheel := Node3D.new()
			wheel.position = Vector3(end * 0.65, TYRE, side * 0.62)
			wheel.add_child(Build.cyl(TYRE, 0.16, rubber, Vector3.ZERO, Vector3(90, 0, 0)))
			wheel.add_child(Build.cyl(0.08, 0.18, steel, Vector3.ZERO, Vector3(90, 0, 0)))
			wheel.add_child(Build.box(Vector3(0.14, 0.045, 0.02), yellow, Vector3(0.09, 0, side * 0.1)))
			platform.add_child(wheel)
			wheels.append(wheel)
	add_child(platform)


func _pull(amount: float) -> void:
	var distance := TRAVEL * amount
	platform.position.x = START - distance
	drum.rotation.x = -distance / DRUM
	pulley.rotation.y = distance / RIM
	for wheel in wheels:
		wheel.rotation.z = distance / TYRE
	var end := START - distance - HALF_DECK
	line.scale.x = end - BEND.x
	line.position = Vector3((end + BEND.x) / 2, BEND.y, BEND.z - RIM)
