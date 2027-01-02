class_name HouseInterior
extends Node3D

## Opening house, built at local ground level. The front is +Z. The stairs
## climb along the right-hand wall from the front toward the back, with clear
## floor at their foot, railings round the stairwell and a wide step-off at
## the top; the upstairs window faces the lane so P2 can see the arriving van.

var front_open := false
var shed_open := false
var gate_open := false              ## the gate in the yard's fence, to the wood (BigWood)
var shed := Vector3(8.5, 0, 0)     ## the middle of the shed's floor in the house's frame; set before the house is built
var drawer_open := false
var journal_taken := false
var battery_pack: BatteryPack
var fuel_can: FuelCan
var coolant_jug: CoolantJug
var drum: FuelSource
var _decor: Node3D                 ## the still parts, joined into a few meshes
var _swings := {}                  ## door name -> the tween turning it
var _settling: Array = []          ## doors at rest, not solid yet

const WHITE := Color(0.90, 0.90, 0.92)
const COAL := Color(0.17, 0.17, 0.19)
const RED := Color(0.80, 0.07, 0.06)
const WALL_H := 6.2
const HOME_FUEL := 10.0             ## L left in the drum: half a can. A full one is found at a fuel station (List 13 no. 7)


func _ready() -> void:
	_build()


func _part(size: Vector3, pos: Vector3, color: Color, nm: String) -> StaticBody3D:
	var part := Build.solid_box(size, _mat(color), pos, Vector3.ZERO, nm)
	add_child(part)
	return part


func _build() -> void:
	var wall := WHITE
	var inside := Color(0.66, 0.66, 0.69)
	var wood := Color(0.34, 0.34, 0.37)
	_decor = Node3D.new()
	_decor.name = "Decor"
	add_child(_decor)
	_shell(inside)
	_build_stairs(inside, wood, wall)
	_outside()
	_downstairs()
	_upstairs()
	# the front door opens outward: nobody stands in its way in the narrow hall
	_door("FrontDoor", "Front door", Vector3(-0.64, 0.02, 4.02), 1.28, 2.32, 1.0, -108.0,
		func(): front_open = not front_open)
	# Kitchen drawer reveals a physical packet that can be carried and fitted.
	_part(Vector3(2.8, 1.0, 0.85), Vector3(-3.0, 0.5, -2.7), wood, "KitchenCounter")
	_build_drawer()
	# Shed: an enclosed workspace with a door on its front face.
	var shed_wall := Color(0.74, 0.75, 0.77)
	_part(Vector3(5.2, 0.25, 6.2), shed + Vector3(0, -0.1, 0), Color(0.52, 0.53, 0.55), "ShedFloor")
	_part(Vector3(5.2, 0.25, 6.2), shed + Vector3(0, 3.25, 0), Color(0.37, 0.39, 0.44), "ShedRoof")
	for x in [-2.5, 2.5]:
		_part(Vector3(0.25, 3.2, 6.1), shed + Vector3(x, 1.6, 0), shed_wall, "ShedSide")
	_part(Vector3(5.2, 3.2, 0.25), shed + Vector3(0, 1.6, -3), shed_wall, "ShedBack")
	for x in [-1.8, 1.8]:
		_part(Vector3(1.5, 3.2, 0.25), shed + Vector3(x, 1.6, 3), Color(0.86, 0.87, 0.88), "ShedFront")
	# a pair of doors that fold right back against the front, wide enough for a can
	_part(Vector3(2.1, 0.6, 0.23), shed + Vector3(0, 2.82, 3), wood, "ShedLintel")
	for side in [1.0, -1.0]:
		_door("ShedDoor" if side > 0.0 else "ShedDoorRight", "Shed door", shed + Vector3(-side * 1.04, 0.05, 3.17), 1.03, 2.44, side, -side * 160.0,
			func(): shed_open = not shed_open)
	P2Garage.build(self, shed)
	preload("res://scripts/items/TapeRoll.gd").lay(self, get_node("Garage") as Node3D, Vector3(1.98, 0.69, -0.72), "GarageTape")      # on the lower shelf
	WinterStore.build(self, shed)
	_wood_gate()
	_lamp(shed + P2Garage.LAMP_AT + Vector3.DOWN * 0.16, 1.5, 4.2)
	_lamp(shed + P2Garage.BENCH_LAMP_AT + Vector3(0.1, -0.06, 0), 0.6, 1.7)
	Build.join(_decor)
	_show_doors(true)
	drum = FuelSource.new()
	drum.name = "FuelDrum"
	add_child(drum)
	drum.position = shed + Vector3(0, 0, -1.7)
	fuel_can = FuelCan.create(0.0)
	fuel_can.name = "HouseFuelCan"
	add_child(fuel_can)
	fuel_can.position = shed + P2Garage.CAN_AT
	fuel_can.rotation_degrees.y = 28.0
	coolant_jug = CoolantJug.new()
	coolant_jug.name = "HouseCoolantJug"
	coolant_jug.litres = CoolantJug.CAPACITY * 0.5
	add_child(coolant_jug)
	coolant_jug.position = shed + P2Garage.JUG_AT
	coolant_jug.rotation_degrees.y = -62.0


func to_dict() -> Dictionary:
	return {"front_open": front_open, "shed_open": shed_open, "gate_open": gate_open,
		"drawer_open": drawer_open, "drum_litres": drum.litres, "journal_taken": journal_taken,
		"snow": get_node("SnowYard").to_dict() if has_node("SnowYard") else {}}


func from_dict(d: Dictionary) -> void:
	front_open = bool(d.get("front_open", false))
	shed_open = bool(d.get("shed_open", false))
	gate_open = bool(d.get("gate_open", false))
	drawer_open = bool(d.get("drawer_open", false))
	drum.litres = float(d.get("drum_litres", drum.litres))
	journal_taken = bool(d.get("journal_taken", false))
	_show_journal()
	_show_doors(true)
	if has_node("SnowYard"):
		get_node("SnowYard").from_dict(d.get("snow", {}))
	if drawer_open:
		get_node("BatteryDrawer").position.z = DRAWER_OUT
		_retire_drawer_handle()
		# a save made before they were taken still has them in the drawer
		battery_pack = get_tree().current_scene.find_child("HouseBatteries", true, false) as BatteryPack


## The counter's top row of drawers. The middle one is real: a box with sides
## and a floor that slides out on E, the batteries lying in it among the usual.
const DRAWER_IN := -2.25          ## z of its front, shut and ...
const DRAWER_OUT := -1.78         ## ... pulled out
const DRAWER_S := 0.5             ## s to slide


func _build_drawer() -> void:
	var white := ToonMat.make(Color(0.88, 0.88, 0.87))
	var inner := ToonMat.make(Color(0.72, 0.72, 0.72))
	var dark := ToonMat.make(Color(0.15, 0.15, 0.17))
	var drawer := Node3D.new()
	drawer.name = "BatteryDrawer"
	drawer.position = Vector3(-3.0, 0.82, DRAWER_IN)
	add_child(drawer)
	drawer.add_child(Build.box(Vector3(0.85, 0.24, 0.03), white, Vector3.ZERO, Vector3.ZERO, "Front"))
	drawer.add_child(Build.box(Vector3(0.78, 0.02, 0.48), inner, Vector3(0, -0.095, -0.255), Vector3.ZERO, "Tray"))
	for x in [-0.385, 0.385]:
		drawer.add_child(Build.box(Vector3(0.018, 0.15, 0.48), white, Vector3(x, -0.03, -0.255), Vector3.ZERO, "Side"))
	drawer.add_child(Build.box(Vector3(0.752, 0.13, 0.018), white, Vector3(0, -0.02, -0.486), Vector3.ZERO, "Back"))
	# what else lives in it: a folded bill, a screwdriver, matches (no roll of tape: it looked like the one to take)
	drawer.add_child(Build.box(Vector3(0.15, 0.004, 0.21), white, Vector3(0.25, -0.082, -0.18), Vector3(0, 14, 0), "Bill"))
	drawer.add_child(Build.cyl(0.013, 0.09, dark, Vector3(0.22, -0.066, -0.30), Vector3(0, 0, 90), 10, "DriverGrip"))
	drawer.add_child(Build.cyl(0.004, 0.10, inner, Vector3(0.315, -0.066, -0.30), Vector3(0, 0, 90), 8, "DriverShaft"))
	drawer.add_child(Build.box(Vector3(0.055, 0.016, 0.036), dark, Vector3(-0.17, -0.077, -0.30), Vector3(0, 25, 0), "Matches"))
	# a clean white cloth under the batteries, so the eye finds them
	drawer.add_child(Build.box(Vector3(0.20, 0.003, 0.17), _mat(Color(0.97, 0.97, 0.97)), Vector3(0, -0.0835, BATTERIES_IN_DRAWER), Vector3(0, 9, 0), "Cloth"))
	_drawer_pull(drawer, Vector3(0, 0.02, 0.03), dark)
	# its neighbours and the cupboard doors below, on the counter's face
	for x in [-0.91, 0.91]:
		var at := Vector3(-3.0 + x, 0.82, DRAWER_IN)
		add_child(Build.box(Vector3(0.85, 0.24, 0.03), white, at, Vector3.ZERO, "DrawerFront"))
		_drawer_pull(self, at + Vector3(0, 0.02, 0.03), dark)
	for x in [-0.91, 0.0, 0.91]:
		add_child(Build.box(Vector3(0.85, 0.55, 0.03), white, Vector3(-3.0 + x, 0.385, DRAWER_IN), Vector3.ZERO, "CupboardDoor"))
		_drawer_pull(self, Vector3(-3.0 + x, 0.59, DRAWER_IN + 0.03), dark)
	add_child(Build.interact_area(Vector3(1.1, 0.55, 0.5), Vector3(-3.0, 0.85, -1.92),
		"Open kitchen drawer", func(_p):
			if drawer_open:
				return
			drawer_open = true
			_retire_drawer_handle()
			_place_batteries()
			Sfx.play3d("click", drawer.global_position, -8.0)
			create_tween().tween_method(_slide_drawer, DRAWER_IN, DRAWER_OUT, DRAWER_S).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC),
		"DrawerHandle"))


func _drawer_pull(root: Node3D, at: Vector3, mat: Material) -> void:
	root.add_child(Build.box(Vector3(0.18, 0.018, 0.018), mat, at + Vector3(0, 0, 0.012), Vector3.ZERO, "Pull"))
	for x in [-0.07, 0.07]:
		root.add_child(Build.box(Vector3(0.014, 0.014, 0.03), mat, at + Vector3(x, 0, -0.005), Vector3.ZERO, "PullFoot"))


## The batteries ride out with the drawer, until somebody has them.
func _slide_drawer(z: float) -> void:
	(get_node("BatteryDrawer") as Node3D).position.z = z
	if is_instance_valid(battery_pack) and battery_pack.freeze and battery_pack.holders.is_empty():
		battery_pack.position.z = z + BATTERIES_IN_DRAWER


## An open drawer has nothing more to offer, and its handle zone would sit over
## the batteries in the tray: switch it off so you aim straight at them.
func _retire_drawer_handle() -> void:
	var handle := get_node("DrawerHandle") as Area3D
	handle.collision_layer = 0
	handle.set_meta("prompt", "")


const BATTERIES_IN_DRAWER := -0.37   ## m behind the drawer's front: nearer, and the front hides them from who stands there


## The spare cells lie in the pulled-out drawer tray, held there until picked up.
func _place_batteries() -> void:
	battery_pack = BatteryPack.new()
	battery_pack.name = "HouseBatteries"
	battery_pack.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	battery_pack.freeze = true
	add_child(battery_pack)
	battery_pack.position = Vector3(-3.0, 0.7385, DRAWER_IN + BATTERIES_IN_DRAWER)
	battery_pack.rotation_degrees.y = 17.0
	battery_pack.reset_physics_interpolation()


## A door leaf on its hinge: panels, a handle on both faces and a use zone that
## moves with it. `side` +1: hinged on its left, seen from outside.
func _door(nm: String, label: String, hinge: Vector3, w: float, h: float, side: float, swing: float, toggle: Callable) -> void:
	var leaf := StaticBody3D.new()
	leaf.name = nm
	leaf.position = hinge
	leaf.set_meta("swing", swing)
	add_child(leaf)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(w, h, 0.06)
	cs.shape = shape
	cs.position = Vector3(side * w * 0.5, h * 0.5, 0)
	leaf.add_child(cs)
	var dark := _mat(COAL)
	var trim := _mat(Color(0.30, 0.30, 0.33))
	var steel := _mat(Color(0.75, 0.76, 0.79))
	leaf.add_child(Build.box(shape.size, dark, cs.position, Vector3.ZERO, "Leaf"))
	for z in [-1.0, 1.0]:
		for y in [0.27, 0.73]:
			leaf.add_child(Build.box(Vector3(w - 0.34, h * 0.36, 0.02), trim, Vector3(side * w * 0.5, h * y, z * 0.035), Vector3.ZERO, "Panel"))
		leaf.add_child(Build.box(Vector3(0.06, 0.2, 0.015), steel, Vector3(side * (w - 0.09), 1.04, z * 0.036), Vector3.ZERO, "Plate"))
		leaf.add_child(Build.box(Vector3(0.03, 0.03, 0.07), steel, Vector3(side * (w - 0.09), 1.08, z * 0.075), Vector3.ZERO, "HandleStem"))
		leaf.add_child(Build.box(Vector3(0.15, 0.026, 0.026), steel, Vector3(side * (w - 0.14), 1.08, z * 0.112), Vector3.ZERO, "HandleBar"))
	for y in [0.25, h - 0.25]:
		leaf.add_child(Build.cyl(0.018, 0.14, steel, Vector3(0, y, 0.035), Vector3.ZERO, 8, "Hinge"))
	Build.join(leaf)
	# a little past the free edge: the crack between a pair of doors gave no prompt
	var zone := Build.interact_area(Vector3(w + 0.06, h, 0.36), cs.position + Vector3(side * 0.03, 0, 0), "Open " + label.to_lower(), func(_p):
		toggle.call()
		_show_doors(), "Handle")
	leaf.add_child(zone)


## The garden gate to the wood: pale boards on a Z frame, a small bell on its top rail that rings when it swings.
func _wood_gate() -> void:
	var w := BigWood.GATE_W
	var inv := transform.affine_inverse()
	var hinge := inv * BigWood.at(BigWood.GATE - Vector2(w * 0.5, 0), 0.10)
	var leaf := StaticBody3D.new()
	leaf.name = "WoodGate"
	leaf.position = hinge
	leaf.set_meta("swing", 104.0)       # away from the yard, into the wood
	add_child(leaf)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(w, 1.9, 0.07)
	cs.shape = shape
	cs.position = Vector3(w * 0.5, 0.95, 0)
	leaf.add_child(cs)
	var pale := _mat(Color(0.86, 0.87, 0.89))
	var dark := _mat(COAL)
	for k in 7:
		leaf.add_child(Build.box(Vector3(0.17, 1.62 + 0.10 * sin(PI * (k + 0.5) / 7.0), 0.03), pale, Vector3(0.12 + k * 0.21, 0.86, 0.0), Vector3.ZERO, "Board"))
	for y in [0.30, 1.35]:
		leaf.add_child(Build.box(Vector3(w - 0.06, 0.11, 0.04), dark, Vector3(w * 0.5, y, -0.035), Vector3.ZERO, "Rail"))
	leaf.add_child(Build.box(Vector3(1.68, 0.10, 0.04), dark, Vector3(w * 0.5, 0.825, -0.036), Vector3(0, 0, 37), "Brace"))
	leaf.add_child(Build.box(Vector3(0.05, 0.20, 0.06), _mat(RED), Vector3(w - 0.12, 1.06, 0.045), Vector3.ZERO, "Latch"))
	leaf.add_child(Build.cyl(0.055, 0.09, _mat(Color(0.75, 0.76, 0.79)), Vector3(w * 0.5, 1.80, 0.0), Vector3.ZERO, 10, "Bell"))
	Build.join(leaf)
	leaf.add_child(Build.interact_area(Vector3(w + 0.06, 1.9, 0.40), cs.position, "Open gate", func(_p):
		gate_open = not gate_open
		_show_doors()
		Sfx.play3d("bell", leaf.to_global(Vector3(w * 0.5, 1.8, 0)), -6.0, 0.05, 1.5), "Handle"))


## Doors and their prompts follow the open/closed state; `now` puts them there
## at once (a loaded save), otherwise they swing on their hinges.
func _show_doors(now := false) -> void:
	for row in [["FrontDoor", front_open, "front door"], ["ShedDoor", shed_open, "shed door"], ["ShedDoorRight", shed_open, "shed door"], ["WoodGate", gate_open, "gate"]]:
		var door := get_node(row[0]) as StaticBody3D
		var open: bool = row[1]
		var to: float = deg_to_rad(float(door.get_meta("swing"))) if open else 0.0
		door.get_node("Handle").set_meta("prompt", ("Close " if open else "Open ") + row[2])
		if _swings.has(door.name):
			(_swings[door.name] as Tween).kill()
			_swings.erase(door.name)
		if now:
			door.rotation.y = to
			door.reset_physics_interpolation()
			door.collision_layer = 1
			continue
		if is_equal_approx(door.rotation.y, to):
			continue
		# it passes anyone in its way while it moves, and is solid again at rest
		door.collision_layer = 0
		var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		_swings[door.name] = tw
		tw.tween_property(door, "rotation:y", to, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(func():
			_swings.erase(door.name)
			_settling.append(door))
		if row[0] != "ShedDoorRight":
			Sfx.play3d("door_open" if open else "door_close", door.global_position + Vector3.UP, -6.0)


## A door that has stopped turns solid once nobody stands in it.
func _physics_process(_dt: float) -> void:
	for door in _settling.duplicate():
		if _swings.has(door.name):
			_settling.erase(door)
			continue
		var cs := door.get_child(0) as CollisionShape3D
		for ch in door.get_children():
			if ch is CollisionShape3D:
				cs = ch
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = cs.shape
		q.transform = cs.global_transform
		q.collision_mask = 2
		if get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			door.collision_layer = 1
			_settling.erase(door)


func _mat(c: Color) -> StandardMaterial3D:
	return ToonMat.make(c, 0.0)


## A still block of the house or its furniture; solid ones block the way.
func _block(size: Vector3, pos: Vector3, c: Color, solid := false, rot := Vector3.ZERO, nm := "Block") -> void:
	_decor.add_child(Build.solid_box(size, _mat(c), pos, rot, nm) if solid else Build.box(size, _mat(c), pos, rot, nm))


## One outer wall, in pieces that meet edge to edge and never overlap (two faces
## in one plane flicker). `cols`: [from, to, [[hole bottom, hole top], ...]].
func _wall(along_x: bool, at: float, cols: Array, nm: String) -> void:
	for c in cols:
		var y := -0.04
		for hole in c[2] + [[WALL_H, WALL_H]]:
			if hole[0] > y + 0.001:
				var w: float = c[1] - c[0]
				var mid: float = (c[0] + c[1]) * 0.5
				var h: float = hole[0] - y
				_block(Vector3(w, h, 0.3) if along_x else Vector3(0.3, h, w),
					Vector3(mid, y + h * 0.5, at) if along_x else Vector3(at, y + h * 0.5, mid), WHITE, true, Vector3.ZERO, nm)
			y = hole[1]


## Frame, bars, sill and glass of a window; `n` points outside, `mid` is on the
## wall's middle plane. No glass in the one P2 watches the lane from.
func _window(mid: Vector3, w: float, h: float, n: Vector3, glass := true) -> void:
	var win := Node3D.new()
	win.name = "Window"
	win.position = mid
	win.rotation.y = atan2(n.x, n.z)
	_decor.add_child(win)
	var trim := _mat(Color(0.36, 0.36, 0.39))
	for face in [-1.0, 1.0]:
		for sx in [-1.0, 1.0]:
			win.add_child(Build.box(Vector3(0.1, h + 0.2, 0.05), trim, Vector3(sx * (w * 0.5 + 0.045), 0, face * 0.17), Vector3.ZERO, "Side"))
		win.add_child(Build.box(Vector3(w, 0.1, 0.05), trim, Vector3(0, h * 0.5 + 0.045, face * 0.17), Vector3.ZERO, "Head"))
		win.add_child(Build.box(Vector3(w + 0.3, 0.06, 0.2), trim, Vector3(0, -h * 0.5 - 0.02, face * 0.24), Vector3.ZERO, "Sill"))
	# curtains drawn back, inside
	for sx in [-1.0, 1.0]:
		win.add_child(Build.box(Vector3(0.26, h + 0.3, 0.07), _mat(Color(0.52, 0.52, 0.56)), Vector3(sx * (w * 0.5 + 0.2), 0, -0.25), Vector3.ZERO, "Curtain"))
	win.add_child(Build.box(Vector3(w + 0.9, 0.035, 0.035), _mat(COAL), Vector3(0, h * 0.5 + 0.19, -0.25), Vector3.ZERO, "CurtainRod"))
	if not glass:
		return
	win.add_child(Build.box(Vector3(0.05, h, 0.05), trim, Vector3.ZERO, Vector3.ZERO, "BarV"))
	win.add_child(Build.box(Vector3(w, 0.05, 0.045), trim, Vector3(0, h * 0.12, 0), Vector3.ZERO, "BarH"))
	var pane := StandardMaterial3D.new()
	pane.albedo_color = Color(0.78, 0.82, 0.87, 0.2)
	pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pane.roughness = 0.2
	win.add_child(Build.solid_box(Vector3(w, h, 0.012), pane, Vector3.ZERO, Vector3.ZERO, "Glass"))
	# lamplight in the glass, by day too; one-sided, so from inside you look out clear
	var sheet := QuadMesh.new()
	sheet.size = Vector2(w, h)
	win.add_child(Build.node(sheet, _window_glow(), Transform3D(Basis(), Vector3(0, 0, 0.012)), "Glow"))


static var _glow_mat: StandardMaterial3D = null

static func _window_glow() -> StandardMaterial3D:
	if _glow_mat == null:
		_glow_mat = StandardMaterial3D.new()
		_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glow_mat.albedo_color = Color(1.0, 0.76, 0.44, 0.42)
		_glow_mat.render_priority = 1
	return _glow_mat


## Lamp cloth and bulbs, lit from within.
static func _shade_mat() -> StandardMaterial3D:
	return ToonMat.make(Color(0.96, 0.86, 0.70), 0.0, 0.9, Color(0.62, 0.42, 0.22))


static func _bulb_mat() -> StandardMaterial3D:
	return ToonMat.make(Color(1, 0.95, 0.85), 0.0, 0.9, Color(1, 0.9, 0.7))


## A cloth shade, wider at the bottom. It throws no shadow: the bulb is in it.
static func shade(r: float, h: float, at: Vector3) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r * 0.62
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 20
	m.rings = 1
	var mi := Build.node(m, _shade_mat(), Transform3D(Basis(), at), "LampShade")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## A lamp hanging from the ceiling at height `top`; `at` is the middle of its shade.
func _pendant(at: Vector3, top: float, r := 0.22) -> void:
	_decor.add_child(Build.cyl(0.055, 0.03, _mat(COAL), Vector3(at.x, top - 0.015, at.z), Vector3.ZERO, 12, "CeilingRose"))
	_decor.add_child(Build.cyl(0.008, top - at.y, _mat(COAL), Vector3(at.x, (top + at.y) * 0.5, at.z), Vector3.ZERO, 6, "Cord"))
	_decor.add_child(shade(r, r * 0.95, at))


## A room's light. Without a shadow a light goes through walls: its reach ends
## before the ground outside (t_l5_homes measures it). Only the one over the
## kitchen table has a shadow.
func _lamp(at: Vector3, energy: float, reach: float, shadow := false) -> void:
	var l := OmniLight3D.new()
	l.shadow_enabled = shadow
	l.distance_fade_shadow = 30.0
	l.name = "RoomLight"
	l.position = at
	l.light_color = Color(1.0, 0.80, 0.56)      # warm white, about 2800 K
	l.light_energy = energy
	l.omni_range = reach
	l.distance_fade_enabled = true
	l.distance_fade_begin = 60.0
	l.distance_fade_length = 20.0
	add_child(l)


## Floor, four walls with real window openings, ceiling and pitched roof.
func _shell(inside: Color) -> void:
	_block(Vector3(10.4, 0.35, 8.4), Vector3(0, -0.18, 0), inside, true, Vector3.ZERO, "GroundFloor")
	_wall(true, 4.0, [[-4.95, -3.35, []], [-3.35, -1.65, [[1.05, 2.3], [3.9, 5.4]]], [-1.65, -0.74, []],
		[-0.74, 0.74, [[-0.04, 2.42]]], [0.74, 1.75, []], [1.75, 3.25, [[1.05, 2.3], [4.2, 5.4]]], [3.25, 4.95, []]], "FrontWall")
	_wall(true, -4.0, [[-4.95, -4.1, []], [-4.1, -2.7, [[1.5, 2.5], [4.5, 5.55]]], [-2.7, 4.95, []]], "BackWall")
	_wall(false, -5.1, [[-4.15, -0.9, []], [-0.9, 0.4, [[4.2, 5.4]]], [0.4, 1.0, []], [1.0, 2.2, [[1.2, 2.3]]], [2.2, 4.15, []]], "SideWall")
	_wall(false, 5.1, [[-4.15, 4.15, []]], "SideWall")
	_block(Vector3(10.3, 0.2, 8.1), Vector3(0, 6.24, 0), WHITE, true, Vector3.ZERO, "Ceiling")
	_window(Vector3(-2.5, 1.675, 4), 1.7, 1.25, Vector3.BACK)
	_window(Vector3(-2.5, 4.65, 4), 1.7, 1.5, Vector3.BACK, false)
	_window(Vector3(2.5, 1.675, 4), 1.5, 1.25, Vector3.BACK)
	_window(Vector3(2.5, 4.8, 4), 1.5, 1.2, Vector3.BACK)
	_window(Vector3(-3.4, 2.0, -4), 1.4, 1.0, Vector3.FORWARD)
	_window(Vector3(-3.4, 5.025, -4), 1.4, 1.05, Vector3.FORWARD)
	_window(Vector3(-5.1, 4.8, -0.25), 1.3, 1.2, Vector3.LEFT)
	_window(Vector3(-5.1, 1.75, 1.6), 1.2, 1.1, Vector3.LEFT)
	# the front door's frame, in the wall
	for x in [-0.695, 0.695]:
		_block(Vector3(0.09, 2.42, 0.34), Vector3(x, 1.2, 4.0), Color(0.55, 0.55, 0.58), true, Vector3.ZERO, "DoorPost")
	_block(Vector3(1.3, 0.07, 0.34), Vector3(0, 2.385, 4.0), Color(0.55, 0.55, 0.58), false, Vector3.ZERO, "DoorHead")


## What P1 sees of it from the flat tyre, 250 m off and 45 m lower (the user, 2027-01-02): the smoke over the trees and a
## lit attic window. The storeys below lie behind the brow; BigWood.in_gap keeps the trees between away.
func _seen_from_below(rise: float) -> void:
	_block(Vector3(2.5, 1.9, 2.6), Vector3(-2.9, WALL_H + 1.25, 2.3), WHITE, false, Vector3.ZERO, "Dormer")
	var dr := Node3D.new()
	dr.position = Vector3(-2.9, WALL_H + 2.2, 2.1)
	dr.rotation_degrees.y = 90.0
	_decor.add_child(dr)
	HomeYard.roof(dr, Vector3.ZERO, 2.8, 2.5, 0.25)
	var at := Vector3(-2.9, WALL_H + 1.35, 3.62)
	var lit := ToonMat.make(Color(1.0, 0.80, 0.48), 0.0, 0.9, Color(1.0, 0.62, 0.25) * 1.6)
	_block(Vector3(1.9, 1.5, 0.05), at, Color(0.36, 0.36, 0.39), false, Vector3.ZERO, "AtticFrame")
	_decor.add_child(Build.box(Vector3(1.7, 1.3, 0.05), lit, at + Vector3(0, 0, 0.02), Vector3.ZERO, "AtticLight"))
	_decor.add_child(Build.box(Vector3(0.06, 1.3, 0.05), _mat(Color(0.36, 0.36, 0.39)), at + Vector3(0, 0, 0.04), Vector3.ZERO, "AtticBar"))
	_decor.add_child(Build.box(Vector3(1.7, 0.06, 0.05), _mat(Color(0.36, 0.36, 0.39)), at + Vector3(0, 0.1, 0.04), Vector3.ZERO, "AtticBar"))
	# its shine in the cold air: only from afar, where the pane itself is a few dots
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.70, 0.34, 0.85))
	ramp.add_point(0.3, Color(1.0, 0.62, 0.28, 0.28))
	ramp.set_color(ramp.get_point_count() - 1, Color(1.0, 0.55, 0.22, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = ramp
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = tex
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 50.0
	m.distance_fade_max_distance = 130.0
	var quad := QuadMesh.new()
	quad.size = Vector2(13.0, 13.0)
	var shine := Build.node(quad, m, Transform3D(Basis(), at + Vector3(0, 0, 1.2)), "AtticShine")
	shine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shine)
	_pennant()
	# the stove is lit: a tall plume, darker than the snow sky it stands against
	var s := CPUParticles3D.new()
	s.name = "ChimneySmoke"
	s.position = Vector3(-1.3, WALL_H + rise + 1.1, -1.4)
	s.amount = 120
	s.lifetime = 16.0
	s.preprocess = 16.0
	s.direction = Vector3(0.16, 1, 0.12)
	s.spread = 5.0
	s.gravity = Vector3(0.14, 0.0, 0.10)      # the wind that holds the pennant out
	s.initial_velocity_min = 2.9
	s.initial_velocity_max = 3.5
	s.scale_amount_min = 0.8
	s.scale_amount_max = 1.2
	var grow := Curve.new()
	grow.max_value = 16.0
	grow.add_point(Vector2(0, 1.2))
	grow.add_point(Vector2(1, 14.0))
	s.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(0.13, 0.13, 0.16, 0.85))
	fade.add_point(0.6, Color(0.20, 0.21, 0.24, 0.5))
	fade.set_color(fade.get_point_count() - 1, Color(0.5, 0.51, 0.55, 0.0))
	s.color_ramp = fade
	var puff := SphereMesh.new()
	puff.radius = 0.45
	puff.height = 0.9
	puff.radial_segments = 10
	puff.rings = 5
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.vertex_color_use_as_albedo = true
	puff.material = pm
	s.mesh = puff
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)


## The red pennant on its mast by the gable, over the tops of the firs: the one red thing up there, seen from the whole road.
func _pennant() -> void:
	const TOP := 29.0
	var foot := Vector3(-6.7, 0, -0.6)
	_decor.add_child(Build.solid_cyl(0.13, TOP + 1.5, _mat(COAL), foot + Vector3.UP * (TOP - 1.5) * 0.5, Vector3.ZERO, "Mast"))
	_decor.add_child(Build.sphere(0.24, _mat(WHITE), foot + Vector3.UP * (TOP + 0.1), Vector3.ONE, "MastKnob"))
	var cloth := PlaneMesh.new()
	cloth.orientation = PlaneMesh.FACE_Z
	cloth.size = Vector2(9.0, 3.8)
	cloth.subdivide_width = 18
	cloth.subdivide_depth = 2
	var code := Shader.new()
	code.code = """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
void vertex() {
	float u = UV.x;
	VERTEX.y = VERTEX.y * mix(1.0, 0.25, u) - 0.9 * u * u + 0.25 * u * sin(u * 5.0 - TIME * 3.1);
	VERTEX.z += 0.75 * u * sin(u * 8.0 - TIME * 5.2);
}
void fragment() {
	ALBEDO = vec3(0.80, 0.03, 0.03);
	EMISSION = vec3(0.34, 0.01, 0.01);
}
"""
	var m := ShaderMaterial.new()
	m.shader = code
	# its foot on the mast, out along the wind, broadside to the nails
	var turn := Basis(Vector3.UP, -atan2(0.6, 0.8))
	var flag := Build.node(cloth, m, Transform3D(turn, foot + Vector3.UP * (TOP - 2.1) + turn.x * 4.6), "Pennant")
	flag.extra_cull_margin = 2.0
	add_child(flag)


func _outside() -> void:
	var rise := HomeYard.roof(_decor, Vector3(0, WALL_H, 0), 10.5, 8.3, 0.5)
	_block(Vector3(0.8, 2.4, 0.8), Vector3(-1.3, WALL_H + rise - 0.3, -1.4), Color(0.5, 0.5, 0.53), false, Vector3.ZERO, "Chimney")
	_block(Vector3(1.0, 0.16, 1.0), Vector3(-1.3, WALL_H + rise + 0.95, -1.4), COAL, false, Vector3.ZERO, "ChimneyCap")
	_seen_from_below(rise)
	# porch roof on two brackets, a lamp and a letter box by the door
	_block(Vector3(2.5, 0.12, 1.5), Vector3(0, 2.95, 4.86), COAL, false, Vector3(10, 0, 0), "PorchRoof")
	for x in [-1.1, 1.1]:
		_block(Vector3(0.08, 0.08, 1.35), Vector3(x, 2.6, 4.62), Color(0.55, 0.55, 0.58), false, Vector3(-38, 0, 0), "PorchBracket")
	_block(Vector3(0.14, 0.24, 0.14), Vector3(1.0, 2.05, 4.23), Color(0.95, 0.93, 0.88), false, Vector3.ZERO, "PorchLampBack")
	_decor.add_child(Build.box(Vector3(0.10, 0.17, 0.03), _bulb_mat(), Vector3(1.0, 2.05, 4.31), Vector3.ZERO, "PorchLamp"))
	_block(Vector3(0.3, 0.36, 0.12), Vector3(1.25, 1.3, 4.21), COAL, false, Vector3.ZERO, "LetterBox")
	_lamp(Vector3(1.0, 2.05, 4.6), 0.8, 4.5)
	# downpipes at the front corners
	for x in [-5.12, 5.12]:
		_decor.add_child(Build.cyl(0.05, 6.0, _mat(Color(0.5, 0.5, 0.53)), Vector3(x, 3.1, 4.21), Vector3.ZERO, 10, "Downpipe"))


## Kitchen at the back, a table in the middle, a sofa by the side window and the
## things you leave by a front door. The way from kitchen to door to stairs is free.
func _downstairs() -> void:
	var mid := Color(0.52, 0.52, 0.56)
	var pale := Color(0.84, 0.84, 0.87)
	# behind the counter: a raised shelf to the wall, with what is used every day
	_block(Vector3(2.78, 1.2, 0.72), Vector3(-3.0, 0.6, -3.489), pale, true, Vector3.ZERO, "BackShelf")
	for k in 3:
		_decor.add_child(Build.cyl(0.06, 0.17 + 0.04 * k, _mat(mid), Vector3(-4.1 + 0.16 * k, 1.29 + 0.02 * k, -3.4), Vector3.ZERO, 12, "Jar"))
	_decor.add_child(Build.cyl(0.11, 0.2, _mat(COAL), Vector3(-1.95, 1.3, -3.35), Vector3.ZERO, 14, "Kettle"))
	for at in [Vector3(-4.05, 1.05, -2.5), Vector3(-3.92, 1.05, -2.68)]:
		_decor.add_child(Build.cyl(0.04, 0.1, _mat(pale), at, Vector3.ZERO, 12, "Mug"))
	_block(Vector3(0.4, 0.03, 0.26), Vector3(-1.95, 1.016, -2.65), pale, false, Vector3(0, 12, 0), "BreadBoard")
	_block(Vector3(0.24, 0.12, 0.12), Vector3(-1.95, 1.09, -2.65), mid, false, Vector3(0, 12, 0), "Loaf")
	# cooker and fridge
	_block(Vector3(0.7, 0.92, 0.68), Vector3(-1.13, 0.46, -3.5), pale, true, Vector3.ZERO, "Cooker")
	_block(Vector3(0.54, 0.4, 0.02), Vector3(-1.13, 0.42, -3.152), COAL, false, Vector3.ZERO, "OvenDoor")
	for x in [-1.3, -0.96]:
		_decor.add_child(Build.cyl(0.11, 0.02, _mat(COAL), Vector3(x, 0.93, -3.45), Vector3.ZERO, 16, "Ring"))
	_decor.add_child(Build.cyl(0.12, 0.15, _mat(mid), Vector3(-0.96, 1.015, -3.45), Vector3.ZERO, 16, "Pot"))
	_block(Vector3(0.72, 1.8, 0.7), Vector3(-0.3, 0.9, -3.48), Color(0.9, 0.9, 0.92), true, Vector3.ZERO, "Fridge")
	_block(Vector3(0.7, 0.015, 0.01), Vector3(-0.3, 1.2, -3.126), COAL, false, Vector3.ZERO, "FridgeGap")
	_block(Vector3(0.03, 0.4, 0.04), Vector3(-0.58, 0.95, -3.11), COAL, false, Vector3.ZERO, "FridgeHandle")
	# the table, one chair pushed back, the other tucked in
	_table(Vector3(1.55, 0, -1.3), Vector2(1.4, 0.8), 0.74, mid)
	_chair(Vector3(0.95, 0, -0.6), 168.0)
	_chair(Vector3(1.75, 0, -2.0), 4.0)
	_decor.add_child(Build.cyl(0.13, 0.02, _mat(pale), Vector3(1.0, 0.755, -1.1), Vector3.ZERO, 18, "Plate"))
	_decor.add_child(Build.cyl(0.04, 0.1, _mat(COAL), Vector3(1.3, 0.79, -1.15), Vector3.ZERO, 12, "Mug"))
	_block(Vector3(0.34, 0.012, 0.25), Vector3(1.85, 0.75, -1.4), pale, false, Vector3(0, 17, 0), "Newspaper")
	_pendant(Vector3(1.55, 2.06, -1.3), 3.07, 0.25)
	_lamp(Vector3(1.55, 1.92, -1.3), 1.5, 6.5, true)
	# over the kitchen counter, over the low end of the rug, by the front door
	_pendant(Vector3(-2.6, 2.36, -2.0), 3.07, 0.17)
	_lamp(Vector3(-2.6, 2.22, -2.0), 1.3, 3.6)
	_pendant(Vector3(-2.9, 2.42, 1.4), 3.07, 0.26)
	_lamp(Vector3(-2.9, 2.25, 1.4), 1.4, 3.9)
	_decor.add_child(Build.cyl(0.16, 0.10, _shade_mat(), Vector3(-0.5, 3.02, 2.5), Vector3.ZERO, 18, "HallLamp"))
	_lamp(Vector3(-0.5, 2.6, 2.5), 1.0, 3.5)
	# on the wall half way up the stairs
	_block(Vector3(0.05, 0.16, 0.10), Vector3(4.925, 3.1, -0.1), COAL, false, Vector3.ZERO, "WallLampPlate")
	_decor.add_child(shade(0.10, 0.18, Vector3(4.79, 3.14, -0.1)))
	_lamp(Vector3(3.7, 3.1, -0.1), 1.0, 3.3)
	# the sofa under the side window, a rug and a low table with a book
	_block(Vector3(0.85, 0.42, 1.9), Vector3(-4.5, 0.21, 1.6), mid, true, Vector3.ZERO, "SofaSeat")
	_block(Vector3(0.24, 0.45, 1.9), Vector3(-4.8, 0.645, 1.6), mid, false, Vector3.ZERO, "SofaBack")
	for z in [0.55, 2.65]:
		_block(Vector3(0.9, 0.62, 0.2), Vector3(-4.5, 0.31, z), Color(0.46, 0.46, 0.5), true, Vector3.ZERO, "SofaArm")
	_block(Vector3(0.14, 0.36, 0.4), Vector3(-4.56, 0.62, 2.2), pale, false, Vector3(0, 8, -18), "Cushion")
	_block(Vector3(0.5, 0.05, 0.9), Vector3(-4.38, 0.446, 1.05), COAL, false, Vector3(0, 6, 0), "Blanket")
	_block(Vector3(1.9, 0.016, 2.3), Vector3(-3.1, 0.004, 1.7), COAL, false, Vector3(0, 3, 0), "Rug")
	# by the front door: mat, coats on their hooks, boots
	_block(Vector3(0.9, 0.02, 0.55), Vector3(0, 0.006, 3.4), Color(0.3, 0.3, 0.33), false, Vector3.ZERO, "DoorMat")
	_block(Vector3(0.62, 0.08, 0.03), Vector3(1.17, 1.8, 3.834), mid, false, Vector3.ZERO, "HookBoard")
	_block(Vector3(0.26, 0.95, 0.12), Vector3(1.03, 1.3, 3.75), COAL, false, Vector3(0, 0, 2), "Coat")
	_block(Vector3(0.24, 0.8, 0.1), Vector3(1.33, 1.37, 3.76), pale, false, Vector3(0, 0, -2), "Coat")
	for k in 2:
		_block(Vector3(0.1, 0.24, 0.12), Vector3(1.05 + 0.15 * k, 0.12, 3.72), COAL, false, Vector3(0, 9 * k, 0), "Boot")
		_block(Vector3(0.1, 0.08, 0.26), Vector3(1.05 + 0.15 * k, 0.04, 3.65), COAL, false, Vector3(0, 9 * k, 0), "BootFoot")
	# photographs up the side of the stairs
	for k in 3:
		_block(Vector3(0.03, 0.34, 0.27), Vector3(2.734, 1.5 + 0.06 * (k % 2), 0.5 - 0.5 * k), COAL, false, Vector3.ZERO, "PhotoFrame")
		_block(Vector3(0.01, 0.26, 0.19), Vector3(2.716, 1.5 + 0.06 * (k % 2), 0.5 - 0.5 * k), pale, false, Vector3.ZERO, "Photo")


## Taken, the book is gone from the desk (List 5 no. 15), like the map.
func _show_journal() -> void:
	(get_node("HouseJournal") as Node3D).visible = not journal_taken
	(get_node("JournalNote") as Area3D).collision_layer = 0 if journal_taken else 4


func _table(at: Vector3, size: Vector2, h: float, c: Color) -> void:
	_block(Vector3(size.x, 0.05, size.y), at + Vector3(0, h - 0.025, 0), c, true, Vector3.ZERO, "TableTop")
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			_block(Vector3(0.06, h - 0.05, 0.06), at + Vector3(x * (size.x * 0.5 - 0.06), (h - 0.05) * 0.5, z * (size.y * 0.5 - 0.06)), c, false, Vector3.ZERO, "Leg")


## A chair whose back is at +Z of itself; only the seat is solid.
func _chair(at: Vector3, yaw: float) -> void:
	var c := Node3D.new()
	c.name = "Chair"
	c.position = at
	c.rotation_degrees.y = yaw
	_decor.add_child(c)
	var m := _mat(COAL)
	c.add_child(Build.solid_box(Vector3(0.42, 0.05, 0.42), m, Vector3(0, 0.45, 0), Vector3.ZERO, "Seat"))
	for x in [-0.185, 0.185]:
		c.add_child(Build.box(Vector3(0.04, 0.42, 0.04), m, Vector3(x, 0.21, -0.185), Vector3.ZERO, "Leg"))
		c.add_child(Build.box(Vector3(0.04, 0.42, 0.04), m, Vector3(x, 0.21, 0.185), Vector3.ZERO, "Leg"))
		c.add_child(Build.box(Vector3(0.04, 0.45, 0.04), m, Vector3(x, 0.7, 0.185), Vector3.ZERO, "Post"))
	for y in [0.65, 0.85]:
		c.add_child(Build.box(Vector3(0.33, 0.08, 0.025), m, Vector3(0, y, 0.185), Vector3.ZERO, "Slat"))


## A bedroom with the desk under the back window. The lamp on it is dark grey and out: nothing points at the map and the
## journal, they are to be known for what they are (List 13 no. 23).
func _upstairs() -> void:
	var f := UP - 0.005                # the floor's top
	var mid := Color(0.52, 0.52, 0.56)
	var pale := Color(0.84, 0.84, 0.87)
	var paper := Color(0.95, 0.94, 0.90)
	_table(Vector3(-3.4, f, -3.45), Vector2(1.9, 0.78), 0.75, mid)
	_block(Vector3(0.44, 0.5, 0.66), Vector3(-2.74, f + 0.45, -3.47), mid, false, Vector3.ZERO, "DeskDrawers")
	for y in [0.32, 0.55]:
		_block(Vector3(0.38, 0.19, 0.02), Vector3(-2.74, f + y, -3.135), pale, false, Vector3.ZERO, "DeskDrawer")
	_chair(Vector3(-3.36, f, -2.78), 14.0)
	var top := f + 0.75
	# the lamp: foot, stem and a shade that throws its light down on the papers
	_decor.add_child(Build.cyl(0.09, 0.03, _mat(COAL), Vector3(-3.4, top + 0.015, -3.7), Vector3.ZERO, 16, "LampFoot"))
	_decor.add_child(Build.cyl(0.012, 0.36, _mat(COAL), Vector3(-3.4, top + 0.2, -3.7), Vector3.ZERO, 8, "LampStem"))
	_decor.add_child(Build.cone(0.17, 0.18, _mat(COAL), Vector3(-3.4, top + 0.45, -3.66), Vector3.ZERO, 20, "DeskLampShade"))
	_decor.add_child(Build.sphere(0.045, _mat(Color(0.90, 0.90, 0.88)), Vector3(-3.4, top + 0.35, -3.66), Vector3.ONE, "Bulb"))
	# a shelf of books, a wardrobe, the bed under the front window and a suitcase
	_block(Vector3(0.3, 1.5, 0.9), Vector3(-4.8, f + 0.75, -1.75), mid, true, Vector3.ZERO, "BookCase")
	for r in 3:
		for k in 5:
			_block(Vector3(0.05, 0.22 + 0.03 * ((k * 2 + r) % 3), 0.05 + 0.02 * ((k + r) % 2)),
				Vector3(-4.63, f + 0.3 + 0.42 * r, -2.08 + 0.11 * k + 0.05 * r), COAL if (k + r) % 3 else pale, false, Vector3.ZERO, "Book")
	_block(Vector3(0.58, 1.95, 1.2), Vector3(-4.66, f + 0.975, 1.75), mid, true, Vector3.ZERO, "Wardrobe")
	_block(Vector3(0.01, 1.8, 0.015), Vector3(-4.366, f + 0.98, 1.75), COAL, false, Vector3.ZERO, "WardrobeGap")
	for z in [1.67, 1.83]:
		_block(Vector3(0.03, 0.16, 0.025), Vector3(-4.355, f + 1.0, z), COAL, false, Vector3.ZERO, "WardrobeHandle")
	_block(Vector3(2.0, 0.3, 1.0), Vector3(1.65, f + 0.15, 3.22), COAL, true, Vector3.ZERO, "BedFrame")
	_block(Vector3(1.94, 0.2, 0.94), Vector3(1.65, f + 0.4, 3.22), Color(0.9, 0.9, 0.92), true, Vector3.ZERO, "Mattress")
	_block(Vector3(1.3, 0.1, 1.02), Vector3(1.36, f + 0.5, 3.2), mid, false, Vector3(0, 3, 1), "Duvet")
	_block(Vector3(0.36, 0.13, 0.6), Vector3(2.38, f + 0.56, 3.24), WHITE, false, Vector3(0, -6, 8), "Pillow")
	_block(Vector3(0.7, 0.24, 0.46), Vector3(4.2, f + 0.12, 3.4), COAL, true, Vector3(0, 14, 0), "Suitcase")
	_block(Vector3(1.9, 0.016, 1.5), Vector3(-2.7, f + 0.009, -0.6), Color(0.42, 0.42, 0.46), false, Vector3(0, -4, 0), "Rug")
	_pendant(Vector3(-0.6, 5.56, 0.3), 6.14, 0.27)
	_lamp(Vector3(-0.6, 5.4, 0.3), 1.4, 5.2)
	# the bedside table and its lamp, by the pillow
	_block(Vector3(0.38, 0.46, 0.38), Vector3(2.98, f + 0.23, 3.38), mid, true, Vector3.ZERO, "BedsideTable")
	_block(Vector3(0.30, 0.15, 0.015), Vector3(2.98, f + 0.33, 3.184), pale, false, Vector3.ZERO, "BedsideDrawer")
	_decor.add_child(Build.cyl(0.06, 0.02, _mat(COAL), Vector3(2.98, f + 0.47, 3.38), Vector3.ZERO, 14, "BedsideFoot"))
	_decor.add_child(Build.cyl(0.012, 0.20, _mat(COAL), Vector3(2.98, f + 0.57, 3.38), Vector3.ZERO, 8, "BedsideStem"))
	_decor.add_child(shade(0.12, 0.16, Vector3(2.98, f + 0.72, 3.38)))
	_lamp(Vector3(2.98, f + 0.90, 3.3), 0.7, 2.6)
	# --- the road map, half unfolded (DeskPapers.gd)
	var map_on_desk := Node3D.new()
	map_on_desk.name = "PaperMapOnDesk"
	map_on_desk.position = Vector3(-3.88, top + 0.006, -3.4)
	map_on_desk.rotation_degrees.y = 5.0
	add_child(map_on_desk)
	DeskPapers.map(map_on_desk)
	DeskPapers.left_behind(_decor, top)
	# the one paper map (puzzle #2): taken from here, then always in someone's pocket
	var desk := Build.interact_area(Vector3(0.8, 0.3, 0.7), Vector3(-3.88, top + 0.13, -3.38),
		"Take the paper map", func(p):
			var ms = get_tree().current_scene.get("map_state")
			# only -1 is "on the desk"; -2 is the map fallen at the watchtower (#7, review #9: one owner value)
			if ms != null and (ms.holder == -1 or (Plant.on("map_desk_too") and ms.holder < 0)):
				ms.holder = p.index
				ms.changed.emit()
				map_on_desk.visible = false
				Sfx.play3d("paper_close", p.global_position + Vector3.UP, -2.0)
				p.say("The paper map. Naresh has pencilled a ring round the windmill. It's yours to carry now: M opens it.", 6.0),
		"MapDesk")
	desk.set_meta("prompt_fn", func(_p) -> String:
		var ms = get_tree().current_scene.get("map_state")
		map_on_desk.visible = ms == null or ms.holder == -1 or (Plant.on("map_desk_too") and ms.holder < 0)
		return "Take the paper map" if map_on_desk.visible else "")
	add_child(desk)
	# --- the journal, shut on its pen
	var book := Node3D.new()
	book.name = "HouseJournal"
	book.position = Vector3(-2.9, top, -3.36)
	book.rotation_degrees.y = -9.0
	add_child(book)
	DeskPapers.journal(book)
	add_child(Build.interact_area(Vector3(0.6, 0.3, 0.7), Vector3(-2.88, top + 0.13, -3.38),
		"Take the travel journal", func(p):
			if journal_taken:
				return
			journal_taken = true
			_show_journal()
			Sfx.play3d("paper_close", p.global_position + Vector3.UP, -2.0)
			p.say("The travel journal. Its place is in the camper: open it there.", 6.0),
		"JournalNote"))


## Stairs up the right-hand wall. Their foot is at z = FOOT with 1.6 m of floor
## in front of it; they climb toward the back (about 34 degrees) to a 1.2 m
## landing at z = TOP, which is open to the upper floor on its left. The upper
## floor has a hole only over the flight, railed on both open sides, and the
## space under the stairs is walled off so nobody wanders in underneath.
const STAIR_X0 := 2.85            ## inner (left) edge of the flight
const STAIR_X1 := 4.95            ## the right-hand wall's inner face
const FOOT := 2.2
const TOP := -2.65
const UP := 3.33                  ## top of the upper floor


func _stair_y(z: float) -> float:
	return UP * clampf((FOOT - z) / (FOOT - TOP), 0.0, 1.0)


func _build_stairs(inside: Color, wood: Color, wall: Color) -> void:
	var sx := (STAIR_X0 + STAIR_X1) * 0.5
	var sw := STAIR_X1 - STAIR_X0
	# upper floor: everywhere except the hole over the flight
	_part(Vector3(STAIR_X0 + 5.05, 0.25, 7.7), Vector3((STAIR_X0 - 5.05) * 0.5, 3.2, 0), inside, "UpperFloor")
	_part(Vector3(sw + 0.1, 0.25, 3.85 - FOOT), Vector3(sx + 0.05, 3.2, (3.85 + FOOT) * 0.5), inside, "UpperFloorFront")
	_part(Vector3(sw + 0.1, 0.25, TOP + 3.85), Vector3(sx + 0.05, 3.2, (TOP - 3.85) * 0.5), inside, "StairLanding")
	# the walking surface: one smooth slab (the treads are only visual)
	var run := FOOT - TOP
	var angle := atan2(UP, run)
	add_child(Build.solid_box(Vector3(sw, 0.12, sqrt(run * run + UP * UP)), _mat(wood),
		Vector3(sx, UP * 0.5 - 0.06 / cos(angle), (FOOT + TOP) * 0.5), Vector3(rad_to_deg(angle), 0, 0), "StairRamp"))
	for k in 16:
		var z := FOOT - (float(k) + 0.5) * run / 16.0
		add_child(Build.box(Vector3(sw, 0.06, run / 16.0), _mat(wood),
			Vector3(sx, _stair_y(z) + 0.05, z), Vector3.ZERO, "Stair%02d" % k))
	# the open side of the flight, closed in underneath and railed 1 m above
	# the treads, in half-metre steps
	var rail := _mat(wood.lightened(0.15))
	var z0 := FOOT
	while z0 > TOP + 0.01:
		var z1 := maxf(z0 - 0.5, TOP)
		# it ends under the upper floor, where the banister takes over
		var h := minf(_stair_y(z1) + 1.0, 3.07)
		add_child(Build.solid_box(Vector3(0.1, h, z0 - z1), _mat(wall),
			Vector3(STAIR_X0 - 0.05, h * 0.5, (z0 + z1) * 0.5), Vector3.ZERO, "StairSide"))
		z0 = z1
	# under the landing: wall up to the floor above, so the landing is open on top
	_part(Vector3(0.1, 3.07, TOP + 3.85), Vector3(STAIR_X0 - 0.05, 1.535, (TOP - 3.85) * 0.5), wall, "UnderLanding")
	# upstairs railings round the hole: along its left side and across its front
	add_child(Build.solid_box(Vector3(0.1, 1.0, run), rail,
		Vector3(STAIR_X0 - 0.05, UP + 0.5, (FOOT + TOP) * 0.5), Vector3.ZERO, "Banister"))
	add_child(Build.solid_box(Vector3(sw, 0.98, 0.1), rail,
		Vector3(sx + 0.05, UP + 0.49, FOOT - 0.052), Vector3.ZERO, "BanisterFront"))
