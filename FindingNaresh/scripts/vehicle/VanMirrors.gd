class_name VanMirrors
extends Node
## The van's three mirrors (List 16: "make sure all the mirrors always visible for the driver"). All three stand in the
## driver's picture while they look down the road, in every split: the left one hangs from the roof's corner before the windscreen, as on a
## coach (beside the door the pillar and the window's frame hide it); the right one far out in front, on an arm from the wing (the only place the driver's seat sees past the dash without
## turning the head); the rear-view one hangs before the driver, above the horizon. A picture too narrow for them gets
## wider while its player drives (`half_view`). Each is a small camera looking back, drawn on the glass, flipped.

const EYE := Vector3(-0.62, 1.98, -1.80)      ## the driver's eye, body frame
const SIDE := 0.845               ## the driver's picture reaches at least this far to each side (tangent) ...
const UP := 0.4245                ## ... and this far up and down
const WIDEN := 5.0                ## 1/s: how fast it gets there after sitting down
const FOLLOWS: Array[StringName] = [&"ambient_light_energy", &"adjustment_saturation", &"adjustment_brightness",
	&"fog_light_color", &"fog_depth_begin", &"fog_depth_end", &"fog_density", &"fog_sky_affect", &"fog_height", &"fog_height_density"]


## What holds a glass outside, for VanDamage: it breaks off there and hangs down.
class Arm:
	var foot: Vector3             ## where it is bolted on
	var along: Vector3            ## from there to the glass
	var hang: Basis               ## how it falls over when it breaks: down along the bodywork, by its cable
	var pieces: Array[Node3D] = []


var van: Camper
var views: Array[SubViewport] = []
var glasses: Array[MeshInstance3D] = []       ## left, right, rear-view
var arms: Array[Arm] = []                     ## left, right
var _turn := 0
var _frame := 0
var _env: Environment = null


## Half the height of this player's picture, as a tangent: the layout's and the setting's, wider for whoever drives.
static func half_view(p: PlayerRig, delta: float) -> float:
	var own := tan(deg_to_rad(p.base_fov) * 0.5)
	if Plant.on("old_mirrors") or p.cam == null:
		return own
	var drives := p.seat != null and p.seat_role == "driver" and p.vehicle is Camper
	var k := move_toward(float(p.cam.get_meta("drives", 0.0)), 1.0 if drives else 0.0, delta * WIDEN)
	p.cam.set_meta("drives", k)
	if k <= 0.0:
		return own
	var px := p.cam.get_viewport().get_visible_rect().size
	return lerpf(own, maxf(own, maxf(UP, SIDE * px.y / maxf(px.x, 1.0))), smoothstep(0.0, 1.0, k))


func build(c: Camper) -> void:
	van = c
	name = "VanMirrors"
	if Plant.on("old_mirrors"):
		_build_old()
		return
	var dark := ToonMat.make(Color(0.16, 0.16, 0.18), 0.01)
	# left: from the roof's corner, over the oncoming cars
	var l := Vector3(-1.08, 2.28, -3.50)
	_glass("MirrorL", l, Vector2(0.30, 0.22), Vector2i(248, 182), Vector3(-1.40, 1.95, -2.55), -9.0, -4.0, 27.0)
	_arm(l, Vector2(0.30, 0.22), Vector3(-1.13, 2.60, -2.84), [Vector3(-1.17, 2.62, -3.20), Vector3(-1.10, 2.48, -3.54)],
		Basis(Vector3.BACK, deg_to_rad(-15.0)) * Basis(Vector3.RIGHT, deg_to_rad(-70.0)), dark)
	# right: out in front on the wing
	var r := Vector3(0.925, 1.93, -4.05)
	_glass("MirrorR", r, Vector2(0.38, 0.30), Vector2i(256, 202), Vector3(1.40, 1.95, -2.55), 9.0, -4.0, 31.0)
	_arm(r, Vector2(0.38, 0.30), Vector3(1.03, 1.63, -3.66), [Vector3(1.05, 1.75, -3.95), Vector3(1.0, 1.90, -4.12)], Basis(Vector3.BACK, deg_to_rad(-150.0)), dark)
	# rear-view: before the driver, over the horizon; its camera looks down past the back doors from over the spare wheel
	var m := Vector3(-0.58, 2.16, -2.80)
	_glass("RearMirror", m, Vector2(0.34, 0.10), Vector2i(372, 110), Vector3(0.0, 2.56, 3.30), 0.0, -14.0, 29.5)
	_back(m, Vector2(0.34, 0.10), dark, "RearMirrorBack")
	_rod(Vector3(-0.58, 2.55, -2.80), m + Vector3(0, 0.05, -0.03), 0.010, dark, "RearMirrorStalk")


func _facing(pos: Vector3) -> Basis:
	return Basis.looking_at(-(EYE - pos).normalized(), Vector3.UP)      # +Z at the driver


func _back(pos: Vector3, size: Vector2, mat: Material, nm: String) -> MeshInstance3D:
	var face := _facing(pos)
	var b := Build.box(Vector3(size.x + 0.024, size.y + 0.024, 0.035), mat, pos - face.z * 0.025, face.get_euler() * (180.0 / PI), nm)
	van._body_root.add_child(b)
	return b


func _rod(a: Vector3, b: Vector3, r: float, mat: Material, nm: String) -> MeshInstance3D:
	var m := Build.cyl(r, a.distance_to(b) + r, mat, Vector3.ZERO, Vector3.ZERO, 8, nm)
	m.transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5)
	van._body_root.add_child(m)
	return m


func _arm(pos: Vector3, size: Vector2, foot: Vector3, by: Array, hang: Basis, mat: Material) -> void:
	var a := Arm.new()
	a.foot = foot
	a.hang = hang
	a.pieces.append(glasses[-1])
	a.pieces.append(_back(pos, size, mat, "MirrorBack"))
	var from := foot
	for p: Vector3 in by + [pos - _facing(pos).z * 0.03]:
		a.pieces.append(_rod(from, p, 0.016, mat, "MirrorArm"))
		from = p
	a.along = ((by[0] as Vector3) - foot).normalized()
	arms.append(a)


func _glass(nm: String, pos: Vector3, size: Vector2, px: Vector2i, cam_pos: Vector3, yaw_out: float, tilt: float, fov: float) -> void:
	var sv := SubViewport.new()
	sv.name = nm + "View"
	sv.size = px
	sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	sv.positional_shadow_atlas_size = 0
	sv.mesh_lod_threshold = 4.0
	van.add_child(sv)
	var cam := Camera3D.new()
	cam.name = nm + "Cam"
	cam.fov = fov
	cam.cull_mask = 0xFFFFF & ~CarBubble.IN_EYES
	cam.near = 0.3
	cam.far = 120.0              # plenty behind a van, and far cheaper to draw
	sv.add_child(cam)
	# looking back (+Z in the van's frame), turned a little outward
	cam.set_meta("local", Transform3D(Basis(Vector3.UP, PI + deg_to_rad(yaw_out)) * Basis(Vector3.RIGHT, deg_to_rad(tilt)), cam_pos + Vector3(0, Camper.BODY_Y, 0)))
	var q := QuadMesh.new()
	q.size = size
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = sv.get_texture()
	mat.uv1_scale = Vector3(-1, 1, 1)                  # a mirror shows it flipped
	mat.uv1_offset = Vector3(1, 0, 0)
	var glass := MeshInstance3D.new()
	glass.name = nm
	glass.mesh = q
	glass.material_override = mat
	glass.transform = Transform3D(_facing(pos), pos)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	van._body_root.add_child(glass)
	views.append(sv)
	glasses.append(glass)


## Each mirror is a whole extra view of the world, with a fixed cost however
## little it shows. They take turns: one mirror is redrawn every second frame
## (one every frame was tried on 2026-12-23: 2.7 ms more a frame on a busy PC
## and hardly steadier). What a palm-sized glass can't show is left out (_look).
## They follow the rendered frame, not the physics tick, and only render while someone sits in the van.
func _process(_delta: float) -> void:
	if van.driver == null and van.passenger == null:
		for sv in views:
			sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	_frame += 1
	if _frame % 2 == 1:
		return
	_turn = (_turn + 1) % views.size()
	var sv := views[_turn]
	var cam := sv.get_child(0) as Camera3D
	cam.global_transform = van.get_global_transform_interpolated() * (cam.get_meta("local") as Transform3D)
	cam.environment = _look()
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE


## The world's own light, sky and fog, without the corner shading and glow
## (each a few full passes per view). Follows the weather and the hour.
func _look() -> Environment:
	var env := van.get_world_3d().environment
	if env == null:
		return null
	if _env == null:
		_env = env.duplicate() as Environment
		_env.ssao_enabled = false
		_env.glow_enabled = false
	for k in FOLLOWS:
		_env.set(k, env.get(k))
	return _env


## Planted only (l16_mirrors): the mirrors as they were up to List 15.
func _build_old() -> void:
	var dark := ToonMat.make(Color(0.16, 0.16, 0.18), 0.01)
	for s: float in [-1.0, 1.0]:
		var at := Vector3(s * 1.36, 1.92, -2.72)
		_glass("MirrorL" if s < 0.0 else "MirrorR", at, Vector2(0.23, 0.17), Vector2i(256, 190), Vector3(s * 1.40, 1.95, -2.55), s * 9.0, -4.0, 32.0)
		_arm(at, Vector2(0.23, 0.17), Vector3(s * 1.18, 1.80, -2.74), [Vector3(s * 1.32, 1.80, -2.74)], Basis(Vector3.BACK, -s * deg_to_rad(105.0)), dark)
	_glass("RearMirror", Vector3(0.0, 2.36, -2.62), Vector2(0.34, 0.09), Vector2i(420, 112), Vector3(0.0, 2.75, 3.05), 0.0, -4.0, 22.0)
	_back(Vector3(0.0, 2.36, -2.62), Vector2(0.34, 0.09), dark, "RearMirrorBack")
