class_name VanMirrors
extends Node
## The van's three mirrors where a real van has them (List 17): a tall one on each front door's pillar, the rear-view one
## in the middle over the windscreen. The driver sees all three without turning the head: their eye sits BACK further
## behind, the picture is at least WIDE to each side and, where that is not enough for the far mirror, turned a
## little towards it (`half_view`, `seat_view`). Each is a small camera looking back, drawn on the glass, flipped.

const EYE := Vector3(-0.62, 1.98, -1.40)      ## the driver's eye, body frame
const BACK := 0.40                ## m the driver's eye sits behind the seat's own
const WIDE := deg_to_rad(47.0)    ## the driver's picture reaches at least this far to each side ...
const UP := 0.46                ## ... this far up and down (tangent) ...
const FAR_SIDE := deg_to_rad(61.5)      ## ... and this far to the right, where the far mirror ends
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
	var wide := px.x / maxf(px.y, 1.0)
	var full := maxf(own, maxf(UP, tan(WIDE) / wide))
	p.cam.set_meta("aside", maxf(0.0, FAR_SIDE - atan(full * wide)))
	return lerpf(own, full, smoothstep(0.0, 1.0, k))


## How far into the driver's view this player is, 0..1.
static func driving(p: PlayerRig) -> float:
	return smoothstep(0.0, 1.0, float(p.cam.get_meta("drives", 0.0))) if p.cam != null else 0.0


## How far the picture is turned to the right of where the head looks, rad.
static func aside(p: PlayerRig) -> float:
	return float(p.cam.get_meta("aside", 0.0)) * driving(p) if p.cam != null else 0.0


## What somebody in a seat sees, in the seat's frame.
static func seat_view(p: PlayerRig, yaw: float, pitch: float) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(pitch, yaw - aside(p), 0)), Vector3(0, PlayerRig.SEATED_EYE, BACK * driving(p)))


func build(c: Camper) -> void:
	van = c
	name = "VanMirrors"
	var dark := ToonMat.make(Color(0.16, 0.16, 0.18), 0.01)
	const SIZE := Vector2(0.24, 0.36)
	for s: float in [-1.0, 1.0]:
		var at := Vector3(1.40, 1.90, -2.72) if s > 0.0 else Vector3(-1.38, 1.90, -2.92)      # each clear of the pillar, from the driver
		var face := Basis(Vector3.UP, -s * deg_to_rad(27.0))                 # back, and in towards the driver
		_glass("MirrorL" if s < 0.0 else "MirrorR", at, face, SIZE, Vector2i(184, 276), Vector3(s * 1.40, 1.95, -2.55), s * 9.0, -5.0, 38.0)
		_arm(at, face, SIZE, s, dark)
	var m := Vector3(0.0, 2.25, -2.62)
	var to_eye := Basis.looking_at(-(EYE - m).normalized(), Vector3.UP)      # +Z at the driver
	# its camera looks down past the back doors from over the spare wheel
	_glass("RearMirror", m, to_eye, Vector2(0.52, 0.158), Vector2i(400, 122), Vector3(0.0, 2.56, 3.30), 0.0, -14.7, 28.6)
	_back(m, to_eye, Vector2(0.52, 0.158), dark, "RearMirrorBack")
	_rod(Vector3(0.0, 2.56, -2.72), m + Vector3(0, 0.07, -0.03), 0.010, dark, "RearMirrorStalk")


func _back(pos: Vector3, face: Basis, size: Vector2, mat: Material, nm: String) -> MeshInstance3D:
	var b := Build.box(Vector3(size.x + 0.024, size.y + 0.024, 0.035), mat, pos - face.z * 0.025, face.get_euler() * (180.0 / PI), nm)
	van._body_root.add_child(b)
	return b


func _rod(a: Vector3, b: Vector3, r: float, mat: Material, nm: String) -> MeshInstance3D:
	var m := Build.cyl(r, a.distance_to(b) + r, mat, Vector3.ZERO, Vector3.ZERO, 8, nm)
	m.transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5)
	van._body_root.add_child(m)
	return m


## Two short rods from the pillar before the door, as on a real van. The driver's one goes round behind its glass: straight
## across, both lay over the picture as two black bars.
func _arm(pos: Vector3, face: Basis, size: Vector2, s: float, mat: Material) -> void:
	var a := Arm.new()
	a.foot = Vector3(s * 1.17, 1.79, -2.86)
	a.hang = Basis(Vector3.BACK, -s * deg_to_rad(105.0))
	a.along = Vector3(s, 0, 0)
	a.pieces.append(glasses[-1])
	a.pieces.append(_back(pos, face, size, mat, "MirrorBack"))
	for y: float in [1.79, 2.01]:
		var from := Vector3(s * 1.17, y, -2.86)
		var to := Vector3(pos.x, y, pos.z) - face.z * 0.04
		if s < 0.0 and not Plant.on("mirror_bars"):
			var bend := Vector3(pos.x + 0.15, y, pos.z - 0.14)
			a.pieces.append(_rod(from, bend, 0.014, mat, "MirrorArm"))
			from = bend
		a.pieces.append(_rod(from, to, 0.014, mat, "MirrorArm"))
	arms.append(a)


func _glass(nm: String, pos: Vector3, face: Basis, size: Vector2, px: Vector2i, cam_pos: Vector3, yaw_out: float, tilt: float, fov: float) -> void:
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
	glass.transform = Transform3D(face, pos)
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
