class_name SnowShovel
extends Carryable

## The shed's snow shovel. In hand, look at the snow and hold E: it heaps up there (items/SnowBank.gd).

const A_SECOND := 0.55               ## m a second it grows


var _stood_at := Vector3.ZERO


func _init() -> void:
	item_name = "snow shovel"
	kind = "shovel"
	mass = 3.0


func _ready() -> void:
	super._ready()
	_stood_at = position
	var wood := ToonMat.make(Color(0.30, 0.30, 0.32), 0.006)
	var tin := ToonMat.make(Color(0.62, 0.63, 0.66), 0.008, 0.5)
	add_child(Build.cyl(0.02, 1.0, wood, Vector3(0, 0.02, 0.32), Vector3(90, 0, 0), 8, "Shaft"))
	add_child(Build.box(Vector3(0.18, 0.03, 0.03), wood, Vector3(0, 0.02, 0.83), Vector3.ZERO, "Grip"))
	add_child(Build.box(Vector3(0.40, 0.02, 0.42), tin, Vector3(0, 0, -0.36), Vector3(5, 0, 0), "Blade"))
	add_child(Build.box(Vector3(0.40, 0.09, 0.02), tin, Vector3(0, 0.05, -0.15), Vector3.ZERO, "Lip"))
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.40, 0.08, 1.4)
	cs.shape = b
	cs.position = Vector3(0, 0.02, 0.13)
	add_child(cs)


## Loaded where it was left lying: in P2's shed it stands frozen, anywhere else it lies on the ground.
func load_safe(saved: Transform3D) -> void:
	super(saved)
	if stowed_in == null and get_parent().name == "Garage" and position.distance_to(_stood_at) > 0.3:
		freeze = false


## Snow that can be heaped up: its ground offers the shovel its work. `into` lies under `ground`, so what is heaped
## already counts as the same ground and E held goes on when the aim is on the heap.
static func works_on(ground: Node, into: Node) -> void:
	ground.set_meta("held_prompt_fn", func(p, it) -> String:
		return "Heap snow up  (hold)" if it is SnowShovel and _spot(p) != Vector3.INF else "")
	ground.set_meta("progress_fn", func(p) -> float:
		var b: Object = p.ray.get_collider() if p.ray.is_colliding() else null
		return b.tall / SnowBank.TOP if b is SnowBank else (0.0 if p.held is SnowShovel and _spot(p) != Vector3.INF else -1.0))
	ground.set_meta("held_action", func(p, it, dt: float, _first) -> void:
		var at := _spot(p)
		if not it is SnowShovel or at == Vector3.INF:
			return
		var b := SnowBank.heap(into, at, p.yaw, A_SECOND * dt)
		if int(GameClock.ms() / 260.0) != int((GameClock.ms() - dt * 1000.0) / 260.0) and b.tall < SnowBank.TOP:
			Sfx.play3d("step_gravel", at, -8.0, 0.2, 0.8))


static func _spot(p: PlayerRig) -> Vector3:
	if not p.ray.is_colliding():
		return Vector3.INF
	var at := p.ray.get_collision_point()
	if p.ray.get_collider() is SnowBank:
		return (p.ray.get_collider() as Node3D).global_position
	return at if Vector2(at.x - p.global_position.x, at.z - p.global_position.z).length() > 1.2 else Vector3.INF
