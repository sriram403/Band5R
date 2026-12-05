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
##     drawn INTERP_S behind the newest one so motion is smooth between them.
## `--lag=<ms>` adds a fake round trip (half each way, with a little jitter) to every packet, both sides.
## `--nettest` makes both games play a fixed script (scripts/net/NetScript.gd) and log what each one shows.
##
## THE SEAM: `_make_peer()` is the only code that knows the connection type (ENet over an IP here). A Steam lobby
## peer (GodotSteam's SteamMultiplayerPeer, Spacewar app 480 for testing) replaces just that function later; the
## sync below only uses `multiplayer` and rpc.

const PORT := 24565
const SNAP_HZ := 30.0
const INTERP_S := 0.10
const LOG_DIR := "user://net"

var boot: Boot
var is_host := false
var join_ip := "127.0.0.1"
var lag_ms := 0.0                    ## round trip added on purpose
var jitter_ms := 0.0
var test_mode := false
var capture := false                 ## --netcapture: save the window as JPG frames (the video)
var other := 0                       ## the other game's peer id
var connected := false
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
var _in_seq := 0
var starved := 0                     ## frames drawn with no newer snapshot to move towards
var _role_was := ["", ""]
var view_delay_ms := 0.0             ## how old what I see is (one-way delay + INTERP_S), from the clocks

var label: Label
var _log: FileAccess
var _log_t := 0.0
var _probe := {}                     ## name -> {t, from, what}
var script_node: Node
var _frame_t := 0.0
var _frame_n := 0
var _frames_dir := ""


static func wanted() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--net="):
			return a.get_slice("=", 1)
	return ""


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
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--net="):
			var parts := a.substr(6).split("=")
			is_host = parts[0] == "host"
			if not is_host and parts.size() > 1 and parts[1] != "":
				join_ip = parts[1]
		elif a.begins_with("--lag="):
			lag_ms = float(a.substr(6))
		elif a == "--nettest":
			test_mode = true
		elif a == "--netcapture":
			capture = true
	jitter_ms = lag_ms * 0.1
	me = 0 if is_host else 1
	_list_things()
	_setup_devices()
	_setup_view()
	_build_label()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(LOG_DIR))
	var tag := "%s_lag%d" % ["host" if is_host else "join", int(lag_ms)]
	_log = FileAccess.open("%s/%s.csv" % [LOG_DIR, tag], FileAccess.WRITE)
	if is_host:
		_log.store_line("wall,phase,van_x,van_z,van_kmh,p1_x,p1_z,p2_x,p2_z,shutter")
	else:
		_log.store_line("wall,phase,van_x,van_z,p1_x,p1_z,p2_x,p2_z,shutter,starved,rtt")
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
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_gone)
	multiplayer.connected_to_server.connect(func(): _on_peer_connected(1))
	multiplayer.connection_failed.connect(func(): _note("connection failed"))
	var peer := _make_peer()
	if peer == null:
		_note("could not open the connection")
		return
	multiplayer.multiplayer_peer = peer
	if test_mode:
		script_node = load("res://scripts/net/NetScript.gd").new()
		script_node.name = "NetScript"
		script_node.set("net", self)
		add_child(script_node)
	_note("%s, port %d, fake round trip %d ms" % ["hosting" if is_host else "joining " + join_ip, PORT, int(lag_ms)])


## THE SEAM (see the header): the one place that picks the connection. Swap ENet for a Steam peer here.
func _make_peer() -> MultiplayerPeer:
	var p := ENetMultiplayerPeer.new()
	var err := p.create_server(PORT, 1) if is_host else p.create_client(join_ip, PORT)
	if err != OK:
		push_error("[net] ENet %s failed: %s" % ["server" if is_host else "client", error_string(err)])
		return null
	return p


func _on_peer_connected(id: int) -> void:
	other = id
	connected = true
	_note("connected to peer %d" % id)


func _on_peer_gone(_id: int) -> void:
	connected = false
	_note("the other game left")


func _note(s: String) -> void:
	print("[net] %s" % s)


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


func _setup_devices() -> void:
	if is_host:
		remote = RemoteInput.new()
		remote.net = self
		boot.devices[1] = remote
		boot.players[1].dev = remote
		if test_mode:
			var s := ScriptInput.new()
			boot.devices[0] = s
			boot.players[0].dev = s
		local_dev = boot.devices[0]
	else:
		# the joiner plays Player 2 with its own keyboard (or the test script)
		var d: InputDevice = ScriptInput.new() if test_mode else InputDevice.keyboard()
		boot.devices[1] = d
		boot.players[1].dev = d
		boot.devices[0].active = false
		boot.kbm_owner = 1
		local_dev = d
	_p2_seat = boot.players[1].seat
	for i in boot.huds.size():
		boot.huds[i]._who.text = "P%d  %s" % [i + 1, "online, this PC" if i == me else "online, the other PC"]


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
func rx_input(p: Dictionary) -> void:
	_bytes_in += var_to_bytes([p]).size()
	if remote != null:
		remote.feed(p)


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
	if script_node != null and script_node.has_method("on_event"):
		script_node.on_event(what, data)


# --- the loop -----------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_flush()
	if not connected:
		return
	if is_host:
		_snap_acc += delta
		if _snap_acc >= 1.0 / SNAP_HZ - 0.0001:
			_snap_acc = fmod(_snap_acc, 1.0 / SNAP_HZ)
			send(&"rx_snap", [_build_snap()])
		_log_t += delta
		if _log_t >= 1.0 / 60.0:
			_log_t = 0.0
			_log_host()
	else:
		_send_input()


func _process(delta: float) -> void:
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
		_apply_snaps()
		_place_camera()
		_log_join()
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
		ps.append([p.global_position, p.yaw, p.pitch, p._seat_yaw, p.eye_height, p.seat_role, p.prompt_text, p.flashlight.visible])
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
	return {"t": sim_now(), "q": _snap_seq, "p": ps, "c": c.global_transform, "kmh": c.linear_velocity.length() * 3.6,
		"eng": c.engine_on, "cw": wx, "b": bx, "w": wk, "e": host_epoch, "ph": phase}


## Called from RemoteInput.poll at the start of each physics tick, before the players move.
func host_apply_look(p: Dictionary) -> void:
	var p2: PlayerRig = boot.players[1]
	if p2.seat != _p2_seat:
		_p2_seat = p2.seat
		bump_epoch()                    # the host sat them down / got them out: its view wins until the joiner adopts it
	if p.is_empty() or int(p.get("e", -9)) != host_epoch:
		return
	p2.yaw = float(p["y"])
	p2.pitch = float(p["p"])
	p2._seat_yaw = float(p["sy"])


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
	_in_seq += 1
	send(&"rx_input", [{"q": _in_seq, "m": d.move(), "th": d.throttle(), "br": d.brake(), "st": d.steer(),
		"h": held, "pc": _press_count.duplicate(), "y": my_yaw, "p": my_pitch, "sy": my_seat_yaw, "e": _epoch}])


func _local_look(delta: float) -> void:
	if local_dev == null or get_tree().paused:
		return
	var d := local_dev.look(delta)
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
	c.global_transform = _lerp_xf(sa["c"], sb["c"], k)
	c.engine_on = bool(sb["eng"])
	for i in mini(wheels.size(), (sb["cw"] as Array).size()):
		(wheels[i] as Node3D).transform = _lerp_xf(sa["cw"][i], sb["cw"][i], k)
	for i in mini(bodies.size(), (sb["b"] as Array).size()):
		if is_instance_valid(bodies[i]):
			(bodies[i] as Node3D).global_transform = _lerp_xf(sa["b"][i], sb["b"][i], k)
	for i in mini(works.size(), (sb["w"] as Array).size()):
		var w: Workable = works[i]
		w.amount = lerpf(float(sa["w"][i]), float(sb["w"][i]), k)
		w._moved()
	for i in 2:
		var p: PlayerRig = boot.players[i]
		var pa: Array = sa["p"][i]
		var pb: Array = sb["p"][i]
		var role: String = pb[5]
		if role != _role_was[i]:
			_set_seat(p, role)
			_role_was[i] = role
		if p.seat == null:
			p.global_position = (pa[0] as Vector3).lerp(pb[0], k)
			p.rotation.y = lerp_angle(float(pa[1]), float(pb[1]), k) if i != me else my_yaw
		else:
			p.global_transform = p.seat.global_transform
		p.eye_height = lerpf(float(pa[4]), float(pb[4]), k)
		p.crouching = p.eye_height < PlayerRig.STAND_HEIGHT - 0.3
		if p.seat == null:
			p._pose_avatar(1.0)
		p.flashlight.visible = bool(pb[7])
		p.beam.visible = bool(pb[7])
		if i == me and p.prompt_text != String(pb[6]):
			p.prompt_text = pb[6]
			p.prompt_changed.emit(p.prompt_text)


func _set_seat(p: PlayerRig, role: String) -> void:
	if role == "":
		p.seat = null
		p.vehicle = null
		p.seat_role = ""
		p._set_seated_pose(false)
	else:
		p.seat = boot.camper.seat_nodes[role]
		p.vehicle = boot.camper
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
		xf = p.seat.global_transform * Transform3D(Basis.from_euler(Vector3(my_pitch, my_seat_yaw, 0)), Vector3(0, PlayerRig.SEATED_EYE, 0))
	else:
		xf = Transform3D(Basis.from_euler(Vector3(my_pitch, my_yaw, 0)), p.global_position + Vector3(0, p.eye_height, 0))
	p.cam.global_transform = xf
	p.cam.fov = p.base_fov


func _log_join() -> void:
	if _snaps.is_empty() or _log == null:
		return
	var c := boot.camper
	var a: Workable = works[0] if not works.is_empty() else null
	var p1: Vector3 = boot.players[0].global_position
	var p2: Vector3 = boot.players[1].global_position
	_log.store_line("%.4f,%s,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%d,%.1f" % [now(), phase, c.global_position.x, c.global_position.z,
		p1.x, p1.z, p2.x, p2.z, a.amount if a else 0.0, starved, rtt_ms])


# --- measuring ------------------------------------------------------------------------

## Time from now until `what` (a Callable returning a Vector3) moves more than 10 cm on THIS screen.
func probe(name: String, what: Callable) -> void:
	_probe[name] = {"t": now(), "from": what.call(), "what": what}


func _check_probes() -> void:
	for n in _probe.keys():
		var pr: Dictionary = _probe[n]
		var at: Vector3 = (pr["what"] as Callable).call()
		if at.distance_to(pr["from"]) > 0.10:
			var ms := (now() - float(pr["t"])) * 1000.0
			_note("RESULT input_to_screen %s = %d ms (fake round trip %d)" % [n, int(ms), int(lag_ms)])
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
	if _log != null:
		_log.flush()
		_log.close()
		_log = null
