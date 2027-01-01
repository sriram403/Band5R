class_name SnowAnswers
extends Node3D

## What the hollow answers when somebody crashes or tumbles (the user, 2026-12-28: "the reaction makes the action, like
## in a joke"). A tree that is hit drops its snow on you and stays bare; crows go up and settle somewhere else; a fall
## leaves your shape in the snow; you come up with snow on your head, and it slides off by itself; the van rocks when
## the sledge bangs into it. Never the same twice running: `_other` never gives the last pick again.

const LOUD := 4.2                    ## m/s lost: the crows hear that
const HOLES := 14

var sledge: Sledge
var trees: Array[Node3D] = []        ## each with meta "h", its snow in the child "SnowCap"
var crows: Array[Dictionary] = []    ## node, wings, tree, from, to, t (< 0: perched), long, side
var holes: Array[Node3D] = []
var done := {"tree": 0, "crows": 0, "hole": 0, "head": 0, "van": 0}      ## how often (tests)
var _last := {}
var _down := {}                      ## PlayerRig -> true while its fall has not left a shape yet
var _heads := {}                     ## PlayerRig -> [the snow on it, s left]


## One of `n`, never the one it gave last time.
func _other(what: String, n: int) -> int:
	var k := randi() % n
	if k == int(_last.get(what, -1)):
		k = (k + 1 + randi() % (n - 1)) % n
	_last[what] = k
	return k


func open(s: Sledge, all: Array[Node3D]) -> void:
	sledge = s
	trees = all
	sledge.crashed.connect(_crashed)
	var black := ToonMat.make(Color(0.05, 0.05, 0.06), 0.0)
	var near := trees.filter(func(t: Node3D) -> bool: return absf(t.position.x) < 34.0 and t.position.z > -56.0)
	for i in mini(9, near.size()):
		var c := Node3D.new()
		c.name = "Crow%d" % i
		add_child(c)
		c.add_child(Build.sphere(0.11, black, Vector3.ZERO, Vector3(0.8, 0.8, 1.7), "Body"))
		c.add_child(Build.sphere(0.07, black, Vector3(0, 0.07, -0.18), Vector3.ONE, "Skull"))
		var wings := []
		for side in [-1.0, 1.0]:
			var w := Node3D.new()
			w.add_child(Build.box(Vector3(0.36, 0.015, 0.16), black, Vector3(0.19 * side, 0, 0), Vector3.ZERO, "Wing"))
			w.position = Vector3(0.04 * side, 0.04, 0)
			c.add_child(w)
			wings.append(w)
		# two or three together, not one a tree
		var d := {"node": c, "wings": wings, "tree": near[(i / 3 * 5 + int(i % 3 == 2)) % near.size()], "t": -1.0, "n": i}
		crows.append(d)
		_perch(d)


func _perch(d: Dictionary) -> void:
	var c: Node3D = d["node"]
	c.global_position = _twig(d)
	c.rotation = Vector3(0.25, float(d["n"]) * 1.9 + randf(), 0)
	for i in 2:
		(d["wings"][i] as Node3D).rotation.z = (1.25 if i == 0 else -1.25)


func _twig(d: Dictionary) -> Vector3:
	var t: Node3D = d["tree"]
	var h: float = t.get_meta("h")
	var a := float(d["n"]) * 2.4
	return t.global_position + Vector3(cos(a) * 0.07 * h * float(d["n"] % 3), h * (1.0 - 0.17 * (d["n"] % 3)), sin(a) * 0.07 * h * float(d["n"] % 3))


func _crashed(lost: float, was: Vector3) -> void:
	var at := sledge.global_position + was.normalized() * 1.1
	var hit: Node3D = null
	for t in trees:
		if Vector2(t.global_position.x - at.x, t.global_position.z - at.z).length() < 1.7:
			hit = t
	if hit != null:
		_tree(hit, was)
	if lost > LOUD:
		_crows(at)
	var van := get_tree().get_first_node_in_group("camper") as RigidBody3D
	if van != null:
		var l := van.to_local(sledge.global_position)
		if absf(l.x) < 3.0 and absf(l.z) < 4.6:
			_van(van, was, lost)


## The whole crown lets go, a little after the bang: time to look up.
func _tree(t: Node3D, was: Vector3) -> void:
	var tw := create_tween()
	var lean := Vector3(was.z, 0, -was.x).normalized() * randf_range(0.05, 0.10)
	var rest := t.rotation
	for k in 5:
		tw.tween_property(t, "rotation", rest + lean * pow(-0.62, k), 0.09)
	tw.tween_property(t, "rotation", rest, 0.12)
	Sfx.play3d(["hit_wood_heavy", "hit_wood", "creak"][_other("bark", 3)], t.global_position + Vector3.UP, 0.0, 0.15)
	var cap := t.get_node_or_null("SnowCap") as Node3D
	if cap == null or not cap.visible:
		return
	done["tree"] += 1
	var h: float = t.get_meta("h")
	get_tree().create_timer(randf_range(0.30, 0.55), false).timeout.connect(func() -> void:
		cap.visible = false
		var how := _other("fall", 3)      # all at once, in a long stream, in a few big lumps
		_drop(t.global_position + Vector3.UP * h * 0.55, h, [90, 140, 26][how], [0.95, 0.25, 0.8][how], [1.0, 0.8, 2.8][how])
		Sfx.play3d(["splat", "hit_soft", "sand_brush"][how], t.global_position + Vector3.UP, 2.0, 0.2, 0.7)
		get_tree().create_timer(0.55, false).timeout.connect(func() -> void:
			for p: PlayerRig in get_tree().get_nodes_in_group("player"):
				if p.global_position.distance_to(t.global_position) < h * 0.34 + 1.4:
					_snow_on(p, 1.7)))


func _drop(at: Vector3, h: float, n: int, at_once: float, big: float) -> void:
	var e := CPUParticles3D.new()
	var m := SphereMesh.new()
	m.radius = 0.11
	m.height = 0.18
	m.radial_segments = 7
	m.rings = 4
	m.material = ToonMat.make(Color(0.80, 0.81, 0.84), 0.0)
	e.mesh = m
	e.one_shot = true
	e.amount = n
	e.explosiveness = at_once
	e.lifetime = 1.3
	e.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	e.emission_box_extents = Vector3(h * 0.17, h * 0.25, h * 0.17)
	e.direction = Vector3.DOWN
	e.spread = 25.0
	e.gravity = Vector3(randf_range(-0.8, 0.8), -9.0, randf_range(-0.8, 0.8))
	e.initial_velocity_min = 0.2
	e.initial_velocity_max = 1.6
	e.scale_amount_min = 0.5 * big
	e.scale_amount_max = 1.6 * big
	add_child(e)
	e.global_position = at
	e.emitting = true
	e.finished.connect(e.queue_free)


func _crows(at: Vector3) -> void:
	var up := 0
	for d in crows:
		var c: Node3D = d["node"]
		if d["t"] >= 0.0 or c.global_position.distance_to(at) > 48.0 or randf() < 0.12:
			continue
		up += 1
		d["from"] = c.global_position
		var to: Node3D = d["tree"]
		while to == d["tree"]:
			to = trees.pick_random()
		d["tree"] = to
		d["t"] = 0.0
		d["wait"] = randf_range(0.05, 0.7)     # they don't all start at once
		d["long"] = clampf(c.global_position.distance_to(_twig(d)) / 7.0, 4.0, 11.0)
		d["side"] = Vector3(randf_range(-9, 9), randf_range(7, 15), randf_range(-9, 9))
	if up > 0:
		done["crows"] += 1
		Sfx.play3d("caw", at + Vector3.UP * 6.0, 2.0, 0.22)


func _van(van: RigidBody3D, was: Vector3, lost: float) -> void:
	done["van"] += 1
	if van is Camper:                    # parked it is frozen in place: free for as long as it rocks
		(van as Camper)._teleport_hold = 1.6
	van.freeze = false
	van.sleeping = false
	var k: float = clampf(lost / 8.0, 0.4, 1.3) * [0.8, 1.0, 1.25][_other("van", 3)]
	van.angular_velocity += Vector3.UP.cross(was.normalized()) * 0.8 * k
	van.linear_velocity += was.normalized() * 0.35 * k
	Sfx.play3d(["bang", "hit_metal_heavy", "door_close"][_other("van sound", 3)], sledge.global_position, 3.0, 0.2, 0.85)


# --- who fell ------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		if p.knocked_t > 0.0 and not _down.has(p):
			_down[p] = false
		elif p.knocked_t <= 0.0 and _down.has(p):
			_down.erase(p)
		if _down.has(p) and not _down[p] and p.is_on_floor() and p.knocked_t < 0.5:
			_down[p] = true
			if Landscape.road_distance(p.global_position.x, p.global_position.z) > 6.0:
				_hole(p)
				_snow_on(p, [0.8, 1.0, 1.3][_other("head", 3)])
	for p: PlayerRig in _heads.keys():
		var h: Array = _heads[p]
		h[1] -= delta * (2.0 if p.dev != null and p.dev.move().length() > 0.5 else 1.0)
		if h[1] <= 0.0:
			var lump := h[0] as Node3D
			_heads.erase(p)
			var at := lump.global_position
			lump.reparent(self)
			var tw := create_tween()
			var aside := Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.5, 0.5))
			var g := Vector3(at.x, Landscape.ground(at.x, at.z), at.z) + aside
			tw.tween_property(lump, "global_position", g, 0.42).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			tw.tween_callback(func() -> void:
				Sfx.play3d("hit_soft", g, -10.0, 0.25, 1.3)
				_drop(g + Vector3.UP * 0.2, 0.8, 10, 1.0, 0.5))
			tw.tween_property(lump, "scale", Vector3.ONE * 0.05, 1.2)
			tw.tween_callback(lump.queue_free)


## A heap on the hat; the other one sees it, you see it slide past your eyes.
func _snow_on(p: PlayerRig, big: float) -> void:
	if _heads.has(p):
		return
	done["head"] += 1
	var white := ToonMat.make(Color(0.78, 0.79, 0.82), 0.004)
	var n := Node3D.new()
	n.name = "SnowOnHead"
	n.add_child(Build.sphere(0.20 * big, white, Vector3.ZERO, Vector3(1.25, 0.75, 1.2), "Heap"))
	for i in 1 + _other("lumps", 3):
		n.add_child(Build.sphere(randf_range(0.06, 0.12) * big, white, Vector3(randf_range(-0.2, 0.2), randf_range(0.0, 0.1), randf_range(-0.2, 0.2)), Vector3.ONE, "Lump"))
	for m in n.get_children():
		(m as VisualInstance3D).layers = 1 << (1 + p.index)
	p._mesh_root.get_node("Head").add_child(n)
	n.position = Vector3(randf_range(-0.05, 0.05), 0.36, 0)
	n.rotation = Vector3(randf_range(-0.2, 0.2), randf() * TAU, randf_range(-0.2, 0.2))
	_heads[p] = [n, randf_range(2.6, 6.0)]


## Where you landed, arms and legs as they fell. It stays.
func _hole(p: PlayerRig) -> void:
	done["hole"] += 1
	var deep := ToonMat.make(Color(0.30, 0.31, 0.35), 0.0)
	var lip := ToonMat.make(Color(0.62, 0.63, 0.65), 0.0)
	var at := p.global_position
	var e := 0.5
	var up := Vector3(Landscape.ground(at.x - e, at.z) - Landscape.ground(at.x + e, at.z), 2.0 * e,
		Landscape.ground(at.x, at.z - e) - Landscape.ground(at.x, at.z + e)).normalized()
	var n := Node3D.new()
	n.name = "Shape"
	add_child(n)
	var f := Basis(Vector3.UP, p.yaw + randf_range(-0.5, 0.5)) * Vector3.FORWARD
	var x := f.cross(up).normalized()
	n.global_transform = Transform3D(Basis(x, up, x.cross(up)), Vector3(at.x, LongSlide.ground(at.x, at.z), at.z))
	var pose := _other("pose", 4)          # a star, a run, a dive, one arm up
	var arms: Array = [[1.0, -1.0], [0.4, -2.2], [0.15, -0.15], [0.1, -1.7]][pose]
	var legs: Array = [[2.6, -2.6], [2.4, -3.0], [3.0, -3.0], [2.7, -3.1]][pose]
	var parts := [[Vector3(0, 0, 0.05), 0.0, Vector2(0.30, 0.42)], [Vector3(0, 0, -0.52), 0.0, Vector2(0.27, 0.22)]]
	for i in 2:
		parts.append([Vector3(sin(arms[i]) * 0.48, 0, -0.22 - cos(arms[i]) * 0.40), -arms[i], Vector2(0.11, 0.34)])
		parts.append([Vector3(sin(legs[i]) * 0.42, 0, 0.42 - cos(legs[i]) * 0.42), -legs[i], Vector2(0.13, 0.42)])
	for q: Array in parts:
		var r: Vector2 = q[2]
		n.add_child(Build.sphere(1.0, lip, q[0], Vector3(r.x + 0.08, 0.035, r.y + 0.08), "Lip"))
		n.add_child(Build.sphere(1.0, deep, q[0], Vector3(r.x, 0.055, r.y), "Deep"))
		for k in [1, 2]:
			(n.get_child(n.get_child_count() - k) as Node3D).rotation.y = q[1]
	Build.join(n)
	holes.append(n)
	if holes.size() > HOLES:
		(holes.pop_front() as Node3D).queue_free()


func _process(delta: float) -> void:
	for d in crows:
		if d["t"] < 0.0:
			continue
		if d.get("wait", 0.0) > 0.0:
			d["wait"] -= delta
			continue
		d["t"] += delta / float(d["long"])
		var c: Node3D = d["node"]
		if d["t"] >= 1.0:
			d["t"] = -1.0
			_perch(d)
			continue
		var k := smoothstep(0.0, 1.0, d["t"])
		var at := (d["from"] as Vector3).lerp(_twig(d), k) + (d["side"] as Vector3) * sin(PI * float(d["t"]))
		var go := at - c.global_position
		if go.length() > 0.01 and absf(go.normalized().y) < 0.98:
			c.look_at(at + go, Vector3.UP)
		c.global_position = at
		var flap := sin(float(d["t"]) * float(d["long"]) * 17.0 + float(d["n"])) * 0.8
		(d["wings"][0] as Node3D).rotation.z = -flap
		(d["wings"][1] as Node3D).rotation.z = flap


## As at the start: the trees white again, no shapes in the snow.
func put_back() -> void:
	for t in trees:
		var cap := t.get_node_or_null("SnowCap") as Node3D
		if cap != null:
			cap.visible = true
	for h in holes:
		h.queue_free()
	holes.clear()
	for p in _heads:
		(_heads[p][0] as Node3D).queue_free()
	_heads.clear()
