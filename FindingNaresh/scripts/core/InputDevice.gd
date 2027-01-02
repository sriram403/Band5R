class_name InputDevice
extends RefCounted

## Per-player input abstraction.
##
## Reads hardware directly instead of going through the shared InputMap, which
## guarantees that one player's keyboard/mouse can never move the other player
## and that a controller is bound to exactly one player slot.

enum Kind { KBM, PAD }

const DEADZONE := 0.18

var kind: int = Kind.KBM
var pad: int = -1              ## joypad device id when kind == PAD
var active := true             ## false parks the device (used by the solo-test swap)
## Solo testing (the user, 2026-10-07): what this player was holding when TAB
## took the keyboard away, kept held while parked (a lever, a crank, W up a
## ladder). Cleared when the keyboard comes back.
var kept := {}
## Keys still down from before a TAB: ignored until let go, so the player
## you switch to doesn't "press" what the other one was holding.
var _ignore := {}
var look_sensitivity := 1.0    ## multiplies both mouse and stick look
var invert_y := false

var _mouse_delta := Vector2.ZERO
var _held: Dictionary = {}
var _prev: Dictionary = {}
## Presses seen as events since the last poll. A tap shorter than one physics
## tick would otherwise never be seen by is_key_pressed().
var _latched: Dictionary = {}
## Keys and buttons let go and pressed again between two polls (a slow frame): a new press, though they look held on.
var _again: Dictionary = {}

## A racing wheel lent to this player (null = none): it only adds to the driving below. Its buttons are kept apart from
## the player's own, so the phone or a B still held can't swallow them.
var wheel: WheelInput = null:
	set(w):
		if w == wheel:
			return
		wheel = w
		if w != null:
			w.handed_out()
		_rim_latched.clear()
		_ignore_rim()
var _rim_held := {}
var _rim_prev := {}
var _rim_latched := {}
var _rim_ignore := {}
var _rim_id := -1
var _rim_awake := false          ## it has sent its first report

# --- Keyboard / mouse bindings -------------------------------------------------
const KEYS := {
	"fwd": KEY_W, "back": KEY_S, "left": KEY_A, "right": KEY_D,
	"sprint": KEY_SHIFT, "crouch": KEY_CTRL, "jump": KEY_SPACE,
	# one purpose a key (the user, 2026-12-30, List 14): E uses what you look at, F in and out of a vehicle or a seat,
	# X lets go of what you hold, T the tarp, B the bonnet, L light (torch on foot, headlights at the wheel)
	"interact": KEY_E, "enter": KEY_F, "drop": KEY_X, "tarp": KEY_T, "bonnet": KEY_B,
	"flashlight": KEY_L, "map": KEY_M, "phone": KEY_UP,
	"handbrake": KEY_SPACE, "ignition": KEY_Q, "headlights": KEY_L,
	"swap_seat": KEY_C, "recover": KEY_R, "throw": KEY_G,
	# paper map (only read while the map is up)
	"map_next": KEY_E, "map_prev": KEY_Q, "map_zoom_in": KEY_EQUAL, "map_zoom_out": KEY_MINUS,
	# travel journal
	"journal": KEY_J, "menu_up": KEY_UP, "menu_down": KEY_DOWN, "menu_ok": KEY_ENTER,
	# in the van: swing the nav screen between the middle and the passenger
	"nav_swing": KEY_N,
	# in the van: wipers and the inside light (on a pad: their dashboard buttons)
	"wipers": KEY_B, "cab_light": KEY_K,
	# tagging a spot for your partner is the middle mouse button alone (T is the tarp)
	# the driver's horn (heard 150 m away, by everything)
	"horn": KEY_H,
	# (Q is the engine for the driver, the whistle on foot, "previous" in the map)
	# on-foot partner call-out / whistle (heard 32 m away, Naresh waves back)
	"whistle": KEY_Q,
	# give Naresh a job (hold for the wheel): on foot or from the passenger seat
	"command": KEY_V,
	# the driver's indicators (both = hazards) and, with manual gears, the lever: up / down, straight in (the hand on it is the right mouse button, below)
	"blink_l": KEY_COMMA, "blink_r": KEY_PERIOD,
	"gear_up": KEY_PAGEUP, "gear_down": KEY_PAGEDOWN,
	# the phone is all on the arrows (PlayerRig._phone_controls): Up takes it out ("phone"), then up / down choose, right
	# goes in, left goes back and at last puts it away. P, Enter, Esc and Backspace still work, nothing names them.
	"phone_raise": KEY_P, "phone_up": KEY_UP, "phone_down": KEY_DOWN, "phone_left": KEY_LEFT, "phone_right": KEY_RIGHT,
	"phone_ok": KEY_ENTER, "phone_back": KEY_ESCAPE, "phone_back2": KEY_BACKSPACE,
	"gear_1": KEY_1, "gear_2": KEY_2, "gear_3": KEY_3, "gear_4": KEY_4, "gear_n": KEY_0, "gear_r": KEY_R,
}
## Mouse buttons that also trigger an action (checked alongside KEYS).
const MOUSE := {"throw": MOUSE_BUTTON_LEFT, "map_place": MOUSE_BUTTON_LEFT, "map_remove": MOUSE_BUTTON_RIGHT,
	"map_zoom_in": MOUSE_BUTTON_WHEEL_UP, "map_zoom_out": MOUSE_BUTTON_WHEEL_DOWN,
	"tag": MOUSE_BUTTON_MIDDLE, "zoom": MOUSE_BUTTON_RIGHT,
	# the driver has no binoculars: held, it is the hand on the gear lever (manual gears)
	"gear_hand": MOUSE_BUTTON_RIGHT,
	# with the binoculars up: the wheel turns the zoom
	"zoom_in": MOUSE_BUTTON_WHEEL_UP, "zoom_out": MOUSE_BUTTON_WHEEL_DOWN,
	"gear_up": MOUSE_BUTTON_WHEEL_UP, "gear_down": MOUSE_BUTTON_WHEEL_DOWN}

# --- Controller bindings (Xbox layout) -----------------------------------------
const BUTTONS := {
	"jump": JOY_BUTTON_A, "interact": JOY_BUTTON_X, "crouch": JOY_BUTTON_B,
	"enter": JOY_BUTTON_Y, "drop": JOY_BUTTON_LEFT_SHOULDER, "tarp": JOY_BUTTON_X, "bonnet": JOY_BUTTON_X,
	"flashlight": JOY_BUTTON_DPAD_LEFT, "sprint": JOY_BUTTON_LEFT_STICK,
	"map": JOY_BUTTON_DPAD_DOWN, "throw": JOY_BUTTON_RIGHT_SHOULDER, "swap_seat": JOY_BUTTON_LEFT_SHOULDER,
	"handbrake": JOY_BUTTON_B, "ignition": JOY_BUTTON_DPAD_UP,
	"headlights": JOY_BUTTON_DPAD_LEFT,
	"recover": JOY_BUTTON_BACK, "horn": JOY_BUTTON_LEFT_STICK, "whistle": JOY_BUTTON_LEFT_STICK,
	"map_place": JOY_BUTTON_A, "map_remove": JOY_BUTTON_X,
	"map_next": JOY_BUTTON_RIGHT_SHOULDER, "map_prev": JOY_BUTTON_LEFT_SHOULDER,
	"map_zoom_in": JOY_BUTTON_Y, "map_zoom_out": JOY_BUTTON_B,
	# the journal opens from a seat in the parked van, where RB has no other job
	"journal": JOY_BUTTON_RIGHT_SHOULDER,
	"phone": JOY_BUTTON_DPAD_RIGHT, "menu_up": JOY_BUTTON_DPAD_UP, "menu_down": JOY_BUTTON_DPAD_DOWN,
	"menu_ok": JOY_BUTTON_A, "menu_back": JOY_BUTTON_B,
	"phone_up": JOY_BUTTON_DPAD_UP, "phone_down": JOY_BUTTON_DPAD_DOWN, "phone_left": JOY_BUTTON_DPAD_LEFT,
	"phone_right": JOY_BUTTON_DPAD_RIGHT, "phone_ok": JOY_BUTTON_A, "phone_back": JOY_BUTTON_B,
	"nav_swing": JOY_BUTTON_A,
	# D-Up is the ignition only for the driver, who can't give Naresh jobs
	"command": JOY_BUTTON_DPAD_UP,
	# with the binoculars up (LT held): RB / LB turn the zoom
	"zoom_in": JOY_BUTTON_RIGHT_SHOULDER, "zoom_out": JOY_BUTTON_LEFT_SHOULDER,
	# the driver, handbrake off (Indicators.owns_dpad); with manual gears RB tapped = up, held + right stick = the lever
	"blink_l": JOY_BUTTON_DPAD_LEFT, "blink_r": JOY_BUTTON_DPAD_RIGHT,
	"gear_hand": JOY_BUTTON_RIGHT_SHOULDER, "gear_down": JOY_BUTTON_LEFT_SHOULDER,
}
## Triggers read as buttons (pressed past halfway). On foot RT and LT have no
## other job; in the driver's seat they are throttle and brake, so the actions
## below are only read by the player on foot or in the passenger seat.
const TRIGGERS := {"tag": JOY_AXIS_TRIGGER_RIGHT, "zoom": JOY_AXIS_TRIGGER_LEFT}

## True for a real gamepad. A racing wheel has no gamepad layout: its pedals would be read as sticks, and the player
## walks and looks up by itself (the user, 2026-12-25, a PXN V10). vJoy is a virtual stick nobody holds.
static func is_gamepad(id: int) -> bool:
	return gamepad_like(Input.is_joy_known(id), Input.get_joy_info(id), Input.get_joy_name(id))


static func gamepad_like(known: bool, info: Dictionary, name: String) -> bool:
	if Plant.on("wheel_is_pad"):
		return true
	var names := (name + " " + String(info.get("raw_name", ""))).to_lower()
	return known and not names.contains("vjoy") and not names.contains("wheel")


## The connected gamepads, wheels and virtual sticks left out.
static func gamepads() -> Array[int]:
	var out: Array[int] = []
	for id in Input.get_connected_joypads():
		if is_gamepad(id):
			out.append(id)
	return out


## Who plays with what on one PC: `choice` is GameSettings.controls. Without a gamepad both share the keyboard (TAB).
## `now`: what they hold already. A player keeps a controller that is still there, and a device that stays is the same
## object (else keys held down would count as pressed anew). An empty place in `now` is filled anew.
## `wish`: the pad each player would like where they hold none (-1 = any).
static func arrange(choice: int, pads: Array[int], now: Array[InputDevice] = [], wish: Array[int] = [-1, -1]) -> Array[InputDevice]:
	var on_pad := [false, false]
	if not pads.is_empty() and choice != 3:
		var p1_has_it: bool = now.size() == 2 and now[0] != null and now[0].kind == Kind.PAD and now[0].pad in pads
		on_pad[0] = choice == 1 or (choice == 2 and (pads.size() > 1 or p1_has_it))
		on_pad[1] = not on_pad[0] or (choice == 2 and pads.size() > 1)
	var free := pads.duplicate()
	var out: Array[InputDevice] = [null, null]
	for i in 2:
		if now.size() != 2:
			break
		if now[i] == null:
			continue
		if on_pad[i] and now[i].kind == Kind.PAD and now[i].pad in free:
			out[i] = now[i]
			free.erase(now[i].pad)
		elif not on_pad[i] and now[i].kind == Kind.KBM:
			out[i] = now[i]
	for i in 2:                    # wishes first, so nobody gets the pad the other one asked for
		if out[i] == null and on_pad[i] and wish[i] in free:
			out[i] = gamepad(wish[i])
			free.erase(wish[i])
	for i in 2:
		if out[i] == null:
			out[i] = gamepad(free.pop_front()) if on_pad[i] else keyboard()
	return out


## A name for this pad that outlives plugging it in again: its make, and which one of that make it is.
static func pad_key(id: int, pads: Array[int]) -> String:
	var guid := Input.get_joy_guid(id)
	var n := 0
	for other in pads:
		if other < id and Input.get_joy_guid(other) == guid:
			n += 1
	return "%s#%d" % [guid, n]


## The pad with that name, or -1.
static func pad_called(key: String, pads: Array[int]) -> int:
	for id in pads:
		if pad_key(id, pads) == key:
			return id
	return -1


## Writing a text on the phone (a keyboard): the letters go into the text and nowhere else. This device alone: the other
## player on the same keyboard has their own.
var typing := false
var typed: Array[String] = []      ## letters since they were last taken, "\b" = rub out
var _type_key := 0                 ## the letter last pressed: only that one repeats while held
var _still := {}                   ## walking / driving keys still down from the text: nothing until let go
const TYPING_KEYS := ["phone_up", "phone_down", "phone_left", "phone_right", "phone_ok", "phone_back"]


func can_type() -> bool:
	return kind == Kind.KBM


func set_typing(on: bool) -> void:
	on = on and can_type()
	if on == typing:
		return
	typing = on
	typed.clear()
	_type_key = 0
	if not on:
		for a: String in KEYS:
			if Input.is_key_pressed(KEYS[a]):
				_ignore[a] = true
				_still[a] = true


func take_typed() -> Array[String]:
	var out := typed.duplicate()
	typed.clear()
	return out


## A key while writing: true when it went into the text.
func _type(e: InputEventKey) -> bool:
	if e.is_echo() and e.keycode != _type_key:
		return false
	if e.keycode == KEY_KP_ENTER and not e.is_echo():
		_latched["phone_ok"] = true
		return true
	var letter := "\b" if e.keycode == KEY_BACKSPACE else (String.chr(e.unicode) if e.unicode >= 32 and e.unicode != 127 and e.ctrl_pressed == e.alt_pressed else "")
	if letter == "":
		return false
	_type_key = e.keycode
	typed.append(letter)
	return true


## A walking or driving key, down for that.
func _key(action: String) -> bool:
	if Plant.on("typing_walks"):
		return Input.is_key_pressed(KEYS[action])
	return not typing and not _still.has(action) and Input.is_key_pressed(KEYS[action])


## With the phone up a pad's D-pad, A and B work the phone and nothing else (no jump, crouch, handbrake, lights, map).
var phone_up := false


func set_phone_up(up: bool) -> void:
	if phone_up and not up and kind == Kind.PAD:
		# the B that put it away must not crouch or pull the handbrake: nothing until it is let go
		for a in BUTTONS:
			if phone_takes(a) and _held.get(a, false):
				_held[a] = _rim_held.get(a, false)
				if _own_held(a):
					_ignore[a] = true
	phone_up = up


## This action's button belongs to the phone just now.
func phone_takes(action: String) -> bool:
	return phone_up and kind == Kind.PAD and not action.begins_with("phone") \
		and BUTTONS.get(action, -1) in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]


## A keyboard works the phone with the four arrows alone (right = in, left = back); a pad has its D-pad, A and B.
func phone_by_arrows() -> bool:
	return glyph("phone_back") == "Left"


## Every action any binding table knows about.
static func all_actions() -> Array:
	var out := KEYS.keys()
	for a in MOUSE.keys() + BUTTONS.keys() + TRIGGERS.keys():
		if not a in out:
			out.append(a)
	return out


static func keyboard() -> InputDevice:
	var d := InputDevice.new()
	d.kind = Kind.KBM
	return d


static func gamepad(device_id: int) -> InputDevice:
	var d := InputDevice.new()
	d.kind = Kind.PAD
	d.pad = device_id
	return d


func label() -> String:
	if kind == Kind.PAD:
		return "Gamepad %d" % pad
	return "Keyboard + Mouse"


## Short glyph used in on-screen prompts, e.g. "[E]" or "[X]".
func glyph(action: String) -> String:
	if kind == Kind.PAD:
		match action:
			"interact": return "X"
			"jump": return "A"
			"crouch": return "B"
			"flashlight": return "D-Left"
			"enter": return "Y"
			"drop": return "LB"
			"tarp", "bonnet": return "X"
			"map": return "D-Down"
			"throw": return "RB"
			"sprint": return "L3"
			"swap_seat": return "LB"
			"ignition": return "D-Up"
			"headlights": return "D-Left"
			"handbrake": return "B"
			"recover": return "View"
			"journal": return "RB"
			"phone": return "D-Right"
			"phone_ok", "phone_write": return "A"
			"phone_back": return "B"
			"phone_pick": return "D-pad"
			"phone_updown": return "D-Up / D-Down"
			"phone_chat", "phone_turn": return "D-Left / D-Right"
			"nav_swing": return "A"
			"menu_ok": return "A"
			"menu_back": return "B"
			"tag": return "RT"
			"zoom": return "LT"
			"zoom_in": return "RB"
			"zoom_out": return "LB"
			"horn": return "L3"
			"whistle": return "L3"
			"command": return "D-Up"
			"blink_l": return "D-Left"
			"blink_r": return "D-Right"
			"gear_hand": return "RB"
			"gear_down": return "LB"
			"fwd": return "Stick up"
			"back": return "Stick down"
			"map_place": return "A"
			"map_remove": return "X"
			_: return "?"
	match action:
		"interact": return "E"
		"jump": return "Space"
		"crouch": return "Ctrl"
		"flashlight": return "L"
		"enter": return "F"
		"drop": return "X"
		"tarp": return "T"
		"bonnet": return "B"
		"map": return "M"
		"sprint": return "Shift"
		"swap_seat": return "C"
		"ignition": return "Q"
		"headlights": return "L"
		"handbrake": return "Space"
		"recover": return "R"
		"journal": return "J"
		"phone": return "Up"
		"phone_ok", "phone_chat": return "Right"
		"phone_write": return "Enter"
		"phone_back": return "Left"
		"phone_pick", "phone_updown", "phone_turn": return "Up / Down"
		"nav_swing": return "N"
		"wipers": return "B"
		"cab_light": return "K"
		"menu_ok": return "Enter"
		"menu_back": return "J"
		"throw": return "LMB"
		"zoom_in": return "Wheel up"
		"zoom_out": return "Wheel down"
		"tag": return "Middle mouse"
		"zoom": return "RMB"
		"horn": return "H"
		"whistle": return "Q"
		"command": return "V"
		"blink_l": return ","
		"blink_r": return "."
		"gear_hand": return "RMB"
		"fwd": return "W"
		"back": return "S"
		"map_place": return "LMB"
		"map_remove": return "RMB"
		_: return "?"


## Called once per physics tick by the device manager. Everything that reads
## just_pressed() runs in the physics step, so polling here means each press is
## seen exactly once: polling per render frame lost taps at 144 Hz and would
## double-fire them below 60 fps.
func poll() -> void:
	_prev = _held.duplicate()
	_rim_prev = _rim_held.duplicate()
	for a in _again:
		_prev.erase(a)
		_rim_prev.erase(a)
	_again.clear()
	_held.clear()
	_rim_held.clear()
	for a: String in _still.keys():
		if not Input.is_key_pressed(KEYS[a]):
			_still.erase(a)
	if wheel != null:
		wheel.watch()
	if not active:
		_mouse_delta = Vector2.ZERO
		_latched.clear()
		_rim_latched.clear()
		for a in kept:
			_held[a] = true
		return
	if wheel != null:
		if wheel.id != _rim_id:          # plugged in again: what is down already is no press
			_rim_latched.clear()
			_ignore_rim()
		elif not _rim_awake and wheel.awake():
			# its first report: what comes down with it was down all along
			_rim_awake = true
			_rim_latched.clear()
			for a in WheelInput.ACTIONS:
				if wheel.held(a) and not _rim_prev.get(a, false):
					_rim_ignore[a] = true
		for a in WheelInput.ACTIONS:
			_rim_held[a] = _down(a, wheel.held(a), _rim_ignore, _rim_latched)
	for a in all_actions():
		var mine: bool = not typing or a in TYPING_KEYS
		_held[a] = (mine and _down(a, _own_held(a), _ignore, _latched)) or _rim_held.get(a, false)
	_latched.clear()
	_rim_latched.clear()


## Held now, or tapped since the last poll; not while it is still down from before (`ignored`).
func _down(a: String, raw: bool, ignored: Dictionary, latched: Dictionary) -> bool:
	if ignored.has(a):
		if raw:
			return false
		ignored.erase(a)
	return raw or latched.has(a)


## TAB away (solo testing): keep holding what's held now.
func park_keeping() -> void:
	kept.clear()
	for a in _held:
		if _held[a] and a in ["interact", "tarp", "bonnet", "fwd", "back", "left", "right", "sprint", "crouch", "zoom"]:
			kept[a] = true
	active = false


## Let go of this one for the player: it counts again when it is pressed anew.
func drop(action: String) -> void:
	_held.erase(action)
	_latched.erase(action)
	if _own_held(action):
		_ignore[action] = true


## TAB back (or the switch onto this player): the keys you're pressing now
## start fresh.
func take_over() -> void:
	kept.clear()
	_ignore.clear()
	for a in all_actions():
		if _own_held(a):
			_ignore[a] = true
	_ignore_rim()
	active = true


## Wheel buttons down at this moment do nothing until let go.
func _ignore_rim() -> void:
	_rim_ignore.clear()
	_rim_id = wheel.id if wheel != null else -1
	_rim_awake = wheel != null and wheel.awake()
	if wheel != null:
		for a in WheelInput.ACTIONS:
			if wheel.held(a):
				_rim_ignore[a] = true


## What it's keeping held, for the HUD ("E", "W").
func kept_text() -> String:
	var out: Array[String] = []
	for a in kept:
		out.append(glyph(a))
	return " + ".join(out)


var _wheel_at := -100
var _wheel := 0                  ## notches turned since they were last taken: a fast spin is several in one tick


func take_wheel() -> int:
	var n := _wheel if Engine.get_physics_frames() - _wheel_at < 10 else 0      # not those from before the map was up
	_wheel = 0
	return n


## Fed every input event so very short taps are never missed between polls.
func feed_event(e: InputEvent) -> void:
	if typing and active and e is InputEventKey and e.is_pressed() and _type(e as InputEventKey):
		return
	if not active or not e.is_pressed() or e.is_echo():
		return
	if wheel != null and wheel.present() and e is InputEventJoypadButton and e.device == wheel.id:
		var act := wheel.action_of((e as InputEventJoypadButton).button_index)
		if act != "":
			_rim_latched[act] = true
			if _rim_held.get(act, false):
				_again[act] = true
		return
	if kind == Kind.KBM and e is InputEventKey:
		var k := (e as InputEventKey).keycode
		for a in KEYS.keys():
			if KEYS[a] == k:
				_latched[a] = true
				if _held.get(a, false):
					_again[a] = true
	elif kind == Kind.KBM and e is InputEventMouseButton:
		var mb := (e as InputEventMouseButton).button_index
		if mb == MOUSE_BUTTON_WHEEL_UP or mb == MOUSE_BUTTON_WHEEL_DOWN:
			if Engine.get_physics_frames() - _wheel_at >= 10:
				_wheel = 0
			_wheel_at = Engine.get_physics_frames()
			_wheel += 1 if mb == MOUSE_BUTTON_WHEEL_UP else -1
		for a in MOUSE.keys():
			if MOUSE[a] == mb:
				_latched[a] = true
	elif kind == Kind.PAD and e is InputEventJoypadButton and e.device == pad:
		var b := (e as InputEventJoypadButton).button_index
		for a in BUTTONS.keys():
			if BUTTONS[a] == b:
				_latched[a] = true
				if _held.get(a, false):
					_again[a] = true


func feed_mouse(rel: Vector2) -> void:
	if active and kind == Kind.KBM:
		_mouse_delta += rel


func held(action: String) -> bool:
	if not active and not kept.has(action):
		return false
	if phone_takes(action):
		return _rim_held.get(action, false)
	return _held.get(action, false)


func just_pressed(action: String) -> bool:
	if not active:
		return false
	if phone_takes(action):
		return _rim_held.get(action, false) and not _rim_prev.get(action, false)
	return _held.get(action, false) and not _prev.get(action, false)


## Held on the racing wheel itself, not on the player's own keys or pad.
func rim_held(action: String) -> bool:
	return active and wheel != null and _rim_held.get(action, false)


## This tick's fresh press came from the racing wheel.
func rim_pressed(action: String) -> bool:
	return rim_held(action) and not _rim_prev.get(action, false)


## x = strafe (right positive), y = forward (forward positive)
func move() -> Vector2:
	if not active:
		# parked by a TAB, still walking / climbing if W was kept held
		return Vector2((1.0 if kept.has("right") else 0.0) - (1.0 if kept.has("left") else 0.0),
			(1.0 if kept.has("fwd") else 0.0) - (1.0 if kept.has("back") else 0.0)).limit_length(1.0)
	if kind == Kind.PAD:
		var v := Vector2(
			Input.get_joy_axis(pad, JOY_AXIS_LEFT_X),
			-Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y))
		return _dead(v)
	var v2 := Vector2(
		(1.0 if _key("right") else 0.0) - (1.0 if _key("left") else 0.0),
		(1.0 if _key("fwd") else 0.0) - (1.0 if _key("back") else 0.0))
	return v2.limit_length(1.0)


## Pointer movement in screen pixels for this frame (paper-map pencil).
## Consumes the mouse delta like look() does; the stick moves at a fixed rate.
func cursor_delta(delta: float) -> Vector2:
	if not active:
		return Vector2.ZERO
	if kind == Kind.PAD:
		var v := _dead(Vector2(Input.get_joy_axis(pad, JOY_AXIS_RIGHT_X), Input.get_joy_axis(pad, JOY_AXIS_RIGHT_Y)))
		return v * 520.0 * delta
	var out := _mouse_delta * look_sensitivity
	_mouse_delta = Vector2.ZERO
	return out


## Look delta in radians for this frame. Mouse is frame-based, stick is time-based.
func look(delta: float) -> Vector2:
	if not active:
		return Vector2.ZERO
	var out := Vector2.ZERO
	if kind == Kind.PAD:
		var v := _dead(Vector2(
			Input.get_joy_axis(pad, JOY_AXIS_RIGHT_X),
			Input.get_joy_axis(pad, JOY_AXIS_RIGHT_Y)))
		# Squared response gives fine aim near centre, fast turns at the edge.
		v = Vector2(v.x * absf(v.x), v.y * absf(v.y))
		out = v * 2.9 * look_sensitivity * delta
	else:
		out = _mouse_delta * 0.0022 * look_sensitivity
		_mouse_delta = Vector2.ZERO
	if invert_y:
		out.y = -out.y
	return out


# --- Driving -------------------------------------------------------------------

func throttle() -> float:
	if not active:
		return 0.0
	var own := 1.0 if kind == Kind.KBM and _key("fwd") else 0.0
	if kind == Kind.PAD:
		own = clampf(Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_RIGHT), 0.0, 1.0)
	return own if wheel == null else maxf(own, wheel.throttle())


func brake() -> float:
	if not active:
		return 0.0
	var own := 1.0 if kind == Kind.KBM and _key("back") else 0.0
	if kind == Kind.PAD:
		own = clampf(Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_LEFT), 0.0, 1.0)
	return own if wheel == null else maxf(own, wheel.brake())


## -1 = full left, +1 = full right
func steer() -> float:
	if not active:
		return 0.0
	var own := 0.0
	if kind == Kind.PAD:
		var x := Input.get_joy_axis(pad, JOY_AXIS_LEFT_X)
		if absf(x) >= DEADZONE:
			own = signf(x) * (absf(x) - DEADZONE) / (1.0 - DEADZONE)
	else:
		own = (1.0 if _key("right") else 0.0) - (1.0 if _key("left") else 0.0)
	return own if wheel == null or absf(own) > 0.001 else wheel.steer()


## The clutch pedal: 0 = released, 1 = on the floor, -1 = none (automatic)
func clutch() -> float:
	return wheel.clutch() if active and wheel != null else -1.0


## The gear a real shifter stands in (0 = neutral), WheelInput.NO_GATE without one
func gate() -> int:
	return wheel.gear() if active and wheel != null else WheelInput.NO_GATE


## Online: how far the clutch was down when the lever last moved, on the PC it is plugged into. -1 = not known.
func gate_clutch() -> float:
	return -1.0


# --- internals -----------------------------------------------------------------

func _raw_held(action: String) -> bool:
	return _own_held(action) or (wheel != null and wheel.held(action))


## On the player's own keyboard, mouse or pad.
func _own_held(action: String) -> bool:
	if kind == Kind.PAD:
		if TRIGGERS.has(action):
			return Input.get_joy_axis(pad, TRIGGERS[action]) > 0.5
		if not BUTTONS.has(action):
			return false
		return Input.is_joy_button_pressed(pad, BUTTONS[action])
	if MOUSE.has(action) and Input.is_mouse_button_pressed(MOUSE[action]):
		return true
	if not KEYS.has(action):
		return false
	return Input.is_key_pressed(KEYS[action])


func _dead(v: Vector2) -> Vector2:
	var l := v.length()
	if l < DEADZONE:
		return Vector2.ZERO
	return v.normalized() * minf((l - DEADZONE) / (1.0 - DEADZONE), 1.0)
