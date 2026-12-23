extends Node

## The very first thing the game opens: a small page of our own, up at once. Behind it the game
## itself (Main.tscn, Boot.gd and every script it needs) is read on another thread, then takes over.
## Name no game class here except GameSettings: each one named is read before the page can show.

const GAME := "res://scenes/Main.tscn"
const PICTURE := "res://scenes/boot_picture.png"      ## the same picture the engine opens with (project.godot, boot_splash)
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


## The page: the picture, a red mark and one line of words.
static func page() -> Control:
	var p := Control.new()
	p.name = "StartPage"
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	var back := ColorRect.new()
	back.color = Color.BLACK
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.add_child(back)
	var pic := TextureRect.new()
	pic.texture = load(PICTURE)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.add_child(pic)
	var under := ColorRect.new()         # the picture's own still mark gives way to the moving one
	under.color = Color.BLACK
	under.position = LINE.position - Vector2(4, 4)
	under.size = LINE.size + Vector2(8, 8)
	p.add_child(under)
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
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Bahnschrift", "Segoe UI", "Arial", "sans-serif"])
	note.add_theme_font_override("font", f)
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
	for i in 2:
		await get_tree().process_frame
	get_tree().change_scene_to_packed(game)
