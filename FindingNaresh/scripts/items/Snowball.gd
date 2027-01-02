class_name Snowball
extends Carryable

## A snowball (#4, the lookout: fun mechanic no. 4). Made from old snow (E
## at a patch), thrown hard and fast with the throw key (G / LMB / pad RB).
## It bursts on whatever it hits: a puff of snow, a soft thud, and it tells
## what it hit: your partner gets a jolt and a line, Naresh complains, the
## van keeps a white splat for a while, a snow target (the patrol sign)
## loses a lump. Creatures hear it land like any thrown thing (a lure).
## Held too long away from the snow it melts.

const R := 0.09
const SPEED := 26.0              ## m/s: a good overarm throw
const NEAR := 0.32               ## m beside a person or a car that still counts as a hit
const MELT_S := 240.0            ## s in your hands (or lying about) before it's gone

var _life := MELT_S
var _thrower = null
var _burst := false
var _air := 0.0                  ## s in the air
var _way := Vector3.ZERO          ## the way it flew a tick ago (at the burst it has bounced already)
var struck: Node = null          ## what it burst on (for the snow_targets)


func _ready() -> void:
	item_name = "snowball"
	kind = "snowball"
	mass = 0.3
	add_child(Build.sphere(R, ToonMat.make(Color(0.94, 0.96, 0.99), 0.01), Vector3.ZERO, Vector3.ONE, "Ball"))
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = R
	cs.shape = sh
	add_child(cs)
	super._ready()
	max_contacts_reported = 4
	# put down on the mountain's snow, two hands roll it on: it grows (GiantSnowball)
	var pick: Callable = get_meta("prompt_fn")
	set_meta("prompt_fn", func(p) -> String: return "Roll it" if _rolls() else pick.call(p))
	set_meta("callback", func(p) -> void:
		if _rolls():
			SnowballBrow.from_ball(self, p)
		else:
			p.pick_up(self))


func _rolls() -> bool:
	return holders.is_empty() and not _thrown and not _burst and stowed_in == null and SnowballBrow.snow_at(global_position)


func throw_speed() -> float:
	return SPEED


## Thrown at what one looks at, like anything else (Carryable._aim), only harder.
func throw_from(p, dir: Vector3) -> void:
	_thrower = p
	super.throw_from(p, dir)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_air += delta if _thrown else 0.0
	if _air > 0.06 and holders.is_empty() and not _burst:      # not on whoever stands at the thrower's elbow
		var near := _brushed()
		if near != null:
			_on_hit(near)
			return
	if not _burst:
		_way = linear_velocity
	_life -= delta
	if _life < 10.0:
		scale = Vector3.ONE * maxf(0.2, _life / 10.0)
	if _life <= 0.0:
		for h in holders.duplicate():
			if h.has_method("drop_held") and h.get("held") == self:
				h.drop_held()
		queue_free()


## Somebody, or a car, it is just flying past by less than a hand's width.
func _brushed() -> Node:
	if Plant.on("ball_thin"):
		return null
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = NEAR
	q.shape = ball
	q.transform.origin = global_position
	q.collision_mask = 1 | 2 | 8
	q.exclude = [get_rid()] if not _thrower is CollisionObject3D else [get_rid(), (_thrower as CollisionObject3D).get_rid()]
	for h in get_world_3d().direct_space_state.intersect_shape(q, 8):
		if h["collider"] is TrafficCar or h["collider"] is PlayerRig or h["collider"] is Naresh:
			return h["collider"]
	return null


func _on_hit(body: Node) -> void:
	if _burst or not _thrown or not holders.is_empty():
		super._on_hit(body)
		return
	_burst = true
	struck = body
	var at := global_position
	_puff(get_tree().get_first_node_in_group("world_root"), at)
	Sfx.play3d("hit_soft", at, 0.0)
	Sfx.play3d("splat", at, -6.0, 0.1, 1.3)
	Hearing.emit(at, Hearing.ITEM_LANDS, "item")
	var who := ""
	if body is PlayerRig and body != _thrower:
		var q := body as PlayerRig
		q.set("_shake_t", 0.18)
		q.say("SPLAT! A snowball, right in the neck.", 3.0)
		who = "P%d" % (q.index + 1)
	elif body is Naresh:
		(body as Naresh).say(["Oi! That's cold!", "Hey! Not fair, I'm working!", "Right. You're getting one back."].pick_random())
		who = "Naresh"
	else:
		var van := _van_of(body)
		if van != null:
			_splat_on(van, at)
			who = "the van"
		elif body is StaticBody3D:
			_mark(at)
	if _thrower is PlayerRig and who != "":
		(_thrower as PlayerRig).say("Got %s!" % who, 2.0)
	for t in get_tree().get_nodes_in_group("snow_target"):
		t.snowball_hit(at)
	print("[snowball] burst at %s on %s" % [str(at), body.name if body else "?"])
	queue_free()


func _van_of(n: Node) -> Node3D:
	while n != null:
		if n is Camper:
			return n as Node3D
		n = n.get_parent()
	return null


## Snow bursting: a quick puff of white bits that drop.
static func _puff(root: Node, at: Vector3, bits := 34) -> void:
	if root == null:
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = bits
	p.lifetime = 0.7
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 4.5
	p.gravity = Vector3(0, -9.0, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var m := BoxMesh.new()
	m.size = Vector3(0.05, 0.05, 0.05)
	m.material = ToonMat.make(Color(0.95, 0.97, 1.0))
	p.mesh = m
	root.add_child(p)
	p.global_position = at
	p.emitting = true
	root.get_tree().create_timer(1.5).timeout.connect(p.queue_free)


## A flat white patch on the wall or the ground it burst on, gone in half a minute. It belongs to what it hit: on a door
## it turns with the door, on a hanging pan it swings along, slips off and drops (the user, 2027-01-02).
func _mark(at: Vector3) -> void:
	var root := get_tree().get_first_node_in_group("world_root") as Node3D
	var way := _way.normalized()
	if root == null or way == Vector3.ZERO:
		return
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at - way * 0.4, at + way * 0.6, 1, [get_rid()]))
	if hit.is_empty():
		return
	var n: Vector3 = hit["normal"]
	var s := Build.sphere(0.16, ToonMat.make(Color(0.95, 0.97, 1.0), 0.0), Vector3.ZERO, Vector3.ONE, "SnowMark")
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 6:                  # flung out round it, no two alike
		var a := TAU * i / 6.0 + randf_range(-0.4, 0.4)
		var bit := Build.sphere(randf_range(0.03, 0.075), ToonMat.make(Color(0.95, 0.97, 1.0), 0.0), Vector3(cos(a), 0.0, sin(a)) * randf_range(0.15, 0.27), Vector3.ONE, "Bit")
		bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.add_child(bit)
	var on := hit["collider"] as Node3D
	var hangs: bool = on.has_meta("hangs")
	(root if Plant.on("snow_in_air") else on).add_child(s)
	var b := Basis(Quaternion(Vector3.UP, n)) if n.dot(Vector3.UP) > -0.99 else Basis()
	var size := clampf(absf(float(on.get_meta("hangs"))) / 0.2, 0.6, 1.0) if hangs else 1.0
	s.global_transform = Transform3D(b.scaled_local(Vector3(1.1, 0.16, 0.9) * size), hit["position"])
	if hangs and not Plant.on("snow_in_air"):
		_slip(s, on, root)
	else:
		_melt(s)


static func _melt(s: Node3D) -> void:
	var tw := s.create_tween()
	tw.tween_interval(15.0)
	tw.tween_property(s, "scale", s.scale * 0.1, 15.0)
	tw.tween_callback(s.queue_free)


## Off a thing that hangs: it holds a moment, slides down the face, over the edge, and lands as a little heap.
## The meta "hangs" on the body: a round pan's radius, or minus half the height of something upright (the bell).
static func _slip(s: Node3D, on: Node3D, root: Node3D) -> void:
	var piv := on.get_parent() as Node3D
	s.reparent(piv)
	var from := s.position
	var r := float(on.get_meta("hangs"))
	var edge := on.position.y - (sqrt(maxf(0.0, r * r - from.x * from.x)) if r > 0.0 else -r)
	var tw := s.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_interval(0.9)
	tw.tween_property(s, "position:y", minf(edge, from.y), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: _drop.call_deferred(s, root))


static func _drop(s: Node3D, root: Node3D) -> void:
	s.reparent(root)
	var at := s.global_position
	var hit := s.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 12.0, 1))
	var floor_: Vector3 = hit["position"] if not hit.is_empty() else Vector3(at.x, Landscape.ground(at.x, at.z), at.z)
	var long := sqrt(maxf(0.02, at.y - floor_.y) / 4.9)
	var tw := s.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(s, "global_position:y", floor_.y, long).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(s, "rotation:x", s.rotation.x + 1.2, long)
	tw.tween_callback(func() -> void:
		s.global_transform = Transform3D(Basis.from_scale(Vector3(0.75, 0.4, 0.65)), floor_)
		_puff(root, floor_, 12)
		Sfx.play3d("hit_soft", floor_, -8.0, 0.1, 1.2)
		_melt(s))


## A white splat stuck on the van where it hit; it melts away in a minute.
func _splat_on(van: Node3D, at: Vector3) -> void:
	var s := Build.sphere(0.14, ToonMat.make(Color(0.95, 0.97, 1.0), 0.01), Vector3.ZERO, Vector3(1.4, 1.0, 0.5), "SnowSplat")
	van.add_child(s)
	s.global_position = at
	var tw := s.create_tween()
	tw.tween_interval(30.0)
	tw.tween_property(s, "scale", Vector3(0.3, 0.2, 0.1), 30.0)
	tw.tween_callback(s.queue_free)
