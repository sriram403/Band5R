extends Control
## Standing before a stopped car: what your hand can tell its driver, one direction each way round a small car.
## Low in the middle of that player's view, only while a driver can see them. Also draws the key caps of every prompt.

const W := 384.0
const H := 222.0
const RED := Color(0.86, 0.08, 0.08)
const PLATE := Color(0.04, 0.04, 0.045, 0.74)
const LINGER := 1.7                      ## s the choice and the driver's answer stay up

var player: PlayerRig
var car: TrafficCar
var chosen := ""                         ## "on" / "back" / "left" / "right" (tests read these)
var answer := ""
var why := ""
var fill := 0.0                          ## how far E is held towards "back"
var can := {"on": true, "back": true, "left": true, "right": true}
var _press: Array = []
var _t := 0.0
var _stop := ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func tick(delta: float) -> void:
	_t = maxf(0.0, _t - delta)
	var c := player.current_target as TrafficCar if is_instance_valid(player.current_target) else null
	if c != null and player.prompt_text == "":
		c = null
	var jam := get_tree().get_first_node_in_group("jam") as JunctionJam
	var now: Array = jam._press.get(player, []) if jam != null else []
	if not now.is_empty() and is_instance_valid(now[0]):
		c = now[0]
		_press = now
		fill = clampf(float(now[1]) / JunctionJam.TAP, 0.0, 1.0)
		chosen = ""
		if float(now[3]) != 0.0:
			chosen = "right" if float(now[3]) > 0.0 else "left"
		elif now[2]:
			chosen = "back"
		_t = LINGER
	elif not _press.is_empty():
		if not _press[2]:
			chosen = "on"                    # let go early: a tap
		_press = []
		fill = 0.0
		_t = LINGER
	if c == null and _t > 0.0 and is_instance_valid(car) and player.prompt_text == "":
		c = car                              # he drives off: his answer stays a moment, unless something else is at hand
	if c != car:
		if now.is_empty():
			chosen = ""
			_t = 0.0
		car = c
	if _t <= 0.0:
		chosen = ""
	visible = car != null and player.seat == null and not player.phone_open and not player.map_open \
		and not player.plan_open and not player.journal_open
	if not visible:
		return
	_read()
	var k := clampf(get_parent_control().size.y / 640.0, 0.7, 1.0)      # one above the other: half as high
	scale = Vector2(k, k)
	size = Vector2(W, H)
	position = Vector2((get_parent_control().size.x - W * k) * 0.5, get_parent_control().size.y - H * k - 12.0)
	queue_redraw()


func _read() -> void:
	var knot: bool = car is JunctionJam.Car and car.knot
	var st: Dictionary = car.call("wave_state", player) if car.has_method("wave_state") else {}
	for d: String in can:
		can[d] = bool(st.get(d, true)) and not (knot and d in ["left", "right"])
	answer = str(st.get("answer", ""))
	why = str(st.get("why", ""))
	_stop = ""
	if knot:
		_stop = "Let go" if car.held_by == player else "Stop"
		if answer == "" and car.arm_t > 0.0:
			answer = "ok" if car.arm_yes else "no room"
	if chosen == "":
		answer = ""


func _draw() -> void:
	draw_style_box(_box(PLATE, 14), Rect2(0, 0, W, H))
	var e := player.dev.glyph("interact")
	var pad := player.dev.kind == InputDevice.Kind.PAD
	var mid := Vector2(W * 0.5, 102)
	# away from you is up, towards you is down
	_way("back", Vector2(mid.x, 28), Vector2.UP, [e], "hold", "Back")
	_way("on", Vector2(mid.x, 172), Vector2.DOWN, [e], "tap", "Come on")
	_way("left", Vector2(66, mid.y), Vector2.LEFT, [e, "<" if pad else "A"], "hold", "Left")
	_way("right", Vector2(W - 66, mid.y), Vector2.RIGHT, [e, ">" if pad else "D"], "hold", "Right")
	_car(mid)
	# the bottom line: his answer, or the raised hand
	var y := 205.0
	if answer == "ok":
		draw_polyline(PackedVector2Array([Vector2(mid.x - 12, y - 1), Vector2(mid.x - 3, y + 8), Vector2(mid.x + 14, y - 11)]), Color.WHITE, 4.0, true)
	elif answer != "":
		var said := "No room" + (": " + why if why != "" else "")
		said = said if text_w(said, 16) < W - 20 else why
		word(self, Vector2(mid.x - minf(text_w(said, 16), W - 20) * 0.5, y), said, 16, Color.WHITE, W - 20)
	elif _stop != "":
		var g := player.dev.glyph("tag")
		var x := mid.x - (cap_w(g, 24) + 8 + text_w(_stop, 16)) * 0.5
		x += cap(self, Vector2(x, y), g, 24) + 8
		word(self, Vector2(x, y), _stop, 16, Color.WHITE)


## One direction: its keys, how to press them and its word; red when it is the one you gave.
func _way(id: String, at: Vector2, to: Vector2, keys: Array, how: String, name_: String) -> void:
	var lit := chosen == id
	var a := 1.0 if can[id] or lit else 0.28
	var col := Color(1, 1, 1, a)
	var flat := to.x == 0.0
	var ww := text_w(name_, 20)
	var kw := text_w(how, 14) + 6.0
	for k: String in keys:
		kw += cap_w(k, 28) + 4.0
	var box := Vector2(kw + 6.0 + ww, 36) if flat else Vector2(maxf(kw, ww), 64)
	if lit:
		draw_style_box(_box(RED, 9), Rect2(at - box * 0.5 - Vector2(8, 2), box + Vector2(16, 4)))
	var x := at.x - box.x * 0.5
	var y := at.y
	if not flat:
		word(self, Vector2(at.x - ww * 0.5, at.y - 17), name_, 20, col)
		x = at.x - kw * 0.5
		y += 15
	word(self, Vector2(x, y), how, 14, Color(1, 1, 1, a * 0.85))
	x += text_w(how, 14) + 6.0
	for i in keys.size():
		var w := cap(self, Vector2(x, y), keys[i], 28, a)
		if id == "back" and fill > 0.0 and chosen in ["", "back"]:
			draw_arc(Vector2(x + w * 0.5, y), 20.0, -PI * 0.5, -PI * 0.5 + TAU * fill, 32, Color.WHITE if lit else RED, 4.0, true)
		x += w + 4.0
	if flat:
		word(self, Vector2(x + 6.0, y), name_, 20, col)
	# the arrow between the car and the word
	var tip := Vector2(W * 0.5, 102) + to * (43.0 if flat else 62.0)
	var side := Vector2(-to.y, to.x) * 8.0
	draw_colored_polygon(PackedVector2Array([tip + to * 8.0, tip - to * 3.0 + side, tip - to * 3.0 - side]), Color(RED, 1.0) if lit else col)


## A car from the front.
func _car(c: Vector2) -> void:
	var w := Color(0.93, 0.93, 0.93)
	var k := Color(0.07, 0.07, 0.08)
	for s: float in [-1.0, 1.0]:
		draw_rect(Rect2(c + Vector2(s * 30.0 - 7.0, 16), Vector2(14, 15)), Color(0.35, 0.35, 0.36))
	draw_colored_polygon(PackedVector2Array([c + Vector2(-24, -28), c + Vector2(24, -28), c + Vector2(34, -3), c + Vector2(-34, -3)]), w)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-20, -23), c + Vector2(20, -23), c + Vector2(27, -5), c + Vector2(-27, -5)]), k)
	draw_style_box(_box(w, 6), Rect2(c + Vector2(-40, -4), Vector2(80, 27)))
	draw_rect(Rect2(c + Vector2(-15, 7), Vector2(30, 7)), k)
	for s: float in [-1.0, 1.0]:
		draw_circle(c + Vector2(s * 28.0, 8), 6.5, k)
		draw_circle(c + Vector2(s * 28.0, 8), 4.5, Color.WHITE)


# --- key caps, shared with the prompt line

static func _box(col: Color, r: int) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = col
	b.set_corner_radius_all(r)
	return b


static func text_w(t: String, sz: int) -> float:
	return ThemeDB.fallback_font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x


## Text with its middle at `at.y`.
static func word(ci: CanvasItem, at: Vector2, t: String, sz: int, col: Color, most := -1.0) -> void:
	var f := ThemeDB.fallback_font
	ci.draw_string(f, at + Vector2(0, (f.get_ascent(sz) - f.get_descent(sz)) * 0.5), t, HORIZONTAL_ALIGNMENT_LEFT, most, sz, col)


static func cap_w(key: String, h: float) -> float:
	return h if key.length() == 1 else text_w(key, int(h * 0.6)) + 14.0


## A white key with its letter ("<" and ">": the stick pushed that way); returns its width.
static func cap(ci: CanvasItem, at: Vector2, key: String, h: float, a := 1.0) -> float:
	var w := cap_w(key, h)
	var r := Rect2(at.x, at.y - h * 0.5, w, h)
	var stick := key == "<" or key == ">"
	ci.draw_style_box(_box(Color(0.55, 0.55, 0.56, a), int(h * 0.5) if stick else 6), r)
	ci.draw_style_box(_box(Color(0.97, 0.97, 0.97, a), int(h * 0.5) if stick else 6), Rect2(r.position, Vector2(w, h - 3.0)))
	var ink := Color(0.05, 0.05, 0.05, a)
	if stick:
		var s := -1.0 if key == "<" else 1.0
		var c := r.position + Vector2(w * 0.5, h * 0.5 - 1.5)
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(s * 8, 0), c + Vector2(-s * 5, 7), c + Vector2(-s * 5, -7)]), ink)
	else:
		var sz := int(h * 0.64) if key.length() == 1 else int(h * 0.6)
		word(ci, Vector2(r.position.x + (w - text_w(key, sz)) * 0.5, at.y - 1.5), key, sz, ink)
	return w
