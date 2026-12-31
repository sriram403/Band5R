class_name SeatClimb
extends RefCounted
## Getting in and out of the cab, seen (List 15, 9). `seat`, `vehicle` and the place on the ground are already the new ones
## when this starts; only the eyes, the body and the door are still on their way, over well under a second. Whatever
## moves the player otherwise (thrown out, a load, a menu jump, enter_seat / exit_vehicle called directly) ends it at once.
## Path points are Hermite knots; those of the van are kept in its body frame, so a rolling van takes them along.

enum { IN, OUT, OVER, BACK }     ## at the door in / out; from the back into the seat and out of it (VanCabin.to_seat, from_seat)

const DUCK := 1.90               ## eye height in the door (body frame): the frame's top is at 2.16
const SIDE := Vector3(1.95, 0, -0.95)       ## beside the door's sweep
const OUT_AT := Vector3(2.1, 0, -0.85)      ## where they end up, clear of the door falling shut
const SWEEP := CabDoors.WIDE + 0.25

var p: PlayerRig
var c: Camper
var kind := IN
var role := ""
var t := 0.0
var was := 0.0
var long := 0.9
var knots: Array = []            ## [time, point, in the van's frame?]
var clear_t := 0.0               ## until then the eyes may still be in the door's sweep
var led := 0.0                   ## 1 when they come from the driver's seat, whose view sits further back (VanMirrors)
var off := Vector2.ZERO          ## look at the start against the end's: yaw, pitch
var feet := Vector3.ZERO         ## OUT: where they stand
var _eye := Vector3.INF
var _sat := false
var _shown := 0.0                ## drawn time since the start, for late()


# --- the ways to start one ---------------------------------------------------------

## F at the cab door.
static func board(who: PlayerRig, van: Camper, seat_role: String) -> void:
	var s := CabDoors.side(seat_role)
	var inv := van._body_root.global_transform.affine_inverse()
	var from := who.global_position + Vector3.UP * who.eye_height
	var l := inv * from
	var turn := Basis(Vector3.UP, van.global_basis.get_euler().y)
	var b := CabDoors.bearing(l, s)
	var round_it := b.x < SWEEP or b.y > deg_to_rad(66.0)
	var plain := not _possible(who, van) or l.x * s < 1.2 or b.x > 4.5 \
		or (round_it and van._room_at(turn, Vector3(s * SIDE.x, 0, SIDE.z), 1.6) == Vector3.INF)
	var look := Vector2(who.yaw, who.pitch)
	if plain:
		who.enter_seat(van, van.seat_nodes[seat_role], seat_role)
		return
	who.through = true               # the door makes its own sounds
	who.enter_seat(van, van.seat_nodes[seat_role], seat_role)
	who.through = false
	var m := SeatClimb.new()
	m._begin(who, van, seat_role, IN)
	m.knots = [[0.0, from, false]]
	var at := 0.0
	if round_it:
		var beside := Vector3(s * SIDE.x, l.y + 0.02, SIDE.z)
		at = clampf(l.distance_to(beside) / 5.0 + 0.08, 0.26, 0.55)
		m.knots.append([at, beside, true])
		m.clear_t = at
	# the door needs that long to be out of the way; right before it, longer: its edge swung past 13 cm from the eyes
	at += 0.36 if round_it else (0.60 if b.x < SWEEP + 0.45 and not Plant.on("door_brush") else 0.42)
	m.knots.append([at, m._door_way(), true])
	at += 0.36
	m.knots.append([at, m._seat_eye(), true])
	m.long = at
	m.off = Vector2(wrapf(look.x - m._heading(), -PI, PI), look.y - who.pitch)
	m._show()


## Out by the own door (F in the seat); also in the middle of climbing in.
static func leave(who: PlayerRig) -> void:
	var van := who.vehicle as Camper
	var seat_role := who.seat_role
	if van == null or not _possible(who, van):
		who.exit_vehicle()
		return
	var s := CabDoors.side(seat_role)
	var inv := van._body_root.global_transform.affine_inverse()
	var going := who.climb
	var from := inv * (going._eye if going != null and going._eye.is_finite() else who.seat.global_transform * Vector3(0, PlayerRig.SEATED_EYE, 0))
	var look := Vector2(who.seat.global_basis.get_euler().y + who._seat_yaw - VanMirrors.aside(who), who.pitch)
	if going != null:
		look += going.off * (1.0 - going._turned(going.t))
	var was_led := VanMirrors.driving(who) if going == null else 0.0
	who.through = true
	who.exit_vehicle()
	who.through = false
	var turn := Basis(Vector3.UP, van.global_basis.get_euler().y)
	var own := turn.inverse() * (who.global_position - van.global_position)
	var beside := van._room_at(turn, Vector3(s * OUT_AT.x, 0, OUT_AT.z), 1.6)
	if own.x * s < 1.5 or absf(own.z + 1.7) > 0.3 or beside == Vector3.INF:
		Sfx.play3d("door_open", who.global_position, -4.0)      # no room at the own door: as it was, at once
		return
	who.global_position = beside + Vector3.UP * 0.05
	var d := van._body_root.global_transform * Vector3(s * 1.2, 1.5, -1.6) - who.global_position
	who.yaw = atan2(-d.x, -d.z)      # to the door
	who.rotation = Vector3(0, who.yaw, 0)
	who.velocity = Vector3.ZERO
	who.reset_physics_interpolation()
	var m := SeatClimb.new()
	m._begin(who, van, seat_role, OUT)
	m.led = was_led
	m.feet = who.global_position
	m.knots = [[0.0, from, true]]
	var at := 0.0
	if from.x * s < 1.1:
		at = 0.30
		m.knots.append([at, m._door_way(), true])
	at += 0.50
	m.knots.append([at, m.feet + Vector3.UP * who.eye_height, false])
	m.long = at
	m.off = Vector2(wrapf(look.x - who.yaw, -PI, PI), look.y - who.pitch)
	m._show()


## From the back between the seats into one: `from` is where the eyes were (world).
static func over(who: PlayerRig, van: Camper, seat_role: String, from: Vector3, look: Vector2) -> void:
	if not _possible(who, van):
		return
	var m := SeatClimb.new()
	m._begin(who, van, seat_role, OVER)
	m.knots = [[0.0, van._body_root.global_transform.affine_inverse() * from, true], [0.34, m._between(), true], [0.70, m._seat_eye(), true]]
	m.long = 0.70
	m.off = Vector2(wrapf(look.x - m._heading(), -PI, PI), look.y - who.pitch)
	m._show()


## And back; they may already walk on in there, the eyes catch up.
static func back(who: PlayerRig, van: Camper, seat_role: String, from: Vector3) -> void:
	if not _possible(who, van) or who.inside == null:
		return
	var m := SeatClimb.new()
	m._begin(who, van, seat_role, BACK)
	m.knots = [[0.0, van._body_root.global_transform.affine_inverse() * from, true], [0.36, m._between(), true], [0.70, Vector3.ZERO, true]]
	m.long = 0.70
	m._show()


## Online, the other machine shows its own player's seat at once: no climb on this side of it either.
static func _possible(who: PlayerRig, van: Camper) -> bool:
	return van.cab_doors != null and not who.net_predict and not who.dev is RemoteInput and van.global_basis.y.y > 0.8 \
		and not (van.attack != null and van.attack.tarped) and not Plant.on("no_climb")


func _begin(who: PlayerRig, van: Camper, seat_role: String, what: int) -> void:
	p = who
	c = van
	role = seat_role
	kind = what
	p.climb = self
	if kind != BACK:
		p.current_target = null
		p.prompt_text = ""
		p.prompt_changed.emit("")


# --- where the eyes are ------------------------------------------------------------

func _heading() -> float:
	return c._body_root.global_basis.orthonormalized().get_euler().y


func _seat_eye() -> Vector3:
	return (c.seat_nodes[role] as Node3D).position + Vector3(0, PlayerRig.SEATED_EYE, 0)


func _door_way() -> Vector3:
	return Vector3(CabDoors.side(role) * 1.14, DUCK, -1.72)


func _between() -> Vector3:
	return Vector3(CabDoors.side(role) * 0.06, 2.16, -1.30)


func _point(i: int, van: Transform3D) -> Vector3:
	if kind == BACK and i == knots.size() - 1:
		return p.inside.eye(p).origin if p.inside != null else p.global_position + Vector3.UP * p.eye_height
	return van * (knots[i][1] as Vector3) if knots[i][2] else knots[i][1]


func eye_at(when: float, van: Transform3D) -> Vector3:
	var n := knots.size()
	var i := 0
	while i < n - 2 and when > float(knots[i + 1][0]):
		i += 1
	var a := _point(i, van)
	var b := _point(i + 1, van)
	var h: float = knots[i + 1][0] - knots[i][0]
	var ta := Vector3.ZERO if i == 0 else (b - _point(i - 1, van)) / float(knots[i + 1][0] - knots[i - 1][0])
	var tb := Vector3.ZERO if i == n - 2 else (_point(i + 2, van) - a) / float(knots[i + 2][0] - knots[i][0])
	var u := clampf((when - float(knots[i][0])) / h, 0.0, 1.0)
	var u2 := u * u
	var u3 := u2 * u
	return a * (2 * u3 - 3 * u2 + 1) + ta * h * (u3 - 2 * u2 + u) + b * (-2 * u3 + 3 * u2) + tb * h * (u3 - u2)


## 0 looking as at the start .. 1 as at the end.
func _turned(when: float) -> float:
	return smoothstep(0.12, 0.95, when / long)


## The view this frame (PlayerRig._process). The mouse goes on turning it.
func view() -> Transform3D:
	var f := Engine.get_physics_interpolation_fraction()
	var when := lerpf(was, t, f)
	var van := c._body_root.get_global_transform_interpolated().orthonormalized()
	var k := _turned(when)
	var at := eye_at(when, van)
	if kind == BACK:
		at += van.basis.z * VanMirrors.BACK * led * (1.0 - k)
		return Transform3D(p.inside.eye(p).basis if p.inside != null else p.global_basis, at)
	var rest := off * (1.0 - k)
	at += van.basis.z * VanMirrors.BACK * (led * (1.0 - k) if kind == OUT else k if role == "driver" else 0.0)
	if kind == OUT:
		return Transform3D(Basis.from_euler(Vector3(p.pitch + rest.y, p.yaw + rest.x, 0)), at)
	# from the level world into the van's own lean
	var level := Basis(Vector3.UP, van.basis.get_euler().y)
	return Transform3D(level.slerp(van.basis, k) * Basis.from_euler(Vector3(p.pitch + rest.y, p._seat_yaw - (VanMirrors.aside(p) * k if role == "driver" else 0.0) + rest.x, 0)), at)


# --- each tick ---------------------------------------------------------------------

## Something else has hold of them now.
func broken() -> bool:
	if not is_instance_valid(c) or p.knocked_t > 0.0 or p.taken_hold > 0.0 or p.swimming or p.bench != null or p.crane != null or p.ladder != null:
		return true
	match kind:
		IN, OVER: return p.seat == null or p.vehicle != c
		OUT: return p.seat != null or p.inside != null or p.global_position.distance_to(feet) > 0.3
	return p.inside == null


## Nobody hangs in the door: whatever kept the ticks from coming, it is over soon after it should be.
func late(delta: float) -> bool:
	if not p.get_tree().paused:
		_shown += delta
	return not is_instance_valid(c) or _shown > long + 0.6


## True: this tick is the climb's, no walking, no buttons.
func step(delta: float) -> bool:
	was = t
	t = minf(t + delta, long)
	if kind == IN or kind == OVER:
		p._seated(delta)
		p.head.rotation = Vector3(p.pitch, p._seat_yaw, 0)
	elif kind == OUT:
		p.velocity = Vector3.ZERO
		p.rotation.y = p.yaw
		p.head.rotation = Vector3(p.pitch, 0, 0)
	if was >= long:
		stop()
		return false
	_show()
	if (kind == IN or kind == OVER) and t > 0.1 and p.dev.just_pressed("enter"):
		p._leave_seat()              # changed their mind
	return kind != BACK


## The body under the eyes, and the door.
func _show() -> void:
	var van := c._body_root.global_transform.orthonormalized()
	var before := _eye
	_eye = eye_at(t, van)
	var s := CabDoors.side(role)
	var l := van.affine_inverse() * _eye
	var low := 1.0 - (smoothstep(1.15, 1.95, l.x * s) if kind == IN or kind == OUT else smoothstep(-1.2, -0.6, l.z))
	if kind != BACK and l.distance_to(_seat_eye()) < 0.34:
		if not _sat:
			_sat = true
			p._set_seated_pose(true)
	else:
		if _sat:
			_sat = false
			p._set_seated_pose(false)
		var fast := (_eye - before).length() * Engine.physics_ticks_per_second if before.is_finite() else 0.0
		p.body.walk(1.0 / Engine.physics_ticks_per_second, minf(fast, 3.0), low, p.pitch, 0, false)
	var yaw := p.yaw if kind == OUT or kind == BACK else _heading() + (0.0 if _sat else p._seat_yaw)
	yaw += off.x * (1.0 - _turned(t))
	var under := PlayerRig.SEATED_EYE if _sat else lerpf(PlayerRig.STAND_HEIGHT, PlayerRig.CROUCH_HEIGHT, low) - 0.16
	if _sat and t >= long and (kind == IN or kind == OVER):
		p._mesh_root.transform = Transform3D.IDENTITY
	else:
		p._mesh_root.global_transform = Transform3D(Basis(Vector3.UP, yaw), _eye - Vector3.UP * under)
	if not before.is_finite():
		p._mesh_root.reset_physics_interpolation()
	if kind == IN or kind == OUT:
		_door(l, s, van)


func _door(l: Vector3, s: float, van: Transform3D) -> void:
	var past := l.x * s < 0.95 if kind == IN else CabDoors.bearing(l, s).x > SWEEP and l.x * s > 1.3
	if past:
		c.cab_doors.release(role, self)
		return
	# it never swings through the eyes: no further than where they still have to pass
	var cap := CabDoors.OPEN_AT
	if t < clear_t:
		var inv := van.affine_inverse()
		for k in 9:
			var b := CabDoors.bearing(inv * eye_at(lerpf(t, clear_t, k / 8.0), van), s)
			if b.x < SWEEP:
				cap = minf(cap, maxf(0.0, b.y - 0.35 / maxf(b.x, 0.35)))
	c.cab_doors.hold(role, self, cap)


func stop() -> void:
	if p.climb == self:
		p.climb = null
	if is_instance_valid(c):
		c.cab_doors.release(role, self)
	p._mesh_root.transform = Transform3D.IDENTITY
	p._set_seated_pose(p.seat != null or (p.inside != null and _in_chair()))
	p._mesh_root.reset_physics_interpolation()


func _in_chair() -> bool:
	return p.inside == c.cabin and c.cabin.riders.has(p) and c.cabin.riders[p].chair >= 0
