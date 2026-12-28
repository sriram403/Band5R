class_name MenuRows
extends Control
## The list of a page with values (Settings, Racing wheel): sections, one line per row, and on the right what changes it:
## a choice between two arrows, a slider between two arrows, or an arrow to a page. It scrolls when it is longer than the
## page. It only draws and says what is under the mouse; core/Boot.gd changes the values (List 13: the mouse wheel scrolls
## and nothing else; values change by an arrow, by dragging, or by left / right).

const STEP := 42.0                 ## one row
const HEAD := 50.0                 ## a section's name
const ARROW := 38.0                ## an arrow's place, the mouse's too
const VALUE_W := 76.0              ## a slider's number
const NOTCH := 84.0                ## one notch of the mouse wheel
const RED := Color(0.86, 0.12, 0.16)
const PALE := Color(0.96, 0.96, 0.97)
const SOFT := Color(0.74, 0.75, 0.78)
const FAINT := Color(0.56, 0.57, 0.61)

## Each: {label, value, head ("" = none over it), kind "choice" / "slider" / "open" / "fixed", k 0..1 (slider), off (greyed)}
var rows: Array[Dictionary] = []
var sel := 0
var scroll := 0.0
var font: Font
var bold: Font
var zone := 400.0                  ## the right part's width


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _tops() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var y := 0.0
	for i in rows.size():
		if String(rows[i].head) != "":
			y += HEAD
		out.append(y)
		y += STEP
	return out


func length() -> float:
	return 0.0 if rows.is_empty() else _tops()[-1] + STEP


func most() -> float:
	return maxf(0.0, length() - size.y)


## The row, inside this control; it may stand outside the part that is seen.
func row_rect(i: int) -> Rect2:
	return Rect2(0, _tops()[i] - scroll, size.x - 26.0, STEP - 2.0)


## What of the row can be seen and pointed at, on the page.
func seen(i: int) -> Rect2:
	var r := row_rect(i).intersection(Rect2(Vector2.ZERO, size))
	return Rect2(r.position + position, r.size) if r.has_area() else Rect2()


## Scroll just as far as the row needs, its section's name with it.
func reveal(i: int) -> void:
	if i >= 0 and i < rows.size():
		var top := _tops()[i]
		scroll = clampf(scroll, top + STEP - size.y, top - (HEAD if String(rows[i].head) != "" else 0.0))
	scroll = clampf(scroll, 0.0, most())


func _less(r: Rect2) -> Rect2:
	return Rect2(r.end.x - zone, r.position.y, ARROW, r.size.y)


func _more(r: Rect2) -> Rect2:
	return Rect2(r.end.x - ARROW, r.position.y, ARROW, r.size.y)


func track(i: int) -> Rect2:
	var r := row_rect(i)
	var x := r.end.x - zone + ARROW + 8.0
	return Rect2(x, r.position.y, r.end.x - ARROW - VALUE_W - 12.0 - x, r.size.y)


func along(i: int, x: float) -> float:
	var t := track(i)
	return clampf((x - position.x - t.position.x) / t.size.x, 0.0, 1.0)


func _bar() -> Rect2:
	var tall := maxf(40.0, size.y * size.y / maxf(length(), 1.0))
	return Rect2(size.x - 8.0, (size.y - tall) * scroll / maxf(most(), 1.0), 6.0, tall)


## The scroll bar's middle taken to this height of the page.
func bar_to(y: float) -> void:
	var tall := _bar().size.y
	scroll = clampf((y - position.y - tall * 0.5) / maxf(size.y - tall, 1.0), 0.0, 1.0) * most()


## [row or -1, "less" / "more" / "track" / "row" / "bar" / ""] under a point of the page.
func hit(page_at: Vector2) -> Array:
	var p := page_at - position
	if not Rect2(Vector2.ZERO, size).has_point(p):
		return [-1, ""]
	if most() > 0.0 and p.x > size.x - 20.0:
		return [-1, "bar"]
	for i in rows.size():
		var r := row_rect(i)
		if not r.has_point(p):
			continue
		if rows[i].kind in ["choice", "slider"]:
			if _less(r).has_point(p):
				return [i, "less"]
			if _more(r).has_point(p):
				return [i, "more"]
			if rows[i].kind == "slider" and track(i).grow_individual(8, 0, 8, 0).has_point(p):
				return [i, "track"]
		return [i, "row"]
	return [-1, ""]


func _draw() -> void:
	for i in rows.size():
		var r := row_rect(i)
		if r.end.y < 0.0 or r.position.y - HEAD > size.y:
			continue
		var row := rows[i]
		if String(row.head) != "":
			var w := bold.get_string_size(row.head, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			draw_string(bold, Vector2(0, r.position.y - 13.0), row.head, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, FAINT)
			draw_rect(Rect2(w + 14.0, r.position.y - 19.0, r.size.x - w - 14.0, 1.0), Color(1, 1, 1, 0.16))
		var on := i == sel
		if on:
			draw_rect(r, Color(1, 1, 1, 0.10))
			draw_rect(Rect2(r.position, Vector2(5, r.size.y)), RED)
		var ink := Color(FAINT, 0.55) if row.off else PALE if on else SOFT
		_say(row.label, r.position.x + 22.0, r, r.size.x - zone - 30.0, 21, ink, HORIZONTAL_ALIGNMENT_LEFT, on)
		var full := Color(FAINT, 0.55) if row.off else PALE
		var x := r.end.x - zone
		match String(row.kind):
			"choice":
				_arrow(_less(r), -1, on, not row.off)
				_arrow(_more(r), 1, on, not row.off)
				_say(row.value, x + ARROW, r, zone - ARROW * 2.0, 20, full, HORIZONTAL_ALIGNMENT_CENTER)
			"slider":
				_arrow(_less(r), -1, on, row.k > 0.001 and not row.off)
				_arrow(_more(r), 1, on, row.k < 0.999 and not row.off)
				var t := track(i)
				var mid := t.get_center().y
				draw_rect(Rect2(t.position.x, mid - 2.0, t.size.x, 4.0), Color(1, 1, 1, 0.22))
				draw_rect(Rect2(t.position.x, mid - 2.0, t.size.x * row.k, 4.0), full)
				draw_circle(Vector2(t.position.x + t.size.x * row.k, mid), 9.0 if on else 7.0, full, true, -1.0, true)
				_say(row.value, t.end.x + 8.0, r, VALUE_W, 20, full, HORIZONTAL_ALIGNMENT_RIGHT)
			"open":
				_arrow(_more(r), 1, on, true)
				_say(row.value, x, r, zone - ARROW - 6.0, 20, full, HORIZONTAL_ALIGNMENT_RIGHT)
			_:
				_say(row.value, x, r, zone - ARROW - 6.0, 20, full, HORIZONTAL_ALIGNMENT_RIGHT)
	if most() > 0.0:
		draw_rect(Rect2(size.x - 8.0, 0, 6.0, size.y), Color(1, 1, 1, 0.08))
		draw_rect(_bar(), Color(1, 1, 1, 0.45))


## One line in the row's middle; words too long for their place get smaller, never cut.
func _say(t: String, x: float, r: Rect2, width: float, fsize: int, col: Color, side: HorizontalAlignment, heavy := false) -> void:
	var f := bold if heavy else font
	while fsize > 13 and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x > width:
		fsize -= 1
	draw_string(f, Vector2(x, r.get_center().y + (f.get_ascent(fsize) - f.get_descent(fsize)) * 0.5), t, side, width, fsize, col)


func _arrow(r: Rect2, dir: int, on: bool, can: bool) -> void:
	var c := r.get_center()
	var col := PALE if on else FAINT
	if not can:
		col = Color(1, 1, 1, 0.14)
	draw_polyline(PackedVector2Array([c + Vector2(-4.0 * dir, -8), c + Vector2(4.0 * dir, 0), c + Vector2(-4.0 * dir, 8)]), col, 2.5, true)
