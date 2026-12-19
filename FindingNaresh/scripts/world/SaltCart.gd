extends Node3D
## Salt works windbreak. SaltPans owns the rail position and wind.

const FOOT := Vector3(-0.65, 0.35, 0)
const BRAKE := 16.0
var opened := false
var released := false
var rider: PlayerRig
var speed := 0.0
var _opener := -2 # Naresh has index -1
var _screen: StaticBody3D
var _pin: MeshInstance3D
var _lever := Node3D.new()
var _ribbons: Array[Node3D] = []
var _push_ready := false
var _leaving := false
var _at_end := false


func _init() -> void:
	var steel := ToonMat.make(Color("253849"))
	var paint := ToonMat.make(Color("197687"))
	var cloth := ToonMat.make(Color("cfb77d"))
	var signal_red := ToonMat.make(Color("cf412c"))
	var yellow := ToonMat.make(Color("ffb42e"))
	add_child(Build.box(Vector3(0.35, 0.16, 14), steel, Vector3(0, 0.25, 0)))
	for z in [-6.9, 0.0, 6.9]:
		add_child(Build.box(Vector3(0.14, 4.65, 0.12), paint, Vector3(0, 2.52, z)))
		for side in [-0.42, 0.42]:
			add_child(Build.cyl(0.18, 0.12, steel, Vector3(side, 0.225, z), Vector3(0, 0, 90)))
		add_child(Build.cyl(0.06, 0.84, steel, Vector3(0, 0.225, z), Vector3(0, 0, 90)))
		var ribbon := Node3D.new()
		add_child(ribbon)
		ribbon.position = Vector3(-0.1, 4.76, z)
		if z < 0:
			# Stand the lead streamer out from the cloth, in the driver's sightline.
			add_child(Build.box(Vector3(1.5, 0.06, 0.06), paint, Vector3(-0.75, 2.45, z)))
			ribbon.position = Vector3(-1.5, 2.45, z)
			ribbon.scale = Vector3(2, 1.5, 1.35)
		ribbon.add_child(Build.box(Vector3(0.05, 0.17, 1.32), signal_red, Vector3(0, 0, -0.66)))
		ribbon.add_child(Build.box(Vector3(0.06, 0.18, 0.32), yellow, Vector3(0, 0, -1.13)))
		_ribbons.append(ribbon)
	_screen = Build.solid_box(Vector3(0.09, 4.5, 14), cloth, Vector3(0, 2.35, 0))
	add_child(_screen)
	_screen.add_child(Build.box(Vector3(0.1, 0.34, 14), paint, Vector3(0, 1.85, 0)))
	add_child(Build.box(Vector3(1.1, 0.14, 1.86), paint, Vector3(-0.55, 0.28, 0)))
	add_child(Build.box(Vector3(0.55, 0.41, 0.42), steel, FOOT + Vector3.UP * 0.2))
	add_child(Build.box(Vector3(0.64, 0.1, 0.5), yellow, FOOT + Vector3.UP * 0.43))
	add_child(_lever)
	_lever.position = Vector3(-0.29, 0.38, -0.74)
	_lever.add_child(Build.cyl(0.045, 0.71, steel, Vector3(0, 0.35, 0)))
	_lever.add_child(Build.cyl(0.067, 0.36, signal_red, Vector3(-0.12, 0.72, 0), Vector3(0, 0, 90)))
	_pin = Build.cyl(0.07, 0.75, yellow, Vector3(-0.24, 0.48, 0.72))
	add_child(_pin)
	add_child(Build.box(Vector3(0.12, 0.48, 2.7), paint, Vector3(-0.14, 1.98, 0)))
	add_child(Build.label3d("SALT WORKS   /   BRAKE", Vector3(-0.21, 1.98, 0), Vector3(0, -90, 0), 0.19))
	var area := Build.interact_area(Vector3(1.1, 2.1, 2.4), Vector3(-0.57, 1.06, 0), "Windbreak", _use)
	area.set_meta("blocked_fn", _blocked)
	area.set_meta("prompt_fn", _prompt)
	add_child(area)
	_show_setup()


func _show_setup() -> void:
	# Bundled cloth stays on the bottom rail until someone raises it.
	var height := 4.5 if opened else 0.4
	_screen.position.y = 0.1 + 0.5 * height
	# Only scale the visible mesh. Physics needs an unscaled box.
	(_screen.get_child(0) as MeshInstance3D).scale.y = height / 4.5
	var collider := _screen.get_child(1) as CollisionShape3D
	(collider.shape as BoxShape3D).size = Vector3(0.09, height, 14)
	(_screen.get_child(2) as MeshInstance3D).visible = opened
	_pin.position.y = 0.95 if released else 0.48


func _naresh() -> Naresh:
	return get_tree().get_first_node_in_group("naresh") as Naresh


func nz_point() -> Vector3:
	return to_global(FOOT)


func exit_point() -> Vector3:
	# Try beside the footboard, then along the sheltered side past a parked van.
	var q := PhysicsShapeQueryParameters3D.new()
	var body := CapsuleShape3D.new()
	body.radius = 0.36
	body.height = PlayerRig.STAND_HEIGHT
	q.shape = body
	q.collision_mask = 1 | 8 | 64
	var space := get_world_3d().direct_space_state
	for offset in [Vector2(-1.48, 0), Vector2(-1.48, 1.4), Vector2(-1.48, -1.4),
			Vector2(-0.62, 1.1), Vector2(-0.62, -1.1), Vector2(-0.62, 1.6)]:
		var at := to_global(Vector3(offset.x, 0.1, offset.y))
		q.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * body.height * 0.5)
		if space.intersect_shape(q, 1).is_empty():
			return at
	return to_global(Vector3(-0.62, 0.15, 1.6))


func _setup_job(who: int) -> bool:
	if released or who == _opener:
		return false
	if not opened:
		opened = true
		_opener = who
	else:
		released = true
	_show_setup()
	Sfx.play3d("stone_button_click", nz_point(), 0.0)
	return true


func nz_help(nz: Naresh) -> bool:
	return nz.global_position.distance_to(nz_point()) <= 2.25 and _setup_job(nz.index)


func invite(_nz: Naresh, _dt: float) -> bool:
	return false


func _blocked(p: PlayerRig) -> String:
	if p.bench != null or p.held != null or p.seat != null or not p.is_on_floor():
		return "Stand beside the windbreak with empty hands"
	if _at_end:
		return "Broken rails ahead"
	if not released and _opener == p.index:
		return "Someone else must pull the pin"
	if rider != null:
		return "Brake seat taken"
	if speed > 0.0:
		return "Wait for the windbreak to stop"
	return ""


func _prompt(_p: PlayerRig) -> String:
	if not opened:
		return "Unfold windbreak"
	if not released:
		return "Pull the locking pin"
	var nz := _naresh()
	return "Ask Naresh to step off" if nz != null and nz.salt_riding else "Board windbreak"


func _use(p: PlayerRig) -> void:
	if _blocked(p) != "":
		return
	if not released:
		_setup_job(p.index)
		return
	var nz := _naresh()
	if nz != null and nz.salt_riding:
		nz.salt_leave()
		return
	_board(p)


func _seat() -> Transform3D:
	return global_transform * Transform3D(Basis.IDENTITY, FOOT + Vector3.UP * 0.63)


func _board(p: PlayerRig) -> void:
	_push_ready = false # the boarding press must not also push
	_leaving = false
	rider = p
	p.bench = self
	p.set_seat_body(true, _seat())


func ride_controls(p: PlayerRig) -> void:
	if not p.wheel_open and p.dev.just_pressed("jump"):
		if speed == 0.0:
			stand(p)
			return
		_leaving = true
	var hint := "Hold [%s] coast   [%s] push   [%s] step off" % [
		p.dev.glyph("fwd"), p.dev.glyph("interact"), p.dev.glyph("jump")]
	if _at_end:
		hint = "Broken rails   [%s] step off" % p.dev.glyph("jump")
	if _leaving:
		hint = "Braking"
	if hint != p.prompt_text:
		p.prompt_text = hint
		p.prompt_changed.emit(hint)


func stand(p: PlayerRig) -> void:
	if rider != p:
		return
	rider = null
	p.bench = null
	var at := p.global_position if p.global_position.distance_to(_seat().origin) > 2.0 else exit_point()
	var pitch := p.pitch
	p.set_seat_body(false, Transform3D(Basis(Vector3.UP, p.yaw), at))
	p.pitch = pitch


func sync_rider() -> void:
	if rider != null:
		rider.global_position = _seat().origin
	var nz := _naresh()
	if nz != null and nz.salt_riding:
		nz.global_position = nz_point()


func tick(delta: float, wind: float, remaining: float) -> float:
	if rider != null and rider.global_position.distance_to(_seat().origin) > 2.0:
		stand(rider) # story jump
	var nz := _naresh()
	var coast := nz != null and nz.salt_duty(self, delta) and nz.salt_riding
	var push := false
	if rider != null:
		var ready := not _leaving and not rider.wheel_open and not rider.plan_open and not rider.journal_open
		if not Plant.on("salt_phone"):
			ready = ready and not rider.phone_open and not rider.map_open
		if not ready:
			_push_ready = false
		elif not rider.dev.held("interact"):
			_push_ready = true
		coast = ready and rider.movement_input().y > 0.2
		push = ready and _push_ready and rider.dev.held("interact")
	var rolling := released and remaining > 0.0 and (coast or push)
	var target := maxf(12.0 * wind, 3.0 if push else 0.0) if rolling else 0.0
	speed = move_toward(speed, target, delta * (4.0 if rolling else BRAKE))
	var distance := minf(remaining, speed * delta)
	_at_end = distance >= remaining
	if _at_end:
		speed = 0.0
	_lever.rotation.x = 0.62 if rolling and not _at_end else 0.0
	for ribbon in _ribbons:
		ribbon.rotation.x = lerpf(-1.48, -0.07, wind)
	if _leaving and rider != null and speed == 0.0:
		stand(rider)
	return distance


func clear_seats() -> void:
	if rider != null:
		stand(rider)
	var nz := _naresh()
	if nz != null and nz.salt_riding:
		nz.salt_leave()
	speed = 0.0


func save_state() -> Dictionary:
	return {"opened": opened, "released": released, "opener": _opener,
		"rider": rider.index if rider != null else -1, "speed": speed, "end": _at_end}


func load_state(data: Dictionary, players: Array) -> void:
	if rider != null:
		stand(rider)
	opened = data.get("opened", false)
	released = data.get("released", false)
	_opener = data.get("opener", -2)
	speed = data.get("speed", 0.0)
	_at_end = data.get("end", false)
	_lever.rotation.x = 0.0
	_show_setup()
	var i := int(data.get("rider", -1))
	if i >= 0 and i < players.size():
		var p: PlayerRig = players[i]
		var view := Vector2(p.yaw, p.pitch)
		_board(p)
		p.yaw = view.x
		p.pitch = view.y
