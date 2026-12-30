class_name FuelCan
extends Carryable

## A 20 L jerrycan. Its weight follows its contents, so a full can is a
## two-hand lug and an empty one swings about - which is also how an attentive
## player can tell a can is empty without being told. A slot down its sides
## shows the petrol inside.
##
## Pouring (the user, 2026-12-23): first the cap comes off and hangs on its
## strap. Into the van its lip rests just over the filler, the can out from the flank on
## the pourer's side wherever they stand (List 8), and it tips further as it empties; under a tap it is held up with its open neck
## below the spout. The petrol is seen running from the one mouth into the other
## and the bar in its side moves. Let go: upright, cap back on.

const CAPACITY := 20.0
const EMPTY_MASS := 2.0
const KG_PER_L := 0.8

const SPOUT_TIP := Vector3(-0.161, 0.546, 0) ## the neck's mouth, in the can's own frame ...
const NECK := Vector3(-0.454, 0.891, 0)      ## ... and the way it points
const TILT_FULL := 68.0                      ## degrees over when it starts to run ...
const TILT_EMPTY := 96.0                     ## ... and for the last drop (further, its shoulder is in the flank)
const POUR_REACH := 1.7                      ## m from the filler, along the ground: further off no arm gets it there
const POUR_SIDE := 30.0                      ## degrees it stands off to the pourer's side, seen from above
const TILT_FILL := -16.0                     ## under a tap: leaning back, the mouth up
const FLANK_X := -1.195                      ## the van's left side, in its body's frame
const BODY_BOX := AABB(Vector3(-0.18, 0.0, -0.094), Vector3(0.36, 0.465, 0.188))   ## the can without neck and grips
const LIFT_S := 0.42                         ## s from the button to the first petrol: cap off, can in place
const CAP_S := 0.28                          ## s for the cap to come off or go back on
const SLOT_LOW := 0.07                       ## the level slot, bottom and height
const SLOT_H := 0.34

var litres := CAPACITY
var _poured := 0.0               ## L out of it in this go at a tank (the bar)
var _poured_all := false         ## ... which is over: the next pour starts from nothing
var _tip := 0.0                  ## 0 carried upright .. 1 at the filler
var _pour_s := 0.0               ## s it has been at the filler
var _flow_t := 0.0               ## > 0: petrol ran in the last moments
var _phase := 0.0
var _levels: Array[MeshInstance3D] = []
var _stream: Array[MeshInstance3D] = []
var _cap: Node3D = null
var _strap: MeshInstance3D = null
var _cap_k := 0.0                ## 0 screwed on .. 1 hanging on its strap
var _ask_t := 0.0                ## > 0: somebody is pouring from it or filling it now ...
var _ask_s := 0.0                ## ... for this many s
var _tap: Node3D = null          ## the tap it is held under, and where the spout ends in its frame
var _tap_at := Vector3.ZERO
var _van: Camper = null          ## the van being poured into
var _placing := false            ## the arms put it at the filler: driven there, touching nothing
var _from := Transform3D()       ## where that began
var _side := -1.0                ## the pourer stands towards the van's front (-1) or rear (1) ...
var _angle := -POUR_SIDE         ## ... and the can follows, degrees


static func create(fill := CAPACITY) -> FuelCan:
	var c := FuelCan.new()
	c.litres = fill
	return c


func _ready() -> void:
	item_name = "fuel can"
	kind = "fuel_can"
	_build()
	_update_mass()
	super._ready()


func _update_mass() -> void:
	mass = EMPTY_MASS + litres * KG_PER_L
	var k := clampf(litres / CAPACITY, 0.0, 1.0)
	for m in _levels:
		m.visible = k > 0.003
		m.scale.y = maxf(0.003, k)
		m.position.y = SLOT_LOW + SLOT_H * k * 0.5


func label() -> String:
	if litres <= 0.05:
		return "fuel can (empty)"
	if litres >= CAPACITY - 0.05:
		return "fuel can (full)"
	return "fuel can (%d L)" % int(round(litres))


## Asked every tick petrol is wanted out of or into it: true once it is open.
func open_up() -> bool:
	_ask_t = 0.1
	return _ask_s >= LIFT_S


## Hold it under a tap: `at` is the spout's end in the tap's own frame. True once petrol can run.
func under_tap(tap: Node3D, at: Vector3) -> bool:
	_tap = tap
	_tap_at = at
	return open_up()


func filled(amount: float) -> void:
	litres += amount
	_poured_all = true
	_update_mass()
	_refresh_prompt()
	if amount > 0.0005:
		_flow_t = 0.12


## Petrol goes, or is about to go, from it into a van.
func pouring_out() -> bool:
	return _tap == null and _van != null and (_ask_t > 0.0 or _pour_s > 0.0)


## Pour up to `amount` litres out; returns how much actually came out.
func pour(amount: float) -> float:
	if not holders.is_empty() and not two_handed and _pour_s < LIFT_S:
		return 0.0               # still being lifted to the neck, or out of reach of it
	var out := minf(amount, litres)
	if _poured_all and out > 0.0:
		_poured = 0.0
		_poured_all = false
	litres -= out
	_poured += out
	_update_mass()
	_refresh_prompt()
	if out > 0.0005:
		_flow_t = 0.12
		_tell_story()
	return out


## 0..1: how much of what this can give a tank with `room` L of room has run in. Let go half-way it stays where it was.
func poured_part(room: float) -> float:
	var still := minf(litres, room)
	if _poured_all:
		return 1.0 if still <= 0.1 else 0.0      # over: the can is empty or the tank full
	return _poured / maxf(_poured + still, 0.01)


## The opening waits for petrol to go into the van: the station's can, or any other they brought.
func _tell_story() -> void:
	if not is_inside_tree():
		return
	var story := get_tree().get_first_node_in_group("story") as Story
	if story != null and (has_meta("town_petrol") or (story.opening_mode and int(story.opening_steps[0]) >= 2)):      # not the half can poured in at home
		story.flags["town_fuel_filled"] = true


func _physics_process(delta: float) -> void:
	_ask_t = maxf(0.0, _ask_t - delta)
	_ask_s = _ask_s + delta if _ask_t > 0.0 else 0.0
	if _tap != null and (not is_instance_valid(_tap) or (_ask_t <= 0.0 and _tip <= 0.0)):
		_tap = null
	var at_filler := pouring and not holders.is_empty()
	if at_filler or (_ask_t > 0.0 and _tap == null):
		_van = _near_van()
	if not two_handed and at_filler and _van != null and not reaches(_van, holders[0]):
		at_filler = false
	_place(at_filler and not two_handed and _van != null, delta)
	if at_filler:
		_pour_s += delta
	else:
		_pour_s = 0.0
	if not two_handed:
		var tipped := (_ask_t > 0.0 and not holders.is_empty()) if _tap != null else (at_filler and _van != null)
		_tip = move_toward(_tip, 1.0 if tipped else 0.0, delta / 0.40)
		_phase += delta * (2.0 + minf(linear_velocity.length(), 5.0) * 1.3)
	super._physics_process(delta)
	if _placing and not holders.is_empty():
		_drive(delta)


## Can `p` hold a can to this van's filler from where they stand: on its side of the van, an arm and a can away?
static func reaches(van: Camper, p: Node3D) -> bool:
	var at := van._body_root.global_transform.affine_inverse() * p.global_position
	var f := van._body_root.global_transform.affine_inverse() * van.filler_point()
	return at.x < f.x and Vector2(at.x - f.x, at.z - f.z).length() < POUR_REACH


## Into the arms' way to the filler, or out of it (then it is carried as ever, and solid again).
func _place(on: bool, delta: float) -> void:
	if on:
		var b := _van._body_root.global_transform
		var to: Vector3 = b.basis.inverse() * ((holders[0] as Node3D).global_position - _van.filler_point())
		var bearing := rad_to_deg(atan2(to.z, -to.x))      # 0 straight out of the flank, + towards the rear
		if absf(bearing) > 12.0:
			_side = signf(bearing)
		_angle = move_toward(_angle, POUR_SIDE * _side, delta * 180.0) if _placing else POUR_SIDE * _side
	if on == _placing:
		return
	_placing = on
	if on:
		_from = global_transform.orthonormalized()
		collision_layer = 0
		collision_mask = 0
	elif stowed_in == null:
		_solid()
		linear_velocity = linear_velocity.limit_length(3.0)
		angular_velocity = Vector3.ZERO


func release(p) -> void:
	super.release(p)
	_see_past_tarp(p, false)
	if holders.is_empty():
		_place(false, 0.0)


## Exactly there each tick: weight and lag are for carrying, a can that hangs behind misses the hole.
func _drive(delta: float) -> void:
	linear_velocity = (_hold_target(holders[0]) - global_position) / delta - get_gravity() * delta
	var turn := (_hold_basis(0.0) * global_basis.orthonormalized().inverse()).get_rotation_quaternion()
	var ang := wrapf(turn.get_angle(), -PI, PI)
	angular_velocity = turn.get_axis() * ang / delta if absf(ang) > 0.0001 else Vector3.ZERO


func _process(delta: float) -> void:
	_flow_t = maxf(0.0, _flow_t - delta)
	var k := move_toward(_cap_k, 1.0 if _ask_t > 0.0 or _pour_s > 0.0 else 0.0, delta / CAP_S)
	if k != _cap_k:
		if _cap_k == 0.0 or k == 0.0:
			Sfx.play3d("click", global_position, -8.0)
		_cap_k = k
		_pose_cap()
	_draw_stream()


## The cap: three quarters of a turn and up off the neck, then over the side onto its strap.
func _pose_cap() -> void:
	if _cap == null:
		return
	var off := clampf(_cap_k / 0.5, 0.0, 1.0)
	var over := smoothstep(0.5, 1.0, _cap_k)
	var on := SPOUT_TIP + NECK * (0.006 + 0.055 * off)
	_cap.position = on.lerp(Vector3(-0.222, 0.385, 0.0), over)
	_cap.basis = Basis(Vector3.BACK, deg_to_rad(lerpf(27.0, 90.0, over))) * Basis(Vector3.UP, off * TAU * 0.75)
	lay(_strap, Vector3(-0.150, 0.455, 0.0), _cap.position)


## Puts a 1 m long rod from `a` to `b` (its parent's frame), `w` times as thick.
static func lay(rod: MeshInstance3D, a: Vector3, b: Vector3, w := 1.0) -> void:
	var d := b - a
	var l := maxf(d.length(), 0.001)
	var y := d / l if d.length() > 0.001 else Vector3.UP
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	rod.transform = Transform3D(Basis(x * w, y * l, x.cross(y) * w), (a + b) * 0.5)


const LIP := Vector3(-0.184, 0.534, 0)       ## the low edge of the tipped mouth


## Where petrol leaves it.
func _lip() -> Vector3:
	return global_transform * LIP


## From the one mouth into the other: out over the lip, then falling, wavering a little.
func _draw_stream() -> void:
	if _stream.is_empty():
		return
	var on := _flow_t > 0.0
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	if on and _tap != null and is_instance_valid(_tap):
		a = _tap.to_global(_tap_at)
		b = global_transform * (SPOUT_TIP - NECK * 0.02)
		# only while the open neck really is under the spout
		on = Vector2(a.x - b.x, a.z - b.z).length() < 0.05 and a.y > b.y and a.y - b.y < 0.6
	elif on and _van != null and is_instance_valid(_van):
		a = _lip()
		b = _van.filler_point() - Vector3.UP * 0.004
		on = a.distance_to(b) < 0.6
	else:
		on = false
	var n := _stream.size()
	var from := a
	for i in n:
		var rod := _stream[i]
		rod.visible = on
		if not on:
			continue
		var t := float(i + 1) / n
		var to := Vector3(lerpf(a.x, b.x, t), lerpf(a.y, b.y, t * t), lerpf(a.z, b.z, t))
		lay(rod, from, to, 1.0 + sin(_phase * 9.0 - i * 0.9) * 0.15)
		from = to


func _near_van() -> Camper:
	for n in get_tree().get_nodes_in_group("camper"):
		var c := n as Camper
		if c != null and c.filler_point().distance_to(global_position) < 3.5:
			return c
	return null


## At the filler: out from the flank on the pourer's side, further over the emptier it is.
## Under a tap: broad side to whoever fills it, leaning back so the mouth looks up.
func _pour_basis() -> Basis:
	if _tap != null:
		var z := _tap.global_basis.z.normalized()
		return Basis(Vector3.UP.cross(z), Vector3.UP, z) * Basis(Vector3.BACK, deg_to_rad(TILT_FILL))
	var tilt := lerpf(TILT_EMPTY, TILT_FULL, clampf(litres / CAPACITY, 0.0, 1.0)) + sin(_phase * 2.2) * 1.4
	var a := deg_to_rad(_angle)
	var away := Vector3(-cos(a), 0.0, sin(a))
	return _van._body_root.global_basis.orthonormalized() * Basis(away, Vector3.UP, away.cross(Vector3.UP)) * Basis(Vector3.BACK, deg_to_rad(tilt))


## 0 where the arms took it .. 1 at the filler.
func _lift_k() -> float:
	return smoothstep(0.0, LIFT_S - 0.06, _pour_s)


func _placed() -> bool:
	return (_tap != null and is_instance_valid(_tap)) or (_van != null and is_instance_valid(_van))


func _hold_target(p) -> Vector3:
	if two_handed:
		return super._hold_target(p)
	if not _placed():
		return _off_flank(p, super._hold_target(p), global_basis.orthonormalized(), 0.05)
	if _tap != null:
		if _ask_t <= 0.0:
			return super._hold_target(p)
		# it sinks a little as it gets heavy
		var under := _tap.to_global(_tap_at) + Vector3.DOWN * (0.13 + 0.05 * clampf(litres / CAPACITY, 0.0, 1.0))
		return under - _pour_basis() * SPOUT_TIP
	if not _placing:
		# out of reach it stays in the hands (the holder's own point for a pouring thing is at the filler)
		var was := pouring
		pouring = false
		var at := super._hold_target(p)
		pouring = was
		return _off_flank(p, at, global_basis.orthonormalized(), 0.05)
	var lip := _van.filler_point() + _van._body_root.global_basis.orthonormalized() * Vector3(-0.020, 0.026, 0.0)
	var out := _van._body_root.global_basis.orthonormalized() * Vector3(-0.46, 0.0, 0.0) * sin(PI * _lift_k())      # round the flank, not through it
	return _off_flank(p, _from.origin.lerp(lip - _pour_basis() * LIP, _lift_k()) + out, _hold_basis(0.0), 0.02)


## Beside the filler, held from outside: `at` moved straight out until no corner of the can, turned as `turn`, is
## nearer than `gap` m to the flank. The hands' own point is an arm ahead: standing close, that is in the van.
func _off_flank(p, at: Vector3, turn: Basis, gap: float) -> Vector3:
	var van := _near_van()
	if van == null:
		return at
	var b := van._body_root.global_transform.orthonormalized()
	var a := b.affine_inverse() * at
	var who: Vector3 = b.affine_inverse() * (p as Node3D).global_position
	if who.x > FLANK_X or absf(a.z - 1.9) > 1.6 or a.y > 2.6:
		return at
	var local := b.basis.inverse() * turn
	var near := -INF
	for i in 8:
		near = maxf(near, (local * BODY_BOX.get_endpoint(i)).x)
	a.x = minf(a.x, FLANK_X - gap - near)
	return b * a


## With petrol in the hands the tarp's back corner does not catch the eye: from beside the rear wheel it hid the
## filler behind it, and the key put the can down.
func grab(p) -> void:
	super.grab(p)
	_see_past_tarp(p, true)


func _see_past_tarp(p, on: bool) -> void:
	if not p is PlayerRig:
		return
	for van in get_tree().get_nodes_in_group("camper"):
		for corner in van.find_children("TarpCorner?", "Area3D", true, false):
			if on:
				(p as PlayerRig).ray.add_exception(corner)
			else:
				(p as PlayerRig).ray.remove_exception(corner)


func _hold_basis(yaw: float) -> Basis:
	if two_handed:
		return super._hold_basis(yaw)
	if _placing:
		return Basis(_from.basis.get_rotation_quaternion().slerp(_pour_basis().get_rotation_quaternion(), _lift_k()))
	# carried: an empty one swings, a full one barely moves
	var sway := deg_to_rad(lerpf(8.0, 2.0, heaviness())) * clampf(linear_velocity.length() / 3.0, 0.0, 1.0)
	var carry := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, sin(_phase) * sway)
	if _tip <= 0.0 or not _placed():
		return carry
	var k := smoothstep(0.0, 1.0, _tip)
	return Basis(carry.get_rotation_quaternion().slerp(_pour_basis().get_rotation_quaternion(), k))


func _build() -> void:
	var red := ToonMat.make(Color(0.78, 0.09, 0.11), 0.010)
	var dark := ToonMat.make(Color(0.13, 0.13, 0.15), 0.008)
	var pale := ToonMat.make(Color(0.86, 0.87, 0.89), 0.0)
	var petrol := ToonMat.make(Color(0.10, 0.09, 0.10), 0.0)
	add_child(Build.box(Vector3(0.36, 0.40, 0.165), red, Vector3(0, 0.215, 0), Vector3.ZERO, "Body"))
	add_child(Build.box(Vector3(0.33, 0.03, 0.14), dark, Vector3(0, 0.012, 0), Vector3.ZERO, "Foot"))
	add_child(Build.box(Vector3(0.28, 0.06, 0.15), red, Vector3(0.015, 0.435, 0), Vector3.ZERO, "Shoulder"))
	# the pressed X on both faces, left of the level slot
	for s in [-1.0, 1.0]:
		for r in [48.0, -48.0]:
			add_child(Build.box(Vector3(0.32, 0.028, 0.016), red, Vector3(-0.045, 0.22, 0.086 * s), Vector3(0, 0, r), "Rib"))
	# three carrying bars on two posts
	for hz in [-0.045, 0.0, 0.045]:
		add_child(Build.box(Vector3(0.19, 0.022, 0.022), dark, Vector3(0.05, 0.525, hz), Vector3.ZERO, "Grip"))
	for hx in [-0.035, 0.135]:
		add_child(Build.box(Vector3(0.025, 0.08, 0.12), dark, Vector3(hx, 0.49, 0), Vector3.ZERO, "GripPost"))
	# a short wide neck leaning to -X, open under a cap that hangs on a strap
	var hole := ToonMat.make(Color(0.03, 0.03, 0.04), 0.0)
	add_child(Build.cyl(0.034, 0.11, dark, SPOUT_TIP - NECK * 0.057, Vector3(0, 0, 27), 14, "Neck"))
	add_child(Build.cyl(0.040, 0.016, pale, SPOUT_TIP - NECK * 0.009, Vector3(0, 0, 27), 16, "NeckLip"))
	add_child(Build.cyl(0.030, 0.004, hole, SPOUT_TIP, Vector3(0, 0, 27), 16, "NeckHole"))
	_cap = Node3D.new()
	_cap.name = "Cap"
	add_child(_cap)
	_cap.add_child(Build.cyl(0.046, 0.030, dark, Vector3.ZERO, Vector3.ZERO, 14, "CapDisc"))
	_cap.add_child(Build.box(Vector3(0.075, 0.016, 0.016), pale, Vector3(0, 0.021, 0), Vector3.ZERO, "CapGrip"))
	_strap = Build.cyl(0.005, 1.0, dark, Vector3.ZERO, Vector3.ZERO, 6, "Strap")
	add_child(_strap)
	_pose_cap()
	# the level window, framed: both faces and the narrow end
	var slots := [[Vector3(0.145, 0, 0.0835), Vector3(0.055, SLOT_H, 0.006)], [Vector3(0.145, 0, -0.0835), Vector3(0.055, SLOT_H, 0.006)],
		[Vector3(0.181, 0, 0), Vector3(0.006, SLOT_H, 0.07)]]
	for e in slots:
		var at: Vector3 = e[0]
		var sz: Vector3 = e[1]
		var mid := at + Vector3(0, SLOT_LOW + SLOT_H * 0.5, 0)
		var rim := Vector3(0.003 if sz.x < 0.01 else sz.x + 0.013, SLOT_H + 0.008, 0.003 if sz.z < 0.01 else sz.z + 0.013)
		add_child(Build.box(rim, dark, mid, Vector3.ZERO, "SlotRim"))
		add_child(Build.box(sz, pale, mid, Vector3.ZERO, "Slot"))
		var lv := Build.box(Vector3(maxf(0.0105, sz.x - 0.010), SLOT_H, maxf(0.0105, sz.z - 0.010)), petrol, at, Vector3.ZERO, "Level")
		add_child(lv)
		_levels.append(lv)
	_build_stream()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.36, 0.52, 0.17)
	cs.shape = sh
	cs.position = Vector3(0, 0.26, 0)
	add_child(cs)


func _build_stream() -> void:
	var wet := ToonMat.make(Color(0.80, 0.12, 0.12), 0.0, 0.4, Color(0.25, 0.02, 0.02))
	for i in 7:
		var rod := Build.cyl(0.014, 1.0, wet, Vector3.ZERO, Vector3.ZERO, 8, "Stream")
		rod.top_level = true
		rod.visible = false
		rod.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(rod)
		_stream.append(rod)
