class_name HouseInterior
extends Node3D

## Opening house, built at local ground level. The front is +Z. The stairs
## climb along the right-hand wall from the front toward the back, with clear
## floor at their foot, railings round the stairwell and a wide step-off at
## the top; the upstairs window faces the lane so P2 can see the arriving van.

var front_open := false
var shed_open := false
var drawer_open := false
var battery_pack: BatteryPack
var fuel_can: FuelCan
var coolant_jug: CoolantJug
var drum: FuelSource


func _ready() -> void:
	_build()


func _part(size: Vector3, pos: Vector3, color: Color, nm: String) -> StaticBody3D:
	var part := Build.solid_box(size, ToonMat.make(color), pos, Vector3.ZERO, nm)
	add_child(part)
	return part


func _build() -> void:
	var wall := Color(0.80, 0.86, 0.90)
	var inside := Color(0.86, 0.82, 0.72)
	var wood := Color(0.43, 0.30, 0.21)
	_part(Vector3(10.4, 0.35, 8.4), Vector3(0, -0.18, 0), inside, "GroundFloor")
	# Front opening, front door and three remaining walls.
	# The upstairs left bay has an actual opening from y=3.9 to 5.4.
	_part(Vector3(4.1, 3.9, 0.3), Vector3(-3.15, 1.95, 4), wall, "FrontLeftLow")
	_part(Vector3(4.1, 0.8, 0.3), Vector3(-3.15, 5.8, 4), wall, "FrontLeftHigh")
	_part(Vector3(1.7, 1.5, 0.3), Vector3(-4.3, 4.65, 4), wall, "WindowLeftJamb")
	_part(Vector3(0.8, 1.5, 0.3), Vector3(-1.5, 4.65, 4), wall, "WindowRightJamb")
	_part(Vector3(4.1, 6.2, 0.3), Vector3(3.15, 3.1, 4), wall, "FrontRight")
	_part(Vector3(2.2, 3.8, 0.3), Vector3(0, 4.3, 4), wall, "FrontOverDoor")
	_part(Vector3(10.4, 6.2, 0.3), Vector3(0, 3.1, -4), wall, "BackWall")
	for x in [-5.1, 5.1]:
		_part(Vector3(0.3, 6.2, 8.3), Vector3(x, 3.1, 0), wall, "SideWall")
	_build_stairs(inside, wood, wall)
	_part(Vector3(10.8, 0.3, 8.8), Vector3(0, 6.35, 0), Color(0.37, 0.39, 0.44), "Roof")
	# Four slim blue frame pieces leave a clear sightline to the road.
	var blue := ToonMat.make(Color(0.36, 0.60, 0.78))
	for x in [-3.35, -1.65]:
		add_child(Build.box(Vector3(0.09, 1.45, 0.08), blue, Vector3(x, 4.65, 4.19), Vector3.ZERO, "WindowFrame"))
	for y in [3.93, 5.38]:
		add_child(Build.box(Vector3(1.78, 0.08, 0.08), blue, Vector3(-2.5, y, 4.19), Vector3.ZERO, "WindowFrame"))
	_part(Vector3(2.4, 0.8, 1.1), Vector3(-3.4, 3.65, -1.8), wood, "UpstairsDesk")
	var map_on_desk := Build.box(Vector3(0.75, 0.02, 0.55), ToonMat.make(Color(0.94, 0.88, 0.66)),
		Vector3(-3.9, 4.08, -1.7), Vector3.ZERO, "PaperMapOnDesk")
	add_child(map_on_desk)
	# the one paper map (puzzle #2): taken from here, then always in someone's pocket
	var desk := Build.interact_area(Vector3(0.9, 0.55, 0.5), Vector3(-3.9, 4.15, -0.95),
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
	add_child(Build.box(Vector3(0.42, 0.12, 0.55), ToonMat.make(Color(0.36, 0.26, 0.18)),
		Vector3(-2.8, 4.1, -1.7), Vector3.ZERO, "HouseJournal"))
	add_child(Build.interact_area(Vector3(0.65, 0.55, 0.5), Vector3(-2.8, 4.15, -0.95),
		"Read the travel journal note", func(p):
			p.say("The travel journal is kept in the camper. Three Memory Fragments make one Rose; writing a save spends one Rose. There are no automatic checkpoints.", 10.0),
		"JournalNote"))
	_part(Vector3(1.6, 2.5, 0.16), Vector3(0, 1.25, 4.12), wood, "FrontDoor")
	# the use zone wraps both faces, so the door opens from inside as well
	var handle := Build.interact_area(Vector3(2.0, 2.6, 1.3), Vector3(0, 1.3, 4.12),
		"Open front door", func(_p):
			front_open = not front_open
			_show_doors(),
		"FrontDoorHandle")
	add_child(handle)
	# Kitchen drawer reveals a physical packet that can be carried and fitted.
	_part(Vector3(2.8, 1.0, 0.85), Vector3(-3.0, 0.5, -2.7), wood, "KitchenCounter")
	_build_drawer()
	# Shed: an enclosed workspace with a door on its front face.
	var sx := 8.5
	var shed_wall := Color(0.74, 0.75, 0.77)
	_part(Vector3(5.2, 0.25, 6.2), Vector3(sx, -0.1, 0), Color(0.52, 0.53, 0.55), "ShedFloor")
	_part(Vector3(5.2, 0.25, 6.2), Vector3(sx, 3.25, 0), Color(0.37, 0.39, 0.44), "ShedRoof")
	for x in [sx - 2.5, sx + 2.5]:
		_part(Vector3(0.25, 3.2, 6.1), Vector3(x, 1.6, 0), shed_wall, "ShedSide")
	_part(Vector3(5.2, 3.2, 0.25), Vector3(sx, 1.6, -3), shed_wall, "ShedBack")
	for x in [sx - 1.8, sx + 1.8]:
		_part(Vector3(1.5, 3.2, 0.25), Vector3(x, 1.6, 3), Color(0.86, 0.87, 0.88), "ShedFront")
	_part(Vector3(1.5, 2.5, 0.14), Vector3(sx, 1.25, 3.1), wood, "ShedDoor")
	var shed_handle := Build.interact_area(Vector3(1.7, 2.6, 1.3), Vector3(sx, 1.3, 3.1),
		"Open shed door", func(_p):
			shed_open = not shed_open
			_show_doors(),
		"ShedDoorHandle")
	add_child(shed_handle)
	P2Garage.build(self, sx)
	drum = FuelSource.new()
	drum.name = "FuelDrum"
	add_child(drum)
	drum.position = Vector3(sx, 0, -1.7)
	fuel_can = FuelCan.create(0.0)
	fuel_can.name = "HouseFuelCan"
	add_child(fuel_can)
	fuel_can.position = Vector3(sx, 0, 0) + P2Garage.CAN_AT
	fuel_can.rotation_degrees.y = 28.0
	coolant_jug = CoolantJug.new()
	coolant_jug.name = "HouseCoolantJug"
	coolant_jug.litres = CoolantJug.CAPACITY * 0.5
	add_child(coolant_jug)
	coolant_jug.position = Vector3(sx, 0, 0) + P2Garage.JUG_AT
	coolant_jug.rotation_degrees.y = -62.0


func to_dict() -> Dictionary:
	return {"front_open": front_open, "shed_open": shed_open,
		"drawer_open": drawer_open, "drum_litres": drum.litres}


func from_dict(d: Dictionary) -> void:
	front_open = bool(d.get("front_open", false))
	shed_open = bool(d.get("shed_open", false))
	drawer_open = bool(d.get("drawer_open", false))
	drum.litres = float(d.get("drum_litres", drum.litres))
	_show_doors()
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
	# what else lives in it: tape, a folded bill, a screwdriver, matches
	drawer.add_child(Build.cyl(0.045, 0.022, dark, Vector3(-0.27, -0.074, -0.17), Vector3.ZERO, 16, "Tape"))
	drawer.add_child(Build.cyl(0.026, 0.024, inner, Vector3(-0.27, -0.074, -0.17), Vector3.ZERO, 12, "TapeHole"))
	drawer.add_child(Build.box(Vector3(0.15, 0.004, 0.21), white, Vector3(0.25, -0.082, -0.18), Vector3(0, 14, 0), "Bill"))
	drawer.add_child(Build.cyl(0.013, 0.09, dark, Vector3(0.22, -0.066, -0.30), Vector3(0, 0, 90), 10, "DriverGrip"))
	drawer.add_child(Build.cyl(0.004, 0.10, inner, Vector3(0.315, -0.066, -0.30), Vector3(0, 0, 90), 8, "DriverShaft"))
	drawer.add_child(Build.box(Vector3(0.055, 0.016, 0.036), dark, Vector3(-0.17, -0.077, -0.30), Vector3(0, 25, 0), "Matches"))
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


const BATTERIES_IN_DRAWER := -0.20   ## m behind the drawer's front


## The spare cells lie in the pulled-out drawer tray, held there until picked up.
func _place_batteries() -> void:
	battery_pack = BatteryPack.new()
	battery_pack.name = "HouseBatteries"
	battery_pack.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	battery_pack.freeze = true
	add_child(battery_pack)
	battery_pack.position = Vector3(-3.0, 0.736, DRAWER_IN + BATTERIES_IN_DRAWER)
	battery_pack.rotation_degrees.y = 17.0
	battery_pack.reset_physics_interpolation()


## Doors and their prompts follow the open/closed state.
func _show_doors() -> void:
	for pair in [["FrontDoor", front_open, "front door"], ["ShedDoor", shed_open, "shed door"]]:
		var door := get_node(pair[0]) as StaticBody3D
		var open: bool = pair[1]
		door.visible = not open
		door.collision_layer = 0 if open else 1
		get_node(pair[0] + "Handle").set_meta("prompt", ("Close " if open else "Open ") + pair[2])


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
	add_child(Build.solid_box(Vector3(sw, 0.12, sqrt(run * run + UP * UP)), ToonMat.make(wood),
		Vector3(sx, UP * 0.5 - 0.06 / cos(angle), (FOOT + TOP) * 0.5), Vector3(rad_to_deg(angle), 0, 0), "StairRamp"))
	for k in 16:
		var z := FOOT - (float(k) + 0.5) * run / 16.0
		add_child(Build.box(Vector3(sw, 0.06, run / 16.0), ToonMat.make(wood),
			Vector3(sx, _stair_y(z) + 0.05, z), Vector3.ZERO, "Stair%02d" % k))
	# the open side of the flight, closed in underneath and railed 1 m above
	# the treads, in half-metre steps
	var rail := ToonMat.make(wood.lightened(0.15))
	var z0 := FOOT
	while z0 > TOP + 0.01:
		var z1 := maxf(z0 - 0.5, TOP)
		var h := _stair_y(z1) + 1.0
		add_child(Build.solid_box(Vector3(0.1, h, z0 - z1), ToonMat.make(wall),
			Vector3(STAIR_X0 - 0.05, h * 0.5, (z0 + z1) * 0.5), Vector3.ZERO, "StairSide"))
		z0 = z1
	# under the landing: wall up to the floor above, so the landing is open on top
	_part(Vector3(0.1, 3.07, TOP + 3.85), Vector3(STAIR_X0 - 0.05, 1.535, (TOP - 3.85) * 0.5), wall, "UnderLanding")
	# upstairs railings round the hole: along its left side and across its front
	add_child(Build.solid_box(Vector3(0.1, 1.0, run), rail,
		Vector3(STAIR_X0 - 0.05, UP + 0.5, (FOOT + TOP) * 0.5), Vector3.ZERO, "Banister"))
	add_child(Build.solid_box(Vector3(sw + 0.1, 1.0, 0.1), rail,
		Vector3(sx, UP + 0.5, FOOT - 0.05), Vector3.ZERO, "BanisterFront"))
