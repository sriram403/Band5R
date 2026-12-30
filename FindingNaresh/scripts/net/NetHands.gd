extends Node

## Test only (`--net=join --netopen`, tools/net_opening.sh): the guest's hands and eyes. The host's test (l16_net) says what
## Player 2 presses here; it goes the whole way a real player's keys go. And it asks what this PC shows.

var net: NetCoop
var dev: ScriptInput
var _until := {}                 ## action -> ms at which it is let go


func _ready() -> void:
	dev = net.local_dev as ScriptInput


func on_event(what: String, data: Variant) -> void:
	match what:
		"press":                     # [action, seconds]
			dev.hold[data[0]] = true
			_until[data[0]] = Time.get_ticks_msec() + int(float(data[1]) * 1000.0)
		"walk":
			dev.s_move = data[0]
			_until["walk"] = Time.get_ticks_msec() + int(float(data[1]) * 1000.0)
		"turn":
			dev.s_look = data[0]
			_until["turn"] = Time.get_ticks_msec() + int(float(data[1]) * 1000.0)
		"pedals":                    # [throttle, brake, steer]
			dev.s_throttle = data[0]
			dev.s_brake = data[1]
			dev.s_steer = data[2]
		"facts":
			net.send(&"rx_event", ["answer", facts(net.boot, net)])
		"places":
			net.send(&"rx_event", ["answer", places(net.mirror, data)])
		"shot":
			_shot(String(data))
		"quit":
			net._note("RESULT guest done, %s, corrections %d (most %.2f m)" % [net.mirror.stats, net.corr_n, net.corr_max])
			net.close_log()
			await get_tree().create_timer(0.5).timeout
			get_tree().quit()


func _process(_delta: float) -> void:
	for a: String in _until.keys():
		if Time.get_ticks_msec() >= int(_until[a]):
			_until.erase(a)
			match a:
				"walk": dev.s_move = Vector2.ZERO
				"turn": dev.s_look = Vector2.ZERO
				_: dev.hold.erase(a)


func _shot(tag: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://net"))
	get_viewport().get_texture().get_image().save_png("user://net/guest_%s.png" % tag)
	net._note("shot guest_%s" % tag)


## What Player 2 reads and what stands in the world, the same question on both PCs.
static func facts(boot: Boot, n: NetCoop) -> Dictionary:
	var c := boot.camper
	var p1: PlayerRig = boot.players[0]
	var p2: PlayerRig = boot.players[1]
	var hud: PlayerHUD = boot.huds[1]
	var st: Story = boot.story
	var tyre: Variant = c.tyre
	var rows := []
	for r: Array in hud.checklist.rows:
		rows.append(str(r[0], "|", r[1]))
	return {"van": c.global_position, "engine": c.engine_on, "tarp": c.attack._tarp.is_visible_in_tree(),
		"back doors": snappedf(c.back_doors.u, 0.1), "cab door": snappedf((c.cab_doors.hinge["driver"] as Node3D).rotation.y, 0.1),
		"flat": c.tyre_flat, "hub": tyre.hub, "jack up": snappedf(tyre.raised, 0.1), "nuts off": tyre.nuts_off(),
		"steps": st.opening_steps.duplicate(), "opening": st.opening_mode, "texts": [st.phone_threads[0].size(), st.phone_threads[1].size()],
		"seen": st.phone_seen.duplicate(), "phone up": p2.phone_open, "phone shown": hud.phone_panel._phone.is_visible_in_tree(), "phone page": p2.phone_mode,
		"thought": p2.thought if p2.thought_t > 0.4 else "", "list": rows, "map": p2.map_open, "map shown": hud.map_view.visible,
		"prompt": p2.prompt_text, "torch": p2.flashlight.visible,
		"p1 at": p1.global_position, "p2 at": n.p2_body_view() if not n.is_host else p2.global_position, "p1 seat": p1.seat_role, "p2 seat": p2.seat_role,
		"p1 holds": p1.held.item_name if p1.held != null else "", "p2 holds": p2.held.item_name if p2.held != null else "",
		"eyes": p2.cam.global_position}


## Where these numbers are and whether they can be seen: [place, seen], [] for what is not there.
static func places(m: NetMirror, which: Array) -> Array:
	var out := []
	for i: int in which:
		var nd := m.node(i) as Node3D
		out.append([] if nd == null or not nd.is_inside_tree() else [nd.global_position, nd.is_visible_in_tree()])
	return out
