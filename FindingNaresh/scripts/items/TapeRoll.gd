extends Carryable

## A roll of strong tape, looted from the station's shop: the only thing that
## mends what a crash broke on the van (vehicle/VanDamage.gd). It does not run
## out. (No class_name: preload it.)


func _ready() -> void:
	item_name = "roll of tape"
	kind = "tape"
	mass = 0.3
	small = true
	in_hand = Vector3(0.19, -0.15, -0.58)
	angular_damp = 4.0
	# black cloth tape with a red label round its hole: told apart on the white mat and on the grey floor
	add_child(Build.cyl(0.080, 0.050, ToonMat.make(Color(0.13, 0.13, 0.15), 0.006), Vector3.ZERO, Vector3.ZERO, 24, "Tape"))
	add_child(Build.cyl(0.060, 0.053, ToonMat.make(Color(0.80, 0.08, 0.10), 0.0), Vector3.ZERO, Vector3.ZERO, 20, "Label"))
	add_child(Build.cyl(0.046, 0.0545, ToonMat.make(Color(0.93, 0.93, 0.94), 0.0), Vector3.ZERO, Vector3.ZERO, 16, "Core"))
	add_child(Build.cyl(0.039, 0.056, ToonMat.make(Color(0.05, 0.05, 0.06), 0.0), Vector3.ZERO, Vector3.ZERO, 16, "Hole"))
	add_child(Build.box(Vector3(0.05, 0.046, 0.003), ToonMat.make(Color(0.95, 0.95, 0.96), 0.004), Vector3(0.03, 0, 0.081), Vector3(0, 6, 0), "LooseEnd"))
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.08
	sh.height = 0.056
	cs.shape = sh
	add_child(cs)
	super._ready()


## Looked at, wherever it lies, it says what it is good for; in the hand its name is enough.
func label() -> String:
	return item_name + ": mends broken van parts" if holders.is_empty() else item_name
