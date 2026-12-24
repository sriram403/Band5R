class_name YardGate
extends Node3D

## A person-wide gate in a fence (List 6, 19: the openings by the windmill looked like a door that was open and
## wasn't one). Closed at first; E swings the leaf away from whoever opens it, E again shuts it, from both sides.
## The leaf is one solid body that turns with what you see. It never goes through anybody: it waits.
## Built round its middle: x along the fence, the hinge at -x.

const WIDE := 1.26                ## m, the leaf
const TALL := 1.42
const POST_X := 0.75              ## m from the middle to each post
const OPEN_DEG := 100.0
const SWING := 125.0              ## degrees a second

var is_open := false
var leaf: AnimatableBody3D
var _goal := 0.0
var _latches: Array[Node3D] = []
var _box: BoxShape3D
var _wait := 0.0


## `height`: the ground at a point of this gate's own space (x and z used).
func setup(height: Callable) -> void:
	var white := ToonMat.make(Color(0.92, 0.92, 0.94), 0.008)
	var coal := ToonMat.make(Color(0.15, 0.15, 0.17), 0.01)
	var steel := ToonMat.make(Color(0.42, 0.43, 0.46), 0.006)
	var red := ToonMat.make(Color(0.85, 0.10, 0.09), 0.006)
	for sx: float in [-1.0, 1.0]:
		var y: float = height.call(Vector3(sx * POST_X, 0, 0))
		add_child(Build.solid_box(Vector3(0.2, 2.1, 0.2), coal, Vector3(sx * POST_X, y + 0.75, 0), Vector3.ZERO, "GatePost"))
		add_child(Build.box(Vector3(0.27, 0.06, 0.27), white, Vector3(sx * POST_X, y + 1.83, 0), Vector3.ZERO, "PostCap"))
	# clear of the ground all the way round its swing
	var low := -1.0
	for a in range(-100, 101, 20):
		for r: float in [0.3, 0.8, WIDE]:
			var v := Vector3(-WIDE * 0.5, 0, 0) + Vector3(r, 0, 0).rotated(Vector3.UP, deg_to_rad(float(a)))
			low = maxf(low, float(height.call(v)))
	leaf = AnimatableBody3D.new()
	leaf.name = "Leaf"
	leaf.sync_to_physics = false
	leaf.collision_layer = 1
	leaf.collision_mask = 0
	leaf.position = Vector3(-WIDE * 0.5, low + 0.07, 0)
	add_child(leaf)
	var mid := Vector3(WIDE * 0.5, TALL * 0.5, 0)
	_box = BoxShape3D.new()
	_box.size = Vector3(WIDE - 0.02, TALL, 0.08)
	var cs := CollisionShape3D.new()
	cs.shape = _box
	cs.position = mid
	leaf.add_child(cs)
	# upright boards on a dark frame: a door, not three more rails of the fence
	var n := 7
	for k in n:
		var w := WIDE / float(n)
		leaf.add_child(Build.box(Vector3(w - 0.035, TALL - 0.06 * float(k % 2), 0.035), white, Vector3((float(k) + 0.5) * w, (TALL - 0.06 * float(k % 2)) * 0.5, 0), Vector3.ZERO, "Board"))
	for z: float in [-1.0, 1.0]:
		for y: float in [0.25, 1.12]:
			leaf.add_child(Build.box(Vector3(WIDE - 0.04, 0.12, 0.03), coal, Vector3(WIDE * 0.5, y, z * 0.032), Vector3.ZERO, "Ledge"))
		var up := rad_to_deg(atan2(0.75, WIDE - 0.24))
		leaf.add_child(Build.box(Vector3(1.24, 0.1, 0.028), coal, Vector3(WIDE * 0.5, 0.685, z * 0.031), Vector3(0, 0, up), "Brace"))
		leaf.add_child(Build.box(Vector3(0.1, 0.34, 0.012), steel, Vector3(WIDE - 0.12, 0.92, z * 0.053), Vector3.ZERO, "LatchPlate"))
	for y: float in [0.25, 1.12]:
		leaf.add_child(Build.cyl(0.035, 0.2, steel, Vector3(-0.01, y, 0), Vector3.ZERO, 8, "Hinge"))
	Build.join(leaf)
	# the latch, both sides: the one red thing
	for z: float in [-1.0, 1.0]:
		var l := Node3D.new()
		l.name = "Latch"
		l.position = Vector3(WIDE - 0.12, 0.95, z * 0.085)
		l.add_child(Build.box(Vector3(0.24, 0.05, 0.04), red, Vector3(-0.08, 0, 0), Vector3.ZERO, "Lever"))
		leaf.add_child(l)
		_latches.append(l)
	leaf.add_child(Build.interact_area(Vector3(WIDE, TALL, 0.36), mid, "Open the gate", func(p): use(p), "Handle"))
	set_physics_process(false)


func use(p: Node3D) -> void:
	swing(not is_open, to_local(p.global_position).z if p != null else 1.0)


## `from_z`: which side the person stands on; it opens away from them. `now`: there at once.
func swing(open: bool, from_z := 1.0, now := false) -> void:
	is_open = open
	(leaf.get_node("Handle") as Node).set_meta("prompt", ("Close" if open else "Open") + " the gate")
	if open and absf(leaf.rotation.y) < 0.05:
		_goal = deg_to_rad(OPEN_DEG) * (1.0 if from_z >= 0.0 else -1.0)
	elif open:
		_goal = deg_to_rad(OPEN_DEG) * signf(leaf.rotation.y)
	else:
		_goal = 0.0
	if now:
		leaf.rotation.y = _goal
		leaf.reset_physics_interpolation()
		_tilt(0.0)
		set_physics_process(false)
		return
	Sfx.play3d("latch", leaf.global_position + Vector3.UP, -4.0)
	if open:
		Sfx.play3d("door_open", leaf.global_position + Vector3.UP, -4.0)
	_tilt(35.0)
	_wait = 0.0
	set_physics_process(true)


func _tilt(deg: float) -> void:
	for l in _latches:
		l.rotation.z = deg_to_rad(deg)


func _physics_process(delta: float) -> void:
	var left := absf(_goal - leaf.rotation.y)
	# it gathers way and eases into its end
	var v := deg_to_rad(SWING) * clampf(left * 2.2, 0.2, 1.0) * minf(1.0, 0.25 + _wait * 3.0)
	_wait += delta
	var to := move_toward(leaf.rotation.y, _goal, v * delta)
	if _somebody_at(to):
		_wait = 0.0
		return
	leaf.rotation.y = to
	if is_equal_approx(to, _goal):
		_tilt(0.0)
		if not is_open:
			Sfx.play3d("door_close", leaf.global_position + Vector3.UP, -4.0)
		set_physics_process(false)


## Would the leaf touch a person, the van or a loose thing there? Then it stands still till they are out of the way.
func _somebody_at(angle: float) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _box
	q.margin = 0.02
	q.collision_mask = 2 | 8 | Carryable.LAYER
	var turned := Transform3D(Basis(Vector3.UP, angle), leaf.position)
	q.transform = (global_transform * turned) * Transform3D(Basis(), Vector3(WIDE * 0.5, TALL * 0.5, 0))
	for hit in get_world_3d().direct_space_state.intersect_shape(q, 8):
		# whoever leans on it from behind is not in its way: it turns away from them
		if (leaf.to_local((hit["collider"] as Node3D).global_position)).z * (angle - leaf.rotation.y) <= 0.0:
			return true
	return false
