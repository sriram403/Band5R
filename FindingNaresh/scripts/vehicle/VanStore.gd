class_name VanStore
extends RefCounted

## Where small loose things live inside the van: an open tray on the cupboard behind the passenger's seat, at the
## side window. Each place holds one thing and has its picture painted behind it, and again outside under the window.
## A stowed thing is out of the physics, so no crash shakes it out. Saved by TyreChange.slot_of / put_tool.

const AT := Vector3(0.90, 1.50, 0.10)        ## body frame: the middle of the tray's floor
const PLACES := [["tape", "tape", -0.15], ["batteries", "batteries", 0.17]]     ## kind, its name, z along the tray


static func setup(van: Camper) -> void:
	var black := ToonMat.make(Color(0.10, 0.10, 0.11), 0.006)
	var white := ToonMat.make(Color(0.93, 0.93, 0.94), 0.006)
	var tray := Node3D.new()
	tray.name = "ToolTray"
	tray.position = AT
	van._body_root.add_child(tray)
	tray.add_child(Build.box(Vector3(0.30, 0.02, 0.68), black, Vector3.ZERO, Vector3.ZERO, "Floor"))
	for s: float in [-1.0, 1.0]:
		tray.add_child(Build.box(Vector3(0.30, 0.10, 0.02), black, Vector3(0, 0.05, s * 0.33), Vector3.ZERO, "End"))
	tray.add_child(Build.box(Vector3(0.02, 0.10, 0.02), black, Vector3(0, 0.05, 0.01), Vector3.ZERO, "Divider"))
	tray.add_child(Build.box(Vector3(0.02, 0.05, 0.68), black, Vector3(0.14, 0.03, 0), Vector3.ZERO, "Lip"))
	tray.add_child(Build.box(Vector3(0.02, 0.46, 0.68), white, Vector3(-0.15, 0.23, 0), Vector3.ZERO, "Board"))
	for e: Array in PLACES:
		_place(van, tray, e[0], e[1], e[2])


static func _place(van: Camper, tray: Node3D, kind: String, said: String, z: float) -> void:
	var slot := Node3D.new()
	slot.name = "Store_" + kind
	slot.position = Vector3(0.0, 0.085, z)
	slot.rotation_degrees.z = -60.0                # leaning back, its face to the window
	tray.add_child(slot)
	_picture(tray, kind, Vector3(-0.137, 0.33, z), 1.0)
	var white := ToonMat.make(Color(0.93, 0.93, 0.94), 0.006)
	van._body_root.add_child(Build.box(Vector3(0.012, 0.23, 0.26), white, AT + Vector3(0.287, -0.21, z), Vector3.ZERO, "StoreSign"))
	_picture(van._body_root, kind, AT + Vector3(0.296, -0.21, z), 1.0)
	var a := Build.interact_area(Vector3(0.24, 0.92, 0.31), AT + Vector3(0.40, 0.12, z), said, func(p): van._take_from(p, slot), "StoreArea_" + kind)
	a.set_meta("see_through", true)
	a.set_meta("prompt_fn", func(p) -> String:
		return "Take the " + said if p.seat == null and van.stowed_item(slot) != null else "")
	a.set_meta("blocked_fn", func() -> String:
		return "" if van.stowed_item(slot) != null else "The %s goes here" % said)
	a.set_meta("held_prompt_fn", func(_p, item) -> String:
		return "Put the %s away" % said if item.kind == kind and van.stowed_item(slot) == null else "")
	a.set_meta("held_action", func(_p, item, _dt: float, first: bool):
		if first and item.kind == kind and van.stowed_item(slot) == null:
			item.stow(slot)
			Sfx.play3d("latch", slot.global_position, -6.0))
	van._body_root.add_child(a)


## Painted shape of the thing, facing out (+X).
static func _picture(to: Node3D, kind: String, at: Vector3, k: float) -> void:
	var ink := ToonMat.make(Color(0.08, 0.08, 0.09), 0.0)
	var paper := ToonMat.make(Color(0.93, 0.93, 0.94), 0.0)
	if kind == "tape":
		to.add_child(Build.cyl(0.085 * k, 0.006, ink, at, Vector3(0, 0, 90), 28, "Picture"))
		to.add_child(Build.box(Vector3(0.006, 0.035, 0.11) * k, ink, at + Vector3(0, -0.0675, -0.055) * k, Vector3.ZERO, "Picture"))
		to.add_child(Build.cyl(0.040 * k, 0.010, paper, at, Vector3(0, 0, 90), 24, "Picture"))
		return
	for s: float in [-1.0, 1.0]:
		to.add_child(Build.box(Vector3(0.006, 0.13, 0.055) * k, ink, at + Vector3(0, -0.01, s * 0.04) * k, Vector3.ZERO, "Picture"))
		to.add_child(Build.box(Vector3(0.006, 0.02, 0.025) * k, ink, at + Vector3(0, 0.065, s * 0.04) * k, Vector3.ZERO, "Picture"))


static func slot(van: Camper, kind: String) -> Node3D:
	return van._body_root.get_node_or_null("ToolTray/Store_" + kind) as Node3D
