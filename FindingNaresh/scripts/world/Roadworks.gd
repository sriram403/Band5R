class_name Roadworks
extends RefCounted

## The puncture on the way to P2's house (the user, 2026-12-23: it has to make
## sense, you can see the nails, and there is no way round).
## A crew was relaying the right half of the lane when the cold stopped them.
## Their trailer still stands on the left verge with its tailboard down: the
## fence timber and a crate of nails slid off it and burst over the only open
## lane. A field fence runs out from the works on both sides into the trees.
## Places are given as (s, x): metres along the lane from sample AT (on
## towards P2's is +), and metres right of its middle.

const AT := 520
const DIG_X := 1.95                  ## the edge of the dug-up half
const DIG_A := -12.0                 ## where the dug-up half begins and ends (s)
const DIG_B := 5.0
const CRATE := Vector2(0.4, -4.3)    ## the burst crate (s, x)


static func build(b) -> Node3D:
	var lane: Route = b.network.road("home_lane")
	var root := Node3D.new()
	root.name = "RoadworksNails"
	root.position = lane.point(AT)
	b.world.add_child(root)
	_warning(b, lane, root)
	_dig(b, lane, root)
	_trailer(b, lane, root)
	var mm := _spill(b, lane, root)
	_trap(lane, root, mm)
	_closed_sides(b, lane)
	Build.join(root)
	b.poi["roadworks_nails"] = root.position
	return root


# --- where things stand ----------------------------------------------------------

## Root-local point at (s, x): on the asphalt or its shoulder, else on the ground.
static func _p(b, lane: Route, s: float, x: float, up := 0.0) -> Vector3:
	var q := AT + s / Route.SAMPLE_SPACING
	var i := floori(q)
	var c := lane.point(i).lerp(lane.point(i + 1), q - i)
	var w := c + lane.right(i).lerp(lane.right(i + 1), q - i).normalized() * x
	w.y = c.y + 0.05
	if absf(x) > Landscape.ROAD_HALF:
		var g: float = b._h(w.x, w.z)
		w.y = maxf(g, c.y + 0.025) if absf(x) < Landscape.ROAD_HALF + Landscape.SHOULDER else g
	return w - lane.point(AT) + Vector3.UP * up


## -Z on along the lane (following its slope when `tilt`), +X to its right.
static func _b(lane: Route, s: float, yaw := 0.0, tilt := false) -> Basis:
	var f := lane.forward(roundi(AT + s / Route.SAMPLE_SPACING))
	if not tilt:
		f.y = 0.0
	return Basis.looking_at(f.normalized(), Vector3.UP) * Basis(Vector3.UP, deg_to_rad(yaw))


static func _put(root: Node3D, nm: String, at: Vector3, basis: Basis) -> Node3D:
	var n := Node3D.new()
	n.name = nm
	n.transform = Transform3D(basis, at)
	root.add_child(n)
	return n


static func _white() -> StandardMaterial3D:
	return ToonMat.make(Color(0.94, 0.94, 0.95))


static func _dark() -> StandardMaterial3D:
	return ToonMat.make(Color(0.15, 0.15, 0.17))


static func _wood() -> StandardMaterial3D:
	return ToonMat.make(Color(0.76, 0.76, 0.78), 0.01)


static func _red() -> StandardMaterial3D:
	return ToonMat.make(Color(0.84, 0.10, 0.13), 0.006)


# --- the works -------------------------------------------------------------------

static func _warning(b, lane: Route, root: Node3D) -> void:
	_warning_sign(_put(root, "WarningBoard", _p(b, lane, -60.0, -6.7), _b(lane, -60.0, 4.0)))
	_keep_left(_put(root, "KeepLeftBoard", _p(b, lane, DIG_A - 1.3, 3.8), _b(lane, DIG_A - 1.3, -5.0)))
	# cones lead over from the right-hand edge to the open lane; one was blown over
	var row := [[-35.0, 4.7], [-30.2, 4.2], [-25.8, 3.75], [-21.5, 3.1], [-17.6, 2.75], [-14.3, 2.2]]
	for k in row.size():
		var s := float(row[k][0])
		var down := k == 2
		var n := _put(root, "Cone", _p(b, lane, s, float(row[k][1]), 0.2 if down else 0.0), _b(lane, s, k * 37.0))
		if down:
			n.basis = n.basis * Basis(Vector3.BACK, deg_to_rad(82.0))
		_cone(n)
	for q in [[7.2, 2.6], [7.6, 4.5]]:
		_cone(_put(root, "Cone", _p(b, lane, float(q[0]), float(q[1])), _b(lane, float(q[0]), 20.0)))


## A road sign's face: a white plate with a black edge, its front at z = 0.03.
static func _plate(n: Node3D, size: Vector2, y: float) -> void:
	n.add_child(Build.solid_box(Vector3(size.x, size.y, 0.03), _dark(), Vector3(0, y, 0), Vector3.ZERO, "PlateEdge"))
	n.add_child(Build.box(Vector3(size.x - 0.09, size.y - 0.09, 0.03), _white(), Vector3(0, y, 0.015), Vector3.ZERO, "Plate"))


static func _words(n: Node3D, text: String, y: float, size: float) -> void:
	var l := Build.label3d(text, Vector3(0, y, 0.045), Vector3.ZERO, size, Color(0.08, 0.08, 0.10))
	l.outline_size = 0
	n.add_child(l)


## A flat bar of a drawn symbol, `turn` degrees anticlockwise.
static func _bar(n: Node3D, size: Vector2, at: Vector2, turn := 0.0) -> void:
	n.add_child(Build.box(Vector3(size.x, size.y, 0.015), _dark(), Vector3(at.x, at.y, 0.031), Vector3(0, 0, turn), "Symbol"))


## The crew's warning on the verge: two steel posts set in the ground, the
## triangle with the digging man, and below it what comes and how far off.
static func _warning_sign(n: Node3D) -> void:
	var steel := ToonMat.make(Color(0.50, 0.51, 0.54))
	for x in [-0.38, 0.38]:
		n.add_child(Build.cyl(0.038, 2.86, steel, Vector3(x, 0.93, -0.06), Vector3.ZERO, 10, "Post"))
		n.add_child(Build.box(Vector3(0.30, 0.34, 0.30), steel, Vector3(x, -0.09, -0.06), Vector3.ZERO, "PostFoot"))
	for y in [1.46, 1.96]:
		n.add_child(Build.box(Vector3(1.6, 0.05, 0.03), steel, Vector3(0, y, -0.03), Vector3.ZERO, "Clamp"))
	_plate(n, Vector2(2.0, 0.95), 1.71)
	_words(n, "ROAD WORKS", 1.92, 0.26)
	_words(n, "60 m", 1.54, 0.38)
	var tri := Node3D.new()
	tri.name = "Triangle"
	tri.position.y = 2.22
	n.add_child(tri)
	for e in [[Vector3(1.05, 0.91, 0.03), 0.455, 0.0, _dark()], [Vector3(0.80, 0.693, 0.03), 0.419, 0.015, _white()]]:
		var pm := PrismMesh.new()
		pm.size = e[0]
		tri.add_child(Build.node(pm, e[3], Transform3D(Basis(), Vector3(0, e[1], e[2])), "Face"))
	_bar(tri, Vector2(0.045, 0.20), Vector2(-0.12, 0.21), -14.0)
	_bar(tri, Vector2(0.045, 0.20), Vector2(-0.03, 0.21), 14.0)
	_bar(tri, Vector2(0.08, 0.20), Vector2(-0.045, 0.37), -20.0)
	tri.add_child(Build.cyl(0.042, 0.015, _dark(), Vector3(0.01, 0.515, 0.031), Vector3(90, 0, 0), 14, "Head"))
	_bar(tri, Vector2(0.032, 0.14), Vector2(0.03, 0.385), 27.0)
	_bar(tri, Vector2(0.024, 0.27), Vector2(0.10, 0.285), 43.0)
	var heap := PrismMesh.new()
	heap.size = Vector3(0.20, 0.10, 0.015)
	tri.add_child(Build.node(heap, _dark(), Transform3D(Basis(), Vector3(0.21, 0.165, 0.031)), "Heap"))
	var body := StaticBody3D.new()
	body.name = "PostsBody"
	body.add_child(HomeYard._col(Vector3(0.9, 1.3, 0.14), Vector3(0, 0.62, -0.06)))
	n.add_child(body)


## A low sign on its own feet at the head of the works: keep left, with an arrow.
static func _keep_left(n: Node3D) -> void:
	for x in [-0.55, 0.55]:
		n.add_child(Build.box(Vector3(0.06, 1.5, 0.05), _dark(), Vector3(x, 0.79, -0.05), Vector3.ZERO, "Leg"))
		n.add_child(Build.box(Vector3(0.10, 0.08, 0.70), _dark(), Vector3(x, 0.04, -0.05), Vector3.ZERO, "Foot"))
	_plate(n, Vector2(1.6, 0.85), 1.30)
	_words(n, "KEEP LEFT", 1.50, 0.23)
	_bar(n, Vector2(0.74, 0.075), Vector2(0.04, 1.15))
	_bar(n, Vector2(0.28, 0.075), Vector2(-0.27, 1.232), 45.0)
	_bar(n, Vector2(0.28, 0.075), Vector2(-0.27, 1.068), -45.0)


static func _cone(n: Node3D) -> void:
	n.add_child(Build.box(Vector3(0.44, 0.05, 0.44), _dark(), Vector3(0, 0.025, 0), Vector3.ZERO, "ConeFoot"))
	n.add_child(Build.cone(0.18, 0.72, _white(), Vector3(0, 0.41, 0), Vector3.ZERO, 12, "ConeBody"))
	n.add_child(Build.cyl(0.125, 0.14, _dark(), Vector3(0, 0.35, 0), Vector3.ZERO, 12, "ConeBand"))


## A solid board barrier `length` long, on feet.
static func _barrier(n: Node3D, length: float) -> void:
	for s in [-1.0, 1.0]:
		n.add_child(Build.box(Vector3(0.09, 1.1, 0.09), _dark(), Vector3(s * (length * 0.5 - 0.25), 0.55, 0), Vector3.ZERO, "Leg"))
		n.add_child(Build.box(Vector3(0.13, 0.08, 0.6), _dark(), Vector3(s * (length * 0.5 - 0.25), 0.04, 0), Vector3.ZERO, "Foot"))
	var boards := roundi(length / 0.4)
	var w := length / boards
	for k in boards:
		n.add_child(Build.box(Vector3(w, 0.32, 0.06), _dark() if k % 2 == 0 else _white(),
			Vector3(-length * 0.5 + w * (k + 0.5), 0.92, 0), Vector3.ZERO, "Board"))
	n.add_child(Build.box(Vector3(length - 0.3, 0.12, 0.05), _white(), Vector3(0, 0.45, 0), Vector3.ZERO, "Rail"))
	var body := StaticBody3D.new()
	body.name = "BarrierBody"
	body.add_child(HomeYard._col(Vector3(length, 1.2, 0.26), Vector3(0, 0.6, 0)))
	n.add_child(body)


static func _dig(b, lane: Route, root: Node3D) -> void:
	_barrier(_put(root, "BarrierFront", _p(b, lane, DIG_A, 3.75), _b(lane, DIG_A, 2.0)), 4.0)
	_barrier(_put(root, "BarrierBack", _p(b, lane, DIG_B, 3.8), _b(lane, DIG_B, -3.0)), 3.8)
	var turns := [2.0, -2.5, 1.0, 3.0, -1.5]
	for k in 5:
		var s := DIG_A + 1.9 + k * 3.25
		_barrier(_put(root, "BarrierSide", _p(b, lane, s, DIG_X + 0.05 * (k % 2)), _b(lane, s, 90.0 + float(turns[k]))), 3.1)
	# the bare bed where the asphalt was lifted, its edges broken
	var rng := RandomNumberGenerator.new()
	rng.seed = 5200
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array = []
	var s0 := DIG_A + 0.8
	while s0 <= DIG_B - 0.6:
		rows.append([_p(b, lane, s0, 2.4 + rng.randf_range(-0.15, 0.25), 0.03), _p(b, lane, s0, 3.9, 0.03),
			_p(b, lane, s0, 5.3 + rng.randf_range(-0.3, 0.2), 0.06)])
		s0 += 0.7
	for k in rows.size() - 1:
		for j in 2:
			for v in [rows[k][j], rows[k + 1][j], rows[k + 1][j + 1], rows[k][j], rows[k + 1][j + 1], rows[k][j + 1]]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	var bed := ToonMat.make(Color(0.17, 0.16, 0.16), 0.0).duplicate() as StandardMaterial3D
	bed.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := Build.node(st.commit(), bed, Transform3D.IDENTITY, "DugBed")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	# lifted slabs of the old surface along its edges
	var slab := ToonMat.make(Color(0.36, 0.36, 0.39), 0.01)
	for k in 17:
		var s := rng.randf_range(DIG_A + 1.2, DIG_B - 1.0)
		var x := rng.randf_range(2.5, 2.9) if k % 3 == 0 else rng.randf_range(4.4, 5.4)
		var n := _put(root, "Slab", _p(b, lane, s, x, 0.1), _b(lane, s, rng.randf_range(0, 360)))
		n.add_child(Build.box(Vector3(rng.randf_range(0.4, 0.9), 0.11, rng.randf_range(0.35, 0.7)), slab,
			Vector3.ZERO, Vector3(rng.randf_range(-16, 16), 0, rng.randf_range(-16, 16)), "Piece"))
	# what came out of it, heaped on the verge; the shovel left standing in it
	var earth := SnowMat.make(Color(0.30, 0.29, 0.29), 0.012, 0.95, 0.25)
	for q in [[-5.4, 7.3, 1.5, 0.75], [-3.4, 7.7, 1.25, 0.8], [-7.1, 7.6, 1.0, 0.7]]:
		var at := _p(b, lane, float(q[0]), float(q[1]), -0.1)
		root.add_child(Build.dome(float(q[2]), earth, at, Vector3(1, float(q[3]), 1), "Spoil"))
		var body := StaticBody3D.new()
		body.name = "SpoilBody"
		body.add_child(HomeYard._col(Vector3(float(q[2]) * 1.4, 1.2, float(q[2]) * 1.4), at + Vector3.UP * 0.4))
		root.add_child(body)
	var sh := _put(root, "Shovel", _p(b, lane, -4.6, 6.7, 1.0), _b(lane, -4.6) * Basis(Vector3.BACK, deg_to_rad(-14.0)))
	sh.add_child(Build.cyl(0.025, 1.3, _wood(), Vector3(0, 0.3, 0), Vector3.ZERO, 7, "Shaft"))
	sh.add_child(Build.box(Vector3(0.32, 0.05, 0.05), _wood(), Vector3(0, 0.95, 0), Vector3.ZERO, "Grip"))
	sh.add_child(Build.box(Vector3(0.26, 0.36, 0.03), _dark(), Vector3(0, -0.4, 0), Vector3.ZERO, "Blade"))
	for k in 2:
		var pipe := _put(root, "Pipe", _p(b, lane, 0.6 - k * 0.5, 3.6 + k * 0.45, 0.2), _b(lane, 0.0, 6.0 - k * 9.0, true))
		pipe.add_child(Build.cyl(0.16, 3.4, _dark(), Vector3.ZERO, Vector3(90, 0, 0), 12, "Tube"))


## The crew's flat trailer on the left verge, its tail towards the spill.
## Local frame: -Z is the tail end.
static func _trailer(b, lane: Route, root: Node3D) -> void:
	var s := -6.5
	var n := _put(root, "WorksTrailer", _p(b, lane, s, -5.35), _b(lane, s, -6.0, true))
	var deck := SnowMat.make(Color(0.55, 0.55, 0.58), 0.012, 0.92, 0.2)
	n.add_child(Build.box(Vector3(2.2, 0.14, 5.6), deck, Vector3(0, 0.78, 0), Vector3.ZERO, "Deck"))
	n.add_child(Build.box(Vector3(2.0, 0.16, 5.3), _dark(), Vector3(0, 0.64, 0), Vector3.ZERO, "Frame"))
	for x in [-1.0, 1.0]:
		n.add_child(Build.box(Vector3(0.05, 0.42, 5.6), _white(), Vector3(x * 1.08, 1.06, 0), Vector3.ZERO, "SideBoard"))
		for z in [-0.55, 0.55]:
			n.add_child(Build.cyl(0.36, 0.24, _dark(), Vector3(x * 0.92, 0.34, z), Vector3(0, 0, 90), 14, "Wheel"))
		n.add_child(Build.box(Vector3(0.08, 0.7, 0.08), _dark(), Vector3(x * 0.85, 0.32, -2.5), Vector3.ZERO, "Prop"))
	n.add_child(Build.box(Vector3(2.2, 0.42, 0.05), _white(), Vector3(0, 1.06, 2.8), Vector3.ZERO, "HeadBoard"))
	n.add_child(Build.box(Vector3(0.12, 0.12, 1.5), _dark(), Vector3(0, 0.6, 3.4), Vector3.ZERO, "Drawbar"))
	n.add_child(Build.box(Vector3(0.1, 0.6, 0.1), _dark(), Vector3(0, 0.3, 4.0), Vector3.ZERO, "Jockey"))
	# the tailboard hangs open; the load went down over it
	n.add_child(Build.box(Vector3(2.1, 0.05, 0.85), _white(), Vector3(0, 0.42, -3.03), Vector3(-62, 0, 0), "TailBoard"))
	var body := StaticBody3D.new()
	body.name = "TrailerBody"
	body.add_child(HomeYard._col(Vector3(2.25, 1.3, 5.7), Vector3(0, 0.65, 0)))
	n.add_child(body)
	# what is still on it, and a snapped strap
	for k in 5:
		n.add_child(Build.box(Vector3(0.16, 0.09, 3.2 + 0.3 * (k % 3)), _wood(), Vector3(-0.75 + k * 0.2, 0.9 + 0.09 * (k % 2), 0.7 + 0.2 * (k % 2)), Vector3(0, 2.0 * (k % 3 - 1), 0), "Timber"))
	n.add_child(Build.box(Vector3(0.7, 0.55, 0.6), _wood(), Vector3(0.6, 1.13, 2.2), Vector3(0, 12, 0), "Crate"))
	n.add_child(Build.box(Vector3(0.06, 0.02, 1.5), _dark(), Vector3(0.75, 0.87, -1.8), Vector3(0, 24, 0), "Strap"))
	# timber half off the tail, its far ends down on the road
	for q in [[-0.5, 6.0, 0.0], [-0.15, -5.0, 0.05], [0.3, -14.0, 0.0], [0.65, -23.0, 0.04]]:
		var t := Node3D.new()
		t.name = "SlidTimber"
		t.position = Vector3(float(q[0]), 0.88 + float(q[2]), -2.4)
		t.basis = Basis(Vector3.UP, deg_to_rad(float(q[1]))) * Basis(Vector3.RIGHT, deg_to_rad(-15.5))
		n.add_child(t)
		t.add_child(Build.box(Vector3(0.16, 0.09, 3.3), _wood(), Vector3(0, 0, -1.55), Vector3.ZERO, "Timber"))


# --- the spill --------------------------------------------------------------------

## One fence nail, 11 cm, its point up (+Y), standing on its head at y = 0.
static func nail_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part in [[0.018, 0.018, 0.008, 0.004], [0.007, 0.006, 0.085, 0.05], [0.006, 0.0, 0.018, 0.1015]]:
		var c := CylinderMesh.new()
		c.bottom_radius = float(part[0])
		c.top_radius = float(part[1])
		c.height = float(part[2])
		c.radial_segments = 6
		c.rings = 1
		st.append_from(c, 0, Transform3D(Basis(), Vector3(0, float(part[3]), 0)))
	return st.commit()


## Real nails, one draw for all of them.
static func nails(xforms: Array[Transform3D]) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = nail_mesh()
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "Nails"
	mi.multimesh = mm
	mi.material_override = ToonMat.make(Color(0.80, 0.81, 0.84), 0.003, 0.35)
	mi.set_meta("xforms", xforms)      # a headless run can't read them back
	return mi


## How a dropped nail comes to rest: most lie flat, some stand on their heads.
static func nail_rest(rng: RandomNumberGenerator, at: Vector3) -> Transform3D:
	var turn := Basis(Vector3.UP, rng.randf() * TAU)
	if rng.randf() < 0.3:
		return Transform3D(turn * Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.2)), at)
	return Transform3D(turn * Basis(Vector3.RIGHT, PI * 0.5 - 0.1), at + Vector3.UP * 0.018)


static func _spill(b, lane: Route, root: Node3D) -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5201
	var out: Array[Transform3D] = []
	# the crate on its side, burst open towards the lane
	var cs := CRATE.x
	var c := _put(root, "NailCrate", _p(b, lane, cs, CRATE.y, 0.33), _b(lane, cs, 14.0, true))
	var slat := ToonMat.make(Color(0.88, 0.88, 0.89), 0.01)
	c.add_child(Build.box(Vector3(0.9, 0.04, 0.66), slat, Vector3(0, 0.31, 0), Vector3.ZERO, "Side"))
	c.add_child(Build.box(Vector3(0.9, 0.04, 0.66), slat, Vector3(0, -0.31, 0), Vector3.ZERO, "Side"))
	for z in [-0.31, 0.31]:
		c.add_child(Build.box(Vector3(0.9, 0.62, 0.04), slat, Vector3(0, 0, z), Vector3.ZERO, "Side"))
	c.add_child(Build.box(Vector3(0.04, 0.62, 0.62), slat, Vector3(-0.43, 0, 0), Vector3.ZERO, "Bottom"))
	for z in [-0.34, 0.34]:
		c.add_child(Build.box(Vector3(0.94, 0.09, 0.03), _red(), Vector3(0, 0.27, z), Vector3.ZERO, "Band"))
		c.add_child(Build.box(Vector3(0.94, 0.09, 0.03), _red(), Vector3(0, -0.27, z), Vector3.ZERO, "Band"))
	for face in [[Vector3(0, 0, 0.34), Vector3.ZERO], [Vector3(0, 0, -0.34), Vector3(0, 180, 0)], [Vector3(0, 0.34, 0), Vector3(-90, 0, 0)]]:
		var l := Build.label3d("NAILS", face[0], face[1], 0.3, Color(0.80, 0.08, 0.11))
		l.outline_size = 0
		c.add_child(l)
	var hull := StaticBody3D.new()
	hull.name = "CrateBody"
	hull.add_child(HomeYard._col(Vector3(0.9, 0.66, 0.66), Vector3.ZERO))
	c.add_child(hull)
	# its lid, in two pieces
	for q in [[1.5, -3.2, 35.0, 0.36], [-0.9, -2.5, -20.0, 0.24]]:
		var lid := _put(root, "Lid", _p(b, lane, float(q[0]), float(q[1]), 0.03), _b(lane, float(q[0]), float(q[2]), true))
		lid.add_child(Build.box(Vector3(0.62, 0.03, float(q[3])), slat, Vector3.ZERO, Vector3.ZERO, "Slat"))
	# a drift of them pouring out of its mouth
	root.add_child(Build.dome(0.5, ToonMat.make(Color(0.52, 0.53, 0.57), 0.006), _p(b, lane, cs, CRATE.y + 0.7, -0.01), Vector3(1.0, 0.24, 0.85), "NailHeap"))
	for k in 110:
		var a := rng.randf() * TAU
		var r := 0.6 * sqrt(rng.randf())
		out.append(nail_rest(rng, _p(b, lane, cs + sin(a) * r * 0.85, CRATE.y + 0.75 + cos(a) * r, 0.12 * maxf(0.0, 1.0 - r * r * 4.0))))
	# across the whole open lane, thick by the crate, thinner to the far edge
	for k in 330:
		var t := pow(rng.randf(), 1.35)
		var x := lerpf(CRATE.y + 0.6, DIG_X - 0.1, t)
		out.append(nail_rest(rng, _p(b, lane, cs + rng.randfn(0.0, 0.75 + 0.75 * t), x)))
	# fence boards that went with it, their nails sticking up
	for q in [[-1.3, -2.3, 24.0, 1.7], [0.9, -1.5, -38.0, 1.5], [-0.5, -0.4, 8.0, 1.9], [1.9, 0.2, 63.0, 1.4], [0.4, 1.0, -15.0, 1.3],
			[-2.4, -3.3, 75.0, 1.6], [2.6, -2.7, -8.0, 1.8]]:
		var s := float(q[0])
		var long := float(q[3])
		var n := _put(root, "NailBoard", _p(b, lane, s, float(q[1]), 0.022), _b(lane, s, float(q[2]), true))
		n.add_child(Build.box(Vector3(long, 0.04, 0.15), _wood(), Vector3.ZERO, Vector3.ZERO, "Plank"))
		for k in 6:
			var up := Basis(Vector3.BACK, rng.randf_range(-0.2, 0.2)) * Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.2))
			out.append(n.transform * Transform3D(up, Vector3((k / 5.0 - 0.5) * (long - 0.2), 0.012, 0.035 * (k % 2 * 2 - 1))))
	var mi := nails(out)
	root.add_child(mi)
	return mi


## Works once, any time during the opening; after the pick-up (and in older
## route tests) the road is safe to drive.
static func _trap(lane: Route, root: Node3D, mi: MultiMeshInstance3D) -> void:
	var trap := Area3D.new()
	trap.name = "PunctureArea"
	trap.collision_layer = 0
	trap.collision_mask = 8
	trap.monitoring = true
	trap.basis = _b(lane, 0.0)
	trap.position.y = 0.35
	trap.add_child(HomeYard._col(Vector3(12.0, 0.8, 5.0), Vector3.ZERO))
	trap.body_entered.connect(func(body: Node3D):
		if not body is Camper:
			return
		var story := trap.get_tree().get_first_node_in_group("story") as Story
		# any time during the opening (refuelled or not); tests can arm it outside it
		var live: bool = story != null and (story.opening_mode or story.flags.has("opening_puncture_armed"))
		if not live or story.flags.has("opening_puncture_done"):
			return
		story.flags["opening_puncture_done"] = true
		mi.set_meta("driven", true)
		# the wheel on the crate's side, where they lie thickest
		(body as Camper).puncture(true, (root.get_node("NailCrate") as Node3D).global_position))
	# once the van is over them, its wheels have thrown the nails about
	trap.body_exited.connect(func(body: Node3D):
		if body is Camper and is_instance_valid(mi) and mi.has_meta("driven"):
			mi.remove_meta("driven")
			_scatter_tracks(mi, body))
	root.add_child(trap)


static func _scatter_tracks(mi: MultiMeshInstance3D, van: Node3D) -> void:
	if not mi.is_inside_tree() or not van.is_inside_tree():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 5202
	var xforms: Array[Transform3D] = mi.get_meta("xforms")
	var side := van.global_basis.x.normalized()
	var on := -van.global_basis.z.normalized()
	for i in xforms.size():
		var x := van.to_local(mi.to_global(xforms[i].origin)).x
		if absf(absf(x) - 1.0) > 0.24:
			continue
		var out := signf(absf(x) - 1.0) * signf(x)
		var at := xforms[i].origin + side * out * rng.randf_range(0.25, 0.6) + on * rng.randf_range(0.1, 0.9)
		xforms[i].origin = at
		mi.multimesh.set_instance_transform(i, xforms[i])


# --- no way round -----------------------------------------------------------------

## The works close the lane from the trailer to the dug-up half; from there an
## old field fence runs out on each side for 60 m into a thicket.
static func _closed_sides(b, lane: Route) -> void:
	var from := lane.point(AT)
	var sides := [[[-6.6, -6.75], [-8.0, -20.0], [-12.5, -39.0], [-21.0, -60.0]],
		[[-12.0, 5.95], [-13.5, 20.0], [-18.0, 40.0], [-27.0, 60.0]]]
	for k in 2:
		var pts: Array = []
		for q in sides[k]:
			pts.append(from + _straight(b, lane, float(q[0]), float(q[1])))
		Build.join(Fence.build(b.world, pts, 5210 + k, "RoadworksFence%d" % k))
		Build.join(Thicket.grow(b.world, pts[-1], 9.0, 5220 + k, "RoadworksThicket%d" % k))


## Far off the lane its bends would fold (s, x): straight out from the works.
static func _straight(b, lane: Route, s: float, x: float) -> Vector3:
	if absf(x) < 10.0:
		return _p(b, lane, s, x)
	var w := _p(b, lane, -9.0, 0.0) + _b(lane, -9.0) * Vector3(x, 0, -(s + 9.0))
	var from := lane.point(AT)
	w.y = float(b._h(from.x + w.x, from.z + w.z)) - from.y
	return w
