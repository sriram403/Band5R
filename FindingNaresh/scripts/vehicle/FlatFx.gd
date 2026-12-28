class_name FlatFx
extends Node3D
## Which tyre is flat (the user, 2026-12-28: "make it clear"): shreds and smoke fly up on its side at the bang, a black
## lobe of rubber lies squashed under the rim, a torn strip slaps round, the rim throws sparks and scrapes a track into
## the road. Child of the van; Camper.gd says which wheel it is and sinks that corner.

const STEP := 0.30               ## m between two pieces of the scraped track
const MOST := 400

var c: Camper
var scraped := 0                 ## pieces of track so far (tests)
var flaps := 0                   ## slaps so far (tests)
var _on := false
var _side := -1
var _sparks: CPUParticles3D
var _smoke: CPUParticles3D
var _lobe: Node3D
var _strip: Node3D
var _track: MultiMeshInstance3D
var _last := Vector3.INF
var _turned := 0.0
var _wait := 0.0


static func make(van: Camper) -> FlatFx:
	var f := FlatFx.new()
	f.name = "FlatFx"
	f.c = van
	van.add_child(f)
	return f


func _ready() -> void:
	top_level = true
	_sparks = _puff(34, 0.45, 0.022, Color(1.0, 0.86, 0.62), 2.5, 5.5, Vector3(0, -9.0, 0))
	_smoke = _puff(16, 1.1, 0.16, Color(0.12, 0.12, 0.13, 0.5), 0.6, 1.8, Vector3(0, 0.8, 0))


func _puff(n: int, life: float, size: float, col: Color, slow: float, fast: float, pull: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = n
	p.lifetime = life
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 48.0
	p.initial_velocity_min = slow
	p.initial_velocity_max = fast
	p.gravity = pull
	var m := BoxMesh.new()
	m.size = Vector3.ONE * size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if col.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material = mat
	p.mesh = m
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


## The tyre goes: rubber past the window on that side.
func bang(at: Vector3) -> void:
	var p := _puff(22, 1.5, 0.13, Color(0.05, 0.05, 0.06), 4.0, 8.5, Vector3(0, -9.8, 0))
	p.one_shot = true
	p.explosiveness = 1.0
	p.angle_max = 360.0
	p.global_position = at + c.global_basis.x * signf(c.to_local(at).x) * 0.3
	var on := c.linear_velocity
	p.direction = (Vector3.UP * 5.0 + on * 1.25 + c.global_basis.x * signf(c.to_local(at).x) * 2.6).normalized()
	p.spread = 16.0
	p.initial_velocity_max += on.length() * 0.8
	p.emitting = true
	p.finished.connect(p.queue_free)


func _physics_process(delta: float) -> void:
	var on: bool = c.tyre_flat and not c.wheel_off and String(c.tyre.hub) == "flat"
	if on != _on or (on and _side != c.flat_index()):
		_dress(on)
	if not on:
		return
	var up := c.global_basis.y.normalized()
	var foot: Vector3 = c._wheel_meshes[_side].global_position - up * float(c.tyre.standing_radius())
	var v := c.linear_velocity.length()
	var rolls: bool = v > 0.6 and c.tyre.raised <= 0.0
	_sparks.global_position = foot
	_smoke.global_position = foot
	_sparks.direction = (Vector3.UP - c.linear_velocity.normalized() * 1.2).normalized() if v > 0.5 else Vector3.UP
	_sparks.emitting = rolls and v > 2.0
	_smoke.emitting = rolls and v > 1.2
	if not rolls:
		_last = foot
		return
	if not _last.is_finite() or foot.distance_to(_last) > 5.0:
		_last = foot
	_wait -= delta
	_turned += v * delta
	if _turned > PI * Camper.WHEEL_RADIUS * 0.8 and _wait <= 0.0:
		_turned = 0.0
		_wait = 0.13
		flaps += 1
		Sfx.play3d("hit_soft" if flaps % 2 == 0 else "hit_metal", foot, clampf(-4.0 + v * 0.7, -4.0, 3.0), 0.12, 0.8)
	if foot.distance_to(_last) >= STEP:
		_scrape(_last, foot)
		_last = foot


## A dark, scratched line behind it that stays on the road.
func _scrape(a: Vector3, z: Vector3) -> void:
	if _track == null:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var m := BoxMesh.new()
		m.size = Vector3(0.20, 0.012, 1.0)
		mm.mesh = m
		mm.instance_count = MOST
		mm.visible_instance_count = 0
		_track = MultiMeshInstance3D.new()
		_track.name = "ScrapedTrack"
		_track.multimesh = mm
		_track.material_override = ToonMat.make(Color(0.05, 0.05, 0.06), 0.0)
		_track.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_track.custom_aabb = AABB(Vector3.ONE * -3000.0, Vector3.ONE * 6000.0)
		add_child(_track)
		_track.top_level = true
		_track.global_transform = Transform3D.IDENTITY
	var d := z - a
	var b := Basis.looking_at(d.normalized(), Vector3.UP)
	_track.multimesh.set_instance_transform(scraped % MOST, Transform3D(b * Basis.from_scale(Vector3(0.7 + 0.5 * randf(), 1, d.length() * 1.05)), (a + z) * 0.5 + Vector3.UP * 0.012))
	scraped += 1
	_track.multimesh.visible_instance_count = mini(scraped, MOST)


func _dress(on: bool) -> void:
	_on = on
	_last = Vector3.INF
	for n: Node3D in [_lobe, _strip]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_lobe = null
	_strip = null
	_sparks.emitting = false
	_smoke.emitting = false
	if not on:
		return
	_side = c.flat_index()
	var out := -1.0 if _side == 0 else 1.0
	var black := ToonMat.make(Color(0.04, 0.04, 0.05), 0.006, 0.95)
	var r: float = c.tyre.standing_radius()
	# on the tyre, which never turns while it is flat: the rubber spread out under the rim
	_lobe = Node3D.new()
	_lobe.name = "FlatLobe"
	c._wheel_meshes[_side].get_node("Tyre").add_child(_lobe)
	_lobe.add_child(Build.sphere(0.30, black, Vector3(out * 0.05, 0.05 - r, 0), Vector3(1.0, 0.24, 1.25), "Spread"))
	for k in 3:
		_lobe.add_child(Build.box(Vector3(0.18, 0.02, 0.10), black, Vector3(out * (0.27 + 0.05 * k), 0.018 - r, -0.24 + 0.22 * k), Vector3(0, 25.0 * (k - 1), 0), "Rag"))
	# on the wheel, which does: a torn strip of tread
	_strip = Node3D.new()
	_strip.name = "TornStrip"
	c._wheel_meshes[_side].add_child(_strip)
	_strip.add_child(Build.box(Vector3(0.13, 0.03, 0.34), black, Vector3(out * 0.12, 0.40, 0.10), Vector3(24, 0, 0), "Tread"))
	_strip.add_child(Build.box(Vector3(0.12, 0.03, 0.20), black, Vector3(out * 0.14, 0.38, -0.22), Vector3(-38, 0, 8), "Tread"))
