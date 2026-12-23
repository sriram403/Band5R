class_name RoadBlock
extends Node3D

## The two roads that lead the wrong way at the start (the user, 2026-12-23).
## West Road, past P1's home: the storm brought a big tree down across it.
## Tower Road, by P2's house: a council truck stands across it, a line down.
## Both are cleared by the time the players come home (the storm at Bessi and
## after): the tree is sawn through and stacked, the truck has gone. A field
## fence runs from each into the woods, so the van can't go round.
## Local frame: -Z runs on along the closed road, +X to its right.

const TREE := "tree"
const TRUCK := "truck"
const HALF := 7.5                    ## m from the road's middle to where the fence begins

var kind := TREE
var open := false
var _shut: Node3D                     ## what is there while it's closed
var _cleared: Node3D                  ## what is left afterwards
var _t := 0.0
static var force := false               ## tests that drive the closed roads


static func place(b, road: Route, i: int, way: int, what: String, nm: String, fences: Array) -> RoadBlock:
	var r := RoadBlock.new()
	r.kind = what
	r.name = nm
	var f := road.forward(i) * float(way)
	f.y = 0.0
	r.transform = Transform3D(Basis.looking_at(f.normalized(), Vector3.UP), road.point(i))
	b.world.add_child(r)
	r._build(b)
	var k := 0
	for spec in fences:                # [first local point, ... ] on each side
		var pts: Array = []
		for p in spec:
			pts.append(r.transform * Vector3(p[0], 0, p[1]))
		Fence.build(b.world, pts, 4100 + k + (50 if what == TRUCK else 0), nm + "Fence%d" % k)
		var last: Vector3 = pts[-1]
		Thicket.grow(b.world, last, 8.0, 4200 + k + (50 if what == TRUCK else 0), nm + "Thicket%d" % k)
		k += 1
	return r


func _ready() -> void:
	add_to_group("road_block")


func _build(b) -> void:
	_shut = Node3D.new()
	_shut.name = "Closed"
	add_child(_shut)
	_cleared = Node3D.new()
	_cleared.name = "Cleared"
	add_child(_cleared)
	if kind == TREE:
		_tree(b)
	else:
		_truck(b)
	for s in [-1.0, 1.0]:
		_barrier(_shut, Vector3(s * 2.1, 0, 4.6 + s * 0.5), -s * 7.0)
	_sign(_shut, Vector3(0.0, 0.0, 5.6), "ROAD CLOSED", "TREE DOWN" if kind == TREE else "POWER LINE DOWN")
	# afterwards the barriers are stacked on the verge
	_barrier(_cleared, _down(b, 6.4, 5.0), 78.0)
	_barrier(_cleared, _down(b, 6.8, 5.2), 82.0)
	set_open(false)


## Local point on the ground.
func _down(b, x: float, z: float, up := 0.0) -> Vector3:
	var w := transform * Vector3(x, 0, z)
	return Vector3(x, b._h(w.x, w.z) - position.y + up, z)


func _tree(b) -> void:
	var bark := ToonMat.make(Color(0.24, 0.20, 0.18), 0.02)
	var cut := ToonMat.make(Color(0.86, 0.80, 0.68), 0.012)
	var snow := ToonMat.make(Color(0.93, 0.94, 0.97), 0.0)
	var hw := HALF + 1.2
	# the trunk lies across, from its torn-up roots to its broken crown
	var hull := StaticBody3D.new()
	hull.add_child(HomeYard._col(Vector3(hw * 2.0, 2.2, 1.9), Vector3(0, 1.1, 0)))
	_shut.add_child(hull)
	# (roots on the right, the crown on the left; it thins as it goes)
	for k in 4:
		var x0 := hw - k * hw * 0.5
		_shut.add_child(_log(Vector3(x0, 0.9 - k * 0.05, 0), Vector3(x0 - hw * 0.5 - 0.1, 0.86 - k * 0.05, 0.08 * (k % 2)), 0.92 - k * 0.14, 0.80 - k * 0.14, bark))
	_shut.add_child(Build.box(Vector3(6.5, 0.14, 0.7), snow, Vector3(4.6, 1.66, 0), Vector3(0, 0, 3), "SnowOnTrunk"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	# a pine: boughs all round the crown end, crushed flat underneath, snow on top
	var needles := [SnowMat.make(Color(0.17, 0.27, 0.21), 0.02, 0.95, 0.30), SnowMat.make(Color(0.21, 0.32, 0.25), 0.02, 0.95, 0.22)]
	for k in 46:
		var u := rng.randf()
		var x := lerpf(2.6, -hw - 1.4, u)
		var up := deg_to_rad(rng.randf_range(-5.0, 185.0))
		var d := Vector3(-0.75, sin(up) * 0.8, cos(up)).normalized()
		var len := lerpf(3.4, 1.5, u) * rng.randf_range(0.8, 1.15)
		var from := Vector3(x, 0.9, 0)
		var bough := Build.cone(lerpf(0.75, 0.45, u), len, needles[k % 2], Vector3.ZERO, Vector3.ZERO, 7, "Bough")
		bough.transform = Transform3D(Basis(Quaternion(Vector3.UP, d)) * Basis.from_scale(Vector3(1, 1, 0.55)), from + d * len * 0.55)
		_shut.add_child(bough)
	for k in 7:          # and snapped stubs further down the trunk
		var d := Vector3(-0.4, rng.randf_range(0.3, 1.0), rng.randf_range(-1.0, 1.0)).normalized()
		var at := Vector3(rng.randf_range(2.2, 7.0), 1.1, 0)
		_shut.add_child(_log(at, at + d * rng.randf_range(0.9, 1.7), 0.13, 0.05, bark))
	# cleared: the ends still lie on the verges, the middle is a stack of logs
	for s in [-1.0, 1.0]:
		var len := hw - 5.3
		var x: float = s * (5.3 + len * 0.5)
		_cleared.add_child(Build.solid_cyl(0.95, len, bark, Vector3(x, 0.82, 0), Vector3(0, 6, 90), "TrunkEnd"))
		_cleared.add_child(Build.cyl(0.9, 0.05, cut, Vector3(s * 5.27, 0.82, 0), Vector3(0, 6, 90), 16, "Sawn"))
	_roots(b, _cleared, bark)
	for r in 3:
		for k in 3 - r:
			var at := _down(b, -8.6 + (k + r * 0.5) * 1.35, 5.5, 0.6 + r * 1.1)
			_cleared.add_child(Build.solid_cyl(0.66, 2.4, bark, at, Vector3(90, 0, 0), "LogPile"))
			_cleared.add_child(Build.cyl(0.62, 2.44, cut, at, Vector3(90, 0, 0), 14, "LogEnd"))
	_cleared.add_child(Build.cyl(2.2, 0.02, ToonMat.make(Color(0.80, 0.72, 0.56), 0.0), Vector3(-1.0, 0.03, 0.2), Vector3.ZERO, 14, "Sawdust"))


## A tapering round from a to b.
func _log(a: Vector3, b: Vector3, r0: float, r1: float, mat: Material) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.bottom_radius = r0
	m.top_radius = r1
	m.height = a.distance_to(b)
	m.radial_segments = 11
	m.rings = 1
	return Build.node(m, mat, Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5), "Log")


func _roots(_b, parent: Node3D, bark: Material) -> void:
	var at := Vector3(HALF + 1.4, 0.8, -0.9)
	parent.add_child(Build.solid_cyl(2.0, 0.7, ToonMat.make(Color(0.30, 0.25, 0.22), 0.02), at, Vector3(0, 6, 90), "RootPlate"))
	for k in 11:
		var a := TAU * k / 11.0
		var d := Vector3(0.35, sin(a), cos(a)).normalized()
		var len := 1.0 + 0.5 * float(k % 3)
		var r := Build.cone(0.16, len, bark, Vector3.ZERO, Vector3.ZERO, 6, "Root")
		r.transform = Transform3D(Basis(Quaternion(Vector3.UP, d)), at + Vector3(0, sin(a), cos(a)) * 1.7 + d * len * 0.5)
		parent.add_child(r)


func _truck(_b) -> void:
	var t := Node3D.new()
	t.name = "CouncilTruck"
	t.rotation_degrees.y = 84.0
	t.position = Vector3(-0.4, 0.05, 0)
	_shut.add_child(t)
	TrafficCar.build_body(t, "crane", Color(0.92, 0.92, 0.94))
	var body := StaticBody3D.new()
	body.add_child(HomeYard._col(Vector3(HALF * 2.0 + 1.0, 2.6, 2.3), Vector3(0, 1.3, 0)))
	_shut.add_child(body)
	# the pole that came down, and cones out to the verges either side
	var wood := ToonMat.make(Color(0.34, 0.31, 0.29), 0.014)
	for s in [-1.0, 1.0]:
		_shut.add_child(Build.box(Vector3(3.6, 0.32, 0.32), wood, Vector3(s * 6.1, 0.75, 0.3), Vector3(0, 0, s * 3.0), "PoleRail"))
		_shut.add_child(Build.box(Vector3(0.3, 1.2, 0.3), wood, Vector3(s * 4.7, 0.5, 0.3), Vector3.ZERO, "PoleFoot"))
		_shut.add_child(Build.box(Vector3(0.3, 1.2, 0.3), wood, Vector3(s * 7.4, 0.5, 0.3), Vector3.ZERO, "PoleFoot"))
	var line := Build.box(Vector3(0.05, 0.05, 11.0), ToonMat.make(Color(0.1, 0.1, 0.11), 0.0), Vector3(1.6, 0.08, -5.0), Vector3(0, 13, 0), "FallenLine")
	_shut.add_child(line)


## A board barrier on two feet, red and white.
func _barrier(parent: Node3D, at: Vector3, yaw: float) -> void:
	var n := Node3D.new()
	n.name = "Barrier"
	n.position = at
	n.rotation_degrees.y = yaw
	parent.add_child(n)
	var dark := ToonMat.make(Color(0.16, 0.16, 0.18))
	for s in [-1.0, 1.0]:
		n.add_child(Build.box(Vector3(0.08, 1.1, 0.08), dark, Vector3(s * 1.35, 0.55, 0), Vector3.ZERO, "Leg"))
		n.add_child(Build.box(Vector3(0.12, 0.08, 0.7), dark, Vector3(s * 1.35, 0.04, 0), Vector3.ZERO, "Foot"))
	for k in 8:
		n.add_child(Build.box(Vector3(0.4, 0.34, 0.06), ToonMat.make(Color(0.84, 0.10, 0.13) if k % 2 == 0 else Color(0.95, 0.95, 0.96), 0.008),
			Vector3(-1.4 + k * 0.4, 0.92, 0), Vector3.ZERO, "Board"))
	var lamp := Build.sphere(0.11, ToonMat.make(Color(1.0, 0.25, 0.2), 0.006, 0.5, Color(1.0, 0.12, 0.1)), Vector3(-1.35, 1.2, 0), Vector3.ONE, "Lamp")
	n.add_child(lamp)
	var body := StaticBody3D.new()
	body.add_child(HomeYard._col(Vector3(3.2, 1.2, 0.3), Vector3(0, 0.6, 0)))
	n.add_child(body)


func _sign(parent: Node3D, at: Vector3, big: String, small: String) -> void:
	var n := Node3D.new()
	n.name = "ClosedSign"
	n.position = at
	parent.add_child(n)
	var dark := ToonMat.make(Color(0.16, 0.16, 0.18))
	for s in [-1.0, 1.0]:
		n.add_child(Build.box(Vector3(0.07, 1.7, 0.07), dark, Vector3(s * 0.75, 0.85, -0.06), Vector3(-6, 0, 0), "Leg"))
	n.add_child(Build.box(Vector3(2.0, 1.05, 0.06), ToonMat.make(Color(0.96, 0.96, 0.97)), Vector3(0, 1.35, 0), Vector3(-6, 0, 0), "Plate"))
	var l := Build.label3d(big, Vector3(0, 1.52, 0.06), Vector3(-6, 0, 0), 0.28, Color(0.10, 0.10, 0.12))
	l.outline_size = 0
	n.add_child(l)
	var m := Build.label3d(small, Vector3(0, 1.14, 0.09), Vector3(-6, 0, 0), 0.19, Color(0.80, 0.08, 0.11))
	m.outline_size = 0
	n.add_child(m)


func set_open(on: bool) -> void:
	open = on
	_show(_shut, not on)
	_show(_cleared, on)


func _show(n: Node3D, on: bool) -> void:
	n.visible = on
	for c in n.find_children("*", "CollisionShape3D", true, false):
		(c as CollisionShape3D).set_deferred("disabled", not on)


## Cleared once the players are on the way home. Read from the story every
## second, so a load or a story jump always finds the right road.
func should_open() -> bool:
	var st := get_tree().get_first_node_in_group("story") as Story
	if st == null:
		return false
	for f in ["storm_on", "naresh_home_done", "end_reached"]:
		if st.flags.has(f):
			return true
	return st.index > st.index_of("storm") and st.index_of("storm") >= 0


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 1.0
	var want := force or should_open() or Plant.on("block_gone")
	if want != open:
		set_open(want)
