class_name StormFront
extends Node

## E7, the storm starts (design/BESSI.md, 31:00): with the batteries and the
## fuel found, the sky over the way you came turns black. A bank of cloud
## stands over the Beach Road towards the ghat, grey curtains of rain under
## it, lightning in it and thunder a moment later; the light goes (the mood
## falls to 0.3). The Five Roses sink back into the sand, and Naresh says his
## friend says to go north: the coast road. Milestone F drives through it.
##
## State: the story's flag "storm_on".

const AFTER := 2.0                 ## s after van is fuelled (and batteries + drum done) before storm breaks
const DIST := 430.0                ## m from the roses towards the ghat pass
const WIDTH := 1000.0
const CLOUD_Y := 260.0
const FLASH := Vector2(4.0, 9.0)   ## s between flashes
const MOOD := 0.3

var root: Node3D
var started := false
var foreshadow_level := 0          ## S3 (#11): 1..3 distant clouds & rumble on each boat heave
var flashes := 0                   ## tests read these
var last_flash_ms := -1
var _t := 0.0
var _flash_t := 3.0
var _flash_light: DirectionalLight3D
var _cloud_mat: StandardMaterial3D
var _rain_nodes: Array[Node3D] = []
var _glow_mat: StandardMaterial3D
var _thunder: AudioStreamPlayer
var _thunder_in := -1.0
var _gone := 0.0
var _at := Vector3.ZERO
## F2: the storm sits over the old way: the Beach Road from this front, the
## ghat, and Pump House Road from J3 to the bridge. Samples of those roads,
## every ~10 m; the storm is full within ZONE_IN m of one, gone by ZONE_OUT.
const ZONE_IN := 60.0
const ZONE_OUT := 160.0       ## the coast road north runs ~220 m from the Beach Road: it stays clear
var _zone: PackedVector3Array = PackedVector3Array()
var _roses := Vector3.ZERO
var _bridge := Vector3.ZERO
var _j3 := Vector3.ZERO
var at_bridge := false              ## the van got to the blown bridge (tests)
var said_north := false


func setup(b) -> void:
	add_to_group("storm_front")
	Creature.on_return = false      # static: a reloaded scene starts on the way out
	var roses: Vector3 = b.ROSE_CENTRE
	var pass_at: Vector3 = b.poi["ghat_pass"]
	var dir := Vector3(pass_at.x - roses.x, 0, pass_at.z - roses.z).normalized()
	var at := roses + dir * DIST
	root = Node3D.new()
	root.name = "StormFront"
	root.position = Vector3(at.x, 0, at.z)
	_at = root.position
	root.basis = Basis.looking_at(-dir, Vector3.UP)     # its face (+Z) towards Bessi
	b.world.add_child(root)
	b.poi["storm_front"] = root.position
	_roses = roses
	_bridge = b.poi["bridge"]
	_j3 = b.poi["j3"]
	var reach := Vector2(_bridge.x - _j3.x, _bridge.z - _j3.z).length() + 60.0
	for spec in [["beach_road", "front"], ["ghat_road", "all"], ["pump_house_road", "j3"]]:
		var r: Route = b.network.road(spec[0])
		if r == null:
			continue
		var k := 0
		while k < r.point_count():
			var q := r.point(k)
			var keep := true
			if spec[1] == "front":
				keep = Vector2(q.x - roses.x, q.z - roses.z).length() > DIST - 60.0
			elif spec[1] == "j3":
				keep = Vector2(q.x - _j3.x, q.z - _j3.z).length() < reach
			if keep:
				_zone.append(q)
			k += 5
	# the storm proper: gusts, rain, fog, wet road (world/Storm.gd)
	var st := Storm.new()
	st.name = "Storm"
	st.intensity = 0.0
	st.wind_dir = Vector3(-1, 0, 0)          # in off the sea
	st.zone_fn = storm_at
	b.world.add_child(st)
	var cloud := StandardMaterial3D.new()
	cloud.albedo_color = Color(0.10, 0.11, 0.14, 1.0)
	cloud.roughness = 1.0
	_cloud_mat = cloud
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for k in 9:
		var x := -WIDTH * 0.5 + WIDTH * (float(k) + 0.5) / 9.0 + rng.randf_range(-40, 40)
		var r := rng.randf_range(110.0, 170.0)
		var s := Build.sphere(1.0, cloud, Vector3(x, CLOUD_Y + rng.randf_range(-30, 40), rng.randf_range(-60, 60)), Vector3(r * 1.3, r * 0.45, r), "Cloud")
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(s)
	# the rain: tall grey curtains from the cloud base to the ground
	var rain := StandardMaterial3D.new()
	rain.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rain.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rain.cull_mode = BaseMaterial3D.CULL_DISABLED
	var grad := GradientTexture2D.new()
	grad.fill_from = Vector2(0, 0)
	grad.fill_to = Vector2(0, 1)
	var g := Gradient.new()
	g.set_color(0, Color(0.25, 0.27, 0.32, 0.75))
	g.set_color(1, Color(0.35, 0.37, 0.42, 0.35))
	grad.gradient = g
	rain.albedo_texture = grad
	_rain_nodes.clear()
	for k in 3:
		var q := QuadMesh.new()
		q.size = Vector2(WIDTH * 0.9, CLOUD_Y)
		var m := Build.node(q, rain, Transform3D(Basis(), Vector3(0, CLOUD_Y * 0.5, -40.0 + k * 40.0)), "Rain")
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(m)
		_rain_nodes.append(m)
	# lightning: a glow in the clouds and a flash of light across the land
	_glow_mat = StandardMaterial3D.new()
	_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_glow_mat.albedo_color = Color(0.8, 0.85, 1.0, 0.0)
	var gq := QuadMesh.new()
	gq.size = Vector2(WIDTH * 0.8, CLOUD_Y * 0.9)
	root.add_child(Build.node(gq, _glow_mat, Transform3D(Basis(), Vector3(0, CLOUD_Y * 0.6, 50.0)), "Lightning"))
	_flash_light = DirectionalLight3D.new()
	_flash_light.name = "LightningLight"
	_flash_light.light_color = Color(0.85, 0.9, 1.0)
	_flash_light.light_energy = 0.0
	_flash_light.shadow_enabled = false
	root.add_child(_flash_light)
	_flash_light.rotation = Vector3(deg_to_rad(-30), 0, 0)
	_thunder = AudioStreamPlayer.new()
	_thunder.stream = load("res://audio/thunder_far.wav")
	_thunder.volume_db = -4.0
	add_child(_thunder)
	root.visible = false


## How stormy it is at `pos` (0..1): on the old way, once the storm is on.
func storm_at(pos: Vector3) -> float:
	if not started:
		return 0.0
	var best := INF
	for q in _zone:
		best = minf(best, Vector2(q.x - pos.x, q.z - pos.z).length_squared())
	return 1.0 - smoothstep(ZONE_IN, ZONE_OUT, sqrt(best))


func _physics_process(delta: float) -> void:
	var st := get_tree().get_first_node_in_group("story") as Story
	if st == null or st.index_of("storm") < 0:
		return
	if started:
		_dead_end()
	if not started:
		if st.flags.has("storm_on"):
			start(st, false)
		elif st.flags.has("batteries_got") and st.flags.has("drum_free") and (st.flags.has("boat_van_fuelled") or Plant.on("b11_no_fuel_gate")):
			_t += delta
			if _t >= AFTER:
				start(st, true)
		return
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	# #16: once the mast is done the storm is over: it draws off, the light may come back
	if (st.flags.has("mast_done") or st.flags.has("naresh_home_done")) and not Plant.on("mast_light"):
		_leave(delta)
		return
	if mood != null and mood.target > MOOD:
		mood.target = MOOD
	_flash_t -= delta
	if _flash_t <= 0.0:
		_flash_t = randf_range(FLASH.x, FLASH.y)
		_flash()
	if _thunder_in >= 0.0:
		_thunder_in -= delta
		if _thunder_in < 0.0:
			_thunder.play()


## Away inland and thinner, about two minutes from start to gone.
func _leave(delta: float) -> void:
	if not root.visible:
		return
	_gone = minf(1.0, _gone + delta / 120.0)
	root.position = _at + root.basis.z * -900.0 * _gone
	_cloud_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cloud_mat.albedo_color.a = 1.0 - _gone
	for r in _rain_nodes:
		r.visible = _gone < 0.4
	if _gone >= 1.0:
		root.visible = false


## S3 (#11): progressive storm foreshadowing on boat heaves 1..3 — reveals distant
## gathering storm clouds at low opacity, deepens dusk mood, and rolls distant thunder.
func foreshadow_step(step: int) -> void:
	if started or root == null:
		return
	foreshadow_level = maxi(foreshadow_level, clampi(step, 1, 3))
	root.visible = true
	for r in _rain_nodes:
		if is_instance_valid(r):
			r.visible = false
	if _cloud_mat != null:
		var alphas := [0.34, 0.56, 0.78]
		_cloud_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_cloud_mat.albedo_color = Color(0.10, 0.11, 0.14, float(alphas[foreshadow_level - 1]))
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	var targets := [0.37, 0.34, 0.31]
	var want := float(targets[foreshadow_level - 1])
	if mood != null and mood.target > want:
		mood.target = want
	if _thunder != null and not Sfx.muted:
		_thunder.volume_db = -12.0 + float(foreshadow_level) * 2.0
		_thunder.play()


## The storm arrives. `tell`: the first time (not after a load or a jump...
## a jump tells it too, so it's seen).
func start(st: Story, tell: bool) -> void:
	started = true
	_gone = 0.0
	root.position = _at
	st.flags["storm_on"] = true
	root.visible = true
	if _cloud_mat != null:
		_cloud_mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		_cloud_mat.albedo_color = Color(0.10, 0.11, 0.14, 1.0)
	for r in _rain_nodes:
		if is_instance_valid(r):
			r.visible = true
	if _thunder != null:
		_thunder.volume_db = -4.0
	Creature.on_return = true
	_blow(true)
	_flash_t = 1.5
	var ro := get_tree().get_first_node_in_group("roses") as Roses
	if ro != null:
		ro.sink_away(not tell)
	var boot := get_tree().current_scene
	var nz: Naresh = boot.naresh if boot != null else null
	if tell:
		for n in get_tree().get_nodes_in_group("player"):
			(n as PlayerRig).say("Back the way you came the sky has gone black. Lightning over the ghat, a wall of rain on the road. Behind you the roses are sinking into the sand.", 8.0)
		if nz != null and is_instance_valid(nz):
			nz.say("My friend says we should go north.")


func _flash() -> void:
	flashes += 1
	last_flash_ms = Time.get_ticks_msec()
	# underground no sky light gets in (it lit the rail tunnel through the rock)
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	var open := 1.0 if mood == null or Plant.on("tunnel_flash") else 1.0 - clampf(mood.dark, 0.0, 1.0)
	var tw := create_tween()
	tw.tween_property(_flash_light, "light_energy", 2.2 * open, 0.05)
	tw.tween_property(_flash_light, "light_energy", 0.0, 0.12)
	tw.tween_property(_flash_light, "light_energy", 1.6 * open, 0.05)
	tw.tween_property(_flash_light, "light_energy", 0.0, 0.25)
	var tg := create_tween()
	tg.tween_property(_glow_mat, "albedo_color:a", 0.55, 0.05)
	tg.tween_property(_glow_mat, "albedo_color:a", 0.0, 0.5)
	_thunder_in = randf_range(1.2, 2.2)       # 430 m away: the sound comes after


## The storm takes the power line down; the gap still can't be crossed from
## this side: the old road is a dead end (design/RETURN.md, decision 1).
func _blow(on: bool) -> void:
	var line := get_tree().get_first_node_in_group("power_line") as PowerLine
	if line != null:
		line.storm_cut(on)


## The van at the blown bridge: told what they see; back on the ghat after
## it, Naresh's tired joke (once).
func _dead_end() -> void:
	var boot := get_tree().current_scene
	var van: Camper = boot.get("camper") if boot != null else null
	if van == null:
		return
	var d := Vector2(van.global_position.x - _bridge.x, van.global_position.z - _bridge.z).length()
	if not at_bridge and d < 70.0:
		at_bridge = true
		for n in get_tree().get_nodes_in_group("player"):
			if (n as Node3D).global_position.distance_to(_bridge) < 120.0:
				(n as PlayerRig).say("The gap, and the ramp pointing the wrong way on the far side of it. Every lamp over there is dark: the storm has the power line down. No way across.", 8.0)
	elif at_bridge and not said_north and d > 300.0:
		said_north = true
		var nz: Naresh = boot.get("naresh")
		if nz != null and is_instance_valid(nz) and nz.global_position.distance_to(van.global_position) < 15.0:
			nz.say("My friend said north.")


## The story jumped back before the storm (F1): all put away.
func match_story() -> void:
	var st := get_tree().get_first_node_in_group("story") as Story
	if st != null and st.flags.has("storm_on"):
		if started and _gone > 0.0 and not st.flags.has("mast_done"):
			start(st, false)        # back before the mast: the storm is over the road again
		return
	if started:
		_blow(false)
	Creature.on_return = false
	started = false
	foreshadow_level = 0
	at_bridge = false
	said_north = false
	_t = 0.0
	if _cloud_mat != null:
		_cloud_mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		_cloud_mat.albedo_color = Color(0.10, 0.11, 0.14, 1.0)
	for r in _rain_nodes:
		if is_instance_valid(r):
			r.visible = true
	if _thunder != null:
		_thunder.volume_db = -4.0
	root.visible = false
