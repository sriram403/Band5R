class_name BatteryPack
extends Carryable

## A spare set for the hand torch: two D cells (34 x 61 mm, true size) held
## together by a paper band. F while carrying it fits them (TorchFit).

const CELL_R := 0.017
const CELL_L := 0.0615


func _ready() -> void:
	item_name = "torch batteries"
	kind = "batteries"
	mass = 0.3
	for z in [-0.0175, 0.0175]:
		var c := make_cell()
		c.position = Vector3(0, CELL_R, z)
		add_child(c)
	add_child(Build.box(Vector3(0.016, 0.037, 0.072), ToonMat.make(Color(0.90, 0.90, 0.88), 0.0), Vector3(-0.004, 0.018, 0), Vector3.ZERO, "Band"))
	# the hand's margin round them: they are small, the reach for them is not
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.20, 0.12, 0.16)
	cs.shape = box
	cs.position = Vector3(0, 0.06, 0)
	add_child(cs)
	super._ready()


## One D cell lying along X, its + end at -X: black, a red end, a bright nub.
static func make_cell() -> Node3D:
	var n := Node3D.new()
	n.name = "Cell"
	var lie := Vector3(0, 0, 90)
	var tin := ToonMat.make(Color(0.78, 0.79, 0.80), 0.0)
	n.add_child(Build.cyl(CELL_R, CELL_L * 0.62, ToonMat.make(Color(0.12, 0.12, 0.13), 0.0), Vector3(CELL_L * 0.17, 0, 0), lie, 16, "Body"))
	n.add_child(Build.cyl(CELL_R, CELL_L * 0.32, ToonMat.make(Color(0.80, 0.09, 0.10), 0.0), Vector3(-CELL_L * 0.30, 0, 0), lie, 16, "PlusEnd"))
	n.add_child(Build.cyl(CELL_R * 0.92, CELL_L, tin, Vector3.ZERO, lie, 16, "Tin"))
	n.add_child(Build.cyl(0.005, 0.004, tin, Vector3(-CELL_L * 0.5 - 0.002, 0, 0), lie, 10, "Nub"))
	return n


## Small things are held up close, where you can see what they are.
func _hold_target(p) -> Vector3:
	if not p is PlayerRig:
		return super._hold_target(p)
	var xf: Transform3D = (p as PlayerRig).head.global_transform
	return xf * Vector3(0.13, -0.19, -0.48)
