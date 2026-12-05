class_name RemoteInput
extends InputDevice

## Online co-op test (scripts/net/NetCoop.gd), on the HOST: Player 2's controls, fed from the packets the joining
## game sends every physics tick (what is held, a running count of presses per action, move / throttle / brake /
## steer, and where they look). The host's game reads it exactly like a local keyboard or pad.

var pkt := {}               ## the newest input packet from the joiner
var _seen := {}             ## action -> press count already turned into a just_pressed here
var net: Node               ## NetCoop: applies the look on each poll


func _init() -> void:
	kind = Kind.PAD          # always active; never the keyboard-swap (TAB) logic
	pad = -99


func label() -> String:
	return "Online player"


func feed(p: Dictionary) -> void:
	if int(p.get("q", 0)) >= int(pkt.get("q", -1)):
		pkt = p


func poll() -> void:
	_prev = _held.duplicate()
	_held.clear()
	for a in pkt.get("h", []):
		_held[a] = true
	# a press the joiner saw (even a tap shorter than a packet) fires once here
	var pc: Dictionary = pkt.get("pc", {})
	for a in pc:
		if int(pc[a]) > int(_seen.get(a, 0)):
			_seen[a] = int(pc[a])
			_held[a] = true
			_prev[a] = false
	if net != null:
		net.host_apply_look(pkt)


func held(action: String) -> bool:
	return _held.get(action, false)


func just_pressed(action: String) -> bool:
	return _held.get(action, false) and not _prev.get(action, false)


func move() -> Vector2:
	return pkt.get("m", Vector2.ZERO)


func look(_delta: float) -> Vector2:
	return Vector2.ZERO      # the look arrives as absolute angles (NetCoop.host_apply_look)


func cursor_delta(_delta: float) -> Vector2:
	return Vector2.ZERO


func throttle() -> float:
	return float(pkt.get("th", 0.0))


func brake() -> float:
	return float(pkt.get("br", 0.0))


func steer() -> float:
	return float(pkt.get("st", 0.0))
