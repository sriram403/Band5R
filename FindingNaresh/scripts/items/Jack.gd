extends Carryable
## The van's scissor jack: a real thing you carry, stand under the sill and crank.
## Its long side is X; the crank sticks out at +X. TyreChange sets height and turn.

const ARM := 0.32
const FOLDED := 0.13
const TALLEST := 0.60

var height := FOLDED
var turned := 0.0
var _arms: Array[Node3D] = []
var _saddle: Node3D
var _screw: MeshInstance3D
var _crank: Node3D


func _init() -> void:
	item_name = "jack"
	kind = "jack"
	mass = 6.0


func _ready() -> void:
	super._ready()
	var grey := ToonMat.make(Color(0.24, 0.24, 0.26), 0.006)
	var steel := ToonMat.make(Color(0.62, 0.64, 0.67), 0.006, 0.4)
	var red := ToonMat.make(Color(0.86, 0.10, 0.10), 0.006)
	add_child(Build.box(Vector3(0.24, 0.02, 0.13), grey, Vector3(0, 0.01, 0), Vector3.ZERO, "Foot"))
	for i in 4:
		var arm := Node3D.new()
		arm.name = "Arm%d" % i
		arm.add_child(Build.box(Vector3(ARM, 0.022, 0.05), grey, Vector3(ARM * 0.5, 0, 0), Vector3.ZERO, "Bar"))
		add_child(arm)
		_arms.append(arm)
	_saddle = Build.box(Vector3(0.12, 0.025, 0.09), steel, Vector3.ZERO, Vector3.ZERO, "Saddle")
	add_child(_saddle)
	_screw = Build.cyl(0.011, 1.0, steel, Vector3.ZERO, Vector3(0, 0, 90), 8, "Screw")
	add_child(_screw)
	_crank = Node3D.new()
	_crank.name = "Crank"
	add_child(_crank)
	_crank.add_child(Build.cyl(0.010, 0.18, steel, Vector3(0.09, 0, 0), Vector3(0, 0, 90), 8, "Rod"))
	_crank.add_child(Build.box(Vector3(0.018, 0.11, 0.018), steel, Vector3(0.18, 0.05, 0), Vector3.ZERO, "Throw"))
	_crank.add_child(Build.cyl(0.016, 0.10, red, Vector3(0.23, 0.10, 0), Vector3(0, 0, 90), 10, "Grip"))
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.64, FOLDED, 0.13)
	cs.shape = shape
	cs.position.y = FOLDED * 0.5
	add_child(cs)
	pose(FOLDED, 0.0)


## Height of the saddle over the foot, and how far the crank has turned (rad).
func pose(h: float, turn: float) -> void:
	height = clampf(h, 0.10, TALLEST)
	var half := (height - 0.03) * 0.5
	var out := sqrt(maxf(ARM * ARM - half * half, 0.0025))
	var tilt := atan2(half, out)
	var top := 0.015 + half * 2.0
	# two arms up from the foot, two down from the saddle, meeting at the screw
	_arms[0].transform = Transform3D(Basis(Vector3.BACK, tilt), Vector3(0, 0.015, 0))
	_arms[1].transform = Transform3D(Basis(Vector3.BACK, PI - tilt), Vector3(0, 0.015, 0))
	_arms[2].transform = Transform3D(Basis(Vector3.BACK, -tilt), Vector3(0, top, 0))
	_arms[3].transform = Transform3D(Basis(Vector3.BACK, PI + tilt), Vector3(0, top, 0))
	_saddle.position.y = top
	var mid := 0.015 + half
	_screw.position = Vector3(0, mid, 0)
	_screw.scale = Vector3(1, out * 2.0, 1)
	_crank.position = Vector3(out, mid, 0)
	_crank.rotation.x = turn
	turned = turn
