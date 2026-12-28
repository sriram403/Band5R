class_name TrafficYard
extends Node3D

## The traffic by itself (the user, 2026-12-25: "make a demo build like a gym, have a lot of cars, let me understand
## what you have built"). The game's own traffic code (Traffic, TrafficCar, Turning, JunctionJam) on a short lane with
## five side roads, A to E. Over every car: its number, what it is doing and whom it waits for; red once it is stuck.
## The board counts what goes wrong, and the log gets a line for each. Started by TrafficDemo.bat (gym "traffic_yard").
## Not here: the nails, the station, the feeder that brings cars out of sight to where the players are.

const LANE := [Vector2(-350, 4), Vector2(-200, -4), Vector2(-60, 4), Vector2(60, -4), Vector2(200, 4), Vector2(350, 0)]
## The game's names (its code asks for them): [road, sample, side, bend]
const SIDE_ROADS := {
	"home": ["home_lane", 16, 1.0, 1.0],
	"town_west": ["home_lane", 96, -1.0, -1.0],
	"town_east": ["home_lane", 156, -1.0, 1.0],
	"town_end": ["home_lane", 232, 1.0, -1.0],
	"mill": ["home_lane", 338, 1.0, -1.0],
}
const LETTER := {"home": "A", "town_west": "B", "town_east": "C", "town_end": "D", "mill": "E"}
const TABLE := [
	["home_lane", "home", "mill", 6, "TownCar%d", 0],
	["home_lane", "town_west", "town_end", 3, "TownCar%d", 0, 6],
	["home_lane", "home", "mill", 3, "SlowCar%d", 1],
	["home_lane", "home", "mill", 3, "FastCar%d", 2],
	["home_lane", "town_east", "mill", 3, "LaneCar%d", 0],
]
const DESK_AT := 190              ## the lane's sample the players start beside
const STUCK := 8.0                ## s standing still on the road that count as stuck
const TOUCH := 0.05               ## m two cars are inside each other


## What Traffic and Turning ask of the level builder.
class Site extends RefCounted:
	const TOWN_FUEL := Vector3(9000, 0, 9000)       # no station here
	var TURNINGS := SIDE_ROADS
	var network: RoadNetwork
	var world: Node3D
	var from: LevelBuilder

	func _road(nm: String, pts, pin_a: float, pin_b: float, surface := "asphalt", grade := 0.0) -> Route:
		return from._road(nm, pts, pin_a, pin_b, surface, grade)


var traffic: Traffic
var lane: Route
var numbers := {}                 ## car -> its number
var labels := {}
var still := {}                   ## car -> s it has stood
var reported := {}                ## car -> it is in the log already
var touching := {}                ## "a b" -> true while they overlap
var stuck_times := 0
var touches := 0
var longest := 0.0
var names_on := true
var held := false
var share := 1.0                  ## of the cars
var _board: Label3D
var _first: JunctionJam            ## the knot of three
var _puzzles := {}                ## "level number" -> KnotPuzzle
var _next := {}
var _shown := ""                  ## the junction at D, for the board
var _t := 0.0


static func site(b: LevelBuilder) -> Site:
	var s := Site.new()
	s.from = b
	s.network = b.network
	return s


static func open(b: LevelBuilder, s: Site) -> TrafficYard:
	s.world = b.world
	var y := TrafficYard.new()
	y.name = "TrafficYard"
	b.world.add_child(y)
	y.lane = b.network.road("home_lane")
	y.traffic = Traffic.build(b.world, b.network, TABLE, s)
	y.traffic.flow = false        # nobody is moved about: what you see is what they do
	b.traffic = y.traffic
	y.traffic.jam.few = true
	y._first = y.traffic.jam
	y._signs()
	y._desk()
	y._number()
	y._spread()
	return y


## Beside the lane: `along` samples from the desk, `out` m from the middle.
func spot(along: float, out: float) -> Vector3:
	var i := DESK_AT + int(along)
	var p := lane.point(i) - lane.right(i) * out
	p.y = Landscape.ground(p.x, p.z)
	return p


func _signs() -> void:
	var post := ToonMat.make(Color(0.12, 0.12, 0.13))
	for k: String in SIDE_ROADS:
		var t: Turning = traffic.turnings[k]
		var p := lane.point(t.i) - lane.right(t.i) * t.side * 8.5
		p.y = Landscape.ground(p.x, p.z)
		add_child(Build.solid_box(Vector3(0.14, 4.0, 0.14), post, p + Vector3.UP * 2.0, Vector3.ZERO, "Post" + LETTER[k]))
		var l := Build.label3d(LETTER[k], p + Vector3.UP * 5.0, Vector3.ZERO, 2.4)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(l)


func _desk() -> void:
	var white := ToonMat.make(Color(0.90, 0.90, 0.92))
	var black := ToonMat.make(Color(0.10, 0.10, 0.11))
	var red := ToonMat.make(Color(0.80, 0.06, 0.08))
	var desk := Node3D.new()
	desk.name = "Desk"
	var f := lane.right(DESK_AT)
	f.y = 0.0
	desk.transform = Transform3D(Basis.looking_at(f.normalized(), Vector3.UP), spot(0, 8.5))      # you look over it at the lane
	add_child(desk)
	desk.add_child(Build.solid_box(Vector3(9.5, 0.9, 0.6), white, Vector3(2.13, 0.45, 0), Vector3.ZERO, "Table"))
	var rows := [["FEWER CARS", _change.bind(-1.0 / 3.0)], ["MORE CARS", _change.bind(1.0 / 3.0)], ["STOP / GO", _hold], ["LABELS", _names], ["KNOT AT D", _knot], ["P1'S GATE", gate], ["LAST FIRST", _junction.bind("second")], ["EASY", _junction.bind("easy")], ["MEDIUM", _junction.bind("medium")], ["HARDEST", _junction.bind("hardest")], ["START AGAIN", restart]]
	for k in rows.size():
		var x := (float(k) - 2.5) * 0.85
		desk.add_child(Build.cyl(0.13, 0.12, red if k == 2 else black, Vector3(x, 0.96, 0), Vector3.ZERO, 16, "Button"))
		var l := Build.label3d(rows[k][0], Vector3(x, 0.62, 0.31), Vector3.ZERO, 0.11, Color(0.08, 0.08, 0.09))
		l.outline_size = 0
		desk.add_child(l)
		var act: Callable = rows[k][1]
		desk.add_child(Build.interact_area(Vector3(0.7, 0.5, 0.7), Vector3(x, 1.0, 0), String(rows[k][0]).capitalize(), func(_p): act.call(), "Button%d" % k))
	# the board stands to the side, so it hides no car
	desk.add_child(Build.solid_box(Vector3(3.4, 2.0, 0.12), black, Vector3(-5.0, 1.9, 0.6), Vector3(0, 25, 0), "Board"))
	_board = Build.label3d("", Vector3(-5.0, 1.9, 0.6) + Basis(Vector3.UP, deg_to_rad(25)) * Vector3(0, 0, 0.08), Vector3(0, 25, 0), 0.22)
	desk.add_child(_board)


func _number() -> void:
	var n := numbers.size()
	for c in _cars():
		if numbers.has(c):
			continue
		n += 1
		numbers[c] = str(n)
		var l := Build.label3d("", Vector3.ZERO, Vector3.ZERO, 0.42)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.visibility_range_end = 160.0
		l.top_level = true
		add_child(l)
		labels[c] = l


## At the start: those that go the whole way are spread along it, the others wait in their side roads.
func _spread() -> void:
	var n := 0
	for k in traffic.entries.size():
		var c: TrafficCar = traffic.entries[k]["car"]
		if c.ends[0].key == "home" and c.ends[1].key == "mill":
			c.enter_lane(48.0 + 21.0 * n, 1 if n % 2 == 0 else -1, c.ends[0], c.ends[1])
			n += 1
		else:
			c.put_away(c.ends[k % 2], 2.0 + 2.0 * k)


func _cars() -> Array:
	var out: Array = traffic.entries.map(func(e: Dictionary) -> TrafficCar: return e["car"])
	if traffic.jam != null:
		out.append_array(traffic.jam.cars)
	return out


# --- the buttons

func _change(by: float) -> void:
	share = clampf(share + by, 1.0 / 3.0, 1.0)
	# one switched off half way into a side road kept it locked for everybody (the game's density has the same hole)
	for e in traffic.entries:
		var c: TrafficCar = e["car"]
		if int(e["k"]) >= roundi(float(e["n"]) * share) and c.active and c._at != null:
			c.put_away(c._at, 2.0)
	traffic.density = share


func _hold() -> void:
	held = not held
	for c: TrafficCar in _cars():
		c.set_physics_process(c.active and not held)


func _names() -> void:
	names_on = not names_on


func _knot() -> void:
	_use(_first)
	traffic.jam.start_now()


## A junction with a solution, at D like the knot: every press the next one of its kind. Its cars are made when it is first
## asked for.
func _junction(which: String) -> void:
	var n: int = _next.get(which, 0)
	_next[which] = (n + 1) % KnotLevels.ALL[which].size()
	junction(which, n)


func junction(which: String, n: int) -> void:
	var id := "%s %d" % [which, n]
	if not _puzzles.has(id):
		_puzzles[id] = KnotPuzzle.make(traffic, which, n)
	_use(_puzzles[id])
	_number()
	traffic.jam.start_now()
	_shown = "%s, %d of %d" % [which.capitalize(), n + 1, KnotLevels.ALL[which].size()]


## The first jam of the game, at a gate like P1's further down the lane, with P1 in the van behind it (the user, 2026-12-28:
## in the gym first). Pressed again it starts anew.
const GATE_AT := 288
var _gate: Turning

func gate() -> KnotPuzzle:
	if _gate == null:
		_gate = Turning.new()
		_gate.key = "gate"
		_gate.road = lane
		_gate.track = (traffic.turnings["mill"] as Turning).track
		_gate.i = GATE_AT
		_gate._root = self
		_puzzles["gate"] = KnotPuzzle.make(traffic, "first", 0, "gate", _gate)
		var b := KnotBarrier.make(_gate, true)
		b.show_snow(true)
		var at: Vector3 = _puzzles["gate"].spot(KnotGate.GATE_X, -13.0)
		var to: Vector3 = _puzzles["gate"].spot(KnotGate.GATE_X, -4.0)
		add_child(Build.box(Vector3(4.8, 0.03, 19.0), ToonMat.make(Color(0.42, 0.40, 0.39)), at + Vector3.UP * 0.03, Vector3(0, rad_to_deg(atan2(-(to - at).x, -(to - at).z)), 0), "Drive"))
		_number()
	var j: KnotPuzzle = _puzzles["gate"]
	_use(j)
	j.start_now()
	_shown = "P1's gate"
	var boot := get_tree().current_scene
	var x := j.from_van()
	boot.get("dev_menu").van_to(x.origin, x.basis.get_euler().y)
	var p: PlayerRig = boot.get("players")[0]
	p.enter_seat.call_deferred(boot.get("camper"), boot.get("camper").seat_nodes["driver"], "driver")
	return j


func _use(j: JunctionJam) -> void:
	if held:
		_hold()                       # a stopped road goes on with the new knot
	_shown = ""
	traffic.use_jam(j)


## It only waits for a jam to clear: that is no traffic that got stuck (the user, 2026-12-25: "that's annoying, fix that").
func in_line(c: TrafficCar) -> bool:
	if traffic.jam == null or not traffic.jam.on:
		return false
	var o := c
	for k in 24:
		if o is JunctionJam.Car or o._mouth() == traffic.jam.turning and absf(o.progress - float(traffic.jam.turning.i)) < 40.0:
			return true
		o = o._lead as TrafficCar if is_instance_valid(o._lead) and o._lead is TrafficCar else null
		if o == null:
			return false
	return false


## Everybody away into the side roads, to come out one after the other; the counts from nothing.
func restart() -> void:
	if held:
		_hold()
	_use(_first)
	traffic.jam.clear_away()
	var k := 0
	for e in traffic.entries:
		(e["car"] as TrafficCar).put_away(e["ends"][k % 2], 1.0 + k * 1.5)
		k += 1
	still.clear()
	reported.clear()
	touching.clear()
	stuck_times = 0
	touches = 0
	longest = 0.0


# --- what each one is doing, in words

func _who(n: Node3D) -> String:
	if not is_instance_valid(n):
		return "?"
	if n is TrafficCar:
		return "car " + String(numbers.get(n, "?"))
	return "your van" if n is Camper else "you" if n is PlayerRig else String(n.name)


func _to(c: TrafficCar) -> String:
	var t := c._mouth()
	return LETTER[t.key] if t != null else "the end"


func says(c: TrafficCar) -> String:
	if c.wreck != TrafficCar.Wreck.NONE:
		return "crashed"
	if c.get("knot") == true:
		return "in the knot: guide it"
	if c._backing:
		return "backing up"
	if c._turn >= 0.0:
		var by: Array[Node3D] = []
		if c.waiting:
			by = c._in_the_way(true)
		return "turning round" + (", blocked by " + _who(by[0]) if not by.is_empty() else ", blocked" if c.waiting else "")
	if c.spur == TrafficCar.Spur.AWAY:
		return "parked in " + LETTER[c._at.key]
	if c.spur != TrafficCar.Spur.NONE:
		var way := ("into " if c.spur == TrafficCar.Spur.ARRIVING else "out of ") + String(LETTER[c._at.key])
		if c.waiting:
			var by := c._in_the_way(true)
			return way + ", blocked by " + _who(by[0]) if not by.is_empty() else way + ", blocked"
		return way + (", waits for a gap" if c.speed < 0.2 else "")
	if c._gives != null:
		return "lets %s go first" % _who(c._gives_to)
	if c._aside_t > 0.0:
		return "stands where you sent it"
	if c.mood != null:
		return "minds you"
	if c._over > 0:
		return "overtakes " + _who(c._over_who)
	if not c._pass.is_empty():
		return "drives round something"
	if c.speed < 0.2 and in_line(c):
		return "waits for the jam at D"
	if c.speed < 0.2 and c._lead != null:
		return "waits behind " + _who(c._lead) if c._lead_v > -1.0 else "nose to nose with " + _who(c._lead)
	if c.speed < 0.2 and c._mouth() != null:
		var t := c._mouth()
		if absf(c.progress - float(t.i)) < 14.0:
			return "wants into %s, " % LETTER[t.key] + (_who(t.moving) + " is in there" if not t.lets_in(c) else "waits for a gap")
	return "to " + _to(c)


func _process(_delta: float) -> void:
	for c: TrafficCar in labels:
		var l: Label3D = labels[c]
		l.visible = names_on and c.active and c.visible and c.get("knot") != true      # who they are is to be seen, not read
		if l.visible:
			l.global_position = c.global_position + Vector3.UP * (3.9 if c.body_half > 2.6 else 2.6)


func _physics_process(delta: float) -> void:
	_t += delta
	if _t < 0.2:
		return
	var dt := _t
	_t = 0.0
	if held:
		return
	var out := 0
	var standing := 0
	var boxes := []
	for c: TrafficCar in labels:
		if not c.active or not c.visible:
			still[c] = 0.0
			reported.erase(c)
			continue
		out += 1
		boxes.append([c, JunctionJam.box_of(c)])
		var parked: bool = c.spur == TrafficCar.Spur.AWAY or c.get("knot") == true or c._aside_t > 0.0 or (c.speed < 0.2 and in_line(c))
		still[c] = float(still.get(c, 0.0)) + dt if c.speed < 0.2 and not parked else 0.0
		var s: float = still[c]
		longest = maxf(longest, s)
		if s > STUCK:
			standing += 1
			if not reported.has(c):
				reported[c] = true
				stuck_times += 1
				print("[yard] STUCK %s (%s) at sample %.0f going %d: %s" % [_who(c), c.name, c.progress, c.direction, says(c)])
		elif s == 0.0 and reported.has(c):
			reported.erase(c)
		var l: Label3D = labels[c]
		l.text = "%s\n%s%s" % [numbers[c], says(c), "\n%d s" % int(s) if s > 3.0 else ""]
		l.modulate = Color(1.0, 0.18, 0.2) if s > STUCK else Color.WHITE
	for i in boxes.size():
		for j in range(i + 1, boxes.size()):
			var a: TrafficCar = boxes[i][0]
			var b: TrafficCar = boxes[j][0]
			var key := "%s %s" % [numbers[a], numbers[b]]
			var over: bool = a._pos.distance_squared_to(b._pos) < 64.0 and JunctionJam.gap_of(boxes[i][1], boxes[j][1]) < -TOUCH
			if over and not touching.has(key):
				touches += 1
				print("[yard] TOUCH %s (%s; %.1f m/s, sample %.1f) and %s (%s; %.1f m/s, sample %.1f)" % [_who(a), says(a), a.speed, a.progress, _who(b), says(b), b.speed, b.progress])
				touching[key] = true
			elif not over:
				touching.erase(key)
	_board.text = "Cars on the road: %d\nStuck now: %d\nGot stuck: %d times\nLongest wait: %d s\nDrove into each other: %d" % [out, standing, stuck_times, int(longest), touches] + ("\n" + _shown if _shown != "" else "")
