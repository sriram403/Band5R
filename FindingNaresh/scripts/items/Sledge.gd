class_name Sledge
extends SnowSlider

## Naresh's old car bonnet with two runners and a rope (the user, 2026-12-28: the core toy of the new opening).
## Where you stand decides: at its nose E takes the rope (it follows you uphill), at its back E takes the edge and you
## push (E or jump again: you're on, the speed stays), at its side E sits you on it.
## Riding: left / right drags that heel, back drags both, forward leans down (hands push you off when it stands). The
## front one and the back one both have heels: together they turn harder, against each other they brake. E or jump
## gets you off at any speed. Behind the seats a wheel can be tied on.

signal van_roof(van: Camper, hard: float)      ## it came down on the van's roof

const SEATS := [Vector3(0, 0.30, -0.16), Vector3(0, 0.38, 0.54)]
const HEEL := 165.0                  ## N one dragged heel brakes
const BOTH := 230.0                  ## N more with both
const TURN := [1.0, 0.6]             ## how much the front and the back heels turn it
const ROPE := 1.7
const TUMBLE_S := 1.1
const LOAD_FEELS := 46.0             ## kg a tied wheel counts for: it should be felt

var riders: Array = [null, null]     ## PlayerRig, front and back
var tower: PlayerRig = null          ## has the rope
var pusher: PlayerRig = null
var home := Transform3D()
var spills := 0                      ## times somebody was thrown off (tests)
var top_speed := 0.0                 ## of this run, m/s
var _in := [Vector2.ZERO, Vector2.ZERO]       ## what each rider asks
var _heel := [Vector2.ZERO, Vector2.ZERO]     ## x left, y right heel in the snow, 0..1, eased
var _look: Node3D
var _slot: Node3D
var _seat: Array[Node3D] = []
var _boots: Array = []
var _rope: Array[MeshInstance3D] = []
var _fov := [0.0, 0.0]
var _yaw_seen := 0.0
var _clear := {}                     ## PlayerRig -> s it still passes through the sledge
var _hit_cd := 0.0
var _tracks: SnowTracks
var _heels: SnowTracks
var _spray: Array[CPUParticles3D] = []
var _runner: NoiseLoop
var _hiss: NoiseLoop
var _wind: NoiseLoop
var _t := 0.0
var _roof_cd := 0.0
var _lean := 0.0


func _ready() -> void:
	add_to_group("sledge")
	name = "Sledge"
	foot = Vector2(0.40, 0.92)
	var cs := CollisionShape3D.new()
	var hull := ConvexPolygonShape3D.new()
	hull.points = PackedVector3Array([Vector3(-0.52, 0.13, 1.08), Vector3(0.52, 0.13, 1.08), Vector3(-0.52, 0.13, -0.85), Vector3(0.52, 0.13, -0.85),
		Vector3(-0.55, 0.30, 1.10), Vector3(0.55, 0.30, 1.10), Vector3(-0.45, 0.42, -1.18), Vector3(0.45, 0.42, -1.18)])
	cs.shape = hull
	add_child(cs)
	_build()
	crashed.connect(_crash)
	set_meta("prompt", "Sit on it")
	set_meta("prompt_fn", _prompt)
	set_meta("callback", _use)
	set_meta("held_prompt_fn", func(_p, it) -> String: return "Tie it on" if (it is SpareWheel or it is NareshChest) and load_item() == null else "")
	set_meta("held_action", func(p, it, _dt, first) -> void:
		if first and (it is SpareWheel or it is NareshChest) and load_item() == null:
			tie(it, p))


# --- what it looks like ---------------------------------------------------------

func _build() -> void:
	_look = Node3D.new()
	_look.name = "Look"
	add_child(_look)
	var steel := ToonMat.make(Color(0.36, 0.37, 0.40), 0.012, 0.5)
	var dark := ToonMat.make(Color(0.10, 0.10, 0.11), 0.0)
	var wood := ToonMat.make(Color(0.24, 0.24, 0.25), 0.006)
	_look.add_child(Build.node(_bonnet(), steel, Transform3D.IDENTITY, "Bonnet"))
	for s in [-1.0, 1.0]:
		_look.add_child(Build.box(Vector3(0.07, 0.10, 1.75), wood, Vector3(0.40 * s, 0.05, 0.12), Vector3.ZERO, "Runner"))
		_look.add_child(Build.box(Vector3(0.07, 0.08, 0.46), wood, Vector3(0.40 * s, 0.13, -0.93), Vector3(24, 0, 0), "RunnerTip"))
	for z in [SEATS[0].z, SEATS[1].z]:
		_look.add_child(Build.box(Vector3(0.56, 0.05, 0.36), dark, Vector3(0, 0.25, z + 0.06), Vector3.ZERO, "Mat"))
	Build.join(_look)
	_slot = Node3D.new()
	_slot.name = "LoadSlot"
	_slot.transform = Transform3D(Basis.from_euler(Vector3(-PI * 0.5, 0, 0)), Vector3(0, 0.40, 0.82))
	_look.add_child(_slot)
	for k in 2:
		var s := Node3D.new()
		s.name = "Seat%d" % k
		s.position = SEATS[k]
		_look.add_child(s)
		_seat.append(s)
		var pair := []
		for side in [-1.0, 1.0]:
			var leg := Node3D.new()
			leg.add_child(Build.box(Vector3(0.105, 0.10, 0.48), ToonMat.make(Color(0.20, 0.20, 0.23), 0.004), Vector3(0, 0, -0.26), Vector3.ZERO, "Shin"))
			leg.add_child(Build.box(Vector3(0.115, 0.24, 0.10), ToonMat.make(Color(0.06, 0.06, 0.07), 0.004), Vector3(0, 0.05, -0.55), Vector3.ZERO, "Boot"))
			leg.visible = false
			s.add_child(leg)
			pair.append(leg)
		_boots.append(pair)
	for i in 5:
		var r := Build.cyl(0.013, 1.0, dark, Vector3.ZERO, Vector3.ZERO, 6, "Rope%d" % i)
		r.top_level = true
		r.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(r)
		_rope.append(r)
	_tracks = SnowTracks.make(2600, 0.10, Color(0.60, 0.63, 0.69))
	add_child(_tracks)
	_heels = SnowTracks.make(900, 0.15, Color(0.50, 0.53, 0.59))
	add_child(_heels)
	for i in 3:                       # left heel, right heel, the nose
		var e := CPUParticles3D.new()
		e.name = "Powder%d" % i
		var m := SphereMesh.new()
		m.radius = 0.05
		m.height = 0.10
		m.radial_segments = 6
		m.rings = 3
		m.material = ToonMat.make(Color(0.93, 0.95, 0.99), 0.0)
		e.mesh = m
		e.amount = 70 if i < 2 else 50
		e.lifetime = 0.75
		e.local_coords = false
		e.emitting = false
		e.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		e.emission_box_extents = Vector3(0.08, 0.02, 0.18) if i < 2 else Vector3(0.5, 0.02, 0.1)
		e.position = Vector3(-0.68, 0.05, -0.55) if i == 0 else (Vector3(0.68, 0.05, -0.55) if i == 1 else Vector3(0, 0.05, -0.95))
		e.direction = Vector3(-0.8, 0.9, 0.2) if i == 0 else (Vector3(0.8, 0.9, 0.2) if i == 1 else Vector3(0, 1, 0.1))
		e.spread = 28.0 if i < 2 else 65.0
		e.gravity = Vector3(0, -7.0, 0)
		e.initial_velocity_min = 1.0
		e.initial_velocity_max = 3.0
		e.scale_amount_min = 0.5
		e.scale_amount_max = 2.4 if i < 2 else 1.6
		add_child(e)
		_spray.append(e)
	_runner = _loop(NoiseLoop.Kind.RAIN, -9.0)
	_hiss = _loop(NoiseLoop.Kind.STEAM, -8.0)
	_wind = _loop(NoiseLoop.Kind.WIND, 2.0)


func _loop(kind: int, db: float) -> NoiseLoop:
	var n := NoiseLoop.new()
	n.kind = kind
	n.volume_db = db
	n.target = 0.0
	add_child(n)
	return n


## The tin: arched across, its front edge curled up.
func _bonnet() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const NX := 10
	const NZ := 16
	for under in 2:
		for j in NZ + 1:
			for i in NX + 1:
				var u := float(i) / NX * 2.0 - 1.0
				var t := float(j) / NZ
				var z := lerpf(-1.12, 1.12, t)
				var half := lerpf(0.47, 0.60, smoothstep(0.0, 0.45, t))
				var y := 0.24 - 0.09 * u * u + 0.15 * pow(maxf(0.0, 1.0 - t * 3.6), 1.7)
				st.add_vertex(Vector3(u * half, y - 0.03 * under, z))
	var row := NX + 1
	var sheet := row * (NZ + 1)
	for under in 2:
		for j in NZ:
			for i in NX:
				var a := under * sheet + j * row + i
				var tri := [a, a + 1, a + row, a + 1, a + row + 1, a + row]
				if under == 1:
					tri.reverse()
				for v: int in tri:
					st.add_index(v)
	st.generate_normals()
	return st.commit()


# --- hands on it ------------------------------------------------------------------

func _keys(p: PlayerRig) -> String:
	return "stick: heels" if p.dev.kind == InputDevice.Kind.PAD else "A / D heels, S both"


func _side(p: PlayerRig) -> String:
	var l := to_local(p.global_position)
	if l.z < -1.0 and absf(l.x) < absf(l.z):
		return "rope"
	if l.z > 0.95 and absf(l.x) < absf(l.z):
		return "push"
	return "sit"


func _prompt(p: PlayerRig) -> String:
	if p.bench != null or p.seat != null:
		return ""
	match _side(p):
		"rope": return "Take the rope" if tower == null else ""
		"push":
			if pusher == null:
				return "Push"
	return "Sit on it  (%s)" % _keys(p) if riders[0] == null or riders[1] == null else ""


func _use(p: PlayerRig) -> void:
	match _side(p):
		"rope":
			if tower == null:
				tower = p
				_take(p)
				Sfx.play3d("pickup", global_position, -4.0)
				return
		"push":
			if pusher == null:
				pusher = p
				_take(p)
				Sfx.play3d("hit_metal", global_position, -12.0)
				return
	mount(p)


func _take(p: PlayerRig) -> void:
	p.towing = self
	add_collision_exception_with(p)
	_clear.erase(p)


func let_go(p: PlayerRig) -> void:
	if p.towing == self:
		p.towing = null
	if tower == p:
		tower = null
	if pusher == p:
		pusher = null
	_clear[p] = 0.6


## The rope is light work: hardly slower than without it.
func tow_speed(p: PlayerRig, v: float) -> float:
	var heavy := (on_it - _loose_kg()) / 90.0
	return minf(v, lerpf(7.3, 5.4, clampf(heavy, 0.0, 1.0))) if p == tower else minf(v, lerpf(7.0, 5.2, clampf(heavy, 0.0, 1.0)))


func _loose_kg() -> float:
	return LOAD_FEELS * 0.45 if load_item() != null else 0.0


func _tow_text(p: PlayerRig) -> String:
	if p == pusher:
		return "[%s]  Jump on     [%s]  Let go" % [p.dev.glyph("enter"), p.dev.glyph("drop")]
	return "[%s]  Let go" % p.dev.glyph("drop")


## Stays where it is, however long nobody is near (LongSlide).
func kept() -> bool:
	return false


## Every tick with the rope or the back edge in hand (PlayerRig._scan).
func tow_controls(p: PlayerRig) -> void:
	var text := _tow_text(p)
	if text != p.prompt_text:
		p.prompt_text = text
		p.prompt_changed.emit(text)
	p.current_target = null
	var far := p.global_position.distance_to(global_position)
	if p.knocked_t > 0.0 or p.seat != null or p.bench != null or far > (5.0 if p == tower else 3.4):
		let_go(p)
		return
	if p == pusher and (p.dev.just_pressed("enter") or p.dev.just_pressed("jump")):
		let_go(p)
		if riders[0] == null or riders[1] == null:
			mount(p)
	elif p.dev.just_pressed("drop"):
		let_go(p)


func mount(p: PlayerRig) -> bool:
	var k := 0 if riders[0] == null else 1
	if riders[k] != null or p.bench != null or p.seat != null or p.held != null:
		return false
	if p.towing != null:
		p.towing.let_go(p)
	if riders == [null, null]:
		top_speed = 0.0
	riders[k] = p
	p.bench = self
	_clear.erase(p)
	add_collision_exception_with(p)
	var keep := linear_velocity
	if keep.length() < 1.0 and p.velocity.length() > 1.5:
		keep += -global_basis.z * 1.2         # sat down in a hurry
	p.set_seat_body(true, _seat[k].global_transform)
	p.pitch = -0.16
	if k == 1:
		p.eye_height += 0.36              # he sits up behind, to see over the hat
	_fov[k] = p.base_fov
	_weigh()
	linear_velocity = keep
	_was = keep
	Sfx.play3d("hit_metal", global_position, -9.0, 0.1, 0.7)
	for l: Node3D in _boots[k]:
		l.visible = true
		for m in l.get_children():
			(m as VisualInstance3D).layers = 1 << (2 - p.index)       # your own eyes only: the other one sees the figure's legs
	_yaw_seen = global_rotation.y
	return true


## PlayerRig calls it for whatever ends a ride from outside too.
func stand(p: PlayerRig) -> void:
	var k := riders.find(p)
	if k < 0:
		p.bench = null
		return
	riders[k] = null
	p.bench = null
	p.base_fov = _fov[k]
	p._mesh_root.rotation = Vector3.ZERO
	for l: Node3D in _boots[k]:
		l.visible = false
	var left := global_basis.x * (-1.0 if to_local(p.global_position).x <= 0.0 else 1.0)
	left.y = 0.0
	var at := global_position + left.normalized() * 0.55
	at.y = maxf(LongSlide.ground(at.x, at.z), global_position.y - 0.3) + 0.12
	var pitch := p.pitch
	var yaw := p.yaw
	p.set_seat_body(false, Transform3D(Basis(Vector3.UP, yaw), at))
	p.pitch = pitch
	_clear[p] = 1.0
	_weigh()


## Off at any speed: at a walk you step off, faster you roll through the snow.
func bail(p: PlayerRig) -> void:
	var v := linear_velocity
	stand(p)
	if v.length() > 3.2:
		var side := (p.global_position - global_position).normalized()
		_throw(p, v * 0.62 + side * 1.6 + Vector3.UP * 1.6)
	else:
		p.velocity = v


func _throw(p: PlayerRig, v: Vector3) -> void:
	p.knock(v.limit_length(11.0))
	p.knocked_t = TUMBLE_S
	_puff(p.global_position + Vector3.UP * 0.3, 1.0)


func _crash(lost: float, was: Vector3) -> void:
	if _t < 1.0:
		return
	Sfx.play3d("hit_metal_heavy", global_position, clampf(-8.0 + lost, -8.0, 4.0))
	_puff(global_position + Vector3.UP * 0.4, 1.4)
	for b: SnowBank in get_tree().get_nodes_in_group("snow_bank"):
		if b.global_position.distance_to(global_position) < 3.2:
			# heaped snow gives way: through it, white all over, still sitting
			b.burst(_puff)
			linear_velocity = was * 0.6
			_was = linear_velocity
			_late.clear()                # one crash, not a second one a tick later
			return
	var i := 0
	for p: PlayerRig in riders.duplicate():
		if p == null:
			continue
		stand(p)
		spills += 1
		i += 1
		_throw(p, was * 0.45 + Vector3.UP * (2.6 + 0.6 * i) + global_basis.x * (1.4 if i == 1 else -1.4))
	var w := load_item()
	if w != null and lost > 6.0:       # the knot gives way
		w.unstow()
		if w is SpareWheel:
			w.roll_off(was * 0.7 + Vector3.UP * 1.5, self)
		else:                          # the chest
			(w as RigidBody3D).linear_velocity = was * 0.7 + Vector3.UP * 1.5
		_weigh()


func _puff(at: Vector3, k: float) -> void:
	var e := CPUParticles3D.new()
	var m := SphereMesh.new()
	m.radius = 0.09
	m.height = 0.18
	m.radial_segments = 6
	m.rings = 3
	m.material = ToonMat.make(Color(0.95, 0.96, 1.0), 0.0)
	e.mesh = m
	e.one_shot = true
	e.explosiveness = 0.92
	e.amount = int(46 * k)
	e.lifetime = 1.1
	e.direction = Vector3.UP
	e.spread = 75.0
	e.gravity = Vector3(0, -6, 0)
	e.initial_velocity_min = 1.5
	e.initial_velocity_max = 4.6
	e.scale_amount_min = 0.4
	e.scale_amount_max = 1.7
	get_parent().add_child(e)
	e.global_position = at
	e.emitting = true
	e.finished.connect(e.queue_free)
	Sfx.play3d("hit_soft", at, 0.0, 0.1, 0.8)


func load_item() -> Carryable:
	for c in _slot.get_children():
		if c is SpareWheel or c is NareshChest:
			return c
	return null


func tie(w: Carryable, _p: PlayerRig = null) -> void:
	w.stow(_slot)
	if w is NareshChest:                 # upright and square across it
		w.transform = Transform3D(Basis.from_euler(Vector3(PI * 0.5, 0, 0)), Vector3.ZERO)
	# stowed things are out of the physics world: the hand has to find it to untie it
	var a := Build.interact_area(Vector3(0.95, 0.5, 0.95), Vector3(0, 0.45, 0.95), "Untie it", _use, "Untie")
	a.set_meta("prompt_fn", func(p) -> String:
		return "Untie it" if load_item() != null and p.held == null and p.bench == null and absf(to_local(p.global_position).x) > 0.75 else _prompt(p))
	a.set_meta("callback", func(p):
		var it := load_item()
		if it != null and p.held == null and absf(to_local(p.global_position).x) > 0.75:
			p.pick_up(it)
			_weigh()
		else:
			_use(p))
	add_child(a)
	Sfx.play3d("creak", global_position, -8.0)
	_weigh()


func _weigh() -> void:
	var kg := 0.0
	for p in riders:
		if p != null:
			kg += 72.0
	if load_item() != null:
		kg += LOAD_FEELS
	elif has_node("Untie"):
		get_node("Untie").free.call_deferred()
	on_it = kg
	var heavy := load_item() != null
	turn_quick = 9.0 if not heavy else 3.0
	grip = 0.85 if not heavy else 0.62


# --- riding -------------------------------------------------------------------------

## From the rider's own tick (PlayerRig._scan).
func ride_controls(p: PlayerRig) -> void:
	if p.prompt_text != "":
		p.prompt_text = ""
		p.prompt_changed.emit("")
	p.current_target = null
	var k := riders.find(p)
	if k < 0:
		return
	_in[k] = p.movement_input()
	if p.dev.just_pressed("enter") or p.dev.just_pressed("jump"):
		bail(p)


func _physics_process(delta: float) -> void:
	_t += delta
	_hit_cd -= delta
	for p: PlayerRig in _clear.keys():
		_clear[p] -= delta
		if _clear[p] <= 0.0 and (p.global_position - global_position).length() > 1.6:
			remove_collision_exception_with(p)
			_clear.erase(p)
	_steer(delta)
	_ropes()
	super(delta)
	_against_van()
	for b: SnowBank in get_tree().get_nodes_in_group("snow_bank"):
		if b.square_to(global_position, linear_velocity):
			crashed.emit(linear_velocity.length() * 0.4, linear_velocity)
			break
	top_speed = maxf(top_speed, linear_velocity.length())
	if landed > 2.0 and last_air > 0.25:
		_puff(global_position, clampf(landed * 0.25, 0.5, 1.2))
		Sfx.play3d("hit_metal_heavy", global_position, clampf(-16.0 + landed * 2.0, -14.0, -2.0), 0.1, 0.8)
		_touched_down(landed)
		landed = 1.9
	if _over_t > 0.12:
		for p: PlayerRig in riders.duplicate():
			if p != null:
				stand(p)
				spills += 1
				_throw(p, linear_velocity * 0.6 + Vector3.UP * 2.0)
	for k in 2:
		var p: PlayerRig = riders[k]
		if p != null:
			p.global_transform = _seat[k].global_transform.orthonormalized()
	_run_into()
	# what stays in the snow
	for i in 2:
		_tracks.mark(i, feet[i + 2], normal, 1.0 + powder * 0.8)
	for i in 2:
		var h := maxf(_heel[0][i], _heel[1][i])
		var at := Vector3.INF
		if h > 0.4 and grounded and absf(speed) > 1.0:
			at = to_global(Vector3(0.68 * (i * 2 - 1), 0.0, -0.6))
			at.y = LongSlide.ground(at.x, at.z)
		_heels.mark(i, at, normal)


## The van's floor is higher than a sledge: without this it slides in underneath, riders and all.
const VAN := Vector2(1.0, 2.7)        ## half its width and length
func _against_van() -> void:
	var van := get_tree().get_first_node_in_group("camper") as Node3D
	_roof_cd -= get_physics_process_delta_time()
	if van == null:
		return
	var l := van.to_local(global_position)
	if l.y > 2.2 and l.y < 3.7 and absf(l.x) < 1.5 and l.z > -3.9 and l.z < 3.4:
		# on its roof: down over the windscreen
		if not grounded and l.y > 2.95:
			return                       # only flying over it
		if _roof_cd <= 0.0:
			_roof_cd = 4.0
			van_roof.emit(van as Camper, clampf(-_was.y, 0.0, 9.0))
			# the roof takes its way across; what is left goes forward, where the roof slopes
			linear_velocity = (van as RigidBody3D).linear_velocity - van.global_basis.z * 5.0 + Vector3.UP * 1.2
			_was = linear_velocity
			_late.clear()
		linear_velocity += -van.global_basis.z * 7.0 * get_physics_process_delta_time()
	var nose := van.global_basis.inverse() * global_basis.z
	var out := VAN + Vector2(absf(nose.x), absf(nose.z)) * 0.9 + Vector2.ONE * 0.2
	var in_x := out.x - absf(l.x)
	var in_z := out.y - absf(l.z)
	if in_x <= 0.0 or in_z <= 0.0 or absf(l.y) > 2.2:
		return
	var n := van.global_basis.x * signf(l.x) if in_x < in_z else van.global_basis.z * signf(l.z)
	n = Vector3(n.x, 0, n.z).normalized()
	global_position += n * minf(minf(in_x, in_z), 0.25)
	var into := linear_velocity.dot(n)
	if into < 0.0:
		linear_velocity -= n * into * 1.25       # the next tick sees the speed gone: that is the crash


## It came down after a flight, `hard` m/s.
func _touched_down(_hard: float) -> void:
	pass


func _steer(delta: float) -> void:
	var turn := 0.0
	var heels := 0.0
	for k in 2:
		var want := Vector2.ZERO
		if riders[k] != null:
			var m: Vector2 = _in[k]
			want = Vector2(clampf(-m.x, 0, 1), clampf(m.x, 0, 1))
			if m.y < -0.3:
				want = Vector2(maxf(want.x, -m.y), maxf(want.y, -m.y))
			turn += m.x * TURN[k]
			if m.y > 0.3:
				if absf(speed) < 2.2 and grounded:
					pull += -global_basis.z * (3.4 if k == 1 else 2.4)       # hands in the snow
				elif k == 0:
					tuck = 1.0
		_in[k] = Vector2.ZERO
		_heel[k] = (_heel[k] as Vector2).move_toward(want, delta * 9.0)
		var h: Vector2 = _heel[k]
		heels += maxf(h.x, h.y) * HEEL + minf(h.x, h.y) * BOTH
	steer = clampf(turn, -1.3, 1.3)
	drag_n = heels


func _ropes() -> void:
	if tower != null:
		var hand := tower.global_position + Vector3.UP * 0.7
		var nose := to_global(Vector3(0, 0.2, -1.1))
		var d := hand - nose
		d.y = 0.0
		var over := d.length() - (ROPE - 0.35)
		if over > 0.0 and d.length() > 0.1:
			var u := d.normalized()
			var closing := linear_velocity.dot(u) - tower.velocity.dot(u)
			pull += u * clampf(over * 60.0 - closing * 11.0, 0.0, 34.0)
			face = atan2(-u.x, -u.z)
	if pusher != null:
		var f := Basis(Vector3.UP, pusher.yaw) * Vector3.FORWARD
		var to := pusher.global_position + f * 1.62 - global_position
		to.y = 0.0
		var ahead := to.dot(f)
		var rel := (pusher.velocity - linear_velocity).dot(f)
		if ahead > -0.25:                # hands push, they don't hold it back
			pull += f * clampf(ahead * 40.0 + rel * 9.0, 0.0, 16.0)
		var side := to - f * ahead
		if side.length() > 0.02:
			pull += side * 25.0
		face = atan2(-f.x, -f.z)


## Whoever stands in its way goes over, softly.
func _run_into() -> void:
	if _hit_cd > 0.0 or linear_velocity.length() < 3.5:
		return
	for n in get_tree().get_nodes_in_group("player"):
		var p := n as PlayerRig
		if p == null or p in riders or p == tower or p == pusher or _clear.has(p) or p.seat != null or p.bench != null or p.knocked_t > 0.0:
			continue
		var l := to_local(p.global_position + linear_velocity * -0.02)
		if absf(l.x) < 0.8 and absf(l.y) < 1.0 and l.z > -1.9 and l.z < 1.0:
			_hit_cd = 0.8
			_clear[p] = 1.2
			add_collision_exception_with(p)
			_throw(p, linear_velocity * 0.45 + Vector3.UP * 3.4)
			Sfx.play3d("hit_metal", global_position, 0.0)


# --- every drawn frame: the ride's feel ---------------------------------------------

func _process(delta: float) -> void:
	var xf := get_global_transform_interpolated()
	var yaw := xf.basis.get_euler().y
	var turned := wrapf(yaw - _yaw_seen, -PI, PI)
	_yaw_seen = yaw
	var v := linear_velocity.length()
	var fast := clampf(v / 12.0, 0.0, 1.2)
	var tilt := 0.0
	for k in 2:
		if riders[k] != null:
			tilt += (_heel[k].x - _heel[k].y) * (0.10 if k == 0 else 0.05)
	_lean = lerpf(_lean, tilt * clampf(v / 5.0, 0.0, 1.0), 1.0 - exp(-7.0 * delta))
	var shake := fast * (1.0 if grounded else 0.0) * (0.6 + 0.8 * powder)
	_look.rotation.z = _lean * 0.55
	_look.position.y = absf(sin(_t * 31.0)) * 0.012 * shake
	for k in 2:
		var p: PlayerRig = riders[k]
		var h: Vector2 = _heel[k]
		if p == null:
			continue
		p.yaw = wrapf(p.yaw + turned, -PI, PI)
		p.cam_roll = lerpf(p.cam_roll, _lean * 1.1 + xf.basis.get_euler().z * 0.55, 1.0 - exp(-9.0 * delta))
		p.base_fov = lerpf(p.base_fov, _fov[k] + 15.0 * smoothstep(0.25, 1.0, fast), 1.0 - exp(-3.0 * delta))
		p.bob_offset = Vector3(sin(_t * 23.0) * 0.006, sin(_t * 37.0) * 0.010 + sin(_t * 17.0) * 0.007, 0) * shake \
			+ Vector3.DOWN * clampf(landed, 0.0, 1.9) * 0.09
		for i in 2:
			var s := float(i * 2 - 1)
			var d: float = h[i]
			var leg := _boots[k][i] as Node3D
			leg.position = Vector3(0.17 * s, 0.05, -0.36)
			leg.rotation = Vector3(-0.04 - 0.50 * d + sin(_t * 40.0 + i) * 0.03 * d, -s * 0.55 * d, 0)
			p.body._leg(i, Vector3(0.11 * s, 0.0, 0.0), 1.42 - 0.12 * d, 1.42 - 0.30 * d, 0.88)
			var l := p._mesh_root.get_node("LegR" if i == 1 else "LegL") as Node3D
			l.transform.basis = Basis(Vector3.UP, -s * 0.8 * d) * l.transform.basis
		p._mesh_root.rotation = Vector3(-0.32 * tuck_look(k), 0, _lean * 1.6)
	_draw_rope()
	for i in 2:
		var h := maxf(_heel[0][i], _heel[1][i])
		_spray[i].emitting = h > 0.3 and v > 1.2 and grounded
		_spray[i].initial_velocity_max = 1.2 + v * 0.42
	_spray[2].emitting = grounded and (powder > 0.45 or absf(slip) > 1.8) and v > 2.5
	_spray[2].initial_velocity_max = 0.8 + v * 0.30
	var turning := clampf(absf(slip) / 2.5 + absf(bite) / 11.0, 0.0, 1.0)
	var on := 1.0 if grounded and v > 0.4 else 0.0
	var heel := maxf(maxf(_heel[0].x, _heel[0].y), maxf(_heel[1].x, _heel[1].y))
	_runner.target = on * clampf(v / 11.0, 0.05, 1.0) * 0.8
	_hiss.target = on * clampf(turning * 0.6 + heel * 0.6, 0.0, 1.0) * clampf(v / 6.0, 0.0, 1.0)
	_wind.target = clampf((v - 3.0) / 9.0, 0.0, 1.0)


func tuck_look(k: int) -> float:
	var p: PlayerRig = riders[k]
	return 1.0 if p != null and p.dev != null and p.dev.move().y > 0.3 else 0.0


## From the nose to the hand, sagging when slack; lying in the snow when nobody has it.
func _draw_rope() -> void:
	var xf := get_global_transform_interpolated()
	var a := xf * Vector3(0, 0.33, -1.08)
	var b := xf * Vector3(0.34, 0.27, -0.45)
	var sag := 0.02
	if tower != null:
		var t := tower.get_global_transform_interpolated()
		b = t.origin + Basis(Vector3.UP, tower.yaw) * Vector3(0.26, 0.82, 0.05)
		sag = clampf(ROPE + 0.4 - a.distance_to(b), 0.03, 0.5)
	elif riders[0] != null:
		b = xf * Vector3(0.16, 0.56, -0.40)
	var last := a
	for i in _rope.size():
		var k := float(i + 1) / _rope.size()
		var p := a.lerp(b, k) + Vector3.DOWN * sag * sin(k * PI)
		if tower != null:
			p.y = maxf(p.y, Landscape.ground(p.x, p.z) + 0.03)
		var d := p - last
		if d.length() > 0.001:
			_rope[i].global_transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(1, d.length(), 1)), (p + last) * 0.5)
		last = p


## Everything back as at the start.
func put_home() -> void:
	for p in riders.duplicate():
		if p != null:
			stand(p)
	if tower != null:
		let_go(tower)
	if pusher != null:
		let_go(pusher)
	put(home)
	_t = 0.0
	_tracks.clear()
	_heels.clear()
