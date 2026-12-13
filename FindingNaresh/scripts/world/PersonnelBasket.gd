extends Node3D
## Harbour signal tower. Riders sit either side of the clear centre aisle.

const LOW := 0.2
const HIGH := 7.2
const SPEED := (HIGH - LOW) / 4.0
const DWELL := 1.2
const SIDE := 0.98
var _car := Node3D.new()
var _ropes: Array[Node3D] = []
var _front := Node3D.new()
var _back := Node3D.new()
var _places := {}
var _target := LOW
var _wait := 0.0


func _init() -> void:
	var steel := ToonMat.make(Color("253849"))
	var paint := ToonMat.make(Color("ffb42e"))
	var teal := ToonMat.make(Color("197687"))
	var red := ToonMat.make(Color("bd4932"))
	# A fixed signal deck north of the travelling basket.
	add_child(Build.solid_box(Vector3(4, 0.28, 2.6), teal, Vector3(0, HIGH - 0.14, -2.32)))
	add_child(Build.box(Vector3(4, 0.52, 0.12), steel, Vector3(0, HIGH - 0.29, -1.01)))
	add_child(Build.label3d("HARBOUR   /   SIGNAL", Vector3(0, HIGH - 0.28, -0.94), Vector3.ZERO, 0.29))
	add_child(Build.box(Vector3(4.1, 0.32, 0.42), paint, Vector3(0, 10, 0)))
	for sign_x in [-1, 1]:
		var x: float = sign_x * 1.83
		for z in [0.0, -3.48]:
			add_child(Build.solid_box(Vector3(0.24, 10, 0.24), steel, Vector3(x, 5, z)))
		add_child(Build.box(Vector3(0.18, 0.27, 3.7), steel, Vector3(x, 9.95, -1.74)))
		add_child(Build.box(Vector3(0.09, 0.09, 3.4), paint, Vector3(x, HIGH + 1, -1.8)))
		add_child(Build.cyl(0.21, 0.36, red, Vector3(x, 10.28, -3.48)))
		add_child(Build.cyl(0.25, 0.22, steel, Vector3(sign_x * 1.48, 9.8, 0), Vector3(0, 0, 90)))
		var rope := Build.cyl(0.034, 1, steel, Vector3(sign_x * 1.48, 0, 0))
		add_child(rope)
		_ropes.append(rope)
	for h in [0.5, 1.0]:
		add_child(Build.box(Vector3(3.7, 0.09, 0.09), paint, Vector3(0, HIGH + h, -3.48)))
	add_child(_car)
	_car.add_child(Build.box(Vector3(3.16, 0.2, 1.94), teal, Vector3(0, -0.1, 0)))
	_car.add_child(_front)
	_car.add_child(_back)
	for sign_x in [-1, 1]:
		var x: float = sign_x * 1.48
		_car.add_child(Build.box(Vector3(0.12, 1.96, 0.12), paint, Vector3(x, 0.98, 0)))
		_car.add_child(Build.box(Vector3(0.83, 0.12, 0.53), steel, Vector3(sign_x * SIDE, 0.43, 0.35)))
		_car.add_child(Build.box(Vector3(0.83, 0.82, 0.12), teal, Vector3(sign_x * SIDE, 0.66, 0.63)))
		for z in [-0.91, 0.91]:
			_car.add_child(Build.box(Vector3(0.1, 1.1, 0.1), paint, Vector3(x, 0.55, z)))
		for h in [0.52, 1.04]:
			_car.add_child(Build.box(Vector3(0.1, 0.09, 1.88), paint, Vector3(x, h, 0)))
			_car.add_child(Build.box(Vector3(0.98, 0.08, 0.08), paint, Vector3(sign_x, h, -0.91)))
			_car.add_child(Build.box(Vector3(0.98, 0.08, 0.08), paint, Vector3(sign_x, h, 0.91)))
		_car.add_child(Build.box(Vector3(0.99, 0.38, 0.07), steel, Vector3(sign_x, 0.78, 0.92)))
		_car.add_child(Build.label3d("LIFT", Vector3(sign_x, 0.78, 0.96), Vector3.ZERO, 0.21))
	_front.add_child(Build.box(Vector3(1.04, 0.09, 0.09), red, Vector3(0, 0.97, -0.91)))
	_back.add_child(Build.box(Vector3(1.04, 0.09, 0.09), red, Vector3(0, 0.97, 0.91)))
	var entry := Build.interact_area(Vector3(3.16, 1.7, 0.4), Vector3(0, 0.86, 0.88),
			"Board signal lift", _board)
	entry.set_meta("blocked_fn", _blocked)
	_car.add_child(entry)
	_set_height(LOW)


func drop_point() -> Vector3:
	return to_global(Vector3(0, HIGH, -2.35))


func onboard_point() -> Vector3:
	return _car.to_global(Vector3(0, 0, -0.35))


func exit_point() -> Vector3:
	return to_global(Vector3(0, 0.04, 1.9))


func at_top() -> bool:
	return is_equal_approx(_car.position.y, HIGH) and _target == HIGH


func at_bottom() -> bool:
	return is_equal_approx(_car.position.y, LOW) and _target == LOW


func riders() -> Array:
	return _places.keys()


func invite(_nz: Naresh, _dt: float) -> bool:
	return false


func _seat(side: int) -> Transform3D:
	return _car.global_transform * Transform3D(Basis.IDENTITY, Vector3(side * SIDE, 0.63, 0.34))


func _blocked(p: PlayerRig) -> String:
	if not at_bottom():
		return "Wait for the lift"
	if p.held != null or p.bench != null or p.seat != null or not p.is_on_floor():
		return "Board on foot with empty hands"
	return ""


func _board(p: PlayerRig) -> void:
	if _blocked(p) != "":
		return
	var side := -1 if to_local(p.global_position).x < 0 else 1
	if side in _places.values():
		side = -side
	_places[p] = side
	p.bench = self
	p.set_seat_body(true, _seat(side))


func ride_controls(p: PlayerRig) -> void:
	var hint := "Going up" if _target == HIGH else "Going down"
	if at_bottom() or at_top():
		hint = "Doors opening" if _wait > 0 else "[%s]  %s" % [p.dev.glyph("interact"), "Up" if at_bottom() else "Down"]
		if at_bottom():
			hint += "     [%s]  Step out" % p.dev.glyph("jump")
	if hint != p.prompt_text:
		p.prompt_text = hint
		p.prompt_changed.emit(hint)
	if p.wheel_open:
		return
	if at_bottom() and p.dev.just_pressed("jump"):
		stand(p)
	elif _wait <= 0 and (at_bottom() or at_top()) and p.dev.just_pressed("interact"):
		_target = HIGH if at_bottom() else LOW


func stand(p: PlayerRig) -> void:
	var side: int = _places[p]
	var at := exit_point() + global_basis.x * side * SIDE
	if p.global_position.distance_to(_seat(side).origin) > 2.0:
		at = p.global_position # story jump
	_places.erase(p)
	p.bench = null
	var pitch := p.pitch
	p.set_seat_body(false, Transform3D(Basis(Vector3.UP, p.yaw), at))
	p.pitch = pitch
	if _places.is_empty():
		_target = LOW


func _set_height(y: float) -> void:
	_car.position.y = y
	_front.visible = not at_top()
	_back.visible = not at_bottom()
	for rope in _ropes:
		rope.scale.y = 9.8 - (y + 1.94)
		rope.position.y = 9.8 - rope.scale.y / 2
	for p in _places:
		p.global_position = _seat(_places[p]).origin


func _physics_process(dt: float) -> void:
	for p in riders():
		if p.global_position.distance_to(_seat(_places[p]).origin) > 2.0:
			stand(p)
	_wait = maxf(0.0, _wait - dt)
	if at_bottom() or at_top():
		return
	_set_height(move_toward(_car.position.y, _target, SPEED * dt))
	if at_bottom() or at_top():
		_wait = DWELL
		Sfx.play3d("bong", _car.global_position, -6.0)


func clear_seats() -> void:
	for p in riders():
		stand(p)
	_target = LOW
	_wait = 0
	_set_height(LOW)


func save_state() -> Dictionary:
	var sides := {}
	for p in _places:
		sides[p.index] = _places[p]
	return {"sides": sides, "height": _car.position.y, "target": _target, "wait": _wait}


func load_state(data: Dictionary, players: Array) -> void:
	_target = data.get("target", LOW)
	_wait = data.get("wait", 0.0)
	_set_height(data.get("height", LOW))
	for i in data.get("sides", {}):
		var p: PlayerRig = players[int(i)]
		var side := int(data.sides[i])
		_places[p] = side
		p.bench = self
		var view := Vector2(p.yaw, p.pitch)
		p.set_seat_body(true, _seat(side))
		p.yaw = view.x
		p.pitch = view.y
