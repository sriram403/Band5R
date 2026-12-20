extends Node3D

## Two floating ends of a rigid skiff. Solve on the water plane, in the
## fixed pier's coordinates. The bridge owns the clock and wheel kick.
const KEEL := 4.6
const PAINTER := 3.0 # horizontal reach of bow line at this water height
const TYRES := 8.93
const POST := 15.08
const PERCH := Vector3(16.12, 0.63, 8.5)

var bow := Vector3.ZERO
var stern := Vector3.ZERO
var jammed := false
var slack := false
var released := false
var bumped := false
var _a := Vector2.ZERO
var _b := Vector2.ZERO
var _tip := Vector2.ZERO
var _water := 0.0
var _drop := 0.0
var _seen := false
var _head := 0.0
var _step := 0.0
var _flight := 0.0
var _takeoff := Vector3.ZERO
var _hull := Node3D.new()
var _bird := Node3D.new()
var _neck := Node3D.new()
var _line: Array[Node3D] = []


func setup(_builder, water: float) -> void:
	_water = water
	_build()
	load_state({})


func wave() -> void:
	_seen = true


func release_bow() -> void:
	if slack and not released:
		released = true
		slack = false
		_drop = 0.0


func hook(dt: float) -> void:
	if released:
		_a.x += 2.8 * dt
		_a.y += 1.5 * dt


func park() -> void:
	# Old saves have a locked road but no recorded boat.
	load_state({"ax": 9.8, "az": TYRES, "bx": 14.4, "bz": TYRES,
		"released": true, "drop": 1.0, "seen": true, "head": 1.0, "step": 1.0})


func _inside(p: Vector2) -> Vector2:
	p.y = clampf(p.y, -4.9, TYRES)
	# Underside fenders keep both ends outside the turntable's swept end.
	p.x = clampf(p.x, sqrt(11.85 * 11.85 - p.y * p.y), POST)
	return p


func tick(dt: float, angle: float, tide: float, guide: Vector3, length: float) -> void:
	var axis := Vector2(sin(deg_to_rad(angle)), cos(deg_to_rad(angle)))
	_tip = axis * 11.0
	var last := _b
	var eye := Vector2(guide.x, guide.z)
	var dy := guide.y - (_water + 0.6)
	var reach := sqrt(maxf(0.0, length * length - dy * dy))
	var haul := maxf(0.0, eye.distance_to(_b) - reach)
	# Overdamped motion. The ebb pushes harder on a loose bow. At the
	# rubber fenders the skiff can rest until either line moves it.
	var flow := Vector2(0.42, -0.14) * dt * (1.0 + tide)
	if released and _b.y >= TYRES - 0.1 and _a.x < _b.x:
		# A tethered stern swings the bow along the landing.
		flow = Vector2(-0.4,0.65) * dt * (1.0+tide)
	if _b.y < TYRES - 0.1 or _a.y < TYRES - 0.1:
		_a += flow * (1.7 if released else 1.0)
		_b += flow
	_b = _b.move_toward(eye, minf(haul, 2.6 * dt))
	# Project in turns. Neither line can push, and winding against a
	# blocked hull builds tension instead of jumping through a pile.
	for i in 8:
		if not released:
			_a = _tip + (_a - _tip).limit_length(PAINTER)
		var half := (_b - _a).normalized() * (KEEL * 0.5)
		var middle := (_a + _b) * 0.5
		_a = _inside(middle - half)
		_b = _inside(middle + half)
	var gap := _a.distance_to(_tip)
	slack = not released and gap < (2.91 if slack else 2.76)
	# The near corner of a rotating deck can foul the middle of a
	# crooked hull even when both ends clear. Test the full keel.
	jammed = not released and gap > 3.12
	var side := axis.orthogonal()
	for i in 9:
		var p := _a.lerp(_b, float(i) / 8.0)
		var beam := 0.35 if i == 0 else 0.76
		if absf(p.dot(side)) < 4.5 + beam and p.dot(axis) < 11.3 + beam:
			jammed = true
	if not bumped and (jammed or (_b.y >= TYRES - 0.01 and _b.y - last.y > dt * 0.65)):
		bumped = true
		_takeoff = _bird.position
	if released:
		_drop = minf(1.0, _drop + dt * 1.6)
	if _seen or bumped:
		_head = minf(1.0, _head + dt * 3.0)
	if slack or released:
		_step = minf(1.0, _step + dt * 1.4)
	if bumped:
		_flight = minf(1.0, _flight + dt * 0.7)
	_pose()


func save_state() -> Dictionary:
	return {"ax": _a.x, "az": _a.y, "bx": _b.x, "bz": _b.y,
		"tx": _tip.x, "tz": _tip.y, "jammed": jammed, "slack": slack,
		"released": released, "drop": _drop, "seen": _seen, "head": _head,
		"step": _step, "bumped": bumped, "flight": _flight,
		"ox": _takeoff.x, "oy": _takeoff.y, "oz": _takeoff.z}


func load_state(d: Dictionary) -> void:
	_a = Vector2(d.get("ax", 14.0), d.get("az", 0.0))
	_b = Vector2(d.get("bx", 14.0), d.get("bz", KEEL))
	_tip = Vector2(d.get("tx", 11.0), d.get("tz", 0.0))
	jammed = d.get("jammed", false)
	slack = d.get("slack", false)
	released = d.get("released", false)
	_drop = d.get("drop", 0.0)
	_seen = d.get("seen", false)
	_head = d.get("head", 0.0)
	_step = d.get("step", 0.0)
	bumped = d.get("bumped", false)
	_flight = d.get("flight", 0.0)
	_takeoff = Vector3(d.get("ox", 0.0), d.get("oy", 0.0), d.get("oz", 0.0))
	_pose()


func _pose() -> void:
	bow = Vector3(_a.x, _water + 0.6, _a.y)
	stern = Vector3(_b.x, _water + 0.6, _b.y)
	_hull.position = bow - Vector3.UP * 0.6
	_hull.rotation.y = atan2(_b.x - _a.x, _b.y - _a.y)
	_bird.position = _hull.transform * Vector3(0, 0.26 + 0.24 * _step + 0.24 * sin(PI * _step), 1.5 - _step)
	_neck.position.y = lerpf(-0.39, 0.0, _head)
	if bumped:
		_bird.position = _takeoff.lerp(PERCH, _flight) + Vector3.UP * 1.9 * sin(PI * _flight)
	var end := Vector3(_tip.x, 0.22, _tip.y)
	var sag := maxf(0.0, PAINTER - _tip.distance_to(_a)) * 0.64
	if released:
		end = end.lerp(Vector3(bow.x, _water, bow.z), _drop)
		sag = 0.45
	var start := bow
	for i in _line.size():
		var f := float(i + 1) / _line.size()
		var finish := bow.lerp(end, f) - Vector3.UP * sag * sin(PI * f)
		var link := _line[i]
		link.visible = _drop < 1.0
		if link.visible:
			link.position = (start + finish) * 0.5
			link.basis = Basis(Quaternion(Vector3.UP, (finish - start).normalized()))
			link.scale = Vector3(1, start.distance_to(finish), 1)
		start = finish


func _build() -> void:
	# Village colours: old blue paint, cream trim, dark teak and coir.
	var blue := ToonMat.make(Color(0.12, 0.39, 0.56))
	var cream := ToonMat.make(Color(0.94, 0.91, 0.77))
	var teak := ToonMat.make(Color(0.42, 0.23, 0.12))
	var coir := ToonMat.make(Color(0.95, 0.67, 0.27))
	var slate := ToonMat.make(Color(0.34, 0.42, 0.48))
	var black := ToonMat.make(Color(0.09, 0.10, 0.13))
	add_child(_hull)
	_hull.name = "Skiff"
	_hull.add_child(Build.box(Vector3(1.37, 0.29, 3.45), teak, Vector3(0, 0, 2.85)))
	_hull.add_child(Build.box(Vector3(1.41, 0.65, 0.12), blue, Vector3(0, 0.2, KEEL)))
	for s in [-1.0, 1.0]:
		var side := float(s)
		var p := Vector3(side * 0.70, 0.21, 2.87)
		var fore := Vector3(side * 0.35, 0.21, 0.575)
		var rake := Vector3(0, side * 31.3, 0)
		_hull.add_child(Build.box(Vector3(0.12, 0.7, 3.5), blue, p))
		_hull.add_child(Build.box(Vector3(0.12, 0.7, 1.38), blue, fore, rake))
		_hull.add_child(Build.box(Vector3(0.15, 0.10, 3.5), cream, p + Vector3.UP * 0.32))
		_hull.add_child(Build.box(Vector3(0.15, 0.10, 1.38), cream, fore + Vector3.UP * 0.32, rake))
	for z in [0.0, KEEL]:
		_hull.add_child(Build.cyl(0.075, 0.49, teak, Vector3(0, 0.48, z)))
	for z in [1.38, 3.55]:
		_hull.add_child(Build.box(Vector3(1.34, 0.11, 0.36), teak, Vector3(0, 0.37, z)))
	_hull.add_child(Build.box(Vector3(0.6, 0.10, 0.41), teak, Vector3(0, 0.45, 0.62)))
	_hull.add_child(Build.sphere(0.4, slate, Vector3(-0.12, 0.32, 2.6), Vector3(1.2, 0.65, 1.7), "Net"))
	for i in 4:
		_hull.add_child(Build.sphere(0.085, coir, Vector3(0.26, 0.46, 2.22 + i * 0.18)))
	for i in 8:
		var rope := Build.cyl(0.043, 1.0, coir, Vector3.ZERO, Vector3.ZERO, 7, "BowLine")
		_line.append(rope)
		add_child(rope)
	for z in [PERCH.z, 3.0, -2.0]:
		add_child(Build.cyl(0.18, 5.0, teak, Vector3(PERCH.x, PERCH.y - 2.5, z), Vector3.ZERO, 10, "Pile"))
	add_child(_bird)
	_bird.name = "Heron"
	_bird.add_child(_neck)
	_bird.add_child(Build.sphere(0.17, cream, Vector3(0, 0.38, 0), Vector3(1, 1, 1.7)))
	for s in [-1.0, 1.0]:
		var x := float(s)
		_bird.add_child(Build.cyl(0.018, 0.36, coir, Vector3(x * 0.062, 0.18, 0)))
		_bird.add_child(Build.sphere(0.13, slate, Vector3(x * 0.115, 0.40, -0.06), Vector3(0.65, 1, 2)))
		_neck.add_child(Build.sphere(0.023, black, Vector3(x * 0.101, 1.00, 0.34)))
	_neck.add_child(Build.cyl(0.065, 0.39, cream, Vector3(0, 0.61, 0.19), Vector3(-18, 0, 0)))
	_neck.add_child(Build.cyl(0.055, 0.30, cream, Vector3(0, 0.87, 0.21), Vector3(39, 0, 0)))
	_neck.add_child(Build.sphere(0.11, cream, Vector3(0, 0.98, 0.32), Vector3(1, 1, 1.45)))
	_neck.add_child(Build.cone(0.052, 0.35, coir, Vector3(0, 0.97, 0.60), Vector3(90, 0, 0)))
