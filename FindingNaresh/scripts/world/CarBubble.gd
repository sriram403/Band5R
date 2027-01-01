class_name CarBubble
extends Node3D
## What a driver says (the user, 2026-12-25: "a text bubble when they get stuck, so it's clear whether they are gonna move,
## what's blocking them"). One a car: `CarBubble.say(car, "Sorry!")`. Saying the same again only keeps it up.
## Since 2026-12-28 (the user: "players don't look up, so they miss the bubble") it is drawn by ui/BubbleLayer in each player's
## own view: beside the speaker's head, always inside the picture, its tail at his mouth, one at a time, the most useful first.
## The words type themselves out with a murmur of his own; then it stays long enough to be read.
## Its look is the driver's character (the user, 2026-12-25: "each msg box is also their personality visually"): pushy a
## red burst that shakes, arrogant a black plate with sharp corners, on his phone a grey chat box, calm round and white,
## careful a small one that trembles.
## In the van's mirrors the same words stand flipped, as a thing in the world (`_mirrored`).

const BubbleLayer := preload("res://scripts/ui/BubbleLayer.gd")
const SEEN := 20.0                ## m from which it can be read, on foot or slowly (the user, 2026-12-30: "only when I am near the car")
const COMING := 15.0              ## ... and up to so much more when driving towards him: 1 m for each m/s
const FADES := 0.75               ## from this part of the way on it fades
const MIRROR_SEEN := 30.0
const PX := 0.0009                ## in the mirrors
const LETTERS := 48.0             ## a second
const PAUSE := {",": 0.10, ".": 0.18, "!": 0.18, "?": 0.18}
const READ := 0.022               ## s per letter, including pauses between phrases
const READ_LEAST := 0.90
const WAITS := 3.0                ## s it keeps while another one is speaking

const IN_MIRRORS := 1 << 11       ## render layer only the van's mirrors see: the same words flipped, so they read right
const IN_EYES := 1 << 12          ## ... and what the mirrors don't see
const MIRROR_WIDE := 270.0        ## px, then a new line
const MIRROR_BIG := 1.2           ## times as big there
const TAIL := 40.0

const M := TrafficCar.Mind
## mind -> [paper, letters, rim, letter size, rim in px, corner in px]
const LOOKS := {
	M.PASSIVE: [Color(0.98, 0.98, 0.98), Color(0.04, 0.04, 0.04), Color(0.04, 0.04, 0.04), 44, 6.0, 30.0],
	M.CAREFUL: [Color(0.98, 0.98, 0.98), Color(0.06, 0.06, 0.06), Color(0.16, 0.16, 0.17), 42, 5.0, 16.0],
	M.CARELESS: [Color(0.80, 0.80, 0.82), Color(0.03, 0.03, 0.03), Color(0.05, 0.05, 0.05), 42, 5.0, 8.0],
	M.ARROGANT: [Color(0.04, 0.04, 0.05), Color(0.98, 0.98, 0.98), Color(0.98, 0.98, 0.98), 43, 6.0, 0.5],
	M.AGGRESSIVE: [Color(0.86, 0.05, 0.06), Color(1, 1, 1), Color(0.04, 0.04, 0.05), 48, 7.0, 0.0],
}
## His murmur: [Hz, how much it goes up and down, loudness in dB]
const VOICE := {
	M.PASSIVE: [165.0, 0.10, -9.0], M.CAREFUL: [225.0, 0.20, -11.0], M.CARELESS: [140.0, 0.05, -12.0],
	M.ARROGANT: [115.0, 0.07, -9.0], M.AGGRESSIVE: [150.0, 0.26, -4.0]}

static var _voices: Array[AudioStreamWAV] = []

var mind := 0
var text := ""
var left := 0.0
var rank := 1                     ## how much it matters to the players now: a jam they stand at 2, an answer to them 3
var typed := 0.0                  ## letters that are there
var shown_t := 0.0                ## s until no view shows it any more (BubbleLayer keeps it up)
var phrases := PackedStringArray()
var phrase_index := 0
var phrase_start := 0
var _home := Vector3.ZERO
var _pause := 0.0
var _waited := 0.0
var _blip := 0.0
var _back: Node3D                 ## what the mirrors show: rim, plate, label


## Keep the full line for dialogue logic, exposing a few words at a time in both views.
static func _phrases(words: String) -> PackedStringArray:
	if Plant.on("bubble_big"):
		return PackedStringArray([words])
	var out := PackedStringArray()
	var line := ""
	var count := 0
	for word in words.split(" "):
		if count >= 7 or (count > 0 and line.length() + word.length() >= 32) or (count >= 3 and line.right(1) in [".", "!", "?"]):
			out.append(line)
			line = ""
			count = 0
		line += (" " if count else "") + word
		count += 1
	out.append(line)
	return out


func phrase() -> String:
	return phrases[phrase_index] if not phrases.is_empty() else text


## How long it takes to say and to read.
static func time_for(words: String) -> float:
	var t := float(words.length()) / LETTERS
	for k in PAUSE:
		t += float(words.count(k)) * float(PAUSE[k])
	return t + maxf(READ_LEAST, float(words.length()) * READ) + 0.25 * (_phrases(words).size() - 1)


## `at`: where he speaks from, seen from the car; ZERO: the driver's mouth.
static func say(car: Node3D, words: String, secs := 4.0, at := Vector3.ZERO, rank_ := 1) -> CarBubble:
	var b := of(car)
	if b == null:
		b = CarBubble.new()
		b.name = "Bubble"
		car.add_child(b)
	if car is TrafficCar:
		b.mind = (car as TrafficCar).mind
	b._home = at
	b.rank = rank_
	if words != b.text or not b.visible:
		b.text = words
		b.phrases = _phrases(words)
		b.phrase_index = 0
		b.phrase_start = 0
		b.typed = 0.0
		b._pause = 0.0
		b._waited = 0.0
		b._blip = 0.0
		b.left = maxf(secs * (1.0 if Plant.on("bubble_big") else 0.55), time_for(words))
	else:
		b.left = maxf(b.left, secs * 0.55)
	b.visible = words != ""
	b.position = b._spot()
	BubbleLayer.ready_for(car)
	return b


static func of(car: Node3D) -> CarBubble:
	return car.get_node_or_null("Bubble") as CarBubble


static func hush(car: Node3D) -> void:
	var b := of(car)
	if b != null:
		b.left = 0.0
		b.visible = false


## m from which this player reads what `car` says.
static func reach(p: PlayerRig, car: Node3D) -> float:
	var van := p.vehicle as Camper      # (`seat` is the chair)
	if van == null:
		return SEEN
	var to := (car.global_position - van.global_position).normalized()
	var closing := van.linear_velocity.dot(to)
	if closing < 1.0:                # he drives up to a parked van: that is not driving towards him
		return SEEN
	if car is TrafficCar:
		closing -= (car as TrafficCar)._heading.dot(to) * (car as TrafficCar).speed
	return SEEN + clampf(closing, 0.0, COMING)


## Is a player near enough to read him?
static func near(car: Node3D) -> bool:
	for p in car.get_tree().get_nodes_in_group("player"):
		if p is PlayerRig and (p as PlayerRig).global_position.distance_to(car.global_position) < reach(p, car):
			return true
	return false


## What is up there now, "" for nothing (tests).
static func read(car: Node3D) -> String:
	var b := of(car)
	return b.text if b != null and b.visible else ""


## Is he speaking right now: his words still coming?
static func talks(car: Node3D) -> bool:
	var b := of(car)
	return b != null and b.visible and b.shown_t > 0.0 and b.typed < float(b.text.length())


func _ready() -> void:
	add_to_group("car_bubbles")


## His mouth, seen from the car.
func _spot() -> Vector3:
	if _home != Vector3.ZERO:
		return _home
	var car := get_parent() as Node3D
	var man: Variant = car.get("man")
	if man is Node3D and (man as Node3D).visible:
		return car.to_local((man as Node3D).get("head").to_global(Vector3(0, -0.08, -0.13)))
	if car is TrafficCar:
		var seat: Array = DriverHeads.SEATS.get((car as TrafficCar)._kind(), [])
		if not seat.is_empty():
			return (seat[0] as Vector3) + Vector3(0, 0.13, 0)
	return Vector3.UP * 1.4


func mouth() -> Vector3:
	return global_position


## For a van that drives before him: his words as its mirrors turn them the right way round again.
func _mirrored() -> void:
	var van := get_tree().get_first_node_in_group("camper") as Camper
	var car := get_parent() as Node3D
	var to := van.global_position - car.global_position if van != null else Vector3.ZERO
	to.y = 0.0
	var on := van != null and (van.driver != null or van.passenger != null) and to.length() > 3.0 and to.length() < MIRROR_SEEN and to.normalized().dot(-van.global_basis.z) > 0.5
	if _back == null:
		if not on:
			return
		_back = Node3D.new()
		_back.top_level = true
		add_child(_back)
		for k in 2:
			_back.add_child(MeshInstance3D.new())
		var w := Build.label3d("", Vector3.ZERO, Vector3.ZERO, 0.16, Color(0.05, 0.05, 0.05))
		w.fixed_size = true
		w.no_depth_test = true
		w.outline_size = 0
		w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		w.render_priority = 12
		_back.add_child(w)
		for g: GeometryInstance3D in _back.get_children():
			g.layers = IN_MIRRORS
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.visibility_range_end = MIRROR_SEEN
			g.extra_cull_margin = 8.0
	_back.visible = on
	if not on:
		return
	var z := to.normalized()
	_back.global_transform = Transform3D(Basis(-Vector3.UP.cross(z), Vector3.UP, z).scaled(Vector3.ONE * MIRROR_BIG), car.global_position + Vector3.UP * 0.7)
	var l := _back.get_child(2) as Label3D
	if l.text == phrase() and _back.get_meta("mind", -1) == mind:
		return
	_back.set_meta("mind", mind)
	l.text = phrase()
	l.width = MIRROR_WIDE
	var half := _half(l.text, MIRROR_WIDE)
	l.offset = Vector2(0, half.y + TAIL + (26.0 if mind == M.AGGRESSIVE else 0.0))
	l.pixel_size = PX
	l.font_size = LOOKS[mind][3]
	l.modulate = LOOKS[mind][1]
	for k in 2:
		var m := _back.get_child(k) as MeshInstance3D
		m.mesh = _shape(half, LOOKS[mind][4] if k == 0 else 0.0, 0.0, PX)
		var flat := _flat(LOOKS[mind][2 if k == 0 else 0], 10 + k)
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


## Half the plate round `words`, lines at most `wide`.
func _half(words: String, wide: float) -> Vector2:
	var font := ThemeDB.fallback_font
	var px := font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, wide, LOOKS[mind][3])
	return Vector2(px.x * 0.5 + 26.0, px.y * 0.5 + 16.0)


## A plate over a small tail whose tip is the origin; the pushy one's is a burst of spikes.
func _shape(half: Vector2, rim: float, lift := 0.0, px := PX) -> ArrayMesh:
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
			st.add_vertex(Vector3(v.x, v.y, 0) * px)
	var top := mid.y - half.y + 8.0
	for v: Vector2 in [Vector2(-24 - rim * 1.3, top), Vector2(24 + rim * 1.3, top), Vector2(0, -rim * 2.0)]:
		st.add_vertex(Vector3(v.x, v.y, 0) * px)
	return st.commit()


## How far the middle of the plate is over the tail's tip.
func _middle(half: Vector2) -> float:
	return half.y + TAIL + (26.0 if mind == M.AGGRESSIVE else 0.0)


func _process(delta: float) -> void:
	if not visible:
		return
	position = _spot()
	shown_t -= delta
	if shown_t <= 0.0 and _waited < WAITS and BubbleLayer.busy(self):      # another one is speaking: his words wait a little
		_waited += delta
	else:
		left -= delta
	if shown_t > 0.0 or not BubbleLayer.any():
		_type(delta)
	if left <= 0.0:
		visible = false
	_mirrored()


func _type(delta: float) -> void:
	if typed >= float(text.length()):
		return
	_pause -= delta
	if _pause > 0.0:
		return
	var end := phrase_start + phrase().length()
	if int(typed) >= end and phrase_index + 1 < phrases.size():
		phrase_start = end + 1
		phrase_index += 1
		typed = float(phrase_start)
		end = phrase_start + phrase().length()
	var was := int(typed)
	typed = minf(typed + LETTERS * delta, float(end))
	for k in range(was, int(typed)):
		if PAUSE.has(text[k]) and (k + 1 >= text.length() or text[k + 1] == " "):
			_pause = PAUSE[text[k]]
			typed = float(k + 1)
			break
	if int(typed) == end and end < text.length():
		_pause += 0.42
	_blip -= delta
	if _blip <= 0.0 and was < text.length() and text[was] != " ":
		_blip = 0.075
		_murmur(text.unicode_at(was))


## One soft syllable: no word, only how he sounds.
func _murmur(letter: int) -> void:
	if Sfx.muted or not is_inside_tree():
		return
	if _voices.is_empty():
		for v: Array in [[700.0, 1100.0], [480.0, 1700.0], [420.0, 850.0]]:      # ah, eh, oh
			_voices.append(_vowel(v[0], v[1]))
	var v: Array = VOICE[mind]
	var p := AudioStreamPlayer3D.new()
	p.stream = _voices[letter % _voices.size()]
	p.pitch_scale = float(v[0]) / 160.0 * (1.0 + float(v[1]) * (float(letter * 7 % 11) / 5.0 - 1.0))
	p.volume_db = v[2]
	p.unit_size = 5.0
	p.max_distance = 40.0
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


## 90 ms of a voice at 160 Hz with its two loudest bands at `a` and `b` Hz.
static func _vowel(a: float, b: float) -> AudioStreamWAV:
	const RATE := 22050
	var n := int(RATE * 0.09)
	var data := PackedByteArray()
	data.resize(n * 2)
	for k in n:
		var t := float(k) / RATE
		var x := 0.0
		for h in range(1, 14):
			var f := 160.0 * float(h)
			x += sin(TAU * f * t) * (exp(-pow((f - a) / 170.0, 2.0)) + 0.6 * exp(-pow((f - b) / 220.0, 2.0)) + 0.35 / float(h))
		var env := smoothstep(0.0, 0.012, t) * (1.0 - smoothstep(0.045, 0.088, t))
		data.encode_s16(k * 2, int(clampf(x * env * 0.28, -1.0, 1.0) * 26000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w
