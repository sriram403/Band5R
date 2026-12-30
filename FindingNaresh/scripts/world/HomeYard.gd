class_name HomeYard
extends RefCounted

## P1's home (the user, 2026-12-23): a house that reads as a house, a yard
## people live in, and a canvas garage the van stands under. Development
## blocks: white walls, black roof, greys. The van is the red thing here.
## Local frame of `root`: +Z faces the lane, the house in the middle.

const TENT := Vector3(-12.0, 0, 15.0)       ## middle of the canvas garage
const TENT_SIZE := Vector3(8.4, 3.5, 11.0)  ## inside width, eaves, length
## In the canvas garage's own frame: the bench along its left wall seen from the lane, what lies on it in the order it is
## needed, the wheel leaning on its near end, the tray of nuts by the hub (HomeStart puts the things there).
const BENCH := Vector3(-3.70, 0.0, -2.00)
const BENCH_SIZE := Vector3(0.78, 0.90, 4.40)
const ON_BENCH := {"brace": Vector3(-3.62, 0.925, 0.00), "tape": Vector3(-3.55, 0.935, -0.62), "jug": Vector3(-3.62, 0.91, -1.25), "can": Vector3(-3.62, 0.91, -1.90)}
const WHEEL_AT := Vector3(-3.52, 0.46, 0.56)
const TRAY_AT := Vector3(-1.95, 0.0, 3.35)
const HOUSE_H := 3.4
const PITCH := 36.0


static func build(b, root: Node3D) -> void:
	_house(root)
	_garage(root)
	_tent(b, root)
	_yard(b, root)
	# stone under everything that stands: down past the lowest ground at its edges
	footing(b, root, Vector2(0, 0), Vector2(11.3, 8.3), 0.0)
	footing(b, root, Vector2(-2.4, 5.2), Vector2(5.6, 2.3), 0.0)
	footing(b, root, Vector2(-10.0, 1.0), Vector2(6.6, 6.0), 0.0)
	Build.join(root)


## The ground along the edges of a footprint (root-local centre and size),
## measured from the root: [lowest, highest].
static func ground_under(b, root: Node3D, at: Vector2, size: Vector2) -> Vector2:
	var lo := INF
	var hi := -INF
	for ix in 5:
		for iz in 5:
			var g: float = _g(b, root, at.x + size.x * (ix * 0.25 - 0.5), at.y + size.y * (iz * 0.25 - 0.5)).y
			lo = minf(lo, g)
			hi = maxf(hi, g)
	return Vector2(lo, hi)


## A concrete footing under a building, its top at `top`, reaching into the
## ground below the lowest corner. Nothing built on a slope shows daylight.
static func footing(b, root: Node3D, at: Vector2, size: Vector2, top: float) -> void:
	var low := minf(ground_under(b, root, at, size).x, top) - 0.6
	root.add_child(Build.solid_box(Vector3(size.x + 0.24, top - low, size.y + 0.24), ToonMat.make(Color(0.50, 0.51, 0.54)),
		Vector3(at.x, (top + low) * 0.5, at.y), Vector3.ZERO, "Footing"))


static func _m(c: Color, o := 0.012) -> StandardMaterial3D:
	return ToonMat.make(c, o)


static func white() -> StandardMaterial3D:
	return ToonMat.dev(Color(0.93, 0.93, 0.94), 0.012)


static func grey() -> StandardMaterial3D:
	return ToonMat.dev(Color(0.62, 0.63, 0.66), 0.012)


static func coal() -> StandardMaterial3D:
	return _m(Color(0.16, 0.16, 0.18))


static func lit() -> StandardMaterial3D:
	return ToonMat.make(Color(0.95, 0.80, 0.58), 0.0, 0.9, Color(0.42, 0.27, 0.11))


## A window on a wall facing +Z of the node it hangs on.
static func window(parent: Node3D, at: Vector3, size: Vector2, yaw := 0.0, shutters := true) -> void:
	var n := Node3D.new()
	n.name = "Window"
	n.position = at
	n.rotation_degrees.y = yaw
	parent.add_child(n)
	n.add_child(Build.box(Vector3(size.x + 0.24, size.y + 0.24, 0.10), white(), Vector3.ZERO, Vector3.ZERO, "Frame"))
	n.add_child(Build.box(Vector3(size.x, size.y, 0.04), lit(), Vector3(0, 0, 0.05), Vector3.ZERO, "Pane"))
	n.add_child(Build.box(Vector3(0.06, size.y, 0.05), white(), Vector3(0, 0, 0.07), Vector3.ZERO, "BarV"))
	n.add_child(Build.box(Vector3(size.x, 0.06, 0.05), white(), Vector3(0, 0.05, 0.07), Vector3.ZERO, "BarH"))
	n.add_child(Build.box(Vector3(size.x + 0.5, 0.10, 0.28), grey(), Vector3(0, -size.y * 0.5 - 0.15, 0.10), Vector3.ZERO, "Sill"))
	if shutters:
		for s in [-1.0, 1.0]:
			n.add_child(Build.box(Vector3(0.42, size.y + 0.2, 0.06), coal(), Vector3(s * (size.x * 0.5 + 0.36), 0, 0.03), Vector3.ZERO, "Shutter"))


## The two slopes and the closed ends of a pitched roof, its ridge along X.
static func roof(parent: Node3D, at: Vector3, len_x: float, depth: float, over := 0.6, bias := 0.55) -> float:
	var half := depth * 0.5
	var rise := half * tan(deg_to_rad(PITCH))
	var pm := PrismMesh.new()
	pm.size = Vector3(depth, rise, len_x)
	parent.add_child(Build.node(pm, white(), Transform3D(Basis(Vector3.UP, PI * 0.5), at + Vector3(0, rise * 0.5, 0)), "Gable"))
	var tiles := SnowMat.make(Color(0.17, 0.17, 0.20), 0.014, 0.92, bias)
	var run := half + over
	for s in [-1.0, 1.0]:
		parent.add_child(Build.box(Vector3(len_x + over * 2.0, 0.22, run / cos(deg_to_rad(PITCH))), tiles,
			at + Vector3(0, rise - run * 0.5 * tan(deg_to_rad(PITCH)) + 0.13, s * run * 0.5), Vector3(PITCH * s, 0, 0), "Roof"))
	parent.add_child(Build.box(Vector3(len_x + over * 2.0 + 0.1, 0.16, 0.34), coal(), at + Vector3(0, rise + 0.22, 0), Vector3.ZERO, "Ridge"))
	return rise


static func _house(root: Node3D) -> void:
	var h := Node3D.new()
	h.name = "HouseBlock"
	root.add_child(h)
	h.add_child(Build.solid_box(Vector3(11, HOUSE_H, 8), white(), Vector3(0, HOUSE_H * 0.5, 0), Vector3.ZERO, "House"))
	h.add_child(Build.box(Vector3(11.3, 0.5, 8.3), grey(), Vector3(0, 0.2, 0), Vector3.ZERO, "Plinth"))
	for x in [-5.5, 5.5]:
		for z in [-4.0, 4.0]:
			h.add_child(Build.box(Vector3(0.28, HOUSE_H, 0.28), grey(), Vector3(x, HOUSE_H * 0.5, z), Vector3.ZERO, "Corner"))
	var rise := roof(h, Vector3(0, HOUSE_H, 0), 11.0, 8.0)
	# an attic window looking out over the porch
	h.add_child(Build.box(Vector3(2.3, 1.9, 2.6), white(), Vector3(1.9, HOUSE_H + 1.25, 2.2), Vector3.ZERO, "Dormer"))
	var dr := Node3D.new()
	dr.position = Vector3(1.9, HOUSE_H + 2.2, 2.0)
	dr.rotation_degrees.y = 90.0
	h.add_child(dr)
	roof(dr, Vector3.ZERO, 2.8, 2.3, 0.25)
	window(h, Vector3(1.9, HOUSE_H + 1.35, 3.52), Vector2(1.1, 1.0), 0.0, false)
	# chimney with a wisp of smoke: someone is home
	h.add_child(Build.box(Vector3(0.95, 3.0, 0.95), grey(), Vector3(-3.4, HOUSE_H + rise - 0.2, -1.1), Vector3.ZERO, "Chimney"))
	h.add_child(Build.box(Vector3(1.2, 0.2, 1.2), coal(), Vector3(-3.4, HOUSE_H + rise + 1.35, -1.1), Vector3.ZERO, "ChimneyCap"))
	h.add_child(_smoke(Vector3(-3.4, HOUSE_H + rise + 1.6, -1.1)))
	# door, its frame and lamp
	h.add_child(Build.box(Vector3(1.5, 2.6, 0.14), grey(), Vector3(-2.5, 1.55, 4.02), Vector3.ZERO, "DoorFrame"))
	h.add_child(Build.box(Vector3(1.15, 2.3, 0.12), coal(), Vector3(-2.5, 1.42, 4.08), Vector3.ZERO, "Door"))
	h.add_child(Build.box(Vector3(0.6, 0.55, 0.05), lit(), Vector3(-2.5, 2.1, 4.14), Vector3.ZERO, "DoorPane"))
	h.add_child(Build.sphere(0.05, grey(), Vector3(-2.08, 1.35, 4.18), Vector3.ONE, "Knob"))
	h.add_child(Build.box(Vector3(0.16, 0.26, 0.16), lit(), Vector3(-1.45, 2.35, 4.16), Vector3.ZERO, "PorchLamp"))
	var pl := OmniLight3D.new()
	pl.position = Vector3(-1.45, 2.3, 4.9)
	pl.light_color = Color(1.0, 0.80, 0.52)
	pl.light_energy = 1.3
	pl.omni_range = 6.0
	h.add_child(pl)
	window(h, Vector3(2.4, 1.85, 4.03), Vector2(1.7, 1.3))
	window(h, Vector3(-4.5, 1.85, 4.03), Vector2(0.8, 1.2), 0.0, false)
	window(h, Vector3(5.53, 1.85, 0.6), Vector2(1.5, 1.3), 90.0)
	window(h, Vector3(5.53, HOUSE_H + 1.15, 0.0), Vector2(0.9, 0.9), 90.0, false)
	window(h, Vector3(1.5, 1.85, -4.03), Vector2(1.5, 1.3), 180.0)
	# porch: deck, step, posts, rail, its own roof, a bench and boots
	var deck := ToonMat.make(Color(0.46, 0.46, 0.49))
	h.add_child(Build.solid_box(Vector3(5.6, 0.25, 2.3), deck, Vector3(-2.4, 0.12, 5.2), Vector3.ZERO, "Porch"))
	h.add_child(Build.box(Vector3(1.8, 0.12, 0.5), deck, Vector3(-2.5, 0.06, 6.6), Vector3.ZERO, "Step"))
	for px in [-5.0, -3.6, -1.3, 0.2]:
		h.add_child(Build.box(Vector3(0.16, 2.6, 0.16), white(), Vector3(px, 1.45, 6.2), Vector3.ZERO, "PorchPost"))
	for r in [[-4.3, 1.4], [-0.55, 1.5]]:
		h.add_child(Build.box(Vector3(r[1], 0.09, 0.09), white(), Vector3(r[0], 1.12, 6.2), Vector3.ZERO, "Rail"))
		h.add_child(Build.box(Vector3(r[1], 0.07, 0.07), white(), Vector3(r[0], 0.70, 6.2), Vector3.ZERO, "Rail"))
	h.add_child(Build.box(Vector3(6.1, 0.18, 2.9), SnowMat.make(Color(0.17, 0.17, 0.20), 0.014, 0.92, 0.45), Vector3(-2.4, 2.95, 5.3), Vector3(12, 0, 0), "PorchRoof"))
	h.add_child(Build.box(Vector3(1.3, 0.08, 0.42), coal(), Vector3(-0.55, 0.68, 4.6), Vector3.ZERO, "Bench"))
	for bx in [-1.05, -0.05]:
		h.add_child(Build.box(Vector3(0.08, 0.42, 0.38), coal(), Vector3(bx, 0.45, 4.6), Vector3.ZERO, "BenchLeg"))
	for k in 2:
		h.add_child(Build.box(Vector3(0.12, 0.30, 0.26), coal(), Vector3(-3.55 + k * 0.17, 0.4, 4.4), Vector3(0, 8 - k * 14, 0), "Boot"))
	# a television aerial, a little bent
	h.add_child(Build.box(Vector3(0.05, 1.9, 0.05), coal(), Vector3(4.4, HOUSE_H + rise + 0.9, 0), Vector3(0, 0, -4), "Aerial"))
	for k in 3:
		h.add_child(Build.box(Vector3(0.04, 0.04, 1.1 - k * 0.25), coal(), Vector3(4.45, HOUSE_H + rise + 1.2 + k * 0.28, 0), Vector3(0, 12, 0), "AerialBar"))


static func _smoke(at: Vector3) -> CPUParticles3D:
	var s := CPUParticles3D.new()
	s.name = "ChimneySmoke"
	s.position = at
	s.amount = 40
	s.lifetime = 6.0
	s.preprocess = 6.0
	s.direction = Vector3(0.35, 1, 0)
	s.spread = 8.0
	s.gravity = Vector3(0.12, 0.05, 0)
	s.initial_velocity_min = 0.7
	s.initial_velocity_max = 1.1
	s.scale_amount_min = 0.5
	s.scale_amount_max = 1.0
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1.6))
	s.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(0.80, 0.81, 0.84, 0.28))
	fade.set_color(1, Color(0.80, 0.81, 0.84, 0.0))
	s.color_ramp = fade
	var sm := SphereMesh.new()
	sm.radius = 0.45
	sm.height = 0.9
	sm.radial_segments = 10
	sm.rings = 5
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	sm.material = m
	s.mesh = sm
	return s


## The old garage beside the house, full of everything but a car.
static func _garage(root: Node3D) -> void:
	var g := Node3D.new()
	g.name = "GarageBlock"
	g.position = Vector3(-10, 0, 1.0)
	root.add_child(g)
	g.add_child(Build.solid_box(Vector3(6.6, 2.9, 6), grey(), Vector3(0, 1.45, 0), Vector3.ZERO, "Garage"))
	roof(g, Vector3(0, 2.9, 0), 6.6, 6.0, 0.45)
	g.add_child(Build.box(Vector3(3.6, 2.4, 0.10), white(), Vector3(-0.6, 1.2, 3.03), Vector3.ZERO, "GarageDoor"))
	for k in 5:
		g.add_child(Build.box(Vector3(3.6, 0.04, 0.04), coal(), Vector3(-0.6, 0.4 + k * 0.45, 3.09), Vector3.ZERO, "Slat"))
	g.add_child(Build.box(Vector3(0.4, 0.07, 0.08), coal(), Vector3(-0.6, 0.75, 3.12), Vector3.ZERO, "Handle"))


## The canvas garage: poles, a pitched canvas, three walls, open to the lane.
static func _tent(b, root: Node3D) -> void:
	var t := Node3D.new()
	t.name = "VanTent"
	t.position = TENT
	root.add_child(t)
	var canvas := StandardMaterial3D.new()
	canvas.albedo_color = Color(0.86, 0.86, 0.88)
	canvas.roughness = 1.0
	canvas.metallic_specular = 0.0
	canvas.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	canvas.cull_mode = BaseMaterial3D.CULL_DISABLED
	var dark := canvas.duplicate() as StandardMaterial3D
	dark.albedo_color = Color(0.30, 0.31, 0.34)
	var pole := coal()
	var w := TENT_SIZE.x
	var e := TENT_SIZE.y
	var l := TENT_SIZE.z
	var pitch := 24.0
	var rise := w * 0.5 * tan(deg_to_rad(pitch))
	var body := StaticBody3D.new()
	body.name = "TentBody"
	t.add_child(body)
	for z in [-l * 0.5, -l * 0.17, l * 0.17, l * 0.5]:
		for s in [-1.0, 1.0]:
			t.add_child(Build.cyl(0.07, e + 0.5, pole, Vector3(s * w * 0.5, e * 0.5 - 0.25, z), Vector3.ZERO, 8, "Pole"))
			t.add_child(Build.box(Vector3(w * 0.5 / cos(deg_to_rad(pitch)), 0.09, 0.09), pole,
				Vector3(s * w * 0.25, e + rise * 0.5, z), Vector3(0, 0, -s * pitch), "Rafter"))
	t.add_child(Build.box(Vector3(0.09, 0.09, l), pole, Vector3(0, e + rise, 0), Vector3.ZERO, "RidgePole"))
	# canvas in bays, each sagging a touch differently, every other one darker
	for k in 3:
		var z := (float(k) - 1.0) * l / 3.0
		for s in [-1.0, 1.0]:
			t.add_child(Build.box(Vector3((w * 0.5 + 0.35) / cos(deg_to_rad(pitch)), 0.05, l / 3.0 + 0.02), dark if k == 1 else canvas,
				Vector3(s * (w * 0.25 + 0.17), e + rise * 0.5 + 0.0 - 0.02 * k, z), Vector3(0, 0, -s * (pitch + 0.8 * (k - 1))), "Canvas"))
			t.add_child(Build.box(Vector3(0.05, 0.42, l / 3.0), dark, Vector3(s * (w * 0.5 + 0.34), e - 0.42, z), Vector3.ZERO, "Valance"))
	for s in [-1.0, 1.0]:
		# the side walls stop short of the mouth: the front bay is rolled up
		t.add_child(Build.box(Vector3(0.05, e, l * 0.66), canvas, Vector3(s * w * 0.5, e * 0.5, -l * 0.17), Vector3.ZERO, "Wall"))
		t.add_child(Build.cyl(0.16, l * 0.32, canvas, Vector3(s * w * 0.5, e - 0.2, l * 0.335), Vector3(90, 0, 0), 10, "RolledWall"))
		body.add_child(_col(Vector3(0.14, e, l * 0.66), Vector3(s * w * 0.5, e * 0.5, -l * 0.17)))
		body.add_child(_col(Vector3(0.16, e, 0.16), Vector3(s * w * 0.5, e * 0.5, l * 0.5)))
		# guy ropes and pegs
		for z in [-l * 0.5, l * 0.5]:
			var a := Vector3(s * w * 0.5, e, z)
			var g := Vector3(s * (w * 0.5 + 1.5), 0.05, z + signf(z) * 0.5)
			var d := g - a
			var rope := Build.box(Vector3(0.03, 0.03, d.length()), white(), Vector3.ZERO, Vector3.ZERO, "Rope")
			rope.transform = Transform3D(Basis.looking_at(d.normalized(), Vector3.UP), (a + g) * 0.5)
			t.add_child(rope)
			t.add_child(Build.box(Vector3(0.06, 0.35, 0.06), pole, g, Vector3(0, 0, s * 18.0), "Peg"))
	t.add_child(Build.box(Vector3(w, e, 0.05), canvas, Vector3(0, e * 0.5, -l * 0.5), Vector3.ZERO, "BackWall"))
	var pm := PrismMesh.new()
	pm.size = Vector3(w, rise, 0.05)
	t.add_child(Build.node(pm, canvas, Transform3D(Basis(), Vector3(0, e + rise * 0.5, -l * 0.5)), "BackGable"))
	body.add_child(_col(Vector3(w, e, 0.14), Vector3(0, e * 0.5, -l * 0.5)))
	_workshop(b, root, t, w, e, l, rise)


## Tidy and ready to work in: a floor, a bench with everything on its painted place, a tool board, good light, and room
## to walk all the way round the van (the user, 2026-12-28).
static func _workshop(b, root: Node3D, t: Node3D, w: float, e: float, l: float, rise: float) -> void:
	var paint := ToonMat.make(Color(0.95, 0.95, 0.95), 0.0)
	var black := coal()
	var board := ToonMat.make(Color(0.34, 0.35, 0.38), 0.006)
	t.add_child(_floor(b, root, Rect2(-w * 0.5 + 0.06, -l * 0.5 + 0.06, w - 0.12, l + 0.3), 0.045, ToonMat.make(Color(0.56, 0.57, 0.60), 0.0)))
	for r in [Rect2(-1.75, -3.6, 0.09, 8.9), Rect2(1.66, -3.6, 0.09, 8.9), Rect2(-1.75, -3.69, 3.5, 0.09)]:      # the van's place
		t.add_child(_floor(b, root, r, 0.066, paint))
	# light: two tubes under the ridge and one over the bench
	for z in [2.7, -2.2]:
		t.add_child(Build.box(Vector3(0.10, 0.06, 1.7), lit(), Vector3(0, e + rise - 0.30, z), Vector3.ZERO, "Tube"))
		t.add_child(Build.box(Vector3(0.20, 0.03, 1.8), black, Vector3(0, e + rise - 0.25, z), Vector3.ZERO, "TubeRail"))
	t.add_child(Build.box(Vector3(0.10, 0.05, 2.6), lit(), Vector3(-w * 0.5 + 0.62, 2.58, -0.6), Vector3.ZERO, "Tube"))
	t.add_child(Build.box(Vector3(0.24, 0.03, 2.7), black, Vector3(-w * 0.5 + 0.62, 2.62, -0.6), Vector3.ZERO, "TubeRail"))
	for z in [-1.7, 0.5]:
		t.add_child(Build.box(Vector3(0.62, 0.03, 0.03), black, Vector3(-w * 0.5 + 0.31, 2.65, z), Vector3.ZERO, "TubeArm"))
	for q in [[Vector3(0.6, e + 0.2, 2.9), 2.0, 9.0], [Vector3(-2.3, 2.5, 0.6), 1.7, 6.0], [Vector3(1.4, e, -3.0), 1.3, 8.0]]:
		var li := OmniLight3D.new()
		li.name = "TentLight"
		li.position = q[0]
		li.light_color = Color(1.0, 0.93, 0.82)
		li.light_energy = q[1]
		li.omni_range = q[2]
		li.omni_attenuation = 1.1
		t.add_child(li)
	# the bench: a black top on closed white sides, drawers, and each thing's own shape painted where it lies
	var bz := BENCH_SIZE.z
	t.add_child(Build.solid_box(Vector3(BENCH_SIZE.x, 0.852, bz), white(), BENCH + Vector3(0, 0.426, 0), Vector3.ZERO, "Workbench"))
	t.add_child(Build.solid_box(Vector3(BENCH_SIZE.x + 0.05, 0.05, bz + 0.05), board, BENCH + Vector3(0, 0.878, 0), Vector3.ZERO, "BenchTop"))
	for k in 6:
		var z := BENCH.z + bz * 0.5 - 0.38 - k * 0.73
		t.add_child(Build.box(Vector3(0.02, 0.24, 0.66), grey(), Vector3(BENCH.x + BENCH_SIZE.x * 0.5, 0.70, z), Vector3.ZERO, "Drawer"))
		t.add_child(Build.box(Vector3(0.02, 0.025, 0.22), black, Vector3(BENCH.x + BENCH_SIZE.x * 0.5 + 0.02, 0.74, z), Vector3.ZERO, "Handle"))
	var on := func(what: String, size: Vector2, off := Vector2.ZERO) -> void:
		var at: Vector3 = ON_BENCH[what]
		t.add_child(Build.box(Vector3(size.x, 0.006, size.y), paint, Vector3(at.x + off.x, 0.906, at.z + off.y), Vector3.ZERO, "Outline"))
	on.call("tape", Vector2(0.24, 0.24))
	on.call("jug", Vector2(0.24, 0.32))
	on.call("can", Vector2(0.28, 0.46))
	on.call("brace", Vector2(0.44, 0.10), Vector2(0.0, -0.24))
	on.call("brace", Vector2(0.10, 0.34), Vector2(0.0, -0.10))
	# the wall over it: his drawings on one board, first the wheel, then a drawing over each thing; then the tools
	var wall := Node3D.new()
	wall.name = "Drawings"
	wall.position = Vector3(-w * 0.5 + 0.08, 0, 0)
	wall.rotation_degrees.y = 90.0          # its X runs from the mouth to the back, left to right for who reads it
	t.add_child(wall)
	wall.add_child(Build.box(Vector3(6.05, 1.12, 0.04), board, Vector3(1.32, 1.72, 0), Vector3.ZERO, "Board"))
	var sheets := preload("res://scripts/world/HomeSheets.gd")
	for q in [["wheel", "1", "Wheel on", -1.36], ["nuts", "2", "All five nuts, tight", -0.76], ["down", "3", "Jack down", -0.16],
			["tape", "4", "It drips: tape it", 0.62], ["coolant", "5", "Bonnet up, coolant in", 1.25], ["fuel", "6", "Petrol in", 1.88]]:
		var s: Node3D = sheets.sheet(q[0], q[1], q[2])
		s.position = Vector3(float(q[3]), 1.80, 0.028)
		wall.add_child(s)
	_tools(wall, black, paint)
	# along the back: a cabinet with two tins, a pile of tyres
	t.add_child(Build.solid_box(Vector3(1.7, 1.05, 0.5), white(), Vector3(0.9, 0.525, -l * 0.5 + 0.36), Vector3.ZERO, "Cabinet"))
	for x in [0.48, 1.32]:
		t.add_child(Build.box(Vector3(0.80, 0.90, 0.02), grey(), Vector3(x, 0.54, -l * 0.5 + 0.62), Vector3.ZERO, "CabinetDoor"))
	for x in [0.35, 0.65]:
		t.add_child(Build.cyl(0.10, 0.22, grey(), Vector3(x, 1.16, -l * 0.5 + 0.36), Vector3.ZERO, 14, "Tin"))
	for k in 3:
		t.add_child(Build.solid_cyl(0.42, 0.24, _m(Color(0.13, 0.13, 0.15)), Vector3(w * 0.5 - 0.66, 0.15 + k * 0.25, -l * 0.5 + 0.66), Vector3.ZERO, "OldTyre"))


## Hand tools on hooks, the shape of each painted white behind it.
static func _tools(wall: Node3D, black: Material, paint: Material) -> void:
	var one := func(x: float, y: float, sx: float, sy: float) -> void:
		wall.add_child(Build.box(Vector3(sx + 0.03, sy + 0.03, 0.006), paint, Vector3(x, y, 0.028), Vector3.ZERO, "Shape"))
		wall.add_child(Build.box(Vector3(sx, sy, 0.02), black, Vector3(x, y, 0.04), Vector3.ZERO, "Tool"))
	for k in 5:                                # spanners, the longest first
		var long := 0.44 - 0.06 * k
		one.call(2.50 + k * 0.13, 2.12 - long * 0.5, 0.03, long)
		one.call(2.50 + k * 0.13, 2.12, 0.065, 0.055)
	one.call(3.35, 1.92, 0.04, 0.36)           # a hammer
	one.call(3.35, 2.10, 0.20, 0.07)
	one.call(3.80, 1.98, 0.04, 0.30)           # a screwdriver
	one.call(3.80, 2.10, 0.06, 0.14)
	one.call(4.05, 1.95, 0.05, 0.34)
	one.call(3.05, 1.42, 1.1, 0.05)            # a saw's blade and grip
	one.call(3.66, 1.42, 0.14, 0.16)


## A piece of floor that follows the ground, `r` in the canvas garage's frame (x, z).
static func _floor(b, root: Node3D, r: Rect2, up: float, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := maxi(1, int(ceil(r.size.x / 0.6)))
	var nz := maxi(1, int(ceil(r.size.y / 0.6)))
	var at := func(i: int, j: int) -> Vector3:
		return _g(b, root, TENT.x + r.position.x + r.size.x * i / nx, TENT.z + r.position.y + r.size.y * j / nz, up) - TENT
	for i in nx:
		for j in nz:
			for v: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				st.add_vertex(at.call(v.x, v.y))
	st.generate_normals()
	var mi := Build.node(st.commit(), mat, Transform3D.IDENTITY, "Floor")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _col(size: Vector3, at: Vector3) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = at
	return cs


## Stands on the ground wherever it is put (root-local x / z).
static func _g(b, root: Node3D, x: float, z: float, up := 0.0) -> Vector3:
	var w := root.transform * Vector3(x, 0, z)
	return Vector3(x, b._h(w.x, w.z) - root.position.y + up, z)


static func _yard(b, root: Node3D) -> void:
	var y := Node3D.new()
	y.name = "Yard"
	root.add_child(y)
	# washing: sheets, stiff with frost
	for lx in [8.0, 14.0]:
		y.add_child(Build.box(Vector3(0.12, 2.3, 0.12), coal(), _g(b, root, lx, -1.5, 1.1), Vector3.ZERO, "LinePost"))
	y.add_child(Build.box(Vector3(6.0, 0.02, 0.02), white(), _g(b, root, 11.0, -1.5, 2.15), Vector3.ZERO, "Line"))
	var cloth := [Color(0.95, 0.95, 0.96), Color(0.55, 0.56, 0.60), Color(0.95, 0.95, 0.96), Color(0.24, 0.24, 0.27)]
	for k in 4:
		y.add_child(Build.box(Vector3([1.3, 0.8, 1.1, 0.7][k], [1.3, 0.8, 1.2, 0.95][k], 0.03), _m(cloth[k], 0.008),
			_g(b, root, 8.9 + k * 1.35, -1.5, 2.13 - [0.65, 0.4, 0.6, 0.48][k]), Vector3(2.0 - k, 0, 0), "Washing"))
	# firewood under the side wall, the stump and the axe
	for r in 4:
		for k in 9 - r % 2:
			y.add_child(Build.cyl(0.15, 0.7, grey() if (k + r) % 3 else white(), Vector3(6.05, 0.17 + r * 0.27, -3.3 + k * 0.31 + 0.15 * (r % 2)), Vector3(0, 0, 90), 7, "Log"))
	y.add_child(Build.solid_cyl(0.36, 0.55, grey(), _g(b, root, 8.3, 2.6, 0.26), Vector3.ZERO, "Stump"))
	y.add_child(Build.box(Vector3(0.05, 0.75, 0.05), coal(), _g(b, root, 8.3, 2.6, 0.85), Vector3(0, 20, 28), "AxeHandle"))
	y.add_child(Build.box(Vector3(0.24, 0.15, 0.05), white(), _g(b, root, 8.48, 2.6, 0.57), Vector3(0, 20, 28), "AxeHead"))
	# vegetable patch, put to bed for the winter
	y.add_child(Build.box(Vector3(5.0, 0.16, 3.0), SnowMat.make(Color(0.25, 0.22, 0.20), 0.01, 0.92, 0.15), _g(b, root, 11.0, 5.5, 0.05), Vector3.ZERO, "VegPatch"))
	for k in 8:
		y.add_child(Build.sphere(0.2, _m(Color(0.45, 0.52, 0.46), 0.008), _g(b, root, 9.2 + (k % 4) * 1.2, 4.8 + (k / 4) * 1.4, 0.2), Vector3(1, 0.7, 1), "Cabbage"))
	# a fire pit with seats that don't match
	var pit := Vector2(4.5, 13.0)
	for k in 9:
		var a := TAU * k / 9.0
		y.add_child(Build.box(Vector3(0.34, 0.26, 0.26), grey(), _g(b, root, pit.x + cos(a) * 0.75, pit.y + sin(a) * 0.75, 0.08), Vector3(0, -rad_to_deg(a), 8), "PitStone"))
	y.add_child(Build.cyl(0.6, 0.06, coal(), _g(b, root, pit.x, pit.y, 0.03), Vector3.ZERO, 12, "Ash"))
	y.add_child(Build.solid_cyl(0.28, 0.5, grey(), _g(b, root, pit.x + 1.7, pit.y + 0.4, 0.22), Vector3.ZERO, "SeatLog"))
	y.add_child(Build.solid_box(Vector3(0.6, 0.5, 0.5), white(), _g(b, root, pit.x - 0.3, pit.y + 1.8, 0.22), Vector3(0, 25, 0), "SeatCrate"))
	# stepping stones from the porch towards the lane
	for k in 9:
		y.add_child(Build.cyl(0.42 - 0.05 * (k % 3), 0.06, grey(), _g(b, root, -2.4 + 0.35 * sin(k * 1.7) - k * 0.12, 7.8 + k * 1.15, 0.05), Vector3(0, k * 40, 0), 7, "SteppingStone"))
	# rain barrel at the corner, a bin, a sledge left where it stopped
	y.add_child(Build.solid_cyl(0.42, 1.05, coal(), Vector3(6.1, 0.52, 3.6), Vector3.ZERO, "RainBarrel"))
	y.add_child(Build.box(Vector3(0.12, HOUSE_H, 0.12), grey(), Vector3(5.75, HOUSE_H * 0.5 + 0.4, 4.15), Vector3.ZERO, "Downpipe"))
	y.add_child(Build.box(Vector3(0.5, 0.05, 1.2), white(), _g(b, root, 1.3, 17.5, 0.22), Vector3(0, 35, 0), "Sledge"))
	for s in [-1.0, 1.0]:
		var o := Vector3(s * 0.2, 0, 0).rotated(Vector3.UP, deg_to_rad(35.0))
		y.add_child(Build.box(Vector3(0.05, 0.18, 1.3), coal(), _g(b, root, 1.3 + o.x, 17.5 + o.z, 0.11), Vector3(0, 35, 0), "Runner"))


## Where the van drives out, from the canvas garage's mouth to the middle of the lane, in the world. One line for all who
## clear it: the ploughed drive, the banks along the lane (List 14, 2 and 3).
static func way_out(home: Transform3D, mouth: Vector3) -> Array[Vector3]:
	var a := TENT + Vector3(0, 0, -TENT_SIZE.z * 0.5)
	var c := home.affine_inverse() * mouth
	var mid := Vector3(a.x, 0, lerpf(a.z, c.z, 0.62))
	var from := TENT.z + TENT_SIZE.z * 0.5 + 0.36         # where the garage's floor ends
	var out: Array[Vector3] = [home * Vector3(a.x, 0, from)]
	for k in 61:
		var t := k / 60.0
		var p := a.lerp(mid, t).lerp(mid.lerp(c, t), t)
		if p.z > from + 0.4:
			out.append(home * p)
	return out


## P1's home stands here, its door to the lane (LevelLandmarks._homestead).
static func home_at(lane: Route) -> Transform3D:
	var to := lane.point(6) - LevelBuilder.HOMESTEAD
	to.y = 0.0
	return Transform3D(Basis.looking_at(-to, Vector3.UP), LevelBuilder.HOMESTEAD)


## The drive from the canvas garage down to the lane, laid on the ground.
static func drive(b, root: Node3D, to_world: Vector3) -> void:
	var inv := root.transform.affine_inverse()
	var a := TENT + Vector3(0, 0, TENT_SIZE.z * 0.5 + 0.33)
	var c := inv * to_world
	var mid := Vector3(a.x, 0, lerpf(a.z, c.z, 0.62))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 44
	var rows: Array = []
	for k in n + 1:
		var t := float(k) / n
		var p := a.lerp(mid, t).lerp(mid.lerp(c, t), t)
		var d := (mid - a).lerp(c - mid, t)
		d.y = 0.0
		var side := d.normalized().cross(Vector3.UP)
		var half := 2.3 + 0.18 * sin(k * 1.3) + 1.4 * smoothstep(0.82, 1.0, t)
		var row: Array = []
		for j in 5:
			var q := p + side * lerpf(-half, half, j / 4.0)
			var g := _g(b, root, q.x, q.z, 0.05 if j in [1, 2, 3] else 0.0)
			row.append(g)
		rows.append(row)
	for k in n:
		for j in 4:
			for v in [rows[k][j], rows[k + 1][j], rows[k + 1][j + 1], rows[k][j], rows[k + 1][j + 1], rows[k][j + 1]]:
				st.add_vertex(v)
	st.generate_normals()
	var m := SnowMat.make(Color(0.42, 0.40, 0.39), 0.0, 0.95, -0.12, "cull_disabled")
	var mi := MeshInstance3D.new()
	mi.name = "Drive"
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
