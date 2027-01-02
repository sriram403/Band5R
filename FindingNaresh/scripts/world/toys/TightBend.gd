extends Node3D
## A timber lorry stuck in a hairpin (design/ROUND_TRAFFIC_2027-01-02.md, "bend").
## One guides it with the wave card's signs (cab or tail), the other makes room: pulls out snow poles, digs or kicks the
## bank away, rolls the parked car off, shoves the tail. Two ways round, or a mix: tight (the bank inside has to go) or
## wide (the poles and the parked car outside have to go).
## Nothing is counted: the cab drives like a cab, the trailer's axle follows its hitch, and before every step cab, bed and
## logs are held against the real shapes that stand there. Seen from above: x and z of this node, the bend's middle at
## the origin; he comes along z = R towards +x, turns left and leaves along z = -R.

const R := 8.0                    ## m, the road's middle
const ROAD := 4.0                 ## m, half its width
const WHEELBASE := 4.0
const NOSE := 5.0                 ## m from the cab's rear axle to its bumper
const LOG_FORE := 1.0             ## m the logs reach before the hitch
const LOG_WIDE := 2.5
const BED_WIDE := 2.1
const LOCK := 0.66                ## rad, the most the wheels turn
const SEES := 4.5                 ## m along the line he steers for
const PACE := 1.3                 ## m/s, creeping
const SIDE := 0.9                 ## m further over for one sign
const MOST := 2.7                 ## m out of the middle, at most
const LANE := -2.0                ## where he drives when nothing is wrong
const COMES_FROM := -34.0         ## m along the road where he was still straight
## What each level has. `axle`: m from the hitch to the trailer's axle, `aft`: m the logs reach behind the hitch, `sign`: m
## he goes for one sign, `spin`: how small his spinning wheels can make a heap, `eyes`: he goes on only while somebody
## walks where he sees him before the bumper, `heaps`: [degrees round the bend, m from its middle, size], `poles` and `parked`: the same without
## a size, `rock`: m, `gap`: m the cars keep behind him, `aside`: m one of them backs when only he asks.
## Easy: a short one, one heap, and the snowman too near the road. Medium: clear the inside or the outside, and the line that
## goes with it. Hard: one side cleared is never enough: stop him in the bend and push the tail over together, or do the
## work on both sides; and the cars stand so close behind that there is hardly any way back.
const LEVELS := [
	{"axle": 4.6, "aft": 7.0, "sign": 9.0, "rock": 1.5, "gap": 5.0, "aside": 6.0, "behind": 1, "man": 5.7, "spin": 0.6, "eyes": false,
		"heaps": [[62.0, 7.2, 2.3]], "poles": [], "parked": []},
	{"axle": 7.5, "aft": 11.0, "sign": 4.5, "rock": 1.65, "gap": 4.2, "aside": 6.0, "behind": 2, "man": 4.55, "spin": 0.0, "eyes": true,
		"heaps": [[28.0, 3.75, 1.05], [48.0, 3.87, 1.25], [68.0, 3.65, 1.15], [88.0, 3.85, 1.3], [108.0, 3.8, 1.1], [128.0, 3.7, 1.2]],
		"poles": [[22.0, 11.1], [44.0, 11.0], [112.0, 11.1], [136.0, 11.0]], "parked": [78.0, 11.8]},
	{"axle": 9.6, "aft": 13.2, "sign": 4.5, "rock": 2.9, "gap": 1.8, "aside": 2.5, "behind": 3, "man": 4.55, "spin": 0.0, "eyes": false,
		"heaps": [[40.0, 4.3, 1.15], [70.0, 4.4, 1.3], [100.0, 4.3, 1.2], [130.0, 4.4, 1.1]],
		"poles": [[22.0, 11.1], [44.0, 11.0], [112.0, 11.1], [136.0, 11.0]], "parked": [78.0, 11.8]},
]
const SNOW := Color(0.97, 0.97, 0.98)
const INK := Color(0.08, 0.08, 0.09)
const RED := Color(0.85, 0.05, 0.05)

enum { WAITS, ROLLS, GONE }

var level := 1
var has: Dictionary = LEVELS[1]
var axle_m: float
var aft: float
var state := WAITS
var cab: Cab
var tail: Tail
var queue: Array[Waiter] = []
var heaps: Array[Heap] = []
var poles: Array[Pole] = []
var parked: Parked
var shovel: SnowShovel
var toys := {}                    ## "head", "post", "sign" -> node
var swept: Array[String] = []     ## what the logs took along, in order
var gift: Carryable
var ready_now := false
# the cab and trailer, from above
var at := Vector2.ZERO            ## the cab's rear axle, where the trailer hangs
var way := Vector2.RIGHT          ## where the cab points
var pull := Vector2.RIGHT         ## from the trailer's axle to the hitch
var along := 0.0                  ## m along the road's middle, 0 where the bend begins
var off := LANE                   ## m out of the middle he drives now (+ outside)
var off_goal := LANE
var steer := 0.0
var track: Array = []             ## every step he came by: backing up is the same way back
var order := 0                    ## 1 on, -1 back
var left_m := 0.0
var against: Node3D               ## what he stands against
var _with := ""                   ## and with which part: "cab", "bed", "logs"
var owner_: RoadPerson            ## whose car it was
var _owner_t := 0.0
var _stuck_way := 1               ## the order that brought him against it
var signs := 0
var scratches := 0
var shoved := 0.0                 ## m the tail was pushed by hand (tests)
var last_words := ""
var _push := {}                   ## who shoves the tail this tick -> side
var _hauled := 0.0                ## s since hands last moved the tail, counting down
var _blocked_t := 0.0
var _chat_t := 8.0
var _after := 0.0
var _later := 0
var _told := 0.0
var _yes := true
var _shapes := {}
var _nod := 0.0


# --- the road, from above ------------------------------------------------------

static func spot_on(s: float, out: float) -> Vector2:
	if s < 0.0:
		return Vector2(s, R + out)
	var a := s / R
	if a < PI:
		return Vector2(sin(a), cos(a)) * (R + out)
	return Vector2(-(s - PI * R), -(R + out))


static func round_at(deg: float, r: float) -> Vector2:
	return Vector2(sin(deg_to_rad(deg)), cos(deg_to_rad(deg))) * r


static func _left(h: Vector2) -> Vector2:
	return Vector2(h.y, -h.x)


func world(p: Vector2, up := 0.0) -> Vector3:
	var w := to_global(Vector3(p.x, 0, p.y))
	w.y = Landscape.ground(w.x, w.z) + up
	return w


func facing(h: Vector2) -> Basis:
	return global_basis * Basis.looking_at(Vector3(h.x, 0, h.y), Vector3.UP)


## A line for the others to drive, points 0.5 m apart: `out` m from the middle, `bend` m in the bend itself.
func lane_line(out: float, bend: float, back: bool) -> PackedVector3Array:
	var fine: Array[Vector2] = []
	var s := -105.0
	while s < PI * R + 105.0:
		fine.append(spot_on(s, lerpf(out, bend, smoothstep(-10.0, 0.0, s) * (1.0 - smoothstep(PI * R, PI * R + 10.0, s)))))
		s += 0.1
	if back:
		fine.reverse()
	var l := PackedVector3Array()
	var gone := 0.0
	for k in fine.size() - 1:
		if gone <= 0.0:
			l.append(world(fine[k], 0.05))
			gone += Turning.STEP
		gone -= fine[k].distance_to(fine[k + 1])
	return l


# --- the small map -------------------------------------------------------------

## Builds the whole small map: ground, road, cars, van and both players' places.
static func gym(b: GymBuilder) -> Node3D:
	Landscape.height_fn = func(_x: float, _z: float) -> float: return 0.0
	Landscape.EXTENT = 1200.0
	Landscape.setup(null, null, [], [])
	b.network = RoadNetwork.new()
	var pts := [Vector2(-170, R), Vector2(-90, R), Vector2(-40, R), Vector2(-12, R)]
	for k in 19:
		pts.append(round_at(k * 10.0, R))
	pts.append_array([Vector2(-12, -R), Vector2(-40, -R), Vector2(-90, -R), Vector2(-170, -R)])
	b.route = b._road("home_lane", pts, NAN, NAN)
	b.river = Route.new(PackedVector2Array([Vector2(-420, -520), Vector2(-300, -400), Vector2(-180, -330)]), false, Landscape.base_height, NAN, NAN, 40)
	b.river.make_monotonic_descending()
	Landscape.setup(b.network, b.river, [], [])
	Landscape.set_pads([])
	b.world = Node3D.new()
	b.world.name = "World"
	b.world.add_to_group("world_root")
	b.world.add_child(b._environment())
	b.world.add_child(b._sun())
	b.world.add_child(Landscape.build_terrain())
	var field := ToonMat.make(Color(0.74, 0.75, 0.77), 0.0)          # all of it under snow
	for tile: MeshInstance3D in b.world.get_node("Terrain/TerrainMesh").get_children():
		tile.material_override = field
	var road := Landscape.build_road(b.route, 0.0)
	for side: Node in road.find_children("Shoulder*", "MeshInstance3D", true, false):
		(side as MeshInstance3D).material_override = ToonMat.make(Color(0.66, 0.67, 0.70), 0.0)
	b.world.add_child(road)
	b.world.add_child(Landscape.build_river())
	b._world_edge()
	var brow := SnowballBrow.new()        # the flakes that fly
	brow.name = "SnowballBrow"
	brow.bare = true
	b.world.add_child(brow)
	build(b.world, Transform3D.IDENTITY, b.level())
	# your van came the other way and stands behind the first car there
	b.camper_spawn = Transform3D(Basis.looking_at(Vector3.RIGHT, Vector3.UP), Vector3(-35, 0.8, -R - 2.4))
	b.poi["camper_spawn"] = b.camper_spawn.origin
	b.player_spawns.append(Transform3D(Basis.looking_at(Vector3(1, 0, 0.1), Vector3.UP), Vector3(-15, 0.25, -4.6)))
	b.player_spawns.append(Transform3D(Basis.looking_at(Vector3(1, 0, 0.3), Vector3.UP), Vector3(-17, 0.25, -3.2)))
	return b.world


## The part itself, at any level hairpin of this size.
static func build(parent: Node3D, where: Transform3D, level_ := 1) -> Node3D:
	var t := new()
	t.level = level_
	t.has = LEVELS[level_]
	t.name = "TightBend"
	t.transform = where
	parent.add_child(t)
	return t


func _ready() -> void:
	process_physics_priority = 5
	axle_m = has["axle"]
	aft = has["aft"]
	_scenery()
	for row: Array in has["heaps"]:
		var h := Heap.new()
		h.bend = self
		h.big = row[2]
		heaps.append(h)
		add_child(h)
		h.global_position = world(round_at(row[0], row[1]))
	for row: Array in has["poles"]:
		var k := poles.size()
		var p := Pole.new()
		poles.append(p)
		add_child(p)
		p.global_transform = Transform3D(Basis(Vector3(1, 0, [0.4, -0.7, 0.2, 1.1][k % 4]).normalized(), [0.05, -0.08, 0.04, 0.07][k % 4]), world(round_at(row[0], row[1]), 0.78))
	if not (has["parked"] as Array).is_empty():
		var deg: float = has["parked"][0]
		parked = Parked.new()
		parked.bend = self
		add_child(parked)
		# its nose a little off the road: rolled on it ends in the snow by the rail, rolled back it is in the way for good
		parked.axis = Vector2(cos(deg_to_rad(deg)), -sin(deg_to_rad(deg))).rotated(deg_to_rad(15.0))
		parked.global_transform = Transform3D(facing(parked.axis), world(round_at(deg, has["parked"][1]), 0.05))
	_toys()
	shovel = SnowShovel.new()
	shovel.freeze = true
	add_child(shovel)
	shovel.global_transform = Transform3D(global_basis * Basis.from_euler(Vector3(deg_to_rad(-78), 0.5, 0)), world(Vector2(-3.4, -3.3), 0.62))
	cab = Cab.new()
	cab.bend = self
	cab.name = "TimberLorry"
	tail = Tail.new()
	tail.bend = self
	tail.name = "TimberTail"
	for c: TrafficCar in [cab, tail]:
		c.mind = TrafficCar.Mind.PASSIVE
		add_child(c)
	if get_tree().get_first_node_in_group("jam") == null:
		var hands := Signs.new()
		hands.name = "Signs"
		hands.add_to_group("jam")
		hands.process_physics_priority = 20
		add_child(hands)
	for row: Array in [["estate", 3, TrafficCar.Mind.AGGRESSIVE, 1, false, 0.0], ["hatch", 0, TrafficCar.Mind.CAREFUL, 2, false, 9.0],
			["pickup", 2, TrafficCar.Mind.ARROGANT, 3, false, 18.0], ["van", 4, TrafficCar.Mind.PASSIVE, 0, true, 0.0]]:
		if int(row[3]) > int(has["behind"]):
			continue
		var w := Waiter.new()
		w.bend = self
		w.kind = row[0]
		w.paint_no = row[1]
		w.mind = row[2]
		w.name = "Waiting_" + String(row[0])
		add_child(w)
		w._line = lane_line(2.4 if row[4] else LANE, 2.4 if row[4] else -1.7, row[4])
		w.goes = lane_line(2.2, 0.7, true) if row[4] else w._line
		w._line_s = 105.0 - 20.0 if row[4] else 105.0 + COMES_FROM - aft - 9.0 - float(row[5])
		w.place()
		queue.append(w)
	_put()
	_come_in.call_deferred()


## He drives in the way he always does, until something real stops him.
func _come_in() -> void:
	for k in 4:
		await get_tree().physics_frame
	var st := get_tree().get_first_node_in_group("story") as Story
	if st != null:
		st.flags["headbutt"] = true
	along = COMES_FROM
	at = spot_on(along, LANE)
	way = Vector2.RIGHT
	pull = Vector2.RIGHT
	off = LANE
	track.clear()
	for k in 3000:
		off_goal = LANE if along < -9.0 else 0.4
		var was := _save()
		_roll(0.02)
		if not _hits().is_empty():
			_load(was)
			break
		track.append(was)
	off_goal = snappedf(off, 0.1)
	_put()
	for w in queue:
		if w.goes == w._line:             # those behind him; who comes towards him stopped further off
			w.settle()
	ready_now = true
	print("[bend] he sticks %.1f m into the bend, %.1f m out of its middle, against %s" % [along, off, _name(against) if against != null else "?"])
	_say("I'm stuck. I can't see my tail!", 5.0)


# --- driving -------------------------------------------------------------------

func _save() -> Array:
	return [at, way, pull, along, off, steer]


func _load(s: Array) -> void:
	at = s[0]
	way = s[1]
	pull = s[2]
	along = s[3]
	off = s[4]
	steer = s[5]


## One step on: the front wheels lead the cab, the trailer's axle only rolls where it points.
func _roll(m: float) -> void:
	var want := off_goal
	if along > PI * R + 1.0 or along < -14.0:
		want = LANE
	off = move_toward(off, want, m * 0.5)
	var to := (spot_on(along + SEES, off) - at).normalized()
	var turn := clampf(atan(2.0 * WHEELBASE * to.dot(_left(way)) / SEES), -LOCK, LOCK)
	steer = move_toward(steer, turn, m * 0.9)
	var a := m / WHEELBASE * tan(steer)
	var axle := at - pull * axle_m
	at += way.rotated(-a * 0.5) * m
	way = way.rotated(-a).normalized()
	_drag(axle)
	along = atan2(at.x, at.y) * R if at.x > 0.0 else at.x if at.y > 0.0 else PI * R - at.x


## The trailer's axle stays on its own line, its hitch goes with the cab.
func _drag(axle: Vector2) -> void:
	pull = (at - axle).normalized() if not Plant.on("bend_rigid") else (at - spot_on(along - axle_m, off)).normalized()


## Cab, bed and logs as boxes: [half sizes, place].
func _parts() -> Array:
	var c := at + way * (NOSE - 3.1)
	var bed := at - pull * (axle_m * 0.5 + 0.3)
	var logs := at - pull * ((aft - LOG_FORE) * 0.5)
	return [[Vector3(2.15, 2.1, 6.2), Transform3D(facing(way), world(c, 1.5)), "cab"],
		[Vector3(BED_WIDE, 0.7, axle_m + 0.9), Transform3D(facing(pull), world(bed, 0.72)), "bed"],
		[Vector3(LOG_WIDE, 1.4, aft + LOG_FORE), Transform3D(facing(pull), world(logs, 1.9)), "logs"]]


## Everything real that cab, bed or logs would stand in: [body, which part].
func _hits() -> Array:
	var out := []
	against = null
	if Plant.on("bend_ghost"):
		return out
	for part: Array in _parts():
		if not _shapes.has(part[2]):
			var b := BoxShape3D.new()
			b.size = part[0]
			_shapes[part[2]] = b
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = _shapes[part[2]]
		q.transform = part[1]
		q.collision_mask = 1 | 2 | 8 | Carryable.LAYER
		q.exclude = [cab.get_rid(), tail.get_rid()]
		for hit in get_world_3d().direct_space_state.intersect_shape(q, 24):
			var body := hit["collider"] as Node3D
			if body == null or out.any(func(o: Array) -> bool: return o[0] == body):
				continue
			var kind := PhysicsServer3D.shape_get_type(PhysicsServer3D.body_get_shape(hit["rid"], int(hit["shape"])))
			if kind == PhysicsServer3D.SHAPE_HEIGHTMAP or kind == PhysicsServer3D.SHAPE_CONCAVE_POLYGON:
				continue
			out.append([body, part[2]])
			against = body
	return out


## What of it stops him. Loose things and what the logs sweep off don't.
func _stops(hits: Array, going: Vector2) -> Node3D:
	var dir := (global_basis * Vector3(going.x, 0, going.y)).normalized()
	for h: Array in hits:
		var n := h[0] as Node3D
		if n.has_meta("swept"):
			(n.get_meta("swept") as Callable).call(dir, String(h[1]))
			continue
		if n is Carryable and not (n as Carryable).freeze:
			(n as Carryable).sleeping = false
			(n as Carryable).apply_central_impulse((dir * 1.5 + Vector3.UP) * (n as Carryable).mass)
			continue
		_with = h[1]
		return n
	return null


## One step of the order he has; false: something stops him.
func _step(m: float) -> bool:
	var was := _save()
	var going := way * float(order)
	var axle := at - pull * axle_m
	if order > 0:
		_roll(m)
	else:
		if track.is_empty():
			return false
		var t: Array = track[-1]
		at = t[0]
		way = t[1]
		along = t[3]
		off = t[4]
		steer = t[5]
		_drag(axle)
		if pull.dot(way) < 0.2:       # folded up: no further like this
			_load(was)
			return false
	var stop := _stops(_hits(), going)
	if stop != null and not _gets_away(stop, was):
		_load(was)
		against = stop
		return false
	against = null
	if order > 0:
		track.append(was)
	else:
		track.pop_back()
	return true


## It touched him already and this step leads away from it.
func _gets_away(n: Node3D, was: Array) -> bool:
	var now := _save()
	var box := JunctionJam.box_of(n) if n is TrafficCar or n is Camper else [Vector2(n.global_position.x, n.global_position.z), Vector2.RIGHT, 0.2, 0.2]
	var g := INF
	for p: Array in _parts():
		g = minf(g, JunctionJam.gap_of(_flat(p), box))
	_load(was)
	var h := INF
	for p: Array in _parts():
		h = minf(h, JunctionJam.gap_of(_flat(p), box))
	var touched := _hits().any(func(o: Array) -> bool: return o[0] == n)
	_load(now)
	return touched and g > h + 0.0005


func _flat(p: Array) -> Array:
	var x: Transform3D = p[1]
	return [Vector2(x.origin.x, x.origin.z), Vector2(-x.basis.z.x, -x.basis.z.z).normalized(), (p[0] as Vector3).z * 0.5, (p[0] as Vector3).x * 0.5]


func _put() -> void:
	cab.stand(Transform3D(facing(way), world(at + way * (NOSE - 3.1), 0.05)))
	tail.stand(Transform3D(facing(pull), world(at - pull * ((aft - LOG_FORE) * 0.5), 0.05)))
	cab._slope = steer / 0.6


func _physics_process(dt: float) -> void:
	if not ready_now:
		return
	_told = maxf(0.0, _told - dt)
	_shove(dt)
	match state:
		WAITS, ROLLS: _creep(dt)
		GONE: _leave(dt)
	cab.speed = (PACE * absf(float(order)) if state != GONE else cab.speed)
	tail.speed = cab.speed
	_talk(dt)
	_driver(dt)
	_owner(dt)


func _creep(dt: float) -> void:
	if order == 0:
		state = WAITS
		return
	state = ROLLS
	if order > 0 and not seen():
		order = 0
		_yes = false
		_say("Where did you go? I'm not driving blind!", 3.0)
		return
	var m := minf(PACE * dt, left_m)
	_hauled = maxf(0.0, _hauled - dt)
	if not _step(m):
		if _hauled > 0.0 and order > 0 and _with != "cab" and against != null:
			return                    # they are still pushing: he keeps the strain on and follows
		_stuck_now()
		return
	_blocked_t = 0.0
	left_m -= m
	_put()
	var axle := at - pull * axle_m
	if axle.y < 0.0 and axle.x < -5.0:
		_swings_free()
	elif left_m <= 0.001:
		order = 0
		Sfx.play3d("creak", cab.global_position, -4.0)
		if along > 1.0:
			_say(["More?", "And now?", "Well? Is it clear back there?", "Still got a tail?"][signs % 4], 2.5)


func _stuck_now() -> void:
	var back := order < 0
	_stuck_way = order
	order = 0
	_yes = false
	Sfx.play3d("hit_metal", against.global_position if against != null else cab.global_position, 0.0)
	print("[bend] stopped by %s, %.1f m in, %.1f m out" % [_name(against) if against != null else "nothing", along, off])
	if against == null:
		_say("She won't fold any further!" if track.size() > 5 else "No further back.", 3.0)
	elif against is PlayerRig:
		_say("Whoa! Somebody's right there!", 3.0)
	elif against is Camper:
		_say("Whose van is that? Shift it!", 3.0)
	elif against is Waiter:
		_say("Somebody's sitting on my tail!" if back else "He's right in my way!", 3.0)
		(against as Waiter).asked()
	elif against is Pole:
		_say("Something's scratching! Is that a pole?", 3.5)
	elif against is Heap:
		_say("Snow behind me!" if back else "I can't get through that snow!" if _with == "cab" else "Snow under the trailer. Dig it out!" if level < 2 else "Trailer's in the snow! Dig, or push my tail!", 3.5)
	elif against is Parked:
		_say("Who parks in a bend?", 3.5)
	else:
		_say("That's rock! Push my tail over!" if level == 2 else "That's rock. That won't move.", 3.5)


## Told to go on against the same thing once more: he does as he is told.
func _forces() -> bool:
	if against == null or not is_instance_valid(against) or order == 0:
		return true
	if order != _stuck_way and not Plant.on("bend_anyway"):       # away from it: it stays as it is
		against = null
		return true
	if against is Pole:
		scratches += 1
		Sfx.play3d("groan", against.global_position, 2.0)
		(against as Pole).snap((global_basis * Vector3(way.x, 0, way.y)) * float(order))
		cab.scratch(scratches)
		_say("That was my paint!", 3.0)
		against = null
	elif against is Heap:
		Sfx.play3d("squelch", against.global_position, 0.0)
		(against as Heap).dig(clampf((against as Heap).size - float(has["spin"]), 0.0, 0.16) if not Plant.on("bend_spin") else 0.16)
		_say("She's only spinning! Dig!", 2.5)
	elif against is Parked:
		Sfx.play3d("bang", against.global_position, 2.0)
		(against as Parked).bumped(0.5)
		_say("I never touched it.", 3.0)
	return true


# --- what the players do -------------------------------------------------------

## A hand sign, given at the cab or at the tail. `what` "on", "back", or a side as seen from above (+1 outside).
func told(what: String, side := 0.0) -> bool:
	if state == GONE or not ready_now:
		return false
	signs += 1
	_told = 2.0
	_yes = true
	if what == "side":
		var was := off_goal
		off_goal = clampf(off_goal + side * SIDE, -MOST, MOST)
		if is_equal_approx(was, off_goal):
			_yes = false
			_say("I'm on the lock already!", 2.5)
			return false
		print("[bend] told %s: %.1f m out of the middle" % ["wider" if side > 0.0 else "tighter", off_goal])
		_say("Wider. Right you are." if side > 0.0 else "Tighter. If you say so.", 2.5)
		return true
	var now := 1 if what == "on" else -1
	if now < 0 and track.size() < 5:
		_yes = false
		return false
	if now > 0 and not seen():
		_yes = false
		_say("I can't see the edge! One of you walk in front!", 3.5)
		return false
	if order != now:
		order = now
	left_m = has["sign"]
	_forces()
	if against == null:
		_say(["Coming!", "Off we go.", "On your word!"][signs % 3] if now > 0 else ["Back it is.", "Backing up!", "All the way back again?"][signs % 3], 2.0)
	print("[bend] told %s at %.1f m" % [what, along])
	return true


## Somebody on foot before the bumper, where he sees him (only asked for on the level that has `eyes`).
func seen() -> bool:
	if not has["eyes"] or Plant.on("bend_blind"):
		return true
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		var l := cab.to_local(p.global_position)
		if p.seat == null and l.z < -3.0 and l.length() < 13.0 and absf(l.x) < -l.z * 1.75:
			return true
	return false


## Which way a hand pointing along `to` means: +1 outside, -1 inside, and 0 along the part he looks at.
func side_of(part: TrafficCar, to: Vector3) -> float:
	to.y = 0.0
	to = to.normalized()
	if absf(to.dot(part._heading)) > 0.75:
		return 0.0
	return 1.0 if part._heading.cross(to).y < 0.0 else -1.0       # left is inside


## Hands on the tail: it slides over the ice, away from you.
func lean_on(p: PlayerRig) -> void:
	if state == GONE:
		return
	_push[p] = -1.0 if tail.to_local(p.global_position).x > 0.0 else 1.0


func _shove(dt: float) -> void:
	var sum := 0.0
	for p: Variant in _push:
		sum += _push[p]
	var many := _push.size()
	_push.clear()
	if sum == 0.0:
		return
	var m := 0.16 * dt * sum * (1.5 if many > 1 else 1.0)
	var was := pull
	var before := against
	pull = pull.rotated(-m / axle_m)
	# tail.x points right of `pull`: pushed to the right the axle goes right
	var stop := _stops(_hits(), -_left(was) * signf(m))
	if (stop != null and not stop is PlayerRig) or pull.dot(way) < 0.25:
		pull = was
		against = before
		return
	shoved += absf(m)
	# hard: told on and hung up by the tail, he comes along for as long as hands are on it
	if level == 2 and not Plant.on("bend_no_haul"):
		_hauled = 0.4
		left_m = maxf(left_m, 0.5) if order > 0 else left_m
		if order == 0 and _stuck_way > 0 and before != null and is_instance_valid(before) and not before is PlayerRig and _with != "cab":
			order = 1
			left_m = has["sign"]
			_told = 1.0
			_yes = true
			_say("Keep pushing! She's coming!" if many > 1 else "Yes! More! Get your mate!", 2.5)
	if int(shoved * 4.0) != int((shoved - absf(m)) * 4.0):
		Sfx.play3d("groan" if many > 1 else "creak", tail.global_position, -6.0)
	_put()
	if shoved > 0.3 and shoved - absf(m) <= 0.3:
		_say("Hey! Who's wobbling me?", 3.0)


# --- the end -------------------------------------------------------------------

func _swings_free() -> void:
	state = GONE
	order = 1
	cab.speed = PACE
	cab.blare(1.8)
	_say("Ha! We're round! Keep the log!", 5.0)
	print("[bend] round after %d signs, %d scratches, swept %s" % [signs, scratches, swept])
	gift = Log.new()
	add_child(gift)
	gift.global_transform = tail.global_transform * Transform3D(Basis(), Vector3(0, 2.75, tail.body_half - 2.4))
	gift.linear_velocity = tail.global_basis * Vector3(1.6, 0.8, 1.5)
	tail.top_log.visible = false
	for w in queue:
		w.go()


func _leave(dt: float) -> void:
	_after += dt
	if cab.visible:
		off_goal = LANE
		var v := minf(cab.speed + 0.7 * dt, 8.0)
		var was := _save()
		_roll(v * dt)
		var stop := _stops(_hits(), way)
		if stop != null and not stop is Heap:
			_load(was)
			v = 0.0
			if fmod(_after, 6.0) < dt:
				cab.honk()
				_say("Out of the way, please!", 2.0)
		cab.speed = v
		_put()
		if at.x < -100.0:
			for c: TrafficCar in [cab, tail]:
				c.set_active(false)
	if _after > 16.0 and _later == 0:             # once more, from far down the road
		_later = 1
		Sfx.play3d("bong", world(Vector2(-60, -R), 2.0), -8.0, 0.0, 0.5)
		for w in queue:
			if w.visible and CarBubble.near(w):
				w.words("There's a snowman's head on that lorry!" if "head" in swept else "Was that lorry on the wrong side?" if scratches > 0 else "Nice one, you two!", 4.0)
				break


# --- talk ----------------------------------------------------------------------

func _say(words: String, secs: float) -> void:
	last_words = words
	CarBubble.say(cab, words, secs, Vector3.ZERO, 3)


func _name(n: Node3D) -> String:
	return String(n.name) if n != null else "nothing"


## Those who wait have an opinion.
func _talk(dt: float) -> void:
	if state == GONE:
		return
	_chat_t -= dt
	if _chat_t > 0.0 or CarBubble.talks(cab):
		return
	_chat_t = randf_range(7.0, 12.0)
	var near := queue.filter(func(w: Waiter) -> bool: return CarBubble.near(w))
	if near.is_empty():
		return
	var w: Waiter = near[randi() % near.size()]
	var lines: Array = {TrafficCar.Mind.AGGRESSIVE: ["Left! LEFT! Your other left!", "I'd have been round by now!", "My soup's getting cold!"],
		TrafficCar.Mind.CAREFUL: ["Oh, I can't watch.", "Mind the snowman!", "Is he allowed up here?"],
		TrafficCar.Mind.ARROGANT: ["I'm not backing up. I was here first.", "I could park that in my sleep.", "Amateurs."],
		TrafficCar.Mind.PASSIVE: ["Take your time. I've got tea.", "Ten says he hits the post box.", "I came by here in summer. Easy."]}[w.mind]
	w.words(lines[randi() % lines.size()], 3.5)
	if w.mind == TrafficCar.Mind.AGGRESSIVE:
		w.honk()


func _driver(dt: float) -> void:
	_nod += dt
	var who: PlayerRig
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		if p.seat == null and (who == null or p.global_position.distance_to(cab.global_position) < who.global_position.distance_to(cab.global_position)):
			who = p
	var near := who != null and who.global_position.distance_to(cab.global_position) < 22.0
	cab.man.tick(cab, dt, who.global_position + Vector3.UP * 1.5 if near else Vector3.INF, Vector3.INF, 0 if _told <= 0.0 else 1 if _yes else -1)


## Somebody rolled his car off: a good while later he comes out of the wood for it.
func _owner(dt: float) -> void:
	if parked == null or absf(parked.moved) < 2.0:
		return
	_owner_t += dt
	if owner_ == null:
		if _owner_t < 14.0:
			return
		owner_ = RoadPerson.make(1)
		add_child(owner_)
		owner_.global_position = world(round_at(float(has["parked"][0]) - 14.0, 25.0))
		owner_.goal = world(round_at(float(has["parked"][0]) - 4.0, 12.9))
		owner_.gaze = world(round_at(has["parked"][0], has["parked"][1]))
		_owner_t = 14.0
	var was := owner_.there()
	owner_.tick(dt, func(g: Vector3) -> float: return Landscape.ground(g.x, g.z))
	if not was and owner_.there():
		if owner_.does == RoadPerson.Does.STAND:
			owner_.does = RoadPerson.Does.SCRATCH
			_owner_t = 100.0
			CarBubble.say(owner_, "I left it HERE. Right here!", 4.0, Vector3.UP * 1.75)
		else:
			owner_.does = RoadPerson.Does.SHRUG
			owner_.gaze = parked.global_position
			CarBubble.say(owner_, "There you are, old girl. Who did this?", 4.0, Vector3.UP * 1.75)
	elif owner_.there() and _owner_t > 105.0 and owner_.does == RoadPerson.Does.SCRATCH:
		var by := parked.global_position - world(Vector2.ZERO)
		by.y = 0.0
		owner_.goal = parked.global_position + by.normalized() * 1.7
		_owner_t = 105.0


## Something the logs took with them.
func took(what: String, words: String) -> void:
	if what in swept:
		return
	swept.append(what)
	print("[bend] the logs sweep off: %s" % what)
	_say(words, 3.5)
	if what != "head":
		return
	for w in queue:
		if w.mind == TrafficCar.Mind.CAREFUL:
			w.words("He's taken his head off!", 3.0)


# --- what stands about ---------------------------------------------------------

func _toys() -> void:
	var snow := ToonMat.make(SNOW)
	var ink := ToonMat.make(INK)
	var grey := ToonMat.make(Color(0.5, 0.5, 0.52))
	var red := ToonMat.make(RED)
	# a snowman on the inside, past the worst of it, looking at the traffic
	var man := _stand("Snowman", round_at(152.0, has["man"]), round_at(152.0, 1.0))
	var body := _solid(man, "SnowmanBody", Vector3(0.8, 1.2, 0.8), Vector3(0, 0.6, 0))
	body.add_child(Build.sphere(0.5, snow, Vector3(0, -0.2, 0)))
	body.add_child(Build.sphere(0.36, snow, Vector3(0, 0.42, 0)))
	for k in 3:
		body.add_child(Build.sphere(0.045, ink, Vector3(0, 0.3 + 0.14 * k, -0.35)))
	for s: int in [-1, 1]:
		body.add_child(Build.cyl(0.02, 0.6, ink, Vector3(0.52 * s, 0.5, 0), Vector3(0, 0, -60 * s), 6))
	var head := _solid(man, "SnowmanHead", Vector3(0.55, 0.9, 0.55), Vector3(0, 1.62, 0))
	head.add_child(Build.sphere(0.27, snow, Vector3(0, -0.2, 0)))
	head.add_child(Build.cone(0.045, 0.26, red, Vector3(0, -0.2, -0.36), Vector3(-90, 0, 0)))
	for s: int in [-1, 1]:
		head.add_child(Build.sphere(0.035, ink, Vector3(0.1 * s, -0.11, -0.24)))
	head.add_child(Build.cyl(0.3, 0.04, ink, Vector3(0, 0.03, 0)))
	head.add_child(Build.cyl(0.19, 0.3, ink, Vector3(0, 0.19, 0)))
	toys["head"] = head
	head.set_meta("swept", func(_d: Vector3, _part: String) -> void: _behead(head))
	body.set_meta("swept", func(d: Vector3, _part: String) -> void:
		if is_instance_valid(head) and head.get_parent() == man:
			_behead(head)
		_gone(body)
		SnowballBrow.puff(body.global_position, 1.4)
		Sfx.play3d("splat", body.global_position, 2.0)
		body.create_tween().tween_property(body, "scale", Vector3(1.5, 0.2, 1.5), 0.2)
		body.create_tween().tween_property(body, "global_position", body.global_position + d * 0.5 + Vector3.DOWN * 0.5, 0.2))
	# outside: a post box and a sign that says what everybody knows
	var box := _stand("PostBox", round_at(160.0, 12.2), -round_at(160.0, 1.0))
	var post := _solid(box, "PostBoxBody", Vector3(0.5, 1.4, 0.45), Vector3(0, 0.75, 0))
	post.add_child(Build.cyl(0.06, 1.0, ink, Vector3(0, -0.25, 0)))
	post.add_child(Build.box(Vector3(0.5, 0.45, 0.42), red, Vector3(0, 0.42, 0)))
	post.add_child(Build.box(Vector3(0.34, 0.05, 0.03), ink, Vector3(0, 0.5, -0.21)))
	post.add_child(Build.box(Vector3(0.56, 0.09, 0.48), snow, Vector3(0, 0.69, 0)))
	toys["post"] = post
	post.set_meta("swept", func(d: Vector3, _part: String) -> void: _hit_post(post, d))
	var stand := _stand("BendSign", round_at(4.0, 12.3), Vector2(-1, 0.15))
	var plate := _solid(stand, "BendSignBody", Vector3(0.5, 2.3, 0.3), Vector3(0, 1.15, 0))
	plate.add_child(Build.cyl(0.035, 2.3, grey, Vector3.ZERO))
	plate.add_child(Build.box(Vector3(0.72, 0.72, 0.03), ink, Vector3(0, 0.85, -0.05), Vector3(0, 0, 45)))
	plate.add_child(Build.box(Vector3(0.64, 0.64, 0.03), snow, Vector3(0, 0.85, -0.065), Vector3(0, 0, 45)))
	for k in 7:                       # the hairpin on it
		var a := PI * k / 6.0
		plate.add_child(Build.box(Vector3(0.09, 0.09, 0.02), ink, Vector3(cos(a) * 0.13, 0.9 + sin(a) * 0.13, -0.085)))
	for s: int in [-1, 1]:
		plate.add_child(Build.box(Vector3(0.07, 0.22, 0.02), ink, Vector3(0.13 * s, 0.77, -0.085)))
	toys["sign"] = plate
	plate.set_meta("swept", func(d: Vector3, _part: String) -> void: _hit_sign(plate, d))


func _stand(nm: String, p: Vector2, looks: Vector2) -> Node3D:
	var n := Node3D.new()
	n.name = nm
	add_child(n)
	n.global_transform = Transform3D(facing(looks), world(p))
	return n


func _solid(to: Node3D, nm: String, size: Vector3, where: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = nm
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	cs.shape = s
	b.add_child(cs)
	b.position = where
	to.add_child(b)
	return b


func _gone(b: StaticBody3D) -> void:
	b.collision_layer = 0
	b.remove_meta("swept")


## The head lands on the logs, hat and all, and travels on.
func _behead(head: StaticBody3D) -> void:
	_gone(head)
	SnowballBrow.puff(head.global_position, 0.7)
	Sfx.play3d("splat", head.global_position, 1.0, 0.1, 1.3)
	var local := tail.to_local(head.global_position)
	head.reparent(tail)
	var from := head.transform
	var to := Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.1, 3.02, clampf(local.z, -tail.body_half + 2.0, tail.body_half - 1.6)))
	head.create_tween().tween_method(func(f: float) -> void:
		head.transform = from.interpolate_with(to, f)
		head.position.y += sin(f * PI) * 1.1, 0.0, 1.0, 0.7)
	took("head", "Who's on my logs?")


func _hit_post(post: StaticBody3D, d: Vector3) -> void:
	_gone(post)
	Sfx.play3d("bang", post.global_position, 2.0)
	var axis := Vector3.UP.cross(d).normalized()
	var foot := post.global_position + Vector3.DOWN * 0.75
	var from := post.global_transform
	post.create_tween().tween_method(func(f: float) -> void:
		var b := Basis(axis, f * 1.15)
		post.global_transform = Transform3D(b * from.basis, foot + b * (from.origin - foot)), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	var paper := ToonMat.make(Color(0.95, 0.95, 0.95))
	for k in 9:                       # the letters
		var l := Build.box(Vector3(0.22, 0.01, 0.14), paper, Vector3.ZERO)
		add_child(l)
		var a := post.global_position + Vector3.UP * 0.5
		var spread := Vector3(cos(k * 2.4), 0, sin(k * 2.4)) * (0.7 + 0.22 * k) + d * 0.9
		l.create_tween().tween_method(func(f: float) -> void:
			var p := a + spread * f + Vector3.UP * (sin(f * PI) * 1.6)
			p.y = maxf(lerpf(a.y, Landscape.ground(p.x, p.z) + 0.06, f) + sin(f * PI) * 1.2, Landscape.ground(p.x, p.z) + 0.06)
			l.global_position = p
			l.rotation = Vector3(sin(f * 9.0) * (1.0 - f), k + f * 5.0, sin(f * 7.0) * (1.0 - f)), 0.0, 1.0, 1.1 + 0.12 * k)
	took("post", "I'll write them a letter.")


func _hit_sign(plate: StaticBody3D, d: Vector3) -> void:
	_gone(plate)
	Sfx.play3d("hit_metal_heavy", plate.global_position, 2.0)
	var axis := Vector3.UP.cross(d).normalized()
	var foot := plate.global_position + Vector3.DOWN * 1.15
	var from := plate.global_transform
	plate.create_tween().tween_method(func(f: float) -> void:
		var b := Basis(axis, 0.6 * f) * Basis(Vector3.UP, sin(f * 20.0) * (1.0 - f) * 1.5)
		plate.global_transform = Transform3D(b * from.basis, foot + b * (from.origin - foot)), 0.0, 1.0, 1.4)
	took("sign", "That sign was bent before.")


## A piece of cliff with flat broken faces, so that nobody takes it for a heap of snow to dig; snow lies on its top only.
func _crag(to: Node3D, where: Vector3, r: float, h: float, rock: Material, snow: Material) -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = int(r * 100.0)
	const SIDES := 9
	var rings := []
	for row: Array in [[0.0, 1.0], [0.34, 0.97], [0.68, 0.84], [0.93, 0.52], [1.0, 0.0]]:
		var ring := []
		for k in SIDES:
			var a := TAU * (k + rnd.randf_range(-0.22, 0.22)) / SIDES
			var out := r * float(row[1]) * rnd.randf_range(0.88, 1.0)
			ring.append(Vector3(sin(a) * out, h * (float(row[0]) + (rnd.randf_range(-0.05, 0.05) if row[1] != 0.0 and row[0] != 0.0 else 0.0)), cos(a) * out))
		rings.append(ring)
	for white: bool in [false, true]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		for j in rings.size() - 1:
			for k in SIDES:
				if (j == 3 or (j == 2 and k % 3 == 0)) != white:
					continue
				var n := (k + 1) % SIDES
				for v: Vector3 in [rings[j][k], rings[j + 1][k], rings[j + 1][n], rings[j][k], rings[j + 1][n], rings[j][n]]:
					st.add_vertex(v)
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = snow if white else rock
		mi.position = where
		to.add_child(mi)


func _scenery() -> void:
	var snow := ToonMat.make(SNOW)
	var rock := ToonMat.make(Color(0.36, 0.36, 0.39), 0.0)
	var ink := ToonMat.make(INK)
	# the rock the road goes round: you can't see over or through it
	var core := StaticBody3D.new()
	core.name = "Rock"
	add_child(core)
	core.global_position = world(Vector2(-0.6, 0))
	for r: Array in [[Vector3(0, 1.2, 0), float(has["rock"]), 3.9], [Vector3(-2.6, 0.9, 0.5), 1.8, 2.9], [Vector3(-5.4, 0.7, 0.6), 1.6, 2.3]]:
		_crag(core, Vector3((r[0] as Vector3).x, -0.1, (r[0] as Vector3).z), r[1], r[2], rock, snow)
		var cs := CollisionShape3D.new()
		var s := CylinderShape3D.new()
		s.radius = float(r[1]) * 0.97
		s.height = 4.0
		cs.shape = s
		cs.position = Vector3((r[0] as Vector3).x, 1.6, (r[0] as Vector3).z)
		if float(r[1]) > 1.5:
			core.add_child(cs)
	# the rail on the outside, and the wood behind it
	for k in 15:
		var a := 8.0 + k * 11.7
		var p := round_at(a, 15.2 + 2.6 * smoothstep(62.0, 90.0, a) * (1.0 - smoothstep(128.0, 150.0, a)))      # room behind it where the car was left
		var rail := Build.solid_box(Vector3(3.0, 0.24, 0.10), ToonMat.make(Color(0.62, 0.62, 0.65)), Vector3.ZERO, Vector3.ZERO, "Rail%d" % k)
		add_child(rail)
		rail.global_transform = Transform3D(facing(round_at(a, 1.0)), world(p, 0.66))
		rail.add_child(Build.box(Vector3(0.12, 0.85, 0.14), ink, Vector3(1.4, -0.25, 0.08)))
		rail.add_child(Build.box(Vector3(3.0, 0.05, 0.14), snow, Vector3(0, 0.14, 0)))
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 20270102
	var trees := Node3D.new()
	trees.name = "Trees"
	add_child(trees)
	for k in 70:
		var p := Vector2(rnd.randf_range(-95, 42), rnd.randf_range(-48, 48))
		if (p.length() < 19.0 and p.x > -3.0) or (p.x < 2.0 and absf(absf(p.y) - R) < 9.5):
			continue
		var g := world(p)
		var h := rnd.randf_range(4.5, 9.0)
		var t := Node3D.new()
		trees.add_child(t)
		t.global_position = g
		t.add_child(Build.cyl(0.16, 1.6, ink, Vector3(0, 0.8, 0), Vector3.ZERO, 7))
		for j in 3:
			t.add_child(Build.cone(h * (0.25 - 0.055 * j), h * 0.42, ToonMat.make(Color(0.17, 0.18, 0.18)), Vector3(0, 1.0 + h * (0.20 + 0.24 * j), 0), Vector3.ZERO, 9))
			t.add_child(Build.cone(h * (0.19 - 0.045 * j), h * 0.30, snow, Vector3(0, 1.0 + h * (0.285 + 0.24 * j), 0), Vector3.ZERO, 9))
	Build.join(trees)


# --- the lorry -----------------------------------------------------------------

## Its front half. The bend drives it; the signs reach him here or at the tail.
class Cab extends TrafficCar:
	const Man := preload("res://scripts/world/JamDriver.gd")
	var bend
	var man: Man
	var _marks: Array[Node3D] = []

	func _build() -> void:
		_paint = Color(0.16, 0.16, 0.18)
		build_body(self, "truck", _paint)
		for n in get_children():          # a tractor: no box on its back
			var m := n as MeshInstance3D
			if m != null and (m.name.begins_with("Box") or m.name.begins_with("Band") or m.name.begins_with("DoorBar") or (m.name.begins_with("Seam") and m.position.z > 3.0)):
				remove_child(m)
				m.free()
		add_child(Build.cyl(0.5, 0.12, ToonMat.make(Color(0.3, 0.3, 0.32)), Vector3(0, 0.86, 1.9)))
		add_child(Build.box(Vector3(1.9, 1.5, 0.08), ToonMat.make(Color(0.4, 0.4, 0.43)), Vector3(0, 1.75, -1.3)))
		mass_kg = 9000.0
		body_half = 3.1
		half_width = 1.075
		for b: Array in [[Vector3(2.15, 2.2, 1.75), Vector3(0, 1.55, -2.22)], [Vector3(2.1, 0.75, 4.4), Vector3(0, 0.62, 0.85)]]:
			var cs := CollisionShape3D.new()
			var s := BoxShape3D.new()
			s.size = b[0]
			cs.shape = s
			cs.position = b[1]
			add_child(cs)

	func _ready() -> void:
		super()
		man = Man.new()
		man.name = "Driver"
		man.position = Vector3(half_width + 0.04, 1.95, -body_half + 0.78)
		man.build(mind, Color(0.85, 0.85, 0.87))
		add_child(man)
		set_meta("on_headbutt", func(_p: PlayerRig) -> void:
			Sfx.play3d("hit_metal", global_position + Vector3.UP, 1.0)
			honk()
			bend._say("Don't dent her as well!", 2.5))

	func stand(x: Transform3D) -> void:
		_pos = x.origin
		_heading = -x.basis.z
		global_transform = x

	func _physics_process(delta: float) -> void:
		_horn_tick(delta)
		_show_brakes(speed < 0.05)
		_blink = 0 if bend.state == 2 else 3
		_show_blinkers(delta)

	func scratch(n: int) -> void:
		if n > 4:
			return
		var m := Build.box(Vector3(0.02, 0.05, 1.1 + 0.2 * n), ToonMat.make(Color(0.85, 0.85, 0.87)), Vector3(half_width + 0.012, 1.0 + 0.17 * n, -2.2), Vector3(4.0 * n, 0, 0))
		add_child(m)
		_marks.append(m)

	func is_stuck() -> bool:
		return false

	func wave_prompt(p: PlayerRig) -> String:
		return bend.sign_prompt(p)

	func wave(on: bool) -> bool:
		return bend.told("on" if on else "back")

	func wave_side(to: Vector3) -> bool:
		return bend.hand(self, to)

	func wave_turn(_to: Vector3) -> bool:
		return false

	func wave_state(p: PlayerRig) -> Dictionary:
		return bend.sign_state(self, p)

	func _why_not(_on: bool) -> String:
		return ""


## The back half: bed, wheels and the logs, with a red rag on the longest.
class Tail extends TrafficCar:
	var bend
	var top_log: MeshInstance3D
	var rag: MeshInstance3D

	func _build() -> void:
		var aft: float = bend.aft
		var axle_m: float = bend.axle_m
		var ink := ToonMat.make(Color(0.10, 0.10, 0.11))
		var steel := ToonMat.make(Color(0.5, 0.5, 0.53))
		var bark := ToonMat.make(Color(0.30, 0.29, 0.28))
		var cut := ToonMat.make(Color(0.86, 0.85, 0.82))
		var snow := ToonMat.make(SNOW)
		var mid := (aft - LOG_FORE) * 0.5           # m from the hitch back to this node
		body_half = (aft + LOG_FORE) * 0.5
		half_width = LOG_WIDE * 0.5
		mass_kg = 20000.0
		var axle := axle_m - mid
		add_child(Build.box(Vector3(0.9, 0.24, axle_m + 1.2), ink, Vector3(0, 0.98, (axle_m + 0.9) * 0.5 - mid - 0.2), Vector3.ZERO, "Beam"))
		for z: float in [axle - 0.55, axle + 0.55]:
			for s: int in [-1, 1]:
				add_child(Build.cyl(0.46, 0.34, ink, Vector3(s * 0.86, 0.46, z), Vector3(0, 0, 90), 18, "Tyre"))
				add_child(Build.cyl(0.24, 0.36, steel, Vector3(s * 0.865, 0.46, z), Vector3(0, 0, 90), 12, "Hub"))
			add_child(Build.box(Vector3(1.7, 0.14, 0.14), ink, Vector3(0, 0.46, z)))
		for z: float in [-mid + 0.3, -0.6, axle + 0.6]:
			add_child(Build.box(Vector3(2.44, 0.14, 0.2), steel, Vector3(0, 1.14, z), Vector3.ZERO, "Bunk"))
			for s: int in [-1, 1]:
				add_child(Build.box(Vector3(0.09, 1.5, 0.12), steel, Vector3(s * 1.2, 1.9, z), Vector3.ZERO, "Stake"))
		# the logs: no two alike
		var rows := [[1.42, [-0.84, -0.28, 0.28, 0.84]], [1.90, [-0.56, 0.0, 0.56]], [2.36, [-0.28, 0.28]]]
		var k := 0
		for row: Array in rows:
			for x: float in row[1]:
				var r: float = [0.27, 0.255, 0.28, 0.26, 0.25, 0.28, 0.265, 0.27, 0.24][k]
				var short: float = [0.5, 0.0, 0.9, 0.3, 0.7, 0.15, 0.6, 0.4, 0.8][k]
				var long := body_half * 2.0 - short
				add_child(Build.cyl(r, long, bark, Vector3(x, row[0], -short * 0.3), Vector3(90, 0, 0), 12, "Log"))
				for s: int in [-1, 1]:
					add_child(Build.cyl(r * 0.9, 0.02, cut, Vector3(x, row[0], -short * 0.3 + s * long * 0.5), Vector3(90, 0, 0), 12, "Cut"))
				k += 1
		add_child(Build.box(Vector3(0.9, 0.07, body_half * 1.25), snow, Vector3(-0.05, 2.62, -body_half * 0.2), Vector3(0, 1, 0), "SnowOnTop"))
		for b: Array in [[Vector3(BED_WIDE, 0.95, 2.1), Vector3(0, 0.55, axle)], [Vector3(0.9, 0.3, axle_m), Vector3(0, 0.98, axle_m * 0.5 - mid)],
				[Vector3(LOG_WIDE, 1.45, body_half * 2.0), Vector3(0, 1.85, 0)]]:
			var cs := CollisionShape3D.new()
			var s := BoxShape3D.new()
			s.size = b[0]
			cs.shape = s
			cs.position = b[1]
			add_child(cs)

	func _ready() -> void:
		super()
		top_log = Build.cyl(0.2, 2.4, ToonMat.make(Color(0.36, 0.35, 0.33)), Vector3(0.0, 2.80, body_half - 2.4), Vector3(90, 0, 0), 12, "LooseLog")
		add_child(top_log)
		rag = Build.box(Vector3(0.34, 0.5, 0.02), ToonMat.make(RED), Vector3(0.0, 1.62, body_half + 0.05), Vector3(8, 0, 4), "Rag")
		add_child(rag)
		for s: int in [-1, 1]:
			var a := Build.interact_area(Vector3(0.4, 1.7, 2.6), Vector3(s * 1.45, 1.35, body_half - 1.4), "Hold to shove the tail", func(_p: PlayerRig) -> void: pass, "Shove%d" % s)
			a.set_meta("prompt_fn", func(_p: PlayerRig) -> String: return "Hold to shove the tail" if bend.state != 2 else "")
			a.set_meta("hold_fn", func(p: PlayerRig, _dt: float) -> void: bend.lean_on(p))
			# the shoulder does it: a shovel or a pole in the hand is no hindrance
			a.set_meta("held_prompt_fn", func(_p: PlayerRig, _it: Node) -> String: return "Hold to shove the tail" if bend.state != 2 else "")
			a.set_meta("held_action", func(p: PlayerRig, _it: Node, _dt: float, _first: bool) -> void: bend.lean_on(p))
			add_child(a)

	func stand(x: Transform3D) -> void:
		_pos = x.origin
		_heading = -x.basis.z
		global_transform = x

	func _physics_process(_delta: float) -> void:
		rag.rotation.x = 0.14 + 0.18 * sin(Engine.get_physics_frames() * 0.05) + clampf(speed * 0.12, 0.0, 1.0)

	func is_stuck() -> bool:
		return false

	func wave_prompt(p: PlayerRig) -> String:
		return bend.sign_prompt(p)

	func wave(on: bool) -> bool:
		return bend.told("on" if on else "back")

	func wave_side(to: Vector3) -> bool:
		return bend.hand(self, to)

	func wave_turn(_to: Vector3) -> bool:
		return false

	func wave_state(p: PlayerRig) -> Dictionary:
		return bend.sign_state(self, p)

	func _why_not(_on: bool) -> String:
		return ""


func sign_prompt(p: PlayerRig) -> String:
	if state == GONE or not ready_now or p.seat != null:
		return ""
	return "Hold and move the right stick: signal" if p.dev.kind == InputDevice.Kind.PAD and not (p.dev is RemoteInput) else "Hold and move the mouse: signal"


func hand(part: TrafficCar, to: Vector3) -> bool:
	var s := side_of(part, to)
	if s == 0.0:
		return told("on" if to.dot(part._heading) > 0.0 else "back")
	return told("side", s)


func sign_state(part: TrafficCar, p: PlayerRig) -> Dictionary:
	var right := p.head.global_basis.x if p != null else part.global_basis.x
	var s := side_of(part, right)
	var can := func(d: float) -> bool: return s == 0.0 or absf(off_goal + d * SIDE) <= MOST + SIDE * 0.9
	return {"on": true, "back": track.size() > 5, "left": can.call(-s), "right": can.call(s), "uleft": false, "uright": false,
		"answer": "" if _told <= 0.0 else "ok" if _yes else "no room", "why": ""}


## The card and the hand of the game's own jams, without a jam.
class Signs extends JunctionJam:
	func _physics_process(delta: float) -> void:
		_hands_tick(delta)


# --- those who wait ------------------------------------------------------------

class Waiter extends TrafficCar:
	var bend
	var kind := "hatch"
	var paint_no := 0
	var goes := PackedVector3Array()
	var free_to_go := false
	var aside := 0.0                  ## m he still backs up
	var _ask_t := -1.0
	var _far_free := 0.0
	var _stood := 0.0

	func _build() -> void:
		_paint = PAINT[paint_no]
		var size := build_body(self, kind, _paint)
		body_half = size.z * 0.5
		half_width = size.x * 0.5
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		cs.shape = box
		cs.position = Vector3(0, size.y * 0.5, 0)
		add_child(cs)

	func _ready() -> void:
		super()
		set_meta("on_headbutt", func(_p: PlayerRig) -> void:
			Sfx.play3d("hit_metal", global_position + Vector3.UP, 0.0)
			honk()
			words("Oi! I'm only waiting!", 2.5))

	func place() -> void:
		var fore := _line_point(_line, _line_s + body_half * 0.6)
		var aft := _line_point(_line, _line_s - body_half * 0.6)
		_pos = (fore + aft) * 0.5
		_heading = (fore - aft).normalized()
		global_transform = Transform3D(Basis.looking_at(_heading, Vector3.UP), _pos)

	## Up to what stands before him.
	func settle() -> void:
		for k in 200:
			if _room(1.0, 0.25) < float(bend.has["gap"]):
				break
			_line_s += 0.25
			place()

	func words(w: String, secs: float) -> void:
		CarBubble.say(self, w, secs)

	func go() -> void:
		free_to_go = true
		if goes != _line:                 # out of his corner, the way that is free now
			var s := 0.0
			var best := INF
			for k in goes.size():
				if goes[k].distance_to(_pos) < best:
					best = goes[k].distance_to(_pos)
					s = k * Turning.STEP
			_shift = _pos - _line_point(goes, s)
			_shift_s = s
			_line = goes
			_line_s = s
		words(["Finally!", "Well done!", "Off we go!"][paint_no % 3], 3.0)

	## The lorry wants back: after a grumble he makes room; a hand gets him going at once.
	func asked() -> void:
		if _ask_t < 0.0 and aside <= 0.0:
			_ask_t = 3.0

	func _box(s: float) -> Array:
		var fore := _line_point(_line, s + body_half * 0.6)
		var aft := _line_point(_line, s - body_half * 0.6)
		return [Vector2(fore.x + aft.x, fore.z + aft.z) * 0.5, Vector2(fore.x - aft.x, fore.z - aft.z).normalized(), body_half, half_width + 0.1]

	## m free that way, looked at no further than 12.
	func _room(way_: float, fine := 0.5) -> float:
		var others := []
		for o in TrafficCar._all:
			if o != self and o.active and o.visible and o._pos.distance_squared_to(_pos) < 1200.0:
				others.append(JunctionJam.box_of(o))
		if bend.parked != null:
			others.append(bend.parked.box())
		for n in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("camper"):
			if n is Camper or (n as PlayerRig).seat == null:
				if (n as Node3D).global_position.distance_squared_to(_pos) < 900.0:
					others.append(JunctionJam.box_of(n))
		var here := _box(_line_s)
		var m := 0.0
		while m < 12.0:
			var b := _box(_line_s + way_ * (m + fine))
			for o: Array in others:
				var g := JunctionJam.gap_of(b, o)
				if g < 0.1 and g < JunctionJam.gap_of(here, o):
					return m
			m += fine
		return m

	func _physics_process(delta: float) -> void:
		_horn_tick(delta)
		_show_blinkers(delta)
		if not bend.ready_now:
			return
		if _ask_t >= 0.0:
			_ask_t -= delta
			if _ask_t < 0.0:
				aside = bend.has["aside"]
				words("All right, all right. I'm going.", 2.5)
		_look_t -= delta
		if _look_t <= 0.0:
			_look_t = 0.1
			_far_free = _room(-1.0 if aside > 0.0 else 1.0)
		var top := 0.0
		if aside > 0.0:
			top = minf(1.6, _far_free * 1.5)
			if _far_free < 0.6:          # somebody behind him: they pass it on
				for w in bend.queue:
					if w != self and w._pos.distance_to(_pos) < 9.0 and (w._pos - _pos).dot(_heading) < 0.0:
						w.asked()
		elif free_to_go:
			if speed < 0.1 and _far_free < 2.0:
				_stood += delta
				if _stood > 3.0:
					_stood = -5.0
					honk()
					words("Mind your toes! Coming through!", 2.5)
			top = minf(5.0 if absf(_pos.x - bend.global_position.x) < 14.0 else 10.0, sqrt(2.0 * 2.2 * maxf(0.0, _far_free - 1.5)))
		elif goes == _line and (_far_free > float(bend.has["gap"]) + 3.3 or (speed > 0.1 and _far_free > float(bend.has["gap"]))):       # closes up; who comes towards him stays where he is
			top = minf(1.5, _far_free - float(bend.has["gap"]) + 0.3)
		speed = move_toward(speed, top, (1.6 if top > speed else 6.0) * delta)
		_far_free -= speed * delta
		var m := speed * delta
		if aside > 0.0:
			aside -= m
			_line_s -= m
			_stood += delta
			if _stood > 8.0 or _line_s < 6.0:
				aside = 0.0
				_stood = 0.0
		else:
			if not free_to_go or m > 0.02:
				_stood = 0.0
			_line_s += m
		if m > 0.0:
			place()
			if free_to_go and _shift != Vector3.ZERO:
				_pos += _shift * (1.0 - smoothstep(0.0, 9.0, _line_s - _shift_s))
				global_position = _pos
		_show_brakes(speed < 0.05)
		if free_to_go and _line_s > (_line.size() - 12) * Turning.STEP:
			set_active(false)

	func is_stuck() -> bool:
		return false

	func wave_prompt(p: PlayerRig) -> String:
		return "" if free_to_go else bend.sign_prompt(p)

	func wave(on: bool) -> bool:
		if on:
			aside = 0.0
			words("On? Into the logs?" if _room(1.0) < 1.0 else "Closing up.", 2.5)
			return _room(1.0) > 1.0
		var ok := _room(-1.0) > 1.0
		aside = 6.0
		_look_t = 0.0
		words("Fine. Back I go." if ok else "There's one behind me too!", 2.5)
		return ok

	func wave_side(to: Vector3) -> bool:
		if absf(to.dot(_heading)) > 0.75:
			return wave(to.dot(_heading) > 0.0)
		words("There? That's a ditch!", 2.5)
		return false

	func wave_turn(_to: Vector3) -> bool:
		return false

	func wave_state(_p: PlayerRig) -> Dictionary:
		return {"on": _far_free > 1.0, "back": true, "left": false, "right": false, "uleft": false, "uright": false,
			"answer": "ok" if aside > 0.0 else "", "why": ""}

	func _why_not(_on: bool) -> String:
		return "no room"


# --- what is in the way --------------------------------------------------------

## A heap of snow off the plough. Shovel, boots, head or van: each makes it smaller.
class Heap extends StaticBody3D:
	var bend
	var big := 1.1                    ## m, its radius
	var size := 1.0
	var _ball := SphereShape3D.new()
	var _look := Node3D.new()
	var _t := 0.0

	func _ready() -> void:
		name = "Heap%d" % get_index()
		var snow := ToonMat.make(SNOW)
		var cs := CollisionShape3D.new()
		cs.shape = _ball
		add_child(cs)
		add_child(_look)
		var dirt := ToonMat.make(Color(0.80, 0.80, 0.82))
		_look.add_child(Build.sphere(big, snow, Vector3.ZERO, Vector3(1, 0.86, 1)))
		for k in 5:
			var a := k * 1.3 + big * 9.0
			_look.add_child(Build.sphere(big * (0.34 + 0.05 * (k % 3)), snow if k % 2 else dirt, Vector3(cos(a) * big * 0.68, big * (0.18 + 0.1 * (k % 2)), sin(a) * big * 0.68), Vector3(1, 0.8, 1)))
		set_meta("prompt", "Hold to kick the snow away")
		set_meta("callback", func(_p: PlayerRig) -> void: pass)
		set_meta("hold_fn", func(_p: PlayerRig, dt: float) -> void: _work(dt / 7.0, dt))
		set_meta("held_prompt_fn", func(_p: PlayerRig, it: Node) -> String: return "Hold to dig" if it is SnowShovel else "")
		set_meta("progress_fn", func(_p: PlayerRig) -> float: return 1.0 - size)
		set_meta("held_action", func(_p: PlayerRig, it: Node, dt: float, _first: bool) -> void:
			if it is SnowShovel:
				_work(dt / 2.4, dt))
		set_meta("on_headbutt", func(p: PlayerRig) -> void:
			dig(0.34)
			SnowballBrow.puff(global_position + Vector3.UP * 0.6, 1.4)
			Sfx.play3d("splat", global_position, 1.0)
			p.think("Brr. Snow down my neck.", 2.0))
		_shape()

	func _shape() -> void:
		var k := maxf(0.3, size)
		_ball.radius = big * k
		_look.scale = Vector3(k, maxf(0.15, size), k)

	func _work(much: float, dt: float) -> void:
		_t += dt
		if _t > 0.42:
			_t = 0.0
			SnowballBrow.puff(global_position + Vector3.UP * big * size, 0.5)
			Sfx.play3d("step_gravel", global_position, -3.0, 0.2, 0.8)
		dig(much)

	func dig(much: float) -> void:
		size -= much
		if size < 0.28:
			SnowballBrow.puff(global_position + Vector3.UP * 0.3, 1.0)
			bend.heaps.erase(self)
			queue_free()
			return
		_shape()

	## The van takes it at speed.
	func _physics_process(dt: float) -> void:
		var van := get_tree().get_first_node_in_group("camper") as Camper
		if van == null or van.linear_velocity.length() < 2.0:
			return
		var to := global_position - van.global_position
		if to.length() > 9.0 or van.linear_velocity.dot(to) < 0.0:
			return
		if JunctionJam.gap_of(JunctionJam.box_of(van), [Vector2(global_position.x, global_position.z), Vector2.RIGHT, big * size * 0.8, big * size * 0.8]) < 0.1 + van.linear_velocity.length() * dt * 2.0:
			SnowballBrow.puff(global_position + Vector3.UP * 0.6, 2.4)
			Sfx.play3d("splat", global_position, 3.0)
			van.apply_central_impulse(-van.linear_velocity * van.mass * 0.22)
			dig(1.0)


## A snow pole, frozen in. Pulled out it is a pole in your hand.
class Pole extends Carryable:
	func _init() -> void:
		item_name = "snow pole"
		kind = "pole"
		mass = 2.0
		freeze = true

	func _ready() -> void:
		super._ready()
		name = "SnowPole%d" % get_index()
		var ink := ToonMat.make(INK)
		add_child(Build.cyl(0.045, 1.7, ToonMat.make(SNOW), Vector3.ZERO, Vector3.ZERO, 8))
		for y: float in [0.1, 0.45]:
			add_child(Build.cyl(0.05, 0.16, ink, Vector3(0, y, 0), Vector3.ZERO, 8))
		add_child(Build.cyl(0.05, 0.12, ToonMat.make(RED), Vector3(0, 0.76, 0), Vector3.ZERO, 8))
		var cs := CollisionShape3D.new()
		var s := CylinderShape3D.new()
		s.radius = 0.07
		s.height = 1.7
		cs.shape = s
		add_child(cs)

	func grab(p) -> void:
		if freeze:
			Sfx.play3d("crack", global_position, -4.0)
			SnowballBrow.puff(global_position + Vector3.DOWN * 0.6, 0.6)
		super(p)

	func snap(d: Vector3) -> void:
		freeze = false
		sleeping = false
		apply_impulse((d * 3.0 + Vector3.UP * 3.5) * mass, Vector3.UP * 0.5)
		Sfx.play3d("crack", global_position, 2.0)


## Somebody's small car, brake off. It rolls where it points, and it complains.
class Parked extends AnimatableBody3D:
	var bend
	var axis := Vector2.RIGHT
	var moved := 0.0
	var _push := {}
	var _alarm := 0.0
	var _beep := 0.0
	var _horn: NoiseLoop
	var _lights: Array[MeshInstance3D] = []
	var _size := Vector3.ONE
	var _probe := BoxShape3D.new()

	func _ready() -> void:
		name = "ParkedCar"
		sync_to_physics = false
		_size = TrafficCar.build_body(self, "hatch", TrafficCar.PAINT[0])
		Build.join(self)
		var cs := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = _size
		cs.shape = s
		cs.position = Vector3(0, _size.y * 0.5, 0)
		add_child(cs)
		_probe.size = Vector3(_size.x - 0.1, 0.9, _size.z)
		var snow := ToonMat.make(SNOW)
		add_child(Build.box(Vector3(1.25, 0.2, 1.7), snow, Vector3(0, 1.56, 0.35), Vector3(0, 2, 0), "RoofSnow"))
		add_child(Build.box(Vector3(1.4, 0.1, 0.7), snow, Vector3(0.05, 0.99, -1.35), Vector3(-4, 3, 0), "BonnetSnow"))
		for x: int in [-1, 1]:
			for z: int in [-1, 1]:
				var l := Build.box(Vector3(0.24, 0.16, 0.05), ToonMat.make(Color(1.0, 0.62, 0.18), 0.0, 0.4, Color(1.0, 0.5, 0.1)), Vector3(x * 0.68, 0.74, z * (_size.z * 0.5 + 0.05)))
				l.visible = false
				add_child(l)
				_lights.append(l)
		_horn = NoiseLoop.new()
		_horn.kind = NoiseLoop.Kind.HORN
		_horn.volume_db = -12.0
		_horn.pitch = 1.5
		add_child(_horn)
		set_meta("prompt", "Hold to push the car")
		set_meta("prompt_fn", func(p: PlayerRig) -> String: return "Hold to push the car" if _side(p) != 0.0 else "")
		set_meta("callback", func(_p: PlayerRig) -> void: pass)
		set_meta("hold_fn", func(p: PlayerRig, _dt: float) -> void:
			if _side(p) != 0.0:
				_push[p] = _side(p))
		# the back does it: full hands are no hindrance
		set_meta("held_prompt_fn", func(p: PlayerRig, _it: Node) -> String: return "Hold to push the car" if _side(p) != 0.0 else "")
		set_meta("held_action", func(p: PlayerRig, _it: Node, _dt: float, _first: bool) -> void:
			if _side(p) != 0.0:
				_push[p] = _side(p))
		set_meta("on_headbutt", func(_p: PlayerRig) -> void:
			Sfx.play3d("hit_metal", global_position + Vector3.UP, 0.0)
			_alarm = 5.0)

	## From its back it goes on, from its front it goes back; from beside it nowhere.
	func _side(p: PlayerRig) -> float:
		var z := to_local(p.global_position).z
		return 0.0 if absf(z) < _size.z * 0.5 - 0.35 else signf(z)

	func box() -> Array:
		var h := -global_basis.z
		return [Vector2(global_position.x, global_position.z), Vector2(h.x, h.z).normalized(), _size.z * 0.5, _size.x * 0.5]

	func bumped(m: float) -> void:
		_alarm = 6.0
		_roll(m * (1.0 if to_local(bend.cab.global_position).z > 0.0 else -1.0))

	## `m` the way it points, as far as nothing stands there.
	func _roll(m: float) -> bool:
		var to := global_position - global_basis.z * m
		to.y = Landscape.ground(to.x, to.z) + 0.05
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = _probe
		q.transform = Transform3D(global_basis, to + Vector3.UP * 0.9)
		q.collision_mask = 1 | 2
		q.exclude = [get_rid()]
		for hit in get_world_3d().direct_space_state.intersect_shape(q, 8):
			var n := hit["collider"] as Node3D
			var t := PhysicsServer3D.shape_get_type(PhysicsServer3D.body_get_shape(hit["rid"], int(hit["shape"])))
			if t != PhysicsServer3D.SHAPE_HEIGHTMAP and t != PhysicsServer3D.SHAPE_CONCAVE_POLYGON and (n.global_position - global_position).dot(-global_basis.z * m) > 0.0:
				return false
		global_position = to
		moved += m
		return true

	func _physics_process(dt: float) -> void:
		var v := 0.0
		for p: Variant in _push:
			v += 0.55 * float(_push[p])
		_push.clear()
		var van := get_tree().get_first_node_in_group("camper") as Camper
		if van != null and van.global_position.distance_to(global_position) < 9.0:
			var f := van.linear_velocity.dot(-global_basis.z)
			if absf(f) > 0.3 and (global_position - van.global_position).dot(-global_basis.z * f) > 0.0 and JunctionJam.gap_of(JunctionJam.box_of(van), box()) < 0.15 + absf(f) * dt * 2.0:
				v = clampf(f * 1.05, -4.0, 4.0)
		if absf(v) > 0.01:
			if _alarm <= 0.0 and absf(moved) < 0.4:
				_alarm = 7.0
				for w in bend.queue:
					if w.mind == TrafficCar.Mind.PASSIVE:
						w.words("Is that your car?", 3.0)
			var was := moved
			if _roll(v * dt) and int(was * 1.5) != int(moved * 1.5):
				Sfx.play3d("step_gravel", global_position, -2.0, 0.1, 0.6)
		_alarm = maxf(0.0, _alarm - dt)
		_beep += dt
		var on := _alarm > 0.0 and fmod(_beep, 0.7) < 0.35
		_horn.target = 1.0 if on else 0.0
		for l in _lights:
			l.visible = on


## What he leaves you.
class Log extends Carryable:
	func _init() -> void:
		name = "ThankYouLog"
		item_name = "log"
		kind = "log"
		mass = 16.0

	func _ready() -> void:
		super._ready()
		add_child(Build.cyl(0.2, 2.4, ToonMat.make(Color(0.36, 0.35, 0.33)), Vector3.ZERO, Vector3(90, 0, 0), 12))
		for s: int in [-1, 1]:
			add_child(Build.cyl(0.18, 0.02, ToonMat.make(Color(0.86, 0.85, 0.82)), Vector3(0, 0, s * 1.2), Vector3(90, 0, 0), 12))
		var cs := CollisionShape3D.new()
		var s := CylinderShape3D.new()
		s.radius = 0.2
		s.height = 2.4
		cs.shape = s
		cs.rotation_degrees = Vector3(90, 0, 0)
		add_child(cs)
