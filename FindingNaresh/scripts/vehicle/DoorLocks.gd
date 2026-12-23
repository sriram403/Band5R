class_name DoorLocks
extends Node

## The two cab doors' locks, worked from the phone's Van page (List 4, 28).
## Optional and harmless: only getting in from outside asks for an unlock, and
## anyone at the door can do that (both have the phone); getting out never does.

const BLINK_S := 0.16

var locked := {"driver": false, "passenger": false}
var van: Camper
var blinks := 0                    ## lamp blinks shown so far (the test counts them)
var _left := 0
var _t := 0.0


func set_lock(role: String, on: bool) -> void:
	if not locked.has(role) or locked[role] == on:
		return
	locked[role] = on
	var side := -1.0 if role == "driver" else 1.0
	Sfx.play3d("metalLatch" if on else "metalClick", van.global_transform * Vector3(side * 1.2, 1.4, -1.8), 2.0)
	# locked: one long wink of the lamps; unlocked: two, like a real car
	_left = 2 if on else 4
	_t = 0.0


## Someone outside pulls the handle: false = it was locked, and their phone has
## just unlocked it (the next press opens it).
func opens_for(role: String) -> bool:
	if not locked[role]:
		return true
	Sfx.play3d("doorClose", van.global_transform * Vector3(-1.2 if role == "driver" else 1.2, 1.4, -1.8), -6.0)
	set_lock(role, false)
	return false


func prompt(role: String, open_text: String) -> String:
	return "Locked: unlock it with your phone" if locked[role] else open_text


func to_dict() -> Dictionary:
	return locked.duplicate()


func restore(d: Dictionary) -> void:
	for role in locked:
		locked[role] = bool(d.get(role, false))
	_left = 0


func _process(delta: float) -> void:
	if _left <= 0:
		return
	_t -= delta
	if _t > 0.0:
		return
	_left -= 1
	_t = BLINK_S
	if _left % 2 == 1 and van.battery > 0.02:
		blinks += 1
		for m in van._lamp_faces:
			m.material_override = van._lamp_mat(not van.headlights_on)
		for m in van._tail_faces:
			m.material_override = van._tail_mat(0 if van.headlights_on else 1)
	else:
		# the van paints its own lamps again on its next update
		van._lamp_state = -1
		van._tail_state = -1
