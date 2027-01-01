class_name MenuScreen
extends Control

## Every menu screen (the user, 2026-12-23: "a fully professional menu"):
## title, load, settings, controls, pause and the quit question. It only
## draws what Boot holds (`menu`, `menu_sel`, the rows) and says which entry
## is under the mouse; Boot does the rest. On the title the live game stands
## behind it. Black, white, and red only on the entry you are on.

const START := preload("res://scripts/core/Start.gd")      ## the loading page: the title's words are its words
const RED := Color(0.86, 0.12, 0.16)
const INK := Color(0.045, 0.045, 0.055, 0.86)
const PALE := Color(0.96, 0.96, 0.97)
const SOFT := Color(0.74, 0.75, 0.78)
const FAINT := Color(0.56, 0.57, 0.61)

var boot: Node
var _panel: ColorRect
var _dim: ColorRect
var _page: Control
var _rows: Array[Rect2] = []
var _top := 0                      ## first entry shown of a list too long for the screen
var _fit := 99                     ## how many of them the screen holds
var list: MenuRows = null          ## the rows of a page with values, only while one is up
var tab := 0                       ## the Controls page: 0 on foot, 1 in the van
var _tabs: Array[Rect2] = []
var _scroll := 0.0
var _scrolled := ""                ## the page _scroll belongs to
var _was_sel := -1
var _font: SystemFont
var _bold: SystemFont


func _init(b: Node) -> void:
	boot = b
	name = "Overlay"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = START.face(400)
	_bold = START.face(700)


## The dark strip behind the entries, 0..1: it comes with the game behind it, not before.
func show_panel(k: float) -> void:
	if _panel != null:
		_panel.modulate.a = k


## Everything on the title but the game's three lines, 0..1: the entries come after the game is seen.
const WORDS := 3                   ## START.words, the first things on the page
var _rest_k := 1.0

func show_rest(k: float) -> void:
	_rest_k = k
	if _page == null or String(boot.menu) != "title":
		return
	for i in range(WORDS, _page.get_child_count()):
		(_page.get_child(i) as CanvasItem).modulate.a = k


func _ready() -> void:
	_dim =ColorRect.new()
	_dim.color = Color(0.02, 0.02, 0.03, 0.45)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_panel = ColorRect.new()
	_panel.color = INK
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	get_viewport().size_changed.connect(func(): refresh())


## The mouse wheel: it moves what is too long for the page, never a value and never the choice on a short page.
func scroll_by(notches: int, at: Vector2) -> void:
	if list != null:
		_scroll = clampf(list.scroll + notches * MenuRows.NOTCH, 0.0, list.most())
		_was_sel = boot.menu_sel
		refresh()
		var under := entry_at(at)          # what is under the mouse now is the chosen one, as when it moves
		if under >= 0:
			point_at(under)
	elif boot._menu_items().size() > _fit:
		_top = clampi(_top + notches, 0, boot._menu_items().size() - _fit)
		boot.menu_sel = clampi(boot.menu_sel, _top, _top + _fit - 1)
		refresh()


## The mouse chose this one: the list stays where it is.
func point_at(i: int) -> void:
	boot.menu_sel = i
	_was_sel = i
	refresh()


## By keys: the chosen row comes into view first.
func reveal() -> void:
	_was_sel = -1


func drag_bar(y: float) -> void:
	list.bar_to(y)
	_scroll = list.scroll
	refresh()


func tab_at(p: Vector2) -> int:
	for i in _tabs.size():
		if _tabs[i].has_point(p):
			return i
	return -1


func turn_tab(to: int) -> void:
	tab = clampi(to, 0, 1)
	refresh()


## Which entry is under a point of the screen, or -1.
func entry_at(p: Vector2) -> int:
	for i in _rows.size():
		if _rows[i].has_point(p):
			return i
	return -1


func refresh() -> void:
	if _panel == null:
		return
	if _page != null:
		remove_child(_page)
		_page.queue_free()
	_page = Control.new()
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page)
	_rows.clear()
	_tabs.clear()
	list = null
	_fit = 99
	var h := get_viewport_rect().size.y
	# in Settings the game beside the page stays undimmed: every change is seen as it is made
	_dim.visible = (boot.started or boot.menu == "lobby") and not boot.menu in ["settings", "wheel", "wheel_setup"]
	var wide := 560.0
	match String(boot.menu):
		"title": _title()
		"pause":
			var what: String = boot.pause_note if boot.pause_note != "" else _saving()
			_list("Paused", "" if what == "" else what, _have if boot.pause_note == "" and _counts() else Callable())
		"load":
			wide = 760.0
			_load()
		"settings":
			wide = VALUES_W
			_settings()
		"wheel":
			wide = get_viewport_rect().size.x if boot.settings.wheel.is_set_up() and boot.settings.wheel.present() else VALUES_W
			_wheel()
		"wheel_setup":
			wide = 800.0
			_wheel_setup()
		"sides":
			wide = get_viewport_rect().size.x
			_sides()
		"controls":
			wide = get_viewport_rect().size.x
			_controls()
		"online":
			_list("Play online", ("Steam: signed in as %s." % SteamLink.my_name()) if SteamLink.ok else "Steam: %s." % SteamLink.why)
		"together":
			_choices("Play together", "", ["Two players on this PC, one screen shared.", "Each player on their own PC, through Steam."])
		"local":
			var pads: int = boot._pads().size()
			_list("Local co-op", "No controller found. Plug one in to play at the same time, or share the keyboard: TAB swaps between the two of you." if pads == 0
				else "Two players on this PC, one screen shared. Next you choose who plays with what.")
		"steam_friends":
			_list("Join a friend", "Pick the friend who is hosting." if boot.steam_friends.size() > 0 else "No Steam friend is hosting right now. They appear here by themselves.")
		"steam_invite":
			_list("Invite a friend", "The invite arrives in their Steam chat." if boot.steam_friends.size() > 0 else "Your Steam friends list is empty.")
		"lobby": _lobby()
		"loading":
			_text("Loading...", Vector2(72, 150), 44, PALE, true)
			_text(boot.loading_note, Vector2(74, 215), 19, SOFT, false, 430.0)
		"menu_confirm": _list("Back to the main menu without saving?", _lost())
		"skip": _list("Skip to", "A new game, straight to this moment.")
		"quit_confirm": _list("Quit without saving?", _lost())
		"fresh_confirm": _list("Leave your game behind?", "Your journal entries stay.")
	if list == null:
		_scrolled = ""
	_panel.color = Color(INK, 0.95) if list != null or boot.menu == "controls" else INK      # small words: little may show through
	_panel.position = Vector2.ZERO
	_panel.size = Vector2(wide, h)
	show_rest(_rest_k)


func _text(t: String, at: Vector2, size: int, col := PALE, bold := false, width := 0.0, right := false) -> Label:
	var l := Label.new()
	l.text = t
	l.position = at
	l.add_theme_font_override("font", _bold if bold else _font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(l)
	if width > 0.0:                      # after it is in the tree: before that a label keeps its unwrapped width
		if right:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		else:
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = width
		l.size = Vector2(width, 0)
	return l


func _rect(r: Rect2, col: Color) -> void:
	var c := ColorRect.new()
	c.position = r.position
	c.size = r.size
	c.color = col
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(c)


## Big entries, one under the other. Returns the y after the last.
func _entries(items: Array, y: float, off: Array = []) -> float:
	# a long friend list scrolls: only the entries that fit, the chosen one always among them
	var fit := maxi(1, int((get_viewport_rect().size.y - 90.0 - y) / 54.0))
	_fit = fit
	_top = clampi(_top, maxi(0, boot.menu_sel - fit + 1), maxi(0, boot.menu_sel))
	_top = mini(_top, maxi(0, items.size() - fit))
	for i in items.size():
		if i < _top or i >= _top + fit:
			_rows.append(Rect2())
			continue
		var sel: bool = i == boot.menu_sel
		var r := Rect2(72, y, 440, 52)
		if sel:
			_rect(Rect2(72, y + 11, 5, 30), RED)
		var col := PALE if sel else SOFT
		if i in off:
			col = Color(FAINT, 0.6)
		_text(String(items[i]), Vector2(96, y + 6), 30, col, sel)
		_rows.append(r)
		y += 54.0
	return y


func _foot(t: String) -> void:
	_text(t, Vector2(72, get_viewport_rect().size.y - 62.0), 16, FAINT)


func _title() -> void:
	var h := get_viewport_rect().size.y
	START.words(_page)
	_entries(boot._menu_items(), 350)
	# who plays with what
	_text("Player 1", Vector2(74, h - 160), 17, FAINT)
	_text(_plays_with(0), Vector2(168, h - 160), 17, PALE)
	_text("Player 2", Vector2(74, h - 132), 17, FAINT)
	_text(_plays_with(1), Vector2(168, h - 132), 17, PALE)
	_foot("Up / Down  choose      Enter / A  select")


func _plays_with(i: int) -> String:
	if boot.devices.size() < 2 or (boot.keyboard_shared() and i != boot.kbm_owner):
		return "TAB swaps to them" + ("" if boot.settings.controls == 3 else ". Or plug in a controller")
	return "Controller" if i < boot.devices.size() and boot.devices[i].kind == InputDevice.Kind.PAD else "Keyboard and mouse"


## Who plays which half with what (core/SidePick.gd): the two halves, and between them the devices nobody took yet.
func _sides() -> void:
	var s: SidePick = boot.sides
	if s == null:
		return
	var scr := get_viewport_rect().size
	_text("Who plays with what?", Vector2(72, 56), 44, PALE, true)
	# one view above the other: as it is now, or, with one view up (before a game, one keyboard), as it will be
	var over: bool = (boot.layout if boot.layout != Boot.Layout.SOLO else boot._split_layout()) == Boot.Layout.STACKED
	var halves := ["top half", "bottom half"] if over else ["left half", "right half"]
	_text("Press left or right on your own keyboard or controller. " + ("Left is Player 1, the top half. Right is Player 2, the bottom half." if over
		else "The left half is Player 1, the right half Player 2."),
		Vector2(74, 120), 24, SOFT, false, scr.x - 148.0)
	var wheel: bool = boot.settings.wheel.is_set_up() and boot.settings.wheel.present()
	var top := 206.0
	var tall := scr.y - top - 250.0
	var wide := (scr.x - 144.0) * 0.34
	for i in 2:
		var r := Rect2(72.0 if i == 0 else scr.x - 72.0 - wide, top, wide, tall)
		var who := s.on(i)
		var ok := s.is_ready(i)
		_rect(r, PALE if ok else Color(1, 1, 1, 0.13 if who != SidePick.NONE else 0.05))
		var ink := Color(0.05, 0.05, 0.06) if ok else PALE
		var soft := Color(0.25, 0.25, 0.28) if ok else SOFT
		_mid("Player %d" % (i + 1), r.position + Vector2(0, 26), wide, 40, ink, true)
		_mid(["Top half", "Bottom half"][i] if over else ["Left half", "Right half"][i], r.position + Vector2(0, 80), wide, 22, soft)
		_mid("Nobody yet" if who == SidePick.NONE else _device_name(who), r.position + Vector2(0, tall * 0.5 - 22.0), wide, 32,
			Color(FAINT, 0.9) if who == SidePick.NONE else ink, who != SidePick.NONE)
		if wheel and s.wheel_side == i and (s.wheel_with == who or s.wheel_with == SidePick.NONE):
			_mid("+ racing wheel", r.position + Vector2(0, tall * 0.5 + 24.0), wide, 24, soft)
		if who != SidePick.NONE:
			_mid("Ready" if ok else "%s = ready" % _ok_key(who), r.position + Vector2(0, tall - 62.0), wide, 28, ink if ok else soft, ok)
		_rows.append(r)
	# the ones in the middle
	var x := 72.0 + wide
	var gap := scr.x - 144.0 - wide * 2.0
	var y := top + 26.0
	for d in s.there:
		if s.side.has(d):
			continue
		_mid("<   %s   >" % _device_name(d), Vector2(x, y), gap, 26, PALE, true)
		var under := ""
		if s.usual(d) >= 0:
			under = "%s = %s" % [_ok_key(d), halves[s.usual(d)]]
		if wheel and s.wheel_with == d:
			under = "+ racing wheel" + ("" if under == "" else "      " + under)
		_mid(under, Vector2(x, y + 36.0), gap, 20, SOFT)
		y += 92.0
	if wheel and s.wheel_side < 0:
		_mid("Racing wheel: nobody's", Vector2(x, y), gap, 22, FAINT)
	# the one thing to do now
	y = top + tall + 26.0
	_rect(Rect2(72, y + 4, 6, 34), RED)
	_text(_sides_next(s), Vector2(96, y), 28, PALE, true, scr.x - 170.0)
	if wheel:
		_text("Racing wheel: turn it left or right to give it to that player. A button on it: the next one, or nobody. It only drives, so its player also needs a keyboard or controller.",
			Vector2(96, y + 82.0), 20, SOFT, false, scr.x - 170.0)
	elif not boot._wheel_ids().is_empty() and not boot.settings.wheel.is_set_up():
		_text("There is a racing wheel: set it up first, in Settings, Racing wheel.", Vector2(96, y + 82.0), 20, SOFT)
	_foot("Left / Right  choose your half      Enter / A  ready      Esc / B  back")


func _sides_next(s: SidePick) -> String:
	if s.taken:
		return "That half is taken. They have to leave it first."
	if s.side.is_empty():
		return "Press left or right on your own device."
	for i in 2:
		var me := s.on(i)
		if me == SidePick.NONE or not s.is_ready(i):
			continue
		if s.on(1 - i) != SidePick.NONE:
			return "Waiting for Player %d: %s when ready." % [2 - i, _ok_key(s.on(1 - i))]
		return "Waiting for the other player. %s again: play alone, %s" % [_ok_key(me),
			"TAB switches between the two." if me == SidePick.KEYS else "the other half is then the keyboard's."]
	return "Press %s when your half is right." % ("Enter or A" if s.there.size() > 1 else "Enter")


func _ok_key(d: int) -> String:
	return "Enter" if d == SidePick.KEYS else "A"


func _device_name(d: int) -> String:
	if d == SidePick.KEYS:
		return "Keyboard and mouse"
	return "Controller" if boot.sides.there.size() == 2 else "Controller %d" % boot.sides.there.find(d)


func _mid(t: String, at: Vector2, width: float, size: int, col: Color, bold := false) -> void:
	var l := _text(t, at, size, col, bold)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = width
	l.size.x = width


## A few entries, each with a line about it.
func _choices(head: String, note: String, about: Array) -> void:
	_text(head, Vector2(72, 150), 44, PALE, true, 460.0)
	_text(note, Vector2(74, 215), 19, SOFT, false, 430.0)
	var y := 260.0
	var items: Array = boot._menu_items()
	for i in items.size():
		var sel: bool = i == boot.menu_sel
		var tall := 88.0 if i < about.size() else 52.0
		if sel:
			_rect(Rect2(72, y + 9, 5, tall - 18.0), RED)
		_text(String(items[i]), Vector2(96, y + 6), 30, PALE if sel else SOFT, sel)
		if i < about.size():
			_text(String(about[i]), Vector2(97, y + 48), 18, SOFT if sel else FAINT)
		_rows.append(Rect2(72, y, 460, tall))
		y += tall + 8.0
	_foot("Up / Down  choose      Enter / A  select      Esc / B  back")


func _list(head: String, note: String, draws := Callable()) -> void:
	_text(head, Vector2(72, 150), 44, PALE, true, 460.0)
	var y := 240.0
	if draws.is_valid():
		draws.call()
		y = 350.0
	elif note != "":
		_text(note, Vector2(74, 215 if head.length() < 12 else 262), 19, SOFT, false, 430.0)
		y = 350.0
	_entries(boot._menu_items(), y)
	_foot("Up / Down  choose      Enter / A  select      Esc / B  back")


## Online, before the start: who is here, what we wait for.
func _lobby() -> void:
	_text("Online lobby", Vector2(72, 92), 44, PALE, true)
	var tags := RegEx.create_from_string("\\[[^\\]]*\\]")      # the status carries text colours; this menu has its own
	var note := tags.sub((boot.get_node("NetCoop") as NetCoop).lobby_status(), "", true)
	_text(note, Vector2(74, 164), 19, SOFT, false, 430.0)
	_entries(boot._menu_items(), 400)
	_foot("Up / Down  choose      Enter / A  select")


func _counts() -> bool:
	return boot.gym == "" and not boot.has_node("NetCoop") and boot.story != null


## The pause page: how often you can still save, and what the next one takes. "1 rose, 2 of 3 petals" left the user guessing
## what it was for (2026-12-25: "it's almost there but not clear").
func _have() -> void:
	var y := 216.0
	for q: Array in [[3 if boot.story.roses() > 0 else 0, _left(), 28, PALE], [boot.story.petals(), _more(), 22, SOFT]]:
		var pic := Control.new()
		pic.position = Vector2(98.0, y + 22.0)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var have: int = q[0]
		pic.draw.connect(func() -> void: _flower(pic, have))
		_page.add_child(pic)
		_text(String(q[1]), Vector2(136.0, y + (2.0 if q[2] > 24 else 6.0)), q[2], q[3], q[2] > 24)
		y += 62.0


func _left() -> String:
	var n: int = boot.story.roses()
	return "No saves left" if n == 0 else "1 save left" if n == 1 else "%d saves left" % n


func _more() -> String:
	var k: int = 3 - boot.story.petals()
	return "%d more petal%s for the next save" % [k, "" if k == 1 else "s"]


## The journal's rose: three petals, those you have are full.
func _flower(on: Control, have: int) -> void:
	for i in 3:
		var to := Vector2.from_angle(-PI * 0.5 + TAU * i / 3.0)
		var pts := PackedVector2Array()
		for s in 25:
			var t := TAU * s / 24.0
			var along := 27.0 - 19.0 * cos(t)
			pts.append((to * along + to.orthogonal() * sin(t) * 19.0 * (0.62 + 0.38 * (along - 8.0) / 38.0)) * 0.6)
		if i < have:
			on.draw_colored_polygon(pts.slice(0, 24), PALE)
		on.draw_polyline(pts, PALE if i < have else FAINT, 2.0, true)


func _saving() -> String:
	if not _counts():
		return "Nothing is saved here."
	return "%s, %s" % [_left(), _more()]


func _lost() -> String:
	if boot.gym != "" or boot.has_node("NetCoop"):
		return "Nothing is saved here."
	return "Saving failed. Is the disk full?"


## Load game: the journal's three entries.
func _load() -> void:
	_text("Load game", Vector2(72, 92), 44, PALE, true)
	var note := "" if SaveGame.newest() >= 0 else "No saves yet."
	_text(note, Vector2(74, 156), 19, SOFT)
	var items: Array = boot._menu_items()
	var y := 226.0
	for i in items.size():
		var sel: bool = i == boot.menu_sel
		var slot: bool = i < SaveGame.SLOTS
		var r := Rect2(72, y, 616, 64 if slot else 50)
		var empty: bool = slot and not SaveGame.exists(i)
		if sel:
			_rect(Rect2(72, y + 8, 5, r.size.y - 16), RED)
		var col := Color(FAINT, 0.7) if empty else (PALE if sel else SOFT)
		if slot and not empty:
			var m := SaveGame.meta(i)
			_text("Slot %d   %s" % [i + 1, m.get("place", "can't be read")], Vector2(96, y + 5), 22, col, sel)
			_text(SaveGame.when(i), Vector2(436, y + 7), 19, col, sel, 240.0, true)
			var goal := _text(String(m.get("objective", "")), Vector2(96, y + 34), 16, FAINT, false, 580.0)
			goal.autowrap_mode = TextServer.AUTOWRAP_OFF
			goal.clip_text = true
		else:
			_text("Slot %d   empty" % (i + 1) if slot else String(items[i]), Vector2(96, y + (18 if slot else 10)), 22, col, sel)
		_rows.append(r)
		y += r.size.y + 10.0
	_foot("Up / Down  choose      Enter / A  select      Esc / B  back")


const VALUES_W := 880.0            ## a page with values; on Settings the game beside it stays in sight
const LIVE_W := 480.0

## What each row of Settings does, in its order there.
const HELP := [
	"Sets the three rows below in one go. Lower runs smoother.",
	"Takes the steps out of slanted edges. Costs the graphics card the most.",
	"How far and how fine the sun's shadows are drawn.",
	"Darkens corners and gaps a little, for more depth.",
	"How finely the 3D picture is drawn. Below 100 % is softer, but faster.",
	"Turn it up if the dark places are too dark on your screen.",
	"How much you see to the sides. Higher shows more, and everything looks smaller.",
	"Match screen: no tearing. Unlimited: as many as the PC can do.",
	"The game fills the whole screen. F11 does the same.",
	"How fast you look round with the mouse. The keys [ and ] do the same.",
	"How fast you look round with the right stick.",
	"How far your hand moves the gear lever.",
	"Inverted: push up to look down.",
	"Everything you hear.",
	"Manual: you change gear yourself. Automatic: Bessi does it.",
	"Choose who plays which half, and with what.",
	"Whose the racing wheel is, how it feels, and its set-up.",
	"How two players share the screen. F2 does the same.",
]


func _settings() -> void:
	_text("Settings", Vector2(72, 40), 44, PALE, true)
	_values(boot._settings_rows(), boot.SETTINGS_HEADS, 118.0, "" if boot.menu_sel >= HELP.size() else HELP[boot.menu_sel])


## The rows of a page with values; the last one is "Back", always in sight under them.
func _values(rows: Array, heads: Dictionary, top: float, help: String, off := []) -> void:
	var h := get_viewport_rect().size.y
	list = MenuRows.new()
	list.font = _font
	list.bold = _bold
	for i in rows.size() - 1:
		var at: Array = boot._slider(i)
		list.rows.append({"label": String(rows[i][0]), "value": String(rows[i][1]), "head": String(heads.get(i, "")).to_upper(), "off": i in off,
			"kind": boot._row_kind(i), "k": 0.0 if at.is_empty() else clampf(float(at[0]) / float(at[1]), 0.0, 1.0)})
	list.sel = boot.menu_sel
	list.position = Vector2(72, top)
	list.size = Vector2(VALUES_W - 72.0 - 40.0, h - 178.0 - top)
	if _scrolled != String(boot.menu):
		_scrolled = String(boot.menu)
		_scroll = 0.0
		_was_sel = -1
	list.scroll = clampf(_scroll, 0.0, list.most())
	if boot.menu_sel != _was_sel:
		list.reveal(boot.menu_sel)
	_was_sel = boot.menu_sel
	_scroll = list.scroll
	_page.add_child(list)
	for i in list.rows.size():
		_rows.append(list.seen(i))
	_rect(Rect2(72, h - 170, VALUES_W - 112.0, 1), Color(1, 1, 1, 0.16))
	_text(help, Vector2(74, h - 158), 18, SOFT, false, VALUES_W - 116.0)
	_back(boot.menu_sel == rows.size() - 1)
	_foot("Up / Down  choose      Left / Right  change      Enter / A  open      Esc / B  back      Mouse  arrows or drag")


func _back(sel: bool) -> void:
	var r := Rect2(72, get_viewport_rect().size.y - 114.0, 200, 44)
	if sel:
		_rect(Rect2(72, r.position.y + 7, 5, 30), RED)
	_text("Back", Vector2(96, r.position.y + 5), 26, PALE if sel else SOFT, sel)
	_rows.append(r)


## The racing wheel's page, from Settings. Beside the rows: what the game gets from the wheel now.
const WHEEL_HEADS := {0: "Player", 1: "Steering", 4: "Pedals", 7: "Clutch", 9: "Set-up"}

func _wheel() -> void:
	_text("Racing wheel", Vector2(72, 40), 44, PALE, true)
	_text(boot._wheel_note(), Vector2(74, 100), 19, SOFT, false, VALUES_W - 116.0)
	var rows: Array = boot._wheel_rows()
	var ready: bool = boot.settings.wheel.is_set_up()
	var off := [] if ready else range(0, boot.WHEEL_SETUP_ROW)
	if ready and not boot.settings.wheel.axes.has("clutch"):
		off = [7, 8]
	_values(rows, WHEEL_HEADS, 142.0, String(rows[boot.menu_sel][3]) if boot.menu_sel < rows.size() else "", off)
	_feel.clear()
	if ready and boot.settings.wheel.present():
		_rect(Rect2(VALUES_W, 0, 1, get_viewport_rect().size.y), Color(1, 1, 1, 0.16))
		_text("RIGHT NOW", Vector2(VALUES_W + 40.0, 162), 16, FAINT, true)
		_text("Turn the wheel and press the pedals: this is what Bessi gets.", Vector2(VALUES_W + 40.0, 190), 18, SOFT, false, LIVE_W - 80.0)
		_feel_bars(262.0)


## What the game gets from the wheel right now, after the tuning above: built once, show_feel moves it.
var _feel := {}                    ## "steer" / "gas" / "brake" / "clutch" -> its bar, "clutch_word" / "gear" -> a label
const FEEL_X := VALUES_W + 40.0
const FEEL_W := LIVE_W - 80.0

func _feel_bars(y: float) -> void:
	for row: Array in [["Steering", "steer"], ["Gas", "gas"], ["Brake", "brake"], ["Clutch", "clutch"]]:
		_text(String(row[0]), Vector2(FEEL_X, y), 19, SOFT)
		var bar := y + 32.0
		_rect(Rect2(FEEL_X, bar, FEEL_W, 12), Color(1, 1, 1, 0.12))
		_rect(Rect2(FEEL_X, bar, 0, 12), PALE)
		_feel[row[1]] = _page.get_child(-1)
		if row[1] in ["steer", "clutch"]:      # straight ahead; where the clutch bites
			_rect(Rect2(FEEL_X + FEEL_W * 0.5 - 1.0, bar - 4, 2, 20), SOFT)
		if row[1] == "clutch":
			_feel["clutch_word"] = _text("", Vector2(FEEL_X + 100.0, y), 19, PALE)
		y += 72.0
	_text("Gear", Vector2(FEEL_X, y), 19, SOFT)
	_feel["gear"] = _text("", Vector2(FEEL_X + 100.0, y), 19, PALE)


## Every frame while the wheel's page is up.
func show_feel(w: WheelInput) -> void:
	if _feel.is_empty():
		return
	var s := w.steer()
	var bar: ColorRect = _feel["steer"]
	bar.position.x = FEEL_X + FEEL_W * 0.5 * (1.0 + minf(s, 0.0))
	bar.size.x = FEEL_W * 0.5 * absf(s)
	_feel["gas"].size.x = FEEL_W * w.throttle()
	_feel["brake"].size.x = FEEL_W * w.brake()
	var word := "No clutch pedal" if not w.axes.has("clutch") else "" if w.real_clutch else "Automatic"
	_feel["clutch"].size.x = FEEL_W * w.clutch_pedal() if word == "" else 0.0
	_feel["clutch_word"].text = word
	var g := w.gear()
	if w.gate.is_empty():
		_feel["gear"].text = "No gear stick"
	elif g == WheelInput.NO_GATE:
		_feel["gear"].text = "Turn the wheel a little first" if not w.awake() else "Put it in a gear"      # nothing heard from it yet
	else:
		_feel["gear"].text = "Neutral" if g == 0 else "Reverse" if g < 0 else str(g)


var _bar: ColorRect                ## the setup page's bar: how far the asked-for control is
const BAR_W := 560.0

func _wheel_setup() -> void:
	_text("Set up the wheel", Vector2(72, 92), 44, PALE, true)
	var words: Array = boot._setup_words()          # [step, title, hint]
	_text(String(words[0]), Vector2(74, 164), 17, FAINT)
	_text(String(words[1]), Vector2(74, 204), 30, PALE, true, 640.0)
	_text(String(words[2]), Vector2(74, 290), 19, SOFT, false, 640.0)
	_rect(Rect2(74, 392, BAR_W, 14), Color(1, 1, 1, 0.12))
	var was := _bar.size.x if is_instance_valid(_bar) else 0.0
	_rect(Rect2(74, 392, was, 14), PALE)
	_bar = _page.get_child(-1) as ColorRect
	_entries(boot._menu_items(), 450)
	_foot("Up / Down  choose      Enter / A  select      Esc / B  back")


## Every frame while the setup page is up: only the bar's length changes.
func show_level(k: float, delta: float) -> void:
	if is_instance_valid(_bar):
		_bar.size.x = lerpf(_bar.size.x, BAR_W * clampf(k, 0.0, 1.0), 1.0 - exp(-20.0 * delta))


## [what, keyboard and mouse, controller]. Checked against the real bindings
## by the menu test (InputDevice.KEYS / BUTTONS).
const ON_FOOT := [
	["Move", ["W", "A", "S", "D"], ["Left stick"]], ["Look", ["Mouse"], ["Right stick"]],
	["Use, pick up, hold", ["E"], ["X"]], ["Jump", ["Space"], ["A"]], ["Crouch", ["Ctrl"], ["B"]],
	["Run", ["Shift"], ["L3"]], ["Head-butt, throw", ["G", "Left click"], ["RB"]],
	["Binoculars", ["Right click"], ["LT"]], ["Torch", ["L"], ["D-pad left"]],
	["Get in, sit down", ["F"], ["Y"]], ["Drop", ["X"], ["LB"]],
	["Whistle", ["Q"], ["L3"]], ["Tarp, bonnet", ["T", "B"], ["X"]], ["Mark a spot", ["Middle click"], ["RT"]],
	["Ask Naresh to do a job", ["V"], ["D-pad up"]],
]
const VAN := [
	["Drive, brake, reverse", ["W", "S"], ["RT", "LT"]], ["Steer", ["A", "D"], ["Left stick"]],
	["Engine on or off", ["Q"], ["D-pad up"]], ["Handbrake", ["Space"], ["B"]],
	["Headlights", ["L"], ["D-pad left"]], ["Horn", ["H"], ["L3"]],
	["Swap seats", ["C"], ["LB"]], ["Turn the nav screen", ["N"], ["A"]],
	["Wipers", ["B"], []], ["Cabin light", ["K"], []],
	["Get out", ["F"], ["Y"]], ["Tip the van back up", ["R"], ["View"]],
]
const DRIVER := [
	["Indicate left, right", [",", "."], ["D-pad left", "D-pad right"]], ["Hazard lights", [",", "+", "."], ["Button"]],
	["Manual: next gear up, down", ["Mouse wheel"], ["RB", "LB"]], ["Manual: that gear", ["1", "2", "3", "4", "R"], []],
	["Manual: hold, move the lever", ["Right click"], ["RB + right stick"]],
	["Automatic on or off", ["AUTO button"], ["AUTO button"]],
]
const BOTH := [
	["Map", ["M"], ["D-pad down"]], ["Phone", ["Up"], ["D-pad right"]],
	["Phone: choose", ["Up", "Down"], ["D-pad"]], ["In it: open, back", ["Right", "Left"], ["A", "B"]],
	["Journal, in the parked van", ["J"], ["RB"]],
	["Pause", ["Esc"], ["Menu"]], ["Swap player, playing alone", ["Tab"], []],
	["Split-screen, fullscreen", ["F2", "F11"], []],
]


const TABS := ["On foot", "In the van"]
const COLS := [0.0, 296.0, 486.0]      ## what, keyboard, controller: from a table's left edge
const TABLE_W := 696.0
const LINE := 40.0

func _controls() -> void:
	var scr := get_viewport_rect().size
	_text("Controls", Vector2(72, 40), 44, PALE, true)
	var x := 74.0
	for i in TABS.size():
		var w := _bold.get_string_size(TABS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		_text(TABS[i], Vector2(x, 112), 24, PALE if i == tab else FAINT, true)
		if i == tab:
			_rect(Rect2(x, 146, w, 3), PALE)
		_tabs.append(Rect2(x - 12, 106, w + 24, 46))
		x += w + 44.0
	_rect(Rect2(72, 149, scr.x - 144.0, 1), Color(1, 1, 1, 0.16))
	var right := maxf(72.0 + TABLE_W + 40.0, scr.x - 72.0 - TABLE_W)
	if tab == 0:
		_table("Walking", ON_FOOT, Vector2(72, 176))
		_table("Any time", BOTH, Vector2(right, 176))
	else:
		_table("Everyone in the van", VAN, Vector2(72, 176))
		var y := _table("The driver, handbrake off", DRIVER, Vector2(right, 176)) + 22.0
		_text("RACING WHEEL", Vector2(right, y), 16, FAINT, true)
		y += 32.0
		for row: Array in _wheel_has():
			_text(String(row[0]), Vector2(right, y + 4), 19, SOFT)
			_text(String(row[1]), Vector2(right + COLS[1], y + 4), 19, PALE)
			y += 32.0
	_back(true)
	_foot("Left / Right  the other page      Esc / B  back")


## The racing wheel as it was set up: [what, on it].
func _wheel_has() -> Array:
	var w: WheelInput = boot.settings.wheel
	if not w.is_set_up():
		return [["Not set up", "Settings, Racing wheel"]]
	var out := [["Steer, gas, brake" + (", clutch" if w.axes.has("clutch") else ""), "Wheel and pedals"]]
	var b := w.buttons
	if not w.gate.is_empty():
		out.append(["Gears", "Gear stick"])
	for two: Array in [["gear_up", "Gear up", "gear_down", "Gear down"], ["ignition", "Engine", "handbrake", "Handbrake"],
			["horn", "Horn", "headlights", "Headlights"], ["blink_l", "Indicate left", "blink_r", "Indicate right"]]:
		var names := PackedStringArray()
		var numbers := PackedStringArray()
		for i in [0, 2]:
			if b.has(two[i]):
				names.append(two[i + 1] if names.is_empty() else String(two[i + 1]).to_lower())
				numbers.append("Button %d" % (int(b[two[i]]) + 1))
		if not names.is_empty():
			out.append([", ".join(names), ", ".join(numbers)])
	return out


## Returns the y under its last line.
func _table(head: String, rows: Array, at: Vector2) -> float:
	_text(head.to_upper(), at, 16, FAINT, true)
	_text("KEYBOARD, MOUSE", at + Vector2(COLS[1], 0), 16, FAINT, true)
	_text("CONTROLLER", at + Vector2(COLS[2], 0), 16, FAINT, true)
	var y := at.y + 30.0
	for row in rows:
		var what := String(row[0])
		if what == "Head-butt, throw" and boot.story != null and not boot.story.knows_headbutt():
			what = "Throw"      # the head-butt is learned at the windmill
		_rect(Rect2(at.x, y, TABLE_W, 1), Color(1, 1, 1, 0.09))
		_text(what, Vector2(at.x, y + 9), 20, SOFT)
		for c in [1, 2]:
			var x: float = at.x + COLS[c]
			for k in row[c]:
				x += _cap(String(k), Vector2(x, y + 6)) + 6.0
		y += LINE
	return y


## A key cap: a thin box round the key's name. Returns its width.
func _cap(t: String, at: Vector2) -> float:
	var w := maxf(28.0, _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 16.0)
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.07)
	sb.border_color = Color(1, 1, 1, 0.38)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	p.add_theme_stylebox_override("panel", sb)
	p.position = at
	p.size = Vector2(w, 27)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(p)
	var l := _text(t, at + Vector2(0, 4), 16, PALE, false, w)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return w
