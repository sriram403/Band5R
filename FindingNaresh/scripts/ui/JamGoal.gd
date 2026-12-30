extends Control
## The goal at the first jam of the game (the user, 2026-12-28): one short line at the top of that player's view, ticked once
## he backs up. KnotGate puts it up; nowhere else.

const WaveCard := preload("res://scripts/ui/WaveCard.gd")
const INK := Color(0.05, 0.05, 0.055)
const WORDS := "Get out and wave him back"

var player: PlayerRig
var jam: KnotPuzzle
var done := false
var _a := 0.0
var _done_t := 0.0


func _init() -> void:
	name = "JamGoal"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false


static func put(p: PlayerRig, j: KnotPuzzle, hud: Control) -> void:
	var g := hud.get_node_or_null("JamGoal")
	if g == null:
		g = new()
		hud.add_child(g)
	g.player = p
	g.jam = j


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(jam):
		visible = false
		return
	done = jam.moved > 0 or jam.knotted() < 2
	var called := jam is KnotGate and (jam as KnotGate).called_t > 1.2      # first he calls, then the goal (List 14, 5)
	_done_t = _done_t + delta if done else 0.0
	var on: bool = jam.on and called and player.global_position.distance_to(jam.spot(0.0, 0.0)) < 40.0 and _done_t < 2.5 \
		and not player.phone_open and not player.map_open and not player.journal_open
	_a = move_toward(_a, 1.0 if on else 0.0, delta * 5.0)
	visible = _a > 0.0
	if visible:
		queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var big := 30
	var w := font.get_string_size(WORDS, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x + 86.0
	var at := Vector2((size.x - w) * 0.5, 20.0)
	draw_style_box(WaveCard._box(Color(INK, _a), 18), Rect2(at - Vector2(4, 4), Vector2(w + 8, 64)))
	draw_style_box(WaveCard._box(Color(0.97, 0.97, 0.97, _a), 15), Rect2(at, Vector2(w, 56)))
	var box := at + Vector2(32, 28)
	draw_circle(box, 12.0, Color(INK, _a) if done else Color(0.86, 0.08, 0.08, _a), true, -1.0, true)
	if done:
		draw_polyline(PackedVector2Array([box + Vector2(-6, 0), box + Vector2(-1, 6), box + Vector2(7, -6)]), Color(1, 1, 1, _a), 3.5, true)
	draw_string(font, at + Vector2(58, 28.0 + (font.get_ascent(big) - font.get_descent(big)) * 0.5), WORDS, HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color(INK, _a))
