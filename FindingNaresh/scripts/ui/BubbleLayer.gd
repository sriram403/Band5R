extends Control
## The drivers' words in one player's view (world/CarBubble.gd). One bubble at a time: what matters most, then the nearest.
## It stands beside the speaker's head, where somebody looking level sees it, never over his face, and always whole inside the
## picture; is he out of view it waits at that edge. The tail runs to his mouth. Its size is that of the whole sentence from
## the start, the letters come one by one.

const M := TrafficCar.Mind
const EDGE := 0.03                ## of the view's height, free all round
const TOP := 0.10                 ## free above: the goal line
const LOW := 0.62                 ## not lower than this part of the view: there are the signs and the keys
const HOLD := 0.25                ## s a view keeps its hold on a bubble

static var _all: Array = []

var player: PlayerRig
var now: CarBubble
var plate := Rect2()              ## where it stands, in this view's px (tests)
var tip := Vector2.ZERO           ## the end of its tail
var _side := -1
var _lines: PackedStringArray = []
var _for := ""
var _fs := 0
var _t := 0.0


## One in each player's view, made when the first one speaks.
static func ready_for(from: Node) -> void:
	_all = _all.filter(func(l: Variant) -> bool: return is_instance_valid(l))
	if not _all.is_empty() or not from.is_inside_tree():
		return
	var scene := from.get_tree().current_scene
	var huds: Variant = scene.get("huds") if scene != null else null
	var players: Variant = scene.get("players") if scene != null else null
	if not huds is Array or not players is Array:
		return
	for k in mini((huds as Array).size(), (players as Array).size()):
		var l := new()
		l.name = "BubbleLayer"
		l.player = players[k]
		huds[k].add_child(l)
		huds[k].move_child(l, 0)          # under everything else on the screen
		_all.append(l)


static func any() -> bool:
	return _all.any(func(l: Variant) -> bool: return is_instance_valid(l) and l.is_visible_in_tree())


## Does another one hold every view that could show `b`?
static func busy(b: CarBubble) -> bool:
	return _all.any(func(l: Variant) -> bool: return is_instance_valid(l) and is_instance_valid(l.now) and l.now != b)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	clip_contents = true


func _cam() -> Camera3D:
	for n in get_tree().get_nodes_in_group("player_cams"):
		if (n as Camera3D).current and n.name == "Cam%d" % (player.index + 1):
			return n
	return player.head.get_viewport().get_camera_3d()


func _pick(cam: Camera3D) -> CarBubble:
	var best: CarBubble
	var best_v := -INF
	for n in get_tree().get_nodes_in_group("car_bubbles"):
		var b := n as CarBubble
		if not b.visible or b.text == "":
			continue
		var d := cam.global_position.distance_to(b.mouth())
		if d > CarBubble.reach(player, b.get_parent_node_3d()) or not b.get_parent_node_3d().is_visible_in_tree():
			continue
		var v := float(b.rank) * 100.0 - d
		if b == now:                       # he finishes, unless something matters more
			v += 60.0
		if (-cam.global_basis.z).dot((b.mouth() - cam.global_position).normalized()) < 0.0:
			v -= 40.0
		if v > best_v:
			best = b
			best_v = v
	return best


func _process(delta: float) -> void:
	_t += delta
	var cam := _cam() if player != null and is_instance_valid(player) else null
	if cam == null or size.x < 10.0:
		return
	var b := _pick(cam)
	var other := b != now
	now = b
	if other:
		_side = -1
	if now != null:
		now.shown_t = HOLD
		var far := CarBubble.reach(player, now.get_parent_node_3d())
		var a := 1.0 - 0.85 * smoothstep(far * CarBubble.FADES, far, cam.global_position.distance_to(now.mouth()))
		modulate.a = a if other else move_toward(modulate.a, a, delta * 3.0)
		_lay(cam, other, delta)
	queue_redraw()


func _font_px(d: float) -> int:
	var px := minf(minf(size.y * 0.040, size.x * 0.0265), maxf(size.y, size.x * 0.5625) * 0.025)
	return maxi(12, int(px * (1.5 if Plant.on("bubble_big") else 1.0) * lerpf(0.76, 0.56, smoothstep(3.0, 20.0, d)) * float(CarBubble.LOOKS[now.mind][3]) / 44.0))


## The lines of the whole sentence, broken at the words.
func _break(font: Font, wide: float) -> void:
	_lines.clear()
	var line := ""
	for w: String in _for.split(" "):
		var more := w if line == "" else line + " " + w
		if line != "" and font.get_string_size(more, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs).x > wide:
			_lines.append(line)
			more = w
		line = more
	_lines.append(line)


## Where he is in this view, px; behind you or beside: at that edge.
func _anchor(cam: Camera3D) -> Vector2:
	var view := cam.get_viewport().get_visible_rect().size
	var at := now.mouth()
	var p := cam.global_transform.affine_inverse() * at
	var m := size.y * EDGE
	var got: Vector2
	if p.z > -0.15:
		got = Vector2(size.x if p.x > 0.0 else 0.0, size.y * 0.45)
	else:
		got = cam.unproject_position(at) * size / view
	return got.clamp(Vector2(m * 0.4, m), size - Vector2(m * 0.4, m))


## What stands on the screen as well: the looked-at key ("Knock on his window") and the card of the hand signs. His words
## stay clear of both.
func taken() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var hud := get_parent() as PlayerHUD
	if hud == null:
		return out
	if hud._line.visible and hud.line_rect.has_area():
		out.append(Rect2(hud.line_rect.position + hud._line.position, hud.line_rect.size))
	if hud.wave_card.visible:
		out.append(hud.wave_card.get_rect())
	return out


## Up, over what is in the way; is there no room above: beside it.
func _clear(at: Vector2, box: Vector2, room: Rect2, full: Array[Rect2]) -> Vector2:
	for turn in 2:
		for k in full:
			var r := k.grow(8.0)
			if not r.intersects(Rect2(at, box)):
				continue
			if r.position.y - box.y >= room.position.y:
				at.y = r.position.y - box.y
			elif at.x + box.x * 0.5 < r.get_center().x:
				at.x = maxf(room.position.x, r.position.x - box.x)
			else:
				at.x = minf(room.end.x - box.x, r.end.x)
	return at


func _lay(cam: Camera3D, fresh: bool, delta: float) -> void:
	var d := cam.global_position.distance_to(now.mouth())
	var font := ThemeDB.fallback_font
	var fs := _font_px(d)
	if fresh or _for != now.phrase() or absi(fs - _fs) > 1:
		_for = now.phrase()
		_fs = fs
		_break(font, minf(size.x * 0.26, float(_fs) * 14.0))
	var w := 0.0
	for l in _lines:
		w = maxf(w, font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs).x)
	var pad := Vector2(0.55, 0.30) * float(_fs)
	var box := Vector2(w, font.get_height(_fs) * float(_lines.size())) + pad * 2.0
	var at := _anchor(cam)
	var m := size.y * EDGE + (float(_fs) * 0.8 if now.mind == M.AGGRESSIVE else 0.0)
	var room := Rect2(m, size.y * TOP, size.x - m * 2.0, size.y * (LOW - TOP))
	# his head as large as it is seen: the plate stands clear of it
	var face := size.y * 0.5 / tan(deg_to_rad(cam.fov) * 0.5) * 0.34 / maxf(d, 0.8)
	var off := clampf(face * 0.70, float(_fs) * 0.5, size.y * 0.25) + float(_fs) * 0.75
	var spots := [at + Vector2(off, -box.y * 0.62), at + Vector2(-off - box.x, -box.y * 0.62),
		at + Vector2(-box.x * 0.5, -off - box.y), at + Vector2(-box.x * 0.5, off)]
	var best := 0
	var best_v := INF
	var full := taken()
	var driving: bool = player.vehicle is Camper and player.vehicle.driver == player
	# Leave the central windscreen clear, including spikes and motion between frames.
	var road := Rect2(size * Vector2(0.28, 0.39), size * Vector2(0.44, 0.32)).grow(float(_fs))
	if driving:
		full.append(road)
	for k in 4:
		var r := Rect2(spots[k], box)
		var inside := _clear(r.position.clamp(room.position, (room.end - box).max(room.position)), box, room, full)
		var v := inside.distance_to(r.position) + float([2, 2, 0, 4][k]) * float(_fs)
		if Rect2(inside, box).grow(float(_fs) * 0.2).has_point(at):
			v += size.y                    # over his face
		if full.any(func(q: Rect2) -> bool: return q.intersects(Rect2(inside, box))):
			v += size.y * 2.0
		if Rect2(inside, box).has_point(size * 0.5):
			v += float(_fs) * 2.0          # over what you look at
		v -= float(_fs) * 3.0 if k == _side else 0.0
		if v < best_v:
			best = k
			best_v = v
	_side = best
	var to := _clear((spots[best] as Vector2).clamp(room.position, (room.end - box).max(room.position)), box, room, full)
	if fresh or plate.size != box:
		plate = Rect2(to, box)
	else:
		plate.position = plate.position.lerp(to, 1.0 - exp(-14.0 * delta))
	if driving and not Plant.on("bubble_road"):
		if plate.intersects(road):
			plate.position.y = road.position.y - box.y
		# The tail points towards the speaker without crossing the windscreen.
		var edge := at.clamp(plate.position, plate.end)
		tip = edge.move_toward(at, float(_fs) * 0.9)
		if road.grow(-float(_fs)).has_point(tip):
			tip = edge
	else:
		tip = at
		if driving:
			plate.position = size * 0.5 - box * 0.5


func _outline(r: Rect2, grow_: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var c := r.get_center()
	var h := r.size * 0.5 + Vector2(grow_, grow_)
	if now.mind == M.AGGRESSIVE:
		var n := 30
		for k in n:
			var way := Vector2.from_angle(TAU * (float(k) + 0.5) / float(n))
			var edge := minf(h.x / maxf(0.001, absf(way.x)), h.y / maxf(0.001, absf(way.y)))
			pts.append(c + way * (edge + (0.0 if k % 2 == 0 else float(_fs) * (0.42 + 0.14 * float(k * 7 % 3)))))
		return pts
	var round_ := minf(float(CarBubble.LOOKS[now.mind][5]) / 44.0 * float(_fs) + grow_ * 0.6, h.y - 1.0)
	for q in 4:
		var mid := c + Vector2([1, -1, -1, 1][q], [1, 1, -1, -1][q]) * (h - Vector2(round_, round_))
		for k in 7:
			pts.append(mid + Vector2.from_angle(PI * 0.5 * (float(q) + float(k) / 6.0)) * round_)
	return pts


## From the plate's edge to just short of his mouth.
func _tail(r: Rect2, end: Vector2, wide: float, more: float) -> PackedVector2Array:
	var from := end.clamp(r.position + Vector2(wide, wide * 0.6), (r.end - Vector2(wide, wide * 0.6)).max(r.position + Vector2(wide, wide * 0.6)))
	var way := (end - from).normalized()
	var stop := end - way * minf(float(_fs) * 0.35, from.distance_to(end) * 0.3) + way * more
	var across := way.orthogonal() * wide * 0.5
	return PackedVector2Array([from - across, stop, from + across])


## Plate and tail as one shape: two would show through each other while it fades.
func _fill(board: PackedVector2Array, tail: PackedVector2Array, col: Color) -> void:
	var whole: Array[PackedVector2Array] = [board]
	if not tail.is_empty():
		whole = Geometry2D.merge_polygons(board, tail)
		if whole.size() != 1:
			whole = [board, tail]
	for p in whole:
		draw_colored_polygon(p, col)


func _draw() -> void:
	if now == null or not is_instance_valid(now) or not now.visible:
		return
	var l: Array = CarBubble.LOOKS[now.mind]
	var r := plate
	if now.mind == M.AGGRESSIVE:
		r.position += Vector2(sin(_t * 47.0), sin(_t * 39.0)) * float(_fs) * 0.05
	elif now.mind == M.CAREFUL:
		r.position.y += sin(_t * 26.0) * float(_fs) * 0.02
	var rim := float(l[4]) / 44.0 * float(_fs)
	var wide := float(_fs) * 1.1
	if l[0].v < 0.5:                       # the black one: a dark edge round its white rim as well, against the snow
		draw_colored_polygon(_outline(r, rim * 1.6), l[0])
	var tail := _tail(r, tip, wide, 0.0)
	var far := r.get_center().distance_to(tip) > 1.0 and not r.grow(1.0).has_point(tip)
	_fill(_outline(r, rim), _tail(r, tip, wide + rim * 2.6, rim * 1.5) if far else PackedVector2Array(), l[2])
	_fill(_outline(r, 0.0), tail if far else PackedVector2Array(), l[0])
	var font := ThemeDB.fallback_font
	var high := font.get_height(_fs)
	var y := r.get_center().y - high * float(_lines.size()) * 0.5 + font.get_ascent(_fs)
	var still := int(now.typed) - now.phrase_start
	for line in _lines:
		if still <= 0:
			break
		var x := r.get_center().x - font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs).x * 0.5
		draw_string(font, Vector2(x, y), line.left(still), HORIZONTAL_ALIGNMENT_LEFT, -1, _fs, l[1])
		still -= line.length() + 1
		y += high
