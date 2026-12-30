class_name NetCoop
extends Node

## Online co-op TEST (2026-12-05, branch pc/2026-12-05-online-coop-test): two games on two PCs (or two windows on
## one) play together. Only with `-- --net=host` or `-- --net=join[=<ip>]`; without them nothing here exists and
## split-screen is unchanged.
##
## The host is the authority: its game runs everything (players, van, puzzles). The joining game:
##   - sends its controls every physics tick (RemoteInput on the host reads them like a local pad);
##   - looks around at once on its own screen (the look angles go to the host as absolute values);
##   - runs no simulation of its own (its world is switched off) and shows the host's snapshots (30 a second),
##     drawn INTERP_S behind the newest one so motion is smooth between them;
##   - EXCEPT Player 2's own body on foot (prediction, 2026-12-05): it walks at once on this screen with the same
##     movement code as the host's (PlayerRig._walk, `net_predict`), one numbered step per physics tick. The host
##     uses the same steps one per tick (RemoteInput's queue) and sends back which step its Player 2 is after, with
##     where it is. The joiner restarts from there and replays its later steps (`_reconcile`): a small difference is
##     blended out on the camera over ~0.1 s, a big one (a teleport, a seat) snaps;
##   - and the van while Player 2 drives it (see `_van_*`).
## `--lag=<ms>` adds a fake round trip (half each way, with a little jitter) to every packet, both sides.
## `--nettest` makes both games play a fixed script (scripts/net/NetScript.gd) and log what each one shows.
##
## THE SEAM: `_make_peer()` is the only code that knows the connection type (ENet over an IP here). A Steam lobby
## peer (GodotSteam's SteamMultiplayerPeer, Spacewar app 480 for testing) replaces just that function later; the
## sync below only uses `multiplayer` and rpc.

const PORT := 24565
const SNAP_HZ := 30.0
const WORLD_SEED := 20261230         ## both games build the same world from it (Boot)
const INTERP_S := 0.10
const LOG_DIR := "user://net"

var boot: Boot
var is_host := false
var join_ip := "127.0.0.1"
var port := PORT
var lag_ms := 0.0                    ## round trip added on purpose
var jitter_ms := 0.0
var test_mode := false
var capture := false                 ## --netcapture: save the window as JPG frames (the video)
var other := 0                       ## the other game's peer id
var connected := false
var in_lobby := false                ## the lobby page is up (waiting for the other player / the host's Start)
var failed := false                  ## the joiner couldn't reach the host
var lobby_note := ""                 ## why we're back in the lobby ("The other player left.")
var fail_reason := ""                ## why the connection couldn't open (shown in the lobby)
var use_steam := false               ## through Steam (SteamLink) instead of an address
var steam_lobby := 0                 ## the Steam lobby we made / joined
var _steam_target := 0               ## the joiner: the friend's lobby to join
var invite_note := ""                ## "Invite sent to ..." on the lobby page
var me := 0                          ## my player index: host 0, joiner 1

var _out: Array = []                 ## [due, method, args] packets held back by the fake lag
var _last_due := 0.0
var _bytes_out := 0
var _bytes_in := 0
var _kb_out := 0.0
var _kb_in := 0.0
var _snaps_in := 0
var _snap_rate := 0.0
var _rate_t := 0.0
var rtt_ms := -1.0
var _ping_t := 0.0

# what both games list the same way (built once, sorted by path)
var mirror: NetMirror = null          ## the real world (null on the small test map): everything in it that changes
var bodies: Array = []               ## loose RigidBody3D items
var works: Array = []                ## Workable (the shutter)
var wheels: Array = []               ## the van's VehicleWheel3D

# host
var remote: RemoteInput
var host_epoch := 0                  ## bumped whenever the host itself moves P2's view (seat, teleport)
var _p2_seat: Node = null
var _snap_acc := 0.0
var _snap_seq := 0
var phase := "connect"               ## the test script's phase, shown and sent in every snapshot

# joiner
var _snaps: Array = []               ## [host time, snapshot] oldest first
var _offset := 0.0                   ## host clock - my clock, minus the one-way delay (from the snapshots)
var _offset_ok := false
var my_yaw := 0.0
var my_pitch := 0.0
var my_seat_yaw := 0.0
var _epoch := -1
var local_dev: InputDevice
var _press_count := {}
var _gate_was := WheelInput.NO_GATE  ## where my gear lever stands
var _gate_cl := -1.0                 ## my clutch when it last moved: after a gap the host sees the pedal already up
var _rim_count := {}                  ## like _press_count, only for presses on the racing wheel
var _in_seq := 0
## Every input packet also carries the steps before it: a lost one (unreliable, and an older packet arriving after a
## newer one is dropped) left the host one step behind my prediction, a 7 cm correction each time (2026-12-05: 38 in
## one walk at 0 ms lag, each right after a step number the host never got).
const INPUT_REDUNDANCY := 3
var _sent: Array = []
var starved := 0                     ## frames drawn with no newer snapshot to move towards
var _role_was := ["", ""]
var view_delay_ms := 0.0             ## how old what I see is (one-way delay + INTERP_S), from the clocks

# joiner: Player 2's own body, predicted (see the header)
const SNAP_M := 1.0                  ## a correction bigger than this snaps instead of blending
const BLEND_S := 0.1                 ## a small correction fades out on the camera with this time constant
const AGREE_M := 0.002               ## the host's state this close to my step's: nothing to correct
var predicting := false
var _hist: Array = []                ## {q, rec, s}: my recorded steps (s = my state after it), oldest first
var _auth: Array = []                ## Player 2 as the host has it in the newest snapshot (see _build_snap "a")
var _auth_new := false
var _tick_dev := NetTickInput.new()
var _p2_prev := Vector3.ZERO         ## predicted body at the last two ticks (the camera draws between them)
var _p2_cur := Vector3.ZERO
var _p2_off := Vector3.ZERO          ## correction still being blended out on the camera
var corr_n := 0                      ## corrections (the host disagreed by more than AGREE_M)
var corr_snaps := 0
var corr_max := 0.0
var _corr_log: FileAccess
## host: P1 where it is DRAWN each frame while walking (between ticks, wall clock): the local smoothness baseline
var _view_log: FileAccess
var _results: FileAccess

var label: Label
var _log: FileAccess
var _log_t := 0.0
var _probe := {}                     ## name -> {t, from, what}
var script_node: Node
var _frame_t := 0.0
var _frame_n := 0
var _frames_dir := ""


## Set by the title menu's "Play online" (Boot._start_online) before the scene reloads: "host" or "join=<ip>".
## Static, so it survives the reload; it stands in for the `--net=` launch flag.
static var menu_mode := ""
const PREFS_FILE := "user://online.cfg"      ## the online menu's choices: the address to join, the controls
const RELEASE_KEY := KEY_ALT                  ## lets the mouse out of the window (a click puts it back)


static func wanted() -> String:
	if menu_mode == "off":
		return ""                    # left an online game: back to the title menu, whatever the launch flags said
	if menu_mode != "":
		return menu_mode.get_slice("=", 0)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--net="):
			return a.get_slice("=", 1)
	return ""


static func _pref(key: String, fallback: String) -> String:
	var c := ConfigFile.new()
	c.load(PREFS_FILE)
	return str(c.get_value("online", key, fallback))


static func _set_pref(key: String, value: String) -> void:
	var c := ConfigFile.new()
	c.load(PREFS_FILE)
	c.set_value("online", key, value)
	c.save(PREFS_FILE)


## The last address typed in "Join a game" (this PC by default).
static func saved_address() -> String:
	return _pref("address", "127.0.0.1")


static func save_address(a: String) -> void:
	_set_pref("address", a)


## What this PC's player plays with online: "kbm" (keyboard + mouse) or "pad" (a controller). `--netinput=` overrides.
static func saved_controls() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--netinput="):
			return a.get_slice("=", 1)
	return _pref("controls", "kbm")


static func save_controls(c: String) -> void:
	_set_pref("controls", c)


static func controls_name(c: String) -> String:
	return "Controller" if c == "pad" else "Keyboard + mouse"


## This PC's player's device, as chosen in the menu. A controller: the first one plugged in.
static func make_local_device() -> InputDevice:
	if saved_controls() == "pad":
		var pads := InputDevice.gamepads()
		if pads.size() > 0:
			return InputDevice.gamepad(pads[0])
		# none yet: the number the next one plugged in will get (not a wheel's)
		var free := 0
		while free in Input.get_connected_joypads():
			free += 1
		return InputDevice.gamepad(free)
	return InputDevice.keyboard()


static func now() -> float:
	return Time.get_unix_time_from_system()


var _sim_t0 := -1.0

## The host's simulation clock (the PC clock at the first tick plus physics ticks since): what a snapshot shows is
## exactly this far into the game, whenever the tick happened to run. Stamping with the PC clock made ~8 % of the
## joiner's frames uneven (several ticks run back to back in one drawn frame).
func sim_now() -> float:
	var tick := 1.0 / float(Engine.physics_ticks_per_second)
	if _sim_t0 < 0.0:
		_sim_t0 = now() - Engine.get_physics_frames() * tick
	return _sim_t0 + Engine.get_physics_frames() * tick


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	if menu_mode != "" and menu_mode != "off":
		args.append("--net=" + menu_mode)
	for a in args:
		if a.begins_with("--net="):
			var parts := a.substr(6).split("=")
			is_host = parts[0] in ["host", "steamhost"]
			use_steam = parts[0].begins_with("steam")
			if parts[0] == "steamjoin" and parts.size() > 1:
				_steam_target = int(parts[1])
			elif not is_host and parts.size() > 1 and parts[1] != "":
				join_ip = parts[1]
		elif a.begins_with("--lag="):
			lag_ms = float(a.substr(6))
		elif a == "--nettest" or a == "--netopen":
			test_mode = true
		elif a.begins_with("--netport="):
			port = int(a.substr(10))      # several test pairs side by side
		elif a == "--netcapture":
			capture = true
		elif a.begins_with("--vanmode="):
			van_mode = a.substr(10)
		elif a == "--nopredict":
			no_predict = true
			van_mode = "interp"
	jitter_ms = lag_ms * 0.1
	me = 0 if is_host else 1
	if not test_mode and not boot.free_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE   # the mouse is yours until you click into this window
	_list_things()
	if boot.gym == "":
		bodies.clear()                # the mirror has them, and all the rest
		works.clear()
		mirror = NetMirror.new()
		mirror.setup(self)
		add_child(mirror)
		if is_host:
			randomize()               # built alike; what happens in it is new each time
	_setup_devices()
	_setup_view()
	_build_label()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(LOG_DIR))
	var tag := "%s_lag%d" % ["host" if is_host else "join", int(lag_ms)]
	_log = FileAccess.open("%s/%s.csv" % [LOG_DIR, tag], FileAccess.WRITE)
	_results = FileAccess.open("%s/results_%s.txt" % [LOG_DIR, tag], FileAccess.WRITE)
	if is_host:
		_log.store_line("wall,phase,van_x,van_z,van_kmh,p1_x,p1_z,p2_x,p2_z,shutter")
		_view_log = FileAccess.open("%s/hostview_lag%d.csv" % [LOG_DIR, int(lag_ms)], FileAccess.WRITE)
		_view_log.store_line("wall,phase,p1_x,p1_z")
	else:
		_log.store_line("wall,phase,van_x,van_z,p1_x,p1_z,p2_x,p2_z,shutter,starved,rtt,predicting")
		_corr_log = FileAccess.open("%s/corr_lag%d.csv" % [LOG_DIR, int(lag_ms)], FileAccess.WRITE)
		_corr_log.store_line("wall,phase,what,err_at_tick,shift,snapped,replayed")
	if capture:
		_frames_dir = "%s/frames_%s" % [LOG_DIR, tag]
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_frames_dir))
		for f in DirAccess.get_files_at(_frames_dir):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(_frames_dir + "/" + f))
	if not is_host:
		# the joining game simulates nothing: the host's snapshots place everything
		boot.world.process_mode = Node.PROCESS_MODE_DISABLED
		boot.world.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # placed per drawn frame here
		if boot.story != null:
			boot.story.process_mode = Node.PROCESS_MODE_DISABLED
		_keep_collision(boot.world)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_gone)
	multiplayer.connected_to_server.connect(func(): _on_peer_connected(1))
	multiplayer.connection_failed.connect(func():
		_note("connection failed")
		if test_mode and mirror != null:              # both games load at once: the host may be the slower one
			multiplayer.multiplayer_peer = _make_peer()
			return
		failed = true
		boot._refresh_overlay())
	if use_steam:
		if SteamLink.start():
			_steam_begin()
		else:
			_open_failed(SteamLink.why)
			return
	else:
		var peer := _make_peer()
		if peer == null:
			_open_failed("another game on this PC is already hosting" if is_host else "could not open the connection")
			return
		multiplayer.multiplayer_peer = peer
	if test_mode and mirror != null:
		if not is_host:
			script_node = load("res://scripts/net/NetHands.gd").new()
			script_node.set("net", self)
			add_child(script_node)
	elif test_mode:
		script_node = load("res://scripts/net/NetScript.gd").new()
		script_node.name = "NetScript"
		script_node.set("net", self)
		add_child(script_node)
	if use_steam:
		_note("%s through Steam" % ("hosting" if is_host else "joining lobby %d" % _steam_target))
	else:
		_note("%s, port %d, fake round trip %d ms" % ["hosting" if is_host else "joining " + join_ip, port, int(lag_ms)])
	if test_mode and mirror != null:
		boot._in_game()
		only_my_view()
	if not test_mode:
		in_lobby = true                 # the scripted test plays straight away
		boot.enter_lobby()


func _open_failed(reason: String) -> void:
	_note("could not open the connection: " + reason)
	failed = true
	fail_reason = reason
	if not test_mode:
		in_lobby = true
		boot.enter_lobby()


# --- Steam (SteamLink): a friends-only lobby; its owner is the host, the joiner connects to the owner's Steam ID ---

func _steam_begin() -> void:
	var st := SteamLink.steam()
	if is_host:
		st.connect("lobby_created", _on_steam_lobby_created)
		st.call("createLobby", SteamLink.LOBBY_FRIENDS_ONLY, 2)
	else:
		st.connect("lobby_joined", _on_steam_lobby_joined)
		st.call("joinLobby", _steam_target)


func _on_steam_lobby_created(result: int, lobby_id: int) -> void:
	if result != SteamLink.RESULT_OK:
		_open_failed("Steam could not make a lobby (result %d)" % result)
		return
	steam_lobby = lobby_id
	var peer: MultiplayerPeer = ClassDB.instantiate("SteamMultiplayerPeer")
	var err: int = peer.call("create_host", 0)
	if err != OK:
		_open_failed("Steam could not host (%s)" % error_string(err))
		return
	multiplayer.multiplayer_peer = peer
	_note("Steam lobby %d ready" % lobby_id)
	boot._refresh_overlay()


func _on_steam_lobby_joined(lobby_id: int, _permissions: int, _locked: bool, response: int) -> void:
	if response != SteamLink.ENTER_SUCCESS:
		_open_failed("could not join the lobby (it may be full or closed; Steam code %d)" % response)
		return
	steam_lobby = lobby_id
	var owner := int(SteamLink.steam().call("getLobbyOwner", lobby_id))
	var peer: MultiplayerPeer = ClassDB.instantiate("SteamMultiplayerPeer")
	var err: int = peer.call("create_client", owner, 0)
	if err != OK:
		_open_failed("Steam could not connect (%s)" % error_string(err))
		return
	multiplayer.multiplayer_peer = peer
	_note("in Steam lobby %d, connecting to %s" % [lobby_id, SteamLink.name_of(owner)])
	boot._refresh_overlay()


## Invite a friend into our Steam lobby: they get it in Steam chat; accepting it brings them in.
func steam_invite(friend_id: int, friend_name: String) -> void:
	if steam_lobby == 0:
		return
	var sent := bool(SteamLink.steam().call("inviteUserToLobby", steam_lobby, friend_id))
	invite_note = ("Invite sent to %s. They accept it in Steam chat with the game open (or pick Play online > Join)." % friend_name) if sent else "Steam could not send the invite to %s." % friend_name
	print("[steam] invite to %s (%d): %s" % [friend_name, friend_id, "sent" if sent else "FAILED"])


func _exit_tree() -> void:
	if use_steam and SteamLink.ok:
		var st := SteamLink.steam()
		if st.is_connected("lobby_created", _on_steam_lobby_created):
			st.disconnect("lobby_created", _on_steam_lobby_created)
		if st.is_connected("lobby_joined", _on_steam_lobby_joined):
			st.disconnect("lobby_joined", _on_steam_lobby_joined)
		if steam_lobby != 0:
			st.call("leaveLobby", steam_lobby)
			steam_lobby = 0


## THE SEAM (see the header): the one place that picks the connection. Swap ENet for a Steam peer here.
func _make_peer() -> MultiplayerPeer:
	var p := ENetMultiplayerPeer.new()
	var err := p.create_server(port, 1) if is_host else p.create_client(join_ip, port)
	if err != OK:
		push_error("[net] ENet %s failed: %s" % ["server" if is_host else "client", error_string(err)])
		return null
	return p


func _on_peer_connected(id: int) -> void:
	if connected and other == id:
		return                        # the guest hears of it twice
	other = id
	connected = true
	lobby_note = ""
	_note("connected to peer %d" % id)
	if not is_host and mirror != null:
		send(&"rx_event", ["world", mirror.marks()])
	if not is_host and local_dev != null:
		send(&"rx_event", ["p2_controls", local_dev.kind])   # the host writes Player 2's hints with these buttons
	boot._refresh_overlay()


func _on_peer_gone(_id: int) -> void:
	connected = false
	_out.clear()
	_last_due = 0.0
	if is_host and not Plant.on("stale_rejoin"):
		# The next joiner starts packet and press counts from one.
		_reset_remote()
	_note("the other game left")
	if test_mode:
		return
	# back to the lobby: the host can wait for a player to join again, the joiner can only leave
	lobby_note = "Player 2 left the game." if is_host else "The host left the game."
	in_lobby = true
	boot.enter_lobby()


# --- the lobby ------------------------------------------------------------------------

## The lobby page's lines (Boot draws them): who's here and what we're waiting for.
func lobby_status() -> String:
	var you := "[color=#ffcf6b](you)[/color]"
	var here := "[color=#7dff9a]joined[/color]"
	var waiting := "[color=#aaaaaa]waiting...[/color]"
	var p1 := "Player 1 (host)   " + (you if is_host else here)
	var p2 := "Player 2   " + (you if not is_host else (here if connected else waiting))
	if use_steam and SteamLink.ok:
		var other_name := _other_steam_name()
		p1 = "Player 1 (host)   %s  %s" % [SteamLink.my_name() if is_host else other_name, you if is_host else here]
		p2 = "Player 2   %s  %s" % [SteamLink.my_name() if not is_host else other_name, you if not is_host else (here if connected else waiting)]
	var line := ""
	if failed:
		line = "Could not %s: %s. Leave and try again." % ["start hosting" if is_host else "join", fail_reason if fail_reason != "" else "no answer from the host" + ("" if use_steam else " at " + join_ip)]
	elif is_host and use_steam and steam_lobby == 0:
		line = "Making a Steam lobby..."
	elif is_host:
		line = "Player 2 is here. Start when you're both ready." if connected else "Waiting for Player 2 to join..."
	elif lobby_note != "" and not connected:
		line = "Leave to go back to the main menu."
	else:
		line = "Connected. Waiting for the host to start." if connected else ("Joining through Steam ..." if use_steam else "Connecting to %s ..." % join_ip)
	var note := "[color=#ff9a6b]%s[/color]\n" % lobby_note if lobby_note != "" else ""
	var addr := ""
	if is_host and use_steam:
		addr = "\n[color=#aaaaaa]Invite a friend below, or they open Play online > Join.[/color]"
		if invite_note != "":
			addr += "\n[color=#7dff9a]%s[/color]" % invite_note
	elif is_host:
		addr = "\n[color=#aaaaaa]Your friend joins with this PC's address: %s (same Wi-Fi), 127.0.0.1 on this PC.[/color]" % _lan_address()
	return "%s%s\n%s\n\n%s%s" % [note, p1, p2, line, addr]


func _other_steam_name() -> String:
	if not connected or multiplayer.multiplayer_peer == null or not multiplayer.multiplayer_peer.has_method("get_steam_id_for_peer_id"):
		return ""
	return SteamLink.name_of(int(multiplayer.multiplayer_peer.call("get_steam_id_for_peer_id", other)))


func lobby_items() -> Array:
	if is_host and use_steam:
		return ["Start the game", "Invite a friend", "Leave to main menu"]
	return ["Start the game", "Leave to main menu"] if is_host else ["Leave to main menu"]


func lobby_pick(i: int) -> void:
	match String(lobby_items()[i]):
		"Start the game":
			if not connected:
				Sfx.play_ui("ui_back")       # nobody to play with yet
				return
			send(&"rx_event", ["lobby_start", null])
			_start_play()
		"Invite a friend":
			boot.steam_friends = SteamLink.friends_to_invite()
			boot._open_menu("steam_invite", "lobby")
		_:
			leave()


func _start_play() -> void:
	in_lobby = false
	lobby_note = ""
	boot.leave_lobby()


## Back to the title menu without quitting: close the connection and reload as the normal game.
func leave() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	menu_mode = "off"
	Boot.gym_request = ""
	boot.reload_with_loading("Back to the main menu...")


static func _lan_address() -> String:
	for a in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172."):
			return a
	return "(not found)"


func _note(s: String) -> void:
	print("[net] %s" % s)


## A line for NetAnalyze (user://net/results_<side>_lag<N>.txt).
func result_line(s: String) -> void:
	if _results != null:
		_results.store_line(s)
		_results.flush()


# --- setup -------------------------------------------------------------------------

func _list_things() -> void:
	var all: Array = []
	_walk(boot.world, all)
	all.sort_custom(func(a, b): return str(boot.world.get_path_to(a)) < str(boot.world.get_path_to(b)))
	for n in all:
		if n is VehicleWheel3D:
			wheels.append(n)
		elif n is RigidBody3D and not n is VehicleBody3D:
			bodies.append(n)
		elif n is Workable:
			works.append(n)


func _walk(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is RigidBody3D or c is Workable or c is VehicleWheel3D:
			out.append(c)
		_walk(c, out)


## The joiner's world is switched off, and a switched-off body leaves the physics (Godot's default): the predicted
## Player 2 would fall through the floor. Walls, floors and players stay solid (KEEP_ACTIVE: no scripts run, they
## only collide); loose items and the van become still, solid shapes where the snapshots put them (MAKE_STATIC).
## Areas stay out: a trigger firing here would run game logic on a game that must simulate nothing.
func _keep_collision(n: Node) -> void:
	for c in n.get_children():
		if c is RigidBody3D:
			(c as CollisionObject3D).disable_mode = CollisionObject3D.DISABLE_MODE_MAKE_STATIC
		elif c is StaticBody3D or c is CharacterBody3D:
			(c as CollisionObject3D).disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
		_keep_collision(c)


func _reset_remote() -> void:
	remote = RemoteInput.new()
	remote.net = self
	boot.devices[1] = remote
	boot.players[1].dev = remote
	boot.players[1].net_hold = false
	_van_q = 0


func _setup_devices() -> void:
	if is_host:
		_reset_remote()
		# the host plays Player 1 with what the menu chose (or the test script)
		var h: InputDevice = ScriptInput.new() if test_mode and mirror == null else InputDevice.keyboard() if test_mode else make_local_device()
		boot.devices[0] = h
		boot.players[0].dev = h
		local_dev = boot.devices[0]
	else:
		# the joiner plays Player 2 with what the menu chose (or the test script)
		var d: InputDevice = ScriptInput.new() if test_mode else make_local_device()
		boot.devices[1] = d
		boot.players[1].dev = d
		boot.devices[0].active = false
		if test_mode and mirror != null:
			d.kind = InputDevice.Kind.KBM          # the test's guest plays with a keyboard, as most do
		boot.kbm_owner = 1
		local_dev = d
	if boot.has_method("_attach_wheel"):
		boot.call("_attach_wheel")       # these are new devices: the racing wheel goes to local_dev
	_p2_seat = boot.players[1].seat
	for i in boot.huds.size():
		boot.huds[i]._who.text = "P%d  %s" % [i + 1, "online, this PC" if i == me else "online, the other PC"]


## Only this PC's player is on this screen.
func only_my_view() -> void:
	for i in boot.views.size():
		boot.views[i].visible = i == me
		boot.viewports[i].audio_listener_enable_3d = i == me


func _setup_view() -> void:
	for i in boot.views.size():
		boot.views[i].visible = i == me
		boot.viewports[i].audio_listener_enable_3d = i == me
	for p in boot.players:
		p.base_fov = Boot.FOV_SOLO
		if p.cam != null:
			p.cam.fov = Boot.FOV_SOLO
	if test_mode:
		AudioServer.set_bus_mute(0, true)


func _build_label() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	# bottom middle, clear of the HUD (its title top left, speed bottom left, hints bottom right); canvas is 1600x900
	label = Label.new()
	label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	label.offset_bottom = -96
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.55)
	bg.set_content_margin_all(8)
	label.add_theme_stylebox_override("normal", bg)
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", Color(1, 0.95, 0.6))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	label.add_theme_constant_override("outline_size", 5)
	layer.add_child(label)


# --- sending, with the fake lag -----------------------------------------------------

func send(method: StringName, args: Array) -> void:
	if not connected:
		return
	if lag_ms <= 0.0:
		_send_now(method, args)
		return
	var due := now() + lag_ms * 0.0005 + randf_range(-1.0, 1.0) * jitter_ms * 0.0005
	due = maxf(due, _last_due)          # held back, never reordered
	_last_due = due
	_out.append([due, method, args])


func _send_now(method: StringName, args: Array) -> void:
	if not connected or multiplayer.multiplayer_peer == null:
		return
	_bytes_out += var_to_bytes(args).size()
	callv("rpc_id", [other, method] + args)


func _flush() -> void:
	var t := now()
	while not _out.is_empty() and float(_out[0][0]) <= t:
		var o: Array = _out.pop_front()
		_send_now(o[1], o[2])


@rpc("any_peer", "call_remote", "unreliable_ordered")
func rx_input(ps: Array) -> void:
	_bytes_in += var_to_bytes([ps]).size()
	if remote != null:
		for p in ps:
			remote.feed(p)          # the ones it already has are skipped


@rpc("authority", "call_remote", "unreliable_ordered")
func rx_snap(s: Dictionary) -> void:
	_bytes_in += var_to_bytes([s]).size()
	_snaps_in += 1
	var t := float(s["t"])
	var o := t - now()                  # = clock difference - one-way delay
	# the smallest delay seen lately is the real one; later packets only ever arrive later
	if not _offset_ok or o > _offset:
		_offset = o
		_offset_ok = true
	else:
		_offset -= 0.0005                   # drift slowly, so a lasting change of delay is followed
	if _snaps.is_empty() or t > float(_snaps[-1][0]):
		_snaps.append([t, s])
		if s.has("a"):
			_auth = s["a"]
			_auth_new = true
		if s.has("v"):
			_van_on_snap(s)
	while _snaps.size() > 40:
		_snaps.pop_front()


@rpc("any_peer", "call_remote", "unreliable")
func rx_ping(t: float) -> void:
	send(&"rx_pong", [t])


@rpc("any_peer", "call_remote", "unreliable")
func rx_pong(t: float) -> void:
	rtt_ms = (now() - t) * 1000.0


@rpc("any_peer", "call_remote", "reliable")
func rx_event(what: String, data: Variant) -> void:
	if what == "lobby_start" and not is_host:
		_start_play()
		return
	if what == "headbutt" and not is_host:
		boot.story.flags["headbutt"] = true        # the host decides what a butt does; this game only knows of it
		Sfx.play3d("hit_wood", (boot.players[me] as PlayerRig).head.global_position, -2.0, 0.05, 1.25)
		return
	if what == "p2_controls" and is_host and remote != null:
		remote.shown_kind = int(data)
		_note("Player 2 plays with %s" % ("keyboard + mouse" if remote.shown_kind == InputDevice.Kind.KBM else "a controller"))
		return
	if what == "world" and is_host and mirror != null:
		mirror.guest_ready(int(data[0]), data[1])
		return
	if what == "answer":
		answers.append(data)
		return
	if script_node != null and script_node.has_method("on_event"):
		script_node.on_event(what, data)


## What the mirror has to say: every word of it arrives, in order.
@rpc("authority", "call_remote", "reliable")
func rx_news(what: String, data: Array) -> void:
	_bytes_in += var_to_bytes(data).size()
	if mirror != null and not is_host:
		mirror.hear(what, data)


var answers: Array = []              ## test only: what the guest's hands reported (NetHands)


# --- the loop -----------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_flush()
	if not connected:
		return
	if is_host:
		if mirror != null:
			mirror.host_tick()
		_snap_acc += delta
		if _snap_acc >= 1.0 / SNAP_HZ - 0.0001:
			_snap_acc = fmod(_snap_acc, 1.0 / SNAP_HZ)
			send(&"rx_snap", [_build_snap()])
		_van_q = remote.applied_q            # the van's state in the NEXT tick is after this tick's forces
		_van_spin = boot.camper.gearbox._spin     # drive() has already changed it this tick: kept with its step
		_log_t += delta
		if _log_t >= 1.0 / 60.0:
			_log_t = 0.0
			_log_host()
	else:
		var rec := NetTickInput.record(local_dev, my_yaw)
		if int(rec["wg"]) != _gate_was:
			_gate_was = int(rec["wg"])
			_gate_cl = float(rec["cl"])
		rec["wc"] = _gate_cl
		_send_input()
		_predict_tick(rec, delta)
		_van_tick(rec, delta)


## Only the window you're in plays (two games on one PC): when this window loses focus, its player stops reading
## the keyboard / controller / mouse, and starts fresh when you come back. The test script plays in the background.
var _had_focus := true


func _watch_focus() -> void:
	if test_mode or local_dev == null:
		return
	# plays only in the window you're in, and not while a menu (the lobby, pause) is up
	var focus := DisplayServer.window_is_focused() and boot.menu == ""
	if focus == _had_focus:
		return
	_had_focus = focus
	if focus:
		local_dev.take_over()
	else:
		local_dev.kept.clear()
		local_dev.active = false
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## The mouse starts free: a click in the game window locks it in (that click does nothing else); Alt lets it out
## again (to click the other game's window). A free mouse never turns the camera.
func _input(event: InputEvent) -> void:
	if test_mode or boot.free_mouse:
		return
	if event is InputEventMouseMotion and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and boot.menu == "":
		get_viewport().set_input_as_handled()     # a free mouse passing over the window doesn't turn the camera
		return
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == RELEASE_KEY:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE \
			and not get_tree().paused and boot.menu == "":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()     # this click only takes the mouse back: no throw


func _process(delta: float) -> void:
	_watch_focus()
	_flush()
	_ping_t -= delta
	if connected and _ping_t <= 0.0:
		_ping_t = 0.5
		send(&"rx_ping", [now()])
	_rate_t += delta
	if _rate_t >= 1.0:
		_kb_out = _bytes_out / 1024.0 / _rate_t
		_kb_in = _bytes_in / 1024.0 / _rate_t
		_snap_rate = _snaps_in / _rate_t
		_bytes_out = 0
		_bytes_in = 0
		_snaps_in = 0
		_rate_t = 0.0
	if not is_host:
		_local_look(delta)
		_p2_off *= exp(-delta / BLEND_S)
		if _p2_off.length() < 0.0005:
			_p2_off = Vector3.ZERO
		_apply_snaps()
		_place_camera()
		_log_join()
	elif _view_log != null and phase == "walk":
		var v1: Vector3 = boot.players[0].get_global_transform_interpolated().origin
		_view_log.store_line("%.4f,%s,%.3f,%.3f" % [now(), phase, v1.x, v1.z])
	_check_probes()
	_update_label()
	if capture:
		_frame_t -= delta
		if _frame_t <= 0.0:
			_frame_t += 1.0 / 12.0
			if _frame_t < 0.0:
				_frame_t = 1.0 / 12.0
			_grab_frame()


# --- host -------------------------------------------------------------------------

func _build_snap() -> Dictionary:
	_snap_seq += 1
	var ps := []
	for p in boot.players:
		ps.append([p.global_position, p.yaw, p.pitch, p._seat_yaw, p.eye_height, p.seat_role, p.prompt_text, p.flashlight.visible,
			mirror.id_of(p.seat) if mirror != null else -1])
	var c := boot.camper
	var wx := []
	for w in wheels:
		wx.append((w as Node3D).transform)
	var bx := []
	for b in bodies:
		bx.append((b as Node3D).global_transform if is_instance_valid(b) else Transform3D())
	var wk := []
	for w in works:
		wk.append((w as Workable).amount)
	var p2: PlayerRig = boot.players[1]
	# Player 2 as the host has it after the joiner's step `applied_q` (this tick's): the joiner corrects from it
	var walking := _p2_walking(p2)
	var a := [remote.applied_q, p2.global_position, p2.velocity, p2._plan_vel, p2._shove, p2.crouching, p2.eye_height, walking]
	return {"t": sim_now(), "q": _snap_seq, "p": ps, "c": c.global_transform, "kmh": c.linear_velocity.length() * 3.6,
		"eng": c.engine_on, "cw": wx, "b": bx, "w": wk, "e": host_epoch, "ph": phase, "a": a, "v": _van_snap_part(),
		"cab": [c.indicator, c.gearbox.manual, c.gearbox.gear, c.gearbox.hand_by == p2],
		"mv": mirror.moves() if mirror != null else {}, "cam": p2.cam.global_position if p2.cam != null else p2.global_position}


## Called from RemoteInput.poll at the start of each physics tick, before the players move.
func host_apply_look(p: Dictionary) -> bool:
	var p2: PlayerRig = boot.players[1]
	# no new step from the joiner this tick: Player 2 on foot waits for it (see RemoteInput)
	p2.net_hold = remote.starved and _p2_walking(p2)
	if p2.seat != _p2_seat:
		_p2_seat = p2.seat
		bump_epoch()                    # the host sat them down / got them out: its view wins until the joiner adopts it
	if p.is_empty() or int(p.get("e", -9)) != host_epoch:
		return false
	p2.yaw = float(p["y"])
	p2.pitch = float(p["p"])
	p2._seat_yaw = float(p["sy"])
	return true


## RemoteInput fell behind: walk one of its queued steps now, before this tick's own (the same _walk the tick runs).
## False when Player 2 isn't simply walking (then the step is dropped).
func host_extra_step() -> bool:
	var p2: PlayerRig = boot.players[1]
	if not _p2_walking(p2) or p2.net_hold:
		return false
	p2.rotation.y = p2.yaw
	p2._walk(get_physics_process_delta_time())
	return true


func _p2_walking(p2: PlayerRig) -> bool:
	return p2.seat == null and p2.knocked_t <= 0.0 and p2.taken_hold <= 0.0 and not p2.swimming \
		and p2.ladder == null and p2.inside == null and p2.climb == null and p2.crane == null and p2.bench == null and not p2.in_box \
		and not p2.journal_open and not p2.map_open and not p2.plan_open


## The host moved Player 2's view itself (a teleport, a seat): joiner packets from before it are ignored.
func bump_epoch() -> void:
	host_epoch += 1


func _log_host() -> void:
	if _log == null:
		return
	var c := boot.camper
	var a: Workable = works[0] if not works.is_empty() else null
	var p1: Vector3 = boot.players[0].global_position
	var p2: Vector3 = boot.players[1].global_position
	_log.store_line("%.4f,%s,%.3f,%.3f,%.1f,%.3f,%.3f,%.3f,%.3f,%.3f" % [sim_now(), phase, c.global_position.x, c.global_position.z,
		c.linear_velocity.length() * 3.6, p1.x, p1.z, p2.x, p2.z, a.amount if a else 0.0])


# --- joiner -----------------------------------------------------------------------

func _send_input() -> void:
	var d := local_dev
	var held := []
	for a in InputDevice.all_actions():
		if d.held(a):
			held.append(a)
		if d.just_pressed(a):
			_press_count[a] = int(_press_count.get(a, 0)) + 1
	var rim := []
	for a in WheelInput.ACTIONS:
		if d.rim_held(a):
			rim.append(a)
		if d.rim_pressed(a):
			_rim_count[a] = int(_rim_count.get(a, 0)) + 1
	_in_seq += 1
	var pk := {"q": _in_seq, "m": d.move(), "th": d.throttle(), "br": d.brake(), "st": d.steer(),
		"h": held, "pc": _press_count.duplicate(), "y": my_yaw, "p": my_pitch, "sy": my_seat_yaw, "e": _epoch}
	# the racing wheel's part only when there is something to say (RemoteInput's defaults stand for the rest)
	if d.clutch() >= 0.0:
		pk["cl"] = d.clutch()
	if d.gate() != WheelInput.NO_GATE:
		pk["wg"] = d.gate()
	if _gate_cl >= 0.0:
		pk["wc"] = _gate_cl
	if not rim.is_empty():
		pk["rh"] = rim
	if not _rim_count.is_empty():
		pk["rc"] = _rim_count.duplicate()
	if _lever_way != Vector2.ZERO:
		pk["lv"] = _lever_way
	_sent.append(pk)
	while _sent.size() > INPUT_REDUNDANCY:
		_sent.pop_front()
	send(&"rx_input", [_sent.duplicate()])


var _lever_way := Vector2.ZERO        ## all the way my mouse has pulled the gear lever (RemoteInput.lever_step)
var _lever_t := 0.0                   ## s I have held its button
const LEVER_ASK := 0.4                ## s until the host's word on it must be here


## My mouse has the gear lever: I hold its button and the host says my hand is on (it isn't with the phone, map or
## journal open, which only the host knows). Until its answer can be here I take it as yes.
func _hand_on_lever(delta: float) -> bool:
	var asks := boot.players[1].seat_role == "driver" and boot.camper.gearbox.manual \
		and local_dev.kind == InputDevice.Kind.KBM and local_dev.held("gear_hand")
	_lever_t = _lever_t + delta if asks else 0.0
	if not asks:
		return false
	var said: Array = _snaps[-1][1].get("cab", []) if not _snaps.is_empty() else []
	return _lever_t < LEVER_ASK or (said.size() > 3 and bool(said[3]))


func _local_look(delta: float) -> void:
	if local_dev == null or get_tree().paused:
		return
	var d := local_dev.look(delta)
	if _hand_on_lever(delta):
		_lever_way += boot.camper.gearbox.hand_step(local_dev, d)      # the hand is on the lever: the view stands still
		return
	if boot.players[1].seat != null:
		my_seat_yaw = clampf(my_seat_yaw - d.x, -PlayerRig.SEAT_YAW_LIMIT, PlayerRig.SEAT_YAW_LIMIT)
	else:
		my_yaw = wrapf(my_yaw - d.x, -PI, PI)
	my_pitch = clampf(my_pitch - d.y, -PlayerRig.PITCH_LIMIT, PlayerRig.PITCH_LIMIT)


## The host's time I draw now: the newest snapshot's age minus the buffer.
func render_time() -> float:
	return now() + _offset - INTERP_S


func _apply_snaps() -> void:
	if _snaps.is_empty():
		return
	var r := render_time()
	var a: Array = _snaps[0]
	var b: Array = _snaps[0]
	var k := 0.0
	if r >= float(_snaps[-1][0]):
		a = _snaps[-1]
		b = a
		starved += 1
	else:
		for i in range(_snaps.size() - 1):
			if float(_snaps[i + 1][0]) > r:
				a = _snaps[i]
				b = _snaps[i + 1]
				k = clampf((r - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.0001), 0.0, 1.0)
				break
	var sa: Dictionary = a[1]
	var sb: Dictionary = b[1]
	view_delay_ms = (now() - r) * 1000.0
	phase = sb["ph"]
	# my view: the host moved it (a seat, a teleport): take its angles once
	if int(sb["e"]) != _epoch:
		_epoch = int(sb["e"])
		my_yaw = float(sb["p"][1][1])
		my_pitch = float(sb["p"][1][2])
		my_seat_yaw = float(sb["p"][1][3])
	var c := boot.camper
	# with a real clutch the gear and the engine come from the newest snapshot: drawn from the past, the clutch would
	# be up again before my van had the gear
	var sc: Dictionary = _snaps[-1][1] if van_predicting and _van_cl >= 0.0 else sb
	c.engine_on = bool(sc["eng"])
	var cab: Array = sb.get("cab", [0, false, 0])
	var gears: Array = sc.get("cab", [0, false, 0])
	c.indicator = int(cab[0])
	c.blinkers.display(get_process_delta_time())
	c.gearbox.net_set(bool(gears[1]), int(gears[2]))
	c.gearbox.display(get_process_delta_time())
	if not van_predicting:
		c.global_transform = _lerp_xf(sa["c"], sb["c"], k)
		for i in mini(wheels.size(), (sb["cw"] as Array).size()):
			(wheels[i] as Node3D).transform = _lerp_xf(sa["cw"][i], sb["cw"][i], k)
		if van_mode == "extrap" and _snaps.size() >= 2 and String(_snaps[-1][1]["p"][me][5]) == "driver":
			# option (b): the newest two snapshots carried forward to the host's time when my input of NOW reaches
			# it: my clock + offset (= host clock - one way) + the ping (one way back, one way out)
			var s0: Array = _snaps[-2]
			var s1: Array = _snaps[-1]
			var te := now() + _offset + maxf(rtt_ms, 0.0) * 0.001       # offset already takes off one way
			var kx := (te - float(s0[0])) / maxf(float(s1[0]) - float(s0[0]), 0.0001)
			c.global_transform = (s0[1]["c"] as Transform3D).interpolate_with(s1[1]["c"], kx)
	for i in mini(bodies.size(), (sb["b"] as Array).size()):
		if is_instance_valid(bodies[i]):
			(bodies[i] as Node3D).global_transform = _lerp_xf(sa["b"][i], sb["b"][i], k)
	for i in mini(works.size(), (sb["w"] as Array).size()):
		var w: Workable = works[i]
		w.amount = lerpf(float(sa["w"][i]), float(sb["w"][i]), k)
		w._moved()
	_cam_at = (sa.get("cam", Vector3.ZERO) as Vector3).lerp(sb.get("cam", Vector3.ZERO), k)
	if mirror != null:
		mirror.draw_moves(sa["mv"], sb["mv"], k)
	for i in 2:
		var p: PlayerRig = boot.players[i]
		var pa: Array = sa["p"][i]
		var pb: Array = sb["p"][i]
		# my own seat follows the NEWEST snapshot (my body is predicted on foot, not drawn from the past)
		var role: String = pb[5] if i != me else String(_snaps[-1][1]["p"][i][5])
		if role != _role_was[i]:
			_set_seat(p, role, int((pb if i != me else _snaps[-1][1]["p"][i] as Array)[8]))
			_role_was[i] = role
		if i == me and predicting and p.seat == null:
			pass                            # placed by the prediction (_predict_tick); the camera blends it
		elif p.seat == null:
			p.global_position = (pa[0] as Vector3).lerp(pb[0], k)
			p.rotation.y = lerp_angle(float(pa[1]), float(pb[1]), k) if i != me else my_yaw
		else:
			p.global_transform = p.seat.get_global_transform_interpolated() if van_predicting else p.seat.global_transform
		if not (i == me and predicting and p.seat == null):
			p.eye_height = lerpf(float(pa[4]), float(pb[4]), k)
			p.crouching = p.eye_height < PlayerRig.STAND_HEIGHT - 0.3
			if p.seat == null and mirror == null:
				p._pose_avatar(1.0)
		p.flashlight.visible = bool(pb[7])
		p.beam.visible = bool(pb[7])
		if i == me and p.prompt_text != String(pb[6]):
			p.prompt_text = pb[6]
			p.prompt_changed.emit(p.prompt_text)


func _set_seat(p: PlayerRig, role: String, seat_id := -1) -> void:
	# seated, the body's capsule is off (as PlayerRig.enter_seat does): inside the van it would fight a live van
	(p.get_node("Collider") as CollisionShape3D).disabled = role != ""
	if role == "":
		p.seat = null
		p.vehicle = null
		p.seat_role = ""
		p._set_seated_pose(false)
	else:
		p.seat = boot.camper.seat_nodes.get(role, mirror.node(seat_id) if mirror != null else null)      # a chair, too
		p.vehicle = boot.camper if boot.camper.seat_nodes.has(role) else null
		p.seat_role = role
		p._set_seated_pose(true)


func _lerp_xf(a: Transform3D, b: Transform3D, k: float) -> Transform3D:
	return a.interpolate_with(b, k)


func _place_camera() -> void:
	var p: PlayerRig = boot.players[1]
	if p.cam == null:
		return
	var xf: Transform3D
	if p.seat != null:
		var sx: Transform3D = p.seat.global_transform
		if van_predicting:
			sx = p.seat.get_global_transform_interpolated()
		xf = sx * Transform3D(Basis.from_euler(Vector3(my_pitch, my_seat_yaw, 0)), Vector3(0, PlayerRig.SEATED_EYE, 0))
	else:
		var by_host := mirror != null and not predicting      # in the back of the van, thrown, on a ladder: the host has the eyes
		xf = Transform3D(Basis.from_euler(Vector3(my_pitch, my_yaw, 0)), _cam_at if by_host else p2_body_view() + Vector3(0, p.eye_height, 0))
	p.cam.global_transform = xf
	p.cam.fov = rad_to_deg(2.0 * atan(VanMirrors.half_view(p, get_process_delta_time())))


## Where Player 2's body is drawn on this screen: predicted, between the last two physics ticks, plus whatever
## correction is still being blended out; otherwise where the snapshots put it.
func p2_body_view() -> Vector3:
	if predicting and boot.players[1].seat == null:
		return _p2_prev.lerp(_p2_cur, Engine.get_physics_interpolation_fraction()) + _p2_off
	return boot.players[1].global_position


var _cam_at := Vector3.ZERO           ## Player 2's eyes as the host has them


# --- joiner: Player 2's own body, predicted -----------------------------------------------

## Each physics tick: correct from the host's newest state if one came in, then take this tick's step.
func _predict_tick(rec: Dictionary, delta: float) -> void:
	if no_predict:
		return
	if _auth_new:
		_auth_new = false
		_reconcile(delta)
	if _snaps.is_empty():
		return
	_hist.append({"q": _in_seq, "rec": rec, "s": []})
	while _hist.size() > 240:
		_hist.pop_front()
	if not predicting:
		return
	var p2: PlayerRig = boot.players[1]
	_p2_prev = _p2_cur
	_pred_step(rec, delta)
	_hist[-1]["s"] = _state(p2)
	_p2_cur = p2.global_position


## One step of Player 2 on foot from a recorded tick: the host's own movement code (PlayerRig._walk), side effects off.
func _pred_step(rec: Dictionary, delta: float) -> void:
	var p2: PlayerRig = boot.players[1]
	_tick_dev.rec = rec
	p2.dev = _tick_dev
	p2.net_predict = true
	p2.yaw = float(rec["y"])
	p2.rotation.y = p2.yaw
	p2._walk(delta)
	p2.dev = local_dev


func _state(p: PlayerRig) -> Array:
	return [p.global_position, p.velocity, p._plan_vel, p._shove, p.crouching, p.eye_height]


## Put Player 2 in the host's state (`_auth` layout: [q, pos, vel, plan_vel, shove, crouching, eye]).
func _set_state(p: PlayerRig, a: Array) -> void:
	p.global_position = a[1]
	p.velocity = a[2]
	p._plan_vel = a[3]
	p._shove = a[4]
	if p.crouching != bool(a[5]):
		p.crouching = bool(a[5])
		p._capsule.height = PlayerRig.CROUCH_HEIGHT if p.crouching else PlayerRig.STAND_HEIGHT
		(p.get_node("Collider") as CollisionShape3D).position.y = p._capsule.height * 0.5
	p.eye_height = float(a[6])


## The host's state of Player 2 after my step `a[0]` came in: if my own record of that step agrees, nothing to do;
## else restart from the host's state and replay my later steps (the same inputs), then blend or snap the camera.
func _reconcile(delta: float) -> void:
	var a := _auth
	var p2: PlayerRig = boot.players[1]
	var hq := int(a[0])
	while not _hist.is_empty() and int(_hist[0]["q"]) < hq:
		_hist.pop_front()
	if not bool(a[7]):
		if predicting:
			predicting = false
			p2.net_predict = false
			_note("prediction off (the host has Player 2 seated / busy)")
		return
	if p2.seat != null:
		_set_seat(p2, "")
		_role_was[me] = ""
	var err := -1.0
	if predicting and not _hist.is_empty() and int(_hist[0]["q"]) == hq and not (_hist[0]["s"] as Array).is_empty():
		err = (_hist[0]["s"][0] as Vector3).distance_to(a[1])
		if err < AGREE_M:
			return
	var before := _p2_cur
	_set_state(p2, a)
	var n := 0
	for e in _hist:
		if int(e["q"]) == hq:
			e["s"] = _state(p2)
		elif int(e["q"]) > hq:
			_pred_step(e["rec"], delta)
			e["s"] = _state(p2)
			n += 1
	var now_at := p2.global_position
	if not predicting:
		predicting = true
		_p2_prev = now_at
		_p2_cur = now_at
		_p2_off = Vector3.ZERO
		_note("prediction on (replayed %d steps)" % n)
		_corr_line("start", err, 0.0, true, n)
		return
	var shift := before - now_at
	var snapped := shift.length() > SNAP_M
	corr_n += 1
	corr_max = maxf(corr_max, shift.length())
	if snapped:
		corr_snaps += 1
		_p2_off = Vector3.ZERO
		_p2_prev = now_at
	else:
		_p2_off += shift
		_p2_prev -= shift
	_p2_cur = now_at
	_corr_line("foot", err, shift.length(), snapped, n)


func _corr_line(what: String, err: float, shift: float, snapped: bool, n: int) -> void:
	if _corr_log != null:
		_corr_log.store_line("%.4f,%s,%s,%.4f,%.4f,%d,%d" % [now(), phase, what, err, shift, 1 if snapped else 0, n])


func _log_join() -> void:
	if _snaps.is_empty() or _log == null:
		return
	var c := boot.camper
	# where it is DRAWN: predicted, between its own ticks; else placed per frame (interpolation off here, and the
	# interpolated transform can hold a stale value from before it was switched off)
	var cv := c.get_global_transform_interpolated().origin if van_predicting else c.global_position
	var a: Workable = works[0] if not works.is_empty() else null
	var p1: Vector3 = boot.players[0].global_position
	var p2: Vector3 = p2_body_view()          # where Player 2 is DRAWN on this screen
	_log.store_line("%.4f,%s,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%d,%.1f,%d" % [now(), phase, cv.x, cv.z,
		p1.x, p1.z, p2.x, p2.z, a.amount if a else 0.0, starved, rtt_ms, (1 if predicting else 0) + (2 if van_predicting else 0)])


# --- measuring ------------------------------------------------------------------------

## Time from now until `what` (a Callable returning a Vector3) moves more than `dist` m on THIS screen (10 cm: the
## first numbers, 2026-12-05; 2 cm: the first visible move). Written to results_<side>_lag<N>.txt for NetAnalyze.
func probe(name: String, what: Callable, dist := 0.10) -> void:
	_probe[name] = {"t": now(), "from": what.call(), "what": what, "dist": dist}


func _check_probes() -> void:
	for n in _probe.keys():
		var pr: Dictionary = _probe[n]
		var at: Vector3 = (pr["what"] as Callable).call()
		if at.distance_to(pr["from"]) > float(pr["dist"]):
			var ms := (now() - float(pr["t"])) * 1000.0
			_note("RESULT input_to_screen %s = %d ms (fake round trip %d)" % [n, int(ms), int(lag_ms)])
			result_line("probe,%s,%.1f" % [n, ms])
			_probe.erase(n)
		elif now() - float(pr["t"]) > 5.0:
			_note("RESULT input_to_screen %s = none in 5 s" % n)
			_probe.erase(n)


func _update_label() -> void:
	var who := "HOST  (Player 1)" if is_host else "JOINED  (Player 2)"
	var s := "ONLINE TEST  ·  %s  ·  ping %s  ·  fake lag %d ms\n" % [who, ("%d ms" % int(rtt_ms)) if rtt_ms >= 0.0 else "-", int(lag_ms)]
	if is_host:
		s += "sending %.1f KB/s  ·  getting %.1f KB/s" % [_kb_out, _kb_in]
	else:
		s += "%d snapshots/s  ·  view %d ms behind the host  ·  getting %.1f KB/s" % [int(round(_snap_rate)), int(view_delay_ms), _kb_in]
	if not connected:
		s += "\nwaiting for the other game..."
	if test_mode:
		s += "\nscript: %s" % phase
	label.text = s


func _grab_frame() -> void:
	var img := get_viewport().get_texture().get_image()
	if img == null:
		return
	if img.get_width() != 800:
		img.resize(800, 450, Image.INTERPOLATE_BILINEAR)
	_frame_n += 1
	img.save_jpg("%s/%d.jpg" % [_frames_dir, int(now() * 1000.0)], 0.85)


func close_log() -> void:
	if is_host and remote != null:
		result_line("host_input,starved,%d,doubled,%d,dropped,%d" % [remote.repeats, remote.doubled, remote.dropped])
	elif not is_host:
		result_line("corrections,%d,snaps,%d,max,%.4f" % [corr_n, corr_snaps, corr_max])
	if _corr_log != null:
		_corr_log.flush()
	if _view_log != null:
		_view_log.flush()
	if _log != null:
		_log.flush()
		_log.close()
		_log = null


# --- the van while Player 2 drives it ------------------------------------------------------

var van_predicting := false
## How the van is drawn while Player 2 drives it: "predict" (the default, `_van_*`), "extrap" (the 2026-12-05
## experiment, option b: the host's van drawn ahead by the measured delay, for the driver only) or "interp" (as before).
var van_mode := "predict"
## `--nopredict`: the build before the prediction (Player 2 drawn from snapshots on foot and driving), the plant-back
## for the NetAnalyze checks: with it they must FAIL.
var no_predict := false

## Option (a), chosen 2026-12-05 by measurement (option b, `extrap`, still waited for the input's round trip: 305 ms to
## 10 cm at 200 ms lag, and it wobbled a parked van). While Player 2 drives, the joining game runs the van itself: its
## body is live in the physics again and gets the same pedal forces as on the host (Camper.drive_forces) from Player
## 2's own controls, each tick. The host sends the van's state after Player 2's step `ack` (velocities here, the
## transform is the snapshot's "c"); the joiner compares it with its own record of that step and eases the difference
## into its van over a few ticks (moving its record along too, so the next comparison is fair). A big difference
## snaps. No replay: a VehicleBody3D can't be stepped on its own.
const VAN_BLEND := 0.15              ## of the difference taken each tick (~0.1 s to mostly gone)
const VAN_SNAP_M := 2.5
const VAN_SNAP_RAD := 0.35
var _van_q := 0                      ## host: the step whose forces the van's state now follows
var _van_spin := 0.0                 ## host: the engine speed (Gearbox._spin) after that step
var _van_cl := -1.0                  ## joiner: my clutch pedal this tick (-1 = automatic)
var _van_auth: Array = []            ## joiner: [v, transform] from the newest snapshot ([] = Player 2 isn't driving)
var _van_new := false
var _van_hist: Array = []            ## {q, xf, lv, av, sp}: my van after step q, oldest first
var _van_err := {}                   ## {p, r, lv, av, sp}: the difference still being eased in
var _van_pb := -1                    ## the host's parking brake as last seen (-1 none yet)
var van_corr_n := 0
var van_corr_snaps := 0
var van_corr_max := 0.0
var van_corr_sum := 0.0


## Host: the van's velocities and pedal state for the joiner to correct from, only while Player 2 drives.
func _van_snap_part() -> Array:
	var c := boot.camper
	if boot.players[1].seat_role != "driver":
		return []
	return [_van_q, c.linear_velocity, c.angular_velocity, c.parking_brake, c.freeze, c._steer, _van_spin]


func _van_on_snap(s: Dictionary) -> void:
	var v: Array = s["v"]
	_van_auth = [] if v.is_empty() else [v, s["c"]]
	_van_new = not v.is_empty()


func _van_tick(rec: Dictionary, delta: float) -> void:
	var c := boot.camper
	var driving := not _snaps.is_empty() and String(_snaps[-1][1]["p"][me][5]) == "driver"
	var want := van_mode == "predict" and driving and not _van_auth.is_empty()
	if want and not van_predicting:
		_van_start()
	elif not want and van_predicting and not driving:
		_van_stop()
	if not van_predicting:
		return
	_van_cl = float(rec.get("cl", -1.0))
	if _van_new:
		_van_new = false
		_van_reconcile()
	_van_ease()
	_van_hist.append({"q": _in_seq - 1, "xf": c.global_transform, "lv": c.linear_velocity, "av": c.angular_velocity,
		"sp": c.gearbox._spin})
	while _van_hist.size() > 240:
		_van_hist.pop_front()
	var v: Array = _van_auth[0]
	if int(v[3]) != _van_pb:
		_van_pb = int(v[3])
		c.parking_brake = bool(v[3])     # the host changed it (a handbrake press, or drive-away): follow
	var still := float(rec["th"]) < 0.01 and float(rec["br"]) < 0.01
	c.freeze = bool(v[4]) and still      # parked on the host and no pedal here
	c.drive_forces(delta, float(rec["th"]), float(rec["br"]), float(rec["st"]), _van_cl)


func _van_start() -> void:
	var c := boot.camper
	var v: Array = _van_auth[0]
	c.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE      # a live body again (its scripts stay off)
	c.freeze = false
	# it comes back asleep from being a still shape, and setting engine_force wakes nothing: it sat with the throttle
	# floored (2026-12-05)
	c.can_sleep = false
	c.sleeping = false
	c.global_transform = _van_auth[1]
	c.linear_velocity = v[1]
	c.angular_velocity = v[2]
	c._steer = float(v[5])
	if v.size() > 6:
		c.gearbox._spin = float(v[6])
	c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON   # drawn between its own ticks
	c.reset_physics_interpolation()
	_van_hist.clear()
	_van_err = {}
	_van_new = false
	_van_pb = -1
	van_predicting = true
	_note("van prediction on (Player 2 drives)")
	_corr_line("van_start", -1.0, 0.0, true, 0)


func _van_stop() -> void:
	var c := boot.camper
	van_predicting = false
	c.engine_force = 0.0
	c.can_sleep = true
	c.disable_mode = CollisionObject3D.DISABLE_MODE_MAKE_STATIC
	c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	_van_hist.clear()
	_van_err = {}
	_note("van prediction off")


## The host's van after step `ack` against mine after the same step: the difference becomes `_van_err`.
func _van_reconcile() -> void:
	var v: Array = _van_auth[0]
	var hx: Transform3D = _van_auth[1]
	var ack := int(v[0])
	while not _van_hist.is_empty() and int(_van_hist[0]["q"]) < ack:
		_van_hist.pop_front()
	if _van_hist.is_empty() or int(_van_hist[0]["q"]) != ack:
		return
	var h: Dictionary = _van_hist[0]
	var mx: Transform3D = h["xf"]
	# On the ground plane only: where it is, which way it points, how fast it goes and turns. Height, pitch and roll
	# are the suspension's, and both games ride the same ground: nudging them every tick fought the springs (the
	# first try shook the joiner's van to several m/s of bounce, 2026-12-05).
	var e_p: Vector3 = hx.origin - mx.origin
	var size := e_p.length()
	var e_r: Quaternion = (hx.basis.get_rotation_quaternion() * mx.basis.get_rotation_quaternion().inverse()).normalized()
	var big := size > VAN_SNAP_M or e_r.get_angle() > VAN_SNAP_RAD
	var yaw_err := wrapf(hx.basis.get_euler().y - mx.basis.get_euler().y, -PI, PI)
	var e_lv: Vector3 = (v[1] as Vector3) - (h["lv"] as Vector3)
	var e_av: Vector3 = (v[2] as Vector3) - (h["av"] as Vector3)
	if not big:
		e_p.y = 0.0
		e_r = Quaternion(Vector3.UP, yaw_err)
		e_lv.y = 0.0
		e_av = Vector3(0.0, e_av.y, 0.0)
	# the engine's own speed, manual gears (an older host doesn't send it)
	var e_sp := float(v[6]) - float(h["sp"]) if v.size() > 6 else 0.0
	_van_err = {"p": e_p, "r": e_r, "lv": e_lv, "av": e_av, "sp": e_sp}
	size = e_p.length()
	var snapped := big
	if size > AGREE_M:
		van_corr_n += 1
		van_corr_max = maxf(van_corr_max, size)
		van_corr_sum += size
	if snapped:
		van_corr_snaps += 1
		_van_shift(e_p, e_r, _van_err["lv"], _van_err["av"])
		_van_shift_spin(e_sp)
		_van_err = {}
		boot.camper.reset_physics_interpolation()
	_corr_line("van", size, rad_to_deg(e_r.get_angle()), snapped, _van_hist.size())


## Ease a part of the remaining difference into my van (and my record of it) this tick.
func _van_ease() -> void:
	if _van_err.is_empty():
		return
	var f := VAN_BLEND
	var dp: Vector3 = _van_err["p"] * f
	var dr: Quaternion = Quaternion.IDENTITY.slerp(_van_err["r"], f)
	var dlv: Vector3 = _van_err["lv"] * f
	var dav: Vector3 = _van_err["av"] * f
	_van_err["p"] = _van_err["p"] - dp
	_van_err["r"] = Quaternion.IDENTITY.slerp(_van_err["r"], 1.0 - f)
	_van_err["lv"] = _van_err["lv"] - dlv
	_van_err["av"] = _van_err["av"] - dav
	_van_shift(dp, dr, dlv, dav)
	var dsp: float = _van_err["sp"] * f
	_van_err["sp"] = _van_err["sp"] - dsp
	_van_shift_spin(dsp)
	if (_van_err["p"] as Vector3).length() < 0.0005 and (_van_err["lv"] as Vector3).length() < 0.001 \
			and absf(_van_err["sp"]) < 0.001:
		_van_err = {}


func _van_shift_spin(d: float) -> void:
	if d == 0.0:
		return
	var g := boot.camper.gearbox
	g._spin = maxf(g._spin + d, 0.0)
	for h in _van_hist:
		h["sp"] = float(h["sp"]) + d


func _van_shift(dp: Vector3, dr: Quaternion, dlv: Vector3, dav: Vector3) -> void:
	var c := boot.camper
	var b := Basis(dr)
	var xf := c.global_transform
	c.global_transform = Transform3D(b * xf.basis, xf.origin + dp)
	# as impulses: setting linear_velocity / angular_velocity writes back the value read at the start of the tick,
	# which wiped out that tick's suspension push (applied after it was read) and the van sank 36 cm onto its belly
	# (2026-12-05)
	if dlv != Vector3.ZERO:
		c.apply_central_impulse(dlv * c.mass)
	if dav != Vector3.ZERO:
		var st := PhysicsServer3D.body_get_direct_state(c.get_rid())
		if st != null:
			c.apply_torque_impulse(st.inverse_inertia_tensor.inverse() * dav)
	for h in _van_hist:
		var hx: Transform3D = h["xf"]
		h["xf"] = Transform3D(b * hx.basis, hx.origin + dp)
		h["lv"] = (h["lv"] as Vector3) + dlv
		h["av"] = (h["av"] as Vector3) + dav
