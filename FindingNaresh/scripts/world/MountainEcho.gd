class_name MountainEcho
extends Node3D

## The mountain answers (design/FUN.md no. 5): whoever honks or whistles up there hears it come back from across the valley,
## twice, later and softer. And the van hears itself: its own engine, LATE seconds old, labouring up the road behind it.
## Only sound: nothing to see, nothing on the screen.

const LATE := 1.6                 ## s: the far side of the valley and back
const AGAIN := 1.3                ## s: the second echo, after the first
const STEP := 0.05

var _honks: Array[bool] = []
var _revs: Array[float] = []
var _t := 0.0
var _far: Array[NoiseLoop] = []
var _engine: NoiseLoop
var _cd := [0.0, 0.0]
var answered := 0                 ## for the tests: echoes given


static func build(b) -> MountainEcho:
	var e := MountainEcho.new()
	e.name = "MountainEcho"
	b.world.add_child(e)
	return e


func _ready() -> void:
	for k in 2:
		var h := NoiseLoop.new()
		h.kind = NoiseLoop.Kind.HORN
		h.volume_db = -11.0 - 7.0 * k
		h.pitch = 0.96 - 0.03 * k
		h.max_distance = 260.0
		add_child(h)
		_far.append(h)
	_engine = NoiseLoop.new()
	_engine.kind = NoiseLoop.Kind.ENGINE
	_engine.volume_db = -15.0
	_engine.max_distance = 160.0
	add_child(_engine)


func _physics_process(delta: float) -> void:
	for k in 2:
		_cd[k] = maxf(0.0, _cd[k] - delta)
	_t += delta
	if _t < STEP:
		return
	_t = 0.0
	var van := get_tree().get_first_node_in_group("camper") as Camper
	var up := van != null and Mountain.on_it(van.global_position.x, van.global_position.z) > 0.6
	_honks.push_front(up and van.attack.is_honking())
	_revs.push_front(van.linear_velocity.length() if up and van.driver != null else 0.0)
	var keep := int((LATE + AGAIN) / STEP) + 2
	if _honks.size() > keep:
		_honks.resize(keep)
		_revs.resize(keep)
	for k in 2:
		var i := int((LATE + AGAIN * k) / STEP)
		var on := _honks.size() > i and _honks[i]
		if on and _far[k].target == 0.0:
			answered += 1
			if van != null:
				_far[k].global_position = _across(van.global_position, 55.0 + 30.0 * k)
		_far[k].target = 1.0 if on else 0.0
	var j := int(LATE / STEP)
	var v := _revs[j] if _revs.size() > j else 0.0
	_engine.target = clampf(v / 9.0, 0.0, 1.0) * (0.0 if van != null and v < 1.5 else 0.8)
	_engine.pitch = clampf(0.75 + v * 0.045, 0.75, 1.7)
	if van != null and v > 1.5:
		_engine.global_position = _across(van.global_position, 45.0)
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		if p.seat == null and p.whistle_cd > 0.0 and _cd[p.index] <= 0.0 and Mountain.on_it(p.global_position.x, p.global_position.z) > 0.6:
			_cd[p.index] = 2.5
			for k in 2:
				var at := _across(p.global_position, 40.0 + 25.0 * k)
				get_tree().create_timer(LATE * 0.6 + AGAIN * 0.7 * k, false).timeout.connect(func() -> void:
					answered += 1
					Sfx.play3d("whistle", at, -4.0 - 6.0 * k, 0.0, 0.95 - 0.03 * k))


## Out from the mountain's middle: where the sound comes back from.
static func _across(from: Vector3, off: float) -> Vector3:
	var out := Vector2(from.x - Mountain.MIDDLE.x, from.z - (Mountain.MIDDLE.y - 60.0)).normalized()
	return from + Vector3(out.x, 0.05, out.y) * off
