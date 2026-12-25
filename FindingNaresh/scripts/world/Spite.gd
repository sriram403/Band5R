class_name Spite
extends RefCounted
## A driver whose way is blocked out of spite, and one who has just hit somebody (the user, 2026-12-25: "the arrogant
## driver should behave in his own way compared to the patient driver ... then it should drive crazy and run away").
## One a car, made when first needed and kept: it remembers who did it to him. DriverMood drives, this says how angry
## he is, moves whoever he touches, and makes him run. Works for any TrafficCar, also one on a fixed line:
##   anger(car, player, delta) -> step   each tick somebody stands in his way; at ACTS he does something about it
##   shove(car, player) -> bool          each tick he moves at somebody: really pushes them along and aside
##   throw(car, player, speed)           knocks them over, to the side
##   did(car, "shove" / "knock" / "van") he has touched them: the kind say sorry, arrogant and pushy ones run
##   flees(car), pace(car), weave(car)   while he runs: how much faster, m to the side
##   busy(car)                           it is talking: other bubbles keep quiet

enum { CALM, TELLS, HONKS, RUDE, ACTS }

const M := TrafficCar.Mind
const ACTS_AT := [20.0, 15.0, 11.0, 9.0, 10.0]     ## s of standing there until he acts, by Mind
const GRUDGE_S := 240.0          ## s he remembers a player
const GRUDGE := 1.8              ## so much faster the next time
const FAST := 1.6                ## times his usual pace while he runs
const FASTEST := 31.0            ## m/s
const RUNS_S := 20.0             ## s at least
const SHOULDER := 0.42           ## m from the car's skin to a player's middle

const SETTLED := 0.6             ## s they must keep doing something else before he remarks on it
const JUMPS := 1.5               ## ... and hop about: a single jump is none of his business

var car: TrafficCar
var step := CALM
var fleeing := false
var top_seen := 0.0              ## m/s, the fastest it went while it ran (tests)
var _t := 0.0                    ## s of anger
var _at := -100000               ## physics tick somebody last stood in his way
var _talk_until := 0             ## physics tick
var _quiet := 0                  ## physics tick
var _stood := Vector3.ZERO       ## where they stood when he came
var _who: PlayerRig
var _own_way := false            ## he went round them or at them: nobody made way for him
var _grudges := {}              ## player index -> physics tick until which he remembers
var _aside := {}                 ## player index -> side they are pushed to (+1 right)
var _did := ""                   ## what they did when he last spoke of it (RoadTalk.doing_of)
var _sees := ""                  ## what they do now
var _sees_at := 0                ## ... since this physics tick
var _seen: PlayerRig             ## ... and who
var _hop_at := -100000           ## physics tick they were last seen going up
var _remark_from := 0            ## physics tick from which he may remark on a change
var _remarked := -100000         ## physics tick he last did
var _run_t := 0.0
var _look_t := 0.0
var _chased := false
var _cruise := 0.0
var _set := 0.0
var _tyres: NoiseLoop


static func of(c: TrafficCar) -> Spite:
	if c.spite == null:
		c.spite = Spite.new()
		c.spite.car = c
	return c.spite


static func _tick_of(secs: float) -> int:
	return int(secs * float(Engine.physics_ticks_per_second))


static func busy(c: TrafficCar) -> bool:
	return c.spite != null and (c.spite.fleeing or Engine.get_physics_frames() < c.spite._talk_until)


static func flees(c: TrafficCar) -> bool:
	return c.spite != null and c.spite.fleeing


## Times his usual speed.
static func pace(c: TrafficCar) -> float:
	return (FAST * (1.15 if c.spite._chased else 1.0)) if flees(c) else 1.0


## m to the left he swings while he runs; none with something close ahead.
static func weave(c: TrafficCar) -> float:
	if not flees(c) or c.speed < 6.0 or c._lead_gap < 14.0:
		return 0.0
	return sin(c.spite._run_t * 2.0) * 0.45


## Running, he takes no notice of somebody he only just clears.
static func ignores(c: TrafficCar, n: Node3D) -> bool:
	if not flees(c) or not n is PlayerRig:
		return false
	var d := n.global_position - c._pos
	return absf(d.dot(Vector3(-c._heading.z, 0, c._heading.x))) > c.half_width + BODY_AIR


const BODY_AIR := 0.34


func _say(words: String, secs := 3.5) -> void:
	CarBubble.say(car, words, secs)
	_talk_until = Engine.get_physics_frames() + _tick_of(secs + 0.5)


## `p` stands in his way, one more tick. How far he is: TELLS, HONKS, RUDE, ACTS.
static func anger(c: TrafficCar, p: PlayerRig, delta: float) -> int:
	var s := of(c)
	var now := Engine.get_physics_frames()
	var since := float(now - s._at) / float(Engine.physics_ticks_per_second)
	s._at = now
	if since > 1.0:                  # stepped aside for a moment: it only cools slowly
		s._t = maxf(0.0, s._t - since * 0.6)
		s.step = CALM
		s._stood = p.global_position
		s._who = p
		s._own_way = false
	if s.fleeing:
		s.step = ACTS
		return ACTS
	if now < s._quiet:               # he is still saying sorry
		return CALM
	var known := now < int(s._grudges.get(p.index, -1))
	s._t += delta * (GRUDGE if known else 1.0)
	s._talk_until = maxi(s._talk_until, now + _tick_of(1.0))
	var part := s._t / float(ACTS_AT[c.mind])
	var to := ACTS if part >= 1.0 else RUDE if part > 0.68 else HONKS if part > 0.35 else TELLS if s._t > 0.4 else CALM
	s._watch(p, now)
	if to > s.step:
		s.step = to
		match to:
			TELLS: s._complain(p, "again" if known else "tells")
			HONKS: s._complain(p, "honks")
			RUDE: s._complain(p, "rude")
			ACTS: s._grudges[p.index] = now + _tick_of(GRUDGE_S)
	return s.step


## What they do; doing something else for a moment, he remarks on it once.
func _watch(p: PlayerRig, now: int) -> void:
	var d := RoadTalk.doing_of(p)
	if d == "jumping around":
		_hop_at = now
	elif d == "" and now - _hop_at < _tick_of(1.0):      # between two hops
		d = "jumping around"
	if d != _sees:
		_sees = d
		_sees_at = now
	if p != _seen:                   # the other one stands there now: nothing has changed
		_seen = p
		_did = d
	if step < TELLS or step > RUDE or d == _did or now < _remark_from \
			or now - _sees_at < _tick_of(JUMPS if d == "jumping around" else SETTLED):
		return
	_did = d
	_remarked = now
	_remark_from = now + _tick_of(4.0)
	_say(BlockWords.change(car.mind, d), 3.0)


## The next step in his own words, about what he sees.
func _complain(p: PlayerRig, about: String) -> void:
	var now := Engine.get_physics_frames()
	if now - _remarked < _tick_of(1.5):      # he has only just said something: let it be read
		return
	if about in ["tells", "honks"] and _both(p) and randf() < 0.6:
		about = "two"
	var talk := RoadTalk.of(car)
	var words := BlockWords.line(car.mind, about, _sees, talk.weather_at(car._pos) if talk != null else "")
	if step == TELLS or (_sees != "" and words.containsn(_sees)):
		_did = _sees
	_remark_from = now + _tick_of(1.5)
	_say(words)


## The other player stands on the same side before him too.
func _both(p: PlayerRig) -> bool:
	var way := signf((p.global_position - car._pos).dot(car._heading))
	for q: PlayerRig in car.get_tree().get_nodes_in_group("player"):
		var d := q.global_position - car._pos
		var on := d.dot(car._heading) * way
		if q != p and q.seat == null and on > 0.0 and on < car.body_half + 6.0 and absf(d.y) < 2.0 \
				and absf(d.dot(Vector3(-car._heading.z, 0, car._heading.x))) < car.half_width + 0.5:
			return true
	return false


## s of anger so far (tests).
static func felt(c: TrafficCar) -> float:
	return c.spite._t if c.spite != null else 0.0


## He says what he is about to do.
static func tell(c: TrafficCar, words: String, secs := 3.5) -> void:
	of(c)._say(words, secs)


## He goes round them, or at them: no thanks after that.
static func own_way(c: TrafficCar) -> void:
	of(c)._own_way = true


## The way is free again, nobody was touched. Thanks only if they really stepped out of it (the user, 2026-12-25: one
## who had driven round them thanked them for making way).
static func at_last(c: TrafficCar) -> void:
	var s := c.spite
	if s == null or s.fleeing or s.step < HONKS:
		return
	s.step = CALM
	if not s._own_way and is_instance_valid(s._who) and s._who.global_position.distance_to(s._stood) > 0.7:
		s._say(BlockWords.at_last(c.mind), 2.5)


# --- touching people

## Which way somebody goes who stands before the bumper: to the side they are on, from the middle onto the verge.
func _side_for(p: PlayerRig, side: float) -> float:
	if absf(side) > 0.25 or not _aside.has(p.index):
		_aside[p.index] = signf(side) if absf(side) > 0.25 else -1.0
	return _aside[p.index]


## Call each tick he moves at `p`: they are pushed along by the bumper and slide off to one side, never into the car.
## True: he touches them now.
static func shove(c: TrafficCar, p: PlayerRig) -> bool:
	if p.seat != null:
		return false
	var f := Vector3(c._heading.x, 0, c._heading.z).normalized()
	var r := Vector3(-f.z, 0, f.x)
	var d := p.global_position - c._pos
	var on := d.dot(f)
	var side := d.dot(r)
	if d.y > 0.9 or d.y < -1.5 or absf(on) > c.body_half + SHOULDER or absf(side) > c.half_width + SHOULDER:
		return false
	var s := of(c)
	var way := s._side_for(p, side)
	var move := Vector3.ZERO
	if on > c.body_half - 0.6 and c._way > 0.0:
		move = f * (c.body_half + SHOULDER - on)
		if p.knocked_t <= 0.0:
			p.nudge(f * c.speed + r * way * 0.75)
	else:
		move = r * way * (c.half_width + SHOULDER - absf(side))
	var hit := p.move_and_collide(move.limit_length(0.14))
	if hit != null and hit.get_collider() != c and hit.get_normal().y < 0.5:
		s._aside[p.index] = -way         # a wall there: the other side
	return true


## Knocked over, and to the side, so that nobody lies before the wheels.
static func throw(c: TrafficCar, p: PlayerRig, speed: float) -> void:
	var f := c._heading
	var r := Vector3(-f.z, 0, f.x)
	var way := of(c)._side_for(p, (p.global_position - c._pos).dot(r))
	p.knock(f * (speed * 0.55 + 0.5) + r * way * 4.5 + Vector3.UP * (2.6 + speed * 0.15), c)


## He has touched somebody ("shove", "knock") or the players' van ("van").
static func did(c: TrafficCar, what: String) -> void:
	var s := of(c)
	if s.fleeing:
		return
	s._t = 0.0
	s.step = CALM
	if c.mind < M.ARROGANT:
		s._say(RoadWords.line(c.mind, "hit_van" if what == "van" else "hit_person"), 4.0)
		s._quiet = Engine.get_physics_frames() + _tick_of(6.0)
		return
	s._say(RoadWords.line(c.mind, "hit_van" if what == "van" else "hit_person"), 4.5)
	s.fleeing = true
	s._run_t = 0.0
	s._chased = false
	s._cruise = c.cruise
	s._set = c.cruise
	c._touch_t = minf(c._touch_t, 0.5)
	c._over_rest = 0.0
	print("[spite] %s runs after a %s" % [c.name, what])


# --- running

## One tick; TrafficCar calls it.
func tick(delta: float) -> void:
	if not fleeing:
		return
	_run_t += delta
	_look_t -= delta
	top_seen = maxf(top_seen, car.speed)
	if _look_t <= 0.0:
		_look_t = 0.5
		_chased = _somebody_behind()
		if car.spur == TrafficCar.Spur.AWAY or not car.active or _run_t > 90.0 \
				or (_run_t > RUNS_S and not car._anyone_within(90.0)):
			_calm()
			return
	if car.cruise != _set:               # somebody gave him another pace meanwhile
		_cruise = car.cruise
	_set = minf(_cruise * pace(car), FASTEST)
	car.cruise = _set
	if car.wreck == TrafficCar.Wreck.NONE and car._lead is Camper and car.speed < 0.5:
		car._wait_t = maxf(car._wait_t, 2.0)      # off round the van he bumped, no long wait
	var squeal := car.spur == TrafficCar.Spur.NONE and car.wreck == TrafficCar.Wreck.NONE and car.speed > 0.4 and _run_t < 3.0
	if squeal and _tyres == null and not car._far:
		_tyres = NoiseLoop.new()
		_tyres.kind = NoiseLoop.Kind.SQUEAL
		_tyres.pitch = 0.75 if car.body_half > 2.6 else 1.0
		_tyres.volume_db = -5.0
		car.add_child(_tyres)
	if _tyres != null:
		_tyres.target = 1.0 if squeal else 0.0


## Somebody he knocked over, or the van and its horn, right behind him.
func _somebody_behind() -> bool:
	for p: PlayerRig in car.get_tree().get_nodes_in_group("player"):
		if p.knocked_t > 0.0 and p.global_position.distance_to(car._pos) < 40.0:
			return true
	var van := car.get_tree().get_first_node_in_group("camper") as Camper
	if van == null or van.attack == null or van.attack.last_honk_ms < 0:
		return false
	return Time.get_ticks_msec() - int(van.attack.last_honk_ms) < 5000 and van.global_position.distance_to(car._pos) < 60.0 \
		and (van.global_position - car._pos).dot(car._heading) < 0.0


func _calm() -> void:
	fleeing = false
	if car.cruise == _set:
		car.cruise = _cruise
	if _tyres != null:
		_tyres.queue_free()
		_tyres = null
	print("[spite] %s calms down after %.0f s, up to %.1f m/s" % [car.name, _run_t, top_seen])
