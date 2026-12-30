class_name Carryable
extends RigidBody3D

## Anything a player can pick up, carry, drop, throw or stow.
##
## A held item stays a real physics body. Every tick it is steered toward a
## hold point in front of its holder, so it still collides with the world and
## cannot be pushed through walls. Weight is felt through how quickly it
## follows (heavy things lag and sag), how far it throws and how much it slows
## the holder down. Two players can hold the same item; big items need both.

const LAYER := 16                ## physics layer for carryables
const SNAG_DISTANCE := 2.4       ## m; further than this from the hold point and the item is let go
const COMING_S := 0.7            ## s a thing just taken has to come to the hand: the reach is longer than SNAG_DISTANCE
const SNAG_DISTANCE_COOP := 3.2  ## m; wider margin when two players carry a heavy item through doorways (#10)

@export var item_name := "item"
@export var kind := "misc"       ## "fuel_can", "coolant", "board", ... used by things that accept items
@export var two_handed := false  ## needs both players to carry at a useful speed

var holders: Array = []          ## PlayerRig list
var stowed_in: Node3D = null     ## storage slot while stowed
var pouring := false             ## tipped spout-down at a filler (set by the holder)
var _last_safe := Transform3D()  ## last place it was seen resting, for the safety net
var _thrown := false             ## thrown and not yet landed: its landing is loud
var _safe_t := 0.0
## A small thing (tape, batteries; set before super._ready()): held up close, in view, and nothing it could
## catch on while it is in the hand (the user, List 5 no. 10 and 12: driven into the desk it lay on, it shook).
var small := false
var in_hand := Vector3(0.15, -0.14, -0.50)   ## where, in the eyes' frame
const DRAWN := 256               ## layer: floors drawn a few cm over the real ground, solid for small things only
const ON_PUDDLE := 0.065         ## m the shape of a small thing in a puddle reaches lower: it lies on the puddle
const SUNK := 0.4                ## m under the river: out of reach from the bank
const SUNK_SEA := 0.9            ## m under the sea, which people wade into
const PUT_CLEAR := 0.6           ## s a small thing put down falls past its holder's body
## Things the way on hangs on: thrown on a roof or a ledge, they turn up again where the thrower stood (List 12).
const NEEDED := ["tape", "coolant", "fuel_can", "batteries", "jack", "wheel_brace", "spare_wheel", "van_wheel", "brake_kit", "flare_gun"]
const LOST_S := 5.0              ## s it lies out of reach before it may come back
var stood := Transform3D()       ## where whoever held it last stood on their feet
var _lost_t := 0.0
var _asked_at := Vector3.INF     ## the resting place _reached was worked out for
var _reached := true
var _above := false              ## it was over the ground a tick ago (not in a tunnel)
var _coming := 0.0               ## s left of COMING_S
var _lift := 0.0                 ## m the drawn road stands over the ground here
var _v_last := 0.0               ## m/s one tick ago, and ...
var _v_in := 0.0                 ## ... the faster of the last two ticks: how hard a contact really was

const MAX_SPEED := 30.0          ## m/s; nothing a player does should go faster


func _ready() -> void:
	add_to_group("carryable")
	collision_layer = LAYER
	collision_mask = 1 | 2 | 8 | LAYER | 64
	continuous_cd = true
	can_sleep = true
	if linear_damp <= 0.0:
		linear_damp = 0.1
	if angular_damp <= 0.0:
		angular_damp = 0.8
	contact_monitor = true
	max_contacts_reported = 2
	body_entered.connect(_on_hit)
	_solid()
	_refresh_prompt()


## 0 for featherweights, 1 for the heaviest thing one person can manage.
func heaviness() -> float:
	return clampf((mass - 2.0) / 28.0, 0.0, 1.0)


## How much a holder is slowed: 1.0 = not at all.
func speed_factor() -> float:
	var share := mass / maxf(1.0, holders.size())
	var f := 1.0 - clampf(share / 45.0, 0.0, 0.5)
	if two_handed and holders.size() < 2:
		f *= 0.45
	return f


## Label for prompts, e.g. "fuel can (full)".
func label() -> String:
	return item_name


func _refresh_prompt() -> void:
	set_meta("prompt", "Pick up " + label())
	set_meta("prompt_fn", func(p) -> String:
		if holders.is_empty():
			return "Pick up " + label()
		if two_handed and holders.size() == 1 and not p in holders:
			return "Help carry " + label()
		return "")
	set_meta("blocked_fn", func() -> String:
		if not holders.is_empty() and not two_handed:
			if holders[0] is Naresh:
				return "Naresh is carrying it"
			return "P%d is carrying it" % (holders[0].index + 1)
		return "")
	set_meta("callback", func(p): p.pick_up(self))


# --- holding -------------------------------------------------------------------

func grab(p) -> void:
	if p in holders:
		return
	_thrown = false
	if stowed_in != null:
		unstow()
	elif freeze:
		freeze = false    # set out in place (e.g. in a drawer) until picked up
	holders.append(p)
	_above = false
	_end_flight()
	_arm = Vector3.INF
	_measure()
	_coming = 0.0 if Plant.on("snag_at_once") else COMING_S
	add_collision_exception_with(p)
	sleeping = false
	if small:
		_stand_on(0.0)
		collision_layer = 0
		collision_mask = 0


func release(p) -> void:
	if not p in holders:
		return
	holders.erase(p)
	if holders.is_empty() and (small or _loose):
		_loose = false
		_solid()
		if small:
			_find_lift()
		if p is PhysicsBody3D:       # it leaves the hand close to the body: past it, not off it
			linear_velocity = p.get_real_velocity().limit_length(3.0) if p is CharacterBody3D else Vector3.ZERO
			_clear_of = p
			_clear_of_t = PUT_CLEAR
			return
	remove_collision_exception_with(p)


func _solid() -> void:
	collision_layer = LAYER
	collision_mask = 1 | 2 | 8 | LAYER | 64 | (DRAWN if small else 0)


## The road is drawn 5-7 cm over the ground things rest on: a thin thing put down there was gone for good
## (List 5 no. 9). Its shape reaches that much lower there, so it lies on the road you see.
func _find_lift() -> void:
	var at := global_position
	var lift := 0.0
	var high := at.y - Landscape.ground(at.x, at.z)
	var on := _lift >= ON_PUDDLE      # raised already: it stays so a little higher up, or it would go up and down at the limit
	if high < (0.45 if on else 0.35):      # on the ground, not on the van's floor
		var d := Landscape.road_distance(at.x, at.z)
		lift = 0.065 if d < Landscape.ROAD_HALF + 0.2 else (0.03 if d < Landscape.ROAD_HALF + Landscape.SHOULDER else 0.0)
		if lift < ON_PUDDLE and (on or high < 0.25) and _in_puddle(at):
			if not on:                       # raised with its shape, or that would reach through the thin ground
				global_position.y += ON_PUDDLE - _lift
				reset_physics_interpolation()
				sleeping = false
			lift = ON_PUDDLE
	_stand_on(lift)


## Under a leaking van the puddle is drawn 5.8 cm over the ground, as high as a roll of tape: off the road it lay under
## it (List 12). Also when the puddle grows round a thing that lies there already.
func _in_puddle(at: Vector3) -> bool:
	var van := get_tree().get_first_node_in_group("camper")
	var damage := van.get_node_or_null("VanDamage") if van != null else null
	if damage == null or Plant.on("puddle_buries"):
		return false
	var spots: MultiMesh = damage.get("_spots")
	for i in spots.instance_count:
		var xf := spots.get_instance_transform(i)
		var to := at - xf.origin
		if absf(to.y) < 0.5 and Vector2(to.x, to.z).length() < xf.basis.x.length() + 0.08:
			return true
	return false


## The ground is a skin without thickness, and a roll of tape is 5 cm: whatever just went through it is
## laid back on top (List 5 no. 9: it fell through the road and was put back in the shop, kilometres off).
func _catch(deep := 0.0) -> void:
	var g := Landscape.ground(global_position.x, global_position.z)
	var y := global_position.y
	if _above and y < g - deep and y > g - 1.0:
		global_position.y = g + _lift + 0.03
		linear_velocity = Vector3(linear_velocity.x * 0.5, 0.0, linear_velocity.z * 0.5)
		reset_physics_interpolation()
	_above = global_position.y >= g - deep


func _stand_on(lift: float) -> void:
	if is_equal_approx(lift, _lift):
		return                       # moved every tick, its shape fell through the thin ground
	_lift = lift
	for c in get_children():
		if c is CollisionShape3D:
			if not c.has_meta("home"):
				c.set_meta("home", (c as CollisionShape3D).position)
			(c as CollisionShape3D).position = (c.get_meta("home") as Vector3) + global_basis.orthonormalized().inverse() * (Vector3.DOWN * lift)


## A thrown thing leaves its thrower's hand from inside their reach: for THROW_CLEAR s it passes through them (job 3,
## found with the shell: a throw's first "hit" was the thrower's own body, which also made a thrown thing's loud
## landing sound at the thrower's feet).
const THROW_CLEAR := 0.3
var _clear_of: Node = null      ## the thrower, passed through for THROW_CLEAR s (Snowball keeps its own `_thrower`)
var _clear_of_t := 0.0
var _thrown_by: Node = null
static var self_hits := 0       ## a thrown thing hitting its own thrower, ever (tests: cw_shell_hits)


static var last_throw_rel := Vector3.ZERO   ## job 4: where the thing was at the throw, in the thrower's own frame (tests)


func throw_from(p, dir: Vector3) -> void:
	if p is Node3D:
		# job 4 (throw_hits_self caught 1 run in 2): log where it leaves from; after a quick turn the held thing still
		# swings round through the thrower's body (behind / inside it: local z > -0.3)
		last_throw_rel = (p as Node3D).global_transform.affine_inverse() * global_position
		print("[carry] %s thrown from %s in the thrower's frame (x right, y up, -z ahead)" % [item_name, last_throw_rel])
	release(p)
	_thrown_by = p
	if freeze and stowed_in == null:
		freeze = false            # a thing set out in place and thrown (by a test or a puzzle) flies
	if p != null and p is PhysicsBody3D and holders.is_empty() and not Plant.on("throw_hits_self"):
		add_collision_exception_with(p)
		_clear_of = p
		_clear_of_t = THROW_CLEAR
	if holders.is_empty() and p is PlayerRig and kind != "rock" and not Plant.on("shell_from_hand"):
		_from_shoulder(p as PlayerRig)
		linear_velocity = _aim(p as PlayerRig, dir.normalized(), throw_speed())
		_start_flight()
	elif holders.is_empty():
		var speed := lerpf(9.0, 3.0, heaviness())
		# never slam it straight into the ground: throws always carry forward
		var d := dir.normalized()
		d.y = maxf(d.y, -0.15)
		linear_velocity = d.normalized() * speed + Vector3.UP * 1.8
		if kind == "rock" and p is PlayerRig:
			_from_shoulder(p as PlayerRig)
			linear_velocity = _lob(p as PlayerRig, dir, speed)
	if holders.is_empty():
		_thrown = true
		if p is PlayerRig:
			VanShell.thrown[self] = 0.0
		angular_velocity = Vector3(randf_range(-2, 2), randf_range(-2, 2), randf_range(-2, 2)) * (1.0 - heaviness())


## m/s it leaves the hand with: a roll of tape 18, a jack 10, a wheel 6.
func throw_speed() -> float:
	return clampf(20.0 / sqrt(1.0 + mass * 0.55), 4.0, 18.5)


const OVERARM_KG := 7.0           ## up to this it is thrown from beside the eye, heavier things from where they are carried
const FALLS_SHORT := 22.0         ## degrees over the line of sight a throw goes at most: out of range it falls short


## One movement from the hip to the shoulder: it leaves from beside the eye, in view, unless something is in the way.
func _from_shoulder(p: PlayerRig) -> void:
	if mass > OVERARM_KG or two_handed:
		return
	var h := p.head.global_transform
	var to := h * Vector3(0.24, -0.12, -0.45)
	_measure()
	if _reach(p, h.origin, to).distance_to(to) > 0.03:
		return
	global_position = to - _middle
	reset_physics_interpolation()


## The throw that comes down on what is under the middle of the view. A thing that moves is led, as an arm does by itself:
## it is met at the very spot looked at.
func _aim(p: PlayerRig, dir: Vector3, speed: float) -> Vector3:
	var eye: Vector3 = p.head.global_position
	var q := PhysicsRayQueryParameters3D.create(eye, eye + dir * 60.0, 1 | 2 | 8 | LAYER | 64, [p.get_rid(), get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var at: Vector3 = hit["position"] if not hit.is_empty() else eye + dir * 60.0
	var base := p.inside.c.linear_velocity if p.inside != null else Vector3.ZERO      # out of a driving van it has the van's speed too
	var goes := (_speed_of(hit.get("collider") as Node) if not hit.is_empty() else base) - base
	var pull := 9.8 * gravity_scale
	var v := dir * speed
	var t := 0.0
	for k in 4 if goes.length() > 0.3 else 1:
		var to := at + goes * t - global_position
		var x := Vector2(to.x, to.z).length()
		if x < 0.15:
			return dir * speed + base
		var most := atan2(at.y - eye.y, Vector2(at.x - eye.x, at.z - eye.z).length()) + deg_to_rad(FALLS_SHORT)
		var root := pow(speed, 4) - pull * (pull * x * x + 2.0 * to.y * speed * speed)
		var up := minf(most, atan((speed * speed - sqrt(root)) / (pull * x))) if root >= 0.0 else minf(most, PI * 0.25)
		v = Vector3(to.x / x * cos(up), sin(up), to.z / x * cos(up)) * speed
		t = x / maxf(speed * cos(up), 0.1)
	return v + base + Vector3.UP * pull * 0.5 / Engine.physics_ticks_per_second


static func _speed_of(n: Node) -> Vector3:
	if n is TrafficCar:
		return (n as TrafficCar)._heading * (n as TrafficCar).speed
	if n is CharacterBody3D:
		return (n as CharacterBody3D).get_real_velocity()
	if n is RigidBody3D:
		return (n as RigidBody3D).linear_velocity
	return Vector3.ZERO


## Nothing slows it on the way, or it would land short of where it was aimed.
func _start_flight() -> void:
	if _flying:
		return
	_flying = true
	_drag = linear_damp
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0


func _end_flight() -> void:
	if not _flying:
		return
	_flying = false
	linear_damp_mode = RigidBody3D.DAMP_MODE_COMBINE
	linear_damp = _drag


## A rock lands where you look: from the hand to the point under the crosshair, with the arc for its own fall
## (thrown flat at the middle of a window 3 m off it dropped onto the wall below). Past 8 m it falls short.
func _lob(p: PlayerRig, dir: Vector3, speed: float) -> Vector3:
	var eye: Vector3 = p.head.global_position
	var q := PhysicsRayQueryParameters3D.create(eye, eye + dir.normalized() * 8.0)
	q.exclude = [p.get_rid(), get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var to: Vector3 = (hit["position"] if not hit.is_empty() else eye + dir.normalized() * 8.0) - global_position
	var t := maxf(to.length() / speed, 0.05)
	return to / t + Vector3.UP * 4.9 * t


# --- carried by one person: it gives way (List 13, 10) ---------------------------------------------------------------
# It used to be a solid body pulled along by its hold point: a leaf, a frame or the van caught it, and it held its bearer
# back or was torn out of their hands. In one person's hands it touches nothing now. Each tick a ball of its size is
# sent from the body to where the hands want it, and it stays on this side of whatever that ball meets, at the hip if need be.

const GIVE_MASK := 1 | 2 | 8 | 64
var _loose := false              ## carried this way now
var _arm := Vector3.INF          ## from the bearer's eyes to it, swinging after their look by its weight
var _middle := Vector3.ZERO      ## the middle of its shape over its origin
var _ball := 0.15                ## m, the ball's radius
var _met: Object = null          ## what is in its way now
var _want := Vector3.INF         ## where the hands wanted it a tick ago
var _flying := false
var _drag := 0.1


func _by_one() -> bool:
	return holders.size() == 1 and holders[0] is PlayerRig and not small and not Plant.on("carry_jams")


func _measure() -> void:
	var box := AABB()
	for c in get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape != null:
			var b: AABB = (c as CollisionShape3D).transform * (c as CollisionShape3D).shape.get_debug_mesh().get_aabb()
			box = b if box.size == Vector3.ZERO else box.merge(b)
	_middle = Vector3.UP * box.get_center().y
	_ball = clampf(minf(box.size.x, box.size.z) * 0.5, 0.06, 0.28)


## As far from `from` towards `to` as it gets.
func _reach(p: PlayerRig, from: Vector3, to: Vector3) -> Vector3:
	_met = null
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = _ball
	q.shape = ball
	q.transform.origin = from
	q.motion = to - from
	q.collision_mask = GIVE_MASK
	q.exclude = [p.get_rid(), get_rid()]
	var space := get_world_3d().direct_space_state
	# a cast passes through whatever its ball is in already: hard by a wall that was the wall itself
	for r: float in [_ball, 0.2, 0.12, 0.05]:
		ball.radius = minf(r, _ball)
		if space.intersect_shape(q, 1).is_empty():
			break
	var far := space.cast_motion(q)
	if far[0] >= 1.0:
		return to
	q.transform.origin = from + q.motion * far[1]
	q.motion = Vector3.ZERO
	q.margin = 0.02
	var there := space.get_rest_info(q)
	if not there.is_empty():
		_met = instance_from_id(int(there["collider_id"]))
	return from + (to - from) * far[0]


## How much of the arm's length there is room for when the arm is turned `aside` rad further round, from `from`.
func _room_at(p: PlayerRig, from: Vector3, aside: float) -> float:
	var to := p.head.global_position + _arm.rotated(Vector3.UP, aside)
	return from.distance_to(_reach(p, from, to)) / maxf(from.distance_to(to), 0.01)


const TURN_MOST := Vector2(12.0, 7.0)      ## rad/s it swings round the bearer at most, the lightest and the heaviest
const LOOK_ROUND := [0.2, 0.45, 0.75, 1.1]       ## rad to both sides where the room is felt out
const ROOM_SLOPE := 0.55                  ## of the arm's length more, per rad away from where something stands
const DRAW_IN := 8.0                      ## arm's lengths a second it is drawn in ahead of a wall ...
const LET_OUT := 3.5                       ## ... and let out again
var _draw := 1.0                 ## how far out it is carried, 1 = at arm's length
var _hip := 0.0                  ## 0 carried from the chest (over a table top), 1 from the hip


## Seen on the wall (List 13): turned round at arm's length it met the wall from one tick to the next and was torn in at
## 33 m/s. So the arm feels ahead to both sides and draws it in while it still comes round, as one does with a crate.
func _carry_by_one(p: PlayerRig, delta: float) -> void:
	var h := heaviness()
	var eye := p.head.global_position
	var arm := _hold_target(p) + _middle - eye
	if not _loose:
		_loose = true
		collision_mask = 0
		if not two_handed:
			collision_layer = 0
	if _arm == Vector3.INF:
		_arm = arm
		_draw = 1.0
		_hip = 0.0
	# it swings round the bearer after their look, a heavy thing slower
	var k := 1.0 - exp(-lerpf(24.0, 9.0, h) * delta)
	var most_turn := lerpf(TURN_MOST.x, TURN_MOST.y, h) * delta
	var was := atan2(_arm.x, _arm.z)
	var turn := was + clampf(angle_difference(was, atan2(arm.x, arm.z)) * k, -most_turn, most_turn)
	var out := lerpf(Vector2(_arm.x, _arm.z).length(), Vector2(arm.x, arm.z).length(), k)
	_arm = Vector3(sin(turn) * out, lerpf(_arm.y, arm.y, k), cos(turn) * out)
	var to := eye + _arm
	var low := minf(0.8, (eye.y - p.global_position.y) * 0.5)
	var goal := to
	var near := false                # something is in its way, or will be
	if not pouring:
		var chest := eye + Vector3.DOWN * low * 0.5
		var hip := eye + Vector3.DOWN * low       # not to one side: there a crate's ball was in the wall already
		var lower := _room_at(p, chest, 0.0) + 0.1 < _room_at(p, hip, 0.0)
		_hip = move_toward(_hip, 1.0 if lower else 0.0, delta * 6.0)
		var from := chest.lerp(hip, _hip)
		var room := 1.0
		for a: float in LOOK_ROUND:
			for s: float in [-a, a]:
				room = minf(room, _room_at(p, from, s) + a * ROOM_SLOPE)
		var here := _reach(p, from, to)      # last: _met is what stands before it, not beside it
		var free := from.distance_to(here) / maxf(from.distance_to(to), 0.01)
		_draw = free if Plant.on("arm_torn_in") else minf(move_toward(_draw, room, (DRAW_IN if room < _draw else LET_OUT) * delta), free)
		goal = from.lerp(to, _draw)
		near = _draw < 0.999
		if free < 0.98:
			_knock(to, delta)
		else:
			_struck = null
	_want = to
	var most := lerpf(16.0, 9.0, h) if _coming <= 0.0 else lerpf(11.0, 5.0, h)
	var share := 0.6
	if _coming <= 0.0 and near:
		most = 30.0                  # beside a wall it is where the arm is, never a tick behind, in the wall
		share = 1.0
	linear_velocity = p.get_real_velocity() + ((goal - _middle - global_position) * share / delta).limit_length(most) - get_gravity() * gravity_scale * delta


var _struck: Object = null       ## knocked against last: once each time, not every tick


## Swung or carried into glass and the like, it still breaks it.
func _knock(to: Vector3, delta: float) -> void:
	if _met == null or _met == _struck:
		return
	_struck = _met
	var v := 0.0 if _want == Vector3.INF else minf((to - _want).length() / delta, 9.0)
	if (_met as Node).has_meta("on_hit"):
		((_met as Node).get_meta("on_hit") as Callable).call(self, v)
	elif v > 3.0 and heaviness() > 0.1:
		Sfx.play3d("hit_soft", global_position, -16.0)


func _physics_process(delta: float) -> void:
	_v_in = maxf(_v_last, linear_velocity.length())
	_v_last = linear_velocity.length()
	if _clear_of != null:
		_clear_of_t -= delta
		# put down against a wall it lies half in the bearer: solid for them once they have stepped off it
		if _clear_of_t <= 0.0 and not _still_in(_clear_of):
			if is_instance_valid(_clear_of) and not _clear_of in holders:
				remove_collision_exception_with(_clear_of)
			_clear_of = null
	if stowed_in != null:
		return
	_safety_net(delta)
	if Plant.on("frame_push") and holders.is_empty() and not freeze:
		# test speed plant: a sideways nudge sized per frame, not per second (at 2x it halves)
		apply_central_impulse(Vector3.RIGHT * mass * 0.03 / Engine.time_scale)
	if _loose and not _by_one():
		_loose = false               # the partner took hold as well, or somebody else has it
		_solid()
	if holders.is_empty():
		if _flying and (get_contact_count() > 0 or sleeping):
			_end_flight()
		if small and not sleeping and not freeze and (_lift > 0.0 or linear_velocity.length() > 0.5):
			_find_lift()             # thrown or rolling: onto the road, or off it
			_catch()
		elif not small and not freeze and linear_velocity.y < -3.0 and not Plant.on("falls_through"):
			_catch(0.25)             # thrown hard, a can went through too, and was back at the thrower's feet
		return
	var target := Vector3.ZERO
	var yaw := 0.0
	for p in holders:
		target += _hold_target(p)
		yaw += p.yaw
	target /= holders.size()
	yaw /= holders.size()

	var to := target - global_position
	if _by_one() and _coming <= 0.0:
		# it touches nothing, so nothing holds it back: swinging round it may be on the bearer's other side, and put down
		# elsewhere with them (out of a seat, up a ladder) it comes along, out from the body again
		var chest := (holders[0] as PlayerRig).global_position + Vector3.UP * 0.9
		if to.length() > SNAG_DISTANCE and global_position.distance_to(chest) > SNAG_DISTANCE:
			global_position = chest - _middle
			reset_physics_interpolation()
			_arm = Vector3.INF
		to = Vector3.ZERO
	var snag_lim := SNAG_DISTANCE_COOP if (two_handed and holders.size() >= 2) else SNAG_DISTANCE
	_coming -= delta
	if to.length() > (snag_lim if _coming <= 0.0 else maxf(snag_lim, PlayerRig.INTERACT_RANGE + 0.8)):
		# snagged on something, or the holder walked off: let go
		print("[carry] %s snagged %.1f m from the hold point %s at %s (holder at %s); touching %s" % [item_name, to.length(), target, global_position,
			(holders[0] as Node3D).global_position, str(get_colliding_bodies().map(func(b): return b.name))])
		for p in holders.duplicate():
			p.drop_held()
		return
	var h := heaviness()
	if _by_one():
		_carry_by_one(holders[0] as PlayerRig, delta)
		_turn_to(yaw, h, delta)
		return
	var carriers := float(holders.size())
	if two_handed and carriers < 2.0:
		h = maxf(h, 0.9)
	var max_v := lerpf(10.0, 3.2, h) * (1.0 if carriers < 2.0 else 1.25)
	var response := lerpf(18.0, 5.0, h)
	var desired := to * 14.0
	if desired.length() > max_v:
		desired = desired.normalized() * max_v
	linear_velocity = linear_velocity.lerp(desired, clampf(response * delta, 0.0, 1.0))
	if small and holders[0] is PlayerRig:
		# in the hand, it goes where the hand goes: no lag to shake about in
		linear_velocity = (holders[0] as PlayerRig).velocity + (to * 0.6 / delta).limit_length(12.0)

	_turn_to(yaw, h, delta)


func _still_in(who: Node) -> bool:
	if not is_instance_valid(who) or not who is PlayerRig or small:
		return false
	var to := global_position + _middle - (who as PlayerRig).global_position
	return Vector2(to.x, to.z).length() < 0.36 + _ball and absf(to.y - 0.8) < 1.1


## Turns to face the same way as the holder, upright - or tipped over to pour.
func _turn_to(yaw: float, h: float, delta: float) -> void:
	var want := _hold_basis(yaw)
	var err := (want * global_transform.basis.orthonormalized().inverse()).get_rotation_quaternion()
	var ang := err.get_angle()
	if ang > PI:
		ang -= TAU
	if absf(ang) > 0.001:
		angular_velocity = angular_velocity.lerp(err.get_axis() * ang * lerpf(10.0, 4.0, h), clampf(10.0 * delta, 0.0, 1.0))


## Where this holder wants it, and how it is turned there (the fuel can pours its own way).
func _hold_target(p) -> Vector3:
	if small and p is PlayerRig:
		return _close_target(p as PlayerRig)
	return p.hold_point(self)


## Close to the eyes, and drawn in further where a wall or a desk top is in the way.
func _close_target(p: PlayerRig) -> Vector3:
	var eye := p.head.global_position
	var to: Vector3 = p.head.global_transform * in_hand
	var reach := eye.distance_to(to)
	var dir := (to - eye) / reach
	var q := PhysicsRayQueryParameters3D.create(eye, to + dir * 0.10, 1 | 8, [p.get_rid(), get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return to
	return eye + dir * clampf(eye.distance_to(hit["position"]) - 0.10, 0.22, reach)


func _hold_basis(yaw: float) -> Basis:
	var want := Basis(Vector3.UP, yaw)
	if pouring:
		want = want * Basis(Vector3.FORWARD, deg_to_rad(-110.0))
	return want


## Knocks and thuds: louder the harder it lands, metal for cans, wood for crates.
var _last_hit_t := 0


func _on_hit(_body: Node) -> void:
	if _body != null and _body.has_meta("on_hit"):       # glass and the like: told what hit it and how fast
		(_body.get_meta("on_hit") as Callable).call(self, maxf(_v_in, linear_velocity.length()))
	var v := (linear_velocity - (_speed_of(_body) if _body is Camper else Vector3.ZERO)).length()      # in the driving van: against its floor
	var now := GameClock.ms()
	if (v < 1.5 and not _thrown) or now - _last_hit_t < 150 or stowed_in != null:
		return
	_last_hit_t = now
	if _thrown and _body != null and _body == _thrown_by:
		self_hits += 1
		print("[carry] %s hit its own thrower %s" % [item_name, _body.name])
	if kind == "shell":
		if holders.is_empty():
			_shell_hit(_body)     # a shell in your hand makes no click (it lifted off the ground clicking: job 3)
		return
	var key := "hit_soft"
	match kind:
		"fuel_can": key = "hit_metal_heavy" if mass > 10.0 else "hit_metal"
		"crate": key = "hit_wood"
		"rock": key = "hit_wood_heavy"
	Sfx.play3d(key, global_position, clampf(-18.0 + v * 3.0, -18.0, 0.0))
	if holders.is_empty():
		# a thrown thing lands loudly: throw one to pull a creature away. The
		# contact reports the speed after the bounce, so a throw's first
		# landing always counts as a throw.
		Hearing.emit(global_position, Hearing.ITEM_LANDS if v > 4.0 or _thrown else Hearing.LANDING, "item")
	_thrown = false


## #7 S3, a thrown shell (spec L6, review #13): a click on the ground, a soft bonk on your partner, a clang on the van;
## its first landing after a throw is a small sound (SHELL_LANDS m, "shell": the keeper stops and looks, no more).
const SHELL_LANDS := 12.0
static var shell_hits: Array[String] = []   ## "P2 hit_soft", "the van hit_metal", ... (tests read it)


func _shell_hit(body: Node) -> void:
	var key := "click"
	var on := "the ground"
	if body is PlayerRig:
		key = "hit_soft"
		on = "P%d" % ((body as PlayerRig).index + 1)
		(body as PlayerRig).say("Ow! A shell.", 1.5)
	elif body is Camper:
		key = "hit_metal"
		on = "the van"
	if Plant.on("shell_dull"):
		key = "click"            # planted: every hit sounds like the ground
	Sfx.play3d(key, global_position, -4.0)
	shell_hits.append("%s %s" % [on, key])
	print("[shell] %s hit %s (%s, %.1f m/s%s) at %s (%s)" % [name, on, body.name if body != null else "?", linear_velocity.length(),
		", thrown" if _thrown else "", global_position, key])
	if _thrown:
		Hearing.emit(global_position, SHELL_LANDS, "shell")
		print("[cw] sound shell at %s" % global_position)
		var cwn := get_tree().get_first_node_in_group("coast_watch")
		if cwn != null:
			cwn.sounds.append("shell")
	_thrown = false


## Physics must never lose an item for good. Remember where it last sat still;
## if it ever ends up under the ground (squeezed out of an overlap, tunnelled
## at speed) put it back there. Speeds are capped so it rarely comes to that.
func _safety_net(delta: float) -> void:
	if linear_velocity.length() > MAX_SPEED:
		linear_velocity = linear_velocity.normalized() * MAX_SPEED
	_safe_t -= delta
	if _safe_t <= 0.0:
		_safe_t = 0.5
		if not holders.is_empty():
			_safe_with(holders[0])
		elif _sunk(global_position):
			# where nobody can fetch it: washed up where it was last on dry land, when nobody sees it go or come
			if _last_safe == Transform3D():
				_last_safe = _dry_bank()     # never lay on land yet, or an old save
			if not freeze and _last_safe != Transform3D() and not Plant.on("water_keeps") and _unseen(global_position) and _unseen(_last_safe.origin):
				print("[carry] %s washed up at %s" % [item_name, _last_safe.origin])
				_to_safe()
		elif linear_velocity.length() < 0.5:
			if small and not freeze and _lift < ON_PUDDLE and _in_puddle(global_position):
				_find_lift()         # a puddle has grown round it
			var g := Landscape.ground(global_position.x, global_position.z)
			# lying on something, not hanging at the top of a throw; and not over water, where the rescue would drop it in
			var rests := sleeping or freeze or get_contact_count() > 0
			if _lost_up_there():
				_fetch_down()
			elif global_position.y > g - 0.5 and ((rests and not _over_water(global_position)) or Plant.on("safe_in_air")):
				_last_safe = global_transform
	var ground := Landscape.ground(global_position.x, global_position.z)
	if global_position.y < ground - 3.0 and _last_safe != Transform3D():
		print("[carry] %s was under the ground at %s, put back at %s" % [item_name, global_position, _last_safe.origin])
		for p in holders.duplicate():
			p.drop_held()
		_to_safe()


## It lies where nobody gets at it, neither from the ground nor from where it was thrown.
func _lost_up_there() -> bool:
	if freeze or stood == Transform3D() or not kind in NEEDED or Plant.on("roof_keeps"):
		_lost_t = 0.0
		return false
	if _asked_at.distance_to(global_position) > 0.15:
		_asked_at = global_position
		_reached = _within_reach()
		_lost_t = 0.0
	return not _reached


## Where it comes back: the thrower's place; beside the van if it rode along on its roof or that place is far behind.
## Transform3D() while the van rolls.
func _way_down() -> Transform3D:
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van == null or Plant.on("roof_far"):
		return stood
	var l := van.global_transform.affine_inverse() * global_position
	if not (absf(l.x) < 1.3 and absf(l.z) < 3.1) and stood.origin.distance_to(global_position) <= 30.0:
		return stood
	if van.linear_velocity.length() > 0.5:
		return Transform3D()
	var at := van.exit_transform_for("passenger")
	return at if _unseen(at.origin) else van.exit_transform_for("driver")


## After a while, when nobody sees it go or come and nobody is up there with it.
func _fetch_down() -> void:
	_lost_t += 0.5
	if _lost_t < LOST_S or not _unseen(global_position):
		return
	var back := _way_down()
	if back == Transform3D() or not _unseen(back.origin):
		return
	for n in get_tree().get_nodes_in_group("player"):
		var to := (n as Node3D).global_position - global_position
		if absf(to.y) < 2.5 and to.y + global_position.y > back.origin.y + 1.5 and Vector2(to.x, to.z).length() < 15.0:
			return
	_asked_at = Vector3.INF          # worked out afresh: the van it lay behind may have gone
	if not _lost_up_there() or not _free_at(back.origin + Vector3.UP * 0.6, 0.25):
		return
	print("[carry] %s out of reach at %s: back at %s" % [item_name, global_position, back.origin])
	_last_safe = back
	_to_safe()


func _free_at(at: Vector3, r: float) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = r
	q.shape = ball
	q.transform.origin = at
	q.collision_mask = 1 | 8
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Somebody standing or crouched on the ground round it, or on the floor its last holder stood on, sees it within arm's
## length (PlayerRig's ray).
func _within_reach() -> bool:
	var space := get_world_3d().direct_space_state
	var mid := global_position
	for c in get_children():
		if c is CollisionShape3D:
			mid = (c as CollisionShape3D).global_position
			break
	for r: float in [1.2, 0.7, 2.0, 2.7]:
		for k in 10:
			var at := mid + Vector3(0, 0, r).rotated(Vector3.UP, k * TAU / 10.0)
			for level: float in [Landscape.ground(at.x, at.z), stood.origin.y]:
				if absf(level - mid.y) > 5.0:
					continue
				var down := PhysicsRayQueryParameters3D.create(Vector3(at.x, level + 0.6, at.z), Vector3(at.x, level - 0.8, at.z), 1)
				var floor_hit := space.intersect_ray(down)
				if floor_hit.is_empty():
					continue
				var feet: Vector3 = floor_hit["position"]
				if not _free_at(feet + Vector3.UP * 0.9, 0.3):
					continue
				for eye: float in [PlayerRig.STAND_HEIGHT - 0.16, 0.9]:
					var from := feet + Vector3.UP * eye
					var q := PhysicsRayQueryParameters3D.create(from, from + (mid - from).normalized() * PlayerRig.INTERACT_RANGE, 1 | 8 | LAYER)
					if space.intersect_ray(q).get("collider") is Carryable:
						return true
	return false


func _to_safe() -> void:
	global_transform = Transform3D(_last_safe.basis, _beside_people(_last_safe.origin) + Vector3.UP * 0.4)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_above = false
	sleeping = false
	reset_physics_interpolation()


## Whoever dropped it may still stand there: put into their body it was shot out, 6 m off. Next to their feet instead,
## in front of them first.
func _beside_people(at: Vector3) -> Vector3:
	if Plant.on("safe_in_body"):
		return at
	for n in get_tree().get_nodes_in_group("player"):
		var p := n as PlayerRig
		if p == null or p.seat != null or absf(p.global_position.y - at.y) > 2.0 \
				or Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() > 0.75:
			continue
		for k: int in [0, 1, -1, 2, -2, 3, -3, 4]:
			var to := p.global_position + Vector3(0, 0, -1.0).rotated(Vector3.UP, p.yaw + k * TAU / 8.0)
			var q := PhysicsRayQueryParameters3D.create(to + Vector3.UP * 0.9, to + Vector3.DOWN * 0.8, 1)
			var hit := get_world_3d().direct_space_state.intersect_ray(q)
			if not hit.is_empty() and _free_at(hit["position"] + Vector3.UP * 0.4, 0.25) and not _over_water(to):
				return hit["position"]
	return at


## In the hands, the safe place is where the holder stands: a thing lost after a long carry went back to where it first
## lay, kilometres off.
func _safe_with(p: Node) -> void:
	if not p is PlayerRig or not (p as PlayerRig).is_on_floor() or p.seat != null or p.swimming or _sunk(p.global_position):
		return
	stood = Transform3D(Basis(Vector3.UP, p.yaw), p.global_position)      # a deck over water too: what lies there is in reach
	if not _over_water(p.global_position) and not Plant.on("safe_far"):
		_last_safe = stood


## Deep in the sea, or in the river, where whoever goes in only swims for the bank.
static func _sunk(at: Vector3) -> bool:
	if at.y < Landscape.SEA_Y - SUNK_SEA and Landscape.coast_inland(at.x, at.z) < 0.0:
		return true
	return at.y < _river_y(at) - SUNK


## The river's surface here, -INF beside it.
static func _river_y(at: Vector3) -> float:
	if Landscape.river == null or Landscape.river_distance(at.x, at.z) > Landscape.RIVER_HALF + 3.0:
		return -INF
	var i := int(Landscape.river.nearest(at.x, at.z)["index"])
	return Landscape.river_water_level(i) if i >= 0 else -INF


## The ground here is under water, however high above it `at` is.
static func _over_water(at: Vector3) -> bool:
	var g := Landscape.ground(at.x, at.z)
	return g < _river_y(at) or (g < Landscape.SEA_Y and Landscape.coast_inland(at.x, at.z) < 0.0)


## The nearest dry ground; by the broken bridge the bank a swimmer climbs out on, the van's side.
func _dry_bank() -> Transform3D:
	var at := global_position
	var ramp := get_tree().get_first_node_in_group("ramp_jump") as RampJump
	if ramp != null and ramp.water_y > -1e8 and at.distance_to(ramp.global_position) < 45.0:
		return Transform3D(Basis(), ramp.far_bank if ramp.jumped else ramp.near_bank)
	for r in range(1, 80):
		for k in 16:
			var p := at + Vector3(0, 0, r).rotated(Vector3.UP, k * TAU / 16.0)
			p.y = Landscape.ground(p.x, p.z)
			if not _over_water(p) and p.y > maxf(_river_y(at), Landscape.SEA_Y if _river_y(at) == -INF else -INF) + 0.2:
				return Transform3D(Basis(), p)
	return Transform3D()


## After a load: the safe place it was saved with. A save from before has none: where it lies, or, if that is under
## water, the nearest bank (worked out when it is needed).
func load_safe(saved: Transform3D) -> void:
	_last_safe = saved
	if saved == Transform3D() and not _over_water(global_position):
		_last_safe = global_transform


## Neither player is near this place or has it on their screen.
func _unseen(at: Vector3) -> bool:
	for n in get_tree().get_nodes_in_group("player"):
		var p := n as PlayerRig
		if p == null:
			continue
		var to := at - p.head.global_position
		if to.length() < 3.0 or (to.length() < 120.0 and (-p.head.global_basis.z).angle_to(to) < deg_to_rad(65.0)):
			return false
	return true


# --- storage -------------------------------------------------------------------

## Park the item in a storage slot: it rides along as a passenger with no
## collision, so a moving van cannot shake it loose or fight its physics.
func stow(slot: Node3D) -> void:
	for p in holders.duplicate():
		p.drop_held()
	stowed_in = slot
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	collision_layer = 0
	collision_mask = 0
	reparent(slot, false)
	transform = Transform3D.IDENTITY
	# out of the physics world while it rides: stowed on an awake (moving) van,
	# a frozen body kept writing its old place back over the node, and the jug
	# stayed on the road while the van drove off (2026-11-10, jug bench)
	if not Plant.on("stow_live"):
		process_mode = Node.PROCESS_MODE_DISABLED
	reset_physics_interpolation()


func unstow() -> void:
	if stowed_in == null:
		return
	var world := stowed_in.get_tree().get_first_node_in_group("world_root")
	var xf := global_transform
	stowed_in = null
	if has_meta(VanPlaces.LIES):
		remove_meta(VanPlaces.LIES)
	process_mode = Node.PROCESS_MODE_INHERIT
	reparent(world if world else get_tree().current_scene, false)
	global_transform = xf.translated(Vector3.UP * 0.2)
	_solid()
	freeze = false
	reset_physics_interpolation()


## A puzzle's reset: out of any hand or rack and back to its first place
## (world). Moved, never remade: online play lists the bodies once at the
## start. `set_out`: frozen there until picked up. Never call it from a load.
func put_back(at: Transform3D, set_out := false) -> void:
	if Plant.on("loose_stay"):
		return
	for h in holders.duplicate():
		h.drop_held()
	if stowed_in != null:
		unstow()
	_thrown = false
	global_transform = at
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_last_safe = at
	freeze = set_out
	sleeping = false
	reset_physics_interpolation()
