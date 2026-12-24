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
	var tw := WaveCard.text_w(_text, SIZE)
	var kw := WaveCard.cap_w(_key, 28.0) + 12.0 if _key != "" else 0.0
	var w := tw + kw + 44.0
	var at := Vector2((size.x - w) * 0.5, size.y * 0.54)
	var white := Color(0.97, 0.97, 0.97, 0.94 * _a)
	draw_style_box(WaveCard._box(white, 26), Rect2(at, Vector2(w, 52)))
	# two small puffs down to whoever thinks it
	draw_circle(Vector2(size.x * 0.5 - 14.0, at.y + 65.0), 8.0, white, true, -1.0, true)
	draw_circle(Vector2(size.x * 0.5 - 2.0, at.y + 82.0), 4.5, white, true, -1.0, true)
	WaveCard.word(self, at + Vector2(22, 26), _text, SIZE, Color(INK, _a))
	if _key != "":
		WaveCard.cap(self, at + Vector2(22 + tw + 12.0, 26), _key, 28.0, _a)


const WaveCard := preload("res://scripts/ui/WaveCard.gd")
