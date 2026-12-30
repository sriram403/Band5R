extends RefCounted
## List 12 (the user, 2026-12-25: "split view with horizontal direction, the UI is not really that good for that screen, phone
## is not clearly visible"): every phone page and the main HUD states in all three layouts, on a 2560x1440 and a 1600x900
## window. Nothing over the edge, nothing over something else, no words under 20 px on the 2560x1440 screen, the driver's
## road free beside the phone, and the layout chosen with real keys: Settings and F2, and remembered.

const LEAST := 20.0                    ## px of the 2560x1440 screen
const NAMES := ["side", "stacked", "solo"]
const LONG := "Naresh was here. The pump by the red shed still turns if one of you holds the lever while the other opens the valve, slowly."
var pt: PlayTest
var where := ""


func run(t: PlayTest) -> void:
	pt = t
	var b := pt.boot
	var st: Story = b.story
	var win := DisplayServer.window_get_size()
	var layout0: int = b.layout
	var keep := [st.phone_threads.duplicate(true), st.phone_seen.duplicate(), st.photo_texture, b.settings.split]
	var cfg := FileAccess.get_file_as_bytes(GameSettings.PATH) if FileAccess.file_exists(GameSettings.PATH) else PackedByteArray()
	await pt.fresh_hands()
	await pt.reset_camper(6)
	b._on_joy_changed(0, true)
	pt.camper().set_parking_brake(true)
	await _choose()
	st.phone_threads = [[], []]
	st.phone_seen = [0, 0]
	for i in 5:
		st._send_phone(0, "Naresh's mother", "Text %d. Please find him and bring him home, he has not answered in four days." % (i + 1))
	st._send_phone(0, "P2", "I'm free. Come get me.")
	if st.photo_texture == null:
		st.photo_texture = ImageTexture.create_from_image(Image.create(640, 480, false, Image.FORMAT_RGB8))
	st._send_phone(0, "Naresh", "This is where I stood.", true)
	for px: Vector2i in [Vector2i(2560, 1440), Vector2i(1600, 900)]:
		DisplayServer.window_set_size(px)
		await pt.wait(0.4)
		for l: int in [Boot.Layout.STACKED, Boot.Layout.SIDE_BY_SIDE, Boot.Layout.SOLO]:
			b.kbm_owner = 0
			b._set_layout(l)
			await pt.wait(0.3)
			where = "%s %d" % [NAMES[l], px.x]
			await _states(l)
	await _turned()
	await _car_card()
	DisplayServer.window_set_size(win)
	st.phone_threads = keep[0]
	st.phone_seen = keep[1]
	st.photo_texture = keep[2]
	b.settings.split = keep[3]
	if cfg.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameSettings.PATH))
	else:
		var f := FileAccess.open(GameSettings.PATH, FileAccess.WRITE)
		f.store_buffer(cfg)
		f.close()
	b._set_layout(layout0)
	await pt._unplug_test_pad()


## The row in Settings by real keys, the running game changes at once, the file keeps it; F2 says the same.
func _choose() -> void:
	var b := pt.boot
	b.settings.split = 0
	b._set_layout(Boot.Layout.SIDE_BY_SIDE)
	await pt.tap(KEY_ESCAPE)
	b.menu_sel = b._menu_items().find("Settings")
	await pt.tap(KEY_ENTER)
	for i in 40:
		if String(b._menu_items()[b.menu_sel]).begins_with("Split screen"):
			break
		await pt.tap(KEY_DOWN)
	pt.check(b._menu_items()[b.menu_sel] == "Split screen: Side by side", "Settings has the row (%s)" % b._menu_items()[b.menu_sel])
	await pt.tap(KEY_RIGHT)
	pt.check(b.layout == Boot.Layout.STACKED and b.split.vertical, "Right in the row: one above the other at once")
	await pt.wait(0.2)
	await pt.shot("l12_view_settings")
	var page: Variant = b.overlay.get_viewport_rect().size
	pt.check((b.overlay._rows[-1] as Rect2).end.y < page.y - 62.0, "the settings fit above the foot line")
	var again := GameSettings.new()
	again.load_file()
	pt.check(again.split == 1, "it is remembered")
	await pt.tap(KEY_ESCAPE)
	await pt.tap(KEY_ESCAPE)
	await pt.wait(0.2)
	if b.paused:
		b._toggle_pause()
	b._set_layout(Boot.Layout.SOLO)
	b.test_f2_keeps = true
	await pt.tap(KEY_F2)
	pt.check(b.layout == Boot.Layout.SIDE_BY_SIDE and b.settings.split == 0, "F2 to side by side: the row follows")
	await pt.tap(KEY_F2)
	pt.check(b.layout == Boot.Layout.STACKED and b.settings.split == 1, "F2 to top and bottom: the row follows")
	b.test_f2_keeps = false
	# split again for real: the controller goes (one view, paused), and comes back
	b._on_joy_changed(0, false)
	await pt.wait(0.2)
	pt.check(b.layout == Boot.Layout.SOLO, "without the controller: one view")
	b._on_joy_changed(0, true)
	await pt.wait(0.2)
	pt.check(b.layout == Boot.Layout.STACKED and b.split.vertical, "the controller back: split as chosen, top and bottom")
	if b.paused:
		b._toggle_pause()
	b.settings.split = 0
	b._on_joy_changed(0, false)
	await pt.wait(0.2)
	b._on_joy_changed(0, true)
	await pt.wait(0.2)
	pt.check(b.layout == Boot.Layout.SIDE_BY_SIDE, "and side by side when that is chosen")
	if b.paused:
		b._toggle_pause()
	await pt.wait(0.2)


func _states(l: int) -> void:
	var b := pt.boot
	var c := pt.camper()
	var p := pt.p1()
	var hud: PlayerHUD = b.huds[0]
	# on foot: prompt, thought, note, spoken line
	p.force_exit = p.seat != null
	await pt.physics_frames(4)
	await pt.place_player(p, c.global_transform * Vector3(-2.6, 0.3, -1.8), 0.0)
	await pt.look_at_point(p, c.global_transform * Vector3(-1.2, 1.4, -1.8))
	await pt.wait(0.2)
	await _look("foot", l)
	p.think("One roll won't mend all that. We need something for the hose as well, and water.", 3.0, "E")
	await pt.wait(0.35)
	await _look("thought", l)
	pt.check(hud.bubble.visible, "%s: the thought is up" % where)
	p.thought_t = 0.0
	p.say(LONG, 20.0)
	p.speech.emit("Naresh", "Left a bit. No, the other left. Now hold it there while I look for the other end of the rope.", 20.0)
	await pt.wait(0.4)
	await _look("note", l)
	# the phone, page by page, with the note and the spoken line still up
	p.phone_battery = 0.6
	b.story.flags["photo_spot"] = true
	p.set_phone_open(true)
	for page: String in ["home", "chats", "messages", "van", "zoom", "camera"]:
		p.phone_mode = page
		p.phone_contact = "Naresh" if page == "zoom" else "Naresh's mother"
		await pt.wait(0.35)
		await _look(page, l)
	hud.dismiss_note()
	var pic: Variant = b.viewports[0].get_texture().get_image()
	if pic == null or pic.is_empty():
		pic = Image.create(640, 480, false, Image.FORMAT_RGB8)
	pic.resize(640, 480)
	var shots0 := p.photo_gallery.duplicate()
	p.photo_gallery.push_front(ImageTexture.create_from_image(pic))
	p.phone_mode = "gallery"
	await pt.wait(0.3)
	await _look("gallery", l)
	p.phone_review_tex = p.photo_gallery[0]
	p.phone_review_t = 5.0
	await pt.wait(0.3)
	await _look("review", l)
	p.phone_review_tex = null
	p.photo_gallery.assign(shots0)
	p.phone_mode = "home"
	p.phone_battery = 0.0
	await pt.wait(0.3)
	await _look("dead", l)
	p.phone_battery = 1.0
	p.set_phone_open(false)
	b.story.flags.erase("photo_spot")
	hud.clear_messages()
	# map and journal
	p.set_map_open(true)
	p.paper_map.go_home(0)
	await pt.wait(0.4)
	var m := p.paper_map
	pt.check(_page(hud).encloses(m.paper_rect().grow(10.0)), "%s: the map lies inside the view" % where)
	# the pencil to the side, near the sheet's edge: on this sheet, and on the square one the partner sees in the hands
	var c0 := m.cursor
	var side := 1.0 if c0.x < 0.5 else -1.0
	for i in 45:                              # the wide sheet opens with home far left of its middle: a longer way
		pt.mouse(Vector2(14.0 * side, 0) / p.dev.look_sensitivity)
		await pt.get_tree().process_frame
	await pt.wait(0.15)
	var pencil := m.paper_to_screen(m.cursor)
	var off := (pencil.x - m.paper_rect().get_center().x) * side
	pt.check((m.cursor.x - c0.x) * side > 0.05 and off > m.paper_rect().size.y * 0.3, "%s: the mouse takes the pencil to the side (%.0f px off the middle)" % [where, off])
	pt.check(m.paper_rect().has_point(pencil), "%s: the pencil is on the map (%s in %s)" % [where, pencil, m.paper_rect()])
	var copy: PaperMap = p._map_vp.get_child(0) if p._map_vp != null else null
	pt.check(copy != null and copy.cursor.is_equal_approx(m.cursor) and copy.paper_rect().has_point(copy.paper_to_screen(copy.cursor)),
		"%s: and on the sheet in their hands (%s of %s)" % [where, copy.paper_to_screen(copy.cursor) if copy != null else Vector2.ZERO, copy.size if copy != null else Vector2.ZERO])
	if l == Boot.Layout.STACKED:
		pt.check(m.paper_rect().size.x > m.paper_rect().size.y * 1.8, "%s: the map uses the width (%s)" % [where, m.paper_rect().size])
	var under: Array[String] = []
	var boxes := _boxes(hud)
	for n: String in boxes:
		if (boxes[n] as Rect2).intersects(m.paper_rect().grow(9.0)):
			under.append(n)
	pt.check(under.is_empty(), "%s: no words half under the map %s" % [where, under])
	await pt.shot("l12_view_%s_map" % where.replace(" ", "_"))
	if copy != null and not pt.headless:
		p._map_vp.get_texture().get_image().save_png(pt.shots_dir + "/test_l12_view_%s_hands.png" % where.replace(" ", "_"))
	p.set_map_open(false)
	p.journal_open = true
	await pt.wait(0.3)
	await pt.shot("l12_view_%s_journal" % where.replace(" ", "_"))
	p.journal_open = false
	# driving: a warning, a note, the gear lever's card, then the phone beside the road
	p.enter_seat(c, c.seat_nodes["driver"], "driver")
	p._seat_yaw = 0.0
	p.pitch = -0.05
	c.start_fail = "The starter turns, the engine won't catch: the radiator is boiled dry. It needs coolant, or water."
	c.start_fail_t = 30.0
	p.say(LONG, 20.0)
	p.speech.emit("Naresh", "Slowly over the bridge, it was never meant for a van.", 20.0)
	var manual0: bool = c.gearbox.manual
	c.gearbox.set_manual(true, false)           # with automatic gears there is no lever to hold, so no card
	_lever(true)
	await pt.wait(0.4)
	var card := hud.get_node_or_null("GearView") as Control
	pt.check(card != null and card.visible, "%s: the gear card is up" % where)
	await _look("driver", l)
	_lever(false)
	c.gearbox.set_manual(manual0, false)
	p.set_phone_open(true)
	await pt.wait(0.35)
	await _look("driver_phone", l)
	var road := p.cam.unproject_position(p.cam.global_position - c.global_basis.z * 60.0)
	pt.check(not hud.phone_panel._phone.get_rect().grow(20.0).has_point(road), "%s: the road ahead is free beside the phone (%s, phone %s)" % [where, road, hud.phone_panel._phone.get_rect()])
	p.set_phone_open(false)
	c.start_fail_t = 0.0
	hud.clear_messages()
	await pt.wait(0.1)


## The layout changes while the phone is out, on every page that is laid out anew; and a 5:4 window, whose low view is higher.
func _turned() -> void:
	var b := pt.boot
	var p := pt.p1()
	p.force_exit = p.seat != null
	await pt.physics_frames(4)
	var win := DisplayServer.window_get_size()
	for px: Vector2i in [win, Vector2i(1280, 1024)]:
		DisplayServer.window_set_size(px)
		await pt.wait(0.4)
		p.set_phone_open(true)
		for page: String in ["home", "chats", "messages", "van"]:
			p.phone_mode = page
			for l: int in [Boot.Layout.SIDE_BY_SIDE, Boot.Layout.STACKED, Boot.Layout.SOLO, Boot.Layout.STACKED, Boot.Layout.SIDE_BY_SIDE]:
				b._set_layout(l)
				await pt.wait(0.3)
				where = "turned %s %d" % [NAMES[l], px.x]
				var pp: PhonePanel = b.huds[0].phone_panel
				pt.check(p.phone_open and p.phone_mode == page and pp._flat == (l == Boot.Layout.STACKED), "%s, %s: the phone lies on its side only in the low view" % [where, page])
				pt.check((pp._head.get_parent() == pp._status) == pp._flat, "%s, %s: its header went along" % [where, page])
				await _look(page, l)
		p.set_phone_open(false)
	DisplayServer.window_set_size(win)
	await pt.wait(0.3)


## The card before a stopped car, with somebody talking.
func _car_card() -> void:
	var b := pt.boot
	var p := pt.p1()
	p.force_exit = p.seat != null
	var cars: Array = await pt._l6_only(["SlowCar1"])
	var tr: Traffic = b.builder.traffic
	for l: int in [Boot.Layout.STACKED, Boot.Layout.SIDE_BY_SIDE, Boot.Layout.SOLO]:
		b._set_layout(l)
		where = "%s 1600" % NAMES[l]
		var c: TrafficCar = cars[0]
		c.enter_lane(405.0, 1, tr.turnings["home"], tr.turnings["mill"])
		c.speed = 0.0
		var h := c._heading
		await pt.place_player(p, c._pos + h * (c.body_half + 3.0) + Vector3.UP * 0.3, atan2(h.x, h.z))
		p.speech.emit("Naresh", "Send them back, there is no room for two up here.", 5.0)
		await pt.wait(0.7)
		pt.check(b.huds[0].wave_card.visible, "%s: the card before a car is up" % where)
		await _look("car", l)
	b.huds[0].clear_messages()
	pt._l6_all_back()


## The hand on the gear lever: the right mouse button.
func _lever(down: bool) -> void:
	pt.mouse_button(MOUSE_BUTTON_RIGHT, down)


func _page(hud: PlayerHUD) -> Rect2:
	return Rect2(Vector2.ZERO, hud.size).grow(0.5)


## What stands on the glass now: name -> where.
func _boxes(hud: PlayerHUD) -> Dictionary:
	var out := {}
	var pp := hud.phone_panel
	for c: Control in [hud._warn, hud._speech, hud._role, hud._hint, hud._naresh_plan, pp._badge]:
		if c.is_visible_in_tree() and String(c.get("text")) != "":
			out[_name_of(hud, c)] = _words(c)
	for c: Control in [hud._note, hud.wave_card, hud.get_node_or_null("GearView"), pp._phone, pp._zoom_panel, pp._review_panel, pp._gallery_panel,
			pp._vf_batt_box, pp._vf_thumb_box, pp._vf_footer_box]:
		if c != null and c.is_visible_in_tree():
			out[_name_of(hud, c)] = c.get_global_rect()
	if hud._line.visible:
		out["prompt"] = hud.line_rect
	if hud.bubble.visible:
		out["thought"] = hud.bubble.plate()
	return out


func _name_of(hud: PlayerHUD, c: Control) -> String:
	for v: String in ["_warn", "_speech", "_role", "_hint", "_naresh_plan", "_note"]:
		if hud.get(v) == c:
			return v.trim_prefix("_")
	return String(c.name) if not String(c.name).begins_with("@") else "phone badge"


## Where a label's words really are: the label itself is often far wider.
func _words(c: Control) -> Rect2:
	var l := c as Label
	var r := l.get_global_rect()
	var wide := 0.0
	var font := l.get_theme_font("font")
	for t in l.text.split("\n"):
		wide = maxf(wide, font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x)
	wide = minf(wide, r.size.x)
	var high := minf(l.get_line_count() * float(l.get_line_height()), r.size.y)
	var x := r.position.x
	if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
		x += (r.size.x - wide) * 0.5
	elif l.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		x += r.size.x - wide
	var y := r.position.y if l.vertical_alignment != VERTICAL_ALIGNMENT_BOTTOM else r.end.y - high
	return Rect2(x, y, wide, high)


func _look(state: String, l: int) -> void:
	var hud: PlayerHUD = pt.boot.huds[0]
	var at := "%s, %s" % [where, state]
	var boxes := _boxes(hud)
	var bad: Array[String] = []
	var names := boxes.keys()
	for i in names.size():
		var r: Rect2 = boxes[names[i]]
		if not _page(hud).encloses(r):
			bad.append("%s runs off %s" % [names[i], r])
		for k in i:
			if r.grow(-1.0).intersects((boxes[names[k]] as Rect2).grow(-1.0)):
				bad.append("%s %s over %s %s" % [names[i], r, names[k], boxes[names[k]]])
	pt.check(bad.is_empty(), "%s: all inside, none over another (%s) %s" % [at, ", ".join(names), "; ".join(bad)])
	# the words: how large, and inside the phone they belong to
	var k := 1440.0 / 900.0                 # the page is 900 high on that screen
	var small: Array[String] = []
	var out: Array[String] = []
	var pp := hud.phone_panel
	for n in hud.find_children("*", "Label", true, false) + hud.find_children("*", "RichTextLabel", true, false):
		var c := n as Control
		if not c.is_visible_in_tree() or c.modulate.a < 0.01 or c.self_modulate.a < 0.01 or String(c.get("text")).strip_edges() == "":
			continue
		var px := c.get_theme_font_size("font_size" if c is Label else "normal_font_size")
		if px * k < LEAST:
			small.append("'%s' %.0f px" % [String(c.get("text")).left(24), px * k])
		for page: Control in [pp._phone, pp._zoom_panel, pp._review_panel, pp._gallery_panel, pp._vf_thumb_box]:
			if page.is_visible_in_tree() and page.is_ancestor_of(c) and not pp._thread.is_ancestor_of(c) and not page.get_global_rect().encloses(c.get_global_rect()):
				out.append("'%s'" % String(c.get("text")).left(24))
	if pp._page.is_visible_in_tree() and pp.least_px * k < LEAST:
		small.append("drawn page %.0f px" % (pp.least_px * k))
	pt.check(small.is_empty(), "%s: no words too small %s" % [at, small])
	pt.check(out.is_empty(), "%s: the phone's words are inside it %s" % [at, out])
	if pp._phone.visible:
		pt.log_line("%s: phone %s of %s" % [at, pp._phone.get_rect(), hud.size])
		if l == Boot.Layout.STACKED:
			pt.check(pp._phone.size.y > hud.size.y * 0.9, "%s: the phone uses the view's height" % at)
	await pt.shot("l12_view_%s_%s" % [where.replace(" ", "_"), state])
