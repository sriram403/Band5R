class_name Bathtub
extends Sledge

## The old enamel bathtub from behind the hut: rides like the sledge but worse. A bathroom brush over the side steers it,
## slowly; what it hits does not throw you out, it sends it spinning; it bounces when it lands. The one in the back sits
## the other way round and sees who is being overtaken.

const THROWS := 10.0                 ## m/s lost at once: only that empties it
const SPIN_S := 1.5

var spins := 0
var bounces := 0
var _brush: Node3D
var _spin_t := 0.0
var _brush_at := 0.0

# what lies in it (the user, 2027-01-02): whatever one can carry, and snow from the shovel
const EYE := Vector3(0, 0.60, -1.08)       ## the end of its rope, on the nose
const LIE := [Vector3(0, 0.20, -0.50), Vector3(0, 0.20, 0.52), Vector3(0.17, 0.20, 0.02), Vector3(-0.17, 0.20, 0.06),
	Vector3(0.12, 0.50, -0.34), Vector3(-0.12, 0.50, 0.40), Vector3(0.0, 0.52, 0.04), Vector3(0.0, 0.66, -0.55)]
const BACK_SEAT_TAKEN := 3                 ## things in it: no room for the second one, and ...
const FULL_OF_THINGS := 4                  ## ... for anybody
const SHOVEL_S := 6.0                      ## s of shovelling to fill it
const SNOW_KG := 60.0
const TIP_S := 1.5
var hook: TowHook = null                   ## the van's, while it is on it
var by_hand := false                       ## dragged or towed to where it is: it stays there
var snow := 0.0                            ## 0..1
var _cargo: Array = []                     ## [Carryable, its place, the Area3D a hand finds it by]
var _places: Array[Node3D] = []
var _heap: MeshInstance3D
var _eye_mat: StandardMaterial3D
var _eye_ball: Node3D
var _catch_t := 0.0
var _no_catch := 0.0
var _clump_t := 0.0
var _held_since := {}                      ## PlayerRig -> physics frame it took the rope or the edge
var _tip := -1.0                           ## s since somebody began to tip it, < 0: nobody
var _tipper: PlayerRig = null


func _ready() -> void:
	super()
	name = "Bathtub"
	(get_child(0) as CollisionShape3D).shape = _tub_hull()
	foot = Vector2(0.36, 0.80)
	empty_kg = 40.0
	_weigh()
	set_meta("prompt", "Get in")
	add_to_group("bathtub")
	set_meta("held_prompt_fn", _held_word)
	set_meta("held_action", _held_use)
	set_meta("progress_fn", func(p) -> float: return snow if p.held is SnowShovel and snow < 1.0 and _digs(p) else -1.0)


func _tub_hull() -> ConvexPolygonShape3D:
	var hull := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for k in 12:
		var a := TAU * k / 12.0
		pts.append(Vector3(cos(a) * 0.30, 0.13, sin(a) * 0.74))
		pts.append(Vector3(cos(a) * 0.50, 0.66, sin(a) * 1.04))
	hull.points = pts
	return hull


func _prompt(p: PlayerRig) -> String:
	if p.bench == null and p.seat == null:
		match _side(p):
			"rope":
				if hook != null:
					return "Unhook it"
				if _hook_near() != null:
					return "Hook it to the van"
			"push":
				if hook != null:
					return ""
			_:
				if not _room_for_one():
					return ""
	return super(p).replace("Sit on it", "Get in").replace("A / D heels, S both", "A / D brush, S brakes").replace("stick: heels", "stick: brush")


## Rings round an oval: [half width, half length, y] each.
static func _rings(profile: Array) -> ArrayMesh:
	const N := 24
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r: Vector3 in profile:
		for k in N + 1:
			var a := TAU * k / N
			st.add_vertex(Vector3(cos(a) * r.x, r.z, sin(a) * r.y))
	for j in profile.size() - 1:
		for k in N:
			var p := j * (N + 1) + k
			for v: int in [p, p + N + 1, p + 1, p + 1, p + N + 1, p + N + 2]:
				st.add_index(v)
	st.generate_normals()
	return st.commit()


func _build() -> void:
	super()
	# the sledge's own tin goes, its seats, boots, rope, tracks and sounds stay
	for c in _look.get_children():
		if not c in _seat and c != _slot:
			_look.remove_child(c)
			c.queue_free()
	var white := (ToonMat.make(Color(0.94, 0.94, 0.95), 0.0, 0.35) as StandardMaterial3D).duplicate() as StandardMaterial3D
	white.cull_mode = BaseMaterial3D.CULL_DISABLED
	var red := ToonMat.make(Color(0.80, 0.07, 0.06), 0.006)
	var steel := ToonMat.make(Color(0.45, 0.46, 0.49), 0.006, 0.4)
	var tin := Node3D.new()
	tin.name = "Tub"
	_look.add_child(tin)
	tin.add_child(Build.node(_rings([Vector3(0.02, 0.05, 0.14), Vector3(0.28, 0.72, 0.14), Vector3(0.40, 0.90, 0.30), Vector3(0.47, 1.0, 0.62), Vector3(0.53, 1.07, 0.66),
		Vector3(0.52, 1.06, 0.69), Vector3(0.45, 0.99, 0.66), Vector3(0.38, 0.88, 0.30), Vector3(0.26, 0.70, 0.19), Vector3(0.02, 0.05, 0.19)]), white, Transform3D.IDENTITY, "Enamel"))
	for x: float in [-0.25, 0.25]:
		for z: float in [-0.55, 0.55]:
			tin.add_child(Build.sphere(0.11, steel, Vector3(x, 0.10, z), Vector3(0.9, 1.0, 1.3), "Claw"))
	tin.add_child(Build.cyl(0.025, 0.24, steel, Vector3(0, 0.78, 1.02), Vector3.ZERO, 8, "Tap"))
	tin.add_child(Build.cyl(0.022, 0.18, steel, Vector3(0, 0.89, 0.95), Vector3(80, 0, 0), 8, "Spout"))
	for x: float in [-0.10, 0.10]:
		tin.add_child(Build.sphere(0.04, steel, Vector3(x, 0.74, 1.03), Vector3.ONE, "Knob"))
	_eye_mat = TowHook.red()
	_eye_ball = Build.sphere(0.06, _eye_mat, EYE, Vector3.ONE, "RopeEye")
	tin.add_child(_eye_ball)
	var line := ToonMat.make(Color(0.10, 0.10, 0.11), 0.0)
	for i in 3:                              # its rope, coiled over the nose
		var coil := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = 0.12 - 0.008 * i
		ring.outer_radius = 0.145 - 0.008 * i
		ring.rings = 18
		ring.ring_segments = 6
		coil.mesh = ring
		coil.material_override = line
		coil.transform = Transform3D(Basis.from_euler(Vector3(1.25, 0, 0.1 * i)), EYE + Vector3(0.01 * i, -0.15, -0.02 - 0.02 * i))
		tin.add_child(coil)
	for at: Vector3 in LIE:
		var n := Node3D.new()
		n.name = "Lie%d" % _places.size()
		n.position = at
		_look.add_child(n)
		_places.append(n)
	_heap = Build.sphere(1.0, ToonMat.make(Color(0.96, 0.97, 1.0), 0.0), Vector3.ZERO, Vector3.ONE, "SnowInIt")
	_heap.visible = false
	_look.add_child(_heap)
	_seat[0].position = Vector3(0, 0.30, -0.06)
	_seat[1].position = Vector3(0, 0.30, 0.40)
	_seat[1].rotation.y = PI
	_brush = Node3D.new()
	_brush.name = "Brush"
	_brush.position = Vector3(0, 0.74, -0.42)
	_look.add_child(_brush)
	_brush.add_child(Build.cyl(0.022, 0.95, red, Vector3(0, -0.30, 0), Vector3.ZERO, 8, "Handle"))
	_brush.add_child(Build.sphere(0.10, red, Vector3(0, -0.80, 0), Vector3(1, 1.1, 1), "Bristles"))


func _weigh() -> void:
	var kg := snow * SNOW_KG
	for r in riders:
		kg += 72.0 if r != null else 0.0
	for e: Array in _cargo:
		kg += minf((e[0] as Carryable).mass, 25.0) if is_instance_valid(e[0]) else 0.0
	on_it = kg
	turn_quick = 4.2
	grip = 0.62


# --- the van's hook --------------------------------------------------------------------

func _hook_near() -> TowHook:
	for h: TowHook in get_tree().get_nodes_in_group("tow_hook"):
		if h.tub == null and h.near() == self and h.in_reach(self):
			return h
	return null


func _use(p: PlayerRig) -> void:
	var side := _side(p)
	if side == "rope" and hook != null:
		hook.let_go()
	elif side == "rope" and _hook_near() != null:
		_hook_near().hook_on(self)
	elif side == "push" and hook != null:
		return
	else:
		super(p)


func _room_for_one() -> bool:
	return _cargo.size() < (FULL_OF_THINGS if riders[0] == null else BACK_SEAT_TAKEN)


func mount(p: PlayerRig) -> bool:
	if not _room_for_one() or _tip >= 0.0 or not super(p):
		return false
	by_hand = false
	return true


func _take(p: PlayerRig) -> void:
	super(p)
	_held_since[p] = Engine.get_physics_frames()


func let_go(p: PlayerRig) -> void:
	super(p)
	by_hand = true


func kept() -> bool:
	return hook != null or by_hand or snow > 0.05


func _can_tip(p: PlayerRig) -> bool:
	return p == pusher and _tip < 0.0 and (snow > 0.1 or not _cargo.is_empty()) and linear_velocity.length() < 3.0 and riders == [null, null]


func _tow_text(p: PlayerRig) -> String:
	var t := super(p)
	if _hook_near() != null:
		t = "[%s]  Hook it to the van     " % p.dev.glyph("interact") + t
	if _can_tip(p):
		t = "[%s]  Tip it out     " % p.dev.glyph("throw") + t
	return t


func tow_controls(p: PlayerRig) -> void:
	super(p)
	if p.towing != self or Engine.get_physics_frames() < int(_held_since.get(p, 0)) + 5:
		return
	if p.dev.just_pressed("interact") and _hook_near() != null:
		_hook_near().hook_on(self)
	elif p.dev.just_pressed("throw") and _can_tip(p):
		tip(p)


## Whoever rides it on the rope swings it out to the side; its nose follows the rope.
func _ropes() -> void:
	super()
	if hook == null:
		return
	var d := hook.global_position - global_position
	face = atan2(-d.x, -d.z)
	pull += global_basis.x * steer * 7.0 * clampf(linear_velocity.length() / 5.0, 0.0, 1.0)


func _against_van() -> void:
	if hook == null:
		super()


func shine(much: float) -> void:
	_eye_mat.emission_energy_multiplier = much
	_eye_ball.scale = Vector3.ONE * (1.0 + 0.12 * much)


func _draw_rope() -> void:
	if hook == null:
		super()
		return
	var a := get_global_transform_interpolated() * EYE
	var b := hook.get_global_transform_interpolated() * Vector3(0, 0.07, 0)
	var sag := clampf((TowHook.LENGTH - a.distance_to(b)) * 0.45, 0.02, 0.9)
	var last := a
	for i in _rope.size():
		var k := float(i + 1) / _rope.size()
		var q := a.lerp(b, k) + Vector3.DOWN * sag * sin(k * PI)
		q.y = maxf(q.y, LongSlide.ground(q.x, q.z) + 0.04)
		var d := q - last
		if d.length() > 0.001:
			_rope[i].global_transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(1.5, d.length(), 1.5)), (q + last) * 0.5)
		last = q


# --- things in it ----------------------------------------------------------------------

func load_item() -> Carryable:
	_tidy()
	return _cargo[0][0] if not _cargo.is_empty() else null


func tie(it: Carryable, _p: PlayerRig = null) -> void:
	lay_in(it)


## Its box as it would lie at a place, in the tub's frame.
func _box_of(it: Carryable, turn: Basis) -> AABB:
	var box := AABB()
	for c in it.get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape != null:
			var b: AABB = Transform3D(turn) * ((c as CollisionShape3D).transform * (c as CollisionShape3D).shape.get_debug_mesh().get_aabb())
			box = b if box.size == Vector3.ZERO else box.merge(b)
	return box


func _free_place() -> int:
	for k in LIE.size():
		if not _cargo.any(func(e: Array) -> bool: return e[1] == _places[k]):
			return k
	return -1


func can_lie(it: Carryable) -> bool:
	if Plant.on("tub_wheel_only") and not it is SpareWheel:
		return false
	_tidy()
	var s := _box_of(it, Basis.IDENTITY).size
	return it.stowed_in == null and not it is Snowball and maxf(s.x, maxf(s.y, s.z)) < 1.8 and _free_place() >= 0 and _tip < 0.0 \
		and (_cargo.size() + 1 < FULL_OF_THINGS or riders[0] == null) and (_cargo.size() + 1 < BACK_SEAT_TAKEN or riders[1] == null)


func lay_in(it: Carryable) -> bool:
	if not can_lie(it):
		return false
	var k := _free_place()
	var turn := Basis(Vector3.UP, [0.25, -0.35, 1.3, 1.9, 0.6, 2.5, 1.1, -0.2][k])
	var s := _box_of(it, Basis.IDENTITY).size
	if it is SpareWheel:                     # stands on its tread, lengthways
		turn = Basis(Vector3.UP, PI * 0.5 + 0.08)
	elif s.z > 0.95:                         # a long handle: out over the rim
		turn = Basis(Vector3.UP, 0.12) * Basis(Vector3.RIGHT, -0.30)
		for i in range(4, 8):
			if k < 4 and not _cargo.any(func(e: Array) -> bool: return e[1] == _places[i]):
				k = i
	it.stow(_places[k])
	var box := _box_of(it, turn)
	var mid := box.get_center()
	it.transform = Transform3D(turn, Vector3(-mid.x, -box.position.y, -mid.z))
	if s.z > 0.95 and not it is SpareWheel:
		it.position.z += 0.3 - _places[k].position.z
	# stowed things are out of the physics world: this is what the hand finds
	var a := Build.interact_area((box.size * 0.9).max(Vector3(0.28, 0.30, 0.28)), _places[k].position + Vector3(it.position.x + mid.x, box.size.y * 0.5 + 0.06, it.position.z + mid.z), "",
		func(p: PlayerRig) -> void: _take_out(p, it), "InTub")
	a.set_meta("prompt_fn", func(p: PlayerRig) -> String:
		return "Take out the %s" % it.label() if p.bench == null and hands_reach(it) else "")
	add_child(a)
	_cargo.append([it, _places[k], a])
	_weigh()
	Sfx.play3d("hit_metal", global_position, -10.0, 0.1, 0.7)
	_puff(global_position + Vector3.UP * 0.5, 0.15)
	return true


func hands_reach(it: Carryable) -> bool:
	return is_instance_valid(it) and it.stowed_in != null and _tip < 0.0


func _take_out(p: PlayerRig, it: Carryable) -> void:
	if p.held == null and hands_reach(it):
		p.pick_up(it)
		_no_catch = 0.5
		_tidy()


## What was taken out some other way (a load, a puzzle's reset) is no longer in it.
func _tidy() -> void:
	for e: Array in _cargo.duplicate():
		if not is_instance_valid(e[0]) or (e[0] as Carryable).stowed_in != e[1]:
			(e[2] as Node).queue_free()
			_cargo.erase(e)
			_weigh()


## Dropped or thrown in from above: it stays in. A snowball is snow.
func _catches() -> void:
	if global_basis.y.y < 0.7 or _tip >= 0.0:
		return
	for it: Carryable in get_tree().get_nodes_in_group("carryable"):
		if it.global_position.distance_squared_to(global_position) > 4.0 or not it.holders.is_empty() or it.stowed_in != null or it.freeze \
				or it.is_queued_for_deletion():
			continue
		var l := to_local(it.global_position)
		if Vector2(l.x / 0.50, l.z / 1.04).length() > 1.0 or l.y < 0.35 or l.y > 1.25:
			continue
		if it is Snowball:
			if snow < 1.0:
				snow = minf(1.0, snow + 0.03)
				it._puff(it.global_position)
				it.queue_free()
				_weigh()
		elif (it.linear_velocity - linear_velocity).length() < 7.0:
			lay_in(it)


# --- snow in it, and out again -----------------------------------------------------------

## Is there snow at this player's feet to shovel?
func _digs(p: PlayerRig) -> bool:
	return Landscape.road_distance(p.global_position.x, p.global_position.z) > Landscape.ROAD_HALF + 0.3 and p.inside == null and _tip < 0.0


func _held_word(p: PlayerRig, it: Carryable) -> String:
	if it is SnowShovel and snow < 1.0 and _digs(p):
		return "Shovel snow in  (hold)"
	return "Put it in the tub" if can_lie(it) else ""


func _held_use(p: PlayerRig, it: Carryable, dt: float, first: bool) -> void:
	if it is SnowShovel and snow < 1.0 and _digs(p):
		snow = minf(1.0, snow + dt / SHOVEL_S)
		_clump_t -= dt
		if _clump_t <= 0.0:
			_clump_t = 0.5
			_clump(p)
			_weigh()
	elif first:
		lay_in(it)


## One shovelful: up from the player's feet and over the rim.
func _clump(p: PlayerRig) -> void:
	var to := global_position - p.global_position
	to.y = 0.0
	var from := p.global_position + to.normalized().rotated(Vector3.UP, -0.9) * 0.8 + Vector3.UP * 0.15
	var c := Build.sphere(0.15, _heap.material_override, Vector3.ZERO, Vector3(1.2, 0.8, 1.0), "Clump")
	get_parent().add_child(c)
	c.global_position = from
	var into := global_position + global_basis * Vector3(randf_range(-0.2, 0.2), 0.55, randf_range(-0.6, 0.6))
	var tw := c.create_tween()
	tw.tween_method(func(k: float) -> void: c.global_position = from.lerp(into, k) + Vector3.UP * 2.6 * k * (1.0 - k), 0.0, 1.0, 0.42)
	tw.tween_callback(func() -> void:
		Sfx.play3d("hit_soft", c.global_position, -8.0, 0.2, 0.9)
		c.queue_free())
	Sfx.play3d("step_gravel", from, -6.0, 0.2, 0.8)


func tip(p: PlayerRig) -> void:
	_tip = 0.0
	_tipper = p
	linear_velocity *= 0.3
	Sfx.play3d("creak", global_position, -4.0)


## Everything in it goes out over the nose. `v`: how fast, in the world.
func empty_out(v: Vector3, who: PlayerRig = null) -> void:
	_no_catch = 2.0
	for e: Array in _cargo.duplicate():
		var it := e[0] as Carryable
		if is_instance_valid(it) and it.stowed_in == e[1]:
			it.unstow()
			if who != null:
				it.global_position = to_global(Vector3(randf_range(-0.25, 0.25), 0.7, -1.5 - 0.45 * _cargo.find(e)))
				it.reset_physics_interpolation()
			it.add_collision_exception_with(self)
			get_tree().create_timer(1.5, false).timeout.connect(_solid_again.bind(it.get_instance_id()))
			it.linear_velocity = v + Vector3(randf_range(-0.6, 0.6), 0.8, randf_range(-0.6, 0.6))
	_tidy()
	if snow > 0.08:
		_pour(v, who)
	snow = 0.0
	_weigh()


func _solid_again(id: int) -> void:
	var it := instance_from_id(id) as Carryable
	if it != null:
		remove_collision_exception_with(it)
		it.remove_collision_exception_with(self)


## Real snowballs, so that whoever is below has something to say about it (SnowYard), and what stays is a heap.
func _pour(v: Vector3, who: PlayerRig) -> void:
	if Plant.on("tub_pours_nothing"):
		return
	var into := get_tree().get_first_node_in_group("world_root")
	if into == null:
		into = get_parent()
	for i in int(4 + 14 * snow):
		var b := Snowball.new()
		into.add_child(b)
		b.collision_mask = 1 | 2 | 8 | 64            # not each other
		b.global_position = to_global(Vector3(randf_range(-0.40, 0.40), randf_range(0.45, 0.9), -1.25 - randf() * 0.6))
		(b.get_child(0) as Node3D).scale = Vector3.ONE * randf_range(1.0, 2.4)
		b._thrower = who
		b._thrown = true
		b.linear_velocity = v + Vector3(randf_range(-0.9, 0.9), randf_range(0.0, 1.2), randf_range(-0.9, 0.9))
		b.reset_physics_interpolation()
	_puff(to_global(Vector3(0, 0.5, -1.4)), 1.5 + snow)
	Sfx.play3d("splat", global_position, 0.0, 0.1, 0.7)
	var at := to_global(Vector3(0, 0, -2.6))
	var land := Landscape.ground(at.x, at.z)
	if who != null and absf(land - global_position.y) < 0.7 and LongSlide.ground(at.x, at.z) - land < 0.1 and Landscape.road_distance(at.x, at.z) > Landscape.ROAD_HALF + 2.0:
		SnowBank.heap(into, at, global_rotation.y, 0.55 * snow)._mesh.material_override = _heap.material_override      # its own grey is for the test yard


func put_home() -> void:
	if hook != null:
		hook.let_go()
	empty_out(Vector3.ZERO)
	super()
	by_hand = false
	_tip = -1.0


func _physics_process(delta: float) -> void:
	super(delta)
	if hook != null and not freeze:
		hook.pull_tub(delta)
	_no_catch -= delta
	_catch_t -= delta
	if _catch_t <= 0.0:
		_catch_t = 0.15
		_tidy()
		if _no_catch <= 0.0 and not freeze:
			_catches()
	if _over_t > 0.3 and (snow > 0.0 or not _cargo.is_empty()):
		empty_out(linear_velocity * 0.6)
	if _tip >= 0.0:
		var was := _tip
		_tip += delta
		if was < 0.6 and _tip >= 0.6:
			empty_out(-global_basis.z * 2.4 + linear_velocity, _tipper)
		if _tip >= TIP_S:
			_tip = -1.0
			_tipper = null
			Sfx.play3d("bell", global_position, -6.0, 0.1, 0.5)


func _steer(delta: float) -> void:
	_in[1] = (_in[1] as Vector2) * Vector2(-1, 1)      # he sits the other way round
	super(delta)
	steer *= 0.78
	_spin_t -= delta
	grip = 0.10 if _spin_t > 0.0 else 0.62
	if _spin_t > 0.0:
		steer = 0.0
	# left standing it stays, on P2's sloping yard too: its feet are in the snow
	# (on the hook it slid down the road against the standing van, over whoever stood there)
	var parked := riders == [null, null] and tower == null and pusher == null and linear_velocity.length() < 0.6
	if hook != null:
		parked = hook.van.linear_velocity.length() < 0.5 and linear_velocity.length() < 2.0
	if parked:
		drag_n += mass * 3.0


func _crash(lost: float, was: Vector3) -> void:
	if _t < 1.0:
		return
	if was.y < -4.0 and _on_the_run():
		# it came down hard out of the air: that is a bounce, it keeps its way
		linear_velocity = Vector3(was.x * 0.92, 2.2, was.z * 0.92)
		angular_velocity = Vector3.UP * angular_velocity.y * 0.3      # and flat: the knock in front tipped it right over
		_was = linear_velocity
		_late.clear()
		bounces += 1
		Sfx.play3d("bell", global_position, 0.0, 0.1, 0.4)
		_puff(global_position, 1.2)
		return
	var heap := false
	for b: SnowBank in get_tree().get_nodes_in_group("snow_bank"):
		heap = heap or b.global_position.distance_to(global_position) < 3.2
	if heap or (lost > THROWS and _roof_cd <= 0.0):      # on the van's roof and off it again he stays in
		if not heap:
			empty_out(was * 0.7 + Vector3.UP * 1.5)
		super(lost, was)
		return
	if _spin_t > SPIN_S - 0.5:
		return
	spins += 1
	_spin_t = SPIN_S
	Sfx.play3d("bell", global_position, 2.0, 0.1, 0.45)
	Sfx.play3d("hit_metal_heavy", global_position, clampf(-6.0 + lost, -6.0, 4.0))
	_puff(global_position + Vector3.UP * 0.4, 1.2)
	var flat := Vector3(was.x, 0, was.z)
	linear_velocity += -flat.normalized() * lost * 0.25 + Vector3.UP * 1.6
	angular_velocity = Vector3.UP * (1.0 if randf() < 0.5 else -1.0) * clampf(4.0 + lost * 0.5, 4.5, 8.0)
	_was = linear_velocity
	_late.clear()


## On the slide's snow with no car near: there is nothing to run into but the slope itself, however hard it takes it.
func _on_the_run() -> bool:
	var at := global_position
	if absf(at.x - LongSlide.middle_x(at.z)) > 5.0 or at.y > LongSlide.ground(at.x, at.z) + 1.2:
		return false
	for c: Node3D in get_tree().get_nodes_in_group("traffic_car") + get_tree().get_nodes_in_group("camper"):
		if c.is_visible_in_tree() and c.global_position.distance_to(at) < 5.0:
			return false
	return true


func _touched_down(hard: float) -> void:
	bounces += 1
	linear_velocity += normal * minf(hard * 0.55, 3.6)
	_was = linear_velocity
	Sfx.play3d("bell", global_position, -4.0, 0.1, 0.4)


func _process(delta: float) -> void:
	super(delta)
	var want := clampf(float(_heel[0].y) - float(_heel[0].x) - float(_heel[1].x) + float(_heel[1].y), -1.0, 1.0)
	_brush_at = lerpf(_brush_at, want, 1.0 - exp(-9.0 * delta))
	# flat across the front rim when it rests, over the side when it steers
	_brush.position.x = 0.50 * (_brush_at if absf(_brush_at) > 0.15 else 0.9)
	_brush.rotation = Vector3(-0.35, 0, (0.95 if _brush.position.x > 0.0 else -0.95) * (1.55 - absf(_brush_at)))
	_brush.visible = true
	_heap.visible = snow > 0.02
	if _heap.visible:
		var full := minf(snow, 0.35) if riders[0] != null else snow      # who sits in it sits in a hollow
		_heap.position.y = lerpf(0.20, 0.64, full)
		_heap.scale = Vector3(lerpf(0.24, 0.45, full), lerpf(0.06, 0.24, snow), lerpf(0.66, 0.98, full))
	if _tip >= 0.0:
		# over its nose: up from the back edge, out, and down again
		var up := smoothstep(0.0, 0.6, _tip) * (1.0 - smoothstep(0.95, TIP_S, _tip))
		var turn := Basis(Vector3.RIGHT, -1.25 * up)
		var nose := Vector3(0, 0.1, -0.9)
		_look.rotation.x = -1.25 * up
		_look.position = nose - turn * nose
	else:
		_look.rotation.x = 0.0
		_look.position.z = 0.0
