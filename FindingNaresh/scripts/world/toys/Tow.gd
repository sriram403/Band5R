extends Node3D

## A pull-only line. The van never receives impulses from the tub.
const HOOK := Vector3(0, 0.69, 3.48) # van body frame
const EYE := Vector3(0, 0.64, -1.06)
const LENGTH := 6.5
const REACH := LENGTH - EYE.z
const START := Vector3(0, 0, 8.1)

class SkiTub extends Bathtub:
	var lean := 0.0
	var jump_requested := false
	var toss_requested := false
	var riding_since := 0

	func _ready() -> void:
		super()
		freeze = true
		powder = 0.7
		collision_mask = 0
		remove_meta("held_action")
		remove_meta("held_prompt_fn")

	func _prompt(p: PlayerRig) -> String:
		if riders[0] != null:
			return ""
		return "Ride  (lean, %s hop, %s throw, %s let go)" % [p.dev.glyph("jump"), p.dev.glyph("throw"), p.dev.glyph("drop")]

	func _use(p: PlayerRig) -> void:
		if riders[0] == null and mount(p):
			riding_since = Engine.get_physics_frames()

	func ride_controls(p: PlayerRig) -> void:
		p.current_target = null
		if p.prompt_text != "":
			p.prompt_text = ""
			p.prompt_changed.emit("")
		lean = p.movement_input().x
		if Engine.get_physics_frames() <= riding_since + 2:
			return
		if p.dev.just_pressed("drop") or p.dev.just_pressed("enter") or p.dev.just_pressed("interact"):
			stand(p)
		else:
			jump_requested = p.dev.just_pressed("jump")
			toss_requested = p.dev.just_pressed("throw")

	func stand(p: PlayerRig) -> void:
		var side := global_basis.x * (-1.0 if lean < 0 else 1.0)
		super(p)
		var spot := global_position + side * 1.25
		spot.y = Landscape.ground(spot.x, spot.z) + 0.12
		p.global_position = spot
		p.velocity = Vector3.ZERO
		p.cam_roll = 0
		lean = 0
		jump_requested = false
		toss_requested = false

	func _physics_process(dt: float) -> void:
		_t += dt
		for p: PlayerRig in _clear.keys():
			if p.global_position.distance_to(global_position) > 1.6:
				remove_collision_exception_with(p)
				_clear.erase(p)
		if riders[0] != null:
			riders[0].global_transform = _seat[0].global_transform.orthonormalized()
		_heel[0] = Vector2(maxf(-lean, 0), maxf(lean, 0))

var tub := SkiTub.new()
var van: Camper
var eyes: Array[Area3D] = []
var tied := [false, false]
var rope: Array[MeshInstance3D] = []
var men: Array[Node3D] = []
var heaps: Array[Node3D] = []
var snow := ToonMat.make(Color(0.98, 0.98, 0.98))
var black := ToonMat.make(Color(0.08, 0.08, 0.08))
var red := ToonMat.make(Color(0.85, 0.04, 0.04))
var drift := Vector3.ZERO
var lift := 0.0
var rise := 0.0
var roll := 0.0
var strain := 0.0
var spray := 0.0
var coating := 0
var hits := 0
var bursts := 0
var hops := 0
var ball: MeshInstance3D
var flight := 0.0
var launch := Vector3.ZERO
var target := Vector3.ZERO

static func gym_setup(b: LevelBuilder) -> void:
	var field := ToonMat.make(Color(0.79, 0.79, 0.79)).duplicate() as StandardMaterial3D
	field.cull_mode = BaseMaterial3D.CULL_DISABLED
	for tile: MeshInstance3D in b.world.get_node("Terrain/TerrainMesh").get_children():
		tile.material_override = field
	var here := Transform3D(Basis(), b.camper_spawn.origin * Vector3(1, 0, 1))
	build(b.world, here)
	b.player_spawns[0] = here * Transform3D(Basis(Vector3.UP, -0.83), Vector3(-1.2, 0.1, 4.55))
	b.player_spawns[1] = here * Transform3D(Basis(Vector3.UP, 1.95), Vector3(1.35, 0.1, 6.55))

static func build(parent: Node3D, at: Transform3D) -> void:
	var toy := new()
	toy.name = "Tow"
	toy.transform = at
	parent.add_child(toy)
	toy._field()

func _field() -> void:
	tub.position = START
	add_child(tub)
	# A sweeping right turn marked with two shallow tyre grooves.
	var last := Vector3.ZERO
	for i in range(1, 55):
		var angle := maxf(0, (i * 3.0 - 48) / 36)
		var point := Vector3(36 * (1 - cos(angle)), 0, -minf(i * 3, 48) - 36 * sin(angle))
		var yaw := atan2(last.x - point.x, last.z - point.z)
		for s: int in [-1, 1]:
			var pos := (point + last) / 2 + Basis(Vector3.UP, yaw).x * s * 0.88
			add_child(Build.box(Vector3(0.23, 0.018, 3.06), ToonMat.make(Color(0.61, 0.61, 0.61)), pos, Vector3(0, rad_to_deg(yaw), 0)))
		last = point
	for at: Vector3 in [Vector3(0, 0, -12), Vector3(-3, 0, -27), Vector3(3.5, 0, -42), Vector3(12, 0, -76), Vector3(63, 0, -72)]:
		var h := Build.sphere(1, snow, at, Vector3(1.55, 0.62, 2.15))
		add_child(h)
		heaps.append(h)
	for i in 10:
		var man := Node3D.new()
		man.position = Vector3(3.6, 0, -16 - 3.2 * i) if i < 9 else Vector3(0, 0, -33)
		add_child(man)
		men.append(man)
		for j in 3:
			man.add_child(Build.sphere(0.55 - 0.1 * j, snow, Vector3.UP * [0.42, 1.12, 1.73][j]))
			man.add_child(Build.sphere(0.056, black, Vector3(0, 0.74 + j * 0.23, 0.45)))
		for s: int in [-1, 1]:
			man.add_child(Build.sphere(0.055, black, Vector3(0.13 * s, 1.79, 0.31)))
			man.add_child(Build.cyl(0.04, 0.83, black, Vector3(s * 0.68, 1.26, 0), Vector3(0, 0, -s * 65)))
		man.add_child(Build.cyl(0.43, 0.065, black, Vector3.UP * 2.01))
		man.add_child(Build.cyl(0.26, 0.34, black, Vector3.UP * 2.18))
		man.rotation.y = 0.17 * sin(i * 2.2)
	for i in 18:
		var piece := Build.cyl(0.035, 1, black, Vector3.ZERO, Vector3.ZERO, 6)
		add_child(piece)
		rope.append(piece)
	ball = Build.sphere(0.14, snow)
	ball.visible = false
	add_child(ball)

func _eye(parent: Node3D, at: Vector3, k: int) -> void:
	var a := Build.interact_area(Vector3(0.64, 0.54, 0.49), at, "Tie rope", func(_p): _tie(k))
	a.set_meta("prompt_fn", func(_p): return "Untie rope" if tied[k] else "Tie rope")
	parent.add_child(a)
	eyes.append(a)
	a.add_child(Build.sphere(0.115, red))
	a.add_child(Build.cyl(0.058, 0.38, black, Vector3(0, -0.11, 0)))
	var knot := Build.sphere(0.155, black, Vector3(0, -0.04, 0), Vector3(1, 0.52, 1))
	knot.visible = false
	a.add_child(knot)

func _tie(k: int) -> void:
	if not tied[k] and eyes[0].global_position.distance_to(eyes[1].global_position) > LENGTH + 0.06:
		Sfx.play3d("creak", eyes[k].global_position)
		return
	tied[k] = not tied[k]
	eyes[k].get_child(-1).visible = tied[k]
	Sfx.play3d("pickup" if tied[k] else "creak", eyes[k].global_position)

func _line() -> void:
	var a := eyes[0].global_position
	var b := eyes[1].global_position
	if not tied[0] and not tied[1]:
		a = b - tub.global_basis.z * 3.5
	if not tied[0]:
		a = a.lerp(b, 0.08) if a.distance_to(b) < LENGTH else b + (a - b).normalized() * LENGTH
		a.y = global_position.y + 0.04
	if not tied[1]:
		b = b.lerp(a, 0.08) if a.distance_to(b) < LENGTH else a + (b - a).normalized() * LENGTH
		b.y = global_position.y + 0.04
	var slack := sqrt(maxf(0, LENGTH * LENGTH - a.distance_squared_to(b))) * 0.5
	var across := Vector3.UP.cross(b - a).normalized()
	var last := a
	for i in rope.size():
		var f := float(i + 1) / rope.size()
		var p := a.lerp(b, f) + (Vector3.DOWN + across * 0.55) * slack * sin(f * PI)
		p.y = maxf(p.y, global_position.y + 0.04)
		var d := p - last
		if d.length() > 0.001:
			rope[i].global_transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())).scaled_local(Vector3(1, d.length(), 1)), (p + last) / 2)
		last = p

func _physics_process(dt: float) -> void:
	if van == null:
		van = get_tree().get_first_node_in_group("camper") as Camper
		if van == null or van._body_root == null:
			return
		for n: String in ["TowHook", "TowHookArea"]:      # this map has its own hook and line
			van._body_root.get_node(n).queue_free()
		van._body_root.add_child(Build.box(Vector3(0.12, 0.12, 0.62), black, HOOK + Vector3(0, -0.2, -0.27)))
		_eye(van._body_root, HOOK, 0)
		_eye(tub, EYE, 1)
		tub.add_collision_exception_with(van)
	_move(dt)
	_line()
	_snow(dt)

func _move(dt: float) -> void:
	var hook := eyes[0].global_position
	hook.y = global_position.y
	var old := tub.global_position
	old.y = hook.y
	var linked: bool = tied[0] and tied[1]
	if linked and old.distance_to(hook) > REACH + 1.5:
		_tie(0) # recovery or teleport: never pull the rider across the map
		linked = false
	var v := van.linear_velocity * Vector3(1, 0, 1)
	var pace := smoothstep(1.2, 8, v.length())
	var side := tub.global_basis.x
	var lean := tub.lean if linked else 0.0
	drift = drift.move_toward(Vector3.ZERO, (1.5 + 0.055 * drift.length_squared()) * dt)
	drift += side * (lean * (10 + v.length() * 1.05) * pace - drift.dot(side) * 0.88) * dt
	var next := old + drift * dt
	var line := next - hook
	# Project onto the allowed disk. Remove only the outward relative speed.
	# No restitution, accumulated spring energy or force on the tow vehicle.
	if linked and line.length() > REACH:
		var out := line.normalized()
		next = hook + out * REACH
		drift -= out * maxf(0, (drift - v).dot(out))
	# Backing up and braking: slide along the bumper instead of going under it.
	var local := van.to_local(next)
	if absf(local.x) < 1.98 and absf(local.z) < 4.18:
		var normal := van.global_basis.z * signf(local.z)
		var depth := 4.18 - absf(local.z)
		if 1.98 - absf(local.x) < depth:
			normal = van.global_basis.x * signf(local.x)
			depth = 1.98 - absf(local.x)
		next += normal * depth
		next.y = hook.y
		drift += normal * maxf(0, (v - drift).dot(normal))
	drift = drift.limit_length(32)
	if linked and next.distance_to(hook) > 0.5:
		var dir := next - hook
		tub.rotation.y = rotate_toward(tub.rotation.y, atan2(dir.x, dir.z) - global_rotation.y, dt * 3.2)
	if tub.jump_requested and lift <= 0.001:
		rise = 4.9
		hops += 1
		tub._puff(old, 0.48)
	tub.jump_requested = false
	for h in heaps:
		var d := h.global_position - next
		if lift <= 0 and Vector2(d.x / 1.55, d.z / 2.15).length() < 1.0 and drift.length() > 2.0:
			rise = 4.0
			tub._puff(next, 0.8)
	rise -= 10.5 * dt
	if lift > 0 and lift + rise * dt <= 0:
		tub._puff(next, 0.9)
		Sfx.play3d("hit_metal", next, -8)
	lift = maxf(0, lift + rise * dt)
	if lift == 0:
		rise = 0
	tub.global_position = next + Vector3.UP * lift
	tub.grounded = lift == 0
	tub.linear_velocity = drift
	var swing := (next - hook).dot(v.normalized().cross(Vector3.UP))
	var hard := absf(swing) > 4.4 and lean * swing > 0 and pace > 0.8
	strain = move_toward(strain, 1.0 if hard else 0.0, dt * (2 if hard else 3))
	if strain >= 1 and tub.riders[0] != null:
		var p: PlayerRig = tub.riders[0]
		tub.stand(p)
		tub.spills += 1
		roll = -lean * 1.45
		p.knock(side * lean * 2.2 + Vector3.UP * 1.45)
		p.knocked_t = 2.0
		tub._puff(p.global_position, 1.8)
		strain = 0
	roll = move_toward(roll, -lean * (0.16 + strain * 0.46), dt * 2.8)
	tub.rotation.z = roll

func _snow(dt: float) -> void:
	for m in men:
		if not m.visible:
			continue
		var at := m.global_position
		var l := van.to_local(at)
		if (absf(l.x) < 1.55 and absf(l.z) < 3.44) or tub.global_position.distance_to(at + Vector3.UP * 0.38) < 1.13:
			m.hide()
			bursts += 1
			tub._puff(at + Vector3.UP, 2.2)
			var hat := Build.cyl(0.43, 0.07, black, m.position + Vector3(0.82, 0.08, -0.45))
			add_child(hat)
			hat.add_child(Build.cyl(0.26, 0.34, black, Vector3.UP * 0.17))
	if tub.toss_requested and not ball.visible and eyes[0].global_position.distance_to(eyes[1].global_position) < 8:
		flight = 0
		launch = tub.to_global(Vector3(0.31, 1.12, -0.66))
		target = Vector3(-0.54 if hits % 2 == 0 else 0.54, 1.96, 3.01)
		ball.visible = true
		Sfx.play3d("hit_soft", launch, -8)
	tub.toss_requested = false
	if ball.visible:
		flight = minf(1, flight + dt * 2.2)
		ball.global_position = launch.lerp(van._body_root.to_global(target), flight) + Vector3.UP * (3.4 * flight * (1 - flight))
		if flight >= 1:
			ball.hide()
			tub._puff(ball.global_position, 0.72)
			Sfx.play3d("hit_metal", ball.global_position)
			if hits < 2:
				_paint(target, 0.25)
			hits += 1
	if tied[0] and tied[1] and drift.length() > 3 and tub.grounded and coating < 54:
		spray += dt * drift.length()
		if spray > 1.5:
			spray -= 1.5
			var x := sin(coating * 2.4) * 0.86
			var y := 0.91 + 1.27 * coating / 54.0 + 0.13 * cos(coating * 4.1)
			_paint(Vector3(x, y, 3.015), 0.18 + 0.09 * absf(x))
			coating += 1

func _paint(at: Vector3, radius: float) -> void:
	var side := -1.0 if at.x < 0 else 1.0
	var door: Node3D = van.back_doors.side_of[side]
	var patch := Build.sphere(radius, snow, at - Vector3(1.03 * side, 0, 2.93), Vector3(1.24, 0.84, 0.23))
	door.add_child(patch)
