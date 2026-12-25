class_name WheelSetup
extends RefCounted
## Learns a racing wheel: the player turns, presses and shifts as asked, this watches what moves and fills a WheelInput.
## Nothing about the wheel is known beforehand. The menu page calls tick() every frame and shows title(), hint(), level().

const STEPS := [
	{"key": "left", "title": "Turn the wheel all the way left", "optional": false,
		"hint": "Take both feet off the pedals and start with the wheel in the middle. Then turn it left as far as it goes and hold it there."},
	{"key": "right", "title": "Now all the way right", "optional": false,
		"hint": "Turn it right as far as it goes and hold it there."},
	{"key": "gas", "title": "Press the gas pedal", "optional": false,
		"hint": "Push it all the way down, then let it go."},
	{"key": "brake", "title": "Press the brake pedal", "optional": false,
		"hint": "Push it all the way down, then let it go."},
	{"key": "clutch", "title": "Press the clutch pedal", "optional": true,
		"hint": "Push it all the way down, then let it go. No clutch pedal? Skip this."},
	{"key": "gear_1", "gear": 1, "title": "Put the gear stick in 1st", "optional": true,
		"hint": "Leave it in until the next one comes up. No gear stick? Skip this."},
	{"key": "gear_2", "gear": 2, "title": "Now 2nd gear", "optional": true, "hint": "Leave it in until the next one comes up."},
	{"key": "gear_3", "gear": 3, "title": "Now 3rd gear", "optional": true, "hint": "Leave it in until the next one comes up."},
	{"key": "gear_4", "gear": 4, "title": "Now 4th gear", "optional": true, "hint": "Leave it in until the next one comes up."},
	{"key": "gear_r", "gear": -1, "title": "Now reverse", "optional": true,
		"hint": "On some gear sticks you have to push down or pull up first."},
	{"key": "gear_up", "title": "Pick a button for gear up", "optional": true, "hint": "The right paddle behind the wheel is a good one."},
	{"key": "gear_down", "title": "Pick a button for gear down", "optional": true, "hint": "The left paddle behind the wheel is a good one."},
	{"key": "ignition", "title": "Pick a button to start the engine", "optional": true, "hint": "Press any button you like."},
	{"key": "handbrake", "title": "Pick a button for the handbrake", "optional": true, "hint": "Press any button you like."},
	{"key": "horn", "title": "Pick a button for the horn", "optional": true, "hint": "Press any button you like."},
	{"key": "headlights", "title": "Pick a button for the headlights", "optional": true, "hint": "Press any button you like."},
	{"key": "blink_l", "title": "Pick a button for the left blinker", "optional": true, "hint": "Press any button you like."},
	{"key": "blink_r", "title": "Pick a button for the right blinker", "optional": true, "hint": "Press any button you like."},
]

const AXES := 10
const BUTTONS := 128
const MOVE := 0.5          # this far from its rest = moved on purpose
const STILL := 0.04        # a still control wanders less than this in all (+-0.02: the noise is about 0.01)
const CREEP := 0.05        # a second
const HOLD := 1.2          # the wheel held at its end
const MIDDLE := 2.0        # a wheel that began turned aside must stand in the middle this long first: pedals rest at an end
const WAKE_TRUST := 2.5    # an axis mostly wakes at its rest, unless a foot was on it: a longer rest elsewhere wins
const STUCK_DOWN := 3.0    # "let it go" and it stays there this long: that was its rest, the foot had been on it before
const FEET_OFF := 2.0      # the check after the pedals
const FEET_WRONG := 5.0    # there: a pedal that stays "pressed" this long with the feet off was learned upside down
const LET_GO := 0.4        # a pedal back up and still
const GEAR_HOLD := 0.15    # a lever brushing past another slot does not count
const SHORT := 0.3         # a press that ends this far from the end of the axis was maybe only half a press


## One axis of one device.
class Axis extends RefCounted:
	var v := 0.0
	var awake := false       # has shown something else than exactly 0.0: before that its value means nothing
	var lo := 0.0            # the span it stays in while still, and for how long
	var hi := 0.0
	var still := 0.0
	var best := 0.0          # where it has been still the longest: its rest
	var best_t := -1.0
	# this step only
	var home := 0.0          # its rest, as known when the step began
	var entry := 0.0
	var armed := false       # has been near its rest: a pedal held down since before does not count
	var middle := false      # (wheel) has stood in the middle
	var pressed := false
	var far := 0.0           # the furthest this press went
	var down := 0.0          # how long it stood there in all
	var tries := 0           # presses that ended short
	var before := 0.0        # how far the short one went

	## A jump to where it stood all along, not a move.
	func wake(rest: float) -> void:
		awake = true
		best = rest
		best_t = WAKE_TRUST
		lo = rest
		hi = rest
		v = rest
		begin()

	func read(now: float, dt: float) -> void:
		if not awake:
			if now != 0.0:
				wake(now)
			return
		v = now
		if maxf(hi, v) - minf(lo, v) > STILL:
			lo = v
			hi = v
			still = 0.0
			return
		# the span closes slowly behind it, else the last bit of the way here would count as a wobble later
		lo = minf(lo + CREEP * dt, v)
		hi = maxf(hi - CREEP * dt, v)
		still += dt
		if still > best_t:
			best = mid()
			best_t = still

	func mid() -> float:
		return (lo + hi) * 0.5

	func begin() -> void:
		home = best
		entry = v
		far = v
		armed = absf(v - home) < 0.3
		middle = false
		pressed = false
		tries = 0


var wheel: WheelInput        # filled as it goes
var step := 0

var _axes := {}              # device id -> Array of Axis; every candidate until one is the wheel, then only that one
var _guids := {}             # device id -> guid, only for devices that were really connected (tests use one that never is)
var _lost: Array[String] = []    # guids of candidates that were unplugged
var _step_t := 0.0
var _steer := -1             # the wheel's axis and its left end, until the right end is known too
var _left := 0.0
var _doubt: Axis = null       # held at its plus end as "left": most wheels have right there, so it is asked once more
var _doubt_back := false      # and it has been back in the middle since
var _feet := false           # the pedals are learned: feet off, to see that none is upside down
var _feet_t := 0.0
var _wrong_t := 0.0
var _again := {}             # pedals turned round there: they must be pressed once more to be believed
var _blocked := {}           # buttons down since before this step: they must go up first
var _spent := {}             # buttons of the gear stick, also when its gears were skipped halfway
var _button := -1
var _button_t := 0.0
var _settle := 0.0           # just plugged in again: what is down now was down before


## Any of these devices: the one that is turned first is the wheel. Always learns into a new WheelInput.
func start(device_ids: Array[int]) -> void:
	wheel = WheelInput.new()
	step = 0
	_axes.clear()
	_guids.clear()
	_lost.clear()
	_spent.clear()
	_settle = 0.0
	_steer = -1
	_doubt = null
	_feet = false
	_again.clear()
	for id in device_ids:
		_add(id)
	_begin_step()


func tick(delta: float) -> void:
	if wheel == null or done():
		return
	var dt := minf(delta, 0.1)    # a hitch is not a second of holding still
	_plugs()
	if _axes.is_empty():
		return
	_step_t += dt
	_settle = maxf(_settle - dt, 0.0)
	for id: int in _axes:
		for i in AXES:
			_axes[id][i].read(Input.get_joy_axis(id, i as JoyAxis), dt)
	_widen()
	if _feet:
		_tick_feet(dt)
		return
	match _key():
		"left": _tick_left()
		"right": _tick_right()
		"gas", "brake", "clutch": _tick_pedal(dt)
		_: _tick_button(dt)


## Every joypad motion event while the setup is open. An axis stays silent until it is touched, then its rest and its new
## value come back to back: tick() sees only the second, the first event here tells the rest also when it is stomped on.
func feed(event: InputEvent) -> void:
	var m := event as InputEventJoypadMotion
	if m == null or wheel == null or done() or not _axes.has(m.device) or m.axis < 0 or m.axis >= AXES:
		return
	var a: Axis = _axes[m.device][m.axis]
	if not a.awake:
		a.wake(m.axis_value)


func skip() -> void:
	if not can_skip():
		return
	if STEPS[step].has("gear"):
		wheel.gate.clear()    # half a gear stick is none
		while step < STEPS.size() and STEPS[step].has("gear"):
			step += 1
		_begin_step()
	else:
		_next()


func done() -> bool:
	return step >= STEPS.size()


func can_skip() -> bool:
	return wheel != null and not done() and not _feet and bool(STEPS[step].optional)


func title() -> String:
	if done():
		return "The wheel is ready"
	if _feet:
		return "Take both feet off the pedals"
	if step == 0 and _doubt:
		return "Was that really left?"
	return String(STEPS[step].title)


func hint() -> String:
	if done():
		return ""
	if _axes.is_empty():
		return "The wheel is not plugged in. Plug it in to go on."
	if _feet:
		for k in ["gas", "brake", "clutch"]:
			if _again.has(k):
				return "Now press the %s pedal once and take your foot off again." % k
			if wheel.axes.has(k) and not _mine()[int(wheel.axes[k][0])].awake:
				return "Press each pedal once, then take both feet off."
		return "Keep them off for a moment."
	match _key():
		"left":
			if _doubt:
				return "Turn the wheel back to the middle. Then turn it left once more and hold it there."
			if _step_t > 12.0:
				return "Feet off the pedals. Put the wheel in the middle, wait a moment, then turn it left and hold it there."
		"right":
			if _step_t > 10.0:
				return "Turn it right and hold it there. If the bar does not move, choose Start again."
		"gas", "brake", "clutch":
			var a := _lead()
			if a and a.pressed:
				return "Good. Now let it go."
			if a and a.tries > 0:
				return "Once more: right down to the floor, then let it go."
	if STEPS[step].has("gear") and _step_t > 6.0:
		for b: int in _blocked:
			if not _spent.has(b):    # maybe the stick stands in this very gear
				return "Is it in this gear already? Put it in neutral first, then back in." \
						+ (" No gear stick? Skip this." if _key() == "gear_1" else "")
	return String(STEPS[step].hint)


## How far the control is, 0..1, for the bar.
func level() -> float:
	if wheel == null or _axes.is_empty():
		return 0.0
	if done():
		return 1.0
	if _feet:
		return clampf(_feet_t / FEET_OFF, 0.0, 1.0)
	match _key():
		"left":
			var most := 0.0
			for id: int in _axes:
				for a: Axis in _axes[id]:
					if a.awake and (a.middle or absf(a.home) <= MOVE):
						most = maxf(most, absf(a.v))
			return clampf(most, 0.0, 1.0)
		"right":
			return clampf((_mine()[_steer].v - _left) / (-2.0 * _left), 0.0, 1.0)
		"gas", "brake", "clutch":
			var a := _lead()
			if a == null:
				return 0.0
			var way := signf((a.far if a.pressed else a.v) - a.home)
			return clampf((a.v - a.home) * way / maxf(absf(way - a.home), 0.5), 0.0, 1.0)
	return 1.0 if _button >= 0 else 0.0


# --- the steps ------------------------------------------------------------------

func _key() -> String:
	return STEPS[step].key


func _next() -> void:
	if _key() == "clutch":
		_feet = true
		_feet_t = 0.0
		_wrong_t = 0.0
	step += 1
	_begin_step()


func _begin_step() -> void:
	_step_t = 0.0
	_button = -1
	_button_t = 0.0
	for id: int in _axes:
		for a: Axis in _axes[id]:
			a.begin()
	_blocked.clear()
	if wheel.id >= 0:
		for b in BUTTONS:
			if Input.is_joy_button_pressed(wheel.id, b as JoyButton):
				_blocked[b] = true


func _tick_left() -> void:
	var dev := -1
	var axis := -1
	for id: int in _axes:
		for i in AXES:
			var a: Axis = _axes[id][i]
			if not a.awake:
				continue
			if absf(a.v) < 0.2 and a.still >= MIDDLE:
				a.middle = true
			if a == _doubt and absf(a.v) < 0.3:
				_doubt_back = true
			if absf(a.v) < MOVE or a.still < HOLD:
				continue
			# a wheel rests in the middle, a pedal at an end
			if not a.middle and (absf(a.home) > MOVE or absf(a.v - a.home) < MOVE):
				continue
			if axis < 0 or absf(a.home) < absf(_axes[dev][axis].home):
				dev = id
				axis = i
	if axis < 0:
		return
	var w: Axis = _axes[dev][axis]
	if w.v > 0.0 and not (w == _doubt and _doubt_back):
		if w != _doubt:
			_doubt = w
			_doubt_back = false
		return
	_doubt = null
	_steer = axis
	_left = _axes[dev][axis].mid()
	wheel.id = dev
	if _guids.has(dev):
		wheel.guid = _guids[dev]
		wheel.name = Input.get_joy_name(dev)
	for id: int in _axes.keys():
		if id != dev:
			_axes.erase(id)
			_guids.erase(id)
	_lost.clear()
	_next()


func _tick_right() -> void:
	var a: Axis = _mine()[_steer]
	if not a.awake:
		return
	var side := signf(_left)
	if a.v * side > _left * side:
		_left = a.v    # had only paused on the way left
	if a.v * -side > MOVE and a.still >= HOLD:
		# The middle of the axis is straight ahead: one side turned less far must not make the van pull to the other.
		var reach := maxf(absf(_left), absf(a.mid()))
		wheel.axes["steer"] = [_steer, side * reach, -side * reach]
		_next()


func _tick_pedal(dt: float) -> void:
	var found := -1
	var most := 0.0
	var wait := false
	for i in AXES:
		var a: Axis = _mine()[i]
		if not a.awake or _used(i):
			continue
		var off := absf(a.v - a.home)
		if not a.pressed:
			if off < 0.3:
				a.armed = true
			if off > MOVE and (a.armed or off - absf(a.entry - a.home) > MOVE):
				a.pressed = true
				a.far = a.v
				a.down = 0.0
			continue
		if (a.v - a.home) * signf(a.far - a.home) > absf(a.far - a.home):
			a.far = a.v
		var travel := absf(a.far - a.home)
		if absf(a.v - a.far) < travel * 0.1:
			a.down += dt
			if a.down >= STUCK_DOWN and a.still > 0.1:
				a.best = a.mid()
				a.best_t = maxf(a.best_t, a.down)
				a.begin()
				continue
		if absf(a.v - a.far) < travel * 0.6:
			continue
		# on its way up. Two moved together (some wheels show gas and brake on a shared axis too): the longer way counts
		if travel > most:
			most = travel
			found = i
			wait = a.still < LET_GO
	if found < 0 or wait:
		return
	var p: Axis = _mine()[found]
	if absf(signf(p.far - p.home) - p.far) > SHORT and p.tries == 0:
		p.tries = 1    # perhaps only half a press: ask once more, then believe it
		p.before = p.far
		p.pressed = false
		p.armed = true
		return
	if p.tries > 0 and (p.before - p.far) * signf(p.far - p.home) > 0.0:
		p.far = p.before
	wheel.axes[_key()] = [found, p.mid(), p.far]
	_next()


## Told to keep the feet off, every pedal must read released. One that stays pressed was learned with a foot on it: turn it
## round. A foot that was only slow to leave turns it back the same way.
func _tick_feet(dt: float) -> void:
	for b: int in _blocked.keys():
		if not Input.is_joy_button_pressed(wheel.id, b as JoyButton):
			_blocked.erase(b)
	var waiting := false
	for k in ["gas", "brake", "clutch"]:
		if not wheel.axes.has(k):
			continue
		var p: Array = wheel.axes[k]
		var a: Axis = _mine()[int(p[0])]
		if not a.awake:    # plugged in again just now: tells nothing until touched
			_feet_t = 0.0
			return
		var way := signf(float(p[2]) - float(p[1]))
		if absf(a.v - float(p[1])) < absf(float(p[2]) - float(p[1])) * 0.5:
			waiting = waiting or _again.has(k)
			continue
		_again.erase(k)
		if _feet_t > 0.0:
			_feet_t = 0.0
			_wrong_t = 0.0
		_wrong_t += dt
		if _wrong_t >= FEET_WRONG and a.still >= FEET_WRONG:
			var full := float(p[1])
			if absf(-way - full) > SHORT:
				full = -way    # that was a foot resting halfway, the floor was never seen
			wheel.axes[k] = [int(p[0]), a.mid(), full]
			_again[k] = true
			_wrong_t = 0.0
		return
	_wrong_t = 0.0
	if waiting:
		_feet_t = 0.0
		return
	_feet_t += dt
	if _feet_t >= FEET_OFF:
		_feet = false
		_step_t = 0.0


func _tick_button(dt: float) -> void:
	var gear: bool = STEPS[step].has("gear")
	for b in BUTTONS:
		if not Input.is_joy_button_pressed(wheel.id, b as JoyButton):
			_blocked.erase(b)
			if b == _button:
				_button = -1
		elif _settle > 0.0:
			_blocked[b] = true
		elif _button < 0 and not _blocked.has(b) and not _spent.has(b) and not wheel.buttons.values().has(b):
			_button = b
			_button_t = 0.0
	if _button < 0:
		return
	_button_t += dt
	if gear:
		if _button_t < GEAR_HOLD:
			return
		wheel.gate[int(STEPS[step].gear)] = _button
		_spent[_button] = true
	else:
		wheel.buttons[_key()] = _button
	_next()


# --- helpers --------------------------------------------------------------------

func _mine() -> Array:
	return _axes[wheel.id]


func _used(axis: int) -> bool:
	for k: String in wheel.axes:
		if int(wheel.axes[k][0]) == axis:
			return true
	return axis == _steer


## The pedal the player seems to be pressing, or null.
func _lead() -> Axis:
	var out: Axis = null
	var most := 0.05
	if not _axes.has(wheel.id):
		return null
	for i in AXES:
		var a: Axis = _mine()[i]
		if not a.awake or _used(i):
			continue
		var off := absf((a.far if a.pressed or a.tries > 0 else a.v) - a.home)
		if off > most:
			most = off
			out = a
	return out


## A pedal learned already that goes further than it did then (a foot still on it, or not quite on the floor).
func _widen() -> void:
	for k: String in wheel.axes:
		if k == "steer":
			continue
		var p: Array = wheel.axes[k]
		var a: Axis = _mine()[int(p[0])]
		if not a.awake:
			continue
		var way := signf(float(p[2]) - float(p[1]))
		if (a.v - float(p[2])) * way > 0.0:
			p[2] = a.v
		elif (float(p[1]) - a.v) * way > 0.0:
			p[1] = a.v


func _add(id: int) -> void:
	var list := []
	for i in AXES:
		var a := Axis.new()
		a.read(Input.get_joy_axis(id, i as JoyAxis), 0.0)    # touched before: its next event is no rest
		list.append(a)
	_axes[id] = list
	if id in Input.get_connected_joypads():
		_guids[id] = Input.get_joy_guid(id)


## Unplugged: what was learned stays, the step waits and begins anew when the same device is back (its id may differ).
func _plugs() -> void:
	var there := Input.get_connected_joypads()
	for id: int in _guids.keys():
		if id in there:
			continue
		_lost.append(_guids[id])
		_guids.erase(id)
		_doubt = null
		_axes.erase(id)    # Godot sets its axes to 0 now, which would look like a move
		if wheel.id == id:
			wheel.id = -1
	if _axes.is_empty() and _lost.is_empty():
		for id in WheelInput.candidates():    # none was plugged in at the start
			_add(id)
		return
	if _lost.is_empty():
		return
	for id in there:
		var guid := Input.get_joy_guid(id)
		if _axes.has(id) or not guid in _lost:
			continue
		_lost.erase(guid)
		_add(id)
		if step > 0:
			wheel.id = id
			_settle = 0.5
			_begin_step()
