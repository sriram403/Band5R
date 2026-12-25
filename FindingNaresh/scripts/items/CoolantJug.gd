class_name CoolantJug
extends Carryable

## A 5 L jug of coolant mix from the water works. Poured into the van's
## radiator it tops the system up and seals the split hose for the trip.

const CAPACITY := 5.0
const SLOT_LOW := 0.025          ## the level slot, bottom and height
const SLOT_H := 0.19
var litres := CAPACITY
var _levels: Array[MeshInstance3D] = []


func _ready() -> void:
	item_name = "coolant jug"
	kind = "coolant"
	_update_mass()
	_build()
	super._ready()


## How much it holds (the leaky oil can holds less).
func capacity() -> float:
	return CAPACITY


func label() -> String:
	if litres <= 0.05:
		return "coolant jug (empty)"
	return "coolant jug (%d L)" % int(ceil(litres))


## The jug weighs what is in it (SaveGame calls this after restoring litres).
func _update_mass() -> void:
	mass = 1.0 + litres
	_show_level()


## With a jug in the hands the zones that only want tape do not catch the eye: a smashed lamp or a hanging bumper hid
## the radiator behind it, and the key put the jug down.
func grab(p) -> void:
	super.grab(p)
	_see_past_damage(p, true)


func release(p) -> void:
	super.release(p)
	_see_past_damage(p, false)


func _see_past_damage(p, on: bool) -> void:
	if not p is PlayerRig or not is_inside_tree():
		return
	for van in get_tree().get_nodes_in_group("camper"):
		var d := (van as Node).get_node_or_null("VanDamage")
		if d == null:
			continue
		for a: Area3D in d.call("zones"):
			if on:
				(p as PlayerRig).ray.add_exception(a)
			else:
				(p as PlayerRig).ray.remove_exception(a)


func pour(amount: float) -> float:
	var out := minf(amount, litres)
	litres -= out
	_update_mass()
	_refresh_prompt()
	return out


## A 5 L plastic jug: shoulders, a loop handle over the top, a screw cap, a
## drop on both faces, and a slot down the side that shows what is left.
func _build() -> void:
	var white := ToonMat.make(Color(0.90, 0.91, 0.92), 0.010)
	var dark := ToonMat.make(Color(0.14, 0.14, 0.16), 0.0)
	var slot := ToonMat.make(Color(0.66, 0.68, 0.70), 0.0)
	add_child(Build.box(Vector3(0.21, 0.24, 0.14), white, Vector3(0, 0.12, 0), Vector3.ZERO, "Body"))
	add_child(Build.box(Vector3(0.17, 0.03, 0.115), white, Vector3(0.012, 0.252, 0), Vector3.ZERO, "Shoulder"))
	# neck and cap at one end, the handle from there to the other
	add_child(Build.cyl(0.026, 0.05, white, Vector3(0.062, 0.285, 0), Vector3.ZERO, 14, "Neck"))
	add_child(Build.cyl(0.032, 0.032, dark, Vector3(0.062, 0.318, 0), Vector3.ZERO, 14, "Cap"))
	add_child(Build.box(Vector3(0.115, 0.024, 0.030), white, Vector3(-0.030, 0.318, 0), Vector3.ZERO, "Handle"))
	add_child(Build.box(Vector3(0.024, 0.075, 0.030), white, Vector3(-0.078, 0.290, 0), Vector3.ZERO, "HandlePost"))
	for s in [-1.0, 1.0]:
		add_child(Build.cyl(0.032, 0.004, dark, Vector3(-0.030, 0.105, 0.0705 * s), Vector3(90, 0, 0), 18, "Drop"))
		add_child(Build.box(Vector3(0.045, 0.045, 0.004), dark, Vector3(-0.030, 0.1275, 0.0705 * s), Vector3(0, 0, 45), "DropTip"))
		add_child(Build.box(Vector3(0.030, SLOT_H, 0.004), slot, Vector3(0.068, SLOT_LOW + SLOT_H * 0.5, 0.0705 * s), Vector3.ZERO, "Slot"))
		var lv := Build.box(Vector3(0.024, SLOT_H, 0.004), dark, Vector3(0.068, 0, 0.0720 * s), Vector3.ZERO, "Level")
		add_child(lv)
		_levels.append(lv)
	_show_level()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.21, 0.335, 0.14)
	cs.shape = sh
	cs.position = Vector3(0, 0.1675, 0)
	add_child(cs)


func _show_level() -> void:
	var k := clampf(litres / CAPACITY, 0.0, 1.0)
	for m in _levels:
		m.visible = k > 0.003
		m.scale.y = maxf(0.003, k)
		m.position.y = SLOT_LOW + SLOT_H * k * 0.5
