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

const M := TrafficCar.Mind
## mind -> [paper, letters, rim, letter size, rim in px, corner in px]
const LOOKS := {
	M.PASSIVE: [Color(0.97, 0.97, 0.97), Color(0.05, 0.05, 0.05), Color(0.05, 0.05, 0.05), 44, 5.0, 34.0],
	M.CAREFUL: [Color(0.97, 0.97, 0.97), Color(0.25, 0.25, 0.26), Color(0.45, 0.45, 0.46), 36, 3.0, 18.0],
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
	var size := _label.font if _label.font != null else ThemeDB.fallback_font
	var px := size.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, WIDE, LOOKS[mind][3])
	var half := Vector2(px.x * 0.5 + 26.0, px.y * 0.5 + 16.0)
	_label.offset = Vector2(0, half.y + 34.0 + (26.0 if mind == M.AGGRESSIVE else 0.0))
	_plate.mesh = _shape(half, 0.0)
	_rim.mesh = _shape(half, LOOKS[mind][4])


## A plate over a small tail whose tip is the origin; the pushy one's is a burst of spikes.
func _shape(half: Vector2, rim: float) -> ArrayMesh:
	var burst := mind == M.AGGRESSIVE
	var mid := Vector2(0, half.y + 34.0 + (26.0 if burst else 0.0))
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
