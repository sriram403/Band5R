extends Node3D

## Take the windmill for a walk (notes/polish/03_puzzle_02_windmill.md, A): the storm has walked it off its four stones. One
## works the lever: wind in the fan rocks it. The other butts a leg that hangs in the air: it swings the way you face, bites
## where it lands, the weight moves onto it and the others follow.
## `Walk` is the whole walk in numbers, with nothing of the looks in it. Nothing knows an order or
## counts: which feet carry follows from the lean. The same sums in Python chose this way out of three: swinging one leg goes
## 17 m round a right angle in about 2 minutes, in about 3 with somebody clumsy at both ends (late, a fifth of the butts
## wrong); stiff legs turned about the ones that carry (the fridge) could not be steered there by the same players.
## The toy's own frame: flat snow at y = 0. The road is found by its Route, so the toy can stand anywhere beside one.


class Walk extends RefCounted:
	enum Is { WALKS, FALLS, LIES, RISES, HOME }
	const A := 4.0                    ## half the square its feet stand in
	const PULL := 0.67                ## 1/s2: g h / (1.33 h^2), its weight 11 m up
	const TIPS := A / 11.0            ## rad: leans past its own feet
	const SOFT := 0.014               ## rad the legs and the snow give before a foot leaves the ground
	const KEEPS := 0.86               ## of its swing, as the feet clap down
	const PUSH := 0.28                ## rad/s2, the fan at full speed: just more than its weight holds
	const SHAKE := 0.16               ## rad/s2 sideways, from the bent blade
	const UP_S := 1.6                 ## s the fan takes to full speed
	const DOWN_S := 1.1
	const FAN := 2.4                  ## rad/s at full speed
	const RUNS := 0.157               ## rad (9 degrees): it has to catch itself, and runs
	const OVER := 0.314               ## rad (18 degrees): it goes
	const GO := 14.0                  ## m/s it runs for each rad too far
	const CATCH := 6.0                ## how well running holds it up ...
	const TRIPS := 7.0                ## ... and for how many s, until its legs get mixed up
	const LIFT := 0.14                ## m: a foot higher than this is free
	const OUT := 1.7                  ## m a leg goes out of its place at most
	const SWING := 5.0                ## m/s a butted foot moves: late means a short step
	const DISH := 1.0                 ## m: so near a stone's middle the foot slides into its hollow
	const FALL_S := 2.4
	const LIE_S := 6.0
	const RISE_S := 7.0
	const CORNER: Array[Vector2] = [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]

	var state := Is.WALKS
	var c := Vector2.ZERO             ## its middle (x, z)
	var yaw := 0.0
	var lean := Vector2.ZERO          ## rad towards its own +x, +z; the fan pushes towards +z
	var rate := Vector2.ZERO
	var fan := 0.0                    ## 0..1
	var idle := 0.0                   ## the fan never slower than this
	var angle := 0.0                  ## of the fan
	var feet: Array[Vector2] = []     ## where each foot is, from above
	var goal: Array[Vector2] = []     ## where a butted one swings to
	var lift: Array[float] = [0.0, 0.0, 0.0, 0.0]
	var swung: Array[bool] = [false, false, false, false]
	var down: Array[bool] = [true, true, true, true]
	var on: Array[int] = [-1, -1, -1, -1]            ## the stone each foot stands on
	var stones: Array[Vector2] = []
	var blocked := Callable()         ## (foot, Vector2) -> something stands there
	var fall_to := Vector2.DOWN       ## the way it falls
	var tilt := 0.0                   ## rad while it falls, lies and gets up
	var rest := 1.45                  ## rad it lies at (the toy: on a roof it stops sooner)
	var t := 0.0                      ## s in this state
	var running := 0.0                ## s it has run
	var ran := 0.0                    ## m, all told
	var steps := 0
	var falls := 0
	var events: Array = []            ## [what, foot or -1, how much], read and emptied by the toy


	func _init() -> void:
		put(Vector2.ZERO, 0.0)

	func put(at: Vector2, yaw_: float) -> void:
		state = Is.WALKS
		c = at
		yaw = yaw_
		lean = Vector2.ZERO
		rate = Vector2.ZERO
		fan = 0.0
		running = 0.0
		tilt = 0.0
		_stand()

	func _stand() -> void:
		feet.clear()
		goal.clear()
		for k in 4:
			feet.append(home(k))
			goal.append(home(k))
			lift[k] = 0.0
			swung[k] = false
			down[k] = true
			on[k] = -1

	## As a turn about up does it: body to world, seen from above.
	static func turned(v: Vector2, a: float) -> Vector2:
		return Vector2(v.x * cos(a) + v.y * sin(a), -v.x * sin(a) + v.y * cos(a))

	func home(k: int) -> Vector2:
		return c + turned(CORNER[k] * A, yaw)

	## How far a butt swings this leg now: more lift, a longer step.
	func stride(k: int) -> float:
		return minf(1.6, 0.55 + 1.5 * lift[k])

	func walks_now() -> bool:
		return state == Is.WALKS

	## Wind now or not, by somebody who keeps it gentle (the one TAB left at the lever; a test's good player).
	func wants_wind(top := 0.096) -> bool:
		return rate.y > -0.004 and lean.y < top * 0.45 and lean.length() < top

	func tick(dt: float, wind: bool) -> void:
		t += dt
		fan = clampf(fan + (dt / UP_S if wind else -dt / DOWN_S), idle, 1.0)
		angle = wrapf(angle + fan * FAN * dt, -PI, PI)
		match state:
			Is.FALLS:
				var u := minf(1.0, t / FALL_S)
				tilt = lerpf(lean.length(), rest, u * u)      # from where it was: a foot caught on something trips it sooner
				fan = maxf(0.0, fan - dt * 0.5)
				if u >= 1.0:
					_go(Is.LIES)
					events.append(["down", -1, 0.0])
				return
			Is.LIES:
				if t > LIE_S:
					_go(Is.RISES)
					events.append(["rises", -1, 0.0])
				return
			Is.RISES:                     # winched up by its own fan
				fan = 0.8
				var u := minf(1.0, t / RISE_S)
				tilt = rest * (1.0 - smoothstep(0.0, 1.0, u))
				if u >= 1.0:
					fan = 0.0
					lean = Vector2.ZERO
					rate = Vector2.ZERO
					running = 0.0
					_stand()
					_go(Is.WALKS)
					events.append(["up", -1, 0.0])
				return
			Is.HOME:
				lean = lean.move_toward(Vector2.ZERO, dt * 0.2)
				rate = Vector2.ZERO
			_:
				_rock(dt)
				if state != Is.WALKS:
					return
		_lift()
		_land(dt)
		_follow(dt)

	func _go(to: Is) -> void:
		state = to
		t = 0.0

	## A stiff thing on a square foot: its weight pulls it back until it leans past its feet, each way by itself.
	func _rock(dt: float) -> void:
		var w := fan * fan
		var drive := Vector2(SHAKE * w * sin(angle), PUSH * w)
		for i in 2:
			var was: float = lean[i]
			rate[i] += (PULL * (was - TIPS * tanh(was / SOFT)) + drive[i]) * dt
			lean[i] += rate[i] * dt
			if was * lean[i] < 0.0:
				if absf(rate[i]) > 0.012:
					events.append(["clap", -1, absf(rate[i])])
				rate[i] *= KEEPS
			if absf(lean[i]) < SOFT:
				rate[i] *= 1.0 - 0.6 * dt
		var l := lean.length()
		if l > RUNS:
			if running <= 0.0:
				events.append(["run", -1, 0.0])
			running += dt
			var way := turned(lean / l, yaw)
			var by := way * (l - RUNS) * GO * dt
			for k in 4:
				if blocked.is_valid() and blocked.call(k, feet[k] + by) and not blocked.call(k, feet[k]):
					events.append(["hit", k, 1.0])
					events.append(["trip", k, 0.0])
					_fall(way)
					return
			for k in 4:
				feet[k] += by
				goal[k] += by
				on[k] = -1
			c += by
			ran += by.length()
			rate -= lean / l * (l - RUNS) * CATCH * maxf(0.0, 1.0 - running / TRIPS) * dt
		else:
			running = maxf(0.0, running - dt)
		if l > OVER:
			_fall(turned(lean / l, yaw))

	func _fall(way: Vector2) -> void:
		fall_to = way
		falls += 1
		tilt = lean.length()
		_go(Is.FALLS)
		events.append(["falls", -1, 0.0])

	## The feet on the far side of the lean leave the ground.
	func _lift() -> void:
		var low := INF
		for k in 4:
			lift[k] = -(CORNER[k] * A).dot(lean)
			if Plant.on("walk_wrong_feet"):
				lift[k] = -lift[k]
			low = minf(low, lift[k])
		for k in 4:
			lift[k] -= low

	func _land(dt: float) -> void:
		for k in 4:
			var free := lift[k] > LIFT
			if free and swung[k]:
				_move(k, feet[k].move_toward(goal[k], SWING * dt))
			if not free and not down[k]:
				if swung[k]:
					steps += 1
				on[k] = -1
				for s in stones.size():
					if feet[k].distance_to(stones[s]) < DISH and not s in on:
						on[k] = s
						feet[k] = stones[s]
						events.append(["stone", k, 0.0])
				events.append(["land", k, 1.0 if swung[k] else 0.0])
				swung[k] = false
				goal[k] = feet[k]
			elif free and down[k]:
				on[k] = -1
			down[k] = not free
		if state == Is.WALKS and stones.size() == 4 and not -1 in on:
			_go(Is.HOME)
			events.append(["home", -1, 0.0])

	func _move(k: int, to: Vector2) -> void:
		if blocked.is_valid() and blocked.call(k, to) and not blocked.call(k, feet[k]):
			if swung[k]:
				events.append(["hit", k, 0.0])
			swung[k] = false
			goal[k] = feet[k]
			return
		feet[k] = to

	## The body stands over the feet that carry; a free leg hangs back to its place.
	func _follow(dt: float) -> void:
		var sum := 0.0
		var bears: Array[float] = []
		for k in 4:
			bears.append(maxf(0.0, 1.0 - lift[k] / LIFT))
			sum += bears[k] + 0.025
		var mid := Vector2.ZERO
		var mid_home := Vector2.ZERO
		for k in 4:
			mid += (feet[k] * bears[k] + home(k) * 0.025) / sum
			mid_home += home(k) * (bears[k] + 0.025) / sum
		var along := 0.0
		var across := 0.0
		for k in 4:
			var a := home(k) - mid_home
			var b := feet[k] - mid
			along += bears[k] * a.dot(b) + 0.025 * a.length_squared()
			across += bears[k] * (a.y * b.x - a.x * b.y)
		var by := atan2(across, along)
		var ease_ := minf(1.0, 5.0 * dt)
		c = c.lerp(mid + turned(c - mid_home, by), ease_)
		yaw = wrapf(yaw + by * ease_, -PI, PI)
		for k in 4:
			if bears[k] <= 0.0 and not swung[k]:
				_move(k, feet[k].lerp(home(k), minf(1.0, 3.0 * dt)))

	## A head against leg k, `way` in the world. True: the leg swung.
	func butt(k: int, way: Vector2, hard := 0.012) -> bool:
		if state != Is.WALKS:
			return false
		rate += turned(way, -yaw) * hard              # it feels it, whatever the leg does
		if (lift[k] <= LIFT and not Plant.on("walk_butt_any")) or Plant.on("walk_stiff"):
			return false
		var out := feet[k] + way * stride(k) - home(k)
		goal[k] = home(k) + out.limit_length(OUT)
		swung[k] = true
		return true


## The looks of the windmill as it is in the game; only the lowest braces are left out, they would stand still while a leg
## swings out under them.
class Looks extends WindmillPower:
	func _build_lattice(steel: Material) -> void:
		var f := Node3D.new()
		f.name = "Lattice"
		tower.add_child(f)
		var light := ToonMat.make(Color(0.74, 0.75, 0.78), 0.008)
		var corner := func(k: int, y: float) -> Vector3:
			var h := lerpf(LEG_TOP, 0.85, (y - COLLAR_Y) / (WALK_Y - 0.2 - COLLAR_Y))
			return Vector3(h if k == 0 or k == 3 else -h, y, h if k < 2 else -h)
		var ys := []
		for i in 7:
			ys.append(lerpf(COLLAR_Y + 0.1, WALK_Y - 0.2, i / 6.0))
		for i in 7:
			for k in 4:
				_bar(f, corner.call(k, ys[i]), corner.call((k + 1) % 4, ys[i]), 0.055, steel)
				if i < 6:
					_bar(f, corner.call(k, ys[i]), corner.call(k, ys[i + 1]), 0.09, steel)
					_bar(f, corner.call(k, ys[i]), corner.call((k + 1) % 4, ys[i + 1]), 0.035, light)
					_bar(f, corner.call((k + 1) % 4, ys[i]), corner.call(k, ys[i + 1]), 0.035, light)
		for sx: float in [-0.7, 0.7]:
			_bar(f, Vector3(sx, WALK_Y + 2.05, -0.2), Vector3(0, WALK_Y + 3.6, 5.2), 0.03, light)
		Build.join(f)


const HUB := WindmillPower.HUB_Y
const TOP := WindmillPower.WALK_Y
const SOCKET_LEG := WindmillPower.CABLE_LEG
const START := Vector2(0, 0)
const START_YAW := 0.35               ## the fan blows it towards the road
const HOME := Vector2(11, -10)        ## the middle of its four stones, 15 m off
const HOME_YAW := 0.15
const HOUSE := Vector2(20, -5)
const DRUM := Vector2(-1.15, -0.9)     ## from the house's middle
const CABLE := 9.5                    ## m from the switch house
const LEVER := Vector2(-10.5, -2.5)
const ROAD_Z := 17.0
const VAN := Vector3(-4, 0.8, 10.6)
const FENCE := [Vector2(3.6, -17.5), Vector2(5.0, -12.6), Vector2(6.4, -8.4), Vector2(7.6, -4.3), Vector2(8.3, 0.2), Vector2(9.9, 4.6)]
const PRINTS := 400
const UNDER := 6.6                    ## m either side of the fallen head: under the fan
const WAKES := 3.0                    ## s
const SAYS := {
	"stop": ["Is that... a windmill?", "It's WALKING. Look at it!", "I'm not driving under that.", "You go first."],
	"under": ["I'm under it! I'm UNDER it!", "Don't drop it on me!"],
	"run": ["It's coming right at us!", "Go back! Go BACK!"],
	"fell": ["TIMBER!", "It's down! Is everybody all right?"],
	"up": ["It's getting up again...", "No. No way."],
	"hit": ["My car!", "Hey! Watch its feet!"],
	"home": ["Would you look at that. It's home!", "Nobody will believe me."],
	"later": ["So that's what made those footprints.", "Is it asleep now?"],
}

var walk := Walk.new()
var route: Route
var cars: Array[TrafficCar] = []
var van: Camper
var frame := Node3D.new()             ## stands at its middle, turned as it is
var tower: Node3D                     ## leans in it
var rotor: Node3D
var legs: Array[AnimatableBody3D] = []
var ladder: Ladder
var lit := false                      ## the lamp at the switch house
var plugged := false
var carrier: PlayerRig                ## who has the cable's end
var plug := Node3D.new()
var levers: Array[Node3D] = []
var riders := {}                      ## player -> true: on the walkway, carried along
var crushed := {}                     ## player -> s until they wake up
var shapes := 0                       ## people pressed into the snow so far
var trail := 0                        ## footprints so far
var flat := 0                         ## fence spans trampled
var out := {}                         ## car -> RoadPerson who got out to look
var knocked := 0                      ## people a foot sent flying
var _lever_t := 1.0
var _lever_by: PlayerRig
var _neck: AnimatableBody3D
var _leg_at: Array[Vector3] = []      ## each foot, in the tower's frame
var _last_print: Array[Vector2] = []
var _was := Transform3D.IDENTITY
var _solid := [[LEVER, 0.75], [HOUSE, 1.9]]
var _spans: Array = []
var _flying: Array[PlayerRig] = []
var _stood := {}                      ## car -> s it has stood for the windmill
var _clear_t := {}
var _later := {}
var _said := {}
var _count := {}
var _look := 0
var _ram_t := 0.0
var _creak_t := 0.0
var _home_t := -1.0
var _print_mesh: MultiMesh
var _rim_mesh: MultiMesh
var _wire: Array[MeshInstance3D] = []
var _cord: Array[MeshInstance3D] = []
var _lamp: MeshInstance3D
var _socket: Area3D
var _plug_zone: Area3D
var _whoosh: NoiseLoop
var _hum: NoiseLoop
var snow := ToonMat.make(Color(0.86, 0.86, 0.88))
var white := ToonMat.make(Color(0.90, 0.90, 0.92))
var grey := ToonMat.make(Color(0.52, 0.53, 0.56))
var black := ToonMat.make(Color(0.08, 0.08, 0.09))
var red := ToonMat.make(Color(0.85, 0.04, 0.04))
var dark := ToonMat.make(Color(0.25, 0.25, 0.27))
var glow := ToonMat.make(Color(1, 1, 1), 0.0, 0.4, Color(1.0, 0.95, 0.85) * 2.5)
var hollow := ToonMat.make(Color(0.36, 0.37, 0.43), 0.0)
var heap := ToonMat.make(Color(0.76, 0.76, 0.79), 0.0)


# --- the small map -----------------------------------------------------------------------

static func gym(b: GymBuilder) -> Node3D:
	Landscape.height_fn = func(_x: float, _z: float) -> float: return 0.0
	Landscape.EXTENT = 1200.0
	Landscape.setup(null, null, [], [])
	b.network = RoadNetwork.new()
	b.route = b._road("meadow_road", [Vector2(-300, ROAD_Z), Vector2(-100, ROAD_Z), Vector2(100, ROAD_Z), Vector2(300, ROAD_Z)], NAN, NAN)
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
	var field := ToonMat.make(Color(0.72, 0.72, 0.75)).duplicate() as StandardMaterial3D      # all of it under snow
	field.cull_mode = BaseMaterial3D.CULL_DISABLED
	for tile: MeshInstance3D in b.world.get_node("Terrain/TerrainMesh").get_children():
		tile.material_override = field
	b.world.add_child(Landscape.build_road(b.route, 0.0))
	b.world.add_child(Landscape.build_river())
	var toy: Variant = build(b.world, Transform3D.IDENTITY, b.route)
	# a few cars that go up and down the road
	for k in 5:
		var car := TrafficCar.new()
		car.name = "MeadowCar%d" % k
		car.look = [0, 4, 1, 5, 3][k]
		car.mind = (k % 5) as TrafficCar.Mind
		car.configure(b.route, 12, b.route.point_count() - 13, 30 + 50 * k, 1 if k % 2 == 0 else -1)
		car.set_temper(TrafficCar.Temper.NORMAL)
		b.world.add_child(car)
		toy.cars.append(car)
	b._world_edge()
	b.camper_spawn = Transform3D(Basis(Vector3.UP, -PI * 0.5), VAN)
	b.poi["camper_spawn"] = b.camper_spawn.origin
	b.player_spawns.append(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(LEVER.x - 1.35, 0.25, LEVER.y)))
	b.player_spawns.append(Transform3D(Basis(Vector3.UP, -PI * 0.5 - 0.15), Vector3(-7.2, 0.25, 1.6)))
	return b.world


## The windmill, its stones, lever, cable and switch house at a place of its own beside `r`.
static func build(parent: Node3D, at: Transform3D, r: Route) -> Node3D:
	var toy := new()
	toy.name = "WalkingWindmill"
	toy.transform = at
	toy.route = r
	parent.add_child(toy)
	return toy


func _ready() -> void:
	process_physics_priority = -5             # before the players: whoever rides is carried, then walks
	PlayerRig.puff_tint = Color(0.86, 0.87, 0.90, 0.6)
	_build_mill()
	_build_stones()
	_build_lever(self, Vector3(LEVER.x, 0, LEVER.y), -PI * 0.5)
	_build_lever(tower, Vector3(2.1, TOP, 2.9), 0.0)
	_build_house()
	_build_fence()
	_build_prints()
	walk.put(START, START_YAW)
	walk.blocked = _blocked
	for k in 4:
		_last_print.append(walk.feet[k])
		_leg_at.append(Vector3(Walk.CORNER[k].x * Walk.A, 0, Walk.CORNER[k].y * Walk.A))
	# the way it came in the night: the same prints, half snowed in
	for i in 7:
		var u := i / 7.0
		for k in 4:
			var p := HOME.lerp(START, u) + Walk.turned(Walk.CORNER[k] * Walk.A, lerpf(HOME_YAW, START_YAW, u))
			_print(p + Vector2(sin(i * 5.1 + k), cos(i * 3.7 + k * 2.0)) * 0.35, 0.8)
	_pose()
	_was = tower.global_transform
	_learn.call_deferred()


## The head-butt is known here.
func _learn() -> void:
	var st := get_tree().get_first_node_in_group("story") as Story
	if st != null:
		st.flags["headbutt"] = true


# --- what stands there -------------------------------------------------------------------

func _build_mill() -> void:
	add_child(frame)
	frame.name = "Mill"
	var w := Looks.new()
	w._off = dark
	w._build_tower()
	tower = w.tower
	rotor = w.rotor
	for l: AnimatableBody3D in w._legs:
		legs.append(l)
	w.remove_child(tower)
	frame.add_child(tower)
	w.free()                                  # the stones it was drawn on are not where it stands
	_neck = tower.get_node("TowerBody")
	for k in 4:
		legs[k].set_meta("on_headbutt", butt_leg.bind(k))
	# the bent blade is why it shakes
	(rotor.get_child(5) as Node3D).rotate_object_local(Vector3.RIGHT, 0.45)
	ladder = Ladder.make(tower, Vector3(0, 0.75, WindmillPower.LADDER_Z), TOP - 0.73, Vector3(0, 0, -1),
		Vector3(0, TOP + 0.02, WindmillPower.LADDER_Z - 1.3), "WindmillLadder")
	_whoosh = _noise(NoiseLoop.Kind.WIND, -3.0, Vector3(0, HUB - 6.0, WindmillPower.ROTOR_Z), tower, 90.0)
	_hum = _noise(NoiseLoop.Kind.HUM, -10.0, Vector3(HOUSE.x, 1.5, HOUSE.y), self, 40.0)
	# where the cable goes in, low on one leg
	var at := Vector3(0, -WindmillPower.COLLAR_Y * 0.5 + 0.75, 0)
	legs[SOCKET_LEG].add_child(Build.box(Vector3(0.44, 0.5, 0.44), white, at, Vector3.ZERO, "SocketBox"))
	legs[SOCKET_LEG].add_child(Build.cyl(0.09, 0.5, red, at, Vector3(90, 0, 0), 12, "SocketRing"))
	_socket = Build.interact_area(Vector3(1.1, 1.3, 1.1), at, "", _plug_in, "Socket")
	_socket.set_meta("prompt_fn", func(p: PlayerRig) -> String: return "Plug it in" if carrier == p else "Pull the plug" if plugged else "")
	legs[SOCKET_LEG].add_child(_socket)


func _noise(kind: NoiseLoop.Kind, db: float, at: Vector3, parent: Node3D, far: float) -> NoiseLoop:
	var n := NoiseLoop.new()
	n.kind = kind
	n.volume_db = db
	n.max_distance = far
	n.position = at
	parent.add_child(n)
	return n


func _build_stones() -> void:
	for k in 4:
		var p := HOME + Walk.turned(Walk.CORNER[k] * Walk.A, HOME_YAW)
		walk.stones.append(p)
		add_child(Build.solid_box(Vector3(1.9, 0.5, 1.9), grey, _at(p, -0.14), Vector3(0, rad_to_deg(HOME_YAW) + [3.0, -2.0, 5.0, 0.0][k], 0), "Stone%d" % k))
		add_child(Build.cyl(0.5, 0.02, dark, _at(p, 0.115), Vector3.ZERO, 14, "Hollow"))
		# its bolts were torn out with it
		for b in 3:
			var a := b * 2.1 + k
			add_child(Build.cyl(0.035, 0.28, black, _at(p, 0.2) + Vector3(cos(a) * 0.72, 0, sin(a) * 0.72), Vector3(25.0 * sin(a * 3.0), 0, 30.0 * cos(a * 2.0)), 6, "Bolt"))


## One on the ground with the whole windmill in view, one up on the walkway: there you feel it.
func _build_lever(parent: Node3D, at: Vector3, yaw: float) -> void:
	var base := Node3D.new()
	base.name = "Lever%d" % levers.size()
	base.position = at
	base.rotation.y = yaw
	parent.add_child(base)
	var stand := Vector3(0.42, 0.95, 0.42)
	base.add_child(Build.solid_box(stand, dark, Vector3(0, 0.475, 0)) if parent == self else Build.box(stand, dark, Vector3(0, 0.475, 0)))
	var pivot := Node3D.new()
	pivot.name = "Pivot"
	pivot.position = Vector3(0, 0.95, 0)
	base.add_child(pivot)
	pivot.add_child(Build.cyl(0.035, 0.75, red, Vector3(0, 0.37, 0), Vector3.ZERO, 8, "Handle"))
	pivot.add_child(Build.sphere(0.07, black, Vector3(0, 0.76, 0), Vector3.ONE, "Knob"))
	levers.append(pivot)
	var a := Build.interact_area(Vector3(0.9, 1.5, 0.9), Vector3(0, 1.05, 0), "", func(_p: PlayerRig) -> void: pass, "LeverArea")
	a.set_meta("prompt_fn", func(_p: PlayerRig) -> String: return "Hold for wind")
	a.set_meta("hold_fn", func(p: PlayerRig, _dt: float) -> void:
		_lever_t = 0.0
		_lever_by = p)
	base.add_child(a)


func _build_house() -> void:
	var h := Node3D.new()
	h.name = "SwitchHouse"
	h.position = _at(HOUSE)
	h.rotation.y = 1.45                       # its door looks at the stones and the meadow
	add_child(h)
	h.add_child(Build.solid_box(Vector3(2.2, 2.3, 1.9), white, Vector3(0, 1.15, 0), Vector3.ZERO, "Walls"))
	h.add_child(Build.solid_box(Vector3(2.6, 0.14, 2.3), dark, Vector3(0, 2.38, 0), Vector3(3, 0, 0), "Roof"))
	h.add_child(Build.sphere(1.25, snow, Vector3(0.05, 2.42, 0.0), Vector3(1.0, 0.2, 0.9), "RoofSnow"))
	h.add_child(Build.box(Vector3(0.85, 1.9, 0.05), dark, Vector3(-0.35, 0.97, -0.97), Vector3.ZERO, "Door"))
	h.add_child(Build.cyl(0.05, 1.3, black, Vector3(0.6, 3.0, -0.5), Vector3.ZERO, 8, "LampPost"))
	_lamp = Build.sphere(0.3, dark, Vector3(0.6, 3.8, -0.5), Vector3.ONE, "Lamp")
	h.add_child(_lamp)
	h.add_child(Build.cyl(0.5, 0.35, grey, Vector3(0.75, 0.55, -1.2), Vector3(90, 0, 0), 16, "Drum"))
	for k in 22:
		_wire.append(_piece())
	for k in 22:
		_cord.append(_piece())
	# the cable's end, where it tore off
	plug.name = "Plug"
	add_child(plug)
	plug.position = _at(HOUSE + Vector2(-6.2, 2.6), 0.12)
	plug.add_child(Build.cyl(0.1, 0.34, red, Vector3.ZERO, Vector3(90, 0, 0), 12, "Grip"))
	for s: int in [-1, 1]:
		plug.add_child(Build.cyl(0.02, 0.16, white, Vector3(0.045 * s, 0, -0.24), Vector3(90, 0, 0), 6, "Pin"))
	_plug_zone = Build.interact_area(Vector3(0.9, 0.9, 0.9), Vector3(0, 0.25, 0), "Take the cable", _take_plug, "PlugArea")
	plug.add_child(_plug_zone)


func _piece() -> MeshInstance3D:
	var m := Build.cyl(0.035, 1.0, black, Vector3.ZERO, Vector3.ZERO, 6, "Cable")
	add_child(m)
	return m


## Spans of posts and rails, each on its own, so each can be trodden flat.
func _build_fence() -> void:
	for i in FENCE.size() - 1:
		var a: Vector2 = FENCE[i]
		var b: Vector2 = FENCE[i + 1]
		var s := Node3D.new()
		s.name = "Span%d" % i
		var d := b - a
		s.position = _at(a)
		s.rotation.y = atan2(-d.x, -d.y)
		add_child(s)
		var l := d.length()
		var body := StaticBody3D.new()
		body.name = "SpanBody"
		s.add_child(body)
		body.add_child(_box(Vector3(0.14, 1.25, l), Vector3(0, 0.62, -l * 0.5)))
		for k in 2:
			s.add_child(Build.box(Vector3(0.13, 1.35 + 0.1 * sin(i * 3.0 + k), 0.13), dark, Vector3(0, 0.6, -l * (0.02 + 0.5 * k)), Vector3(3.0 * sin(i * 2.0 + k), 0, 4.0 * cos(i + k * 2.0)), "Post"))
		for y: float in [0.5, 0.95]:
			s.add_child(Build.box(Vector3(0.06, 0.1, l), grey, Vector3(0.05, y, -l * 0.5), Vector3(0.6 * sin(i * 4.0 + y), 0, 0), "Rail"))
		_spans.append({"a": a, "b": b, "node": s, "body": body, "flat": false})


func _box(size: Vector3, at: Vector3) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position = at
	return cs


func _build_prints() -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = 0.52
	disc.bottom_radius = 0.52
	disc.height = 0.02
	disc.radial_segments = 16
	var rim := TorusMesh.new()
	rim.inner_radius = 0.46
	rim.outer_radius = 0.78
	rim.rings = 16
	rim.ring_segments = 6
	_print_mesh = _many(disc, hollow)          # NOT SEEN in the game, cause unknown (2027-01-02): prints look like rings
	_rim_mesh = _many(rim, heap)


func _many(mesh: Mesh, mat: Material) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = PRINTS
	mm.visible_instance_count = 0
	var n := MultiMeshInstance3D.new()
	n.name = "Prints"
	n.multimesh = mm
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return mm


## A foot was here. They stay; only the oldest of hundreds goes.
func _print(p: Vector2, size := 1.0) -> void:
	var k := trail % PRINTS
	trail += 1
	var b := Basis(Vector3.UP, trail * 1.7)
	# a dark hole with a low heap round it: the heap must not stand higher than the hole is seen over
	_print_mesh.set_instance_transform(k, Transform3D(b.scaled(Vector3(size, 1, size)), _at(p, 0.05 + 0.0004 * (k % 20))))
	_rim_mesh.set_instance_transform(k, Transform3D(b.scaled(Vector3(size, 0.25 * size, size)), _at(p, 0.035)))
	_print_mesh.visible_instance_count = mini(trail, PRINTS)
	_rim_mesh.visible_instance_count = mini(trail, PRINTS)


## From above to the toy's frame, and back.
func _at(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)


func _flat(world: Vector3) -> Vector2:
	var l := to_local(world)
	return Vector2(l.x, l.z)


func _way(world: Vector3) -> Vector2:
	var l := global_basis.inverse() * world
	return Vector2(l.x, l.z).normalized()


# --- every tick --------------------------------------------------------------------------

func _physics_process(dt: float) -> void:
	if van == null:
		van = get_tree().get_first_node_in_group("camper") as Camper
		if van != null:                       # falls over it, rests on its roof: never throws it about
			_neck.add_collision_exception_with(van)
	_lever_t += dt
	_rests()
	walk.idle = 0.3 if plugged or walk.state == Walk.Is.HOME else 0.0
	walk.tick(dt, _wind())
	_pose()
	_carry(dt)
	_answers()
	_rammed(dt)
	_cable(dt)
	_wake(dt)
	_sounds(dt)
	_look += 1
	if _look % 4 == 0:
		_traffic(dt * 4.0)
		_tread_all()
		_lines()


## Somebody has the lever down. The one TAB left standing at it works it by themselves, gently: alone it goes on too, slower.
func _wind() -> bool:
	if _lever_t > 0.1 or not is_instance_valid(_lever_by):
		return false
	if _lever_by.dev != null and not _lever_by.dev.active and not Plant.on("walk_tab_holds"):
		return walk.wants_wind()
	return true


func _pose() -> void:
	frame.position = _at(walk.c)
	frame.rotation.y = walk.yaw
	var up := walk.state in [Walk.Is.WALKS, Walk.Is.HOME]
	if up:
		var l := walk.lean.length()
		if l > 0.0001:
			var d := Vector3(walk.lean.x, 0, walk.lean.y) / l
			tower.transform = Transform3D(Basis(Vector3.UP.cross(d).normalized(), l), Vector3.UP * _reach(Vector2(d.x, d.z)) * sin(l))
		else:
			tower.transform = Transform3D.IDENTITY
	else:
		var d := Walk.turned(walk.fall_to, -walk.yaw)
		var pivot := Vector3(d.x, 0, d.y) * _reach(d)
		var turn := Basis(Vector3.UP.cross(Vector3(d.x, 0, d.y)).normalized(), walk.tilt)
		tower.transform = Transform3D(turn, pivot) * Transform3D(Basis(), -pivot)
	rotor.rotation.z = walk.angle
	# the legs: fast at the collar, the foot where the walk has it
	var back := tower.global_transform.affine_inverse()
	for k in 4:
		var foot := Vector3(Walk.CORNER[k].x * Walk.A, 0, Walk.CORNER[k].y * Walk.A)
		if up:
			foot = back * to_global(_at(walk.feet[k], walk.lift[k]))
		_leg_at[k] = _leg_at[k].lerp(foot, 0.45)
		var top := Vector3(Walk.CORNER[k].x, 0, Walk.CORNER[k].y) * WindmillPower.LEG_TOP + Vector3.UP * WindmillPower.COLLAR_Y
		var along := (top - _leg_at[k]).normalized()
		legs[k].transform = Transform3D(Basis(Quaternion(Vector3.UP, along)), _leg_at[k] + along * 4.0)
	# nothing of it is solid while it comes down or gets up: who is under it is told by _lands
	var solid := 1 if walk.state != Walk.Is.FALLS and walk.state != Walk.Is.RISES else 0
	if _neck.collision_layer != solid:
		_neck.collision_layer = solid
		for l in legs:
			l.collision_layer = solid
		ladder.collision_layer = 4 if up else 0


## m from its middle to the edge it tips over, that way.
func _reach(d: Vector2) -> float:
	return Walk.A * (absf(d.x) + absf(d.y))


## Whoever stands on the walkway goes along with it.
func _carry(dt: float) -> void:
	var now := tower.global_transform
	var by := now * _was.affine_inverse()
	var spin := wrapf(now.basis.get_euler().y - _was.basis.get_euler().y, -PI, PI) if walk.walks_now() else 0.0
	var back := _was.affine_inverse()
	_was = now
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		var l := back * p.global_position
		var on: bool = p.seat == null and p.ladder == null and absf(l.x) < WindmillPower.WALK_HALF + 0.3 \
			and l.z > WindmillPower.WALK_FRONT - 0.3 and l.z < WindmillPower.WALK_BACK + 0.3 and l.y > TOP - 0.4 and l.y < TOP + 2.6
		if on and not riders.has(p):
			riders[p] = p.platform_floor_layers
			p.platform_floor_layers = 0          # carried here, not by the physics as well
		elif not on and riders.has(p):
			p.platform_floor_layers = riders[p]
			riders.erase(p)
			if p.seat == null and p.ladder == null:
				p.nudge((by * p.global_position - p.global_position) / dt * 0.8)
		if not on:
			continue
		if walk.state == Walk.Is.FALLS:          # its floor is not solid now
			l.y = maxf(l.y, TOP + 0.02)
			p.velocity = Vector3.ZERO
		p.global_position = now * l
		p.yaw = wrapf(p.yaw + spin, -PI, PI)
		if walk.state == Walk.Is.FALLS and walk.tilt > 0.7:
			# off with a long flight into the snow
			p.platform_floor_layers = riders[p]
			riders.erase(p)
			var d := global_basis * _at(walk.fall_to)
			p.knock(d * 15.0 + Vector3.UP * 3.0)
			_flying.append(p)
	for p: PlayerRig in _flying.duplicate():
		if p.is_on_floor() and p.global_position.y - global_position.y < 1.0:
			_flying.erase(p)
			_press(p.global_position, p.yaw)


# --- the legs ----------------------------------------------------------------------------

func butt_leg(p: PlayerRig, k: int) -> void:
	var at := p.head.global_position - p.head.global_basis.z * 0.95
	var swings := walk.butt(k, _way(-p.global_basis.z))
	Sfx.play3d("hit_metal_heavy" if swings else "hit_metal", at, 1.0 if swings else -3.0)
	ButtFx.impact(at, true, "CLANG!" if swings else "CLONK")
	if swings:
		Sfx.play3d("creak", at, 2.0)


## With the van it works as well: a leg in the air flies, one on the ground shakes the lot.
func _rammed(dt: float) -> void:
	_ram_t -= dt
	if van == null or _ram_t > 0.0 or van.linear_velocity.length() < 2.5:
		return
	for k in 4:
		var l := van.to_local(to_global(_at(walk.feet[k], 0.5)))
		if absf(l.x) < 1.7 and absf(l.z) < 4.1 and walk.lift[k] < 1.0:
			_ram_t = 1.2
			walk.butt(k, _way(van.linear_velocity), 0.05)
			Sfx.play3d("bang", to_global(_at(walk.feet[k], 1.0)), 4.0)
			return


## Does something stand where this foot wants to go? Fences do not count: those it treads down.
func _blocked(_k: int, p: Vector2) -> bool:
	for s: Array in _solid:
		if p.distance_to(s[0]) < float(s[1]):
			return true
	var w := to_global(_at(p, 0.6))
	if van != null:
		var l := van.to_local(w)
		if absf(l.x) < 1.5 and absf(l.z + TrafficCar.VAN_MID) < TrafficCar.VAN_HALF + 0.4:
			return true
	return _car_at(w) != null and not Plant.on("walk_through_cars")


func _car_at(w: Vector3) -> TrafficCar:
	for car in cars:
		if car.visible and car.global_position.distance_squared_to(w) < 64.0:
			var l := car.to_local(w)
			if absf(l.x) < car.half_width + 0.4 and absf(l.z) < car.body_half + 0.4:
				return car
	return null


# --- what answers ------------------------------------------------------------------------

func _answers() -> void:
	var list := walk.events
	walk.events = []
	for e: Array in list:
		var k: int = e[1]
		match e[0]:
			"clap": _clap(float(e[2]))
			"land": _landed(k, float(e[2]) > 0.0)
			"stone":
				Sfx.play3d("latch", to_global(_at(walk.feet[k])), 6.0)
				Sfx.play3d("hit_metal_heavy", to_global(_at(walk.feet[k])), 4.0)
			"hit": _hit(k)
			"run":
				Sfx.play3d("groan", to_global(_at(walk.c, 7.0)), 6.0)
				_shout("run")
			"falls":
				Sfx.play3d("groan", to_global(_at(walk.c, 7.0)), 8.0)
				Sfx.play3d("creak", to_global(_at(walk.c, 15.0)), 8.0)
				for p: PlayerRig in get_tree().get_nodes_in_group("player"):
					if p.ladder == ladder:
						p.ladder = null
			"down": _lands()
			"rises":
				Sfx.play3d("creak", to_global(_at(walk.c, 2.0)), 8.0)
				_shout("up")
			"up": _clap(0.14)
			"home": _came_home()


## Its feet come down: the ground jumps, snow flies, loose things rattle.
func _clap(hard: float) -> void:
	var at := to_global(_at(walk.c))
	var loud := clampf(hard / 0.14, 0.15, 1.4)
	Sfx.play3d("bang", at, lerpf(-14.0, 6.0, loud), 0.1, 0.7)
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		var d := p.global_position.distance_to(at)
		if d < 35.0 and p.seat == null:
			p._shake_t = maxf(p._shake_t, 0.16 * loud * (1.0 - d / 45.0))
	if loud > 0.4:
		for k in 4:
			if walk.lift[k] < 0.3:
				PlayerRig._dust_puff(to_global(_at(walk.feet[k], 0.2)), 4.0 + 10.0 * loud)
		for s: Dictionary in _spans:
			if not s["flat"] and randf() < 0.3 * loud:
				Sfx.play3d("hit_wood", (s["node"] as Node3D).global_position, -14.0)


func _landed(k: int, stepped: bool) -> void:
	var p := walk.feet[k]
	if p.distance_to(_last_print[k]) > 0.35:
		_last_print[k] = p
		_print(p)
	if stepped:
		Sfx.play3d("step_gravel", to_global(_at(p)), 4.0, 0.1, 0.5)
		PlayerRig._dust_puff(to_global(_at(p, 0.2)), 14.0)
	_kick(k)


## Too near a foot that comes down or runs past: out of the way with you.
func _kick(k: int) -> void:
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		if p.seat != null or p.knocked_t > 0.0 or p.global_position.y - global_position.y > 1.5:
			continue
		var d := _flat(p.global_position) - walk.feet[k]
		if d.length() < 0.62:
			knocked += 1
			p.knock(global_basis * _at(d.normalized() if d.length() > 0.05 else Vector2.RIGHT) * 3.5 + Vector3.UP * 2.0)


## A foot against the van, a car, the lever or the house: it stops there, and that thing knows it.
func _hit(k: int) -> void:
	var at := to_global(_at(walk.feet[k], 0.8))
	Sfx.play3d("hit_metal_heavy", at, 6.0)
	ButtFx.impact(at, true, "BONG")
	if van != null and van.global_position.distance_to(at) < 6.0:
		van.thump(at, (van.global_position - at).normalized())
	for car in cars:
		if car.visible and car.global_position.distance_to(at) < 4.5:
			car.honk()
			_say(car, "hit", true)


## The fan sweeps the snow or a roof; the legs and the neck lie high enough to walk under.
func _rests() -> void:
	if walk.state != Walk.Is.FALLS:
		return
	walk.rest = 1.45
	var from := _pivot()
	var things: Array[Node3D] = []
	for car in cars:
		things.append(car)
	if van != null:
		things.append(van)
	for n in things:
		var d := _flat(n.global_position) - from
		var along := d.dot(walk.fall_to)
		if n.visible and along > HUB - 8.0 and along < HUB + 8.0 and (d - walk.fall_to * along).length() < UNDER + 1.5:
			walk.rest = minf(walk.rest, PI * 0.5 - asin(clampf(4.6 / along, 0.0, 0.6)))


func _pivot() -> Vector2:
	return walk.c + walk.fall_to * _reach(Walk.turned(walk.fall_to, -walk.yaw))


func _lands() -> void:
	var from := _pivot()
	var head := to_global(_at(from + walk.fall_to * HUB))
	Sfx.play3d("bang", head, 12.0)
	Sfx.play3d("hit_metal_heavy", head, 10.0)
	for i in 5:
		PlayerRig._dust_puff(to_global(_at(from + walk.fall_to * (HUB - 8.0 + i * 4.0), 0.5)), 40.0)
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		p._shake_t = maxf(p._shake_t, 0.4)
		if p.seat != null or p.global_position.y - global_position.y > 2.0:      # in the van, or still flying
			continue
		var d := _flat(p.global_position) - from
		var along := d.dot(walk.fall_to)
		if along > HUB - 7.0 and along < HUB + 7.0 and (d - walk.fall_to * along).length() < UNDER and not Plant.on("walk_soft"):
			_press(p.global_position, p.yaw)
			p.drop_held()
			p.whiteout = 1.0
			p.taken_hold = WAKES + 1.0
			crushed[p] = WAKES
	if van != null:
		var d := _flat(van.global_position) - from
		var along := d.dot(walk.fall_to)
		if along > HUB - 9.0 and along < HUB + 9.0 and (d - walk.fall_to * along).length() < UNDER + 1.5:
			van.thump(van.global_position + Vector3.UP * 2.0, global_basis * _at(walk.fall_to))
	_shout("fell")


## They wake up beside it and look at their own shape in the snow (the user's pick).
func _wake(dt: float) -> void:
	for p: PlayerRig in crushed.keys():
		crushed[p] -= dt
		if crushed[p] > 0.0:
			continue
		crushed.erase(p)
		var from := _pivot()
		var was := _flat(p.global_position)
		var d := was - from
		var along := d.dot(walk.fall_to)
		var side := d - walk.fall_to * along
		var dir := side.normalized() if side.length() > 0.3 else walk.fall_to.orthogonal()
		# on its back or face only the walkway reaches the ground; on its side the fan and the tail do. Near enough to see the shape
		var flat_down := absf(Walk.turned(walk.fall_to, -walk.yaw).y) > 0.7
		var to := from + walk.fall_to * along + dir * maxf(WindmillPower.WALK_HALF + 1.2 if flat_down else UNDER + 1.2, side.length() + 1.6)
		p.global_position = to_global(_at(to, 0.15))
		p.velocity = Vector3.ZERO
		var look := global_basis * _at(was - to)
		p.yaw = atan2(-look.x, -look.z)
		p.pitch = -0.25
		p.eye_height = 0.35                    # up out of the snow
		p.whiteout = 0.0
		p.taken_hold = 0.0
		p.reset_physics_interpolation()
		Sfx.play3d("gasp", p.head.global_position, 0.0)
		PlayerRig._dust_puff(p.global_position + Vector3.UP * 0.3, 8.0)


## Somebody's shape, arms and legs out. It stays.
func _press(world: Vector3, yaw: float) -> void:
	shapes += 1
	var n := Node3D.new()
	n.name = "Shape%d" % shapes
	add_child(n)
	n.position = _at(_flat(world), 0.0)
	n.rotation.y = yaw
	for layer: Array in [[heap, 0.045, 0.14], [hollow, 0.07, 0.0]]:
		var mat: Material = layer[0]
		var y: float = layer[1]
		var more: float = layer[2]
		n.add_child(Build.cyl(0.2 + more, 0.02, mat, Vector3(0, y, -0.72), Vector3.ZERO, 14, "Head"))
		n.add_child(Build.box(Vector3(0.5 + more * 2.0, 0.02, 0.75 + more * 2.0), mat, Vector3(0, y, -0.15), Vector3.ZERO, "Body"))
		for s: int in [-1, 1]:
			n.add_child(Build.box(Vector3(0.72 + more, 0.02, 0.17 + more * 2.0), mat, Vector3(0.52 * s, y, -0.45), Vector3(0, 28.0 * s, 0), "Arm"))
			n.add_child(Build.box(Vector3(0.2 + more * 2.0, 0.02, 0.85 + more), mat, Vector3(0.27 * s, y, 0.6), Vector3(0, 17.0 * s, 0), "Leg"))
	PlayerRig._dust_puff(world + Vector3.UP * 0.3, 20.0)


# --- the fence ---------------------------------------------------------------------------

func _tread_all() -> void:
	for s: Dictionary in _spans:
		if s["flat"]:
			continue
		var hit := false
		if walk.state == Walk.Is.LIES:
			var from := _pivot()
			for m: float in [0.0, 18.0, 21.0, 24.0, 27.0]:
				hit = hit or _from_span(s, from + walk.fall_to * m) < (1.0 if m < 1.0 else 5.0)
		else:
			for k in 4:
				hit = hit or (walk.lift[k] < 1.2 and _from_span(s, walk.feet[k]) < 0.55)
		if hit:
			_tread(s)


func _from_span(s: Dictionary, p: Vector2) -> float:
	return Geometry2D.get_closest_point_to_segment(p, s["a"], s["b"]).distance_to(p)


func _tread(s: Dictionary) -> void:
	s["flat"] = true
	flat += 1
	(s["body"] as StaticBody3D).collision_layer = 0
	var n := s["node"] as Node3D
	var mid: Vector2 = (s["a"] + s["b"]) * 0.5
	var away := n.basis.inverse() * _at(mid - walk.c)
	var tw := n.create_tween()
	tw.tween_property(n, "rotation:z", deg_to_rad(-86.0 if away.x > 0.0 else 86.0), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Sfx.play3d("crack", n.global_position, 4.0)
	Sfx.play3d("hit_wood_heavy", n.global_position, 2.0)
	PlayerRig._dust_puff(to_global(_at(mid, 0.3)), 14.0)


# --- the cable and the lamp --------------------------------------------------------------

func _take_plug(p: PlayerRig) -> void:
	if carrier == null and not plugged and p.held == null:
		carrier = p
		Sfx.play3d("pickup", plug.global_position)


func _plug_in(p: PlayerRig) -> void:
	if plugged:
		plugged = false
		carrier = p if p.held == null else null
		Sfx.play3d("latch", plug.global_position)
	elif carrier == p:
		carrier = null
		plugged = true
		Sfx.play3d("latch", _socket.global_position, 4.0)
		_spark(_socket.global_position)


func _spark(at: Vector3) -> void:
	ButtFx.impact(at, true, "BZZT")
	Sfx.play3d("sting", at, -6.0)


func _cable(_dt: float) -> void:
	var drum := HOUSE + DRUM
	_plug_zone.collision_layer = 4 if carrier == null and not plugged else 0
	if carrier != null:
		var p := carrier
		if not is_instance_valid(p):
			carrier = null
		elif p.seat != null or p.ladder != null or p.knocked_t > 0.0 or p.taken_hold > 0.0 or p.held != null or p.dev.just_pressed("drop"):
			carrier = null
			plug.position = _at(_flat(p.global_position - p.global_basis.z * 0.5), 0.12)
			Sfx.play3d("drop", plug.global_position)
		else:
			# the cable is as long as it is: it holds you back
			var d := _flat(p.global_position) - drum
			if d.length() > CABLE:
				var l := to_local(p.global_position)
				var to := drum + d.normalized() * CABLE
				p.global_position = to_global(Vector3(to.x, l.y, to.y))
			plug.global_transform = Transform3D(Basis(Vector3.UP, p.yaw), p.head.global_position - p.head.global_basis.z * 0.6 + p.global_basis.x * 0.22 + Vector3.DOWN * 0.38)
	elif plugged:
		plug.global_transform = Transform3D(_socket.global_basis.orthonormalized(), _socket.global_position)
		if _flat(plug.global_position).distance_to(drum) > CABLE + 1.2:
			# walked on with its plug in: out it comes
			plugged = false
			_spark(plug.global_position)
			var d := _flat(plug.global_position) - drum
			plug.position = _at(drum + d.normalized() * CABLE, 0.12)
			plug.rotation = Vector3.ZERO
	_rope(_wire, _at(drum, 0.55), plug.position, CABLE)
	# the cord from the lever to the windmill's collar
	var collar := to_local(tower.to_global(Vector3(0, WindmillPower.COLLAR_Y, 0)))
	_rope(_cord, _at(LEVER, 0.9), collar, _at(LEVER, 0.9).distance_to(collar) + 0.6)
	var now := (plugged or walk.state == Walk.Is.HOME) and walk.fan > 0.15
	if now != lit:
		lit = now
		_lamp.material_override = glow if lit else dark
		Sfx.play3d("bong" if lit else "latch", _lamp.global_position, 4.0)
		print("[walk] the lamp is %s (%s)" % ["on" if lit else "off", "on its stones" if walk.state == Walk.Is.HOME else "by the cable"])
		if lit and _home_t < 0.0:
			_home_t = 0.0
			_shout("home")


func _rope(pieces: Array[MeshInstance3D], a: Vector3, b: Vector3, length: float) -> void:
	var slack := sqrt(maxf(0.0, length * length - a.distance_squared_to(b))) * 0.35
	var side := Vector3.UP.cross(b - a).normalized()
	var last := a
	for i in pieces.size():
		var u := float(i + 1) / pieces.size()
		var p := a.lerp(b, u) + (Vector3.DOWN + side * 0.5 * sin(u * 9.0)) * slack * sin(u * PI)
		p.y = maxf(p.y, 0.04)
		var d := p - last
		if d.length() > 0.001:
			pieces[i].transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())).scaled_local(Vector3(1, d.length(), 1)), (p + last) * 0.5)
		last = p


func _came_home() -> void:
	var at := to_global(_at(walk.c))
	Sfx.play3d("bang", at, 10.0)
	Sfx.play3d("bell", at + Vector3.UP * 8.0, 6.0)
	for k in 4:
		PlayerRig._dust_puff(to_global(_at(walk.feet[k], 0.3)), 24.0)
	print("[walk] home after %d steps, %d falls, %.0f m run" % [walk.steps, walk.falls, walk.ran])


func _sounds(dt: float) -> void:
	_whoosh.target = walk.fan
	_hum.target = 0.7 if lit else 0.0
	var l := walk.lean.length()
	_creak_t -= dt
	if walk.walks_now() and l > 0.05 and _creak_t <= 0.0:
		_creak_t = lerpf(1.6, 0.5, clampf(l / Walk.OVER, 0.0, 1.0))
		Sfx.play3d("creak", to_global(_at(walk.c, 9.0)), lerpf(-8.0, 6.0, clampf(l / Walk.OVER, 0.0, 1.0)), 0.05, 0.7 + l * 2.0)
	# whoever holds a lever has the windmill in their hand: it kicks with the lean
	for v in levers:
		v.rotation.x = lerpf(v.rotation.x, (0.75 if _lever_t < 0.1 else -0.45) + walk.lean.y * 1.6, minf(1.0, dt * 12.0))
	if walk.running > 0.0 and l > Walk.RUNS:
		for k in 4:
			_kick(k)


# --- the road ----------------------------------------------------------------------------

## Where something of it stands or lies on the road: route samples.
func _on_road() -> Array[float]:
	var at: Array[Vector2] = []
	if walk.state in [Walk.Is.WALKS, Walk.Is.HOME]:
		at.assign(walk.feet)
		if walk.running > 0.0:                 # on its way there: they see it come
			for p in walk.feet:
				at.append(p + Walk.turned(walk.lean.normalized(), walk.yaw) * 3.0)
	else:
		for m in range(0, 31, 3):
			at.append(_pivot() + walk.fall_to * float(m))
	var list: Array[float] = []
	for p in at:
		var w := to_global(_at(p))
		var n := route.nearest(w.x, w.z)
		if int(n["index"]) >= 0 and float(n["dist"]) < Landscape.ROAD_HALF + 1.4:
			list.append(float(n["index"]))
	return list


## They stop for it, one in front gets out to look, and back in when it has gone.
func _traffic(dt: float) -> void:
	var at: Array[float] = []
	if not Plant.on("walk_cars_blind"):
		at = _on_road()
	for car in cars:
		var near := INF
		for i in at:
			var m := (i - car.progress) * float(car.direction) * Route.SAMPLE_SPACING - car.body_half - 1.2
			if m > -1.5:
				near = minf(near, m)
		var halts: bool = near < car.speed * car.speed / 11.0 + 5.0
		if halts or out.has(car):
			car.scare = 0.4
			if car.mood != null:
				car._drop_mood()               # the windmill comes before whoever stands there
		if halts and car.speed < 0.3:
			_stood[car] = float(_stood.get(car, 0.0)) + dt
		elif not halts:
			_stood[car] = 0.0
		_clear_t[car] = 0.0 if halts else float(_clear_t.get(car, 0.0)) + dt
		if out.has(car):
			_looks_on(car, dt)
		elif float(_stood.get(car, 0.0)) > 2.0 and near < 9.0 and car._turn < 0.0:
			if _under(car):
				_say(car, "under")
			else:
				_gets_out(car)


## Between its legs.
func _under(car: TrafficCar) -> bool:
	return walk.walks_now() and _flat(car.global_position).distance_to(walk.c) < Walk.A


func _door(car: TrafficCar) -> Vector3:
	return car.to_global(Vector3(car.half_width + 0.5, 0, -0.1))


func _gets_out(car: TrafficCar) -> void:
	var who := RoadPerson.make(cars.find(car))
	add_child(who)
	who.global_position = _door(car)
	who.goal = car.to_global(Vector3(car.half_width + 0.7, 0, -car.body_half - 0.9))
	who.does = [RoadPerson.Does.SCRATCH, RoadPerson.Does.SHRUG, RoadPerson.Does.STAND][cars.find(car) % 3]
	out[car] = who
	Sfx.play3d("door_open", who.global_position)
	_say(car, "stop", true)


func _looks_on(car: TrafficCar, dt: float) -> void:
	var who := out[car] as RoadPerson
	who.gaze = to_global(_at(walk.c))
	var leaves: bool = float(_clear_t[car]) > 1.5
	if leaves and who.there():
		if who.global_position.distance_to(_door(car)) < 0.4:
			who.queue_free()
			out.erase(car)
			Sfx.play3d("door_close", car.global_position)
			return
		who.goal = _door(car)
	# never under a foot
	for k in 4:
		var d := _flat(who.global_position) - walk.feet[k]
		if d.length() < 1.2:
			who.global_position += global_basis * _at(d.normalized()) * 3.0 * dt
	who.tick(dt, func(p: Vector3) -> float: return Landscape.ground(p.x, p.z))


func _say(car: TrafficCar, about: String, now := false) -> void:
	if not now and float(_said.get(about, 0.0)) > GameClock.ms():
		return
	_said[about] = GameClock.ms() + 9000.0
	var n := int(_count.get(about, 0))
	_count[about] = n + 1
	var lines: Array = SAYS[about]
	var who := out.get(car) as RoadPerson
	CarBubble.say(car, lines[n % lines.size()], 3.5, car.to_local(who.global_position + Vector3.UP * 1.6) if who != null else Vector3.ZERO, 2)


## The nearest driver who sees it.
func _shout(about: String) -> void:
	var best: TrafficCar = null
	for car in cars:
		if car.visible and CarBubble.near(car) and (best == null or _flat(car.global_position).distance_to(walk.c) < _flat(best.global_position).distance_to(walk.c)):
			best = car
	if best != null:
		_say(best, about)
		best.honk()


## Once more, later: whoever drives by when it is over has his word about it, each once.
func _lines() -> void:
	if _home_t < 0.0:
		return
	_home_t += get_physics_process_delta_time() * 4.0
	for car in cars:
		if _home_t > 10.0 and not _later.has(car) and not out.has(car) and car.visible and CarBubble.near(car):
			_later[car] = true
			_say(car, "later", true)
			car.honk()
