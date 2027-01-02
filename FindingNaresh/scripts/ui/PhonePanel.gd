class_name PhonePanel
extends Control

## Per-player phone UI (handset: home screen, list of chats, chat, van page; Dead Battery screen, Photo Zoom
## 1x..3x, live Camera Viewfinder with reference thumbnail & battery bar,
## Side-by-Side Review, and Recent Photo Gallery).
## Sized from the player's own viewport so it fits solo (1600x900) and
## side-by-side split-screen (800x900) with zero overlap over HUD banners.
## In a low, wide view (one player above the other, 1600x449) it is held on its side at the right: as high as the
## view, the middle and left free for the road. Camera: the bright middle is exactly what the photo will show.
## No words under 13 (21 px on the 2560x1440 screen).

const Checklist := preload("res://scripts/ui/Checklist.gd")
const APP_NAME := "Baat"               ## our own chat app ("a talk")
const APPS := ["chat", "van", "camera", "photos"]
const APP_LABELS := [APP_NAME, "Van", "Camera", "Photos"]
const DOORS := ["driver", "passenger"]
const INK := Color(0.10, 0.10, 0.10)
const WALL := Color(0.86, 0.86, 0.86)
const RED := Color(0.86, 0.08, 0.08)   ## only for what's unread
const TYPING_S := 1.5
const SHOWN := 6                      ## newest texts that fit; older ones scroll off the top

var _built_sig := ""
var player: PlayerRig
var _badge: Label

# Mode 1: Handset (Messages + Dead Battery)
var _phone: PanelContainer
var _screen_panel: PanelContainer
var _screen_glass_light: StyleBoxFlat
var _screen_glass_dark: StyleBoxFlat
var _thread_pad: MarginContainer
var _thread: VBoxContainer
var _dead_box: CenterContainer
var _dead_lbl: Label
var _header_title: Label
var _batt_pill: PanelContainer
var _batt_fill: ColorRect
var _batt_lbl: Label
var _footer: Label
var _clock_lbl: Label
var _head: HBoxContainer
var _page: Control                    ## home screen and van page
var _bar_col: VBoxContainer
var _status: HBoxContainer
var least_px := 99                    ## the smallest words drawn on the home and van pages (tests)
var _flat := false                    ## laid out on its side (low view)
var _live := ""                       ## the chat on screen, and how many of its texts are out
var _live_n := 0
var _typing := 0.0
static var _clock_base := -1.0         ## minutes past midnight when the game was started

# Photo Zoom overlay
var _zoom_panel: PanelContainer
var _zoom_clip: Control
var _zoom_pic: TextureRect
var _zoom_readout: Label
var _zoom_footer: Label
var _disp_zoom := 1.0

# Mode 2: Live Camera Viewfinder
var _viewfinder: Control
var _vf_batt_box: PanelContainer
var _vf_batt_fill: ColorRect
var _vf_batt_lbl: Label
var _vf_thumb_box: PanelContainer
var _vf_thumb_pic: TextureRect
var _vf_footer_box: PanelContainer
var _vf_footer_lbl: Label

# Side-by-Side Review overlay
var _review_panel: PanelContainer
var _review_yours: TextureRect
var _review_naresh: TextureRect
var _review_batt: Label
var _review_footer: Label

# Mode 3: Recent Photo Gallery
var _gallery_panel: PanelContainer
var _gallery_count: Label
var _gallery_pic: TextureRect
var _gallery_footer: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_badge()
	_build_handset()
	_build_zoom_overlay()
	_build_viewfinder()
	_build_review_overlay()
	_build_gallery_overlay()
	_show_only(null)


## One page at a time, touched only when it changes: hiding and showing the
## phone every frame made it lay itself out again each time (List 4, 25).
func _show_only(page: Control) -> void:
	for c: Control in [_phone, _zoom_panel, _viewfinder, _review_panel, _gallery_panel]:
		if c.visible != (c == page):
			c.visible = c == page


func _make_box(bg: Color, border: Color, bw: int, radius: int, pad := 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	return sb


func _build_badge() -> void:
	# Top-left, over the checklist
	_badge = Label.new()
	_badge.position = Vector2(18, 34)
	_badge.add_theme_font_size_override("font_size", 15)
	_badge.add_theme_color_override("font_color", Color(0.83, 0.83, 0.83))
	_badge.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	_badge.add_theme_constant_override("outline_size", 4)
	add_child(_badge)


func _build_handset() -> void:
	_phone = PanelContainer.new()
	_phone.name = "PhoneHandset"
	_phone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var body := _make_box(Color(0.06, 0.06, 0.06), Color(0.32, 0.32, 0.32), 5, 30, 10)
	body.shadow_color = Color(0, 0, 0, 0.45)
	body.shadow_size = 14
	_phone.add_theme_stylebox_override("panel", body)
	add_child(_phone)

	_screen_panel = PanelContainer.new()
	_screen_glass_light = _make_box(WALL, WALL, 0, 20, 0)
	_screen_glass_dark = _make_box(INK, INK, 0, 20, 0)
	_screen_panel.add_theme_stylebox_override("panel", _screen_glass_light)
	_phone.add_child(_screen_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	_screen_panel.add_child(column)

	# the dark top: clock and battery, and under them the page's own header
	var bar := PanelContainer.new()
	var bar_style := _make_box(INK, INK, 0, 0, 0)
	bar_style.corner_radius_top_left = 20
	bar_style.corner_radius_top_right = 20
	bar_style.content_margin_top = 6
	bar_style.content_margin_bottom = 7
	bar_style.content_margin_left = 14
	bar_style.content_margin_right = 12
	bar.add_theme_stylebox_override("panel", bar_style)
	column.add_child(bar)
	var bar_col := VBoxContainer.new()
	_bar_col = bar_col
	bar_col.add_theme_constant_override("separation", 5)
	bar.add_child(bar_col)
	var status := HBoxContainer.new()
	status.add_theme_constant_override("separation", 14)
	_status = status
	status.custom_minimum_size.y = 20
	bar_col.add_child(status)
	_clock_lbl = _label("", 14, Color.WHITE)
	_clock_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.add_child(_clock_lbl)
	_batt_pill = PanelContainer.new()
	_batt_pill.add_theme_stylebox_override("panel", _make_box(INK, INK, 0, 4, 0))
	status.add_child(_batt_pill)
	var b_row := HBoxContainer.new()
	b_row.add_theme_constant_override("separation", 5)
	_batt_pill.add_child(b_row)
	var b_back := ColorRect.new()
	b_back.color = Color(0.36, 0.36, 0.36)
	b_back.custom_minimum_size = Vector2(26, 10)
	b_back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b_row.add_child(b_back)
	_batt_fill = ColorRect.new()
	_batt_fill.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	b_back.add_child(_batt_fill)
	_batt_lbl = _label("16%", 13, Color.WHITE)
	b_row.add_child(_batt_lbl)
	_head = HBoxContainer.new()
	_head.add_theme_constant_override("separation", 9)
	bar_col.add_child(_head)

	# the chat: newest at the bottom, older ones slide off the top
	_thread_pad = MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		_thread_pad.add_theme_constant_override("margin_" + side, 9)
	_thread_pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_thread_pad)
	var clip := Control.new()
	clip.clip_contents = true
	clip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_thread_pad.add_child(clip)
	_thread = VBoxContainer.new()
	_thread.add_theme_constant_override("separation", 6)
	_thread.alignment = BoxContainer.ALIGNMENT_END
	_thread.set_anchors_preset(Control.PRESET_FULL_RECT)
	_thread.grow_vertical = Control.GROW_DIRECTION_BEGIN
	clip.add_child(_thread)

	# home screen and van page are drawn, not laid out
	_page = Control.new()
	_page.name = "PhonePage"
	_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_page.clip_contents = true
	_page.draw.connect(_draw_page)
	column.add_child(_page)

	# Dead Battery screen (replaces everything when battery == 0%)
	_dead_box = CenterContainer.new()
	_dead_box.name = "DeadBatteryScreen"
	_dead_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dead_box.visible = false
	column.add_child(_dead_box)
	var dead_col := VBoxContainer.new()
	dead_col.add_theme_constant_override("separation", 14)
	dead_col.alignment = BoxContainer.ALIGNMENT_CENTER
	_dead_box.add_child(dead_col)
	var icon_row := HBoxContainer.new()
	icon_row.alignment = BoxContainer.ALIGNMENT_CENTER
	icon_row.add_theme_constant_override("separation", 0)
	dead_col.add_child(icon_row)
	var batt_shell := PanelContainer.new()
	batt_shell.custom_minimum_size = Vector2(78, 38)
	batt_shell.add_theme_stylebox_override("panel", _make_box(INK, Color(0.8, 0.8, 0.8), 3, 6, 4))
	icon_row.add_child(batt_shell)
	var sliver := ColorRect.new()
	sliver.color = Color(0.8, 0.8, 0.8)
	sliver.custom_minimum_size = Vector2(5, 0)
	sliver.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	batt_shell.add_child(sliver)
	var nub := ColorRect.new()
	nub.color = Color(0.8, 0.8, 0.8)
	nub.custom_minimum_size = Vector2(6, 16)
	nub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_row.add_child(nub)
	_dead_lbl = _label("BATTERY DEAD (0%)\nPlug into the van's dashboard charger.", 16, Color(0.9, 0.9, 0.9))
	_dead_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dead_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dead_lbl.custom_minimum_size = Vector2(240, 0)
	dead_col.add_child(_dead_lbl)

	# Footer: what the buttons do
	var foot_pad := MarginContainer.new()
	for side in ["left", "right"]:
		foot_pad.add_theme_constant_override("margin_" + side, 10)
	foot_pad.add_theme_constant_override("margin_top", 5)
	foot_pad.add_theme_constant_override("margin_bottom", 9)
	column.add_child(foot_pad)
	_footer = _label("", 14, Color(0.25, 0.25, 0.25))
	_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot_pad.add_child(_footer)


func _label(text: String, px: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	return l


# --- whose chat, what's new ------------------------------------------------------

## Every text gets a time and its place in the order the first moment a phone
## sees it (kept in the save with the text).
static func stamp(story: Story) -> void:
	var last := 0
	var latest := 0.0
	var todo: Array = []
	for who in 2:
		var msgs: Array = story.phone_threads[who]
		for i in msgs.size():
			var m: Dictionary = msgs[i]
			if m.has("n"):
				last = maxi(last, int(m["n"]))
				latest = maxf(latest, float(m["at"]))
			else:
				m["seen"] = i < int(story.phone_seen[who])
				todo.append(m)
	# the phones' clock: the first text is at 9:12, then it runs as you play
	var now := Time.get_ticks_msec() / 60000.0
	if _clock_base < 0.0 or now + _clock_base < latest or (last == 0 and not todo.is_empty()):
		_clock_base = maxf(latest, 552.0) - now
	for m in todo:
		last += 1
		m["n"] = last
		m["at"] = now + _clock_base


static func clock_text(at: float) -> String:
	return "%d:%02d" % [int(at / 60.0) % 24, int(at) % 60]


## `story_only`: without what the players wrote each other.
static func unseen(story: Story, who: int, contact := "", story_only := false) -> int:
	stamp(story)
	var n := 0
	for m in story.phone_threads[who]:
		if not m.get("seen", false) and (contact == "" or m["from"] == contact) and not (story_only and m.get("typed", false)):
			n += 1
	return n


## The other player, as the phone calls them.
static func partner(who: int) -> String:
	return "P%d" % (2 - who)


## Ready words for the write page, at most eight, those that fit the moment first.
const NEAR := 25.0                ## m: beside it
static func quick(p: PlayerRig, story: Story) -> Array:
	var them: PlayerRig = story.boot.players[1 - p.index]
	var van: Camper = story.boot.camper
	var at := p.global_position
	var far := at.distance_to(them.global_position) > 40.0
	var by_van := van != null and at.distance_to(van.global_position) < NEAR
	var they_by_van := van != null and them.global_position.distance_to(van.global_position) < NEAR
	var poi: Dictionary = story.boot.builder.poi if story.boot.builder != null else {}
	var home: Vector3 = poi.get("p2_home", Vector3.INF)
	var out: Array = []
	var asked := talk(story, p.index, partner(p.index)).filter(func(e: Array) -> bool: return not e[1])
	if not asked.is_empty() and String(asked[-1][0]["body"]).to_lower().contains("where are you"):
		out.append(_where(p, by_van, at.distance_to(home) < NEAR))
	if van != null and van.tyre_flat and story.flags.has("opening_puncture_done"):
		if by_van and not they_by_van:
			out.append("Flat tyre, bring the wheel")
		elif not by_van:
			out.append("I'm bringing the wheel")
	if van != null and by_van and van.fuel < Story.LOW:
		out.append("Nearly out of petrol")
	if far:
		out.append("Where are you?")
		if them.global_position.distance_to(home) < 15.0:
			out.append("Look out of the window")
		out.append_array(["I'm on my way", "Come here", "Wait for me"])
	else:
		if van != null and van.driver == them:
			out.append_array(["Slow down!", "Stop here"])
		out.append_array(["Look behind you", "Was that you?", "Race you to the van"])
	return out.slice(0, 5) + ["Yes", "No", "Ha ha"]


static func _where(p: PlayerRig, by_van: bool, at_home: bool) -> String:
	if p.seat != null:
		return "In the van"
	if by_van:
		return "By the van"
	if at_home:
		return "At your house" if p.index == 0 else "At home"
	return "No idea. Snow everywhere"


## Everyone who has written, the first one first; the other player always.
static func contacts(story: Story, who: int) -> Array:
	var out: Array = []
	for m in story.phone_threads[who]:
		if not m["from"] in out:
			out.append(m["from"])
	if not partner(who) in out:
		out.append(partner(who))
	return out


## The chat to open on: a new photo, else the first new text, else the photo
## you're looking for the place of, else the last one written.
static func first_contact(story: Story, who: int, photo_job: bool) -> String:
	stamp(story)
	var best := ""
	var best_rank := 0
	for m in story.phone_threads[who]:
		var fresh: bool = not m.get("seen", false)
		var pic: bool = m.get("photo", false)
		var rank := 4 if fresh and pic else (3 if fresh else (2 if pic and photo_job else 1))
		if rank > best_rank or (rank == best_rank and rank == 1):
			best = m["from"]
			best_rank = rank
	return best if best != "" else partner(who)


## The list of chats, the one with the newest text on top: [name, last text, mine, unread].
static func chat_rows(story: Story, who: int) -> Array:
	stamp(story)
	var out: Array = []
	for c: String in contacts(story, who):
		var said := talk(story, who, c)
		var e: Array = said[-1] if not said.is_empty() else [{"n": 0, "body": ""}, false]      # not a word yet
		out.append([c, e[0], e[1], unseen(story, who, c)])
	out.sort_custom(func(a, b) -> bool: return int(a[1]["n"]) > int(b[1]["n"]))
	for r: Array in out:
		if r[3] > 0:      # something unread: the line shows their text, not my answer after it
			r[1] = talk(story, who, r[0]).filter(func(e: Array) -> bool: return not e[1])[-1][0]
			r[2] = false
	return out


## Where the mark stands when the list opens: his photo (new, or its place still looked for), else the top one with
## something new, else the top one.
static func list_start(story: Story, who: int, photo_job: bool) -> String:
	var rows := chat_rows(story, who)
	for m in story.phone_threads[who]:
		if m.get("photo", false) and (photo_job or not m.get("seen", false)):
			return m["from"]
	for r: Array in rows:
		if r[3] > 0:
			return r[0]
	return "" if rows.is_empty() else rows[0][0]


static func list_step(story: Story, who: int, now: String, step: int) -> String:
	var names := chat_rows(story, who).map(func(r: Array) -> String: return r[0])
	return now if names.is_empty() else names[posmod(names.find(now) + step, names.size())]


static func next_contact(story: Story, who: int, now: String, step := 1) -> String:
	var all := contacts(story, who)
	return now if all.is_empty() else all[posmod(all.find(now) + step, all.size())]


## Both sides of one chat in order: [message, mine]. What I wrote sits in my
## partner's thread, so both phones show the same talk.
static func talk(story: Story, who: int, contact: String) -> Array:
	var out: Array = []
	var me := "P%d" % (who + 1)
	for m in story.phone_threads[who]:
		if m["from"] == contact:
			out.append([m, false])
	if contact == "P%d" % (2 - who):
		for m in story.phone_threads[1 - who]:
			if m["from"] == me:
				out.append([m, true])
	out.sort_custom(func(a, b) -> bool: return int(a[0]["n"]) < int(b[0]["n"]))
	return out


# --- the chat --------------------------------------------------------------------

## One text: theirs white on the left, mine dark on the right, the time (and my
## two ticks, white once read) in the corner; a photo above the words.
func _bubble(m: Dictionary, mine: bool, text: String, width: float, photo: Texture2D = null) -> Control:
	var bubble := PanelContainer.new()
	var st := _make_box(Color(0.24, 0.24, 0.24) if mine else Color.WHITE, INK, 0, 12, 7)
	st.content_margin_left = 10
	st.content_margin_right = 10
	if mine:
		st.corner_radius_top_right = 2
	else:
		st.corner_radius_top_left = 2
	bubble.add_theme_stylebox_override("panel", st)
	bubble.size_flags_horizontal = Control.SIZE_SHRINK_END if mine else Control.SIZE_SHRINK_BEGIN
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 2)
	bubble.add_child(inner)
	if photo != null:
		var pic := TextureRect.new()
		pic.name = "Photo"
		pic.texture = photo
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(width, width * 0.72)
		inner.add_child(pic)
	var px := _px(15, 18)
	var body := _label(text, px, Color.WHITE if mine else INK)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var need := body.get_theme_default_font().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 4.0
	body.custom_minimum_size.x = clampf(need, 62.0, width) if photo == null else width
	inner.add_child(body)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_theme_constant_override("separation", 4)
	inner.add_child(foot)
	foot.add_child(_label(clock_text(float(m["at"])) if m.has("at") else "", _px(13, 14), Color(0.75, 0.75, 0.75) if mine else Color(0.45, 0.45, 0.45)))
	if mine:
		var col := Color.WHITE if m.get("seen", false) else Color(0.55, 0.55, 0.55)
		var ticks := Control.new()
		ticks.custom_minimum_size = Vector2(17, 12)
		ticks.draw.connect(func() -> void:
			for x in [0.0, 5.0]:
				ticks.draw_polyline(PackedVector2Array([Vector2(x + 1, 8), Vector2(x + 4, 11), Vector2(x + 10, 4)]), col, 1.6, true))
		foot.add_child(ticks)
	return bubble


func _chip(text: String) -> Control:
	var chip := PanelContainer.new()
	var st := _make_box(Color(0.97, 0.97, 0.97), INK, 0, 8, 3)
	st.content_margin_left = 10
	st.content_margin_right = 10
	chip.add_theme_stylebox_override("panel", st)
	chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	chip.add_child(_label(text, 13, Color(0.4, 0.4, 0.4)))
	return chip


## The round picture: head and shoulders; a red dot if they've written.
func _face(d: float, fresh: bool) -> Control:
	var f := Control.new()
	f.custom_minimum_size = Vector2(d, d)
	f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	f.draw.connect(func() -> void:
		_draw_face(f, Vector2(d, d) * 0.5, d)
		if fresh:
			f.draw_circle(Vector2(d * 0.88, d * 0.14), 5.0, RED, true, -1.0, true))
	return f


static func _draw_face(on: Control, c: Vector2, d: float) -> void:
	on.draw_circle(c, d * 0.5, Color(0.72, 0.72, 0.72), true, -1.0, true)
	on.draw_circle(c + Vector2(0, -d * 0.10), d * 0.17, Color.WHITE, true, -1.0, true)
	var pts := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		pts.append(c + Vector2(cos(a) * d * 0.29, d * 0.36 + sin(a) * d * 0.25))
	on.draw_colored_polygon(pts, Color.WHITE)


func _clear(box: Node) -> void:
	# out at once: freed only at the end of the frame, old and new stood there
	# together for a moment and the chat jumped (List 4, 25)
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


func _back_arrow() -> Control:
	var a := Control.new()
	a.custom_minimum_size = Vector2(10, 18)
	a.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	a.draw.connect(func() -> void:
		a.draw_polyline(PackedVector2Array([Vector2(9, 2), Vector2(2, 9), Vector2(9, 16)]), Color.WHITE, 2.0, true))
	return a


func _update_chat(story: Story, w: float, delta: float) -> void:
	var who := player.index
	if player.phone_contact == "":
		player.phone_contact = first_contact(story, who, player.is_photo_puzzle_active())
	var contact := player.phone_contact
	var said := talk(story, who, contact)
	# a text that comes in while you read is typed first
	if _live != contact:
		_live = contact
		_live_n = said.size()
		_typing = 0.0
	elif said.size() < _live_n:            # an older game was loaded
		_live_n = said.size()
	elif said.size() > _live_n:
		_typing += delta
		if said[_live_n][1] or said[_live_n][0].get("typed", false) or _typing >= TYPING_S:
			_live_n += 1
			player.phone_scroll = 0      # the new one comes into view
			_typing = 0.0
	var typing := _typing > 0.0
	# the other player is writing to you this moment
	var them: PlayerRig = story.boot.players[1 - who] if story.boot != null and story.boot.players.size() == 2 else null
	var writes := them != null and contact == partner(who) and them.phone_open and them.phone_mode == "write"
	var last := maxi(mini(1, _live_n), _live_n - player.phone_scroll)      # the lowest text on show
	var first := maxi(0, last - SHOWN)
	player.phone_older = last > 1 and (first > 0 or _thread.size.y > (_thread.get_parent() as Control).size.y + 1.0)
	var sig := "%s|%.0f|%d|%d|%s|%s|%s|%s" % [contact, w, last, _live_n, typing, writes, story.photo_texture != null, story.checklist_sig()]
	story.mark_phone_read(who, said.slice(0, _live_n).filter(func(e: Array) -> bool: return not e[1]).map(func(e: Array) -> Dictionary: return e[0]))
	for e in said.slice(0, _live_n):
		sig += "1" if e[0].get("seen", false) else "0"
	for c in contacts(story, who):
		sig += "%s%d" % [c, unseen(story, who, c)]
	if sig == _built_sig:
		return
	_built_sig = sig

	_clear(_head)
	_head.add_child(_back_arrow())
	_head.add_child(_face(36.0, false))
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -3)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head.add_child(names)
	var nm := _label(contact if contact != "" else APP_NAME, _px(17, 18), Color.WHITE)
	nm.clip_text = true
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	names.add_child(nm)
	var last_at := float(said[_live_n - 1][0]["at"]) if _live_n > 0 else 0.0
	names.add_child(_label("typing..." if typing or writes else ("last seen %s" % clock_text(last_at) if _live_n > 0 else ""), 13, Color(0.75, 0.75, 0.75)))
	for c in contacts(story, who):
		if c != contact and unseen(story, who, c) > 0:      # somebody else has written
			_head.add_child(_face(24.0, true))

	_clear(_thread)
	_thread.add_child(_chip("Today"))
	var most := w - 96.0 if not _flat else w * 0.74
	for e in said.slice(first, last):
		_thread.add_child(_bubble(e[0], e[1], story.message_body(e[0]), minf(most, 280.0) if _flat and e[0].get("photo", false) else most, story.photo_texture if e[0].get("photo", false) else null))
	if typing and last == _live_n:
		_thread.add_child(_bubble({}, false, ". . .", most))


# --- the home screen and the van page ----------------------------------------------

func _text(at: Vector2, text: String, px: int, color: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	least_px = mini(least_px, px)
	_page.draw_string(get_theme_default_font(), at, text, align, width, px, color)


func _round(r: Rect2, color: Color, radius: int, border := 0, border_color := Color.BLACK) -> void:
	_page.draw_style_box(_make_box(color, border_color, border, radius, 0), r)


func _draw_page() -> void:
	var story := get_tree().get_first_node_in_group("story") as Story
	if story == null:
		return
	var s := _page.size
	if player.phone_mode == "van":
		_draw_van(s)
		return
	if player.phone_mode == "chats":
		_draw_chats(s, story)
		return
	if player.phone_mode == "write":
		_draw_write(s)
		return
	# one list, as Down walks it; the clock over it, or left of it when the phone lies on its side
	var top := 10.0
	var x := 12.0
	if _flat:
		x = s.x * 0.38
		_text(Vector2(0, s.y * 0.5 + 20.0), _clock_lbl.text, 58, INK, x, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var base := maxf(46.0, s.y * 0.13)
		top = base + 18.0
		_text(Vector2(0, base), _clock_lbl.text, 44, INK, s.x, HORIZONTAL_ALIGNMENT_CENTER)
	var n := unseen(story, player.index)
	var each := (s.y - top) / APPS.size()
	var px := _px(20, 24)
	for i in APPS.size():
		var r := Rect2(x, top + each * i, s.x - x - 12.0, each - 8.0)
		var usable: bool = i < 2 or (player.can_use_camera() if APPS[i] == "camera" else not player.photo_gallery.is_empty())
		_round(r, Color.WHITE if usable else Color(0.80, 0.80, 0.80), 12, 4 if i == player.phone_pick else 0, INK)
		var side := minf(r.size.y - 14.0, 64.0)
		var c := Vector2(r.position.x + 12.0 + side * 0.5, r.get_center().y)
		_round(Rect2(c - Vector2.ONE * side * 0.5, Vector2.ONE * side), Color(0.16, 0.16, 0.16) if usable else Color(0.58, 0.58, 0.58), int(side * 0.23))
		_icon(APPS[i], c, side / 78.0, Color.WHITE)
		_text(Vector2(c.x + side * 0.5 + 16.0, c.y + px * 0.36), APP_LABELS[i], px, INK if usable else Color(0.42, 0.42, 0.42))
		if APPS[i] == "chat" and n > 0:
			var b := Vector2(r.end.x - 28.0, c.y)
			_page.draw_circle(b, 14, RED, true, -1.0, true)
			_text(b + Vector2(-14, 6), str(n), 16, Color.WHITE, 28, HORIZONTAL_ALIGNMENT_CENTER)


## Under the chat: the ready words (two columns when the phone lies on its side) and, on a keyboard, your own line.
const LINE_H := 38.0
func _write_rows() -> int:
	return ceili(player.phone_quick.size() / (2.0 if _flat else 1.0))


func _write_high() -> float:
	return _write_rows() * (34.0 if _flat else 28.0) + (LINE_H + 6.0 if player.dev != null and player.dev.can_type() else 0.0) + 4.0


func _draw_write(s: Vector2) -> void:
	var own := player.dev != null and player.dev.can_type()
	var rows := maxi(1, _write_rows())
	var high := (s.y - 4.0 - (LINE_H + 6.0 if own else 0.0)) / rows
	var wide := (s.x - 16.0) / (2.0 if _flat else 1.0)
	var px := _px(15, 18)
	for i in player.phone_quick.size():
		@warning_ignore("integer_division")
		var r := Rect2(8.0 + wide * (i / rows), high * (i % rows), wide - 4.0, high - 4.0)
		_round(r, Color.WHITE, 9, 3 if i == player.phone_pick else 0, INK)
		_short(Vector2(r.position.x + 12.0, r.get_center().y + px * 0.36), player.phone_quick[i], px, INK, r.size.x - 20.0)
	if not own:
		return
	var line := Rect2(8, s.y - LINE_H - 2.0, s.x - 20.0, LINE_H)
	_round(line, Color.WHITE, 12, 3 if player.phone_pick < 0 else 0, INK)
	# a long text: its end stays in sight
	var font := get_theme_default_font()
	var text := player.phone_draft
	while font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > line.size.x - 30.0:
		text = text.substr(1)
	var y := line.get_center().y + px * 0.36
	_text(Vector2(line.position.x + 12.0, y), text, px, INK)
	if player.phone_pick < 0 and Time.get_ticks_msec() % 1000 < 600:
		var x := line.position.x + 14.0 + font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		_page.draw_line(Vector2(x, line.position.y + 9.0), Vector2(x, line.end.y - 9.0), INK, 2.0)


## The list of chats: face, name, the start of the last text, its time, and how many are unread.
func _draw_chats(s: Vector2, story: Story) -> void:
	var rows := chat_rows(story, player.index)
	var high := 82.0 if _flat else 74.0
	var fit := maxi(1, int((s.y - 8.0) / high))
	var at := 0
	for i in rows.size():
		if rows[i][0] == player.phone_contact:
			at = i
	var first := clampi(at - fit + 1, 0, maxi(0, rows.size() - fit))
	var big := _px(17, 21)
	var small := _px(14, 17)
	for i in range(first, mini(rows.size(), first + fit)):
		var row: Array = rows[i]
		var r := Rect2(8, 8.0 + high * (i - first), s.x - 16.0, high - 8.0)
		var fresh: bool = row[3] > 0
		_round(r, Color.WHITE, 12, 4 if row[0] == player.phone_contact else 0, INK)
		var d := r.size.y - 18.0
		var mid := r.get_center().y
		_draw_face(_page, Vector2(r.position.x + 12.0 + d * 0.5, mid), d)
		var x := r.position.x + d + 24.0
		var right := r.end.x - 14.0
		if row[1].has("at"):
			_text(Vector2(right - 60.0, mid - 8.0), clock_text(float(row[1]["at"])), small, INK if fresh else Color(0.45, 0.45, 0.45), 60.0, HORIZONTAL_ALIGNMENT_RIGHT)
		_short(Vector2(x, mid - 8.0), row[0], big, INK, right - 58.0 - x)
		var last := ("You: " if row[2] else "") + ("Photo. " if row[1].get("photo", false) else "") + String(row[1]["body"]).replace("\n", " ")
		_short(Vector2(x, mid + 17.0), last, small, INK if fresh else Color(0.42, 0.42, 0.42), right - (34.0 if fresh else 4.0) - x)
		if fresh:
			var b := Vector2(right - 12.0, mid + 12.0)
			_page.draw_circle(b, 12.0, RED, true, -1.0, true)
			_text(b + Vector2(-12, 5), str(row[3]), 14, Color.WHITE, 24, HORIZONTAL_ALIGNMENT_CENTER)


## One line, cut with "..." where the room ends; `at` is its base line.
func _short(at: Vector2, text: String, px: int, color: Color, width: float) -> void:
	least_px = mini(least_px, px)
	var line := TextLine.new()
	line.add_string(text, get_theme_default_font(), px)
	line.width = width
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.draw(_page.get_canvas_item(), at - Vector2(0, line.get_line_ascent()), color)


func _icon(id: String, c: Vector2, k: float, col: Color) -> void:
	var dark := Color(0.16, 0.16, 0.16)
	match id:
		"chat":
			# a plain speech bubble with three dots
			_round(Rect2(c + Vector2(-23, -20) * k, Vector2(46, 32) * k), col, int(12 * k))
			_page.draw_colored_polygon(PackedVector2Array([c + Vector2(-14, 9) * k, c + Vector2(-1, 9) * k, c + Vector2(-16, 22) * k]), col)
			for x in [-10.0, 0.0, 10.0]:
				_page.draw_circle(c + Vector2(x, -4) * k, 2.8 * k, dark, true, -1.0, true)
		"van":
			_round(Rect2(c + Vector2(-26, -17) * k, Vector2(52, 28) * k), col, int(6 * k))
			for x in [-20.0, -4.0, 9.0]:
				_page.draw_rect(Rect2(c + Vector2(x, -11) * k, Vector2(11, 9) * k), dark)
			for x in [-14.0, 14.0]:
				_page.draw_circle(c + Vector2(x, 12) * k, 7.5 * k, dark, true, -1.0, true)
				_page.draw_circle(c + Vector2(x, 12) * k, 5.0 * k, col, true, -1.0, true)
		"camera":
			_round(Rect2(c + Vector2(-9, -20) * k, Vector2(18, 10) * k), col, int(3 * k))
			_round(Rect2(c + Vector2(-24, -14) * k, Vector2(48, 32) * k), col, int(6 * k))
			_page.draw_circle(c + Vector2(0, 2) * k, 10.0 * k, dark, true, -1.0, true)
			_page.draw_circle(c + Vector2(0, 2) * k, 6.0 * k, col, true, -1.0, true)
		"photos":
			_round(Rect2(c + Vector2(-23, -19) * k, Vector2(46, 38) * k), col, int(5 * k))
			_page.draw_circle(c + Vector2(11, -8) * k, 4.0 * k, dark, true, -1.0, true)
			_page.draw_colored_polygon(PackedVector2Array([c + Vector2(-19, 14) * k, c + Vector2(-6, -7) * k, c + Vector2(5, 14) * k]), dark)
			_page.draw_colored_polygon(PackedVector2Array([c + Vector2(6, 14) * k, c + Vector2(11, 2) * k, c + Vector2(19, 14) * k]), dark)


func _padlock(c: Vector2, shut: bool, col: Color) -> void:
	_page.draw_arc(c + Vector2(0 if shut else 7, -5), 6.0, PI, TAU, 16, col, 2.5, true)
	_page.draw_line(c + Vector2(-6 if shut else 1, -5), c + Vector2(-6 if shut else 1, 1), col, 2.5)
	if shut:
		_page.draw_line(c + Vector2(6, -5), c + Vector2(6, 1), col, 2.5)
	_round(Rect2(c + Vector2(-9, 0), Vector2(18, 14)), col, 3)


func _draw_van(s: Vector2) -> void:
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van == null:
		return
	# the van from above, its nose up, a padlock at each cab door
	var h := s.y * 0.50
	var w := h * 0.52
	var c := Vector2(s.x * 0.5, s.y * 0.30)
	if _flat:                      # the van on the left, the doors beside it
		h = minf(s.y * 0.84, (s.x * 0.44 - 80.0) / 0.52)      # with room for the padlocks
		w = h * 0.52
		c = Vector2(s.x * 0.22, s.y * 0.5)
	var px := _px(15, 19)
	_round(Rect2(c - Vector2(w, h) * 0.5, Vector2(w, h)), Color.WHITE, 14, 3, INK)
	_round(Rect2(c + Vector2(-w * 0.38, -h * 0.40), Vector2(w * 0.76, h * 0.13)), Color(0.45, 0.45, 0.45), 5)
	_round(Rect2(c + Vector2(-w * 0.36, -h * 0.02), Vector2(w * 0.72, h * 0.44)), Color(0.86, 0.86, 0.86), 6)
	for i in DOORS.size():
		var side := -1.0 if i == 0 else 1.0
		var locked: bool = van.door_locks.locked[DOORS[i]]
		_page.draw_line(c + Vector2(side * w * 0.5, -h * 0.24), c + Vector2(side * w * 0.5, -h * 0.05), INK, 7.0)
		_padlock(c + Vector2(side * (w * 0.5 + 28), -h * 0.17), locked, INK if locked else Color(0.55, 0.55, 0.55))
		var r := Rect2(12, s.y * (0.61 if i == 0 else 0.80), s.x - 24, s.y * 0.165)
		if _flat:
			var x := s.x * 0.44
			r = Rect2(x, s.y * (0.16 if i == 0 else 0.54), s.x - x - 14.0, s.y * 0.30)
		_round(r, Color.WHITE, 10, 3 if i == player.phone_pick else 0, INK)
		var y := r.get_center().y + 5
		_text(Vector2(r.position.x + 13, y), "Driver's door" if i == 0 else "Passenger door", px, INK)
		_text(Vector2(r.end.x - 150, y), "Locked" if locked else "Shut", px, INK if locked else Color(0.45, 0.45, 0.45), 100, HORIZONTAL_ALIGNMENT_RIGHT)
		_padlock(Vector2(r.end.x - 26, r.get_center().y - 2), locked, INK if locked else Color(0.55, 0.55, 0.55))


func _build_zoom_overlay() -> void:
	_zoom_panel = PanelContainer.new()
	_zoom_panel.name = "PhotoZoomPanel"
	_zoom_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zoom_panel.add_theme_stylebox_override("panel", _make_box(Color(0.06, 0.06, 0.06, 0.95), Color(0.73, 0.73, 0.73, 0.85), 2, 14, 12))
	add_child(_zoom_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_zoom_panel.add_child(col)

	var head := HBoxContainer.new()
	col.add_child(head)
	var ttl := Label.new()
	ttl.text = "NARESH'S PHOTO"
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ttl.add_theme_font_size_override("font_size", 16)
	ttl.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
	head.add_child(ttl)

	_zoom_readout = Label.new()
	_zoom_readout.text = "1.0x"
	_zoom_readout.add_theme_font_size_override("font_size", 16)
	_zoom_readout.add_theme_color_override("font_color", Color(0.87, 0.87, 0.87))
	head.add_child(_zoom_readout)

	_zoom_clip = Control.new()
	_zoom_clip.name = "ZoomClip"
	_zoom_clip.clip_contents = true
	_zoom_clip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_zoom_clip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(_zoom_clip)

	_zoom_pic = TextureRect.new()
	_zoom_pic.name = "ZoomPhoto"
	_zoom_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_zoom_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_zoom_clip.add_child(_zoom_pic)

	_zoom_footer = Label.new()
	_zoom_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zoom_footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_zoom_footer.add_theme_font_size_override("font_size", 14)
	_zoom_footer.add_theme_color_override("font_color", Color(0.88, 0.88, 0.88))
	col.add_child(_zoom_footer)


func _build_viewfinder() -> void:
	_viewfinder = Control.new()
	_viewfinder.name = "CameraViewfinder"
	_viewfinder.set_anchors_preset(Control.PRESET_FULL_RECT)
	_viewfinder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewfinder.draw.connect(_draw_viewfinder)
	add_child(_viewfinder)

	# Top-right battery bar + % + N shots
	_vf_batt_box = PanelContainer.new()
	_vf_batt_box.name = "ViewfinderBattery"
	_vf_batt_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vf_batt_box.add_theme_stylebox_override("panel", _make_box(Color(0.07, 0.07, 0.07, 0.82), Color(1, 1, 1, 0.35), 1, 8, 8))
	_viewfinder.add_child(_vf_batt_box)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	_vf_batt_box.add_child(hb)
	var b_bg := ColorRect.new()
	b_bg.color = Color(0.24, 0.24, 0.24)
	b_bg.custom_minimum_size = Vector2(56, 12)
	b_bg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(b_bg)
	_vf_batt_fill = ColorRect.new()
	_vf_batt_fill.color = Color(0.57, 0.57, 0.57)
	_vf_batt_fill.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	b_bg.add_child(_vf_batt_fill)
	_vf_batt_lbl = Label.new()
	_vf_batt_lbl.add_theme_font_size_override("font_size", 14)
	_vf_batt_lbl.add_theme_color_override("font_color", Color(0.98, 0.98, 0.98))
	hb.add_child(_vf_batt_lbl)

	# Bottom-left crisp reference thumbnail of Naresh's photo
	_vf_thumb_box = PanelContainer.new()
	_vf_thumb_box.name = "RefThumbnail"
	_vf_thumb_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vf_thumb_box.add_theme_stylebox_override("panel", _make_box(Color(0.06, 0.06, 0.06, 0.88), Color(1, 1, 1, 0.82), 2, 6, 5))
	_viewfinder.add_child(_vf_thumb_box)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 3)
	_vf_thumb_box.add_child(tv)
	var tlbl := Label.new()
	tlbl.text = "NARESH'S PHOTO"
	tlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tlbl.add_theme_font_size_override("font_size", 13)
	tlbl.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
	tv.add_child(tlbl)
	_vf_thumb_pic = TextureRect.new()
	_vf_thumb_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vf_thumb_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_vf_thumb_pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_vf_thumb_pic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(_vf_thumb_pic)

	# Bottom-center footer pill
	_vf_footer_box = PanelContainer.new()
	_vf_footer_box.name = "ViewfinderFooter"
	_vf_footer_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vf_footer_box.add_theme_stylebox_override("panel", _make_box(Color(0.07, 0.07, 0.07, 0.82), Color(1, 1, 1, 0.30), 1, 8, 7))
	_viewfinder.add_child(_vf_footer_box)
	_vf_footer_lbl = Label.new()
	_vf_footer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vf_footer_lbl.add_theme_font_size_override("font_size", 14)
	_vf_footer_lbl.add_theme_color_override("font_color", Color(0.97, 0.97, 0.97))
	_vf_footer_box.add_child(_vf_footer_lbl)


func _vf_top_y() -> float:
	var top_y := 124.0
	var hud := get_parent() as PlayerHUD
	if hud != null and hud._note != null and hud._note.visible:
		top_y = maxf(top_y, hud._note.position.y + hud._note.size.y + 12.0)
	return minf(top_y, size.y - 320.0)


## The camera in a low view: the part of it that the photo takes (PhotoCamera: the whole height, 4 to 3).
func picture_frame() -> Rect2:
	if not _viewfinder.visible or not _low():
		return Rect2()
	var w := size.y * 4.0 / 3.0
	return Rect2((size.x - w) * 0.5, 0, w, size.y)


## Where the phone begins, for all that stands left of it; INF when nothing is in the way.
func left_edge() -> float:
	var up: Array = [_phone] if not _low() else [_phone, _zoom_panel, _review_panel, _gallery_panel]
	for c: Control in up:
		if c.visible:
			return c.position.x
	return INF


func _draw_viewfinder() -> void:
	if _low():
		var f := picture_frame()
		for side: Rect2 in [Rect2(0, 0, f.position.x, size.y), Rect2(f.end.x, 0, size.x - f.end.x, size.y)]:
			_viewfinder.draw_rect(side, Color(0, 0, 0, 0.45))
		_draw_marks(f.grow(-10.0))
		return
	var inset_x := 28.0
	var top_y := _vf_top_y()
	var bot_y := size.y - 112.0
	if bot_y <= top_y + 120.0:
		return
	_draw_marks(Rect2(inset_x, top_y, size.x - inset_x * 2.0, bot_y - top_y))


func _draw_marks(r: Rect2) -> void:
	var arm := 34.0
	var shadow := Color(0, 0, 0, 0.55)
	var white := Color(1, 1, 1, 0.92)
	var corners := [
		[Vector2(r.position.x, r.position.y), Vector2(1, 0), Vector2(0, 1)],
		[Vector2(r.end.x, r.position.y), Vector2(-1, 0), Vector2(0, 1)],
		[Vector2(r.position.x, r.end.y), Vector2(1, 0), Vector2(0, -1)],
		[Vector2(r.end.x, r.end.y), Vector2(-1, 0), Vector2(0, -1)],
	]
	for c in corners:
		var p: Vector2 = c[0]
		var dx: Vector2 = c[1]
		var dy: Vector2 = c[2]
		_viewfinder.draw_line(p, p + dx * arm, shadow, 5.0)
		_viewfinder.draw_line(p, p + dy * arm, shadow, 5.0)
		_viewfinder.draw_line(p, p + dx * arm, white, 2.5)
		_viewfinder.draw_line(p, p + dy * arm, white, 2.5)

	# Subtle center crosshair reticle
	var mid := size * 0.5
	var gap := 8.0
	var tick := 14.0
	for dir in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		_viewfinder.draw_line(mid + dir * gap, mid + dir * (gap + tick), shadow, 3.5)
		_viewfinder.draw_line(mid + dir * gap, mid + dir * (gap + tick), Color(1, 1, 1, 0.78), 1.6)


func _build_review_overlay() -> void:
	_review_panel = PanelContainer.new()
	_review_panel.name = "SideBySideReview"
	_review_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_review_panel.add_theme_stylebox_override("panel", _make_box(Color(0.06, 0.06, 0.06, 0.96), Color(0.81, 0.81, 0.81, 0.85), 2, 14, 14))
	add_child(_review_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_review_panel.add_child(col)

	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 14)
	pair.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(pair)

	# Left column: YOUR PHOTO
	var left_v := VBoxContainer.new()
	left_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_v.add_theme_constant_override("separation", 6)
	pair.add_child(left_v)
	var l_hdr := Label.new()
	l_hdr.text = "YOUR PHOTO"
	l_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l_hdr.add_theme_font_size_override("font_size", 16)
	l_hdr.add_theme_color_override("font_color", Color(0.87, 0.87, 0.87))
	left_v.add_child(l_hdr)
	var l_frame := PanelContainer.new()
	l_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l_frame.add_theme_stylebox_override("panel", _make_box(Color(0.02, 0.02, 0.03), Color(0.70, 0.70, 0.70, 0.8), 2, 6, 3))
	left_v.add_child(l_frame)
	_review_yours = TextureRect.new()
	_review_yours.name = "ReviewYourPhoto"
	_review_yours.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_review_yours.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_review_yours.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_review_yours.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_frame.add_child(_review_yours)

	# Right column: NARESH'S PHOTO
	var right_v := VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_v.add_theme_constant_override("separation", 6)
	pair.add_child(right_v)
	var r_hdr := Label.new()
	r_hdr.text = "NARESH'S PHOTO"
	r_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r_hdr.add_theme_font_size_override("font_size", 16)
	r_hdr.add_theme_color_override("font_color", Color(0.81, 0.81, 0.81))
	right_v.add_child(r_hdr)
	var r_frame := PanelContainer.new()
	r_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_frame.add_theme_stylebox_override("panel", _make_box(Color(0.02, 0.02, 0.03), Color(0.73, 0.73, 0.73, 0.8), 2, 6, 3))
	right_v.add_child(r_frame)
	_review_naresh = TextureRect.new()
	_review_naresh.name = "ReviewNareshPhoto"
	_review_naresh.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_review_naresh.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_review_naresh.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_review_naresh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_frame.add_child(_review_naresh)

	var bot := HBoxContainer.new()
	bot.add_theme_constant_override("separation", 12)
	col.add_child(bot)
	_review_batt = Label.new()
	_review_batt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_review_batt.add_theme_font_size_override("font_size", 14)
	_review_batt.add_theme_color_override("font_color", Color(0.77, 0.77, 0.77))
	bot.add_child(_review_batt)
	_review_footer = Label.new()
	_review_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_review_footer.add_theme_font_size_override("font_size", 14)
	_review_footer.add_theme_color_override("font_color", Color(0.88, 0.88, 0.88))
	bot.add_child(_review_footer)


func _build_gallery_overlay() -> void:
	_gallery_panel = PanelContainer.new()
	_gallery_panel.name = "PhotoGalleryPanel"
	_gallery_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gallery_panel.add_theme_stylebox_override("panel", _make_box(Color(0.06, 0.06, 0.06, 0.95), Color(0.75, 0.75, 0.75, 0.85), 2, 14, 12))
	add_child(_gallery_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_gallery_panel.add_child(col)

	var head := HBoxContainer.new()
	col.add_child(head)
	var ttl := Label.new()
	ttl.text = "GALLERY"
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ttl.add_theme_font_size_override("font_size", 16)
	ttl.add_theme_color_override("font_color", Color(0.88, 0.88, 0.88))
	head.add_child(ttl)
	_gallery_count = Label.new()
	_gallery_count.text = "Photo 1 / 1"
	_gallery_count.add_theme_font_size_override("font_size", 15)
	_gallery_count.add_theme_color_override("font_color", Color(0.96, 0.96, 0.96))
	head.add_child(_gallery_count)

	_gallery_pic = TextureRect.new()
	_gallery_pic.name = "GalleryPhoto"
	_gallery_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_gallery_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_gallery_pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_gallery_pic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(_gallery_pic)

	_gallery_footer = Label.new()
	_gallery_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gallery_footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_gallery_footer.add_theme_font_size_override("font_size", 14)
	_gallery_footer.add_theme_color_override("font_color", Color(0.88, 0.88, 0.88))
	col.add_child(_gallery_footer)


func _battery_color(b: float) -> Color:
	return Color.WHITE if b > 0.25 else Color(0.72, 0.72, 0.72)


func _safe_top_y() -> float:
	var top_y := 208.0
	var hud := get_parent() as PlayerHUD
	if hud != null and hud._note != null and hud._note.visible:
		top_y = maxf(top_y, hud._note.position.y + hud._note.size.y + 10.0)
	return minf(top_y, size.y - 390.0)


func _low() -> bool:
	return PlayerHUD.is_low(size)


func _px(upright: int, flat: int) -> int:
	return flat if _flat else upright


## The room a page may fill: under the notes, over the hints; in a low view all of its height, at the right edge.
func _room(least: float) -> Rect2:
	if _low():
		return Rect2(16, 10, size.x - 32, size.y - 20)
	var top_y := _safe_top_y()
	return Rect2(18, top_y, size.x - 36, maxf(least, size.y - top_y - 116.0))


func _put(panel: Control, at: Rect2, want: Vector2) -> void:
	panel.size = want
	panel.position = Vector2(at.end.x - want.x if _low() else at.get_center().x - want.x * 0.5, at.get_center().y - want.y * 0.5)


## Turned over (the view became low, or high again): the page's header stands beside the clock, or under it.
func _turn() -> void:
	var flat := _low()
	if flat != _flat:
		_flat = flat
		_built_sig = ""
		_head.get_parent().remove_child(_head)
		if flat:
			_status.add_child(_head)
			_status.move_child(_head, 0)
		else:
			_bar_col.add_child(_head)
	_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clock_lbl.size_flags_horizontal = Control.SIZE_SHRINK_END if flat and _head.visible else Control.SIZE_EXPAND_FILL
	_clock_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_batt_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _process(delta: float) -> void:
	if player == null:
		return
	var story := get_tree().get_first_node_in_group("story") as Story
	if story == null:
		return
	var who := player.index
	var unread := story.phone_unread(who)
	var g_phone := player.dev.glyph("phone") if player.dev else "Up"
	var batt_pct := roundi(clampf(player.phone_battery, 0.0, 1.0) * 100.0)
	var batt_suffix := ""
	if player.phone_battery_active():
		batt_suffix = "  (%s)" % ("DEAD" if player.phone_is_dead() else "%d%%" % batt_pct)
	_badge.text = "[%s]  Phone%s%s" % [g_phone, "  -  %d new" % unread if unread > 0 else "", batt_suffix]
	_badge.visible = not Checklist.only_the_tarp(story, who) and not player.phone_open and not player.map_open and (not story.phone_threads[who].is_empty() or player.can_use_camera())

	if not player.phone_open:
		_show_only(null)
		_live = ""
		_disp_zoom = 1.0
		return

	# Side-by-side review takes priority right after snapping during #8
	if player.phone_review_tex != null:
		_show_only(_review_panel)
		_update_review(story)
	elif player.phone_is_dead() or not player.phone_mode in ["zoom", "camera", "gallery"]:
		_show_only(_phone)
		_update_handset(story, batt_pct, delta)
	elif player.phone_mode == "zoom":
		_show_only(_zoom_panel)
		_update_zoom(delta, story)
	elif player.phone_mode == "camera":
		_show_only(_viewfinder)
		_update_viewfinder(story, batt_pct)
	else:
		_show_only(_gallery_panel)
		_update_gallery()


## "[Right] Open · [Left] Back" from [action, what it does, action, what it does...].
func _keys(pairs: Array) -> String:
	var out: Array[String] = []
	for i in range(0, pairs.size(), 2):
		out.append("[%s] %s" % [player.dev.glyph(pairs[i]) if player.dev else "?", pairs[i + 1]])
	return " · ".join(out)


func _update_handset(story: Story, batt_pct: int, delta: float) -> void:
	var at := _room(300.0)
	var h := clampf(at.size.y, 300.0, 576.0)
	var w := clampf(h * 0.60, 290.0, minf(346.0, size.x - 36.0))
	if _low():
		h = at.size.y
		w = minf(h * 1.45, size.x * 0.42)
	_phone.size = Vector2(w, h)
	_phone.position = Vector2(size.x - w - (16.0 if _low() else maxf(12.0, size.x * 0.03 - 12.0)), 60.0 if Plant.on("p8_phone_overlap") else at.get_center().y - h * 0.5)

	_batt_fill.anchor_right = clampf(player.phone_battery, 0.0, 1.0)
	_batt_fill.offset_right = 0
	_batt_fill.color = _battery_color(player.phone_battery)
	_batt_lbl.text = "%d%%" % batt_pct
	_clock_lbl.text = clock_text(Time.get_ticks_msec() / 60000.0 + _clock_base)


	var dead := player.phone_is_dead()
	var arrows := player.dev != null and player.dev.phone_by_arrows()
	var chat := not dead and not player.phone_mode in ["home", "chats", "van"]
	_thread_pad.visible = chat
	var write := chat and player.phone_mode == "write"
	_page.visible = not dead and (not chat or write)
	_page.size_flags_vertical = Control.SIZE_FILL if write else Control.SIZE_EXPAND_FILL
	_page.custom_minimum_size.y = minf(_write_high(), h - 150.0) if write else 0.0
	_dead_box.visible = dead
	_head.visible = not dead and player.phone_mode != "home"
	_turn()
	var glass := _screen_glass_dark if dead else _screen_glass_light
	if _screen_panel.get_theme_stylebox("panel") != glass:
		_screen_panel.add_theme_stylebox_override("panel", glass)
		_footer.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75) if dead else Color(0.25, 0.25, 0.25))
	if not chat:
		_live = ""
	if dead:
		_footer.text = _keys(["phone_back", "Put away"])
		return

	var foot_parts: Array[String] = []
	if write:
		_update_chat(story, w, delta)
		_page.queue_redraw()
		foot_parts.append(_keys(["phone_write", "Send"]))
		foot_parts.append(_keys(["phone_pick", "Choose"]))
		foot_parts.append(_keys(["phone_back", "Back"]))
	elif chat:
		_update_chat(story, w, delta)
		# with the arrows, right goes on: this chat's photo, from there the next chat
		var photo := player.chat_has_photo(story) if arrows else player.has_story_photo(story)
		var friend := player.phone_contact == partner(player.index)
		if friend:
			foot_parts.append(_keys(["phone_write", "Write"]))
		if photo and not friend:
			foot_parts.append(_keys(["phone_ok", "Zoom photo"]))
		if player.is_photo_puzzle_active() and player.index == 0:
			foot_parts.append("P2 has the camera")
		if contacts(story, player.index).size() > 1 and not (arrows and photo):
			foot_parts.append(_keys(["phone_chat", "Other chat"]))
		if player.phone_older or player.phone_scroll > 0:
			foot_parts.append(_keys(["phone_updown", "Scroll"]))
		foot_parts.append(_keys(["phone_back", "Back"]))
	else:
		_page.queue_redraw()
		foot_parts.append(_keys(["phone_pick", "Choose"]))
		if player.phone_mode == "chats":
			if player.phone_contact == "":
				player.phone_contact = list_start(story, player.index, player.is_photo_puzzle_active())
			if _built_sig != "chats":
				_built_sig = "chats"
				_clear(_head)
				_head.add_child(_back_arrow())
				_head.add_child(_label(APP_NAME, _px(17, 18), Color.WHITE))
			foot_parts.append(_keys(["phone_ok", "Open"]))
			foot_parts.append(_keys(["phone_back", "Back"]))
		elif player.phone_mode == "van":
			if _built_sig != "van":
				_built_sig = "van"
				_clear(_head)
				_head.add_child(_back_arrow())
				_head.add_child(_label("Van", 18, Color.WHITE))
			var van := get_tree().get_first_node_in_group("camper") as Camper
			var locked: bool = van != null and van.door_locks.locked[DOORS[player.phone_pick % DOORS.size()]]
			foot_parts.append(_keys(["phone_ok", "Unlock" if locked else "Lock"]))
			foot_parts.append(_keys(["phone_back", "Back"]))
		else:
			foot_parts.append(_keys(["phone_ok", "Open"]))
			foot_parts.append(_keys(["phone_back", "Put away"]))
	_footer.text = " · ".join(foot_parts.map(func(t: String) -> String: return t.replace(" ", "\u00a0").replace("-", "\u2011")))   # a key stays with its word


func _update_zoom(delta: float, story: Story) -> void:
	var at := _room(320.0)
	var avail_h := at.size.y
	var max_w := clampf(size.x * 0.78, 380.0, 820.0)
	var pic_w := minf(max_w - 28.0, (avail_h - 86.0) * (4.0 / 3.0))
	var pic_h := pic_w * 0.75
	var pw := pic_w + 28.0
	var ph := pic_h + 86.0
	_put(_zoom_panel, at, Vector2(pw, ph))

	_disp_zoom = lerpf(_disp_zoom, player.phone_zoom, 1.0 - exp(-delta * 14.0))
	if absf(_disp_zoom - player.phone_zoom) < 0.005:
		_disp_zoom = player.phone_zoom
	_zoom_clip.custom_minimum_size = Vector2(pic_w, pic_h)
	var cs := _zoom_clip.size if _zoom_clip.size.x > 10.0 else Vector2(pic_w, pic_h)
	_zoom_pic.texture = story.photo_texture
	_zoom_pic.size = cs
	_zoom_pic.position = Vector2.ZERO
	_zoom_pic.pivot_offset = cs * 0.5
	_zoom_pic.scale = Vector2.ONE * _disp_zoom
	_zoom_readout.text = "%.1fx" % player.phone_zoom

	var on: Array = ["phone_ok", "Other chat"] if player.dev != null and player.dev.phone_by_arrows() and contacts(story, player.index).size() > 1 else []
	_zoom_footer.text = _keys(["phone_updown", "Zoom"] + on + ["phone_back", "Back"])


func _update_viewfinder(story: Story, batt_pct: int) -> void:
	_viewfinder.queue_redraw()

	var inset_x := 28.0
	var top_y := _vf_top_y()
	var bot_y := size.y - 112.0

	# Top-right battery bar + % + N shots
	_vf_batt_fill.anchor_right = clampf(player.phone_battery, 0.0, 1.0)
	_vf_batt_fill.offset_right = 0
	_vf_batt_fill.color = _battery_color(player.phone_battery)
	if player.phone_battery_active():
		var shots := player.phone_shots_left()
		_vf_batt_lbl.text = "%d%%  ·  %d %s" % [batt_pct, shots, "shot" if shots == 1 else "shots"]
	else:
		_vf_batt_lbl.text = "%d%%" % batt_pct
	_vf_batt_box.reset_size()
	var bw := maxf(_vf_batt_box.get_combined_minimum_size().x, 165.0)
	var bh := _vf_batt_box.get_combined_minimum_size().y
	_vf_batt_box.size = Vector2(bw, bh)
	_vf_batt_box.position = Vector2(size.x - inset_x - bw - 12.0, top_y + 12.0)
	var frame := picture_frame()
	if frame.has_area():
		_vf_batt_box.position = Vector2(size.x - bw - 14.0, 14.0)

	# Bottom-center footer pill
	_vf_footer_lbl.text = _keys(["phone_ok", "Snap photo", "phone_back", "Back"])
	_vf_footer_box.reset_size()
	var fw := _vf_footer_box.get_combined_minimum_size().x
	var fh := _vf_footer_box.get_combined_minimum_size().y
	_vf_footer_box.size = Vector2(fw, fh)
	_vf_footer_box.position = Vector2((size.x - fw) * 0.5, bot_y - fh - 10.0)
	if frame.has_area():
		_vf_footer_box.position = Vector2(size.x - fw - 14.0, size.y - fh - 14.0)

	# Bottom-left reference thumbnail of Naresh's photo (above footer)
	var show_ref := story.photo_texture != null and (player.has_story_photo(story) or player.is_photo_puzzle_active())
	_vf_thumb_box.visible = show_ref
	if show_ref:
		_vf_thumb_pic.texture = story.photo_texture
		var tw := 172.0 if size.x < 1050.0 else 216.0
		if frame.has_area():                 # beside the picture, large enough to compare
			tw = minf(420.0, frame.position.x - 28.0)
		var th := tw * 0.75 + 30.0
		_vf_thumb_box.size = Vector2(tw, th)
		_vf_thumb_box.position = Vector2(inset_x + 14.0, _vf_footer_box.position.y - th - 10.0)
		if frame.has_area():
			_vf_thumb_box.position = Vector2(14.0, size.y - th - 14.0)


func _update_review(story: Story) -> void:
	var at := _room(300.0)
	var avail_h := at.size.y
	var pw := clampf(size.x * 0.92, 500.0, 1040.0)
	if _low():                      # as wide as two pictures of that height
		pw = minf((avail_h - 104.0) / 0.75 * 2.0 + 42.0, size.x * 0.6)
	var single_w := (pw - 42.0) * 0.5
	var single_h := minf(single_w * 0.75, avail_h - 104.0)
	var ph := single_h + 96.0
	_put(_review_panel, at, Vector2(pw, ph))

	_review_yours.texture = player.phone_review_tex
	_review_naresh.texture = story.photo_texture

	var batt_pct := roundi(clampf(player.phone_battery, 0.0, 1.0) * 100.0)
	if player.phone_battery_active():
		var shots := player.phone_shots_left()
		_review_batt.text = "Battery: %d%%  (%d %s left)" % [batt_pct, shots, "shot" if shots == 1 else "shots"]
	else:
		_review_batt.text = "Saved to Gallery"

	_review_footer.text = _keys(["phone_ok", "Continue"])


func _update_gallery() -> void:
	if player.photo_gallery.is_empty():
		player.phone_mode = "home"
		return
	var at := _room(320.0)
	var avail_h := at.size.y
	var max_w := clampf(size.x * 0.78, 380.0, 820.0)
	var pic_w := minf(max_w - 28.0, (avail_h - 86.0) * (4.0 / 3.0))
	var pic_h := pic_w * 0.75
	var pw := pic_w + 28.0
	var ph := pic_h + 86.0
	_put(_gallery_panel, at, Vector2(pw, ph))

	var idx := clampi(player.gallery_index, 0, player.photo_gallery.size() - 1)
	_gallery_pic.texture = player.photo_gallery[idx]
	_gallery_count.text = "Photo %d / %d" % [idx + 1, player.photo_gallery.size()]

	_gallery_footer.text = _keys(["phone_turn", "Turn", "phone_back", "Back"])
