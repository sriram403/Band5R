class_name DriverHeads
extends Node

## The people at the wheel of the traffic: seen through the glass, some look at the players.
## The cars are solid inside, their windows only laid on. So the glass marks its pixels (stencil) and the driver is
## drawn on those pixels only, brought forward to the glass: a window without cutting one. One mesh, one draw a car.

const NEAR := 80.0                ## m from a player: beyond it nobody is drawn
const LOOK_M := 25.0              ## m, how far off a driver minds somebody on foot
const COATS := [Color(0.40, 0.41, 0.44), Color(0.88, 0.88, 0.89), Color(0.13, 0.13, 0.15), Color(0.66, 0.67, 0.70)]
## kind -> [neck in the car, corner and corner of the cabin the glass lies on]
const SEATS := {
	"hatch": [Vector3(-0.36, 1.03, 0.02), Vector3(-0.81, 0.0, -0.70), Vector3(0.81, 1.50, 1.90)],
	"estate": [Vector3(-0.36, 1.03, -0.33), Vector3(-0.81, 0.0, -1.05), Vector3(0.81, 1.50, 2.25)],
	"pickup": [Vector3(-0.36, 1.03, -0.33), Vector3(-0.81, 0.0, -1.05), Vector3(0.81, 1.50, 0.58)],
	"van": [Vector3(-0.45, 1.50, -0.80), Vector3(-0.97, 0.0, -1.80), Vector3(0.97, 2.26, 2.47)],
	"truck": [Vector3(-0.52, 1.78, -2.25), Vector3(-1.08, 0.0, -3.12), Vector3(1.08, 2.68, -1.38)],
	"tanker": [Vector3(-0.52, 1.78, -2.25), Vector3(-1.08, 0.0, -3.12), Vector3(1.08, 2.68, -1.38)],
	"tractor": [Vector3(0.0, 1.55, -0.85), Vector3(-0.54, 0.0, -1.44), Vector3(0.54, 2.06, -0.46)],
}
const CODE := "
shader_type spatial;
render_mode depth_draw_always, skip_vertex_transform, unshaded;
stencil_mode read, compare_equal, 5;
instance uniform vec3 coat : source_color = vec3(0.4);
instance uniform vec2 turn = vec2(0.0);
instance uniform vec3 lo = vec3(-1.0);
instance uniform vec3 hi = vec3(1.0);
varying vec3 tint;
void vertex() {
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	if (UV.x > 0.5) {
		float a = cos(turn.x), b = sin(turn.x), c = cos(turn.y), d = sin(turn.y);
		mat3 r = mat3(vec3(a, 0.0, -b), vec3(0.0, 1.0, 0.0), vec3(b, 0.0, a)) * mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c, d), vec3(0.0, -d, c));
		v = r * v;
		n = r * n;
	}
	tint = UV.y > 0.5 ? coat : COLOR.rgb;
	// forward along the line of sight to where it enters the cabin: the same picture, in front of the glass
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec3 way = v - eye + vec3(0.00001);
	vec3 t = min((lo - eye) / way, (hi - eye) / way);
	float at = clamp(max(max(t.x, t.y), t.z), 0.0, 1.0);
	at = max(0.02, mix(at, 1.0, 0.05) - 0.12 / length(way));
	VERTEX = (MODELVIEW_MATRIX * vec4(eye + way * at, 1.0)).xyz;
	NORMAL = normalize(MODELVIEW_NORMAL_MATRIX * n);
}
void fragment() {
	ALBEDO = tint * (0.45 + 0.2 * max(NORMAL.y, 0.0));      // behind glass, so dim
	ALPHA = 1.0;                     // reading the stencil needs the alpha queue: without it they were black
}
"

static var _meshes: Array[ArrayMesh] = []

var shown := {}                   ## TrafficCar -> its driver (MeshInstance3D)
var watching := {}                ## TrafficCar -> the point it looks at now
var _free: Array[MeshInstance3D] = []
var _turns := {}                  ## TrafficCar -> Vector2(yaw, pitch)
var _scan_t := 0.0
var _t := 0.0


func _ready() -> void:
	# the traffic's own glass (TrafficCar.build_body): one shared material
	var glass := ToonMat.make(Color(0.20, 0.24, 0.29), 0.0, 0.3)
	glass.stencil_mode = BaseMaterial3D.STENCIL_MODE_CUSTOM
	glass.stencil_flags = BaseMaterial3D.STENCIL_FLAG_WRITE
	glass.stencil_compare = BaseMaterial3D.STENCIL_COMPARE_ALWAYS
	glass.stencil_reference = 5
	if _meshes.is_empty():
		var sh := Shader.new()
		sh.code = CODE
		var mat := ShaderMaterial.new()
		mat.shader = sh
		for cap in [true, false]:
			_meshes.append(_person(cap, mat))


func _physics_process(delta: float) -> void:
	_t += delta
	_scan_t -= delta
	if _scan_t <= 0.0:
		_scan_t = 0.2
		_scan()
	for c in shown:
		if not is_instance_valid(c):
			continue
		var want := Vector2.ZERO
		if watching.has(c):
			want = _angles(c, watching[c])
		if CarBubble.talks(c):             # he nods along as he speaks
			want.y += sin(_t * 17.0) * 0.10
		var now: Vector2 = _turns[c]
		if now.distance_to(want) > 0.002:
			now = now.lerp(want, minf(1.0, 5.0 * delta))
			_turns[c] = now
			(shown[c] as MeshInstance3D).set_instance_shader_parameter("turn", now)


## How far this driver's head is turned (tests).
func turned(c: TrafficCar) -> Vector2:
	return _turns.get(c, Vector2.ZERO)


## About half of them mind the people beside the road; it stays the same driver.
static func curious(c: TrafficCar) -> bool:
	return hash(String(c.name)) % 2 == 0


func _angles(c: TrafficCar, at: Vector3) -> Vector2:
	var d := c.to_local(at) - (SEATS[c._kind()][0] as Vector3) - Vector3(0, 0.17, 0)
	return Vector2(clampf(atan2(-d.x, -d.z), -1.5, 1.5), clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.35, 0.45))


func _scan() -> void:
	var people := get_tree().get_nodes_in_group("player")
	var keep := {}
	for c in TrafficCar._all:
		if not c.active or not c.is_visible_in_tree() or c is Lorry or not SEATS.has(c._kind()):
			continue
		if c is JunctionJam.Car and (c as JunctionJam.Car).knot:      # leans out of his window (JamDriver)
			continue
		if c.scold != null and c.scold.person != null:
			continue
		if c.nails != null and c.nails.person != null:      # he got out
			continue
		if people.any(func(p: Node) -> bool: return (p as Node3D).global_position.distance_to(c.global_position) < NEAR):
			keep[c] = true
	for c in shown.keys():
		if not is_instance_valid(c):
			shown.erase(c)
			_turns.erase(c)
			watching.erase(c)
		elif not keep.has(c):
			var m: MeshInstance3D = shown[c]
			c.remove_child(m)
			_free.append(m)
			shown.erase(c)
			_turns.erase(c)
			watching.erase(c)
	for c: TrafficCar in keep:
		if not shown.has(c):
			_seat(c)
		var at := _sees(c, people)
		if at.is_finite():
			watching[c] = at
		else:
			watching.erase(c)


func _seat(c: TrafficCar) -> void:
	var m: MeshInstance3D = _free.pop_back() if not _free.is_empty() else MeshInstance3D.new()
	var s: Array = SEATS[c._kind()]
	var h := absi(hash(String(c.name)))
	m.name = "Driver"
	m.mesh = _meshes[h / 2 % 2]
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = s[0]
	m.set_instance_shader_parameter("coat", COATS[h / 4 % COATS.size()])
	m.set_instance_shader_parameter("lo", s[1] - s[0])
	m.set_instance_shader_parameter("hi", s[2] - s[0])
	m.set_instance_shader_parameter("turn", Vector2.ZERO)
	c.add_child(m)
	m.reset_physics_interpolation()
	shown[c] = m
	_turns[c] = Vector2.ZERO


## Who this driver looks at, INF: the road.
func _sees(c: TrafficCar, people: Array) -> Vector3:
	var best := Vector3.INF
	var near := LOOK_M
	for n in people:
		var p := n as PlayerRig
		if p == null or p.seat != null:
			continue
		var eye := p.head.global_position
		var d := eye.distance_to(c.global_position)
		if c.speed < 0.5 and d < 16.0 and _waves(p, c):
			return eye                    # whoever waves at a standing car is looked at, by every driver
		if d < near and _in_view(c, eye):
			near = d
			best = eye
	if CarBubble.read(c) != "" and best.is_finite():
		return best                        # he speaks to you
	if not curious(c):
		return Vector3.INF
	if best.is_finite():
		# on the move he looks back at the road now and then
		return best if c.speed < 0.5 or fmod(_t + float(c.look) * 1.7, 6.0) < 4.2 else Vector3.INF
	var van := get_tree().get_first_node_in_group("camper") as Node3D
	if van != null:
		var at := van.global_position + Vector3.UP * 1.6
		if at.distance_to(c.global_position) < 20.0 and _in_view(c, at):
			return at
	return Vector3.INF


func _in_view(c: TrafficCar, at: Vector3) -> bool:
	var d := c.to_local(at)
	return absf(atan2(-d.x, -d.z)) < 1.9


func _waves(p: PlayerRig, c: TrafficCar) -> bool:
	var jam: JunctionJam = (get_parent() as Traffic).jam
	if jam == null or not jam._hands.has(p):
		return false
	var h: Dictionary = jam._hands[p]
	if h["car"] != c and float(h["wave"]) <= 0.0:
		return false
	var to := (c.global_position - p.head.global_position) * Vector3(1, 0, 1)
	var see := -p.head.global_basis.z * Vector3(1, 0, 1)
	return h["car"] == c or to.normalized().dot(see.normalized()) > 0.8


# --- the figure: the neck is its origin. UV.x 1: turns with the head, UV.y 1: the coat's colour

static func _person(cap: bool, mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var skin := Color(0.80, 0.63, 0.50) if cap else Color(0.62, 0.44, 0.33)
	var dark := Color(0.07, 0.07, 0.08)
	var head := Vector2(1, 0)
	var coat := Vector2(0, 1)
	_put(st, PlayerBody._ball(0.165), skin, head, Vector3(0, 0.17, 0))
	for s in [-1.0, 1.0]:
		_put(st, PlayerBody._ball(0.036), Color(0.95, 0.95, 0.95), head, Vector3(0.062 * s, 0.19, -0.138))
		_put(st, PlayerBody._ball(0.021), dark, head, Vector3(0.062 * s, 0.19, -0.166))
	_put(st, PlayerBody._cube(Vector3(0.04, 0.05, 0.05)), skin, head, Vector3(0, 0.15, -0.170))
	if cap:
		_put(st, PlayerBody._cyl(0.15, 0.172, 0.09), dark, head, Vector3(0, 0.285, 0))
		_put(st, PlayerBody._cube(Vector3(0.22, 0.02, 0.13)), dark, head, Vector3(0, 0.25, -0.19))
	else:
		_put(st, PlayerBody._ball(0.175), dark, head, Vector3(0, 0.205, 0.035))
	_put(st, PlayerBody._cyl(0.15, 0.23, 0.12), Color.WHITE, coat, Vector3(0, -0.05, 0))
	_put(st, PlayerBody._cyl(0.23, 0.21, 0.45), Color.WHITE, coat, Vector3(0, -0.33, 0))
	for s in [-1.0, 1.0]:
		_put(st, PlayerBody._cube(Vector3(0.11, 0.11, 0.44)), Color.WHITE, coat, Vector3(0.22 * s, -0.20, -0.20), Vector3(0.1, 0.18 * s, 0))
		_put(st, PlayerBody._cube(Vector3(0.08, 0.09, 0.09)), skin, Vector2.ZERO, Vector3(0.17 * s, -0.17, -0.44))
	var wheel := TorusMesh.new()
	wheel.inner_radius = 0.15
	wheel.outer_radius = 0.18
	wheel.rings = 14
	wheel.ring_segments = 5
	_put(st, wheel, dark, Vector2.ZERO, Vector3(0, -0.20, -0.46), Vector3(1.1, 0, 0))
	st.index()
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


static func _put(st: SurfaceTool, mesh: PrimitiveMesh, col: Color, flags: Vector2, at: Vector3, rot := Vector3.ZERO) -> void:
	var a := mesh.get_mesh_arrays()
	var xf := Transform3D(Basis.from_euler(rot), at)
	for i: int in a[Mesh.ARRAY_INDEX]:
		st.set_color(col.srgb_to_linear())
		st.set_uv(flags)
		st.set_normal(xf.basis * (a[Mesh.ARRAY_NORMAL][i] as Vector3))
		st.add_vertex(xf * (a[Mesh.ARRAY_VERTEX][i] as Vector3))


func _exit_tree() -> void:
	for m in _free:
		m.free()
	_free.clear()
