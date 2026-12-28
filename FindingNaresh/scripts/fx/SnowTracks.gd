class_name SnowTracks
extends MultiMeshInstance3D

## The lines something leaves in the snow: pieces between one point and the next, the oldest go first.
## `mark(line, at, normal)` each tick for every line; Vector3.INF lifts it off the snow.

const PIECE := 0.45
var width := 0.10
var _last := {}
var _next := 0


static func make(pieces: int, w: float, tint: Color) -> SnowTracks:
	var t := SnowTracks.new()
	t.name = "SnowTracks"
	t.width = w
	t.top_level = true
	t.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE
	quad.material = ToonMat.flat(tint)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = pieces
	for i in pieces:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	t.multimesh = mm
	t.custom_aabb = AABB(Vector3(-400, -100, -400), Vector3(800, 300, 800))
	return t


func mark(line: int, at: Vector3, normal: Vector3, wide := 1.0) -> void:
	if at == Vector3.INF:
		_last.erase(line)
		return
	if not _last.has(line):
		_last[line] = at
		return
	var from: Vector3 = _last[line]
	var d := at - from
	if d.length() < PIECE:
		return
	_last[line] = at
	if d.length() > 2.5:
		return
	var z := d.normalized()
	var x := normal.cross(z).normalized()
	var b := Basis(x * width * wide, z.cross(x), d * 1.06)
	multimesh.set_instance_transform(_next, Transform3D(b, (at + from) * 0.5 + normal * 0.025))
	_next = (_next + 1) % multimesh.instance_count


func clear() -> void:
	_last.clear()
	for i in multimesh.instance_count:
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
