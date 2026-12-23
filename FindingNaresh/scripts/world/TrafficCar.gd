class_name TrafficCar
extends AnimatableBody3D

## Ordinary traffic (placed from the table in `LevelLayout.TRAFFIC` by
## `Traffic`). Cars follow one road's sampled centreline, keep left, slow
## down behind anything in their lane, stop for it when it is close (the van,
## another car, a person on foot), honk and drive round it, and make a three-point turn
## at the ends of their patrol. Far from everyone they sleep.

const CRUISE := 9.0             ## m/s, about 32 km/h
const TURN_SPEED := 2.4         ## m/s in the three-point turn
## Lane centre from the road's centre line (the road is 8 m wide). Close to the
## verge, so a 2.24 m van driven down the middle still passes with room to spare.
const LANE_OFFSET := 2.4
const LOOK_AHEAD := 9.0        ## m; anything this close ahead in the lane: stop
const SLOW_AHEAD := 32.0        ## m; anything this close ahead: half speed
const SLEEP_BEYOND := 600.0     ## m from every player and the van: stand still

var route: Route
var first := 0
var last := 0
var progress := 0.0            ## route sample index, including fractions
var direction := 1             ## +1 along the route, -1 toward its start
var speed := 0.0
var waiting := false
var slowing := false
var active := true             ## false: put away by the mood curve (Traffic.density)
var lane_offset := LANE_OFFSET
var _turn := -1.0              ## 0..1 through a three-point turn at a patrol end, else -1
var _heading := Vector3.FORWARD
var _probes := {}              ## size -> BoxShape3D
var _asleep := false
var body_half := 2.0           ## m from its middle to its nose, where the look-ahead starts
var _sleep_t := 0.0
const VERGE_OUT := 2.0          ## m past the road's edge a car may put its wheels
var half_width := 0.9
var _legs: Array[Vector3] = []  ## three-point turn: (length, start angle, way +1 forward / -1 reverse)
var _turn_s := 0.0              ## m driven of the turn
var _turn_len := 1.0
var _turn_r := 4.5
var _pause := 0.0               ## s still to stand (before the turn, at each gear change)
var _turn_at := -1.0            ## sample where this end's turn starts, once looked for
var _origin := Vector3.ZERO     ## the road's middle where the turn began
var _tf := Vector3.FORWARD
var _tl := Vector3.LEFT
var _dodge := 0.0               ## m left of the lane (negative: over the road)
var _slope := 0.0               ## how fast _dodge changes per metre driven
var _pass := {}                 ## from, to, s, in, out: driving round something
var _wait_t := 0.0
var _try_t := 0.0
var _toot_t := 1.5
var _toot := -1.0
var _horn: NoiseLoop
var _wheels: Array[Node3D] = []
var _wheel_basis: Array[Basis] = []
var _tails: Array[MeshInstance3D] = []
static var _brake_mat: Material


func configure(r: Route, a: int, b: int, start: int, way: int) -> void:
	route = r
	first = a
	last = b
	progress = float(start)
	direction = 1 if way >= 0 else -1


func _ready() -> void:
	collision_layer = 1
	collision_mask = 1 | 8 | 64
	sync_to_physics = true
	add_to_group("traffic_car")
	_build()
	for n in get_children():
		var m := n as MeshInstance3D
		if m == null:
			continue
		if m.mesh is CylinderMesh and m.position.y < 0.5 and m.position.z < -0.5:
			_wheels.append(m)
			_wheel_basis.append(m.basis)
		elif m.mesh is BoxMesh and m.position.z > body_half and absf(m.position.y - 0.76) < 0.01:
			_tails.append(m)
	_position_on_road()


## The body and its collision. A lorry builds its own.
func _build() -> void:
	var size := build_body(self, KINDS[look % KINDS.size()], PAINT[(look * 5 + 1) % PAINT.size()])
	body_half = size.z * 0.5
	half_width = size.x * 0.5
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position = Vector3(0, size.y * 0.5, 0)
	add_child(cs)


const KINDS := ["hatch", "estate", "truck", "hatch", "pickup", "van", "estate", "tanker"]
const PAINT := [Color(0.90, 0.90, 0.92), Color(0.20, 0.20, 0.23), Color(0.58, 0.60, 0.64), Color(0.38, 0.40, 0.44), Color(0.74, 0.75, 0.78)]
var look := 0                    ## which of KINDS / PAINT


## Puts a vehicle's meshes under `n` (nose at -Z, wheels on y = 0) and returns
## its size. The windows are dark, the lamps lit: it's a grey winter's day.
static func build_body(n: Node3D, kind: String, col: Color) -> Vector3:
	var paint := ToonMat.make(col)
	var dark := ToonMat.make(Color(0.13, 0.13, 0.15))
	var glass := ToonMat.make(Color(0.20, 0.24, 0.29), 0.0, 0.3)
	var steel := ToonMat.make(Color(0.55, 0.56, 0.59))
	var lamp := ToonMat.make(Color(1.0, 0.96, 0.82), 0.0, 0.4, Color(1.0, 0.92, 0.70))
	var tail := ToonMat.make(Color(0.62, 0.08, 0.09), 0.0, 0.4, Color(0.45, 0.02, 0.02))
	var w := 1.7
	var l := 3.8
	var h := 1.5
	var r := 0.33
	var axles := [-1.2, 1.15]
	match kind:
		"hatch", "estate", "pickup":
			if kind != "hatch":
				l = 4.5
				axles = [-1.45, 1.4]
			n.add_child(Build.box(Vector3(w, 0.52, l), paint, Vector3(0, 0.62, 0), Vector3.ZERO, "Body"))
			n.add_child(Build.box(Vector3(w + 0.04, 0.16, l + 0.12), dark, Vector3(0, 0.38, 0), Vector3.ZERO, "Sill"))
			var z0 := -l * 0.5 + 1.15                 # foot of the windscreen
			var z1 := l * 0.5 - 0.12
			if kind == "pickup":
				z1 = 0.55
				for s in [-1.0, 1.0]:
					n.add_child(Build.box(Vector3(0.08, 0.34, 1.6), paint, Vector3(s * 0.8, 1.02, 1.4), Vector3.ZERO, "BedSide"))
				n.add_child(Build.box(Vector3(w, 0.34, 0.08), paint, Vector3(0, 1.02, 2.2), Vector3.ZERO, "TailGate"))
				n.add_child(Build.box(Vector3(1.2, 0.5, 1.0), steel, Vector3(0, 1.1, 1.3), Vector3(0, 8, 0), "Load"))
			var mid := (z0 + z1) * 0.5 + 0.12
			n.add_child(Build.box(Vector3(w - 0.24, 0.56, z1 - z0 - 0.35), glass, Vector3(0, 1.13, mid), Vector3.ZERO, "Glass"))
			n.add_child(Build.box(Vector3(w - 0.20, 0.10, z1 - z0 - 0.45), paint, Vector3(0, 1.44, mid + 0.04), Vector3.ZERO, "Roof"))
			n.add_child(Build.box(Vector3(w - 0.26, 0.05, 0.75), glass, Vector3(0, 1.13, z0 + 0.10), Vector3(48, 0, 0), "Windscreen"))
			for z in ([mid, z1 - 0.1] if kind != "pickup" else [z1 - 0.1]):
				n.add_child(Build.box(Vector3(w - 0.19, 0.56, 0.10), paint, Vector3(0, 1.13, z), Vector3.ZERO, "Pillar"))
			if kind == "estate":
				n.add_child(Build.box(Vector3(1.0, 0.34, 1.3), dark, Vector3(0, 1.67, mid + 0.1), Vector3.ZERO, "RoofBox"))
		"truck", "tanker", "crane", "van":
			w = 2.15
			l = 6.2 if kind != "van" else 4.9
			h = 2.9 if kind != "van" else 2.3
			r = 0.44 if kind != "van" else 0.36
			axles = [-l * 0.5 + 1.0, l * 0.5 - 1.2]
			var f := -l * 0.5
			n.add_child(Build.box(Vector3(w - 0.1, 0.24, l), dark, Vector3(0, 0.62, 0), Vector3.ZERO, "Chassis"))
			if kind == "van":
				w = 1.95
				n.add_child(Build.box(Vector3(w, 1.55, l - 1.35), paint, Vector3(0, 1.42, 0.62), Vector3.ZERO, "Box"))
				n.add_child(Build.box(Vector3(w, 0.66, 1.4), paint, Vector3(0, 0.98, f + 0.7), Vector3.ZERO, "Nose"))
				n.add_child(Build.box(Vector3(w - 0.12, 0.05, 1.1), glass, Vector3(0, 1.72, f + 1.05), Vector3(50, 0, 0), "Windscreen"))
				n.add_child(Build.box(Vector3(w + 0.02, 0.5, 0.8), glass, Vector3(0, 1.72, f + 1.85), Vector3.ZERO, "DoorGlass"))
			else:
				n.add_child(Build.box(Vector3(w, 0.95, 1.7), paint, Vector3(0, 1.2, f + 0.85), Vector3.ZERO, "CabLow"))
				n.add_child(Build.box(Vector3(w - 0.1, 0.75, 1.5), glass, Vector3(0, 2.0, f + 0.92), Vector3.ZERO, "CabGlass"))
				n.add_child(Build.box(Vector3(w, 0.16, 1.7), paint, Vector3(0, 2.42, f + 0.9), Vector3.ZERO, "CabRoof"))
				for s in [-1.0, 1.0]:
					n.add_child(Build.box(Vector3(0.10, 0.75, 0.12), paint, Vector3(s * (w * 0.5 - 0.06), 2.0, f + 0.16), Vector3.ZERO, "Pillar"))
					n.add_child(Build.box(Vector3(0.10, 0.75, 0.3), paint, Vector3(s * (w * 0.5 - 0.06), 2.0, f + 1.55), Vector3.ZERO, "Pillar"))
				if kind == "truck":
					n.add_child(Build.box(Vector3(w, 2.0, l - 2.0), ToonMat.make(Color(0.88, 0.88, 0.90)), Vector3(0, 1.8, 0.95), Vector3.ZERO, "Box"))
					n.add_child(Build.box(Vector3(w + 0.03, 0.22, l - 2.0), paint, Vector3(0, 1.35, 0.95), Vector3.ZERO, "Band"))
				elif kind == "tanker":
					n.add_child(Build.cyl(0.95, l - 2.1, steel, Vector3(0, 1.75, 0.95), Vector3(90, 0, 0), 18, "Tank"))
					for z in [-0.6, 0.95, 2.5]:
						n.add_child(Build.cyl(0.98, 0.1, dark, Vector3(0, 1.75, z), Vector3(90, 0, 0), 18, "Hoop"))
				else:
					n.add_child(Build.box(Vector3(w, 0.4, l - 2.0), steel, Vector3(0, 0.98, 0.95), Vector3.ZERO, "Deck"))
					n.add_child(Build.box(Vector3(0.7, 1.0, 0.7), dark, Vector3(0, 1.6, 0.1), Vector3.ZERO, "Turret"))
					n.add_child(Build.box(Vector3(0.3, 0.3, 3.4), paint, Vector3(0, 2.5, 1.6), Vector3(14, 0, 0), "Boom"))
					n.add_child(Build.box(Vector3(0.9, 0.7, 0.9), steel, Vector3(0, 1.95, 3.1), Vector3.ZERO, "Basket"))
					n.add_child(Build.box(Vector3(0.9, 0.14, 0.24), ToonMat.make(Color(1.0, 0.62, 0.18), 0.0, 0.4, Color(1.0, 0.5, 0.1)), Vector3(0, 2.58, f + 0.7), Vector3.ZERO, "Beacon"))
	for s in [-1.0, 1.0]:
		for z in axles:
			n.add_child(Build.cyl(r, 0.24, dark, Vector3(s * (w * 0.5 - 0.08), r, z), Vector3(0, 0, 90), 14, "Wheel"))
			n.add_child(Build.cyl(r * 0.5, 0.26, steel, Vector3(s * (w * 0.5 - 0.07), r, z), Vector3(0, 0, 90), 10, "Hub"))
		n.add_child(Build.box(Vector3(0.32, 0.17, 0.06), lamp, Vector3(s * (w * 0.5 - 0.27), 0.74, -l * 0.5 - 0.03), Vector3.ZERO, "Lamp"))
		n.add_child(Build.box(Vector3(0.26, 0.16, 0.06), tail, Vector3(s * (w * 0.5 - 0.2), 0.76, l * 0.5 + 0.03), Vector3.ZERO, "Tail"))
	return Vector3(w, h, l)


## How wide a strip ahead it watches: its own lane, not the one beside it.
func _probe_width() -> float:
	return 1.8


## Out on the road, or put away (mood curve): hidden, no collision, no driving.
func set_active(on: bool) -> void:
	active = on
	visible = on
	collision_layer = 1 if on else 0
	set_physics_process(on)
	_toot = -1.0
	if _horn != null:
		_horn.target = 0.0


func _physics_process(delta: float) -> void:
	if route == null:
		return
	_sleep_t -= delta
	if _sleep_t <= 0.0:
		_sleep_t = 0.5
		_asleep = not _anyone_within(SLEEP_BEYOND)
	if _asleep:
		return
	var was := speed
	if _turn >= 0.0:
		_drive_turn(delta)
	else:
		_drive_lane(delta)
	_position_on_road()
	_show_brakes(waiting or _pause > 0.0 or speed < was - 0.5 * delta)


func _drive_lane(delta: float) -> void:
	var stop_at := float(last if direction > 0 else first)
	var left_m := (stop_at - progress) * float(direction) * Route.SAMPLE_SPACING
	if left_m < 40.0:
		if _turn_at < 0.0:
			_turn_at = _find_turn(stop_at)
		left_m = (_turn_at - progress) * float(direction) * Route.SAMPLE_SPACING
	if _pass.is_empty():
		waiting = _blocked(LOOK_AHEAD)
		slowing = not waiting and _blocked(SLOW_AHEAD)
	else:
		waiting = _pass_blocked()
		slowing = true
	var target := 0.0 if waiting else 3.2 if not _pass.is_empty() else CRUISE * (0.5 if slowing else 1.0)
	target = minf(target, sqrt(maxf(0.0, 2.0 * 2.5 * left_m)) + 0.15)
	speed = move_toward(speed, target, (12.0 if waiting else 2.0 if target > speed else 5.0) * delta)
	_held_up(delta)
	var step := minf(speed * delta, maxf(left_m, 0.0))
	progress += float(direction) * step / Route.SAMPLE_SPACING
	if not _pass.is_empty():
		_pass["s"] = float(_pass["s"]) + step
		_dodge = _pass_offset(float(_pass["s"]))
		_slope = (_pass_offset(float(_pass["s"]) + 0.2) - _dodge) / 0.2
		if float(_pass["s"]) >= float(_pass["out"]) + 12.0:
			_pass = {}
			_dodge = 0.0
			_slope = 0.0
	elif left_m <= 0.05:
		speed = 0.0
		_start_turn()
	else:
		# whatever is left of a turn's last few centimetres
		var was := _dodge
		_dodge = move_toward(_dodge, 0.0, step * 0.12)
		_slope = (_dodge - was) / step if step > 0.001 else 0.0


## Stood behind something: toot, then try to drive round it.
func _held_up(delta: float) -> void:
	if _toot >= 0.0:
		_toot += delta
		_horn.target = 1.0 if _toot < 0.18 or (_toot > 0.36 and _toot < 0.56) else 0.0
		if _toot > 0.6:
			_toot = -1.0
	if not waiting:
		_wait_t = 0.0
		_toot_t = 1.5
		return
	var b := _blocker()
	if b == null:
		return
	_wait_t += delta
	_toot_t -= delta
	if _toot_t <= 0.0:
		_toot_t = 6.0
		if _horn == null:
			_horn = NoiseLoop.new()
			_horn.kind = NoiseLoop.Kind.HORN
			_horn.volume_db = -5.0
			_horn.position = Vector3(0, 0.8, -body_half)
			add_child(_horn)
		_toot = 0.0
	_try_t -= delta
	if _wait_t > 3.0 and speed < 0.1 and _try_t <= 0.0:
		_try_t = 0.7
		_plan_pass(b)


## The van or person right ahead; null if it is another car (queue behind it).
func _blocker() -> Node3D:
	var best: Node3D = null
	var near := INF
	for n in _hits(_probe_pose(LOOK_AHEAD), Vector3(_probe_width() + 0.4, 1.1, LOOK_AHEAD), false):
		var d := n.global_position.distance_to(global_position)
		if d < near:
			near = d
			best = n
	return null if best is TrafficCar else best


func _plan_pass(b: Node3D) -> void:
	var v: Variant = b.get("linear_velocity") if b is Camper else b.get("velocity")
	if v is Vector3 and (v as Vector3).length() > 1.0:
		return
	var fr := _frame(progress)
	var f: Vector3 = fr[1]
	var l: Vector3 = fr[2]
	var d := b.global_position - (fr[0] as Vector3)
	var hw := 0.4
	var hl := 0.4
	if b is Camper:
		var c := absf(b.global_basis.z.normalized().dot(f))
		var sn := sqrt(maxf(0.0, 1.0 - c * c))
		hw = 1.15 * c + 2.7 * sn
		hl = 2.7 * c + 1.15 * sn
	var gap := d.dot(f) - hl - body_half
	if gap < 1.5:
		return
	var need := hw + half_width + 0.6
	var most := Landscape.ROAD_HALF + VERGE_OUT - half_width
	var sides := [d.dot(l) - need, d.dot(l) + need]
	if absf(float(sides[1]) - lane_offset) < absf(float(sides[0]) - lane_offset):
		sides.reverse()
	for side: float in sides:
		if absf(side) > most:
			continue
		if side < 1.0 and _oncoming(gap + 50.0):
			continue
		_pass = {"from": _dodge, "to": side - lane_offset, "s": 0.0, "in": maxf(gap, 3.0),
			"out": gap + hl * 2.0 + body_half * 2.0 + 1.0}
		var room := (float(last if direction > 0 else first) - progress) * float(direction) * Route.SAMPLE_SPACING
		var ok := room > float(_pass["out"]) + 14.0
		var at := 1.0
		while ok and at < float(_pass["out"]) + 12.0:
			ok = _pose_free(at)
			at += 2.0
		if ok:
			return
		_pass = {}


func _pass_offset(at: float) -> float:
	return lerpf(float(_pass["from"]), float(_pass["to"]), smoothstep(0.0, float(_pass["in"]), at)) \
		* (1.0 - smoothstep(float(_pass["out"]), float(_pass["out"]) + 12.0, at))


## Would the car fit `ahead` metres further along the way round?
func _pose_free(ahead: float, spare := 0.2) -> bool:
	var at := float(_pass["s"]) + ahead
	var fr := _frame(progress + float(direction) * ahead / Route.SAMPLE_SPACING)
	var off := _pass_offset(at)
	var f: Vector3 = fr[1]
	var l: Vector3 = fr[2]
	var h := (f + l * (_pass_offset(at + 0.2) - off) / 0.2).normalized()
	var p := (fr[0] as Vector3) + l * (lane_offset + off)
	return _hits(Transform3D(Basis.looking_at(h, Vector3.UP), p + Vector3.UP * 1.1), Vector3(half_width * 2.0 + spare, 1.0, body_half * 2.0), true).is_empty()


func _pass_blocked() -> bool:
	return not (_pose_free(1.0, 0.0) and _pose_free(3.0, 0.0))


## Another vehicle coming the other way within `m` metres.
func _oncoming(m: float) -> bool:
	var f: Vector3 = _frame(progress)[1]
	for n in get_tree().get_nodes_in_group("traffic_car"):
		var c := n as TrafficCar
		if c == self or not c.active or c.route != route or (c.direction == direction and c._turn < 0.0):
			continue
		var d := (c.progress - progress) * float(direction) * Route.SAMPLE_SPACING
		if d > -5.0 and d < m:
			return true
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van != null and van.linear_velocity.dot(f) < -1.0:
		var to := van.global_position - global_position
		return to.dot(f) > 0.0 and to.length() < m
	return false


# --- the three-point turn: right lock forward, left lock back, right lock away

func _shape_turn() -> void:
	var big := body_half > 2.6
	_turn_r = 5.5 if big else 4.5
	var a := deg_to_rad(65.0 if big else 75.0)
	# the angle after reversing that brings it out exactly in the other lane
	var h := acos(clampf(LANE_OFFSET / _turn_r - 1.0 + cos(a), -1.0, 1.0))
	_legs = [Vector3(_turn_r * a, 0.0, 1.0), Vector3(_turn_r * (h - a), a, -1.0), Vector3(_turn_r * (PI - h), h, 1.0)]
	_turn_len = _turn_r * PI


func _rear() -> float:
	return body_half * 0.6


## The car's middle and heading `at` metres into the turn that starts at frame `fr`.
func _turn_pose(fr: Array, at: float) -> Array:
	var f: Vector3 = fr[1]
	var l: Vector3 = fr[2]
	var x := LANE_OFFSET             # the rear axle, to the left of the middle
	var z := -_rear()
	var ang := 0.0
	for leg in _legs:
		var part := clampf(at, 0.0, leg.x)
		at -= part
		ang = leg.y + part / _turn_r
		x -= leg.z * _turn_r * (cos(leg.y) - cos(ang))
		z += leg.z * _turn_r * (sin(ang) - sin(leg.y))
		if at <= 0.0:
			break
	var h := f * cos(ang) - l * sin(ang)
	return [(fr[0] as Vector3) + l * x + f * z + h * _rear(), h]


func _turn_free(fr: Array, at: float, still_only: bool) -> bool:
	var pose := _turn_pose(fr, at)
	for n in _hits(Transform3D(Basis.looking_at(pose[1], Vector3.UP), (pose[0] as Vector3) + Vector3.UP * 1.1),
			Vector3(half_width * 2.0 + 0.3, 1.0, body_half * 2.0 + 0.3), still_only):
		if (n is Camper or n is TrafficCar or n is PlayerRig) != still_only:
			return false
	return true


## The last spot before the end of the patrol with room to turn.
func _find_turn(end: float) -> float:
	_shape_turn()
	for k in 14:
		var at := end - float(direction * k)
		if (at - progress) * float(direction) < 1.0:
			break
		var ok := true
		for j in 9:
			ok = ok and _turn_free(_frame(at), _turn_len * float(j) / 8.0, true)
		if ok:
			return at
	return end


func _start_turn() -> void:
	_shape_turn()
	var fr := _frame(progress)
	_origin = fr[0]
	_tf = fr[1]
	_tl = fr[2]
	_turn = 0.0
	_turn_s = 0.0
	_dodge = 0.0
	_slope = 0.0
	_pause = 1.2


func _drive_turn(delta: float) -> void:
	slowing = false
	waiting = false
	if _pause > 0.0:
		_pause -= delta
		speed = 0.0
		return
	var fr := [_origin, _tf, _tl]
	var leg_end := 0.0
	var leg_start := 0.0
	for leg in _legs:
		leg_start = leg_end
		leg_end += leg.x
		if _turn_s < leg_end - 0.001:
			break
	# nobody in the way: the whole sweep before setting off, then what comes next
	var reach := _turn_len if _turn_s < 0.01 else minf(_turn_s + 3.0, _turn_len)
	var at := _turn_s + 0.4
	while at <= reach + 0.4 and not waiting:
		waiting = not _turn_free(fr, minf(at, reach), false)
		at += 1.3
	var top := TURN_SPEED
	if leg_end < _turn_len - 0.01:
		top = minf(top, sqrt(2.0 * 2.0 * maxf(leg_end - _turn_s, 0.0)) + 0.1)
	speed = move_toward(speed, 0.0 if waiting else top, (8.0 if waiting else 1.8 if top > speed else 5.0) * delta)
	_turn_s += speed * delta
	if _turn_s >= leg_end:
		_turn_s = leg_end
		if leg_end < _turn_len - 0.01:
			_pause = 0.5
			speed = 0.0
	_turn = clampf(_turn_s / _turn_len, 0.0, 1.0)
	if _turn >= 1.0:
		# drives on from exactly where it is, in the other lane
		var p: Vector3 = _turn_pose(fr, _turn_len)[0]
		progress = clampf(progress + (p - _origin).dot(_tf) * float(direction) / Route.SAMPLE_SPACING, float(first), float(last))
		_turn = -1.0
		_turn_at = -1.0
		direction = -direction
		var now := _frame(progress)
		_dodge = (p - (now[0] as Vector3)).dot(now[2]) - lane_offset


func _show_brakes(on: bool) -> void:
	if _brake_mat == null:
		_brake_mat = ToonMat.make(Color(1.0, 0.1, 0.08), 0.0, 0.4, Color(1.0, 0.06, 0.04))
	for m in _tails:
		m.material_overlay = _brake_mat if on else null
	var steer := 0.0
	if _turn >= 0.0:
		steer = -0.5
		if _turn_s >= _legs[0].x - 0.001 and _turn_s < _legs[0].x + _legs[1].x - 0.001:
			steer = 0.5
	else:
		steer = clampf(_slope * 0.6, -0.5, 0.5)
	for k in _wheels.size():
		var was := _wheels[k].get_meta("steer", 0.0) as float
		var yaw := lerpf(was, steer, 0.08)
		_wheels[k].set_meta("steer", yaw)
		_wheels[k].basis = Basis(Vector3.UP, yaw) * _wheel_basis[k]


func _anyone_within(r: float) -> bool:
	for n in get_tree().get_nodes_in_group("player"):
		if (n as Node3D).global_position.distance_to(global_position) < r:
			return true
	var van := get_tree().get_first_node_in_group("camper") as Node3D
	return van != null and van.global_position.distance_to(global_position) < r


func _probe_pose(length: float) -> Transform3D:
	return Transform3D(Basis.looking_at(_heading, Vector3.UP),
		global_position + Vector3.UP * 0.95 + _heading * (body_half + length * 0.5))


## The van, another car or a person in a lane-wide box over the next `length` metres.
func _blocked(length: float) -> bool:
	return not _hits(_probe_pose(length), Vector3(_probe_width(), 1.1, length), false).is_empty()


## What is in a box: vehicles and people, and with `solid` anything that
## stands there too (never the ground itself).
func _hits(at: Transform3D, size: Vector3, solid: bool) -> Array[Node3D]:
	var out: Array[Node3D] = []
	if not _probes.has(size):
		var sh := BoxShape3D.new()
		sh.size = size
		_probes[size] = sh
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _probes[size]
	q.collision_mask = 1 | 2 | 8
	q.exclude = [get_rid()]
	q.transform = at
	for hit in get_world_3d().direct_space_state.intersect_shape(q, 16):
		var body := hit["collider"] as Node3D
		if body == null:
			continue
		if body is Camper or body is TrafficCar or body is PlayerRig:
			out.append(body)
		elif solid:
			var kind := PhysicsServer3D.shape_get_type(PhysicsServer3D.body_get_shape(hit["rid"], int(hit["shape"])))
			if kind != PhysicsServer3D.SHAPE_HEIGHTMAP and kind != PhysicsServer3D.SHAPE_CONCAVE_POLYGON:
				out.append(body)
	return out


## The road at a sample: its middle, the way this car goes, and its left.
func _frame(at: float) -> Array:
	var i := clampi(int(at), first, last - 1)
	var t := clampf(at - float(i), 0.0, 1.0)
	var f := route.forward(i).lerp(route.forward(i + 1), t) * float(direction)
	f.y = 0.0
	f = f.normalized()
	return [route.point(i).lerp(route.point(i + 1), t), f, Vector3(f.z, 0.0, -f.x)]


## Height of what a tyre stands on: the road, or the ground beside it.
func _surface(p: Vector3, fr: Array) -> float:
	var d := p - (fr[0] as Vector3)
	var at := progress + d.dot(fr[1]) * float(direction) / Route.SAMPLE_SPACING
	var i := clampi(floori(at), 0, route.point_count() - 2)
	var y := lerpf(route.point(i).y, route.point(i + 1).y, clampf(at - float(i), 0.0, 1.0)) + 0.05
	var out := absf(d.dot(fr[2])) - (Landscape.GRAVEL_HALF if route.surface == "gravel" else Landscape.ROAD_HALF)
	return y if out <= 0.0 else lerpf(y, Landscape.ground(p.x, p.z), clampf(out / 0.8, 0.0, 1.0))


func _position_on_road() -> void:
	if route == null:
		return
	var fr := _frame(progress)
	var p: Vector3 = fr[0]
	if _turn >= 0.0:
		var pose := _turn_pose([_origin, _tf, _tl], _turn_s)
		p = pose[0]
		_heading = pose[1]
	else:
		var l: Vector3 = fr[2]
		p += l * (lane_offset + _dodge)
		_heading = ((fr[1] as Vector3) + l * _slope).normalized()
	# stand on the four tyres
	var side := Vector3(-_heading.z, 0.0, _heading.x) * (half_width - 0.08)
	var axle := _heading * body_half * 0.6
	var fl := _surface(p + axle - side, fr)
	var fr_y := _surface(p + axle + side, fr)
	var bl := _surface(p - axle - side, fr)
	var br := _surface(p - axle + side, fr)
	p.y = (fl + fr_y + bl + br) * 0.25
	var nose := axle * 2.0 + Vector3.UP * (fl + fr_y - bl - br) * 0.5
	var across := side * 2.0 + Vector3.UP * (fr_y + br - fl - bl) * 0.5
	global_transform = Transform3D(Basis.looking_at(nose.normalized(), across.cross(nose).normalized()), p)
