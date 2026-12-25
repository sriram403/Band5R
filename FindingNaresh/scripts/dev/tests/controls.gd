extends RefCounted
## Who plays with what on one PC: a racing wheel or a virtual stick is never a player's gamepad (the user, 2026-12-25:
## player 2 looked up and roamed by itself), and the choice in the settings hands keyboard and controllers to either player (its page: l12_devices).


func run(pt: PlayTest) -> void:
	var b := pt.boot
	pt.check(InputDevice.gamepad_like(true, {"raw_name": "Xbox 360 Controller"}, "XInput Controller"), "an Xbox controller is a gamepad")
	pt.check(not InputDevice.gamepad_like(false, {"raw_name": "PXN V10 Pro"}, "PXN V10 Pro"), "a racing wheel is not")
	pt.check(not InputDevice.gamepad_like(true, {"raw_name": "Shaul Eizikovich vJoy - Virtual Joystick"}, "vJoy Device"), "a virtual stick is not")
	pt.log_line("plugged in: %s, gamepads: %s" % [Input.get_connected_joypads().map(func(i): return Input.get_joy_name(i)), InputDevice.gamepads()])
	var K := InputDevice.Kind.KBM
	var P := InputDevice.Kind.PAD
	var none: Array[int] = []
	var one: Array[int] = [3]
	var two: Array[int] = [0, 3]
	for row in [[0, none, [K, K]], [1, none, [K, K]], [2, none, [K, K]], [0, one, [K, P]], [1, one, [P, K]], [2, one, [K, P]],
			[0, two, [K, P]], [1, two, [P, K]], [2, two, [P, P]], [3, none, [K, K]], [3, two, [K, K]]]:
		var d := InputDevice.arrange(row[0], row[1])
		pt.check([d[0].kind, d[1].kind] == row[2], "choice %d with %d pads" % [row[0], row[1].size()])
	# in the running game, by the choice in the settings
	var was: int = b.settings.controls
	b.settings.controls = 0
	b._on_joy_changed(0, true)
	b._use_devices(0)
	await pt.wait(0.2)
	pt.check(b.devices[0].kind == K and b.devices[1].kind == P and b.kbm_owner == 0, "player 2 has the controller")
	_choose(b, 1)
	await pt.wait(0.2)
	pt.check(b.devices[0].kind == P and b.devices[1].kind == K and b.kbm_owner == 1, "choice 1 hands player 1 the controller")
	pt.check(b.devices[1].active and pt.p1().dev == b.devices[0] and pt.p2().dev == b.devices[1], "both players hold what was chosen")
	for p in b.players:
		if p.seat != null:
			p.force_exit = true
	await pt.physics_frames(5)
	var y1: float = pt.p1().yaw
	var y2: float = pt.p2().yaw
	pt.pad_axis(JOY_AXIS_RIGHT_X, 1.0)
	await pt.wait(0.4)
	pt.pad_axis(JOY_AXIS_RIGHT_X, 0.0)
	await pt.wait(0.1)
	pt.check(absf(pt.p1().yaw - y1) > 0.2 and absf(pt.p2().yaw - y2) < 0.01, "the stick turns player 1 only")
	y1 = pt.p1().yaw
	pt.mouse(Vector2(300, 0))
	await pt.wait(0.2)
	pt.check(absf(pt.p2().yaw - y2) > 0.1 and absf(pt.p1().yaw - y1) < 0.01, "the mouse turns player 2 only")
	await pt.tap(KEY_TAB)
	pt.check(b.kbm_owner == 1, "TAB swaps nobody while each has their own")
	# two controllers, then one lost
	b._on_joy_changed(1, true)
	_choose(b, 2)
	pt.check(b.devices[0].kind == P and b.devices[1].kind == P and b.devices[0].pad != b.devices[1].pad, "two controllers, one each")
	var kept: int = b.devices[0].pad
	b._on_joy_changed(b.devices[1].pad, false)
	await pt.physics_frames(2)
	pt.check(b.devices[0].pad == kept and b.devices[1].kind == K, "player 2's lost controller leaves player 1's alone")
	pt.check(b.paused and b.pause_note.begins_with("Player 2"), "the game pauses and says whose it was")
	if b.paused:
		b._toggle_pause()
	b._test_pads.clear()
	await _alone(pt)
	b._test_pads.clear()
	b._only_test_pads = false
	b.settings.controls = was
	b.settings.save()
	b._use_devices(was)
	b._set_layout(Boot.Layout.SOLO if b.keyboard_shared() else Boot.Layout.SIDE_BY_SIDE)
	await pt.physics_frames(3)


func _choose(b: Node, n: int) -> void:
	b.settings.controls = n
	b._use_devices(n)
	b._set_layout(b.layout)


## Pretend pads only, whatever is plugged in: alone on the keyboard, then pads that come and go.
func _alone(pt: PlayTest) -> void:
	var b := pt.boot
	var K := InputDevice.Kind.KBM
	b._only_test_pads = true
	b.settings.controls = 0
	b._use_devices(0)
	b._set_layout(Boot.Layout.SOLO)
	if b.kbm_owner == 0:
		await pt.tap(KEY_TAB)
	pt.check(b.keyboard_shared() and b.kbm_owner == 1, "alone, TAB to player 2")
	_choose(b, 1)
	pt.check(b.kbm_owner == 1 and b.devices[1].active and b.views[1].visible and not b.views[0].visible,
		"choice 1 without a controller: still player 2, on the screen and at the keys")
	_choose(b, 0)
	await pt.tap(KEY_TAB)
	# a pad plugged in while player 1 holds a key: no second press
	pt.key(KEY_E, true)
	await pt.physics_frames(4)
	b._on_joy_changed(0, true)
	var again := false
	for i in 4:
		await pt.get_tree().physics_frame
		again = again or b.devices[0].just_pressed("interact")
	pt.check(not again and b.devices[1].kind != K, "a pad for player 2 is no new press of player 1's held key")
	pt.key(KEY_E, false)
	# two controllers wanted, the second one comes later: player 2 keeps theirs
	b.settings.controls = 2
	b._on_joy_changed(1, true)
	pt.check(b.devices[1].pad == 0 and b.devices[0].pad == 1, "the second controller goes to player 1, player 2 keeps theirs")
	b._on_joy_changed(2, true)
	b._on_joy_changed(1, false)
	pt.check(b.devices[1].pad == 0 and b.devices[0].pad == 2, "a lost controller is replaced by the spare, the other one stays")
	if b.paused:
		b._toggle_pause()
	# player 1's only controller lost: whoever sat at the keyboard keeps their own player
	b._on_joy_changed(2, false)
	b.settings.controls = 1
	b._use_devices(1)
	pt.check(b.devices[0].pad == 0 and b.devices[1].kind == K, "player 1 on the only controller")
	b._on_joy_changed(0, false)
	await pt.physics_frames(2)
	pt.check(b.keyboard_shared() and b.kbm_owner == 1 and b.views[1].visible, "it is lost: player 2 stays at the keyboard and on the screen")
	if b.paused:
		b._toggle_pause()
	if b.kbm_owner == 1:
		await pt.tap(KEY_TAB)
