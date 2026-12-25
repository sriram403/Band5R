class_name HeadOn
extends HornReply
## The players' van comes at him on his side of the road (the user, 2026-12-25: "they should be able to drive off from
## the road on the npc side, and certain npc would speed up even further to make us scared and crash into us, according
## to their characteristics"). Lives in the car's `reply` while it lasts; the lane driving asks it how fast, how far left.
##   calm, careful     off onto the grass in good time, slowly, back once the van is past
##   on his phone      the same, but he looks up late
##   arrogant          speeds up to frighten them, and loses his nerve at the last moment
##   pushy             speeds up and means it; only a van that gets out of his way (or stops) ends it

const M := TrafficCar.Mind
const SEES := [4.2, 4.4, 2.3, 4.2, 4.2]     ## s before they would meet that he does something, by Mind
const FLINCH := 1.25             ## s before: the arrogant one gives up
const OFF := [3.4, 3.0, 2.6, 2.2]           ## m to the left of his lane, the most there is room for
const GRASS := 6.0               ## m/s there
const FASTER := 1.35             ## times his usual speed
const LAST := 12.0               ## s, never longer

var bluffs := false              ## speeds up at them
var gave_up := false             ## ... and has lost his nerve
var off := 0.0                   ## m to the left he goes, 0: stays on the road
var _blared := false
var _done := false


## TrafficCar sees the van coming in his lane, `gap` m off, both together `closing` m/s.
static func meet(c: TrafficCar, gap: float, closing: float) -> void:
	if c.reply is HeadOn or c._over != 0 or c.wreck != TrafficCar.Wreck.NONE or c.jam_hold or c.speed < 2.0 or not c._pass.is_empty():
		return
	var van := c.get_tree().get_first_node_in_group("camper") as Camper
	if van == null or van.driver == null or van.linear_velocity.length() < 4.0 or gap / maxf(closing, 1.0) > float(SEES[c.mind]):
		return
	var h := HeadOn.new()
	h.car = c
	h.bluffs = c.mind >= M.ARROGANT
	c.reply = h
	print("[headon] %s, %s, %.0f m off, closing %.0f m/s" % [c.name, M.find_key(c.mind), gap, closing])


func _van() -> Camper:
	return car.get_tree().get_first_node_in_group("camper") as Camper


## [m between the bumpers, m/s closing, still in his lane]
func _how(van: Camper) -> Array:
	var gap := car._along_to(van) - car.body_half - TrafficCar.VAN_HALF
	return [gap, car.speed - van.linear_velocity.dot(car._heading), absf(car._side_of(van) - car.lane_offset) < 1.12 + car.half_width - 0.1]


func speed(target: float, delta: float) -> float:
	_t += delta
	var van := _van()
	if van == null or _t > LAST or car.wreck != TrafficCar.Wreck.NONE:
		car.reply = null
		return target
	var how := _how(van)
	var gap: float = how[0]
	var past := gap < -(car.body_half + TrafficCar.VAN_HALF) * 2.0
	if past or (not how[2] and gap > 0.0 and off <= 0.0) or (gap > 3.0 and van.linear_velocity.length() < 1.0):
		_end(past)
		return target
	if bluffs and not gave_up:
		if car.mind == M.ARROGANT and gap < float(how[1]) * FLINCH:
			gave_up = true
			_find_side()
		else:
			if not _blared:
				_blared = true
				car.blare(1.6)
			return maxf(car.cruise * FASTER, 11.0) if car._lead == null or car._lead is Camper else target
	if off <= 0.0 and not _done:
		_done = true
		_find_side()
	if off <= 0.0:
		return target                    # no room beside the road: he brakes, as before
	car._brake_rate = maxf(car._brake_rate, 6.0)
	# not slower than it takes to get over there: the wheels only turn a rolling car
	return GRASS if absf(car._dodge - off) < 0.8 else maxf(GRASS, minf(car.speed, 10.0))


func side(goal: float) -> float:
	return off if off > 0.0 else goal


## Off the road to his left, as far as it is free.
func _find_side() -> void:
	_done = true
	for a: float in OFF:
		var ok := true
		for m: float in [6.0, 12.0, 18.0, 24.0]:
			ok = ok and DriverMood.fits(car, car.progress + float(car.direction) * m / Route.SAMPLE_SPACING, car.lane_offset + a, 0.0, 0.2)
		if ok:
			off = a
			print("[headon] %s swerves %.1f m off his lane" % [car.name, a])
			return
	print("[headon] %s has no room to swerve" % car.name)


func _end(past: bool) -> void:
	car.reply = null
	if off > 0.0 and past:
		RoadTalk.happened(car, "swerved")
