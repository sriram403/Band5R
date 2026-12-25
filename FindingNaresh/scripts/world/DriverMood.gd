class_name DriverMood
extends RefCounted

## What a driver does about somebody on foot in the road in front of them (the user, 2026-12-24, List 6 point 5).
## A car has one only while somebody stands there; it then drives the car instead of TrafficCar._drive_lane.
## Each Mind has its own way: the aggressive one backs off and charges to scare you and stops short, the arrogant
## one leans on the horn and creeps past, the careless one sees you late, passive ones wait or go round, the
## careful one waits first. Nobody turns back because of a person. Run into a fast one and you fly.
## A player who keeps standing there out of spite makes him angrier (Spite, the user, 2026-12-25; before that nobody
## hit a person on purpose): in the end the arrogant one pushes you aside with his bumper, the pushy one squeezes
## past or drives through, the careless one rolls into you by accident, the kind ones go round or switch off.
## Only in PUSH, THROUGH and NUDGE does he touch a player; else every tick the speed is held to what still stops short
## of where people are, and Naresh is never touched on purpose.
## It steers like a car (a turning circle, forwards and back), so nothing swings round on the spot.

enum Do { COME, FACE, BACK, REV, CHARGE, LURCH, ROUND, PUSH, THROUGH, NUDGE, OFF }

const PUSH_V := 0.8              ## m/s with you on the bumper
const PUSH_S := 10.0             ## s of pushing until he floors it
const THROUGH_V := 7.0           ## m/s

const SEE := 75.0                ## m a driver sees somebody on foot
const BODY := 0.3                ## m, a person's half width
const KNOCK_FROM := 2.5          ## m/s
# by Mind: passive, careful, careless, arrogant, aggressive
const STOP := [6.5, 8.5, 1.8, 2.2, 3.0]        ## m left in front of you
const EASY := [1.9, 2.3, 7.0, 4.5, 5.5]        ## m/s2 it brakes with
const LATE := [0.5, 0.5, 1.4, 0.6, 0.5]        ## s until the foot is on the brake
const ROUND_V := [2.6, 2.4, 4.5, 3.4, 5.5]     ## m/s going round you
const ROOM := [0.9, 0.9, 0.55, 0.35, 0.45]     ## m of air it leaves beside you

var car: TrafficCar
var state := Do.COME
var charges := 0                 ## how often it has charged (tests)
var lurches := 0
var gap := INF                   ## m from the bumper to the nearest person in its way
var dip := 0.0                   ## nose down (+), radians
var _v := 0.0                    ## m/s, below 0 backwards
var _t := 0.0                    ## s in this state
var _seen := 0.0
var _err := 0.0                  ## which way it points, off the road's own way
var _want := 0.0                 ## m left of the road's middle it steers for
var _who: Array = []             ## [node, sample] of everybody on foot about
var _toward := 0.0               ## m/s the nearest one comes at it
var _in_lane := false
var _clear := 0.0
var _pause := 1.0
var _go := 0.0                   ## m still to back up / lurch
var _short := 1.2
var _left := 2                   ## charges still to come
var _try := 0.0
var _blocked := 0.0
var _toot := 0.0
var _other := INF                ## m/s it may do for the vehicles about
var _hold := false               ## a passive one that waits as long as you stand there
var _truck := false
var _pushed := false             ## honked at from behind: gets on with it
var _bored := false
var _fails := 0                  ## ways round that came to nothing
var _engine: AudioStreamPlayer3D
var _tyres: NoiseLoop
var _lamp: MeshInstance3D
var _revs := 0.0
# somebody keeps standing there (Spite)
var rams := randf() < 0.6        ## the pushy one: through you, or squeezing past
var _target: Node3D              ## the nearest one in its way
var _firm := INF                 ## m to the nearest one it never touches (Naresh)
var _step := 0
var _tries := 0
var _backed := false             ## the careful one has backed off a little
var _nudged := false
var _touched := false
var _wall_t := 0.0


## People on foot near this car: [node, sample of the road].
static func people(c: TrafficCar) -> Array:
	var out := []
	for g: String in ["player", "naresh"]:
		for n: Node3D in c.get_tree().get_nodes_in_group(g):
			if n.global_position.distance_to(c._pos) > maxf(SEE, c.speed * 4.0) or not n.visible:      # the fast ones look further
				continue
			if n is PlayerRig and (n as PlayerRig).seat != null:
				continue
			if n is Naresh and (n as Naresh).state in [Naresh.State.SEATED, Naresh.State.TAKEN]:
				continue
			var i := int(c.route.nearest(n.global_position.x, n.global_position.z)["index"])
			if i >= 0 and absf(n.global_position.y - c.route.point(i).y) < 3.0:
				out.append([n, i])
	return out


## Somebody on foot is the next thing in this car's way: its driver's mood, else null.
static func wanted(c: TrafficCar, left_m: float) -> DriverMood:
	if c._over >= 2 or not (c._lead is PlayerRig or c._lead is Naresh):
		return null
	if c._backing or (c._waved < 0 and c._waved_t > 0.0):      # does as the hand says
		return null
	if NailStop.on_way_in(c, 110.0):     # the nails come first: it just stops for people there
		return null
	if c._mouth() != null and left_m < c._lead_gap:     # it turns off before it gets to you
		return null
	return DriverMood.new(c)


func _init(c: TrafficCar) -> void:
	car = c
	car._over = 0
	_v = c.speed
	_err = atan(c._slope)
	_want = c.lane_offset
	_truck = c.body_half > 2.6
	_hold = absi(hash(String(c.name))) % 2 == 0
	_left = randi_range(2, 3)
	_who = people(c)


func close() -> void:
	car._way = 1.0
	if car._long > 0.0:
		car._long = 0.01             # the horn stops with the next tick
	if _tyres != null:
		_tyres.queue_free()
	if _lamp != null:
		_lamp.queue_free()
	if _engine != null:
		var t := _engine.create_tween()
		t.tween_property(_engine, "volume_db", -60.0, 0.8)
		t.tween_callback(_engine.queue_free)


## The van honks at it from behind: whoever stood there politely gets on with it.
func hurry_up() -> void:
	_pushed = true
	_try = 0.0


func _begin(s: Do, pause := 0.0) -> void:
	state = s
	if s == Do.ROUND or _hits_on():
		Spite.own_way(car)
	_t = 0.0
	_pause = pause
	_blocked = 0.0


## One tick. False: nobody is in the way any more, the lane drives on.
func drive(delta: float) -> bool:
	_v = car.speed * signf(car._way)
	_t += delta
	_seen += delta
	_try -= delta
	_toot -= delta
	if car._looked:
		_look()
	_measure()
	_clear = 0.0 if _in_lane else _clear + delta
	if _target is PlayerRig and state != Do.COME and gap < 18.0:
		_step = Spite.anger(car, _target as PlayerRig, delta)
		if _step >= Spite.ACTS and _tries == 0 and car.mind == TrafficCar.Mind.AGGRESSIVE and (state == Do.BACK or state == Do.REV):
			_begin(Do.FACE)              # enough of scaring you
	if _clear > 0.4 and _v >= 0.0 and (absf(_err) < 0.04 or (_v > 1.0 and absf(_err) < 0.22)):
		if _touched:
			Spite.did(car, "shove")
		else:
			Spite.at_last(car)
		car.speed = _v
		car._dodge_v = _v * tan(_err)
		car._forget()
		return false
	if _clear > 0.4 and state != Do.COME:
		if _touched:
			_touched = false
			Spite.did(car, "shove")
		_want = car.lane_offset
		_begin(Do.COME)
	var was := _v
	var goal := 0.0
	var gas := 1.1 if _truck else 2.2
	var brake := 5.0
	match state:
		Do.COME:
			goal = _come()
			brake = _brake_for(goal)
		Do.FACE:
			brake = 7.0
			_face()
		Do.BACK:
			goal = -sqrt(2.0 * 3.0 * maxf(_go, 0.0)) if _go > 0.05 else 0.0
			goal = maxf(goal, -2.4 if _truck else -4.4)
			gas = 1.8 if _truck else 3.2
			if goal == 0.0 and absf(_v) < 0.05:
				_after_back()
		Do.REV:
			_revs = maxf(_revs, 0.55 + 0.45 * sin(_t * 9.0))
			if _t > _pause:
				_short = randf_range(0.9, 1.7) + (0.6 if _truck else 0.0)
				_begin(Do.CHARGE)
		Do.CHARGE:
			goal = _charge()
			gas = 2.2 if _truck else 4.8
			brake = _brake_for(goal)
		Do.LURCH:
			gas = 3.5
			goal = 1.3 if _go > 0.15 and gap > 0.9 else 0.0
			_go -= absf(_v) * delta
			if goal == 0.0 and absf(_v) < 0.05:
				_begin(Do.FACE, randf_range(0.5, 1.6))
		Do.ROUND:
			goal = _round()
			gas = 1.4 if _truck else 2.6
			brake = 7.0
		Do.PUSH, Do.THROUGH, Do.NUDGE:
			goal = _at_you(delta)
			gas = 1.0 if state != Do.THROUGH else 2.6 if _truck else 5.0
			brake = 8.0
		Do.OFF:
			if _pushed or (car.mind == TrafficCar.Mind.CAREFUL and _t > 12.0):
				_tries = 0
				_pushed = false
				_begin(Do.FACE)
	if goal > 0.0:
		goal = minf(goal, minf(_other, sqrt(6.0 * _to_end())))
	if car._touch_t > 0.0:
		car._touch_t -= delta
		goal = 0.0
		brake = TrafficCar.HARD_BRAKE
	# whatever it is up to: never faster than it can still stop short of the nearest one, or of the road's end
	var room := minf((_firm if _hits_on() else gap) - 0.45, _to_end())
	if _v > 0.0 and state != Do.COME and room < _v * _v / (2.0 * 6.8) + _v * delta:
		goal = 0.0
		brake = 9.0
	if state != Do.COME and room <= 0.0:
		goal = minf(goal, 0.0)
	var slower := absf(goal) < absf(_v) or goal * _v < 0.0
	_v = move_toward(_v, goal, (brake if slower else gas) * delta)
	_bump()
	if _hits_on() or Spite.flees(car):
		_shove_them()
	if state == Do.BACK:
		_go -= absf(_v) * delta
	_roll(_v * delta)
	car.speed = absf(_v)
	car._way = -1.0 if _v < 0.0 else 1.0
	car.waiting = absf(_v) < 0.05
	car.slowing = false
	_show(delta, (_v - was) / maxf(delta, 0.001))
	return true


# --- what it sees

func _look() -> void:
	car._look(_to_end())
	car._over = 0
	_who = people(car)
	_other = INF
	var o := car._lead
	if o != null and not (o is PlayerRig or o is Naresh):
		if car._lead_v < -1.0:
			_other = 0.0 if car._lead_gap < (_v - car._lead_v) * 4.0 else INF
		else:
			_other = maxf(car._lead_v, 0.0) + sqrt(6.0 * maxf(car._lead_gap - car._lead_room, 0.0))


func _to_end() -> float:
	var at := car._turn_at if car._turn_at >= 0.0 else float(car.last if car.direction > 0 else car.first)
	return maxf(0.0, (at - car.progress) * float(car.direction) * Route.SAMPLE_SPACING - 0.3)


func _lat() -> float:
	return car.lane_offset + car._dodge


## Along the road from its middle, and to the left of the road's middle.
func _place(who: Array) -> Vector2:
	var p := (who[0] as Node3D).global_position
	var i := int(who[1])
	return Vector2((float(i) - car.progress) * float(car.direction) * Route.SAMPLE_SPACING + (p - car.route.point(i)).dot(car._along(i)),
		car._lat_of(p, i))


func _measure() -> void:
	gap = INF
	_firm = INF
	_target = null
	_toward = 0.0
	_in_lane = false
	var close := _hits_on()          # touching: past you is past you, however near
	# at speed it minds those beside its strip too
	var air := 0.8 if state == Do.CHARGE and _v > 3.0 else 0.2
	for w: Array in _who:
		if not is_instance_valid(w[0]):
			continue
		var at := _place(w)
		var g := at.x - car.body_half - BODY
		if g < -2.0 * car.body_half - 1.2:
			continue
		var side := absf(at.y - _lat() - tan(_err) * clampf(at.x, -car.body_half, car.body_half + 2.0)) - car.half_width - BODY
		var home := absf(at.y - car.lane_offset) - car.half_width - BODY
		# while it goes round you it keeps out until its tail is past you
		if close:
			_in_lane = _in_lane or side < 0.08
		elif (home < 0.35 and (g > -0.3 or absf(car._dodge) > 0.4)) or side < 0.3:
			_in_lane = true
		if side < 0.2 and not w[0] is PlayerRig:
			_firm = minf(_firm, maxf(g, 0.0))
		if side < (air if g > -0.2 else -0.05) and g < gap:
			gap = maxf(g, 0.0)
			_target = w[0]
			var body := w[0] as CharacterBody3D
			_toward = -body.velocity.dot(car._along(int(w[1])))


## Ran or jumped into it while it was moving: they fly.
func _bump() -> void:
	if _v < KNOCK_FROM:
		return
	for w: Array in _who:
		if not is_instance_valid(w[0]) or float(w[0].knocked_t) > 0.0:
			continue
		var at := _place(w)
		var g := at.x - car.body_half - BODY
		var near := 0.25 if _hits_on() else 0.12      # already on his bumper: over as he speeds up
		if g > near or g < -1.2 or absf(at.y - _lat() - tan(_err) * at.x) > car.half_width + BODY - 0.05:
			continue
		var ran := car.mind >= TrafficCar.Mind.ARROGANT
		if ran and w[0] is PlayerRig:
			Spite.throw(car, w[0], _v)
		else:
			w[0].knock(car._heading * (_v + 2.0) + Vector3.UP * (2.8 + _v * 0.3), car)
		car.honk()
		Spite.did(car, "knock")
		_touched = false
		_left = 0                    # a fright for the driver too
		_bored = true
		if ran:                      # panics: does not even stop
			_v *= 0.85
			if not _hits_on():
				_begin(Do.THROUGH)
			return
		_v *= 0.5
		_begin(Do.FACE, 3.5)
		return


# --- somebody stands there out of spite

func _hits_on() -> bool:
	return state == Do.PUSH or state == Do.THROUGH or state == Do.NUDGE


func _shove_them() -> void:
	for w: Array in _who:
		var p := (w[0] if is_instance_valid(w[0]) else null) as PlayerRig
		if p == null or not Spite.shove(car, p):
			continue
		if state == Do.NUDGE:            # oh: on the brakes at once
			p.nudge(car._heading * 3.4)
			_nudged = true
			Spite.did(car, "shove")
			_v = minf(_v, 0.4)
			_want = _lat()
			_try = 0.0
			_begin(Do.FACE, 3.0)
			return
		_touched = _touched or not Spite.flees(car)


## Moving at you: the speed. Stops for anything but players.
func _at_you(delta: float) -> float:
	if car._looked:
		if _open_ahead():
			_wall_t = 0.0
		else:
			_wall_t += TrafficCar.LOOK_EVERY
	if _wall_t > 0.0:
		if _wall_t > 1.5 and absf(_v) < 0.05:
			_wall_t = 0.0
			_go = maxf(0.0, _room_behind(3.0))
			_begin(Do.BACK if _go > 1.0 else Do.FACE, 1.0)
		return 0.0
	if gap != INF and gap > (6.0 if state != Do.THROUGH else 25.0):      # you walk off ahead of it
		_want = car.lane_offset
		_begin(Do.COME)
		return 0.0
	match state:
		Do.NUDGE:
			return 1.8
		Do.PUSH:
			_horn(2.0, 2.5)
			if _t > PUSH_S:
				Spite.tell(car, "Oh, fuck this.")
				_begin(Do.THROUGH)
			return PUSH_V
	_revs = 1.0
	if _t < _pause and not Spite.flees(car):      # the engine howls first
		return 0.0
	_horn(1.5, 0.4)
	return THROUGH_V


## Nothing but players on the metres it needs to stop.
func _open_ahead() -> bool:
	var far := 0.8 + _v * _v / 14.0
	for m: float in [0.6, far * 0.5, far]:
		var fr := car._frame(car.progress + float(car.direction) * m / Route.SAMPLE_SPACING)
		var f: Vector3 = fr[1]
		var l: Vector3 = fr[2]
		var at := Transform3D(Basis.looking_at(f * cos(_err) + l * sin(_err), Vector3.UP),
			(fr[0] as Vector3) + l * (_lat() + m * sin(_err)) + Vector3.UP * 1.1)
		for n in car._hits(at, Vector3(car.half_width * 2.0 + 0.1, 1.0, car.body_half * 2.0), true):
			if not n is PlayerRig:
				return false
	return true


## Two of them side by side: for the line that has the fewest of them on it.
func _gap_line() -> float:
	var ats: Array[float] = []
	for w: Array in _who:
		if is_instance_valid(w[0]):
			var at := _place(w)
			if at.x > 0.0 and at.x < 20.0:
				ats.append(at.y)
	var best := _lat()
	if ats.size() < 2:
		return best
	var least := INF
	for k: float in [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2]:
		var to := _lat() + k
		if to + car.half_width > Landscape.ROAD_HALF + 1.0 or to - car.half_width < 0.2:
			continue
		var on := absf(k) * 0.1
		for y in ats:
			on += 1.0 if absf(y - to) < car.half_width + BODY + 0.1 else 0.0
		if on < least:
			least = on
			best = to
	return best


## He has stood before `him` for a while. True: he does something about it (or runs, and wants past whatever it takes).
func _acts() -> bool:
	if Spite.flees(car):
		if _try <= 0.0:
			_go_round(Do.PUSH)
		return true
	if car.mind == TrafficCar.Mind.CAREFUL and _step == Spite.RUDE and not _backed:
		_backed = true
		_go = maxf(0.0, _room_behind(2.0))
		if _go > 0.5:
			_begin(Do.BACK)
			return true
	if _nudged:                      # sorry, and then round you
		if _t > _pause and _try <= 0.0:
			_pass_by()
		return true
	if _step < Spite.ACTS and not _pushed:
		return false
	match car.mind:
		TrafficCar.Mind.ARROGANT:
			Spite.tell(car, "Fine. I'll move you myself.")
			_want = _gap_line()
			_begin(Do.PUSH)
		TrafficCar.Mind.AGGRESSIVE:
			if rams or _fails > 0:
				_ram()
			else:
				_go_round(Do.THROUGH)
		TrafficCar.Mind.CARELESS:
			Spite.tell(car, "ok lets go", 2.0)
			_begin(Do.NUDGE)
		_:
			if _try > 0.0:
				return true
			if (_hold and not _pushed and car.mind == TrafficCar.Mind.PASSIVE) or _tries > 3:
				Spite.tell(car, "I'll switch off and wait, then." if car.mind == TrafficCar.Mind.PASSIVE else "I can't get past. I'll wait.", 5.0)
				_begin(Do.OFF)
				return true
			if _tries == 0:
				Spite.tell(car, "All right, I'll go round you." if car.mind == TrafficCar.Mind.PASSIVE else "I'll go round. Please don't move!")
			_tries += 1
			_pass_by()
	return true


func _ram() -> void:
	Spite.tell(car, "THAT'S IT! I'M GOING THROUGH!")
	_want = _gap_line()
	_begin(Do.THROUGH, 1.1)


## Squeezes past if there is any way, else `or_else`.
func _go_round(or_else: Do) -> void:
	_try = 0.4
	var to := _way_round()
	if to == INF and _tries == 0 and gap < 6.0:      # too close to steer clear: back a little first
		_tries = 1
		_go = maxf(0.0, _room_behind(6.5 - gap))
		if _go > 1.0:
			_bored = true
			_begin(Do.BACK)
			return
	if to != INF and _fails < 1:
		if not Spite.flees(car):
			Spite.tell(car, "FUCK IT, I'M GOING ROUND!")
		_want = to
		_begin(Do.ROUND)
	elif or_else == Do.THROUGH:
		_ram()
	else:
		_want = _gap_line()
		_begin(or_else)


# --- what it does

func _come() -> float:
	var top := car._top
	if gap == INF:
		return top
	if _seen < float(LATE[car.mind]) and (_seen < 0.5 or _needs(1.2) < 6.0):
		return maxf(_v, 0.01)
	var stop := float(STOP[car.mind]) * (1.35 if _truck else 1.0)
	if car.mind == TrafficCar.Mind.CARELESS and _v > 5.0 and _want == car.lane_offset and gap < 14.0:
		_want = car.lane_offset + (0.7 if randf() < 0.5 else -0.7)      # wakes up: a jerk at the wheel
	if gap < stop + 0.4 and _v < 0.3:
		_want = _lat()
		_begin(Do.FACE, _first_pause())
		return 0.0
	var easy := float(EASY[car.mind]) * (0.75 if _truck else 1.0)
	return minf(top, sqrt(2.0 * easy * maxf(gap - stop, 0.0)))


func _needs(short: float) -> float:
	return _v * _v / (2.0 * maxf(gap - short, 0.1))


func _brake_for(goal: float) -> float:
	if goal >= _v:
		return 3.0
	if state == Do.CHARGE and _toward > 0.8:
		return TrafficCar.HARD_BRAKE
	return clampf(_needs(_short if state == Do.CHARGE else 1.0 if car.mind != TrafficCar.Mind.CAREFUL else 2.0) * 1.15,
		minf(float(EASY[car.mind]) * 1.3, 7.2) * (0.65 if _truck else 1.0), 9.0 if state == Do.CHARGE else TrafficCar.HARD_BRAKE)


func _first_pause() -> float:
	match car.mind:
		TrafficCar.Mind.PASSIVE: return randf_range(2.0, 3.5)
		TrafficCar.Mind.CAREFUL: return randf_range(6.0, 9.0)
		TrafficCar.Mind.CARELESS: return randf_range(1.2, 2.2)
		TrafficCar.Mind.ARROGANT: return 0.8
	return randf_range(0.7, 1.4)


## Stands in front of you.
func _face() -> void:
	if absf(_v) > 0.05:
		return
	var mad := _step >= Spite.ACTS and car.mind == TrafficCar.Mind.AGGRESSIVE and gap < 18.0      # from where he is
	if not mad and gap != INF and gap > float(STOP[car.mind]) * (1.35 if _truck else 1.0) + (12.0 if _bored else 5.0):
		_want = car.lane_offset
		_begin(Do.COME)                # you walk on ahead of it
		return
	var spite := _target is PlayerRig
	if spite and _acts():
		return
	match car.mind:
		TrafficCar.Mind.AGGRESSIVE:
			_revs = maxf(_revs, 0.5 * sin(_t * 7.0))
			_horn(0.5, randf_range(1.2, 2.5))
			if _t > _pause:
				_provoke()
			return
		TrafficCar.Mind.ARROGANT:
			_horn(1.6, 2.6)
			if gap > 1.3 and ((_t > _pause + 1.2) if spite else (_t > _pause and _try > 0.0)):
				_go = 0.45
				lurches += 1
				_begin(Do.LURCH)
				return
		TrafficCar.Mind.CARELESS:
			if _t > 0.7:
				_horn(0.35, 4.0)
		TrafficCar.Mind.CAREFUL:
			if _t > 5.0:
				_horn(0.2, 7.0)
		TrafficCar.Mind.PASSIVE:
			if _hold and not _pushed:
				return
	if spite:                        # what he does next is up to how angry he is
		return
	if (_t > _pause or _pushed) and _try <= 0.0:
		_pass_by()


## The aggressive one: back and charge, or with somebody behind it only a lurch; in the end round you.
func _provoke() -> void:
	if _left <= 0:
		_bored = true
		if _try <= 0.0 and not _target is PlayerRig:
			_pass_by()
		return
	if gap > 1.9 and randf() < 0.3:       # creeps at you first
		_go = 0.5
		_begin(Do.LURCH)
		return
	var most := randf_range(8.0, 14.0) * (1.2 if _truck else 1.0)
	var free := _room_behind(most)
	if free >= 5.0:
		_go = free
		_begin(Do.BACK)
		return
	_left -= 1 if lurches % 2 == 1 else 0
	lurches += 1
	_go = 0.5
	_begin(Do.LURCH)


func _after_back() -> void:
	if _bored or car.mind != TrafficCar.Mind.AGGRESSIVE:
		_try = 0.0
		_begin(Do.FACE, 0.4)
	else:
		_begin(Do.REV, randf_range(0.5, 1.5))


func _charge() -> float:
	var left := gap - _short
	# you come at it, or are out of the way: on the brakes
	if gap == INF or _toward > 0.8 or _blocked > 0.0:
		_blocked = 1.0
		left = 0.0
	if left > 0.0 and _v * _v / (2.0 * (5.0 if _truck else 7.0)) + _v * 0.05 < left:
		return 6.5 if _truck else 11.5
	_blocked = 1.0
	if _v < 0.1 and _t > 0.3:
		charges += 1
		_left -= 1
		_toot = 0.0
		_begin(Do.FACE, randf_range(0.7, 2.4))
	return 0.0


## Round you if there is a way; too close to steer clear: back a little first.
func _pass_by() -> void:
	_try = 0.8 if car.mind >= TrafficCar.Mind.CARELESS else 1.5
	var to := _way_round()
	if to != INF and _fails < 2:     # stuck twice this way: back up first
		if _nudged:
			Spite.tell(car, "ill just go round u")
		_want = to
		_begin(Do.ROUND)
		return
	if car.mind == TrafficCar.Mind.ARROGANT and lurches < 3 and gap > 1.3:
		return                       # pushes first
	_fails = 0
	var need := 9.0 if _truck else 6.5
	if gap < need:
		var free := _room_behind(need - gap + 1.0)
		if free > 1.0:
			_go = free
			_bored = true
			_begin(Do.BACK)


func _round() -> float:
	if car.mind <= TrafficCar.Mind.CAREFUL:
		car._blink = 1 if _want < _lat() - 0.3 else 2 if _want > _lat() + 0.3 else 0
	if car._looked:
		if gap > 0.5 and _drives(_want, 3.2, 0.05):
			_blocked = 0.0
		else:
			_blocked += TrafficCar.LOOK_EVERY
	if _blocked > 1.2 and absf(_v) < 0.05:
		_fails += 1
		_want = _lat()
		_begin(Do.FACE, 0.8)
		return 0.0
	return 0.0 if _blocked > 0.0 else float(ROUND_V[car.mind]) * (0.75 if _truck else 1.0)


## Where to steer to get by, m left of the road's middle; INF: no way now.
func _way_round() -> float:
	var ways: Array[float] = []
	var far := 0.0
	for w: Array in _who:
		if not is_instance_valid(w[0]):
			continue
		var at := _place(w)
		if at.x < 0.0 or at.x > 25.0 or absf(at.y - car.lane_offset) > 4.5:
			continue
		if (w[0] as CharacterBody3D).velocity.length() > 1.5 and _t < 8.0 + _pause:
			return INF
		far = maxf(far, at.x)
		var need := car.half_width + BODY + float(ROOM[car.mind])
		ways.append(at.y - need)
		ways.append(at.y + need)
	ways.sort_custom(func(a: float, b: float) -> bool: return absf(a - car.lane_offset) < absf(b - car.lane_offset))
	var length := far + 2.0 * car.body_half + 2.0
	if length > _to_end():
		return INF
	for to in ways:
		if to + car.half_width > Landscape.ROAD_HALF + 1.5 or to < -car.lane_offset:
			continue
		if to - car.half_width < 0.3 and not _other_lane_free():
			continue
		if _drives(to, length, 0.65 if _truck else 0.4):
			return to
	return INF


func _other_lane_free() -> bool:
	if car._oncoming(110.0):
		return false
	for c in TrafficCar._all:
		if c != car and c.active and c.route == car.route and c.direction == car.direction and c._over == 2 \
				and absf(c.progress - car.progress) * Route.SAMPLE_SPACING < 80.0:
			return false
	var van := car.get_tree().get_first_node_in_group("camper") as Camper
	if van != null and car._van_sample(van) >= 0:
		var m := car._along_to(van)
		if m < 0.0 and m > -45.0 and van.linear_velocity.dot(car._heading) > 2.0 and car._side_of(van) < 1.2:
			return false
	return true


## Steers for `to` in thought: does the car fit all the way, `length` m on?
func _drives(to: float, length: float, spare := 0.3) -> bool:
	var at := car.progress
	var lat := _lat()
	var err := _err
	var s := 0.0
	var n := 0
	while s < length:
		s += 0.4
		n += 1
		err = _steer(lat, err, to, 0.4)
		lat += 0.4 * sin(err)
		at += float(car.direction) * 0.4 * cos(err) / Route.SAMPLE_SPACING
		if n % 4 == 0 and not fits(car, at, lat, err, spare):
			return false
	return absf(lat - to) < 0.5 or spare < 0.3      # (only a look at the next metres)


## Would this car stand free at sample `at`, `lat` m left of the middle, pointing `err` to the left?
static func fits(c: TrafficCar, at: float, lat: float, err: float, spare: float) -> bool:
	var fr := c._frame(at)
	var f: Vector3 = fr[1]
	var l: Vector3 = fr[2]
	return c._hits(Transform3D(Basis.looking_at(f * cos(err) + l * sin(err), Vector3.UP), (fr[0] as Vector3) + l * lat + Vector3.UP * 1.1),
		Vector3(c.half_width * 2.0 + spare, 1.0, c.body_half * 2.0), true).is_empty()


## m it can back up, at most `most`: nobody and nothing behind.
func _room_behind(most: float) -> float:
	var free := most
	for c in TrafficCar._all:
		if c == car or c.route != car.route or not c.active or c.off_road():
			continue
		var along := (c.progress - car.progress) * float(car.direction) * Route.SAMPLE_SPACING
		if along > 0.0 or along < -90.0 or absf(car._lat_of(c._pos, int(c.progress)) - _lat()) > c.half_width + car.half_width + 0.4:
			continue
		var coming := c.speed if c.direction == car.direction else 0.0
		free = minf(free, -along - c.body_half - car.body_half - 3.0 - (coming * 4.0 if coming > 1.0 else 0.0))
	var van := car.get_tree().get_first_node_in_group("camper") as Camper
	if van != null and car._van_sample(van) >= 0:
		var m := car._along_to(van)
		if m < 0.0 and m > -90.0 and absf(car._side_of(van) - _lat()) < 1.6 + car.half_width:
			free = minf(free, -m - TrafficCar.VAN_HALF - car.body_half - 3.0 - maxf(0.0, van.linear_velocity.dot(car._heading)) * 4.0)
	for w: Array in _who:
		if is_instance_valid(w[0]):
			var at := _place(w)
			if at.x < 0.0 and absf(at.y - _lat()) < car.half_width + 1.0:
				free = minf(free, -at.x - car.body_half - 1.5)
	var end := float(car.first + 2 if car.direction > 0 else car.last - 2)
	free = minf(free, (car.progress - end) * float(car.direction) * Route.SAMPLE_SPACING)
	var s := 0.0
	while s < free:
		s = minf(s + 1.6, free)
		if not fits(car, car.progress - float(car.direction) * s / Route.SAMPLE_SPACING, _lat(), 0.0, 0.1):
			return s - 1.8
	return free


# --- the wheels

## The new heading after `ds` m of steering for `to`: no tighter than its turning circle.
func _steer(lat: float, err: float, to: float, ds: float) -> float:
	var most := 0.42 if _truck else 0.58
	var turn_to := clampf((to - lat) * 0.32 * signf(ds), -most, most)
	return move_toward(err, turn_to, absf(ds) / (7.0 if _truck else 4.6))


func _roll(ds: float) -> void:
	if state == Do.BACK and car._looked and _go > 0.3:
		var near := minf(_go, 3.0)
		var free := _room_behind(near)
		if free < near - 0.05:
			_go = maxf(free, 0.0)
	if ds == 0.0:
		return
	_err = _steer(_lat(), _err, _want if state != Do.BACK else car.lane_offset, ds)
	car._dodge += ds * sin(_err)
	car._slope = tan(_err)
	car.progress += float(car.direction) * ds * cos(_err) / Route.SAMPLE_SPACING


# --- seen and heard from outside

func _horn(secs: float, rest: float) -> void:
	if _toot > 0.0:
		return
	_toot = secs + rest
	car.blare(secs)


func _show(delta: float, push: float) -> void:
	# the nose goes down on the brakes, up on the gas, and trembles as it revs
	var lean := clampf(-push * 0.0028, -0.018, 0.022) + (sin(_t * 55.0) * 0.004 if _revs > 0.4 and absf(_v) < 0.1 else 0.0)
	dip = lerpf(dip, lean, clampf(delta * 9.0, 0.0, 1.0))
	if car._far:
		return
	if _engine == null:
		var s := load("res://audio/engine_loop.wav") as AudioStreamWAV
		_engine = AudioStreamPlayer3D.new()
		if s != null:
			s = s.duplicate() as AudioStreamWAV
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_begin = 0
			s.loop_end = int(s.get_length() * s.mix_rate)
			_engine.stream = s
		_engine.unit_size = 6.0
		_engine.max_distance = 80.0
		_engine.volume_db = -60.0
		_engine.position = Vector3(0, 0.7, -car.body_half * 0.7)
		car.add_child(_engine)
		if not Sfx.muted:
			_engine.play()
	var work := clampf(absf(_v) / 12.0 + (0.45 if push > 1.5 else 0.0), 0.0, 1.0)
	_revs = maxf(work, _revs - delta * 2.5)
	_engine.pitch_scale = maxf(0.1, (0.55 if _truck else 0.8) + _revs * (0.7 if _truck else 1.3))
	_engine.volume_db = lerpf(_engine.volume_db, -80.0 if Sfx.muted or state == Do.OFF else lerpf(-11.0, 1.0, _revs), clampf(delta * 6.0, 0.0, 1.0))
	var slip := (push < -5.0 and _v > 1.5) or (state == Do.THROUGH and push > 3.0 and not _truck) or (state == Do.CHARGE and push > 3.5 and _t < 0.8 and not _truck)
	if slip and _tyres == null:
		_tyres = NoiseLoop.new()
		_tyres.kind = NoiseLoop.Kind.SQUEAL
		_tyres.pitch = 0.75 if _truck else 1.0
		_tyres.volume_db = -7.0
		car.add_child(_tyres)
	if _tyres != null:
		_tyres.target = 1.0 if slip else 0.0
	var back := state == Do.BACK
	if back and _lamp == null:
		var white := ToonMat.make(Color(1, 1, 1), 0.0, 0.4, Color(0.9, 0.9, 0.9))
		_lamp = Build.box(Vector3(car.half_width * 0.9, 0.09, 0.05), white, Vector3(0, 0.55, car.body_half + 0.09), Vector3.ZERO, "ReverseLamp")
		_lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		car.add_child(_lamp)
	if _lamp != null:
		_lamp.visible = back
