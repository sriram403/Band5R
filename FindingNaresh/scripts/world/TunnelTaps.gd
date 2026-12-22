extends Node3D

## The old rail carried the signal wires. Striking either side of the
## masonry sends the vibration along its bracket into the gallery.
var tunnel: RailTunnel
var beats: Array[float] = []
var pause := 0.0
var replying := false
var replies := 0
var source := Vector3.ZERO


func setup(rt: RailTunnel, b) -> void:
	tunnel = rt
	var steel := ToonMat.make(Color(0.5,0.46,0.39),0.025,0.8)
	for step in [-27,-17,-9,4,12,20,26]:
		var i := rt.gate_i + int(step)
		var right := rt.road.right(i)
		var sound := rt.road.point(i) + right * rt._off
		for side: int in [-1,1]:
			var rail := StaticBody3D.new()
			var center := rt.road.point(i) + right * (rt.IN_W + rt.WALL * 0.5 + side * 0.44) + Vector3.UP * 0.87
			rail.transform = Transform3D(Basis.looking_at(rt.road.forward(i)), center)
			add_child(rail)
			for z in [-1.15,1.15]:
				rail.add_child(Build.box(Vector3(0.18,0.24,0.12),steel,Vector3(-side * 0.07,0,z)))
			rail.add_child(Build.box(Vector3(0.11,0.09,2.8),steel))
			rail.add_child(Build.box(Vector3(0.05,0.09,2.8),steel,Vector3(0,-0.075,0)))
			rail.add_child(b._box_shape(Vector3(0.13,0.25,2.8),Transform3D.IDENTITY))
			rail.set_meta("prompt","Tap the rail")
			rail.set_meta("callback",tap.bind(center,sound))
			if step == -27 and side == -1:
				b.poi["tap_rail"] = center
	clear()


func clear() -> void:
	beats.clear()
	replying = false
	pause = 0.0
	set_physics_process(false)


func _free(n: Naresh) -> bool:
	return is_instance_valid(n) and n.state in [Naresh.State.IDLE,Naresh.State.FOLLOW,Naresh.State.WAIT] and n.held == null and n.job == "" and n.global_position.distance_to(source) < 12.0


func tap(_player, at: Vector3, sound: Vector3) -> void:
	Sfx.play3d("hit_metal",at,-3.0,0.02,1.3)
	tunnel.lure(sound,"tap")
	source = at
	if replying or not _free(get_tree().current_scene.naresh):
		clear()
	if not _free(get_tree().current_scene.naresh):
		return
	if beats.size() < 8:
		beats.append(0.0 if beats.is_empty() else 0.9 - pause)
	pause = 0.9
	set_physics_process(true)


func _physics_process(dt: float) -> void:
	var n: Naresh = get_tree().current_scene.naresh
	if not _free(n) or Plant.on("tunnel_echo"):
		clear()
		return
	pause -= dt
	if pause > 0.0:
		return
	replying = true
	replies += 1
	Sfx.play3d("tick",n.global_position + Vector3.UP,-7.0,0.01,1.25)
	var arm := n._mesh_root.get_node_or_null("ArmR") as Node3D
	if arm:
		n._social_active = true
		arm.rotation.x = 0.98
		arm.position = Vector3(0.29,0.96,-0.28)
	beats.pop_front()
	if beats.is_empty():
		clear()
	else:
		pause = beats[0]
