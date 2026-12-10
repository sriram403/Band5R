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
	for a in InputDevice.all_actions():
		if d.held(a):
			h.append(a)
		if d.just_pressed(a):
			jp.append(a)
	return {"m": d.move(), "h": h, "jp": jp, "y": yaw, "th": d.throttle(), "br": d.brake(), "st": d.steer()}


func label() -> String:
	return "Recorded tick"


func poll() -> void:
	pass


func held(action: String) -> bool:
	return (rec.get("h", []) as Array).has(action)


func just_pressed(action: String) -> bool:
	return (rec.get("jp", []) as Array).has(action)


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
