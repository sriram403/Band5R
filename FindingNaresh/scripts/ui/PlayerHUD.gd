class_name PlayerHUD
extends Control

## Minimal per-player HUD. One instance lives inside each player's SubViewport,
## so nothing is shared between the two halves of the screen.

var player: PlayerRig
var camper: Camper

var _crosshair: Control
var _arrows: Control
var binoculars: BinocularView
var box_view: BoxView
var _white: ColorRect
var _stars: StarsRing
var _sludge: ColorRect                 ## sludge round the edges of the view (the water works)
var _straw: ColorRect                  ## straw over the view (out of the maze's drain)
## tag owner index -> where its edge arrow was last drawn (tests read this)
var tag_arrow_at := {}
var _prompt: Label                     ## what the prompt says and whether it shows; drawn by _line
var _line: Control                     ## the prompt as key caps on a dark plate, with the bar of a hold
const WaveCard := preload("res://scripts/ui/WaveCard.gd")
var wave_card: WaveCard
const ThoughtBubble := preload("res://scripts/ui/ThoughtBubble.gd")
var bubble: ThoughtBubble
const Checklist := preload("res://scripts/ui/Checklist.gd")
var checklist: Checklist               ## the jobs of the opening (the user, List 14)
var line_rect := Rect2()                ## where the prompt's plate was last drawn (tests read it)
var hold_shown := -1.0                 ## the hold bar: 0..1, -2 runs without a known end, -1 none (tests read it)
var _who: Label
var _role: Label
var _fuel: Label
var _temp: Label
var _hint: Label
var _warn: Label
var _note: PanelContainer
var _note_text: RichTextLabel
var _note_time := 0.0
var map_view: PaperMap
var phone_panel: PhonePanel
var _objective: Label
var _objective_hint: Label
var wheel: CommandWheel
var _naresh_plan: Label
var _speech: Label
var _speech_t := 0.0
var speech_text := ""              ## the last line heard (tests read it)
## Seconds spent in each context; control hints fade once you have had time
## to learn them, and come back if you have been away for a while.
var _hint_age := {"foot": 0.0, "driver": 0.0, "passenger": 0.0}
const HINT_SECONDS := 14.0


func setup(p: PlayerRig, van: Camper, title: String, tint: Color) -> void:
	player = p
	camper = van
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)      # whatever size the view has by now
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	# the view through binoculars, under everything else on the HUD
	binoculars = BinocularView.new()
	add_child(binoculars)
	box_view = BoxView.new()
	add_child(box_view)

	# arrows at the screen edge towards tags that are out of view
	_arrows = Control.new()
	_arrows.set_anchors_preset(Control.PRESET_FULL_RECT)
	_arrows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrows.draw.connect(_draw_tag_arrows)
	add_child(_arrows)

	_crosshair = Control.new()
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_crosshair)
	var dot := ColorRect.new()
	dot.color = Color(1, 1, 1, 0.75)
	dot.size = Vector2(4, 4)
	dot.position = Vector2(-2, -2)
	_crosshair.add_child(dot)

	_prompt = _label(22, Color(1, 1, 1, 0.95))
	# Just under the crosshair, where you are already looking. At the bottom
	# of the screen it sat on top of the driver's gauges.
	# Trial 3 (2026-12-01): a fixed 720 px box let the driver's long key line run past the split; now it spans
	# this player's view (16 px margins) and wraps, only between items (see _on_prompt)
	_prompt.set_anchors_preset(Control.PRESET_HCENTER_WIDE)
	_prompt.anchor_top = 0.5
	_prompt.anchor_bottom = 0.5
	_prompt.offset_left = 16
	_prompt.offset_right = -16
	_prompt.offset_top = 40
	_prompt.offset_bottom = 72
	_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.self_modulate.a = 0.0
	add_child(_prompt)
	_line = Control.new()
	_line.set_anchors_preset(Control.PRESET_FULL_RECT)
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.draw.connect(_draw_prompt)
	add_child(_line)
	wave_card = WaveCard.new()
	wave_card.player = p
	add_child(wave_card)
	bubble = ThoughtBubble.new()
	bubble.player = p
	add_child(bubble)
	checklist = Checklist.new()
	checklist.player = p
	add_child(checklist)

	_who = _label(18, tint)
	_who.text = title
	_who.position = Vector2(18, 12)
	_who.visible = false                  # nothing in the corner any more (the user, 2026-12-25); hints find another way
	add_child(_who)

	_role = _label(15, Color(1, 1, 1, 0.72))
	_role.position = Vector2(18, 14)      # only what a player you switched away from still holds
	add_child(_role)

	_hint = _label(15, Color(1, 1, 1, 0.80))
	# Bottom right leaves the objective at top left and the gauges at bottom
	# left readable in each 800 px split view.
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_hint.offset_left = -570
	_hint.offset_right = -18
	_hint.offset_top = -108
	_hint.offset_bottom = -20
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	add_child(_hint)

	_warn = _label(20, Color(1.0, 0.45, 0.35))
	# Trial 3 (2026-12-01): the starter refusal ran off the screen edge; it spans the view and wraps
	_warn.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_warn.offset_left = 16
	_warn.offset_right = -16
	_warn.offset_top = 132         # under the objective, its hint line and the "[Up] Phone" line (~126)
	_warn.offset_bottom = 162
	_warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_warn)
	if Plant.on("hud_box"):
		# test only: the boxes as they were before trial 3's fix (fixed width, no wrap)
		for l in [_prompt, _warn]:
			(l as Label).autowrap_mode = TextServer.AUTOWRAP_OFF
		_prompt.set_anchors_preset(Control.PRESET_CENTER)
		_prompt.offset_left = -360
		_prompt.offset_right = 360
		_prompt.offset_top = 40
		_prompt.offset_bottom = 72
		_warn.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_warn.offset_left = -300
		_warn.offset_right = 300
		_warn.offset_top = 96
		_warn.offset_bottom = 126

	# current objective, shared by both players; hold the hint key for more
	_objective = _label(16, Color(1.0, 0.93, 0.70))
	_objective.position = Vector2(18, 58)
	_objective.visible = false
	add_child(_objective)
	_objective_hint = _label(14, Color(1, 1, 1, 0.85))
	_objective_hint.position = Vector2(18, 80)
	_objective_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective_hint.custom_minimum_size = Vector2(420, 0)
	_objective_hint.visible = false
	add_child(_objective_hint)

	# notes: boards, letters, story lines
	_note = PanelContainer.new()
	_note.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_note.offset_left = -330
	_note.offset_right = 330
	_note.offset_top = 130
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.94, 0.89, 0.76, 0.96)
	sb.border_color = Color(0.55, 0.45, 0.32)
	sb.set_border_width_all(2)
	sb.set_content_margin_all(16)
	_note.add_theme_stylebox_override("panel", sb)
	# rich text, so a note can show crossed-out words (his notebook, E5)
	_note_text = RichTextLabel.new()
	_note_text.bbcode_enabled = true
	_note_text.fit_content = true
	_note_text.scroll_active = false
	_note_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note_text.add_theme_font_size_override("normal_font_size", 17)
	_note_text.add_theme_color_override("default_color", Color(0.22, 0.18, 0.14))
	_note_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note_text.custom_minimum_size = Vector2(620, 0)
	_note.add_child(_note_text)
	_note.visible = false
	add_child(_note)

	# the paper map, raised with M
	map_view = PaperMap.new()
	var ms := get_tree().get_first_node_in_group("map_state") as MapState
	if ms != null:
		map_view.bind(ms)
	add_child(map_view)
	p.paper_map = map_view
	# the barn maze's plan (puzzle #3 round 3), opened at the silo's board
	var plan := MazePlan.new()
	add_child(plan)
	p.maze_plan = plan

	var journal := JournalPanel.new()
	journal.player = p
	add_child(journal)
	var phone := PhonePanel.new()
	phone.player = p
	add_child(phone)
	phone_panel = phone

	# what Naresh says, as a subtitle over the bottom of the view
	_speech = _label(19, Color(0.72, 1.0, 0.72))
	_speech.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_speech.offset_left = -380
	_speech.offset_right = 380
	_speech.offset_top = -172
	_speech.offset_bottom = -118
	_speech.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speech.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_speech.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_speech)
	# the wheel of jobs for Naresh
	wheel = CommandWheel.new()
	wheel.player = p
	add_child(wheel)
	_naresh_plan = _label(16, Color(0.72, 1.0, 0.72))
	_naresh_plan.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_naresh_plan.offset_left = -330
	_naresh_plan.offset_right = -18
	_naresh_plan.offset_top = 12
	_naresh_plan.offset_bottom = 12
	var shade := StyleBoxFlat.new()
	shade.bg_color = Color(0.025, 0.065, 0.075, 0.87)
	shade.set_content_margin_all(8)
	shade.set_corner_radius_all(5)
	_naresh_plan.add_theme_stylebox_override("normal", shade)
	_naresh_plan.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_naresh_plan.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_naresh_plan)

	# head-butted: stars circling the middle of your view
	_stars = StarsRing.new()
	_stars.name = "Stars"
	add_child(_stars)
	# being taken: the view goes white (on top of everything)
	_white = ColorRect.new()
	_white.name = "Whiteout"
	_white.color = Color(0.97, 0.97, 1.0, 0.0)
	_white.set_anchors_preset(Control.PRESET_FULL_RECT)
	_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_white)
	_sludge = ColorRect.new()
	_sludge.name = "Sludge"
	_sludge.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sludge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SLUDGE_SHADER
	var sm := ShaderMaterial.new()
	sm.shader = sh
	_sludge.material = sm
	_sludge.visible = false
	add_child(_sludge)
	_straw = ColorRect.new()
	_straw.name = "Straw"
	_straw.set_anchors_preset(Control.PRESET_FULL_RECT)
	_straw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ssh := Shader.new()
	ssh.code = STRAW_SHADER
	var ssm := ShaderMaterial.new()
	ssm.shader = ssh
	_straw.material = ssm
	_straw.visible = false
	add_child(_straw)

	p.prompt_changed.connect(_on_prompt)
	p.message.connect(show_note)
	p.speech.connect(show_speech)
	p.messages_cleared.connect(clear_messages)


func _label(sz: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _on_prompt(text: String) -> void:
	# Keep crane readings below the load and the ground guide.
	var cab := player != null and player.crane != null
	_prompt.anchor_top = 1.0 if cab else 0.5
	_prompt.anchor_bottom = _prompt.anchor_top
	_prompt.offset_top = -140 if cab else 40
	_prompt.offset_bottom = -60 if cab else 72
	if cab:
		_prompt.text = text
		return
	# items are split by 3+ spaces ("[Q]  Start engine     [E]  Get out"): spaces inside an item become
	# no-break spaces, so a wrapped line never parts a key from its action
	var items := _rx_items.sub(text.strip_edges(), "\n", true).split("\n")
	for k in items.size():
		items[k] = items[k].replace(" ", String.chr(0xA0))
	_prompt.text = "     ".join(items)


var _rx_items := RegEx.create_from_string(" {3,}")


const PROMPT_SIZE := 20
const CAP := 28.0
var _rx_key := RegEx.create_from_string("\\[([^\\]\\n]{1,14})\\]")
var _rx_of := RegEx.create_from_string("([0-9.]+) ?(?:of|/) ?([0-9.]+)")
var _rx_pct := RegEx.create_from_string("([0-9]+)%")


## A low, wide view: one player above the other, in a window of any shape (16:9 gives 1600x448, 5:4 gives 1600x638). The
## page is never under 900 high, so a view that is has only half of it; an ultrawide window's whole view is no low one.
## The one place that decides it, for the phone, the map and the cards too.
static func is_low(view: Vector2) -> bool:
	return view.y < 880.0 and view.x > view.y * 2.2


func low() -> bool:
	return is_low(size)


## `l` between `from` and `to`, as near to the middle of the view as that allows, at most `wide`.
func _between(l: Control, from: float, to: float, wide: float) -> void:
	var w := minf(wide, to - from)
	var mid := clampf(size.x * 0.5, from + w * 0.5, to - w * 0.5)
	if l.anchor_left != 0.0 or l.anchor_right != 0.0:
		l.anchor_left = 0.0
		l.anchor_right = 0.0
	l.offset_left = mid - w * 0.5
	l.offset_right = mid + w * 0.5


## Where the notes, warnings, spoken lines and Naresh's list go: from the view's real size, and clear of the phone, the
## gear lever's card, the card before a stopped car and each other. Every frame; what has not moved costs nothing.
func _lay_out() -> void:
	if size.x < 100.0:
		return                      # not laid out yet (SharpView.hold)
	var flat := low()
	var phone := phone_panel.left_edge()
	var cab := player.crane != null
	if flat:
		_hint.offset_left = -500
		_naresh_plan.visible = _naresh_plan.visible and not player.phone_open
	else:
		_hint.offset_left = -570
	_hint.visible = _hint.visible and not player.phone_open and not player.map_open       # they say their own keys, and lie over it
	# from the top: warning, then the note (the tall phone moves down under it by itself)
	var from := 16.0
	var to := size.x - 16.0
	if flat:
		to = minf(to, phone - 12.0)
		if _naresh_plan.visible:
			to = minf(to, _naresh_plan.position.x - 12.0)
		var frame := phone_panel.picture_frame()                  # the camera is up: over its picture
		if frame.size.x > 0.0:
			from = frame.position.x + 12.0
			to = frame.end.x - 12.0
	var top := 14.0 if flat else 130.0
	if flat and _role.text != "":
		top = 40.0
	if not Plant.on("hud_box"):
		_between(_warn, from, to, 1000.0)
		_warn.offset_top = top + (0.0 if flat else 2.0)
		_warn.offset_bottom = _warn.offset_top + 30.0
		if _warn.text != "" and _note.visible:
			top = _warn.position.y + _warn.size.y + 8.0
	var note_w := 660.0 if not flat else minf(900.0, to - from)
	_note_text.custom_minimum_size.x = note_w - 40.0
	_between(_note, from, to, note_w)
	_note.offset_top = top
	_note.offset_bottom = top                                      # as high as its words
	# from the bottom: what is said
	var gears := get_node_or_null("GearView") as Control
	from = gears.position.x + gears.size.x + 12.0 if gears != null and gears.visible else 16.0
	to = size.x - 16.0
	var foot := -118.0
	if cab and not Plant.on("harbour_hide_line"):
		foot = -6.0
	elif flat:
		foot = -10.0
		to = minf(to, phone - 12.0)
		if wave_card.visible:
			to = wave_card.position.x - 12.0
		elif _hint.visible and _hint.text != "":
			to = minf(to, size.x - 512.0)
		var frame := phone_panel.picture_frame()
		if frame.size.x > 0.0:
			from = frame.position.x + 12.0
			to = frame.end.x - 12.0
	elif wave_card.visible:
		foot = wave_card.position.y - 8.0 - size.y
	elif player.phone_open:
		foot = -8.0                                                  # under the phone
	_between(_speech, from, to, 760.0)
	_speech.offset_bottom = foot
	_speech.offset_top = foot - 54.0
	if _breath_box != null and _breath_box.visible:
		var y := size.y * 0.5 + 60.0
		if _line.visible and line_rect.has_area():
			y = maxf(y, line_rect.end.y + 8.0)
		_breath_box.position = Vector2(size.x * 0.5 - 160.0, y)


## Every "[E]  Something" line: white keys and words on a soft dark plate, wrapped between items.
func _draw_prompt() -> void:
	var cab := player.crane != null
	# beside a phone held up, and in a wide view no line right across it
	var free := minf(_line.size.x, phone_panel.left_edge())
	var most := minf(free - 40.0, 900.0)
	var rows: Array = []                       # each: [width, [[is key, text, width], ...]]
	var gap := WaveCard.text_w(" ", PROMPT_SIZE)
	for para: String in _prompt.text.split("\n", false):
		var row: Array = [0.0, []]
		for item: String in _rx_items.sub(para.replace(String.chr(0xA0), " ").strip_edges(), "\n", true).split("\n", false):
			var bits: Array = []
			var at := 0
			for m in _rx_key.search_all(item):
				bits.append_array(_words(item.substr(at, m.get_start() - at)))
				bits.append([true, m.get_string(1), WaveCard.cap_w(m.get_string(1), CAP)])
				at = m.get_end()
			bits.append_array(_words(item.substr(at)))
			var w := 0.0
			for b: Array in bits:
				w += float(b[2]) + gap
			if row[0] > 0.0 and float(row[0]) + 18.0 + w > most:
				rows.append(row)
				row = [0.0, []]
			elif row[0] > 0.0:
				row[0] += 18.0
				row[1].append([false, "", 18.0 - gap])
			for b: Array in bits:
				if float(row[0]) + float(b[2]) > most and row[0] > 0.0:
					rows.append(row)
					row = [0.0, []]
				row[0] += float(b[2]) + gap
				row[1].append(b)
		rows.append(row)
	line_rect = Rect2()
	if rows.is_empty():
		return
	var wide := 0.0
	for row: Array in rows:
		wide = maxf(wide, float(row[0]) - gap)
	var high := rows.size() * 34.0
	var bar := 12.0 if hold_shown != -1.0 else 0.0
	wide = maxf(wide, 180.0) if bar > 0.0 else wide
	var top := _line.size.y - 60.0 - high if cab else _line.size.y * 0.5 + 40.0
	if bubble.visible and not cab:
		top = maxf(top, bubble.plate().end.y + 44.0)      # under the thought and its puffs
	var mid := minf(_line.size.x * 0.5, free - 12.0 - (wide + 24.0) * 0.5)
	line_rect = Rect2(mid - wide * 0.5 - 12.0, top - 4.0, wide + 24.0, high + 8.0 + bar)
	_line.draw_style_box(WaveCard._box(WaveCard.PLATE, 9), line_rect)
	for k in rows.size():
		var x := mid - (float(rows[k][0]) - gap) * 0.5
		var y := top + 17.0 + k * 34.0
		for b: Array in rows[k][1]:
			if b[0]:
				WaveCard.cap(_line, Vector2(x, y), b[1], CAP)
			else:
				WaveCard.word(_line, Vector2(x, y), b[1], PROMPT_SIZE, Color.WHITE)
			x += float(b[2]) + gap
	if bar > 0.0:
		var track := Rect2(mid - wide * 0.5, top + high + 1.0, wide, 8.0)
		_line.draw_style_box(WaveCard._box(Color(1, 1, 1, 0.28), 4), track)
		var done := Rect2(track.position, Vector2(maxf(8.0, wide * hold_shown), 8.0))
		if hold_shown < 0.0:                   # no known end: a piece that runs along
			var run := fmod(Time.get_ticks_msec() / 1100.0, 1.0)
			done = Rect2(track.position + Vector2((wide - wide * 0.25) * run, 0), Vector2(wide * 0.25, 8.0))
		_line.draw_style_box(WaveCard._box(WaveCard.RED, 4), done)


func _words(t: String) -> Array:
	var out: Array = []
	for w: String in t.split(" ", false):
		out.append([false, w, WaveCard.text_w(w, PROMPT_SIZE)])
	return out


## How far the thing you hold the key on has come. A thing may say so itself: meta "progress_fn" (player) -> 0..1.
func _hold_amount() -> float:
	var t: Node = player.current_target if is_instance_valid(player.current_target) else null
	if t == null or player.dev == null or not player.dev.held(Hands.act_of(t, player.prompt_text.get_slice("]  ", 1))):
		return -1.0
	var text := player.prompt_text
	if not (t.has_meta("hold_fn") or text.contains("Hold to")):
		return -1.0
	if t.has_meta("progress_fn"):
		return clampf(float((t.get_meta("progress_fn") as Callable).call(player)), 0.0, 1.0)
	if t is Workable:
		return clampf((t as Workable).amount, 0.0, 1.0)
	var m := _rx_pct.search(text)
	if m != null:
		return clampf(m.get_string(1).to_float() / 100.0, 0.0, 1.0)
	if text.contains("on the back"):
		return clampf(camper.tyre_work / 2.0, 0.0, 1.0)
	if text.contains("the jack "):
		var up: float = camper.tyre.raised
		return clampf(up if text.contains("up") else 1.0 - up, 0.0, 1.0)
	m = _rx_of.search(text)
	if m != null and m.get_string(2).to_float() > 0.0:
		return clampf(m.get_string(1).to_float() / m.get_string(2).to_float(), 0.0, 1.0)
	return -2.0


## A note on screen. Plain text shows exactly as written; text starting
## with "<bb>" is formatted (bbcode: [s]crossed out[/s]).
func show_note(text: String, seconds: float) -> void:
	_note_text.text = text.substr(4) if text.begins_with("<bb>") else text.replace("[", "[lb]")
	_note.visible = true
	_note_time = seconds


func show_speech(who: String, text: String, seconds: float) -> void:
	speech_text = "%s: %s" % [who, text]
	_speech.text = speech_text
	_speech.visible = true
	_speech_t = seconds


## Hides the note if one is showing; true if it did.
func dismiss_note() -> bool:
	if not _note.visible:
		return false
	_note.visible = false
	_note_time = 0.0
	return true


## Nothing left on screen from before (a menu jump): the note and the speech line.
func clear_messages() -> void:
	dismiss_note()
	_speech.visible = false
	_speech_t = 0.0


func _step_text(row: Dictionary) -> String:
	if row.needs_target:
		return row.id.capitalize() + "  ·  choose target"
	match row.id:
		"go":
			var point: Vector3 = row.point
			var local := player.to_local(point)
			var side := "left" if local.x < 0 else "right"
			var ahead := "ahead" if local.z < 0 else "behind"
			var bearing := ahead if absf(local.x) < 0.5 else side if absf(local.z) < 0.5 else ahead + " " + side
			return "Go  ·  %d m %s" % [roundi(local.length()), bearing]
		"wait": return "Wait for signal"
		"let_go": return "Let go"
		_:
			if not is_instance_valid(row.target):
				return "Missing target"
			var w := row.target as Workable
			return w.verb.capitalize() + " " + w.label


func _plan_text() -> String:
	var nz := get_tree().get_first_node_in_group("naresh") as Naresh
	if nz == null or not nz.planning_enabled or player.dev == null:
		return ""
	var d := player.dev
	var toggle := d.glyph("headlights")
	if nz.plan_editor == -1:
		if not nz.training_orders:
			return "[%s] Plan for Naresh" % toggle if player.seat == null and player.crane == null else ""
		if player.crane != null:
			return "F6 Save   F7 Load"
		return "[%s] Plan for Naresh   F6 Save   F7 Load" % toggle if player.seat == null else ""
	var count := nz.plan_steps.size()
	var status := "%d/12 queued" % count
	if nz.plan_running:
		status = "Step %d/%d" % [nz.plan_index + 1, count]
	elif nz.plan_paused:
		status = "Paused" if nz.plan_blocked.is_empty() else "Blocked"
	var text := "Naresh  ·  P%d  ·  %s" % [nz.plan_editor + 1, status]
	if not nz.plan_blocked.is_empty():
		text += "\n" + nz.plan_blocked
	var focus := nz.plan_index if nz.plan_running else nz.plan_cursor
	var first := clampi(focus - 2, 0, maxi(count - 5, 0))
	for i in range(first, mini(first + 5, count)):
		var mark := "done" if i < nz.plan_index else ""
		if i == focus:
			mark = "replace >" if nz.plan_replace else ">"
		text += "\n%s %d. %s" % [mark, i + 1, _step_text(nz.plan_steps[i])]
	if nz.plan_menu >= 0:
		text += "\nEdit  ·  " + Naresh.PLAN_OPTIONS[nz.plan_menu]
	if player.seat != null:
		return text + "\nContinue on foot"
	if nz.plan_editor != player.index:
		return text + ("\n[%s] Withdraw request" if nz.plan_request >= 0 else "\n[%s] Request list") % toggle
	if nz.plan_request >= 0:
		text += "\n[%s] Hand over to P%d" % [toggle, nz.plan_request + 1]
	var signal_key := d.glyph("swap_seat")
	if player.crane != null and not nz.training_orders:
		return text + "\n[%s] %s   Edit on foot" % [signal_key, "Pause" if nz.plan_running else ("Resume" if nz.plan_paused else "Start")]
	var aim := d.glyph("command")
	if nz.plan_running:
		return text + "\n[%s] Pause" % signal_key
	if nz.plan_menu >= 0:
		return text + "\n[%s] Next   [%s] Choose   [%s] Back" % [aim, signal_key, d.glyph("recover")]
	var action := "Add" if focus == count else "Insert before %d" % (focus + 1)
	if focus < count and (nz.plan_replace or nz.plan_steps[focus].needs_target):
		action = "Replace %d" % (focus + 1)
	text += "\n[%s] %s   [%s] Edit" % [aim, action, d.glyph("recover")]
	if d.kind == InputDevice.Kind.KBM:
		text += "   ↑↓ Row"
	text += "\n[%s] %s" % [signal_key, "Resume" if nz.plan_paused else "Start"]
	if nz.plan_request == -1:
		text += "   [%s] %s" % [toggle, "Back" if nz.plan_replace else "Cancel"]
	return text


func _process(delta: float) -> void:
	if player == null:
		return
	var orders := _plan_text()
	if orders != _naresh_plan.text:
		_naresh_plan.text = orders
		_naresh_plan.size.y = 0
	_naresh_plan.visible = not orders.is_empty()
	if _note_time > 0.0:
		_note_time -= delta
		if _note_time <= 0.0:
			_note.visible = false
	if _speech_t > 0.0:
		_speech_t -= delta
		if _speech_t <= 0.0:
			_speech.visible = false
	if player.journal_open:
		_note.visible = false      # the journal has the reader's attention
	var st := get_tree().get_first_node_in_group("story") as Story
	if st != null:
		_objective.text = "> " + st.objective_text(player.index)
	_arrows.queue_redraw()
	_stars.amount = clampf(player.dazed_t / 0.5, 0.0, 1.0)
	_white.color = Color(player.fade_color.r, player.fade_color.g, player.fade_color.b, player.whiteout)
	_straw.visible = player.straw_t > 0.0
	if _straw.visible:
		(_straw.material as ShaderMaterial).set_shader_parameter("amount", clampf(player.straw_t / 1.5, 0.0, 1.0))
	_white.visible = player.whiteout > 0.001
	var mess := clampf((1.0 - player.slow()) / (1.0 - PlayerRig.SLIME_SLOW), 0.0, 1.0)
	_sludge.visible = mess > 0.001
	if _sludge.visible:
		(_sludge.material as ShaderMaterial).set_shader_parameter("amount", mess)
	binoculars.amount = clampf(player.zoom - 1.0, 0.0, 1.0)
	if binoculars.visible and player.dev != null:
		binoculars.show_level(player.zoom, player.dev.glyph("zoom_in"), player.dev.glyph("zoom_out"))
	box_view.amount = move_toward(box_view.amount, 1.0 if player.in_box else 0.0, get_process_delta_time() * 4.0)
	if _flash != null:
		_flash_t = maxf(0.0, _flash_t - delta)
		_flash.color.a = 0.95 * clampf(_flash_t / maxf(_flash_len, 0.01), 0.0, 1.0)
	if _cam_flash != null:
		_cam_flash_t = maxf(0.0, _cam_flash_t - delta)
		var ca := 0.92 * clampf(_cam_flash_t / maxf(_cam_flash_len, 0.01), 0.0, 1.0)
		_cam_flash.color.a = ca
		_cam_flash.visible = ca > 0.005
	if player.flash_dazzle_t > 0.001:
		if _flash_dazzle == null:
			_flash_dazzle = ColorRect.new()
			_flash_dazzle.name = "FlashDazzle"
			_flash_dazzle.set_anchors_preset(Control.PRESET_FULL_RECT)
			_flash_dazzle.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_flash_dazzle.color = Color(1.0, 0.99, 0.95, 0.0)
			add_child(_flash_dazzle)
		var da := 0.90 * clampf(player.flash_dazzle_t / maxf(player._flash_dazzle_len, 0.01), 0.0, 1.0)
		_flash_dazzle.color = Color(1.0, 0.99, 0.95, da)
		_flash_dazzle.visible = da > 0.005
	elif _flash_dazzle != null and _flash_dazzle.visible:
		_flash_dazzle.color.a = 0.0
		_flash_dazzle.visible = false
	var charger_aim: bool = player.current_target != null and is_instance_valid(player.current_target) and player.current_target.get_meta("phone_charger", false)
	_prompt.visible = (not player.phone_open or charger_aim) and not player.phone_charging and _prompt.text != ""
	wave_card.tick(delta)
	bubble.tick(delta)
	checklist.tick(delta, _note.visible and _note.get_rect().intersects(checklist.plate()))
	if wave_card.visible or player.wheel_open:
		_prompt.visible = false
	_hint.visible = not wave_card.visible
	hold_shown = _hold_amount() if _prompt.visible else -1.0
	_line.visible = _prompt.visible
	_line.queue_redraw()
	var phone_full := player.phone_open and (player.phone_mode != "messages" or player.phone_review_tex != null)
	_crosshair.visible = not phone_full and not player.map_open and not player.plan_open and not player.journal_open
	var seated := player.seat != null
	_update_hint(delta, seated)
	if seated:
		# speed, fuel, heat and coolant are dials on the dash (the user, 2026-12-23: nothing on the screen)
		_role.text = ""
		# #6 (agreed 2026-11-09, point 7): while a Problem is interested the heat
		# shows only on the dash needle and as steam from the grille
		var problem_on := camper.attack != null and camper.attack.interested() and not Plant.on("hud_heat")
		var w := ""
		if camper.start_fail_t > 0.0:
			w = camper.start_fail
		elif camper.coolant_leak:
			w = "STEAM! The coolant hose has split - %d C" % int(camper.temp)
		elif camper.temp > Camper.TEMP_WARN and not problem_on:
			w = "ENGINE HOT - ease off or stop"
		_warn.text = w
	elif player.crane != null and not Plant.on("crane_foot_hud"):
		_warn.text = ""
		_role.text = ""
	else:
		_warn.text = ""
		_role.text = ""
	if player.dev and not player.dev.active and not player.dev.kept.is_empty():
		_role.text += "HOLDING %s (TAB back to let go)" % player.dev.kept_text()
	# solo, one view at a time: the one you play says what the other's keeping held
	for n in get_tree().get_nodes_in_group("player"):
		var o := n as PlayerRig
		if o != player and o.dev and not o.dev.active and not o.dev.kept.is_empty():
			_role.text += ("  ·  " if _role.text != "" else "") + "P%d is holding %s" % [o.index + 1, o.dev.kept_text()]
	_lay_out()


## A tag that is off screen (or behind you) gets an arrow at the edge of
## the view, in its owner's colour, pointing the way to turn.
func _draw_tag_arrows() -> void:
	tag_arrow_at.clear()
	var cam := player.cam
	if cam == null or player.map_open:
		return
	var size := _arrows.size
	var centre := size * 0.5
	var screen := Rect2(Vector2.ZERO, size).grow(-24.0)
	for i in 2:
		var m := TagMarker.of(i)
		if m == null:
			continue
		var pos := m.global_position
		var behind := cam.is_position_behind(pos)
		var sp := cam.unproject_position(pos)
		if not behind and screen.has_point(sp):
			continue
		var dir := sp - centre
		if behind:
			dir = -dir
		if dir.length() < 1.0:
			dir = Vector2(0, 1)
		var half := centre - Vector2(44, 44)
		var k := INF
		if absf(dir.x) > 0.001:
			k = half.x / absf(dir.x)
		if absf(dir.y) > 0.001:
			k = minf(k, half.y / absf(dir.y))
		var at := centre + dir * k
		var f := dir.normalized()
		var side := Vector2(-f.y, f.x)
		var col := m.color
		col.a = clampf(m.time_left() / TagMarker.FADE, 0.0, 1.0)
		var tri := PackedVector2Array([at + f * 18.0, at - f * 12.0 + side * 14.0, at - f * 12.0 - side * 14.0])
		_arrows.draw_colored_polygon(tri, Color(0, 0, 0, col.a * 0.6))
		var inner := PackedVector2Array([at + f * 13.0, at - f * 9.0 + side * 10.0, at - f * 9.0 - side * 10.0])
		_arrows.draw_colored_polygon(inner, col)
		tag_arrow_at[i] = at


func _update_hint(delta: float, seated: bool) -> void:
	if player.crane != null and not Plant.on("crane_foot_hud"):
		_hint.text = ""
		return
	var ctx := "foot"
	if seated:
		ctx = player.seat_role
	_hint_age[ctx] = _hint_age[ctx] + delta
	var d := player.dev
	var text := ""
	if _hint_age[ctx] < HINT_SECONDS and d != null and not seated:     # nothing on the screen in the van
		if d.kind == InputDevice.Kind.PAD:
			match ctx:
				"foot": text = "Stick move · Right stick look · L3 sprint · A jump · B crouch (+LT peek) · D-Left torch · X use · Y get in / out · LB drop · RB throw · RT tag · L3 whistle · D-Down map"
				"driver": text = "RT go · LT brake/reverse · Stick steer"
				_: text = "Right stick look around · RT tag"
		else:
			match ctx:
				"foot": text = "WASD move · Mouse look · Shift sprint · Space jump · Ctrl crouch (+RMB peek) · E use · F get in / out · X drop · LMB throw · L torch · Q whistle · M map"
				"driver": text = "W go · S brake/reverse · A/D steer"
				_: text = "Mouse look around · Middle mouse tag"
	if text != "" and player.has_binoculars and ctx != "driver":
		text += " · %s binoculars" % d.glyph("zoom")
	if text != "" and ctx != "driver" and get_tree().get_first_node_in_group("naresh") != null:
		text += " · %s (hold) Naresh" % d.glyph("command")
	_hint.text = text


## #6 S2: boiling steam in your face, a white screen fading over `seconds`.
var _flash: ColorRect
var _flash_t := 0.0
var _flash_len := 1.0
func steam_flash(seconds: float) -> void:
	if _flash == null:
		_flash = ColorRect.new()
		_flash.name = "SteamFlash"
		_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
		_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_flash.color = Color(1, 1, 1, 0)
		add_child(_flash)
	_flash_t = seconds
	_flash_len = seconds


## #8 Job 2: brief white camera shutter flash pulse fading over `seconds`.
var _cam_flash: ColorRect
var _cam_flash_t := 0.0
var _cam_flash_len := 0.22
## #8 Job 3: partner camera flash dazzle overlay (fades from 0.90 to 0.0 over 2.0 s).
var _flash_dazzle: ColorRect
func camera_flash(seconds := 0.22) -> void:
	if _cam_flash == null:
		_cam_flash = ColorRect.new()
		_cam_flash.name = "CameraFlash"
		_cam_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
		_cam_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cam_flash.color = Color(1.0, 0.99, 0.96, 0.0)
		add_child(_cam_flash)
	_cam_flash.visible = true
	_cam_flash_t = seconds
	_cam_flash_len = seconds


## #6 S3: the hold-your-breath bar under the middle of the view.
var _breath_box: VBoxContainer
var _breath_lbl: Label
var _breath_fill: ColorRect
func set_breath(on: bool, level: float, text: String) -> void:
	if _breath_box == null:
		if not on:
			return
		_breath_box = VBoxContainer.new()
		_breath_box.name = "Breath"
		_breath_box.set_anchors_preset(Control.PRESET_CENTER)
		_breath_box.position = Vector2(-160, 60)
		_breath_box.custom_minimum_size = Vector2(320, 0)
		_breath_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_breath_box)
		_breath_lbl = _label(18, Color(1, 1, 1, 0.95))
		_breath_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_breath_box.add_child(_breath_lbl)
		var back := ColorRect.new()
		back.color = Color(0, 0, 0, 0.5)
		back.custom_minimum_size = Vector2(320, 10)
		_breath_box.add_child(back)
		_breath_fill = ColorRect.new()
		_breath_fill.color = Color(0.75, 0.88, 1.0)
		_breath_fill.set_anchors_preset(Control.PRESET_LEFT_WIDE)
		back.add_child(_breath_fill)
	_breath_box.visible = on
	_breath_lbl.text = text
	_breath_fill.anchor_right = clampf(level, 0.0, 1.0)
	_breath_fill.offset_right = 0


## The breath bar's text, or "" when it's not up (tests read it).
func breath_text() -> String:
	return _breath_lbl.text if _breath_box != null and _breath_box.visible else ""


## Sludge round the edges of a covered player's view: brown, thicker at the
## top, with drips running down (the water works' grey tank).
## Straw stuck on the view: short slanted yellow blades, thickest at the edges.
const STRAW_SHADER := """
shader_type canvas_item;
uniform float amount = 1.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
void fragment() {
	vec2 uv = UV;
	float edge = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
	vec2 g = uv * vec2(14.0, 9.0);
	vec2 id = floor(g);
	vec2 f = fract(g) - 0.5;
	float ang = hash(id) * 3.14159;
	vec2 dir = vec2(cos(ang), sin(ang));
	float along = dot(f, dir);
	float across = abs(dot(f, vec2(-dir.y, dir.x)));
	float blade = step(abs(along), 0.42) * smoothstep(0.05, 0.02, across);
	float keep = step(0.35 + edge * 2.2, hash(id + 5.0));
	float a = blade * keep * amount;
	COLOR = vec4(mix(vec3(0.86, 0.72, 0.36), vec3(0.62, 0.48, 0.22), hash(id + 9.0)), a);
}
"""


const SLUDGE_SHADER := """
shader_type canvas_item;
uniform float amount = 1.0;
float hash(float x) { return fract(sin(x * 91.7) * 43758.5); }
void fragment() {
	vec2 uv = UV;
	float edge = min(min(uv.x, 1.0 - uv.x), min(uv.y * 0.6, 1.0 - uv.y));
	float col = floor(uv.x * 38.0);
	float len = 0.12 + 0.35 * hash(col);
	float speed = 0.04 + 0.08 * hash(col + 3.0);
	float drip_y = mod(TIME * speed + hash(col + 7.0), 1.0) * len + 0.05;
	float in_col = smoothstep(0.5, 0.2, abs(fract(uv.x * 38.0) - 0.5));
	float drip = in_col * smoothstep(drip_y, drip_y - 0.04, uv.y) * step(0.45, hash(col + 11.0));
	float rim = smoothstep(0.16, 0.0, edge);
	float a = clamp(rim + drip, 0.0, 1.0) * 0.85 * amount;
	COLOR = vec4(0.30, 0.24, 0.16, a);
}
"""

