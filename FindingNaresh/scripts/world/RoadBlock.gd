class_name RoadBlock
extends Node3D

## The two roads that lead the wrong way at the start (the user, 2026-12-23).
## West Road, past P1's home: the storm snapped two pines across it.
## Tower Road, by P2's house: a council truck stands across it, a line down.
## Both are cleared by the time the players come home (the storm at Bessi and
## after): the trees are sawn up and stacked, the truck has gone. A field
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


static func place(b, road: Route, i: int, way: int, what: String, nm: String, fences: Array, bare := -1) -> RoadBlock:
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
		if k != bare:
			Build.join(Thicket.grow(b.world, last, 8.0, 4200 + k + (50 if what == TRUCK else 0), nm + "Thicket%d" % k))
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
	_sign(_shut, Vector3(0.0, 0.0, 5.6), "ROAD CLOSED", "FALLEN TREE" if kind == TREE else "POWER LINE DOWN")
	# afterwards the barriers are stacked on the verge
	_barrier(_cleared, _down(b, 6.4, 5.0), 78.0)
	_barrier(_cleared, _down(b, 6.8, 5.2), 82.0)
	set_open(false)


## Local point on the ground.
func _down(b, x: float, z: float, up := 0.0) -> Vector3:
	var w := transform * Vector3(x, 0, z)
	return Vector3(x, b._h(w.x, w.z) - position.y + up, z)


## Two of the ordinary pines from the verges (sizes, shapes and colours as in
## LevelScatter), snapped by the storm: each lies from its own stump, crown
## across the road.
func _tree(b) -> void:
	var bark := ToonMat.make(LevelBuilder.C_TRUNK, 0.02)
	var cut := ToonMat.make(Color(0.86, 0.80, 0.68), 0.012)
	var hw := HALF + 1.2
	var hull := StaticBody3D.new()
	hull.add_child(HomeYard._col(Vector3(hw * 2.0, 2.2, 1.9), Vector3(0, 1.1, 0)))
	_shut.add_child(hull)
	var green_a := SnowMat.make(LevelBuilder.C_LEAF_A.lerp(LevelBuilder.C_LEAF_C, 0.35).linear_to_srgb(), 0.035, 0.92, 0.3)
	var green_b := SnowMat.make(LevelBuilder.C_LEAF_A.lerp(LevelBuilder.C_LEAF_C, 0.75).linear_to_srgb(), 0.035, 0.92, 0.3)
	_stump(b, Vector2(hw + 0.1, 0.0), 1.5, bark, cut)
	_stump(b, Vector2(-hw - 0.1, -1.2), 1.35, bark, cut)
	_lying(b, Vector2(hw - 0.7, 0.0), Vector3(-1, 0, 0.03), 1.5, bark, cut, green_a)
	_lying(b, Vector2(-hw + 0.7, -1.2), Vector3(1, 0, 0.06), 1.35, bark, cut, green_b)
	# what broke off as they came down: short lengths of trunk, torn tops
	for q in [[4.4, 3.9, 25.0], [-3.6, 3.2, -50.0], [-6.6, 2.6, 70.0], [7.4, 3.4, -20.0]]:
		var at := _down(b, float(q[0]), float(q[1]), 0.12)
		var yaw := deg_to_rad(float(q[2]))
		var along := Vector3(cos(yaw), 0, sin(yaw))
		_shut.add_child(_log(at - along * 0.6, at + along * 0.6, 0.14, 0.08, bark))
		_shut.add_child(_crown(at + along * 0.5 + Vector3(0, 0.1, 0), along, 0.5, 1.5, green_a))
	# cleared: the stumps stay, the trunks are a stack of logs on the verge
	for r in 3:
		for k in 3 - r:
			var at := _down(b, -9.0 + (k + r * 0.5) * 1.12, 5.5, 0.5 + r * 0.95)
			_cleared.add_child(Build.solid_cyl(0.55, 2.4, bark, at, Vector3(90, 0, 0), "LogPile"))
			_cleared.add_child(Build.cyl(0.5, 2.44, cut, at, Vector3(90, 0, 0), 14, "LogEnd"))
	for x in [8.6, 10.2]:              # and the boughs a heap on the other
		_cleared.add_child(_crown(_down(b, float(x), -3.0, 0.3), Vector3(0.2, 0, -1), 1.3, 3.2, green_b))
	_cleared.add_child(Build.cyl(2.2, 0.02, ToonMat.make(Color(0.80, 0.72, 0.56), 0.0), Vector3(-1.0, 0.03, 0.2), Vector3.ZERO, 14, "Sawdust"))
	_diversion(b)


const SNAP := 1.2                     ## m up the trunk where the storm broke it


## What still stands of a pine of size s: splintered top, on the verge.
func _stump(b, at: Vector2, s: float, bark: Material, cut: Material) -> void:
	var foot := _down(b, at.x, at.y)
	var r := 0.40 * s
	add_child(Build.solid_cyl(r, SNAP + 0.3, bark, foot + Vector3(0, SNAP * 0.5 - 0.15, 0), Vector3.ZERO, "Stump"))
	add_child(Build.cyl(r * 0.88, 0.05, cut, foot + Vector3(0, SNAP + 0.01, 0), Vector3.ZERO, 9, "Break"))
	for k in 7:
		var a := TAU * k / 7.0
		var h := 0.25 + 0.16 * float((k * 3) % 4)
		add_child(Build.cone(0.13, h, cut if k % 2 == 0 else bark, foot + Vector3(cos(a) * r * 0.65, SNAP + h * 0.5, sin(a) * r * 0.65), Vector3.ZERO, 5, "Splinter"))


## The rest of that pine on the ground: at = its broken end, dir = to its top.
func _lying(b, at: Vector2, dir: Vector3, s: float, bark: Material, cut: Material, green: Material) -> void:
	var d := dir.normalized()
	var r := 0.37 * s
	var a := _down(b, at.x, at.y, r)
	var len := 3.2 * s - SNAP
	_shut.add_child(_log(a, Vector3(a.x + d.x * len, r * 0.8 + 0.02, a.z + d.z * len), r, 0.28 * s, bark))
	for k in 5:                        # torn wood at the broken end
		var g := TAU * k / 5.0
		var root := a + Vector3(0, sin(g), cos(g)) * r * 0.55
		_shut.add_child(_log(root, root - d * (0.3 + 0.12 * float(k % 3)), 0.11, 0.01, cut))
	var c := _crown(Vector3(a.x, 0.95, a.z) + d * (1.7 * s - SNAP), d, 2.6 * s, 7.4 * s, green)
	_shut.add_child(c)


## A pine's crown on its side, wide end at `from`, pressed flat by its weight.
func _crown(from: Vector3, dir: Vector3, radius: float, length: float, green: Material) -> MeshInstance3D:
	var tip := from + dir.normalized() * length
	tip.y = minf(from.y, tip.y) * 0.4
	var d := (tip - from).normalized()
	var side := d.cross(Vector3.UP).normalized()
	var c := Build.cone(radius, length, green, Vector3.ZERO, Vector3.ZERO, 8, "Crown")
	c.transform = Transform3D(Basis(d.cross(side) * 0.5, d, side * 0.8), (from + tip) * 0.5)
	return c


## Across the lane from the drive's mouth, where you would turn for West Road:
## shut that way, go round by the town. It goes when the road opens.
func _diversion(b) -> void:
	var lane: Route = b.network.road("home_lane")
	var i := LevelBuilder.DRIVE_AT
	var town := lane.forward(i)
	town.y = 0.0
	town = town.normalized()
	var out := lane.right(i)
	out.y = 0.0
	out = out.normalized()
	if out.dot(LevelBuilder.HOMESTEAD - lane.point(i)) > 0.0:
		out = -out                       # the side away from the house
	var at := lane.point(i) + out * 7.8
	at.y = b._h(at.x, at.z)
	# turned a little to the town, so it reads from the drive and from the lane
	var face := (-out + town * 0.6).normalized()
	var n := Node3D.new()
	n.name = "DiversionBoard"
	n.transform = transform.affine_inverse() * Transform3D(Basis.looking_at(-face, Vector3.UP), at)
	_shut.add_child(n)
	var dark := ToonMat.make(Color(0.16, 0.16, 0.18))
	var white := ToonMat.make(Color(0.96, 0.96, 0.97))
	var black := Color(0.10, 0.10, 0.12)
	var red := ToonMat.make(Color(0.84, 0.10, 0.13), 0.0)
	for s in [-1.0, 1.0]:
		n.add_child(Build.box(Vector3(0.1, 3.0, 0.1), dark, Vector3(s * 1.2, 1.2, -0.08), Vector3.ZERO, "Leg"))
	n.add_child(Build.solid_box(Vector3(3.2, 1.9, 0.08), white, Vector3(0, 1.85, 0), Vector3.ZERO, "Plate"))
	for row in [["ROAD CLOSED", 2.52, 0.42], ["FALLEN TREE", 2.10, 0.32], ["DIVERSION", 1.66, 0.36]]:
		var l := Build.label3d(str(row[0]), Vector3(0, float(row[1]), 0.06), Vector3.ZERO, float(row[2]), black)
		l.outline_size = 0
		n.add_child(l)
	var way := 1.0 if n.basis.x.dot(transform.basis.inverse() * town) > 0.0 else -1.0
	n.add_child(Build.box(Vector3(1.4, 0.16, 0.03), red, Vector3(-way * 0.2, 1.22, 0.06), Vector3.ZERO, "ArrowShaft"))
	var head := PrismMesh.new()
	head.size = Vector3(0.46, 0.5, 0.03)
	n.add_child(Build.node(head, red, Transform3D(Basis(Vector3.BACK, -way * PI * 0.5), Vector3(way * 0.73, 1.22, 0.06)), "ArrowHead"))
	# two cones at its feet, on the verge
	for s in [-1.0, 1.0]:
		var w: Vector3 = at + face * 0.9 + face.cross(Vector3.UP) * float(s) * 1.5
		w.y = b._h(w.x, w.z)
		var c := Node3D.new()
		c.name = "Cone"
		c.position = transform.affine_inverse() * w
		_shut.add_child(c)
		c.add_child(Build.box(Vector3(0.42, 0.05, 0.42), dark, Vector3(0, 0.025, 0), Vector3.ZERO, "Base"))
		c.add_child(Build.cone(0.17, 0.7, red, Vector3(0, 0.4, 0), Vector3.ZERO, 12, "Red"))
		c.add_child(Build.cyl(0.115, 0.13, white, Vector3(0, 0.36, 0), Vector3.ZERO, 12, "Band"))


## A tapering round from a to b.
func _log(a: Vector3, b: Vector3, r0: float, r1: float, mat: Material) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.bottom_radius = r0
	m.top_radius = r1
	m.height = a.distance_to(b)
	m.radial_segments = 11
	m.rings = 1
	return Build.node(m, mat, Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5), "Log")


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
