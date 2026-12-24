extends Node

## The very first thing the game opens: a small page of our own, up at once. Behind it the game
## itself (Main.tscn, Boot.gd and every script it needs) is read on another thread, then takes over.
## Name no game class here except GameSettings: each one named is read before the page can show.

const GAME := "res://scenes/Main.tscn"
const RED := Color(0.86, 0.12, 0.16)
const LINE := Rect2(74, 330, 300, 4)                  ## where the red mark runs, under the name
const MARK := 60.0

static var page_ms := 0             ## since the game was started: our page is on the screen
static var read_ms := 0             ## since the game was started: all scripts read

var _mark: ColorRect
var _note: Label
var _t := 0.0
var _done := false


func _ready() -> void:
	if Engine.get_write_movie_path() != "":
		_done = true                 # a video starts with the game, not with this page
		get_tree().change_scene_to_file.call_deferred(GAME)
		return
	var p := page()
	add_child(p)
	_mark = p.get_node("Mark")
	_note = p.get_node("Note")
	if _for_a_player():
		# the player's own window at once, not after the loading
		var s := GameSettings.new()
		s.load_file()
		s.apply_display()
	ResourceLoader.load_threaded_request(GAME)
	await get_tree().process_frame
	await get_tree().process_frame
	page_ms = Time.get_ticks_msec()
	print("[Start] our page is up %.1f s after the start" % (page_ms / 1000.0))


func _for_a_player() -> bool:
	for a in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		if a.begins_with("--playtest") or a == "--nettest" or a == "--shot":
			return false
	return true


static func face(weight: int) -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Bahnschrift", "Segoe UI", "Arial", "sans-serif"])
	f.font_weight = weight
	f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	return f


## The game's name. The title menu (ui/MenuScreen.gd) draws it with this too, so the words
## stand still when the menu takes over from this page (the user, 2026-12-23).
static func words(on: Control) -> void:
	for w in [["FINDING", Vector2(70, 92), 74, Color(0.96, 0.96, 0.97), 700],
			["NARESH", Vector2(70, 164), 74, Color(0.96, 0.96, 0.97), 700],
			["Bessi and the 5 Roses", Vector2(74, 262), 22, Color(0.74, 0.75, 0.78), 400]]:
		var l := Label.new()
		l.text = w[0]
		l.position = w[1]
		l.add_theme_font_override("font", face(w[4]))
		l.add_theme_font_size_override("font_size", w[2])
		l.add_theme_color_override("font_color", w[3])
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		on.add_child(l)


## The page: the game's name, a red mark and one line of words.
static func page() -> Control:
	var p := Control.new()
	p.name = "StartPage"
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	var back := ColorRect.new()
	back.color = Color.BLACK
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.add_child(back)
	words(p)
	var mark := ColorRect.new()
	mark.name = "Mark"
	mark.color = RED
	mark.position = LINE.position
	mark.size = Vector2(MARK, LINE.size.y)
	p.add_child(mark)
	var note := Label.new()
	note.name = "Note"
	note.text = "Loading..."
	note.position = Vector2(74, 350)
	note.add_theme_font_override("font", face(400))
	note.add_theme_font_size_override("font_size", 22)
	note.add_theme_color_override("font_color", Color(0.74, 0.75, 0.78))
	p.add_child(note)
	return p


func _process(delta: float) -> void:
	if _done or _mark == null:
		return
	_t += delta
	_mark.position.x = LINE.position.x + (LINE.size.x - MARK) * (0.5 - 0.5 * cos(_t * 2.5))
	var st := ResourceLoader.load_threaded_get_status(GAME)
	if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	_done = true
	var game: PackedScene = null
	if st == ResourceLoader.THREAD_LOAD_LOADED:
		game = ResourceLoader.load_threaded_get(GAME)
	else:
		push_warning("[Start] reading beside the page failed, reading it the plain way")
		game = load(GAME)
	read_ms = Time.get_ticks_msec()
	print("[Start] scripts read %.1f s after the start" % (read_ms / 1000.0))
	# the world is built in one go: this last picture stays on the screen until the title is there
	_mark.position = LINE.position
	_mark.size.x = LINE.size.x
	_note.text = "Building the world..."
	if not planted_gone:
		_stay()
	for i in 2:
		await get_tree().process_frame
	get_tree().change_scene_to_packed(game)


## The page outlives this scene: it hangs on the window itself, over everything, until the title menu
## has drawn the same words under it (Boot.open_curtain). So no frame is without them.
const STAYS := "StartPageStays"
static var planted_gone := false     ## test only: the page goes with its scene, as before List 6

func _stay() -> void:
	var over := CanvasLayer.new()
	over.name = STAYS
	over.layer = 128
	over.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child(over)
	_mark.get_parent().reparent(over, false)
