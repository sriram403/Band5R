extends SceneTree

## Online co-op test: joins the two games' saved frames (user://net/frames_host_lag<N>, frames_join_lag<N>, named by
## the PC clock in ms) side by side, matched by time, into one video with Godot's own Movie Maker (no ffmpeg on this
## PC), plus contact sheets to check it. Run by tools/net_video.sh:
##   ... --write-movie <out.avi> --fixed-fps 12 --resolution 1600x500 -s res://scripts/net/NetVideo.gd -- <lag> <sheet.png>

const FPS := 12.0
var host_t: Array = []
var join_t: Array = []
var host_dir := ""
var join_dir := ""
var t0 := 0.0
var t1 := 0.0
var k := 0
var tex: TextureRect
var cap: Label
var sheet: Image
var sheet_path := ""
var lag := 0
var _sheet_n := 0
const SHEET_COLS := 4
const SHEET_W := 400
const SHEET_H := 125


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	lag = int(args[0])
	sheet_path = args[1] if args.size() > 1 else ""
	host_dir = ProjectSettings.globalize_path("user://net/frames_host_lag%d" % lag)
	join_dir = ProjectSettings.globalize_path("user://net/frames_join_lag%d" % lag)
	host_t = _times(host_dir)
	join_t = _times(join_dir)
	if host_t.is_empty() or join_t.is_empty():
		print("[video] no frames")
		quit()
		return
	t0 = maxf(host_t[0], join_t[0])
	t1 = minf(host_t[-1], join_t[-1])
	print("[video] %d host + %d joiner frames, %.1f s together" % [host_t.size(), join_t.size(), (t1 - t0) / 1000.0])
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.07)
	bg.size = Vector2(1600, 500)
	root.add_child(bg)
	tex = TextureRect.new()
	tex.size = Vector2(1600, 450)
	tex.position = Vector2(0, 50)
	root.add_child(tex)
	cap = Label.new()
	cap.position = Vector2(14, 10)
	cap.add_theme_font_size_override("font_size", 22)
	cap.add_theme_color_override("font_color", Color(1, 0.95, 0.7))
	root.add_child(cap)
	var rows := int(ceil(((t1 - t0) / 1000.0 / 4.0) / SHEET_COLS)) + 1
	sheet = Image.create(SHEET_W * SHEET_COLS, SHEET_H * rows, false, Image.FORMAT_RGB8)


func _times(dir: String) -> Array:
	var out: Array = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".jpg"):
			out.append(float(f.get_basename()))
	out.sort()
	return out


func _nearest(arr: Array, t: float) -> float:
	var lo := 0
	var hi := arr.size() - 1
	while hi - lo > 1:
		var m := (lo + hi) / 2
		if arr[m] <= t:
			lo = m
		else:
			hi = m
	return arr[lo] if absf(arr[lo] - t) < absf(arr[hi] - t) else arr[hi]


func _process(_delta: float) -> bool:
	if tex == null:
		return true
	var t := t0 + k * 1000.0 / FPS
	if t > t1:
		if sheet_path != "":
			sheet.save_png(sheet_path)
			print("[video] contact sheet %s" % sheet_path)
		print("[video] done, %d frames" % k)
		return true
	var hi := Image.load_from_file("%s/%d.jpg" % [host_dir, int(_nearest(host_t, t))])
	var ji := Image.load_from_file("%s/%d.jpg" % [join_dir, int(_nearest(join_t, t))])
	var img := Image.create(1600, 450, false, Image.FORMAT_RGB8)
	if hi != null:
		hi.convert(Image.FORMAT_RGB8)
		img.blit_rect(hi, Rect2i(0, 0, 800, 450), Vector2i(0, 0))
	if ji != null:
		ji.convert(Image.FORMAT_RGB8)
		img.blit_rect(ji, Rect2i(0, 0, 800, 450), Vector2i(800, 0))
	img.fill_rect(Rect2i(799, 0, 2, 450), Color(0, 0, 0))
	tex.texture = ImageTexture.create_from_image(img)
	var secs := (t - t0) / 1000.0
	cap.text = "LEFT: host game (Player 1)        RIGHT: joined game (Player 2)        fake round trip %d ms        %02d:%04.1f" % [lag, int(secs) / 60, fmod(secs, 60.0)]
	# a contact-sheet tile every 4 s
	if k % int(FPS * 4.0) == 0:
		var small := img.duplicate() as Image
		small.resize(SHEET_W, SHEET_H - 13, Image.INTERPOLATE_BILINEAR)
		var col := _sheet_n % SHEET_COLS
		var row := _sheet_n / SHEET_COLS
		if (row + 1) * SHEET_H <= sheet.get_height():
			sheet.blit_rect(small, Rect2i(0, 0, SHEET_W, SHEET_H - 13), Vector2i(col * SHEET_W, row * SHEET_H + 13))
		_sheet_n += 1
	k += 1
	return false
