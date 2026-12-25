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
	var half := _half(words, WIDE)
	_label.offset = Vector2(0, half.y + 34.0 + (26.0 if mind == M.AGGRESSIVE else 0.0))
	_plate.mesh = _shape(half, 0.0)
	_rim.mesh = _shape(half, LOOKS[mind][4])


## Half the plate round `words`, lines at most `wide`.
func _half(words: String, wide: float) -> Vector2:
	var font := _label.font if _label.font != null else ThemeDB.fallback_font
	var px := font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, wide, LOOKS[mind][3])
	return Vector2(px.x * 0.5 + 26.0, px.y * 0.5 + 16.0)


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
	_mirrored()
