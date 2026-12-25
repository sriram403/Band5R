class_name SidePick
extends RefCounted

## Who plays which half with what (the user, 2026-12-25: "like how it takes two does it"). The left half is always
## player 1 and the right half player 2: taking a side is taking that player. Everybody presses left or right on their
## OWN device, then says ready on it. Only the choosing is here: Boot feeds it and hands the devices out, MenuScreen draws it.

const KEYS := -1                   ## the keyboard and mouse; a gamepad is its joypad number
const NONE := -2
const TURNED := 0.35               ## a wheel turned this far takes a side
const STRAIGHT := 0.15             ## and must come back to here before it can take the other

var there: Array[int] = []         ## the devices there are
var side := {}                     ## device -> 0 left, 1 right; not in it = nobody took it yet
var ready := {}                    ## device -> true
var before := {}                   ## device -> the side it had until now
var wheel_side := -1               ## the racing wheel: 0, 1, or -1 nobody's
var wheel_with := NONE             ## whose it is: it moves along with them
var taken := false                 ## the last press went for a half that somebody has
var _wheel_centred := false
var _stick_centred := {}


func _init(pads: Array[int], last: Dictionary, wheel_at: int) -> void:
	before = last
	wheel_side = wheel_at
	devices(pads)
	for d in there:
		if before.get(d, -1) == wheel_at and wheel_at >= 0:
			wheel_with = d


## A pad came or went.
func devices(pads: Array[int]) -> void:
	there.assign(pads)
	there.push_front(KEYS)
	for d: int in side.keys():
		if not d in there:
			side.erase(d)
			ready.erase(d)
	for d: int in _stick_centred.keys():
		if not d in there:
			_stick_centred.erase(d)
	if not wheel_with in there:
		wheel_with = NONE


## The device on this side, or NONE.
func on(s: int) -> int:
	for d: int in side:
		if side[d] == s:
			return d
	return NONE


func is_ready(s: int) -> bool:
	return ready.has(on(s))


## One press to the left (-1) or right (+1): from the middle to a side, from a side back to the middle.
func move(d: int, dir: int) -> void:
	taken = false
	if not d in there:
		return
	if side.has(d):
		if dir != (1 if side[d] == 0 else -1):
			return
		side.erase(d)
		ready.erase(d)
	else:
		_land(d, 0 if dir < 0 else 1)


## Straight to a side (the mouse points at it).
func take(d: int, s: int) -> void:
	taken = false
	if d in there and side.get(d, -1) != s:
		_land(d, s)


func _land(d: int, s: int) -> void:
	if on(s) != NONE:
		taken = true
		return
	side[d] = s
	ready.erase(d)
	if wheel_with == d:
		wheel_side = s
	elif wheel_with == NONE and wheel_side == s:
		wheel_with = d


## Where Enter / A puts a device nobody moved: the side it had, else the free one. -1 = both are taken.
func usual(d: int) -> int:
	var s: int = before.get(d, -1)
	if s >= 0 and on(s) == NONE:
		return s
	for k in 2:
		if on(k) == NONE:
			return k
	return -1


## Ready. True when the game can go on: both are, or one is alone (nobody else could come, or they said it twice).
func confirm(d: int) -> bool:
	taken = false
	if not d in there:
		return false
	if not side.has(d):
		var s := usual(d)
		if s < 0:
			return false
		_land(d, s)
	var again := ready.has(d)
	ready[d] = true
	if on(0) != NONE and on(1) != NONE:
		return is_ready(0) and is_ready(1)
	return again or there.size() == 1


## Not ready after all. False when there was nothing to take back.
func undo(d: int) -> bool:
	taken = false
	return ready.erase(d)


## The stick of a pad, as a press: -1, 0 or +1. Pushed since before the page opened, it counts only after it was let go.
func stick(d: int, x: float) -> int:
	if absf(x) < 0.3:
		_stick_centred[d] = true
	elif absf(x) > 0.6 and _stick_centred.get(d, true):
		_stick_centred[d] = false
		return -1 if x < 0.0 else 1
	return 0


## The wheel stands at `x` (-1..1). True if that took a side.
func wheel_turned(x: float) -> bool:
	if absf(x) < STRAIGHT:
		_wheel_centred = true
	elif absf(x) > TURNED and _wheel_centred:
		_wheel_centred = false
		_give_wheel(0 if x < 0.0 else 1)
		return true
	return false


## One of its buttons: the left, then the right, then nobody.
func wheel_button() -> void:
	_give_wheel(wheel_side + 1 if wheel_side < 1 else -1)


func _give_wheel(s: int) -> void:
	taken = false
	wheel_side = s
	wheel_with = on(s) if s >= 0 else NONE


## Whose the wheel is in the end. The keyboard, left in the middle, gets the half that nobody took, and its wheel with it.
func wheel_ends_at() -> int:
	if wheel_with == KEYS and not side.has(KEYS) and side.size() == 1:
		return 1 if on(0) != NONE else 0
	return wheel_side
