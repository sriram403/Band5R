class_name DoorLocks
extends Node

## The two cab doors' locks, worked from the phone's Van page (List 4, 28; a prank since List 10, the user 2026-12-24).
## A locked door is locked both ways: nobody gets in, and whoever sits there does not get out. Locking is silent and
## shows only on the phone; the handle rattles for anyone who pulls it. Ways out: the Van page on either phone, the
## other seat's door, or five hard pulls from inside. Being knocked out, taken, loaded etc. never asks the lock.

const BLINK_S := 0.16
const PULLS := 5                   ## pulls from inside that pop the button up...
const PULL_S := 5.0                ## ...within this many seconds

var locked := {"driver": false, "passenger": false}
var tried := {"driver": false, "passenger": false}      ## somebody has felt that it is locked: the prompt says so from then on
var van: Camper
var blinks := 0                    ## lamp blinks shown so far (the test counts them)
var rattles := 0                   ## handle pulls on a locked door so far (the test counts them)
var _left := 0
var _t := 0.0
var _pulls := {"driver": [], "passenger": []}           ## when it was pulled from inside, ms of game time


func set_lock(role: String, on: bool) -> void:
	if not locked.has(role) or locked[role] == on:
		return
	locked[role] = on
	tried[role] = false
	_pulls[role].clear()
	if on:
		return                     # no click, no wink: the other one must not notice
	Sfx.play3d("metalClick", _at(role), 2.0)
	_left = 4                      # two winks of the lamps, like a real car
	_t = 0.0


func _at(role: String) -> Vector3:
	return van.global_transform * Vector3(-1.2 if role == "driver" else 1.2, 1.4, -1.8)


## `p` pulls the handle, from outside or from the seat: true = the door opens.
func pull(p: PlayerRig, role: String) -> bool:
	if not locked.get(role, false):
		return true
	if p.vehicle == van:
		var now := Engine.get_physics_frames() / float(Engine.physics_ticks_per_second)
		var hits: Array = _pulls[role]
		hits.append(now)
		while now - float(hits[0]) > PULL_S:
			hits.pop_front()
		if hits.size() >= PULLS:
			set_lock(role, false)
			_tell(p, "The button popped up... maybe it opens now.")
			return false           # the next pull opens it
	rattle(role)
	_tell(p, "It's locked... maybe I can unlock it on my phone.", p.dev.glyph("phone") if p.dev != null else "", func() -> bool: return locked[role])
	return false


## A thought, unless they are looking at the handle: the line there says it, and the two would lie on each other.
func _tell(p: PlayerRig, text: String, key := "", while_true := Callable()) -> void:
	if p.prompt_text == "":
		p.think(text, 2.0, key, while_true)


func rattle(role: String) -> void:
	tried[role] = true
	rattles += 1
	Sfx.play3d("metalLatch", _at(role), -2.0, 0.05, 0.6)
	await get_tree().create_timer(0.11, false).timeout
	Sfx.play3d("metalLatch", _at(role), -5.0, 0.05, 0.5)


func prompt(role: String, open_text: String) -> String:
	return "It's locked (the Van page on your phone)" if locked[role] and tried[role] else open_text


func to_dict() -> Dictionary:
	return locked.duplicate()


func restore(d: Dictionary) -> void:
	for role in locked:
		locked[role] = bool(d.get(role, false))
		tried[role] = false
		_pulls[role].clear()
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
