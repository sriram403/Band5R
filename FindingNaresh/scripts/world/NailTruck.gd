class_name NailTruck
extends TrafficCar
## The open truck with nails and fence boards that comes the other way before P2's house. An ordinary car of the road
## until NailLoad takes its wheel; never one of Traffic's own, so nobody sends it anywhere else.

var load_node: Node3D                ## what stands on the deck, until it comes off


func _init() -> void:
	name = "NailTruck"
	look = 2                         # KINDS: a truck
	mind = Mind.PASSIVE
	active = false


func _build() -> void:
	super._build()
	var steel := ToonMat.make(Color(0.55, 0.56, 0.59))
	for n: Node in get_children():       # no box: an open deck with low sides
		var m := n as Node3D
		if m is MeshInstance3D and (String(m.name).begins_with("Box") or String(m.name).begins_with("Band") or (m.position.z > 3.07 and m.position.y > 1.2)):
			remove_child(m)
			m.free()
	add_child(Build.box(Vector3(2.15, 0.14, 4.25), steel, Vector3(0, 1.0, 0.96), Vector3.ZERO, "Deck"))
	for x in [-1.05, 1.05]:
		add_child(Build.box(Vector3(0.05, 0.26, 4.25), ToonMat.make(Color(0.88, 0.88, 0.90)), Vector3(x, 1.2, 0.96), Vector3.ZERO, "SideBoard"))
	add_child(Build.box(Vector3(2.15, 0.9, 0.06), steel, Vector3(0, 1.5, -1.14), Vector3.ZERO, "HeadBoard"))


func _ready() -> void:
	super._ready()
	load_node = Node3D.new()
	load_node.name = "NailLoad"
	add_child(load_node)
	for k in 3:
		var c := Roadworks.crate(false)
		c.name = "Crate%d" % k
		c.position = Vector3([-0.45, 0.5, 0.45][k], 1.40, [-0.6, -0.55, 0.45][k])
		c.rotation.y = [0.1, -0.06, 0.2][k]
		load_node.add_child(c)
	for k in 9:
		load_node.add_child(Build.box(Vector3(0.15, 0.05, 1.9), Roadworks._wood(), Vector3(-0.7 + 0.17 * k, 1.12 + 0.055 * (k % 3), 2.0), Vector3(0, 2.0 * (k % 3 - 1), 0), "Board%d" % k))
	load_node.add_child(Build.box(Vector3(2.16, 0.02, 0.09), Roadworks._red(), Vector3(0, 1.74, 0.0), Vector3.ZERO, "Strap"))


func _kind() -> String:
	return "truck"
