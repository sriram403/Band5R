class_name HornReply
extends RefCounted

## What a driver does when the van honks at them (the user, 2026-12-24, List 6 point 6): people make way, but not
## everybody respects a horn. One of these lives in a car for a few seconds; the lane driving asks it how fast and
## how far to the left. People on foot step out of the van's way too.

enum Do { NOTHING, ASIDE, DAWDLE, HONK, BRAKE_TEST }

const HEARS := 60.0              ## m
const HEEDS := [0.95, 0.85, 0.55, 0.0, 0.0]    ## by Mind: how often one makes way
const EDGE := 1.3                ## m further left than the lane

static var luck := -1.0          ## tests: the dice always fall like this (below 0: real dice)
static var _people_ms := -100000

var car: TrafficCar
var what := Do.NOTHING
var _wait := 0.4                 ## s until they react
var _t := 0.0
var _long := 6.0
var _aside := 0.0
var _top := INF
var _honked := false


static func _dice() -> float:
	return luck if luck >= 0.0 else randf()


## Ten times a second for a car near the van: did it just honk, at this car?
static func listen(c: TrafficCar) -> void:
	var van := c.get_tree().get_first_node_in_group("camper") as Camper
	if van == null or van.attack == null or van.attack.last_honk_ms < 0:
		return
	var ms: int = van.attack.last_honk_ms
	var fresh := ms - c._heard_ms > 900      # a long press is one honk
	c._heard_ms = ms
	if c.reply is HeadOn or not fresh or Time.get_ticks_msec() - ms > 400 or c.wreck != TrafficCar.Wreck.NONE or c.spur != TrafficCar.Spur.NONE:
		return
	var to := c._pos - van.global_position
	to.y = 0.0
	var nose := -van.global_basis.z
	if to.length() > HEARS or to.normalized().dot(nose) < 0.6 or c._van_sample(van) < 0:
		return
	var deaf := absi(hash(String(c.name) + "ears")) % 5 == 0        # some hardly ever listen
	var heeds := _dice() < float(HEEDS[c.mind]) * (0.35 if deaf else 1.0)
	var behind := c._along_to(van) < 0.0 and nose.dot(c._heading) > 0.5
	if c.mind == TrafficCar.Mind.AGGRESSIVE:
		c.reply = HornReply.new()
		c.reply.car = c
		c.reply.what = Do.BRAKE_TEST if behind and _dice() < 0.5 and c.mood == null else Do.HONK
		c.reply._wait = randf_range(0.4, 0.9)
		c.reply._long = 1.6
		return
	if c.mind == TrafficCar.Mind.ARROGANT:
		if behind and c.mood == null and c.speed > 4.0 and _dice() < 0.4:
			c.reply = HornReply.new()
			c.reply.car = c
			c.reply.what = Do.DAWDLE
			c.reply._top = maxf(3.0, c.speed * 0.55)
			c.reply._long = 5.0
		return
	if not heeds:
		return
	if c.mood != null:
		c.mood.hurry_up()
		return
	if c.waiting:                    # stood behind something: gets on with it
		c._wait_t = maxf(c._wait_t, 3.1)
		c._try_t = 0.0
	c.reply = HornReply.new()
	c.reply.car = c
	c.reply.what = Do.ASIDE
	c.reply._aside = EDGE
	c.reply._top = 5.6                   # slow enough to be passed, however fast it likes to go
	if c.mind == TrafficCar.Mind.CARELESS:
		c.reply._wait = randf_range(1.0, 2.0)
		c.reply._aside = EDGE * 0.5
		c.reply._top = 8.5


## The speed it wants now, `target` without the horn.
func speed(target: float, delta: float) -> float:
	_t += delta
	var van := car.get_tree().get_first_node_in_group("camper") as Camper
	if _t > _wait + _long or van == null:
		car.reply = null
		return target
	if _t < _wait:
		return target
	match what:
		Do.HONK, Do.BRAKE_TEST:
			if not _honked:
				_honked = true
				car.blare(0.9)
				# a dab at the brakes only while the van is well back and not closing in
				var gap := -car._along_to(van) - TrafficCar.VAN_HALF - car.body_half
				var v := van.linear_velocity.dot(car._heading)
				if what == Do.BRAKE_TEST and gap > 8.0 + v * 0.9 and v < car.speed + 1.0:
					_top = maxf(car.speed - 3.0, 3.0)
			if _top != INF and _t < _wait + 0.8:
				car._brake_rate = maxf(car._brake_rate, 4.5)
				return minf(target, _top)
		Do.DAWDLE:
			return minf(target, _top)
		Do.ASIDE:
			if _t > _wait + 1.5 and car._along_to(van) > TrafficCar.VAN_HALF + car.body_half + 3.0 \
					and van.linear_velocity.dot(car._heading) > 0.0:
				car.reply = null             # the van is past
				return target
			return minf(target, _top)
	return target


## Where in the lane it wants to be, `goal` without the horn (m to the left).
func side(goal: float) -> float:
	if what != Do.ASIDE or _t < _wait:
		return goal
	var a := _aside
	while a > 0.3:
		var ok := true
		for m: float in [3.0, 8.0, 14.0]:
			ok = ok and DriverMood.fits(car, car.progress + float(car.direction) * m / Route.SAMPLE_SPACING, car.lane_offset + a, 0.0, 0.2)
		if ok:
			return a
		a -= 0.4
	return goal


# --- on foot

## Naresh, and anybody else standing in the road, steps out of the honking van's way.
static func clear_people(van: Camper) -> void:
	if van.attack == null or van.attack.last_honk_ms < 0:
		return
	var ms: int = van.attack.last_honk_ms
	if ms - _people_ms < 1500 and ms >= _people_ms:
		return
	_people_ms = ms
	if Time.get_ticks_msec() - ms > 400:
		return
	for g: String in ["naresh", "road_person"]:
		for n: Node3D in van.get_tree().get_nodes_in_group(g):
			var at := van.to_local(n.global_position)
			if at.z > -2.5 or at.z < -HEARS or absf(at.x) > 2.0 or absf(at.y) > 6.0:
				continue
			var spot := n.global_position + van.global_basis.x * ((3.0 if at.x >= 0.0 else -3.0) - at.x)
			_step_aside(n, spot)


static func _step_aside(n: Node3D, spot: Vector3) -> void:
	if n is Naresh:
		var who := n as Naresh
		if not who.state in [Naresh.State.IDLE, Naresh.State.FOLLOW, Naresh.State.WAIT]:
			return
		var lead := who.leader
		who.go_quietly(spot, true)
		if lead != null:
			who.get_tree().create_timer(4.0).timeout.connect(func() -> void:
				if is_instance_valid(who) and is_instance_valid(lead) and who.leader == null and who.state in [Naresh.State.WAIT, Naresh.State.GO]:
					who.follow_quietly(lead))
	elif n.has_method("step_aside"):
		n.call("step_aside", spot)
	else:
		spot.y = n.global_position.y
		n.create_tween().tween_property(n, "global_position", spot, 1.1)
