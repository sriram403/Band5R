extends Control
## Standing before a stopped car: what your hand can tell its driver, six signs round a small car, picked with the mouse.
## Low in the middle of that player's view, only while a driver can see them. Also draws the key caps of every prompt.

const W := 384.0
const H := 252.0
const RED := Color(0.86, 0.08, 0.08)
const PLATE := Color(0.04, 0.04, 0.045, 0.74)
const LINGER := 1.7                      ## s the choice and the driver's answer stay up

var player: PlayerRig
var car: TrafficCar
var chosen := ""                         ## "on" / "back" / "left" / "right" / "uleft" / "uright" (tests read these)
var answer := ""
var why := ""
var can := {"on": true, "back": true, "left": true, "right": true, "uleft": true, "uright": true}
var shown := {"on": true, "back": true, "left": false, "right": false, "uleft": false, "uright": false}      ## drawn at all
var _look_in := 0.0                      ## s until the jam is asked again
var _held := false
var _t := 0.0
var _stop := ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func tick(delta: float) -> void:
	_t = maxf(0.0, _t - delta)
	var c := player.current_target as TrafficCar if is_instance_valid(player.current_target) else null
	var jam := get_tree().get_first_node_in_group("jam") as JunctionJam
	var now: Array = jam._press.get(player, []) if jam != null else []
	if c != null and (player.prompt_text == "" or c is JunctionJam.Car and jam.at_window(player, c)):
		c = null
	if now.is_empty() and jam != null and jam.by_phone_man(player):
		_t = 0.0                             # close to the one on his phone nothing lingers: first he has to look up
		_held = false
	if not now.is_empty() and is_instance_valid(now[0]):
		c = now[0]
		chosen = now[2]
		_held = true
		_t = LINGER
	elif _held:
		_held = false
		chosen = str(jam.given.get(player, "")) if jam != null else ""
		_t = LINGER
	if c == null and _t > 0.0 and is_instance_valid(car) and player.prompt_text == "":
		c = car                              # he drives off: his answer stays a moment, unless something else is at hand
	if c != car:
		if now.is_empty():
			chosen = ""
			_t = 0.0
		car = c
		_look_in = 0.0
		for d: String in shown:
			shown[d] = false
	_look_in -= delta
	if _t <= 0.0:
		chosen = ""
	visible = car != null and player.seat == null and not player.phone_open and not player.map_open \
		and not player.plan_open and not player.journal_open
	if not visible:
		return
	_read()
	size = Vector2(W, H)
	var view := get_parent_control().size
	# one above the other the view is low: the card stands beside the car, as large as ever, instead of over it
	position = Vector2(view.x * 0.5 + (130.0 if PlayerHUD.is_low(view) else -W * 0.5), view.y - H - 12.0)
	queue_redraw()


func _read() -> void:
	var knot: bool = car is JunctionJam.Car and car.knot
	_stop = ""
	if knot:                                 # go on or back, nothing else; grey: it would not move him now, but he says why
		if _look_in <= 0.0:
			_look_in = 0.2
			for d: String in can:
				can[d] = d in ["on", "back"] and (car.jam as JunctionJam).works(car, JunctionJam.ON if d == "on" else JunctionJam.BACK)
			why = car._why_not(chosen == "on")
		answer = ""
		if car.arm_t > 0.0:
			answer = "ok" if car.arm_yes else "no room" if not why.begins_with("no room") else ""      # else his own words say it
	else:
		var st: Dictionary = car.wave_state(player)
		for d: String in can:
			can[d] = bool(st[d])
		answer = str(st["answer"])
		why = str(st["why"])
	for d: String in shown:                  # what was picked stays while he does it
		shown[d] = d in ["on", "back"] if knot else can[d] or (chosen == d and shown[d]) or Plant.on("card_all")
	if chosen == "":
		answer = ""


func _draw() -> void:
	draw_style_box(_box(Color(PLATE, 0.92), 14), Rect2(0, 0, W, H))
	var mid := Vector2(W * 0.5, 104)
	# the hand: where the mouse has got to (under the words)
	if _held:
		var at := mid + player.guide_cursor / PlayerRig.WHEEL_PICK * Vector2(128, 78)
		draw_circle(at, 7.0, Color(0.05, 0.05, 0.05))
		draw_circle(at, 5.0, Color.WHITE)
	for id: String in SIGNS:
		if shown[id]:
			_sign(id, SIGNS[id][0], SIGNS[id][1])
	_car(mid)
	_keys(198.0)
	# the bottom line: his answer, or the raised hand
	var y := 233.0
	if answer == "ok":
		draw_polyline(PackedVector2Array([Vector2(mid.x - 12, y - 1), Vector2(mid.x - 3, y + 8), Vector2(mid.x + 14, y - 11)]), Color.WHITE, 4.0, true)
	elif answer != "":
		var said := "No room" + (": " + why if why != "" else "")
		said = said if text_w(said, 16) < W - 20 else why
		word(self, Vector2(mid.x - minf(text_w(said, 16), W - 20) * 0.5, y), said, 16, Color.WHITE, W - 20)
	elif why != "" and not shown.values().has(true):
		word(self, Vector2(mid.x - text_w(why, 16) * 0.5, y), why, 16, Color.WHITE)
	elif _stop != "":
		var g := player.dev.glyph("tag")
		var x := mid.x - (cap_w(g, 24) + 8 + text_w(_stop, 16)) * 0.5
		x += cap(self, Vector2(x, y), g, 24) + 8
		word(self, Vector2(x, y), _stop, 16, Color.WHITE)


## Where each sign stands, and its word.
const SIGNS := {
	"back": [Vector2(192, 26), "Back"], "on": [Vector2(192, 168), "Come on"],
	"left": [Vector2(62, 104), "Left"], "right": [Vector2(322, 104), "Right"],
	"uleft": [Vector2(62, 38), "U-turn"], "uright": [Vector2(322, 38), "U-turn"]}


## One sign: an arrow and its word; red when it is the one you point at.
func _sign(id: String, at: Vector2, name_: String) -> void:
	var lit := chosen == id
	var col := Color(1, 1, 1, 1.0 if can[id] or lit else 0.28)
	var ww := text_w(name_, 18)
	var wide := ww + 34.0
	if lit:
		draw_style_box(_box(RED, 9), Rect2(at - Vector2(wide * 0.5 + 8, 18), Vector2(wide + 16, 36)))
	var right := id.ends_with("right")
	var a := at + Vector2(wide * 0.5 - 11.0 if right else 11.0 - wide * 0.5, 0)
	word(self, Vector2(at.x - wide * 0.5 if right else at.x + wide * 0.5 - ww, at.y), name_, 18, col)
	if id.begins_with("u"):
		var s := 1.0 if right else -1.0           # up, over and down again on that side
		var line := PackedVector2Array([a + Vector2(-6 * s, 11)])
		for k in 9:
			var t := PI * float(k) / 8.0
			line.append(a + Vector2(-6.0 * cos(t) * s, -3.0 - 6.0 * sin(t)))
		draw_polyline(line, col, 3.5, true)
		_tip(a + Vector2(6 * s, 5), Vector2.DOWN, col)
		return
	var to: Vector2 = {"back": Vector2.UP, "on": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}[id]
	draw_line(a - to * 10.0, a + to * 2.0, col, 3.5, true)
	_tip(a + to * 4.0, to, col)


func _tip(at: Vector2, to: Vector2, col: Color) -> void:
	var side := Vector2(-to.y, to.x) * 7.0
	draw_colored_polygon(PackedVector2Array([at + to * 7.0, at - to * 3.0 + side, at - to * 3.0 - side]), col)


## The one way to press: "hold E + mouse".
func _keys(y: float) -> void:
	var e := player.dev.glyph("interact")
	var grey := Color(1, 1, 1, 0.85)
	var x := W * 0.5 - (text_w("hold", 14) + text_w("+", 14) + cap_w(e, 24) + 18.0 + 24.0) * 0.5
	for how: String in ["hold"]:
		word(self, Vector2(x, y), how, 14, grey)
		x += text_w(how, 14) + 6.0
		x += cap(self, Vector2(x, y), e, 24) + 6.0
	word(self, Vector2(x, y), "+", 14, grey)
	x += text_w("+", 14) + 6.0
	if player.dev.kind == InputDevice.Kind.PAD:      # the right stick from above
		draw_arc(Vector2(x + 12, y), 11.0, 0.0, TAU, 28, grey, 2.0, true)
		draw_circle(Vector2(x + 12, y), 6.5, grey)
		return
	draw_style_box(_box(Color(0.97, 0.97, 0.97), 8), Rect2(x + 2, y - 12, 17, 24))
	draw_line(Vector2(x + 10.5, y - 12), Vector2(x + 10.5, y - 2), Color(0.05, 0.05, 0.05), 1.5)
	draw_line(Vector2(x + 2, y - 2), Vector2(x + 19, y - 2), Color(0.05, 0.05, 0.05), 1.5)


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
