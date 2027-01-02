class_name Traffic
extends Node

## All the ordinary traffic, from one table (`LevelLayout.TRAFFIC`): how many
## cars patrol which stretch of which road. Thinning out towards J2 and none
## after it is that table, not code (design/WAY_OUT.md, "Traffic and mood").
## `density` (0..1, the mood curve) takes cars off each stretch: with n cars,
## only the first round(n * density) drive, the rest are put away.

## Drivers by Temper (normal, slow, fast), dealt out in turn.
const MINDS := [
	[TrafficCar.Mind.CAREFUL, TrafficCar.Mind.PASSIVE, TrafficCar.Mind.ARROGANT, TrafficCar.Mind.CARELESS, TrafficCar.Mind.AGGRESSIVE],
	[TrafficCar.Mind.PASSIVE, TrafficCar.Mind.ARROGANT, TrafficCar.Mind.AGGRESSIVE, TrafficCar.Mind.CAREFUL],
	[TrafficCar.Mind.AGGRESSIVE, TrafficCar.Mind.CARELESS, TrafficCar.Mind.ARROGANT],
]

var turnings := {}               ## name -> Turning
var jam: JunctionJam             ## the knot at a side road that the players clear
var jams: Array[JunctionJam] = []  ## all that stand on the road; `jam` is the one nearest to the players
var events: KnotEvents           ## where and when junctions jam (not in the traffic yard)
var through: ThroughTraffic      ## on over the windmill junction, once that is open
var station := Vector3.INF
var foot: StationRoad            ## people on foot at the station's road
var visiting := false            ## the van stands at the station: fast ones come past, nobody turns off beside it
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
			if b.TURNINGS[k][0] == "home_lane":       # the one past the junction: ThroughTraffic
				t.turnings[k] = Turning.open(b, k)
		if b.network.by_name.has("valley_road"):      # not in the traffic yard
			t.through = ThroughTraffic.make(t, b)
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
			car.mind = MINDS[temper][car.look % MINDS[temper].size()]
			car.set_temper(temper)           # after the mind: it sets the pace
			world.add_child(car)
			t.entries.append({"car": car, "n": n, "k": k, "ends": car.ends, "first": a, "last": z})
	if StationRoad.ON and b != null and t.turnings.has("home"):
		t.foot = StationRoad.make(t)
	JunctionJam.open(t)
	if t.jam != null and b != null and b.TURNINGS.has("fields"):
		t.events = KnotEvents.make(t)
	t.add_child(CarTalk.new())
	t.add_child(RoadTalk.new())
	return t


## This knot and no other: the others go (the traffic yard, tests).
func use_jam(j: JunctionJam) -> void:
	for o: JunctionJam in jams.duplicate():
		if o != j:
			drop_jam(o)
	add_jam(j)
	focus(j)


## One more stands on the road.
func add_jam(j: JunctionJam) -> void:
	if not j in jams:
		jams.append(j)
	_rids.clear()


func drop_jam(j: JunctionJam) -> void:
	jams.erase(j)
	if j is KnotPuzzle:
		(j as KnotPuzzle).put_off()
	else:
		j.clear_away()
	_rids.clear()


## The hand signs and the talk are this one's.
func focus(j: JunctionJam) -> void:
	if jam == j:
		return
	if jam != null:
		jam.remove_from_group("jam")
	jam = j
	j.add_to_group("jam")


func _jam_near(i: int, samples: int) -> bool:
	return jams.any(func(j: JunctionJam) -> bool: return j.on and absi(j.turning.i - i) < samples)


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
		var car: TrafficCar = e["car"]
		var on := int(e["k"]) < roundi(float(e["n"]) * density)
		# switched off half way in or out of a side road it kept that locked for everybody
		if not on and car.active and car._at != null and car.spur != TrafficCar.Spur.AWAY:
			car.put_away(car._at, 2.0)
		car.set_active(on)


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
	HornReply.clear_people(van)
	_clock += delta
	_in_the_way(van, delta)
	_speeding(van, delta)
	if flow:
		_feed_t -= delta
		if _feed_t <= 0.0:
			_feed_t = FEED_EVERY
			_feed(van)
		if SURPRISE:
			_surprise(van, delta)
	_rush_over(van, delta)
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
	if _jam_near(t.i, 40) and jam is KnotPuzzle:      # nobody comes out right beside one, nor joins a long queue
		return false
	var to: Turning = car.ends[0] if t == car.ends[1] else car.ends[1]
	if _shut(t.i, to.i if to != null else t.i + (-1000 if t == car.ends[1] else 1000)) != null:
		return false
	if not visiting or car == called:
		return true
	return last_out > 40.0 or not t.key in ["town_west", "town_east"]


# --- a busy road round the players (the user, 2026-12-23: always somebody in view or about to come)

## The lane is 1.9 km long, too long for its few cars to fill. So a car that is far off and out of
## everybody's sight is moved on to where the players are heading, just as far off and out of sight.
## Nobody sees one go or come: `_hidden` asks for solid ground in between, whichever way they look.
const FEED_EVERY := 0.5
const AWAY_M := 250.0            ## m from everybody, at least, to come or go
const REACH_M := 660.0           ## m, the farthest it looks for a place
const STANDING_GAP := 9.0        ## s between two cars each way past somebody who stands
const ONCOMING_GAP := 8.0        ## s between two oncoming ones while you drive
const CALM := 1.2                ## times longer while the van stands at the station (5 until 2026-12-24: the user wants to have to take care there)
const STATION_GAP := 5.0         ## s between two cars each way while somebody walks about at the station (the user, 2026-12-30: busy)
const BEHIND_TRUCK := 7.0        ## m of air between a truck and the car hidden behind it

## Now and then a fast one comes while the driver looks the other way (the user's trick): looking left it
## is oncoming, looking right it comes up from behind. Out of sight at first, so the mirror or a look ahead shows it.
const SURPRISE := true
const SURPRISE_REST := Vector2(150.0, 270.0)     ## s until the next
const SURPRISE_AWAY := 150.0     ## m

var flow := true:                ## off: every car keeps to its own stretch of the table (tests)
	set(v):
		flow = v
		if not v:
			_to_table()
var last_surprise := 0           ## 1 it was oncoming, -1 from behind, 0 none yet
var surprise_car: TrafficCar
var _surprise_rest := 0.0
var _rushes := false             ## that one still hurries: until it is past
var _rush_t := 0.0
var _drive_t := 0.0              ## s driven so far
var _aside_t := 0.0              ## s the driver has looked to one side
var _aside := 0
var _clock := 0.0
var _feed_t := 0.0
var _turn_of := 0
var _due := {}                   ## which player and way -> when the next one is due
var _placed := {}                ## car -> when it was last moved
var _rids: Array[RID] = []


func _to_table() -> void:
	for e in entries:
		var car: TrafficCar = e["car"]
		car.ends = e["ends"]
		car.first = e["first"]
		car.last = e["last"]
		car._turn_at = -1.0
		var home: Turning = car.ends[0]
		if home == null:
			continue
		if (car.spur != TrafficCar.Spur.NONE and not car._at in car.ends) \
				or (car.spur == TrafficCar.Spur.NONE and (car.progress < float(car.first) or car.progress > float(car.last))):
			car.put_away(home, 2.0)


## Where people look from: both players and the van's mirrors.
func _eyes(van: Camper) -> Array[Vector3]:
	var out: Array[Vector3] = [van.global_position + Vector3.UP * 1.8]
	for n in get_tree().get_nodes_in_group("player"):
		var p := (n as Node3D).global_position + Vector3.UP * 1.6
		if p.distance_to(out[0]) > 5.0:
			out.append(p)
	return out


## At least `away` m off, and solid ground or a building between it and every eye.
func _hidden(p: Vector3, eyes: Array[Vector3], away: float) -> bool:
	for eye in eyes:
		if eye.distance_to(p) < away:
			return false
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if _rids.is_empty():
		_rids.append(van.get_rid())
		for c in TrafficCar._all:
			_rids.append(c.get_rid())
	var space := van.get_world_3d().direct_space_state
	for eye in eyes:
		var across := (p - eye).cross(Vector3.UP).normalized() * 1.6
		for o: Vector3 in [Vector3.UP * 3.0, across + Vector3.UP * 2.2, -across + Vector3.UP * 2.2, Vector3.UP * 0.9]:
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, p + o, 1, _rids)).is_empty():
				return false
	return true


## The people on the lane: [sample, m/s along the lane]. Both in the van count once.
func _people(van: Camper, lane: Route) -> Array:
	var out := []
	for eye in _eyes(van):
		var on_van := eye.distance_to(van.global_position) < 5.0
		if on_van and van.driver == null and out.is_empty() and _nobody_near(van):
			continue
		var n := lane.nearest(eye.x, eye.z)
		if int(n["index"]) < 0:
			continue
		var i := int(n["index"])
		if out.any(func(q: Array) -> bool: return absi(int(q[0]) - i) < 60):
			continue
		out.append([i, van.linear_velocity.dot(lane.forward(i)) if on_van else 0.0])
	return out


func _nobody_near(van: Camper) -> bool:
	for n in get_tree().get_nodes_in_group("player"):
		if (n as Node3D).global_position.distance_to(van.global_position) < 40.0:
			return false
	return true


func _feed(van: Camper) -> void:
	var lane: Route = (turnings["home"] as Turning).road
	var people := _people(van, lane)
	if people.is_empty() or density <= 0.0:
		return
	_relieve()
	_turn_of = (_turn_of + 1) % people.size()
	var at: int = people[_turn_of][0]
	var v: float = people[_turn_of][1]
	var eyes := _eyes(van)
	for d: int in [1, -1]:
		var key := "%d %d" % [_turn_of, d]
		if _clock < float(_due.get(key, 0.0)):
			continue
		var driving := absf(v) > 4.0
		var want := TrafficCar.Temper.NORMAL
		var side := -d                # which way along the lane from here it starts
		var station_busy := not driving and foot != null and foot.busy() and absi(at - foot.at) < 60
		var gap := ONCOMING_GAP if driving else STATION_GAP if station_busy else STANDING_GAP
		if driving and signf(v) == float(d):
			# somebody ahead to catch up with; with enough of those, a fast one from behind
			gap = 4.0
			if _ahead(at, d) < 3:
				side = d
				want = TrafficCar.Temper.SLOW if absf(v) < 14.0 or randf() < 0.6 else TrafficCar.Temper.NORMAL
			else:
				gap = 25.0
				want = TrafficCar.Temper.FAST
		else:
			# by the station more of them come through really fast (the user, 2026-12-24)
			var dice := randf()
			want = TrafficCar.Temper.SLOW if dice < (0.1 if visiting or station_busy else 0.22) else TrafficCar.Temper.FAST if dice < (0.7 if visiting or station_busy else 0.38) else TrafficCar.Temper.NORMAL
		var car := _spare(want, lane, people, eyes)
		var ok := false
		if car != null:
			ok = _bring(car, lane, at, side, d, eyes, AWAY_M)
			if not ok and side == -d:
				ok = _from_track(car, at, d)
		if ok and side == -d and car.temper == TrafficCar.Temper.SLOW and car.spur == TrafficCar.Spur.NONE:
			_tuck_in(car, lane, people, eyes)
		_due[key] = _clock + (gap * randf_range(0.6, 1.4) * (CALM if visiting and not station_busy else 1.0) / maxf(density, 0.2) if ok else 1.0)


func _ahead(at: int, d: int) -> int:
	var c := 0
	for e in entries:
		var car: TrafficCar = e["car"]
		var m := (car.progress - float(at)) * float(d) * Route.SAMPLE_SPACING
		if car.active and car.route == (turnings["home"] as Turning).road and car.direction == d and car.spur == TrafficCar.Spur.NONE and m > 0.0 and m < 480.0:
			c += 1
	return c


## The first knot on the lane from sample `a` to `b` with enough waiting at it already; null: free.
const QUEUE := 8

func _shut(a: int, b: int) -> JunctionJam:
	var best: JunctionJam
	for j in jams:
		if not (j is KnotPuzzle and j.on) or signi(a - j.turning.i) * signi(b - j.turning.i) >= 0 \
				or (best != null and absi(j.turning.i - a) > absi(best.turning.i - a)):
			continue
		var n := 0
		for e in entries:
			var c: TrafficCar = e["car"]
			n += 1 if c.active and c.route == j.turning.road and c.spur == TrafficCar.Spur.NONE and c.speed < 1.0 and absf(c.progress - float(j.turning.i)) < 120.0 else 0
		if n >= (2 if (j as KnotPuzzle).level == "first" else QUEUE):      # by P1's drive no long queue: they have never seen one
			best = j
	return best


## A car nobody will miss: away in a track, or far off, out of sight and not on its way here.
func _spare(want: int, lane: Route, people: Array, eyes: Array[Vector3]) -> TrafficCar:
	var best: TrafficCar
	var best_s := 0.0
	for e in entries:
		var car: TrafficCar = e["car"]
		if car.route != lane or not car.active or car == called or car == surprise_car and _clock - float(_placed.get(car, -99.0)) < 60.0:
			continue
		if car.wreck != TrafficCar.Wreck.NONE or car.nails != null or car.scold != null or car._turn >= 0.0 or _clock - float(_placed.get(car, -99.0)) < 12.0:
			continue
		var near := INF
		var coming := false
		for q: Array in people:
			var m := (float(q[0]) - car.progress) * Route.SAMPLE_SPACING
			near = minf(near, absf(m))
			coming = coming or (absf(m) < 700.0 and (car.cruise * float(car.direction) - float(q[1])) * signf(m) > 0.5)
		var s := near
		if car.spur == TrafficCar.Spur.AWAY:
			if car.visible or (near < 400.0 and car.rest > -3.0):
				continue
			s += 1000.0
		elif car.spur != TrafficCar.Spur.NONE or coming:
			continue
		if car.temper == want:
			s += 5000.0
		if s > best_s and (car.spur == TrafficCar.Spur.AWAY or _hidden(car._pos, eyes, AWAY_M)):
			best = car
			best_s = s
	return best


## Puts it on the lane, on the `side` of sample `at`, going `d`. False: no place out of sight.
func _bring(car: TrafficCar, lane: Route, at: int, side: int, d: int, eyes: Array[Vector3], away: float, sure := false) -> bool:
	var stretch := _stretch(at, d, sure)
	if stretch.is_empty():
		return false
	var m := away + randf() * 25.0
	while m < REACH_M:
		var i := at + side * int(m / Route.SAMPLE_SPACING)
		m += 28.0
		if NailStop.in_works(i) or (side == -d and NailStop.between(i, at)):    # it would never get here
			continue
		if _shut(i, at) != null:
			continue
		if (stretch[0] != null and i < (stretch[0] as Turning).i + 20) or (stretch[1] != null and i > (stretch[1] as Turning).i - 20):    # past its own end
			continue
		if _free(car, lane, i, d) and _hidden(lane.point(i), eyes, away):
			car.enter_lane(float(i), d, stretch[0], stretch[1])
			_placed[car] = _clock
			return true
	return false


## Room on the lane at sample `i` for one going `d`: no mouth, no other car, nothing standing there.
func _free(car: TrafficCar, lane: Route, i: int, d: int) -> bool:
	if i < 14 or i > lane.point_count() - 14:
		return false
	# nor past the end of its road: one put on the lane beyond the windmill stood at the wrong place
	if i > through.end().i - (60 if d > 0 else 14) or d < 0 and i < (turnings["home"] as Turning).i + 60:
		return false
	for k in turnings:
		if absi((turnings[k] as Turning).i - i) < 12:
			return false
	for c in TrafficCar._all:
		if c == car or c.route != lane or not c.active or c.off_road():
			continue
		var m := absf(c.progress - float(i)) * Route.SAMPLE_SPACING
		# not right behind a slower one, nor in front of a faster one; and nobody comes from nowhere
		# towards one that is overtaking: it looked, and the road was clear
		var behind := (c.progress - float(i)) * float(d) > 0.0
		var closing := car.cruise - c.speed if behind else c.speed - car.cruise
		if m < (maxf(32.0, closing * 5.0) if c.direction == d else 520.0 if c._over > 0 else 0.0):
			return false
	var f := lane.forward(i) * float(d)
	var p := lane.point(i) - lane.right(i) * float(d) * TrafficCar.LANE_OFFSET + Vector3.UP * 1.3
	return car._hits(Transform3D(Basis.looking_at(f, Vector3.UP), p), Vector3(2.4, 1.2, 9.0), true).is_empty()


## Between which turnings a car going `d` past sample `at` drives: most go on to the end, some turn off
## earlier. Empty: too many are waiting at the end already.
## `sure` (the fast one): with home's track full it turns off at any empty one on the way.
func _stretch(at: int, d: int, sure := false) -> Array:
	var home: Turning = turnings["home"]
	var mill := through.end()        # the windmill's; once the junction is open the one past it
	var to: Turning = mill if d > 0 else home
	if _bound(to) >= 2:
		if d < 0 or at > mill.i - 60 or not through.opened:      # closed: nobody goes on to turn round before the boom
			if sure and d < 0 and not Plant.on("fast_one_full"):
				for k: String in turnings:
					var t: Turning = turnings[k]
					if t != home and at - t.i > 40 and _bound(t) == 0:
						return [t, mill]
			return []
		to = null                     # on past the windmill
	if randf() < 0.3:
		for k: String in turnings:
			var t: Turning = turnings[k]
			var m := (t.i - at) * d
			if m > 40 and m < 200 and k != "mill" and _bound(t) == 0 and not (visiting and k.begins_with("town_")):
				to = t
				break
	# the lane is shut further on: they turn off before it, the road here stays busy
	var shut := _shut(at, to.i if to != null else at + d * 1000)
	if shut != null:
		var best := -1
		for k: String in turnings:
			var t: Turning = turnings[k]
			var m := (t.i - at) * d
			if t.road == shut.turning.road and m > 10 and m < absi(shut.turning.i - at) and m > best and _bound(t) < 3:
				best = m
				to = t
	return [home, to] if d > 0 else [to, mill]


## How many are at this turning's mouth, on its track or near and heading for it.
func _bound(t: Turning) -> int:
	var c := 1 if t.moving != null else 0
	for e in entries:
		var car: TrafficCar = e["car"]
		if car.active and car.route == t.road and car.spur == TrafficCar.Spur.NONE and car._mouth() == t and absf(car.progress - float(t.i)) < 130.0:
			c += 1
	return c


## No queue at a side track: whoever finds one ahead drives on.
func _relieve() -> void:
	for e in entries:
		var car: TrafficCar = e["car"]
		var t: Turning = car._mouth() if car.active and car.route == (turnings["home"] as Turning).road and car.spur == TrafficCar.Spur.NONE else null
		if t == null or t.key == "home" or t == through.end():
			continue
		var m := (float(t.i) - car.progress) * float(car.direction) * Route.SAMPLE_SPACING
		if m > 70.0 and m < 260.0 and _bound(t) >= 2:
			car.set_stretch(turnings["home"], through.end())


## No place out of sight on the lane: it comes out of the nearest side track instead.
func _from_track(car: TrafficCar, at: int, d: int) -> bool:
	var best: Turning
	for k: String in turnings:
		var t: Turning = turnings[k]
		var m := (at - t.i) * d
		if m < 30 or m > 330 or (t == through.end() and d > 0) or (visiting and k.begins_with("town_")) or t.moving != null or not t.parked.is_empty():
			continue
		if NailStop.between(t.i, at):
			continue
		if best == null or m < (at - best.i) * d:
			best = t
	var stretch := _stretch(at, d)
	if best == null or stretch.is_empty():
		return false
	stretch[0 if d > 0 else 1] = best
	car.set_stretch(stretch[0], stretch[1])
	car.put_away(best, 0.5)
	_placed[car] = _clock
	return true


## A car close behind a truck, where you don't see it until you are out.
func _tuck_in(truck: TrafficCar, lane: Route, people: Array, eyes: Array[Vector3]) -> void:
	if randf() > 0.6:
		return
	var car := _spare(TrafficCar.Temper.NORMAL, lane, people, eyes)
	if car == null or car.temper == TrafficCar.Temper.SLOW:
		return
	var at := truck.progress - float(truck.direction) * (truck.body_half + car.body_half + BEHIND_TRUCK) / Route.SAMPLE_SPACING
	if at < 14.0 or at > float(lane.point_count() - 14) or not _hidden(lane.point(int(at)), eyes, AWAY_M):
		return
	for c in TrafficCar._all:
		if c != car and c != truck and c.route == lane and c.active and not c.off_road() and c.direction == truck.direction \
				and absf(c.progress - at) * Route.SAMPLE_SPACING < 14.0:
			return
	car.enter_lane(at, truck.direction, truck.ends[0], truck.ends[1])
	car.speed = truck.speed
	_placed[car] = _clock


func _surprise(van: Camper, delta: float) -> void:
	_surprise_rest -= delta
	var v := van.linear_velocity.length()
	if van.driver == null or v < 7.0:
		_aside_t = 0.0
		return
	_drive_t += delta
	var yaw := van.driver._seat_yaw              # + is left
	var now := 0 if absf(yaw) < 0.45 else 1 if yaw > 0.0 else -1
	_aside_t = _aside_t + delta if now != 0 and now == _aside else 0.0
	_aside = now
	if _aside_t < 0.3 or _drive_t < 60.0 or _surprise_rest > 0.0 or now == last_surprise:
		return
	if Vector2(van.global_position.x - station.x, van.global_position.z - station.z).length() < 300.0:
		return
	_surprise_rest = 0.5                          # no place just now: look again soon
	var lane: Route = (turnings["home"] as Turning).road
	var n := lane.nearest(van.global_position.x, van.global_position.z)
	if int(n["index"]) < 0 or float(n["dist"]) > 6.0:
		return
	var i := int(n["index"])
	var along := van.linear_velocity.dot(lane.forward(i))
	if absf(along) < 6.0:
		return
	var way := 1 if along > 0.0 else -1
	var eyes := _eyes(van)
	var car := _spare(TrafficCar.Temper.FAST, lane, [[i, along]], eyes)
	if car == null or car.temper == TrafficCar.Temper.SLOW:
		return
	if not _bring(car, lane, i, way * now, -way * now, eyes, SURPRISE_AWAY, true):
		return
	car.cruise = 23.0 if now > 0 else 27.0
	surprise_car = car
	_rushes = true
	last_surprise = now
	_surprise_rest = randf_range(SURPRISE_REST.x, SURPRISE_REST.y)


const RUSH_ON := 120.0           ## m past the van until it drives at its own pace again
const RUSH_MOST := 90.0          ## s, if it never gets by

## It came by, or turned off: an ordinary car again. It kept its 97 km/h for the rest of the game.
func _rush_over(van: Camper, delta: float) -> void:
	_rush_t -= delta
	if not _rushes or _rush_t > 0.0 or Plant.on("rush_stays"):
		return
	_rush_t = 0.5
	var c := surprise_car
	if c == null or not is_instance_valid(c):
		_rushes = false
		return
	var n := c.route.nearest(van.global_position.x, van.global_position.z)
	var past := int(n["index"]) >= 0 and (c.progress - float(n["index"])) * float(c.direction) * Route.SAMPLE_SPACING > RUSH_ON
	if c.active and c.spur != TrafficCar.Spur.AWAY and not past and _clock - float(_placed.get(c, 0.0)) < RUSH_MOST:
		return
	_rushes = false
	c.set_temper(c.temper)


# --- the van left standing in the road (the user, 2026-12-24: it has a consequence)

const LEFT_AFTER := 10.0         ## s it stands there with nobody at the wheel until somebody comes
const LEFT_REST := Vector2(20.0, 40.0)   ## s until the next one, once the last is past
const PATIENCE := 12.0           ## s one honks before it goes round
const BUMP_AFTER := 8.0          ## s an arrogant one waits
const BUMP_ODDS := 0.25
const BUMP_SPEED := 4.2          ## m/s: scratches and a small part (VanDamage), no more

var held_by_van: TrafficCar      ## the one that came up behind it
var bumper := false              ## that one will not wait
var bump_dice := -1.0            ## tests: 0..1 instead of chance
var honks := 0
var _left_t := 0.0
var _left_rest := 0.0
var _behind_t := 0.0             ## s that one has stood there
var _sent_t := 0.0
var _honk_t := 0.0
var _bumping := false


func _in_the_way(van: Camper, delta: float) -> void:
	_left_rest -= delta
	var lane: Route = (turnings["home"] as Turning).road
	var n := lane.nearest(van.global_position.x, van.global_position.z)
	var i := int(n["index"])
	if _bumping:                     # the push itself moves the van
		_bump(van, delta)
		return
	if i < 14 or van.driver != null or van.linear_velocity.length() > 0.5 or float(n["dist"]) > Landscape.ROAD_HALF:
		_left_t = 0.0
		held_by_van = null
		return
	_left_t += delta
	if _left_t < LEFT_AFTER:
		return
	if held_by_van == null:
		if _left_rest <= 0.0 and not _jam_near(i, 150):
			_left_rest = 1.0
			_send_behind(van, lane, i)
		return
	var c := held_by_van
	_sent_t += delta
	var m := (float(i) - c.progress) * float(c.direction) * Route.SAMPLE_SPACING
	if c.wreck != TrafficCar.Wreck.NONE or not c.active or c.spur != TrafficCar.Spur.NONE or m < 0.0 or _sent_t > 90.0:
		held_by_van = null           # past it, or gone another way
		_left_rest = randf_range(LEFT_REST.x, LEFT_REST.y)
		return
	if c._lead != van or c.speed > 0.6 or m > 25.0 or not c._pass.is_empty():
		return
	_behind_t += delta
	if _behind_t < PATIENCE and not c.told():
		c._try_t = maxf(c._try_t, 0.5)       # it makes itself heard first, then looks for a way round
	_honk_t -= delta
	if _honk_t <= 0.0 and _behind_t > 1.0:
		var angry := clampf(_behind_t / PATIENCE, 0.0, 1.0)
		_honk_t = lerpf(3.5, 1.6, angry)
		honks += 1
		if angry < 0.5:
			c._toot_t = 0.0
			c.honk()
		else:
			c.blare(lerpf(0.5, 1.1, angry))
	if bumper and _behind_t > BUMP_AFTER and not c.told() and _may_bump(c, van, i):
		_bumping = true
		_behind_t = 0.0


## The next one up behind the van: somebody already on the way, or one from out of sight.
func _send_behind(van: Camper, lane: Route, i: int) -> void:
	var lat := (lane.point(i) - van.global_position).dot(lane.right(i))      # + is left of the middle
	var d := 1 if lat > 0.0 else -1
	if absf(lat) < 0.8:
		d = 1 if -van.global_basis.z.dot(lane.forward(i)) > 0.0 else -1
	var c: TrafficCar
	var near := 220.0
	for e in entries:
		var o: TrafficCar = e["car"]
		var m := (float(i) - o.progress) * float(d) * Route.SAMPLE_SPACING
		if o.active and o.route == lane and o.direction == d and o.spur == TrafficCar.Spur.NONE and o._turn < 0.0 \
				and o.wreck == TrafficCar.Wreck.NONE and o.nails == null and m > 8.0 and m < near:
			near = m
			c = o
	if c == null:
		var eyes := _eyes(van)
		c = _spare(TrafficCar.Temper.NORMAL, lane, [[i, 0.0]], eyes)
		if c == null or not (_bring(c, lane, i, -d, d, eyes, SURPRISE_AWAY, true) or _from_track(c, i, d)):
			return
	held_by_van = c
	_behind_t = 0.0
	_sent_t = 0.0
	_honk_t = 0.0
	bumper = (bump_dice if bump_dice >= 0.0 else randf()) < BUMP_ODDS and c.mass_kg < 2000.0
	if bumper and (c._pos.distance_to(van.global_position) > 250.0 or _hidden(c._pos, _eyes(van), 60.0)):
		c.mind = TrafficCar.Mind.ARROGANT
	print("[traffic] the van is left in the road: %s comes up behind, %.0f m off%s" % [c.name, c._pos.distance_to(van.global_position), ", an arrogant one" if bumper else ""])


## Not where the story stops them on the road, and never with anybody in between.
func _may_bump(c: TrafficCar, van: Camper, i: int) -> bool:
	if NailStop.in_works(i) or i > (turnings["mill"] as Turning).i - 60 or _jam_near(i, 150):
		return false
	if c._lead_gap < 1.8 and not c._clear_behind():
		return false
	for n in get_tree().get_nodes_in_group("player"):
		var p := (n as Node3D).global_position
		var q := Geometry3D.get_closest_point_to_segment(p, c._pos, van.global_position)
		if p.distance_to(q) < 3.0:
			return false
	return true


## Foot down into the back of it. TrafficCar._touch_van does the crash and the damage.
func _bump(van: Camper, delta: float) -> void:
	var c := held_by_van
	_behind_t += delta
	if c == null or c.wreck != TrafficCar.Wreck.NONE or c._touch_t > 0.0 or _behind_t > 5.0 or van.driver != null \
			or not _may_bump(c, van, int(c.progress)):
		_bumping = false
		held_by_van = null
		_left_rest = randf_range(LEFT_REST.x, LEFT_REST.y)
		return
	c._lead_t = 0.0                  # its driver does not brake for what it sees
	c._pass = {}
	c._wait_t = 0.0
	c.waiting = false
	c.speed = minf(c.speed + 5.0 * delta, BUMP_SPEED)


# --- the van far over the limit: the others drive like that too (the user, 2026-12-24)

const WILD_FROM := 62.0 / 3.6    ## m/s: 1.5 times the board's 40 as the dial reads it (km/h); the van does 79 at most
const WILD_AFTER := 3.0          ## s of it
const WILD_FOR := 40.0           ## s it lasts once the van has slowed down
const WILD_PART := 0.6           ## of the cars, at most

var wild := 0.0                  ## s still to go
var _fast_t := 0.0
var _minds_t := 0.0
var _own_mind := {}              ## car -> the driver it had


func _speeding(van: Camper, delta: float) -> void:
	var over := van.linear_velocity.length() > WILD_FROM
	_fast_t = _fast_t + delta if over else maxf(0.0, _fast_t - delta)
	wild = WILD_FOR if _fast_t > WILD_AFTER else maxf(0.0, wild - delta)
	_minds_t -= delta
	if _minds_t > 0.0 or (wild <= 0.0 and _own_mind.is_empty()):
		return
	_minds_t = 0.5
	var eyes := _eyes(van)
	if wild <= 0.0:
		for c: TrafficCar in _own_mind.keys():
			if _out_of_sight(c, eyes):
				_new_mind(c, _own_mind[c])
				_own_mind.erase(c)
		return
	var calm: Array[TrafficCar] = []
	var out := 0
	for e in entries:
		var c: TrafficCar = e["car"]
		if c.active:
			out += 1
			if not is_wild(c):
				calm.append(c)
	var more := int(float(out) * WILD_PART) - (out - calm.size())
	calm.sort_custom(func(a: TrafficCar, b: TrafficCar) -> bool:
		return a._pos.distance_squared_to(van.global_position) < b._pos.distance_squared_to(van.global_position))
	for c in calm:
		if more <= 0:
			return
		if _out_of_sight(c, eyes):
			_own_mind[c] = c.mind
			_new_mind(c, TrafficCar.Mind.AGGRESSIVE if more % 2 == 0 else TrafficCar.Mind.ARROGANT)
			more -= 1


static func is_wild(c: TrafficCar) -> bool:
	return c.mind == TrafficCar.Mind.ARROGANT or c.mind == TrafficCar.Mind.AGGRESSIVE


func _out_of_sight(c: TrafficCar, eyes: Array[Vector3]) -> bool:
	return c.spur == TrafficCar.Spur.AWAY and not c.visible or _hidden(c._pos, eyes, 60.0)


func _new_mind(c: TrafficCar, m: int) -> void:
	c.mind = m as TrafficCar.Mind
	c.set_temper(c.temper)           # the pace that goes with it
