extends Control
## What this player's own character is thinking, in a white thought bubble low in the middle of their view (the user,
## 2026-12-24: "the character themselves should say maybe it's in neutral"). PlayerRig.think() sets it.
## It thinks: first only dots, then the words come one by one, with a rest at every "..." (the user, List 14). The time
## a thought stays runs from its last word.

const SIZE := 22
const INK := Color(0.07, 0.07, 0.08)

var player: PlayerRig
var _a := 0.0
var _text := ""
var _key := ""
var _said := 0                   ## letters out so far
var _next := 0.0                 ## s until the next word
var _wide := 0.0                 ## the plate grows with the words

const PONDER := 0.7              ## s of dots before the first word
const WORD := 0.15               ## s from word to word
const REST := 0.55               ## s more after "..."
const STOP := 0.25               ## s more after . ? , !


func _init() -> void:
	name = "ThoughtBubble"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false


func tick(delta: float) -> void:
	var on := player.thought_t > 0.0 and not player.phone_open and not player.map_open and not player.journal_open
	if on:
		if _text != player.thought or _a <= 0.0:
			_text = player.thought
			_said = 0
			_next = PONDER
			_wide = 0.0
		_key = player.thought_key
		_ponder(delta)
	if not on or done():
		player.thought_t = maxf(0.0, player.thought_t - delta)
	_a = move_toward(_a, 1.0 if on else 0.0, delta * 6.0)
	visible = _a > 0.0
	if visible:
		queue_redraw()


## Every word is out.
func done() -> bool:
	return _said >= _text.length()


func _ponder(delta: float) -> void:
	_next -= delta
	while _next <= 0.0 and not done():
		var to := _text.find(" ", _said + 1)
		_said = to if to > 0 else _text.length()
		var out := _text.left(_said)
		_next += WORD + (REST if out.ends_with("...") else STOP if out.right(1) in [".", "?", ",", "!"] else 0.0)
	var full := plate().size.x
	var most := minf(size.x - 40.0, 900.0) - _key_w() - 44.0
	var want := minf(full, minf(WaveCard.text_w(_text.left(_said), SIZE), most) + 44.0 + _key_w()) if not done() else full
	_wide = lerpf(maxf(_wide, 92.0), maxf(want, 92.0), 1.0 - exp(-delta * 14.0))


func _draw() -> void:
	var whole := plate()
	var r := Rect2((size.x - _wide) * 0.5, whole.position.y, _wide, whole.size.y)
	var at := r.position
	var tw := whole.size.x - _key_w() - 44.0
	var white := Color(0.97, 0.97, 0.97, 0.94 * _a)
	draw_style_box(WaveCard._box(white, 26), r)
	# two small puffs down to whoever thinks it
	draw_circle(Vector2(size.x * 0.5 - 14.0, r.end.y + 13.0), 8.0, white, true, -1.0, true)
	draw_circle(Vector2(size.x * 0.5 - 2.0, r.end.y + 30.0), 4.5, white, true, -1.0, true)
	if _said == 0:                       # still only dots
		for k in 3:
			var up := maxf(0.0, sin(Time.get_ticks_msec() * 0.008 - k * 0.9))
			draw_circle(r.get_center() + Vector2((k - 1) * 15.0, -up * 5.0), 4.0, Color(INK, _a * (0.35 + 0.65 * up)), true, -1.0, true)
		return
	draw_multiline_string(ThemeDB.fallback_font, at + Vector2(22, 11 + ThemeDB.fallback_font.get_ascent(SIZE)), _text.left(_said), HORIZONTAL_ALIGNMENT_LEFT, tw + 1.0, SIZE, -1, Color(INK, _a))
	if _key != "" and done():
		WaveCard.cap(self, Vector2(r.end.x - 22.0 - _key_w() + 12.0, r.get_center().y), _key, 28.0, _a)


func _key_w() -> float:
	return WaveCard.cap_w(_key, 28.0) + 12.0 if _key != "" else 0.0


## The white plate: as wide as the words, in two lines or more where the view is too narrow for one.
func plate() -> Rect2:
	var most := minf(size.x - 40.0, 900.0) - _key_w() - 44.0
	var words := ThemeDB.fallback_font.get_multiline_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, most, SIZE)
	var w := minf(ceilf(words.x), most) + _key_w() + 44.0
	var h := maxf(52.0, words.y + 22.0)
	# well under the middle (List 17: it lay on the road), but in a low view the key's line still goes under it
	return Rect2((size.x - w) * 0.5, minf(size.y * 0.64, size.y - h - 94.0), w, h)


const WaveCard := preload("res://scripts/ui/WaveCard.gd")
