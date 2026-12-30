class_name VanCabin
extends Node
## Walking about in the back of the van, also while the partner drives. Like a seat, the rider is out of the physics:
## the place is kept in the van's own frame (`at`), so no bend, bump or crash can shake them or the van. The feet stay
## in FLOOR, a few overlapping rectangles. What they hold rides along out of the physics too (`hand`).

const INNER := 1 << 14           ## physics layer of everything that can be reached in here
const FLOOR_Y := 0.78            ## body frame
const FLOOR: Array[Rect2] = [Rect2(-0.20, 1.9, 0.40, 0.74), Rect2(-0.26, 0.7, 0.56, 1.4), Rect2(-0.50, -0.70, 1.0, 1.5)]      ## x, z
const DOORWAY := 2.60            ## z from which walking on goes out of the open doors
const EASE := 9.0                ## how fast the eyes come along after a step in or out of a seat
const FALLEN := "FloorPlace"

var c: Camper
var riders := {}                 ## PlayerRig -> {at, last, heading, set, eye, hand, item}
var back_way: Area3D             ## between the seats, for whoever sits in one
var places: VanPlaces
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

## At the open back, near enough to jump in, looking that way (Space, List 14, 27).
func can_jump_in(p: PlayerRig) -> bool:
	if p.seat != null or p.inside != null or p.bench != null or p.ladder != null or p.knocked_t > 0.0 or p.swimming or c.back_doors.u < 0.6:
		return false
	if p.held != null and p.held.two_handed:
		return false
	var l := c._body_root.global_transform.affine_inverse() * p.global_position
	var ahead := Basis(Vector3.UP, p.yaw - _heading()) * Vector3(0, 0, -1)
	return absf(l.x) < 0.95 and l.z > 2.7 and l.z < 4.7 and l.y > -0.9 and l.y < 1.6 and ahead.z < -0.5 \
		and c.linear_velocity.length() < PlayerRig.EXIT_MAX_SPEED


func jump_in(p: PlayerRig) -> bool:
	if not can_jump_in(p):
		return false
	step_in(p)
	c.apply_impulse(Vector3.DOWN * 500.0, c.global_basis.z * 2.6)      # the van dips as they land
	return true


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
	var eye_at: Vector3 = (r.at as Vector3) + Vector3.UP * p.eye_height + (r.eye as Vector3)
	r.chair = i
	r.at = CHAIRS[i]
	r.last = r.at
	r.sat = Engine.get_physics_frames()
	p.eye_height = PlayerRig.SEATED_EYE
	r.eye = eye_at - (r.at as Vector3) - Vector3.UP * p.eye_height
	r.was = r.eye
	p.crouching = false
	p._plan_vel = Vector2.ZERO
	p.bob_offset = Vector3.ZERO
	p._set_seated_pose(true)
	_put(p, r)
	p.reset_physics_interpolation()
	Sfx.play3d("hit_soft", p.global_position, -10.0)


func stand(p: PlayerRig) -> void:
	var r: Dictionary = riders.get(p, {})
	if r.is_empty() or r.chair < 0:
		return
	var eye_at: Vector3 = (r.at as Vector3) + Vector3.UP * p.eye_height
	r.at = Vector3(0.10, FLOOR_Y, CHAIRS[r.chair].z)
	r.last = r.at
	r.chair = -1
	r.stood = Engine.get_physics_frames()
	p._set_seated_pose(false)
	p.eye_height = PlayerRig.STAND_HEIGHT - 0.16
	r.eye = eye_at - (r.at as Vector3) - Vector3.UP * p.eye_height
	r.was = r.eye
	_put(p, r)
	p.reset_physics_interpolation()
	Sfx.play3d("step_wood", p.global_position, -8.0)


func step_in(p: PlayerRig) -> void:
	if p.seat == null and p.inside == null and (p.held == null or not p.held.two_handed):
		enter(p, Vector3(0, FLOOR_Y, 2.45))
		Sfx.play3d("step_wood", p.global_position, -2.0)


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
	var way := _heading() + p._seat_yaw
	var role := p.seat_role
	var from := p.climb._eye if p.climb != null and p.climb._eye.is_finite() else p.seat.global_position + p.seat.global_basis.y * PlayerRig.SEATED_EYE
	p.through = true
	p.exit_vehicle()
	p.through = false
	p.yaw = way
	enter(p, Vector3(0, FLOOR_Y, -0.55), from)
	SeatClimb.back(p, c, role, from)
	if p.climb != null:              # the climb brings the eyes over, not the short glide
		riders[p].eye = Vector3.ZERO
		riders[p].was = Vector3.ZERO


## Where the eyes of somebody in here are now (world), also halfway through climbing over.
func _eyes(p: PlayerRig) -> Vector3:
	if p.climb != null and p.climb._eye.is_finite():
		return p.climb._eye
	var r: Dictionary = riders[p]
	return c._body_root.global_transform.orthonormalized() * ((r.at as Vector3) + (r.eye as Vector3) + Vector3.UP * p.eye_height)


## `from`: where their eyes were (world), so the view glides in from there.
func enter(p: PlayerRig, at: Vector3, from := Vector3.INF) -> void:
	var eye := c._body_root.global_transform.affine_inverse() * (from if from.is_finite() else p.global_position + Vector3.UP * p.eye_height)
	at.y = FLOOR_Y
	var hand := Node3D.new()
	hand.name = "RiderHand%d" % p.index
	c._body_root.add_child(hand)
	riders[p] = {"at": at, "last": at, "heading": _heading(), "set": Vector3.INF, "eye": (eye - at - Vector3.UP * p.eye_height).limit_length(1.6),
		"was": Vector3.ZERO, "hand": hand, "item": null, "chair": -1, "sat": -1, "stood": -1}
	riders[p].was = riders[p].eye
	p.inside = self
	(p.get_node("Collider") as CollisionShape3D).disabled = true
	p.ray.collision_mask = INNER
	p._plan_vel = Vector2.ZERO
	p._shove = Vector3.ZERO
	take_in_hand(p)
	_put(p, riders[p])
	p.reset_physics_interpolation()


## Out of the ride, wherever the caller puts them next.
func leave(p: PlayerRig) -> void:
	var r: Dictionary = riders.get(p, {})
	riders.erase(p)
	if not r.is_empty() and r.chair >= 0:
		p._set_seated_pose(false)
	p.inside = null
	(p.get_node("Collider") as CollisionShape3D).disabled = false
	p.ray.collision_mask = 1 | 4 | 8 | Carryable.LAYER
	p.velocity = c.linear_velocity
	if r.is_empty():
		return
	var it: Variant = r.item
	if is_instance_valid(it) and it.stowed_in == null and it.get_parent() == r.hand:
		_to_world(it)
	(r.hand as Node3D).queue_free()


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
	p.crouching = p.dev.held("crouch")
	p._pose_avatar(delta)
	p.eye_height = lerpf(p.eye_height, (PlayerRig.CROUCH_HEIGHT if p.crouching else PlayerRig.STAND_HEIGHT) - 0.16, 1.0 - pow(0.001, delta))
	var mv := p.movement_input() * (0.4 if p.map_open else 1.0)
	if p.plan_open:
		mv = Vector2.ZERO
	var speed := PlayerRig.CROUCH if p.crouching or p.phone_open else PlayerRig.WALK * 0.7
	if p.held != null:
		speed *= p.held.speed_factor()
	var step := Basis(Vector3.UP, p.yaw - _heading()) * Vector3(mv.x, 0, -mv.y).limit_length(1.0) * speed
	p._plan_vel = p._plan_vel.move_toward(Vector2(step.x, step.z), 60.0 * delta)
	var at: Vector3 = r.at
	r.last = at
	if p._plan_vel.y > 0.5 and at.z > DOORWAY and c.back_doors.u > 0.6 and c.linear_velocity.length() < PlayerRig.EXIT_MAX_SPEED:
		step_out(p)
		return
	var to := at + Vector3(p._plan_vel.x, 0, p._plan_vel.y) * delta
	for q: Vector3 in [to, Vector3(to.x, at.y, at.z), Vector3(at.x, at.y, to.z), at]:
		if _free(q):
			to = q
			break
	r.at = to if _free(to) else _nearest(to)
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
	r.was = r.eye
	r.eye = (r.eye as Vector3) * exp(-EASE * delta)
	_put(p, r)
	if p.dev.just_pressed("flashlight"):
		p.toggle_flashlight()


## In a chair: they look about; F or a step gets them up.
func _sitting(p: PlayerRig, r: Dictionary, delta: float) -> void:
	r.last = r.at
	r.was = r.eye
	r.eye = (r.eye as Vector3) * exp(-EASE * delta)
	p.cam_roll = lerpf(p.cam_roll, 0.0, 0.12)
	var free: bool = not p.map_open and not p.phone_open and not p.plan_open and not p.journal_open and r.sat != Engine.get_physics_frames()
	if free and (p.dev.just_pressed("enter") or p.movement_input().length() > 0.6 or p.dev.just_pressed("jump")):
		stand(p)
		return
	p.yaw = float(r.heading) + CHAIR_YAW + clampf(wrapf(p.yaw - float(r.heading) - CHAIR_YAW, -PI, PI), -CHAIR_LOOK, CHAIR_LOOK)
	_put(p, r)
	p.body.look(p.pitch, wrapf(p.yaw - float(r.heading) - CHAIR_YAW, -PI, PI))
	if p.dev.just_pressed("flashlight"):
		p.toggle_flashlight()


func _put(p: PlayerRig, r: Dictionary) -> void:
	var body := c._body_root.global_transform.orthonormalized()
	var turned := p.yaw - float(r.heading)
	var facing: float = CHAIR_YAW if r.chair >= 0 else turned
	p.global_transform = body * Transform3D(Basis(Vector3.UP, facing), r.at)
	r.set = p.global_position
	p.velocity = c.linear_velocity
	p.head.position = Vector3(0, p.eye_height, 0)
	p.head.rotation = Vector3(p.pitch, turned - facing, 0)
	p.ray.force_raycast_update()
	var it: Variant = r.item
	if is_instance_valid(it) and p.held == it and it.get_parent() == r.hand:
		var h: Node3D = r.hand
		it.transform = Transform3D.IDENTITY      # whoever handed it over (Camper._take_from) may have moved it
		var l: Vector3 = body.affine_inverse() * (it._hold_target(p) as Vector3)
		h.transform = Transform3D(it._hold_basis(p.yaw - float(r.heading)), Vector3(clampf(l.x, -0.85, 0.85), clampf(l.y, FLOOR_Y + 0.02, 2.4), clampf(l.z, -1.0, 2.75)))


## The eyes this frame: the van's drawn place, so they never shake against it.
func eye(p: PlayerRig) -> Transform3D:
	var r: Dictionary = riders[p]
	var f := Engine.get_physics_interpolation_fraction()
	var at := (r.last as Vector3).lerp(r.at, f) + (r.was as Vector3).lerp(r.eye, f)
	return c._body_root.get_global_transform_interpolated().orthonormalized() \
		* Transform3D(Basis.from_euler(Vector3(p.pitch, p.yaw - float(r.heading), 0)), at + Vector3.UP * p.eye_height + p.bob_offset)


static func _free(at: Vector3) -> bool:
	for f: Rect2 in FLOOR:
		if at.x >= f.position.x and at.x <= f.end.x and at.z >= f.position.y and at.z <= f.end.y:
			return true
	return false


static func _nearest(at: Vector3) -> Vector3:
	var best := Vector3.INF
	for f: Rect2 in FLOOR:
		var q := Vector3(clampf(at.x, f.position.x, f.end.x), FLOOR_Y, clampf(at.z, f.position.y, f.end.y))
		if best == Vector3.INF or q.distance_to(at) < best.distance_to(at):
			best = q
	return best


func _physics_process(_delta: float) -> void:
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
