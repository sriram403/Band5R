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
var _out := 9.0                   ## the end of what it goes round: from here back into its lane
var _no: Array[String] = []       ## for the log: why each way past the van was refused
var _hit := ""
var _clear := true                ## there is a way past the nails and the van
var _seen_van := Vector3.INF      ## where the van stood when the line was made
var _try_t := 0.0
var _trail: Array[Vector2] = []   ## the line it has driven: backwards it goes the same way
var _backs := false               ## it backs off, to try again or to let the others out
var _back_to := 0.0
const MOVE_VAN := "Your van's in the way, can you move it?"
static var _asked_ms := -99999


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
	if wheel or car._backing or s < LEAVES + _bounds().x + 9.0:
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
	_out = b.y
	var g := _van_gate(3.6)
	_clear = true
	_seen_van = _van_key()
	if not g.is_empty() and not Plant.on("nails_one_verge"):
		var from := Vector2(s, lat) if _goes or s > _waits else Vector2(_waits, car.lane_offset)
		var way_past := _way_past(from, g)
		if way_past.is_empty():
			way_past = _way_past(from, _van_gate(1.0))
		_clear = not way_past.is_empty()
		if _clear:
			_pts = way_past
			if from.x > s:
				_pts.push_front(Vector2(s, lat))
			_out = _pts[_pts.size() - 2].x
			slot = _pts[_pts.size() - 1].x
			return
		if _goes:
			return                   # it keeps its line, and backs off along it
	slot = b.y + 18.0
	_pts = [Vector2(s, lat), Vector2(maxf(s + 2.0, _waits), car.lane_offset), Vector2(maxf(s + 8.0, b.x), _side), Vector2(b.y, _side), Vector2(slot, car.lane_offset)]


## For the log: where the van stands as this car reckons it, and why each way past it is refused.
func tell() -> String:
	var van := car.get_tree().get_first_node_in_group("camper") as Camper
	if van == null:
		return "no van"
	var w := Roadworks.where(car.route, van.global_position)
	var f := car.route.forward(clampi(Roadworks.AT + int(w.x / Route.SAMPLE_SPACING), 1, car.route.point_count() - 2))
	var n := -van.global_basis.z
	return "van at %.1f m (road %.1f), %.1f m left of the middle, turned %.0f deg, %.2f m/s%s%s, driver %s, box %s; this car way %d, %.1f m left, goes %s, clear %s, line %s; refused: %s" % [
		(w.x / Route.SAMPLE_SPACING + Roadworks.AT - at()) * float(way) * Route.SAMPLE_SPACING, w.x, -w.y * float(way),
		rad_to_deg(Vector2(n.x, n.z).angle_to(Vector2(f.x, f.z))), van.linear_velocity.length(),
		" frozen" if van.freeze else "", " handbrake" if van.parking_brake else "", is_instance_valid(van.driver), _van_box(),
		way, car.lane_offset + car._dodge, _goes, _clear, _pts, _no]


static var _still_at := Vector3.INF
static var _still_ms := 0

## How fast the van really goes: a van that has not moved for a second stands, whatever its speed reads. They believed the
## number, took it for one that drives, and waited behind it for ever: 12 cars, over ten minutes (the user, 2027-01-02).
static func van_v(van: Camper) -> Vector3:
	if van.global_position.distance_to(_still_at) > 0.15:
		_still_at = van.global_position
		_still_ms = _gms()
	return Vector3.ZERO if _gms() - _still_ms > 1000 and not Plant.on("nails_speed") else van.linear_velocity


## The van as it stands: metres along the way, metres left, and half of what it takes up along and across the road.
func _van_box() -> Array:
	var van := car.get_tree().get_first_node_in_group("camper") as Camper
	if van == null or van_v(van).length() > 1.0:
		return []
	var n := -van.global_basis.z
	n.y = 0.0
	n = n.normalized()
	var w := Roadworks.where(car.route, van.global_position + n * TrafficCar.VAN_MID)
	var m := (w.x / Route.SAMPLE_SPACING + Roadworks.AT - at()) * float(way) * Route.SAMPLE_SPACING
	if absf(m) > 70.0:
		return []
	var f := car.route.forward(clampi(Roadworks.AT + int(w.x / Route.SAMPLE_SPACING), 0, car.route.point_count() - 2))
	f.y = 0.0
	var c := absf(f.normalized().dot(n))
	var q := sqrt(maxf(0.0, 1.0 - c * c))
	return [m, -w.y * float(way), TrafficCar.VAN_HALF * c + q, TrafficCar.VAN_HALF * q + c]


func _van_key() -> Vector3:
	var v := _van_box()
	return Vector3.INF if v.is_empty() else Vector3(snappedf(v[0], 0.5), snappedf(v[1], 0.25), snappedf(v[3], 0.25))


## [from, to, least left, most left]: where the middle of this car may not be, if the van stands on the road or on the
## verge they go round by; `room`: m kept before and behind it. Empty: it is in nobody's way.
func _van_gate(room: float) -> Array:
	var v := _van_box()
	if v.is_empty():
		return []
	var lat: float = v[1]
	var wide: float = v[3]
	var on_road := absf(lat) - wide < 3.9
	var on_verge := absf(lat - _side) - wide < 1.6 and absf(float(v[0])) < 34.0
	# right in front of this car, wherever that is: 50 m past the nails on the verge it was "in nobody's way", and the car
	# behind it drove up to its doors (2027-01-02)
	var before_me := wheel and float(v[0]) > along(car) and absf(lat - car.lane_offset - car._dodge) - wide < car.half_width + 0.5 and not Plant.on("nails_far_verge")
	if not on_road and not on_verge and not before_me:
		return []
	var long: float = float(v[2]) + car.body_half + room
	var side: float = wide + car.half_width + (0.7 if room > 2.0 else 0.45)      # the wider gap if there is one
	return [float(v[0]) - long, float(v[0]) + long, lat - side, lat + side]


## The line from `from` past the nails and past the van `g`, each on whatever side there is room: the least swerving one
## that nothing stands on. Empty: there is none.
func _way_past(from: Vector2, g: Array) -> Array[Vector2]:
	var at_nails: Array[float] = [_side, _side * 1.25]
	if from.x > -9.0:
		at_nails = [from.y]
	var at_van: Array[float] = [car.lane_offset, 0.0, -car.lane_offset, 5.0, -5.0, _side, -_side, _side * 1.25, -_side * 1.25]
	if from.x > float(g[0]):
		at_van = [from.y]
	elif not from.y in at_van:
		at_van.append(from.y)
	_no.clear()
	for l in at_van:
		if l > float(g[2]) and l < float(g[3]):
			_no.append("%.1f: the van" % l)
	at_van = at_van.filter(func(l: float) -> bool: return l <= float(g[2]) or l >= float(g[3]))
	var nails_first := float(g[0]) + float(g[1]) > 0.0
	var both := float(g[0]) < 9.0 and float(g[1]) > -9.0 and from.x < 9.0
	var found := []
	for v: float in at_van:
		for n: float in ([v] if both else at_nails):
			if both and not at_nails.any(func(l: float) -> bool: return absf(l - n) < 0.1):
				continue
			var pts: Array[Vector2] = [from]
			var ok := true
			if both:
				ok = _reach(pts, minf(-9.0, g[0]), maxf(9.0, g[1]), v)
			else:
				for k in ([0, 1] if nails_first else [1, 0]):
					ok = ok and (_reach(pts, -9.0, 9.0, n) if k == 0 else _reach(pts, g[0], g[1], v))
			if not ok:
				_no.append("%.1f at the nails, %.1f at the van: too near to steer over" % [n, v])
				continue
			var last: Vector2 = pts[pts.size() - 1]
			pts.append(Vector2(last.x + maxf(18.0, 1.8 * absf(last.y - car.lane_offset)), car.lane_offset))
			var cost := 0.8 if absf(v) > 4.0 else 0.4 if v * car.lane_offset < 0.0 else 0.0
			for i in range(1, pts.size()):
				cost += absf(pts[i].y - pts[i - 1].y)
			found.append([cost, pts])
	found.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	for f: Array in found:
		if _nothing_on(f[1]):
			return f[1]
		_no.append("%s: %s" % [(f[1] as Array).map(func(q: Vector2) -> float: return snappedf(q.y, 0.1)), _hit])
	return []


## On from the last point to `lat`, which it keeps from `a` to `b`. False: too short for wheels to get over there.
func _reach(pts: Array[Vector2], a: float, b: float, lat: float) -> bool:
	var p: Vector2 = pts[pts.size() - 1]
	if b <= p.x:
		return true                  # behind it already
	var need := 1.8 * absf(lat - p.y)
	if a - p.x < need and need > 0.1:
		return false
	if a > p.x:
		pts.append(Vector2(a - minf(a - p.x, maxf(need, 12.0)), p.y))
		pts.append(Vector2(a, lat))
	pts.append(Vector2(b, lat))
	return true


## Trees, fences, the wreck, a ditch? Beside the nails themselves the verge is known to be good.
func _nothing_on(pts: Array[Vector2]) -> bool:
	var size := Vector3(car.half_width * 2.0 + 0.3, 1.0, car.body_half * 2.0)
	var x := pts[0].x + 1.0
	while x < pts[pts.size() - 1].x:
		var lat := _lat_on(pts, x)
		if absf(x) > 12.0:
			var fr := car._frame(at() + x * float(way) / Route.SAMPLE_SPACING)
			var p := (fr[0] as Vector3) + (fr[2] as Vector3) * lat
			if absf(lat) > Landscape.ROAD_HALF:
				var y := Landscape.ground(p.x, p.z)
				if absf(y - p.y) > 1.3:
					_hit = "the ground %.1f m off at %.0f m" % [y - p.y, x]
					return false
				p.y = maxf(y, p.y)
			var h := ((fr[1] as Vector3) + (fr[2] as Vector3) * (_lat_on(pts, x + 0.5) - lat) * 2.0).normalized()
			for n in car._hits(Transform3D(Basis.looking_at(h, Vector3.UP), p + Vector3.UP * 1.1), size, true):
				var c := n as TrafficCar
				if not (n is Camper or n is PlayerRig or c != null) or (c != null and c.nails != null and c.nails.aside()):
					_hit = "%s at %.0f m" % [n.name, x]
					return false
		x += 2.5
	return true


func _bounds() -> Vector2:
	var b := Vector2(-9.0, 9.0)
	var g := _van_gate(3.6)
	return b if g.is_empty() else Vector2(minf(b.x, g[0]), maxf(b.y, g[1]))


func _round_van(s: float) -> void:
	if not _goes and not _backs:
		_try_t -= TrafficCar.LOOK_EVERY
		var key := _van_key()
		if key == Vector3.INF or key != _seen_van or s < _waits or _try_t <= 0.0:
			if key == Vector3.INF or key != _seen_van or _try_t <= 0.0:
				_try_t = 1.0
				_line(s, car.lane_offset + car._dodge)
		return
	var now := _van_key()
	if now == Vector3.INF:
		_clear = true                # it drives, or it is gone: the line is good again
		_seen_van = now
		return
	_try_t -= TrafficCar.LOOK_EVERY
	if now != _seen_van or (not _clear and _try_t <= 0.0):
		_try_t = 0.5
		_line(s, car.lane_offset + car._dodge)


## Back along the way it came: no way on from here, one of its own before it wants back, or it waits where the others
## have to come out.
func _wants_off(s: float) -> void:
	if Plant.on("nails_one_verge"):
		return
	if _backs:
		if not _goes and s <= _back_to:
			_backs = false
		elif _goes and s <= _waits:
			_goes = false
			_backs = false
		elif _goes and _clear and s <= _back_to:
			_backs = false
			_line(s, car.lane_offset + car._dodge)
			_backs = not _clear
		if not _backs:
			_stood_t = 0.0
		return
	if car.speed > 0.1:
		return
	var van_stands := _seen_van != Vector3.INF
	if _goes and not _clear:
		_backs = true
		_back_to = s - 6.0
	elif not _goes and van_stands and s > _waits + 3.0:
		_backs = true
		_back_to = _waits - 2.0
	else:
		for n in _mine():
			var gap := along(n.car) - s - n.car.body_half - car.body_half
			if n != self and n._backs and n.way == way and gap > -1.0 and gap < 7.0:
				_backs = true
				_back_to = s - 7.0


func _back_off(delta: float) -> void:
	if car._looked:
		_stop = not car._back_pose_free(1.2, 0.0)
	car.waiting = _stop
	car.speed = move_toward(car.speed, 0.0 if _stop else TrafficCar.BACK_SPEED, (6.0 if _stop else 1.8) * delta)
	car.progress -= float(way) * car.speed * delta / Route.SAMPLE_SPACING
	var s := along(car)
	while _trail.size() > 1 and _trail[_trail.size() - 2].x >= s:
		_trail.pop_back()
	car._blink = 0
	_place(_lat_on(_trail, s), (_lat_on(_trail, s + 0.25) - _lat_on(_trail, s - 0.25)) / 0.5)


func _place(lat: float, slope: float) -> void:
	car._slope = slope
	car._dodge = lat - car.lane_offset
	car._load_frame(car.progress)
	car._wp = car._fp + car._fl * lat
	car._wh = (car._ff + car._fl * slope).normalized()


## The first of those who find no way asks for it.
func _ask_for_room(s: float) -> void:
	if _clear or car.speed > 0.3 or _gms() - _asked_ms < 12000 or not car._anyone_within(70.0):
		return
	for n in _mine():
		if n != self and n.way == way and n.wheel and n.plan == Plan.ROUND and along(n.car) > s and not n._clear:
			return
	_asked_ms = _gms()
	_spoke = _asked_ms
	CarBubble.say(car, MOVE_VAN, 5.0)


## Its turn on the verge? One way at a time: up to BATCH of them, one behind the other, then the other side. (It was one
## and one, each waiting until the one before was right through: the line only grew. The user, 2026-12-30.)
func _may_go(delta: float) -> bool:
	if _van_leaves() and absf(car._dodge) < 0.6:      # still in its own lane: the van goes first
		_goes = false
		return false
	if _goes:
		return true
	if not _clear or _van_on_line():
		_asked = 0.0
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
	if van_v(van).length() < 0.3 and _gms() - _no_driver_ms > SITS_MS:
		return false
	var w := Roadworks.where(car.route, van.global_position)
	var m := (w.x / Route.SAMPLE_SPACING + Roadworks.AT - at()) * float(way) * Route.SAMPLE_SPACING - along(car)
	return absf(w.y) < 9.0 and m > -4.0 and m < 65.0


## On the verge, about to go back into the lane, and the van drives off right there: it goes first.
func _van_beside(s: float) -> bool:
	var van := car.get_tree().get_first_node_in_group("camper") as Camper
	if van == null or s < _out - 6.0 or s > _out + 4.0 or Plant.on("nails_leaves") or van_v(van).dot(car.route.forward(int(car.progress))) * float(way) < 0.5:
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


## Something in the way within `m` metres? Not the standing van its line leads past: looking straight ahead, a car in the
## bend saw the van's edge and stopped beside it for good (2027-01-02, the van in the middle of the road).
func _shut(m: float) -> bool:
	if not _goes or not _clear or _seen_van == Vector3.INF or _van_key() != _seen_van or Plant.on("nails_one_verge"):
		return car._blocked(m)
	return car._hits(car._probe_pose(m), Vector3(car._probe_width(), 1.1, m), false).any(func(n: Node3D) -> bool: return not n is Camper)


## The van stands on the very strip they go round by: they wait well before it, so that it can pull out. A truck drove up
## to its nose and the two stood there (2026-12-30, opening_full). Once it stands, the line goes round it (`_way_past`).
func _van_on_line() -> bool:
	var van := car.get_tree().get_first_node_in_group("camper") as Camper
	if van == null or van.linear_velocity.length() > 6.0 or Plant.on("nails_nose") \
			or (van_v(van).length() <= 1.0 and not Plant.on("nails_one_verge")):
		return false
	var w := Roadworks.where(car.route, van.global_position)
	var m := (w.x / Route.SAMPLE_SPACING + Roadworks.AT - at()) * float(way) * Route.SAMPLE_SPACING
	return m > along(car) and m < _out + 12.0 and absf(-w.y * float(way) - _side) < 1.4 + car.half_width


## A player's hand: past the wreck now, before the other side, or stay there.
func wave(on: bool) -> bool:
	_sign = 1 if on else -1
	_sign_t = 14.0
	return on or not _goes


func _road_free() -> bool:
	return true


func _lat(s: float) -> float:
	return _lat_on(_pts, s)


static func _lat_on(pts: Array[Vector2], s: float) -> float:
	for k in range(1, pts.size()):
		if s < pts[k].x:
			return lerpf(pts[k - 1].y, pts[k].y, smoothstep(pts[k - 1].x, pts[k].x, s))
	return pts[pts.size() - 1].y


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
		_wants_off(s)
		_ask_for_room(s)
		car._wants_back = _backs       # an ordinary car behind it makes room
	if _backs:
		_back_off(delta)
		return
	if car._looked:
		var van := car.get_tree().get_first_node_in_group("camper") as Camper
		var comes := maxf(0.0, -van_v(van).dot(car._heading)) if van != null and not Plant.on("nails_leaves") else 0.0
		var shut := _shut(4.0) or (comes > 0.5 and _van_ahead(5.0 + 2.0 * comes)) or (car.speed > 6.0 and _shut(12.0))
		_stop = shut or (s > _waits - 12.0 and not _may_go(TrafficCar.LOOK_EVERY)) or _van_beside(s)
		if not shut:
			_stood_t = 0.0
		if shut and car.speed < 0.1:
			_stood_t += TrafficCar.LOOK_EVERY
			if _stood_t > 5.0 and _honk_ms < _gms():
				_honk_ms = _gms() + 20000
				car.honk()
				print("[nails] %s waits at %.0f m for %s; %s" % [car.name, s, car._hits(car._probe_pose(5.0), Vector3(car._probe_width(), 1.1, 5.0), false).map(func(n: Node3D) -> String: return n.name), tell()])
		if not _told and _clear and s > -44.0 and car._anyone_within(70.0) and _gms() - _spoke > 5000:      # one at a time
			_told = true
			_spoke = _gms()
			CarBubble.say(car, LINES[car.mind], 5.0)
	var best := 6.5 if s > _waits and s < _out + 4.0 else 8.0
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
	_place(lat, slope)
	if _trail.is_empty() or s > _trail[_trail.size() - 1].x + 0.5:
		_trail.append(Vector2(s, lat))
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


# --- the van without its handbrake ------------------------------------------------------

const BRAKE_OFF := "Hey! Your handbrake is off!"
static var _leans := 0.0         ## s the van has leaned on a car
static var _leaned_ms := 0
static var _holds: Handbrake

## Left without its handbrake it rolls back onto the nose of the car behind it, and neither ever moves again. After a moment
## that driver gets out and pulls it. Each look of a car near the van.
static func mind_van(c: TrafficCar) -> void:
	if not Roadworks.spilled or c.speed > 0.3 or is_instance_valid(_holds) or not _on_it(c) or absf(along(c)) > 130.0 or Plant.on("nails_lean"):
		return
	var van := c.get_tree().get_first_node_in_group("camper") as Camper
	if van == null or van_v(van).length() > 0.3:
		return
	_off_again(c, van)
	if van.parking_brake or is_instance_valid(van.driver) or van.tyre.raised > 0.0:
		return
	if not c._hits(Transform3D(Basis.looking_at(c._heading, Vector3.UP), c._pos + Vector3.UP * 1.0), Vector3(c.half_width * 2.0 + 0.8, 1.2, c.body_half * 2.0 + 1.6), false).any(func(n: Node3D) -> bool: return n is Camper):
		return
	_leans = _leans + TrafficCar.LOOK_EVERY if _gms() - _leaned_ms < 1000 else 0.0
	_leaned_ms = _gms()
	if _leans > 4.0:
		_leans = 0.0
		_holds = Handbrake.new()
		_holds.car = c
		_holds.van = van
		c.get_parent().add_child(_holds)


## Its way round was over when the van came to stand against its nose: an ordinary car on the verge, which can't get by from
## there and doesn't back off. It and the nine behind it stood for ever (r3_queue loose, 4.5 left, 2027-01-02). So it takes
## its way round up again, and backs off first if it has to; those behind it make room as they do for any other.
static func _off_again(c: TrafficCar, van: Camper) -> void:
	var s := along(c)
	if c.nails != null or c.wreck != TrafficCar.Wreck.NONE or c._over != 0 or c._turn >= 0.0 or not c._pass.is_empty() or absf(c._dodge) < 0.6 or absf(s) > 68.0 \
			or not c._hits(c._probe_pose(3.0), Vector3(c._probe_width(), 1.1, 3.0), false).has(van):
		c._at_van_t = 0.0
		return
	c._at_van_t += TrafficCar.LOOK_EVERY
	if c._at_van_t < 5.0:
		return
	c._at_van_t = 0.0
	var lat := c.lane_offset + c._dodge
	var n := NailStop.new()
	n.car = c
	n.way = c.direction
	n._side = VERGE * float(c.direction)
	n.wheel = true
	n.doing = Doing.PULL
	n._told = true
	n._goes = true
	n._pts = [Vector2(s - 1.0, lat), Vector2(s + 1.0, lat)]
	n._trail = [Vector2(s - 30.0, lat), Vector2(s, lat)]
	c.nails = n
	all.append(n)
	c._wp = c._pos
	c._wh = c._heading
	c._fence_at = INF
	n._line(s, lat)
	n._backs = not n._clear
	n._back_to = s - 6.0
	print("[nails] %s has its nose at the van at %.0f m, %s" % [c.name, s, "backs off" if n._backs else "finds a way"])


## The driver on the way to the van's nearer front door, and back.
class Handbrake extends Node:
	var car: TrafficCar
	var van: Camper
	var person: RoadPerson
	var _t := 0.0
	var _did := false

	func _beside(z: float) -> Vector3:
		var side := 1.0 if van.to_local(person.global_position).x > 0.0 else -1.0
		return van.to_global(Vector3(side * 1.55, 0.0, z))

	func _ready() -> void:
		person = RoadPerson.make(car.look)
		car.get_parent().add_child(person)
		var right := Vector3(-car._heading.z, 0.0, car._heading.x)
		person.global_position = car._pos + right * (car.half_width + 0.35)
		person.global_position.y = car._surface(person.global_position)
		person.reset_physics_interpolation()
		Sfx.play3d("door_open", car._pos, -4.0)
		CarBubble.say(car, NailStop.BRAKE_OFF, 5.0)
		person.goal = _beside(2.4)
		print("[nails] %s gets out to pull the van's handbrake" % car.name)

	func _physics_process(delta: float) -> void:
		_t += delta
		if not is_instance_valid(car) or not is_instance_valid(person) or _t > 25.0:
			queue_free()
			return
		person.tick(delta, car._surface)
		if _did:
			if person.there() or _t > 20.0:
				Sfx.play3d("door_close", person.global_position, -2.0)
				person.queue_free()
				queue_free()
			return
		if van.parking_brake or is_instance_valid(van.driver):
			_home()
		elif person.there() or _t > 12.0:
			if van.to_local(person.global_position).z < 0.0 or _t > 12.0:
				van.set_parking_brake(true)
				_home()
			else:
				person.goal = _beside(-1.3)

	func _home() -> void:
		_did = true
		_t = minf(_t, 12.0)
		person.goal = car._pos + Vector3(-car._heading.z, 0.0, car._heading.x) * (car.half_width + 0.35)

	func _exit_tree() -> void:
		if is_instance_valid(person) and not person.is_queued_for_deletion():
			person.leave()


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
			car._wants_back = false
	_door = null
	flat = false
	all.erase(self)
