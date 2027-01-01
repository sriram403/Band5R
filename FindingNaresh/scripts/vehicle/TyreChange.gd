extends Node3D
## Changing a wheel by hand, for one or two people: the jack and the brace off the
## back doors, the jack under the sill and cranked, five nuts one by one, the flat
## off, another wheel on, nuts, down. The state is what is physically there (`hub`,
## `nuts`, `raised`), never a list of steps, so the order is the players' own.
## Camper decides which wheel it is (flat_index) and how the van drives on it.

const JACK := preload("res://scripts/items/Jack.gd")
const BRACE := preload("res://scripts/items/WheelBrace.gd")
const NUT_HAND := preload("res://scripts/vehicle/NutHand.gd")

const NUTS := 5
const NUT_TIME := 1.2          ## s on the brace for one nut
const UP_TIME := 5.0           ## s of cranking for one person
const DOWN_TIME := 3.0
const TURNS := 10.0            ## turns of the crank from ground to clear
const CLEAR := 0.51            ## m the hub's centre stands over the ground, jacked up
const HIGH := 0.92             ## `raised` from which a wheel goes on or comes off
const NUT_RING := SpareWheel.NUT_RING
const NUT_OUT := 0.196         ## m from the wheel's centre to a tight nut
const JACK_Z := -1.33          ## van frame: right behind the front wheel
const JACK_TALL := 1.55         ## from the ground past the tip and shaft of the painted arrow
const POINT_Y := 0.40          ## body frame: the underside of the jack point

var c: Camper
var hub := "wheel"             ## on the hub: "wheel", "flat" or "empty"
var nuts: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]     ## 0 tight .. 1 off
var raised := 0.0              ## 0 on the ground .. 1 hanging clear
var flat_on_back := false      ## an old flat hangs on the spare's mount
var spare_out := false         ## the spare is off its mount, not on the hub yet
var red_on := -1               ## the front wheel with the winter wheel's red rim, -1 none
var red_back := false          ## what hangs on the back has it
var active := false            ## a wheel is being changed
var jack: Carryable
var brace: Carryable
var jack_side := 1.0           ## which sill the jack stands under: -1 left, 1 right

var _jack_clamp: Node3D
var _brace_clamp: Node3D
var _spot: Node3D              ## where the jack stands under the sill
var _spot_at := Vector3.ZERO
var _van_at := Vector3.ZERO    ## the van's place when the jack went under
var _base_r: float = 0.44       ## m the hub stood over the ground before the jack
var _dir := 1.0                ## which way this press cranks
var _clicks := 0
var _tilted := false
var _wheel_area: Area3D
var _jack_area: Area3D
var _nut_areas: Array[Area3D] = []
var _nut_nodes: Array[Node3D] = []
var _studs: Array[Node3D] = []
var nut_by: Array[int] = [-1, -1, -1, -1, -1]          ## whose hand (or pocket) an undone nut is in: 0 P1, 1 P2, -1 nobody's yet
var _fall: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.0]    ## 0 on the stud .. 1 in the hand
var _hands: Array[Node3D] = [null, null]               ## each player's free hand with nuts in it (NutHand)
var _look: Node3D              ## the brace as drawn on a nut
var _work_nut := -1
var _work_t := 0.0
var _flat_roll := 0.0
var _missing_t := 0.0
var home_hold := false          ## New game: the van stands at home without its wheel and stays there until one is on (HomeStart)
var _ghost: Node3D              ## the outline of the missing wheel on the bare hub
var dug_in := false            ## the wheel just came off: the bare hub drags the van to a stop
var warned := false            ## it wobbles and rattles on loose nuts
var _loose_run := 0.0          ## m driven on nuts that are not all tight
var _rattle := 0.0


func setup(van: Camper) -> void:
	c = van
	name = "TyreChange"
	var black := ToonMat.make(Color(0.10, 0.10, 0.11), 0.006)
	var red := ToonMat.make(Color(0.86, 0.10, 0.10), 0.006)
	var steel := ToonMat.make(Color(0.55, 0.57, 0.60), 0.0, 0.4)
	for s: float in [-1.0, 1.0]:
		c._body_root.add_child(Build.box(Vector3(0.10, 0.28, 0.12), red,
			Vector3(s * 0.98, POINT_Y + 0.14, JACK_Z), Vector3.ZERO, "JackPoint"))
		_paint_mark(s)
	_setup_mount(black, red)
	# the tools on the inner side of the left back door
	_jack_clamp = VanStore.door_place(c, "jack", _take)
	_brace_clamp = VanStore.door_place(c, "wheel_brace", _take)
	for kind: String in ["jack", "wheel_brace"]:
		preload("res://scripts/vehicle/StoreOutline.gd").add(c, kind)
	_spot = Node3D.new()
	_spot.name = "JackSpot"
	add_child(_spot)
	_build_areas()
	for k in NUTS:
		var n := Node3D.new()
		n.name = "LooseNut%d" % k
		n.add_child(SpareWheel.nut("Hex"))
		n.visible = false
		add_child(n)
		_nut_nodes.append(n)
		var stud := Build.cyl(0.010, 0.15, steel, Vector3.ZERO, Vector3(0, 0, 90), 8, "Stud%d" % k)
		stud.visible = false
		add_child(stud)
		_studs.append(stud)
	_look = BRACE.make_look()
	_look.visible = false
	add_child(_look)
	tools_home()


# --- the painted jacking marks ---------------------------------------------------

var _lit := {}                 ## side -> the arrow as it glows while somebody brings the jack

## On both sills over the jack point: red and white stripes and an arrow down to them. The one at the flat glows
## while a player carries the jack.
func _paint_mark(s: float) -> void:
	var white := ToonMat.make(Color(0.93, 0.93, 0.94), 0.006)
	var paint := ToonMat.make(Color(0.80, 0.08, 0.10), 0.0)
	var m := Node3D.new()
	m.name = "JackMark"
	m.position = Vector3(s * 1.19, 0.0, JACK_Z)
	if s < 0.0:
		m.rotation.y = PI
	c._body_root.add_child(m)
	m.add_child(Build.box(Vector3(0.02, 0.38, 0.26), white, Vector3(0, 1.12, 0), Vector3.ZERO, "Plate"))
	m.add_child(Build.box(Vector3(0.12, 0.13, 0.42), white, Vector3(0.05, 0.70, 0), Vector3.ZERO, "SillPaint"))
	for k in 3:
		m.add_child(Build.box(Vector3(0.126, 0.134, 0.07), paint, Vector3(0.05, 0.70, (k - 1) * 0.14), Vector3.ZERO, "SillPaint"))
	_arrow(m, paint, 0.012)
	var lit := Node3D.new()
	lit.name = "Glow"
	lit.visible = false
	m.add_child(lit)
	_arrow(lit, ToonMat.flat(Color(1.0, 0.10, 0.08)), 0.020)
	_lit[s] = lit
	# the good side: looking there with the jack says where it does go
	var a := Build.interact_area(Vector3(0.40, 1.0, 0.45), Vector3(s * 1.36, 0.75, JACK_Z), "", func(_p): pass, "OtherSill")
	a.set_meta("prompt_fn", func(_p) -> String: return "")
	a.set_meta("held_blocked_fn", func(_p, item) -> String:
		return "The flat is on the other side" if _can_place(item) and side() != s else "")
	a.collision_layer = 0
	c._body_root.add_child(a)
	_other[s] = a

var _other := {}               ## side -> the zone there that says "the other side"


func _arrow(to: Node3D, mat: Material, x: float) -> void:
	to.add_child(Build.box(Vector3(0.012, 0.17, 0.07), mat, Vector3(x, 1.20, 0), Vector3.ZERO, "Shaft"))
	var tip := PrismMesh.new()
	tip.size = Vector3(0.20, 0.15, 0.012)
	to.add_child(Build.node(tip, mat, Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, PI), Vector3(x, 1.04, 0)), "Tip"))


func _show_marks() -> void:
	var carried := _alive(jack) and _can_place(jack) and not jack.holders.is_empty()
	for s: float in _lit:
		(_lit[s] as Node3D).visible = carried and s == side()
		_switch(_other[s], carried and s != side())


# --- hanging a wheel on the back --------------------------------------------------

const HANG_TIME := 2.0         ## s of holding E
const HANG_STEPS := 5.0        ## heaves up onto the mount
const DOTS := 16
var hang_u := 0.0              ## 0 in the hands .. 1 on the mount with the strap tight
var _hang_item: Carryable
var _hang_idle := 0.0
var _hang_step := 0
var _hang_from := Transform3D.IDENTITY
var _hang_look: MeshInstance3D
var _strap: Node3D
var _dots: Array[MeshInstance3D] = []


func _setup_mount(black: Material, red: Material) -> void:
	_hang_look = Build.node(SpareWheel.tyre_mesh(false), SpareWheel.rubber(), Transform3D.IDENTITY, "HangingWheel") as MeshInstance3D
	SpareWheel.add_rim(_hang_look, 1.0)
	_hang_look.visible = false
	c._body_root.add_child(_hang_look)
	# what the wheel sits on: an iron cross with three bare bolts, plain to see while nothing hangs there
	var iron := ToonMat.make(Color(0.30, 0.31, 0.33), 0.006)
	var cross := Node3D.new()
	cross.name = "WheelBracket"
	cross.position = Vector3(c.back_doors.SPARE_X, 2.05, 3.0)
	c._body_root.add_child(cross)
	for turn: float in [45.0, -45.0]:
		cross.add_child(Build.box(Vector3(0.62, 0.07, 0.03), iron, Vector3.ZERO, Vector3(0, 0, turn), "Arm"))
	for k in 3:
		var a := TAU * k / 3.0
		cross.add_child(Build.cyl(0.014, 0.12, iron, Vector3(sin(a) * 0.10, cos(a) * 0.10, 0.06), Vector3(90, 0, 0), 8, "Bolt"))
	Build.join(cross)
	c.back_doors.carry(cross, 1.0)
	# the strap runs from the left hook across the wheel to the right one
	_strap = Node3D.new()
	_strap.name = "WheelStrap"
	_strap.position = Vector3(c.back_doors.SPARE_X - 0.47, 2.21, 3.0)
	c._body_root.add_child(_strap)
	c.back_doors.carry(_strap, 1.0)
	_strap.add_child(Build.box(Vector3(0.94, 0.05, 0.012), black, Vector3(0.47, 0, 0.365), Vector3.ZERO, "Across"))
	_strap.add_child(Build.box(Vector3(0.012, 0.05, 0.37), black, Vector3(0, 0, 0.185), Vector3.ZERO, "Left"))
	_strap.add_child(Build.box(Vector3(0.012, 0.05, 0.37), black, Vector3(0.94, 0, 0.185), Vector3.ZERO, "Right"))
	_strap.add_child(Build.box(Vector3(0.09, 0.075, 0.03), red, Vector3(0.80, 0, 0.375), Vector3.ZERO, "Ratchet"))
	for k in DOTS:
		var a := TAU * k / DOTS
		var dot := Build.sphere(0.026, ToonMat.flat(Color(0.10, 0.10, 0.11)), Vector3(c.back_doors.SPARE_X + sin(a) * 0.51, 2.05 + cos(a) * 0.51, 3.06), Vector3.ONE, "HangDot%d" % k) as MeshInstance3D
		dot.visible = false
		c._body_root.add_child(dot)
		c.back_doors.carry(dot, 1.0)
		_dots.append(dot)
	var mount := c._body_root.get_node("SpareMount")
	mount.set_meta("held_blocked_fn", func(_p, item) -> String:
		return "The old flat hangs here: take it off first" if flat_on_back and item is SpareWheel and item.kind == "spare_wheel" else "")
	mount.set_meta("held_prompt_fn", func(p, item) -> String:
		var hang := _hang_prompt(p, item)
		return hang if hang != "" else c.back_doors.word())
	mount.set_meta("held_action", func(p, item, dt: float, first: bool):
		if _hang_prompt(p, item) != "":
			_hang_use(p, item, dt, first)
		elif first:
			c.back_doors.use(p))
	mount.set_meta("progress_fn", func(p) -> float: return hang_u if p.held != null and _hang_prompt(p, p.held) != "" else -1.0)


func _hang_prompt(_p, item) -> String:
	if not (item is SpareWheel) or (item.kind == "van_wheel" and c.tyre_flat):
		return ""
	if flat_on_back or not c._mount_empty():
		return ""
	return "Hold to hang the old flat on the back" if item.kind == "flat_wheel" else "Hold to mount the spare on the back"


func _hang_use(p, item, dt: float, first: bool) -> void:
	if not (item is SpareWheel) or (item.kind == "van_wheel" and c.tyre_flat) or not c._mount_empty():
		return
	if first or _hang_item != item:
		_hang_stop()
		_hang_item = item
		_hang_from = c._body_root.global_transform.affine_inverse() * item.global_transform.orthonormalized() * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO)
		_hang_look.mesh = SpareWheel.tyre_mesh((item as SpareWheel).flat)
		_hang_step = 0
	_hang_idle = 0.0
	hang_u = minf(1.0, hang_u + dt / HANG_TIME)
	c.tyre_work = hang_u * HANG_TIME
	if hang_u < 1.0:
		return
	_hang_stop()
	p.drop_held()
	red_back = item.red
	item.queue_free()
	if item.kind == "flat_wheel":
		flat_on_back = true
	else:
		c.spare_available = true
		spare_out = false
	Sfx.play3d("latch", c._spare_mesh.global_position, -2.0)
	_changed()


## Let go too early, or done: the wheel is in the hands again, or on the mount.
func _hang_stop() -> void:
	if _alive(_hang_item):
		_hang_item.visible = true
	_hang_item = null
	hang_u = 0.0
	c.tyre_work = 0.0


func _draw_hang(delta: float) -> void:
	_hang_idle += delta
	if hang_u > 0.0 and (_hang_idle > 0.15 or not _alive(_hang_item) or _hang_item.holders.is_empty()):
		_hang_stop()
	var on := hang_u > 0.0
	_hang_look.visible = on
	if on:
		_hang_item.visible = false
		# up in heaves for the first two thirds, then the strap
		var w := clampf(hang_u / 0.66, 0.0, 1.0) * HANG_STEPS
		var up := clampf((floorf(w) + smoothstep(0.0, 1.0, w - floorf(w))) / HANG_STEPS, 0.0, 1.0)
		_hang_look.transform = _hang_from.interpolate_with(c._spare_mesh.transform, up)
		var step := int(hang_u * 8.0)
		if step != _hang_step:
			_hang_step = step
			Sfx.play3d("hit_soft" if hang_u < 0.66 else "click", c._spare_mesh.global_position, -8.0)
	var tight := clampf((hang_u - 0.66) / 0.34, 0.0, 1.0) if on else 1.0
	_strap.visible = tight > 0.0 and (on or c._spare_mesh.visible)
	_strap.scale.x = maxf(tight, 0.02)
	for k in DOTS:
		_dots[k].visible = on
		if on:
			_dots[k].material_override = ToonMat.flat(Color(0.95, 0.08, 0.08) if k < hang_u * DOTS else Color(0.10, 0.10, 0.11))


func _build_areas() -> void:
	_wheel_area = Build.interact_area(Vector3(0.36, 0.95, 0.95), Vector3.ZERO, "Wheel", _press_wheel, "WheelArea")
	_wheel_area.set_meta("prompt_fn", func(p) -> String:
		return "Pull the wheel off" if p.seat == null and can_pull() else "")
	_wheel_area.set_meta("blocked_fn", func(p) -> String:
		if p.seat != null or can_pull():
			return ""
		if hub == "empty":
			return "Bare hub"
		return "Flat tyre" if hub == "flat" else "Wheel")
	_wheel_area.set_meta("held_prompt_fn", _held_wheel_prompt)
	_wheel_area.set_meta("held_action", _held_wheel_use)
	_wheel_area.set_meta("progress_fn", _nut_progress)
	add_child(_wheel_area)

	_jack_area = Build.interact_area(Vector3(0.80, JACK_TALL, 0.32), Vector3.ZERO, "Jack", _press_jack, "JackArea")
	_jack_area.set_meta("prompt_fn", func(p) -> String:
		if p.seat != null or not jack_placed():
			return ""
		if _brace_first(p):
			return "Take the wheel brace"
		if raised <= 0.0 and hub == "wheel":
			return "Take the jack"
		return "Crank the jack up" if _want_dir() > 0.0 else "Crank the jack down")
	_jack_area.set_meta("blocked_fn", func(p) -> String:
		return "Jack point" if p.seat == null and not jack_placed() else "")
	_jack_area.set_meta("progress_fn", func(_p) -> float: return -1.0 if _dir == 0.0 else (raised if _dir > 0.0 else 1.0 - raised))
	_jack_area.set_meta("hold_fn", func(_p, dt: float):
		if _dir != 0.0:
			crank(_dir, dt))
	_jack_area.set_meta("held_prompt_fn", func(_p, item) -> String:
		return "Put the jack under the red mark" if _can_place(item) else "")
	_jack_area.set_meta("held_action", func(_p, item, _dt: float, first: bool):
		if first and _can_place(item):
			place_jack())
	add_child(_jack_area)

	for k in NUTS:
		var a := Build.interact_area(Vector3(0.12, 0.13, 0.13), Vector3.ZERO, "Wheel nut", func(_p): pass, "NutArea%d" % k)
		a.set_meta("prompt_fn", func(_p) -> String: return "")
		a.set_meta("blocked_fn", func(p) -> String:
			if p.seat != null:
				return ""
			return ("Bare stud" if c.nuts_found or not c.wheel_off else "Bare stud: the nut sheared off") if nuts[k] >= 1.0 else "Wheel nut")
		a.set_meta("held_prompt_fn", func(p, item) -> String:
			return _held_wheel_prompt(p, item))
		a.set_meta("held_action", _held_wheel_use)
		a.set_meta("progress_fn", _nut_progress)
		add_child(a)
		_nut_areas.append(a)


# --- what can be done -----------------------------------------------------------

func side() -> float:
	return -1.0 if c.flat_index() == 0 else 1.0


func jack_placed() -> bool:
	return _alive(jack) and jack.stowed_in == _spot


func nuts_off() -> int:
	var n := 0
	for u in nuts:
		if u >= 1.0:
			n += 1
	return n


func can_pull() -> bool:
	return active and hub == "flat" and raised >= HIGH and nuts_off() == NUTS


func can_fit(item) -> bool:
	return active and hub == "empty" and raised >= HIGH and (item.kind == "spare_wheel" or item.kind == "van_wheel"
		or (item.kind == "flat_wheel" and not c.wheel_off))      # no spare: the flat goes back on, never stuck on the jack


## A nut turns off while the flat is on, and on once another wheel is. After the
## ramp the old ones are sheared: nothing to turn until new ones are found.
func can_turn(k: int) -> bool:
	if not active:
		return false
	if hub == "flat":
		return nuts[k] < 1.0
	return hub == "wheel" and nuts[k] > 0.0 and (c.nuts_found or not c.wheel_off)


func _can_place(item) -> bool:
	return item.kind == "jack" and active and not jack_placed() and c.linear_velocity.length() < 0.8      # a parked van on a hill still trembles at 0.2 to 0.3


func _want_dir() -> float:
	return 1.0 if hub != "wheel" and raised < 1.0 else -1.0


func _alive(it) -> bool:          # untyped: it may be a freed one
	return is_instance_valid(it) and not it.is_queued_for_deletion()


# --- doing it -------------------------------------------------------------------

func _take(p, item) -> void:
	if item == null:
		return
	p.pick_up(item)
	if p.held == item:
		item.global_position = p.hold_point(item)
		item.linear_velocity = Vector3.ZERO
		item.reset_physics_interpolation()


func _press_wheel(p) -> void:
	pull_wheel(p)


## The very nut this player looks at, if the brace can turn it now, or -1. Looking
## between two nuts, or at one that is done, turns none (the user, 2026-12-23).
const ON_NUT := 0.055            ## m the look may pass from the nut's middle (the nut and its hole)

func _aim_nut(p) -> int:
	var eye: Transform3D = p.head.global_transform
	var best := -1
	var near := ON_NUT
	for k in NUTS:
		var seat := _nut_seat(k)
		var to := seat.origin + seat.basis.x * 0.06 * nuts[k] - eye.origin      # where the nut is drawn
		var along := to.dot(-eye.basis.z)
		var off := (to + eye.basis.z * along).length()
		if along > 0.0 and off < near:
			near = off
			best = k
	return best if best >= 0 and can_turn(best) else -1


func _held_wheel_prompt(p, item) -> String:
	if can_fit(item):
		return "Put the flat back on" if item.kind == "flat_wheel" else "Put the wheel on"
	if item.kind == "wheel_brace" and _aim_nut(p) >= 0:
		return "Undo the nut" if hub == "flat" else "Tighten the nut"
	if item.kind == "wheel_brace" and can_pull():
		return "Pull the wheel off"
	return "Put the jack under the red mark" if _can_place(item) else ""


## The nut the brace is on now: how far off, or how far on.
func _nut_progress(p) -> float:
	var k := _aim_nut(p) if p.held != null and p.held.kind == "wheel_brace" else -1
	return -1.0 if k < 0 else (nuts[k] if hub == "flat" else 1.0 - nuts[k])


func _held_wheel_use(p, item, dt: float, first: bool) -> void:
	if item.kind == "wheel_brace":
		var k := _aim_nut(p)       # keep holding and look at the next one: the brace goes there
		if k >= 0:
			turn_nut(k, dt, p)
			return
	if not first:
		return
	if can_fit(item):
		fit_wheel(p, item)
	elif item.kind == "wheel_brace" and can_pull():
		pull_wheel(p)
	elif _can_place(item):
		place_jack()


## The wheel brace dropped at the jack lies in or behind it, where the jack's own prompt hid it for good (the user,
## 2026-12-24). It comes first when it is what they look at, or when nuts still have to go on and the jack is down.
func _brace_first(p) -> bool:
	if not _alive(brace) or brace.stowed_in != null or not brace.holders.is_empty() or p.held != null:
		return false
	var at: Vector3 = brace.global_transform * Vector3(0.12, 0.15, 0)
	if at.distance_to(_spot_at) > 1.0:
		return false
	if raised <= 0.0 and hub == "wheel" and nuts.max() > 0.0:
		return true
	var eye: Vector3 = p.cam.global_position
	var to: Vector3 = -p.cam.global_basis.z
	return (at - eye).cross(to).length() < 0.16


func _press_jack(p) -> void:
	if not jack_placed():
		return
	_dir = 0.0
	if _brace_first(p):
		_take(p, brace)
		return
	if raised <= 0.0 and hub == "wheel":
		_take(p, jack)
		return
	_dir = _want_dir()


func place_jack() -> void:
	if not _alive(jack):
		return
	jack_side = side()
	# a van on the jack is held: without the handbrake it dropped a fifth of the way
	# up and the jack jumped out from under it (the user, 2026-12-23)
	if not Plant.on("jack_no_brake"):
		c.set_parking_brake(true)
	_put_spot()
	jack.stow(_spot)
	Sfx.play3d("hit_metal", _spot_at, -4.0)


func _put_spot() -> void:
	var contact := c._body_root.to_global(Vector3(jack_side * 0.98, POINT_Y, JACK_Z))
	var up := c.global_basis.y.normalized()
	_spot_at = contact - up * ((contact.y - _ground(contact).y) / up.y)
	if Plant.on("jack_offset"):
		_spot_at += c.global_basis.x * jack_side * 0.04
	_van_at = c.global_position
	_base_r = standing_radius()
	_pose_spot()


func _pose_spot() -> void:
	var b := c.global_basis.orthonormalized()
	if jack_side < 0.0:
		b = b * Basis(Vector3.UP, PI)       # the crank always points out from the van
	_spot.global_transform = Transform3D(b, _spot_at)


## One tick on the crank. dir 1 lifts, -1 lowers.
func crank(dir: float, dt: float) -> void:
	if not jack_placed() or (dir < 0.0 and raised <= 0.0) or (dir > 0.0 and raised >= 1.0):
		return
	if raised <= 0.0:
		_base_r = standing_radius()
		_van_at = c.global_position
	raised = clampf(raised + dir * dt / (UP_TIME if dir > 0.0 else DOWN_TIME), 0.0, 1.0)
	var click := int(raised * TURNS)
	if click != _clicks:
		_clicks = click
		Sfx.play3d("click", _spot_at + Vector3.UP * 0.2, -6.0, 0.05, 0.8 + raised * 0.3)
	if raised <= 0.0:
		Sfx.play3d("hit_soft", wheel_centre(), -4.0)
		_settle()
	elif raised >= 1.0:
		Sfx.play3d("creak", wheel_centre(), -6.0)
	_changed()


## One tick of the brace on nut k, by player p: undone it goes into their hand, tightened it comes out of it.
func turn_nut(k: int, dt: float, p = null) -> void:
	if not can_turn(k):
		return
	if p != null:
		if hub == "flat":
			nut_by[k] = p.index
		elif nuts[k] >= 1.0:
			_nut_from(k, p.index)
	if _work_nut != k or _work_t <= 0.0:
		Sfx.play3d("click", _nut_seat(k).origin, -6.0)
	_work_nut = k
	_work_t = 0.12
	var before := nuts[k]
	if hub == "flat":
		nuts[k] = minf(1.0, before + dt / NUT_TIME)
		if before < 0.02:
			Sfx.play3d("creak", _nut_seat(k).origin, -8.0, 0.05, 1.3)
		if nuts[k] >= 1.0:
			_work_t = 0.0
			Sfx.play3d("hit_metal", _nut_seat(k).origin, -10.0, 0.1, 1.6)
	else:
		nuts[k] = maxf(0.0, before - dt / NUT_TIME)
		if nuts[k] <= 0.0:
			_work_t = 0.0
			Sfx.play3d("creak", _nut_seat(k).origin, -4.0, 0.05, 1.5)
	if int(before * 5.0) != int(nuts[k] * 5.0):
		Sfx.play3d("tick", _nut_seat(k).origin, -8.0)
	_changed()


## Which nut goes on stud k: one of this player's own, else the partner hands one over.
func _nut_from(k: int, who: int) -> void:
	if nut_by[k] == who:
		return
	for j in NUTS:
		if j != k and nuts[j] >= 1.0 and nut_by[j] == who:
			nut_by[j] = nut_by[k]
			nut_by[k] = who
			return
	if nut_by[k] < 0:
		nut_by[k] = who


## Off the hub and into this player's hands; a brace they held goes down beside them.
func pull_wheel(p) -> void:
	if not can_pull():
		return
	if p.held != null:
		var tool: Carryable = p.held
		p.drop_held()
		var beside := _ground(c.global_transform * Vector3(side() * 1.75, 0.0, -Camper.WHEELBASE + 0.95))
		tool.global_transform = Transform3D(c.global_basis.orthonormalized(), beside + Vector3.UP * 0.06)
		tool.linear_velocity = Vector3.ZERO
		tool.angular_velocity = Vector3.ZERO
		tool.reset_physics_interpolation()
	hub = "empty"
	var w := SpareWheel.called(SpareWheel.make_flat(), "FlatWheel", red_on == c.flat_index())
	if w.red:
		red_on = -1
	get_tree().get_first_node_in_group("world_root").add_child(w)
	w.global_transform = _off_hub(0.40)
	w.reset_physics_interpolation()
	p.pick_up(w)
	Sfx.play3d("hit_soft", wheel_centre(), 0.0)
	_changed()


## A loose wheel's place `out` m outside the hub, its outer face (+Z) away from the van.
func _off_hub(out: float) -> Transform3D:
	var b := c.global_basis.orthonormalized()
	return Transform3D(b * Basis(Vector3.UP, side() * PI * 0.5), wheel_centre() + b.x * side() * out)


## Driving on nuts that are not all tight: with some tight it wobbles and rattles
## first, then the wheel comes off. The fewer that hold, the sooner.
func _run_loose(delta: float, speed: float) -> void:
	warned = false
	if not active or hub == "empty" or raised > 0.0 or nuts.max() <= 0.0:
		_loose_run = 0.0
		return
	if speed < 0.5 or c.freeze:
		return
	_loose_run += speed * delta
	var tight := 0
	for u in nuts:
		if u <= 0.0:
			tight += 1
	var last := 4.0 + 8.0 * tight        # m
	if _loose_run >= last:
		_come_off()
		return
	if _loose_run < last * 0.3:
		return
	warned = true
	var worse := _loose_run / last
	var holder := c._wheel_meshes[c.flat_index()]
	holder.global_basis = Basis(c.global_basis.z.normalized(), sin(_loose_run * 4.5) * 0.10 * worse) * holder.global_basis
	_rattle += speed * delta
	if _rattle > 0.7:
		_rattle = 0.0
		Sfx.play3d("hit_metal", wheel_centre(), lerpf(-10.0, 0.0, worse), 0.15, 1.2)
		c.apply_impulse(c.global_basis.y * 200.0 * worse, wheel_centre() - c.global_position)


## The wheel runs on ahead by itself, the van goes down on the hub. The nuts that were still on are picked
## up by whoever comes to the hub (_give_nuts), so it can all be put back on.
func _come_off() -> void:
	var was_flat := hub == "flat"
	var w := SpareWheel.make_flat() if was_flat else SpareWheel.make_van_wheel()
	SpareWheel.called(w, "LostWheel", red_on == c.flat_index())
	if w.red:
		red_on = -1
	get_tree().get_first_node_in_group("world_root").add_child(w)
	w.global_transform = _off_hub(0.32)
	w.reset_physics_interpolation()
	if c.wheel_off:                      # the ramp's own wheel once more
		var ramp := get_tree().get_first_node_in_group("ramp_jump")
		if ramp != null:
			ramp.set("van_wheel", w)
	var v := c.linear_velocity
	v.y = 0.0
	w.roll_off(v.normalized() * maxf(v.length() * (0.7 if was_flat else 1.1), 3.5), c)
	var at := wheel_centre()
	hub = "empty"
	for k in NUTS:
		if nuts[k] < 1.0:
			nut_by[k] = -1
	nuts.fill(1.0)
	_loose_run = 0.0
	dug_in = true
	Sfx.play3d("bang", at, 4.0)
	Sfx.play3d("hit_metal_heavy", at, 2.0)
	Hearing.emit(at, Hearing.DOOR, "thump")
	c.apply_impulse(Vector3.DOWN * 700.0, at - c.global_position)
	print("[tyre] the loose wheel came off at %.1f m/s" % c.linear_velocity.length())
	_changed()


## The bare hub scraping along the road.
func _scrape(delta: float, speed: float) -> void:
	if not dug_in or speed < 0.6:
		return
	_rattle += delta
	if _rattle > 0.16:
		_rattle = 0.0
		Sfx.play3d("hit_metal_heavy", wheel_centre(), clampf(-10.0 + speed, -10.0, 0.0), 0.2, 0.8)


func fit_wheel(p, item) -> void:
	if not can_fit(item):
		return
	red_on = c.flat_index() if item.red else (-1 if red_on == c.flat_index() else red_on)
	if item.kind == "flat_wheel":
		p.drop_held()
		item.queue_free()
		hub = "flat"
		nuts.fill(0.0)
		Sfx.play3d("hit_metal_heavy", wheel_centre(), -4.0)
		_changed()
		return
	var own: bool = item.kind == "van_wheel"
	if p != null and p.held == item:
		p.drop_held()
	item.queue_free()
	hub = "wheel"
	if p is PlayerRig and item.red:
		p.think("One red wheel. They'll see us coming.", 4.0)
	if not own:
		c.spare_available = false
		spare_out = false
	Sfx.play3d("hit_metal_heavy", wheel_centre(), -4.0)
	_changed()


func take_spare(p) -> void:
	var wheel := SpareWheel.called(SpareWheel.new(), "OpeningSpareWheel", red_back)
	red_back = false
	get_tree().get_first_node_in_group("world_root").add_child(wheel)
	wheel.global_position = c.global_transform * Vector3(0, 0.9, 4.1)
	spare_out = true
	p.pick_up(wheel)
	_changed()


func take_old_flat(p) -> void:
	var w := SpareWheel.called(SpareWheel.make_flat(), "FlatWheel", red_back)
	red_back = false
	get_tree().get_first_node_in_group("world_root").add_child(w)
	w.global_position = c.global_transform * Vector3(0, 0.9, 4.1)
	flat_on_back = false
	p.pick_up(w)
	_changed()


## No good wheel left on the van: it is driven on the flat (or the bare hub), slowly.
func on_the_rim() -> bool:
	return active and hub != "wheel" and not c.spare_available and not spare_out


## A good wheel lies somewhere round here (P2's mountain): the flat then does not pull the van up a hill, it is fetched.
## With none about the van is nursed on over anything, or it would be stuck for good.
const ABOUT := 700.0             ## m
var _about := false
var _about_at := -99.0

func good_wheel_about() -> bool:
	var now := GameClock.ms() / 1000.0
	if now - _about_at > 1.0 or now < _about_at:
		_about_at = now
		_about = c.spare_available      # hung on the back it is about, too
		for n in get_tree().get_nodes_in_group("carryable"):
			if n is SpareWheel and not n.flat and not n.is_queued_for_deletion() and n.global_position.distance_to(c.global_position) < ABOUT:
				_about = true
	return _about


## Off the jack with a thump: the handbrake let go, or the van was moved.
func fall_off() -> void:
	var was := raised
	print("[tyre] off the jack at %.2f: brake %s, moved %.2f m, %.1f m/s" % [raised, c.parking_brake, c.global_position.distance_to(_van_at), c.linear_velocity.length()])
	raised = 0.0
	Sfx.play3d("bang", wheel_centre(), 2.0)
	Sfx.play3d("hit_metal_heavy", _spot_at, 0.0)
	Hearing.emit(c.global_position, Hearing.DOOR, "thump")
	_leave_jack(true)
	_settle()
	if not c.freeze:
		c.apply_impulse(Vector3.DOWN * 900.0 * was, wheel_centre() - c.global_position)
	_changed()


## The jack stays on the road where it stood, a loose thing again.
func _leave_jack(tipped: bool) -> void:
	if not jack_placed():
		return
	var out := c.global_basis.orthonormalized().x * jack_side
	jack.unstow()
	jack.call("pose", JACK.FOLDED, 0.0)
	var b := _spot.global_basis
	if tipped:
		b = b * Basis(Vector3.RIGHT, PI * 0.5)
	jack.global_transform = Transform3D(b, _ground(_spot_at + out * 0.75) + Vector3.UP * 0.15)
	jack.linear_velocity = Vector3.ZERO
	jack.reset_physics_interpolation()


## Let the physics find the van's new stance; the handbrake freezes it again.
func _settle() -> void:
	c.freeze = false
	c.sleeping = false
	c._parked_t = 0.0


func _changed() -> void:
	if active and hub == "wheel" and raised <= 0.0 and nuts.max() <= 0.0:
		c.tyre_flat = false
		c.wheel_off = false
		Sfx.play3d("latch", c.global_position, -4.0)
	c.tyre_stage = stage()
	c.refresh_tyre_visuals()


## The old six steps, for the story, the saves and the tests that read them.
func stage() -> int:
	if not c.tyre_flat:
		return 0
	if hub == "wheel":
		return 5
	if hub == "empty":
		return 4
	if raised >= HIGH:
		return 3 if nuts_off() == NUTS else 2
	return 1 if spare_out or jack_placed() else 0


## Camper's flat was changed from outside (a puncture, a load, the menu, Naresh).
func sync() -> void:
	if not c.tyre_flat:
		dug_in = false
		if active or raised > 0.0:
			if raised > 0.0:
				_settle()
			active = false
			hub = "wheel"
			raised = 0.0
			nuts.fill(0.0)
			nut_by.fill(-1)
		if not c.spare_available:
			spare_out = false
	elif not active:
		active = true
		hub = "empty" if c.wheel_off else "flat"
		nuts.fill(1.0 if c.wheel_off else 0.0)
		nut_by.fill(-1)
		_fall.fill(1.0 if c.wheel_off else 0.0)
		raised = 0.0


## The wheel torn off by the ramp, whatever was going on before.
func torn_off() -> void:
	active = false
	dug_in = false


## Both tools on their clamps (new ones if they are lost).
func tools_home() -> void:
	if not _alive(jack):
		jack = JACK.new()
		jack.name = "VanJack"
		_jack_clamp.add_child(jack)
	if not _alive(brace):
		brace = BRACE.new()
		brace.name = "VanWheelBrace"
		_brace_clamp.add_child(brace)
	if jack.stowed_in != _jack_clamp:
		jack.stow(_jack_clamp)
	if brace.stowed_in != _brace_clamp:
		brace.stow(_brace_clamp)
	jack.call("pose", JACK.FOLDED, 0.0)
	brace.call("show_in_hand", true)


# --- each tick ------------------------------------------------------------------

## The radius the van stands on at this wheel now.
func standing_radius() -> float:
	if hub == "flat":
		return Camper.WHEEL_RADIUS * 0.76
	return Camper.WHEEL_RADIUS * (0.5 if hub == "empty" else 1.0)


## How far the jack holds the wheel's centre over where it would stand.
func rise() -> float:
	if raised <= 0.0:
		return 0.0
	var r := standing_radius()
	return maxf(lerpf(_base_r, CLEAR, _shown()), r) - r


## Lifts a little with each turn of the crank, not in one glide.
func _shown() -> float:
	var w := raised * TURNS
	return clampf((floorf(w) + smoothstep(0.0, 1.0, w - floorf(w))) / TURNS, 0.0, 1.0)


func wheel_centre() -> Vector3:
	return c._wheel_meshes[c.flat_index()].global_position


func tick(delta: float, speed: float) -> void:
	_tools(delta)
	_show_marks()
	_draw_hang(delta)
	if jack_placed():
		var moved := c.global_position.distance_to(_van_at) > 0.35
		if raised > 0.0 and (moved or speed > 0.8 or (not c.parking_brake and raised > 0.2)):
			fall_off()
		elif raised <= 0.0 and moved:
			_leave_jack(false)
	_pose_van()
	if jack_placed():
		_pose_spot()
		var gap := _spot.to_local(c._body_root.to_global(Vector3(jack_side * 0.98, POINT_Y, JACK_Z))).y
		jack.call("pose", gap - (0.0 if raised > 0.0 else 0.03), raised * TURNS * TAU)
	_run_loose(delta, speed)
	_scrape(delta, speed)
	_place_areas()
	_draw_nuts(delta, speed)
	if active and hub == "flat" and speed > 0.6:
		_flat_roll += speed * delta
		if _flat_roll > TAU * Camper.WHEEL_RADIUS * 0.76:       # the slack side comes round
			_flat_roll = 0.0
			Sfx.play3d("hit_soft", wheel_centre(), clampf(-8.0 + speed, -8.0, 4.0), 0.1, 0.7)
			if not c.freeze:
				c.apply_impulse(c.global_basis.y * 260.0, wheel_centre() - c.global_position)


## A tool gone for good (an old save, a fall out of the world) is back on its clamp.
func _tools(delta: float) -> void:
	if _alive(jack) and jack.stowed_in == _jack_clamp and jack.get("turned") != PI:
		jack.call("pose", JACK.FOLDED, PI)      # hung up: folded, the handle down
	if is_instance_valid(jack) and is_instance_valid(brace):
		_missing_t = 0.0
		return
	_missing_t += delta
	if _missing_t < 0.5:
		return
	_missing_t = 0.0
	if not is_instance_valid(jack):
		jack = JACK.new()
		jack.name = "VanJack"
		_jack_clamp.add_child(jack)
		jack.stow(_jack_clamp)
	if not is_instance_valid(brace):
		brace = BRACE.new()
		brace.name = "VanWheelBrace"
		_brace_clamp.add_child(brace)
		brace.stow(_brace_clamp)


func _pose_van() -> void:
	if raised <= 0.0:
		if _tilted:
			_tilted = false
			c._body_root.rotation = Vector3.ZERO
			c._body_root.position = Vector3(0, Camper.BODY_Y, 0)
		return
	_tilted = true
	# this corner up most, its neighbours a third of it, the far one down a touch
	var lift := (CLEAR - _base_r + 0.04) * _shown()
	c._body_root.position = Vector3(0, Camper.BODY_Y + lift * 0.35, 0)
	c._body_root.rotation = Vector3(lift * 0.325 / Camper.WHEELBASE, 0, jack_side * lift * 0.325)
	# Tilt about the saddle so the sill doesn't slide across the planted jack.
	var pivot := Vector3(jack_side * 0.98, POINT_Y, JACK_Z)
	c._body_root.position += (pivot - c._body_root.basis * pivot) * Vector3(1, 0, 1)


func _place_areas() -> void:
	var b := c.global_basis.orthonormalized()
	var out := b.x * side()
	var bare := not covered()
	_switch(_wheel_area, active and bare)
	_switch(_jack_area, (active or jack_placed()) and bare)
	_draw_ghost(b)
	if active:
		_wheel_area.global_transform = Transform3D(b, wheel_centre())
	if active or jack_placed():
		var js := jack_side if jack_placed() else side()
		var at := _spot_at if jack_placed() else c.global_transform * Vector3(js * 1.0, -0.72, JACK_Z)
		var mid := at + b.x * js * 0.27 + b.y * (JACK_TALL * 0.5 - 0.1)
		if not jack_placed():        # on a verge that rises beside the van the spot lay under the grass
			mid.y = maxf(mid.y, _ground(at + b.x * js * 0.5).y + JACK_TALL * 0.5 - 0.1)
		_jack_area.global_transform = Transform3D(b, mid)
	for k in NUTS:
		var on := active and hub != "empty" and (nuts[k] < 1.0 if hub == "flat" else nuts[k] > 0.0)
		_switch(_nut_areas[k], on and bare)
		if on:
			_nut_areas[k].global_transform = Transform3D(b, _nut_seat(k).origin + out * 0.03)


## The cover is over the van: nothing at its wheels can be got at.
func covered() -> bool:
	return c.attack != null and c.attack.tarped


## The handbrake stays on while the front corner hangs on the jack or stands on its bare hub, at home.
func held_at_home() -> bool:
	return home_hold and active and (hub == "empty" or raised > 0.0)


## Where a wheel belongs: its outline in dots on the bare hub, red while somebody brings one.
func _draw_ghost(b: Basis) -> void:
	var on := active and hub == "empty" and not covered() and not dug_in and c.linear_velocity.length() < 0.5
	if _ghost == null:
		if not on:
			return
		_ghost = Node3D.new()
		_ghost.name = "WheelOutline"
		add_child(_ghost)
		for k in 20:
			var a := TAU * k / 20.0
			_ghost.add_child(Build.sphere(0.021, ToonMat.flat(Color(0.95, 0.95, 0.96)), Vector3(0, sin(a), cos(a)) * 0.44, Vector3.ONE, "Dot"))
	_ghost.visible = on
	if not on:
		return
	_ghost.global_transform = Transform3D(b, wheel_centre() + b.x * side() * 0.16)
	var bringing := false
	for p in get_tree().get_nodes_in_group("player"):
		bringing = bringing or (p.held is SpareWheel and can_fit(p.held))
	if bringing == bool(_ghost.get_meta("red", false)):
		return
	_ghost.set_meta("red", bringing)
	var mat := ToonMat.flat(Color(1.0, 0.10, 0.08) if bringing else Color(0.95, 0.95, 0.96))
	for d in _ghost.get_children():
		(d as MeshInstance3D).material_override = mat


func _switch(a: Area3D, on: bool) -> void:
	var layer := 4 if on else 0
	if a.collision_layer != layer:
		a.collision_layer = layer


## Where nut k sits when tight (world), turned with the wheel. +X points out.
func _nut_seat(k: int) -> Transform3D:
	var holder := c._wheel_meshes[c.flat_index()]
	var ang := TAU * k / NUTS       # in its hole (SpareWheel.add_rim)
	var b := holder.global_basis.orthonormalized()
	var at := holder.global_position + b * Vector3(side() * NUT_OUT, sin(ang) * NUT_RING, cos(ang) * NUT_RING)
	return Transform3D(b * Basis(Vector3.UP, PI) if side() < 0.0 else b, at)


func _draw_nuts(delta: float, speed: float) -> void:
	_work_t = maxf(0.0, _work_t - delta)
	var working := active and _work_t > 0.0 and _work_nut >= 0
	_look.visible = working
	if _alive(brace):
		brace.call("show_in_hand", not working)
	if active and speed < 0.5:
		_give_nuts()
	_draw_hands()
	for k in NUTS:
		var node := _nut_nodes[k]
		_studs[k].visible = active
		if not active:
			node.visible = false
			continue
		var seat := _nut_seat(k)
		var out := seat.basis.x
		_studs[k].global_transform = Transform3D(seat.basis * Basis(Vector3.BACK, PI * 0.5), seat.origin - out * 0.04)
		var turned := Basis(Vector3.RIGHT, nuts[k] * TAU * 3.0)
		var on := Transform3D(seat.basis * turned, seat.origin + out * 0.06 * nuts[k])
		if working and k == _work_nut:
			_look.global_transform = Transform3D(on.basis, seat.origin + out * (0.06 * nuts[k] - 0.02))
		# between the stud and the free hand; lying in the hand it is drawn there (NutHand)
		var off := nuts[k] >= 1.0
		_fall[k] = move_toward(_fall[k], 1.0 if off else 0.0, delta / NUT_FLY)
		var hand: Node3D = _hands[nut_by[k]] if nut_by[k] >= 0 else null
		if hand == null or not hand.visible:       # in a pocket, or nobody's
			_fall[k] = 1.0 if off else 0.0
		var was := node.visible
		node.visible = _fall[k] < 1.0
		if not node.visible:
			continue
		if _fall[k] > 0.0:
			var to: Transform3D = hand.call("place", nuts_with(nut_by[k]))
			on = on.interpolate_with(to, smoothstep(0.0, 1.0, _fall[k]))
			on.origin += Vector3.UP * 0.05 * sin(PI * _fall[k])
		node.global_transform = on
		if not was:
			node.reset_physics_interpolation()


const NUT_FLY := 0.3             ## s from the stud into the hand
const NUT_NEAR := 5.0            ## m from the wheel in which the nuts are held out; further off they are in the pocket


## How many undone nuts lie with this player now.
func nuts_with(who: int) -> int:
	var n := 0
	for k in NUTS:
		if nuts[k] >= 1.0 and nut_by[k] == who and _fall[k] >= 1.0:
			n += 1
	return n


## Nuts nobody has yet (off with a lost wheel, or the new ones from the hut): with whoever comes to the wheel.
func _give_nuts() -> void:
	if (c.wheel_off and not c.nuts_found) or covered():
		return
	for k in NUTS:
		if nuts[k] < 1.0 or nut_by[k] >= 0:
			continue
		for p in get_tree().get_nodes_in_group("player"):
			if p.seat == null and p.index < _hands.size() and p.global_position.distance_to(wheel_centre()) < 2.5:
				nut_by[k] = p.index
				break


## Each player's free hand: held out near the wheel while it has nuts and nothing big is carried.
func _draw_hands() -> void:
	for p in get_tree().get_nodes_in_group("player"):
		if p.index >= _hands.size():
			continue
		var n := nuts_with(p.index) if active and not (c.wheel_off and not c.nuts_found) else 0
		var hand := _hands[p.index]
		if not is_instance_valid(hand):
			if not active:
				continue
			hand = NUT_HAND.new()
			p.head.add_child(hand)
			_hands[p.index] = hand
		var full: bool = p.held != null and (p.held.two_handed or p.held is SpareWheel)
		var busy: bool = p.seat != null or p.ladder != null or p.in_box or p.map_open or p.phone_open or p.journal_open \
			or p.plan_open or p.knocked_t > 0.0 or p.taken_hold > 0.0 or p.zoom > 1.2
		var mine := false              # the last nut on its way out of it, or the first one coming
		for k in NUTS:
			mine = mine or (nut_by[k] == p.index and _fall[k] > 0.0 and (nuts[k] >= 1.0 or _fall[k] < 1.0))
		# undoing one: the hand comes up to take it
		if hub == "flat" and _work_t > 0.0 and _work_nut >= 0 and nut_by[_work_nut] == p.index:
			mine = true
		hand.set("up", active and mine and not full and not busy and p.global_position.distance_to(wheel_centre()) < NUT_NEAR)
		if n > 0 or bool(hand.get("up")):
			hand.call("show_nuts", n)


## The ground you see at this spot.
func _ground(at: Vector3) -> Vector3:
	var g := c._on_ground(at)
	return g + Vector3.UP * c._road_raise(g)


# --- saves and tests ------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"hub": hub, "nuts": nuts.duplicate(), "nut_by": nut_by.duplicate(), "raised": raised, "spare_out": spare_out, "flat_on_back": flat_on_back, "red_on": red_on, "red_back": red_back,
		"jack_side": jack_side, "base_r": _base_r}


## After Camper's own flags are back. `old_stage`: a save from before the nuts.
func from_dict(d: Dictionary, old_stage: int) -> void:
	active = false
	raised = 0.0
	dug_in = false
	spare_out = false
	flat_on_back = bool(d.get("flat_on_back", false))
	red_on = int(d.get("red_on", -1))
	red_back = bool(d.get("red_back", false))
	nut_by.fill(-1)
	sync()
	if not c.tyre_flat:
		hub = "wheel"
		nuts.fill(0.0)
	elif d.is_empty():
		spare_out = old_stage >= 1 and old_stage < 5 and c.spare_available and not c.wheel_off
		if old_stage >= 4 and not c.wheel_off:
			hub = "wheel" if old_stage == 5 else "empty"
			nuts.fill(1.0)
	else:
		hub = String(d.get("hub", hub))
		var list: Array = d.get("nuts", [])
		for k in mini(list.size(), NUTS):
			nuts[k] = float(list[k])
		var by: Array = d.get("nut_by", [])       # a save from before List 6: whoever comes to the wheel
		for k in mini(by.size(), NUTS):
			nut_by[k] = clampi(int(by[k]), -1, 1)
		raised = float(d.get("raised", 0.0))
		spare_out = bool(d.get("spare_out", false))
	for k in NUTS:
		_fall[k] = 1.0 if nuts[k] >= 1.0 else 0.0      # nothing flies about after a load
	jack_side = float(d.get("jack_side", side()))
	_base_r = float(d.get("base_r", standing_radius()))
	c.tyre_stage = stage()
	c.refresh_tyre_visuals()
	# a save made mid-lift: the jack itself comes back with the items (put_tool)


## "jack", "brace" or "spot" while a tool hangs or stands on the van, else "".
func slot_of(it: Node) -> String:
	if it == null or not it is Carryable:
		return ""
	var s := (it as Carryable).stowed_in
	if s == null:
		return c.cabin.place_of(it)      # in the hands of somebody inside
	if s in [_jack_clamp, _brace_clamp, _spot]:
		return "jack" if s == _jack_clamp else ("brace" if s == _brace_clamp else "spot")
	return "store" if s == VanStore.slot(c, it.kind) else c.cabin.place_of(it)


func put_tool(it: Carryable, where: String) -> void:
	if where.begins_with("floor:"):
		c.cabin.put(it, where)
		return
	match where:
		"jack": it.stow(_jack_clamp)
		"brace": it.stow(_brace_clamp)
		"store": it.stow(VanStore.slot(c, it.kind))
		"spot":
			var r := _base_r
			_put_spot()
			_base_r = r
			it.stow(_spot)


## Any loaded jack or brace is this van's; without the jack nothing is held up.
func adopt_tools() -> void:
	for n in get_tree().get_nodes_in_group("carryable"):
		var it := n as Carryable
		if not _alive(it):
			continue
		if it.kind == "jack":
			jack = it
		elif it.kind == "wheel_brace":
			brace = it
	if raised > 0.0 and not jack_placed():
		raised = 0.0
	_changed()


## Where to aim (world): "nut0".."nut4", "wheel", "jack", "jack_clamp",
## "brace_clamp", "spare".
func point(what: String) -> Vector3:
	if what.begins_with("nut"):
		return _nut_seat(clampi(int(what.trim_prefix("nut")), 0, NUTS - 1)).origin
	match what:
		"jack":
			var js := jack_side if jack_placed() else side()
			return c.global_transform * Vector3(js * 1.35, -0.50, JACK_Z)
		"jack_clamp": return _jack_clamp.to_global(Vector3(0, 0.08, 0))
		"brace_clamp": return _brace_clamp.to_global(Vector3(0.12, 0.16, 0))
		"spare": return c._spare_mesh.global_position
	# off the middle, so the nuts' own zones are not in the way
	return wheel_centre() + c.global_basis.orthonormalized() * Vector3(side() * 0.17, 0.0, -0.30)


## The way to stand off from the van at the wheel.
func outward() -> Vector3:
	return c.global_basis.orthonormalized().x * side()


func state() -> Dictionary:
	return {"active": active, "hub": hub, "nuts_off": nuts_off(), "raised": raised, "jack_placed": jack_placed(),
		"spare_out": spare_out, "side": side(), "stage": stage()}
