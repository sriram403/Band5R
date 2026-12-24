class_name RemoteInput
extends InputDevice

## Online co-op test (scripts/net/NetCoop.gd), on the HOST: Player 2's controls, fed from the packets the joining
## game sends every physics tick (what is held, a running count of presses per action, move / throttle / brake /
## steer, and where they look). The host's game reads it exactly like a local keyboard or pad.
##
## One packet = one of the joiner's physics ticks, and the joiner PREDICTS its own Player 2 from the same ticks
## (NetCoop._pred_step). So the host uses them one per tick, in order, from a small queue: its Player 2 then walks
## exactly the joiner's steps, and `applied_q` (sent back in every snapshot) says which step its state is after.
##   - none waiting (`starved`, counted in `repeats`): the last packet stays (the van keeps its throttle), but Player
##     2 on foot stands still for that tick (PlayerRig.net_hold): walking the old step again put the host one step
##     ahead of the joiner, a 7 cm correction each time (measured: 34 in one run at 0 ms lag, 2026-12-05);
##   - more than MAX_QUEUE waiting (a burst, or the joiner's clock a little fast): the oldest is walked as an extra
##     step in the same tick (NetCoop.host_extra_step, counted in `doubled`), so no step is lost; if it can't be
##     (Player 2 seated or busy) it is dropped (`dropped`).

const MAX_QUEUE := 3

var pkt := {}               ## the packet used this tick
var applied_q := 0          ## its step number
var starved := false        ## no new packet this tick
var repeats := 0
var doubled := 0
var dropped := 0
var _queue: Array = []      ## packets waiting, oldest first
var _last_fed := -1
var _seen := {}             ## action -> press count already turned into a just_pressed here
var net: Node               ## NetCoop: applies the look on each poll


func _init() -> void:
	kind = Kind.PAD          # always active; never the keyboard-swap (TAB) logic
	pad = -99


## What Player 2 really plays with on their PC (they tell us when they join): the button names in their hints.
var shown_kind: int = Kind.PAD


func label() -> String:
	return "Online player"


func glyph(action: String) -> String:
	if shown_kind == Kind.KBM:
		return InputDevice.keyboard().glyph(action)
	return super.glyph(action)


func feed(p: Dictionary) -> void:
	var q := int(p.get("q", 0))
	if q > _last_fed:
		_last_fed = q
		_queue.append(p)


func queued() -> int:
	return _queue.size()


func poll() -> void:
	starved = _queue.is_empty() and not pkt.is_empty()
	if starved:
		repeats += 1
		_use(pkt, false)
	else:
		while _queue.size() > MAX_QUEUE:
			var old: Dictionary = _queue.pop_front()
			# its held keys and look only: its presses stay counted for the next packet
			_use(old, false)
			if net != null and net.host_apply_look(old) and net.host_extra_step():
				doubled += 1
			else:
				dropped += 1
		if not _queue.is_empty():
			_use(_queue.pop_front(), true)
	if net != null:
		net.host_apply_look(pkt)


func _use(p: Dictionary, presses: bool) -> void:
	pkt = p
	applied_q = int(p.get("q", 0))
	_prev = _held.duplicate()
	_held.clear()
	for a in p.get("h", []):
		_held[a] = true
	if not presses:
		return
	# a press the joiner saw (even a tap shorter than a packet) fires once here
	var pc: Dictionary = p.get("pc", {})
	for a in pc:
		if int(pc[a]) > int(_seen.get(a, 0)):
			_seen[a] = int(pc[a])
			_held[a] = true
			_prev[a] = false


func phone_takes(action: String) -> bool:
	return shown_kind == Kind.PAD and super.phone_takes(action)


func held(action: String) -> bool:
	return not phone_takes(action) and _held.get(action, false)


func just_pressed(action: String) -> bool:
	return not phone_takes(action) and _held.get(action, false) and not _prev.get(action, false)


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
