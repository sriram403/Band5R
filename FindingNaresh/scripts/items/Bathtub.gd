class_name Bathtub
extends Sledge

## The old enamel bathtub from behind the hut: rides like the sledge but worse. A bathroom brush over the side steers it,
## slowly; what it hits does not throw you out, it sends it spinning; it bounces when it lands. The one in the back sits
## the other way round and sees who is being overtaken.

const THROWS := 10.0                 ## m/s lost at once: only that empties it
const SPIN_S := 1.5

var spins := 0
var bounces := 0
var _brush: Node3D
var _spin_t := 0.0
var _brush_at := 0.0


func _ready() -> void:
	super()
	name = "Bathtub"
	(get_child(0) as CollisionShape3D).shape = _tub_hull()
	foot = Vector2(0.36, 0.80)
	empty_kg = 40.0
	_weigh()
	set_meta("prompt", "Get in")


func _tub_hull() -> ConvexPolygonShape3D:
	var hull := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for k in 12:
		var a := TAU * k / 12.0
		pts.append(Vector3(cos(a) * 0.30, 0.13, sin(a) * 0.74))
		pts.append(Vector3(cos(a) * 0.50, 0.66, sin(a) * 1.04))
	hull.points = pts
	return hull


func _prompt(p: PlayerRig) -> String:
	return super(p).replace("Sit on it", "Get in").replace("A / D heels, S both", "A / D brush, S brakes").replace("stick: heels", "stick: brush")


## Rings round an oval: [half width, half length, y] each.
static func _rings(profile: Array) -> ArrayMesh:
	const N := 24
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r: Vector3 in profile:
		for k in N + 1:
			var a := TAU * k / N
			st.add_vertex(Vector3(cos(a) * r.x, r.z, sin(a) * r.y))
	for j in profile.size() - 1:
		for k in N:
			var p := j * (N + 1) + k
			for v: int in [p, p + N + 1, p + 1, p + 1, p + N + 1, p + N + 2]:
				st.add_index(v)
	st.generate_normals()
	return st.commit()


func _build() -> void:
	super()
	# the sledge's own tin goes, its seats, boots, rope, tracks and sounds stay
	for c in _look.get_children():
		if not c in _seat and c != _slot:
			_look.remove_child(c)
			c.queue_free()
	var white := (ToonMat.make(Color(0.94, 0.94, 0.95), 0.0, 0.35) as StandardMaterial3D).duplicate() as StandardMaterial3D
	white.cull_mode = BaseMaterial3D.CULL_DISABLED
	var red := ToonMat.make(Color(0.80, 0.07, 0.06), 0.006)
	var steel := ToonMat.make(Color(0.45, 0.46, 0.49), 0.006, 0.4)
	var tin := Node3D.new()
	tin.name = "Tub"
	_look.add_child(tin)
	tin.add_child(Build.node(_rings([Vector3(0.02, 0.05, 0.14), Vector3(0.28, 0.72, 0.14), Vector3(0.40, 0.90, 0.30), Vector3(0.47, 1.0, 0.62), Vector3(0.53, 1.07, 0.66),
		Vector3(0.52, 1.06, 0.69), Vector3(0.45, 0.99, 0.66), Vector3(0.38, 0.88, 0.30), Vector3(0.26, 0.70, 0.19), Vector3(0.02, 0.05, 0.19)]), white, Transform3D.IDENTITY, "Enamel"))
	for x: float in [-0.25, 0.25]:
		for z: float in [-0.55, 0.55]:
			tin.add_child(Build.sphere(0.11, steel, Vector3(x, 0.10, z), Vector3(0.9, 1.0, 1.3), "Claw"))
	tin.add_child(Build.cyl(0.025, 0.24, steel, Vector3(0, 0.78, 1.02), Vector3.ZERO, 8, "Tap"))
	tin.add_child(Build.cyl(0.022, 0.18, steel, Vector3(0, 0.89, 0.95), Vector3(80, 0, 0), 8, "Spout"))
	for x: float in [-0.10, 0.10]:
		tin.add_child(Build.sphere(0.04, steel, Vector3(x, 0.74, 1.03), Vector3.ONE, "Knob"))
	_seat[0].position = Vector3(0, 0.30, -0.06)
	_seat[1].position = Vector3(0, 0.30, 0.40)
	_seat[1].rotation.y = PI
	_brush = Node3D.new()
	_brush.name = "Brush"
	_brush.position = Vector3(0, 0.74, -0.42)
	_look.add_child(_brush)
	_brush.add_child(Build.cyl(0.022, 0.95, red, Vector3(0, -0.30, 0), Vector3.ZERO, 8, "Handle"))
	_brush.add_child(Build.sphere(0.10, red, Vector3(0, -0.80, 0), Vector3(1, 1.1, 1), "Bristles"))


func _weigh() -> void:
	super()
	turn_quick = 4.2
	grip = 0.62


func _steer(delta: float) -> void:
	_in[1] = (_in[1] as Vector2) * Vector2(-1, 1)      # he sits the other way round
	super(delta)
	steer *= 0.78
	_spin_t -= delta
	grip = 0.10 if _spin_t > 0.0 else 0.62
	if _spin_t > 0.0:
		steer = 0.0


func _crash(lost: float, was: Vector3) -> void:
	if _t < 1.0:
		return
	if was.y < -4.0 and _on_the_run():
		# it came down hard out of the air: that is a bounce, it keeps its way
		linear_velocity = Vector3(was.x * 0.92, 2.2, was.z * 0.92)
		angular_velocity = Vector3.UP * angular_velocity.y * 0.3      # and flat: the knock in front tipped it right over
		_was = linear_velocity
		_late.clear()
		bounces += 1
		Sfx.play3d("bell", global_position, 0.0, 0.1, 0.4)
		_puff(global_position, 1.2)
		return
	var heap := false
	for b: SnowBank in get_tree().get_nodes_in_group("snow_bank"):
		heap = heap or b.global_position.distance_to(global_position) < 3.2
	if heap or (lost > THROWS and _roof_cd <= 0.0):      # on the van's roof and off it again he stays in
		super(lost, was)
		return
	if _spin_t > SPIN_S - 0.5:
		return
	spins += 1
	_spin_t = SPIN_S
	Sfx.play3d("bell", global_position, 2.0, 0.1, 0.45)
	Sfx.play3d("hit_metal_heavy", global_position, clampf(-6.0 + lost, -6.0, 4.0))
	_puff(global_position + Vector3.UP * 0.4, 1.2)
	var flat := Vector3(was.x, 0, was.z)
	linear_velocity += -flat.normalized() * lost * 0.25 + Vector3.UP * 1.6
	angular_velocity = Vector3.UP * (1.0 if randf() < 0.5 else -1.0) * clampf(4.0 + lost * 0.5, 4.5, 8.0)
	_was = linear_velocity
	_late.clear()


## On the slide's snow with no car near: there is nothing to run into but the slope itself, however hard it takes it.
func _on_the_run() -> bool:
	var at := global_position
	if absf(at.x - LongSlide.middle_x(at.z)) > 5.0 or at.y > LongSlide.ground(at.x, at.z) + 1.2:
		return false
	for c: Node3D in get_tree().get_nodes_in_group("traffic_car") + get_tree().get_nodes_in_group("camper"):
		if c.is_visible_in_tree() and c.global_position.distance_to(at) < 5.0:
			return false
	return true


func _touched_down(hard: float) -> void:
	bounces += 1
	linear_velocity += normal * minf(hard * 0.55, 3.6)
	_was = linear_velocity
	Sfx.play3d("bell", global_position, -4.0, 0.1, 0.4)


func _process(delta: float) -> void:
	super(delta)
	var want := clampf(float(_heel[0].y) - float(_heel[0].x) - float(_heel[1].x) + float(_heel[1].y), -1.0, 1.0)
	_brush_at = lerpf(_brush_at, want, 1.0 - exp(-9.0 * delta))
	# flat across the front rim when it rests, over the side when it steers
	_brush.position.x = 0.50 * (_brush_at if absf(_brush_at) > 0.15 else 0.9)
	_brush.rotation = Vector3(-0.35, 0, (0.95 if _brush.position.x > 0.0 else -0.95) * (1.55 - absf(_brush_at)))
	_brush.visible = true
