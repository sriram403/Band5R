class_name SnowSlider
extends RigidBody3D

## Anything that slides on snow: it stands on two runners (four springs, felt out with rays), slides by slope, load and
## snow, bites sideways along its runners, flies off a lip, and turns itself over again if it lands on its back.
## The sledge is one (items/Sledge.gd); the chest and the found chests can be too: add a shape and a look, set `foot` and
## `empty_kg`, then ask through `steer`, `drag_n`, `pull` and `face`. It knows nothing about players.
##
## Origin: on the snow between the runners, nose to -Z.

signal crashed(lost: float, was: Vector3)      ## it hit something hard: m/s lost in one tick, its velocity before

## Asked by whoever builds the place: Callable(at: Vector3) -> 0.0 packed .. 1.0 deep powder. Unset: PLAIN.
static var snow_at: Callable
const PLAIN := 0.5
const GROUND := 1 | 8                 ## layers it stands on

var foot := Vector2(0.42, 0.85)       ## half the width and half the length between the four feet
var empty_kg := 14.0
var on_it := 0.0:                     ## kg riding or tied on
	set(kg):
		on_it = kg
		mass = empty_kg + kg
var grip := 0.85                      ## of its weight: how hard the runners bite sideways
var turn_quick := 9.0                 ## rad/s2: how fast it takes to a new turn (a load makes it slow)
var hard_stop := 2.6                  ## m/s lost in one tick that count as a crash

# what is asked of it, each tick; gone after the tick
var steer := 0.0                      ## -1 left .. 1 right
var drag_n := 0.0                     ## N of braking (heels in the snow)
var tuck := 0.0                       ## 0..1 less air
var pull := Vector3.ZERO              ## m/s2, along the snow
var face := NAN                       ## yaw it is pulled round to (a rope, two hands)

# what it is doing
var grounded := false
var speed := 0.0                      ## along the runners, + = nose first
var slip := 0.0                       ## m/s sideways
var bite := 0.0                       ## m/s2 the runners held it with
var powder := 0.0
var normal := Vector3.UP
var feet: Array[Vector3] = [Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF]      ## where each touches (left front, right front, left back, right back)
var air_t := 0.0
var last_air := 0.0                   ## s of the last flight, set when it lands
var landed := 0.0                     ## m/s downwards at the last landing, dies away
var _was := Vector3.ZERO
var _late: Array[Vector3] = []        ## its velocity over the last ticks, oldest first
var _over_t := 0.0
var _last_good := Transform3D()
var _good_t := 0.0

const RAY_UP := 0.55
const SAG := 0.04
const MU_PACKED := 0.030
const MU_DEEP := 0.16
const AIR := 0.0085                   ## 1/m
const PLOUGH := 0.013                 ## 1/m more in deep powder
const HOLD := 0.09                    ## slope it stands still on
const TOP := 24.0


func _init() -> void:
	mass = empty_kg
	collision_layer = Carryable.LAYER
	collision_mask = 1 | 8 | Carryable.LAYER | 64
	continuous_cd = true
	can_sleep = false
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp = 0.6
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 0.12, 0)
	var m := PhysicsMaterial.new()
	m.friction = 0.05
	m.bounce = 0.1
	physics_material_override = m


func _physics_process(delta: float) -> void:
	if freeze:
		return
	var v := linear_velocity
	_late.append(_was)
	if _late.size() > 6:
		_late.remove_at(0)
	var before := Vector3(_was.x, 0, _was.z)
	if before.length() > 2.0:
		var lost := before.length() - Vector3(v.x, 0, v.z).dot(before.normalized())
		if lost > hard_stop:
			_late.clear()
			crashed.emit(lost, _was)
	if _late.size() == 6:                 # a wall that takes it in a few bites is a crash too
		var old := Vector3(_late[0].x, 0, _late[0].z)
		var gone := old.length() - Vector3(v.x, 0, v.z).dot(old.normalized())
		if old.length() > 2.0 and gone > hard_stop * 1.4:
			var o := _late[0]
			_late.clear()
			crashed.emit(gone, o)
	if v.length() > TOP:
		v = v.normalized() * TOP
		linear_velocity = v
	_stand(delta)
	if grounded:
		_slide(delta)
	_keep_upright(delta)
	_keep_in_world(delta)
	landed = move_toward(landed, 0.0, delta * 8.0)
	steer = 0.0
	drag_n = 0.0
	tuck = 0.0
	pull = Vector3.ZERO
	face = NAN
	_was = linear_velocity


func _stand(delta: float) -> void:
	var space := get_world_3d().direct_space_state
	var up := global_basis.y
	var n := Vector3.ZERO
	var touching := 0
	var k := mass * 9.8 / 4.0 / SAG
	var c := mass * 4.8
	var skip := [get_rid()]
	for i in 4:
		feet[i] = Vector3.INF
		if up.y < 0.15:
			continue
		var at := to_global(Vector3(foot.x * (-1.0 if i % 2 == 0 else 1.0), 0, foot.y * (-1.0 if i < 2 else 1.0)))
		var q := PhysicsRayQueryParameters3D.create(at + up * RAY_UP, at - up * 0.12, GROUND, skip)
		var hit := space.intersect_ray(q)
		if hit.is_empty() or hit["normal"].y < 0.3:
			continue
		var squeeze := SAG - (at - (hit["position"] as Vector3)).dot(up)
		if squeeze <= 0.0:
			continue
		feet[i] = hit["position"]
		var hn: Vector3 = hit["normal"]
		var arm := at - global_position
		var vn := (linear_velocity + angular_velocity.cross(arm - global_basis * center_of_mass)).dot(hn)
		var f := clampf(k * squeeze - c * vn, 0.0, mass * 9.8 * 2.2)
		apply_force(hn * f, arm)
		n += hn
		touching += 1
	var was := grounded
	grounded = touching >= 2
	if grounded:
		normal = n.normalized()
		if not was:
			last_air = air_t
			landed = maxf(landed, -_was.dot(normal))
		air_t = 0.0
	else:
		air_t += delta
		normal = Vector3.UP


func _slide(delta: float) -> void:
	var v := linear_velocity
	v -= normal * v.dot(normal)
	var fwd := -global_basis.z
	fwd = (fwd - normal * fwd.dot(normal)).normalized()
	var right := fwd.cross(normal)
	powder = clampf(snow_at.call(global_position), 0.0, 1.0) if snow_at.is_valid() else LongSlide.powder(global_position)
	speed = v.dot(fwd)
	slip = v.dot(right)
	var g := Vector3.DOWN * 9.8
	var fall := g - normal * g.dot(normal)
	var weight := -g.dot(normal)
	# asked to move (a rope, hands)
	if pull != Vector3.ZERO:
		linear_velocity += (pull - normal * pull.dot(normal)) * delta
	# sideways: the runners bite, up to what they can hold
	var hold := grip * weight * lerpf(1.0, 0.75, powder)
	bite = clampf(-slip / delta * 0.35, -hold, hold)
	linear_velocity += right * bite * delta
	# along: friction, snow pushed aside, air, heels
	var mu := lerpf(MU_PACKED, MU_DEEP, powder)
	var slow := mu * weight + (AIR * lerpf(1.0, 0.6, tuck) + PLOUGH * powder) * speed * speed + drag_n / mass
	var along := fall.dot(fwd) + pull.dot(fwd)
	if absf(speed) < 0.25 and absf(along) < maxf(HOLD * 9.8, slow):
		linear_velocity -= (fwd * speed + right * slip) * minf(1.0, 12.0 * delta) + fall * delta
	else:
		linear_velocity -= fwd * signf(speed) * minf(slow * delta, absf(speed))
	# turning: heels, a rope, and by itself its nose goes down the hill
	var yaw_v := angular_velocity.dot(normal)
	var v_abs := absf(speed)
	var want := -steer * clampf(v_abs / 2.0, 0.0, 1.0) * minf(1.9, 10.5 / maxf(v_abs, 0.1)) * (1.0 if speed >= 0.0 else -1.0)
	want += clampf(-fall.dot(right) * 0.28, -0.55, 0.55) * clampf(v_abs / 2.0, 0.0, 1.0)
	var quick := turn_quick
	if not is_nan(face):
		want = clampf(wrapf(face - global_rotation.y, -PI, PI) * 6.0, -5.0, 5.0)
		quick = 40.0
	angular_velocity += normal * clampf(want - yaw_v, -quick * delta, quick * delta)


func _keep_upright(delta: float) -> void:
	var up := global_basis.y
	if up.y < 0.35:
		_over_t += delta
	else:
		_over_t = 0.0
	var axis := up.cross(Vector3.UP)
	if axis.length() < 0.05 and up.y < 0.0:
		axis = global_basis.z
	if _over_t > 0.7:
		# on its side or back: it rocks over by itself
		angular_velocity = angular_velocity.lerp(axis.normalized() * 4.5, minf(1.0, 8.0 * delta))
		if linear_velocity.y < 0.8 and up.y < 0.2:
			linear_velocity.y = 1.2
	elif not grounded:
		# in the air: the nose follows the flight, no somersaults
		var to := linear_velocity.normalized() if linear_velocity.length() > 3.0 else -global_basis.z
		var nose := (-global_basis.z).cross(to)
		angular_velocity += (axis * 5.0 + nose * 3.0 * float(up.y > 0.3)) * delta
		angular_velocity -= angular_velocity * minf(1.0, 1.6 * delta)


## Never through the ground, never out of the world.
func _keep_in_world(delta: float) -> void:
	var at := global_position
	var g := Landscape.ground(at.x, at.z)
	_good_t -= delta
	if grounded and _good_t <= 0.0:
		_good_t = 0.5
		_last_good = global_transform
	if at.y < g - 0.6 and Landscape.grid_n == 0 or not at.is_finite() or at.y < g - 6.0:
		print("[slider] %s was under the ground at %s: put back" % [name, at])
		lifted_out += 1
		var up_to := _last_good if not at.is_finite() else Transform3D(global_basis, Vector3(at.x, g + 0.15, at.z))
		linear_velocity = Vector3(linear_velocity.x, 0, linear_velocity.z) * 0.6 if linear_velocity.is_finite() else Vector3.ZERO
		global_transform = up_to
		reset_physics_interpolation()

var lifted_out := 0                   ## times it had to be put back (tests)


func put(at: Transform3D) -> void:
	global_transform = at
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_was = Vector3.ZERO
	_late.clear()
	reset_physics_interpolation()
