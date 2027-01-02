extends Node3D

## A snowball on a pole behind the van: it rolls, it grows, and let go it rolls on into ten snowmen.
## The rope only holds the ball back from getting further away: the van never feels it (as in Tow.gd).
const HOOK := Vector3(0, 0.69, 3.48)          ## van body frame
const RING := Vector3(0.0, 2.10, -2.15)       ## the cord's red ring in the cab, both seats see it
const LENGTH := 5.0                           ## m of rope before the ball's skin
const GROWS := 3.5
const AIM := 0.10                             ## rad from the middle of the view
const POLE := 3.3
const PINS_AT := -105.0

var van: Camper
var balls: Array[GiantSnowball] = []
var poles: Array[Node3D] = []
var tied := -1                                ## which ball is on the rope
var let_loose := 0                            ## (tests)
var down := 0                                 ## snowmen bowled over
var pins: Array[Node3D] = []
var hook: Area3D
var ring: Node3D
var rope: Array[MeshInstance3D] = []
var _end := Vector3.ZERO                      ## the loose end
var _told := false
var _pull := 0.0
var snow := ToonMat.make(Color(0.98, 0.98, 0.98))
var black := ToonMat.make(Color(0.08, 0.08, 0.08))
var red := ToonMat.make(Color(0.85, 0.04, 0.04))


static func gym_setup(b: LevelBuilder) -> void:
	var field := ToonMat.make(Color(0.79, 0.79, 0.79)).duplicate() as StandardMaterial3D
	field.cull_mode = BaseMaterial3D.CULL_DISABLED
	for tile: MeshInstance3D in b.world.get_node("Terrain/TerrainMesh").get_children():
		tile.material_override = field
	var here := Transform3D(Basis(), b.camper_spawn.origin * Vector3(1, 0, 1))
	var brow := SnowballBrow.new()
	brow.name = "SnowballBrow"
	brow.bare = true
	b.world.add_child(brow)
	var toy := new()
	toy.name = "BallRope"
	toy.transform = here
	b.world.add_child(toy)
	b.player_spawns[0] = here * Transform3D(Basis(Vector3.UP, -0.9), Vector3(-2.6, 0.1, 5.2))
	b.player_spawns[1] = here * Transform3D(Basis(Vector3.UP, 0.5), Vector3(2.6, 0.1, 9.6))


func _ready() -> void:
	process_physics_priority = 10             # after the players: its word for the ring is the last one
	for k in 18:
		var piece := Build.cyl(0.035, 1, black, Vector3.ZERO, Vector3.ZERO, 6)
		add_child(piece)
		rope.append(piece)
	# ten in a triangle, the point towards the van
	for row in 4:
		for k in row + 1:
			_pin(Vector3((k - row * 0.5) * 2.1, 0, PINS_AT - row * 1.9))
	_end = to_global(Vector3(0, 0.05, 6.5))
	_start.call_deferred()


func _start() -> void:
	await get_tree().physics_frame
	# one behind the van, two more waiting beside it
	for at: Vector3 in [Vector3(0, 0, 7.6), Vector3(5.5, 0, 9.0), Vector3(-5.5, 0, 10.5)]:
		var b := GiantSnowball.new()
		SnowballBrow.now.add_child(b)
		b.grows = GROWS
		b.put(to_global(at), 0.45)
		var k := balls.size()
		balls.append(b)
		var pole := Node3D.new()
		pole.name = "Pole"
		add_child(pole)
		pole.global_position = b.global_position
		pole.add_child(Build.cyl(0.05, POLE, black, Vector3.ZERO, Vector3(0, 0, 90), 8))
		for s: int in [-1, 1]:
			pole.add_child(Build.cyl(0.075, 0.16, red, Vector3(s * (POLE * 0.5 - 0.1), 0, 0), Vector3(0, 0, 90), 8))
		var a := Build.interact_area(Vector3(POLE + 0.2, 0.5, 0.5), Vector3.ZERO, "Tie the rope", func(_p: PlayerRig) -> void: tie(k), "PoleArea")
		a.set_meta("prompt_fn", func(_p: PlayerRig) -> String: return _word(k))
		pole.add_child(a)
		poles.append(pole)


func _pin(at: Vector3) -> void:
	var man := Node3D.new()
	man.name = "Pin"
	man.position = at
	add_child(man)
	for j in 3:
		man.add_child(Build.sphere(0.55 - 0.1 * j, snow, Vector3.UP * [0.42, 1.12, 1.73][j]))
		man.add_child(Build.sphere(0.056, black, Vector3(0, 0.74 + j * 0.23, 0.45)))
	for s: int in [-1, 1]:
		man.add_child(Build.sphere(0.055, black, Vector3(0.13 * s, 1.79, 0.31)))
	man.add_child(Build.cyl(0.43, 0.065, black, Vector3.UP * 2.01))
	man.add_child(Build.cyl(0.26, 0.34, black, Vector3.UP * 2.18))
	pins.append(man)


func _alive(k: int) -> bool:
	return k >= 0 and k < balls.size() and is_instance_valid(balls[k]) and not balls[k].burst


func _gap(k: int) -> float:
	return hook.global_position.distance_to(balls[k].global_position) - balls[k].r


func _word(k: int) -> String:
	if not _alive(k) or hook == null:
		return ""
	if tied == k:
		return "Let it go"
	return "Tie the rope" if tied < 0 and _gap(k) <= LENGTH + 0.5 else ""


## The nearest ball the rope reaches, -1 none.
func _near() -> int:
	var best := -1
	for k in balls.size():
		if _alive(k) and _gap(k) <= LENGTH + 0.5 and (best < 0 or _gap(k) < _gap(best)):
			best = k
	return best


func tie(k: int) -> void:
	if tied >= 0:
		loose()
	elif _alive(k) and _gap(k) <= LENGTH + 0.5:
		tied = k
		Sfx.play3d("pickup", poles[k].global_position)
	else:
		Sfx.play3d("creak", hook.global_position)


func loose() -> void:
	if tied < 0:
		return
	_end = poles[tied].global_position
	tied = -1
	let_loose += 1
	Sfx.play3d("latch", hook.global_position, 4.0)
	Sfx.play3d("creak", hook.global_position, 0.0)


func _fit(v: Camper) -> void:
	van = v
	v._body_root.add_child(Build.box(Vector3(0.12, 0.12, 0.62), black, HOOK + Vector3(0, -0.2, -0.27)))
	hook = Build.interact_area(Vector3(0.64, 0.54, 0.49), HOOK, "Tie the rope", func(_p: PlayerRig) -> void: tie(_near()), "RopeHook")
	hook.set_meta("prompt_fn", func(_p: PlayerRig) -> String: return "Let it go" if tied >= 0 else ("Tie the rope" if _near() >= 0 else ""))
	v._body_root.add_child(hook)
	hook.add_child(Build.sphere(0.115, red))
	hook.add_child(Build.cyl(0.058, 0.38, black, Vector3(0, -0.11, 0)))
	ring = Node3D.new()
	ring.name = "LetGoRing"
	v._body_root.add_child(ring)
	ring.position = RING
	var torus := TorusMesh.new()
	torus.inner_radius = 0.035
	torus.outer_radius = 0.055
	ring.add_child(Build.node(torus, red, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)))
	ring.add_child(Build.cyl(0.008, 0.5, black, Vector3(0, 0.30, 0), Vector3.ZERO, 6))


func _physics_process(dt: float) -> void:
	if van == null:
		var v := get_tree().get_first_node_in_group("camper") as Camper
		if v == null or v._body_root == null:
			return
		_fit(v)
	_cord(dt)
	if tied >= 0 and not _alive(tied):
		_end = poles[tied].global_position
		tied = -1
	if tied >= 0:
		_hold(balls[tied], dt)
	for k in balls.size():
		_pole(k)
	_line()
	_bowl()


## The ring in the cab: whoever sits there, looks at it and presses.
func _cord(dt: float) -> void:
	_pull = move_toward(_pull, 0.0, dt * 0.5)
	ring.position = RING + Vector3.DOWN * _pull
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		if p.seat == null or p.vehicle != van or tied < 0:
			continue
		var view := p.seat.global_transform * VanMirrors.seat_view(p, p._seat_yaw, p.pitch)
		if (-view.basis.z).angle_to(ring.global_position - view.origin) > AIM:
			continue
		var text := "[%s]  Let it go" % p.dev.glyph("interact")
		if p.prompt_text != text:
			p.prompt_text = text
			p.prompt_changed.emit(text)
		if p.dev.just_pressed("interact"):
			_pull = 0.12
			loose()


## Never further off than the rope is long: only the ball is changed, never the van.
func _hold(b: GiantSnowball, dt: float) -> void:
	b.still_t = 0.0                           # a ball on a rope does not slump
	var d := b.global_position - hook.global_position
	d.y = 0.0
	var over := d.length() - LENGTH - b.r
	if over > 4.0:
		loose()                               # the van was set back somewhere, or is much too fast for it
		return
	if over <= 0.0:
		return
	var out := d.normalized()
	var v := van.linear_velocity * Vector3(1, 0, 1)
	var flat := Vector3(b.vel.x, 0, b.vel.z)
	flat -= out * maxf(0.0, (flat - v).dot(out) + minf(over * 6.0, 5.0))
	b.vel = flat + Vector3.UP * b.vel.y


## The pole goes through the ball's middle, across the way it rolls.
func _pole(k: int) -> void:
	var pole := poles[k]
	if not _alive(k):
		if not pole.has_meta("lies"):         # it drops where the ball burst
			pole.set_meta("lies", true)
			var g := pole.global_position
			pole.create_tween().tween_property(pole, "global_position:y", Landscape.ground(g.x, g.z) + 0.06, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		return
	var b := balls[k]
	pole.global_position = b.global_position
	var along := Vector3(b.vel.x, 0, b.vel.z)
	if tied == k:
		along = hook.global_position - b.global_position
		along.y = 0.0
	if along.length() > 0.5:
		pole.global_rotation.y = lerp_angle(pole.global_rotation.y, atan2(-along.x, -along.z), 0.15)


func _line() -> void:
	var a := hook.global_position
	var n := rope.size()
	var pts := PackedVector3Array()
	if tied >= 0:
		# one rope to a knot before the ball, from there one end to each end of the pole
		var b := balls[tied]
		var pole := poles[tied]
		var to := (a - b.global_position).normalized()
		var knot := b.global_position + to * (b.r + 1.3)
		var slack := maxf(0.0, LENGTH - 1.3 - a.distance_to(knot)) * 0.45
		for i in 11:
			var f := i / 10.0
			var q := a.lerp(knot, f) + Vector3.DOWN * slack * sin(f * PI)
			q.y = maxf(q.y, Landscape.ground(q.x, q.z) + 0.04)
			pts.append(q)
		for i in n:
			if i < 10:
				_piece(i, pts[i], pts[i + 1])
			else:
				var side := pole.global_basis.x * (POLE * 0.5 - 0.22) * (1.0 if i % 2 == 0 else -1.0)
				var s := (i - 10) / 2
				_piece(i, knot.lerp(pole.global_position + side, s / 4.0), knot.lerp(pole.global_position + side, (s + 1) / 4.0))
		return
	# it trails behind the van
	var d := _end - a
	d.y = 0.0
	if d.length() > LENGTH:
		_end = a + d.normalized() * LENGTH
	_end.y = Landscape.ground(_end.x, _end.z) + 0.04
	var last := a
	for i in n:
		var f := float(i + 1) / n
		var q := a.lerp(_end, f)
		q.y = maxf(lerpf(a.y, _end.y, minf(1.0, f * 3.0)), Landscape.ground(q.x, q.z) + 0.04)
		_piece(i, last, q)
		last = q


func _piece(i: int, a: Vector3, b: Vector3) -> void:
	var d := b - a
	if d.length() > 0.001:
		rope[i].global_transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())).scaled_local(Vector3(1, d.length(), 1)), (a + b) / 2)


func _bowl() -> void:
	for m: Node3D in pins.duplicate():
		var at := m.global_position
		var by := Vector3.ZERO
		for k in balls.size():
			if _alive(k) and balls[k].vel.length() > 1.0 and Vector2(at.x - balls[k].global_position.x, at.z - balls[k].global_position.z).length() < balls[k].r + 0.5:
				by = balls[k].vel
		var l := van.to_local(at)
		if absf(l.x) < 1.55 and absf(l.z) < 3.6:
			by = van.linear_velocity
		if by.length() < 0.5:
			continue
		pins.erase(m)
		down += 1
		_over(m, by)
	if not _told and down > 0 and balls.all(func(b: Variant) -> bool: return not is_instance_valid(b) or b.burst or b.vel.length() < 1.0):
		_told = true
		for p: PlayerRig in get_tree().get_nodes_in_group("player"):
			p.think("Strike!" if pins.is_empty() else ("One's still looking at us." if pins.size() == 1 else "%d down." % down), 3.0)


## Thrown on its back, hat first; what lies there stays.
func _over(m: Node3D, by: Vector3) -> void:
	var d := Vector3(by.x, 0, by.z).normalized()
	SnowballBrow.puff(m.global_position + Vector3.UP, 1.2)
	Sfx.play3d("splat", m.global_position, 2.0, 0.15, 0.8)
	var axis := Vector3.UP.cross(d).normalized()
	var from := m.global_transform
	var far := clampf(by.length() * 0.35, 0.8, 4.0)
	var fall := func(f: float) -> void:
		var at := from.origin + d * far * f + Vector3.UP * (1.6 * f * (1.0 - f) * far * 0.6 + 0.42 * f)
		m.global_transform = Transform3D(Basis(axis, f * PI * 0.5) * from.basis, at)
	m.create_tween().tween_method(fall, 0.0, 1.0, 0.6)
