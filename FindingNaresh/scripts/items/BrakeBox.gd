extends Carryable

## An open box of four brake discs with their callipers, from the town petrol station's shop. Held against a wheel of
## the van it fits one there (vehicle/BrakeKit.gd). How many are left is what the van has not got yet.

var _left: Array[Node3D] = []


func _ready() -> void:
	item_name = "box of brake discs"
	kind = "brake_kit"
	mass = 9.0
	add_to_group("brake_box")
	var card := ToonMat.make(Color(0.90, 0.90, 0.89), 0.006)
	var black := ToonMat.make(Color(0.13, 0.13, 0.15), 0.0)
	add_child(Build.box(Vector3(0.40, 0.02, 0.32), card, Vector3(0, -0.10, 0), Vector3.ZERO, "Bottom"))
	for s in [-1.0, 1.0]:
		add_child(Build.box(Vector3(0.40, 0.15, 0.012), card, Vector3(0, -0.035, s * 0.16), Vector3.ZERO, "Side"))
		add_child(Build.box(Vector3(0.012, 0.15, 0.32), card, Vector3(s * 0.20, -0.035, 0), Vector3.ZERO, "End"))
		add_child(Build.box(Vector3(0.404, 0.05, 0.013), ToonMat.make(BrakeKit.RED, 0.0), Vector3(0, -0.085, s * 0.1605), Vector3.ZERO, "Stripe"))
		var words := Build.label3d("BRAKE DISCS", Vector3(0, -0.012, s * 0.169), Vector3(0, 0.0 if s > 0.0 else 180.0, 0), 0.052, Color(0.08, 0.08, 0.09))
		words.outline_size = 0
		add_child(words)
	var steel := ToonMat.make(Color(0.93, 0.94, 0.96), 0.007, 0.6)
	for i in 4:
		var d := Node3D.new()
		d.name = "Disc%d" % i
		d.position = Vector3(-0.15 + i * 0.092, 0.105, 0.0)
		d.rotation.z = -0.10 + 0.06 * (i % 3)
		d.scale = Vector3.ONE * 0.95
		add_child(d)
		var inner := Node3D.new()
		inner.position.x = -0.085
		d.add_child(inner)
		BrakeKit.dress_disc(inner, 1.0, steel, black)
		d.add_child(Build.box(Vector3(0.05, 0.075, 0.12), ToonMat.make(BrakeKit.RED, 0.004), Vector3(0, 0.125, 0.06), Vector3(28, 0, 0), "Calliper"))
		_left.append(d)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.41, 0.22, 0.33)
	cs.shape = sh
	add_child(cs)
	super._ready()
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van != null and van.brakes != null:
		show_left(4 - van.brakes.count())


func show_left(n: int) -> void:
	for i in 4:
		_left[i].visible = i < n
	item_name = "box of brake discs" if n > 0 else "empty box"
	mass = 1.0 + n * 2.0
	_refresh_prompt()
