class_name P2Garage
extends RefCounted

## What makes P2's shed a garage (the user, List 4 no. 26): a panelled garage
## door with a small door in it, an oil stain where the car stands, a
## workbench, a shelf, tyres. The friend's car is out; its empty petrol can was
## left by the bench. The drum has a reason: the house's generator stands
## beside it and runs from it when the snow takes the power line down.
## Everything here is dressing in HouseInterior's frame; the shed's walls, its
## door, the drum, the can and the jug are HouseInterior's.

const JUG_AT := Vector3(1.92, 0.665, -0.55)    ## on the shelf, from the garage's middle
const CAN_AT := Vector3(-1.32, 0.04, -0.35)    ## on the floor by the bench

const LAMP_AT := Vector3(0.1, 2.55, 0.2)       ## the shade of the lamp in the middle
const BENCH_LAMP_AT := Vector3(-1.98, 2.18, -1.35)  ## the one over the bench


static func build(house: Node3D, sx: float) -> void:
	var g := Node3D.new()
	g.name = "Garage"
	g.position = Vector3(sx, 0, 0)
	house.add_child(g)
	var white := ToonMat.make(Color(0.86, 0.87, 0.88))
	var pale := ToonMat.make(Color(0.70, 0.71, 0.73))
	var grey := ToonMat.make(Color(0.46, 0.47, 0.49))
	var dark := ToonMat.make(Color(0.15, 0.15, 0.17))
	_front(g, white, grey, dark)
	_bench(g, pale, grey, dark)
	_shelf(g, white, pale, grey, dark)
	_generator(g, white, grey, dark)
	_lamps(g, grey, dark)
	# the car's place: a dark stain and two drips, just proud of the floor (its top is at 0.025)
	for e in [[Vector3(0.05, 0.028, 0.75), 0.34, 0.8], [Vector3(0.42, 0.028, 1.12), 0.10, 1.0], [Vector3(-0.35, 0.028, 1.3), 0.06, 1.0]]:
		var stain := Build.cyl(e[1], 0.004, ToonMat.make(Color(0.20, 0.20, 0.21), 0.0), e[0], Vector3.ZERO, 18, "OilStain")
		stain.scale = Vector3(1, 1, e[2])
		g.add_child(stain)
	# two worn tyres lying in the corner by the door, one not quite on the other
	for k in 2:
		var at := Vector3(1.86 - 0.07 * k, 0.13 + 0.21 * k, 2.32 - 0.05 * k)
		var tyre := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.19
		tm.outer_radius = 0.34
		tyre.mesh = tm
		tyre.material_override = dark
		tyre.position = at
		tyre.scale = Vector3(1, 1.35, 1)
		tyre.name = "OldTyre"
		g.add_child(tyre)
	_solid(g, Vector3(0.62, 0.42, 0.62), Vector3(1.83, 0.24, 2.30))
	# a snow shovel leaning in the other corner
	var sh := Node3D.new()
	sh.name = "SnowShovel"
	sh.position = Vector3(-2.05, 0.03, 2.45)
	sh.rotation_degrees = Vector3(0, 35, 9)
	sh.add_child(Build.box(Vector3(0.44, 0.36, 0.03), grey, Vector3(0, 0.18, 0), Vector3.ZERO, "Blade"))
	sh.add_child(Build.cyl(0.016, 1.05, pale, Vector3(0, 0.86, 0), Vector3.ZERO, 8, "Shaft"))
	sh.add_child(Build.box(Vector3(0.14, 0.03, 0.03), dark, Vector3(0, 1.39, 0), Vector3.ZERO, "Grip"))
	g.add_child(sh)


## A tin lamp on its flex from the roof (its underside is at 3.125), and one
## on an arm over the tool board. Their light: HouseInterior.
static func _lamps(g: Node3D, grey: Material, dark: Material) -> void:
	g.add_child(Build.cyl(0.008, 3.125 - LAMP_AT.y, dark, Vector3(LAMP_AT.x, (3.125 + LAMP_AT.y) * 0.5, LAMP_AT.z), Vector3.ZERO, 6, "Flex"))
	g.add_child(HouseInterior.shade(0.24, 0.18, LAMP_AT))
	g.add_child(Build.box(Vector3(0.40, 0.025, 0.025), dark, Vector3(-2.175, 2.28, -1.35), Vector3.ZERO, "LampArm"))
	g.add_child(Build.box(Vector3(0.03, 0.12, 0.08), grey, Vector3(-2.36, 2.28, -1.35), Vector3.ZERO, "LampPlate"))
	g.add_child(HouseInterior.shade(0.11, 0.13, BENCH_LAMP_AT))


static func _solid(g: Node3D, size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "GarageSolid"
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	body.position = at
	body.add_child(cs)
	g.add_child(body)


## One wide sectional garage door; the way in is the pair of doors in the middle of it (HouseInterior.gd).
static func _front(g: Node3D, white: Material, grey: Material, dark: Material) -> void:
	# the big door's sections: pressed ribs either side of the small door
	for s in [-1.0, 1.0]:
		for y in [0.10, 0.70, 1.30, 1.90, 2.50]:
			g.add_child(Build.box(Vector3(0.95, 0.05, 0.03), grey, Vector3(1.72 * s, y, 3.135), Vector3.ZERO, "Section"))
		for y in [0.40, 1.00, 1.60, 2.20]:
			g.add_child(Build.box(Vector3(0.75, 0.34, 0.03), white, Vector3(1.72 * s, y, 3.132), Vector3.ZERO, "Panel"))
		g.add_child(Build.box(Vector3(0.12, 2.75, 0.10), dark, Vector3(2.28 * s, 1.36, 3.16), Vector3.ZERO, "DoorFrame"))
		# the rails it rolls up on, seen from inside
		g.add_child(Build.box(Vector3(0.05, 2.5, 0.06), grey, Vector3(2.22 * s, 1.3, 2.80), Vector3.ZERO, "Rail"))
		g.add_child(Build.box(Vector3(0.05, 0.05, 2.6), grey, Vector3(2.22 * s, 2.62, 1.50), Vector3.ZERO, "Rail"))
	g.add_child(Build.box(Vector3(4.68, 0.12, 0.10), dark, Vector3(0, 2.76, 3.16), Vector3.ZERO, "DoorFrame"))


static func _bench(g: Node3D, pale: Material, grey: Material, dark: Material) -> void:
	# along the left wall, inner face at x = -2.375
	g.add_child(Build.solid_box(Vector3(0.62, 0.07, 2.0), pale, Vector3(-2.05, 0.90, -1.35), Vector3.ZERO, "BenchTop"))
	for z in [-2.28, -0.42]:
		for x in [-2.30, -1.82]:
			g.add_child(Build.box(Vector3(0.07, 0.84, 0.07), grey, Vector3(x, 0.445, z), Vector3.ZERO, "BenchLeg"))
	g.add_child(Build.box(Vector3(0.50, 0.03, 1.78), grey, Vector3(-2.06, 0.25, -1.35), Vector3.ZERO, "BenchShelf"))
	# a box of odds and ends below, a vice on the corner, a tool box left open on top
	g.add_child(Build.box(Vector3(0.36, 0.24, 0.44), pale, Vector3(-2.08, 0.387, -1.75), Vector3(0, 8, 0), "Crate"))
	g.add_child(Build.box(Vector3(0.12, 0.10, 0.11), dark, Vector3(-1.86, 0.985, -0.62), Vector3.ZERO, "ViceBody"))
	g.add_child(Build.box(Vector3(0.045, 0.09, 0.15), dark, Vector3(-1.765, 1.03, -0.62), Vector3.ZERO, "ViceJaw"))
	g.add_child(Build.box(Vector3(0.045, 0.09, 0.15), dark, Vector3(-1.86, 1.05, -0.62), Vector3.ZERO, "ViceJaw"))
	g.add_child(Build.cyl(0.010, 0.17, grey, Vector3(-1.72, 0.99, -0.62), Vector3(0, 0, 90), 8, "ViceScrew"))
	g.add_child(Build.cyl(0.007, 0.17, grey, Vector3(-1.64, 0.99, -0.62), Vector3(24, 0, 0), 8, "ViceBar"))
	var tb := Node3D.new()
	tb.name = "ToolBox"
	tb.position = Vector3(-2.06, 0.937, -1.45)
	tb.rotation_degrees.y = 78
	tb.add_child(Build.box(Vector3(0.42, 0.16, 0.20), grey, Vector3(0, 0.08, 0), Vector3.ZERO, "Box"))
	tb.add_child(Build.box(Vector3(0.38, 0.008, 0.16), dark, Vector3(0, 0.162, 0), Vector3.ZERO, "Inside"))
	tb.add_child(Build.box(Vector3(0.42, 0.18, 0.02), grey, Vector3(0, 0.25, -0.115), Vector3(-12, 0, 0), "Lid"))
	tb.add_child(Build.cyl(0.010, 0.26, pale, Vector3(0.02, 0.174, 0.03), Vector3(0, 0, 86), 8, "Spanner"))
	g.add_child(tb)
	# the tool board: what hangs there, and one empty hook
	var bx := -2.355
	g.add_child(Build.box(Vector3(0.03, 0.85, 1.7), pale, Vector3(bx, 1.65, -1.35), Vector3.ZERO, "ToolBoard"))
	bx += 0.03
	g.add_child(Build.box(Vector3(0.02, 0.36, 0.035), grey, Vector3(bx, 1.66, -0.72), Vector3.ZERO, "HammerShaft"))
	g.add_child(Build.box(Vector3(0.03, 0.05, 0.14), dark, Vector3(bx, 1.85, -0.72), Vector3.ZERO, "HammerHead"))
	g.add_child(Build.box(Vector3(0.012, 0.13, 0.42), grey, Vector3(bx, 1.62, -1.15), Vector3(-14, 0, 0), "SawBlade"))
	g.add_child(Build.box(Vector3(0.03, 0.15, 0.11), dark, Vector3(bx, 1.69, -0.92), Vector3(-14, 0, 0), "SawGrip"))
	for k in 4:
		var l := 0.34 - 0.055 * k
		g.add_child(Build.box(Vector3(0.012, l, 0.024), dark, Vector3(bx, 1.88 - l * 0.5, -1.55 - 0.10 * k), Vector3.ZERO, "Spanner"))
	g.add_child(Build.box(Vector3(0.05, 0.015, 0.015), dark, Vector3(bx + 0.01, 1.88, -2.05), Vector3.ZERO, "EmptyHook"))


static func _shelf(g: Node3D, white: Material, pale: Material, grey: Material, dark: Material) -> void:
	# along the right wall, inner face at x = 2.375
	for y in [0.64, 1.35]:
		g.add_child(Build.solid_box(Vector3(0.62, 0.04, 1.75), pale, Vector3(2.06, y, -1.05), Vector3.ZERO, "ShelfBoard"))
	for z in [-1.90, -0.20]:
		for x in [1.78, 2.34]:
			g.add_child(Build.box(Vector3(0.045, 1.75, 0.045), grey, Vector3(x, 0.90, z), Vector3.ZERO, "ShelfPost"))
	# paint tins, one on its own with drips; a folded sheet; a jar of screws
	for e in [[Vector3(2.16, 1.46, -1.55), 0.085, 0.18], [Vector3(2.02, 1.46, -1.36), 0.085, 0.18], [Vector3(2.15, 1.43, -0.55), 0.06, 0.12]]:
		var at: Vector3 = e[0]
		g.add_child(Build.cyl(e[1], e[2], white, at, Vector3.ZERO, 14, "Tin"))
		g.add_child(Build.cyl(float(e[1]) * 1.05, 0.012, grey, at + Vector3(0, float(e[2]) * 0.5, 0), Vector3.ZERO, 14, "Lid"))
	g.add_child(Build.box(Vector3(0.40, 0.11, 0.34), grey, Vector3(2.08, 0.715, -1.52), Vector3(0, -7, 0), "FoldedSheet"))
	g.add_child(Build.cyl(0.035, 0.10, dark, Vector3(1.90, 0.71, -1.20), Vector3.ZERO, 10, "ScrewJar"))
	g.add_child(Build.box(Vector3(0.44, 0.34, 0.52), pale, Vector3(2.07, 0.195, -1.40), Vector3(0, 5, 0), "Carton"))


## A small open-frame generator between the drum and the shelf, its hose on the drum, its cable up the wall.
static func _generator(g: Node3D, white: Material, grey: Material, dark: Material) -> void:
	var n := Node3D.new()
	n.name = "Generator"
	n.position = Vector3(0.98, 0.025, -2.30)
	g.add_child(n)
	for x in [-0.31, 0.31]:
		for z in [-0.21, 0.21]:
			n.add_child(Build.cyl(0.015, 0.52, dark, Vector3(x, 0.26, z), Vector3.ZERO, 8, "FrameBar"))
		n.add_child(Build.cyl(0.015, 0.44, dark, Vector3(x, 0.51, 0), Vector3(90, 0, 0), 8, "FrameBar"))
	for z in [-0.21, 0.21]:
		for y in [0.03, 0.51]:
			n.add_child(Build.cyl(0.015, 0.64, dark, Vector3(0, y, z), Vector3(0, 0, 90), 8, "FrameBar"))
	n.add_child(Build.box(Vector3(0.30, 0.26, 0.28), grey, Vector3(-0.10, 0.19, 0), Vector3.ZERO, "Engine"))
	for k in 4:
		n.add_child(Build.box(Vector3(0.32, 0.012, 0.31), dark, Vector3(-0.10, 0.12 + 0.05 * k, 0), Vector3.ZERO, "Fin"))
	n.add_child(Build.cyl(0.11, 0.20, dark, Vector3(0.17, 0.19, 0), Vector3(0, 0, 90), 14, "Alternator"))
	n.add_child(Build.box(Vector3(0.50, 0.13, 0.34), white, Vector3(0, 0.41, 0), Vector3.ZERO, "SmallTank"))
	n.add_child(Build.cyl(0.03, 0.03, dark, Vector3(-0.12, 0.49, 0), Vector3.ZERO, 10, "TankCap"))
	n.add_child(Build.box(Vector3(0.16, 0.12, 0.02), white, Vector3(0.18, 0.22, 0.20), Vector3.ZERO, "Sockets"))
	for x in [0.14, 0.22]:
		n.add_child(Build.cyl(0.024, 0.012, dark, Vector3(x, 0.22, 0.212), Vector3(90, 0, 0), 12, "Socket"))
	_solid(g, Vector3(0.66, 0.54, 0.46), Vector3(0.98, 0.29, -2.30))
	# the cable: from the socket up the back wall to the house's switch box
	_run(g, [Vector3(1.20, 0.245, -2.08), Vector3(1.36, 0.06, -2.04), Vector3(1.44, 0.05, -2.60), Vector3(1.44, 0.10, -2.85), Vector3(1.44, 1.35, -2.85)], 0.011, dark)
	g.add_child(Build.box(Vector3(0.26, 0.34, 0.10), white, Vector3(1.44, 1.52, -2.82), Vector3.ZERO, "SwitchBox"))
	g.add_child(Build.box(Vector3(0.05, 0.10, 0.05), dark, Vector3(1.50, 1.54, -2.755), Vector3(20, 0, 0), "Lever"))
	# the hose: from the drum's back end to the generator's own tank
	_run(g, [Vector3(0.14, 0.70, -2.13), Vector3(0.45, 0.50, -2.22), Vector3(0.62, 0.55, -2.28), Vector3(0.80, 0.52, -2.30)], 0.012, dark)


static func _run(g: Node3D, pts: Array, r: float, mat: Material) -> void:
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var m := Build.cyl(r, a.distance_to(b) + r, mat, Vector3.ZERO, Vector3.ZERO, 8, "Line")
		var y := (b - a).normalized()
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		m.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)
		g.add_child(m)
