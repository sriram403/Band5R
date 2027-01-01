class_name FarDetail
extends Node

## Stops drawing a small piece (a fence rail, a barn board, a twig) once it is
## under about one pixel on the screen. From the radio hill about 2 700 of them
## stood 1 to 3 km off, each drawn twice (with its outline), and cost most of
## the frame. Everything is drawn again while anyone looks through binoculars.
## Lamps, glows and see-through things are left alone: a far light still shows
## below one pixel.

const PER_FRAME := 600
const MIN_RANGE := 250.0     # nothing nearer than this is ever dropped
const LATE := true            # LateDetail in the game: 15 to 19 % fewer draws (l14_fps, 2026-12-30)
const SHADOW_FROM := 0.2     # a piece that covers less (a bolt, a knob, a hinge) throws no shadow of its own

var known := {}                         # instance ids of all that was there at the build (LateDetail does the rest)
var _pieces: Array[MeshInstance3D] = []
var _sizes := PackedFloat32Array()      # what the piece covers: sqrt(longest x middle side)
var _radii := PackedFloat32Array()
var _applied := -1.0                    # pixels per metre at 1 m the ranges are set for; 0 = all drawn

var _next := 1 << 30                    # the next piece to set; past the end = all set


func _ready() -> void:
	set_process(DisplayServer.get_name() != "headless")       # only how it is drawn


func setup(world: Node) -> void:
	if Plant.on("far_detail_off"):
		return
	var quiet := 0
	for n in world.find_children("*", "MeshInstance3D", true, false):
		var g := n as MeshInstance3D
		known[g.get_instance_id()] = true
		if g.mesh == null or g.visibility_range_end > 0.0 or g.visibility_range_begin > 0.0 or not _plain(g):
			continue
		var s := g.mesh.get_aabb().size * _scale_in(g, world)
		var a := [absf(s.x), absf(s.y), absf(s.z)]
		a.sort()
		var size := sqrt(float(a[1]) * float(a[2]))
		if size < 0.02 or size > 4.0:
			continue
		if size < SHADOW_FROM and g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			quiet += 1
		_pieces.append(g)
		_sizes.append(size)
		_radii.append(s.length() * 0.5)
	print("[World] far detail: %d small pieces, %d of them without a shadow" % [_pieces.size(), quiet])
	if LATE and not Plant.on("late_detail_off"):
		var late := preload("res://scripts/world/LateDetail.gd").new()      # what comes after this
		late.far = self
		add_child(late)


func count() -> int:
	return _pieces.size()


func all_drawn() -> bool:
	return _applied <= 0.0


func _process(_dt: float) -> void:
	if _pieces.is_empty():
		return
	_apply_some()
	var need := 0.0
	for p in get_tree().get_nodes_in_group("player"):
		var rig := p as PlayerRig
		if rig == null or rig.cam == null:
			continue
		if rig.cam.fov < rig.base_fov - 1.0:
			_apply(0.0)
			return
		var h := float((rig.cam.get_viewport() as Viewport).get_visible_rect().size.y)
		h = maxf(h, float(DisplayServer.window_get_size().y))
		need = maxf(need, h / (2.0 * tan(deg_to_rad(rig.cam.fov) * 0.5)))
	if need > 0.0:
		_apply(ceilf(need / 250.0) * 250.0)


func _apply(px: float) -> void:
	if px == _applied:
		return
	_applied = px
	_next = 0


## A few hundred pieces a frame: all 5 900 in one frame is a hitch.
func _apply_some() -> void:
	var px := _applied
	var upto := mini(_next + PER_FRAME, _pieces.size())
	var from := _next
	_next = upto
	for i in range(from, upto):
		var g := _pieces[i]
		if is_instance_valid(g):
			g.visibility_range_end = 0.0 if px <= 0.0 else maxf(MIN_RANGE, _sizes[i] * px + _radii[i])


## The piece's scale in the world (the world isn't in the tree yet at build).
func _scale_in(g: Node3D, world: Node) -> Vector3:
	var b := Basis()
	var n: Node = g
	while n != null and n != world:
		if n is Node3D:
			b = (n as Node3D).transform.basis * b
		n = n.get_parent()
	return b.get_scale()


## Plain painted things only: no glow, no see-through, no special shader.
func _plain(g: MeshInstance3D) -> bool:
	for s in g.mesh.get_surface_count():
		var mat := g.material_override
		if mat == null:
			mat = g.get_surface_override_material(s)
		if mat == null:
			mat = g.mesh.surface_get_material(s)
		if mat is StandardMaterial3D:
			var m := mat as StandardMaterial3D
			if m.emission_enabled or m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				return false
		elif not (mat is ShaderMaterial and (mat as ShaderMaterial).shader in SnowMat._shaders.values()):
			return false
	return true
