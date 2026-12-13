extends Node3D

# A timber pile outside the south quay. Local -Z points across the basin.
const PERCH := Vector3(0, 1.62, 14.25)
const DURATIONS := {"perched": 7.0, "dive": 1.2, "return": 2.0, "startled": 4.0}
var bird := Node3D.new()
var fish := Node3D.new()
var phase := "perched"
var _time := 0.0
var _near := false
var _caught := false
var _launch := PERCH
var _water: Vector3
var _wings: Array[Node3D] = []


func _ready() -> void:
	_water = Vector3(3, Landscape.SEA_Y - global_position.y - 0.1, 6)
	var wood := ToonMat.make(Color("875639"), 0.005)
	var band := ToonMat.make(Color("33414a"), 0.004)
	add_child(Build.cyl(0.15, 10, wood, PERCH - Vector3.UP * 5))
	for drop in [0.14, 0.34]:
		add_child(Build.cyl(0.16, 0.065, band, PERCH - Vector3.UP * drop))
	bird.name = "Bird"
	add_child(bird)
	var blue := ToonMat.make(Color("0064bd"), 0.003)
	var aqua := ToonMat.make(Color("00c5f1"), 0.002)
	var orange := ToonMat.make(Color("ff7714"), 0.003)
	var black := ToonMat.make(Color("10182b"), 0.001)
	var white := ToonMat.make(Color("fff1cd"), 0.001)
	bird.add_child(Build.sphere(0.115, orange, Vector3(0,0.15,0), Vector3(0.88,1.09,1.22)))
	bird.add_child(Build.sphere(0.09, aqua, Vector3(0,0.2,0.07), Vector3(1,0.84,1.35)))
	bird.add_child(Build.sphere(0.1, white, Vector3(0,0.225,-0.087), Vector3(0.84,0.63,0.79)))
	bird.add_child(Build.sphere(0.109, blue, Vector3(0,0.296,-0.07)))
	bird.add_child(Build.sphere(0.085, aqua, Vector3(0,0.354,-0.047), Vector3(1,0.59,1.37)))
	bird.add_child(Build.cone(0.035, 0.195, black, Vector3(0,0.285,-0.247), Vector3(-90,0,0)))
	bird.add_child(Build.box(Vector3(0.095,0.033,0.18), blue, Vector3(0,0.135,0.18), Vector3(19,0,0)))
	for s in [-1, 1]:
		bird.add_child(Build.sphere(0.03, orange, Vector3(s*0.043,0.022,-0.018), Vector3(0.8,0.7,1.4)))
		bird.add_child(Build.sphere(0.034, white, Vector3(s*0.088,0.279,-0.041), Vector3(0.55,0.9,1.7)))
		bird.add_child(Build.sphere(0.021, black, Vector3(s*0.088,0.31,-0.125)))
		bird.add_child(Build.sphere(0.006, white, Vector3(s*0.104,0.317,-0.133)))
		var wing := Node3D.new()
		bird.add_child(wing)
		wing.position = Vector3(s*0.084,0.234,0)
		wing.add_child(Build.sphere(0.08, blue, Vector3(s*0.105,0,0.043), Vector3(1.63,0.34,1.08)))
		wing.add_child(Build.sphere(0.04, aqua, Vector3(s*0.09,0.018,-0.003), Vector3(2,0.38,0.82)))
		_wings.append(wing)
	bird.add_child(fish)
	fish.position = Vector3(0,0.285,-0.281)
	fish.add_child(Build.sphere(0.033, white, Vector3.ZERO, Vector3(3.1,1,0.81)))
	fish.add_child(Build.cone(0.042, 0.072, aqua, Vector3(0.112,0,0), Vector3(0,0,90)))
	_pose()


func startle() -> void:
	if phase == "startled":
		return
	_launch = bird.position
	phase = "startled"
	_time = 0.0


func _physics_process(delta: float) -> void:
	var near := false
	for player in get_tree().get_nodes_in_group("player"):
		var offset: Vector3 = player.global_position - to_global(PERCH)
		offset.y = 0.0
		if offset.length_squared() < 2.6 * 2.6:
			near = true
			break
	if near and not _near:
		startle()
	_near = near
	_time += delta
	if _time >= DURATIONS[phase]:
		_time -= DURATIONS[phase]
		match phase:
			"perched": phase = "dive"
			"dive":
				phase = "return"
				_caught = true
			_: phase = "perched"
	if phase == "perched" and _time >= 1.6:
		_caught = false
	_pose()


func _pose() -> void:
	var t: float = _time / DURATIONS[phase]
	var yaw := -1.32
	var pitch := 0.0
	var flap := -1.35
	bird.position = PERCH
	fish.visible = _caught
	match phase:
		"perched":
			yaw += 0.27 * sin(9 * t)
			pitch = -0.2 * smoothstep(0.78, 1.0, t)
		"dive":
			bird.position = PERCH.bezier_interpolate(Vector3(2,3,13), Vector3(3,2,7), _water, t)
			yaw = lerpf(-1.21, 0.0, t)
			pitch = lerpf(-0.2, -1.51, t)
			flap = -1.35 + sin(PI*t) * 1.6
		"return":
			bird.position = _water.bezier_interpolate(Vector3(3,4,6), Vector3(-3,3,12), PERCH, t)
			yaw = lerpf(2.1, 4.96, t*t)
			pitch = 1.2 * pow(1.0-t, 5)
		"startled":
			bird.position = _launch.bezier_interpolate(Vector3(8,7,6), Vector3(-8,5,4), PERCH, t)
			yaw = lerpf(-1.0, 4.96, t)
			pitch = 0.42 * cos(PI*t) * (1.0-t)
	if phase in ["return", "startled"]:
		flap = lerpf(sin(_time * 41) * 0.95, -1.35, smoothstep(0.89, 1.0, t))
	bird.rotation = Vector3(pitch, yaw, 0)
	_wings[0].rotation.z = -flap
	_wings[1].rotation.z = flap


func checkpoint() -> Dictionary:
	return {"phase": phase, "time": _time, "near": _near, "caught": _caught,
			"launch": [_launch.x, _launch.y, _launch.z]}


func restore_checkpoint(data: Dictionary) -> void:
	phase = data.get("phase", "perched")
	_time = data.get("time", 0.0)
	_near = data.get("near", false)
	_caught = data.get("caught", false)
	var pos: Array = data.get("launch", [PERCH.x, PERCH.y, PERCH.z])
	_launch = Vector3(pos[0], pos[1], pos[2])
	_pose()
	bird.reset_physics_interpolation()
