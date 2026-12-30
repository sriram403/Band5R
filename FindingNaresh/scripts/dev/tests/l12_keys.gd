extends RefCounted
## List 12 (the user, 2026-12-25), keyboard and mouse: H horn, Q engine, the phone by the four arrows alone, and the
## gear lever on the right mouse button. Also Player 2's mouse on the lever as it comes in over the net.

var pt: PlayTest


func _tap(k: Key) -> void:
	await pt.tap(k)
	await pt.get_tree().process_frame
	await pt.physics_frames(2)


func _hold(k: Key, s: float) -> void:
	pt.key(k, true)
	await pt.wait(s)


func _rmb(down: bool) -> void:
	pt.mouse_button(MOUSE_BUTTON_RIGHT, down)
	await pt.physics_frames(4)


func _hand(steps: Vector2) -> void:
	await pt._l6_hand(Vector2(steps.x, -steps.y) / (0.0022 * Gearbox.HAND))


func _footer(l: Label) -> String:
	return l.text.replace("\u00a0", " ").replace("\u2011", "-")


func run(t: PlayTest) -> void:
	pt = t
	await pt.fresh_hands()
	await pt.reset_camper(6)
	var c := pt.camper()
	var st: Story = pt.boot.story
	var threads0: Array = st.phone_threads.duplicate(true)
	var seen0: Array = st.phone_seen.duplicate()
	var tex0: Texture2D = st.photo_texture
	var manual0: bool = c.gearbox.manual
	var sens0: float = pt.boot.settings.gear_sens
	pt.boot.settings.gear_sens = 1.0
	c.fuel = 40.0
	c.battery = 1.0
	c.engine_on = false
	c.set_parking_brake(true)
	pt.p1().set_phone_open(false)
	await _van_keys()
	await _lever()
	await _online_lever()
	await _phone(st)
	st.phone_threads = threads0
	st.phone_seen = seen0
	st.photo_texture = tex0
	st.flags.erase("photo_spot")
	c.gearbox.set_manual(manual0, false)
	pt.boot.settings.gear_sens = sens0
	c.engine_on = false


func _van_keys() -> void:
	var c := pt.camper()
	var p := pt.p1()
	await pt.place_player(p, c.global_transform * Vector3(-3.0, 0.3, -1.8), 0.0)
	p.whistle_cd = 0.0
	var w := p.whistle_count
	await _tap(KEY_Q)
	pt.check(p.whistle_count == w + 1 and not c.engine_on, "on foot Q whistles")
	p.enter_seat(c, c.seat_nodes["driver"], "driver")
	await pt.wait(0.3)
	await _tap(KEY_X)
	pt.check(not c.engine_on, "X does nothing to the engine any more")
	await _hold(KEY_Q, 0.2)
	var quiet := c.attack._horn.target < 0.5
	pt.key(KEY_Q, false)
	await pt.wait(1.5)
	pt.check(c.engine_on and quiet and p.whistle_count == w + 1, "Q starts the engine, no horn, no whistle")
	await _hold(KEY_H, 0.3)
	pt.check(c.attack._horn.target > 0.5 and c.engine_on, "H is the horn")
	pt.key(KEY_H, false)
	await pt.wait(0.4)
	pt.check(c.attack._horn.target < 0.5, "let go: quiet")
	p.set_map_open(true)
	await pt.wait(0.2)
	if p.map_open:
		await _tap(KEY_Q)
		pt.check(c.engine_on, "with the map up Q only turns the stamps, the engine runs on")
		p.set_map_open(false)
	else:
		pt.check(false, "the map could be opened in the driver's seat")
	await pt.wait(0.2)
	await _tap(KEY_Q)
	await pt.wait(0.3)
	pt.check(not c.engine_on, "Q stops it")


func _lever() -> void:
	var c := pt.camper()
	var g := c.gearbox
	var p := pt.p1()
	g.set_manual(false, false)
	var yaw := p._seat_yaw
	await _rmb(true)
	await pt._l6_hand(Vector2(80, 0))
	var card := pt.boot.huds[0].get_node_or_null("GearView") as GearView
	pt.check(g.hand_by == null and not g.manual and (card == null or not card.visible) and p.zoom < 1.01 and not is_equal_approx(yaw, p._seat_yaw),
		"automatic gears: the right button does nothing, the view still turns")
	await _rmb(false)
	p._seat_yaw = 0.0
	p.pitch = 0.0
	g.set_manual(true, false)
	await pt.wait(0.2)
	await _tap(KEY_G)
	await _hold(KEY_G, 0.1)
	pt.check(g.hand_by == null, "G is no longer the lever")
	pt.key(KEY_G, false)
	await _rmb(true)
	var was := Vector2(p._seat_yaw, p.pitch)
	await _hand(Vector2(-1.2, 0))
	await _hand(Vector2(0, 1.2))
	pt.check(g.gear == 1 and was.is_equal_approx(Vector2(p._seat_yaw, p.pitch)), "right button held, left and forward: first, the view stands still (%d)" % g.gear)
	card = pt.boot.huds[0].get_node_or_null("GearView") as GearView
	pt.check(card != null and card.visible, "the card shows the gate")
	await pt.shot("l12_lever")
	await _hand(Vector2(0, -2.4))
	pt.check(g.gear == 2, "pulled back: second (%d)" % g.gear)
	await _rmb(false)
	await pt._l6_hand(Vector2(80, 0))
	pt.check(g.hand_by == null and g.gear == 2 and not is_equal_approx(was.x, p._seat_yaw) and not card.visible, "let go: hand off, the gear stays, the mouse looks round")
	await _tap(KEY_0)
	await pt.wait(0.4)
	pt.check(g.gear == Gearbox.N, "0 still is neutral")
	# another window takes the focus, then the pause page, both with the button held
	await _rmb(true)
	var on := g.hand_by == p
	pt.boot.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	await pt.physics_frames(6)
	pt.check(on and g.hand_by == null and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT), "focus lost with the button held: the hand is off, the button is up")
	await _rmb(false)
	await _rmb(true)
	on = g.hand_by == p
	pt.boot._toggle_pause()
	await pt.wait(0.2)
	pt.boot._toggle_pause()
	await pt.physics_frames(6)
	pt.check(on and not pt.boot.paused and g.hand_by == null, "back from the pause page: the hand is off")
	was = Vector2(p._seat_yaw, p.pitch)
	await pt._l6_hand(Vector2(80, 0))
	pt.check(not is_equal_approx(was.x, p._seat_yaw), "and the mouse looks round")
	await _rmb(false)
	await _rmb(true)
	pt.check(g.hand_by == p, "pressed anew: on again")
	# seats swapped with it held
	c.swap_roles()
	await pt.physics_frames(6)
	pt.check(p.seat_role == "passenger" and g.hand_by == null, "seats swapped with the button held: the new passenger's hand is off (%s)" % p.seat_role)
	was = Vector2(p._seat_yaw, p.pitch)
	await pt._l6_hand(Vector2(80, 0))
	pt.check(not is_equal_approx(was.x, p._seat_yaw), "and their view turns")
	await _rmb(false)
	# getting in with the button already down
	p.force_exit = true
	await pt.wait(0.3)
	await _rmb(true)
	p.enter_seat(c, c.seat_nodes["driver"], "driver")
	await pt.physics_frames(4)
	pt.check(g.hand_by == p, "button already down on getting in: the hand is on the lever")
	await _rmb(false)
	p.force_exit = true
	await pt.wait(0.3)
	# the passenger's right button is the binoculars
	var bino := p.has_binoculars
	p.has_binoculars = true
	p.enter_seat(c, c.seat_nodes["passenger"], "passenger")
	await pt.wait(0.2)
	await _rmb(true)
	await pt.wait(0.4)
	pt.check(p.zoom > 1.5 and g.hand_by == null, "passenger: the right button zooms (%.1fx), no hand on the lever" % p.zoom)
	await _rmb(false)
	p.has_binoculars = bino
	p.force_exit = true
	await pt.wait(0.3)


## Player 2 online with a mouse: what the joining game sends, fed in here.
func _online_lever() -> void:
	var c := pt.camper()
	var g := c.gearbox
	var q := pt.p2()
	var dev0 := q.dev
	var r := RemoteInput.new()
	r.shown_kind = InputDevice.Kind.KBM
	q.enter_seat(c, c.seat_nodes["driver"], "driver")
	g.set_manual(true, false)
	await pt.physics_frames(3)
	q.dev = r
	var way := Vector2.ZERO
	var n := 0
	for step: Vector2 in [Vector2(-0.12, 0), Vector2(0, 0.12)]:
		for i in 12:
			n += 1
			way += step
			r.feed({"q": n, "h": ["gear_hand", "zoom"], "lv": way})
			r.poll()
			await pt.physics_frames(1)
	pt.check(g.gear == 1 and g.hand_by == q, "online: Player 2's mouse moves the lever into first (%d, %s)" % [g.gear, g.lever])
	r.feed({"q": n + 1, "h": [], "lv": way})
	r.poll()
	await pt.physics_frames(2)
	pt.check(g.hand_by == null, "online: let go")
	# the journal open while the mouse moves: nothing is saved up for afterwards
	g.net_set(true, Gearbox.N)
	g.lever = Vector2.ZERO
	q.journal_open = true
	way += Vector2(0, 3.0)
	r.feed({"q": n + 2, "h": ["gear_hand"], "lv": way})
	r.poll()
	await pt.physics_frames(2)
	q.journal_open = false
	r.feed({"q": n + 3, "h": ["gear_hand"], "lv": way})
	r.poll()
	await pt.physics_frames(4)
	pt.check(g.gear == Gearbox.N and g.lever.length() < 0.2, "online: what the mouse did in the journal does not land on the lever (%s)" % g.lever)
	r.feed({"q": n + 4, "h": [], "lv": way})
	r.poll()
	await pt.physics_frames(2)
	await _sending(q, r, n + 4)
	q.dev = dev0
	g.set_manual(false, false)
	q.force_exit = true
	await pt.wait(0.3)


## The joining game's half without a second game: the real look and packet code, its packets caught here.
class Half extends NetCoop:
	var caught: Array = []
	func _ready() -> void: pass
	func _process(_d: float) -> void: pass
	func _physics_process(_d: float) -> void: pass
	func _input(_e: InputEvent) -> void: pass
	func send(_method: StringName, args: Array) -> void: caught = args[0]


func _sending(q: PlayerRig, r: RemoteInput, seq: int) -> void:
	var g := pt.camper().gearbox
	var h := Half.new()
	h.name = "L12Half"
	h.boot = pt.boot
	h.remote = r
	h.local_dev = InputDevice.keyboard()
	h._in_seq = seq
	h._lever_way = r._lever_seen
	pt.add_child(h)
	await _rmb(true)
	var px := 1.0 / (0.0022 * Gearbox.HAND)
	for step: Vector2 in [Vector2(-0.12, 0), Vector2(0, -0.12)]:
		for i in 12:
			await _half_tick(h, r, step * px)
	pt.check(g.gear == 1 and h.my_seat_yaw == 0.0 and h.my_pitch == 0.0, "online, the sending half: a real held button and mouse put the lever in first, their view stands still (%d, %s, yaw %.2f)" % [g.gear, g.lever, h.my_seat_yaw])
	# the phone up on the host: its answer lets the view go
	q.set_phone_open(true)
	for i in 40:
		await _half_tick(h, r, Vector2(4, 0))
	var yaw := h.my_seat_yaw
	pt.check(g.hand_by == null and yaw < -0.01 and g.gear == 1, "with their phone up the held button does not hold the view (%.2f)" % yaw)
	q.set_phone_open(false)
	await _rmb(false)
	await _half_tick(h, r, Vector2.ZERO)
	await _half_tick(h, r, Vector2(20, 0))
	pt.check(h.my_seat_yaw < yaw and g.hand_by == null, "let go: they look round")
	h.queue_free()


func _half_tick(h: Half, r: RemoteInput, px: Vector2) -> void:
	h.local_dev.poll()
	h.local_dev.feed_mouse(px)
	h._local_look(1.0 / 60.0)
	h._send_input()
	for p: Dictionary in h.caught:
		r.feed(p)
	r.poll()
	await pt.physics_frames(1)
	h._snaps = [[0.0, h._build_snap()]]


## Nothing but the four arrows, on every page.
func _phone(st: Story) -> void:
	var c := pt.camper()
	var p := pt.p1()
	var panel: PhonePanel = pt.boot.huds[0].phone_panel
	await pt.place_player(p, c.global_transform * Vector3(-3.0, 0.3, -1.8), 0.0)
	var img := Image.create(64, 48, false, Image.FORMAT_RGB8)
	img.fill(Color.GRAY)
	st.photo_texture = ImageTexture.create_from_image(img)
	st.phone_threads = [[], []]
	st.phone_seen = [0, 0]
	for i in 9:
		st._send_phone(0, "Naresh's mother", "Text %d. Please find him and bring him home, he has not answered in four days." % (i + 1))
	st._send_phone(0, "P2", "Look at this.")
	(st.phone_threads[0][-1] as Dictionary)["photo"] = true
	st.flags["photo_spot"] = true
	p.photo_gallery.clear()
	await pt.wait(0.3)
	await _tap(KEY_UP)
	await pt.wait(0.2)
	pt.check(p.phone_open and p.phone_mode == "chats", "Up takes it out, on the list of chats: there are new texts (List 15)")
	await _tap(KEY_LEFT)
	pt.check(p.phone_mode == "home" and p.phone_pick == 0, "Left: home")
	pt.check(_footer(panel._footer) == "[Up / Down] Choose · [Right] Open · [Left] Put away", "home: '%s'" % _footer(panel._footer))
	await pt.shot("l12_phone_home")
	await _tap(KEY_LEFT)
	pt.check(not p.phone_open and not pt.boot.paused, "Left on the home page puts it away")
	await _tap(KEY_UP)
	# chats, the photo in one of them, zoom
	pt.check(p.phone_mode == "chats" and p.phone_contact == "P2", "the list, the mark on the new photo (%s)" % p.phone_contact)
	await _tap(KEY_RIGHT)
	await pt.wait(0.2)
	pt.check(p.phone_mode == "messages", "Right opens the chats (%s)" % p.phone_contact)
	if p.phone_contact != "Naresh's mother":
		if p.chat_has_photo(st):
			await _tap(KEY_RIGHT)
		await _tap(KEY_RIGHT)
		await pt.wait(0.2)
	pt.check(p.phone_mode == "messages" and p.phone_contact == "Naresh's mother", "Right goes on to the other chat (%s, %s)" % [p.phone_mode, p.phone_contact])
	await _tap(KEY_UP)
	await _tap(KEY_UP)
	pt.check(p.phone_scroll == 2, "Up scrolls back (%d)" % p.phone_scroll)
	await _tap(KEY_DOWN)
	pt.check(p.phone_scroll == 1, "Down scrolls on (%d)" % p.phone_scroll)
	await _tap(KEY_RIGHT)
	await pt.wait(0.2)
	pt.check(p.phone_contact == "P2" and p.phone_mode == "messages", "Right: the chat with the photo")
	pt.check(_footer(panel._footer).begins_with("[Right] Zoom photo") and _footer(panel._footer).ends_with("[Left] Back"), "it says so: '%s'" % _footer(panel._footer))
	await pt.shot("l12_phone_chat")
	await _tap(KEY_RIGHT)
	await _tap(KEY_UP)
	await _tap(KEY_UP)
	await _tap(KEY_DOWN)
	await pt.wait(0.2)
	pt.check(p.phone_mode == "zoom" and is_equal_approx(p.phone_zoom, 1.3), "Right opens the photo, Up / Down zoom (%s, %.1f)" % [p.phone_mode, p.phone_zoom])
	pt.check(_footer(panel._zoom_footer) == "[Up / Down] Zoom · [Right] Other chat · [Left] Back", "zoom: '%s'" % _footer(panel._zoom_footer))
	await pt.shot("l12_phone_zoom")
	await _tap(KEY_LEFT)
	pt.check(p.phone_mode == "messages" and p.phone_contact == "P2", "Left: back in the chat")
	await _tap(KEY_RIGHT)
	await _tap(KEY_RIGHT)
	pt.check(p.phone_mode == "messages" and p.phone_contact == "Naresh's mother", "from the photo Right goes on to the next chat")
	await _tap(KEY_LEFT)
	pt.check(p.phone_mode == "chats", "Left: the list")
	await _tap(KEY_LEFT)
	pt.check(p.phone_mode == "home" and p.phone_pick == 0, "Left: home")
	# camera
	await _tap(KEY_DOWN)
	await _tap(KEY_DOWN)
	await _tap(KEY_RIGHT)
	pt.check(p.phone_mode == "camera", "the camera (%s)" % p.phone_mode)
	for i in 2:
		await _tap(KEY_RIGHT)
		await pt.wait(1.6)
	pt.check(p.photo_gallery.size() == 2, "Right takes the photo (%d)" % p.photo_gallery.size())
	pt.check(_footer(panel._vf_footer_lbl) == "[Right] Snap photo · [Left] Back", "camera: '%s'" % _footer(panel._vf_footer_lbl))
	await pt.shot("l12_phone_camera")
	# his photo beside yours
	p.phone_review_tex = p.photo_gallery[0]
	p.phone_review_t = 60.0
	await pt.wait(0.2)
	pt.check(_footer(panel._review_footer) == "[Right] Continue", "review: '%s'" % _footer(panel._review_footer))
	await _tap(KEY_RIGHT)
	pt.check(p.phone_review_tex == null and p.phone_mode == "camera" and p.photo_gallery.size() == 2, "Right goes on from the two photos, no new picture")
	await _tap(KEY_LEFT)
	pt.check(p.phone_mode == "home" and p.phone_pick == 2, "Left: home")
	# van page
	await _tap(KEY_UP)
	await _tap(KEY_RIGHT)
	c.door_locks.restore({})
	await _tap(KEY_DOWN)
	await _tap(KEY_RIGHT)
	await pt.wait(0.2)
	pt.check(p.phone_mode == "van" and c.door_locks.locked["passenger"] and not c.door_locks.locked["driver"], "van: Down to the passenger's door, Right locks it")
	pt.check(_footer(panel._footer) == "[Up / Down] Choose · [Right] Unlock · [Left] Back", "van: '%s'" % _footer(panel._footer))
	await _tap(KEY_RIGHT)
	pt.check(not c.door_locks.locked["passenger"], "and unlocks it")
	await _tap(KEY_LEFT)
	# gallery
	await _tap(KEY_DOWN)
	await _tap(KEY_DOWN)
	await _tap(KEY_RIGHT)
	await pt.wait(0.2)
	pt.check(p.phone_mode == "gallery" and p.gallery_index == 0, "the photos (%s)" % p.phone_mode)
	await _tap(KEY_DOWN)
	pt.check(p.gallery_index == 1, "Down turns to the next")
	await _tap(KEY_UP)
	pt.check(p.gallery_index == 0, "Up turns back")
	pt.check(_footer(panel._gallery_footer) == "[Up / Down] Turn · [Left] Back", "photos: '%s'" % _footer(panel._gallery_footer))
	await _tap(KEY_LEFT)
	await _tap(KEY_LEFT)
	pt.check(not p.phone_open and not pt.boot.paused, "Left, Left: away, and nothing paused")
	# the arrows are the journal's while that is open (it only opens in the parked van)
	c.engine_on = false
	c.set_parking_brake(true)
	p.enter_seat(c, c.seat_nodes["driver"], "driver")
	await pt.wait(0.5)
	await _tap(KEY_J)
	pt.check(p.journal_open, "J opens the journal in the parked van")
	await _tap(KEY_UP)
	pt.check(p.journal_open and not p.phone_open, "in the journal Up stays the journal's")
	await _tap(KEY_ESCAPE)
	await _tap(KEY_UP)
	pt.check(not p.journal_open and p.phone_open, "the journal away, Up takes the phone out in the seat too")
	await _tap(KEY_LEFT)
	p.force_exit = true
	await pt.wait(0.2)
	p.photo_gallery.clear()
	await pt.wait(0.2)
