extends Node3D

## One pull lane. The drum takes up exactly the length lost by the moving leg.
const START := 4.4
const TRAVEL := 2.75
const TYRE := 0.21
const DRUM := 0.31
const RIM := 0.28
const BEND := Vector3(RIM, 0.46, -7)
const AXLE := Vector3(0, 1.3, 0)
const HALF_DECK := 0.96

var light_cart := false
var route := PackedVector3Array() # Optional harbour cable trench, in bay space.
var route_length := 0.0
const DOCK := 0.75

class Drum extends Workable:
	var last_turn := -1
	var obstruction: Callable

	func snag(mark: float) -> String:
		return obstruction.call(mark) if obstruction.is_valid() else ""

	func can_turn(who: Node, mark: float) -> bool:
		var reason := snag(mark)
		if reason == "":
			return true
		if who.has_method("_job_failed"):
			who.call("_job_failed", reason)
		return false

	func claim_turn() -> bool:
		var frame := Engine.get_physics_frames()
		if last_turn == frame:
			return false
		last_turn = frame
		return true

	func work_by(who: Node, dt: float) -> void:
		if not is_done and can_turn(who, 1.0) and (Plant.on("workshop_double_turn") or claim_turn()):
			if obstruction.is_valid():
				dt = minf(dt, (DOCK - amount) * work_s)
			super.work_by(who, dt)


var winch := Drum.new()
var drum := Node3D.new()
var pulley := Node3D.new()
var platform := AnimatableBody3D.new()
var wheels: Array[Node3D] = []
var line: MeshInstance3D
var steel := ToonMat.make(Color("273747"))
var teal := ToonMat.make(Color("138b93"))
var yellow := ToonMat.make(Color("ffb421"))
var rubber := ToonMat.make(Color("191f27"))
var rope := ToonMat.make(Color("ec5224"))


func _ready() -> void:
	winch.add_to_group("workshop_drum")
	if light_cart:
		teal = ToonMat.make(Color("ac4829"))
	_build_winch()
	if route.is_empty():
		_build_pulley()
	else:
		_build_track()
	_build_platform()
	winch.on_amount = _pull
	_fit_stops()
	_pull(0.0)


func _fit_stops() -> void:
	var title := "Fish boxes   350 kg" if light_cart else "Axle trolley   4 t"
	winch.label = "box winch" if light_cart else "axle winch"
	winch.stand = Vector3(-0.94, -AXLE.y, 0.62)
	if Plant.on("workshop_wrong_side"):
		winch.stand.x = 0.94
	add_child(Build.box(Vector3(1.26, 0.56, 0.13), steel, Vector3(0, 0.61, 0.38)))
	add_child(Build.label3d(title, Vector3(0, 0.78, 0.46), Vector3.ZERO, 0.105))
	preload("res://scripts/world/WorkshopStop.gd").fit(winch, Vector3(0, 0.52, 0.52), teal)
	platform.add_child(Build.label3d(title, Vector3(0, 0.51, 0.76), Vector3.ZERO, 0.12))
	for i in (2 if route.is_empty() else 0):
		var x := START - TRAVEL * (0.4 if i == 0 else 0.75)
		add_child(Build.box(Vector3(0.08, 0.02, 2.2), yellow, Vector3(x, 0.012, BEND.z - RIM)))
		add_child(Build.label3d("I" if i == 0 else "II", Vector3(x, 0.03, -5.85), Vector3(-90, 0, 0), 0.46))
	platform.add_child(Build.box(Vector3(0.08, 0.34, 0.04), yellow, Vector3(0, 0.26, 0.76)))
	if light_cart:
		for side in [-1, 1]:
			platform.add_child(Build.box(Vector3(1.8, 0.16, 0.12), teal, Vector3(0, 0.71, side * 0.65)))
	else:
		for side in [-1, 1]:
			var offset := 0.46 if route.is_empty() else 0.86
			platform.add_child(Build.box(Vector3(0.18, 0.22, 1.28), rubber, Vector3(side * offset, 0.74, 0)))
	if not route.is_empty():
		return
	# Paying out the drum lets the return spring draw the trolley back.
	add_child(Build.solid_box(Vector3(0.54, 0.86, 0.62), steel, Vector3(5.85, 0.43, BEND.z - RIM)))
	add_child(Build.label3d("RETURN", Vector3(5.85, 0.6, BEND.z - RIM + 0.32), Vector3.ZERO, 0.1))
	add_child(Build.box(Vector3(1, 0.04, 0.04), rubber, Vector3.ZERO, Vector3.ZERO, "ReturnLine"))


func _build_winch() -> void:
	winch.name = "Winch"
	winch.kind = "work"
	winch.label = "winch"
	winch.verb = "turn"
	winch.work_s = 6.0
	if not route.is_empty():
		winch.work_s = 15.0
		winch.set_meta("blocked_fn", func() -> String:
			return "At II" if winch.is_done else winch.snag(1.0))
	winch.position = AXLE
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.1, 1.8, 0.8)
	shape.shape = box
	shape.position.y = -0.4
	winch.add_child(shape)
	winch.add_child(Build.box(Vector3(0.95, 0.12, 0.85), steel, Vector3(0, -1.24, 0)))
	for side in [-1, 1]:
		winch.add_child(Build.box(Vector3(0.1, 1.33, 0.36), teal, Vector3(side * 0.32, -0.52, 0)))
		drum.add_child(Build.cyl(0.37, 0.05, steel, Vector3(side * 0.24, 0, 0), Vector3(0, 0, 90)))
	drum.add_child(Build.cyl(DRUM, 0.45, rope, Vector3.ZERO, Vector3(0, 0, 90)))
	for i in 4:
		drum.add_child(Build.cyl(DRUM + 0.007, 0.016, steel, Vector3(i * 0.09 - 0.135, 0, 0), Vector3(0, 0, 90)))
	drum.add_child(Build.cyl(0.07, 0.86, steel, Vector3.ZERO, Vector3(0, 0, 90)))
	drum.add_child(Build.box(Vector3(0.07, 0.49, 0.08), yellow, Vector3(-0.43, 0.18, 0)))
	drum.add_child(Build.cyl(0.06, 0.28, yellow, Vector3(-0.55, 0.39, 0), Vector3(0, 0, 90)))
	winch.add_child(drum)
	add_child(winch)


func _build_pulley() -> void:
	add_child(Build.solid_cyl(0.22, 0.37, steel, Vector3(RIM, 0.185, BEND.z)))
	pulley.position = BEND
	for side in [-1, 1]:
		pulley.add_child(Build.cyl(0.32, 0.05, yellow, Vector3(0, side * 0.075, 0)))
	pulley.add_child(Build.cyl(RIM, 0.11, steel))
	pulley.add_child(Build.cyl(0.09, 0.26, steel))
	pulley.add_child(Build.box(Vector3(0.16, 0.015, 0.05), steel, Vector3(0.18, 0.105, 0)))
	add_child(pulley)
	# The fixed leg feeds the underside of the drum. Wrap around the far quarter.
	var entry := BEND + Vector3.LEFT * RIM
	var feed := AXLE + Vector3.DOWN * DRUM
	var cable := Build.box(Vector3(0.055, 0.055, entry.distance_to(feed)), rope, (entry + feed) / 2)
	cable.look_at_from_position(cable.position, entry)
	add_child(cable)
	for i in 8:
		var angle := (i + 0.5) * PI / 16
		var point := BEND + Vector3(-cos(angle), 0, -sin(angle)) * RIM
		add_child(Build.box(Vector3(0.055, 0.055, 0.06), rope, point, Vector3(0, -rad_to_deg(angle), 0)))
	line = Build.box(Vector3(1, 0.055, 0.055), rope)
	add_child(line)


func _build_platform() -> void:
	platform.name = "Platform"
	platform.position = Vector3(START, 0, BEND.z - RIM)
	if not route.is_empty():
		platform.sync_to_physics = false
		platform.transform = _track_pose(0.0)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2 * HALF_DECK, 0.6, 1.46)
	shape.shape = box
	shape.position.y = 0.3
	platform.add_child(shape)
	platform.add_child(Build.box(Vector3(2 * HALF_DECK, 0.2, 1.46), teal, Vector3(0, 0.5, 0)))
	for i in 6:
		platform.add_child(Build.box(Vector3(0.3, 0.035, 1.4), steel, Vector3((i - 2.5) * 0.32, 0.61, 0)))
	for side in [-1, 1]:
		platform.add_child(Build.box(Vector3(0.18, 0.2, 1.48), yellow, Vector3(side * 0.86, 0.5, 0)))
		for end in [-1, 1]:
			var wheel := Node3D.new()
			wheel.position = Vector3(end * 0.65, TYRE, side * 0.62)
			wheel.add_child(Build.cyl(TYRE, 0.16, rubber, Vector3.ZERO, Vector3(90, 0, 0)))
			wheel.add_child(Build.cyl(0.08, 0.18, steel, Vector3.ZERO, Vector3(90, 0, 0)))
			wheel.add_child(Build.box(Vector3(0.14, 0.045, 0.02), yellow, Vector3(0.09, 0, side * 0.1)))
			platform.add_child(wheel)
			wheels.append(wheel)
	add_child(platform)


func _pull(amount: float) -> void:
	if not route.is_empty():
		winch.is_done = amount >= DOCK - 0.00001
		_roll(amount)
		return
	var distance := TRAVEL * amount
	var start := START - distance + HALF_DECK
	$ReturnLine.scale.x = 5.58 - start
	$ReturnLine.position = Vector3((start + 5.58) * 0.5, BEND.y, BEND.z - RIM)
	platform.position.x = START - distance
	drum.rotation.x = -distance / DRUM
	pulley.rotation.y = distance / RIM
	for wheel in wheels:
		wheel.rotation.z = distance / TYRE
	var end := START - distance - HALF_DECK
	line.scale.x = end - BEND.x
	line.position = Vector3((end + BEND.x) / 2, BEND.y, BEND.z - RIM)


func _build_track() -> void:
	# A continuous cable in a shallow channel. The trolley grips the moving
	# strand underneath and releases it when the load settles on the pads.
	var feed := AXLE + Vector3.DOWN * DRUM
	var entry := route[0] + Vector3.UP * 0.18
	var cable := Build.box(Vector3(0.055, 0.055, entry.distance_to(feed)), rope, (entry + feed) / 2)
	cable.look_at_from_position(cable.position, entry)
	add_child(cable)
	pulley.position = entry
	pulley.add_child(Build.cyl(0.09, 0.18, steel, Vector3.DOWN * 0.09))
	pulley.add_child(Build.cyl(RIM, 0.15, yellow))
	pulley.add_child(Build.box(Vector3(0.45, 0.03, 0.05), steel, Vector3.UP * 0.08))
	add_child(pulley)
	for i in range(1, route.size()):
		var a := route[i - 1]
		var b := route[i]
		var length := a.distance_to(b)
		if i > 1:
			route_length += length
		if light_cart and i > 3:
			continue # common channel beyond the junction
		var channel := Build.box(Vector3(0.26, 0.04, length), steel, (a + b) / 2 + Vector3.UP * 0.02)
		channel.look_at_from_position(channel.position, b + Vector3.UP * 0.02)
		add_child(channel)
		channel.add_child(Build.box(Vector3(0.05, 0.04, length), rope, Vector3.UP * 0.03))
		add_child(Build.cyl(0.18, 0.08, yellow, b + Vector3.UP * 0.04))
	var mark := _track_pose(route_length * 0.4 / DOCK).origin
	add_child(Build.box(Vector3(2.5, 0.025, 0.12), yellow, mark + Vector3.UP * 0.02))
	add_child(Build.label3d("I", mark + Vector3(1.35, 0.05, 0), Vector3(-90, 0, 0), 0.42))


func _track_pose(distance: float) -> Transform3D:
	for i in range(2, route.size()):
		var leg := route[i] - route[i - 1]
		var span := leg.length()
		if distance <= span or i == route.size() - 1:
			var yaw := atan2(leg.z, -leg.x)
			# Swivel into each bend over the last metre.
			if i + 1 < route.size():
				var next := route[i + 1] - route[i]
				yaw = lerp_angle(yaw, atan2(next.z, -next.x), smoothstep(span - 1.0, span, distance))
			return Transform3D(Basis(Vector3.UP, yaw), route[i - 1] + leg.limit_length(distance))
		distance -= span
	return Transform3D.IDENTITY


func _roll(amount: float) -> void:
	var distance := route_length * amount / DOCK
	platform.transform = _track_pose(distance)
	drum.rotation.x = -distance / DRUM
	pulley.rotation.y = distance / RIM
	for wheel in wheels:
		wheel.rotation.z = distance / TYRE


func remaining() -> float:
	return route_length * (1.0 - winch.amount / DOCK)
