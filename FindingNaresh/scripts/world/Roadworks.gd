class_name Roadworks
extends RefCounted

## The puncture on the way to P2's house. An ordinary stretch of lane (the user, 2026-12-28: with the works, the signs
## and the turning cars "it looks like a jam to clear"): nothing stands here until a truck coming the other way loses
## its load right in front of the van (NailAccident.gd). This file knows where that is, and builds what lies about
## afterwards: burst crates, boards, nails from verge to verge.
## Places are (s, x): metres along the lane from sample AT (on towards P2's is +), and metres right of its middle.

const AT := 824                     ## on the mountain's third leg, just before P2's long slide reaches the road
const NEAR := -1.5                   ## m from `centre`: the first nails the van meets ...
const DEEP := 9.0                    ## ... and the last
const HALF := 5.7                    ## m of road and shoulder they cover, each side
const CRATES := [Vector2(1.6, -4.7), Vector2(4.4, 0.5), Vector2(7.4, 3.4)]      ## where the burst crates come to rest: beside the van's way

static var spilled := false          ## the accident has happened
static var centre := 0.0             ## s of the spill


static func build(b) -> Node3D:
	var lane: Route = b.network.road("home_lane")
	spilled = false
	centre = 0.0
	var root := NailAccident.new()
	root.name = "RoadworksNails"
	root.lane = lane
	root.b = b
	b.world.add_child(root)
	root.global_position = lane.point(AT)
	_trap(lane, root)
	b.poi["roadworks_nails"] = root.position
	return root


# --- where things stand ----------------------------------------------------------

## World point at (s, x): on the asphalt or its shoulder, else on the ground.
static func p(lane: Route, s: float, x: float, up := 0.0) -> Vector3:
	var q := AT + s / Route.SAMPLE_SPACING
	var i := floori(q)
	var c := lane.point(i).lerp(lane.point(i + 1), q - i)
	var w := c + lane.right(i).lerp(lane.right(i + 1), q - i).normalized() * x
	w.y = c.y + 0.05
	if absf(x) > Landscape.ROAD_HALF:
		var g := Landscape.ground(w.x, w.z)
		w.y = maxf(g, c.y + 0.025) if absf(x) < Landscape.ROAD_HALF + Landscape.SHOULDER else g
	return w + Vector3.UP * up


## -Z on along the lane (following its slope when `tilt`), +X to its right.
static func dir(lane: Route, s: float, yaw := 0.0, tilt := false) -> Basis:
	var f := lane.forward(roundi(AT + s / Route.SAMPLE_SPACING))
	if not tilt:
		f.y = 0.0
	return Basis.looking_at(f.normalized(), Vector3.UP) * Basis(Vector3.UP, deg_to_rad(yaw))


## (s, x) of a world point.
static func where(lane: Route, w: Vector3) -> Vector2:
	var i := clampi(int(lane.nearest(w.x, w.z)["index"]), 1, lane.point_count() - 2)
	var f := lane.forward(i)
	f.y = 0.0
	f = f.normalized()
	var d := w - lane.point(i)
	return Vector2(float(i - AT) * Route.SAMPLE_SPACING + d.dot(f), d.x * -f.z + d.z * f.x)


static func _white() -> StandardMaterial3D:
	return ToonMat.make(Color(0.94, 0.94, 0.95))


static func _dark() -> StandardMaterial3D:
	return ToonMat.make(Color(0.15, 0.15, 0.17))


static func _wood() -> StandardMaterial3D:
	return ToonMat.make(Color(0.76, 0.76, 0.78), 0.01)


static func _red() -> StandardMaterial3D:
	return ToonMat.make(Color(0.84, 0.10, 0.13), 0.006)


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


# --- the spill --------------------------------------------------------------------

## A crate of nails, its middle at the origin; `burst`: the top (+X) is off.
static func crate(burst: bool) -> Node3D:
	var c := Node3D.new()
	c.name = "NailCrate"
	var slat := ToonMat.make(Color(0.88, 0.88, 0.89), 0.01)
	for y in [-0.31, 0.31]:
		c.add_child(Build.box(Vector3(0.9, 0.04, 0.66), slat, Vector3(0, y, 0), Vector3.ZERO, "Side"))
	for z in [-0.31, 0.31]:
		c.add_child(Build.box(Vector3(0.9, 0.62, 0.04), slat, Vector3(0, 0, z), Vector3.ZERO, "Side"))
	for x in ([-0.43] if burst else [-0.43, 0.43]):
		c.add_child(Build.box(Vector3(0.04, 0.62, 0.62), slat, Vector3(x, 0, 0), Vector3.ZERO, "Bottom"))
	for z in [-0.34, 0.34]:
		for y in [-0.27, 0.27]:
			c.add_child(Build.box(Vector3(0.94, 0.09, 0.03), _red(), Vector3(0, y, z), Vector3.ZERO, "Band"))
	for face in [[Vector3(0, 0, 0.34), Vector3.ZERO], [Vector3(0, 0, -0.34), Vector3(0, 180, 0)], [Vector3(0, 0.34, 0), Vector3(-90, 0, 0)]]:
		var l := Build.label3d("NAILS", face[0], face[1], 0.3, Color(0.80, 0.08, 0.11))
		l.outline_size = 0
		c.add_child(l)
	return c


## Everything that lies on the road afterwards, at rest, from `s0` on; returned: the crates and boards. The nails are the meta "nails" of `root`.
static func spill(lane: Route, root: Node3D, s0: float) -> Array:
	spilled = true
	centre = s0
	var rng := RandomNumberGenerator.new()
	rng.seed = 5201
	var things := []
	var xforms: Array[Transform3D] = []
	var inv := root.global_transform.affine_inverse()
	for k in CRATES.size():
		var at: Vector2 = CRATES[k]
		var c := crate(true)
		c.transform = inv * Transform3D(dir(lane, s0 + at.x, [14.0, 118.0, -75.0][k], true), p(lane, s0 + at.x, at.y, 0.33))
		root.add_child(c)
		if k > 0:
			c.name = "NailCrate%d" % k
		things.append(c)
		# what still lies before its mouth
		var mouth := c.transform.basis.x
		for n in 60:
			var a := rng.randf() * TAU
			var r := 0.6 * sqrt(rng.randf())
			var w := c.position + mouth * 0.75 + Vector3(cos(a), 0, sin(a)) * r
			w.y = c.position.y - 0.33 + 0.08 * maxf(0.0, 1.0 - r * r * 4.0)
			xforms.append(nail_rest(rng, w))
	# from shoulder to shoulder, thickest where the van comes to them first
	for k in 520:
		var x := rng.randf_range(-HALF, HALF)
		var s := lerpf(NEAR, DEEP, pow(rng.randf(), 1.5))
		xforms.append(nail_rest(rng, inv * p(lane, s0 + s, x)))
	# fence boards that went with them, their nails sticking up
	for q in [[-0.6, -2.3, 24.0, 1.7], [0.9, -1.2, -38.0, 1.5], [0.2, 1.4, 8.0, 1.9], [2.9, 2.6, 63.0, 1.4], [3.4, -3.4, -15.0, 1.3],
			[5.4, 3.3, 75.0, 1.6], [7.6, 1.2, -8.0, 1.8], [0.4, 4.1, 50.0, 1.6], [1.5, -4.6, -70.0, 1.5]]:
		var s := s0 + float(q[0])
		var long := float(q[3])
		var n := Node3D.new()
		n.name = "NailBoard"
		n.transform = inv * Transform3D(dir(lane, s, float(q[2]), true), p(lane, s, float(q[1]), 0.022))
		root.add_child(n)
		n.add_child(Build.box(Vector3(long, 0.04, 0.15), _wood(), Vector3.ZERO, Vector3.ZERO, "Plank"))
		var points: Array[Transform3D] = []
		for k in 6:
			var up := Basis(Vector3.BACK, rng.randf_range(-0.2, 0.2)) * Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.2))
			points.append(Transform3D(up, Vector3((k / 5.0 - 0.5) * (long - 0.2), 0.012, 0.035 * (k % 2 * 2 - 1))))
		n.add_child(nails(points))
		things.append(n)
	var mi := nails(xforms)
	root.add_child(mi)
	root.set_meta("nails", mi)
	return things


## Somebody put straight onto the spot (a save, the menu, a test) never saw the truck: then it has already happened.
static func _trap(lane: Route, root: NailAccident) -> void:
	var trap := Area3D.new()
	trap.name = "PunctureArea"
	trap.collision_layer = 0
	trap.collision_mask = 8
	trap.monitoring = true
	trap.basis = dir(lane, 0.0)
	trap.position.y = 0.35
	trap.add_child(HomeYard._col(Vector3(12.0, 0.8, 5.0), Vector3.ZERO))
	trap.body_entered.connect(func(body: Node3D):
		if body is Camper:
			root.dropped_in(body))
	root.add_child(trap)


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


static func scatter_tracks(mi: MultiMeshInstance3D, van: Node3D) -> void:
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
