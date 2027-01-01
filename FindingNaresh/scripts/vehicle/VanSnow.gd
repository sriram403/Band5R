class_name VanSnow
extends Node3D

## Snow a giant snowball left on the van: the windscreen full of it, which the wipers (the van's own) clear sweep by sweep,
## and a slab on the roof. In the next bend the slab slides off to the side; on hard brakes it comes down over the
## windscreen again. Child of the van's body; `of(van)` makes it when first asked for.

const NX := 17
const NY := 9
const HALF := Vector2(1.05, 0.52)
const SWEEP := 0.17                  ## of a lump's thickness a blade takes with it
const MELTS := 40.0                  ## s what no blade reaches stays (the warm glass)
const BEND := 2.3                    ## m/s2 sideways that the roof slab does not hold
const BRAKES := 4.6

var thick := PackedFloat32Array()
var roof := 0.0
var slid := ""                       ## how the roof slab went (tests)
var _van: Camper
var _mm: MultiMesh
var _glass: MultiMeshInstance3D
var _slab: Node3D
var _a := 0.0
var _v := Vector3.ZERO
var _roof_t := 0.0
var _acc := Vector2.ZERO


static func of(van: Camper) -> VanSnow:
	var s := van._body_root.get_node_or_null("VanSnow") as VanSnow
	if s == null:
		s = VanSnow.new()
		s.name = "VanSnow"
		s._van = van
		van._body_root.add_child(s)
	return s


func _init() -> void:
	thick.resize(NX * NY)
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 8
	ball.rings = 4
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.mesh = ball
	_mm.instance_count = NX * NY
	_glass = MultiMeshInstance3D.new()
	_glass.name = "OnGlass"
	_glass.multimesh = _mm
	_glass.material_override = ToonMat.make(Color(0.90, 0.92, 0.96), 0.0)
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glass.position = Vector3(0, 2.16, -2.96)
	_glass.rotation_degrees = Vector3(18, 0, 0)
	_glass.visible = false
	add_child(_glass)


func cover(k: float) -> void:
	for i in thick.size():
		thick[i] = maxf(thick[i], clampf(k, 0.45, 1.0) * randf_range(0.9, 1.0))
	_a = _van._wipers[0].rotation_degrees.z
	_show()
	if _slab != null:
		return
	_slab = Node3D.new()
	_slab.name = "RoofSnow"
	var snow := ToonMat.make(Color(0.93, 0.95, 0.98), 0.0)
	for j in 7:
		_slab.add_child(Build.sphere(randf_range(0.38, 0.55), snow, Vector3(randf_range(-0.5, 0.5), 0.05, -1.3 + j * 0.5), Vector3(1.3, 0.5, 1.1), "Lump"))
	Build.join(_slab)
	add_child(_slab)
	_slab.position = Vector3(0, 2.95, 0.0)
	roof = k
	slid = ""
	_roof_t = 0.0
	_v = _van.linear_velocity


## 0..1 of the glass still white.
func left() -> float:
	var n := 0
	for t in thick:
		n += 1 if t > 0.12 else 0
	return float(n) / thick.size()


static func _at(i: int) -> Vector2:
	return Vector2(lerpf(-HALF.x, HALF.x, float(i % NX) / (NX - 1)), lerpf(-HALF.y, HALF.y, float(i / NX) / (NY - 1)))


func _show() -> void:
	var any := false
	for i in thick.size():
		var t := thick[i]
		var p := _at(i)
		var s := (0.24 + 0.09 * absf(sin(i * 12.9))) * smoothstep(0.0, 0.5, t) if t > 0.04 else 0.0
		p += Vector2(sin(i * 7.3), cos(i * 4.1)) * 0.035      # thrown there, no rows
		any = any or s > 0.0
		_mm.set_instance_transform(i, Transform3D(Basis(Vector3.BACK, i * 2.4) * Basis.from_scale(Vector3(s, s * 0.8, 0.05 + 0.09 * t) if s > 0.0 else Vector3.ZERO), Vector3(p.x, p.y, -0.05)))
	_glass.visible = any


func _physics_process(delta: float) -> void:
	if _glass.visible:
		_wipe(delta)
	if _slab != null:
		_on_roof(delta)


func _wipe(delta: float) -> void:
	var a: float = _van._wipers[0].rotation_degrees.z
	var changed := false
	if not is_equal_approx(a, _a):
		for w in _van._wipers:
			for i in thick.size():
				if thick[i] <= 0.0:
					continue
				var d := _at(i) - Vector2(w.position.x, w.position.y)
				if d.length() > 0.84:
					continue
				var at := rad_to_deg(atan2(d.y, d.x)) - 90.0
				if at > minf(a, _a) and at <= maxf(a, _a):
					thick[i] = maxf(0.0, thick[i] - SWEEP)
					changed = true
		if changed and randf() < 0.05:
			Sfx.play3d("sand_brush", _glass.global_position, -8.0, 0.2, 1.4)
		_a = a
	for i in thick.size():
		thick[i] = maxf(0.0, thick[i] - delta / MELTS)
	if changed or Engine.get_physics_frames() % 20 == 0:
		_show()


func _on_roof(delta: float) -> void:
	_roof_t += delta
	var v := _van.linear_velocity
	var acc := _van.global_basis.inverse() * ((v - _v) / delta)
	_v = v
	_acc = _acc.lerp(Vector2(acc.x, acc.z), minf(1.0, delta * 6.0))      # without the shakes
	if _roof_t < 2.0:
		return
	if absf(_acc.x) > BEND:
		_slide(Vector3(-signf(_acc.x), 0, 0), "side")
	elif _acc.y > BRAKES:
		_slide(Vector3(0, 0, -1), "front")


func _slide(way: Vector3, how: String) -> void:
	slid = how
	var s := _slab
	_slab = null
	roof = 0.0
	Sfx.play3d("sand_brush", s.global_position, 4.0, 0.1, 0.7)
	var tw := s.create_tween()
	tw.tween_property(s, "position", s.position + way * (1.5 if how == "side" else 2.9), 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		if how == "front":
			cover_glass(0.7)
			s.queue_free()
			return
		var root := _van.get_parent() as Node3D
		var v := _van.linear_velocity
		s.reparent(root)
		var to := s.global_position + v * 0.5 + _van.global_basis * way * 0.6
		to.y = Landscape.ground(to.x, to.z)
		var t2 := s.create_tween()
		t2.tween_property(s, "global_position", to, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t2.tween_callback(func() -> void:
			SnowballBrow.puff(to, 1.3)
			Sfx.play3d("splat", to, 2.0, 0.1, 0.7))
		t2.tween_interval(60.0)
		t2.tween_property(s, "scale", Vector3.ONE * 0.05, 10.0)
		t2.tween_callback(s.queue_free))


func cover_glass(k: float) -> void:
	for i in thick.size():
		thick[i] = maxf(thick[i], k * randf_range(0.8, 1.0))
	_a = _van._wipers[0].rotation_degrees.z
	_show()
	Sfx.play3d("splat", _glass.global_position, 2.0, 0.1, 0.8)
