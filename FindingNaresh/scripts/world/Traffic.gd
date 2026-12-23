class_name Traffic
extends Node

## All the ordinary traffic, from one table (`LevelLayout.TRAFFIC`): how many
## cars patrol which stretch of which road. Thinning out towards J2 and none
## after it is that table, not code (design/WAY_OUT.md, "Traffic and mood").
## `density` (0..1, the mood curve) takes cars off each stretch: with n cars,
## only the first round(n * density) drive, the rest are put away.

var turnings := {}               ## name -> Turning
var station := Vector3.INF
var visiting := false            ## the van stands at the station: no cars buzzing past
var last_out := 0.0              ## s since a car last came out beside it
var called: TrafficCar           ## the one about to come past as the van pulls off
var _call_t := 0.0
var _met := false                ## one such car a visit
var entries: Array = []          ## {"car": TrafficCar, "n": int, "k": int}
var density := 1.0:
	set(v):
		density = clampf(v, 0.0, 1.0)
		_apply()


## Table rows: [road, first sample, last sample (negative = that many from
## the road's end), cars, optional node name pattern with one %d, optional
## temper (0 ordinary, 1 slow tractor or loaded truck, 2 fast), optional number
## the names start from].
static func build(world: Node3D, network: RoadNetwork, table: Array, b = null) -> Traffic:
	var t := Traffic.new()
	t.name = "Traffic"
	world.add_child(t)
	if b != null:
		t.station = b.TOWN_FUEL
		for k in b.TURNINGS:
			t.turnings[k] = Turning.open(b, k)
	for ri in table.size():
		var row: Array = table[ri]
		var r: Route = network.by_name.get(String(row[0]))
		if r == null:
			continue
		var from_t: Turning = t.turnings.get(row[1]) if row[1] is String else null
		var to_t: Turning = t.turnings.get(row[2]) if row[2] is String else null
		var a: int = from_t.i if from_t != null else row[1]
		var z: int = to_t.i if to_t != null else (row[2] if int(row[2]) > 0 else r.point_count() - 2 + int(row[2]))
		var n: int = row[3]
		var temper: int = row[5] if row.size() > 5 else 0
		var from: int = row[6] if row.size() > 6 else 0
		for k in n:
			var car := TrafficCar.new()
			car.name = (String(row[4]) % (from + k)) if row.size() > 4 else "Car_%s_%d_%d" % [row[0], a, k]
			# spread along the stretch (each row a little further), alternate directions
			var part := fposmod((float(k) + 0.5) / float(n) + 0.13 * float(ri), 1.0)
			car.configure(r, a, z, a + int(float(z - a) * clampf(part, 0.05, 0.95)), 1 if (k + ri) % 2 == 0 else -1)
			car.ends = [from_t, to_t]
			car.traffic = t
			car.look = t.entries.size()
			car.set_temper(temper)
			world.add_child(car)
			t.entries.append({"car": car, "n": n, "k": k})
	return t


## How many cars are out on `road_name` right now.
func count_on(road_name: String) -> int:
	var c := 0
	for e in entries:
		var car: TrafficCar = e["car"]
		if car.active and car.route != null and car.route.name == road_name:
			c += 1
	return c


func _apply() -> void:
	for e in entries:
		(e["car"] as TrafficCar).set_active(int(e["k"]) < roundi(float(e["n"]) * density))


# --- the station: quiet while the van stands there, somebody coming as it pulls off

const STATION_R := 30.0
## Point 12 (somebody comes past as the van pulls off): off until a test run has
## shown it arrive in time and hit (t_traffic_life has the check).
const PULL_OFF := false
const STATION_SIDE := {1: "town_west", -1: "town_east"}   ## way along the lane -> where a car would come from

func _physics_process(delta: float) -> void:
	last_out += delta
	if station == Vector3.INF:
		return
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van == null:
		return
	var off := Vector2(van.global_position.x - station.x, van.global_position.z - station.z).length()
	var v := van.linear_velocity.length()
	if off > STATION_R:
		visiting = false
		if off > 80.0:
			_met = false
			if called != null:
				called.creep = false
			if called != null and called.spur == TrafficCar.Spur.LEAVING:
				called.held = false
			called = null
		return
	var lane: Route = (turnings["town_west"] as Turning).road
	var n := lane.nearest(van.global_position.x, van.global_position.z)
	if int(n["index"]) < 0:
		return
	if v < 0.4 and float(n["dist"]) > 5.0:
		visiting = true
	if not PULL_OFF or not visiting or _met:
		return
	# somebody at a turning beside the station waits to set off too
	var way := 1 if -van.global_basis.z.dot(lane.forward(int(n["index"]))) > 0.35 else -1
	if v < 0.4 and called == null:
		for d in [way, -way]:
			var t: Turning = turnings[STATION_SIDE[d]]
			for c in t.parked:
				if c.active and c.spur == TrafficCar.Spur.AWAY and c.direction == d:
					called = c
					c.held = true
					c.rest = 0.0
					_call_t = 0.0
					return
	if van.driver == null or not van.engine_on:
		return
	# the engine runs: it comes slowly along the lane, and is there as the van pulls off
	_call_t += delta
	if called != null and called.held:
		called.held = false
		called.creep = true
	if called != null and v <= 0.7 and _call_t > 30.0:      # nobody pulls off: it doesn't wait for ever
		called.held = false
		called.creep = false
		called = null
		_met = true
	if called != null and v > 0.7:
		_met = true
		called.held = false
		called.creep = false
		called.hurry = true


## May a car come out of `t` now? Those beside the station keep it calm.
func may_leave(t: Turning, car: TrafficCar) -> bool:
	if not visiting or car == called:
		return true
	return last_out > 75.0 or not t.key in ["town_west", "town_east"]
