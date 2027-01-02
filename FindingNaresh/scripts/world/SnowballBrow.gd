class_name SnowballBrow
extends Node3D

## Where the world's longest snowball starts (design/FUN.md, 3): a few big lumps lie on the lookout's edge, frozen to the
## snow, and a drift behind them to pack more from. Also what a GiantSnowball does where it bursts, its tracks, and the
## heaps that stay (at most HEAPS). Place it with `build`: origin on the edge, +Z down the hill. One in the world.

const LUMPS := [[Vector2(-2.3, 1.6), 0.30], [Vector2(0.9, 2.2), 0.36], [Vector2(2.0, 1.3), 0.25], [Vector2(3.9, 1.9), 0.32]]
const DRIFT := Vector2(-4.6, -0.6)
const HEAPS := 6
const BALLS := 10                    ## rolling or lying about at once; the oldest one nobody holds slumps
const STOPS := 5.0                   ## s a driver stands there and swears
const TELLS := 28.0

static var now: SnowballBrow

var bare := false                     ## without its lumps and drift: only what balls do (toys/BallRope)
var heaps: Array[Node3D] = []
var bursts := {"van": 0, "car": 0, "tree": 0, "wall": 0, "rest": 0}      ## (tests)
var _tracks: SnowTracks
var _stopped := {}                   ## car -> s left
var _tell := {}                      ## car -> true: has a story for P1
var _t := 0.0


static func build(parent: Node3D, at: Transform3D) -> SnowballBrow:
	var b := SnowballBrow.new()
	b.name = "SnowballBrow"
	b.transform = at
	parent.add_child(b)
	return b


func _enter_tree() -> void:
	now = self


func _exit_tree() -> void:
	if now == self:
		now = null


func _ready() -> void:
	_tracks = SnowTracks.make(5000, 1.0, Color(0.74, 0.77, 0.83))
	add_child(_tracks)
	_tracks.global_transform = Transform3D.IDENTITY
	_tracks.custom_aabb = AABB(Vector3(-700, -40, 1250), Vector3(860, 260, 680))
	if bare:
		_tracks.custom_aabb = AABB(Vector3(-400, -40, -400), Vector3(800, 120, 800))
		return
	var snow := ToonMat.make(Color(0.90, 0.92, 0.95), 0.0)
	var d := Node3D.new()
	d.name = "Drift"
	add_child(d)
	d.global_position = _ground(global_transform * Vector3(DRIFT.x, 0, DRIFT.y))
	for s: Array in [[Vector3(-0.8, 0, 0.1), 0.75], [Vector3(0.1, 0.05, -0.1), 0.9], [Vector3(1.0, -0.05, 0.15), 0.65]]:
		d.add_child(Build.sphere(s[1], snow, s[0], Vector3(1.4, 0.75, 1.0), "Drift"))
	Build.join(d)
	var a := Build.interact_area(Vector3(3.2, 1.2, 1.9), Vector3(0.1, 0.4, 0), "", _pack, "SnowArea")
	a.set_meta("tag_name", "snow")
	a.set_meta("prompt_fn", func(p) -> String: return "Make a snowball" if p.held == null else "")
	d.add_child(a)
	_lumps.call_deferred()


func _lumps() -> void:
	await get_tree().physics_frame
	for l: Array in LUMPS:
		var g := GiantSnowball.new()
		add_child(g)
		g.put(_ground(global_transform * Vector3(l[0].x, 0, l[0].y)), l[1], 1.0)


static func _ground(w: Vector3) -> Vector3:
	return Vector3(w.x, Landscape.ground(w.x, w.z), w.z)


func _pack(p: PlayerRig) -> void:
	var relay := get_tree().get_first_node_in_group("lookout_relay") as LookoutRelay
	if relay != null and p.held == null:
		relay.make_snowball(p)


## A packed snowball that lies on snow, and two hands on it: from now on it grows.
static func from_ball(sb: Snowball, p: PlayerRig) -> GiantSnowball:
	if now == null:
		return null
	var all := now.get_tree().get_nodes_in_group("giant_snowball").filter(func(b: GiantSnowball) -> bool: return b.stuck <= 0.0 and not b.burst)
	if all.size() >= BALLS:
		for b: GiantSnowball in all:
			if b.hands.is_empty() and b.inside.is_empty():
				b._burst(null, b.global_position)
				break
	var g := GiantSnowball.new()
	now.add_child(g)
	g.put(sb.global_position, GiantSnowball.FOOTBALL)
	sb.queue_free()
	g.take(p)
	return g


static func snow_at(at: Vector3) -> bool:
	return now != null and Mountain.snow(at.x, at.z, at.y) > 0.3 and Landscape.road_distance(at.x, at.z) > Landscape.ROAD_HALF + 0.5 \
		and absf(at.y - Landscape.ground(at.x, at.z)) < 0.5


func track(b: GiantSnowball, at: Vector3, n: Vector3) -> void:
	_tracks.mark(b.get_instance_id(), at, n, b.r * 1.1)


## The cracks in the crust round a lump that is being rocked; they stay as its empty bed.
func bed(b: GiantSnowball) -> Node3D:
	var at := b.global_position
	var g := _ground(at)
	var n := Vector3(Landscape.ground(at.x - 0.5, at.z) - Landscape.ground(at.x + 0.5, at.z), 1.0,
		Landscape.ground(at.x, at.z - 0.5) - Landscape.ground(at.x, at.z + 0.5)).normalized()
	var h := Node3D.new()
	h.name = "Bed"
	add_child(h)
	h.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, n)), g + n * 0.015)
	var grey := ToonMat.make(Color(0.50, 0.53, 0.60), 0.0)
	h.add_child(Build.cyl(b.r * 0.62, 0.02, ToonMat.make(Color(0.62, 0.65, 0.71), 0.0), Vector3.ZERO, Vector3.ZERO, 11))
	for k in 9:
		var a := TAU * k / 9.0 + randf_range(-0.25, 0.25)
		var from := b.r * 0.55
		for s in 2:                     # each crack has a knee
			var long := b.r * randf_range(0.55, 0.95)
			var out := Vector3(cos(a), 0, sin(a))
			var mid := out * (from + long * 0.5)
			h.add_child(Build.box(Vector3(long, 0.008, 0.024 - 0.012 * s), grey, mid, Vector3(0, -rad_to_deg(a), 0), "Crack"))
			from += long * 0.95
			a += randf_range(-0.12, 0.12)
	Build.join(h)
	return h


## They get up again, and both have something to say about it.
func bowled_over(p: PlayerRig) -> void:
	get_tree().create_timer(2.2, false).timeout.connect(func() -> void:
		if is_instance_valid(p) and p.bench == null:
			p.think(["Snow. Everywhere.", "It didn't even slow down!", "I've got snow in my ears.", "Okay. Ow."].pick_random(), 2.5))
	for q: PlayerRig in get_tree().get_nodes_in_group("player"):
		if q != p and q.knocked_t <= 0.0 and q.global_position.distance_to(p.global_position) < 40.0:
			q.think(["Strike!", "Ooh. Right over.", "Down they go!"].pick_random(), 2.0)


# --- where it bursts ------------------------------------------------------------------

func burst(b: GiantSnowball, what: Variant, at: Vector3, go: Vector3) -> void:
	_tracks.mark(b.get_instance_id(), Vector3.INF, Vector3.UP)
	var c := b.global_position
	puff(c, 1.0 + b.r * 2.0)
	var kind := "rest"
	if what is Camper:
		kind = "van"
		_van(what, b, at, go)
	elif what is TrafficCar:
		kind = "car"
		_car(what, b, go)
	elif what is String:
		kind = "tree"
		_tree(at, b)
	elif what != null:
		kind = "wall"
	bursts[kind] += 1
	Sfx.play3d("splat", c, 4.0 if kind != "rest" else -4.0, 0.1, 0.6)
	if kind != "rest":
		Sfx.play3d("hit_soft", c, 6.0, 0.1, 0.5)
	_heap(c - go.normalized() * b.r * (0.8 if kind != "rest" else 0.0), b.r)
	print("[giant] burst on %s (%s): %.1f m across after %.0f m, %d hops, fastest %.1f m/s" % [kind, what, b.r * 2.0, b.gone, b.hops, b.fastest])
	if b.last_by != null and b.r > 0.6 and b.last_by.global_position.distance_to(c) > 25.0:
		b.last_by.think({"van": "That was our van.", "car": "Sorry! Wasn't me!", "tree": "Poor tree.", "wall": "Oops.", "rest": "All the way down!"}[kind], 3.0)


## The heap stays. Whatever drives through it later flattens it.
func _heap(at: Vector3, r: float) -> void:
	var h := Node3D.new()
	h.name = "BurstHeap"
	add_child(h)
	h.global_position = _ground(at)
	h.rotation.y = randf() * TAU
	var snow := ToonMat.make(Color(0.90, 0.92, 0.96), 0.0)
	for k in 9:
		var out := Vector3(randfn(0, 0.5), 0, randfn(0, 0.5)) * r
		var s := randf_range(0.30, 0.62) * r
		h.add_child(Build.sphere(s, snow, out + Vector3.UP * s * 0.15, Vector3(1.2, 0.75, 1.1), "Lump"))
	Build.join(h)
	h.set_meta("r", r)
	heaps.append(h)
	if heaps.size() > HEAPS:
		var old: Node3D = heaps.pop_front()
		var tw := old.create_tween()
		tw.tween_property(old, "scale", Vector3(0.6, 0.02, 0.6), 12.0)
		tw.tween_callback(old.queue_free)


func _van(van: Camper, b: GiantSnowball, at: Vector3, go: Vector3) -> void:
	var k := clampf(b.r, 0.3, 1.3)
	var d := go.normalized()
	Sfx.play3d("bang", at, 2.0 + 3.0 * k, 0.05, 0.8)
	var damage := van.get_node_or_null("VanDamage")
	if damage != null:
		damage.set("_rest", 1.0)           # snow: it shakes the van, it breaks nothing
	if van.tyre.raised <= 0.0:             # never off its jack
		van._teleport_hold = maxf(van._teleport_hold, 1.2)
		van.freeze = false
		van.sleeping = false
		van.linear_velocity += d * clampf(go.length() * 0.10, 0.4, 1.5) * k
		van.angular_velocity += Vector3.UP * clampf((at - van.global_position).cross(d).y * 0.12, -0.35, 0.35) * k
	van.thump(at, d)
	VanSnow.of(van).cover(k)
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		if p.seat != null and p.vehicle == van:
			var tw := p.create_tween()
			for a: float in [0.07, -0.05, 0.03, 0.0]:
				tw.tween_property(p, "cam_roll", a * k, 0.11)
			if p.seat_role == "driver":
				p.think("I can't see a thing! The wipers!", 3.5, p.dev.glyph("wipers"), func() -> bool: return VanSnow.of(van).left() > 0.4)


func _car(c: TrafficCar, b: GiantSnowball, go: Vector3) -> void:
	c.scare = STOPS
	_stopped[c] = STOPS
	c.speed *= 0.3
	c.honk()
	Sfx.play3d("bang", c.global_position, 2.0, 0.1, 0.9)
	# shoved a little sideways; he steers back as he drives on
	var side := Vector3(-c._heading.z, 0, c._heading.x)
	var d := -signf(go.dot(side)) * 0.5
	create_tween().tween_property(c, "_dodge", c._dodge + d, 0.25).set_ease(Tween.EASE_OUT)
	var high := 2.9 if c.body_half > 2.6 else 1.42
	var n := Node3D.new()
	n.name = "RoofHeap"
	n.set_meta("snow_splat", true)
	var snow := ToonMat.make(Color(0.93, 0.95, 0.98), 0.0)
	for k in 5:
		n.add_child(Build.sphere(randf_range(0.28, 0.5), snow, Vector3(randf_range(-0.4, 0.4), 0.05, randf_range(-0.7, 0.9)), Vector3(1.2, 0.7, 1.2), "Lump"))
	Build.join(n)
	c.add_child(n)
	n.position = Vector3(0, high, 0.2)
	RoadTalk.happened(c, "giant")
	_tell[c] = true


## Its snow comes down with a rush; a second load a little later, on whoever came to look.
func _tree(at: Vector3, _b: GiantSnowball) -> void:
	Sfx.play3d("hit_wood_heavy", at, 3.0)
	_fall(at + Vector3.UP * 4.5, 120)
	get_tree().create_timer(randf_range(6.0, 9.0), false).timeout.connect(func() -> void:
		Sfx.play3d("creak", at, 0.0)
		_fall(at + Vector3.UP * 4.0, 45)
		for p: PlayerRig in get_tree().get_nodes_in_group("player"):
			if p.seat == null and p.bench == null and Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() < 3.0:
				p.jolt()
				p.apply_smoke_whiteout(0.9)
				p.think("Down my neck. Of course.", 2.5))


func _fall(at: Vector3, n: int) -> void:
	var e := _flakes(n, 1.5)
	e.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	e.emission_box_extents = Vector3(1.6, 1.8, 1.6)
	e.explosiveness = 0.7
	e.direction = Vector3.DOWN
	e.spread = 20.0
	e.initial_velocity_max = 2.0
	e.scale_amount_max = 2.6
	add_child(e)
	e.global_position = at
	e.emitting = true
	Sfx.play3d("hit_soft", at - Vector3.UP * 3.0, 2.0, 0.1, 0.6)


static func _flakes(n: int, life: float) -> CPUParticles3D:
	var e := CPUParticles3D.new()
	var m := SphereMesh.new()
	m.radius = 0.10
	m.height = 0.17
	m.radial_segments = 6
	m.rings = 3
	m.material = ToonMat.make(Color(0.93, 0.95, 0.99), 0.0)
	e.mesh = m
	e.one_shot = true
	e.emitting = false
	e.amount = n
	e.lifetime = life
	e.gravity = Vector3(0, -8, 0)
	e.scale_amount_min = 0.5
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	e.finished.connect(e.queue_free)
	return e


static func puff(at: Vector3, k: float) -> void:
	if now == null:
		return
	var e := _flakes(int(clampf(40.0 * k, 16.0, 130.0)), 1.2)
	e.explosiveness = 0.95
	e.direction = Vector3.UP
	e.spread = 78.0
	e.initial_velocity_min = 1.0
	e.initial_velocity_max = 2.5 + 2.2 * k
	e.scale_amount_max = 1.0 + 0.8 * k
	now.add_child(e)
	e.global_position = at
	e.emitting = true


# --- later ----------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	for c in _stopped.keys():
		if not is_instance_valid(c):
			_stopped.erase(c)
			continue
		_stopped[c] -= delta
		c._blink = 3
		if _stopped[c] <= 0.0:
			c._blink = 0
			_stopped.erase(c)
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.2
	var van := get_tree().get_first_node_in_group("camper") as Camper
	for h: Node3D in heaps.duplicate():
		if h.has_meta("flat"):
			continue
		var over := van != null and van.linear_velocity.length() > 1.5 and _in(h, van.global_position, 2.0)
		if not over and Landscape.road_distance(h.global_position.x, h.global_position.z) < 6.0:
			for c: TrafficCar in get_tree().get_nodes_in_group("traffic_car"):
				over = over or (c.visible and c.speed > 1.5 and _in(h, c._pos, 1.2))
		if over:
			h.set_meta("flat", true)
			puff(h.global_position, 1.2)
			Sfx.play3d("splat", h.global_position, 0.0, 0.1, 0.8)
			h.create_tween().tween_property(h, "scale", Vector3(1.25, 0.15, 1.25), 0.15)
	if van == null or van.driver == null:
		return
	for c in _tell.keys():
		if not is_instance_valid(c) or not c.visible:
			_tell.erase(c)
		elif not _stopped.has(c) and c._pos.distance_to(van.global_position) < TELLS and c._heading.dot(van.global_position - c._pos) > 0.0:
			var talk := RoadTalk.of(c)
			if talk != null and talk._speak(c, "giant_told"):
				_tell.erase(c)


static func _in(h: Node3D, at: Vector3, more: float) -> bool:
	return Vector2(h.global_position.x - at.x, h.global_position.z - at.z).length() < float(h.get_meta("r")) + more and absf(h.global_position.y - at.y) < 3.0
