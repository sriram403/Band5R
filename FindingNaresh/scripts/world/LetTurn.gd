class_name LetTurn
extends RefCounted
## The van waits to turn right across the road and stands in the oncoming driver's way, nose to nose (List 16, 1). Before,
## he stopped 3 m in front of it and both waited for ever. Now, each after his own character:
##   passive, careful, careless   stop further back, tell it to go; too close already: back off after a moment
##   arrogant, pushy              drive right up to it, honk, and make room only after a few seconds
## Those behind him make room too (TrafficCar._jammed, 3). Nobody drives past on the side it turns to.
## `Plant.on("turn_locked")`: as before.

const AFTER := [0.8, 1.5, 2.5, 3.5, 4.5]    ## s nose to nose until he backs off, by Mind
const ROOM := 13.0               ## m he leaves for it to turn
const GIVES := 20.0              ## s he waits for it to go before he looks for a way past: squeezing by he scraped it
const ACROSS := 0.17             ## how far its nose points to the right of the road, without an indicator


## Does the van want to go right, off this road? Handbrake on or not: who waits there has pulled it.
static func turns(c: TrafficCar, van: Camper) -> bool:
	if Plant.on("turn_locked") or not is_instance_valid(van.driver) or van.linear_velocity.length() > 2.0:
		return false
	if van.indicator == 1 and not VanSignal.forgotten():
		return true
	var nose := VanSignal._flat(-van.global_basis.z)
	var f := c._heading if c._heading.dot(nose) > 0.0 else -c._heading
	return nose.dot(VanSignal._flat(f.cross(Vector3.UP))) > ACROSS


## ... across the lane of `c`, who comes towards it?
static func before(c: TrafficCar, van: Camper) -> bool:
	return VanSignal._flat(-van.global_basis.z).dot(c._heading) < -0.2 and turns(c, van)


## m `c` leaves in front of the van; `usual` when it is none of this.
static func room(c: TrafficCar, van: Camper, usual: float) -> float:
	if not before(c, van):
		return usual
	if c._lead == van and c.speed < 0.3 and c._wait_t > 0.4:
		if c.mind >= TrafficCar.Mind.ARROGANT:
			c.honk()
		elif VanSignal._me != null:
			if VanSignal._me.say(c, "let_in"):
				c.flash_t = 1.8
	return ROOM if c.mind < TrafficCar.Mind.ARROGANT or c.gave_turn else usual


# --- nobody stops across P2's drive

const MOUTH := Vector2(10.0, 4.0)     ## m of road kept free before and after the drive's middle: where the van swings in from
static var _mouth_road: Route
static var _mouth_i := -1.0


## The lane's sample at P2's drive, -1 on another road.
static func mouth(c: TrafficCar) -> float:
	if not NailStop._on_it(c):
		return -1.0
	if _mouth_road != c.route:
		_mouth_road = c.route
		var home := c.get_parent().get_node_or_null("P2Home") as Node3D
		_mouth_i = float(c.route.nearest(home.global_position.x, home.global_position.z)["index"]) if home != null else -1.0
	return _mouth_i


## In a queue it waits before the drive until all of it fits in beyond. The queue at the nails stood across it, the van waited
## for the queue, those behind the van for the van, those at the nails for them, and the queue for the nails (2026-12-31).
static func keep_clear(c: TrafficCar) -> void:
	var ahead := c._lead as TrafficCar
	if ahead == null or ahead.direction != c.direction or ahead.speed > 7.0 or c._over != 0 or (c.told() and c._waved > 0) or Plant.on("p2_mouth"):
		return
	var at := mouth(c)
	if at < 0.0:
		return
	var m := (at - c.progress) * float(c.direction) * Route.SAMPLE_SPACING - c.body_half      # its nose to the middle of the drive
	var stop := m - (MOUTH.x if c.direction > 0 else MOUTH.y)
	var out := m + (MOUTH.y if c.direction > 0 else MOUTH.x)
	if stop < -1.0 or stop > 60.0 or c._lead_gap - out > c.body_half * 2.0 + c._lead_room + 1.0 or c._lead_gap < stop:
		return
	if c.speed * c.speed / 9.0 > stop + 1.0:
		return                       # can't stop any more
	c._lead_gap = maxf(stop, 0.0) + 0.5
	c._lead_v = 0.0
	c._lead_room = 0.5
