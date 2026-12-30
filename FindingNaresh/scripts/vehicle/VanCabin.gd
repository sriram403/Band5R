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
var _step_in: Area3D
var _lying: Array = []           ## [slot, area] of things put down in here


func setup(van: Camper) -> void:
	c = van
	name = "Cabin"
	process_physics_priority = -10      # before the players: put in here by a load, they are taken up before the hull pushes them out
	_step_in = Build.interact_area(Vector3(0.82, 1.6, 0.12), Vector3(0, 1.62, 2.30), "Step into the van", step_in, "BackStepIn")
	_step_in.collision_layer = 0
	_step_in.set_meta("held_blocked_fn", func(_p, item) -> String:
		return "Too big to climb in with: it goes in from out here" if item.two_handed else "")
	_step_in.set_meta("held_prompt_fn", func(_p, _i) -> String: return "Step into the van")
	_step_in.set_meta("held_action", func(p, _i, _dt: float, first: bool):
		if first:
			step_in(p))
	c._body_root.add_child(_step_in)
	for role: String in ["driver", "passenger"]:
		var s := -1.0 if role == "driver" else 1.0
		var a := Build.interact_area(Vector3(0.60, 1.0, 0.16), Vector3(s * 0.62, 1.66, -1.10), "", func(p): to_seat(p, role), "ToSeat_" + role)
		a.collision_layer = INNER
		var free := func() -> bool: return (c.driver if role == "driver" else c.passenger) == null
		var words := "Climb into the %s seat" % ("driver's" if role == "driver" else "passenger")
		a.set_meta("prompt_fn", func(_p) -> String: return words)
		a.set_meta("blocked_fn", func(_p) -> String: return "" if free.call() else "Somebody sits there")
		a.set_meta("held_blocked_fn", func(_p, _i) -> String: return "Put it away first, then climb over" if free.call() else "Somebody sits there")
		c._body_root.add_child(a)
	back_way = Build.interact_area(Vector3(0.55, 0.95, 0.25), Vector3(0, 1.75, -1.50), "Climb into the back", from_seat, "BackWay")
	c._body_root.add_child(back_way)


# --- in and out ---------------------------------------------------------------------

func step_in(p: PlayerRig) -> void:
	if p.seat == null and p.inside == null and (p.held == null or not p.held.two_handed):
		enter(p, Vector3(0, FLOOR_Y, 2.45))
		Sfx.play3d("step_wood", p.global_position, -2.0)


func to_seat(p: PlayerRig, role: String) -> void:
	if (c.driver if role == "driver" else c.passenger) != null or p.held != null:
		return
	leave(p)
	p.through = true
	p.enter_seat(c, c.seat_nodes[role], role)
	p.through = false


func from_seat(p: PlayerRig) -> void:
	if p.seat == null or p.vehicle != c:
		return
	var way := _heading() + p._seat_yaw
	var eye := p.seat.global_position + p.seat.global_basis.y * PlayerRig.SEATED_EYE
	p.through = true
	p.exit_vehicle()
	p.through = false
	p.yaw = way
	enter(p, Vector3(0, FLOOR_Y, -0.55), eye)


## `from`: where their eyes were (world), so the view glides in from there.
func enter(p: PlayerRig, at: Vector3, from := Vector3.INF) -> void:
	var eye := c._body_root.global_transform.affine_inverse() * (from if from.is_finite() else p.global_position + Vector3.UP * p.eye_height)
	at.y = FLOOR_Y
	var hand := Node3D.new()
	hand.name = "RiderHand%d" % p.index
	c._body_root.add_child(hand)
	riders[p] = {"at": at, "last": at, "heading": _heading(), "set": Vector3.INF, "eye": (eye - at - Vector3.UP * p.eye_height).limit_length(1.6),
		"was": Vector3.ZERO, "hand": hand, "item": null}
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


func _put(p: PlayerRig, r: Dictionary) -> void:
	var body := c._body_root.global_transform.orthonormalized()
	p.global_transform = body * Transform3D(Basis(Vector3.UP, p.yaw - float(r.heading)), r.at)
	r.set = p.global_position
	p.velocity = c.linear_velocity
	p.head.position = Vector3(0, p.eye_height, 0)
	p.head.rotation = Vector3(p.pitch, 0, 0)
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
	_step_in.collision_layer = 0      # Space jumps in (Hands.open_back), no button (List 14, 27)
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


## Dropped or thrown in here, it lies on the floor in front of them.
func _let_go(p: PlayerRig) -> void:
	var r: Dictionary = riders[p]
	var it: Variant = r.item
	if p.held != null:
		take_in_hand(p)
		return
	r.item = null
	if is_instance_valid(it) and not it.is_queued_for_deletion() and it.stowed_in == null and it.holders.is_empty() and it.get_parent() == r.hand:
		var ahead := Basis(Vector3.UP, p.yaw - float(r.heading)) * Vector3(0, 0, -0.5)
		lay(it, _nearest((r.at as Vector3) + ahead))


func lay(it: Carryable, at: Vector3) -> void:
	var slot := Node3D.new()
	slot.name = FALLEN
	var base := at.y if at.y > FLOOR_Y + 0.2 else FLOOR_Y      # on the table, or on the floor
	slot.set_meta("base", base)
	slot.position = Vector3(at.x, base + (0.11 if it.kind == "brake_kit" else 0.44 if it is SpareWheel else 0.02), at.z)
	c._body_root.add_child(slot, true)
	it.stow(slot)
	var a := Build.interact_area(Vector3(0.42, 0.45, 0.42), Vector3(at.x, base + 0.22, at.z), "", func(p): c._take_from(p, slot), "FloorThing")
	a.collision_layer = 4 | INNER
	a.set_meta("prompt_fn", func(_p) -> String:
		var on := c.stowed_item(slot)
		return "Pick up " + on.label() if on != null else "")
	c._body_root.add_child(a)
	for n in get_tree().get_nodes_in_group("player"):
		if (n as PlayerRig).seat != null:
			(n as PlayerRig).ray.add_exception(a)
	_lying.append([slot, a])


## For a save: "floor:x:z" of a thing lying in here.
func place_of(it: Carryable) -> String:
	for e: Array in _lying:
		if it.stowed_in == e[0]:
			var s := e[0] as Node3D
			var base: float = s.get_meta("base", FLOOR_Y)
			return "floor:%.2f:%.2f" % [s.position.x, s.position.z] + (":%.3f" % base if base > FLOOR_Y + 0.2 else "")
	for p in riders:
		if riders[p].item == it and it.stowed_in == null and p.held == it:
			return "floor:%.2f:%.2f" % [riders[p].at.x, riders[p].at.z]
	return ""


func put(it: Carryable, where: String) -> void:
	var w := where.split(":")
	if w.size() > 3:                 # it stood on the table
		lay(it, Vector3(float(w[1]), float(w[3]), float(w[2])))
		return
	lay(it, _nearest(Vector3(float(w[1]), FLOOR_Y, float(w[2]))))
