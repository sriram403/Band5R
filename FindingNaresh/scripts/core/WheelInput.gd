class_name WheelInput
extends RefCounted

## A racing wheel with its pedals and shifter: an add-on to one player's own device (InputDevice.wheel). It drives the
## van and nothing else. Which axis and button is what gets learned by WheelSetup, never assumed.

const NO_GATE := 99
const ACTIONS := ["gear_up", "gear_down", "ignition", "handbrake", "horn", "headlights", "blink_l", "blink_r"]
const GEARS := [-1, 1, 2, 3, 4]
## The player's own tuning: field -> [default, least, most] (and real_clutch)
const FEEL := {"turn": [1.5, 1.0, 3.0], "steer_curve": [1.0, 1.0, 2.5], "steer_dead": [0.01, 0.0, 0.1],
	"gas_curve": [1.0, 0.5, 2.0], "brake_curve": [1.0, 0.5, 2.0], "pedal_dead": [0.04, 0.0, 0.2], "bite": [0.5, 0.3, 0.7]}

var id := -1:                    ## joypad device id, -1 = not plugged in
	set(v):
		if v != id:
			_forget()
		id = v
var pinned := false              ## tests: find() leaves `id` alone
var guid := ""                   ## Input.get_joy_guid of the wheel it was set up with
var name := ""
var axes := {}                   ## "steer": [axis, left, right]; "gas" / "brake" / "clutch": [axis, released, full]
var buttons := {}                ## action -> button index
var gate := {}                   ## gear (-1 R, 1..4) -> button index; empty = no shifter
var turn := 1.5                  ## steering sensitivity 1..3: 1 = the whole turn learned is full lock
var steer_curve := 1.0           ## above 1: softer round the middle, full lock stays where it is
var steer_dead := 0.01
var gas_curve := 1.0             ## below 1 bites early, above 1 is gentle
var brake_curve := 1.0
var pedal_dead := 0.04           ## at both ends: a resting foot does nothing, nearly down is down
var bite := 0.5                  ## how far down the pedal the clutch bites
var real_clutch := true          ## false: automatic clutch though there is a pedal

## Axes that have reported: until then Godot says exactly 0.0, which on a pedal would be half pressed.
var _woken := {}
var _awake := false
## The clutch pedal has been down once since the wheel was handed out. Until then the player may be driving on keys or a
## pad, and an untouched pedal must not make every gear change grind.
var _clutch_used := false
## Pulled out with a gear in: Windows forgets which, so the lever says nothing until it goes into a gear again.
var _lever_lost := false
var _geared_at := -1000          ## physics frame when it was last in a gear


func _forget() -> void:
	_woken.clear()
	_awake = false
	_clutch_used = false
	_lever_lost = _lever_lost or Engine.get_physics_frames() - _geared_at < 10


## The wheel goes to a player anew (InputDevice.wheel).
func handed_out() -> void:
	_clutch_used = false


## Every physics tick, from the device that has it, so that a press counts whoever asks for clutch() and when.
func watch() -> void:
	gear()
	if not _clutch_used and _pedal("clutch") > 0.5:
		_clutch_used = true


func is_set_up() -> bool:
	return axes.has("steer") and axes.has("gas") and axes.has("brake")


func present() -> bool:
	return id >= 0


## It has sent its first report: until then every axis reads exactly 0.0.
func awake() -> bool:
	if present() and not _awake:
		for k in axes:
			if Input.get_joy_axis(id, int(axes[k][0]) as JoyAxis) != 0.0:
				_awake = true
	return _awake


## -1 = full left, +1 = full right
func steer() -> float:
	var x := _along("steer", 0.5) * 2.0 - 1.0
	x = signf(x) * maxf(absf(x) - steer_dead, 0.0) / (1.0 - steer_dead)
	x = clampf(x * turn, -1.0, 1.0)
	return signf(x) * pow(absf(x), steer_curve)


func throttle() -> float:
	return pow(_pedal("gas"), gas_curve)


func brake() -> float:
	return pow(_pedal("brake"), brake_curve)


## 0 = released, 1 = on the floor, -1 = no clutch pedal in use (or not touched yet)
func clutch() -> float:
	if not present() or not real_clutch or not axes.has("clutch"):
		return -1.0
	watch()
	return clutch_pedal() if _clutch_used else -1.0


## Where the clutch pedal is, after tuning, pressed before or not (the settings page shows it).
func clutch_pedal() -> float:
	var p := _pedal("clutch")
	return p / bite * 0.5 if p <= bite else 0.5 + (p - bite) / (1.0 - bite) * 0.5


## The gear the lever is in, 0 = neutral, NO_GATE = no shifter, or not heard from yet
func gear() -> int:
	if gate.is_empty() or not awake():
		return NO_GATE
	for g in gate:
		if Input.is_joy_button_pressed(id, int(gate[g]) as JoyButton):
			_lever_lost = false
			_geared_at = Engine.get_physics_frames()
			return int(g)
	return NO_GATE if _lever_lost else 0


func held(action: String) -> bool:
	return present() and buttons.has(action) and Input.is_joy_button_pressed(id, int(buttons[action]) as JoyButton)


func action_of(button: int) -> String:
	for a in buttons:
		if int(buttons[a]) == button:
			return a
	return ""


func to_dict() -> Dictionary:
	var d := {"guid": guid, "name": name, "axes": axes.duplicate(true), "buttons": buttons.duplicate(),
		"gate": gate.duplicate(), "real_clutch": real_clutch}
	for f in FEEL:
		d[f] = get(f)
	return d


## Anything missing or broken in a saved file is left out.
func from_dict(d: Variant) -> void:
	var from: Dictionary = d if d is Dictionary else {}
	_forget()
	guid = str(from.get("guid", ""))
	name = str(from.get("name", ""))
	axes = {}
	buttons = {}
	gate = {}
	var ax: Variant = from.get("axes")
	if ax is Dictionary:
		for k in ["steer", "gas", "brake", "clutch"]:
			var row: Variant = ax.get(k)
			if row is Array and row.size() == 3 and row.all(_is_number) and int(row[0]) >= 0 and int(row[0]) < JOY_AXIS_MAX \
					and absf(float(row[2]) - float(row[1])) > 0.1:
				axes[k] = [int(row[0]), float(row[1]), float(row[2])]
	var bt: Variant = from.get("buttons")
	if bt is Dictionary:
		for a in ACTIONS:
			if _is_button(bt.get(a)):
				buttons[a] = int(bt[a])
	var gt: Variant = from.get("gate")
	if gt is Dictionary:
		for g in GEARS:
			var b: Variant = gt.get(g, gt.get(str(g)))
			if _is_button(b):
				gate[g] = int(b)
	for f in FEEL:
		var t: Variant = from.get(f)
		set(f, clampf(float(t), FEEL[f][1], FEEL[f][2]) if _is_number(t) else FEEL[f][0])
	var rc: Variant = from.get("real_clutch")
	real_clutch = rc if rc is bool else true


## Takes over the tuning only: a wheel set up anew keeps it.
func copy_feel(from: WheelInput) -> void:
	if from == null:
		return
	for f in FEEL:
		set(f, from.get(f))
	real_clutch = from.real_clutch


func reset_feel() -> void:
	for f in FEEL:
		set(f, FEEL[f][0])
	real_clutch = true


## Connected joypads that could be a wheel: no gamepads, no virtual stick.
static func candidates() -> Array[int]:
	var out: Array[int] = []
	for i in Input.get_connected_joypads():
		if not InputDevice.is_gamepad(i) and not _names(i).contains("vjoy"):
			out.append(i)
	return out


static func looks_like_wheel(device: int) -> bool:
	var n := _names(device)
	return n.contains("pxn") or n.contains("wheel") or n.contains("racing")


## Looks for the wheel it was set up with among what is plugged in.
func find() -> void:
	if pinned:
		return
	var at := -1
	if guid != "":
		for i in Input.get_connected_joypads():
			if Input.get_joy_guid(i) == guid:
				at = i
				break
	id = at


# --- internals -----------------------------------------------------------------

func _pedal(what: String) -> float:
	return clampf((_along(what, 0.0) - pedal_dead) / (1.0 - 2.0 * pedal_dead), 0.0, 1.0)


## How far this control is from its first learned end (0) to its second (1); `rest` while it can't be known.
func _along(what: String, rest: float) -> float:
	if not present() or not axes.has(what):
		return rest
	var row: Array = axes[what]
	var ax := int(row[0])
	var v := Input.get_joy_axis(id, ax as JoyAxis)
	if v != 0.0:
		_woken[ax] = true
	elif not _woken.has(ax):
		return rest
	var span := float(row[2]) - float(row[1])
	return rest if absf(span) < 0.001 else (v - float(row[1])) / span


static func _names(device: int) -> String:
	return (Input.get_joy_name(device) + " " + str(Input.get_joy_info(device).get("raw_name", ""))).to_lower()


static func _is_number(v: Variant) -> bool:
	return v is int or (v is float and is_finite(v))


static func _is_button(v: Variant) -> bool:
	return _is_number(v) and int(v) >= 0 and int(v) < JOY_BUTTON_MAX
