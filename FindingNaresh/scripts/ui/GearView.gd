class_name GearView
extends Control
## The gear lever seen while a hand is on it (the user, List 8: "so the player won't look away from the road"):
## a small card, bottom left of that player's own view. The gate, the knob where the lever really is, the gear that
## is in, in red. Gearbox shows and hides it; it lives in the player's own HUD, so it fits both halves and one screen.

const SIZE := Vector2(190, 196)
const MARGIN := 18.0
const RED := Color(0.86, 0.12, 0.16)
const PALE := Color(0.96, 0.96, 0.97)
const STEP := Vector2(46, 42)
const MID := Vector2(95, 84)

var lever := Vector2.ZERO
var gear := 0
var auto := false
var _card: StyleBoxFlat


func _init() -> void:
	name = "GearView"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	offset_left = MARGIN
	offset_right = MARGIN + SIZE.x
	offset_top = -MARGIN - SIZE.y
	offset_bottom = -MARGIN
	visible = false
	_card = StyleBoxFlat.new()
	_card.bg_color = Color(0.045, 0.045, 0.055, 0.86)
	_card.set_corner_radius_all(8)


func show_gate(at: Vector2, g: int, automatic: bool) -> void:
	visible = true
	if at.is_equal_approx(lever) and g == gear and automatic == auto:
		return
	lever = at
	gear = g
	auto = automatic
	queue_redraw()


func _spot(p: Vector2) -> Vector2:
	return MID + Vector2(p.x, -p.y) * STEP


func _draw() -> void:
	draw_style_box(_card, Rect2(Vector2.ZERO, size))
	var font := ThemeDB.fallback_font
	var line := Color(PALE, 0.18 if auto else 0.45)
	draw_line(_spot(Vector2(-1, 0)), _spot(Vector2(1, 0)), line, 6.0)
	for g: int in Gearbox.GATE:
		if g == Gearbox.N:
			continue
		var at: Vector2 = Gearbox.GATE[g]
		draw_line(_spot(Vector2(at.x, 0)), _spot(at), line, 6.0)
		var col := RED if g == gear and not auto else Color(PALE, 0.3 if auto else 1.0)
		_word(font, "R" if g == Gearbox.R else str(g), _spot(at) + Vector2(0, -at.y * 21.0), 22, col)
	var name_of := "AUTO" if auto else String(Gearbox.NAMES[gear])
	_word(font, name_of, Vector2(MID.x, SIZE.y - 18.0), 18, RED if auto or gear != Gearbox.N else PALE)
	draw_circle(_spot(lever), 13.0, Color(0, 0, 0, 0.8))
	draw_circle(_spot(lever), 11.0, Color(PALE, 0.4) if auto else PALE)


func _word(font: Font, t: String, mid: Vector2, px: int, col: Color) -> void:
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(font, mid + Vector2(-w * 0.5, px * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
