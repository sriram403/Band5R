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
const FAINT := Color(0.50, 0.50, 0.52)     ## known, but nobody has been there
const ZOOM_MAX := 6.0
const ZOOM_HOME := 4.5                ## the first look: your own home and the lanes round it
const DRAG_PX := 7.0                  ## the hand moved less than this: a click, not a drag
const EDGE := 0.04                    ## the pencil keeps this far inside the sheet when zoomed

static var picture: Texture2D = null

var state: MapState
var cursor := Vector2(0.5, 0.5)       ## in map units, 0..1 across the paper
var stamp_index := 0
var zoom := 1.0                       ## where the zoom is going: 1 = whole valley, up to ZOOM_MAX
var shown_zoom := 1.0                 ## what is drawn now, gliding to `zoom`
var view_center := Vector2(0.5, 0.5)  ## paper point shown in the middle when zoomed
var put_away_key := "M"               ## this player's own key (set when raised)
var homed := false                    ## the first look at home is set; later it opens where you left it
var looking := false                  ## over the partner's shoulder: nothing can be pinned
var grabbed := false                  ## the paper is held: the pencil takes it along
var drag_px := 0.0                    ## how far it was dragged since it was grabbed
var in_hands_of: PaperMap = null      ## this one is the sheet in somebody's hands, copying their view
var _copied := []                     ## what that sheet showed when it was copied last
var placed_labels: Array[Rect2] = []  ## the names drawn last (tests)
var _font: Font
var _sheet: ColorRect
var _ink: Control
var _mat: ShaderMaterial


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)      # the anchors alone keep the size it has: none, for the sheet in the hands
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
	if in_hands_of != null:
		var o := in_hands_of
		var now := [o.view_center, o.shown_zoom, o.cursor, size]
		if now != _copied and size.y >= 1.0:
			_copied = now
			copy_view(o)
			_keep_on_paper()                # the holder's sheet may be wider than this one: their pencil stays on it
			queue_redraw()
		return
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
	var half := _half()
	var room := half * (1.0 - 2.0 * EDGE)
	view_center = view_center.clamp(cursor - room, cursor + room)
	view_center = view_center.clamp(half, Vector2.ONE - half)


# --- geometry ------------------------------------------------------------------

## The paper's rectangle inside this control (centred, on whole pixels): square, but in a low, wide view (one player
## above the other) it is opened wider as you zoom in, never wider than the paper.
func paper_rect() -> Rect2:
	if in_hands_of != null:
		return Rect2(Vector2.ZERO, size)
	var s := floorf(minf(size.x * 0.94, size.y * 0.90))
	var w := s
	if PlayerHUD.is_low(size):
		w = floorf(clampf(s * shown_zoom, s, maxf(s, size.x * 0.56)))
	return Rect2(((size - Vector2(w, s)) * 0.5).floor(), Vector2(w, s))


## Half of what the sheet shows, in paper units.
func _half() -> Vector2:
	var r := paper_rect()
	return Vector2(minf(r.size.x / r.size.y, shown_zoom), 1.0) * 0.5 / shown_zoom


## Paper point (0..1) to screen, through the current zoom.
func paper_to_screen(u: Vector2) -> Vector2:
	var r := paper_rect()
	return r.get_center() + (u - view_center) * shown_zoom * r.size.y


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


## The first look: your own home, close.
func go_home(player_index: int) -> void:
	homed = true
	if state == null:
		return
	for m in state.landmarks:
		if m["id"] == ("homestead" if player_index == 0 else "p2_home"):
			cursor = ((m["pos"] as Vector2) - MapState.BOUNDS.position) / MapState.BOUNDS.size
			view_center = cursor
			zoom = ZOOM_HOME
			shown_zoom = zoom


func copy_view(o: PaperMap) -> void:
	cursor = o.cursor
	view_center = o.view_center
	zoom = o.zoom
	shown_zoom = o.shown_zoom


## The stick slides the view, the pencil riding in the middle of it.
func pan(px: Vector2) -> void:
	var was := cursor
	move_cursor(px)
	view_center += cursor - was


func grab() -> void:
	grabbed = true
	drag_px = 0.0


## Let go. True if it was only a click.
func let_go() -> bool:
	var click := grabbed and drag_px < DRAG_PX
	grabbed = false
	return click


## Move the pencil by a pixel delta (mouse) or a scaled stick delta.
func move_cursor(px: Vector2) -> void:
	if px == Vector2.ZERO:
		return
	if grabbed:
		# the paper goes with the hand; what it cannot follow (its edge) slides under the pencil
		drag_px += px.length()
		if drag_px < DRAG_PX:
			return
		var du := px / paper_rect().size.y / shown_zoom
		var half := _half()
		var to := (view_center - du).clamp(half, Vector2.ONE - half)
		cursor = (cursor + du + (to - view_center)).clamp(Vector2(0.01, 0.01), Vector2(0.99, 0.99))
		view_center = to
		queue_redraw()
		return
	cursor += px / paper_rect().size.y / zoom
	cursor = cursor.clamp(Vector2(0.01, 0.01), Vector2(0.99, 0.99))
	queue_redraw()


func cycle_stamp(dir: int) -> void:
	stamp_index = wrapi(stamp_index + dir, 0, MapState.STAMP_TYPES.size())
	queue_redraw()


## Pin the napin at the pencil (moving it if it's elsewhere). False with no
## napin yet.
func place_stamp() -> bool:
	if not state.napin or looking:
		return false
	state.add_stamp(current_stamp(), cursor_world())
	return true


func remove_stamp() -> bool:
	if looking:
		return false
	# "near" in world metres, scaled so it feels the same size on the paper
	# at any zoom (zoomed in, 120 m would reach stamps well away from the pencil)
	return state.remove_stamp_near(cursor_world(), MapState.BOUNDS.size.x * 0.03 / zoom)


# --- drawing -------------------------------------------------------------------

func _draw() -> void:
	if state == null or not visible:
		return
	# dim the world behind the sheet a little
	var r := paper_rect()
	if in_hands_of == null:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.25))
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
	_mat.set_shader_parameter("wide", r.size.x / r.size.y)
	_ink.queue_redraw()
	if in_hands_of != null:
		return
	var under := Vector2(r.position.x, r.end.y + 30) if not PlayerHUD.is_low(size) else Vector2(r.end.x + 26, r.end.y)      # no room under it
	draw_string_outline(_font, under, "[%s] put away" % put_away_key, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, INK)
	draw_string(_font, under, "[%s] put away" % put_away_key, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)


## What is drawn on the sheet by hand: names, the pin, north, the pencil. All one size at any zoom.
func _draw_ink() -> void:
	if state == null:
		return
	var o := paper_rect().position
	_draw_places(o)
	for s in state.stamps:
		_pin(world_to_map(s["pos"]) - o)
	var n := Vector2(_ink.size.x - 32, 40)
	_ink.draw_circle(n + Vector2(0, 2), 25.0, Color(PAPER, 0.85), true, -1.0, true)
	_ink.draw_colored_polygon(PackedVector2Array([n + Vector2(0, -20), n + Vector2(-7, -3), n + Vector2(7, -3)]), INK)
	_ink.draw_string(_font, n + Vector2(-6, 17), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, INK)
	var cp := paper_to_screen(cursor) - o
	if state.napin and not looking:
		_pin(cp + Vector2(20, -4), 0.6)
	for w in [[PAPER, 5.0], [INK, 2.0]]:
		_ink.draw_line(cp + Vector2(-11, 0), cp + Vector2(11, 0), w[0], w[1])
		_ink.draw_line(cp + Vector2(0, -11), cp + Vector2(0, 11), w[0], w[1])


## Roads, places and names, dark on the washed picture; the same size at any zoom.
func _draw_places(o: Vector2) -> void:
	var k := clampf(_ink.size.y / 900.0, 0.8, 1.15)
	_ink.draw_rect(Rect2(Vector2.ZERO, _ink.size), Color(1, 1, 1, 0.42))      # light paper: the ink stands out
	for pass_i in 2:
		for r in state.roads:
			var pts: PackedVector2Array = r["pts"]
			var chunks: Array = r["chunks"]
			var run := PackedVector2Array()
			for c in chunks.size() + 1:
				if c < chunks.size() and chunks[c]:
					for i in range(c * MapState.ROAD_CHUNK, mini((c + 1) * MapState.ROAD_CHUNK + 1, pts.size()), 3):
						run.append(world_to_map(pts[i]) - o)
					continue
				if run.size() > 1:
					_ink.draw_polyline(run, PAPER if pass_i == 0 else INK, (8.0 if pass_i == 0 else 4.0) * k, true)
				run = PackedVector2Array()
	var goal := state.goal_id()
	var rows: Array = []
	for m in state.landmarks:
		if m["revealed"]:
			var been := state.visited(m)
			var rank := 3 if been else 4
			if m["id"] == goal:
				rank = 0
			elif m["id"] in ["homestead", "p2_home"]:
				rank = 1
			elif m["id"] == "windmill":
				rank = 2
			rows.append([rank, m, world_to_map(m["pos"]) - o, been or m["id"] == "windmill"])
	rows.sort_custom(func(a, b): return a[0] < b[0])
	var rad := 21.0 * k
	var sheet := Rect2(Vector2.ZERO, _ink.size)
	var taken: Array[Rect2] = [Rect2(_ink.size.x - 62, 8, 62, 66)]      # the north arrow
	var discs: Array = []
	placed_labels.clear()
	for row in rows:
		var p: Vector2 = row[2]
		if not sheet.grow(rad).has_point(p):
			continue
		var box := Rect2(p - Vector2(rad, rad), Vector2(rad, rad) * 2.0)
		if taken.any(func(t: Rect2) -> bool: return t.intersects(box)):
			_ink.draw_circle(p, 6.0 * k, PAPER, true, -1.0, true)      # no room at this zoom: a dot, zoom in for it
			_ink.draw_circle(p, 4.0 * k, INK, true, -1.0, true)
			continue
		taken.append(box)
		discs.append(row)
	var fs := int(19 * k)
	for row in discs:
		var p: Vector2 = row[2]
		var is_goal: bool = row[0] == 0
		var ink := INK if row[3] else FAINT
		_ink.draw_circle(p, rad + 2.0, RED if is_goal else ink, true, -1.0, true)
		_ink.draw_circle(p, rad - (2.0 if is_goal else 0.5), Color.WHITE, true, -1.0, true)
		_picto(String(row[1]["icon"]), p, rad * 0.68, ink)
		var text := String(row[1]["label"])
		var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 10.0
		var h := fs + 7.0
		for at: Vector2 in [p + Vector2(rad + 5, -h * 0.5), p + Vector2(-rad - 5 - w, -h * 0.5), p + Vector2(-w * 0.5, rad + 4), p + Vector2(-w * 0.5, -rad - 4 - h)]:
			var box := Rect2(at, Vector2(w, h))
			if not sheet.encloses(box) or taken.any(func(t: Rect2) -> bool: return t.intersects(box)):
				continue
			taken.append(box)
			placed_labels.append(box)
			_ink.draw_rect(box, Color(1, 1, 1, 0.92))
			_ink.draw_string(_font, at + Vector2(5, fs), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, RED if is_goal else ink)
			_ink.draw_string(_font, at + Vector2(5.6, fs), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, RED if is_goal else ink)
			break


## A place as it looks from the road, in one ink. `s` = half its size.
func _picto(kind: String, p: Vector2, s: float, ink: Color) -> void:
	var poly := func(a: Array, c := ink) -> void:
		var out := PackedVector2Array()
		for v: Vector2 in a:
			out.append(p + v * s)
		_ink.draw_colored_polygon(out, c)
	var line := func(a: Vector2, b: Vector2, w := 0.18, c := ink) -> void:
		_ink.draw_line(p + a * s, p + b * s, c, w * s, true)
	var box := func(x: float, y: float, w: float, h: float, c := ink) -> void:
		_ink.draw_rect(Rect2(p + Vector2(x, y) * s, Vector2(w, h) * s), c)
	var dot := func(at: Vector2, r: float, c := ink) -> void:
		_ink.draw_circle(p + at * s, r * s, c, true, -1.0, true)
	var W := Color.WHITE
	match kind:
		"home1", "home2", "house":
			box.call(0.4, -0.9, 0.25, 0.6)
			poly.call([Vector2(0, -1), Vector2(1.05, -0.05), Vector2(-1.05, -0.05)])
			box.call(-0.75, -0.06, 1.5, 0.95)
			if kind == "house":
				box.call(-0.2, 0.3, 0.4, 0.59, W)
			else:
				var fs := int(s * 1.05)
				var t := "1" if kind == "home1" else "2"
				var w := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				_ink.draw_string(_font, p + Vector2(-w * 0.5, s * 0.8), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, W)
		"windmill":
			poly.call([Vector2(-0.22, -0.3), Vector2(0.22, -0.3), Vector2(0.5, 1), Vector2(-0.5, 1)])
			for i in 4:
				var d := Vector2.from_angle(PI * 0.25 + PI * 0.5 * i)
				var n := d.orthogonal() * 0.3
				var hub := Vector2(0, -0.3)
				line.call(hub, hub + d * 0.95, 0.12)
				poly.call([hub + d * 0.25, hub + d * 0.95, hub + d * 0.95 + n, hub + d * 0.25 + n])
			dot.call(Vector2(0, -0.3), 0.17, W)
		"fuel":
			box.call(-0.7, -0.9, 0.95, 1.8)
			box.call(-0.5, -0.68, 0.55, 0.45, W)
			line.call(Vector2(0.25, 0.1), Vector2(0.65, 0.1))
			line.call(Vector2(0.65, 0.1), Vector2(0.65, -0.55))
			line.call(Vector2(0.65, -0.55), Vector2(0.35, -0.85))
		"barn":
			poly.call([Vector2(-0.95, 0.9), Vector2(-0.95, -0.2), Vector2(-0.55, -0.75), Vector2(0, -1), Vector2(0.55, -0.75), Vector2(0.95, -0.2), Vector2(0.95, 0.9)])
			box.call(-0.45, 0.0, 0.9, 0.9, W)
			line.call(Vector2(-0.45, 0), Vector2(0.45, 0.9), 0.13)
			line.call(Vector2(0.45, 0), Vector2(-0.45, 0.9), 0.13)
		"tower":
			poly.call([Vector2(0, -1), Vector2(0.75, -0.6), Vector2(-0.75, -0.6)])
			box.call(-0.5, -0.6, 1.0, 0.55)
			line.call(Vector2(-0.35, 0), Vector2(-0.65, 1), 0.16)
			line.call(Vector2(0.35, 0), Vector2(0.65, 1), 0.16)
			line.call(Vector2(-0.45, 0.3), Vector2(0.6, 0.85), 0.1)
			line.call(Vector2(0.45, 0.3), Vector2(-0.6, 0.85), 0.1)
		"tank":
			box.call(-0.7, -0.85, 1.4, 0.95)
			for x: float in [-0.5, 0.0, 0.5]:
				line.call(Vector2(x, 0), Vector2(x, 0.95), 0.15)
			dot.call(Vector2(0, -0.28), 0.22, W)
			poly.call([Vector2(0, -0.75), Vector2(0.19, -0.36), Vector2(-0.19, -0.36)], W)
		"mast":
			line.call(Vector2(0, -0.9), Vector2(-0.5, 1), 0.14)
			line.call(Vector2(0, -0.9), Vector2(0.5, 1), 0.14)
			line.call(Vector2(-0.2, 0), Vector2(0.4, 0.6), 0.1)
			line.call(Vector2(0.2, 0), Vector2(-0.4, 0.6), 0.1)
			for a: float in [0.0, PI]:
				for r: float in [0.45, 0.8]:
					_ink.draw_arc(p + Vector2(0, -0.6) * s, r * s, a - 0.6, a + 0.6, 10, ink, 0.13 * s, true)
		"bridge", "span":
			box.call(-1, -0.25, 2, 0.25)
			for x: float in [-0.6, 0.45]:
				box.call(x, -0.8 if kind == "span" else -0.25, 0.16, 1.4 if kind == "span" else 0.85)
			if kind == "bridge":
				box.call(-0.2, -0.3, 0.42, 0.35, W)      # the gap
			_waves(p + Vector2(0, 0.8) * s, s, ink)
		"wreck":
			poly.call([Vector2(-1, 0.4), Vector2(-0.95, -0.05), Vector2(-0.55, -0.15), Vector2(-0.3, -0.6), Vector2(0.4, -0.6), Vector2(0.65, -0.1), Vector2(1, 0), Vector2(1, 0.4)])
			dot.call(Vector2(-0.5, 0.45), 0.27)
			dot.call(Vector2(0.55, 0.45), 0.27)
			line.call(Vector2(-0.15, -0.5), Vector2(0.15, 0.3), 0.1, W)
		"roses":
			for i in 5:
				dot.call(Vector2.from_angle(TAU * i / 5.0 - PI * 0.5) * 0.55, 0.4)
			dot.call(Vector2.ZERO, 0.27, W)
		"dock":
			box.call(-0.9, -0.45, 1.4, 0.24)
			for x: float in [-0.7, 0.2]:
				box.call(x, -0.45, 0.16, 0.8)
			_waves(p + Vector2(0, 0.65) * s, s, ink)
		"beach":
			dot.call(Vector2(0.3, -0.45), 0.36)
			_waves(p + Vector2(0, 0.25) * s, s, ink)
			_waves(p + Vector2(0, 0.7) * s, s, ink)
		"boat":
			poly.call([Vector2(-1, 0.25), Vector2(1, 0.25), Vector2(0.6, 0.8), Vector2(-0.6, 0.8)])
			line.call(Vector2(0, 0.3), Vector2(0, -0.95), 0.13)
			poly.call([Vector2(0.12, -0.85), Vector2(0.8, 0.1), Vector2(0.12, 0.1)])
		"salt":
			poly.call([Vector2(-1, 0.7), Vector2(-0.4, -0.5), Vector2(0.2, 0.7)])
			poly.call([Vector2(0, 0.7), Vector2(0.5, -0.1), Vector2(1, 0.7)])
		"tunnel":
			dot.call(Vector2(0, -0.05), 0.9)
			box.call(-0.9, -0.05, 1.8, 0.9)
			dot.call(Vector2(0, 0.1), 0.5, W)
			box.call(-0.5, 0.1, 1.0, 0.75, W)
		_:
			box.call(-0.95, -0.8, 1.9, 1.0)
			box.call(-0.7, -0.55, 1.4, 0.14, W)
			box.call(-0.7, -0.25, 0.9, 0.14, W)
			box.call(-0.6, 0.2, 0.16, 0.75)
			box.call(0.44, 0.2, 0.16, 0.75)


func _waves(c: Vector2, s: float, ink: Color) -> void:
	var pts := PackedVector2Array()
	for i in 17:
		pts.append(c + Vector2(-0.95 + i * 1.9 / 16.0, sin(i * PI * 0.5) * 0.12) * s)
	_ink.draw_polyline(pts, ink, 0.15 * s, true)


## A pin stuck in the paper: its point is the place.
func _pin(p: Vector2, alpha := 1.0) -> void:
	_ink.draw_line(p, p + Vector2(0, -16), Color(INK, alpha), 2.0, true)
	_ink.draw_circle(p + Vector2(0, -20), 8.0, Color(PAPER, alpha), true, -1.0, true)
	_ink.draw_circle(p + Vector2(0, -20), 6.5, Color(RED, alpha), true, -1.0, true)
