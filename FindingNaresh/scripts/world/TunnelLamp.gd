extends Node3D

## Chain-driven inspection light. Travel follows the actual gallery floor.
const TOP_SPEED := 6.0
const BRAKE := 12.0
const RATTLE := 0.35
const POOL := 3.0
const OFFSET := RailTunnel.IN_W + RailTunnel.WALL + RailTunnel.GAL_W * 0.5
const BRASS := Color(0.86, 0.59, 0.22)

var travel := 0.0
var speed := 0.0
var floor_at := Vector3.ZERO
var _rt: RailTunnel
var _track := Curve3D.new()
var _wheel := Node3D.new()
var _cart := Node3D.new()
var _pointer: MeshInstance3D
var _drive := 0
var _until_rattle := 0.0


func setup(rt: RailTunnel, b) -> void:
	_rt = rt
	var steel := ToonMat.make(Color(0.34, 0.36, 0.36), 0.003)
	var brass := ToonMat.make(BRASS, 0.004, 0.8, BRASS * 0.17)
	var first := int(rt.doors[0]) + 3
	var last := int(rt.doors[1]) - 3
	for i in range(first, last + 1):
		var point := rt.road.point(i) + rt.road.right(i) * OFFSET
		if i > first:
			var prev := _track.get_point_position(i - first - 1)
			var cable := Build.box(Vector3(0.038, 0.038, prev.distance_to(point) + 0.01), steel)
			cable.transform = Transform3D(Basis.looking_at(point - prev), (point + prev) * 0.5 + Vector3.UP * 2.79)
			add_child(cable)
		_track.add_point(point)
		if i == first or i == last:
			add_child(Build.box(Vector3(0.2, 0.28, 0.19), steel, point + Vector3.UP * 2.87))

	add_child(_cart)
	_cart.add_child(Build.box(Vector3(0.2, 0.17, 0.44), brass, Vector3.UP * 2.79))
	_cart.add_child(Build.cyl(0.045, 0.15, steel, Vector3.UP * 2.64))
	_cart.add_child(Build.cone(0.28, 0.17, brass, Vector3.UP * 2.5))
	_cart.add_child(Build.sphere(0.13, ToonMat.flat(Color(1, 0.95, 0.75)), Vector3.UP * 2.4))
	var light := SpotLight3D.new()
	light.position.y = 2.25
	light.rotation_degrees.x = -90
	light.light_color = Color(1, 0.88, 0.64)
	light.light_energy = 12.0
	light.spot_range = 4.6
	light.spot_angle = 60
	light.shadow_enabled = true
	_cart.add_child(light)
	_build_wheel(b, steel, brass)
	load_state({})


func _build_wheel(b, steel: Material, brass: Material) -> void:
	var road := _rt.road
	var idx := _rt.gate_i - RailTunnel.DOOR_OUT / 2
	var r := road.right(idx)
	var at := road.point(idx) + r * RailTunnel.IN_W + road.forward(idx) * 1.6
	var mount := Node3D.new()
	mount.transform = Transform3D(Basis.looking_at(r), at)
	add_child(mount)
	b.poi["lamp_stand"] = at - r * 1.65
	mount.add_child(Build.solid_box(Vector3(1.56, 0.92, 0.24), steel, Vector3(0, 0.76, 0.11)))
	mount.add_child(Build.cyl(0.09, 0.22, steel, Vector3(0, 0.85, 0.28), Vector3(90, 0, 0)))
	# Drive shaft rises at the side to keep the view above the rim clear.
	mount.add_child(Build.cyl(0.035, 1.64, brass, Vector3(0.74, 1.97, 0.07)))
	mount.add_child(Build.cyl(0.035, OFFSET - RailTunnel.IN_W + 0.07, brass,
			Vector3(0.74, 2.79, (RailTunnel.IN_W - OFFSET + 0.07) * 0.5), Vector3(90, 0, 0)))
	mount.add_child(_wheel)
	_wheel.position = Vector3(0, 0.85, 0.37)
	var dial_light := OmniLight3D.new()
	dial_light.position = Vector3(0, 1.15, 0.73)
	dial_light.omni_range = 1.1
	dial_light.light_color = Color(1, 0.88, 0.64)
	mount.add_child(dial_light)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.295
	ring.outer_radius = 0.35
	_wheel.add_child(Build.node(ring, brass, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)))
	for i in 3:
		_wheel.add_child(Build.box(Vector3(0.635, 0.035, 0.04), brass, Vector3.ZERO, Vector3(0, 0, 60 * i)))
	_wheel.add_child(Build.cyl(0.04, 0.16, steel, Vector3(0.32, 0, 0.08), Vector3(90, 0, 0)))
	mount.add_child(Build.label3d("INSPECTION LAMP", Vector3(0, 0.45, 0.24), Vector3.ZERO, 0.115))
	# A travelling pointer lets the operator follow it beyond the next pier.
	mount.add_child(Build.box(Vector3(1.38, 0.02, 0.01), brass, Vector3(0, 0.34, 0.24)))
	_pointer = Build.box(Vector3(0.045, 0.075, 0.02), ToonMat.flat(Color.WHITE), Vector3(0, 0.34, 0.26))
	mount.add_child(_pointer)
	for direction in [-1, 1]:
		var dest := "EXIT" if direction > 0 else "ENTRY"
		var x := -float(direction)
		mount.add_child(Build.label3d(dest, Vector3(0.55 * x, 0.85, 0.24), Vector3.ZERO, 0.12))
		var target := Vector3(0.36 * x, 0.85, 0.41)
		var area := Build.interact_area(Vector3(0.77, 0.74, 0.26), Vector3(0.385 * x, 0.85, 0.4),
				"Hold to wind lamp toward " + dest.to_lower(), Callable(), dest)
		area.set_meta("hold_fn", _turn.bind(direction))
		area.set_meta("blocked_fn", func(player: PlayerRig) -> String:
			return "" if mount.to_local(player.global_position).z > 0.0 and player.seat == null else "Use from the road on foot")
		mount.add_child(area)
		b.poi["lamp_far" if direction > 0 else "lamp_near"] = mount.transform * target


func _turn(player: PlayerRig, _dt: float, direction: int) -> void:
	if player.seat == null and player.bench == null:
		_drive += direction


func _physics_process(delta: float) -> void:
	if _rt == null or (_drive == 0 and speed == 0.0):
		return
	speed = move_toward(speed, signi(_drive) * TOP_SPEED, BRAKE * delta)
	_drive = 0
	var limit := _track.get_baked_length()
	travel = clampf(travel + speed * delta, 0.0, limit)
	_pose()
	if travel == 0.0 or travel == limit:
		speed = 0.0
	if speed == 0.0:
		_until_rattle = 0.0
		return
	_until_rattle -= delta
	if _until_rattle <= 0.0:
		_until_rattle += RATTLE
		_rt.lure(floor_at, "lamp")
		Sfx.play3d("hit_metal", floor_at + Vector3.UP * 2.79, -2.0, 0.12, 1.3)
		Sfx.play3d("click", _wheel.global_position, -8.0)


func _pose() -> void:
	floor_at = _track.sample_baked(travel)
	_cart.position = floor_at
	_wheel.rotation.z = travel
	_pointer.position.x = lerpf(0.68, -0.68, travel / _track.get_baked_length())


func lights_player(pos: Vector3) -> bool:
	var diff := pos - floor_at
	if absf(diff.y) > 2.0 or Vector2(diff.x, diff.z).length_squared() > POOL * POOL:
		return false
	var i := int(_rt.road.nearest(pos.x, pos.z)["index"])
	var lateral := (pos - _rt.road.point(i)).dot(_rt.road.right(i))
	return absf(lateral - OFFSET) <= RailTunnel.GAL_W * 0.5


func save_state() -> Dictionary:
	return {"travel": travel, "speed": speed, "rattle": _until_rattle}


func load_state(d: Dictionary) -> void:
	_drive = 0
	travel = clampf(d.get("travel", 0.0), 0.0, _track.get_baked_length())
	speed = clampf(d.get("speed", 0.0), -TOP_SPEED, TOP_SPEED)
	_until_rattle = d.get("rattle", 0.0)
	_pose()
	reset_physics_interpolation()
