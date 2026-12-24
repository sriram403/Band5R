class_name FenceEye
extends RefCounted

## No car drives through a fence, a barrier or a gate while somebody can see it (the user, 2026-12-24, List 6
## point 16). Cars are moved by code along the road, nothing stops them by itself. So a car that is in front
## of a player's camera feels ahead where it is going, about three times a second, one box; what stands there
## makes it brake, then steer round it or turn round. Nobody looks: no check at all.

const SEEN := 120.0               ## m from a camera
const EVERY := 3                  ## of the driver's ten looks a second
const PROBE := 5.0                ## m long: with EVERY this leaves no gap up to 60 km/h
const STAND_OFF := 1.5            ## m it stops short of the thing

static var blind := false         ## tests: the fault put back


## In front of a player's eyes, near enough to see it touch something.
static func watched(c: TrafficCar) -> bool:
	if blind:
		return false
	for n in c.get_tree().get_nodes_in_group("player"):
		var cam := (n as PlayerRig).cam
		if cam == null or not is_instance_valid(cam):
			continue
		var d := c._pos - cam.global_position
		if d.length_squared() < SEEN * SEEN and d.dot(-cam.global_transform.basis.z) > 0.0:
			return true
	return false


## Each look of the driver.
static func look(c: TrafficCar) -> void:
	c._fence_n += 1
	if c._fence_n % EVERY != 0:
		return
	if not c._pass.is_empty() or not watched(c):
		c._fence_at = INF
		return
	if is_finite(c._fence_at):
		if c.speed > 0.1 or not solid(c, c.progress + float(c.direction) * (c.body_half + 2.5) / Route.SAMPLE_SPACING, c.lane_offset + c._dodge).is_empty():
			if c.speed < 0.1:
				_round(c)
			return
		c._fence_at = INF
	var ahead := c.speed * c.speed / 10.0 + c.speed * 0.3 + STAND_OFF + c.body_half + PROBE * 0.5
	var at := c.progress + float(c.direction) * ahead / Route.SAMPLE_SPACING
	if at < float(c.first) or at > float(c.last):
		return
	var hit := solid(c, at, c.lane_offset + (c._goal if c._over < 3 else 0.0))
	if not hit.is_empty():
		c._fence_at = at - float(c.direction) * PROBE * 0.5 / Route.SAMPLE_SPACING
		c._fence_what = hit[0].name


## What stands `lat` m left of the road's middle at sample `at`: no vehicle, no person, not the ground.
static func solid(c: TrafficCar, at: float, lat: float) -> Array[Node3D]:
	var fr := c._frame(at)
	var p := (fr[0] as Vector3) + (fr[2] as Vector3) * lat + Vector3.UP * 1.1
	return c._hits(Transform3D(Basis.looking_at(fr[1], Vector3.UP), p), Vector3(c.half_width * 2.0, 1.0, PROBE), true).filter(
		func(n: Node3D) -> bool: return not (n is Camper or n is TrafficCar or n is PlayerRig))


## The speed that still stops it in time.
static func top(c: TrafficCar) -> float:
	if not is_finite(c._fence_at):
		return INF
	var m := (c._fence_at - c.progress) * float(c.direction) * Route.SAMPLE_SPACING - c.body_half - STAND_OFF
	return sqrt(maxf(0.0, 2.0 * 5.0 * m))


## Stands in front of it: round it if there is room, else back the way it came.
static func _round(c: TrafficCar) -> void:
	for lat: float in [2.4, 1.4, 0.4, 3.4, -0.6, -1.6, -2.4]:
		if absf(lat - c.lane_offset - c._dodge) < 0.4 or (lat < 1.0 and c._oncoming(110.0)):
			continue
		c._pass = {"from": c._dodge, "to": lat - c.lane_offset, "s": 0.0, "in": 4.0, "out": 12.0}
		var ok := true
		var at := 1.0
		while ok and at < 24.0:
			ok = c._pose_free(at)
			at += 2.0
		if ok:
			c._fence_at = INF
			return
		c._pass = {}
	c._shape_turn()
	for k in 7:
		if not c._turn_free(c._frame(c.progress), c._turn_len * float(k) / 6.0, true):
			return
	c._fence_at = INF
	c._start_turn()
