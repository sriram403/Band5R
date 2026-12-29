class_name NailLoad
extends NailStop
## The truck in the accident (NailAccident.gd): its strap snaps, it weaves, swings off to its own verge and ploughs to a
## stand there, its load over the road. `pose` is the whole way as a function of time, so a save puts it there again.

const HOLDS := 0.8               ## s it goes on at its pace
const SLOWS := 5.5               ## m/s2 after that
const OUT := 7.7                 ## m from the road's middle it comes to rest
const WORDS := ["My nails! Oh no. I'm so sorry!", "The strap just snapped. Is everybody all right?", "Sorry about your tyre. That was my load."]

var v0 := 11.0
var from := 0.0                  ## Roadworks s where it began
var t := 0.0
var _said := 0
var _quiet := 0.0
var _rutted := 0.0


static func begin(truck: TrafficCar, s: float) -> NailLoad:
	var n := NailLoad.new()
	n.car = truck
	n.plan = Plan.LOAD
	n.way = -1
	n.v0 = clampf(truck.speed, 6.0, 14.0)
	n.from = s
	n._yaw = 0.0
	n._side = OUT
	n.wheel = true
	n.flat = true                # `lean` counts
	n.doing = Doing.PULL
	truck.nails = n
	all.append(n)
	truck._drop_mood()
	truck._pass = {}
	truck._over = 0
	truck._wp = truck._pos
	truck._wh = truck._heading
	return n


static func way_on(v: float) -> float:
	return v * HOLDS + v * v / (2.0 * SLOWS)


func lasts() -> float:
	return HOLDS + v0 / SLOWS


## [m driven, m left of the road's middle] after `at` s.
func pose(at: float) -> Vector2:
	var b := clampf(at - HOLDS, 0.0, v0 / SLOWS)
	var m := v0 * minf(at, HOLDS) + v0 * b - 0.5 * SLOWS * b * b
	var on := m / way_on(v0)
	var lat := lerpf(TrafficCar.LANE_OFFSET, OUT, smoothstep(0.30, 0.92, on))
	return Vector2(m, lat + 0.32 * sin(at * 8.0) * smoothstep(0.0, 0.3, at) * (1.0 - smoothstep(0.25, 0.5, on)))


func aside() -> bool:
	return wheel and doing == Doing.BROKEN


func drive(delta: float) -> void:
	_t += delta
	car.slowing = false
	car._blink = 3
	if doing == Doing.PULL:
		t = minf(t + delta, lasts())
		_put(delta)
		if t >= lasts():
			car.speed = 0.0
			_go(Doing.BROKEN)
		return
	car.speed = 0.0
	car.waiting = false
	stood = 1.0                  # nobody tows it away: it stays as a wreck
	_stand(delta)
	_swing_door(delta)
	_talk(delta)


func _put(delta: float) -> void:
	var a := pose(t)
	var b := pose(maxf(t - 0.05, 0.0)) if t > 0.0 else a
	var c := pose(t + 0.05)
	car.progress = Roadworks.AT + (from - a.x) / Route.SAMPLE_SPACING
	car.speed = (a.x - b.x) / 0.05
	car._load_frame(car.progress)
	car._wp = car._fp + car._fl * a.y
	var slope := (c.y - b.y) / maxf(c.x - b.x, 0.05) if t < lasts() - 0.1 else 0.0
	var on := a.x / way_on(v0)
	car._wh = (car._ff + car._fl * clampf(slope, -0.8, 0.8)).normalized().rotated(Vector3.UP, 0.22 * smoothstep(0.7, 1.0, on))
	if a.y > 4.2 and a.x - _rutted > 0.55:
		_rutted = a.x
		_rut()
	if delta > 0.0 and a.y > 4.6 and car.speed > 2.0 and Engine.get_physics_frames() % 9 == 0:
		PlayerRig._dust_puff(car._wp + car._wh * 2.6, 3.0)


## The marks of its wheels in the verge.
func _rut() -> void:
	var to := car.get_parent().get_node_or_null("RoadworksNails") as Node3D
	if to == null:
		return
	for x in [-0.9, 0.9]:
		var w := _spot(x, 1.9)
		w = car._wp + (w - car._pos)
		w.y = car._surface(w) + 0.02
		var m := Build.box(Vector3(0.26, 0.03, 0.9), ToonMat.make(Color(0.20, 0.19, 0.18), 0.0), Vector3.ZERO, Vector3.ZERO, "Rut")
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		to.add_child(m)
		m.global_transform = Transform3D(Basis.looking_at(car._wh, Vector3.UP), w)


## At once at the end of the way: a save.
func rest_now() -> void:
	while t < lasts():
		t = minf(t + 0.05, lasts())
		_put(0.0)
	car.speed = 0.0
	_go(Doing.BROKEN)


## Its nose in the bank it pushed up, one side lower on the verge.
func lean(b: Basis) -> Basis:
	var on := smoothstep(0.55, 1.0, pose(t).x / way_on(v0))
	var roll := 2.2 * sin(t * 8.0 + 0.6) * (1.0 - on) + 5.0 * on
	return b * Basis(Vector3.BACK, deg_to_rad(roll)) * Basis(Vector3.RIGHT, deg_to_rad(-3.0 * on))


## Says he is sorry when he is out, and again to whoever comes to him.
func _talk(delta: float) -> void:
	_quiet -= delta
	if person == null or _quiet > 0.0 or _said >= WORDS.size() or _act < 1:
		return
	var near := INF
	for n in car.get_tree().get_nodes_in_group("player"):
		near = minf(near, (n as Node3D).global_position.distance_to(car._pos))
	if near < [60.0, 40.0, 14.0][_said]:
		CarBubble.say(car, WORDS[_said], 4.5)
		_said += 1
		_quiet = 6.0
