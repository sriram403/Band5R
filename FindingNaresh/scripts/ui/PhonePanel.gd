class_name PhonePanel
extends Control

## Per-player phone UI (handset Messages + Dead Battery screen, Photo Zoom
## 1x..3x, live Camera Viewfinder with reference thumbnail & battery bar,
## Side-by-Side Review, and Recent Photo Gallery).
## Sized from the player's own viewport so it fits solo (1600x900) and
## side-by-side split-screen (800x900) with zero overlap over HUD banners.

const SENDER_COLORS := {
	"Naresh's mother": Color(1.0, 0.72, 0.55),
	"P1": Color(1.0, 0.80, 0.42),
	"P2": Color(0.55, 0.85, 1.0),
}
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
var _shown := -1
var _built_w := 0.0
var _built_pic := false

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
	_hide_all_modes()


func _hide_all_modes() -> void:
	_phone.visible = false
	_zoom_panel.visible = false
	_viewfinder.visible = false
	_review_panel.visible = false
	_gallery_panel.visible = false


func _make_box(bg: Color, border: Color, bw: int, radius: int, pad := 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	return sb


func _build_badge() -> void:
	# Top-left under the objective and its hint line
	_badge = Label.new()
	_badge.position = Vector2(18, 104)
	_badge.add_theme_font_size_override("font_size", 15)
	_badge.add_theme_color_override("font_color", Color(1.0, 0.92, 0.58))
	_badge.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	_badge.add_theme_constant_override("outline_size", 4)
	add_child(_badge)


func _build_handset() -> void:
	_phone = PanelContainer.new()
	_phone.name = "PhoneHandset"
	_phone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var body := StyleBoxFlat.new()
	body.bg_color = Color(0.05, 0.06, 0.08)
	body.border_color = Color(0.30, 0.32, 0.36)
	body.set_border_width_all(6)
	body.set_corner_radius_all(28)
	body.set_content_margin_all(10)
	body.shadow_color = Color(0, 0, 0, 0.45)
	body.shadow_size = 14
	_phone.add_theme_stylebox_override("panel", body)
	add_child(_phone)

	_screen_panel = PanelContainer.new()
	_screen_glass_light = StyleBoxFlat.new()
	_screen_glass_light.bg_color = Color(0.93, 0.94, 0.96)
	_screen_glass_light.set_corner_radius_all(18)
	_screen_glass_light.set_content_margin_all(0)
	_screen_glass_dark = StyleBoxFlat.new()
	_screen_glass_dark.bg_color = Color(0.08, 0.09, 0.11)
	_screen_glass_dark.set_corner_radius_all(18)
	_screen_glass_dark.set_content_margin_all(0)
	_screen_panel.add_theme_stylebox_override("panel", _screen_glass_light)
	_phone.add_child(_screen_panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	_screen_panel.add_child(column)

	# Title bar with earpiece slot and battery indicator pill
	var bar := PanelContainer.new()
	var bar_style := StyleBoxFlat.new()
	bar_style.bg_color = Color(0.20, 0.36, 0.52)
	bar_style.corner_radius_top_left = 18
	bar_style.corner_radius_top_right = 18
	bar_style.content_margin_top = 7
	bar_style.content_margin_bottom = 8
	bar_style.content_margin_left = 12
	bar_style.content_margin_right = 12
	bar.add_theme_stylebox_override("panel", bar_style)
	column.add_child(bar)

	var bar_col := VBoxContainer.new()
	bar_col.add_theme_constant_override("separation", 4)
	bar.add_child(bar_col)
	var slot := ColorRect.new()
	slot.color = Color(0.05, 0.06, 0.08)
	slot.custom_minimum_size = Vector2(44, 5)
	slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar_col.add_child(slot)

	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 6)
	bar_col.add_child(head_row)
	_header_title = Label.new()
	_header_title.text = "Messages"
	_header_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_title.add_theme_font_size_override("font_size", 16)
	_header_title.add_theme_color_override("font_color", Color(1, 1, 1))
	head_row.add_child(_header_title)

	_batt_pill = PanelContainer.new()
	_batt_pill.add_theme_stylebox_override("panel", _make_box(Color(0.08, 0.14, 0.22, 0.85), Color(0.45, 0.62, 0.78, 0.6), 1, 8, 4))
	head_row.add_child(_batt_pill)
	var b_row := HBoxContainer.new()
	b_row.add_theme_constant_override("separation", 5)
	_batt_pill.add_child(b_row)
	var b_back := ColorRect.new()
	b_back.color = Color(0.22, 0.25, 0.28)
	b_back.custom_minimum_size = Vector2(28, 10)
	b_back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b_row.add_child(b_back)
	_batt_fill = ColorRect.new()
	_batt_fill.color = Color(0.32, 0.86, 0.48)
	_batt_fill.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	b_back.add_child(_batt_fill)
	_batt_lbl = Label.new()
	_batt_lbl.text = "16%"
	_batt_lbl.add_theme_font_size_override("font_size", 12)
	_batt_lbl.add_theme_color_override("font_color", Color(0.96, 0.97, 0.98))
	b_row.add_child(_batt_lbl)

	# Messages thread container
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
	_thread.add_theme_constant_override("separation", 7)
	_thread.alignment = BoxContainer.ALIGNMENT_END
	_thread.set_anchors_preset(Control.PRESET_FULL_RECT)
	_thread.grow_vertical = Control.GROW_DIRECTION_BEGIN
	clip.add_child(_thread)

	# Dead Battery screen (replaces thread when battery == 0%)
	_dead_box = CenterContainer.new()
	_dead_box.name = "DeadBatteryScreen"
	_dead_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dead_box.visible = false
	column.add_child(_dead_box)
	var dead_col := VBoxContainer.new()
	dead_col.add_theme_constant_override("separation", 14)
	dead_col.alignment = BoxContainer.ALIGNMENT_CENTER
	_dead_box.add_child(dead_col)
	# Empty red battery icon
	var icon_row := HBoxContainer.new()
	icon_row.alignment = BoxContainer.ALIGNMENT_CENTER
	icon_row.add_theme_constant_override("separation", 0)
	dead_col.add_child(icon_row)
	var batt_shell := PanelContainer.new()
	batt_shell.custom_minimum_size = Vector2(78, 38)
	batt_shell.add_theme_stylebox_override("panel", _make_box(Color(0.12, 0.08, 0.08), Color(0.92, 0.28, 0.24), 3, 6, 4))
	icon_row.add_child(batt_shell)
	var red_sliver := ColorRect.new()
	red_sliver.color = Color(0.92, 0.24, 0.22)
	red_sliver.custom_minimum_size = Vector2(7, 0)
	red_sliver.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	batt_shell.add_child(red_sliver)
	var nub := ColorRect.new()
	nub.color = Color(0.92, 0.28, 0.24)
	nub.custom_minimum_size = Vector2(6, 16)
	nub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_row.add_child(nub)

	_dead_lbl = Label.new()
	_dead_lbl.text = "BATTERY DEAD (0%)\nPlug into the van's dashboard charger."
	_dead_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dead_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dead_lbl.custom_minimum_size = Vector2(240, 0)
	_dead_lbl.add_theme_font_size_override("font_size", 16)
	_dead_lbl.add_theme_color_override("font_color", Color(0.98, 0.52, 0.46))
	dead_col.add_child(_dead_lbl)

	# Footer bar
	var foot_pad := MarginContainer.new()
	foot_pad.add_theme_constant_override("margin_left", 10)
	foot_pad.add_theme_constant_override("margin_right", 10)
	foot_pad.add_theme_constant_override("margin_top", 4)
	foot_pad.add_theme_constant_override("margin_bottom", 8)
	column.add_child(foot_pad)
	_footer = Label.new()
	_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_footer.add_theme_font_size_override("font_size", 13)
	_footer.add_theme_color_override("font_color", Color(0.32, 0.36, 0.42))
	foot_pad.add_child(_footer)


func _build_zoom_overlay() -> void:
	_zoom_panel = PanelContainer.new()
	_zoom_panel.name = "PhotoZoomPanel"
	_zoom_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zoom_panel.add_theme_stylebox_override("panel", _make_box(Color(0.05, 0.06, 0.08, 0.95), Color(0.86, 0.78, 0.56, 0.85), 2, 14, 12))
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
	ttl.add_theme_color_override("font_color", Color(0.98, 0.90, 0.66))
	head.add_child(ttl)

	_zoom_readout = Label.new()
	_zoom_readout.text = "1.0x"
	_zoom_readout.add_theme_font_size_override("font_size", 16)
	_zoom_readout.add_theme_color_override("font_color", Color(0.68, 0.92, 1.0))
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
	_zoom_footer.add_theme_color_override("font_color", Color(0.84, 0.88, 0.92))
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
	_vf_batt_box.add_theme_stylebox_override("panel", _make_box(Color(0.05, 0.07, 0.09, 0.82), Color(1, 1, 1, 0.35), 1, 8, 8))
	_viewfinder.add_child(_vf_batt_box)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	_vf_batt_box.add_child(hb)
	var b_bg := ColorRect.new()
	b_bg.color = Color(0.22, 0.24, 0.26)
	b_bg.custom_minimum_size = Vector2(56, 12)
	b_bg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(b_bg)
	_vf_batt_fill = ColorRect.new()
	_vf_batt_fill.color = Color(0.34, 0.88, 0.48)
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
	_vf_thumb_box.add_theme_stylebox_override("panel", _make_box(Color(0.05, 0.06, 0.08, 0.88), Color(1, 1, 1, 0.82), 2, 6, 5))
	_viewfinder.add_child(_vf_thumb_box)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 3)
	_vf_thumb_box.add_child(tv)
	var tlbl := Label.new()
	tlbl.text = "NARESH'S PHOTO"
	tlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tlbl.add_theme_font_size_override("font_size", 11)
	tlbl.add_theme_color_override("font_color", Color(0.98, 0.90, 0.66))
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
	_vf_footer_box.add_theme_stylebox_override("panel", _make_box(Color(0.05, 0.07, 0.09, 0.82), Color(1, 1, 1, 0.30), 1, 8, 7))
	_viewfinder.add_child(_vf_footer_box)
	_vf_footer_lbl = Label.new()
	_vf_footer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vf_footer_lbl.add_theme_font_size_override("font_size", 14)
	_vf_footer_lbl.add_theme_color_override("font_color", Color(0.96, 0.97, 0.99))
	_vf_footer_box.add_child(_vf_footer_lbl)


func _vf_top_y() -> float:
	var top_y := 124.0
	var hud := get_parent() as PlayerHUD
	if hud != null and hud._note != null and hud._note.visible:
		top_y = maxf(top_y, hud._note.position.y + hud._note.size.y + 12.0)
	return minf(top_y, size.y - 320.0)


func _draw_viewfinder() -> void:
	var inset_x := 28.0
	var top_y := _vf_top_y()
	var bot_y := size.y - 112.0
	if bot_y <= top_y + 120.0:
		return
	var r := Rect2(inset_x, top_y, size.x - inset_x * 2.0, bot_y - top_y)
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
	_review_panel.add_theme_stylebox_override("panel", _make_box(Color(0.05, 0.06, 0.08, 0.96), Color(0.88, 0.84, 0.72, 0.85), 2, 14, 14))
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
	l_hdr.add_theme_color_override("font_color", Color(0.70, 0.92, 1.0))
	left_v.add_child(l_hdr)
	var l_frame := PanelContainer.new()
	l_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l_frame.add_theme_stylebox_override("panel", _make_box(Color(0.02, 0.02, 0.03), Color(0.45, 0.75, 0.90, 0.8), 2, 6, 3))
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
	r_hdr.add_theme_color_override("font_color", Color(0.98, 0.88, 0.56))
	right_v.add_child(r_hdr)
	var r_frame := PanelContainer.new()
	r_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_frame.add_theme_stylebox_override("panel", _make_box(Color(0.02, 0.02, 0.03), Color(0.92, 0.80, 0.46, 0.8), 2, 6, 3))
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
	_review_batt.add_theme_color_override("font_color", Color(0.96, 0.84, 0.50))
	bot.add_child(_review_batt)
	_review_footer = Label.new()
	_review_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_review_footer.add_theme_font_size_override("font_size", 14)
	_review_footer.add_theme_color_override("font_color", Color(0.84, 0.88, 0.92))
	bot.add_child(_review_footer)


func _build_gallery_overlay() -> void:
	_gallery_panel = PanelContainer.new()
	_gallery_panel.name = "PhotoGalleryPanel"
	_gallery_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gallery_panel.add_theme_stylebox_override("panel", _make_box(Color(0.05, 0.06, 0.08, 0.95), Color(0.55, 0.78, 0.92, 0.85), 2, 14, 12))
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
	ttl.add_theme_color_override("font_color", Color(0.72, 0.92, 1.0))
	head.add_child(ttl)
	_gallery_count = Label.new()
	_gallery_count.text = "Photo 1 / 1"
	_gallery_count.add_theme_font_size_override("font_size", 15)
	_gallery_count.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98))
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
	_gallery_footer.add_theme_color_override("font_color", Color(0.84, 0.88, 0.92))
	col.add_child(_gallery_footer)


## One text: sender in its colour over a rounded bubble; a photo above the
## words if it carries one (Naresh's, E3).
func _bubble(sender: String, text: String, width: float, photo: Texture2D = null) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	var who := Label.new()
	who.text = sender
	who.add_theme_font_size_override("font_size", 12)
	var tint: Color = SENDER_COLORS.get(sender, Color(0.75, 0.80, 0.85))
	who.add_theme_color_override("font_color", tint.darkened(0.45))
	box.add_child(who)
	var bubble := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = tint.lerp(Color.WHITE, 0.55)
	st.set_corner_radius_all(12)
	st.corner_radius_top_left = 3
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 6
	st.content_margin_bottom = 7
	bubble.add_theme_stylebox_override("panel", st)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 5)
	bubble.add_child(inner)
	if photo != null:
		var pic := TextureRect.new()
		pic.name = "Photo"
		pic.texture = photo
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(width, width * 0.72)
		inner.add_child(pic)
	var body := Label.new()
	body.text = text
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = width
	body.add_theme_font_size_override("font_size", 14)
	body.add_theme_color_override("font_color", Color(0.10, 0.11, 0.13))
	inner.add_child(body)
	box.add_child(bubble)
	return box


func _battery_color(b: float) -> Color:
	if b <= 0.085:
		return Color(0.95, 0.28, 0.24)
	if b <= 0.25:
		return Color(0.98, 0.76, 0.24)
	return Color(0.34, 0.88, 0.48)


func _safe_top_y() -> float:
	var top_y := 208.0
	var hud := get_parent() as PlayerHUD
	if hud != null and hud._note != null and hud._note.visible:
		top_y = maxf(top_y, hud._note.position.y + hud._note.size.y + 10.0)
	return minf(top_y, size.y - 390.0)


func _process(delta: float) -> void:
	if player == null:
		return
	var story := get_tree().get_first_node_in_group("story") as Story
	if story == null:
		return
	var who := player.index
	var unread := story.phone_unread(who)
	var g_phone := player.dev.glyph("phone") if player.dev else "P"
	var batt_pct := roundi(clampf(player.phone_battery, 0.0, 1.0) * 100.0)
	var batt_suffix := ""
	if player.phone_battery_active():
		batt_suffix = "  (%s)" % ("DEAD" if player.phone_is_dead() else "%d%%" % batt_pct)
	_badge.text = "[%s]  Phone%s%s" % [g_phone, "  -  %d new" % unread if unread > 0 else "", batt_suffix]
	_badge.visible = not player.phone_open and (not story.phone_threads[who].is_empty() or player.can_use_camera())

	if not player.phone_open:
		_hide_all_modes()
		_disp_zoom = 1.0
		return

	story.mark_phone_read(who)

	# Side-by-side review takes priority right after snapping during #8
	if player.phone_review_tex != null:
		_hide_all_modes()
		_update_review(story)
		return

	if player.phone_is_dead() or player.phone_mode == "messages":
		_hide_all_modes()
		_update_handset(story, batt_pct)
	elif player.phone_mode == "zoom":
		_hide_all_modes()
		_update_zoom(delta, story)
	elif player.phone_mode == "camera":
		_hide_all_modes()
		_update_viewfinder(story, batt_pct)
	elif player.phone_mode == "gallery":
		_hide_all_modes()
		_update_gallery()
	else:
		_hide_all_modes()
		_update_handset(story, batt_pct)


func _update_handset(story: Story, batt_pct: int) -> void:
	_phone.visible = true
	var top_y := _safe_top_y()
	var bot_margin := 114.0
	var avail_h := maxf(300.0, size.y - top_y - bot_margin)
	var h := clampf(avail_h, 300.0, 565.0)
	var w := clampf(h * 0.60, 290.0, minf(360.0, size.x - 36.0))
	_phone.size = Vector2(w, h)
	_phone.position = Vector2(size.x - w - maxf(20.0, size.x * 0.03), 60.0 if Plant.on("p8_phone_overlap") else (top_y + (avail_h - h) * 0.5))

	var dead := player.phone_is_dead()
	var show_batt := player.phone_battery_active() or player.can_use_camera() or player.phone_battery < 0.999
	_batt_pill.visible = show_batt
	if show_batt:
		_batt_fill.anchor_right = clampf(player.phone_battery, 0.0, 1.0)
		_batt_fill.offset_right = 0
		_batt_fill.color = _battery_color(player.phone_battery)
		_batt_lbl.text = "%d%%" % batt_pct

	var g_phone := player.dev.glyph("phone") if player.dev else "P"
	var g_use := player.dev.glyph("interact") if player.dev else "E"
	var g_mode := player.dev.glyph("zoom") if player.dev else "RMB"

	if dead:
		_screen_panel.add_theme_stylebox_override("panel", _screen_glass_dark)
		_header_title.text = "Phone"
		_thread_pad.visible = false
		_dead_box.visible = true
		_footer.add_theme_color_override("font_color", Color(0.68, 0.72, 0.78))
		_footer.text = "[%s] Put away" % g_phone
		return

	_screen_panel.add_theme_stylebox_override("panel", _screen_glass_light)
	_header_title.text = "Messages"
	_thread_pad.visible = true
	_dead_box.visible = false
	_footer.add_theme_color_override("font_color", Color(0.30, 0.34, 0.40))

	var foot_parts: Array[String] = []
	if player.has_story_photo(story):
		foot_parts.append("[%s] Zoom photo" % g_use)
	if player.can_use_camera():
		foot_parts.append("[%s] Camera" % g_mode)
	elif player.is_photo_puzzle_active() and player.index == 0:
		foot_parts.append("P2 has the camera")
	foot_parts.append("[%s] Close" % g_phone)
	_footer.text = " · ".join(foot_parts)

	var msgs: Array = story.phone_threads[player.index]
	var has_pic := story.photo_texture != null
	var sig := story.checklist_sig()
	if msgs.size() != _shown or absf(w - _built_w) > 1.0 or has_pic != _built_pic or sig != _built_sig:
		_shown = msgs.size()
		_built_sig = sig
		_built_w = w
		_built_pic = has_pic
		for c in _thread.get_children():
			c.queue_free()
		for m in msgs.slice(maxi(0, msgs.size() - SHOWN)):
			_thread.add_child(_bubble(m["from"], story.message_body(m), w - 66.0, story.photo_texture if m.get("photo", false) else null))


func _update_zoom(delta: float, story: Story) -> void:
	_zoom_panel.visible = true
	var top_y := _safe_top_y()
	var avail_h := maxf(320.0, size.y - top_y - 116.0)
	var max_w := clampf(size.x * 0.78, 380.0, 820.0)
	var pic_w := minf(max_w - 28.0, (avail_h - 86.0) * (4.0 / 3.0))
	var pic_h := pic_w * 0.75
	var pw := pic_w + 28.0
	var ph := pic_h + 86.0
	_zoom_panel.size = Vector2(pw, ph)
	_zoom_panel.position = Vector2((size.x - pw) * 0.5, top_y + (avail_h - ph) * 0.5)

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

	var g_zi := player.dev.glyph("zoom_in") if player.dev else "Wheel up"
	var g_zo := player.dev.glyph("zoom_out") if player.dev else "Wheel down"
	var g_use := player.dev.glyph("interact") if player.dev else "E"
	var g_mode := player.dev.glyph("zoom") if player.dev else "RMB"
	var g_phone := player.dev.glyph("phone") if player.dev else "P"
	var parts: Array[String] = ["[%s/%s] Zoom" % [g_zi, g_zo], "[%s] Messages" % g_use]
	if player.can_use_camera():
		parts.append("[%s] Camera" % g_mode)
	parts.append("[%s] Close" % g_phone)
	_zoom_footer.text = " · ".join(parts)


func _update_viewfinder(story: Story, batt_pct: int) -> void:
	_viewfinder.visible = true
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

	# Bottom-center footer pill
	var g_use := player.dev.glyph("interact") if player.dev else "E"
	var g_mode := player.dev.glyph("zoom") if player.dev else "RMB"
	var g_phone := player.dev.glyph("phone") if player.dev else "P"
	var next_lbl := "Gallery" if not player.photo_gallery.is_empty() else "Messages"
	_vf_footer_lbl.text = "[%s] Snap photo · [%s] %s · [%s] Put away" % [g_use, g_mode, next_lbl, g_phone]
	_vf_footer_box.reset_size()
	var fw := _vf_footer_box.get_combined_minimum_size().x
	var fh := _vf_footer_box.get_combined_minimum_size().y
	_vf_footer_box.size = Vector2(fw, fh)
	_vf_footer_box.position = Vector2((size.x - fw) * 0.5, bot_y - fh - 10.0)

	# Bottom-left reference thumbnail of Naresh's photo (above footer)
	var show_ref := story.photo_texture != null and (player.has_story_photo(story) or player.is_photo_puzzle_active())
	_vf_thumb_box.visible = show_ref
	if show_ref:
		_vf_thumb_pic.texture = story.photo_texture
		var tw := 172.0 if size.x < 1050.0 else 216.0
		var th := tw * 0.75 + 28.0
		_vf_thumb_box.size = Vector2(tw, th)
		_vf_thumb_box.position = Vector2(inset_x + 14.0, _vf_footer_box.position.y - th - 10.0)


func _update_review(story: Story) -> void:
	_review_panel.visible = true
	var top_y := _safe_top_y()
	var avail_h := maxf(300.0, size.y - top_y - 116.0)
	var pw := clampf(size.x * 0.92, 500.0, 1040.0)
	var single_w := (pw - 42.0) * 0.5
	var single_h := minf(single_w * 0.75, avail_h - 104.0)
	var ph := single_h + 96.0
	_review_panel.size = Vector2(pw, ph)
	_review_panel.position = Vector2((size.x - pw) * 0.5, top_y + (avail_h - ph) * 0.5)

	_review_yours.texture = player.phone_review_tex
	_review_naresh.texture = story.photo_texture

	var batt_pct := roundi(clampf(player.phone_battery, 0.0, 1.0) * 100.0)
	if player.phone_battery_active():
		var shots := player.phone_shots_left()
		_review_batt.text = "Battery: %d%%  (%d %s left)" % [batt_pct, shots, "shot" if shots == 1 else "shots"]
	else:
		_review_batt.text = "Saved to Gallery"

	var g_use := player.dev.glyph("interact") if player.dev else "E"
	var g_phone := player.dev.glyph("phone") if player.dev else "P"
	_review_footer.text = "[%s] Continue · [%s] Put away" % [g_use, g_phone]


func _update_gallery() -> void:
	if player.photo_gallery.is_empty():
		player.phone_mode = "messages"
		return
	_gallery_panel.visible = true
	var top_y := _safe_top_y()
	var avail_h := maxf(320.0, size.y - top_y - 116.0)
	var max_w := clampf(size.x * 0.78, 380.0, 820.0)
	var pic_w := minf(max_w - 28.0, (avail_h - 86.0) * (4.0 / 3.0))
	var pic_h := pic_w * 0.75
	var pw := pic_w + 28.0
	var ph := pic_h + 86.0
	_gallery_panel.size = Vector2(pw, ph)
	_gallery_panel.position = Vector2((size.x - pw) * 0.5, top_y + (avail_h - ph) * 0.5)

	var idx := clampi(player.gallery_index, 0, player.photo_gallery.size() - 1)
	_gallery_pic.texture = player.photo_gallery[idx]
	_gallery_count.text = "Photo %d / %d" % [idx + 1, player.photo_gallery.size()]

	var g_zo := player.dev.glyph("zoom_out") if player.dev else "Wheel down"
	var g_zi := player.dev.glyph("zoom_in") if player.dev else "Wheel up"
	var g_mode := player.dev.glyph("zoom") if player.dev else "RMB"
	var g_phone := player.dev.glyph("phone") if player.dev else "P"
	_gallery_footer.text = "[%s/%s] Prev / Next · [%s] Messages · [%s] Close" % [g_zo, g_zi, g_mode, g_phone]
