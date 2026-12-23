class_name PaperMap
extends Control

## A player's paper map, raised in front of their view: a picture of our own
## valley taken straight from above (the scenario map_bake takes it, once), with
## cloud over everything the players have not been to or read about (MapState).
## There is deliberately no "you are here", and nothing tells what is coming.
##
## While it is up, look input moves a pencil cursor instead of the camera, and
## the stamp keys place or take out the one shared pin. Zooming glides and keeps
## what is under the pencil under the pencil; near the sheet's edge the pencil
## pushes the view along, never past the paper.

const PICTURE := "res://scenes/map/valley_from_above.res"
const PAPER := Color(0.93, 0.93, 0.92)
const INK := Color(0.09, 0.09, 0.10)
const RED := Color(0.85, 0.12, 0.10)
const ZOOM_MAX := 6.0
const EDGE := 0.12                    ## the pencil keeps this far inside the sheet when zoomed

static var picture: Texture2D = null

var state: MapState
var cursor := Vector2(0.5, 0.5)       ## in map units, 0..1 across the paper
var stamp_index := 0
var zoom := 1.0                       ## where the zoom is going: 1 = whole valley, up to ZOOM_MAX
var shown_zoom := 1.0                 ## what is drawn now, gliding to `zoom`
var view_center := Vector2(0.5, 0.5)  ## paper point shown in the middle when zoomed
var put_away_key := "M"               ## this player's own key (set when raised)
var _font: Font
var _sheet: ColorRect
var _ink: Control
var _mat: ShaderMaterial


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_font = ThemeDB.fallback_font
	if picture == null and ResourceLoader.exists(PICTURE):
		ResourceLoader.load_threaded_request(PICTURE)
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/map_sheet.gdshader")
	_sheet = ColorRect.new()
	_sheet.material = _mat
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sheet)
	_ink = Control.new()
	_ink.clip_contents = true
	_ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ink.draw.connect(_draw_ink)
	add_child(_ink)
	visibility_changed.connect(_on_shown)
	if state:
		state.changed.connect(queue_redraw)


func bind(s: MapState) -> void:
	state = s
	if is_inside_tree():
		state.changed.connect(queue_redraw)


func _on_shown() -> void:
	if not visible:
		return
	if picture == null and ResourceLoader.exists(PICTURE):
		picture = ResourceLoader.load_threaded_get(PICTURE) as Texture2D
		if picture == null:
			picture = load(PICTURE) as Texture2D
	shown_zoom = zoom
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var was := Vector3(view_center.x, view_center.y, shown_zoom)
	if shown_zoom != zoom:
		var next := exp(lerpf(log(shown_zoom), log(zoom), 1.0 - exp(-delta * 12.0)))
		if absf(next - zoom) < 0.002 * zoom:
			next = zoom
		view_center = cursor - (cursor - view_center) * (shown_zoom / next)
		shown_zoom = next
	_keep_on_paper()
	if was != Vector3(view_center.x, view_center.y, shown_zoom):
		queue_redraw()


## The pencil inside the sheet's edge, then the view inside the paper.
func _keep_on_paper() -> void:
	var half := 0.5 / shown_zoom
	var room := Vector2.ONE * half * (1.0 - 2.0 * EDGE)
	view_center = view_center.clamp(cursor - room, cursor + room)
	view_center = view_center.clamp(Vector2(half, half), Vector2(1.0 - half, 1.0 - half))


# --- geometry ------------------------------------------------------------------

## The paper's rectangle inside this control (square, centred, on whole pixels).
func paper_rect() -> Rect2:
	var s := floorf(minf(size.x * 0.94, size.y * 0.90))
	return Rect2(((size - Vector2(s, s)) * 0.5).floor(), Vector2(s, s))


## Paper point (0..1) to screen, through the current zoom.
func paper_to_screen(u: Vector2) -> Vector2:
	var r := paper_rect()
	return r.position + ((u - view_center) * shown_zoom + Vector2(0.5, 0.5)) * r.size


func world_to_map(p: Vector2) -> Vector2:
	var b := MapState.BOUNDS
	return paper_to_screen((p - b.position) / b.size)


## Zoom about the pencil; the picture glides there (_process).
func zoom_by(f: float) -> void:
	zoom = clampf(zoom * f, 1.0, ZOOM_MAX)


func map_to_world(u: Vector2) -> Vector2:
	var b := MapState.BOUNDS
	return b.position + Vector2(u.x * b.size.x, u.y * b.size.y)


func cursor_world() -> Vector2:
	return map_to_world(cursor)


func current_stamp() -> String:
	return MapState.STAMP_TYPES[stamp_index]


## Move the pencil by a pixel delta (mouse) or a scaled stick delta.
func move_cursor(px: Vector2) -> void:
	if px == Vector2.ZERO:
		return
	cursor += px / paper_rect().size / zoom
	cursor = cursor.clamp(Vector2(0.01, 0.01), Vector2(0.99, 0.99))
	queue_redraw()


func cycle_stamp(dir: int) -> void:
	stamp_index = wrapi(stamp_index + dir, 0, MapState.STAMP_TYPES.size())
	queue_redraw()


## Pin the napin at the pencil (moving it if it's elsewhere). False with no
## napin yet.
func place_stamp() -> bool:
	if not state.napin:
		return false
	state.add_stamp(current_stamp(), cursor_world())
	return true


func remove_stamp() -> bool:
	# "near" in world metres, scaled so it feels the same size on the paper
	# at any zoom (zoomed in, 120 m would reach stamps well away from the pencil)
	return state.remove_stamp_near(cursor_world(), MapState.BOUNDS.size.x * 0.03 / zoom)


# --- drawing -------------------------------------------------------------------

func _draw() -> void:
	if state == null or not visible:
		return
	# dim the world behind the sheet a little
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.25))
	var r := paper_rect()
	draw_rect(r.grow(10), PAPER)
	draw_rect(r.grow(10), INK, false, 2.0)
	_sheet.position = r.position
	_sheet.size = r.size
	_ink.position = r.position
	_ink.size = r.size
	_mat.set_shader_parameter("picture", picture)
	_mat.set_shader_parameter("has_picture", picture != null and not Landscape.height_fn.is_valid())   # a gym is another ground
	_mat.set_shader_parameter("cloud", state.cloud())
	_mat.set_shader_parameter("centre", view_center)
	_mat.set_shader_parameter("zoom", shown_zoom)
	_ink.queue_redraw()
	draw_string_outline(_font, Vector2(r.position.x, r.end.y + 30), "[%s] put away" % put_away_key, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, INK)
	draw_string(_font, Vector2(r.position.x, r.end.y + 30), "[%s] put away" % put_away_key, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)


## What is drawn on the sheet by hand: names, the pin, north, the pencil. All one size at any zoom.
func _draw_ink() -> void:
	if state == null:
		return
	var o := paper_rect().position
	for m in state.landmarks:
		if m["revealed"]:
			_label((world_to_map(m["pos"]) - o).round(), m["label"])
	for s in state.stamps:
		_pin(world_to_map(s["pos"]) - o)
	var n := Vector2(_ink.size.x - 32, 40)
	_ink.draw_circle(n + Vector2(0, 2), 25.0, Color(PAPER, 0.85), true, -1.0, true)
	_ink.draw_colored_polygon(PackedVector2Array([n + Vector2(0, -20), n + Vector2(-7, -3), n + Vector2(7, -3)]), INK)
	_ink.draw_string(_font, n + Vector2(-6, 17), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, INK)
	var cp := paper_to_screen(cursor) - o
	if state.napin:
		_pin(cp + Vector2(20, -4), 0.6)
	for w in [[PAPER, 5.0], [INK, 2.0]]:
		_ink.draw_line(cp + Vector2(-11, 0), cp + Vector2(11, 0), w[0], w[1])
		_ink.draw_line(cp + Vector2(0, -11), cp + Vector2(0, 11), w[0], w[1])


func _label(p: Vector2, text: String) -> void:
	_ink.draw_string_outline(_font, p + Vector2(9, 5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, PAPER)
	_ink.draw_string(_font, p + Vector2(9, 5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, INK)


## A pin stuck in the paper: its point is the place.
func _pin(p: Vector2, alpha := 1.0) -> void:
	_ink.draw_line(p, p + Vector2(0, -16), Color(INK, alpha), 2.0, true)
	_ink.draw_circle(p + Vector2(0, -20), 8.0, Color(PAPER, alpha), true, -1.0, true)
	_ink.draw_circle(p + Vector2(0, -20), 6.5, Color(RED, alpha), true, -1.0, true)
