extends Carryable
## The wheel brace: a cranked bar with a socket. While it turns a nut, the van's
## TyreChange draws it on the nut and hides the one in your hand.

var _look: Node3D


func _init() -> void:
	item_name = "wheel brace"
	kind = "wheel_brace"
	mass = 2.0


func _ready() -> void:
	super._ready()
	_look = make_look()
	add_child(_look)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.26, 0.34, 0.17)      # thick: the drawn road lies 5.5 cm over the ground it rests on, and hid it
	cs.shape = shape
	cs.position = Vector3(0.12, 0.15, 0)
	add_child(cs)


## The socket at the origin, its bar along +X, the arm up along +Y.
static func make_look() -> Node3D:
	var steel := ToonMat.make(Color(0.62, 0.64, 0.67), 0.006, 0.4)
	var red := ToonMat.make(Color(0.86, 0.10, 0.10), 0.006)
	var n := Node3D.new()
	n.name = "Brace"
	n.add_child(Build.cyl(0.034, 0.07, steel, Vector3(0.035, 0, 0), Vector3(0, 0, 90), 10, "Socket"))
	n.add_child(Build.cyl(0.013, 0.20, steel, Vector3(0.14, 0, 0), Vector3(0, 0, 90), 8, "Bar"))
	n.add_child(Build.cyl(0.013, 0.32, steel, Vector3(0.24, 0.155, 0), Vector3.ZERO, 8, "Arm"))
	n.add_child(Build.cyl(0.020, 0.11, red, Vector3(0.24, 0.27, 0), Vector3.ZERO, 10, "Grip"))
	return n


func show_in_hand(on: bool) -> void:
	if _look != null and _look.visible != on:
		_look.visible = on
