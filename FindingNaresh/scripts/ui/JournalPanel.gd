class_name JournalPanel
extends Control

## The van's travel journal, as seen by one player: an open book, two white pages on a black cover.
## Page 0: the Memory Roses you have, and the three entries. Writing one saves the journey and costs a rose;
## the cost is shown before anything is spent. Page 1: Naresh's notes, two to a spread.
## Red is only the one thing to act on: the chosen entry, or why it can't be written.

const Card := preload("res://scripts/ui/WaveCard.gd")      ## its key caps
const START := preload("res://scripts/core/Start.gd")
const W := 880.0                       ## the book at size 1; _k fits it to the player's view
const RED := Color(0.86, 0.08, 0.08)
const COVER := Color(0.05, 0.05, 0.055)
const PAPER := Color(0.965, 0.965, 0.965)
const INK := Color(0.08, 0.08, 0.08)
const SOFT := Color(0.32, 0.32, 0.32)
const LINE := Color(0.78, 0.78, 0.78)
const EDGE := 14.0                     ## black cover round the pages
const FOOT := 50.0                     ## the cover under them, with the keys
const PAD := 32.0

var player: PlayerRig
var leaf := 0                          ## which two notes are open
var _k := 1.0
var _h := 500.0
var _text: Label                       ## the words on the open pages, never drawn (tests read them)
## Read from disk when the journal opens: {} for an empty entry, else place, objective, when.
var _slots: Array[Dictionary] = []
var _sig := []
var _last_page := 0
var _font: Font
var _bold: Font


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = START.face(400)
	_bold = START.face(700)
	_text = Label.new()
	_text.visible = false
	add_child(_text)
	visible = false


func _story() -> Story:
	return get_tree().get_first_node_in_group("story") as Story


func _spreads() -> int:
	var st := _story()
	return maxi(1, ceili((st.notes.size() if st else 0) / 2.0))


## The notes' own keys: W / S (pad: D-Up / D-Down) leaf back and on.
func _physics_process(_delta: float) -> void:
	if player == null or player.dev == null or not player.journal_open or player.journal_page != 1 or _last_page != 1:
		return
	var d := player.dev
	var keys := d.kind == InputDevice.Kind.KBM
	var go := int(d.just_pressed("menu_down") or (keys and d.just_pressed("back"))) \
		- int(d.just_pressed("menu_up") or (keys and d.just_pressed("fwd")))
	var to := clampi(leaf + go, 0, _spreads() - 1)
	if to != leaf:
		leaf = to
		Sfx.play3d("page", player.head.global_position, -8.0)


func _process(_delta: float) -> void:
	if player == null:
		return
	var opening := player.journal_open and not visible
	if visible != player.journal_open:
		visible = player.journal_open
	if not visible:
		_last_page = 0
		return
	if opening or _slots.size() != SaveGame.SLOTS:
		_slots.clear()
		for i in SaveGame.SLOTS:
			var m := SaveGame.meta(i).duplicate()
			if not m.is_empty():
				m["when"] = SaveGame.when(i)
			_slots.append(m)
	if player.journal_page != _last_page:
		_last_page = player.journal_page
		leaf = _spreads() - 1             # opens at the newest
	var st := _story()
	var now := [size, player.journal_page, player.journal_sel, player.journal_confirm, player.journal_note, leaf, _roses(),
		st.petals() if st else 0, st.notes.size() if st else 0, player.dev.kind if player.dev else -1]
	if opening or now != _sig:
		_sig = now
		_text.text = _words()
		queue_redraw()


func _roses() -> int:
	var st := _story()
	return st.roses() if st else 0


func _ask() -> String:
	return "This uses 1 of your %d Memory Rose%s." % [_roses(), "" if _roses() == 1 else "s"]


## Why nothing can be written, "" when it can.
func _why_not() -> String:
	if player.journal_note != "":
		return player.journal_note
	return "You have no Memory Rose. Three petals make one." if _roses() < 1 else ""


func _shown() -> Array:
	var st := _story()
	return st.notes.slice(leaf * 2, leaf * 2 + 2) if st else []


func _words() -> String:
	var out := PackedStringArray()
	if player.journal_page == 1:
		out.append("NARESH'S NOTES")
		for n: Dictionary in _shown():
			out.append(n["text"])
	else:
		out.append("TRAVEL JOURNAL")
		for i in _slots.size():
			out.append("%d %s" % [i + 1, _slots[i].get("place", "Empty")])
		out.append(_ask() if player.journal_confirm else _why_not())
	return "\n".join(out)


# --- drawing: everything in book units, times _k

func _draw() -> void:
	if player == null or player.dev == null or _slots.is_empty():
		return
	_k = minf(minf(size.x / (W + 16.0), size.y / 516.0), 1.5)
	_h = clampf(size.y / _k - 16.0, 500.0, 560.0)
	draw_set_transform((size - Vector2(W, _h) * _k) * 0.5)
	_rect(Rect2(0, 0, W, _h), COVER, 10)
	var half := W * 0.5
	var ph := _h - EDGE - FOOT
	for x: float in [EDGE, half]:
		_rect(Rect2(x, EDGE, half - EDGE, ph), PAPER, 3)
	# the fold: the paper bends down into it
	for i in 7:
		_rect(Rect2(half - 14.0 + i * 2.0, EDGE, 28.0 - i * 4.0, ph), Color(0, 0, 0, 0.03))
	_rect(Rect2(half - 0.75, EDGE, 1.5, ph), Color(0.55, 0.55, 0.55))
	if player.journal_page == 1:
		_notes()
	else:
		_roses_page(EDGE + PAD)
		_entries(half + PAD - 6.0)
	_foot()


func _head(x: float, t: String) -> void:
	_say(Vector2(x, EDGE + 34), t, 25, INK, true)
	_rect(Rect2(x, EDGE + 58, _page_w(), 1.5), INK)


func _page_w() -> float:
	return W * 0.5 - EDGE - PAD * 2.0 + 6.0


func _roses_page(x: float) -> void:
	_head(x, "Travel journal")
	var st := _story()
	var n := _roses()
	var petals := st.petals() if st else 0
	var step := (_h - 500.0) * 0.4
	var y := EDGE + 124.0 + step * 0.5
	_rose(Vector2(x + 48, y), 3 if n > 0 else 0)
	_say(Vector2(x + 116, y - 14), str(n), 44, INK, true)
	_say(Vector2(x + 116, y + 24), "Memory Rose" if n == 1 else "Memory Roses", 20, SOFT)
	y += 122.0 + step
	_rose(Vector2(x + 48, y), petals)
	_say(Vector2(x + 116, y - 14), "%d of 3" % petals, 34, INK, true)
	_say(Vector2(x + 116, y + 24), "petals for the next rose", 20, SOFT)
	y += 76.0 + step
	var why := _why_not()
	_para(Vector2(x, y), why if why != "" else "Writing an entry uses one rose. The game never saves by itself.", 21,
		RED if why != "" else INK, why != "", 3)


## Three petals round a heart; the ones you have are black.
func _rose(c: Vector2, have: int) -> void:
	for i in 3:
		var a := -PI * 0.5 + TAU * i / 3.0
		var to := Vector2.from_angle(a)
		var side := to.orthogonal()
		var pts := PackedVector2Array()
		for s in 25:
			var t := TAU * s / 24.0
			# a drop: narrow at the heart, round outside
			var along := 27.0 - 19.0 * cos(t)
			pts.append((c + to * along + side * sin(t) * 19.0 * (0.62 + 0.38 * (along - 8.0) / 38.0)) * _k)
		if i < have:
			draw_colored_polygon(pts.slice(0, 24), INK)
		draw_polyline(pts, INK if i < have else Color(0.55, 0.55, 0.55), 2.0 * _k, true)


func _entries(x: float) -> void:
	_head(x, "Entries")
	var w := _page_w()
	var top := EDGE + 72.0
	var each := (_h - FOOT - top - 14.0) / SaveGame.SLOTS
	var can := _why_not() == ""
	for i in _slots.size():
		var m := _slots[i]
		var on := i == player.journal_sel
		var r := Rect2(x - 12, top + each * i, w + 24, each - 8.0)
		var ink := INK
		var soft := SOFT
		if on and can:
			_rect(r, RED, 6)
			ink = Color.WHITE
			soft = Color.WHITE
		elif on:
			_frame(r, INK, 6)
		elif i > 0 and i - 1 != player.journal_sel:
			_rect(Rect2(x, r.position.y - 4.75, w, 1.5), LINE)
		var y := r.get_center().y
		_say(Vector2(x + 2, y), str(i + 1), 34, ink, true)
		var tx := x + 42.0
		var tw := w - 42.0
		if on and can and player.journal_confirm:
			_say(Vector2(tx, y - 30), "Write here?" if m.is_empty() else "Write over this entry?", 24, ink, true, tw)
			_say(Vector2(tx, y - 1), _ask(), 19, ink, false, tw)
			var g := player.dev.glyph("menu_ok")
			var cw := Card.cap(self, Vector2(tx, y + 31) * _k, g, 28.0 * _k)
			_say(Vector2(tx + cw / _k + 9.0, y + 31), "Yes, write", 20, ink, true)
		elif m.is_empty():
			_say(Vector2(tx, y), "Empty", 22, soft, false, tw)
		else:
			_say(Vector2(tx, y - 27), String(m["place"]), 24, ink, true, tw)
			_say(Vector2(tx, y + 2), String(m["when"]), 19, ink, false, tw)
			_say(Vector2(tx, y + 28), String(m["objective"]), 19, soft, false, tw)


func _notes() -> void:
	var st := _story()
	var all := st.notes.size() if st else 0
	var shown := _shown()
	var xs := [EDGE + PAD, W * 0.5 + PAD - 6.0]
	_head(xs[0], "Naresh's notes")
	if shown.is_empty():
		_para(Vector2(xs[0], EDGE + 92), "None found yet.", 22, SOFT)
	for i in shown.size():
		var x: float = xs[i]
		var top := EDGE + 80.0
		var room := _h - FOOT - 46.0 - top
		var t := String(shown[i]["text"])
		var sz := 24
		while sz > 19 and _para_h(t, sz) > room:
			sz -= 1
		_para(Vector2(x, top), t, sz, INK, false, int(room / _line_h(sz)))
		var no := "%d of %d" % [leaf * 2 + i + 1, all]
		_say(Vector2(x + _page_w() - _w(no, 19), _h - FOOT - 24), no, 19, SOFT)


func _foot() -> void:
	var d := player.dev
	var keys := d.kind == InputDevice.Kind.KBM
	var updown := ["W", "S"] if keys else ["D-Up", "D-Down"]
	var flip := ["A", "D"] if keys else ["D-Left"]
	var row := []
	if player.journal_page == 1:
		if _spreads() > 1:
			row.append([updown, "Turn page"])
		row.append([flip, "Travel journal"])
	else:
		row.append([updown, "Choose"])
		if _roses() > 0 and not player.journal_confirm:
			row.append([[d.glyph("menu_ok")], "Write"])
		row.append([flip, "Naresh's notes"])
	row.append([[d.glyph("journal")], "Close"])
	const CAP := 29.0
	var wide := 0.0
	for it: Array in row:
		for g: String in it[0]:
			wide += Card.cap_w(g, CAP * _k) / _k + 4.0
		wide += _w(it[1], 19) + 5.0
	var gap := minf(34.0, (W - EDGE * 2.0 - wide) / maxf(1.0, row.size() - 1.0))
	var x := (W - wide - gap * (row.size() - 1)) * 0.5
	var y := _h - FOOT * 0.5
	for it: Array in row:
		for g: String in it[0]:
			x += Card.cap(self, Vector2(x, y) * _k, g, CAP * _k) / _k + 4.0
		_say(Vector2(x + 5.0, y), it[1], 19, Color.WHITE)
		x += _w(it[1], 19) + 5.0 + gap


func _rect(r: Rect2, col: Color, round_ := 0) -> void:
	draw_style_box(Card._box(col, int(round_ * _k)), Rect2(r.position * _k, r.size * _k))


func _frame(r: Rect2, col: Color, round_: int) -> void:
	var b: StyleBoxFlat = Card._box(PAPER, int(round_ * _k))
	b.border_color = col
	b.set_border_width_all(maxi(2, int(2.0 * _k)))
	draw_style_box(b, Rect2(r.position * _k, r.size * _k))


func _px(sz: float) -> int:
	return roundi(sz * _k)


func _w(t: String, sz: float, bold := false) -> float:
	return (_bold if bold else _font).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, _px(sz)).x / _k


## One line, its middle at `at.y`; too long for `most` ends in "...".
func _say(at: Vector2, t: String, sz: float, col: Color, bold := false, most := -1.0) -> void:
	var f := _bold if bold else _font
	if most > 0.0 and _w(t, sz, bold) > most:
		while t != "" and _w(t + "...", sz, bold) > most:
			t = t.left(-1)
		t = t.strip_edges() + "..."
	var p := _px(sz)
	draw_string(f, at * _k + Vector2(0, (f.get_ascent(p) - f.get_descent(p)) * 0.5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, p, col)


func _line_h(sz: float) -> float:
	return _font.get_height(_px(sz)) / _k


func _para_h(t: String, sz: float) -> float:
	return _font.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, _page_w() * _k, _px(sz)).y / _k


## A paragraph over the page's width, its top at `at.y`.
func _para(at: Vector2, t: String, sz: float, col: Color, bold := false, lines := -1) -> void:
	var f := _bold if bold else _font
	draw_multiline_string(f, at * _k + Vector2(0, f.get_ascent(_px(sz))), t, HORIZONTAL_ALIGNMENT_LEFT, _page_w() * _k, _px(sz), lines, col)
