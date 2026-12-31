class_name NailStop
extends RefCounted

## What the ordinary cars do about the nails before P2's house. Before the accident (NailAccident.gd): nothing, they
## drive; only the bit of road where it will happen is kept free ahead of the van. After it: whoever comes drives round
## the wreck over the verge, one at a time, and says so ("I'm not doing this again, I'm going round": the user,
## 2026-12-28). Nobody parks, queues or turns back there unless the way round is shut.
## One NailStop per car that goes round; `TrafficCar.nails` holds it and hands it the wheel (`drive`) once `wheel` is
## true. NailLoad.gd, the truck of the accident, is one too.
## Places: metres along the car's own way, 0 at the nails, before them is minus; m left of the road's middle.

enum Plan { ROUND, LOAD }
enum Doing { COMING, PULL, BROKEN, WAIT }      # WAIT: see `patience`

const SEES := 170.0               ## m before the nails: a driver makes up their mind
const LEAVES := -52.0             ## m before them: from here it drives the way round (earlier if the van stands there)
const WAITS := -30.0              ## where it pulls out (earlier if the van stands there)
const BATCH := 5                  ## as many go one behind the other before the other side has its turn
const LONG := 18.0                ## s: whoever has waited so long gets it sooner (a thin stream took half a minute for its BATCH)
const VERGE := 7.5                ## m from the road's middle, past the last nails
const LINES := {
	TrafficCar.Mind.PASSIVE: "Not doing that again! I'll just go round.",
	TrafficCar.Mind.CAREFUL: "I'm not doing this again. I'm going round, nice and slow.",
	TrafficCar.Mind.CARELESS: "oh, that again? I'm just going round!",
	TrafficCar.Mind.ARROGANT: "Not again. There's room, I'm going round.",
	TrafficCar.Mind.AGGRESSIVE: "NOT THIS AGAIN! I'M GOING ROUND!",
}

## Not used any more: PlayTest's old l6_nails (cars that park at the nails) still names these three.
static var patience := Vector2.ZERO
static var pending := false       ## the accident is still to come: the road there stays free
static var all: Array[NailStop] = []
static var _spoke := -9999
static var _turn_way := 0         ## which way has the verge now
static var _gone := 0             ## how many of them went in a row

var car: TrafficCar
var plan := Plan.ROUND
var doing := Doing.COMING
var way := 1                      ## along the lane it came
var slot := 0.0                   ## where it is back in its lane
var wheel := false                ## it drives the car now, not the lane's own rules
var flat := false                 ## `lean` counts
var person: RoadPerson
var stood := 0.0                  ## s it has stood
var _t := 0.0
var _act := 0
var _pts: Array[Vector2] = []     ## (m, m left): the line it drives
var _yaw := 0.0
var _side := VERGE
var _door: MeshInstance3D
var _door_t := 0.0
var _stop := false
var _told := false
var _goes := false                ## it has the verge
var _asked := 0.0                 ## s it has waited for it
var _sign := 0                    ## a player waves it past (1) or holds it back (-1)
var _sign_t := 0.0
var _waits := WAITS


# --- who does what -----------------------------------------------------------------

## The lane sample the nails lie at.
static func at() -> float:
	return Roadworks.AT + ((Roadworks.centre + 4.0) / Route.SAMPLE_SPACING if Roadworks.spilled else 0.0)


## ms of the game itself: a quick test run is faster than the wall clock.
static func _gms() -> int:
	return int(Engine.get_physics_frames() * 1000 / Engine.physics_ticks_per_second)


## Metres along the car's way, 0 at the nails.
static func along(c: TrafficCar) -> float:
	return (c.progress - at()) * float(c.direction) * Route.SAMPLE_SPACING


## Would a car never get from one sample to the other? Cars pass the nails, so they are nothing to stop for.
static func between(_a: int, _b: int) -> bool:
	return false


## No place to put a car: too near the nails to decide anything, or where the accident is to be.
static func in_works(i: int) -> bool:
	return absf(i - at()) < 75.0 if Roadworks.spilled else pending and i > Roadworks.AT - 60 and i < Roadworks.AT + 230


static func _on_it(c: TrafficCar) -> bool:
	return c.traffic != null and c.traffic.turnings.has("home") and c.route == (c.traffic.turnings["home"] as Turning).road


## Each look of a car that drives along the lane.
static func meet(c: TrafficCar) -> void:
	if c is NailTruck or not _on_it(c):
		return
	var s := along(c)
	if not Roadworks.spilled:
		if pending:
			_make_room(c, s)
		return
	if s < -SEES - 20.0 or s > 6.0:
		return
	if c.nails != null:
		c._over_rest = maxf(c._over_rest, 2.0)       # nobody overtakes on the way in
		c.nails._coming(s)
		return
	if s < -SEES or _ends_before(c):
		return
	var n := NailStop.new()
	n.car = c
	n.way = c.direction
	n._side = VERGE * float(c.direction)       # the wreck stands on the other verge
	c.nails = n
	all.append(n)


## The van comes up behind: whoever drives ahead of it into the place turns off, as cars do, and drives on briskly.
static func _make_room(c: TrafficCar, s: float) -> void:
	if c.direction < 0 or s > 200.0 or c._turn >= 0.0:
		return
	var van := c.get_tree().get_first_node_in_group("camper") as Camper
	if van == null or van.global_position.distance_to(c._pos) > 300.0:
		return
	for k: String in ["town_end", "works", "p2"]:
		var t: Turning = c.traffic.turnings.get(k)
		if t == null or t == c.ends[1] or t.i > c.last:
			continue
		if (van.global_position.distance_to(c._pos) > 130.0 or Plant.on("nails_file")) and (float(t.i) - c.progress) * Route.SAMPLE_SPACING > 45.0 and c.traffic._bound(t) < 2:
			c.set_stretch(c.traffic.turnings["home"], t)
			break
	if s > -200.0 and Roadworks.where(c.route, van.global_position).x < s:
		c.cruise = maxf(c.cruise, 14.0 if c.temper == TrafficCar.Temper.SLOW else 21.0)      # and doesn't dawdle there


## On the way in: from `m` before the nails until they are behind it.
static func on_way_in(c: TrafficCar, m: float) -> bool:
	if not Roadworks.spilled or c is NailTruck or not _on_it(c):
		return false
	var s := along(c)
	return s > -m and s < 6.0


## m/s it may do here: everybody has slowed to 40 km/h where they begin to see it.
static func top(c: TrafficCar) -> float:
	if not on_way_in(c, 260.0):
		return INF
	return sqrt(121.0 + 2.0 * 2.2 * maxf(0.0, -80.0 - along(c)))


## It turns off, or round, before it gets here anyway. (Was 30 samples, 60 m: one that turned round nearer than that
## was sent through the nails too, but its body can't leave its stretch: it stood at the end of it, at the height
## of where it counted itself, up to 3 m in the air, all of them in one place: the user, 2026-12-24.)
static func _ends_before(c: TrafficCar) -> bool:
	return (float(c.last if c.direction > 0 else c.first) - at()) * float(c.direction) < (-30.0 if Plant.on("nails_float") else 24.0)


static func _mine() -> Array[NailStop]:
	all = all.filter(func(n: NailStop) -> bool: return is_instance_valid(n.car) and n.car.active and n.car.nails == n)
	return all


static func _round_at(c: TrafficCar, s: float) -> void:
	var i := int(at() + s * float(c.direction) / Route.SAMPLE_SPACING)
	c._turn_at = -1.0
	if c.direction > 0:
		c.ends = [c.ends[0], null]
		c.last = i
	else:
		c.ends = [null, c.ends[1]]
		c.first = i


# --- the drive ---------------------------------------------------------------------

func _coming(s: float) -> void:
	if wheel or s < LEAVES + _bounds().x + 9.0:
		return
	if car._over == 1:                   # only thinking of overtaking: not here
		car._over = 0
	if car._over != 0 or not car._pass.is_empty() or car._turn >= 0.0:
		if s > WAITS:
			_round_at(car, s + 6.0 + car.speed * car.speed / 4.0)
			end()
		return
	wheel = true
	doing = Doing.PULL
	car._wp = car._pos
	car._wh = car._heading
	car._fence_at = INF
	var lat := car.lane_offset + car._dodge
	_line(s, lat)


func _line(s: float, lat: float) -> void:
	var b := _bounds()
	_waits = b.x - 21.0
	slot = b.y + 18.0
	_pts = [Vector2(s, lat), Vector2(maxf(s + 2.0, _waits), car.lane_offset), Vector2(maxf(s + 8.0, b.x), _side), Vector2(b.y, _side), Vector2(slot, car.lane_offset)]


## From where to where the road is shut, along its way: the wreck, and the van if it stands near it. Both sides count
## with the same stretch: who waits, waits clear of where the others come back into their lane.
func _bounds() -> Vector2:
	var b := Vector2(-9.0, 9.0)
	var van := car.get_tree().get_first_node_in_group("camper") as Camper
	if van == null or van.linear_velocity.length() > 1.0:
		return b
	var w := Roadworks.where(car.route, van.global_position)
	var m := (w.x / Route.SAMPLE_SPACING + Roadworks.AT - at()) * float(way) * Route.SAMPLE_SPACING
	if absf(w.y) > 6.0 or absf(m) > 45.0:
		return b
	return Vector2(minf(b.x, m - 7.0 - car.body_half), maxf(b.y, m + 7.0 + car.body_half))


## The van has come to stand there, or has left: the way round is another one.
func _round_van(s: float) -> void:
	if not _goes:
		_line(s, car.lane_offset + car._dodge)
		return
	var out := _bounds().y
	if out > _pts[3].x and s < _pts[3].x:
		_pts[3].x = out
		slot = out + 18.0
		_pts[4].x = slot


## Its turn on the verge? One way at a time: up to BATCH of them, one behind the other, then the other side. (It was one
## and one, each waiting until the one before was right through: the line only grew. The user, 2026-12-30.)
func _may_go(delta: float) -> bool:
	if _van_leaves() and absf(car._dodge) < 0.6:      # still in its own lane: the van goes first
		_goes = false
		return false
	if _goes:
		return true
	if _van_on_line():
		return false
	if not _room_beyond():
		_asked = 0.0                 # the other side may go meanwhile
		return false
	_asked += delta
	var theirs := false              # somebody opposite could go now
	var called := false              # and a player waves them on
	var longest := 0.0               # s the first of them has waited
	for n in _mine():
		if n == self or not n.wheel or n.plan != Plan.ROUND or n.way == way:
			continue
		if n._goes:
			return false
		if n._sign >= 0 and n._asked > 0.0 and n._stood_t < 4.0:
			theirs = true
			longest = maxf(longest, n._asked)
			called = called or n._sign > 0
	if _sign < 0 or (called and _sign <= 0):
		return false
	if theirs and _sign <= 0 and _turn_way == way and (_gone >= BATCH or (longest > LONG and longest > _asked)):
		return false
	if theirs and _sign <= 0 and _turn_way == -way and _gone < BATCH and _asked < 6.0:
		return false
	_gone = _gone + 1 if _turn_way == way else 1
	_turn_way = way
	_goes = true
	return true


## Off the verge again there must be room for it and for those already on their way: else it stands on the verge, and nobody
## opposite can go (2026-12-31, the circle round P2's drive, `LetTurn.keep_clear`).
func _room_beyond() -> bool:
	if Plant.on("nails_box"):
		return true
	var s := along(car)
	var free := INF
	var need := car.body_half * 2.0 + 4.0
	for c in TrafficCar._all:
		if c == car or not c.active or c.route != car.route or c.direction != way or c.off_road():
			continue
		var m := along(c)
		if c.nails != null and c.nails._goes:
			need += c.body_half * 2.0 + 4.0
		elif m > 0.0 and m > s and c.speed < 1.5 and (c.nails == null or c.nails.wheel == false):
			free = minf(free, m - c.body_half - slot + car.body_half)      # back in its lane at `slot`, clear of the verge
	return free > need


## Somebody has just sat down at the van's wheel, or it rolls: who still has the way round before him lets it get away
## first. They pulled out across its lane as it set off after the wheel change, and hit it (2 of 3 whole runs, 2026-12-30).
static var _no_driver_ms := -99999
const SITS_MS := 15000

func _van_leaves() -> bool:
	var van := car.get_tree().get_first_node_in_group("camper") as Camper
	if van == null or Plant.on("nails_leaves"):
		return false
	if not is_instance_valid(van.driver):
		_no_driver_ms = _gms()
		return false
	if van.linear_velocity.length() < 0.3 and _gms() - _no_driver_ms > SITS_MS:
		return false
	var w := Roadworks.where(car.route, van.global_position)
	var m := (w.x / Route.SAMPLE_SPACING + Roadworks.AT - at()) * float(way) * Route.SAMPLE_SPACING - along(car)
	return absf(w.y) < 9.0 and m > -4.0 and m < 65.0


## On the verge, about to go back into the lane, and the van drives off right there: it goes first.
func _van_beside(s: float) -> bool:
	var van := car.get_tree().get_first_node_in_group("camper") as Camper
	if van == null or s < _pts[3].x - 6.0 or s > _pts[3].x + 4.0 or Plant.on("nails_leaves") or van.linear_velocity.dot(car.route.forward(int(car.progress))) * float(way) < 0.5:
		return false
	var w := Roadworks.where(car.route, van.global_position)
	var m := (w.x / Route.SAMPLE_SPACING + Roadworks.AT - at()) * float(way) * Route.SAMPLE_SPACING
	return absf(w.y) < 5.0 and absf(m - s) < 15.0


## The van comes at it, within `m` metres. Only the van counts, and only near: this look grows with the van's speed, and
## anything in it stopped the car. While the van drove on to P2's, far away, the wreck, a parked car or the queue opposite
## was enough: "waits at -50 m for []" for minutes (2026-12-30).
func _van_ahead(m: float) -> bool:
	m = snappedf(m, 3.0)
	if Plant.on("nails_van_far"):
		return car._blocked(m)
	return car._hits(car._probe_pose(m), Vector3(car._probe_width(), 1.1, m), false).any(func(n: Node3D) -> bool: return n is Camper)


## The van stands on the very strip they go round by: they wait well before it, so that it can pull out. A truck drove up
## to its nose and the two stood there (2026-12-30, opening_full).
func _van_on_line() -> bool:
	var van := car.get_tree().get_first_node_in_group("camper") as Camper
	if van == null or van.linear_velocity.length() > 6.0 or Plant.on("nails_nose"):
		return false
	var w := Roadworks.where(car.route, van.global_position)
	var m := (w.x / Route.SAMPLE_SPACING + Roadworks.AT - at()) * float(way) * Route.SAMPLE_SPACING
	return m > along(car) and m < _pts[3].x + 12.0 and absf(-w.y * float(way) - _side) < 1.4 + car.half_width


## A player's hand: past the wreck now, before the other side, or stay there.
func wave(on: bool) -> bool:
	_sign = 1 if on else -1
	_sign_t = 14.0
	return on or not _goes


func _road_free() -> bool:
	return true


func _lat(s: float) -> float:
	for k in range(1, _pts.size()):
		if s < _pts[k].x:
			return lerpf(_pts[k - 1].y, _pts[k].y, smoothstep(_pts[k - 1].x, _pts[k].x, s))
	return _pts[_pts.size() - 1].y


## On the grass beside the road: the others drive past without minding it.
func aside() -> bool:
	return false


func drive(delta: float) -> void:
	_t += delta
	car.slowing = false
	_pull(delta)


var _stood_t := 0.0              ## s something stands right in front of it
var _honk_ms := 0


func _pull(delta: float) -> void:
	var s := along(car)
	var left := slot - s
	_sign_t -= delta
	if _sign_t <= 0.0:
		_sign = 0
	if car._looked:
		_round_van(s)
		var van := car.get_tree().get_first_node_in_group("camper") as Camper
		var comes := maxf(0.0, -van.linear_velocity.dot(car._heading)) if van != null and not Plant.on("nails_leaves") else 0.0
		var shut := car._blocked(4.0) or (comes > 0.5 and _van_ahead(5.0 + 2.0 * comes)) or (car.speed > 6.0 and car._blocked(12.0))
		_stop = shut or (s > _waits - 12.0 and not _may_go(TrafficCar.LOOK_EVERY)) or _van_beside(s)
		if not shut:
			_stood_t = 0.0
		if shut and car.speed < 0.1:
			_stood_t += TrafficCar.LOOK_EVERY
			if _stood_t > 5.0 and _honk_ms < _gms():
				_honk_ms = _gms() + 20000
				car.honk()
				print("[nails] %s waits at %.0f m for %s" % [car.name, s, car._hits(car._probe_pose(5.0), Vector3(car._probe_width(), 1.1, 5.0), false)])
		if not _told and s > -44.0 and car._anyone_within(70.0) and _gms() - _spoke > 5000:      # one at a time
			_told = true
			_spoke = _gms()
			CarBubble.say(car, LINES[car.mind], 5.0)
	var best := 6.5 if s > _waits and s < _pts[3].x + 4.0 else 8.0
	car.waiting = _stop
	if car._looked:
		_file = _file_top(s)
	best = minf(best, _file)
	car.speed = move_toward(car.speed, 0.0 if _stop else minf(best, car.cruise), (car.HARD_BRAKE if _stop else 6.0 if car.speed > best + 0.5 else 3.5) * delta)
	car.progress += float(way) * minf(car.speed * delta, maxf(left, 0.0)) / Route.SAMPLE_SPACING
	s = along(car)
	car._blink = (1 if _side < 0.0 else 2) if s < 0.0 else 0
	var lat := _lat(s)
	var slope := (_lat(s + 0.25) - _lat(s - 0.25)) / 0.5
	car._slope = slope
	car._dodge = lat - car.lane_offset
	car._load_frame(car.progress)
	car._wp = car._fp + car._fl * lat
	car._wh = (car._ff + car._fl * slope).normalized()
	if left < 0.12:
		# in its lane again: an ordinary car
		car._slope = 0.0
		car._dodge_v = 0.0
		car._goal = 0.0
		car._blink = 0
		car._forget()
		var c := car
		end()
		if not Plant.on("nails_slot"):       # it has seen all along who stands ahead: no time lost noticing it
			c._look(400.0)
			c._lead_t = 1.0
			c._notice = 1.0


## m/s it may do behind those that already stand or creep in the lane further on. It drove back into its lane at full
## speed, saw them only then, and stood inside the last one; the next ones too (2026-12-30).
var _file := INF

func _file_top(s: float) -> float:
	var out := INF
	if Plant.on("nails_slot"):
		return out
	for c in TrafficCar._all:
		if c == car or not c.active or c.route != car.route or c.direction != way or c.off_road():
			continue
		var gap := along(c) - s - c.body_half - car.body_half
		if gap > -2.0 and gap < 45.0:
			out = minf(out, sqrt(c.speed * c.speed + 2.0 * 2.5 * maxf(0.0, gap - 3.0)))
	return out


func _go(what: Doing) -> void:
	doing = what
	_t = 0.0
	_act = 0


## The last thing before the car is put in its place.
func lean(b: Basis) -> Basis:
	return b


# --- standing there ------------------------------------------------------------------

func _spot(x: float, z: float) -> Vector3:
	return car._pos + car._wh * -z + Vector3(-car._wh.z, 0.0, car._wh.x) * x


## The driver gets out, comes round to the front wheel and worries.
func _stand(delta: float) -> void:
	var nails := car.route.point(int(at())) + Vector3.UP * 0.2
	if person == null:
		if _t > 1.6:
			_get_out()
		return
	if not car._far:
		person.tick(delta, _floor)
	if _act >= 3:
		_worry(nails)
	elif person.there():
		_act += 1
		match _act:
			1: person.goal = _spot(car.half_width + 0.62, -car.body_half * 0.55)
			2: person.goal = _spot(car.half_width + 0.75, -car.body_half - 0.3)
			3: _t = 0.0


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


## Beside the flat wheel: at the wheel, down the road, at the wheel again.
func _worry(nails: Vector3) -> void:
	var k := int(_t / 5.0) % 4
	person.does = RoadPerson.Does.SCRATCH if k == 0 or k == 2 else RoadPerson.Does.SHRUG if k == 3 else RoadPerson.Does.STAND
	person.gaze = nails if k == 1 else _spot(car.half_width, -car.body_half * 0.6)


## The car is somebody else's business again: crashed into, moved on, there.
func end() -> void:
	if person != null and is_instance_valid(person):
		person.leave()
	person = null
	if is_instance_valid(car):
		if _door != null:
			_door.queue_free()
		if car.nails == self:
			car.nails = null
	_door = null
	flat = false
	all.erase(self)
