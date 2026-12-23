class_name TrafficCar
extends AnimatableBody3D

## Ordinary traffic (placed from the table in `LevelLayout.TRAFFIC` by
## `Traffic`). Cars follow one road's sampled centreline, keep left, slow
## down behind anything in their lane, stop for it when it is close (the van,
## another car, a person on foot) and U-turn across the road at the ends of
## their patrol. Far from everyone they sleep.

const CRUISE := 9.0             ## m/s, about 32 km/h
const TURN_SPEED := 3.5         ## m/s round the U-turn
## Lane centre from the road's centre line (the road is 8 m wide). Close to the
## verge, so a 2.24 m van driven down the middle still passes with room to spare.
const LANE_OFFSET := 2.4
const LOOK_AHEAD := 13.0        ## m; anything this close ahead in the lane: stop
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
var _turn := -1.0              ## 0..1 through a U-turn at a patrol end, else -1
var _heading := Vector3.FORWARD
var _probes := {}              ## look-ahead length -> BoxShape3D
var _asleep := false
var body_half := 2.0           ## m from its middle to its nose, where the look-ahead starts
var _sleep_t := 0.0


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
	_build()
	_position_on_road()


## The body and its collision. A lorry builds its own.
func _build() -> void:
	var size := build_body(self, KINDS[look % KINDS.size()], PAINT[(look * 5 + 1) % PAINT.size()])
	body_half = size.z * 0.5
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


func _physics_process(delta: float) -> void:
	if route == null:
		return
	_sleep_t -= delta
	if _sleep_t <= 0.0:
		_sleep_t = 0.5
		_asleep = not _anyone_within(SLEEP_BEYOND)
	if _asleep:
		return
	waiting = _blocked(LOOK_AHEAD)
	slowing = not waiting and _blocked(SLOW_AHEAD)
	var cruise := TURN_SPEED if _turn >= 0.0 else CRUISE * (0.5 if slowing else 1.0)
	var target := 0.0 if waiting else cruise
	speed = move_toward(speed, target, (12.0 if waiting else 2.0 if target > speed else 5.0) * delta)
	if _turn >= 0.0:
		_turn += speed * delta / (PI * LANE_OFFSET)
		if _turn >= 1.0:
			_turn = -1.0
			direction = -direction
	else:
		progress += float(direction) * speed * delta / Route.SAMPLE_SPACING
		if progress >= float(last) or progress <= float(first):
			progress = clampf(progress, float(first), float(last))
			_turn = 0.0
	_position_on_road()


func _anyone_within(r: float) -> bool:
	for n in get_tree().get_nodes_in_group("player"):
		if (n as Node3D).global_position.distance_to(global_position) < r:
			return true
	var van := get_tree().get_first_node_in_group("camper") as Node3D
	return van != null and van.global_position.distance_to(global_position) < r


## Anything solid in a lane-wide box over the next `length` metres.
func _blocked(length: float) -> bool:
	if not _probes.has(length):
		var sh := BoxShape3D.new()
		sh.size = Vector3(_probe_width(), 1.1, length)
		_probes[length] = sh
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _probes[length]
	q.collision_mask = 1 | 2 | 8
	q.exclude = [get_rid()]
	q.transform = Transform3D(Basis.looking_at(_heading, Vector3.UP),
		global_position + Vector3.UP * 0.95 + _heading * (body_half + length * 0.5))
	for hit in get_world_3d().direct_space_state.intersect_shape(q, 16):
		var body: Object = hit["collider"]
		if body is Camper or body is TrafficCar or body is PlayerRig:
			return true
	return false


func _position_on_road() -> void:
	if route == null:
		return
	var i := clampi(int(progress), first, last - 1)
	var t := clampf(progress - float(i), 0.0, 1.0)
	var p := route.point(i).lerp(route.point(i + 1), t)
	var f := route.forward(i).lerp(route.forward(i + 1), t).normalized() * float(direction)
	var left := -route.right(i).lerp(route.right(i + 1), t).normalized() * float(direction)
	f.y = 0.0
	left.y = 0.0
	f = f.normalized()
	left = left.normalized()
	if _turn >= 0.0:
		# half a circle about the centreline, from this lane into the other
		var a := _turn * PI
		p += left * LANE_OFFSET * cos(a) + f * LANE_OFFSET * sin(a)
		_heading = (f * cos(a) - left * sin(a)).normalized()
	else:
		p += left * lane_offset
		_heading = f
		# pulled off onto the verge: sit on the ground there, not the road
		if lane_offset > Landscape.ROAD_HALF:
			var g := Landscape.ground(p.x, p.z)
			p.y = lerpf(p.y, g, clampf((lane_offset - Landscape.ROAD_HALF) / 1.5, 0.0, 1.0))
	global_transform = Transform3D(Basis.looking_at(_heading, Vector3.UP), p + Vector3.UP * 0.03)
