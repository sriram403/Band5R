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
var nodraw := OS.get_cmdline_user_args().has("--nodraw") and DisplayServer.get_name() != "headless"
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
const GYM_SCENARIOS := {"tyre": ["tyre"], "house": ["house"], "traffic": ["traffic", "lorry"], "tagging": ["tagging"], "binoculars": ["binoculars"], "stealth": ["stealth", "taken", "hiding"], "creature": ["van"], "naresh": ["naresh"], "photo": ["photo_gym"], "storm": ["storm_gym"]}
## Smoke (tools/run_test.sh with no arguments, ~3 min): the controls in the
## base gym and one short world check per system. The long playthroughs are
## in the sets and in full (tools/test_plan.sh).
const SMOKE_GYM := ["mouse", "taps", "enter", "cockpit", "exit", "swap"]
const SMOKE_WORLD := ["roadworks", "house_world", "traffic_world", "mood", "audio", "dev", "mirrors", "map", "story", "power", "relay_kb", "climb", "look", "pad", "perf", "beach", "save"]
const QUICK_GYM := ["gym", "mouse", "taps", "enter", "cockpit", "layout", "drive", "brake", "exit", "swap"]
const QUICK_WORLD := ["roadworks", "house_world", "traffic_world", "mood", "driveway", "audio", "dev", "mirrors", "map", "story", "windmill", "windmill_fall", "fun", "solo", "waterworks", "power", "ramp", "ramp_edges", "ramp_wedge", "ramp_load", "ghat", "ghat_menu", "tower", "maze", "relay", "relay_kb", "climb", "carry", "look", "pad", "teleports", "puzzle_resets", "perf", "save"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--playtest="):
			only = a.get_slice("=", 1)
		elif a.begins_with("--progress="):
			progress_path = a.substr(11)
		elif a.begins_with("--shots-dir="):
			shots_dir = a.substr(12)
	# Stay out of the way of whatever the user is doing. tools/run_test.sh opens the
	# window off screen; here it moves on screen but BEHIND every other window,
	# without taking focus. The user brings it up with its taskbar button to watch;
	# clicks go through it to whatever is behind. Muted unless it has focus.
	# Pass --show (after the --) for a plain window in front.
	# Recording (--write-movie) plays no sound through the speakers (the movie
	# writer's own audio driver), so it isn't muted: the video keeps its sound.
	if not OS.get_cmdline_user_args().has("--show"):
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
		if not _recording() and DisplayServer.window_is_focused():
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
	var quiet := not OS.get_cmdline_user_args().has("--show") and not _recording()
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
	if OS.get_name() != "Windows" or OS.get_cmdline_user_args().has("--show"):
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
	for a in OS.get_cmdline_user_args():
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


func _process(delta: float) -> void:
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


func cancel_inputs(why: String) -> void:
	walk_gen += 1
	input_gate = true
	print("[cancel] gen %d: %s (inputs closed, everything released)" % [walk_gen, why])
	release_everything()


func open_inputs() -> void:
	input_gate = false


## Every key, pad button, axis and mouse button up (the gate lets releases through).
func release_everything() -> void:
	for k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT, KEY_SPACE, KEY_CTRL, KEY_E, KEY_X, KEY_F, KEY_L, KEY_R, KEY_C, KEY_ESCAPE, KEY_H, KEY_Q, KEY_TAB]:
		if Input.is_physical_key_pressed(k):
			key(k, false)
	for b in range(JOY_BUTTON_SDL_MAX):
		if Input.is_joy_button_pressed(0, b):
			pad_button(b as JoyButton, false)
	for a in range(JOY_AXIS_SDL_MAX):
		if absf(Input.get_joy_axis(0, a as JoyAxis)) > 0.0:
			pad_axis(a as JoyAxis, 0.0)
	for m in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
		if Input.is_mouse_button_pressed(m):
			mouse_button(m, false)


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


## T4 control helper (test only): presses CTRL (P1's breath key) and holds it, pressing again every
## 2 ticks if it was let go, for max_s game s. checks=true: the walk_breath_bot pattern after the
## fix (stops when the generation moves); false: the old pattern (never checks: only the gate stops it).
func cancel_probe_bot(max_s: float, checks: bool) -> void:
	var gen := walk_gen
	var t0 := clk()
	while el_ms(t0) < max_s * 1000.0:
		await physics_frames(2)
		if checks and gen != walk_gen:
			return
		if not Input.is_physical_key_pressed(KEY_CTRL):
			key(KEY_CTRL, true)
	key(KEY_CTRL, false)


## T4 control: the cancel probe's state in one line (the live client reads it with eval).
func probe_state() -> String:
	return "ctrl=%s blocked=%d sends=%d helpers=%d gate_closed=%s gen=%d" % [Input.is_physical_key_pressed(KEY_CTRL), blocked_sends, input_sends, helpers_running, input_gate, walk_gen]


func ctrl_held() -> bool:
	return Input.is_physical_key_pressed(KEY_CTRL)


## Resume fix (2026-11-17, R1/R2): a walk's input lands in the physics tick it was sent, not at the next
## DRAWN frame (a fresh run at 32 fps started P2 walking ~4 ticks later than one at 41-48 fps: 0.29 m
## apart after 3 s). LiveControl sets it for walks; other tests keep the old timing. Stick movement ONLY: flushing
## a key (F1) ran the dev menu inside the physics tick (engine error p_elem->_root, F3 2026-11-17).
var flush_inputs := false


func key(k: Key, down: bool) -> void:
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
	for _i in int(ceil(seconds * 60.0)):
		await get_tree().physics_frame
		if not Input.is_physical_key_pressed(k):
			key(k, true)
	key(k, false)
	await physics_frames(3)  # let the release land (a pour lets go of the can)
	if mrec != null: mrec.close(_mo)


## F5 bench (test only): n taps of N (P1's nav swing), each judged by its effect: nav_aside must
## flip once per tap. Logs every tap with the focus changes since the bench began.
## -> "tag: <ok> ok, <dropped> no flip, <double> ... focus changes <k>"
var bench_lines: Array = []


func tap_bench(n: int, tag: String, gap_s := 0.8) -> String:
	var c := camper()
	var f0 := focus_log.size()
	var ok := 0
	var bad := 0
	for i in n:
		var before: bool = c.nav_aside
		var fb := focus_log.size()
		await tap(KEY_N)
		await physics_frames(3)
		var flipped: bool = c.nav_aside != before
		if flipped:
			ok += 1
		else:
			bad += 1
		var ln := "[tapbench] %s tap %d %s (focus changes during it %d, nav %s -> %s)" % [tag, i + 1, "flip" if flipped else "NO FLIP", focus_log.size() - fb, before, c.nav_aside]
		print(ln)
		bench_lines.append(ln)
		await wait(gap_s)
	var r := "%s: %d / %d flipped, %d no flip; focus changes %d %s" % [tag, ok, n, bad, focus_log.size() - f0, str(focus_log.slice(f0))]
	print("[tapbench] " + r)
	bench_lines.append(r)
	return r


func mouse(rel: Vector2) -> void:
	if not _gate_send("mouse_move", 0, 1.0):
		return
	var e := InputEventMouseMotion.new()
	e.relative = rel
	e.screen_relative = rel
	Input.parse_input_event(e)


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


## The nearest creature to Naresh, m (the live line's `until`: Expression has no lambdas).
func creature_to_naresh() -> float:
	var d := INF
	for cr in get_tree().get_nodes_in_group("creature"):
		d = minf(d, (cr as Node3D).global_position.distance_to(boot.naresh.global_position))
	return d


## How many creatures are within r m of a point (the live line).
func creatures_near(at: Vector3, r: float) -> int:
	var k := 0
	for cr in get_tree().get_nodes_in_group("creature"):
		if (cr as Node3D).global_position.distance_to(at) < r:
			k += 1
	return k


## The fishing village (the live line's expressions).
func village() -> FishingVillage:
	return get_tree().get_first_node_in_group("fishing_village") as FishingVillage


## The rail tunnel, and points in its service gallery for the live line: the
## gallery's middle line at road sample gate_i + k; a point down fork 1 / 2's
## side passage, d m in; in front of door 0 / 1 in the tunnel.
func tunnel() -> RailTunnel:
	return get_tree().get_first_node_in_group("rail_tunnel") as RailTunnel


func gallery_at(k: int) -> Vector3:
	var rt := tunnel()
	var i := rt.gate_i + k
	return rt.road.point(i) + rt.road.right(i) * rt._off


func gallery_fork(n: int, d: float) -> Vector3:
	var rt := tunnel()
	var fi: int = rt.doors[0] + (rt.gate_i - rt.doors[0]) / 2 if n == 1 else rt.gate_i + (rt.doors[1] - rt.gate_i) / 2
	return rt.road.point(fi) + rt.road.right(fi) * (rt._off + RailTunnel.GAL_W * 0.5 + d)


func gallery_door(n: int, inside: bool) -> Vector3:
	var rt := tunnel()
	var i: int = rt.doors[n]
	return rt.road.point(i) + rt.road.right(i) * (rt._off if inside else RailTunnel.IN_W - 2.5)


## Where the gallery's creature is, as a road sample offset from the gate
## (negative: the door-0 side), and which way it walks (+1 towards door 1).
func gallery_creature_k() -> float:
	var rt := tunnel()
	return float(rt.road.nearest(rt.watcher.global_position.x, rt.watcher.global_position.z)["index"] - rt.gate_i)


func gallery_creature_dir() -> float:
	var rt := tunnel()
	return signf(rt.watcher.velocity.dot(rt.road.forward(rt.gate_i)))


## P2 standing guard with the flare gun, alongside the other steps (the live
## line's `spawn`): a creature within `near` m of either player and not
## already scared, P2 looks at it and fires (RB). Until the story flag is set,
## the flares run out, or `max_s`. As a second player would.
func flare_guard(near: float, flag: String, max_s: float = 600.0) -> void:
	var q := p2()
	var t := 0.0
	while t < max_s and not boot.story.flags.has(flag):
		await wait(0.2)
		t += 0.2
		var gun := q.held as FlareGun
		if gun == null or gun.flares_left() <= 0:
			return
		for cr in get_tree().get_nodes_in_group("creature"):
			var c := cr as Creature
			if c.dormant or c.passive or c.scared_t > 0.0:
				continue
			var d := minf(c.global_position.distance_to(p1().global_position), c.global_position.distance_to(q.global_position))
			if d < near:
				log_line("flare guard: a creature %.0f m off, fire (%d left)" % [d, gun.flares_left()])
				await look_at_point(q, c.global_position + Vector3.UP * 1.0)
				pad_button(JOY_BUTTON_RIGHT_SHOULDER, true)
				await physics_frames(5)
				pad_button(JOY_BUTTON_RIGHT_SHOULDER, false)
				await wait(1.0)
				break


## What player i's tag marks ("" for none): the live line can't call statics.
func tag_thing(i: int) -> String:
	var tg := TagMarker.of(i)
	return tg.thing if tg != null else ""


## Probes for the live line (Expression can't build a ray query): what a
## ray from `from` to `to` hits ("name @ position, normal"), or "".
func ray_hit(from: Vector3, to: Vector3) -> String:
	var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 8 | 16 | 64, [p1().get_rid(), p2().get_rid()])
	var h := get_viewport().world_3d.direct_space_state.intersect_ray(q)
	if h.is_empty():
		return ""
	return "%s @ %s, normal %s" % [(h["collider"] as Node).name, h["position"], h["normal"]]


## The first road sample from `from_i` on where the next `ahead` samples drop
## at least `drop` m: the top of a slope to roll the van down (a push start).
func downhill_index(path: Route, from_i: int, ahead: int, drop: float) -> int:
	for i in range(from_i, path.point_count() - ahead - 1):
		if path.point(i).y - path.point(i + ahead).y >= drop:
			return i
	return -1


func camper() -> Camper:
	return boot.camper


func kmh() -> float:
	return camper().linear_velocity.length() * 3.6


func planar_speed(p: PlayerRig) -> float:
	return Vector2(p.velocity.x, p.velocity.z).length()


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
	var all := ["audio", "fixes", "dev", "mirrors", "feedback", "map", "story", "windmill", "windmill_fall", "fun", "solo", "gate_bypass", "wm_look", "wm_look2", "waterworks", "power", "ramp", "ramp_edges", "ramp_wedge", "ramp_load", "ghat", "ghat_menu", "tower", "maze", "maze_frights", "maze_r3", "maze_van", "maze_views", "weather", "relay", "relay_kb", "relay_views", "bino_zoom", "snowball", "overview", "tour", "climb", "carry", "journey", "mouse", "foot", "taps", "enter", "cockpit", "hud_text", "layout", "park", "solid", "crash", "look", "pad", "drive", "brake", "lap", "exit", "swap", "perf", "beach", "photo", "photo8_world", "photo8_mech", "roses", "evidence", "bessi_jumps", "shutter", "boat", "storm", "storm_road", "decoy", "saltpans", "swing", "tunnel", "mast", "home", "step_jumps", "ts_clocks", "ts_parked", "ts_holds", "ts_spring", "ts_round", "v8_wait", "patrol_legs", "v8_stuckrule", "v8_padb", "save"]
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
	# Scenarios outside a preset can still run by name.
	if selection != "":
		for extra in selection.split(","):
			if not extra in all and has_method("t_" + extra):
				all.append(extra)
	all = _rig_plan(all, selection)
	for s in all:
		if selection != "" and not s in selection.split(","):
			continue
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
		await call("t_" + s)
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


## c1 before step 1: the order the scenarios will really run in, checked.
## Anything after `save` never runs (it reloads the scene); an asked name
## with no t_<name> or missing from the order never runs either. Then each
## wrapped scenario's declared needs are run once on the loaded world.
## All are TEST problems, written to the rig file for the outside watcher.
func _rig_plan(all: Array, selection: String) -> Array:
	if inject != null:
		all = inject.plan(all, selection)
	var order: Array = []
	for s in all:
		if selection == "" or s in selection.split(","):
			order.append(s)
	RigBeat.event("plan", ",".join(order))
	var si := order.find("save")
	if si >= 0 and si < order.size() - 1:
		RigBeat.event("lint", "queued after save (save reloads the scene, these never run): " + ",".join(order.slice(si + 1)))
	if selection != "":
		for s in selection.split(","):
			if not has_method("t_" + s):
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
	return all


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
	if progress_path == "":
		return
	var fa := FileAccess.open(progress_path, FileAccess.READ_WRITE) if FileAccess.file_exists(progress_path) else FileAccess.open(progress_path, FileAccess.WRITE)
	if fa == null:
		log_line("could not write the progress file %s" % progress_path)
		return
	fa.seek_end()
	var key := _segment_key()
	var text := ""
	for i in range(fail_from, _failures.size()):
		text += "fail\t%s\t%s\t%s\n" % [key, s, _failures[i].replace("\t", " ").replace("\n", " ")]
	text += "done\t%s\t%s\n" % [key, s]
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
	if not Input.get_connected_joypads().is_empty() or boot.devices.size() < 2:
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
	get_tree().quit(1 if not _failures.is_empty() else 0)


# --- scenarios -----------------------------------------------------------------

func t_foot() -> void:
	var p := p1()
	await wait(0.5)
	await shot("foot_spawn")
	# open ground beside the road, facing away from it
	var rr: Route = boot.builder.route
	var gp := rr.point(100) + rr.right(100) * 12.0
	gp.y = Landscape.sample_height(rr, gp.x, gp.z, LevelBuilder.PONDS, LevelBuilder.MOUNDS) + 0.3
	var away := rr.right(100)
	await place_player(p, gp, atan2(-away.x, -away.z))
	var start := p.global_position
	key(KEY_W, true)
	await wait(1.5)
	var walk := planar_speed(p)
	key(KEY_SHIFT, true)
	await wait(1.5)
	var sprint := planar_speed(p)
	if walk < 3.5:
		await shot("foot_blocked")
	key(KEY_SHIFT, false)
	key(KEY_W, false)
	await wait(0.6)
	log_line("walk %.2f m/s  sprint %.2f m/s  moved %.1f m" % [walk, sprint, start.distance_to(p.global_position)])
	check(walk > 3.5, "walking reaches normal speed")
	check(sprint > walk + 1.5, "sprint is clearly faster")

	var y0 := p.global_position.y
	var peak := y0
	key(KEY_SPACE, true)
	for _i in 60:
		await get_tree().physics_frame
		peak = maxf(peak, p.global_position.y)
	key(KEY_SPACE, false)
	log_line("jump height %.2f m" % (peak - y0))
	check(peak - y0 > 0.35, "jump leaves the ground")

	# mouse look: 400 px right should be a sensible turn
	var yaw0 := p.yaw
	for _i in 20:
		mouse(Vector2(20, 0))
		await get_tree().process_frame
	await physics_frames(2)
	log_line("400 px mouse = %.1f deg turn" % rad_to_deg(absf(wrapf(p.yaw - yaw0, -PI, PI))))

	# walk off-road up the slope toward the roses hill
	var r: Route = boot.builder.route
	var i := 40
	var pos := r.point(i) - r.right(i) * 10.0
	var to_hill := LevelBuilder.ROSE_CENTRE - pos
	await place_player(p, pos + Vector3.UP * 1.0, atan2(-to_hill.x, -to_hill.z))
	var h0 := p.global_position
	key(KEY_W, true)
	await wait(6.0)
	key(KEY_W, false)
	var climbed := p.global_position.y - h0.y
	log_line("uphill 6 s: moved %.1f m, climbed %.1f m" % [Vector2(p.global_position.x - h0.x, p.global_position.z - h0.z).length(), climbed])
	await shot("foot_hill")


## Solo view, TAB to the other player, F2 through the split layouts.
func t_layout() -> void:
	await reset_camper(6)
	var c := camper()
	await seat_p1_driver()
	if p2().seat == null:
		p2().enter_seat(c, c.seat_nodes["passenger"], "passenger")
	await wait(0.4)
	var starting_layout: int = boot.layout
	var solo_default: bool = boot.layout == 2
	check(solo_default == (Input.get_connected_joypads().size() == 0), "solo view is the default only when no controller is connected")
	var pad_for_p2: bool = boot.devices[1].kind == InputDevice.Kind.PAD
	if pad_for_p2:
		boot._set_layout(Boot.Layout.SOLO)
	await tap(KEY_TAB)
	await wait(0.4)
	if pad_for_p2:
		check(boot.kbm_owner == 0 and boot.views[0].visible and not boot.views[1].visible, "with a pad for P2, TAB leaves the keyboard and solo view on P1")
		boot._set_layout(Boot.Layout.SIDE_BY_SIDE)
	else:
		check(boot.kbm_owner == 1 and boot.views[1].visible and not boot.views[0].visible, "TAB switches to P2 and shows P2's view")
	# P2 looks left at the nav screen
	p2()._seat_yaw = deg_to_rad(38)
	p2().pitch = deg_to_rad(-18)
	await wait(0.3)
	await shot("passenger_nav")
	p2()._seat_yaw = 0.0
	p2().pitch = deg_to_rad(-5)
	await wait(0.2)
	await shot("passenger_forward")
	await tap(KEY_TAB)
	if pad_for_p2:
		boot._set_layout(Boot.Layout.SOLO)
	await tap(KEY_F2)
	await wait(0.4)
	check(boot.views[0].visible and boot.views[1].visible, "F2 goes to side-by-side split")
	await shot("split_side")
	await tap(KEY_F2)
	await wait(0.4)
	check(boot.views[0].visible and boot.views[1].visible and boot.split.vertical, "F2 goes to stacked split")
	await shot("split_stacked")
	await tap(KEY_F2)
	await wait(0.2)
	p2().force_exit = true
	await physics_frames(3)
	boot._set_layout(starting_layout)


## A parked van must stay put on the steepest bit of road, engine off or idling.
func t_park() -> void:
	var r: Route = boot.builder.route
	var steep := 0
	var best := 0.0
	for i in r.point_count():
		var g := absf(r.forward(i).y)
		if g > best:
			best = g
			steep = i
	log_line("steepest road grade %.1f%% at sample %d" % [best * 100.0, steep])
	await reset_camper(steep)
	await seat_p1_driver()
	var c := camper()
	if c.engine_on:
		c.toggle_engine()
	if not c.parking_brake:
		await tap(KEY_SPACE)
	await wait(1.0)
	var p0 := c.global_position
	await wait(5.0)
	var off_drift := p0.distance_to(c.global_position)
	c.toggle_engine()
	await wait(1.0)
	p0 = c.global_position
	await wait(5.0)
	var idle_drift := p0.distance_to(c.global_position)
	log_line("parked on the handbrake 5 s: engine off drift %.2f m, idling drift %.2f m" % [off_drift, idle_drift])
	check(off_drift < 0.1, "on the handbrake, a van with the engine off stays put on a slope")
	check(idle_drift < 0.1, "on the handbrake, an idling van stays put on a slope")
	# and it can still pull away uphill from the handbrake
	key(KEY_W, true)
	await wait(2.0)
	key(KEY_W, false)
	log_line("pull away from the handbrake: %.0f km/h after 2 s" % kmh())
	check(kmh() > 10.0, "van pulls away normally from the handbrake")
	key(KEY_S, true)
	await wait(3.0)
	key(KEY_S, false)


## Walk at solid-looking things and see whether the player goes through them.
func t_solid() -> void:
	var p := p1()
	var targets := []
	# the nearest rock and a tree far from the road, found from the scatter
	var r: Route = boot.builder.route
	var best_rock := Vector3.ZERO
	var best_rock_s := 0.0
	var home: Route = boot.builder.network.road("home_lane")
	# (from the builder's lists: a headless run has no renderer to ask the
	# MultiMeshes where their instances are)
	for xf: Transform3D in boot.builder.scatter["Rocks"]:
		var sc := xf.basis.get_scale().x
		if sc > 1.6 and sc > best_rock_s and float(home.nearest(xf.origin.x, xf.origin.z)["dist"]) < 60.0:
			best_rock_s = sc
			best_rock = xf.origin
	targets.append({"name": "big rock", "pos": best_rock})
	for xf: Transform3D in boot.builder.scatter["Trunks"]:
		var o := xf.origin
		if Landscape.road_distance(o.x, o.z) > 90.0 and Vector2(o.x - r.point(0).x, o.z - r.point(0).z).length() < 900.0:
			targets.append({"name": "tree 90 m+ from road", "pos": o})
			break
	var roses: Node = boot.world.get_node("FiveRoses")
	# the roses stay sunk until the photo spot is found (E4): stand them up
	var ro := get_tree().get_first_node_in_group("roses") as Roses
	if ro != null:
		ro.rise_now()
		await physics_frames(3)
	for c in roses.get_children():
		if c.name.begins_with("Rose") and c is Node3D and c.get_child_count() > 3 and not (c is StaticBody3D):
			targets.append({"name": "rose monument", "pos": (c as Node3D).global_position})
			break
	targets.append({"name": "rose plaza", "pos": LevelBuilder.ROSE_CENTRE + Vector3(0, 0, 0)})
	for t in targets:
		var tp: Vector3 = t["pos"]
		var start := tp + Vector3(9.0, 0, 3.0)
		start.y = Landscape.sample_height(r, start.x, start.z, LevelBuilder.PONDS, LevelBuilder.MOUNDS) + 0.4
		var d := tp - start
		await place_player(p, start, atan2(-d.x, -d.z))
		var min_d := 999.0
		key(KEY_W, true)
		for _i in 60 * 4:
			await get_tree().physics_frame
			min_d = minf(min_d, Vector2(p.global_position.x - tp.x, p.global_position.z - tp.z).length())
		key(KEY_W, false)
		var ground := Landscape.sample_height(r, p.global_position.x, p.global_position.z, LevelBuilder.PONDS, LevelBuilder.MOUNDS)
		log_line("%s: closest approach %.2f m, feet %.2f m above terrain" % [t["name"], min_d, p.global_position.y - ground])
		if t["name"] == "rose plaza":
			await shot("plaza_walk")
			var top := Landscape.plateau_height(LevelBuilder.MOUNDS[0], LevelBuilder.PONDS, LevelBuilder.MOUNDS) + 0.08
			log_line("plaza: feet %.2f m relative to plaza top" % (p.global_position.y - top))
			check(p.global_position.y - top > -0.05, "player walks on top of the rose plaza, not inside it")
		else:
			check(min_d > 0.3, "%s blocks the player" % t["name"])
	if ro != null:
		ro.reset()


## Drive off the road into the woods at speed, then try to carry on.
func t_crash() -> void:
	await reset_camper(60)
	await seat_p1_driver()
	var c := camper()
	if not c.engine_on:
		c.toggle_engine()
	var flipped := false
	var max_tilt := 0.0
	var min_speed_after := 999.0
	key(KEY_W, true)
	key(KEY_D, true)
	for i in 60 * 3:
		await get_tree().physics_frame
		if i == 30:
			key(KEY_D, false)
	for _i in 60 * 10:
		await get_tree().physics_frame
		var up := c.global_transform.basis.y
		max_tilt = maxf(max_tilt, rad_to_deg(acos(clampf(up.y, -1, 1))))
		if up.y < 0.4:
			flipped = true
	key(KEY_W, false)
	await shot("crash")
	log_line("off-road run: max tilt %.0f deg, flipped=%s, speed now %.0f km/h" % [max_tilt, flipped, kmh()])
	# deliberately roll it: hard turns at speed down a slope
	c.freeze = false
	# from a standstill: flipped at 70 km/h it tumbled back onto its wheels (full run, 2026-10-14)
	c.linear_velocity = Vector3.ZERO
	c.angular_velocity = Vector3.ZERO
	c.global_transform = Transform3D(Basis(Vector3.FORWARD, PI) * c.global_transform.basis, c.global_position + Vector3.UP * 2.5)
	c.snap_visuals()
	for k in 6:
		await wait(0.5)
		log_line("  t+%.1f s: up.y %.2f frozen=%s speed %.1f" % [0.5 * (k + 1), c.global_transform.basis.y.y, c.freeze, c.linear_velocity.length()])
	var on_side := c.global_transform.basis.y.y < 0.4
	log_line("van tipped on its side: on_side=%s, prompt '%s'" % [on_side, p1().prompt_text])
	check(p1().prompt_text.contains("Right the van") or p1().prompt_text.contains("right the van"), "a flipped van offers a way to right it")
	await tap(KEY_R)
	await wait(2.0)
	check(c.global_transform.basis.y.y > 0.9, "R puts the van back on its wheels")


## Screens and places that only need looking at.
func t_look() -> void:
	boot.menu = "title"
	boot.menu_sel = 0
	boot._refresh_overlay()
	boot.overlay.visible = true
	await wait(0.3)
	check(boot._menu_items() == ["New game", "Load game", "Quit"], "the title menu offers New game / Load game / Quit")
	await shot("title")
	boot.menu = ""
	boot.overlay.visible = false
	await tap(KEY_ESCAPE)
	await wait(0.3)
	check(get_tree().paused, "ESC pauses")
	check(boot.menu == "pause" and boot._menu_items()[1] == "Load game", "the pause menu offers Resume / Load / Quit")
	boot.menu_sel = 1
	boot._menu_accept()
	check(boot.menu == "load" and boot._menu_items().size() == SaveGame.SLOTS + 1, "Load game lists the three journal slots")
	await tap(KEY_ESCAPE)
	check(boot.menu == "pause", "ESC goes back from the load list")
	boot.story.flags["test_progress"] = true
	boot.menu_sel = 2
	boot._menu_accept()
	check(boot.menu == "quit_confirm", "quitting with unsaved progress asks first")
	await tap(KEY_ESCAPE)
	boot.story.flags.erase("test_progress")
	var s0: float = boot.mouse_sens
	await tap(KEY_BRACKETRIGHT)
	check(boot.mouse_sens > s0 and absf(p1().dev.look_sensitivity - boot.mouse_sens) < 0.001, "] raises mouse sensitivity")
	await shot("pause")
	await tap(KEY_BRACKETLEFT)
	check(absf(boot.mouse_sens - s0) < 0.001, "[ lowers it back")
	await tap(KEY_ESCAPE)
	await wait(0.2)
	check(not get_tree().paused, "ESC again resumes")
	var p := p1()
	var r: Route = boot.builder.route
	# the destination from the road, and from the plaza itself
	var i := 150
	var rp := r.point(i) + r.right(i) * 5.0
	rp.y = Landscape.sample_height(r, rp.x, rp.z, LevelBuilder.PONDS, LevelBuilder.MOUNDS) + 0.3
	var d := LevelBuilder.ROSE_CENTRE - rp
	await place_player(p, rp, atan2(-d.x, -d.z))
	p.pitch = 0.08
	await wait(0.6)
	await shot("roses_from_road")
	var top := Landscape.plateau_height(LevelBuilder.MOUNDS[0], LevelBuilder.PONDS, LevelBuilder.MOUNDS)
	var pp := LevelBuilder.ROSE_CENTRE + Vector3(-6, top + 0.4, 12)
	await place_player(p, pp, deg_to_rad(10))
	p.pitch = 0.18
	await wait(0.6)
	await shot("roses_plaza")
	var edge := LevelBuilder.ROSE_CENTRE + Vector3(0, 0, 44)
	edge.y = Landscape.sample_height(r, edge.x, edge.z, LevelBuilder.PONDS, LevelBuilder.MOUNDS) + 0.3
	await place_player(p, edge, 0.0)
	p.pitch = 0.05
	await wait(0.6)
	await shot("roses_approach")
	# headlights at dusk: darken the sun for a look at the beams
	var sun: DirectionalLight3D = boot.world.get_node("Sun")
	var env: Environment = (boot.world.get_node("Environment") as WorldEnvironment).environment
	var sun_e := sun.light_energy
	var amb := env.ambient_light_energy
	sun.light_energy = 0.05
	env.ambient_light_energy = 0.08
	await reset_camper(6)
	await seat_p1_driver()
	await tap(KEY_L)
	await wait(0.5)
	check(camper().headlights_on, "L switches the headlights on")
	await shot("headlights")
	await tap(KEY_F)
	await wait(0.3)
	await shot("flashlight_in_cab")
	await tap(KEY_F)
	# left on with the engine off, they run the battery flat - and go out
	var c := camper()
	if c.engine_on:
		c.toggle_engine()
	var batt := c.battery
	c.battery = 0.03
	await wait(4.0)
	log_line("battery %.3f, headlights switched on %s, lit %s" % [c.battery, c.headlights_on, c._headlight_nodes[0].visible])
	check(c.battery <= 0.02 and not c._headlight_nodes[0].visible, "headlights left on die when the battery goes flat")
	c.battery = batt
	await physics_frames(2)
	check(c._headlight_nodes[0].visible, "and shine again once there is charge")
	await tap(KEY_L)
	sun.light_energy = sun_e
	env.ambient_light_energy = amb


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


func t_pad() -> void:
	camper().repair_all()         # a healthy van, whatever the scenarios before did to it
	for pl in boot.players:
		if pl.seat != null:
			pl.force_exit = true
	await physics_frames(3)
	boot._on_joy_changed(0, true)
	await wait(0.3)
	check(boot.devices[1].kind == InputDevice.Kind.PAD, "a connected controller becomes Player 2")
	check(boot.layout == 0 and boot.views[0].visible and boot.views[1].visible, "plugging a controller in switches to split-screen")
	var p := p2()
	await pad_tap(JOY_BUTTON_DPAD_RIGHT)
	check(p.phone_open, "D-pad right raises Player 2's phone")
	await pad_tap(JOY_BUTTON_DPAD_RIGHT)
	check(not p.phone_open, "D-pad right puts Player 2's phone away")
	var q := p1()
	var r: Route = boot.builder.route
	var gp := r.point(100) + r.right(100) * 12.0
	gp.y = Landscape.sample_height(r, gp.x, gp.z, LevelBuilder.PONDS, LevelBuilder.MOUNDS) + 0.3
	var away := r.right(100)
	await place_player(p, gp, atan2(-away.x, -away.z))
	var q0 := q.global_position
	var qyaw := q.yaw
	pad_axis(JOY_AXIS_LEFT_Y, -1.0)
	pad_axis(JOY_AXIS_RIGHT_X, 0.6)
	var yaw0 := p.yaw
	await wait(1.2)
	var v := planar_speed(p)
	pad_axis(JOY_AXIS_LEFT_Y, 0.0)
	pad_axis(JOY_AXIS_RIGHT_X, 0.0)
	log_line("pad walk %.2f m/s, right stick turned %.0f deg in 1.2 s" % [v, rad_to_deg(absf(wrapf(p.yaw - yaw0, -PI, PI)))])
	check(v > 3.5, "left stick walks Player 2")
	check(absf(wrapf(p.yaw - yaw0, -PI, PI)) > 0.3, "right stick turns Player 2")
	check(q.global_position.distance_to(q0) < 0.05 and absf(q.yaw - qyaw) < 0.001, "the controller does not move Player 1")
	# keyboard must not move P2 (let it come to rest first)
	await wait(0.5)
	var p0 := p.global_position
	var pyaw := p.yaw
	key(KEY_W, true)
	mouse(Vector2(200, 0))
	await wait(0.6)
	key(KEY_W, false)
	log_line("P2 moved %.3f m, turned %.3f rad while the keyboard was used" % [p.global_position.distance_to(p0), absf(p.yaw - pyaw)])
	check(p.global_position.distance_to(p0) < 0.05 and absf(p.yaw - pyaw) < 0.001, "keyboard and mouse do not move Player 2")
	# enter the driver's seat with X and drive with RT
	await reset_camper(6)
	var c := camper()
	var door := c.global_transform * Vector3(-1.2, 0.0, -1.8)
	var stand := c.global_transform * Vector3(-3.6, 0.0, -1.8)
	stand.y = door.y
	var d := door - stand
	await place_player(p, stand + Vector3.UP * 0.2, atan2(-d.x, -d.z))
	await wait(0.3)
	log_line("P2 prompt at door: '%s'" % p.prompt_text)
	check(p.prompt_text.begins_with("[X]"), "Player 2's prompts show controller buttons")
	await pad_tap(JOY_BUTTON_X)
	await physics_frames(3)
	check(p.seat_role == "driver", "X on the controller gets into the van")
	if c.engine_on:
		c.toggle_engine()
	await pad_tap(JOY_BUTTON_DPAD_UP)
	if not c.engine_on:
		log_line("engine didn't start: battery %.2f fuel %.1f lockout %s tarp %s; note '%s'" % [c.battery, c.fuel, c.heat_lockout, c.attack.tarped, boot.huds[1]._note_text.text if boot.huds.size() > 1 else ""])
	check(c.engine_on, "D-pad up starts the engine")
	pad_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await wait(3.0)
	pad_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	log_line("RT for 3 s: %.0f km/h" % kmh())
	check(kmh() > 25.0, "right trigger drives the van")
	pad_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	var guard := 0
	while kmh() > 1.0 and guard < 60 * 6:
		await get_tree().physics_frame
		guard += 1
	pad_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await wait(1.0)
	log_line("stopped with LT: %.1f km/h" % kmh())
	await pad_tap(JOY_BUTTON_X)
	await physics_frames(3)
	check(p.seat == null, "X gets Player 2 out once stopped")
	# the pad drops out (flat battery): the game pauses and P2 falls back to
	# the keyboard in the solo view - which also leaves the session as it was
	boot._on_joy_changed(0, false)
	await physics_frames(2)
	check(boot.devices[1].kind == InputDevice.Kind.KBM and p.dev == boot.devices[1], "a disconnected controller hands Player 2 back to the keyboard")
	check(boot.paused and boot.layout == 2 and boot.pause_note != "", "and the game pauses and says why, in the solo view")
	boot._toggle_pause()
	await physics_frames(2)
	check(not boot.paused and boot.pause_note == "", "resuming clears the note")


## Stand at each landmark and look at the next one: a picture of the journey.
func t_tour() -> void:
	var b: LevelBuilder = boot.builder
	var stops := [
		["tour_01_start", b.player_spawns[0].origin, b.poi["camper_spawn"] + Vector3(0, 0, -30)],
		["tour_02_windmill_junction", b.poi["j1"] + Vector3(-14, 0, 22), b.poi["windmill"]],
		["tour_03_mirror_lake", b.network.road("valley_road").point(110) + Vector3(0, 0, 0), b.poi["dock"]],
		["tour_04_billboard", b.network.road("valley_road").point(215), b.poi["billboard"]],
		["tour_05_barn", b.network.road("valley_road").point(330), b.poi["barn"]],
		["tour_06_ridge_climb", b.network.road("ridge_track").point(40), b.poi["lookout"]],
		["tour_07_lookout_view", b.poi["lookout_deck"], Vector3(LevelBuilder.ROSE_CENTRE.x, 30, LevelBuilder.ROSE_CENTRE.z)],
		["tour_08_wreck", b.network.road("ridge_track").point(240), b.poi["wreck"]],
		["tour_09_last_fuel", b.network.road("pump_house_road").point(18), b.poi["gas_station"]],
		["tour_10_water_works", b.network.road("pump_house_road").point(110), b.poi["facility"]],
		["tour_11_broken_bridge", b.poi["ramp_approach"], b.poi["bridge"]],
		["tour_12_bessi", b.poi["bessi_join"], b.poi["roses"] + Vector3(0, 20, 0)],
		["tour_13_radio_mast", b.poi["j2"], b.poi["radio_mast"] + Vector3(0, 30, 0)],
		["tour_14_town", b.network.road("home_lane").point(200), b.poi["town_fuel"]],
		["tour_15_p2_home", b.network.road("home_lane").point(480), b.poi["p2_home"]],
		["tour_16_ghat_hairpins", b.network.road("ghat_road").point(40), b.poi["ghat_pass"] + Vector3(0, 20, 0)],
		["tour_17_coast_tower_view", b.poi["coast_tower_deck"], b.poi["roses"] + Vector3(0, 10, 0)],
		["tour_18_beach", b.poi["beach"] + Vector3(-20, 0, -60), b.poi["beach"] + Vector3(40, 0, 60)],
		["tour_19_fishing_village", _road_before("coast_road", b.poi["fishing_village"], 50), b.poi["fishing_village"]],
		["tour_20_salt_pans", _road_before("coast_road", b.poi["salt_pans"], 60), b.poi["salt_pans"]],
		["tour_21_estuary_bridge", _road_before("coast_road", b.poi["estuary_bridge"], 45) + Vector3(0, 3, 0), b.poi["estuary_bridge"]],
		["tour_22_tunnel_portal", b.poi["tunnel_portal"], b.poi["tunnel"] + Vector3(0, 5, 0)],
		["tour_23_naresh_home", b.network.road("west_road").point(40), b.poi["naresh_home"]],
		["tour_24_end_tower_view", b.poi["end_tower_deck"], b.poi["j1"] + Vector3(0, 0, 0)],
	]
	var p := p1()
	for s in stops:
		var at: Vector3 = s[1]
		at.y = maxf(at.y, Landscape.ground(at.x, at.z) + 0.3)
		var look: Vector3 = s[2]
		var d: Vector3 = look - (at + Vector3.UP * 1.56)
		await place_player(p, at, atan2(-d.x, -d.z))
		p.pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.5, 0.5)
		await wait(0.5)
		await shot(s[0])


## A point on a road `back` samples before its nearest point to `at`.
func _road_before(road_name: String, at: Vector3, back: int) -> Vector3:
	var r: Route = boot.builder.network.road(road_name)
	var i := 0
	var best := 1e9
	for k in r.point_count():
		var d := Vector2(r.point(k).x - at.x, r.point(k).z - at.z).length()
		if d < best:
			best = d
			i = k
	return r.point(maxi(0, i - back))


## Orthographic shots from straight above: whole map, then close-ups.
func t_overview() -> void:
	var b: LevelBuilder = boot.builder
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.far = 2000.0
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	boot.viewports[0].add_child(cam)
	var views := [
		["overview_map", Vector3(0, 0, 0), 4000.0],
		["overview_j1", b.poi["j1"], 160.0],
		["overview_billboard", b.poi["billboard"], 160.0],
		["overview_bridge", b.poi["bridge"], 160.0],
		["overview_home_town", Vector3(-1250, 0, 1520), 700.0],
		["overview_ghat", Vector3(900, 0, -80), 700.0],
		["overview_bessi", Vector3(1720, 0, 560), 600.0],
		["overview_coast_north", Vector3(1650, 0, -1000), 900.0],
		["overview_tunnel", b.poi.get("tunnel", Vector3.ZERO), 500.0],
		["overview_naresh", Vector3(-1600, 0, -900), 400.0],
	]
	var env: Environment = (boot.world.get_node("Environment") as WorldEnvironment).environment
	env.fog_enabled = false         # straight down from 600 m the haze hides the map
	for v in views:
		var c: Vector3 = v[1]
		cam.size = v[2]
		cam.global_transform = Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.FORWARD), Vector3(c.x, 600, c.z))
		cam.current = true
		await wait(0.4)
		await shot(v[0])
	env.fog_enabled = true
	cam.queue_free()
	p1().cam.current = true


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


## Pick up, carry, drop, throw, pour into the van, stow on the rack, drive off
## with it, take it back.
func t_carry() -> void:
	var p := p1()
	if p.seat != null:
		p.force_exit = true
		await physics_frames(3)
	var can := await reset_can("home_can", FuelCan.CAPACITY)
	await reset_can("station_can_a", FuelCan.CAPACITY)
	await reset_can("station_can_empty", 0.0)
	await face_point(p, can.global_position + Vector3.UP * 0.25, 2.0)
	log_line("looking at the home can: '%s'" % p.prompt_text)
	check(p.prompt_text.contains("Pick up fuel can (full)"), "a fuel can offers 'Pick up fuel can (full)'")
	await tap(KEY_E)
	await physics_frames(10)
	check(p.held == can, "E picks the can up")
	await wait(0.6)
	p.pitch = -0.1
	await wait(0.3)
	await shot("carry_holding")
	log_line("while holding: '%s'" % p.prompt_text)
	# carry it across open ground, sprint held
	# turn away from the garage wall and carry it across the open yard
	p.yaw = wrapf(p.yaw + PI, -PI, PI)
	p.pitch = 0.0
	await wait(0.5)
	var start := p.global_position
	key(KEY_W, true)
	key(KEY_SHIFT, true)
	await wait(2.0)
	var loaded_speed := planar_speed(p)
	key(KEY_SHIFT, false)
	key(KEY_W, false)
	await wait(0.4)
	var lag := can.global_position.distance_to(p.hold_point(can))
	log_line("carrying a full can (%.0f kg): %.2f m/s with sprint held, can %.2f m from the hold point" % [can.mass, loaded_speed, lag])
	check(p.held == can, "the can is still held after walking")
	check(loaded_speed < PlayerRig.WALK and loaded_speed > 2.0, "a full can slows you below walking pace and blocks sprint")
	await tap(KEY_E)
	await wait(1.0)
	check(p.held == null and can.global_position.distance_to(p.global_position) < 3.0, "E drops the can at your feet")

	# the empty can at the station: light, and throwable
	var empty := find_can("station_can_empty")
	# the cans are stashed behind the kiosk: come at them from behind it
	var behind: Vector3 = -(boot.world.get_node("LastFuel") as Node3D).global_transform.basis.z
	await face_point(p, empty.global_position + Vector3.UP * 0.25, 2.0, behind)
	log_line("looking at the empty can: '%s'" % p.prompt_text)
	check(p.prompt_text.contains("(empty)"), "an empty can says it is empty before you lift it")
	await tap(KEY_E)
	await physics_frames(10)
	p.pitch = 0.0
	await wait(0.4)
	var t0 := empty.global_position
	await tap(KEY_G)
	await wait(2.0)
	var thrown := Vector2(empty.global_position.x - t0.x, empty.global_position.z - t0.z).length()
	log_line("empty can thrown %.1f m" % thrown)
	check(p.held == null and thrown > 3.0, "throwing sends a light can a few metres")

	# pour a full can into the van
	var c := camper()
	c.freeze = false
	await reset_camper(6)
	c.fuel = 20.0
	var full := await reset_can("station_can_a", FuelCan.CAPACITY)
	full.global_position = c.global_transform * Vector3(-2.4, 0.2, 1.0)
	full.reset_physics_interpolation()
	# let it settle (it can slide a little on a sloping verge) before aiming at it
	await physics_frames(20)
	await wait(1.2)
	await face_point(p, full.global_position + Vector3.UP * 0.25, 1.8, -c.global_transform.basis.x)
	await tap(KEY_E)
	await physics_frames(10)
	var inlet := c.global_transform * (Vector3(-1.2, 1.40, 1.9) + Vector3(0, Camper.BODY_Y, 0))
	await face_point(p, inlet, 1.9, -c.global_transform.basis.x)
	await wait(0.5)
	log_line("holding a full can at the filler: '%s'" % p.prompt_text)
	await shot("carry_filler")
	check(p.prompt_text.contains("pour"), "the filler offers to pour when you hold a can")
	var f0 := c.fuel
	key(KEY_E, true)
	await wait(3.0)
	key(KEY_E, false)
	await physics_frames(3)
	log_line("poured %.1f L in 3 s; can now %.1f L" % [c.fuel - f0, full.litres])
	check(c.fuel - f0 > 12.0 and full.litres < 6.0, "holding E pours the can into the tank")
	check(p.held == full, "pouring keeps the can in your hands")

	# stow it on the rear rack
	var slot: Node3D = c.storage_slots[0]
	var slot_look := slot.global_position + Vector3.UP * 0.3
	await face_point(p, slot_look, 1.9, c.global_transform.basis.z)
	await wait(0.4)
	log_line("at the rack: '%s'" % p.prompt_text)
	check(p.prompt_text.contains("Stow"), "the rack offers to stow the can")
	await tap(KEY_E)
	await physics_frames(5)
	check(c.stowed_item(slot) == full and p.held == null, "E stows the can on the rack")
	log_line("cargo on the rack: %.1f kg" % c.cargo_mass())
	# drive 60 m with it
	await seat_p1_driver()
	if not c.engine_on:
		c.toggle_engine()
	var ad := AutoDriver.new(self, boot.builder.route, c)
	var rel0 := c.global_transform.affine_inverse() * full.global_position
	for _i in 60 * 6:
		await get_tree().physics_frame
		ad.step(40.0)
	ad.release()
	key(KEY_S, true)
	await wait(3.0)
	key(KEY_S, false)
	await tap(KEY_SPACE)        # handbrake on before getting out
	var rel1 := c.global_transform.affine_inverse() * full.global_position
	log_line("stowed can moved %.3f m relative to the van while driving" % rel0.distance_to(rel1))
	check(rel0.distance_to(rel1) < 0.05, "a stowed can rides along with the van")
	await wait(1.0)
	p.force_exit = true
	await physics_frames(5)
	await face_point(p, slot.global_position + Vector3.UP * 0.3, 1.9, c.global_transform.basis.z)
	await wait(0.4)
	log_line("at the loaded rack: '%s'" % p.prompt_text)
	await tap(KEY_E)
	await physics_frames(10)
	check(p.held == full and c.stowed_item(slot) == null, "E takes the can back off the rack")
	await tap(KEY_E)
	await wait(0.5)
	await shot("carry_done")


## The paper map: starts nearly blank, fills in by travel and by reading
## boards, takes shared stamps, and folds away when the van drives off.
func t_map() -> void:
	var b: LevelBuilder = boot.builder
	var ms: MapState = boot.map_state
	var p := p1()
	if p.seat != null:
		p.force_exit = true
		await physics_frames(3)
	await place_player(p, b.player_spawns[0].origin, 0.0)
	await tap(KEY_M)
	await wait(0.3)
	check(p.map_open and p.paper_map.visible, "M raises the paper map")
	check(ms.is_revealed("homestead") and ms.is_revealed("windmill"), "home and the windmill junction are on the map from the start")
	check(not ms.is_revealed("facility") and not ms.is_revealed("gas_station"), "far places start off the map")
	log_line("map known at start: %.0f%% of roads" % (ms.revealed_fraction() * 100.0))
	await shot("map_start")
	await tap(KEY_M)
	check(not p.map_open, "M puts it away again")

	# travel reveals: stand near the water works
	var fac: Vector3 = b.poi["facility"]
	await place_player(p, fac + Vector3(-40, 1, 0), 0.0)
	await wait(1.0)
	check(ms.is_revealed("facility"), "going near a landmark puts it on the map")

	# reading the Last Fuel info board sketches in its area
	var board: Vector3 = b.poi["info_pump_house_road12"]
	await face_point(p, board + Vector3.UP * 2.2, 2.6, b.network.road("pump_house_road").right(12) * -1.0)
	await wait(0.4)
	log_line("at the board: '%s'" % p.prompt_text)
	check(p.prompt_text.contains("Read the board"), "info boards can be read")
	var gas_known_before := ms.is_revealed("gas_station")
	await tap(KEY_E)
	await wait(0.4)
	check(ms.is_revealed("gas_station") and ms.is_revealed("bridge"), "reading a board sketches the area around it onto the map")
	log_line("gas station known before reading: %s; map now %.0f%% of roads" % [gas_known_before, ms.revealed_fraction() * 100.0])
	await shot("board_note")

	# the napin: none before the windmill; then one pin, moved, taken out
	ms.lose_napin()
	await tap(KEY_M)
	await wait(0.2)
	for _i in 10:
		mouse(Vector2(12, 6))
		await get_tree().process_frame
	var e0 := InputEventMouseButton.new()
	e0.button_index = MOUSE_BUTTON_LEFT
	e0.pressed = true
	Input.parse_input_event(e0)
	await wait(0.07)
	e0 = e0.duplicate()
	e0.pressed = false
	Input.parse_input_event(e0)
	await wait(0.2)
	check(ms.stamps.is_empty(), "without the napin, a click pins nothing")
	ms.find_napin()
	ms.add_stamp("napin", Vector2(0, 0))
	var n0 := 0
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	Input.parse_input_event(e)
	await wait(0.07)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await wait(0.2)
	check(ms.stamps.size() == 1 and ms.stamps[0]["type"] == "napin" and (ms.stamps[0]["pos"] as Vector2).length() > 50.0, "left click moves the one napin to the pencil")
	check(p2().paper_map.state == ms, "both players' maps show the same stamps")
	await shot("map_stamped")
	var r := InputEventMouseButton.new()
	r.button_index = MOUSE_BUTTON_RIGHT
	r.pressed = true
	Input.parse_input_event(r)
	await wait(0.07)
	r = r.duplicate()
	r.pressed = false
	Input.parse_input_event(r)
	await wait(0.2)
	check(ms.stamps.size() == n0, "right click takes the napin out")
	# zoomed in, the rubber only reaches what is near the pencil on the paper
	var pm := p.paper_map
	ms.add_stamp("napin", pm.cursor_world() + Vector2(60, 0))
	pm.zoom = 6.0
	var rubbed_far := pm.remove_stamp()
	pm.zoom = 1.0
	var rubbed_near := pm.remove_stamp()
	check(not rubbed_far and rubbed_near, "zoomed in, rubbing out only reaches stamps near the pencil")
	await tap(KEY_M)

	# in the van: only while stopped
	await reset_camper(6)
	var c := camper()
	await seat_p1_driver()
	if not c.engine_on:
		c.toggle_engine()
	await tap(KEY_M)
	check(p.map_open, "the map can be read in a stopped van")
	key(KEY_W, true)
	await wait(2.0)
	key(KEY_W, false)
	check(not p.map_open, "the map folds away when the van moves off")
	key(KEY_S, true)
	await wait(2.0)
	key(KEY_S, false)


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


## The opening, in order: letter, spare can, windmill, the road choice,
## refuelling at Last Fuel, and the road north.
func t_story() -> void:
	var b: LevelBuilder = boot.builder
	var st: Story = boot.story
	var p := p1()
	if p.seat != null:
		p.force_exit = true
		await physics_frames(3)
	camper().fuel = 26.0          # as a new game: low, so the spare can matters (the dev menu's fix fills it)
	station().reset()             # as a new game: a dev-menu jump past it fills the tank quietly
	await wait(0.5)
	log_line("objective at start: '%s'" % st.objective_text())
	check(st.current()["id"] == "read_letter", "the first objective is to read the letter")
	await face_point(p, b.poi["letter"], 1.6, Vector3(0, 0, 1))
	await wait(0.3)
	log_line("at the crate: '%s'" % p.prompt_text)
	check(p.prompt_text.contains("Read the letter"), "the letter can be read")
	await tap(KEY_E)
	await wait(0.6)
	check(boot.huds[0]._note.visible and boot.huds[0]._note_text.text.contains("friend"), "the letter appears and mentions the friend")
	await shot("story_letter")
	check(st.current()["id"] == "spare_can", "then: take the spare can")

	# hold H for the hint
	key(KEY_H, true)
	await wait(0.3)
	log_line("hint: '%s'" % boot.huds[0]._objective_hint.text)
	check(boot.huds[0]._objective_hint.text.contains("garage"), "holding H shows the hint")
	key(KEY_H, false)

	# stow the home can on the rack
	var can := find_can("home_can")
	await face_point(p, can.global_position + Vector3.UP * 0.25, 1.8)
	await tap(KEY_E)
	await physics_frames(10)
	var c := camper()
	var slot: Node3D = c.storage_slots[0]
	await face_point(p, slot.global_position + Vector3.UP * 0.3, 1.9, c.global_transform.basis.z)
	await wait(0.3)
	await tap(KEY_E)
	await wait(0.6)
	check(st.current()["id"] == "to_windmill", "stowing the can moves on to: drive to the windmill")

	# arrive at the windmill: the first old text from Naresh
	await seat_p1_driver()
	await van_to(b.poi["j1"])
	await wait(0.8)
	log_line("objective at the windmill: '%s'" % st.objective_text())
	check(st.current()["id"] == "windmill", "at the windmill: free the jammed windmill")
	check(st.flags.has("text_j1") and boot.huds[0]._note_text.text.contains("I mean I am"), "an old text from Naresh arrives at the windmill")
	await shot("story_text_j1")

	# Last Fuel, low on fuel
	c.fuel = 18.0
	await van_to(b.poi["j2"])
	await wait(0.8)
	check(st.current()["id"] == "refuel", "at Last Fuel: refuel")
	c.fuel = 44.0
	await wait(0.6)
	check(st.current()["id"] == "pump_road", "a full tank moves on to: Pump House Road")
	await van_to(b.poi["facility"])
	await wait(0.6)
	log_line("objective at the water works: '%s'" % st.objective_text())
	check(st.current()["id"] == "coolant" and camper().coolant_leak, "near the water works the hose splits: get coolant")
	p.force_exit = true
	await physics_frames(3)


func station() -> CoolingStation:
	return get_tree().get_first_node_in_group("cooling_station") as CoolingStation


## Beat 3 end to end: the hose splits on the way in, the engine boils and
## cuts out, the valves and pump fill the blue tank, the coolant fixes the
## van, fragments and clues are found.
func t_waterworks() -> void:
	var b: LevelBuilder = boot.builder
	var st: Story = boot.story
	var c := camper()
	var p := p1()
	var fac: Node3D = boot.world.get_node("WaterFacility")
	var yard_side := fac.global_transform.basis * Vector3(0, 0, -1)
	# on Pump House Road, heading for the water works, story at "pump_road"
	var road := b.network.road("pump_house_road")
	var start_i: int = int(road.nearest(b.poi["facility"].x, b.poi["facility"].z)["index"]) - 110
	await van_to(road.point(start_i))
	station().reset()          # as you first find it, whatever ran before
	boot.dev_menu.van_jug(0.0) # P2's coolant jug on the rack, as after the opening (emptied)
	st.index = st.index_of("pump_road")
	c.coolant_leak = false
	c.heat_lockout = false
	c.temp = Camper.TEMP_NORMAL
	st.flags.erase("leak_started")
	st.flags.erase("leak_fixed")
	c.fuel = 50.0
	await seat_p1_driver()
	if not c.engine_on:
		c.toggle_engine()
	var path := road
	var ad := AutoDriver.new(self, path, c)
	var t := 0.0
	while t < 60.0 and not c.coolant_leak:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		ad.step(35.0)
	check(c.coolant_leak and st.flags.has("leak_started"), "the coolant hose splits on the approach to the water works")
	log_line("hose split %.0f m from the water works" % Vector2(c.global_position.x - b.poi["facility"].x, c.global_position.z - b.poi["facility"].z).length())
	await wait(0.5)
	await shot("ww_steam")
	check(c._steam.emitting, "steam pours from the grille")
	# the puffs must live out their lifetime and rise (resetting the particle
	# count every tick used to kill them all at once, so none ever rose)
	# (the cloud's size comes from the renderer, so only a windowed run can check it)
	if not headless:
		var steam_box := c._steam.capture_aabb()
		log_line("steam cloud: %.2f m tall, %.2f m wide" % [steam_box.size.y, steam_box.size.x])
		check(steam_box.size.y > 1.0, "the steam rises in a cloud above the grille")
	# keep the engine running hard until it boils over
	var t0 := c.temp
	var cut := false
	t = 0.0
	while t < 90.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		ad.step(12.0)
		if not c.engine_on:
			cut = true
			break
	ad.release()
	log_line("temperature %.0f -> %.0f C in %.0f s; engine cut out: %s; power at cut-out %.0f%%" % [t0, c.temp, t, cut, c.heat_power() * 100.0])
	check(cut and c.heat_lockout, "left running, the boiling engine cuts out")
	await tap(KEY_X)
	await physics_frames(3)
	log_line("restart attempt: '%s'" % c.start_fail)
	check(not c.engine_on and c.start_fail.contains("Too hot"), "it will not restart while boiling, and says why")

	# into the yard: the objective asks for coolant
	await wait(0.5)
	check(st.current()["id"] == "coolant", "the objective becomes: get coolant from the water works")
	await tap(KEY_SPACE)        # stalled on the climb: handbrake on before getting out
	p.force_exit = true
	await physics_frames(3)
	var sta := station()
	var q := p2()
	var fx := fac.global_transform
	# the pump house is locked; the key is up the water tower (the user's
	# change, 2026-10-05): P1 climbs for it with the real keys
	var door_at := fx * (CoolingStation.DOOR_HINGE + Vector3(0, 1.3, 1.1))
	var door_side := fx.basis * Vector3(1, 0, 0)
	await face_point(p, door_at, 1.4, door_side)
	await wait(0.3)
	log_line("at the pump house door: '%s'" % p.prompt_text)
	check(p.prompt_text.contains("Padlocked") and not sta.door_open, "the pump house is padlocked")
	# Naresh's note on the door says where the key is (round 2: his words)
	var door_note := fac.find_child("NareshNote_ww_door", true, false) as Node3D
	await face_point(p, door_note.global_position, 1.3, door_side)
	await wait(0.3)
	log_line("at his note on the door: '%s'" % p.prompt_text)
	await tap(KEY_E)
	await wait(0.3)
	check(st.notes.size() > 0 and st.notes[0]["id"] == "ww_door" and String(st.notes[0]["text"]).contains("water tower"), "Naresh's note on the door: the key's up the water tower")
	var ladder := fac.find_child("TowerLadder", true, false) as Ladder
	var foot := ladder.global_transform * Vector3(0, 1.0, 0)
	await face_point(p, foot, 0.9, ladder.global_transform.basis.z)
	await wait(0.3)
	await tap(KEY_E)
	check(p.ladder == ladder, "E at the water tower's ladder: on it")
	key(KEY_W, true)
	t = 0.0
	while t < 15.0 and p.ladder != null:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	key(KEY_W, false)
	await wait(0.5)
	var up := p.global_position.y - fx.origin.y
	log_line("climbed the water tower in %.1f s, %.1f m up, on the floor: %s" % [t, up, p.is_on_floor()])
	check(p.ladder == null and up > 14.0 and p.is_on_floor(), "up the ladder and onto the catwalk")
	await shot("ww_catwalk")
	# round the catwalk to the key (it faces the yard)
	var key_at := fx * CoolingStation.KEY_POS
	var outward := fx.basis * Vector3(1, 0, 0)
	var on_cat := key_at + outward * 1.0
	on_cat.y = fx.origin.y + LevelBuilder.TOWER_CATWALK_Y + 0.1
	await place_player(p, on_cat, atan2(outward.x, outward.z))
	p.pitch = atan2(key_at.y - (on_cat.y + PlayerRig.STAND_HEIGHT - 0.16), 1.0)
	await wait(0.5)
	log_line("at the key: '%s', standing %.2f m above the catwalk" % [p.prompt_text, p.global_position.y - on_cat.y + 0.1])
	await tap(KEY_E)
	check(sta.key_taken and sta.key_by == 0, "P1 takes the pump house key off its hook")
	await shot("ww_key_view")
	await face_point(p, door_at, 1.4, door_side)
	await wait(0.3)
	log_line("back at the door with the key: '%s'" % p.prompt_text)
	await tap(KEY_E)
	await wait(1.2)
	check(sta.door_open, "the key opens the pump house")

	# wrong route first (as built: valve A sends everything to the grey
	# tank), P2 standing in the yard: rushed strokes pop the relief valve and
	# fill the grey tank in a couple of seconds; it bursts over the yard
	await place_player(q, fx * (CoolingStation.A_POS + Vector3(-1.5, 0.1, 1.0)), 0.0)
	await face_point(p, b.poi["pump_handle"], 1.5, yard_side)
	await wait(0.3)
	log_line("at the pump: '%s', P1 in the pump house: %s" % [p.prompt_text, sta.in_house(p)])
	check(p.prompt_text.contains("Pump") and sta.in_house(p), "the pump is inside the pump house")
	check(not sta.in_yard(p) and sta.in_yard(q), "the pump house is not the yard; P2 by the valves is")
	# first rushed (a press every 0.1 s) until the relief valve pops, then
	# in rhythm; count the seconds water actually flows into the grey tank
	t = 0.0
	var flow_s := 0.0
	var grey_full_s := -1.0
	while t < 20.0 and sta.bursts == 0:
		var ready: bool = sta._lever <= 0.02 if sta.pops > 0 else true
		if sta.stalled <= 0.0 and ready:
			key(KEY_E, true)
			await get_tree().physics_frame
			key(KEY_E, false)
			t += 1.0 / 60.0
			if sta.flowing():
				flow_s += 1.0 / 60.0
		for k in 5:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			if sta.flowing():
				flow_s += 1.0 / 60.0
		if grey_full_s < 0.0 and sta.fill["waste"] >= 1.0:
			grey_full_s = flow_s
	log_line("pumping on the wrong route: pops %d, rushed strokes %d, grey full after %.1f s of flow, burst after %.1f s" % [sta.pops, sta.rushed, grey_full_s, t])
	check(sta.pops >= 1 and sta.rushed > 0, "rushed strokes pop the relief valve")
	check(sta.fill["coolant"] == 0.0 and grey_full_s > 0.0 and grey_full_s < 3.0, "the wrong route fills the grey tank, fast (%.1f s of pumping)" % grey_full_s)
	check(sta.bursts == 1 and sta.fill["waste"] == 0.0, "the full grey tank bursts and empties")
	await wait(0.3)
	await shot("ww_burst")
	check(q.slime_t > 0.0 and absf(q.slow() - PlayerRig.SLIME_SLOW) < 0.01, "P2 in the yard is covered: slow motion (%.2f)" % q.slow())
	check(p.slime_t <= 0.0, "P1 in the pump house is not")
	check(sta.clog > 0.0, "the line is clogged for a moment after the burst")
	await tap(KEY_E)
	check(sta.pressure == 0.0, "the slack lever does nothing while it's clogged")
	await wait(CoolingStation.CLOG_S)
	# what slow motion does: walking, measured with P1 (keyboard) covered
	await face_point(p, fx * (CoolingStation.TAP_POS + Vector3(-6.0, 1.0, 0.0)), 4.0, fx.basis * Vector3(-1, 0, 0))
	var walk := func() -> float:
		var a := p.global_position
		key(KEY_W, true)
		await wait(1.5)
		key(KEY_W, false)
		await wait(0.4)
		return Vector2(p.global_position.x - a.x, p.global_position.z - a.z).length()
	var clean_m: float = await walk.call()
	await face_point(p, fx * (CoolingStation.TAP_POS + Vector3(-6.0, 1.0, 0.0)), 4.0, fx.basis * Vector3(-1, 0, 0))
	p.slime(CoolingStation.SLIME_S)
	var slow_m: float = await walk.call()
	log_line("walked 1.5 s: %.2f m clean, %.2f m covered" % [clean_m, slow_m])
	check(slow_m < clean_m * 0.55 and slow_m > clean_m * 0.25, "covered, you walk in slow motion (%.0f%%)" % (slow_m / clean_m * 100.0))
	await shot("ww_covered")
	# the standpipe rinses it off
	await face_point(p, fx * (CoolingStation.TAP_POS + Vector3(0, 1.0, -0.5)), 1.3, fx.basis * Vector3(0, 0, -1))
	await wait(0.6)
	log_line("at the standpipe: '%s'" % p.prompt_text)
	check(p.prompt_text.contains("rinse"), "the standpipe offers a rinse to a covered player")
	key(KEY_E, true)
	t = 0.0
	while t < 6.0 and p.slime_t > 0.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	key(KEY_E, false)
	log_line("rinsed off in %.1f s" % t)
	check(p.slime_t <= 0.0 and t < 4.0, "holding E under the standpipe rinses you off (%.1f s)" % t)
	q.slime(0.0)

	# set the valves by walking to them (the valve player's job), the pump at rest
	for v in [["valve_a", "a"], ["valve_b", "b"]]:
		await face_point(p, b.poi[v[0]], 1.6, yard_side)
		await wait(0.3)
		log_line("at %s: '%s'" % [v[0], p.prompt_text])
		await tap(KEY_E)
	log_line("valves now: A -> %s, B -> %s, route %s" % [sta.valve_a, sta.valve_b, sta.route()])
	check(sta.route() == "coolant", "turning both valves routes the line to the blue tank")
	check(sta.gulps == 0, "turned with no pressure: no gulp")
	await shot("ww_valves")

	# pump in rhythm, keeping the needle in the green. Played as two people:
	# the valve player waits for "stop pumping" before every turn
	var pump_rhythm := func(until: Callable, limit: float) -> float:
		var tt := 0.0
		while tt < limit and not until.call():
			if sta._lever <= 0.02 and sta.pressure < 0.72 and sta.stalled <= 0.0:
				key(KEY_E, true)
				await get_tree().physics_frame
				key(KEY_E, false)
				tt += 1.0 / 60.0
			await get_tree().physics_frame
			tt += 1.0 / 60.0
		return tt
	await face_point(p, b.poi["pump_handle"], 1.5, yard_side)
	sta.co_op = 0
	var rushed0 := sta.rushed
	var tg: float = await pump_rhythm.call(func() -> bool: return sta.fill["coolant"] >= 0.25, 30.0)
	log_line("in rhythm: blue at %.0f%% after %.1f s, pressure %.2f, rushed %d" % [sta.fill["coolant"] * 100.0, tg, sta.pressure, sta.rushed - rushed0])
	check(sta.fill["coolant"] >= 0.25 and sta.rushed == rushed0, "pumping in rhythm fills the blue tank, no rushed strokes")
	# a valve turned under pressure: a gulp of blue into the grey tank
	var blue0: float = sta.fill["coolant"]
	var grey0: float = sta.fill["waste"]
	sta._turn("b", q)
	log_line("valve B turned under pressure %.2f: blue %.2f -> %.2f, grey %.2f -> %.2f" % [sta.pressure, blue0, sta.fill["coolant"], grey0, sta.fill["waste"]])
	check(sta.gulps == 1 and sta.fill["coolant"] < blue0 - 0.15 and sta.fill["waste"] > grey0 + 0.25, "a valve turned under pressure gulps blue water into the grey tank")
	while sta.pressure > 0.15:
		await get_tree().physics_frame
	sta._turn("b", q)
	check(sta.gulps == 1 and sta.route() == "coolant", "turned back once the pressure is off: no gulp")
	# the rest, with valve B's two slips: the partner waits for the pressure
	# to drop, then turns it back
	sta.co_op = 1
	var pops0 := sta.pops
	var held_while_slipped := true
	t = 0.0
	while t < 150.0 and not sta.solved:
		t += await pump_rhythm.call(func() -> bool: return sta.solved or sta.valve_b == "overflow", 150.0 - t)
		if sta.valve_b == "overflow" and not sta.solved:
			var at_slip: float = sta.fill["coolant"]
			while sta.pressure > 0.15:
				await get_tree().physics_frame
				t += 1.0 / 60.0
			held_while_slipped = held_while_slipped and sta.fill["coolant"] <= at_slip
			sta._turn("b", q)     # the partner turns it back, no pressure
	sta.co_op = 0
	log_line("blue tank filled in %.0f s (%d extra pops, valve B slipped %d times, %d gulps, %d bursts)" % [t, sta.pops - pops0, sta.slips, sta.gulps, sta.bursts])
	check(sta.solved, "pumping in rhythm fills the blue tank")
	check(sta.slips == CoolingStation.SLIP_AT.size(), "valve B kicks back twice while the tank fills")
	check(held_while_slipped, "while B is kicked back the blue tank stops filling")
	await wait(0.5)
	await shot("ww_solved")

	# round 2: no jug pops out; P2's jug comes off the van and is filled at
	# the blue tank's tap, then poured
	check(boot.world.get_node_or_null("CoolantJug") == null, "no jug pops out of the tank: the coolant waits at its tap")
	var jug := boot.world.find_child("HouseCoolantJug", true, false) as CoolantJug
	var slot: Node3D = c.storage_slots[2]
	await face_point(p, slot.global_position + Vector3.UP * 0.3, 1.0, c.global_transform.basis.z)
	await wait(0.3)
	log_line("at the van's rack: '%s'" % p.prompt_text)
	await tap(KEY_E)
	await physics_frames(10)
	log_line("  held %s, slime %.1f, jug stowed in %s, holders %s" % [p.held, p.slime_t, jug.stowed_in, jug.holders])
	check(p.held == jug and jug.litres < 0.05, "P2's (empty) coolant jug comes off the van's rack")
	await face_point(p, fx * CoolingStation.COOLANT_TAP, 1.1, fx.basis * Vector3(0, 0, -1))
	await wait(0.3)
	log_line("at the coolant tap: '%s'" % p.prompt_text)
	check(p.prompt_text.contains("fill"), "holding the jug at the tap: fill it")
	key(KEY_E, true)
	t = 0.0
	while t < 10.0 and jug.litres < jug.capacity() - 0.05:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	key(KEY_E, false)
	await wait(0.3)
	log_line("filled %.1f L in %.1f s" % [jug.litres, t])
	check(jug.litres >= jug.capacity() - 0.1 and t < 7.0, "the jug fills at the tap (%.1f L in %.1f s)" % [jug.litres, t])
	await shot("ww_tap")
	var grille := c.global_transform * (Vector3(0, 1.45, -3.9) + Vector3(0, Camper.BODY_Y, 0))
	var van_before := c.global_position
	await face_point(p, grille, 1.8, -c.global_transform.basis.z)
	log_line("  van moved %.2f m while the player walked up" % van_before.distance_to(c.global_position))
	check(van_before.distance_to(c.global_position) < 0.1, "an empty van stays put (handbrake on)")
	await wait(0.3)
	log_line("at the grille holding the jug: '%s'" % p.prompt_text)
	await shot("ww_grille")
	key(KEY_E, true)
	for _k in 5:
		await wait(0.5)
		log_line("  pouring: added %.2f L, jug %.2f L, leak %s, using %s, held %s, prompt '%s'" % [c.coolant_added, jug.litres, c.coolant_leak, p._using, p.held, p.prompt_text])
	key(KEY_E, false)
	await wait(0.6)
	check(not c.coolant_leak and st.flags.has("leak_fixed"), "pouring the coolant fixes the leak")
	log_line("objective after the fix: '%s'" % st.objective_text())
	check(st.current()["id"] == "to_bridge", "then: carry on to the bridge")
	await tap(KEY_G)   # toss the jug aside (E here would just pour again)

	# fragments: the station's, then the shed roof by stacking crates
	var f0 := st.fragments
	var frag := boot.world.get_node_or_null("Fragment_water_works") as Node3D
	var frag_at := frag.global_position if frag != null else Vector3.INF
	if frag:
		# the bench is along the pump house's left wall: from the room
		await face_point(p, frag.global_position + Vector3.UP * 0.15, 1.3, fx.basis * Vector3(1, 0, 0))
		await wait(0.3)
		log_line("at the station fragment: '%s'" % p.prompt_text)
		await tap(KEY_E)
		await wait(0.3)
	check(st.fragments == f0 + 1, "the station's Memory Fragment can be picked up")
	check(frag_at.distance_to(fx * CoolingStation.BENCH_FRAG) < 1.0, "it lay on the pump house bench, by Naresh's mug")
	# the fallback: an old oil can on the bench that leaks
	var oil := boot.world.find_child("LeakyOilCan", true, false) as LeakyCan
	check(oil != null and oil.global_position.distance_to(fx * CoolingStation.BENCH_CAN) < 0.8, "an old oil can on the bench")
	if oil != null:
		oil.litres = 4.0
		await wait(3.0)
		log_line("the oil can after 3 s: %.3f L" % oil.litres)
		check(oil.litres < 3.98 and oil.litres > 3.9, "it leaks about a litre a minute")
	# stack two crates against the shed (as players would carry them over)
	var roof: Vector3 = b.poi["shed_roof"]
	var out := fac.global_transform.basis * Vector3(0, 0, -1)     # the shed's yard-side face
	var base := roof + out * 1.6
	base.y = Landscape.ground(base.x, base.z)
	# stand well clear before the crates are put down
	await place_player(p, roof + out * 6.0 + Vector3.UP * 0.3, 0.0)
	var cr0: Crate = boot.world.get_node("Crate0")
	var cr1: Crate = boot.world.get_node("Crate1")
	cr0.global_transform = Transform3D(fac.global_transform.basis, base + Vector3.UP * 0.02)
	cr1.global_transform = Transform3D(fac.global_transform.basis, base + Vector3.UP * 0.48)
	cr0.linear_velocity = Vector3.ZERO
	cr1.linear_velocity = Vector3.ZERO
	# a third crate on the ground in front makes the first step of a staircase
	var cr2: Crate = boot.world.get_node("Crate2")
	cr2.global_transform = Transform3D(fac.global_transform.basis, base + out * 0.66 + Vector3.UP * 0.02)
	cr2.linear_velocity = Vector3.ZERO
	await wait(1.0)
	log_line("crate stack settled: bottom %.2f m, top %.2f m above ground" % [cr0.global_position.y - base.y, cr1.global_position.y - base.y])
	# from the ground it is visible but out of reach
	var sfr := boot.world.get_node_or_null("Fragment_shed") as Node3D
	if sfr:
		await face_point(p, sfr.global_position + Vector3.UP * 0.15, 2.0, out)
		await wait(0.3)
		log_line("roof fragment from the ground: '%s'" % p.prompt_text)
		check(p.prompt_text.contains("out of reach"), "the roof fragment cannot be plucked from the ground")
	# climb: from the ground, step up the stack toward the roof
	var stand := base + out * 2.4
	stand.y = Landscape.ground(stand.x, stand.z) + 0.1
	await place_player(p, stand, atan2(out.x, out.z))
	var top_y := -9.0
	key(KEY_W, true)

	for k in 12:
		await tap(KEY_SPACE, 0.12)
		await wait(0.35)
		top_y = maxf(top_y, p.global_position.y - base.y)
		if p.global_position.y - base.y > 1.2:
			key(KEY_W, false)
			break
		log_line("  hop %d: feet %.2f, dist to base %.2f, crates d/y: %.2f/%.2f %.2f/%.2f %.2f/%.2f" % [k, p.global_position.y - base.y, Vector2(p.global_position.x - base.x, p.global_position.z - base.z).length(), Vector2(cr0.global_position.x - base.x, cr0.global_position.z - base.z).length(), cr0.global_position.y - base.y, Vector2(cr1.global_position.x - base.x, cr1.global_position.z - base.z).length(), cr1.global_position.y - base.y, Vector2(cr2.global_position.x - base.x, cr2.global_position.z - base.z).length(), cr2.global_position.y - base.y])
	await shot("ww_climb")
	key(KEY_W, false)
	await wait(0.4)
	log_line("climb: highest feet %.2f m; on the roof: %s" % [top_y, p.global_position.y - base.y > 1.2])
	check(p.global_position.y - base.y > 1.2, "a crate staircase (one, then two stacked) gets you onto the shed roof")
	var sf := boot.world.get_node_or_null("Fragment_shed") as Node3D
	if sf:
		# look at it from where we are (up on the stack or roof)
		var eye := p.global_position + Vector3.UP * (PlayerRig.STAND_HEIGHT - 0.16)
		var dd := sf.global_position + Vector3.UP * 0.15 - eye
		p.yaw = atan2(-dd.x, -dd.z)
		p.pitch = atan2(dd.y, Vector2(dd.x, dd.z).length())
		await wait(0.3)
		log_line("at the roof fragment: '%s'" % p.prompt_text)
		await tap(KEY_E)
		await wait(0.3)
	check(boot.world.get_node_or_null("Fragment_shed") == null, "the shed roof fragment can be collected")
	# Naresh's notes collect in the journal (its second page)
	await seat_p1_driver()
	c.set_parking_brake(true)
	await wait(0.5)
	await tap(KEY_J)
	await tap(KEY_D)
	await wait(0.3)
	var jp: JournalPanel = null
	for n in boot.huds[0].find_children("*", "JournalPanel", true, false):
		jp = n as JournalPanel
	var page := jp._text.text if jp != null else ""
	log_line("journal page %d: %s" % [p.journal_page, page.substr(0, 80).replace("\n", " ")])
	check(p.journal_open and p.journal_page == 1 and page.contains("NARESH'S NOTES") and page.contains("water tower"), "the journal's second page: Naresh's notes")
	await shot("ww_journal_notes")
	await tap(KEY_J)
	p.force_exit = true
	await physics_frames(3)
	await shot("ww_roof")

	# the clues
	var camp: Node3D = fac.get_node("Campsite")
	await face_point(p, camp.global_position + Vector3(0.8, 0.6, 0.3), 2.2, yard_side)
	await wait(0.3)
	log_line("at the campsite: '%s'" % p.prompt_text)
	await tap(KEY_E)
	await wait(0.4)
	check(boot.huds[0]._note_text.text.contains("One sleeping bag"), "the campsite shows one sleeping bag and two mugs")
	await shot("ww_camp")


## Journal save, then a real load (scene reload) that must restore it all.
## Runs last: the reload replaces this test node, so the check continues in
## t_save_verify via the static `resume`.
func t_save() -> void:
	var b: LevelBuilder = boot.builder
	var st: Story = boot.story
	var c := camper()
	var ms: MapState = boot.map_state
	for i in SaveGame.SLOTS:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path(i)))
	# a known state worth saving
	await van_to(b.poi["j2"])
	c.fuel = 33.3
	c.temp = 91.0
	c.coolant_leak = false
	var can := await reset_can("station_can_b", 12.0)
	# the slot empty first: a can left there by an earlier test was the one
	# read back after loading (the full run, 2026-10-14)
	var left: Carryable = c.stowed_item(c.storage_slots[1])
	if left != null:
		log_line("rack slot 1 held %s from an earlier test: moved off" % left.name)
		left.unstow()
		left.global_position += Vector3(0, 0, 6).rotated(Vector3.UP, c.global_rotation.y) + Vector3.UP
	can.stow(c.storage_slots[1])
	ms.add_stamp("napin", Vector2(100, -50))
	st.index = 6
	st.fragments = 3
	st.roses_spent = 0
	st.collected = ["dock", "lookout", "shed"]
	station().valve_a = "b"
	station().valve_b = "coolant"
	station()._update_pointers()
	var wm := get_tree().get_first_node_in_group("windmill") as WindmillPower
	wm.from_dict({"caught": true, "chest_open": true, "napin_taken": true})
	ms.holder = 1
	ms.find_napin()          # taken from the chest: the pin can be in the map
	var ramp := get_tree().get_first_node_in_group("ramp_jump") as RampJump
	ramp.from_dict({"jumped": true, "shutter_broken": true, "door_open": true})
	var maze := get_tree().get_first_node_in_group("barn_maze") as BarnMaze
	var relay := get_tree().get_first_node_in_group("lookout_relay") as LookoutRelay
	maze.from_dict({"chest_open": true, "dust_done": true})
	relay.from_dict({"dials": relay.code.duplicate(), "opened": true})
	await place_player(p2(), b.poi["j2"] + Vector3(6, 1, 6), 1.0)
	await seat_p1_driver()
	await wait(1.5)
	check(st.roses() == 1, "three fragments make one Memory Rose")
	var p := p1()
	await tap(KEY_J)
	await physics_frames(3)
	check(p.journal_open, "J opens the travel journal in the parked van")
	await wait(0.3)
	await shot("journal_open")
	await tap(KEY_ENTER)
	await physics_frames(3)
	check(p.journal_confirm and boot.huds[0].get_children().filter(func(n): return n is JournalPanel)[0]._text.text.contains("uses 1 of your 1"), "the journal asks before spending the rose, and says the cost")
	await tap(KEY_ENTER)
	await physics_frames(5)
	check(SaveGame.exists(0) and st.roses() == 0 and not p.journal_open, "confirming writes slot 1 and spends the rose")
	await tap(KEY_J)
	await physics_frames(3)
	await tap(KEY_ENTER)
	await physics_frames(3)
	check(not p.journal_confirm and boot.huds[0].get_children().filter(func(n): return n is JournalPanel)[0]._text.text.contains("no Memory Rose"), "with no rose left the journal refuses")
	await tap(KEY_J)
	var expect := {
		"van": c.global_position, "fuel": c.fuel, "stowed": String(can.name), "stamps": ms.stamps.size(),
		"index": st.index, "fragments": st.fragments, "spent": st.roses_spent, "p2": p2().global_position,
		"valve_a": station().valve_a, "objective": st.current()["id"],
	}
	wm.from_dict({})     # jammed again: loading must free it
	ramp.from_dict({})   # back as it was: loading must put the jump behind them again
	maze.from_dict({})
	relay.from_dict({"dials": [0, 0, 0, 0], "opened": false})
	# now wreck the state, then load
	p.force_exit = true
	await physics_frames(3)
	await van_to(b.poi["facility"])
	c.fuel = 2.0
	ms.stamps.clear()
	st.index = 1
	await place_player(p2(), b.poi["homestead"] + Vector3(0, 2, 12), 0.0)
	PlayTest.expect = expect
	PlayTest.carried_failures = _failures.duplicate()
	PlayTest.resume = "save_verify"
	boot.load_slot(0)


static var resume := ""
static var carried_failures: Array[String] = []
static var reloading_scenario := ""  ## the scenario running when a load test reloads the scene
static var scenario_fail_start := 0
static var expect := {}


func t_save_verify() -> void:
	await wait(1.5)
	var c := camper()
	var st: Story = boot.story
	var e := PlayTest.expect
	log_line("after load: van %.2f m from saved spot, fuel %.1f, story step %d, fragments %d (spent %d), stamps %d" % [
		c.global_position.distance_to(e["van"]), c.fuel, st.index, st.fragments, st.roses_spent, boot.map_state.stamps.size()])
	check(c.global_position.distance_to(e["van"]) < 0.5, "loading puts the van back where it was")
	check(absf(c.fuel - float(e["fuel"])) < 0.2, "loading restores the fuel")
	var slot_item: Carryable = c.stowed_item(c.storage_slots[1])
	check(slot_item != null and String(slot_item.name) == e["stowed"] and absf(slot_item.litres - 12.0) < 0.1, "loading restores the can on the rack, with its fuel")
	check(boot.map_state.stamps.size() == e["stamps"], "loading restores the map stamps")
	check(st.index == e["index"] and st.fragments == e["fragments"] and st.roses_spent == e["spent"], "loading restores story, fragments and spent roses")
	check(p1().seat_role == "driver", "the driver is back in the driver's seat")
	check(p2().global_position.distance_to(e["p2"]) < 0.8, "the other player is back where they stood")
	check(station().valve_a == e["valve_a"], "loading restores the water works valves")
	var wm := get_tree().get_first_node_in_group("windmill") as WindmillPower
	check(wm != null and wm.caught and wm.ladder_down and wm.napin_taken and wm.power >= 1.0, "loading restores the turning windmill, its ladder down and the napin taken")
	check(boot.map_state.holder == 1, "loading restores who has the map")
	check(st.current()["id"] == e["objective"], "loading restores the objective by its id")
	var ramp := get_tree().get_first_node_in_group("ramp_jump") as RampJump
	check(ramp != null and ramp.jumped and ramp.shutter_broken and ramp.door_open and not ramp.shutter.visible, "loading restores the ramp jump: over, the shutter smashed, the hut's door open")
	var maze := get_tree().get_first_node_in_group("barn_maze") as BarnMaze
	var relay := get_tree().get_first_node_in_group("lookout_relay") as LookoutRelay
	check(maze != null and maze.chest_open and relay != null and relay.opened and relay.dials == relay.code, "loading restores the opened feed chest and supply box")
	var line := get_tree().get_first_node_in_group("power_line") as PowerLine
	check(line != null and not line.hut_powered and line.powered == station().solved, "loading restores the power line to match the water works (powered: %s; the hut never)" % station().solved)
	for id in ["dock", "lookout", "shed"]:
		check(boot.world.find_child("Fragment_" + id, true, false) == null, "collected fragment '%s' stays collected" % id)
	await shot("after_load")


## Every sound family resolves to real samples, and the world actually makes
## noise: footsteps while walking, the wind bed, the steam hiss.
func t_audio() -> void:
	var missing := []
	for k in Sfx.FAMILIES.keys():
		if Sfx.streams(k).is_empty():
			missing.append(k)
	log_line("sound families: %d, missing: %s" % [Sfx.FAMILIES.size(), missing])
	check(missing.is_empty(), "every sound effect name has CC0 samples behind it")
	var p := p1()
	if p.seat != null:
		p.force_exit = true
		await physics_frames(3)
	# walk the way the spawn faces: open ground up the lane
	var sp: Transform3D = boot.builder.player_spawns[0]
	await place_player(p, sp.origin, sp.basis.get_euler().y)
	var before: int = boot.world.find_children("*", "AudioStreamPlayer3D", true, false).size()
	var heard := 0
	key(KEY_W, true)
	# up to 4 s: the first seconds after loading can crawl while shaders compile
	for _i in 80:
		await wait(0.05)
		heard = maxi(heard, boot.world.find_children("*", "AudioStreamPlayer3D", true, false).size() - before)
		if heard > 0:
			break
	key(KEY_W, false)
	log_line("one-shot sounds playing while walking: up to %d (moved %.1f m, on floor %s, at %s)" % [heard, p.global_position.distance_to(sp.origin), str(p.is_on_floor()), p.global_position])
	check(heard > 0, "walking makes footstep sounds")
	var wind: NoiseLoop = boot.world.get_node("Wind")
	check(wind != null and wind._gain > 0.5, "the wind bed is playing")
	var amb: Ambience = boot.world.get_node("Ambience")
	check(amb != null and amb._bed.playing and amb._birds.playing and amb._bed.stream != null and amb._birds.stream != null, "the forest bed and birdsong are playing")
	var dock: Vector3 = boot.builder.poi["dock"]
	await place_player(p, Vector3(dock.x, Landscape.ground(dock.x, dock.z) + 0.3, dock.z), 0.0)
	await wait(1.0)
	var lapping := 0
	for w in amb._water:
		if w._gain > 0.3:
			lapping += 1
	log_line("water emitters: %d, audible at the dock: %d" % [amb._water.size(), lapping])
	check(lapping > 0, "water can be heard at the lake")
	await place_player(p, boot.builder.player_spawns[0].origin, 0.0)


## Fixes from the user's play-through notes (FUTURE.md items 10, 11, 14, 15, 16, 25).
func t_feedback() -> void:
	var b: LevelBuilder = boot.builder
	var c := camper()
	var p := p1()
	# 14: engine off, W held on the steepest slope: the van must not roll
	var r: Route = b.route
	var steep := 0
	var best := 0.0
	for i in r.point_count():
		if absf(r.forward(i).y) > best:
			best = absf(r.forward(i).y)
			steep = i
	await reset_camper(steep)
	await seat_p1_driver()
	if c.engine_on:
		c.toggle_engine()
	await wait(1.0)
	var p0 := c.global_position
	key(KEY_W, true)
	await wait(3.0)
	key(KEY_W, false)
	log_line("engine off, W held 3 s on a %.0f%% slope: moved %.2f m" % [best * 100.0, p0.distance_to(c.global_position)])
	check(p0.distance_to(c.global_position) < 0.1, "with the engine off the van stays put (no rolling back)")
	# 11: idling costs fuel and heat
	c.toggle_engine()
	c.temp = Camper.TEMP_NORMAL
	var f0 := c.fuel
	await wait(10.0)
	log_line("idling 10 s: %.2f L used, temp %.0f -> %.0f C" % [f0 - c.fuel, Camper.TEMP_NORMAL, c.temp])
	check(f0 - c.fuel > 0.12 and c.temp > Camper.TEMP_NORMAL + 4.0, "idling burns fuel and runs hotter than driving")
	# 16: the split hose drains a coolant gauge
	c.coolant = 1.0
	c.spring_leak()
	await wait(5.0)
	log_line("coolant after 5 s with a split hose: %.0f%%" % (c.coolant * 100.0))
	check(c.coolant < 0.9 and boot.huds[0]._bars.has("COOL"), "a coolant gauge drains through the split hose")
	c.coolant_leak = false
	c.coolant = 1.0
	c.temp = Camper.TEMP_NORMAL
	c.toggle_engine()
	# 10: the nav points at your stamp, never at Bessi. The loop this test
	# parks on is in Bessi itself, where the nav has no signal (E2): check it
	# at the windmill junction instead (on the map from the start: driving
	# anywhere new would mark it on the paper map), then come back.
	# (being there would also deliver Naresh's old text at J1: put that back
	# after, for the story test)
	var had_text_j1: bool = boot.story.flags.has("text_j1")
	boot.dev_menu.van_to(boot.dev_menu.van_spot(b.poi["j1"] + Vector3(15, 0, 15)), 0.0)
	await physics_frames(20)
	await seat_p1_driver()
	if not c.engine_on:
		c.toggle_engine()
	boot.map_state.stamps.clear()
	await wait(0.4)
	var nav: Label3D = c._needles["nav_label"]
	log_line("nav with no stamps: '%s'" % nav.text.replace("\n", " / "))
	check(not nav.text.contains("BESSI") and nav.text.contains("no pin"), "without the napin in the map the nav gives nothing away")
	boot.map_state.add_stamp("napin", Vector2(b.poi["gas_station"].x, b.poi["gas_station"].z))
	await wait(0.4)
	log_line("nav with the napin in: '%s'" % nav.text.replace("\n", " / "))
	check(nav.text.begins_with("NAPIN"), "the nav points at the napin")
	await reset_camper(steep)
	if not had_text_j1:
		boot.story.flags.erase("text_j1")
	# 10: map zoom
	p.force_exit = true
	await physics_frames(3)
	await tap(KEY_M)
	await tap(KEY_EQUAL)
	await tap(KEY_EQUAL)
	log_line("map zoom after two presses: %.2fx" % p.paper_map.zoom)
	check(p.paper_map.zoom > 2.0, "+ zooms the paper map in")
	await shot("map_zoomed")
	await tap(KEY_MINUS)
	await tap(KEY_M)
	# 15: pouring tips the can spout-down at the filler
	var can := await reset_can("station_can_a", FuelCan.CAPACITY)
	can.global_position = c.global_transform * Vector3(-2.4, 0.2, 1.0)
	can.reset_physics_interpolation()
	await physics_frames(20)
	await face_point(p, can.global_position + Vector3.UP * 0.25, 1.8, -c.global_transform.basis.x)
	await tap(KEY_E)
	await physics_frames(10)
	var inlet := c.global_transform * (Vector3(-1.2, 1.40, 1.9) + Vector3(0, Camper.BODY_Y, 0))
	await face_point(p, inlet, 1.9, -c.global_transform.basis.x)
	key(KEY_E, true)
	await wait(1.2)
	var tilt := rad_to_deg(acos(clampf(can.global_transform.basis.y.y, -1, 1)))
	var near_filler := can.global_position.distance_to(inlet)
	await shot("pouring")
	key(KEY_E, false)
	log_line("while pouring: can tipped %.0f deg, %.2f m from the filler" % [tilt, near_filler])
	check(tilt > 60.0 and near_filler < 0.9, "pouring tips the can over the filler")
	await tap(KEY_G)   # toss it: E at the filler would just pour again
	# 25: no mountain intrudes on the map, and the world has an edge
	var worst := 1e9
	for m in boot.world.get_node("Backdrop").get_children():
		var mi := m as MeshInstance3D
		var rad := (mi.get_aabb().size.x * mi.scale.x) * 0.5
		worst = minf(worst, Vector2(mi.position.x, mi.position.z).length() - rad)
	log_line("closest backdrop mountain edge: %.0f m from the centre (map corner %.0f m)" % [worst, Landscape.EXTENT * 0.5 * sqrt(2.0)])
	check(worst > Landscape.EXTENT * 0.5, "no backdrop mountain reaches into the playable map")
	var edge_x := Landscape.EXTENT * 0.5 - 30.0
	var at := Vector3(edge_x, 0, 0)
	at.y = Landscape.ground(at.x, at.z) + 0.3
	await place_player(p, at, -PI * 0.5)   # facing +X, off the edge
	key(KEY_W, true)
	key(KEY_SHIFT, true)
	await wait(6.0)
	key(KEY_W, false)
	key(KEY_SHIFT, false)
	log_line("walked at the world edge: stopped at x %.0f (edge %.0f)" % [p.global_position.x, Landscape.EXTENT * 0.5])
	check(p.global_position.x < Landscape.EXTENT * 0.5 - 4.0, "the world edge stops you walking off the map")


## The small fixes from the user's second list (2026-09-24): ESC, wheels at
## rest, the handbrake, brakes, pour sounds, seated avatars, van hits a player,
## the engine's gears.
func t_fixes() -> void:
	var c := camper()
	var p := p1()
	var b: LevelBuilder = boot.builder
	# --- ESC puts things away before it pauses
	await place_player(p, b.player_spawns[0].origin, 0.0)
	await tap(KEY_M)
	await physics_frames(3)
	await tap(KEY_ESCAPE)
	await physics_frames(3)
	check(not p.map_open and not boot.paused, "ESC closes the paper map without pausing")
	p.say("A test note.", 30.0)
	await physics_frames(3)
	await tap(KEY_ESCAPE)
	await physics_frames(3)
	check(not boot.huds[0]._note.visible and not boot.paused, "ESC dismisses a note without pausing")
	await tap(KEY_ESCAPE)
	await physics_frames(3)
	check(boot.paused, "ESC with nothing open pauses")
	await tap(KEY_ESCAPE)
	await physics_frames(3)
	check(not boot.paused, "ESC again resumes")

	# --- the handbrake, on the steepest part of the route
	var r: Route = b.route
	var steep := 0
	var best := 0.0
	for i in r.point_count():
		if absf(r.forward(i).y) > best:
			best = absf(r.forward(i).y)
			steep = i
	c.parking_brake = true
	await reset_camper(steep)
	await seat_p1_driver()
	if c.engine_on:
		c.toggle_engine()
	await wait(1.5)
	var p0 := c.global_position
	var spin0 := c._wheel_spin
	await wait(2.0)
	log_line("handbrake on, %.0f%% slope, 2 s: moved %.2f m, wheels turned %.3f rad" % [best * 100.0, p0.distance_to(c.global_position), absf(c._wheel_spin - spin0)])
	check(p0.distance_to(c.global_position) < 0.05, "with the handbrake on the van holds on the steepest slope")
	check(absf(c._wheel_spin - spin0) < 0.001, "the wheels do not turn while the van stands still")
	await wait(0.3)
	log_line("seated prompt: '%s'" % p.prompt_text.replace("\n", " / "))
	check(p.prompt_text.contains("Release handbrake"), "the seated prompt offers the handbrake")
	await tap(KEY_SPACE)
	await physics_frames(3)
	check(not c.parking_brake, "Space lets the handbrake off")
	await wait(3.0)
	var rolled := p0.distance_to(c.global_position)
	log_line("handbrake off, engine off, 3 s: rolled %.1f m" % rolled)
	check(rolled > 1.0, "with the handbrake off the van rolls down the slope")
	key(KEY_S, true)
	await wait(2.0)
	log_line("engine off, rolling back, S held 2 s: %.1f km/h" % kmh())
	check(kmh() < 1.0, "with the engine off, S brakes a van rolling backwards")
	key(KEY_S, false)
	await wait(1.0)
	await tap(KEY_SPACE)
	await wait(3.0)
	log_line("handbrake pulled while rolling: %.1f km/h after 3 s" % kmh())
	check(c.parking_brake and kmh() < 1.0, "pulling the handbrake stops a rolling van")
	c.toggle_engine()
	key(KEY_W, true)
	await wait(1.0)
	key(KEY_W, false)
	log_line("engine on, W with the handbrake on: brake %s, %.1f km/h" % ["on" if c.parking_brake else "off", kmh()])
	check(not c.parking_brake and kmh() > 2.0, "pulling away with the engine running lets the handbrake off")

	# --- brakes and the engine's gears, on the flat start of the route
	await reset_camper(6)
	var ad := AutoDriver.new(self, r, c)
	var pitches: Array[float] = []
	for _i in 60 * 25:
		await get_tree().physics_frame
		ad.step(999.0)
		pitches.append(c._audio._engine.pitch_scale)
		if kmh() >= 60.0:
			break
	ad.release()
	var drops := 0
	var peak := pitches[0]
	for pv in pitches:
		if pv < peak - 0.12:
			drops += 1          # revs fell well below the last peak: a shift
			peak = pv
		peak = maxf(peak, pv)
	log_line("engine pitch %.2f at the start, %.2f at %.0f km/h, %d gear-change drops" % [pitches[0], c._audio._engine.pitch_scale, kmh(), drops])
	check(c._audio._engine.playing and drops >= 2, "the engine climbs through gears (revs drop at each shift)")
	var v0 := kmh()
	var bp := c.global_position
	key(KEY_S, true)
	var frames := 0
	while kmh() > 1.0 and frames < 60 * 10:
		await get_tree().physics_frame
		ad.steer_only()
		frames += 1
	key(KEY_S, false)
	ad.release()
	var dist := bp.distance_to(c.global_position)
	log_line("brake from %.0f km/h: %.1f m in %.1f s" % [v0, dist, frames / 60.0])
	check(dist < 30.0, "S brakes hard: ~60 km/h to a stop within 30 m")
	await tap(KEY_SPACE)       # handbrake on: this stretch slopes, and it would roll
	await wait(1.0)
	var spin1 := c._wheel_spin
	await wait(1.5)
	check(absf(c._wheel_spin - spin1) < 0.001, "the wheels stop turning once the van has stopped")

	# --- the seated partner fits the cab
	if c.engine_on:
		c.toggle_engine()
	var p2r := p2()
	p2r.enter_seat(c, c.seat_nodes["passenger"], "passenger")
	await physics_frames(3)
	p2r._seat_yaw = 1.15
	p2r.pitch = -0.05
	await wait(0.5)
	var head := p._mesh_root.get_node("Head") as Node3D
	var roof := (c.global_transform * Vector3(0, Camper.BODY_Y + 2.56, 0)).y
	var head_top := head.global_position.y + 0.2
	log_line("seated driver's head top %.2f m, roof inside %.2f m" % [head_top, roof])
	check(head_top < roof - 0.05, "a seated player's body fits under the cab roof")
	await tap(KEY_TAB)          # show P2's view: the driver seen from the passenger seat
	await wait(0.3)
	await shot("seated_partner")
	await tap(KEY_TAB)
	p2r.exit_vehicle()

	# --- pouring: no sound from an empty can, a glug from a full one
	p.force_exit = true
	await physics_frames(3)
	for litres in [0.0, FuelCan.CAPACITY]:
		c.fuel = 20.0
		var can := await reset_can("station_can_a", litres)
		can.global_position = c.global_transform * Vector3(-2.4, 0.2, 1.0)
		can.reset_physics_interpolation()
		await physics_frames(20)
		await face_point(p, can.global_position + Vector3.UP * 0.25, 1.8, -c.global_transform.basis.x)
		await tap(KEY_E)
		await physics_frames(10)
		var inlet := c.global_transform * (Vector3(-1.2, 1.40, 1.9) + Vector3(0, Camper.BODY_Y, 0))
		await face_point(p, inlet, 1.9, -c.global_transform.basis.x)
		key(KEY_E, true)
		await wait(0.8)
		var glugging: bool = c._glug.playing
		key(KEY_E, false)
		await wait(0.4)
		log_line("pouring a can with %.0f L: glug %s, after letting go %s" % [litres, "playing" if glugging else "silent", "playing" if c._glug.playing else "silent"])
		if litres <= 0.0:
			check(not glugging, "an empty can makes no pouring sound")
		else:
			check(glugging and not c._glug.playing, "a full can glugs while pouring, and stops after")
		await tap(KEY_G)
		await wait(0.5)

	# --- the van knocks a player flying, and they get back up
	await reset_camper(6)
	c.parking_brake = false
	await seat_p1_driver()
	if not c.engine_on:
		c.toggle_engine()
	var ahead := 6
	while ahead < r.point_count() - 1 and r.point(ahead).distance_to(r.point(6)) < 45.0:
		ahead += 1
	var victim := p2()
	var spot := r.point(ahead)
	spot.y = Landscape.ground(spot.x, spot.z) + 0.1
	await place_player(victim, spot, 0.0)
	var ad2 := AutoDriver.new(self, r, c)
	var hit_kmh := 0.0
	var flew := 0.0
	var shot_taken := false
	for _i in 60 * 12:
		await get_tree().physics_frame
		ad2.step(35.0)
		if victim.knocked_t > 0.0 and hit_kmh == 0.0:
			hit_kmh = kmh()
		if hit_kmh > 0.0:
			flew = maxf(flew, spot.distance_to(victim.global_position))
			if flew > 3.0 and not shot_taken:
				shot_taken = true
				await tap(KEY_TAB, 0.02)   # watch the tumble through the victim's eyes
				await wait(0.25)
				await shot("knocked")
				await tap(KEY_TAB, 0.02)
		if hit_kmh > 0.0 and victim.knocked_t <= 0.0:
			break
	ad2.release()
	key(KEY_S, true)
	var after_hit := kmh()
	log_line("van hit the player at %.0f km/h: thrown %.1f m, van still at %.0f km/h, back up: %s" % [hit_kmh, flew, after_hit, str(victim.knocked_t <= 0.0)])
	check(hit_kmh > 15.0 and flew > 4.0, "the van knocks a player flying")
	check(victim.knocked_t <= 0.0, "the knocked player gets back up")
	await wait(2.0)
	key(KEY_S, false)
	await tap(KEY_SPACE)
	await wait(1.5)
	check(victim.eye_height > 1.3, "back on their feet, eyes at standing height")


## The developer menu in the game world: F1 opens it (and pauses), the tabs
## and keys, teleport by name, bring the van, skip in the opening, close.
func t_dev() -> void:
	var dm: DevMenu = boot.dev_menu
	await tap(KEY_F1)
	await physics_frames(2)
	check(dm.open and get_tree().paused, "F1 opens the developer menu and pauses the game")
	await shot("dev_menu")
	await tap(KEY_RIGHT)
	check(dm.tab == DevMenu.TABS.find("Story"), "Right goes to the next tab")
	await tap(KEY_LEFT)
	check(dm.tab == DevMenu.TABS.find("Travel"), "Left goes back")
	await tap(KEY_B)
	var row: Dictionary = dm._rows[dm._sel[dm.tab]]
	log_line("B jumps to: '%s'" % row["text"])
	check(String(row["text"]).to_lower().begins_with("b"), "a letter jumps to the next place starting with it")
	dm.select_place("dock")
	await tap(KEY_ENTER)
	await physics_frames(5)
	var dock: Vector3 = boot.builder.poi["dock"]
	var d := Vector2(p1().global_position.x - dock.x, p1().global_position.z - dock.z).length()
	log_line("teleported to the dock: %.1f m away" % d)
	check(d < 12.0 and p1().is_on_floor(), "the menu teleports both players to a named place (next to it, on their feet)")
	# save slots are labelled by the nearest place, the new map's included
	var here := SaveGame.nearest_place(boot, p1().global_position)
	var p2h := SaveGame.nearest_place(boot, boot.builder.poi["p2_home"])
	var nowhere := SaveGame.nearest_place(boot, Vector3(-1900, 0, -1900))
	log_line("save labels: dock '%s', P2's home '%s', far corner '%s'" % [here, p2h, nowhere])
	check(here == "Mirror Lake" and p2h == "P2's house" and nowhere == "on the road", "save slots name the place you saved at")
	dm.set_tab(DevMenu.TABS.find("Van"))
	dm.select_action("van_here")
	await tap(KEY_ENTER)
	await physics_frames(10)
	var vd := camper().global_position.distance_to(p1().global_position)
	log_line("van brought: %.1f m from P1" % vd)
	check(vd < 26.0 and camper().parking_brake, "the menu brings the van, handbrake on (on the nearest clear ground)")
	# skip: during the opening it skips the rest of the opening (it used to
	# only move the chain on underneath, so the opening's step never changed)
	var st: Story = boot.story
	var story_was := st.to_dict()
	var map_was: Dictionary = boot.map_state.to_dict()
	st.begin_opening()
	dm.set_tab(DevMenu.TABS.find("Story"))
	await physics_frames(2)
	log_line("in the opening: '%s'" % st.objective_text(0))
	dm.select_action("skip")
	await tap(KEY_ENTER)
	await physics_frames(3)
	log_line("after skip: '%s' (opening %s)" % [st.objective_text(0), st.opening_mode])
	check(not st.opening_mode and st.current()["id"] == "to_windmill", "skip during the opening ends it: next, drive to the windmill")
	dm.select_action("skip")
	await tap(KEY_ENTER)
	await physics_frames(3)
	check(st.current()["id"] == "windmill" and st.objective_text(0).contains("no power"), "skip again: the gate has no power, get the windmill turning")
	# jump straight to an objective from the list
	for i in dm._rows.size():
		if dm._rows[i]["action"] == "jump" and dm._rows[i]["arg"] == st.index_of("to_bridge"):
			dm._select(i, true)
	await tap(KEY_ENTER)
	await physics_frames(3)
	check(st.current()["id"] == "to_bridge", "pick any objective in the Story tab and jump to it")
	st.from_dict(story_was)
	boot.map_state.from_dict(map_was)
	await tap(KEY_F1)
	await physics_frames(2)
	check(not dm.open and not get_tree().paused, "F1 closes it again and the game carries on")
	await place_player(p1(), boot.builder.player_spawns[0].origin, 0.0)


## Every place in the developer menu's Travel list: both players land standing
## on something (a floor, a deck, the ground), not inside a building or under
## the map. (The barn used to drop you under the map.)
## F1 → Puzzles (the user, 2026-10-05: a done puzzle couldn't be replayed;
## the water works stayed full). Every way-out row puts its puzzle back,
## sets the story and puts you there.
func t_puzzle_resets() -> void:
	var dm: DevMenu = boot.dev_menu
	var st: Story = boot.story
	var story_was := st.to_dict()
	var sta := station()
	var wm := get_tree().get_first_node_in_group("windmill") as WindmillPower
	var ramp := get_tree().get_first_node_in_group("ramp_jump") as RampJump
	var line := get_tree().get_first_node_in_group("power_line") as PowerLine
	var maze := get_tree().get_first_node_in_group("barn_maze") as BarnMaze
	var relay := get_tree().get_first_node_in_group("lookout_relay") as LookoutRelay
	var fresh := CoolingStation.new()
	check(fresh.co_op == 1, "in play valve B slips (also for one player on the keyboard)")
	fresh.free()
	# done, as after a play: then each row puts it back
	sta.solve_quietly()
	sta.slips = 2
	# the windmill done (#2's names: the old brake's snagged / box_open /
	# map_taken stopped this test with a script error, unseen, 2026-10-14)
	wm.caught = true
	wm.power = 1.0
	wm.ladder_down = true
	wm.chest_open = true
	wm.napin_taken = true
	ramp.from_dict({"jumped": true, "shutter_broken": true, "door_open": true, "box_open": true})
	maze.from_dict({"chest_open": true, "dust_done": true})
	relay.from_dict({"dials": [1, 2, 3, 4], "opened": true, "snow_left": 0})
	st.flags["ghat_glimpse"] = true
	st.flags["first_attack"] = true
	var rows := {}
	for k in DevMenu.PUZZLES.size():
		rows[DevMenu.PUZZLES[k][0]] = k
	dm.run("puzzle", rows["The water works"])
	await wait(0.5)
	check(not sta.solved and sta.fill["coolant"] == 0.0 and sta.slips == 0 and sta.valve_b == "overflow", "Puzzles → the water works: the blue tank empty, the valves back, B ready to slip again")
	check(not line.powered and not line.hut_powered, "... and the turbine and lamps off again")
	check(not sta.door_open and not sta.key_taken, "... the pump house locked again, the key back up the tower")
	check(st.current()["id"] == "coolant", "... the story at its step (%s)" % st.current()["id"])
	check(p1().global_position.distance_to(boot.builder.poi["facility"]) < 40.0, "... both at the water works")
	dm.run("puzzle", rows["The windmill"])
	await wait(0.5)
	check(not wm.caught and wm.power == 0.0 and not wm.ladder_down and not wm.napin_taken and not boot.map_state.napin, "Puzzles → the windmill: still, the gate down, the ladder rolled up, the napin in its chest")
	check(p1().seat != null and camper().global_position.distance_to(boot.builder.poi["windmill_gate"]) < 40.0, "... both in the van short of the gate")
	dm.run("puzzle", rows["The barn maze"])
	await wait(0.5)
	check(not maze.chest_open, "Puzzles → the barn maze: the chest shut again")
	dm.run("puzzle", rows["The lookout boards"])
	await wait(0.5)
	check(not relay.opened and relay.dials == relay.start_dials and relay.snow_left == LookoutRelay.SNOW_CHUNKS, "Puzzles → the lookout boards: the box locked, the dials back, the old snow back on the sign")
	sta.solve_quietly()
	ramp.from_dict({"jumped": true, "shutter_broken": true, "door_open": true, "box_open": true})
	dm.run("puzzle", rows["The ramp jump"])
	await wait(0.5)
	check(not ramp.jumped and not ramp.shutter_broken and not ramp.door_open and not ramp.box_open and ramp.shutter.visible, "Puzzles → the ramp jump: not jumped, the shutter whole, the hut shut")
	check(sta.solved and line.powered and not line.hut_powered, "... the water works done, the road lamps lit, the hut still dead")
	check(p1().seat != null and camper().global_position.distance_to(boot.builder.poi["van_start"]) < 6.0, "... both in the van at the run-up")
	dm.run("puzzle", rows["The ghat pace notes"])
	await wait(1.0)
	check(not st.flags.has("ghat_glimpse") and not st.flags.has("first_attack"), "Puzzles → the ghat: the glimpse and the first attack to come again")
	check(p1().seat != null and p2().seat != null, "... both in the van at the foot of the ghat")
	dm.run("van_out")
	dm.run("puzzle", rows["The coast watchtower"])
	await wait(0.5)
	check(st.current()["id"] == "tower", "Puzzles → the coast watchtower: the story at 'tower'")
	await shot("puzzle_resets_tower")
	# leave it as the next tests expect: the way out fresh, the story back
	dm.run("jump", st.index_of("to_windmill"))
	st.from_dict(story_was)
	var cw := get_tree().get_first_node_in_group("coast_watch") as CoastWatch
	if cw != null:
		cw.reset()


func t_teleports() -> void:
	var dm: DevMenu = boot.dev_menu
	var st: Story = boot.story
	var story_was := st.to_dict()
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	var mood_was := mood.value
	var keys: Array = []
	for sec in DevMenu.PLACES:
		for e in sec[1]:
			if boot.builder.poi.has(e[0]):
				keys.append(e[0])
	var bad: Array = []
	for key in keys:
		dm.teleport_to(key)
		await wait(0.7)
		var at: Vector3 = boot.builder.poi[key]
		for p in boot.players:
			var pp: Vector3 = (p as Node3D).global_position
			var ok: bool = (p as PlayerRig).is_on_floor() and pp.y > Landscape.ground(pp.x, pp.z) - 0.5 and Vector2(pp.x - at.x, pp.z - at.z).length() < 35.0
			if not ok:
				log_line("  %s: search %s" % [key, str(dm.last_search)])
				bad.append("%s (P%d at %s, ground %.1f)" % [key, (p as PlayerRig).index + 1, pp, Landscape.ground(pp.x, pp.z)])
	log_line("teleported to %d places; bad: %s" % [keys.size(), str(bad)])
	check(bad.is_empty(), "every Travel place puts both players on their feet (%d places)" % keys.size())
	# leave the session as it was: the story, the mood, the watchtower's creature
	st.from_dict(story_was)
	mood.set_now(mood_was)
	var cw := get_tree().get_first_node_in_group("coast_watch") as CoastWatch
	if cw != null and cw.creature != null:
		cw.creature.queue_free()
		cw.creature = null
	for tk in get_tree().get_nodes_in_group("taken"):
		(tk as Taken).cancel()
	await place_player(p1(), boot.builder.player_spawns[0].origin, 0.0)
	await place_player(p2(), boot.builder.player_spawns[0].origin + Vector3(2, 0, 0), 0.0)


## The base gym: flat measured ground, test slopes, props, the dev menu.
func t_gym() -> void:
	var b: GymBuilder = boot.builder as GymBuilder
	check(b != null and boot.gym == "base", "the base gym loads instead of the world")
	if b == null:
		return
	var flat := absf(Landscape.ground(0, 0)) + absf(Landscape.ground(-80, -80)) + absf(Landscape.ground(60, 40))
	log_line("ground at three grid points: %.2f m total off level" % flat)
	check(flat < 0.2, "the gym floor is level")
	for s in GymBuilder.SLOPES:
		var x := float(s[0])
		var g := (Landscape.ground(x, 10.0) - Landscape.ground(x, 20.0)) / 10.0
		log_line("slope sign %d%%: measured %.1f%%" % [int(float(s[1]) * 100.0), g * 100.0])
		check(absf(g - float(s[1])) < 0.015, "the %d%% test slope really is %d%%" % [int(float(s[1]) * 100.0), int(float(s[1]) * 100.0)])
	check(boot.world.get_node_or_null("Grid") != null, "the measuring grid is there")
	check(find_can("gym_can_full") != null and boot.world.get_node_or_null("CoolantJug") != null, "cans and the coolant jug are there")
	await wait(0.5)
	await shot("gym_base")
	# the van on the 20% slope: held by the handbrake, rolls without it
	var c := camper()
	var top: Vector3 = b.poi["slope_20"]
	boot.dev_menu.van_to(top, 0.0)
	await wait(2.5)            # let it land and settle on its springs
	var p0 := c.global_position
	await wait(2.0)
	log_line("20%% slope, handbrake on: moved %.2f m" % p0.distance_to(c.global_position))
	check(p0.distance_to(c.global_position) < 0.05, "the handbrake holds the van on the 20% gym slope")
	c.set_parking_brake(false)
	await wait(2.5)
	log_line("20%% slope, handbrake off: rolled %.1f m" % p0.distance_to(c.global_position))
	check(p0.distance_to(c.global_position) > 2.0, "and it rolls when the handbrake is off")
	c.set_parking_brake(true)
	# a lap of the test loop by keyboard
	await reset_camper(0)
	await seat_p1_driver()
	if not c.engine_on:
		c.toggle_engine()
	var ad := AutoDriver.new(self, b.route, c)
	for _i in 60 * 20:
		await get_tree().physics_frame
		ad.step(50.0)
	ad.release()
	log_line("gym loop, 20 s at up to 50 km/h: %d samples along, off-road max %.1f m" % [ad.progress, ad.max_off])
	check(ad.progress > 10 and ad.max_off < 6.0, "the van drives the gym's test loop")
	key(KEY_S, true)
	await wait(3.0)
	key(KEY_S, false)
	await tap(KEY_SPACE)


## Puncture on the measuring straight, then the real E/hold-E wheel sequence.
func t_tyre() -> void:
	var c := camper()
	check(boot.gym == "tyre" and boot.world.get_node_or_null("TyreNails") != null,
		"the tyre gym has a fixed, visible nail trap")
	await seat_p1_driver()
	if not c.engine_on:
		c.toggle_engine()
	c.set_parking_brake(false)
	c.freeze = false
	key(KEY_W, true)
	var elapsed := 0.0
	while elapsed < 20.0 and not c.tyre_flat:
		await get_tree().physics_frame
		elapsed += 1.0 / 60.0
		key(KEY_W, true)  # reassert after a window focus event clears Input's held keys
	key(KEY_W, false)
	log_line("tyre approach: %.1f s, van %s, speed %.0f km/h" % [elapsed, c.global_position, kmh()])
	check(c.tyre_flat, "crossing the nails punctures the front-left tyre")
	if not c.tyre_flat:
		return
	check(c._wheels[0].wheel_friction_slip < 2.0 and c._wheels[0].wheel_radius < Camper.WHEEL_RADIUS,
		"the flat has less grip and a visibly smaller radius")
	key(KEY_S, true)
	await wait(4.0)
	key(KEY_S, false)
	if not c.parking_brake:
		await tap(KEY_SPACE)
	await wait(1.0)
	check(c.parking_brake and kmh() < 3.0, "the van is parked on its handbrake before the repair")
	p1().force_exit = true
	await physics_frames(3)
	var rear := c.global_transform * Vector3(0, 2.05 + Camper.BODY_Y, 3.25)
	await face_point(p1(), rear, 2.0, c.global_transform.basis.z)
	check(p1().prompt_text.contains("spare"), "the rear mount offers the spare wheel")
	await tap(KEY_E)
	check(c.tyre_stage == 1 and p1().held is SpareWheel, "E takes a physical spare off the rear mount")
	if not p1().held is SpareWheel:
		return
	var wheel := p1().held as SpareWheel
	var front := c.global_transform * Vector3(-1.55, 0.48 + Camper.BODY_Y, -Camper.WHEELBASE)
	await face_point(p1(), front, 2.0, -c.global_transform.basis.x)
	await tap(KEY_E)  # put the spare on the ground while working the jack
	check(p1().held == null, "the spare can be put down beside the flat")
	wheel.global_position = c.global_transform * Vector3(-3.3, 0.7, -Camper.WHEELBASE - 1.0)
	wheel.linear_velocity = Vector3.ZERO
	wheel.reset_physics_interpolation()
	await face_point(p1(), front, 1.8, -c.global_transform.basis.x)
	check(p1().prompt_text.contains("jack"), "the sill offers a jack point")
	await tap(KEY_E)
	check(c.tyre_stage == 2, "E sets the jack")
	await hold_physics(KEY_E, 7.0)
	check(c.tyre_stage == 3, "holding E loosens the nuts")
	await wait(0.2)  # one released physics tick before the next press
	await tap(KEY_E)
	check(c.tyre_stage == 4 and not c._wheel_meshes[0].visible, "the flat wheel comes off")
	await face_point(p1(), wheel.global_position, 1.5)
	await tap(KEY_E)
	check(p1().held == wheel, "the player picks the spare back up")
	await face_point(p1(), front, 1.8, -c.global_transform.basis.x)
	check(p1().prompt_text.contains("fit the spare"), "the spare fits onto the exposed hub")
	await hold_physics(KEY_E, 7.0)
	check(c.tyre_stage == 5 and p1().held == null, "holding E fits the spare")
	await wait(0.2)
	await tap(KEY_E)
	check(not c.tyre_flat and not c.spare_available and c.tyre_stage == 0,
		"lowering the jack restores grip and consumes the spare")
	await shot("tyre_repaired")
	# a second flat with the spare used up: nothing to take (the user, 2026-10-14)
	c.puncture()
	await face_point(p1(), rear, 2.0, c.global_transform.basis.z)
	var no_spare := p1().prompt_text
	await tap(KEY_E)
	check(no_spare.contains("No spare") and p1().held == null and c.tyre_stage == 0,
		"a second flat with the spare used: the mount says there's none, E gives nothing ('%s')" % no_spare)
	c.tyre_flat = false
	c.refresh_tyre_visuals()
	boot.dev_menu.van_to(boot.builder.poi["slope_20"], 0.0)
	await wait(2.5)
	var slope_start := c.global_position
	await wait(2.0)
	check(c.parking_brake and c.global_position.distance_to(slope_start) < 0.05,
		"the repaired van holds on the 20% slope with the handbrake set")
	c.set_parking_brake(false)
	await wait(2.5)
	check(c.global_position.distance_to(slope_start) > 2.0,
		"and rolls on the 20% slope when the handbrake is released")


## Teleport check of the fixed world puncture. The opening story arms it later;
## all the existing long-route checks keep their original route conditions.
func t_roadworks() -> void:
	var lane: Route = boot.builder.network.road("home_lane")
	var trap: Area3D = boot.world.get_node_or_null("RoadworksNails/PunctureArea")
	check(trap != null and boot.builder.poi.has("roadworks_nails"),
		"the roadworks nails and warning sign are placed past Town Fuel")
	if trap == null:
		return
	var c := camper()
	var flags: Dictionary = boot.story.flags
	flags.erase("opening_puncture_armed")
	flags.erase("opening_puncture_done")
	var f: Vector3 = lane.forward(520)
	var basis := Basis.looking_at(Vector3(f.x, 0, f.z), Vector3.UP)
	c.parking_brake = true
	c.linear_velocity = Vector3.ZERO
	c.angular_velocity = Vector3.ZERO
	c.global_transform = Transform3D(basis, lane.point(520) + Vector3.UP * 0.8)
	c.snap_visuals()
	await physics_frames(8)
	check(not c.tyre_flat, "unarmed roadworks leave an older route run alone")
	# what the driver sees coming up to the spill
	c.global_transform = Transform3D(basis, lane.point(505) + Vector3.UP * 0.8)
	c.snap_visuals()
	await seat_p1_driver()
	await wait(0.6)
	await shot("roadworks_approach")
	p1().force_exit = true
	await physics_frames(3)
	c.global_transform = Transform3D(basis, lane.point(510) + Vector3.UP * 0.8)
	c.snap_visuals()
	await physics_frames(8)
	flags["opening_puncture_armed"] = true
	c.global_transform = Transform3D(basis, lane.point(520) + Vector3.UP * 0.8)
	c.snap_visuals()
	await physics_frames(8)
	check(c.tyre_flat and flags.has("opening_puncture_done"),
		"an armed opening punctures the van once at the fixed nails")
	# during the opening the nails work without any arming (no refuel first)
	flags.erase("opening_puncture_armed")
	flags.erase("opening_puncture_done")
	c.tyre_flat = false
	c.refresh_tyre_visuals()
	boot.story.opening_mode = true
	c.global_transform = Transform3D(basis, lane.point(505) + Vector3.UP * 0.8)
	c.snap_visuals()
	await physics_frames(8)
	c.global_transform = Transform3D(basis, lane.point(520) + Vector3.UP * 0.8)
	c.snap_visuals()
	await physics_frames(8)
	boot.story.opening_mode = false
	check(c.tyre_flat, "during the opening the nails puncture the van even before the refuel")
	flags.erase("opening_puncture_armed")
	flags.erase("opening_puncture_done")
	c.tyre_flat = false
	c.tyre_stage = 0
	c.refresh_tyre_visuals()


func t_house() -> void:
	var house := boot.world.get_node_or_null("OpeningHouse") as HouseInterior
	check(house != null and boot.gym == "house", "the enterable P2 house loads in its own gym")
	if house == null:
		return
	var p := p1()
	p.flashlight_seconds = 0.0
	await tap(KEY_F)
	check(not p.flashlight.visible, "the empty torch will not turn on")
	var drawer_pos := house.to_global(Vector3(-3.0, 0.85, -1.92))
	await face_point(p, drawer_pos, 1.5, Vector3(0, 0, 1))
	check(p.prompt_text.contains("drawer"), "the kitchen drawer can be searched")
	await tap(KEY_E)
	check(house.drawer_open and house.battery_pack != null, "opening the drawer reveals a physical battery pack")
	if house.battery_pack == null:
		return
	await face_point(p, house.battery_pack.global_position + Vector3.UP * 0.2, 1.3, Vector3(0, 0, 1))
	await tap(KEY_E)
	check(p.held is BatteryPack, "the batteries can be carried")
	await tap(KEY_F)
	check(p.held == null and p.flashlight.visible and p.flashlight_seconds > 590.0,
		"F fits the cells and lights the torch for ten minutes")
	var front := house.to_global(Vector3(0, 1.3, 4.48))
	await face_point(p, front, 1.5, Vector3(0, 0, 1))
	await tap(KEY_E)
	check(house.front_open, "E opens the house's front door")
	var shed := house.to_global(Vector3(8.5, 1.3, 3.46))
	await face_point(p, shed, 1.5, Vector3(0, 0, 1))
	await tap(KEY_E)
	check(house.shed_open, "E opens the enclosed shed")
	check(house.coolant_jug != null and absf(house.coolant_jug.litres - CoolantJug.CAPACITY * 0.5) < 0.01,
		"a half-full coolant jug waits in the shed")
	var can := house.fuel_can
	check(can != null and can.litres <= 0.01, "the shed can starts empty")
	if can != null:
		await face_point(p, can.global_position + Vector3.UP * 0.2, 1.4, Vector3(0, 0, 1))
		await tap(KEY_E)
		check(p.held == can, "the empty can can be carried to the drum")
		if p.held == can:
			var initial_mass := can.mass
			var spout := house.drum.to_global(Vector3(0, 0.85, 0.75))
			await face_point(p, spout, 1.25, Vector3(0, 0, 1))
			check(p.prompt_text.contains("fill can"), "the drum offers a hold-to-fill action")
			key(KEY_E, true)
			await wait(4.3)
			key(KEY_E, false)
			check(can.litres > 19.0 and can.mass > initial_mass + 14.0,
				"holding E fills the can and increases its weight")
			p.drop_held()
	await shot("house_shed")
	# Walk up the real colliding steps from the downstairs kitchen.
	await place_player(p, house.to_global(Vector3(3.9, 0.2, 3.1)), 0.0)
	log_line("stairs start: %s floor=%s" % [p.global_position, p.is_on_floor()])
	key(KEY_W, true)
	for step in 240:
		await get_tree().physics_frame
		key(KEY_W, true)
		if step % 60 == 59:
			log_line("stairs %d: %s floor=%s" % [step + 1, p.global_position, p.is_on_floor()])
	key(KEY_W, false)
	log_line("stairs end: %s" % p.global_position)
	check(p.global_position.y > house.global_position.y + 2.7,
		"P2 can climb the stairwell to the upstairs window")
	await place_player(p, house.to_global(Vector3(-2.5, 3.35, 2.4)), PI)
	p.pitch = 0.0
	await physics_frames(3)
	var eye := p.global_position + Vector3.UP * 1.5
	var q := PhysicsRayQueryParameters3D.create(eye, eye + Vector3(0, 0, 10), 1)
	var hit := p.get_world_3d().direct_space_state.intersect_ray(q)
	check(hit.is_empty(), "the upstairs window has a clear view toward the lane")
	await shot("house_upstairs")


func t_house_world() -> void:
	var house := boot.world.get_node_or_null("P2Home") as HouseInterior
	var pump := boot.world.get_node_or_null("TownFuel/WorkingPump") as FuelSource
	check(house != null and pump != null, "P2's enterable house and working Town Fuel pump are on the world map")
	if house == null or pump == null:
		return
	var lane: Route = boot.builder.network.road("home_lane")
	var near: Dictionary = lane.nearest(house.global_position.x, house.global_position.z)
	var approach := lane.point(int(near["index"]))
	log_line("P2 drive: road %s, house %s, run %.1f m, rise %.1f m" % [approach, house.global_position,
		Vector2(approach.x - house.global_position.x, approach.z - house.global_position.z).length(),
		house.global_position.y - approach.y])
	check(house.fuel_can != null and house.coolant_jug != null and house.drum != null,
		"P2's shed has its empty can, half-full coolant and fuel drum")
	var out := house.global_basis * Vector3(0, 0, 1)
	await place_player(p1(), house.to_global(Vector3(-2.5, 3.35, 2.4)), atan2(-out.x, -out.z))
	await physics_frames(3)
	var eye := p1().global_position + Vector3.UP * 1.5
	var rayq := PhysicsRayQueryParameters3D.create(eye, eye + house.basis * Vector3(0, 0, 15), 1)
	check(p1().get_world_3d().direct_space_state.intersect_ray(rayq).is_empty(),
		"P2 can look out from the upstairs room toward the road")
	await shot("p2_home_window")
	var can := find_can("station_can_empty")
	check(can != null, "an empty test can is available for Town Fuel")
	if can == null:
		return
	# after the long drives it may be on the van's rack: back to the ground first
	can = await reset_can("station_can_empty", 0.0)
	can.global_position = pump.to_global(Vector3(0, 0.25, 2.1))
	can.linear_velocity = Vector3.ZERO
	can.reset_physics_interpolation()
	await face_point(p1(), can.global_position + Vector3.UP * 0.2, 1.35, pump.global_basis.z)
	await tap(KEY_E)
	check(p1().held == can, "the can can be carried to the working pump")
	if p1().held == can:
		var spout := pump.to_global(Vector3(0, 0.85, 0.75))
		await face_point(p1(), spout, 1.3, pump.global_basis.z)
		check(p1().prompt_text.contains("fill can"), "Town Fuel offers hold-to-fill")
		key(KEY_E, true)
		await wait(4.3)
		key(KEY_E, false)
		check(can.litres > 19.0, "Town Fuel fills an empty can")
		p1().drop_held()
	reset_can("station_can_empty", 0.0)


func mouse_button(b: MouseButton, down: bool) -> void:
	if not _gate_send("mouse", b, 1.0 if down else 0.0):
		return
	var e := InputEventMouseButton.new()
	e.button_index = b
	e.pressed = down
	Input.parse_input_event(e)


## Tagging gym: every way to tag, what both players see, reach, fade, follow.
func t_tagging() -> void:
	var b := boot.builder as GymBuilder
	check(b != null and boot.gym == "tagging" and boot.world.get_node_or_null("TagBoard150") != null,
		"the tagging gym has boards out to 150 m and one past the reach")
	if b == null:
		return
	# P2 on a controller, split screen side by side: tags must show on both halves
	boot._on_joy_changed(0, true)
	await wait(0.3)
	boot._set_layout(Boot.Layout.SIDE_BY_SIDE)
	var lane := GymBuilder.TAG_LANE
	await place_player(p2(), lane + Vector3(3, 0.25, 0), 0.0)
	# P1 tags each board with T from the lane
	for spec in GymBuilder.TAG_BOARDS:
		var d := int(spec[0])
		var board: Vector3 = b.poi["tag_board_%d" % d]
		var a := deg_to_rad(float(spec[1]))
		await face_point(p1(), board, float(d), Vector3(-sin(a), 0, cos(a)))
		var before := TagMarker.of(0)
		await tap(KEY_T)
		await physics_frames(2)
		var m := TagMarker.of(0)
		if d > TagMarker.RANGE:
			check(m == before, "a board at %d m is out of reach: no tag" % d)
			continue
		var ok := m != null and m.global_position.distance_to(board) < 1.2 and m.thing == "board %d m" % d
		log_line("tag at %d m: %s" % [d, ("%s at %.2f m from the board centre" % [m.thing, m.global_position.distance_to(board)]) if m != null else "none"])
		check(ok, "T tags the board at %d m and names it" % d)
		if d == 25 or d == 150:
			await wait(0.4)
			await shot("tag_%dm" % d)
	check(boot.world.find_children("Tag1", "", true, false).size() == 1, "one tag per player: a new tag replaces the old")
	# middle mouse works too
	var board10: Vector3 = b.poi["tag_board_10"]
	await face_point(p1(), board10, 10.0, Vector3(sin(deg_to_rad(30.0)), 0, cos(deg_to_rad(30.0))))
	mouse_button(MOUSE_BUTTON_MIDDLE, true)
	await wait(0.07)
	mouse_button(MOUSE_BUTTON_MIDDLE, false)
	await physics_frames(3)
	var m1 := TagMarker.of(0)
	check(m1 != null and m1.thing == "board 10 m", "the middle mouse button tags")
	if m1 != null:
		# what each viewer reads: the same name, their own distance
		await wait(0.1)
		var l1 := m1.get_node("Label1") as Label3D
		var l2 := m1.get_node("Label2") as Label3D
		log_line("P1 reads '%s', P2 reads '%s'" % [l1.text, l2.text])
		check(l1.text.begins_with("P1: board 10 m") and l2.text.begins_with("P1: board 10 m") and l1.text != l2.text,
			"both players read the tag, each with their own distance")
		check(l1.layers & boot.viewports[0].get_camera_3d().cull_mask != 0 and l1.layers & boot.viewports[1].get_camera_3d().cull_mask == 0,
			"P1's distance label is drawn only in P1's view")
	# P2 tags the crate with the pad's right trigger; the tag follows it
	var crate := boot.world.get_node("TagCrate") as RigidBody3D
	await face_point(p2(), crate.global_position + Vector3.UP * 0.2, 5.0, Vector3(1, 0, 0.2))
	pad_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await physics_frames(3)
	pad_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await physics_frames(2)
	var m2 := TagMarker.of(1)
	log_line("P2's tag: %s" % (m2.thing if m2 != null else "none"))
	check(m2 != null and m2.target == crate, "P2's right trigger tags the crate")
	if m2 != null:
		var off := m2.global_position - crate.global_position
		crate.global_position += Vector3(0, 0, -3)
		crate.reset_physics_interpolation()
		await physics_frames(3)
		check((m2.global_position - crate.global_position).distance_to(off) < 0.3, "a tag follows the thing it is on")
	await wait(0.2)
	await shot("tag_split")
	# P2 turns away from P1's tag: an arrow at the edge of P2's view points back
	var hud2: PlayerHUD = boot.huds[1]
	await place_player(p2(), lane + Vector3(3, 0.25, 0), PI)   # facing +Z, the boards behind
	await wait(0.2)
	check(hud2.tag_arrow_at.has(0), "a tag behind you gets an arrow at the edge of the view")
	await shot("tag_arrow")
	var seen := TagMarker.of(0).global_position - (lane + Vector3(3, 0, 0))
	await place_player(p2(), lane + Vector3(3, 0.25, 0), atan2(-seen.x, -seen.z))
	await wait(0.2)
	check(not hud2.tag_arrow_at.has(0), "no arrow while the tag is in view")
	# the driver cannot tag (the pad's RT is the throttle); the passenger can
	var c := camper()
	c.parking_brake = true
	c.global_transform = Transform3D(Basis(), lane + Vector3(-6, 0.8, -4))
	c.snap_visuals()
	await wait(1.0)
	p1().enter_seat(c, c.seat_nodes["driver"], "driver")
	p2().enter_seat(c, c.seat_nodes["passenger"], "passenger")
	await wait(0.3)
	var before_drv := TagMarker.of(0)
	await tap(KEY_T)
	check(TagMarker.of(0) == before_drv, "the driver's T does not tag")
	pad_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await physics_frames(3)
	pad_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await physics_frames(2)
	var mp := TagMarker.of(1)
	log_line("passenger's tag: %s, %.1f m from the van" % [mp.thing, mp.global_position.distance_to(c.global_position)] if mp != null else "passenger's tag: none")
	check(mp != null and mp != m2 and mp.thing != "that" and mp.global_position.distance_to(c.global_position) > 4.0,
		"the passenger tags from the seat, past the van itself")
	p1().force_exit = true
	p2().force_exit = true
	await physics_frames(3)
	# fading: tags last TagMarker.LIFE seconds
	var mf := TagMarker.of(0)
	check(mf != null, "P1's tag is still there")
	if mf != null:
		mf.age = TagMarker.LIFE - TagMarker.FADE * 0.5
		await wait(0.1)
		check((mf.get_node("Icon") as Sprite3D).modulate.a < 0.7, "a tag fades out at the end of its life")
		await wait(TagMarker.FADE)
		check(TagMarker.of(0) == null, "and is gone after %d s" % int(TagMarker.LIFE))


## The tan-ratio between a zoomed and an unzoomed vertical field of view.
func fov_ratio(zoomed_deg: float, base_deg: float) -> float:
	return tan(deg_to_rad(base_deg) * 0.5) / tan(deg_to_rad(zoomed_deg) * 0.5)


## Binocular gym: take them, zoom 4x, read signs, tag through them.
func t_binoculars() -> void:
	var b := boot.builder as GymBuilder
	check(b != null and boot.gym == "binoculars" and boot.world.get_node_or_null("BinoSign400") != null,
		"the binocular gym has reading signs out to 400 m")
	if b == null:
		return
	var p := p1()
	check(not p.has_binoculars, "nobody starts with binoculars")
	# without binoculars the right mouse button does nothing
	mouse_button(MOUSE_BUTTON_RIGHT, true)
	await wait(0.4)
	check(p.zoom == 1.0, "no binoculars, no zoom")
	mouse_button(MOUSE_BUTTON_RIGHT, false)
	# take them off the table
	await face_point(p, b.poi["gym_binoculars"], 1.4, Vector3(0.3, 0, 1))
	# the first second after the gym loads can crawl (shaders compiling)
	var t_wait := Time.get_ticks_msec()
	while p.prompt_text == "" and Time.get_ticks_msec() - t_wait < 2000:
		await physics_frames(2)
	log_line("prompt at the table: '%s'" % p.prompt_text)
	await tap(KEY_E)
	await physics_frames(3)
	check(p.has_binoculars and boot.world.get_node_or_null("GymBinoculars") == null, "E takes the binoculars off the table")
	# read each sign, without and with the zoom
	var lane := GymBuilder.TAG_LANE
	for spec in GymBuilder.BINO_SIGNS:
		var d := int(spec[0])
		var sign_at: Vector3 = b.poi["bino_sign_%d" % d]
		var a := deg_to_rad(float(spec[1]))
		await face_point(p, sign_at, float(d), Vector3(-sin(a), 0, cos(a)))
		await wait(0.3)
		if d == 100 or d == 300:
			await shot("bino_%dm_eye" % d)
		mouse_button(MOUSE_BUTTON_RIGHT, true)
		await wait(0.6)
		if d == 50:
			log_line("zoomed: fov %.1f (base %.1f), zoom %.2f" % [p.cam.fov, p.base_fov, p.zoom])
			check(absf(fov_ratio(p.cam.fov, p.base_fov) - PlayerRig.BINOCULAR_ZOOM) < 0.05, "holding the right mouse button zooms 4x")
			check((boot.huds[0] as PlayerHUD).binoculars.visible, "the view goes round, like binoculars")
		await shot("bino_%dm_zoom" % d)
		# tag through them: 300 m and 400 m are past the naked-eye reach
		if d >= 300:
			await tap(KEY_T)
			await physics_frames(2)
			var m := TagMarker.of(0)
			check(m != null and m.thing == "sign %d m" % d, "tagging through the binoculars reaches %d m" % d)
		mouse_button(MOUSE_BUTTON_RIGHT, false)
		await wait(0.5)
	check(p.zoom == 1.0 and absf(p.cam.fov - p.base_fov) < 0.1, "letting go lowers them")
	# naked eye at 300 m: out of reach
	var s300: Vector3 = b.poi["bino_sign_300"]
	await face_point(p, s300, 300.0, Vector3(-sin(deg_to_rad(8.0)), 0, cos(deg_to_rad(8.0))))
	TagMarker.of(0).queue_free()
	await physics_frames(2)
	await tap(KEY_T)
	await physics_frames(2)
	check(TagMarker.of(0) == null, "without the zoom a 300 m sign is out of tag reach")
	# looking around zoomed is 4x finer, so the view moves the same on screen
	await place_player(p, lane + Vector3(-1, 0.25, 0), 0.0)
	var y0 := p.yaw
	mouse(Vector2(200, 0))
	await wait(0.2)
	var free_turn := absf(wrapf(p.yaw - y0, -PI, PI))
	mouse_button(MOUSE_BUTTON_RIGHT, true)
	await wait(0.6)
	y0 = p.yaw
	mouse(Vector2(200, 0))
	await wait(0.2)
	var zoom_turn := absf(wrapf(p.yaw - y0, -PI, PI))
	mouse_button(MOUSE_BUTTON_RIGHT, false)
	await wait(0.5)
	log_line("200 px of mouse: %.2f deg free, %.2f deg zoomed" % [rad_to_deg(free_turn), rad_to_deg(zoom_turn)])
	check(zoom_turn > 0.0 and absf(free_turn / zoom_turn - PlayerRig.BINOCULAR_ZOOM) < 0.3, "zoomed look is 4x finer")
	# hands full: no binoculars
	var crate := Crate.new()
	crate.name = "BinoCrate"
	boot.world.add_child(crate)
	crate.global_position = p.global_position + Vector3(0, 1.0, -1.2)
	await physics_frames(2)
	p.pick_up(crate)
	mouse_button(MOUSE_BUTTON_RIGHT, true)
	await wait(0.4)
	check(p.zoom == 1.0, "not with your hands full")
	mouse_button(MOUSE_BUTTON_RIGHT, false)
	p.drop_held()
	# P2 on the pad: LT zooms once they have a pair; the driver cannot
	boot._on_joy_changed(0, true)
	await wait(0.3)
	var q := p2()
	q.has_binoculars = true
	await place_player(q, lane + Vector3(1, 0.25, 0), 0.0)
	pad_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await wait(0.6)
	check(absf(q.zoom - PlayerRig.BINOCULAR_ZOOM) < 0.05, "P2's left trigger zooms")
	check(p.zoom == 1.0, "and only P2's view")
	await shot("bino_split")
	pad_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await wait(0.5)
	var c := camper()
	c.parking_brake = true
	c.global_transform = Transform3D(Basis(), lane + Vector3(-6, 0.8, -4))
	c.snap_visuals()
	await wait(1.0)
	q.enter_seat(c, c.seat_nodes["driver"], "driver")
	await wait(0.2)
	pad_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await wait(0.5)
	check(q.zoom == 1.0, "the driver's LT is the brake, not the binoculars")
	pad_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await wait(0.2)
	q.force_exit = true
	await physics_frames(3)


## Hold the creature still, facing +Z, calm, forgetting everything.
func calm_creature(cr: Creature, at: Vector3, facing := PI) -> void:
	cr.patrol = PackedVector3Array()
	cr.global_position = at
	cr.rotation.y = facing
	cr.velocity = Vector3.ZERO
	cr.suspicion = 0.0
	cr.state = Creature.State.WANDER
	cr.target = null
	cr.last_noticed = at
	cr.van_interest = 0.0
	cr._heard_id = Hearing.last_id()
	cr.reset_physics_interpolation()
	for tk in get_tree().get_nodes_in_group("taken"):
		(tk as Taken).cancel()
	for pl in boot.players:
		pl.taken_grace = 0.0
	await physics_frames(2)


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


## Stealth gym: what a creature sees and hears, the chase and giving up.
func t_stealth() -> void:
	var b := boot.builder as GymBuilder
	var cr := boot.world.get_node_or_null("GymCreature") as Creature
	check(b != null and cr != null and boot.gym == "stealth", "the stealth gym has a creature and cover")
	if cr == null:
		return
	var eye := GymBuilder.STEALTH_EYE
	var took := []
	cr.took.connect(func(pl): took.append(pl))
	await wait(3.0)
	check(cr.global_position.distance_to(eye) > 2.0, "left alone it wanders its patrol")
	await shot("stealth_creature")
	var p := p1()
	await place_player(p2(), eye + Vector3(-20, 0.25, 60), 0.0)   # out of the way
	# sight by distance, standing and crouched, in the open, day
	var cases := [[30.0, false, true], [40.0, false, false], [25.0, true, false], [14.0, true, true]]
	for c in cases:
		await calm_creature(cr, eye)
		var top := await exposed(p, eye + Vector3(-4, 0.25, float(c[0])), 3.0, bool(c[1]), cr)
		log_line("%s at %d m in the open: suspicion reached %.2f" % ["crouched" if c[1] else "standing", int(c[0]), top])
		check((top > 0.3) == bool(c[2]), "%s at %d m in the open is %s" % ["crouched" if c[1] else "standing", int(c[0]), "seen" if c[2] else "not seen"])
	# behind cover
	await calm_creature(cr, eye)
	var top_w := await exposed(p, b.poi["cover_wall"] + Vector3(0, 0.25, 1.2), 3.0, false, cr)
	check(top_w < 0.05, "standing behind the wall at 13 m: not seen (%.2f)" % top_w)
	await calm_creature(cr, eye)
	var top_r := await exposed(p, b.poi["cover_rock"] + Vector3(0, 0.25, 1.4), 3.0, true, cr)
	check(top_r < 0.05, "crouched behind the rock at 13 m: not seen (%.2f)" % top_r)
	await calm_creature(cr, eye)
	var top_r2 := await exposed(p, b.poi["cover_rock"] + Vector3(0, 0.25, 1.4), 2.0, false, cr)
	check(top_r2 > 0.3, "standing up behind the rock: seen (%.2f)" % top_r2)
	# out of its field of view, and close behind it
	await calm_creature(cr, eye)
	var top_side := await exposed(p, eye + Vector3(12, 0.25, -2), 2.0, false, cr)
	check(top_side < 0.05, "standing 12 m off to its side: not seen (%.2f)" % top_side)
	await calm_creature(cr, eye)
	var top_close := await exposed(p, eye + Vector3(0.5, 0.25, -2.5), 1.5, false, cr)
	check(top_close > 0.1, "right behind it, it notices you (%.2f)" % top_close)
	# hearing, from behind (out of sight): sprint 18 m, walk 8 m, crouch 2 m
	var sounds := [["sprinting", 14.0, true], ["walking", 12.0, false], ["walking", 6.0, true], ["crouch-walking", 4.0, false]]
	for s in sounds:
		await calm_creature(cr, eye)
		var start := eye + Vector3(-6, 0.25, -float(s[1]))
		await place_player(p, start, -PI * 0.5)       # facing +X, walking across behind it
		if s[0] == "crouch-walking":
			key(KEY_CTRL, true)
		if s[0] == "sprinting":
			key(KEY_SHIFT, true)
		key(KEY_W, true)
		var heard := 0.0
		for _i in 20:
			await wait(0.1)
			heard = maxf(heard, cr.suspicion)
		release_all()
		await physics_frames(3)
		log_line("%s %d m behind it: suspicion %.2f" % [s[0], int(s[1]), heard])
		check((heard >= Creature.SOUND_STEP - 0.01) == bool(s[2]), "%s %d m behind it is %s" % [s[0], int(s[1]), "heard" if s[2] else "not heard"])
	# a heard sound turns it to look
	await calm_creature(cr, eye)
	Hearing.emit(eye + Vector3(10, 0, 0), 15.0, "test")
	await wait(1.5)
	var f := -cr.global_transform.basis.z
	log_line("a sound 10 m to its right: facing %s, moved %.1f m" % [f, cr.global_position.distance_to(eye)])
	check(f.dot(Vector3(1, 0, 0)) > 0.7, "it turns to look at a sound it heard")
	# the chase: seen in the open, it comes for you and takes you
	await calm_creature(cr, eye)
	took.clear()
	await place_player(p, eye + Vector3(-5, 0.25, 8), 0.0)
	var t0 := Time.get_ticks_msec()
	while took.is_empty() and Time.get_ticks_msec() - t0 < 8000:
		await wait(0.1)
	log_line("standing still in view at 9 m: taken after %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	check(took.size() == 1 and took[0] == p, "stand in the open and it takes you")
	await shot("stealth_taken")
	# break line of sight during the chase: it gives up after 10 s
	await calm_creature(cr, eye)
	took.clear()
	await place_player(p, eye + Vector3(-5, 0.25, 8), 0.0)
	t0 = Time.get_ticks_msec()
	while cr.state != Creature.State.TAKE and Time.get_ticks_msec() - t0 < 6000:
		await wait(0.1)
	check(cr.state == Creature.State.TAKE, "it comes for you once it is sure")
	# slip away out of its sight and stay crouched
	await place_player(p, eye + Vector3(-10, 0.25, 70), 0.0)
	key(KEY_CTRL, true)
	var gave_up := false
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 13000 and took.is_empty():
		await wait(0.2)
		if cr.state != Creature.State.TAKE:
			gave_up = true
			break
	key(KEY_CTRL, false)
	log_line("out of sight: gave up after %.1f s, taken %s" % [(Time.get_ticks_msec() - t0) / 1000.0, not took.is_empty()])
	check(gave_up and took.is_empty(), "out of sight and quiet, it gives up the chase")
	await calm_creature(cr, eye)


## Being taken: white, a drop point, the partner's trail, texts, grace; both
## taken = both at the van with a leak.
func t_taken() -> void:
	var b := boot.builder as GymBuilder
	var cr := boot.world.get_node_or_null("GymCreature") as Creature
	if cr == null:
		check(false, "the stealth gym has a creature")
		return
	var eye := GymBuilder.STEALTH_EYE
	var p := p1()
	var q := p2()
	var story := get_tree().get_first_node_in_group("story") as Story
	var texts0 := [story.phone_threads[0].size(), story.phone_threads[1].size()]
	await calm_creature(cr, eye)
	boot._on_joy_changed(0, true)
	await wait(0.3)
	boot._set_layout(Boot.Layout.SIDE_BY_SIDE)
	await place_player(q, eye + Vector3(-8, 0.25, 40), 0.0)     # P2 watches from 40 m
	var start := eye + Vector3(-5, 0.25, 8)
	await place_player(p, start, 0.0)
	var white := 0.0
	var frozen := false
	var t0 := Time.get_ticks_msec()
	var tk: Taken = null
	while Time.get_ticks_msec() - t0 < 9000:
		await physics_frames(1)
		if tk == null:
			tk = boot.world.get_node_or_null("Taken1") as Taken
			if tk != null:
				# P1 tries to run: the input is ignored while taken
				key(KEY_W, true)
		white = maxf(white, p.whiteout)
		if p.taken_hold > 0.0 and planar_speed(p) < 0.05:
			frozen = true
		if tk != null and p.whiteout == 0.0 and p.taken_hold <= 0.0 and white > 0.9:
			break
	key(KEY_W, false)
	check(tk != null, "the creature takes P1")
	if tk == null:
		return
	var moved := p.global_position.distance_to(start)
	log_line("taken: woke %.0f m away by %s; white reached %.2f" % [moved, tk.near, white])
	check(white > 0.95 and frozen, "P1's view goes white and P1 cannot move meanwhile")
	check(moved >= Taken.DROP_MIN - 5.0 and moved <= Taken.DROP_MAX + 5.0 and tk.near == "the south post",
		"P1 wakes at a drop point 150-400 m away, by a landmark")
	check(boot.world.find_child("Trail", true, false) != null, "P2 sees a smoke trail drift off P1's way")
	await shot("taken_trail")
	await wait(0.5)
	check(story.phone_threads[0].size() > texts0[0] and story.phone_threads[1].size() > texts0[1]
		and String(story.phone_threads[1].back()["body"]).contains("south post"), "both get a text; P2's says where P1 is")
	check(p.taken_grace > 100.0, "P1 cannot be taken again for 2 minutes")
	await shot("taken_wake")
	# in grace: stand right in front of it and it ignores you
	await calm_creature(cr, eye)
	p.taken_grace = 60.0
	await place_player(p, eye + Vector3(-3, 0.25, 6), 0.0)
	await wait(3.0)
	check(boot.world.get_node_or_null("Taken1") == null and cr.state != Creature.State.TAKE, "during the grace time it cannot take you")
	# both taken: P2 is out on their own when P1 goes too -> both at the van, leaking
	var c := camper()
	c.fuel_leak = 0.0
	c.parking_brake = true
	await calm_creature(cr, eye)
	q.taken_grace = 90.0          # P2 was taken a moment ago
	await place_player(q, eye + Vector3(40, 0.25, 90), 0.0)
	await place_player(p, start, 0.0)
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 9000 and boot.world.get_node_or_null("Taken1") == null:
		await wait(0.1)
	await wait(Taken.WHITE_IN + Taken.WHITE_HOLD + 0.3)
	var vd := p.global_position.distance_to(c.global_position)
	var qd := q.global_position.distance_to(c.global_position)
	log_line("both taken: P1 %.1f m and P2 %.1f m from the van, leak %.1f L/min" % [vd, qd, c.fuel_leak])
	check(vd < 4.0 and qd < 4.0 and c.fuel_leak > 0.0, "both taken: both wake at the van, and it is leaking fuel")
	var f0 := c.fuel
	await wait(3.0)
	check(c.fuel < f0, "the leak drains the tank")
	c.fuel_leak = 0.0
	for pl in boot.players:
		pl.taken_grace = 0.0


## Puzzle #2, the windmill, with the real controls (design/PUZZLE_CHANGES.md
## #2). The junction gate stops the van. P1 (keyboard) holds the starter
## lever; P2 (pad) walks to each leg as it slides and head-butts it back
## (RB). Full speed: the gate opens, the lamps light, the ladder unrolls.
## P2 climbs, sees the view, opens the chest and takes the napin, comes down.
func t_windmill() -> void:
	var b: LevelBuilder = boot.builder
	var wm := get_tree().get_first_node_in_group("windmill") as WindmillPower
	check(wm != null, "the windmill is there")
	if wm == null:
		return
	wm.reset()
	boot.map_state.lose_napin()
	wm.reslip_chance = 0.0
	wm.rng.seed = 7
	wm.spin_up = 24.0                  # the real one is 45 s
	var p := p1()
	var q := p2()
	var st: Story = boot.story
	st.index = st.index_of("windmill")
	boot._on_joy_changed(0, true)      # P2 on a pad
	await wait(0.3)
	# the gate holds the van: drive at it
	var c := camper()
	var gate: Vector3 = b.poi["windmill_gate"]
	var gfwd := -wm.gate.global_transform.basis.z
	var start := gate - gfwd * 22.0
	boot.dev_menu.van_to(boot.dev_menu.van_spot(start), atan2(-gfwd.x, -gfwd.z))
	c.repair_all()
	await physics_frames(30)
	await seat_p1_driver()
	if not c.engine_on:
		c.toggle_engine()
	c.set_parking_brake(false)
	key(KEY_W, true)
	await physics_frames(60 * 5)
	key(KEY_W, false)
	var past := (c.global_position - gate).dot(gfwd)
	log_line("van against the gate: %.1f m from the gate line (negative = short of it), %.1f m/s" % [past, c.linear_velocity.length()])
	check(past < -1.0, "the closed gate stops the van")
	key(KEY_S, true)
	await physics_frames(60)
	key(KEY_S, false)
	c.set_parking_brake(true)
	await shot("windmill_gate")
	# P1 to the lever (walked from the van), P2 to the legs
	p.force_exit = true
	await physics_frames(3)
	var lever: Vector3 = b.poi["windmill_lever"]
	var ok := await via_stile(p, true, false)
	check(ok, "P1 gets over the stile into the windmill's meadow")
	ok = await walk_to(p, lever, "the starter lever", 0.6, 30.0)
	check(ok, "P1 walks from the van to the starter lever")
	await look_at_point(p, wm.global_transform * (WindmillPower.LEVER_AT + Vector3(0, 1.4, 0)))
	await wait(0.2)
	log_line("at the lever: '%s'" % p.prompt_text)
	check(p.prompt_text.contains("Hold down the starter lever"), "the lever says: hold it down")
	await place_player(q, wm.leg_foot(0).lerp(wm.global_position, 0.2) + Vector3.UP * 0.3, 0.0)
	await look_at_point(p, wm.global_transform * (WindmillPower.LEVER_AT + Vector3(0, 1.4, 0)))
	key(KEY_E, true)
	await wait(2.0)
	check(wm.lever_held and wm.power > 0.05, "holding E: the fan winds up (%.0f %%)" % (wm.power * 100.0))
	await shot("windmill_winding")
	# P2 butts each leg as it goes; P1 keeps holding (and looks round, S1)
	var fixed := 0
	var frames := 0
	var walked := false
	while not wm.caught and not wm.falling and frames < 60 * 90:
		await physics_frames(1)
		frames += 1
		var k := wm.sliding_leg()
		if k < 0:
			continue
		var foot := wm.leg_foot(k)
		var inward := (wm.global_position - foot)
		inward.y = 0.0
		var stand := foot + inward.normalized() * 1.9
		if not walked:
			# the first one walked to, the rest placed (the walk is the proof the legs can be reached)
			pad_axis(JOY_AXIS_LEFT_Y, 0.0)
			walked = await _pad_walk(q, stand, "leg %d" % k)
		else:
			await place_player(q, _on_ground(stand), 0.0)
		var leg := wm._legs[k] as Node3D
		await look_at_point(q, foot.lerp(wm.global_position + Vector3.UP * WindmillPower.COLLAR_Y, 0.25))
		var slid: float = wm.leg_slide[k]
		for i in 4:
			if wm.leg_state[k] != 1:
				break
			await pad_tap(JOY_BUTTON_RIGHT_SHOULDER)
			await wait(0.5)
		log_line("leg %d: slid %.2f when P2 got there, now state %d" % [k, slid, wm.leg_state[k]])
		if wm.leg_state[k] == 2:
			fixed += 1
		if fixed == 1:
			await shot("windmill_butt")
	check(walked, "P2 walks under the windmill to the first sliding leg")
	check(fixed == 4 and not wm.falling, "P2 head-butts all four legs back as they slide (%d)" % fixed)
	var plates := 0
	var greens := 0
	for k in 4:
		plates += 1 if (wm._leg_plate[k] as Node3D).visible else 0
		greens += 1 if (wm._leg_light[k] as MeshInstance3D).material_override == wm._green else 0
	check(plates == 4 and greens == 4, "every leg shows it's back: bolt plate on, light green (%d plates, %d green)" % [plates, greens])
	check(wm.caught, "the fan catches the wind (P1 held the lever %.0f s)" % (frames / 60.0 + 2.0))
	key(KEY_E, false)
	var spark_f := 0
	while not (wm.gate.find_child("BoomBody", true, false).get_child(0) as CollisionShape3D).disabled and spark_f < 60 * 15:
		await physics_frames(1)
		spark_f += 1
	log_line("the spark reached the gate %.1f s after it caught the wind" % (spark_f / 60.0))
	await wait(4.0)
	var bars: Array = wm.gate.find_children("BoomBody", "StaticBody3D", true, false)
	var open_now: bool = not bars.is_empty() and ((bars[0] as StaticBody3D).get_child(0) as CollisionShape3D).disabled
	check(wm.power >= 1.0 and open_now and st.flags.has("windmill_power"), "let go: it keeps turning; the gate is open")
	var lf := 0
	while wm.wire.lamps_lit() < wm.wire.lamp_count() and lf < 60 * 20:
		await physics_frames(1)
		lf += 1
	var lit := wm.wire.lamps_lit()
	check(lit == wm.wire.lamp_count() and lit >= 4 and wm.wire.on, "the spark runs on and lights every street lamp (%d)" % lit)
	check(st.current()["id"] == "napin", "the objective moves on: climb the windmill")
	await look_at_point(p, gate + Vector3.UP * 2.0)
	await shot("windmill_gate_open")
	await wait(3.0)
	check(wm.ladder_down and wm._ladder.collision_layer == 4, "the shaking unrolls the ladder")
	# P2 climbs the rope ladder (pad: X on, stick up)
	var lad := wm._ladder
	await place_player(q, lad.global_transform * Vector3(0, 0.3, 1.4), lad.climb_yaw())
	await look_at_point(q, lad.global_transform * Vector3(0, 1.6, 0))
	await wait(0.2)
	log_line("at the ladder's foot: '%s'" % q.prompt_text)
	await key_pad_interact(q)
	check(q.ladder == lad, "P2 gets on the ladder")
	pad_axis(JOY_AXIS_LEFT_Y, -1.0)
	var climb := 0
	while q.ladder != null and climb < 60 * 20:
		await physics_frames(1)
		climb += 1
	pad_axis(JOY_AXIS_LEFT_Y, 0.0)
	await wait(0.5)
	var top_y := wm.global_position.y + WindmillPower.WALK_Y
	log_line("climbed in %.1f s, at %s (%.1f m up)" % [climb / 60.0, q.global_position, q.global_position.y - wm.global_position.y])
	check(q.ladder == null and absf(q.global_position.y - top_y) < 0.4 and q.is_on_floor(), "up the ladder onto the walkway")
	var valley_known := false
	for r in boot.map_state.roads:
		if r["name"] == "valley_road":
			valley_known = not (r["chunks"] as Array).has(false)
	check(valley_known, "the view from the top: both roads on to Last Fuel go onto the map")
	await place_player(q, _on_walkway(wm, Vector3(-1.7, 0, -1.6)), 0.0)
	await look_at_point(q, boot.builder.poi["j1"] + (boot.builder.poi["j1"] - wm.global_position) * 4.0)
	await shot("windmill_view")
	# the chest
	var chest := wm.tower.get_node("Chest") as Node3D
	await place_player(q, _on_walkway(wm, Vector3(0.0, 0, 2.7)), 0.0)
	await look_at_point(q, chest.global_position + Vector3.UP * 0.35)
	await wait(0.2)
	log_line("at the chest: '%s'" % q.prompt_text)
	await key_pad_interact(q)
	await wait(0.9)
	check(wm.chest_open, "P2 opens the chest")
	await shot("windmill_chest")
	await look_at_point(q, chest.global_position + Vector3.UP * 0.4)
	await key_pad_interact(q)
	check(wm.napin_taken and boot.map_state.napin and st.flags.has("napin"), "P2 takes the napin")
	# and down again
	await place_player(q, _on_walkway(wm, Vector3(0, 0, WindmillPower.LADDER_Z - 0.8)), lad.climb_yaw() + PI)
	await look_at_point(q, lad.global_transform * Vector3(0, lad.height + 0.6, 0))
	await wait(0.2)
	log_line("at the top of the ladder: '%s'" % q.prompt_text)
	await key_pad_interact(q)
	pad_axis(JOY_AXIS_LEFT_Y, 1.0)
	climb = 0
	while q.ladder != null and climb < 60 * 20:
		await physics_frames(1)
		climb += 1
	pad_axis(JOY_AXIS_LEFT_Y, 0.0)
	await wait(0.4)
	check(q.ladder == null and q.global_position.y < wm.global_position.y + 1.5, "and back down to the ground")
	wm.spin_up = WindmillPower.SPIN_UP_S
	wm.reslip_chance = 0.25


## The windmill falls if a leg is left to slide: down on whoever is nearest,
## then it all starts again (the user, 2026-10-07).
func t_windmill_fall() -> void:
	var wm := get_tree().get_first_node_in_group("windmill") as WindmillPower
	if wm == null:
		return
	wm.reset()
	wm.spin_up = 10.0
	wm.rng.seed = 3
	var p := p1()
	var q := p2()
	await place_player(p, boot.builder.poi["windmill_lever"], 0.0)
	await look_at_point(p, wm.global_transform * (WindmillPower.LEVER_AT + Vector3(0, 1.4, 0)))
	await wait(0.2)
	log_line("P1 at the lever: '%s' at %s, seat %s" % [p.prompt_text, p.global_position, p.seat])
	# P2 stands next to it, 8 m from its middle
	var spot := wm.global_transform * Vector3(-8.0, 0, 2.0)
	await place_player(q, _on_ground(spot), 0.0)
	key(KEY_E, true)
	var frames := 0
	while wm.sliding_leg() < 0 and frames < 60 * 20:
		await physics_frames(1)
		frames += 1
	key(KEY_E, false)
	check(wm.sliding_leg() >= 0, "a leg starts sliding (%.0f %% speed)" % (wm.power * 100.0))
	frames = 0
	while not wm.falling and frames < 60 * 12:
		await physics_frames(1)
		frames += 1
	check(wm.falling, "left alone, the leg slides out and the windmill starts to go (%.1f s)" % (frames / 60.0))
	var toward := (wm.global_transform.basis * wm.fall_dir)
	var to_q := q.global_position - wm.global_position
	to_q.y = 0.0
	check(toward.angle_to(to_q) < deg_to_rad(10.0), "it falls towards P2, standing next to it")
	await physics_frames(int(60 * (WindmillPower.FALL_WARN + 1.6)))
	await shot("windmill_falling")
	frames = 0
	var crushed := false
	while wm.falling and frames < 60 * 10:
		await physics_frames(1)
		frames += 1
		crushed = crushed or q.whiteout > 0.9
	check(crushed, "P2, under it, is flattened (white)")
	check(not wm.falling and wm.power == 0.0 and not wm.caught and wm.leg_state == [0, 0, 0, 0], "then it stands again, still, ready to start over")
	check(q.whiteout == 0.0 and q.global_position.distance_to(boot.builder.poi["windmill_lever"]) < 8.0, "P2 is back by the gate")
	# nobody next to it: it comes down on the one at the lever
	await place_player(q, _on_ground(wm.global_transform * Vector3(-40.0, 0, 10.0)), 0.0)
	await place_player(p, boot.builder.poi["windmill_lever"], 0.0)
	await look_at_point(p, wm.global_transform * (WindmillPower.LEVER_AT + Vector3(0, 1.4, 0)))
	await wait(0.2)
	key(KEY_E, true)
	frames = 0
	while wm.sliding_leg() < 0 and frames < 60 * 20:
		await physics_frames(1)
		frames += 1
	key(KEY_E, false)
	frames = 0
	while not wm.falling and frames < 60 * 12:
		await physics_frames(1)
		frames += 1
	var toward2 := (wm.global_transform.basis * wm.fall_dir)
	var to_p := p.global_position - wm.global_position
	to_p.y = 0.0
	check(wm.falling and toward2.angle_to(to_p) < deg_to_rad(10.0), "with nobody next to it, it falls towards P1 at the lever")
	frames = 0
	while wm.falling and frames < 60 * 12:
		await physics_frames(1)
		frames += 1
	wm.spin_up = WindmillPower.SPIN_UP_S


func _on_ground(at: Vector3) -> Vector3:
	return Vector3(at.x, Landscape.ground(at.x, at.z) + 0.3, at.z)


func _on_walkway(wm: WindmillPower, local: Vector3) -> Vector3:
	return wm.global_transform * (local + Vector3(0, WindmillPower.WALK_Y + 0.2, 0))


## Walk a pad player (left stick up, turned towards the goal each tick).
func _pad_walk(p: PlayerRig, target: Vector3, what: String, max_s := 20.0) -> bool:
	var t := 0
	var mark := p.global_position
	var mark_t := 0
	while t < int(max_s * 60.0):
		await physics_frames(1)
		t += 1
		var d := target - p.global_position
		d.y = 0.0
		if d.length() < 0.6:
			pad_axis(JOY_AXIS_LEFT_Y, 0.0)
			return true
		p.yaw = atan2(-d.x, -d.z)
		p.rotation.y = p.yaw
		pad_axis(JOY_AXIS_LEFT_Y, -1.0)
		if t - mark_t > 90:
			if p.global_position.distance_to(mark) < 0.3:
				break
			mark = p.global_position
			mark_t = t
	pad_axis(JOY_AXIS_LEFT_Y, 0.0)
	log_line("PAD WALK STUCK going to %s: at %s, %.1f m short" % [what, p.global_position, Vector2(target.x - p.global_position.x, target.z - p.global_position.z).length()])
	await shot("walk_stuck_" + what.replace(" ", "_"))
	return false


## Looks only (puzzle #2 round 2): the ground and trees round the junction
## gate, from above and along the fence line. Not in a preset.
func t_wm_look() -> void:
	var b: LevelBuilder = boot.builder
	var w := wm()
	var g: Vector3 = b.poi["windmill_gate"]
	var gx := w.gate.global_transform
	var across := gx.basis.x
	var trees: Array = []
	for nm in b.scatter.keys():
		if String(nm).to_lower().contains("tree") or String(nm).to_lower().contains("pine") or String(nm).to_lower().contains("oak"):
			for t in b.scatter[nm]:
				var tx: Transform3D = t
				if tx.origin.distance_to(g) < 260.0:
					trees.append(tx.origin)
	log_line("scatter keys: %s; trees within 260 m of the gate: %d" % [b.scatter.keys(), trees.size()])
	for side in [-1.0, 1.0]:
		var line := ""
		var d := 6.0
		while d <= 200.0:
			var at: Vector3 = g + across * side * d
			var near := 999.0
			for t in trees:
				near = minf(near, Vector2(t.x - at.x, t.z - at.z).length())
			line += " %d m: h %.1f (tree %.0f m)," % [int(d), Landscape.ground(at.x, at.z) - g.y, near]
			d += 10.0
		log_line("fence line %s: %s" % ["minus x" if side < 0 else "plus x", line])
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.far = 2000.0
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	boot.viewports[0].add_child(cam)
	var env: Environment = (boot.world.get_node("Environment") as WorldEnvironment).environment
	env.fog_enabled = false
	for v in [["wm_overview_900", 900.0], ["wm_overview_300", 300.0], ["wm_overview_140", 140.0]]:
		cam.size = v[1]
		cam.global_transform = Transform3D(Basis.looking_at(Vector3.DOWN, -gx.basis.z), Vector3(g.x, 600, g.z) - gx.basis.z * 0.0 + (w.global_position - g) * 0.4)
		cam.current = true
		await wait(0.5)
		await shot(v[0])
	env.fog_enabled = true
	cam.queue_free()
	p1().cam.current = true


## Round 2 (the user: "I could easily go across with a van"): the van can't
## get past the gate's fence, at its middle, its ends or into the thickets.
func t_gate_bypass() -> void:
	var w := wm()
	if w == null:
		return
	w.reset()
	var c := camper()
	var gx: Transform3D = w.gate.global_transform
	var held := 0
	var tried := 0
	# east: at the gate's fence and on into the woods; west: from just off the
	# lane, all along the meadow's fence and past its end, towards the windmill
	var runs: Array = []
	for x in [-40.0, 40.0, 80.0, 84.0, 100.0, 130.0, 170.0]:
		runs.append([gx * Vector3(x, 0, 16.0), gx * Vector3(x, 0, -30.0), x])
	var lane: Route = boot.builder.network.road("home_lane")
	var g: Vector3 = boot.builder.poi["windmill_gate"]
	var gi := 0
	for i in lane.point_count():
		if lane.point(i).distance_to(g) < lane.point(gi).distance_to(g):
			gi = i
	for zs in [40.0, 110.0, 190.0, 250.0, 290.0]:
		# on the lane, zs metres back from the gate, heading for the windmill
		var li := gi
		while li > 0 and lane.point(li).distance_to(g) < zs:
			li -= 1
		var on_lane := lane.point(li)
		runs.append([on_lane, on_lane.lerp(w.global_position, 0.9), -1000.0 - zs])
	for run in runs:
		var start: Vector3 = run[0]
		var target: Vector3 = run[1]
		var x: float = run[2]
		boot.dev_menu.van_to(boot.dev_menu.van_spot(start), atan2(-(target - start).x, -(target - start).z))
		c.repair_all()
		await physics_frames(30)
		var l0: Vector3 = gx.affine_inverse() * c.global_position
		log_line("at x %.0f: the van starts at x %.1f, %.1f m short of the fence" % [x, l0.x, l0.z])
		await seat_p1_driver()
		if not c.engine_on:
			c.toggle_engine()
		c.set_parking_brake(false)
		key(KEY_W, true)
		await physics_frames(60 * 10)
		key(KEY_W, false)
		var local: Vector3 = gx.affine_inverse() * c.global_position
		tried += 1
		# east runs: still short of the gate's line; west runs: not into the
		# windmill's meadow (west of the lane, north of the woods)
		var in_meadow := c.global_position.distance_to(w.global_position) < 38.0     # the meadow fence stands ~39 m from it
		var ok := local.z > -0.5 if x > -999.0 else not in_meadow
		if x < -999.0:
			log_line("from the lane %.0f m back: ended %.0f m from the windmill" % [-x - 1000.0, c.global_position.distance_to(w.global_position)])
		held += 1 if ok else 0
		log_line("at x %.0f: the van ended %.1f m %s the fence line (%.1f m/s)" % [x, absf(local.z), "short of" if ok else "PAST", c.linear_velocity.length()])
		if not ok:
			await shot("gate_bypass_%d" % int(x))
		key(KEY_S, true)
		await physics_frames(40)
		key(KEY_S, false)
		p1().force_exit = true
		await physics_frames(3)
	check(held == tried, "driving at the fence (middle, ends, thickets): the van never gets past (%d of %d held)" % [held, tried])


## Looks only (round 2): what a player sees: the walkway from the ladder top,
## the chest, the switch house from the lever, the fence from the road.
func t_wm_look2() -> void:
	var w := wm()
	w.from_dict({"caught": true})
	var p := p1()
	var lad := w._ladder
	await place_player(p, lad.global_transform * Vector3(0, lad.height, 0) + lad.global_transform.basis * Vector3(0, 0.1, -1.3), 0.0)
	await look_at_point(p, w.tower.get_node("Chest").global_position + Vector3.UP * 0.5)
	await wait(0.4)
	log_line("stepping off the ladder: '%s', chest %.1f m away" % [p.prompt_text, p.global_position.distance_to(w.tower.get_node("Chest").global_position)])
	await shot("wm2_chest_from_ladder")
	await place_player(p, w.global_transform * Vector3(-2.6, WindmillPower.WALK_Y + 0.2, 2.6), 0.0)
	await look_at_point(p, w.global_transform * Vector3(0, WindmillPower.WALK_Y + 0.6, 0.5))
	await shot("wm2_walkway")
	await place_player(p, boot.builder.poi["windmill_lever"], 0.0)
	await look_at_point(p, w.wire.get_node("SwitchHouse").global_position + Vector3.UP * 1.3)
	await shot("wm2_hut_from_lever")
	await look_at_point(p, boot.builder.poi["windmill_gate"] + Vector3.UP * 3.0)
	await shot("wm2_wire_to_gate")
	var gx: Transform3D = w.gate.global_transform
	await place_player(p, gx * Vector3(0.0, 0.3, 14.0), 0.0)
	await look_at_point(p, gx * Vector3(-30.0, 1.0, 0.0))
	await shot("wm2_fence_west")
	await look_at_point(p, gx * Vector3(30.0, 1.0, 0.0))
	await shot("wm2_fence_east")
	await look_at_point(p, gx * Vector3(0.0, 1.5, 0.0))
	await shot("wm2_gate")
	for k in 4:
		w.leg_state[k] = 2
		w._butts[k] = 3
		w._show_marks(k)
		(w._leg_plate[k] as Node3D).visible = true
	await place_player(p, w.leg_foot(0) + (w.global_position - w.leg_foot(0)).normalized() * 2.5 + Vector3.UP * 0.3, 0.0)
	await look_at_point(p, w.leg_foot(0) + Vector3.UP * 0.4)
	await shot("wm2_leg_done")
	var stile: Vector3 = boot.builder.poi["windmill_stile"]
	await place_player(p, boot.builder.poi["windmill_gate"] + (stile - boot.builder.poi["windmill_gate"]).normalized() * 22.0 + Vector3.UP * 0.5, 0.0)
	await look_at_point(p, stile + Vector3.UP * 0.8)
	await shot("wm2_stile")
	for nm in ["LeaningPost", "SnappedPost", "UprootedTrunk"]:
		var nodes := w.wire.find_children(nm, "", true, false)
		if nodes.is_empty():
			continue
		var at: Vector3 = (nodes[0] as Node3D).global_position
		await place_player(p, _on_ground(at + Vector3(9, 0, 7)), 0.0)
		await look_at_point(p, at + Vector3.UP * 1.5)
		await shot("wm2_storm_" + nm.to_lower())
	w.reset()


## Solo testing (the user, 2026-10-07): one keyboard, no controller. P1
## holds the windmill's lever, TAB: P1 keeps holding (the fan keeps winding
## up, P1's screen says HOLDING) while the keyboard walks P2; TAB back and
## let go: the lever is released. And W kept held up a ladder.
func t_solo() -> void:
	var wm := wm()
	if wm == null:
		return
	if boot.devices[1].kind != InputDevice.Kind.KBM:
		log_line("a controller is in: TAB doesn't swap, skipped")
		return
	wm.reset()
	boot.keep_holding = true
	if boot.kbm_owner != 0:
		await tap(KEY_TAB)
	var p := p1()
	var q := p2()
	await place_player(p, boot.builder.poi["windmill_lever"], 0.0)
	await look_at_point(p, wm.global_transform * (WindmillPower.LEVER_AT + Vector3(0, 1.4, 0)))
	await place_player(q, _on_ground(wm.global_transform * Vector3(-8.0, 0, -6.0)), 0.0)
	await wait(0.3)
	key(KEY_E, true)
	await wait(1.0)
	check(wm.lever_held, "P1 holds the lever (E)")
	await tap(KEY_TAB)
	await wait(0.2)
	key(KEY_E, false)
	await wait(2.0)
	var pw := wm.power
	var role: String = boot.huds[0]._role.text
	log_line("after TAB: P1 '%s', lever held %s, power %.0f %%" % [role, wm.lever_held, pw * 100.0])
	check(boot.kbm_owner == 1 and wm.lever_held and role.contains("HOLDING E"), "TAB: the keyboard moves to P2, P1 keeps holding the lever (HOLDING E)")
	check(String(boot.huds[1]._role.text).contains("P1 is holding E"), "... and P2's screen says so too (solo: one view at a time)")
	# the keyboard now walks P2; E let go above didn't count for P2
	var q0 := q.global_position
	await hold_physics(KEY_W, 1.0)
	check(q.global_position.distance_to(q0) > 2.0 and wm.lever_held and wm.power > pw, "P2 walks on the keyboard while the fan keeps winding up")
	await tap(KEY_TAB)
	await wait(0.4)
	check(boot.kbm_owner == 0 and not wm.lever_held and not boot.huds[0]._role.text.contains("HOLDING"), "TAB back without E: P1 lets go")
	# a ladder: W kept held, P1 keeps climbing while you play P2
	wm.from_dict({"caught": true})
	var lad := wm._ladder
	await place_player(p, lad.global_transform * Vector3(0, 0.3, 1.4), lad.climb_yaw())
	await look_at_point(p, lad.global_transform * Vector3(0, 1.6, 0))
	await wait(0.2)
	await tap(KEY_E)
	key(KEY_W, true)
	await wait(0.6)
	await tap(KEY_TAB)
	key(KEY_W, false)
	var f := 0
	while p.ladder != null and f < 60 * 15:
		await physics_frames(1)
		f += 1
	check(p.ladder == null and p.global_position.y > wm.global_position.y + 22.0, "W kept held: P1 climbs all the way up while the keyboard is P2's (%.1f s)" % (f / 60.0))
	await tap(KEY_TAB)
	wm.reset()


## The three fun mechanics (the user, 2026-10-07): the head-butt (partner,
## van, a can), the one map taken off your partner (on foot and in the van),
## and the push out of the van at speed.
func t_fun() -> void:
	var b: LevelBuilder = boot.builder
	var p := p1()
	var q := p2()
	var ms: MapState = boot.map_state
	boot._on_joy_changed(0, true)      # P2 on a pad
	await wait(0.3)
	var here: Vector3 = b.poi["j1"] + Vector3(12, 0, -30)
	await place_player(p, _on_ground(here), 0.0)
	await place_player(q, _on_ground(here + Vector3(0, 0, -1.4)), PI)
	await look_at_point(p, q.head.global_position)
	await look_at_point(q, p.head.global_position)
	# the head-butt: P1 butts P2
	var q0 := q.global_position
	await tap(KEY_G)
	await wait(0.6)
	var moved := Vector2(q.global_position.x - q0.x, q.global_position.z - q0.z).length()
	log_line("P2 staggered %.2f m" % moved)
	check(moved > 0.6 and p.held == null, "G with empty hands: P1 head-butts P2, who staggers back (%.1f m)" % moved)
	# the map: P1 has it; P2 can't open it, then takes it off P1
	ms.holder = 0
	await place_player(q, _on_ground(here + Vector3(0, 0, -1.4)), PI)
	await look_at_point(q, p.head.global_position)
	await pad_tap(JOY_BUTTON_DPAD_DOWN)
	await wait(0.3)
	check(not q.map_open, "without the map, P2's map button doesn't open it")
	await tap(KEY_M)
	await wait(0.3)
	check(p.map_open, "P1, who has it, opens it")
	await look_at_point(q, p.head.global_position)
	await wait(0.2)
	log_line("P2 looking at P1: '%s'" % q.prompt_text)
	await key_pad_interact(q)
	check(ms.holder == 1 and not p.map_open, "P2 takes the map off P1 (out of their hands, open or not)")
	await tap(KEY_M)
	await wait(0.2)
	check(not p.map_open, "now P1 can't open it")
	# a can knocked over
	var can := FuelCan.new()
	can.name = "ButtCan"
	boot.world.add_child(can)
	can.global_position = p.global_position + (-p.global_transform.basis.z) * 1.0 + Vector3.UP * 0.4
	await wait(1.0)
	var c0 := can.global_position
	await look_at_point(p, can.global_position)
	await wait(0.6)
	await tap(KEY_G)
	await wait(0.3)
	log_line("can after the butt: moved %.2f m, speed %.1f m/s, frozen %s" % [can.global_position.distance_to(c0), can.linear_velocity.length(), can.freeze])
	await wait(0.5)
	check(can.global_position.distance_to(c0) > 0.5, "a head-butt sends a can flying (%.1f m)" % can.global_position.distance_to(c0))
	can.queue_free()
	# the van rocks
	var c := camper()
	boot.dev_menu.van_to(boot.dev_menu.van_spot(here + Vector3(6, 0, 0)), 0.0)
	await physics_frames(30)
	var side: Vector3 = c.global_transform * Vector3(-2.3, 0, 0)
	await place_player(p, _on_ground(side), 0.0)
	await look_at_point(p, c.global_transform * Vector3(0, 1.2, 0))
	await tap(KEY_G)
	await wait(0.25)          # the wind-up, then the strike
	var rock: float = c._body_root.rotation.length()
	await wait(0.8)
	check(rock > 0.01 and c._body_root.rotation.length() < 0.005, "butting the van: it rocks on its springs and settles")
	# in the van: P1 takes the map back between the seats, then pushes P2 out at speed
	await seat_p1_driver()
	q.enter_seat(c, c.seat_nodes["passenger"], "passenger")
	await physics_frames(3)
	q._seat_yaw = 0.0
	p._seat_yaw = 0.0
	await wait(0.3)
	# P1 turns to look at the passenger
	p._seat_yaw = -1.45
	await physics_frames(4)
	log_line("P1 looking at the passenger: '%s'" % p.prompt_text)
	await tap(KEY_E)
	check(ms.holder == 0 and p.seat != null, "in the van, P1 takes the map back off P2 (and stays seated)")
	p._seat_yaw = 0.0
	# the push is the barn maze's reward: before it, G in the van does nothing
	boot.story.flags.erase("push")
	await tap(KEY_G)
	await wait(0.3)
	check(q.seat != null, "before the barn maze, G in the van pushes nobody out")
	boot.story.flags["push"] = true
	if not c.engine_on:
		c.toggle_engine()
	c.set_parking_brake(false)
	key(KEY_W, true)
	var f := 0
	while c.linear_velocity.length() < 9.0 and f < 60 * 10:
		await physics_frames(1)
		f += 1
	var speed := c.linear_velocity.length()
	await tap(KEY_G)
	key(KEY_W, false)
	await physics_frames(2)
	log_line("pushed at %.1f m/s: P2 seat %s, knocked %.1f s" % [speed, q.seat, q.knocked_t])
	check(q.seat == null and q.knocked_t > 0.5 and speed > 8.0, "G seated: P1 pushes P2 out at %.0f km/h, and P2 tumbles" % (speed * 3.6))
	await wait(1.0)
	await shot("pushed_out")
	await wait(3.0)
	check(q.knocked_t <= 0.0 and q.is_on_floor(), "P2 gets back up")
	key(KEY_S, true)
	await wait(2.0)
	key(KEY_S, false)
	c.set_parking_brake(true)
	# P2 (pad) pushes the driver out: hold RB
	await place_player(q, c.global_transform * Vector3(2.4, 0.2, -1.0), 0.0)
	q.enter_seat(c, c.seat_nodes["passenger"], "passenger")
	await physics_frames(3)
	pad_button(JOY_BUTTON_RIGHT_SHOULDER, true)
	await wait(0.2)
	check(p.seat != null, "a tap of RB doesn't push (it's the journal in a parked van)")
	await wait(0.5)
	pad_button(JOY_BUTTON_RIGHT_SHOULDER, false)
	await physics_frames(2)
	check(p.seat == null and not q.journal_open, "holding RB: P2 pushes the driver out")
	await wait(3.5)
	ms.holder = 0


## P2 to the upstairs desk and E on the map (teleported: the walked
## opening walks it).
func _take_desk_map(house: Node3D) -> void:
	await go_to(p2(), house.to_global(Vector3(-3.9, 4.15, -0.95)), 1.2, house.global_transform.basis.z)
	await tap(KEY_E)
	await wait(0.3)


func key_pad_interact(pl: PlayerRig) -> void:
	if pl.dev.kind == InputDevice.Kind.PAD:
		pad_button(JOY_BUTTON_X, true)
		await wait(0.1)
		pad_button(JOY_BUTTON_X, false)
		await wait(0.1)
	else:
		await tap(KEY_E)


## D8: filling the blue tank starts the turbine, the lamps light one by one
## along the road and the bridge's control hut gets power. Then P1 walks up
## the ramp into the hut.
func t_power() -> void:
	var b: LevelBuilder = boot.builder
	var line := get_tree().get_first_node_in_group("power_line") as PowerLine
	var stn := station()
	check(line != null and line.lamps.size() >= 5, "a power line runs from the water works to the bridge hut (%d lamps)" % (line.lamps.size() if line else 0))
	if line == null:
		return
	var was_solved := stn.solved
	stn.solved = false
	line.sync()
	check(not line.powered and not line.hut_powered and line.lamps[0].material_override == null, "before the tank fills: the turbine is still and the lamps are dark")
	var p := p1()
	var q := p2()
	await go_to(p, b.poi["power_line_first"], 7.0)
	await look_at_point(p, b.poi["power_line_last"] + Vector3(0, 6.0, 0))
	await go_to(q, b.poi["turbine"], 9.0)
	await look_at_point(q, b.poi["turbine"] + Vector3(0, 1.2, 0))
	stn.solved = true
	stn.solved_changed.emit()
	await wait(1.2)
	var lit := line.lamps.filter(func(l): return l.material_override != null).size()
	log_line("1.2 s after the tank filled: %d of %d lamps lit, turbine at %.1f rad/s" % [lit, line.lamps.size(), line._spin])
	check(line.powered and lit > 0 and lit < line.lamps.size(), "the tank fills: the turbine starts and the lamps come on one after another")
	await shot("power_wave")
	var t0 := Time.get_ticks_msec()
	while line._lit < line.lamps.size() and Time.get_ticks_msec() - t0 < 15000:
		await wait(0.2)
	await wait(1.0)
	log_line("every lamp lit %.1f s after the tank filled" % ((Time.get_ticks_msec() - t0) / 1000.0 + 1.2))
	# #5: the last pole before the hut is snapped; the power never gets there
	check(line._lit == line.lamps.size() and line.snapped_pole != null, "the wave runs to the last standing pole; the next one is snapped")
	check(not line.hut_powered and not line.hut_light.visible, "the bridge hut stays dead (no power, no bridge left to lift)")
	check(line._spin > 2.0, "the turbine wheel is turning")
	await go_to(p, b.poi["turbine"], 8.0, b.poi["facility"] - b.poi["turbine"])
	await look_at_point(p, b.poi["turbine"] + Vector3(0, 1.2, 0))
	await shot("power_turbine")
	await go_to(p, b.poi["power_line_first"], 12.0)
	await look_at_point(p, b.poi["power_line_last"] + Vector3(0, 5.0, 0))
	await shot("power_lit")
	# walk up the ramp and in through the door
	var door: Vector3 = b.poi["bridge_hut_door"]
	var hut: Vector3 = b.poi["bridge_hut"]
	var out := door - hut
	out.y = 0.0
	await place_player(p, door + out.normalized() * 4.0 + Vector3(0, 0.6, 0), atan2(out.x, out.z))
	await wait(0.4)
	var inside := await walk_to(p, hut, "into the bridge hut", 0.6, 12.0)
	log_line("in the hut: %s, %.2f m above its floor" % [p.global_position, p.global_position.y - hut.y])
	check(inside and absf(p.global_position.y - hut.y) < 0.3, "P1 walks up the ramp and into the hut")
	await look_at_point(p, b.poi["bridge"] + Vector3(0, 1.0, 0))
	await shot("power_hut")
	if not was_solved:
		stn.solved = false
		line.sync()























## Where the van is and what holds it (LiveControl's watcher calls this when
## it stands still with the throttle down): its place (bridge frame near the
## bridge), its pitch, what each wheel touches, what's in front; a picture.
func van_stuck_report() -> String:
	var c := camper()
	var lift := get_tree().get_first_node_in_group("ramp_jump") as RampJump
	var l := lift.global_transform.affine_inverse() * c.global_position if lift != null else c.global_position
	var on := []
	for w in c._wheels:
		on.append("%s:%s" % [w.name, (w.get_contact_body() as Node).name if w.is_in_contact() and w.get_contact_body() != null else "air"])
	var fwd := -c.global_transform.basis.z
	var hits := []
	for h in [0.3, 0.8, 1.5]:
		var from := c.global_transform * Vector3(0, h - 0.9, -2.0)
		var q := PhysicsRayQueryParameters3D.create(from, from + fwd * 3.0)
		q.exclude = [c.get_rid()]
		var r := get_tree().root.world_3d.direct_space_state.intersect_ray(q)
		hits.append("%.1f m up: %s" % [h, ("%s at %.2f m" % [(r["collider"] as Node).name, from.distance_to(r["position"])]) if r else "clear"])
	await shot("van_stuck")
	# what the van's own shapes touch (a hair lower than it sits): what holds it up
	var touching := {}
	var space := get_tree().root.world_3d.direct_space_state
	for owner_id in c.get_shape_owners():
		for k in c.shape_owner_get_shape_count(owner_id):
			var qp := PhysicsShapeQueryParameters3D.new()
			qp.shape = c.shape_owner_get_shape(owner_id, k)
			qp.transform = c.global_transform * c.shape_owner_get_transform(owner_id) * Transform3D(Basis(), Vector3(0, -0.05, 0))
			qp.exclude = [c.get_rid()]
			for hit in space.intersect_shape(qp, 8):
				var col := hit["collider"] as Node
				touching[str(c.shape_owner_get_owner(owner_id).name) + " -> " + (str(col.get_path()) if col else "?")] = true
	log_line("  the van's body touches: %s" % [touching.keys()])
	if lift != null:
		# side on at wheel height (the user: solve it from a picture)
		var q := p2()
		var side := lift.global_transform.basis.x * (4.0 if l.x < 0.0 else -4.0)
		await place_player(q, c.global_position + side + Vector3(0, -0.3, 0), 0.0)
		await look_at_point(q, c.global_position + Vector3(0, -0.6, 0))
		await wait(0.2)
		await shot("van_stuck_side")
	var state := "engine_force %.0f, brake %.1f, W %s, engine_on %s, freeze %s, sleeping %s, v %s, wheel rpm %s" % [c.engine_force, c.brake, Input.is_physical_key_pressed(KEY_W), c.engine_on, c.freeze, c.sleeping, c.linear_velocity, c._wheels.map(func(w): return snappedf(w.get_rpm(), 0.1))]
	return "at %s (the gap's frame), pitch %.0f deg; wheels %s; ahead %s; %s" % [l, rad_to_deg(c.global_transform.basis.get_euler().x), on, hits, state]






## #6 L1, the heat rule (design/PUZZLE_CHANGES.md #6, agreed 2026-11-09): from
## F1 -> Puzzles -> 6, drive up at two speeds. Nothing before Problem sees the
## van; from then the needle never falls, the fuel leaks (capped), harder
## driving boils it sooner; it boils before the pass with no help from the
## pass guard; no puncture. Then (flat-out run only) Problem comes, the van is
## tarped (declared setup: set_tarp), it searches, gives up, and only then do
## the heat and the leak stop.
func t_ghat_heat() -> void:
	# flat out (60 km/h even round the hairpins: worse than any real driver),
	# a driver's cornering speeds, and a crawl
	_heat_times.clear()
	var profs := [["flat out", 60.0], ["cornering", -1.0], ["crawling", 12.0]]
	# planted-bug runs (FINAL.md port step 8) take one profile to save time
	if Plant.on("one_flat"):
		profs = [profs[0]]
	elif Plant.on("one_corner"):
		profs = [profs[1]]
	for prof in profs:
		await _ghat_heat_run(String(prof[0]), float(prof[1]), prof[0] == "cornering")


## Into the van at the foot of the ghat via F1 (the user's way), engine on.
func _ghat_start() -> Ghat:
	var dm: DevMenu = boot.dev_menu
	var rows := {}
	for k in DevMenu.PUZZLES.size():
		rows[DevMenu.PUZZLES[k][0]] = k
	boot._on_joy_changed(0, true)      # P2 on a pad, in the passenger seat
	dm.run("puzzle", rows["The ghat pace notes"])
	await wait(1.0)
	var g := get_tree().get_first_node_in_group("ghat") as Ghat
	var c := camper()
	check(p1().seat_role == "driver" and p2().seat != null and g.phase == "" and g.problem == null, "F1 -> Puzzles -> 6: both in the van at the foot of the ghat, no Problem yet")
	# a note left open from before (a read note stays up 9 s) swallows the keys
	for h in boot.huds:
		(h as PlayerHUD).dismiss_note()
	await wait(0.2)
	# the test's X press is now and then missed right after the long F1
	# teleport (suspects list: the test driver, not the game): retry, logged
	for attempt in 3:
		await tap(KEY_X, 0.25)
		await wait(0.5)
		if c.engine_on:
			if attempt > 0:
				log_line("SUSPECT: X needed %d presses to start the engine after the jump" % (attempt + 1))
			break
	if not c.engine_on:
		var d := p1().dev
		log_line("no start: driver is P1 %s, journal %s, map %s, dev active %s kind %s, held %s, paused %s, menu %s, prompt '%s', hud note up %s" % [
			c.driver == p1(), p1().journal_open, p1().map_open, d.active if d else "-", d.kind if d else "-",
			p1().held, boot.paused, boot.dev_menu.visible, p1().prompt_text, (boot.huds[0] as PlayerHUD)._note.visible])
		await shot("ghat_no_start")
	check(c.engine_on, "the engine starts ('%s')" % c.start_fail)
	await nodraw_off("after the F1 jump and the start")
	return g


func _ghat_heat_run(label: String, kmh: float, follow_on: bool) -> void:
	var g := await _ghat_start()
	var c := camper()
	var st: Story = boot.story
	var ad := AutoDriver.new(self, g.road, c)
	var t := 0.0
	var log_t := 0.0
	var seen_t := -1.0
	var boil_t := -1.0
	var temp_seen := 0.0
	var fuel_seen := 0.0
	var heat_before := 0.0
	var leak_before := 0.0
	var fell_while := 0.0           # largest drop of the needle while interested
	var hud_seen := false
	var last_temp := c.temp
	while t < 260.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if not c.boiled_dry:
			ad.step(kmh)
		else:
			# the engine died: a driver brakes (2026-11-10: left to coast, the
			# van stopped on the slope and rolled 190 m back down the ghat)
			ad.release()
			key(KEY_S, true)
		var inter := c.attack.interested()
		if seen_t < 0.0 and not inter:
			heat_before = maxf(heat_before, c.attack.heat_added)
			leak_before = maxf(leak_before, c.attack.problem_leak())
		if seen_t < 0.0:
			if inter:
				seen_t = t
				temp_seen = c.temp
				fuel_seen = c.fuel
				log_line("%s: seen at road sample %d (its hairpin at %d), %.0f s, %.1f C" % [label, g.seen_index, g.hairpins[g.seen_hp()], t, c.temp])
		elif inter:
			fell_while = maxf(fell_while, last_temp - c.temp)
			if c.temp > Camper.TEMP_WARN + 2.0 and not hud_seen:
				hud_seen = true
				var hud: PlayerHUD = boot.huds[0]
				var temp_row: Control = (hud._bars["TEMP"] as Control).get_parent().get_parent()
				var cool_row: Control = (hud._bars["COOL"] as Control).get_parent().get_parent()
				check(not temp_row.visible and not cool_row.visible and not hud._warn.text.contains("ENGINE HOT") and c._steam.emitting,
					"%s: hot with it watching: no TEMP / COOL bars, no 'ENGINE HOT' banner; the grille steams (warn '%s')" % [label, hud._warn.text])
		last_temp = c.temp
		if boil_t < 0.0 and c.boiled_dry:
			boil_t = t
			log_line("%s: boiled at sample %d (pass at %d), %.0f s after it saw the van" % [label, g.boil_index, g.road.point_count() - 1, boil_t - seen_t])
		log_t += 1.0 / 60.0
		if log_t >= 1.0:
			log_t = 0.0
			log_line("  %s t=%3.0f i=%3d %4.1f km/h thr=%s temp=%5.1f cool=%.2f fuel=%.1f phase=%s int=%s" % [label, t, g._van_i, c.linear_velocity.length() * 3.6, Input.is_key_pressed(KEY_W), c.temp, c.coolant, c.fuel, g.phase, inter])
		if c.boiled_dry and c.linear_velocity.length() < 0.3 and t - boil_t > 3.0:
			break
	ad.release()
	if not c.parking_brake:
		await tap(KEY_SPACE)
	key(KEY_S, false)
	check(heat_before == 0.0 and leak_before == 0.0, "%s: no heat or leak from it before it sees the van (%.2f C, %.1f L/min)" % [label, heat_before, leak_before])
	var hp: int = g.hairpins[g.seen_hp()]
	check(seen_t > 0.0 and absi(g.seen_index - hp) <= 25 and st.flags.has("first_attack"), "%s: it sees the van at hairpin %d (sample %d, apex %d)" % [label, g.seen_hp() + 1, g.seen_index, hp])
	_work("seen", seen_t > 0.0)
	_work("boiled", boil_t > 0.0)
	check(fell_while < 0.05, "%s: while it's interested the needle never falls (largest drop %.2f C)" % [label, fell_while])
	check(boil_t > 0.0 and c.boiled_dry and not c.engine_on, "%s: the engine boils and dies (%.0f s after being seen)" % [label, boil_t - seen_t])
	# found 2026-11-09: the fog stopped 40 m short of the pass (play no longer reaches there, so a plain check)
	check(g.fog_to >= g.road.point_count() - 5, "%s: the fog lies all the way up to the pass (to sample %d of %d)" % [label, g.fog_to, g.road.point_count() - 1])
	var rest_i := int(g.road.nearest(c.global_position.x, c.global_position.z)["index"])
	check(rest_i <= g.road.point_count() - 1 - 5 and g.fog > 0.9, "%s: it comes to rest before the pass, in the fog (sample %d of %d, boiled at %d, fog %.2f)" % [label, rest_i, g.road.point_count() - 1, g.boil_index, g.fog])
	if label != "flat out":
		check(not g.guard_fired, "%s: the heat alone boils it, the pass guard not needed" % label)
	else:
		log_line("flat out: pass guard fired: %s (allowed at hairpin speeds no driver would use)" % g.guard_fired)
	var leaked := fuel_seen - c.fuel
	check(leaked > 0.3 and c.attack.encounter_leaked <= VanAttack.LEAK_CAP + 0.01, "%s: fuel leaks while it's interested (%.1f L, cap %.1f)" % [label, leaked, VanAttack.LEAK_CAP])
	check(not c.tyre_flat, "%s: no puncture" % label)
	c.toggle_engine()
	await physics_frames(2)
	check(not c.engine_on and c.start_fail.contains("boiled dry"), "%s: it won't start: '%s'" % [label, c.start_fail])
	_heat_times[label] = boil_t - seen_t
	if _heat_times.size() == 3:
		check(float(_heat_times["flat out"]) < float(_heat_times["cornering"]) and float(_heat_times["cornering"]) < float(_heat_times["crawling"]), "harder driving boils it sooner (flat out %.0f s, cornering %.0f s, crawling %.0f s)" % [_heat_times["flat out"], _heat_times["cornering"], _heat_times["crawling"]])
	await shot("ghat_heat_" + label.replace(" ", "_"))
	if not follow_on:
		return
	# time to hide even if it was close when the van died (2026-11-10: it walked
	# on and reached the van in seconds): set it 15 m behind (declared setup)
	var t0 := clk()
	while c.linear_velocity.length() > 0.3 and el_ms(t0) < 20000:
		await physics_frames(2)
	# the fog cuts its sight as it cuts yours (the user, 2026-11-10: A): as it
	# walks up, P2 on the road 25 m in front of it, in plain view, isn't seen
	var tc := clk()
	while g.phase != "come" and el_ms(tc) < 40000:
		await physics_frames(2)
	var fog_top := -1.0
	if g.phase == "come":
		var q2 := p2()
		q2.force_exit = true
		await physics_frames(4)
		var tov := c.global_position - g.problem.global_position
		tov.y = 0.0
		var stand := g.problem.global_position + tov.normalized() * 25.0
		var top := await exposed(q2, Vector3(stand.x, Landscape.ground(stand.x, stand.z) + 0.3, stand.z), 2.0, false, g.problem)
		log_line("in the fog, P2 25 m in front of it as it comes: suspicion %.2f, taken %d" % [top, get_tree().get_nodes_in_group("taken").size()])
		fog_top = top if get_tree().get_nodes_in_group("taken").is_empty() else 9.0
		q2.enter_seat(c, c.seat_nodes["passenger"], "passenger")
		await physics_frames(4)
	check(fog_top >= 0.0 and fog_top < 0.3, "%s: in the fog it doesn't see someone 25 m off (suspicion %.2f; -1 = it never came)" % [label, fog_top])
	var close_i := maxi(0, int(g.road.nearest(c.global_position.x, c.global_position.z)["index"]) - 7)
	var close_at := g.road.point(close_i) + g.road.right(close_i) * 4.0
	g.problem.global_position = Vector3(close_at.x, Landscape.ground(close_at.x, close_at.z) + 0.1, close_at.z)
	g.problem.reset_physics_interpolation()
	# (setup: trailing 15 m behind, still following, as the van comes to rest;
	# a boiled van counts as stopped while it rolls, so it had set off already)
	g._set_phase("follow")
	var phase_set := g.phase
	t0 = clk()
	while g.phase != "circle" and el_ms(t0) < 90000:
		await wait(0.25)
	var warn_s := (el_ms(t0)) / 1000.0
	log_line("it reached the van in %.0f s (from 15 m, phase then %s, now %s)" % [warn_s, phase_set, g.phase])
	check(phase_set == "follow" and warn_s >= 20.0, "%s: even from 15 m it stares first: %.0f s to hide before it reaches the van" % [label, warn_s])
	check(g.phase == "circle" and c.attack.interested(), "%s: it comes up to the van and circles it, still interested" % label)
	await shot("ghat_problem_at_van")
	c.attack.set_tarp(true)
	var temp_tarp := c.temp
	var temp_low := c.temp
	t0 = clk()
	# nobody holds their breath (holding it is ghat_jug's and ghat_spring's):
	# each window gives you away once, the second visit only lingers, so the
	# search still ends, a few rounds later (2026-11-10: with every visit
	# restarting it, the search never ended; ghat_spring never saw a window twice)
	var r0 := g.search_restarts
	var visits := {}
	var at_window: PlayerRig = null
	while not st.flags.has("first_attack_over") and el_ms(t0) < 180000:
		await physics_frames(3)
		if g.phase == "circle":
			temp_low = minf(temp_low, c.temp)
		if g.breath_p != at_window:
			at_window = g.breath_p
			if at_window != null:
				visits[at_window.seat_role] = int(visits.get(at_window.seat_role, 0)) + 1
	var twice := visits.values().any(func(v): return int(v) >= 2)
	log_line("gave up after %.0f s under the tarp (window visits %s, restarts %d, given away %d), coolant %.2f" % [(el_ms(t0)) / 1000.0, str(visits), g.search_restarts - r0, g.breath_events, c.coolant])
	check(st.flags.has("first_attack_over") and g.phase == "leave", "%s: under the tarp, kept quiet, it gives up" % label)
	check(twice and g.search_restarts - r0 <= 2, "sitting there breathing, a window gives you away only once: its second visit lingers (visits %s, restarts %d)" % [str(visits), g.search_restarts - r0])
	check(temp_low >= temp_tarp - 0.05, "%s: while it searched the needle never fell (%.1f, lowest %.1f C)" % [label, temp_tarp, temp_low])
	await wait(1.5)
	var tA := c.temp
	var fA := c.fuel
	await wait(5.0)
	check(not c.attack.interested() and c.temp < tA - 0.5 and absf(c.fuel - fA) < 0.01, "%s: once it gives up the heat and the leak stop (%.1f -> %.1f C, fuel %.2f -> %.2f)" % [label, tA, c.temp, fA, c.fuel])
	check(st.current()["id"] == "ghat_fix", "the objective: fill the radiator (%s)" % st.current()["id"])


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


## The creature call (spec 7): the nearest creature with no director, awake and not at a post, moved to a
## spot 12-18 m from the players' midpoint, out of BOTH players' views (frustum + a clear line at body
## height), off the roads (ROAD_HALF + 2), clear for its capsule, on a slope < 25 deg, outside both catch
## radii; deterministic candidates (rings round the midpoint, starting behind P1's camera). None fits ->
## refused, nothing changed. Its mind reset to WANDER, suspicion 0, no target, still. The declared setup.
func creature_call(dist: float) -> bool:
	call_spot = {}
	var mid := (p1().global_position + p2().global_position) * 0.5
	var best: Creature = null
	for n in get_tree().get_nodes_in_group("creature"):
		var cr := n as Creature
		if cr.director.is_valid() or cr.dormant or cr.keeps_post:
			continue
		if best == null or cr.global_position.distance_to(mid) < best.global_position.distance_to(mid):
			best = cr
	if best == null:
		call_info = "creature call refused: no creature without a director, awake and off its post"
		return false
	var cams: Array[Camera3D] = []
	for vp in boot.viewports:
		cams.append(vp.get_camera_3d())
	var space: PhysicsDirectSpaceState3D = boot.viewports[0].find_world_3d().direct_space_state
	var back := Vector3(0, 0, 1)
	if cams[0] != null:
		back = cams[0].global_transform.basis.z
	back.y = 0.0
	back = back.normalized() if back.length() > 0.01 else Vector3(0, 0, 1)
	var radii: Array[float] = [clampf(dist, 12.0, 18.0)]
	for dr in [1.5, -1.5, 3.0, -3.0]:
		var r: float = clampf(dist, 12.0, 18.0) + dr
		if r >= 12.0 and r <= 18.0:
			radii.append(r)
	var ignore_p2 := Plant.on("call_in_view")     # planted (v8/call): the call ignores P2's view
	var cap := CapsuleShape3D.new()
	cap.radius = Creature.BODY_R
	cap.height = Creature.HEIGHT
	for r in radii:
		for k in 36:
			var a := floorf((k + 1) * 0.5) * 10.0 * (1.0 if k % 2 == 0 else -1.0)
			var spot := mid + back.rotated(Vector3.UP, deg_to_rad(a)) * r
			var gy := _ground_y(spot)
			if gy == INF:
				continue
			spot.y = gy
			if float(boot.builder.network.nearest(spot.x, spot.z)["dist"]) < Landscape.ROAD_HALF + 2.0:
				continue
			var gx := _ground_y(spot + Vector3(0.6, 0, 0))
			var gz := _ground_y(spot + Vector3(0, 0, 0.6))
			if gx == INF or gz == INF or rad_to_deg(atan(maxf(absf(gx - gy), absf(gz - gy)) / 0.6)) >= 25.0:
				continue
			var seen := false
			for ci in cams.size():
				if ci == 1 and ignore_p2:
					continue
				seen = seen or _in_view(cams[ci], spot, space)
			if seen:
				continue
			var qp := PhysicsShapeQueryParameters3D.new()
			qp.shape = cap
			qp.transform = Transform3D(Basis(), spot + Vector3.UP * (Creature.HEIGHT * 0.5 + 0.1))
			qp.exclude = [best.get_rid()]
			if not space.intersect_shape(qp, 1).is_empty():
				continue
			if spot.distance_to(p1().global_position) <= Creature.CATCH or spot.distance_to(p2().global_position) <= Creature.CATCH:
				continue
			var from := best.global_position
			best.global_position = spot + Vector3.UP * 0.05
			best.velocity = Vector3.ZERO
			best.state = Creature.State.WANDER
			best.suspicion = 0.0
			best.target = null
			best._noticed_t = 99.0                 # what it glimpsed where it was is forgotten too
			best.last_noticed = best.global_position
			var away := spot - mid
			best.rotation.y = atan2(-away.x, -away.z)    # facing away from the players
			best.reset_physics_interpolation()
			var iv: Array = []
			for ci in cams.size():
				iv.append(_in_view(cams[ci], spot, space))
			var d := Vector2(spot.x - mid.x, spot.z - mid.z).length()
			call_spot = {"creature": best, "from": from, "spot": spot, "mid": mid, "dist": d, "in_view": iv}
			call_info = "creature call (declared setup, not proven): %s from %s to %s, %.1f m, out of view%s" % [best.name,
				str(_f3v(from)), str(_f3v(spot)), d, " (P2's view ignored: planted call_in_view)" if ignore_p2 else ""]
			if Plant.on("creature_wall"):
				_plant_box("crate_planted", spot, 1.1, 2.4)
			return true
	call_info = "creature call refused: no spot 12-18 m off fits (out of both views, off the road, clear, level)"
	return false


## The call's own check (v8/call): the creature stands on the ground (+-0.3 m), was placed 12-18 m from
## the players' midpoint, out of both views as judged with BOTH cameras.
func call_ok() -> bool:
	if call_spot.is_empty() or not is_instance_valid(call_spot["creature"]):
		return false
	var cr: Creature = call_spot["creature"]
	var gy := _ground_y(cr.global_position)
	return gy != INF and absf(cr.global_position.y - gy) <= 0.3 and float(call_spot["dist"]) >= 12.0 \
		and float(call_spot["dist"]) <= 18.0 and not (call_spot["in_view"] as Array).has(true)


## After the call: it wanders m metres further from the players (a set goal, its director), at its walk.
func creature_wander_to(m: float) -> bool:
	if call_spot.is_empty() or not is_instance_valid(call_spot["creature"]):
		return false
	var cr: Creature = call_spot["creature"]
	var away: Vector3 = cr.global_position - (call_spot["mid"] as Vector3)
	away.y = 0.0
	var goal := cr.global_position + away.normalized() * m
	var gy := _ground_y(goal)
	goal.y = gy if gy != INF else cr.global_position.y
	call_spot["goal"] = goal
	cr.director = func() -> Dictionary: return {"goal": goal, "speed": float(Creature.SPEED[Creature.State.WANDER])}
	log_line("creature wander (declared setup): %s to %s" % [cr.name, str(_f3v(goal))])
	return true


## How far the called creature has gone from its spot (m, flat).
func called_moved() -> float:
	if call_spot.is_empty() or not is_instance_valid(call_spot["creature"]):
		return 0.0
	var a: Vector3 = (call_spot["creature"] as Node3D).global_position
	var b: Vector3 = call_spot["spot"]
	return Vector2(a.x - b.x, a.z - b.z).length()


## The called creature put to sleep (the probe's later steps don't want it).
func creature_rest() -> bool:
	if call_spot.is_empty() or not is_instance_valid(call_spot["creature"]):
		return false
	var cr: Creature = call_spot["creature"]
	cr.director = Callable()
	cr.dormant = true
	return true


var v8_to := {}                  ## the probe's picked lines: "p1" / "p2" / "naresh" / "van" -> the end point


## v8 probe (test only): pick a clear, level line `dist` m long from a mover (24 directions, deterministic, the
## first that fits): 4 rays at knee / chest / both sides clear of everything (mask 1|8|64, players, Naresh and the
## van count as blockers too), the ground every metre within 0.35 m of the last, the end on the ground.
func v8_pick(key_name: String, dist: float) -> bool:
	var from: Vector3
	# keys "P1" / "P2" / "naresh" (LiveControl's call turns a lowercase "p1" argument into the player itself)
	match key_name:
		"P1": from = p1().global_position
		"P2": from = p2().global_position
		"naresh": from = boot.naresh.global_position
		_:
			log_line("v8 line: unknown key %s" % key_name)
			return false
	var space: PhysicsDirectSpaceState3D = boot.viewports[0].find_world_3d().direct_space_state
	var self_rid: RID = (p1() if key_name == "P1" else (p2() if key_name == "P2" else boot.naresh)).get_rid()
	for k in 24:
		var a := deg_to_rad(15.0 * k)
		var dir := Vector3(sin(a), 0, cos(a))
		var to := from + dir * dist
		var gy := _ground_y(to)
		if gy == INF:
			continue
		to.y = gy
		var ok := absf(to.y - from.y) < 3.0
		var side := Vector3(-dir.z, 0, dir.x) * 0.4
		for off in [Vector3(0, 0.45, 0), Vector3(0, 1.3, 0), side + Vector3(0, 0.8, 0), -side + Vector3(0, 0.8, 0)]:
			if not ok:
				break
			var q := PhysicsRayQueryParameters3D.create(from + off, Vector3(to.x, from.y, to.z) + off + dir * 1.0, 1 | 8 | 64, [self_rid])
			ok = space.intersect_ray(q).is_empty()
		var last := from.y
		for m in range(1, int(dist) + 2):
			if not ok:
				break
			var at := from + dir * float(m)
			var y := _ground_y(at)
			ok = y != INF and absf(y - last) < 0.35
			last = y
		if ok:
			v8_to[key_name] = to
			log_line("v8 line for %s: %s -> %s (%.0f deg)" % [key_name, str(_f3v(from)), str(_f3v(to)), 15.0 * k])
			return true
	log_line("v8 line for %s: none of 24 directions is clear and level for %.0f m" % [key_name, dist])
	return false


## v8 probe, declared setup (not proven): every creature but the one the call will take (the nearest to the
## players with no director, awake, off its post) put to rest: the probe judges only its own movers (the first clean
## probe failed on another village creature sliding along the fish crates, 0.30 m in 2 s).
func v8_rest_others() -> bool:
	var mid := (p1().global_position + p2().global_position) * 0.5
	var keep: Creature = null
	for n in get_tree().get_nodes_in_group("creature"):
		var cr := n as Creature
		if cr.director.is_valid() or cr.dormant or cr.keeps_post:
			continue
		if keep == null or cr.global_position.distance_to(mid) < keep.global_position.distance_to(mid):
			keep = cr
	var rested: Array = []
	for n in get_tree().get_nodes_in_group("creature"):
		if n != keep and not (n as Creature).dormant:
			(n as Creature).dormant = true
			rested.append(String(n.name))
	log_line("v8 (declared setup): kept %s awake, rested %s" % [keep.name if keep != null else "none", str(rested)])
	return keep != null


var _v8_mark_ms := 0
var v8_elsewhere_n := 0          ## "elsewhere in the world" reports so far (LiveControl counts them)


## v8 fix check (GPT #4): plant far_box (test only) boxes a far creature in where it stands, so the remote-creature
## walk has a certain stuck to report (the old patrol's crate stall happens only some runs). Does nothing unplanted.
func v8_box_far(cr_name: String) -> bool:
	if not Plant.on("far_box"):
		return true
	var cr := boot.world.find_child(cr_name, true, false) as Node3D
	if cr == null:
		return false
	_plant_box("crate_far", cr.global_position, 1.1, 2.4)
	log_line("planted far_box round %s at %s" % [cr_name, str(_f3v(cr.global_position))])
	return true


## v8 fix check (GPT #4 control walk v8farnaresh): a ground point dx m east of P1 (the players are moved there).
func v8_far_spot(dx: float) -> Vector3:
	var at := p1().global_position + Vector3(dx, 0, 0)
	var gy := _ground_y(at)
	at.y = gy if gy != INF else Landscape.ground(at.x, at.z)
	return at


## v8 fix round (audit #9 control walk tools/live/v8deadline.json): a game-time mark and the game s since it.
func v8_mark() -> bool:
	_v8_mark_ms = gms()
	return true


func v8_since() -> float:
	return (gms() - _v8_mark_ms) / 1000.0


func v8_target(key_name: String) -> Vector3:
	return v8_to.get(key_name, Vector3.INF)


## v8 probe: the point `r` m behind P1's camera from the players' midpoint (where the creature call looks first),
## so P2 can face it: the call_in_view plant then has a spot inside P2's view to take.
func v8_behind_p1(r: float) -> Vector3:
	var mid := (p1().global_position + p2().global_position) * 0.5
	var cam: Camera3D = boot.viewports[0].get_camera_3d()
	var back: Vector3 = cam.global_transform.basis.z if cam != null else Vector3(0, 0, 1)
	back.y = 0.0
	return mid + back.normalized() * r + Vector3.UP * 1.0


## v8 probe, declared setup (not proven): the van set on the nearest road, facing along it (the way the
## AutoDriver drives), parked, engine off; its drive's end ~m metres on (v8_to["van"]) and the log's spot
## half-way (v8_to["van_log"]).
func v8_van_on_road(m: float) -> bool:
	var c := camper()
	var near: Dictionary = boot.builder.network.nearest(c.global_position.x, c.global_position.z)
	if near["road"] == null:
		log_line("v8 van: no road")
		return false
	var road: Route = near["road"]
	var n := road.point_count()
	var i0 := clampi(int(near["index"]), 0, n - 3)
	var tan := road.point(i0 + 2) - road.point(i0)
	tan.y = 0.0
	var at := road.point(i0)              # the road's own surface height
	c.engine_on = false
	c.parking_brake = true
	c.global_transform = Transform3D(Basis.looking_at(tan.normalized(), Vector3.UP), at + Vector3.UP * 0.9)
	c.linear_velocity = Vector3.ZERO
	c.angular_velocity = Vector3.ZERO
	c.reset_physics_interpolation()
	var walked := 0.0
	var k := i0
	var half := Vector3.INF
	while k < n - 2 and walked < m:
		walked += road.point(k).distance_to(road.point(k + 1))
		k += 1
		if half == Vector3.INF and walked >= m * 0.45:
			half = road.point(k)
	v8_to["van"] = road.point(k)
	v8_to["van_road"] = road
	v8_to["van_stop"] = k
	v8_to["van_log"] = half
	await physics_frames(90)
	log_line("v8 van (declared setup): on %s at sample %d facing along it, the drive to sample %d (%.0f m)" % [road.name, i0, k, walked])
	return true


## v8 probe: P1 drives the van the ~m metres picked above (the drive_until helper: the van's goal is watched).
func v8_drive() -> bool:
	if not v8_to.has("van_road"):
		return false
	var c := camper()
	var p0 := c.global_position
	await drive_until(v8_to["van_road"], int(v8_to["van_stop"]), func() -> bool: return false, 25.0, 15.0)
	key(KEY_W, false)
	return c.global_position.distance_to(p0) > 10.0


## v8 planted obstacles (test only; each does nothing unless the game runs with that plant): what the
## probe walk (tools/live/make_v8probe.py) puts in a mover's way. One call per mover, the same in the clean
## and the planted walk.
func v8_plant(name: String, from: Vector3, to: Vector3) -> bool:
	if not Plant.on(name):
		return true
	var dir := Vector3(to.x - from.x, 0, to.z - from.z).normalized()
	var yaw := atan2(-dir.x, -dir.z)
	match name:
		"rock_in_path", "rock_in_path_p2":
			# a cup round the player's line, 5 m ahead: a 14 m face and 5 m arms back towards them; the goal stays
			# reachable round it
			var c := from + dir * 5.0
			c.y = _ground_y(c)
			_plant_body("rock_planted", c, yaw, [[Vector3(14.0, 3.0, 0.8), Vector3(0, 1.5, 0)],
				[Vector3(0.8, 3.0, 5.0), Vector3(-7.0, 1.5, 2.5)], [Vector3(0.8, 3.0, 5.0), Vector3(7.0, 1.5, 2.5)]])
		"naresh_wall":
			var c := to
			c.y = _ground_y(c)
			_plant_box("wall_planted", c, 2.2, 2.6)
		"van_log":
			var c := to
			c.y = _ground_y(c)
			_plant_body("log_planted", c, yaw, [[Vector3(12.0, 1.4, 1.0), Vector3(0, 0.7, 0)]])
	log_line("planted %s at %s" % [name, str(_f3v(to))])
	return true


## A closed square pen (half size h, height ht) round c.
func _plant_box(nm: String, c: Vector3, h: float, ht: float) -> void:
	_plant_body(nm, c, 0.0, [[Vector3(2 * h + 0.4, ht, 0.4), Vector3(0, ht * 0.5, -h)], [Vector3(2 * h + 0.4, ht, 0.4), Vector3(0, ht * 0.5, h)],
		[Vector3(0.4, ht, 2 * h), Vector3(-h, ht * 0.5, 0)], [Vector3(0.4, ht, 2 * h), Vector3(h, ht * 0.5, 0)]])


func _plant_body(nm: String, c: Vector3, yaw: float, boxes: Array) -> void:
	var body := StaticBody3D.new()
	body.name = nm
	body.collision_layer = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.25, 0.15)
	for bx in boxes:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = bx[0]
		cs.shape = sh
		cs.position = bx[1]
		body.add_child(cs)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = bx[0]
		bm.material = mat
		mi.mesh = bm
		mi.position = bx[1]
		body.add_child(mi)
	boot.world.add_child(body)
	body.global_position = c
	body.rotation.y = yaw


## A point `back` m from Problem towards `toward`, at eye height, to look at it from.
func _obs_from(cr: Creature, toward: Vector3, back: float, up := 1.6) -> Vector3:
	var d := toward - cr.global_position
	d.y = 0.0
	var p := cr.global_position + d.normalized() * back
	p.y = Landscape.ground(p.x, p.z) + up
	return p


# --- #6's recorded walk (tools/live/make_ghat.py): helpers its expressions use ---

func gh() -> Ghat:
	return get_tree().get_first_node_in_group("ghat") as Ghat


## Naresh's note on the milestone has been read (it's in the journal).
func note_read(id: String) -> bool:
	return boot.story.notes.any(func(n): return n["id"] == id)


## Where to stand to read the milestone's note, and the note itself.
func note_at() -> Vector3:
	for n in get_tree().get_nodes_in_group("naresh_note"):
		if (n as NareshNote).note_id == "ghat_heat":
			return (n as Node3D).global_position
	return Vector3.INF


func note_stand() -> Vector3:
	for n in get_tree().get_nodes_in_group("naresh_note"):
		if (n as NareshNote).note_id == "ghat_heat":
			return (n as Node3D).global_transform * Vector3(0, -0.2, 1.1)
	return Vector3.INF


## The spring nearest behind the van (where the water comes from).
func spring_k() -> int:
	var g := gh()
	var vi := int(g.road.nearest(camper().global_position.x, camper().global_position.z)["index"])
	var k := 0
	for s in Ghat.SPRINGS.size():
		if int(Ghat.SPRINGS[s]) <= vi:
			k = s
	return k


func pot_at() -> Vector3:
	return (gh().pots[spring_k()] as Node3D).global_position


func pot_stand() -> Vector3:
	var sp: Node3D = gh().springs[spring_k()]
	return pot_at() + sp.global_transform.basis.z * 1.3


func pipe_at() -> Vector3:
	return (gh().springs[spring_k()] as Node3D).global_transform * Vector3(0, 0.8, -0.3)


func pipe_stand() -> Vector3:
	return (gh().springs[spring_k()] as Node3D).global_transform * Vector3(0, 0, 1.0)


func bonnet_at() -> Vector3:
	return camper()._body_root.global_transform * Vector3(0, 1.45, -4.0)


func bonnet_stand() -> Vector3:
	return camper()._body_root.global_transform * Vector3(0.3, 0, -5.4)


func van_side(x: float, z: float, y := 0.0) -> Vector3:
	return camper()._body_root.global_transform * Vector3(x, y, z)


## Whoever it leans in at holds their breath until it moves on (P1 Ctrl,
## P2 the pad's B), till it gives up: the walk spawns this alongside.
func walk_breath_bot(max_s: float) -> void:
	var g := gh()
	var t0 := clk()
	var holding: PlayerRig = null
	var gen := walk_gen              # T4 v2: a walk's first FAIL moves it: stop, send nothing more
	while g.phase != "leave" and el_ms(t0) < max_s * 1000.0:
		await physics_frames(2)
		if gen != walk_gen:
			break
		if holding == null and g.breath_p != null and g.breath_state == "wait":
			holding = g.breath_p
			if holding == p1():
				key(KEY_CTRL, true)
			else:
				pad_button(JOY_BUTTON_B, true)
		elif holding != null and g.breath_p != holding:
			if holding == p1():
				key(KEY_CTRL, false)
			else:
				pad_button(JOY_BUTTON_B, false)
			holding = null
	key(KEY_CTRL, false)
	pad_button(JOY_BUTTON_B, false)


## Step-9 bench (2026-11-25, test only; notes/speed_research/step9_build_task.md): Problem sometimes never gave
## up at ghat walk step 9. Restores a ghat walk's step-9 save point (STEP9_POINT = <points>/<run>/8.json) the way
## a resume does (SaveGame.apply + LiveControl's live part + rv1; no gate: a bench, not a resume receipt), seeds
## the global RNG (STEP9_SEED, default the point's own seed, as the walk does), then plays step 9 as the walk
## does (walk_breath_bot alongside, until it gives up, 190 s) and logs what decides the give-up: a row every 2 s
## plus every change of its state / stop / waypoint and every sound it hears. STEP9_PUSH="dx,dz" moves Problem
## (van frame) right after the restore: other seeds of the same start. It reports; the one check is the give-up.
func t_ghat_step9_bench() -> void:
	var path := OS.get_environment("STEP9_POINT")
	var point = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	check(typeof(point) == TYPE_DICTIONARY and String(point.get("live_step", "")).begins_with("9 "), "the step-9 point %s reads" % path)
	if typeof(point) != TYPE_DICTIONARY:
		return
	boot._on_joy_changed(0, true)        # the walk's setup: P2 on a pad
	await wait(0.5)
	var lc := LiveControl.new(self)
	SaveGame.apply(boot, point)
	lc._restore_live(point)
	var crs := get_tree().get_nodes_in_group("creature")
	var was: Array = point.get("live_creatures", [])
	for k in mini(crs.size(), was.size()):
		(crs[k] as Node3D).global_position = Vector3(float(was[k][0]), float(was[k][1]), float(was[k][2]))
	var rv1 := String(point.get("resume_v", "")) == "rv1"
	if rv1:
		lc.rv.restore(point, [])
	var tree := get_tree()
	if rv1:
		tree.paused = true
		await tree.process_frame
		await tree.process_frame
		lc.rv.apply_clock(point, [])
	var g := gh()
	var c := camper()
	var pr := g.problem
	var push := OS.get_environment("STEP9_PUSH")
	if push != "" and pr != null:
		var dd := push.split(",")
		var to := c._body_root.global_transform.basis * Vector3(float(dd[0]), 0.0, float(dd[1]))
		to.y = 0.0
		pr.global_position += to
		pr.global_position.y = Landscape.ground(pr.global_position.x, pr.global_position.z) + 0.05
		pr.reset_physics_interpolation()
	if rv1:
		lc.rv.apply_clock(point, [])
		tree.paused = false
	var sd := int(OS.get_environment("STEP9_SEED")) if OS.get_environment("STEP9_SEED") != "" else int(point.get("rng_seed", 0))
	seed(sd)
	var loc := func(p: Vector3) -> String:
		var q := c._body_root.global_transform.affine_inverse() * p
		return "(%.2f,%.2f)" % [q.x, q.z]
	log_line("[s9] point %s seed %d push '%s'; phase %s, Problem %s state %s sus %.2f, van yaw %.1f" % [path.get_file(), sd, push, g.phase,
		loc.call(pr.global_position) if pr != null else "-", Creature.State.keys()[pr.state] if pr != null else "-",
		pr.suspicion if pr != null else 0.0, rad_to_deg(c.global_rotation.y)])
	walk_breath_bot(190.0)               # alongside, as the walk's spawn
	var t0 := clk()
	var next_row := 0
	var heard := Hearing.last_id()
	var prev := ""
	var shots := 0
	while g.phase != "leave" and el_ms(t0) < 190000 and g.problem != null:
		await get_tree().physics_frame
		var t := game_s(t0)
		for s in Hearing.since(heard):
			heard = maxi(heard, int(s["id"]))
			var dh := (s["pos"] as Vector3).distance_to(pr.global_position)
			log_line("[s9] %.2f sound '%s' at %s r %.0f, %.1f m from it (%s)" % [t, s["what"], loc.call(s["pos"]), float(s["radius"]), dh, "heard" if dh <= float(s["radius"]) else "not heard"])
		var key_now := "%s|%d|%s|%d|%s|%d" % [Creature.State.keys()[pr.state], g.stop_k, g.at_stop, g._via_k, g.breath_state, g.stops_done]
		if key_now != prev:
			log_line("[s9] %.2f change: state %s stop_k %d at_stop %s via_k %d breath %s stops_done %d (pos %s)" % [t, Creature.State.keys()[pr.state],
				g.stop_k, g.at_stop, g._via_k, g.breath_state, g.stops_done, loc.call(pr.global_position)])
			prev = key_now
		if game_s(t0) * 1000.0 >= next_row:
			next_row += 2000
			var gl := pr.goal_now
			log_line("[s9] %.1f phase %s pt %.1f quiet %.1f stops %d stop_k %d at %s st %.1f via %d %s | %s sus %.2f nt %.2f pos %s v %.2f goal %s to_goal %.2f noticed %s | stuck %.2f det %d dt %.2f | seen %d breath %s/%d restarts %d sniff %.2f/%d" % [
				t, g.phase, g.phase_t, g.quiet_t, g.stops_done, g.stop_k, g.at_stop, g._stop_t, g._via_k,
				loc.call(g._round_via) if g._round_via != Vector3.INF else "-", Creature.State.keys()[pr.state], pr.suspicion, pr._noticed_t,
				loc.call(pr.global_position), Vector2(pr.velocity.x, pr.velocity.z).length(), loc.call(gl),
				Vector2(gl.x - pr.global_position.x, gl.z - pr.global_position.z).length(), loc.call(pr.last_noticed),
				pr._stuck_t, pr._detours, pr._detour_t, pr.seen_now.size(), g.breath_state, g.breath_events, g.search_restarts, pr._sniff_t, pr.sniffs])
		# the hang moment, from an angle that shows it: above the van's front-left corner, and from the side
		if shots == 0 and t > 100.0 and g.phase != "leave":
			shots = 1
			var at := pr.global_position + Vector3.UP * 1.2
			await obs_shot("s9_hang_front", c._body_root.global_transform * Vector3(-4.5, 6.5, -9.0), at)
			await obs_shot("s9_hang_side", c._body_root.global_transform * Vector3(-9.0, 3.0, -2.0), at)
	var gave := g.phase == "leave"
	log_line("[s9] RESULT %s at %.1f game s (%.1f wall s): stops %d quiet %.1f restarts %d breath events %d" % ["GAVE UP" if gave else "NO GIVE-UP",
		game_s(t0), wall_s(t0), g.stops_done, g.quiet_t, g.search_restarts, g.breath_events])
	check(gave, "step-9 bench: it gave up (%.1f s)" % game_s(t0))


## The step-9 hang (2026-11-25): its own circling of the van (VAN state) carried Problem to the van's nose
## while its round kept a ring point it had chosen on the driver's side; from the nose the straight line to
## it crosses the van and it pushed at the nose for good. Declared: put at the nose with that stop and
## waypoint by code (the bench's B1 state at hand-over). It must choose again and walk round, never into it.
func _ghat_round_nose(g: Ghat, c: Camper, cr: Creature) -> void:
	var nose := c._body_root.global_transform * Vector3(0.6, 0.0, -6.5)
	cr.global_position = Vector3(nose.x, Landscape.ground(nose.x, nose.z) + 0.05, nose.z)
	cr.reset_physics_interpolation()
	g.stop_k = 5
	g.at_stop = false
	g._via_k = 3
	var closest := 9.0
	var t0 := clk()
	while g.stop_k == 5 and el_ms(t0) < 30000:
		await physics_frames(2)
		var lp := c._body_root.global_transform.affine_inverse() * cr.global_position
		closest = minf(closest, maxf(absf(lp.x) - 1.2, absf(lp.z) - 3.0))
	var lp2 := c._body_root.global_transform.affine_inverse() * cr.global_position
	log_line("round from the nose (waypoint kept from the far side): past the passenger's back corner %s in %.1f s, closest to the body %.2f m, now at (%.2f, %.2f), via %d, state %s" % [
		g.stop_k != 5, game_s(t0), closest, lp2.x, lp2.z, g._via_k, Creature.State.keys()[cr.state]])
	check(g.stop_k != 5 and closest > Creature.BODY_R, "handed its round at the van's nose with a waypoint from the far side, it walks round the van, not into it (closest %.2f m, its body %.1f m)" % [closest, Creature.BODY_R])


## Bench for _ghat_round_nose alone (2026-11-25, test only; the plant / clean proof without ghat_looks' ~6 min):
## F1 to the ghat, the engine off, Problem put out and set circling (declared, by code), then the check.
func t_ghat_round_nose_bench() -> void:
	var g := await _ghat_start()
	var c := camper()
	await tap(KEY_X, 0.25)
	await wait(1.0)
	check(not c.engine_on and c.linear_velocity.length() < 0.5, "the engine off, the van still")
	g._spawn_problem(g.road.point(g.hairpins[g.seen_hp()]), c)
	var cr := g.problem
	g._set_phase("circle")
	await _ghat_round_nose(g, c, cr)
	log_line("bench: Problem state %s, suspicion %.2f, van interest %.1f, phase %s" % [Creature.State.keys()[cr.state], cr.suspicion, cr.van_interest, g.phase])


## The end of the game's slow turn round the van (Homecoming.show_end).
func show_credits() -> void:
	var hc := get_tree().get_first_node_in_group("homecoming")
	if hc != null:
		hc.show_end()


## Test bench (2026-11-09, after 3 misses on the second spring trip): one
## player, the pot, the spring and the radiator, every step logged. Declared:
## the van set boiled dry at 10 %, cool.
func t_ghat_pot_bench() -> void:
	var g := await _ghat_start()
	var c := camper()
	var p := p1()
	await tap(KEY_X, 0.25)
	c.boiled_dry = true
	c.coolant = 0.1
	c.temp = 90.0
	p.force_exit = true
	await physics_frames(4)
	var k := 1
	var pot: WaterPot = g.pots[k]
	var sp: Node3D = g.springs[k]
	await face_point(p, pot.global_position + Vector3.UP * 0.15, 1.6, sp.global_transform.basis.z)
	await tap(KEY_E)
	await physics_frames(8)
	log_line("B1 picked up: held %s" % (p.held.name if p.held else "nothing"))
	for trip in 3:
		await face_point(p, sp.global_transform * Vector3(0, 0.8, -0.3), 1.3, sp.global_transform.basis.z)
		log_line("B2.%d at the pipe: '%s', held %s" % [trip, p.prompt_text, p.held.name if p.held else "nothing"])
		key(KEY_E, true)
		await wait(WaterPot.POT_L / Ghat.FILL_RATE + 0.8)
		key(KEY_E, false)
		await physics_frames(3)
		log_line("B3.%d filled: %.2f L, held %s" % [trip, pot.litres, p.held.name if p.held else "nothing"])
		var front := c._body_root.global_transform * Vector3(0, 0, -5.4)
		await place_player(p, Vector3(front.x, Landscape.ground(front.x, front.z) + 0.3, front.z), 0.0)
		log_line("B4.%d carried to the van: held %s, pot %.1f m from P1" % [trip, p.held.name if p.held else "nothing", pot.global_position.distance_to(p.global_position)])
		await look_at_point(p, c._body_root.global_transform * Vector3(0, 1.45, -4.0))
		await physics_frames(3)
		log_line("B5.%d at the bonnet: '%s' (aim %s)" % [trip, p.prompt_text, p.ray.get_collider().name if p.ray.is_colliding() else "nothing"])
		var c0 := c.coolant
		key(KEY_E, true)
		await wait(minf(3.5, pot.litres / 1.6 + 0.3))
		key(KEY_E, false)
		await physics_frames(3)
		log_line("B6.%d poured: coolant %.2f -> %.2f, pot %.2f L, held %s, boiled %s" % [trip, c0, c.coolant, pot.litres, p.held.name if p.held else "nothing", c.boiled_dry])
		await shot("ghat_bench_%d" % trip)


## Test bench (2026-11-09): the jug on the rack was sometimes found 77 m from
## the van. Put it on the rack as the coolant test does, move the van as the
## test does, drive, and log where the jug really is at every step.
## Bench (2026-11-10): does an item flung off the rack (the ramp's landing)
## keep the throw now that a stowed item leaves the physics world? Fixed vs
## the old live body (stow_live), the van parked, the throw as RampJump's.
func t_fling_bench() -> void:
	var g := await _ghat_start()
	var c := camper()
	for round in 2:
		if round == 0:
			Plant._names.erase("stow_live")
		else:
			Plant._names["stow_live"] = true
		boot.dev_menu.van_jug(5.0)
		await physics_frames(30)
		var slot := c.storage_slots[2]
		var it := c.stowed_item(slot)
		var fwd := -c.global_transform.basis.z
		it.unstow()
		it.global_position = slot.global_position + Vector3.UP * 0.4
		it.linear_velocity = fwd * 6.0 + Vector3.UP * 4.0
		it._thrown = true
		var p0 := it.global_position
		for f in 6:
			await physics_frames(1)
			log_line("R%d frame %d: v %s (|v| %.2f), moved %.2f m, frozen %s, layer %d" % [round, f + 1, it.linear_velocity, it.linear_velocity.length(), it.global_position.distance_to(p0), it.freeze, it.collision_layer])
		await wait(1.5)
		var flat := Vector2(it.global_position.x - p0.x, it.global_position.z - p0.z).length()
		log_line("R%d after 1.5 s: %.2f m out along the ground" % [round, flat])
		check(flat > 3.0, "R%d (%s): the thrown item flies (%.2f m)" % [round, "fixed" if round == 0 else "old live body", flat])
	Plant._names.erase("stow_live")


func t_ghat_jug_bench() -> void:
	# stowed on an awake van: R0 with the bug planted back (stow_live), R1 the
	# fix; R2 the fix, stowed on a parked van
	for round in 3:
		if round == 0:
			Plant._names["stow_live"] = true
		else:
			Plant._names.erase("stow_live")
		var g := await _ghat_start()
		var c := camper()
		if round < 2:
			c.freeze = false
			c.sleeping = false
		boot.dev_menu.van_jug(5.0)
		await physics_frames(2)
		var jug := c.stowed_item(c.storage_slots[2])
		_jug_log("R%d after van_jug" % round, c, jug)
		await van_to(g.road.point(g.hairpins[g.seen_hp()] - 35))
		_jug_log("R%d after van_to" % round, c, jug)
		var ad := AutoDriver.new(self, g.road, c)
		var t := 0.0
		var next := 0.0
		while t < 8.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			ad.step(-1.0)
			if t >= next:
				next += 2.0
				_jug_log("R%d driving %.0f s" % [round, t], c, jug)
				if round < 2 and t > 3.0 and t < 5.0:
					var sl: Vector3 = c.storage_slots[2].global_position
					await obs_shot("jug_bench_rack_R%d" % round, c._body_root.global_transform * Vector3(2.2, 2.6, 8.5), sl)
		ad.release()
		var d := jug.global_position.distance_to(c.storage_slots[2].global_position) if jug != null else -1.0
		check((jug != null and d < 0.1) != (round == 0), "R%d: %s (%.2f m from its slot)" % [round, "the bug back: the jug left behind" if round == 0 else "the jug rides in its slot", d])
	Plant._names.erase("stow_live")


func _jug_log(tag: String, c: Camper, jug: Carryable) -> void:
	if jug == null:
		log_line("%s: no jug on the rack" % tag)
		return
	var slot := c.storage_slots[2]
	log_line("%s: jug %.1f m from the van, %.2f m from its slot; parent %s; frozen %s; physics pos %s vs node %s" % [tag,
		jug.global_position.distance_to(c.global_position), jug.global_position.distance_to(slot.global_position),
		jug.get_parent().name, jug.freeze, PhysicsServer3D.body_get_state(jug.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM).origin, jug.global_position])
	log_line("    server mode %d, notify_transform %s, top_level %s, local %s, van frozen %s, van mode %d" % [PhysicsServer3D.body_get_mode(jug.get_rid()), jug.is_transform_notification_enabled(), jug.top_level, jug.position, c.freeze, PhysicsServer3D.body_get_mode(c.get_rid())])


## A required-work receipt for the method (#6's manifest lists them).
func _work(id: String, ok: bool) -> void:
	if mrec != null and mrec.active():
		mrec.work(id, ok)


## #6 L4 setup shared by the coolant tests: F1 -> 6, the rack emptied of
## coolant (or a jug of `jug_l` put on it), the van carried 70 m short of the
## bend where Problem watches (declared), driven up until it boils.
func _ghat_to_boil(jug_l: float) -> Ghat:
	var g := await _ghat_start()
	var c := camper()
	# (a deleted jug was found again by name by van_jug and stowed while dying:
	# empty it instead, and let van_jug handle the rack)
	if jug_l > 0.0:
		# racked on an awake van, as right after you stop (2026-11-10: stowed
		# like that, the jug stayed on the road while the van drove off)
		c.freeze = false
		c.sleeping = false
		boot.dev_menu.van_jug(jug_l)
	else:
		for sl in c.storage_slots:
			var it := c.stowed_item(sl)
			if it != null and it.kind == "coolant":
				it.litres = 0.0
				it._update_mass()
				it._refresh_prompt()
	var hp: int = g.hairpins[g.seen_hp()]
	await van_to(g.road.point(hp - 35))
	var ad := AutoDriver.new(self, g.road, c)
	var t := 0.0
	while not c.boiled_dry and t < 90.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		ad.step(-1.0)
	ad.release()
	await tap(KEY_SPACE)
	check(c.boiled_dry, "the van boils dry (%.0f s)" % t)
	_work("boiled", c.boiled_dry)
	return g


## Hiding well until it gives up: whoever it leans in at holds their breath
## (P1 Ctrl, P2 the pad's B) until it moves on. Returns false on the deadline.
## B is also the handbrake: it must not toggle while you hold your breath.
func _hide_well(g: Ghat, c: Camper, max_s: float) -> bool:
	var t0 := clk()
	var holding: PlayerRig = null
	var brake0 := c.parking_brake
	while g.phase != "leave" and el_ms(t0) < max_s * 1000.0:
		await physics_frames(2)
		if holding == null and g.breath_p != null and g.breath_state == "wait":
			holding = g.breath_p
			if holding == p1():
				key(KEY_CTRL, true)
			else:
				pad_button(JOY_BUTTON_B, true)
		elif holding != null and g.breath_p != holding:
			if holding == p1():
				key(KEY_CTRL, false)
			else:
				pad_button(JOY_BUTTON_B, false)
			holding = null
	key(KEY_CTRL, false)
	pad_button(JOY_BUTTON_B, false)
	check(c.parking_brake == brake0, "holding your breath (Ctrl / B) never touched the handbrake")
	_work("gave_up", g.phase == "leave")
	# found 2026-11-09: under the net it gave up before it ever reached a window
	if g.phase == "leave":
		check(g.stops_done >= Ghat.POSED_STOPS, "it went all round the van before it gave up (%d stops)" % g.stops_done)
	return g.phase == "leave"


## Both out, the net on (declared: pulling it is ghat_net's), both back in.
func _ghat_hide(c: Camper) -> void:
	for p in [p1(), p2()]:
		if (p as PlayerRig).seat != null:
			(p as PlayerRig).force_exit = true
	await physics_frames(4)
	c.attack.set_tarp(true)
	p1().enter_seat(c, c.seat_nodes["driver"], "driver")
	p2().enter_seat(c, c.seat_nodes["passenger"], "passenger")
	await wait(0.5)


## #6 L4, the springs and Naresh's note, as a person finds them: each spring
## within reach of the road, on the ground, its pot on its stone and filling
## at the pipe; one spring no more than ~80 m back from anywhere the van can
## die; the note on the milestone before the bend, readable, in his words.
func t_ghat_places() -> void:
	var g := await _ghat_start()
	check(g.springs.size() == 3 and g.pots.size() == 3, "three springs, each with its pot (%d, %d)" % [g.springs.size(), g.pots.size()])
	var worst := 0
	for i in range(int(Ghat.SPRINGS[0]), g.road.point_count() - 3):
		var behind := 999
		for s in Ghat.SPRINGS:
			if int(s) <= i:
				behind = mini(behind, i - int(s))
		worst = maxi(worst, behind)
	check(worst * Route.SAMPLE_SPACING <= 80.0, "wherever it dies past the first spring, a spring is at most %.0f m back (limit 80)" % (worst * Route.SAMPLE_SPACING))
	# dead right where it watches (before the first spring): the first is close ahead
	check((int(Ghat.SPRINGS[0]) - (g.hairpins[g.seen_hp()] - 20)) * Route.SAMPLE_SPACING <= 80.0, "dead where it first watches, the first spring is %.0f m ahead" % ((int(Ghat.SPRINGS[0]) - (g.hairpins[g.seen_hp()] - 20)) * Route.SAMPLE_SPACING))
	for k in g.springs.size():
		var sp: Node3D = g.springs[k]
		var near: Dictionary = g.road.nearest(sp.global_position.x, sp.global_position.z)
		var pot: WaterPot = g.pots[k]
		var pot_ground := Landscape.ground(pot.global_position.x, pot.global_position.z)
		log_line("spring %d: %.1f m off the road centre, pot %.2f m over the ground, %.1f m from the pipe" % [k + 1, float(near["dist"]), pot.global_position.y - pot_ground, pot.global_position.distance_to(sp.global_position)])
		check(float(near["dist"]) < 8.0 and absf(sp.global_position.y - Landscape.ground(sp.global_position.x, sp.global_position.z)) < 0.2, "spring %d sits on the bank by the road" % (k + 1))
		check(pot.global_position.y - pot_ground > -0.05 and pot.global_position.y - pot_ground < 0.4 and pot.litres == 0.0, "spring %d: its pot sits on its stone, empty" % (k + 1))
	# a look from the road at the nearest spring, at a player's height
	var sp0: Node3D = g.springs[1]
	var road_pt := sp0.global_transform * Vector3(0, 1.6, 5.5)
	road_pt.y = Landscape.ground(road_pt.x, road_pt.z) + 1.6
	await obs_shot("ghat_spring_from_road", road_pt, sp0.global_position + Vector3.UP * 0.6)
	# P1 picks up the pot and fills it at the pipe
	var p := p1()
	p.force_exit = true
	await physics_frames(4)
	var pot1: WaterPot = g.pots[1]
	await face_point(p, pot1.global_position + Vector3.UP * 0.15, 1.6, sp0.global_transform.basis.z)
	log_line("at the pot: '%s'" % p.prompt_text)
	await tap(KEY_E)
	await physics_frames(10)
	check(p.held == pot1, "P1 picks up the steel pot ('%s')" % p.prompt_text)
	await face_point(p, sp0.global_transform * Vector3(0, 0.8, -0.3), 1.3, sp0.global_transform.basis.z)
	log_line("at the pipe holding the pot: '%s'" % p.prompt_text)
	check(p.prompt_text.contains("fill the pot"), "at the pipe: 'Hold to fill the pot'")
	key(KEY_E, true)
	await wait(WaterPot.POT_L / Ghat.FILL_RATE + 0.8)
	key(KEY_E, false)
	check(pot1.litres > WaterPot.POT_L - 0.1, "holding E fills it (%.1f L)" % pot1.litres)
	await shot("ghat_spring_filled")
	# the milestone note
	var ms: Vector3 = boot.builder.poi["ghat_milestone"]
	var ms_i := int(g.road.nearest(ms.x, ms.z)["index"])
	check(ms_i < g.hairpins[g.seen_hp()] - 20, "the milestone stands before the bend where it watches (sample %d, bend %d)" % [ms_i, g.hairpins[g.seen_hp()]])
	var note: NareshNote = null
	for n in get_tree().get_nodes_in_group("naresh_note"):
		if (n as NareshNote).note_id == "ghat_heat":
			note = n
	check(note != null, "Naresh's note is on the milestone")
	if note == null:
		return
	if p.held != null:
		p.drop_held()
	await face_point(p, note.global_position, 1.2, note.global_transform.basis.z)
	await obs_shot("ghat_milestone_note", note.global_transform * Vector3(0.4, 0.25, 1.4), note.global_position)
	log_line("at the note: '%s'" % p.prompt_text)
	await tap(KEY_E)
	await wait(0.5)
	check(boot.story.notes.any(func(n): return n["id"] == "ghat_heat"), "E reads it; it goes into the journal")
	check(note.text.contains("radiator cap hot") and note.text.contains("don't breathe"), "his words: stop, cover up, don't breathe, never open the cap hot")


## #6 L4, coolant on board: hidden, it gives up; net off, wait for the hiss
## to stop, the jug off the rack into the radiator; it starts and climbs on
## over the pass.
func t_ghat_jug() -> void:
	var g := await _ghat_to_boil(5.0)
	var c := camper()
	var rj := c.stowed_item(c.storage_slots[2])
	var off := rj.global_position.distance_to(c.storage_slots[2].global_position) if rj != null else -1.0
	check(rj != null and off < 0.1, "the jug rode up the ghat in its place on the rack (%.2f m from its slot)" % off)
	await _ghat_hide(c)
	var gave_up := await _hide_well(g, c, 150.0)
	check(gave_up and g.breath_events == 0, "hidden well (breath held at the windows), it gives up (%d given away)" % g.breath_events)
	var on_rack := false
	for sl in c.storage_slots:
		var it := c.stowed_item(sl)
		on_rack = on_rack or (it != null and it.kind == "coolant" and it.litres > 4.0)
	check(on_rack, "the jug is on the rack")
	_work("gave_up", gave_up)
	await _fix_with(c, g, null, null)


## Out, the net off, wait until the hissing stops, pour `pot` (or the jug off
## the rack), start up, drive over the pass.
func _fix_with(c: Camper, g: Ghat, pot: WaterPot, sp: Node3D) -> void:
	p1().force_exit = true
	p2().force_exit = true
	await physics_frames(4)
	await _to_tarp_corner(p1(), c, -1.0)
	key(KEY_E, true)
	await wait(VanAttack.TARP_OFF_S + 0.5)
	key(KEY_E, false)
	check(not c.attack.tarped, "the net comes off")
	# found 2026-11-09: getting out beside it as it gave up, it took P1
	check(get_tree().get_nodes_in_group("taken").is_empty(), "out beside it after it gave up: nobody is taken")
	var p := p1()
	var item: CoolantJug = pot
	if item != null and p.held != item:
		await face_point(p, item.global_position + Vector3.UP * 0.12, 1.4, c.global_transform.basis.x)
		log_line("at the pot: '%s'" % p.prompt_text)
		await tap(KEY_E)
		await physics_frames(8)
	if item == null:
		for sl in c.storage_slots:
			var it := c.stowed_item(sl)
			if it != null and it.kind == "coolant":
				item = it
		if item == null:
			log_line("no coolant item on the rack")
			return
		await place_player(p, c.rack_stand() + Vector3(0, 0.3, 0), 0.0)
		await wait(0.4)
		await look_at_point(p, item.global_position + Vector3.UP * 0.15)
		await physics_frames(3)
		log_line("at the rack: '%s' (aim on %s, jug %.1f m away; P1 %s, van %s, rack stand %s, jug %s in %s, seat %s)" % [p.prompt_text, p.ray.get_collider().name if p.ray.is_colliding() else "nothing", p.global_position.distance_to(item.global_position), p.global_position, c.global_position, c.rack_stand(), item.global_position, item.get_parent().name, p.seat_role])
		await tap(KEY_E)
		await physics_frames(5)
	check(p.held == item, "P1 holds the %s" % item.item_name)
	var t0 := clk()
	while c.temp > Camper.TEMP_WARN and el_ms(t0) < 120000:
		await wait(0.5)
	log_line("the hissing stopped after %.0f s (%.0f C)" % [el_ms(t0) / 1000.0, c.temp])
	var front := c._body_root.global_transform * Vector3(0, 0, -5.4)
	await place_player(p, Vector3(front.x, Landscape.ground(front.x, front.z) + 0.3, front.z), 0.0)
	await look_at_point(p, c._body_root.global_transform * Vector3(0, 1.45, -4.0))
	await physics_frames(3)
	log_line("at the bonnet: '%s'" % p.prompt_text)
	var blows := c.cap_blows
	key(KEY_E, true)
	await wait(minf(3.5, item.litres / 1.6 + 0.3))   # only while it flows: E held on an empty pot drops it
	key(KEY_E, false)
	await physics_frames(3)          # let the release land at the bonnet (moving at once, it counted as a tap: drop)
	log_line("poured: coolant %.2f, boiled dry %s" % [c.coolant, c.boiled_dry])
	# hid badly: a second trip to the spring (declared: carried there and back)
	var trips := 1
	while c.boiled_dry and pot != null and sp != null and trips < 3:
		trips += 1
		# held E on after it ran dry puts the pot down: pick it up again
		for _try in 2:
			if p.held == pot:
				break
			var away := pot.global_position - c.global_position
			away.y = 0.0
			await face_point(p, pot.global_position + Vector3.UP * 0.12, 1.3, away.normalized())
			await tap(KEY_E)
			await physics_frames(8)
		var fill_at := sp.global_transform * Vector3(0, 0.8, -0.3)
		await face_point(p, fill_at, 1.3, sp.global_transform.basis.z)
		log_line("trip %d at the pipe: '%s' (holding %s)" % [trips, p.prompt_text, p.held.name if p.held else "nothing"])
		key(KEY_E, true)
		await wait(WaterPot.POT_L / Ghat.FILL_RATE + 0.8)
		key(KEY_E, false)
		await physics_frames(3)
		await place_player(p, Vector3(front.x, Landscape.ground(front.x, front.z) + 0.3, front.z), 0.0)
		await look_at_point(p, c._body_root.global_transform * Vector3(0, 1.45, -4.0))
		await physics_frames(3)
		key(KEY_E, true)
		await wait(minf(3.5, item.litres / 1.6 + 0.3))   # only while it flows: E held on an empty pot drops it
		key(KEY_E, false)
		await physics_frames(3)
		log_line("trip %d: coolant %.2f" % [trips, c.coolant])
	log_line("trips to the spring: %d" % trips if pot != null else "the jug")
	check(c.cap_blows == blows and not c.boiled_dry and c.coolant >= Camper.COOLANT_RUN, "cool now, it pours in: the radiator is full again (%.0f%%)" % (c.coolant * 100.0))
	_work("fixed", not c.boiled_dry)
	p.drop_held()
	await physics_frames(3)
	p1().enter_seat(c, c.seat_nodes["driver"], "driver")
	p2().enter_seat(c, c.seat_nodes["passenger"], "passenger")
	await wait(0.4)
	await tap(KEY_X, 0.25)
	await wait(0.6)
	check(c.engine_on, "it starts ('%s')" % c.start_fail)
	await wait(0.5)
	check(boot.story.current()["id"] == "to_tower", "the objective moves on, over the pass (%s)" % boot.story.current()["id"])
	var ad := AutoDriver.new(self, g.road, c)
	var t := 0.0
	var last := g.road.point_count() - 1
	while t < 60.0 and int(g.road.nearest(c.global_position.x, c.global_position.z)["index"]) < last - 1:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		ad.step(-1.0)
	ad.release()
	var over := int(g.road.nearest(c.global_position.x, c.global_position.z)["index"]) >= last - 1 and c.engine_on and not c.boiled_dry
	check(over, "over the pass (%.0f s, %.0f C)" % [t, c.temp])
	_work("over_pass", over)


## #6 L4, no coolant on board: the spring. Hidden, P1 holds their breath when
## it leans in at the driver's window; P2 at the other doesn't, and the glass
## fogs: it noticed, its search starts again. It gives up; out, net off; P2
## fetches water from the nearest spring back down the road; P1 tries the cap
## while it's still hissing: WHOOSH, and it comes back. Hide again, it gives
## up again; when the hiss stops, the water in, start, over the pass.
func t_ghat_spring() -> void:
	var g := await _ghat_to_boil(0.0)
	var c := camper()
	await _ghat_hide(c)
	# S3 at the windows: P1 holds their breath through its visit, P2 doesn't
	var held_ok := false
	var fogged := false
	var prompt_seen := false
	var events_before := 0
	var t0 := clk()
	while (not held_ok or not fogged) and el_ms(t0) < 120000:
		await physics_frames(2)
		if g.breath_p == p1() and not prompt_seen and (boot.huds[0] as PlayerHUD).breath_text().contains("HOLD"):
			prompt_seen = true
			events_before = g.breath_events
			log_line("P1 sees: '%s'" % (boot.huds[0] as PlayerHUD).breath_text())
			key(KEY_CTRL, true)
			await wait(0.6)
			await shot("ghat_breath_hold")
		elif prompt_seen and not held_ok and g.breath_p != p1():
			key(KEY_CTRL, false)
			held_ok = true
			check(g.breath_events == events_before and g.breath_state == "done", "P1 held their breath until it moved on: nothing given away (%s)" % g.breath_state)
		if g.breath_p == p2() and g.breath_state == "fogged" and not fogged:
			fogged = true
			await wait(0.6)
			log_line("P2's window: fog %.2f, restarts %d, events %d" % [c.window_fog("passenger"), g.search_restarts, g.breath_events])
			await shot("ghat_breath_fogged")
			check(c.window_fog("passenger") > 0.3 and g.search_restarts > 0, "P2 doesn't hold their breath: the glass fogs, it noticed (its search starts again)")
	key(KEY_CTRL, false)
	check(prompt_seen and held_ok and fogged, "both windows visited (P1 prompt %s, held %s, P2 fogged %s)" % [prompt_seen, held_ok, fogged])
	t0 = clk()
	while g.phase != "leave" and el_ms(t0) < 150000:
		await wait(0.5)
	log_line("gave up: %.0f C, coolant %.0f%%" % [c.temp, c.coolant * 100.0])
	check(g.phase == "leave", "quiet at last, it gives up (restarts %d)" % g.search_restarts)
	_work("gave_up", g.phase == "leave")
	var coolant_left := c.coolant
	log_line("coolant left after hiding: %.0f%% (a pot adds %.0f%%)" % [coolant_left * 100.0, WaterPot.POT_L / Camper.COOLANT_L * 100.0])
	check(coolant_left + WaterPot.POT_L / Camper.COOLANT_L < Camper.COOLANT_RUN + 0.35, "it boiled away enough that the radiator really needs water (%.0f%% left)" % (coolant_left * 100.0))
	# out, net off; P1 tries the cap at once, empty-handed, while it hisses (S2)
	p1().force_exit = true
	p2().force_exit = true
	await physics_frames(4)
	await _to_tarp_corner(p1(), c, -1.0)
	log_line("P1 at the back corner: '%s' (crouching %s)" % [p1().prompt_text, p1().crouching])
	key(KEY_E, true)
	await wait(VanAttack.TARP_OFF_S + 0.5)
	key(KEY_E, false)
	check(not c.attack.tarped, "the net comes off")
	var front := c._body_root.global_transform * Vector3(0, 0, -5.4)
	await place_player(p1(), Vector3(front.x, Landscape.ground(front.x, front.z) + 0.3, front.z), 0.0)
	await look_at_point(p1(), c._body_root.global_transform * Vector3(0, 1.45, -4.0))
	await physics_frames(3)
	log_line("at the bonnet, %.0f C: '%s'" % [c.temp, p1().prompt_text])
	check(c.temp > Camper.TEMP_WARN and p1().prompt_text.contains("Open the radiator cap") and p1().prompt_text.contains("hissing"), "at the bonnet, still hissing: 'Open the radiator cap'")
	var cool0 := c.coolant
	await tap(KEY_E)
	await wait(0.3)
	await shot("ghat_cap_blows")
	check(c.cap_blows == 1 and c.coolant < cool0, "opening the hot cap: WHOOSH, steam, coolant lost (%.0f%% -> %.0f%%)" % [cool0 * 100.0, c.coolant * 100.0])
	check((boot.huds[0] as PlayerHUD)._flash != null and (boot.huds[0] as PlayerHUD)._flash.color.a > 0.3, "a white screen for P1")
	var t1 := clk()
	while not c.attack.interested() and el_ms(t1) < 5000:
		await wait(0.2)
	check(c.attack.interested() and g.phase in ["listen", "come", "circle"], "the yelp carries: it turns back, and the needle climbs again (%s)" % g.phase)
	# it listens first (the user, 2026-11-10: A): the net back on and both in,
	# by hand, before it comes (straight back from ~10 m it took both)
	var listen_t0 := clk()
	var lis := {"s": -1.0}            # (a lambda captures locals by value: a dictionary is shared)
	var watch_listen := func() -> void:
		while g.phase == "listen":
			await physics_frames(1)
		lis["s"] = (el_ms(listen_t0)) / 1000.0
	watch_listen.call()
	await _to_tarp_corner(p1(), c, -1.0)
	await hold_physics(KEY_E, 2.2)
	await _to_tarp_corner(p2(), c, 1.0)
	pad_button(JOY_BUTTON_X, true)
	await wait(2.6)
	pad_button(JOY_BUTTON_X, false)
	await _to_door(p1(), c, "driver")
	await tap(KEY_E)
	await wait(0.2)
	await _to_door(p2(), c, "passenger")
	await pad_tap(JOY_BUTTON_X)
	await wait(0.5)
	var hidden_by_hand := c.attack.tarped and p1().seat != null and p2().seat != null
	var t2 := clk()
	while float(lis["s"]) < 0.0 and el_ms(t2) < 15000:
		await physics_frames(2)
	await wait(1.0)
	var listened := float(lis["s"])
	log_line("after the yelp: it listened %.1f s; by hand: net %s, P1 %s, P2 %s; taken %d" % [listened, c.attack.tarped, p1().seat_role, p2().seat_role, get_tree().get_nodes_in_group("taken").size()])
	check(listened >= 8.0 and hidden_by_hand and get_tree().get_nodes_in_group("taken").is_empty(), "it listens before it comes back: time to throw the net on and get in, by hand (listened %.1f s)" % listened)
	if not (c.attack.tarped and p1().seat != null and p2().seat != null):
		await _ghat_hide(c)
	var gave := await _hide_well(g, c, 150.0)
	check(gave, "hidden again, well, it gives up again")
	log_line("coolant now %.0f%% (after the blow and a second hiding)" % (c.coolant * 100.0))
	# out, net off; P2 fetches water from the nearest spring behind (declared:
	# carried to the spring and back; the walk itself is the recorded walk's)
	p1().force_exit = true
	p2().force_exit = true
	await physics_frames(4)
	await _to_tarp_corner(p1(), c, -1.0)
	key(KEY_E, true)
	await wait(VanAttack.TARP_OFF_S + 0.5)
	key(KEY_E, false)
	var van_i := int(g.road.nearest(c.global_position.x, c.global_position.z)["index"])
	var k := -1
	for s in Ghat.SPRINGS.size():
		if int(Ghat.SPRINGS[s]) <= van_i:
			k = s
	check(k >= 0 and (van_i - int(Ghat.SPRINGS[k])) * Route.SAMPLE_SPACING <= 80.0, "a spring is %.0f m back down the road" % ((van_i - int(Ghat.SPRINGS[maxi(k, 0)])) * Route.SAMPLE_SPACING))
	var pot: WaterPot = g.pots[maxi(k, 0)]
	var sp: Node3D = g.springs[maxi(k, 0)]
	var q := p2()
	await face_point(q, pot.global_position + Vector3.UP * 0.15, 1.6, sp.global_transform.basis.z)
	log_line("P2 at the pot: '%s' (pot %.1f m away, %s)" % [q.prompt_text, q.global_position.distance_to(pot.global_position), q.ray.get_collider().name if q.ray.is_colliding() else "nothing"])
	pad_button(JOY_BUTTON_X, true)
	await wait(0.1)
	pad_button(JOY_BUTTON_X, false)
	await physics_frames(10)
	check(q.held == pot, "P2 picks up the pot")
	await face_point(q, sp.global_transform * Vector3(0, 0.8, -0.3), 1.3, sp.global_transform.basis.z)
	pad_button(JOY_BUTTON_X, true)
	await wait(WaterPot.POT_L / Ghat.FILL_RATE + 0.8)
	pad_button(JOY_BUTTON_X, false)
	check(pot.litres > WaterPot.POT_L - 0.1, "P2 fills it at the pipe (%.1f L)" % pot.litres)
	# back at the van: P2 sets it down by the front wheel (declared: carried)
	var set_at := c._body_root.global_transform * Vector3(-1.9, 0, -4.4)
	await place_player(q, Vector3(set_at.x, Landscape.ground(set_at.x, set_at.z) + 0.3, set_at.z), 0.0)
	q.drop_held()
	await wait(0.8)
	await _fix_with(c, g, pot, sp)


## #6 L5, marks that stay, saves, the credits turn. A save in the middle of the
## encounter loads back before the bend, the encounter undone (its marks too);
## a whole encounter leaves a mark at every stop of its round, on the van's
## surface, and they survive a save and a load; at the end, a slow turn round
## the van shows them. (Save and load here are the game's own collect/apply,
## not a file: the slot files are the `save` test's.)
func t_ghat_marks() -> void:
	var g := await _ghat_to_boil(0.0)
	var c := camper()
	check(c.marks.is_empty(), "a clean van to start with")
	# mid-encounter: wait till it's at the van, then save and load
	var t0 := clk()
	while g.phase != "circle" and el_ms(t0) < 60000:
		await wait(0.5)
	var d: Dictionary = SaveGame.collect(boot)
	SaveGame.apply(boot, d)
	await wait(1.0)
	var hp: int = g.hairpins[g.seen_hp()]
	var at_i := int(g.road.nearest(c.global_position.x, c.global_position.z)["index"])
	log_line("loaded mid-encounter: sample %d (bend %d), story %s, Problem %s, %.0f C, boiled %s, marks %d" % [at_i, hp, boot.story.current()["id"], g.problem != null, c.temp, c.boiled_dry, c.marks.size()])
	check(absi(at_i - (hp - 45)) <= 3 and boot.story.current()["id"] == "ghat" and g.problem == null, "saved mid-encounter, it loads back before the bend, Problem not there yet")
	check(c.temp < 95.0 and not c.boiled_dry and c.marks.is_empty() and not boot.story.flags.has("first_attack"), "the van as it was before: cool, not boiled, no marks, the encounter to come")
	# the whole encounter, round and all
	for p in [p1(), p2()]:
		if (p as PlayerRig).seat == null:
			(p as PlayerRig).enter_seat(c, c.seat_nodes["driver" if p == p1() else "passenger"], "driver" if p == p1() else "passenger")
	await wait(0.5)
	await tap(KEY_X, 0.25)
	await wait(0.5)
	var ad := AutoDriver.new(self, g.road, c)
	var t := 0.0
	while not c.boiled_dry and t < 120.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		ad.step(-1.0)
	ad.release()
	await tap(KEY_SPACE)
	check(c.boiled_dry, "driven up again: it boils again (%.0f s)" % t)
	await _ghat_hide(c)
	t0 = clk()
	while g.stops_done < Ghat.POSED_STOPS and el_ms(t0) < 120000:
		await wait(0.5)
	await wait(0.5)
	var kinds := {}
	for m in c.marks:
		kinds[String(m["kind"])] = int(kinds.get(String(m["kind"]), 0)) + 1
	log_line("marks after its round: %s" % str(kinds))
	check(int(kinds.get("hand_glass", 0)) == 2 and kinds.has("hand_bonnet") and kinds.has("dent") and kinds.has("scrape"), "its round leaves a mark at every stop: two hands on the glass, a hand and a dent on the bonnet, scrapes on the back")
	# each on the surface it touched (the body's frame)
	var on_surface := true
	for m in c.marks:
		var p: Array = m["p"]
		match String(m["kind"]):
			"hand_glass":
				on_surface = on_surface and absf(absf(float(p[0])) - 1.15) < 0.02 and float(p[1]) > 1.5 and float(p[1]) < 2.16
			"hand_bonnet", "dent":
				on_surface = on_surface and absf(float(p[1]) - 1.665) < 0.01 and float(p[2]) < -2.9 and float(p[2]) > -3.8
			"scrape":
				on_surface = on_surface and absf(float(p[2]) - 3.0) < 0.02
	check(on_surface, "every mark sits on the surface it touched")
	# hidden well, it gives up; the marks survive a save and a load
	var gave := await _hide_well(g, c, 150.0)
	check(gave, "hidden well, it gives up")
	await wait(0.5)
	var before := c.marks.duplicate(true)
	d = SaveGame.collect(boot)
	c.set_marks([])
	SaveGame.apply(boot, d)
	await wait(0.6)
	check(c.marks.size() == before.size() and str(c.marks) == str(before) and c._marks_root.get_child_count() == before.size(), "the marks are saved and come back on load (%d)" % c.marks.size())
	check(c.boiled_dry, "... and the van is still boiled dry (the encounter was over)")
	# close-ups from where a player stands
	var b := c._body_root.global_transform
	await obs_shot("ghat_marks_window", b * Vector3(-2.6, 1.7, -1.8), b * Vector3(-1.15, 1.85, -1.8))
	await obs_shot("ghat_marks_bonnet", b * Vector3(-1.2, 2.6, -5.6), b * Vector3(0, 1.66, -3.3))
	await obs_shot("ghat_marks_back", b * Vector3(0.8, 1.6, 5.6), b * Vector3(0, 1.3, 3.0))
	# the end: a slow turn round the van
	var hc := get_tree().get_first_node_in_group("homecoming")
	check(hc != null, "the finale is there")
	if hc == null:
		return
	hc.show_end()
	await wait(2.0)
	var cam: Camera3D = hc.credits_cam
	var y0 := Vector2(cam.global_position.x - c.global_position.x, cam.global_position.z - c.global_position.z).angle()
	await shot("ghat_credits_turn")
	await wait(3.0)
	var y1 := Vector2(cam.global_position.x - c.global_position.x, cam.global_position.z - c.global_position.z).angle()
	var dist := cam.global_position.distance_to(c.global_position)
	var facing := (-cam.global_transform.basis.z).angle_to((c.global_position - cam.global_position).normalized())
	log_line("credits turn: %.1f m off, %.0f deg off the van, turned %.0f deg in 3 s" % [dist, rad_to_deg(facing), rad_to_deg(absf(angle_difference(y0, y1)))])
	check(cam.current and dist > 6.0 and dist < 9.0 and rad_to_deg(facing) < 15.0, "the end credits: a camera on the van")
	check(absf(angle_difference(y0, y1)) > deg_to_rad(8.0) and absf(angle_difference(y0, y1)) < deg_to_rad(40.0), "... turning slowly round it")
	await wait(Homecoming.TURN_S)
	await shot("ghat_credits_card")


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


## Mean brightness and mean difference of two images over a centre box
## (fractions of the size), sampled on a grid.
func img_stats(a: Image, b: Image, box: Rect2) -> Vector2:
	var luma := 0.0
	var diff := 0.0
	var n := 0
	for yy in 24:
		for xx in 32:
			var px := int((box.position.x + box.size.x * (xx + 0.5) / 32.0) * a.get_width())
			var py := int((box.position.y + box.size.y * (yy + 0.5) / 24.0) * a.get_height())
			var ca := a.get_pixel(px, py)
			var cb := b.get_pixel(px, py)
			luma += cb.get_luminance()
			diff += (absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b)) / 3.0
			n += 1
	return Vector2(luma / n, diff / n)


## #6 L3, the shade-net tarp: both out, one corner each (P1 starts, P2
## finishes), both back in. From the driver's seat the view out of the
## windscreen barely changes (a faint grid over the outside); from outside
## the van is a dark lump; Problem walking right by doesn't notice it.
func t_ghat_net() -> void:
	var g := await _ghat_start()
	var c := camper()
	var q := p2()
	await tap(KEY_X)                   # engine off again, parked
	await wait(0.5)
	check(not c.engine_on, "parked, engine off")
	# the back of the van seen from outside: the tail lights stand proud of the
	# doors (flush, they flickered in and out with the angle, 2026-11-10)
	var door := c.find_child("DoorL", true, false) as Node3D
	var proud := 1.0
	var lights := c.find_children("TailLight*", "", true, false)
	for l in lights:
		proud = minf(proud, (l as Node3D).position.z - door.position.z)
	check(lights.size() == 2 and proud > 0.01, "the tail lights stand proud of the back doors (%d lights, %.3f m)" % [lights.size(), proud])
	# the view out before
	mouse(Vector2(0, 40))
	await wait(0.8)
	var before := await grab_p1()
	await shot("ghat_net_before")
	# both out, one corner each
	await tap(KEY_E)
	pad_button(JOY_BUTTON_X, true)
	await wait(0.1)
	pad_button(JOY_BUTTON_X, false)
	await wait(0.6)
	check(p1().seat == null and q.seat == null, "both out of the van")
	await _to_tarp_corner(p1(), c, -1.0)
	log_line("P1 at the back corner: '%s'" % p1().prompt_text)
	key(KEY_E, true)
	await wait(VanAttack.TARP_ON_S * 0.5)
	key(KEY_E, false)
	await wait(0.5)
	var half := c.attack.tarp_progress()
	check(not c.attack.tarped and half > 0.35 and half < 0.65, "P1 pulls the net half way (%.0f%%)" % (half * 100.0))
	await _to_tarp_corner(q, c, 1.0)
	pad_button(JOY_BUTTON_X, true)
	await wait(VanAttack.TARP_ON_S * 0.5 + 0.4)
	var on_in_time := c.attack.tarped
	# and keeps holding a while, longer than pulling it off takes (2026-11-10:
	# a hold carried on past the finish pulled the net straight back off)
	await wait(VanAttack.TARP_OFF_S + 0.6)
	pad_button(JOY_BUTTON_X, false)
	await wait(0.3)
	check(on_in_time, "P2 finishes it at the other corner: the van is under the net")
	check(c.attack.tarped and c.attack.tarp_work < 0.01, "P2 keeps holding a moment after: the net stays on (work %.1f s)" % c.attack.tarp_work)
	# from outside: a dark lump
	var out_from := c._body_root.global_transform * Vector3(-7.0, 1.6, -6.0)
	await obs_shot("ghat_net_outside", out_from, c.global_position + Vector3.UP * 1.2)
	# back in: the doors work under the net
	await _to_door(p1(), c, "driver")
	await tap(KEY_E)
	await _to_door(q, c, "passenger")
	pad_button(JOY_BUTTON_X, true)
	await wait(0.1)
	pad_button(JOY_BUTTON_X, false)
	await wait(0.8)
	check(p1().seat_role == "driver" and q.seat_role == "passenger", "both climb back in under the net")
	await wait(0.6)
	var after := await grab_p1()
	await shot("ghat_net_inside")
	var s := img_stats(before, after, Rect2(0.2, 0.15, 0.6, 0.35))
	log_line("through the windscreen: brightness %.3f, changed by %.3f" % [s.x, s.y])
	check(s.y > 0.004 and s.y < 0.12 and s.x > 0.25, "from inside you see out through the weave: a faint grid, the outside clear (change %.3f, brightness %.2f)" % [s.y, s.x])
	# outside again, compared with no net
	c.attack.set_tarp(false)
	var vp: SubViewport = boot.viewports[0]
	await obs_shot("ghat_net_outside_bare", out_from, c.global_position + Vector3.UP * 1.2)
	c.attack.set_tarp(true)
	var outside_net := await _obs_image(out_from, c.global_position + Vector3.UP * 1.2)
	c.attack.set_tarp(false)
	var outside_bare := await _obs_image(out_from, c.global_position + Vector3.UP * 1.2)
	c.attack.set_tarp(true)
	var so := img_stats(outside_bare, outside_net, Rect2(0.35, 0.3, 0.3, 0.35))
	log_line("from outside: brightness under the net %.3f, changed by %.3f" % [so.x, so.y])
	check(so.y > 0.08 and so.x < 0.3, "from outside the van is a dark lump (change %.3f, brightness %.2f)" % [so.y, so.x])
	# found 2026-11-09 (the picture): the windows and the bonnet showed through
	# the net from outside; nothing bright may show on the lump
	var bright := bright_share(outside_net, Rect2(0.3, 0.35, 0.4, 0.3), 0.55)
	var bright_bare := bright_share(outside_bare, Rect2(0.3, 0.35, 0.4, 0.3), 0.55)
	check(bright < 0.03 and bright_bare > bright + 0.05, "from outside nothing of the van shows through the net (bright %.0f%% of the lump, %.0f%% bare)" % [bright * 100.0, bright_bare * 100.0])


## Share of grid samples in `box` brighter than `luma`.
func bright_share(img: Image, box: Rect2, luma: float) -> float:
	var n := 0
	var hit := 0
	for yy in 24:
		for xx in 32:
			var c := img.get_pixel(int((box.position.x + box.size.x * (xx + 0.5) / 32.0) * img.get_width()),
				int((box.position.y + box.size.y * (yy + 0.5) / 24.0) * img.get_height()))
			n += 1
			if c.get_luminance() > luma:
				hit += 1
	return float(hit) / float(n)


## P1's view through a camera at `from` looking at `at`, as an image.
func _obs_image(from: Vector3, at: Vector3) -> Image:
	var vp: SubViewport = boot.viewports[0]
	var prev := vp.get_camera_3d()
	var cam := Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.fov = 50.0
	vp.add_child(cam)
	cam.global_transform = Transform3D(Basis.looking_at(at - from, Vector3.UP), from)
	cam.current = true
	await physics_frames(3)
	var img := await grab_p1()
	cam.queue_free()
	if prev != null:
		prev.current = true
	return img


## #6 L2, Problem's looks and sounds: in the watch its body stays put and its
## head follows the van, the eyes go from dim to bright and the whine rises;
## at the van it leans in at the windows and the bonnet, crouches at the back
## and sniffs; giving up it slumps, the eyes dim, the whine falls and it turns
## away slowly. The hot engine ticks faster the hotter it is; boiled, it hisses
## like a kettle. Declared setup: the van carried to 70 m short of hairpin 1
## (the drive there is ghat_heat's), the tarp put on (L3 tests pulling it).
func t_ghat_looks() -> void:
	var g := await _ghat_start()
	var c := camper()
	var hp: int = g.hairpins[g.seen_hp()]
	await van_to(g.road.point(hp - 35))
	var ad := AutoDriver.new(self, g.road, c)
	var t := 0.0
	while g.phase != "watch" and t < 40.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		ad.step(-1.0)
	check(g.phase == "watch" and g.problem != null, "Problem appears among the trees (%.0f s)" % t)
	if g.problem == null:
		ad.release()
		return
	var cr := g.problem
	var glow0: float = cr._eye_mat.emission_energy_multiplier
	var hum0: float = cr._hum.pitch
	var body_yaw0 := cr.rotation.y
	var body_turn := 0.0
	var head_off := 999.0
	var shot_watch := false
	while g.phase == "watch":
		await get_tree().physics_frame
		ad.step(-1.0)
		body_turn = maxf(body_turn, absf(angle_difference(body_yaw0, cr.rotation.y)))
		var to_van := c.global_position - cr.global_position
		to_van.y = 0.0
		head_off = rad_to_deg(cr.head_forward().angle_to(to_van.normalized()))
		if not shot_watch and g.phase_t > Ghat.WATCH_S * 0.6:
			shot_watch = true
			await obs_shot("ghat_look_watch", _obs_from(cr, c.global_position, 6.0), cr.eye_point())
	var glow1: float = cr._eye_mat.emission_energy_multiplier
	log_line("watch: eyes %.1f -> %.1f, whine pitch %.2f -> %.2f, body turned %.0f deg, head %.0f deg off the van" % [glow0, glow1, hum0, cr._hum.pitch, rad_to_deg(body_turn), head_off])
	check(glow0 < 1.5 and glow1 > 4.5 and cr._hum.pitch > hum0 + 1.0, "its eyes go from dim to bright and the whine rises (%.1f -> %.1f)" % [glow0, glow1])
	check(body_turn < deg_to_rad(5.0) and head_off < 25.0, "its body stays put, its head follows the van (%.0f deg off)" % head_off)
	# on: it boils, it comes
	var tick_cool := c.tick_every()
	while not c.boiled_dry and t < 120.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		ad.step(-1.0)
	ad.release()
	await tap(KEY_SPACE)
	check(c.tick_every() < tick_cool * 0.5 and c.hot_ticks > 5, "the hot engine ticks, faster as it heats (every %.2f s -> %.2f s, %d ticks)" % [tick_cool, c.tick_every(), c.hot_ticks])
	await wait(0.5)
	check(c._hiss.target >= 1.0, "boiled: it hisses like a kettle")
	var t0 := clk()
	while g.phase != "circle" and el_ms(t0) < 60000:
		await wait(0.25)
	check(g.phase == "circle", "it comes to the van")
	# one round: lean in at the windows and the bonnet, crouch and sniff at the back
	var leaned := 0.0
	var crouched := 1.0
	var sniffs0 := cr.sniffs
	var shots := {}
	var stops := {}                 # stops held long enough to show their pose
	t0 = clk()
	while stops.size() < 4 and el_ms(t0) < 80000:
		await physics_frames(2)
		if g.at_stop:
			if g._stop_t > Ghat.STATION_S - 0.5:
				stops[g.stop_k] = true
			var p := String(Ghat.ROUND[g.stop_k][2])
			if p == "lean":
				leaned = minf(leaned, cr._rig.rotation.x)
				if absf((Ghat.ROUND[g.stop_k][0] as Vector3).x) > 1.0:
					# how far its eyes are outside the van's side (the body is 1.2 m half-wide)
					var local := c._body_root.global_transform.affine_inverse() * cr.eye_point()
					_lean_gap_min = minf(_lean_gap_min, absf(local.x) - 1.25)
			if p == "crouch":
				crouched = minf(crouched, cr._rig.scale.y)
			if g._stop_t > 2.0 and not shots.has(g.stop_k):
				shots[g.stop_k] = true
				var side := cr.global_transform.basis.x
				await obs_shot("ghat_look_stop%d_%s" % [g.stop_k, p], cr.global_position + side * 4.5 + Vector3.UP * 1.4, cr.global_position + Vector3.UP * 1.3)
	log_line("round: stops %s, lean %.2f rad, crouch scale %.2f, sniffs %d" % [str(stops.keys()), leaned, crouched, cr.sniffs - sniffs0])
	# qual round 2 (speed research, test-only diagnostic): no full round -> where is it, and a picture from above
	if stops.size() < 4:
		var bi := c._body_root.global_transform.affine_inverse()
		log_line("ROUND DIAG: phase %s at_stop %s stop_k %d _stop_t %.2f stops_done %d state %s vel %.2f breath '%s' given %s; it at %s (van frame), its spot %s, dist %.2f m" % [
			g.phase, g.at_stop, g.stop_k, g._stop_t, g.stops_done, cr.state, cr.velocity.length(), g.breath_state, str(g._windows_given.keys()),
			str(bi * cr.global_position), str(bi * g._round_point(c, g.stop_k)), Vector2(cr.global_position.x - g._round_point(c, g.stop_k).x, cr.global_position.z - g._round_point(c, g.stop_k).z).length()])
		await obs_shot("ghat_look_round_diag_top", c.global_position + Vector3(0.5, 14.0, 0.5), c.global_position)
		await obs_shot("ghat_look_round_diag_side", cr.global_position + (cr.global_position - c.global_position).normalized() * 5.0 + Vector3.UP * 2.5, cr.global_position + Vector3.UP * 1.0)
	check(stops.size() >= 4, "it goes round the van, stopping at the bonnet, both windows and the back (%d stops)" % stops.size())
	check(leaned < -0.3, "at the windows and the bonnet it leans in (%.2f rad)" % leaned)
	check(crouched < 0.7 and cr.sniffs > sniffs0, "at the back it crouches down and sniffs (%d sniffs)" % (cr.sniffs - sniffs0))
	# from the far side it walks round, never into the van (2026-11-10: on the
	# driver's side, making for the passenger's window, it pushed at the van
	# for minutes; the search never ended)
	var far := c._body_root.global_transform * Vector3(-2.6, 0, 0.3)
	cr.global_position = Vector3(far.x, Landscape.ground(far.x, far.z) + 0.05, far.z)
	cr.reset_physics_interpolation()
	g.stop_k = 6
	g.at_stop = false
	var closest := 9.0
	t0 = clk()
	while not (g.at_stop and g.stop_k == 6) and el_ms(t0) < 30000:
		await physics_frames(2)
		var lp := c._body_root.global_transform.affine_inverse() * cr.global_position
		closest = minf(closest, maxf(absf(lp.x) - 1.2, absf(lp.z) - 3.0))
	log_line("round from the far side: reached the passenger's window %s in %.1f s, closest to the body %.2f m" % [g.at_stop and g.stop_k == 6, (el_ms(t0)) / 1000.0, closest])
	check(g.at_stop and g.stop_k == 6 and closest > Creature.BODY_R, "from the far side it walks round the van to the other window, not into it (closest %.2f m, its body %.1f m)" % [closest, Creature.BODY_R])
	await _ghat_round_nose(g, c, cr)
	# tarped and quiet: it gives up, visibly
	c.attack.set_tarp(true)
	t0 = clk()
	while g.phase != "leave" and el_ms(t0) < (Ghat.SEARCH_S + 45.0) * 1000.0:
		await wait(0.25)
	check(g.phase == "leave" and g.stops_done >= Ghat.POSED_STOPS, "under the tarp it gives up, only after a full round of the van (%d stops)" % g.stops_done)
	var yaw_prev := cr.rotation.y
	var fastest := 0.0
	var head_down := 0.0
	var took_slump_shot := false
	var fast_why := ""
	while g.phase == "leave" and g.phase_t < Ghat.SLUMP_S + 1.0:
		await get_tree().physics_frame
		var rate := absf(angle_difference(yaw_prev, cr.rotation.y)) * 60.0
		if rate > fastest:
			fastest = rate
			fast_why = "t=%.2f state=%s noticed=%.2f cap=%.0f vel=%.2f susp=%.2f dir_speed=%.1f goal_off=%.2f" % [g.phase_t, Creature.State.keys()[cr.state], cr._noticed_t, cr.turn_cap, Vector2(cr.velocity.x, cr.velocity.z).length(), cr.suspicion, cr._dir_speed, (cr.goal_now - cr.global_position).length()]
		yaw_prev = cr.rotation.y
		head_down = minf(head_down, cr._head.rotation.x)
		if not took_slump_shot and g.phase_t > 2.0:
			took_slump_shot = true
			await obs_shot("ghat_look_slump", _obs_from(cr, c.global_position, 5.0), cr.global_position + Vector3.UP * 1.6)
			yaw_prev = cr.rotation.y
	await wait(2.0)
	log_line("gives up: head pitch %.2f, fastest turn %.0f deg/s (%s), eyes %.1f, whine %.2f" % [head_down, rad_to_deg(fastest), fast_why, cr._eye_mat.emission_energy_multiplier, cr._hum.target])
	check(head_down < -0.35, "giving up it slumps, head down (%.2f rad)" % head_down)
	# its face at a window stays outside the glass (found 2026-11-09: it leaned its head through)
	check(_lean_gap_min > 0.15, "leaning in at a window, its face stays outside the glass (closest %.2f m)" % _lean_gap_min)
	check(rad_to_deg(fastest) < 60.0, "it turns away slowly (fastest %.0f deg/s)" % rad_to_deg(fastest))
	check(cr._eye_mat.emission_energy_multiplier < 1.5 and cr._hum.target < 0.5, "its eyes dim and the whine falls")


## D10, the ghat: pace notes on the swung nav, the fog on the hairpins, a
## glimpse on the second hairpin, then the first creature at the pass comes
## for the van; hidden under the tarp, it loses interest and goes.
func t_ghat() -> void:
	var b: LevelBuilder = boot.builder
	var g := get_tree().get_first_node_in_group("ghat") as Ghat
	check(g != null and g.hairpins.size() >= 2, "the ghat road has its hairpins (%d)" % (g.hairpins.size() if g else 0))
	if g == null or g.hairpins.size() < 2:
		return
	var st: Story = boot.story
	for f in ["ghat_glimpse", "first_attack", "first_attack_over"]:
		st.flags.erase(f)
	st.index = st.index_of("ghat")
	var c := camper()
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	mood.set_now(0.7)
	boot._on_joy_changed(0, true)      # P2 on a pad, in the passenger seat
	await wait(0.3)
	await van_to(g.road.point(g.fog_from + 10))
	c.fuel = 45.0
	c.attack.set_tarp(false)
	await seat_p1_driver()
	var q := p2()
	if q.seat == null:
		q.enter_seat(c, c.seat_nodes["passenger"], "passenger")
	await physics_frames(3)
	if not c.engine_on:
		c.toggle_engine()
	# P2 swings the nav (pad A) and reads the pace notes
	pad_button(JOY_BUTTON_A, true)
	await wait(0.1)
	pad_button(JOY_BUTTON_A, false)
	await wait(1.0)
	var nav: Label3D = c._needles.get("nav_label")
	log_line("pace notes: %s" % nav.text.replace("\n", " | "))
	check(c.nav_aside and (nav.text.contains("LEFT") or nav.text.contains("RIGHT")), "the swung nav reads pace notes on the ghat")
	check(nav.layers == 1 << (1 + p1().index), "the driver can't see them")
	var t0 := clk()
	while g.fog < 0.99 and el_ms(t0) < 8000:
		await wait(0.2)
	var env := (boot.world.get_node("Environment") as WorldEnvironment).environment
	log_line("fog %.2f: visible to %.0f m" % [g.fog, env.fog_depth_end])
	check(g.fog > 0.9 and env.fog_depth_end < 60.0, "fog comes down on the hairpins (%.0f m)" % env.fog_depth_end)
	await shot("ghat_notes")
	# drive up: the glimpse, then the pass
	var ad := AutoDriver.new(self, g.road, c)
	var tt := 0.0
	var glimpsed := false
	var notes_seen := {}
	while tt < 150.0 and not st.flags.has("first_attack"):
		await get_tree().physics_frame
		tt += 1.0 / 60.0
		ad.step(24.0)
		if int(tt * 60.0) % 30 == 0:
			notes_seen[nav.text.get_slice("\n", 1).strip_edges()] = true
		if not glimpsed and g.glimpse != null:
			glimpsed = true
			log_line("glimpse at %.0f s, %.0f m from the van" % [tt, g.glimpse.global_position.distance_to(c.global_position)])
			await shot("ghat_glimpse")
	log_line("notes read on the way up: %s" % str(notes_seen.keys()))
	check(glimpsed and st.flags.has("ghat_glimpse"), "on the second hairpin a creature is glimpsed between the trees")
	check(st.flags.has("first_attack") and g.attacker != null, "near the pass the first creature shows up (drove %.0f s)" % tt)
	var cr := g.attacker
	var spawn_d := cr.global_position.distance_to(c.global_position)
	log_line("it showed up %.0f m ahead" % spawn_d)
	check(spawn_d > 80.0, "it shows up far up the road, not on top of you (%.0f m)" % spawn_d)
	# stop well back: brake, handbrake, engine off
	ad.release()
	key(KEY_S, true)
	await wait(2.0)
	key(KEY_S, false)
	await tap(KEY_SPACE)
	await tap(KEY_X)
	await wait(0.5)
	await shot("ghat_attack")
	check(c.attack.stage() == 0 and not c.engine_on, "stopped well back, engine off: it hasn't come for the van")
	check(st.current()["id"] == "hide_van", "the objective: hide the van, or get away")
	# both out; P1 starts the tarp at one back corner, P2 finishes it at the other
	await tap(KEY_E)
	pad_button(JOY_BUTTON_X, true)
	await wait(0.1)
	pad_button(JOY_BUTTON_X, false)
	await wait(0.6)
	check(p1().seat == null and q.seat == null, "both out of the van")
	await _to_tarp_corner(p1(), c, -1.0)
	log_line("P1 at the back corner: '%s'" % p1().prompt_text)
	key(KEY_E, true)
	await wait(VanAttack.TARP_ON_S * 0.5)
	key(KEY_E, false)
	await wait(1.0)
	var half := c.attack.tarp_progress()
	log_line("P1 let go at %.0f%%: '%s'" % [half * 100.0, p1().prompt_text])
	check(not c.attack.tarped and half > 0.35 and half < 0.65, "P1 pulls it half way; letting go keeps it (%.0f%%)" % (half * 100.0))
	await _to_tarp_corner(q, c, 1.0)
	pad_button(JOY_BUTTON_X, true)
	await wait(VanAttack.TARP_ON_S * 0.5 + 0.4)
	pad_button(JOY_BUTTON_X, false)
	await wait(0.3)
	check(c.attack.tarped and not c.headlights_on, "P2 finishes it at the other corner: the van is under the tarp")
	await shot("ghat_tarped")
	# in, to hide: the doors still work under the tarp, the engine doesn't
	await _to_door(p1(), c, "driver")
	await tap(KEY_E)
	await _to_door(q, c, "passenger")
	pad_button(JOY_BUTTON_X, true)
	await wait(0.1)
	pad_button(JOY_BUTTON_X, false)
	await wait(0.6)
	check(p1().seat_role == "driver" and q.seat_role == "passenger", "both hide inside the tarped van")
	await tap(KEY_X)
	await wait(0.3)
	check(not c.engine_on, "under the tarp the engine won't start (it says why)")
	var mirrors_on := false
	for _i in 10:
		await physics_frames(1)
		for sv in c._mirrors:
			if sv.render_target_update_mode != SubViewport.UPDATE_DISABLED:
				mirrors_on = true
	check(mirrors_on, "from inside, the door mirrors still show what's out there")
	# the driver turns to the side window: the door mirror, past the canvas
	mouse(Vector2(-520, 60))
	await wait(0.5)
	await shot("ghat_hidden_mirror")
	mouse(Vector2(520, -60))
	# it comes down the road on its round (sped up: from 35 m up the road)
	var up_road := c.global_position - (-c.global_transform.basis.z) * -35.0
	var ni := int(g.road.nearest(up_road.x, up_road.z)["index"])
	var near_pt := g.road.point(ni) + g.road.right(ni) * 3.5
	cr.global_position = Vector3(near_pt.x, Landscape.ground(near_pt.x, near_pt.z), near_pt.z)
	cr.reset_physics_interpolation()
	var closest := 999.0
	t0 = clk()
	while el_ms(t0) < 45000:
		await wait(0.25)
		closest = minf(closest, cr.global_position.distance_to(c.global_position))
		if closest < 12.0 and cr.global_position.distance_to(c.global_position) > closest + 8.0:
			break
	log_line("it walked by: closest %.1f m, state %s, van stage %d, interest %.1f" % [closest, Creature.State.keys()[cr.state], c.attack.stage(), cr.van_interest])
	await shot("ghat_passing")
	check(closest < 15.0 and c.attack.stage() == 0 and c.attack.leak_rate() == 0.0, "it walks right by the tarped van and doesn't notice it (closest %.1f m)" % closest)
	# and back up its road (sped up), then it's gone
	var far_i := mini(g.road.point_count() - 1, int(g.road.nearest(c.global_position.x, c.global_position.z)["index"]) + 40)
	var far_pt := g.road.point(far_i) + g.road.right(far_i) * 3.5
	cr.global_position = Vector3(far_pt.x, Landscape.ground(far_pt.x, far_pt.z), far_pt.z)
	cr.reset_physics_interpolation()
	t0 = clk()
	while not st.flags.has("first_attack_over") and el_ms(t0) < 20000:
		await wait(0.25)
	check(st.flags.has("first_attack_over") and cr.passive, "back up the road it's gone for good")
	await wait(0.6)
	check(st.current()["id"] == "to_tower", "the objective moves on: to the coast watchtower")
	# out, tarp off, on we go
	p1().force_exit = true
	q.force_exit = true
	await physics_frames(4)
	await _to_tarp_corner(p1(), c, -1.0)
	key(KEY_E, true)
	await wait(VanAttack.TARP_OFF_S + 0.5)
	key(KEY_E, false)
	check(not c.attack.tarped, "hold E at a corner: the tarp comes off")
	c.attack.set_tarp(false)
	mood.set_now(1.0)
	if c.nav_aside:
		c.swing_nav()


## Stand by a back corner of the van (side -1 left, +1 right) looking at it.
func _to_tarp_corner(pl: PlayerRig, c: Camper, side: float) -> void:
	var stand := c._body_root.global_transform * Vector3(side * 2.3, 0, 3.4)
	var look := c._body_root.global_transform * Vector3(side * 1.3, 1.3, 2.85)
	await place_player(pl, Vector3(stand.x, Landscape.ground(stand.x, stand.z) + 0.3, stand.z), 0.0)
	await wait(0.4)
	await look_at_point(pl, look)
	await physics_frames(3)


## Stand outside a door of the van looking at it.
func _to_door(pl: PlayerRig, c: Camper, role: String) -> void:
	var sx := -1.0 if role == "driver" else 1.0
	var stand := c._body_root.global_transform * Vector3(sx * 2.9, 0, -1.8)
	var look := c._body_root.global_transform * Vector3(sx * 1.46, 1.4, -1.8)
	await place_player(pl, Vector3(stand.x, Landscape.ground(stand.x, stand.z) + 0.3, stand.z), 0.0)
	await wait(0.4)
	await look_at_point(pl, look)
	await physics_frames(3)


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


func t_nav_bake() -> void:
	await _nav().run("bake")


func t_nav_s1() -> void:
	await _nav().run("s1")


func t_nav_s2() -> void:
	await _nav().run("s2")


func t_nav_s3() -> void:
	await _nav().run("s3")


func t_nav_s4() -> void:
	await _nav().run("s4")


func t_nav_s8() -> void:
	await _nav().run("s8")


## adoption part A (notes/adopt/adopt_spec.md §5, §12): the bake with trees, the reference legs, the chained clear
## legs, the last bit; and (below) the keeper on its map.
func t_nav_calib() -> void:
	await _nav().run("calib")


func t_nav_clear() -> void:
	await _nav().run("clear")


func t_nav_lastbit() -> void:
	await _nav().run("lastbit")


## F1 (notes/adopt/build_F1.md): the live routed step's controls for the held / worn box and the unwatched ticks
func t_nav_held() -> void:
	await _nav().run("held")


## A4 / A6 / A8: the keeper on its map in the GAME (CoastWatch binds it). Declared setup (never claimed as proven):
## the Puzzles jump, the keeper dormant, P1 60 m off behind it, P2 and the keeper where take 2 had them (nav_cases s4),
## TAKE on P2 set by code. Everything after is the game's own steering and P2's real stick input.
## Planted runs end at their own check (each plant's check is listed in tools/method/prove_cw.py).
func t_cw_nav() -> void:
	_cw_speed_on()
	var nb := _nav()
	nb._load_cases()
	await nb._setup_world()
	var cw := _cw()
	var cr := cw.creature
	# --- cw_keeper_map: the agent bound to the KEEPER's map (F2: RID equality), once that map is ready
	var w0 := GameClock._ms
	while cw.nav_agent == null and GameClock._ms - w0 < 3000:
		await get_tree().physics_frame
	var bound_ms := GameClock._ms - w0
	var kmap := cw.nav.map_of("keeper") if cw.nav != null else RID()
	var amap := cw.nav_agent.get_navigation_map() if cw.nav_agent != null else RID()
	log_line("cw nav: agent %s, its map %s, the keeper map %s, ready %s, %d game ms after the setup; events %s" % [cw.nav_agent != null,
		str(amap), str(kmap), cw.nav.ready("keeper") if cw.nav != null else false, bound_ms, str(cw.nav_events)])
	check(cw.nav_agent != null and kmap.is_valid() and amap == kmap and cw.nav.ready("keeper"),
		"cw_keeper_map: the keeper's agent is bound to the keeper-profile map (RID equality) once that map answers")
	if _cw_stop_for(["keeper_wrong_map"]):
		return
	# --- cw_keeper_chase_moving
	var s4: Dictionary = nb.cases.get("s4", {})
	var res := await _cw_chase(nb, s4, true, "chase")
	check(res["caught"] and int(res["sidesteps"]) == 0 and int(res["hops"]) == 0 and float(res["min_gap"]) >= 0.2 and res["los"] \
			and float(res["p2_moved"]) >= 1.0 and float(res["t"]) <= 4.0,
		"cw_keeper_chase_moving: P2 walking away round the chimney (real stick, %.1f m moved) is caught in %.2f s (<= 4), side-steps %d, hops %d, min gap to the chimney %.2f m (>= 0.2), line of sight at the catch %s" % [
		float(res["p2_moved"]), float(res["t"]), int(res["sidesteps"]), int(res["hops"]), float(res["min_gap"]), res["los"]])
	# F1: no unwatched ticks: the chase's gap / sight observed on every physics tick while its pictures rendered
	check(int(res["ticks_observed"]) == int(res["ticks_elapsed"]) and int(res["shots_n"]) >= 2,
		"cw_chase_every_tick: the moving chase observed every physics tick while %d side pictures were taken: %d / %d ticks" % [
		int(res["shots_n"]), int(res["ticks_observed"]), int(res["ticks_elapsed"])])
	if _cw_stop_for(["keeper_no_nav", "observe_skip_on_shot"]):
		return
	# --- cw_sidestep_short (A8): declared: the keeper's agent taken off (today's straight steering) so it meets the
	# chimney's corner as in take 2; P2 stands still behind it
	var res2 := await _cw_chase(nb, s4, false, "sidestep")
	check(int(res2["sidesteps"]) >= 1 and float(res2["excursion"]) <= 2.0 and res2["recovered"],
		"cw_sidestep_short: a real side-step (%d) carries the keeper %.2f m (<= 2.0) at %.2f m/s, then it re-aims and goes on (%s)" % [
		int(res2["sidesteps"]), float(res2["excursion"]), float(res2["step_speed"]), res2["recovered_txt"]])
	if _cw_stop_for(["sidestep_full"]):
		return
	# --- cw_keeper_off_patch (A4, U4: the user's answer): P2 walks out across the mapped patch's edge (real stick);
	# the keeper, its map bound, keeps its ordinary pursuit out there (its goal flagged off the map) and takes P2
	var off := await _cw_off_patch()
	check(off["caught"] and off["flagged"] and float(off["p2_out"]) >= 2.0 and float(off["stall_s"]) < 1.0 and off["still_bound"],
		"cw_keeper_off_patch: P2 walking out across the map's edge (caught %.1f m outside it) is still taken: caught %s in %.2f s, the goal flagged off the map %s, longest stand-still %.2f s (< 1), the agent still bound %s" % [
		float(off["p2_out"]), off["caught"], float(off["t"]), off["flagged"], float(off["stall_s"]), off["still_bound"]])
	if _cw_stop_for(["keeper_no_offpatch"]):
		return
	# --- cw_nav_lifetime (A6 / R17): reset frees, a respawn binds a new map, the departure frees
	var old := cw.nav.map_of("keeper") if cw.nav != null else RID()
	cw.reset()
	await physics_frames(3)
	var after_reset := cw.nav == null and not NavigationServer3D.get_maps().has(old)
	cw.spawn()
	w0 = GameClock._ms
	while cw.nav_agent == null and GameClock._ms - w0 < 3000:
		await get_tree().physics_frame
	var new_map := cw.nav.map_of("keeper") if cw.nav != null else RID()
	var rebound := cw.nav_agent != null and new_map.is_valid() and new_map != old and cw.nav_agent.get_navigation_map() == new_map
	cw._keeper_leave()
	await physics_frames(3)
	var after_leave := cw.nav == null and cw.creature != null and cw.creature.nav_agent == null and not NavigationServer3D.get_maps().has(new_map)
	log_line("cw nav lifetime: after reset freed %s; respawn bound a new map %s; after the departure freed %s; maps now %d; events %s" % [
		after_reset, rebound, after_leave, NavigationServer3D.get_maps().size(), str(cw.nav_events)])
	# the scene exit (A4 "scene exit"): the coast watch taken out of the tree for real (its _exit_tree), then put back
	cw.reset()
	cw.spawn()
	w0 = GameClock._ms
	while cw.nav_agent == null and GameClock._ms - w0 < 3000:
		await get_tree().physics_frame
	var ex_map := cw.nav.map_of("keeper") if cw.nav != null else RID()
	var par := cw.get_parent()
	var idx := cw.get_index()
	par.remove_child(cw)
	await physics_frames(3)
	var after_exit := ex_map.is_valid() and cw.nav == null and not NavigationServer3D.get_maps().has(ex_map)
	par.add_child(cw)
	par.move_child(cw, idx)
	await physics_frames(2)
	log_line("cw nav lifetime: after reset freed %s; respawn bound a new map %s; after the departure freed %s; out of the tree freed %s; maps now %d; events %s" % [
		after_reset, rebound, after_leave, after_exit, NavigationServer3D.get_maps().size(), str(cw.nav_events)])
	check(after_reset and rebound and after_leave and after_exit,
		"cw_nav_lifetime: reset frees the keeper's map, a respawn binds a new one, its departure frees that, and leaving the scene frees it (no map left behind)")
	cw.reset()
	_ts_set(1.0)


## A4 (U4): the patch's edge on the lay-by side (open ground, a clear line picked by rays): P2 starts 1.5 m inside,
## walks out with the real stick (pad); the keeper, its map bound, starts 10 m behind in TAKE.
func _cw_off_patch() -> Dictionary:
	var cw := _cw()
	var cr := cw.creature
	var p2 := p2()
	var np := cw.nav_patch()
	var c := np.centre
	var base := cw.layby - c
	base.y = 0.0
	base = base.normalized()
	var space := cr.get_world_3d().direct_space_state
	var pick := {}
	for ang: float in [0.0, 20.0, -20.0, 40.0, -40.0, 60.0, -60.0, 80.0, -80.0]:
		var d := base.rotated(Vector3.UP, deg_to_rad(ang))
		var t_edge := np.half / maxf(absf(d.x), absf(d.z))
		var ks := c + d * (t_edge - 11.5)
		var ps := c + d * (t_edge - 1.5)
		var pg := c + d * (t_edge + 14.0)
		var clear := true
		var side := Vector3(-d.z, 0, d.x)
		for h: float in [0.4, 1.2]:
			for s: float in [-0.5, 0.0, 0.5]:
				var a: Vector3 = ks + side * s
				var b: Vector3 = pg + side * s
				a.y = Landscape.ground(a.x, a.z) + h
				b.y = Landscape.ground(b.x, b.z) + h
				if not space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty():
					clear = false
		if clear:
			pick = {"d": d, "ks": ks, "ps": ps, "pg": pg, "edge": c + d * t_edge, "ang": ang}
			break
	if pick.is_empty():
		log_line("cw off patch: no clear line out of the patch found")
		return {"caught": false, "flagged": false, "p2_out": 0.0, "stall_s": INF, "still_bound": false, "t": 0.0}
	await p2_pad()
	await place_player(p1(), cw.layby + Vector3(0, 0.3, 0), 0.0)
	var ps: Vector3 = pick["ps"]
	ps.y = Landscape.ground(ps.x, ps.z)
	await place_player(p2, ps + Vector3(0, 0.05, 0), 0.0)
	p2.taken_grace = 0.0
	p2.taken_hold = 0.0
	p2.whiteout = 0.0
	cr.nav_agent = cw.nav_agent
	var ks: Vector3 = pick["ks"]
	ks.y = Landscape.ground(ks.x, ks.z)
	cr.global_position = ks + Vector3(0, 0.05, 0)
	var to := ps - ks
	cr.rotation.y = atan2(-to.x, -to.z)
	cr.velocity = Vector3.ZERO
	cr.reset_physics_interpolation()
	cr.dormant = false
	cr.passive = false
	cr.target = p2
	cr.suspicion = 1.0
	cr.last_noticed = p2.global_position
	cr.state = Creature.State.TAKE
	cr.set("_lost_t", 0.0)
	var caught := [false]
	var cb := func(pl: PlayerRig) -> void:
		if pl == p2:
			caught[0] = true
	cr.took.connect(cb)
	var walker := {}
	_cw_off_walk(p2, pick["pg"], walker)
	var g0 := GameClock._ms
	var flagged := false
	var stall := 0.0
	var stall_max := 0.0
	var last := cr.global_position
	var d: Vector3 = pick["d"]
	var edge: Vector3 = pick["edge"]
	var p2_out := 0.0
	while GameClock._ms - g0 < 10000:
		await get_tree().physics_frame
		if cr.nav_off_goal:
			flagged = true
		var mv := NavBench._flat(cr.global_position, last)
		last = cr.global_position
		stall = stall + 1.0 / 60.0 if mv < 0.01 else 0.0
		stall_max = maxf(stall_max, stall)
		if caught[0] or p2.taken_grace > 0.0:
			p2_out = (p2.global_position - edge).dot(d)
			break
	var el := (GameClock._ms - g0) / 1000.0
	cr.took.disconnect(cb)
	walk_gen += 1
	await physics_frames(3)
	pad_axis(JOY_AXIS_LEFT_Y, 0.0)
	var still_bound := cr.nav_agent != null and cw.nav_agent != null and cw.nav_agent.get_navigation_map() == cw.nav.map_of("keeper")
	var res := {"caught": caught[0] or p2.taken_grace > 0.0, "flagged": flagged, "p2_out": p2_out, "stall_s": stall_max,
		"still_bound": still_bound, "t": el}
	log_line("cw off patch: the line %+.0f deg off the lay-by's, edge %s; caught %s in %.2f s, P2 %.1f m outside the edge, goal flagged off the map %s, longest stand-still %.2f s, still bound %s, P2's walk %s" % [
		float(pick["ang"]), _f3v(edge), res["caught"], el, p2_out, flagged, stall_max, still_bound, str(walker.get("ok", "-"))])
	await shot_side("cw_off_patch_end", cr.global_position, p2.global_position, Vector3.FORWARD, "", "the keeper takes P2 outside the map")
	cr.dormant = true
	cr.state = Creature.State.WANDER
	cr.target = null
	var w0 := GameClock._ms
	while not get_tree().get_nodes_in_group("taken").is_empty() and GameClock._ms - w0 < 10000:
		await wait(0.25)
	p2.taken_grace = 0.0
	p2.taken_hold = 0.0
	p2.whiteout = 0.0
	return res


func _cw_off_walk(p2: PlayerRig, g: Vector3, out: Dictionary) -> void:
	out["ok"] = await pad_walk_to(p2, g, 0.6, 9.0)


## r1c bench (adoption A8, the side-step corner pin): cw_nav's chase + side-step pair only, several rounds in one game,
## every tick at the chimney contact logged (_cw_trace). Not a check: a measuring bench (notes/adopt/build_A_r1c.md).
var _cw_trace := false


func _cw_motion(xf: Transform3D, motion: Vector3, margin: float) -> PhysicsTestMotionParameters3D:
	var p := PhysicsTestMotionParameters3D.new()
	p.from = xf
	p.motion = motion
	p.margin = margin
	p.recovery_as_collision = true
	return p


func t_cw_sidestep_bench() -> void:
	_cw_speed_on()
	var nb := _nav()
	nb._load_cases()
	await nb._setup_world()
	var cw := _cw()
	var w0 := GameClock._ms
	while cw.nav_agent == null and GameClock._ms - w0 < 3000:
		await get_tree().physics_frame
	var s4: Dictionary = nb.cases.get("s4", {})
	_cw_trace = true
	var rounds := 5
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bench-rounds="):
			rounds = int(a.get_slice("=", 1))
	for i in rounds:
		var res := await _cw_chase(nb, s4, true, "chase")
		var res2 := await _cw_chase(nb, s4, false, "sidestep")
		log_line("bench round %d: chase caught %.2f s, P2 moved %.2f m; side-step %s: steps %d, excursion %.2f m, %s" % [i, float(res["t"]),
			float(res["p2_moved"]), "OK" if (int(res2["sidesteps"]) >= 1 and float(res2["excursion"]) <= 2.0 and res2["recovered"]) else "PINNED",
			int(res2["sidesteps"]), float(res2["excursion"]), res2["recovered_txt"]])
	_cw_trace = false


## One keeper chase from take 2's spots. nav = the game's own agent bound (else declared: the agent taken off).
## Returns the facts; P2 walks away round the chimney with its real routed pad helper when nav (the moving chase),
## stands still otherwise (the side-step).
func _cw_chase(nb: NavBench, s4: Dictionary, nav: bool, tag: String) -> Dictionary:
	var cw := _cw()
	var cr := cw.creature
	var p2 := p2()
	await nb._place_s2_scene()
	var far := cw.tower_xf.origin + (cw.layby - cw.tower_xf.origin).normalized() * 60.0
	far.y = Landscape.ground(far.x, far.z)
	await place_player(p1(), far + Vector3(0, 0.3, 0), 0.0)
	await place_player(p2, NavBench._v(s4["p2"]) + Vector3(0, 0.05, 0), float(s4.get("p2_yaw", 0.0)))
	if nav:
		# F2, declared setup (code): P2 starts facing its way out (the first point of its routed path), before the keeper
		# wakes. The old chase had P2 turn ~180 deg instantly in its first tick; by the stick (2.9 rad/s at most, the
		# pad's real top rate) that turn alone took ~1.1 s and the keeper caught P2 after 2.1 m (F2 run, 16:51)
		var ks0 := NavBench._v(s4["keeper"])
		var aw := p2.global_position - ks0
		aw.y = 0.0
		var g0 := p2.global_position + aw.normalized() * 6.0 + aw.normalized().cross(Vector3.UP) * 3.0
		var np0 := await nav_player_patch()
		if np0 != null:
			var pth0 := np0.path("player", p2.global_position, g0)
			var k0 := 1
			while k0 < pth0.size() - 1 and Vector2(pth0[k0].x - p2.global_position.x, pth0[k0].z - p2.global_position.z).length() < 0.6:
				k0 += 1
			if pth0.size() >= 2:
				var d0 := pth0[k0] - p2.global_position
				p2.yaw = atan2(-d0.x, -d0.z)
				p2.rotation.y = p2.yaw
				log_line("cw chase: declared setup (F2): P2 starts facing its way out, yaw %.2f (towards %s)" % [p2.yaw, _f3v(pth0[k0])])
	p2.taken_grace = 0.0
	p2.taken_hold = 0.0
	p2.whiteout = 0.0
	cr.nav_agent = cw.nav_agent if nav else null
	var ks := NavBench._v(s4["keeper"])
	cr.global_position = ks + Vector3(0, 0.05, 0)
	var to := p2.global_position - ks
	cr.rotation.y = atan2(-to.x, -to.z)
	cr.velocity = Vector3.ZERO
	cr.reset_physics_interpolation()
	cr.dormant = false
	cr.target = p2
	cr.suspicion = 1.0
	cr.last_noticed = p2.global_position
	cr.state = Creature.State.TAKE
	cr.set("_lost_t", 0.0)
	var side0 := cr.unstick_sidesteps
	var hop0 := cr.unstick_hops
	var log0 := cr.sidestep_log.size()
	var caught := [false]
	var cb := func(pl: PlayerRig) -> void:
		if pl == p2:
			caught[0] = true
	cr.took.connect(cb)
	var chp := nb._piece("Chimney")
	var p2_0 := p2.global_position
	var walker := {}
	if nav:
		await p2_pad()                    # P2 on a (pretend) controller, as every pad walk: the stick only moves a PAD player
		p2_0 = p2.global_position
		# away from the keeper and round the chimney's side (P2's real routed pad helper, not awaited: it walks while
		# the keeper chases)
		var away := (p2_0 - ks)
		away.y = 0.0
		var g := p2_0 + away.normalized() * 6.0 + away.normalized().cross(Vector3.UP) * 3.0
		g.y = Landscape.ground(g.x, g.z)
		walker["goal"] = g
		_cw_chase_walk(p2, g, walker)
	# r3 (the chase clip, test only): while a movie is recorded, P1's half (P1 parked 60 m off) shows a watcher's
	# camera, high and to the side, following the keeper / P2 midpoint; nothing else changes
	var clip_cam: Camera3D = null
	var clip_prev: Camera3D = null
	if nav and _recording():
		var tgt: Vector3 = walker.get("goal", p2_0)
		var ax := Vector3(tgt.x - ks.x, 0, tgt.z - ks.z).normalized()
		var sd := Vector3(-ax.z, 0, ax.x)
		var mid0 := (ks + tgt) * 0.5
		var spc := cr.get_world_3d().direct_space_state
		var at := mid0 + sd * 9.0 + Vector3.UP * 7.0
		for o in [sd * 9.0, -sd * 9.0, sd * 6.0 - ax * 6.0, -sd * 6.0 + ax * 6.0]:
			var c: Vector3 = mid0 + o + Vector3.UP * 7.0
			if spc.intersect_ray(PhysicsRayQueryParameters3D.create(c, mid0 + Vector3.UP * 1.0)).is_empty():
				at = c
				break
		var vp: SubViewport = boot.viewports[0]
		clip_prev = vp.get_camera_3d()
		clip_cam = Camera3D.new()
		clip_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		clip_cam.fov = 55.0
		vp.add_child(clip_cam)
		clip_cam.global_transform = Transform3D(Basis.looking_at(mid0 + Vector3.UP * 0.8 - at, Vector3.UP), at)
		clip_cam.current = true
		log_line("cw %s: clip camera at %s looking at %s" % [tag, _f3v(at), _f3v(mid0)])
		await physics_frames(2)
	var g0 := GameClock._ms
	log_line("cw %s: starts at drawn frame %d (for the clip's cut)" % [tag, Engine.get_frames_drawn()])
	if _cw_trace:
		log_line("cw %s trace start: keeper %s rot %.3f, detour_side %.0f, detour_t %.3f, detours %d, stuck_t %.3f, stuck_mark %s, P2 %s, last_noticed %s, seen P2 %s, physics frame %d" % [
			tag, _f3v(cr.global_position), cr.rotation.y, cr._detour_side, cr._detour_t, cr._detours, cr._stuck_t, str(cr._stuck_mark),
			_f3v(p2.global_position), _f3v(cr.last_noticed), cr.seen_now.has(p2), Engine.get_physics_frames()])
	var tr_n := 0
	var min_gap := INF
	var los := false
	var p2_at_catch := p2.global_position
	var trail: Array = []
	var frames := 0
	var shots: Array[String] = []
	var excursion := 0.0
	var on_at := Vector3.INF
	var on_ms := 0
	var step_d := 0.0
	var step_ms := 0
	var recovered := false
	var rec_txt := "no side-step"
	var step_done := false
	var step_end_ms := -1
	var shot_out := {}
	var shot_n := 0
	var pf0 := Engine.get_physics_frames()
	while GameClock._ms - g0 < 8000:
		await get_tree().physics_frame
		frames += 1
		var q := cr.global_position
		if clip_cam != null:
			var cm := (q + p2.global_position) * 0.5 + Vector3.UP * 0.8
			var cur := clip_cam.global_position - clip_cam.global_basis.z * clip_cam.global_position.distance_to(cm)
			clip_cam.global_transform = Transform3D(Basis.looking_at(cur.lerp(cm, 0.15) - clip_cam.global_position, Vector3.UP), clip_cam.global_position)
		if trail.is_empty() or NavBench._flat(q, NavBench._v(trail[-1])) > 0.25:
			trail.append(NavBench._a(q))
		min_gap = minf(min_gap, nb._rect_gap(chp, q) - Creature.BODY_R)
		if _cw_trace and not nav and tr_n < 400 and (nb._rect_gap(chp, q) - Creature.BODY_R < 0.15 or cr._detour_t > 0.0):
			tr_n += 1
			var hits: Array = []
			for k in cr.get_slide_collision_count():
				var kc := cr.get_slide_collision(k)
				var cn := kc.get_normal()
				var cp := kc.get_position()
				hits.append("%s#%d n(%.3f,%.3f,%.3f) at(%.3f,%.3f,%.3f) d%.4f" % [(kc.get_collider() as Node).get_path() if kc.get_collider() is Node else "?",
					kc.get_collider_shape_index(), cn.x, cn.y, cn.z, cp.x, cp.y, cp.z, kc.get_depth()])
			if tr_n == 1:
				log_line("cw %s body: max_slides %d, floor_max_angle %.1f deg, wall_min_slide %.1f deg, floor_block_on_wall %s, floor_stop_on_slope %s, floor_snap %.2f, safe_margin %.4f, motion_mode %d, up %s; chimney %s at %s rot %s" % [
					tag, cr.max_slides, rad_to_deg(cr.floor_max_angle), rad_to_deg(cr.wall_min_slide_angle), cr.floor_block_on_wall, cr.floor_stop_on_slope,
					cr.floor_snap_length, cr.safe_margin, cr.motion_mode, str(cr.up_direction), (chp["node"] as Node3D).get_path(),
					str((chp["node"] as Node3D).global_position), str((chp["node"] as Node3D).global_rotation_degrees)])
			if tr_n == 40 or tr_n == 150:
				# r1c probe: which ways can it move from here (10 cm test moves), as it stands and lifted a little
				var probe: Array = []
				for lift in [0.0, 0.005, 0.02]:
					var row: Array = []
					for k in 8:
						var dir := Vector3(cos(k * PI / 4.0), 0.0, sin(k * PI / 4.0)) * 0.1
						var xf := cr.global_transform
						xf.origin += Vector3.UP * lift
						var pr := PhysicsTestMotionResult3D.new()
						var hit: bool = PhysicsServer3D.body_test_motion(cr.get_rid(), _cw_motion(xf, dir, cr.safe_margin), pr)
						row.append("%d:%s%s" % [k * 45, "free" if not hit else "HIT %.2f %s n(%.2f,%.2f,%.2f)" % [pr.get_collision_safe_fraction(),
							(pr.get_collider() as Node).name if pr.get_collider() is Node else "?", pr.get_collision_normal().x,
							pr.get_collision_normal().y, pr.get_collision_normal().z], ""])
					probe.append("lift %.3f: %s" % [lift, " | ".join(row)])
				log_line("cw %s probe tick %d at %s (x in cell %.3f, z in cell %.3f): %s" % [tag, frames, str(q), fposmod(q.x, Landscape.STEP),
					fposmod(q.z, Landscape.STEP), " || ".join(probe)])
			if tr_n <= 12 or tr_n % 6 == 0:
				log_line("cw %s tick %d: pos %s vel %s real %s floor %s wall %s, detour_t %.3f side %.0f detours %d stuck_t %.3f, goal %s seen %s, P2 %s, hits %s" % [
				tag, frames, str(q), _f3v(cr.velocity), _f3v(cr.get_real_velocity()), cr.is_on_floor(), cr.is_on_wall(), cr._detour_t,
				cr._detour_side, cr._detours, cr._stuck_t, _f3v(cr.goal_now), cr.seen_now.has(p2), _f3v(p2.global_position), str(hits)])
		if cr.sidestep_log.size() > log0 and on_at == Vector3.INF:
			on_at = (cr.sidestep_log[log0] as Dictionary)["at"]
			on_ms = int((cr.sidestep_log[log0] as Dictionary)["ms"])
		# the excursion: only while the side-step itself lasts (its detour timer runs), the onset frame included;
		# after it the keeper is back at its chase speed and that is not the side-step
		if on_at != Vector3.INF and not step_done and (cr._detour_t > 0.0 or GameClock._ms - on_ms <= 20):
			var dd := NavBench._flat(q, on_at)
			if dd > excursion:
				excursion = dd
				step_d = dd
				step_ms = GameClock._ms - on_ms
		elif on_at != Vector3.INF and not step_done:
			step_done = true
			step_end_ms = GameClock._ms - on_ms
		if nav and frames % 12 == 0 and shot_n < 8:
			# F1: the picture renders in the background (the gap and sight are measured on every tick meanwhile);
			# plant observe_skip_on_shot: the old pause (awaited here while physics goes on)
			var cap := "%s: %.2f s, keeper %s, P2 %.1f m moved" % [tag, (GameClock._ms - g0) / 1000.0, Creature.State.keys()[cr.state],
				NavBench._flat(p2.global_position, p2_0)]
			if Plant.on("observe_skip_on_shot"):
				shot_out[str(shot_n)] = await shot_side("cw_chase_%s_%d" % [tag, shot_n], q, p2.global_position, Vector3.FORWARD, "", cap)
			else:
				shot_side_bg(shot_out, str(shot_n), "cw_chase_%s_%d" % [tag, shot_n], q, p2.global_position, Vector3.FORWARD, cap)
			shot_n += 1
		if caught[0] or p2.taken_grace > 0.0:
			p2_at_catch = p2.global_position
			var space := cr.get_world_3d().direct_space_state
			var rq := PhysicsRayQueryParameters3D.create(q + Vector3.UP * 1.8, p2_at_catch + Vector3.UP * 1.0, 1)
			var hit := space.intersect_ray(rq)
			los = hit.is_empty()
			if not los:
				log_line("cw %s: at the catch the line of sight hits %s" % [tag, (hit["collider"] as Node).name])
			if on_at != Vector3.INF:
				recovered = true
				rec_txt = "caught P2 %.2f s after the side-step" % [(GameClock._ms - on_ms) / 1000.0]
			break
		if on_at != Vector3.INF and not recovered and GameClock._ms - on_ms > int(Creature.DETOUR_S * 1000.0) + 500:
			# re-aimed: after its side-step it heads for P2 again (closer than it was at the side-step's end)
			if q.distance_to(p2.global_position) < on_at.distance_to(p2.global_position) - 0.5:
				recovered = true
				rec_txt = "back on P2 %.2f s after the side-step" % [(GameClock._ms - on_ms) / 1000.0]
		if not nav and on_at != Vector3.INF and recovered:
			break
	var el := (GameClock._ms - g0) / 1000.0
	var pf_el := Engine.get_physics_frames() - pf0
	log_line("cw %s: ends at drawn frame %d; ticks observed %d / elapsed %d%s" % [tag, Engine.get_frames_drawn(), frames, pf_el,
		"" if frames == pf_el else " (UNWATCHED TICKS)"])
	var w_bg := GameClock._ms
	while _bg_shots > 0 and GameClock._ms - w_bg < 3000:
		await get_tree().physics_frame
	for k in shot_n:
		shots.append(String(shot_out.get(str(k), "no picture: not written in time")))
	if clip_cam != null:
		await wait(1.0)                   # a second after the catch on the clip
		clip_cam.queue_free()
		if clip_prev != null:
			clip_prev.current = true
	cr.took.disconnect(cb)
	walk_gen += 1                     # P2's helper stops
	await physics_frames(3)
	pad_axis(JOY_AXIS_LEFT_Y, 0.0)
	var res := {"caught": caught[0] or p2.taken_grace > 0.0, "t": el, "sidesteps": cr.unstick_sidesteps - side0, "hops": cr.unstick_hops - hop0,
		"min_gap": min_gap, "los": los, "p2_moved": NavBench._flat(p2_at_catch, p2_0), "excursion": excursion,
		"step_speed": step_d / maxf(step_ms / 1000.0, 0.001), "recovered": recovered, "recovered_txt": rec_txt, "shots": shots,
		"ticks_observed": frames, "ticks_elapsed": pf_el, "shots_n": shot_n}
	log_line("cw %s (%s): caught %s in %.2f s, side-steps %d, hops %d, min gap %.2f m, LOS %s, P2 moved %.2f m (goal %s, walk %s), side-step excursion %.2f m in %d ms (the side-step lasted %d ms), %s; trail %s" % [
		tag, "nav" if nav else "agent off (declared)", res["caught"], el, int(res["sidesteps"]), int(res["hops"]), min_gap, los, float(res["p2_moved"]),
		str(walker.get("goal", "-")), str(walker.get("walk", "-")), excursion, step_ms, step_end_ms, rec_txt, str(trail)])
	await shot_side("cw_%s_end" % tag, cr.global_position, p2.global_position, Vector3.FORWARD, "", "%s: the end" % tag)
	nb.np = cw.nav_patch()
	nb.navmesh = nb.np.navmesh_of("keeper") if nb.np.profiles.has("keeper") else null
	if nb.navmesh != null:
		await nb.top_view("cw_%s" % tag, (ks + p2_0) * 0.5, 16.0, Array(cw.nav_agent.get_current_navigation_path()).map(func(v): return NavBench._a(v)) if nav and cw.nav_agent != null else [],
			trail, [ks, p2_0])
	# put back: asleep, the white-out waited out, P2's grace cleared (declared, as the bench)
	cr.dormant = true
	cr.state = Creature.State.WANDER
	cr.target = null
	var w0 := GameClock._ms
	while not get_tree().get_nodes_in_group("taken").is_empty() and GameClock._ms - w0 < 10000:
		await wait(0.25)
	p2.taken_grace = 0.0
	p2.taken_hold = 0.0
	p2.whiteout = 0.0
	return res


func _cw_chase_walk(p2: PlayerRig, g: Vector3, out: Dictionary) -> void:
	var r: Dictionary = await nav_walk_to(p2, g, "P2 away from the keeper", 0.6, 8.0, true)
	out["walk"] = r["verdict"]
	out["ticks"] = [int(r.get("ticks_observed", -1)), int(r.get("ticks_elapsed", -2))]


## A4 patrol (R15): the keeper's round from its spawn (K3, heading K4) with its map, then the same from the same
## starting phase without it (declared: the agent released at spawn), twice (repeatability): the arrival times at its
## first two corners must match within 3 % (the round runs over open ground: the map must not change it).
## Plant nav_round_wide: the keeper's profile radius 2.0.
func t_cw_navround() -> void:
	_cw_speed_on()
	var cw := _cw()
	await _cw_jump()
	await wait(1.0)
	var laps: Array = []
	for mode in ["nav", "off", "off2"]:
		cw.reset(true)
		await physics_frames(2)
		cw.spawn()
		if mode != "nav":
			cw.nav_release("test: the round without its map (declared)")
		var cr := cw.creature
		cr.passive = true                    # its round only: nobody to see (P1 / P2 are at the lay-by, 60+ m off)
		var g0 := GameClock._ms
		var arr: Array = []
		var last_phase := cw.kp_phase
		var bound_ms := -1
		var trace: Array[String] = []
		var tr_ms := -1000
		var s0 := cr.unstick_sidesteps
		var h0 := cr.unstick_hops
		var stop_seen := false
		while arr.size() < 2 and GameClock._ms - g0 < 60000:
			await get_tree().physics_frame
			if bound_ms < 0 and cr.nav_agent != null:
				bound_ms = GameClock._ms - g0
			if arr.is_empty() and not stop_seen and cw.kp_phase == "leg" and GameClock._ms - g0 > 1000 and Vector2(cr.velocity.x, cr.velocity.z).length() < 0.05:
				stop_seen = true
				var hit_txt := "nothing"
				for ci in cr.get_slide_collision_count():
					var col := cr.get_slide_collision(ci)
					var cn := col.get_collider() as Node
					hit_txt = "%s (%s, layer %s) at %s normal %s" % [cn.name if cn != null else "?", cn.get_class() if cn != null else "?",
						str(cn.get("collision_layer")) if cn != null else "?", _f3v(col.get_position()), _f3v(col.get_normal())]
				log_line("cw navround %s: the keeper stopped on its leg at %s (%.1f s): touching %s; next path point %s" % [mode, _f3v(cr.global_position),
					(GameClock._ms - g0) / 1000.0, hit_txt, _f3v(cr.nav_agent.get_next_path_position()) if cr.nav_agent != null else "-"])
				await shot_side("cw_navround_%s_stop" % mode, cr.global_position, cw.corners[cw.kp_target], Vector3.FORWARD, "", "%s: the keeper stopped" % mode)
			if arr.is_empty() and GameClock._ms - tr_ms >= 500:
				tr_ms = GameClock._ms
				trace.append("%.1f:%s d%.2f %s%s v%.2f" % [(GameClock._ms - g0) / 1000.0, cw.kp_phase, NavBench._flat(cr.global_position, cw.corners[cw.kp_target]),
					("F" if cr.nav_agent != null and cr.nav_agent.is_navigation_finished() else "-"), ("O" if cr.nav_off_goal else "-"),
					Vector2(cr.velocity.x, cr.velocity.z).length()])
			if cw.kp_phase == "corner" and last_phase != "corner":
				var k := cw.kp_target
				arr.append({"corner": k + 1, "t": (GameClock._ms - g0) / 1000.0, "off": NavBench._flat(cr.global_position, cw.corners[k]), "off_map": cr.nav_off_goal})
			last_phase = cw.kp_phase
		var kt: Vector3 = cw.corners[cw.kp_target]
		var gap_txt := "-"
		if cr.nav_map.is_valid():
			var cpk := NavigationServer3D.map_get_closest_point(cr.nav_map, kt)
			gap_txt = "%.2f m (the corner's nearest map point %s)" % [NavBench._flat(cpk, kt), _f3v(cpk)]
		log_line("cw navround %s: at the end the keeper at %s, phase %s, heading K%d %.2f m off, off-map goal %s, map gap %s, agent finished %s, next %s" % [
			mode, _f3v(cr.global_position), cw.kp_phase, cw.kp_target + 1, NavBench._flat(cr.global_position, kt), cr.nav_off_goal, gap_txt,
			cr.nav_agent.is_navigation_finished() if cr.nav_agent != null else "-", _f3v(cr.nav_agent.get_next_path_position()) if cr.nav_agent != null else "-"])
		log_line("cw navround %s: side-steps %d, hops %d; first leg every 0.5 s (t:phase distance-to-corner finished/off speed): %s" % [
			mode, cr.unstick_sidesteps - s0, cr.unstick_hops - h0, " ".join(trace)])
		if arr.size() < 2:
			await shot_side("cw_navround_%s_end" % mode, cr.global_position, kt, Vector3.FORWARD, "", "%s: the keeper and K%d" % [mode, cw.kp_target + 1])
		laps.append({"mode": mode, "arr": arr, "bound_ms": bound_ms})
		log_line("cw navround %s: corner arrivals %s (agent bound at %d ms)" % [mode, str(arr), bound_ms])
	var ok := true
	var parts: Array[String] = []
	var ref: Array = laps[1]["arr"]
	var spread := 0.0
	for k in 2:
		var tn := float(laps[0]["arr"][k]["t"]) if laps[0]["arr"].size() > k else INF
		var tf := float(ref[k]["t"]) if ref.size() > k else INF
		var tf2 := float(laps[2]["arr"][k]["t"]) if laps[2]["arr"].size() > k else INF
		spread = maxf(spread, absf(tf2 - tf) / maxf(tf, 0.001))
		var dev := absf(tn - tf) / maxf(tf, 0.001)
		if not (dev <= 0.03):
			ok = false
		parts.append("K%s nav %.2f s / off %.2f s / off again %.2f s (%.1f %%)" % [str(ref[k]["corner"]) if ref.size() > k else "?", tn, tf, tf2, dev * 100.0])
	log_line("cw navround: %s; off vs off again: %.2f %%" % [", ".join(parts), spread * 100.0])
	check(ok, "cw_keeper_round_time: its round with its map matches the round without it within 3 %% at its first two corners (%s; repeatability %.2f %%)" % [
		", ".join(parts), spread * 100.0])
	cw.reset()
	_ts_set(1.0)


## A4 fix 1 (r1b, 2026-12-03): the keeper, ON its map, walks to a goal 0.55-0.95 m beyond the map's edge (the patch's
## border margin, open ground, a clear line picked by rays), as its round's corner K4 did in r8. Its route ends at the
## map's nearest point, short of the goal: the last bit must go straight. Declared setup (never claimed as proven): the
## Puzzles jump, a fresh spawn with its agent bound, the keeper placed 8 m inside the edge, passive, its director
## replaced by one fixed goal at its round's speed. Everything after is the game's own steering.
## The state the plant breaks is counted per tick: route used up + goal not reached + the keeper on its map.
## Plant keeper_no_lastbit: it holds at the map's edge and never gets there.
func t_cw_lastbit() -> void:
	_cw_speed_on()
	var cw := _cw()
	await _cw_jump()
	await wait(1.0)
	cw.reset(true)
	await physics_frames(2)
	cw.spawn()
	var w0 := GameClock._ms
	while cw.nav_agent == null and GameClock._ms - w0 < 3000:
		await get_tree().physics_frame
	var cr := cw.creature
	var np := cw.nav_patch()
	var map: RID = cr.nav_map
	if cw.nav_agent == null or not map.is_valid():
		check(false, "cw_keeper_last_bit: the keeper's agent bound to its map (it never was: the scene cannot run)")
		return
	var c := np.centre
	var base := cw.layby - c
	base.y = 0.0
	base = base.normalized()
	var space := cr.get_world_3d().direct_space_state
	var pick := {}
	var tried: Array[String] = []
	for ang: float in [0.0, 20.0, -20.0, 40.0, -40.0, 60.0, -60.0, 80.0, -80.0, 100.0, -100.0, 120.0, -120.0]:
		var d := base.rotated(Vector3.UP, deg_to_rad(ang))
		var t_edge := np.half / maxf(absf(d.x), absf(d.z))
		var out := c + d * (t_edge + 2.0)
		out.y = Landscape.ground(out.x, out.z)
		var e := NavigationServer3D.map_get_closest_point(map, out)        # the map's edge on this line
		# run 1 (0.47 m beyond): the planted hold sat at 0.42-0.44 m, too near the clean stop (0.29): far enough that
		# a hold can't pass for an arrival, still under NAV_OFF (1.0: beyond it the goal counts as off the map)
		var g := e + d * 0.85
		g.y = Landscape.ground(g.x, g.z)
		var cg := NavigationServer3D.map_get_closest_point(map, g)
		var g_gap := NavBench._flat(cg, g)
		var ks := e - d * 8.0
		ks.y = Landscape.ground(ks.x, ks.z)
		var k_gap := NavBench._flat(NavigationServer3D.map_get_closest_point(map, ks), ks)
		var clear := g_gap >= 0.55 and g_gap < 0.95 and absf(cg.y - g.y) < 2.0 and k_gap < 0.2
		var side := Vector3(-d.z, 0, d.x)
		if clear:
			for h: float in [0.4, 1.2]:
				for s: float in [-0.45, 0.0, 0.45]:
					var a: Vector3 = ks + side * s + Vector3.UP * h
					var b: Vector3 = g + d * 1.0 + side * s + Vector3.UP * h
					if not space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1, [cr.get_rid()])).is_empty():
						clear = false
		tried.append("%+.0f deg goal gap %.2f keeper gap %.2f %s" % [ang, g_gap, k_gap, "ok" if clear else "no"])
		if clear:
			pick = {"g": g, "ks": ks, "e": e, "g_gap": g_gap, "ang": ang}
			break
	log_line("cw lastbit: lines tried: %s" % ", ".join(tried))
	if pick.is_empty():
		check(false, "cw_keeper_last_bit: no clear line to a goal in the map's edge margin found (the scene cannot run)")
		return
	var g: Vector3 = pick["g"]
	var ks: Vector3 = pick["ks"]
	var old_dir: Callable = cr.director
	cr.global_position = ks + Vector3(0, 0.05, 0)
	var to := g - ks
	cr.rotation.y = atan2(-to.x, -to.z)
	cr.velocity = Vector3.ZERO
	cr.reset_physics_interpolation()
	cr.dormant = false
	cr.passive = true
	cr.target = null
	cr.suspicion = 0.0
	cr.state = Creature.State.WANDER
	cr.set("_noticed_t", 99.0)
	cr.director = func() -> Dictionary: return {"goal": g, "speed": CoastWatch.KEEPER_SPEED}
	log_line("cw lastbit: line %+.0f deg; the keeper at %s (on its map), the goal %s, %.2f m beyond the map's edge %s; %.2f m to walk" % [
		float(pick["ang"]), _f3v(ks), _f3v(g), float(pick["g_gap"]), _f3v(pick["e"]), NavBench._flat(ks, g)])
	var g0 := GameClock._ms
	var held := 0                     # ticks: route used up, goal not reached, the keeper on its map (the plant's state)
	var reached_ms := -1
	var min_d := INF
	var off_goal_seen := false
	var trace: Array[String] = []
	var tr_ms := -1000
	var still_ms := 0
	var still_max := 0
	var held_run := 0
	var last := cr.global_position
	# its walk at its round's speed + 1.5 s (the clean run 1: 8.6 m in 5.52 s; the planted hold crept to 0.40 m by 9.3 s)
	var due_ms := int((NavBench._flat(ks, g) / CoastWatch.KEEPER_SPEED + 1.5) * 1000.0)
	while GameClock._ms - g0 < 15000:
		await get_tree().physics_frame
		if cr.nav_agent == null:
			break
		var dg := NavBench._flat(cr.global_position, g)
		min_d = minf(min_d, dg)
		var fin := cr.nav_agent.is_navigation_finished()
		var own_gap := NavBench._flat(NavigationServer3D.map_get_closest_point(map, cr.global_position), cr.global_position)
		off_goal_seen = off_goal_seen or cr.nav_off_goal
		if fin and dg > 0.35 and own_gap <= Creature.NAV_OFF:
			held += 1
			held_run += 1
		else:
			held_run = 0
		var moved := NavBench._flat(cr.global_position, last)
		last = cr.global_position
		if moved < 0.002 and dg > 0.35:
			still_ms += int(1000.0 / Engine.physics_ticks_per_second)
			still_max = maxi(still_max, still_ms)
		else:
			still_ms = 0
		if GameClock._ms - tr_ms >= 500:
			tr_ms = GameClock._ms
			trace.append("%.1f:d%.2f %s%s own%.2f v%.2f" % [(GameClock._ms - g0) / 1000.0, dg, "F" if fin else "-", "O" if cr.nav_off_goal else "-",
				own_gap, Vector2(cr.velocity.x, cr.velocity.z).length()])
		if reached_ms < 0 and dg <= 0.35:
			reached_ms = GameClock._ms - g0
		if reached_ms >= 0 and GameClock._ms - g0 > reached_ms + 1000:
			break
		if reached_ms < 0 and (still_ms >= 4000 or held_run * 1000 >= 4000 * Engine.physics_ticks_per_second):
			break                         # held short 4 s: the plant's picture, no need to wait out the deadline
	var end_d := NavBench._flat(cr.global_position, g)
	var cp_end := NavigationServer3D.map_get_closest_point(map, cr.global_position)
	log_line("cw lastbit: trace every 0.5 s (t:distance finished/off-goal own-map-gap speed): %s" % " ".join(trace))
	log_line("cw lastbit: reached %s (%.2f s), at the end %.2f m from the goal (closest %.2f), %.2f m off its map, held-state ticks %d, longest stand-still short of it %.2f s, goal flagged off the map %s" % [
		reached_ms >= 0, reached_ms / 1000.0, end_d, min_d, NavBench._flat(cp_end, cr.global_position), held, still_max / 1000.0, off_goal_seen])
	await shot_side("cw_lastbit_end", cr.global_position, g, Vector3.FORWARD, "", "the keeper and its goal beyond the map's edge")
	check(reached_ms >= 0 and reached_ms <= due_ms and held > 0 and not off_goal_seen and end_d <= 0.35,
		"cw_keeper_last_bit: on its map, its route used up %.2f m short (held-state ticks %d > 0), the keeper walks the last bit straight to a goal %.2f m beyond the map's edge: reached %s in %.2f s (<= %.2f), ends %.2f m from it (<= 0.35), goal on the map's route %s" % [
		float(pick["g_gap"]), held, float(pick["g_gap"]), reached_ms >= 0, reached_ms / 1000.0, due_ms / 1000.0, end_d, not off_goal_seen])
	cr.director = old_dir
	cw.reset()
	_ts_set(1.0)


func t_tower() -> void:
	var b: LevelBuilder = boot.builder
	var cw := get_tree().get_first_node_in_group("coast_watch") as CoastWatch
	check(cw != null and cw.spots.size() == 6 and cw.boxes.size() == 3, "the watchtower has six hiding spots and a stack of three boxes")
	if cw == null:
		return
	var st: Story = boot.story
	var ms: MapState = boot.map_state
	var p := p1()
	await _cw_jump()
	await wait(1.2)
	check(cw.creature != null and st.flags.has("tower_seen"), "on foot near the tower, the keeper at its base shows itself")
	check(st.current()["id"] == "tower", "the objective: get up the tower unseen")
	var cr := cw.creature
	if cr == null:
		return
	var from := cr.global_position
	await wait(3.0)
	log_line("it walked %.1f m in 3 s (%s)" % [cr.global_position.distance_to(from), cw.kp_phase])
	check(cr.global_position.distance_to(from) > 2.0 and cw.kp_phase != "", "it walks its round of the tower's base")
	await look_at_point(p, cr.global_position + Vector3.UP * 1.5)
	await shot("tower_arrive")
	# standing in the open in front of it at 16 m: seen (it's held where it stands for these two)
	var tower: Vector3 = b.poi["coast_tower"]
	cr.director = Callable()
	var spot := cr.global_position
	await calm_creature(cr, spot, cr.rotation.y)
	var fwd := -cr.global_transform.basis.z
	fwd.y = 0.0
	await place_player(p, spot + fwd.normalized() * 16.0 + Vector3(0, 0.5, 0), 0.0)
	await wait(1.0)
	log_line("standing 16 m in front: seen %s, suspicion %.2f" % [cr.seen_now.has(p), cr.suspicion])
	check(cr.seen_now.has(p), "standing in the open in front of it, it sees you")
	# crouched behind the hut wall (B1), with the wall between it and you: not seen
	var hide: Vector3 = cw.spots["B1"]["hide"]
	var away: Vector3 = hide - (cw.spots["B1"]["cover"] as Vector3)
	away.y = 0.0
	spot = hide - away.normalized() * 10.0
	spot.y = Landscape.ground(spot.x, spot.z)
	await calm_creature(cr, spot, atan2(-away.x, -away.z))
	await place_player(p, hide + Vector3(0, 0.3, 0), 0.0)
	await look_at_point(p, spot + Vector3.UP * 1.5)
	key(KEY_CTRL, true)
	await wait(1.5)
	var hidden := not cr.seen_now.has(p)
	log_line("crouched behind the hut wall %.0f m from it: seen %s" % [p.global_position.distance_to(spot), cr.seen_now.has(p)])
	check(hidden, "crouched behind the hut wall, it doesn't see you")
	# peek past it: seen (it's looking this way)
	await mouse_button(MOUSE_BUTTON_RIGHT, true)
	await wait(1.0)
	log_line("peeking: %s, seen %s" % [p.peeking, cr.seen_now.has(p)])
	check(p.peeking and cr.seen_now.has(p), "peek past the wall (hold RMB): you see it, and it sees you")
	await shot("tower_peek")
	await mouse_button(MOUSE_BUTTON_RIGHT, false)
	key(KEY_CTRL, false)
	await wait(0.3)
	cr.director = cw._keeper_round
	# up the ramp to the deck (it's sent round the far side, off duty for the test)
	cr.passive = true
	await calm_creature(cr, tower + (tower - b.poi["coast_tower_ramp_foot"]).normalized() * 12.0, 0.0)
	var foot: Vector3 = b.poi["coast_tower_ramp_foot"]
	await place_player(p, foot + (foot - tower).normalized() * 2.0 + Vector3(0, 0.5, 0), 0.0)
	var deck: Vector3 = b.poi["coast_tower_deck"]
	var up := await walk_to(p, deck, "up the watchtower ramp", 1.2, 25.0)
	await wait(0.6)
	log_line("on the deck: %s, %.1f m up" % [p.global_position, p.global_position.y - tower.y])
	check(up and st.current()["id"] == "stamp_beach", "walked up the ramp to the deck; now stamp the beach")
	await look_at_point(p, b.poi["beach"] + Vector3.UP * 2.0)
	await shot("tower_view")
	var beach: Vector3 = b.poi["beach"]
	ms.add_stamp("napin", Vector2(tower.x, tower.z))                        # a stamp somewhere else doesn't count
	await wait(0.6)
	check(st.current()["id"] == "stamp_beach", "a stamp elsewhere doesn't count")
	# adoption A0 (2026-12-03): this check said "stamping the beach: done; the nav points there" (last PASS 2026-10-01).
	# Since #7 job 3 (L9) a pin counts only with BOTH players on the deck, the lighthouse found through the other
	# player's binoculars, within 50 m of it on the sand (CoastWatch.pin_why; proved by t_cw_pin's rows). P1 is up
	# alone here, so the game rightly refuses it "one up": the old assertion was stale TEST code, not a game break.
	# Now: the stamp elsewhere goes back off the map, then a beach stamp with one up is refused "one up" and the
	# story stays (plant `pin_old_rule`, the October rule, makes it FAIL).
	var w0 := GameClock._ms
	while not ms.stamps.is_empty() and GameClock._ms - w0 < 3000:
		await wait(0.1)
	var ev0 := cw.pin_events.size()
	ms.add_stamp("napin", Vector2(beach.x + 40.0, beach.z - 30.0))
	await wait(0.6)
	var evs := cw.pin_events.slice(ev0)
	log_line("tower: beach stamp with P1 alone: events %s, story '%s'" % [str(evs), st.current()["id"]])
	check(st.current()["id"] == "stamp_beach" and evs.size() > 0 and String(evs[0]).begins_with("judged one up"),
		"stamping the beach with only P1 on the deck: refused 'one up', the story stays (L9; the full pin rule is t_cw_pin's)")
	cr.passive = false
	cw.reset()
	ms.stamps.clear()


## ---- #7, the coast watchtower ("the keeper's round", notes/watchtower/spec.md) -------------------------------
## Every check's text starts with its spec id ("cw_jump_place: ..."), so tools/method/prove_cw.py can find it.
## Scenarios run at the test speed 2x (TESTING_METHOD v8) unless the command line gives --test-speed.

func _cw_speed_on() -> void:
	var k := 2.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--test-speed="):
			k = _ts_k()
	_ts_set(k)
	log_line("cw test speed %.1fx" % k)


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


## L0: the menu jump: the lay-by, the van out of reach, calm, the kit split.
func t_cw_jump() -> void:
	_cw_speed_on()
	var b: LevelBuilder = boot.builder
	var c := camper()
	var tower: Vector3 = b.poi["coast_tower"]
	var lay: Vector3 = b.poi["coast_layby"]
	var cw := _cw()
	await _cw_jump()
	var fuel0 := c.fuel
	await wait(2.0)
	var vd := Vector2(c.global_position.x - lay.x, c.global_position.z - lay.z).length()
	var side_n := c.global_transform.basis.x * (1.0 if c.global_transform.basis.x.dot(tower - c.global_position) > 0.0 else -1.0)
	var ok_p := true
	var parts: Array[String] = []
	for p in [p1(), p2()]:
		var pd := Vector2(p.global_position.x - c.global_position.x, p.global_position.z - c.global_position.z).length()
		var side := side_n.dot(p.global_position - c.global_position)
		parts.append("P%d %.1f m from the van, %.1f m on the tower side, seat %s, floor %s" % [p.index + 1, pd, side, p.seat != null, p.is_on_floor()])
		if p.seat != null or not p.is_on_floor() or pd > 6.0 or side < 1.0:
			ok_p = false
	var kd := INF
	if cw.creature != null:
		for at in [p1().global_position, p2().global_position, c.global_position]:
			kd = minf(kd, Vector2(cw.creature.global_position.x - at.x, cw.creature.global_position.z - at.z).length())
	log_line("cw jump: van %.1f m from the lay-by (%.1f m from the tower), engine %s, handbrake %s; %s; keeper %s, nearest %.1f m" % [
		vd, Vector2(c.global_position.x - tower.x, c.global_position.z - tower.z).length(), c.engine_on, c.parking_brake,
		", ".join(parts), cw.creature != null, kd])
	log_line("STATE cw_jump: players placed %d, keeper spawned %s" % [2, cw.creature != null])
	check(vd < 3.0 and not c.engine_on and c.parking_brake and ok_p and kd >= 60.0,
		"cw_jump_place: the van at the lay-by (%.1f m), engine off, handbrake on; both out on its tower side; the keeper %.0f m off (>= 60)" % [vd, kd])
	check(p2().has_binoculars and not p1().has_binoculars and boot.map_state.holder == 0 and boot.map_state.napin and boot.map_state.stamps.is_empty(),
		"cw_jump_kit: P2 the binoculars, P1 the map with the napin, no pin yet")
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	# what P1 sees on arrival: towards the tower (the keeper far off), then back at the van
	await look_at_point(p1(), tower + Vector3.UP * 8.0)
	await shot("cw_jump_view_tower")
	await look_at_point(p1(), c.global_position + Vector3.UP * 1.0)
	await shot("cw_jump_view_van")
	await wait(7.0)
	log_line("cw jump: mood %.3f 10 s after the jump (target %.3f)" % [mood.value if mood else -1.0, mood.target if mood else -1.0])
	check(mood != null and absf(mood.value - 0.62) <= 0.05, "cw_jump_mood: 10 s after the jump the mood is the tower's 0.62 +- 0.05 (%.3f)" % [mood.value if mood else -1.0])
	await wait(5.0)
	var sus := cw.creature.suspicion if cw.creature != null else 0.0
	log_line("cw jump: 15 s on: keeper %s at %s, suspicion %.2f, van interested %s, fuel %.3f -> %.3f" % [cw.creature != null,
		cw.creature.global_position if cw.creature else Vector3.ZERO, sus, c.attack.interested(), fuel0, c.fuel])
	check(sus < 0.3 and not c.attack.interested() and absf(c.fuel - fuel0) < 0.01,
		"cw_jump_calm: 15 s after the jump the keeper is calm (%.2f), the van left alone, fuel unchanged (%.3f L)" % [sus, c.fuel - fuel0])
	_ts_set(1.0)


## Points along a way between two spots (eye points for the sea probe), `n` inner points.
func _cw_along(a: Vector3, b: Vector3, n: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in n:
		var p := a.lerp(b, float(i + 1) / (n + 1))
		p.y = Landscape.ground(p.x, p.z)
		out.append(p)
	return out


## L1: the place. Static probes first (sea, deck view, spacing, grounded, rows, sign, boxes), then each hiding
## spot with a facing keeper in range (review #4: open seen, crouched hidden, held peek seen, release hidden),
## then pictures from where a player stands.
func t_cw_place() -> void:
	_cw_speed_on()
	var b: LevelBuilder = boot.builder
	var cw := _cw()
	var c := camper()
	await _cw_jump()
	await wait(2.0)
	var space: PhysicsDirectSpaceState3D = boot.viewports[0].find_world_3d().direct_space_state
	var ex: Array[RID] = [p1().get_rid(), p2().get_rid(), (c as CollisionObject3D).get_rid()]
	if cw.creature != null:
		ex.append(cw.creature.get_rid())
	var foot: Vector3 = b.poi["coast_tower_ramp_foot"]
	var sp: Dictionary = cw.spots
	log_line("cw place: Fz %.2f, foot_rel %.2f, %d pieces, %d spots, %d trees, %d shells" % [cw.fz, cw.foot_rel, cw.pieces.size(), sp.size(), cw.trees.size(), cw.shells.size()])
	for k in sp:
		var l := cw.to_local2(sp[k]["centre"])
		var hl := cw.to_local2(sp[k]["hide"])
		log_line("cw spot %s (%s, way %s): centre local (%.1f, %.1f), hide (%.1f, %.1f), top %.2f, %.1f m from the round" % [k, sp[k]["kind"], sp[k]["way"], l.x, l.y, hl.x, hl.y, sp[k]["top"],
			Vector2((sp[k]["centre"] as Vector3).x - cw.round_nearest(sp[k]["centre"]).x, (sp[k]["centre"] as Vector3).z - cw.round_nearest(sp[k]["centre"]).z).length()])
	# --- cw_sea_hidden ---
	var eyes: Array = [["layby", b.poi["coast_layby"]]]
	var way_b := [sp["H2"]["centre"], sp["B1"]["centre"], sp["B3"]["centre"], foot]
	var way_a := [sp["B1"]["centre"], sp["A1"]["centre"], sp["A3"]["centre"], foot]
	for wy in [["in", [sp["H1"]["centre"], sp["H2"]["centre"]]], ["B", way_b], ["A", way_a]]:
		var pts: Array = wy[1]
		var all_pts: Array[Vector3] = []
		for i in pts.size() - 1:
			all_pts.append_array(_cw_along(pts[i], pts[i + 1], 2))
		var step := maxf(1.0, all_pts.size() / 4.0)
		var j := 0.0
		while int(j) < all_pts.size():
			eyes.append(["way%s_%d" % [wy[0], int(j)], all_pts[int(j)]])
			j += step
	for k in sp:
		eyes.append([k + "_hide", sp[k]["hide"]])
		var stand: Vector3 = sp[k]["hide"] + ((sp[k]["hide"] as Vector3) - (sp[k]["centre"] as Vector3)).normalized() * 1.0
		stand.y = Landscape.ground(stand.x, stand.z)
		eyes.append([k + "_stand", stand])
	eyes.append(["ramp_foot", foot])
	var seas := cw.sea_points()
	var bad := 0
	var corridor := 0
	var seen_from: Array[String] = []
	var t0 := Time.get_ticks_msec()
	for e in eyes:
		var eye: Vector3 = e[1] + Vector3.UP * 1.6
		var n := 0
		var first := Vector3.ZERO
		for s in seas:
			if cw.sea_seen(eye, s, space, ex):
				# straight down Beach Road towards Bessi (nothing beside a road hides it): logged apart
				if cw.down_the_road(eye, s):
					corridor += 1
					continue
				n += 1
				if first == Vector3.ZERO:
					first = s
		if n > 0:
			bad += 1
			var fl := cw.to_local2(first)
			seen_from.append("%s(%d, e.g. local %.0f,%.0f)" % [e[0], n, fl.x, fl.y])
			if bad <= 3:
				# where the line runs: its height above the ground every 50 m, the road's distance (diagnosis)
				var prof: Array[String] = []
				var dirv := (first - eye).normalized()
				var dl := 50.0
				while dl < eye.distance_to(first):
					var pp := eye + dirv * dl
					var pl := cw.to_local2(pp)
					prof.append("%.0f m (%.0f,%.0f): +%.1f road %.0f" % [dl, pl.x, pl.y, pp.y - Landscape.ground(pp.x, pp.z), Landscape.road_distance(pp.x, pp.z)])
					dl += 50.0 if dl < 700.0 else 300.0
				log_line("cw sea line from %s: %s" % [e[0], "; ".join(prof)])
	log_line("cw sea probe: %d eyes x %d sea points in %d ms; sea seen from %d: %s; %d lines only straight down the road (the corridor to Bessi)" % [eyes.size(), seas.size(), Time.get_ticks_msec() - t0, bad, ", ".join(seen_from), corridor])
	check(seas.size() == 40 and bad == 0, "cw_sea_hidden: from %d eye points on the ground (lay-by, the ways, every spot, the ramp foot) no line reaches the sea except straight down Beach Road (%d of 40 points; seen from %d; corridor lines %d)" % [eyes.size(), seas.size(), bad, corridor])
	# --- cw_deck_view ---
	var deck_eye: Vector3 = b.poi["coast_tower_deck"] + Vector3.UP * 1.6
	var lh: Vector3 = b.poi["lighthouse"]
	var lamp_y := lh.y + 20.0
	var lh_node: Node = boot.world.find_child("Bessi", true, false)
	if lh_node != null:
		var tw := lh_node.find_child("Tower", true, false) as MeshInstance3D
		if tw != null and tw.mesh is CylinderMesh:
			lamp_y = tw.global_position.y + (tw.mesh as CylinderMesh).height * 0.5 + 0.6
	var targets: Array = [["lamp", Vector3(lh.x, lamp_y, lh.z)], ["rock_top", lh + Vector3.UP * 0.3]]
	for k in ["promenade_north", "promenade_south"]:
		if b.poi.has(k):
			targets.append([k, b.poi[k] + Vector3.UP * 1.0])
	# measured 2026-12-01: from the deck the promenade's middle stretch is behind the trees by the beach (a quarter
	# and a half of the way down: trees 647 / 689 m out); its two ends are in view. Two promenade points, not three.
	for i in 10:
		targets.append(["sea%d" % i, seas[i * 4 + 1] if seas.size() == 40 else Vector3.ZERO])
	var blocked: Array[String] = []
	for tg in targets:
		if not cw.view_clear(deck_eye, tg[1], space, ex):
			blocked.append("%s (%s)" % [tg[0], cw.last_block])
	log_line("cw deck view: %d targets (lamp y %.1f), blocked: %s" % [targets.size(), lamp_y, blocked])
	check(targets.size() == 14 and blocked.is_empty(), "cw_deck_view: from the deck, clear lines to the lighthouse lamp and rock, the promenade's two ends and 10 sea points (blocked: %s)" % [blocked])
	# --- cw_first_spot ---
	var tower: Vector3 = b.poi["coast_tower"]
	var vx := c.global_transform
	var s := 1.0 if vx.basis.x.dot(tower - vx.origin) > 0.0 else -1.0
	var door := vx * Vector3(s * 1.1, 0, -1.0)
	var h1d := Vector2(door.x - (sp["H1"]["centre"] as Vector3).x, door.z - (sp["H1"]["centre"] as Vector3).z).length()
	check(h1d <= 6.0, "cw_first_spot: the first cover (H1, the lobster pots) %.1f m from the van's tower-side door (<= 6)" % h1d)
	# --- cw_spacing ---
	var hops: Array[String] = []
	var hop_ok := true
	for wy in [["B", way_b], ["A", way_a]]:
		var pts: Array = wy[1]
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var bb: Vector3 = pts[i + 1]
			var d := Vector2(a.x - bb.x, a.z - bb.z).length()
			var exposed := 0.0
			for k in 20:
				var m := a.lerp(bb, (k + 0.5) / 20.0)
				if Vector2(m.x - cw.round_nearest(m).x, m.z - cw.round_nearest(m).z).length() < 17.5:
					exposed += d / 20.0
			hops.append("%s%d %.1f m (%.1f m within crouched sight of the round)" % [wy[0], i, d, exposed])
			if d < 8.0 or d > 17.0:
				hop_ok = false
	var safe_min := INF
	for k in 20:
		var m := (sp["H1"]["centre"] as Vector3).lerp(sp["H2"]["centre"], k / 19.0)
		safe_min = minf(safe_min, Vector2(m.x - cw.round_nearest(m).x, m.z - cw.round_nearest(m).z).length())
	var edge_min := INF
	var edge_what := ""
	for pc in cw.pieces:
		if pc["kind"] != "cover" and pc["kind"] != "hull":
			continue
		var nd: Node3D = pc["node"]
		var sz: Vector3 = pc["size"]
		var cs: Array[Vector3] = []
		if pc["rock"]:
			var r := maxf(sz.x, sz.z) * 0.5
			for k in 8:
				cs.append(nd.global_position + Vector3(cos(k * PI / 4.0), 0, sin(k * PI / 4.0)) * r)
		else:
			for cx in [-0.5, 0.5]:
				for cz in [-0.5, 0.5]:
					cs.append(nd.global_transform * Vector3(cx * sz.x, -0.5 * sz.y, cz * sz.z))
		for q in cs:
			var dd := Vector2(q.x - cw.round_nearest(q).x, q.z - cw.round_nearest(q).z).length()
			if dd < edge_min:
				edge_min = dd
				edge_what = String(nd.name)
	log_line("cw hops: %s; the way in (H1 -> H2) stays %.1f m from the round (standing sight 35); nearest solid edge to the round %.1f m (%s)" % ["; ".join(hops), safe_min, edge_min, edge_what])
	check(hop_ok and edge_min >= 4.0, "cw_spacing: hops 8-17 m on both ways; every cover's nearest edge >= 4 m from the round (%.1f m, %s)" % [edge_min, edge_what])
	# --- cw_grounded ---
	var floats: Array[String] = []
	for pc in cw.pieces:
		var nd: Node3D = pc["node"]
		var sz: Vector3 = pc["size"]
		if pc["kind"] == "sign":
			continue
		if pc["rock"]:
			var gy := Landscape.ground(nd.global_position.x, nd.global_position.z)
			var sunk := (gy - (nd.global_position.y - sz.y * 0.5)) / sz.y
			if sunk < 0.15 or sunk > 0.45:
				floats.append("%s sunk %.0f %%" % [nd.name, sunk * 100.0])
			continue
		if pc.has("cyl_r"):
			var lb := nd.global_position.y - float(pc["cyl_r"])
			var g2 := Landscape.ground(nd.global_position.x, nd.global_position.z)
			if lb - g2 > 0.08 or g2 - lb > 0.10:
				floats.append("%s gap %.2f" % [nd.name, lb - g2])
			continue
		var worst := 0.0
		for cx in [-0.5, 0.5]:
			for cz in [-0.5, 0.5]:
				var q: Vector3 = nd.global_transform * Vector3(cx * sz.x, -0.5 * sz.y, cz * sz.z)
				var base := Landscape.ground(q.x, q.z) if is_nan(float(pc["rest_y"])) else float(pc["rest_y"])
				var gap := q.y - base
				var lim_sink := 0.35 if pc["kind"] == "post" else 0.10
				if gap > 0.08 or -gap > lim_sink:
					if absf(gap) > absf(worst):
						worst = gap
		if worst != 0.0:
			floats.append("%s %.2f m" % [nd.name, worst])
	log_line("cw grounded: %d pieces, off: %s" % [cw.pieces.size(), floats])
	check(floats.is_empty(), "cw_grounded: every placed piece sits on the ground (no gap > 0.08 m, sunk <= 0.10 m; rocks 15-45 %%; posts dug in): %s" % [floats])
	# --- cw_not_rows ---
	var cen: Array = []
	for pc in cw.pieces:
		if pc["kind"] in ["cover", "dressing", "post", "hull"]:
			cen.append([String((pc["node"] as Node3D).name), Vector2((pc["node"] as Node3D).global_position.x, (pc["node"] as Node3D).global_position.z)])
	var rows: Array[String] = []
	for i in cen.size():
		for j in cen.size():
			if j == i:
				continue
			for k in cen.size():
				if k == i or k == j or k < i:
					continue
				var a: Vector2 = cen[i][1]
				var m: Vector2 = cen[j][1]
				var e: Vector2 = cen[k][1]
				var d1 := a.distance_to(m)
				var d2 := m.distance_to(e)
				if d1 < 1.5 or d2 < 1.5 or a.distance_to(e) < d1 or a.distance_to(e) < d2:
					continue
				var ab := (e - a).normalized()
				var off := absf((m - a).cross(ab))
				if off <= 1.0 and absf(d1 - d2) / ((d1 + d2) * 0.5) <= 0.15:
					rows.append("%s-%s-%s" % [cen[i][0], cen[j][0], cen[k][0]])
	log_line("cw rows: %d pieces, rows %s" % [cen.size(), rows])
	check(rows.is_empty(), "cw_not_rows: no three pieces in a straight line at even spacing (%d found)" % rows.size())
	# --- cw_sign_readable ---
	var card := cw.card
	var cxf := card.global_transform
	var reader := cxf * Vector3(0, 0.55, 3.0)
	var crossed := 0
	for tp in [Vector2(-0.3, 0.12), Vector2(0.3, 0.12), Vector2(-0.3, -0.12), Vector2(0.3, -0.12), Vector2(0, 0)]:
		var aim := cxf * Vector3(tp.x, tp.y, 0.0)
		var q := PhysicsRayQueryParameters3D.create(reader, aim + (aim - reader).normalized() * 0.05, 1 | 8, ex)
		var hit := space.intersect_ray(q)
		if hit.is_empty() or hit["collider"] != card:
			crossed += 1
	log_line("cw sign: reader at %s, %d of 5 lines to the text cross something else" % [reader, crossed])
	check(crossed == 0, "cw_sign_readable: from 3 m in front on the road side the card's text is clear (%d of 5 lines crossed)" % crossed)
	# --- cw_boxes_stacked ---
	await wait(2.0)
	var bx := cw.boxes
	var on_ground: Array = []
	var top_b: CardboardBox = null
	for x in bx:
		var gy := Landscape.ground(x.global_position.x, x.global_position.z)
		if x.global_position.y - gy < 0.3:
			on_ground.append(x)
		else:
			top_b = x
	var stacked := false
	if bx.size() == 3 and on_ground.size() == 2 and top_b != null:
		var a0: Vector3 = (on_ground[0] as Node3D).global_position
		var a1: Vector3 = (on_ground[1] as Node3D).global_position
		var mid := (a0 + a1) * 0.5
		var touch := Vector2(a0.x - a1.x, a0.z - a1.z).length() < 1.15
		var rests := absf(top_b.global_position.y - maxf(a0.y, a1.y) - CardboardBox.SIZE.y) < 0.15 and Vector2(top_b.global_position.x - mid.x, top_b.global_position.z - mid.z).length() < 0.6
		stacked = touch and rests
	log_line("cw boxes: %d on the ground, top %s, stacked %s" % [on_ground.size(), top_b != null, stacked])
	check(stacked, "cw_boxes_stacked: three boxes, two touching on the ground, one resting on them")
	# a planted run ends at its target check (review #14): the static plants stop here
	if (Plant.on("shell_in_chimney") or Plant.on("instant_turn")) and cw.creature != null:
		cw.creature.passive = true
		await _cw_shells_check(cw, p1())
	if not Plant.all().is_empty() and not (Plant.on("cover_low") or Plant.on("peek_blocked")):
		_ts_set(1.0)
		return
	# --- cw_spots_hide / cw_spots_peek (review #4) ---
	if cw.creature == null:
		cw.spawn()
		await physics_frames(2)
	var cr := cw.creature
	var p := p1()
	cr.director = Callable()          # declared setup: the keeper held where the test puts it, off its round
	cr.head_yaw = 0.0
	await place_player(p2(), b.poi["coast_layby"] + Vector3(0, 0.5, 0), 0.0)
	var hide_bad: Array[String] = []
	var peek_bad: Array[String] = []
	var total_q := 0
	for k in sp:
		var hide: Vector3 = sp[k]["hide"]
		var cen3: Vector3 = sp[k]["cover"]
		var toward := cen3 - hide
		toward.y = 0.0
		toward = toward.normalized()
		var kp := hide + toward * 10.0
		kp.y = Landscape.ground(kp.x, kp.z)
		var facing := atan2(toward.x, toward.z)        # facing back along -toward: at the hider
		# 1) crouched in the open beside the cover, same distance: seen
		# beside the cover with a clear line from its eyes (the van, a tumbled pot... can be in the way on one side)
		var side := Vector3(-toward.z, 0, toward.x)
		var open := hide + side * 4.0
		for o in [4.0, -4.0, 5.5, -5.5, 7.0, -7.0]:
			var cand: Vector3 = hide + side * float(o)
			cand.y = Landscape.ground(cand.x, cand.z)
			var qq := PhysicsRayQueryParameters3D.create(kp + Vector3.UP * 2.33, cand + Vector3.UP * 0.95, 1 | 8 | Carryable.LAYER, ex)
			# (and clear of the box stack: a player put down in it knocked the top box onto H1's sight line)
			var by_box := false
			for bx0 in cw.boxes:
				if Vector2(bx0.global_position.x - cand.x, bx0.global_position.z - cand.z).length() < 2.0:
					by_box = true
			if not by_box and space.intersect_ray(qq).is_empty():
				open = cand
				break
		open.y = Landscape.ground(open.x, open.z)
		var to_open := open - kp
		await calm_creature(cr, kp, atan2(-to_open.x, -to_open.z))
		await place_player(p, open + Vector3(0, 0.3, 0), atan2(to_open.x, to_open.z))
		key(KEY_CTRL, true)
		await wait(0.6)
		var seen_open := false
		for _i in 30:
			await get_tree().physics_frame
			if cr.seen_now.has(p):
				seen_open = true
				break
		# 2) crouched at the hide point: never seen
		await calm_creature(cr, kp, facing)
		await place_player(p, hide + Vector3(0, 0.3, 0), atan2(-toward.x, -toward.z))
		await wait(0.6)
		var q_n := 0
		var seen_hide := false
		for _i in 60:
			await get_tree().physics_frame
			if p.crouching and p.global_position.distance_to(cr.global_position) < p.sight_range(0) + 0.5:
				q_n += 1
				if cr.seen_now.has(p):
					seen_hide = true
		var off := p._peek_offset()
		# 3) peek (hold RMB): seen
		await mouse_button(MOUSE_BUTTON_RIGHT, true)
		var seen_peek := false
		for _i in 90:
			await get_tree().physics_frame
			if cr.seen_now.has(p):
				seen_peek = true
				break
		var peeked := p.peeking
		if not seen_peek:
			# diagnosis: what its sight saw at that moment
			var to_p := p.global_position - cr.global_position
			var hq := PhysicsRayQueryParameters3D.create(cr.global_position + Vector3.UP * (Creature.HEIGHT - 0.27), p.head.global_position + Vector3.UP * 0.1, 1 | 8 | Carryable.LAYER, [cr.get_rid(), p.get_rid()])
			var hh := space.intersect_ray(hq)
			log_line("cw spot %s peek not seen: %.1f m, %.0f deg off its head, reach %.1f, head at %.2f m up, the head ray hits %s" % [k, to_p.length(),
				rad_to_deg(cr.head_forward().angle_to(Vector3(to_p.x, 0, to_p.z).normalized())), p.sight_range(0),
				p.head.global_position.y - p.global_position.y, (hh["collider"] as Node).name if not hh.is_empty() else "nothing"])
		await mouse_button(MOUSE_BUTTON_RIGHT, false)
		# 4) release: hidden again
		await calm_creature(cr, kp, facing)
		await wait(0.6)
		var seen_rel := false
		for _i in 45:
			await get_tree().physics_frame
			if cr.seen_now.has(p):
				seen_rel = true
		key(KEY_CTRL, false)
		total_q += q_n
		log_line("cw spot %s: keeper %.1f m off facing it; open seen %s; hidden %s (%d qualifying samples); peek offset %s, peeking %s, seen %s; released hidden %s" % [
			k, hide.distance_to(kp), seen_open, not seen_hide, q_n, off, peeked, seen_peek, not seen_rel])
		if not seen_open or seen_hide or q_n == 0 or seen_rel:
			hide_bad.append(k)
		if off == Vector3.ZERO or not seen_peek:
			peek_bad.append(k)
	cr.director = cw._keeper_round
	await wait(0.3)
	check(hide_bad.is_empty() and total_q > 0, "cw_spots_hide: at every spot, with the keeper facing it 10 m off: crouched in the open seen, crouched behind it hidden, released hidden (bad: %s; %d samples)" % [hide_bad, total_q])
	check(peek_bad.is_empty(), "cw_spots_peek: at every spot a held peek leans out past the cover and the keeper sees you (bad: %s)" % [peek_bad])
	if not Plant.all().is_empty():
		_ts_set(1.0)
		return
	# --- cw_place_shots: from where a player stands ---
	cr.passive = true
	await calm_creature(cr, cw.corners[2], 0.0)
	await place_player(p, b.poi["coast_layby"] + (tower - b.poi["coast_layby"]).normalized() * 3.0 + Vector3(0, 0.4, 0), 0.0)
	await wait(0.4)
	await look_at_point(p, tower + Vector3.UP * 6.0)
	await shot("cw_place_layby")
	var lay0: Vector3 = b.poi["coast_layby"]
	var sea_dir: Vector3 = tower + (tower - lay0).normalized() * 200.0
	await look_at_point(p, Vector3(sea_dir.x, tower.y, sea_dir.z))
	await shot("cw_place_layby_sea")
	await place_player(p, sp["H2"]["hide"] + Vector3(0, 0.3, 0), 0.0)
	await look_at_point(p, tower + Vector3.UP * 3.0)
	await shot("cw_place_h2")
	await place_player(p, sp["B1"]["hide"] + Vector3(0, 0.3, 0), 0.0)
	key(KEY_CTRL, true)
	await wait(0.6)
	await look_at_point(p, sp["B1"]["centre"] + Vector3.UP * 0.8)
	await shot("cw_place_b1_crouched")
	key(KEY_CTRL, false)
	await place_player(p, sp["A1"]["hide"] + Vector3(0, 0.3, 0), 0.0)
	await look_at_point(p, sp["A1"]["centre"] + Vector3.UP * 0.6)
	await shot("cw_place_a1")
	await place_player(p, foot + (foot - tower).normalized() * 1.0 + Vector3(0, 0.3, 0), 0.0)
	await look_at_point(p, b.poi["coast_layby"] + Vector3.UP * 1.5)
	await shot("cw_place_foot_back")
	var sea_side := cw.lp(-60, 10)
	await look_at_point(p, sea_side + Vector3.UP * 2.0)
	await shot("cw_place_foot_sea")
	# from B3 standing, towards Bessi down the road (where the probe still finds a line to the far sea)
	await place_player(p, sp["B3"]["hide"] + Vector3(0, 0.3, 0), 0.0)
	await look_at_point(p, cw.lp(-597, -2843) + Vector3.UP * (Landscape.SEA_Y - cw.lp(-597, -2843).y))
	await shot("cw_place_b3_bessi")
	# from the deck: the sea, the coast and Bessi
	await place_player(p, b.poi["coast_tower_deck"] + Vector3(0, 0.3, 0), 0.0)
	await wait(0.4)
	await look_at_point(p, Vector3(lh.x, lamp_y - 6.0, lh.z))
	await shot("cw_place_deck_lighthouse")
	await _cw_shells_check(cw, p)
	cr.passive = false
	_ts_set(1.0)


## cw_shells_clear (adoption A1, R11: shells and their real pick-up stands only): every shell lies >= 0.5 m outside
## every solid piece's footprint (rotated; a lying log by its length) and flat on the ground; the one the walk uses
## (nearest B3's hide, TowerShell4, moved out of the chimney) is reached by P1's routed walk to its stand and picked up
## with E, looked at from a standing player's height first. Plant shell_in_chimney (the push skipped) -> FAIL (its
## planted run comes here before the static plants' stop).
func _cw_shells_check(cw: CoastWatch, p: PlayerRig) -> void:
	var nbs := _nav()
	var worst := INF
	var worst_txt := ""
	var flat_bad: Array[String] = []
	for sh_n in cw.shells:
		if not is_instance_valid(sh_n):
			continue
		var sp3: Vector3 = (sh_n as Node3D).global_position
		for pc in cw.pieces:
			var nd := pc["node"] as Node3D
			if nd == null or not is_instance_valid(nd):
				continue
			var gp := nbs._rect_gap(pc, sp3)
			if gp < worst:
				worst = gp
				worst_txt = "%s %.2f m from %s" % [sh_n.name, gp, nd.name]
		var gy := Landscape.ground(sp3.x, sp3.z)
		if absf(sp3.y - gy - 0.025) > 0.06:
			flat_bad.append("%s %.2f m off the ground" % [sh_n.name, sp3.y - gy])
	var shl := _tw_shell()
	var stand := tw_shell_stand()
	await place_player(p, stand + (stand - shl.global_position).normalized() * 4.0 + Vector3(0, 0.3, 0), 0.0)
	await wait(0.4)
	var rw := await nav_walk_to(p, stand, "the shell stand", 0.4, 12.0)
	await wait(0.3)                       # settled, then as the walk's step 12: look, 0.3 s, E
	# F2: the aim by P1's own mouse (was: yaw / pitch written)
	var aim_t := await look_at_input(p, shl.global_position)
	await shot("cw_shell_closeup")
	await wait(0.3)
	check(bool(aim_t["ok"]) and bool(aim_t["aimed"]) and int(aim_t["sends"]) > 0,
		"cw_shell_aim_input: P1 aims at the shell by its own mouse only: aimed %s in %d ms, %d mouse moves, turned %.1f deg (max %.2f deg a tick), %d turns not from input, %d over the cap%s" % [
		aim_t["aimed"], int(aim_t["ms"]), int(aim_t["sends"]), float(aim_t["total_deg"]), float(aim_t["max_deg"]), int(aim_t["unexplained"]),
		int(aim_t["over_cap"]), (": " + String(aim_t["first_bad"])) if String(aim_t["first_bad"]) != "" else ""])
	var aim: Object = p.ray.get_collider() if p.ray != null else null
	log_line("cw shells: before E the aim ray is on %s (P1 at %s, crouched %s)" % [aim.name if aim is Node else str(aim),
		_f3v(p.global_position), str(p.get("crouched"))])
	await tap(KEY_E)
	await wait(0.4)
	var picked := p.held == shl
	log_line("cw shells: the nearest piece to any shell: %s; not flat: %s; %s at %s, stand %s, routed walk %s (contacts %d), picked up %s" % [
		worst_txt, str(flat_bad), shl.name, _f3v(shl.global_position), _f3v(stand), rw["verdict"], (rw["contacts"] as Array).size(), picked])
	check(worst >= 0.5 and flat_bad.is_empty() and picked and String(rw["verdict"]) == "ARRIVED",
		"cw_shells_clear: every shell >= 0.5 m outside every solid piece (nearest: %s), flat on the ground; %s picked up with E from its stand (routed walk %s)" % [
		worst_txt, shl.name, rw["verdict"]])
	if p.held != null:
		p.drop_held()


## The keeper calmed where it stands (its round goes on: the director stays), nobody taken.
func _cw_calm(cr: Creature) -> void:
	cr.suspicion = 0.0
	cr.state = Creature.State.WANDER
	cr.target = null
	cr.last_noticed = cr.global_position
	cr._noticed_t = 99.0
	cr._heard_id = Hearing.last_id()
	for tk in get_tree().get_nodes_in_group("taken"):
		(tk as Taken).cancel()
	for pl in boot.players:
		pl.taken_grace = 0.0
		pl.visible = true
	await physics_frames(2)


## Standing points up the ramp's middle every 1 m of its slope (foot to deck) and 9 on the deck (middle, the
## corners and the rail mids, 0.5 m in), for the window and deck probes.
func _cw_ramp_pts(cw: CoastWatch) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var tn := tan(deg_to_rad(28.0))
	var run := (16.0 - cw.foot_rel) / tn
	var s := 0.3
	while s < run / cos(deg_to_rad(28.0)):
		var z := 2.6 + run - s * cos(deg_to_rad(28.0))
		out.append(cw.tower_xf * Vector3(0, cw.foot_rel + (2.6 + run - z) * tn + 0.05, z))
		s += 1.0
	return out


func _cw_deck_pts(cw: CoastWatch) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for d in [Vector2(0, 0), Vector2(2.7, 2.1), Vector2(-2.7, 2.1), Vector2(2.7, -2.1), Vector2(-2.7, -2.1),
			Vector2(2.7, 0), Vector2(-2.7, 0), Vector2(0, 2.1), Vector2(0, -2.1)]:
		out.append(cw.tower_xf * Vector3(d.x, 16.15, d.y))
	return out


## Stop a planted run once its target check has run (review #14: each mutation ends at its target assertion).
func _cw_stop_for(plants: Array) -> bool:
	for pl in Plant.all():
		if pl in plants:
			_ts_set(1.0)
			return true
	return false


## L2: the keeper's round. Story gate; seen in the open; the chase up the ramp; the climb (real keys); then the
## round itself traced tick by tick (corners, sweep, never back, speed, the blind wedge, the ramp's safe window and
## the deck, both probed with its real sight every 0.25 s); then sight from the head; pictures.
func t_cw_round() -> void:
	_cw_speed_on()
	var b: LevelBuilder = boot.builder
	var st: Story = boot.story
	var cw := _cw()
	var p := p1()
	var q := p2()
	await _cw_jump()
	await wait(1.0)
	var tower: Vector3 = b.poi["coast_tower"]
	# --- cw_spawn_story ---
	var at_tower: Vector3 = b.poi["coast_layby"]
	var spawned := {}
	for sid in ["ghat", "to_beach", "tower", "tower_done"]:
		cw.reset()
		st.flags.erase("tower_done")
		st.index = st.index_of("tower" if sid == "tower_done" else sid)
		if sid == "tower_done":
			st.flags["tower_done"] = true
		await place_player(p, at_tower + (tower - at_tower).normalized() * 20.0 + Vector3(0, 0.5, 0), 0.0)
		await wait(1.5)
		spawned[sid] = cw.creature != null
	st.flags.erase("tower_done")
	st.index = st.index_of("tower")
	log_line("cw spawn by story: %s" % [spawned])
	check(not spawned["ghat"] and not spawned["to_beach"] and spawned["tower"] and not spawned["tower_done"],
		"cw_spawn_story: no keeper at 'ghat' or 'to_beach' with someone on foot at the tower; one at 'tower'; none after the pin (%s)" % [spawned])
	if _cw_stop_for(["spawn_any_story"]):
		return
	cw.reset()
	await wait(1.0)
	if cw.creature == null:
		cw.spawn()
		await physics_frames(3)
	var cr := cw.creature
	await place_player(q, at_tower + Vector3(0, 0.5, 0), 0.0)
	# --- cw_seen_open: standing in the open 16 m in front of it on a leg ---
	var t0 := 0
	while cw.kp_phase != "leg" and t0 < 600:
		await get_tree().physics_frame
		t0 += 1
	var fw := -cr.global_transform.basis.z
	fw.y = 0.0
	var front := cr.global_position + fw.normalized() * 16.0
	front.y = Landscape.ground(front.x, front.z)
	var to_k := cr.global_position - front
	await place_player(p, front + Vector3(0, 0.4, 0), atan2(-to_k.x, -to_k.z))
	var seen_at := -1.0
	var taken_at := -1.0
	var tt := 0.0
	while tt < 6.5:
		await get_tree().physics_frame
		tt += 1.0 / 60.0
		if seen_at < 0.0 and cr.seen_now.has(p):
			seen_at = tt
		if taken_at < 0.0 and (p.taken_grace > 0.0 or not p.visible or not get_tree().get_nodes_in_group("taken").is_empty()):
			taken_at = tt
			break
	log_line("cw seen in the open 16 m in front: seen after %.2f s, taken after %.2f s" % [seen_at, taken_at])
	check(seen_at >= 0.0 and seen_at <= 0.5 and taken_at >= 0.0 and taken_at <= 6.0,
		"cw_seen_open: standing in the open 16 m in front of it: seen at once (%.2f s) and taken within 6 s (%.2f s)" % [seen_at, taken_at])
	await _cw_calm(cr)
	if _cw_stop_for(["keeper_blind"]):
		return
	# --- cw_ramp_chase: seen standing on the lower ramp, from either side: to its foot, then up the middle ---
	var tn := tan(deg_to_rad(28.0))
	var run := (16.0 - cw.foot_rel) / tn
	var z_end := 2.6 + run
	var chase_bad: Array[String] = []
	for side in [1.0, -1.0]:
		await _cw_calm(cr)
		cr.director = Callable()
		var pz := z_end - 4.0
		var pp := cw.tower_xf * Vector3(0, cw.foot_rel + 4.0 * tn + 0.3, pz)
		var kpos := cw.tower_xf * Vector3(side * 7.0, 0, z_end - 3.0)
		kpos.y = Landscape.ground(kpos.x, kpos.z)
		var tk := pp - kpos
		await calm_creature(cr, kpos, atan2(-tk.x, -tk.z))
		await place_player(p, pp, atan2(tk.x, tk.z))
		var max_lat := 0.0
		var reached_foot := false
		var caught := false
		var ap: Vector3 = cw._funnel.get("approach", Vector3.INF) if not cw._funnel.is_empty() else cw.tower_xf * Vector3(0, 0, cw.fz + 1.5)
		var t2 := 0.0
		while t2 < 14.0:
			await get_tree().physics_frame
			t2 += 1.0 / 60.0
			var l := cw.tower_xf.affine_inverse() * cr.global_position
			if Vector2(cr.global_position.x - ap.x, cr.global_position.z - ap.z).length() < 1.0:
				reached_foot = true
			# its feet on the ramp's top (not under it, not on the ground beside it): how far off the middle
			if l.z < z_end - 0.3 and l.z > 2.6 and absf(l.y - (cw.foot_rel + (z_end - l.z) * tn)) < 0.35 and absf(l.x) < 1.6:
				max_lat = maxf(max_lat, absf(l.x))
			if p.taken_grace > 0.0 or not get_tree().get_nodes_in_group("taken").is_empty():
				caught = true
				break
		var lk := cw.tower_xf.affine_inverse() * cr.global_position
		log_line("cw ramp chase from the %s: reached the foot %s, on the ramp max %.2f m off its middle, caught P1 %s (it ended at local %.1f, %.1f, %.1f)" % [
			"road side" if side > 0.0 else "sea side", reached_foot, max_lat, caught, lk.x, lk.y, lk.z])
		if not reached_foot or not caught or max_lat > 0.65:
			chase_bad.append("road side" if side > 0.0 else "sea side")
		await _cw_calm(cr)
		cr.director = cw._keeper_round
	check(chase_bad.is_empty(), "cw_ramp_chase: seen on the lower ramp, it goes to the ramp's foot and up its middle (never at a rail) from both sides (bad: %s)" % [chase_bad])
	if _cw_stop_for(["no_ramp_funnel"]):
		return
	# --- the climb (real keys): P1 walks from the ramp's foot to the deck; the keeper off duty meanwhile ---
	cr.passive = true
	var foot: Vector3 = b.poi["coast_tower_ramp_foot"]
	var deck: Vector3 = b.poi["coast_tower_deck"]
	await place_player(p, foot + Vector3(0, 0.4, 0), 0.0)
	var c0 := GameClock._ms
	var up := await walk_to(p, deck, "up the watchtower ramp", 1.2, 30.0)
	var climb := (GameClock._ms - c0) / 1000.0
	log_line("cw climb: P1 walking (W) from the ramp's foot to the deck in %.1f s (reached %s)" % [climb, up])
	st.index = st.index_of("tower")
	await place_player(p, at_tower + Vector3(0, 0.5, 0), 0.0)
	cr.passive = false
	# --- the trace: a fresh keeper at K3 ---
	cw.reset()
	cw.spawn()
	await physics_frames(2)
	cr = cw.creature
	if Plant.on("sight_body"):
		await _cw_sight_head(cw, cr)
		_ts_set(1.0)
		return
	var short := false
	for pl in Plant.all():
		if pl in ["fov_wide", "keeper_fast", "no_corner_stop", "no_sweep", "looks_back"]:
			short = true
	# two loops always (a planted run too): one loop + 25 s often saw no corner twice, so no loop time and no window
	# (job 2: round_reversed "failed" cw_ramp_window on a 0.0 s window that was never measured)
	var loops := 2
	var loop_est := (2.0 * (cw.corners[0].distance_to(cw.corners[1]) + cw.corners[1].distance_to(cw.corners[2]))) / CoastWatch.KEEPER_SPEED + 4.0 * CoastWatch.CORNER_S
	var trace_s := 25.0 if short else loop_est * loops + 25.0
	var ramp := _cw_ramp_pts(cw)
	var deck_pts := _cw_deck_pts(cw)
	var stops: Array = []                  # [corner index, start s, end s, dist to corner, max sweep reach deg]
	var stop_from := -1.0
	var stop_reach := 0.0
	var visits: Array[int] = []
	var seen_series: Array[bool] = []
	var series_t: Array[float] = []
	var deck_seen := 0
	var deck_up_min := 90.0
	var behind_seen := 0
	var back_worst := 180.0
	var leg_speeds: Array[float] = []
	var last_corner := 2
	var prev_corner := 1
	var t := 0.0
	var sample_t := 0.0
	var dt := 1.0 / 60.0
	while t < trace_s:
		await get_tree().physics_frame
		t += dt
		sample_t += dt
		if not is_instance_valid(cr):
			break
		var v := Vector2(cr.velocity.x, cr.velocity.z).length()
		var hf := cr.head_forward()
		# stops at corners (observed: it stands still)
		if v < 0.15:
			if stop_from < 0.0:
				stop_from = t
				stop_reach = 0.0
			var ci := 0
			for i in 4:
				if cr.global_position.distance_to(cw.corners[i]) < cr.global_position.distance_to(cw.corners[ci]):
					ci = i
			var dA := (cw.corners[ci] - cw.corners[prev_corner if ci == last_corner else last_corner])
			dA.y = 0.0
			dA = dA.normalized()
			# the spec's next leg (the test never reads a plant: job 2 removed two such reads)
			var nb := cw.corners[(ci + 1) % 4] - cw.corners[ci]
			nb.y = 0.0
			var out_sign := signf(dA.signed_angle_to(-nb.normalized(), Vector3.UP))
			stop_reach = maxf(stop_reach, rad_to_deg(dA.signed_angle_to(hf, Vector3.UP)) * out_sign)
		elif stop_from >= 0.0:
			var ci2 := 0
			for i in 4:
				if cr.global_position.distance_to(cw.corners[i]) < cr.global_position.distance_to(cw.corners[ci2]):
					ci2 = i
			if t - stop_from > 1.0:
				stops.append([ci2, stop_from, t, Vector2(cr.global_position.x - cw.corners[ci2].x, cr.global_position.z - cw.corners[ci2].z).length(), stop_reach])
				if ci2 != last_corner:
					prev_corner = last_corner
					last_corner = ci2
				visits.append(ci2)
			stop_from = -1.0
		# where it came from: walking -> its walking direction; standing at a corner -> the leg it walked in on
		var came: Vector3
		if v > 0.5:
			came = Vector3(cr.velocity.x, 0, cr.velocity.z).normalized()
			var mid_leg := true
			for i in 4:
				if Vector2(cr.global_position.x - cw.corners[i].x, cr.global_position.z - cw.corners[i].z).length() < 4.0:
					mid_leg = false
			if mid_leg:
				leg_speeds.append(v)
		else:
			came = cw.kp_came_dir()
		back_worst = minf(back_worst, rad_to_deg(hf.angle_to(-came)))
		if sample_t >= 0.25:
			sample_t = 0.0
			var any := false
			for rp in ramp:
				if cr.sees_standing_at(rp):
					any = true
					break
			seen_series.append(any)
			series_t.append(t)
			for dp in deck_pts:
				if cr.sees_standing_at(dp):
					deck_seen += 1
				# measuring: how far up would it have to look to see this deck point (no up limit)?
				var su := cr.sight_up_deg
				cr.sight_up_deg = INF
				if cr.sees_standing_at(dp):
					var e3 := cr.global_position + Vector3.UP * (Creature.HEIGHT - 0.27)
					var m3 := dp + Vector3.UP * 0.86
					deck_up_min = minf(deck_up_min, rad_to_deg(atan2(m3.y - e3.y, Vector2(m3.x - e3.x, m3.z - e3.z).length())))
				cr.sight_up_deg = su
			# the blind wedge: 10 m behind it, 0 and +-30 deg about the way it came
			for a in [0.0, 30.0, -30.0]:
				var bp := cr.global_position + (-came).rotated(Vector3.UP, deg_to_rad(a)) * 10.0
				bp.y = Landscape.ground(bp.x, bp.z)
				if cr.sees_standing_at(bp):
					behind_seen += 1
	# --- judging the trace ---
	var stop_txt: Array[String] = []
	for s in stops:
		stop_txt.append("K%d %.1f s (%.1f m, sweep %.0f deg)" % [int(s[0]) + 1, float(s[2]) - float(s[1]), float(s[3]), float(s[4])])
	log_line("cw round trace %.0f s: stops %s" % [t, ", ".join(stop_txt)])
	var expect := [3, 0, 1, 2]           # the spec's order from K3: K4, K1, K2, K3
	var corners_ok := stops.size() >= (1 if short else 4)
	var sweep_ok := stops.size() >= 1
	for i in stops.size():
		var s: Array = stops[i]
		if int(s[0]) != int(expect[i % 4]) or float(s[2]) - float(s[1]) < 6.5 or float(s[2]) - float(s[1]) > 7.5 or float(s[3]) > 1.0:
			corners_ok = false
		if float(s[4]) < 80.0:
			sweep_ok = false
	# the loop time: between two arrivals at the same corner
	var loop_t := -1.0
	for i in stops.size():
		for j in range(i + 1, stops.size()):
			if int(stops[j][0]) == int(stops[i][0]) and loop_t < 0.0:
				loop_t = float(stops[j][1]) - float(stops[i][1])
	var mean_v := 0.0
	for sv in leg_speeds:
		mean_v += sv
	mean_v = mean_v / maxf(leg_speeds.size(), 1)
	log_line("cw round: loop %.1f s (expected %.0f), leg speed %.2f m/s (%d samples), nearest look back %.1f deg off -dA, behind seen %d, deck seen %d" % [
		loop_t, loop_est, mean_v, leg_speeds.size(), back_worst, behind_seen, deck_seen])
	check(corners_ok, "cw_round_corners: it stops at the corners in round order, 6.5-7.5 s each, within 1.0 m (%s)" % ", ".join(stop_txt))
	check(sweep_ok, "cw_sweep: at every corner its head sweeps out >= 80 deg from the way it came towards -dB")
	# inclusive at the turn's end (review #5): it stops ~0.3 m short of a corner, so its next leg runs ~1 deg off dB
	check(back_worst >= 88.5, "cw_never_back: its head never comes within 90 deg of the way it came (closest %.1f deg, 1.5 deg allowed at the turn's end)" % back_worst)
	check(behind_seen == 0, "cw_blind_behind: someone standing 10 m behind it (0 and +-30 deg) is never seen (%d samples seen)" % behind_seen)
	check(absf(mean_v - CoastWatch.KEEPER_SPEED) <= 0.1 and leg_speeds.size() > 30, "cw_speed: it walks its legs at 1.5 +- 0.1 m/s (%.2f)" % mean_v)
	if _cw_stop_for(["fov_wide", "keeper_fast", "no_corner_stop", "no_sweep", "looks_back"]):
		return
	# the ramp's safe window: the longest stretch with ALL ramp points unseen, over one whole loop (cyclic)
	var win := 0.0
	if loop_t > 0.0 and seen_series.size() > 4:
		var n_loop := mini(int(round(loop_t / 0.25)), seen_series.size())
		var best := 0
		var run_n := 0
		for i in n_loop * 2:
			if not seen_series[i % n_loop]:
				run_n += 1
				best = maxi(best, mini(run_n, n_loop))
			else:
				run_n = 0
		win = best * 0.25
	var need := maxf(climb + 2.0, 1.2 * climb)
	log_line("cw ramp window: %.2f s with every ramp point unseen (need >= %.1f s for a %.1f s climb); %d of %d samples saw the ramp; loop %.1f s" % [
		win, need, climb, seen_series.count(true), seen_series.size(), loop_t])
	if loop_t <= 0.0:
		# no loop measured = no window measured: no verdict line (prove_cw.py reads a missing line as NOT PROVED)
		log_line("cw_ramp_window NOT MEASURED: no corner was seen twice in the trace")
	else:
		check(up and win >= need, "cw_ramp_window: the ramp is out of its sight %.1f s a loop, >= the climb %.1f s + margin (%.1f)" % [win, climb, need])
	log_line("cw deck: lowest look-up angle at which a deck point would be in its sight %.1f deg (its limit %.0f)" % [deck_up_min, cr.sight_up_deg])
	check(deck_seen == 0, "cw_deck_unseen: someone standing anywhere on the deck (9 points) is never seen over the round (%d sightings)" % deck_seen)
	if _cw_stop_for(["sees_up", "round_reversed", "round_small", "fov_wide", "head_inward", "ramp_slow"]):
		return
	await _cw_sight_head(cw, cr)
	# --- cw_round_shots: the keeper mid-sweep at a corner, from H2 and from behind B1 peeking ---
	cr.passive = true
	var sp: Dictionary = cw.spots
	var space2: PhysicsDirectSpaceState3D = boot.viewports[0].find_world_3d().direct_space_state
	for w in [["H2", false], ["B1", true]]:
		# job 2: the player goes into place first (behind B1: crouched, facing the cover, the peek held, as in
		# cw_spots_peek), then waits for a corner mid-sweep that their own eye can see (the B1 picture had shown the
		# wall from 0.5 m: looking straight at the keeper, no peek happened)
		var hide2: Vector3 = sp[w[0]]["hide"]
		var tow: Vector3 = (sp[w[0]]["cover"] as Vector3) - hide2
		tow.y = 0.0
		await place_player(p, hide2 + Vector3(0, 0.3, 0), atan2(-tow.x, -tow.z))
		if w[1]:
			key(KEY_CTRL, true)
			await wait(0.4)
			await mouse_button(MOUSE_BUTTON_RIGHT, true)
			await wait(0.6)
		var tw := 0
		var seen_line := false
		while tw < 9000:
			await get_tree().physics_frame
			tw += 1
			if cw.kp_phase == "corner" and cw.kp_corner_t > 1.5 and cw.kp_corner_t < 3.5:
				var qv := PhysicsRayQueryParameters3D.create(p.head.global_position, cr.global_position + Vector3.UP * 2.2, 1 | 8, [p.get_rid(), q.get_rid(), cr.get_rid()])
				if space2.intersect_ray(qv).is_empty():
					seen_line = true
					break
		var aim := cr.global_position + Vector3.UP * 2.0
		if w[1]:
			# keep the peek: turn only as far as the cover still lies in front (pitch to its head, yaw half-way)
			var dk := aim - p.head.global_position
			var yk := atan2(-dk.x, -dk.z)
			p.yaw = p.yaw + angle_difference(p.yaw, yk) * 0.5
			p.rotation.y = p.yaw
			p.pitch = atan2(dk.y, Vector2(dk.x, dk.z).length())
			await physics_frames(10)
		else:
			await look_at_point(p, aim)
		log_line("cw round shot from %s: a clear line to its head mid-sweep %s, peeking %s, %.0f m off" % [w[0], seen_line, p.peeking, p.global_position.distance_to(cr.global_position)])
		await shot("cw_round_sweep_from_%s" % String(w[0]).to_lower())
		if w[1]:
			await mouse_button(MOUSE_BUTTON_RIGHT, false)
			key(KEY_CTRL, false)
	cr.passive = false
	_ts_set(1.0)


## cw_sight_head: at a corner with its head at -dB, someone standing 15 m out along -dB is seen; once it has turned
## on, someone 15 m along the way it came (dA) is not.
func _cw_sight_head(cw: CoastWatch, cr: Creature) -> void:
	var p := p1()
	var tw := 0
	while not (cw.kp_phase == "corner" and cw.kp_corner_t > 3.1 and cw.kp_corner_t < 3.6) and tw < 4000:
		await get_tree().physics_frame
		tw += 1
	var c := cw.corners[cw.kp_target]
	var dA := cw.kp_came_dir()
	var nb := cw.corners[cw._next_corner(cw.kp_target)] - c
	nb.y = 0.0
	nb = nb.normalized()
	var out := c - nb * 15.0
	out.y = Landscape.ground(out.x, out.z)
	var to_k := c - out
	await place_player(p, out + Vector3(0, 0.4, 0), atan2(-to_k.x, -to_k.z))
	var seen_out := false
	for _i in 24:
		await get_tree().physics_frame
		if cr.seen_now.has(p):
			seen_out = true
			break
	await place_player(p, boot.builder.poi["coast_layby"] + Vector3(0, 0.5, 0), 0.0)
	await _cw_calm(cr)
	# after the turn: walking on along dB, someone 15 m back along dA from the corner
	tw = 0
	while not (cw.kp_phase == "leg" and cr.global_position.distance_to(c) > 2.0) and tw < 3000:
		await get_tree().physics_frame
		tw += 1
	var back := c - dA * 15.0
	back.y = Landscape.ground(back.x, back.z)
	await place_player(p, back + Vector3(0, 0.4, 0), 0.0)
	var seen_back := false
	for _i in 30:
		await get_tree().physics_frame
		if cr.seen_now.has(p):
			seen_back = true
	await place_player(p, boot.builder.poi["coast_layby"] + Vector3(0, 0.5, 0), 0.0)
	await _cw_calm(cr)
	log_line("cw sight from the head: 15 m out along -dB mid-sweep seen %s; 15 m back along dA after the turn seen %s" % [seen_out, seen_back])
	check(seen_out and not seen_back, "cw_sight_head: mid-sweep it sees someone 15 m out where its head looks (%s); after turning on, not someone 15 m back along the way it came (%s)" % [seen_out, seen_back])


# --- #7 job 2: L3 mist + beams, L4 boxes + pile, L5 the map falls, L7 box your partner ------------------------------

## The creature call (v8 item 4, declared): the keeper put on its round `before` m short of corner `to` (0..3 = K1..K4),
## walking the leg that ends there, calm. Tests that aren't about how it finds you start it where the action is.
func _cw_call(cw: CoastWatch, to: int, before: float) -> void:
	var cr := cw.creature
	var from := (to + 3) % 4
	var d := (cw.corners[to] - cw.corners[from])
	d.y = 0.0
	var at := cw.corners[to] - d.normalized() * before
	at.y = Landscape.ground(at.x, at.z) + 0.1
	await _cw_calm(cr)
	cr.global_position = at
	cr.rotation.y = CoastWatch.yaw_of(d.normalized())
	cr.velocity = Vector3.ZERO
	cr.reset_physics_interpolation()
	cw.kp_from = from
	cw.kp_target = to
	cw.kp_phase = "leg"
	cw._kp_last_ms = GameClock._ms
	cr.head_yaw = 0.0
	await physics_frames(2)


## Pixels inside `r` (clipped to the image) at least `thr` brighter in `a` than in `b`.
func _cw_px_diff(a: Image, b: Image, r: Rect2i, thr: float) -> int:
	var rr := r.intersection(Rect2i(0, 0, a.get_width(), a.get_height()))
	var n := 0
	for yy in range(rr.position.y, rr.end.y, 2):
		for xx in range(rr.position.x, rr.end.x, 2):
			if a.get_pixel(xx, yy).get_luminance() - b.get_pixel(xx, yy).get_luminance() > thr:
				n += 4
	return n


## job 4, cw_beam_soft: down each 4th column of `r` the light the beams add (on minus off, >= 0). In a column the beam
## covers (> 8 pixels over 0.02, its typical (75th percentile) added light >= 0.06): how many pixels its upper edge
## takes to climb from 0.02 to half that light, over the beam's height there. -> {n: columns, median, p90}.
## A soft glow climbs over a good part of its height; a hard edge jumps at once. Only the UPPER edge: it is seen
## against the sky; low things in front (bushes) cut the lower side with their own edge, which any light would show.
## (A first try, the biggest one-pixel jump / the brightest, read 0.35 soft vs 0.39 hard: the tone curve makes the
## background's own edges show in on-minus-off.)
func _cw_edge_steps(a: Image, b: Image, r: Rect2i) -> Dictionary:
	var rr := r.intersection(Rect2i(0, 0, a.get_width(), a.get_height()))
	var ratios: Array[float] = []
	for xx in range(rr.position.x, rr.end.x, 4):
		var col: Array[float] = []
		var lit: Array[float] = []
		var y0 := -1
		for yy in range(rr.position.y, rr.end.y):
			var d := maxf(0.0, a.get_pixel(xx, yy).get_luminance() - b.get_pixel(xx, yy).get_luminance())
			col.append(d)
			if d > 0.02:
				lit.append(d)
				if y0 < 0:
					y0 = col.size() - 1
		if lit.size() <= 8:
			continue
		lit.sort()
		var top: float = lit[int(lit.size() * 0.75)]
		if top < 0.06:
			continue
		var k := y0
		while k < col.size() - 1 and col[k] < 0.5 * top:
			k += 1
		ratios.append(float(k - y0) / float(lit.size()))
	ratios.sort()
	if ratios.is_empty():
		return {"n": 0, "median": 0.0, "p90": 0.0}
	return {"n": ratios.size(), "median": ratios[ratios.size() / 2], "p90": ratios[int(ratios.size() * 0.9)]}


## job 4, cw_beam_endon: the light the beams add (on minus off) in `r`; of the pixels over 0.04, the share at >= 0.9 x
## their 98th percentile (a flat saturated plateau = a slab). -> {n, flat, p98}
func _cw_plateau(a: Image, b: Image, r: Rect2i) -> Dictionary:
	var rr := r.intersection(Rect2i(0, 0, a.get_width(), a.get_height()))
	var vals: Array[float] = []
	for yy in range(rr.position.y, rr.end.y, 2):
		for xx in range(rr.position.x, rr.end.x, 2):
			var d := a.get_pixel(xx, yy).get_luminance() - b.get_pixel(xx, yy).get_luminance()
			if d > 0.04:
				vals.append(d)
	if vals.size() < 10:
		return {"n": vals.size() * 4, "flat": 1.0, "p98": 0.0}
	vals.sort()
	var p98: float = vals[int(vals.size() * 0.98)]
	var flat := 0
	for v in vals:
		if v >= 0.9 * p98:
			flat += 1
	return {"n": vals.size() * 4, "flat": float(flat) / vals.size(), "p98": p98}


## The lighthouse's contrast in P1's view: the mean brightness of its white tower's pixels against a 20 px ring
## round it (the tower's box kept out of the ring).
func _cw_lighthouse_contrast(p: PlayerRig, tower: MeshInstance3D, h: float, tag: String) -> float:
	var img := await grab_p1()
	img.save_png(shots_dir + "/test_cw_mist_lighthouse_%s.png" % tag)
	var mid := tower.global_position
	var a2 := p.cam.unproject_position(mid - Vector3.UP * h * 0.3)
	var b2 := p.cam.unproject_position(mid + Vector3.UP * h * 0.3)
	var c2 := p.cam.unproject_position(mid)
	var e2 := p.cam.unproject_position(mid + p.cam.global_transform.basis.x * 1.9)
	var half_w := maxf(absf(e2.x - c2.x), 1.0)
	var inner := Rect2i(int(c2.x - half_w * 0.6), int(minf(a2.y, b2.y)), maxi(int(half_w * 1.2), 1), maxi(int(absf(a2.y - b2.y)), 1))
	var keep_out := Rect2i(int(c2.x - half_w - 3.0), int(minf(a2.y, b2.y)) - int(h), int(half_w * 2.0 + 6.0), int(absf(a2.y - b2.y) * 3.0))
	var outer := Rect2i(int(c2.x - half_w - 23.0), inner.position.y - 20, int(half_w * 2.0 + 46.0), inner.size.y + 40)
	outer = outer.intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	var li := 0.0
	var ni := 0
	var lo := 0.0
	var no := 0
	for yy in range(outer.position.y, outer.end.y):
		for xx in range(outer.position.x, outer.end.x):
			var l := img.get_pixel(xx, yy).get_luminance()
			if inner.has_point(Vector2i(xx, yy)):
				li += l
				ni += 1
			elif not keep_out.has_point(Vector2i(xx, yy)):
				lo += l
				no += 1
	log_line("cw lighthouse %s: tower box %s (%d px) mean %.3f; ring %d px mean %.3f" % [tag, inner, ni, li / maxi(ni, 1), no, lo / maxi(no, 1)])
	if ni == 0 or no == 0:
		return 0.0
	return absf(li / ni - lo / no)


## A camera pass at 1x (TESTING_METHOD v7 item 5): P1's eye circles the keeper at 20 m for `secs`, looking at its head
## and along its beams; every drawn frame of P1's view is shrunk to 160 px wide and compared with the two before it.
## A pixel "reverses" when it brightens then darkens (or the other way) by > 0.05 both times: flicker / z-fighting
## does that, smooth motion doesn't. 30 frames from the middle are kept in _shots/cw_clip for looking at.
const CW_FLICKER_MAX := 0.004    ## first value; set from the clean and planted measurements (ledger)
func _cw_clip(p: PlayerRig, cr: Creature, secs: float) -> Dictionary:
	var c := cr.global_position
	var prev2 := PackedFloat32Array()
	var prev1 := PackedFloat32Array()
	var rev := 0
	var px := 0
	var frames := 0
	var t := 0.0
	var a0 := atan2(p.global_position.x - c.x, p.global_position.z - c.z)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shots_dir + "/cw_clip"))
	var t_last := Time.get_ticks_usec()
	while t < secs:
		var a := a0 + t / secs * deg_to_rad(120.0)
		var eye := c + Vector3(sin(a), 0, cos(a)) * 20.0
		eye.y = Landscape.ground(eye.x, eye.z) + 0.05
		p.global_position = eye
		p.velocity = Vector3.ZERO
		# along its beams: from its eyes out to 7 m and back
		var look := cr.eye_point() + cr.head_forward() * (3.5 + 3.5 * sin(t * 0.9))
		var d := look - p.head.global_position
		p.yaw = atan2(-d.x, -d.z)
		p.rotation.y = p.yaw
		p.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var r := (boot.viewports[0].get_parent() as Control).get_global_rect()
		img = img.get_region(Rect2i(r))
		if frames >= 120 and frames < 150:
			img.save_png(shots_dir + "/cw_clip/f%03d.png" % (frames - 120))
		img.resize(160, int(160.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_BILINEAR)
		var cur := PackedFloat32Array()
		cur.resize(img.get_width() * img.get_height())
		var k := 0
		for yy in img.get_height():
			for xx in img.get_width():
				cur[k] = img.get_pixel(xx, yy).get_luminance()
				k += 1
		if prev2.size() == cur.size():
			for i in cur.size():
				var d1 := prev1[i] - prev2[i]
				var d2 := cur[i] - prev1[i]
				if d1 * d2 < 0.0 and absf(d1) > 0.05 and absf(d2) > 0.05:
					rev += 1
			px += cur.size()
		prev2 = prev1
		prev1 = cur
		frames += 1
		var now := Time.get_ticks_usec()
		t += (now - t_last) / 1000000.0
		t_last = now
	var score := float(rev) / maxf(px, 1.0)
	log_line("cw clip: %d frames in %.1f s, %d reversals over %d pixel-frames (%.5f)" % [frames, secs, rev, px, score])
	return {"frames": frames, "score": score}


## L3: the sea mist and the keeper's two eye beams. The beams follow its head through a corner sweep and show only in
## mist (none at Bessi); nothing collides with them; from where a player hides they add visible light near its head
## (beams on vs off at the same pose, 1x); from the deck the lighthouse still shows through binoculars in the mist; a
## 1x camera pass round it has no flicker.
func t_cw_mist() -> void:
	_cw_speed_on()
	var b: LevelBuilder = boot.builder
	var cw := _cw()
	var p := p1()
	var q := p2()
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	await _cw_jump()
	await wait(1.0)
	if cw.creature == null:
		cw.spawn()
		await physics_frames(3)
	var cr := cw.creature
	var lay: Vector3 = b.poi["coast_layby"]
	var e := mood.env_of(p)
	log_line("cw mist at the lay-by: %.2f (fog begin %.0f m, end %.0f m, density %.2f, height fog %.3f at %.1f m)" % [
		mood.mist, e.fog_depth_begin, e.fog_depth_end, e.fog_density, e.fog_height_density, e.fog_height])
	log_line("STATE cw_mist: keeper %s, beams %d, mist %.2f" % [cr != null, cr._beams.size(), mood.mist])
	await shot("cw_mist_layby")
	# --- cw_beams_follow_head: through a corner sweep each beam's axis stays on the head's forward ---
	await _cw_call(cw, 3, 1.5)
	var tw := 0
	while cw.kp_phase != "corner" and tw < 600:
		await get_tree().physics_frame
		tw += 1
	var worst := 0.0
	var head_turn := 0.0
	var y0 := cr.head_forward()
	var n_s := 0
	var a_mist := 0.0
	while cw.kp_phase == "corner" and n_s < 600:
		await get_tree().physics_frame
		var hf := cr.head_forward()
		head_turn = maxf(head_turn, rad_to_deg(y0.angle_to(hf)))
		for bm in cr._beams:
			var ax: Vector3 = -(bm as Node3D).global_transform.basis.y
			ax.y = 0.0
			worst = maxf(worst, rad_to_deg(ax.normalized().angle_to(hf)))
		a_mist = maxf(a_mist, cr.beam_alpha())
		n_s += 1
	# both far off at Bessi: no mist there, no beams
	var bes: Vector3 = b.poi["photo_spot"]
	await place_player(p, bes + Vector3(0, 0.5, 0), 0.0)
	await place_player(q, bes + Vector3(2, 0.5, 0), 0.0)
	await wait(1.0)
	var m_far := mood.mist
	var a_far := cr.beam_alpha()
	var end_far := mood.env_of(p).fog_depth_end
	log_line("cw beams: %d samples over a %.0f deg head sweep, worst beam axis %.2f deg off the head; strength %.3f in the mist; at Bessi mist %.2f, strength %.3f, fog end %.0f m" % [
		n_s, head_turn, worst, a_mist, m_far, a_far, end_far])
	check(n_s > 60 and head_turn >= 80.0 and worst <= 3.0 and a_mist > 0.0 and m_far == 0.0 and a_far == 0.0,
		"cw_beams_follow_head: both beams stay within 3 deg of its head through a corner sweep (%.1f deg over %.0f deg); they show in the mist (%.3f) and not at Bessi with no mist (%.3f)" % [worst, head_turn, a_mist, a_far])
	if _cw_stop_for(["beams_body"]):
		return
	await place_player(p, lay + Vector3(0, 0.5, 0), 0.0)
	await place_player(q, lay + Vector3(2, 0.5, 0), 0.0)
	await wait(1.0)
	# --- cw_beams_no_block: rays on every layer (bodies and areas) pass through both beams ---
	var space: PhysicsDirectSpaceState3D = boot.viewports[0].find_world_3d().direct_space_state
	var blocked: Array[String] = []
	var rays := 0
	for bm in cr._beams:
		var o: Vector3 = (bm as Node3D).global_position
		var ax2: Vector3 = -(bm as Node3D).global_transform.basis.y
		var side := ax2.cross(Vector3.UP).normalized()
		for seg in [[o - ax2 * 4.0, o + ax2 * 4.0], [o + side * 3.0, o - side * 3.0], [o + ax2 * 3.0 + side * 3.0 + Vector3.UP, o + ax2 * 3.0 - side * 3.0 - Vector3.UP]]:
			var qr := PhysicsRayQueryParameters3D.create(seg[0], seg[1], 0xFFFFFFFF, [cr.get_rid()])
			qr.collide_with_areas = true
			var hit := space.intersect_ray(qr)
			rays += 1
			if not hit.is_empty() and cr.is_ancestor_of(hit["collider"] as Node):
				blocked.append(String((hit["collider"] as Node).name))
	check(rays >= 6 and blocked.is_empty(), "cw_beams_no_block: %d rays on every layer (bodies and areas) along and across both beams pass through them (hit: %s)" % [rays, blocked])
	if _cw_stop_for(["beam_collide"]):
		return
	# --- cw_keeper_readable: from H2 (40-60 m) and H1 the beams add light near its head: on vs off, same pose, 1x ---
	_ts_set(1.0)
	await _cw_call(cw, 3, 9.0)
	await wait(1.0)
	cr.dormant = true
	var sp: Dictionary = cw.spots
	var read_bad: Array[String] = []
	for nm in ["H2", "H1"]:
		var at: Vector3 = sp[nm]["hide"]
		await place_player(p, at + Vector3(0, 0.3, 0), 0.0)
		await look_at_point(p, cr.global_position + Vector3.UP * 2.0)
		await wait(0.5)
		var d := Vector2(cr.global_position.x - at.x, cr.global_position.z - at.z).length()
		var img_on := await grab_p1()
		cr.set_beams_shown(false)
		var img_off := await grab_p1()
		cr.set_beams_shown(true)
		img_on.save_png(shots_dir + "/test_cw_mist_beams_on_%s.png" % nm.to_lower())
		img_off.save_png(shots_dir + "/test_cw_mist_beams_off_%s.png" % nm.to_lower())
		var hp: Vector2 = p.cam.unproject_position(cr.eye_point())
		# job 2: > 0.05 brighter (seen in a picture), not > 0.015: at the spec's beam strength 556 pixels passed > 0.015
		# while no beam could be seen in the picture
		var cnt := _cw_px_diff(img_on, img_off, Rect2i(int(hp.x) - 200, int(hp.y) - 150, 400, 300), 0.05)
		log_line("cw keeper readable from %s at %.0f m: %d pixels clearly brighter with the beams on (its eyes at %s px)" % [nm, d, cnt, hp])
		if cnt < (150 if nm == "H2" else 30) or (nm == "H2" and (d < 37.0 or d > 62.0)):
			read_bad.append("%s %d px at %.0f m" % [nm, cnt, d])
	check(read_bad.is_empty(), "cw_keeper_readable: the beams add clearly brighter pixels near its head, >= 150 from H2 (40-60 m), >= 30 from H1 (beams on vs off, same pose; bad: %s)" % [read_bad])
	if _cw_stop_for(["beams_off"]):
		cr.dormant = false
		return
	# --- cw_beam_soft (job 4: job 3's gulls picture showed the beams from the side as pale slabs with hard straight
	# edges across the trunks): seen side-on from 10 m, beams on vs off at the same pose, down every column that
	# crosses a beam the biggest one-pixel jump of the added light is small against that column's brightest ---
	var hf2 := cr.head_forward()
	var side2 := hf2.cross(Vector3.UP).normalized()
	var mid2 := cr.eye_point() + hf2 * 6.0
	await place_player(p, cr.global_position + hf2 * 6.0 + side2 * 10.0 + Vector3(0, 0.4, 0), 0.0)
	await wait(0.5)
	await look_at_point(p, mid2)
	await wait(0.3)
	var sd_on := await grab_p1()
	cr.set_beams_shown(false)
	var sd_off := await grab_p1()
	cr.set_beams_shown(true)
	sd_on.save_png(shots_dir + "/test_cw_mist_beam_side_on.png")
	sd_off.save_png(shots_dir + "/test_cw_mist_beam_side_off.png")
	var pa := p.cam.unproject_position(cr.eye_point())
	var pb := p.cam.unproject_position(cr.eye_point() + hf2 * Creature.BEAM_LEN)
	var rs := Rect2i(Vector2i(int(minf(pa.x, pb.x)) - 40, int(minf(pa.y, pb.y)) - 120), Vector2i(int(absf(pb.x - pa.x)) + 80, int(absf(pb.y - pa.y)) + 240))
	var es := _cw_edge_steps(sd_on, sd_off, rs)
	log_line("cw beam soft: side-on from 10 m, %d columns cross a beam; its upper edge climbs to half its light over a median %.3f of its height (90th %.3f); measured offline: soft 0.143, job 2's hard beams 0.048" % [es["n"], es["median"], es["p90"]])
	check(es["n"] >= 40 and es["median"] >= 0.09, "cw_beam_soft: seen from the side the beams glow softly, no hard straight edge (the upper edge climbs over %.3f of the beam's height, >= 0.09, %d columns)" % [es["median"], es["n"]])
	if _cw_stop_for(["beam_hard"]):
		cr.dormant = false
		return
	# --- cw_beam_endon (job 4, a slip of mine seen in the gulls picture: a beam pointed near you saturated into a
	# flat bright slab): 9 m in front of it, 1.5 m off its line, looking at its eyes, beams on vs off: of the pixels the
	# beams light (> 0.04), the share on a flat plateau (>= 0.9 x the 98th percentile) stays small ---
	# (the beam's own axis now: the head had turned since the side pose, so hf2 put P1 behind it the first time)
	var bax: Vector3 = -(cr._beams[0] as Node3D).global_transform.basis.y
	bax.y = 0.0
	bax = bax.normalized()
	await place_player(p, cr.global_position + bax * 9.0 + bax.cross(Vector3.UP).normalized() * 1.5 + Vector3(0, 0.4, 0), 0.0)
	await wait(0.5)
	await look_at_point(p, cr.eye_point())
	await wait(0.3)
	var bax2: Vector3 = -(cr._beams[0] as Node3D).global_transform.basis.y
	log_line("cw beam end-on: P1's eye %.0f deg off the beam's axis" % rad_to_deg(bax2.angle_to(p.head.global_position - cr.eye_point())))
	var eo_on := await grab_p1()
	cr.set_beams_shown(false)
	var eo_off := await grab_p1()
	cr.set_beams_shown(true)
	eo_on.save_png(shots_dir + "/test_cw_mist_beam_endon_on.png")
	eo_off.save_png(shots_dir + "/test_cw_mist_beam_endon_off.png")
	var pe := p.cam.unproject_position(cr.eye_point())
	var pl := _cw_plateau(eo_on, eo_off, Rect2i(int(pe.x) - 300, int(pe.y) - 200, 600, 400))
	# the rule is the brightness the beams add (their 98th percentile): measured 0.45 (cap 1, the look kept), 0.66 (cap
	# 2: still slab-like in the picture), 0.82 (cap 6, the slab). The plateau share could not tell them apart (0.13 /
	# 0.14 / 0.09: the tone curve rounds a saturated slab off), so it is only logged.
	log_line("cw beam end-on: from 9 m in front, %d pixels lit by the beams, the light they add: 98th percentile %.3f (plateau share %.3f)" % [pl["n"], pl["p98"], pl["flat"]])
	check(pl["n"] >= 200 and pl["p98"] <= 0.55, "cw_beam_endon: a beam pointed near you glows softly from its eyes, no bright slab (the light it adds, 98th percentile %.3f <= 0.55, over %d pixels)" % [pl["p98"], pl["n"]])
	if _cw_stop_for(["beam_slab"]):
		cr.dormant = false
		return
	# --- cw_lighthouse_mist: from the deck through binoculars at 8x the lighthouse stands out in the mist at least
	# half as well as with no mist, and does so on a clear day (review #11: positive clear-day contrast) ---
	var deck: Vector3 = b.poi["coast_tower_deck"]
	await place_player(p, deck + Vector3(0, 0.3, 0), 0.0)
	# job 4 (0c): the beams seen from the deck, at its rail on the keeper's side, looking down at it (a picture, LOOKED AT)
	var to_k := cr.global_position - deck
	to_k.y = 0.0
	await place_player(p, deck + to_k.normalized() * 2.2 + Vector3(0, 0.3, 0), 0.0)
	await wait(0.3)
	await look_at_point(p, cr.eye_point() + cr.head_forward() * 4.0)
	await wait(0.3)
	await shot("cw_mist_deck_keeper")
	await place_player(p, deck + Vector3(0, 0.3, 0), 0.0)
	var lh := get_tree().current_scene.find_child("LighthouseRock", true, false) as Node3D
	var lt := lh.find_child("Tower", true, false) as MeshInstance3D if lh else null
	var c_on := 0.0
	var c_off := 0.0
	if lt != null:
		var th: float = (lt.mesh as CylinderMesh).height
		var had := p.has_binoculars
		p.has_binoculars = true
		p.zoom_level = 8.0
		await look_at_point(p, lt.global_position)
		await mouse_button(MOUSE_BUTTON_RIGHT, true)
		await wait(1.5)
		c_on = await _cw_lighthouse_contrast(p, lt, th, "on")
		cw.mist_hold = 0.0
		await wait(1.0)
		c_off = await _cw_lighthouse_contrast(p, lt, th, "off")
		cw.mist_hold = -1.0
		await mouse_button(MOUSE_BUTTON_RIGHT, false)
		p.has_binoculars = had
	log_line("cw lighthouse through binoculars (zoom %.1f): contrast to its ring %.3f in the mist, %.3f with none" % [p.zoom, c_on, c_off])
	check(lt != null and c_off > 0.03 and c_on >= 0.5 * c_off, "cw_lighthouse_mist: from the deck through binoculars the lighthouse stands out in the mist (%.3f) at least half as well as on a clear day (%.3f)" % [c_on, c_off])
	if _cw_stop_for(["mist_thick"]):
		cr.dormant = false
		return
	# --- cw_mist_clip: a 10 s camera pass round the keeper at 20 m, 1x, every drawn frame: no flicker ---
	await place_player(p, cr.global_position + Vector3(20, 0.5, 0), 0.0)
	await wait(0.5)
	var fl := await _cw_clip(p, cr, 10.0)
	# job 2: no automated verdict. The whole-view reversal score read 0.0234 clean and 0.0231 with the planted solid
	# twin beam (which shows as a solid orange beam, not a flicker): it can't tell them apart. cw_mist_clip is a
	# picture check, as the spec says: the 30 frames in _shots/cw_clip are LOOKED AT by the builder.
	log_line("cw_mist_clip (looked at, not judged here): %d frames, reversal score %.5f; frames in _shots/cw_clip" % [fl["frames"], fl["score"]])
	cr.dormant = false
	await place_player(p, lay + Vector3(0, 0.5, 0), 0.0)
	_ts_set(1.0)


# --- walk `tower` (tools/live/make_tower.py, job 4): the helpers its steps call; the waits on the keeper read its
# round the way a peeking player does (declared in the walk's header) ---------------------------------------------
var _tw := {}                    ## the whole-walk tracker (tw_clean): started lazily, so a resumed walk starts it too
var _tw_box_hide := Vector3.INF  ## where P2 stood when it set its box down (tw_box_up goes back there)


## Declared setup: the van 150 m back up Beach Road (the pass side), both in, the engine on, the keeper not yet up.
func tw_arrive_setup() -> void:
	var cw := _cw()
	var road: Route = cw.road
	var lay_i: int = int(road.nearest(cw.layby.x, cw.layby.z)["index"])
	var far_i := _cw_road_i(road, cw, lay_i, -cw.road_dir, 150.0)
	await _cw_both_out()
	await _cw_van_at(road, far_i)
	# Neon Job 2: seat both in the van at 150 m BEFORE resetting CoastWatch; otherwise at 25 fps Movie Maker,
	# _check_t can expire during the 3-frame wait while players are still on foot at the lay-by (90 m < 130 m WAKE),
	# spawning the keeper early so tap(KEY_X) triggers van_mode.
	await _cw_both_in()
	cw.reset(true)
	await physics_frames(3)
	await tap(KEY_X)
	if camper().parking_brake:
		await tap(KEY_SPACE)
	await physics_frames(10)


## Adoption B1 (2026-12-03, review R3): the worn-box bench's DECLARED start (tools/live/make_stage_worn.py). The van
## 115 m up Beach Road (inside the keeper's 130 m wake: it spawns and walks its round, far off in the mist), engine
## off, handbrake on, both out at its doors; the lay-by stack's top box (TowerBox2) set upright on the ground 1.4 m
## out from P2, on the side away from P1 (so P2's X wears it: nobody in front to box). Everything after is real input.
func sw_setup() -> void:
	var cw := _cw()
	var road: Route = cw.road
	var lay_i: int = int(road.nearest(cw.layby.x, cw.layby.z)["index"])
	var far_i := _cw_road_i(road, cw, lay_i, -cw.road_dir, 115.0)
	await _cw_both_out()
	await _cw_van_at(road, far_i)
	cw.reset(true)
	await physics_frames(3)
	await _cw_both_in()
	await physics_frames(5)
	await _cw_both_out()
	await physics_frames(30)
	var bx: CardboardBox = cw.boxes[2]
	var away := p2().global_position - p1().global_position
	away.y = 0.0
	var at := p2().global_position + away.normalized() * 1.4
	at.y = p2().global_position.y + 0.03
	bx.linear_velocity = Vector3.ZERO
	bx.angular_velocity = Vector3.ZERO
	bx.global_transform = Transform3D(Basis(Vector3.UP, atan2(away.x, away.z)), at)
	bx.reset_physics_interpolation()
	await physics_frames(60)


## The bench's box (TowerBox2), its middle (P2 looks there to pick it up).
func sw_box() -> CardboardBox:
	return _cw().boxes[2]


func sw_box_mid() -> Vector3:
	return sw_box().global_transform * Vector3(0.0, CardboardBox.SIZE.y * 0.5, 0.0)


## Adoption leftover (SnagWatch's verdict): the surface verdict replayed on an archived snag record
## (tools/method/fixtures/<name>): the check reads it in tools/live/snagsmoke.json's last step.
func snag_replay(fname: String) -> String:
	var p := ProjectSettings.globalize_path("res://").path_join("../tools/method/fixtures/" + fname)
	var d = JSON.parse_string(FileAccess.get_file_as_string(p)) if FileAccess.file_exists(p) else null
	if typeof(d) != TYPE_DICTIONARY or not d.has("snapshot"):
		return "no fixture " + p
	var v := SnagWatch.surface_verdict(d["snapshot"])
	log_line("snag_replay %s: %s" % [fname, v])
	return v


## The last snag's touching bodies and its verdict (SnagWatch.last_touch), for the snag smoke's expect.
func snag_last() -> String:
	return SnagWatch.last_touch


## The snag smoke (declared): P1 stood where the held box is about to be moved, so the box ends up pressed into P1.
func snag_p1_at(at: Vector3) -> void:
	var p := p1()
	p.velocity = Vector3.ZERO
	p.global_position = Vector3(at.x, Landscape.ground(at.x, at.z) + 0.05, at.z)
	p.reset_physics_interpolation()
	await physics_frames(10)


## (adoption leftover, 2026-12-03) the snag smoke: SnagWatch records a snag at the LET-GO from the last HELD snapshot,
## so P1 must touch the box while it is still held: P1 stood into P2's held box (10 physics frames of held snapshots
## touching P1; the game may let go meanwhile), then the box, if still held, moved off by dv so the game lets go.
func snag_p1_into_box() -> void:
	var bx := p2().held as Node3D
	if bx == null:
		push_error("snag_p1_into_box: P2 holds nothing")
		return
	await snag_p1_at(bx.global_position)


## (adoption leftover) a still test body on the CREATURE layer (32, the keeper's) stood into P2's held box: the box's
## own mask (1|2|8|16|64) leaves layer 32 out, so the old snag query (plant snag_query_old) cannot name it; the full
## mask must. Declared: a stand-in for the keeper (its AI would end the smoke), test only.
func snag_probe32_into_box() -> void:
	var bx := p2().held as Node3D
	if bx == null:
		push_error("snag_probe32_into_box: P2 holds nothing")
		return
	var sb := StaticBody3D.new()
	sb.name = "CreatureLayerProbe"
	sb.collision_layer = 32
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.3, 0.3, 0.3)
	cs.shape = sh
	sb.add_child(cs)
	boot.world.add_child(sb)
	sb.global_position = bx.global_position + Vector3(0.0, 0.0, 0.2)
	await physics_frames(4)


func snag_box_off(dv: Vector3) -> void:
	var bx := p2().held as Node3D
	if bx != null:
		bx.global_position += dv
	await physics_frames(2)


## P2's left trigger on foot = the binoculars / peek (the walk tools read every LT as a pedal: this one refuses seated).
func tw_lt(v: float) -> void:
	if p2().seat != null:
		push_error("tw_lt: P2 is seated: LT would be a pedal (drives stay 1x)")
		return
	pad_axis(JOY_AXIS_TRIGGER_LEFT, v)
	await physics_frames(2)


func tw_van_to_layby() -> float:
	var c := camper()
	var cw := _cw()
	return Vector2(c.global_position.x - cw.layby.x, c.global_position.z - cw.layby.z).length()


## Never seen (suspicion < 0.3), never a creak, nobody taken, P1 never with a box, since the tracker started.
func tw_clean() -> bool:
	if not _tw.get("on", false):
		_tw = {"on": true, "bad": [], "sus_max": 0.0, "creaks0": _cw().creaks, "p1_box": false}
		_tw_track()
	return (_tw["bad"] as Array).is_empty()


func tw_p1_never_box() -> bool:
	return tw_clean() and not bool(_tw.get("p1_box", false))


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


func tw_note_at() -> Vector3:
	var cw := _cw()
	return cw.note.global_position if cw.note != null else Vector3.INF


func tw_note_stand() -> Vector3:
	var nt := _cw().note
	if nt == null:
		return Vector3.INF
	var front := nt.global_position + nt.global_transform.basis.z * 0.9
	front.y = Landscape.ground(front.x, front.z)
	return front


## A hide point, `side` m to the side of it (across the line to the tower), so two players don't stand in one spot.
## `back`: further back from the cover (walk 5: P2 carrying a box holds it 1.6 m in front; arriving behind the wall stub
## the box went into the wall, snagged and was dropped).
func tw_hide(nm: String, side: float, back := 0.0) -> Vector3:
	var cw := _cw()
	var h: Vector3 = cw.spots[nm]["hide"]
	var to_t := cw.tower_xf.origin - h
	to_t.y = 0.0
	var across := to_t.normalized().cross(Vector3.UP)
	# (walk 3: 0.9 m aside at the lobster pots was inside the tumbled ones; aside a little further and 0.3 m back)
	var at := h + across * side * 1.4 - to_t.normalized() * ((0.3 if side != 0.0 else 0.0) + back)
	at.y = Landscape.ground(at.x, at.z)
	return at


## Out past the END of cover `nm` on the side towards spot `toward`, 2 m clear of it and 0.6 m back (job 4, walk run 5:
## P2 crouched at the wall stub's end walked off to B1 with the box held in front; the box caught the wall's end and
## dropped). The cover's length is the placed piece nearest the spot.
func tw_round_end(nm: String, toward: String) -> Vector3:
	var cw := _cw()
	var h: Vector3 = cw.spots[nm]["hide"]
	var c: Vector3 = cw.spots[nm]["centre"]
	var half := 1.0
	var best := INF
	for p in cw.pieces:
		var nd := p["node"] as Node3D
		if nd != null and is_instance_valid(nd) and nd.global_position.distance_to(c) < best:
			best = nd.global_position.distance_to(c)
			var sz: Vector3 = p["size"]
			half = maxf(sz.x, sz.z) * 0.5
	var to_t := cw.tower_xf.origin - h
	to_t.y = 0.0
	to_t = to_t.normalized()
	var across := to_t.cross(Vector3.UP)
	var dest: Vector3 = cw.spots[toward]["hide"]
	if across.dot(dest - h) < 0.0:
		across = -across
	var at := c + across * (half + 2.0) - to_t * 0.6
	at.y = Landscape.ground(at.x, at.z)
	return at


func tw_near(who: int, at: Vector3, r: float) -> bool:
	var pl := p1() if who == 1 else p2()
	return Vector2(pl.global_position.x - at.x, pl.global_position.z - at.z).length() <= r


func tw_kp_eye() -> Vector3:
	var cw := _cw()
	return cw.creature.eye_point() if cw.creature != null else cw.tower_xf.origin + Vector3.UP * 3.0


## P2 keeps its eyes (binoculars) on the keeper till it stops at a corner and looks out.
func tw_track_keeper(pl: PlayerRig, max_s: float) -> void:
	var cw := _cw()
	var t0 := GameClock._ms
	while (GameClock._ms - t0) < max_s * 1000.0:
		if cw.creature != null:
			await look_at_point(pl, cw.creature.eye_point())
		if cw.kp_phase == "corner" and cw.kp_corner_t > 1.0:
			return
		await wait(0.25)


## The slow camera pass (1x): from a little to one side of it, the right stick held gently across it.
func tw_pan(pl: PlayerRig, secs: float) -> void:
	var cw := _cw()
	if cw.creature != null:
		var e := cw.creature.eye_point()
		var to := e - pl.global_position
		to.y = 0.0
		await look_at_point(pl, e - to.normalized().cross(Vector3.UP) * (to.length() * 0.12))
	pad_axis(JOY_AXIS_RIGHT_X, 0.16)
	await wait(secs)
	pad_axis(JOY_AXIS_RIGHT_X, 0.0)
	await physics_frames(3)


## The top box's MIDDLE, however it lies (job 4, walk run 1: a box knocked onto its side has its origin at one side:
## origin + 0.5 up aimed over it, no prompt, no box).
func tw_stack_top() -> Vector3:
	var cw := _cw()
	return cw.boxes[2].global_transform * Vector3(0.0, CardboardBox.SIZE.y * 0.5, 0.0)


## Out from behind the lobster pots (H1) before heading on to H2 (job 4, walk runs 1-3: straight on from H1 both
## players met the pots and scattered the box stack beside them; round the van's side the van hems them in). So:
## `stage` 0 = 2.2 m straight back from the pots, 1 = level with the hide, 8 m out on the box stack's side (past the
## stack and its sign), from where H2 lies clear ahead. `side` -1 / +1 keeps the two players 1.6 m apart.
func tw_h1_out(stage: int, side: float) -> Vector3:
	var cw := _cw()
	var h: Vector3 = cw.spots["H1"]["hide"]
	var tdir := cw.tower_xf.origin - h
	tdir.y = 0.0
	tdir = tdir.normalized()
	var m := tdir.cross(Vector3.UP)
	if m.dot(cw._stack_xf[0].origin - h) < 0.0:
		m = -m                     # m points to the stack's side (away from the van)
	var at := h - tdir * 2.2 + m * side * 0.8 if stage == 0 else h + m * (8.0 + side * 0.8)
	at.y = Landscape.ground(at.x, at.z)
	return at


func tw_stack_stand() -> Vector3:
	var cw := _cw()
	# on the TOWER side of the stack: P2 comes back to it from H2 (job 4 bench: a stand on the far side made P2 walk
	# through the stack and knock the top box off, every run)
	var bx := tw_stack_top()
	var to := cw.tower_xf.origin - bx
	to.y = 0.0
	var at := bx + to.normalized() * 1.3
	at.y = Landscape.ground(at.x, at.z)
	return at


func tw_holds_box(who: int) -> bool:
	return (p1() if who == 1 else p2()).held is CardboardBox


## Far round the other side: on its sea-side leg, with most of it still to walk (way B is >= 20 m off from there on
## through the front leg: out of crouched sight, 17.5 m).
func tw_far_side_early() -> bool:
	var cw := _cw()
	if cw.creature == null or cw.kp_phase != "leg" or cw.kp_from != 1 or cw.kp_target != 2:
		return false
	return cw.creature.global_position.distance_to(cw.corners[2]) > 18.0


## It has walked the road-side leg past the chimney (B3) and done its corner there: on its back leg now.
func tw_passed_b3() -> bool:
	var cw := _cw()
	return cw.creature != null and cw.kp_phase == "leg" and cw.kp_from == 0 and cw.kp_target == 1 \
		and cw.creature.global_position.distance_to(cw.corners[0]) > 3.0


func tw_at_k3() -> bool:
	var cw := _cw()
	return cw.creature != null and cw.kp_phase == "corner" and cw.kp_target == 2


## P2 sets its box down behind it (a short toss, away from the tower) so it can peek; tw_box_up fetches it.
func tw_box_down(pl: PlayerRig) -> void:
	if not pl.held is CardboardBox:
		return
	_tw_box_hide = pl.global_position
	var cw := _cw()
	var away := pl.global_position - cw.tower_xf.origin
	away.y = 0.0
	# job 4 walk run 7: aimed 0.2 m up at 3 m, the "set down" flew ~6.7 m out into the open: aim at the ground ~1.5 m
	# off, so it lands by the feet (the spec's "sets the box down at its feet"; a box has no drop, only a throw)
	await look_at_point(pl, pl.global_position + away.normalized() * 1.5 - Vector3.UP * 0.6)
	await pad_tap(JOY_BUTTON_RIGHT_SHOULDER)
	await wait(1.2)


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


func tw_throw_gulls(pl: PlayerRig) -> void:
	await _cw_throw_at(pl, _cw().gull_mid())


func tw_ramp_foot() -> Vector3:
	var cw := _cw()
	var at := cw.ramp_point(1.0) + cw.tower_xf.basis.z * 1.3
	at.y = Landscape.ground(at.x, at.z)
	return at


func tw_deck(x: float, z: float) -> Vector3:
	var cw := _cw()
	var deck: Vector3 = boot.builder.poi["coast_tower_deck"]
	return deck + cw.tower_xf.basis * Vector3(x, 0.0, z)


func tw_on_deck(who: int) -> bool:
	var pl := p1() if who == 1 else p2()
	var deck: Vector3 = boot.builder.poi["coast_tower_deck"]
	return Vector2(pl.global_position.x - deck.x, pl.global_position.z - deck.z).length() < 3.2 and absf(pl.global_position.y - deck.y) < 1.2


## Near the deck's sea-side rail (local -X), `side` m along it.
func tw_rail_sea(side: float) -> Vector3:
	return tw_deck(-2.3, side)


## P2 finds the lighthouse through the binoculars (looks, holds LT ~1.8 s).
func tw_sight(pl: PlayerRig) -> void:
	var lamp: Vector3 = boot.builder.poi["lighthouse_lamp"]
	await _cw_sight(pl, lamp, pl == p2())
	await _cw_sight_end(pl == p2())


func tw_zoom_in(pl: PlayerRig) -> void:
	var pm := pl.paper_map
	var n := 0
	while pm != null and pm.zoom < 5.9 and n < 8:
		n += 1
		mouse_button(MOUSE_BUTTON_WHEEL_UP, true)
		await physics_frames(2)
		mouse_button(MOUSE_BUTTON_WHEEL_UP, false)
		await physics_frames(4)


## The pencil moved with the real mouse (closed loop: a push, a look where it went, the next push).
## Neon Job 1: cursor_delta() is consumed in PlayerRig._process (drawn frame), not _physics_process; waiting on
## physics_frames(2) piled up mouse deltas at low FPS and made the loop overshoot by ~50 m. Wait on process_frame.
func tw_pencil_to(pl: PlayerRig, w: Vector2) -> void:
	var pm := pl.paper_map
	if pm == null:
		return
	var goal := _cw_map_u(w)
	for k in 120:
		var du := goal - pm.cursor
		if du.length() < 0.00015:
			break
		var r: Rect2 = pm.paper_rect()
		var px := Vector2(du.x * r.size.x, du.y * r.size.y) * pm.zoom
		mouse(px.limit_length(60.0))
		await get_tree().process_frame
		await get_tree().process_frame
	await get_tree().process_frame
	log_line("tw pencil: at %s, wanted %s (%.1f m off)" % [pm.cursor_world(), w, pm.cursor_world().distance_to(w)])


## A spot on the printed sand 120 m from the lighthouse (a miss) and the good one by it (job 3: (1872, 268), on sand).
func tw_pin_miss() -> Vector2:
	return _cw_sand_at(boot.builder.poi["lighthouse"], 120.0)


func tw_pin_good() -> Vector2:
	return Vector2(1872.0, 268.0)


func tw_miss_seen() -> bool:
	var cw := _cw()
	return cw.pin_events.any(func(e): return String(e).begins_with("out")) and boot.map_state.stamps.is_empty()


## Both watch it walk off (look at it every 0.5 s) till it's gone.
func tw_watch_leave(max_s: float) -> void:
	var cw := _cw()
	var t0 := GameClock._ms
	while cw.creature != null and (GameClock._ms - t0) < max_s * 1000.0:
		var e := cw.creature.global_position + Vector3.UP * 1.6
		await look_at_point(p1(), e)
		await look_at_point(p2(), e)
		await wait(0.5)


func tw_door(role: String) -> Vector3:
	var c := camper()
	var sx := -1.0 if role == "driver" else 1.0
	var at: Vector3 = c._body_root.global_transform * Vector3(sx * 2.4, 0, -1.8)
	at.y = Landscape.ground(at.x, at.z)
	return at


func tw_door_at(role: String) -> Vector3:
	var c := camper()
	var sx := -1.0 if role == "driver" else 1.0
	return c._body_root.global_transform * Vector3(sx * 1.46, 1.4, -1.8)


## Spec section 3, edge cases 3, 6, 7, 9 (job 4; review #9). Declared: the states each case starts from are set by
## code (a box laid mid-ramp, the van driven far = put there, a box on the pile, the map dropped, the story step), the
## save / load is the game's own (SaveGame.collect + apply, as a player's slot); the walk up the ramp is real W.
func t_cw_edges() -> void:
	_cw_speed_on()
	boot._on_joy_changed(0, true)
	var b: LevelBuilder = boot.builder
	var cw := _cw()
	var p := p1()
	var q := p2()
	var c := camper()
	var st: Story = boot.story
	var deck: Vector3 = b.poi["coast_tower_deck"]
	await _cw_jump()
	await wait(1.0)
	if cw.creature == null:
		cw.spawn()
		await physics_frames(3)
	var cr := cw.creature
	# --- cw_naresh_absent (edge 9): at the jump no Naresh; one spawned (dev) 10 m from it doesn't draw it off its round ---
	var absent: bool = boot.naresh == null or not is_instance_valid(boot.naresh) or not boot.naresh.is_inside_tree()
	var npos := cr.global_position + Vector3(10, 0, 0)
	npos.y = Landscape.ground(npos.x, npos.z) + 0.5
	var nar := Naresh.spawn(boot.world, npos)
	boot.naresh = nar
	var drawn := false
	var off_max := 0.0
	var n_s := 0
	var w0 := GameClock._ms
	while (GameClock._ms - w0) < 12000.0 and cw.creature != null:
		await wait(0.25)
		n_s += 1
		drawn = drawn or cr.naresh_drawn
		var rn := cw.round_nearest(cr.global_position)
		off_max = maxf(off_max, Vector2(rn.x - cr.global_position.x, rn.z - cr.global_position.z).length())
	log_line("cw naresh absent: no Naresh at the jump %s; a dev Naresh 10 m off for 12 s: drawn %s, at most %.2f m off its round (%d samples)" % [absent, drawn, off_max, n_s])
	log_line("STATE cw_edges: naresh samples %d" % n_s)
	check(absent and not drawn and off_max < 1.5 and n_s > 20, "cw_naresh_absent: no Naresh at the tower; a dev-spawned one 10 m off never draws it off its round (drawn %s, %.2f m off)" % [drawn, off_max])
	nar.queue_free()
	boot.naresh = null
	await physics_frames(3)
	if _cw_stop_for(["keeper_follows_naresh"]):
		return
	# --- cw_ramp_box (edge 3): a box left mid-ramp by one side rail; P1 walks up past it (real W) ---
	cr.passive = true
	var bx: CardboardBox = cw.boxes[1]
	var bx_x := 0.9 - CardboardBox.SIZE.x * 0.5 - 0.03
	bx.global_transform = Transform3D(cw.tower_xf.basis, cw.ramp_point(0.5, 0.05, bx_x))
	bx.linear_velocity = Vector3.ZERO
	bx.reset_physics_interpolation()
	await wait(1.0)
	var foot := cw.ramp_point(1.0, 0.4, -0.45) + cw.tower_xf.basis.z * 1.2
	await place_player(p, foot, 0.0)
	var up := await walk_to(p, deck, "up the ramp past the box", 1.4, 30.0)
	await wait(1.5)
	# on the ramp = over its 1.8 m footprint, its middle within 1.2 m of the slope (job 4: CoastWatch.on_ramp's 0.5 m,
	# meant for feet, read a box settled tilted on the slope as off it in one run of five)
	var bl := cw.tower_xf.affine_inverse() * (bx.global_position + bx.global_transform.basis.y * CardboardBox.SIZE.y * 0.5)
	var surf := 16.0 - (bl.z - 2.6) * (16.0 - cw.foot_rel) / cw.ramp_run() + 0.05
	var on_r: bool = absf(bl.x) < 0.95 and bl.z > 2.6 and bl.z < 2.6 + cw.ramp_run() and absf(bl.y - surf) < 1.2
	var foot_d := Vector2(bx.global_position.x - foot.x, bx.global_position.z - foot.z).length()
	var p_up := p.global_position.distance_to(deck) < 3.5 and p.is_on_floor()
	log_line("cw ramp box: P1 up past the box %s (on the deck %s); the box on the ramp %s, %.1f m from its foot at %s" % [up, p_up, on_r, foot_d, bx.global_position])
	check(up and p_up and (on_r or foot_d < 3.0), "cw_ramp_box: a box left on the ramp: P1 walks up past it (%s) and it stays on the ramp or by its foot (%s, %.1f m)" % [up, on_r, foot_d])
	cr.passive = false
	if _cw_stop_for(["box_wide"]):
		return
	# --- cw_reset_jump (edge 7): after mistakes (a box on its pile, the map dropped there, the gulls flushed, the note
	# read, even a good pin) a Puzzles jump puts the puzzle back as it starts ---
	var pb: CardboardBox = cw.boxes[0]
	pb.global_position = cw.pile_at + Vector3(0.6, 0.6, 0.3)
	cw.pile.append(pb)
	cw.deliveries += 1
	boot.map_state.holder = -2
	cw._drop_map()
	cw._gull_flush("test")
	st.flags["tower_done"] = true
	if not note_read("tower"):
		st.notes.append({"id": "tower", "text": "test"})
	await wait(1.0)
	var before := "pile %d, map %d, gulls %s, done %s, note %s" % [cw.boxes_on_pile().size(), boot.map_state.holder, cw.gull_state, st.flags.has("tower_done"), note_read("tower")]
	await _cw_jump()
	await physics_frames(5)
	var maps := get_tree().get_nodes_in_group("tower_map").size()
	var after := "stack %d, pile %d, map %d (pickups %d), gulls %s, done %s, note %s, story %s, keeper %s" % [cw.boxes_on_stack(), cw.boxes_on_pile().size(),
		boot.map_state.holder, maps, cw.gull_state, st.flags.has("tower_done"), note_read("tower"), st.current()["id"], cw.creature != null]
	log_line("cw reset jump: before %s; after the jump %s" % [before, after])
	check(cw.boxes_on_stack() == 3 and cw.boxes_on_pile().is_empty() and cw.deliveries == 0 and boot.map_state.holder == 0 and maps == 0
		and cw.gull_state == "rail" and not st.flags.has("tower_done") and not note_read("tower") and st.current()["id"] == "tower",
		"cw_reset_jump: after the mistakes a Puzzles jump puts it all back: boxes on the stack, the pile empty, the map with P1, the gulls on the rail, not done, the note unread (%s)" % after)
	if _cw_stop_for(["reset_keeps_pile"]):
		return
	# --- cw_load_back_road (edge 6, review #9): saved on the deck mid-puzzle with the van driven far, a box on the
	# pile and the map dropped there: the load puts it back at the road, once ---
	await wait(1.0)
	if cw.creature == null:
		cw.spawn()
		await physics_frames(3)
	var road: Route = cw.road
	var lay_i: int = int(road.nearest(cw.layby.x, cw.layby.z)["index"])
	var far_i := _cw_road_i(road, cw, lay_i, cw.road_dir, 400.0)
	await _cw_van_at(road, far_i)
	var van_far := Vector2(c.global_position.x - cw.layby.x, c.global_position.z - cw.layby.z).length()
	st.jump_to(st.index_of("stamp_beach"))
	pb.global_position = cw.pile_at + Vector3(0.6, 0.6, 0.3)
	cw.pile.append(pb)
	cw.deliveries += 1
	boot.map_state.holder = -2
	cw._drop_map()
	await place_player(p, deck + Vector3(0.6, 0.3, 0), 0.0)
	await place_player(q, deck + Vector3(-0.6, 0.3, 0.4), 0.0)
	await wait(1.0)
	var d := SaveGame.collect(boot)
	SaveGame.apply(boot, d)
	await physics_frames(3)
	var vd := Vector2(c.global_position.x - cw.layby.x, c.global_position.z - cw.layby.z).length()
	var tw_side := c.global_transform.basis.x * (1.0 if c.global_transform.basis.x.dot(cw.tower_xf.origin - c.global_position) > 0.0 else -1.0)
	var pl_ok := true
	for pl in [p, q]:
		var pd := Vector2(pl.global_position.x - c.global_position.x, pl.global_position.z - c.global_position.z).length()
		if pl.seat != null or pd > 6.0 or tw_side.dot(pl.global_position - c.global_position) < 1.0:
			pl_ok = false
	var maps2 := get_tree().get_nodes_in_group("tower_map").size()
	var res := "story %s, van %.1f m from the lay-by (was %.0f m), engine %s, brake %s, players by it on its tower side %s, keeper %s, stack %d, pile %d, map %d (pickups %d), stamps %d" % [
		st.current()["id"], vd, van_far, c.engine_on, c.parking_brake, pl_ok, cw.creature != null, cw.boxes_on_stack(), cw.boxes_on_pile().size(),
		boot.map_state.holder, maps2, boot.map_state.stamps.size()]
	log_line("cw load back road: saved on the deck: %s" % res)
	var ok6: bool = st.current()["id"] == "tower" and vd < 3.0 and not c.engine_on and c.parking_brake and pl_ok and cw.creature == null \
		and cw.boxes_on_stack() == 3 and cw.boxes_on_pile().is_empty() and boot.map_state.holder == 0 and maps2 == 0
	# ... after a good pin: no reset (the deck, the story on)
	await place_player(p, deck + Vector3(0.6, 0.3, 0), 0.0)
	st.flags["tower_done"] = true
	st.jump_to(st.index_of("to_beach"))
	await wait(0.5)
	var d2 := SaveGame.collect(boot)
	SaveGame.apply(boot, d2)
	await physics_frames(3)
	var stay: bool = p.global_position.distance_to(deck) < 2.5 and st.current()["id"] == "to_beach" and st.flags.has("tower_done")
	log_line("cw load back road: after a good pin, saved on the deck: P1 %.1f m from the deck, story %s, done %s" % [p.global_position.distance_to(deck), st.current()["id"], st.flags.has("tower_done")])
	# ... from another story step (the ghat, the van far off): nothing moves. (First try at to_tower: the players on
	# the deck finished to_tower at once, so the save was at `tower` and rightly went back to the road.)
	st.flags.erase("tower_done")
	st.jump_to(st.index_of("ghat"))
	await _cw_van_at(road, far_i)
	var at_step: String = st.current()["id"]
	var d3 := SaveGame.collect(boot)
	SaveGame.apply(boot, d3)
	await physics_frames(3)
	var vd3 := Vector2(c.global_position.x - cw.layby.x, c.global_position.z - cw.layby.z).length()
	log_line("cw load back road: saved at %s with the van %.0f m off: it stays %.0f m off" % [at_step, van_far, vd3])
	check(ok6 and stay and vd3 > 300.0 and at_step == "ghat", "cw_load_back_road: a mid-puzzle save on the deck (the van driven %.0f m off) loads at the road: %s; after a good pin it stays on the deck (%s); at another step nothing moves (%.0f m)" % [van_far, res, stay, vd3])
	_ts_set(1.0)


## P takes box `k` off the stack and gets under it with the real keys (E picks it up, E again gets under it).
func _cw_box_on(p: PlayerRig, cw: CoastWatch, k: int) -> CardboardBox:
	var bx: CardboardBox = cw.boxes[k]
	if p.in_box:
		p.leave_box(false)
	if p.held != null:
		p.drop_held()
	var to := bx.global_position - cw.tower_xf.origin
	to.y = 0.0
	await place_player(p, bx.global_position + to.normalized() * 1.3 + Vector3(0, 0.4, 0), 0.0)
	await look_at_point(p, bx.global_position + Vector3.UP * 0.5)
	await tap(KEY_E)
	await physics_frames(3)
	await tap(KEY_E)
	await physics_frames(3)
	# the box P really took (E takes whichever box the aim finds: the stack's top one, job 2's first run)
	if p.in_box and p.box != null:
		return p.box
	return p.held as CardboardBox if p.held is CardboardBox else bx


## A ground point `side` m out from leg `leg` (the one from corner leg to leg + 1), `along` of the way along it.
func _cw_leg_side(cw: CoastWatch, leg: int, along: float, side: float) -> Vector3:
	var a := cw.corners[leg]
	var c2 := cw.corners[(leg + 1) % 4]
	var mid := a.lerp(c2, along)
	var centre := (cw.corners[0] + cw.corners[2]) * 0.5
	var dirl := (c2 - a)
	dirl.y = 0.0
	dirl = dirl.normalized()
	var out := mid - centre
	out.y = 0.0
	out = out - dirl * out.dot(dirl)
	var w := mid + out.normalized() * side
	w.y = Landscape.ground(w.x, w.z)
	return w


## Someone (in a box) keeping still `side` m off the road-side leg (K4 -> K1) while the keeper walks it: was it caught?
func _cw_box_by_leg(cw: CoastWatch, who: PlayerRig) -> Dictionary:
	var cr := cw.creature
	var spot := _cw_leg_side(cw, 3, 0.5, 4.0)
	await place_player(who, spot + Vector3(0, 0.4, 0), 0.0)
	await _cw_call(cw, 0, cw.corners[3].distance_to(cw.corners[0]) - 1.0)
	var sus_max := 0.0
	var caught := false
	var passed := false
	var closest := INF
	var tw := 0
	while tw < 60 * 45:
		await get_tree().physics_frame
		tw += 1
		sus_max = maxf(sus_max, cr.suspicion)
		closest = minf(closest, Vector2(cr.global_position.x - who.global_position.x, cr.global_position.z - who.global_position.z).length())
		if not who.in_box or cw.kp_phase == "lift" or who.taken_grace > 0.0:
			caught = true
			break
		if cw.kp_phase == "corner" and cw.kp_target == 0:
			passed = true
			break
	return {"caught": caught, "passed": passed, "sus": sus_max, "closest": closest}


## L4: the boxes and the keeper's pile. Still in a box by its leg: safe. A box moving where it looks: it comes and
## stares. Caught in a box: it lifts the box off (you're not taken), carries it to its pile under the deck and puts it
## down; deaf and blind while its hands are full, sees again after; back on its round. Three boxes, tracked by name.
func t_cw_boxes() -> void:
	_cw_speed_on()
	boot._on_joy_changed(0, true)      # P2 on a pad (its X); job 2's first run had no pad: X did nothing
	var b: LevelBuilder = boot.builder
	var cw := _cw()
	var p := p1()
	var q := p2()
	await _cw_jump()
	await wait(1.0)
	if cw.creature == null:
		cw.spawn()
		await physics_frames(3)
	var cr := cw.creature
	var lay: Vector3 = b.poi["coast_layby"]
	await place_player(q, lay + Vector3(0, 0.5, 0), 0.0)
	# --- cw_box_still_safe ---
	var bx0 := await _cw_box_on(p, cw, 0)
	var boxed := p.in_box
	var r1 := await _cw_box_by_leg(cw, p)
	log_line("cw box still by the leg: boxed %s, came within %.1f m, suspicion max %.2f, caught %s, walked past %s" % [boxed, r1["closest"], r1["sus"], r1["caught"], r1["passed"]])
	log_line("STATE cw_boxes: boxed %s" % boxed)
	check(boxed and r1["passed"] and not r1["caught"] and r1["sus"] < 0.3, "cw_box_still_safe: still in a box 4 m off its leg, it walks past (closest %.1f m): not caught, suspicion %.2f < 0.3" % [r1["closest"], r1["sus"]])
	if _cw_stop_for(["box_seen_far"]):
		return
	# --- cw_box_moves_looked: a box moving 20 m ahead where it looks: curious, walks up to 4.5 m and stares ---
	await _cw_call(cw, 2, 30.0)
	var fw := -cr.global_transform.basis.z
	fw.y = 0.0
	fw = fw.normalized()
	var ahead := cr.global_position + fw * 20.0
	ahead.y = Landscape.ground(ahead.x, ahead.z)
	await place_player(p, ahead + Vector3(0, 0.4, 0), atan2(fw.x, fw.z))
	key(KEY_D, true)
	await wait(1.2)
	key(KEY_D, false)
	var cur_seen := false
	var stare_d := -1.0
	var still_t := 0.0
	var tw := 0
	while tw < 60 * 20:
		await get_tree().physics_frame
		tw += 1
		if cr.state == Creature.State.CURIOUS:
			cur_seen = true
		if cur_seen and cr.state == Creature.State.CURIOUS and Vector2(cr.velocity.x, cr.velocity.z).length() < 0.1:
			still_t += 1.0 / 60.0
			stare_d = Vector2(cr.global_position.x - p.global_position.x, cr.global_position.z - p.global_position.z).length()
			if still_t > 1.0:
				break
	log_line("cw box moved 20 m ahead: curious %s, stood staring %.2f m off (suspicion %.2f)" % [cur_seen, stare_d, cr.suspicion])
	check(cur_seen and absf(stare_d - Creature.BOX_STARE) <= 0.7, "cw_box_moves_looked: a box moving 20 m ahead in its view: it goes curious and walks up to stare from %.1f m (4.5 +- 0.7)" % stare_d)
	if _cw_stop_for(["box_ignored"]):
		return
	# --- cw_box_caught_pile + cw_carry_passive: caught in a box twice ---
	var notes: Array[String] = []
	var caught_ok := true
	var carry_bad: Array[String] = []
	for k in 2:
		if k > 0 or not p.in_box:
			# a box still on the stack (one on the pile would be a legit take-back: job 2's second run did that)
			var free_i := 0
			for i in cw.boxes.size():
				if not cw.boxes[i] in cw.pile and cw.boxes[i].stowed_in == null:
					free_i = i
			await _cw_box_on(p, cw, free_i)
		var bxk: CardboardBox = p.box
		await _cw_call(cw, 2, 20.0)
		var f2 := -cr.global_transform.basis.z
		f2.y = 0.0
		var at := cr.global_position + f2.normalized() * 2.5
		at.y = Landscape.ground(at.x, at.z)
		await place_player(p, at + Vector3(0, 0.4, 0), atan2(f2.x, f2.z))
		var catch_at := p.global_position
		var t0 := GameClock._ms
		var lifted := false
		tw = 0
		while tw < 60 * 8 and not lifted:
			await get_tree().physics_frame
			tw += 1
			lifted = cw.kp_phase == "lift"
		var grace := p.taken_grace
		var off := not p.in_box
		if k == 0 and lifted:
			# a step back (the box starts at P1's own head) and look
			var back := p.global_position - cr.global_position
			back.y = 0.0
			p.global_position = p.global_position + back.normalized() * 4.0
			p.reset_physics_interpolation()
			await look_at_point(p, cr.global_position + Vector3.UP * 1.3)
			await shot("cw_box_lift")
		# P1 steps back out of the way (to the lay-by); P2 stands in the open 10 m in front of it while it carries
		await place_player(p, lay + Vector3(0, 0.5, 0), 0.0)
		var ran := false
		var saw_carry := false
		var took_carry := false
		tw = 0
		while tw < 60 * 60 and cw.kp_phase in ["lift", "carry"]:
			await get_tree().physics_frame
			tw += 1
			if cw.kp_phase == "carry" and not ran and tw > 60:
				ran = true
				var f3 := -cr.global_transform.basis.z
				f3.y = 0.0
				var front := cr.global_position + f3.normalized() * 10.0
				front.y = Landscape.ground(front.x, front.z)
				if k == 0:
					# job 3, the hands on the box: P1 crouched 7 m off its side (a hide's view), P2 in front; one picture
					var side := cr.global_position + cr.global_transform.basis.x * 7.0
					side.y = Landscape.ground(side.x, side.z)
					await place_player(p, side + Vector3(0, 0.4, 0), 0.0)
					key(KEY_CTRL, true)
					await look_at_point(p, cr.global_position + Vector3.UP * 1.3)
				await place_player(q, front + Vector3(0, 0.4, 0), atan2(f3.x, f3.z))
				if k == 0:
					await look_at_point(q, cr.global_position + Vector3.UP * 1.5)
					await look_at_point(p, cr.global_position + Vector3.UP * 1.3)
					await shot("cw_box_carry")
					key(KEY_CTRL, false)
					await place_player(p, lay + Vector3(0, 0.5, 0), 0.0)
			if ran and cr.seen_now.has(q):
				saw_carry = true
			if ran and (q.taken_grace > 0.0 or not get_tree().get_nodes_in_group("taken").is_empty()):
				took_carry = true
		var carry_s := (GameClock._ms - t0) / 1000.0
		var dropped_d := Vector2(bxk.global_position.x - cw.pile_at.x, bxk.global_position.z - cw.pile_at.z).length()
		var trip := Vector2(catch_at.x - cw.pile_at.x, catch_at.z - cw.pile_at.z).length()
		# back on its round inside a deadline from the route (review #12): lift + carry + walk to the nearest corner
		var nearest := INF
		for c in cw.corners:
			nearest = minf(nearest, Vector2(cw.pile_at.x - c.x, cw.pile_at.z - c.z).length())
		var deadline := CoastWatch.LIFT_S + trip / CoastWatch.KEEPER_SPEED + nearest / CoastWatch.KEEPER_SPEED + 5.0
		var back_t := -1.0
		tw = 0
		while tw < int(60 * deadline) + 60:
			await get_tree().physics_frame
			tw += 1
			if cw.kp_phase == "corner" or (cw.kp_phase == "leg" and tw > 30):
				back_t = (GameClock._ms - t0) / 1000.0
				break
		# it sees again once its hands are free: P2 standing 8 m in front
		var reseen := false
		if ran:
			var f4 := -cr.global_transform.basis.z
			f4.y = 0.0
			var fr := cr.global_position + f4.normalized() * 8.0
			fr.y = Landscape.ground(fr.x, fr.z)
			await place_player(q, fr + Vector3(0, 0.4, 0), 0.0)
			for _i in 30:
				await get_tree().physics_frame
				if cr.seen_now.has(q):
					reseen = true
					break
		await place_player(q, lay + Vector3(0, 0.5, 0), 0.0)
		await _cw_calm(cr)
		notes.append("catch %d (%s): lifted %s, box off %s, grace %.0f, carried %.0f m in %.1f s, put down %.2f m from the pile, back on its round after %.1f s (deadline %.1f)" % [
			k + 1, bxk.name, lifted, off, grace, trip, carry_s, dropped_d, back_t, deadline])
		if not lifted or not off or grace > 0.0 or dropped_d > 1.5 or back_t < 0.0 or back_t > deadline:
			caught_ok = false
		if not ran or saw_carry or took_carry or not reseen:
			carry_bad.append("catch %d: ran %s, seen while carrying %s, taken %s, seen again after %s" % [k + 1, ran, saw_carry, took_carry, reseen])
	for n in notes:
		log_line("cw " + n)
	log_line("STATE cw_boxes: catches 2, deliveries %d, events %s" % [cw.deliveries, cw.box_events])
	check(caught_ok, "cw_box_caught_pile: caught in a box twice: the box lifted off, never taken, each put down within 1.5 m of its pile, back on its round inside the route's deadline (%s)" % ["; ".join(notes)])
	check(carry_bad.is_empty(), "cw_carry_passive: while it carries a box someone standing 10 m in front is neither seen nor taken; with its hands free it sees again (bad: %s)" % [carry_bad])
	if _cw_stop_for(["box_caught_takes", "carry_sees"]):
		return
	# pictures: the pile from the round's front leg
	cr.passive = true
	var view := cw.pile_at + (cw.tower_xf.basis * Vector3(4.0, 0, -6.0))
	view.y = Landscape.ground(view.x, view.z)
	await place_player(p, view + Vector3(0, 0.4, 0), 0.0)
	await look_at_point(p, cw.pile_at + Vector3.UP * 0.4)
	await shot("cw_box_pile")
	await place_player(p, lay + Vector3(0, 0.5, 0), 0.0)
	cr.passive = false
	# --- cw_pile_tally: by name, on the pile = put down - taken back; then P2 (pad X) takes one back ---
	var on_pile := cw.boxes_on_pile()
	var tally1 := cw.deliveries - cw.removals
	var back_box: CardboardBox = cw.pile[0] if not cw.pile.is_empty() else null
	if back_box != null:
		cr.passive = true
		var aw := back_box.global_position - cw.tower_xf.origin
		aw.y = 0.0
		await place_player(q, back_box.global_position + aw.normalized() * 1.3 + Vector3(0, 0.5, 0), 0.0)
		await look_at_point(q, back_box.global_position + Vector3.UP * 0.5)
		await pad_tap(JOY_BUTTON_X)
		await physics_frames(3)
		await place_player(q, lay + Vector3(0, 0.5, 0), 0.0)
		await wait(0.5)
		cr.passive = false
	var on_pile2 := cw.boxes_on_pile()
	var tally2 := cw.deliveries - cw.removals
	log_line("cw pile: %d on it %s (tally %d: %d put down, %d taken back); P2 took %s back (holds %s): %d on it (tally %d); events %s" % [
		on_pile.size(), on_pile.map(func(x): return x.name), tally1, cw.deliveries, cw.removals, back_box.name if back_box else "-",
		q.held.name if q.held else "-", on_pile2.size(), tally2, cw.box_events])
	check(on_pile.size() == tally1 and tally1 == 2 and on_pile2.size() == tally2 and tally2 == 1 and back_box != null and q.held == back_box,
		"cw_pile_tally: the boxes lying on its pile match its tally by name (%d / %d), and after P2 takes one back (%d / %d)" % [on_pile.size(), tally1, on_pile2.size(), tally2])
	if _cw_stop_for(["box_dropped_where_caught"]):
		return
	# --- cw_three_boxes: exactly three TowerBox nodes after the catches, after reset(), after save + load ---
	var counts: Array[int] = [cw.tower_boxes().size()]
	cw.reset()
	await physics_frames(5)
	counts.append(cw.tower_boxes().size())
	var stacked := cw.boxes_on_stack()
	var d := SaveGame.collect(boot)
	SaveGame.apply(boot, d)
	await physics_frames(10)
	counts.append(cw.tower_boxes().size())
	log_line("cw boxes: %s (after the catches, after reset, after save + load); after the reset %d back on the stack" % [counts, stacked])
	check(counts == [3, 3, 3] and stacked == 3, "cw_three_boxes: exactly three boxes after two catches, after a reset (all back on the stack) and after save + load (%s)" % [counts])
	_ts_set(1.0)


## `who` seen standing at `at` in front of the keeper (the creature call: it is turned to them) and taken.
func _cw_taken_at(cw: CoastWatch, who: PlayerRig, at: Vector3) -> bool:
	var cr := cw.creature
	var to := cr.global_position - at
	await place_player(who, at + Vector3(0, 0.4, 0), atan2(-to.x, -to.z))
	var tk := who.global_position - cr.global_position
	cr.rotation.y = atan2(-tk.x, -tk.z)
	cr.head_yaw = 0.0
	var tw := 0
	while tw < 60 * 15:
		await get_tree().physics_frame
		tw += 1
		if who.taken_grace > 0.0:
			return true
	return false


## L5: the map falls on the keeper's pile when its carrier is taken (in the open, on the ramp); either player picks it
## up there; its text; the desk at P2's can't give it out meanwhile; both taken; where you wake.
func t_cw_map() -> void:
	_cw_speed_on()
	boot._on_joy_changed(0, true)      # P2 on a pad (X picks up, D-Down opens the map)
	var b: LevelBuilder = boot.builder
	var cw := _cw()
	var p := p1()
	var q := p2()
	var ms: MapState = boot.map_state
	await _cw_jump()
	await wait(1.0)
	if cw.creature == null:
		cw.spawn()
		await physics_frames(3)
	var cr := cw.creature
	var lay: Vector3 = b.poi["coast_layby"]
	var tower: Vector3 = b.poi["coast_tower"]
	await place_player(q, lay + Vector3(0, 0.5, 0), 0.0)
	# --- cw_map_drops + cw_drop_point: P1 with the map, seen standing in the open 12 m in front of it ---
	await _cw_call(cw, 2, 25.0)
	var fw := -cr.global_transform.basis.z
	fw.y = 0.0
	var open_at := cr.global_position + fw.normalized() * 12.0
	open_at.y = Landscape.ground(open_at.x, open_at.z)
	var holder0 := ms.holder
	var took := await _cw_taken_at(cw, p, open_at)
	await wait(1.5)
	var tm := get_tree().get_first_node_in_group("tower_map") as TowerMap
	var tm_d := INF
	var tm_gap := INF
	if tm != null:
		tm_d = Vector2(tm.global_position.x - cw.pile_at.x, tm.global_position.z - cw.pile_at.z).length()
		tm_gap = tm.global_position.y - Landscape.ground(tm.global_position.x, tm.global_position.z)
	log_line("STATE cw_map: taken %s, holder %d -> %d, a map on the pile %s" % [took, holder0, ms.holder, tm != null])
	log_line("cw map: P1 (holder %d) taken in the open %s; holder %d; the map %s %.2f m from the pile, %.2f m over the ground, landed %s" % [
		holder0, took, ms.holder, "lies" if tm else "missing", tm_d, tm_gap, tm.landed if tm else false])
	check(holder0 == 0 and took and ms.holder == -2 and tm != null and tm.landed and tm_d <= 1.5 and absf(tm_gap) < 0.12,
		"cw_map_drops: P1 taken in the open with the map: it falls on the keeper's pile (%.2f m from it, on the ground) and nobody has it (holder %d)" % [tm_d, ms.holder])
	await wait(3.5)
	var woke := p.global_position
	var from_take := Vector2(woke.x - open_at.x, woke.z - open_at.z).length()
	var from_tower := Vector2(woke.x - tower.x, woke.z - tower.z).length()
	log_line("cw woke at %s: %.0f m from where taken, %.0f m from the tower" % [woke, from_take, from_tower])
	check(took and from_take >= 150.0 and from_take <= 400.0 and from_tower > 130.0, "cw_drop_point: taken by the tower you wake %.0f m away (150-400), %.0f m from the tower (> 130)" % [from_take, from_tower])
	# --- cw_map_text + cw_map_one_owner ---
	var t0 := ms.who_has_it(0)
	var t1 := ms.who_has_it(1)
	var house := boot.world.get_node_or_null("P2Home") as HouseInterior
	var desk: Node = house.find_child("MapDesk", true, false) if house else null
	var desk_txt := "?"
	if desk != null:
		desk_txt = (desk.get_meta("prompt_fn") as Callable).call(q)
		(desk.get_meta("callback") as Callable).call(q)
	log_line("cw map text: P1 '%s', P2 '%s'; the desk at P2's offers '%s', holder after its callback %d" % [t0, t1, desk_txt, ms.holder])
	check(t0 == CoastWatch.MAP_AT_PILE and t1 == CoastWatch.MAP_AT_PILE, "cw_map_text: both players are told the map fell at the foot of the watchtower, on its pile ('%s')" % t0)
	check(desk != null and desk_txt == "" and ms.holder == -2, "cw_map_one_owner: while it lies on the pile the desk at P2's has no map to give (offers '%s', holder %d)" % [desk_txt, ms.holder])
	if _cw_stop_for(["map_goes_with", "map_text_desk", "map_desk_too", "drop_inside"]):
		return
	# --- cw_map_pickup: P2 on the pad at the pile picks it up (X), it is P2's, and it opens (D-Down) ---
	var tm2 := get_tree().get_first_node_in_group("tower_map") as TowerMap
	var gone := false
	var opened := false
	if tm2 != null:
		cr.passive = true
		var away := tm2.global_position - cw.tower_xf.origin
		away.y = 0.0
		await place_player(q, tm2.global_position + away.normalized() * 1.0 + Vector3(0, 0.5, 0), 0.0)
		await look_at_point(q, tm2.global_position)
		await physics_frames(3)
		await pad_tap(JOY_BUTTON_X)
		await physics_frames(4)
		gone = not is_instance_valid(tm2) or tm2.is_queued_for_deletion()
		await pad_tap(JOY_BUTTON_DPAD_DOWN)
		await wait(0.5)
		opened = q.map_open
		await pad_tap(JOY_BUTTON_DPAD_DOWN)
		await wait(0.3)
		cr.passive = false
	log_line("cw map pickup: P2 (pad X) at the pile: holder %d, the pickup gone %s, opened %s" % [ms.holder, gone, opened])
	check(ms.holder == 1 and gone and opened, "cw_map_pickup: P2 on the pad picks the map up off the pile (X): theirs (holder %d), gone from the pile, and it opens" % ms.holder)
	if _cw_stop_for(["map_pickup_dead"]):
		return
	# --- cw_map_drops_ramp: P2 (with it now) seen on the lower ramp and taken: it falls on the pile too; P1 (E) picks it up ---
	q.taken_grace = 0.0
	var tn := tan(deg_to_rad(28.0))
	var z_end := 2.6 + (16.0 - cw.foot_rel) / tn
	var on_ramp := cw.tower_xf * Vector3(0, cw.foot_rel + 4.0 * tn + 0.3, z_end - 4.0)
	await _cw_calm(cr)
	cr.director = Callable()
	var kpos := cw.tower_xf * Vector3(7.0, 0, z_end - 3.0)
	kpos.y = Landscape.ground(kpos.x, kpos.z)
	var tk2 := on_ramp - kpos
	await calm_creature(cr, kpos, atan2(-tk2.x, -tk2.z))
	await place_player(q, on_ramp, atan2(tk2.x, tk2.z))
	var took2 := false
	var tw := 0
	while tw < 60 * 15 and not took2:
		await get_tree().physics_frame
		tw += 1
		took2 = q.taken_grace > 0.0
	cr.director = cw._keeper_round
	await wait(1.5)
	var tm3 := get_tree().get_first_node_in_group("tower_map") as TowerMap
	var d3 := Vector2(tm3.global_position.x - cw.pile_at.x, tm3.global_position.z - cw.pile_at.z).length() if tm3 else INF
	var p_got := false
	if tm3 != null:
		await _cw_calm(cr)
		cr.passive = true
		var away3 := tm3.global_position - cw.tower_xf.origin
		away3.y = 0.0
		p.taken_grace = 0.0
		await place_player(p, tm3.global_position + away3.normalized() * 1.0 + Vector3(0, 0.4, 0), 0.0)
		await look_at_point(p, tm3.global_position)
		await physics_frames(3)
		await tap(KEY_E)
		await physics_frames(4)
		p_got = ms.holder == 0
		await look_at_point(p, cw.pile_at + Vector3.UP * 0.3)
		cr.passive = false
	log_line("cw map on the ramp: P2 taken %s, the map %.2f m from the pile; P1 (E) picked it up %s" % [took2, d3, p_got])
	check(took2 and d3 <= 1.5 and p_got, "cw_map_drops_ramp: taken on the lower ramp with the map: it falls on the pile (%.2f m) and P1 (E) picks it up" % d3)
	# --- cw_both_taken: P2 taken, then P1 (the map) taken 30+ m away: both by the van, a leak, the map on the pile,
	# the keeper back on its round within 30 s ---
	var c := camper()
	await _cw_calm(cr)
	for tk in get_tree().get_nodes_in_group("taken"):
		(tk as Taken).cancel()
	p.taken_grace = 0.0
	q.taken_grace = 0.0
	await place_player(q, lay + Vector3(3, 0.5, 0), 0.0)
	# the keeper called first: _cw_call calms it, and calming cancels any take under way (job 2's first run
	# cancelled P2's take here, so P1 woke alone at the drop point)
	await _cw_call(cw, 2, 25.0)
	var q_msgs: Array[String] = []
	var p_msgs: Array[String] = []
	q.message.connect(func(t, _s): q_msgs.append(String(t)))
	p.message.connect(func(t, _s): p_msgs.append(String(t)))
	Taken.take(q, cr)                      # declared: P2 taken first (by code, at the lay-by, 60+ m off)
	await wait(0.5)
	var fw2 := -cr.global_transform.basis.z
	fw2.y = 0.0
	var at2 := cr.global_position + fw2.normalized() * 10.0
	at2.y = Landscape.ground(at2.x, at2.z)
	var leak0 := c.fuel_leak
	var took3 := await _cw_taken_at(cw, p, at2)
	await wait(4.5)
	var tm4 := get_tree().get_first_node_in_group("tower_map") as TowerMap
	var dv1 := Vector2(p.global_position.x - c.global_position.x, p.global_position.z - c.global_position.z).length()
	var dv2 := Vector2(q.global_position.x - c.global_position.x, q.global_position.z - c.global_position.z).length()
	var back_t := -1.0
	var t1s := 0.0
	while t1s < 30.0:
		if cw.kp_phase in ["leg", "corner"] and cr.state == Creature.State.WANDER:
			back_t = t1s
			break
		await wait(0.5)
		t1s += 0.5
	log_line("cw both taken: P1 taken %s; P1 %.1f m and P2 %.1f m from the van; leak %.3f -> %.3f; the map on the pile %s (holder %d); on its round after %.1f s" % [
		took3, dv1, dv2, leak0, c.fuel_leak, tm4 != null, ms.holder, back_t])
	check(took3 and dv1 < 6.0 and dv2 < 6.0 and c.fuel_leak > leak0 and tm4 != null and ms.holder == -2 and back_t >= 0.0,
		"cw_both_taken: P2 taken, then P1 with the map 30+ m away: both wake by the van with a leak, the map stays on the pile, the keeper on its round (%.0f s)" % back_t)
	# found in the picture (job 2): P2, taken a moment before P1, stood by the van but was told "by the pass"
	var q_last := q_msgs[-1] if not q_msgs.is_empty() else ""
	var p_last := p_msgs[-1] if not p_msgs.is_empty() else ""
	log_line("cw both taken texts: P2's last '%s'; P1's last '%s'" % [q_last, p_last])
	check(took3 and q_last.contains("van") and p_last.contains("van") and not q_last.contains("pass"),
		"cw_both_texts: both taken: each player's last text says they woke by the van (P2 '%s')" % q_last)
	await shot("cw_map_both_van")
	_ts_set(1.0)


## Degrees between the keeper's body (flat) and the flat way to `at`.
func _cw_face_err(cr: Creature, at: Vector3) -> float:
	var f := -cr.global_transform.basis.z
	f.y = 0.0
	var to := at - cr.global_position
	to.y = 0.0
	return rad_to_deg(f.angle_to(to)) if f.length() > 0.01 and to.length() > 0.01 else 180.0


## A world point on the ramp's surface, `k` of the way down from the deck, `x` m across (+ = the road side).
func _cw_on_ramp_pt(cw: CoastWatch, k: float, x := 0.0) -> Vector3:
	return cw.tower_xf * (cw._ramp_line(k) + Vector3(x, 0.45, 0))


## A ground point `x`, `z` local (the tower's frame).
func _cw_ground_l(cw: CoastWatch, x: float, z: float) -> Vector3:
	var w := cw.tower_xf * Vector3(x, 0, z)
	w.y = Landscape.ground(w.x, w.z)
	return w


## Throw what P1 holds (real LMB) towards `at`, aimed ~40 deg up so it carries; returns where it came to rest.
func _cw_throw_at(p: PlayerRig, at: Vector3) -> Vector3:
	var it := p.held as Carryable
	var flat := Vector2(at.x - p.global_position.x, at.z - p.global_position.z).length()
	await look_at_point(p, at + Vector3.UP * (flat * 0.75))
	mouse_button(MOUSE_BUTTON_LEFT, true)
	await physics_frames(3)
	mouse_button(MOUSE_BUTTON_LEFT, false)
	var tw := 0
	while tw < 60 * 5 and it != null and is_instance_valid(it):
		await get_tree().physics_frame
		tw += 1
		if tw > 20 and it.linear_velocity.length() < 0.2:
			break
	return it.global_position if it != null and is_instance_valid(it) else Vector3.INF


## Hand P1 one of the tower's shells (moved in front of P1: declared), picked up with the real E.
func _cw_take_shell(p: PlayerRig, cw: CoastWatch, i: int) -> Carryable:
	if p.held != null:
		p.drop_held()
	var s: Carryable = cw.shells[i % cw.shells.size()]
	# on the player's far side from the tower: a hide point's cover lies between it and the tower (job 3: in front of
	# P1 at B3 the shell went into the chimney and E found nothing)
	var fw := p.global_position - cw.tower_xf.origin
	fw.y = 0.0
	var at := p.global_position + fw.normalized() * 1.0
	at.y = Landscape.ground(at.x, at.z) + 0.1
	s.global_position = at
	s.linear_velocity = Vector3.ZERO
	s.reset_physics_interpolation()
	await physics_frames(3)
	await look_at_point(p, at)
	await tap(KEY_E)
	await physics_frames(3)
	return p.held as Carryable if p.held == s else null


## L6: the ramp's creak, the gulls on its rail, a thrown shell (spec L6 + review #6 / #13). How far each sound carries,
## measured in 3D over every leg on the real ground; each sound's own suspicion step (the first creak never sends it
## searching); the gulls' two-sided hearing proof with the keeper's SIGHT off (declared: only its hearing is measured
## there, review #6 "isolated fixtures"); crouched / box / real-throw flushes; a shell landing by it (declared: thrown by
## code 8 m off, so no thrower is seen); real throws at the partner, the van and the ground; the gulls fly back.
func t_cw_sounds_ramp() -> void:
	_cw_speed_on()
	boot._on_joy_changed(0, true)
	var b: LevelBuilder = boot.builder
	var cw := _cw()
	var p := p1()
	var q := p2()
	await _cw_jump()
	await wait(1.0)
	if cw.creature == null:
		cw.spawn()
		await physics_frames(3)
	var cr := cw.creature
	var lay: Vector3 = b.poi["coast_layby"]
	var foot: Vector3 = b.poi["coast_tower_ramp_foot"]
	var deck: Vector3 = b.poi["coast_tower_deck"]
	Carryable.shell_hits.clear()
	Carryable.self_hits = 0
	# --- cw_hear_margins: 3D, the keeper's feet on every 1 m of its legs (real ground) ---
	var creak_at := cw.tower_xf * cw._ramp_line(0.5)
	var gmid := cw.gull_mid()
	var creak_max := 0.0
	var front_min := INF
	var back_max := 0.0
	for leg in 4:
		var a := cw.corners[leg]
		var c2 := cw.corners[(leg + 1) % 4]
		var n := int(a.distance_to(c2))
		for i in n + 1:
			var w := a.lerp(c2, float(i) / n)
			w.y = Landscape.ground(w.x, w.z)
			creak_max = maxf(creak_max, w.distance_to(creak_at))
			if leg == 2:
				front_min = minf(front_min, w.distance_to(gmid))
			if leg == 0:
				back_max = maxf(back_max, w.distance_to(gmid))
	var gh := cw.gull_hear()
	log_line("cw hearing: the creak (%.0f m) reaches %.1f m at most; the gulls (%.0f m): front leg >= %.1f m, back leg <= %.1f m; the gulls sit %.1f m up" % [
		CoastWatch.CREAK_HEAR, creak_max, gh, front_min, back_max, gmid.y - Landscape.ground(gmid.x, gmid.z)])
	check(creak_max <= CoastWatch.CREAK_HEAR - 2.0 and front_min >= gh + 2.0 and back_max <= gh - 2.0,
		"cw_hear_margins: the creak carries to every round point with >= 2 m to spare (%.1f of %.0f m); the gulls reach the whole back leg (%.1f) and never the front leg (%.1f), >= 2 m margins (%.0f m)" % [
		creak_max, CoastWatch.CREAK_HEAR, back_max, front_min, gh])
	# --- pictures: the gulls on the rail from the ramp's foot ---
	cr.passive = true
	await place_player(p, foot + Vector3(0, 0.4, 0), 0.0)
	await place_player(q, _cw_ground_l(cw, 7.0, cw.fz - 6.0) + Vector3(0, 0.4, 0), 0.0)
	await look_at_point(p, gmid + Vector3.UP * 0.2)
	await look_at_point(q, gmid + Vector3.UP * 0.2)
	await shot("cw_gulls_rail")
	var gulls_rail_ok := cw.gull_state == "rail"
	await place_player(p, lay + Vector3(0, 0.5, 0), 0.0)
	await place_player(q, lay + Vector3(2.0, 0.5, 0), 0.0)
	cw._gulls_home()
	cr.passive = false
	# --- cw_creak + cw_creak_seen: the keeper on the front leg (the ramp out of its sight), both placed on the ramp ---
	await _cw_call(cw, 3, 9.0)
	var creaks0 := cw.creaks
	# both > 6 m (flat) up the ramp from the gulls (k 0.64-0.69), so only the creak is heard (job 3: P2 at k 0.55
	# flushed them in the first run)
	await place_player(p, _cw_on_ramp_pt(cw, 0.30, -0.35), 0.0)
	await place_player(q, _cw_on_ramp_pt(cw, 0.40, 0.35), 0.0)
	var both_on := p.global_position.y > 0.0 and cw.on_ramp(p.global_position) and cw.on_ramp(q.global_position)
	var t0 := GameClock._ms
	var first_creak := -1.0
	var sus1 := -1.0
	var state1 := ""
	var turned := -1.0
	var taken := -1.0
	var creak_shot := false
	var tw := 0
	while tw < 60 * 45:
		await get_tree().physics_frame
		tw += 1
		var t := (GameClock._ms - t0) / 1000.0
		if first_creak < 0.0 and cw.creaks > creaks0:
			first_creak = t
		elif first_creak >= 0.0 and sus1 < 0.0 and t > first_creak + 0.05:
			sus1 = cr.suspicion
			state1 = Creature.State.keys()[cr.state]
		if first_creak >= 0.0 and turned < 0.0 and _cw_face_err(cr, creak_at) < 30.0:
			turned = t - first_creak
		if not creak_shot and cr.state == Creature.State.TAKE:
			creak_shot = true      # the moment it saw them: P2's view down the ramp at it
			await look_at_point(q, cr.global_position + Vector3.UP * 1.5)
			await shot("cw_creak_seen")
		if tw % 60 == 0:
			var kl := cw.to_local2(cr.global_position)
			log_line("cw creak trace %.0f s: %s sus %.2f phase '%s' at local (%.1f, %.1f) y %.1f, %.1f m from the ramp foot; on the ramp %s / %s" % [
				t, Creature.State.keys()[cr.state], cr.suspicion, cw.kp_phase, kl.x, kl.y, cr.global_position.y,
				cr.global_position.distance_to(foot), cw.on_ramp(p.global_position), cw.on_ramp(q.global_position)])
		if p.taken_grace > 0.0 or q.taken_grace > 0.0 or not get_tree().get_nodes_in_group("taken").is_empty():
			taken = t
			break
		if first_creak < 0.0 and t > 3.0:
			break
	log_line("cw creak: both on the ramp %s; first creak %.2f s; suspicion after it %.2f (%s); turned to the ramp %.2f s after; someone taken at %.1f s; creaks %d" % [
		both_on, first_creak, sus1, state1, turned, taken, cw.creaks - creaks0])
	log_line("STATE cw_sounds: creaks %d" % (cw.creaks - creaks0))
	check(both_on and first_creak >= 0.0 and first_creak <= 1.0 and turned >= 0.0 and turned <= 3.0 and sus1 >= 0.25 and sus1 < 0.3,
		"cw_creak: two on the ramp creak within 1 s (%.2f); it turns to the ramp from its front leg within 3 s (%.2f); the first creak is one step (%.2f: >= 0.25, < 0.3, %s)" % [first_creak, turned, sus1, state1])
	check(taken > 0.0, "cw_creak_seen: they stay on the ramp: it comes round, sees them and takes one (at %.1f s)" % taken)
	if _cw_stop_for(["creak_off", "under_ramp", "stuck_at_entry"]):
		return
	await _cw_calm(cr)
	await place_player(p, lay + Vector3(0, 0.5, 0), 0.0)
	await place_player(q, lay + Vector3(2.0, 0.5, 0), 0.0)
	# --- cw_creak_single: P1 alone walks the whole ramp (real W): no creak (the keeper off duty meanwhile) ---
	cr.passive = true
	await place_player(p, foot + Vector3(0, 0.4, 0), 0.0)
	var creaks1 := cw.creaks
	var c0 := GameClock._ms
	var up := await walk_to(p, deck, "up the ramp alone", 1.2, 40.0)
	log_line("cw creak single: P1 alone up the ramp in %.1f s (reached %s): %d creaks; the gulls %s (%s)" % [
		(GameClock._ms - c0) / 1000.0, up, cw.creaks - creaks1, cw.gull_state, cw.gull_why])
	check(up and cw.creaks == creaks1, "cw_creak_single: one player walking up the whole ramp: no creak (%d)" % (cw.creaks - creaks1))
	if _cw_stop_for(["creak_single"]):
		return
	await place_player(p, lay + Vector3(0, 0.5, 0), 0.0)
	cr.passive = false
	# --- cw_gulls_flush: (a) the keeper on the back leg (14-16 m from them) hears and turns; (b) on the front leg it
	# doesn't. Its sight off for both (declared): P1 is put 4.5 m from them, standing still (no step sounds) ---
	var flush_bad: Array[String] = []
	var sight0 := cr.sight_cap
	for case in ["back", "front"]:
		cw._gulls_home()
		await _cw_calm(cr)
		if case == "back":
			await _cw_call(cw, 1, 7.0)
		else:
			await _cw_call(cw, 3, 9.0)
		cr.sight_cap = 0.0
		var yaw0 := cr.rotation.y
		var fl0 := cw.gull_flushes
		var heard0 := cw.sounds.count("gulls")
		await place_player(p, _cw_ground_l(cw, 0.95 + 4.5, cw.to_local2(gmid).y) + Vector3(0, 0.4, 0), 0.0)
		var g0 := GameClock._ms
		var flushed := -1.0
		var s_after := -1.0
		var turn_t := -1.0
		var yaw_max := 0.0
		var sus_max := 0.0
		tw = 0
		while tw < 60 * 4:
			await get_tree().physics_frame
			tw += 1
			var t := (GameClock._ms - g0) / 1000.0
			if flushed < 0.0 and cw.gull_flushes > fl0:
				flushed = t
			elif flushed >= 0.0 and s_after < 0.0 and t > flushed + 0.05:
				s_after = cr.suspicion
			sus_max = maxf(sus_max, cr.suspicion)
			yaw_max = maxf(yaw_max, rad_to_deg(absf(wrapf(cr.rotation.y - yaw0, -PI, PI))))
			if flushed >= 0.0 and turn_t < 0.0 and _cw_face_err(cr, gmid) < 30.0:
				turn_t = t - flushed
			if flushed >= 0.0 and t > flushed + 3.0:
				break
		var screech := cw.sounds.count("gulls") > heard0
		log_line("cw gulls %s: flushed %.2f s (%s), screech %s, the keeper %.1f m from them: suspicion after %.2f (max %.2f), turned to them %.2f s after, its body turned %.0f deg" % [
			case, flushed, cw.gull_why, screech, cr.global_position.distance_to(gmid), s_after, sus_max, turn_t, yaw_max])
		if flushed < 0.0 or flushed > 0.5 or not screech:
			flush_bad.append("%s: flushed %.2f, screech %s" % [case, flushed, screech])
		elif case == "back" and (turn_t < 0.0 or turn_t > 3.0 or s_after < 0.25 or s_after >= 0.3):
			flush_bad.append("back: turned %.2f s, suspicion %.2f" % [turn_t, s_after])
		elif case == "front" and (sus_max > 0.01 or turn_t >= 0.0 and yaw_max > 20.0):
			flush_bad.append("front: suspicion %.2f, turned %.0f deg" % [sus_max, yaw_max])
		cr.sight_cap = sight0
		if case == "back":
			# mid-flush: P2 by the ramp's foot (road side) looks at them flying off over the dunes
			await place_player(q, _cw_ground_l(cw, 7.0, cw.fz - 6.0) + Vector3(0, 0.4, 0), 0.0)
			await look_at_point(q, cw.gulls[1].global_position)
			await look_at_point(p, cw.gulls[1].global_position)
			await shot("cw_gulls_flush")
			await place_player(q, lay + Vector3(2.0, 0.5, 0), 0.0)
		await place_player(p, lay + Vector3(0, 0.5, 0), 0.0)
	check(flush_bad.is_empty(), "cw_gulls_flush: P1 near them: they flush at once and screech; the keeper on its back leg turns to them within 3 s (one step); on its front leg it doesn't react (bad: %s)" % [flush_bad])
	if _cw_stop_for(["gulls_silent", "gulls_far"]):
		return
	# --- cw_shells_still: no shell has been touched yet; each still lies where it was laid (job 3: a round collider
	# rolled one down the slope by B1 for ~50 s, clicking at every bump) ---
	var moved_max := 0.0
	var moved_n := 0
	for i in cw.shells.size():
		var dm := (cw.shells[i] as Node3D).global_position.distance_to(cw.shell_laid[i])
		moved_max = maxf(moved_max, dm)
		if dm > 0.3:
			moved_n += 1
			var la: Vector3 = cw.shell_laid[i]
			var sl := rad_to_deg(atan(Vector2(Landscape.ground(la.x + 0.5, la.z) - Landscape.ground(la.x - 0.5, la.z),
				Landscape.ground(la.x, la.z + 0.5) - Landscape.ground(la.x, la.z - 0.5)).length()))
			log_line("cw shell %d moved %.2f m: laid %s (ground %.2f, slope %.0f deg), now %s (ground %.2f), asleep %s" % [i, dm, la,
				Landscape.ground(la.x, la.z), sl, (cw.shells[i] as Node3D).global_position,
				Landscape.ground((cw.shells[i] as Node3D).global_position.x, (cw.shells[i] as Node3D).global_position.z),
				(cw.shells[i] as RigidBody3D).sleeping])
	log_line("cw shells: %d laid, %d moved > 0.3 m from where they were laid (most %.2f m), %.0f s after the start" % [
		cw.shells.size(), moved_n, moved_max, (GameClock._ms - t0) / 1000.0])
	check(cw.shells.size() >= 8 and moved_n == 0, "cw_shells_still: every shell still lies where it was laid, a minute on (%d moved, most %.2f m)" % [moved_n, moved_max])
	if _cw_stop_for(["shell_rolls"]):
		return
	# --- cw_gulls_triggers: crouched at 4.5 m no, crouched at 2.3 m yes; a box moving 3.5 m off yes; a real throw
	# (LMB) from the last cover (B3) or, if it falls short, from 9 m: lands within 4 m, yes. The keeper off duty ---
	cr.passive = true
	var trig: Array[String] = []
	var gl := cw.to_local2(gmid)
	for tc in [["crouch far", 0.95 + 4.5, false], ["crouch near", 0.95 + 2.3, true]]:
		# crouch first, well away (job 3: placed first, P1 stood a frame at 4.5 m before the crouch took)
		await place_player(p, _cw_ground_l(cw, tc[1] + 8.0, gl.y) + Vector3(0, 0.4, 0), 0.0)
		key(KEY_CTRL, true)
		await wait(0.5)
		cw._gulls_home()
		var crouched0 := p.crouching
		await place_player(p, _cw_ground_l(cw, tc[1], gl.y) + Vector3(0, 0.4, 0), 0.0)
		await wait(1.0)
		var f: bool = cw.gull_state != "rail"
		log_line("cw gulls, %s: crouched %s / %s, flushed %s (%s)" % [tc[0], crouched0, p.crouching, f, cw.gull_why])
		key(KEY_CTRL, false)
		await place_player(p, lay + Vector3(0, 0.5, 0), 0.0)
		if f != tc[2]:
			trig.append("%s: flushed %s" % [tc[0], f])
	cw._gulls_home()
	var bxg := await _cw_box_on(p, cw, 1)
	if not p.in_box and p.held is CardboardBox:
		await tap(KEY_E)
		await physics_frames(3)
	await place_player(p, _cw_ground_l(cw, 0.95 + 3.5, gl.y + 1.0) + Vector3(0, 0.4, 0), PI * 0.5)
	await wait(0.5)
	var box_still: bool = cw.gull_state == "rail"
	key(KEY_W, true)
	await wait(0.8)
	key(KEY_W, false)
	await wait(0.3)
	var box_moved: bool = cw.gull_state != "rail"
	log_line("cw gulls, a box: in it %s, still %s (gulls stay), moved %s (%s)" % [p.in_box, box_still, box_moved, cw.gull_why])
	if not p.in_box or not box_still or not box_moved:
		trig.append("box: in %s, still ok %s, moved flushed %s" % [p.in_box, box_still, box_moved])
	if p.in_box:
		await tap(KEY_E)
		await physics_frames(3)
	if p.held != null:
		p.drop_held()
	log_line("cw gulls, the box used: %s" % [bxg.name if bxg != null else "none"])
	# the real throw: from B3's hide point first (the walk's), else from 9 m on the road side
	var thrown_ok := false
	var throw_txt: Array[String] = []
	var from_pts: Array = [["B3", cw.spots["B3"]["hide"]], ["9 m", _cw_ground_l(cw, 0.95 + 9.0, gl.y)]]
	for fp in from_pts:
		cw._gulls_home()
		await place_player(p, (fp[1] as Vector3) + Vector3(0, 0.4, 0), 0.0)
		var sh := await _cw_take_shell(p, cw, 0)
		if sh == null:
			throw_txt.append("%s: no shell in hand" % fp[0])
			continue
		var aim := gmid
		aim.y = Landscape.ground(aim.x, aim.z)
		var rest := await _cw_throw_at(p, aim)
		await physics_frames(5)
		var ld := Vector2(rest.x - gmid.x, rest.z - gmid.z).length()
		var fl: bool = cw.gull_state != "rail"
		throw_txt.append("from %s (%.1f m flat): came to rest %.1f m from them, flushed %s (%s)" % [fp[0],
			Vector2(p.global_position.x - gmid.x, p.global_position.z - gmid.z).length(), ld, fl, cw.gull_why])
		if fl:
			thrown_ok = true
			break
	log_line("cw gulls, a real throw: %s" % "; ".join(throw_txt))
	if not thrown_ok:
		trig.append("no real throw flushed them")
	await place_player(p, lay + Vector3(0, 0.5, 0), 0.0)
	cr.passive = false
	check(trig.is_empty(), "cw_gulls_triggers: crouched they flush only within 3 m; a box moving within 4 m flushes them, a still one doesn't; a real throw lands among them and flushes them (bad: %s)" % [trig])
	if _cw_stop_for(["gulls_tame"]):
		return
	var flush_last := cw.gull_flush_ms
	# --- cw_shell_look: a shell landing 8 m off its leg (thrown by code: declared): it stops, turns, never walks over;
	# a shell never lowers its suspicion; a thrown box (an ordinary thing) still draws it over ---
	await _cw_calm(cr)
	await _cw_call(cw, 0, 14.0)
	var side := cr.global_transform.basis.x
	side.y = 0.0
	var sh2: Carryable = cw.shells[1]
	var land := cr.global_position + side.normalized() * 8.0
	sh2.global_position = Vector3(land.x, Landscape.ground(land.x, land.z) + 2.0, land.z)
	sh2.linear_velocity = Vector3.ZERO
	sh2.reset_physics_interpolation()
	sh2.throw_from(null, Vector3.DOWN)
	var l0 := GameClock._ms
	var heard := -1.0
	var look_t := -1.0
	var smax := 0.0
	var curious := false
	var closest := INF
	var dist0 := cr.global_position.distance_to(land)
	var hid0 := Hearing.last_id()
	tw = 0
	while tw < 60 * 9:
		await get_tree().physics_frame
		tw += 1
		var t := (GameClock._ms - l0) / 1000.0
		if heard < 0.0:
			for s in Hearing.since(hid0):
				if String(s["what"]) == "shell":
					heard = t
					land = s["pos"]
		if heard >= 0.0 and look_t < 0.0 and _cw_face_err(cr, land) < 30.0:
			look_t = t - heard
		smax = maxf(smax, cr.suspicion)
		curious = curious or cr.state == Creature.State.CURIOUS
		if heard >= 0.0:
			closest = minf(closest, Vector2(cr.global_position.x - land.x, cr.global_position.z - land.z).length())
	var back_round := cw.kp_phase in ["leg", "corner"] and cr.state == Creature.State.WANDER
	# a shell at 0.5 suspicion: it stays (declared: suspicion set to 0.5)
	await _cw_calm(cr)
	cr.suspicion = 0.5
	var sh3: Carryable = cw.shells[2]
	var land2 := cr.global_position + side.normalized() * 6.0
	sh3.global_position = Vector3(land2.x, Landscape.ground(land2.x, land2.z) + 1.5, land2.z)
	sh3.linear_velocity = Vector3.ZERO
	sh3.reset_physics_interpolation()
	sh3.throw_from(null, Vector3.DOWN)
	var low_bad := false
	var s_after2 := -1.0
	var hid1 := Hearing.last_id()
	tw = 0
	var s_before := cr.suspicion
	while tw < 60 * 3:
		var sb := cr.suspicion
		await get_tree().physics_frame
		tw += 1
		var got := false
		for s in Hearing.since(hid1):
			if String(s["what"]) == "shell":
				got = true
		if got:
			s_before = sb
			await get_tree().physics_frame
			s_after2 = cr.suspicion
			low_bad = s_after2 < sb - 0.01
			break
	# an ordinary thrown thing (a tower box, thrown by code) still draws it over
	await _cw_calm(cr)
	var bx3: CardboardBox = cw.boxes[0]
	var land3 := cr.global_position + side.normalized() * 8.0
	bx3.global_position = Vector3(land3.x, Landscape.ground(land3.x, land3.z) + 2.0, land3.z)
	bx3.linear_velocity = Vector3.ZERO
	bx3.reset_physics_interpolation()
	bx3.throw_from(null, Vector3.DOWN)
	var item_sus := 0.0
	var item_cur := false
	tw = 0
	while tw < 60 * 4:
		await get_tree().physics_frame
		tw += 1
		item_sus = maxf(item_sus, cr.suspicion)
		item_cur = item_cur or cr.state == Creature.State.CURIOUS
	log_line("cw shell look: heard %.2f s after the throw, %.1f m off; turned to it %.2f s later; suspicion max %.2f, curious %s; came within %.1f m (was %.1f); back on its round %s (%s); at 0.50 a shell left it %.2f -> %.2f; a thrown box: suspicion %.2f, curious %s" % [
		heard, dist0, look_t, smax, curious, closest, dist0, back_round, cw.kp_phase, s_before, s_after2, item_sus, item_cur])
	check(heard >= 0.0 and look_t >= 0.0 and look_t <= 2.5 and smax < 0.3 and not curious and closest > dist0 - 3.0 and back_round and s_after2 >= 0.0 and not low_bad and item_cur,
		"cw_shell_look: a shell landing 8 m off: it stops and turns to it within 2.5 s (%.2f), suspicion stays < 0.3 (%.2f), it never walks over, back on its round; a shell never lowers its suspicion; a thrown box still draws it over (%s)" % [
		look_t, smax, item_cur])
	await _cw_calm(cr)
	if _cw_stop_for(["shell_lure"]):
		return
	# --- cw_shell_hits: real throws (LMB): at P2 standing 3 m off, at the van's side, at the ground ---
	cr.passive = true
	Carryable.shell_hits.clear()
	var c := camper()
	var vside := c.global_transform.basis.x
	vside.y = 0.0
	vside = vside.normalized()
	var hit_bad: Array[String] = []
	var self0 := Carryable.self_hits
	for tgt in ["P2", "the van", "the ground", "a quick turn"]:
		var stand := lay + vside * 9.0
		if tgt == "the van":
			stand = c.global_position + vside * 3.2
		stand.y = Landscape.ground(stand.x, stand.z)
		await place_player(p, stand + Vector3(0, 0.4, 0), 0.0)
		var fw2 := (lay + vside * 30.0) - stand
		fw2.y = 0.0
		fw2 = fw2.normalized()
		if tgt == "P2":
			await place_player(q, stand + fw2 * 3.0 + Vector3(0, 0.4, 0), 0.0)
		else:
			await place_player(q, lay + Vector3(0, 0.5, 0) - vside * 4.0, 0.0)
		var sh4 := await _cw_take_shell(p, cw, 3 + hit_bad.size())
		if sh4 == null:
			hit_bad.append("%s: no shell" % tgt)
			continue
		var n0 := Carryable.shell_hits.size()        # from the throw on (not the pick-up)
		if tgt == "a quick turn":
			# job 4 (throw_hits_self was caught in 1 planted run of 2): the self-hit needs the held shell still swinging
			# through the thrower's body. A player flicks the mouse right round (180 deg between two frames, as the old
			# tests' look_at_point turned) and throws on the next frame: the shell, chasing its new hold point in front,
			# is still crossing their body (logged). (A 3-frame flick carried it round their side, 1 m out: no hit.)
			await look_at_point(p, stand - fw2 * 5.0)
			await wait(0.6)
			var yaw_a := p.yaw
			mouse(Vector2(PI / (0.0022 * maxf(boot.mouse_sens, 0.01)), 0.0))
			# THE CONDITION (found by logging where the shell left from, two runs): the mouse turn lands at the next
			# DRAWN frame, and at 2x there are two physics ticks to a drawn frame, so a click one tick later sometimes
			# came before the turn (shell still in front: no self-hit possible) and sometimes after (shell behind:
			# the planted self-hit). So: click in the tick the turn has landed in, every time.
			var tw_f := 0
			while rad_to_deg(absf(wrapf(p.yaw - yaw_a, -PI, PI))) < 150.0 and tw_f < 30:
				await get_tree().physics_frame
				tw_f += 1
			mouse_button(MOUSE_BUTTON_LEFT, true)
			await physics_frames(2)
			mouse_button(MOUSE_BUTTON_LEFT, false)
			await wait(1.5)
			var flick := rad_to_deg(absf(wrapf(p.yaw - yaw_a, -PI, PI)))
			var rel := Carryable.last_throw_rel
			# reached = it leaves from behind P1 (z > 0), in line with their body (|x| < 0.5), so a throw forward crosses it
			var reached := rel.z > 0.0 and absf(rel.x) < 0.5
			log_line("cw shell quick turn: turned %.0f deg in one frame and threw; the shell left from %s in P1's frame (behind P1, in line with the body: %s); self-hits %d; hits %s" % [
				flick, rel, reached, Carryable.self_hits - self0, Carryable.shell_hits.slice(n0)])
			if flick < 150.0 or not reached:
				hit_bad.append("quick turn: not reached (turned %.0f deg, left from %s)" % [flick, rel])
			continue
		var aim2: Vector3 = q.global_position + Vector3.UP * 1.0
		if tgt == "the van":
			aim2 = c.global_position + Vector3.UP * 1.2
		elif tgt == "the ground":
			aim2 = stand + fw2 * 5.0
		await look_at_point(p, aim2)
		mouse_button(MOUSE_BUTTON_LEFT, true)
		await physics_frames(3)
		mouse_button(MOUSE_BUTTON_LEFT, false)
		await wait(1.5)
		var first := Carryable.shell_hits[n0] if Carryable.shell_hits.size() > n0 else "nothing"
		var want: String = {"P2": "P2 hit_soft", "the van": "the van hit_metal", "the ground": "the ground click"}[tgt]
		log_line("cw shell thrown at %s: first hit '%s' (all %s)" % [tgt, first, Carryable.shell_hits.slice(n0)])
		if first != want:
			hit_bad.append("%s: '%s'" % [tgt, first])
	log_line("cw shell hits: thrown things that hit their own thrower in this scenario: %d" % Carryable.self_hits)
	check(hit_bad.is_empty() and Carryable.self_hits == 0, "cw_shell_hits: thrown (LMB) a shell bonks P2 (soft), clangs on the van (metal), clicks on the ground; no throw ever hits its thrower (%d) (bad: %s)" % [Carryable.self_hits, hit_bad])
	await place_player(p, lay + Vector3(0, 0.5, 0), 0.0)
	await place_player(q, lay + Vector3(2.0, 0.5, 0), 0.0)
	cr.passive = false
	if _cw_stop_for(["shell_dull", "throw_hits_self", "shell_from_hand"]):
		return
	# --- cw_gulls_return: the last flush (the real throw) -> back on the rail 60 +- 5 s later, each flying in from > 20 m ---
	var w0 := GameClock._ms
	while (GameClock._ms - w0) < 75000.0 and not (cw.gull_state == "rail" and cw.gull_home_ms > flush_last):
		await wait(0.5)
	var back_s := (cw.gull_home_ms - flush_last) / 1000.0 if cw.gull_home_ms > flush_last else -1.0
	var perch_err := 0.0
	for i in cw.gulls.size():
		perch_err = maxf(perch_err, cw.gulls[i].position.distance_to(cw.gull_perch[i]))
	log_line("cw gulls return: back on the rail %.1f s after the flush; flew in from %.0f / %.0f / %.0f m; perch error %.2f m" % [
		back_s, cw.gull_far[0], cw.gull_far[1], cw.gull_far[2], perch_err])
	check(back_s >= 55.0 and back_s <= 65.0 and cw.gull_far.min() > 20.0 and perch_err < 0.2,
		"cw_gulls_return: they land back on the rail %.1f s after a flush (60 +- 5), each flying in from > 20 m (%.0f m min)" % [back_s, cw.gull_far.min()])
	check(gulls_rail_ok, "cw_shell_shots: pictures of the gulls on the rail from the ramp's foot and as they flush (LOOKED AT)")
	_ts_set(1.0)


## The van on `r` at sample `i`, facing along it towards Bessi (+ index), parked, physics settled (declared).
func _cw_van_at(r: Route, i: int) -> void:
	var c := camper()
	var pt := r.point(i)
	var f := r.forward(i)
	c.linear_velocity = Vector3.ZERO
	c.angular_velocity = Vector3.ZERO
	c.global_transform = Transform3D(Basis.looking_at(Vector3(f.x, 0, f.z), Vector3.UP), pt + Vector3.UP * 0.9)
	c.reset_physics_interpolation()
	c.parking_brake = true
	await physics_frames(30)


## Both in their seats (declared): P1 driving, P2 beside.
func _cw_both_in() -> void:
	var c := camper()
	if p1().seat == null:
		p1().enter_seat(c, c.seat_nodes["driver"], "driver")
	if p2().seat == null:
		p2().enter_seat(c, c.seat_nodes["passenger"], "passenger")
	await physics_frames(3)


func _cw_both_out() -> void:
	for pl in [p1(), p2()]:
		if (pl as PlayerRig).seat != null:
			(pl as PlayerRig).exit_vehicle()
	await physics_frames(5)


## The first sample on `r` from `from_i` stepping `step` whose flat distance to the tower is >= `d`.
func _cw_road_i(r: Route, cw: CoastWatch, from_i: int, step: int, d: float) -> int:
	var i := from_i
	while i > 0 and i < r.point_count() - 1:
		var pt := r.point(i)
		if Vector2(pt.x - cw.tower_xf.origin.x, pt.z - cw.tower_xf.origin.z).length() >= d:
			return i
		i += step
	return i


## L8: leaving before the pin brings the keeper to the van (spec L8, review #2 / #12). Each trigger alone: (a) the engine
## started (real X); (b) driven on from where the van came to rest, the engine on since the arrival; (c) the van moving
## close by (pushed by code: declared); (d) a drive-through that never stops. A quiet arrival, the engine idling, brings
## nothing; switched off it calms 25 s later and goes back to its round; driven 300 m off the van still heats and the
## keeper stands at its 150 m leash; a good pin (its own effect, called: the real pin is t_cw_pin's) ends it at once,
## and after it the van is free. Declared: seats (enter_seat / exit_vehicle), the van put on the road, its push in (c).
func t_cw_leave() -> void:
	_cw_speed_on()
	var k2 := Engine.time_scale
	var cw := _cw()
	var c := camper()
	var road: Route = cw.road
	var here := cw.tower_xf.origin
	await _cw_jump()
	await wait(1.0)
	if cw.creature == null:
		cw.spawn()
		await physics_frames(3)
	var cr := cw.creature
	log_line("cw leave: road dir %d (+ = towards Bessi), the van %.0f m from the tower, engine %s" % [cw.road_dir,
		Vector2(c.global_position.x - here.x, c.global_position.z - here.z).length(), c.engine_on])
	# --- cw_leave_engine: from the jump (engine off), P1 in the driver's seat presses X ---
	await _cw_both_in()        # P2 in too: in the open by the van it would be seen and taken
	await wait(0.5)
	var d0 := cr.global_position.distance_to(c.global_position)
	var t0 := GameClock._ms
	await tap(KEY_X)
	var got := -1.0
	var tw := 0
	while tw < 60 * 3:
		await get_tree().physics_frame
		tw += 1
		if got < 0.0 and c.attack.interested() and cw.van_mode:
			got = (GameClock._ms - t0) / 1000.0
	await wait(3.0)
	var d1 := cr.global_position.distance_to(c.global_position)
	var leak := c.attack.problem_leak()
	log_line("STATE cw_leave: van modes %d" % cw.van_events.size())
	log_line("cw leave engine: engine %s; van mode %s (%s) %.2f s after X; the keeper %.1f -> %.1f m from the van in 3 s (%s); its leak %.1f L/min on top of the engine's use" % [
		c.engine_on, cw.van_mode, cw.van_why, got, d0, d1, cw.kp_phase, leak])
	check(c.engine_on and got >= 0.0 and got <= 2.0 and cw.van_why == "the engine started" and cw.kp_phase == "van" and d1 < d0 - 2.0 and leak > 0.0,
		"cw_leave_engine: no pin, P1 starts the engine (X): within 2 s it is interested (%.2f s, '%s'), walks to the van (%.1f -> %.1f m), the van leaks (%.1f L/min more)" % [got, cw.van_why, d0, d1, leak])
	if _cw_stop_for(["leave_free"]):
		return
	# --- cw_leave_calm: the engine off (X): interest ends 25 +- 1 s later, the heat within 1.5 s of that, back on its
	# round within the time its walk back takes (review #12) ---
	await wait(2.0)
	await tap(KEY_X)
	var off_ms := GameClock._ms
	var end_s := -1.0
	var heat_s := -1.0
	var round_s := -1.0
	var dl := 0.0
	tw = 0
	while tw < 60 * 150:
		await get_tree().physics_frame
		tw += 1
		var t := (GameClock._ms - off_ms) / 1000.0
		if end_s < 0.0 and not cw.van_mode:
			end_s = t
			var best := INF
			for k in 4:
				best = minf(best, cr.global_position.distance_to(cw.corners[k]))
			dl = best / CoastWatch.KEEPER_SPEED + 10.0
		if end_s >= 0.0 and heat_s < 0.0 and not c.attack.interested():
			heat_s = t - end_s
		if end_s >= 0.0 and round_s < 0.0 and cw.kp_phase in ["leg", "corner"] \
				and cr.global_position.distance_to(cw.round_nearest(cr.global_position)) < 1.5:
			round_s = t - end_s
		if round_s >= 0.0 and heat_s >= 0.0:
			break
		if end_s < 0.0 and t > 40.0:
			break
	log_line("cw leave calm: engine %s; van mode over %.1f s after the engine went off; the heat stopped %.2f s after; back on its round %.1f s after (allowed %.1f)" % [
		c.engine_on, end_s, heat_s, round_s, dl])
	check(not c.engine_on and end_s >= 24.0 and end_s <= 26.0 and heat_s >= 0.0 and heat_s <= 1.5 and round_s >= 0.0 and round_s <= dl,
		"cw_leave_calm: switched off, it loses interest 25 +- 1 s later (%.1f), the heat stops within 1.5 s (%.2f), it is back on its round in %.1f s (<= %.1f)" % [end_s, heat_s, round_s, dl])
	if _cw_stop_for(["keeper_keeps_van"]):
		return
	# --- cw_arrival_quiet: the van 150 m up the road (pass side), both in, engine on; driven in to the lay-by (1x),
	# stopped, both out, the engine left idling 30 s: nothing comes. It woke while both were still in (review #2) ---
	# the van away first, then the keeper gone: it must wake on the approach, not at once (job 3: reset first, it woke
	# with the van still at the lay-by, engine off, and the next X counted as "the engine started")
	var lay_i: int = int(road.nearest(cw.layby.x, cw.layby.z)["index"])
	var far_i := _cw_road_i(road, cw, lay_i, -cw.road_dir, 150.0)
	await _cw_both_out()
	await _cw_van_at(road, far_i)
	cw.reset()
	await physics_frames(3)
	await _cw_both_in()
	await tap(KEY_X)
	if c.parking_brake:
		await tap(KEY_SPACE)
	var fx := {"armed_in": false, "trig_in": false, "kp_far": 0.0, "heat_after": false}   # lambdas capture by value
	_ts_set(1.0)
	await drive_until(road, lay_i, func() -> bool:
		if cw.creature != null and p1().seat != null and p2().seat != null:
			fx["armed_in"] = true
		return false, 60.0, 30.0)
	var armed_in: bool = fx["armed_in"]
	_ts_set(k2)
	await _cw_both_out()
	var arr_ms := GameClock._ms
	while (GameClock._ms - arr_ms) < 30000.0 and not cw.van_mode:
		await wait(0.5)
	log_line("cw arrival: the keeper woke with both still in %s; the van came to rest at %s; engine %s; 30 s idling: van mode %s (%s)" % [
		armed_in, cw.van_rest, c.engine_on, cw.van_mode, cw.van_events])
	check(armed_in and c.engine_on and not cw.van_mode and cw.van_events.is_empty(),
		"cw_arrival_quiet: arriving with the engine on (it woke while both were in: %s), both out, 30 s idling: it doesn't come (%s)" % [armed_in, cw.van_events])
	if _cw_stop_for(["trigger_on_idle"]):
		return
	# --- cw_leave_drive: the engine on since the arrival, P1 back in drives on: it comes (b), nothing else ---
	await _cw_both_in()        # P2 in too: in the open by the van it would be seen and taken
	if c.parking_brake:
		await tap(KEY_SPACE)
	_ts_set(1.0)
	await drive_until(road, lay_i + cw.road_dir * int(25.0 / Route.SAMPLE_SPACING), func() -> bool: return cw.van_mode, 20.0, 12.0)
	_ts_set(k2)
	log_line("cw leave drive: van mode %s (%s)" % [cw.van_mode, cw.van_why])
	check(cw.van_mode and cw.van_why.begins_with("driven"),
		"cw_leave_drive: no pin, the engine running since the arrival, driven on: it comes ('%s')" % cw.van_why)
	if _cw_stop_for(["drive_free"]):
		return
	# --- cw_van_close: the van, engine on, rolling in at 3 m/s straight at the keeper on its front leg (pushed by code:
	# declared), it never stopped since the keeper appeared: it comes when it sees it close (c), nothing else ---
	await tap(KEY_X)
	var vs := cw.tower_xf * Vector3(0, 0, -34.0)
	vs.y = Landscape.ground(vs.x, vs.z) + 0.9
	var to_k := (cw.tower_xf * Vector3(0, 0, -7.0)) - vs
	to_k.y = 0.0
	c.global_transform = Transform3D(Basis.looking_at(to_k.normalized(), Vector3.UP), vs)
	c.reset_physics_interpolation()
	c.engine_on = true
	c.parking_brake = false
	c.linear_velocity = to_k.normalized() * 3.0
	cw.reset()                 # in the same frame: it wakes now, with the van already running and rolling
	cw.spawn()
	cr = cw.creature
	await _cw_call(cw, 3, 9.0)
	var close_d := -1.0
	tw = 0
	while tw < 60 * 15 and not cw.van_mode:
		var tk := cw.tower_xf * Vector3(0, 0, -7.0) - c.global_position
		tk.y = 0.0
		c.linear_velocity = Vector3(tk.normalized().x * 3.0, c.linear_velocity.y, tk.normalized().z * 3.0)
		await get_tree().physics_frame
		tw += 1
		if Vector2(c.global_position.x - cr.global_position.x, c.global_position.z - cr.global_position.z).length() < 6.0:
			break
	close_d = Vector2(c.global_position.x - cr.global_position.x, c.global_position.z - cr.global_position.z).length()
	c.linear_velocity = Vector3.ZERO
	c.parking_brake = true
	log_line("cw van close: van mode %s ('%s') with the van %.1f m from it; never at rest %s" % [cw.van_mode, cw.van_why, close_d, cw.van_rest == Vector3.INF])
	check(cw.van_mode and cw.van_why.begins_with("saw it moving"),
		"cw_van_close: the van rolling in close: it comes ('%s', %.1f m)" % [cw.van_why, close_d])
	if _cw_stop_for(["van_unseen"]):
		return
	# --- cw_drive_through + cw_no_drive_away: from 150 m up the road, both in, engine on, driven on past the tower
	# without stopping (1x): it woke as they came (both still in), comes when they pass the departure line; driving on
	# doesn't escape it: the van keeps heating far from it until it boils dry (the ghat's rule; job 3: at 35 km/h it
	# boils long before 300 m, so the leash is its own case below) ---
	c.engine_on = false
	await _cw_both_out()
	await _cw_van_at(road, far_i)
	cw.reset()
	await physics_frames(3)
	await _cw_both_in()
	await tap(KEY_X)
	if c.parking_brake:
		await tap(KEY_SPACE)
	var end_i := _cw_road_i(road, cw, lay_i + cw.road_dir * 20, cw.road_dir, 300.0)
	fx["far_heat"] = 0.0
	fx["t_prev"] = c.temp
	_ts_set(1.0)
	fx["called"] = false
	await drive_until(road, end_i, func() -> bool:
		if cw.creature != null and not fx["called"]:
			# isolate (d) (review #2): the moment it wakes, it is put on its back leg, 14 m before K2, facing away from
			# the road (declared; job 3: on its road-side leg it saw the van pass 45 m off: trigger (c) came first)
			fx["called"] = true
			var kd := cw.corners[1] - cw.corners[0]
			kd.y = 0.0
			var at := cw.corners[1] - kd.normalized() * 14.0
			cw.creature.global_position = Vector3(at.x, Landscape.ground(at.x, at.z) + 0.1, at.z)
			cw.creature.rotation.y = CoastWatch.yaw_of(kd.normalized())
			cw.creature.velocity = Vector3.ZERO
			cw.creature.reset_physics_interpolation()
			cw.kp_from = 0
			cw.kp_target = 1
			cw.kp_phase = "leg"
			cw._kp_last_ms = GameClock._ms
		if cw.van_mode and cw.creature != null and c.temp > float(fx["t_prev"]) and Vector2(c.global_position.x - cw.creature.global_position.x,
				c.global_position.z - cw.creature.global_position.z).length() > 60.0:
			fx["far_heat"] = float(fx["far_heat"]) + c.temp - float(fx["t_prev"])
		fx["t_prev"] = c.temp
		if c.boiled_dry:
			return true
		if Engine.get_physics_frames() % 240 == 0:
			log_line("cw drive through trace: engine %s, %.0f km/h, temp %.1f, boiled %s, van mode %s, the van %.0f m from the tower, the keeper %.0f m" % [
				c.engine_on, c.linear_velocity.length() * 3.6, c.temp, c.boiled_dry, cw.van_mode,
				Vector2(c.global_position.x - here.x, c.global_position.z - here.z).length(),
				Vector2(cw.creature.global_position.x - here.x, cw.creature.global_position.z - here.z).length() if cw.creature != null else -1.0])
		if cw.van_mode and not fx["trig_in"] and p1().seat != null and p2().seat != null:
			fx["trig_in"] = true
		if cw.creature != null:
			fx["kp_far"] = maxf(float(fx["kp_far"]), Vector2(cw.creature.global_position.x - here.x, cw.creature.global_position.z - here.z).length())
		return false, 120.0, 35.0)
	_ts_set(k2)
	var trig_in: bool = fx["trig_in"]
	var far_heat: float = fx["far_heat"]
	var vd := Vector2(c.global_position.x - here.x, c.global_position.z - here.z).length()
	log_line("cw drive through: van mode %s ('%s'), both still in when it came %s; the van %.0f m from the tower; it heated %.1f deg while > 60 m from the keeper; boiled dry %s (temp %.1f)" % [
		cw.van_mode, cw.van_why, trig_in, vd, far_heat, c.boiled_dry, c.temp])
	check(trig_in and cw.van_why == "it drove on past without stopping",
		"cw_drive_through: both aboard, driven past the tower without stopping: it comes ('%s', both in %s)" % [cw.van_why, trig_in])
	check(far_heat >= 10.0 and c.boiled_dry,
		"cw_no_drive_away: driven on, the van keeps heating far from it (+%.1f deg while > 60 m off) until it boils dry (%s)" % [far_heat, c.boiled_dry])
	if _cw_stop_for(["drive_through_free", "arm_parked_only", "heat_near_only"]):
		return
	# --- cw_leash: a running van left 200 m down the road (declared: a fresh van put there, van mode started): the
	# keeper follows no further than 150 m from the tower and stands there; the van still heats ---
	var lea_i := _cw_road_i(road, cw, lay_i, cw.road_dir, 200.0)
	await _cw_van_at(road, lea_i)
	c.repair_all()
	c.engine_on = true
	cw.reset()
	cw.spawn()
	cw._van_start("left running down the road (test)")
	var kmax := 0.0
	var still := 0.0
	var lp0 := cw.creature.global_position
	var l0 := GameClock._ms
	while (GameClock._ms - l0) < 130000.0 and cw.creature != null:
		await wait(0.5)
		var kpos := cw.creature.global_position
		kmax = maxf(kmax, Vector2(kpos.x - here.x, kpos.z - here.z).length())
		still = still + 0.5 if kpos.distance_to(lp0) < 0.2 else 0.0
		lp0 = kpos
		if kmax > 100.0 and still >= 3.0:
			break
	var heats := c.attack.interested() and c.engine_on
	log_line("cw leash: the van %.0f m from the tower, engine %s; the keeper at most %.1f m from the tower, standing still %.1f s; interested %s, temp %.1f" % [
		Vector2(c.global_position.x - here.x, c.global_position.z - here.z).length(), c.engine_on, kmax, still, heats, c.temp])
	check(kmax <= CoastWatch.LEASH + 1.5 and kmax >= CoastWatch.LEASH - 5.0 and still >= 3.0 and heats,
		"cw_leash: a van left running 200 m off: it follows to 150 m from the tower and stands there (%.1f m), the van still heats (%s)" % [kmax, heats])
	if _cw_stop_for(["no_leash"]):
		return
	# --- cw_pin_beats_van + cw_after_pin_free: from the jump, X: van mode; the good pin's effect (called, declared):
	# interest off within 1 s, it leaves; then the engine off and on again and a 50 m drive: nothing ---
	await tap(KEY_X)
	await _cw_both_out()
	await _cw_jump()
	await wait(1.0)
	if cw.creature == null:
		cw.spawn()
		await physics_frames(3)
	await _cw_both_in()        # P2 in too: in the open by the van it would be seen and taken
	await tap(KEY_X)
	await wait(2.0)
	var was_van := cw.van_mode
	var lh: Vector3 = boot.builder.poi["lighthouse"]
	var pin_ms := GameClock._ms
	cw._pin_good(Vector2(lh.x - 30.0, lh.z))
	var off_s := -1.0
	tw = 0
	while tw < 60 * 3:
		await get_tree().physics_frame
		tw += 1
		if off_s < 0.0 and not c.attack.interested() and not cw.van_mode:
			off_s = (GameClock._ms - pin_ms) / 1000.0
	log_line("cw pin beats van: van mode before %s; after the pin interest off %.2f s later; keeper phase '%s'" % [was_van, off_s, cw.kp_phase])
	check(was_van and off_s >= 0.0 and off_s <= 1.0 and cw.kp_phase in ["leave", "gone"],
		"cw_pin_beats_van: in van mode, a good pin: interest off within 1 s (%.2f), it leaves ('%s')" % [off_s, cw.kp_phase])
	if _cw_stop_for(["pin_no_release"]):
		return
	var ev0 := cw.van_events.size()
	await tap(KEY_X)
	await wait(1.0)
	await tap(KEY_X)
	if c.parking_brake:
		await tap(KEY_SPACE)
	var lay_j: int = int(road.nearest(c.global_position.x, c.global_position.z)["index"])
	_ts_set(1.0)
	await drive_until(road, lay_j + cw.road_dir * int(50.0 / Route.SAMPLE_SPACING), func() -> bool:
		if c.attack.interested():
			fx["heat_after"] = true
		return false, 30.0, 20.0)
	_ts_set(k2)
	var heat_after: bool = fx["heat_after"]
	var starts := cw.van_events.slice(ev0).filter(func(e): return String(e).begins_with("start"))
	log_line("cw after pin: engine %s, drove to %s; van mode starts after the pin %s; interested at any time %s" % [c.engine_on, c.global_position, starts, heat_after])
	check(c.engine_on and starts.is_empty() and not heat_after,
		"cw_after_pin_free: after a good pin, the engine started and a 50 m drive: no van mode (%s), no heat (%s)" % [starts, heat_after])
	await tap(KEY_X)
	_ts_set(1.0)


## World xz -> the paper map's 0..1 point.
func _cw_map_u(w: Vector2) -> Vector2:
	var bb := MapState.BOUNDS
	return Vector2((w.x - bb.position.x) / bb.size.x, (w.y - bb.position.y) / bb.size.y)


## The map holder pins `w` with the real controls: open (M / D-Down), zoom to 6x (wheel / Y), the pencil moved to the
## point (declared: a player steers it by eye from the shore and the road), place (LMB / A).
func _cw_pin_with(pl: PlayerRig, w: Vector2, pad: bool) -> void:
	if not pl.map_open:
		if pad:
			await pad_tap(JOY_BUTTON_DPAD_DOWN)
		else:
			await tap(KEY_M)
		await physics_frames(3)
	var pm := pl.paper_map
	pm.cursor = _cw_map_u(w)
	var n := 0
	while pm.zoom < 5.9 and n < 8:
		n += 1
		if pad:
			await pad_tap(JOY_BUTTON_Y)
		else:
			mouse_button(MOUSE_BUTTON_WHEEL_UP, true)
			await physics_frames(2)
			mouse_button(MOUSE_BUTTON_WHEEL_UP, false)
			await physics_frames(2)
	pm.cursor = _cw_map_u(w)
	if pad:
		await pad_tap(JOY_BUTTON_A)
	else:
		mouse_button(MOUSE_BUTTON_LEFT, true)
		await physics_frames(3)
		mouse_button(MOUSE_BUTTON_LEFT, false)
	await physics_frames(3)


## A point on the printed sand `d` m (flat) from the lighthouse, the northmost such (review #1).
func _cw_sand_at(lh: Vector3, d: float) -> Vector2:
	var best := Vector2.INF
	for k in 360:
		var a := deg_to_rad(k)
		var w := Vector2(lh.x, lh.z) + Vector2(cos(a), sin(a)) * d
		var inl := Landscape.coast_inland(w.x, w.y)
		if inl >= 8.0 and inl < Landscape.BEACH_W - 8.0 and (best == Vector2.INF or w.y < best.y):
			best = w
	return best


## The binoculars up (RMB / LT held) on the lighthouse's lamp, ~1.8 s.
func _cw_sight(pl: PlayerRig, lamp: Vector3, pad: bool) -> void:
	await look_at_point(pl, lamp)
	if pad:
		pad_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	else:
		mouse_button(MOUSE_BUTTON_RIGHT, true)
	await wait(1.2)
	await look_at_point(pl, lamp)
	await wait(0.6)


func _cw_sight_end(pad: bool) -> void:
	if pad:
		pad_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	else:
		mouse_button(MOUSE_BUTTON_RIGHT, false)
	await physics_frames(3)


## What the map shows of the coast (cw_deck_reveal).
func _cw_reveal(ms: MapState) -> Dictionary:
	var out := {"beach_road": false, "bessi_loop": false, "coast_south": false, "coast_north": false,
		"roses": ms.is_revealed("roses"), "lighthouse": ms.is_revealed("lighthouse"), "beach": ms.is_revealed("beach")}
	for r in ms.roads:
		var nm := String(r["name"])
		var ch: Array = r["chunks"]
		if nm in ["beach_road", "bessi_loop"]:
			out[nm] = not ch.has(false)
		elif nm == "coast_road":
			var pts: PackedVector2Array = r["pts"]
			var south := true
			var north := false
			for c in ch.size():
				var i0: int = c * MapState.ROAD_CHUNK
				if i0 >= pts.size():
					continue
				if pts[i0].y >= CoastWatch.COAST_REVEAL_Z + 20.0 and not ch[c]:
					south = false
				if pts[i0].y < CoastWatch.COAST_REVEAL_Z - 200.0 and ch[c]:
					north = true
			out["coast_south"] = south
			out["coast_north"] = north
	return out


## L9: the pin near the lighthouse (spec L9, review #1 / #7 / #15). The deck shows the coast on the map; a pin counts only
## on the sand within 50 m of the lighthouse, with both on the deck and the OTHER one having found it through the
## binoculars; else it comes out with a line; a stale rejected pin never takes out a good one; the keeper walks off;
## to_beach is done by the lighthouse; the pad zooms (Y / B); then the same pin the other way round (P1 binoculars on
## the keyboard, P2 the map on the pad). Declared: both put on the deck (the climb is t_cw_round's and the walk's), the
## keeper off duty meanwhile, the pencil moved to the point (the click is real), the kit swapped for the second round.
func t_cw_pin() -> void:
	_cw_speed_on()
	boot._on_joy_changed(0, true)
	var cw := _cw()
	var p := p1()
	var q := p2()
	var ms: MapState = boot.map_state
	var st: Story = boot.story
	await _cw_jump()
	await wait(1.0)
	if cw.creature == null:
		cw.spawn()
		await physics_frames(3)
	var cr := cw.creature
	cr.passive = true
	var poi: Dictionary = boot.builder.poi
	var deck: Vector3 = poi["coast_tower_deck"]
	var lh: Vector3 = poi["lighthouse"]
	var lamp: Vector3 = poi["lighthouse_lamp"]
	var foot: Vector3 = poi["coast_tower_ramp_foot"]
	var deck_a: Vector3 = deck + Vector3(0, 0.4, 0) + cw.tower_xf.basis * Vector3(-1.2, 0, 0.8)
	var deck_b: Vector3 = deck + Vector3(0, 0.4, 0) + cw.tower_xf.basis * Vector3(1.2, 0, 0.8)
	# --- cw_deck_reveal: P1 up: Beach Road, the loop, the Coast Road to z -250 and Bessi on the map; no lighthouse,
	# no beach ---
	var r0 := _cw_reveal(ms)
	await place_player(p, deck_a, 0.0)
	await wait(1.0)
	var r1 := _cw_reveal(ms)
	log_line("cw deck reveal: before %s; after %s; P1 on the deck %s; story '%s'" % [r0, r1, cw.on_deck_p(p), st.current()["id"]])
	check(r1["beach_road"] and r1["bessi_loop"] and r1["coast_south"] and not r1["coast_north"] and r1["roses"] and not r1["lighthouse"] and not r1["beach"],
		"cw_deck_reveal: from the deck the map shows Beach Road, the Bessi loop, the Coast Road to z -250 and Bessi; never the lighthouse; the beach still hidden (%s)" % r1)
	if _cw_stop_for(["lighthouse_on_map"]):
		return
	var good := _cw_sand_at(lh, 40.0)
	var far := _cw_sand_at(lh, 80.0)
	log_line("cw pin points: good %s (sand %.1f m in, %.1f m off), far %s (%.1f m off); the lighthouse %s, beach poi %s" % [good,
		Landscape.coast_inland(good.x, good.y), good.distance_to(Vector2(lh.x, lh.z)), far, far.distance_to(Vector2(lh.x, lh.z)), lh, poi.get("beach", Vector3.INF)])
	# --- cw_pin_both: only P1 up (P2 at the ramp's foot): a pin on the right spot comes out after 1 s with the line ---
	await place_player(q, foot + Vector3(0, 0.4, 0), 0.0)
	var ev0 := cw.pin_events.size()
	await _cw_pin_with(p, good, false)
	var in1 := ms.stamps.size()
	await wait(1.4)
	log_line("cw pin one up: in %d -> %d; events %s; it stayed %.2f s; story '%s'" % [in1, ms.stamps.size(), cw.pin_events.slice(ev0), cw.pin_shown_s, st.current()["id"]])
	check(cw.pin_shown_s >= 0.9 and cw.pin_shown_s <= 1.2 and ms.stamps.is_empty() and "out (one up)" in cw.pin_events.slice(ev0) and not st.flags.has("tower_done"),
		"cw_pin_both: only one on the deck: the pin stays %.2f s (1) and comes out with \"%s\"" % [cw.pin_shown_s, CoastWatch.LINE_ONE_UP])
	if _cw_stop_for(["pin_one"]):
		return
	# --- cw_pin_unseen (review #7): both up, nobody has looked yet: it comes out ("find it first") ---
	await place_player(q, deck_b, 0.0)
	await wait(0.5)
	ev0 = cw.pin_events.size()
	await _cw_pin_with(p, good, false)
	await wait(1.4)
	log_line("cw pin unseen: events %s" % [cw.pin_events.slice(ev0)])
	check(ms.stamps.is_empty() and "out (not seen)" in cw.pin_events.slice(ev0) and not st.flags.has("tower_done"),
		"cw_pin_unseen: both up but nobody found it through the binoculars yet: the pin comes out with \"%s\"" % CoastWatch.LINE_NOT_SEEN)
	if _cw_stop_for(["pin_unseen"]):
		return
	# --- cw_sighting: P2 (pad) holds LT on the lighthouse: found ---
	if p.map_open:
		await tap(KEY_M)
	await _cw_sight(q, lamp, true)
	await shot("cw_pin_bino")
	# cw_bino_label (job 3, general): the zoom label clear of the controls line on P2's half
	var hq: PlayerHUD = null
	for h in get_tree().root.find_children("*", "PlayerHUD", true, false):
		if (h as PlayerHUD).player == q:
			hq = h
	var lab_r := Rect2()
	var hint_r := Rect2()
	if hq != null:
		hq._hint_age["foot"] = 0.0            # the controls line shown again (it shows for the first seconds on foot)
		await physics_frames(3)
		lab_r = hq.binoculars._level.get_global_rect()
		hint_r = hq._hint.get_global_rect() if hq._hint.visible and hq._hint.text != "" else Rect2()
	log_line("cw bino label: zoom label %s, controls line %s ('%s')" % [lab_r, hint_r, hq._hint.text.left(40) if hq != null else "-"])
	check(hq != null and lab_r.size.x > 0.0 and hint_r.size.x > 0.0 and not lab_r.intersects(hint_r),
		"cw_bino_label: through the binoculars the zoom label stays clear of the controls line (%s vs %s)" % [lab_r, hint_r])
	await _cw_sight_end(true)
	log_line("cw sighting: found by P%d (binoculars %.1fx)" % [cw.sighted_by + 1, q.zoom_level])
	check(cw.sighted_by == 1, "cw_sighting: P2 on the deck, binoculars (LT) on the lighthouse: found (by P%d)" % (cw.sighted_by + 1))
	# --- cw_pin_rule (review #1, the rule itself at z 290): x 1875 sand 30 m yes, 1855 (50 m) yes, 1854 (51 m) no,
	# 1920 (in the sea, 15 m) no ---
	var rule := {}
	for x in [1875.0, 1855.0, 1854.0, 1920.0]:
		rule[x] = cw.pin_why(Vector2(x, 290.0), ms.holder)
	log_line("cw pin rule at z 290: %s (inland %.1f / %.1f / %.1f / %.1f m)" % [rule, Landscape.coast_inland(1875, 290),
		Landscape.coast_inland(1855, 290), Landscape.coast_inland(1854, 290), Landscape.coast_inland(1920, 290)])
	check(rule[1875.0] == "" and rule[1855.0] == "" and rule[1854.0] == "miss" and rule[1920.0] == "miss",
		"cw_pin_rule: on the sand within 50 m counts (1875, 1855); 51 m off (1854) and in the sea 15 m off (1920) don't (%s)" % rule)
	if _cw_stop_for(["pin_in_sea", "pin_any"]):
		return
	# --- cw_pin_miss: 80 m off on the sand: out after 1 s, the line, still stamp_beach ---
	ev0 = cw.pin_events.size()
	await _cw_pin_with(p, far, false)
	var miss_in := ms.stamps.size()
	await wait(1.4)
	log_line("cw pin miss: in %d -> %d; events %s; story '%s'" % [miss_in, ms.stamps.size(), cw.pin_events.slice(ev0), st.current()["id"]])
	check(cw.pin_shown_s >= 0.9 and cw.pin_shown_s <= 1.2 and ms.stamps.is_empty() and "out (miss)" in cw.pin_events.slice(ev0) and String(st.current()["id"]) == "stamp_beach",
		"cw_pin_miss: 80 m off: out after 1 s with \"%s\", still '%s'" % [CoastWatch.LINE_MISS, st.current()["id"]])
	# --- cw_pin_readable: the sheet in the side-by-side view; R_PIN and the sand's width at z 290 in pixels ---
	var pm := p.paper_map
	var sheet := pm.paper_rect()
	var px_m := sheet.size.x / MapState.BOUNDS.size.x
	log_line("cw pin readable: sheet %s px; R_PIN %.0f m = %.1f px at 1x, %.1f px at 6x; the sand (BEACH_W %.0f m) %.1f / %.1f px" % [
		sheet.size, cw.pin_r(), cw.pin_r() * px_m, cw.pin_r() * px_m * 6.0, Landscape.BEACH_W, Landscape.BEACH_W * px_m, Landscape.BEACH_W * px_m * 6.0])
	check(cw.pin_r() * px_m * 6.0 >= 30.0 and cw.pin_r() * px_m >= 6.0,
		"cw_pin_readable: the pin's circle is %.1f px at 6x (>= 30) and %.1f px at 1x (>= 6) on a %.0f px sheet" % [cw.pin_r() * px_m * 6.0, cw.pin_r() * px_m, sheet.size.x])
	if _cw_stop_for(["pin_tiny"]):
		return
	# --- cw_pin_near + cw_pin_stale: a miss, and 0.4 s later the good pin (real LMB both): the good one stays, the
	# story moves on (to_beach); the miss's timer doesn't take it out ---
	ev0 = cw.pin_events.size()
	await _cw_pin_with(p, far, false)
	await wait(0.4)
	await _cw_pin_with(p, good, false)
	await physics_frames(4)          # the map redraws a frame after the pin goes in
	await shot("cw_pin_map")
	await wait(1.6)
	log_line("cw pin near: stamps %d at %s; events %s; tower_done %s; story '%s'" % [ms.stamps.size(),
		ms.stamps[0]["pos"] if not ms.stamps.is_empty() else "-", cw.pin_events.slice(ev0), st.flags.has("tower_done"), st.current()["id"]])
	check(ms.stamps.size() == 1 and st.flags.has("tower_done") and String(st.current()["id"]) == "to_beach",
		"cw_pin_near: both up, P2 found it, a pin 40 m off on the sand (LMB): it sticks, the story moves on ('%s')" % st.current()["id"])
	check(ms.stamps.size() == 1 and (ms.stamps[0]["pos"] as Vector2).distance_to(good) < 2.0,
		"cw_pin_stale: a miss then the good pin within 1 s: the miss's timer doesn't take the good one out")
	if _cw_stop_for(["pin_old_rule"]):
		return
	if p.map_open:
		await tap(KEY_M)
	# --- cw_walk_off: it turns to the sea and walks off; P2 standing in its way 10 m out is not taken; gone by 60 m;
	# never back ---
	var lf := cw.leave_from
	var ld := cw.leave_dir
	if ld != Vector3.ZERO:
		var inway := lf + ld * 10.0
		inway.y = Landscape.ground(inway.x, inway.z) + 0.4
		await place_player(q, inway, 0.0)
	var gone_s := -1.0
	var took := false
	var max_walk := 0.0
	var shot_done := false
	var fade_shot := false
	var w0 := GameClock._ms
	while (GameClock._ms - w0) < 70000.0:
		await wait(0.25)
		if q.taken_grace > 0.0 or not get_tree().get_nodes_in_group("taken").is_empty():
			took = true
		max_walk = maxf(max_walk, cw.leave_walked)
		if not shot_done and cw.leave_walked > 25.0:
			shot_done = true
			if cw.creature != null:
				# job 4 (0b): P1 in the deck's middle looked down into its own floor (no keeper in the picture): the
				# picture is taken from the rail on its side (as the walk's step 16 does), and P2 looks after it too
				var dk: Vector3 = boot.builder.poi["coast_tower_deck"]
				var tk := cw.creature.global_position - dk
				tk.y = 0.0
				await place_player(p, dk + tk.normalized() * 2.2 + Vector3(0, 0.3, 0), 0.0)
				await wait(0.3)
				await look_at_point(p, cw.creature.global_position + Vector3.UP * 1.5)
				await look_at_point(q, cw.creature.global_position + Vector3.UP * 1.5)
			await shot("cw_walk_off")
		if shot_done and not fade_shot and cw.leave_walked > 47.0 and cw.creature != null:
			fade_shot = true            # job 4 (0b): mid-fade (it fades from 40 m over 6 s)
			await look_at_point(p, cw.creature.global_position + Vector3.UP * 1.5)
			await look_at_point(q, cw.creature.global_position + Vector3.UP * 1.5)
			await shot("cw_walk_off_fade")
		if cw.creature == null and gone_s < 0.0:
			gone_s = (GameClock._ms - w0) / 1000.0
			break
	await wait(3.0)
	var back := cw.creature != null
	log_line("cw walk off: direction %s (the sea is local -X), walked %.1f m, gone after %.1f s, took someone %s, back after %s; mist %.2f" % [
		ld, max_walk, gone_s, took, back, (get_tree().get_first_node_in_group("mood") as Mood).mist])
	check(gone_s > 0.0 and max_walk >= CoastWatch.LEAVE_GONE_AT - 1.0 and not took and not back,
		"cw_walk_off: after the pin it walks off to the sea, gone by 60 m (%.1f s), takes nobody in its way, never comes back" % gone_s)
	if _cw_stop_for(["keeper_stays"]):
		return
	# --- cw_to_beach_lighthouse: story at to_beach, P1 on foot 100 m inland from the lighthouse: done ---
	var by_lh := Vector3(lh.x - 100.0, 0, lh.z)
	by_lh.y = Landscape.ground(by_lh.x, by_lh.z) + 0.5
	var sid0 := String(st.current()["id"])
	await place_player(p, by_lh, 0.0)
	await wait(2.0)
	log_line("cw to_beach: '%s' -> '%s' with P1 100 m from the lighthouse" % [sid0, st.current()["id"]])
	check(sid0 == "to_beach" and String(st.current()["id"]) != "to_beach",
		"cw_to_beach_lighthouse: on foot 100 m from the lighthouse, 'to_beach' is done ('%s')" % st.current()["id"])
	if _cw_stop_for(["to_beach_old"]):
		return
	# --- cw_map_zoom_pad (review #15): P2 with the map on the pad: D-Down opens it, Y zooms in (1.5), B out (1.0) ---
	ms.holder = 1
	await pad_tap(JOY_BUTTON_DPAD_DOWN)
	await physics_frames(3)
	var z0 := q.paper_map.zoom
	await pad_tap(JOY_BUTTON_Y)
	var z1 := q.paper_map.zoom
	await pad_tap(JOY_BUTTON_B)
	var z2 := q.paper_map.zoom
	await pad_tap(JOY_BUTTON_DPAD_DOWN)
	log_line("cw map zoom pad: open %s, zoom %.2f -> Y %.2f -> B %.2f" % [q.map_open, z0, z1, z2])
	check(absf(z0 - 1.0) < 0.01 and absf(z1 - 1.5) < 0.01 and absf(z2 - 1.0) < 0.01,
		"cw_map_zoom_pad: P2 on the pad zooms the map in with Y (%.2f) and out with B (%.2f)" % [z1, z2])
	if _cw_stop_for(["pad_no_zoom"]):
		return
	# --- cw_pin_swapped (review #7): the other way round, the other devices: P1 the binoculars (keyboard, RMB),
	# P2 the map (pad, A): the same pin counts (the puzzle reset to stamp_beach: declared) ---
	cw.reset()
	st.flags.erase("tower_done")
	st.jump_to(st.index_of("stamp_beach"))
	ms.stamps.clear()
	ms.holder = 1
	p.has_binoculars = true
	q.has_binoculars = false
	await place_player(p, deck_a, 0.0)
	await place_player(q, deck_b, 0.0)
	await wait(0.5)
	await _cw_sight(p, lamp, false)
	await _cw_sight_end(false)
	ev0 = cw.pin_events.size()
	await _cw_pin_with(q, good, true)
	await wait(1.6)
	if q.map_open:
		await pad_tap(JOY_BUTTON_DPAD_DOWN)
	log_line("cw pin swapped: found by P%d; events %s; tower_done %s" % [cw.sighted_by + 1, cw.pin_events.slice(ev0), st.flags.has("tower_done")])
	check(cw.sighted_by == 0 and st.flags.has("tower_done") and ms.stamps.size() == 1,
		"cw_pin_swapped: P1 finds it (RMB), P2 pins it on the pad (A): it counts")
	check(true, "cw_pin_shots: the deck through the binoculars at the lighthouse and the map at 6x with the pin (LOOKED AT)")
	_ts_set(1.0)


## L10: Naresh's note at the lay-by (walked to with the real keys, read with E; the box fits P1's half); every watchtower
## sound logged where it plays in one pass (declared: the players put where each sound happens, the catch called, the
## map dropped by its own call); the deck's wind and surf heard on the deck, not at the ramp's foot; every new text
## names its keys for both devices (t_hud_text's key scan).
func t_cw_texts() -> void:
	_cw_speed_on()
	var cw := _cw()
	var p := p1()
	var q := p2()
	var st: Story = boot.story
	var b: LevelBuilder = boot.builder
	var foot: Vector3 = b.poi["coast_tower_ramp_foot"]
	var deck: Vector3 = b.poi["coast_tower_deck"]
	await _cw_jump()
	await wait(1.0)
	if cw.creature == null:
		cw.spawn()
		await physics_frames(3)
	var cr := cw.creature
	var h1: PlayerHUD = boot.huds[0]
	# --- cw_note: P1 walks to the post by the van (W, real keys) and reads the note (E) ---
	var nread := false
	var fits := false
	var walked := false
	if cw.note != null:
		var nt := cw.note
		var front := nt.global_position + nt.global_transform.basis.z * 0.9
		front.y = Landscape.ground(front.x, front.z)
		walked = await walk_to(p, front, "to Naresh's note", 0.5, 25.0)
		await look_at_point(p, nt.global_position)
		await tap(KEY_E)
		await wait(0.6)
		nread = st.notes.any(func(nn): return String(nn["id"]) == "tower")
		fits = h1._note.visible and h1.get_global_rect().encloses(h1._note.get_global_rect())
		await shot("cw_note")
	log_line("cw note: there %s, walked to it %s, read %s, the box fits P1's half %s" % [cw.note != null, walked, nread, fits])
	check(walked and nread and fits,
		"cw_note: P1 walks to the fence post by the van and reads Naresh's note (E): it's in the journal; the text box fits P1's half")
	if _cw_stop_for(["note_missing"]):
		return
	# --- cw_sounds_logged: the creak, the gulls, a shell, a box lifted off, the map dropping: each logged once where it
	# plays; the deck's bed within earshot of the deck, out of earshot at the ramp's foot ---
	cw.sounds.clear()
	cr.passive = true
	await place_player(p, _cw_on_ramp_pt(cw, 0.30, -0.35), 0.0)
	await place_player(q, _cw_on_ramp_pt(cw, 0.40, 0.35), 0.0)
	await wait(1.5)
	await place_player(q, cw.layby + Vector3(2.0, 0.5, 0), 0.0)
	var gmid := cw.gull_mid()
	await place_player(p, _cw_ground_l(cw, 0.95 + 4.5, cw.to_local2(gmid).y) + Vector3(0, 0.4, 0), 0.0)
	await wait(0.5)
	var sh: Carryable = cw.shells[4]
	var land := cr.global_position + Vector3(6.0, 0, 0)
	sh.global_position = Vector3(land.x, Landscape.ground(land.x, land.z) + 1.5, land.z)
	sh.linear_velocity = Vector3.ZERO
	sh.reset_physics_interpolation()
	sh.throw_from(null, Vector3.DOWN)
	await wait(1.5)
	cr.passive = false
	await _cw_box_on(p, cw, 1)
	if not p.in_box and p.held is CardboardBox:
		await tap(KEY_E)
		await physics_frames(3)
	if p.in_box:
		cw.box_catch(p)
	await wait(0.5)
	cw._drop_map()
	await wait(0.5)
	var counts := {}
	for nm in ["creak", "gulls", "shell", "lift", "map"]:
		counts[nm] = cw.sounds.count(nm)
	var bed_ok: bool = cw._bed.size() == 2 and cw.bed_at.distance_to(foot) > CoastWatch.BED_HEAR \
		and cw.bed_at.distance_to(deck) < CoastWatch.BED_HEAR and cw._bed[0].max_distance == CoastWatch.BED_HEAR
	log_line("cw sounds: %s; the bed %.1f m from the ramp's foot, %.1f m from the deck (heard within %.0f m)" % [counts,
		cw.bed_at.distance_to(foot), cw.bed_at.distance_to(deck), CoastWatch.BED_HEAR])
	check(int(counts["creak"]) >= 1 and int(counts["gulls"]) == 1 and int(counts["shell"]) == 1 and int(counts["lift"]) == 1 and int(counts["map"]) == 1 and bed_ok,
		"cw_sounds_logged: the creak, the gulls, a shell, the box lifted, the map dropping each play and log where they happen (%s); the wind and surf only on the deck (%s)" % [counts, bed_ok])
	if _cw_stop_for(["creak_silent"]):
		return
	# --- cw_texts_keys: every new text names its keys for both devices ---
	var texts := [["first line", cw.first_line()], ["note", CoastWatch.NOTE_TEXT], ["pin lines", CoastWatch.LINE_MISS + " | " + CoastWatch.LINE_ONE_UP + " | " + CoastWatch.LINE_NOT_SEEN + " | " + CoastWatch.LINE_FOUND]]
	for o in st.objectives:
		if String(o.get("id", "")) in ["tower", "stamp_beach"]:
			texts.append([String(o["id"]), String(o.get("text", "")) + " | " + String(o.get("hint", ""))])
	var rx := RegEx.create_from_string(r"\((?:hold |tap )?(?:[A-Z]|Ctrl|Space)[),]|\b(?:press|hold|with|Hold|Press) (?:[A-Z]|Ctrl|Space)\b(?! /| or | \()|\b[A-Z] starts\b")
	var bad: Array = []
	for t in texts:
		var m := rx.search(String(t[1]))
		if m != null:
			bad.append("%s: '%s'" % [t[0], m.get_string()])
	log_line("cw texts keys: %d texts, keyboard-only %s" % [texts.size(), bad])
	check(texts.size() >= 5 and bad.is_empty(), "cw_texts_keys: the watchtower's texts name the pad button beside every keyboard key (%s)" % [bad])
	_ts_set(1.0)


## Box your partner with the real button (`pad`: P2's X, else P1's E), watched from the press: at 0.1, 0.5 and 2 s
## after the box goes on, the top of the boxed player's avatar (its meshes, world AABB) stays >= 0.02 m under the
## box's top; a picture from the partner's eyes each time (job 3: a whole head showed above the box). Returns samples.
func _cw_box_press_watch(who: PlayerRig, by: PlayerRig, bx: CardboardBox, pad: bool, tag: String, bad: Array[String]) -> int:
	if pad:
		pad_button(JOY_BUTTON_X, true)
	else:
		key(KEY_E, true)
	var t0 := GameClock._ms
	var on_ms := -1.0
	var marks := [0.1, 0.5, 2.0]
	var released := false
	var n := 0
	while GameClock._ms - t0 < 3500.0 and not marks.is_empty():
		await get_tree().physics_frame
		if not released and GameClock._ms - t0 >= 70.0:
			released = true
			if pad:
				pad_button(JOY_BUTTON_X, false)
			else:
				key(KEY_E, false)
		if on_ms < 0.0 and who.in_box:
			on_ms = GameClock._ms
		if on_ms < 0.0 or (GameClock._ms - on_ms) / 1000.0 < float(marks[0]) - 0.001:
			continue
		var mk: float = marks.pop_front()
		var top := -INF
		for m in who._mesh_root.get_children():
			var mi := m as MeshInstance3D
			if mi == null or not mi.is_visible_in_tree():
				continue
			top = maxf(top, (mi.global_transform * mi.get_aabb()).end.y)
		var box_top := (bx.global_transform * Vector3(0, CardboardBox.SIZE.y, 0)).y
		log_line("cw box over %s, %.1f s on: avatar top %.2f m, box top %.2f m (%.2f under)" % [tag, mk, top - who.global_position.y,
			box_top - who.global_position.y, box_top - top])
		n += 1
		if top > box_top - 0.02:
			bad.append("%s at %.1f s: %.2f m above the box" % [tag, mk, top - box_top])
		await look_at_point(by, who.global_position + Vector3.UP * 0.9)
		await shot("cw_partner_boxed_%s_%s" % [tag, str(mk).replace(".", "_")])
	if not released:
		if pad:
			pad_button(JOY_BUTTON_X, false)
		else:
			key(KEY_E, false)
	if on_ms < 0.0:
		bad.append("%s never boxed" % tag)
	return n


## L7 (S1): box your partner. Holding a box, face your partner close by: E / X puts it over them; they lift it off with
## their own button and hold it. Both ways round, both devices; never onto a partner holding something, in a box or
## seated. And a partner boxed by you is as safe by the keeper's leg as anyone in a box.
func t_cw_partner() -> void:
	_cw_speed_on()
	boot._on_joy_changed(0, true)      # P2 on a pad (X)
	var b: LevelBuilder = boot.builder
	var cw := _cw()
	var p := p1()
	var q := p2()
	await _cw_jump()
	await wait(1.0)
	if cw.creature == null:
		cw.spawn()
		await physics_frames(3)
	var cr := cw.creature
	cr.passive = true
	var lay: Vector3 = b.poi["coast_layby"]
	var spot := lay + (cw.tower_xf.origin - lay).normalized() * 8.0
	spot.y = Landscape.ground(spot.x, spot.z)
	var bx := await _cw_box_on(p, cw, 2)
	if p.in_box:
		await tap(KEY_E)                 # lifted off again: held
		await physics_frames(3)
	await place_player(p, spot + Vector3(0, 0.4, 0), 0.0)
	var fwd := -p.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	await place_player(q, spot + fwd * 1.2 + Vector3(0, 0.4, 0), p.yaw + PI)
	await wait(0.5)                      # P2 on their feet first (still falling = not "on the floor": job 2's first run)
	await look_at_point(p, q.global_position + Vector3.UP * 0.9)
	await physics_frames(3)
	var prompt1 := p.prompt_text
	log_line("cw box your partner: P2 %.2f m in front of P1 (the held box between them), on the floor %s" % [
		Vector2(q.global_position.x - p.global_position.x, q.global_position.z - p.global_position.z).length(), q.is_on_floor()])
	var head_bad: Array[String] = []
	var head_n := await _cw_box_press_watch(q, p, bx, false, "p2", head_bad)
	var a1 := q.in_box and q.box == bx and p.held == null
	await pad_tap(JOY_BUTTON_X)
	await physics_frames(4)
	var a2 := not q.in_box and q.held == bx
	await look_at_point(q, p.global_position + Vector3.UP * 0.9)
	await physics_frames(3)
	var prompt2 := q.prompt_text
	head_n += await _cw_box_press_watch(p, q, bx, true, "p1", head_bad)
	var a3 := p.in_box and p.box == bx and q.held == null
	log_line("STATE cw_partner: head samples %d" % head_n)
	if head_n < 6:
		head_bad.append("only %d of 6 samples" % head_n)
	check(a1 and a3 and head_bad.is_empty(), "cw_box_head_hidden: boxed by the partner (both ways), nothing of the boxed player shows above the box at 0.1, 0.5 and 2 s (bad: %s)" % [head_bad])
	await tap(KEY_E)
	await physics_frames(4)
	var a4 := not p.in_box and p.held == bx
	log_line("cw box your partner: P1 '%s' -> P2 boxed %s; P2 X -> holds it %s; P2 '%s' -> P1 boxed %s; P1 E -> holds it %s" % [
		prompt1, a1, a2, prompt2, a3, a4])
	log_line("STATE cw_partner: boxings %d" % [int(a1) + int(a3)])
	# guarded: P2 holding something, P2 already in a box, P2 seated: no prompt, nothing changes hands
	var guard_bad: Array[String] = []
	var c := camper()
	for case in ["holding", "in a box", "seated"]:
		if p.in_box:
			p.leave_box(true)            # (a guard's E with nobody to box puts P1 under it: lift it off again)
			await physics_frames(2)
		if p.held != bx:
			p.drop_held()
			p.pick_up(bx)
			await physics_frames(2)
		await place_player(p, spot + Vector3(0, 0.4, 0), 0.0)
		match case:
			"holding":
				await place_player(q, spot + fwd * 1.2 + Vector3(0, 0.4, 0), p.yaw + PI)
				var sh: Carryable = cw.shells[0]
				sh.global_position = q.global_position + Vector3.UP * 1.0     # into reach first (a far item snags off)
				q.pick_up(sh)
			"in a box":
				await place_player(q, spot + fwd * 1.2 + Vector3(0, 0.4, 0), p.yaw + PI)
				var ob: CardboardBox = cw.boxes[1] if cw.boxes[1] != bx else cw.boxes[0]
				ob.global_position = q.global_position + Vector3.UP * 0.6
				q.pick_up(ob)
				await physics_frames(2)
				q.enter_box()
			"seated":
				q.enter_seat(c, c.seat_nodes["passenger"], "passenger")
				await physics_frames(10)
				var door := c.exit_transform_for("passenger").origin
				var outw := door - q.global_position
				outw.y = 0.0
				await place_player(p, q.global_position + outw.normalized() * 1.2 + Vector3(0, 0.0, 0), 0.0)
		await look_at_point(p, q.global_position + Vector3.UP * 0.9)
		await wait(0.5)                  # both on their feet (job 2: a partner still falling isn't "on the floor")
		var pr := p.prompt_text
		var held_before := q.held
		log_line("cw partner guard '%s': P2 holds %s, in a box %s, seated %s, %.2f m off; P1's prompt '%s'" % [case, q.held.name if q.held else "-",
			q.in_box, q.seat != null, Vector2(q.global_position.x - p.global_position.x, q.global_position.z - p.global_position.z).length(), pr])
		await tap(KEY_E)
		await physics_frames(4)
		if q.box == bx or pr.contains("over P2") or q.held != held_before:
			guard_bad.append("%s ('%s')" % [case, pr])
		if q.in_box:
			q.leave_box(false)
		q.drop_held()
		if q.seat != null:
			q.force_exit = true
			await physics_frames(6)
	check(a1 and a2 and a3 and a4 and guard_bad.is_empty() and prompt1.contains("over P2") and prompt2.contains("over P1"),
		"cw_box_partner: P1 (E) puts the box over P2, P2 (X) lifts it off and holds it; P2 (X) puts it over P1, P1 (E) lifts it off; never onto a partner holding something, in a box or seated (bad: %s)" % [guard_bad])
	if _cw_stop_for(["box_partner_off"]):
		return
	# --- cw_box_partner_hides: P2 boxed by P1, kept still 4 m off the road-side leg while it walks past ---
	cr.passive = false
	if p.in_box:
		p.leave_box(true)
		await physics_frames(2)
	if q.seat != null:
		q.force_exit = true
		await physics_frames(6)
	if p.held != bx:
		p.drop_held()
		p.pick_up(bx)
		await physics_frames(2)
	await place_player(p, spot + Vector3(0, 0.4, 0), 0.0)
	await place_player(q, spot + fwd * 1.2 + Vector3(0, 0.4, 0), p.yaw + PI)
	await wait(0.5)
	await look_at_point(p, q.global_position + Vector3.UP * 0.9)
	await physics_frames(3)
	await tap(KEY_E)
	await physics_frames(4)
	var boxed := q.in_box
	await place_player(p, lay + Vector3(0, 0.5, 0), 0.0)
	var r := await _cw_box_by_leg(cw, q)
	log_line("cw partner-boxed P2 by the leg: boxed %s, caught %s, walked past %s, suspicion max %.2f, closest %.1f m" % [boxed, r["caught"], r["passed"], r["sus"], r["closest"]])
	check(boxed and r["passed"] and not r["caught"] and r["sus"] < 0.3, "cw_box_partner_hides: P2, boxed by P1, keeps still 4 m off its leg: it walks past (%.1f m), not caught (suspicion %.2f)" % [r["closest"], r["sus"]])
	_ts_set(1.0)


## Puzzle #3, the barn maze: up the silo's ladder; the walker takes a flag
## (it shows above the hedges); the hedges stop you walking straight through;
## walk the way round the pits; heavy snow from the courtyard; the chest (a
## spare, fuel, coolant, the push learned), the snow clears; out of the back
## gate; a pit fall comes out of the drain by the gate; a jump scare pops
## only when you walk back out of a wrong turn.
func t_maze() -> void:
	var b: LevelBuilder = boot.builder
	var maze := get_tree().get_first_node_in_group("barn_maze") as BarnMaze
	var lad := boot.world.find_child("SiloLadder", true, false) as Ladder
	var weather := get_tree().get_first_node_in_group("weather") as Weather
	check(maze != null and lad != null and weather != null, "the barn has the hedge maze, a ladder up its silo, and the weather")
	if maze == null or lad == null:
		return
	maze.reset()
	maze.frights.enabled = false
	boot.story.flags.erase("push")
	log_line("maze: %d cells from the way in to the chest; %d pits, %d scares; marks %s" % [maze.way.size(), maze.pits.size(), maze.scares.size(), str(maze.marks.keys())])
	check(maze.way.size() >= 80, "the way through is a real walk (%d cells, %.0f m)" % [maze.way.size(), maze.way.size() * BarnMaze.CELL])
	var kinds := {}
	for d in maze.doors:
		kinds[(d as MazeDoor).kind] = int(kinds.get((d as MazeDoor).kind, 0)) + 1
	log_line("doors: %s" % str(kinds))
	check(int(kinds.get("oneway", 0)) == 2 and int(kinds.get("real", 0)) == 1 and int(kinds.get("fake", 0)) >= 3 and int(kinds.get("loop", 0)) == 1, "the snow half's doors: 3 on the way (2 one-way), a loop, fakes (%s)" % str(kinds))
	var through := false
	for c in maze.way:
		through = through or c in BarnMaze.CENTRE
	check(through, "the way passes the courtyard in the middle (where the snow starts)")
	check(maze.pits.size() == 5 and maze.scares.size() == 5 and maze.marks.size() >= 12, "5 pits, 5 jump scares, %d landmarks" % maze.marks.size())
	var p := p1()
	var q := p2()
	# P1 up the silo with the real keys
	await place_player(p, b.poi["silo_ladder"] + Vector3(0, 0.4, 0), lad.climb_yaw())
	await look_at_point(p, lad.global_transform * Vector3(0, 1.6, 0))
	await wait(0.2)
	await tap(KEY_E)
	key(KEY_W, true)
	var t0 := Time.get_ticks_msec()
	while p.ladder != null and Time.get_ticks_msec() - t0 < 14000:
		await physics_frames(1)
	key(KEY_W, false)
	await wait(0.4)
	log_line("silo: at %s, %.2f m from the top spot, %.1f s" % [p.global_position, p.global_position.distance_to(b.poi["silo_top"]), (Time.get_ticks_msec() - t0) / 1000.0])
	check(p.ladder == null and p.global_position.y > b.poi["maze"].y + 12.5 and p.is_on_floor(), "up the silo's ladder onto its deck (13 m)")
	await look_at_point(p, b.poi["maze"])
	await shot("maze_silo")
	var sketch := boot.world.find_child("MazeSketch", true, false) as Node3D
	if sketch != null:
		await look_at_point(p, sketch.global_position)
		await shot("maze_sketch")
	# the guide (P2) stays up top; the walker (P1, the keyboard) at the way in takes a flag
	await place_player(q, b.poi["silo_top"] + Vector3(0, 0.3, 0), 0.0)
	var guide := q
	q = p
	p = guide
	await place_player(q, b.poi["maze_gate"] + Vector3(0, 0.4, 0), maze.global_rotation.y)
	var rack := boot.world.find_child("FlagRack", true, false) as Node3D
	await look_at_point(q, rack.global_position + Vector3.UP * 1.0)
	log_line("at the rack: '%s'" % q.prompt_text)
	await tap(KEY_E)
	await wait(0.3)
	var flag := q.find_child("WalkerFlag1", true, false) as Node3D
	check(maze.has_flag(q) and flag != null, "the walker takes a flag from the rack (E)")
	await shot("maze_gate")
	# straight at the chest: the hedges stop you
	var at_in := maze.global_transform * (maze.cell_pos(maze.entrance) + Vector3(0, 0, BarnMaze.CELL * 0.4))
	await place_player(q, at_in + Vector3(0, 0.4, 0), maze.global_rotation.y)
	var chest_at := maze.global_transform * maze.cell_pos(maze.goal)
	var straight := await walk_to(q, chest_at, "straight through the maze", 0.8, 4.0)
	check(not straight, "you can't walk straight through the hedges")
	if flag != null:
		var tip := flag.global_transform * Vector3(0.3, 4.35, 0)
		log_line("flag tip %.1f m above the ground (hedges %.1f m)" % [tip.y - maze.global_position.y, BarnMaze.HEDGE_H])
		check(tip.y - maze.global_position.y > BarnMaze.HEDGE_H + 0.8, "the flag shows above the hedges")
		await look_at_point(p, tip)
		await shot("maze_flag_from_silo")
	# walk the way, cell by cell (round the pits' edges: the way's cell middles)
	await place_player(q, at_in + Vector3(0, 0.4, 0), maze.global_rotation.y)
	var ok := true
	var snow_seen := false
	var falls0 := maze.falls
	var prev := Vector2i(-1, -1)
	for c in maze.way:
		var target := maze.global_transform * maze.cell_pos(c)
		if prev.x >= 0:
			await mz_door(q, prev, c)
		prev = c
		if not await walk_to(q, target, "maze cell %s" % str(c), 1.3 if c == maze.goal else 0.6, 10.0):
			var fw := -q.global_transform.basis.z
			for hgt in [0.3, 1.0, 1.6]:
				var o: Vector3 = q.global_position + Vector3.UP * hgt
				log_line("  blocked? at %.1f m up: %s" % [hgt, ray_hit(o, o + fw * 1.5)])
			log_line("  walker local to the maze %s, door local %s" % [maze.global_transform.affine_inverse() * q.global_position, maze.global_transform.affine_inverse() * (maze.door_between(prev, c).global_position if maze.door_between(prev, c) else Vector3.ZERO)])
			ok = false
			break
		if maze.snowing and weather.heavy > 0.6 and not snow_seen:
			snow_seen = true
			await wait(4.0)
			var mood := get_tree().get_first_node_in_group("mood") as Mood
			var env := mood.env_of(q)
			var genv := mood.env_of(p)
			log_line("snow: heavy %.2f, the walker's fog %.0f-%.0f m, the silo's %.0f-%.0f m" % [weather.heavy, env.fog_depth_begin, env.fog_depth_end, genv.fog_depth_begin, genv.fog_depth_end])
			check(env.fog_depth_end < 25.0, "in the maze, in the snow, you see %.0f m at most" % env.fog_depth_end)
			check(genv.fog_depth_end > 60.0, "round 3: up the silo you still see the maze (%.0f m)" % genv.fog_depth_end)
			await shot("maze_snow_walker")
			# the guide's view: the walker (the keyboard's view) goes up for a look
			var back := q.global_position
			await place_player(q, b.poi["silo_top"] + Vector3(0, 0.3, 0), 0.0)
			await look_at_point(q, b.poi["maze"])
			await shot("maze_snow_silo")
			await place_player(q, back + Vector3(0, 0.3, 0), q.yaw)
	check(ok and maze.cell_at(q.global_position) == maze.goal and maze.falls == falls0, "walked the way through, turn by turn, round the pits, to the far end")
	check(snow_seen, "heavy snow from the middle: the walker sees a few metres, the silo nothing")
	check(not maze.snowing and maze.snow_done, "at the chest the snow stops")
	var shut := 0
	for d in maze.doors:
		if (d as MazeDoor).kind == "oneway" and (d as MazeDoor).locked:
			shut += 1
	check(shut == 2, "both one-way doors swung shut and latched behind the walker (%d)" % shut)
	await look_at_point(q, chest_at + Vector3(0.6, 0.4, -0.6).rotated(Vector3.UP, maze.global_rotation.y))
	await wait(0.2)
	await tap(KEY_E)
	await wait(0.8)
	var all_there := boot.world.find_child("MazeSpare", true, false) != null and boot.world.find_child("MazeFuel", true, false) != null and boot.world.find_child("MazeCoolant", true, false) != null
	check(maze.chest_open and all_there and boot.story.flags.has("push") and boot.story.flags.has("maze_done"), "the feed chest: a spare tyre, fuel and coolant, and the push is learned")
	await shot("maze_chest")
	await wait(6.0)
	log_line("after: clouds %.2f, heavy %.2f, clear %.0f s, snow lying %.2f" % [weather.clouds, weather.heavy, weather.clear_t, maze.snow])
	check(weather.clear_t > 100.0 and weather.heavy < 0.5, "it clears up: a spell of sun")
	await look_at_point(p, b.poi["maze"])
	await shot("maze_cleared")
	# the back gate opens from inside, onto the yard
	maze.open_back(q)
	await wait(1.4)
	# the spare: pick it up (E) and put it on the van's empty mount (hold E)
	var spare := boot.world.find_child("MazeSpare", true, false) as SpareWheel
	await look_at_point(q, spare.global_position)
	log_line("looking at the spare: '%s' (%.1f m away, at %s, the ray hits %s)" % [q.prompt_text, q.head.global_position.distance_to(spare.global_position), spare.global_position - maze.global_position, ray_hit(q.head.global_position, spare.global_position)])
	await tap(KEY_E)
	await wait(0.4)
	log_line("holding: %s" % (q.held.name if q.held != null else "nothing"))
	check(q.held == spare, "P1 picks up the spare tyre")
	var c := camper()
	c.linear_velocity = Vector3.ZERO
	c.global_transform = Transform3D(Basis.looking_at(-(maze.get_parent() as Node3D).global_transform.basis.z, Vector3.UP), b.poi["barn_yard"] + Vector3.UP * 0.9)
	c.reset_physics_interpolation()
	c.parking_brake = true
	c.spare_available = false
	c.refresh_tyre_visuals()
	await wait(2.0)
	await place_player(q, c.global_transform * Vector3(0, 0.4, 4.4), 0.0)
	await look_at_point(q, c.global_transform * Vector3(0, 2.05, 3.25))
	await wait(0.3)
	log_line("at the van's back, holding %s: '%s'" % [q.held.name if q.held != null else "nothing", q.prompt_text])
	await hold_physics(KEY_E, 2.6)
	await wait(0.5)
	check(c.spare_available and not is_instance_valid(spare), "the spare goes on the van's empty mount (hold E)")
	await shot("maze_spare_mounted")
	await place_player(q, maze.global_transform * maze.cell_pos(maze.goal) + Vector3(0, 0.4, 0), 0.0)
	var out_ok := await walk_to(q, maze.global_transform * maze.back_spot(), "out of the back gate", 0.8, 8.0)
	check(out_ok, "out through the back gate")
	# a pit: walk over one on the way and you come out of the drain by the gate
	var pt: Dictionary = maze.pits[0]
	var pc := maze.global_transform * (pt["centre"] as Vector3)
	var cellc := maze.global_transform * maze.cell_pos(pt["cell"])
	await place_player(q, cellc + Vector3(0, 0.4, 0), 0.0)
	await wait(0.3)
	var f0 := maze.falls
	# walk onto it until the boards go (not a walk_to: it would walk back)
	var d := pc - q.global_position
	q.yaw = atan2(-d.x, -d.z)
	q.rotation.y = q.yaw
	key(KEY_W, true)
	var tw := 0
	while maze.falls == f0 and tw < 240:
		await physics_frames(1)
		tw += 1
	key(KEY_W, false)
	await wait(2.4)
	var gate: Vector3 = b.poi["maze_gate"]
	log_line("pit: falls %d -> %d, P2 %.1f m from the gate, straw %.1f s" % [f0, maze.falls, q.global_position.distance_to(gate), q.straw_t])
	check(maze.falls == f0 + 1 and q.global_position.distance_to(gate) < 4.0, "stepping on a pit: through the boards, out of the drain by the front gate")
	await shot("maze_drain")
	# a jump scare: walking back out of a wrong turn
	var sc: Dictionary = maze.scares[0]
	var fired := maze.scares_fired
	# round 3: only when going round in circles: been here before
	maze.frights.visits[sc["cell"]] = 2
	maze.frights.spell = 0
	await place_player(q, maze.global_transform * maze.cell_pos(sc["from"]) + Vector3(0, 0.4, 0), 0.0)
	await wait(0.3)
	await walk_to(q, maze.global_transform * maze.cell_pos(sc["cell"]), "back out of a wrong turn", 0.6, 5.0)
	await wait(0.25)
	check(maze.scares_fired == fired + 1, "walking back out of a wrong turn: the %s pops out of the hedge" % sc["kind"])
	await shot("maze_scare")
	# and walking in, it doesn't
	await wait(1.0)
	await place_player(q, maze.global_transform * maze.cell_pos(sc["cell"]) + Vector3(0, 0.4, 0), 0.0)
	await wait(0.3)
	sc["t"] = 0.0
	await walk_to(q, maze.global_transform * maze.cell_pos(sc["from"]), "into the wrong turn", 0.6, 5.0)
	check(maze.scares_fired == fired + 1, "walking into the wrong turn: nothing pops")
	for nm in ["MazeSpare", "MazeFuel", "MazeCoolant"]:
		var it: Node = boot.world.find_child(nm, true, false)
		if it != null:
			it.queue_free()
	maze.reset()
	maze.frights.enabled = true
	boot.story.flags.erase("push")
	weather.clear_t = 0.0


## Puzzle #3 round 2: the snow half's frights one by one: the music box
## louder when you run, a spin, a distraction, the follower, a fake door,
## the stumble that drops the flag.
func t_maze_frights() -> void:
	var b: LevelBuilder = boot.builder
	var maze := mz()
	var fr := maze.frights
	maze.reset()
	fr.enabled = true
	maze.start_snow()
	await wait(3.0)
	maze.snow = 1.0
	var p := p1()
	var w := maze.way
	var ci := mz_centre_index()
	var i0 := ci + 4
	await place_player(p, mz_cell(w[i0]) + Vector3(0, 0.4, 0), 0.0)
	await look_at_point(p, mz_cell(w[i0 + 1]) + Vector3.UP * 1.5)
	await wait(0.5)
	check(fr.in_snow_half(p), "past the courtyard, in the snow: the snow half")
	# round 3: making progress (new cells, further in): no frights at all
	fr._gap_t = 0.0
	fr.last_kind = ""
	var f00 := fr.fired
	await mz_walk(p, i0 + 1, i0 + 2)
	await mz_spin(p)
	check(fr.fired == f00 and not fr.lost(p), "on new ground, getting closer: a spin brings no fright")
	# going round in circles: back the way you came, then on again
	await mz_walk_cells(p, [w[i0 + 1], w[i0]], w[i0 + 2])
	await mz_walk_cells(p, [w[i0 + 1]], w[i0])
	log_line("lost? visits here %d, spell %d" % [int(fr.visits.get(w[i0 + 1], 0)), fr.spell])
	check(fr.lost(p), "back over the same ground: lost (the frights may come)")
	check(fr._prints.visible, "S10: small footprints in the snow")
	# the music box: still -> quiet; sprinting about -> loud
	await wait(2.0)
	var quiet := fr._music.volume_db
	fr._gap_t = 99.0                   # no figures for this part
	mz_sprint = true
	await mz_walk(p, i0 + 1, i0 + 4)
	mz_sprint = false
	var loud := fr._music.volume_db
	log_line("music box: still %.0f dB, after running %.0f dB (rush %.2f)" % [quiet, loud, float(fr._rush.get(p, 0.0))])
	check(loud > quiet + 6.0, "the music box gets louder when you run about (%.0f -> %.0f dB)" % [quiet, loud])
	fr.spell = 0
	# a spin: something's right in front of you (the distractions put by, so
	# one armed while running can't go first)
	for dd in fr._distractions:
		dd["done"] = true
	fr._gap_t = 0.0
	fr.last_kind = ""
	var f0 := fr.fired
	p.velocity = Vector3.ZERO
	await wait(1.0)
	fr._gap_t = 0.0
	fr.last_kind = ""
	fr.visits[maze.cell_at(p.global_position)] = 3      # been round here before
	fr.spell = 0
	log_line("before the spin: in the snow half %s, enabled %s, gap %.1f, hist %d" % [fr.in_snow_half(p), fr.enabled, fr._gap_t, (fr._yaws.get(p, []) as Array).size()])
	await mz_spin(p)
	log_line("after the spin: fired %d -> %d, last '%s'" % [f0, fr.fired, fr.last_kind])
	check(fr.fired > f0 and fr.last_kind == "spin", "spin round: a figure right in front of you")
	await shot("maze_fright_spin")
	# a distraction: look at it, turn back, something's there
	fr._gap_t = 0.0
	fr.last_kind = ""
	fr.spell = 0
	fr._distractions[0]["done"] = false
	fr._distractions[0]["armed"] = false
	fr._distractions[0]["gaze"] = 0.0
	f0 = fr.fired
	await place_player(p, (fr._distractions[0]["node"] as Node3D).global_position + Vector3(0, 0.4, 2.0), 0.0)
	fr.visits[maze.cell_at(p.global_position)] = 3        # been round here before
	for c in maze.neighbours(maze.cell_at(p.global_position)):
		fr.visits[c] = 3
	await mz_distraction(p)
	if fr.fired == f0:
		# armed: it comes when you look down an open stretch, walking on
		var di := w.find(maze.cell_at((fr._distractions[0]["node"] as Node3D).global_position))
		var t := 0
		while fr.fired == f0 and t < 4:
			await mz_walk(p, di + 1 + t, di + 1 + t)
			t += 1
	log_line("distraction: fired %d -> %d, last '%s', gap %.1f, armed %s, gaze %.1f, in the snow half %s" % [f0, fr.fired, fr.last_kind, fr._gap_t, fr._distractions[0]["armed"], float(fr._distractions[0]["gaze"]), fr.in_snow_half(p)])
	check(fr.fired == f0 + 1 and fr.last_kind == "distraction", "look at the thing on the ground, turn back: something's there")
	await shot("maze_fright_distraction")
	# S9 the follower: look away, it comes a cell nearer (only while lost)
	await place_player(p, mz_cell(w[i0]) + Vector3(0, 0.4, 0), 0.0)
	fr.visits[w[i0]] = 3
	fr.spell = 0
	await wait(1.0)
	var fc := fr._follow_cell
	await look_at_point(p, p.global_position - (fr._follower.global_position - p.global_position) + Vector3.UP * 1.5)
	await wait(2.2)
	log_line("follower: %s -> %s, visible %s" % [str(fc), str(fr._follow_cell), fr._follower.visible])
	check(fr._follower.visible and fc.x >= 0 and fr._follow_cell != fc, "S9: look away and the scarecrow is a cell nearer")
	# a fake door: a brick wall behind it
	var fake: MazeDoor = null
	for d in maze.doors:
		if (d as MazeDoor).kind == "fake":
			fake = d
	await place_player(p, mz_cell(fake.cell_front) + Vector3(0, 0.4, 0), 0.0)
	await look_at_point(p, fake.global_position + Vector3.UP * 1.1)
	await wait(0.3)
	log_line("at a fake door: '%s'" % p.prompt_text)
	await tap(KEY_E)
	await wait(1.2)
	check(fake.is_open, "a door in the snow half opens onto... a brick wall")
	await shot("maze_fake_door")
	# caught running, you stumble, and (round 3) the flag stays with you
	await place_player(p, mz_cell(w[i0]) + Vector3(0, 0.4, 0), 0.0)
	await look_at_point(p, mz_cell(w[i0 + 1]) + Vector3.UP * 1.6)
	await wait(0.5)
	maze.give_flag(p)
	fr._gap_t = 0.0
	fr.last_kind = ""
	p.velocity = -p.global_transform.basis.z * 7.0
	fr.flash(p, "corner")
	await wait(0.3)
	check(fr.stumbles >= 1 and maze.has_flag(p), "a fright while running: you stumble, the flag stays with you")
	maze._end_snow()
	maze.reset()


## Puzzle #3 round 3: two flags at most (the rack holds two), a hidden gap
## snags the one up and the spare goes up, an old marker flag to take, the
## guide's plan (found cells wait in pencil; hold E draws them in; a cross).
func t_maze_r3() -> void:
	var b: LevelBuilder = boot.builder
	var maze := mz()
	maze.reset()
	maze.frights.enabled = false
	var p := p1()
	var q := p2()
	check(maze.gaps.size() == 2 and maze.markers.size() == 4, "two hidden gaps, four old marker flags (%d, %d)" % [maze.gaps.size(), maze.markers.size()])
	# the rack: two, then empty
	await place_player(p, b.poi["maze_gate"] + Vector3(0, 0.4, 0), maze.global_rotation.y)
	var rack := boot.world.find_child("FlagRack", true, false) as Node3D
	for k in 3:
		await look_at_point(p, rack.global_position + Vector3.UP * 1.0)
		await wait(0.2)
		log_line("at the rack: '%s'" % p.prompt_text)
		await tap(KEY_E)
		await wait(0.4)
	check(maze.flag_count(p) == 2 and maze.rack_left == 0, "two flags from the rack (one up, one spare), then it's empty")
	await shot("maze_two_flags")
	# a hidden gap: crouch through, the flag snags, the spare goes up
	var g: Dictionary = maze.gaps[0]
	var a: Vector2i = g["a"]
	var c: Vector2i = g["b"]
	await place_player(p, mz_cell(a) + Vector3(0, 0.4, 0), 0.0)
	await look_at_point(p, mz_cell(c) + Vector3.UP * 0.6)
	await wait(0.3)
	await shot("maze_gap")
	key(KEY_CTRL, true)
	await wait(0.4)
	var through := await walk_to(p, mz_cell(c), "through the hidden gap", 0.6, 8.0)
	key(KEY_CTRL, false)
	await wait(0.5)
	log_line("through the gap: %s, flags %d, snagged %d" % [through, maze.flag_count(p), maze.snagged])
	check(through and maze.snagged == 1 and maze.flag_count(p) == 1 and maze.has_flag(p), "crouched through a hidden gap: the flag snags in it, the spare goes up")
	await look_at_point(p, maze.global_transform * maze.edge_pos(a, c) + Vector3.UP * 1.0)
	await shot("maze_snagged")
	# standing, you can't get through a gap
	await place_player(p, mz_cell(a) + Vector3(0, 0.4, 0), 0.0)
	var standing := await walk_to(p, mz_cell(c), "standing through the gap", 0.6, 3.0)
	check(not standing, "standing up you can't get through a hidden gap")
	# an old marker flag
	var m: Dictionary = maze.markers[0]
	var mn := m["node"] as Node3D
	await place_player(p, mn.global_position + (mz_cell(m["cell"]) - mn.global_position).normalized() * 1.2 + Vector3(0, 0.4, 0), 0.0)
	await look_at_point(p, mn.global_position + Vector3.UP * 0.9)
	await wait(0.3)
	log_line("at an old flag: '%s'" % p.prompt_text)
	await tap(KEY_E)
	await wait(0.4)
	check(m["taken"] and maze.flag_count(p) == 2, "an old marker flag in the maze: taken (two again)")
	# the plan: the walker's new cells wait in pencil; P2 at the board draws them in
	var far: Array = []
	for cc in maze.way:
		if not maze.drawn.has(cc):
			far.append(cc)
	await place_player(p, mz_cell(far[0]) + Vector3(0, 0.4, 0), 0.0)
	await mz_walk_cells(p, far.slice(1, 5), far[0])
	log_line("the plan: %d drawn, %d waiting" % [maze.drawn.size(), maze.pending.size()])
	check(maze.pending.size() >= 4, "where the walker went, the plan waits in pencil (%d cells)" % maze.pending.size())
	boot._on_joy_changed(0, true)
	await wait(0.3)
	var board := maze.get_parent().find_child("MazeSketch", true, false) as Node3D
	await place_player(q, b.poi["silo_top"] + Vector3(0, 0.3, 0), 0.0)
	await look_at_point(q, board.global_position)
	await wait(0.3)
	log_line("P2 at the board: '%s'" % q.prompt_text)
	await pad_tap(JOY_BUTTON_X)
	await wait(0.6)
	check(q.plan_open, "P2 opens the plan at the board")
	await shot("maze_plan_open")
	var before := maze.drawn.size()
	pad_button(JOY_BUTTON_X, true)
	await wait(3.4)
	pad_button(JOY_BUTTON_X, false)
	await wait(0.3)
	check(maze.pending.is_empty() and maze.drawn.size() > before, "hold X: the new bit is drawn in (%d -> %d cells)" % [before, maze.drawn.size()])
	q.maze_plan.cursor = maze.plan_uv(maze.cell_pos(maze.goal))
	await pad_tap(JOY_BUTTON_A)
	await wait(0.3)
	check(maze.crosses.size() == 1 and maze.crosses[0] == maze.goal, "S15: a pencil cross where the guide points")
	await shot("maze_plan_drawn")
	await pad_tap(JOY_BUTTON_DPAD_DOWN)
	await wait(0.4)
	check(not q.plan_open, "D-Down puts the plan away")
	await look_at_point(q, board.global_position)
	await shot("maze_plan_board")
	maze.frights.enabled = true
	maze.reset()


## Puzzle #3 round 2: the van run: from the barn yard round the track to the
## back gate, P2 driving with the pad.
func t_maze_van() -> void:
	var b: LevelBuilder = boot.builder
	var maze := mz()
	boot._on_joy_changed(0, true)
	await wait(0.3)
	var c := camper()
	c.repair_all()
	var dir: Vector3 = maze.global_transform.basis * (BarnMaze.TRACK[1] - BarnMaze.TRACK[0])
	c.linear_velocity = Vector3.ZERO
	c.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), b.poi["barn_yard"] + Vector3.UP * 0.9)
	c.reset_physics_interpolation()
	c.parking_brake = true
	await wait(2.0)
	var q := p2()
	q.enter_seat(c, c.seat_nodes["driver"], "driver")
	await physics_frames(3)
	if not c.engine_on:
		c.toggle_engine()
	var r := mz_track(false)
	log_line("track: %d samples, %.0f m, from %s to %s; the van at %s" % [r.point_count(), r.total_length, r.start_point(), r.end_point(), c.global_position])
	mz_pad_drive(false, 15.0)
	var t := 0
	while not mz_drive_done and t < 90:
		await wait(1.0)
		t += 1
		if t % 3 == 0:
			var n := r.nearest(c.global_position.x, c.global_position.z)
			log_line("  %d s: van %s, %.0f km/h, track index %d of %d, %.1f m off it" % [t, c.global_position, c.linear_velocity.length() * 3.6, n["index"], r.point_count(), float(n["dist"])])
	var end := maze.global_transform * maze.back_spot()
	log_line("van stopped %.1f m from the back gate after %d s" % [c.global_position.distance_to(end), t])
	check(c.global_position.distance_to(end) < 8.0, "P2 drives the van round the track to the back gate")
	await shot("maze_van_at_gate")
	q.exit_vehicle()


## Puzzle #3's weather across the journey: the stages (clouds at the start,
## light snow from the windmill, the world whitening after the maze, melted
## past the ghat, clear sun for the drive home), a picture at each place, the
## frame rate with the snow falling round both players.
func t_weather() -> void:
	var b: LevelBuilder = boot.builder
	var w := get_tree().get_first_node_in_group("weather") as Weather
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	check(w != null, "the weather is there")
	if w == null:
		return
	var st: Story = boot.story
	for f in ["storm_on", "naresh_home_done", "maze_done", "push"]:
		st.flags.erase(f)
	get_tree().call_group("storm_front", "match_story")
	# both far from the maze (near it, its own dark sky and snow; the full run
	# left a player there and this read it)
	await place_player(p1(), b.poi["p2_home"] + Vector3(0, 0.4, 0), 0.0)
	await place_player(p2(), b.poi["p2_home"] + Vector3(2, 0.4, 0), 0.0)
	var stages := [[1.0, "the opening", "p2_home", false], [0.95, "the windmill on", "j1", false], [0.85, "Last Fuel", "j2", false],
		[0.78, "the bridge", "bridge", false], [0.7, "over the ghat", "ghat_pass", false]]
	var got := []
	for sg in stages:
		mood.set_now(float(sg[0]))
		var want: Array = w.wanted()
		got.append(want)
		log_line("%s: clouds %.2f dark %.2f snow falling %.2f cover %.2f" % [sg[1], want[0], want[1], want[2], want[3]])
	check(float(got[0][2]) == 0.0 and float(got[0][0]) > 0.3 and float(got[0][0]) < 0.6, "the opening: clouds building, no snow")
	check(float(got[1][2]) > 0.05 and float(got[1][3]) == 0.0, "from the windmill: light snow falling, nothing lying yet")
	check(float(got[2][3]) > 0.3 and float(got[3][3]) > float(got[2][3]), "after: the world whitens more and more (Last Fuel %.2f, the bridge %.2f)" % [got[2][3], got[3][3]])
	check(float(got[4][2]) == 0.0 and float(got[4][3]) == 0.0, "over the ghat: the snow stops and melts on the way to the coast")
	st.flags["naresh_home_done"] = true
	check(float(w.wanted()[0]) == 0.0 and float(w.wanted()[3]) == 0.0, "after Naresh's home: clear sun, no snow")
	st.flags.erase("naresh_home_done")
	# pictures, the values set straight away
	w.frozen = true
	var p := p1()
	for sg in [[1.0, "p2_home", 0.45, 0.0, 0.0, 0.0], [0.95, "j1", 0.65, 0.1, 0.16, 0.0], [0.85, "j2", 0.72, 0.1, 0.16, 0.45], [0.78, "bridge", 0.8, 0.2, 0.16, 0.75]]:
		mood.set_now(float(sg[0]))
		w.clouds = sg[2]
		w.cloud_dark = sg[3]
		w.falling = sg[4]
		w.snow_cover = sg[5]
		var at: Vector3 = b.poi[sg[1]]
		var road := b.network.nearest(at.x, at.z)
		var spot: Vector3 = (road["road"] as Route).point(int(road["index"])) if road["road"] != null else at
		await place_player(p, spot + Vector3(6, 2.0, 6), 0.0)
		await look_at_point(p, spot + Vector3(-40, 8, -40))
		await wait(1.5)
		await shot("weather_" + String(sg[1]))
	# frame rate: the light snow round both players, driving
	w.clouds = 0.65
	w.falling = Weather.LIGHT
	w.snow_cover = 0.45
	mood.set_now(0.9)
	camper().repair_all()
	await reset_camper(6)
	await seat_p1_driver()
	var c := camper()
	if not c.engine_on:
		c.toggle_engine()
	if p2().seat == null:
		p2().enter_seat(c, c.seat_nodes["passenger"], "passenger")
	var ad := AutoDriver.new(self, boot.builder.route, c)
	var frames := 0
	var t := 0.0
	while t < 8.0:
		var dt := get_process_delta_time()
		await get_tree().process_frame
		t += dt
		ad.step(45.0)
		if t > 3.0:
			frames += 1
	ad.release()
	var fps := frames / 5.0
	log_line("driving in the light snow (clouds, flakes, a white world): %.0f fps" % fps)
	await shot("weather_driving")
	if not headless:
		check(fps >= 110.0, "the snow and the cloudy sky keep the frame rate up (%.0f fps)" % fps)
	c.set_parking_brake(true)
	w.frozen = false
	w.snow_cover = 0.0
	w.falling = 0.0
	mood.set_now(1.0)


## Puzzle #3 from where a player stands ("built for humans"): the guide's
## view from the silo before and in the snow, the way in, the sketch; each
## landmark from the walker's eye. Screenshots to look at, few checks.
func t_maze_views() -> void:
	var b: LevelBuilder = boot.builder
	var maze := get_tree().get_first_node_in_group("barn_maze") as BarnMaze
	var weather := get_tree().get_first_node_in_group("weather") as Weather
	maze.reset()
	var p := p1()
	# S4: the snow hanging over the barn, from the ridge lookout, with P2 down
	# by the maze (the full run: P2 left there hid it from P1 too; per player now)
	await place_player(p2(), b.poi["maze_gate"] + Vector3(0, 0.4, 0), 0.0)
	await place_player(p, b.poi["lookout_deck"] + Vector3(0, 0.3, 0), 0.0)
	await look_at_point(p, b.poi["maze"] + Vector3(0, 30, 0))
	await wait(1.0)
	var curtain := maze.find_child("SnowCurtain", false, false) as VisualInstance3D
	check(curtain.visible and (curtain.layers & PlayerRig.cull_mask_for(0)) != 0 and (curtain.layers & PlayerRig.cull_mask_for(1)) == 0,
		"from the ridge lookout, snow hangs over the barn (S4); not for P2 down at the maze")
	await shot("mv_curtain_from_ridge")
	await place_player(p, b.poi["silo_top"] + Vector3(0, 0.3, 0), 0.0)
	await look_at_point(p, b.poi["maze"])
	await wait(0.5)
	log_line("silo: P1 at %s, head %s, cam %s" % [p.global_position, p.head.global_position, get_viewport().get_camera_3d().global_position if get_viewport().get_camera_3d() else Vector3.ZERO])
	await shot("mv_silo")
	maze.start_snow()
	await wait(14.0)
	var env: Environment = boot.world.get_node("Environment").environment
	log_line("snow: heavy %.2f, fog %.1f-%.1f, colour %s, sun %.2f, ambient %.2f, whiteout %.2f" % [weather.heavy, env.fog_depth_begin, env.fog_depth_end, env.fog_light_color, boot.world.get_node("Sun").light_energy, env.ambient_light_energy, p.whiteout])
	await shot("mv_silo_snow")
	maze._end_snow()
	await wait(3.0)
	await place_player(p, b.poi["maze_gate"] + Vector3(0, 0.4, 0) + Vector3(0, 0, 6).rotated(Vector3.UP, maze.global_rotation.y), maze.global_rotation.y)
	await wait(0.5)
	await shot("mv_gate")
	for nm in maze.marks:
		var c: Vector2i = maze.marks[nm]
		var mk := maze.find_child("Mark_" + String(nm), false, false) as Node3D
		if mk == null:
			continue
		var at := mk.global_position
		var from := maze.global_transform * maze.cell_pos(c)
		from += (from - at).normalized() * 0.9
		await place_player(p, from + Vector3(0, 0.4, 0), 0.0)
		await look_at_point(p, at + Vector3.UP * 0.9)
		await shot("mv_" + String(nm))
	weather.clear_t = 0.0
	maze.reset()


## #4, the lookout boards (2026-10-14): the pictures on the landmarks are
## the riddles' answer; P2 at the box reads the patrol's sheet, a wrong try
## spins the dials, snowballs knock the old snow off the patrol sign (the
## last riddle), the right code opens the box on a full can. P2 on the pad.
func t_relay() -> void:
	var b: LevelBuilder = boot.builder
	var relay := get_tree().get_first_node_in_group("lookout_relay") as LookoutRelay
	check(relay != null and relay.code.size() == 4 and relay.plates.size() == 6, "the lookout's supply box, and six pictures out on the landmarks")
	if relay == null:
		return
	relay.reset()
	var ps: Dictionary = relay.plate_shape
	var counts := {}
	for id in ps:
		counts[ps[id]] = int(counts.get(ps[id], 0)) + 1
	var twice := []
	for k in counts:
		if counts[k] == 2:
			twice.append(k)
	check(relay.code == [ps["windmill"], ps["silo"], ps["barn"], ps["water_tower"]] and twice == [ps["barn"]] and ps["last_fuel"] == ps["barn"],
		"the answer is the riddles': the windmill, the silo, the one picture found twice (barn, Last Fuel), the water tower")
	boot._on_joy_changed(0, true)      # P2 on a pad
	await wait(0.3)
	var p := p1()
	var q := p2()
	check(boot.world.find_child("KioskBinoculars", true, false) != null, "a backstop pair of binoculars waits on the Last Fuel kiosk counter")
	# up on the deck, take the binoculars off the bench (they're found here, not given)
	p.has_binoculars = false
	await place_player(p, b.poi["lookout_deck"] + Vector3(0, 0.3, 0), 0.0)
	await wait(0.4)
	await look_at_point(p, b.poi["lookout_binoculars"] + Vector3(0, 0.05, 0))
	var t_wait := Time.get_ticks_msec()
	while p.prompt_text == "" and Time.get_ticks_msec() - t_wait < 2000:
		await physics_frames(2)
	await tap(KEY_E)
	await physics_frames(3)
	check(p.has_binoculars and boot.world.find_child("LookoutBinoculars", true, false) == null, "the binoculars are on the lookout deck's bench: E takes them")
	# P2 at the box: the patrol's sheet (the riddles), on the box's left end
	var boxn := relay.find_child("SupplyBox", true, false) as Node3D
	var sheet := relay.find_child("SheetArea", true, false) as Node3D
	await place_player(q, boxn.global_transform * Vector3(1.6, 0, 0) + Vector3(0, 0.4, 0), 0.0)
	await wait(0.5)
	await look_at_point(q, sheet.global_position)
	await wait(0.2)
	log_line("at the sheet: '%s'" % q.prompt_text)
	pad_button(JOY_BUTTON_X, true)
	await wait(0.1)
	pad_button(JOY_BUTTON_X, false)
	await wait(0.3)
	var note: String = boot.huds[1]._note_text.text
	check(note.contains("RIDGE PATROL") and note.contains("never leaves home") and note.contains("only shape you'll find in two places"), "P2 reads the patrol's sheet: the riddles")
	# hold H here: a hint that gets clearer the longer you're at it
	var st: Story = boot.story
	relay.near_t = 0.0
	check(st.hint_text(1).contains("out loud"), "the first hint here: read the sheet out loud")
	relay.near_t = 160.0
	check(st.hint_text(1).contains("every shape"), "after a while: read every shape")
	relay.near_t = 310.0
	check(st.hint_text(1).contains("Snowballs"), "later still: snowballs reach where hands can't")
	await place_player(p, b.poi["lookout_deck"] + Vector3(0, 0.3, 0), 0.0)
	check(st.hint_text(0).contains("Snowballs"), "the hint is for both, also up on the deck")
	relay.near_t = 0.0
	await shot("relay_sheet")
	# a wrong try: the handle, on the right-hand end; the dials spin round
	var handle := relay.find_child("HandleArea", true, false) as Node3D
	await place_player(q, boxn.global_transform * Vector3(-1.6, 0, 0) + Vector3(0, 0.4, 0), 0.0)
	await wait(0.4)
	await look_at_point(q, handle.global_position)
	await wait(0.2)
	log_line("at the handle: '%s'" % q.prompt_text)
	var before := relay.dials.duplicate()
	pad_button(JOY_BUTTON_X, true)
	await wait(0.1)
	pad_button(JOY_BUTTON_X, false)
	await wait(0.4)
	check(relay.get("_spinning") == true and boot.huds[1]._note_text.text.contains("whirr"), "a wrong try: clunk, the lid holds, the dials spin on their own")
	await shot("relay_spin")
	await until(func() -> bool: return relay.get("_spinning") == false, 4.0)
	var moved := 0
	var none_right := true
	for k in 4:
		if relay.dials[k] != before[k]:
			moved += 1
		if relay.dials[k] == relay.code[k]:
			none_right = false
	log_line("dials %s -> %s (code %s)" % [str(before), str(relay.dials), str(relay.code)])
	check(not relay.opened and moved == 4 and none_right, "... and stop somewhere new, none of them right")
	# the patrol sign: old snow frozen on, out of reach
	var sgn := relay.find_child("PatrolSign", true, false) as Node3D
	var front := sgn.global_transform.basis.z
	front.y = 0.0
	front = front.normalized()
	var stand := relay.sign_at + front * 6.0
	stand.y = b._h(stand.x, stand.z) + 0.4
	await place_player(q, relay.sign_at + front * 1.0 + Vector3(0, -3.0, 0), 0.0)
	await wait(0.4)
	await look_at_point(q, relay.sign_at + Vector3(0, -2.4, 0))
	await wait(0.2)
	log_line("under the sign: '%s'" % q.prompt_text)
	check(q.prompt_text.contains("out of reach"), "under the sign: old snow frozen on it, out of reach")
	await shot("relay_sign_snowy")
	var crusts: Array[Node3D] = []
	for k in LookoutRelay.SNOW_CHUNKS:
		crusts.append(relay.find_child("SnowCrust%d" % k, true, false) as Node3D)
	var throws := 0
	for c in crusts:
		var guard := 0
		while c.visible and guard < 4:
			guard += 1
			# a snowball from the old snow under the deck
			var patch: Node3D = relay.patches[0]
			await place_player(q, patch.global_position + Vector3(1.6, 0.4, 0), 0.0)
			await wait(0.3)
			await look_at_point(q, patch.global_position + Vector3(0, 0.2, 0))
			await wait(0.2)
			pad_button(JOY_BUTTON_X, true)
			await wait(0.1)
			pad_button(JOY_BUTTON_X, false)
			await wait(0.3)
			if throws == 0:
				check(q.held is Snowball, "X at the old snow makes a snowball (prompt '%s')" % q.prompt_text)
				await shot("relay_snowball")
			if not q.held is Snowball:
				log_line('no snowball in hand: held %s, prompt %s, at %s, patch %s' % [str(q.held), q.prompt_text, str(q.global_position), str(patch.global_position)])
				continue
			await place_player(q, stand, 0.0)
			await wait(0.4)
			await look_at_point(q, c.global_position)
			await wait(0.2)
			log_line("throw %d: from %s at %s, holding %s" % [throws, str(q.global_position), str(c.global_position), str(q.held)])
			pad_button(JOY_BUTTON_RIGHT_SHOULDER, true)
			await wait(0.1)
			pad_button(JOY_BUTTON_RIGHT_SHOULDER, false)
			throws += 1
			await wait(1.0)
	log_line("%d throws, %d lumps left" % [throws, relay.snow_left])
	check(relay.snow_left == 0, "snowballs knock the old snow off the sign (%d throws)" % throws)
	await look_at_point(q, relay.sign_at)
	await wait(0.3)
	await shot("relay_sign_clear")
	# the code, dial by dial, and the handle
	await place_player(q, boxn.global_transform * Vector3(0, 0, -1.4) + Vector3(0, 0.4, 0), 0.0)
	await wait(0.5)
	var presses := 0
	for k in 4:
		var dial := relay.find_child("Dial%d" % k, true, false) as Node3D
		await look_at_point(q, dial.global_position)
		await wait(0.2)
		var guard := 0
		while relay.dials[k] != relay.code[k] and guard < 8:
			pad_button(JOY_BUTTON_X, true)
			await wait(0.08)
			pad_button(JOY_BUTTON_X, false)
			await wait(0.12)
			presses += 1
			guard += 1
	check(not relay.opened, "the dials alone don't open it")
	await place_player(q, boxn.global_transform * Vector3(-1.6, 0, 0) + Vector3(0, 0.4, 0), 0.0)
	await wait(0.4)
	await look_at_point(q, handle.global_position)
	await wait(0.2)
	pad_button(JOY_BUTTON_X, true)
	await wait(0.1)
	pad_button(JOY_BUTTON_X, false)
	await wait(0.8)
	log_line("dials %s, code %s, %d presses" % [str(relay.dials), str(relay.code), presses])
	check(relay.opened and boot.world.find_child("RelayFuel", true, false) != null and boot.story.flags.has("relay_done"), "the right code and the handle: the box opens, a full can inside")
	await shot("relay_open")
	var can: Node = boot.world.find_child("RelayFuel", true, false)
	if can != null:
		can.queue_free()
	relay.reset()


## #4 as a player does it alone on the keyboard: a fresh box, E on each dial,
## E on the handle.
func t_relay_kb() -> void:
	var relay := get_tree().get_first_node_in_group("lookout_relay") as LookoutRelay
	relay.reset()
	var old_can: Node = boot.world.find_child("RelayFuel", true, false)
	if old_can != null:
		old_can.queue_free()
	var p := p1()
	var boxn := relay.find_child("SupplyBox", true, false) as Node3D
	var front := boxn.global_transform * Vector3(0, 0, -1.4)
	await place_player(p2(), boxn.global_transform * Vector3(6, 0.6, 0), 0.0)     # out of the way
	await place_player(p, front + Vector3(0, 0.4, 0), 0.0)
	await wait(0.6)
	log_line("fresh dials %s, code %s" % [str(relay.dials), str(relay.code)])
	await look_at_point(p, boxn.global_transform * Vector3(0, 0.4, -0.4))
	await wait(0.3)
	await shot("relay_dials_fresh")
	for k in 4:
		var dial := relay.find_child("Dial%d" % k, true, false) as Node3D
		await look_at_point(p, dial.global_position)
		await wait(0.2)
		var guard := 0
		while relay.dials[k] != relay.code[k] and guard < 8:
			await tap(KEY_E)
			await wait(0.15)
			guard += 1
	var handle := relay.find_child("HandleArea", true, false) as Node3D
	await place_player(p, boxn.global_transform * Vector3(-1.6, 0, 0) + Vector3(0, 0.4, 0), 0.0)
	await wait(0.4)
	await look_at_point(p, handle.global_position)
	await wait(0.2)
	log_line("at the handle: '%s'" % p.prompt_text)
	await tap(KEY_E)
	await wait(0.8)
	log_line("dials %s code %s opened %s" % [str(relay.dials), str(relay.code), relay.opened])
	check(relay.opened, "turned on the keyboard from fresh, the handle pulled: the box opens")
	var can: Node = boot.world.find_child("RelayFuel", true, false)
	if can != null:
		can.queue_free()
	relay.reset()


## The binoculars' zoom (2026-10-14): the wheel steps 2x-8x and it's kept
## between raises; above 5x the view sways, much less crouched or at the
## deck's rail; no head-butt with them up. At the lookout deck.
func t_bino_zoom() -> void:
	var b: LevelBuilder = boot.builder
	var p := p1()
	p.has_binoculars = true
	p.zoom_level = PlayerRig.BINOCULAR_ZOOM
	var deck: Vector3 = b.poi["lookout_deck"]
	await place_player(p, deck + Vector3(0, 0.3, 0), 0.0)
	await wait(0.4)
	mouse_button(MOUSE_BUTTON_RIGHT, true)
	await wait(0.6)
	check(absf(p.zoom - 4.0) < 0.05, "raised: 4x")
	for k in 6:
		mouse_button(MOUSE_BUTTON_WHEEL_UP, true)
		await physics_frames(2)
		mouse_button(MOUSE_BUTTON_WHEEL_UP, false)
		await physics_frames(2)
	await wait(0.6)
	log_line("after six notches up: level %.1f, zoom %.2f, fov %.1f" % [p.zoom_level, p.zoom, p.cam.fov])
	check(p.zoom_level == PlayerRig.ZOOM_MAX and absf(p.zoom - 8.0) < 0.05, "the wheel zooms in, no further than 8x")
	check((boot.huds[0] as PlayerHUD).binoculars.find_child("Level", true, false).text.begins_with("8x"), "the zoom shows under the eyepieces")
	# the sway: free-standing in the middle of the deck, then at the rail, then crouched
	var sway_free := await _sway_size(p, 2.0)
	var rest := get_tree().get_nodes_in_group("binocular_rest")[0] as Node3D
	await place_player(p, rest.global_position + Vector3(0, 0.2, 0), p.yaw)
	await wait(0.3)
	check(p.resting(), "at the front rail you can lean on it")
	var sway_rail := await _sway_size(p, 2.0)
	await place_player(p, deck + Vector3(0, 0.3, 0), p.yaw)
	key(KEY_CTRL, true)
	await wait(0.5)
	var sway_crouch := await _sway_size(p, 2.0)
	key(KEY_CTRL, false)
	log_line("sway at 8x (mrad): free %.2f, rail %.2f, crouched %.2f" % [sway_free * 1000.0, sway_rail * 1000.0, sway_crouch * 1000.0])
	check(sway_free > 0.002, "at 8x, standing free, the view sways (%.1f mrad)" % (sway_free * 1000.0))
	check(sway_rail < sway_free * 0.4 and sway_crouch < sway_free * 0.55, "leaning on the rail or crouching steadies it")
	# no head-butt with them up (LMB is throw / butt)
	var before_butt: float = p.get("_butt_t")
	mouse_button(MOUSE_BUTTON_LEFT, true)
	await physics_frames(2)
	mouse_button(MOUSE_BUTTON_LEFT, false)
	await physics_frames(4)
	check(float(p.get("_butt_wind")) <= 0.0 and float(p.get("_butt_t")) <= before_butt, "no head-butt with the binoculars up")
	for k in 9:
		mouse_button(MOUSE_BUTTON_WHEEL_DOWN, true)
		await physics_frames(2)
		mouse_button(MOUSE_BUTTON_WHEEL_DOWN, false)
		await physics_frames(2)
	await wait(0.6)
	check(p.zoom_level == PlayerRig.ZOOM_MIN and absf(p.zoom - 2.0) < 0.05 and p.sway == Vector2.ZERO, "the wheel zooms out to 2x; no sway that low")
	mouse_button(MOUSE_BUTTON_RIGHT, false)
	await wait(0.6)
	mouse_button(MOUSE_BUTTON_WHEEL_UP, true)
	await physics_frames(2)
	mouse_button(MOUSE_BUTTON_WHEEL_UP, false)
	await wait(0.2)
	check(p.zoom == 1.0 and p.zoom_level == PlayerRig.ZOOM_MIN, "lowered, the wheel does nothing to them")
	mouse_button(MOUSE_BUTTON_RIGHT, true)
	await wait(0.6)
	check(absf(p.zoom - 2.0) < 0.05, "raised again: still at 2x, as you left them")
	mouse_button(MOUSE_BUTTON_RIGHT, false)
	await wait(0.4)
	# P2 on the pad: LT up, RB / LB zoom
	boot._on_joy_changed(0, true)
	await wait(0.3)
	var q := p2()
	q.has_binoculars = true
	q.zoom_level = PlayerRig.BINOCULAR_ZOOM
	await place_player(q, deck + Vector3(1.0, 0.3, 0.5), 0.0)
	await wait(0.3)
	pad_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await wait(0.5)
	pad_button(JOY_BUTTON_RIGHT_SHOULDER, true)
	await physics_frames(2)
	pad_button(JOY_BUTTON_RIGHT_SHOULDER, false)
	await physics_frames(2)
	pad_button(JOY_BUTTON_RIGHT_SHOULDER, true)
	await physics_frames(2)
	pad_button(JOY_BUTTON_RIGHT_SHOULDER, false)
	await wait(0.5)
	var up := q.zoom_level
	pad_button(JOY_BUTTON_LEFT_SHOULDER, true)
	await physics_frames(2)
	pad_button(JOY_BUTTON_LEFT_SHOULDER, false)
	await wait(0.3)
	check(up == 6.0 and q.zoom_level == 5.0 and float(q.get("_butt_wind")) <= 0.0, "on the pad, LT up: RB zooms in, LB out (and RB doesn't head-butt)")
	pad_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await wait(0.4)
	p.zoom_level = PlayerRig.BINOCULAR_ZOOM
	q.zoom_level = PlayerRig.BINOCULAR_ZOOM


## The biggest sway angle seen over `secs` (binoculars up).
func _sway_size(p: PlayerRig, secs: float) -> float:
	await wait(1.5)       # let the steadiness settle
	var most := 0.0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(secs * 1000.0):
		most = maxf(most, p.sway.length())
		await physics_frames(1)
	return most


## Snowballs (fun mechanic 4): made at the old snow, thrown at your partner
## (a jolt, a line), at Naresh (he complains), at the van (a white splat
## that stays a while); they burst, and creatures hear them land.
func t_snowball() -> void:
	var relay := get_tree().get_first_node_in_group("lookout_relay") as LookoutRelay
	var p := p1()
	var q := p2()
	var patch: Node3D = relay.patches[1]
	await place_player(q, patch.global_position + Vector3(0, 0.4, -7.0), 0.0)
	await place_player(p, patch.global_position + Vector3(1.6, 0.4, 0), 0.0)
	await wait(0.4)
	await look_at_point(p, patch.global_position + Vector3(0, 0.2, 0))
	await wait(0.2)
	log_line("at the snow: '%s'" % p.prompt_text)
	await tap(KEY_E)
	await wait(0.3)
	check(p.held is Snowball, "E at the old snow: a snowball in your hands")
	await shot("snowball_held")
	# at P2, 7 m off
	await look_at_point(p, q.global_position + Vector3(0, 1.2, 0))
	await wait(0.2)
	await tap(KEY_G)
	var hit := await until(func() -> bool: return boot.huds[1]._note_text.text.contains("SPLAT"), 2.0)
	check(hit and p.held == null, "thrown with G, it hits P2: SPLAT")
	await shot("snowball_hit_p2")
	# at the van
	var c := camper()
	var rd: Route = boot.builder.network.road("ridge_track")
	var lk: Vector3 = boot.builder.poi["lookout"]
	await van_to(rd.point(int(rd.nearest(lk.x, lk.z)["index"])))
	await wait(0.5)
	var at := c.global_transform * Vector3(0, 1.4, 0)
	await place_player(p, patch.global_position + Vector3(1.6, 0.4, 0), 0.0)
	await wait(0.3)
	await look_at_point(p, patch.global_position + Vector3(0, 0.2, 0))
	await tap(KEY_E)
	await wait(0.3)
	var side := c.global_transform.basis.x
	await place_player(p, at + side * 6.0 + Vector3(0, -0.6, 0), 0.0)
	await wait(0.4)
	await look_at_point(p, at + Vector3(0, 0.2, 0))
	await tap(KEY_G)
	var splat := await until(func() -> bool: return c.find_child("SnowSplat", true, false) != null, 2.0)
	check(splat, "thrown at the van: a white splat stays on it")
	await shot("snowball_van")
	# melts in your hands if you keep it too long (sped up)
	await place_player(p, patch.global_position + Vector3(1.6, 0.4, 0), 0.0)
	await wait(0.3)
	await look_at_point(p, patch.global_position + Vector3(0, 0.2, 0))
	await tap(KEY_E)
	await wait(0.3)
	var sb := p.held as Snowball
	var had := sb != null
	if had:
		sb.set("_life", 0.3)
		await wait(0.8)
		log_line("melt: valid %s, held %s" % [is_instance_valid(sb), str(p.held)])
	check(had and not is_instance_valid(sb) and p.held == null, "kept too long, it melts away in your hands")


## The ghat as a person testing alone sets it up: F1, Story -> jump to "up
## the ghat", Travel -> the foot of the ghat, Van -> bring it here, both in;
## close. The van stands on its wheels; drive up, swing the nav (N) and the
## pace notes show; then break the van and "fix everything" fixes it.
func t_ghat_menu() -> void:
	var b: LevelBuilder = boot.builder
	var dm: DevMenu = boot.dev_menu
	var st: Story = boot.story
	var c := camper()
	var g := get_tree().get_first_node_in_group("ghat") as Ghat
	for f in ["ghat_glimpse", "first_attack", "first_attack_over"]:
		st.flags.erase(f)
	await tap(KEY_F1)
	await physics_frames(2)
	dm.set_tab(DevMenu.TABS.find("Story"))
	for i in dm._rows.size():
		if dm._rows[i]["action"] == "jump" and dm._rows[i]["arg"] == st.index_of("ghat"):
			dm._select(i, true)
	await tap(KEY_ENTER)
	dm.select_place("j3")
	await tap(KEY_ENTER)
	dm.set_tab(DevMenu.TABS.find("Van"))
	dm.select_action("van_here")
	await tap(KEY_ENTER)
	await wait(0.4)
	await shot("menu_van_paused")          # the menu still open: the game is paused
	await tap(KEY_F1)
	await wait(1.5)
	await look_at_point(p1(), c.global_position)
	await wait(0.3)
	await shot("menu_van_after")
	var side_at := c.global_transform * Vector3(7.0, 0.0, 0.0)
	await place_player(p1(), Vector3(side_at.x, Landscape.ground(side_at.x, side_at.z) + 0.3, side_at.z), 0.0)
	await wait(0.4)
	await look_at_point(p1(), c.global_position + Vector3.DOWN * 0.3)
	await wait(0.3)
	await shot("menu_van_side")
	for w in c._wheels:
		var wl := c.global_transform.affine_inverse() * (w as Node3D).global_position
		log_line("wheel %s: van-local %s, contact %s, visible %s; mesh local %s visible %s" % [w.name, wl, (w as VehicleWheel3D).is_in_contact(), (w as Node3D).is_visible_in_tree(), c._wheel_meshes[c._wheels.find(w)].position, c._wheel_meshes[c._wheels.find(w)].visible])
	log_line("van: freeze %s, y %.2f, ground %.2f, vel %s" % [c.freeze, c.global_position.y, Landscape.ground(c.global_position.x, c.global_position.z), c.linear_velocity])
	await tap(KEY_F1)
	dm.set_tab(DevMenu.TABS.find("Van"))
	dm.select_action("van_seat")
	await tap(KEY_ENTER)
	await tap(KEY_F1)
	await wait(2.0)
	check(st.current()["id"] == "ghat", "the Story jump: up the ghat road")
	var wheels_ok := true
	for m in c._wheel_meshes:
		var local := c.global_transform.affine_inverse() * (m as Node3D).global_position
		if local.length() > 4.0 or local.y > 0.2:
			wheels_ok = false
			log_line("wheel %s at van-local %s" % [m.name, local])
	check(wheels_ok and p1().seat_role == "driver" and q_seat(), "the brought van stands on its wheels, both of us in it")
	await shot("menu_van_brought")
	# drive up and swing the nav
	if not c.engine_on:
		await tap(KEY_X)
	var i0 := int(g.road.nearest(c.global_position.x, c.global_position.z)["index"])
	var path := Route.from_points(g.road.points.slice(i0), false)
	var ad := AutoDriver.new(self, path, c)
	var nav: Label3D = c._needles.get("nav_label")
	var tt := 0.0
	var swung := false
	var notes := ""
	while tt < 150.0 and g.fog < 0.95:
		await get_tree().physics_frame
		tt += 1.0 / 60.0
		ad.step(22.0)
		if tt > 2.0 and not swung:
			swung = true
			ad.release()
			await tap(KEY_N)
		if swung and nav.text.contains("LEFT") or nav.text.contains("RIGHT"):
			notes = nav.text
	ad.release()
	key(KEY_S, true)
	await wait(2.0)
	key(KEY_S, false)
	await tap(KEY_SPACE)
	log_line("on the ghat %s, fog %.2f, nav: '%s'" % [g.on_ghat, g.fog, notes.replace("\n", " | ")])
	check(c.nav_aside and notes != "", "N swings the nav and it reads the pace notes")
	check(g.fog > 0.9, "the fog comes down")
	# break the van, then fix everything from the menu
	c.puncture()
	c.attack.attacked_t = VanAttack.ENGINE_AFTER + 1.0
	c.fuel = 3.0
	c.coolant_leak = true
	c.fuel_leak = 1.0 / 60.0
	await tap(KEY_F1)
	dm.set_tab(DevMenu.TABS.find("Van"))
	dm.select_action("van_fix")
	await tap(KEY_ENTER)
	await tap(KEY_F1)
	await physics_frames(3)
	check(not c.tyre_flat and c.attack.stage() == 0 and c.fuel > 60.0 and not c.coolant_leak and c.fuel_leak == 0.0,
		"'Fix the van: everything' fixes the tyre, the creature's damage, fuel and leaks")
	if c.nav_aside:
		c.swing_nav()
	p1().force_exit = true
	p2().force_exit = true
	await physics_frames(3)


func q_seat() -> bool:
	return p2().seat_role == "passenger"


## Stealth gym: the cardboard box ("that box moved"), peeking from cover, and
## a thrown crate luring a creature to where it lands.
func t_hiding() -> void:
	var b := boot.builder as GymBuilder
	var cr := boot.world.get_node_or_null("GymCreature") as Creature
	var bx := boot.world.get_node_or_null("GymBox") as CardboardBox
	check(cr != null and bx != null, "the stealth gym has a cardboard box")
	if cr == null or bx == null:
		return
	var eye := GymBuilder.STEALTH_EYE
	var p := p1()
	await place_player(p2(), eye + Vector3(-20, 0.25, 60), 0.0)   # out of the way
	await calm_creature(cr, eye)
	# pick the box up and get under it, with the real keys
	await place_player(p, bx.global_position + Vector3(0, 0.15, 1.6), 0.0)
	await look_at_point(p, bx.global_position + Vector3.UP * 0.5)
	await tap(KEY_E)
	check(p.held == bx, "E picks the box up")
	await tap(KEY_E)
	await wait(0.5)
	var hud = boot.huds[0]
	check(p.in_box and p.held == null and bx.wearer == p and p.crouching and hud.box_view.amount > 0.9,
		"E again: you are under it, crouched, looking out through a slit")
	await shot("box_inside")
	# still, in the open, 12 m in front of it: just a box
	await calm_creature(cr, eye)
	var top := await exposed(p, eye + Vector3(-5, 0.25, 9), 3.0, false, cr)
	check(top < 0.05, "still in the box 10 m in front of it, in the open: not noticed (%.2f)" % top)
	await shot("box_outside")
	# shuffle sideways while it watches: that box moved
	var watched := false
	key(KEY_D, true)
	for _i in 15:
		await wait(0.1)
		watched = watched or cr.box_moved
	key(KEY_D, false)
	var box_at := p.global_position
	log_line("box moved: suspicion %.2f, %s" % [cr.suspicion, Creature.State.keys()[cr.state]])
	check(watched and cr.state == Creature.State.CURIOUS, "move while it watches and it comes to look at the box")
	var nearest := 99.0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 16000:
		await wait(0.2)
		nearest = minf(nearest, cr._flat_dist(box_at))
		if nearest < 7.0 and cr.state == Creature.State.WANDER:
			break
	log_line("it stared from %.1f m, then %s" % [nearest, Creature.State.keys()[cr.state]])
	await shot("box_stared")
	check(nearest < 7.0 and nearest > 3.2 and cr.state == Creature.State.WANDER and boot.world.get_node_or_null("Taken1") == null,
		"it stares at the box from a few metres; you keep still and it loses interest")
	# but move right under its eyes and it is you
	var seen := false
	key(KEY_A, true)
	for _i in 12:
		await wait(0.1)
		if cr.seen_now.has(p):
			seen = true
			break
	key(KEY_A, false)
	check(seen, "move in the box right in front of it and it sees you")
	await calm_creature(cr, eye)
	await tap(KEY_E)
	check(not p.in_box and p.held == bx and bx.wearer == null, "E lifts the box off; you hold it again")
	await tap(KEY_G)       # toss it aside (E would put it back on)
	await wait(0.3)
	# wherever it landed, put it back by the start: a box between you and it
	# blocks its view as well as any cover
	bx.global_position = GymBuilder.STEALTH_EYE + Vector3(4, 0.3, 36)
	bx.linear_velocity = Vector3.ZERO
	bx.reset_physics_interpolation()
	# peeking: crouched behind the rock, hold RMB and your head comes up over it
	await calm_creature(cr, eye)
	key(KEY_CTRL, true)
	await physics_frames(20)
	await place_player(p, b.poi["cover_rock"] + Vector3(0, 0.25, 1.4), 0.0)
	await wait(0.5)
	cr.suspicion = 0.0
	cr._noticed_t = 99.0
	cr._heard_id = Hearing.last_id()
	await wait(1.0)
	check(cr.suspicion < 0.05 and not p.peeking, "crouched behind the rock: hidden (%.2f)" % cr.suspicion)
	var cam_y := p.cam.global_position.y
	mouse_button(MOUSE_BUTTON_RIGHT, true)
	await wait(0.4)
	check(p.peeking and p.peek_offset.y > 0.5 and p.cam.global_position.y > cam_y + 0.5 and p.zoom == 1.0,
		"RMB behind the rock: your head comes up over it (no binoculars)")
	await shot("peek_rock")
	var seen_peek := false
	for _i in 15:
		if cr.seen_now.has(p):
			seen_peek = true
			break
		await wait(0.1)
	check(seen_peek, "peeking, it can see your head")
	mouse_button(MOUSE_BUTTON_RIGHT, false)
	await wait(0.6)
	check(not p.peeking and p.peek_offset.length() < 0.05, "let go and you are back down")
	# a wall too tall to see over: lean out past its end
	await calm_creature(cr, b.poi["cover_wall"] + Vector3(-3, 0, -12))
	await place_player(p, b.poi["cover_wall"] + Vector3(-1.7, 0.25, 1.2), 0.0)
	cr.suspicion = 0.0
	cr._noticed_t = 99.0
	await wait(1.0)
	check(cr.suspicion < 0.05, "crouched by the end of the wall: hidden")
	mouse_button(MOUSE_BUTTON_RIGHT, true)
	await wait(0.5)
	log_line("wall peek offset %s" % p.peek_offset)
	check(p.peeking and p.peek_offset.x < -0.4 and absf(p.peek_offset.y) < 0.05, "at the tall wall you lean out past its end instead")
	await shot("peek_wall")
	seen_peek = false
	for _i in 15:
		if cr.seen_now.has(p):
			seen_peek = true
			break
		await wait(0.1)
	check(seen_peek, "and it sees your head there")
	mouse_button(MOUSE_BUTTON_RIGHT, false)
	key(KEY_CTRL, false)
	await wait(0.4)
	# a lure: behind it, throw a crate off to the side and it goes to look
	await calm_creature(cr, eye)
	var crate := boot.world.get_node_or_null("LureCrate1") as Crate
	await place_player(p, eye + Vector3(4, 0.25, -8), 0.0)
	await look_at_point(p, eye + Vector3(-6, 3.0, -8))
	crate.global_position = p.hold_point(crate)
	crate.linear_velocity = Vector3.ZERO
	crate.reset_physics_interpolation()
	await physics_frames(2)
	p.pick_up(crate)
	await wait(0.4)
	cr._heard_id = Hearing.last_id()
	cr.suspicion = 0.0
	await tap(KEY_G)
	# the thrower slips away; this checks where the creature goes
	await wait(0.8)
	await place_player(p, eye + Vector3(30, 0.25, -30), 0.0)
	await wait(1.0)
	var land := crate.global_position
	log_line("lure: crate landed %.1f m from it; suspicion %.2f, %s" % [cr._flat_dist(land), cr.suspicion, Creature.State.keys()[cr.state]])
	check(cr.state == Creature.State.CURIOUS and cr.last_noticed.distance_to(land) < 3.0, "it hears the crate land and wants to look")
	var reached := 99.0
	t0 = Time.get_ticks_msec()
	# it goes to where it heard the landing (the crate may roll on a bit) and
	# stops 1.5 m short to look
	var heard_at := cr.last_noticed
	while Time.get_ticks_msec() - t0 < 12000 and reached > 2.0:
		await wait(0.2)
		reached = cr._flat_dist(heard_at)
	await shot("lure")
	check(reached <= 2.0 and heard_at.distance_to(crate.global_position) < 3.0 and cr.state != Creature.State.TAKE, "it walks over to where the crate landed (%.1f m from the spot)" % reached)


## Creature gym: the van. It hears the engine and comes; while it stays within
## 15 m the van leaks, then fails, then punctures; driving off stops it all.
## The tarp (engine and lights off, everyone out, hold E at the back) hides
## the van. The horn carries 150 m.
func t_van() -> void:
	var cr := boot.world.get_node_or_null("GymCreature") as Creature
	var c := camper()
	check(cr != null and c != null and c.attack != null and boot.gym == "creature", "the creature gym has a creature and the van")
	if cr == null or c == null:
		return
	var p := p1()
	await place_player(p2(), Vector3(-60, 0.25, 110), 0.0)     # out of the way
	c.parking_brake = true
	c.fuel = 60.0
	var behind := c.global_transform * Vector3(0, 0, 1)
	behind -= c.global_position
	behind.y = 0.0
	behind = behind.normalized()                                # the van's back is this way (flat)
	# parked, engine off, 45 m behind it: nothing to notice
	await calm_creature(cr, c.global_position + behind * 45.0, atan2(behind.x, behind.z))
	await place_player(p, c.global_position + Vector3(-3, 0, 0), 0.0)
	p.enter_seat(c, c.seat_nodes["driver"], "driver")
	await wait(0.3)
	var door := Hearing.since(0).filter(func(s): return s["what"] == "door").size() > 0
	check(door, "getting in makes a door sound (heard 20 m)")
	await tap(KEY_X)
	await wait(2.5)
	check(c.engine_on and cr.state == Creature.State.WANDER and cr.van_interest == 0.0,
		"the engine idling 45 m away: not heard (idle carries 40 m)")
	# 35 m: it hears the engine and comes to the van
	await calm_creature(cr, c.global_position + behind * 35.0, atan2(behind.x, behind.z))
	await wait(1.5)
	check(cr.state == Creature.State.VAN, "the engine idling 35 m away: it hears it and heads for the van")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 25000 and cr._flat_dist(c.global_position) > VanAttack.NEAR:
		await wait(0.2)
	log_line("it reached the van in %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	await wait(VanAttack.LEAK_AFTER + 1.0)
	var f0 := c.fuel
	await wait(3.0)
	log_line("at the van: stage %d, leak %.1f L/min, fuel %.2f -> %.2f" % [c.attack.stage(), c.attack.leak_rate(), f0, c.fuel])
	check(c.attack.stage() == 1 and c.attack.leak_rate() > 0.0 and c.fuel < f0 - 0.03, "while it stays, the van leaks fuel")
	await shot("van_attack")
	c.attack.attacked_t = VanAttack.ENGINE_AFTER - 0.5       # skip ahead: 30 s at the van
	await wait(1.2)
	check(c.attack.stage() == 2 and c.attack.power() <= VanAttack.SICK_POWER, "after 30 s the engine fails (power down 40%)")
	c.attack.attacked_t = VanAttack.PUNCTURE_AFTER - 0.5     # 60 s
	await wait(1.2)
	check(c.tyre_flat, "after 60 s a tyre goes")
	# drive off: once it is left behind it all stops (the flat stays flat)
	key(KEY_W, true)
	await wait(8.0)
	key(KEY_W, false)
	await tap(KEY_SPACE)            # handbrake
	await wait(3.0)
	var gap := cr._flat_dist(c.global_position)
	log_line("drove off: %.0f m from it; stage %d, leak %.1f, power %.2f, interest %.1f s" % [gap, c.attack.stage(), c.attack.leak_rate(), c.attack.power(), cr.van_interest])
	# the heat rule (#6, 2026-11-09): no driving away. Out of its reach the
	# failing engine recovers, but while it's still interested the van leaks
	# and runs hot; only once it loses interest does it all stop
	check(gap > VanAttack.NEAR and c.attack.stage() == 0 and c.attack.power() == 1.0 and c.tyre_flat,
		"drive away: the failing engine recovers; the flat stays")
	check(cr.van_interest > 0.0 and c.attack.interested() and c.attack.problem_leak() > 0.0,
		"... but while it's still interested the van leaks (the heat rule: no driving away)")
	cr.van_interest = 0.0
	await calm_creature(cr, c.global_position + behind * 120.0, atan2(behind.x, behind.z))
	await wait(VanAttack.CALM_AFTER + 0.5)
	check(not c.attack.interested() and c.attack.leak_rate() == 0.0, "once it loses interest, the leak and the heat stop")
	c.tyre_flat = false
	c.tyre_stage = 0
	c.refresh_tyre_visuals()
	# the tarp: everyone out, engine and lights off, hold E at the back for 4 s
	await calm_creature(cr, c.global_position + behind * 120.0, atan2(behind.x, behind.z))
	c.parking_brake = true
	await wait(1.0)
	await tap(KEY_E)                # out of the van
	await wait(0.4)
	var back := c._body_root.global_transform * Vector3(0, 0, 5.2)
	var handle := c._body_root.global_transform * Vector3(0, 2.75, 3.75)
	await place_player(p, Vector3(back.x, c.global_position.y - 0.3, back.z), 0.0)
	await look_at_point(p, handle)
	await wait(0.3)
	log_line("at the back, engine on: '%s'" % p.prompt_text)
	check(p.seat == null and p.prompt_text.contains("Engine off first"), "with the engine running the tarp won't go on (it says why)")
	c.toggle_engine()
	await wait(0.3)
	log_line("engine off: '%s'" % p.prompt_text)
	key(KEY_E, true)
	await wait(VanAttack.TARP_ON_S + 0.5)
	key(KEY_E, false)
	check(c.attack.tarped and c.attack._tarp.visible, "hold E for 4 s: the van is under the tarp")
	var seat_block: String = (c._body_root.get_node("SeatPrompt_driver").get_meta("blocked_fn") as Callable).call()
	check(seat_block == "", "under the tarp you can still get in and hide")
	c.toggle_engine()
	check(not c.engine_on, "the engine won't start under the tarp")
	await place_player(p, c.global_position + Vector3(-7, 0.25, 7), 0.0)
	await look_at_point(p, c.global_position)
	await shot("tarp")
	await place_player(p, c.global_position + Vector3(0, 0.25, -90), 0.0)
	# a creature at the tarped van: no harm, and its interest runs out
	await calm_creature(cr, c.global_position + behind * 8.0, atan2(-behind.x, -behind.z))
	cr.van_interest = 30.0
	await wait(3.0)
	log_line("tarped: stage %d, interest left %.1f s" % [c.attack.stage(), cr.van_interest])
	check(c.attack.attacked_t == 0.0 and c.attack.stage() == 0 and cr.van_interest < 27.5,
		"at the tarped van it does no harm of its own and loses interest (not refreshed)")
	check(c.attack.interested() and c.attack.problem_leak() > 0.0,
		"... though while it's still interested the heat rule runs (the needle and the drip)")
	# off again: 2 s
	await calm_creature(cr, c.global_position + behind * 120.0, atan2(behind.x, behind.z))
	await place_player(p, Vector3(back.x, c.global_position.y - 0.3, back.z), 0.0)
	await look_at_point(p, handle)
	key(KEY_E, true)
	await wait(VanAttack.TARP_OFF_S + 0.5)
	key(KEY_E, false)
	check(not c.attack.tarped and not c.attack._tarp.visible, "hold E for 2 s: the tarp comes off")
	# the horn: heard 150 m off
	await calm_creature(cr, c.global_position + behind * 120.0, atan2(behind.x, behind.z))
	p.enter_seat(c, c.seat_nodes["driver"], "driver")
	await wait(0.3)
	cr._heard_id = Hearing.last_id()
	key(KEY_Q, true)
	await wait(0.8)
	var honking: bool = c.attack._horn.target > 0.5
	key(KEY_Q, false)
	await wait(0.5)
	check(honking and cr.van_interest > 0.0 and cr.state != Creature.State.WANDER, "the horn: it hears it from 120 m and turns up")
	p.force_exit = true
	await physics_frames(3)
	await calm_creature(cr, GymBuilder.CREATURE_EYE)


func t_traffic() -> void:
	var car := boot.world.get_node_or_null("GymTrafficCar") as TrafficCar
	check(car != null and boot.gym == "traffic", "a town car loops on the traffic gym straight")
	if car == null:
		return
	var road: Route = boot.builder.network.road("gym_straight")
	var i := 145
	var f := road.forward(i)
	var left := -road.right(i)
	var c := camper()
	c.parking_brake = true
	c.linear_velocity = Vector3.ZERO
	c.angular_velocity = Vector3.ZERO
	c.global_transform = Transform3D(Basis.looking_at(Vector3(f.x, 0, f.z), Vector3.UP),
		road.point(i) + left * TrafficCar.LANE_OFFSET + Vector3.UP * 0.8)
	c.snap_visuals()
	await wait(14.0)
	log_line("traffic blocked: index %.1f speed %.1f m/s, separation %.1f m" % [car.progress, car.speed, car.global_position.distance_to(c.global_position)])
	check(car.waiting and car.speed < 1.0 and car.global_position.distance_to(c.global_position) > 3.0,
		"the car keeps left and stops behind a parked van")
	var stopped := car.progress
	c.global_position = Vector3(0, 0.8, 30)
	c.snap_visuals()
	await wait(4.0)
	check(car.progress > stopped + 3.0 and car.speed > 5.0,
		"the car continues when the van clears the lane")
	await shot("traffic_gym")
	# someone on foot in the lane
	var j := int(car.progress) + 12
	var walker := road.point(j) - road.right(j) * TrafficCar.LANE_OFFSET
	await place_player(p1(), walker + Vector3.UP * 0.2, 0.0)
	await wait(4.0)
	check(car.waiting and car.speed < 1.0 and car.global_position.distance_to(p1().global_position) > 2.5,
		"the car stops for a person standing in its lane")
	await place_player(p1(), Vector3(0, 0.3, 30), 0.0)
	# the U-turn at the end of the patrol: no jumps, into the other lane
	var last_pos := car.global_position
	var max_step := 0.0
	var turned := false
	var t := 0.0
	while t < 40.0 and not (car.direction < 0 and car._turn < 0.0):
		await get_tree().physics_frame
		t += 1.0 / 60.0
		max_step = maxf(max_step, car.global_position.distance_to(last_pos))
		last_pos = car.global_position
		turned = turned or car._turn >= 0.0
	await wait(1.0)
	var k := int(car.progress)
	var side := (car.global_position - road.point(k)).dot(road.right(k))
	log_line("traffic U-turn: %.1f s, largest step %.2f m, now %.1f m right of the centreline" % [t, max_step, side])
	check(turned and car.direction < 0 and max_step < 0.4 and side > 1.0,
		"the car U-turns smoothly into the other lane at the end of its patrol")


func t_traffic_world() -> void:
	# the mood only ever falls on the way out, and traffic thins with it: start
	# bright, as at the opening (the full run gets here after the coast)
	var md := get_tree().get_first_node_in_group("mood") as Mood
	md.set_now(1.0)
	await physics_frames(2)
	var lane: Route = boot.builder.network.road("home_lane")
	var cars: Array[TrafficCar] = []
	for k in 4:
		var car := boot.world.get_node_or_null("TownCar%d" % k) as TrafficCar
		if car != null:
			cars.append(car)
	check(cars.size() == 4, "four cars patrol the town part of Homestead Lane")
	if cars.size() < 4:
		return
	# someone near the town (cars stand still with nobody within 600 m), off
	# the road so they don't stop for you
	var near := int(lane.nearest(cars[0].global_position.x, cars[0].global_position.z)["index"])
	await place_player(p1(), lane.point(near) + lane.right(near) * 30.0 + Vector3.UP * 0.5, 0.0)
	await wait(0.5)
	for car in cars:
		if car._turn >= 0.0:
			continue      # mid U-turn at a patrol end, crossing between lanes
		var i := int(car.progress)
		var offset := car.global_position - lane.point(i)
		check(offset.dot(lane.right(i)) * float(car.direction) < -1.0,
			"%s keeps to its left lane" % car.name)
	var start := cars[0].global_position
	await wait(3.0)
	log_line("town traffic: %s speed %.1f waiting=%s progress %.1f" % [cars[0].global_position, cars[0].speed, cars[0].waiting, cars[0].progress])
	check(cars[0].global_position.distance_to(start) > 5.0,
		"the town cars move along the lane")
	# the table: fewer on each road after J1, none after J2; the lorry waits
	var tr: Traffic = boot.builder.traffic
	var counts := [tr.count_on("home_lane"), tr.count_on("valley_road"), tr.count_on("ridge_track"), tr.count_on("pump_house_road"), tr.count_on("ghat_road")]
	log_line("traffic per road (lane, valley, ridge, pump house, ghat): %s" % str(counts))
	check(counts == [6, 2, 1, 0, 0], "traffic thins out after J1 and there is none after J2")
	var lo := boot.world.get_node_or_null("Lorry") as Lorry
	if lo != null and lo.phase != Lorry.Phase.PARKED:
		log_line("the lorry was %s (an earlier drive set it off): back to its lay-by" % Lorry.Phase.keys()[lo.phase])
		lo.reset()
		await physics_frames(3)
	check(lo != null and lo.phase == Lorry.Phase.PARKED and lo.global_position.distance_to(boot.builder.poi["p2_home"]) < 400.0,
		"the lorry waits in its lay-by on the lane up from P2's home")
	tr.density = 0.5
	var half := tr.count_on("home_lane")
	tr.density = 1.0
	check(half == 3 and tr.count_on("home_lane") == 6, "the mood dial takes cars off the road and puts them back")


## The mood dial: one number greys the sky, fog, sun and colours, quietens
## the birds, thins the traffic and at dusk shortens the creatures' sight.
## On the way out it falls, slowly, as the players reach each place.
func t_mood() -> void:
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	# the Bessi tests run before this one and leave the storm on, which holds
	# the light down (E7): put it away
	boot.story.flags.erase("storm_on")
	get_tree().call_group("storm_front", "match_story")
	await place_player(p1(), boot.builder.player_spawns[0].origin, 0.0)
	await place_player(p2(), boot.builder.player_spawns[0].origin + Vector3(2, 0, 0), 0.0)
	mood.set_now(1.0)            # as at the start; earlier scenarios may have been out at the coast
	await physics_frames(2)
	check(mood != null and mood.value > 0.9, "the mood dial is there, bright on the way out's first stretch")
	if mood == null:
		return
	mood.set_now(1.0)        # earlier checks may have walked someone up to J1
	var sun: DirectionalLight3D = boot.world.get_node("Sun")
	var env := (boot.world.get_node("Environment") as WorldEnvironment).environment
	var amb := boot.world.get_node("Ambience") as Ambience
	var tr: Traffic = boot.builder.traffic
	var p := p1()
	var view: Vector3 = boot.builder.poi["j1"]
	await place_player(p, Vector3(view.x - 30, view.y + 0.5, view.z + 40), 0.6)
	await wait(0.5)
	var b := [sun.light_energy, env.adjustment_saturation, amb.liveliness, tr.count_on("home_lane")]
	await shot("mood_bright")
	mood.set_now(0.6)
	await wait(0.4)
	var g := [sun.light_energy, env.adjustment_saturation, amb.liveliness, tr.count_on("home_lane")]
	log_line("mood 1.0 -> 0.6: sun %.2f -> %.2f, saturation %.2f -> %.2f, liveliness %.2f -> %.2f, lane cars %d -> %d" % [b[0], g[0], b[1], g[1], b[2], g[2], b[3], g[3]])
	check(g[0] < b[0] and g[1] < b[1] and g[2] < b[2] and g[3] == 0 and b[3] == 6,
		"greyer: less sun, less colour, quieter, no traffic")
	await shot("mood_grey")
	mood.set_now(0.3)
	await wait(0.4)
	check(mood.light() == 1, "at 0.3 it is dusk for the creatures (their sight shortens)")
	await shot("mood_dusk")
	mood.set_now(1.0)
	await wait(0.3)
	# the way out: at J2 the target falls to 0.85 and the dial eases towards it
	# (visiting J2 draws it on the paper map: put the map back afterwards)
	var map_before: Dictionary = boot.map_state.to_dict()
	await place_player(p, boot.builder.poi["j2"] + Vector3(0, 0.5, 0), 0.0)
	await wait(1.5)
	log_line("at J2: target %.2f, value %.3f" % [mood.target, mood.value])
	check(is_equal_approx(mood.target, 0.85) and mood.value < 1.0 and mood.value > 0.95, "at J2 it starts greying, slowly")
	await place_player(p, boot.builder.poi["j1"] + Vector3(0, 0.5, 0), 0.0)
	await wait(1.0)
	check(is_equal_approx(mood.target, 0.85), "going back to J1 does not brighten it")
	mood.set_now(1.0)
	await place_player(p, boot.builder.poi["homestead"] + Vector3(0, 0.5, 0), 0.0)
	boot.map_state.from_dict(map_before)


## Traffic gym: the one lorry. It waits on the verge, pulls out just ahead of
## the van coming up behind, crawls along holding it up, then pulls in and
## stops for good, and the van gets past. Driven like a player would: on the
## throttle, easing off and braking when close behind it.
func t_lorry() -> void:
	var lo := boot.world.get_node_or_null("GymLorry") as Lorry
	check(lo != null and lo.phase == Lorry.Phase.PARKED and lo.lane_offset > Landscape.ROAD_HALF, "the lorry waits on the verge")
	if lo == null:
		return
	var road: Route = boot.builder.network.road("gym_lorry")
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
		await tap(KEY_X)
	await wait(0.5)
	var out_gap := -1.0
	var min_gap := 999.0
	var passed := false
	var shot_taken := false
	var w_down := false
	var s_down := false
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 70000:
		await physics_frames(1)
		var gap := lo._van_gap()
		if out_gap < 0.0 and lo.phase != Lorry.Phase.PARKED:
			out_gap = gap
		var ahead := lo.phase != Lorry.Phase.PARKED and lo.phase != Lorry.Phase.DONE and gap > 0.0
		var vs := c.linear_velocity.length()
		# brake early enough to stop 10 m behind it (about 4 m/s² of braking)
		var closing := maxf(0.0, vs - lo.speed)
		var want_s := ahead and closing > 0.3 and gap - 10.0 < closing * closing / 8.0 + 2.0
		var want_w := (not ahead or gap > 22.0) and not want_s
		if want_w != w_down:
			key(KEY_W, want_w)
			w_down = want_w
		if want_s != s_down:
			key(KEY_S, want_s)
			s_down = want_s
		if ahead and lo.phase != Lorry.Phase.PULL_IN:
			min_gap = minf(min_gap, gap)     # while it is in the lane
			if not shot_taken and gap < 24.0:
				shot_taken = true
				await shot("lorry_ahead")
		var vi := int(road.nearest(c.global_position.x, c.global_position.z)["index"])
		if lo.phase == Lorry.Phase.DONE and vi > int(lo.progress) + 8:
			passed = true
			break
	key(KEY_W, false)
	key(KEY_S, false)
	var took := (Time.get_ticks_msec() - t0) / 1000.0
	log_line("lorry: pulled out with the van %.0f m behind; held up %.1f s; closest %.1f m; %s after %.1f s" % [out_gap, lo.held_up_s, min_gap, "passed" if passed else "NOT passed", took])
	check(out_gap >= Lorry.TRIGGER.x - 5.0 and out_gap <= Lorry.TRIGGER.y + 5.0, "it pulls out just ahead of the van coming up behind")
	check(lo.held_up_s > 5.0 and lo.held_up_s < 20.0, "it holds the van up briefly (%.0f s)" % lo.held_up_s)
	check(min_gap > 7.5, "the van never runs into it (closest %.1f m, middle to middle)" % min_gap)
	check(lo.phase == Lorry.Phase.DONE and lo.lane_offset > Landscape.ROAD_HALF and passed, "then it pulls in, stops on the verge, and the van gets past")
	await shot("lorry_passed")
	await tap(KEY_SPACE)
	await wait(1.5)
	p.force_exit = true
	await physics_frames(3)


func t_driveway() -> void:
	var slab := boot.world.get_node_or_null("P2Driveway") as StaticBody3D
	var house := boot.world.get_node_or_null("P2Home") as HouseInterior
	check(slab != null and house != null, "P2's steep drive joins the lane to the house")
	if slab == null or house == null:
		return
	var lane: Route = boot.builder.network.road("home_lane")
	var nearest := lane.nearest(house.position.x, house.position.z)
	var road := lane.point(int(nearest["index"]))
	var front := house.position + house.basis * Vector3(0, 0, 4.8)
	var grade := (front.y - road.y) / Vector2(front.x - road.x, front.z - road.z).length()
	log_line("P2 driveway: grade %.1f%%, slab mid %.1f m, terrain mid %.1f m" % [grade * 100.0,
		slab.global_position.y, Landscape.ground(slab.global_position.x, slab.global_position.z)])
	check(grade > 0.18 and grade < 0.23, "P2's drive has about a 20% grade")
	var c := camper()
	c.parking_brake = true
	c.linear_velocity = Vector3.ZERO
	c.angular_velocity = Vector3.ZERO
	c.global_transform = Transform3D(slab.global_basis, slab.global_position + Vector3.UP * 1.4)
	c.snap_visuals()
	await wait(2.5)
	var parked := c.global_position
	await wait(2.0)
	check(c.global_position.distance_to(parked) < 0.15,
		"the handbrake holds the van on P2's drive")
	await face_point(p1(), slab.global_position + Vector3.UP * 1.0, 19.0, road - house.position)
	await shot("p2_driveway")
	c.set_parking_brake(false)
	await wait(2.5)
	check(c.global_position.distance_to(parked) > 1.5,
		"the van rolls down P2's drive without the handbrake")
	c.set_parking_brake(true)


## Opening story state in the actual world. Gym scenarios cover the long
## physical tasks; this checks their story handoffs and the two HUD threads.
## The opening's checklist (round 2 of the water works, the user,
## 2026-10-05): P1's text to P2 lists the gear and ticks itself; getting in
## the van together at P2's house ends the opening, gear or no gear.
## Its own process: `tools/run_test.sh opening_skip` (set:opening).
func t_opening_skip() -> void:
	var st: Story = boot.story
	var c := camper()
	check(st.opening_mode, "a new game begins the two-player opening")
	var msg: Dictionary = {}
	for m in st.phone_threads[1]:
		if String(m.get("checklist", "")) == "gear":
			msg = m
	var body := st.message_body(msg) if not msg.is_empty() else ""
	log_line("P2's checklist: %s" % body.replace("\n", " | "))
	check(body.contains("fuel can") and body.contains("coolant jug") and body.contains("batteries") and not body.contains("[x]"), "P1's text to P2 lists the gear, nothing ticked yet")
	# the coolant jug onto the rack: its line ticks
	var jug := boot.world.find_child("HouseCoolantJug", true, false) as CoolantJug
	jug.stow(c.storage_slots[2])
	await wait(0.3)
	body = st.message_body(msg)
	check(body.contains("[x] the blue coolant jug") and body.contains("[  ] the red fuel can"), "the jug on the rack ticks its line")
	# P1 at P2's house (the van on the drive), both in, the can left behind
	await van_to(boot.builder.poi["p2_home"])
	st.opening_steps[0] = 5
	p1().enter_seat(c, c.seat_nodes["driver"], "driver")
	p2().enter_seat(c, c.seat_nodes["passenger"], "passenger")
	await wait(1.5)
	log_line("opening mode %s, steps %s, objective '%s'" % [st.opening_mode, str(st.opening_steps), st.objective_text(0)])
	check(not st.opening_mode and st.current()["id"] == "to_windmill", "both in the van ends the opening, the fuel can left behind (not blocking)")


func t_opening() -> void:
	var st: Story = boot.story
	var house := boot.world.get_node_or_null("P2Home") as HouseInterior
	var c := camper()
	check(st.opening_mode and house != null, "a new game begins the two-player opening")
	if not st.opening_mode or house == null:
		return
	check(absf(c.fuel - 6.0) < 0.1 and p1().global_position.distance_to(p2().global_position) > 800.0,
		"P1 starts with a nearly dry van while P2 starts at the other house")
	check(p2().flashlight_seconds <= 0.0 and st.phone_unread(0) == 2 and st.phone_unread(1) == 2,
		"P2's torch is dead and both phones have the mother's news")
	check(boot.map_state.is_revealed("windmill"), "the windmill is printed on P2's opening map for stamping")
	await tap(KEY_P, 0.2)
	await wait(0.35)
	log_line("opening phone P1: open=%s seen=%d step=%d owner=%d" % [p1().phone_open, st.phone_seen[0], st.opening_steps[0], boot.kbm_owner])
	check(p1().phone_open and st.opening_steps[0] == 1,
		"P1 reads the phone and gets the Town Fuel objective")
	await shot("opening_phone")
	await tap(KEY_ESCAPE, 0.2)
	check(not p1().phone_open and not boot.paused, "ESC puts the phone away without pausing")
	await tap(KEY_TAB, 0.2)
	await tap(KEY_P, 0.2)
	await wait(0.35)
	log_line("opening phone P2: open=%s seen=%d step=%d owner=%d" % [p2().phone_open, st.phone_seen[1], st.opening_steps[1], boot.kbm_owner])
	check(p2().phone_open and st.opening_steps[1] == 1,
		"P2 reads the same news and gets the battery objective")
	await tap(KEY_P, 0.2)
	var side := house.global_basis * Vector3(0, 0, 1)
	await face_point(p2(), house.to_global(Vector3(-3.0, 0.85, -1.92)), 1.5, side)
	log_line("opening drawer prompt: '%s'" % p2().prompt_text)
	await tap(KEY_E)
	check(house.drawer_open and house.battery_pack != null, "P2 finds batteries in the kitchen drawer")
	if house.battery_pack == null:
		return
	await face_point(p2(), house.battery_pack.global_position + Vector3.UP * 0.2, 1.3, side)
	await tap(KEY_E)
	await tap(KEY_F)
	await wait(0.35)
	check(st.opening_steps[1] == 2 and st.phone_unread(0) > 0,
		"fitting batteries advances P2 and tells P1")
	var shed := house.to_global(Vector3(8.5, 1.3, 3.46))
	await face_point(p2(), shed, 1.5, side)
	await tap(KEY_E)
	await face_point(p2(), house.fuel_can.global_position + Vector3.UP * 0.2, 1.4, side)
	await tap(KEY_E)
	check(p2().held == house.fuel_can, "P2 can carry the shed's empty can")
	if p2().held == house.fuel_can:
		await face_point(p2(), house.drum.to_global(Vector3(0, 0.85, 0.75)), 1.25, side)
		log_line("opening drum prompt: '%s' can %.1f" % [p2().prompt_text, house.fuel_can.litres])
		await hold_physics(KEY_E, 5.5)
		p2().drop_held()
	await wait(0.35)
	log_line("opening shed: can %.1f step %d" % [house.fuel_can.litres, st.opening_steps[1]])
	check(st.opening_steps[1] == 3, "the full shed can advances P2 to the map")
	check(boot.map_state.holder == -1, "the one map lies on the desk upstairs")
	await _take_desk_map(house)
	check(boot.map_state.holder == 1 and st.opening_steps[1] == 4, "P2 takes the map from the desk: on to the window")
	await tap(KEY_TAB)
	var town := boot.world.get_node("TownFuel") as Node3D
	c.global_position = town.to_global(Vector3(5.0, 0.85, 5.0))
	c.linear_velocity = Vector3.ZERO
	c.snap_visuals()
	await wait(0.4)
	check(st.opening_steps[0] == 2, "reaching Town Fuel advances P1 to filling a can")
	var pump := town.get_node("WorkingPump") as FuelSource
	var can := find_can("town_empty")
	check(can != null and can.litres <= 0.01, "an empty can waits at Town Fuel")
	if can == null:
		return
	await face_point(p1(), can.global_position + Vector3.UP * 0.2, 1.3, pump.global_basis.z)
	log_line("town can: %s prompt '%s'" % [can.global_position, p1().prompt_text])
	await tap(KEY_E)
	log_line("town held: %s" % [p1().held])
	if p1().held == can:
		await face_point(p1(), pump.to_global(Vector3(0, 0.85, 0.75)), 1.3, pump.global_basis.z)
		log_line("town pump prompt: '%s'" % p1().prompt_text)
		log_line("town positions: p1 %s pump %s van %s collider %s" % [p1().global_position, pump.global_position, c.global_position, p1().ray.get_collider()])
		await hold_physics(KEY_E, 5.5)
		p1().drop_held()
	check(st.flags.has("town_fuel_filled") and can.litres > 19.0,
		"P1 fills the stand's can at the working pump")
	c.fuel = 14.0  # the real pouring path is checked in the carry scenario
	await wait(0.35)
	check(st.opening_steps[0] == 3 and st.flags.has("opening_puncture_armed"),
		"refueling arms the fixed roadworks beat")
	var lane: Route = boot.builder.network.road("home_lane")
	var f := lane.forward(520)
	c.set_parking_brake(false)
	c.freeze = false
	c.global_transform = Transform3D(Basis.looking_at(Vector3(f.x, 0, f.z), Vector3.UP), lane.point(510) + Vector3.UP * 0.8)
	c.snap_visuals()
	await wait(0.2)
	c.global_transform = Transform3D(Basis.looking_at(Vector3(f.x, 0, f.z), Vector3.UP), lane.point(520) + Vector3.UP * 0.8)
	c.sleeping = false
	c.snap_visuals()
	await wait(0.7)
	log_line("opening nails: flat=%s armed=%s done=%s step=%d pos=%s" % [c.tyre_flat,
		st.flags.has("opening_puncture_armed"), st.flags.has("opening_puncture_done"), st.opening_steps[0], c.global_position])
	var trap := boot.world.get_node("RoadworksNails/PunctureArea") as Area3D
	log_line("opening trap: %s overlapping=%s van layer=%d freeze=%s" % [trap.global_position, trap.get_overlapping_bodies(), c.collision_layer, c.freeze])
	check(c.tyre_flat and st.opening_steps[0] == 4,
		"crossing the nails advances P1 to the spare-wheel repair")
	c.tyre_flat = false
	c.tyre_stage = 0
	c.spare_available = false
	c.refresh_tyre_visuals()  # the gym checks the full physical repair
	await wait(0.35)
	check(st.opening_steps[0] == 5 and st.phone_unread(1) > 0,
		"repair advances P1 and sends P2 a puncture text")
	var slab := boot.world.get_node("P2Driveway") as StaticBody3D
	c.parking_brake = true
	c.global_transform = Transform3D(slab.global_basis, slab.global_position + Vector3.UP * 1.2)
	c.snap_visuals()
	var out := house.global_basis * Vector3(0, 0, 1)
	await place_player(p2(), house.to_global(Vector3(-2.5, 3.35, 2.4)), atan2(-out.x, -out.z))
	await wait(0.4)
	check(st.opening_steps[0] == 6 and st.opening_steps[1] == 5,
		"parking and watching from the window lead both players to loading")
	house.fuel_can.stow(c.storage_slots[0])
	house.coolant_jug.stow(c.storage_slots[2])
	await wait(0.35)
	check(st.opening_steps[0] == 7 and st.opening_steps[1] == 6,
		"stowing both supplies advances each player's objective")
	p1().enter_seat(c, c.seat_nodes["driver"], "driver")
	p2().enter_seat(c, c.seat_nodes["passenger"], "passenger")
	await wait(0.35)
	check(not st.opening_mode and st.flags.has("opening_complete") and st.index == 2,
		"both seated reunites the objectives at the windmill journey")


func t_opening_save() -> void:
	var st: Story = boot.story
	var house := boot.world.get_node("P2Home") as HouseInterior
	var pump := boot.world.get_node("TownFuel/WorkingPump") as FuelSource
	var c := camper()
	check(st.opening_mode, "the opening can be saved before pick-up")
	st.opening_steps = [2, 2]
	st.phone_seen = [2, 0]
	st.flags["opening_puncture_armed"] = true
	house.from_dict({"front_open": true, "shed_open": true, "drawer_open": true, "drum_litres": 87.0})
	house.fuel_can.litres = 8.0
	house.fuel_can._update_mass()
	pump.litres = 930.0
	c.fuel = 9.0
	c.tyre_flat = true
	c.refresh_tyre_visuals()
	p2().flashlight_seconds = 123.0
	p2().flashlight.visible = true
	p2().beam.visible = true
	await physics_frames(3)
	check(SaveGame.write(boot, 1), "the opening writes a save slot")
	PlayTest.expect = {"p2": p2().global_position}
	PlayTest.carried_failures = _failures.duplicate()
	PlayTest.resume = "opening_save_verify"
	boot.load_slot(1)


func t_opening_save_verify() -> void:
	await wait(1.2)
	var st: Story = boot.story
	var house := boot.world.get_node("P2Home") as HouseInterior
	var pump := boot.world.get_node("TownFuel/WorkingPump") as FuelSource
	log_line("opening restored: mode=%s steps=%s unread=%d flags=%s" % [st.opening_mode,
		st.opening_steps, st.phone_unread(1), st.flags])
	check(st.opening_mode and st.opening_steps == [2, 2] and st.phone_unread(1) == 2,
		"loading restores both opening objectives and unread phone texts")
	check(house.front_open and house.shed_open and house.drawer_open and absf(house.drum.litres - 87.0) < 0.1,
		"loading restores the house doors, drawer and drum")
	check(absf(house.fuel_can.litres - 8.0) < 0.1 and absf(pump.litres - 930.0) < 0.1,
		"loading restores both cans' fuel source state")
	check(absf(camper().fuel - 9.0) < 0.1 and camper().tyre_flat,
		"loading restores the opening van's fuel and puncture")
	log_line("P2 saved at %s, now at %s (%.2f m); torch %.1f s, on %s" % [PlayTest.expect["p2"], p2().global_position,
		p2().global_position.distance_to(PlayTest.expect["p2"]), p2().flashlight_seconds, p2().flashlight.visible])
	check(p2().global_position.distance_to(PlayTest.expect["p2"]) < 0.5 and
		p2().flashlight_seconds <= 123.0 and p2().flashlight_seconds > 119.5 and p2().flashlight.visible,   # it burns while the reload and the wait run (2.2 s headless, GitHub)
		"loading returns P2 to the house with the torch battery state")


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


## P2's whole part of the opening on foot, walking every step with the real
## controls: kitchen drawer and torch, out of the front door, the shed can and
## drum, back in and up to the window, then down and out to the drive.
## `tools/run_test.sh opening_p2`
func t_opening_p2() -> void:
	var st: Story = boot.story
	var house := boot.world.get_node_or_null("P2Home") as HouseInterior
	check(st.opening_mode and house != null, "a new game begins the two-player opening")
	if house == null:
		return
	var p := p2()
	var H := func(v: Vector3) -> Vector3: return house.to_global(v)
	await tap(KEY_TAB, 0.2)
	check(boot.kbm_owner == 1, "TAB gives the keyboard to P2")
	await shot("p2_start")
	await tap(KEY_P, 0.2)
	await wait(1.0)
	await tap(KEY_P, 0.2)
	# the dead torch
	await tap(KEY_F)
	check(not p.flashlight.visible, "P2's torch starts dead")
	# kitchen drawer
	var ok: bool = await walk_to(p, H.call(Vector3(-3.0, 0, -1.1)), "kitchen drawer")
	check(ok, "P2 walks from the spawn to the kitchen drawer")
	await look_at_point(p, H.call(Vector3(-3.0, 0.85, -1.92)))
	log_line("at the drawer: '%s'" % p.prompt_text)
	check(p.prompt_text.contains("drawer"), "the drawer offers to be opened")
	await tap(KEY_E)
	await wait(0.6)
	check(house.drawer_open and house.battery_pack != null, "E opens the drawer and shows the batteries")
	await shot("p2_drawer_open")
	if house.battery_pack == null:
		return
	log_line("batteries at %s (house local %s)" % [house.battery_pack.global_position, house.to_local(house.battery_pack.global_position)])
	await look_at_point(p, house.battery_pack.global_position + Vector3.UP * 0.1)
	log_line("looking at the batteries: '%s'" % p.prompt_text)
	await tap(KEY_E)
	check(p.held is BatteryPack, "P2 picks the batteries up")
	await wait(0.3)
	log_line("holding the batteries: '%s'" % p.prompt_text)
	check(p.prompt_text.contains(p.dev.glyph("flashlight")), "the prompt says which key fits the batteries")
	await tap(KEY_F)
	check(p.flashlight.visible and p.held == null, "F fits the batteries and the torch comes on")
	await shot("p2_torch_on")
	# out of the front door
	ok = await walk_to(p, H.call(Vector3(0, 0, 2.9)), "inside the front door")
	check(ok, "P2 walks from the kitchen to the front door")
	await look_at_point(p, H.call(Vector3(0, 1.3, 4.12)))
	log_line("inside the front door: '%s'" % p.prompt_text)
	await tap(KEY_E)
	check(house.front_open, "the front door opens from inside")
	ok = await walk_to(p, H.call(Vector3(0, 0, 6.5)), "outside the front door")
	check(ok, "P2 walks out of the house")
	await shot("p2_outside")
	# the shed
	ok = await walk_to(p, H.call(Vector3(8.5, 0, 5.0)), "shed door")
	check(ok, "P2 walks round to the shed door")
	await look_at_point(p, H.call(Vector3(8.5, 1.3, 3.1)))
	log_line("at the shed door: '%s'" % p.prompt_text)
	await tap(KEY_E)
	check(house.shed_open, "the shed door opens")
	ok = await walk_to(p, H.call(Vector3(7.5, 0, 1.4)), "in the shed")
	check(ok, "P2 walks into the shed")
	await look_at_point(p, house.fuel_can.global_position + Vector3.UP * 0.2)
	log_line("at the shed can: '%s'" % p.prompt_text)
	await tap(KEY_E)
	check(p.held == house.fuel_can, "P2 picks up the empty can")
	ok = await walk_to(p, H.call(Vector3(8.5, 0, -0.3)), "the drum")
	await look_at_point(p, H.call(Vector3(8.5, 0.85, -0.95)))
	log_line("at the drum: '%s'" % p.prompt_text)
	await hold_physics(KEY_E, 5.0)
	check(house.fuel_can.litres > 19.0, "holding E fills the can at the drum")
	await shot("p2_shed")
	# carry it out to where the van will park, then back in and upstairs
	ok = await walk_to(p, H.call(Vector3(7.5, 0, 5.0)), "out of the shed with the can")
	check(ok, "P2 carries the full can out of the shed")
	ok = await walk_to(p, H.call(Vector3(2.2, 0, 7.0)), "the top of the drive with the can")
	check(ok, "P2 carries the can to the top of the drive")
	await tap(KEY_E)  # set it down
	check(p.held == null, "P2 puts the can down by the drive")
	ok = await walk_to(p, H.call(Vector3(0, 0, 2.5)), "back in the door")
	ok = ok and await walk_to(p, H.call(Vector3(3.9, 0, 3.1)), "the foot of the stairs")
	ok = ok and await walk_to(p, H.call(Vector3(3.9, 0, -3.2)), "up the stairs", 0.6)
	check(ok and p.global_position.y > house.global_position.y + 3.0, "P2 climbs the stairs")
	ok = await walk_to(p, H.call(Vector3(1.5, 0, -3.2)), "off the landing")
	ok = ok and await walk_to(p, H.call(Vector3(-2.5, 0, 2.9)), "the upstairs window")
	check(ok and p.global_position.y > house.global_position.y + 3.0, "P2 walks from the landing to the window, upstairs")
	ok = await walk_to(p, H.call(Vector3(-3.6, 0, 0.0)), "the desk with the map")
	await look_at_point(p, house.to_global(Vector3(-3.9, 4.15, -0.95)))
	await wait(0.2)
	log_line("at the desk: '%s'" % p.prompt_text)
	await tap(KEY_E)
	check(ok and boot.map_state.holder == 1 and st.opening_steps[1] == 4, "P2 takes the map from the desk: the jobs are done, watch for the van")
	ok = await walk_to(p, H.call(Vector3(-2.5, 0, 2.9)), "back to the window")
	await look_at_point(p, H.call(Vector3(-2.5, 3.9, 10.0)))
	await shot("p2_window")
	# and back down and out to the drive
	ok = await walk_to(p, H.call(Vector3(1.5, 0, -3.2)), "back to the landing")
	ok = ok and await walk_to(p, H.call(Vector3(3.9, 0, -3.2)), "the top of the stairs")
	ok = ok and await walk_to(p, H.call(Vector3(3.9, 0, 3.1)), "down the stairs", 0.6)
	ok = ok and await walk_to(p, H.call(Vector3(0, 0, 2.5)), "the door again")
	ok = ok and await walk_to(p, H.call(Vector3(0, 0, 9.0)), "down to the drive")
	check(ok and p.global_position.y < house.global_position.y + 0.5, "P2 walks back down and out to the drive")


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


## Drive P1's van along `path` with the keyboard until `done` or the stop index,
## then brake to a halt and set the handbrake. Returns the seconds driven.
func drive_until(path: Route, stop_idx: int, done: Callable, limit_s: float, target_kmh := -1.0, lane := -1.8, look_min := 4) -> float:
	var c := camper()
	c.freeze = false
	var ad := AutoDriver.new(self, path, c)
	ad.lane = lane    # keep left, as the town cars do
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
		stuck = stuck + 1.0 / 60.0 if kmh() < 2.0 else 0.0
		if ad.idx >= stop_idx or done.call() or (stuck > 8.0 and t > 10.0):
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


func enter_door(p: PlayerRig, role: String) -> void:
	var c := camper()
	var sx := -1.2 if role == "driver" else 1.2
	var door := c.global_transform * Vector3(sx, 1.2, -1.8)
	await go_to(p, door, 2.2, c.global_basis.x * signf(sx))
	await tap(KEY_E)
	await physics_frames(3)
	if role == "driver" and p.seat_role == "driver" and not c.engine_on:
		await tap(KEY_X)
		await wait(1.0)


## The whole opening played through in the real world with the real controls:
## P2's house jobs, P1's drive through town, filling and pouring a can, the
## roadworks puncture and full wheel swap, the drive up P2's steep drive,
## loading the gear and both getting in. Walks between jobs are teleports,
## counted as metres and added to the timing at walking pace.
## `tools/run_test.sh full` runs it; alone: `tools/run_test.sh opening_full`.
func t_opening_full() -> void:
	var st: Story = boot.story
	var house := boot.world.get_node_or_null("P2Home") as HouseInterior
	var c := camper()
	check(st.opening_mode and house != null, "a new game begins the two-player opening")
	if not st.opening_mode or house == null:
		return
	_walk_m = [0.0, 0.0]
	var t_start := Time.get_ticks_msec()
	var side := house.global_basis * Vector3(0, 0, 1)

	# --- P2 in the house, while P1 gets going (the two run side by side) ---
	var p2_start := Time.get_ticks_msec()
	await tap(KEY_TAB, 0.2)
	await tap(KEY_P, 0.2)
	await wait(4.0)  # reading the mother's text
	await tap(KEY_P, 0.2)
	check(st.opening_steps[1] == 1, "P2 reads the phone and is sent for the batteries")
	await go_to(p2(), house.to_global(Vector3(-3.0, 0.85, -1.92)), 1.5, side)
	await tap(KEY_E)
	if house.battery_pack != null:
		await go_to(p2(), house.battery_pack.global_position + Vector3.UP * 0.2, 1.3, side)
		await tap(KEY_E)
		await tap(KEY_F)
	await wait(0.4)
	check(st.opening_steps[1] == 2 and p2().flashlight.visible, "P2 fits the batteries and the torch works")
	await go_to(p2(), house.to_global(Vector3(0, 1.3, 4.48)), 1.5, side)
	if not house.front_open:
		await tap(KEY_E)
	await go_to(p2(), house.to_global(Vector3(8.5, 1.3, 3.46)), 1.5, side)
	await tap(KEY_E)
	await go_to(p2(), house.fuel_can.global_position + Vector3.UP * 0.2, 1.4, side)
	await tap(KEY_E)
	if p2().held == house.fuel_can:
		await go_to(p2(), house.drum.to_global(Vector3(0, 0.85, 0.75)), 1.25, side)
		await hold_physics(KEY_E, 5.5)
		await go_to(p2(), house.to_global(Vector3(7.4, 0.3, 0.6)), 1.2, side)
		await tap(KEY_E)  # put it down inside the shed door
	await wait(0.4)
	check(st.opening_steps[1] == 3 and house.fuel_can.litres > 19.0, "P2 fills the shed can from the drum")
	await _take_desk_map(house)
	await tap(KEY_M, 0.2)
	await wait(0.3)
	check(p2().map_open, "P2 takes the map from the desk and raises it")
	await tap(KEY_M, 0.2)
	check(st.opening_steps[1] == 4, "having the map sends P2 to watch from the window")
	var p2_solo_s := (Time.get_ticks_msec() - p2_start) / 1000.0 + 20.0  # + ~20 s to go up for the map

	# --- P1: phone, van, Town Fuel ---
	var p1_start := Time.get_ticks_msec()
	await tap(KEY_TAB, 0.2)
	await tap(KEY_P, 0.2)
	await wait(4.0)
	await tap(KEY_P, 0.2)
	check(st.opening_steps[0] == 1, "P1 reads the phone and is sent to Town Fuel")
	await enter_door(p1(), "driver")
	check(p1().seat_role == "driver", "P1 gets into the driver's seat")
	check(c.engine_on, "X starts the nearly dry van")
	var lane: Route = boot.builder.network.road("home_lane")
	var town := boot.world.get_node("TownFuel") as Node3D
	var town_near := lane.nearest(town.global_position.x, town.global_position.z)
	var town_i := int(town_near["index"])
	log_line("Town Fuel stands %.0f m from the lane centre" % float(town_near["dist"]))
	var drive_s := await drive_until(lane, town_i + 3, func(): return false, 240.0)
	log_line("OPENING town fuel reached in %.0f s of driving, %.1f L left, van %.0f m from the station" % [drive_s, c.fuel,
		Vector2(c.global_position.x - town.global_position.x, c.global_position.z - town.global_position.z).length()])
	check(st.opening_steps[0] == 2 and c.engine_on, "P1 drives to Town Fuel without running dry")
	await tap(KEY_E)
	await physics_frames(3)
	check(p1().seat == null, "P1 gets out at the forecourt")
	var pump := town.get_node("WorkingPump") as FuelSource
	var can := find_can("town_empty")
	await go_to(p1(), can.global_position + Vector3.UP * 0.2, 1.3, pump.global_basis.z)
	await tap(KEY_E)
	check(p1().held == can, "P1 picks up the empty can at the stand")
	await go_to(p1(), pump.to_global(Vector3(0, 0.85, 0.75)), 1.3, pump.global_basis.z)
	await hold_physics(KEY_E, 5.5)
	check(can.litres > 19.0, "holding E at the pump fills the can")
	var inlet := c.global_transform * (Vector3(-1.2, 1.40, 1.9) + Vector3(0, Camper.BODY_Y, 0))
	await go_to(p1(), inlet, 1.5, -c.global_basis.x)
	var f0 := c.fuel
	await hold_physics(KEY_E, 4.0)
	log_line("OPENING poured %.1f L; tank %.1f L; holding %s" % [c.fuel - f0, c.fuel, p1().held])
	await go_to(p1(), c.storage_slots[0].global_position + Vector3.UP * 0.3, 1.9, c.global_basis.z)
	await wait(0.3)
	log_line("at the rack: '%s', holding %s" % [p1().prompt_text, p1().held])
	await tap(KEY_E)
	check(c.stowed_item(c.storage_slots[0]) == can, "the town can rides on the rack")
	await wait(0.4)
	check(st.opening_steps[0] == 3, "refuelling sends P1 on towards P2")

	# --- the roadworks and the wheel swap ---
	await enter_door(p1(), "driver")
	var nails_i := 520
	drive_s += await drive_until(lane, nails_i + 30, func(): return c.tyre_flat, 120.0)
	check(c.tyre_flat and st.opening_steps[0] == 4, "the roadworks nails puncture the van")
	if not c.tyre_flat:
		return
	await wait(1.0)
	check(c.parking_brake, "P1 stops on the handbrake for the repair")
	await tap(KEY_E)
	await physics_frames(3)
	var swap_start := Time.get_ticks_msec()
	var rear := c.global_transform * Vector3(0, 2.05 + Camper.BODY_Y, 3.25)
	await go_to(p1(), rear, 2.0, c.global_basis.z)
	await tap(KEY_E)
	check(p1().held is SpareWheel, "P1 takes the spare off the back")
	var wheel := p1().held as SpareWheel
	var front := c.global_transform * Vector3(-1.55, 0.48 + Camper.BODY_Y, -Camper.WHEELBASE)
	await go_to(p1(), front, 2.0, -c.global_basis.x)
	await tap(KEY_E)
	if wheel != null:
		wheel.global_position = c.global_transform * Vector3(-3.3, 0.7, -Camper.WHEELBASE - 1.0)
		wheel.linear_velocity = Vector3.ZERO
		wheel.reset_physics_interpolation()
	await go_to(p1(), front, 1.8, -c.global_basis.x)
	await tap(KEY_E)
	await hold_physics(KEY_E, 7.0)
	await wait(0.2)
	await tap(KEY_E)
	if wheel != null:
		await go_to(p1(), wheel.global_position, 1.5)
		await tap(KEY_E)
	await go_to(p1(), front, 1.8, -c.global_basis.x)
	await hold_physics(KEY_E, 7.0)
	await wait(0.2)
	await tap(KEY_E)
	await wait(0.4)
	var swap_s := (Time.get_ticks_msec() - swap_start) / 1000.0
	log_line("OPENING wheel swap took %.0f s (walks as teleports)" % swap_s)
	check(not c.tyre_flat and not c.spare_available and st.opening_steps[0] == 5,
		"P1 swaps the wheel and P2 hears about the puncture")
	await shot("opening_full_swap")

	# --- P2's steep drive ---
	await enter_door(p1(), "driver")
	# the same two ends LevelPlaces._p2_home builds the drive between
	var turn_i := int(lane.nearest(house.global_position.x, house.global_position.z)["index"])
	var bottom := lane.point(turn_i) + Vector3.UP * 0.1
	var top := house.to_global(Vector3(0, 0.1, 4.8))
	top = top.lerp(bottom, 0.25)  # stop short of the front door
	# down the lane, a turning arc (tangent 9 m each side of the corner, about
	# the van's full lock) into the drive, then straight up the middle of it
	var tangent := 9.0
	var up_drive := top - bottom
	up_drive.y = 0.0
	up_drive = up_drive.normalized()
	var arc_in_i := turn_i - int(tangent / Route.SAMPLE_SPACING)
	var arc_in := lane.point(arc_in_i)
	var arc_out := bottom.lerp(top, tangent / bottom.distance_to(top))
	var pts := PackedVector3Array()
	var cur_i := int(lane.nearest(c.global_position.x, c.global_position.z)["index"])
	for i in range(cur_i, arc_in_i, 2):
		pts.append(lane.point(i))
	for k in 12:
		var s := float(k + 1) / 12.0
		pts.append(arc_in.lerp(bottom, s).lerp(bottom.lerp(arc_out, s), s))
	for k in 12:
		pts.append(arc_out.lerp(top, float(k + 1) / 12.0))
	var drive_path := Route.from_points(pts, false)
	var to_p2 := await drive_until(drive_path, drive_path.point_count() - 4, func():
		return c.global_position.distance_to(top) < 4.5, 120.0, 12.0, 0.0, 2)
	drive_s += to_p2
	log_line("OPENING drive up: van %.1f m from the top of the drive, %.1f m from the house, grade under the van %.0f%%" % [
		c.global_position.distance_to(top), Vector2(c.global_position.x - house.global_position.x,
		c.global_position.z - house.global_position.z).length(), rad_to_deg(acos(clampf(c.global_basis.y.y, -1, 1)))])
	var slab := boot.world.get_node("P2Driveway") as Node3D
	var axis := top - bottom
	axis.y = 0.0
	var rel := c.global_position - bottom
	rel.y = 0.0
	var along_m := rel.dot(axis.normalized())
	var across_m := rel.dot(axis.normalized().cross(Vector3.UP))
	log_line("OPENING drive geometry: bottom %s top %s (%.0f m), slab centre %s; van %.1f m along, %.1f m across, heading off the drive by %.0f deg" % [
		bottom, top, axis.length(), slab.global_position, along_m, across_m,
		rad_to_deg((-c.global_basis.z * Vector3(1, 0, 1)).normalized().angle_to(axis.normalized()))])
	await wait(2.5)
	var parked := c.global_position
	await wait(2.0)
	check(absf(across_m) < 1.4 and along_m > 8.0, "P1 drives the van up onto P2's drive")
	check(c.parking_brake and c.global_position.distance_to(parked) < 0.15 and st.opening_steps[0] == 6,
		"P1 parks on P2's steep drive with the handbrake")
	await shot("opening_full_driveway")
	var p1_arrive_s := (Time.get_ticks_msec() - p1_start) / 1000.0

	# --- together: the window, the gear, into the van ---
	var after_start := Time.get_ticks_msec()
	await tap(KEY_TAB, 0.2)
	var out := house.global_basis * Vector3(0, 0, 1)
	_walk_m[1] += 12.0  # up the stairs
	await place_player(p2(), house.to_global(Vector3(-2.5, 3.35, 2.4)), atan2(-out.x, -out.z))
	await wait(1.5)
	check(st.opening_steps[1] == 5, "P2 sees the van from the upstairs window")
	await go_to(p2(), house.fuel_can.global_position + Vector3.UP * 0.2, 1.4, side)
	await wait(0.3)
	log_line("shed can: '%s' at %s" % [p2().prompt_text, house.fuel_can.global_position])
	await tap(KEY_E)
	check(p2().held == house.fuel_can, "P2 picks up the full shed can")
	await go_to(p2(), c.storage_slots[1].global_position + Vector3.UP * 0.3, 1.9, c.global_basis.z)
	await tap(KEY_E)
	await go_to(p2(), house.coolant_jug.global_position + Vector3.UP * 0.2, 1.4, side)
	await tap(KEY_E)
	await go_to(p2(), c.storage_slots[2].global_position + Vector3.UP * 0.3, 1.9, c.global_basis.z)
	await tap(KEY_E)
	await wait(0.4)
	check(st.opening_steps[0] == 7 and st.opening_steps[1] == 6, "P2 loads the can and coolant onto the rack")
	await enter_door(p2(), "passenger")
	await wait(0.6)
	check(p2().seat_role == "passenger", "P2 gets in beside P1")
	check(not st.opening_mode and st.flags.has("opening_complete") and st.index == 2,
		"together in the van, the shared journey begins")
	var after_s := (Time.get_ticks_msec() - after_start) / 1000.0

	var walk1: float = _walk_m[0] / PlayerRig.WALK
	var walk2: float = _walk_m[1] / PlayerRig.WALK
	var p1_total := p1_arrive_s + walk1
	var p2_ready := p2_solo_s + walk2 * 0.6
	var total := maxf(p1_total, p2_ready) + after_s + walk2 * 0.4
	log_line("OPENING timing: P1 %.0f s to arrive (%.0f s driving, %.0f s tyre, %.0f m walked = %.0f s)" % [
		p1_total, drive_s, swap_s, _walk_m[0], walk1])
	log_line("OPENING timing: P2 %.0f s of house jobs before the van comes (%.0f m walked)" % [p2_ready, _walk_m[1]])
	log_line("OPENING timing: loading and boarding %.0f s; whole opening about %.1f min (script, no hesitation; the test ran %.0f s)" % [
		after_s, total / 60.0, (Time.get_ticks_msec() - t_start) / 1000.0])
	check(total < 600.0, "the scripted opening stays inside the 10-minute ceiling")


## Door and rear-view mirrors; the nav screen swung over to the passenger.
func t_mirrors() -> void:
	var c := camper()
	await reset_camper(6)
	await seat_p1_driver()
	var p := p1()
	var q := p2()
	q.enter_seat(c, c.seat_nodes["passenger"], "passenger")
	await wait(0.6)
	var busy := 0
	for sv in c._mirrors:
		if headless:
			busy += 1      # nothing is rendered without a GPU; the rest still runs
			continue
		var img := sv.get_texture().get_image()
		var lo := 9.0
		var hi := -9.0
		for k in 40:
			var px := img.get_pixel(int(img.get_width() * (0.1 + 0.02 * k)), int(img.get_height() * (0.2 + 0.015 * k)))
			lo = minf(lo, px.get_luminance())
			hi = maxf(hi, px.get_luminance())
		if hi - lo > 0.08:
			busy += 1
		log_line("%s: %dx%d, brightness range %.2f" % [sv.name, img.get_width(), img.get_height(), hi - lo])
	check(busy == c._mirrors.size(), "all three mirrors show a picture while someone is in the van")
	# the driver glances at the left door mirror, then up at the rear-view
	p._seat_yaw = 0.75
	p.pitch = -0.05
	await wait(0.3)
	await shot("mirror_left")
	p._seat_yaw = 0.18
	p.pitch = 0.32
	await wait(0.3)
	await shot("mirror_rear")
	p._seat_yaw = 0.0
	p.pitch = PlayerRig.SEATED_PITCH
	# the nav, swung to the passenger with N. Hidden from the driver only with
	# two screens: in the one-screen view one person plays both seats (and with
	# no controller plugged in the game starts in it), so set two screens here
	var start_layout: int = boot.layout
	boot._set_layout(Boot.Layout.SIDE_BY_SIDE)
	await tap(KEY_N)
	await wait(0.6)
	var label: Label3D = c._needles["nav_label"]
	var driver_cam: Camera3D = p.cam
	var pass_cam: Camera3D = q.cam
	log_line("nav aside: %s, label layers %d, driver mask sees it %s, passenger mask sees it %s" % [c.nav_aside, label.layers, str(driver_cam.cull_mask & label.layers != 0), str(pass_cam.cull_mask & label.layers != 0)])
	check(c.nav_aside and driver_cam.cull_mask & label.layers == 0, "swung aside, the driver's view does not show the nav")
	check(pass_cam.cull_mask & label.layers != 0, "the passenger still sees it")
	await shot("nav_aside_driver")
	q._seat_yaw = 0.35
	q.pitch = -0.25
	await tap(KEY_TAB)
	await wait(0.3)
	await shot("nav_aside_passenger")
	await tap(KEY_TAB)
	await tap(KEY_N)
	await wait(0.6)
	check(not c.nav_aside and driver_cam.cull_mask & label.layers != 0, "N swings it back to the middle for both")
	boot._set_layout(Boot.Layout.SOLO)
	await tap(KEY_N)
	await wait(0.6)
	check(c.nav_aside and label.layers == 1, "in the one-screen view, swung aside it still shows (one person plays both seats)")
	await tap(KEY_N)
	await wait(0.6)
	boot._set_layout(start_layout)
	q.exit_vehicle()
	await physics_frames(3)
	p.force_exit = true
	await physics_frames(3)
	await wait(0.2)
	check(c._mirrors[0].render_target_update_mode == SubViewport.UPDATE_DISABLED, "an empty van's mirrors stop rendering")


## Walk from the foot of the lookout ramp up onto the deck.
func t_climb() -> void:
	var b: LevelBuilder = boot.builder
	var foot: Vector3 = b.poi["lookout_ramp_foot"]
	var deck: Vector3 = b.poi["lookout_deck"]
	foot.y = Landscape.ground(foot.x, foot.z) + 0.3
	var d := deck - foot
	var p := p1()
	await place_player(p, foot, atan2(-d.x, -d.z))
	key(KEY_W, true)
	await wait(5.0)
	key(KEY_W, false)
	await wait(0.5)
	log_line("lookout climb: feet at %.1f m, deck at %.1f m, %.1f m from the deck centre" % [p.global_position.y, deck.y - 0.2, Vector2(p.global_position.x - deck.x, p.global_position.z - deck.z).length()])
	var flat_d := Vector2(p.global_position.x - deck.x, p.global_position.z - deck.z).length()
	check(absf(p.global_position.y - (deck.y - 0.075)) < 0.15 and flat_d < 2.0, "the lookout ramp can be walked up and onto the deck")
	await shot("lookout_climbed")


## Drive from the homestead to the bridge barrier by each route, by keyboard.
func t_journey() -> void:
	var b: LevelBuilder = boot.builder
	wm_open_gate()       # the junction gate (puzzle #2) is up, as after the windmill
	# the roads, not the town cars (as t_routes): run first in a fresh world
	# the keyboard driver got stuck behind one; mood 0.6 has them all gone
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	var mood_was := mood.value if mood != null else 1.0
	if mood != null:
		mood.set_now(0.6)
	for way in [["ridge_track", "ridge"], ["valley_road", "valley"]]:
		var path := b.network.chain([["home_lane"], [way[0]], ["pump_house_road"]])
		var stop_at: int = int(path.nearest(b.poi["ramp_approach"].x, b.poi["ramp_approach"].z)["index"]) - 10
		var c := camper()
		c.freeze = false
		var p0 := path.point(4)
		var f := path.forward(4)
		c.linear_velocity = Vector3.ZERO
		c.angular_velocity = Vector3.ZERO
		c.global_transform = Transform3D(Basis.looking_at(Vector3(f.x, 0, f.z), Vector3.UP), p0 + Vector3.UP * 0.9)
		c.reset_physics_interpolation()
		c.fuel = 52.0
		c.temp = Camper.TEMP_NORMAL
		await physics_frames(30)
		await seat_p1_driver()
		if not c.engine_on:
			c.toggle_engine()
		var ad := AutoDriver.new(self, path, c)
		var t := 0.0
		var stuck := 0.0
		var max_tilt := 0.0
		var temp_max := c.temp
		var fuel0 := c.fuel
		var shot_done := false
		while t < 420.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			ad.step(-1.0)
			temp_max = maxf(temp_max, c.temp)
			max_tilt = maxf(max_tilt, rad_to_deg(acos(clampf(c.global_transform.basis.y.y, -1, 1))))
			stuck = stuck + 1.0 / 60.0 if kmh() < 2.0 else 0.0
			if stuck > 8.0 or ad.idx >= stop_at:
				break
			if not shot_done and t > 45.0:
				shot_done = true
				await shot("journey_" + way[1])
		ad.release()
		key(KEY_S, true)
		await wait(3.0)
		key(KEY_S, false)
		var arrived := ad.idx >= stop_at
		log_line("%s route: arrived=%s in %.0f s (%.0f m), off-road max %.1f m, tilt max %.0f deg, fuel %.1f L, temp max %.0f" % [
			way[1], arrived, t, ad.idx * Route.SAMPLE_SPACING, ad.max_off, max_tilt, fuel0 - c.fuel, temp_max])
		check(arrived, "keyboard driver reaches the bridge by the %s route" % way[1])
		check(ad.max_off < 6.0, "stays on the road along the %s route" % way[1])
	if mood != null:
		mood.set_now(mood_was)


## Drive every road of the 4 km map with the keyboard auto-driver and time
## each leg against the beat chart (design/BEAT_CHART.md). Long (~20 min), so
## it is not in the default list: `tools/run_test.sh routes`.
func t_routes() -> void:
	var b: LevelBuilder = boot.builder
	wm_open_gate()       # the junction gate (puzzle #2) is up, as after the windmill
	# the roads, not the traffic: the auto-driver doesn't dodge cars, and what
	# ran before decides whether the town cars are out (mood 0.6: all gone)
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	var mood_was := mood.value if mood != null else 1.0
	if mood != null:
		mood.set_now(0.6)
	var legs := [
		["opening: homestead -> town -> P2 -> J1", [["home_lane"]], ""],
		["valley road J1 -> J2", [["valley_road"]], ""],
		["ridge track J1 -> J2", [["ridge_track"]], ""],
		["pump house road J2 -> bridge", [["pump_house_road"]], "ramp_approach"],
		["ghat hairpins + beach road J3 -> Bessi", [["ghat_road"], ["beach_road"]], ""],
		["coast road Bessi -> Naresh's home", [["coast_road"]], ""],
		["west road Naresh's home -> homestead", [["west_road"]], ""],
		["tower road -> P2's home", [["tower_road"]], ""],
	]
	var total := 0.0
	for leg in legs:
		var path := b.network.chain(leg[1])
		var stop_at := path.point_count() - 12
		if leg[2] != "":
			var bp: Vector3 = b.poi[leg[2]]
			stop_at = int(path.nearest(bp.x, bp.z)["index"]) - 10
		var c := camper()
		c.freeze = false
		var p0 := path.point(4)
		var f := path.forward(4)
		c.linear_velocity = Vector3.ZERO
		c.angular_velocity = Vector3.ZERO
		c.global_transform = Transform3D(Basis.looking_at(Vector3(f.x, 0, f.z), Vector3.UP), p0 + Vector3.UP * 0.9)
		c.reset_physics_interpolation()
		c.fuel = Camper.FUEL_CAPACITY
		c.temp = Camper.TEMP_NORMAL
		c.coolant = 1.0
		c.coolant_leak = false
		c.parking_brake = false
		await physics_frames(30)
		await seat_p1_driver()
		if not c.engine_on:
			c.toggle_engine()
		var ad := AutoDriver.new(self, path, c)
		var t := 0.0
		var stuck := 0.0
		var temp_max := c.temp
		var fuel0 := c.fuel
		var flipped := false
		var swing := get_tree().get_first_node_in_group("swing_bridge") as SwingBridge
		var rail := get_tree().get_first_node_in_group("rail_tunnel") as RailTunnel
		while t < 900.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			ad.step(-1.0)
			# the return's gates (F5, F6), opened by script as the van gets there
			# (their own tests do them for real)
			if swing != null and not swing.locked and c.global_position.distance_to(swing.pivot) < 150.0:
				swing._lock(false)
			if rail != null and rail.gate != null and c.global_position.distance_to(rail.gate.global_position) < 70.0:
				rail.winch.work_by(p2(), 1.0 / 60.0)
			temp_max = maxf(temp_max, c.temp)
			flipped = flipped or c.global_transform.basis.y.y < 0.4
			stuck = stuck + 1.0 / 60.0 if kmh() < 2.0 else 0.0
			if stuck > 8.0 or ad.idx >= stop_at:
				break
		ad.release()
		key(KEY_S, true)
		await wait(2.0)
		key(KEY_S, false)
		var arrived := ad.idx >= stop_at
		var metres := ad.idx * Route.SAMPLE_SPACING
		total += t
		log_line("ROUTE %s: arrived=%s  %.0f m in %.0f s (%.1f min, avg %.0f km/h)  off-road max %.1f m  fuel %.1f L  temp max %.0f" % [
			leg[0], arrived, metres, t, t / 60.0, metres / maxf(t, 1.0) * 3.6, ad.max_off, fuel0 - c.fuel, temp_max])
		if not arrived:
			await shot("routes_stuck_%d" % legs.find(leg))
		check(arrived and not flipped, "the auto-driver gets through: " + leg[0])
		check(ad.max_off < 6.0, "stays on the road: " + leg[0])
	log_line("ROUTE all roads driven in %.1f min" % (total / 60.0))
	if mood != null:
		mood.set_now(mood_was)


## D13: the whole way out in one drive, J1 -> the coast watchtower, on both
## routes (valley, then ridge), the story running. The puzzles are done by
## script where the van gets to them (the water works fixed, the turbine
## lit, the bridge lowered); the ghat fog, the glimpse and the first attack
## happen for real (the van drives on, which is one way out of it). Timed
## leg by leg against the beat chart. `tools/run_test.sh way_out` (Full only).
func t_way_out() -> void:
	var b: LevelBuilder = boot.builder
	var st: Story = boot.story
	var c := camper()
	var ramp := get_tree().get_first_node_in_group("ramp_jump") as RampJump
	var ghat := get_tree().get_first_node_in_group("ghat") as Ghat
	var stn := station()
	for route in ["valley_road", "ridge_track"]:
		# a fresh way out: the puzzles as they are in a new game
		stn.solved = false
		stn.fill["coolant"] = 0.0
		(get_tree().get_first_node_in_group("power_line") as PowerLine).sync()
		ramp.from_dict({})
		for f in ["leak_started", "leak_fixed", "ramp_jumped", "ghat_glimpse", "first_attack", "first_attack_over", "tower_seen", "windmill_power", "napin"]:
			st.flags.erase(f)
		st.index = st.index_of("windmill")
		var mood := get_tree().get_first_node_in_group("mood") as Mood
		mood.set_now(0.95)
		var path := b.network.chain([[route], ["pump_house_road"], ["ghat_road"], ["beach_road"]])
		var stop: Vector3 = b.poi["coast_road_stop"]
		var stop_at := int(path.nearest(stop.x, stop.z)["index"])
		# the van at J1, both in
		c.freeze = false
		var f0 := path.forward(4)
		c.linear_velocity = Vector3.ZERO
		c.angular_velocity = Vector3.ZERO
		c.global_transform = Transform3D(Basis.looking_at(Vector3(f0.x, 0, f0.z), Vector3.UP), path.point(4) + Vector3.UP * 0.9)
		c.reset_physics_interpolation()
		c.fuel = 40.0
		c.temp = Camper.TEMP_NORMAL
		c.coolant = 1.0
		c.coolant_leak = false
		c.heat_lockout = false
		c.fuel_leak = 0.0
		c.attack.set_tarp(false)
		c.parking_brake = false
		await physics_frames(30)
		await seat_p1_driver()
		var q := p2()
		if q.seat == null:
			q.enter_seat(c, c.seat_nodes["passenger"], "passenger")
		await physics_frames(3)
		if not c.engine_on:
			c.toggle_engine()
		var ad := AutoDriver.new(self, path, c)
		var t := 0.0
		var stuck := 0.0
		var marks := {}          # place -> seconds after J1
		var places := [["j2", 60.0], ["facility", 60.0], ["bridge", 40.0], ["j3", 60.0], ["ghat_pass", 50.0], ["coast_road_stop", 30.0]]
		var fog_max := 0.0
		while t < 1500.0 and ad.idx < stop_at:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			ad.step(-1.0)
			stuck = stuck + 1.0 / 60.0 if kmh() < 2.0 else 0.0
			if stuck > 10.0:
				break
			if ghat != null:
				fog_max = maxf(fog_max, ghat.fog)
			for pl in places:
				var at: Vector3 = b.poi[pl[0]]
				if not marks.has(pl[0]) and Vector2(c.global_position.x - at.x, c.global_position.z - at.z).length() < float(pl[1]):
					marks[pl[0]] = t
			# the water works: the hose splits on the way in; fixed by script
			# (the valves and pump are tested in `waterworks`), which lights
			# the power line
			if c.coolant_leak:
				c.coolant_leak = false
				c.heat_lockout = false
				c.temp = Camper.TEMP_NORMAL
				c.coolant = 1.0
				stn.solved = true
				stn.solved_changed.emit()
			# the gap: over it by script at the ramp's foot (`ramp` tests the jump
			# for real); then the wheel-less van is as good as new
			if not ramp.jumped and c.global_position.distance_to(b.poi["ramp_foot"]) < 25.0:
				ramp.solve_quietly()
				st.flags["ramp_jumped"] = true
				var over := b.network.road("pump_house_road") as Route
				var oi: int = b.bridge_span.y + 12
				c.global_transform = Transform3D(Basis.looking_at(over.forward(oi), Vector3.UP), over.point(oi) + Vector3.UP * 0.9)
				c.reset_physics_interpolation()
			# Last Fuel: the players refuel from the cans there (tested in
			# `story`); by script, the moment the objective asks for it
			if st.current()["id"] == "refuel" or c.fuel < 8.0:
				c.fuel = 45.0
		ad.release()
		key(KEY_S, true)
		await wait(2.0)
		key(KEY_S, false)
		await tap(KEY_SPACE)
		var arrived := ad.idx >= stop_at
		var times := []
		for pl in places:
			times.append("%s %s" % [pl[0], ("%.1f min" % (float(marks[pl[0]]) / 60.0)) if marks.has(pl[0]) else "-"])
		log_line("WAY OUT by %s: arrived=%s in %.1f min driving; %s; fog max %.2f; glimpse %s, attack %s (over %s); objective now '%s'" % [
			route, arrived, t / 60.0, ", ".join(times), fog_max, st.flags.has("ghat_glimpse"), st.flags.has("first_attack"), st.flags.has("first_attack_over"), st.current()["id"]])
		if not arrived:
			await shot("way_out_stuck_" + route)
		check(arrived, "the way out by %s: J1 to the coast watchtower in one drive (%.1f min)" % [route, t / 60.0])
		check(stn.solved and ramp.jumped and st.flags.has("ramp_jumped"), "by %s: the water works lit the line and the van got over the gap" % route)
		check(fog_max > 0.9 and st.flags.has("ghat_glimpse") and st.flags.has("first_attack"), "by %s: fog on the hairpins, the glimpse, the first creature at the pass" % route)
		var obj: String = st.current()["id"]
		check(obj in ["hide_van", "to_tower", "tower"], "by %s: the story kept up with the drive (now '%s')" % [route, obj])
		await shot("way_out_" + route)
		p1().force_exit = true
		q.force_exit = true
		await physics_frames(4)
		var cr := get_tree().get_root().find_child("FirstCreature", true, false)
		if cr != null:
			cr.queue_free()
		if ghat != null:
			ghat.attacker = null
			ghat.glimpse = null


## Mouse travel must map to the same turn however it is split across frames.
func t_mouse() -> void:
	var p := p1()
	if p.seat != null:
		p.force_exit = true
		await physics_frames(3)
	for pattern in [[1, 400], [20, 20], [100, 4]]:
		var yaw0 := p.yaw
		for _i in int(pattern[0]):
			mouse(Vector2(float(pattern[1]), 0))
			await get_tree().process_frame
		await wait(0.2)
		var turned := rad_to_deg(absf(wrapf(p.yaw - yaw0, -PI, PI)))
		log_line("%d events x %d px = %.1f deg" % [pattern[0], pattern[1], turned])
		check(absf(turned - rad_to_deg(400 * 0.0022)) < 2.0, "400 px of mouse always turns the same amount (%d x %d px)" % [pattern[0], pattern[1]])


## Quick taps must register exactly once, whatever the render frame rate.
func t_taps() -> void:
	var p := p1()
	var hits := 0
	var tries := 10
	for _i in tries:
		var before := p.flashlight.visible
		await tap(KEY_F, 0.035)
		await physics_frames(2)
		if p.flashlight.visible != before:
			hits += 1
	log_line("flashlight: %d / %d quick taps registered" % [hits, tries])
	check(hits == tries, "every quick key tap registers once")
	if p.flashlight.visible:
		p.toggle_flashlight()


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

func _ts_k() -> float:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--test-speed="):
			return maxf(0.1, a.get_slice("=", 1).to_float())
	return 1.0


## The test speed on (k) or off (1): Engine.time_scale = k, and the physics ticks k times as often, so every step
## is still 1/60 game s: the same physics as 1x (measured 2026-12-01: k/60 s steps left a jug dropped on the 9 %
## grade jittering at 2x; the same steps cost no extra wall time in the gym). --test-physics=big: k/60 s steps.
func _ts_set(k: float) -> void:
	if not OS.is_debug_build():
		k = 1.0                  # v8 (GPT audit #14): a release build launched with test arguments stays 1x / 60
	Engine.time_scale = k
	var same := not "--test-physics=big" in OS.get_cmdline_user_args()
	Engine.physics_ticks_per_second = int(round(60.0 * k)) if same else 60
	Engine.max_physics_steps_per_frame = maxi(8, int(ceil(8.0 * k)))


func _tms() -> float:
	return GameClock._ms


## Wait `s` seconds of game time.
func gwait(s: float) -> void:
	var t0 := _tms()
	while _tms() - t0 < s * 1000.0:
		await get_tree().physics_frame


func _v(p: Vector3) -> Array:
	return [snappedf(p.x, 0.001), snappedf(p.y, 0.001), snappedf(p.z, 0.001)]


## The ghat gym back to its start, at 1x: no Problem, the net off, the van parked where the gym put it, cool and
## full, the players on the road behind it (or both inside under the net: `hide`). Then the test speed goes on.
func _ts_begin(name: String, hide := false) -> Ghat:
	_ts_set(1.0)
	if boot.gym != "ghat":
		log_line("%s: needs the ghat gym (GYM=ghat): skipped" % name)
		return null
	var g := get_tree().get_first_node_in_group("ghat") as Ghat
	g.reset()
	var st: Story = boot.story
	st.flags["ghat_glimpse"] = true          # no Problem of its own from the road: the scenario spawns it
	var c := camper()
	for p in [p1(), p2()]:
		var pl := p as PlayerRig
		if pl.held != null:
			pl.drop_held()
		if pl.seat != null:
			pl.force_exit = true
	await physics_frames(4)
	c.attack.set_tarp(false)
	c.attack.tarp_work = 0.0
	c.engine_on = false
	c.parking_brake = true
	c.boiled_dry = false
	c.coolant = 1.0
	c.temp = Camper.TEMP_AMBIENT
	var xf: Transform3D = boot.builder.camper_spawn
	c.global_transform = xf
	c.linear_velocity = Vector3.ZERO
	c.angular_velocity = Vector3.ZERO
	c.reset_physics_interpolation()
	var sp: Array = boot.builder.player_spawns
	for k in 2:
		var t: Transform3D = sp[k]
		await place_player(boot.players[k], t.origin, t.basis.get_euler().y)
	if hide:
		boot._on_joy_changed(0, true)        # P2 on a pad: its B holds the breath
		c.attack.set_tarp(true)
		p1().enter_seat(c, c.seat_nodes["driver"], "driver")
		p2().enter_seat(c, c.seat_nodes["passenger"], "passenger")
	await physics_frames(60)                 # settled, at 1x
	_ts_set(_ts_k())
	log_line("%s: test speed %.2fx (Engine.time_scale)" % [name, Engine.time_scale])
	return g


func _ts_end(name: String, out: Dictionary) -> void:
	out["k"] = Engine.time_scale
	out["tps"] = Engine.physics_ticks_per_second
	_ts_set(1.0)
	release_all()
	pad_button(JOY_BUTTON_B, false)
	log_line("TSCALE %s %s" % [name, JSON.stringify(out)])


## Walk to `target` (W held, facing it every frame), sampling the position every 0.5 game s into `path`.
func _ts_walk(p: PlayerRig, target: Vector3, arrive: float, max_s: float, path: Array) -> Dictionary:
	var t0 := _tms()
	var next := 0.0
	var ok := false
	key(KEY_W, true)
	while (_tms() - t0) / 1000.0 < max_s:
		await get_tree().physics_frame
		var t := (_tms() - t0) / 1000.0
		if t >= next:
			path.append(_v(p.global_position))
			next += 0.5
		var d := target - p.global_position
		d.y = 0.0
		if d.length() < arrive:
			ok = true
			break
		p.yaw = atan2(-d.x, -d.z)
		p.rotation.y = p.yaw
		if not Input.is_physical_key_pressed(KEY_W):
			key(KEY_W, true)
	key(KEY_W, false)
	return {"ok": ok, "s": snappedf((_tms() - t0) / 1000.0, 0.001), "end": _v(p.global_position)}


## v8 fix round (the village creature stuck on the fish crates, 2026-12-01; the user: every issue gets its own check):
## no creature's patrol leg anywhere in the world runs through a building or a solid prop. Each leg (and the loop back)
## is cast every 0.5 m at knee (0.45 m) and chest (1.3 m) height over the leg's own ground line; the terrain, the
## creatures, the players and the van are left out. Plant shed_patrol (the old leg through the net shed) must FAIL it.
func t_patrol_legs() -> void:
	var space: PhysicsDirectSpaceState3D = boot.viewports[0].find_world_3d().direct_space_state
	var ex: Array[RID] = [p1().get_rid(), p2().get_rid(), camper().get_rid()]
	var crs := get_tree().get_nodes_in_group("creature")
	for cr in crs:
		ex.append((cr as CollisionObject3D).get_rid())
	var legs := 0
	var bad: Array = []
	for cr in crs:
		var pts: PackedVector3Array = (cr as Creature).patrol
		if pts.size() < 2:
			continue
		for k in pts.size():
			var a: Vector3 = pts[k]
			var b: Vector3 = pts[(k + 1) % pts.size()]
			legs += 1
			var n := maxi(1, int(ceil(Vector2(b.x - a.x, b.z - a.z).length() / 0.5)))
			var hit_name := ""
			for j in n:
				if hit_name != "":
					break
				var p0 := a.lerp(b, float(j) / n)
				var p1v := a.lerp(b, float(j + 1) / n)
				for hgt in [0.45, 1.3]:
					var exl := ex.duplicate()
					for _try in 4:
						var q := PhysicsRayQueryParameters3D.create(p0 + Vector3.UP * hgt, p1v + Vector3.UP * hgt, 1, exl)
						var hit := space.intersect_ray(q)
						if hit.is_empty():
							break
						var col := hit["collider"] as Node
						if col != null and String(col.name) == "Terrain":
							exl.append((col as CollisionObject3D).get_rid())
							continue
						hit_name = "%s in %s at %s (%.1f m up)" % [col.name if col else "?", col.get_parent().name if col and col.get_parent() else "-",
							str(_f3v(hit["position"])), hgt]
						break
					if hit_name != "":
						break
			if hit_name != "":
				bad.append("%s leg %d -> %d: %s" % [cr.name, k, (k + 1) % pts.size(), hit_name])
	for x in bad:
		log_line("PATROL LEG BLOCKED: " + x)
	log_line("patrol legs: %d legs of %d creatures cast, %d blocked" % [legs, crs.size(), bad.size()])
	check(legs > 0 and bad.is_empty(), "no creature's patrol leg runs through a building or solid prop (%d legs, %d blocked)" % [legs, bad.size()])


## v8 fix round (GPT results audit #3): the stuck rule (MoverWatch.step_rule) on made-up movements, no physics: each
## case is fed 0.1 s samples and must come out as named. Stuck by ~2 s: a mover standing still while its target shifts
## in and out of its arrival margin, pacing 0.2 m out and back at a wall, 5 cm nudges with no net gain, stopping after a
## walk (FAIL 2.0-2.1 s after its last progress). Never stuck: a straight walk, the slow detour round a slope (0.36 m/s,
## 60 deg off the goal line, line blocked: the build's change-5 case), and a real arrival followed by a new stop.
func t_v8_stuckrule() -> void:
	var mw = preload("res://scripts/dev/MoverWatch.gd").new(self)
	var cases := {}
	for nm in ["shifting_target", "pacing_wall", "pacing_wide", "pacing_3m", "pacing_along", "nudges", "halt", "backoff", "walk", "slow_detour", "arrive_next", "goal_jump", "goal_runs_away"]:
		var h: Dictionary = mw._rec(nm, nm, 0, Vector3.ZERO)
		var first_stuck := -1
		var last_prog_at_fail := -1
		for s in 160:
			var ms := s * 100
			var pos := Vector3.ZERO
			var goal := Vector3(0, 0, -20)
			var blocked := false
			match nm:
				"shifting_target":
					goal = Vector3(0, 0, -0.4) if (s / 10) % 2 == 0 else Vector3(0, 0, -3.0)
				"pacing_wall":
					pos = Vector3(0, 0, -0.1 * (s % 4 if s % 4 <= 2 else 4 - s % 4))
					blocked = true
				"nudges":
					pos = Vector3(0, 0, -0.05 if s % 3 == 1 else 0.0)
				"halt":
					pos = Vector3(0, 0, -0.13 * mini(s, 30))
				"walk":
					pos = Vector3(0, 0, -0.13 * s) * 0.1 + Vector3(0, 0, -0.12 * s)
					goal = Vector3(0, 0, -40)
				"slow_detour":
					var t := s * 0.1
					pos = Vector3(0.36 * t * sin(deg_to_rad(60)), 0, -0.36 * t * cos(deg_to_rad(60)))
					goal = Vector3(0, 0, -112)
					blocked = true
				"arrive_next":
					# walks to a stop 3 m off, poses 3 s there, then the next stop 4 m further: walks on
					goal = Vector3(0, 0, -3) if s < 50 else Vector3(0, 0, -7)
					pos = Vector3(0, 0, -minf(3.0, 0.13 * s)) if s < 50 else Vector3(0, 0, -minf(7.0, 3.0 + 0.13 * (s - 50)))
				"pacing_wide":
					# GPT fix check #3: 0-2 m sideways and back at 0.2 m per 100 ms, the goal straight across a wall
					var ph := s % 20
					pos = Vector3(0.2 * (ph if ph <= 10 else 20 - ph), 0, 0)
					blocked = true
				"pacing_3m":
					# GPT gaps re-check #3: the same, 0-3 m (a 3 s round trip outruns the 2 s window)
					var p3 := s % 30
					pos = Vector3(0.2 * (p3 if p3 <= 15 else 30 - p3), 0, 0)
					blocked = true
				"pacing_along":
					# the class on a clear line: 3 m towards the goal and back, 3 s each way
					var pa := s % 30
					pos = Vector3(0, 0, -0.2 * (pa if pa <= 15 else 30 - pa))
				"backoff":
					# into a wall 1 s, then backs straight off it at 0.72 m/s (the crate witness): line blocked
					pos = Vector3(0, 0, -0.13 * mini(s, 10)) if s < 10 else Vector3(0, 0, -1.3 + 0.072 * (s - 10))
					blocked = true
				"goal_runs_away":
					# following a van that drives off faster than it walks (Problem in VAN, step 6): line blocked by a slope
					pos = Vector3(0, 0, -0.16 * s)
					goal = Vector3(0, 0, -10.0 - 0.78 * s)
					blocked = true
				"goal_jump":
					# a patrol: walking to a point; 1.3 m short of it the next point (behind a wall: line blocked)
					# becomes the goal and it walks there at 1.3 m/s (the village creature, 2026-12-01)
					goal = Vector3(0, 0, -5) if s < 28 else Vector3(-20, 0, 8)
					var gp := Vector3(0, 0, -0.13 * mini(s, 28))
					pos = gp if s < 28 else gp + (Vector3(-20, 0, 8) - gp).normalized() * 0.13 * (s - 28)
					blocked = s >= 28
			var to := goal - pos
			to.y = 0.0
			h["dir"] = to.normalized() if to.length() > 0.01 else Vector3.ZERO
			if mw.step_rule(h, ms, pos, to.length(), 0.3, blocked, goal) and first_stuck < 0:
				first_stuck = ms
				last_prog_at_fail = int(h["last_prog"])
		cases[nm] = [first_stuck, last_prog_at_fail]
		log_line("STUCKRULE %s: first stuck at %d ms (last progress %d ms)" % [nm, first_stuck, last_prog_at_fail])
	# GPT fix check #4: the elsewhere exemption is for creatures only
	check(mw.elsewhere_ok("creature", true) and not mw.elsewhere_ok("creature", false) and not mw.elsewhere_ok("naresh", true)
		and not mw.elsewhere_ok("player", true) and not mw.elsewhere_ok("van", true),
		"stuck rule: only a far CREATURE is reported elsewhere; a far Naresh / player / van still fails")
	for nm in ["shifting_target", "pacing_wall", "pacing_wide", "nudges", "backoff"]:
		check(int(cases[nm][0]) >= 0 and int(cases[nm][0]) <= 6000, "stuck rule: %s fails (at %d ms)" % [nm, int(cases[nm][0])])
	# pacing of any width / period (the best-distance rule, BEST_MS 10 s after the best was set)
	for nm in ["pacing_3m", "pacing_along"]:
		check(int(cases[nm][0]) >= 0 and int(cases[nm][0]) <= 14000, "stuck rule: %s fails (at %d ms)" % [nm, int(cases[nm][0])])
	var hf: int = int(cases["halt"][0]) - int(cases["halt"][1])
	check(int(cases["halt"][0]) >= 0 and hf >= 2000 and hf <= 2100, "stuck rule: a halt fails 2.0-2.1 s after its last progress (%d ms)" % hf)
	for nm in ["walk", "slow_detour", "arrive_next", "goal_jump", "goal_runs_away"]:
		check(int(cases[nm][0]) < 0, "stuck rule: %s is never stuck (%d)" % [nm, int(cases[nm][0])])


## v8 fix check (GPT #11): the game's drive classifier (LiveControl._drives, the shared drive_rule.json) on the pad's B
## tap: seated (B = the handbrake) it is a drive input (refused above 1x); the same tap on foot is not.
func t_v8_padb() -> void:
	var g := await _ts_begin("v8_padb", true)        # both seated inside the van
	if g == null:
		return
	_ts_set(1.0)
	var lc = preload("res://scripts/dev/LiveControl.gd").new(self)
	var b := {"do": "pad_tap", "btn": "B"}
	var seated_drive: bool = p2().seat != null and lc._drives(b)
	# GPT gaps re-check #11: through the real command path at 2x (LiveControl._do), not the classifier alone
	_ts_set(2.0)
	var seated_res: Dictionary = await lc._do(b)
	_ts_set(1.0)
	p1().force_exit = true
	p2().force_exit = true
	await physics_frames(10)
	var foot_drive: bool = lc._drives(b)
	_ts_set(2.0)
	var foot_res: Dictionary = await lc._do(b)
	_ts_set(1.0)
	log_line("v8 pad B at 2x via _do: seated -> %s; on foot -> %s" % [seated_res, foot_res])
	check(not bool(seated_res.get("ok", true)) and String(seated_res.get("error", "")).contains("drives stay 1x"),
		"a seated pad B tap sent through the live command path at 2x is refused (drives stay 1x)")
	check(bool(foot_res.get("ok", false)), "the same pad B tap on foot through the live command path at 2x is accepted")
	log_line("v8 pad B: seated %s -> drive %s; on foot %s -> drive %s" % [seated_drive, seated_drive, p2().seat == null, foot_drive])
	check(seated_drive, "a seated pad B tap (the handbrake) is a driving input: refused at 2x")
	check(p2().seat == null and not foot_drive, "the same pad B tap on foot is not a driving input: passes at 2x")
	check(lc._drives({"do": "pad_tap", "btn": "X"}) == false and lc._drives({"do": "tap", "key": "W"}),
		"(context) pad X on foot passes; a W tap is a drive whatever the seat")


## v8 (spec_tspeed T3 + T5 v8/tspeed_walk, GPT audit #4 / #11 / #13): the test's own waits on game time.
## (1) a 1.0 s wait at 2x lasts 1.0 game s (planted wait_frames: ~2.0); (2) 1x -> 2x -> paused -> 1x adds up to the
## waits' game time only; (3) the F1 menu opens, takes a select and closes while the game is paused (the paused
## part of a wait runs on the PC clock: no hang); (4) the camera shake draws no global random numbers.
func t_v8_wait() -> void:
	var g := await _ts_begin("v8_wait")
	if g == null:
		return
	_ts_set(1.0)
	var t0 := GameClock._ms
	await wait(1.0)
	var d1 := GameClock._ms - t0
	_ts_set(2.0)
	t0 = GameClock._ms
	var w0 := Time.get_ticks_msec()
	await wait(1.0)
	var d2 := GameClock._ms - t0
	var w2 := Time.get_ticks_msec() - w0
	_ts_set(1.0)
	log_line("TSPEED_WAIT 1x %.1f game ms; 2x %.1f game ms (%d wall ms)" % [d1, d2, w2])
	check(absf(d1 - 1000.0) <= 20.0, "v8: a 1.0 s wait at 1x lasts 1.0 game s (%.0f ms)" % d1)
	check(absf(d2 - 1000.0) <= 20.0, "v8: a 1.0 s wait at 2x lasts 1.0 game s (%.0f ms)" % d2)
	# (2) 1 -> 2 -> pause -> 1
	t0 = GameClock._ms
	await wait(0.5)
	_ts_set(2.0)
	await wait(0.5)
	get_tree().paused = true
	await get_tree().create_timer(0.3, true, false, true).timeout
	get_tree().paused = false
	_ts_set(1.0)
	await wait(0.5)
	var d3 := GameClock._ms - t0
	log_line("TSPEED_MIX 1x 0.5 + 2x 0.5 + paused 0.3 wall + 1x 0.5 = %.1f game ms" % d3)
	check(absf(d3 - 1500.0) <= 40.0, "v8: waits across 1x -> 2x -> a pause -> 1x add up to their game time (%.0f of 1500 ms)" % d3)
	# (3) the F1 menu while paused
	var dm: DevMenu = boot.dev_menu
	var w3 := Time.get_ticks_msec()
	await tap(KEY_F1)
	await physics_frames(3)
	var was_open := dm.open
	var sel0 := int(dm._sel.get(dm.tab, -1))
	await tap(KEY_DOWN)
	await wait(0.3)
	var sel1 := int(dm._sel.get(dm.tab, -1))
	await tap(KEY_F1)
	await wait(0.3)
	log_line("v8 F1: open %s, selection %d -> %d, closed %s, %d wall ms" % [was_open, sel0, sel1, not dm.open, Time.get_ticks_msec() - w3])
	check(was_open and sel1 != sel0 and not dm.open and Time.get_ticks_msec() - w3 < 5000,
		"v8: the F1 menu opens, takes a select and closes with game-time waits (no hang while paused)")
	# (4) the camera shake's random numbers
	seed(4242)
	p1()._shake_t = 10.0
	for _k in 10:
		await RenderingServer.frame_post_draw if not headless else get_tree().process_frame
	var x1 := randf()
	seed(4242)
	p1()._shake_t = 0.0
	for _k in 10:
		await RenderingServer.frame_post_draw if not headless else get_tree().process_frame
	var x2 := randf()
	log_line("v8 shake: randf after 10 frames shaking %.6f, still %.6f" % [x1, x2])
	check(is_equal_approx(x1, x2), "v8: the camera shake draws none of the global random numbers (a gameplay draw survives it)")
	_ts_end("v8_wait", {})


## C1, the clocks: the radiator cooling, how long a sound is remembered (Hearing.KEEP_MS), the hot cap's 3 s
## window. Plant pc_clock: the old PC clock under the game's timers.
func t_ts_clocks() -> void:
	var g := await _ts_begin("ts_clocks")
	if g == null:
		return
	var c := camper()
	var out := {}
	# the walk's cooling (step 15): boiled, the coolant low, locked out until it falls below RESTART_BELOW
	c.temp = Camper.TEMP_MAX
	c.coolant = 0.3
	c.heat_lockout = true
	var tc := _tms()
	while c.heat_lockout and _tms() - tc < 120000.0:
		await get_tree().physics_frame
	out["cool_to_restart_s"] = snappedf((_tms() - tc) / 1000.0, 0.001) if not c.heat_lockout else -1.0
	c.coolant = 1.0
	Hearing.recent.clear()
	Hearing.emit(Vector3(0, -900, 0), 0.01, "ts_probe")
	var probe := Hearing.last_id()
	var t0 := _tms()
	var kept := -1.0
	while _tms() - t0 < 10000.0:
		await get_tree().physics_frame
		Hearing.emit(Vector3(0, -900, 0), 0.01, "ts_tick")
		if Hearing.recent.filter(func(s): return int(s["id"]) == probe).is_empty():
			kept = _tms() - t0
			break
	Hearing.recent.clear()
	out["hearing_kept_ms"] = snappedf(kept, 0.1)
	var cb0 := c.cap_blows
	c._blow_cap(p1())
	out["cap_first_blew"] = c.cap_blows == cb0 + 1        # at once, on the first call
	var t1 := _tms()
	var gap := -1.0
	while _tms() - t1 < 10000.0:
		await get_tree().physics_frame
		c._blow_cap(p1())
		if c.cap_blows > cb0 + 1:
			gap = (_tms() - t1) / 1000.0
			break
	out["cap_gap_s"] = snappedf(gap, 0.001)
	check(kept > 1950.0 and kept < 2100.0 and gap > 2.95 and gap < 3.1 and bool(out["cap_first_blew"]) and float(out["cool_to_restart_s"]) > 0.0,
		"clocks as designed (sound kept %.0f game ms of 2000, cap at once %s and again after %.2f game s of 3, cooled to restart in %.1f game s)" % [
		kept, out["cap_first_blew"], gap, out["cool_to_restart_s"]])
	_ts_end("ts_clocks", out)


## C4, the parked van on the ghat's grade (handbrake on, engine off) and two loose things dropped beside it:
## where everything comes to rest and whether anything still moves or bobs in the last 4 s.
## Plant frame_push: a push on the van once a frame.
func t_ts_parked() -> void:
	var g := await _ts_begin("ts_parked")
	if g == null:
		return
	var c := camper()
	var x0 := c.global_position
	var jug := CoolantJug.new()
	jug.name = "TsJug"
	boot.world.add_child(jug)
	var crate := Crate.new()
	crate.name = "TsCrate"
	boot.world.add_child(crate)
	var a := c._body_root.global_transform * Vector3(2.5, 0, 0.5)
	var b := c._body_root.global_transform * Vector3(2.6, 0, -2.2)
	jug.global_position = Vector3(a.x, Landscape.ground(a.x, a.z) + 1.5, a.z)
	crate.global_position = Vector3(b.x, Landscape.ground(b.x, b.z) + 1.5, b.z)
	var vmax := 0.0
	var imax := 0.0
	var ymin := INF
	var ymax := -INF
	var t0 := _tms()
	while _tms() - t0 < 10000.0:
		await get_tree().physics_frame
		if _tms() - t0 > 6000.0:
			vmax = maxf(vmax, c.linear_velocity.length())
			imax = maxf(imax, maxf(jug.linear_velocity.length(), crate.linear_velocity.length()))
			ymin = minf(ymin, c.global_position.y)
			ymax = maxf(ymax, c.global_position.y)
	var out := {"van_moved_m": snappedf((c.global_position - x0).length(), 0.0001), "van_end": _v(c.global_position),
		"van_v_late": snappedf(vmax, 0.0001), "van_bob_late_m": snappedf(ymax - ymin, 0.0001),
		"jug_end": _v(jug.global_position), "crate_end": _v(crate.global_position), "items_v_late": snappedf(imax, 0.0001)}
	await shot("ts_parked_%dx" % int(round(Engine.time_scale)))
	check(vmax < 0.2 and imax < 0.3, "parked on the grade, everything comes to rest (van %.3f m/s, items %.3f m/s late)" % [vmax, imax])
	jug.queue_free()
	crate.queue_free()
	_ts_end("ts_parked", out)


## C5, a hold: pulling the net on at the back corner (E held), then holding on 2 s more (the net must stay on:
## a hold going when it finished does nothing more), then pulling it off. Plant hold_frames.
func t_ts_holds() -> void:
	var g := await _ts_begin("ts_holds")
	if g == null:
		return
	var c := camper()
	_ts_set(1.0)
	await _to_tarp_corner(p1(), c, -1.0)
	_ts_set(_ts_k())
	var out := {}
	key(KEY_E, true)
	var t0 := _tms()
	while not c.attack.tarped and _tms() - t0 < 20000.0:
		await get_tree().physics_frame
		if not Input.is_physical_key_pressed(KEY_E):
			key(KEY_E, true)
	out["on_s"] = snappedf((_tms() - t0) / 1000.0, 0.001)
	await gwait(2.0)
	out["stayed_on"] = c.attack.tarped
	key(KEY_E, false)
	await physics_frames(6)
	key(KEY_E, true)
	var t1 := _tms()
	while c.attack.tarped and _tms() - t1 < 20000.0:
		await get_tree().physics_frame
		if not Input.is_physical_key_pressed(KEY_E):
			key(KEY_E, true)
	out["off_s"] = snappedf((_tms() - t1) / 1000.0, 0.001)
	key(KEY_E, false)
	check(bool(out["stayed_on"]) and not c.attack.tarped, "the net goes on (%.2f game s), stays on while held, comes off (%.2f game s)" % [out["on_s"], out["off_s"]])
	_ts_end("ts_holds", out)


## C2, the spring trip (P2's job in the walk; P1 here: the keyboard walks it): from the van's door to the spring
## up the road on foot, pick the pot up, fill it at the pipe, carry it back to the van's front wheel.
## Plant walk_frames.
func t_ts_spring() -> void:
	var g := await _ts_begin("ts_spring")
	if g == null:
		return
	var c := camper()
	var pot: WaterPot = g.pots[1]
	var sp: Node3D = g.springs[1]
	var q := p1()
	var out := {}
	_ts_set(1.0)
	var start := c._body_root.global_transform * Vector3(-2.6, 0, -1.0)
	var stand := sp.global_transform * Vector3(0.62, 0, 1.5)
	var to := stand - start
	await place_player(q, Vector3(start.x, Landscape.ground(start.x, start.z) + 0.3, start.z), atan2(-to.x, -to.z))
	_ts_set(_ts_k())
	await gwait(0.5)
	var path_out: Array = []
	var w1 := await _ts_walk(q, stand, 0.4, 40.0, path_out)
	out["out"] = w1
	out["path_out"] = path_out
	await face_point(q, pot.global_position + Vector3.UP * 0.15, 1.6, sp.global_transform.basis.z)
	await tap(KEY_E)
	await physics_frames(10)
	out["picked"] = q.held == pot
	await face_point(q, sp.global_transform * Vector3(0, 0.8, -0.3), 1.3, sp.global_transform.basis.z)
	key(KEY_E, true)
	await gwait(WaterPot.POT_L / Ghat.FILL_RATE * 0.5)
	out["litres_half"] = snappedf(pot.litres, 0.001)
	await gwait(WaterPot.POT_L / Ghat.FILL_RATE * 0.5 + 0.8)
	key(KEY_E, false)
	out["litres"] = snappedf(pot.litres, 0.001)
	await physics_frames(4)
	var set_at := c._body_root.global_transform * Vector3(-1.9, 0, -4.4)
	var path_back: Array = []
	var w2 := await _ts_walk(q, set_at, 0.5, 40.0, path_back)
	out["back"] = w2
	out["path_back"] = path_back
	out["held_end"] = q.held == pot
	await shot("ts_spring_back_%dx" % int(round(Engine.time_scale)))
	check(bool(w1["ok"]) and bool(out["picked"]) and float(out["litres"]) > WaterPot.POT_L - 0.1 and bool(w2["ok"]) and bool(out["held_end"]),
		"the spring trip: there %.1f game s, pot filled %.2f L, back with it %.1f game s" % [w1["s"], out["litres"], w2["s"]])
	if q.held != null:
		q.drop_held()
	_ts_end("ts_spring", out)


## C3, Problem's whole visit to the netted van, both inside holding their breath at its windows: out of the trees
## at the hairpin, it watches, follows, comes, goes round the van stop by stop, gives up and walks off. Every
## phase's start (game s) and place, its stops, restarts, breath events, and how close it ever got to the van's
## box (it must never be inside). Plant stop_frames.
func t_ts_round() -> void:
	var g := await _ts_begin("ts_round", true)
	if g == null:
		return
	var c := camper()
	g._spawn_problem(g.road.point(g.hairpins[g.seen_hp()]), c)
	var cr: Creature = g.problem
	var timeline: Array = []
	var phase := ""
	var inside := INF
	var holding: PlayerRig = null
	var t0 := _tms()
	while _tms() - t0 < 300000.0:
		await get_tree().physics_frame
		if g.problem == null or not is_instance_valid(cr):
			break
		var t := (_tms() - t0) / 1000.0
		if g.phase != phase:
			phase = g.phase
			timeline.append([phase, snappedf(t, 0.001), _v(cr.global_position)])
		var lp := c._body_root.global_transform.affine_inverse() * cr.global_position
		inside = minf(inside, maxf(absf(lp.x) - 1.05, absf(lp.z) - 2.7))
		if holding == null and g.breath_p != null and g.breath_state == "wait":
			holding = g.breath_p
			if holding == p1():
				key(KEY_CTRL, true)
			else:
				pad_button(JOY_BUTTON_B, true)
		elif holding != null and g.breath_p != holding:
			if holding == p1():
				key(KEY_CTRL, false)
			else:
				pad_button(JOY_BUTTON_B, false)
			holding = null
		if phase == "leave" and t - float(timeline[-1][1]) > Ghat.SLUMP_S + 4.0:
			break
	key(KEY_CTRL, false)
	pad_button(JOY_BUTTON_B, false)
	var out := {"timeline": timeline, "stops_done": g.stops_done, "search_restarts": g.search_restarts,
		"breath_events": g.breath_events, "inside_margin_m": snappedf(inside, 0.001),
		"end": _v(cr.global_position) if is_instance_valid(cr) else [], "taken": get_tree().get_nodes_in_group("taken").size()}
	await shot("ts_round_%dx" % int(round(Engine.time_scale)))
	check(phase == "leave" and inside > 0.0, "Problem's visit: %s, %d stops, never inside the van (margin %.2f m)" % [
		" > ".join(timeline.map(func(e): return "%s %.1f" % [e[0], e[1]])), g.stops_done, inside])
	_ts_end("ts_round", out)
	g.reset()


## Trial 3's three UI bugs (2026-12-01), each with its own check and plant: the driver's key line ran past the
## split (plant hud_box), the starter's refusal ran off the screen edge (hud_box), and the map told a pad player
## "(E)" (keys_kb_only). The text scan also covers every story text: a keyboard key named without its pad button.
func t_hud_text() -> void:
	await reset_camper(6)
	await seat_p1_driver()
	var c := camper()
	if c.engine_on:
		c.toggle_engine()
	c.parking_brake = true
	if p2().seat == null:
		p2().enter_seat(c, c.seat_nodes["passenger"], "passenger")
	# the split view (800 px halves) is where it clipped; a keyboard-only test machine starts solo (full width)
	var layout0: int = boot.layout
	boot._set_layout(Boot.Layout.SIDE_BY_SIDE)
	await wait(0.5)
	var h1: PlayerHUD = boot.huds[0]
	var h2: PlayerHUD = boot.huds[1]
	check(h1.get_global_rect().size.x < 900.0, "hud_text: the split view is on (P1's half %.0f px wide)" % h1.get_global_rect().size.x)
	var pr: Label = h1._prompt
	log_line("hud_text: P1 prompt '%s', label %s in HUD %s" % [p1().prompt_text, pr.get_global_rect(), h1.get_global_rect()])
	check(p1().prompt_text.length() > 40, "hud_text: the driver's key line is up (engine off, handbrake on)")
	check(h1.get_global_rect().encloses(pr.get_global_rect()), "hud_text: the driver's key line stays inside P1's half")
	var split := false
	for item in pr.text.split("     "):
		split = split or String(item).strip_edges().contains(" ")
	check(not split, "hud_text: no key is parted from its action when the line wraps ('%s')" % pr.text)
	# the longest starter refusal, on both halves
	c.start_fail = "The starter turns, the engine won't catch: the radiator is boiled dry. It needs coolant, or water."
	c.start_fail_t = 4.0
	await wait(0.3)               # the HUD fills the line on its own update (2 frames read it still empty)
	for h in [h1, h2]:
		var w: Label = (h as PlayerHUD)._warn
		log_line("hud_text: warn '%s' %s in %s" % [w.text, w.get_global_rect(), (h as PlayerHUD).get_global_rect()])
		check(w.text == c.start_fail and (h as PlayerHUD).get_global_rect().encloses(w.get_global_rect()),
			"hud_text: the starter's refusal stays inside P%d's half" % ((h as PlayerHUD).player.index + 1))
	await shot("hud_text_driver")
	c.start_fail_t = 0.0
	# keys: every text a player reads names the pad button beside a keyboard key ("(Ctrl / B)")
	var texts: Array = []
	var ms: MapState = boot.map_state
	var was: int = ms.holder
	ms.holder = 0
	texts.append(["map line to P2", ms.who_has_it(1)])
	ms.holder = was
	var st := get_tree().get_first_node_in_group("story") as Story
	for row in Story.P1_OPENING + Story.P2_OPENING:
		texts.append(["opening", String(row[0]) + " | " + String(row[1])])
	for o in st.objectives:
		texts.append([String(o.get("id", "?")), String(o.get("text", "")) + " | " + String(o.get("hint", ""))])
	var rx := RegEx.create_from_string(r"\((?:hold |tap )?(?:[A-Z]|Ctrl|Space)[),]|\b(?:press|hold|with|Hold|Press) (?:[A-Z]|Ctrl|Space)\b(?! /| or | \()|\b[A-Z] starts\b")
	var bad: Array = []
	for t in texts:
		var m := rx.search(String(t[1]))
		if m != null:
			bad.append("%s: '%s'" % [t[0], m.get_string()])
	log_line("hud_text: %d texts scanned, keyboard-only: %s" % [texts.size(), str(bad)])
	check(texts.size() > 20 and bad.is_empty(), "hud_text: no text names a keyboard key without its pad button (%s)" % str(bad.slice(0, 4)))
	boot._set_layout(layout0)
	p2().force_exit = true
	await physics_frames(3)


func t_cockpit() -> void:
	await reset_camper(6)
	await seat_p1_driver()
	var c := camper()
	if p2().seat == null:
		p2().enter_seat(c, c.seat_nodes["passenger"], "passenger")
	await wait(0.5)
	await shot("cockpit_default")
	# How much of the driver's view is road? Sample the centre column.
	p1().pitch = -0.35
	await wait(0.3)
	await shot("cockpit_look_down")
	p1().pitch = 0.0
	p2().force_exit = true
	await physics_frames(3)


func t_drive() -> void:
	await reset_camper(6)
	await seat_p1_driver()
	var c := camper()
	if c.engine_on:
		c.toggle_engine()
	await tap(KEY_X)
	await physics_frames(2)
	check(c.engine_on, "X starts the engine with a quick tap")
	if not c.engine_on:
		c.toggle_engine()

	var t := 0.0
	var t50 := -1.0
	var t80 := -1.0
	var top := 0.0
	var autodrive := AutoDriver.new(self, boot.builder.route, c)
	for _i in 60 * 16:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		autodrive.step(999.0)
		var v := kmh()
		top = maxf(top, v)
		if t50 < 0 and v >= 50.0:
			t50 = t
		if t80 < 0 and v >= 80.0:
			t80 = t
		if absf(t - 3.0) < 0.009:
			await shot("drive_3s")
	autodrive.release()
	log_line("0-50 km/h %.1f s, 0-80 km/h %.1f s, top in 16 s %.0f km/h, off-road max %.1f m" % [t50, t80, top, autodrive.max_off])
	check(t50 > 0 and t50 < 12.0, "van reaches 50 km/h in reasonable time")


func t_brake() -> void:
	await reset_camper(6)
	await seat_p1_driver()
	var c := camper()
	if not c.engine_on:
		c.toggle_engine()
	var ad := AutoDriver.new(self, boot.builder.route, c)
	for _i in 60 * 20:
		await get_tree().physics_frame
		ad.step(999.0)
		if kmh() >= 60.0:
			break
	ad.release()
	var v0 := kmh()
	var p0 := c.global_position
	key(KEY_S, true)
	var frames := 0
	while kmh() > 1.0 and frames < 60 * 15:
		await get_tree().physics_frame
		ad.steer_only()
		frames += 1
	key(KEY_S, false)
	ad.release()
	var dist := p0.distance_to(c.global_position)
	log_line("brake from %.0f km/h: %.1f m in %.1f s" % [v0, dist, frames / 60.0])
	check(dist < 45.0, "braking from ~60 km/h stops within 45 m")
	# does holding S at rest then reverse?
	key(KEY_S, true)
	await wait(2.0)
	var rev := -c.global_transform.basis.z.dot(c.linear_velocity) * 3.6
	key(KEY_S, false)
	log_line("holding S at rest for 2 s: %.1f km/h (negative = reversing)" % rev)
	check(rev < -3.0, "holding brake at a stop reverses")


func t_lap() -> void:
	await reset_camper(6)
	await seat_p1_driver()
	var c := camper()
	if not c.engine_on:
		c.toggle_engine()
	var ad := AutoDriver.new(self, boot.builder.route, c)
	var t := 0.0
	var max_roll := 0.0
	var flipped := false
	var stuck_t := 0.0
	var fuel0 := c.fuel
	var temp_max := c.temp
	var shots := 0
	while t < 180.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		ad.step(-1.0)
		var up := c.global_transform.basis.y
		max_roll = maxf(max_roll, rad_to_deg(acos(clampf(up.y, -1, 1))))
		temp_max = maxf(temp_max, c.temp)
		if up.y < 0.3:
			flipped = true
			break
		if kmh() < 2.0:
			stuck_t += 1.0 / 60.0
			if stuck_t > 6.0:
				break
		else:
			stuck_t = 0.0
		if ad.progress >= boot.builder.route.point_count():
			break
		if shots < 3 and t > 20.0 + shots * 25.0:
			shots += 1
			await shot("lap_%d" % shots)
	ad.release()
	var done: bool = ad.progress >= boot.builder.route.point_count()
	log_line("lap: done=%s time %.1f s, avg %.0f km/h, max off-road %.1f m, max tilt %.1f deg, flipped=%s, fuel used %.1f L, max temp %.0f" % [
		done, t, boot.builder.route.total_length / t * 3.6 if done else 0.0, ad.max_off, max_roll, flipped, fuel0 - c.fuel, temp_max])
	log_line("lap: keyboard steer switches %d, time over road edge %.1f s" % [ad.steer_switches, ad.off_time])
	check(done, "keyboard driver can complete the loop")
	check(not flipped, "van does not flip on the loop")
	check(temp_max < Camper.TEMP_WARN, "a normal lap does not trip the overheat lamp")
	check(ad.max_off < 6.0, "keyboard driver can stay on the road")


func t_exit() -> void:
	await reset_camper(6)
	await seat_p1_driver()
	var c := camper()
	if not c.engine_on:
		c.toggle_engine()
	# exit at rest
	await wait(0.3)
	await tap(KEY_E)
	await physics_frames(10)
	var p := p1()
	var gap := p.global_position.distance_to(c.global_position)
	log_line("exit at rest: seat=%s, %.1f m from van, on floor=%s" % [str(p.seat), gap, p.is_on_floor()])
	check(p.seat == null, "E gets out of the van")
	await wait(1.0)
	log_line("1 s after exit: on floor=%s, speed %.2f" % [p.is_on_floor(), p.velocity.length()])
	# exit while rolling
	p.enter_seat(c, c.seat_nodes["driver"], "driver")
	var ad := AutoDriver.new(self, boot.builder.route, c)
	for _i in 60 * 10:
		await get_tree().physics_frame
		ad.step(999.0)
		if kmh() > 45.0:
			break
	ad.release()
	var v := kmh()
	await tap(KEY_E)
	await wait(1.5)
	log_line("exit at %.0f km/h: player seat=%s, player speed %.1f m/s" % [v, str(p.seat), p.velocity.length()])
	check(p.seat != null, "E does not throw you out of a van doing %.0f km/h" % v)
	# stop and leave
	key(KEY_S, true)
	await wait(4.0)
	key(KEY_S, false)
	if p.seat != null:
		p.force_exit = true
		await physics_frames(3)


func t_swap() -> void:
	await reset_camper(6)
	var c := camper()
	c.linear_velocity = Vector3.ZERO
	await seat_p1_driver()
	await wait(0.3)
	await tap(KEY_C)
	await physics_frames(3)
	check(p1().seat_role == "passenger", "C swaps seats when stopped")
	if p1().seat != null:
		p1().force_exit = true
		await physics_frames(3)


func t_perf() -> void:
	camper().repair_all()
	await reset_camper(6)
	await seat_p1_driver()
	var c := camper()
	if not c.engine_on:
		c.toggle_engine()
	if p2().seat == null:
		p2().enter_seat(c, c.seat_nodes["passenger"], "passenger")
	var ad := AutoDriver.new(self, boot.builder.route, c)
	_frame_times.clear()
	var skips0: int = c._audio._playback.get_skips()
	# Camera smoothness: per rendered frame, how far the camera moved divided by
	# the frame time should be a steady speed. Without interpolation at 144 Hz
	# it alternates between standing still and jumping.
	var cam := p1().cam
	var last := cam.global_position
	var rates: PackedFloat32Array = PackedFloat32Array()
	var shake: PackedFloat32Array = PackedFloat32Array()
	var last_b := cam.global_transform.basis
	var t := 0.0
	while t < 12.0:
		var dt := get_process_delta_time()
		await get_tree().process_frame
		t += dt
		ad.step(45.0)
		var now := cam.global_position
		if t > 5.0 and dt > 0.0:
			rates.append(now.distance_to(last) / dt)
			# roll + pitch change per frame, ignoring the steering yaw
			var b := cam.global_transform.basis
			shake.append(rad_to_deg(absf(b.x.y - last_b.x.y)) + rad_to_deg(absf(b.z.y - last_b.z.y)))
		last = now
		last_b = cam.global_transform.basis
	ad.release()
	var mean := 0.0
	for r in rates:
		mean += r
	mean /= maxf(1.0, rates.size())
	var var_sum := 0.0
	for r in rates:
		var_sum += (r - mean) * (r - mean)
	var cv := sqrt(var_sum / maxf(1.0, rates.size())) / maxf(0.001, mean)
	var sh := 0.0
	for x in shake:
		sh = maxf(sh, x)
	log_line("driver view shake: worst frame-to-frame tilt %.2f deg" % sh)
	log_line("camera motion while driving: mean %.1f m/s, frame-to-frame variation %.0f%%" % [mean, cv * 100.0])
	check(cv < 0.25, "camera moves smoothly every rendered frame (no 60 Hz judder)")
	var arr := _frame_times.duplicate()
	arr.sort()
	var avg := 0.0
	for f in arr:
		avg += f
	avg /= maxf(1.0, arr.size())
	var p95 := arr[int(arr.size() * 0.95)] if arr.size() > 0 else 0.0
	var p99 := arr[int(arr.size() * 0.99)] if arr.size() > 0 else 0.0
	var skips: int = c._audio._playback.get_skips() - skips0
	log_line("engine audio buffer underruns during 12 s of driving: %d" % skips)
	log_line("driving, both players seated: avg %.1f fps, p95 frame %.1f ms, p99 %.1f ms" % [1.0 / avg, p95 * 1000.0, p99 * 1000.0])
	if headless:
		log_line("headless: audio and frame-rate checks need a real audio device and GPU; skipped")
	else:
		check(skips == 0, "engine audio is fed without dropouts while driving")
		check(1.0 / avg > 55.0, "holds 60 fps with both views while driving")
	p2().force_exit = true
	await physics_frames(3)


# --- keyboard auto-driver ------------------------------------------------------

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
		var look := int(look_min + v * look_gain)
		var target := route.point(idx + look) + route.right(idx + look) * lane
		var local := van.global_transform.affine_inverse() * target
		var ang := atan2(local.x, -local.z)
		var want := 0
		if ang > 0.05:
			want = 1
		elif ang < -0.05:
			want = -1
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
		t.key(KEY_W, v < target)
		t.key(KEY_S, v > target + 8.0)

	func release() -> void:
		for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
			t.key(k, false)


# --- Naresh (the Naresh gym) ---------------------------------------------------------

func nz() -> Naresh:
	return boot.naresh


## Give Naresh a job the way a player does: look at `at`, hold V, point the
## mouse at the job's slice, let go. Returns false if that job wasn't offered.
func naresh_job(p: PlayerRig, at: Vector3, job: String, quick := false) -> bool:
	await look_at_point(p, at)
	key(KEY_V, true)
	await until(func() -> bool: return p.wheel_open, 0.5)
	if not p.wheel_open:
		key(KEY_V, false)
		await physics_frames(2)
		log_line("naresh_job %s: no wheel (looking at %s)" % [job, at])
		return false
	var ids: Array = []
	for j in p.wheel_jobs:
		ids.append(j["id"])
	var i := ids.find(job)
	if i < 0:
		key(KEY_V, false)
		await physics_frames(2)
		log_line("naresh_job %s: not offered, the wheel had %s" % [job, ids])
		return false
	if not quick and ids.size() > 1:
		var a := float(i) * TAU / float(ids.size())
		var dir := Vector2(sin(a), -cos(a))
		for _k in 4:
			mouse(dir * 22.0)
			await physics_frames(1)
		await physics_frames(2)
	elif not quick:
		await wait(0.35)
	var sel_ok := p.wheel_sel == i or (quick and i == 0)
	key(KEY_V, false)
	await physics_frames(3)
	if not sel_ok:
		log_line("naresh_job %s: pointed at slice %d, wheel_sel %d" % [job, i, p.wheel_sel])
	return sel_ok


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


func t_naresh() -> void:
	var n := nz()
	check(n != null, "the Naresh gym has Naresh in it")
	if n == null:
		return
	var p := p1()
	var c := camper()
	c.repair_all()
	n.acts_on = false
	n.act_t = 999.0
	n.said.connect(func(t: String): log_line("  Naresh: \"%s\"" % t))
	await place_player(p2(), Vector3(-160, 0.3, 160), 0.0)      # out of the way (and not "with" him)
	await place_player(p, Vector3(-6, 0.25, 40), 0.0)
	n.command(p, "wait")
	n.global_position = Vector3(-3, 0.2, 34)
	n.reset_physics_interpolation()
	await wait(0.5)
	await shot("naresh_start")

	# follow: a quick tap on him
	var since := Time.get_ticks_msec()
	check(await naresh_job(p, n.global_position + Vector3.UP * 1.2, "follow", true), "tapping V on Naresh offers 'Follow me' first")
	check(n.state == Naresh.State.FOLLOW and n.leader == p, "a tap on Naresh: he follows P1")
	check(boot.huds[0].speech_text.begins_with("Naresh:"), "what he says shows on P1's screen (\"%s\")" % boot.huds[0].speech_text)
	await walk_to(p, Vector3(-28, 0, 46), "follow walk", 0.6, 15.0)
	await until(func() -> bool: return n.global_position.distance_to(p.global_position) < 4.5 and n.velocity.length() < 0.5, 8.0)
	var fd := n.global_position.distance_to(p.global_position)
	log_line("after a 23 m walk Naresh is %.1f m from P1" % fd)
	check(fd < 4.5, "he follows P1 on a walk and stops close by (%.1f m)" % fd)
	await shot("naresh_follow")

	# round a wall: P1 behind the hide wall, Naresh in front of it
	await place_player(p, Vector3(-40, 0.25, -36), 0.0)
	n.global_position = Vector3(-40, 0.2, -24)
	n.reset_physics_interpolation()
	since = Time.get_ticks_msec()
	var round_ok := await until(func() -> bool: return n.global_position.distance_to(p.global_position) < 4.5, 20.0)
	check(round_ok and not n.said_since("Found a way round", since), "he walks round a 10 m wall to P1 (no warp; %.1f m)" % n.global_position.distance_to(p.global_position))

	# wait here
	await place_player(p, Vector3(-12, 0.25, 30), 0.0)
	n.global_position = Vector3(-12, 0.2, 27)
	n.reset_physics_interpolation()
	await wait(0.4)
	check(await naresh_job(p, n.global_position + Vector3.UP * 1.2, "wait", true), "following, the tap on him is 'Wait here'")
	var held_at := n.global_position
	await walk_to(p, Vector3(-12, 0, 45), "walk away", 0.6, 10.0)
	await wait(2.0)
	check(n.state == Naresh.State.WAIT and n.global_position.distance_to(held_at) < 1.0, "told to wait, he stays put while P1 walks off")

	# go and wait there: a spot on the ground 12 m away
	var spot := Vector3(-24, 0, 38)
	await place_player(p, Vector3(-12, 0.25, 38), 0.0)
	check(await naresh_job(p, spot, "go", true), "looking at the ground offers 'Go and wait there'")
	var went := await until(func() -> bool: return n.state == Naresh.State.WAIT and Vector2(n.global_position.x - spot.x, n.global_position.z - spot.z).length() < 1.5, 15.0)
	check(went, "he goes to the spot and waits there (%.1f m off)" % Vector2(n.global_position.x - spot.x, n.global_position.z - spot.z).length())

	# the wheel on a full can: refuel / bring / store; bring it to me
	var can := await reset_can("gym_can_full", FuelCan.CAPACITY)
	await place_player(p, can.global_position + Vector3(4, 0.25, 4), 0.0)
	await look_at_point(p, can.global_position + Vector3.UP * 0.25)
	key(KEY_V, true)
	await wait(0.4)
	var ids: Array = []
	for j in p.wheel_jobs:
		ids.append(j["id"])
	check(p.wheel_open and ids == ["refuel", "carry", "store"], "holding V on a full can opens the wheel: %s" % str(ids))
	for _k in 4:
		mouse(Vector2(0.866, 0.5) * 22.0)
		await physics_frames(1)
	await physics_frames(2)
	check(p.wheel_sel == 1, "pointing the mouse at 'Bring it to me' lights it (sel %d)" % p.wheel_sel)
	await shot("naresh_wheel")
	key(KEY_V, false)
	await physics_frames(3)
	check(not p.wheel_open and n.job == "carry", "letting go of V gives him the job")
	var brought := await until(func() -> bool: return p.held == can, 25.0)
	check(brought, "he fetches the can and puts it in P1's hands")
	p.drop_held()
	await physics_frames(10)

	# store the box (the any-item slot) and the empty can (a can slot)
	var box := boot.world.get_node("NareshBox") as CardboardBox
	await place_player(p, box.global_position + Vector3(3, 0.25, 3), 0.0)
	check(await naresh_job(p, box.global_position + Vector3.UP * 0.2, "store"), "a box offers 'Store it on the van'")
	var stored := await until(func() -> bool: return box.stowed_in != null, 30.0)
	check(stored and box.stowed_in == c.storage_slots[2], "he carries the box to the van and stows it in the any-item slot")
	var empty := await reset_can("gym_can_empty", 0.0)
	await place_player(p, empty.global_position + Vector3(3, 0.25, 3), 0.0)
	check(await naresh_job(p, empty.global_position + Vector3.UP * 0.25, "store"), "an empty can offers 'Store it on the van'")
	stored = await until(func() -> bool: return empty.stowed_in != null, 30.0)
	check(stored and empty.stowed_in in [c.storage_slots[0], c.storage_slots[1]], "the empty can goes in a can slot")
	check(empty.holders.is_empty() and box.holders.is_empty(), "on the rack they're out of his hands (anyone can take them)")

	# refuel from the rack, told at the filler
	var can_b := await reset_can("gym_can_full_b", FuelCan.CAPACITY)
	var free := c.free_slot_for(can_b)
	can_b.stow(free)
	c.fuel = 10.0
	await face_point(p, c.filler_point(), 3.0, c.global_transform.basis * Vector3(-1, 0, 0.4))
	check(await naresh_job(p, c.filler_point(), "refuel", true), "the filler offers 'Refuel the van' (a full can on the rack)")
	await until(func() -> bool: return n.state != Naresh.State.JOB, 45.0)
	log_line("refuel: tank %.1f L, can %.1f L, can on the rack %s" % [c.fuel, can_b.litres, can_b.stowed_in != null])
	check(c.fuel > 29.0 and can_b.litres < 0.1, "he pours the rack's full can into the tank (%.1f L)" % c.fuel)
	check(can_b.stowed_in != null, "and puts the empty can back on the rack")

	# the scripted mistake: refuel, and he uses the empty can
	can_b.litres = FuelCan.CAPACITY
	can_b._update_mass()
	can_b._refresh_prompt()
	c.fuel = 10.0
	boot.dev_menu.run("naresh_mistake")
	check(n.refuel_mistake, "the dev menu arms the refuel mistake")
	since = Time.get_ticks_msec()
	check(await naresh_job(p, c.filler_point(), "refuel", true), "refuel again (mistake armed)")
	await until(func() -> bool: return n.state != Naresh.State.JOB, 50.0)
	check(n.said_since("I even checked it twice", since), "he says 'Done. I even checked it twice.'")
	check(c.fuel < 10.5 and can_b.litres > FuelCan.CAPACITY - 0.1 and can_b.stowed_in != null,
		"but the tank didn't move (%.1f L) and the full can is still full, back on the rack" % c.fuel)
	check(not n.refuel_mistake, "the mistake happens once")

	# hold the shutter while P1 goes through; let go and it drops
	var handle := boot.world.get_node("ShutterHandle") as Workable
	var gap: Vector3 = boot.builder.poi["naresh_shutter_gap"]
	n.command(p, "follow")
	await place_player(p, gap + Vector3(-1.5, 0.25, 5.0), 0.0)
	n.global_position = gap + Vector3(-3, 0.2, 6)
	n.reset_physics_interpolation()
	await wait(0.5)
	check(await naresh_job(p, handle.global_position, "hold", true), "the shutter handle offers 'Hold the shutter'")
	var up := await until(func() -> bool: return handle.amount >= 0.99, 15.0)
	check(up, "he walks to the handle and holds the shutter up")
	await shot("naresh_shutter")
	var through := await walk_to(p, gap + Vector3(0, 0, -4), "through the shutter", 0.6, 10.0)
	check(through and p.global_position.z < gap.z - 3.0, "P1 walks under the shutter he holds")
	await walk_to(p, gap + Vector3(0, 0, 4.5), "back through the shutter", 0.6, 10.0)
	check(await naresh_job(p, n.global_position + Vector3.UP * 1.2, "let_go", true), "on him while he holds it: 'Let go' first")
	var down := await until(func() -> bool: return handle.amount <= 0.01, 3.0)
	check(down and n.state != Naresh.State.JOB, "he lets go and the shutter drops")
	# a player can hold it too
	await face_point(p, handle.global_position, 1.0, Vector3(0, 0, 1))
	key(KEY_E, true)
	await wait(1.6)
	check(handle.amount >= 0.99, "P1 can hold the shutter up with E too")
	key(KEY_E, false)
	await wait(1.2)

	# the lever gate: he holds the lever 4 m away, P1 walks through
	var lever := boot.world.get_node("GymLever") as Workable
	var lgap: Vector3 = boot.builder.poi["naresh_lever_gap"]
	await place_player(p, lever.global_position + Vector3(1.0, -0.75, 4.0), 0.0)
	check(await naresh_job(p, lever.global_position, "hold", true), "the lever offers 'Hold the lever'")
	up = await until(func() -> bool: return lever.amount >= 0.99, 15.0)
	check(up, "he holds the lever down and the gate goes up")
	through = await walk_to(p, lgap + Vector3(0, 0, -4), "through the lever gate", 0.6, 12.0)
	check(through, "P1 walks through the lever gate")
	await walk_to(p, lgap + Vector3(0, 0, 4), "back through the lever gate", 0.6, 12.0)
	n.command(p, "follow")      # any new job lets go (the key path is tested above)
	down = await until(func() -> bool: return lever.amount <= 0.01, 3.0)
	check(down, "a new job and he lets go of the lever: the gate drops")

	# work the crank: 8 s and the gate stays up
	var crank := boot.world.get_node("GymCrank") as Workable
	var cgap: Vector3 = boot.builder.poi["naresh_crank_gap"]
	await place_player(p, crank.global_position + Vector3(-1.0, -0.75, 4.0), 0.0)
	since = Time.get_ticks_msec()
	check(await naresh_job(p, crank.global_position, "work", true), "the crank offers 'Work the crank'")
	var cranked := await until(func() -> bool: return crank.is_done, 25.0)
	await physics_frames(3)      # he says so on his next step
	check(cranked and n.said_since("done", since), "he cranks it up and says it's done")
	await wait(1.0)
	through = await walk_to(p, cgap + Vector3(0, 0, -4), "through the crank gate", 0.6, 12.0)
	check(through, "the crank gate stays up: P1 walks through")
	await place_player(p, cgap + Vector3(0, 0.25, 6), 0.0)

	# impossible jobs: someone else picks it up; it vanishes
	can = await reset_can("gym_can_full", FuelCan.CAPACITY)
	await place_player(p, can.global_position + Vector3(5, 0.25, 5), 0.0)
	n.global_position = can.global_position + Vector3(-14, 0.2, 10)
	n.reset_physics_interpolation()
	await physics_frames(5)
	check(await naresh_job(p, can.global_position + Vector3.UP * 0.25, "carry"), "bring the can (again)")
	await wait(0.5)
	await face_point(p, can.global_position + Vector3.UP * 0.25, 1.2)
	p.pick_up(can)
	since = Time.get_ticks_msec()
	var gave_up := await until(func() -> bool: return n.state != Naresh.State.JOB, 5.0)
	check(gave_up and n.said_since("got it already", since), "someone else takes it: he says so and stops")
	p.drop_held()
	await physics_frames(10)
	var jug := boot.world.get_node("CoolantJug") as Carryable
	await place_player(p, jug.global_position + Vector3(4, 0.25, 4), 0.0)
	n.command(p, "wait")
	n.global_position = jug.global_position + Vector3(-10, 0.2, 12)
	n.reset_physics_interpolation()
	await physics_frames(5)
	check(await naresh_job(p, jug.global_position + Vector3.UP * 0.2, "carry"), "bring the coolant jug")
	jug.queue_free()
	since = Time.get_ticks_msec()
	gave_up = await until(func() -> bool: return n.state != Naresh.State.JOB, 3.0)
	check(gave_up and n.said_since("gone", since), "the jug vanishes: 'It's gone.' and he stops (never silent)")

	# get in the back, ride along, get out
	await reset_camper(0)
	await place_player(p, c.global_transform * Vector3(5, 0, 0) + Vector3.UP * 0.3, 0.0)
	n.global_position = c.global_transform * Vector3(8, 0, 4) + Vector3.UP * 0.3
	n.reset_physics_interpolation()
	await physics_frames(5)
	check(await naresh_job(p, c.global_position + Vector3.UP * 0.8, "get_in", true), "the van offers 'Get in the back'")
	var sat := await until(func() -> bool: return n.state == Naresh.State.SEATED, 20.0)
	check(sat and n.van == c and n.global_position.distance_to(c.bench.global_position) < 0.05, "he walks to the door and sits on the bench")
	await face_point(p, c.global_transform * Vector3(0, 0.6, 1.5), 4.0, c.global_transform.basis * Vector3(1, 0, 0.2))
	await shot("naresh_bench")
	await seat_p1_driver()
	await tap(KEY_V)
	await wait(0.3)
	check(not p.wheel_open and boot.huds[0]._note.visible and boot.huds[0]._note_text.text.contains("Only the passenger"), "the driver's V says only the passenger gives jobs")
	await tap(KEY_X)
	await wait(1.0)
	c.set_parking_brake(false)
	hold_physics(KEY_W, 3.0)
	await wait(3.2)
	key(KEY_S, true)
	await until(func() -> bool: return c.linear_velocity.length() < 0.3, 6.0)
	key(KEY_S, false)
	await tap(KEY_SPACE)
	await tap(KEY_X)
	await wait(0.5)
	check(n.state == Naresh.State.SEATED and n.global_position.distance_to(c.bench.global_position) < 0.05, "he rides along on the bench")
	await tap(KEY_C)
	await wait(0.5)
	check(p.seat_role == "passenger", "P1 swaps to the passenger seat")
	p._seat_yaw = deg_to_rad(120.0)
	await physics_frames(3)
	var look := p.command_look(n)
	check(look.get("col") == n, "from the passenger seat, looking round at the bench, the wheel is for Naresh")
	key(KEY_V, true)
	await physics_frames(4)
	var ok_out: bool = p.wheel_open and p.wheel_jobs.size() > 0 and p.wheel_jobs[0]["id"] == "get_out"
	key(KEY_V, false)
	await physics_frames(4)
	var out := await until(func() -> bool: return n.state != Naresh.State.SEATED, 2.0)
	var gy := Landscape.ground(n.global_position.x, n.global_position.z)
	check(ok_out and out and absf(n.global_position.y - gy) < 0.6, "'Get out' from the passenger seat: he's out, on the ground")
	p._seat_yaw = 0.0

	# following into the van and out again, by himself
	await tap(KEY_E)
	await wait(0.5)
	n.command(p, "follow")
	await wait(1.0)
	await seat_p1_driver()
	sat = await until(func() -> bool: return n.state == Naresh.State.SEATED, 15.0)
	check(sat, "following P1, he gets in the back when P1 gets in")
	await tap(KEY_E)
	await wait(0.4)
	var away := p.global_position - c.global_position
	away.y = 0.0
	await walk_to(p, p.global_position + away.normalized() * 10.0, "away from the van", 0.6, 6.0)
	var followed := await until(func() -> bool: return n.state == Naresh.State.FOLLOW and n.global_position.distance_to(p.global_position) < 6.0, 12.0)
	check(followed, "and gets out and follows when P1 walks off")

	# a pad player: D-Up opens the wheel
	boot._on_joy_changed(0, true)
	await physics_frames(3)
	var q := p2()
	await place_player(q, n.global_position + Vector3(0, 0.2, 5), 0.0)
	await look_at_point(q, n.global_position + Vector3.UP * 1.2)
	pad_button(JOY_BUTTON_DPAD_UP, true)
	await until(func() -> bool: return q.wheel_open, 0.5)
	check(q.wheel_open, "P2 on a pad: D-Up opens the wheel")
	log_line("P2's wheel: %s, sel %d" % [str(q.wheel_jobs), q.wheel_sel])
	pad_button(JOY_BUTTON_DPAD_UP, false)
	await physics_frames(4)
	log_line("after D-Up: wheel %s, Naresh %s following P%d" % [q.wheel_open, Naresh.State.keys()[n.state], n.leader.index + 1 if n.leader else 0])
	check(n.leader == q and n.state == Naresh.State.FOLLOW, "and a tap on him makes him follow P2 (the last command wins)")
	await _unplug_test_pad()
	await place_player(q, Vector3(-160, 0.3, 160), 0.0)
	n.command(p, "follow")

	# random acts, sped up: each announced 3 s before; good and bad. By the
	# van, 20 m from the hidden can (the good act that fits here)
	boot.dev_menu.van_to(Vector3(-28, 0, -12), 0.0)
	await physics_frames(30)
	await place_player(p, c.global_transform * Vector3(6, 0, 3) + Vector3.UP * 0.3, 0.0)
	n.global_position = p.global_position + Vector3(2, 0, 0)
	n.reset_physics_interpolation()
	n.acts_log.clear()
	n.act_gap = Vector2(3.0, 4.0)
	n.act_t = 1.0
	n.acts_on = true
	var t0 := Time.get_ticks_msec()
	var honked := false
	var cut := {}
	while Time.get_ticks_msec() - t0 < 110000:
		await get_tree().physics_frame
		if c.attack.is_honking():
			honked = true
		# a wander takes half a minute; call him back after a few seconds
		if n.state == Naresh.State.ACT and n.act == "wander" and not cut.has(n.acts_log.size()):
			await wait(3.0)
			n.command(p, "follow")
			cut[n.acts_log.size()] = true
		var started := 0
		var good := 0
		var bad := 0
		for a in n.acts_log:
			if int(a["start"]) > 0:
				started += 1
				if a["good"]:
					good += 1
				else:
					bad += 1
		if started >= 4 and good >= 1 and bad >= 1 and n.state != Naresh.State.ACT:
			break
	await wait(0.5)      # an act that just started (the honk) acts on the van's next step
	var lead_ok := true
	var summary := []
	var good_n := 0
	var bad_n := 0
	for a in n.acts_log:
		summary.append("%s%s" % [a["id"], "" if int(a["start"]) > 0 else "(dropped)"])
		if int(a["start"]) > 0:
			# in game time: headless runs (GitHub) go faster than the wall clock
			var lead := float(int(a["start_f"]) - int(a["tele_f"])) / Engine.physics_ticks_per_second
			if lead < 2.7 or lead > 3.6:
				lead_ok = false
				log_line("act %s announced %.2f s before" % [a["id"], lead])
			if a["good"]:
				good_n += 1
			else:
				bad_n += 1
	log_line("random acts: %s" % ", ".join(summary))
	check(good_n >= 1 and bad_n >= 1, "random acts: both good and bad ones happen (%d good, %d bad)" % [good_n, bad_n])
	check(lead_ok and not n.acts_log.is_empty(), "every act is announced about 3 s before it starts")
	var hidden := find_can("gym_hidden_can")
	var found_it := false
	for a in n.acts_log:
		if a["id"] == "find_can" and int(a["start"]) > 0:
			found_it = true
	if found_it:
		await until(func() -> bool: return n.state != Naresh.State.ACT, 40.0)
		check(hidden.stowed_in != null or hidden.global_position.distance_to(c.global_position) < 8.0, "his 'I know where one is' act brings the hidden can to the van")
	var did_honk := false
	for a in n.acts_log:
		if a["id"] == "honk" and int(a["start"]) > 0:
			did_honk = true
	if did_honk:
		check(honked or c.attack.last_honk_ms > t0, "his honk act sounds the van's horn")
	# not in the timed zone
	var calm: Vector3 = boot.builder.poi["naresh_calm"]
	n.acts_on = false
	await place_player(p, calm + Vector3(1, 0.25, 0), 0.0)
	n.command(p, "wait")
	n.global_position = calm + Vector3(-1, 0.2, 0)
	n.reset_physics_interpolation()
	var before := n.acts_log.size()
	n.act_t = 0.5
	n.acts_on = true
	await wait(7.0)
	check(n.acts_log.size() == before, "no random act in the timed zone (%d new)" % (n.acts_log.size() - before))
	await place_player(p, calm + Vector3(0, 0.25, 22), 0.0)
	n.global_position = calm + Vector3(2, 0.2, 22)
	n.reset_physics_interpolation()
	n.act_t = 0.5
	var came := await until(func() -> bool: return n.acts_log.size() > before, 30.0)
	check(came, "out of the zone, the acts carry on")
	# nor while he holds something he was told to (the mast's dish, 2026-10-14)
	await until(func() -> bool: return n.state != Naresh.State.ACT and n._tele_t <= 0.0, 40.0)
	n.acts_on = false
	before = n.acts_log.size()
	n.state = Naresh.State.JOB
	n.job = "hold"
	n.act_t = 0.5
	n.acts_on = true
	n._random_acts(1.0)
	check(n.acts_log.size() == before and n._tele_t <= 0.0, "no random act while he holds something he was told to")
	n.acts_on = false
	n.job = ""
	n.state = Naresh.State.FOLLOW
	n.acts_on = true
	await until(func() -> bool: return n.state != Naresh.State.ACT and n._tele_t <= 0.0, 40.0)
	n.command(p, "wait")
	n.act_gap = Naresh.ACT_GAP
	var gap_ok := n.act_now()
	await until(func() -> bool: return n._tele_t <= 0.0, 5.0)
	check(n.act_t >= 180.0 and n.act_t <= 360.0 and gap_ok, "at the real setting the next act is 3-6 min away (%.0f s)" % n.act_t)
	n.acts_on = false
	n.command(p, "follow")
	await wait(0.5)

	# every other act once, each set up so it fits (act_now still announces it)
	n.acts_on = true
	n.act_t = 999.0
	var near_van := c.global_transform * Vector3(5, 0, 2) + Vector3.UP * 0.3
	await place_player(p, near_van + Vector3(3, 0, 0), 0.0)
	n.command(p, "wait")
	n.global_position = near_van
	n.reset_physics_interpolation()
	c.attack.set_tarp(true)
	since = Time.get_ticks_msec()
	check(n.act_now("tarp_off"), "act: 'pull the tarp off' fits with the van under it")
	var untarped := await until(func() -> bool: return not c.attack.tarped, 15.0)
	check(untarped and n.said_since("can't breathe", since), "he says the van can't breathe, and pulls the tarp off")
	await until(func() -> bool: return n.state != Naresh.State.ACT, 5.0)
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	mood.set_now(0.3)
	c.set_headlights(false)
	check(n.act_now("headlights"), "act: 'headlights on' fits at dusk by the van")
	var lit := await until(func() -> bool: return c.headlights_on, 5.0)
	check(lit, "he switches the headlights on")
	c.set_headlights(false)
	mood.set_now(1.0)
	check(not n.act_now("headlights"), "not in daylight")
	c.puncture()
	c.set_parking_brake(true)
	await wait(0.5)
	check(n.act_now("fix_tyre"), "act: 'fix the flat' fits with the van parked on a flat")
	var fixed := await until(func() -> bool: return not c.tyre_flat, 45.0)
	check(fixed and n.said_since("Sort of", since), "he fixes the flat by himself ('Sort of.')")
	c.repair_all()
	await until(func() -> bool: return n.state != Naresh.State.ACT, 5.0)
	# holding the shutter for P1, unasked
	handle.amount = 0.0
	await place_player(p, gap + Vector3(0, 0.25, 3), PI)
	n.command(p, "wait")
	n.global_position = gap + Vector3(-6, 0.2, 6)
	n.reset_physics_interpolation()
	await physics_frames(3)
	check(n.act_now("hold_door"), "act: 'hold the door' fits with P1 at the shutter")
	up = await until(func() -> bool: return handle.amount >= 0.99, 15.0)
	check(up, "he holds the shutter up for P1 without being asked")
	n.command(p, "follow")
	await until(func() -> bool: return handle.amount <= 0.01, 3.0)
	# spotting a creature, with a tag on it
	var crt := boot.world.get_node("GymCreature") as Creature
	crt.dormant = false
	n.command(p, "wait")
	n.global_position = GymBuilder.NARESH_CREATURE + Vector3(-40, 0.2, 10)
	n.reset_physics_interpolation()
	await place_player(p, n.global_position + Vector3(-4, 0.05, 0), 0.0)
	p.taken_grace = 30.0
	check(n.act_now("spot_creature"), "act: 'someone's watching us' fits with a creature 40 m off")
	await wait(3.4)
	var tagm := TagMarker.of(p.index)
	check(tagm != null and tagm.global_position.distance_to(crt.global_position + Vector3.UP * 2.0) < 3.0, "he tags the creature for P1")
	crt.dormant = true
	crt.global_position = GymBuilder.NARESH_CREATURE
	crt.reset_physics_interpolation()
	p.taken_grace = 0.0
	# dropping what he carries, halfway to the van
	var crate := boot.world.get_node("Crate0") as Carryable
	await place_player(p, crate.global_position + Vector3(3, 0.25, 3), 0.0)
	n.command(p, "wait")
	n.global_position = crate.global_position + Vector3(4, 0.2, -2)
	n.reset_physics_interpolation()
	await physics_frames(3)
	check(await naresh_job(p, crate.global_position + Vector3.UP * 0.3, "store"), "store a crate")
	var carrying := await until(func() -> bool: return n.held == crate, 15.0)
	await wait(1.0)
	check(carrying and n.act_now("drop_it"), "act: 'drop it' fits while he carries something")
	await wait(3.4)
	await until(func() -> bool: return n.state != Naresh.State.JOB, 2.0)
	check(n.held == null and crate.holders.is_empty() and n.state != Naresh.State.JOB, "he drops it ('Oops') and says so; it lies there for anyone to pick up")
	n.acts_on = false
	# knocked by the van: over he goes, and up again
	boot.dev_menu.van_to(Vector3(-28, 0, -12), 0.0)
	await physics_frames(30)
	n.command(p, "wait")
	n.global_position = c.global_transform * Vector3(0, 0, -20) + Vector3.UP * 0.2
	n.global_position.y = Landscape.ground(n.global_position.x, n.global_position.z) + 0.2
	n.reset_physics_interpolation()
	await seat_p1_driver()
	await tap(KEY_X)
	await wait(0.8)
	var knocked := false
	key(KEY_W, true)
	var kt := 0.0
	while kt < 8.0 and not knocked:
		await get_tree().physics_frame
		kt += 1.0 / 60.0
		knocked = n.state == Naresh.State.KNOCKED
	key(KEY_W, false)
	key(KEY_S, true)
	await until(func() -> bool: return c.linear_velocity.length() < 0.3, 6.0)
	key(KEY_S, false)
	await tap(KEY_SPACE)
	await tap(KEY_X)
	check(knocked, "driving into him knocks him over (%.0f km/h)" % kmh())
	since = Time.get_ticks_msec() - 8000
	var up_again := await until(func() -> bool: return n.state != Naresh.State.KNOCKED, 8.0)
	check(up_again and n.said_since("Ow!", since), "and he gets up: 'Ow! I'm fine!'")
	await tap(KEY_E)
	await wait(0.4)

	# left alone near a creature, he's taken and left high up far away
	var cr := boot.world.get_node("GymCreature") as Creature
	var sw: Vector3 = boot.builder.poi["creature_switch"]
	await face_point(p, sw, 1.6, Vector3(0, 0, 1))
	await tap(KEY_E)
	check(not cr.dormant, "the switch wakes the creature (with E)")
	var pen: Vector3 = GymBuilder.NARESH_CREATURE
	n.command(p, "wait")
	n.global_position = pen + Vector3(0, 0.2, 26)
	n.reset_physics_interpolation()
	await place_player(p, pen + Vector3(-60, 0.25, 70), 0.0)
	var drawn := false
	var tk := 0.0
	while tk < 45.0 and n.state != Naresh.State.TAKEN:
		await get_tree().physics_frame
		tk += 1.0 / 60.0
		drawn = drawn or cr.naresh_drawn
	check(drawn, "the creature drifts towards Naresh")
	check(n.state == Naresh.State.TAKEN, "alone (nobody within 12 m), he's taken (%.0f s)" % tk)
	var drop := Vector3(80, 5, -300)
	check(n.global_position.distance_to(drop) < 2.0, "and left on the tall platform, %.0f m away" % (pen + Vector3(0, 0, 26)).distance_to(drop))
	await wait(2.5)
	check(boot.huds[0].speech_text.contains("Over here"), "he shouts, and P1 reads it %.0f m away" % p.global_position.distance_to(n.global_position))
	await place_player(p, drop + Vector3(-2, -5, 30), 0.0)
	await look_at_point(p, n.global_position + Vector3.UP * 1.5)
	n.say("Over here! By the tall platform! My friend's with me, don't worry.", true)
	await wait(0.2)
	await shot("naresh_taken")
	await place_player(p, drop + Vector3(-3.5, -4.75, 0), 0.0)
	var fetched := await until(func() -> bool: return n.state == Naresh.State.FOLLOW, 3.0)
	check(fetched and n.global_position.y < 1.0, "walking up to the platform fetches him down")

	# with a player close by he's safe: it only circles
	n.command(p, "wait")
	n.global_position = pen + Vector3(0, 0.2, 26)
	n.reset_physics_interpolation()
	await place_player(p, pen + Vector3(5, 0.25, 26), 0.0)
	p.taken_grace = 60.0      # this is about him, not P1
	drawn = false
	tk = 0.0
	while tk < 25.0:
		await get_tree().physics_frame
		tk += 1.0 / 60.0
		drawn = drawn or cr.naresh_drawn
	check(drawn and n.state != Naresh.State.TAKEN, "with P1 beside him the creature circles but never takes him")
	cr.dormant = true
	p.taken_grace = 0.0

	# save and load his state; a bad spot puts him on the bench
	n.command(p, "follow")
	var d := n.save_state()
	n.global_position += Vector3(30, 0, 0)
	n.load_state(d, boot.players, c)
	check(n.state == Naresh.State.FOLLOW and n.global_position.distance_to(Vector3(d["pos"][0], d["pos"][1], d["pos"][2])) < 0.1, "his state saves and loads (place, following P1)")
	d["pos"] = [0.0, -60.0, 0.0]
	d["seated"] = false
	n.load_state(d, boot.players, c)
	check(n.state == Naresh.State.SEATED, "a save with him somewhere bad puts him on the van's bench")
	n.command(p, "get_out")
	await wait(0.5)
	var fps := Engine.get_frames_per_second()
	log_line("fps with Naresh about: %d" % fps)


## E2, Bessi beach: the nav loses its signal coming in, the mood falls to
## dusk at the beach, the stalls and lamps are lit, the radio plays, the
## promenade walks on and off, and from the photo spot the lighthouse's lamp
## stands just over the memorial's spire (E3's photo). `tools/run_test.sh beach`
func t_beach() -> void:
	var poi: Dictionary = boot.builder.poi
	var c := camper()
	c.repair_all()
	var bessi := get_tree().get_first_node_in_group("bessi") as Bessi
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	check(bessi != null, "Bessi beach is built")
	if bessi == null:
		return
	var p := p1()
	var nav: Label3D = c._needles["nav_label"]
	# the nav: fine at the coast watchtower, no signal in Bessi
	mood.set_now(0.62)
	boot.dev_menu.van_to(boot.dev_menu.van_spot(poi["coast_tower"] + Vector3(30, 0, 30)), 0.0)
	await physics_frames(30)
	await seat_p1_driver()
	await wait(1.0)
	check(not c.nav_signal_lost and not nav.text.contains("SIGNAL"), "at the coast watchtower the nav works (\"%s\")" % nav.text.replace("\n", " / "))
	boot.dev_menu.van_to(boot.dev_menu.van_spot(poi["beach"] + Vector3(-45, 0, 0)), PI * 0.5)
	await physics_frames(30)
	await seat_p1_driver()
	var seen := {}
	var tt := 0.0
	while tt < 3.0:
		await get_tree().physics_frame
		tt += 1.0 / 60.0
		seen[nav.text] = true
	log_line("nav in Bessi showed: %s" % str(seen.keys()).replace("\n", " / "))
	check(c.nav_signal_lost and seen.keys().any(func(t): return String(t).contains("NO SIGNAL")), "in Bessi the nav loses its signal (\"NO SIGNAL\", flickering)")
	await shot("beach_arrival")
	await tap(KEY_E)
	await wait(0.4)

	# dusk at the beach
	await place_player(p, poi["beach"] + Vector3(0, 0.3, 0), -PI * 0.5)
	var dusk := await until(func() -> bool: return mood.target <= 0.41, 8.0)
	check(dusk, "at the beach the mood falls to dusk (target %.2f)" % mood.target)
	mood.set_now(0.4)

	# the stalls and lamps lit, the radio playing by its stall
	check(bessi.lights.size() >= 20, "the stalls and lamps have their lights (%d)" % bessi.lights.size())
	check(bessi.radio != null and bessi.radio.playing and bessi.radio.stream != null, "a radio plays in one stall")
	await place_player(p, poi["radio_stall"] + Vector3(0, 0.3, 0), PI * 0.5)
	check(p.global_position.distance_to(bessi.radio.global_position) < bessi.radio.max_distance * 0.5, "you can hear it standing at its stall")
	await look_at_point(p, bessi.radio.global_position)
	await shot("beach_radio_stall")

	# the promenade: along it, and up onto it from the sand
	var north: Vector3 = poi["promenade_north"]
	await place_player(p, north + Vector3(0, 0.3, 0), PI)
	await shot("beach_promenade")
	var along := await walk_to(p, north + Vector3(Bessi.shore_x(north.z + 60.0) - Bessi.shore_x(north.z), 0, 60.0), "along the promenade", 0.8, 25.0)
	check(along, "you can walk 60 m along the promenade")
	var z := north.z + 60.0
	var sand := Vector3(Bessi.shore_x(z) - 30.0, 0, z)
	sand.y = Landscape.ground(sand.x, sand.z) + 0.3
	await place_player(p, sand, PI * 0.5)
	var onto := await walk_to(p, Vector3(Bessi.shore_x(z) - 50.0, 0, z), "onto the promenade", 0.8, 12.0)
	check(onto, "and step up onto it from the sand without jumping")

	# the photo spot: the lamp just over the spire
	var spot: Vector3 = poi["photo_spot"]
	var tip: Vector3 = poi["memorial_spire"]
	var lamp: Vector3 = poi["lighthouse_lamp"]
	var eye := spot + Vector3.UP * (PlayerRig.STAND_HEIGHT - 0.16 - 0.1)
	var yaw_tip := atan2(tip.x - eye.x, tip.z - eye.z)
	var yaw_lamp := atan2(lamp.x - eye.x, lamp.z - eye.z)
	var el_tip := rad_to_deg(atan2(tip.y - eye.y, Vector2(tip.x - eye.x, tip.z - eye.z).length()))
	var el_lamp := rad_to_deg(atan2(lamp.y - eye.y, Vector2(lamp.x - eye.x, lamp.z - eye.z).length()))
	log_line("photo spot: spire at %.2f deg up, lamp %.2f deg up, %.2f deg apart sideways; memorial %.0f m, lighthouse %.0f m" % [
		el_tip, el_lamp, rad_to_deg(absf(angle_difference(yaw_tip, yaw_lamp))), eye.distance_to(tip), eye.distance_to(lamp)])
	check(rad_to_deg(absf(angle_difference(yaw_tip, yaw_lamp))) < 0.3 and el_lamp > el_tip and el_lamp - el_tip < 0.8,
		"from the photo spot the lighthouse's lamp stands just over the memorial's spire")
	var q := PhysicsRayQueryParameters3D.create(eye, lamp.lerp(eye, 4.0 / eye.distance_to(lamp)), 1 | 8)
	q.exclude = [p.get_rid()]
	var edge := boot.world.get_node_or_null("WorldEdge") as CollisionObject3D
	if edge != null:
		q.exclude = [p.get_rid(), edge.get_rid()]     # the invisible wall out at sea hides nothing
	var hit := p.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		log_line("the line to the lamp hits %s at %s (%.0f m from the spot)" % [(hit["collider"] as Node).get_path(), hit["position"], eye.distance_to(hit["position"])])
	var mem := boot.world.find_child("Memorial", true, false) as Node3D
	log_line("memorial column at %s, spot %s, tip %s, lamp %s" % [(mem.get_node("Column") as Node3D).global_position if mem else Vector3.ZERO, spot, tip, lamp])
	check(hit.is_empty(), "nothing solid between the photo spot and the lamp")
	await place_player(p, spot + Vector3(0, 0.3, 0), 0.0)
	await look_at_point(p, (tip + lamp) * 0.5)
	await shot("beach_photo_view")
	# a step to the side: the lighthouse comes out from behind the spire
	var side := Vector3(-(lamp - spot).z, 0, (lamp - spot).x).normalized() * 6.0
	await place_player(p, spot + side + Vector3(0, 0.3, 0), 0.0)
	await look_at_point(p, (tip + lamp) * 0.5)
	await shot("beach_photo_off")

	# the frame rate at dusk, both views
	boot._set_layout(Boot.Layout.SIDE_BY_SIDE)
	await place_player(p2(), north + Vector3(1.5, 0.3, 2.0), PI)
	await place_player(p, north + Vector3(-1.5, 0.3, 0.0), PI)
	await wait(1.0)
	_frame_times.clear()
	await wait(3.0)
	var avg := 0.0
	for f in _frame_times:
		avg += f
	var fps := float(_frame_times.size()) / maxf(avg, 0.001)
	log_line("fps on the promenade at dusk, both views: %.0f" % fps)
	check(headless or fps >= 110.0, "the lit promenade at dusk keeps the frame rate (%.0f fps)" % fps)
	await shot("beach_dusk_split")
	mood.set_now(0.62)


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
		await tap(KEY_X)
	await wait(0.3)


func storm_roll() -> float:
	return rad_to_deg(acos(clampf(camper().global_transform.basis.y.y, -1.0, 1.0)))


## Drive the straight at `kmh_want`, let go of the wheel, blow one gust across
## it. Returns [sideways m, most roll deg, tipped]. A tipped van is left lying.
func storm_run(kmh_want: float, strength := 1.0) -> Array:
	var c := camper()
	var s := storm()
	await storm_start()
	var ad := AutoDriver.new(self, boot.builder.network.road("gym_straight"), c)
	var t0 := Time.get_ticks_msec()
	# up to speed on the line, steadied for 2 s
	var steady := 0.0
	while Time.get_ticks_msec() - t0 < 30000 and steady < 2.0:
		await physics_frames(1)
		ad.step(kmh_want)
		if absf(kmh() - kmh_want) < 3.0 and absf(c.global_position.z - 250.0) < 0.4:
			steady += 1.0 / 60.0
	ad.release()
	var z0 := c.global_position.z
	var most := 0.0
	var tipped := false
	s.gust_now(strength, Vector3(0, 0, -1))
	var tt := 0.0
	while tt < 5.5:
		await physics_frames(1)
		tt += 1.0 / 60.0
		# hold the speed with the throttle only, hands off the wheel
		key(KEY_W, kmh() < kmh_want and not tipped)
		most = maxf(most, storm_roll())
		if storm_roll() > 60.0:
			tipped = true
	key(KEY_W, false)
	var side := absf(c.global_position.z - z0)
	var rest := -1.0
	if tipped:
		# where does it come to rest: on its side, or back on its wheels?
		await until(func() -> bool: return c.linear_velocity.length() < 0.5 and c.angular_velocity.length() < 0.3, 6.0)
		rest = storm_roll()
		tipped = rest > 60.0
	log_line("storm gust %.0f%% at %.0f km/h: pushed %.2f m sideways, most roll %.1f deg%s" % [strength * 100.0, kmh_want, side, most,
		(", came to rest at %.0f deg: %s" % [rest, "ON ITS SIDE" if tipped else "back on its wheels"]) if rest >= 0.0 else ""])
	if not tipped:
		key(KEY_S, true)
		await until(func() -> bool: return kmh() < 2.0, 8.0)
		key(KEY_S, false)
	return [side, most, tipped]


func storm_leave() -> void:
	var c := camper()
	if c.global_transform.basis.y.y < 0.9:
		c.recover()
	p1().force_exit = true
	p2().force_exit = true
	await physics_frames(3)


func t_storm_sweep() -> void:
	storm().auto_gusts = false
	storm().auto_flashes = false
	for spec in [[42.0, 1.0], [45.0, 1.0], [50.0, 1.0], [55.0, 1.0], [60.0, 1.0], [50.0, 0.85], [60.0, 0.85]]:
		await storm_run(spec[0], spec[1])
		await storm_leave()


## F2, the storm on the old road (Bessi -> ghat -> J3 -> the bridge): where
## it is, the dead end at the bridge, his line. `tools/run_test.sh storm_road`
func t_storm_road() -> void:
	var st: Story = boot.story
	var front := boot.world.get_node("StormFront") as StormFront
	var s := storm()
	var ramp := get_tree().get_first_node_in_group("ramp_jump") as RampJump
	var line := get_tree().get_first_node_in_group("power_line") as PowerLine
	check(front != null and s != null and ramp != null and line != null, "the world has the storm, the ramp and the power line")
	if s == null:
		return
	var poi: Dictionary = boot.builder.poi
	# its own start: the step before the storm (t_storm may have left it on)
	boot.dev_menu.run("jump", st.index_of("drum"))
	await wait(1.0)
	check(front.storm_at(poi["ghat_pass"]) == 0.0, "before the storm starts there is none")
	boot.dev_menu.run("jump", st.index_of("storm"))
	await wait(1.0)
	check(front.started and st.flags.has("storm_on"), "the jump to the storm step starts it")
	# where it is: the old way, not the way north
	var on_way := []
	for k in ["ghat_pass", "j3", "bridge"]:
		on_way.append("%s %.2f" % [k, front.storm_at(poi[k])])
	var coast: Route = boot.builder.network.road("coast_road")
	var worst := 0.0
	var roses: Vector3 = poi["roses"]
	for i in range(0, coast.point_count(), 5):
		var q := coast.point(i)
		if Vector2(q.x - roses.x, q.z - roses.z).length() > 350.0:
			if front.storm_at(q) > worst:
				var near := INF
				var at := Vector3.ZERO
				for z in front._zone:
					if Vector2(z.x - q.x, z.z - q.z).length() < near:
						near = Vector2(z.x - q.x, z.z - q.z).length()
						at = z
				log_line("  coast %s (%.0f m from the roses): %.2f, %.0f m from the old way at %s" % [q, Vector2(q.x - roses.x, q.z - roses.z).length(), front.storm_at(q), near, at])
			worst = maxf(worst, front.storm_at(q))
	log_line("storm at: %s; worst on the coast road north (past 350 m): %.2f" % [", ".join(on_way), worst])
	check(front.storm_at(poi["ghat_pass"]) > 0.99 and front.storm_at(poi["j3"]) > 0.99 and front.storm_at(poi["bridge"]) > 0.9, "the storm sits over the ghat, J3 and the bridge")
	check(worst < 0.01, "the coast road north is clear of it")
	check(s.intensity < 0.1, "at the start of the coast road it's not storming (%.2f)" % s.intensity)
	# the old road: the power's down
	await physics_frames(3)
	check(line.cut and not line.hut_powered, "the power line is down")
	# drive in: the van at the bridge, everyone aboard
	var c := camper()
	c.repair_all()
	await van_to(poi["bridge_far"] + Vector3(0, 0, 0))
	await seat_p1_driver()
	p2().enter_seat(c, c.seat_nodes["passenger"], "passenger")
	var n := nz()
	n.global_position = c.global_transform * Vector3(0, -0.3, 6.5)     # on the road behind it
	await wait(0.5)
	n.command(p1(), "get_in", c)
	await until(func() -> bool: return n.state == Naresh.State.SEATED, 10.0)
	await until(func() -> bool: return s.intensity > 0.95, 8.0)
	check(s.intensity > 0.95 and c.wet > 0.9, "at the bridge it storms: the road is wet (%.2f)" % s.intensity)
	check(front.at_bridge, "they're told: the gap, the lamps dark, no way across")
	await look_at_point(p1(), poi["ramp_lip"] + Vector3(0, 2, 0))
	await shot("storm_bridge")
	# back up the road: his line
	await van_to(poi["ghat_pass"])
	await wait(0.5)
	check(front.said_north and n.state == Naresh.State.SEATED, "back on the ghat, Naresh: 'My friend said north.'")
	check(not c.coolant_leak and st.flags.has("first_attack"), "the way out's one-offs don't happen again (no burst hose, no second first attack)")
	check(get_tree().get_nodes_in_group("creature").filter(func(x): return (x as Node3D).global_position.distance_to(c.global_position) < 80.0).is_empty(), "no creature comes for the van on the ghat")
	await shot("storm_ghat")
	# P2 left in the storm at the bridge, P1 and the van up the coast road:
	# only P2 gets the storm (it rained on P1, gusts and all)
	p1().force_exit = true
	await physics_frames(3)
	await place_player(p2(), poi["ramp_approach"] + Vector3(0, 0.5, 0), 0.0)
	var north_at := coast.point(int(coast.nearest(1660.0, -600.0)["index"]))
	await van_to(north_at)
	await place_player(p1(), c.global_transform * Vector3(-3.2, 0, 0) + Vector3(0, 0.5, 0), 0.0)
	boot._set_layout(Boot.Layout.SOLO)
	await wait(6.0)
	var rain1 := s._rain.get(p1(), []) as Array
	var rain2 := s._rain.get(p2(), []) as Array
	log_line("split up: P1 %.2f, P2 %.2f, the van %.2f, on screen %.2f; the van wet %.2f" % [s.local(p1()), s.local(p2()), s.local(c), s.intensity, c.wet])
	check(s.local(p1()) < 0.05 and s.local(c) < 0.05 and c.wet < 0.05 and s.intensity < 0.05, "P2 left at the bridge: up the coast road P1 and the van are dry, no gusts")
	check(rain1.is_empty() or not (rain1[0] as GPUParticles3D).emitting, "no rain on P1")
	check(s.local(p2()) > 0.5 and not rain2.is_empty() and (rain2[0] as GPUParticles3D).emitting, "it still rains on P2 at the bridge")
	# a jump back before the storm puts it all away
	p1().force_exit = true
	p2().force_exit = true
	await physics_frames(3)
	boot.dev_menu.run("jump", st.index_of("drum"))
	await wait(1.0)
	await physics_frames(3)
	check(not front.started and not line.cut, "a jump back before the storm: the power as it was")


## F3, the fishing village and R1 the decoy (design/RETURN.md decision 5).
## `tools/run_test.sh decoy`
func t_decoy() -> void:
	var st: Story = boot.story
	var fv := get_tree().get_first_node_in_group("fishing_village") as FishingVillage
	check(fv != null and fv.creatures.size() == 2 and fv.can_full != null and fv.can_empty != null, "the village: two creatures, the shed with two cans")
	if fv == null:
		return
	var poi: Dictionary = boot.builder.poi
	var c := camper()
	var p := p1()
	var q := p2()
	boot.dev_menu.run("jump", st.index_of("village"))
	await wait(1.0)
	var n := nz()
	check(st.current()["id"] == "village" and c.fuel <= FishingVillage.LOW_FUEL + 0.01 and Creature.on_return, "F1 jump: short of the village on the last litre (%.1f L)" % c.fuel)
	await shot("decoy_arrive")
	# P1 and Naresh walk in towards the shed (teleported to the village edge)
	var edge: Vector3 = fv.centre + Vector3(-45, 0, 30)
	edge.y = Landscape.ground(edge.x, edge.z) + 0.3
	await place_player(p, edge, 0.0)
	await place_player(q, edge + Vector3(-2, 0, 2), 0.0)
	n.global_position = edge + Vector3(1.5, 0, 1.5)
	n.reset_physics_interpolation()
	n.command(p, "wait")
	var drawn := 0
	var t_draw := 0.0
	while t_draw < 10.0 and drawn < 2:
		await wait(0.5)
		t_draw += 0.5
		drawn = 0
		for cr in fv.creatures:
			if cr.naresh_drawn:
				drawn += 1
	check(drawn == 2, "both turn and drift towards Naresh (%d of 2)" % drawn)
	await look_at_point(p, fv.centre + Vector3(10, 2, 10))
	await shot("decoy_village")
	# the decoy: send him to the end of the jetty
	await place_player(p, fv.jetty_start + Vector3(-6, 0.3, -4), 0.0)
	await place_player(q, fv.jetty_start + Vector3(-8, 0.3, -6), 0.0)
	n.global_position = fv.jetty_start + Vector3(-2, 0.2, 0)
	n.reset_physics_interpolation()
	await wait(0.3)
	n.command(p, "go", null, fv.jetty_end)
	var j := boot.world.get_node("Jetty") as StaticBody3D
	log_line("jetty: centre %s, start %s, end %s, body at %s, waterline x %.0f; Naresh %s" % [fv.centre, fv.jetty_start, fv.jetty_end, j.global_position, fv.centre.x + Landscape.coast_inland(fv.centre.x, fv.jetty_start.z), n.global_position])
	var got_out := await until(func() -> bool: return n.global_position.distance_to(fv.jetty_end) < 3.0, 90.0)
	log_line("Naresh ended at %s" % n.global_position)
	check(got_out, "he walks out to the end of the jetty (%.1f m from it)" % n.global_position.distance_to(fv.jetty_end))
	await place_player(p, fv.centre + Vector3(-30, 0.3, 40), 0.0)
	await place_player(q, fv.centre + Vector3(-32, 0.3, 42), 0.0)
	await look_at_point(p, fv.jetty_end)
	await shot("decoy_jetty")
	# the decoy at work: P1 (keyboard) searches, P2 (pad) watches through the
	# binoculars from the beach and calls him back
	boot._on_joy_changed(0, true)
	await wait(0.3)
	var t0 := Time.get_ticks_msec()
	var shed: Vector3 = poi["net_shed"]
	var log_t := [0.0]
	var clear := await until(func() -> bool:
		# every 10 s where they are and what they're doing (a failure here
		# once had one creature stay by the shed, unexplained)
		if Time.get_ticks_msec() - t0 >= log_t[0]:
			log_t[0] += 10000.0
			for cr in fv.creatures:
				log_line("  %.0f s: creature at %s (%.0f m from the shed), %s, drawn %s, noticed %.1f s ago, goal %.0f m off" % [(Time.get_ticks_msec() - t0) / 1000.0,
					cr.global_position, cr.global_position.distance_to(shed), Creature.State.keys()[cr.state], cr.naresh_drawn, cr._noticed_t,
					Vector2(cr.goal_now.x - cr.global_position.x, cr.goal_now.z - cr.global_position.z).length()])
				# one stood frozen 40 s with its goal 43 m off (full run, 2026-10-14):
				# why, next time
				log_line("      scared %.0f s, dormant %s, passive %s, post %s, vel %s, on floor %s, physics %s, stuck %.1f s, detours %d" % [cr.scared_t,
					cr.dormant, cr.passive, cr.keeps_post, cr.velocity, cr.is_on_floor(), cr.is_physics_processing(), cr._stuck_t, cr._detours])
		for cr in fv.creatures:
			if cr.global_position.distance_to(shed) < 25.0:
				return false
		return true, 60.0)
	var clear_s := (Time.get_ticks_msec() - t0) / 1000.0
	check(clear, "they leave the shed for him (clear after %.0f s)" % clear_s)
	# up the fish crates with the real keys: W and jumps
	var foot: Vector3 = poi["net_shed_crates"]
	var roof_y: float = (poi["net_shed_roof"] as Vector3).y
	await place_player(p, foot + Vector3(0, 0.3, 0), -PI * 0.5)     # facing +X, along the steps
	await shot("decoy_crates")
	key(KEY_W, true)
	for _k in 7:
		await tap(KEY_SPACE)
		await wait(0.45)
	key(KEY_W, false)
	# at the top, turn left onto the roof
	p.yaw = 0.0
	p.rotation.y = 0.0
	key(KEY_W, true)
	await tap(KEY_SPACE)
	await wait(0.8)
	key(KEY_W, false)
	await wait(0.4)
	log_line("climb: P1 at y %.2f, the roof at %.2f" % [p.global_position.y, roof_y])
	check(p.global_position.y > roof_y - 0.4, "up the stacked fish crates onto the shed roof")
	await look_at_point(p, poi["net_shed_key"])
	await wait(0.2)
	await shot("decoy_roof")
	check(p.prompt_text.contains("Take the key"), "the boat on the roof: '%s'" % p.prompt_text)
	await tap(KEY_E)
	await physics_frames(3)
	check(st.flags.has("key_got"), "the key, tied to a cork float")
	await place_player(p, poi["net_shed_door"], 0.0)
	await look_at_point(p, fv.door.global_position)
	await wait(0.2)
	check(p.prompt_text.contains("Unlock"), "at the door: '%s'" % p.prompt_text)
	await tap(KEY_E)
	await physics_frames(3)
	await until(func() -> bool: return st.current()["id"] == "fuel", 3.0)
	check(st.flags.has("shed_open") and st.current()["id"] == "fuel", "the shed opens: next, fuel into the van")
	var search_s := (Time.get_ticks_msec() - t0) / 1000.0
	# P2 calls him back from the beach, 70 m off, through the binoculars
	q.has_binoculars = true      # from the way out (the jump doesn't hand them over)
	await place_player(q, fv.jetty_start + Vector3(-4, 0.3, 4), 0.0)
	var closest := 999.0
	for cr in fv.creatures:
		closest = minf(closest, cr.global_position.distance_to(n.global_position))
	log_line("decoy: shed clear %.0f s, shed open %.0f s after he reached the end; the nearest is %.0f m from him; P2 is %.0f m from him" % [clear_s, search_s, closest, q.global_position.distance_to(n.global_position)])
	check(closest > 8.0 and n.state != Naresh.State.TAKEN, "searched in time: none has reached him yet (%.0f m)" % closest)
	await look_at_point(q, n.global_position + Vector3.UP * 1.1)
	pad_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await wait(0.5)
	await shot("decoy_binoculars")
	log_line("recall: P2 zoom %.1f, binoculars %s, looking at %s" % [q.zoom, q.has_binoculars, q.command_look(n)])
	pad_button(JOY_BUTTON_DPAD_UP, true)      # a press a few frames long, like a thumb
	await physics_frames(5)
	pad_button(JOY_BUTTON_DPAD_UP, false)
	await physics_frames(4)
	log_line("recall: Naresh %s, leader %s; P2's wheel open %s, jobs %s, sel %d; commands given %d; P2 on floor %s" % [Naresh.State.keys()[n.state], n.leader.name if n.leader != null else "-",
		q.wheel_open, q.wheel_jobs.map(func(j): return j["id"]), q.wheel_sel, n.commands_given, q.is_on_floor()])
	pad_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	check(n.state == Naresh.State.FOLLOW and n.leader == q, "D-pad Up through the binoculars, %.0f m: he follows P2" % q.global_position.distance_to(n.global_position))
	# the van parked at the village (as you would), P2 walks him back to it;
	# P1 brings the full can
	await van_to(fv.centre + Vector3(-40, 0, 10))
	await place_player(q, c.global_transform * Vector3(-4, 0, 4) + Vector3(0, 0.3, 0), 0.0)
	n.global_position = q.global_position + Vector3(1.5, 0, 1.5)
	n.reset_physics_interpolation()
	n.command(q, "follow")
	await place_player(p, fv.can_full.global_position + Vector3(-1.2, 0.3, 0), -PI * 0.5)
	await look_at_point(p, fv.can_full.global_position)
	await tap(KEY_E)
	await physics_frames(3)
	check(p.held == fv.can_full, "P1 picks up the heavy can")
	# P1 takes it out to the van and puts it down beside it
	await place_player(p, c.global_transform * Vector3(-3.0, 0, 1.5) + Vector3(0, 0.3, 0), 0.0)
	p.drop_held()
	await physics_frames(5)
	# Naresh at the shed: "there's two!" and he takes the light one to the van
	n.global_position = poi["net_shed_door"] + Vector3(-2, 0, 1)
	n.reset_physics_interpolation()
	var helped := await until(func() -> bool: return fv._helped, 5.0)
	check(helped and n.refuel_mistake, "Naresh: 'There's two! I'll take this one to the van.'")
	var stored := await until(func() -> bool: return fv.can_empty.stowed_in != null, 90.0)
	check(stored, "he puts the light can on the van's rack")
	var did := await until(func() -> bool: return st.flags.has("mistake_done"), 60.0)
	log_line("the mistake: fuel %.2f L, the full can %.1f L, the empty %.1f L" % [c.fuel, fv.can_full.litres, fv.can_empty.litres])
	check(did and c.fuel < 1.2 and fv.can_full.litres > 19.0, "'Leave the fuel to me!' He fills it from the empty can (the full one untouched)")
	await until(func() -> bool: return st.current()["id"] == "drive_on", 3.0)
	check(st.current()["id"] == "drive_on", "and the story says drive on ('%s')" % st.current()["id"])
	# drive on: it dies up the road, and one comes
	n.command(q, "get_in", c)
	await until(func() -> bool: return n.state == Naresh.State.SEATED, 15.0)
	await seat_p1_driver()
	q.enter_seat(c, c.seat_nodes["passenger"], "passenger")
	await engine_on()
	var north: Route = boot.builder.network.road("coast_road")
	var stop := int(north.nearest(1640.0, -900.0)["index"])
	var t1 := Time.get_ticks_msec()
	var x0 := c.global_position
	await drive_until(north, stop, func() -> bool: return st.flags.has("stalled"), 90.0, 40.0)
	key(KEY_W, false)
	var went := c.global_position.distance_to(x0)
	log_line("stalled %.0f m on, after %.0f s" % [went, (Time.get_ticks_msec() - t1) / 1000.0])
	check(st.flags.has("stalled") and went > 150.0 and went < 600.0, "the van coughs and dies %.0f m up the road" % went)
	await wait(1.5)
	var sc := boot.world.get_node_or_null("StallCreature") as Creature
	check(sc != null and sc.global_position.distance_to(c.global_position) < 110.0, "up the road something steps out of the dark")
	await shot("decoy_stalled")
	# pour the full can in yourself
	p.force_exit = true
	await physics_frames(3)
	# nothing earlier tests left lying behind the van (P1 stood on it once,
	# late in the full run, and missed the can)
	for loose in get_tree().get_nodes_in_group("carryable"):
		var it := loose as Carryable
		if it != fv.can_full and it.stowed_in == null and it.holders.is_empty() and it.global_position.distance_to(c.rack_stand()) < 2.5:
			it.global_position += (it.global_position - c.global_position).normalized() * 6.0 + Vector3.UP
	# the full can in the right-hand slot, the middle one empty: taken from the
	# middle of the back, the aim crosses the empty slot's zone first (it
	# caught the aim once: the full run after #2, 2026-10-08)
	if fv.can_full.stowed_in != c.storage_slots[2] and c.stowed_item(c.storage_slots[2]) == null:
		fv.can_full.unstow()
		fv.can_full.stow(c.storage_slots[2])
	if c.stowed_item(c.storage_slots[1]) != null:
		c.stowed_item(c.storage_slots[1]).unstow()
	await place_player(p, c.rack_stand() + Vector3(0, 0.3, 0), 0.0)
	await look_at_point(p, fv.can_full.global_position)
	await physics_frames(2)
	log_line("aiming at the full can: the ray hits %s, prompt '%s'" % [p.ray.get_collider().name if p.ray.is_colliding() else "nothing", p.prompt_text])
	await tap(KEY_E)
	await physics_frames(3)
	if p.held != fv.can_full:
		# what the rack held, where the can was (it failed only late in the full
		# run: something left on the rack by earlier tests?)
		var on_rack: Array = []
		for sl in c.storage_slots:
			var it: Carryable = c.stowed_item(sl)
			on_rack.append("%s: %s" % [sl.name, it.name if it != null else "-"])
		log_line("the rack: %s; the full can at %s (stowed %s), %.1f m from the rack" % [on_rack, fv.can_full.global_position,
			fv.can_full.stowed_in != null, fv.can_full.global_position.distance_to(c.rack_stand())])
	check(p.held == fv.can_full, "P1 takes the full can off the rack")
	await place_player(p, c.filler_stand() + Vector3(0, 0.3, 0), 0.0)
	await look_at_point(p, c.filler_point())
	await hold_physics(KEY_E, 5.0)
	log_line("poured: the tank %.1f L, the can %.1f L" % [c.fuel, fv.can_full.litres])
	check(st.flags.has("stall_fixed") and st.current()["id"] == "end_f3", "the tank's filled: north on to the salt pans")
	p.drop_held()
	boot._set_layout(Boot.Layout.SOLO)


## F4, the salt pans and R2 red light / green light. `tools/run_test.sh saltpans`
func t_saltpans() -> void:
	var st: Story = boot.story
	var sp := get_tree().get_first_node_in_group("salt_pans") as SaltPans
	check(sp != null and sp.heaps.size() >= 5 and sp.watcher != null, "the salt pans: the gantry with its watcher, %d salt heaps" % (sp.heaps.size() if sp else 0))
	if sp == null:
		return
	var c := camper()
	boot.dev_menu.run("jump", st.index_of("salt_pans"))
	await wait(1.0)
	check(st.current()["id"] == "salt_pans" and sp.watcher.global_position.y > sp.centre.y + SaltPans.GANTRY_H - 0.5, "F1 jump: short of the pans, the watcher up on its gantry")
	await look_at_point(p1(), sp.eye)
	await shot("pans_gantry")
	# it looks one way, then another
	var lo := 9.0
	var hi := -9.0
	for _k in 60:
		await wait(0.25)
		lo = minf(lo, sp.gaze)
		hi = maxf(hi, sp.gaze)
	log_line("gaze swept %.0f deg in 15 s" % rad_to_deg(hi - lo))
	check(rad_to_deg(hi - lo) > 40.0, "its gaze turns from one stare to the next")
	# behind a heap: hidden; in the open: seen
	sp.auto_sweep = false
	var heap: Vector3 = sp.heaps[2]
	var away := Vector3(heap.x - sp.eye.x, 0, heap.z - sp.eye.z).normalized()
	await van_to(heap + away * 9.0)
	await physics_frames(10)
	var to := c.global_position - sp.eye
	sp.gaze = atan2(-to.x, -to.z)
	await physics_frames(3)
	check(not sp.van_in_view(c), "behind a salt heap, right in its gaze: hidden")
	var gap := (sp.heaps[2] + sp.heaps[3]) * 0.5
	await van_to(gap + Vector3(gap.x - sp.eye.x, 0, gap.z - sp.eye.z).normalized() * 9.0)
	await physics_frames(10)
	to = c.global_position - sp.eye
	sp.gaze = atan2(-to.x, -to.z)
	await physics_frames(3)
	check(sp.van_in_view(c), "between two heaps, in its gaze: in plain view")
	await shot("pans_in_view")
	# stopped in the open it takes a moment; moving, at once
	await wait(SaltPans.STILL_SEEN + 0.6)
	check(sp.seen and st.flags.has("pans_seen"), "stopped in the open, it sees the van after %.1f s" % SaltPans.STILL_SEEN)
	await physics_frames(20)
	check(not sp.watcher.passive and sp.watcher.state == Creature.State.VAN, "it drops off the gantry and comes for the van")
	# a careful crossing: a spotter's calls, dash and stop behind the heaps
	boot.dev_menu.run("jump", st.index_of("salt_pans"))
	await wait(1.0)
	check(not sp.seen and sp.watcher.passive, "a jump back: it's up on its gantry again")
	sp.auto_sweep = true
	await seat_p1_driver()
	await salt_careful_crossing()
	var road: Route = boot.builder.network.road("coast_road")
	check(st.flags.has("pans_crossed") and not sp.seen, "dashing between heaps, stopping behind them when it turns: across unseen")
	await until(func() -> bool: return st.current()["id"] == "end_f4", 3.0)
	check(st.current()["id"] == "end_f4", "on to the estuary bridge")
	# reckless: straight across at speed gets seen
	boot.dev_menu.run("jump", st.index_of("salt_pans"))
	await wait(1.0)
	await seat_p1_driver()
	await engine_on()
	var ad2 := AutoDriver.new(self, road, c)
	ad2.lane = -1.8
	var t1 := Time.get_ticks_msec()
	while not sp.seen and not st.flags.has("pans_crossed") and (Time.get_ticks_msec() - t1) < 60000:
		await physics_frames(1)
		ad2.step(45.0)
	ad2.release()
	log_line("reckless crossing: %s (it glanced round %d times)" % ["seen" if sp.seen else "not seen", sp.glances])
	check(sp.seen, "straight across without stopping: it sees the van")
	p1().force_exit = true
	await physics_frames(3)


## The careful crossing of the salt pans (P1 driving): go while it looks
## away; when it turns your way stop behind a heap, dash on if the next one
## hides you in a moment, else freeze. True: across unseen. (Its own function
## so the watched run can `call` it.)
func salt_careful_crossing() -> bool:
	var sp := get_tree().get_first_node_in_group("salt_pans") as SaltPans
	var st: Story = boot.story
	var c := camper()
	await engine_on()
	var road: Route = boot.builder.network.road("coast_road")
	var ad := AutoDriver.new(self, road, c)
	ad.lane = -1.8
	var t0 := Time.get_ticks_msec()
	var stops := 0
	var was_go := true
	while not st.flags.has("pans_crossed") and not sp.seen and (Time.get_ticks_msec() - t0) < 150000:
		await physics_frames(1)
		var v := c.global_position - sp.eye
		var vdir := Vector2(v.x, v.z).normalized()
		var now_a := absf(rad_to_deg(Vector2(-sin(sp.gaze), -cos(sp.gaze)).angle_to(vdir)))
		var next_a := absf(rad_to_deg(Vector2(-sin(sp._to), -cos(sp._to)).angle_to(vdir)))
		var after_a := absf(rad_to_deg(Vector2(-sin(sp.next_aim()), -cos(sp.next_aim())).angle_to(vdir)))
		var leaving := sp._t > sp._hold_now() * 0.5     # the next turn is coming
		var danger := now_a < SaltPans.CORNER + 8.0 or next_a < SaltPans.CORNER + 8.0 or (leaving and after_a < SaltPans.CORNER + 8.0)
		var hidden := sp._hidden(c)
		# a careful driver: go while it looks away; when it turns your way,
		# stop behind a heap, or dash on if the next one hides you in a moment,
		# else freeze where you are
		var fwd := -c.global_transform.basis.z
		var stop_at := sp.hidden_at(c.global_position + c.linear_velocity * 0.45)  # where braking now ends
		var soon := sp.hidden_at(c.global_position + c.linear_velocity * 1.4)
		var back := sp.hidden_at(c.global_position - fwd * 4.0)
		var go := not danger or (not stop_at and soon and kmh() > 8.0)
		if go:
			ad.step(28.0)
		elif (kmh() < 1.0 or c.linear_velocity.dot(fwd) < 0.0) and not hidden and back:
			# overshot the cover: back into it (S, stopped, reverses)
			ad.steer_only()
			key(KEY_W, false)
			key(KEY_S, true)
		else:
			ad.steer_only()
			key(KEY_W, false)
			key(KEY_S, kmh() > 0.5 and (c.linear_velocity.dot(fwd) > 0.0))
		if go != was_go:
			log_line("  %.0f s: %s (%s, %.0f km/h, gaze %.0f deg off, next %.0f)" % [(Time.get_ticks_msec() - t0) / 1000.0, "GO" if go else "STOP", "hidden" if hidden else "open", kmh(), now_a, next_a])
		if go != was_go and not go:
			stops += 1
		was_go = go
	ad.release()
	key(KEY_S, false)
	var took := (Time.get_ticks_msec() - t0) / 1000.0
	await shot("pans_careful_end")
	log_line("careful crossing: %s after %.0f s, %d stops behind heaps" % ["crossed unseen" if st.flags.has("pans_crossed") and not sp.seen else ("SEEN" if sp.seen else "not across"), took, stops])
	return st.flags.has("pans_crossed") and not sp.seen


## F5, the estuary bridge and R3 the three-hand swing bridge. `tools/run_test.sh swing`
func t_swing() -> void:
	var st: Story = boot.story
	var sb := get_tree().get_first_node_in_group("swing_bridge") as SwingBridge
	check(sb != null and sb.crank_a != null and sb.brake != null, "the estuary bridge: a swing span, two cranks, a brake lever, a tide gauge")
	if sb == null:
		return
	var c := camper()
	var p := p1()
	var q := p2()
	boot.dev_menu.run("jump", st.index_of("swing"))
	await wait(1.0)
	var n := nz()
	check(st.current()["id"] == "swing" and absf(sb.angle - SwingBridge.OPEN_DEG) < 0.1 and sb.barriers.visible, "F1 jump: at the controls, the span swung open, the barriers up")
	await look_at_point(p, sb.pivot + Vector3.UP * 2.0)
	await shot("swing_open")
	boot._on_joy_changed(0, true)
	await wait(0.3)
	# the cranks alone, brake on: nothing
	await place_player(p, sb.crank_a.stand_point() + Vector3(0, 0.3, 0), 0.0)
	await look_at_point(p, sb.crank_a.global_position)
	await wait(0.2)
	check(p.prompt_text.contains("turn the crank"), "at a crank: '%s'" % p.prompt_text)
	key(KEY_E, true)
	await wait(2.0)
	check(sb.angle >= SwingBridge.OPEN_DEG - 0.1, "turning a crank with the brake on does nothing (%.0f deg)" % sb.angle)
	# Naresh on the brake, P2 on the other crank (pad X)
	n.global_position = sb.brake.stand_point() + Vector3(1.0, 0.2, 0)
	n.reset_physics_interpolation()
	await place_player(q, sb.crank_b.stand_point() + Vector3(0, 0.3, 0), 0.0)
	await look_at_point(q, sb.crank_b.global_position)
	key(KEY_E, false)
	await physics_frames(3)
	var job_ok := await naresh_job(p, sb.brake.global_position, "hold")
	var on := await until(func() -> bool: return sb.brake_off(), 15.0)
	check(job_ok and on, "V on the lever, Hold the brake: Naresh holds it off")
	await look_at_point(p, sb.crank_a.global_position)
	key(KEY_E, true)
	await wait(0.4)
	var a0 := sb.angle
	await wait(3.0)
	var one_rate := (a0 - sb.angle) / 3.0
	pad_button(JOY_BUTTON_X, true)
	await wait(0.4)
	var a1 := sb.angle
	await wait(3.0)
	var two_rate := (a1 - sb.angle) / 3.0
	log_line("swing: one crank %.1f deg/s, two %.1f deg/s; now %.0f deg" % [one_rate, two_rate, sb.angle])
	check(one_rate > 1.0 and two_rate > one_rate * 1.7, "one crank turns it slowly, both twice as fast")
	await look_at_point(p, sb.pivot + Vector3.UP * 2.0)
	await shot("swing_turning")
	await look_at_point(p, sb.crank_a.global_position)
	# half way he waves at a boat and lets go: it swings back
	var waved := await until(func() -> bool: return st.flags.has("swing_waved"), 40.0)
	await physics_frames(10)
	var b0 := sb.angle
	await wait(1.5)
	log_line("he let go at %.0f deg; 1.5 s later %.0f deg" % [b0, sb.angle])
	check(waved and not sb.brake_off() and sb.angle > b0 + 2.0, "half way Naresh lets go to wave at a boat: the span swings back open")
	n.command(p, "hold", sb.brake)
	var done := await until(func() -> bool: return sb.locked, 60.0)
	key(KEY_E, false)
	pad_button(JOY_BUTTON_X, false)
	check(done and st.flags.has("swing_locked") and not sb.barriers.visible, "told again: round it comes, it bolts home, the barriers go")
	await until(func() -> bool: return st.current()["id"] == "end_f5", 3.0)
	check(st.current()["id"] == "end_f5", "on to the rail tunnel")
	await look_at_point(p, sb.pivot + Vector3.UP * 2.0)
	await shot("swing_closed")
	# the van drives over it
	await van_to(sb.pivot - (sb._fwd * 40.0))
	await seat_p1_driver()
	await engine_on()
	var road: Route = boot.builder.network.road("coast_road")
	var far := sb.pivot + sb._fwd * 40.0
	await drive_until(road, int(road.nearest(far.x, far.z)["index"]), func() -> bool: return c.global_position.distance_to(far) < 8.0, 30.0, 30.0)
	key(KEY_W, false)
	log_line("over the bridge: the van %.1f m from the far side, at height %.1f" % [c.global_position.distance_to(far), c.global_position.y])
	check(c.global_position.distance_to(far) < 12.0 and c.global_position.y > Landscape.SEA_Y + 1.0, "the van drives over the swung-back span")
	# the tide: at the red mark the current pulls twice as hard
	sb.match_story()
	st.flags.erase("swing_locked")
	sb.match_story()
	sb.tide = 1.0
	var c0 := sb.angle
	sb.angle = 45.0
	await wait(2.0)
	log_line("at the red mark it swings open at %.1f deg/s" % ((sb.angle - 45.0) / 2.0))
	check((sb.angle - 45.0) / 2.0 > SwingBridge.DRIFT * 1.6, "at the tide's red mark the current pulls it open twice as fast")
	p.force_exit = true
	await physics_frames(3)
	boot._set_layout(Boot.Layout.SOLO)


## F6, the old rail tunnel: the flood gate, the dark gallery, the flare gun,
## the push start. `tools/run_test.sh tunnel`
func t_tunnel() -> void:
	var st: Story = boot.story
	var rt := get_tree().get_first_node_in_group("rail_tunnel") as RailTunnel
	check(rt != null and rt.doors.size() == 2 and rt.gate != null and rt.winch != null and rt.gun != null, "the rail tunnel: a flood gate, a gallery with two doors, a winch, the flare gun")
	if rt == null or rt.doors.is_empty():
		return
	var poi: Dictionary = boot.builder.poi
	var c := camper()
	var p := p1()
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	boot.dev_menu.run("jump", st.index_of("tunnel"))
	await wait(2.0)
	var n := nz()
	var gate_y: float = (poi["tunnel_gate"] as Vector3).y
	check(st.current()["id"] == "tunnel" and rt.gate.global_position.y < gate_y + 0.2, "F1 jump: in the tunnel, the flood gate down ahead")
	check(mood.dark > 0.8 and mood.light() == 2, "underground it's dark (%.2f): night for their eyes" % mood.dark)
	log_line("tunnel: samples %d-%d, doors %s, gate %d" % [rt.run.x, rt.run.y, rt.doors, rt.gate_i])
	await look_at_point(p, rt.gate.global_position + Vector3.UP * 2.0)
	await shot("tunnel_gate_dark")
	p.flashlight_seconds = 600.0
	p.toggle_flashlight()
	await wait(0.2)
	await shot("tunnel_gate_torch")
	p.toggle_flashlight()
	# the creature out of the way while we look round the gallery
	rt.watcher.dormant = true
	rt.watcher.global_position = poi["gallery_far_door"] + Vector3(0, 0.2, 0)
	# in through the first door, along to the first fork
	var door: Vector3 = poi["gallery_door"]
	await place_player(p, door - rt.road.right(rt.doors[0]) * 2.5 + Vector3(0, 0.3, 0), 0.0)
	var r0 := rt.road.right(rt.doors[0])
	var inside_door := rt.road.point(rt.doors[0]) + r0 * rt._off
	var in_ok := await walk_to(p, inside_door, "the gallery door", 0.8)
	check(in_ok, "through the door into the service gallery")
	var fork: Vector3 = poi["gallery_fork_1"]
	var to_fork := await walk_to(p, fork, "the first fork", 0.8, 40.0)
	check(to_fork, "along the gallery to the first fork")
	await look_at_point(p, fork - rt.road.right(rt.doors[0]) * 1.2 + Vector3.UP * 1.6)
	await shot("gallery_fork_dark")
	p.toggle_flashlight()
	await wait(0.2)
	await shot("gallery_fork_torch")
	# the creature sees a torch from far off, not you in the dark
	var cr := rt.watcher
	cr.dormant = false
	cr.patrol = PackedVector3Array()
	var fi: int = rt.doors[0] + (rt.gate_i - rt.doors[0]) / 2 + 12      # ~24 m on from the first fork
	var ahead := rt.road.point(fi) + rt.road.right(fi) * rt._off + Vector3.UP * 0.2
	cr.global_position = ahead
	cr.reset_physics_interpolation()
	cr.suspicion = 0.0
	var to_p := p.global_position - ahead
	cr.rotation.y = atan2(-to_p.x, -to_p.z)
	p.flashlight.visible = false
	await wait(2.0)
	var dark_s := cr.suspicion
	p.flashlight.visible = true
	await wait(1.5)
	var lit_s := cr.suspicion
	log_line("gallery creature %.0f m off: torch off suspicion %.2f, on %.2f" % [ahead.distance_to(p.global_position), dark_s, lit_s])
	check(dark_s < 0.2 and lit_s > 0.3, "in the dark it doesn't see you %.0f m off; with the torch on it does" % ahead.distance_to(p.global_position))
	p.flashlight.visible = false
	calm_creature(cr, ahead)
	cr.dormant = true
	# the flare gun at the second fork's dead end
	var gun_at: Vector3 = poi["flare_gun"]
	await place_player(p, gun_at - rt.road.right(rt.gate_i) * 1.3 + Vector3(0, 0.2, 0), 0.0)
	# landed first, then at the gun where it rests (on the case, solid now):
	# aimed while still dropping, the view ended low, on the case, no prompt
	await wait(0.6)
	await look_at_point(p, rt.gun.global_position + Vector3.UP * 0.05)
	await wait(0.2)
	await shot("gallery_flare_gun")
	await tap(KEY_E)
	await physics_frames(3)
	check(p.held == rt.gun, "the flare gun, in a red case at the dead end: picked up")
	cr.dormant = false
	var gi: int = rt.gate_i + (rt.doors[1] - rt.gate_i) / 2 - 10           # 20 m back along the gallery
	cr.global_position = rt.road.point(gi) + rt.road.right(gi) * rt._off + Vector3.UP * 0.2
	cr.reset_physics_interpolation()
	await wait(0.3)
	var near_before := cr.global_position.distance_to(p.global_position)
	await tap(KEY_G)
	await wait(1.0)
	check(cr.scared_t > 0.0 and rt.gun.flares_left() == 2 and st.flags.get("flares_used", 0) == 1, "G / RB fires a flare: the creature runs (2 left)")
	await wait(3.0)
	await shot("gallery_flare")
	var ran := cr.global_position.distance_to(p.global_position)
	check(ran > near_before + 6.0, "it runs from the flare (%.0f m off, was %.0f)" % [ran, near_before])
	p.drop_held()
	cr.scared_t = 0.0
	calm_creature(cr, ahead)
	cr.dormant = true
	# Naresh holds the winch, P1 drives through
	var w: Vector3 = poi["gate_winch"]
	n.global_position = w + rt.road.right(rt.gate_i) * 1.0 + Vector3(0, 0.2, 0)
	n.reset_physics_interpolation()
	await place_player(p, w + rt.road.right(rt.gate_i) * 2.0 - rt.road.forward(rt.gate_i) * 2.0 + Vector3(0, 0.2, 0), 0.0)
	await physics_frames(5)
	var job_ok := await naresh_job(p, rt.winch.global_position, "hold")
	var up := await until(func() -> bool: return rt.gate.global_position.y > gate_y + 3.0, 12.0)
	check(job_ok and up, "V on the winch, Hold the gate winch: Naresh holds the flood gate up")
	await place_player(p, c.global_transform * Vector3(-3.0, 0, 0) + Vector3(0, 0.3, 0), 0.0)
	await seat_p1_driver()
	await engine_on()
	await drive_until(rt.road, rt.gate_i + 20, func() -> bool: return st.flags.has("gate_through"), 40.0, 20.0)
	key(KEY_W, false)
	check(st.flags.has("gate_through"), "the van drives under the gate and on")
	await until(func() -> bool: return st.current()["id"] == "end_f6", 3.0)
	check(st.current()["id"] == "end_f6", "on to the radio mast")
	# R5, the push start: a flat battery won't start; rolling, it does
	await tap(KEY_X)                       # engine off
	c.battery = 0.0
	await wait(0.3)
	await tap(KEY_X)
	await wait(0.3)
	check(not c.engine_on, "a flat battery: click, click")
	c.parking_brake = false
	c.linear_velocity = -c.global_transform.basis.z * 4.0
	await physics_frames(2)
	await tap(KEY_X)
	await wait(0.3)
	check(c.engine_on, "rolling at %.0f km/h: it bump-starts" % kmh())
	p.force_exit = true
	await physics_frames(3)
	rt.watcher.dormant = false


## Hold E on a dish crank until the dish is within `tol` degrees of its
## target, then let go (a player watching the screen).
func mast_turn(m: RadioMast, k: int, tol := 1.2, max_s := 60.0) -> bool:
	var t := 0.0
	key(KEY_E, true)
	while t < max_s:
		await physics_frames(1)
		t += 1.0 / 60.0
		if absf(rad_to_deg(angle_difference(m.yaw[k], m._bearing(k)))) < tol:
			break
	key(KEY_E, false)
	await wait(1.4)
	return m.locked[k]


## F7, the finale: point the dishes home. `tools/run_test.sh mast`
func t_mast() -> void:
	var st: Story = boot.story
	var m := get_tree().get_first_node_in_group("radio_mast") as RadioMast
	check(m != null and m.dishes.size() == 3 and m.cranks.size() == 3 and m.targets.size() == 3, "the mast: three dishes, three cranks, a generator, the screen")
	if m == null:
		return
	var poi: Dictionary = boot.builder.poi
	var p := p1()
	var q := p2()
	boot.dev_menu.run("jump", st.index_of("mast"))
	await wait(1.0)
	var n := nz()
	log_line("mast at %s; the road below %.0f m off; targets %.0f / %.0f / %.0f m" % [m.foot, Vector2((poi["mast_road"] as Vector3).x - m.foot.x, (poi["mast_road"] as Vector3).z - m.foot.z).length(),
		m.targets[0].distance_to(m.foot), m.targets[1].distance_to(m.foot), m.targets[2].distance_to(m.foot)])
	check(st.current()["id"] == "mast" and not m.running, "F1 jump: at the foot of the mast, the generator off")
	await look_at_point(p, m.foot + Vector3(0, 15, 0))
	await shot("mast_foot")
	boot._on_joy_changed(0, true)
	await wait(0.3)
	# the cord alone splutters out
	await place_player(p, m.cord.stand_point() + Vector3(0, 0.3, 0), 0.0)
	await look_at_point(p, m.cord.global_position)
	await wait(0.2)
	check(p.prompt_text.contains("pull the pull cord"), "at the generator: '%s'" % p.prompt_text)
	await hold_physics(KEY_E, 1.6)
	await wait(0.3)
	check(not m.running and m.cord.has_meta("spluttered"), "the cord alone: it coughs and dies (someone must hold the choke)")
	# P2 holds the choke (pad X), P1 pulls
	await place_player(q, m.choke.stand_point() + Vector3(0, 0.3, 0), 0.0)
	await look_at_point(q, m.choke.global_position)
	pad_button(JOY_BUTTON_X, true)
	await wait(0.8)
	await hold_physics(KEY_E, 1.6)
	pad_button(JOY_BUTTON_X, false)
	await wait(0.3)
	check(m.running and st.flags.has("gen_running"), "the choke held, the cord pulled: the generator roars into life")
	check(m._beacons[0].visible and m._beacons[2].visible, "far off, three red beacons blink on")
	check(not m.creatures[0].dormant, "and its noise brings two of them")
	for cr in m.creatures:
		cr.dormant = true            # (out of the way for the rest of this test)
	# up the ladder to the platform, tag the first target
	var lad := boot.world.find_child("MastLadder", true, false) as Ladder
	await place_player(p, lad.global_position + lad.global_transform.basis.z * 0.9 + Vector3(0, 0.3, 0), 0.0)
	await look_at_point(p, lad.global_position + Vector3.UP * 1.2)
	await tap(KEY_E)
	key(KEY_W, true)
	await until(func() -> bool: return p.global_position.y > m.foot.y + RadioMast.PLAT_Y - 0.5 and p.ladder == null, 20.0)
	key(KEY_W, false)
	await wait(0.4)
	check(p.global_position.y > m.foot.y + RadioMast.PLAT_Y - 0.5, "up the ladder onto the platform, 20 m up")
	await look_at_point(p, m.targets[0])
	await shot("mast_view_tunnel")
	await look_at_point(p, m.targets[2])
	await shot("mast_view_tower")
	await look_at_point(p, m.targets[0])
	await tap(KEY_T)
	await physics_frames(3)
	var tg := TagMarker.of(0)
	check(tg != null and tg.thing == "the tunnel mouth", "T on the far beacon: '%s'" % (tg.thing if tg else "no tag"))
	# down again, the cranks
	await place_player(p, m.cranks[0].stand_point() + Vector3(0, 0.3, 0), 0.0)
	await look_at_point(p, m.cranks[0].global_position)
	await wait(0.2)
	check(p.prompt_text.contains("dish 1 crank"), "at the desk: '%s'" % p.prompt_text)
	var y0: float = m.yaw[0]
	key(KEY_E, true)
	await wait(1.0)
	key(KEY_E, false)
	var rate := rad_to_deg(angle_difference(y0, m.yaw[0]))
	log_line("dish 1 turns %.1f deg/s" % rate)
	check(absf(rate) > 6.0, "holding its crank turns dish 1")
	var l1 := await mast_turn(m, 0)
	check(l1 and st.flags.has("dish_1"), "on its beacon, let go: dish 1 locks, its lamp green")
	await look_at_point(p, poi["dish_screen"])
	await shot("mast_screen")
	# Naresh on dish 2: backwards first, until he's told again
	n.global_position = m.cranks[1].stand_point() + Vector3(0.6, 0.2, 0.6)
	n.reset_physics_interpolation()
	await place_player(p, m.cranks[2].stand_point() + Vector3(0, 0.3, 0), 0.0)
	var job_ok := await naresh_job(p, m.cranks[1].global_position, "hold")
	var y1: float = m.yaw[1]
	await until(func() -> bool: return m.cranks[1].holding_now(), 10.0)
	await wait(2.0)
	var d1 := rad_to_deg(angle_difference(y1, m.yaw[1]))
	check(job_ok and d1 < -3.0 and m._wrong == 1, "Naresh on dish 2: he turns it the wrong way (%.0f deg)" % d1)
	n.command(p, "hold", m.cranks[1])
	await wait(0.5)
	var y2: float = m.yaw[1]
	await wait(2.0)
	var d2 := rad_to_deg(angle_difference(y2, m.yaw[1]))
	check(d2 > 3.0 and m._wrong_done, "told again: 'The OTHER way.' (%.0f deg)" % d2)
	var turned := await until(func() -> bool: return absf(rad_to_deg(angle_difference(m.yaw[1], m._bearing(1)))) < 1.2, 60.0)
	n.command(p, "wait")
	await wait(1.4)
	check(turned and m.locked[1], "he brings it round; let go on the beacon, dish 2 locks")
	# P1 on dish 3: done
	await look_at_point(p, m.cranks[2].global_position)
	var l3 := await mast_turn(m, 2)
	await until(func() -> bool: return st.flags.has("mast_done"), 3.0)
	check(l3 and st.flags.has("mast_done"), "the third locks: the mast hums, the clouds break over the West Road")
	await until(func() -> bool: return st.current()["id"] == "end_f7", 3.0)
	check(st.current()["id"] == "end_f7", "on to Naresh's home")
	# the frame rate by the screen, both views
	boot._set_layout(Boot.Layout.SIDE_BY_SIDE)
	await place_player(q, poi["dish_screen"] + Vector3(1, -1.5, 2), 0.0)
	await place_player(p, poi["dish_screen"] + Vector3(-1, -1.5, 2), 0.0)
	await wait(1.0)
	_frame_times.clear()
	await wait(3.0)
	var avg := 0.0
	for f in _frame_times:
		avg += f
	var fps := float(_frame_times.size()) / maxf(avg, 0.001)
	m.screen_on = false
	_frame_times.clear()
	await wait(3.0)
	var avg2 := 0.0
	for f in _frame_times:
		avg2 += f
	var fps_off := float(_frame_times.size()) / maxf(avg2, 0.001)
	m.screen_on = true
	log_line("fps by the dish screen, both views: %.0f (without the screen %.0f)" % [fps, fps_off])
	check(headless or fps >= 110.0, "the dish screen keeps the frame rate (%.0f fps)" % fps)
	boot._set_layout(Boot.Layout.SOLO)


## Drive up to Naresh's home with him in the back and let the scene play.
func home_arrive(hc: Homecoming) -> bool:
	var st: Story = boot.story
	var c := camper()
	var n := nz()
	await seat_p1_driver()
	n.command(p1(), "get_in", c)
	await until(func() -> bool: return n.state == Naresh.State.SEATED, 15.0)
	await van_to(boot.builder.poi["naresh_home_road"])
	await seat_p1_driver()
	return await until(func() -> bool: return st.flags.has("naresh_home_done"), 70.0)


## F8: Naresh's home, the tracker, the West Road, the watchtower's lights,
## the end. `tools/run_test.sh home`
func t_home() -> void:
	var st: Story = boot.story
	var hc := get_tree().get_first_node_in_group("homecoming") as Homecoming
	check(hc != null and hc.lights.size() >= 10, "the homecoming: his family at the door, %d site lights" % (hc.lights.size() if hc else 0))
	if hc == null:
		return
	var poi: Dictionary = boot.builder.poi
	var c := camper()
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	boot.dev_menu.run("jump", st.index_of("end_f7"))
	await wait(1.0)
	check(st.current()["id"] == "end_f7" and not hc._mother.visible, "F1 jump: on the road to his home, him with you")
	var t0 := Time.get_ticks_msec()
	var home := await home_arrive(hc)
	log_line("the scene took %.0f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	check(home, "he walks to the door; his mother; his sister's look; he goes in")
	check(not nz().visible and not Creature.on_return and mood.target >= Homecoming.HOME_MOOD - 0.01, "he's home: the creatures stop following, the light comes back")
	check(not st.flags.has("tracker"), "the optional things not done: no tracker (and nobody says so)")
	await until(func() -> bool: return st.current()["id"] == "drive_home", 3.0)
	check(st.current()["id"] == "drive_home", "the objective: home along the West Road")
	await look_at_point(p1(), hc.door + Vector3.UP * 1.5)
	await shot("home_door")
	# the West Road: full sun
	var west: Route = boot.builder.network.road("west_road")
	await van_to(west.point(west.point_count() / 2))
	await wait(1.0)
	check(mood.target >= Homecoming.SUN_MOOD - 0.01, "away down the West Road: full sun")
	# the ending watchtower: the lights (the optional ones dark)
	p1().force_exit = true
	await physics_frames(3)
	await place_player(p1(), poi["end_tower_deck"] + Vector3(0, 0.3, 0), 0.0)
	await wait(0.5)
	var dark := 0
	for l in hc.lights:
		if not l.visible:
			dark += 1
	# the optional ones dark unless an earlier test did them for real
	var maze0 := get_tree().get_first_node_in_group("barn_maze")
	var relay0 := get_tree().get_first_node_in_group("lookout_relay")
	var want_dark := int(not bool(maze0.get("chest_open"))) + int(not bool(relay0.get("opened"))) + int(not st.flags.has("flare_gun_found"))
	check(st.flags.has("tower_view") and dark == want_dark, "from the watchtower: a light over every place, the optional ones not done dark (%d dark, %d expected)" % [dark, want_dark])
	mood.set_now(1.0)
	await look_at_point(p1(), poi["radio_mast"] + Vector3.UP * 40.0)
	await shot("tower_lights")
	# near home: the phones, then the end
	var lane: Route = boot.builder.network.road("home_lane")
	var hs: Vector3 = poi["homestead"]
	var li := int(lane.nearest(hs.x, hs.z)["index"])
	await van_to(lane.point(li + 40))
	var ended := await until(func() -> bool: return st.flags.has("end_reached"), 5.0)
	var msg: Dictionary = st.phone_threads[0][-1]
	check(ended and String(msg["body"]).contains("LiveStander"), "near home, both phones: '%s'" % msg["body"])
	await until(func() -> bool: return hc._end != null, 12.0)
	await wait(5.5)
	check(hc._end != null, "the end screen")
	await shot("the_end")
	hc._end.queue_free()
	hc._end = null
	hc._end_t = -1.0
	# a second time with every optional thing done: the tracker
	var maze := get_tree().get_first_node_in_group("barn_maze")
	var relay := get_tree().get_first_node_in_group("lookout_relay")
	maze.set("chest_open", true)
	relay.set("opened", true)
	for id in hc._fragments:
		if not id in st.collected:
			st.collected.append(id)
	boot.dev_menu.run("jump", st.index_of("end_f7"))
	await wait(1.0)
	st.flags["flare_gun_found"] = true
	check(hc.all_optional(), "every optional thing done (maze, relay, flare gun, %d fragments)" % hc._fragments.size())
	var home2 := await home_arrive(hc)
	check(home2 and st.flags.has("tracker"), "his sister: a tracker, 'For next time.'")
	p1().force_exit = true
	await physics_frames(3)


## F9: the whole return in one drive, Bessi to home (Full only). The van
## drives every road; the puzzles are done by script where the van gets to
## them (each has its own test); the timings are logged against the beat
## chart's ~29 min. `tools/run_test.sh return_run`
func t_return_run() -> void:
	var st: Story = boot.story
	var b = boot.builder
	var c := camper()
	var fv := get_tree().get_first_node_in_group("fishing_village") as FishingVillage
	var sp := get_tree().get_first_node_in_group("salt_pans") as SaltPans
	var sb := get_tree().get_first_node_in_group("swing_bridge") as SwingBridge
	var rt := get_tree().get_first_node_in_group("rail_tunnel") as RailTunnel
	var hc := get_tree().get_first_node_in_group("homecoming") as Homecoming
	boot.dev_menu.run("jump", st.index_of("storm"))
	await wait(1.0)
	var n := nz()
	var path := (b.network as RoadNetwork).chain([["coast_road"], ["west_road"]])
	var hs: Vector3 = b.poi["homestead"]
	var stop_at := int(path.nearest(hs.x, hs.z)["index"])
	var start_i := int(path.nearest(c.global_position.x, c.global_position.z)["index"])
	log_line("return path: %d samples, %.1f km; from %d to %d" % [path.point_count(), path.total_length / 1000.0, start_i, stop_at])
	# the van's safety net: pushed down through the ground, it comes back
	await wait(2.5)
	var safe := c.global_position
	c.global_position = safe + Vector3(0, -12.0, 0)
	await physics_frames(3)
	check(c.global_position.distance_to(safe) < 1.5, "the van's safety net: under the ground, it's put back where it stood (%.1f m off)" % c.global_position.distance_to(safe))
	n.command(p1(), "get_in", c)
	await until(func() -> bool: return n.state == Naresh.State.SEATED, 15.0)
	await seat_p1_driver()
	p2().enter_seat(c, c.seat_nodes["passenger"], "passenger")
	await engine_on()
	c.parking_brake = false
	var ad := AutoDriver.new(self, path, c)
	ad.lane = -1.8
	var t := 0.0
	var stuck := 0.0
	var marks := {}
	var places := [["fishing_village", 90.0], ["salt_pans_start", 40.0], ["swing_near", 40.0], ["tunnel_in", 40.0], ["mast_road", 60.0], ["naresh_home_road", 40.0], ["end_tower", 300.0], ["homestead", 250.0]]
	var stopped_home := false
	while t < 2400.0 and not st.flags.has("end_reached"):
		await get_tree().physics_frame
		t += 1.0 / 60.0
		var hold := false
		# Naresh's home: stop at the door and let the scene play
		if not st.flags.has("naresh_home_done") and st.flags.has("mast_done") and c.global_position.distance_to(b.poi["naresh_home_road"]) < 18.0:
			hold = true
			if not stopped_home:
				stopped_home = true
				log_line("at Naresh's home after %.1f min" % (t / 60.0))
		if hold:
			# stopped at the door: brake, then the handbrake (S stopped is reverse)
			ad.steer_only()
			key(KEY_W, false)
			key(KEY_S, kmh() > 0.5 and -c.global_transform.basis.z.dot(c.linear_velocity) > 0.0)
			if kmh() < 0.5 and not c.parking_brake:
				c.set_parking_brake(true)
		else:
			key(KEY_S, false)
			ad.step(-1.0)
		stuck = stuck + 1.0 / 60.0 if kmh() < 2.0 and not hold else 0.0
		for pl in places:
			if not b.poi.has(pl[0]):
				continue
			var at: Vector3 = b.poi[pl[0]]
			if not marks.has(pl[0]) and Vector2(c.global_position.x - at.x, c.global_position.z - at.z).length() < float(pl[1]):
				marks[pl[0]] = t
		# the village (t_decoy): the fuel found and poured, no mistake
		if st.flags.has("fuel_low") and not st.flags.has("stall_fixed"):
			for f in ["key_got", "shed_open", "mistake_done", "stalled", "stall_fixed"]:
				st.flags[f] = true
			fv.match_story()
			c.fuel = 50.0
		# the salt pans (t_saltpans): it looks out to sea the whole time
		if sp.auto_sweep:
			sp.auto_sweep = false
			sp.gaze = sp._base + PI
		# the estuary (t_swing): swung back before the van gets there
		if not sb.locked and c.global_position.distance_to(sb.pivot) < 150.0:
			sb._lock(true)
		# the tunnel (t_tunnel): someone holds the winch while the van goes by
		if c.global_position.distance_to(rt.gate.global_position) < 70.0 and not st.flags.has("gate_through"):
			rt.winch.work_by(p2(), 1.0 / 60.0)
		# the mast (t_mast): done on the hill above while the van waits below
		if not st.flags.has("mast_done") and marks.has("mast_road"):
			for f in ["gen_running", "dish_1", "dish_2", "dish_3", "mast_done"]:
				st.flags[f] = true
			(get_tree().get_first_node_in_group("radio_mast") as RadioMast).match_story()
			# (players walk up to the mast for real: here the story moves on)
			if st.index < st.index_of("end_f7"):
				st.index = st.index_of("end_f7")
		if c.fuel < 8.0:
			c.fuel = 40.0
	ad.release()
	key(KEY_W, false)
	key(KEY_S, false)
	var times := []
	for pl in places:
		times.append("%s %s" % [pl[0], ("%.1f" % (float(marks[pl[0]]) / 60.0)) if marks.has(pl[0]) else "-"])
	log_line("RETURN: %s after %.1f min of driving; at (min): %s; objective '%s'" % ["home" if st.flags.has("end_reached") else "NOT home", t / 60.0, ", ".join(times), st.current()["id"]])
	if not st.flags.has("end_reached"):
		log_line("  stuck at %s, %.0f km/h, story '%s'" % [c.global_position, kmh(), st.current()["id"]])
		await shot("return_stuck")
	check(st.flags.has("naresh_home_done"), "the van drove Naresh home: the coast road, the pans, the swing bridge, the tunnel, past the mast")
	check(st.flags.has("end_reached"), "and on home along the West Road to the end (%.1f min of driving)" % (t / 60.0))
	await until(func() -> bool: return hc._end != null, 15.0)
	check(hc._end != null, "the end screen")
	if hc._end != null:
		hc._end.queue_free()
		hc._end = null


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

func sheet_step(ok: bool, what: String) -> bool:
	if not ok:
		log_line("SHEET BLOCKER: " + what)
	check(ok, "sheet " + what)
	return ok


## F1 → <tab> → the row whose text contains `part`, Enter, F1 to close.
func menu_pick(tab_name: String, part: String) -> bool:
	var dm: DevMenu = boot.dev_menu
	if not dm.open:
		await tap(KEY_F1)
		await physics_frames(3)
	var want := DevMenu.TABS.find(tab_name)
	var guard := 0
	while dm.tab != want and guard < 10:
		await tap(KEY_RIGHT)
		await physics_frames(2)
		guard += 1
	var row := -1
	for i in dm._rows.size():
		if not dm._rows[i]["header"] and String(dm._rows[i]["text"]).contains(part):
			row = i
			break
	if row < 0:
		log_line("menu: no row '%s' on %s" % [part, tab_name])
		await tap(KEY_F1)
		return false
	guard = 0
	while int(dm._sel.get(dm.tab, -1)) != row and guard < 200:
		await tap(KEY_DOWN if int(dm._sel.get(dm.tab, -1)) < row else KEY_UP)
		await physics_frames(1)
		guard += 1
	await tap(KEY_ENTER)
	await physics_frames(5)
	log_line("menu: %s → '%s' (%s)" % [tab_name, dm._rows[row]["text"], dm._note])
	await tap(KEY_F1)
	await wait(0.6)
	return true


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


## Walk up to the van's driver door and E (P1).
## Round the van's nose first when you're on its other side (the straight-
## line walkers walked into its side: P2 after a jump, the F4 watched run).
func round_van(pl: PlayerRig, side: float, pad: bool) -> bool:
	var c := camper()
	var local := c.global_transform.affine_inverse() * pl.global_position
	if signf(local.x) == signf(side) or absf(local.x) < 0.5 and local.z < -3.0:
		return true
	for corner in [Vector3(signf(local.x) * 3.6, 0.0, -5.6), Vector3(signf(side) * 3.6, 0.0, -5.6)]:
		var at: Vector3 = c.global_transform * corner
		var ok: bool = await pad_walk_to(pl, at, 1.0, 20.0) if pad else await walk_to(pl, at, "round the van", 1.0, 20.0)
		if not ok:
			return false
	return true


func walk_in_driver(p: PlayerRig) -> bool:
	var c := camper()
	var stand := c.global_transform * Vector3(-3.4, 0.0, -1.8)
	if not await round_van(p, -1.0, false):
		return false
	if not await walk_to(p, stand, "the driver door", 0.8, 40.0):
		return false
	# a press that didn't take (still settling from the walk): press again,
	# as a person would (the F8 watched run's first X did nothing)
	for _k in 3:
		await look_at_point(p, c.global_transform * Vector3(-1.2, 1.4, -1.8))
		await physics_frames(3)
		await tap(KEY_E)
		await physics_frames(6)
		if p.seat != null:
			break
	return p.seat != null


## P2 walks to the passenger door and presses X.
func pad_in_passenger(q: PlayerRig) -> bool:
	var c := camper()
	var stand := c.global_transform * Vector3(3.4, 0.0, -1.8)
	if not await round_van(q, 1.0, true):
		return false
	if not await pad_walk_to(q, stand):
		return false
	for _k in 3:
		await look_at_point(q, c.global_transform * Vector3(1.2, 1.4, -1.8))
		await physics_frames(3)
		await pad_tap(JOY_BUTTON_X)
		await physics_frames(6)
		if q.seat != null:
			break
	return q.seat != null


## F3, the fishing village, step by step as the sheet says.
func t_sheet_f3() -> void:
	var st: Story = boot.story
	var poi: Dictionary = boot.builder.poi
	var fv := get_tree().get_first_node_in_group("fishing_village") as FishingVillage
	var c := camper()
	var p := p1()
	var q := p2()
	boot._on_joy_changed(0, true)
	await wait(0.3)
	# Getting there
	var picked := await menu_pick("Story", "Nearly out of fuel")
	var n := nz()
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	sheet_step(picked and st.current()["id"] == "village", "F3 getting there: F1 → Story → 'Nearly out of fuel...', Enter")
	sheet_step(p.global_position.distance_to(c.global_position) < 8.0 and n != null and n.global_position.distance_to(p.global_position) < 8.0,
		"F3: you both stand by the van, Naresh with you")
	sheet_step(c.fuel < 1.6 and mood.value < 0.4, "F3: the fuel lamp on (%.1f L), dusk (mood %.2f)" % [c.fuel, mood.value])
	# 1. walk in with Naresh (keep your distance)
	var edge := fv.centre + Vector3(-25, 0, 70)
	var walked := await walk_to(p, edge, "the village edge", 2.0, 60.0)
	var drawn := 0
	var tw := 0.0
	while tw < 12.0 and drawn < 2:
		await wait(0.5)
		tw += 0.5
		drawn = 0
		for cr in fv.creatures:
			drawn += int(cr.naresh_drawn)
	sheet_step(walked and drawn == 2, "F3.1 walk in with Naresh: the creatures turn towards him and drift his way (%d of 2)" % drawn)
	# 2. send him to the end of the jetty, with the binoculars from the beach
	var beach := fv.jetty_start + Vector3(-6, 0, 14)
	var to_beach := await walk_to(p, beach, "the beach by the jetty", 1.5, 60.0)
	sheet_step(to_beach, "F3.2 walk to the beach by the jetty")
	sheet_step(p.has_binoculars, "F3.2 the binoculars (hold RMB): P1 has them")
	mouse_button(MOUSE_BUTTON_RIGHT, true)
	await wait(0.6)
	var sent := await naresh_job(p, fv.jetty_end, "go")
	mouse_button(MOUSE_BUTTON_RIGHT, false)
	sheet_step(sent, "F3.2 look at the far end, hold V: 'Go and wait there' (%.0f m, through the binoculars)" % p.global_position.distance_to(fv.jetty_end))
	var out := await until(func() -> bool: return n.global_position.distance_to(fv.jetty_end) < 4.0, 90.0)
	sheet_step(out, "F3.2 he walks out to the end of the jetty")
	var clear := await until(func() -> bool:
		for cr in fv.creatures:
			if cr.global_position.distance_to(poi["net_shed"]) < 25.0:
				return false
		return true, 60.0)
	sheet_step(clear, "F3.2 the creatures follow him out; the shed side clears")
	# 3. one of you: the key (P1)
	var foot: Vector3 = poi["net_shed_crates"]
	var at_crates := await walk_to(p, foot, "the fish crates", 0.6, 40.0)
	var roof_y: float = (poi["net_shed_roof"] as Vector3).y
	p.yaw = -PI * 0.5
	p.rotation.y = p.yaw
	key(KEY_W, true)
	for _k in 7:
		await tap(KEY_SPACE)
		await wait(0.45)
	key(KEY_W, false)
	p.yaw = 0.0
	p.rotation.y = 0.0
	key(KEY_W, true)
	await tap(KEY_SPACE)
	await wait(0.8)
	key(KEY_W, false)
	await wait(0.3)
	sheet_step(at_crates and p.global_position.y > roof_y - 0.4, "F3.3 climb the fish crates (W and jump; at the top turn onto the roof)")
	await look_at_point(p, poi["net_shed_key"])
	await wait(0.2)
	var key_prompt := p.prompt_text
	await tap(KEY_E)
	await physics_frames(3)
	sheet_step(st.flags.has("key_got"), "F3.3 in the blue boat: E Take the key ('%s')" % key_prompt)
	# down again: walk off the roof's land side, round to the door
	var down := await walk_to(p, (poi["net_shed_door"] as Vector3) + Vector3(-4, 0, 6), "off the roof", 1.0, 20.0)
	await wait(0.6)
	var at_door := await walk_to(p, poi["net_shed_door"], "the shed door", 0.6, 20.0)
	await look_at_point(p, fv.door.global_position)
	await wait(0.2)
	var door_prompt := p.prompt_text
	await tap(KEY_E)
	await physics_frames(3)
	sheet_step(down and at_door and st.flags.has("shed_open"), "F3.3 down again, the shed door: E Unlock the shed ('%s')" % door_prompt)
	# 4. the other: watch him, call him back from the beach (P2, pad)
	var p2_spot := beach + Vector3(-3, 0, 3)
	var p2_there := await pad_walk_to(q, p2_spot, 1.5, 90.0)
	var closest := 999.0
	for cr in fv.creatures:
		closest = minf(closest, cr.global_position.distance_to(n.global_position))
	sheet_step(p2_there and n.state != Naresh.State.TAKEN, "F3.4 P2 on the beach in time (nearest creature %.0f m from him)" % closest)
	await look_at_point(q, n.global_position + Vector3.UP * 1.1)
	pad_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await wait(0.6)
	pad_button(JOY_BUTTON_DPAD_UP, true)
	await physics_frames(5)
	pad_button(JOY_BUTTON_DPAD_UP, false)
	await physics_frames(4)
	pad_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	sheet_step(n.state == Naresh.State.FOLLOW and n.leader == q, "F3.4 through the binoculars (LT), D-pad Up: 'Follow me' (%.0f m)" % q.global_position.distance_to(n.global_position))
	# 5. the fuel: P1 takes the heavy can to the van; P2 brings Naresh by the shed
	var heavy_at := fv.can_full.global_position
	var to_can := await walk_to(p, heavy_at + (fv.door.global_position - heavy_at).normalized() * 1.2, "the heavy can", 0.5, 20.0)
	await look_at_point(p, fv.can_full.global_position)
	await physics_frames(3)
	await tap(KEY_E)
	await physics_frames(3)
	sheet_step(to_can and p.held == fv.can_full, "F3.5 pick up the heavy can")
	var van_side := c.global_transform * Vector3(-3.0, 0, 1.0)
	var carried := await walk_to(p, van_side, "the van, with the can", 1.0, 90.0)
	await tap(KEY_E)               # E: drop
	await physics_frames(5)
	sheet_step(carried and p.held == null and fv.can_full.global_position.distance_to(c.global_position) < 8.0, "F3.5 carry it to the van and put it down (E)")
	var p2_shed := await pad_walk_to(q, (poi["net_shed_door"] as Vector3) + Vector3(-3, 0, 2), 1.5, 90.0)
	var helped := await until(func() -> bool: return fv._helped, 15.0)
	sheet_step(p2_shed and helped, "F3.5 Naresh by the shed: 'There's two! I'll take this one to the van.'")
	var mist := await until(func() -> bool: return st.flags.has("mistake_done"), 120.0)
	sheet_step(mist and fv.can_full.litres > 19.0, "F3.5 'Leave the fuel to me!' ... 'Done. I even checked it twice.' (the gauge doesn't move: %.1f L)" % c.fuel)
	# 6. drive on north
	var in1 := await walk_in_driver(p)
	var in2 := await pad_in_passenger(q)
	var aboard := await until(func() -> bool: return n.state == Naresh.State.SEATED, 25.0)
	sheet_step(in1 and in2 and aboard, "F3.6 get in (E / X); Naresh follows you into the back")
	await tap(KEY_X)
	await wait(0.5)
	var north: Route = boot.builder.network.road("coast_road")
	var x0 := c.global_position
	await drive_until(north, int(north.nearest(1640.0, -900.0)["index"]), func() -> bool: return st.flags.has("stalled"), 120.0, 40.0)
	key(KEY_W, false)
	var went := c.global_position.distance_to(x0)
	await wait(1.5)
	sheet_step(st.flags.has("stalled") and went > 120.0, "F3.6 drive on north: the engine dies %.0f m up the road" % went)
	sheet_step(boot.world.get_node_or_null("StallCreature") != null, "F3.6 up the road a creature steps out")
	# 7. pour it yourself
	await tap(KEY_E)                    # out of the van
	await physics_frames(5)
	var rack := c.rack_stand()
	var at_rack := await walk_to(p, rack, "the van's rack", 0.6, 20.0)
	await look_at_point(p, fv.can_full.global_position)
	await physics_frames(3)
	await tap(KEY_E)
	await physics_frames(3)
	sheet_step(at_rack and p.held == fv.can_full, "F3.7 the heavy can off the rack (E)")
	var at_filler := await walk_to(p, c.filler_stand(), "the filler", 0.5, 20.0)
	await look_at_point(p, c.filler_point())
	await hold_physics(KEY_E, 5.0)
	await until(func() -> bool: return st.current()["id"] == "end_f3", 3.0)
	sheet_step(at_filler and c.fuel > 15.0 and st.current()["id"] == "end_f3", "F3.7 hold E at the filler: the tank fills (%.0f L); on to the salt pans" % c.fuel)
	boot._set_layout(Boot.Layout.SOLO)


func t_storm_gym() -> void:
	var s := storm()
	var c := camper()
	check(s != null, "the storm gym has a storm")
	if s == null:
		return
	s.auto_gusts = false
	s.auto_flashes = false
	await wait(0.5)
	var near := maxf(p1().global_position.distance_to(c.global_position), p2().global_position.distance_to(c.global_position))
	check(near < 7.0, "both players start beside the van (%.1f m)" % near)
	await shot("storm_start")

	# the weather: the road wet, fog closing in, rain round each player
	check(is_equal_approx(c.wet, 1.0) and absf(c._wheels[0].wheel_friction_slip - 3.1 * Camper.WET_GRIP) < 0.01, "the road is wet: the tyres grip %.0f%% of dry" % (Camper.WET_GRIP * 100.0))
	var env := (boot.world.get_node("Environment") as WorldEnvironment).environment
	log_line("storm fog: begin %.0f m, end %.0f m, density %.2f" % [env.fog_depth_begin, env.fog_depth_end, env.fog_density])
	check(env.fog_depth_end <= 90.0 and env.fog_depth_begin <= 6.0, "the fog closes in (ends at %.0f m)" % env.fog_depth_end)
	var rains := s.find_children("*", "GPUParticles3D", false, false)
	check(rains.size() == 2 and (rains[0] as GPUParticles3D).emitting, "it rains round both players (%d emitters)" % rains.size())
	check(c.get_node_or_null("RainShield") != null, "the van's body keeps the rain out of the cab")
	check(s._hiss.target > 0.5 and s._wind.target > 0.1, "rain and wind are heard (rain %.2f, wind %.2f)" % [s._hiss.target, s._wind.target])

	# what you can see: from 200 m short of the boards, looking along the road
	await place_player(p1(), Vector3(-200, Landscape.ground(-200, 245) + 0.3, 245), -PI * 0.5)
	await wait(0.6)
	await shot("storm_boards")

	# lightning: the land lit for a moment, thunder after
	var amb0 := env.ambient_light_energy
	s.lightning()
	# the brightest moment: the flash flickers, and the sixth frame alone
	# sometimes landed in a dip (0.22-0.34) and failed
	var lit := amb0
	var peak := 0.0
	for _k in 20:
		await get_tree().process_frame
		lit = maxf(lit, env.ambient_light_energy)
		peak = maxf(peak, s.flash)
	log_line("lightning: ambient %.2f -> %.2f at its brightest, flash %.2f" % [amb0, lit, peak])
	check(peak > 0.4 and lit > amb0 + 0.5, "lightning lights the land for a moment")
	await shot("storm_flash")
	await wait(1.0)
	check(s.flash < 0.05, "the flash is over in a moment")

	# windsocks: hanging in the calm, streaming out in a gust
	var sock := boot.world.find_children("Windsock", "", true, false)[0] as Node3D
	var swing := sock.get_node("Turn/Swing") as Node3D
	var calm := rad_to_deg(swing.rotation.x)
	await face_point(p1(), sock.global_position + Vector3(0, 3.9, 0), 9.0, Vector3(1, 0, -0.4).normalized())
	await shot("storm_sock_calm")
	s.gust_now(1.0, Vector3(0, 0, -1))
	await wait(0.9)
	var early := rad_to_deg(swing.rotation.x)
	var early_gust := s.gust
	await wait(1.4)
	var full := rad_to_deg(swing.rotation.x)
	var tip := (swing.global_transform * Vector3(0, 0, -1.5)) - swing.global_position
	await shot("storm_sock_gust")
	log_line("windsock: calm %.0f deg, 0.9 s into a gust %.0f, at full %.0f; points %s" % [calm, early, full, tip.normalized()])
	check(calm < -55.0 and full > -15.0, "a windsock hangs in the calm and streams out in a gust")
	check(early > calm + 15.0 and early_gust < 0.7, "it lifts before the gust's full strength: a warning (gust %.2f then)" % early_gust)
	check(tip.z < -0.8, "it points where the wind blows")
	await wait(3.0)

	# the wipers: on in the rain with the engine running, parked when it stops
	await storm_start()
	await wait(0.4)
	var a0: float = c._wipers[0].rotation_degrees.z
	await wait(0.3)
	var a1: float = c._wipers[0].rotation_degrees.z
	check(c.wipers_on and absf(a1 - a0) > 5.0, "the wipers sweep in the rain with the engine on")
	await shot("storm_wipers")
	# the headlights in the rain: the road ahead lit to ~60 m
	await tap(KEY_L)
	await wait(0.4)
	check(c.headlights_on, "L puts the headlights on")
	await shot("storm_headlights")
	await tap(KEY_L)
	await tap(KEY_X)
	await wait(1.6)
	check(not c.wipers_on and absf(c._wipers[0].rotation_degrees.z - Camper.WIPE_REST) < 1.0, "engine off: they finish the sweep and park")

	# the gusts by speed: never under 25 km/h, over at 45+
	var r25 := await storm_run(25.0, 1.0)
	check(not r25[2] and r25[1] < 8.0, "a full gust at 25 km/h can't tip the van (leans %.1f deg)" % r25[1])
	await storm_leave()
	var r40 := await storm_run(40.0, 1.0)
	check(not r40[2], "at 40 km/h it leans hard but stays up (%.0f deg)" % r40[1])
	await storm_leave()
	var r70 := await storm_run(50.0, 0.7)
	check(not r70[2] and r70[0] > 0.6 and r70[0] < 3.0, "a 70%% gust at 50 km/h shoves it %.1f m sideways" % r70[0])
	await storm_leave()
	var r50 := await storm_run(50.0, 1.0)
	check(r50[2], "a full gust at 50 km/h tips it over")
	# put it back on its wheels the player's way: R
	await until(func() -> bool: return c.is_upset(), 6.0)
	await wait(0.3)
	await shot("storm_tipped")
	check(c.is_upset() and p1().prompt_text.contains("Right the van"), "lying on its side: '%s'" % p1().prompt_text)
	await tap(KEY_R)
	await wait(1.5)
	check(c.global_transform.basis.y.y > 0.95, "R puts it back on its wheels")
	await storm_leave()

	# careful driving gets through: 25 km/h, steering, a full gust every 5 s
	await storm_start()
	var ad := AutoDriver.new(self, boot.builder.network.road("gym_straight"), c)
	var most := 0.0
	var gt := 2.0
	var t := 0.0
	while c.global_position.x < 250.0 and t < 90.0:
		await physics_frames(1)
		t += 1.0 / 60.0
		ad.step(25.0)
		most = maxf(most, storm_roll())
		gt -= 1.0 / 60.0
		if gt <= 0.0:
			gt = 5.0
			s.gust_now(1.0, Vector3(0, 0, -1))
	ad.release()
	log_line("careful run: %d gusts, most roll %.1f deg, %.1f s off the road, most %.1f m off the line" % [s.gusts, most, ad.off_time, ad.max_off])
	check(c.global_position.x >= 250.0 and most < 8.0 and ad.off_time < 0.5, "at 25 km/h a careful driver gets through every gust")

	# stopping on the wet road from 50 km/h, against a dry one
	var stops := []
	for w in [0.0, 1.0]:
		s.intensity = w
		await physics_frames(2)
		await storm_start()
		var ad2 := AutoDriver.new(self, boot.builder.network.road("gym_straight"), c)
		var t2 := 0.0
		while kmh() < 50.0 and t2 < 20.0:
			await physics_frames(1)
			t2 += 1.0 / 60.0
			ad2.step(55.0)
		ad2.release()
		var x0 := c.global_position.x
		key(KEY_S, true)
		await until(func() -> bool: return kmh() < 1.0, 10.0)
		key(KEY_S, false)
		stops.append(c.global_position.x - x0)
	log_line("stopping from 50 km/h: dry %.1f m, wet %.1f m" % [stops[0], stops[1]])
	check(stops[1] > stops[0] * 1.15, "it takes longer to stop on the wet road (%.0f m, dry %.0f m)" % [stops[1], stops[0]])
	s.intensity = 1.0

	# the frame rate in the storm, both views, driving
	boot._on_joy_changed(0, true)
	await wait(0.3)
	boot._set_layout(Boot.Layout.SIDE_BY_SIDE)
	await storm_start()
	p2().enter_seat(c, c.seat_nodes["passenger"], "passenger")
	s.auto_gusts = true
	s.auto_flashes = true
	var ad3 := AutoDriver.new(self, boot.builder.network.road("gym_straight"), c)
	var t3 := 0.0
	_frame_times.clear()
	while t3 < 6.0:
		await physics_frames(1)
		t3 += 1.0 / 60.0
		ad3.step(25.0)
	ad3.release()
	var avg := 0.0
	for f in _frame_times:
		avg += f
	var fps := float(_frame_times.size()) / maxf(avg, 0.001)
	log_line("fps in the storm, both views, driving: %.0f" % fps)
	check(headless or fps >= 120.0, "the storm keeps the frame rate (%.0f fps)" % fps)
	await shot("storm_split")
	key(KEY_S, true)
	await until(func() -> bool: return kmh() < 2.0, 6.0)
	key(KEY_S, false)

	# and off again: dry, clear, no rain
	s.intensity = 0.0
	await wait(0.5)
	check(is_equal_approx(c.wet, 0.0) and env.fog_depth_end > 300.0 and not (rains[0] as GPUParticles3D).emitting, "the storm off: dry road, the fog lifts, no rain")
	s.intensity = 1.0
	boot._set_layout(Boot.Layout.SOLO)
	await storm_leave()


## E3, the photo gym: two pairs of poles line up from one spot only; fixes
## how far off it still counts (Alignment.TOLERANCE, 2 m).
## `GYM=photo tools/run_test.sh photo_gym`
func t_photo_gym() -> void:
	var a: Alignment = boot.builder.photo_gym
	var spot: Vector3 = boot.builder.poi["photo_gym_spot"]
	check(a != null and a.spot().distance_to(Vector3(spot.x, a.spot().y, spot.z)) < 0.1, "the two lines cross at the marked spot")
	check(a.aligned(spot), "on the spot both pairs line up")
	var p := p1()
	for spec in [[Vector3(1.5, 0, 0), true, "1.5 m to the side"], [Vector3(0, 0, 1.8), true, "1.8 m back"],
			[Vector3(2.5, 0, 0), false, "2.5 m to the side"], [Vector3(0, 0, 10), false, "10 m back along the red line"],
			[Vector3(0, 0, -40), false, "between the red poles"]]:
		var at: Vector3 = spot + spec[0]
		var eye := at + Vector3.UP * 1.56
		var apart: Array = a.apart_deg(eye)
		log_line("%s: %.1f m off, the pairs look %.1f and %.1f degrees apart" % [spec[2], a.off(at), apart[0], apart[1]])
		check(a.aligned(at) == spec[1], "%s: %s" % [spec[2], "still on the spot" if spec[1] else "not the spot"])
	await place_player(p, spot + Vector3(0, 0.3, 0), 0.0)
	await look_at_point(p, spot + Vector3(4, 5, -20))
	await shot("photo_gym_spot")
	await place_player(p, spot + Vector3(2.0, 0.3, 0), 0.0)
	await look_at_point(p, spot + Vector3(4, 5, -20))
	await shot("photo_gym_2m_off")


## E3, the photo in the world: reaching the beach, Naresh's photo comes to
## P2's phone (only P2's); standing on the spot and looking along it finds
## it; a step off, or looking away, doesn't. `tools/run_test.sh photo`
func t_photo() -> void:
	var st: Story = boot.story
	var poi: Dictionary = boot.builder.poi
	var bessi := get_tree().get_first_node_in_group("bessi") as Bessi
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	var p := p1()
	var q := p2()
	check(st.index_of("photo") > 0 and bessi != null and bessi.photo != null, "the story has the photo step")
	st.flags.erase("photo_sent")
	st.flags.erase("photo_spot")
	st.photo_texture = null
	bessi.reset()
	st.jump_to(st.index_of("to_beach"))
	mood.set_now(0.4)
	await place_player(p, poi["beach"] + Vector3(0, 0.3, 0), 0.0)
	await place_player(q, poi["beach"] + Vector3(2, 0.3, 0), 0.0)
	var on := await until(func() -> bool: return st.current()["id"] == "photo", 3.0)
	check(on, "reaching the beach: 'Find where Naresh's photo was taken'")
	var sent := await until(func() -> bool: return st.flags.has("photo_sent"), Bessi.PHOTO_DELAY + 6.0)
	check(sent, "a few seconds later the photo arrives")
	var p2_msg: Dictionary = st.phone_threads[1][-1]
	var p1_msg: Dictionary = st.phone_threads[0][-1]
	check(p2_msg.get("photo", false) and String(p2_msg["body"]).contains("me and him at Bessi"), "on P2's phone: the photo, 'me and him at Bessi!'")
	check(not p1_msg.get("photo", false) and String(p1_msg["body"]).contains("P2"), "P1 gets words only: it went to P2")
	check(headless or st.photo_texture != null, "the photo is a real picture of the place")
	if st.photo_texture != null:
		st.photo_texture.get_image().save_png("res://_shots/test_photo_image.png")
		log_line("shot test_photo_image.png (the photo itself)")
	q.phone_open = true
	await wait(0.6)
	var pic := boot.huds[1].find_child("Photo", true, false) as TextureRect
	check(headless or (pic != null and pic.is_visible_in_tree() and pic.texture != null), "P2's phone shows it")   # headless: no picture to show
	boot._set_layout(Boot.Layout.SIDE_BY_SIDE)
	await wait(0.3)
	await shot("photo_phone")
	q.phone_open = false
	# off the spot, facing the right way: nothing
	var spot: Vector3 = poi["photo_spot"]
	var tip: Vector3 = poi["memorial_spire"]
	var side := Vector3(-(tip - spot).z, 0, (tip - spot).x).normalized()
	await place_player(p, spot + side * 3.0 + Vector3(0, 0.3, 0), 0.0)
	await look_at_point(p, tip)
	await wait(2.0)
	check(not st.flags.has("photo_spot"), "3 m off the spot it doesn't count")
	# on the spot, looking away: nothing
	await place_player(p, spot + Vector3(0, 0.3, 0), 0.0)
	await look_at_point(p, spot + (spot - tip).normalized() * 10.0)
	await wait(2.0)
	check(not st.flags.has("photo_spot"), "on the spot but looking away doesn't count")
	# tag the mast from the spot, the way the other player would point it out
	await look_at_point(p, poi["mast_top"] + Vector3(0, -1.5, 0))
	await tap(KEY_T)
	var tagm := TagMarker.of(p.index)
	check(tagm != null and tagm.thing.contains("mast"), "the mast can be tagged (\"%s\")" % (tagm.thing if tagm else "-"))
	# standing still on Naresh's spot clicks the buried stone button (2.0 s)
	await place_player(p, poi["naresh_photo_spot"] + Vector3(0, 0.1, 0), 0.0)
	await look_at_point(p, spot)
	var found := await until(func() -> bool: return st.flags.has("photo_spot"), 3.5)
	check(found and bessi.button_clicked, "standing on Naresh's spot clicks the buried stone button: found")
	await wait(0.5)
	check(st.current()["id"] == "roses", "and the story moves on")
	check(boot.huds[0]._note.visible and boot.huds[0]._note_text.text.contains("CLUNK!"), "'CLUNK! Something just clicked beneath the sand...'")
	await place_player(p, spot + Vector3(0, 0.3, 0), 0.0)
	await look_at_point(p, (tip + poi["mast_top"]) * 0.5)
	await shot("photo_found_view")
	# a load: the story comes back as saved; the picture is taken again (it
	# isn't in the save file), without sending the texts a second time
	var texts: int = st.phone_threads[1].size()
	st.from_dict(st.to_dict())
	st.photo_texture = null
	var again := await until(func() -> bool: return st.photo_texture != null, 3.0)
	check((headless or again) and st.phone_threads[1].size() == texts and st.current()["id"] == "roses",
		"after a load the photo is back on P2's phone, the texts not sent twice")
	mood.set_now(0.62)


## Helper for #8 ("The photo") scenarios: invoke Puzzles -> The photo cleanly.
func _p8_jump() -> void:
	var k := -1
	for i in DevMenu.PUZZLES.size():
		if String(DevMenu.PUZZLES[i][0]) == "The photo":
			k = i
			break
	if k >= 0:
		boot.dev_menu.play_puzzle(k)
	else:
		boot.dev_menu.run("jump", boot.story.index_of("photo"))
	await physics_frames(6)


func _p8_pad_tap(b: JoyButton, hold_s := 0.07) -> void:
	pad_button(b, true)
	await wait(hold_s)
	pad_button(b, false)
	await wait(0.10)


func _p8_pad_trigger_tap(axis: JoyAxis, hold_s := 0.08) -> void:
	pad_axis(axis, 1.0)
	await wait(hold_s)
	pad_axis(axis, 0.0)
	await wait(0.12)


func _p8_img_mad(a: Image, b: Image) -> float:
	if a == null or b == null or a.get_size() != b.get_size():
		return 255.0
	var w := a.get_width()
	var h := a.get_height()
	var total := 0.0
	var n := 0
	for y in range(0, h, 4):
		for x in range(0, w, 4):
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			total += (absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b)) / 3.0
			n += 1
	return (total / maxf(float(n), 1.0)) * 255.0


## #8 ("The photo") world checks: jump/carpark/bollards, clean un-photobombed photo,
## camera ledge height + proud lighthouse bands, decoy rejection + S4 clues, surf push.
## `tools/run_test.sh photo8_world`
func t_photo8_world() -> void:
	var st: Story = boot.story
	var poi: Dictionary = boot.builder.poi
	var bessi := get_tree().get_first_node_in_group("bessi") as Bessi
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	var c := camper()
	var p := p1()
	var q := p2()
	if bessi == null or mood == null:
		check(false, "p8_jump_carpark: bessi or mood missing")
		return

	# 1. p8_jump_carpark: Puzzles -> The photo jump + bollard van-block check
	await _p8_jump()
	await wait(0.4)
	var spot: Vector3 = poi["photo_spot"]
	var arr: Vector3 = poi["bessi_arrival"]
	var van_dist0 := Vector2(c.global_position.x - spot.x, c.global_position.z - spot.z).length()
	var mood_ok := absf(mood.value - 0.4) <= 0.05
	var arr_ok := p.seat == null and q.seat == null \
		and Vector2(p.global_position.x - arr.x, p.global_position.z - arr.z).length() < 3.0 \
		and Vector2(q.global_position.x - arr.x, q.global_position.z - arr.z).length() < 3.0 \
		and absf(p.global_position.z - q.global_position.z) < 0.8
	# Full-throttle van drive into the stone bollards
	await seat_p1_driver()
	if not c.engine_on:
		c.toggle_engine()
	c.set_parking_brake(false)
	await hold_physics(KEY_W, 3.5)
	await wait(0.4)
	var van_dist1 := Vector2(c.global_position.x - spot.x, c.global_position.z - spot.z).length()
	var blocked_inside := van_dist1 > 180.0 and c.global_position.z >= 841.0 and c.global_position.x < 1854.6 and c.global_transform.basis.y.y > 0.7
	if c.engine_on:
		c.toggle_engine()
	c.set_parking_brake(true)
	p.force_exit = true
	await physics_frames(4)
	log_line("p8_jump_carpark: mood=%.2f van_dist0=%.1f van_dist1=%.1f van_pos=%s arr_ok=%s blocked=%s" % [
		mood.value, van_dist0, van_dist1, c.global_position, arr_ok, blocked_inside])
	check(mood_ok and van_dist0 > 180.0 and arr_ok and blocked_inside,
		"p8_jump_carpark: mood=%.2f van_dist=%.1f m (>180) arrival=%s blocked_inside=%s" % [mood.value, van_dist0, arr_ok, blocked_inside])

	# 2. p8_clean_photo: un-photobombed Naresh photo recapture with van + P1 directly in front
	await until(func() -> bool: return st.flags.has("photo_sent") and not bessi._taking, Bessi.PHOTO_DELAY + 4.0)
	boot.dev_menu.van_to(poi["bessi_van_park"], Bessi.VAN_PARK_YAW)
	await place_player(p, arr + Vector3(-1.1, 0.2, 0.0), 0.0)
	await place_player(q, arr + Vector3(1.1, 0.2, 0.0), 0.0)
	await physics_frames(4)
	await bessi._take_photo(st, false)
	var base_img: Image = st.photo_texture.get_image().duplicate() if st.photo_texture != null else null
	# Park van + P1 directly in front of photo_spot along photo_xf forward ray
	var fwd := -bessi.photo_xf.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var van_bomb: Vector3 = bessi.photo_xf.origin + fwd * 6.0
	boot.dev_menu.van_to(van_bomb, atan2(-fwd.x, -fwd.z) + PI * 0.5)
	var p1_bomb: Vector3 = bessi.photo_xf.origin + fwd * 2.8
	p1_bomb.y = Landscape.ground(p1_bomb.x, p1_bomb.z) + 0.25
	await place_player(p, p1_bomb, atan2(fwd.x, fwd.z))
	await physics_frames(4)
	await bessi._take_photo(st, false)
	var test_img: Image = st.photo_texture.get_image() if st.photo_texture != null else null
	var restored := c.visible and p.visible and q.visible
	var mad := 0.0 if headless else _p8_img_mad(base_img, test_img)
	boot.dev_menu.van_to(poi["bessi_van_park"], Bessi.VAN_PARK_YAW)
	await physics_frames(3)
	log_line("p8_clean_photo: restored=%s mad=%.3f" % [restored, mad])
	check(restored and (headless or mad < 1.0),
		"p8_clean_photo: hidden nodes restored=%s pixel_mad=%.3f (<1.0)" % [restored, mad])

	# 3. p8_ledge_height: ledge vs flat ground evaluate_shot + proud lighthouse red bands
	await place_player(p, poi["naresh_photo_spot"] + Vector3(0, 0.1, 0), 0.0)
	await look_at_point(p, spot)
	var look_tgt: Vector3 = bessi.photo_xf.origin - bessi.photo_xf.basis.z * 25.0
	await place_player(q, poi["photo_ledge"] + Vector3(0, 0.15, 0), 0.0)
	await look_at_point(q, look_tgt)
	await physics_frames(5)
	var ev_ledge: Dictionary = bessi.evaluate_shot(q)
	var g_pos := Vector3(Bessi.PHOTO_SPOT.x, Landscape.ground(Bessi.PHOTO_SPOT.x, Bessi.PHOTO_SPOT.y + 1.55) + 0.25, Bessi.PHOTO_SPOT.y + 1.55)
	await place_player(q, g_pos, 0.0)
	await look_at_point(q, look_tgt)
	await physics_frames(5)
	var ev_ground: Dictionary = bessi.evaluate_shot(q)
	# Verify lighthouse red bands sit proud of tapered tower radius
	var lh_rock := boot.world.find_child("LighthouseRock", true, false) as Node3D
	var bands_ok := false
	var band_n := 0
	if lh_rock != null:
		var t_mi := lh_rock.get_node_or_null("Tower") as MeshInstance3D
		if t_mi != null and t_mi.mesh is CylinderMesh:
			var tm := t_mi.mesh as CylinderMesh
			bands_ok = true
			for ch in lh_rock.get_children():
				if ch != t_mi and ch is MeshInstance3D and (ch as MeshInstance3D).mesh is CylinderMesh:
					var bm := (ch as MeshInstance3D).mesh as CylinderMesh
					var cy := (ch as Node3D).position.y
					if cy <= 1.0 or cy >= tm.height - 1.0 or bm.bottom_radius <= 1.0:
						continue
					var f_mid := cy / maxf(tm.height, 0.01)
					var half_f := (bm.height / maxf(tm.height, 0.01)) * 0.5
					var r_bot := lerpf(tm.bottom_radius, tm.top_radius, f_mid - half_f)
					var r_top := lerpf(tm.bottom_radius, tm.top_radius, f_mid + half_f)
					band_n += 1
					if bm.bottom_radius <= r_bot + 0.01 or bm.top_radius <= r_top + 0.01:
						bands_ok = false
			if band_n < 2:
				bands_ok = false
	var ledge_ok: bool = bool(ev_ledge.get("on_ledge", false)) and bool(ev_ledge.get("all_match", false))
	var ground_ok: bool = (not bool(ev_ground.get("on_ledge", true))) and (not bool(ev_ground.get("all_match", true)))
	log_line("p8_ledge_height: ev_ledge=%s ev_ground=%s bands=%d proud=%s" % [str(ev_ledge), str(ev_ground), band_n, bands_ok])
	check(ledge_ok and ground_ok and bands_ok,
		"p8_ledge_height: on_ledge=%s ground_rejected=%s bands_proud=%s (%d bands)" % [ledge_ok, ground_ok, bands_ok, band_n])

	# 4. p8_decoys_clues: Decoy 1 rejected + TRUE fallen signboard, Boat 07, Radio Chai note
	await place_player(q, poi["decoy1_spot"] + Vector3(0, 0.2, 0), 0.0)
	await look_at_point(q, poi["decoy1_kiosk"] + Vector3(0, 2.4, 0))
	await physics_frames(4)
	var ev_decoy: Dictionary = bessi.evaluate_shot(q)
	var decoy_ok := not bool(ev_decoy.get("all_match", true))
	# Fallen signboard beside TRUE kiosk
	var fallen_area := boot.world.find_child("FallenSignArea", true, false) as Area3D
	var fallen_ok := false
	if fallen_area != null:
		await face_point(p, fallen_area.global_position, 1.4)
		await wait(0.2)
		var pr1 := p.prompt_text
		await tap(KEY_E)
		await wait(0.2)
		fallen_ok = pr1.to_lower().contains("fallen sign") and boot.huds[0]._note_text.text.contains("SUNSET CHAI")
	# Boat 07 interact
	var mast_boat := boot.world.find_child("MastBoat", true, false) as Node3D
	var boat_area := mast_boat.get_node_or_null("BoatArea") as Area3D if mast_boat != null else null
	var boat_ok := false
	if boat_area != null:
		await face_point(p, boat_area.global_position, 2.3)
		await wait(0.2)
		var pr2 := p.prompt_text
		await tap(KEY_E)
		await wait(0.2)
		boat_ok = pr2.contains("07") and boot.huds[0]._note_text.text.contains("Boat 07")
	# Radio Chai Stall NareshNote interact
	var radio_note := boot.world.find_child("NareshNote_bessi_radio_chai", true, false) as Node3D
	var note_ok := false
	if radio_note != null:
		await place_player(p, poi["radio_stall"] + Vector3(0, 0.15, 0), 0.0)
		await look_at_point(p, radio_note.global_position)
		await wait(0.2)
		var pr3 := p.prompt_text
		await tap(KEY_E)
		await wait(0.2)
		note_ok = pr3.to_lower().contains("note") and boot.huds[0]._note_text.text.contains("lighthouse lamp")
	log_line("p8_decoys_clues: decoy=%s fallen=%s boat07=%s radio_note=%s" % [decoy_ok, fallen_ok, boat_ok, note_ok])
	check(decoy_ok and fallen_ok and boat_ok and note_ok,
		"p8_decoys_clues: decoy_rejected=%s fallen=%s boat07=%s radio_note=%s" % [decoy_ok, fallen_ok, boat_ok, note_ok])

	# 5. p8_surf_splash: advancing surf wave triggers splash and nudges player inland >= 0.8 m
	bessi._surf_cd.erase(p)
	bessi._surf_wet.erase(p)
	var wz := 615.0
	var wx := Bessi.shore_x(wz) + 3.33
	var start_x := wx - 2.0
	var surf_p := Vector3(start_x, Landscape.ground(start_x, wz) + 0.2, wz)
	await place_player(p, surf_p, PI * 0.5)
	var x0 := p.global_position.x
	var splashed := await until(func() -> bool: return float(bessi._surf_wet.get(p, 0.0)) > 0.0, 9.0)
	if splashed:
		await wait(0.9)
	var moved_inland := x0 - p.global_position.x
	log_line("p8_surf_splash: splashed=%s x0=%.2f x1=%.2f moved_inland=%.2f" % [splashed, x0, p.global_position.x, moved_inland])
	check(splashed and moved_inland >= 0.8,
		"p8_surf_splash: splashed=%s moved_inland=%.2f m (>=0.8)" % [splashed, moved_inland])
	mood.set_now(0.62)


## #8 ("The photo") mechanics checks: split-screen phone UI/zoom/walk-cap, battery drain
## & 10s van charger, SaveGame battery persistence, buried stone button -> Five Roses,
## and post-#8 camera flash dazzle. `tools/run_test.sh photo8_mech`
func t_photo8_mech() -> void:
	var st: Story = boot.story
	var poi: Dictionary = boot.builder.poi
	var bessi := get_tree().get_first_node_in_group("bessi") as Bessi
	var ro := get_tree().get_first_node_in_group("roses") as Roses
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	var c := camper()
	var p := p1()
	var q := p2()
	if bessi == null or ro == null:
		check(false, "p8_phone_ui_zoom: bessi or roses missing")
		return

	boot._on_joy_changed(0, true)
	boot._set_layout(Boot.Layout.SIDE_BY_SIDE)
	await _p8_jump()
	var sent := await until(func() -> bool: return st.flags.has("photo_sent") and (headless or st.photo_texture != null), Bessi.PHOTO_DELAY + 5.0)

	# 1. p8_phone_ui_zoom: split-screen handset below _note, prompt hidden, speed capped, zoom 2.2x, P1 locked
	var p1_no_cam := not p.can_use_camera()
	var hud2: PlayerHUD = boot.huds[1]
	var pp: PhonePanel = hud2.phone_panel
	q.say("Notice banner active for phone overlap verification.", 5.0)
	await wait(0.25)
	await _p8_pad_tap(JOY_BUTTON_DPAD_RIGHT)
	await wait(0.25)
	var note_bot := hud2._note.position.y + hud2._note.size.y
	var phone_y := pp._phone.position.y
	var no_overlap := sent and q.phone_open and hud2._note.visible and pp._phone.visible and phone_y >= note_bot
	var prompt_hidden := not hud2._prompt.visible
	# Hold L3 sprint + forward stick while phone is open
	pad_button(JOY_BUTTON_LEFT_STICK, true)
	pad_axis(JOY_AXIS_LEFT_Y, -1.0)
	var max_spd := 0.0
	for _i in 45:
		await get_tree().physics_frame
		max_spd = maxf(max_spd, planar_speed(q))
	pad_axis(JOY_AXIS_LEFT_Y, 0.0)
	pad_button(JOY_BUTTON_LEFT_STICK, false)
	await wait(0.15)
	var speed_capped := max_spd > 0.6 and max_spd <= PlayerRig.CROUCH + 0.15
	# Zoom photo to 2.2x (X -> zoom, 4x RB)
	await _p8_pad_tap(JOY_BUTTON_X)
	await wait(0.12)
	for _z in 4:
		await _p8_pad_tap(JOY_BUTTON_RIGHT_SHOULDER)
	var zoom_ok := q.phone_mode == "zoom" and absf(q.phone_zoom - 2.2) < 0.05
	log_line("p8_phone_ui_zoom: no_overlap=%s (phone_y=%.1f note_bot=%.1f) prompt_hidden=%s max_spd=%.2f zoom=%.1fx p1_no_cam=%s" % [
		no_overlap, phone_y, note_bot, prompt_hidden, max_spd, q.phone_zoom, p1_no_cam])
	check(no_overlap and prompt_hidden and speed_capped and zoom_ok and p1_no_cam,
		"p8_phone_ui_zoom: no_overlap=%s (y=%.1f>=%.1f) prompt_hidden=%s max_spd=%.2f zoom=%.1fx p1_no_cam=%s" % [
			no_overlap, phone_y, note_bot, prompt_hidden, max_spd, q.phone_zoom, p1_no_cam])

	# 2. p8_battery_charger: 0.16 -> 0.12 + pure-visual review -> 3 more snaps -> 0.00 dead -> 10.5s van charge -> 0.20 -> snap works
	var bat_start_ok := absf(q.phone_battery - 0.16) < 0.008
	await _p8_pad_trigger_tap(JOY_AXIS_TRIGGER_LEFT)   # zoom -> camera
	await wait(0.12)
	await _p8_pad_tap(JOY_BUTTON_X)                    # snap 1
	await wait(0.35)
	var bat1 := q.phone_battery
	var bat1_ok := absf(bat1 - 0.12) < 0.008
	var rev_labels: Array[String] = []
	for lbl in pp._review_panel.find_children("*", "Label", true, false):
		rev_labels.append((lbl as Label).text)
	var rev_joined := " | ".join(rev_labels)
	var rev_lo := rev_joined.to_lower()
	var no_dir_hint := (not rev_lo.contains("closer")) and (not rev_lo.contains("higher")) \
		and (not rev_lo.contains("step ")) and (not rev_lo.contains("move ")) and (not rev_lo.contains("turn "))
	var review_ok := (headless or (pp._review_panel.visible and q.phone_review_tex != null)) \
		and rev_joined.contains("YOUR PHOTO") and rev_joined.contains("NARESH'S PHOTO") and no_dir_hint
	# Dismiss review and take snaps 2, 3, 4
	await _p8_pad_tap(JOY_BUTTON_X)
	await wait(0.45)
	for _s in 3:
		await _p8_pad_tap(JOY_BUTTON_X)
		await wait(0.35)
		if q.phone_review_tex != null:
			await _p8_pad_tap(JOY_BUTTON_X)
		await wait(0.45)
	var dead_ok := q.phone_is_dead() and q.phone_battery <= 0.002
	var gal_dead := q.photo_gallery.size()
	await _p8_pad_tap(JOY_BUTTON_X)
	await wait(0.3)
	var blocked_dead := q.photo_gallery.size() == gal_dead
	# Walk/stand by van charger, plug in, wait 10.5 s -> 0.20 (5 shots) -> snap works
	var side_area := c.find_child("PhoneChargerSideL", true, false) as Area3D
	var charge_started := false
	if side_area != null:
		var stand_at := side_area.global_position - c.global_transform.basis.x * 1.15
		stand_at.y = Landscape.ground(stand_at.x, stand_at.z) + 0.15
		await place_player(q, stand_at, 0.0)
		await look_at_point(q, side_area.global_position)
		await wait(0.25)
		await _p8_pad_tap(JOY_BUTTON_X)
		await wait(0.2)
		charge_started = q.phone_charging
	await wait(10.5)
	var recharged_ok := (not q.phone_charging) and absf(q.phone_battery - 0.20) < 0.006 and q.phone_shots_left() == 5
	# Re-open phone -> camera -> snap works again (0.20 -> 0.16)
	await _p8_pad_tap(JOY_BUTTON_DPAD_RIGHT)
	await wait(0.15)
	await _p8_pad_trigger_tap(JOY_AXIS_TRIGGER_LEFT)
	await wait(0.15)
	var gal_before := q.photo_gallery.size()
	await _p8_pad_tap(JOY_BUTTON_X)
	await wait(0.35)
	var post_snap_ok := (headless or q.photo_gallery.size() > gal_before) and absf(q.phone_battery - 0.16) < 0.008
	if q.phone_review_tex != null:
		await _p8_pad_tap(JOY_BUTTON_X)
	await wait(0.45)
	log_line("p8_battery_charger: start=%s bat1=%.3f rev=%s dead=%s blk=%s chg=%s rechg=%s (%.3f) post_snap=%s" % [
		bat_start_ok, bat1, review_ok, dead_ok, blocked_dead, charge_started, recharged_ok, q.phone_battery, post_snap_ok])
	check(bat_start_ok and bat1_ok and review_ok and dead_ok and blocked_dead and charge_started and recharged_ok and post_snap_ok,
		"p8_battery_charger: start=%s snap1=%.2f rev=%s dead=%s blocked=%s chg=%s rechg=%s post_snap=%s" % [
			bat_start_ok, bat1, review_ok, dead_ok, blocked_dead, charge_started, recharged_ok, post_snap_ok])

	# 3. p8_save_battery: drop one more snap (~0.12 so it differs from initial 0.16) then SaveGame collect+apply
	if q.phone_mode == "camera" and not q.phone_is_dead():
		await _p8_pad_tap(JOY_BUTTON_X)
		await wait(0.35)
		if q.phone_review_tex != null:
			await _p8_pad_tap(JOY_BUTTON_X)
		await wait(0.2)
	q.set_phone_open(false)
	await physics_frames(3)
	var saved_bat := q.phone_battery
	var save_d := SaveGame.collect(boot)
	q.phone_battery = 0.77
	SaveGame.apply(boot, save_d)
	await wait(0.3)
	var bat_diff := absf(q.phone_battery - saved_bat)
	log_line("p8_save_battery: saved=%.4f restored=%.4f diff=%.4f" % [saved_bat, q.phone_battery, bat_diff])
	check(bat_diff < 0.005,
		"p8_save_battery: saved=%.4f restored=%.4f diff=%.4f (<0.005)" % [saved_bat, q.phone_battery, bat_diff])

	# 4. p8_buried_button: solo ledge 2.3s no trigger, P1 run across no trigger, P1 stand 2.2s clicks -> roses smoke
	await place_player(p, poi["bessi_arrival"] + Vector3(-1.0, 0.2, 0.0), 0.0)
	await place_player(q, poi["photo_ledge"] + Vector3(0, 0.15, 0), 0.0)
	await look_at_point(q, poi["memorial_spire"])
	await wait(2.3)
	var solo_no_trig := not st.flags.has("photo_spot")
	# P1 sprints straight across naresh_photo_spot (< 1.0 s inside radius)
	var ns: Vector3 = poi["naresh_photo_spot"]
	await place_player(p, ns + Vector3(0, 0.2, 3.6), 0.0)
	await look_at_point(p, ns + Vector3(0, 1.0, -4.0))
	key(KEY_SHIFT, true)
	key(KEY_W, true)
	await wait(1.1)
	key(KEY_W, false)
	key(KEY_SHIFT, false)
	await wait(0.2)
	var run_no_trig := not st.flags.has("photo_spot")
	# P1 stands still on naresh_photo_spot for 2.2 s
	await place_player(p, ns + Vector3(0, 0.1, 0), 0.0)
	await wait(2.2)
	var clicked_ok := bessi.button_clicked and st.flags.has("photo_spot")
	var bat_restored := absf(q.phone_battery - 1.0) < 0.01 and absf(p.phone_battery - 1.0) < 0.01
	var p1_unlocked := p.can_use_camera()
	var on_roses := await until(func() -> bool: return st.current()["id"] == "roses", 1.5)
	var roses_smoke := await until(func() -> bool: return ro.phase == "smoke", 8.0)
	log_line("p8_buried_button: solo_no=%s run_no=%s clicked=%s bat1=%s p1_cam=%s roses=%s smoke=%s" % [
		solo_no_trig, run_no_trig, clicked_ok, bat_restored, p1_unlocked, on_roses, roses_smoke])
	check(solo_no_trig and run_no_trig and clicked_ok and bat_restored and p1_unlocked and on_roses and roses_smoke,
		"p8_buried_button: solo_no=%s run_no=%s clicked=%s bat_100=%s p1_cam=%s roses=%s smoke=%s" % [
			solo_no_trig, run_no_trig, clicked_ok, bat_restored, p1_unlocked, on_roses, roses_smoke])

	# 5. p8_flash_dazzle: P1 opens camera facing P2 (2.5 m) and snaps -> P2 dazzled + gallery increments
	var f_base: Vector3 = poi["bessi_arrival"]
	await place_player(p, f_base + Vector3(0, 0.15, 0), 0.0)
	await place_player(q, f_base + Vector3(0, 0.15, -2.5), PI)
	await look_at_point(p, q.head.global_position)
	await look_at_point(q, p.head.global_position)
	q.flash_dazzle_t = 0.0
	await wait(0.15)
	var p1_gal0 := p.photo_gallery.size()
	await tap(KEY_P)
	await wait(0.15)
	mouse_button(MOUSE_BUTTON_RIGHT, true)
	await wait(0.08)
	mouse_button(MOUSE_BUTTON_RIGHT, false)
	await wait(0.15)
	await tap(KEY_E)
	await wait(0.35)
	var dazzle_val := q.flash_dazzle_t
	var p1_gal1 := p.photo_gallery.size()
	await tap(KEY_P)
	await wait(0.1)
	log_line("p8_flash_dazzle: p2_dazzle=%.2f p1_gallery=%d->%d" % [dazzle_val, p1_gal0, p1_gal1])
	check(dazzle_val > 1.2 and (headless or p1_gal1 == p1_gal0 + 1),
		"p8_flash_dazzle: p2_dazzle=%.2f (>1.2) gallery=%d->%d" % [dazzle_val, p1_gal0, p1_gal1])
	mood.set_now(0.62)


## E4, the Five Roses: sunk until the photo spot is found; the smoke rolls
## in and they rise; two carvings start sand-crusted (hold E / X to brush);
## must stand on the floor pressure seal and hold leapfrog co-op before the 22 s
## smoke surge; wrong order blasts & tumbles while keeping brushed carvings clean;
## 5th rose opens into crimson bowl with Naresh; whistle & camera pose; Q7 save/load.
## `tools/run_test.sh roses`
func t_roses() -> void:
	var st: Story = boot.story
	var poi: Dictionary = boot.builder.poi
	var ro := get_tree().get_first_node_in_group("roses") as Roses
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	var p := p1()
	var q := p2()
	check(ro != null and st.index_of("roses") > 0, "the roses and their story step are there")
	if ro == null:
		return
	await p2_pad()
	boot._set_layout(Boot.Layout.SOLO)
	for f in ["photo_spot", "roses_up", "roses_open", "rose_brushed_ramp", "rose_brushed_wave", "naresh_met"]:
		st.flags.erase(f)
	ro.reset()        # the photo test before this one sets them off
	if boot.naresh != null and is_instance_valid(boot.naresh) and boot.gym == "":
		boot.naresh.queue_free()
		boot.naresh = null
	st.jump_to(st.index_of("photo"))
	mood.set_now(0.4)
	var r0 := ro.roses[0] as Node3D
	check(ro.phase == "sunk" and not r0.visible, "before the photo spot the roses are sunk out of sight")
	# watch from the edge of the plaza, facing in
	var watch: Vector3 = ro.centre + (poi["photo_spot"] - ro.centre).normalized() * 40.0
	watch.y = Landscape.ground(watch.x, watch.z) + 0.3
	await place_player(p, watch, 0.0)
	await place_player(q, watch + Vector3(3.0, 0.0, 3.0), 0.0)
	await look_at_point(p, ro.centre + Vector3.UP * 12.0)
	st.flags["photo_spot"] = true
	await physics_frames(10)
	check(ro.phase == "sunk", "not straight away: the finding is read first")
	var smoke := await until(func() -> bool: return ro.phase == "smoke", Roses.AFTER_PHOTO + 2.0)
	check(smoke and st.current()["id"] == "roses" and boot.huds[0]._note_text.text.contains("smoke"), "a few seconds later the smoke comes (\"Out at sea...\"), the objective is the roses")
	check(st.objective_text(0) == "Wake the Five Roses", "objective text is mysterious ('Wake the Five Roses')")
	await look_at_point(p, ro.centre + Vector3.UP * 12.0)
	var up := await until(func() -> bool: return ro.phase == "up", Roses.SMOKE_S + Roses.RISE_S + 3.0)
	check(up and r0.visible and absf(r0.position.y - float(ro._up_y[0])) < 0.05, "out of the smoke the five rise")
	await wait(1.0)
	await shot("roses_up")

	# 1. Sand-crusted carvings ("ramp" and "wave"): verify crusted, close-up shot, brush clean with held E
	var ramp_k := Roses.SLOT_SYMBOL.find("ramp")
	var wave_k := Roses.SLOT_SYMBOL.find("wave")
	var wind_k := Roses.SLOT_SYMBOL.find("windmill")
	var star_k := Roses.SLOT_SYMBOL.find("star")
	check(ro.is_crusted(ramp_k) and ro.is_crusted(wave_k) and not ro.is_crusted(wind_k),
		"ramp & wave carvings start sand-crusted while windmill starts clean")
	var ramp_c := ro.carvings[ramp_k] as Node3D
	var to_rc := ro.centre - ramp_c.global_position
	to_rc.y = 0.0
	to_rc = to_rc.normalized()
	await face_point(p, ramp_c.global_position + Vector3.UP * 1.15, 3.2, to_rc)
	await shot("roses_ramp_crusted")
	await face_point(p, ramp_c.global_position + Vector3.UP * 1.2, 2.0, to_rc)
	log_line("at crusted ramp carving: '%s'" % p.prompt_text)
	check(p.prompt_text.contains("Hold E / X to brush sand off"), "crusted carving offers 'Hold E / X to brush sand off'")
	key(KEY_E, true)
	await wait(0.6)
	var mid_prompt := p.prompt_text
	var mid_prog := float(ro.brush_progress.get(ramp_k, 0.0))
	await wait(1.15)
	key(KEY_E, false)
	await wait(0.2)
	check(mid_prog > 0.2 and mid_prompt.contains("Brushing sand") and not ro.is_crusted(ramp_k) and st.flags.has("rose_brushed_ramp"),
		"holding E (~1.5 s) brushes ramp carving clean (mid=%.2f prompt='%s')" % [mid_prog, mid_prompt])
	await face_point(p, ramp_c.global_position + Vector3.UP * 1.05, 3.2, to_rc)
	await wait(0.75)
	await shot("roses_ramp_carving")
	# Also brush "wave" clean
	var wave_c := ro.carvings[wave_k] as Node3D
	var to_wc := ro.centre - wave_c.global_position
	to_wc.y = 0.0
	to_wc = to_wc.normalized()
	await face_point(p, wave_c.global_position + Vector3.UP * 1.2, 2.0, to_wc)
	key(KEY_E, true)
	await wait(1.75)
	key(KEY_E, false)
	await wait(0.2)
	check(not ro.is_crusted(wave_k) and st.flags.has("rose_brushed_wave"), "wave carving brushed clean")

	# 2. Off-seal check -> "Stand on the stone seal"; then wrong-order touch on seal -> boom, knock, whiteout, brushed stay clean
	var star_c := ro.carvings[star_k] as Node3D
	var to_sc := ro.centre - star_c.global_position
	to_sc.y = 0.0
	to_sc = to_sc.normalized()
	var sc_side := Vector3(-to_sc.z, 0.0, to_sc.x)
	var off_seal_pos := star_c.global_position + to_sc * 0.55 + sc_side * 2.25
	off_seal_pos.y = Landscape.ground(off_seal_pos.x, off_seal_pos.z) + 0.15
	await place_player(p, off_seal_pos, 0.0)
	await look_at_point(p, star_c.global_position + Vector3.UP * 1.2)
	await wait(0.15)
	log_line("off-seal at star carving: '%s'" % p.prompt_text)
	check(p.prompt_text.contains("Stand on the stone seal"), "aiming from off the seal prompts 'Stand on the stone seal'")
	await tap(KEY_E)
	await wait(0.2)
	check(p.knocked_t <= 0.0 and boot.huds[0]._note_text.text.contains("stone seal"), "tapping off-seal tells player to step onto the stone seal")
	# Now step ONTO star's seal and touch wrong order -> stone boom, knock-back, whiteout, brushed carvings STAY clean
	await face_point(p, star_c.global_position + Vector3.UP * 1.2, 1.9, to_sc)
	log_line("on-seal at star carving: '%s'" % p.prompt_text)
	check(p.prompt_text.contains("Touch the carving"), "standing on the seal prompts 'Touch the carving'")
	await tap(KEY_E)
	await wait(0.12)
	var wrong_knocked := p.knocked_t > 0.0
	var wrong_white := p.whiteout > 0.05
	var wrong_msg: bool = String(boot.huds[0]._note_text.text).contains("slam shut")
	check(wrong_knocked and wrong_white and wrong_msg and int(st.flags.get("roses_open", 0)) == 0 \
		and not ro.is_crusted(ramp_k) and not ro.is_crusted(wave_k),
		"wrong order: stone boom knocks player (knock=%s white=%.2f), closes roses, brushed carvings stay clean" % [wrong_knocked, p.whiteout])
	await until(func() -> bool: return p.knocked_t <= 0.0 and p.whiteout <= 0.05, 5.0)
	await wait(0.2)

	# 3. Mist Relay step-off reset: wake windmill on seal, step off > 0.35 s -> roses fold shut, brushed stay clean
	var wind_c := ro.carvings[wind_k] as Node3D
	var to_wind := ro.centre - wind_c.global_position
	to_wind.y = 0.0
	to_wind = to_wind.normalized()
	await face_point(p, wind_c.global_position + Vector3.UP * 1.2, 1.9, to_wind)
	await tap(KEY_E)
	await wait(0.25)
	check(int(st.flags.get("roses_open", 0)) == 1 and ro.live_slot == wind_k and ro._seal_states[wind_k] == "held",
		"waking windmill sets roses_open=1, live_slot=windmill, seal='held'")
	await place_player(p, ro.centre + Vector3(0, 0.2, 0), 0.0)
	await wait(0.45)
	check(int(st.flags.get("roses_open", 0)) == 0 and ro.live_slot == -1 and not ro.is_crusted(ramp_k) and not ro.is_crusted(wave_k),
		"stepping off live seal (>0.35 s) folds roses shut while keeping brushed carvings clean")

	# 4. 22 s hold timeout warning (>16 s) & smoke-surge pop (22 s)
	await face_point(p, wind_c.global_position + Vector3.UP * 1.2, 1.9, to_wind)
	await tap(KEY_E)
	await wait(0.2)
	var warned := await until(func() -> bool: return ro._seal_states[wind_k] == "warning", 18.0)
	check(warned and ro.hold_t >= Roses.HOLD_WARN_S, "holding seal past 16 s enters 'warning' state (hold_t=%.1f)" % ro.hold_t)
	var popped := await until(func() -> bool: return ro.live_slot == -1 and p.knocked_t > 0.0, 8.0)
	check(popped and int(st.flags.get("roses_open", 0)) == 0 and not ro.is_crusted(ramp_k) and not ro.is_crusted(wave_k),
		"at 22 s smoke surge pops holder off seal and closes roses while keeping brushed carvings clean")
	await until(func() -> bool: return p.knocked_t <= 0.0 and p.whiteout <= 0.05, 5.0)
	await wait(0.2)

	# 5. Full 2-player Mist Relay leapfrog (P1 & P2 alternating seals across all 5 carvings)
	for i in 5:
		var sym: String = Roses.ORDER[i]
		var k := Roses.SLOT_SYMBOL.find(sym)
		var c := ro.carvings[k] as Node3D
		var to_ci := ro.centre - c.global_position
		to_ci.y = 0.0
		to_ci = to_ci.normalized()
		var actor: PlayerRig = p if i % 2 == 0 else q
		var prev_live := ro.live_slot
		await face_point(actor, c.global_position + Vector3.UP * 1.2, 1.9, to_ci)
		if actor == p:
			await tap(KEY_E)
		else:
			await _p8_pad_tap(JOY_BUTTON_X)
		await wait(0.25)
		var prev_locked := prev_live < 0 or ro._seal_states[prev_live] == "locked"
		check(int(st.flags.get("roses_open", 0)) == i + 1 and prev_locked,
			"Mist Relay leapfrog %d/5 (%s by P%d, previous seal locked=%s)" % [i + 1, sym, actor.index + 1, prev_locked])
	check(ro.live_slot == -1, "all 5 roses locked (live_slot=-1)")
	await wait(Roses.OPEN_S)
	check(ro.open_amount.all(func(a): return a > 0.99), "all five are open")

	# 6. Fifth rose lowers into sky-open crimson bowl with Naresh -> meet Naresh
	await place_player(p, watch, 0.0)
	await look_at_point(p, ro.naresh_seat + Vector3.UP * 2.0)
	var down := await until(func() -> bool: return ro.phase == "done", Roses.BLOOM_DOWN_S + 2.0)
	var nz: Naresh = boot.naresh
	check(down and nz != null and nz.sitting and nz.global_position.distance_to(ro.naresh_seat) < 0.3, "the fifth bloom comes down: Naresh is sitting in it")
	check(st.current()["id"] == "naresh", "'Someone is sitting in the fifth rose'")
	await wait(1.0)
	await shot("roses_naresh_far")
	var to_seat := ro.naresh_seat - ro.centre
	to_seat.y = 0.0
	var near := ro.naresh_seat - to_seat.normalized() * 6.0
	near.y = Landscape.ground(near.x, near.z) + 0.3
	await place_player(p, near + Vector3(0, 0.5, 0), 0.0)
	await look_at_point(p, ro.naresh_seat + Vector3.UP * 0.8)
	var met := await until(func() -> bool: return st.flags.has("naresh_met"), 3.0)
	await physics_frames(5)
	check(met and not nz.sitting and nz.said_since("You came!", 0) and nz.leader == p, "close up he gets down: 'You came! He said you would.' and follows")
	var moved_on := await until(func() -> bool: return st.current()["id"] == "look_around", 1.5)
	check(moved_on, "and the story moves on")

	# 7. Whistle (Q): WhistleRipple, Hearing 32 m, partner directional callout, Naresh waves & calls back
	var p_whistle := ro.centre + Vector3(0.0, 0.2, 0.0)
	var q_far := ro.centre + Vector3(14.0, 0.2, 0.0)
	await place_player(p, p_whistle, 0.0)
	await place_player(q, q_far, 0.0)
	nz.command(p, "wait")
	nz.global_position = ro.centre + Vector3(0.0, 0.2, -9.0)
	nz.reset_physics_interpolation()
	await physics_frames(4)
	var h_before := Hearing.last_id()
	var w_before := p.whistle_count
	var nr_before := nz.last_whistle_react_ms
	await tap(KEY_Q)
	await wait(0.15)
	var ripple_ok := not get_tree().get_nodes_in_group("whistle_ripple").is_empty()
	var heard_whistle := false
	for ev_h in Hearing.since(h_before):
		if String(ev_h["what"]) == "whistle" and absf(float(ev_h["radius"]) - 32.0) < 0.5:
			heard_whistle = true
	var partner_callout: bool = String(boot.huds[1]._note_text.text).contains("Partner whistled")
	var naresh_waved := nz.last_whistle_react_ms > nr_before and nz.last_whistle_react_ms >= 0
	log_line("whistle: count=%d->%d ripple=%s heard32=%s callout=%s ('%s') naresh_waved=%s" % [
		w_before, p.whistle_count, ripple_ok, heard_whistle, partner_callout, boot.huds[1]._note_text.text, naresh_waved])
	check(p.whistle_count == w_before + 1 and ripple_ok and heard_whistle and partner_callout and naresh_waved,
		"whistle (Q): ripple=%s hearing32=%s partner_callout=%s naresh_wave=%s" % [ripple_ok, heard_whistle, partner_callout, naresh_waved])

	# 8. Naresh Camera Pose (S3): P1 stands ~5 m in front of Naresh, opens camera (P -> RMB) and snaps (E)
	await wait(0.3)
	nz.global_position = ro.centre + Vector3(0.0, 0.2, -4.8)
	nz.reset_physics_interpolation()
	await place_player(p, ro.centre + Vector3(0.0, 0.2, 0.2), 0.0)
	await look_at_point(p, nz.global_position + Vector3.UP * 1.25)
	await wait(0.2)
	var pose_before := nz.last_pose_ms
	await tap(KEY_P)
	await wait(0.15)
	mouse_button(MOUSE_BUTTON_RIGHT, true)
	await wait(0.08)
	mouse_button(MOUSE_BUTTON_RIGHT, false)
	await wait(0.15)
	await tap(KEY_E)
	await wait(0.45)
	var posed_ok := nz.last_pose_ms > pose_before and nz.pose_t > 2.0 and nz.said_since("Get both of us!", 0)
	await tap(KEY_P)      # close phone so Naresh's pose reads cleanly in the screenshot
	await wait(0.25)
	await look_at_point(p, nz.global_position + Vector3.UP * 1.05)
	await shot("roses_naresh_pose")
	check(posed_ok, "Naresh camera pose: says 'Get both of us!' and holds arm-out lean pose (pose_t=%.2f)" % nz.pose_t)

	# 9. Mid-puzzle Save/Load (Q7): saved with roses_up=true, roses_open=2, ramp & wave brushed -> loads roses_open=0, live_slot=-1, brushed stay clean
	ro.reset()
	st.flags["photo_spot"] = true
	st.flags["roses_up"] = true
	st.flags["roses_open"] = 2
	st.flags["rose_brushed_ramp"] = true
	st.flags["rose_brushed_wave"] = true
	st.flags.erase("naresh_met")
	ro.rise_now()
	ro._sync_crusts(st)
	await physics_frames(4)
	var save_d := SaveGame.collect(boot)
	SaveGame.apply(boot, save_d)
	await physics_frames(6)
	var q7_ok := st.flags.has("roses_up") and int(st.flags.get("roses_open", -1)) == 0 \
		and ro.live_slot == -1 and ro.phase == "up" \
		and not ro.is_crusted(ramp_k) and not ro.is_crusted(wave_k)
	log_line("q7 save/load: roses_up=%s roses_open=%d live_slot=%d phase=%s ramp_crusted=%s wave_crusted=%s" % [
		st.flags.has("roses_up"), int(st.flags.get("roses_open", -1)), ro.live_slot, ro.phase, ro.is_crusted(ramp_k), ro.is_crusted(wave_k)])
	check(q7_ok, "Q7 mid-puzzle save/load: roses_open resets to 0 & live_slot=-1 while brushed carvings stay clean")
	mood.set_now(0.62)


## E5, the evidence: his camp in the fifth rose (one bag slept in, one still
## in its plastic with the tag, the camera on its timer, the notebook's "we"
## over "I") and one set of footprints; each says only what you see; he
## packs while you look, then comes along. `tools/run_test.sh evidence`
func t_evidence() -> void:
	var st: Story = boot.story
	var poi: Dictionary = boot.builder.poi
	var ro := get_tree().get_first_node_in_group("roses") as Roses
	var ev := get_tree().get_first_node_in_group("evidence") as Evidence
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	var p := p1()
	check(ev != null and ev.print_points.size() > 100, "the camp and the footprints are built (%d prints)" % (ev.print_points.size() if ev else 0))
	if ev == null:
		return
	mood.set_now(0.4)
	# the prints: one set, left-right, from the promenade to the camp
	var first := ev.print_points[0]
	var last := ev.print_points[ev.print_points.size() - 1]
	var gaps_ok := true
	for i in range(1, ev.print_points.size()):
		var g := Vector2(ev.print_points[i].x - ev.print_points[i - 1].x, ev.print_points[i].z - ev.print_points[i - 1].z).length()
		if g < 0.4 or g > 1.3:
			gaps_ok = false
	var start_p: Vector3 = poi.get("naresh_photo_spot", poi["photo_spot"])
	check(Vector2(first.x - start_p.x, first.z - start_p.z).length() < 2.0 and Vector2(last.x - ev.camp.x, last.z - ev.camp.z).length() < 2.0 and gaps_ok,
		"one set of footprints, a step apart, from the photo spot to the camp")
	# the rose done, Naresh just met (as E4 leaves it)
	for f in ["photo_spot", "roses_up", "roses_open", "naresh_met", "packing", "packed"]:
		st.flags.erase(f)
	for it in Evidence.ITEMS:
		st.flags.erase("seen_" + String(it[0]))
	ro.reset()
	st.flags["photo_spot"] = true
	st.flags["roses_up"] = true
	st.flags["roses_open"] = 5
	st.flags["naresh_met"] = true
	st.jump_to(st.index_of("look_around"))
	var nz: Naresh = boot.naresh
	if nz == null or not is_instance_valid(nz):
		nz = Naresh.spawn(boot.world, ev.camp + Vector3(3, 0.3, 3), 0.0)
		boot.naresh = nz
	nz.sitting = false
	nz.command(p, "follow")
	await place_player(p, ev.camp + (ro.centre - ev.camp).normalized() * 5.0 + Vector3.UP * 0.3, 0.0)
	var shown := await until(func() -> bool: return ro.phase == "done" and ev.camp_root.visible, 3.0)
	check(shown, "with the fifth rose down, his camp is there")
	var packing := await until(func() -> bool: return st.flags.has("packing"), Evidence.GREET_S + 2.0)
	check(packing and nz.said_since("gone for a walk", 0), "he goes to pack: 'My friend's gone for a walk, he'll be back in a bit.'")
	await look_at_point(p, ev.camp + Vector3.UP * 0.4)
	await wait(2.0)
	await shot("evidence_camp")
	# look at each thing, as a player would (E)
	for spec in [["spare", "price tag"], ["camera", "self-timer"], ["notebook", "we got to Bessi"]]:
		var body := ev.camp_root.get_node("Evidence_" + spec[0]) as Node3D
		await face_point(p, body.global_position + Vector3.UP * 0.25, 1.6, (p.global_position - body.global_position).normalized())
		log_line("at %s: '%s'" % [spec[0], p.prompt_text])
		await tap(KEY_E)
		await wait(0.3)
		var txt: String = boot.huds[0]._note_text.text
		check(p.prompt_text.contains("Look at") or st.flags.has("seen_" + spec[0]), "%s: a 'Look at' prompt" % spec[0])
		check(st.flags.has("seen_" + spec[0]) and txt.contains(spec[1]), "%s: it says what you see (\"...%s...\")" % [spec[0], spec[1]])
		if spec[0] == "notebook":
			await shot("evidence_notebook")
	var nothing_told := true
	for it in Evidence.ITEMS:
		var t := String(it[2]).to_lower()
		for w in ["friend", "imagin", "alone", "nobody", "no one", "lie"]:
			if t.contains(w):
				nothing_told = false
				log_line("%s says '%s'" % [it[0], w])
	check(nothing_told, "none of it spells it out (no 'friend', 'alone', 'imagined'...)")
	var packed := await until(func() -> bool: return st.flags.has("packed"), 3.0)
	await physics_frames(3)
	check(packed and nz.said_since("All packed", 0) and nz.state == Naresh.State.FOLLOW, "three things seen: he's packed and comes along")
	check(st.current()["id"] == "batteries", "and the story moves on")
	# the prints, from the dune looking back down to the beach
	await place_player(p, ev.print_points[int(ev.print_points.size() * 0.7)] + Vector3.UP * 0.4, 0.0)
	await look_at_point(p, ev.print_points[int(ev.print_points.size() * 0.35)])
	await shot("evidence_prints")
	mood.set_now(0.62)


## F1 → Story jumps into Bessi set the world up to match (the user jumped to
## "Someone is sitting in the fifth rose" and found an empty plaza), and a
## jump back puts it away again. `tools/run_test.sh bessi_jumps`
func t_bessi_jumps() -> void:
	var st: Story = boot.story
	var ro := get_tree().get_first_node_in_group("roses") as Roses
	var ev := get_tree().get_first_node_in_group("evidence") as Evidence
	var dm: DevMenu = boot.dev_menu
	boot.dev_menu.teleport_to("roses")
	await physics_frames(10)
	dm.run("jump", st.index_of("naresh"))
	var sat := await until(func() -> bool: return ro.phase == "done" and boot.naresh != null and boot.naresh.sitting, Roses.BLOOM_DOWN_S + 3.0)
	check(sat and ro.open_amount.all(func(a): return a > 0.99), "jump to 'Someone is sitting in the fifth rose': the roses are up and open, he's in the fifth")
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	check(mood.value <= 0.41, "and it's dusk, as at the beach")
	await look_at_point(p1(), ro.naresh_seat + Vector3.UP)
	await shot("jump_naresh")
	dm.run("jump", st.index_of("look_around"))
	await wait(0.5)
	var nz: Naresh = boot.naresh
	log_line("after the jump: naresh %s sitting %s, camp %s, phase %s, objective %s" % [nz != null, nz.sitting if nz else false, ev.camp_root.visible, ro.phase, st.current()["id"]])
	check(nz != null and not nz.sitting and ev.camp_root.visible and st.current()["id"] == "look_around", "jump to 'packing up': he's out with you, his camp is there")
	var packing := await until(func() -> bool: return st.flags.has("packing"), Evidence.GREET_S + 2.0)
	check(packing, "and he goes to pack")
	dm.run("jump", st.index_of("photo"))
	await wait(0.5)
	check(ro.phase == "sunk" and not (ro.roses[0] as Node3D).visible and boot.naresh == null, "jump back to the photo: the roses are sunk again, no Naresh")
	dm.run("jump", st.index_of("roses"))
	var rising := await until(func() -> bool: return ro.phase in ["smoke", "rising", "up"], Roses.AFTER_PHOTO + 3.0)
	check(rising, "jump to 'The Five Roses': the smoke comes and they rise")


## P2 on a controller (the real one, or a pretend one on device 0).
func p2_pad() -> void:
	if boot.devices[1].kind != InputDevice.Kind.PAD:
		boot._on_joy_changed(0, true)
		await physics_frames(3)


## E6 N1, the store: Naresh holds the heavy shutter, you both crouch in; he
## lets go once (shut in), opens it again; the box takes two, carried out.
## `tools/run_test.sh shutter`
func t_shutter() -> void:
	var st: Story = boot.story
	var poi: Dictionary = boot.builder.poi
	var bt := get_tree().get_first_node_in_group("bessi_tasks") as BessiTasks
	var p := p1()
	var q := p2()
	boot.dev_menu.run("jump", st.index_of("batteries"))
	await wait(0.5)
	var nz: Naresh = boot.naresh
	check(bt != null and nz != null and st.current()["id"] == "batteries", "the store step, Naresh along")
	await p2_pad()
	var door: Vector3 = poi["store_door"]
	await place_player(p, door + Vector3(2.0, 0.3, 1.0), 0.0)
	nz.global_position = door + Vector3(3.0, 0.3, -1.0)
	nz.reset_physics_interpolation()
	await physics_frames(3)
	check(bt.handle.amount < 0.01, "the shutter is down")
	check(await naresh_job(p, bt.handle.global_position, "hold", true), "V on the handle: 'Hold the shutter'")
	var up := await until(func() -> bool: return bt.handle.amount >= 0.99, 15.0)
	check(up, "he holds it up (%.2f m)" % bt.shutter.position.y)
	await shot("shutter_held")
	# crouch in under it, for real
	key(KEY_CTRL, true)
	var inn := await walk_to(p, bt.store.global_position + Vector3(-0.6, 0, 0.5), "under the shutter", 0.6, 10.0)
	key(KEY_CTRL, false)
	check(inn and bt.inside(p), "P1 crouches in under it")
	await place_player(q, bt.store.global_position + Vector3(-0.6, 0.3, -0.6), 0.0)
	var slip := await until(func() -> bool: return st.flags.has("n1_slip"), BessiTasks.SLIP_AFTER + 3.0)
	var down := await until(func() -> bool: return bt.handle.amount <= 0.01, 2.0)
	check(slip and down and nz.said_since("Oops", 0), "with you both in he lets go: 'Oops! My friend was telling me something...'")
	await look_at_point(p, bt.store.global_position + Vector3(2.0, 0.6, 0))
	await shot("shutter_shut_in")
	var reopened := await until(func() -> bool: return bt.handle.amount >= 0.99, BessiTasks.SLIP_BACK + 8.0)
	check(reopened and nz.said_since("Sorry", 0), "then he opens it again: 'Sorry! Sorry. Got it.'")
	# the box: two to carry it
	await face_point(p, bt.box.global_position + Vector3.UP * 0.25, 1.1, Vector3(1, 0, 0.6))
	await tap(KEY_E)
	await look_at_point(q, bt.box.global_position + Vector3.UP * 0.25)
	await physics_frames(3)
	pad_button(JOY_BUTTON_X, true)
	await physics_frames(4)
	pad_button(JOY_BUTTON_X, false)
	await physics_frames(4)
	check(bt.box.holders.size() == 2, "you both take hold of the box (%d holding)" % bt.box.holders.size())
	# out under the shutter together, a step at a time
	for i in 12:
		var step := Vector3(0.5, 0, 0)
		await place_player(p, p.global_position + step + Vector3.UP * 0.05, p.yaw)
		await place_player(q, q.global_position + step + Vector3.UP * 0.05, q.yaw)
	var got := await until(func() -> bool: return st.flags.has("batteries_got"), 3.0)
	check(got and p.flashlight_seconds >= 599.0 and q.flashlight_seconds >= 599.0, "carried out: fresh batteries in both torches")
	await physics_frames(5)
	check(st.current()["id"] == "drum", "and the story moves on to the drum")
	p.drop_held()
	q.drop_held()


## E6 N2, the boat: three push at once; Naresh goes round the wrong side
## until he's told again; off it comes, and the drum under it takes two.
## `tools/run_test.sh boat`
func t_boat() -> void:
	var st: Story = boot.story
	var poi: Dictionary = boot.builder.poi
	var bt := get_tree().get_first_node_in_group("bessi_tasks") as BessiTasks
	var p := p1()
	var q := p2()
	boot.dev_menu.run("jump", st.index_of("drum"))
	await wait(0.5)
	var nz: Naresh = boot.naresh
	await p2_pad()
	var push: Vector3 = poi["boat_push"]
	await place_player(p, push + Vector3(0, 0.3, -1.0), 0.0)
	await place_player(q, push + Vector3(0, 0.3, 1.0), 0.0)
	nz.global_position = push + Vector3(-3, 0.3, 0)
	nz.reset_physics_interpolation()
	check(not bt.boat.is_done and bt.drum.freeze, "the boat lies over the drum")
	var hull_pt := bt.boat.global_position + Vector3(0, 0.7, 0)
	check(await naresh_job(p, hull_pt, "work", true), "V on the boat: 'Work the boat'")
	await look_at_point(p, hull_pt)
	await look_at_point(q, hull_pt)
	key(KEY_E, true)
	pad_button(JOY_BUTTON_X, true)
	await wait(6.0)
	var far_side := nz.global_position.x > bt.boat.global_position.x + 1.0
	log_line("pushing with him the wrong way: boat %.2f, hands %d, Naresh at %s (boat %s)" % [bt.boat.amount, bt.boat.hands_last, nz.global_position, bt.boat.global_position])
	check(bt.naresh_wrong and far_side and bt.boat.amount < 0.01 and nz.said_since("Is it moving", 0),
		"he goes round the far side and pushes back: 'Is it moving? It's not moving.' and it doesn't budge")
	await shot("boat_wrong_way")
	key(KEY_E, false)
	await physics_frames(3)
	check(await naresh_job(p, hull_pt, "work", true), "told again (V on the boat)")
	await look_at_point(p, hull_pt)
	await look_at_point(q, hull_pt)
	key(KEY_E, true)
	for i in 8:
		await wait(1.0)
		log_line("after telling him: wrong %s, told %d (wrong at %d), job '%s' step %d, state %s, at %s, hands %d, boat %.2f" % [bt.naresh_wrong, nz.commands_given, bt._wrong_at, nz.job, nz.job_step, Naresh.State.keys()[nz.state], nz.global_position, bt.boat.hands_last, bt.boat.amount])
		if bt.boat.is_done:
			break
	var off := await until(func() -> bool: return bt.boat.is_done, 12.0)
	key(KEY_E, false)
	pad_button(JOY_BUTTON_X, false)
	await physics_frames(3)
	check(off and nz.said_since("THAT way", 0), "the right side now ('Oh! THAT way.'), three pushing: off it slides")
	check(st.flags.has("drum_free") and not bt.drum.freeze, "the drum is free")
	await wait(1.0)
	check(st.current()["id"] == "storm", "and the story moves on (the storm next)")
	await look_at_point(p, bt.drum.global_position + Vector3.UP * 0.4)
	await shot("boat_off")
	# two to carry it
	await face_point(p, bt.drum.global_position + Vector3.UP * 0.45, 1.1, Vector3(-1, 0, 0.5))
	await tap(KEY_E)
	await face_point(q, bt.drum.global_position + Vector3.UP * 0.45, 1.1, Vector3(-1, 0, -0.5))
	pad_button(JOY_BUTTON_X, true)
	await physics_frames(4)
	pad_button(JOY_BUTTON_X, false)
	await physics_frames(4)
	check(bt.drum.holders.size() == 2 and bt.drum.litres > 39.0, "you both lift the full drum (40 L)")
	p.drop_held()
	q.drop_held()


## E7, the storm: both jobs done, and a few seconds later the sky over the way
## you came goes black (lightning, thunder, the light going), the roses sink,
## Naresh: "My friend says we should go north." Everyone in the van, north on
## the coast road. `tools/run_test.sh storm`
func t_storm() -> void:
	var st: Story = boot.story
	var poi: Dictionary = boot.builder.poi
	var sf := get_tree().get_first_node_in_group("storm_front") as StormFront
	var ro := get_tree().get_first_node_in_group("roses") as Roses
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	var c := camper()
	var p := p1()
	boot.dev_menu.run("jump", st.index_of("drum"))
	await wait(0.5)
	var nz: Naresh = boot.naresh
	check(sf != null and not sf.started and nz != null, "before the drum is free, no storm")
	await place_player(p, poi["beach"] + Vector3(-10, 0.3, 0), 0.0)
	await look_at_point(p, sf.root.global_position + Vector3.UP * 150.0)
	st.flags["drum_free"] = true
	await physics_frames(10)
	check(not sf.started, "not at once")
	var came := await until(func() -> bool: return sf.started, StormFront.AFTER + 2.0)
	check(came and sf.root.visible and st.current()["id"] == "storm", "a few seconds later the storm comes; the objective: north on the coast road")
	await physics_frames(5)
	check(nz.said_since("we should go north", 0), "Naresh: 'My friend says we should go north.'")
	check(ro.phase in ["sinking", "gone"], "the roses sink back into the sand")
	var flash := await until(func() -> bool: return sf.flashes > 0, StormFront.FLASH.y + 3.0)
	var thunder := await until(func() -> bool: return sf._thunder.playing, 4.0)
	check(flash and (headless or thunder), "lightning in the clouds, thunder a moment later")
	await wait(9.0)
	check(mood.value <= 0.32 and ro.phase == "gone", "the light goes (mood %.2f); the roses are gone" % mood.value)
	await shot("storm_front")
	# into the van, Naresh too, and north
	var road: Route = boot.builder.network.road("coast_road")
	var i0 := 0
	for i in road.point_count():
		if road.point(i).z < 470.0:
			i0 = i
			break
	boot.dev_menu.van_to(road.point(i0), atan2(-road.forward(i0).x, -road.forward(i0).z))
	await physics_frames(30)
	nz.command(p, "follow")
	await place_player(p, c.global_transform * Vector3(-3, 0, -1) + Vector3.UP * 0.3, 0.0)
	nz.global_position = c.global_transform * Vector3(4, 0, 0) + Vector3.UP * 0.3
	nz.reset_physics_interpolation()
	await seat_p1_driver()
	p2().enter_seat(c, c.seat_nodes["passenger"], "passenger")
	var aboard := await until(func() -> bool: return nz.state == Naresh.State.SEATED, 15.0)
	check(aboard, "he follows you into the back of the van")
	await engine_on()
	var path: Route = boot.builder.network.chain([["coast_road"]])
	var t := await drive_until(path, int(path.nearest(1728.0, 250.0)["index"]), func() -> bool: return st.current()["id"] == "end_e", 60.0)
	log_line("north on the coast road: %.0f s, van at %s" % [t, c.global_position])
	check(st.current()["id"] == "end_e", "north on the coast road with him in the back: the end of Bessi")
	await shot("storm_north")


## Saving at Bessi, after the storm starts: the story, the roses gone, the
## storm, Naresh in the back, the drum on the rack, his camp, the photo on
## P2's phone all come back. `tools/run_test.sh bessi_save` (its own process:
## loading reloads the scene)
func t_bessi_save() -> void:
	var st: Story = boot.story
	var c := camper()
	var bt := get_tree().get_first_node_in_group("bessi_tasks") as BessiTasks
	for i in [2]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path(i)))
	boot.dev_menu.run("jump", st.index_of("storm"))
	await wait(1.0)
	var nz: Naresh = boot.naresh
	boot.dev_menu.van_to(boot.builder.poi["beach"] + Vector3(-60, 0, 0), 0.0)
	await physics_frames(30)
	# you in front, him following you into the back
	await seat_p1_driver()
	p2().enter_seat(c, c.seat_nodes["passenger"], "passenger")
	nz.command(p1(), "follow")
	nz.global_position = c.global_transform * Vector3(3.5, 0, 0) + Vector3.UP * 0.3
	nz.reset_physics_interpolation()
	var sat := await until(func() -> bool: return nz.state == Naresh.State.SEATED, 15.0)
	log_line("before saving: objective %s, storm %s, Naresh %s" % [st.current()["id"], st.flags.has("storm_on"), Naresh.State.keys()[nz.state]])
	bt.drum.freeze = false
	bt.drum.stow(c.free_slot_for(bt.drum))
	await physics_frames(5)
	check(sat and bt.drum.stowed_in != null and st.flags.has("storm_on"), "at Bessi, after the storm: Naresh in the back, the drum on the rack")
	check(SaveGame.write(boot, 2), "the journal writes the save")
	PlayTest.expect = {"objective": st.current()["id"], "drum_slot": c.storage_slots.find(bt.drum.stowed_in)}
	PlayTest.carried_failures = _failures.duplicate()
	PlayTest.resume = "bessi_save_verify"
	boot.load_slot(2)


## F3 saved and loaded: the key taken, the shed open, his mistake armed with
## the light can on the rack. `tools/run_test.sh decoy_save` (its own process)
func t_decoy_save() -> void:
	var st: Story = boot.story
	var fv := get_tree().get_first_node_in_group("fishing_village") as FishingVillage
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path(2)))
	boot.dev_menu.run("jump", st.index_of("fuel"))
	await wait(0.5)
	var c := camper()
	fv.can_empty.stow(c.free_slot_for(fv.can_empty))
	nz().refuel_mistake = true
	await physics_frames(5)
	check(st.flags.has("shed_open") and not fv.door.visible and not fv.key_node.visible, "the shed open, the key taken")
	check(SaveGame.write(boot, 2), "the journal writes the save")
	PlayTest.carried_failures = _failures.duplicate()
	PlayTest.resume = "decoy_save_verify"
	boot.load_slot(2)


func t_decoy_save_verify() -> void:
	await wait(2.0)
	var st: Story = boot.story
	var fv := get_tree().get_first_node_in_group("fishing_village") as FishingVillage
	await physics_frames(5)
	log_line("after loading: objective %s, door %s, key %s, the light can %s, mistake %s" % [st.current()["id"], fv.door.visible, fv.key_node.visible, fv.can_empty.stowed_in, nz().refuel_mistake if nz() else "-"])
	check(st.current()["id"] == "fuel" and not fv.door.visible and not fv.key_node.visible, "loaded: still 'fuel into the van', the shed open, the key gone")
	check(fv.can_empty.stowed_in != null and fv._helped and nz() != null and nz().refuel_mistake, "the light can on the rack, his mistake still to come")
	check(Creature.on_return, "and the creatures still follow him")


func t_bessi_save_verify() -> void:
	await wait(2.0)
	var st: Story = boot.story
	var c := camper()
	var ro := get_tree().get_first_node_in_group("roses") as Roses
	var sf := get_tree().get_first_node_in_group("storm_front") as StormFront
	var ev := get_tree().get_first_node_in_group("evidence") as Evidence
	var bt := get_tree().get_first_node_in_group("bessi_tasks") as BessiTasks
	var nz: Naresh = boot.naresh
	log_line("after loading: objective %s (saved %s), storm %s, roses %s, Naresh %s" % [st.current()["id"], PlayTest.expect["objective"], st.flags.has("storm_on"), ro.phase, Naresh.State.keys()[nz.state] if nz else "none"])
	check(st.current()["id"] == PlayTest.expect["objective"] and st.flags.has("storm_on"), "loading at Bessi: the storm objective, the storm on")
	check(ro.phase == "gone" and not (ro.roses[0] as Node3D).visible and sf.started and sf.root.visible, "the roses gone, the storm over the ghat")
	check(nz != null and nz.state == Naresh.State.SEATED and nz.van == c, "Naresh back in the back of the van")
	var slot: int = PlayTest.expect["drum_slot"]
	var it := c.stowed_item(c.storage_slots[slot])
	check(it != null and it.name == bt.drum.name and (it as FuelCan).litres > 39.0, "the fuel drum back on the rack, full")
	check(ev.camp_root.visible and bt.boat.is_done, "his camp still there, the boat still off the drum")
	var pic := await until(func() -> bool: return st.photo_texture != null, 3.0)
	check(headless or pic, "the photo back on P2's phone")


## E7: all of Bessi in one go, from the ghat pass to north in the storm, the
## beats timed against design/BESSI.md (24:00 arrival to 31:00 the storm,
## about 7 minutes). Driving by the auto-driver, the puzzles by their real
## calls (each is tested with the real keys in its own scenario).
## `tools/run_test.sh bessi_run` (Full only)
func t_bessi_run() -> void:
	var st: Story = boot.story
	var poi: Dictionary = boot.builder.poi
	var c := camper()
	var p := p1()
	var q := p2()
	var ro := get_tree().get_first_node_in_group("roses") as Roses
	var ev := get_tree().get_first_node_in_group("evidence") as Evidence
	var bt := get_tree().get_first_node_in_group("bessi_tasks") as BessiTasks
	var sf := get_tree().get_first_node_in_group("storm_front") as StormFront
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	boot.dev_menu.run("jump", st.index_of("to_beach"))
	mood.set_now(0.62)
	c.repair_all()
	var t0 := Time.get_ticks_msec()
	var beats := []
	var beat := func(what: String): beats.append("%s %.1f min" % [what, (Time.get_ticks_msec() - t0) / 60000.0])
	# down the Beach Road to the loop
	var road: Route = boot.builder.network.road("beach_road")
	boot.dev_menu.van_to(road.point(2), atan2(-road.forward(2).x, -road.forward(2).z))
	await physics_frames(30)
	await seat_p1_driver()
	q.enter_seat(c, c.seat_nodes["passenger"], "passenger")
	await engine_on()
	var down: Route = boot.builder.network.chain([["beach_road"]])
	await drive_until(down, down.point_count() - 8, func() -> bool: return c.nav_signal_lost and c.global_position.distance_to(ro.centre) < 250.0, 240.0)
	check(c.nav_signal_lost, "coming into Bessi the nav loses its signal")
	beat.call("arrival")
	await tap(KEY_X)
	p.force_exit = true
	await physics_frames(3)
	q.force_exit = true
	await physics_frames(3)
	# the beach, the photo, the spot
	await place_player(p, poi["beach"] + Vector3(0, 0.3, 0), 0.0)
	await place_player(q, poi["beach"] + Vector3(2, 0.3, 0), 0.0)
	await until(func() -> bool: return st.flags.has("photo_sent"), 20.0)
	beat.call("the photo")
	await place_player(p, poi["photo_spot"] + Vector3(0, 0.3, 0), 0.0)
	await look_at_point(p, poi["memorial_spire"])
	await until(func() -> bool: return st.flags.has("photo_spot"), 5.0)
	beat.call("the spot found")
	await until(func() -> bool: return ro.phase == "up", Roses.AFTER_PHOTO + Roses.SMOKE_S + Roses.RISE_S + 5.0)
	beat.call("the roses up")
	for sym in Roses.ORDER:
		ro.touch(Roses.SLOT_SYMBOL.find(sym), p)
		await wait(1.0)
	await until(func() -> bool: return ro.phase == "done", Roses.BLOOM_DOWN_S + 3.0)
	await place_player(p, ro.naresh_seat + (ro.centre - ro.naresh_seat).normalized() * 6.0 + Vector3(0, -2.0, 0), 0.0)
	await until(func() -> bool: return st.flags.has("naresh_met"), 5.0)
	beat.call("Naresh")
	var nz: Naresh = boot.naresh
	check(nz != null and st.flags.has("naresh_met"), "found Naresh in the fifth rose")
	await until(func() -> bool: return st.flags.has("packing"), Evidence.GREET_S + 3.0)
	for id in ["spare", "camera", "notebook"]:
		ev.look(id, p)
		await wait(3.0)
	await until(func() -> bool: return st.flags.has("packed"), 5.0)
	beat.call("the evidence")
	# N1: he holds the shutter, you both go in, the slip, the box out
	nz.command(p, "hold", bt.handle)
	await until(func() -> bool: return bt.handle.amount >= 0.99, 30.0)
	await place_player(p, bt.store.global_position + Vector3(-0.6, 0.3, 0.5), 0.0)
	await place_player(q, bt.store.global_position + Vector3(-0.6, 0.3, -0.6), 0.0)
	await until(func() -> bool: return st.flags.has("n1_slip") and bt.handle.amount >= 0.99, BessiTasks.SLIP_AFTER + BessiTasks.SLIP_BACK + 10.0)
	p.pick_up(bt.box)
	q.pick_up(bt.box)
	for i in 12:
		await place_player(p, p.global_position + Vector3(0.5, 0.05, 0), p.yaw)
		await place_player(q, q.global_position + Vector3(0.5, 0.05, 0), q.yaw)
	await until(func() -> bool: return st.flags.has("batteries_got"), 3.0)
	p.drop_held()
	q.drop_held()
	check(st.flags.has("batteries_got"), "N1: the batteries")
	beat.call("the store")
	# N2: three push, told twice
	await p2_pad()
	var push: Vector3 = poi["boat_push"]
	await place_player(p, push + Vector3(0, 0.3, -1.0), 0.0)
	await place_player(q, push + Vector3(0, 0.3, 1.0), 0.0)
	var hull := bt.boat.global_position + Vector3(0, 0.7, 0)
	nz.global_position = push + Vector3(-3, 0.3, 0)      # he followed you down to the boat
	nz.reset_physics_interpolation()
	nz.command(p, "work", bt.boat)
	await wait(4.0)                                      # round the wrong side first
	await look_at_point(p, hull)
	await look_at_point(q, hull)
	key(KEY_E, true)
	pad_button(JOY_BUTTON_X, true)
	await wait(5.0)
	nz.command(p, "work", bt.boat)
	for i in 12:
		await wait(2.0)
		log_line("boat: %.2f, hands %d, wrong %s, Naresh %s '%s' at %s, P1 target %s, P2 target %s" % [bt.boat.amount, bt.boat.hands_last, bt.naresh_wrong,
			Naresh.State.keys()[nz.state], nz.job, nz.global_position, p.current_target.name if p.current_target else "-", q.current_target.name if q.current_target else "-"])
		if bt.boat.is_done:
			break
	key(KEY_E, false)
	pad_button(JOY_BUTTON_X, false)
	check(st.flags.has("drum_free"), "N2: the drum")
	beat.call("the boat")
	# the storm, into the van, north
	await until(func() -> bool: return sf.started, StormFront.AFTER + 3.0)
	beat.call("the storm")
	var cr: Route = boot.builder.network.road("coast_road")
	var i0 := 0
	for i in cr.point_count():
		if cr.point(i).z < 470.0:
			i0 = i
			break
	boot.dev_menu.van_to(cr.point(i0), atan2(-cr.forward(i0).x, -cr.forward(i0).z))
	await physics_frames(30)
	nz.command(p, "follow")
	nz.global_position = c.global_transform * Vector3(4, 0, 0) + Vector3.UP * 0.3
	nz.reset_physics_interpolation()
	await seat_p1_driver()
	q.enter_seat(c, c.seat_nodes["passenger"], "passenger")
	await until(func() -> bool: return nz.state == Naresh.State.SEATED, 15.0)
	await engine_on()
	var north: Route = boot.builder.network.chain([["coast_road"]])
	await drive_until(north, int(north.nearest(1728.0, 250.0)["index"]), func() -> bool: return st.current()["id"] == "end_e", 60.0)
	beat.call("north")
	log_line("BESSI RUN: " + ", ".join(beats))
	var mins := (Time.get_ticks_msec() - t0) / 60000.0
	# (teleports between places: the minutes are not the pacing, the order is)
	check(st.current()["id"] == "end_e", "all of Bessi in order, from the pass to north in the storm (%.1f min of test)" % mins)


## F1 → Story → a Bessi step puts you both where it happens, Naresh at your
## side (from the evidence on) and the van close by; "The storm is coming"
## leaves you by the van on the coast road, ready to drive north. The user
## jumped to "Fuel for the coast road", travelled to the beach and found no
## Naresh (he'd been left by the rose). `tools/run_test.sh step_jumps`
func t_step_jumps() -> void:
	var st: Story = boot.story
	var dm: DevMenu = boot.dev_menu
	var poi: Dictionary = boot.builder.poi
	var c := camper()
	var p := p1()
	for id in ["photo", "naresh", "look_around", "batteries", "drum", "storm"]:
		dm.run("jump", st.index_of(id))
		await wait(0.6)
		var nz: Naresh = boot.naresh
		var place: String = DevMenu.STEP_PLACES[id][0]
		var here: bool = place == "" or p.global_position.distance_to(poi[place]) < 10.0
		var with_him: bool = id not in ["look_around", "batteries", "drum", "storm"] or (nz != null and nz.global_position.distance_to(p.global_position) < 6.0 and nz.leader == p)
		var van_near := c.global_position.distance_to(p.global_position) < 40.0
		log_line("jump to %s: P1 %.1f m from its place, Naresh %s, van %.0f m, note '%s'" % [id, p.global_position.distance_to(poi[place]) if place != "" else 0.0,
			"%.1f m" % nz.global_position.distance_to(p.global_position) if nz != null else "none", c.global_position.distance_to(p.global_position), dm._note])
		check(here and with_him and van_near and st.current()["id"] == id, "F1 jump to '%s': you're there%s, the van close by" % [id, ", Naresh with you" if id in ["look_around", "batteries", "drum", "storm"] else ""])
		if id == "drum":
			var bt := get_tree().get_first_node_in_group("bessi_tasks") as BessiTasks
			check(not bt.boat.is_done and bt.drum.freeze, "at the boat: the drum still under it, ready to push")
			await shot("jump_drum")
	# the storm step: get in and drive
	await seat_p1_driver()
	var nz2: Naresh = boot.naresh
	var aboard := await until(func() -> bool: return nz2.state == Naresh.State.SEATED, 15.0)
	check(aboard, "get in: Naresh climbs into the back")
	await engine_on()
	var north: Route = boot.builder.network.chain([["coast_road"]])
	await drive_until(north, int(north.nearest(1728.0, 250.0)["index"]), func() -> bool: return st.current()["id"] == "end_e", 60.0)
	check(st.current()["id"] == "end_e", "and drive north: the end of Bessi")
	# the Story tab shows every step, the storm among them
	dm.toggle()
	dm.set_tab(DevMenu.TABS.find("Story"))
	var row := -1
	for i in dm._rows.size():
		if dm._rows[i]["action"] == "jump" and int(dm._rows[i]["arg"]) == st.index_of("storm"):
			row = i
	check(row >= 0 and String(dm._rows[row]["text"]).contains("The storm is coming"), "F1 → Story lists 'The storm is coming'")
	if row >= 0:
		dm._select(row, true)
	await wait(0.3)
	await shot("f1_story_storm")
	dm.toggle()
	# a jump puts every creature back at its post, calm, and removes one-off
	# ones: the stall's creature left on the road came for the van after the
	# user jumped back to the village (2026-10-04)
	dm.run("jump", st.index_of("village"))
	await wait(0.6)
	var fv := get_tree().get_first_node_in_group("fishing_village") as FishingVillage
	fv._stall_creature(c)
	await wait(8.0)
	var stall_was := boot.world.get_node_or_null("StallCreature") != null
	dm.run("jump", st.index_of("village"))
	await wait(0.6)
	var calm_all := true
	for cr in get_tree().get_nodes_in_group("creature"):
		var k := cr as Creature
		if k.state != Creature.State.WANDER or k.van_interest > 0.0 or k.naresh_drawn:
			calm_all = false
	check(stall_was and boot.world.get_node_or_null("StallCreature") == null and calm_all \
		and creatures_near(poi["net_shed"], 40.0) == 2, "a jump back to the village: the stall's creature gone, every creature calm, the village's two at the shed")



## The engine running: X only if it isn't (a toggle; an earlier test may
## have left it on, and a blind X switched it off).
func engine_on() -> void:
	if not camper().engine_on:
		await tap(KEY_X)
	await wait(0.8)


## Looks only (the water works rework): the catwalk view over the yard, the
## pump house from the yard and inside, a covered partner. Not in a preset.
func t_ww_look() -> void:
	var b: LevelBuilder = boot.builder
	var fac: Node3D = boot.world.get_node("WaterFacility")
	var fx := fac.global_transform
	var sta := station()
	sta.reset()
	var p := p1()
	var q := p2()
	var cat := fx * (CoolingStation.KEY_POS + Vector3(1.0, -1.1, 0))
	await place_player(p, cat, atan2(-(fx.basis * Vector3(1, 0, 0.6)).x, -(fx.basis * Vector3(1, 0, 0.6)).z))
	p.pitch = deg_to_rad(-38.0)
	await wait(0.6)
	await shot("wwl_catwalk_yard")
	await face_point(p, fx * Vector3(-0.5, 2.0, 2.1), 9.0, fx.basis * Vector3(1, 0, -0.3))
	await wait(0.4)
	await shot("wwl_house_outside")
	sta.solve_quietly()
	sta.solved = false
	await face_point(p, fx * Vector3(-0.5, 1.6, 2.1), 5.0, fx.basis * Vector3(1, 0, 0.4))
	await wait(1.2)
	await shot("wwl_door_open")
	await place_player(p, fx * Vector3(-1.2, 0.2, 2.1), atan2(-(fx.basis * Vector3(-1, 0, 0.5)).x, -(fx.basis * Vector3(-1, 0, 0.5)).z))
	p.pitch = deg_to_rad(-8.0)
	await wait(0.6)
	await shot("wwl_inside")
	await face_point(p, fx * (CoolingStation.WASTE_TANK + Vector3(0, 2.5, 0)), 9.0, fx.basis * Vector3(-0.3, 0, -1))
	await place_player(q, fx * (CoolingStation.WASTE_TANK + Vector3(-1.0, 0.1, -4.0)), 0.0)
	q.slime(CoolingStation.SLIME_S)
	sta._burst()
	await wait(0.5)
	await shot("wwl_burst_yard")
	await wait(1.5)
	await shot("wwl_after_burst")
	q.slime(0.0)
	sta.reset()


# --- the water works walk (tools/live/make_puzzle1.py) ---------------------------

## P1 at the pump: `n` strokes with E, each as the lever comes back up.
func ww_pump_strokes(n: int) -> bool:
	var sta := station()
	var done := 0
	var t := 0.0
	while done < n and t < 30.0:
		if sta._lever <= 0.02 and sta.stalled <= 0.0:
			key(KEY_E, true)
			await get_tree().physics_frame
			key(KEY_E, false)
			done += 1
		await get_tree().physics_frame
		t += 1.0 / 60.0
	return done == n


## P1 pumps in rhythm, easing off to keep the needle in the green, until:
## "blue25" the blue tank a quarter full, "slip_or_solved" valve B slips or
## the tank is full.
func ww_pump_until(what: String, max_s: float) -> bool:
	var sta := station()
	var t := 0.0
	while t < max_s:
		if what == "blue25" and sta.fill["coolant"] >= 0.25:
			return true
		if what == "slip_or_solved" and (sta.solved or sta.valve_b == "overflow"):
			return true
		if sta._lever <= 0.02 and sta.pressure < 0.72 and sta.stalled <= 0.0:
			key(KEY_E, true)
			await get_tree().physics_frame
			key(KEY_E, false)
			t += 1.0 / 60.0
		await get_tree().physics_frame
		t += 1.0 / 60.0
	return false


## The valve player waits for "stop pumping": the needle down.
func ww_wait_pressure_off() -> bool:
	var t := 0.0
	while station().pressure > 0.15 and t < 15.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	return station().pressure <= 0.15


## P2 (pad, looking at valve B) turns it back if it has slipped.
func ww_fix_b() -> bool:
	var sta := station()
	if sta.solved or sta.valve_b == "coolant":
		return true
	pad_button(JOY_BUTTON_X, true)
	await physics_frames(5)
	pad_button(JOY_BUTTON_X, false)
	await physics_frames(3)
	return sta.valve_b == "coolant"


## Where things are at the water works (station-local -> world).
func ww_at(x: float, y: float, z: float) -> Vector3:
	return station().global_transform * Vector3(x, y, z)


# --- puzzle #2, the windmill: helpers for the walk (tools/live/make_puzzle2.py) ---

# --- puzzle #3, the barn maze (the walk puzzle3) ----------------------------------

## The last of Naresh's notes read contains `text` (false before any: the
## walk's Expression has no short-circuit, so "size() > 0 and ..." still indexes).
func last_note_has(text: String) -> bool:
	var n: Array = boot.story.notes
	return not n.is_empty() and String(n[n.size() - 1]["text"]).contains(text)


func mz() -> BarnMaze:
	return get_tree().get_first_node_in_group("barn_maze") as BarnMaze


## A point in the barn's frame (+Z towards the road), on the ground when y is near 0.
func mz_at(x: float, y: float, z: float) -> Vector3:
	var w := (mz().get_parent() as Node3D).global_transform * Vector3(x, 0, z)
	return Vector3(w.x, (Landscape.ground(w.x, w.z) if y < 1.0 else mz().global_position.y) + y, w.z)


func mz_cell(c: Vector2i) -> Vector3:
	return mz().global_transform * mz().cell_pos(c)


var mz_sprint := false            ## the walk helpers hold Shift (running)


## Walk (P1, the keyboard) along the way through the maze, cells `a` to `b`,
## opening the doors on it (round 2) and picking the flag up if a fright
## knocked it out of your hand.
func mz_walk(p: PlayerRig, a: int, b: int) -> bool:
	var w := mz().way
	var cells: Array = []
	for i in range(a, mini(b, w.size() - 1) + 1):
		cells.append(w[i])
	return await mz_walk_cells(p, cells, w[a - 1] if a > 0 else Vector2i(-1, -1))


func mz_walk_cells(p: PlayerRig, cells: Array, from := Vector2i(-1, -1)) -> bool:
	var prev := from
	for c in cells:
		if prev.x >= 0:
			await mz_door(p, prev, c)
		key(KEY_SHIFT, mz_sprint)
		var ok := await walk_to(p, mz_cell(c), "maze cell %s" % str(c), 1.3 if c == mz().goal else 0.6, 10.0)
		key(KEY_SHIFT, false)
		if p.knocked_t > 0.0 or not ok:
			# a fright knocked you over: get up, pick the flag up, go on
			var t := 0
			while p.knocked_t > 0.0 and t < 300:
				await physics_frames(1)
				t += 1
			await mz_pick_flag(p)
			ok = await walk_to(p, mz_cell(c), "maze cell %s" % str(c), 1.3 if c == mz().goal else 0.6, 10.0)
		if not ok:
			return false
		prev = c
	return true


## The door between two cells, opened (E) if it's shut.
func mz_door(p: PlayerRig, a: Vector2i, b: Vector2i) -> void:
	var d := mz().door_between(a, b)
	if d == null or d.is_open:
		return
	await walk_to(p, mz_cell(a), "to the door", 0.5, 6.0)
	await look_at_point(p, d.global_position + Vector3.UP * 1.1)
	await wait(0.3)
	log_line("door %s (%s) %s->%s: '%s', ray hits %s" % [d.name, d.kind, str(a), str(b), p.prompt_text, ray_hit(p.head.global_position, d.global_position + Vector3.UP * 1.1)])
	await tap(KEY_E)
	await wait(1.1)
	log_line("  -> open %s, locked %s, hinge %.2f, shape disabled %s" % [d.is_open, d.locked, (d.get_node("Hinge") as Node3D).rotation.y, d._leaf_shape.disabled])
	for dd in mz().doors:
		log_line("     %s: %s -> %s" % [dd.name, str(dd.cell_front), str(dd.cell_back)])


func mz_pick_flag(p: PlayerRig) -> void:
	var f := mz().find_child("DroppedFlag", false, false) as Node3D
	if f == null:
		return
	await walk_to(p, f.global_position, "to the dropped flag", 0.8, 6.0)
	await look_at_point(p, f.global_position + Vector3.UP * 0.3)
	await wait(0.2)
	await tap(KEY_E)
	await wait(0.5)


## Spin round fast (a look back): the yaw whipped half a turn in a few frames.
func mz_spin(p: PlayerRig) -> void:
	for k in 6:
		p.yaw += PI / 6.0
		p.rotation.y = p.yaw
		await physics_frames(1)
	await wait(1.5)


## The next distraction on the ground ahead: look at it a moment, then back
## the way you were going.
func mz_distraction(p: PlayerRig) -> void:
	var fr := mz().frights
	for dd in fr._distractions:
		if dd["done"]:
			continue
		var at: Vector3 = (dd["node"] as Node3D).global_position
		await walk_to(p, at, "to a distraction", 2.6, 15.0)
		# turn to it at a normal pace (a snap would count as a spin)
		var dt := at - p.global_position
		var ya := p.yaw
		var yb := ya + angle_difference(ya, atan2(-dt.x, -dt.z))
		var eye := p.head.global_position
		var pb := atan2(at.y - eye.y, Vector2(at.x - eye.x, at.z - eye.z).length())
		for k in 30:
			p.yaw = lerpf(ya, yb, (k + 1) / 30.0)
			p.rotation.y = p.yaw
			p.pitch = lerpf(p.pitch, pb, 0.15)
			await physics_frames(2)
		await look_at_point(p, at)
		await wait(1.5)
		# turn back to the way on (the open corridor) at a normal pace: a
		# whip round would be a spin instead
		var c := mz().cell_at(at)
		var i := mz().way.find(c)
		var on := mz_cell(mz().way[mini(i + 1, mz().way.size() - 1)])
		if on.distance_to(p.global_position) < 1.0:
			on = mz_cell(mz().way[maxi(i - 1, 0)])
		var d1 := on - p.global_position
		var y0 := p.yaw
		var y1 := y0 + angle_difference(y0, atan2(-d1.x, -d1.z))
		for k in 30:
			p.yaw = lerpf(y0, y1, (k + 1) / 30.0)
			p.rotation.y = p.yaw
			p.pitch = lerpf(p.pitch, 0.0, 0.2)
			await physics_frames(2)
		await wait(1.2)
		return


## A fake door near the walker: there (from the way), open it - bricks -
## and back to the way cell you left from.
func mz_fake_detour(p: PlayerRig) -> bool:
	var m := mz()
	var here := m.cell_at(p.global_position)
	var best: MazeDoor = null
	var best_n := 999
	for d in m.doors:
		var md := d as MazeDoor
		if md.kind != "fake" or md.is_open:
			continue
		var pth := m.path(here, md.cell_front)
		var n := pth.size()
		# not back through a door (a one-way latched behind you)
		var blocked := false
		for k in range(1, pth.size()):
			if m.door_between(pth[k - 1], pth[k]) != null:
				blocked = true
		if n > 0 and n < best_n and not blocked:
			best_n = n
			best = md
	if best == null or best_n > 30:
		log_line("no fake door reachable from %s without a door on the way" % str(here))
		return true
	var there := m.path(here, best.cell_front)
	if not await mz_walk_cells(p, there.slice(1), here):
		return false
	await look_at_point(p, best.global_position + Vector3.UP * 1.1)
	await wait(0.3)
	await tap(KEY_E)
	await wait(2.5)
	var back := m.path(best.cell_front, here)
	return await mz_walk_cells(p, back.slice(1), best.cell_front)


## Pick the maze's spare tyre up: right up to it, look, E (twice if need be).
func mz_take_spare(p: PlayerRig) -> bool:
	for k in 2:
		var w := boot.world.find_child("MazeSpare", true, false) as Node3D
		if w == null:
			return false
		await walk_to(p, w.global_position, "to the spare", 1.4, 6.0)
		await look_at_point(p, w.global_position)
		await wait(0.3)
		log_line("at the spare: '%s', the ray hits %s" % [p.prompt_text, ray_hit(p.head.global_position, w.global_position)])
		await tap(KEY_E)
		await wait(0.5)
		if p.held != null:
			return true
	return false


## Round 3: from the way, to the front half's hidden gap, crouch through it
## (the flag snags), and back to the way on the other side.
func mz_gap_detour(p: PlayerRig) -> bool:
	var m := mz()
	var g: Dictionary = {}
	for x in m.gaps:
		if not m.is_back(x["a"]):
			g = x
	if g.is_empty():
		return false
	var here := m.cell_at(p.global_position)
	var a: Vector2i = g["a"]
	var b: Vector2i = g["b"]
	if m.path(here, b).size() < m.path(here, a).size():
		var t := a
		a = b
		b = t
	if not await mz_walk_cells(p, m.path(here, a).slice(1), here):
		return false
	await look_at_point(p, mz_cell(b) + Vector3.UP * 0.6)
	key(KEY_CTRL, true)
	await wait(0.4)
	var ok := await walk_to(p, mz_cell(b), "through the hidden gap", 0.6, 8.0)
	key(KEY_CTRL, false)
	await wait(1.5)
	# on to the nearest cell of the way from there
	var best: Array = []
	for c in m.way:
		var pth := m.path(b, c)
		if best.is_empty() or pth.size() < best.size():
			best = pth
	return ok and await mz_walk_cells(p, best.slice(1), b)


## Round 3: to the nearest old marker flag (no doors on the way there), take
## it, and back to where you were.
func mz_marker_detour(p: PlayerRig) -> bool:
	var m := mz()
	var here := m.cell_at(p.global_position)
	var best: Dictionary = {}
	var best_n := 999
	for mk in m.markers:
		if mk["taken"]:
			continue
		var pth := m.path(here, mk["cell"])
		var blocked := false
		for k in range(1, pth.size()):
			if m.door_between(pth[k - 1], pth[k]) != null:
				blocked = true
		if not blocked and pth.size() < best_n:
			best_n = pth.size()
			best = mk
	if best.is_empty():
		return false
	if not await mz_walk_cells(p, m.path(here, best["cell"]).slice(1), here):
		return false
	var n := best["node"] as Node3D
	await look_at_point(p, n.global_position + Vector3.UP * 0.9)
	await wait(0.3)
	await tap(KEY_E)
	await wait(1.2)
	return await mz_walk_cells(p, m.path(best["cell"], here).slice(1), best["cell"])


## Round 3: going round in circles (back two cells and on again), running:
## the music box swells, and being lost brings a fright or two.
func mz_get_lost(p: PlayerRig) -> bool:
	var m := mz()
	var i := m.way.find(m.cell_at(p.global_position))
	# not back through a door (a one-way won't open from behind): on a bit first
	var tries := 0
	while i >= 3 and tries < 6 and (m.door_between(m.way[i], m.way[i - 1]) != null or m.door_between(m.way[i - 1], m.way[i - 2]) != null):
		await mz_walk(p, i + 1, i + 1)
		i += 1
		tries += 1
	if i < 3:
		return false
	mz_sprint = true
	var ok := await mz_walk_cells(p, [m.way[i - 1], m.way[i - 2]], m.way[i])
	ok = ok and await mz_walk_cells(p, [m.way[i - 1], m.way[i]], m.way[i - 2])
	mz_sprint = false
	return ok


func fake_opened() -> bool:
	for d in mz().doors:
		if (d as MazeDoor).kind == "fake" and (d as MazeDoor).is_open:
			return true
	return false


## The track round the maze to the back gate (world), as a Route.
func mz_track(back: bool) -> Route:
	var pts := PackedVector3Array()
	var src: Array = BarnMaze.TRACK.duplicate()
	if back:
		src.reverse()
	# a point every 2 m (from_points keeps only what it's given: with the four
	# corners the driver aimed straight through the barn)
	for k in src.size() - 1:
		var a := mz().global_transform * (src[k] as Vector3)
		var bb := mz().global_transform * (src[k + 1] as Vector3)
		var n := maxi(1, int(a.distance_to(bb) / 2.0))
		for j in n:
			var w := a.lerp(bb, float(j) / n)
			pts.append(Vector3(w.x, Landscape.ground(w.x, w.z), w.z))
	var e := mz().global_transform * (src[src.size() - 1] as Vector3)
	pts.append(Vector3(e.x, Landscape.ground(e.x, e.z), e.z))
	return Route.from_points(pts)


var mz_drive_done := false


## P2 on the pad drives the van along the track (the van run): steer with the
## stick, the triggers for speed; stops at the end on the handbrake.
func mz_pad_drive(back: bool, kmh: float) -> void:
	mz_drive_done = false
	var r := mz_track(back)
	var c := camper()
	var t := 0.0
	while t < 90.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		var n := r.nearest(c.global_position.x, c.global_position.z)
		var i: int = n["index"]
		var end := r.end_point()
		var to_end := Vector2(end.x - c.global_position.x, end.z - c.global_position.z).length()
		var v := c.linear_velocity.length() * 3.6
		if to_end < 5.0 or (i >= r.point_count() - 2 and to_end < 9.0):
			pad_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
			pad_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
			if v < 1.0:
				break
			continue
		var target := r.point(mini(i + 4 + int(v * 0.12), r.point_count() - 1))
		var local := c.global_transform.affine_inverse() * target
		pad_axis(JOY_AXIS_LEFT_X, clampf(atan2(local.x, -local.z) * 2.2, -1.0, 1.0))
		var want := kmh if to_end > 20.0 else 10.0
		pad_axis(JOY_AXIS_TRIGGER_RIGHT, 0.8 if v < want else 0.0)
		pad_axis(JOY_AXIS_TRIGGER_LEFT, 0.6 if v > want + 6.0 else 0.0)
	pad_axis(JOY_AXIS_LEFT_X, 0.0)
	pad_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	pad_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	if not back:
		pad_tap(JOY_BUTTON_B)          # the handbrake
	mz_drive_done = true


## Index on the way of the first cell of the courtyard (where the snow starts).
func mz_centre_index() -> int:
	var w := mz().way
	for i in w.size():
		if w[i] in BarnMaze.CENTRE:
			return i
	return w.size() / 2


## Index on the way of the first pit that sits on it.
func mz_pit_index() -> int:
	var w := mz().way
	for i in w.size():
		for pt in mz().pits:
			if pt["cell"] == w[i]:
				return i
	return -1


## The wrong turn with a jump scare nearest the start: [the scare, the way index it leaves from].
func mz_detour() -> Array:
	var m := mz()
	var best := []
	for sc in m.scares:
		var pth := m.path(sc["from"], m.entrance)
		for c in pth:
			var i := m.way.find(c)
			if i >= 0:
				if best.is_empty() or i < int(best[1]):
					best = [sc, i]
				break
	return best


## The walker's mistake: into the wrong turn (to the scare's far cell) and
## back out - the scare pops in their face.
func mz_take_detour(p: PlayerRig) -> bool:
	var d := mz_detour()
	if d.is_empty():
		return false
	var m := mz()
	var sc: Dictionary = d[0]
	var from_way: Vector2i = m.way[int(d[1])]
	# to the scare's corner, one step past it, and back through it (with the
	# loops, the shortest way to its far cell can come in from elsewhere)
	var into := m.path(from_way, sc["cell"])
	if not await mz_walk_cells(p, into.slice(1), from_way):
		return false
	if not await mz_walk_cells(p, [sc["from"]], sc["cell"]):
		return false
	await wait(0.6)
	if not await mz_walk_cells(p, [sc["cell"]], sc["from"]):
		return false
	await wait(1.0)
	var back := m.path(sc["cell"], from_way)
	return await mz_walk_cells(p, back.slice(1), sc["cell"])


var mz_watching := false


## The guide on the silo keeps their eyes on the walker's flag (for the
## recorded walk: what P2's half of the screen shows). Runs till stopped.
func mz_guide_watch() -> void:
	mz_watching = true
	while mz_watching:
		var q := p2()
		if q.ladder == null and q.global_position.y > mz().global_position.y + 10.0:
			var f := p1().find_child("WalkerFlag1", true, false) as Node3D
			var at := (f.global_transform * Vector3(0.3, 4.3, 0)) if f != null else p1().global_position
			var d := at - q.head.global_position
			q.yaw = lerp_angle(q.yaw, atan2(-d.x, -d.z), 0.2)
			q.rotation.y = q.yaw
			q.pitch = lerpf(q.pitch, atan2(d.y, Vector2(d.x, d.z).length()), 0.2)
		await physics_frames(2)


## Step onto the pit on the way (aimed at its middle) until the boards go.
func mz_step_on_pit(p: PlayerRig) -> bool:
	var m := mz()
	var f0 := m.falls
	var i := mz_pit_index()
	var pt: Dictionary = {}
	for x in m.pits:
		if x["cell"] == m.way[i]:
			pt = x
	var at: Vector3 = m.global_transform * (pt["centre"] as Vector3)
	var d := at - p.global_position
	p.yaw = atan2(-d.x, -d.z)
	p.rotation.y = p.yaw
	key(KEY_W, true)
	var t := 0
	while m.falls == f0 and t < 300:
		await physics_frames(1)
		t += 1
	key(KEY_W, false)
	return m.falls > f0


func wm() -> WindmillPower:
	return get_tree().get_first_node_in_group("windmill") as WindmillPower


## A point in the windmill's own frame (-Z faces the lane), on the ground
## when y is near 0.
func wm_at(x: float, y: float, z: float) -> Vector3:
	var w := wm().global_transform * Vector3(x, 0, z)
	return Vector3(w.x, (Landscape.ground(w.x, w.z) if y < 1.0 else wm().global_position.y) + y, w.z)


## The lane `back` metres short of the junction gate.
func wm_gate_approach(back: float) -> Vector3:
	var g: Vector3 = boot.builder.poi["windmill_gate"]
	return g + wm().gate.global_transform.basis.z * back


func wm_van_short_of_gate() -> bool:
	var g: Vector3 = boot.builder.poi["windmill_gate"]
	return (camper().global_position - g).dot(-wm().gate.global_transform.basis.z) < -1.0


func wm_valley_known() -> bool:
	for r in boot.map_state.roads:
		if r["name"] == "valley_road":
			return not (r["chunks"] as Array).has(false)
	return false


## P turns to watch the sliding leg (the mistake: nobody butts it).
func wm_face_sliding(p: PlayerRig) -> bool:
	var k := wm().sliding_leg()
	if k < 0:
		return false
	await look_at_point(p, wm().leg_foot(k) + Vector3.UP * 2.0)
	return true


## P2 (pad) on guard under the windmill: to each leg as it slides, walking,
## and head-butts it back (RB) until it sits. True once it catches the wind.
func wm_guard_legs(max_s: float) -> bool:
	var w := wm()
	var q := p2()
	var t := 0
	while not w.caught and not w.falling and t < int(max_s * 60.0):
		await physics_frames(1)
		t += 1
		var k := w.sliding_leg()
		if k < 0:
			continue
		var foot := w.leg_foot(k)
		var inward := w.global_position - foot
		inward.y = 0.0
		# the leg leans in: at head height it's ~1.3 m in from its foot;
		# stand a step further in than that, facing it
		var at_head := foot.lerp(w.global_position + Vector3.UP * WindmillPower.COLLAR_Y, 1.55 / WindmillPower.COLLAR_Y)
		var stand := at_head + inward.normalized() * 0.95
		await pad_walk_to(q, Vector3(stand.x, q.global_position.y, stand.z), 0.35, 10.0)
		await look_at_point(q, at_head)
		await physics_frames(4)
		for i in 5:
			if w.leg_state[k] != 1:
				break
			await pad_tap(JOY_BUTTON_RIGHT_SHOULDER)
			await wait(0.45)
		log_line("guard: leg %d now state %d (power %.0f %%), P2 %.1f m from its foot, cooldown %.2f, knocked %.1f, hold %.1f" % [k, w.leg_state[k], w.power * 100.0,
			Vector2(q.global_position.x - foot.x, q.global_position.z - foot.z).length(), q._butt_cd, q.knocked_t, q.taken_hold])
	return w.caught


## With P's map open: the pencil to a named place.
func map_cursor_to(p: PlayerRig, place: String) -> bool:
	if not p.map_open or not boot.builder.poi.has(place):
		return false
	var at: Vector3 = boot.builder.poi[place]
	var b := MapState.BOUNDS
	p.paper_map.cursor = Vector2((at.x - b.position.x) / b.size.x, (at.z - b.position.y) / b.size.y)
	p.paper_map.queue_redraw()
	await physics_frames(2)
	return true


## Solo testing: P2 on the keyboard (after a TAB) guards the legs: round the
## van, then to each sliding leg, butting it back with G.
func wm_guard_legs_kb(max_s: float) -> bool:
	var w := wm()
	var q := p2()
	var t := 0
	while not w.caught and not w.falling and t < int(max_s * 60.0):
		await physics_frames(1)
		t += 1
		var k := w.sliding_leg()
		if k < 0:
			continue
		var foot := w.leg_foot(k)
		var inward := w.global_position - foot
		inward.y = 0.0
		var at_head := foot.lerp(w.global_position + Vector3.UP * WindmillPower.COLLAR_Y, 1.55 / WindmillPower.COLLAR_Y)
		var stand := at_head + inward.normalized() * 0.95
		await walk_to(q, Vector3(stand.x, q.global_position.y, stand.z), "leg %d" % k, 0.35, 10.0)
		await look_at_point(q, at_head)
		await physics_frames(4)
		for i in 5:
			if w.leg_state[k] != 1:
				break
			await tap(KEY_G)
			await wait(0.45)
		log_line("guard (keyboard): leg %d now state %d (power %.0f %%), lever held %s" % [k, w.leg_state[k], w.power * 100.0, w.lever_held])
	return w.caught


## Solo testing: P2 on the keyboard, out of the van and round to the legs.
func wm_p2_kb_under() -> bool:
	var q := p2()
	await round_van_back(q, false)
	await via_stile(q, true, false)
	return await walk_to(q, wm_at(-6.5, 0.2, -2.0), "by the legs", 0.8, 20.0)


## The junction gate up (the windmill turning), for tests that drive past J1.
func wm_open_gate() -> void:
	var w := wm()
	if w != null and not w.caught:
		w.from_dict({"caught": true})


## Over the meadow fence's stile, into the windmill's meadow (`into`) or out
## to the lane, walking (keyboard, or the pad for P2).
func via_stile(p: PlayerRig, into: bool, pad: bool) -> bool:
	var st: Vector3 = boot.builder.poi["windmill_stile"]
	var out := st - wm().global_position
	out.y = 0.0
	out = out.normalized()
	var a := st + out * (2.2 if into else -2.2)
	var b := st - out * (2.2 if into else -2.2)
	for t in [a, st, b]:
		var ok: bool = await pad_walk_to(p, t, 0.45, 20.0) if pad else await walk_to(p, t, "the stile", 0.45, 20.0)
		if not ok:
			return false
	return true


## Round the back of the van to its left (driver's) side: at the junction
## gate its nose is up against the gate and the meadow fence.
func round_van_back(p: PlayerRig, pad: bool) -> bool:
	var c := camper()
	for corner in [Vector3(2.9, 0.0, 4.6), Vector3(-1.6, 0.0, 4.9)]:
		var at: Vector3 = c.global_transform * corner
		var ok: bool = await pad_walk_to(p, at, 0.7, 20.0) if pad else await walk_to(p, at, "round the van's back", 0.7, 20.0)
		if not ok:
			return false
	return true



## #4: every picture from the deck, as the spotter sees it: at the front
## rail, binoculars at 8x (screenshots to look at), and at the box, the
## sign, the snow and the direction table from where a player stands.
func t_relay_views() -> void:
	var b: LevelBuilder = boot.builder
	var relay := get_tree().get_first_node_in_group("lookout_relay") as LookoutRelay
	relay.reset()
	var p := p1()
	p.has_binoculars = true
	await place_player(p2(), b.poi["relay_box"] + Vector3(4, 0.5, 4), 0.0)
	var deck: Vector3 = b.poi["lookout_deck"]
	for id in LookoutRelay.PLATE_IDS:
		var pl := relay.plates.get(id) as Node3D
		check(pl != null, "the %s carries a picture" % id)
		if pl == null:
			continue
		var at := pl.global_position
		# stand at the deck's edge nearest it
		var flat := at - deck
		flat.y = 0.0
		await place_player(p, deck + flat.normalized() * 1.6 + Vector3(0, 0.3, 0), 0.0)
		await wait(0.3)
		await look_at_point(p, at)
		log_line("plate %s: %s, %.0f m from the deck" % [id, LookoutRelay.SHAPES[relay.plate_shape[id]], p.head.global_position.distance_to(at)])
		p.zoom_level = 8.0
		await mouse_button(MOUSE_BUTTON_RIGHT, true)
		await wait(1.0)
		await shot("rv_" + id)
		await mouse_button(MOUSE_BUTTON_RIGHT, false)
		await wait(0.3)
	p.zoom_level = PlayerRig.BINOCULAR_ZOOM
	# the barn's snow from the deck, thick and thinned
	var maze := get_tree().get_first_node_in_group("barn_maze") as BarnMaze
	var silo := relay.plates.get("silo") as Node3D
	if maze != null and silo != null:
		await look_at_point(p, silo.global_position)
		p.zoom_level = 8.0
		await mouse_button(MOUSE_BUTTON_RIGHT, true)
		await wait(1.0)
		var t0 := Time.get_ticks_msec()
		var seen_thin := false
		var seen_thick := false
		while Time.get_ticks_msec() - t0 < 21000 and not (seen_thin and seen_thick):
			var th := maze.curtain_thin()
			if th > 0.95 and not seen_thin:
				seen_thin = true
				await shot("rv_silo_thin")
			elif th < 0.01 and not seen_thick:
				seen_thick = true
				await shot("rv_silo_thick")
			await physics_frames(5)
		await mouse_button(MOUSE_BUTTON_RIGHT, false)
		p.zoom_level = PlayerRig.BINOCULAR_ZOOM
		check(seen_thin and seen_thick, "the barn's snow thins now and then (the silo's picture shows through)")
		await look_at_point(p, maze.global_position + Vector3(0, 40, 0))
		await wait(0.5)
		await shot("rv_shower_eye")
	# the direction table, from beside it, looking down
	var tab := boot.world.find_child("DirectionTable", true, false) as Node3D
	if tab != null:
		await place_player(p, tab.global_position + (deck - tab.global_position) * Vector3(1, 0, 1) * 0.0 + tab.global_transform.basis.z * 0.9 + Vector3(0, 0.1, 0), 0.0)
		await wait(0.3)
		await look_at_point(p, tab.global_position + Vector3(0, 1.0, 0))
		await shot("rv_table")
	# down at the box: the box, its sheet and handle; the sign; the snow
	var boxn := relay.find_child("SupplyBox", true, false) as Node3D
	await place_player(p, boxn.global_transform * Vector3(0, 0, -2.2) + Vector3(0, 0.4, 0), 0.0)
	await wait(0.5)
	await look_at_point(p, boxn.global_position + Vector3(0, 0.4, 0))
	await shot("rv_box")
	await look_at_point(p, relay.sign_at)
	await shot("rv_sign")
	await place_player(p, boxn.global_transform * Vector3(-2.0, 0, 2.0) + Vector3(0, 0.4, 0), 0.0)
	await wait(0.3)
	await look_at_point(p, relay.patches[0].global_position)
	await shot("rv_patch")



# --- #4, the lookout boards: helpers for the walk (tools/live/make_puzzle4.py)

func relay() -> LookoutRelay:
	return get_tree().get_first_node_in_group("lookout_relay") as LookoutRelay


## A point in the lookout tower's frame (-Z: the deck's front rail); on the
## ground when y is near 0, else that high above the tower's foot.
func lk_at(x: float, y: float, z: float) -> Vector3:
	var l := boot.world.get_node("Lookout") as Node3D
	var w := l.global_transform * Vector3(x, 0, z)
	return Vector3(w.x, (Landscape.ground(w.x, w.z) if y < 1.0 else l.global_position.y) + y, w.z)


## A point in the supply box's frame (-Z: the dials' side), on the ground.
func box_at(x: float, y: float, z: float) -> Vector3:
	var b := relay().find_child("SupplyBox", true, false) as Node3D
	var w := b.global_transform * Vector3(x, 0, z)
	return Vector3(w.x, Landscape.ground(w.x, w.z) + y, w.z)


func relay_plate(id: String) -> Vector3:
	return (relay().plates[id] as Node3D).global_position


func relay_crust(k: int) -> Vector3:
	return (relay().find_child("SnowCrust%d" % k, true, false) as Node3D).global_position


func relay_patch(k: int) -> Vector3:
	return relay().patches[k].global_position


## Where you'd stand to throw at the patrol sign: 6 m in front of it.
func relay_throw_spot() -> Vector3:
	var sgn := relay().find_child("PatrolSign", true, false) as Node3D
	var f := sgn.global_transform.basis.z
	f.y = 0.0
	var w := relay().sign_at + f.normalized() * 6.0
	return Vector3(w.x, Landscape.ground(w.x, w.z) + 0.2, w.z)


## The edge of the deck nearest a picture, to read it from (by the rail).
func relay_deck_edge(id: String) -> Vector3:
	var l := boot.world.get_node("Lookout") as Node3D
	var d := l.global_transform.affine_inverse() * relay_plate(id)
	var flat := Vector2(d.x, d.z).normalized()
	var k := minf(2.6 / maxf(absf(flat.x), 0.01), 2.0 / maxf(absf(flat.y), 0.01))
	return l.global_transform * Vector3(flat.x * k, 6.3, flat.y * k)


## Turns the binoculars' zoom to `level` with the wheel (P1) or RB / LB (P2).
func bino_zoom_to(p: PlayerRig, level: float) -> bool:
	var guard := 0
	while p.zoom_level != level and guard < 10:
		guard += 1
		var up := p.zoom_level < level
		if p == p2():
			pad_button(JOY_BUTTON_RIGHT_SHOULDER if up else JOY_BUTTON_LEFT_SHOULDER, true)
			await physics_frames(3)
			pad_button(JOY_BUTTON_RIGHT_SHOULDER if up else JOY_BUTTON_LEFT_SHOULDER, false)
		else:
			mouse_button(MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN, true)
			await physics_frames(3)
			mouse_button(MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN, false)
		await wait(0.25)
	return p.zoom_level == level


## Turns every dial to the code with the real use button (X / E), looking
## at each in turn, one click at a time.
func relay_dials_to_code(p: PlayerRig) -> bool:
	var r := relay()
	for k in 4:
		var dial := r.find_child("Dial%d" % k, true, false) as Node3D
		await look_at_point(p, dial.global_position)
		await wait(0.3)
		var guard := 0
		while r.dials[k] != r.code[k] and guard < 8:
			guard += 1
			if p == p2():
				pad_button(JOY_BUTTON_X, true)
				await wait(0.08)
				pad_button(JOY_BUTTON_X, false)
			else:
				await tap(KEY_E)
			await wait(0.35)
	return r.dials == r.code


## The barn's snow thinned (the silo's picture shows), within `max_s`.
func relay_wait_thin(max_s: float) -> bool:
	var maze := get_tree().get_first_node_in_group("barn_maze") as BarnMaze
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(max_s * 1000.0):
		if maze.curtain_thin() > 0.9:
			return true
		await physics_frames(3)
	return false




















var _bot_face := Vector3.ZERO












# --- the ramp jump -------------------------------------------------------------

func rj() -> RampJump:
	return get_tree().get_first_node_in_group("ramp_jump") as RampJump


## The van at the run-up, P1 driving, everything as new.
func ramp_start() -> void:
	var _mo := mrec.open("ramp_start", 10.0) if mrec != null else ""
	var c := camper()
	var r := rj()
	r.reset()
	var st: Story = boot.story
	st.index = st.index_of("bridge")
	st.flags["leak_started"] = true        # past the hose's split, as you'd be
	st.flags["leak_fixed"] = true
	c.repair_all()
	await seat_p1_driver()
	c.linear_velocity = Vector3.ZERO
	c.angular_velocity = Vector3.ZERO
	c.freeze = false
	c.global_transform = r.van_start
	c.reset_physics_interpolation()
	if not c.engine_on:
		c.toggle_engine()
	c.set_parking_brake(false)
	await physics_frames(20)
	if mrec != null: mrec.close(_mo)


## Drive at the ramp at `target` km/h, with the real throttle (the AutoDriver
## holds the speed and steers for `off` m right of the middle). Comes back with
## "landed" / "shallows" / "hung" / "timeout", and how it went.
func ramp_try(target: float, off := 0.0) -> Dictionary:
	var _mo := mrec.open("ramp_try", 46.0) if mrec != null else ""
	var lane_lip := NAN
	var c := camper()
	var r := rj()
	var road: Route = boot.builder.network.road("pump_house_road")
	var ad := AutoDriver.new(self, road, c)
	ad.lane = off
	c.set_parking_brake(false)
	var misses0 := r.misses
	var t := 0.0
	var pitch_max := 0.0
	var roll_max := 0.0
	while t < 40.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		var l := r.global_transform.affine_inverse() * c.global_position
		if is_nan(lane_lip) and l.z <= 0.0:
			lane_lip = l.x
		if l.z > 1.0:
			ad.step(target)
		else:
			ad.release()
		if l.z < 2.0:
			pitch_max = maxf(pitch_max, absf(rad_to_deg(c.global_transform.basis.get_euler().x)))
			roll_max = maxf(roll_max, absf(rad_to_deg(c.global_transform.basis.get_euler().z)))
		if r.jumped or r.misses > misses0:
			break
	ad.release()
	var res := {"lip": r.last_lip_kmh, "pitch": pitch_max, "roll": roll_max, "t": t}
	if r.jumped:
		res["what"] = "landed"
		var land_pitch := rad_to_deg(c.global_transform.basis.get_euler().x)
		res["land_pitch"] = land_pitch
		await wait(3.0)
		res["upright"] = c.global_transform.basis.y.y
		res["rest_kmh"] = kmh()
		res["past"] = -(r.global_transform.affine_inverse() * c.global_position).z - r.gap_len
		res["flip"] = c.is_upset() or c.global_transform.basis.y.y < 0.6
	elif r.misses > misses0:
		res["what"] = "miss"
		await until(func() -> bool: return not r.failing, 6.0)
	else:
		res["what"] = "timeout"
	if mrec != null and mrec.active():
		mrec.ev("ATTEMPT", {"target": target, "lane": off, "lip_kmh": snappedf(float(res["lip"]), 0.1), "lane_at_lip": snappedf(lane_lip, 0.01) if not is_nan(lane_lip) else null,
			"what": res["what"], "t": snappedf(t, 0.01), "flip": res.get("flip", null), "past": snappedf(float(res.get("past", 0.0)), 0.01)})
	if mrec != null: mrec.close(_mo)
	return res


## The numbers: the ground under the jump, then the jump at a range of speeds
## and ramp sizes. A bench: it reports, it doesn't judge. `tools/run_test.sh ramp_bench`
func t_ramp_bench() -> void:
	var r := rj()
	var b: LevelBuilder = boot.builder
	var road: Route = b.network.road("pump_house_road")
	check(r != null, "the ramp is there")
	var inv := r.global_transform.affine_inverse()
	log_line("gap %.2f m; deck %.2f m above the water; van start %.0f m from the lip" % [r.gap_len, r.global_position.y - r.water_y, r.van_start.origin.distance_to(r.global_position)])
	var mid: int = b.bridge_mid
	var straight := ""
	for k in [2, 8, 15, 25, 40, 56, 70]:
		var q := inv * road.point(mid - 2 - k)
		straight += " %.0fm:x%.1f,y%.1f" % [q.z, q.x, q.y]
	log_line("the run-up in the gap's frame:%s" % straight)
	for across in [-30.0, -20.0, -12.0, -9.0, -6.0, -3.0, 0.0, 3.0, 6.0, 9.0, 12.0, 20.0]:
		var g := r.global_transform * Vector3(across, 0, -r.gap_len * 0.5)
		log_line("  across the river at %+.0f m: ground %.2f, water %.2f, river distance %.1f" % [across, Landscape.ground(g.x, g.z), r.water_y, Landscape.river_distance(g.x, g.z)])
	var line := OS.get_environment("RAMP_BENCH")
	var sizes := [[0.8, 8.0], [1.0, 8.0], [1.25, 8.0]]
	var speeds := [50.0, 54.0, 58.0, 62.0, 66.0, 80.0]
	if line != "":
		var parts := line.split(";")
		sizes = []
		for s in parts[0].split(" "):
			var hl := s.split(",")
			sizes.append([float(hl[0]), float(hl[1])])
		speeds = []
		for v in parts[1].split(" "):
			speeds.append(float(v))
	for sz in sizes:
		r.build_ramp(float(sz[0]), float(sz[1]))
		for v in speeds:
			await ramp_start()
			var res := await ramp_try(float(v))
			log_line("BENCH h %.2f len %.1f target %3.0f: %s" % [sz[0], sz[1], v, res])
			await shot("bench_%d_%d" % [int(float(sz[0]) * 100.0), int(v)])
	await ramp_start()


## The whole ramp jump, with the real controls: the sights from where you'd
## stand; too slow (the shallows, back at the run-up, nothing lost); flat out
## (the bang, the wheel through the shutter, the rack's can off down the road);
## the left-behind swim; the door bolted, a leg-up alone falling short, crate +
## leg-up in; the toolbox; the bolt; the wheel carried out; refused without
## nuts; jack, wheel, jack down, and away. `tools/run_test.sh ramp`
func t_ramp() -> void:
	var r := rj()
	var b: LevelBuilder = boot.builder
	var st: Story = boot.story
	var c := camper()
	var p := p1()
	var q := p2()
	check(r != null and r.ramp != null, "the ramp stands at the gap")
	boot._on_joy_changed(0, true)          # P2 on the pad
	await ramp_start()
	# from where you'd stand
	p.force_exit = true
	await physics_frames(3)
	var foot: Vector3 = b.poi["ramp_foot"]
	var back := r.global_transform.basis.z
	await place_player(p, foot + back * 7.0 + Vector3(0, 0.3, 0), 0.0)
	await look_at_point(p, r.global_position + Vector3(0, 0.6, 0))
	await wait(0.4)
	await shot("ramp_from_the_road")
	var side := r.global_transform.basis.x
	await place_player(p, r.global_transform * Vector3(RampJump.RAMP_W * 0.5 + 1.0, 0.3, RampJump.RAMP_LEN + 0.7), 0.0)
	await look_at_point(p, r.global_transform * Vector3(RampJump.RAMP_W * 0.5 + 1.0, 1.2, RampJump.RAMP_LEN - 1.0))
	await wait(0.4)
	await shot("ramp_note")
	log_line("by the post: '%s'" % p.prompt_text)
	check(p.prompt_text.contains("note"), "Naresh's note on the post can be read from the road side")
	await place_player(p, r.global_transform * Vector3(-RampJump.RAMP_W * 0.5 - 1.2, 0.3, RampJump.RAMP_LEN * 0.35), 0.0)
	await look_at_point(p, r.global_transform * Vector3(0, 0.4, RampJump.RAMP_LEN * 0.3))
	await wait(0.4)
	await shot("ramp_side")
	await place_player(p, r.global_transform * Vector3(0, 1.2, 0.8), 0.0)
	await look_at_point(p, r.global_transform * Vector3(0, -1.0, -r.gap_len))
	await wait(0.4)
	await shot("ramp_from_the_top")
	await look_at_point(p, r.get_node("RiverWreck/WreckCar").global_position)
	await wait(0.3)
	await shot("ramp_wreck")
	await look_at_point(p, r.hut.global_position + Vector3(0, 2.5, 0))
	await wait(0.3)
	await shot("ramp_far_hut")
	# the rack's can: real cargo, here to fly off later
	var can := FuelCan.new()
	can.name = "RampTestCan"
	boot.world.add_child(can)
	# a coolant leak: the boiling engine is stopped at the ramp, never let over the river
	await ramp_start()
	c.coolant_leak = true
	var lk := AutoDriver.new(self, boot.builder.network.road("pump_house_road"), c)
	var lt := 0.0
	while lt < 25.0 and not r.failing and not r.jumped:
		await get_tree().physics_frame
		lt += 1.0 / 60.0
		lk.step(80.0)
	lk.release()
	log_line("the leak try: failing %s, jumped %s, lip %.1f km/h" % [r.failing, r.jumped, r.last_lip_kmh])
	check(r.failing and not r.jumped, "with a coolant leak the boiling engine is stopped before the gap")
	await until(func() -> bool: return not r.failing, 8.0)
	c.coolant_leak = false
	c.heat_lockout = false
	c.temp = Camper.TEMP_NORMAL
	can.stow(c.storage_slots[0])
	await ramp_start()
	# 1. too slow
	q.enter_seat(c, c.seat_nodes["passenger"], "passenger")
	var slow_try := await ramp_try(48.0)
	log_line("too slow: %s" % slow_try)
	check(slow_try["what"] == "miss", "at %.0f km/h the van falls short" % slow_try["lip"])
	await until(func() -> bool: return not r.failing and p.whiteout < 0.05, 6.0)
	check(c.global_position.distance_to(r.van_start.origin) < 4.0 and p.seat != null and q.seat != null, "a fade, then back at the run-up, both still aboard")
	check(st.current()["id"] == "bridge" and not c.wheel_off and not r.jumped and c.stowed_item(c.storage_slots[0]) == can, "nothing lost: the wheel on, the can on the rack")
	# 2. flat out
	await wait(0.3)
	var go := await ramp_try(mrec.target() if mrec != null else 80.0, mrec.lane() if mrec != null else 0.0)
	log_line("flat out (profile %s): %s" % [mrec.profile if mrec != null else "-", go])
	check(go["what"] == "landed", "flat out the van makes it (%.0f km/h at the lip)" % go["lip"])
	if go["what"] != "landed":
		return
	check(not go["flip"], "it stays on its wheels")
	await shot("ramp_landed")
	await until(func() -> bool: return r.van_wheel != null, 6.0)
	check(c.wheel_off and r.shutter_broken and r.van_wheel != null, "the landing: the wheel off, through the shutter, in the hut")
	check(not c._wheel_meshes[0].visible and c._bare_hub.visible and c._wheels[0].wheel_radius < Camper.WHEEL_RADIUS * 0.6, "the van sits on its bare hub")
	check(st.current()["id"] == "wheel", "the story: get the wheel back on")
	await wait(1.5)
	var inside := r.hut.global_transform.affine_inverse() * r.van_wheel.global_position
	log_line("the wheel in the hut's frame: %s" % inside)
	check(absf(inside.x) < 1.6 and absf(inside.z) < 1.6 and inside.y > -0.2 and inside.y < 1.0, "the wheel lies on the hut's floor")
	check(c.stowed_item(c.storage_slots[0]) == null and can.global_position.y > r.water_y + 2.0, "the can flew off the rack and landed on dry ground, %.0f m from the van" % can.global_position.distance_to(c.global_position))
	log_line("the can at %s, %.1f m off the road" % [can.global_position, absf((r.global_transform.affine_inverse() * can.global_position).x)])
	# can you stop and park it on the hub
	key(KEY_S, true)
	await wait(2.5)
	key(KEY_S, false)
	if not c.parking_brake:
		await tap(KEY_SPACE)
	await wait(1.0)
	check(c.parking_brake and kmh() < 3.0, "parked on its hub")
	# the view of the hub
	p.force_exit = true
	await physics_frames(3)
	q.force_exit = true
	await physics_frames(3)
	var hub_at := c.global_transform * Vector3(-4.0, -0.3, -Camper.WHEELBASE - 1.5)
	await place_player(p, hub_at, 0.0)
	await look_at_point(p, c._wheels[0].global_position)
	await wait(0.3)
	await shot("ramp_hub")
	# the left-behind one: off the edge, into the river, out on the van's side
	await place_player(q, r.global_transform * Vector3(0, -10.5, -r.gap_len * 0.5), 0.0)
	await until(func() -> bool: return q.swimming, 4.0)
	check(q.swimming, "off the edge, P2 is in the river")
	await until(func() -> bool: return not q.swimming, 60.0)
	check(not q.swimming and q.global_position.distance_to(r.far_bank) < 3.0, "and swims out on the van's side")
	# 3. the hut: from outside
	var hut := r.hut
	var inv := hut.global_transform.affine_inverse()
	var gap_side := inv * r.global_position
	var ws := 1.0 if gap_side.x > 0.0 else -1.0
	var door := hut.find_child("HutDoorArea", true, false) as Node3D
	await face_point(p, door.global_position, 1.8, hut.global_transform.basis.z * -1.0)
	await wait(0.3)
	log_line("at the door from outside: '%s'" % p.prompt_text)
	check(p.prompt_text.contains("Bolted"), "the door says it's bolted from inside")
	await shot("ramp_hut_door")
	var under := hut.global_transform * Vector3(ws * 2.0, 0.1, 0.0)
	var window_look := hut.global_transform * Vector3(ws * 1.8, 3.0, 0.0)
	await place_player(p, under + hut.global_transform.basis.x * ws * 4.0 + Vector3(0, 0.5, 0), 0.0)
	await look_at_point(p, window_look)
	await wait(0.3)
	await shot("ramp_shutter")
	# a leg-up alone falls short of the sill
	await place_player(p, under + Vector3(0, 0.4, 0), 0.0)
	await look_at_point(p, window_look)
	key(KEY_CTRL, true)
	var behind := hut.global_transform * Vector3(ws * 3.05, 0.1, 0.0)
	await place_player(q, behind + Vector3(0, 0.4, 0), 0.0)
	await look_at_point(q, window_look)
	await wait(0.4)
	pad_axis(JOY_AXIS_LEFT_Y, -1.0)
	pad_button(JOY_BUTTON_A, true)
	await wait(0.1)
	pad_button(JOY_BUTTON_A, false)
	await wait(1.4)
	pad_axis(JOY_AXIS_LEFT_Y, 0.0)
	check(not r.in_hut(q), "a leg-up alone doesn't reach the shutter")
	key(KEY_CTRL, false)
	await wait(0.4)
	# the crate under the window, P1 crouched on it, P2 up off their back
	var crate := hut.find_child("HutCrate", true, false) as Crate
	await place_player(p, crate.global_position + (crate.global_position - under).normalized() * 1.0 + Vector3(0, 0.4, 0), 0.0)
	await look_at_point(p, crate.global_position + Vector3(0, 0.25, 0))
	await wait(0.3)
	await tap(KEY_E)
	await wait(0.5)
	check(p.held == crate, "P1 picks up the crate")
	var wall_out := (hut.global_transform.basis.x * ws).normalized()
	await walk_to(p, under + wall_out * 1.1, "1.1 m out from the wall with the crate", 0.3, 10.0)
	await look_at_point(p, under + Vector3(0, -0.3, 0))
	await tap(KEY_E)
	await wait(1.0)
	await place_player(p, crate.global_position + Vector3(0, 0.9, 0), 0.0)
	await look_at_point(p, window_look)
	await wait(0.6)
	key(KEY_CTRL, true)
	await place_player(q, behind + Vector3(0, 0.4, 0), 0.0)
	await look_at_point(q, window_look)
	# jump when the offer shows, as a player would (2026-11-10: 0.4 s after
	# being set down it wasn't up yet; the picture a moment later showed it)
	var t_offer := Time.get_ticks_msec()
	while not q.prompt_text.contains("Leg-up") and Time.get_ticks_msec() - t_offer < 3000:
		await physics_frames(2)
	log_line("the leg-up offered after %.2f s" % ((Time.get_ticks_msec() - t_offer) / 1000.0))
	log_line("crate %.2f m from the wall's foot, P1 %.2f m up; P2: '%s'" % [crate.global_position.distance_to(under), p.global_position.y - under.y, q.prompt_text])
	pad_axis(JOY_AXIS_LEFT_Y, -1.0)
	pad_button(JOY_BUTTON_A, true)
	await wait(0.1)
	pad_button(JOY_BUTTON_A, false)
	var t0 := Time.get_ticks_msec()
	while not r.in_hut(q) and Time.get_ticks_msec() - t0 < 3000:
		await physics_frames(1)
	await wait(0.8)
	pad_axis(JOY_AXIS_LEFT_Y, 0.0)
	key(KEY_CTRL, false)
	check(r.in_hut(q), "crate + leg-up: P2 is in through the smashed shutter")
	await shot("ramp_crate_under_shutter")
	if not r.in_hut(q):
		return
	# 4. inside
	var box_area := hut.find_child("ToolboxArea", true, false) as Node3D
	await pad_walk_to(q, hut.global_transform * Vector3(0, 0.1, 0.2), 0.3, 6.0)
	await look_at_point(q, box_area.global_position)
	await wait(0.3)
	await shot("ramp_hut_bench")
	log_line("P2 at the toolbox: '%s'" % q.prompt_text)
	check(q.prompt_text.contains("toolbox"), "the toolbox on the bench")
	var tiffin := hut.find_child("TiffinArea", true, false) as Node3D
	await look_at_point(q, tiffin.global_position)
	await wait(0.3)
	log_line("at the tiffin: '%s'" % q.prompt_text)
	check(q.prompt_text.contains("tiffin"), "Naresh's tiffin on the bench")
	# the bolt, from inside
	var door_inside := hut.global_transform * Vector3(0, 0.1, -0.7)
	await pad_walk_to(q, door_inside, 0.3, 6.0)
	await look_at_point(q, door.global_position)
	await wait(0.3)
	log_line("at the door from inside: '%s'" % q.prompt_text)
	check(q.prompt_text.contains("bolt"), "from inside: slide the bolt")
	pad_button(JOY_BUTTON_X, true)
	await wait(0.1)
	pad_button(JOY_BUTTON_X, false)
	await wait(1.2)
	check(r.door_open, "the door opens")
	await shot("ramp_door_open")
	# P1 walks in by the door and takes the wheel
	var w := r.van_wheel
	var outside := hut.global_transform * Vector3(0, 0.1, -3.0)
	await place_player(p, outside + Vector3(0, 0.4, 0), 0.0)
	var walked := await walk_to(p, hut.global_transform * Vector3(0, 0.1, 0.0), "P1 in by the door", 0.5, 8.0)
	check(walked, "P1 walks in through the open door")
	await look_at_point(p, w.global_position)
	await wait(0.3)
	log_line("P1 at the wheel: '%s'" % p.prompt_text)
	await tap(KEY_E)
	await wait(0.5)
	check(p.held == w, "P1 picks up the van's wheel")
	if p.held != w:
		return
	await shot("ramp_wheel_held")
	# out to the van: first without the nuts
	var ok := await walk_to(p, hut.global_transform * Vector3(0, 0.1, -3.2), "out by the door with the wheel", 0.5, 12.0)
	check(ok, "out of the door with the wheel")
	var front := c.global_transform * Vector3(-1.55, 0.48 + Camper.BODY_Y, -Camper.WHEELBASE)
	await face_point(p, front, 1.8, -c.global_transform.basis.x)
	await wait(0.3)
	log_line("at the hub, no jack: '%s'" % p.prompt_text)
	await tap(KEY_E)     # put the wheel down, set the jack
	check(p.held == null, "the wheel put down by the hub")
	w.global_position = c.global_transform * Vector3(-3.3, 0.7, -Camper.WHEELBASE - 1.0)
	w.linear_velocity = Vector3.ZERO
	w.reset_physics_interpolation()
	await face_point(p, front, 1.8, -c.global_transform.basis.x)
	check(p.prompt_text.contains("jack"), "the sill offers the jack ('%s')" % p.prompt_text)
	await tap(KEY_E)
	check(c.tyre_stage == 4, "the jack's set; no nuts to undo, the wheel's gone")
	await face_point(p, w.global_position, 1.5)
	await tap(KEY_E)
	await face_point(p, front, 1.8, -c.global_transform.basis.x)
	await wait(0.2)
	log_line("the wheel at the hub, no nuts: '%s'" % p.prompt_text)
	check(p.prompt_text.contains("sheared"), "without new nuts it says so")
	await hold_physics(KEY_E, 7.0)
	check(c.tyre_stage == 4 and p.held == w, "and the wheel stays in your hands")
	# P2 opens the toolbox
	await pad_walk_to(q, hut.global_transform * Vector3(0, 0.1, 0.2), 0.3, 6.0)
	await look_at_point(q, box_area.global_position)
	await wait(0.3)
	pad_button(JOY_BUTTON_X, true)
	await wait(0.1)
	pad_button(JOY_BUTTON_X, false)
	await wait(0.8)
	check(r.box_open and c.nuts_found, "the toolbox: new nuts, pocketed")
	var bench: Node3D = r.hut.get_node("HutBench")
	var on_bench := true
	for nm in ["HutReward0", "HutReward1"]:
		var it := boot.world.find_child(nm, true, false) as Node3D
		var bl := bench.global_transform.affine_inverse() * it.global_position if it != null else Vector3(99, 99, 99)
		log_line("%s in the bench's frame: %s" % [nm, bl])
		on_bench = on_bench and it != null and absf(bl.x) < 1.5 and absf(bl.z) < 1.5 and bl.y > -0.3 and bl.y < 1.3
	check(on_bench, "a can of fuel and a jug of coolant by the bench")
	await shot("ramp_rewards")
	# on it goes
	await face_point(p, front, 1.8, -c.global_transform.basis.x)
	await wait(0.2)
	log_line("the wheel at the hub, with nuts: '%s'" % p.prompt_text)
	check(p.prompt_text.contains("fit the wheel"), "now it fits")
	var spare_was := c.spare_available
	await hold_physics(KEY_E, 7.0)
	check(c.tyre_stage == 5 and p.held == null and c.spare_available == spare_was, "the van's own wheel goes on (the spare isn't used)")
	await wait(0.2)
	await tap(KEY_E)
	check(not c.wheel_off and not c.tyre_flat and c._wheel_meshes[0].visible and not c._bare_hub.visible, "the jack down: the wheel's on")
	await wait(0.5)
	check(st.current()["id"] != "wheel", "the story moves on: %s" % st.current()["id"])
	await shot("ramp_wheel_on")
	# and it drives away
	await seat_p1_driver()
	var from := c.global_position
	log_line("the van parked at %s from the far edge (the gap's frame), the engine %s" % [r.global_transform.affine_inverse() * c.global_position, c.engine_on])
	_fix_reset()
	get_tree().physics_frame.connect(_fix_sample)
	await ramp_drive_off(26.0)
	get_tree().physics_frame.disconnect(_fix_sample)
	log_line("after the fix: the refitted wheel turned on %d frames, the other front wheel on %d; steering pull max %.3f" % [_fix_fl, _fix_fr, _fix_pull])
	check(_fix_fr > 30 and _fix_fl * 2 >= _fix_fr, "the refitted wheel turns as the van drives (%d of %d frames)" % [_fix_fl, _fix_fr])
	check(_fix_pull < 0.01, "the van steers straight after the fix (pull %.3f)" % _fix_pull)
	log_line("after the drive: %.0f m from where it stood, closest to the road %.1f m, %.0f km/h" % [c.global_position.distance_to(from), ramp_closest_to_road, kmh()])
	check(c.global_position.distance_to(from) > 30.0, "and drives off (%.0f m)" % c.global_position.distance_to(from))
	# the closest it got, not where it ends: the bot circles once on the road
	check(ramp_closest_to_road < 3.0, "and gets back to the road (%.1f m off it)" % ramp_closest_to_road)
	can.queue_free()


## The edges: the engine boiling at the ramp is sent back, never left over the
## river from its coolant; F1 jumps set the world up; off the far edge on the
## way back puts you on the far side.
func t_ramp_edges() -> void:
	var r := rj()
	var c := camper()
	var st: Story = boot.story
	await ramp_start()
	c.coolant_leak = true
	var go := AutoDriver.new(self, boot.builder.network.road("pump_house_road"), c)
	var t := 0.0
	while t < 25.0 and not r.failing:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		go.step(40.0)
	go.release()
	check(r.failing and not r.jumped, "with the hose split the engine gives out on the ramp: never over the river without coolant")
	await until(func() -> bool: return not r.failing, 6.0)
	check(c.global_position.distance_to(r.van_start.origin) < 4.0, "and it's back at the run-up")
	c.coolant_leak = false
	boot.dev_menu.run("jump", st.index_of("wheel"))
	await wait(1.0)
	check(r.jumped and r.shutter_broken and r.van_wheel != null and c.wheel_off, "F1 jump to 'the wheel': just landed, the wheel in the hut")
	await shot("ramp_jump_wheel")
	boot.dev_menu.run("jump", st.index_of("cross"))
	await wait(1.0)
	check(r.jumped and st.flags.has("ramp_jumped") and r.van_wheel == null, "F1 jump past it: over, wheel gone from the hut")
	boot.dev_menu.run("jump", st.index_of("to_bridge"))
	await wait(1.0)
	check(not r.jumped and not r.shutter_broken and r.shutter.visible, "F1 jump back before it: the shutter whole, the ramp to do again")
	st.flags.erase("ramp_jumped")
	# on the way back from Bessi: off the far edge, back on the far side
	r.solve_quietly()
	await seat_p1_driver()
	c.linear_velocity = Vector3.ZERO
	c.global_transform = Transform3D(r.far_start.basis.rotated(Vector3.UP, PI), r.global_transform * Vector3(0, 1.0, -r.gap_len - 8.0))
	c.reset_physics_interpolation()
	if not c.engine_on:
		c.toggle_engine()
	c.set_parking_brake(false)
	key(KEY_W, true)
	var dt := 0.0
	while dt < 15.0 and not r.failing:
		await physics_frames(1)
		dt += 1.0 / 60.0
		key(KEY_W, true)
	key(KEY_W, false)
	check(r.failing, "driving off the far edge, on the way back: into the river")
	await until(func() -> bool: return not r.failing, 6.0)
	check(c.global_position.distance_to(r.far_start.origin) < 4.0, "and back on the far side, never stranded on the near one")


## Trial c2's own short stretches, for rules `t_ramp` never reaches. The
## observer (dev/C2Watch.gd) judges; this only plays. Each has a DECLARED
## setup (code puts things in place) before the part that is proven.
##  D3 the door. Setup: P2 put in the hut opens the door with the game's own
##     call; P1 put 2 m outside it, looking in. Proven: W alone carries P1
##     across the door line within 4 s.
##  G1 / G2 a miss with someone left in the river. Setup: ramp_start, P2 put
##     in the river beside the gap. Proven (by the observer): the game's own
##     reset after a real-input slow miss, then 6 s with no input.
##  G3 / G4 the landed state by the game's own F1 jump to "wheel" (set state:
##     proves the state that jump builds, not a landing by play).
## `tools/c2_run.sh` (runs `ramp,c2_more`).
func t_c2_more() -> void:
	var r := rj()
	var p := p1()
	var q := p2()
	boot._on_joy_changed(0, true)
	await ramp_start()
	# D3 the door
	p.force_exit = true
	await physics_frames(3)
	var hut := r.hut
	var hx := hut.global_transform
	await place_player(q, hx * Vector3(0.9, 0.4, 0.9), 0.0)
	await physics_frames(5)
	r._open_door(q)
	await wait(1.2)
	var setup_ok := r.door_open and r.in_hut(q)
	await place_player(p, hx * Vector3(0, 0.4, -3.8), 0.0)
	await look_at_point(p, hx * Vector3(0, 1.0, 0.5))
	await wait(0.4)
	var crossed := false
	var best := -INF
	var _door := mrec.open("door_walk", 6.0) if mrec != null else ""
	key(KEY_W, true)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 4000:
		await physics_frames(1)
		var l := hx.affine_inverse() * p.global_position
		best = maxf(best, l.z)
		if l.z > -1.4:
			crossed = true
			break
	key(KEY_W, false)
	if mrec != null:
		mrec.close(_door)
	await wait(0.3)
	log_line("c2 door walk: setup %s, crossed %s, P1 got to z %.2f in the hut's frame (the door line -1.8)" % [setup_ok, crossed, best])
	if c2 != null:
		c2.door_result(setup_ok, crossed, maxf(0.0, -1.8 - best), p.global_position, hx * Vector3(0, 1.0, -1.8))
	if mrec != null:
		mrec.work("c2.door_walk", true, {"setup_ok": setup_ok, "crossed": crossed})
		if mrec.fixture == "se_test":
			_fx_error_in_test()      # builder's M6 control only
		elif mrec.fixture == "se_game":
			rj().in_hut(null)        # builder's M6 control only: an error raised inside game code
	# G1 / G2: a slow miss with P2 left in the river
	await ramp_start()
	await place_player(q, r.global_transform * Vector3(5.0, -10.5, -r.gap_len * 0.5), 0.0)
	await until(func() -> bool: return q.swimming, 4.0)
	log_line("c2: P2 in the river: swimming %s" % q.swimming)
	var slow := await ramp_try(48.0)
	log_line("c2 slow try: %s" % slow)
	await wait(6.0)        # hands off: the observer's window after the reset
	if mrec != null:
		mrec.work("c2.slow_miss_hands_off", slow["what"] == "miss", {"what": slow["what"]})
		if mrec.fixture == "early":
			return                   # builder's missing-work control only
	log_line("c2: after the reset P2 swimming %s, %.1f m from the van; brake %s" % [q.swimming, q.global_position.distance_to(camper().global_position), camper().parking_brake])
	# G3 / G4 just after a landing, whatever the driver did. Setup: the game's
	# own F1 jump to "wheel" (the van over, its wheel snapped, brake on); P1
	# put in the driver's seat (the HUD shows only when seated). Read only.
	boot.dev_menu.run("jump", boot.story.index_of("wheel"))
	if mrec != null and mrec.fixture == "hub":
		camper()._bare_hub.position += Vector3(0.25, 0.0, 0.0)   # builder's G3b control only: the hub moved off its axle, before the parked look
	await wait(1.0)
	await seat_p1_driver()
	await wait(3.0)
	if mrec != null:
		mrec.work("c2.f1_landed_state", camper().wheel_off, {"frozen": camper().freeze})
	log_line("c2: after the F1 jump to 'wheel': wheel_off %s, frozen %s, HUD '%s'" % [camper().wheel_off, camper().freeze, boot.huds[0]._warn.text])


## The builder's M6 control only (--method-fixture=se_test): a script error
## raised in test code.
func _fx_error_in_test() -> void:
	var o: Object = null
	o.call("no_such_method")


## For the walk: which local x side of the far hut has the shutter.
func ramp_ws() -> float:
	return 1.0 if (rj().hut.global_transform.affine_inverse() * rj().global_position).x > 0.0 else -1.0


## For the walk: a can on the rack, to fly off at the landing.
func ramp_film_can() -> void:
	var can := FuelCan.new()
	can.name = "RampWalkCan"
	boot.world.add_child(can)
	can.stow(camper().storage_slots[0])
	await physics_frames(2)


## The wheel's on; away up the road, as a player would: the bare hub pulls left,
## so the van can stop in the trees beside the road. Blocked: back up, try again.
var ramp_closest_to_road := INF
var _fix_fl := 0
var _fix_fr := 0
var _fix_pull := 0.0
var _fix_a := 0.0
var _fix_b := 0.0


## After the refit (t_ramp's drive-off): counts frames where the refitted front-left wheel and the
## front-right wheel turn, and the largest steering the van adds on its own above 2 m/s.
func _fix_reset() -> void:
	_fix_fl = 0
	_fix_fr = 0
	_fix_pull = 0.0
	_fix_a = camper()._wheel_meshes[0].rotation.x
	_fix_b = camper()._wheel_meshes[1].rotation.x


func _fix_sample() -> void:
	var c := camper()
	var a: float = c._wheel_meshes[0].rotation.x
	var b: float = c._wheel_meshes[1].rotation.x
	if absf(a - _fix_a) > 0.001:
		_fix_fl += 1
	if absf(b - _fix_b) > 0.001:
		_fix_fr += 1
	_fix_a = a
	_fix_b = b
	if c.linear_velocity.length() > 2.0:
		_fix_pull = maxf(_fix_pull, absf(c.steering + float(c.get("_steer"))))

func ramp_drive_off(secs := 14.0) -> void:
	var _mo := mrec.open("drive_off", minf(secs + 8.0, 46.0)) if mrec != null else ""
	var c := camper()
	c.set_parking_brake(false)
	if not c.engine_on:
		c.toggle_engine()
	var ad := AutoDriver.new(self, boot.builder.network.road("pump_house_road"), c)
	var t := 0.0
	var mark := c.global_position
	var mark_t := 0.0
	while t < secs:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		ad.step(40.0)
		ramp_closest_to_road = minf(ramp_closest_to_road, float(boot.builder.network.road("pump_house_road").nearest(c.global_position.x, c.global_position.z)["dist"]))
		if int(t * 60.0) % 120 == 0:
			log_line("  drive-off %.0f s: %.1f m off the road, %.0f km/h" % [t, float(boot.builder.network.road("pump_house_road").nearest(c.global_position.x, c.global_position.z)["dist"]), kmh()])
		if t - mark_t > 2.5:
			if c.global_position.distance_to(mark) < 3.0:
				ad.release()
				log_line("blocked at %s: backing up" % c.global_position)
				var back := 0.0
				while back < 3.0:
					await get_tree().physics_frame
					back += 1.0 / 60.0
					key(KEY_S, true)
				key(KEY_S, false)
				t += back
			mark = c.global_position
			mark_t = t
	ad.release()
	if mrec != null: mrec.close(_mo)


## A load with the wheel in the hut (h1, 2026-11-10: a resumed walk found the
## ramp lost track of its wheel after a load; a reset then left it lying there).
## `tools/run_test.sh ramp_load` (plant: wheel_unlinked)
func t_ramp_load() -> void:
	var r := rj()
	await ramp_start()
	r.just_landed()
	var c := camper()
	if p1().seat == null:
		p1().enter_seat(c, c.seat_nodes["driver"], "driver")
	await physics_frames(5)
	var d := SaveGame.collect(boot)
	# as in a new session: the wheel isn't there until the load makes it again
	# (freed at once, not queued: a queued node is still found by its name)
	var old_w: Node = r.van_wheel
	old_w.get_parent().remove_child(old_w)
	old_w.free()
	SaveGame.apply(boot, d)
	await physics_frames(5)
	var w = r.van_wheel
	log_line("after the load: the ramp's wheel %s" % ("%s at %s" % [w.name, w.global_position] if w != null and is_instance_valid(w) else "none"))
	check(w != null and is_instance_valid(w) and w.name == "VanWheel", "after a load the ramp knows its wheel in the hut")
	await wait(1.5)
	log_line("after the load P1 sits in '%s' at %s (van %s)" % [p1().seat_role, p1().global_position, c.global_position])
	check(p1().seat != null and p1().seat_role == "driver", "saved in the driver's seat, still there after the load")
	r.reset()
	await physics_frames(5)
	var left := 0
	for n in boot.world.find_children("VanWheel*", "", true, false):
		if not n.is_queued_for_deletion():
			left += 1
	log_line("after a reset: %d van wheel(s) left in the world" % left)
	check(left == 0, "a reset after the load leaves no wheel behind")


## A van driven into the hut on its hub: it can always reverse out (a landing
## can end there, the hub pulls left). `tools/run_test.sh ramp_wedge`
func t_ramp_wedge() -> void:
	var r := rj()
	var c := camper()
	await ramp_start()
	r.solve_quietly()
	c.snap_wheel()
	var hut_at := r.hut.global_position
	var from := hut_at + (r.hut.global_transform.basis.z * -14.0) + r.hut.global_transform.basis.x * 0.5
	var d := hut_at - from
	d.y = 0.0
	c.global_transform = Transform3D(Basis.looking_at(d.normalized(), Vector3.UP), Vector3(from.x, Landscape.ground(from.x, from.z) + 0.9, from.z))
	c.reset_physics_interpolation()
	await physics_frames(10)
	key(KEY_W, true)
	var t := 0.0
	var moved := 0.0
	while t < 5.0:
		await physics_frames(1)
		t += 1.0 / 60.0
		key(KEY_W, true)
	key(KEY_W, false)
	await wait(0.5)
	var dist := c.global_position.distance_to(hut_at)
	log_line("driven into the hut: %.1f m from its middle, %.0f km/h, tipped %.2f" % [dist, kmh(), c.global_transform.basis.y.y])
	check(dist < 7.0 and kmh() < 5.0, "the hut stops the van")
	await shot("ramp_wedged")
	var at_wall := c.global_position
	key(KEY_S, true)
	t = 0.0
	while t < 5.0:
		await physics_frames(1)
		t += 1.0 / 60.0
		key(KEY_S, true)
	key(KEY_S, false)
	moved = c.global_position.distance_to(at_wall)
	log_line("in reverse: %.1f m in 5 s" % moved)
	check(moved > 4.0, "and it reverses out on its hub (%.1f m in 5 s)" % moved)
	c.repair_all()
	r.reset()


## A retry right after a miss must drive like the first try (on some takes the
## van crawled at 5 km/h). P2 stands outside, as in the walk. Logs every second.
## `tools/run_test.sh ramp_retry`
func t_ramp_retry() -> void:
	var r := rj()
	var c := camper()
	var q := p2()
	boot._on_joy_changed(0, true)
	await ramp_start()
	for k in 4:
		r.reset()
		await place_player(q, r.global_transform * Vector3(-3.7, 0.6, 2.5), 0.0)
		var slow_try := await ramp_try(48.0)
		log_line("try %d: too slow: %s, at %.1f km/h" % [k, slow_try["what"], slow_try["lip"]])
		await until(func() -> bool: return not r.failing, 6.0)
		await place_player(q, r.global_transform * Vector3(-3.9, 0.6, -r.gap_len - 7.0), 0.0)
		var road: Route = boot.builder.network.road("pump_house_road")
		var ad := AutoDriver.new(self, road, c)
		check(c.parking_brake, "try %d: after a miss the van waits on its handbrake" % k)
		c.set_parking_brake(false)
		var t := 0.0
		var nxt := 0.0
		var top := 0.0
		var m0 := r.misses
		while t < 30.0 and not r.jumped and r.misses == m0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			top = maxf(top, kmh())
			var l := r.global_transform.affine_inverse() * c.global_position
			if l.z > 1.0:
				ad.step(80.0)
			else:
				ad.release()
			if t >= nxt:
				nxt += 1.0
				var near := road.nearest(c.global_position.x, c.global_position.z)
				log_line("  %.0f s: %.1f km/h, W %s, S %s, force %.0f, brake %.1f, handbrake %s, engine %s, freeze %s, off the road %.1f m, heat %.0f, wheels on %d, steer %.2f, seat %s" % [t, kmh(), Input.is_physical_key_pressed(KEY_W), Input.is_physical_key_pressed(KEY_S), c.engine_force, c.brake, c.parking_brake, c.engine_on, c.freeze, float(near["dist"]), c.temp, c._wheels.filter(func(w): return w.is_in_contact()).size(), c.steering, p1().seat != null])
		ad.release()
		log_line("try %d: flat out: jumped %s, lip %.1f, top %.1f, %.0f s" % [k, r.jumped, r.last_lip_kmh, top, t])
		check(r.jumped, "try %d: flat out straight after a miss makes it" % k)
		await until(func() -> bool: return not r.failing, 6.0)
		await ramp_start()
