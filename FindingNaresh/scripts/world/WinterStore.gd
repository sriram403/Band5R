class_name WinterStore
extends Node3D
## The lean-to at the corner of P2's shed, open to the yard (the user, 2027-01-01: no spare on the van, a whole wheel
## up on the mountain): logs, skis, a snow pusher and the winter wheel with its red rim, seen from the drive.
## Whoever takes the wheel gets an answer: the skis that leaned on it clatter over and the roof lets go of its snow.
## Later the van drives on with one red wheel (TyreChange.red_on). Origin: on the ground at its open front, +Z out of it.
## Needs 2.6 x 2.4 m, level to half a metre.

const WIDE := 2.5
const DEEP := 2.3
const WHEEL_AT := Vector3(0.95, 0.455, -DEEP + 0.34)

var wheel: SpareWheel
var _skis: Node3D
var _snow: Node3D
var _fell := false
var _floor := 0.0


static func build(parent: Node3D, at: Transform3D) -> WinterStore:
	var s := WinterStore.new()
	s.name = "WinterStore"
	s.transform = at
	# the parent (P2's house) stands in the world's own frame; the ground there, in its frame
	var w := parent.transform * at.origin
	s.position.y = Landscape.ground(w.x, w.z) - parent.position.y
	parent.add_child(s)
	s._make(parent.transform * s.transform)
	return s


## A new game's wheel, leaning on the back wall; a save has its own.
static func lay_wheel(world: Node3D) -> void:
	var s := world.find_child("WinterStore", true, false) as WinterStore
	if s == null:
		return
	var w := SpareWheel.called(SpareWheel.new(), "", true)
	w.item_name = "winter wheel"
	world.add_child(w)
	w.freeze = true
	w.global_transform = s.global_transform * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-12.0)), WHEEL_AT + Vector3.UP * s._floor)
	w._last_safe = w.global_transform
	w.reset_physics_interpolation()
	s.wheel = w


func _make(at: Transform3D) -> void:
	var wood := ToonMat.make(Color(0.34, 0.34, 0.37), 0.006)
	var pale := ToonMat.make(Color(0.74, 0.75, 0.77), 0.006)
	var white := ToonMat.make(Color(0.92, 0.93, 0.95), 0.006)
	var dark := ToonMat.make(Color(0.12, 0.12, 0.13), 0.006)
	for c: Vector2 in [Vector2(0.2, -DEEP), Vector2(WIDE, -DEEP), Vector2(WIDE, 0), Vector2(0.2, 0)]:
		var p := at * Vector3(c.x, 0, c.y)
		_floor = maxf(_floor, Landscape.ground(p.x, p.z) - at.origin.y)
	_floor += 0.02
	var fixed := Node3D.new()
	fixed.name = "Fixed"
	add_child(fixed)
	fixed.add_child(Build.solid_box(Vector3(WIDE, 0.8, DEEP), pale, Vector3(WIDE * 0.5, _floor - 0.4, -DEEP * 0.5), Vector3.ZERO, "Floor"))
	fixed.add_child(Build.solid_box(Vector3(WIDE, 2.3, 0.08), wood, Vector3(WIDE * 0.5, _floor + 1.15, -DEEP), Vector3.ZERO, "Back"))
	for at_post: Vector2 in [Vector2(WIDE - 0.06, -0.08), Vector2(WIDE - 0.06, -DEEP + 0.06), Vector2(0.06, -0.08)]:
		fixed.add_child(Build.solid_box(Vector3(0.12, 2.3, 0.12), wood, Vector3(at_post.x, _floor + 1.15, at_post.y), Vector3.ZERO, "Post"))
	fixed.add_child(Build.solid_box(Vector3(WIDE + 0.35, 0.07, DEEP + 0.5), wood, Vector3(WIDE * 0.5 + 0.1, _floor + 2.42, -DEEP * 0.5), Vector3(0, 0, -7), "Roof"))
	# logs along the right side, as they were thrown down
	var rng := RandomNumberGenerator.new()
	rng.seed = 27
	for k in 11:
		var row := 0 if k < 5 else (1 if k < 9 else 2)
		var first: int = [0, 5, 9][row]
		fixed.add_child(Build.cyl(0.10, 0.55, pale if k % 3 == 0 else wood, Vector3(WIDE - 0.42 + rng.randf_range(-0.05, 0.05), _floor + 0.10 + row * 0.17,
			-0.42 - (k - first) * 0.24 - row * 0.12), Vector3(0, rng.randf_range(-9, 9), 90), 9, "Log"))
	# a snow pusher
	fixed.add_child(Build.box(Vector3(0.50, 0.42, 0.04), dark, Vector3(0.30, _floor + 0.21, -DEEP + 0.28), Vector3(-10, 0, 0), "Blade"))
	fixed.add_child(Build.cyl(0.018, 1.30, pale, Vector3(0.30, _floor + 0.98, -DEEP + 0.15), Vector3(-7, 0, 0), 8, "Shaft"))
	Build.join(fixed)
	_skis = Node3D.new()
	_skis.name = "Skis"
	_skis.position = Vector3(1.50, _floor, -DEEP + 0.34)
	_skis.rotation_degrees = Vector3(-8, 0, 7)
	add_child(_skis)
	for s: float in [-0.06, 0.07]:
		_skis.add_child(Build.box(Vector3(0.085, 1.75, 0.02), white, Vector3(s, 0.88, 0.02 * signf(s)), Vector3(0, 0, s * 20.0), "Ski"))
		_skis.add_child(Build.box(Vector3(0.085, 0.16, 0.02), white, Vector3(s - 0.02, 1.80, 0.06), Vector3(32, 0, 0), "Tip"))
	_snow = Build.box(Vector3(WIDE + 0.2, 0.20, DEEP + 0.3), white, Vector3(WIDE * 0.5 + 0.1, _floor + 2.56, -DEEP * 0.5), Vector3(0, 0, -7), "RoofSnow")
	add_child(_snow)


func _physics_process(_d: float) -> void:
	if _fell or wheel == null:
		return
	if is_instance_valid(wheel) and wheel.holders.is_empty():
		return
	_fell = true
	set_physics_process(false)
	_let_go()


func _let_go() -> void:
	Sfx.play3d("hit_wood", _skis.global_position, -2.0)
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(_skis, "rotation_degrees", Vector3(-4, 0, 79), 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(func(): Sfx.play3d("hit_wood_heavy", _skis.global_position, 0.0))
	t.tween_interval(0.5)
	# the knock goes up into the roof: the snow comes down beside it
	var away := to_global(Vector3(WIDE + 0.95, 0, -DEEP * 0.5))
	var to := Vector3(WIDE + 0.95, Landscape.ground(away.x, away.z) - global_position.y + 0.12, -DEEP * 0.5)
	t.tween_property(_snow, "position", _snow.position + Vector3(1.3, -0.2, 0), 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_property(_snow, "position", to, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(_snow, "scale", Vector3(0.55, 2.0, 0.9), 0.5)
	t.tween_callback(func(): Sfx.play3d("hit_soft", _snow.global_position, 4.0, 0.1, 0.7))
	if is_instance_valid(wheel):
		for h in wheel.holders:
			if h is PlayerRig:
				h.think("Oops. Well, it's a wheel.", 3.0)
