extends Node3D
## The free span pulls at guide. A turn around a post redirects that pull:
## walking away from the post takes in the same amount of line at the stern.

const POSTS := [Vector3(6.8, 1.02, 10.32), Vector3(10.5, 1.02, 10.32), Vector3(15, 1.02, 10.32)]
const NAMES := ["swing_rope_inner", "swing_rope", "swing_rope_outer"]
const HAUL_RATE := 2.0
const SEGMENTS := 8
var guide: Vector3 = POSTS[1]
var length := 12.0
var holder: PlayerRig
var post := 1 # -1 for a free end
var _tail := 0.0
var _turns: Array[Node3D] = []
var _line: Array[MeshInstance3D] = []
var _coil: Area3D
var _wait_release := false
var _creak := 0.0
var _hint := 0.0


func setup(b) -> void:
	var wood := ToonMat.make(Color("674332"))
	var wear := ToonMat.make(Color("ba8659"))
	var steel := ToonMat.make(b.C_STEEL)
	var hemp := ToonMat.make(Color("ffcf78"))
	for i in POSTS.size():
		var at: Vector3 = POSTS[i]
		b.poi[NAMES[i]] = transform * at
		add_child(Build.solid_cyl(0.17, 1.06, wood, at - Vector3.UP * 0.27))
		add_child(Build.cyl(0.175, 0.28, wear, at))
		add_child(Build.cyl(0.2, 0.09, steel, at + Vector3.UP * 0.22))
		add_child(Build.cyl(0.23, 0.12, steel, at - Vector3.UP * 0.74))
		var area := Build.interact_area(Vector3(0.87, 1.2, 0.87), at - Vector3.UP * 0.2,
			"Stern rope", _use.bind(i), NAMES[i])
		area.set_meta("prompt_fn", _prompt.bind(i))
		add_child(area)
		var turns := Node3D.new()
		add_child(turns)
		turns.position = at
		_turns.append(turns)
		for j in range(-1, 2):
			turns.add_child(_loop(hemp, 0.197, j * 0.055))
	_coil = Build.interact_area(Vector3(0.95, 0.45, 0.95), Vector3.ZERO, "Pick up stern rope", _use.bind(-1))
	add_child(_coil)
	for j in 3:
		_coil.add_child(_loop(hemp, 0.15 + j * 0.061, 0.0))
	for j in SEGMENTS + 1:
		var piece := Build.cyl(0.037, 1.0, hemp, Vector3.ZERO, Vector3.ZERO, 8, "SternLine")
		add_child(piece)
		piece.visible = false
		_line.append(piece)
	_show_end()


func _loop(mat: Material, radius: float, y: float) -> MeshInstance3D:
	var ring := TorusMesh.new()
	ring.outer_radius = radius + 0.031
	ring.inner_radius = radius - 0.031
	ring.rings = 16
	ring.ring_segments = 8
	return Build.node(ring, mat, Transform3D(Basis.IDENTITY, Vector3.UP * y))


func _show_end() -> void:
	for i in _turns.size():
		_turns[i].visible = i == post
		_turns[i].get_child(0).visible = holder == null
		_turns[i].get_child(2).visible = holder == null
	_coil.visible = post < 0 and holder == null
	_coil.collision_layer = 4 if _coil.visible else 0
	_coil.position = guide


func _prompt(p: PlayerRig, i: int) -> String:
	if holder == null and i != post:
		return ""
	if holder != null and holder != p:
		return ""
	var modifier := p.dev.glyph("crouch")
	if holder == null:
		return "Take stern rope   [%s + %s] Keep a turn" % [modifier, p.dev.glyph("interact")]
	return "Tie off   [%s + %s] %s" % [modifier, p.dev.glyph("interact"), "Unwrap" if post == i else "Wrap"]


func _on_landing(p: PlayerRig) -> bool:
	var at := to_local(p.global_position)
	return at.x >= 4.5 and at.x <= 16.0 and at.z >= 9.9 and at.z <= 14.0 and at.y > -0.15


func _use(p: PlayerRig, i: int) -> void:
	if holder != null and holder != p:
		return
	if holder == null and post != i:
		return
	if p.held != null or p.seat != null or p.bench != null or not _on_landing(p):
		p.say("Stand on the landing with empty hands.", 2.0)
		return
	var wrap := p.dev.held("crouch")
	if holder == null:
		holder = p
		post = i if wrap else -1
	elif wrap:
		post = -1 if post == i else i
	else:
		post = i
		holder = null
		p.message.emit("Stern tied off.", 1.5)
	_wait_release = true
	_tail = 0.0
	if post >= 0:
		guide = POSTS[post]
		if holder != null:
			_tail = guide.distance_to(_hand())
	_hint = 0.0
	_show_end()


func _hand() -> Vector3:
	var arm := holder.get_node("Avatar/ArmR") as Node3D
	return to_local(arm.to_global(Vector3.DOWN * 0.34))


func _drop() -> void:
	# Keep the loose end on the planks even if the owner falls or is taken.
	if post < 0:
		guide = Vector3(clampf(guide.x, 5.7, 15.6), 0.26, 11.35)
	holder = null
	_tail = 0.0
	_show_end()


func _work(dt: float) -> void:
	var p := holder
	if p.held != null or p.seat != null or p.bench != null or p.ladder != null or p.knocked_t > 0.0 \
			or p.taken_hold > 0.0 or not _on_landing(p):
		_drop()
		return
	var hand := _hand()
	if post < 0:
		guide = Vector3(clampf(hand.x, 6.0, 15.5), 0.31, 10.0)
	else:
		var distance := guide.distance_to(hand)
		length = clampf(length + (_tail - distance), 1.0, 22.0)
		_tail = distance
	if not p.dev.held("interact"):
		_wait_release = false
	if p.map_open or p.plan_open or p.journal_open or p.phone_open or p.wheel_open or p.dev.held("zoom"):
		return
	var down := p.pitch < -1.0
	if p.current_target == null and not _wait_release and p.dev.held("interact"):
		if down and p.dev.just_pressed("interact"):
			_drop()
			p.message.emit("Stern tied off." if post >= 0 else "Rope on the landing.", 2.0)
			return
		if not down:
			var rate := HAUL_RATE if p.dev.held("crouch") else -HAUL_RATE
			length = clampf(length + rate * dt, 1.0, 22.0)
	_hint -= dt
	if _hint <= 0.0 and not p._editing_naresh():
		var key := p.dev.glyph("interact")
		var text := "Look over water   [%s] Haul   [%s + %s] Let out" % [key, p.dev.glyph("crouch"), key]
		if down:
			text = "[%s] %s" % [key, "Tie off" if post >= 0 else "Drop rope"]
		p.message.emit("%.1f m   %s" % [length, text], 1.2)
		_hint = 0.5


func tick(dt: float, stern: Vector3) -> void:
	var before := length
	if holder != null:
		_work(dt)
	if holder == null and post < 0:
		# An unattended coil pays out instead of acting as a fourth post.
		length = minf(22.0, maxf(length, stern.distance_to(guide) + 0.2))
	_creak -= dt
	var slack := length - guide.distance_to(stern)
	if _creak <= 0.0 and slack < 0.25 and before > length:
		Sfx.play3d("creak", to_global(guide), -6.0)
		_creak = 1.4
	# A taut line straightens. Leave surplus hanging over the water.
	var sag := clampf(slack * 0.65, 0.0, 1.7)
	var prev := stern
	for i in SEGMENTS:
		var t := float(i + 1) / SEGMENTS
		var at := stern.lerp(guide, t) - Vector3.UP * (4.0 * t * (1.0 - t) * sag)
		_segment(_line[i], prev, at)
		prev = at
	if holder != null:
		_segment(_line[SEGMENTS], guide, _hand())
	else:
		_line[SEGMENTS].visible = false


func _segment(piece: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var v := b - a
	piece.visible = v.length_squared() > 0.0001
	if piece.visible:
		var frame := Basis(Quaternion(Vector3.UP, v.normalized()))
		frame.y *= v.length() + 0.01
		piece.transform = Transform3D(frame, (a + b) * 0.5)


func save_state() -> Dictionary:
	return {"length": length, "post": post, "holder": holder.index if holder != null else -1,
		"x": guide.x, "y": guide.y, "z": guide.z, "tail": _tail}


func load_state(d: Dictionary, players: Array) -> void:
	length = clampf(float(d.get("length", 12.0)), 1.0, 22.0)
	post = clampi(int(d.get("post", 1)), -1, POSTS.size() - 1)
	var index := int(d.get("holder", -1))
	holder = players[index] if index >= 0 and index < players.size() else null
	guide = POSTS[post] if post >= 0 else Vector3(d["x"], d["y"], d["z"])
	_tail = float(d.get("tail", 0.0))
	_wait_release = true
	_hint = 0.0
	_creak = 0.0
	if index >= 0 and holder == null:
		_drop()
	else:
		_show_end()
