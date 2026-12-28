extends Control
## What this player's own character is thinking, in a white thought bubble low in the middle of their view (the user,
## 2026-12-24: "the character themselves should say maybe it's in neutral"). PlayerRig.think() sets it.

const SIZE := 22
const INK := Color(0.07, 0.07, 0.08)

var player: PlayerRig
var _a := 0.0
var _text := ""
var _key := ""


func _init() -> void:
	name = "ThoughtBubble"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false


func tick(delta: float) -> void:
	player.thought_t = maxf(0.0, player.thought_t - delta)
	var on := player.thought_t > 0.0 and not player.phone_open and not player.map_open and not player.journal_open
	if on:
		_text = player.thought
		_key = player.thought_key
	_a = move_toward(_a, 1.0 if on else 0.0, delta * 6.0)
	visible = _a > 0.0
	if visible:
		queue_redraw()


func _draw() -> void:
	var r := plate()
	var at := r.position
	var tw := r.size.x - _key_w() - 44.0
	var white := Color(0.97, 0.97, 0.97, 0.94 * _a)
	draw_style_box(WaveCard._box(white, 26), r)
	# two small puffs down to whoever thinks it
	draw_circle(Vector2(size.x * 0.5 - 14.0, r.end.y + 13.0), 8.0, white, true, -1.0, true)
	draw_circle(Vector2(size.x * 0.5 - 2.0, r.end.y + 30.0), 4.5, white, true, -1.0, true)
	draw_multiline_string(ThemeDB.fallback_font, at + Vector2(22, 11 + ThemeDB.fallback_font.get_ascent(SIZE)), _text, HORIZONTAL_ALIGNMENT_LEFT, tw + 1.0, SIZE, -1, Color(INK, _a))
	if _key != "":
		WaveCard.cap(self, Vector2(at.x + 22 + tw + 12.0, r.get_center().y), _key, 28.0, _a)


func _key_w() -> float:
	return WaveCard.cap_w(_key, 28.0) + 12.0 if _key != "" else 0.0


## The white plate: as wide as the words, in two lines or more where the view is too narrow for one.
func plate() -> Rect2:
	var most := minf(size.x - 40.0, 900.0) - _key_w() - 44.0
	var words := ThemeDB.fallback_font.get_multiline_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, most, SIZE)
	var w := minf(ceilf(words.x), most) + _key_w() + 44.0
	return Rect2((size.x - w) * 0.5, size.y * 0.54, w, maxf(52.0, words.y + 22.0))


const WaveCard := preload("res://scripts/ui/WaveCard.gd")
