class_name VanCabin
extends Node
## Walking about in the back of the van, also while the partner drives. Like a seat, the rider is out of the physics:
## the place is kept in the van's own frame (`at`), so no bend, bump or crash can shake them or the van. The feet stay
## BODY away from the walls and what stands in here (`WALLS`, `THINGS`). What they hold rides along out of the physics (`hand`).
## Over the sill there is no jump of place (List 16, 3): in, they are taken up exactly where they stand outside and climb
## from there (`way`); out, they step over the edge, fall (`out`) and are given back to the physics clear of the van.

const INNER := 1 << 14           ## physics layer of everything that can be reached in here
const FLOOR_Y := 0.78            ## body frame
const WALLS := Rect2(-1.05, -1.14, 2.10, 4.04)      ## x, z of the free space between walls, seat backs and the back edge
const THINGS: Array[Rect2] = [Rect2(-1.05, 0.70, 0.48, 1.50), Rect2(0.53, 0.54, 0.53, 1.28), Rect2(0.78, -0.55, 0.28, 0.90),
	Rect2(-1.06, 2.23, 0.64, 0.50), Rect2(0.42, 2.23, 0.64, 0.50)]      ## table, chairs, cupboard, the two shelves
const BODY := 0.24               ## m from the middle of somebody in here to what they brush against
const EDGE := 2.90               ## z of the floor's open edge
const SHUT_Z := 2.60             ## as far back as they stand with the doors shut
const LAND_Z := 2.48             ## where climbing in ends
const TOUCH := 3.24              ## z of somebody outside against the sill (EDGE and the player's radius)
const PRESS := 0.18              ## s of walking against the sill before they climb: whoever only comes to look in stays out
const TALL := 0.60               ## m: over what is lower they step, round a higher pile they go
const EASE_S := 0.55             ## the eyes and the body into a chair and out of it
const FALLEN := "FloorPlace"

var c: Camper
var riders := {}                 ## PlayerRig -> {at, last, heading, set, eye, hand, item}
var back_way: Area3D             ## between the seats, for whoever sits in one
var places: VanPlaces
var _press := {}                 ## PlayerRig -> s of walking against the sill
var _lying: Array = []           ## [slot, area, where its foot stands, turned by] of things put down in here

## The two chairs in the back, side by side against the right wall, facing the table (List 14, 28). Hips 0.14 below, as the
## seats. Naresh sits in the one that is free (`Camper.bench`).
const CHAIRS: Array[Vector3] = [Vector3(0.80, 1.44, 0.84), Vector3(0.80, 1.44, 1.52)]
const CHAIR_YAW := PI * 0.5
const CHAIR_LOOK := 2.0          ## rad to each side


func setup(van: Camper) -> void:
	c = van
	name = "Cabin"
	process_physics_priority = -10      # before the players: put in here by a load, they are taken up before the hull pushes them out
	places = VanPlaces.new()
	places.setup(self)
	for i in CHAIRS.size():
		var ch := Build.interact_area(Vector3(0.56, 0.62, 0.58), CHAIRS[i] + Vector3(0.0, 0.12, 0), "", func(p): sit(p, i), "Chair%d" % i)
		ch.collision_layer = INNER
		ch.set_meta("act", "enter")
		ch.set_meta("prompt_fn", func(p) -> String: return "Stand up" if riders.has(p) and riders[p].chair == i else "Sit down")
		ch.set_meta("blocked_fn", func(p) -> String:
			var by := sitter(i)
			return "" if by == null or by == p else "Somebody sits there")
		ch.set_meta("held_blocked_fn", func(_p, _i) -> String: return "Put it down first, then sit")
		c._body_root.add_child(ch)
	for role: String in ["driver", "passenger"]:
		var s := -1.0 if role == "driver" else 1.0
		var a := Build.interact_area(Vector3(0.60, 1.0, 0.16), Vector3(s * 0.62, 1.66, -1.10), "", func(p): to_seat(p, role), "ToSeat_" + role)
		a.collision_layer = INNER
		a.set_meta("act", "enter")
		var free := func() -> bool: return (c.driver if role == "driver" else c.passenger) == null
		var words := "Climb into the %s seat" % ("driver's" if role == "driver" else "passenger")
		a.set_meta("prompt_fn", func(_p) -> String: return words)
		a.set_meta("blocked_fn", func(_p) -> String: return "" if free.call() else "Somebody sits there")
		a.set_meta("held_blocked_fn", func(_p, _i) -> String: return "Put it away first, then climb over" if free.call() else "Somebody sits there")
		c._body_root.add_child(a)
	back_way = Build.interact_area(Vector3(0.55, 0.95, 0.25), Vector3(0, 1.75, -1.50), "Climb into the back", from_seat, "BackWay")
	back_way.set_meta("act", "enter")
	c._body_root.add_child(back_way)


# --- in and out ---------------------------------------------------------------------

## Somebody outside who could go in at all: the doors open, the van all but still, hands that leave room for it.
func _may(p: PlayerRig) -> bool:
	return p.seat == null and p.inside == null and p.bench == null and p.ladder == null and p.crane == null and p.towing == null and not p.in_box \
		and p.knocked_t <= 0.0 and p.taken_hold <= 0.0 and not p.swimming and c.back_doors.u > 0.6 \
		and c.linear_velocity.length() < PlayerRig.EXIT_MAX_SPEED and c.global_basis.y.y > 0.8


## At the open back, near enough to jump in, looking that way (Space, List 14, 27).
func can_jump_in(p: PlayerRig) -> bool:
	if not _may(p) or (p.held != null and p.held.two_handed):
		return false
	var l := c._body_root.global_transform.affine_inverse() * p.global_position
	var ahead := Basis(Vector3.UP, p.yaw - _heading()) * Vector3(0, 0, -1)
	return absf(l.x) < 0.95 and l.z > 2.7 and l.z < 4.7 and l.y > -0.9 and l.y < 1.6 and ahead.z < -0.5


func jump_in(p: PlayerRig) -> bool:
	if not can_jump_in(p):
		return false
	_climb_in(p, true)
	return true


## Up and in from exactly where they are, on in the direction they move.
func _climb_in(p: PlayerRig, leap: bool) -> void:
	if Plant.on("van_teleport"):         # as it was before List 16
		enter(p, Vector3(0, FLOOR_Y, 2.45))
		return
	var turn := c._body_root.global_basis.orthonormalized().inverse()
	var at := c._body_root.global_transform.orthonormalized().affine_inverse() * p.global_position
	var plan := turn * Vector3(p._plan_vel.x, 0, p._plan_vel.y)
	var going := turn * (p.get_real_velocity() - c.linear_velocity)
	if p.is_on_floor():
		going.y = 0.0
	var far := maxf(at.z - LAND_Z, 0.1)
	var dir := plan if plan.z < -0.8 else Basis(Vector3.UP, p.yaw - _heading()) * Vector3(0, 0, -1)
	var to := _nearest(Vector3(at.x + clampf(dir.x / maxf(-dir.z, 0.6), -1.0, 1.0) * far, FLOOR_Y, LAND_Z))
	var long := clampf(Vector2(to.x - at.x, far).length() / 3.6, 0.44, 0.75)
	if leap:
		going = Vector3(going.x, PlayerRig.JUMP_VELOCITY * 0.9, minf(going.z, -far / long * 0.8))
	enter(p, at, Vector3.INF, true)
	var r: Dictionary = riders[p]
	# the feet are up before their middle is over the sill
	var up := clampf((at.z - EDGE - 0.12) / far, 0.55, 0.72) if at.y < FLOOR_Y - 0.12 else 0.72
	r.way = {"t": 0.0, "long": long, "up": long * up, "from": at, "to": to, "v": going.limit_length(7.0), "leap": leap}
	Sfx.play3d("step_wood", p.global_position, -10.0)


static func _curve(a: float, b: float, v: float, t: float, long: float) -> float:
	var u := clampf(t / long, 0.0, 1.0)
	return a + (b - a) * u * u * (3.0 - 2.0 * u) + v * long * u * (1.0 - u) * (1.0 - u)


## One tick of climbing in.
func _climbing(p: PlayerRig, r: Dictionary, delta: float) -> void:
	var w: Dictionary = r.way
	w.t += delta
	var a: Vector3 = w.from
	var b: Vector3 = w.to
	var v: Vector3 = w.v
	var was: Vector3 = r.at
	var mv := p.movement_input()
	r.at = Vector3(_curve(a.x, b.x, v.x, w.t, w.up), minf(_curve(a.y, b.y, v.y, w.t, w.up), maxf(a.y, FLOOR_Y) + 0.04), _curve(a.z, b.z, v.z, w.t, w.long))
	var u := clampf(float(w.t) / float(w.long), 0.0, 1.0)
	var low := sin(u * PI)               # bent low under the top of the opening
	p.eye_height = lerpf(p.eye_height, PlayerRig.STAND_HEIGHT - 0.16 - 0.24 * low, 1.0 - pow(0.001, delta))
	p.body.walk(delta, 2.5, low * 0.8, p.pitch, 1 if p.held != null else 0, false)
	p.bob_offset = p.bob_offset.lerp(Vector3.ZERO, 0.12)
	p.cam_roll = lerpf(p.cam_roll, 0.0, 0.12)
	if float(w.t) >= float(w.long):
		r.way = null
		r.at = b
		var on := Basis(Vector3.UP, p.yaw - _heading()) * Vector3(mv.x, 0, -mv.y) * 1.5
		p._plan_vel = Vector2(on.x, on.z)
		c.apply_impulse(Vector3.DOWN * (500.0 if w.leap else 250.0), c.global_basis.z * 2.6)      # the van dips as they land
		Sfx.play3d("step_wood", p.global_position, -2.0)
	r.vel = ((r.at as Vector3) - was) / delta


## Over the edge: they fall, still in the van's frame, until all of them is clear of it; then the physics has them again.
func _falling(p: PlayerRig, r: Dictionary, delta: float) -> void:
	var body := c._body_root.global_transform.orthonormalized()
	var v: Vector3 = r.out
	v += body.basis.inverse() * Vector3.DOWN * PlayerRig.GRAVITY * delta
	v.z = maxf(v.z, 1.8)
	var at: Vector3 = (r.at as Vector3) + v * delta
	var w := body * at
	var q := PhysicsRayQueryParameters3D.create(w + Vector3.UP * 0.9, w, 1, [p.get_rid(), c.get_rid()])
	var hit := p.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():               # the ground is there already
		at = body.affine_inverse() * (hit["position"] as Vector3)
		v.y = maxf(v.y, 0.0)
	r.at = at
	r.out = v
	r.vel = v
	p.eye_height = lerpf(p.eye_height, PlayerRig.STAND_HEIGHT - 0.16, 1.0 - pow(0.001, delta))
	p.bob_offset = p.bob_offset.lerp(Vector3.ZERO, 0.12)
	p.velocity = Vector3(v.x, 0, v.z)
	p._pose_avatar(delta)
	_put(p, r)
	var top := (body.affine_inverse() * (p.global_position + Vector3.UP * PlayerRig.STAND_HEIGHT)).z
	if minf(at.z, top) > TOUCH + 0.03:
		# the body still believes it stands on the ground it climbed in from, and would be pulled down onto it at once
		var here := p.global_transform
		var snap := p.floor_snap_length
		p.floor_snap_length = 0.0
		p.velocity = Vector3.ZERO
		p.move_and_slide()               # its shape is still off: touches nothing
		p.floor_snap_length = snap
		p.global_transform = here
		leave(p)
		p.velocity = c.linear_velocity + body.basis * v
		p._plan_vel = Vector2(p.velocity.x, p.velocity.z)
		p._was_on_floor = false          # so the landing is heard
		p.add_collision_exception_with(c)      # as in PlayerRig.exit_vehicle: the physics takes the new place a tick later
		p._out_of = c
		p._out_ticks = 3


## Room for a person right behind the edge: no wall, no car.
func _clear_behind(p: PlayerRig, x: float) -> bool:
	var cap := CapsuleShape3D.new()
	cap.radius = 0.30
	cap.height = 1.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.transform = Transform3D(Basis(), c._body_root.global_transform * Vector3(x, FLOOR_Y, TOUCH + 0.12) + Vector3.UP * 0.95)
	q.collision_mask = 1 | 8 | 64
	q.exclude = [p.get_rid(), c.get_rid()]
	return p.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Who has chair `i`: a player or Naresh, or null.
func sitter(i: int) -> Node:
	for p in riders:
		if riders[p].chair == i:
			return p
	return c.bench_by if c.bench_by != null and c.bench.position.distance_to(CHAIRS[i]) < 0.1 else null


func sit(p: PlayerRig, i: int) -> void:
	var r: Dictionary = riders.get(p, {})
	if r.is_empty():
		return
	if r.chair == i:
		stand(p)
		return
	if p.held != null or sitter(i) != null or r.stood == Engine.get_physics_frames():
		return
	if r.chair >= 0:
		stand(p)
	if r.way != null or r.out != null:
		return
	var eye_at: Vector3 = (r.at as Vector3) + Vector3.UP * p.eye_height + (r.eye as Vector3)
	var facing := wrapf(p.yaw - float(r.heading) - CHAIR_YAW, -PI, PI)
	r.chair = i
	r.at = CHAIRS[i]
	r.last = r.at
	r.sat = Engine.get_physics_frames()
	p.eye_height = PlayerRig.SEATED_EYE
	p.yaw = float(r.heading) + CHAIR_YAW + clampf(facing, -CHAIR_LOOK, CHAIR_LOOK)
	p.crouching = false
	p._plan_vel = Vector2.ZERO
	p.bob_offset = Vector3.ZERO
	_ease(p, r, eye_at, facing - clampf(facing, -CHAIR_LOOK, CHAIR_LOOK), facing)
	_put(p, r)
	Sfx.play3d("hit_soft", p.global_position, -10.0)


func stand(p: PlayerRig) -> void:
	var r: Dictionary = riders.get(p, {})
	if r.is_empty() or r.chair < 0:
		return
	var eye_at: Vector3 = (r.at as Vector3) + Vector3.UP * p.eye_height + (r.eye as Vector3)
	r.at = _nearest(Vector3(0.10, FLOOR_Y, CHAIRS[r.chair].z))
	r.last = r.at
	r.chair = -1
	r.stood = Engine.get_physics_frames()
	p.eye_height = PlayerRig.STAND_HEIGHT - 0.16
	_ease(p, r, eye_at, float(r.turn), wrapf(CHAIR_YAW - (p.yaw - float(r.heading)), -PI, PI))
	_put(p, r)
	Sfx.play3d("step_wood", p.global_position, -8.0)


## The place in `r` is the new one already; the eyes (`eye_at`, body frame), the look (`turn` more than p.yaw) and the body
## (turned `facing` from where it will face) come over from the old one.
func _ease(p: PlayerRig, r: Dictionary, eye_at: Vector3, turn: float, facing: float) -> void:
	r.eye = eye_at - (r.at as Vector3) - Vector3.UP * p.eye_height
	r.turn = turn
	if Plant.on("van_teleport"):
		r.eye = Vector3.ZERO
		r.turn = 0.0
	r.was = r.eye
	r.turn_was = r.turn
	r.ease = {"t": 0.0, "eye": r.eye, "turn": r.turn, "facing": facing}


## One tick of the eyes coming along.
func _come(p: PlayerRig, r: Dictionary, delta: float) -> void:
	r.was = r.eye
	r.turn_was = r.turn
	if r.ease == null:
		return
	r.ease.t += delta
	var k := 1.0 - smoothstep(0.0, EASE_S, r.ease.t)
	r.eye = (r.ease.eye as Vector3) * k
	r.turn = float(r.ease.turn) * k
	if float(r.ease.t) >= EASE_S:
		r.ease = null
		r.eye = Vector3.ZERO
		r.turn = 0.0
		if p.climb == null:
			p._mesh_root.transform = Transform3D.IDENTITY
			p._set_seated_pose(r.chair >= 0)


## The body under the eyes on the way into a chair or out of it.
func _show(p: PlayerRig, r: Dictionary) -> void:
	if r.ease == null or not r.ease.has("facing") or p.climb != null:
		return
	var u := clampf(float(r.ease.t) / EASE_S, 0.0, 1.0)
	var into: bool = r.chair >= 0
	var sat := u > 0.6 if into else u < 0.3
	var low := smoothstep(0.0, 0.6, u) if into else 1.0 - smoothstep(0.3, 1.0, u)
	if sat:
		p._set_seated_pose(true)
	else:
		p.body.walk(1.0 / Engine.physics_ticks_per_second, 1.5, low, p.pitch, 0, false)
	var under := PlayerRig.SEATED_EYE if sat else lerpf(PlayerRig.STAND_HEIGHT, PlayerRig.CROUCH_HEIGHT, low) - 0.16
	var yaw := (CHAIR_YAW if into else p.yaw - float(r.heading)) + float(r.ease.facing) * (1.0 - smoothstep(0.0, 1.0, u))
	var body := c._body_root.global_transform.orthonormalized()
	p._mesh_root.global_transform = body * Transform3D(Basis(Vector3.UP, yaw), (r.at as Vector3) + (r.eye as Vector3) + Vector3.UP * (p.eye_height - under))


func to_seat(p: PlayerRig, role: String) -> void:
	if (c.driver if role == "driver" else c.passenger) != null or p.held != null:
		return
	var from := _eyes(p)
	var look := Vector2(p.yaw, p.pitch)
	leave(p)
	p.through = true
	p.enter_seat(c, c.seat_nodes[role], role)
	p.through = false
	SeatClimb.over(p, c, role, from, look)      # between the seats, seen (List 15, 9)


func from_seat(p: PlayerRig) -> void:
	if p.seat == null or p.vehicle != c:
		return
	var way := _heading() + p._seat_yaw - VanMirrors.aside(p)
	var led := VanMirrors.driving(p) if p.climb == null else 0.0
	var role := p.seat_role
	var from := p.climb._eye if p.climb != null and p.climb._eye.is_finite() else p.seat.global_position + p.seat.global_basis.y * PlayerRig.SEATED_EYE
	p.through = true
	p.exit_vehicle()
	p.through = false
	p.yaw = way
	enter(p, Vector3(0, FLOOR_Y, -0.55), from)
	SeatClimb.back(p, c, role, from)
	if p.climb != null:              # the climb brings the eyes over, not the short glide
		p.climb.led = led
		riders[p].eye = Vector3.ZERO
		riders[p].was = Vector3.ZERO
		riders[p].ease = null


## Where the eyes of somebody in here are now (world), also halfway through climbing over.
func _eyes(p: PlayerRig) -> Vector3:
	if p.climb != null and p.climb._eye.is_finite():
		return p.climb._eye
	var r: Dictionary = riders[p]
	var body := c._body_root.global_transform.orthonormalized()
	return body * ((r.at as Vector3) + (r.eye as Vector3)) + _stance(body, (r.at as Vector3).z) * (Vector3.UP * p.eye_height)


## How somebody at `z` stands: with the van's floor inside, upright towards the open doors, as they do outside. So the
## view does not tip at the edge of a van on a slope.
func _stance(body: Transform3D, z: float) -> Basis:
	var k := smoothstep(1.9, EDGE, z) * maxf(c.back_doors.u, smoothstep(SHUT_Z, EDGE, z))
	if k <= 0.0 or body.basis.y.y < 0.8:
		return body.basis
	return body.basis.slerp(Basis(Vector3.UP, body.basis.get_euler().y), k)


## `from`: where their eyes were (world), so the view glides in from there. `exact`: `at` as it is, not down on the floor.
func enter(p: PlayerRig, at: Vector3, from := Vector3.INF, exact := false) -> void:
	var body := c._body_root.global_transform.orthonormalized()
	if not exact:
		at.y = FLOOR_Y
	var up := _stance(body, at.z) * (Vector3.UP * p.eye_height)
	var eye := body.affine_inverse() * ((from if from.is_finite() else p.global_position + Vector3.UP * p.eye_height) - up) - at
	var hand := Node3D.new()
	hand.name = "RiderHand%d" % p.index
	c._body_root.add_child(hand)
	eye = Vector3.ZERO if exact else eye.limit_length(1.6)
	# way / out: over the sill, in and out; vel: how they move in here; leap: jumping out; ease: see _ease
	riders[p] = {"at": at, "last": at, "heading": _heading(), "set": Vector3.INF, "eye": eye, "was": eye, "turn": 0.0, "turn_was": 0.0,
		"ease": {"t": 0.0, "eye": eye, "turn": 0.0} if eye != Vector3.ZERO else null, "way": null, "out": null, "leap": false, "vel": Vector3.ZERO,
		"hand": hand, "item": null, "chair": -1, "sat": -1, "stood": -1}
	_press.erase(p)
	p.inside = self
	(p.get_node("Collider") as CollisionShape3D).disabled = true
	p.ray.collision_mask = INNER
	p._plan_vel = Vector2.ZERO
	p._shove = Vector3.ZERO
	take_in_hand(p)
	_put(p, riders[p])
	if not exact:
		p.reset_physics_interpolation()


## Out of the ride, wherever the caller puts them next.
func leave(p: PlayerRig) -> void:
	var r: Dictionary = riders.get(p, {})
	riders.erase(p)
	if not r.is_empty() and (r.chair >= 0 or r.ease != null):
		p._set_seated_pose(false)
		p._mesh_root.transform = Transform3D.IDENTITY
	p.inside = null
	(p.get_node("Collider") as CollisionShape3D).disabled = false
	_past(p)
	p.ray.collision_mask = 1 | 4 | 8 | Carryable.LAYER
	p.velocity = c.linear_velocity
	if r.is_empty():
		return
	var it: Variant = r.item
	if is_instance_valid(it) and it.stowed_in == null and it.get_parent() == r.hand:
		_to_world(it)
	(r.hand as Node3D).queue_free()


## For the physics their body is still in here for one tick, going to its new place at 150 m/s: it threw the van off at
## 47 m/s and the van knocked them down. Until it is there they touch nothing of the van.
func _past(p: PlayerRig) -> void:
	p.add_collision_exception_with(c)
	for k in 3:
		await get_tree().physics_frame
	if is_instance_valid(p):
		p.remove_collision_exception_with(c)


## Put out behind the van at once: a menu jump, a load. Walking out is `_falling`.
func step_out(p: PlayerRig) -> void:
	var turn := Basis(Vector3.UP, c.global_basis.get_euler().y)
	var feet := Vector3.INF
	for z: float in [3.75, 4.6]:
		if feet == Vector3.INF:
			feet = c._room_at(turn, Vector3(0, 0, z), 1.6)
	if feet == Vector3.INF:
		feet = c.exit_transform_for("passenger").origin
	leave(p)
	p.global_transform = Transform3D(Basis(Vector3.UP, p.yaw), feet + Vector3.UP * 0.05)
	p.velocity = c.linear_velocity
	p.reset_physics_interpolation()
	if p.held != null:
		p.held.global_position = p.hold_point(p.held)
		p.held.linear_velocity = Vector3.ZERO
		p.held.reset_physics_interpolation()
	Sfx.play3d("step_wood", p.global_position, -4.0)


# --- each tick ----------------------------------------------------------------------

func _heading() -> float:
	return c._body_root.global_basis.orthonormalized().get_euler().y


## The rider's own step (PlayerRig._physics_process), in the van's frame.
func walk(p: PlayerRig, delta: float) -> void:
	var r: Dictionary = riders[p]
	if (r.set as Vector3).is_finite() and p.global_position.distance_to(r.set) > 0.05:
		leave(p)                 # somebody put them elsewhere: a bookmark, a load, a creature
		return
	var turned := wrapf(_heading() - float(r.heading), -PI, PI)
	r.heading = _heading()
	p.yaw = wrapf(p.yaw + turned, -PI, PI)
	if r.chair >= 0:
		_sitting(p, r, delta)
		return
	_come(p, r, delta)
	r.last = r.at
	if r.way != null:
		_climbing(p, r, delta)
		_put(p, r)
		return
	if r.out != null:
		_falling(p, r, delta)
		return
	p.crouching = p.dev.held("crouch")
	p.velocity = r.vel               # the legs go by the steps in here, not by the van's speed
	p._pose_avatar(delta)
	p.eye_height = lerpf(p.eye_height, (PlayerRig.CROUCH_HEIGHT if p.crouching else PlayerRig.STAND_HEIGHT) - 0.16, 1.0 - pow(0.001, delta))
	var mv := p.movement_input() * (0.4 if p.map_open else 1.0)
	if p.plan_open:
		mv = Vector2.ZERO
	var at: Vector3 = r.at
	var speed := PlayerRig.CROUCH if p.crouching or p.phone_open else PlayerRig.WALK * 0.7
	if p.held != null:
		speed *= p.held.speed_factor()
	if _over_something(at):
		speed *= 0.6                 # stepping over what lies there
	var step := Basis(Vector3.UP, p.yaw - _heading()) * Vector3(mv.x, 0, -mv.y).limit_length(1.0) * speed
	var way_out: bool = c.back_doors.u > 0.6 and c.linear_velocity.length() < PlayerRig.EXIT_MAX_SPEED
	if way_out and at.z > 1.7 and p.dev.just_pressed("jump") and not p.map_open and not p.plan_open:
		var look := Basis(Vector3.UP, p.yaw - _heading()) * Vector3(0, 0, -1)
		r.leap = step.z > 0.5 or (look.z > 0.5 and step.z > -0.5)
	r.leap = r.leap and way_out
	if r.leap:                       # a run up of a step, and off the edge
		step = Vector3(clampf(step.x, -1.0, 1.0), 0, PlayerRig.WALK)
	p._plan_vel = p._plan_vel.move_toward(Vector2(step.x, step.z), 60.0 * delta)
	var to := at + Vector3(p._plan_vel.x, 0, p._plan_vel.y) * delta
	var back: float = SHUT_Z if c.back_doors.u <= 0.6 else (EDGE + 1.0 if way_out and (to.z <= EDGE - 0.1 or _clear_behind(p, to.x)) else EDGE - 0.1)
	if to.z > EDGE and back > EDGE:
		if Plant.on("van_teleport"):
			step_out(p)
			return
		r.out = Vector3(p._plan_vel.x, PlayerRig.JUMP_VELOCITY * 0.55 if r.leap else 0.0, maxf(p._plan_vel.y, 1.8))
		_falling(p, r, delta)
		return
	if to.z > back:
		r.leap = false
	to = _nearest(Vector3(to.x, at.y, minf(to.z, back)))
	# never more than a step at once, whatever pushes them (a door falling shut, a pile set down at their feet)
	r.at = at + (to - at).limit_length(maxf(p._plan_vel.length(), 1.6) * delta)
	r.vel = ((r.at as Vector3) - at) / delta
	var going := (r.at as Vector3).distance_to(at) / delta
	if going > 0.4:
		var was := sin(p.bob_t)
		p.bob_t += delta * going * 1.55
		p.bob_offset = Vector3(cos(p.bob_t) * 0.010, absf(sin(p.bob_t)) * 0.018, 0)
		if was * sin(p.bob_t) < 0.0:
			Sfx.play3d("step_wood", p.global_position, -12.0)
	else:
		p.bob_offset = p.bob_offset.lerp(Vector3.ZERO, 0.12)
	p.cam_roll = lerpf(p.cam_roll, 0.0, 0.12)
	_put(p, r)
	if p.dev.just_pressed("flashlight"):
		p.toggle_flashlight()


## In a chair: they look about; F or a step gets them up.
func _sitting(p: PlayerRig, r: Dictionary, delta: float) -> void:
	r.last = r.at
	_come(p, r, delta)
	p.cam_roll = lerpf(p.cam_roll, 0.0, 0.12)
	var free: bool = not p.map_open and not p.phone_open and not p.plan_open and not p.journal_open and r.sat != Engine.get_physics_frames()
	if free and (p.dev.just_pressed("enter") or p.movement_input().length() > 0.6 or p.dev.just_pressed("jump")):
		stand(p)
		return
	p.yaw = float(r.heading) + CHAIR_YAW + clampf(wrapf(p.yaw - float(r.heading) - CHAIR_YAW, -PI, PI), -CHAIR_LOOK, CHAIR_LOOK)
	_put(p, r)
	if r.ease == null:
		p.body.look(p.pitch, wrapf(p.yaw - float(r.heading) - CHAIR_YAW, -PI, PI))
	if p.dev.just_pressed("flashlight"):
		p.toggle_flashlight()


func _put(p: PlayerRig, r: Dictionary) -> void:
	var body := c._body_root.global_transform.orthonormalized()
	var turned := p.yaw - float(r.heading)
	var facing: float = CHAIR_YAW if r.chair >= 0 else turned
	p.global_transform = Transform3D(_stance(body, (r.at as Vector3).z) * Basis(Vector3.UP, facing), body * (r.at as Vector3))
	r.set = p.global_position
	p.velocity = c.linear_velocity
	p.head.position = Vector3(0, p.eye_height, 0)
	p.head.rotation = Vector3(p.pitch, turned - facing, 0)
	_show(p, r)
	p.ray.force_raycast_update()
	var it: Variant = r.item
	if is_instance_valid(it) and p.held == it and it.get_parent() == r.hand:
		var h: Node3D = r.hand
		it.transform = Transform3D.IDENTITY      # whoever handed it over (Camper._take_from) may have moved it
		var l: Vector3 = body.affine_inverse() * (it._hold_target(p) as Vector3)
		var out := smoothstep(2.7, 3.2, l.z)      # past the opening there are no walls round it
		var wide := lerpf(0.85, 2.0, out)
		var low := minf(FLOOR_Y + 0.02, (r.at as Vector3).y + 0.3) if out > 0.0 else FLOOR_Y + 0.02
		h.transform = Transform3D(it._hold_basis(p.yaw - float(r.heading)), Vector3(clampf(l.x, -wide, wide), clampf(l.y, low, 2.4 + out), clampf(l.z, -1.0, 2.75 if c.back_doors.u <= 0.6 else 6.0)))


## The eyes this frame: the van's drawn place, so they never shake against it.
func eye(p: PlayerRig) -> Transform3D:
	var r: Dictionary = riders[p]
	var f := Engine.get_physics_interpolation_fraction()
	var at := (r.last as Vector3).lerp(r.at, f) + (r.was as Vector3).lerp(r.eye, f)
	var body := c._body_root.get_global_transform_interpolated().orthonormalized()
	var stance := _stance(body, (r.last as Vector3).lerp(r.at, f).z)
	return Transform3D(stance * Basis.from_euler(Vector3(p.pitch, p.yaw - float(r.heading) + lerpf(r.turn_was, r.turn, f), 0)),
		body * at + stance * (Vector3.UP * p.eye_height + p.bob_offset))


## The place nearest to `at` where a person can stand in here: off the walls, the furniture and high piles, sliding along them.
func _nearest(at: Vector3) -> Vector3:
	var room := WALLS.grow_individual(-BODY, -BODY, -BODY, 0.0)
	var all := THINGS.duplicate()
	for e: Array in _lying:
		if c.stowed_item(e[0]) == null or (e[2] as Vector3).y > FLOOR_Y + TALL:
			continue
		var b := _pile(e)
		if b.end.y > FLOOR_Y + TALL:
			all.append(Rect2(b.position.x, b.position.z, b.size.x, b.size.z))
	var q := Vector2(at.x, at.z)
	for k in 4:
		q = q.clamp(room.position, room.end)
		var ok := true
		for t: Rect2 in all:
			var near := q.clamp(t.position, t.end)
			var d := q.distance_to(near)
			if d >= BODY - 0.001:
				continue
			ok = false
			if d > 0.001:
				q = near + (q - near) / d * BODY
			else:                        # in the middle of it: out to the aisle
				q.x = t.end.x + BODY if t.get_center().x < 0.0 else t.position.x - BODY
		if ok:
			break
	return Vector3(q.x, FLOOR_Y, q.y)


## The thing and what stands on it.
func _pile(e: Array) -> AABB:
	var b := places.box_of(e)
	for o: Array in _lying:
		if o != e and c.stowed_item(o[0]) != null:
			var on := places.box_of(o)
			if on.position.y > b.position.y and on.position.y < b.end.y + 0.03 and on.grow(0.01).intersects(b):
				b = b.merge(on)
	return b


func _over_something(at: Vector3) -> bool:
	for e: Array in _lying:
		if (e[2] as Vector3).y < FLOOR_Y + 0.05 and c.stowed_item(e[0]) != null:
			var b := places.box_of(e).grow(0.10)
			if at.x > b.position.x and at.x < b.end.x and at.z > b.position.z and at.z < b.end.z:
				return true
	return false


## Walking against the sill, or coming at it through the air: up and in.
func _at_the_sill(p: PlayerRig, l: Vector3, delta: float) -> bool:
	var plan := c._body_root.global_basis.orthonormalized().inverse() * Vector3(p._plan_vel.x, 0, p._plan_vel.y)
	var lean := absf(c._body_root.global_basis.z.normalized().y) * 1.4
	if l.z < 2.7 or l.z > TOUCH + 0.06 + lean or absf(l.x) > 0.85 or l.y < -0.7 or l.y > 1.6 or plan.z > -1.0 or absf(plan.x) > -plan.z * 1.6 \
			or not _may(p) or p.map_open or p.plan_open or (p.held != null and p.held.two_handed):
		_press.erase(p)
		return false
	_press[p] = float(_press.get(p, 0.0)) + delta
	if p.is_on_floor() and float(_press[p]) < PRESS:
		return false
	_climb_in(p, false)
	return true


func _physics_process(delta: float) -> void:
	var opened: bool = c.back_doors.u > 0.6
	places.reach(opened)
	if c.bench_by == null:           # Naresh gets the chair nobody sits in
		c.bench.position = CHAIRS[0] if sitter(1) != null else CHAIRS[1]
	for n in get_tree().get_nodes_in_group("player"):
		var p := n as PlayerRig
		if p == null or p.dev == null or p.net_predict:
			continue
		if riders.has(p):
			if p.taken_hold > 0.0 or p.knocked_t > 0.0 or p.swimming or p.bench != null or p.crane != null:
				leave(p)
			else:
				_let_go(p)
		elif p.seat == null and p.bench == null and p.crane == null and p.ladder == null and p.knocked_t <= 0.0 and p.taken_hold <= 0.0 and not p.swimming:
			var l := c._body_root.global_transform.affine_inverse() * p.global_position
			if _at_the_sill(p, l, delta):
				continue
			if absf(l.x) < 0.8 and l.z > -0.9 and l.z < 2.7 and l.y > 0.55 and l.y < 1.5:      # loaded, or put here
				enter(p, _nearest(l))
	for e: Array in _lying.duplicate():
		if c.stowed_item(e[0]) == null:
			_lying.erase(e)
			(e[0] as Node).queue_free()
			(e[1] as Node).queue_free()
			places.settle()


# --- things in the hand and on the floor -----------------------------------------------

## Called as soon as they pick something up: not one tick of it as a solid body inside the hull.
func take_in_hand(p: PlayerRig) -> void:
	var r: Dictionary = riders.get(p, {})
	var it := p.held
	if r.is_empty() or it == null or r.item == it:
		return
	r.item = it
	it.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	it.freeze = true
	it.collision_layer = 0
	it.collision_mask = 0
	it.reparent(r.hand, false)
	it.transform = Transform3D.IDENTITY
	it.process_mode = Node.PROCESS_MODE_DISABLED
	it.reset_physics_interpolation()


func _to_world(it: Carryable) -> void:
	var xf := it.global_transform
	it.process_mode = Node.PROCESS_MODE_INHERIT
	it.reparent(get_tree().get_first_node_in_group("world_root"), false)
	it.global_transform = xf
	it.freeze = false
	if not (it.small and not it.holders.is_empty()):      # a small thing in the hand touches nothing
		it._solid()
	it.reset_physics_interpolation()


## Dropped in here, it lies on the floor in front of them; thrown, it flies (Carryable.throw_from has said how fast).
func _let_go(p: PlayerRig) -> void:
	var r: Dictionary = riders[p]
	var it: Variant = r.item
	if p.held != null:
		take_in_hand(p)
		return
	r.item = null
	if is_instance_valid(it) and not it.is_queued_for_deletion() and it.stowed_in == null and it.holders.is_empty() and it.get_parent() == r.hand:
		if it._thrown and not Plant.on("van_box"):
			var v: Vector3 = it.linear_velocity
			var spin: Vector3 = it.angular_velocity
			_to_world(it)
			it.global_position = it._reach(p, p.head.global_position, it.global_position + it._middle) - it._middle      # not out of the far side of a wall
			it.linear_velocity = v
			it.angular_velocity = spin
			it.reset_physics_interpolation()
			c.shell.watch(it)
			return
		if (r.at as Vector3).z > EDGE:   # let go on the way over the sill, outside
			_to_world(it)
			it.linear_velocity = c.linear_velocity
			return
		var ahead := Basis(Vector3.UP, p.yaw - float(r.heading)) * Vector3(0, 0, -0.5)
		lay(it, _nearest((r.at as Vector3) + ahead))


## On the floor near `at`, beside what lies there.
func lay(it: Carryable, at: Vector3) -> void:
	at.y = FLOOR_Y
	var free := places.near(it, at, 0.0)
	lay_at(it, free.get("at", at), free.get("yaw", 0.0))


## Its foot stands at `at` (body frame).
func lay_at(it: Carryable, at: Vector3, yaw: float) -> void:
	var slot := Node3D.new()
	slot.name = FALLEN
	c._body_root.add_child(slot, true)
	it.stow(slot)
	var size := VanPlaces.size_of(it, yaw).size
	var a := Build.interact_area(Vector3(maxf(size.x, 0.16), maxf(size.y, 0.10), maxf(size.z, 0.16)), Vector3.ZERO, "", func(p): c._take_from(p, slot), "FloorThing")
	places.wire(a)
	a.collision_layer = 4 | INNER
	a.set_meta("prompt_fn", func(_p) -> String:
		var on := c.stowed_item(slot)
		return "Pick up " + on.label() if on != null else "")
	c._body_root.add_child(a)
	for n in get_tree().get_nodes_in_group("player"):
		if (n as PlayerRig).seat != null:
			(n as PlayerRig).ray.add_exception(a)
	var e := [slot, a, at, yaw]
	_lying.append(e)
	move(e, at)


func move(e: Array, at: Vector3) -> void:
	e[2] = at
	var it := c.stowed_item(e[0])
	var own := VanPlaces.size_of(it, e[3])
	var mid := own.get_center()
	(e[0] as Node3D).transform = Transform3D(Basis(Vector3.UP, e[3]) * VanPlaces.lies_of(it), at - Vector3(mid.x, own.position.y - 0.003, mid.z))
	(e[1] as Node3D).position = at + Vector3.UP * maxf(own.size.y, 0.10) * 0.5
	it.reset_physics_interpolation()


## For a save: "floor:x:z:y:turned" of a thing put down in here (before List 14 only x and z).
func place_of(it: Carryable) -> String:
	for e: Array in _lying:
		if it.stowed_in == e[0]:
			var at: Vector3 = e[2]
			var q := VanPlaces.lies_of(it).get_rotation_quaternion()
			return "floor:%.3f:%.3f:%.3f:%.3f" % [at.x, at.z, at.y, e[3]] + (":%.4f:%.4f:%.4f:%.4f" % [q.x, q.y, q.z, q.w] if it.has_meta(VanPlaces.LIES) else "")
	for p in riders:
		if riders[p].item == it and it.stowed_in == null and p.held == it:
			return "floor:%.2f:%.2f" % [riders[p].at.x, riders[p].at.z]
	return ""


func put(it: Carryable, where: String) -> void:
	var w := where.split(":")
	if w.size() > 8:                 # as it came to rest (VanShell)
		it.set_meta(VanPlaces.LIES, Basis(Quaternion(float(w[5]), float(w[6]), float(w[7]), float(w[8])).normalized()))
	if w.size() > 4:
		lay_at(it, Vector3(float(w[1]), float(w[3]), float(w[2])), float(w[4]))
		return
	lay(it, _nearest(Vector3(float(w[1]), FLOOR_Y, float(w[2]))))
