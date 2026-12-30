class_name TorchFit
extends Node3D

## Fitting the batteries, seen in the player's hand (the user, List 4 no. 22):
## the torch comes up, its tail cap screws off, two cells slide in, the cap
## goes back on, the torch turns forward and its light comes on. About 2 s,
## then it goes down out of view. Child of the head, so the partner sees it too.

const LIGHT_AT := 1.95           ## s: the click, the light is on
const LENGTH := 2.35             ## s until the hand is down again
const TUBE := 0.15               ## m, the tube that holds two D cells
const UP := Vector3(-0.01, -0.13, -0.44)
const DOWN := Vector3(0.12, -0.50, -0.36)

var t := 0.0
var lit := false
var _on_light := Callable()
var _cap: Node3D
var _cells: Array[Node3D] = []
var _lens_dark: MeshInstance3D
var _lens_lit: MeshInstance3D


static func start(p: PlayerRig, on_light: Callable) -> TorchFit:
	var f := TorchFit.new()
	f.name = "TorchFit"
	f._on_light = on_light
	f.position = DOWN
	p.head.add_child(f)
	return f


## The torch lies along X: lens at -X, tail at +X.
func _ready() -> void:
	var black := ToonMat.make(Color(0.13, 0.13, 0.14), 0.0)
	var grey := ToonMat.make(Color(0.55, 0.56, 0.58), 0.0)
	var lie := Vector3(0, 0, 90)
	var white := ToonMat.make(Color(0.92, 0.92, 0.93), 0.0)
	add_child(Build.cyl(0.0215, TUBE, white, Vector3.ZERO, lie, 18, "Tube"))
	for x in [-0.045, 0.045]:         # two plain black rings, no clutter
		add_child(Build.cyl(0.0225, 0.010, black, Vector3(x, 0, 0), lie, 18, "Grip"))
	add_child(Build.cyl(0.034, 0.045, black, Vector3(-TUBE * 0.5 - 0.022, 0, 0), lie, 20, "Head"))
	add_child(Build.box(Vector3(0.022, 0.008, 0.012), ToonMat.make(Color(0.80, 0.09, 0.10), 0.0), Vector3(-0.066, 0.025, 0), Vector3.ZERO, "Switch"))
	var lens := Vector3(-TUBE * 0.5 - 0.046, 0, 0)
	_lens_dark = Build.cyl(0.030, 0.003, grey, lens, lie, 20, "Lens")
	_lens_lit = Build.cyl(0.030, 0.003, ToonMat.make(Color(1, 0.98, 0.9), 0.0, 0.9, Color(1.0, 0.96, 0.85)), lens, lie, 20, "LensLit")
	_lens_lit.visible = false
	add_child(_lens_dark)
	add_child(_lens_lit)
	# the open end: bright rim, dark inside
	add_child(Build.cyl(0.0205, 0.003, grey, Vector3(TUBE * 0.5 + 0.0005, 0, 0), lie, 18, "Rim"))
	add_child(Build.cyl(0.0180, 0.003, ToonMat.make(Color(0.03, 0.03, 0.03), 0.0), Vector3(TUBE * 0.5 + 0.0015, 0, 0), lie, 18, "Hole"))
	_cap = Node3D.new()
	_cap.name = "TailCap"
	_cap.add_child(Build.cyl(0.0235, 0.024, black, Vector3(0.012, 0, 0), lie, 18, "Cap"))
	for k in 4:
		var a := TAU * k / 4.0
		_cap.add_child(Build.box(Vector3(0.020, 0.005, 0.005), white, Vector3(0.012, cos(a) * 0.0235, sin(a) * 0.0235), Vector3.ZERO, "Knurl"))
	add_child(_cap)
	for k in 2:
		var c := BatteryPack.make_cell()
		add_child(c)
		_cells.append(c)
	for m in find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pose()
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	var was := t
	t += delta
	for at in [0.30, 1.40]:
		if was < at and t >= at:
			Sfx.play3d("tick", global_position, -8.0)
	for at in [0.86, 1.12]:
		if was < at and t >= at:
			Sfx.play3d("click", global_position, -10.0)
	if not lit and t >= LIGHT_AT:
		lit = true
		_lens_dark.visible = false
		_lens_lit.visible = true
		Sfx.play3d("click", global_position, -4.0)
		if _on_light.is_valid():
			_on_light.call()
	if t >= LENGTH:
		queue_free()
		return
	_pose()


## 0..1: how far the batteries are in (the bar).
func done() -> float:
	return clampf(t / LIGHT_AT, 0.0, 1.0)


func _k(from: float, to: float) -> float:
	return smoothstep(from, to, t)


func _pose() -> void:
	position = DOWN.lerp(UP, _k(0.0, 0.28)).lerp(DOWN, _k(LIGHT_AT + 0.08, LENGTH))
	# tail towards the eyes while it is open, then the lens forward
	rotation = Vector3(0, deg_to_rad(lerpf(-24.0, -90.0, _k(1.68, 1.92))), 0)
	# the cap: unscrews, moves aside below the opening, comes back, screws on
	var off := _k(0.28, 0.50) - _k(1.42, 1.66)
	var aside := _k(0.46, 0.60) - _k(1.26, 1.42)
	_cap.position = Vector3(TUBE * 0.5 + 0.045 * off, -0.075 * aside, 0.0)
	_cap.rotation = Vector3(off * TAU, 0, 0)
	# the cells: from the right hand, in line with the tube, one after the other
	for k in 2:
		var to_line := _k(0.52 + 0.26 * k, 0.66 + 0.26 * k)
		var into := _k(0.64 + 0.26 * k, 0.86 + 0.26 * k)
		var wait_at := Vector3(0.150 + 0.012 * k, -0.045 - 0.040 * k, 0.01)
		var mouth := Vector3(TUBE * 0.5 + 0.040, 0, 0)
		var home := Vector3(-0.036 + 0.063 * k, 0, 0)
		_cells[k].position = wait_at.lerp(mouth, to_line).lerp(home, into)
		_cells[k].visible = into < 0.999
