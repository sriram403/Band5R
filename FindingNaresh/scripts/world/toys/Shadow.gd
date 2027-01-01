extends Node3D
## A clearing for shadow play. The only projection is the rig's own spotlight.
## The deer use similar triangles to judge what they see on the cliff.
const FACE := -17.0
var props: Array[Carryable] = []
var herd: Array[Node3D] = []
var height := 0.0
var target := 0.0
var startled := false
var challenge := false
var _clock := 0.0
var _offsets := {}
var _casters := {}
var _dark := ToonMat.make(Color(0.12, 0.12, 0.12))
var _grey := ToonMat.make(Color(0.44, 0.44, 0.44))
var _snow := ToonMat.make(Color(0.9, 0.9, 0.9))


static func build(parent: Node3D, at: Transform3D) -> Node3D:
	var stage := preload("res://scripts/world/toys/Shadow.gd").new()
	stage.name = "Shadow"
	stage.transform = at
	parent.add_child(stage)
	stage._clearing()
	return stage


func _clearing() -> void:
	# Dark recess under the overhang. Keep the sun off the face, leave the
	# actual shadow map and cone falloff to the renderer on both viewports.
	add_child(Build.box(Vector3(32, 0.05, 26), _snow, Vector3(0, 0.014, -7)))
	var rock := ShaderMaterial.new()
	rock.shader = Shader.new()
	rock.shader.code = """
shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
void fragment() {
	ALBEDO = vec3(0.85);
	EMISSION = vec3(0.026);
}
void light() {
	if (!LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += vec3(smoothstep(0.02, 0.55, ATTENUATION * LIGHT_COLOR.r));
	}
}
"""
	add_child(Build.solid_box(Vector3(25, 14, 3), rock, Vector3(0, 7, FACE - 1.5)))
	add_child(Build.solid_box(Vector3(26, 1, 5), _snow, Vector3(0, 14, FACE - 1)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 157
	for side in [-1, 1]:
		for i in 6:
			var h := rng.randf_range(5, 14)
			var pos := Vector3(side * rng.randf_range(11, 13), h / 2, FACE + rng.randf_range(-1, 1))
			add_child(Build.solid_box(Vector3(3, h, 3), _grey, pos, Vector3(0, i * 33, 0)))
		for i in 11:
			var base := Vector3(side * rng.randf_range(8, 13), 0, rng.randf_range(-14, 1))
			var h := rng.randf_range(4, 10)
			add_child(Build.solid_cyl(0.18, h, _dark, base + Vector3.UP * h / 2))
			for j in 3:
				add_child(Build.cone(1.6 - j * 0.3, h * 0.5, _dark, base + Vector3.UP * h * (0.52 + j * 0.16)))
	# A fallen log with discarded gear.
	add_child(Build.solid_box(Vector3(0.75, 0.62, 4.4), _dark, Vector3(1.53, 0.31, -4)))
	for i in 4:
		var thing := Carryable.new()
		thing.item_name = ["forked branches", "bucket", "shovel", "wheel"][i]
		thing.small = true
		thing.freeze = true
		thing.in_hand = [Vector3(0, 0.30, 0.06), Vector3(0, 0.32, 0.04),
			Vector3(0.31, 0.18, -0.08), Vector3(-0.28, 0.28, -0.06)][i]
		var shape := BoxShape3D.new()
		shape.size = [Vector3(1.12, 0.67, 0.18), Vector3(0.42, 0.4, 0.42),
			Vector3(0.3, 1.28, 0.12), Vector3(0.64, 0.64, 0.15)][i]
		var col := CollisionShape3D.new()
		col.shape = shape
		thing.add_child(col)
		thing.position = Vector3(1.51, 0.62 + shape.size.y / 2, [-4.42, -3.32, -5.58, -2.42][i])
		thing.rotation.y = -PI / 2
		match i:
			0: _forks(thing, 1.0, -0.33)
			1:
				thing.add_child(Build.cyl(0.19, 0.4, _grey))
				thing.add_child(Build.cyl(0.21, 0.05, _dark, Vector3.DOWN * 0.17))
			2:
				thing.add_child(Build.cyl(0.032, 1.18, _grey))
				thing.add_child(Build.box(Vector3(0.3, 0.38, 0.09), _dark, Vector3.UP * 0.45))
			3:
				var rim := TorusMesh.new()
				rim.inner_radius = 0.2
				rim.outer_radius = 0.32
				thing.add_child(Build.node(rim, _dark, Transform3D(Basis(Vector3.RIGHT, PI/2), Vector3.ZERO)))
				for a in [0, 60, 120]:
					thing.add_child(Build.box(Vector3(0.035, 0.44, 0.05), _grey, Vector3(0, 0, a)))
		add_child(thing)
		props.append(thing)
	for x in [-3.4, 1.9, 4.2]:
		var deer := Node3D.new()
		add_child(deer)
		deer.position = Vector3(x, 0, -11 - herd.size())
		deer.rotation.y = PI / 2 * signf(x)
		herd.append(deer)
		deer.add_child(Build.box(Vector3(0.43, 0.52, 1.25), _grey, Vector3.UP * 0.97))
		deer.add_child(Build.box(Vector3(0.21, 0.25, 0.18), _snow, Vector3(0, 1.09, 0.62)))
		for side in [-1, 1]:
			for end in [-1, 1]:
				deer.add_child(Build.box(Vector3(0.09, 0.86, 0.1), _dark, Vector3(side * 0.16, 0.43, end * 0.47)))
		var neck := Node3D.new()
		neck.name = "Neck"
		deer.add_child(neck)
		neck.position = Vector3(0, 1.06, -0.48)
		neck.add_child(Build.box(Vector3(0.26, 0.72, 0.26), _grey, Vector3(0, 0.28, -0.14), Vector3(-25, 0, 0)))
		neck.add_child(Build.box(Vector3(0.28, 0.29, 0.54), _dark, Vector3(0, 0.63, -0.43)))
		_forks(neck, 0.78, 0.72, -0.31)


func _forks(parent: Node3D, k: float, y: float, z := 0.0) -> void:
	for side in [-1, 1]:
		for b in [[0.28, 0.19, 0.59, 54], [0.53, 0.47, 0.37, 12], [0.32, 0.4, 0.4, -8], [0.15, 0.27, 0.36, 7]]:
			parent.add_child(Build.box(Vector3(0.061, b[2], 0.075) * k, _dark,
				Vector3(side * b[0] * k, y + b[1] * k, z), Vector3(0, 0, -side * b[3])))


## The first-person camera excludes its own body, including its cast shadow.
## Share the moving meshes on the complementary layer, as shadows only.
func _cast_self(p: PlayerRig) -> void:
	var copies := []
	for part in p.body.meshes():
		var copy := MeshInstance3D.new()
		copy.mesh = part.mesh
		copy.layers = 1 << (2 - p.index)
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		part.add_child(copy)
		copies.append(copy)
	_casters[p] = copies


func _physics_process(dt: float) -> void:
	height = 0.0
	var players := get_tree().get_nodes_in_group("player")
	for p: PlayerRig in players:
		var light := p.flashlight
		var here := to_local(p.global_position)
		if absf(here.x) > 9 or here.z < FACE or here.z > 4:
			if _offsets.has(p):
				light.transform = _offsets[p]
				_offsets.erase(p)
				for copy in _casters[p]:
					copy.queue_free()
				_casters.erase(p)
			continue
		# Hold it low at the hip so even a standing friend's head towers overhead.
		if not _offsets.has(p):
			_offsets[p] = light.transform
			_cast_self(p)
		light.global_position = p.to_global(Vector3(0.37, 0.5 if not p.crouching else 0.28, -0.37))
		light.rotation.x = 0.16
		if not light.visible:
			continue
		for other: PlayerRig in players:
			if other == p:
				continue
			var src := to_local(light.global_position)
			var top := to_local(other.head.global_position) + Vector3.UP * 0.14
			if other.held in props:
				var prop := other.held
				top = to_local(prop.global_position) + Vector3.UP * (prop.get_child(0).shape.size.y / 2)
			var ray := top - src
			if ray.z >= -0.2 or top.z < FACE:
				continue
			var projected := src + ray * ((FACE - src.z) / ray.z)
			if absf(projected.x) > 10 or projected.y > 13.5 or ray.length() > light.spot_range:
				continue
			if ray.angle_to(global_basis.inverse() * -light.global_basis.z) > deg_to_rad(light.spot_angle - 2):
				continue
			height = projected.y
			target = projected.x
	_answer(dt)


func _answer(dt: float) -> void:
	if not startled and height > 9.0:
		startled = true
		_clock = 0
	if not startled:
		return
	_clock += dt
	challenge = _clock > 2.6
	for i in herd.size():
		var d := herd[i]
		var home := Vector3([-3.4, 1.9, 4.2][i], 0, -11 - i)
		var goal := Vector3(signf(home.x) * 9, 0, -7 - i * 2)
		var speed := 6.5
		var bow := 0.0
		if challenge and i == 0:
			goal = Vector3(clampf(target, -6, 6), 0, -14.9)
			speed = 4.8
		if _clock > 10:
			goal = home
			speed = 3.0
		var feet := Vector3(d.position.x, 0, d.position.z)
		var delta := goal - feet
		var heading := atan2(-delta.x, -delta.z)
		if delta.length() < 0.1:
			heading = PI / 2 * signf(home.x)
			if challenge and i == 0 and _clock <= 10:
				heading = 0
				bow = -0.92 + 0.32 * sin(_clock * 6)
		d.rotation.y = lerp_angle(d.rotation.y, heading, minf(dt * 10, 1))
		d.position = feet.move_toward(goal, dt * speed)
		d.position.y = minf(delta.length(), 0.25) * absf(sin(_clock * speed * 1.8))
		var neck := d.get_node("Neck") as Node3D
		neck.rotation.x = move_toward(neck.rotation.x, bow, 4 * dt)
	if _clock > 16 and height < 7:
		startled = false
		challenge = false
