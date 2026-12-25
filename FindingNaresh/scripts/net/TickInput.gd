class_name NetTickInput
extends InputDevice

## Online co-op test, on the JOINER: one physics tick of Player 2's controls, as recorded from the real device
## (keyboard / test script). The predicted Player 2 (NetCoop._pred_step) walks from it, and the same record is
## replayed after a correction from the host, so the live step and the replay read exactly the same inputs.

var rec := {}               ## {"m": Vector2, "h": Array held, "jp": Array just pressed, "y": yaw}


func _init() -> void:
	kind = Kind.PAD
	pad = -97


static func record(d: InputDevice, yaw: float) -> Dictionary:
	var h := []
	var jp := []
	var rh := []
	var rp := []
	for a in InputDevice.all_actions():
		if d.held(a):
			h.append(a)
		if d.just_pressed(a):
			jp.append(a)
	for a in WheelInput.ACTIONS:
		if d.rim_held(a):
			rh.append(a)
		if d.rim_pressed(a):
			rp.append(a)
	return {"m": d.move(), "h": h, "jp": jp, "y": yaw, "th": d.throttle(), "br": d.brake(), "st": d.steer(),
		"cl": d.clutch(), "wg": d.gate(), "rh": rh, "rp": rp}


func label() -> String:
	return "Recorded tick"


func poll() -> void:
	pass


func held(action: String) -> bool:
	return (rec.get("h", []) as Array).has(action)


func just_pressed(action: String) -> bool:
	return (rec.get("jp", []) as Array).has(action)


## The part of those that came from the racing wheel.
func rim_held(action: String) -> bool:
	return (rec.get("rh", []) as Array).has(action)


func rim_pressed(action: String) -> bool:
	return (rec.get("rp", []) as Array).has(action)


func move() -> Vector2:
	return rec.get("m", Vector2.ZERO)


func look(_delta: float) -> Vector2:
	return Vector2.ZERO


func cursor_delta(_delta: float) -> Vector2:
	return Vector2.ZERO


func throttle() -> float:
	return float(rec.get("th", 0.0))


func brake() -> float:
	return float(rec.get("br", 0.0))


func steer() -> float:
	return float(rec.get("st", 0.0))


## The racing wheel's clutch pedal (-1 = none: automatic) and H-shifter (WheelInput.NO_GATE = none).
func clutch() -> float:
	return float(rec.get("cl", -1.0))


func gate() -> int:
	return int(rec.get("wg", WheelInput.NO_GATE))


func gate_clutch() -> float:
	return float(rec.get("wc", -1.0))
