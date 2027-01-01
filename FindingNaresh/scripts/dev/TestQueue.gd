extends Node

## One started game that runs test after test (tools/t.py, 2027-01-01): reading the scripts took longer than most tests.
## Each test gets a world built from nothing, and every `static var` of every script is as it was at the start: nothing
## of one test reaches the next. It waits for <folder>/job.txt: line 1 the test's number, 2 its arguments (tab between),
## 3 its environment (NAME=value, tab between). `[queue] begin n` and `[queue] end n` mark its lines in the log.
## A test that fails here is run again by t.py in a game of its own before it counts as failed.

const GAME := preload("res://scenes/Main.tscn")
const SELF := "res://scripts/dev/TestQueue.gd"
## Worked out once from constants or read from a file; dropping them only costs time.
const KEEP := ["res://scripts/core/ToonMat.gd", "res://scripts/core/Args.gd", SELF]

static var on: Node                 ## the one that runs, or null: an ordinary game

var folder := ""
var _job := ""
var _start := {}                    ## GDScript -> {name: value at the start}
var _env := PackedStringArray()
var _mine: Array[Node] = []         ## what stood on the window before the first test
var _busy := false
var _idle_ms := 0
var _holding := false               ## a world is being built, or stands, before a test asked for it
var _last := []                     ## the last test's arguments and environment
var _next := []                     ## a test that came while the wrong world stood
const IDLE_MS := 300000


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--queue="):
			folder = a.get_slice("=", 1)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_note_all("res://scripts")
	on = self
	# out of the scene: that one changes with every test
	get_tree().current_scene = null
	for n in get_tree().root.get_children():
		_mine.append(n)
	print("[queue] ready, %d scripts with something to put back, %.1f s after the start" % [_start.size(), Time.get_ticks_msec() / 1000.0])


func _note_all(dir: String) -> void:
	var word := RegEx.create_from_string("(?m)^static var (\\w+)")
	for f in DirAccess.get_files_at(dir):
		var path := dir.path_join(f)
		if f.get_extension() != "gd" or path in KEEP:
			continue
		var found := word.search_all(FileAccess.get_file_as_string(path))
		if found.is_empty():
			continue
		var s := load(path) as GDScript
		var was := {}
		for m in found:
			if path.get_file() == "Sfx.gd" and m.get_string(1) == "_cache":
				continue                 # the sound files, read once
			was[m.get_string(1)] = _copy(s.get(m.get_string(1)))
		_start[s] = was
	for d in DirAccess.get_directories_at(dir):
		if d != "tests":                 # read anew for each test, and gone with it
			_note_all(dir.path_join(d))


static func _copy(v: Variant) -> Variant:
	return v.duplicate() if v is Array or v is Dictionary or typeof(v) >= TYPE_PACKED_BYTE_ARRAY else v


func _process(_dt: float) -> void:
	if _busy or _job != "" or _holding:
		return
	if not _asked():
		OS.delay_msec(20)
		_idle_ms += 20
		if _idle_ms > 300 and not _last.is_empty():
			# nothing to do: the same kind of world again, for the next call (t.py keeps one game up)
			_holding = true
			_set_up(_last[0], _last[1])
			get_tree().change_scene_to_packed(GAME)
		elif _idle_ms > IDLE_MS:
			_bye()
		return
	var job := _fetch()
	_set_up(job[1], job[2])
	_begin(job)
	get_tree().change_scene_to_packed(GAME)


func _asked() -> bool:
	return FileAccess.file_exists(folder.path_join("job.txt"))


func _fetch() -> Array:
	var file := folder.path_join("job.txt")
	var lines := FileAccess.get_file_as_string(file).split("\n")
	DirAccess.remove_absolute(file)
	_idle_ms = 0
	return [lines[0], lines[1].split("\t"), lines[2].split("\t", false)]


func _set_up(args: PackedStringArray, env: PackedStringArray) -> void:
	Args.given = args
	_env = env
	for e in _env:
		OS.set_environment(e.get_slice("=", 0), e.substr(e.find("=") + 1))


func _begin(job: Array) -> void:
	_job = job[0]
	_last = [job[1], job[2]]
	print("[queue] begin %s" % _job)


func _bye() -> void:
	print("[queue] five minutes without work: ends")
	get_tree().quit()


## Boot asks before it puts the test in. True: go on. A world built ahead waits here, not one tick goes by in it, until a
## test comes; false = the test wants another kind (map, opening or not, settings), and it is built from nothing.
func take() -> bool:
	if not _holding:
		return true
	print("[queue] a world stands ready")
	while not _asked():
		OS.delay_msec(20)
		_idle_ms += 20
		if _idle_ms > IDLE_MS:
			_bye()
			return false
	var was := _kind(Args.given, _env)
	var job := _fetch()
	_holding = false
	if _kind(job[1], job[2]) == was:
		Args.given = job[1]
		_begin(job)
		return true
	_next = job
	_busy = true
	_clear.call_deferred()
	return false


static func _kind(args: PackedStringArray, env: PackedStringArray) -> Array:
	var rest := []
	var opens := false
	for a in args:
		if a.begins_with("--playtest="):
			opens = (load("res://scripts/core/Boot.gd") as GDScript).opens(a)
		else:
			rest.append(a)
	return [opens, rest, Array(env)]


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE or what == NOTIFICATION_CRASH:
		print("[queue] leaves: %s, test %s, frame %d" % [{NOTIFICATION_WM_CLOSE_REQUEST: "asked to close", NOTIFICATION_EXIT_TREE: "the tree ends",
			NOTIFICATION_CRASH: "crash"}[what], _job, Engine.get_process_frames()])


## PlayTest is through with its test.
func done() -> void:
	if _busy:
		return
	_busy = true
	_clear.call_deferred()


func _clear() -> void:
	var tree := get_tree()
	var t0 := Time.get_ticks_msec()
	tree.paused = false
	if tree.current_scene != null:
		tree.current_scene.free()
	for n in tree.root.get_children():
		if not n in _mine:
			n.free()
	for s: GDScript in _start:
		for k: String in _start[s]:
			s.set(k, _copy(_start[s][k]))
	for e in _env:
		OS.unset_environment(e.get_slice("=", 0))
	Args.given = PackedStringArray()
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	Engine.max_fps = 0
	PhysicsServer3D.set_active(true)
	randomize()
	for k in 3:
		await tree.physics_frame
		await tree.process_frame
	print("[queue] %s (cleared in %d ms, %d nodes, %d without a parent, %d MB)" % ["end " + _job if _next.is_empty() else "wrong world put away", Time.get_ticks_msec() - t0,
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0)])
	_job = ""
	_busy = false
	if not _next.is_empty():
		var job := _next
		_next = []
		_set_up(job[1], job[2])
		_begin(job)
		get_tree().change_scene_to_packed(GAME)
