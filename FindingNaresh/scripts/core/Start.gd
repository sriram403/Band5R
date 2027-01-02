extends Node

## The very first thing the game opens: a small page of our own, up at once. Behind it the game
## itself (Main.tscn, Boot.gd and every script it needs) is read on another thread, then takes over.
## Name no game class here except GameSettings: each one named is read before the page can show.

const GAME := "res://scenes/Main.tscn"
const RED := Color(0.86, 0.12, 0.16)
const LINE := Rect2(74, 330, 300, 4)                  ## where the red mark runs, under the name
const READ_PART := 0.45                                ## of the bar: reading the scripts, then building the world
const WHEEL_R := 13.0
## What is being built, and how much of the building is done when it begins (measured 2026-12-24). The name is the
## world's own child: the bar moves only when that piece really arrives (Boot._world_grew).
const STEPS := [["", 0.0, "Building the world..."], ["Terrain", 0.10, "Building the world: the hills"],
	["Trunks", 0.20, "Building the world: the forest"], ["Backdrop", 0.28, "Building the world: the first houses"],
	["Ghat", 0.40, "Building the world: the mountain road"], ["Bessi", 0.55, "Building the world: the beach"],
	["FishingVillageR1", 0.65, "Building the world: the fishing village"], ["RailTunnelR4", 0.75, "Building the world: the old tunnel"],
	["Wind", 0.80, "Building the world: wind and weather"], ["*in", 0.87, "Opening the world..."]]

static var page_ms := 0             ## since the game was started: our page is on the screen
static var read_ms := 0             ## since the game was started: all scripts read

var _page: Control
var _t := 0.0
var _done := false


func _ready() -> void:
	if Engine.get_write_movie_path() != "":
		_done = true                 # a video starts with the game, not with this page
		get_tree().change_scene_to_file.call_deferred(GAME)
		return
	var p := page()
	add_child(p)
	_page = p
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
	for a in OS.get_cmdline_args() + Args.user():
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
	# Drawn once, then only moved, scaled and faded: those reach the screen even while the world is being
	# built and no frame of the game passes (Boot._alive).
	var line := ColorRect.new()
	line.color = Color(0.22, 0.22, 0.24)
	line.position = LINE.position
	line.size = LINE.size
	var mark := Node2D.new()
	mark.name = "Mark"
	mark.position = LINE.position
	line.name = "Line"
	p.add_child(line)
	p.add_child(mark)
	var bar := Node2D.new()
	bar.name = "Bar"
	bar.scale.x = 0.001
	bar.draw.connect(func() -> void: bar.draw_rect(Rect2(Vector2.ZERO, LINE.size), RED))
	mark.add_child(bar)
	var wheel := Node2D.new()              # one of the van's, rolling along the line
	wheel.name = "Wheel"
	wheel.position = Vector2(0, -WHEEL_R)
	wheel.draw.connect(func() -> void:
		var pale := Color(0.96, 0.96, 0.97)
		wheel.draw_arc(Vector2.ZERO, WHEEL_R - 2.0, 0.0, TAU, 40, pale, 4.0, true)
		wheel.draw_circle(Vector2.ZERO, 3.0, pale)
		for k in 5:
			wheel.draw_line(Vector2.ZERO, Vector2.from_angle(TAU * k / 5.0) * (WHEEL_R - 3.0), pale, 1.6, true))
	mark.add_child(wheel)
	var note := Control.new()
	note.name = "Note"
	note.position = Vector2(74, 350)
	p.add_child(note)
	var says := ["Loading..."]
	for st in STEPS:
		says.append(st[2])
	for k in says.size():
		var l := Label.new()
		l.text = says[k]
		l.add_theme_font_override("font", face(400))
		l.add_theme_font_size_override("font_size", 22)
		l.add_theme_color_override("font_color", Color(0.74, 0.75, 0.78))
		l.modulate.a = 1.0 if k == 0 else 0.0
		note.add_child(l)
	return p


## The page for something else than the first start: these words alone, never the building steps (the user, 2027-01-02).
static func say(p: Control, what: String) -> void:
	var note := p.get_node("Note")
	note.set_meta("only", true)
	for k in note.get_child_count():
		(note.get_child(k) as CanvasItem).modulate.a = 1.0 if k == 0 else 0.0
	(note.get_child(0) as Label).text = what


## One picture's worth of life: the wheel turns, the bar goes up to what is really done (0..1), the words of
## step `says` show (-1: "Loading...").
static func roll(p: Control, done: float, says: int, delta: float) -> void:
	var bar := p.get_node("Mark/Bar") as Node2D
	var wheel := p.get_node("Mark/Wheel") as Node2D
	bar.scale.x = maxf(bar.scale.x, lerpf(bar.scale.x, done, 1.0 - exp(-delta * 8.0)))
	wheel.position.x = LINE.size.x * bar.scale.x
	wheel.rotation = fmod(wheel.rotation + delta * 4.0, TAU)
	var note := p.get_node("Note")
	if note.has_meta("only"):
		return
	for k in note.get_child_count():
		(note.get_child(k) as CanvasItem).modulate.a = 1.0 if k == says + 1 else 0.0


func _process(delta: float) -> void:
	if _done or _page == null:
		return
	_t += delta
	var got := []
	var st := ResourceLoader.load_threaded_get_status(GAME, got)
	roll(_page, READ_PART * (float(got[0]) if got.size() > 0 else 0.0), -1, delta)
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
	roll(_page, READ_PART, 0, delta)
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
	hang(get_tree(), _page)


static func hang(tree: SceneTree, p: Control) -> void:
	var over := CanvasLayer.new()
	over.name = STAYS
	over.layer = 128
	over.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child(over)
	if p.get_parent() != null:
		p.reparent(over, false)
	else:
		over.add_child(p)
