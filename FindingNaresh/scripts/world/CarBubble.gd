class_name CarBubble
extends Node3D
## What a driver says, in a bubble over his car (the user, 2026-12-25: "a text bubble when they get stuck, so it's clear
## whether they are gonna move, what's blocking them"). White with black letters, the same size on screen near and far.
## One a car: `CarBubble.say(car, "Sorry!")`. Saying the same again only keeps it up.

const SEEN := 45.0                ## m from which it can be read
const PX := 0.0006                ## as Naresh's speech
const FONT := 44
const WIDE := 460.0               ## px, then a new line

static var _ink: StandardMaterial3D
static var _paper: StandardMaterial3D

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
		car.add_child(b)
	if at == Vector3.ZERO:
		var c := car as TrafficCar
		at = Vector3.UP * (3.5 if c != null and c.body_half > 2.6 else 2.0)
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
	_label.font_size = FONT
	_label.outline_size = 0
	_label.pixel_size = PX
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.width = WIDE
	_label.render_priority = 12
	_label.visibility_range_end = SEEN
	if _ink == null:
		_ink = _flat(Color(0.05, 0.05, 0.05), 10)
		_paper = _flat(Color(0.97, 0.97, 0.97), 11)
	_rim = MeshInstance3D.new()
	_plate = MeshInstance3D.new()
	for m: MeshInstance3D in [_rim, _plate]:
		m.material_override = _ink if m == _rim else _paper
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = SEEN
		m.extra_cull_margin = 8.0
		add_child(m)
	add_child(_label)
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
	var px := size.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, WIDE, FONT)
	var half := Vector2(px.x * 0.5 + 26.0, px.y * 0.5 + 16.0)
	_label.offset = Vector2(0, half.y + 34.0)
	_plate.mesh = _shape(half, 0.0)
	_rim.mesh = _shape(half, 5.0)


## A round-cornered plate over a small tail whose tip is the origin.
func _shape(half: Vector2, rim: float) -> ArrayMesh:
	var mid := Vector2(0, half.y + 34.0)
	var h := half + Vector2(rim, rim)
	var pts := PackedVector2Array()
	for q in 4:
		var c := Vector2([1, -1, -1, 1][q], [1, 1, -1, -1][q]) * (h - Vector2(18, 18))
		for k in 6:
			pts.append(mid + c + Vector2.from_angle(PI * 0.5 * (float(q) + float(k) / 5.0)) * 18.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in pts.size():
		for v: Vector2 in [mid, pts[k], pts[(k + 1) % pts.size()]]:
			st.add_vertex(Vector3(v.x, v.y, 0) * PX)
	for v: Vector2 in [Vector2(-14 - rim, 40), Vector2(14 + rim, 40), Vector2(0, -rim * 1.6)]:
		st.add_vertex(Vector3(v.x, v.y, 0) * PX)
	return st.commit()


func _process(delta: float) -> void:
	if not visible:
		return
	left -= delta
	if left <= 0.0:
		visible = false
