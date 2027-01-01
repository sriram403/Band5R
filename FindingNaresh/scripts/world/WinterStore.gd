class_name WinterStore
extends Node3D
## The winter things in P2's shed (the user, 2027-01-01: "put the tire inside the shed itself"): skis and the winter wheel
## with its red rim, leaning on the right-hand wall, seen from the doors. There is no other good wheel on the mountain.
## Whoever takes the wheel gets an answer: the skis that leaned beside it clatter over and the roof lets go of its snow,
## which comes down before the doors. Later the van drives on with one red wheel (TyreChange.red_on).
## Its frame: the wall behind it is -Z, +Z looks into the shed.

const WHEEL_AT := Vector3(0.95, 0.48, 0.33)
const ROOF_Y := 3.50

var wheel: SpareWheel
var _skis: Node3D
var _snow: Node3D
var _fell := false


## `shed`: the middle of the shed's floor in the house's frame.
static func build(house: Node3D, shed: Vector3) -> WinterStore:
	var s := WinterStore.new()
	s.name = "WinterStore"
	s.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), shed + Vector3(2.36, 0.025, 0.05))
	house.add_child(s)
	s._make()
	return s


## A new game's wheel, leaning on the wall; a save has its own.
static func lay_wheel(world: Node3D) -> void:
	var s := world.find_child("WinterStore", true, false) as WinterStore
	if s == null:
		return
	var w := SpareWheel.called(SpareWheel.new(), "", true)
	w.item_name = "winter wheel"
	world.add_child(w)
	w.freeze = true
	w.global_transform = s.global_transform * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-12.0)), WHEEL_AT)
	w._last_safe = w.global_transform
	w.reset_physics_interpolation()
	s.wheel = w


func _make() -> void:
	var white := ToonMat.make(Color(0.92, 0.93, 0.95), 0.006)
	_skis = Node3D.new()
	_skis.name = "Skis"
	_skis.position = Vector3(1.55, 0, 0.34)
	_skis.rotation_degrees = Vector3(-8, 0, 7)
	add_child(_skis)
	for s: float in [-0.06, 0.07]:
		_skis.add_child(Build.box(Vector3(0.085, 1.75, 0.02), white, Vector3(s, 0.88, 0.02 * signf(s)), Vector3(0, 0, s * 20.0), "Ski"))
		_skis.add_child(Build.box(Vector3(0.085, 0.16, 0.02), white, Vector3(s - 0.02, 1.80, 0.06), Vector3(32, 0, 0), "Tip"))
	# the snow on the shed's roof, its front part loose
	add_child(Build.box(Vector3(4.0, 0.28, 5.3), white, _in_shed(Vector3(0, ROOF_Y, -1.05)), Vector3.ZERO, "RoofSnowBack"))
	_snow = Build.box(Vector3(2.0, 0.30, 5.2), white, _in_shed(Vector3(0, ROOF_Y, 2.15)), Vector3.ZERO, "RoofSnow")
	add_child(_snow)


## A point of the shed (its floor's middle, doors at +Z) in this frame.
func _in_shed(p: Vector3) -> Vector3:
	return Basis(Vector3.UP, PI * 0.5) * (p - Vector3(2.36, 0.025, 0.05))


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
	# the knock goes up into the roof: its snow slides off over the doors
	var to := _in_shed(Vector3(0, 0.02, 4.3))
	t.tween_property(_snow, "position", _in_shed(Vector3(0, ROOF_Y - 0.1, 3.9)), 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_property(_snow, "position", to, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(_snow, "scale", Vector3(0.8, 0.8, 0.9), 0.5)
	t.tween_callback(func(): Sfx.play3d("hit_soft", _snow.global_position, 4.0, 0.1, 0.7))
	if is_instance_valid(wheel):
		for h in wheel.holders:
			if h is PlayerRig:
				h.think("Oops. Well, it's a wheel.", 3.0)
