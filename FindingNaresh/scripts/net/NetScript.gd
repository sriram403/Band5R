extends Node

## Online co-op test (`--nettest`): both games play a fixed script. The HOST directs (its phase goes out in every
## snapshot); the JOINING game reacts to the phase it sees, pressing Player 2's controls like a person would, so every
## Player 2 action really crosses the network. Seating and teleports are done by the host directly (getting in by
## the door isn't what this test measures).
##   walk      both walk and look round (P2's first step: time from the key press to moving on its own screen)
##   drive     P1 drives a lap of the gym loop, P2 rides and looks round
##   p2drive   seats swapped: P2 floors it (time from the throttle to the van moving on P2's screen), then brakes
##   shutter   P2 holds the shutter up, P1 walks through the doorway; then P2 lets go
##   done      both games write their logs and quit

var net: NetCoop
var boot: Boot
var dev: ScriptInput
var t := 0.0                ## seconds in this phase (on this game)
var ph := ""
var _lap_start_i := -1
var _lap_last_i := -1
var _lap_m := 0.0
var _passed := false
var _quit_t := -1.0
var _seen_ph := ""
var _p1_probed := false


func _ready() -> void:
	boot = net.boot
	dev = net.local_dev as ScriptInput
	process_physics_priority = -10      # before the devices are polled for this tick? Boot polls first anyway


func on_event(what: String, _data: Variant) -> void:
	if what == "quit":
		_finish()


func _physics_process(delta: float) -> void:
	if _quit_t >= 0.0:
		_quit_t -= delta
		if _quit_t <= 0.0:
			get_tree().quit()
		return
	if net.is_host:
		_host(delta)
	else:
		_join(delta)


## Short runs while building (`--netuntil=<phase>`: that phase becomes "done"; `--netlap=<s>`: the lap ends after
## that many seconds). The full script is the default and the only one that counts as a pass.
func _go(p: String) -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--netuntil=" + p:
			p = "done"
	ph = p
	t = 0.0
	net.phase = p
	net._note("phase %s" % p)


# --- the host: P1's hands and the director -----------------------------------------------------

func _host(delta: float) -> void:
	t += delta
	var p1: PlayerRig = boot.players[0]
	var p2: PlayerRig = boot.players[1]
	var c := boot.camper
	match ph:
		"":
			_go("connect")
		"connect":
			# the joiner is in once its packets carry the current view number
			if net.connected and int(net.remote.pkt.get("e", -9)) == net.host_epoch and t > 1.0:
				_place(p1, Vector3(-4, 0.25, 40), 0.0)
				_place(p2, Vector3(-8, 0.25, 40), 0.0)
				_go("walk")
		"walk":
			if t >= 0.5 and not _p1_probed:
				# the baseline: P1 on its own game, no network (what "no delay" looks like on the same probe); from
				# 0.5 s in, once the camera has followed the teleport above (from t = 0 the jump itself read as 1 ms)
				_p1_probed = true
				var cam1 := func(): return boot.players[0].cam.global_position
				net.probe("walk (P1 presses forward, host, local)", cam1)
				net.probe("walk first 2 cm (P1 presses forward, host, local)", cam1, 0.02)
			dev.s_move = Vector2.ZERO if t < 0.5 else Vector2(0, 1) if t < 3.0 else (Vector2(-1, 0) if t < 5.0 else Vector2.ZERO)
			dev.s_look = Vector2(0.6, 0) if t > 5.0 else Vector2.ZERO
			if t > 9.0:
				dev.release()
				_board()
				_go("board")
		"board":
			# settled on its wheels first (it is dropped from 0.9 m up): a still van, so the baseline probe below times
			# the throttle and not the last of the bounce
			if t > 2.0 and (c.freeze or c.linear_velocity.length() < 0.05):     # frozen: its velocity reads stale
				c.parking_brake = false
				if not c.engine_on:
					c.toggle_engine()
				_go("drive")
				# the van's own baseline: P1 floors it on the host, no network (throttle 0.8 here, P2's is 1.0)
				var van1 := func(): return c.get_global_transform_interpolated().origin
				net.probe("drive (P1 presses the throttle, host, local)", van1)
				net.probe("drive first 2 cm (P1 presses the throttle, host, local)", van1, 0.02)
		"drive":
			_drive_lap(delta)
			if _lap_m > 2.0 * boot.builder.route.point_count() * 0.97 or t > 110.0 or t > _lap_cap():
				dev.release()
				net._note("RESULT lap %.0f m in %.1f s" % [_lap_m, t])
				_go("brake")
		"brake":
			dev.s_throttle = 0.0
			dev.s_brake = 1.0
			# fully stopped before the swap (it was < 0.5 m/s: the van then rolled on at ~0.3 m/s into P2's throttle, which
			# the 2 cm probe read as a reaction before any could arrive). Held S at a crawl is reverse: the handbrake
			# finishes the stop.
			if c.linear_velocity.length() < 0.5:
				dev.s_brake = 0.0
				c.parking_brake = true
			if (c.freeze or c.linear_velocity.length() < 0.05) and t > 1.0:
				dev.release()
				_swap_seats()
				_go("p2drive")
		"p2drive":
			if t > 12.0:
				_to_shutter()
				_go("toshutter")
		"toshutter":
			if t > 2.0:
				_go("shutter")
		"shutter":
			var sh: Workable = net.works[0]
			# P1 waits for the shutter to be up, then walks through the doorway
			if not _passed and sh.amount > 0.95:
				dev.s_move = Vector2(0, 1)
			if p1.global_position.z > GymBuilder.NET_WALL_Z + 3.0 and not _passed:
				_passed = true
				dev.release()
				net._note("RESULT P1 through the doorway at %.1f s (shutter %.2f)" % [t, sh.amount])
				_go("release")
			if t > 25.0:
				net._note("RESULT P1 NOT through the doorway in 25 s (shutter %.2f, P1 z %.2f)" % [sh.amount, p1.global_position.z])
				_go("release")
		"release":
			if t > 4.0:
				var sh: Workable = net.works[0]
				net._note("RESULT shutter after letting go %.2f (should be 0)" % sh.amount)
				_go("done")
		"done":
			if t > 1.0:
				net.send(&"rx_event", ["quit", null])
				_finish()


func _place(p: PlayerRig, pos: Vector3, yaw: float) -> void:
	p.global_position = pos
	p.yaw = yaw
	p.rotation = Vector3(0, yaw, 0)
	p.pitch = 0.0
	p.velocity = Vector3.ZERO
	p._plan_vel = Vector2.ZERO
	p.reset_physics_interpolation()
	if p.index == 1:
		net.bump_epoch()


func _board() -> void:
	var c := boot.camper
	var r: Route = boot.builder.route
	var i := _nearest_i(Vector3(0, 0, 130))
	var f := r.forward(i)
	# counter-clockwise round the loop as the samples go
	c.linear_velocity = Vector3.ZERO
	c.angular_velocity = Vector3.ZERO
	c.global_transform = Transform3D(Basis.looking_at(Vector3(f.x, 0, f.z), Vector3.UP), r.point(i) + Vector3.UP * 0.9)
	# awake and unfrozen while it settles (a frozen van hung 0.9 m up until the drive began, then dropped: the
	# baseline probe timed the drop, 65 ms)
	c.snap_visuals()
	boot.players[0].enter_seat(c, c.seat_nodes["driver"], "driver")
	boot.players[1].enter_seat(c, c.seat_nodes["passenger"], "passenger")
	_lap_start_i = i
	_lap_last_i = i


func _swap_seats() -> void:
	var c := boot.camper
	for p in boot.players:
		p.exit_vehicle()
	boot.players[1].enter_seat(c, c.seat_nodes["driver"], "driver")
	boot.players[0].enter_seat(c, c.seat_nodes["passenger"], "passenger")
	if not c.engine_on:
		c.toggle_engine()
	c.parking_brake = false


func _to_shutter() -> void:
	var c := boot.camper
	for p in boot.players:
		p.exit_vehicle()
	c.linear_velocity = Vector3.ZERO
	var h: Vector3 = boot.builder.poi["net_handle"]
	var gx := GymBuilder.NET_GAP_X
	_place(boot.players[1], Vector3(h.x, 0.25, h.z - 1.05), PI)
	_place(boot.players[0], Vector3(gx, 0.25, GymBuilder.NET_WALL_Z - 4.0), PI)


func _nearest_i(at: Vector3) -> int:
	var r: Route = boot.builder.route
	var best := 1e18
	var bi := 0
	for i in r.point_count():
		var d := r.point(i).distance_squared_to(at)
		if d < best:
			best = d
			bi = i
	return bi


## Pure pursuit round the loop at ~50 km/h.
func _drive_lap(_delta: float) -> void:
	var c := boot.camper
	var r: Route = boot.builder.route
	var n := r.point_count()
	# follow the nearest sample forward from the last one
	var best := 1e18
	var bi := _lap_last_i
	for k in range(-5, 25):
		var i := wrapi(_lap_last_i + k, 0, n)
		var d := r.point(i).distance_squared_to(c.global_position)
		if d < best:
			best = d
			bi = i
	var step := wrapi(bi - _lap_last_i, -n / 2, n / 2)
	if step > 0:
		_lap_m += step * 2.0
	_lap_last_i = bi
	var tgt := r.point(wrapi(bi + 7, 0, n))
	var loc := c.global_transform.affine_inverse() * tgt
	var err := atan2(loc.x, -loc.z)
	dev.s_steer = clampf(err * 2.2, -1.0, 1.0)
	var kmh := c.linear_velocity.length() * 3.6
	dev.s_throttle = 0.8 if kmh < 48.0 else 0.0
	dev.s_brake = 0.5 if kmh > 58.0 else 0.0


# --- the joiner: P2's hands, from what it sees ------------------------------------------------

func _join(delta: float) -> void:
	var p_ph := net.phase
	if p_ph != _seen_ph:
		_seen_ph = p_ph
		t = 0.0
		dev.release()
		net._note("sees phase %s" % p_ph)
		if p_ph == "walk":
			# what P2 SEES: its camera (the first probe read the body: the same thing before the prediction)
			var cam2 := func(): return boot.players[1].cam.global_position
			net.probe("walk (P2 presses forward)", cam2)
			net.probe("walk first 2 cm (P2 presses forward)", cam2, 0.02)
		if p_ph == "done":
			pass
	t += delta
	var p2: PlayerRig = boot.players[1]
	match p_ph:
		"walk":
			dev.s_move = Vector2(0, 1) if t < 3.0 else (Vector2(1, 0) if t < 5.0 else Vector2.ZERO)
			dev.s_look = Vector2(-0.5, 0.0) if t > 5.0 and t < 8.0 else Vector2.ZERO
		"drive":
			# look out of the side window and back
			dev.s_look = Vector2(0.5 * sin(t * 0.4), 0.0)
		"p2drive":
			if p2.seat_role == "driver":
				if dev.s_throttle == 0.0 and t > 1.5 and t < 2.0:
					var van := func(): return boot.camper.get_global_transform_interpolated().origin
					net.probe("drive (P2 presses the throttle)", van)
					net.probe("drive first 2 cm (P2 presses the throttle)", van, 0.02)
				dev.s_throttle = 1.0 if t > 1.5 and t < 6.5 else 0.0
				dev.s_brake = 1.0 if t >= 6.5 else 0.0
		"shutter":
			_aim_at(net.boot.builder.poi["net_handle"], delta)
			dev.hold["interact"] = t > 0.5
		"toshutter", "release", "done":
			dev.release()


## Turn P2's view onto `at` (as a person would, at a few radians a second).
func _aim_at(at: Vector3, _delta: float) -> void:
	var p2: PlayerRig = boot.players[1]
	var eye := p2.global_position + Vector3(0, p2.eye_height, 0)
	var d := at - eye
	var want_yaw := atan2(-d.x, -d.z)
	var want_pitch := atan2(d.y, Vector2(d.x, d.z).length())
	var dy := wrapf(want_yaw - net.my_yaw, -PI, PI)
	var dp := want_pitch - net.my_pitch
	dev.s_look = Vector2(clampf(-dy * 6.0, -4.0, 4.0), clampf(-dp * 6.0, -4.0, 4.0))


func _finish() -> void:
	if _quit_t >= 0.0:
		return
	net._note("RESULT script finished; starved frames %d" % net.starved)
	net.close_log()
	_quit_t = 1.5


func _lap_cap() -> float:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--netlap="):
			return float(a.substr(9))
	return 1e9
