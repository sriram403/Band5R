class_name Boot
extends Node

## Prototype session root: builds the world, the two players and the
## split-screen shell, and owns input-device assignment.

const P1_TINT := Color(0.98, 0.76, 0.30)
const P2_TINT := Color(0.45, 0.82, 0.98)

# Godot's Camera3D.fov is vertical. Each half of a side-by-side split is taller
# than it is wide, so it needs a large vertical FOV to give a sane horizontal
# one; stacked halves are the opposite.
const FOV_SIDE_BY_SIDE := 78.0
const FOV_STACKED := 46.0        # things as large as side by side (529 px a unit there, 556 here), 113 degrees across
const FOV_SOLO := 62.0

## SOLO shows only the player the keyboard currently drives, full screen. It is
## the default when no controller is connected, so testing alone does not
## leave half the screen showing a player nobody is controlling.
enum Layout { SIDE_BY_SIDE, STACKED, SOLO }

var world: Node3D
var builder: LevelBuilder
var camper: Camper
var naresh: Naresh = null           ## once he's found (the fifth rose), or in the Naresh gym
var players: Array[PlayerRig] = []
var devices: Array[InputDevice] = []
var huds: Array[PlayerHUD] = []
var viewports: Array[SubViewport] = []

var split: BoxContainer
var overlay: MenuScreen
var title_view: SharpView   ## the live game behind the title menu (TitleCam)
var title_cam: Camera3D
var _glide := -1.0                 ## 0..1 from the title's view into P1's eyes, else -1
const GLIDE_S := 1.8
const TITLE_FOV := 46.0
var steam_friends: Array = []     ## the Steam friends listed in "Join" / "Invite a friend"
var loading_note := ""            ## what the Loading page says it is doing
var started := false
var paused := false
var kbm_owner := 0                 ## which player the keyboard/mouse drives
## Solo testing: TAB leaves the player you switch away from holding what they
## held (F1 → Puzzles, the first row). The user, 2026-10-07.
var keep_holding := true
var layout: int = Layout.SIDE_BY_SIDE
var views: Array[SharpView] = []

const SENS_STEPS := [0.4, 0.55, 0.7, 0.85, 1.0, 1.2, 1.45, 1.75, 2.1, 2.5]
var mouse_sens := 1.0
var settings := GameSettings.new()   ## the Settings menu's values (user://settings.cfg)
var map_state: MapState
## Menu shown on the overlay: "title", "load", "save", "settings", "pause", "quit_confirm" or "".
var menu := "title"
var menu_sel := 0
var menu_from := "title"          ## where "Back" in the load list returns to
var _saved_sig := ""              ## story signature at the last save/load/new game
var story: Story
var fresh_slot := -1               ## what "fresh_confirm" starts: a journal entry, or -1 for a new game
var _curtain: ColorRect            ## the loading page's black, going slowly off the live game (open_curtain)
var _curtain_t := 0.0
const CURTAIN_HOLD := 0.3          ## the game's first pictures come in jerks: behind the black
const CURTAIN_S := 2.0
static var _opened := false        ## the first title of this start has been shown
var on_closed := func() -> void: leave("the cross")      ## a test swaps it, to live on after the cross
static var as_player := false      ## test only: this start of the scene goes to the title, as a player's does
var _explore_t := 0.0
## A line shown on the pause screen until it is resumed (a controller dropped out).
var pause_note := ""

# Dev capture mode: `--shot` runs a scripted sequence and writes PNGs next to
# the project, so the look can be reviewed without playing.
var shot_mode := false
## Automated play-test running: never grab the mouse (the window sits off screen).
var testing := false
## `-- --freemouse`: never lock the mouse into the window (two game windows side by side on one PC).
var free_mouse := Args.user().has("--freemouse")
var opening_run := false
## Name of the gym (test map) loaded instead of the world, or "" for the game.
## From `-- --gym=<name>`, or set before reloading the scene (the dev menu does;
## "" there means the game world). "?" = nothing requested yet.
static var gym_request := "?"
var gym := ""
## Never named by its class: naming it made every start of the game read 1.2 MB of tests (2 s).
const TEST_CODE := "res://scripts/dev/PlayTest.gd"
const TEST_WORLD := "res://scripts/dev/PlayTestWorld.gd"     ## the older scenarios too: 28000 lines, read only when one of them is asked for

## "Continue" on the title goes on from where the last game was left (SaveGame.BOOKMARK). Off for now (the user, 2027-01-01):
## a start is a new start. The bookmark is still written; true here brings it back. (`with_continue`: a test may.)
const CONTINUE := false
static var with_continue := CONTINUE
const SKIP := preload("res://scripts/dev/SkipTo.gd")

var dev_menu: DevMenu
var _frame := 0
var _shot_n := 0


## The tests that begin as a new game does (the rest stand in a world whose opening is over).
const OPENS := ["opening", "l13_home1", "l14_guide", "l14_yard", "l15_phone", "l15_hold", "l16_net", "m1_wheel", "m1_jump", "m1_wood", "r2_phone"]


static func opens(a: String) -> bool:
	return OPENS.any(func(n: String) -> bool: return a.begins_with("--playtest=" + n))


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	print("[Boot] begins %.1f s after the start" % (t0 / 1000.0))
	SteamLink.boot_ref = weakref(self)
	if gym_request != "?":
		gym = gym_request
	else:
		for a in Args.user():
			if a.begins_with("--gym"):
				gym = a.get_slice("=", 1) if a.contains("=") else "base"
	# online co-op test (scripts/net/NetCoop.gd): its own small map unless a gym was named
	var net_mode := NetCoop.wanted()
	if net_mode != "" and gym == "" and Args.user().has("--nettest"):
		gym = "net"                    # the scripted test of the connection; a game online is the real one (List 16)
	elif net_mode != "" and gym == "":
		seed(NetCoop.WORLD_SEED)       # both PCs must build the same world, down to the colour of each car
	if Args.user().has("--nettest") or Args.user().has("--netopen"):
		testing = true                 # scripted: never grab the mouse
		(load(TEST_CODE) as GDScript).send_window_behind()
	shot_mode = OS.get_cmdline_args().has("--shot") or Args.user().has("--shot")
	var has_playtest := false
	for a in Args.user():
		if a.begins_with("--playtest"):
			has_playtest = true
			opening_run = opens(a)
	opening_run = gym == "" and (opening_run or not has_playtest or SKIP.pending != "")
	if has_playtest:
		# Gym startup runs before the PlayTest node exists. Never capture desktop input.
		testing = not Plant.on("late_test_input")
		(load(TEST_CODE) as GDScript).send_window_behind()  # in place before the world build, not after
	# what a small map may have left switched on for the next one
	Landscape.exact = false
	SnowSlider.snow_at = Callable()
	SpareWheel.hills = false
	PlayerRig.puff_tint = PlayerRig.PUFF
	builder = GymBuilder.new(gym) if gym != "" else LevelBuilder.new()
	var menu_after := menu
	menu = "loading"                    # keys and clicks pick nothing until all of it stands
	_load_begins()
	world = _build_alive()
	# Main runs as PROCESS_MODE_ALWAYS so the pause menu keeps working; the
	# simulation itself must stay pausable or ESC would not actually stop it.
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	var t_enter := Time.get_ticks_msec()
	_enter_alive()
	print("[Boot] world entered the tree in %d ms" % (Time.get_ticks_msec() - t_enter))
	GameSettings.answer_windows()      # as in LevelBuilder._lap: the window still answers

	map_state = MapState.new()
	map_state.name = "MapState"
	map_state.add_to_group("map_state")
	add_child(map_state)
	map_state.setup(builder)
	# the one paper map: on the desk at P2's in a new game (the opening),
	# with P1 otherwise (play-tests, gyms); a load sets its own
	map_state.holder = -1 if opening_run else 0

	_alive()
	var laps := [Time.get_ticks_msec()]       # where the start's time goes after the world itself (2027-01-01)
	_spawn_camper()
	laps.append(Time.get_ticks_msec())
	_alive()
	if _load_page != null:
		DisplayServer.window_set_vsync_mode(_load_sync)
	_load_settings()
	_assign_devices()
	_build_ui()
	laps.append(Time.get_ticks_msec())
	_spawn_players()
	laps.append(Time.get_ticks_msec())
	if gym == "house":
		players[1].flashlight_seconds = 0.0
	if builder.poi.has("naresh_spawn"):
		naresh = Naresh.spawn(world, builder.poi["naresh_spawn"], PI)
	story = Story.new()
	story.name = "Story"
	story.add_to_group("story")
	add_child(story)
	story.setup(self)
	laps.append(Time.get_ticks_msec())
	if opening_run:
		preload("res://scripts/world/HomeStart.gd").begin(self)
	_set_layout(Layout.SOLO if keyboard_shared() and gym != "sledge" else _split_layout())
	# on its own layer above the players' HUDs, so nothing draws over it
	var dev_layer := CanvasLayer.new()
	dev_layer.name = "DevLayer"
	dev_layer.layer = 100
	dev_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(dev_layer)
	dev_menu = DevMenu.new()
	dev_menu.name = "DevMenu"
	dev_menu.boot = self
	dev_layer.add_child(dev_menu)
	if gym != "":
		# straight in: no title menu in a gym
		started = true
		menu = ""
		menu_after = ""              # else the title's menu ran on behind it, unseen: W, E = Quit (the user, 2026-12-25)
		overlay.visible = false
		if has_playtest and not testing:
			# Detect the old ordering before it can actually confine a user's cursor.
			push_error("INPUT GUARD: gym would capture the test mouse")
			get_tree().quit(1)
			return
		if not testing and not shot_mode:
			if not free_mouse:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	Input.joy_connection_changed.connect(_on_joy_changed)
	laps.append(Time.get_ticks_msec())
	print("[Boot] after the world: van %d ms, screens %d, people %d, story %d, the rest %d" % [laps[1] - laps[0], laps[2] - laps[1],
		laps[3] - laps[2], laps[4] - laps[3], laps[5] - laps[4]])
	print("[Boot] world built in %d ms" % (Time.get_ticks_msec() - t0))
	_drop_input()
	menu = menu_after
	load_log["ms"] = Time.get_ticks_msec() - t0
	load_log["gap"] = maxi(load_log["gap"], int((Time.get_ticks_usec() - _drawn_us) / 1000.0))
	print("[Boot] loading page: %s" % load_log)
	_log_first_picture(t0)
	print("[Boot] user data: %s" % OS.get_user_data_dir())
	if OS.get_user_data_dir().to_upper().begins_with("C:"):
		push_warning("User data is on C:. Launch with Play.bat so it stays in MPG/appdata.")
	_refresh_overlay()
	if SaveGame.pending_load >= 0:
		var slot := SaveGame.pending_load
		SaveGame.pending_load = -1
		_apply_load.call_deferred(SaveGame.read(slot), slot == SaveGame.BOOKMARK)
	if shot_mode:
		started = true
		menu = ""
		overlay.visible = false
	if has_playtest and not as_player:
		# a test game may build its world before it is asked for a test: here it stands still until then
		var queue: Variant = (load("res://scripts/dev/TestQueue.gd") as GDScript).get("on")
		if queue != null and is_instance_valid(queue) and not queue.take():
			return                       # another kind of world is wanted: this one goes
	for a in Args.user():
		if a.begins_with("--playtest") and not as_player:
			testing = true
			started = true
			menu = ""
			overlay.visible = false
			var own := a.contains("=")              # every test asked for is a file of its own
			for s in a.get_slice("=", 1).split(","):
				own = own and ResourceLoader.exists("res://scripts/dev/tests/%s.gd" % s)
			var t_read := Time.get_ticks_msec()
			var pt = (load(TEST_CODE if own else TEST_WORLD) as GDScript).new()
			print("[Boot] the tests read in %d ms" % (Time.get_ticks_msec() - t_read))
			pt.boot = self
			add_child(pt)
	# the player's graphics and window choices; tests and captures keep the defaults
	if _minds_the_cross():
		get_tree().auto_accept_quit = false      # the window's cross: _notification
	if not testing and not shot_mode:
		settings.apply_graphics(self)
		settings.apply_display()
		settings.apply_sound()
	if SKIP.pending != "":
		menu = "loading"             # the page stays up until they stand there
		overlay.visible = false
		SKIP.land.call_deferred(self)
		return
	if menu == "title" and not started:
		show_title()
		if not _opened:
			open_curtain()
		_opened = true
	if _curtain == null:
		_drop_curtain()          # straight into a gym or a test: the loading page goes now
	if net_mode != "":
		var net := NetCoop.new()
		net.name = "NetCoop"
		net.boot = self
		add_child(net)


## The load as the player feels it: until the first picture is really drawn.
func _log_first_picture(t0: int) -> void:
	await RenderingServer.frame_post_draw
	print("[Boot] load total %.1f s (first picture), %.1f s since the game started" % [
		(Time.get_ticks_msec() - t0) / 1000.0, Time.get_ticks_msec() / 1000.0])
	print("[Boot] window active: %s" % get_window().has_focus())      # false while you play in it = the view cannot turn


# --- the loading page, alive ------------------------------------------------------

## The loading page is drawn again after each piece of the world (nothing of it is in the tree yet). No frame of the game
## passes meanwhile, so nobody ever meets half a world. A second thread for the building was 2 to 3 times slower.
static var load_log := {}               ## the last load: pictures drawn, longest still stretch, whole time (ms)
static var planted_frozen := false      ## true = the page stands still, as before List 8 (the fault put back)
var _load_page: Control
var _load_step := 0                     ## into Start.STEPS; written by the building thread
var _load_from := 0.0                   ## of the bar: what reading the scripts had filled
var _drawn_us := 0
var _load_sync := DisplayServer.VSYNC_ENABLED       ## the player's own setting, put back after the build


func _load_begins() -> void:
	load_log = {"pictures": 0, "gap": 0, "steps": [], "ms": 0}
	_drawn_us = Time.get_ticks_usec()
	if planted_frozen or DisplayServer.get_name() == "headless" or Engine.get_write_movie_path() != "":
		return
	_load_page = _start_page() as Control
	if _load_page != null:
		_load_from = (_load_page.get_node("Mark/Bar") as Node2D).scale.x
		# waiting for the screen at every picture would hold the builder up
		_load_sync = DisplayServer.window_get_vsync_mode()
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)


func _build_alive() -> Node3D:
	if _load_page == null:
		return builder.build()
	builder.grew = func() -> void:
		_world_grew(builder.world)
		_alive()
	var made := builder.build()
	made.child_order_changed.disconnect(builder.grew)
	builder.grew = Callable()
	return made


## A piece was put into the world: which step is that?
func _world_grew(w: Node3D) -> void:
	if w == null:                       # still at the roads
		return
	var nm := String(w.get_child(-1).name) if w.get_child_count() > 0 else ""
	for k in range(_load_step + 1, MenuScreen.START.STEPS.size()):
		if MenuScreen.START.STEPS[k][0] == nm:
			_load_step = k
			return


## Into the tree in one go, as ever; the page draws whenever one more piece is ready.
func _enter_alive() -> void:
	if _load_page != null:
		_load_step = MenuScreen.START.STEPS.size() - 1
		for n in world.get_children():
			n.ready.connect(_alive, CONNECT_ONE_SHOT)
			for m in n.get_children():
				m.ready.connect(_alive, CONNECT_ONE_SHOT)
	add_child(world)


## Draw the loading page now, at most 12 times a second: each picture costs the builder a little.
func _alive() -> void:
	var now := Time.get_ticks_usec()
	if _load_page == null or now - _drawn_us < 80000:
		return
	var delta := (now - _drawn_us) / 1000000.0
	load_log["pictures"] += 1
	if int(delta * 1000.0) > load_log["gap"]:
		load_log["gap"] = int(delta * 1000.0)
		load_log["gap_at"] = Time.get_ticks_msec()      # the still stretch ended here
	if load_log["steps"].is_empty() or load_log["steps"][-1][0] != _load_step:
		load_log["steps"].append([_load_step, Time.get_ticks_msec()])
	_drawn_us = now
	MenuScreen.START.roll(_load_page, lerpf(_load_from, 1.0, MenuScreen.START.STEPS[_load_step][1]), _load_step, delta)
	GameSettings.answer_windows()
	RenderingServer.force_draw(true, delta)


## What was pressed while the page was up reaches nobody.
func _drop_input() -> void:
	get_viewport().set_disable_input(true)
	Input.flush_buffered_events()
	get_viewport().set_disable_input(false)


# --- world ---------------------------------------------------------------------

func _spawn_camper() -> void:
	camper = Camper.new()
	camper.name = "Camper"
	world.add_child(camper)
	camper.transform = builder.camper_spawn
	if opening_run:
		camper.fuel = 6.0


func _spawn_players() -> void:
	var tints := [P1_TINT, P2_TINT]
	for i in 2:
		var p := PlayerRig.new()
		p.name = "Player%d" % (i + 1)
		world.add_child(p)
		p.set_player_index(i)
		p.recolor(tints[i])
		p.dev = devices[i]
		p.transform = builder.player_spawns[i]
		if opening_run and i == 1:
			var house := world.get_node_or_null("P2Home") as HouseInterior
			if house != null:
				var look := house.global_basis * Vector3(-0.5, 0, -1.5)
				p.global_transform = Transform3D(Basis.looking_at(look.normalized(), Vector3.UP),
					house.to_global(Vector3(-2.5, 0.25, -0.5)))
				p.flashlight_seconds = 0.0
		p.yaw = p.transform.basis.get_euler().y
		players.append(p)

		var cam := Camera3D.new()
		cam.name = "Cam%d" % (i + 1)
		cam.fov = FOV_SIDE_BY_SIDE
		p.base_fov = FOV_SIDE_BY_SIDE
		cam.near = 0.06
		cam.far = 5000.0      # across the 4 km map to the backdrop ridges and the sea horizon
		cam.cull_mask = PlayerRig.cull_mask_for(i)
		cam.add_to_group("player_cams")
		# The rig places this camera itself every rendered frame from
		# interpolated transforms; engine interpolation on top would add lag.
		cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		viewports[i].add_child(cam)
		cam.current = true
		p.set_view_camera(cam)

		huds[i].setup(p, camper, _hud_title(i), tints[i])


func _hud_title(i: int) -> String:
	if devices[i].kind == InputDevice.Kind.KBM and devices[1 - i].kind == InputDevice.Kind.KBM:
		return "P%d  Keyboard + Mouse  (TAB switches player)" % (i + 1)
	return "P%d  %s" % [i + 1, devices[i].label()]


# --- devices -------------------------------------------------------------------

func _assign_devices() -> void:
	# online has its own choice (NetCoop)
	var online := NetCoop.wanted() != ""
	devices = InputDevice.arrange(0 if online else settings.controls, _pads(), [], _pad_wishes(_pads()))
	_find_keyboard(0 if online else settings.alone_as)


## The gamepads there are; a play-test's pretend ones (plugged in through _on_joy_changed) count too.
var _test_pads: Array[int] = []
var _only_test_pads := false

func _pads() -> Array[int]:
	var out: Array[int] = []
	if not _only_test_pads:
		out = InputDevice.gamepads()
	for id in _test_pads:
		if not id in out:
			out.append(id)
	return out


## The pad each player had last time, if it is there.
func _pad_wishes(pads: Array[int]) -> Array[int]:
	return [InputDevice.pad_called(settings.local_pads[0], pads), InputDevice.pad_called(settings.local_pads[1], pads)]


## Both players on the one keyboard: a person alone, TAB switches.
func keyboard_shared() -> bool:
	return devices.size() == 2 and devices[0].kind == InputDevice.Kind.KBM and devices[1].kind == InputDevice.Kind.KBM


## The keyboard's player: whoever TAB chose while it is shared, else the one who has it.
func _find_keyboard(shared_owner := 0) -> void:
	kbm_owner = shared_owner if keyboard_shared() else (1 if devices[1].kind == InputDevice.Kind.KBM else 0)
	_apply_kbm_owner()


## Controller speed and the up / down direction, on every device.
func _look_settings() -> void:
	for d in devices:
		d.invert_y = settings.invert_y
		if d.kind == InputDevice.Kind.PAD:
			d.look_sensitivity = settings.pad_sens


func _apply_kbm_owner() -> void:
	_look_settings()
	for i in devices.size():
		var d := devices[i]
		if d.kind == InputDevice.Kind.KBM:
			d.active = (i == kbm_owner)
			d.look_sensitivity = mouse_sens
		else:
			d.active = true
	if title_view != null and title_view.visible:
		for d in devices:
			d.active = false
	_attach_wheel()


func _load_settings() -> void:
	settings.load_file()
	mouse_sens = settings.mouse_sens
	if testing:
		settings.controls = 0       # play-tests start the same on every PC
		settings.local_pads.assign(["", ""])
		settings.alone_as = 0
		settings.wheel = WheelInput.new()      # and without a racing wheel, whatever is saved or plugged in
		settings.wheel_for = 1


func _sensitivity_step() -> int:
	var idx := 0
	for k in SENS_STEPS.size():
		if absf(SENS_STEPS[k] - mouse_sens) < absf(SENS_STEPS[idx] - mouse_sens):
			idx = k
	return idx


func _step_sensitivity(dir: int) -> void:
	mouse_sens = SENS_STEPS[clampi(_sensitivity_step() + dir, 0, SENS_STEPS.size() - 1)]
	_apply_kbm_owner()
	settings.mouse_sens = mouse_sens
	settings.save()
	if paused or menu == "settings":
		_refresh_overlay()


func _on_joy_changed(device: int, connected: bool) -> void:
	if _wheel_changed(device, connected):
		return      # a racing wheel is nobody's controller
	if has_node("NetCoop"):
		return      # online: each PC's player keeps the controls chosen in the Play online menu
	if devices.size() != 2:
		return
	if testing:
		_test_pads.erase(device)
		if connected:
			_test_pads.append(device)
	if connected and device in _pads():
		if keyboard_shared():
			_use_devices(settings.controls)
			if not keyboard_shared():        # one keyboard for both was chosen: a pad lying about changes nothing
				_set_layout(_split_layout())
				if pause_note.contains("controller disconnected"):
					pause_note = "The controller is back."
		elif settings.controls == 2 and not (devices[0].kind == InputDevice.Kind.PAD and devices[1].kind == InputDevice.Kind.PAD):
			_use_devices(2)
	elif not connected:
		var lost := -1
		for i in 2:
			if devices[i].kind == InputDevice.Kind.PAD and devices[i].pad == device:
				lost = i
		if lost >= 0:
			# a player's pad dropped out (flat battery, cable): pause, like a
			# console does, and hand them another pad if there is one, else the
			# keyboard (shared: solo view, TAB switches) until one is plugged in.
			_use_devices(settings.controls, device)
			if keyboard_shared():
				_set_layout(Layout.SOLO)
			if started and not paused:
				_toggle_pause()
			if keyboard_shared():
				pause_note = "Player %d's controller disconnected. Reconnect it to carry on in split-screen, or play on alone (TAB switches player). Or choose anew: Who plays with what." % (lost + 1)
			else:
				pause_note = "Player %d's controller disconnected. Player %d now plays with %s." % [lost + 1, lost + 1,
					"the keyboard and mouse" if devices[lost].kind == InputDevice.Kind.KBM else "the other controller"]
	_sides_plugged(-1 if connected else device)
	_refresh_overlay()


## Hand out keyboard and gamepads anew (`gone`: a pad just unplugged). Who has the keyboard now keeps it if it gets shared.
## `now`: what each player holds and keeps, where that is not simply what they have (_sides_done).
func _use_devices(choice: int, gone := -1, now: Array[InputDevice] = []) -> void:
	var pads := _pads()
	pads.erase(gone)
	var was := devices
	var was_active := [was[0].active, was[1].active]
	devices = InputDevice.arrange(choice, pads, now if now.size() == 2 else was, _pad_wishes(pads))
	for i in players.size():
		players[i].dev = devices[i]
	_find_keyboard(kbm_owner)
	for i in 2:
		if devices[i].active and (devices[i] != was[i] or not was_active[i]) and not Plant.on("swap_press"):
			devices[i].take_over()          # what is held down now is not a new press
		if i < players.size() and devices[i] != was[i] and players[i].map_open:
			players[i].set_map_open(true)   # it stays up, with the new device's key under it
	for i in huds.size():
		if huds[i]._who != null:
			huds[i]._who.text = _hud_title(i)


## One player's controls set from outside (play-tests).
func _set_p2_device(d: InputDevice) -> void:
	devices[1] = d
	if players.size() > 1:
		players[1].dev = d
	_find_keyboard()
	if huds.size() > 1:
		huds[0]._who.text = _hud_title(0)
		huds[1]._who.text = _hud_title(1)


## The Settings row: the choice, and what is missing for it.
func _controls_row() -> String:
	var found := _pads().size()
	var note := ""
	if has_node("NetCoop"):
		note = "  (not online)"
	elif found == 0:
		note = "" if settings.controls == 3 else "  (none found)"
	elif settings.controls == 2 and found == 1:
		note = "  (only one found)"
	return GameSettings.CONTROL_NAMES[settings.controls] + note


# --- ui ------------------------------------------------------------------------

func _build_ui() -> void:
	var back := ColorRect.new()
	back.name = "Letterbox"
	back.color = Color(0.05, 0.05, 0.07)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)

	split = BoxContainer.new()
	split.name = "Split"
	split.vertical = false
	split.set_anchors_preset(Control.PRESET_FULL_RECT)
	split.add_theme_constant_override("separation", 4)
	split.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(split)

	for i in 2:
		var svc := SharpView.new()
		svc.name = "View%d" % (i + 1)
		svc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		split.add_child(svc)
		views.append(svc)

		var sv := SubViewport.new()
		sv.name = "Viewport%d" % (i + 1)
		sv.handle_input_locally = false
		sv.physics_object_picking = false
		sv.own_world_3d = false          # share the root World3D with the level
		sv.msaa_3d = Viewport.MSAA_4X
		sv.positional_shadow_atlas_size = 2048
		sv.audio_listener_enable_3d = (i == 0)
		svc.hold(sv)
		viewports.append(sv)

		var hud := PlayerHUD.new()
		hud.name = "HUD%d" % (i + 1)
		sv.add_child(hud)
		huds.append(hud)

	overlay = MenuScreen.new(self)
	add_child(overlay)


## The title: the game itself, already running, seen from the yard. Its own
## camera over the players' views; New game glides it into P1's eyes.
func show_title() -> void:
	started = false
	menu = "title"
	menu_sel = 0
	for d in devices:
		d.active = false             # nobody walks off behind the menu
	if title_view == null:
		title_view = SharpView.new()
		title_view.name = "TitleView"
		title_view.drop_when_hidden = true
		title_view.set_anchors_preset(Control.PRESET_FULL_RECT)
		title_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(title_view)
		move_child(title_view, overlay.get_index())
		var sv := SubViewport.new()
		sv.name = "TitleViewport"
		sv.msaa_3d = viewports[0].msaa_3d
		sv.screen_space_aa = viewports[0].screen_space_aa
		sv.scaling_3d_scale = viewports[0].scaling_3d_scale
		sv.positional_shadow_atlas_size = 2048
		title_view.hold(sv)
		title_cam = Camera3D.new()
		title_cam.name = "TitleCam"
		title_cam.fov = TITLE_FOV
		title_cam.near = 0.06
		title_cam.far = 5000.0
		title_cam.cull_mask = PlayerRig.cull_mask_for(0)
		title_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		sv.add_child(title_cam)
		title_cam.current = true
	title_view.visible = true
	split.visible = false
	overlay.visible = true
	overlay.modulate.a = 1.0
	_glide = -1.0
	_title_frame(0.0)
	_refresh_overlay()


## From the loading page to the title: its black stays, behind the menu's words, and fades off the running game.
## The loading page itself (Start.STAYS) still hangs over all of it and goes only once the menu's words are
## surely drawn under it: first its bar and note, then the page, then the black, then the entries come.
func open_curtain() -> void:
	if _curtain != null:
		_curtain.queue_free()
	_curtain = ColorRect.new()
	_curtain.name = "Curtain"
	_curtain.color = Color.BLACK
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_curtain)
	move_child(_curtain, overlay.get_index())
	_curtain_t = 0.0
	_curtain_frame(0.0)


func _curtain_frame(delta: float) -> void:
	_curtain_t += minf(delta, 0.05)          # a long first frame must not swallow the fade
	var open := smoothstep(0.0, 1.0, (_curtain_t - CURTAIN_HOLD) / CURTAIN_S)
	_curtain.modulate.a = 1.0 - open
	overlay.show_panel(open)
	overlay.show_rest(smoothstep(0.75, 1.0, open))
	var page := _start_page()
	if page != null:
		if _curtain_t >= CURTAIN_HOLD:
			page.get_parent().queue_free()
		else:
			for nm in ["Mark", "Note"]:
				(page.get_node(nm) as CanvasItem).modulate.a = 1.0 - smoothstep(0.0, CURTAIN_HOLD * 0.8, _curtain_t)
	if open >= 1.0:
		_drop_curtain()


func _drop_curtain() -> void:
	if _curtain != null:
		_curtain.queue_free()
		_curtain = null
	if _start_page() != null:
		_start_page().get_parent().queue_free()
	overlay.show_panel(1.0)
	overlay.show_rest(1.0)


func _start_page() -> Node:
	return get_tree().root.get_node_or_null(MenuScreen.START.STAYS + "/StartPage")


## Where the title camera stands: the yard, the van on the right of the menu.
func title_pose() -> Transform3D:
	if not builder.poi.has("title_eye"):
		return players[0].cam.global_transform
	var eye: Vector3 = builder.poi["title_eye"]
	return Transform3D(Basis.looking_at(builder.poi["title_look"] - eye, Vector3.UP), eye)


func _title_frame(delta: float) -> void:
	var pose := title_pose()
	# a breath of movement, so the picture is alive
	var t := Time.get_ticks_msec() * 0.001
	pose.origin += pose.basis.x * sin(t * 0.21) * 0.16 + pose.basis.y * sin(t * 0.33) * 0.05
	if _glide < 0.0:
		title_cam.global_transform = pose
		title_cam.fov = TITLE_FOV
		return
	_glide = minf(1.0, _glide + delta / GLIDE_S)
	var k := smoothstep(0.0, 1.0, _glide)
	var eyes: Camera3D = players[kbm_owner if keyboard_shared() else 0].cam      # whose view the game opens on
	title_cam.global_transform = pose.interpolate_with(eyes.global_transform, k)
	title_cam.fov = lerpf(TITLE_FOV, eyes.fov, k)
	overlay.modulate.a = 1.0 - smoothstep(0.0, 0.25, _glide)
	if _glide >= 1.0:
		_in_game()
		for d in devices:
			if d.active:
				d.take_over()        # the Enter or A that started it is no jump


func _refresh_overlay() -> void:
	if overlay != null:
		overlay.refresh()


# --- loop ----------------------------------------------------------------------

func _physics_process(_delta: float) -> void:
	if not get_tree().paused:
		GameClock.tick(_delta)
	# Boot sits above the world in the tree, so this runs before any player or
	# vehicle reads input in the same physics tick.
	for d in devices:
		d.poll()
	# fill the paper map in as the players travel
	_explore_t -= _delta
	if _explore_t <= 0.0 and started and map_state != null:
		_explore_t = 0.4
		var where := []
		for p in players:
			where.append(p.global_position)
		map_state.explore(where)


## The Steam friend lists (Join, Invite a friend) update by themselves while open.
const FRIENDS_REFRESH_S := 2.0
var _friends_t := 0.0


func _live_friend_lists(delta: float) -> void:
	if menu != "steam_friends" and menu != "steam_invite":
		_friends_t = 0.0
		return
	_friends_t += delta
	if _friends_t < FRIENDS_REFRESH_S:
		return
	_friends_t = 0.0
	var fresh: Array = SteamLink.friends_hosting() if menu == "steam_friends" else SteamLink.friends_to_invite()
	if fresh == steam_friends:
		return
	# keep the highlight on the same friend (or on Back) when the list changes under it
	var picked: Variant = steam_friends[menu_sel][1] if menu_sel < steam_friends.size() else null
	steam_friends = fresh
	menu_sel = steam_friends.size()          # Back
	for i in steam_friends.size():
		if steam_friends[i][1] == picked:
			menu_sel = i
	_refresh_overlay()


## What the mouse sends in the first seconds of a game, for the log (the user, Dec 29: "the cam is not moving").
var _mouse_n := 0
var _mouse_px := 0.0
var _mouse_t := 0.0

func _log_mouse(delta: float) -> void:
	if not started or _mouse_t > 30.0:
		return
	var before := floori(_mouse_t / 3.0)
	_mouse_t += delta
	if floori(_mouse_t / 3.0) > before:
		print("[mouse] %d moves, %d px, mode %d, window focused %s, paused %s, active %s, player %d turned to %.2f" % [_mouse_n, int(_mouse_px), Input.mouse_mode,
			get_window().has_focus(), paused, devices.map(func(d: InputDevice) -> bool: return d.active), kbm_owner + 1, players[kbm_owner].yaw])


func _process(_delta: float) -> void:
	_log_mouse(_delta)
	if Engine.get_process_frames() % 60 == 0:
		GameSettings.end_without_window()      # closed in the last moment of the loading
	_live_friend_lists(_delta)
	if shot_mode:
		_shot_sequence()
		return

	if title_view != null and title_view.visible:
		_title_frame(_delta)
	if _curtain != null:
		_curtain_frame(_delta)
	_setup_frame(_delta)
	_menu_pad(_delta)
	if menu == "wheel":
		overlay.show_feel(settings.wheel)
	if not started:
		return

	if not paused and Input.is_key_pressed(KEY_F3):
		_teleport_to_camper()


## "Play online": restart the scene as a new game, hosting or joining (NetCoop reads the mode).
func _start_online(mode: String) -> void:
	NetCoop.menu_mode = mode
	gym_request = ""
	reload_with_loading("Getting the online game ready...")


## Online: the lobby page over the map, everything else held still until the host starts.
func enter_lobby() -> void:
	if paused:
		_toggle_pause()
	started = false
	menu = "lobby"
	menu_sel = 0
	overlay.visible = true
	get_tree().paused = true
	if not free_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh_overlay()


func leave_lobby() -> void:
	get_tree().paused = false
	if gym == "" and not testing:
		_in_game()                   # from the title's own picture into the players' eyes
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		(get_node("NetCoop") as NetCoop).only_my_view()
	started = true
	menu = ""
	overlay.visible = false
	_refresh_overlay()          # the mouse stays free until you click into the game window


## Back to the title menu without closing the game: the world is built fresh, as when the game starts.
func to_main_menu() -> void:
	gym_request = ""
	reload_with_loading("Back to the main menu...")


## The loading page over everything, with these words.
func _cover(what: String) -> void:
	if _start_page() == null:
		MenuScreen.START.hang(get_tree(), MenuScreen.START.page())
	if not Plant.on("load_steps"):
		MenuScreen.START.say(_start_page() as Control, what)


## Rebuilding the world takes ~4 s (roads, terrain, 53k trees; measured 2026-12-19): show "Loading" at once, so the
## pick never looks frozen, then rebuild. Keys and clicks are ignored meanwhile (menu "loading").
func reload_with_loading(what: String) -> void:
	if menu == "loading":
		return
	menu = "loading"
	overlay.visible = true
	overlay.modulate.a = 1.0
	loading_note = what
	_refresh_overlay()
	if not free_mouse and not testing:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_cover(what)
	for i in 2:                      # let the loading screen reach the window before the long build
		await get_tree().process_frame
	get_tree().paused = false
	if builder != null:
		builder.keep_scenery()       # the ground and trees go straight into the next world (LevelBuilder)
	get_tree().reload_current_scene()


func _toggle_online_controls() -> void:
	NetCoop.save_controls("kbm" if NetCoop.saved_controls() == "pad" else "pad")
	Sfx.play_ui("ui_move")
	_refresh_overlay()


## Into the game. From the title the camera glides into P1's eyes first: no
## loading, the game was there all along. A load goes straight in.
func _begin(at_once := false) -> void:
	menu = ""
	if title_view != null and title_view.visible and not at_once and not Plant.on("title_cut"):
		if _glide < 0.0:
			_glide = 0.0
		return
	_in_game()


func _in_game() -> void:
	_glide = -1.0
	_drop_curtain()
	started = true
	menu = ""
	if title_view != null:
		title_view.visible = false
	split.visible = true
	overlay.visible = false
	overlay.modulate.a = 1.0
	_apply_kbm_owner()
	if not testing:
		if not free_mouse:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	mark_saved()


# --- the racing wheel ------------------------------------------------------------

## A wheel with pedals (core/WheelInput.gd) is an extra on one player's own device: it drives the van and nothing else,
## the menus neither.
const WHEEL_ROW := 16                    ## its row in the Settings menu
const SPLIT_ROW := 17
var test_f2_keeps := false              ## test only: F2 is remembered in a test run too
const WHEEL_SETUP_ROW := 9               ## "Set up the wheel" on its own page
const WHEEL_RESET_ROW := 10              ## "Back to normal feel"
const WHEEL_FEEL := {                    ## row on that page: [field of WheelInput.FEEL, one step]
	1: ["turn", 0.1], 2: ["steer_curve", 0.1], 3: ["steer_dead", 0.01], 4: ["gas_curve", 0.1],
	5: ["brake_curve", 0.1], 6: ["pedal_dead", 0.01], 8: ["bite", 0.05],
}
var _settings_from := "title"            ## where Settings goes back to, while a wheel page is open
var _wheel_setup: WheelSetup = null      ## only while its page is up
var _setup_ids: Array[int] = []          ## the joypads it listens to
var _setup_seen: Array = []              ## what the page shows now
var _note_under := ""                    ## the pause note the wheel's took the place of (a pad lost before it)
var _test_wheels: Array[int] = []       ## a play-test's pretend wheels, plugged in or not


## Lend the wheel to its player, and take it from the other. Safe at any time, as often as wanted.
func _attach_wheel() -> void:
	var w := settings.wheel
	var to: InputDevice = null
	if w.is_set_up():
		w.find()               # its number changes with what else is plugged in
		if w.present() and settings.wheel_for > 0:
			if has_node("NetCoop"):
				to = (get_node("NetCoop") as NetCoop).local_dev
			elif devices.size() == 2:
				to = devices[kbm_owner if keyboard_shared() else settings.wheel_for - 1]
	for d in devices:
		var lent: WheelInput = w if d == to else null
		if d.wheel != lent:
			d.wheel = lent


func _wheel_lent() -> bool:
	return devices.any(func(d: InputDevice) -> bool: return d.wheel != null)


## A racing wheel's joypad number. In a play-test only the pretend ones: the PC's own wheel may have a test pad's number.
func _is_wheel(device: int) -> bool:
	if device == settings.wheel.id or device in _test_wheels:
		return true
	if InputDevice.is_gamepad(device):
		return false               # a real one may get the number a wheel had
	return device in _setup_ids or (not testing and WheelInput.looks_like_wheel(device))


## Something was plugged in or out. True if it was a wheel.
func _wheel_changed(device: int, connected: bool) -> bool:
	var w := settings.wheel
	var is_one := _is_wheel(device)
	var had := _wheel_lent()
	if testing and is_one:
		if not device in _test_wheels:
			_test_wheels.append(device)
		w.pinned = connected
		w.id = device if connected else -1
	_attach_wheel()
	if menu == "wheel_setup" and _wheel_setup != null:
		if _wheel_setup.step > 0:              # it waits for its wheel and goes on by itself
			for id in _wheel_ids():
				if not id in _setup_ids:
					_setup_ids.append(id)
		elif _wheel_ids() != _setup_ids:
			_start_wheel_setup()
	if had and not _wheel_lent() and started:
		if not paused:
			_toggle_pause()
		_note_under = pause_note
		pause_note = "The racing wheel was unplugged. Plug it back in to go on with it, or drive with your other controls."
	elif not had and _wheel_lent() and pause_note.begins_with("The racing wheel"):
		pause_note = _note_under
	if is_one:
		_wheel_new_ms = Time.get_ticks_msec()
		_refresh_overlay()
	return is_one


func _wheel_ids() -> Array[int]:
	return _test_wheels.duplicate() if testing else WheelInput.candidates()


func _wheel_value() -> String:
	if not settings.wheel.is_set_up():
		return "Not set up"
	if settings.wheel_for == 0:
		return "Off"
	return "Player %d" % settings.wheel_for + ("" if settings.wheel.present() else "  (not plugged in)")


func _wheel_note() -> String:
	var w := settings.wheel
	if not w.is_set_up():
		return "Plug the wheel in, then pick \"Set up the wheel\"."
	var called := w.name if w.name != "" else "The wheel"
	return "%s is %s." % [called, "plugged in" if w.present() else "not plugged in"]


## The wheel page: [label, value, arrows, what it does].
func _wheel_rows() -> Array:
	var w := settings.wheel
	var pedal := w.axes.has("clutch")
	var whose := "The wheel drives Bessi. Walking and looking stay on that player's other controls."
	if has_node("NetCoop"):
		whose += " Online it is always yours, unless it is off."
	elif keyboard_shared():
		whose += " While you share one keyboard, the wheel goes along with it."
	return [
		["Used by", "Nobody" if settings.wheel_for == 0 else "Player %d" % settings.wheel_for, "<>", whose],
		["Steering amount", _percent(w.turn), "<>", "Higher: you turn the wheel less for the same bend."],
		["Steering soft middle", "Off" if w.steer_curve < 1.05 else _percent((w.steer_curve - 1.0) / 1.5), "<>",
			"Higher: calmer round the middle, for driving straight. Full lock stays the same."],
		["Steering dead spot", _percent(w.steer_dead), "<>", "How far the wheel turns from the middle before Bessi steers."],
		["Gas pedal feel", _pedal_feel(w.gas_curve), "<>", "Quicker: a light press already does a lot. Gentler: it comes slowly at first."],
		["Brake pedal feel", _pedal_feel(w.brake_curve), "<>", "Quicker: a light press already does a lot. Gentler: it comes slowly at first."],
		["Pedal dead spot", _percent(w.pedal_dead), "<>", "How much of a pedal's way does nothing, at the top and at the bottom."],
		["Clutch", "No clutch pedal" if not pedal else "Pedal" if w.real_clutch else "Automatic", "<>" if pedal else "",
			"Pedal: you press the clutch yourself to change gear. It needs Bessi's gears on Manual, in Settings."],
		["Clutch bite point", _percent(w.bite) + " down" if pedal else "No clutch pedal", "<>" if pedal else "",
			"How far down the pedal the clutch bites: there the bar below reaches its mark."],
		["Set up the wheel", "", ">", "Shows the game which pedal, gear and button is which. The feel above stays."],
		["Back to normal feel", "", ">", "Puts everything from the steering to the bite point back as it was at first."],
		["Back", "", "", ""],
	]


func _percent(k: float) -> String:
	return "%d %%" % roundi(k * 100.0)


func _pedal_feel(curve: float) -> String:
	if absf(curve - 1.0) < 0.05:
		return "Normal"
	return "%s, %s" % ["Quicker" if curve < 1.0 else "Gentler", _percent(absf(curve - 1.0))]


func _wheel_adjust(row: int, dir: int) -> void:
	var w := settings.wheel
	match row:
		0:
			settings.wheel_for = wrapi(settings.wheel_for + dir, 0, 3)
			_attach_wheel()
		7:
			if not w.axes.has("clutch"):
				return
			w.real_clutch = not w.real_clutch
		WHEEL_SETUP_ROW:
			if dir > 0:
				_start_wheel_setup()
			return
		WHEEL_RESET_ROW:
			if dir < 0:
				return
			w.reset_feel()
		_:
			if not WHEEL_FEEL.has(row) or (row == 8 and not w.axes.has("clutch")):
				return
			var what: String = WHEEL_FEEL[row][0]
			var step: float = WHEEL_FEEL[row][1]
			var ends: Array = WheelInput.FEEL[what]          # [normal, least, most]
			w.set(what, clampf(snappedf(float(w.get(what)) + dir * step, step), ends[1], ends[2]))
	Sfx.play_ui("ui_move")
	settings.save()
	_refresh_overlay()


## A row that does something instead of holding a value.
func _row_opens(row: int) -> bool:
	return row in ([WHO_ROW, WHEEL_ROW] if menu == "settings" else [WHEEL_SETUP_ROW, WHEEL_RESET_ROW])


## How the row is changed (MenuRows): "choice", "slider", "open" a page, or "fixed" when there is nothing to change.
func _row_kind(row: int) -> String:
	if _row_opens(row):
		return "open"
	if menu == "wheel" and row in [7, 8] and not settings.wheel.axes.has("clutch"):
		return "fixed"
	return "choice" if _slider(row).is_empty() else "slider"


## A row on a scale: [the step it is at, the last step]; empty for any other.
func _slider(row: int) -> Array:
	var s := settings
	if menu == "wheel":
		if not WHEEL_FEEL.has(row) or (row == 8 and not s.wheel.axes.has("clutch")):
			return []
		var ends: Array = WheelInput.FEEL[WHEEL_FEEL[row][0]]
		var one: float = WHEEL_FEEL[row][1]
		return [roundi((float(s.wheel.get(WHEEL_FEEL[row][0])) - ends[1]) / one), roundi((ends[2] - ends[1]) / one)]
	match row:                       # the ends and steps of _settings_adjust
		4: return [roundi((s.render_scale - 0.5) / 0.1), 5]
		5: return [roundi((s.brightness - 0.7) / 0.05), 14]
		6: return [roundi((s.fov_add + 10.0) / 2.0), 15]
		9: return [_sensitivity_step(), SENS_STEPS.size() - 1]
		10: return [roundi((s.pad_sens - 0.4) / 0.1), 21]
		11: return [roundi((s.gear_sens - 0.3) / 0.1), 22]
		13: return [roundi(s.volume / 0.1), 10]
	return []


## The slider dragged to 0..1 of its way.
func _slide(row: int, k: float) -> void:
	var at := _slider(row)
	if at.is_empty():
		return
	var by := roundi(k * float(at[1])) - int(at[0])
	if by != 0:
		_row_adjust(row, by)


## Left / right by a key or a pad.
func _row_key(dir: int) -> void:
	overlay.reveal()                 # the mouse wheel may have scrolled it out of sight
	_row_adjust(menu_sel, dir)


## Left / right on a page with values.
func _row_adjust(row: int, dir: int) -> void:
	if menu == "wheel":
		_wheel_adjust(row, dir)
	else:
		_settings_adjust(row, dir)


func _open_wheel_page() -> void:
	_settings_from = menu_from
	_attach_wheel()
	_open_menu("wheel", "settings")
	if not settings.wheel.is_set_up():
		menu_sel = WHEEL_SETUP_ROW
		_refresh_overlay()


func _start_wheel_setup() -> void:
	_setup_ids = _wheel_ids()
	_wheel_setup = WheelSetup.new()
	if not _setup_ids.is_empty():
		_wheel_setup.start(_setup_ids)
	_setup_seen = _setup_state()
	_open_menu("wheel_setup", "wheel")


## [step, title, hint, can it be skipped]; empty without a wheel.
func _setup_state() -> Array:
	if _wheel_setup == null or _setup_ids.is_empty():
		return []
	return [_wheel_setup.step, _wheel_setup.title(), _wheel_setup.hint(), _wheel_setup.can_skip()]


func _setup_words() -> Array:
	if _setup_seen.is_empty():
		return ["", "No wheel found", "Plug it in and switch it on. It must be in its normal PC mode, not in Xbox mode. This page goes on by itself."]
	return ["Step %d of %d" % [int(_setup_seen[0]) + 1, WheelSetup.STEPS.size()], _setup_seen[1], _setup_seen[2]]


func _setup_skippable() -> bool:
	return not _setup_seen.is_empty() and bool(_setup_seen[3])


func _setup_frame(delta: float) -> void:
	if _wheel_setup == null:
		return
	if menu != "wheel_setup":
		_wheel_setup = null          # left, by whatever way
		_setup_ids = []
		return
	if _setup_ids.is_empty():
		return
	_wheel_setup.tick(delta)
	_setup_moved()
	if _wheel_setup != null:
		overlay.show_level(_wheel_setup.level(), delta)


## Show the step it is at now, or end when it was the last.
func _setup_moved() -> void:
	if _wheel_setup.done():
		_wheel_learned()
		return
	var now := _setup_state()
	if now == _setup_seen:
		return
	var could := _setup_skippable()
	if now[0] != _setup_seen[0]:
		Sfx.play_ui("ui_move")
	_setup_seen = now
	if _setup_skippable() != could:
		menu_sel = maxi(menu_sel - 1, 0) if could else 0      # "Skip" stands first while there is one
	_refresh_overlay()


func _wheel_learned() -> void:
	var w := _wheel_setup.wheel
	w.copy_feel(settings.wheel)
	if w.guid == "":
		w.guid = Input.get_joy_guid(w.id)
	if w.name == "":
		w.name = Input.get_joy_name(w.id)
	w.pinned = testing           # a pretend wheel is in no list of joypads
	_wheel_setup = null
	_setup_ids = []
	settings.wheel = w
	if settings.wheel_for == 0:
		settings.wheel_for = 1
	if not w.gate.is_empty():
		settings.manual_gears = true
		if camper != null:
			camper.gearbox.set_manual(true, false)
	settings.save()
	_attach_wheel()
	Sfx.play_ui("ui_ok")
	_open_menu("wheel", "settings")
	menu_sel = _wheel_rows().size() - 1      # "Back": one Enter too many changes nothing
	_refresh_overlay()


# --- who plays which half with what ------------------------------------------------

const WHO := "Who plays with what"       ## its entry in the pause menu
const WHO_ROW := 15                      ## its row in the Settings menu
var sides: SidePick = null               ## only while its page is up
var _sides_then := Callable()            ## what starts once everybody is ready (from the title)
var _wheel_new_ms := -10000              ## when a wheel was last plugged in: its first report is no press
static var sides_in_tests := false       ## a play-test goes from the title straight into the game, unless it asks


## Before a local game: the page first, then `then`.
func _after_sides(then: Callable) -> void:
	if started or (testing and not sides_in_tests):
		then.call()
	else:
		_open_sides(_home_menu(), then)


## The page a new or loaded game is started from: the title, or Local co-op.
func _home_menu() -> String:
	return "local" if "local" in [menu, menu_from] else "title"


func _open_sides(from: String, then := Callable()) -> void:
	if has_node("NetCoop"):
		Sfx.play_ui("ui_back")           # online each PC has its own choice
		return
	if from == "settings":
		_settings_from = menu_from
	_attach_wheel()
	var last := {}
	for i in 2:
		if devices[i].kind == InputDevice.Kind.PAD:
			last[devices[i].pad] = i
		else:
			last[SidePick.KEYS] = kbm_owner if keyboard_shared() else i
	var pads := _pads()
	# on a shared keyboard the wheel is with whoever is at it (_attach_wheel)
	var wheel_at := kbm_owner if keyboard_shared() and settings.wheel_for > 0 else settings.wheel_for - 1
	sides = SidePick.new(pads, last, wheel_at)
	for id in pads:
		sides.stick(id, Input.get_joy_axis(id, JOY_AXIS_LEFT_X))      # one pushed already is no press
	sides.wheel_turned(settings.wheel.steer())
	_sides_then = then
	_open_menu("sides", from)


func _sides_plugged(gone: int) -> void:
	if menu == "sides" and sides != null:
		var pads := _pads()
		pads.erase(gone)
		sides.devices(pads)


## A press on the page. True = it was for the page, nothing else may have it.
func _sides_event(e: InputEvent) -> bool:
	if e is InputEventJoypadButton or e is InputEventJoypadMotion:
		if _from_wheel(e):
			_sides_wheel(e)
		elif e.device in sides.there:
			if e is InputEventJoypadMotion:
				if e.axis == JOY_AXIS_LEFT_X:
					var dir := sides.stick(e.device, e.axis_value)
					if dir != 0:
						_sides_move(e.device, dir)
			elif e.is_pressed():
				match (e as InputEventJoypadButton).button_index:
					JOY_BUTTON_DPAD_LEFT: _sides_move(e.device, -1)
					JOY_BUTTON_DPAD_RIGHT: _sides_move(e.device, 1)
					JOY_BUTTON_A, JOY_BUTTON_START: _sides_confirm(e.device)
					JOY_BUTTON_B: _sides_back(e.device)
		return true
	if e is InputEventMouseButton:
		if e.is_pressed() and e.button_index == MOUSE_BUTTON_LEFT:
			var s := _menu_entry_at(e.position)
			if s >= 0 and sides.side.get(SidePick.KEYS, -1) == s:
				_sides_confirm(SidePick.KEYS)
			elif s >= 0:
				sides.take(SidePick.KEYS, s)
				_sides_moved()
		return true
	if e is InputEventMouseMotion:
		return true
	if e is InputEventKey and e.is_pressed():
		var k := (e as InputEventKey).keycode
		if k == KEY_F11:
			return false
		if not e.is_echo():
			match k:
				KEY_LEFT, KEY_A: _sides_move(SidePick.KEYS, -1)
				KEY_RIGHT, KEY_D: _sides_move(SidePick.KEYS, 1)
				KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E: _sides_confirm(SidePick.KEYS)
				KEY_ESCAPE, KEY_BACKSPACE: _sides_back(SidePick.KEYS)
		return true
	return false


func _sides_wheel(e: InputEvent) -> void:
	var w := settings.wheel
	if not w.is_set_up() or not w.present() or e.device != w.id:
		return
	if e is InputEventJoypadMotion:
		if int(e.axis) == int(w.axes["steer"][0]) and sides.wheel_turned(w.steer()):
			_sides_moved()
	elif e.is_pressed() and Time.get_ticks_msec() - _wheel_new_ms > 1000 \
			and not w.gate.values().has(int((e as InputEventJoypadButton).button_index)):      # the gear stick is no button
		sides.wheel_button()
		_sides_moved()


func _sides_move(d: int, dir: int) -> void:
	sides.move(d, dir)
	_sides_moved()


func _sides_moved() -> void:
	Sfx.play_ui("ui_back" if sides.taken else "ui_move")
	_refresh_overlay()


func _sides_confirm(d: int) -> void:
	if sides.confirm(d):
		_sides_done()
		return
	Sfx.play_ui("ui_ok")
	_refresh_overlay()


func _sides_back(d: int) -> void:
	if sides.undo(d):
		_sides_moved()
	else:
		_menu_back()


## Everybody is ready: hand the devices out, keep it in the settings, and on with the game.
func _sides_done() -> void:
	var s := settings
	var pads := _pads()
	var on := [sides.on(0), sides.on(1)]
	var now: Array[InputDevice] = [null, null]
	for i in 2:
		if on[i] >= 0:
			s.local_pads[i] = InputDevice.pad_key(on[i], pads)
			if devices[i].kind == InputDevice.Kind.PAD and devices[i].pad == on[i]:
				now[i] = devices[i]
		elif devices[i].kind == InputDevice.Kind.KBM:
			now[i] = devices[i]          # a half that nobody took is the keyboard's too
	if on[0] >= 0 or on[1] >= 0:
		s.controls = 2 if on[0] >= 0 and on[1] >= 0 else 1 if on[0] >= 0 else 0
	else:
		s.alone_as = sides.side[SidePick.KEYS]
		# with pads lying about unused it must be said; without, a pad plugged in later is the other player's
		s.controls = 3 if not pads.is_empty() else s.alone_as
		kbm_owner = s.alone_as
	if s.wheel.is_set_up() and s.wheel.present():
		s.wheel_for = sides.wheel_ends_at() + 1
	s.save()
	var then := _sides_then
	var from := menu_from
	sides = null
	_sides_then = Callable()
	_use_devices(s.controls, -1, now)
	_set_layout(Layout.SOLO if keyboard_shared() else _split_layout() if layout == Layout.SOLO else layout)
	Sfx.play_ui("ui_ok")
	if then.is_valid():
		menu = "title"
		menu_from = "title"
		then.call()
	elif from == "pause":
		_toggle_pause()              # straight back into the game
	else:
		menu = "sides"
		_menu_back()


# --- menus -----------------------------------------------------------------------

func _menu_items() -> Array:
	match menu:
		"title":
			var out := ["New game", "Skip to", "Play together", "Load game", "Settings", "Controls", "Quit"]
			if with_continue and SaveGame.exists(SaveGame.BOOKMARK):
				out.push_front("Continue")
			return out
		"together":
			return ["Local co-op", "Online", "Back"]
		"local":
			return (["Continue"] if with_continue and SaveGame.exists(SaveGame.BOOKMARK) else []) + ["New game", "Load game", "Back"]
		"skip":
			return SKIP.jump_names() + ["Back"]
		"online":
			return ["Host a game", "Join a friend", "Play with:  %s" % NetCoop.controls_name(NetCoop.saved_controls()), "Back"]
		"steam_friends":
			var out := []
			for f in steam_friends:
				out.append(String(f[0]))
			out.append("Back")
			return out
		"steam_invite":
			var out := []
			for f in steam_friends:
				out.append("%s  (%s)" % [f[0], f[2]])
			out.append("Back")
			return out
		"pause":
			if has_node("NetCoop"):
				return ["Resume", "Settings", "Controls", "Leave to main menu", "Quit"]
			if gym == "sledge":
				return ["Resume", "Put everything back", "Settings", "Controls", WHO, "Main menu", "Quit"]
			return ["Resume", "Load game", "Settings", "Controls", WHO, "Main menu", "Quit"]
		"lobby":
			return (get_node("NetCoop") as NetCoop).lobby_items()
		"settings":
			var out := []
			for r in _settings_rows():
				out.append("%s: %s" % r if r[1] != "" else r[0])
			return out
		"wheel":
			return _wheel_rows().map(func(r: Array) -> String: return "%s: %s" % [r[0], r[1]] if r[1] != "" else String(r[0]))
		"wheel_setup":
			return ["Skip", "Start again", "Cancel"] if _setup_skippable() else ["Start again", "Cancel"]
		"controls":
			return ["Back"]
		"load":
			var out := []
			for i in SaveGame.SLOTS:
				out.append(SaveGame.summary(i))
			out.append("Back")
			return out
		"quit_confirm":
			return ["Keep playing", "Quit without saving"]
		"menu_confirm":
			return ["Keep playing", "Main menu without saving"]
		"fresh_confirm":
			return ["Back", "Open this entry" if fresh_slot >= 0 else "Start a new game"]
	return []


func _menu_move(dir: int) -> void:
	var n := _menu_items().size()
	if n > 0:
		menu_sel = wrapi(menu_sel + dir, 0, n)
		Sfx.play_ui("ui_move")
		_refresh_overlay()


func _menu_accept() -> void:
	var item_i := menu_sel
	Sfx.play_ui("ui_ok")
	match menu:
		"title":
			match String(_menu_items()[item_i]):     # by name: "Continue" is there only with a bookmark
				"Continue": _after_sides(load_slot.bind(SaveGame.BOOKMARK))
				"New game": _start_fresh(-1)
				"Skip to": _open_menu("skip", "title")
				"Play together": _open_menu("together", "title")
				"Load game": _open_menu("load", "title")
				"Settings": _open_menu("settings", "title")
				"Controls": _open_menu("controls", "title")
				"Quit": leave("Quit on the title")
		"together":
			match item_i:
				0: _open_menu("local", "together")
				1:
					if not testing:
						SteamLink.start()        # Steam shows you in "Spacewar" from here; friends' joins reach this game
					_open_menu("online", "together")
				_: _menu_back()
		"local":                                 # the same game as from the title: Back comes back here
			match String(_menu_items()[item_i]):
				"Continue": _after_sides(load_slot.bind(SaveGame.BOOKMARK))
				"New game": _start_fresh(-1)
				"Load game": _open_menu("load", "local")
				"Back": _menu_back()
		"skip":
			if item_i < SKIP.JUMPS.size():
				_after_sides(SKIP.go.bind(self, String(SKIP.JUMPS[item_i][0])))
			else:
				_menu_back()
		"lobby":
			(get_node("NetCoop") as NetCoop).lobby_pick(item_i)
		"online":
			var it := String(_menu_items()[item_i])
			if it.begins_with("Play with"):
				_toggle_online_controls()
			else:
				match it:
					"Host a game":
						if SteamLink.start():
							_start_online("steamhost")
						else:
							Sfx.play_ui("ui_back")
							_refresh_overlay()
					"Join a friend":
						if SteamLink.start():
							steam_friends = SteamLink.friends_hosting()
							_open_menu("steam_friends", "online")
						else:
							Sfx.play_ui("ui_back")
							_refresh_overlay()
					"Back": _menu_back()
		"steam_friends":
			if item_i < steam_friends.size():
				_start_online("steamjoin=%d" % int(steam_friends[item_i][1]))
			else:
				_menu_back()
		"steam_invite":
			var net := get_node("NetCoop") as NetCoop
			if item_i < steam_friends.size():
				net.steam_invite(int(steam_friends[item_i][1]), String(steam_friends[item_i][0]))
				_open_menu("lobby", "title")
			else:
				_menu_back()
		"pause":
			match String(_menu_items()[item_i]):     # by name: the online pause menu has other entries
				"Resume": _toggle_pause()
				"Put everything back":
					_toggle_pause()
					(world.get_node("SledgeYard") as SledgeYard).put_back()
				"Leave to main menu": (get_node("NetCoop") as NetCoop).leave()
				"Main menu":
					if bookmark():
						to_main_menu()
					else:
						_open_menu("menu_confirm", "pause")
				"Load game": _open_menu("load", "pause")
				"Settings": _open_menu("settings", "pause")
				"Controls": _open_menu("controls", "pause")
				WHO: _open_sides("pause")
				"Quit":
					if bookmark():
						leave("Quit on the pause page")
					else:
						_open_menu("quit_confirm", "pause")
		"settings":
			if item_i >= _settings_rows().size() - 1:
				_menu_back()
			else:
				_settings_adjust(item_i, 1)
		"wheel":
			if item_i >= _wheel_rows().size() - 1:
				_menu_back()
			else:
				_wheel_adjust(item_i, 1)
		"wheel_setup":
			match String(_menu_items()[item_i]):
				"Skip":
					_wheel_setup.skip()
					_setup_moved()
				"Start again": _start_wheel_setup()
				"Cancel": _menu_back()
		"load":
			if item_i >= SaveGame.SLOTS:
				_menu_back()
			elif SaveGame.exists(item_i):
				_start_fresh(item_i)
		"controls":
			_menu_back()
		"quit_confirm":
			if item_i == 0:
				_menu_back()
			else:
				leave("Quit all the same")
		"menu_confirm":
			if item_i == 0:
				_menu_back()
			else:
				to_main_menu()
		"fresh_confirm":
			if item_i == 0:
				_menu_back()
			elif fresh_slot >= 0:
				_after_sides(load_slot.bind(fresh_slot))
			else:
				_after_sides(_begin)


func _menu_back() -> void:
	Sfx.play_ui("ui_back")
	var was_sides := menu == "sides"
	if was_sides:
		sides = null
		_sides_then = Callable()
	if was_sides and menu_from == "settings":
		_open_menu("settings", _settings_from)      # Settings keeps its own way back
		menu_sel = WHO_ROW
		_refresh_overlay()
		return
	match menu:
		"sides", "load", "fresh_confirm", "quit_confirm", "menu_confirm", "settings", "controls", "online", "steam_friends", "steam_invite", "together", "local", "skip":
			var back_to := menu_from
			var came_from := menu
			_open_menu(back_to, {"local": "together", "online": "together"}.get(back_to, "title"))
			# land on the entry we came from (Settings / Load), not the top
			var items := _menu_items()
			for i in items.size():
				if (came_from == "settings" and items[i] == "Settings") or (came_from == "load" and items[i] == "Load game") \
						or (came_from == "controls" and items[i] == "Controls") \
						or (came_from == "sides" and items[i] == (WHO if back_to == "pause" else "New game")) \
						or (came_from == "fresh_confirm" and items[i] == "New game") \
						or (came_from == "quit_confirm" and items[i] == "Quit") \
						or (came_from == "online" and items[i] == "Online") \
						or (came_from == "local" and items[i] == "Local co-op") \
						or (came_from == "together" and items[i] == "Play together") \
						or (came_from == "skip" and items[i] == "Skip to") \
						or (came_from == "steam_friends" and items[i] == "Join a friend") \
						or (came_from == "steam_invite" and items[i] == "Invite a friend") \
						or (came_from == "menu_confirm" and items[i] == "Main menu"):
					menu_sel = i
			_refresh_overlay()
		"wheel":
			_open_menu("settings", _settings_from)      # Settings keeps its own way back
			menu_sel = WHEEL_ROW
			_refresh_overlay()
		"wheel_setup":
			_open_menu("wheel", "settings")
			menu_sel = WHEEL_SETUP_ROW
			_refresh_overlay()
		"pause":
			_toggle_pause()


func _open_menu(m: String, from: String) -> void:
	menu = m
	menu_from = from
	menu_sel = 0
	_refresh_overlay()


## The Settings menu: [label, value shown]; the last row is "Back". The headings
## stand over the row with that number.
const SETTINGS_HEADS := {0: "Picture", 7: "Screen", 9: "Mouse and controller", 13: "Sound", 14: "Driving", 15: "Who plays with what"}

func _settings_rows() -> Array:
	var s := settings
	return [
		["Graphics preset", s.preset_name()],
		["Edge smoothing", GameSettings.AA_NAMES[s.anti_aliasing]],
		["Shadows", GameSettings.SHADOW_NAMES[s.shadows]],
		["Soft corner shading", "On" if s.ambient_shading else "Off"],
		["Render resolution", "%d %%" % roundi(s.render_scale * 100.0)],
		["Brightness", "%d %%" % roundi(s.brightness * 100.0)],
		["Field of view", "%d" % roundi(FOV_SOLO + s.fov_add)],
		["Frame rate", GameSettings.FPS_NAMES[s.frame_limit]],
		["Fullscreen", "On" if s.fullscreen else "Off"],
		["Mouse sensitivity", "%.2f" % mouse_sens],
		["Controller sensitivity", "%.2f" % s.pad_sens],
		["Gear lever sensitivity", "%.2f" % s.gear_sens],
		["Up and down look", "Inverted" if s.invert_y else "Normal"],
		["Volume", "%d %%" % roundi(s.volume * 100.0)],
		["Bessi's gears", "Manual" if s.manual_gears else "Automatic"],
		["Players use", _controls_row()],
		["Racing wheel", _wheel_value()],
		["Split screen", GameSettings.SPLIT_NAMES[s.split]],
		["Back", ""],
	]


## Change one Settings row by one step (dir -1 / +1), apply it and save.
func _settings_adjust(row: int, dir: int) -> void:
	var s := settings
	match row:
		0:
			var n := GameSettings.PRESETS.size()
			var cur := s.preset()
			s.set_preset(wrapi(cur + dir, 0, n) if cur < n else (0 if dir > 0 else n - 1))
		1:
			s.anti_aliasing = wrapi(s.anti_aliasing + dir, 0, GameSettings.AA_NAMES.size())
		2:
			s.shadows = wrapi(s.shadows + dir, 0, GameSettings.SHADOW_NAMES.size())
		3:
			s.ambient_shading = not s.ambient_shading
		4:
			s.render_scale = clampf(snappedf(s.render_scale + dir * 0.1, 0.1), 0.5, 1.0)
		5:
			s.brightness = clampf(snappedf(s.brightness + dir * 0.05, 0.05), 0.7, 1.4)
		6:
			s.fov_add = clampf(s.fov_add + dir * 2.0, -10.0, 20.0)
			_set_layout(layout)
		7:
			s.frame_limit = wrapi(s.frame_limit + dir, 0, GameSettings.FPS_NAMES.size())
		8:
			s.fullscreen = not s.fullscreen
		9:
			_step_sensitivity(dir)
			return
		10:
			s.pad_sens = clampf(snappedf(s.pad_sens + dir * 0.1, 0.1), 0.4, 2.5)
			_look_settings()
		11:
			s.gear_sens = clampf(snappedf(s.gear_sens + dir * 0.1, 0.1), 0.3, 2.5)
		12:
			s.invert_y = not s.invert_y
			_look_settings()
		13:
			s.volume = clampf(snappedf(s.volume + dir * 0.1, 0.1), 0.0, 1.0)
			s.apply_sound()
		14:
			s.manual_gears = not s.manual_gears
			if camper != null:
				camper.gearbox.set_manual(s.manual_gears, false)
		WHO_ROW:
			if dir > 0:
				_open_sides("settings")
			return
		WHEEL_ROW:
			if dir > 0:
				_open_wheel_page()
			return
		SPLIT_ROW:
			s.split = 1 - s.split
			if layout != Layout.SOLO and not has_node("NetCoop"):
				_set_layout(_split_layout())
		_:
			return
	Sfx.play_ui("ui_move")
	s.save()
	s.apply_graphics(self)
	if title_view != null:
		var tv := title_view.get_child(0) as SubViewport
		tv.msaa_3d = viewports[0].msaa_3d
		tv.screen_space_aa = viewports[0].screen_space_aa
		tv.scaling_3d_scale = viewports[0].scaling_3d_scale
	if not testing:                  # play-tests keep their fixed frame rate and window
		s.apply_display()
	_refresh_overlay()


## Why the journal can't be written this moment, or "" when it can.
func save_block() -> String:
	if has_node("NetCoop"):
		return "An online game can't be saved."
	if gym != "":
		return "This is a practice map. Only the real journey can be saved."
	var wheels := false
	for w in camper.get_children():
		if w is VehicleWheel3D and w.is_in_contact():
			wheels = true
	if not wheels and camper.linear_velocity.length() > 2.0:
		return "Can't save right now: the van is in the air. Let it land first."
	for p in players:
		if p.seat == null and not p.is_on_floor() and absf(p.velocity.y) > 2.0:
			return "Can't save right now: Player %d is in the air. Land first." % (p.index + 1)
	return ""


## Leaving the game: where you are goes in the bookmark, which costs nothing and only "Continue" opens.
## False when what you did would be lost: an online game, a practice map, a full disk.
func bookmark() -> bool:
	if not started or shot_mode:
		return true
	if has_node("NetCoop") or gym != "":
		return not is_dirty()
	return SaveGame.write(self, SaveGame.BOOKMARK)


## A new game or an older entry. On the title it asks first when there is a bookmark: leaving the other game
## will write over it.
func _start_fresh(slot: int) -> void:
	fresh_slot = slot
	if with_continue and menu_from != "pause" and not started and SaveGame.exists(SaveGame.BOOKMARK):
		_open_menu("fresh_confirm", _home_menu())
	elif slot >= 0:
		_after_sides(load_slot.bind(slot))
	else:
		_after_sides(_begin)


## The window's own cross, Alt+F4: the same bookmark as Quit.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and started:
		# the release goes to another window: without this a mouse button stays down for good
		for b: MouseButton in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			if Input.is_mouse_button_pressed(b):
				var up := InputEventMouseButton.new()
				up.button_index = b
				Input.parse_input_event(up)
		_hand_off_lever()
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _minds_the_cross() and not GameSettings.answering:      # half a world: no bookmark
		bookmark()
		on_closed.call()


## The window's cross writes the bookmark first; a test's own window just closes, unless it plays a player's start.
func _minds_the_cross() -> bool:
	return (not testing or as_player) and not shot_mode


## The game ends: the log says who wanted it.
func leave(why: String) -> void:
	print("[Boot] the game ends: %s" % why)
	if not shot_mode and DisplayServer.get_name() != "headless":
		_cover("Closing the game...")
		for i in 2:                  # let it reach the window: taking the world down takes a moment
			await get_tree().process_frame
	get_tree().quit()


func load_slot(slot: int) -> void:
	gym_request = ""            # a save belongs to the real world, also when it is opened from a small map
	SaveGame.pending_load = slot
	reload_with_loading("Opening your save...")


func _apply_load(d: Dictionary, going_on := false) -> void:
	if d.is_empty():
		return
	SaveGame.apply(self, d)
	_begin(true)
	if going_on:
		return
	for p in players:
		p.say("You open the travel journal and read back the day. (Loaded: %s)" % d.get("meta", {}).get("place", "?"), 5.0)


func mark_saved() -> void:
	_saved_sig = story.progress_signature() if story else ""


func is_dirty() -> bool:
	return story != null and story.progress_signature() != _saved_sig


func _any_pad_start() -> bool:
	for p in Input.get_connected_joypads():
		if Input.is_joy_button_pressed(p, JOY_BUTTON_START) and not _is_wheel(p):
			return true
	return false


## Mouse in a menu (the user, 2026-12-06; List 13): pointing selects an entry, left click picks it. On a page with values a
## click on an arrow steps the value and a slider is dragged. The mouse wheel only scrolls, on every page.
var _dragging := ""                ## "track" / "bar" while the left button holds one
var _drag_row := -1

func _menu_mouse(event: InputEvent) -> void:
	var p := (event as InputEventMouse).position
	var rows := overlay.list
	if event is InputEventMouseMotion:
		if _dragging != "" and (rows == null or not event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			_dragging = ""             # let go outside the window, or the page went away
		if _dragging == "track":
			_slide(_drag_row, rows.along(_drag_row, p.x))
		elif _dragging == "bar":
			overlay.drag_bar(p.y)
		else:
			var over := _menu_entry_at(p)
			if over >= 0 and over != menu_sel:
				Sfx.play_ui("ui_move")
				overlay.point_at(over)
		return
	var b := event as InputEventMouseButton
	if not b.pressed:
		if b.button_index == MOUSE_BUTTON_LEFT:
			_dragging = ""
		return
	if b.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if Plant.on("menu_wheel_values") and rows != null and menu_sel < rows.rows.size() and not _row_opens(menu_sel):
			_row_adjust(menu_sel, 1 if b.button_index == MOUSE_BUTTON_WHEEL_UP else -1)      # as it was before List 13
		elif _dragging == "":
			overlay.scroll_by(1 if b.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1, p)
		return
	if b.button_index != MOUSE_BUTTON_LEFT:
		return
	if overlay.tab_at(p) >= 0:
		Sfx.play_ui("ui_move")
		overlay.turn_tab(overlay.tab_at(p))
		return
	var part: Array = rows.hit(p) if rows != null else [-1, ""]
	if part[1] == "bar":
		_dragging = "bar"
		overlay.drag_bar(p.y)
		return
	var i := _menu_entry_at(p)
	if i < 0:
		return
	overlay.point_at(i)
	match String(part[1]):
		"less": _row_adjust(i, -1)
		"more": _row_adjust(i, 1)
		"track":
			_dragging = "track"
			_drag_row = i
			_slide(i, rows.along(i, p.x))
		"row":
			if _row_opens(i):
				_menu_accept()
		_: _menu_accept()


## Left / right in a menu, by a key or a pad. False: nothing there for it.
func _menu_side(dir: int) -> bool:
	if menu in ["settings", "wheel"]:
		_row_key(dir)
	elif menu == "controls":
		if clampi(overlay.tab + dir, 0, 1) != overlay.tab:
			Sfx.play_ui("ui_move")
			overlay.turn_tab(overlay.tab + dir)
	elif menu == "online" and String(_menu_items()[menu_sel]).begins_with("Play with"):
		_toggle_online_controls()
	else:
		return false
	return true


## A held arrow key goes on, on the pages with values.
func _goes_on(event: InputEvent) -> bool:
	return event is InputEventKey and menu in ["settings", "wheel"] and event.keycode in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT] \
		and not (event.keycode in [KEY_LEFT, KEY_RIGHT] and _slider(menu_sel).is_empty())


## A pad's left stick works the menus as its D-pad does; held, either goes on.
const STICK_FIRST := 0.42
const STICK_NEXT := 0.11
var _held_way := Vector2i.ZERO
var _held_t := 0.0

func _menu_pad(delta: float) -> void:
	var way := Vector2i.ZERO
	var stick := false
	for id in _pads():
		var v := Vector2(Input.get_joy_axis(id, JOY_AXIS_LEFT_X), Input.get_joy_axis(id, JOY_AXIS_LEFT_Y))
		var past := 0.35 if _held_way != Vector2i.ZERO else 0.6      # let go for sure before it counts again
		if v.length() > past:
			way = Vector2i(int(signf(v.x)), 0) if absf(v.x) > absf(v.y) else Vector2i(0, int(signf(v.y)))
			stick = true
		else:
			way = Vector2i(int(Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_RIGHT)) - int(Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_LEFT)),
				int(Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_DOWN)) - int(Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_UP)))
		if way != Vector2i.ZERO:
			break
	var first := way != _held_way
	_held_way = way
	_held_t = STICK_FIRST if first else _held_t - delta
	if way == Vector2i.ZERO or menu in ["", "sides", "loading"] or not overlay.visible or _curtain != null or (dev_menu != null and dev_menu.visible):
		_held_t = INF                  # held since before the menu: let go first
		return
	if first and not stick:
		return                         # the D-pad's press came as an event already
	if not first:
		if _held_t > 0.0 or (way.x != 0 and _slider(menu_sel if menu in ["settings", "wheel"] else -1).is_empty()):
			return
		_held_t = STICK_NEXT
	if way.y != 0:
		_menu_move(way.y)
	else:
		_menu_side(way.x)


## Which menu entry is under a point on the screen, or -1.
func _menu_entry_at(p: Vector2) -> int:
	return overlay.entry_at(p)


func _from_wheel(event: InputEvent) -> bool:
	return (event is InputEventJoypadButton or event is InputEventJoypadMotion) and _is_wheel(event.device)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadMotion and menu == "wheel_setup" and _wheel_setup != null:
		_wheel_setup.feed(event)
	if menu == "loading":
		return
	if _curtain != null and _curtain.modulate.a > 0.2 and event.is_pressed() and not event.is_echo() and not _from_wheel(event):
		_drop_curtain()            # in a hurry: the first press brings the menu at once, it picks nothing unseen
		return
	if event is InputEventMouseMotion and started and not paused:
		_mouse_n += 1
		_mouse_px += (event as InputEventMouseMotion).screen_relative.length()
		for d in devices:
			# screen_relative: real mouse pixels. `relative` is scaled by the
			# window stretch, so look speed changed with the window size
			# (full screen at 1080p turned ~17 % slower than the 1600x900 window).
			d.feed_mouse((event as InputEventMouseMotion).screen_relative)
		return
	if started and not paused:
		for d in devices:
			d.feed_event(event)
		if event is InputEventKey and (event as InputEventKey).unicode >= 32 and devices.any(func(d: InputDevice) -> bool: return d.typing and d.active):
			return                     # a letter of a text being written ("[" is no hotkey then)
	if menu == "sides" and sides != null and not (dev_menu != null and dev_menu.visible) and _sides_event(event):
		return
	if event is InputEventJoypadButton and _from_wheel(event):
		return                     # it drives, it never works a menu or the pause (one of its buttons is always down)

	# menus with the mouse: point at an entry to select it, click to pick it
	if menu != "" and overlay.visible and (event is InputEventMouseMotion or event is InputEventMouseButton) \
			and not (dev_menu != null and dev_menu.visible):
		_menu_mouse(event)
		return

	# menus (title, pause, load) with keyboard or any controller
	if menu != "" and event.is_pressed() and (not event.is_echo() or _goes_on(event)):
		if event is InputEventKey:
			match (event as InputEventKey).keycode:
				KEY_UP, KEY_W:
					_menu_move(-1)
					return
				KEY_DOWN, KEY_S:
					_menu_move(1)
					return
				KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E:
					_menu_accept()
					return
				KEY_LEFT, KEY_A:
					if _menu_side(-1):
						return
				KEY_RIGHT, KEY_D:
					if _menu_side(1):
						return
		elif event is InputEventJoypadButton:
			match (event as InputEventJoypadButton).button_index:
				JOY_BUTTON_DPAD_UP:
					_menu_move(-1)
				JOY_BUTTON_DPAD_DOWN:
					_menu_move(1)
				JOY_BUTTON_DPAD_LEFT:
					_menu_side(-1)
				JOY_BUTTON_DPAD_RIGHT:
					_menu_side(1)
				JOY_BUTTON_A, JOY_BUTTON_START:
					if menu == "pause" and (event as InputEventJoypadButton).button_index == JOY_BUTTON_START:
						_toggle_pause()
					else:
						_menu_accept()
				JOY_BUTTON_B:
					_menu_back()
			return
	elif started and event is InputEventJoypadButton and event.is_pressed() and (event as InputEventJoypadButton).button_index == JOY_BUTTON_START:
		_toggle_pause()
		return

	if event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).keycode:
			KEY_F6, KEY_F7:
				if naresh != null and naresh.training_orders and not paused:
					var result := _gym_checkpoint(event.keycode == KEY_F6)
					for player in players:
						player.message.emit(result, 2.5)
			KEY_TAB:
				if keyboard_shared():
					var was := devices[kbm_owner]
					kbm_owner = 1 - kbm_owner
					_apply_kbm_owner()
					if keep_holding:
						was.active = true          # read its held keys once more, then park it
						var cab := players[1 - kbm_owner].crane
						if cab != null:
							cab.park_controls(was)
						else:
							was.park_keeping()
					devices[kbm_owner].take_over()
					_set_layout(layout)
			KEY_F2:
				_set_layout((layout + 1) % 3)
				if layout != Layout.SOLO and (not testing or test_f2_keeps):      # the Settings row "Split screen" says the same
					settings.split = 1 if layout == Layout.STACKED else 0
					settings.save()
					if menu == "settings":
						_refresh_overlay()
			KEY_F11:
				var fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fs else DisplayServer.WINDOW_MODE_FULLSCREEN)
				if not testing:
					settings.fullscreen = not fs
					settings.save()
					if menu == "settings":
						_refresh_overlay()
			KEY_ESCAPE:
				if menu in ["load", "fresh_confirm", "quit_confirm", "menu_confirm", "settings", "wheel", "wheel_setup", "controls", "online", "steam_friends", "steam_invite", "together", "local", "skip"]:
					_menu_back()
				elif started and not paused and _esc_dismiss():
					pass
				elif started:
					_toggle_pause()
			KEY_BRACKETLEFT:
				_step_sensitivity(-1)
			KEY_BRACKETRIGHT:
				_step_sensitivity(1)


## With the phone up ESC is the phone's own back key (PlayerRig reads it). Else ESC first puts away whatever the keyboard player has open (journal, paper
## map, then a note on screen); only with nothing open does it pause.
func _esc_dismiss() -> bool:
	if kbm_owner >= players.size() or (devices[kbm_owner].kind != InputDevice.Kind.KBM and not has_node("NetCoop")):
		return false
	var p: PlayerRig = players[kbm_owner]
	if p.phone_open:
		return true
	if p.journal_open:
		p.journal_open = false
		return true
	if p.map_open:
		p.set_map_open(false)
		return true
	return kbm_owner < huds.size() and huds[kbm_owner].dismiss_note()


# Keep training slots separate from story saves. Both use paths for the
# controls and player indices for people, never object IDs.
const GYM_SLOT := "user://naresh_training_v1.save"
const CRANE_SLOT := "user://crane_training_v1.save"
const WORKSHOP_SLOT := "user://workshop_training_v1.save"
const PLAN_FIELDS := ["plan_editor", "plan_index", "plan_cursor", "plan_template",
	"plan_running", "plan_paused", "plan_active", "plan_blocked", "plan_request",
	"plan_replace", "plan_menu", "commands_given"]
const JOB_FIELDS := ["_was_following", "state", "job", "job_step", "go_point", "yaw", "global_position"]


func _order_checkpoint() -> Dictionary:
	var data := {"orders": []}
	for field in PLAN_FIELDS:
		data[field] = naresh.get(field)
	for row in naresh.plan_steps:
		var copy: Dictionary = row.duplicate()
		copy.target = str(world.get_path_to(row.target)) if row.target is Workable else ""
		data.orders.append(copy)
	# Leave the normal journal rules in charge of seats and unrelated jobs,
	# even if we still have a template saved from an earlier visit.
	if gym == "" and (not naresh.planning_enabled or naresh.job not in ["", "work", "hold"]
			or naresh.state not in [Naresh.State.GO, Naresh.State.JOB, Naresh.State.WAIT, Naresh.State.FOLLOW, Naresh.State.IDLE]):
		return data
	data.target = str(world.get_path_to(naresh.job_target)) if naresh.job_target is Workable else ""
	data.leader = naresh.leader.index if naresh.leader != null else -1
	data.caller = naresh.job_for.index if naresh.job_for != null else -1
	for field in JOB_FIELDS:
		data[field] = naresh.get(field)
	return data


func _restore_orders(saved: Dictionary) -> void:
	for field in PLAN_FIELDS:
		if field == "plan_replace" and Plant.on("gym_lose_replace"):
			continue
		if saved.has(field):
			naresh.set(field, saved[field])
	for row in saved.orders:
		row.target = world.get_node_or_null(row.target) if row.target != "" else null
		naresh.plan_steps.append(row)
	if not saved.has("state") or naresh.van != null:
		return
	for field in JOB_FIELDS:
		if field == "_was_following" and Plant.on("gym_lose_follow"):
			naresh._was_following = false
			continue
		if saved.has(field):
			naresh.set(field, saved[field])
	naresh.job_target = world.get_node_or_null(saved.target) if saved.target != "" else null
	naresh._has_target = naresh.job_target != null
	naresh.leader = players[saved.leader] if saved.leader >= 0 else null
	naresh.job_for = players[saved.caller] if saved.caller >= 0 else null
	naresh.velocity = Vector3.ZERO
	naresh.reset_physics_interpolation()


func _gym_checkpoint(writing: bool) -> String:
	var crane := world.get_node("HarbourCrane") if gym == "crane" else null
	var slot := CRANE_SLOT if gym == "crane" else GYM_SLOT
	if gym == "workshop":
		slot = WORKSHOP_SLOT
	for player in players:
		if player.seat != null or player.held != null:
			return "Stand on foot with empty hands first."
	if naresh.held != null or naresh.van != null or naresh.job not in ["", "hold", "work"]:
		return "Finish the other job first."
	if writing:
		var data := _order_checkpoint()
		data.people = []
		data.machines = {}
		data.owner = kbm_owner if keyboard_shared() else 0
		for player in players:
			data.people.append([player.global_position, player.yaw, player.pitch, player.dev.kept.has("interact")])
		# The workshop's stop catches derive their state from each drum.
		var machines := get_tree().get_nodes_in_group("workshop_drum") if gym == "workshop" else world.get_children()
		for node in machines:
			if node is Workable:
				data.machines[str(world.get_path_to(node))] = node.amount
		if crane != null:
			data.crane = crane.checkpoint()
			data.holds = [devices[0].kept, devices[1].kept]
		var out := FileAccess.open(slot, FileAccess.WRITE)
		if out == null:
			return "Couldn't save training."
		out.store_var(data)
		out.flush()
		return "Training saved. F7 restores it." if out.get_error() == OK else "Couldn't save training."
	var file := FileAccess.open(slot, FileAccess.READ)
	if file == null:
		return "No training saved yet."
	var saved = file.get_var()
	if not saved is Dictionary or not saved.has("orders"):
		return "Couldn't read training."
	if crane != null and not saved.has("crane"):
		return "Couldn't read crane training."
	naresh._close_plan()
	naresh.release_quietly()
	_restore_orders(saved)
	for key in saved.machines:
		var machine := world.get_node(NodePath(str(key))) as Workable
		if machine.name == "TrainingWinch" and Plant.on("gym_lost_load"):
			continue
		machine.amount = saved.machines[key]
		machine.is_done = machine.kind == "work" and machine.amount >= 1.0
		machine._moved()
	_find_keyboard(saved.owner)
	if crane != null:
		crane.restore_checkpoint(saved.crane, players)
	for player in players:
		var pose: Array = saved.people[player.index]
		if crane != null:
			var cab = crane if crane.driver == player else null
			player.set_crane_cab(cab, Transform3D(Basis(Vector3.UP, pose[1]), pose[0]), true)
		player.global_position = pose[0]
		player.yaw = pose[1]
		player.pitch = pose[2]
		player.velocity = Vector3.ZERO
		player.wheel_open = false
		player.dev.kept.clear()
		if crane != null:
			if player.dev.active:
				player.dev.take_over()
			else:
				player.dev.kept = saved.holds[player.index]
		elif not player.dev.active and pose[3]:
			player.dev.kept["interact"] = true
		player.reset_physics_interpolation()
	_set_layout(layout)
	return "Training restored."


func _toggle_pause() -> void:
	if not started:
		return
	paused = not paused
	overlay.visible = paused
	if not testing:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused or free_mouse else Input.MOUSE_MODE_CAPTURED
	get_tree().paused = paused
	if not paused:
		pause_note = ""
		if not has_node("NetCoop") and not Plant.on("swap_press"):      # online NetCoop._watch_focus does it
			for d in devices:
				if d.active:
					d.take_over()        # the A, E or Enter that picked Resume or said ready does nothing in the game
		_hand_off_lever()
	menu = "pause" if paused else ""
	menu_sel = 0
	_refresh_overlay()


func _hand_off_lever() -> void:
	for d in devices:
		if d != null and not d is RemoteInput:
			d.drop("gear_hand")
	if is_instance_valid(camper) and camper.gearbox != null:
		camper.gearbox.let_go()


func _show_pause() -> void:
	_refresh_overlay()


## How the players want the screen shared (Settings, F2).
func _split_layout() -> int:
	return Layout.STACKED if settings.split == 1 else Layout.SIDE_BY_SIDE


func _set_layout(l: int) -> void:
	layout = l
	split.vertical = (l == Layout.STACKED)
	# Solo shows whoever holds the keyboard; with a controller attached both
	# players are live, so solo just shows P1.
	var shown := kbm_owner if keyboard_shared() else 0
	for i in views.size():
		views[i].visible = (l != Layout.SOLO) or i == shown
		viewports[i].audio_listener_enable_3d = (i == shown)
	var f := FOV_SIDE_BY_SIDE
	if l == Layout.STACKED:
		f = FOV_STACKED
	elif l == Layout.SOLO:
		f = FOV_SOLO
	f += settings.fov_add
	for p in players:
		p.base_fov = f        # the rig sets cam.fov every frame (binocular zoom)
		if p.cam:
			p.cam.fov = f


# --- dev capture ---------------------------------------------------------------

func _shot_sequence() -> void:
	_frame += 1
	match _frame:
		50:
			players[0].pitch = -0.05
			players[1].pitch = -0.02
			_shoot("01_on_foot")
		60:
			players[0].enter_seat(camper, camper.seat_nodes["driver"], "driver")
			players[1].enter_seat(camper, camper.seat_nodes["passenger"], "passenger")
			camper.toggle_engine()
		90:
			players[0].pitch = -0.34
			players[1].pitch = -0.20
		100:
			_shoot("02_dashboard")
		110:
			players[0].pitch = -0.05
			players[1].pitch = 0.0
			players[1]._seat_yaw = -0.9
			camper.debug_throttle = 0.85
		220:
			_shoot("03_driving")
		230:
			camper.debug_throttle = 0.0
			_move_to_roses()
		250:
			_shoot("04_five_roses")
		260:
			leave("the pictures are taken")
	if _frame == 170:
		camper.debug_steer = 0.7


func _move_to_roses() -> void:
	# Physics-body surgery has to happen inside the physics step.
	players[0].force_exit = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	# stand on the far side of the loop and look back at the destination hill
	var idx := 220
	var rp: Vector3 = builder.route.point(idx) + builder.route.right(idx) * 7.0
	rp.y = Landscape.ground(rp.x, rp.z) + 0.3
	players[0].global_position = rp
	var dir := (LevelBuilder.ROSE_CENTRE - rp)
	players[0].yaw = atan2(-dir.x, -dir.z)
	players[0].rotation = Vector3(0, players[0].yaw, 0)
	players[0].pitch = 0.10


func _shoot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://_shots"))
	var path := "res://_shots/%s.png" % tag
	img.save_png(path)
	_shot_n += 1
	print("[shot] %s" % path)


func _teleport_to_camper() -> void:
	for i in players.size():
		var p := players[i]
		if p.seat != null:
			continue
		var side := -1.0 if i == 0 else 1.0
		p.global_position = camper.global_transform * Vector3(side * 2.6, 0.4, -1.6)
		p.reset_physics_interpolation()
