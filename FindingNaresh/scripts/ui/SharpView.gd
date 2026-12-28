class_name SharpView
extends Control
## A 3D view drawn with the window's real pixels (the user, 2026-12-25: "Make it sharp"). The window stretches its 2D from
## 1600x900, and a SubViewportContainer gives its view that small size too: full screen at 2560x1440 showed a 1600x900
## picture blown up. Here the view gets the real size, while the 2D inside it (the HUD) keeps its own measure.

var view: SubViewport
var drop_when_hidden := false       ## give its picture memory back while hidden (the title: hidden for the whole game)
var _at := Rect2()                  ## where the picture goes: on whole pixels of the window


func hold(sv: SubViewport) -> void:
	view = sv
	sv.size_2d_override_stretch = true
	sv.size = Vector2i(2, 2)             # until the page is laid out; 512 by itself, and what was placed by then stayed off by that
	add_child(sv)
	_show()
	_fit()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_ENTER_TREE:
			_show()
			_fit()
		NOTIFICATION_RESIZED:
			_fit()
		NOTIFICATION_VISIBILITY_CHANGED:
			_show()
			_fit()
		NOTIFICATION_DRAW:
			if view != null:
				draw_texture_rect(view.get_texture(), _at, false)


func _ready() -> void:
	item_rect_changed.connect(_fit)      # moved without a change of size
	# the window can change its stretch without this changing its own size
	get_viewport().size_changed.connect(_fit)


func _show() -> void:
	if view != null:
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_visible_in_tree() else SubViewport.UPDATE_DISABLED
		if drop_when_hidden and is_inside_tree() and not is_visible_in_tree():
			view.size = Vector2i(2, 2)


func _fit() -> void:
	if view == null or not is_inside_tree() or (drop_when_hidden and not is_visible_in_tree()) or size.x < 1.0 or size.y < 1.0:
		return
	var k := get_viewport().get_final_transform().get_scale() if not Plant.on("soft_view") else Vector2.ONE
	# both edges on whole pixels, or a half of a split screen is smeared by a fraction of one
	var from := (global_position * k).round()
	var to := ((global_position + size) * k).round()
	var px := Vector2i(to - from).max(Vector2i(2, 2))
	_at = Rect2(from / k - global_position, Vector2(px) / k)
	var own := Vector2i(size.round()).max(Vector2i(2, 2))
	if view.size != px:
		view.size = px
	if view.size_2d_override != own:
		view.size_2d_override = own
	queue_redraw()
