class_name GameSettings
extends RefCounted
## The player's settings (the Settings menu on the title and pause screens),
## kept in user://settings.cfg. Graphics presets exist so the game still runs
## smoothly when another program (e.g. a local AI model) is using most of the
## graphics card: measured 2026-12-05 on an RTX 4070 SUPER with ~10 GB of its
## 12 GB taken, the player view's 4x MSAA alone cost ~9 ms a frame (81 -> 296 fps
## with it off), SSAO ~3 ms, sun shadows ~1 ms.

const PATH := "user://settings.cfg"


## While the world is being built no frame passes: this lets Windows know that we are alive, and drops keys and clicks. The
## window's cross is dropped too, but Windows then takes the window away without telling the game: it went on for ever unseen,
## with its sound (the user, 2026-12-25: "the sound is still running even after i quited"). There is nothing to save yet.
##
## The rest has to arrive (the user, 2026-12-29: "the cam is not moving"): force_process_and_drop_events() also threw away
## "your window is active now". Whoever clicked into the window while it loaded had keys and menus, but the engine gives a
## captured mouse only to an active window: the view never turned.
static var answering := false            ## while true nothing of the game may act on what Windows says

static func answer_windows() -> void:
	if Plant.on("focus_lost"):
		DisplayServer.force_process_and_drop_events()
		_log_active()
		end_without_window()
		return
	var root := (Engine.get_main_loop() as SceneTree).root
	var deaf := root.is_input_disabled()
	if not root.close_requested.is_connected(_closed_while_loading):
		root.close_requested.connect(_closed_while_loading)
	root.set_disable_input(true)         # keys and clicks reach nobody
	answering = true
	DisplayServer.process_events()
	answering = false
	root.set_disable_input(deaf)
	_log_active()
	end_without_window()


static var _was_active := -1

## Into the log when it changes while loading: false while somebody plays in it = the view cannot turn.
static func _log_active() -> void:
	var now := int(DisplayServer.window_is_focused())
	if now != _was_active:
		_was_active = now
		print("[Boot] window active: %s" % (now == 1))


static func _closed_while_loading() -> void:
	if answering:
		print("[Boot] the window was closed: the game ends")
		OS.kill(OS.get_process_id())


## True without a window of our own: Windows gives no size for one that is gone (a small one has a size).
static func window_gone() -> bool:
	return DisplayServer.get_name() == "Windows" and DisplayServer.window_get_size_with_decorations() == Vector2i.ZERO


static func end_without_window() -> void:
	if window_gone() and not Plant.on("window_gone"):
		print("[Boot] the window was closed: the game ends")
		OS.kill(OS.get_process_id())

const AA_NAMES := ["Best (4x MSAA)", "Good (2x MSAA)", "Fast (FXAA)", "Off"]
const SHADOW_NAMES := ["High", "Low", "Off"]
## Who plays with what, local co-op (InputDevice.arrange).
const CONTROL_NAMES := ["P1 keyboard, P2 controller", "P1 controller, P2 keyboard", "Two controllers", "One keyboard for both"]
const SPLIT_NAMES := ["Side by side", "Top and bottom"]
const FPS_NAMES := ["Match screen (V-Sync)", "60 fps", "Unlimited"]
## [name, anti-aliasing, shadows, ambient shading]; "Custom" is any other mix.
const PRESETS := [
	["High", 0, 0, true],
	["Balanced", 1, 0, true],
	["Low (graphics card shared)", 2, 1, false],
]

var anti_aliasing := 0
var shadows := 0
var ambient_shading := true
var frame_limit := 0
var fullscreen := false
var mouse_sens := 1.0
var pad_sens := 1.0
var gear_sens := 1.0              ## the hand on the gear lever, apart from looking round
var invert_y := false
var render_scale := 1.0            ## of the window's resolution, the 3D picture only
var brightness := 1.0
var fov_add := 0.0                 ## degrees on top of each layout's own field of view
var volume := 1.0
var controls := 0                  ## index into CONTROL_NAMES
var split := 0                     ## index into SPLIT_NAMES: how two players share the screen
var local_pads: Array[String] = ["", ""]      ## which gamepad each player had (InputDevice.pad_key), for when there are two
var alone_as := 0                  ## one keyboard for both: the player it starts with
var manual_gears := false          ## Bessi's gears worked by hand (vehicle/Gearbox.gd)
var wheel_for := 1                 ## whose the racing wheel is: 0 nobody, 1 player 1, 2 player 2
var wheel := WheelInput.new()      ## the racing wheel, as the setup page learned it


func load_file() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	mouse_sens = float(cfg.get_value("input", "mouse_sensitivity", mouse_sens))
	pad_sens = clampf(float(cfg.get_value("input", "controller_sensitivity", pad_sens)), 0.4, 2.5)
	gear_sens = clampf(float(cfg.get_value("input", "gear_lever_sensitivity", gear_sens)), 0.3, 2.5)
	invert_y = bool(cfg.get_value("input", "invert_y", invert_y))
	render_scale = clampf(float(cfg.get_value("graphics", "render_scale", render_scale)), 0.5, 1.0)
	brightness = clampf(float(cfg.get_value("graphics", "brightness", brightness)), 0.7, 1.4)
	fov_add = clampf(float(cfg.get_value("graphics", "fov_add", fov_add)), -10.0, 20.0)
	volume = clampf(float(cfg.get_value("sound", "volume", volume)), 0.0, 1.0)
	controls = clampi(int(cfg.get_value("input", "local_controls", controls)), 0, CONTROL_NAMES.size() - 1)
	split = clampi(int(cfg.get_value("display", "split", split)), 0, 1)
	var had: Variant = cfg.get_value("input", "local_pads", [])
	if had is Array and had.size() == 2:
		local_pads.assign([str(had[0]), str(had[1])])
	alone_as = clampi(int(cfg.get_value("input", "alone_as", alone_as)), 0, 1)
	manual_gears = bool(cfg.get_value("driving", "manual_gears", manual_gears))
	wheel_for = clampi(int(cfg.get_value("input", "wheel_for", wheel_for)), 0, 2)
	wheel.from_dict(cfg.get_value("input", "wheel", {}))
	anti_aliasing = clampi(int(cfg.get_value("graphics", "anti_aliasing", anti_aliasing)), 0, AA_NAMES.size() - 1)
	shadows = clampi(int(cfg.get_value("graphics", "shadows", shadows)), 0, SHADOW_NAMES.size() - 1)
	ambient_shading = bool(cfg.get_value("graphics", "ambient_shading", ambient_shading))
	frame_limit = clampi(int(cfg.get_value("display", "frame_limit", frame_limit)), 0, FPS_NAMES.size() - 1)
	fullscreen = bool(cfg.get_value("display", "fullscreen", fullscreen))


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)                     # keep any keys this version doesn't know
	cfg.set_value("input", "mouse_sensitivity", mouse_sens)
	cfg.set_value("input", "controller_sensitivity", pad_sens)
	cfg.set_value("input", "gear_lever_sensitivity", gear_sens)
	cfg.set_value("input", "invert_y", invert_y)
	cfg.set_value("graphics", "render_scale", render_scale)
	cfg.set_value("graphics", "brightness", brightness)
	cfg.set_value("graphics", "fov_add", fov_add)
	cfg.set_value("sound", "volume", volume)
	cfg.set_value("input", "local_controls", controls)
	cfg.set_value("display", "split", split)
	cfg.set_value("input", "local_pads", local_pads)
	cfg.set_value("input", "alone_as", alone_as)
	cfg.set_value("driving", "manual_gears", manual_gears)
	cfg.set_value("input", "wheel_for", wheel_for)
	cfg.set_value("input", "wheel", wheel.to_dict())
	cfg.set_value("graphics", "anti_aliasing", anti_aliasing)
	cfg.set_value("graphics", "shadows", shadows)
	cfg.set_value("graphics", "ambient_shading", ambient_shading)
	cfg.set_value("display", "frame_limit", frame_limit)
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.save(PATH)


## Index into PRESETS, or PRESETS.size() for "Custom".
func preset() -> int:
	for i in PRESETS.size():
		var p: Array = PRESETS[i]
		if p[1] == anti_aliasing and p[2] == shadows and p[3] == ambient_shading:
			return i
	return PRESETS.size()


func preset_name() -> String:
	var i := preset()
	return PRESETS[i][0] if i < PRESETS.size() else "Custom"


func set_preset(i: int) -> void:
	var p: Array = PRESETS[clampi(i, 0, PRESETS.size() - 1)]
	anti_aliasing = p[1]
	shadows = p[2]
	ambient_shading = p[3]


## Graphics on the players' views, the sun and the environments.
func apply_graphics(boot: Node) -> void:
	for v: SubViewport in boot.viewports:
		v.scaling_3d_scale = render_scale
		match anti_aliasing:
			0:
				v.msaa_3d = Viewport.MSAA_4X
				v.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			1:
				v.msaa_3d = Viewport.MSAA_2X
				v.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			2:
				v.msaa_3d = Viewport.MSAA_DISABLED
				v.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
			_:
				v.msaa_3d = Viewport.MSAA_DISABLED
				v.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	var world: Node = boot.world
	if world == null:
		return
	var sun := world.get_node_or_null("Sun") as DirectionalLight3D
	if sun != null:
		sun.shadow_enabled = shadows != 2
		if shadows == 0:
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			sun.directional_shadow_max_distance = 150.0
		else:
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			sun.directional_shadow_max_distance = 120.0
	for p in boot.players:
		p.flashlight.shadow_enabled = shadows != 2
	# the level's environment, and each player's copy of it (Mood makes one per camera)
	var envs: Array[Environment] = []
	var we := world.get_node_or_null("Environment") as WorldEnvironment
	if we != null and we.environment != null:
		envs.append(we.environment)
	for p in boot.players:
		if p.cam != null and p.cam.environment != null and not envs.has(p.cam.environment):
			envs.append(p.cam.environment)
	for e in envs:
		e.ssao_enabled = ambient_shading
		e.adjustment_brightness = brightness


## Window mode and frame-rate cap.
func apply_display() -> void:
	Engine.max_fps = 60 if frame_limit == 1 else 0
	# only when it changes: setting it, even to what it is, throws the window's picture away, and at the
	# end of the loading the window stood black until the game's first (slow) picture (List 6, point 1)
	var sync := DisplayServer.VSYNC_ENABLED if frame_limit == 0 else DisplayServer.VSYNC_DISABLED
	if DisplayServer.window_get_vsync_mode() != sync:
		DisplayServer.window_set_vsync_mode(sync)
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if not fullscreen and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MAXIMIZED:
		want = DisplayServer.WINDOW_MODE_MAXIMIZED      # a window made big while it loaded stays so
	if DisplayServer.window_get_mode() != want:
		DisplayServer.window_set_mode(want)


## The whole game's loudness.
func apply_sound() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
