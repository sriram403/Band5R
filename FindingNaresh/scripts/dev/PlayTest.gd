class_name PlayTest
extends Node

## Automated play-test. Drives the real game through the real input path
## (Input.parse_input_event), measures how it behaves and writes screenshots to
## _shots/test_*.png. Launch with:
##   Godot --path FindingNaresh -- --playtest            (all scenarios)
##   Godot --path FindingNaresh -- --playtest=drive      (one scenario)
## Results are printed as "[test] ..." lines so a run can be diffed.

var boot: Node
var only := ""
var _frame_times: PackedFloat32Array = PackedFloat32Array()
var _failures: Array[String] = []
## tools/run_test.sh passes --progress=<file>: each finished scenario is written
## there with its failures, and a rerun of the same plan (`run_test.sh resume`)
## skips what is already in it, so a run that broke off picks up where it
## stopped. Keyed by "<gym>|<selection>" so the same scenario in two segments
## is two entries.
var progress_path := ""
var _done := {}                  ## scenario -> its failures, from an earlier run
## No window and no GPU (`--headless`, e.g. CI or tools/run_test_headless.sh):
## screenshots are skipped and frame-rate checks are only logged.
var headless := DisplayServer.get_name() == "headless"
## Speed research P1c (2026-11-10, test code): `--nodraw` (after the --) switches the engine's
## drawing off for the whole run (RenderingServer.render_loop_enabled = false; physics and scripts
## run on) and back on only for the one frame a picture needs (shot / grab_p1). Off by default.
var nodraw := Args.user().has("--nodraw") and DisplayServer.get_name() != "headless"
## T1: where shot() writes (--shots-dir=res://_shots_b: a second game of this copy, method_run.sh LANE=b)
var shots_dir := "res://_shots"
## c1, the rig layer (research trial c1): the heartbeat and input receipts
## (dev/RigBeat.gd, watched from outside by tools/rig/rig_watch.py) and the
## referee's injection hooks (dev/RigInject.gd).
var rig: RigBeat
var inject: RigInject
## What a wrapped scenario needs, checked before step 1: each an expression on
## this node that must run without error and give something non-null. A miss
## is a TEST problem (a stale name), reported before any input is sent. The
## pause guard in wait / until applies to the scenarios listed here.
const RIG_NEEDS := {"ramp": ["boot.players[0]", "boot.players[1]", "boot.story", "boot.builder", "camper()", "rj()", "rj().ramp", "boot.devices[1]"], "c2_more": ["boot.players[0]", "boot.players[1]", "camper()", "rj()", "rj().hut", "boot.huds"]}
## Trial c2 (research): the state-checks observer (dev/C2Watch.gd). Reads only.
var c2: C2Watch
## The final method (research Stage 4): events, step deadlines, receipts
## (dev/MethodRec.gd, judged from outside by tools/method/method_watch.py).
var mrec: MethodRec
## The method's deadline for a whole scenario (s): measured length plus margin (#6, 2026-11-09).
const EPISODE_S := {"ramp": 240.0, "c2_more": 90.0, "ghat_heat": 660.0, "ghat_looks": 360.0, "ghat_net": 120.0,
	"ghat_places": 240.0, "ghat_jug": 480.0, "ghat_spring": 780.0, "ghat_marks": 720.0}

## Quick runs basic input/vehicle mechanics in the base gym, then checks the
## story, map, puzzle, save/load and rendering in the real world by teleport.
## Gyms with their own scenarios (the base gym runs QUICK_GYM).
const GYM_SCENARIOS := {"tyre": ["tyre"], "house": ["house", "pickups"], "traffic": ["traffic", "lorry"], "tagging": ["tagging"], "binoculars": ["binoculars"], "stealth": ["stealth", "taken", "hiding"], "creature": ["van"], "naresh": ["naresh"], "photo": ["photo_gym"], "storm": ["storm_gym"]}
## Smoke (tools/run_test.sh with no arguments, ~3 min): the controls in the
## base gym and one short world check per system. The long playthroughs are
## in the sets and in full (tools/test_plan.sh).
const SMOKE_GYM := ["mouse", "taps", "enter", "cockpit", "exit", "swap"]
const SMOKE_WORLD := ["roadworks", "house_world", "traffic_world", "mood", "audio", "dev", "mirrors", "map", "story", "power", "relay_kb", "climb", "look", "cab", "pad", "perf", "beach", "save"]
const QUICK_GYM := ["gym", "mouse", "taps", "enter", "cockpit", "layout", "drive", "brake", "exit", "swap"]
const QUICK_WORLD := ["roadworks", "house_world", "traffic_world", "mood", "driveway", "audio", "dev", "mirrors", "map", "story", "windmill", "windmill_fall", "fun", "solo", "waterworks", "ww_polish", "ww_block", "ww_clot", "power", "ramp", "ramp_edges", "ramp_wedge", "ramp_load", "ghat", "ghat_menu", "tower", "maze", "relay", "relay_kb", "climb", "carry", "look", "pad", "teleports", "puzzle_resets", "perf", "save"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in Args.user():
		if a.begins_with("--playtest="):
			only = a.get_slice("=", 1)
		elif a.begins_with("--progress="):
			progress_path = a.substr(11)
		elif a.begins_with("--shots-dir="):
			shots_dir = a.substr(12)
	# Automated games are isolated. The taskbar viewer receives pictures only.
	if not headless and not nodraw and OS.has_environment("FN_TEST_DESKTOP"):
		_viewer = OS.get_environment("FN_SPECTATOR")
	# Recording (--write-movie) plays no sound through the speakers (the movie
	# writer's own audio driver), so it isn't muted: the video keeps its sound.
	if not Args.user().has("--show"):
		if not _recording():
			AudioServer.set_bus_mute(0, true)
		# The user's real mouse and keyboard never reach a test (the user,
		# 2026-10-14: alt-tab landed in the test window and the mouse got
		# stuck there): send_window_behind makes it unable to take focus and
		# lets clicks pass through to whatever is behind. Not Godot's
		# WINDOW_FLAG_NO_FOCUS: on Windows it rewrites the window style without
		# WS_VISIBLE, so the window was never drawn (the user saw a blank
		# window, 2026-10-19). --show for a normal one. Boot calls
		# send_window_behind() before it builds the world (not here, ~10 s later:
		# the window sat mostly off screen until then, 2026-10-19).
		if not OS.has_environment("FN_TEST_DESKTOP") and not _recording() and DisplayServer.window_is_focused():
			_hand_focus_back(false)
	_ready_ms = Time.get_ticks_msec()
	rig = RigBeat.ensure(boot, progress_path)
	inject = RigInject.from_args(boot)
	if inject != null:
		add_child(inject)
	c2 = C2Watch.ensure(self, boot, progress_path)
	mrec = MethodRec.ensure(self, progress_path)
	GhatWatch.ensure(self)          # #6's state rules (only look during ghat_* scenarios)
	_run.call_deferred()


var _ready_ms := 0


## F5 bench (speed research fix round, test only): every focus change of this window, logged.
var focus_log: Array = []        ## [game ms, physics frame, "app_out" | "app_in" | "win_out" | "win_in"]


func _notification(what: int) -> void:
	var fk := {NOTIFICATION_APPLICATION_FOCUS_OUT: "app_out", NOTIFICATION_APPLICATION_FOCUS_IN: "app_in",
		NOTIFICATION_WM_WINDOW_FOCUS_OUT: "win_out", NOTIFICATION_WM_WINDOW_FOCUS_IN: "win_in"}
	if fk.has(what):
		focus_log.append([gms(), Engine.get_physics_frames(), fk[what]])
		print("[focus] %s at %d ms, physics frame %d" % [fk[what], gms(), Engine.get_physics_frames()])
	var quiet := not Args.user().has("--show") and not _recording()
	if OS.has_environment("FN_TEST_DESKTOP"):
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_IN:
		if quiet:
			# Godot's own activation at the start: behind; later = the user's click
			_hand_focus_back(Time.get_ticks_msec() - _ready_ms > 3000)
		else:
			AudioServer.set_bus_mute(0, false)
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and quiet:
		AudioServer.set_bus_mute(0, true)


## The taskbar button still gives a quiet test window focus (WS_EX_NOACTIVATE
## only stops clicks), and then it took the user's input (2026-10-19). Hand
## focus straight back to the window the user was in (the first real window
## below this one) and keep this one on top without focus, so they can watch.
## Clicking their own window sends it behind again. At the start (on_top false)
## it goes back behind: Godot can activate the window after send_window_behind.
func _hand_focus_back(on_top: bool) -> void:
	if OS.get_name() != "Windows":
		return
	var hwnd := DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE)
	var sig := "[DllImport(\"user32.dll\")] public static extern IntPtr GetWindow(IntPtr h, uint c);"
	sig += " [DllImport(\"user32.dll\")] public static extern bool IsWindowVisible(IntPtr h);"
	sig += " [DllImport(\"user32.dll\")] public static extern bool IsIconic(IntPtr h);"
	sig += " [DllImport(\"user32.dll\")] public static extern int GetWindowTextLength(IntPtr h);"
	sig += " [DllImport(\"user32.dll\")] public static extern int GetWindowLong(IntPtr h, int i);"
	sig += " [DllImport(\"dwmapi.dll\")] public static extern int DwmGetWindowAttribute(IntPtr h, int a, out int v, int s);"
	sig += " [DllImport(\"user32.dll\")] public static extern bool SetForegroundWindow(IntPtr h);"
	sig += " [DllImport(\"user32.dll\")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int cx, int cy, uint f);"
	sig += " [DllImport(\"user32.dll\")] public static extern IntPtr GetTopWindow(IntPtr h);"
	var ps := "Add-Type -Name W -Namespace U -MemberDefinition '%s'; " % sig
	# The user's window = the first real window from the TOP of the z-order (2026-12-01): searching only below this
	# one found nothing once it sat at the bottom, so it kept the keyboard. Skip this window, hidden, minimised,
	# untitled, tool (0x80), topmost overlays (0x8), other test games (WS_EX_NOACTIVATE 0x08000000: two lanes handed
	# focus to each other and popped in front) and cloaked (hidden store app) windows. Plant focus_grab: the old search.
	var old := Plant.on("focus_grab")
	var skip := 0x80 if old else 0x08000088
	ps += "$me = [IntPtr]%d; $w = %s; " % [hwnd, "[U.W]::GetWindow($me, 2)" if old else "[U.W]::GetTopWindow([IntPtr]::Zero)"]
	ps += "while ($w -ne [IntPtr]::Zero) { $c = 0; [void][U.W]::DwmGetWindowAttribute($w, 14, [ref]$c, 4); "
	ps += "if ($w -ne $me -and [U.W]::IsWindowVisible($w) -and -not [U.W]::IsIconic($w) -and [U.W]::GetWindowTextLength($w) -gt 0 -and -not ([U.W]::GetWindowLong($w, -20) -band %d) -and $c -eq 0) { break }; " % skip
	ps += "$w = [U.W]::GetWindow($w, 2) }; "
	ps += "if ($w -ne [IntPtr]::Zero) { [void][U.W]::SetForegroundWindow($w) }; "
	# let that window come up first, then lift this one above it without focus
	# (topmost and back: a plain HWND_TOP didn't stay above it) or send it behind
	ps += "Start-Sleep -Milliseconds 150; "
	if on_top:
		ps += "[void][U.W]::SetWindowPos($me, [IntPtr](-1), 0, 0, 0, 0, 0x13); [void][U.W]::SetWindowPos($me, [IntPtr](-2), 0, 0, 0, 0, 0x13)"
	else:
		ps += "[void][U.W]::SetWindowPos($me, [IntPtr]1, 0, 0, 0, 0, 0x13)"
	OS.create_process("powershell.exe", ["-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden",
		"-EncodedCommand", Marshalls.raw_to_base64(ps.to_utf16_buffer())])


func _recording() -> bool:
	return Engine.get_write_movie_path() != ""


## Windows only, via a hidden PowerShell: give focus back to the window the user
## had before the launch (tools/run_test.sh passes it as --refocus=<hwnd>), then
## SetWindowPos(HWND_BOTTOM, NOACTIVATE), centred on the primary screen.
static func send_window_behind() -> void:
	if DisplayServer.get_name() == "headless":
		return # no window, and pumping input here precedes the menu's creation
	if OS.has_environment("FN_TEST_DESKTOP"):
		return  # no desktop interaction, including late refocusing of the user's old window
	if OS.get_name() != "Windows" or Args.user().has("--show"):
		return
	# Godot activates its window when it opens, ~4 s before this runs (measured 2026-12-01): too late to step aside
	# here (minimising here made it worse). tools/run_game.sh starts tools/focus_guard.ps1 first, which hands the
	# keyboard straight back.
	var hwnd := DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE)
	var screen := DisplayServer.screen_get_usable_rect(0)
	var size := DisplayServer.window_get_size_with_decorations()
	var pos := screen.position + (screen.size - size) / 2
	var sig := "[DllImport(\"user32.dll\")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int cx, int cy, uint f);"
	sig += " [DllImport(\"user32.dll\")] public static extern bool SetForegroundWindow(IntPtr h);"
	sig += " [DllImport(\"user32.dll\")] public static extern int GetWindowLong(IntPtr h, int i);"
	sig += " [DllImport(\"user32.dll\")] public static extern int SetWindowLong(IntPtr h, int i, int v);"
	sig += " [DllImport(\"user32.dll\")] public static extern bool SetLayeredWindowAttributes(IntPtr h, uint k, byte a, uint f);"
	# WS_EX_NOACTIVATE (no focus from a click) | WS_EX_LAYERED + WS_EX_TRANSPARENT
	# (clicks pass through), drawn fully opaque.
	var ex := 0x08080020
	var prev := 0
	for a in Args.user():
		if a.begins_with("--refocus="):
			prev = a.get_slice("=", 1).to_int()
	var ps := "Add-Type -Name W -Namespace U -MemberDefinition '%s'; " % sig
	if prev != 0:
		ps += "[void][U.W]::SetForegroundWindow([IntPtr]%d); " % prev
	ps += "$h = [IntPtr]%d; [void][U.W]::SetWindowLong($h, -20, ([U.W]::GetWindowLong($h, -20) -bor %d)); " % [hwnd, ex]
	ps += "[void][U.W]::SetLayeredWindowAttributes($h, 0, 255, 2); "
	# HWND_BOTTOM, NOSIZE | NOACTIVATE | FRAMECHANGED | SHOWWINDOW
	ps += "[void][U.W]::SetWindowPos($h, [IntPtr]1, %d, %d, 0, 0, 0x71)" % [maxi(pos.x, 0), maxi(pos.y, 0)]
	# -EncodedCommand (UTF-16LE base64) so the quotes survive the command line.
	OS.create_process("powershell.exe", ["-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden",
		"-EncodedCommand", Marshalls.raw_to_base64(ps.to_utf16_buffer())])
	# Those calls wait for this window's thread to answer. Answer them here
	# until the window has moved (max 3 s), before the world build keeps this
	# thread busy for ~8 s: the window sat mostly off screen until then (the
	# user, 2026-10-19). OS.execute (waiting for PowerShell) deadlocked.
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 3000:
		DisplayServer.process_events()
		if DisplayServer.window_get_position_with_decorations().distance_to(pos) < 4:
			break
		OS.delay_msec(10)
	print("[PlayTest] window behind in %d ms" % (Time.get_ticks_msec() - t0))


var _viewer := ""
var _viewer_next := 0
## Copying the picture for the viewer stalls a frame by ~15 ms, 12 times a second: never while the frame rate is measured
## (2026-12-25: 12 % of the frames of the lag drive were this).
var _viewer_off := false
const FPS_SCENARIOS := ["lag", "lag_census", "perf", "mast_fps"]


func _send_view() -> void:
	var request := _viewer.path_join("watch")
	_viewer_next = Time.get_ticks_msec() + 300
	if not FileAccess.file_exists(request) or Time.get_unix_time_from_system() - FileAccess.get_modified_time(request) > 3:
		return
	_viewer_next = Time.get_ticks_msec() + 80
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		return
	if image.get_width() > 960:
		image.resize(960, maxi(1, roundi(960.0 * image.get_height() / image.get_width())))
	var temp := _viewer.path_join("next.jpg")
	if image.save_jpg(temp, 0.84) == OK:
		DirAccess.rename_absolute(temp, _viewer.path_join("frame.jpg"))


func _process(delta: float) -> void:
	if not _viewer.is_empty() and not _viewer_off and Time.get_ticks_msec() >= _viewer_next:
		_send_view()
	_frame_times.append(delta)
	# T1: drawing came back on although the flag read false (P1c: after the world build, after an F1
	# jump). Seen by the frames-drawn count, never by the flag: switch it off again (one frame), at most
	# every 30 ticks; each re-arm is counted in the scenario's [speed] line.
	if nodraw and _nd_armed and not _picture and Engine.get_frames_drawn() > _nd_drawn0 + 2 \
			and Engine.get_physics_frames() - _nd_rearm_pf >= 30:
		_nd_rearm_pf = Engine.get_physics_frames()
		_nd_rearms += 1
		nodraw_off("drawing was back on")


var _picture := false            ## P1c: a picture is waiting for its drawn frame


var _nd_armed := false           ## T1: drawing has been switched off once (after a scenario's setup)
var _nd_drawn0 := 0              ## frames drawn when it was last switched off (+ the frame in flight)
var _nd_rearm_pf := -999
var _nd_rearms := 0              ## times the detector found drawing back on
var _nd_pictures := 0            ## frames drawn for a picture (shot / grab_p1)


## T1 (speed research): switch drawing off with one drawn frame on -> off. P1c: setting
## render_loop_enabled = false early (in _ready, at tick 1) read back false but the engine drew on;
## after a drawn frame's on -> off mid-scenario it stopped. Called after each scenario's setup
## (_ghat_start: every F1 jump, every ghat_heat profile) and by the detector in _process.
func nodraw_off(why: String) -> void:
	if not nodraw or _picture:
		return
	_picture = true
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	# T1 (2026-11-11): read the frame back before switching off. Every switch-off that stuck (P1c:
	# shot / grab_p1, which read the picture) did this; every one that didn't (P1c's early toggles,
	# T1 run 6's nodraw_off) didn't, and the engine drew every tick with the flag false.
	get_viewport().get_texture().get_image()
	RenderingServer.render_loop_enabled = false
	_picture = false
	_nd_armed = true
	_nd_drawn0 = Engine.get_frames_drawn() + 1
	if why != "drawing was back on" or _nd_rearms <= 3 or _nd_rearms % 50 == 0:
		print("[nodraw] off (%s) at physics frame %d, frames drawn %d (re-arms so far %d)" % [why, Engine.get_physics_frames(), Engine.get_frames_drawn(), _nd_rearms])


## After a picture's one drawn frame: off again, counted.
func _nd_picture_done(what: String) -> void:
	RenderingServer.render_loop_enabled = false
	_picture = false
	_nd_pictures += 1
	_nd_drawn0 = Engine.get_frames_drawn() + 1
	print("[nodraw] %s: frames drawn %d, physics frames %d" % [what, Engine.get_frames_drawn(), Engine.get_physics_frames()])


## T1 (speed research): game time in ms = physics ticks (60 / s). Under FAST (--fixed-fps 60,
## uncapped) every tick is exactly 1/60 s of game, so a wall-clock deadline would loosen by the
## speed-up. Gameplay deadlines use clk() / el_ms(): the elapsed time is the LARGER of game and wall,
## so a deadline is never looser than before on either clock: at 1x (physics can't run ahead of the
## wall clock) it is exactly the old wall deadline; fast, the game clock decides.
## v8 (spec_tspeed T3, 2026-12-01): on the game's own clock (GameClock._ms, the raw sum of the physics steps), not
## physics frames x 1000 / ticks per second, which is wrong once the test speed changes the tick rate. Identical at
## 1x; it stops while the game is paused (physics frames don't).
static func gms() -> int:
	return int(GameClock._ms)


func clk() -> Vector2i:
	return Vector2i(Time.get_ticks_msec(), gms())


func el_ms(t0: Vector2i) -> int:
	# T4 v2 (recording profile): Movie Maker runs the game slower than real time (68-87 %), so the
	# wall clock runs ahead of the recorded world; a recorded walk's deadlines are on the game clock
	# (the clock the video plays at). Elsewhere the larger of the two, as T1 made it.
	if _recording():
		return gms() - t0.y
	return maxi(Time.get_ticks_msec() - t0.x, gms() - t0.y)


## Game s elapsed only (reporting).
func game_s(t0: Vector2i) -> float:
	return (gms() - t0.y) / 1000.0


func wall_s(t0: Vector2i) -> float:
	return (Time.get_ticks_msec() - t0.x) / 1000.0


# --- input injection -----------------------------------------------------------

# --- T4 v2: first-failure cancellation (test only) ---------------------------------
## A walk's first FAIL bumps the generation and closes the input gate: helpers check the
## generation after every await and before every send (walk_breath_bot), and the gate drops any
## press a helper still sends (an old-style helper that never checks). Releases always go through.
var walk_gen := 0
var input_gate := false          ## true = closed: presses are dropped and counted
var blocked_sends := 0           ## presses dropped by the closed gate
var input_sends := 0             ## presses that went through (all input kinds)
var input_trace: Array = []      ## [game ms, kind, code, value] of every input sent (the trajectory gate reads it)
var helpers_running := 0         ## spawned helpers still running (LiveControl counts them)


## false = the gate dropped it (counted); true = send it (and trace it).
func _gate_send(kind: String, code: int, v: float) -> bool:
	if input_gate and v != 0.0:
		blocked_sends += 1
		return false
	input_sends += 1
	input_trace.append([gms(), kind, code, snappedf(v, 0.001)])
	if input_trace.size() > 4000:
		input_trace = input_trace.slice(2000)
	return true


## Resume fix (2026-11-17, R1/R2): a walk's input lands in the physics tick it was sent, not at the next
## DRAWN frame (a fresh run at 32 fps started P2 walking ~4 ticks later than one at 41-48 fps: 0.29 m
## apart after 3 s). LiveControl sets it for walks; other tests keep the old timing. Stick movement ONLY: flushing
## a key (F1) ran the dev menu inside the physics tick (engine error p_elem->_root, F3 2026-11-17).
var flush_inputs := false


## E in the older tests means "do what the prompt offers". Since List 14 (the user, 2026-12-30) a thing has its own key: like a
## player the test reads the prompt and presses the key it names; a prompt with [E] in it keeps E. The release follows the press.
const OWN_KEYS := {"[F]": KEY_F, "[T]": KEY_T, "[B]": KEY_B, "[X]": KEY_X}
var _e_is: Key = KEY_NONE
var plain_e := false             ## true: E is E, whatever the prompt says (a test that E does nothing there)

func _read_key(k: Key, down: bool) -> Key:
	if k != KEY_E or plain_e:
		return k
	if down and _e_is == KEY_NONE:
		_e_is = KEY_E
		var said: String = boot.players[boot.kbm_owner].prompt_text if boot != null and boot.players.size() > boot.kbm_owner else ""
		if not said.contains("[E]"):
			var first := 1 << 20
			for tag: String in OWN_KEYS:
				var at := said.find(tag)
				if at >= 0 and at < first:
					first = at
					_e_is = OWN_KEYS[tag]
			if _e_is == KEY_E and boot != null and boot.players.size() > boot.kbm_owner and boot.players[boot.kbm_owner].seat != null:
				_e_is = KEY_F                # in a seat with nothing before you E used to get you out: F now
	var out := _e_is if _e_is != KEY_NONE else k
	if not down:
		_e_is = KEY_NONE
	return out


func key(k: Key, down: bool) -> void:
	k = _read_key(k, down)
	if not _gate_send("key", k, 1.0 if down else 0.0):
		return
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)
	if rig != null:
		rig.request("key", k, 1.0 if down else 0.0)


## A quick human tap: held for ~70 ms of real time, however fast frames are.
func tap(k: Key, hold_s := 0.07) -> void:
	key(k, true)
	await wait(hold_s)
	key(k, false)
	await wait(0.08)


## Hold a key for whole physics ticks. The press is sent again only if a window
## focus change dropped it: a fresh press every tick would read as 60 taps a second.
func hold_physics(k: Key, seconds: float) -> void:
	var _mo := mrec.open("hold", seconds + 2.0) if mrec != null else ""
	key(k, true)
	var really := _e_is if k == KEY_E and _e_is != KEY_NONE else k      # the key the prompt named (plain_e: E)
	for _i in int(ceil(seconds * 60.0)):
		await get_tree().physics_frame
		if not Input.is_physical_key_pressed(really):
			key(k, true)
	key(k, false)
	await physics_frames(3)  # let the release land (a pour lets go of the can)
	if mrec != null: mrec.close(_mo)


## F5 bench (test only): n taps of N (P1's nav swing), each judged by its effect: nav_aside must
## flip once per tap. Logs every tap with the focus changes since the bench began.
## -> "tag: <ok> ok, <dropped> no flip, <double> ... focus changes <k>"
var bench_lines: Array = []


func mouse(rel: Vector2) -> void:
	if not _gate_send("mouse_move", 0, 1.0):
		return
	var e := InputEventMouseMotion.new()
	e.relative = rel
	e.screen_relative = rel
	Input.parse_input_event(e)


## "Back" to the driver P1 looks at: E held, the mouse up, let go.
func sign_back() -> void:
	key(KEY_E, true)
	await wait(0.1)
	mouse(Vector2(0, -90) / p1().dev.look_sensitivity)
	await wait(0.4)
	key(KEY_E, false)


func release_all() -> void:
	for k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT, KEY_SPACE, KEY_CTRL, KEY_E, KEY_X, KEY_F, KEY_L, KEY_R, KEY_C, KEY_ESCAPE]:
		key(k, false)


func wait(s: float) -> void:
	var _mo := mrec.open("wait", s + 2.0) if mrec != null else ""
	await _rig_pause_guard()
	if Plant.on("wait_frames"):
		# planted (v8/tspeed_walk): the old frame-clock wait, which ignores the test speed (k x s game s at k)
		await get_tree().create_timer(s, true, false, true).timeout
	else:
		await game_wait(s)
	await _rig_pause_guard()
	if mrec != null: mrec.close(_mo)


## v8 (spec_tspeed T3, GPT audit #4): `s` seconds of GAME time, counted from the physics steps (GameClock), so a
## wait is the same game time at any test speed and isn't rounded to drawn frames. While the game is paused
## (the F1 menu's own taps: DevMenu pauses it) the game clock stands still, so that part counts on the PC clock.
func game_wait(s: float) -> void:
	var left := s * 1000.0
	while left > 0.001:
		if get_tree().paused:
			var w := Time.get_ticks_usec()
			await get_tree().process_frame
			left -= (Time.get_ticks_usec() - w) / 1000.0
		else:
			var g := GameClock._ms
			await get_tree().physics_frame
			left -= GameClock._ms - g


## The pause guard (c1): a wrapped scenario never steps through a paused game
## (its timers run while paused: the old E3). It holds here and says so once;
## the outside watcher sees the world clock stop and ends the run.
func _rig_pause_guard() -> void:
	if not RIG_NEEDS.has(RigBeat.scen) or not get_tree().paused:
		return
	RigBeat.event("pause_hold", "%s: the game is paused (%s); the test holds instead of carrying on" % [RigBeat.scen, str(boot.pause_note).substr(0, 60)])
	while get_tree().paused:
		await get_tree().process_frame


func physics_frames(n: int) -> void:
	var _mo := mrec.open("frames", n / 60.0 + 2.0) if mrec != null else ""
	for _i in n:
		await get_tree().physics_frame
	if mrec != null: mrec.close(_mo)


func log_line(s: String) -> void:
	print("[test] " + s)
	RigBeat.step = s


func check(ok: bool, what: String) -> void:
	_last_check = what
	log_line(("PASS  " if ok else "FAIL  ") + what)
	if mrec != null:
		mrec.check(what, ok)
	if not ok:
		_failures.append(what)


func shot(tag: String) -> void:
	if headless:
		return      # nothing is drawn (and frame_post_draw never fires)
	var _mo := mrec.open("shot:" + tag + "", 5.0) if mrec != null else ""
	if nodraw:
		_picture = true
		RenderingServer.render_loop_enabled = true    # P1c: draw this one frame (drawn after this tick's scripts)
	if mrec != null and mrec.fixture == "n5" and mrec.active():
		RenderingServer.render_loop_enabled = false   # builder's N5 control only: the engine stops drawing, physics runs on
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if nodraw:
		_nd_picture_done("shot " + tag)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shots_dir))
	img.save_png(shots_dir + "/test_%s.png" % tag)
	log_line("shot test_%s.png" % tag)
	_capture_row(tag)
	if mrec != null: mrec.close(_mo)


## F7 (speed research fix round, test only): one row per picture in <shots_dir>/captures.jsonl, written
## right after the file: scenario, tag, drawn / physics frame, game ms, unix time, the file's sha256 and
## the last check before it. tools/method/captures.py turns it into the run's capture inventory.
var _last_check := ""


func _capture_row(tag: String) -> void:
	var f := shots_dir + "/test_%s.png" % tag
	var row := {"scenario": RigBeat.scen, "tag": tag, "file": "test_%s.png" % tag, "frame": Engine.get_frames_drawn(),
		"physics_frame": Engine.get_physics_frames(), "game_ms": gms(), "unix": Time.get_unix_time_from_system(),
		"sha256": FileAccess.get_sha256(f), "last_check": _last_check}
	var p := shots_dir + "/captures.jsonl"
	var fa := FileAccess.open(p, FileAccess.READ_WRITE) if FileAccess.file_exists(p) else FileAccess.open(p, FileAccess.WRITE)
	if fa == null:
		push_warning("captures.jsonl: %s" % FileAccess.get_open_error())
		return
	fa.seek_end()
	fa.store_line(JSON.stringify(row))
	fa.close()


# --- helpers -------------------------------------------------------------------

func p1() -> PlayerRig:
	return boot.players[0]


func p2() -> PlayerRig:
	return boot.players[1]


## The fishing village (the live line's expressions).
func village() -> FishingVillage:
	return get_tree().get_first_node_in_group("fishing_village") as FishingVillage


## The rail tunnel, and points in its service gallery for the live line: the
## gallery's middle line at road sample gate_i + k; a point down fork 1 / 2's
## side passage, d m in; in front of door 0 / 1 in the tunnel.
func tunnel() -> RailTunnel:
	return get_tree().get_first_node_in_group("rail_tunnel") as RailTunnel


func gallery_door(n: int, inside: bool) -> Vector3:
	var rt := tunnel()
	var i: int = rt.doors[n]
	return rt.road.point(i) + rt.road.right(i) * (rt._off if inside else RailTunnel.IN_W - 2.5)


func camper() -> Camper:
	return boot.camper


func kmh() -> float:
	return camper().linear_velocity.length() * 3.6


func place_player(p: PlayerRig, pos: Vector3, yaw: float) -> void:
	var _mo := mrec.open("place_player", 10.0) if mrec != null else ""
	if p.seat != null:
		p.force_exit = true
		await physics_frames(2)
	p.global_position = pos
	p.yaw = yaw
	p.rotation = Vector3(0, yaw, 0)
	p.pitch = 0.0
	p.velocity = Vector3.ZERO
	p._plan_vel = Vector2.ZERO
	if p.has_method("reset_physics_interpolation"):
		p.reset_physics_interpolation()
	# a teleport must bring whatever is in your hands along
	if p.held != null:
		p.held.global_position = p.hold_point(p.held)
		p.held.linear_velocity = Vector3.ZERO
		p.held.reset_physics_interpolation()
	await physics_frames(3)
	if mrec != null: mrec.close(_mo)


func reset_camper(route_index: int) -> void:
	var r: Route = boot.builder.route
	var p := r.point(route_index)
	var f := r.forward(route_index)
	var basis := Basis.looking_at(Vector3(f.x, 0, f.z), Vector3.UP)
	var c := camper()
	c.linear_velocity = Vector3.ZERO
	c.angular_velocity = Vector3.ZERO
	c.parking_brake = true      # a parked van
	c.global_transform = Transform3D(basis, p + Vector3.UP * 0.9)
	if c.has_method("reset_physics_interpolation"):
		c.reset_physics_interpolation()
	await physics_frames(30)


func seat_p1_driver() -> void:
	var _mo := mrec.open("seat_p1_driver", 10.0) if mrec != null else ""
	var c := camper()
	if p1().seat == null:
		p1().enter_seat(c, c.seat_nodes["driver"], "driver")
	await physics_frames(2)
	if mrec != null: mrec.close(_mo)


# --- run -----------------------------------------------------------------------

func _run() -> void:
	await wait(1.0)
	log_line("adapter=%s  refresh=%.0fHz  window=%s  pads=%s" % [
		RenderingServer.get_video_adapter_name(),
		DisplayServer.screen_get_refresh_rate(),
		"%s at %s" % [DisplayServer.window_get_size(), DisplayServer.window_get_position()],
		str(Input.get_connected_joypads())])
	log_line("route length %.0f m, %d samples" % [boot.builder.route.total_length, boot.builder.route.point_count()])
	# the live control line: no scenarios, wait for commands (tools/live.py)
	if only == "live":
		await LiveControl.new(self).run()
		return

	# After a load test reloaded the scene, only finish that check.
	if PlayTest.resume != "":
		var r := PlayTest.resume
		PlayTest.resume = ""
		_failures = PlayTest.carried_failures.duplicate()
		log_line("---- %s (after scene reload) ----" % r)
		var resumed_at := clk()
		RigBeat.scen = r
		await call("t_" + r)
		RigBeat.event("end", PlayTest.reloading_scenario)
		RigBeat.scen = ""
		if c2 != null:
			c2.sync()
		log_line("time %s %.1f s (after reload)" % [r, el_ms(resumed_at) / 1000.0])
		_record_done(PlayTest.reloading_scenario, PlayTest.scenario_fail_start)
		_finish()
		return
	_read_progress()
	var all := ["audio", "fixes", "dev", "mirrors", "feedback", "map", "story", "windmill", "windmill_fall", "fun", "solo", "gate_bypass", "wm_look", "wm_look2", "waterworks", "ww_polish", "ww_block", "ww_clot", "power", "ramp", "ramp_edges", "ramp_wedge", "ramp_load", "ghat", "ghat_menu", "tower", "maze", "maze_frights", "maze_r3", "maze_van", "maze_views", "weather", "relay", "relay_kb", "relay_views", "bino_zoom", "snowball", "overview", "tour", "climb", "carry", "journey", "mouse", "foot", "taps", "enter", "cockpit", "hud_text", "phone_van", "layout", "park", "solid", "crash", "look", "pad", "drive", "brake", "lap", "exit", "swap", "perf", "beach", "photo", "photo8_world", "photo8_mech", "roses9_world", "roses9_mech", "roses", "evidence", "bessi_jumps", "shutter", "shutter10_world", "shutter10_mech", "boat", "boat11_world", "boat11_mech", "storm", "storm_road", "decoy", "saltpans", "swing", "tunnel", "mast", "home", "step_jumps", "ts_clocks", "ts_parked", "ts_holds", "ts_spring", "ts_round", "v8_wait", "patrol_legs", "v8_stuckrule", "v8_padb", "save"]
	if boot.gym != "":
		all = GYM_SCENARIOS.get(boot.gym, ["gym"]).duplicate()
	var selection := only
	if selection == "smoke":
		all = SMOKE_GYM.duplicate() if boot.gym != "" else SMOKE_WORLD.duplicate()
		selection = ""
	elif selection == "quick" or selection == "gym_quick":
		if GYM_SCENARIOS.has(boot.gym):
			all = GYM_SCENARIOS[boot.gym].duplicate()
		else:
			all = QUICK_GYM.duplicate() if boot.gym != "" else QUICK_WORLD.duplicate()
		selection = ""
	elif selection == "full":
		if boot.gym != "":
			all = GYM_SCENARIOS.get(boot.gym, QUICK_GYM).duplicate()
		else:
			# routes (~980 s) and way_out (~460 s) have their own segment
			# (test_plan.sh full): with them this one passed the 3600 s
			# limit and broke off every time (2026-10-14)
			# the world checks that were only in the old Quick list
			for extra in ["roadworks", "house_world", "traffic_world", "mood", "driveway"]:
				if not extra in all:
					all.insert(all.find("save"), extra)
			all.insert(all.find("save"), "teleports")
			all.insert(all.find("save"), "puzzle_resets")
		selection = ""
	if selection != "":
		all = asked_order(selection).filter(func(s): return _knows(s))
	all = _rig_plan(all, selection)
	log_line("plan " + ",".join(all))
	_append_progress("plan\t%s\t%s\n" % [_segment_key(), ",".join(all)])
	for s in all:
		if _done.has(s):
			log_line("---- %s: done in the earlier run, skipped (%d failure(s) then) ----" % [s, _done[s].size()])
			for f in _done[s]:
				_failures.append(f + "  (earlier run)")
			continue
		log_line("---- %s ----" % s)
		# a test after the return's tests starts on the way out: the storm,
		# the blown bridge, the cut power, creatures after Naresh, him at home
		# put away (the full run's old tests inherited all of it, 2026-10-01)
		if boot.gym == "" and not s in RETURN_SCENARIOS and boot.story != null and boot.story.flags.has("storm_on"):
			_undo_return()
		# memory as the run goes on: the long runs have crashed in the graphics
		# driver after 35+ minutes; a steady climb here would say why
		log_line("mem: video %d MB, textures %d MB, static %d MB, objects %d" % [
			int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0),
			int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0),
			int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0),
			int(Performance.get_monitor(Performance.OBJECT_COUNT))])
		var started_at := clk()
		var fd0 := Engine.get_frames_drawn()
		var pics0 := _nd_pictures
		var rearm0 := _nd_rearms
		PlayTest.reloading_scenario = s
		PlayTest.scenario_fail_start = _failures.size()
		release_all()
		await fresh_hands()
		if s.begins_with("opening"):
			await _p2_on_keyboard()
		RigBeat.scen = s
		RigBeat.event("start", s)
		if inject != null:
			inject.arm()
		var _ep := mrec.open("episode:" + s, float(EPISODE_S.get(s, 90.0))) if mrec != null else ""
		# T1's deadline-negative control (test-only fixture, off by default): one step overruns its
		# 10 game s budget by 5 game s. The method must call it STALLED (by name) at any speed; fast it
		# takes ~3 wall s, so a wall-clock judge would let it through.
		# Fix round (GPT's blocker 2): late_close runs it 10.5 game s (just over, then it CLOSES: the
		# method must judge the closed step, STALLED); on_time 9.5 game s (must pass).
		var _fx: PackedStringArray = mrec.fixture.split(",") if mrec != null else PackedStringArray()
		var _ov := 15.0 if _fx.has("overrun") else (10.5 if _fx.has("late_close") else (9.5 if _fx.has("on_time") else 0.0))
		if _ov > 0.0 and mrec.active():
			var _oc := mrec.open("overrun_control", 10.0)
			for _i in int(_ov * 60.0):
				await get_tree().physics_frame
			mrec.close(_oc)
			print("[overrun_control] %s: closed after %.2f game s (budget 10)" % [mrec.fixture, _ov])
		_viewer_off = s in FPS_SCENARIOS
		if has_method("t_" + s):
			await call("t_" + s)
		else:
			await (load("res://scripts/dev/tests/%s.gd" % s) as GDScript).new().run(self)
		if mrec != null:
			mrec.close(_ep)
		RigBeat.event("end", s)
		RigBeat.scen = ""
		if c2 != null:
			c2.sync()
		release_all()
		await _unplug_test_pad()
		log_line("time %s %.1f s" % [s, el_ms(started_at) / 1000.0])
		# T1: speed and drawing per scenario (with --nodraw: frames drawn ~= pictures + re-arms + a few)
		print("[speed] %s: game %.1f s in wall %.1f s = %.2fx; frames drawn %d over %d physics frames (pictures %d, nodraw re-arms %d, nodraw %s)" % [
			s, game_s(started_at), wall_s(started_at), game_s(started_at) / maxf(wall_s(started_at), 0.001),
			Engine.get_frames_drawn() - fd0, int(game_s(started_at) * 60.0 + 0.5), _nd_pictures - pics0, _nd_rearms - rearm0, nodraw])
		if PlayTest.resume != "":
			return      # the scene is reloading; the new test node finishes up
		_record_done(s, PlayTest.scenario_fail_start)
	_finish()


## The order a comma list runs in: as asked, each name once, save last (it
## reloads the scene: nothing after it runs). tools/method/runner_check.py runs
## these lines as Python: keep them plain.
static func asked_order(selection: String) -> Array:
	var order := []
	for s in selection.split(","):
		if s != "save" and not s in order:
			order.append(s)
	if "save" in selection.split(","):
		order.append("save")
	return order


## c1 before step 1: the order the scenarios will really run in, checked.
## Anything after `save` never runs (it reloads the scene); an asked name
## with no t_<name> or missing from the order never runs either. Then each
## wrapped scenario's declared needs are run once on the loaded world.
## All are TEST problems, written to the rig file for the outside watcher.
func _rig_plan(order: Array, selection: String) -> Array:
	if inject != null:
		order = inject.plan(order, selection)
	RigBeat.event("plan", ",".join(order))
	var si := order.find("save")
	if si >= 0 and si < order.size() - 1:
		RigBeat.event("lint", "queued after save (save reloads the scene, these never run): " + ",".join(order.slice(si + 1)))
	if selection != "":
		for s in selection.split(","):
			if not _knows(s):
				RigBeat.event("lint", "asked for %s: no such scenario (t_%s)" % [s, s])
			elif not s in order:
				RigBeat.event("lint", "asked for %s: not in the run order" % s)
	var needs: Dictionary = RIG_NEEDS
	if inject != null:
		needs = inject.needs(RIG_NEEDS)
	for s in order:
		for ex in needs.get(s, []):
			var e := Expression.new()
			var err := e.parse(ex)
			if err != OK:
				RigBeat.event("need", "%s: '%s' doesn't parse: %s" % [s, ex, e.get_error_text()])
				continue
			var v = e.execute([], self, false)
			if e.has_execute_failed():
				RigBeat.event("need", "%s: '%s' fails: %s" % [s, ex, e.get_error_text()])
			elif v == null:
				RigBeat.event("need", "%s: '%s' is null" % [s, ex])
	return order


func _segment_key() -> String:
	return "%s|%s" % [boot.gym, only]


## What an earlier, broken-off run of this segment already finished.
func _read_progress() -> void:
	if progress_path == "" or not FileAccess.file_exists(progress_path):
		return
	var key := _segment_key()
	var fails := {}              # a scenario's failures count only once its "done" line follows
	for line in FileAccess.get_file_as_string(progress_path).split("\n", false):
		var f := line.split("\t")
		if f.size() < 3 or f[1] != key:
			continue
		if f[0] == "fail" and f.size() >= 4:
			if not fails.has(f[2]):
				fails[f[2]] = []
			fails[f[2]].append(f[3])
		elif f[0] == "done":
			_done[f[2]] = fails.get(f[2], [])
			fails.erase(f[2])
	if not _done.is_empty():
		log_line("resuming: %d scenario(s) of this segment already done" % _done.size())


## Write a finished scenario (and the failures it added) to the progress file.
## Failures first, then "done", in one write: a crash before it leaves the
## scenario unfinished, so the resumed run plays it again.
func _record_done(s: String, fail_from: int) -> void:
	var key := _segment_key()
	var text := ""
	for i in range(fail_from, _failures.size()):
		text += "fail\t%s\t%s\t%s\n" % [key, s, _failures[i].replace("\t", " ").replace("\n", " ")]
	text += "done\t%s\t%s\n" % [key, s]
	_append_progress(text)


func _append_progress(text: String) -> void:
	if progress_path == "":
		return
	var fa := FileAccess.open(progress_path, FileAccess.READ_WRITE) if FileAccess.file_exists(progress_path) else FileAccess.open(progress_path, FileAccess.WRITE)
	if fa == null:
		log_line("could not write the progress file %s" % progress_path)
		return
	fa.seek_end()
	fa.store_string(text)
	fa.close()


## The opening's scenarios play P2 with the keyboard (TAB); with a real pad
## plugged in, P2 would be on it and TAB leaves the keyboard with P1. Put P2
## on the keyboard, solo view, as with no pad.
func _p2_on_keyboard() -> void:
	if boot.devices.size() < 2 or boot.devices[1].kind == InputDevice.Kind.KBM:
		return
	boot._set_p2_device(InputDevice.keyboard())
	boot._set_layout(Boot.Layout.SOLO)
	await physics_frames(3)


## Scenarios that plug in a pretend pad for P2 leave it plugged in; unplug it
## (and clear the pause that causes) so the next one starts as a real session
## would. A real connected pad is left alone.
func _unplug_test_pad() -> void:
	if not InputDevice.gamepads().is_empty() or boot.devices.size() < 2:
		return
	if boot.devices[1].kind == InputDevice.Kind.PAD:
		boot._on_joy_changed(boot.devices[1].pad, false)
		await physics_frames(2)
		if boot.paused:
			boot._toggle_pause()
		await physics_frames(2)


func _finish() -> void:
	RigBeat.event("quit", "failures=%d" % _failures.size())
	log_line("window ended at %s" % DisplayServer.window_get_position())
	log_line("==== %d failure(s) ====" % _failures.size())
	for f in _failures:
		log_line("  - " + f)
	var queue: Variant = (load("res://scripts/dev/TestQueue.gd") as GDScript).get("on")
	if queue != null and is_instance_valid(queue):
		queue.done()                 # the next test, in this same game
		return
	get_tree().quit(1 if not _failures.is_empty() else 0)


# --- scenarios -----------------------------------------------------------------

## A simulated controller on device 0: P2 must pick it up, switch to split
## screen, walk, look, use the doors and drive with the triggers, and neither
## player's input may move the other.
func pad_axis(axis: JoyAxis, v: float) -> void:
	if not _gate_send("axis", axis, v):
		return
	var e := InputEventJoypadMotion.new()
	e.device = 0
	e.axis = axis
	e.axis_value = v
	Input.parse_input_event(e)
	if flush_inputs:
		Input.flush_buffered_events()
	if rig != null:
		rig.request("axis", axis, v)


func pad_button(b: JoyButton, down: bool) -> void:
	if not _gate_send("button", b, 1.0 if down else 0.0):
		return
	var e := InputEventJoypadButton.new()
	e.device = 0
	e.button_index = b
	e.pressed = down
	Input.parse_input_event(e)
	if rig != null:
		rig.request("button", b, 1.0 if down else 0.0)


func pad_tap(b: JoyButton) -> void:
	pad_button(b, true)
	await wait(0.07)
	pad_button(b, false)
	await wait(0.08)


## A real wheel can be device 0 too, and holds D-pad up for ever (a PXN V10's gear lever, 2026-12-25): pressing it again
## would be no new press. Let go of whatever is down.
func _pad_let_go() -> void:
	for b in range(JOY_BUTTON_SDL_MAX):
		if Input.is_joy_button_pressed(0, b as JoyButton):
			pad_button(b as JoyButton, false)
	await physics_frames(2)


## Stand `dist` metres from a point and look straight at it.
func face_point(p: PlayerRig, target: Vector3, dist: float, side := Vector3.ZERO) -> void:
	var _mo := mrec.open("face_point", 10.0) if mrec != null else ""
	var dir := side if side != Vector3.ZERO else Vector3(1, 0, 0.3)
	dir.y = 0.0
	dir = dir.normalized()
	var stand := target + dir * dist
	stand.y = Landscape.ground(stand.x, stand.z) + 0.1
	var d := target - stand
	await place_player(p, stand, atan2(-d.x, -d.z))
	var eye := stand + Vector3.UP * (PlayerRig.STAND_HEIGHT - 0.16)
	p.pitch = atan2(target.y - eye.y, Vector2(target.x - eye.x, target.z - eye.z).length())
	await physics_frames(3)
	if mrec != null: mrec.close(_mo)


## Put a can back where the level placed it, full or as given, off any rack.
func reset_can(tag: String, litres: float) -> FuelCan:
	var can := find_can(tag)
	if can.stowed_in != null:
		can.unstow()
	for h in can.holders.duplicate():
		h.drop_held()
	can.litres = litres
	can._update_mass()
	can._refresh_prompt()
	can.pouring = false
	can.global_transform = Transform3D(Basis(), boot.builder.poi[tag])
	can.linear_velocity = Vector3.ZERO
	can.angular_velocity = Vector3.ZERO
	can.reset_physics_interpolation()
	await physics_frames(20)
	return can


## Every scenario starts with empty hands and nothing open, whatever the last
## one left behind.
func fresh_hands() -> void:
	for pl in boot.players:
		pl.drop_held()
		pl.set_map_open(false)
		pl.journal_open = false
	# valve B slips in play; the older checks pump with nobody at the valves
	# (the water works test switches it on for its own slip checks)
	var sta := get_tree().get_first_node_in_group("cooling_station") as CoolingStation
	if sta != null:
		sta.co_op = 0
	await physics_frames(2)


func find_can(tag: String) -> FuelCan:
	# it may have been stowed on the van's rack by an earlier scenario
	return boot.world.find_child("FuelCan_" + tag, true, false) as FuelCan


## Put the van on a road near a point of interest, facing along the road.
func van_to(poi_pos: Vector3) -> void:
	var c := camper()
	var near: Dictionary = boot.builder.network.nearest(poi_pos.x, poi_pos.z)
	var r: Route = near["road"]
	var i: int = near["index"]
	var p := r.point(i)
	var f := r.forward(i)
	c.freeze = false
	c.linear_velocity = Vector3.ZERO
	c.angular_velocity = Vector3.ZERO
	c.global_transform = Transform3D(Basis.looking_at(Vector3(f.x, 0, f.z), Vector3.UP), p + Vector3.UP * 0.9)
	c.snap_visuals()
	c.parking_brake = true      # a parked van
	await physics_frames(20)


func station() -> CoolingStation:
	return get_tree().get_first_node_in_group("cooling_station") as CoolingStation


static var resume := ""
static var carried_failures: Array[String] = []
static var reloading_scenario := ""  ## the scenario running when a load test reloads the scene
static var scenario_fail_start := 0
static var expect := {}


func _l6_in_hand(p: PlayerRig) -> int:
	var h := p.head.get_node_or_null("NutHand")
	return 0 if h == null else int(h.seen())


## A picture from a place in the van's own frame, by a camera of its own.
func _van_pic(tag: String, from: Vector3, to: Vector3) -> void:
	var cam := Camera3D.new()
	cam.near = 0.05
	cam.far = 3000.0
	cam.fov = 50.0
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	boot.viewports[0].add_child(cam)
	var b := camper()._body_root.global_transform
	cam.global_transform = Transform3D(Basis.looking_at(b * to - b * from, Vector3.UP), b * from)
	cam.current = true
	await wait(0.15)
	await shot(tag)
	cam.queue_free()
	p1().cam.current = true


## Open grass beside a road, `len_m` straight out from it, nothing in the way: the van's place at the road's edge,
## looking out. `steep`: the least rise over that run (0 = as level as can be).
func _l6_meadow(len_m: float, steep := 0.0) -> Transform3D:
	var space: PhysicsDirectSpaceState3D = camper().get_world_3d().direct_space_state
	var box := BoxShape3D.new()
	box.size = Vector3(4.0, 1.4, 4.0)
	for nm: String in ["valley_road", "pump_house_road", "west_road", "home_lane", "beach_road", "ghat_road"]:
		var r: Route = boot.builder.network.road(nm)
		for i in range(20, r.point_count() - 20, 4):
			for s: float in [-1.0, 1.0]:
				var out := (r.right(i) * s * Vector3(1, 0, 1)).normalized()
				var good := true
				var y0 := 0.0
				var y1 := 0.0
				var d := 4.0
				while d < len_m and good:
					var q := r.point(i) + out * d
					q.y = Landscape.ground(q.x, q.z)
					if d == 4.0:
						y0 = q.y
					var rise := q.y - y1 if d > 4.0 else 0.0
					y1 = q.y
					good = absf(rise) < (0.35 if steep == 0.0 else 1.3) and rise > -0.35
					if good and d > 9.0:
						good = GroundGrip.softness(q) > 0.95 and camper().grip.mud_can(Vector2(q.x, q.z))
					if good:
						var ask := PhysicsShapeQueryParameters3D.new()
						ask.shape = box
						ask.transform = Transform3D(Basis(), q + Vector3.UP * 1.6)
						ask.collision_mask = 1 | 2 | 64 | LevelBuilder.VAN_BLOCK
						ask.exclude = [camper().get_rid()]
						for hit in space.intersect_shape(ask):
							good = good and (hit["collider"] as Node).name == "Terrain" and steep > 0.0
					d += 4.0
				if good and (steep == 0.0 or y1 - y0 > steep):
					log_line("meadow: %s sample %d side %.0f, rises %.1f m over %.0f m" % [nm, i, s, y1 - y0, len_m])
					return Transform3D(Basis.looking_at(out, Vector3.UP), r.point(i) + out * 2.0 + Vector3.UP * 0.9)
	return Transform3D()


func _l6_put(xf: Transform3D, v := 0.0) -> void:
	var c := camper()
	c.freeze = false
	c.set_parking_brake(false)
	c.global_transform = xf
	c.linear_velocity = -xf.basis.z * v
	c.angular_velocity = Vector3.ZERO
	c.snap_visuals()


## The wheel change as one player does it by hand (TyreChange.gd): jack and brace
## off the back doors, crank, five nuts, flat off, spare on, five nuts, down.
func _change_tyre(p: PlayerRig, looks: bool) -> void:
	var c := camper()
	var t: Variant = c.tyre
	var back := c.global_basis.z
	await _open_back(p)              # the jack hangs on their inner side
	await _at_tyre(p, "jack_clamp", back)
	check(p.prompt_text.contains("jack"), "the jack hangs on the back door ('%s')" % p.prompt_text)
	await tap(KEY_E)
	check(p.held == t.jack, "E takes the jack")
	await _at_tyre(p, "jack")
	check(c.driver == null, "working at the wheel never puts you in the seat")
	log_line("jack in hand at the sill: '%s'" % p.prompt_text)
	await tap(KEY_E)
	check(t.jack_placed(), "the jack stands under the sill")
	await wait(0.3)
	await _at_tyre(p, "jack")
	log_line("at the standing jack: '%s'" % p.prompt_text)
	await hold_physics(KEY_E, 5.4)
	check(t.raised > 0.92, "cranking lifts the corner (%.2f)" % t.raised)
	if looks:
		await shot("tyre_jacked")
	await _at_tyre(p, "brace_clamp", back)
	await tap(KEY_E)
	check(p.held == t.brace, "E takes the wheel brace")
	await _at_tyre(p, "nut0")
	log_line("brace at a nut: '%s'" % p.prompt_text)
	if looks:
		key(KEY_E, true)
		await wait(0.6)
		await shot("tyre_nut")
		key(KEY_E, false)
		await physics_frames(3)
	await _turn_nuts(p, true)
	check(t.nuts_off() == 5, "all five nuts come off, one by one (%d)" % t.nuts_off())
	await _at_tyre(p, "wheel")
	log_line("at the loose wheel: '%s'" % p.prompt_text)
	await tap(KEY_E)
	await wait(0.4)
	check(String(t.hub) == "empty", "the flat comes off (%s)" % t.state())
	log_line("wheel off, in hand: %s; the wheel at %s, brace %s" % [p.held, c.to_local((t.wheel_centre() as Vector3)), c.to_local((t.brace as Node3D).global_position)])
	# List 5, point 18 (the user, 2026-12-23): the wheel pulled off goes into the hands, not onto the ground
	check(p.held is SpareWheel and (p.held as SpareWheel).flat, "the flat is in the hands that pulled it off (%s)" % p.held)
	if p.held != null:
		var off: Carryable = p.held
		p.drop_held()              # put down out of the way, ahead of the van
		off.global_position = c.global_transform * Vector3(float(t.side()) * 1.95, 0.0, -Camper.WHEELBASE - 1.25)
		off.linear_velocity = Vector3.ZERO
		off.reset_physics_interpolation()
	await _at_tyre(p, "spare", back)
	await tap(KEY_E)
	check(p.held is SpareWheel, "E takes the spare off the back")
	await _at_tyre(p, "wheel")
	log_line("spare at the hub: '%s'" % p.prompt_text)
	await tap(KEY_E)
	await wait(0.4)
	check(p.held == null and String(t.hub) == "wheel", "the spare goes on the hub (%s)" % t.state())
	# from the side; with something lying there (the spilled planks) a person steps round it
	for turn: float in [0.0, 0.7, -0.7, 1.2]:
		await face_point(p, (t.brace as Node3D).to_global(Vector3(0.12, 0.15, 0.0)), 1.3, (t.outward() as Vector3).rotated(Vector3.UP, turn))
		if p.prompt_text.contains("brace"):
			break
		log_line("no brace from %.1f rad round, '%s'" % [turn, p.prompt_text])
	log_line("brace on the ground at %s (van's own), '%s', ray on %s" % [c.to_local((t.brace as Node3D).global_position), p.prompt_text, p.ray.get_collider()])
	await shot("tyre_brace_down")
	await tap(KEY_E)
	check(p.held == t.brace, "the brace is picked up from where it was put down ('%s')" % p.prompt_text)
	await _turn_nuts(p, false)
	check(t.nuts_off() == 0, "the nuts are tight again (%d off)" % t.nuts_off())
	if p.held != null:
		p.drop_held()
	await wait(0.3)
	for k in 20:                                 # it rolled in front of the jack while he cranked: first it lies still
		if (t.brace as RigidBody3D).linear_velocity.length() < 0.05:
			break
		await wait(0.1)
	await _at_tyre(p, "jack")
	log_line("before letting it down: '%s', ray on %s, brace at %s" % [p.prompt_text, p.ray.get_collider(), c.to_local((t.brace as Node3D).global_position)])
	if p.prompt_text.contains("brace"):          # it lies at the jack: a person takes it away first
		await tap(KEY_E)
		await _at_tyre(p, "jack_clamp", back)
		p.drop_held()
		await _at_tyre(p, "jack")
		log_line("the brace is out of the way: '%s'" % p.prompt_text)
	await hold_physics(KEY_E, 3.4)
	if t.raised >= 0.05:
		log_line("he stopped cranking: '%s', ray on %s, brace at %s" % [p.prompt_text, p.ray.get_collider(), c.to_local((t.brace as Node3D).global_position)])
	check(t.raised < 0.05, "the van comes down (%.2f)" % t.raised)


## Every nut that is still on (or, tightening, still loose), as a person would: held on, the brace goes to the
## next nut by itself, so look at the ones left and never press E on a finished one (that drops the brace).
func _turn_nuts(p: PlayerRig, off: bool) -> void:
	var t: Variant = camper().tyre
	for _round in 3:
		for k in 5:
			if (t.nuts[k] >= 1.0) if off else (t.nuts[k] <= 0.0):
				continue
			await _at_tyre(p, "nut%d" % k)
			if p.prompt_text.contains(" the nut"):
				await hold_physics(KEY_E, 1.3)
			else:
				log_line("nut %d (%.2f): '%s', ray on %s" % [k, t.nuts[k], p.prompt_text, p.ray.get_collider()])


func _at_tyre(p: PlayerRig, what: String, side := Vector3.ZERO) -> void:
	var t: Variant = camper().tyre
	for turn: float in [0.0, 0.5, -0.5, 0.9]:       # something in the way there: a step to the side
		var at: Vector3 = t.point(what)
		await _look_at(p, at, ((t.outward() if side == Vector3.ZERO else side) as Vector3).rotated(Vector3.UP, turn))
		# the van rocks and traffic nudges it: eyes stay on the thing, as a person's do
		var now: Vector3 = t.point(what)
		var off := Vector2(p.global_position.x - now.x, p.global_position.z - now.z).length()
		if now.distance_to(at) < 0.03 and absf(off - 1.5) < 0.25:
			return
		var q := PhysicsShapeQueryParameters3D.new()
		var ball := SphereShape3D.new()
		ball.radius = 0.6
		q.shape = ball
		q.collision_mask = p.collision_mask
		q.exclude = [p.get_rid()]
		q.transform = Transform3D(Basis(), p.global_position + Vector3.UP * 0.9)
		var near := []
		for h in p.get_world_3d().direct_space_state.intersect_shape(q, 8):
			near.append(String((h["collider"] as Node).get_path()).trim_prefix("/root/Main/"))
		log_line("at the %s: it moved %.2f m while I looked, I stand %.2f m off (1.5 asked), van %.2f m/s, beside me %s" % [what, now.distance_to(at), off,
			camper().linear_velocity.length(), near])


## Stand 1.5 m off and, once the feet are down, look exactly at the point: a nut takes a true look.
func _look_at(p: PlayerRig, at: Vector3, side: Vector3) -> void:
	await face_point(p, at, 1.5, side)
	await wait(0.2)
	var d := at - p.head.global_position
	p.yaw = atan2(-d.x, -d.z)
	p.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	await physics_frames(3)


## Walk P1 with W held, turned towards the goal each tick. False when stuck.
func _key_walk(p: PlayerRig, target: Vector3, max_s := 8.0) -> bool:
	key(KEY_W, true)
	for i in int(max_s * 60.0):
		await physics_frames(1)
		var d := target - p.global_position
		d.y = 0.0
		if d.length() < 0.35:
			key(KEY_W, false)
			await physics_frames(6)
			return true
		p.yaw = atan2(-d.x, -d.z)
		p.rotation.y = p.yaw
	key(KEY_W, false)
	var ball := SphereShape3D.new()
	ball.radius = 0.7
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = ball
	ask.transform.origin = p.global_position + Vector3.UP * 0.8
	ask.exclude = [p.get_rid()]
	for hit in p.get_world_3d().direct_space_state.intersect_shape(ask):
		print("[test] in the way, maybe: %s at %s" % [hit.collider.get_path(), hit.collider.global_position])
	check(false, "P1 walks to %s (stands at %s)" % [target, p.global_position])
	return false


func mouse_button(b: MouseButton, down: bool) -> void:
	if not _gate_send("mouse", b, 1.0 if down else 0.0):
		return
	var e := InputEventMouseButton.new()
	e.button_index = b
	e.pressed = down
	Input.parse_input_event(e)


## Put a player somewhere and keep them still for a while; the most the
## creature's suspicion reached.
func exposed(p: PlayerRig, at: Vector3, seconds: float, crouch := false, cr: Creature = null) -> float:
	if crouch:
		key(KEY_CTRL, true)
		await physics_frames(20)     # already down when you arrive
	await place_player(p, at, 0.0)
	if cr != null:
		# whatever it glimpsed while you were being moved does not count
		cr.suspicion = 0.0
		cr._noticed_t = 99.0
		cr._heard_id = Hearing.last_id()
	var top := 0.0
	for _i in int(seconds * 10.0):
		await wait(0.1)
		if cr != null:
			top = maxf(top, cr.suspicion)
	if crouch:
		key(KEY_CTRL, false)
		await physics_frames(3)
	return top


func _on_ground(at: Vector3) -> Vector3:
	return Vector3(at.x, Landscape.ground(at.x, at.z) + 0.3, at.z)


var _heat_times := {}
var _lean_gap_min := 99.0


## One picture from a camera put at `from`, looking at `at` (P1's view gets
## its own camera back after).
func obs_shot(tag: String, from: Vector3, at: Vector3) -> void:
	var vp: SubViewport = boot.viewports[0]
	var prev := vp.get_camera_3d()
	var cam := Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.fov = 50.0
	vp.add_child(cam)
	cam.global_transform = Transform3D(Basis.looking_at(at - from, Vector3.UP), from)
	cam.current = true
	await physics_frames(3)
	await shot(tag)
	cam.queue_free()
	if prev != null:
		prev.current = true


# --- v8 (notes/v8/spec_merged.md, test only): the movers' goals, the stuck picture, the creature call ---

var goals := {}                  ## "p1" / "p2" -> {to, arrive, by, action_id}: while a walk helper owns the player
var van_goal := {}               ## {road, stop_idx, ad, id} while drive_until drives (cleared before its braking)
var _van_goal_n := 0
var _action_n := 0


## A walk helper takes a player. A parent action (LiveControl's walk and its sidesteps) keeps its own goal:
## -> the key this call set ("" = a parent owns it, nothing to clear).
func goal_set(k: String, to: Vector3, arrive: float, by: String) -> String:
	if goals.has(k):
		return ""
	_action_n += 1
	goals[k] = {"to": to, "arrive": arrive, "by": by, "action_id": _action_n}
	return k


func goal_clear(k: String) -> void:
	if k != "":
		goals.erase(k)


func _f3v(v: Vector3) -> Array:
	return [snappedf(v.x, 0.1), snappedf(v.y, 0.1), snappedf(v.z, 0.1)]


## The stuck picture (spec 5): a temporary 1280x720 SubViewport on the same world with its own camera; no
## player is moved. Camera at the mover / blocker midpoint, 4 m out sideways (6 m: far), 1.6 m up, looking
## at the midpoint + 0.5 m; the left side, else the right if that line is blocked, else 45 deg above. No
## blocker: side-on across the heading. -> the PNG's path (checked written and decodable) or "no picture: ...".
func shot_side(tag: String, mover_pos: Vector3, blocker_pos: Vector3, heading := Vector3.FORWARD, out := "",
		caption := "", far := false, ex: Array[RID] = []) -> String:
	if headless:
		return "no picture: headless"
	var has_b := blocker_pos != Vector3.INF and blocker_pos.is_finite()
	var mid := (mover_pos + blocker_pos) * 0.5 if has_b else mover_pos
	var axis := Vector3(blocker_pos.x - mover_pos.x, 0, blocker_pos.z - mover_pos.z) if has_b else Vector3(heading.x, 0, heading.z)
	if axis.length() < 0.05:
		axis = Vector3(heading.x, 0, heading.z)
	if axis.length() < 0.05:
		axis = Vector3.FORWARD
	axis = axis.normalized()
	var side := Vector3(-axis.z, 0, axis.x)
	var dist := 6.0 if far else 4.0
	var look := mid + Vector3.UP * 0.5
	var world: World3D = boot.viewports[0].find_world_3d()
	var space: PhysicsDirectSpaceState3D = world.direct_space_state
	var cam_at := Vector3.INF
	var where := ""
	for opt in [["left", side * dist + Vector3.UP * 1.6], ["right", -side * dist + Vector3.UP * 1.6],
			["45 deg above", side * dist * 0.7071 + Vector3.UP * (dist * 0.7071 + 0.5)]]:
		var c: Vector3 = mid + opt[1]
		cam_at = c
		where = String(opt[0])
		var under := c.y < Landscape.ground(c.x, c.z) + 0.3
		var rq := PhysicsRayQueryParameters3D.create(c, look, 0xFFFFFFFF, ex)
		# adoption leftover (C0's snag picture a sat INSIDE the van): a camera spot inside a body is blocked too (a ray
		# that starts inside a shape reports nothing unless asked). Plant shot_inside_old: the old ray.
		rq.hit_from_inside = not Plant.on("shot_inside_old")
		var h := space.intersect_ray(rq)
		if h.is_empty() and not under:
			break
	if nodraw:
		_picture = true
		RenderingServer.render_loop_enabled = true
	var sv := SubViewport.new()
	sv.size = Vector2i(1280, 720)
	sv.world_3d = world
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cam := Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.fov = 60.0
	sv.add_child(cam)
	if caption != "":
		var lb := Label.new()
		lb.text = caption
		lb.position = Vector2(14, 10)
		lb.add_theme_font_size_override("font_size", 22)
		lb.add_theme_color_override("font_color", Color.WHITE)
		lb.add_theme_color_override("font_outline_color", Color.BLACK)
		lb.add_theme_constant_override("outline_size", 6)
		sv.add_child(lb)
	add_child(sv)
	cam.global_transform = Transform3D(Basis.looking_at(look - cam_at, Vector3.UP), cam_at)
	cam.current = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image()
	sv.queue_free()
	if nodraw:
		_nd_picture_done("shot_side " + tag)
	var path := out if out != "" else ProjectSettings.globalize_path(shots_dir + "/test_%s.png" % tag)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err := img.save_png(path)
	var back := Image.load_from_file(path)
	if err != OK or back == null or back.get_width() != 1280 or back.get_height() != 720:
		return "no picture: %s not written or not decodable (err %d)" % [path, err]
	# adoption leftover: a receipt of what the camera sits inside (nothing, in a good picture)
	var pq := PhysicsPointQueryParameters3D.new()
	pq.position = cam_at
	pq.collision_mask = 0xFFFFFFFF
	var inside: Array = []
	for hh in space.intersect_point(pq, 8):
		var co: Object = hh.get("collider")
		inside.append(String((co as Node).name) if co is Node else str(co))
	log_line("shot_side %s: from the %s at %s; camera inside: %s" % [path, where, str(_f3v(cam_at)),
		"nothing" if inside.is_empty() else ", ".join(inside)])
	return path


var call_info := ""              ## the last creature call's walk line
var call_spot := {}              ## {creature, from, spot, mid, dist, in_view: [P1, P2]} (call_ok judges it)


## The ground (or a deck) under a point: a ray down from 30 m above it. INF = nothing.
func _ground_y(at: Vector3) -> float:
	var space: PhysicsDirectSpaceState3D = boot.viewports[0].find_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(Vector3(at.x, at.y + 30.0, at.z), Vector3(at.x, at.y - 60.0, at.z), 1)
	q.exclude = [p1().get_rid(), p2().get_rid()]
	var h := space.intersect_ray(q)
	return (h["position"] as Vector3).y if not h.is_empty() else INF


## Is a body-height point in this camera's view: inside its frustum and a clear line to it.
func _in_view(cam: Camera3D, at: Vector3, space: PhysicsDirectSpaceState3D) -> bool:
	if cam == null:
		return false
	var pt3 := at + Vector3.UP * 1.3
	if not cam.is_position_in_frustum(pt3):
		return false
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, pt3, 1 | 8 | 64, [p1().get_rid(), p2().get_rid()])
	return space.intersect_ray(q).is_empty()


## The call's own check (v8/call): the creature stands on the ground (+-0.3 m), was placed 12-18 m from
## the players' midpoint, out of both views as judged with BOTH cameras.
func call_ok() -> bool:
	if call_spot.is_empty() or not is_instance_valid(call_spot["creature"]):
		return false
	var cr: Creature = call_spot["creature"]
	var gy := _ground_y(cr.global_position)
	return gy != INF and absf(cr.global_position.y - gy) <= 0.3 and float(call_spot["dist"]) >= 12.0 \
		and float(call_spot["dist"]) <= 18.0 and not (call_spot["in_view"] as Array).has(true)


var v8_to := {}                  ## the probe's picked lines: "p1" / "p2" / "naresh" / "van" -> the end point


var _v8_mark_ms := 0
var v8_elsewhere_n := 0          ## "elsewhere in the world" reports so far (LiveControl counts them)


func gh() -> Ghat:
	return get_tree().get_first_node_in_group("ghat") as Ghat


## A required-work receipt for the method (#6's manifest lists them).
func _work(id: String, ok: bool) -> void:
	if mrec != null and mrec.active():
		mrec.work(id, ok)


## P1's half of the window as an image (after the next frame is drawn).
func grab_p1() -> Image:
	if nodraw:
		_picture = true
		RenderingServer.render_loop_enabled = true    # P1c: draw this one frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if nodraw:
		_nd_picture_done("grab_p1")
	var r := (boot.viewports[0].get_parent() as Control).get_global_rect()
	return img.get_region(Rect2i(r))


## #7, the coast watchtower, the short smoke (spec L0: rewritten over the new rules; the old D11 body's crouch,
## peek and story assertions kept): F1 jump to the lay-by; the keeper wakes and walks its round; standing in the
## open in front of it, seen; crouched behind the hut wall (B1) with it facing, not; peeking, seen; up the ramp;
## the pin (the old beach rule until L9 replaces it).
## Idea test 1 (notes/idea_tests/nav_spec.md, REVIEW AMENDMENTS A1-A10): Godot's own navigation at the tower's chimney.
## The bench is scripts/dev/NavBench.gd (test code). Their own list: never in smoke / quick / full.
var _navb: NavBench = null


func _nav() -> NavBench:
	if _navb == null:
		_navb = NavBench.new(self)
	return _navb


## r1c bench (adoption A8, the side-step corner pin): cw_nav's chase + side-step pair only, several rounds in one game,
## every tick at the chimney contact logged (_cw_trace). Not a check: a measuring bench (notes/adopt/build_A_r1c.md).
var _cw_trace := false


func _cw() -> CoastWatch:
	return get_tree().get_first_node_in_group("coast_watch") as CoastWatch


## F1 -> Puzzles -> "The coast watchtower" (the user's way).
func _cw_jump() -> void:
	var dm: DevMenu = boot.dev_menu
	var rows := {}
	for k in DevMenu.PUZZLES.size():
		rows[DevMenu.PUZZLES[k][0]] = k
	dm.run("puzzle", rows["The coast watchtower"])
	for h in boot.huds:
		(h as PlayerHUD).dismiss_note()


## A camera pass at 1x (TESTING_METHOD v7 item 5): P1's eye circles the keeper at 20 m for `secs`, looking at its head
## and along its beams; every drawn frame of P1's view is shrunk to 160 px wide and compared with the two before it.
## A pixel "reverses" when it brightens then darkens (or the other way) by > 0.05 both times: flicker / z-fighting
## does that, smooth motion doesn't. 30 frames from the middle are kept in _shots/cw_clip for looking at.
const CW_FLICKER_MAX := 0.004    ## first value; set from the clean and planted measurements (ledger)
# --- walk `tower` (tools/live/make_tower.py, job 4): the helpers its steps call; the waits on the keeper read its
# round the way a peeking player does (declared in the walk's header) ---------------------------------------------
var _tw := {}                    ## the whole-walk tracker (tw_clean): started lazily, so a resumed walk starts it too
var _tw_box_hide := Vector3.INF  ## where P2 stood when it set its box down (tw_box_up goes back there)


## Never seen (suspicion < 0.3), never a creak, nobody taken, P1 never with a box, since the tracker started.
func tw_clean() -> bool:
	if not _tw.get("on", false):
		_tw = {"on": true, "bad": [], "sus_max": 0.0, "creaks0": _cw().creaks, "p1_box": false}
		_tw_track()
	return (_tw["bad"] as Array).is_empty()


func _tw_track() -> void:
	var cw := _cw()
	while true:
		await get_tree().physics_frame
		var cr := cw.creature
		var bad: Array = _tw["bad"]
		if cr != null and is_instance_valid(cr) and cw.kp_phase != "leave":
			_tw["sus_max"] = maxf(float(_tw["sus_max"]), cr.suspicion)
			if cr.suspicion >= 0.3 and bad.size() < 5:
				bad.append("seen: suspicion %.2f at %.1f s (%s)" % [cr.suspicion, GameClock._ms / 1000.0, cw.kp_phase])
		if cw.creaks > int(_tw["creaks0"]) and bad.size() < 5:
			bad.append("creak at %.1f s" % (GameClock._ms / 1000.0))
			_tw["creaks0"] = cw.creaks
		for pl in [p1(), p2()]:
			if (pl as PlayerRig).taken_grace > 0.0 and bad.size() < 5 and not ("taken P%d" % ((pl as PlayerRig).index + 1)) in bad:
				bad.append("taken P%d" % ((pl as PlayerRig).index + 1))
		if (p1().held is CardboardBox or p1().in_box) and not bool(_tw["p1_box"]):
			_tw["p1_box"] = true
			bad.append("P1 with a box")
		if bad.size() > 0 and not _tw.has("logged"):
			_tw["logged"] = true
			log_line("tw tracker: %s" % [bad])


func tw_box_up(pl: PlayerRig) -> void:
	var cw := _cw()
	var best: CardboardBox = null
	for bx in cw.boxes:
		if best == null or bx.global_position.distance_to(pl.global_position) < best.global_position.distance_to(pl.global_position):
			best = bx
	if best == null or pl.held != null:
		return
	# job 4 walk run 6: the stand point was on the box's far side from the tower, but tw_box_down throws it AWAY from
	# the tower, so P2 walked straight into the box and stuck: stand on P2's own side of it, as a person would
	var to := pl.global_position - best.global_position
	to.y = 0.0
	# job 4 walk run 7: walk_to presses W, which is P1's keyboard: P2 (the pad) never moved and P1 walked into the
	# wall. P2 walks with the pad's stick (pad_walk_to), as every P2 walk does
	await _tw_walk(pl, best.global_position + to.normalized() * 1.1, "to the box", 0.5, 15.0)
	# job 4 recording take 1: the set-down box landed on its side and "origin + 0.5 m up" aimed past it (no pick-up):
	# aim at the box's middle (as tw_stack_top), and press again if the first press missed, as a player would
	for _try in 2:
		await look_at_point(pl, best.global_transform * Vector3(0.0, CardboardBox.SIZE.y * 0.5, 0.0))
		await pad_tap(JOY_BUTTON_X)
		await physics_frames(3)
		if pl.held != null:
			break
		log_line("tw_box_up: the press missed the box, again")
	if _tw_box_hide != Vector3.INF:
		# Neon Job 3: let the heavy box lift into hold_point and turn smoothly by real right-stick input toward
		# _tw_box_hide BEFORE _tw_walk; _pad_walk_to_raw snaps yaw 180 deg in 1 tick, putting hold_point 2.4 m from
		# the box on the ground and triggering Carryable's snag drop (seen in tower_20261204_232258_5284 step 9).
		if pl.held != null:
			await wait(0.35)
			var back_d := _tw_box_hide - pl.global_position
			back_d.y = 0.0
			if back_d.length() > 0.2:
				var want_yaw := atan2(-back_d.x, -back_d.z)
				for _tk in 120:
					if absf(look_turn_step(pl, want_yaw, 0.0)) < 0.12:
						break
					await get_tree().physics_frame
				look_input_release(pl)
				await physics_frames(2)
		await _tw_walk(pl, _tw_box_hide, "back to the cover", 0.5, 15.0)


## A tw_* helper's walk with that player's own controls: P1 the keyboard (W), P2 the pad's stick.
func _tw_walk(pl: PlayerRig, at: Vector3, what: String, arrive: float, max_s: float) -> bool:
	if pl.index == 1:
		return await pad_walk_to(pl, at, arrive, max_s)
	return await walk_to(pl, at, what, arrive, max_s)


## The shell nearest the chimney (B3), and where to stand to pick it up (on its far side from the tower).
func _tw_shell() -> Carryable:
	var cw := _cw()
	var h: Vector3 = cw.spots["B3"]["hide"]
	var best: Carryable = null
	for s in cw.shells:
		if is_instance_valid(s) and (best == null or (s as Node3D).global_position.distance_to(h) < best.global_position.distance_to(h)):
			best = s
	return best


func tw_shell_at() -> Vector3:
	var s := _tw_shell()
	return s.global_position if s != null else Vector3.INF


func tw_shell_stand() -> Vector3:
	var s := _tw_shell()
	if s == null:
		return Vector3.INF
	var cw := _cw()
	var to := s.global_position - cw.tower_xf.origin
	to.y = 0.0
	var at := s.global_position + to.normalized() * 0.8
	at.y = Landscape.ground(at.x, at.z)
	return at


## ~8 m on from the chimney towards the gulls (job 3: from B3 a throw falls short; a 9 m throw lands among them).
func tw_throw_stand() -> Vector3:
	var cw := _cw()
	var h: Vector3 = cw.spots["B3"]["hide"]
	var g := cw.gull_mid()
	var d := g - h
	d.y = 0.0
	var at := h + d.normalized() * minf(8.0, d.length() - 6.5)
	at.y = Landscape.ground(at.x, at.z)
	return at


## The nails (List 6, 15): quiet drivers park on the verge and get out, a reckless one gets a flat and stands
## beyond, the rest turn round; the lane stays free for the van; the parked ones go home again.
## A scenario is a function here (t_name) or a file of its own: scripts/dev/tests/<name>.gd with run(pt).
func _knows(s: String) -> bool:
	return has_method("t_" + s) or ResourceLoader.exists("res://scripts/dev/tests/%s.gd" % s)


func _l6_only(names: Array) -> Array:
	(get_tree().get_first_node_in_group("mood") as Mood).set_now(1.0)
	var tr: Traffic = boot.builder.traffic
	tr.flow = false
	c_away()
	await wait(1.0)                  # the mood switches the cars on first
	for e in tr.entries:
		(e["car"] as TrafficCar).set_active(false)
	var out := []
	for n: String in names:
		var c := boot.world.get_node(n) as TrafficCar
		c.set_active(true)
		out.append(c)
	return out


func _l6_all_back() -> void:
	_ts_set(1.0)
	for e in boot.builder.traffic.entries:
		(e["car"] as TrafficCar).set_active(true)
	boot.builder.traffic.flow = true
	c_away()


## Traffic gym: the one truck (the user, 2026-12-23). It stands in its track,
## swings out ahead of a van coming up behind, brake-checks it, tears off and
## leaves by the next track, where it stays: never a jump, never gone. A
## careful driver (real W and S keys) never runs into it.
func t_lorry() -> void:
	var lo := boot.world.get_node_or_null("GymLorry") as Lorry
	if lo == null:
		check(false, "the truck is there")
		return
	var road: Route = boot.builder.network.road("gym_lorry")
	var off := func() -> float:
		return Vector2(lo.global_position.x, lo.global_position.z).distance_to(Vector2(road.point(int(lo.progress)).x, road.point(int(lo.progress)).z))
	check(lo.phase == Lorry.Phase.PARKED and float(off.call()) - lo.body_half > Landscape.ROAD_HALF + 3.0, "the truck waits in its track, clear of the road (%.0f m off)" % off.call())
	var start := int(lo.progress) - 110          # the van 220 m behind it
	var f := road.forward(start)
	var c := camper()
	var p := p1()
	c.linear_velocity = Vector3.ZERO
	c.angular_velocity = Vector3.ZERO
	c.global_transform = Transform3D(Basis.looking_at(Vector3(f.x, 0, f.z), Vector3.UP),
		road.point(start) - road.right(start) * TrafficCar.LANE_OFFSET + Vector3.UP * 0.8)
	c.snap_visuals()
	c.parking_brake = true
	await wait(0.6)
	await place_player(p, c.global_position + Vector3(-3, 0, 0), 0.0)
	p.enter_seat(c, c.seat_nodes["driver"], "driver")
	await wait(0.3)
	if not c.engine_on:
		await tap(KEY_Q)
	await wait(0.5)
	var out_gap := -1.0
	var min_gap := 999.0
	var jump := 0.0
	var slow := 99.0
	var fast := 0.0
	var shots := {}
	var w_down := false
	var s_down := false
	var passed := false
	var was := lo.global_position
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000:
		await physics_frames(1)
		jump = maxf(jump, was.distance_to(lo.global_position))
		was = lo.global_position
		var gap := lo._van_gap()
		if out_gap < 0.0 and lo.phase != Lorry.Phase.PARKED:
			out_gap = gap
		var on_road := float(off.call()) < 6.5
		var ahead := gap > 0.0 and lo.phase != Lorry.Phase.PARKED and lo.phase != Lorry.Phase.DONE and (on_road or lo.phase == Lorry.Phase.PULL_OUT)
		var vs := c.linear_velocity.length()
		var closing := maxf(0.0, vs - (lo.speed if on_road else 0.0))
		var want_s := ahead and closing > 0.3 and gap - 10.0 < closing * closing / 8.0 + 2.0
		var want_w := (not ahead or gap > 16.0) and not want_s
		if want_w != w_down:
			key(KEY_W, want_w)
			w_down = want_w
		if want_s != s_down:
			key(KEY_S, want_s)
			s_down = want_s
		if on_road and gap > 0.0:
			min_gap = minf(min_gap, gap)
		if lo.phase == Lorry.Phase.BRAKE:
			slow = minf(slow, lo.speed)
		if lo.phase == Lorry.Phase.TEAR_OFF:
			fast = maxf(fast, lo.speed)
		for ph in [Lorry.Phase.BRAKE, Lorry.Phase.TEAR_OFF]:
			if lo.phase == ph and lo._t > 1.2 and not shots.has(ph):
				shots[ph] = true
				await shot("lorry_%s" % String(Lorry.Phase.keys()[ph]).to_lower())
				was = lo.global_position
		if lo.phase == Lorry.Phase.DONE and int(road.nearest(c.global_position.x, c.global_position.z)["index"]) > lo.last + 4:
			passed = true
			break
	key(KEY_W, false)
	key(KEY_S, false)
	log_line("truck: pulled out with the van %.0f m short; braked to %.1f m/s, tore off at %.1f; held up %.1f s; closest %.1f m; biggest step %.2f m; ends %.0f m off the road; %.1f s in all" % [
		out_gap, slow, fast, lo.held_up_s, min_gap, jump, off.call(), (Time.get_ticks_msec() - t0) / 1000.0])
	check(out_gap >= Lorry.TRIGGER.x - 5.0 and out_gap <= Lorry.TRIGGER.y + 5.0, "it pulls out just ahead of the van coming up behind")
	check(slow < 2.5, "it stamps on the brakes in front of the van")
	check(fast > 15.0, "then it tears off")
	check(lo.held_up_s > 2.0 and lo.held_up_s < 20.0, "it holds the van up briefly (%.0f s)" % lo.held_up_s)
	check(min_gap > 6.0, "a careful van never runs into it (closest %.1f m, middle to middle)" % min_gap)
	check(jump < 1.0, "it drives all the way, never jumps")
	check(lo.phase == Lorry.Phase.DONE and lo.visible and float(off.call()) > 25.0 and passed, "it leaves by the next track and stands there; the van gets past")
	await tap(KEY_SPACE)
	await wait(1.5)
	p.force_exit = true
	await physics_frames(3)


## Walk a player to `target` for real: turn to face it and hold W, one physics
## tick at a time. Returns false (and logs where) if they get stuck.
func walk_to(p: PlayerRig, target: Vector3, what: String, arrive := 0.5, max_s := 25.0) -> bool:
	var _mo := mrec.open("walk_to", max_s + 2.0 + 5.0) if mrec != null else ""
	var ok: bool = await _walk_to_raw(p, target, what, arrive, max_s)
	if mrec != null: mrec.close(_mo)
	return ok


func _walk_to_raw(p: PlayerRig, target: Vector3, what: String, arrive := 0.5, max_s := 25.0) -> bool:
	var gk := goal_set("p%d" % (p.index + 1), target, arrive, what)
	var t := 0.0
	var mark := p.global_position
	var mark_t := 0.0
	key(KEY_W, true)
	var gen := walk_gen              # v8: a walk's first FAIL stops the helper
	while t < max_s and gen == walk_gen:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		var d := target - p.global_position
		d.y = 0.0
		if d.length() < arrive:
			key(KEY_W, false)
			goal_clear(gk)
			return true
		p.yaw = atan2(-d.x, -d.z)
		p.rotation.y = p.yaw
		if not Input.is_physical_key_pressed(KEY_W):
			key(KEY_W, true)
		if t - mark_t > 1.5:
			if p.global_position.distance_to(mark) < 0.3:
				break
			mark = p.global_position
			mark_t = t
	key(KEY_W, false)
	goal_clear(gk)
	var house := boot.world.get_node_or_null("P2Home") as Node3D
	var local := house.to_local(p.global_position) if house else p.global_position
	log_line("WALK STUCK going to %s: at %s (house local %s), %.1f m short" % [what, p.global_position, local,
		Vector2(target.x - p.global_position.x, target.z - p.global_position.z).length()])
	for i in p.get_slide_collision_count():
		var hit := p.get_slide_collision(i)
		log_line("  against %s at %s, normal %s" % [(hit.get_collider() as Node).get_path(), house.to_local(hit.get_position()) if house else hit.get_position(), hit.get_normal().snapped(Vector3.ONE * 0.01)])
	log_line("  speed %s, seat %s, bench %s, knocked %.1f, phone %s, map %s, W down %s" % [p.velocity.snapped(Vector3.ONE * 0.01), p.seat, p.bench, p.knocked_t, p.phone_open, p.map_open, Input.is_physical_key_pressed(KEY_W)])
	await shot("walk_stuck_" + what.replace(" ", "_"))
	return false


## ---- adoption A3 / A5: the ROUTED walk (opt-in; nothing else changes) -----------------------------------------
## The same steering as walk_to / pad_walk_to (the yaw set at the aim point, W or the left stick held: real inputs),
## only the AIM changes: the next point of a path on the player's map round the coast tower (CoastWatch.nav_patch(),
## profile "player", radius 0.45; parsed once per tower lifetime, this profile baked on the first routed walk).
## - A5: a path ending <= arrive + 0.5 m from the goal: the last bit is walked straight to the true goal (logged);
##   further: refused before ANY input, verdict NO PATH (timed from before the query).
## - A3: every physics tick, each slide collision that is not walkable support (the mover's own floor-angle rule) is
##   a contact: a static piece / the ground's wall faces -> "contact"; a loose item (Carryable layer) -> "loose".
##   A leg that arrives with any "contact" is "ARRIVED WITH CONTACT" (a FAIL for a routed leg); a side picture is taken
##   at the first contact. No side-steps on a routed leg: a stall (< 0.3 m in 1.5 s while walking; F2: not while turning
##   in place) is STUCK. F2: turned by look input only (look_turn_step), walking on only within WALK_CONE of the aim.
## - F1 (notes/adopt/build_F1.md): the observation runs in its own per-physics-tick callback (_nav_obs_tick), never
##   suspended by a picture (pictures render in the background: shot_side_bg); it logs ticks observed vs elapsed (a
##   leg with an unwatched tick is "ARRIVED UNWATCHED"). The player's HELD item and WORN box are observed too: a shape
##   query of the item's own shapes each tick (margin 3 cm; the holder(s) and the item excluded; support faces left out
##   by the same floor-angle rule): a static piece -> "contact", the partner -> "partner", a loose item -> "loose";
##   any of them on the held / worn body = "ARRIVED WITH HELD CONTACT". The held item farther than HOLD_OBSTRUCT_M
##   from its hold point for HOLD_OBSTRUCT_TICKS ticks = "ARRIVED HELD OBSTRUCTED"; the item gone from the hands (or
##   the box off) mid-leg = "ITEM LOST" (the leg stops that tick). A player's loose contact = "ARRIVED WITH LOOSE
##   CONTACT". Every re-contact after a tick apart is a NEW episode (src, body, shape, first point / normal, ticks).
##   Only exact "ARRIVED" passes a live step (LiveControl).
## Plants: nav_tight (the player profile radius 0.30, less than the body: the path grazes), nav_lastbit_any (the
## last bit walked straight at any distance), nav_lastbit_off (never: the path's end is the end).
const NAV_WP_R := 0.3
var nav_legs: Array = []          ## every routed leg's result (tests read them)


func nav_player_radius() -> float:
	return 0.30 if Plant.on("nav_tight") else NavPatch.PLAYER_R


## The tower's patch with the player's profile READY (waits for the map to sync; 3 s game deadline). null on failure.
func nav_player_patch() -> NavPatch:
	return await nav_profile_patch("player", nav_player_radius())


## Any profile of the tower's patch, READY (baked once per tower lifetime on its own map; 3 s game deadline).
func nav_profile_patch(prof: String, radius: float) -> NavPatch:
	var cw := _cw()
	if cw == null:
		return null
	var np := cw.nav_patch()
	np.profile(prof, radius)
	var w0 := GameClock._ms
	while not np.ready(prof) and GameClock._ms - w0 < 3000:
		await get_tree().physics_frame
	return np if np.ready(prof) else null


## C1 (notes/adopt/build_C1.md; spec §6 C2 step 2; F2's finding: the carried box brushed the barrel on a routed carry
## that only kept the BODY clear): the "carry" profile for a player holding a box out in front. Radius = the player's
## PLAYER_R + the box's reach in front of the body, measured from the game's own hold_point: the hold point's forward
## offset (the head's pitch taken out) + the head's own offset from the body's middle + the box's half depth - the
## body's radius. Measured on the first carry leg (the profile is baked once per tower lifetime); logged.
var nav_carry_r := -1.0
var nav_carry_txt := ""


func nav_carry_radius(p: PlayerRig) -> float:
	if nav_carry_r > 0.0:
		return nav_carry_r
	var it := p.held as Carryable
	if it == null or p.head == null:
		return -1.0
	var xf := p.head.global_transform
	var fwd := -xf.basis.z
	var right := xf.basis.x
	var v := p.hold_point(it) - xf.origin
	var rr := v.dot(right)
	var w := v - right * rr               # = fwd * F + DOWN * sag: only fwd has a flat part
	var fh := Vector2(fwd.x, fwd.z).length()
	var f := Vector2(w.x, w.z).length() / maxf(fh, 0.2)
	var flat := Vector2(fwd.x, fwd.z).normalized()
	var head_off := Vector2(xf.origin.x - p.global_position.x, xf.origin.z - p.global_position.z).dot(flat)
	var half_d := CardboardBox.SIZE.z * 0.5 if it is CardboardBox else 0.3
	var body_r := p._capsule.radius if p._capsule != null else 0.34
	var reach := f + head_off + half_d - body_r
	nav_carry_r = NavPatch.PLAYER_R + reach
	nav_carry_txt = "carry radius %.2f = player %.2f + reach %.2f (hold point %.2f ahead, %.2f right; head %.2f ahead; box half depth %.2f; body %.2f)" % [
		nav_carry_r, NavPatch.PLAYER_R, reach, f, rr, head_off, half_d, body_r]
	log_line("NAV %s" % nav_carry_txt)
	return nav_carry_r


## `prof` (C1): "player" (the body) or "carry" (the box held out in front: nav_carry_radius). Plant carry_profile_off:
## a carry leg routes on the player's profile (the old carry).
func nav_walk_to(p: PlayerRig, target: Vector3, what: String, arrive := 0.5, max_s := 25.0, pad := false, prof := "player") -> Dictionary:
	var t_us := Time.get_ticks_usec()
	var g_q := GameClock._ms
	var r := {"what": what, "who": p.index + 1, "goal": target, "start": p.global_position, "arrive": arrive, "pad": pad,
		"contacts": [], "loose": [], "last_bit": 0.0, "inputs": 0, "verdict": "NO PATH", "profile": prof}
	if pad and p.index == 1:
		await p2_pad()                    # the stick moves only a PAD player (InputDevice.move); as every pad walk
		r["start"] = p.global_position
	var np: NavPatch = null
	if prof == "carry" and not Plant.on("carry_profile_off"):
		var cr := nav_carry_radius(p)
		if cr <= 0.0:
			r["verdict"] = "NO ITEM"
			log_line("NAV WALK %s: NO ITEM (a carry leg with nothing held); refused, no input sent" % what)
			nav_legs.append(r)
			return r
		r["radius"] = cr
		np = await nav_profile_patch("carry", cr)
	else:
		if prof == "carry":
			log_line("NAV WALK %s: (planted carry_profile_off) the carry leg routed on the player's profile" % what)
		prof = "player"
		r["profile"] = prof
		r["radius"] = nav_player_radius()
		np = await nav_player_patch()
	if np == null:
		r["verdict"] = "NO MAP"
		log_line("NAV WALK %s: NO MAP (the %s profile never got ready)" % [what, prof])
		nav_legs.append(r)
		return r
	g_q = GameClock._ms
	t_us = Time.get_ticks_usec()
	var pth := np.path(prof, p.global_position, target)
	var end_gap := Vector2(pth[pth.size() - 1].x - target.x, pth[pth.size() - 1].z - target.z).length() if pth.size() > 0 else INF
	r["path"] = Array(pth)
	r["path_end_gap"] = end_gap
	var lim := arrive + 0.5
	if Plant.on("nav_lastbit_any"):
		lim = INF
	if pth.size() < 2 and end_gap > arrive or end_gap > lim:
		r["refuse_ms"] = (Time.get_ticks_usec() - t_us) / 1000.0
		r["refuse_game_ms"] = GameClock._ms - g_q
		r["moved"] = 0.0
		log_line("NAV WALK %s: NO PATH: the path ends %.2f m short (%d points); refused in %.2f ms, no input sent" % [what,
			end_gap, pth.size(), float(r["refuse_ms"])])
		nav_legs.append(r)
		return r
	if end_gap > 0.05 and not Plant.on("nav_lastbit_off"):
		pth.append(target)
		r["last_bit"] = end_gap
		log_line("NAV WALK %s: last_bit %.2f (the path's end is off the map's margin; walked straight)" % [what, end_gap])
	var gk := goal_set("p%d" % (p.index + 1), target, arrive, "routed " + what)
	var gen := walk_gen
	var t := 0.0
	var mark := p.global_position
	var mark_t := 0.0
	var i := 1
	# F1: the observer's state; _nav_obs_tick reads and writes it every physics tick (this loop only steers)
	var f0 := Engine.get_physics_frames()
	var o := {"p": p, "what": what, "f0": f0, "last": f0, "observed": 0, "open": {}, "eps": [], "support": {},
		"floor_ang": p.floor_max_angle + 0.01, "held0": p.held, "box0": p.box, "lost_tick": -1, "lost_txt": "",
		"gap_max": 0.0, "gap_run": 0, "obstructed_tick": -1, "hold": false, "shot_req": {}, "shot_started": false, "r": r}
	o["tw"] = _turn_watch(p)              # F2: every facing change explained by a look input
	var s0 := int(_look_state(p)["sends"])
	var obs := func() -> void: _nav_obs_tick(o)
	get_tree().physics_frame.connect(obs)
	var held0 := p.held
	r["verdict"] = "TIMEOUT"
	if pad:
		pad_axis(JOY_AXIS_LEFT_Y, -1.0)
	else:
		key(KEY_W, true)
	r["inputs"] = 1
	while t < max_s and gen == walk_gen:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if int(o["lost_tick"]) >= 0:
			r["verdict"] = "ITEM LOST"
			break
		# plant observe_skip_on_shot (the old pause): the first contact's picture awaited HERE, the observer held meanwhile
		if Plant.on("observe_skip_on_shot") and not (o["shot_req"] as Dictionary).is_empty() and not bool(o["shot_started"]):
			o["shot_started"] = true
			o["hold"] = true
			var sr: Dictionary = o["shot_req"]
			r["shot"] = await shot_side(String(sr["tag"]), sr["pos"], sr["point"], sr["heading"], "", String(sr["caption"]))
			o["hold"] = false
		var pos := p.global_position
		var d := target - pos
		d.y = 0.0
		if d.length() < arrive:
			r["verdict"] = "ARRIVED"
			break
		while i < pth.size() - 1 and Vector2(pth[i].x - pos.x, pth[i].z - pos.z).length() < NAV_WP_R:
			i += 1
		if i == pth.size() - 1 and Vector2(pth[i].x - pos.x, pth[i].z - pos.z).length() < 0.12:
			r["verdict"] = "SHORT"      # at the path's end, the goal not reached (the last bit not walked)
			break
		var aim := pth[i] - pos
		aim.y = 0.0
		# F2: turned by the player's own look input (mouse / right stick, <= LOOK_TURN_MAX a tick); walking on only
		# while the aim is within WALK_CONE of the view (a sharp turn is made standing, as a person would)
		var err := 0.0
		if aim.length() > 0.01:
			err = look_turn_step(p, atan2(-aim.x, -aim.z))
		var go := absf(err) < WALK_CONE
		if pad:
			pad_axis(JOY_AXIS_LEFT_Y, -1.0 if go else 0.0)
		elif go != Input.is_physical_key_pressed(KEY_W):
			key(KEY_W, go)
			r["inputs"] = int(r["inputs"]) + 1
		if not go:
			# F2: turning in place (a sharp turn made standing) is not a stall: the stall clock starts again when the
			# player walks on (the leg's own max_s still bounds it)
			mark = pos
			mark_t = t
		elif t - mark_t > 1.5:
			if pos.distance_to(mark) < 0.3:
				r["verdict"] = "STUCK"
				break
			mark = pos
			mark_t = t
	# the tick the loop stopped in: observed once if its callback has not run yet (the signal's order), then off
	if int(o["last"]) != Engine.get_physics_frames():
		_nav_obs_tick(o)
	get_tree().physics_frame.disconnect(obs)
	var elapsed := Engine.get_physics_frames() - f0
	if pad:
		pad_axis(JOY_AXIS_LEFT_Y, 0.0)
	else:
		key(KEY_W, false)
	# F2: the stick let go; the turn watch goes on 3 more ticks (a last look move landing is still checked)
	look_input_release(p)
	var tw: Dictionary = o["tw"]
	for _k in 3:
		await get_tree().physics_frame
		_turn_obs(tw)
	tw["sends"] = int(_look_state(p)["sends"]) - s0
	r["turn"] = _turn_summary(tw)
	goal_clear(gk)
	# a background picture (it never held the observation): its file, 3 game s at most
	var w_s := GameClock._ms
	while bool(o["shot_started"]) and not r.has("shot") and GameClock._ms - w_s < 3000:
		await get_tree().physics_frame
	var held_c: Array = []
	for e in o["eps"]:
		if String(e["src"]) != "player":
			held_c.append(e)
		elif e["kind"] == "loose":
			(r["loose"] as Array).append(e)
		else:
			(r["contacts"] as Array).append(e)
	r["held_contacts"] = held_c
	r["episodes"] = (o["eps"] as Array).size()
	r["ticks_observed"] = int(o["observed"])
	r["ticks_elapsed"] = elapsed
	r["hold_gap_max"] = float(o["gap_max"])
	r["support"] = o["support"]                # held / worn support ticks per body (left out by the floor-angle rule)
	r["obstructed"] = int(o["obstructed_tick"]) >= 0
	r["item_lost"] = int(o["lost_tick"]) >= 0 or (held0 != null and p.held != held0)
	if r["verdict"] == "ARRIVED":
		if not held_c.is_empty():
			r["verdict"] = "ARRIVED WITH HELD CONTACT"
		elif bool(r["obstructed"]):
			r["verdict"] = "ARRIVED HELD OBSTRUCTED"
		elif not (r["contacts"] as Array).is_empty():
			r["verdict"] = "ARRIVED WITH CONTACT"
		elif not (r["loose"] as Array).is_empty():
			r["verdict"] = "ARRIVED WITH LOOSE CONTACT"
		elif int(r["ticks_observed"]) != elapsed:
			r["verdict"] = "ARRIVED UNWATCHED"
		elif not bool(r["turn"]["ok"]):
			r["verdict"] = "ARRIVED TURNED BY CODE"
	r["time_s"] = t
	r["end"] = p.global_position
	r["end_gap"] = Vector2(target.x - p.global_position.x, target.z - p.global_position.z).length()
	var ctxt: Array[String] = []
	for e in r["contacts"]:
		ctxt.append("%s x%d at (%.2f, %.2f), %.2f-%.2f s" % [e["body"], int(e["ticks"]), (e["point"] as Vector3).x, (e["point"] as Vector3).z,
			(float(e["ms0"]) - g_q) / 1000.0, (float(e["ms1"]) - g_q) / 1000.0])
	var ltxt: Array[String] = []
	for e in r["loose"]:
		ltxt.append("%s x%d" % [e["body"], int(e["ticks"])])
	var htxt: Array[String] = []
	for e in held_c:
		htxt.append("%s %s %s x%d ticks %d-%d" % [e["src"], e["kind"], e["body"], int(e["ticks"]), int(e["tick0"]), int(e["tick1"])])
	log_line("NAV WALK %s: %s in %.2f s, end %.2f m from the goal, path %d points, last_bit %.2f; contacts [%s]; loose [%s]; held item lost %s; profile %s r %.2f" % [
		what, r["verdict"], t, float(r["end_gap"]), pth.size(), float(r["last_bit"]), "; ".join(ctxt), "; ".join(ltxt), r["item_lost"],
		prof, float(r["radius"])])
	log_line("NAV WALK %s: held / worn [%s]; episodes %d; hold gap max %.2f m (far and not closing: %d ticks at most), obstructed %s; support %s; ticks observed %d / elapsed %d%s" % [
		what, "; ".join(htxt), int(r["episodes"]), float(r["hold_gap_max"]), int(o.get("gap_run_max", 0)), r["obstructed"], str(o["support"]), int(r["ticks_observed"]),
		elapsed, "" if int(r["ticks_observed"]) == elapsed else " (UNWATCHED TICKS)"])
	log_line("NAV WALK %s: turned by input: %s" % [what, str(r["turn"])])
	nav_legs.append(r)
	return r


## F1: a held item farther than this from its hold point for HOLD_OBSTRUCT_TICKS ticks in a row is obstructed (a clean
## carry lags ~0.3 m at walking pace: Carryable's 14 /s pull, 0.33 m measured on the brush leg; a quick turn swings it
## further for a few ticks; the game lets go at 2.4 m)
const HOLD_OBSTRUCT_M := 0.9
const HOLD_OBSTRUCT_TICKS := 15


static func _nav_loose(col: Object) -> bool:
	return (col is CollisionObject3D and ((col as CollisionObject3D).collision_layer & Carryable.LAYER) != 0) or col is RigidBody3D


## F1: one physics tick of a routed leg's observation (connected to physics_frame: it runs while the leg's loop waits
## for anything, a picture included). Plant observe_skip_on_shot holds it while the loop awaits its picture.
func _nav_obs_tick(o: Dictionary) -> void:
	var f := Engine.get_physics_frames()
	if int(o["last"]) == f or bool(o["hold"]):
		return
	o["last"] = f
	o["observed"] = int(o["observed"]) + 1
	var p: PlayerRig = o["p"]
	if not is_instance_valid(p):
		return
	if o.has("tw"):
		_turn_obs(o["tw"])               # F2: the facing changed only by a look input
	var tick := f - int(o["f0"])
	var pos := p.global_position
	var seen := {}
	var own: Array = []
	for it in [o["held0"], o["box0"]]:
		if it != null and is_instance_valid(it):
			own.append(it)
	# the player's own slide collisions (its last move)
	for k in p.get_slide_collision_count():
		var c := p.get_slide_collision(k)
		var n := c.get_normal()
		if n.angle_to(p.up_direction) <= float(o["floor_ang"]):
			continue          # walkable support (the mover's own floor rule)
		var col := c.get_collider()
		if col == null or col in own:
			continue
		_nav_ep(o, seen, "player", col, c.get_collider_shape_index(), "loose" if _nav_loose(col) else "contact", c.get_position(), n, pos, tick)
	# F1: the held item and the worn box, their own shapes (plant box_contact_ignored: not looked at)
	if not Plant.on("box_contact_ignored"):
		if p.held != null and p.held == o["held0"]:
			_nav_item_contacts(o, seen, p.held, "held", pos, tick)
		if p.box != null and p.box == o["box0"]:
			_nav_item_contacts(o, seen, p.box, "worn", pos, tick)
	# an episode not touched this tick is closed: touching it again starts a new one
	var open: Dictionary = o["open"]
	for key in open.keys():
		if not seen.has(key):
			open.erase(key)
	# the held item: its lag behind the hold point, and losing it
	var h0 = o["held0"]
	if h0 != null:
		if p.held != h0 or not is_instance_valid(h0):
			if int(o["lost_tick"]) < 0:
				o["lost_tick"] = tick
				o["lost_txt"] = "the held item out of P%d's hands at tick %d" % [p.index + 1, tick]
				log_line("NAV WALK %s: ITEM LOST: %s" % [o["what"], o["lost_txt"]])
		else:
			var gap := (p.hold_point(h0) - (h0 as Node3D).global_position).length()
			o["gap_max"] = maxf(float(o["gap_max"]), gap)
			# obstructed = far AND not closing in (>= 1 cm a tick): a box swinging round after a quick turn closes in
			# fast (the clean s2 carry: 2.14 m after the test's instant ~180 deg turn, never touching anything)
			var closing := gap < float(o.get("gap_prev", INF)) - 0.01
			o["gap_prev"] = gap
			o["gap_run"] = int(o["gap_run"]) + 1 if gap > HOLD_OBSTRUCT_M and not closing else 0
			o["gap_run_max"] = maxi(int(o.get("gap_run_max", 0)), int(o["gap_run"]))
			# plant box_obstruct_ignored (F2): the rule never fires
			if int(o["gap_run"]) >= HOLD_OBSTRUCT_TICKS and int(o["obstructed_tick"]) < 0 and not Plant.on("box_obstruct_ignored"):
				o["obstructed_tick"] = tick
				log_line("NAV WALK %s: HELD OBSTRUCTED: %.2f m from its hold point, not closing in, for %d ticks (tick %d)" % [o["what"], gap,
					HOLD_OBSTRUCT_TICKS, tick])
	var b0 = o["box0"]
	if b0 != null and p.box != b0 and int(o["lost_tick"]) < 0:
		o["lost_tick"] = tick
		o["lost_txt"] = "the worn box off P%d at tick %d" % [p.index + 1, tick]
		log_line("NAV WALK %s: ITEM LOST: %s" % [o["what"], o["lost_txt"]])


## F1: every body touching a held / worn item this tick (a shape query per collision shape, margin 3 cm, the holders
## and the item excluded); each body's own rest contact (the other hits excluded) gives its point and normal; a face
## the mover could stand on is support (counted, never a contact).
func _nav_item_contacts(o: Dictionary, seen: Dictionary, it: Carryable, src: String, pos: Vector3, tick: int) -> void:
	var p: PlayerRig = o["p"]
	var space := it.get_world_3d().direct_space_state
	var ex: Array[RID] = [it.get_rid(), p.get_rid()]
	for h in it.holders:
		if is_instance_valid(h) and (h as CollisionObject3D).get_rid() != p.get_rid():
			ex.append((h as CollisionObject3D).get_rid())
	var sup: Dictionary = o["support"]
	for oid in it.get_shape_owners():
		for si in it.shape_owner_get_shape_count(oid):
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = it.shape_owner_get_shape(oid, si)
			q.transform = it.global_transform * it.shape_owner_get_transform(oid)
			q.margin = 0.03
			q.collision_mask = 0xFFFFFFFF
			q.exclude = ex
			var hits := space.intersect_shape(q, 16)
			for h in hits:
				var body: Object = h.get("collider")
				if body == null:
					continue
				var only: Array[RID] = ex.duplicate()
				for h2 in hits:
					if h2.get("rid") != h.get("rid"):
						only.append(h2.get("rid"))
				q.exclude = only
				var ri := space.get_rest_info(q)
				q.exclude = ex
				var nrm: Vector3 = ri.get("normal", Vector3.ZERO)
				var at: Vector3 = ri.get("point", (it as Node3D).global_position)
				var nm := String((body as Node).name) if body is Node else str(body)
				var support := nrm != Vector3.ZERO and nrm.angle_to(Vector3.UP) <= float(o["floor_ang"])
				if nrm == Vector3.ZERO and nm == "Terrain":
					support = true
				if support:
					var sk := "%s %s" % [src, nm]
					sup[sk] = int(sup.get(sk, 0)) + 1
					continue
				var kind := "partner" if body is PlayerRig else ("loose" if _nav_loose(body) else "contact")
				_nav_ep(o, seen, src, body, int(h.get("shape", -1)), kind, at, nrm, pos, tick)


## F1: one contact this tick: the open episode of (src, body, shape) goes on, or a NEW episode starts (a re-contact).
## The first contact that is not the player's own loose touch asks for the leg's picture (rendered in the background).
func _nav_ep(o: Dictionary, seen: Dictionary, src: String, col: Object, shape: int, kind: String, at: Vector3, n: Vector3,
		pos: Vector3, tick: int) -> void:
	var key := "%s:%d:%d" % [src, col.get_instance_id(), shape]
	seen[key] = true
	var open: Dictionary = o["open"]
	if open.has(key):
		var e0: Dictionary = open[key]
		e0["to"] = pos
		e0["tick1"] = tick
		e0["ms1"] = GameClock._ms
		e0["ticks"] = int(e0["ticks"]) + 1
		return
	var nm := String((col as Node).name) if col is Node else str(col)
	var e := {"src": src, "body": nm, "kind": kind, "shape": shape, "point": at, "normal": n, "from": pos, "to": pos,
		"tick0": tick, "tick1": tick, "ms0": GameClock._ms, "ms1": GameClock._ms, "ticks": 1}
	open[key] = e
	(o["eps"] as Array).append(e)
	log_line("NAV WALK %s: %s %s with %s (shape %d) at (%.2f, %.2f, %.2f), normal (%.2f, %.2f, %.2f), tick %d, episode %d" % [
		o["what"], src, kind, nm, shape, at.x, at.y, at.z, n.x, n.y, n.z, tick, (o["eps"] as Array).size()])
	if (src != "player" or kind != "loose") and (o["shot_req"] as Dictionary).is_empty():
		var p: PlayerRig = o["p"]
		var sr := {"tag": "navwalk_contact_" + String(o["what"]).replace(" ", "_"), "pos": pos, "point": at,
			"heading": Vector3(-sin(p.yaw), 0, -cos(p.yaw)), "caption": "routed %s: first %s %s contact with %s" % [o["what"], src, kind, nm]}
		o["shot_req"] = sr
		if not Plant.on("observe_skip_on_shot"):
			o["shot_started"] = true
			shot_side_bg(o["r"], "shot", String(sr["tag"]), pos, at, sr["heading"], String(sr["caption"]))


## F1: a side picture that never suspends the caller's per-tick work: started, not awaited; its file goes into
## out[key] when written. _bg_shots counts the pictures still rendering.
var _bg_shots := 0


func shot_side_bg(out: Dictionary, key: String, tag: String, mover_pos: Vector3, blocker_pos: Vector3, heading := Vector3.FORWARD,
		caption := "") -> void:
	_bg_shots += 1
	var path := await shot_side(tag, mover_pos, blocker_pos, heading, "", caption)
	out[key] = path
	_bg_shots -= 1


## ---- F2 (notes/adopt/build_F2.md): turning by the player's own look input ----------------------------------------
## The routed walk (nav_walk_to), the shell aim and the box pickup (look_at_input) turn a player ONLY through its look
## input: mouse moves for the keyboard player (InputDevice.look: 0.0022 rad a pixel x sensitivity, applied per drawn
## frame), the right stick for a pad player (squared response, 2.9 rad/s x sensitivity at full tilt), at most
## LOOK_TURN_MAX a physics tick (180 deg/s, a quick human turn: the NavBench follower's cap). A turn watch (_turn_obs)
## reads the yaw every physics tick: each change must be explained by an input in flight (a mouse move landing: its
## exact amount; the stick held in the last 2 ticks: within its rate), and no tick may turn more than TURN_TICK_CAP
## (what the input gives with drawn frames >= 20 fps). Plant instant_turn: the old direct facing (no input sent).
const LOOK_TURN_MAX := deg_to_rad(3.0)
const TURN_TICK_CAP := deg_to_rad(9.0)
const LOOK_PAD_GAIN := 10.0          ## pad: the turn rate asked = the error x this (1 / s), capped at 180 deg/s
const WALK_CONE := deg_to_rad(35.0)  ## the routed walk walks on only while its aim is within this of the view
var _look_st := {}                   ## per player index: mouse yaw turn pending (rad), the stick held, sends


func _look_state(p: PlayerRig) -> Dictionary:
	if not _look_st.has(p.index):
		_look_st[p.index] = {"pend": 0.0, "q": [], "pend_f": -100, "seen": Vector2(INF, INF), "stick": Vector2.ZERO, "stick_f": -100, "sends": 0}
	return _look_st[p.index]


## One physics tick of turning `p` toward want_yaw (and want_pitch unless NAN) by its own look input. Returns the yaw
## error left (rad, signed).
func look_turn_step(p: PlayerRig, want_yaw: float, want_pitch := NAN) -> float:
	var ey := angle_difference(p.yaw, want_yaw)
	var wp := want_pitch if is_nan(want_pitch) else clampf(want_pitch, -PlayerRig.PITCH_LIMIT + 0.01, PlayerRig.PITCH_LIMIT - 0.01)
	var ep := 0.0 if is_nan(wp) else wp - p.pitch
	if Plant.on("instant_turn"):
		p.yaw = want_yaw
		p.rotation.y = want_yaw
		if not is_nan(wp):
			p.pitch = wp
		return 0.0
	var st := _look_state(p)
	var f := Engine.get_physics_frames()
	var k := p.dev.look_sensitivity * p.slow() / maxf(p.zoom, 0.01)
	if p.dev.kind == InputDevice.Kind.PAD:
		var full := 2.9 * k                       # rad / s at full tilt
		var rmax := minf(full, LOOK_TURN_MAX * 60.0)
		var ry := clampf(ey * LOOK_PAD_GAIN, -rmax, rmax) if absf(ey) > 0.004 else 0.0
		var rp := clampf(ep * LOOK_PAD_GAIN, -rmax, rmax) if absf(ep) > 0.004 else 0.0
		# yaw -= e.x |e.x| full dt (pitch likewise, invert_y flips it): e.x = -sign(ry) sqrt(|ry| / full)
		var e := Vector2(-signf(ry) * sqrt(absf(ry) / full), -signf(rp) * sqrt(absf(rp) / full))
		if p.dev.invert_y:
			e.y = -e.y
		var raw := Vector2.ZERO
		if e.length() > 0.0:
			raw = e.normalized() * (InputDevice.DEADZONE + minf(e.length(), 1.0) * (1.0 - InputDevice.DEADZONE))
		if raw != st["stick"]:
			pad_axis(JOY_AXIS_RIGHT_X, raw.x)
			pad_axis(JOY_AXIS_RIGHT_Y, raw.y)
			if raw == Vector2.ZERO:
				st["stick_off_pf"] = Engine.get_process_frames()     # let go now: its last look may land in the next frames
			st["stick"] = raw
			st["sends"] = int(st["sends"]) + 1
		if raw != Vector2.ZERO:
			st["stick_f"] = f
		return ey
	# the mouse: one move at a time; the next once the last has landed (the look applies per drawn frame) or 4 ticks on
	var now := Vector2(p.yaw, p.pitch)
	if now != st["seen"] or f - int(st["pend_f"]) > 4:
		var ty := clampf(ey, -LOOK_TURN_MAX, LOOK_TURN_MAX)
		var tp := clampf(ep, -LOOK_TURN_MAX, LOOK_TURN_MAX)
		if absf(ty) > 0.002 or absf(tp) > 0.002:
			var kp := 0.0022 * k
			mouse(Vector2(-ty / kp, -tp / kp * (-1.0 if p.dev.invert_y else 1.0)))
			(st["q"] as Array).append(ty)          # each move's yaw, in order: they may land one per drawn frame
			st["pend"] = float(st["pend"]) + ty
			st["pend_f"] = f
			st["seen"] = now
			st["sends"] = int(st["sends"]) + 1
	return ey


## The right stick let go (a pad player) after a turn.
func look_input_release(p: PlayerRig) -> void:
	var st := _look_state(p)
	if st["stick"] != Vector2.ZERO:
		pad_axis(JOY_AXIS_RIGHT_X, 0.0)
		pad_axis(JOY_AXIS_RIGHT_Y, 0.0)
		st["stick_off_pf"] = Engine.get_process_frames()
		st["stick"] = Vector2.ZERO
		st["sends"] = int(st["sends"]) + 1


func _turn_watch(p: PlayerRig) -> Dictionary:
	var st := _look_state(p)
	if Engine.get_physics_frames() - int(st["pend_f"]) > 10:
		st["q"] = []                               # nothing in flight from an earlier turn
		st["pend"] = 0.0
	return {"p": p, "yaw": p.yaw, "f": Engine.get_physics_frames(), "ticks": 0, "turned": 0, "sum": 0.0, "max": 0.0,
		"unexplained": 0, "over": 0, "first_bad": "", "sends": 0}


## One physics tick of a turn watch: the yaw's change since the last tick, explained by an input or counted.
func _turn_obs(w: Dictionary) -> void:
	var p: PlayerRig = w["p"]
	var f := Engine.get_physics_frames()
	if not is_instance_valid(p) or int(w["f"]) == f:
		return
	w["f"] = f
	w["ticks"] = int(w["ticks"]) + 1
	var dy := angle_difference(float(w["yaw"]), p.yaw)
	w["yaw"] = p.yaw
	if absf(dy) < 1e-5:
		return
	w["turned"] = int(w["turned"]) + 1
	w["sum"] = float(w["sum"]) + absf(dy)
	w["max"] = maxf(float(w["max"]), absf(dy))
	var st := _look_state(p)
	var why := ""
	# a mouse landing: the oldest moves in flight, in order, summed, match this change exactly (one or more per frame)
	var q: Array = st["q"]
	var cum := 0.0
	var landed := -1
	for j in q.size():
		cum += float(q[j])
		if absf(dy - cum) < 2e-3:
			landed = j
			break
	# the stick: at most its rate over the last drawn frame (a long frame, e.g. while a picture renders, lands at once)
	var stick_max := LOOK_TURN_MAX * 60.0 * maxf(0.1, get_process_delta_time()) * 1.25
	if landed >= 0:
		st["q"] = q.slice(landed + 1)
		st["pend"] = 0.0
		for v in st["q"]:
			st["pend"] = float(st["pend"]) + float(v)
	elif (st["stick"] != Vector2.ZERO or Engine.get_process_frames() - int(st.get("stick_off_pf", -100)) <= 3) \
			and absf(dy) <= stick_max:
		pass                                       # the stick held, or let go within 3 drawn frames (its look lands per frame)
	else:
		w["unexplained"] = int(w["unexplained"]) + 1
		why = "%.2f deg with no look input in flight (mouse pending %.2f deg, stick held %d ticks ago, let go %d drawn frames ago)" % [
			rad_to_deg(dy), rad_to_deg(float(st["pend"])), f - int(st["stick_f"]), Engine.get_process_frames() - int(st.get("stick_off_pf", -100))]
	# the most the input gives in one tick: 180 deg/s over the last drawn frame (one frame's look lands at once), at
	# least TURN_TICK_CAP (9 deg)
	var cap := maxf(TURN_TICK_CAP, LOOK_TURN_MAX * 60.0 * get_process_delta_time() * 1.25)
	if absf(dy) > cap:
		w["over"] = int(w["over"]) + 1
		why += (" " if why != "" else "") + "%.2f deg in one tick (cap %.1f)" % [rad_to_deg(dy), rad_to_deg(cap)]
	if why != "" and String(w["first_bad"]) == "":
		w["first_bad"] = "tick %d: %s" % [int(w["ticks"]), why]


func _turn_summary(w: Dictionary) -> Dictionary:
	return {"ok": int(w["unexplained"]) == 0 and int(w["over"]) == 0, "ticks": int(w["ticks"]), "turned": int(w["turned"]),
		"total_deg": snappedf(rad_to_deg(float(w["sum"])), 0.1), "max_deg": snappedf(rad_to_deg(float(w["max"])), 0.01),
		"unexplained": int(w["unexplained"]), "over_cap": int(w["over"]), "sends": int(w["sends"]), "first_bad": w["first_bad"]}


## F2: look at a point from where the player stands, by the player's own look input (the shell aim, the box pickup;
## LiveControl "look" with "by": "input"); done when within 0.7 deg (yaw and pitch) 3 ticks running, or after max_s.
## Returns the turn watch's summary (+ "aimed", "ms").
func look_at_input(p: PlayerRig, target: Vector3, max_s := 3.0) -> Dictionary:
	var w := _turn_watch(p)
	var s0 := int(_look_state(p)["sends"])
	var cb := func() -> void: _turn_obs(w)
	get_tree().physics_frame.connect(cb)
	var g0 := GameClock._ms
	var near := 0
	while GameClock._ms - g0 < max_s * 1000.0:
		await get_tree().physics_frame
		var d := target - p.head.global_position
		var wp := atan2(d.y, Vector2(d.x, d.z).length())
		var ey := look_turn_step(p, atan2(-d.x, -d.z), wp)
		near = near + 1 if absf(ey) < 0.012 and absf(wp - p.pitch) < 0.012 else 0
		if near >= 3:
			break
	look_input_release(p)
	for _k in 3:
		await get_tree().physics_frame          # a last move lands, watched
	get_tree().physics_frame.disconnect(cb)
	w["sends"] = int(_look_state(p)["sends"]) - s0
	var s := _turn_summary(w)
	s["aimed"] = near >= 3
	s["ms"] = GameClock._ms - g0
	log_line("LOOK BY INPUT P%d at %s: %s" % [p.index + 1, _f3v(target), str(s)])
	return s


## Look at a point from where the player stands (no moving).
func look_at_point(p: PlayerRig, target: Vector3) -> void:
	var d := target - p.global_position
	p.yaw = atan2(-d.x, -d.z)
	p.rotation.y = p.yaw
	# from where the eyes really are (the head): crouched they're ~0.7 m lower,
	# and just after standing up they ease back up; a fixed standing height
	# aimed over the flare gun, then into its case (the F6 runs)
	var _mo := mrec.open("look_at_point", 10.0) if mrec != null else ""
	var eye := p.head.global_position
	p.pitch = atan2(target.y - eye.y, Vector2(target.x - eye.x, target.z - eye.z).length())
	await physics_frames(4)
	if mrec != null: mrec.close(_mo)


## Metres each player would have walked between the spots the full opening
## teleports them to (the test stands them at each job, a person walks there).
var _walk_m := [0.0, 0.0]


## face_point for places off the terrain (a driveway slab, house floors): the
## player stands on whatever solid is below the spot.
func go_to(p: PlayerRig, target: Vector3, dist: float, side := Vector3.ZERO) -> void:
	var dir := side if side != Vector3.ZERO else Vector3(1, 0, 0.3)
	dir.y = 0.0
	dir = dir.normalized()
	var stand := target + dir * dist
	# from just above the target's own height, so a ceiling is not taken for the floor
	var top := Vector3(stand.x, target.y + 0.6, stand.z)
	var q := PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 10.0, 1)
	q.exclude = [p.get_rid(), camper().get_rid()]
	var hit := p.get_world_3d().direct_space_state.intersect_ray(q)
	stand.y = (hit["position"] as Vector3).y + 0.1 if not hit.is_empty() else Landscape.ground(stand.x, stand.z) + 0.1
	var from := p.global_position
	_walk_m[p.index] += Vector2(stand.x - from.x, stand.z - from.z).length()
	var d := target - stand
	var had := p.held
	await place_player(p, stand, atan2(-d.x, -d.z))
	if had != null and p.held == null:
		log_line("go_to: %s dropped on the move; stand %s, item %s, hold point %s" % [had.name, stand, had.global_position, p.hold_point(had)])
	var eye := stand + Vector3.UP * (PlayerRig.STAND_HEIGHT - 0.16)
	p.pitch = atan2(target.y - eye.y, Vector2(target.x - eye.x, target.z - eye.z).length())
	await physics_frames(3)
	if had != null and p.held == null:
		log_line("go_to: %s dropped after aiming; item %s, hold point %s" % [had.name, had.global_position, p.hold_point(had)])


## P1 out of the van and the jam at `at` solved (List 13: one before his gate, one after the station), then back in.
## By his gate with the hand, as a player; the later one by whoever has to go first, in turn.
func _solve_jam(at: String) -> void:
	var j := boot.builder.traffic.events.standing_at(at) as KnotPuzzle
	if j == null:
		log_line("no jam stands at %s" % at)
		return
	var p := p1()
	var c := camper()
	c.set_parking_brake(true)
	if p.seat != null:
		await tap(KEY_E)
		await wait(0.5)
	check(p.seat == null, "%s: P1 gets out for the jam" % at)
	if j is KnotGate:
		var h := (j as KnotGate).hatch()
		await place_player(p, h._pos + h._heading * (h.body_half + 1.4) + h._heading.cross(Vector3.UP) * 0.9 + Vector3.UP * 0.3, 0.0)
		await look_at_point(p, h._pos + h._heading * h.body_half * 0.7 + Vector3.UP)
		await wait(0.8)
		key(KEY_E, true)
		await wait(0.4)
		mouse(Vector2(0, -90))
		await wait(0.3)
		key(KEY_E, false)
		await wait(0.5)
		check(h.order == JunctionJam.BACK, "%s: one wave and he backs up" % at)
		await place_player(p, j.spot(KnotGate.GATE_X + 2.5, -6.2) + Vector3.UP, 0.0)
	else:
		await place_player(p, j.spot(-6.0, 10.0) + Vector3.UP * 2.0, 0.0)
		await wait(2.0)
		for k in 8:
			var first := j.first_to_go() if j.on else null
			if first == null:
				break
			j._wave(p, first, JunctionJam.BACK)
			await until(func() -> bool: return not j.on or (first.order == JunctionJam.NONE and first.speed < 0.05), 20.0)
	check(await until(func() -> bool: return not j.on, 90.0), "%s: the jam is solved" % at)
	await wait(1.0)


## In the open back of the van, looking at its place `k` (the doors have swung out on both sides).
func _at_shelf(p: PlayerRig, k: int) -> void:
	var c := camper()
	var zone := c._body_root.get_node("RackSlot%d" % k) as Node3D
	var stand := c.global_transform * Vector3(0, 1.0, 3.75)
	stand.y = Landscape.ground(stand.x, stand.z) + 0.1
	_walk_m[p.index] += p.global_position.distance_to(stand)
	await place_player(p, stand, 0.0)
	await look_at_point(p, zone.global_position)
	await wait(0.3)


## The van's back doors are shut on the road (List 13): E opens them, whatever is in the hands.
func _open_back(p: PlayerRig) -> void:
	var c := camper()
	if c.back_doors.open:
		return
	await go_to(p, c.global_transform * Vector3(-0.4, 1.3 + Camper.BODY_Y, 2.96), 1.5, c.global_basis.z)
	await wait(0.2)
	var had := p.held
	var said := p.prompt_text
	await tap(KEY_E)
	await wait(1.0)
	check(c.back_doors.open and p.held == had, "E opens the van's back doors, the hands stay full ('%s')" % said)


## Drive P1's van along `path` with the keyboard until `done` or the stop index,
## then brake to a halt and set the handbrake. Returns the seconds driven.
func _car_says(c: TrafficCar) -> String:
	var l := c._lead
	return "%s at %.0f way %d, %.1f m/s, spur %s, wreck %s, turn %.2f, over %d, dodge %.1f, pass %s, scold %s, mood %s, touch %.1f, wait %.0f, dist %.1f m; its lead %s gap %.1f v %.1f%s" % [c.name,
		c.progress, c.direction, c.speed, c.spur, c.wreck, c._turn, c._over, c._dodge, c._pass, c.scold, c.mood, c._touch_t, c._wait_t,
		c._pos.distance_to(camper().global_position), l.name if is_instance_valid(l) else "nobody", c._lead_gap, c._lead_v,
		(" <- " + _car_says(l as TrafficCar)) if l is TrafficCar and (l as TrafficCar)._lead != c and (l as TrafficCar).speed < 1.0 else ""]


## Looks before setting off or turning across the road, as a person does: until nobody comes towards the van on its side of
## the road within 35 m (`across`: on any side, within that many m; one who has stood for 1.5 s lets it go first, else both
## waited for each other the whole time). Returns the s it took.
func road_clear(most: float, across := 0.0) -> float:
	var c := camper()
	var t := 0.0
	var stood := {}
	while t < most:
		var busy := false
		for k in TrafficCar._all:
			if not k.active or not k.visible or k._heading.dot(-c.global_basis.z) > -0.3:
				continue
			var l := c.global_transform.affine_inverse() * k._pos
			stood[k] = float(stood.get(k, 0.0)) + 0.2 if k.speed < 0.2 else 0.0
			# he stands where the van has to swing through: off it went, stuck in the arc, wide into P2's garden wall (2026-12-31)
			busy = busy or (across > 0.0 and t < 15.0 and absf(l.x) < 4.0 and -l.z > 0.0 and -l.z - 4.0 - k.body_half < 7.0)
			busy = busy or (-l.z > 0.0 and ((-l.z < 35.0 and absf(l.x) < 2.6 and k.speed > 0.2) or (-l.z < across and float(stood[k]) < 1.5)))
		if not busy:
			break
		await wait(0.2)
		t += 0.2
	return t


func drive_until(path: Route, stop_idx: int, done: Callable, limit_s: float, target_kmh := -1.0, lane := -1.8, look_min := 4) -> float:
	var c := camper()
	c.freeze = false
	var ad := AutoDriver.new(self, path, c)
	ad.lane = lane    # keep left, as the town cars do
	ad.careful = true
	if look_min < 4:
		ad.look_min = look_min
		ad.look_gain = 0.25
	var t := 0.0
	var stuck := 0.0
	# v8 MoverWatch: the van's goal while it drives (progress along the road), cleared before the braking
	_van_goal_n += 1
	van_goal = {"road": path, "stop_idx": stop_idx, "ad": ad, "id": _van_goal_n}
	var gen := walk_gen              # v8: a walk's first FAIL stops the drive (the stuck picture waited 25 s for it)
	while t < limit_s and gen == walk_gen:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		# ease off before the stop like a driver looking for the place
		var left := stop_idx - ad.idx
		var tk := target_kmh
		if left < 40:
			tk = 25.0 if tk < 0.0 else minf(tk, 25.0)
		if left < 14:
			tk = minf(tk, 10.0)
		ad.step(tk)
		if ad.behind and kmh() < 2.0 and Engine.get_physics_frames() % 300 == 0:
			log_line("queue: van at sample %d behind %s" % [ad.idx, _car_says(ad.who)])
		stuck = stuck + (0.2 if ad.behind else 1.0) / 60.0 if kmh() < 2.0 else 0.0      # in a queue: wait longer
		if ad.idx >= stop_idx or done.call():
			break
		if stuck > 8.0 and t > 10.0:
			await _what_holds(c, ad)
			break
	van_goal = {}
	ad.release()
	key(KEY_S, true)
	var braking := 0.0
	while kmh() > 0.5 and braking < 8.0:
		await get_tree().physics_frame
		braking += 1.0 / 60.0
		key(KEY_S, true)
	# let go of S first: held at a standstill it reverses, which releases the handbrake
	key(KEY_S, false)
	if not c.parking_brake:
		await tap(KEY_SPACE)
	await wait(0.5)
	log_line("drive: %.0f s, %.0f m, off-road max %.1f m, now %s, fuel %.1f L" % [t, ad.progress * Route.SAMPLE_SPACING,
		ad.max_off, c.global_position, c.fuel])
	return t + braking


## The van stands on a drive: what is round it, and a picture.
func _what_holds(c: Camper, ad: AutoDriver) -> void:
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.4, 2.6, 9.0)
	q.shape = box
	q.transform = c.global_transform.translated_local(Vector3(0, 1.6, 0))
	q.exclude = [c.get_rid()]
	for h in c.get_world_3d().direct_space_state.intersect_shape(q, 24):
		log_line("held by? %s" % (h["collider"] as Node).get_path())
	log_line("held: brake %s, engine %s, gear %d, behind %s" % [c.parking_brake, c.engine_on, c.gearbox.gear, _car_says(ad.who) if ad.behind else "nobody"])
	await shot("van_held")


func enter_door(p: PlayerRig, role: String) -> void:
	var c := camper()
	var sx := -1.2 if role == "driver" else 1.2
	var door := c.global_transform * Vector3(sx, 1.2, -1.8)
	await go_to(p, door, 2.2, c.global_basis.x * signf(sx))
	await tap(KEY_E)
	await physics_frames(3)
	if p.seat == null:                   # missed the door once (Dec 29) and then "drove" on foot: what was there, and once more
		log_line("NOT IN at the %s's door: '%s', looks at %s, stands %s, held %s" % [role, p.prompt_text, p.ray.get_collider() if "ray" in p else "?", c.to_local(p.global_position), p.held])
		await shot("door_missed")
		await go_to(p, door, 1.6, c.global_basis.x * signf(sx))
		await wait(0.3)
		await tap(KEY_E)
		await physics_frames(3)
	check(p.seat != null, "%s gets in at the door ('%s')" % [role, p.prompt_text])
	if role == "driver" and p.seat_role == "driver" and not c.engine_on:
		await tap(KEY_Q)
		await wait(1.0)


## The way from where the van stands up P2's drive: down the lane, a turning arc (tangent 9 m each side of the corner, about
## the van's full lock) into the drive, then straight up the middle of it.
func p2_drive_path() -> Dictionary:
	var c := camper()
	var house := boot.world.get_node("P2Home") as HouseInterior
	var lane: Route = boot.builder.network.road("home_lane")
	# the same two ends LevelPlaces._p2_home builds the drive between
	var turn_i := int(lane.nearest(LevelBuilder.P2_GATE.x, LevelBuilder.P2_GATE.y)["index"])
	var bottom := lane.point(turn_i) + Vector3.UP * 0.1
	var top := house.to_global(Vector3(0, 0.1, 4.8)).lerp(bottom, 0.25)  # stop short of the front door
	var tangent := 9.0
	var arc_in_i := turn_i - int(tangent / Route.SAMPLE_SPACING)
	var arc_in := lane.point(arc_in_i)
	var arc_out := bottom.lerp(top, tangent / bottom.distance_to(top))
	var pts := PackedVector3Array()
	var cur_i := int(lane.nearest(c.global_position.x, c.global_position.z)["index"])
	var at_now := minf((c.global_position - lane.point(cur_i)).dot(lane.right(cur_i)), 0.5)      # waits near the middle: not back to the left first
	if at_now < -1.0:
		at_now = -2.0
	for i in range(cur_i, arc_in_i, 2):
		# on the left like everybody, there is traffic now; to the middle for the turn
		pts.append(lane.point(i) + lane.right(i) * maxf(at_now, -2.0 * clampf(float(arc_in_i - i) / 4.0, 0.0, 1.0)))   # waiting in the middle it stood nose to nose with one turning too
	for k in 12:
		var s := float(k + 1) / 12.0
		pts.append(arc_in.lerp(bottom, s).lerp(bottom.lerp(arc_out, s), s))
	var bend_k := pts.size()
	var ups := maxi(12, int(arc_out.distance_to(top) / 2.5))      # the drive is 115 m long since the mountain
	for k in ups:
		pts.append(arc_out.lerp(top, float(k + 1) / ups))
	return {"before": bend_k - 15, "path": Route.from_points(pts, false), "bottom": bottom, "top": top, "turn_i": turn_i, "arc_in_i": arc_in_i}


## As a person: looks before pulling out, and lets the oncoming ones by before turning across their lane (2026-12-30: in
## one of three runs the van was hit side on in the turn, it had driven right in front of a fast one). Returns the s driven.
func turn_up_p2_drive(up: Dictionary) -> float:
	var c := camper()
	var path: Route = up["path"]
	var top: Vector3 = up["top"]
	var to_turn := 0.0
	if int(up["before"]) > 1:
		await road_clear(25.0)
		to_turn = await drive_until(path, int(up["before"]), func(): return false, 120.0, 12.0, 0.0, 2)
	else:
		# there already: waits as it stands, foot on the brake. "Driving" the last 2 m behind the oncoming one it crept and
		# straightened its nose, nobody could see any more that it turns, and they squeezed by on that side (2026-12-31)
		c.set_parking_brake(true)
	log_line("before P2's drive: let the oncoming ones by for %.1f s" % await road_clear(30.0, 45.0))
	if c.parking_brake:
		c.set_parking_brake(false)
	return to_turn + await drive_until(path, path.point_count() - 1, func():
		return c.global_position.distance_to(top) < 4.5, 120.0, 12.0, 0.0, 2)


func t_enter() -> void:
	var c := camper()
	await reset_camper(6)
	var p := p1()
	# stand 3 m from the driver's door, facing it
	var door := c.global_transform * Vector3(-1.2, 0.0, -1.8)
	var stand := c.global_transform * Vector3(-3.6, 0.0, -1.8)
	stand.y = door.y
	var d := door - stand
	await place_player(p, stand + Vector3.UP * 0.2, atan2(-d.x, -d.z))
	await wait(0.4)
	log_line("prompt at door: '%s'" % p.prompt_text)
	await shot("door_prompt")
	check(p.prompt_text.contains("driver"), "driver door shows a prompt when looked at")
	await tap(KEY_E)
	await physics_frames(3)
	check(p.seat != null and p.seat_role == "driver", "E at the door seats the player")
	await place_player(p2(), stand + Vector3.UP * 0.2, atan2(-d.x, -d.z))
	await wait(0.3)
	log_line("P2 at the occupied driver's door: '%s'" % p2().prompt_text)
	check(p2().prompt_text.contains("taken"), "an occupied seat says so instead of offering a dead button")


## ---- The test speed (the user, 2026-12-01: A) -------------------------------------------------------------------
## Tests shrink every wait and speed every mover by ONE factor: Engine.time_scale = k (game arg --test-speed=k), so
## every clock and every mover keep their proportions. Proved in the ghat gym (GYM=ghat): the five ts_ scenarios run
## once at 1x and once at 2x; each logs one "TSCALE <name> {json}" line of GAME-time measures, and
## tools/method/tscale_diff.py says SAME or DIFFERENT per measure. Game time here is GameClock._ms (the raw sum of
## the physics steps: the pc_clock plant can't fool it); wait() runs on the frame clock, so these use gwait().

## The test speed on (k) or off (1): Engine.time_scale = k, and the physics ticks k times as often, so every step
## is still 1/60 game s: the same physics as 1x (measured 2026-12-01: k/60 s steps left a jug dropped on the 9 %
## grade jittering at 2x; the same steps cost no extra wall time in the gym). --test-physics=big: k/60 s steps.
func _ts_set(k: float) -> void:
	if not OS.is_debug_build():
		k = 1.0                  # v8 (GPT audit #14): a release build launched with test arguments stays 1x / 60
	Engine.time_scale = k
	var same := not "--test-physics=big" in Args.user()
	Engine.physics_ticks_per_second = int(round(60.0 * k)) if same else 60
	Engine.max_physics_steps_per_frame = maxi(8, int(ceil(8.0 * k)))


func _v(p: Vector3) -> Array:
	return [snappedf(p.x, 0.001), snappedf(p.y, 0.001), snappedf(p.z, 0.001)]


## Drives like a keyboard player: W/S and A/D are on or off, nothing analogue.
class AutoDriver:
	var t: PlayTest
	var route: Route
	var van: Camper
	var idx := -1
	var progress := 0
	## metres right of the centre line to steer for; negative keeps left
	var lane := 0.0
	## look-ahead: (min samples, samples per m/s); shorter for tight turn-ins
	var look_min := 4
	var look_gain := 0.55
	var max_off := 0.0
	var off_time := 0.0
	var steer_switches := 0
	var _last_steer := 0
	## brakes for whoever is in front, as a person does
	var careful := false
	var behind := false
	var who: TrafficCar

	func _init(test: PlayTest, r: Route, c: Camper) -> void:
		t = test
		route = r
		van = c

	func _track() -> void:
		var near := route.nearest(van.global_position.x, van.global_position.z)
		var ni: int = near["index"]
		if ni < 0:
			max_off = maxf(max_off, 99.0)
			return
		if idx < 0:
			idx = ni
		var n := route.point_count()
		var dlt := wrapi(ni - idx, -n / 2, n / 2)
		if dlt > 0:
			progress += dlt
			idx = ni
		max_off = maxf(max_off, float(near["dist"]))
		if float(near["dist"]) > Landscape.ROAD_HALF:
			off_time += 1.0 / 60.0

	func steer_only() -> void:
		_track()
		var v := van.linear_velocity.length()
		var round_bends := careful and not Plant.on("driver_cuts")
		var look := int(look_min + v * (minf(look_gain, 0.3) if round_bends else look_gain))
		var target := route.point(idx + look) + route.right(idx + look) * lane
		var local := van.global_transform.affine_inverse() * target
		var ang := atan2(local.x, -local.z)
		var want := 0
		if ang > 0.05:
			want = 1
		elif ang < -0.05:
			want = -1
		if round_bends:
			# the wheels turned as far as the arc to that point needs: pointing the nose at it cut the bends, up to 3 m over
			# the middle at 60 km/h (every whole run was hit head-on there, 2026-12-30)
			var turn := atan(2.0 * Camper.WHEELBASE * 2.0 * local.x / maxf(local.x * local.x + local.z * local.z, 9.0))
			want = 0 if absf(turn - van._steer) < 0.012 else 1 if turn > van._steer else -1
		if want != _last_steer:
			steer_switches += 1
			_last_steer = want
		t.key(KEY_D, want == 1)
		t.key(KEY_A, want == -1)

	## target_kmh < 0 picks a cornering speed from the road ahead
	func step(target_kmh: float) -> void:
		steer_only()
		var target := target_kmh
		if target < 0.0:
			var f0 := route.forward(idx)
			var bend := 0.0
			for k in range(4, 45, 3):
				bend = maxf(bend, acos(clampf(Vector2(f0.x, f0.z).normalized().dot(Vector2(route.forward(idx + k).x, route.forward(idx + k).z).normalized()), -1, 1)))
			target = lerp(70.0, 35.0, clampf(bend / 0.9, 0.0, 1.0))
			if bend > 1.3:
				# a hairpin: crawl round it like a driver would
				target = lerp(35.0, 18.0, clampf((bend - 1.3) / 1.2, 0.0, 1.0))
		var v := van.linear_velocity.length() * 3.6
		behind = false
		if careful:
			var room := _room()
			if room < target:
				behind = true
				target = room
		t.key(KEY_W, v < target)
		t.key(KEY_S, v > target + (2.0 if behind else 8.0))

	## km/h that still stops behind the car in front
	func _room() -> float:
		var best := INF
		for c in TrafficCar._all:
			if not c.active or not c.visible or c._pos.distance_to(van.global_position) > 70.0:
				continue
			var local := van.global_transform.affine_inverse() * c._pos
			var gap := -local.z - 4.0 - c.body_half
			if gap < -1.0 or absf(local.x) > 1.5 + gap * 0.03:
				continue
			var its := maxf(0.0, c._heading.dot(-van.global_basis.z) * c.speed)
			var ok := 3.6 * (its + sqrt(2.0 * 3.0 * maxf(gap - 4.0, 0.0)) - (0.5 if gap < 4.0 else 0.0))
			if ok < best:
				best = ok
				who = c
		return maxf(best, 0.0)

	func release() -> void:
		for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
			t.key(k, false)


# --- Naresh (the Naresh gym) ---------------------------------------------------------

func nz() -> Naresh:
	return boot.naresh


## Wait (physics time) until `cond` holds, up to `max_s`. True if it did.
func until(cond: Callable, max_s: float) -> bool:
	var _mo := mrec.open("until", max_s + 2.0) if mrec != null else ""
	var ok: bool = await _until_raw(cond, max_s)
	if mrec != null: mrec.close(_mo)
	return ok


func _until_raw(cond: Callable, max_s: float) -> bool:
	var t := 0.0
	while t < max_s:
		if cond.call():
			return true
		await get_tree().physics_frame
		await _rig_pause_guard()
		t += 1.0 / 60.0
	return cond.call()


## The storm gym (F1, design/RETURN.md). `GYM=storm tools/run_test.sh storm_gym`
func storm() -> Storm:
	return get_tree().get_first_node_in_group("storm") as Storm


## Put the van at the west end of the straight, P1 driving, the engine on.
func storm_start() -> void:
	var c := camper()
	c.repair_all()
	c.linear_velocity = Vector3.ZERO
	c.angular_velocity = Vector3.ZERO
	c.global_transform = Transform3D(Basis.looking_at(Vector3(1, 0, 0), Vector3.UP), Vector3(-290, Landscape.ground(-290, 250) + 0.9, 250))
	c.snap_visuals()
	c.parking_brake = true
	await wait(1.2)
	await seat_p1_driver()
	if not c.engine_on:
		await tap(KEY_Q)
	await wait(0.3)


## Stand still first: aimed while still gliding, the view ends off the thing.
func _aim(who: PlayerRig, at: Vector3) -> void:
	await wait(0.25)
	await look_at_point(who, at)
	await physics_frames(5)


## Across open wood: a step to the side of whatever is in the way.
func _walk_round(p: PlayerRig, to: Vector3, near: float) -> bool:
	for go in 14:
		var at := p.global_position
		var d := Vector3(to.x - at.x, 0, to.z - at.z)
		if d.length() < near:
			return true
		p.yaw = atan2(-d.x, -d.z)
		key(KEY_W, true)
		var t := 0.0
		var mark := at
		while t < 40.0:
			await wait(0.25)
			t += 0.25
			d = Vector3(to.x - p.global_position.x, 0, to.z - p.global_position.z)
			p.yaw = atan2(-d.x, -d.z)
			if d.length() < near or p.global_position.distance_to(mark) < 0.3:
				break
			mark = p.global_position
		log_line("round %d: %.0f m to go, at %s" % [go, d.length(), p.global_position])
		if d.length() < near:
			key(KEY_W, false)
			return true
		p.yaw += (PI * 0.5 if go % 2 == 0 else -PI * 0.5)
		await wait(0.6)
	key(KEY_W, false)
	return false


## A save written by one game and read by the next (two separate games).
const RESTART := "res://../appdata/mast16/restart.json"


## The scenarios that start on the return themselves (they jump there).
const RETURN_SCENARIOS := ["storm", "storm_road", "decoy", "saltpans", "swing", "tunnel", "mast", "home", "step_jumps",
	"bessi_jumps", "return_run", "bessi_run", "decoy_save", "decoy_save_verify", "bessi_save", "bessi_save_verify"]


## Back to before the storm: every Bessi / return flag off, everything that
## follows the flags put back.
func _undo_return() -> void:
	var st: Story = boot.story
	for f in Story.BESSI_FLAGS:
		st.flags.erase(f)
	for f in ["flare_gun_found", "flares_used"]:
		st.flags.erase(f)
	for g in ["storm_front", "roses", "evidence", "bessi_tasks", "fishing_village", "salt_pans", "swing_bridge", "radio_mast", "homecoming"]:
		get_tree().call_group(g, "match_story")
	Creature.on_return = false
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	if mood != null:
		mood.dark = 0.0
		mood.storm = 0.0
	log_line("(the return put away for this test)")


# --- the test sheet, walked as written (notes/TEST_MILESTONE_F.md) ---------------
# Only what a player can do: keys, mouse, pad; the F1 menu by its keys; no
# state set in code, no teleports the sheet doesn't ask for. A step that
# can't be done as written is a SHEET BLOCKER.

## P2 walks with the left stick, facing where it goes.
func pad_walk_to(q: PlayerRig, target: Vector3, arrive := 0.8, max_s := 40.0) -> bool:
	var _mo := mrec.open("pad_walk_to", max_s + 2.0) if mrec != null else ""
	var ok: bool = await _pad_walk_to_raw(q, target, arrive, max_s)
	if mrec != null: mrec.close(_mo)
	return ok


func _pad_walk_to_raw(q: PlayerRig, target: Vector3, arrive := 0.8, max_s := 40.0) -> bool:
	var gk := goal_set("p%d" % (q.index + 1), target, arrive, str(_f3v(target)))
	var t := 0.0
	var mark := q.global_position
	var mark_t := 0.0
	var gen := walk_gen              # v8: a walk's first FAIL stops the helper
	while t < max_s and gen == walk_gen:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		var d := target - q.global_position
		d.y = 0.0
		if d.length() < arrive:
			pad_axis(JOY_AXIS_LEFT_Y, 0.0)
			goal_clear(gk)
			return true
		q.yaw = atan2(-d.x, -d.z)
		q.rotation.y = q.yaw
		pad_axis(JOY_AXIS_LEFT_Y, -1.0)
		if t - mark_t > 2.0:
			if q.global_position.distance_to(mark) < 0.3:
				break
			mark = q.global_position
			mark_t = t
	pad_axis(JOY_AXIS_LEFT_Y, 0.0)
	goal_clear(gk)
	log_line("PAD WALK STUCK at %s, %.1f m short" % [q.global_position, Vector2(target.x - q.global_position.x, target.z - q.global_position.z).length()])
	return false


## P2 on a controller (the real one, or a pretend one on device 0).
func p2_pad() -> void:
	if boot.devices[1].kind != InputDevice.Kind.PAD:
		boot._on_joy_changed(0, true)
		await physics_frames(3)


## The engine running: X only if it isn't (a toggle; an earlier test may
## have left it on, and a blind X switched it off).
func engine_on() -> void:
	if not camper().engine_on:
		await tap(KEY_Q)
	await wait(0.8)


func mz() -> BarnMaze:
	return get_tree().get_first_node_in_group("barn_maze") as BarnMaze


var mz_sprint := false            ## the walk helpers hold Shift (running)


var mz_drive_done := false


var mz_watching := false


func wm() -> WindmillPower:
	return get_tree().get_first_node_in_group("windmill") as WindmillPower


func relay() -> LookoutRelay:
	return get_tree().get_first_node_in_group("lookout_relay") as LookoutRelay


## A point in the supply box's frame (-Z: the dials' side), on the ground.
func box_at(x: float, y: float, z: float) -> Vector3:
	var b := relay().find_child("SupplyBox", true, false) as Node3D
	var w := b.global_transform * Vector3(x, 0, z)
	return Vector3(w.x, Landscape.ground(w.x, w.z) + y, w.z)


var _bot_face := Vector3.ZERO












# --- the ramp jump -------------------------------------------------------------

func rj() -> RampJump:
	return get_tree().get_first_node_in_group("ramp_jump") as RampJump


## The wheel's on; away up the road, as a player would: the bare hub pulls left,
## so the van can stop in the trees beside the road. Blocked: back up, try again.
var ramp_closest_to_road := INF
var _fix_fl := 0
var _fix_fr := 0
var _fix_pull := 0.0
var _fix_a := 0.0
var _fix_b := 0.0


## The F1 menu's replay (2026-12-22): each puzzle left as a real finish leaves
## it, its loose things carried off, the kit empty, then its row picked again.
## The loose things each row must put back: row -> names (#7's shells apart).
const MENU_LOOSE := {
	0: ["Crate0", "Crate1", "Crate2", "Crate3"],
	4: ["Crate0", "Crate1", "Crate2", "Crate3", "LeakyOilCan", "HutCrate"],
	11: ["FishBox0", "FishBox1"],
}


## Turns a seated player's head (not the body) at a point.
func _look_seated(p: PlayerRig, target: Vector3) -> void:
	var d := p.seat.global_transform.affine_inverse() * target - VanMirrors.seat_view(p, 0.0, 0.0).origin
	p._seat_yaw = atan2(-d.x, -d.z) + VanMirrors.aside(p)
	p.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	await physics_frames(4)


## Measured on the version before the gear lever.
const L6_CURVE := [19.6, 34.4, 45.2, 53.0, 58.7, 62.9, 65.9, 68.1, 69.7, 70.8, 71.7, 72.3]


func _l6_ready(at: Vector3) -> void:
	var c := camper()
	boot.dev_menu.van_to(at, 0.0)
	await wait(1.5)
	c.fuel = 60.0
	c.battery = 1.0
	c.temp = Camper.TEMP_AMBIENT
	c.heat_lockout = false
	c.boiled_dry = false
	c.indicator = 0
	await seat_p1_driver()
	if not c.engine_on:
		c.toggle_engine()
	await wait(0.4)


func _l6_click() -> void:
	mouse_button(MOUSE_BUTTON_LEFT, true)
	await wait(0.1)
	mouse_button(MOUSE_BUTTON_LEFT, false)
	await wait(0.2)


func _l6_cab_button(id: String) -> Node3D:
	for b in camper().cab.buttons:
		if String(b.get_meta("cab_id")) == id:
			return b
	return null


func _l6_stop() -> void:
	key(KEY_W, false)
	key(KEY_S, true)
	for _i in 60 * 8:
		await get_tree().physics_frame
		if kmh() < 0.5:
			break
	key(KEY_S, false)


func _l6_hand(px: Vector2) -> void:
	for _i in 6:
		mouse(px / 6.0)
		await get_tree().process_frame
	await wait(0.22)


## The van out of the traffic's way.
func c_away() -> void:
	var c := camper()
	c.global_transform = boot.builder.camper_spawn
	c.linear_velocity = Vector3.ZERO
	c.set_parking_brake(true)
	c.reset_physics_interpolation()


class LagClock extends Node:
	var at := 0
	var after := Callable()

	func _physics_process(_dt: float) -> void:
		at = Time.get_ticks_usec()
		if after.is_valid():
			after.call()


var _lag_driving := false
var _lag_cost := {}                # script -> [usec in all, worst call, frames, nodes]
var _lag_nodes: Array = []


## Every script's own tick, called and timed from here instead of by the engine (same order, same delta).
func _lag_profile(on: bool) -> void:
	if on:
		_lag_nodes = []
		for n: Node in get_tree().root.find_children("*", "", true, false):
			if n == self or n.get_script() == null or not n.can_process():
				continue
			var ph := n.is_physics_processing() and n.has_method("_physics_process")
			var pr := n.is_processing() and n.has_method("_process")
			if ph or pr:
				var nm: String = (n.get_script() as Script).resource_path.get_file()
				_lag_nodes.append([n, ph, pr, nm])
				for k in ["%s physics" % nm] if ph else []:
					_lag_cost[k] = _lag_cost.get(k, [0.0, 0.0, 0, 0])
				if ph: n.set_physics_process(false)
				if pr: n.set_process(false)
		for k in _lag_cost:
			_lag_cost[k][3] = 0
		for e in _lag_nodes:
			for k in ["physics"] if e[1] else []:
				_lag_cost["%s %s" % [e[3], k]][3] += 1
		get_tree().physics_frame.connect(_lag_tick.bind(true))
		get_tree().process_frame.connect(_lag_tick.bind(false))
	else:
		get_tree().physics_frame.disconnect(_lag_tick.bind(true))
		get_tree().process_frame.disconnect(_lag_tick.bind(false))
		for e in _lag_nodes:
			if is_instance_valid(e[0]):
				if e[1]: e[0].set_physics_process(true)
				if e[2]: e[0].set_process(true)
		_lag_nodes = []


func _lag_tick(physics: bool) -> void:
	var seen := {}
	for e in _lag_nodes:
		if not is_instance_valid(e[0]) or not e[1 if physics else 2]:
			continue
		var a := Time.get_ticks_usec()
		if physics:
			e[0]._physics_process(1.0 / Engine.physics_ticks_per_second)
		else:
			e[0]._process(get_process_delta_time())
		var us := Time.get_ticks_usec() - a
		if us > 3000 and e[0] is TrafficCar:
			log_line("LAG call %.1f ms: %s, lead gap %.1f, toot %.1f, horn %s, sleep %.2f" % [us / 1000.0, _car_says(e[0]), e[0]._lead_gap, e[0]._toot_t, e[0]._horn != null, e[0]._sleep_t])
		var k := "%s %s" % [e[3], "physics" if physics else "frame"]
		if not _lag_cost.has(k):
			_lag_cost[k] = [0.0, 0.0, 0, 0]
		var v: Array = _lag_cost[k]
		v[0] += us
		v[1] = maxf(v[1], us)
		if not seen.has(k):
			seen[k] = 0
			v[2] += 1
		seen[k] += 1
		v[3] = maxi(v[3], seen[k])

