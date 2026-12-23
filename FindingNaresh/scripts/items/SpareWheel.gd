class_name SpareWheel
extends Carryable

## Physical spare taken from the camper's rear mount during the opening, or
## (flat = true) the punctured wheel that comes off the hub.
var flat := false


func _init() -> void:
	item_name = "spare wheel"
	kind = "spare_wheel"
	mass = 18.0


const NUT_RING := 0.145         ## m from the middle to a nut and the hole it sits in
const RIM_R := 0.205
const SAG := 0.76               ## a flat stands this much of its height

static var _round: ArrayMesh
static var _sagged: ArrayMesh


static func rubber() -> Material:
	return ToonMat.make(Color(0.17, 0.17, 0.19), 0.012, 0.98)


## Every tyre in the game, axle along X. Flat: the same tyre, pressed level where
## it stands (-Y) with its sides bulging out there; the rest of it stays round.
static func tyre_mesh(sagged: bool) -> ArrayMesh:
	var had := _sagged if sagged else _round
	if had != null:
		return had
	const R := 0.44
	const ROUND := 48
	var section: Array[Vector2] = [Vector2(0.13, 0.19), Vector2(0.16, 0.215), Vector2(0.17, 0.27), Vector2(0.17, 0.33), Vector2(0.168, 0.39),
		Vector2(0.15, 0.425), Vector2(0.12, 0.44), Vector2(-0.12, 0.44), Vector2(-0.15, 0.425), Vector2(-0.168, 0.39),
		Vector2(-0.17, 0.33), Vector2(-0.17, 0.27), Vector2(-0.16, 0.215), Vector2(-0.13, 0.19)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in ROUND:
		var ang := TAU * i / ROUND
		var down := cos(ang)
		var limit := minf(R, R * SAG / down) if sagged and down > 0.2 else R
		for q in section:
			var up := clampf((q.y - 0.215) / (R - 0.215), 0.0, 1.0)
			var r := q.y if q.y <= 0.215 else lerpf(0.215, limit, up)
			var bulge := 1.0 + 0.45 * (R - limit) / (R * (1.0 - SAG)) * sin(PI * minf(up, 0.92))
			st.add_vertex(Vector3(q.x * bulge, -cos(ang) * r, sin(ang) * r))
	var n := section.size()
	for i in ROUND:
		for j in n - 1:
			var a := i * n + j
			var b := ((i + 1) % ROUND) * n + j
			for v: int in [a, b, a + 1, a + 1, b, b + 1]:
				st.add_index(v)
	st.generate_normals()
	var m := st.commit()
	if sagged:
		_sagged = m
	else:
		_round = m
	return m


## The steel in it: a dish with five round holes, one for each nut. `side`: which way (along X) it faces out.
static func add_rim(to: Node3D, side: float) -> void:
	var steel := ToonMat.make(Color(0.82, 0.80, 0.74), 0.008, 0.5)
	var lip := ToonMat.make(Color(0.66, 0.66, 0.67), 0.0, 0.5)
	var hole := ToonMat.make(Color(0.05, 0.05, 0.06), 0.0)
	var turn := Vector3(0, 0, 90)
	to.add_child(Build.cyl(RIM_R, 0.30, steel, Vector3(side * 0.03, 0, 0), turn, 24, "Hub"))
	to.add_child(Build.cyl(0.075, 0.33, ToonMat.make(Color(0.74, 0.09, 0.12), 0.006), Vector3(side * 0.03, 0, 0), turn, 16, "HubCap"))
	for k in 5:
		var a := TAU * k / 5.0
		var at := Vector3(0, sin(a) * NUT_RING, cos(a) * NUT_RING)
		to.add_child(Build.cyl(0.042, 0.01, lip, at + Vector3(side * 0.177, 0, 0), turn, 16, "HoleLip"))
		to.add_child(Build.cyl(0.035, 0.01, hole, at + Vector3(side * 0.180, 0, 0), turn, 16, "HubHole"))


static func nut(nm: String) -> MeshInstance3D:
	return Build.cyl(0.025, 0.04, ToonMat.make(Color(0.56, 0.58, 0.61), 0.004, 0.4), Vector3.ZERO, Vector3(0, 0, 90), 6, nm)


static func make_flat() -> SpareWheel:
	var w := SpareWheel.new()
	w.flat = true
	w.item_name = "flat tyre"
	w.kind = "flat_wheel"
	w.mass = 16.0
	return w


## The van's own wheel, knocked off by the ramp jump's landing.
static func make_van_wheel() -> SpareWheel:
	var w := SpareWheel.new()
	w.item_name = "the van's wheel"
	w.kind = "van_wheel"
	return w


func _ready() -> void:
	super._ready()
	var look := Node3D.new()        # the van's own wheel; its outer face is +Z here
	look.name = "Look"
	look.rotation_degrees.y = -90.0
	add_child(look)
	look.add_child(Build.node(tyre_mesh(flat), rubber(), Transform3D.IDENTITY, "Tyre"))
	add_rim(look, 1.0)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.44
	shape.height = 0.26
	cs.shape = shape
	cs.rotation_degrees.x = 90.0
	add_child(cs)
