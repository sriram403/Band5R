class_name ScriptInput
extends InputDevice

## Online co-op test (`--nettest`): controls driven by the test script (scripts/net/NetScript.gd) instead of a
## keyboard, so both games play themselves. Set the fields; poll() turns `hold` into held / just_pressed.

var s_move := Vector2.ZERO
var s_throttle := 0.0
var s_brake := 0.0
var s_steer := 0.0
var s_clutch := -1.0                 ## a wheel's clutch pedal, -1 = none
var s_gate := WheelInput.NO_GATE     ## its gear lever
var s_look := Vector2.ZERO           ## radians to turn per second (x yaw, y pitch; positive = right / down)
var hold := {}                       ## action -> true while held
var _taps := {}


func _init() -> void:
	kind = Kind.PAD
	pad = -98


func label() -> String:
	return "Test script"


func tap(action: String) -> void:
	_taps[action] = true


func poll() -> void:
	_prev = _held.duplicate()
	_held.clear()
	for a in hold:
		if hold[a]:
			_held[a] = true
	for a in _taps:
		_held[a] = true
	_taps.clear()


func held(action: String) -> bool:
	return _held.get(action, false)


func just_pressed(action: String) -> bool:
	return _held.get(action, false) and not _prev.get(action, false)


func rim_held(_action: String) -> bool:
	return false


func rim_pressed(_action: String) -> bool:
	return false


func move() -> Vector2:
	return s_move


func look(delta: float) -> Vector2:
	return s_look * delta


func cursor_delta(_delta: float) -> Vector2:
	return Vector2.ZERO


func throttle() -> float:
	return s_throttle


func brake() -> float:
	return s_brake


func steer() -> float:
	return s_steer


func clutch() -> float:
	return s_clutch


func gate() -> int:
	return s_gate


func release() -> void:
	s_move = Vector2.ZERO
	s_throttle = 0.0
	s_brake = 0.0
	s_steer = 0.0
	s_clutch = -1.0
	s_gate = WheelInput.NO_GATE
	s_look = Vector2.ZERO
	hold.clear()
