class_name SnowBank
extends StaticBody3D

## Snow somebody heaped up with the shovel: a ramp, or a bank at the run's edge. It rises gently from the side you
## stood on and drops off behind. The sledge really rides on it; a square hit bursts it (Sledge._crash).

const TOP := 0.85                    ## m
const HALF := Vector2(1.15, 1.5)     ## half its width and length
const MOST := 26
var tall := 0.0
var _shown := -1.0
var _yaw := 0.0
var _mesh: MeshInstance3D
var _shape: CollisionShape3D


## Snow on top of what lies here already, or a new heap.
static func heap(into: Node, at: Vector3, yaw: float, more: float) -> SnowBank:
	var best: SnowBank = null
	for b: SnowBank in into.get_tree().get_nodes_in_group("snow_bank"):
		if Vector2(b.global_position.x - at.x, b.global_position.z - at.z).length() < 1.1:
			best = b
	if best == null:
		var all := into.get_tree().get_nodes_in_group("snow_bank")
		if all.size() >= MOST:
			all[0].free()
		best = SnowBank.new()
		best.name = "SnowBank"
		best._yaw = yaw
		into.add_child(best, true)
		best.global_position = Vector3(at.x, Landscape.ground(at.x, at.z), at.z)
	best.tall = minf(TOP, best.tall + more)
	best._raise()
	return best


func _init() -> void:
	add_to_group("snow_bank")
	collision_layer = 1
	collision_mask = 0
	_mesh = MeshInstance3D.new()
	_mesh.material_override = ToonMat.make(Color(0.56, 0.57, 0.59), 0.0, 1.0)
	add_child(_mesh)
	_shape = CollisionShape3D.new()
	add_child(_shape)


func _raise() -> void:
	if tall - _shown < 0.05 and tall < TOP or tall == _shown:
		return
	_shown = tall
	const N := 10
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := PackedVector3Array()
	var turn := Basis(Vector3.UP, _yaw)
	for j in N + 1:
		for i in N + 1:
			var u := i * 2.0 / N - 1.0
			var t := float(j) / N                 # 0 where you stood .. 1 the far side
			var rise := smoothstep(0.0, 0.72, t) * (1.0 - smoothstep(0.84, 1.0, t))
			var round_ := 1.0 - smoothstep(0.35, 1.0, absf(u))
			var p := turn * Vector3(u * HALF.x, 0, (0.5 - t) * 2.0 * HALF.y)
			var w := global_position + p
			p.y = Landscape.ground(w.x, w.z) - global_position.y - 0.05 + (tall + 0.05) * rise * round_
			pts.append(p)
			st.add_vertex(p)
	for j in N:
		for i in N:
			var a := j * (N + 1) + i
			for v: int in [a, a + N + 1, a + 1, a + 1, a + N + 1, a + N + 2]:
				st.add_index(v)
	st.generate_normals()
	_mesh.mesh = st.commit()
	var c := ConvexPolygonShape3D.new()
	c.points = pts
	_shape.shape = c


## Straight into its steep side: no ramp from there.
func square_to(from: Vector3, v: Vector3) -> bool:
	var d := global_position - from
	d.y = 0.0
	return tall > 0.35 and v.length() > 3.5 and d.length() < 2.4 and d.dot(v) > 0.0 \
		and v.normalized().dot(Basis(Vector3.UP, _yaw) * Vector3.FORWARD) < -0.6 and d.cross(v.normalized()).length() < 0.9


func burst(fx: Callable) -> void:
	fx.call(global_position + Vector3.UP * tall * 0.6, 2.2)
	Sfx.play3d("splat", global_position, -2.0)
	queue_free()
