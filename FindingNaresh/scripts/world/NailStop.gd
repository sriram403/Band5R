class_name NailStop
extends RefCounted

## What the ordinary cars do at the spilled nails (the user, 2026-12-24, List 6 point 15): they see them.
## Most turn off or turn round well before. A few quiet drivers pull onto the green verge, get out, scratch
## their heads and after a while turn round and go home. Now and then a reckless one drives through, gets a
## flat, has no spare and stands broken down on the verge beyond, until it is towed away out of sight.
## The asphalt stays free: everyone who stands here stands beside it. One NailStop per car that parks or
## goes through; `TrafficCar.nails` holds it and hands it the wheel (`drive`) once `wheel` is true.
## Places: metres along the car's own way, 0 at the nails, before them is minus; m left of the road's middle.

enum Plan { PARK, THROUGH }
enum Doing { COMING, PULL, STAND, OUT, WAIT, BACK, ROUND, BROKEN }

const SEES := 170.0               ## m before the nails: a driver makes up their mind
const LAST_CHANCE := 42.0         ## m before them: too late to turn round
const PARKS := [-38.0, -50.0, -82.0]     ## the gaps between are the works' own signs and the side road's mouth
const WRECKS := [48.0, 63.0]      ## well past the nails and past where the van changes its tyre
const MOST_PARKED := 3
const MOST_A_SIDE := 2
const MOST_WRECKS := 2
const VERGE := 6.7                ## m from the road's middle to the car's: 1.8 m of grass beside the asphalt
const LIMP := 2.8                 ## m/s on a flat tyre
const TOW_AFTER := 200.0          ## s a wreck stands before it is towed

static var patience := Vector2(70.0, 130.0)   ## s a driver stands looking
static var all: Array[NailStop] = []

var car: TrafficCar
var plan := Plan.PARK
var doing := Doing.COMING
var way := 1                      ## along the lane it came
var slot := 0.0
var wheel := false                ## it drives the car now, not the lane's own rules
var flat := false
var person: RoadPerson
var stood := 0.0                  ## s it has stood
var _t := 0.0
var _stay := 90.0
var _act := 0
var _pts: Array[Vector2] = []     ## (m, m left): the line it drives
var _yaw := 0.0                   ## parked a little askew
var _side := VERGE
var _door: MeshInstance3D
var _door_t := 0.0
var _stop := false
var _tyre: Array[int] = []
var _tyre_was: Array[Basis] = []
var _o := Vector3.ZERO            ## the turn: where it began
var _of := Vector3.FORWARD
var _ol := Vector3.LEFT
var _ang := 0.0
var _r := 4.5


# --- who does what -----------------------------------------------------------------

## Metres along the car's way, 0 at the nails.
static func along(c: TrafficCar) -> float:
	return (c.progress - float(Roadworks.AT)) * float(c.direction) * Route.SAMPLE_SPACING


## Do the nails lie between two samples of the lane (with the works round them)?
static func between(a: int, b: int) -> bool:
	return mini(a, b) < Roadworks.AT + 45 and maxi(a, b) > Roadworks.AT - 45


## No place to put a car: too near the works to decide anything.
static func in_works(i: int) -> bool:
	return absi(i - Roadworks.AT) < 75


## Each look of a car that drives along the lane.
static func meet(c: TrafficCar) -> void:
	var s := along(c)
	if Plant.on("nails_unseen"):
		return
	if s < -SEES - 20.0 or s > 6.0 or c.traffic == null or not c.traffic.turnings.has("home") or c.route != (c.traffic.turnings["home"] as Turning).road:
		return
	if c.nails != null:
		c._over_rest = maxf(c._over_rest, 2.0)       # nobody overtakes on the way into the works
		c.nails._coming(s)
		return
	if s < -SEES or _ends_before(c):
		return
	if s > -LAST_CHANCE:
		# put there as the world was made: nothing to see yet, so it is somewhere else
		if s > -2.0:
			return
		if not c._anyone_within(150.0) and not c._seen(c._pos):
			_away(c)
		else:
			_take(c, Plan.THROUGH, WRECKS[_free_wreck(c.direction, true)])
		return
	var reckless := c.mind in [TrafficCar.Mind.CARELESS, TrafficCar.Mind.ARROGANT, TrafficCar.Mind.AGGRESSIVE]
	if reckless and may_go_through(c):
		_take(c, Plan.THROUGH, WRECKS[_free_wreck(c.direction)])
		return
	if not reckless and not calm(c) and c.body_half < 2.6 and s < -100.0:
		var free := _free_park(c)
		if not is_nan(free):
			_take(c, Plan.PARK, free)
			return
	_turn_before(c, s)


## On the way into the works: from `m` before the nails until they are behind it.
static func on_way_in(c: TrafficCar, m: float) -> bool:
	if c.traffic == null or not c.traffic.turnings.has("home") or c.route != (c.traffic.turnings["home"] as Turning).road:
		return false
	var s := along(c)
	return s > -m and s < 6.0


## m/s it may do here: everybody has slowed to 40 km/h where the drivers make up their minds (a fast one that
## gave up could only turn round beyond the nails).
static func top(c: TrafficCar) -> float:
	if not on_way_in(c, 260.0) or (c.nails != null and c.nails.plan == Plan.THROUGH):      # that one doesn't care
		return INF
	return sqrt(121.0 + 2.0 * 2.2 * maxf(0.0, -80.0 - along(c)))


## It turns off, or round, before it gets here anyway. (Was 30 samples, 60 m: one that turned round nearer than that
## was sent through the nails too, but its body can't leave its stretch: it stood at the end of it, at the height
## of where it counted itself, up to 3 m in the air, all of them in one place: the user, 2026-12-24.)
static func _ends_before(c: TrafficCar) -> bool:
	return (float(c.last if c.direction > 0 else c.first) - float(Roadworks.AT)) * float(c.direction) < (-30.0 if Plant.on("nails_float") else 0.0)


## The van has its puncture behind it and is gone: no more head-scratching for nobody.
static func calm(c: TrafficCar) -> bool:
	var story := c.get_tree().get_first_node_in_group("story") as Story
	var van := c.get_tree().get_first_node_in_group("camper") as Camper
	if story == null or van == null or not story.flags.has("opening_puncture_done"):
		return false
	return van.global_position.distance_to(c.route.point(Roadworks.AT)) > 80.0


static func _mine() -> Array[NailStop]:
	all = all.filter(func(n: NailStop) -> bool: return is_instance_valid(n.car) and n.car.active and n.car.nails == n)
	return all


static func count(what: Plan) -> int:
	var k := 0
	for n in _mine():
		k += 1 if n.plan == what else 0
	return k


## One reckless driver at a time, two wrecks at the most, and never one that would meet the van in there.
static func may_go_through(c: TrafficCar) -> bool:
	if calm(c) or count(Plan.THROUGH) >= MOST_WRECKS or _free_wreck(c.direction) < 0:
		return false
	for n in _mine():
		if n.plan == Plan.THROUGH and n.doing != Doing.BROKEN:
			return false
	return _van_clear(c)


## The van is behind it, or far from here.
static func _van_clear(c: TrafficCar) -> bool:
	var van := c.get_tree().get_first_node_in_group("camper") as Camper
	if van == null:
		return true
	var d := van.global_position - c.route.point(Roadworks.AT)
	if d.length() > 260.0:
		return true
	var f := c.route.forward(Roadworks.AT) * float(c.direction)
	return (van.global_position - c._pos).dot(f) < -8.0


static func _free_wreck(d: int, any := false) -> int:
	for k in WRECKS.size():
		var free := true
		for n in _mine():
			free = free and not (n.plan == Plan.THROUGH and n.way == d and is_equal_approx(n.slot, WRECKS[k]))
		if free:
			return k
	return WRECKS.size() - 1 if any else -1


static func _free_park(c: TrafficCar) -> float:
	var side := 0
	var open: Array = PARKS.duplicate()
	for n in _mine():
		if n.plan != Plan.PARK:
			continue
		if n.way == c.direction:
			side += 1
			open = open.filter(func(x: float) -> bool: return absf(x - n.slot) > 6.0)
	if side >= MOST_A_SIDE or count(Plan.PARK) >= MOST_PARKED:
		return NAN
	open = open.filter(func(x: float) -> bool: return _verge_free(c, x))
	return NAN if open.is_empty() else float(open[randi() % open.size()])


## Room on the grass there: nothing solid, not a ditch or a bank.
static func _verge_free(c: TrafficCar, s: float) -> bool:
	var i := Roadworks.AT + int(s * float(c.direction) / Route.SAMPLE_SPACING)
	var f := c.route.forward(i) * float(c.direction)
	f.y = 0.0
	f = f.normalized()
	var p := c.route.point(i) + Vector3(f.z, 0.0, -f.x) * VERGE
	var g := Landscape.ground(p.x, p.z)
	if absf(g - c.route.point(i).y) > 1.2:
		return false
	p.y = g + 1.3
	return c._hits(Transform3D(Basis.looking_at(f, Vector3.UP), p), Vector3(2.2, 1.2, 6.0), true).is_empty()


static func _take(c: TrafficCar, what: Plan, at: float) -> void:
	var n := NailStop.new()
	n.car = c
	n.plan = what
	n.way = c.direction
	n.slot = at + (randf_range(-1.5, 1.5) if what == Plan.PARK else 0.0)
	n._side = VERGE + randf_range(-0.15, 0.35)
	n._yaw = deg_to_rad(randf_range(3.0, 9.0) * (1.0 if randf() < 0.65 else -0.6))
	n._stay = randf_range(patience.x, patience.y)
	c.nails = n
	all.append(n)


## Into the side road before the works if that is free, else round in the road, each at its own spot.
static func _turn_before(c: TrafficCar, s: float) -> void:
	var tr := c.traffic
	var t: Turning = tr.turnings["town_end" if c.direction > 0 else "works"]
	var to := (float(t.i) - c.progress) * float(c.direction) * Route.SAMPLE_SPACING
	if to > 45.0 and tr._bound(t) < 2:
		if c.direction > 0:
			c.set_stretch(tr.turnings["home"], t)
		else:
			c.set_stretch(t, tr.turnings["mill"])
		return
	var at := maxf(-66.0 - float(c.look % 4) * 4.0, s + 6.0 + c.speed * c.speed / 5.0)
	_round_at(c, minf(at, -40.0))


static func _round_at(c: TrafficCar, s: float) -> void:
	var i := Roadworks.AT + int(s * float(c.direction) / Route.SAMPLE_SPACING)
	c._turn_at = -1.0
	if c.direction > 0:
		c.ends = [c.ends[0], null]
		c.last = i
	else:
		c.ends = [null, c.ends[1]]
		c.first = i


## Out of sight, into the side road on its own side.
static func _away(c: TrafficCar) -> void:
	var tr := c.traffic
	var t: Turning = tr.turnings["town_end" if c.progress < float(Roadworks.AT) else "works"]
	if t.i < Roadworks.AT:
		c.set_stretch(tr.turnings["home"], t)
	else:
		c.set_stretch(t, tr.turnings["mill"])
	c.put_away(t, randf_range(4.0, 20.0))


# --- the drive ---------------------------------------------------------------------

func _coming(s: float) -> void:
	if wheel:
		return
	var from := (slot - 45.0) if plan == Plan.PARK else -75.0
	if s < from:
		return
	if car._over == 1:                   # only thinking of overtaking: not here
		car._over = 0
	if plan == Plan.PARK and s > slot - 15.0 or car._over != 0 or not car._pass.is_empty() or car._turn >= 0.0:
		if s > from + (12.0 if plan == Plan.PARK else 27.0):      # at 40 km/h it can still turn round before the nails
			_give_up(s)
		return
	if plan == Plan.THROUGH and s < -LAST_CHANCE and not _van_clear(car):
		_give_up(s)
		return
	wheel = true
	doing = Doing.PULL
	car._wp = car._pos
	car._wh = car._heading
	car._fence_at = INF
	var lat := car.lane_offset + car._dodge
	if plan == Plan.PARK:
		_pts = [Vector2(s, lat), Vector2(slot - 14.0, car.lane_offset), Vector2(slot, _side)]
	else:
		var gap := 1.6 if way > 0 else -1.0          # the one open lane lies left of the dig
		var a := maxf(s + 1.0, -36.0)
		_pts = [Vector2(s, lat), Vector2(a, car.lane_offset), Vector2(minf(maxf(a + 10.0, -17.0), 12.0), gap), Vector2(14.0, gap),
			Vector2(33.0, car.lane_offset), Vector2(slot - 14.0, car.lane_offset), Vector2(slot, _side)]


func _give_up(s: float) -> void:
	var c := car
	print("[nails] %s gives up at %.0f m: over %d, passing %s, turn %.1f, van clear %s" % [c.name, s, c._over, not c._pass.is_empty(), c._turn, _van_clear(c)])
	end()
	_round_at(c, s + 6.0 + c.speed * c.speed / 4.0)


func _lat(s: float) -> float:
	for k in range(1, _pts.size()):
		if s < _pts[k].x:
			return lerpf(_pts[k - 1].y, _pts[k].y, smoothstep(_pts[k - 1].x, _pts[k].x, s))
	return _pts[_pts.size() - 1].y


## On the grass beside the road: the others drive past without minding it.
func aside() -> bool:
	return wheel and doing in [Doing.STAND, Doing.OUT, Doing.WAIT, Doing.BACK, Doing.BROKEN]


func drive(delta: float) -> void:
	_t += delta
	car.slowing = false
	match doing:
		Doing.PULL:
			_pull(delta)
		Doing.ROUND:
			_round(delta)
		_:
			car.speed = 0.0
			car.waiting = false
			stood += delta
			_stand(delta)
	_swing_door(delta)


var _stood_t := 0.0              ## s blocked on its way in, for the log


func _pull(delta: float) -> void:
	var s := along(car)
	var left := slot - s
	if car._looked:
		_stop = car._blocked(5.0) or (car.speed > 6.0 and car._blocked(12.0))
		if _stop and car.speed < 0.1:
			car.honk()
			_stood_t += TrafficCar.LOOK_EVERY
			if _stood_t > 5.0:
				_stood_t = -20.0
				print("[nails] %s waits at %.0f m for %s" % [car.name, s, car._hits(car._probe_pose(5.0), Vector3(car._probe_width(), 1.1, 5.0), false)])
	var top := minf(car.cruise, 11.0)
	if plan == Plan.THROUGH and s > -40.0:
		top = minf(top, 9.0)
	if flat:
		top = LIMP + 0.5 * sin(_t * 5.0)
	top = minf(top, sqrt(maxf(0.0, 2.0 * 1.7 * left)) + 0.1)
	car.waiting = _stop
	car.speed = move_toward(car.speed, 0.0 if _stop else top, (car.HARD_BRAKE if _stop else 3.5) * delta)
	car.progress += float(way) * minf(car.speed * delta, maxf(left, 0.0)) / Route.SAMPLE_SPACING
	s = along(car)
	if plan == Plan.THROUGH and not flat and s > -car.body_half * 0.6 - 0.6:
		_bang()
	car._blink = 3 if flat else 2 if left < 32.0 else 0
	var lat := _lat(s)
	var slope := (_lat(s + 0.25) - _lat(s - 0.25)) / 0.5
	car._slope = slope
	car._dodge = lat - car.lane_offset
	car._load_frame(car.progress)
	car._wp = car._fp + car._fl * lat
	car._wh = (car._ff + car._fl * slope).normalized().rotated(Vector3.UP, _yaw * smoothstep(7.0, 0.0, left))
	if left < 0.12:
		car.speed = 0.0
		_go(Doing.BROKEN if flat else Doing.STAND)


func _go(what: Doing) -> void:
	doing = what
	_t = 0.0
	_act = 0


## The front wheel on the road's side, where everybody can see it.
func _bang() -> void:
	flat = true
	var at := car._wp + car._wh * car.body_half * 0.6
	Sfx.play3d("bang", at, 6.0)
	Sfx.play3d("hit_metal_heavy", at, 0.0)
	for k in car._wheels.size():
		var m := car._wheels[k].mesh as CylinderMesh
		if car._wheels[k].position.x > 0.0 and m != null:
			_tyre.append(k)
			_tyre_was.append(car._wheel_basis[k])
			if m.top_radius > 0.28:       # the tyre goes flat, its hub stays round
				car._wheel_basis[k] = Basis.from_scale(Vector3(1.25, 0.74, 1.12)) * car._wheel_basis[k]
				car._wheels[k].basis = car._wheel_basis[k]


## The last thing before the car is put in its place: down on the flat corner.
func lean(b: Basis) -> Basis:
	if not flat:
		return b
	var wob := 0.5 * sin(_t * 8.0) if car.speed > 0.5 else 0.0
	return b * Basis(Vector3.BACK, deg_to_rad(-2.6 + wob)) * Basis(Vector3.RIGHT, deg_to_rad(-1.2))


# --- standing there ------------------------------------------------------------------

func _spot(x: float, z: float) -> Vector3:
	return car._pos + car._wh * -z + Vector3(-car._wh.z, 0.0, car._wh.x) * x


func _stand(delta: float) -> void:
	var nails := car.route.point(Roadworks.AT) + Vector3.UP * 0.2
	if person != null and is_instance_valid(person):
		if not car._far:
			person.tick(delta, _floor)
	match doing:
		Doing.STAND:
			car._blink = 3 if flat else 0
			if _t > 1.6:
				_get_out()
				_go(Doing.OUT)
		Doing.OUT, Doing.BROKEN:
			if flat:
				car._blink = 3
			if person == null and _t > 1.6:
				_get_out()
			elif person != null and _act < 3 and person.there():
				# round the open door to the bonnet
				_act += 1
				match _act:
					1: person.goal = _spot(car.half_width + 0.62, -car.body_half * 0.55)
					2: person.goal = _spot(car.half_width + 0.75, -car.body_half - 0.3) if flat else _spot(car.half_width * 0.4, -car.body_half - 1.1)
					3:
						_t = 0.0
						if not flat:
							_go(Doing.WAIT)
							_act = -1
			elif flat and _act >= 3:
				_worry(nails)
				if stood > TOW_AFTER and car._looked and not car._anyone_within(150.0) and not car._seen(car._pos):
					_away(car)
		Doing.WAIT:
			_puzzle(nails)
			if stood > _stay and person.there():
				person.does = RoadPerson.Does.STAND
				person.goal = _spot(car.half_width + 0.62, -car.body_half * 0.55)
				_go(Doing.BACK)
		Doing.BACK:
			if person != null and person.there():
				_act += 1
				match _act:
					1:
						person.goal = _spot(car.half_width + 0.55, 0.1)
						_door_t = 1.8
						Sfx.play3d("door_open", person.global_position, -4.0)
					2: person.goal = _spot(car.half_width - 0.25, 0.1)
					3:
						person.queue_free()
						person = null
						Sfx.play3d("door_close", car._pos, -2.0)
						_t = 0.0
			elif person == null:
				car._blink = 1
				if _t > 2.0 and car._looked and _road_free():
					_start_round()


func _floor(p: Vector3) -> float:
	return car._surface(p)


func _get_out() -> void:
	person = RoadPerson.make(car.look)
	car.get_parent().add_child(person)
	person.global_position = _spot(car.half_width - 0.25, 0.1)
	person.global_position.y = _floor(person.global_position)
	person.rotation.y = atan2(-car._wh.z, car._wh.x)
	person.reset_physics_interpolation()
	person.goal = _spot(car.half_width + 0.62, 0.1)
	_door_t = 2.2
	Sfx.play3d("door_open", car._pos, -4.0)
	if _door == null:
		_door = Build.box(Vector3(0.05, 0.62, 0.95), ToonMat.make(car._paint), Vector3.ZERO, Vector3.ZERO, "OpenDoor")
		car.add_child(_door)


## The driver's door, on the road's side, swings out on its front edge and shut again.
func _swing_door(delta: float) -> void:
	if _door == null:
		return
	_door_t -= delta
	var open := smoothstep(0.0, 0.5, _door_t) * deg_to_rad(62.0)
	_door.visible = _door_t > 0.0
	var turn := Basis(Vector3.UP, open)
	_door.transform = Transform3D(turn, Vector3(car.half_width + 0.01, 0.70, -0.55) + turn * Vector3(0, 0, 0.475))


## Looks at the nails, scratches its head, looks back at the car, goes a step nearer, and so on.
func _puzzle(nails: Vector3) -> void:
	if not person.there():
		return
	var k := int(_t / 5.0)
	if k == _act:
		return
	_act = k
	person.does = RoadPerson.Does.STAND
	person.gaze = nails
	match k % 5:
		0, 2: person.does = RoadPerson.Does.SCRATCH
		1: person.gaze = car._pos + Vector3.UP * 0.8
		3: person.goal = _spot(car.half_width * 0.4 - 0.5, -car.body_half - (2.3 if k % 10 == 3 else 1.1))
		4: person.does = RoadPerson.Does.SHRUG


## Beside the flat wheel: at the wheel, down the road, at the wheel again.
func _worry(nails: Vector3) -> void:
	var k := int(_t / 5.0) % 4
	person.does = RoadPerson.Does.SCRATCH if k == 0 or k == 2 else RoadPerson.Does.SHRUG if k == 3 else RoadPerson.Does.STAND
	person.gaze = nails if k == 1 else _spot(car.half_width, -car.body_half * 0.6)


# --- round and home again --------------------------------------------------------------

func _road_free() -> bool:
	for c in TrafficCar._all:
		if c == car or c.route != car.route or not c.active or c.off_road():
			continue
		if not _lets((c.progress - car.progress) * Route.SAMPLE_SPACING, c.speed * float(c.direction)):
			return false
	var van := car.get_tree().get_first_node_in_group("camper") as Camper
	if van != null and van.global_position.distance_to(car._pos) < 160.0:
		var f := car.route.forward(int(car.progress))
		if not _lets((van.global_position - car._pos).dot(f), van.linear_velocity.dot(f)):
			return false
	_shape_round()
	for k in 7:
		if not _round_free(PI * float(k) / 6.0):
			return false
	return true


func _lets(m: float, v: float) -> bool:
	if absf(m) < 14.0:
		return false
	return absf(v) < 0.5 or m * v > 0.0 or absf(m / v) > 9.0


func _shape_round() -> void:
	car._load_frame(car.progress)
	_o = car._fp
	_of = car._ff
	_ol = car._fl
	_r = (_side + TrafficCar.LANE_OFFSET) * 0.5


func _round_pose(a: float) -> Array:
	var h := _of * cos(a) - _ol * sin(a)
	return [_o + _ol * (_side - _r + _r * cos(a)) + _of * _r * sin(a), h.rotated(Vector3.UP, _yaw * (1.0 - smoothstep(0.0, 0.9, a)))]


func _round_free(a: float) -> bool:
	var pose := _round_pose(a)
	for n in car._hits(Transform3D(Basis.looking_at(pose[1], Vector3.UP), (pose[0] as Vector3) + Vector3.UP * 1.1),
			Vector3(car.half_width * 2.0 + 0.2, 1.0, car.body_half * 2.0 + 0.2), true):
		return false
	return true


func _start_round() -> void:
	_ang = 0.0
	_go(Doing.ROUND)


func _round(delta: float) -> void:
	if car._looked:
		_stop = not _round_free(minf(_ang + 0.45, PI))
	car.waiting = _stop
	car._blink = 1
	car.speed = move_toward(car.speed, 0.0 if _stop else 3.0, (7.0 if _stop else 1.6) * delta)
	_ang = minf(_ang + car.speed * delta / _r, PI)
	var pose := _round_pose(_ang)
	car._wp = pose[0]
	car._wh = pose[1]
	car._slope = -0.7
	if _ang < PI:
		return
	# in the other lane, on from exactly where it is
	var c := car
	c.progress = clampf(c.progress + (c._wp - _o).dot(_of) * float(c.direction) / Route.SAMPLE_SPACING, float(c.first), float(c.last))
	c.direction = -c.direction
	c._load_frame(c.progress)
	c._dodge = (c._wp - c._fp).dot(c._fl) - c.lane_offset
	c._dodge_v = 0.0
	c._slope = 0.0
	c._goal = 0.0
	c._blink = 0
	c._turn_at = -1.0
	c._forget()
	end()


## The car is somebody else's business again: crashed into, moved on, towed.
func end() -> void:
	if person != null and is_instance_valid(person):
		person.leave()
	person = null
	if is_instance_valid(car):
		for k in _tyre.size():
			car._wheel_basis[_tyre[k]] = _tyre_was[k]
			car._wheels[_tyre[k]].basis = _tyre_was[k]
		if _door != null:
			_door.queue_free()
		if car.nails == self:
			car.nails = null
	_door = null
	_tyre.clear()
	_tyre_was.clear()
	flat = false
	all.erase(self)
