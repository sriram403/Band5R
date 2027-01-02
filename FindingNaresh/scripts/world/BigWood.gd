class_name BigWood
extends Node3D
## The great wood behind P2's house (the user, 2027-01-01: "a huge forest area, like big, big trees ... multiple paths, but the
## main path should guide them towards all the things"). A fence closes the yard; through its gate (HouseInterior) a trodden
## path with lamps goes to the shed and on to the cable lift and the bathtub. Side paths: the rock with the view, a camp at
## the highest point, and down through the old trees to the road on the north side.
## World metres, x and z; the ground's height comes from Landscape.

const SHED := Vector2(-262, 1480)           ## the middle of its floor; its doors look south, at the path
const GATE := Vector2(-250.5, 1522)         ## the middle of the gate in the fence
const GATE_W := 1.5
const CAMP := Vector2(-172, 1512)
const PATHS := {
	"main": [Vector2(-240.4, 1535.4), Vector2(-246.5, 1536.6), Vector2(-250.3, 1531), Vector2(-250.5, 1522), Vector2(-252, 1511), Vector2(-258, 1500.5), Vector2(-264, 1492),
		Vector2(-276, 1491), Vector2(-288, 1495), Vector2(-302, 1501), Vector2(-318, 1508), Vector2(-333, 1512)],
	"shed": [Vector2(-264, 1492), Vector2(-262, 1488), Vector2(-262, 1484)],
	"view": [Vector2(-282, 1493), Vector2(-288, 1506), Vector2(-293, 1521), Vector2(-291, 1535)],
	"camp": [Vector2(-252, 1511), Vector2(-240, 1502), Vector2(-221, 1493), Vector2(-198, 1489), Vector2(-181, 1496), Vector2(-173, 1508)],
	"north": [Vector2(-302, 1501), Vector2(-298, 1484), Vector2(-289, 1466), Vector2(-298, 1442), Vector2(-313, 1415), Vector2(-318, 1391)],
}
const WIDE := {"main": 1.15, "shed": 1.0, "view": 0.6, "camp": 0.65, "north": 0.6}      ## half of each, m
const FENCE := [[Vector2(-245.1, 1525.2), Vector2(-249.72, 1522)],
	[Vector2(-251.28, 1522), Vector2(-258, 1523), Vector2(-265.5, 1528), Vector2(-270, 1538), Vector2(-271, 1551), Vector2(-267, 1564)],
	[Vector2(-234.9, 1525.2), Vector2(-226, 1522.5), Vector2(-217, 1526), Vector2(-211, 1537), Vector2(-210.5, 1551), Vector2(-214, 1564)]]
## Young firs across the front of the yard: from the door they hide the road, so the eye goes round the back (the user:
## "I'm more eager to go in front of the house on that highway"). From the upstairs window you look over them.
const HEDGE := [[Vector2(-267, 1564), Vector2(-256, 1561.0), Vector2(-243.4, 1559)], [Vector2(-236.6, 1559), Vector2(-225, 1561.5), Vector2(-214, 1564)]]
const WOOD := Rect2(-440, 1386, 350, 138)
const APART := 4.5                          ## m between two big trunks at least
const YOUNG_APART := 2.1                    ## ... and between two young firs: one still walks through
## From P1's eyes at the nails (Roadworks.AT) to the house: no tree stands in this line, so its smoke and its lit window
## are seen from down there (the user, 2027-01-02). Half as wide as GAP says, at the nails and at the house.
const SIGHT := [Vector2(-389, 1728), Vector2(-242, 1534)]
const GAP := Vector2(16.0, 15.0)
const BALL_RUN := -293.0                     ## x of the slope below the brow
const C_BARK := Color(0.25, 0.22, 0.21)
const C_NEEDLE := Color(0.17, 0.30, 0.19)

static var _lines := {}                     ## name -> PackedVector2Array, a point every metre

var trees: Array[Vector3] = []              ## x, height, z of every big one, for the tests
var young: Array[Vector3] = []              ## the same of the young firs between them


static func line(nm: String) -> PackedVector2Array:
	if not _lines.has(nm):
		var c: Array = PATHS[nm]
		var curve := Curve2D.new()
		for k in c.size():
			var a: Vector2 = c[maxi(k - 1, 0)]
			var b: Vector2 = c[mini(k + 1, c.size() - 1)]
			var t := (b - a) / 6.0
			curve.add_point(c[k], -t, t)
		var out := PackedVector2Array()
		var n := maxi(2, int(curve.get_baked_length()))
		for k in n + 1:
			out.append(curve.sample_baked(curve.get_baked_length() * k / n))
		_lines[nm] = out
	return _lines[nm]


## How far it is from there to the middle of the nearest path; INF when nowhere near.
static func off_path(x: float, z: float) -> float:
	if x < -350.0 or x > -160.0 or z < 1378.0 or z > 1548.0:
		return INF
	var best := INF
	var p := Vector2(x, z)
	for nm: String in PATHS:
		for q in line(nm):
			best = minf(best, p.distance_squared_to(q))
	return sqrt(best)


static func in_gap(p: Vector2, more := 0.0) -> bool:
	var a: Vector2 = SIGHT[0]
	var b: Vector2 = SIGHT[1]
	var t := (p - a).dot(b - a) / a.distance_squared_to(b)
	return t > 0.0 and t < 1.0 and p.distance_to(a.lerp(b, t)) < lerpf(GAP.x, GAP.y, t) + more and not Plant.on("no_gap")


## No tree here: the big snowball goes down the slope below the brow (SnowballBrow), people walk up the lift's ramp.
## Asked after a tree's dice are thrown, so a bigger clearing moves no other tree.
static func stays_open(p: Vector2) -> bool:
	return not Plant.on("trees_in_way") and ((p.y > 1536.0 and absf(p.x - BALL_RUN) < 16.0) or p.distance_to(Mountain.LIFT[0]) < 13.5)


## Where the small wood of the whole valley (LevelScatter) leaves room for paths, shed, camp and fence.
static func keeps_clear(x: float, z: float) -> bool:
	var p := Vector2(x, z)
	if in_gap(p):
		return true
	# in the great wood itself only the giants stand: the valley's small round trees looked like toys between them
	return off_path(x, z) < (45.0 if WOOD.has_point(p) else 3.0) or p.distance_to(SHED) < 7.0 or p.distance_to(CAMP) < 7.0


static func build(b: LevelBuilder, house: HouseInterior) -> BigWood:
	var w := BigWood.new()
	w.name = "BigWood"
	b.world.add_child(w)
	w._plant(b)
	w._paths()
	w._fence()
	w._hedge(b)
	w._lamps()
	w._signs()
	w._camp()
	return w


static func at(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, Landscape.ground(p.x, p.y) + up, p.y)


# --- the trees ------------------------------------------------------------------------

func _plant(b: LevelBuilder) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1530
	var cells := {}
	var trunks := {}
	var crowns := [{}, {}]
	var cols := [{}, {}]
	var spots: Array[Vector2] = []
	for k in 9000:
		var p := Vector2(rng.randf_range(WOOD.position.x, WOOD.end.x), rng.randf_range(WOOD.position.y, WOOD.end.y))
		spots.append(p)
	# a few that frame the yard from the sides, so the house sits in the wood's edge and the eye goes round the back
	for k in 420:
		var side := -1.0 if k % 2 == 0 else 1.0
		spots.append(Vector2(Mountain.HOUSE.x + side * rng.randf_range(32.0, 62.0), rng.randf_range(1512.0, 1562.0)))
	for p in spots:
		if not _free(cells, APART, p, APART):
			continue
		if in_gap(p, 4.5) or off_path(p.x, p.y) < 3.3 or _by_log(p) < 1.3 or p.distance_to(SHED) < 7.5 or p.distance_to(CAMP) < 8.5 or p.distance_to(Vector2(Mountain.HOUSE.x, Mountain.HOUSE.z)) < 13.0 \
				or Mountain.built(p.x, p.y) or Landscape.road_distance(p.x, p.y) < 14.0 or _by_fence(p) < 1.6 or _in_yard(p):
			continue
		_note(cells, APART, p)
		var tall := rng.randf_range(19.0, 27.0) if rng.randf() < 0.72 else rng.randf_range(28.0, 37.0)
		var s := tall / 26.0
		var thick := s * rng.randf_range(0.9, 1.25)
		var tile := int((p.x - WOOD.position.x + 200.0) / 130.0)
		var kind := 0 if rng.randf() < 0.6 else 1
		var base := at(p, -0.5)
		var turn := Basis(Vector3.UP, rng.randf_range(0, TAU)) * Basis(Vector3.RIGHT, rng.randf_range(-0.025, 0.025))
		var tint := C_NEEDLE.lerp(Color(0.22, 0.34, 0.24), rng.randf()).darkened(rng.randf_range(0.0, 0.18))
		if stays_open(p):
			continue
		for d: Dictionary in [trunks, crowns[0], crowns[1], cols[0], cols[1]]:
			if not d.has(tile):
				d[tile] = []
		trunks[tile].append(Transform3D(turn * Basis.from_scale(Vector3(thick, s, thick)), base))
		crowns[kind][tile].append(Transform3D(turn * Basis.from_scale(Vector3(lerpf(s, 1.0, 0.4), s, lerpf(s, 1.0, 0.4))), base))
		cols[kind][tile].append(tint)
		trees.append(Vector3(p.x, tall, p.y))
		_trunk_shape(tile, base, 0.55 * thick)
	var bark := ToonMat.make(C_BARK, 0.0)
	var needles := SnowMat.tree(Color.WHITE, 0.0)
	for tile: int in trunks:
		add_child(b._multi("BigTrunks%d" % tile, _trunk_mesh(), bark, trunks[tile], []))
		for kind in 2:
			if not crowns[kind][tile].is_empty():
				add_child(b._multi("BigCrowns%d_%d" % [tile, kind], _crown_mesh(kind), needles, crowns[kind][tile], cols[kind][tile]))
	_young(b, cells)
	for tile: int in _bodies:
		add_child(_bodies[tile])
	print("[World] the great wood: %d big trees, %d young ones" % [trees.size(), young.size()])
	_fallen(rng)


var _bodies := {}


func _trunk_shape(tile: int, base: Vector3, r: float) -> void:
	if not _bodies.has(tile):
		var body := StaticBody3D.new()
		body.name = "BigTrunksBody%d" % tile
		_bodies[tile] = body
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = r
	cyl.height = 9.0
	cs.shape = cyl
	cs.position = base + Vector3.UP * 4.2
	_bodies[tile].add_child(cs)


## 26 m tall at size 1: a bare trunk flaring into its roots, with the stubs of dead branches.
static func _trunk_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e in [[0.95, 0.60, 1.3, 0.65], [0.60, 0.20, 20.0, 11.3]]:
		var c := CylinderMesh.new()
		c.bottom_radius = e[0]
		c.top_radius = e[1]
		c.height = e[2]
		c.radial_segments = 9
		c.rings = 0
		c.cap_bottom = false
		st.append_from(c, 0, Transform3D(Basis(), Vector3(0, e[3], 0)))
	for k in 6:
		var stub := CylinderMesh.new()
		stub.bottom_radius = 0.07
		stub.top_radius = 0.02
		stub.height = 1.1 + 0.25 * (k % 3)
		stub.radial_segments = 5
		stub.rings = 0
		var turn := Basis(Vector3.UP, k * 2.3) * Basis(Vector3.RIGHT, deg_to_rad(78.0))
		st.append_from(stub, 0, Transform3D(turn, Vector3(0, 3.4 + 0.75 * k, 0) + turn * Vector3(0, 0.9, 0)))
	return st.commit()


## Boughs in tiers from a third of the way up; `kind` 1 is thinner and ragged.
static func _crown_mesh(kind: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5 + kind
	var tiers := 7 if kind == 0 else 6
	for k in tiers:
		var f := float(k) / (tiers - 1)
		var c := CylinderMesh.new()
		c.top_radius = 0.0 if k == tiers - 1 else 0.35
		c.bottom_radius = lerpf(4.3 if kind == 0 else 3.4, 1.0, pow(f, 0.9)) * rng.randf_range(0.9, 1.1)
		c.height = lerpf(4.6, 3.6, f)
		c.radial_segments = 9
		c.rings = 0
		c.cap_top = false
		var y := lerpf(8.2 if kind == 0 else 10.5, 24.2, f)
		st.append_from(c, 0, Transform3D(Basis(Vector3.UP, k * 0.7) * Basis(Vector3.RIGHT, rng.randf_range(-0.07, 0.07)), Vector3(rng.randf_range(-0.2, 0.2), y, rng.randf_range(-0.2, 0.2))))
	return st.commit()


static func _free(cells: Dictionary, size: float, p: Vector2, apart: float) -> bool:
	var c := Vector2i(int(floor(p.x / size)), int(floor(p.y / size)))
	for i in range(-1, 2):
		for j in range(-1, 2):
			for q: Vector2 in cells.get(c + Vector2i(i, j), []):
				if q.distance_to(p) < apart:
					return false
	return true


static func _note(cells: Dictionary, size: float, p: Vector2) -> void:
	var c := Vector2i(int(floor(p.x / size)), int(floor(p.y / size)))
	if not cells.has(c):
		cells[c] = []
	cells[c].append(p)


## Young firs between the giants, man-high to house-high, in thickets with open places between: they close the view at the
## height of the eyes, which the giants' bare trunks leave open (the user, 2027-01-02: "much denser").
func _young(b: LevelBuilder, giants: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2027
	var own := {}
	var at_all := {}
	var cols := {}
	for k in 9000:
		var p := Vector2(rng.randf_range(WOOD.position.x, WOOD.end.x), rng.randf_range(WOOD.position.y, WOOD.end.y))
		var thick := sin(p.x * 0.19 + 1.3) * cos(p.y * 0.23) + 0.5 * sin((p.x + p.y) * 0.11)
		var s := lerpf(0.4, 1.45, pow(rng.randf(), 1.6))          # 2.6 to 9 m
		var wide := 1.75 * s
		if thick < -0.15 or not _free(own, YOUNG_APART, p, YOUNG_APART) or not _free(giants, APART, p, 1.9):
			continue
		if in_gap(p, 2.0) or off_path(p.x, p.y) < 3.0 + wide or _by_log(p) < 0.8 or p.distance_to(SHED) < 7.5 + wide or p.distance_to(CAMP) < 7.0 + wide \
				or Mountain.built(p.x, p.y) or Landscape.road_distance(p.x, p.y) < 12.0 or _by_fence(p) < 1.2 + wide or _in_yard(p):
			continue
		_note(own, YOUNG_APART, p)
		var tile := int((p.x - WOOD.position.x + 200.0) / 130.0)
		if not at_all.has(tile):
			at_all[tile] = []
			cols[tile] = []
		var base := at(p, -0.12)
		var t := Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)) * Basis(Vector3.RIGHT, rng.randf_range(-0.05, 0.05)) * Basis.from_scale(Vector3(s * rng.randf_range(0.85, 1.15), s, s)), base)
		var tint := C_NEEDLE.lerp(Color(0.24, 0.37, 0.25), rng.randf()).darkened(rng.randf_range(0.0, 0.12))
		if stays_open(p):
			continue
		at_all[tile].append(t)
		cols[tile].append(tint)
		young.append(Vector3(p.x, 6.2 * s, p.y))
		_trunk_shape(tile, base, 0.16 * s)
	var needles := SnowMat.tree(Color.WHITE, 0.0)
	for tile: int in at_all:
		add_child(b._multi("YoungFirs%d" % tile, _young_mesh(), needles, at_all[tile], cols[tile]))


## 6.2 m tall at size 1, boughs down to the snow.
static func _young_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 5:
		var f := k / 4.0
		var c := CylinderMesh.new()
		c.top_radius = 0.0 if k == 4 else 0.12
		c.bottom_radius = lerpf(1.75, 0.55, f)
		c.height = lerpf(1.9, 1.5, f)
		c.radial_segments = 7
		c.rings = 0
		c.cap_top = false
		st.append_from(c, 0, Transform3D(Basis(Vector3.UP, k * 0.8) * Basis(Vector3.RIGHT, 0.05 * sin(k * 2.0)), Vector3(0, lerpf(1.25, 5.45, f), 0)))
	return st.commit()


## The giants on the ground: middle, which way (degrees), how long.
const LOGS := [[Vector2(-243, 1492), 62.0, 15.0], [Vector2(-212, 1499), 118.0, 13.0], [Vector2(-276, 1474), 20.0, 16.0], [Vector2(-311, 1452), 75.0, 17.0], [Vector2(-301, 1516), 100.0, 12.0], [Vector2(-226, 1470), 8.0, 16.0]]


static func _by_log(p: Vector2) -> float:
	var best := INF
	for e: Array in LOGS:
		var d := Vector2.from_angle(deg_to_rad(float(e[1]))) * float(e[2]) * 0.5
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, (e[0] as Vector2) - d, (e[0] as Vector2) + d)))
	return best


## Giants the wind has laid down: to walk round, along and over.
func _fallen(rng: RandomNumberGenerator) -> void:
	var bark := ToonMat.make(C_BARK, 0.0)
	var snow := ToonMat.make(Color(0.92, 0.94, 0.97), 0.0)
	for e in LOGS:
		var mid: Vector2 = e[0]
		var yaw := deg_to_rad(float(e[1]))
		var long: float = e[2]
		var d := Vector2(cos(yaw), sin(yaw))
		var a := at(mid - d * long * 0.5, 0.42)
		var c := at(mid + d * long * 0.5, 0.30)
		var n := Node3D.new()
		n.name = "FallenGiant"
		n.transform = Transform3D(Basis.looking_at((c - a).normalized(), Vector3.UP), (a + c) * 0.5)
		add_child(n)
		n.add_child(Build.solid_cyl(0.55, a.distance_to(c), bark, Vector3.ZERO, Vector3(90, 0, 0), "Log"))
		n.add_child(Build.box(Vector3(0.72, 0.16, long * 0.94), snow, Vector3(0, 0.52, 0), Vector3.ZERO, "Snow"))
		# its root plate, torn out of the ground
		n.add_child(Build.solid_cyl(1.7, 0.5, bark, Vector3(0, 0.55, long * 0.5), Vector3(90, rng.randf_range(0, 90), 0), "Roots"))
		for k in 5:
			n.add_child(Build.cyl(0.07, 1.5, bark, Vector3(rng.randf_range(-0.5, 0.5), 0.9, -long * 0.08 * k), Vector3(rng.randf_range(-40, 40), 0, rng.randf_range(-60, 60)), 5, "Stub"))


# --- paths ----------------------------------------------------------------------------

func _paths() -> void:
	var trod := ToonMat.make(Color(0.60, 0.62, 0.67), 0.0)
	var feet: Array[Transform3D] = []
	for nm: String in PATHS:
		var pts := line(nm)
		var half: float = WIDE[nm]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var across := [-1.0, -0.45, 0.45, 1.0]
		for k in pts.size():
			var f := (pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]).normalized()
			var r := Vector2(-f.y, f.x)
			var end := smoothstep(0.0, 3.0, minf(k, pts.size() - 1 - k)) * 0.6 + 0.4
			for j in 4:
				var w: float = half * across[j] * end * (1.0 + 0.16 * sin(k * 0.9 + j * 2.1) + 0.1 * sin(k * 0.37))
				var q := pts[k] + r * w
				st.add_vertex(at(q, 0.055 if absf(across[j]) < 0.9 else -0.02))
			if k > 0:
				var o := (k - 1) * 4
				for j in 3:
					for i: int in [o + j, o + j + 4, o + j + 1, o + j + 1, o + j + 4, o + j + 5]:
						st.add_index(i)
			# boots went here and back
			var side := 0.17 if k % 2 == 0 else -0.17
			var foot := at(pts[k] + r * (side + 0.25 * sin(k * 1.7)), 0.062)
			feet.append(Transform3D(Basis.looking_at(Vector3(f.x, 0, f.y) * (1.0 if k % 5 < 3 else -1.0), Vector3.UP), foot))
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.name = "Path_" + nm
		mi.mesh = st.commit()
		var m := trod.duplicate() as StandardMaterial3D
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	var sole := BoxMesh.new()
	sole.size = Vector3(0.12, 0.01, 0.30)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = sole
	mm.instance_count = feet.size()
	for k in feet.size():
		mm.set_instance_transform(k, feet[k])
	var mi2 := MultiMeshInstance3D.new()
	mi2.name = "Boots"
	mi2.multimesh = mm
	mi2.material_override = ToonMat.make(Color(0.42, 0.44, 0.49), 0.0)
	mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi2.visibility_range_end = 90.0
	add_child(mi2)


# --- the fence ------------------------------------------------------------------------

static func _by_fence(p: Vector2) -> float:
	var best := INF
	for run: Array in FENCE:
		for k in run.size() - 1:
			best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, run[k], run[k + 1])))
	return best


static func _in_yard(p: Vector2) -> bool:
	return p.x > -271.0 and p.x < -210.0 and p.y > 1521.0 and p.y < 1566.0 and absf(p.x - Mountain.HOUSE.x) < 29.0


func _fence() -> void:
	var wood := ToonMat.make(Color(0.30, 0.30, 0.33), 0.0)
	var pale := ToonMat.make(Color(0.45, 0.45, 0.49), 0.0)
	var snow := ToonMat.make(Color(0.93, 0.95, 0.98), 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var n := Node3D.new()
	n.name = "YardFence"
	add_child(n)
	for run: Array in FENCE:
		for k in run.size() - 1:
			var a: Vector2 = run[k]
			var c: Vector2 = run[k + 1]
			var parts := maxi(1, int(round(a.distance_to(c) / 2.4)))
			for i in parts:
				var p := at(a.lerp(c, float(i) / parts))
				var q := at(a.lerp(c, float(i + 1) / parts))
				var mid := (p + q) * 0.5
				var long := p.distance_to(q)
				var turn := Basis.looking_at((q - p).normalized(), Vector3.UP)
				var deg := turn.get_euler() * 180.0 / PI
				n.add_child(Build.box(Vector3(0.14, 2.1, 0.14), wood, p + Vector3.UP * 0.75, Vector3(0, deg.y, rng.randf_range(-2, 2)), "Post"))
				n.add_child(Build.box(Vector3(0.20, 0.07, 0.20), snow, p + Vector3.UP * 1.83, Vector3(0, deg.y, 0), "Cap"))
				for y in [0.45, 1.25]:
					n.add_child(Build.box(Vector3(0.05, 0.10, long), wood, mid + Vector3.UP * y, deg, "Rail"))
				var m := int(long / 0.22)
				for j in m:
					var s := p.lerp(q, (j + 0.5) / m)
					n.add_child(Build.box(Vector3(0.03, 1.62 + rng.randf_range(-0.07, 0.07), 0.15), pale, s + Vector3.UP * 0.80, Vector3(0, deg.y, 0), "Board"))
				var body := StaticBody3D.new()
				body.name = "FenceBody"
				body.transform = Transform3D(turn, mid + Vector3.UP * 0.85)
				var cs := CollisionShape3D.new()
				var box := BoxShape3D.new()
				box.size = Vector3(0.14, 2.2, long + 0.05)
				cs.shape = box
				body.add_child(cs)
				add_child(body)
	# the two thick posts the gate hangs between, a beam over them
	for s in [-1.0, 1.0]:
		n.add_child(Build.solid_box(Vector3(0.22, 3.0, 0.22), wood, at(GATE + Vector2(s * (GATE_W * 0.5 + 0.13), 0), 1.2), Vector3.ZERO, "GatePost"))
	n.add_child(Build.box(Vector3(GATE_W + 0.9, 0.18, 0.24), wood, at(GATE, 2.72), Vector3(0, 0, 1.5), "GateBeam"))
	n.add_child(Build.box(Vector3(GATE_W + 0.95, 0.10, 0.30), snow, at(GATE, 2.86), Vector3(0, 0, 1.5), "BeamSnow"))
	Build.join(n)


func _hedge(b: LevelBuilder) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 44
	var at_all: Array[Transform3D] = []
	var cols: Array[Color] = []
	for run: Array in HEDGE:
		for k in run.size() - 1:
			var a: Vector2 = run[k]
			var c: Vector2 = run[k + 1]
			var n := int(a.distance_to(c) / 0.95)
			for i in n:
				for row in 2:
					var p := a.lerp(c, (i + 0.5 * row + rng.randf_range(-0.15, 0.15)) / n) + Vector2(0, row * 1.25 + rng.randf_range(-0.2, 0.2))
					var s := rng.randf_range(0.17, 0.235)          # 4.4 to 6 m
					if in_gap(p, 1.0):
						s *= 0.32                                  # low where P1 looks up from the nails; the brow hides the road there
					at_all.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)) * Basis.from_scale(Vector3(s * 1.45, s, s * 1.45)), at(p, -1.3)))
					cols.append(C_NEEDLE.lerp(Color(0.22, 0.34, 0.24), rng.randf()))
			var p3 := at(a)
			var q3 := at(c)
			var body := StaticBody3D.new()
			body.name = "HedgeBody"
			body.transform = Transform3D(Basis.looking_at((q3 - p3).normalized(), Vector3.UP), (p3 + q3) * 0.5 + Vector3(0, 0.9, 0.6))
			var cs := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(1.6, 2.6, p3.distance_to(q3))
			cs.shape = box
			body.add_child(cs)
			add_child(body)
	add_child(b._multi("YardHedge", _crown_mesh(0), SnowMat.tree(Color.WHITE, 0.0), at_all, cols))


# --- lamps and boards -------------------------------------------------------------------

func _lamps() -> void:
	var dark := ToonMat.make(Color(0.14, 0.14, 0.16), 0.0)
	var warm := ToonMat.make(Color(1.0, 0.86, 0.60), 0.0, 0.9, Color(1.0, 0.66, 0.30) * 1.5)
	var red := ToonMat.make(Color(0.80, 0.07, 0.06), 0.0)
	var n := Node3D.new()
	n.name = "PathLamps"
	add_child(n)
	# one over the gate, in red: the first thing seen from the front door's corner
	var over := at(GATE, 2.38)
	n.add_child(Build.box(Vector3(0.26, 0.05, 0.26), red, over + Vector3(0, 0.19, 0.16), Vector3.ZERO, "LampTop"))
	n.add_child(Build.box(Vector3(0.17, 0.30, 0.17), warm, over + Vector3(0, 0, 0.16), Vector3.ZERO, "LampGlass"))
	n.add_child(Build.box(Vector3(0.24, 0.05, 0.24), red, over + Vector3(0, -0.17, 0.16), Vector3.ZERO, "LampFoot"))
	_light(over + Vector3(0, -0.1, 0.4), 2.0, 8.0)
	var pts := line("main")
	var k := 27
	var side := 1.0
	while k < pts.size() - 6:
		var f := (pts[k + 1] - pts[k - 1]).normalized()
		var p := pts[k] + Vector2(-f.y, f.x) * side * 1.75
		if p.distance_to(SHED) > 5.0:
			var foot := at(p)
			n.add_child(Build.solid_cyl(0.055, 2.3, dark, foot + Vector3.UP * 0.95, Vector3(0, 0, side * 2.0), "LampPost"))
			n.add_child(Build.box(Vector3(0.24, 0.04, 0.24), dark, foot + Vector3.UP * 2.36, Vector3.ZERO, "LampTop"))
			n.add_child(Build.box(Vector3(0.16, 0.24, 0.16), warm, foot + Vector3.UP * 2.22, Vector3.ZERO, "LampGlass"))
			if k < 90:
				_light(foot + Vector3.UP * 2.1, 1.1, 6.0)
		k += 13
		side = -side
	Build.join(n)


func _light(p: Vector3, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.78, 0.48)
	l.light_energy = energy
	l.omni_range = reach
	l.position = p
	l.distance_fade_enabled = true
	l.distance_fade_begin = 60.0
	l.distance_fade_length = 20.0
	add_child(l)


## Boards at the forks, as the family would have nailed them up. `to`: where it points.
func _signs() -> void:
	_board(Vector2(-242.6, 1537.4), [["SHED", Vector2(-252, 1536.5), true]])      # seen from the front door
	_board(Vector2(-249.0, 1519.6), [["SHED", SHED, true]])
	_board(Vector2(-250.0, 1509.0), [["SHED", Vector2(-262, 1492), true], ["CAMP", Vector2(-238, 1501), false]])
	_board(Vector2(-267.5, 1494.4), [["LIFT  +  TUB", Vector2(-280, 1492), true]])
	_board(Vector2(-283.5, 1496.6), [["LIFT  +  TUB", Vector2(-302, 1501), true], ["VIEW", Vector2(-289, 1510), false]])
	_board(Vector2(-300.0, 1503.8), [["LIFT  +  TUB", Vector2(-318, 1508), true], ["ROAD, NORTH", Vector2(-298, 1484), false]])


func _board(p: Vector2, rows: Array) -> void:
	var n := Node3D.new()
	n.name = "PathSign"
	n.position = at(p)
	add_child(n)
	var wood := ToonMat.make(Color(0.30, 0.30, 0.33), 0.0)
	var white := ToonMat.make(Color(0.93, 0.93, 0.94), 0.0)
	n.add_child(Build.solid_cyl(0.06, 2.4, wood, Vector3(0, 0.9, 0), Vector3(0, 0, 2), "Post"))
	for k in rows.size():
		var to: Vector2 = rows[k][1] - p
		var arm := Node3D.new()
		arm.position = Vector3(0, 1.80 - 0.36 * k, 0)
		# +X of the arm points the way; the words are on both faces
		arm.rotation.y = atan2(-to.y, to.x)
		arm.rotation_degrees.z = -2.0 + 3.0 * k
		n.add_child(arm)
		var long := 0.55 + 0.085 * String(rows[k][0]).length()
		arm.add_child(Build.box(Vector3(long, 0.28, 0.035), white, Vector3(long * 0.5 - 0.15, 0, 0.07), Vector3.ZERO, "Plank"))
		arm.add_child(Build.box(Vector3(0.20, 0.20, 0.035), white, Vector3(long - 0.15, 0, 0.07), Vector3(0, 0, 45), "Point"))
		for s in [1.0, -1.0]:
			var l := Label3D.new()
			l.text = rows[k][0]
			l.font_size = 64
			l.pixel_size = 0.0030
			l.outline_size = 0
			l.modulate = Color(0.72, 0.05, 0.05) if rows[k][2] and k == 0 and String(rows[k][0]) == "SHED" else Color(0.10, 0.10, 0.12)
			l.position = Vector3(long * 0.5 - 0.12, 0, 0.07 + 0.021 * s)
			l.rotation_degrees.y = 0.0 if s > 0.0 else 180.0
			arm.add_child(l)


# --- the camp at the highest point --------------------------------------------------------

func _camp() -> void:
	var dark := ToonMat.make(Color(0.15, 0.15, 0.17), 0.0)
	var stone := ToonMat.make(Color(0.52, 0.53, 0.57), 0.0)
	var bark := ToonMat.make(C_BARK, 0.0)
	var n := Node3D.new()
	n.name = "WoodCamp"
	n.position = at(CAMP)
	add_child(n)
	for k in 9:
		var a := TAU * k / 9.0
		n.add_child(Build.sphere(0.17, stone, _low(Vector3(cos(a) * 0.62, 0.05, sin(a) * 0.62)), Vector3(1.2, 0.8, 1.0), "Stone"))
	for k in 4:
		n.add_child(Build.cyl(0.06, 0.8, dark, _low(Vector3(0, 0.14, 0)), Vector3(78, 47.0 * k, 0), 7, "Charred"))
	for e in [[Vector3(0, 0, -1.9), 8.0], [Vector3(-1.9, 0, 0.5), 97.0]]:
		n.add_child(Build.solid_cyl(0.24, 1.9, bark, _low((e[0] as Vector3) + Vector3.UP * 0.2), Vector3(0, e[1], 90), "Seat"))


func _low(p: Vector3) -> Vector3:
	var w := at(CAMP) + p
	return Vector3(p.x, Landscape.ground(w.x, w.z) - Landscape.ground(CAMP.x, CAMP.y) + p.y, p.z)
