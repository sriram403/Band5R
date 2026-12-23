class_name Mood
extends Node

## The mood curve (DESIGN.md sections 1-2, design/WAY_OUT.md): one number from
## 1 (bright, lively) to 0 (dark), never shown to the players. It drives the
## sky and fog colours, the sun, the colour grade, the birds and forest
## (`Ambience.liveliness`, birds go quiet first), the traffic (`Traffic.density`)
## and how well the creatures can see (dusk and night shorten their sight).
## `value` eases towards `target` slowly, so the world greys without a jump.
## On the way out the target only ever falls, as the van passes each place.

const EASE := 0.012                   ## per second: 0.4 of the dial takes ~35 s
## [poi name, mood there]: the way out greys from P2's home to the coast.
const WAY_OUT := [["p2_home", 1.0], ["j1", 0.95], ["j2", 0.85], ["bridge", 0.78],
	["ghat_pass", 0.7], ["coast_tower", 0.62], ["roses", 0.6], ["beach", 0.4]]
const REACH := 70.0                   ## m from a place to count as there

## Three looks the dial blends between: dark (0), grey (0.5), bright (1).
const LOOKS := {
	"sky_top": [Color(0.10, 0.12, 0.22), Color(0.40, 0.48, 0.58), Color(0.16, 0.40, 0.82)],
	"sky_horizon": [Color(0.40, 0.34, 0.40), Color(0.70, 0.73, 0.77), Color(0.62, 0.80, 0.93)],
	"fog": [Color(0.28, 0.30, 0.36), Color(0.64, 0.68, 0.72), Color(0.68, 0.80, 0.90)],
	"sun_color": [Color(1.0, 0.70, 0.52), Color(0.96, 0.94, 0.90), Color(1.0, 0.965, 0.88)],
	"sun": [0.25, 1.0, 1.6],
	"ambient": [0.28, 0.45, 0.55],
	"saturation": [0.80, 0.98, 1.22],
	"fog_begin": [70.0, 150.0, 260.0],
	"fog_end": [700.0, 1100.0, 1500.0],
}

const OVER_TOP := Color(0.52, 0.55, 0.60)
const OVER_HZ := Color(0.76, 0.79, 0.83)

var value := 1.0
var fog_boost := 0.0             ## 0..1 local fog on top (the ghat hairpins), set by Ghat
## 0..1 the storm on top (set by Storm): rain fog closing in to ~60 m, the
## sun and sky gone grey-black; `flash` 0..1 is a lightning flash
var storm := 0.0
var flash := 0.0
## 0..1 underground (the rail tunnel, F6): the sky's light gone, night for
## the creatures' eyes. Set by RailTunnel.
var dark := 0.0
## The weather (set by Weather): cloud cover 0..1, how dark the clouds are,
## and the barn maze's heavy snow 0..1 (white fog closing in to ~15 m).
var clouds := 0.95
var cloud_dark := 0.2
var snow := 0.0                  ## the heaviest anyone has (the sun dims for it)
## Round 3 (the user, 2026-10-13): the blizzard is each player's own: the
## walker in the maze sees ~15 m, the guide on the silo still sees the maze.
## Every player's camera gets a copy of the environment; `snow_by[player]`
## (0..1, set by Weather) closes in that copy's fog only.
var snow_by := {}
var _player_envs := {}           ## PlayerRig -> its camera's Environment
const SNOW_FOG := [1.0, 15.0]
const SNOW_FOG_COL := Color(0.84, 0.86, 0.90)
const STORM_FOG := [4.0, 85.0]        ## fog begin / end in the full storm
const STORM_FOG_COL := Color(0.20, 0.22, 0.26)
const FLASH_COL := Color(0.78, 0.82, 0.95)
## #7 the coast watchtower (spec L3): 0..1 a late-afternoon sea mist rolling in, thicker low down towards the water
## (set by CoastWatch from the nearest player's distance to the tower). Fog begin / end / density and its colour.
var mist := 0.0
const MIST_FOG := [25.0, 1100.0, 0.70]   ## measured (job 2): end 1000 + height fog 0.05 hid the lighthouse a hair too much
const MIST_HEIGHT_FOG := 0.035
const MIST_COL := Color(0.74, 0.78, 0.82)
var _shown_storm := -1.0
var target := 1.0
var _env: Environment
var _sky: ShaderMaterial
var _sun: DirectionalLight3D
var _shown := -1.0
var _check_t := 0.0


func _ready() -> void:
	add_to_group("mood")
	var world := get_parent()
	var we := world.get_node_or_null("Environment") as WorldEnvironment
	if we != null:
		_env = we.environment
		_sky = _env.sky.sky_material as ShaderMaterial
	_sun = world.get_node_or_null("Sun") as DirectionalLight3D
	apply()


## Jump straight to a mood (loading a save, the developer menu, tests).
func set_now(v: float) -> void:
	value = clampf(v, 0.0, 1.0)
	target = value
	apply()


func _process(delta: float) -> void:
	_check_t -= delta
	if _check_t <= 0.0:
		_check_t = 0.5
		_way_out()
	value = move_toward(value, target, EASE * delta)
	if absf(value - _shown) > 0.002 or absf(_extras() - _shown_storm) > 0.002:
		apply()


## The van (or a player) at a place on the way out: the mood falls to that
## place's value, never rises (the drive home brightens it on its own terms).
func _way_out() -> void:
	var builder = get_tree().current_scene.get("builder")
	if builder == null:
		return
	var poi: Dictionary = builder.poi
	var at: Array = []
	for n in get_tree().get_nodes_in_group("player"):
		at.append((n as Node3D).global_position)
	for spec in WAY_OUT:
		if not poi.has(spec[0]):
			continue
		var p: Vector3 = poi[spec[0]]
		for q in at:
			if Vector2(q.x - p.x, q.z - p.z).length() < REACH:
				target = minf(target, float(spec[1]))


func apply() -> void:
	_shown = value
	_shown_storm = _extras()
	# a closed sky: flat grey light, soft shadows, little colour
	var over := smoothstep(0.7, 0.95, clouds) * (1.0 - storm)
	if _sky != null:
		var dark := Color(0.12, 0.13, 0.16)
		var top := (_blend("sky_top") as Color).lerp(Color(0.46, 0.50, 0.56), clouds * 0.35).lerp(dark, storm * 0.85).lerp(FLASH_COL, flash * 0.5)
		var hz := (_blend("sky_horizon") as Color).lerp(Color(0.74, 0.76, 0.79), clouds * 0.4).lerp(STORM_FOG_COL, storm * 0.9).lerp(FLASH_COL, flash * 0.7)
		top = top.lerp(OVER_TOP, over * 0.9)
		hz = hz.lerp(OVER_HZ, over * 0.9)
		_sky.set_shader_parameter("sky_top", top)
		_sky.set_shader_parameter("sky_horizon", hz)
		_sky.set_shader_parameter("ground_horizon", hz.darkened(0.25))
		_sky.set_shader_parameter("cover", clampf(maxf(clouds, storm), 0.0, 1.0))
		_sky.set_shader_parameter("cloud_dark", clampf(maxf(cloud_dark, storm * 0.8) + (1.0 - value) * 0.3, 0.0, 1.0))
	if _env != null:
		_env.fog_light_color = (_blend("fog") as Color).lerp(OVER_HZ, over * 0.85)
		_env.fog_depth_begin = lerpf(_blend("fog_begin"), 3.0, fog_boost)
		_env.fog_depth_end = lerpf(_blend("fog_end"), 40.0, fog_boost)
		if fog_boost > 0.0:
			_env.fog_light_color = _env.fog_light_color.lerp(Color(0.72, 0.74, 0.76), fog_boost)
		if mist > 0.0:
			_env.fog_depth_begin = lerpf(_env.fog_depth_begin, MIST_FOG[0], mist)
			_env.fog_depth_end = lerpf(_env.fog_depth_end, 300.0 if Plant.on("mist_thick") else MIST_FOG[1], mist)
			_env.fog_light_color = _env.fog_light_color.lerp(MIST_COL, mist)
		_env.fog_height = Landscape.SEA_Y + 15.0
		_env.fog_height_density = MIST_HEIGHT_FOG * mist
		if storm > 0.0:
			_env.fog_depth_begin = lerpf(_env.fog_depth_begin, STORM_FOG[0], storm)
			_env.fog_depth_end = minf(_env.fog_depth_end, lerpf(_env.fog_depth_end, STORM_FOG[1], storm))
			_env.fog_light_color = _env.fog_light_color.lerp(STORM_FOG_COL, storm)
		_env.fog_density = maxf(lerpf(0.55, 1.0, storm), lerpf(0.55, MIST_FOG[2], mist))
		_env.fog_sky_affect = 0.85 * storm        # the sky melts into the rain
		if flash > 0.0:
			_env.fog_light_color = _env.fog_light_color.lerp(FLASH_COL, flash * 0.6)
		_env.ambient_light_energy = (_blend("ambient") * (1.0 - 0.35 * storm) + flash * 1.4 + 0.22 * over) * (1.0 - 0.92 * dark)
		_env.adjustment_saturation = _blend("saturation") * (1.0 - 0.25 * storm) * (1.0 - 0.36 * over)
	if _sun != null:
		_sun.light_energy = _blend("sun") * (1.0 - 0.7 * storm) * (1.0 - 0.9 * dark) * (1.0 - 0.22 * clouds - 0.5 * snow) * (1.0 - 0.52 * over)
		_sun.light_color = (_blend("sun_color") as Color).lerp(Color(0.86, 0.91, 1.0), over)
		_sun.shadow_opacity = 1.0 - 0.5 * over
	_apply_players()
	var amb := get_parent().get_node_or_null("Ambience") as Ambience
	if amb != null:
		amb.liveliness = value
	var builder = get_tree().current_scene.get("builder") if get_tree() != null and get_tree().current_scene != null else null
	if builder != null and builder.get("traffic") != null:
		# cars thin out from about 0.9 and are all gone by 0.6
		(builder.traffic as Traffic).density = clampf((value - 0.6) / 0.3, 0.0, 1.0)
	for c in get_tree().get_nodes_in_group("creature"):
		(c as Creature).light = light()


## For the creatures' eyes: 0 day, 1 dusk, 2 night.
func light() -> int:
	if value < 0.2 or dark > 0.5:
		return 2
	return 1 if value < 0.45 else 0


## Everything besides the dial that changes the look (to know when to redraw).
func _extras() -> float:
	var x := storm + flash * 3.0 + dark * 7.0 + clouds * 11.0 + cloud_dark * 13.0 + snow * 17.0 + mist * 5.0
	var k := 19.0
	for p in snow_by:
		x += float(snow_by[p]) * k
		k += 4.0
	return x + _player_envs.size() * 0.01


## Each player's own copy of the environment: the shared look, then their
## own snow on top.
func _apply_players() -> void:
	if _env == null:
		return
	for n in get_tree().get_nodes_in_group("player"):
		var p := n as PlayerRig
		if p.cam == null:
			continue
		if not _player_envs.has(p):
			_player_envs[p] = _env.duplicate()       # the sky is shared, not copied
			p.cam.environment = _player_envs[p]
		var e := _player_envs[p] as Environment
		for k in ["fog_light_color", "fog_depth_begin", "fog_depth_end", "fog_density", "fog_sky_affect",
				"ambient_light_energy", "adjustment_saturation", "fog_height", "fog_height_density"]:
			e.set(k, _env.get(k))
		var sn: float = snow_by.get(p, 0.0)
		if sn > 0.0:
			# eased: the white closes in quickly once it's snowing properly
			var s := 1.0 - pow(1.0 - sn, 4.0)
			e.fog_depth_begin = lerpf(e.fog_depth_begin, SNOW_FOG[0], s)
			e.fog_depth_end = minf(e.fog_depth_end, lerpf(e.fog_depth_end, SNOW_FOG[1], s))
			e.fog_light_color = e.fog_light_color.lerp(SNOW_FOG_COL, s)
			e.fog_density = maxf(e.fog_density, lerpf(0.55, 1.0, sn))
			e.fog_sky_affect = maxf(e.fog_sky_affect, sn)


## A player's camera environment (tests).
func env_of(p: PlayerRig) -> Environment:
	return _player_envs.get(p, _env)


func _blend(key: String):
	var l: Array = LOOKS[key]
	if value >= 0.5:
		return _lerp(l[1], l[2], (value - 0.5) * 2.0)
	return _lerp(l[0], l[1], value * 2.0)


func _lerp(a, b, t: float):
	if a is Color:
		return (a as Color).lerp(b, t)
	return lerpf(a, b, t)
