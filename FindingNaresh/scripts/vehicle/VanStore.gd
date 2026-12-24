class_name VanStore
extends RefCounted

## Where small loose things live on the van: two open holders on its right flank, under the side window, each with
## its thing painted on the white board behind it. Outside, so a hand on foot never goes through the glass (the user,
## 2026-12-24). A stowed thing is out of the physics, so no crash shakes it out. Saved by TyreChange.slot_of / put_tool.

const AT := Vector3(1.187, 1.29, 0.10)       ## body frame: on the flank, the middle between the two boards
const PLACES := [["tape", "tape", -0.15], ["batteries", "batteries", 0.17]]     ## kind, its name, z along the flank


static func setup(van: Camper) -> void:
	var side := Node3D.new()
	side.name = "ToolTray"
	side.position = AT
	van._body_root.add_child(side)
	for e: Array in PLACES:
		_place(van, side, e[0], e[1], e[2])


## Small enough for a holder (the 26 kg box of batteries is a "batteries" too).
static func fits(kind: String, item) -> bool:
	return item != null and item.kind == kind and not item.two_handed


static func _place(van: Camper, side: Node3D, kind: String, said: String, z: float) -> void:
	var black := ToonMat.make(Color(0.10, 0.10, 0.11), 0.006)
	var white := ToonMat.make(Color(0.93, 0.93, 0.94), 0.006)
	side.add_child(Build.box(Vector3(0.012, 0.23, 0.26), white, Vector3(0, 0, z), Vector3.ZERO, "StoreSign"))
	_picture(side, kind, Vector3(0.009, 0, z), 1.0)
	var slot := Node3D.new()
	slot.name = "Store_" + kind
	if kind == "tape":                 # hung on a peg through its hole, flat against the board
		slot.position = Vector3(0.042, 0, z)
		slot.rotation_degrees.z = -90.0
		side.add_child(Build.cyl(0.014, 0.10, black, Vector3(0.05, 0, z), Vector3(0, 0, 90), 12, "Peg"))
		side.add_child(Build.box(Vector3(0.012, 0.05, 0.02), black, Vector3(0.10, 0.012, z), Vector3.ZERO, "PegEnd"))
	else:                              # stood in a small open box
		slot.position = Vector3(0.058, -0.10, z)
		side.add_child(Build.box(Vector3(0.10, 0.012, 0.16), black, Vector3(0.056, -0.108, z), Vector3.ZERO, "Floor"))
		side.add_child(Build.box(Vector3(0.010, 0.035, 0.16), black, Vector3(0.103, -0.092, z), Vector3.ZERO, "Lip"))
		for s: float in [-1.0, 1.0]:
			side.add_child(Build.box(Vector3(0.10, 0.035, 0.010), black, Vector3(0.056, -0.092, z + s * 0.077), Vector3.ZERO, "End"))
	side.add_child(slot)
	var a := Build.interact_area(Vector3(0.20, 0.34, 0.31), AT + Vector3(0.07, 0, z), said, func(p): van._take_from(p, slot), "StoreArea_" + kind)
	a.set_meta("see_through", true)
	a.set_meta("prompt_fn", func(p) -> String:
		return "Take the " + said if p.seat == null and van.stowed_item(slot) != null else "")
	a.set_meta("blocked_fn", func() -> String:
		return "" if van.stowed_item(slot) != null else "The %s goes here" % said)
	a.set_meta("held_prompt_fn", func(_p, item) -> String:
		return "Put the %s away" % said if fits(kind, item) and van.stowed_item(slot) == null else "")
	a.set_meta("held_action", func(_p, item, _dt: float, first: bool):
		if first and fits(kind, item) and van.stowed_item(slot) == null:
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
