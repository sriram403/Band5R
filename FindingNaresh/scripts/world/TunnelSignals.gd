extends Node3D

## A mechanical selector and one spring-loaded striker. The handle remembers
## its position whoever touches it. A strike samples the handle at that instant.
var tunnel: RailTunnel
var far_selected := false
var strikes := 0
var last_far := false
var selector: Node3D
var striker: Node3D
var _bells: Array[Node3D] = []
var _targets: Array[Vector3] = []
var _players: Array[AudioStreamPlayer3D] = []
var _swing := [0.0, 0.0]
var _stroke := 0.0
var _steel := ToonMat.make(Color("42403d"), 0.006)
var _brass := ToonMat.make(Color("ae8951"), 0.004, 0.6, Color("392c12"))
var _ivory := ToonMat.make(Color("ede6ce"), 0.002, 0.9, Color("504a39"))


func setup(rt: RailTunnel, b) -> void:
	tunnel = rt
	add_to_group("tunnel_signals")
	var i := rt.gate_i - 6
	var r := rt.road.right(i)
	# Local +Z faces traffic, +X points back to the entrance.
	# World assembly precedes tree entry. Keep the road's world coordinates
	# in the builder's frame and convert child poses locally throughout.
	transform = Transform3D(Basis.looking_at(r), _wall(i, 1.34))
	add_child(Build.solid_box(Vector3(1.54, 0.84, 0.34), _steel, Vector3(0, 0, -0.17)))
	add_child(Build.label3d("FAR", Vector3(-0.51, 0.265, 0.015), Vector3.ZERO, 0.105))
	add_child(Build.label3d("NEAR", Vector3(-0.11, 0.265, 0.015), Vector3.ZERO, 0.105))
	add_child(Build.label3d("STRIKE", Vector3(0.42, 0.26, 0.015), Vector3.ZERO, 0.105))
	var area := Build.interact_area(Vector3(0.82, 0.77, 0.23), Vector3(-0.31, -0.025, 0.1),
		"Select", _toggle, "Selector")
	area.set_meta("prompt_fn", func(_p): return "Select near bell" if far_selected else "Select far bell")
	add_child(area)
	# Rotate the lever alone so its hit area stays put.
	selector = Node3D.new()
	area.add_child(selector)
	selector.add_child(Build.cyl(0.1, 0.12, _brass, Vector3(0, 0, -0.04), Vector3(90, 0, 0)))
	selector.add_child(Build.box(Vector3(0.06, 0.24, 0.06), _ivory, Vector3(0, 0.12, 0.025)))
	selector.add_child(Build.sphere(0.065, _brass, Vector3(0, 0.24, 0.025)))
	var button := Build.interact_area(Vector3(0.58, 0.77, 0.23), Vector3(0.42, -0.025, 0.1),
		"Strike", _press, "Striker")
	button.set_meta("prompt_fn", func(_p): return "Strike far bell" if far_selected else "Strike near bell")
	add_child(button)
	striker = Build.cyl(0.16, 0.17, _brass, Vector3.ZERO, Vector3(90, 0, 0))
	button.add_child(striker)
	b.poi["tunnel_signals"] = position
	b.poi["tunnel_selector"] = transform * area.position
	b.poi["tunnel_striker"] = Vector3.ZERO if Plant.on("tunnel_box") else transform * button.position
	_build_bell(b, i, int(rt.doors[0]) + 3, false)
	_build_bell(b, i, int(rt.doors[1]) - 3, true)
	_pose()


func _wall(i: int, height: float) -> Vector3:
	return tunnel.road.point(i) + tunnel.road.right(i) * (RailTunnel.IN_W - 0.28) + Vector3.UP * height


func _wire(a: Vector3, c: Vector3, mat: Material) -> void:
	var wire := Build.box(Vector3(0.036, 0.036, a.distance_to(c) + 0.02), mat)
	add_child(wire)
	var axis := (c - a).normalized()
	wire.transform = transform.affine_inverse() * Transform3D(Basis.looking_at(axis, Vector3.RIGHT if absf(axis.y) > 0.95 else Vector3.UP), (a + c) * 0.5)


func _build_bell(b, start: int, end: int, far: bool) -> void:
	var height := 2.85 if far else 2.66
	var mat := _ivory if far else _brass
	var step := 1 if far else -1
	var tip := transform * Vector3(-0.51 if far else -0.11, 0.41, -0.14)
	var prev := Vector3(tip.x, _wall(start, height).y, tip.z)
	_wire(tip, prev, mat)
	for i in range(start + step, end + step, step):
		var pt := _wall(i, height) + tunnel.road.right(i) * 0.14
		_wire(prev, pt, mat)
		prev = pt
	var r := tunnel.road.right(end)
	var foot := tunnel.road.point(end) + r * tunnel._off
	var hook := foot - r * 0.73 + Vector3.UP * height
	_wire(prev, hook, mat)
	_targets.append(foot)
	var bell := Node3D.new()
	add_child(bell)
	bell.transform = transform.affine_inverse() * Transform3D(Basis.looking_at(-r), hook)
	_bells.append(bell)
	bell.add_child(Build.cyl(0.038, 0.17, _steel, Vector3(0, -0.08, 0)))
	bell.add_child(Build.dome(0.22, _brass, Vector3(0, -0.34, 0), Vector3(1, 1.25, 1)))
	bell.add_child(Build.cyl(0.25, 0.055, _brass, Vector3(0, -0.35, 0)))
	bell.add_child(Build.sphere(0.072, _ivory, Vector3(0, -0.42, 0)))
	b.poi["bell_far" if far else "bell_near"] = foot
	# The ordinary one-shot helper stops at 60 m. Both bells carry along
	# the entire 120 m gallery, with a fixed octave between them.
	var audio := AudioStreamPlayer3D.new()
	bell.add_child(audio)
	var samples := Sfx.streams("bell")
	if not samples.is_empty():
		audio.stream = samples[0]
	audio.pitch_scale = 0.75 if far else 1.5
	audio.unit_size = 36.0
	audio.max_distance = 240.0
	audio.max_db = -2.0
	_players.append(audio)


func stand_point() -> Vector3:
	return transform * Vector3(0.06, -1.34, 0.85)


func _toggle(p: PlayerRig) -> void:
	_take_over(p)
	select_bell(not far_selected)


func _press(p: PlayerRig) -> void:
	_take_over(p)
	strike()


func _take_over(p: PlayerRig) -> void:
	var nz := get_tree().get_first_node_in_group("naresh") as Naresh
	if nz != null and nz.job_target == self and nz.job == "bell":
		nz.follow_quietly(p)
		nz.say("All yours!", true)


func select_bell(far: bool) -> void:
	far_selected = far
	_pose()
	Sfx.play3d("click", global_position)
	print("[signals] selected ", "far" if far else "near")


func strike() -> void:
	last_far = far_selected
	strikes += 1
	var k := int(last_far)
	_swing[k] = 2.0
	_stroke = 0.35
	_pose()
	if not Sfx.muted and _players[k].stream != null:
		_players[k].play()
	tunnel.lure(_targets[k], "bell")
	print("[signals] strike ", strikes, " ", "far" if last_far else "near")


func _physics_process(delta: float) -> void:
	if _swing[0] <= 0 and _swing[1] <= 0:
		return
	for k in 2:
		_swing[k] = maxf(0, _swing[k] - delta)
	_stroke = maxf(0, _stroke - delta)
	_pose()


func _pose() -> void:
	selector.rotation.z = 0.78 if far_selected else -0.78
	striker.position.z = -0.21 * _stroke
	for k in 2:
		_bells[k].rotation.z = sin((2.0 - _swing[k]) * 18.0) * _swing[k] * 0.3


func save_state() -> Dictionary:
	var nz := get_tree().get_first_node_in_group("naresh") as Naresh
	var order := {}
	if nz != null and nz.state == Naresh.State.JOB and nz.job_target in [self, tunnel.winch]:
		order = {"job": nz.job, "step": nz.job_step, "leader": nz.leader.index if nz.leader != null else -1}
	return {"far": far_selected, "last": last_far, "strikes": strikes, "stroke": _stroke,
		"near_swing": _swing[0], "far_swing": _swing[1], "order": order}


func load_state(d: Dictionary) -> void:
	far_selected = d.get("far", false)
	last_far = d.get("last", false)
	strikes = int(d.get("strikes", 0))
	_stroke = float(d.get("stroke", 0))
	_swing = [float(d.get("near_swing", 0)), float(d.get("far_swing", 0))]
	for audio in _players:
		audio.stop()
	_pose()
	var nz := get_tree().get_first_node_in_group("naresh") as Naresh
	if nz != null:
		nz.tunnel_load(d.get("order", {}), self, tunnel.winch)
