class_name SpareWheel
extends Carryable

## Physical spare taken from the camper's rear mount during the opening, or
## (flat = true) the punctured wheel that comes off the hub.
var flat := false
var red := false                 ## the winter wheel out of P2's store: a red rim (WinterStore)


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
static func add_rim(to: Node3D, side: float, is_red := false) -> void:
	var steel := rim_mat(is_red)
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


static func rim_mat(is_red: bool) -> Material:
	return ToonMat.make(Color(0.80, 0.07, 0.06) if is_red else Color(0.82, 0.80, 0.74), 0.008, 0.5)


## `w` under this name; a red one is known by its name, in a save too.
static func called(w: SpareWheel, nm: String, is_red: bool) -> SpareWheel:
	w.red = is_red
	w.name = ("WinterWheel" + nm) if is_red else nm
	return w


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


## In the crate on the rack it stands up on the shelf (its middle at the shelf, half of it hung through the floor).
func stow(slot: Node3D) -> void:
	super.stow(slot)
	if slot.has_meta("accepts"):
		position.y = (0.44 * SAG if flat else 0.44) + 0.04


var _roll_t := -1.0             ## s it has been rolling by itself, -1: it is not
var _roll_from: Node3D          ## the van it came off, passed through until it is clear


## On a hill (the sledge's yard): a wheel thrown or let go of on the slope stands up and runs, and only falls over once
## it has really slowed down.
static var hills := false
var _crossed := false           ## it has been over a road on the mountain: the ploughed bank beyond it stops it


## A slope a wheel runs down: the sledge's yard, and P2's mountain.
func _hilly() -> bool:
	return hills or Mountain.on_it(global_position.x, global_position.z) > 0.3


## How much the ground holds it back. On the mountain: nothing on a road or P2's drive, loose snow beside them, and
## the bank the plough threw up once it has crossed a road, so it ends by the road and not in the valley.
func _holds_back(at: Vector3) -> float:
	if SnowSlider.snow_at.is_valid():
		return 0.30 * float(SnowSlider.snow_at.call(at))
	if not _hilly():
		return 0.0
	if Landscape.road_distance(at.x, at.z) < Landscape.ROAD_HALF + 0.2:
		_crossed = true
		return 0.0
	if _crossed:
		return 3.0
	return 0.03 if absf(at.x - Mountain.GATE.x) < 2.4 and at.z > Mountain.HOUSE.z and at.z < Mountain.GATE.y else 0.2


func throw_from(p, dir: Vector3) -> void:
	super.throw_from(p, dir)
	if _hilly() and holders.is_empty() and stowed_in == null and not flat:
		_crossed = false
		var v := linear_velocity
		var ahead := Vector3(v.x, 0, v.z).normalized()
		global_basis = Basis(Vector3.UP.cross(ahead), Vector3.UP, ahead).rotated(Vector3.UP, PI * 0.5).orthonormalized()
		reset_physics_interpolation()
		_roll_t = 0.0
		angular_damp = 0.05
		linear_damp = 0.05
		angular_velocity = Vector3.UP.cross(v) / 0.44


## Off a moving van: it runs on upright at `v`, slows, and falls over.
func roll_off(v: Vector3, van: Node3D) -> void:
	_roll_t = 0.0
	_roll_from = van
	add_collision_exception_with(van)
	angular_damp = 0.05
	linear_damp = 0.05
	linear_velocity = v
	angular_velocity = Vector3.UP.cross(v) / 0.44


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if _roll_from != null and (not is_instance_valid(_roll_from) or global_position.distance_to(_roll_from.global_position) > 4.0):
		if is_instance_valid(_roll_from):
			remove_collision_exception_with(_roll_from)
		_roll_from = null
	if _roll_t < 0.0:
		return
	_roll_t += delta
	var steep := _hilly()
	var axle := global_basis.z.normalized()
	var level := Vector3(axle.x, 0.0, axle.z)
	var speed := linear_velocity.length()
	var over := (_roll_t > 9.0 and not (steep and speed > 1.3 and _roll_t < 40.0)) or (_roll_t > 0.4 and speed < 1.3) or level.length() < 0.5
	if over or not holders.is_empty() or stowed_in != null:
		angular_damp = 0.8
		linear_damp = 0.1
		if not holders.is_empty() or stowed_in != null or level.length() < 0.5 or _roll_t > (46.0 if steep else 16.0):
			_roll_t = -1.0
			return
		_roll_t = maxf(_roll_t, 9.01)            # it has slowed: it leans until it lies on its side
		angular_velocity += Vector3.UP.cross(axle).normalized() * 14.0 * delta
		return
	if _roll_t > 2.5 and not steep:
		angular_damp = 0.6
		linear_damp = 0.4
	# a turning wheel keeps itself upright
	angular_velocity = axle * angular_velocity.dot(axle) + axle.cross(level.normalized()) * 8.0
	if steep:
		# it leans down the hill and so turns down it
		var at := global_position
		linear_damp = 0.03 + _holds_back(at)
		var fall := Vector3(Landscape.ground(at.x - 0.6, at.z) - Landscape.ground(at.x + 0.6, at.z), 0,
			Landscape.ground(at.x, at.z - 0.6) - Landscape.ground(at.x, at.z + 0.6)) / 1.2
		var ahead := Vector3(linear_velocity.x, 0, linear_velocity.z).normalized()
		angular_velocity += Vector3.UP * clampf(ahead.cross(fall).y * 6.0, -1.6, 1.6)


func _ready() -> void:
	super._ready()
	var look := Node3D.new()        # the van's own wheel; its outer face is +Z here
	look.name = "Look"
	look.rotation_degrees.y = -90.0
	add_child(look)
	look.add_child(Build.node(tyre_mesh(flat), rubber(), Transform3D.IDENTITY, "Tyre"))
	add_rim(look, 1.0, red)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.44
	shape.height = 0.26
	cs.shape = shape
	cs.rotation_degrees.x = 90.0
	add_child(cs)
