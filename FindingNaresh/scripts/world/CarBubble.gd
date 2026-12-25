class_name CarBubble
extends Node3D
## What a driver says, in a bubble over his car (the user, 2026-12-25: "a text bubble when they get stuck, so it's clear
## whether they are gonna move, what's blocking them"). White with black letters, the same size on screen near and far.
## One a car: `CarBubble.say(car, "Sorry!")`. Saying the same again only keeps it up.
## Its look is the driver's character (the user, 2026-12-25: "each msg box is also their personality visually"): pushy a
## red burst that shakes, arrogant a black plate with sharp corners, on his phone a grey chat box, calm round and white,
## careful small with a thin, trembling rim.

const SEEN := 45.0                ## m from which it can be read
const PX := 0.0006                ## as Naresh's speech
const WIDE := 460.0               ## px, then a new line

const IN_MIRRORS := 1 << 11       ## render layer only the van's mirrors see: the same words flipped, so they read right
const IN_EYES := 1 << 12          ## ... and what the mirrors don't see
const MIRROR_WIDE := 270.0        ## px, as WIDE
const MIRROR_BIG := 1.7           ## times as big there

const M := TrafficCar.Mind
## mind -> [paper, letters, rim, letter size, rim in px, corner in px]
const LOOKS := {
	M.PASSIVE: [Color(0.97, 0.97, 0.97), Color(0.05, 0.05, 0.05), Color(0.05, 0.05, 0.05), 44, 5.0, 34.0],
	M.CAREFUL: [Color(0.97, 0.97, 0.97), Color(0.12, 0.12, 0.13), Color(0.45, 0.45, 0.46), 40, 3.0, 18.0],
	M.CARELESS: [Color(0.78, 0.78, 0.80), Color(0.05, 0.05, 0.05), Color(0.30, 0.30, 0.31), 40, 3.0, 10.0],
	M.ARROGANT: [Color(0.04, 0.04, 0.05), Color(0.97, 0.97, 0.97), Color(0.97, 0.97, 0.97), 42, 5.0, 0.5],
	M.AGGRESSIVE: [Color(0.86, 0.05, 0.06), Color(1, 1, 1), Color(0.04, 0.04, 0.05), 54, 7.0, 0.0],
}

static var _mats := {}

var mind := 0
var _home := Vector3.ZERO
var _t := 0.0

var text := ""
var left := 0.0
var _label: Label3D
var _plate: MeshInstance3D
var _rim: MeshInstance3D
var _lift := 0.0                 ## px it stands higher, so that it covers no nearer one
var _to_lift := 0.0
var _size := Vector2.ZERO         ## half the plate, px
var _back: Node3D                 ## what the mirrors show: rim, plate, label


## `at`: where its tail points, seen from the car; ZERO: over the roof.
static func say(car: Node3D, words: String, secs := 4.0, at := Vector3.ZERO) -> CarBubble:
	var b := of(car)
	if b == null:
		b = CarBubble.new()
		b.name = "Bubble"
		if car is TrafficCar:
			b.mind = (car as TrafficCar).mind
		car.add_child(b)
	elif car is TrafficCar and b.mind != (car as TrafficCar).mind:
		b._dress((car as TrafficCar).mind)
	if at == Vector3.ZERO:
		var c := car as TrafficCar
		at = Vector3.UP * (3.5 if c != null and c.body_half > 2.6 else 2.0)
	b._home = at
	b.position = at
	b.left = secs
	if words != b.text:
		b._write(words)
	b.visible = words != ""
	return b


static func of(car: Node3D) -> CarBubble:
	return car.get_node_or_null("Bubble") as CarBubble


static func hush(car: Node3D) -> void:
	var b := of(car)
	if b != null:
		b.left = 0.0
		b.visible = false


## What is up there now, "" for nothing (tests).
static func read(car: Node3D) -> String:
	var b := of(car)
	return b.text if b != null and b.visible else ""


func _ready() -> void:
	add_to_group("car_bubbles")
	_label = Build.label3d("", Vector3.ZERO, Vector3.ZERO, 0.16, Color(0.05, 0.05, 0.05))
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.fixed_size = true
	_label.no_depth_test = true
	_label.outline_size = 0
	_label.pixel_size = PX
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.width = WIDE
	_label.render_priority = 12
	_label.visibility_range_end = SEEN
	_rim = MeshInstance3D.new()
	_plate = MeshInstance3D.new()
	for m: MeshInstance3D in [_rim, _plate]:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = SEEN
		m.extra_cull_margin = 8.0
		add_child(m)
	add_child(_label)
	for g: GeometryInstance3D in [_rim, _plate, _label]:
		g.layers = IN_EYES
	_dress(mind)


func _dress(mind_: int) -> void:
	mind = mind_
	var l: Array = LOOKS[mind]
	if not _mats.has(mind):
		_mats[mind] = [_flat(l[0], 11), _flat(l[2], 10)]
	_plate.material_override = _mats[mind][0]
	_rim.material_override = _mats[mind][1]
	_label.modulate = l[1]
	_label.font_size = l[3]
	if text != "":
		_write(text)


## For a van that drives before him: his words as its mirrors turn them the right way round again.
func _mirrored() -> void:
	var van := get_tree().get_first_node_in_group("camper") as Camper
	var car := get_parent() as Node3D
	var to := van.global_position - car.global_position if van != null else Vector3.ZERO
	to.y = 0.0
	var on := van != null and (van.driver != null or van.passenger != null) and to.length() > 3.0 and to.length() < SEEN and to.normalized().dot(-van.global_basis.z) > 0.5
	if _back == null:
		if not on:
			return
		_back = Node3D.new()
		_back.top_level = true
		add_child(_back)
		for g: Node in [_rim, _plate, _label]:
			var d := g.duplicate() as GeometryInstance3D
			d.layers = IN_MIRRORS
			_back.add_child(d)
		(_back.get_child(2) as Label3D).billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_back.visible = on
	if not on:
		return
	var z := to.normalized()
	_back.global_transform = Transform3D(Basis(-Vector3.UP.cross(z), Vector3.UP, z).scaled(Vector3.ONE * MIRROR_BIG), car.global_position + Vector3.UP * 0.7)
	var l := _back.get_child(2) as Label3D
	if l.text == text and _back.get_meta("mind", -1) == mind:
		return
	_back.set_meta("mind", mind)
	l.text = text
	l.width = MIRROR_WIDE
	var half := _half(text, MIRROR_WIDE)
	l.offset = Vector2(0, half.y + 34.0 + (26.0 if mind == M.AGGRESSIVE else 0.0))
	l.font_size = _label.font_size
	l.modulate = _label.modulate
	for k in 2:
		var from: MeshInstance3D = [_rim, _plate][k]
		var m := _back.get_child(k) as MeshInstance3D
		m.mesh = _shape(half, LOOKS[mind][4] if k == 0 else 0.0)
		var flat := (from.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
		flat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
		m.material_override = flat


static func _flat(c: Color, first: int) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.fixed_size = true
	m.no_depth_test = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.render_priority = first
	return m


func _write(words: String) -> void:
	text = words
	if _label == null:
		return
	_label.text = words
	_size = _half(words, WIDE)
	_lift = _free_lift()
	_to_lift = _lift
	_place()


func _place() -> void:
	_label.offset = Vector2(0, _middle(_size) + _lift)
	_plate.mesh = _shape(_size, 0.0, _lift)
	_rim.mesh = _shape(_size, LOOKS[mind][4], _lift)


## How far the middle of the plate is over the tail's tip.
func _middle(half: Vector2) -> float:
	return half.y + 34.0 + (26.0 if mind == M.AGGRESSIVE else 0.0)


## Where it stands on the screen without any lift, in its own px, y up; an empty one: behind the camera.
func _on_screen(cam: Camera3D) -> Rect2:
	if not is_inside_tree() or cam.is_position_behind(global_position):
		return Rect2()
	var high := cam.get_viewport().get_visible_rect().size.y
	var one := high * 0.5 / tan(deg_to_rad(cam.fov) * 0.5) * PX
	var at := cam.unproject_position(get_parent_node_3d().to_global(_home)) / one
	var half := _size + Vector2(8, 8) + (Vector2(40, 40) if mind == M.AGGRESSIVE else Vector2.ZERO)
	return Rect2(Vector2(at.x, -at.y + _middle(_size)) - half, half * 2.0)


## The least lift at which it covers no bubble that is nearer to the eye (the user, 2026-12-25: "make sure all the text
## bubbles are readable"): cars in a queue stand one behind the other.
func _free_lift() -> float:
	var up := 0.0
	for cam in _eyes():
		up = maxf(up, _lift_for(cam))
	return up


## The players' cameras: each looks through its own part of the screen.
func _eyes() -> Array[Camera3D]:
	var got: Array[Camera3D] = []
	if is_inside_tree():
		for n in get_tree().get_nodes_in_group("player_cams"):
			if (n as Camera3D).current:
				got.append(n)
	return got


func _lift_for(cam: Camera3D) -> float:
	var mine := _on_screen(cam)
	if mine.size == Vector2.ZERO:
		return 0.0
	var far := cam.global_position.distance_to(global_position)
	var others: Array[Rect2] = []
	for n in get_tree().get_nodes_in_group("car_bubbles"):
		var b := n as CarBubble
		if b == self or not b.visible or b.text == "":
			continue
		var d := cam.global_position.distance_to(b.global_position)
		if d > SEEN or d > far + 0.3 or (absf(d - far) <= 0.3 and b.get_instance_id() > get_instance_id()):
			continue
		var r := b._on_screen(cam)
		if r.size != Vector2.ZERO:
			others.append(Rect2(r.position + Vector2(0, b._to_lift), r.size))
	others.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.y < b.position.y)
	var up := 0.0
	for r in others:
		if Rect2(mine.position + Vector2(0, up), mine.size).intersects(r):
			up = r.end.y - mine.position.y + 1.0
	return up


func _make_room(delta: float) -> void:
	if (Engine.get_process_frames() + get_instance_id()) % 6 == 0:
		var up := _free_lift()
		if up > _to_lift or up < _to_lift - 30.0:       # not up and down for every little step
			_to_lift = up
	if not is_equal_approx(_lift, _to_lift):
		_lift = move_toward(_lift, _to_lift, 900.0 * delta)
		_place()


## Half the plate round `words`, lines at most `wide`.
func _half(words: String, wide: float) -> Vector2:
	var font := _label.font if _label.font != null else ThemeDB.fallback_font
	var px := font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, wide, LOOKS[mind][3])
	return Vector2(px.x * 0.5 + 26.0, px.y * 0.5 + 16.0)


## A plate over a small tail whose tip is the origin; the pushy one's is a burst of spikes.
func _shape(half: Vector2, rim: float, lift := 0.0) -> ArrayMesh:
	var burst := mind == M.AGGRESSIVE
	var mid := Vector2(0, _middle(half) + lift)
	var pts := PackedVector2Array()
	if burst:
		var n := 30
		for k in n:
			var way := Vector2.from_angle(TAU * float(k) / float(n))
			# where that way leaves the plate, then in and out
			var edge := minf((half.x + 4.0) / maxf(0.001, absf(way.x)), (half.y + 4.0) / maxf(0.001, absf(way.y)))
			var spike := 0.0 if k % 2 == 0 else 26.0 + 12.0 * float(k * 7 % 3)
			pts.append(mid + way * (edge + spike + rim * (1.6 if k % 2 else 1.0)))
	else:
		var round_ := minf(float(LOOKS[mind][5]), half.y - 1.0)
		var h := half + Vector2(rim, rim)
		for q in 4:
			var c := Vector2([1, -1, -1, 1][q], [1, 1, -1, -1][q]) * (h - Vector2(round_, round_))
			for k in 6:
				pts.append(mid + c + Vector2.from_angle(PI * 0.5 * (float(q) + float(k) / 5.0)) * round_)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in pts.size():
		for v: Vector2 in [mid, pts[k], pts[(k + 1) % pts.size()]]:
			st.add_vertex(Vector3(v.x, v.y, 0) * PX)
	var top := mid.y - half.y + 8.0
	for v: Vector2 in [Vector2(-14 - rim, top), Vector2(14 + rim, top), Vector2(0, -rim * 1.6)]:
		st.add_vertex(Vector3(v.x, v.y, 0) * PX)
	return st.commit()


func _process(delta: float) -> void:
	if not visible:
		return
	left -= delta
	_t += delta
	if mind == M.AGGRESSIVE:             # shakes with rage
		position = _home + Vector3(sin(_t * 47.0), sin(_t * 39.0), sin(_t * 43.0)) * 0.035
	elif mind == M.CAREFUL:
		position = _home + Vector3.UP * sin(_t * 26.0) * 0.012
	if left <= 0.0:
		visible = false
	_make_room(delta)
	_mirrored()
