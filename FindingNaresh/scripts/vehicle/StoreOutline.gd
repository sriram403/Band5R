extends Node3D
## Where the jack and the wheel brace hang, for whoever carries one: its own shape glows at its place on the inner side of
## the left back door, and is seen through the shut door (the user, List 15). Not while the thing still has a job at the
## wheel. A child of the thing's holder on the door, so it swings with it. (No class_name: preload it.)

const NEAR := 9.0                ## m from the van's back

var c: Camper
var kind := ""
var _t := 0.0


static func add(van: Camper, what: String) -> void:
	var n: Node3D = load("res://scripts/vehicle/StoreOutline.gd").new()
	n.name = "Outline"
	n.c = van
	n.kind = what
	n.visible = false
	VanStore.slot(van, what).add_child(n)


func _process(delta: float) -> void:
	var it := _carried()
	visible = it != null
	if it == null:
		return
	if get_child_count() == 0:
		_copy(it)
	_t += delta
	if kind != "jack":
		scale = Vector3.ONE * (1.0 + 0.05 * sin(_t * 4.0))


## The tool in the hands of somebody on foot at the van, its work done, its place empty.
func _carried() -> Carryable:
	var ty: Variant = c.tyre
	if ty == null or Plant.on("no_store_outline"):
		return null
	var it: Variant = ty.jack if kind == "jack" else ty.brace
	if not is_instance_valid(it) or (it as Carryable).holders.is_empty() or (it as Carryable).stowed_in != null:
		return null
	if c.tyre_flat and not (ty.hub == "wheel" and ty.nuts.max() <= 0.0):
		return null
	var p := (it as Carryable).holders[0] as Node3D
	return it if p != null and p.global_position.distance_to(global_position) < NEAR and c.stowed_item(get_parent()) == null else null


## White round red, so that it stands out on the white door and on its red band.
func _copy(it: Carryable) -> void:
	for n in it.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		var at := it.global_transform.affine_inverse() * m.global_transform
		# A jack taken from the ground may have its handle up. It hangs handle down.
		if kind == "jack" and m.get_parent().name == "Crank":
			var crank := m.get_parent() as Node3D
			at = Transform3D(Basis(Vector3.RIGHT, PI), crank.position) * m.transform
		for k in 2:
			var g := MeshInstance3D.new()
			g.mesh = m.mesh
			g.transform = at
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var mat := ToonMat.flat(Color.WHITE if k == 0 else Color(0.90, 0.06, 0.06))
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA      # drawn after the door
			mat.no_depth_test = true
			mat.render_priority = 10 + k
			mat.grow = k == 0
			mat.grow_amount = 0.018
			g.material_override = mat
			add_child(g)
