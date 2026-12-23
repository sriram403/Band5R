extends Carryable

## A loose rock, fist and a half big: picked up and thrown like anything else.
## Heavy enough to go through a window. (No class_name: preload it.)


static func create(size := 1.0, turn := 0.0) -> Carryable:
	var r: Carryable = (load("res://scripts/items/Rock.gd") as GDScript).new()
	r.item_name = "rock"
	r.kind = "rock"
	r.mass = 2.4 * size
	r.angular_damp = 3.0
	var m := SphereMesh.new()       # few sides: a lump, not a ball
	m.radius = 0.11 * size
	m.height = 0.22 * size
	m.radial_segments = 7
	m.rings = 3
	r.add_child(Build.node(m, ToonMat.make(Color(0.40, 0.41, 0.44), 0.008),
		Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(1.25, 0.8, 1.0)), Vector3.ZERO), "Lump"))
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()      # flat-sided, so it stays where it lies
	sh.size = Vector3(0.22, 0.15, 0.18) * size
	cs.shape = sh
	r.add_child(cs)
	return r
