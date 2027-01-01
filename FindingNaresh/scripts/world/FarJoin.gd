class_name FarJoin
extends Node

## Far-off places drawn in a few pieces (2026-12-23). Looking down the first road, a thousand twigs, planks and rails
## of places up to 1.5 km off were each handed to the graphics card on their own, every frame: that was the stutter.
## Here the still, plain pieces are also kept joined, one mesh per 128 m square and material. The square is drawn
## joined from NEAR metres on and piece by piece closer than that (the engine swaps them: visibility parent), so it
## looks the same. The pieces themselves stay: scripts can move, hide or repaint them. A piece that no
## longer is as it was joined is noticed here and taken out of the joined copy.

const CELL := 128.0
const NEAR := 150.0            # from the square's middle: its corner is 90 m off, so nothing nearer than ~60 m is joined
const CHECKS := 100            # pieces looked at per frame
const REBUILDS := 6            # a square changed more often than this stays in pieces

class Square:
	var mesh: MeshInstance3D
	var arrays: Array = []     # worked out, on its way into `mesh`
	var pieces: Array = []     # [MeshInstance3D, Transform3D, material, mesh] as joined
	var rebuilt := 0

var _squares: Array[Square] = []       # in place
var _todo: Array[Square] = []
var _tasks := {}                       # pool task -> the square it joins
var _at := Vector2i.ZERO       # the square and piece the check goes on from
var _px := 860.0               # pixels per metre at 1 m, for what is too small to be seen from NEAR anyway


func setup(world: Node) -> void:
	if Plant.on("far_join_off") or DisplayServer.get_name() == "headless":
		return                     # only how it is drawn: 5 s of a processor in every test that draws nothing (2027-01-01)
	var t0 := Time.get_ticks_msec()
	var sets := {}
	_scan(world, Transform3D.IDENTITY, _handled(world), sets)
	print("[World] far joined: looked through in %d ms" % (Time.get_ticks_msec() - t0))
	var n := 0
	for k in sets:
		var list: Array = sets[k]
		if list.size() < 4:
			continue
		var s := Square.new()
		s.pieces = list
		var first: MeshInstance3D = list[0][0]
		s.mesh = MeshInstance3D.new()
		s.mesh.name = "FarJoined"
		s.mesh.material_override = first.material_override
		s.mesh.cast_shadow = first.cast_shadow
		s.mesh.layers = first.layers
		s.mesh.visibility_range_begin = NEAR
		add_child(s.mesh)
		_todo.append(s)
		n += list.size()
	print("[World] far joined: %d pieces in %d meshes" % [n, _todo.size()])


## The joining runs beside the game, a few squares at once, one put in place a frame: the loading isn't longer for it
## (2 s in one go). A square not joined yet is drawn in pieces.
func _join_more() -> void:
	for t in _tasks.keys():
		if WorkerThreadPool.is_task_completed(t):
			WorkerThreadPool.wait_for_task_completion(t)
			var s: Square = _tasks[t]
			_tasks.erase(t)
			s.mesh.mesh = _mesh_of(s.arrays)
			s.arrays = []
			for p in s.pieces:
				if is_instance_valid(p[0]):
					_tie(p[0], s.mesh)
			_squares.append(s)
			break
	while _tasks.size() < 4 and not _todo.is_empty():
		var s: Square = _todo.pop_back()
		_tasks[WorkerThreadPool.add_task(_work.bind(s), false, "far join")] = s
	if _todo.is_empty() and _tasks.is_empty():
		print("[World] far joined: all in place")


static func _work(s: Square) -> void:
	s.arrays = _join_arrays(s.pieces)


func _exit_tree() -> void:
	for t in _tasks:
		WorkerThreadPool.wait_for_task_completion(t)
	_tasks.clear()


func _tie(g: MeshInstance3D, to: MeshInstance3D) -> void:
	RenderingServer.instance_set_visibility_parent(g.get_instance(), to.get_instance() if to != null else RID())


func count() -> int:
	var n := 0
	for s in _squares:
		n += s.pieces.size()
	return n


func set_on(on: bool) -> void:
	for s in _squares:
		s.mesh.visible = on
		for p in s.pieces:
			if is_instance_valid(p[0]):
				_tie(p[0], s.mesh if on else null)


## The pieces a script holds on to by name: they are there to be moved, hidden or repainted.
func _handled(world: Node) -> Dictionary:
	var out := {}
	for n: Node in world.find_children("*", "", true, false):
		var sc := n.get_script() as Script
		if sc == null:
			continue
		for prop in sc.get_script_property_list():
			if int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
				_note(n.get(prop["name"]), out, 0)
	return out


func _note(v: Variant, out: Dictionary, deep: int) -> void:
	if v is Array and deep < 3 and v.size() < 1000:
		for x in v:
			_note(x, out, deep + 1)
	elif v is Dictionary and deep < 3 and v.size() < 1000:
		for k in v:
			_note(v[k], out, deep + 1)
	elif typeof(v) == TYPE_OBJECT and is_instance_valid(v) and v is Node3D:
		out[v] = true


func _scan(n: Node, xf: Transform3D, handled: Dictionary, sets: Dictionary) -> void:
	for ch in n.get_children():
		var c := ch as Node3D
		if c == null or not c.visible or c.top_level or c is RigidBody3D or c is CharacterBody3D or c is AnimatableBody3D:
			continue
		var at := xf * c.transform
		var g := c as MeshInstance3D
		if g != null and _fits(g, at, handled):
			var o := at * g.mesh.get_aabb().get_center()
			var k := "%d|%d|%d|%d|%d" % [floori(o.x / CELL), floori(o.z / CELL), g.material_override.get_instance_id(), g.cast_shadow, g.layers]
			if not sets.has(k):
				sets[k] = []
			sets[k].append([g, at, g.material_override, g.mesh])
		# a small thing a script holds (a boat, a gate, a boom) moves as one: leave all of it
		if handled.has(c) and g == null and c.find_children("*", "MeshInstance3D", true, false).size() < 60:
			continue
		_scan(c, at, handled, sets)


func _fits(g: MeshInstance3D, at: Transform3D, handled: Dictionary) -> bool:
	if g.mesh == null or g.material_override == null or handled.has(g) or g.get_script() != null \
			or g.visibility_range_end > 0.0 or g.visibility_range_begin > 0.0 or g.mesh.get_surface_count() != 1 \
			or g.transparency > 0.0 or at.basis.determinant() <= 0.0:
		return false
	if not (g.mesh is PrimitiveMesh or g.mesh is ArrayMesh) or (g.mesh is ArrayMesh and (g.mesh as ArrayMesh).get_blend_shape_count() > 0):
		return false
	var s := g.mesh.get_aabb().size * at.basis.get_scale()
	var a := [absf(s.x), absf(s.y), absf(s.z)]
	a.sort()
	# under a pixel from here on (FarDetail drops it), or as wide as the square itself (ground, water, roads)
	if sqrt(float(a[1]) * float(a[2])) * _px < NEAR or float(a[2]) > 60.0:
		return false
	var m := g.material_override as StandardMaterial3D
	if m == null:
		return false
	return m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not m.normal_enabled \
		and m.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED and (not m.uv1_triplanar or m.uv1_world_triplanar) and not m.vertex_color_use_as_albedo


static func _arrays_of(m: Mesh) -> Array:
	# a primitive works its shape out; asking for its surface would read it back from the graphics card
	return (m as PrimitiveMesh).get_mesh_arrays() if m is PrimitiveMesh else m.surface_get_arrays(0)


static func _joined(list: Array) -> ArrayMesh:
	return _mesh_of(_join_arrays(list))


static func _mesh_of(arrays: Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


## Plain sums only: safe on any thread.
static func _join_arrays(list: Array) -> Array:
	var v := PackedVector3Array()
	var nrm := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for n in list.size():
		var at: Transform3D = list[n][1]
		var a := _arrays_of(list[n][3])
		var base := v.size()
		var pv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		v.append_array(at * pv)
		var turn := Transform3D(at.basis.inverse().transposed(), Vector3.ZERO)
		nrm.append_array(turn * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
		if a[Mesh.ARRAY_TEX_UV] != null:
			uv.append_array(a[Mesh.ARRAY_TEX_UV])
		uv.resize(v.size())
		if a[Mesh.ARRAY_INDEX] == null:
			for i in pv.size():
				idx.append(base + i)
		else:
			for i in (a[Mesh.ARRAY_INDEX] as PackedInt32Array):
				idx.append(base + i)
	for i in nrm.size():
		nrm[i] = nrm[i].normalized()
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = nrm
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_INDEX] = idx
	return out


static func _same(p: Array) -> bool:
	if not is_instance_valid(p[0]):
		return false
	var g: MeshInstance3D = p[0]
	return g.is_inside_tree() and g.is_visible_in_tree() and g.material_override == p[2] and g.mesh == p[3] \
		and g.global_transform.is_equal_approx(p[1])


## A few pieces a frame: is each still where and how it was joined?
func _process(dt: float) -> void:
	if not _todo.is_empty() or not _tasks.is_empty():
		_join_more()
	if _squares.is_empty():
		return
	for i in clampi(int(CHECKS * 60.0 * dt), 40, CHECKS):      # as many a second at any frame rate: 84 a frame at 143
		if _at.x >= _squares.size():
			_at = Vector2i.ZERO
		var s := _squares[_at.x]
		if _at.y >= s.pieces.size():
			_at = Vector2i(_at.x + 1, 0)
			continue
		if not _same(s.pieces[_at.y]):
			_take_out(s)
			_at = Vector2i(_at.x + 1, 0)
			return
		_at.y += 1


## Something in the square changed: it is joined again without whatever did.
func _take_out(s: Square) -> void:
	s.rebuilt += 1
	var keep: Array = []
	for p in s.pieces:
		if s.rebuilt <= REBUILDS and _same(p):
			keep.append(p)
		elif is_instance_valid(p[0]):
			_tie(p[0], null)
	if Plant.on("far_join_stale"):
		return
	s.pieces = keep
	_squares.erase(s)
	if keep.is_empty():
		s.mesh.queue_free()
		return
	# in pieces again until the new one is worked out beside the game (done here it held one frame for 60 ms)
	for p in keep:
		_tie(p[0], null)
	s.mesh.mesh = null
	_todo.append(s)
