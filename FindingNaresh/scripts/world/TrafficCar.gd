class_name TrafficCar
extends AnimatableBody3D

## Ordinary traffic (placed from the table in `LevelLayout.TRAFFIC` by
## `Traffic`). Cars follow one road's sampled centreline, keep left, follow or
## stop for what is in their lane (the van, another car, a person on foot), toot
## and drive round it, and make a three-point turn at the ends of their patrol.
## Far from everyone they sleep.
## People drive them (the user, 2026-12-23: the road needs watching): slow ones
## crawl, fast ones come up behind, blink, toot and overtake when the other lane
## is clear. They look ten times a second, need REACT to see something new and
## brake no harder than HARD_BRAKE, so pulling out in front of one gets you hit.
## A hit shoves the van, crumples the car and leaves it standing with its
## hazards on; then it limps on, or to the verge if it was a hard one.

const CRUISE := 9.0             ## m/s, about 32 km/h
const TURN_SPEED := 2.4         ## m/s in the three-point turn
## Lane centre from the road's centre line (the road is 8 m wide). Close to the
## verge, so a 2.24 m van driven down the middle still passes with room to spare.
const LANE_OFFSET := 2.4
const LOOK_AHEAD := 9.0        ## m; anything this close ahead in the lane: stop
const VAN_REACT := 1.0         ## s: the van in front suddenly braking takes them by surprise
const REACT := 0.8              ## s before a driver acts on something new
const HARD_BRAKE := 7.5         ## m/s2, the most a car brakes
const LOOK_EVERY := 0.1         ## s between a driver's looks at the road
const PASS_SPEED := 4.2         ## m/s round something that stands
const FAR := 170.0             ## m from everyone: moved every third tick only
const VAN_HALF := 3.43          ## the van from bumper to rear doors, half
const VAN_MID := 0.52           ## m its middle lies ahead of the van's origin
const CRASH_FROM := 2.8         ## m/s closing (10 km/h): below it just a touch
enum Temper { NORMAL, SLOW, FAST }
## Who sits at the wheel (the user, 2026-12-24): passive stops or goes round you, careful keeps every rule, careless
## looks late, arrogant doesn't move for a horn, aggressive drives fast and scares you.
enum Mind { PASSIVE, CAREFUL, CARELESS, ARROGANT, AGGRESSIVE }
enum Spur { NONE, ARRIVING, AWAY, LEAVING }
enum Wreck { NONE, SLIDE, STAND, BACK, REJOIN, ROADSIDE }
const SLEEP_BEYOND := 1100.0    ## m from every player and the van: stand still (600 kept the cars past town asleep: none came to the home road)

var route: Route
var traffic: Traffic
var ends: Array = [null, null]  ## the Turning at `first` and at `last`, or null: it turns round there
var spur := Spur.NONE           ## on a side turning: going in, out of sight, coming out
const REST := Vector2(3.0, 9.0) ## s a car stays away in a shed: longer and the road looks empty
var _shift := Vector3.ZERO      ## how far off the side track's line it was as it turned in
var _shift_s := 0.0
var _stuck_t := 0.0
var rest := 0.0                 ## s it still stays away
var held := false               ## waits at the give-way line until told (Traffic, the station)
var hurry := false
var creep := false              ## comes slowly past the station until the van there pulls off
var _at: Turning
var _line := PackedVector3Array()
var _line_s := 0.0              ## m driven along it
var _line_end := 0.0
var _give_way := 0.0            ## m along it where it looks before it goes
var _looked_ok := false
var _gap_t := 0.0
var first := 0
var last := 0
var progress := 0.0            ## route sample index, including fractions
var direction := 1             ## +1 along the route, -1 toward its start
var speed := 0.0
var waiting := false
var slowing := false
var active := true             ## false: put away by the mood curve (Traffic.density)
var lane_offset := LANE_OFFSET
var _turn := -1.0              ## 0..1 through a three-point turn at a patrol end, else -1
var _heading := Vector3.FORWARD
var _probes := {}              ## size -> BoxShape3D
var _asleep := false
var body_half := 2.0           ## m from its middle to its nose, where the look-ahead starts
var _sleep_t := 0.0
const VERGE_OUT := 2.0          ## m past the road's edge a car may put its wheels
var half_width := 0.9
var _legs: Array[Vector3] = []  ## three-point turn: (length, start angle, way +1 forward / -1 reverse)
var _turn_s := 0.0              ## m driven of the turn
var _turn_len := 1.0
var _turn_r := 4.5
var _pause := 0.0               ## s still to stand (before the turn, at each gear change)
var _turn_at := -1.0            ## sample where this end's turn starts, once looked for
var _origin := Vector3.ZERO     ## the road's middle where the turn began
var _tf := Vector3.FORWARD
var _tl := Vector3.LEFT
var _dodge := 0.0               ## m left of the lane (negative: over the road)
var _slope := 0.0               ## how fast _dodge changes per metre driven
var _pass := {}                 ## from, to, s, in, out: driving round something
var _wait_t := 0.0
var _try_t := 0.0
var _toot_t := 1.5
var _toot := -1.0
var _horn: NoiseLoop
var _wheels: Array[Node3D] = []
var _wheel_basis: Array[Basis] = []
var _tails: Array[MeshInstance3D] = []
static var _brake_mat: Material
static var _amber_mat: Material
static var _all: Array[TrafficCar] = []
static var _van_at_frame := -99  ## the van's sample on `_van_at_route`, shared by all cars
static var _van_at_route: Route
static var _van_at := -1

# by Mind: passive, careful, careless, arrogant, aggressive
const PACE := [16.0, 17.5, 18.5, 19.5, 24.0]           ## m/s an ordinary car wants
const FAST_PACE := [22.0, 23.0, 25.0, 24.5, 26.8]      ## m/s a fast one wants
const TOP_PASS := 29.0                                 ## m/s, the most while overtaking
const TAILS := [8.0, 4.0, 2.0, 1.5, 0.8]               ## s behind a slow one before it thinks of overtaking
const SEES_SIGNAL := [0.8, 0.8, 2.5, 1.2, 0.8]         ## s until it has seen somebody's indicator
const SPARE_S := [3.0, 2.5, 1.5, 1.5, 1.0]             ## s left over when it meets the next oncoming one
const YIELD_OUT := [1.0, 1.0, 1.8, 3.5, 2.5]           ## s stuck in the wrong lane before it backs out
const YIELD_IN := [5.0, 6.0, 8.0, 11.0, 9.5]           ## s stuck in its own lane before it makes room
const BACK_SPEED := 2.4                                ## m/s
## Somebody else sorts this jam out (a junction the players clear): it doesn't help itself.
var jam_hold := false
var _stand_t := 0.0              ## s it has stood in a jam
var _backing := false
var _backed := 0.0               ## m reversed so far
var _back_least := 0.0           ## m it wants to reverse
var _back_diag := false          ## room to steer into its lane as it reverses
var _back_free := false
var _back_stop_t := 0.0
var _wants_back := false         ## would reverse, but somebody stands behind it
var _curve_top := 99.0           ## what the bends ahead allow, whoever drives
var _ind_who: Node3D             ## whose indicator it is looking at, for how long
var _ind_t := 0.0
var _ind_ignore := false
# the van's indicator, see VanSignal
var lets_van := false            ## stops for the van, which wants onto the road
var let_van := false             ## has done so already: once
var lets_t := 0.0
var lets_stood := 0.0
var gave_turn := false            ## has backed off once for the van that turns across his lane (LetTurn)
var pushes_van := false          ## speeds up so that it can't get in before him
var flash_t := 0.0               ## s its headlights still flash
var _flash: Node3D
var _sign_gap := INF
var _van_top := INF

var temper := Temper.NORMAL
var mind := Mind.CAREFUL         ## the same car keeps the same driver all game
var cruise := CRUISE
var mass_kg := 1250.0
var _paint := Color.WHITE
var _lamps: Array[MeshInstance3D] = []
var _blinks: Array[MeshInstance3D] = []   ## right front, right rear, left front, left rear
var _blink := 0                  ## 0 off, 1 right, 2 left, 3 all (hazards)
var _blink_t := 0.0
var _braking := false
var _steer_now := 0.0
var _pos := Vector3.ZERO         ## where it is put this tick (the body itself follows after the physics step)
var _way := 1.0                  ## -1 while reversing
var _look_t := 0.0
var _looked := false
var _far := false
var _skip := 0
var _near_van := false
var _top := CRUISE               ## what the road ahead allows
var _goal := 0.0                 ## where it wants _dodge to be
var _dodge_v := 0.0
# what is in its way: node, bumper-to-bumper m, m/s along its way, room to leave
var _lead: Node3D
var _lead_gap := INF
var _lead_v := 0.0
var _lead_half := 2.0
var _lead_room := 4.0
var _lead_t := 0.0
var _lead_rank := INF
var _notice := 0.0
# overtaking: 0 no, 1 blinking, 2 out, 3 going back in, 4 given up, dropping back
var _over := 0
var _over_t := 0.0
var _over_who: Node3D
var _over_v := 0.0
var _over_rest := 0.0
var _follow_t := 0.0
var _squeeze := 0.0
# after a crash
var wreck := Wreck.NONE
var limping := false
var _dead := false
var _wreck_t := 0.0
var _hit_rest := 0.0
var _touch_t := 0.0
var _vel := Vector3.ZERO
var _spin := 0.0
var _wp := Vector3.ZERO
var _wh := Vector3.FORWARD
var _lat := 0.0
var _err := 0.0
var _back_m := 0.0
var _dents: Node3D
var mood: DriverMood            ## drives while somebody on foot stands in front of it
var spite: Spite                 ## how angry he is at whoever blocks him, and his running away
var reply: HornReply             ## what it does about the van's horn, for a few seconds
var _heard_ms := -1
var _long := 0.0                 ## s its horn still sounds in one long blast
var scold: HitStop               ## the van hit it: its driver pulls over and gets out
var blind_to: PlayerRig           ## has not seen this one, on foot at the station's road (StationRoad)
var nails: NailStop              ## parks at the road works' nails, or drove over them
var scare := 0.0                 ## s it still stands on its brakes: something ran across (RoadScare)
var _fence_at := INF             ## sample of something solid in its way (FenceEye)
var _fence_what := ""
var _fence_n := randi() % 3
# the road's frame at _load_frame's sample
var _fp := Vector3.ZERO
var _ff := Vector3.FORWARD
var _fl := Vector3.LEFT


func _enter_tree() -> void:
	_all.append(self)


func _exit_tree() -> void:
	_all.erase(self)


func configure(r: Route, a: int, b: int, start: int, way: int) -> void:
	route = r
	first = a
	last = b
	progress = float(start)
	direction = 1 if way >= 0 else -1


func _ready() -> void:
	# put away before it was in the world (the jam's cars): unseen, so not solid either
	collision_layer = 1 if active else 0
	collision_mask = 1 | 8 | 64 if active else 0
	set_physics_process(active)         # the engine turns it on by itself: a hidden car drove along unseen
	sync_to_physics = true
	add_to_group("traffic_car")
	_build()
	for n in get_children():
		var m := n as MeshInstance3D
		if m == null:
			continue
		if m.mesh is CylinderMesh and m.position.y < 0.5 and m.position.z < -0.5:
			_wheels.append(m)
			_wheel_basis.append(m.basis)
		elif m.mesh is BoxMesh and m.position.z > body_half and absf(m.position.y - 0.76) < 0.01:
			_tails.append(m)
		elif m.mesh is BoxMesh and m.position.z < -body_half and absf(m.position.y - 0.74) < 0.01:
			_lamps.append(m)
	# the parts that never move by themselves become a few meshes
	var keep: Array = []
	var moving: Array[MeshInstance3D] = []
	moving.append_array(_wheels)
	moving.append_array(_tails)
	moving.append_array(_lamps)
	for k in moving.size():
		moving[k].name = "Part%d" % k
		keep.append("Part%d" % k)
	Build.join(self, keep)
	if _amber_mat == null:
		_amber_mat = ToonMat.make(Color(1.0, 0.62, 0.18), 0.0, 0.4, Color(1.0, 0.5, 0.1))
	for sx in [1.0, -1.0]:
		for sz in [-1.0, 1.0]:
			var b := Build.box(Vector3(0.12, 0.15, 0.10), _amber_mat,
				Vector3(float(sx) * (half_width - 0.03), 0.76, float(sz) * (body_half + 0.03)), Vector3.ZERO, "Blinker")
			b.visible = false
			add_child(b)
			_blinks.append(b)
	# the front wheels as far as the body, else it hangs in the air (the user, 2026-12-24: "floating")
	# small parts: no shadow of their own, not drawn where nobody can make them out (800 draws a frame for 20 cars)
	for m: MeshInstance3D in _wheels + _tails + _lamps + _blinks:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = 0.0 if m in _wheels else 140.0 if m in _blinks else 260.0
	_look_t = randf() * LOOK_EVERY
	_skip = randi() % 6              # the far ones take turns, not all in one tick
	_sleep_t = randf() * 0.5
	_position_on_road()


## What sort of driver this is (Traffic, from the table).
func set_temper(t: int) -> void:
	temper = t as Temper
	# m/s: about 40 mph (17.9), aggressive ones 60 (26.8), loaded trucks 30, a tractor 18 (the user, 2026-12-24)
	match temper:
		Temper.SLOW: cruise = 8.0 if _kind() == "tractor" else 12.5
		Temper.FAST: cruise = FAST_PACE[mind]
		_: cruise = PACE[mind] if not _kind() in ["truck", "tanker"] else 15.0
	if route != null and route.surface == "gravel":
		cruise = minf(cruise, 9.0)


func _kind() -> String:
	match temper:
		Temper.SLOW: return "tractor" if look % 2 == 0 else "truck"
		Temper.FAST: return "hatch" if look % 2 == 0 else "estate"
	return KINDS[look % KINDS.size()]


## The body and its collision. A lorry builds its own.
func _build() -> void:
	_paint = PAINT[(look * 3 + 1) % PAINT.size()]      # times 5 made every car black
	var size := build_body(self, _kind(), _paint)
	mass_kg = 1250.0 if size.z < 4.8 else 3500.0
	body_half = size.z * 0.5
	half_width = size.x * 0.5
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position = Vector3(0, size.y * 0.5, 0)
	add_child(cs)


const KINDS := ["hatch", "estate", "truck", "hatch", "pickup", "van", "estate", "tanker"]
const PAINT := [Color(0.90, 0.90, 0.92), Color(0.20, 0.20, 0.23), Color(0.58, 0.60, 0.64), Color(0.38, 0.40, 0.44), Color(0.74, 0.75, 0.78)]
var look := 0                    ## which of KINDS / PAINT


## Puts a vehicle's meshes under `n` (nose at -Z, wheels on y = 0) and returns
## its size. The windows are dark, the lamps lit: it's a grey winter's day.
## Each body is one side view cut out of a slab (wheel arches included), with the
## windows laid on it (2026-12-23: the old windscreens leaned out over the nose).
## _ready finds the parts that move by place: lamps at y 0.74, tails at 0.76.
static func build_body(n: Node3D, kind: String, col: Color) -> Vector3:
	var paint := ToonMat.make(col)
	var dark := ToonMat.make(Color(0.13, 0.13, 0.15))
	var glass := ToonMat.make(Color(0.20, 0.24, 0.29), 0.0, 0.3)
	var steel := ToonMat.make(Color(0.55, 0.56, 0.59))
	var white := ToonMat.make(Color(0.88, 0.88, 0.90))
	var lamp := ToonMat.make(Color(1.0, 0.96, 0.82), 0.0, 0.4, Color(1.0, 0.92, 0.70))
	var tail := ToonMat.make(Color(0.62, 0.08, 0.09), 0.0, 0.4, Color(0.45, 0.02, 0.02))
	var w := 1.7
	var l := 3.8
	var h := 1.5
	var r := 0.33
	var axles := [-1.2, 1.15]
	match kind:
		"hatch", "estate", "pickup":
			if kind != "hatch":
				l = 4.5
				axles = [-1.45, 1.4]
			var f := -l * 0.5
			var b := l * 0.5
			var c := f + 1.15                         # foot of the windscreen
			var bed := kind == "pickup"
			var pts := [Vector2(b, 0.36), Vector2(b - 0.04, 0.28)]
			pts.append_array(_arch(axles[1], r, 0.41, 0.28))
			pts.append_array(_arch(axles[0], r, 0.41, 0.28))
			pts.append_array([Vector2(f + 0.04, 0.28), Vector2(f, 0.36), Vector2(f, 0.80), Vector2(f + 0.10, 0.87), Vector2(c, 0.96)])
			pts.append_array([Vector2(0.60, 0.97), Vector2(0.60, 0.82), Vector2(b, 0.82)] if bed else [Vector2(b - 0.06, 0.98), Vector2(b, 0.90)])
			n.add_child(_slab(pts, w, paint, "Body"))
			n.add_child(Build.box(Vector3(w - 0.64, 0.46, l - 0.3), dark, Vector3(0, 0.50, 0), Vector3.ZERO, "Under"))
			# the cabin: painted, its windows a hair proud of it
			var roof_end: Array = {"hatch": [Vector2(b - 0.55, 1.48), Vector2(b - 0.42, 1.44), Vector2(b - 0.08, 0.94)],
				"estate": [Vector2(b - 0.27, 1.48), Vector2(b - 0.17, 1.44), Vector2(b - 0.05, 0.94)],
				"pickup": [Vector2(0.40, 1.48), Vector2(0.49, 1.44), Vector2(0.56, 0.94)]}[kind]
			var cabin := [Vector2(c - 0.02, 0.94), Vector2(c + 0.62, 1.44), Vector2(c + 0.80, 1.48)]
			cabin.append_array(roof_end)
			n.add_child(_slab(cabin, w - 0.10, paint, "Cabin", 0.22))
			var gw := w - 0.08 - 2.0 * 0.22 * 0.06      # the windows start 6 cm above the cabin's foot
			var post := c + (1.35 if not bed else 1.45)
			n.add_child(_slab([Vector2(c + 0.18, 1.0), Vector2(c + 0.62, 1.36), Vector2(post - 0.05, 1.36), Vector2(post - 0.05, 1.0)], gw, glass, "DoorGlass", 0.22))
			if kind == "hatch":
				n.add_child(_slab([Vector2(post + 0.05, 1.0), Vector2(post + 0.05, 1.36), Vector2(b - 0.56, 1.36), Vector2(b - 0.36, 1.0)], gw, glass, "BackGlass", 0.22))
			elif kind == "estate":
				n.add_child(_slab([Vector2(post + 0.05, 1.0), Vector2(post + 0.05, 1.36), Vector2(post + 0.90, 1.36), Vector2(post + 0.90, 1.0)], gw, glass, "BackGlass", 0.22))
				n.add_child(_slab([Vector2(post + 1.0, 1.0), Vector2(post + 1.0, 1.36), Vector2(b - 0.32, 1.36), Vector2(b - 0.26, 1.0)], gw, glass, "LoadGlass", 0.22))
			n.add_child(_pane(Vector2(c + 0.07, 1.01), Vector2(c + 0.57, 1.40), w - 0.38, glass, "Windscreen"))
			n.add_child(_pane((roof_end[1] as Vector2).lerp(roof_end[2], 0.08), (roof_end[1] as Vector2).lerp(roof_end[2], 0.80), w - 0.42, glass, "RearGlass"))
			for s in [-1.0, 1.0]:
				for z in ([c + 0.10, post] if kind != "estate" else [c + 0.10, post, post + 0.95]):
					n.add_child(Build.box(Vector3(0.012, 0.52, 0.015), dark, Vector3(s * w * 0.5, 0.68, z), Vector3.ZERO, "Seam"))
				n.add_child(Build.box(Vector3(0.03, 0.03, 0.16), dark, Vector3(s * w * 0.5, 0.88, post - 0.16), Vector3.ZERO, "Handle"))
				n.add_child(Build.box(Vector3(0.17, 0.12, 0.09), dark, Vector3(s * (w * 0.5 + 0.04), 1.04, c + 0.26), Vector3.ZERO, "Mirror"))
				if bed:
					n.add_child(Build.box(Vector3(0.08, 0.30, b - 0.56), paint, Vector3(s * (w * 0.5 - 0.04), 0.95, (b + 0.56) * 0.5), Vector3.ZERO, "BedSide"))
			n.add_child(Build.box(Vector3(w + 0.04, 0.17, 0.16), dark, Vector3(0, 0.43, f - 0.01), Vector3.ZERO, "Bumper"))
			n.add_child(Build.box(Vector3(w + 0.04, 0.17, 0.16), dark, Vector3(0, 0.43, b + 0.01), Vector3.ZERO, "Bumper"))
			n.add_child(Build.box(Vector3(0.74, 0.14, 0.04), dark, Vector3(0, 0.70, f - 0.005), Vector3.ZERO, "Grille"))
			n.add_child(Build.box(Vector3(0.50, 0.11, 0.02), white, Vector3(0, 0.44, f - 0.095), Vector3.ZERO, "Plate"))
			n.add_child(Build.box(Vector3(0.50, 0.11, 0.02), white, Vector3(0, 0.62, b + 0.01), Vector3.ZERO, "Plate"))
			if bed:
				n.add_child(Build.box(Vector3(w, 0.30, 0.08), paint, Vector3(0, 0.95, b - 0.04), Vector3.ZERO, "TailGate"))
				n.add_child(Build.box(Vector3(1.1, 0.42, 0.9), steel, Vector3(0, 1.03, 1.35), Vector3(0, 8, 0), "Load"))
			if kind == "estate":
				for z in [-0.1, 1.0]:
					n.add_child(Build.box(Vector3(1.30, 0.05, 0.06), dark, Vector3(0, 1.505, z), Vector3.ZERO, "RoofBar"))
				n.add_child(Build.box(Vector3(0.9, 0.28, 1.6), dark, Vector3(0, 1.67, 0.45), Vector3.ZERO, "RoofBox"))
		"tractor":                 # and its trailer of straw
			l = 5.8
			h = 2.2
			axles = []
			var tf := -l * 0.5
			n.add_child(Build.box(Vector3(0.7, 0.62, 1.4), paint, Vector3(0, 0.98, tf + 0.75), Vector3.ZERO, "Hood"))
			n.add_child(Build.box(Vector3(1.5, 0.2, 0.18), dark, Vector3(0, 0.74, tf + 0.1), Vector3.ZERO, "Weight"))
			for k in 4:
				n.add_child(Build.box(Vector3(0.72, 0.03, 0.03), dark, Vector3(0, 0.84 + k * 0.11, tf + 0.045), Vector3.ZERO, "Slat"))
			n.add_child(Build.cyl(0.05, 0.8, dark, Vector3(0.25, 1.65, tf + 0.7), Vector3.ZERO, 8, "Exhaust"))
			n.add_child(Build.box(Vector3(1.1, 0.7, 1.0), paint, Vector3(0, 0.95, tf + 1.95), Vector3.ZERO, "CabLow"))
			n.add_child(Build.box(Vector3(1.05, 0.75, 0.95), glass, Vector3(0, 1.68, tf + 1.95), Vector3.ZERO, "CabGlass"))
			n.add_child(Build.box(Vector3(1.2, 0.1, 1.15), paint, Vector3(0, 2.1, tf + 1.95), Vector3.ZERO, "CabRoof"))
			for s in [-1.0, 1.0]:
				for z in [1.50, 2.40]:
					n.add_child(Build.box(Vector3(0.08, 0.80, 0.08), paint, Vector3(s * 0.51, 1.67, tf + z), Vector3.ZERO, "Post"))
				n.add_child(Build.box(Vector3(0.42, 0.06, 1.0), paint, Vector3(s * 0.70, 1.41, tf + 2.1), Vector3.ZERO, "Mudguard"))
			n.add_child(Build.box(Vector3(0.12, 0.12, 0.9), dark, Vector3(0, 0.6, tf + 2.9), Vector3.ZERO, "Drawbar"))
			n.add_child(Build.box(Vector3(w, 0.2, 2.7), dark, Vector3(0, 0.76, l * 0.5 - 1.35), Vector3.ZERO, "Trailer"))
			n.add_child(Build.box(Vector3(w - 0.1, 0.85, 2.5), ToonMat.make(Color(0.80, 0.79, 0.74)), Vector3(0, 1.28, l * 0.5 - 1.35), Vector3.ZERO, "Straw"))
			for s in [-1.0, 1.0]:
				n.add_child(Build.cyl(0.36, 0.22, dark, Vector3(s * 0.62, 0.36, tf + 0.7), Vector3(0, 0, 90), 14, "Wheel"))
				n.add_child(Build.cyl(0.68, 0.32, dark, Vector3(s * 0.70, 0.68, tf + 2.1), Vector3(0, 0, 90), 18, "BigWheel"))
				n.add_child(Build.cyl(0.32, 0.34, steel, Vector3(s * 0.71, 0.68, tf + 2.1), Vector3(0, 0, 90), 12, "Hub"))
				n.add_child(Build.cyl(0.33, 0.22, dark, Vector3(s * 0.74, 0.33, l * 0.5 - 1.2), Vector3(0, 0, 90), 14, "Wheel"))
		"van":
			w = 1.95
			l = 4.9
			h = 2.3
			r = 0.36
			axles = [-1.45, 1.25]
			var f := -l * 0.5
			var b := l * 0.5
			var pts := [Vector2(b, 0.32)]
			pts.append_array(_arch(axles[1], r, 0.45, 0.32))
			pts.append_array(_arch(axles[0], r, 0.45, 0.32))
			pts.append_array([Vector2(f + 0.04, 0.32), Vector2(f, 0.42), Vector2(f, 0.94), Vector2(f + 0.12, 1.06), Vector2(f + 0.62, 1.22),
				Vector2(f + 1.30, 2.10), Vector2(f + 1.55, 2.24), Vector2(b - 0.10, 2.24), Vector2(b, 2.12)])
			n.add_child(_slab(pts, w, paint, "Body", 0.04))
			n.add_child(Build.box(Vector3(w - 0.64, 0.5, l - 0.3), dark, Vector3(0, 0.55, 0), Vector3.ZERO, "Under"))
			n.add_child(_slab([Vector2(f + 1.00, 1.32), Vector2(f + 1.44, 1.94), Vector2(f + 2.12, 1.94), Vector2(f + 2.12, 1.32)], w - 0.06, glass, "DoorGlass", 0.04))
			n.add_child(_pane(Vector2(f + 0.69, 1.31), Vector2(f + 1.25, 2.035), w - 0.34, glass, "Windscreen"))
			n.add_child(Build.box(Vector3(w + 0.04, 0.22, 0.16), dark, Vector3(0, 0.46, f - 0.01), Vector3.ZERO, "Bumper"))
			n.add_child(Build.box(Vector3(w + 0.04, 0.20, 0.16), dark, Vector3(0, 0.45, b + 0.01), Vector3.ZERO, "Bumper"))
			n.add_child(Build.box(Vector3(0.86, 0.20, 0.04), dark, Vector3(0, 0.77, f - 0.005), Vector3.ZERO, "Grille"))
			n.add_child(Build.box(Vector3(0.50, 0.11, 0.02), white, Vector3(0, 0.47, f - 0.095), Vector3.ZERO, "Plate"))
			n.add_child(Build.box(Vector3(0.02, 1.50, 0.02), dark, Vector3(0, 1.36, b), Vector3.ZERO, "Seam"))
			n.add_child(Build.box(Vector3(0.05, 0.20, 0.04), dark, Vector3(0.10, 1.12, b + 0.01), Vector3.ZERO, "Handle"))
			for s in [-1.0, 1.0]:
				n.add_child(Build.box(Vector3(0.62, 0.50, 0.03), glass, Vector3(s * 0.44, 1.72, b), Vector3.ZERO, "RearGlass"))
				for z in [f + 0.92, f + 2.20, f + 3.40]:
					n.add_child(Build.box(Vector3(0.02, 0.78 if z < 0.0 else 0.34, 0.015), dark, Vector3(s * (w * 0.5 - 0.02), 0.86 if z < 0.0 else 1.08, z), Vector3.ZERO, "Seam"))
				n.add_child(Build.box(Vector3(0.02, 0.03, 2.3), dark, Vector3(s * (w * 0.5 - 0.035), 1.25, 1.15), Vector3.ZERO, "SlideRail"))
				n.add_child(Build.box(Vector3(0.03, 0.04, 0.18), dark, Vector3(s * (w * 0.5 - 0.02), 1.16, f + 2.04), Vector3.ZERO, "Handle"))
				n.add_child(Build.box(Vector3(0.18, 0.24, 0.09), dark, Vector3(s * (w * 0.5 + 0.03), 1.44, f + 0.98), Vector3.ZERO, "Mirror"))
		"truck", "tanker", "crane":
			w = 2.15
			l = 6.2
			h = 2.9
			r = 0.44
			axles = [-2.1, 1.9]
			var f := -l * 0.5
			var b := l * 0.5
			n.add_child(Build.box(Vector3(1.3, 0.26, l - 0.2), dark, Vector3(0, 0.66, 0.05), Vector3.ZERO, "Chassis"))
			n.add_child(Build.box(Vector3(1.3, 0.62, 1.5), dark, Vector3(0, 0.76, f + 0.85), Vector3.ZERO, "Engine"))
			# the cab stands over the front wheels
			var cab := [Vector2(f + 1.70, 0.50)]
			cab.append_array(_arch(axles[0], r, 0.55, 0.50))
			cab.append_array([Vector2(f, 0.50), Vector2(f, 1.45), Vector2(f + 0.18, 2.50), Vector2(f + 0.35, 2.66), Vector2(f + 1.62, 2.66), Vector2(f + 1.70, 2.56)])
			n.add_child(_slab(cab, w, paint, "Cab", 0.03))
			n.add_child(_slab([Vector2(f + 0.32, 1.50), Vector2(f + 0.45, 2.30), Vector2(f + 1.22, 2.30), Vector2(f + 1.22, 1.50)], w - 0.04, glass, "DoorGlass", 0.03))
			n.add_child(_pane(Vector2(f + 0.02, 1.56), Vector2(f + 0.16, 2.40), w - 0.30, glass, "Windscreen"))
			n.add_child(Build.box(Vector3(1.30, 0.30, 0.04), dark, Vector3(0, 1.16, f - 0.005), Vector3.ZERO, "Grille"))
			for k in 2:
				n.add_child(Build.box(Vector3(1.24, 0.03, 0.03), steel, Vector3(0, 1.11 + k * 0.10, f - 0.025), Vector3.ZERO, "Slat"))
			n.add_child(Build.box(Vector3(w + 0.02, 0.26, 0.20), dark, Vector3(0, 0.50, f + 0.02), Vector3.ZERO, "Bumper"))
			n.add_child(Build.box(Vector3(0.50, 0.11, 0.02), white, Vector3(0, 0.51, f - 0.085), Vector3.ZERO, "Plate"))
			n.add_child(Build.box(Vector3(w - 0.1, 0.22, 0.10), dark, Vector3(0, 0.76, b - 0.05), Vector3.ZERO, "TailBar"))
			for s in [-1.0, 1.0]:
				for z in [f + 0.24, f + 1.32]:
					n.add_child(Build.box(Vector3(0.02, 1.05 if z < f + 1.0 else 1.3, 0.015), dark, Vector3(s * (w * 0.5 - 0.012), 1.68 if z < f + 1.0 else 1.78, z), Vector3.ZERO, "Seam"))
				n.add_child(Build.box(Vector3(0.03, 0.04, 0.18), dark, Vector3(s * (w * 0.5 - 0.01), 1.34, f + 1.16), Vector3.ZERO, "Handle"))
				n.add_child(Build.box(Vector3(0.12, 0.42, 0.08), dark, Vector3(s * (w * 0.5 + 0.10), 1.95, f + 0.16), Vector3.ZERO, "Mirror"))
				n.add_child(Build.box(Vector3(0.14, 0.03, 0.04), dark, Vector3(s * (w * 0.5 + 0.01), 2.12, f + 0.20), Vector3.ZERO, "MirrorArm"))
				# between the wheels: a tank one side, a tool box the other, a flap behind
				if s > 0.0:
					n.add_child(Build.cyl(0.24, 0.9, steel, Vector3(0.80, 0.62, -0.55), Vector3(90, 0, 0), 14, "FuelTank"))
				else:
					n.add_child(Build.box(Vector3(0.36, 0.40, 0.7), dark, Vector3(-0.82, 0.62, -0.55), Vector3.ZERO, "ToolBox"))
				n.add_child(Build.box(Vector3(0.30, 0.42, 0.03), dark, Vector3(s * (w * 0.5 - 0.17), 0.46, axles[1] + 0.58), Vector3.ZERO, "MudFlap"))
			if kind == "truck":
				n.add_child(Build.box(Vector3(w, 1.90, 4.25), white, Vector3(0, 1.92, 0.96), Vector3.ZERO, "Box"))
				n.add_child(Build.box(Vector3(w + 0.03, 0.20, 4.28), paint, Vector3(0, 1.12, 0.96), Vector3.ZERO, "Band"))
				n.add_child(Build.box(Vector3(0.02, 1.60, 0.02), dark, Vector3(0, 2.02, 3.09), Vector3.ZERO, "Seam"))
				for s in [-1.0, 1.0]:
					n.add_child(Build.cyl(0.02, 1.60, steel, Vector3(s * 0.22, 2.02, 3.105), Vector3.ZERO, 6, "DoorBar"))
			elif kind == "tanker":
				n.add_child(Build.cyl(0.95, 3.9, steel, Vector3(0, 1.84, 0.88), Vector3(90, 0, 0), 20, "Tank"))
				for z in [-1.07, 2.83]:
					n.add_child(Build.sphere(0.95, steel, Vector3(0, 1.84, z), Vector3(1.0, 1.0, 0.16), "TankEnd"))
				for z in [-0.6, 0.88, 2.36]:
					n.add_child(Build.cyl(0.97, 0.08, dark, Vector3(0, 1.84, z), Vector3(90, 0, 0), 20, "Hoop"))
					n.add_child(Build.box(Vector3(1.3, 0.34, 0.16), dark, Vector3(0, 0.94, z), Vector3.ZERO, "Saddle"))
				n.add_child(Build.cyl(0.24, 0.12, dark, Vector3(0, 2.82, 0.15), Vector3.ZERO, 14, "Hatch"))
			else:                      # the council's lift: flat deck, arm folded back, basket on the deck, feet down
				n.add_child(Build.box(Vector3(w, 0.16, 4.25), steel, Vector3(0, 0.99, 0.96), Vector3.ZERO, "Deck"))
				n.add_child(Build.cyl(0.42, 0.24, dark, Vector3(0, 1.19, -0.55), Vector3.ZERO, 16, "TurnTable"))
				n.add_child(Build.box(Vector3(0.46, 1.10, 0.50), paint, Vector3(0, 1.84, -0.55), Vector3.ZERO, "Turret"))
				n.add_child(_pane(Vector2(-0.75, 2.42), Vector2(2.15, 2.02), 0.30, paint, "Boom", 0.28))
				n.add_child(_pane(Vector2(1.9, 2.055), Vector2(2.45, 1.98), 0.20, dark, "BoomTip", 0.18))
				n.add_child(Build.box(Vector3(1.0, 0.06, 0.8), dark, Vector3(0, 1.12, 2.55), Vector3.ZERO, "BasketFloor"))
				for y in [1.45, 1.98]:
					for s in [-1.0, 1.0]:
						n.add_child(Build.box(Vector3(0.05, 0.05, 0.8), dark, Vector3(s * 0.48, y, 2.55), Vector3.ZERO, "BasketRail"))
						n.add_child(Build.box(Vector3(1.0, 0.05, 0.05), dark, Vector3(0, y, 2.55 + s * 0.38), Vector3.ZERO, "BasketRail"))
				for s in [-1.0, 1.0]:
					for z in [2.17, 2.93]:
						n.add_child(Build.box(Vector3(0.05, 0.90, 0.05), dark, Vector3(s * 0.48, 1.55, z), Vector3.ZERO, "BasketPost"))
					for z in [-1.15, 2.72]:
						n.add_child(Build.box(Vector3(0.12, 0.90, 0.12), steel, Vector3(s * 1.02, 0.48, z), Vector3.ZERO, "Leg"))
						n.add_child(Build.box(Vector3(0.30, 0.05, 0.30), dark, Vector3(s * 1.02, 0.03, z), Vector3.ZERO, "Foot"))
				n.add_child(Build.box(Vector3(0.9, 0.12, 0.22), ToonMat.make(Color(1.0, 0.62, 0.18), 0.0, 0.4, Color(1.0, 0.5, 0.1)), Vector3(0, 2.72, f + 0.7), Vector3.ZERO, "Beacon"))
	for s in [-1.0, 1.0]:
		for z in axles:
			n.add_child(Build.cyl(r, 0.24, dark, Vector3(s * (w * 0.5 - 0.13), r, z), Vector3(0, 0, 90), 18, "Wheel"))
			n.add_child(Build.cyl(r * 0.56, 0.26, steel, Vector3(s * (w * 0.5 - 0.125), r, z), Vector3(0, 0, 90), 12, "Hub"))
		n.add_child(Build.box(Vector3(0.32, 0.17, 0.06), lamp, Vector3(s * (w * 0.5 - 0.27), 0.74, -l * 0.5 - 0.03), Vector3.ZERO, "Lamp"))
		n.add_child(Build.box(Vector3(0.26, 0.16, 0.06), tail, Vector3(s * (w * 0.5 - 0.2), 0.76, l * 0.5 + 0.03), Vector3.ZERO, "Tail"))
	return Vector3(w, h, l)


## A wheel arch for a side view, back to front: up from the sill `y0`, over the axle, down.
static func _arch(z: float, axle: float, r: float, y0: float) -> Array:
	var out := [Vector2(z + r, y0)]
	for k in 11:
		var a := PI * k / 10.0
		if axle + sin(a) * r > y0 + 0.01:
			out.append(Vector2(z + cos(a) * r, axle + sin(a) * r))
	out.append(Vector2(z - r, y0))
	return out


## A flat piece lying from a to b in the side view (z, y).
static func _pane(a: Vector2, b: Vector2, width: float, mat: Material, nm: String, thick := 0.03) -> MeshInstance3D:
	var d := b - a
	return Build.box(Vector3(width, thick, d.length()), mat, Vector3(0, (a.y + b.y) * 0.5, (a.x + b.x) * 0.5),
		Vector3(rad_to_deg(atan2(-d.y, d.x)), 0, 0), nm)


## A side view (z, y) given a width; `lean`: how far each side leans in per metre up.
static func _slab(view: Array, width: float, mat: Material, nm: String, lean := 0.0) -> MeshInstance3D:
	var pts := PackedVector2Array(view)
	var area := 0.0
	var low := INF
	for k in pts.size():
		var q := pts[(k + 1) % pts.size()]
		area += pts[k].x * q.y - q.x * pts[k].y
		low = minf(low, pts[k].y)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := func(p: Vector2, s: float) -> Vector3:
		return Vector3(s * (width * 0.5 - lean * (p.y - low)), p.y, p.x)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
		var nrm := (b - a).cross(c - a).normalized()
		var turn := nrm.dot(out) > 0.0           # Godot's front is clockwise
		for v: Vector3 in ([a, c, b] if turn else [a, b, c]):
			st.set_normal(nrm if turn else -nrm)
			st.set_uv(Vector2(v.z, v.y))
			st.add_vertex(v)
	var idx := Geometry2D.triangulate_polygon(pts)
	for s: float in [-1.0, 1.0]:
		for k in range(0, idx.size(), 3):
			tri.call(at.call(pts[idx[k]], s), at.call(pts[idx[k + 1]], s), at.call(pts[idx[k + 2]], s), Vector3(s, 0, 0))
	for k in pts.size():
		var p := pts[k]
		var q := pts[(k + 1) % pts.size()]
		var out := Vector3(0, -(q.x - p.x), q.y - p.y) * signf(area)
		tri.call(at.call(p, -1.0), at.call(p, 1.0), at.call(q, 1.0), out)
		tri.call(at.call(p, -1.0), at.call(q, 1.0), at.call(q, -1.0), out)
	# with an index, like Godot's own boxes: Build.join drops the faces of a mesh without one as soon as it
	# meets one that has it (the truck's cab with the band on its box: no front from the side)
	st.index()
	return Build.node(st.commit(), mat, Transform3D.IDENTITY, nm)


## How wide a strip ahead it watches: its own lane, not the one beside it.
func _probe_width() -> float:
	return 1.8


## Off the lane, on a side turning: nobody on the lane has to mind it.
func off_road() -> bool:
	if (nails != null and nails.aside()) or (scold != null and scold.aside()):
		return true
	return spur == Spur.AWAY or (spur != Spur.NONE and absf(_lat_of(_pos, clampi(int(progress), 0, route.point_count() - 1))) > 4.0 + body_half)


func _mouth() -> Turning:
	return ends[1] if direction > 0 else ends[0]


## Off the lane into the turning, once there is a gap and nobody is coming out.
func _turn_in(t: Turning) -> bool:
	if not t.lets_in(self) or t.parked.size() > 5 or not _gap_at(t, false, 5.0 if _gap_t < 10.0 else 3.0):
		return false
	_gap_t = 0.0
	_at = t
	t.moving = self
	spur = Spur.ARRIVING
	_line = t.line(direction, true)
	_line_s = (5.0 - (float(t.i - direction * Turning.LEAD) - progress) * float(direction)) * Route.SAMPLE_SPACING
	var standing := 0
	for c in t.parked:
		standing += 1 if c.visible else 0
	_line_end = float(_line.size() - 1) * Turning.STEP - 1.5 - body_half - Turning.SLOT * float(standing)
	# from where it is, not from the middle of its lane: that was a hop of up to 1 m
	_shift = _pos - (_line_point(_line, _line_s + body_half * 0.6) + _line_point(_line, _line_s - body_half * 0.6)) * 0.5
	_shift_s = _line_s
	_over = 0
	_pass = {}
	_dodge = 0.0
	_dodge_v = 0.0
	_slope = 0.0
	_goal = 0.0
	return true


## Out again, nose first (they turned in the yard behind the shed).
func _come_out() -> void:
	direction = -1 if _at == ends[1] else 1
	spur = Spur.LEAVING
	_at.parked.erase(self)
	_at.leaving = self
	_line = _at.line(direction, false)
	_line_s = 1.5 + body_half
	_line_end = float(_line.size() - 1) * Turning.STEP - 5.0 * Route.SAMPLE_SPACING
	_looked_ok = false
	_gap_t = 0.0
	# nose 5 m from the lane's middle
	var s := _line.size() - 1
	while s > 0 and absf(_lat_of(_line[s], _at.i)) < 5.0 + body_half:
		s -= 1
	_give_way = float(s) * Turning.STEP
	if traffic != null:
		traffic.last_out = 0.0
	# nobody sees the track: it is at the lane already, and the track free again soon
	if not _anyone_within(150.0) and not _seen(_line_point(_line, _give_way)) and not _seen(_line_point(_line, _line_s)):
		_line_s = maxf(_line_s, _give_way)
	_show(true)
	_position_on_road()
	reset_physics_interpolation()


func _shed_unseen() -> bool:
	# a post or a passing car hides it for a moment only: with somebody near it drives all the way
	return not _anyone_within(110.0) and not _seen(_pos) and not _seen(_line_point(_line, _line_end))


## Straight into `t`'s shed, out of the way (tests).
func put_away(t: Turning, for_s: float) -> void:
	if nails != null:
		nails.end()
	if scold != null:
		scold.end()
	if _at != null:
		_at.parked.erase(self)
		_at.let_go(self)
	_at = t
	_stop_backing()
	# a side road outside its own stretch: the stretch reaches there from now on. Else it came out, stood at the far end
	# of its stretch for all to see and only its count drove on (`_frame` ends there; 2026-12-25)
	if not t in ends and t.road == route:
		if t.i >= last:
			set_stretch(ends[0], t)
		else:
			set_stretch(t, ends[1])
	direction = -1 if t == ends[1] else 1
	spur = Spur.AWAY
	speed = 0.0
	rest = for_s
	progress = float(t.i)
	_turn_at = -1.0
	_line = t.line(direction, true)
	_line_s = float(_line.size() - 1) * Turning.STEP - 1.5 - body_half
	_line_end = _line_s
	t.parked.append(self)
	_show(false)
	_position_on_road()


## Onto the lane at sample `at`, going `way`, already rolling. Only where nobody can see it, nor
## where it was (Traffic looks). `a`, `z`: the turnings it goes between, null = the lane's own end.
func enter_lane(at: float, way: int, a: Turning, z: Turning) -> void:
	if nails != null:
		nails.end()
	if scold != null:
		scold.end()
	_fence_at = INF
	if _at != null:
		_at.parked.erase(self)
		_at.let_go(self)
	_at = null
	_stop_backing()
	set_stretch(a, z)
	set_temper(temper)               # its own pace again
	_heal()
	spur = Spur.NONE
	direction = way
	progress = at
	_turn = -1.0
	_pass = {}
	_dodge = 0.0
	_dodge_v = 0.0
	_slope = 0.0
	_goal = 0.0
	_over = 0
	_over_who = null
	_over_rest = 0.0
	_blink = 0
	_pause = 0.0
	_touch_t = 0.0
	_gap_t = 0.0
	_stuck_t = 0.0
	held = false
	hurry = false
	creep = false
	waiting = false
	gave_turn = false
	_drop_plan()
	_waved = 0
	_aside_t = 0.0
	_keep_t = 0.0
	_mouth_t = 0.0
	_gives = null
	_gave = null
	_forget()
	_top = _road_speed()
	speed = _top
	_sleep_t = 0.0
	_show(true)
	_position_on_road()
	reset_physics_interpolation()


func set_stretch(a: Turning, z: Turning) -> void:
	ends = [a, z]
	first = a.i if a != null else 12
	last = z.i if z != null else route.point_count() - 12
	_turn_at = -1.0


func _show(on: bool) -> void:
	visible = on and active
	collision_layer = 1 if on and active else 0
	collision_mask = 1 | 8 | 64 if on and active else 0      # with only the layer off the van still ran into it, unseen


func _drive_spur(delta: float) -> void:
	slowing = false
	if spur == Spur.AWAY:
		speed = 0.0
		waiting = false
		rest -= delta
		if visible:
			if _looked and not _seen(_pos):
				_show(false)
				_heal()
		# inside the dark shed it may turn round unless somebody is near
		if rest <= 0.0 and _looked and _at.leaving == null and not (_at.narrow and _at.moving != null) and (traffic == null or traffic.may_leave(_at, self)):
			var free := true
			for c in _at.parked:
				free = free and (c == self or not c.visible)
			for c in _all:           # let the one that wants in go first, but not for ever
				free = free and not (rest > -6.0 and c.route == route and c != self and c._mouth() == _at and c.spur == Spur.NONE and c.active \
					and absf(c.progress - float(_at.i)) < 30.0)
			if free and (not _anyone_within(45.0) if visible else not _seen(_line_point(_at.line(direction, true), INF))):
				_come_out()
		return
	if _spur_back(delta):
		return
	var len := _line_end - _line_s
	var top := 4.5 if _line_s < 22.0 else 7.0      # brisker once round the corner, down the ramp
	if spur == Spur.LEAVING and _line_s < _give_way + 0.05:
		_gap_t += delta if speed < 0.1 else 0.0
		if _looked:
			_looked_ok = (not held or told()) and _gap_at(_at, true, 5.0 if _gap_t < 10.0 else 3.0)
		if not _looked_ok:
			len = _give_way - _line_s
	if _looked:
		var was := waiting
		waiting = false
		for n in _hits(_probe_pose(3.5), Vector3(half_width * 2.0, 1.1, 3.5), false):
			if n is TrafficCar and _stuck_t > 12.0:
				continue             # watched, so it can't be put away: it squeezes past
			if not (n is TrafficCar and (n as TrafficCar).spur == Spur.AWAY and not n.visible):
				waiting = true
				if was and speed < 0.1 and not n is TrafficCar:
					honk()
	# one that came round the queue stands nose to tail with it, and neither can go: a jam (2026-12-23)
	_stuck_t = _stuck_t + delta if spur == Spur.ARRIVING and (waiting or _stuck_t > 12.0) else 0.0
	if _stuck_t > 5.0 and _looked and _shed_unseen():
		_line_s = _line_end
	if _touch_t > 0.0:
		_touch_t -= delta
		waiting = true
	if spur == Spur.ARRIVING or not _looked_ok:
		top = minf(top, sqrt(maxf(0.0, 3.0 * len)))
	elif _line_s > _give_way + 6.0:
		top = 8.0
	if creep:
		top = minf(top, 4.0)
	speed = move_toward(speed, 0.0 if waiting else top, (HARD_BRAKE if waiting else 2.2 if top > speed else 4.0) * delta)
	_line_s = minf(_line_s + speed * delta, _line_end)
	progress = clampf(float(_at.i) + (_pos - route.point(_at.i)).dot(route.forward(_at.i)) / Route.SAMPLE_SPACING, 0.0, float(route.point_count() - 2))
	_blink = 1 if _at.crosses(direction) else 2
	if spur == Spur.ARRIVING:
		if off_road():
			_blink = 0
		if _looked and off_road() and _shed_unseen():      # out of sight already: in the shed
			_line_s = _line_end
		if _line_end - _line_s < 0.15:
			speed = 0.0
			spur = Spur.AWAY
			_blink = 0
			rest = randf_range(REST.x, REST.y)
			_at.let_go(self)
			_at.parked.append(self)
			direction = -1 if _at == ends[1] else 1
			_turn_at = -1.0
	elif _line_s >= _line_end - 0.01:
		# in its own lane, straight on from where it is
		spur = Spur.NONE
		_at.let_go(self)
		_blink = 0
		_turn_at = -1.0
		progress = float(_at.i + direction * (Turning.LEAD - 0))
		_load_frame(progress)
		progress += (_pos - _fp).dot(_ff) * float(direction) / Route.SAMPLE_SPACING
		_load_frame(progress)
		_dodge = (_pos - _fp).dot(_fl) - lane_offset
		_dodge_v = 0.0
		_forget()


func _line_point(l: PackedVector3Array, s: float) -> Vector3:
	if s < 0.0:                      # not there yet: straight on back (both axles on one spot had no heading)
		return l[0] + (l[0] - l[1]).normalized() * minf(-s, 20.0)
	var at := clampf(s / Turning.STEP, 0.0, float(l.size() - 1) - 0.001)
	return l[int(at)].lerp(l[int(at) + 1], at - floorf(at))


## Can anybody see a car that stands there? Near by always counts.
func _seen(p: Vector3) -> bool:
	if _at != null and _at.dark(p):      # deep in the tunnel: black, whoever looks in
		return false
	for n in get_tree().get_nodes_in_group("player"):
		var eye := (n as Node3D).global_position + Vector3.UP * 1.6
		var d := eye.distance_to(p)
		if d < 18.0:
			return true
		if d > 260.0:
			continue
		var skip: Array[RID] = [get_rid()]
		for o in [Vector3.UP * 0.8, Vector3.UP * 1.7]:
			var q := PhysicsRayQueryParameters3D.create(eye, p + o, 1, skip)
			var van := get_tree().get_first_node_in_group("camper") as Camper
			if van != null:
				q.exclude = [get_rid(), van.get_rid()]
			if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
				return true
	return false


## Out on the road, or put away (mood curve): hidden, no collision, no driving.
func set_active(on: bool) -> void:
	if on == active:
		return
	active = on
	_drop_mood()
	if nails != null and not on:
		nails.end()
	if scold != null and not on:
		scold.end()
	_show(on and (spur != Spur.AWAY))
	set_physics_process(on)
	_toot = -1.0
	if _horn != null:
		_horn.target = 0.0


func _physics_process(delta: float) -> void:
	if route == null:
		return
	_sleep_t -= delta
	if _sleep_t <= 0.0:
		_sleep_t = 0.5
		_asleep = not _anyone_within(SLEEP_BEYOND)
		_far = _asleep or not _anyone_within(FAR)
		if _far and (limping or (wreck == Wreck.ROADSIDE and _wreck_t > 60.0)):
			_heal()
		var near := get_tree().get_first_node_in_group("camper") as Camper
		_near_van = near != null and near.global_position.distance_to(global_position) < 60.0
	if _asleep:
		if scold != null:
			scold.end()
		return
	var every := 6 if spur == Spur.AWAY and not visible else 3 if _far else 1
	if every > 1:
		_skip += 1
		if _skip < every:
			return
		_skip = 0
		delta *= float(every)
	_look_t -= delta
	_looked = _look_t <= 0.0
	if _looked:
		_look_t = LOOK_EVERY
	_hit_rest -= delta
	_waved_t = maxf(0.0, _waved_t - delta)
	_horn_tick(delta)
	var was := speed
	if nails != null and (wreck != Wreck.NONE or spur != Spur.NONE):
		nails.end()
	if mood != null and (wreck != Wreck.NONE or spur != Spur.NONE or _turn >= 0.0 or (nails != null and nails.wheel)):
		_drop_mood()
	if _looked and _near_van:
		HornReply.listen(self)
		NailStop.mind_van(self)
	if scold != null and scold.drive(delta):
		pass
	elif wreck != Wreck.NONE:
		_drive_wreck(delta)
	elif nails != null and nails.wheel:
		nails.drive(delta)
	elif spur != Spur.NONE:
		_drive_spur(delta)
	elif _turn >= 0.0:
		_drive_turn(delta)
	elif not _mood_drives(delta):
		_drive_lane(delta)
	_dec = lerpf(_dec, maxf(0.0, (was - speed) / maxf(delta, 0.001)), minf(1.0, delta * 8.0))
	_know_stuck(delta)
	if _near_van and visible:
		_touch_van(delta)
	if spite != null:
		spite.tick(delta)
	_position_on_road()
	if not _far:
		_show_brakes(waiting or lets_van or _pause > 0.0 or speed < was - 0.5 * delta)
		_show_blinkers(delta)
	if flash_t > 0.0 or _flash != null:
		VanSignal.show_flash(self)


func _mood_drives(delta: float) -> bool:
	var m := mood                    # held here: it may let go of the car while it drives
	return m != null and m.drive(delta)


func _drop_mood() -> void:
	if mood != null:
		mood.close()
		mood = null
	reply = null


func _drive_lane(delta: float) -> void:
	var stop_at := float(last if direction > 0 else first)
	var left_m := (stop_at - progress) * float(direction) * Route.SAMPLE_SPACING
	if left_m < 110.0:
		if _turn_at < 0.0:
			_turn_at = _find_turn(stop_at) if _mouth() == null else stop_at - float(direction * Turning.LEAD)
		left_m = (_turn_at - progress) * float(direction) * Route.SAMPLE_SPACING
	if _looked:
		if _pass.is_empty():
			_look(left_m)
			mood = DriverMood.wanted(self, left_m) if (blind_to == null or _lead != blind_to) and not is_stuck() and not told() and _aside_t <= 0.0 else null      # no games with whoever helps it
		else:
			waiting = _pass_blocked()
			slowing = true
		NailStop.meet(self)
		if spur != Spur.NONE or (nails != null and nails.wheel):      # it was put away, or pulls over
			return
		FenceEye.look(self)
		if _turn >= 0.0:
			return
	if _steer_aside(delta) or _unjam(delta):
		return
	if _mouth_wait(delta, left_m):
		return
	if _touch_t > 0.0:                # just touched something: stand a moment
		_touch_t -= delta
		waiting = true
	var target := 0.0
	var rate := 5.5 if Spite.flees(self) else 3.0 if hurry or temper == Temper.FAST or _over == 2 else 2.0
	if not _pass.is_empty():
		target = 0.0 if waiting else PASS_SPEED
		if target < speed:
			rate = 12.0 if waiting else 5.0
	else:
		target = _follow(delta)
		var r := reply
		if r != null:
			target = r.speed(target, delta)
		if target < speed:
			rate = _brake_rate
	var to_end := sqrt(maxf(0.0, 2.0 * 2.5 * left_m)) + 0.15
	var t := _mouth()
	if t != null and left_m < 45.0:
		if _over == 0:
			_blink = 1 if t.crosses(direction) else 2
		if _looked:
			_looked_ok = t.lets_in(self) and _gap_at(t, false, 5.0)
		if _looked_ok:                 # nobody to wait for: straight in
			to_end = maxf(to_end, 4.0)
	to_end = minf(to_end, minf(FenceEye.top(self), NailStop.top(self)))
	to_end = minf(to_end, _let_go_first(delta))
	to_end = minf(to_end, VanSignal.top(self, delta))
	if pushes_van:
		rate = maxf(rate, 3.0)
	if traffic != null and traffic.foot != null:
		to_end = minf(to_end, traffic.foot.top(self))
	if creep:
		target = minf(target, 4.0)
	if hurry and speed > 10.5:
		hurry = false
	if to_end < target:
		target = to_end
		if speed > target:
			rate = maxf(rate, HARD_BRAKE if lets_van else 5.0)
	if scare > 0.0:
		scare -= delta
		waiting = true
		target = 0.0
		rate = HARD_BRAKE
	speed = move_toward(speed, target, rate * delta)
	_held_up(delta)
	var step := minf(speed * delta, maxf(left_m, 0.0))
	progress += float(direction) * step / Route.SAMPLE_SPACING
	if not _pass.is_empty():
		_pass["s"] = float(_pass["s"]) + step
		# the rear axle rolls along the way round, the body in front of it: nothing slides
		var off := _pass_offset(float(_pass["s"]))
		_slope = (_pass_offset(float(_pass["s"]) + 0.2) - off) / 0.2
		_dodge = off + _rear() * sin(atan(_slope))
		if float(_pass["s"]) >= float(_pass["out"]) + 12.0:
			_pass = {}
			_dodge = 0.0
			_slope = 0.0
			_dodge_v = 0.0
			_goal = 0.0
			_forget()
	elif left_m <= (0.6 if _mouth() != null else 0.05):
		if _mouth() == null:
			speed = 0.0
			_start_turn()
		elif not _turn_in(_mouth()):
			_gap_t += delta
	else:
		_steer_to(_goal, minf(4.0 if reply is HeadOn else 2.2, speed * 0.28), 1.0, delta)


## Sideways only the way wheels do it: the body turns no faster than its front wheels can lead it, the rear axle
## rolls where the body points (`way` -1: in reverse). `most`: m/s sideways.
func _steer_to(goal: float, most: float, way: float, delta: float) -> void:
	var r := _rear()
	var err := atan(_slope)
	var rear := _dodge - r * sin(err)
	if speed > 0.02:
		var v := clampf((goal - (_dodge if way > 0.0 else rear)) * 1.3, -most, most)
		var fast := minf(speed * tan(_lock()) / _base(), 4.0 / maxf(speed, 1.0))
		err = move_toward(err, way * asin(clampf(v / speed, -0.6, 0.6)), fast * delta)
		rear += way * speed * sin(err) * delta
	_dodge = rear + r * sin(err)
	_dodge_v = way * speed * sin(err)
	_slope = tan(err)


var _brake_rate := 2.5
var _dec := 0.0                  ## m/s2 it slows down by now: what those behind see of its brake lights
var _sent := false               ## backs up because a player said so
var _back_ok := false
const VAN_ROOM := 5.5             ## m a waiting car leaves behind the standing van, to work at its back doors


## The speed the driver wants now, from what they have seen; sets how hard
## they brake for it. Something new counts only after REACT.
func _follow(delta: float) -> float:
	_brake_rate = 2.5
	var top := _top
	if _over == 2:
		top = minf(maxf(_over_v, 4.0), _curve_top) if _dodge < -1.0 else minf(_top, _lead_speed_of(_over_who) + 1.0)
	elif _over == 4:
		top = maxf(0.0, _lead_speed_of(_over_who) - 4.0)
		_brake_rate = 6.0
	if _touch_t > 0.0:
		_brake_rate = HARD_BRAKE
		return 0.0
	if _lead == null:
		waiting = false
		slowing = false
		_notice = 0.0
		return top
	_lead_gap -= (speed - _lead_v) * delta
	_lead_t += delta
	var g := _lead_gap
	# before the driver has even seen them: stepping out right in front of one hits just the same
	if g < 0.4 and speed > 2.5 and _lead is PlayerRig:
		if blind_to == null or not traffic.foot.hit(self, _lead as PlayerRig):
			(_lead as PlayerRig).knock(_heading * speed * 0.9 + Vector3.UP * 2.5, self)
		honk()
		_touch_t = 3.0
		Spite.did(self, "knock")
	if _lead_t < REACT or (blind_to != null and _lead == blind_to):
		return minf(top, speed + 0.01)
	var need := 0.0
	var want := top
	var van := _lead is Camper
	if _lead_v < -1.0:                 # coming at it in its own lane
		if van:
			HeadOn.meet(self, g, speed - _lead_v)
		# overtaking and quicker past than back (_overtaking has worked it out): no stopping in the wrong lane
		if g / (speed - _lead_v) < (1.2 if _over == 2 else 4.5):
			need = 6.0
			want = 0.0
			honk()
	else:
		var closing := speed - _lead_v
		if closing > 0.0:
			need = closing * closing / (2.0 * maxf(g - _lead_room, 0.3))
		if _lead is TrafficCar and speed > 3.0 and (_lead as TrafficCar)._dec > 1.0:      # its brake lights: where will it stand?
			var on := _lead_v * _lead_v / (2.0 * (_lead as TrafficCar)._dec)
			need = maxf(need, speed * speed / (2.0 * maxf(g - _lead_room + on, 0.3)))
		want = clampf(_lead_v + (g - _lead_room - speed * ((0.5 if temper == Temper.FAST else 0.8) * VanSignal.headway(self) if van else 0.8 if temper == Temper.FAST else 1.2)) * 0.6, 0.0, top)
	waiting = _lead_v < 1.0 and g < LOOK_AHEAD
	if waiting and _lead_v > -1.0 and g < _lead_room + 1.0:
		want = 0.0
	slowing = not waiting and want < top - 1.0
	_notice = _notice + delta if need > 1.2 else maxf(0.0, _notice - delta * 0.5)
	if want < speed and _notice >= (0.35 if van and VanSignal.crowds(self) else VAN_REACT if van else REACT):
		_brake_rate = clampf(need * 1.25, 2.5, HARD_BRAKE)
	elif van and need > 2.5 and speed > 6.0:
		_brake_rate = 0.4                # not seen yet: the foot only comes off
	if _lead is TrafficCar and _lead_v > -1.0 and g < _lead_room and want < speed:      # too close already, and that one still slows down
		_brake_rate = maxf(_brake_rate, 6.0)
	return minf(want, top)


func _lead_speed_of(n: Node3D) -> float:
	if not is_instance_valid(n):
		return 0.0
	if n is TrafficCar:
		return (n as TrafficCar).speed
	return maxf(0.0, (n as Camper).linear_velocity.dot(_heading)) if n is Camper else 0.0


func _forget() -> void:
	_lead = null
	_lead_gap = INF
	_lead_t = 0.0
	_notice = 0.0
	_follow_t = 0.0
	_drop_mood()


# --- looking at the road, ten times a second

func _look(left_m: float) -> void:
	_load_frame(progress)
	_top = VanSignal.eager(self, _road_speed())
	var was := _lead
	_lead = null
	_lead_gap = INF
	_lead_rank = INF
	var see := maxf(120.0, speed * 7.0)       # m: at 60 mph it needs 140 to stop gently
	for c in _all:
		if c == self or c.route != route or not c.active or c.off_road():
			continue
		var along := (c.progress - progress) * float(direction) * Route.SAMPLE_SPACING
		if along < -4.0 or along > see:
			continue
		var half := c.body_half
		var wide := c.half_width
		var room := 3.5
		var v := 0.0 if c._backing else c.speed if c.direction == direction else -c.speed
		if c.mood != null:                 # it may be backing up
			v *= c._way
		if c._turn >= 0.0 and c._turn_s <= 0.01 and c.direction == direction:
			room = 7.0                       # about to turn round: it needs the room
		if c._turn >= 0.0 and c._turn_s > 0.01 and c.speed < 0.1 and c.wreck == Wreck.NONE:
			# stuck across the road: past it if there is room, instead of both waiting for each other
			var co := c._heading.dot(_ff)
			var si := sqrt(maxf(0.0, 1.0 - co * co))
			along = (c._pos - _pos).dot(_ff)
			half = c.body_half * absf(co) + c.half_width * si
			wide = c.half_width * absf(co) + c.body_half * si
			room = 2.5
			v = 0.0
		elif c.wreck != Wreck.NONE or (c._turn >= 0.0 and c._turn_s > 0.01):
			half += 1.5 if c.wreck == Wreck.NONE else 0.4
			wide = 2.6 if c.wreck == Wreck.NONE else 1.4
			room = 7.0
			v = 0.0
		elif c.spur != Spur.NONE:          # turning off, or coming out
			var co := c._heading.dot(_ff)
			var si := sqrt(maxf(0.0, 1.0 - co * co))
			half = c.body_half * absf(co) + c.half_width * si
			wide = c.half_width * absf(co) + c.body_half * si
			v = c.speed * co if absf(co) > 0.8 else 0.0
		_consider(c, along, _lat_of(c._pos, int(c.progress)), half, wide, v, room)
	if traffic != null:
		for j in traffic.jams:
			j.hold_off(self)
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van != null and van.global_position.distance_to(_pos) < see + 5.0:
		var i := _van_sample(van)
		if i >= 0:
			var f := _along(i)
			var nose := -van.global_basis.z
			var mid := van.global_position + nose * VAN_MID
			var co := minf(absf(nose.dot(f)), 1.0)
			var si := sqrt(1.0 - co * co)
			var v := van.linear_velocity.dot(f)
			_consider(van, (float(i) - progress) * float(direction) * Route.SAMPLE_SPACING + (mid - route.point(i)).dot(f),
				_lat_of(mid, i), VAN_HALF * co + 1.12 * si, 1.12 * co + VAN_HALF * si, v,
				LetTurn.room(self, van, lerpf(7.0, 2.5, clampf(v / 4.0, 0.0, 1.0))))
	for w: Array in DriverMood.people(self):      # the players and Naresh, on foot
		var p := w[0] as Node3D
		var i := int(w[1])
		if Spite.ignores(self, p) or _turns_before(p):
			continue
		_consider(p, (float(i) - progress) * float(direction) * Route.SAMPLE_SPACING + (p.global_position - route.point(i)).dot(_along(i)),
			_lat_of(p.global_position, i), 0.4, 0.4, 0.0, 3.5)
	LetTurn.keep_clear(self)
	if _lead != was:
		_lead_t = 0.0 if was == null else minf(_lead_t, REACT * 0.5)      # already watching: quicker
		_follow_t = 0.0
		if _lead == null:
			_notice = 0.0
	# out of the way of somebody coming head on; else its own business
	if _lead != null and _lead_v < -1.0 and _lead_t >= REACT and _over < 2:
		_goal = reply.side(1.3) if reply is HeadOn else 1.3
		return
	if _keep_t > 0.0:                # waved aside and then on: past the trouble on that side first
		_goal = _aside
		return
	_overtaking(left_m)
	if _over < 2:
		_goal = _corner_cut() + Spite.weave(self)
		if reply != null:
			_goal = reply.side(_goal)


## Somebody on foot past its turning and clear of the way in: it never gets there, so they are none of its business.
func _turns_before(p: Node3D) -> bool:
	var t := _mouth()
	if t == null or _turn_at < 0.0:
		return false
	var at := p.global_position
	if (float(route.nearest(at.x, at.z)["index"]) - _turn_at) * float(direction) * Route.SAMPLE_SPACING < body_half:
		return false
	for q in t.line(direction, true):
		if Vector2(q.x - at.x, q.z - at.z).length() < half_width + 0.8:
			return false
	return true


## Is this thing in the strip it drives in, or wants to? Keeps the most pressing.
func _consider(n: Node3D, along: float, lat: float, half: float, wide: float, v: float, room: float) -> void:
	var gap := along - half - body_half
	if gap < -1.0:
		# already in the back of one that drives ahead in the same lane: let it go on. Not looked at, the two drove on
		# inside each other (the user, 2026-12-30)
		var c := n as TrafficCar
		if c == null or along < 0.3 or v < 0.0 or _over != 0 or c._over != 0 or c.direction != direction \
				or c.spur != Spur.NONE or c._turn >= 0.0 or c.wreck != Wreck.NONE:
			return
	var reach := wide + half_width + 0.25
	var here := absf(lat - lane_offset - _dodge) < reach
	if _over >= 2 and n == _over_who:
		if not here or gap > 2.5:
			return
	elif not here and absf(lat - lane_offset - _goal) >= reach:
		return
	elif _over == 3 and here and absf(lat - lane_offset - _goal) >= reach:
		# going back in: it is out of this one's way before they meet, so it must not stop for it out here
		var on := (reach - absf(lat - lane_offset - _dodge)) / minf(0.24, 1.9 / maxf(speed, 1.0))
		if gap > on * (1.0 + maxf(-v, 0.0) / maxf(speed, 3.0)):
			return
	# the nearest one counts; oncoming ones sooner. With + v * 2 a standing car further on came before the moving one
	# right in front, and a file braked for the same spot, through each other (the user, 2026-12-25)
	var rank := gap + minf(v, 0.0) * 2.0
	if rank < _lead_rank:
		_lead_rank = rank
		_lead = n
		_lead_gap = gap
		_lead_v = v
		_lead_half = half
		_lead_room = room


func _along(i: int) -> Vector3:
	var f := route.forward(i) * float(direction)
	f.y = 0.0
	return f.normalized()


## Metres left of the road's middle, the way this car goes.
func _lat_of(p: Vector3, i: int) -> float:
	var f := _along(i)
	var d := p - route.point(i)
	return d.x * f.z - d.z * f.x


func _van_sample(van: Camper) -> int:
	var now := Engine.get_physics_frames()
	if _van_at_route != route or absi(now - _van_at_frame) > 4:
		_van_at_frame = now
		_van_at_route = route
		var n := route.nearest(van.global_position.x, van.global_position.z)
		_van_at = int(n["index"]) if float(n["dist"]) < 9.0 else -1
	return _van_at


## As fast as the bends ahead allow, seen early enough to brake for them.
func _road_speed() -> float:
	var top := cruise * (0.5 if limping else 1.0)
	var i := int(progress)
	var grip := 4.5 if temper == Temper.FAST or Spite.flees(self) else 3.0
	_curve_top = 99.0
	# from 60 mph down to a tight bend takes 140 m
	for k in (9 if maxf(top, speed) > 13.0 else 4):
		var at := i + direction * (k * 9)
		var bend := _along(clampi(at, 0, route.point_count() - 1)).angle_to(_along(clampi(at + direction * 8, 0, route.point_count() - 1)))
		if bend > 0.03:
			_curve_top = minf(_curve_top, sqrt(grip * 16.0 / bend + 4.6 * float(k) * 18.0))
	_curve_top = maxf(_curve_top, 4.0)
	return maxf(minf(top, _curve_top), 4.0)


## Fast drivers cut some right-hand bends, a hand's width over the middle.
func _corner_cut() -> float:
	if temper != Temper.FAST or (int(progress) / 60 + look) % 3 != 0:
		return 0.0
	var i := clampi(int(progress) + direction * 4, 0, route.point_count() - 1)
	var j := clampi(i + direction * 8, 0, route.point_count() - 1)
	var a := _along(i)
	var b := _along(j)
	if b.dot(Vector3(a.z, 0.0, -a.x)) > -0.11 or _oncoming(200.0):
		return 0.0
	return -1.9


# --- overtaking something slow, van or car

func _overtaking(left_m: float) -> void:
	_over_rest -= LOOK_EVERY
	_over_t += LOOK_EVERY
	_watch_signal(_over_who if _over > 0 else _lead)
	if _over == 0:
		_blink = 0
		var slow_one := _lead != null and _lead_t > REACT and _lead_v > 1.5 and _lead_v < _top - 2.5 \
			and _lead_gap < speed * 1.6 + 10.0 and not _lead is PlayerRig \
			and not (_lead is TrafficCar and (_lead as TrafficCar)._over > 0)
		_follow_t = _follow_t + LOOK_EVERY if slow_one else 0.0
		var left := _lead is Camper and (_lead as Camper).indicator == 2 and VanSignal.headway(self) != 1.0      # it pulls over: past it sooner
		if temper == Temper.SLOW or limping or _over_rest > 0.0 or _follow_t < float(TAILS[mind]) * (0.3 if left else 1.0):
			return
		if _told_off():
			return                   # it wants to go right itself: stay behind
		if _backing or jam_hold:
			return
		if _mouth() != null and left_m < 130.0 and _lead is TrafficCar:
			_over_rest = 2.0         # nobody goes round the queue at the side track
			return
		_over_who = _lead
		if _way_clear(left_m):
			_over = 1
			_over_t = 0.0
			_blink = 1
			if _over_who is Camper:
				honk()
		else:
			_over_rest = 0.5
		return
	if not is_instance_valid(_over_who):
		_over = 3
	var along := _along_to(_over_who) if _over != 3 else 0.0
	match _over:
		1:
			if _told_off():
				_over = 0
				_over_rest = 1.5
				_blink = 0
			elif _over_t >= (0.9 if mind == Mind.AGGRESSIVE else 1.6):
				if _lead == _over_who and _way_clear(left_m):
					_over = 2
					_over_t = 0.0
					_squeeze = 0.0
					_goal = -(LANE_OFFSET * 2.0 - 0.2)
				else:
					_over = 0
					_over_rest = 1.5
		2:
			var theirs := _lead_speed_of(_over_who)
			_over_v = minf(maxf(cruise, theirs + 5.0), TOP_PASS)
			var clear := _lead_half_of(_over_who) + body_half
			# somebody coming after all: whichever is quicker, on past it or back behind it
			var fin := maxf(along + clear + 5.0, 0.0) / maxf((speed + _over_v) * 0.5 - theirs, 1.0) + 1.6
			var over := maxf(speed - theirs, 0.0)
			var back := over / 6.0 + sqrt(maxf(clear + 2.5 - along + over * over / 12.0, 0.0) * 0.5) + 1.6
			var bad := _meet_time() < fin + (0.0 if mind >= Mind.ARROGANT else 0.8)      # pushy ones go through with it
			if bad:
				_over_v = minf(_over_v + 4.0, TOP_PASS)
			var next := _slot_taken() if along < -(clear + 5.0) else null
			if next != null:
				_over_who = next         # somebody is just there: past that one too
				_over_t = 0.0
			elif along < -(clear + 5.0) and _van_in_the_way():
				# the one it passed was waiting behind the standing van: round that too, not back in and into it
				_over_who = get_tree().get_first_node_in_group("camper") as Camper
				_over_t = 0.0
			elif along < -(clear + 5.0):
				_over = 3
				_goal = 0.0
				_blink = 2
			elif (bad and back < fin) or (along > -1.0 and _over_t > 14.0) or (_told_off() and along > _lead_half_of(_over_who)):
				_over = 4
				_over_t = 0.0
			elif along > -clear and along < clear and _dodge < -2.0:
				# it is coming over: toot, move out as far as the verge allows
				var edge := absf(_side_of(_over_who) - lane_offset - _dodge) - half_width - 1.12
				_squeeze = _squeeze + LOOK_EVERY if edge < 0.5 else 0.0
				if _squeeze > 0.6:
					_goal = -(lane_offset + Landscape.ROAD_HALF + 0.4)
					honk()
		4:
			if along > _lead_half_of(_over_who) + body_half + 2.5:
				_over = 3
				_goal = 0.0
				_blink = 2
			elif along < -(_lead_half_of(_over_who) + body_half + 3.0) and _slot_taken() == null:
				_over = 3                # the other one braked harder: in front of it, then
				_goal = 0.0
				_blink = 2
			elif _over_t > 6.0 and speed > 2.0 and _meet_time() > 12.0:
				_over = 2
				_over_t = 0.0
		3:
			_goal = 0.0
			if absf(_dodge) < 0.3:
				_over = 0
				_over_rest = 5.0
				_blink = 0


func _van_in_the_way() -> bool:
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van == null or van == _over_who or _van_sample(van) < 0 or _lead_speed_of(van) > speed - 3.0:
		return false
	var m := _along_to(van)
	return m > -(VAN_HALF + body_half) and m < VAN_HALF + body_half + 8.0 + speed * 2.0 and absf(_side_of(van) - lane_offset) < 2.4


func _lead_half_of(n: Node3D) -> float:
	return (n as TrafficCar).body_half if n is TrafficCar else VAN_HALF


func _along_to(n: Node3D) -> float:
	if n is TrafficCar:
		return ((n as TrafficCar).progress - progress) * float(direction) * Route.SAMPLE_SPACING
	var mid := n.global_position - n.global_basis.z * VAN_MID
	return (mid - _pos).dot(_heading)


func _side_of(n: Node3D) -> float:
	return _lat_of(n.global_position, clampi(int(progress + _along_to(n) * float(direction) / Route.SAMPLE_SPACING), 0, route.point_count() - 1))


## Straight enough to see, long enough, nobody coming, nobody passing it from
## behind and a gap to go back into.
func _way_clear(left_m: float) -> bool:
	var v := _lead_speed_of(_over_who)
	var fast := minf(minf(maxf(cruise, v + 5.0), TOP_PASS), _curve_top)
	if fast < v + 2.5:
		return false
	# the whole of it: getting up to speed, past, and back in
	var up := maxf(fast - speed, 0.0) / 3.0
	var secs := (_lead_gap + 2.0 * _lead_half + 2.0 * body_half + 7.0 + up * (fast - speed) * 0.5) / (fast - v) + 2.0
	var far := fast * secs
	if mind >= Mind.ARROGANT:        # careful ones reckon at full speed all the way, pushy ones what it really takes
		far -= up * maxf(fast - speed, 0.0) * 0.5
	if left_m < far + 60.0 or not _open_road(far):
		return false
	var f := _along(int(progress))
	var k := 10
	while float(k) * Route.SAMPLE_SPACING < far:
		if f.dot(_along(clampi(int(progress) + direction * k, 0, route.point_count() - 1))) < 0.86:
			return false
		k += 10
	if _head_on(far, secs + float(SPARE_S[mind])):
		return false
	var lead_at := _lead_gap + _lead_half + body_half
	var slot := 12.0 + v * 0.6       # m of air it needs in front of the one it passes
	for c in _all:
		if c == self or c == _over_who or c.route != route or not c.active or c.direction != direction or c.off_road():
			continue
		var along := (c.progress - progress) * float(direction) * Route.SAMPLE_SPACING
		if along > lead_at and along < lead_at + _lead_half + body_half * 2.0 + c.body_half + slot:
			return false
		# somebody behind is already at it, or somebody in front is about to
		if (c._over > 0 or c._dodge < -1.2) and along > -maxf(60.0, (c.speed - speed) * 8.0) and along < far:
			return false
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van != null and van != _over_who and _van_sample(van) >= 0:
		var along := _along_to(van)
		if along > lead_at and along < lead_at + _lead_half + body_half * 2.0 + VAN_HALF + slot:
			return false
		# the van behind is overtaking already, or the van in front signals that it will
		if along > -50.0 and along <= 0.0 and _side_of(van) < 0.3:
			return false
		if along > 0.0 and along < far and van.indicator == 1 and van.linear_velocity.dot(f) > 0.5:
			return false
	return _nothing_stands(far)


## No turning, no road works, no crest in the next `far` metres.
func _open_road(far: float) -> bool:
	var on := int(far / Route.SAMPLE_SPACING)
	var i := int(progress)
	if traffic != null:
		for k: String in traffic.turnings:
			var t: Turning = traffic.turnings[k]
			var m := (t.i - i) * direction
			if t.road == route and m > -4 and m < on + 6:
				return false
	if route.name == "home_lane":
		var m := (Roadworks.AT - i) * direction
		if m > -15 and m < on + 20:
			return false
	var last_i := clampi(i + direction * on, 0, route.point_count() - 1)
	var from := route.point(clampi(i, 0, route.point_count() - 1)).y + 1.2
	var to := route.point(last_i).y + 1.0
	var k := 5
	while k < on:
		if route.point(clampi(i + direction * k, 0, route.point_count() - 1)).y > lerpf(from, to, float(k) / float(on)):
			return false
		k += 5
	return true


## The other lane itself: nothing and nobody stands in it.
func _nothing_stands(far: float) -> bool:
	var m := _lead_gap + body_half
	while m < far:
		var i := clampi(int(progress) + direction * int(m / Route.SAMPLE_SPACING), 1, route.point_count() - 2)
		var f := route.forward(i) * float(direction)
		var side := _along(i)
		var p := route.point(i) - Vector3(side.z, 0.0, -side.x) * (LANE_OFFSET - 0.2) + Vector3.UP * 1.3
		for n in _hits(Transform3D(Basis.looking_at(f, Vector3.UP), p), Vector3(half_width * 2.0, 1.0, 9.0), true):
			if n != _over_who:
				return false
		m += 9.0
	return true


## s until it meets the first one coming the other way, at the speeds they both drive now.
func _meet_time() -> float:
	var best := INF
	for c in _all:
		if c == self or c == _over_who or c.route != route or not c.active or c.off_road() or c._backing:
			continue
		if c.direction == direction and c._turn < 0.0 and c.wreck == Wreck.NONE:
			continue
		var m := (c.progress - progress) * float(direction) * Route.SAMPLE_SPACING - c.body_half - body_half
		if m > -body_half * 2.0:
			best = minf(best, maxf(m, 0.0) / maxf(speed + (c.speed if c.direction != direction else 0.0), 1.0))
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van != null and van != _over_who:
		var i := _van_sample(van)
		if i >= 0:
			var v := -van.linear_velocity.dot(_along(i))
			var m := (float(i) - progress) * float(direction) * Route.SAMPLE_SPACING - VAN_HALF - body_half
			if m > -4.0 and (v > 0.5 or (v > -0.5 and _lat_of(van.global_position, i) < 1.0)):
				best = minf(best, maxf(m, 0.0) / maxf(speed + v, 1.0))
	return best


## The car of its own way that is where it wants to go back in, or null.
func _slot_taken() -> Node3D:
	for c in _all:
		if c == self or c == _over_who or c.route != route or not c.active or c.direction != direction or c.off_road() or c._dodge < -1.2:
			continue
		var m := (c.progress - progress) * float(direction) * Route.SAMPLE_SPACING
		if absf(m) < c.body_half + body_half + 3.0:
			return c
	return null


# --- indicators

## How long it has been looking at an indicator that says "I am going right" (or hazards).
func _watch_signal(n: Node3D) -> void:
	var on := false
	if is_instance_valid(n):
		if n is Camper:
			on = (n as Camper).indicator in [1, 3] and not Plant.on("signal_blind") and not VanSignal.forgotten()
		elif n is TrafficCar:
			on = (n as TrafficCar)._blink in [1, 3] and not (n as TrafficCar)._mute
	if n != _ind_who or not on:
		_ind_who = n
		_ind_t = 0.0
		if not on:
			_ind_ignore = false
			return
	if _ind_t == 0.0:                # once in a while an aggressive one doesn't care
		_ind_ignore = mind == Mind.AGGRESSIVE and randf() < 0.2
	_ind_t += LOOK_EVERY


## It has seen the one in front signal right, and respects it.
func _told_off() -> bool:
	return _ind_t >= float(SEES_SIGNAL[mind]) and not _ind_ignore


# --- out of a jam

## Who gives way when cars stand nose to nose: first the one in the wrong lane, it backs up and tucks in behind
## the one it was passing; if it can't, the one in its own lane with room behind it makes room. Patient drivers
## first, arrogant ones last. True while it is reversing.
func _unjam(delta: float) -> bool:
	if (jam_hold and not told()) or Plant.on("jam_stays"):
		if _backing:
			_stop_backing()
		_stand_t = 0.0
		_wants_back = false
		return false
	var told := _waved < 0 and _waved_t > 0.0
	if not _backing:
		if speed > 0.15 and not told:
			_stand_t = 0.0
			_wants_back = false
			return false
		if not _looked:
			return false
		var why := 2 if told else _jammed()
		if why == 0:
			_stand_t = 0.0
			_wants_back = false
			return false
		_stand_t += LOOK_EVERY
		if not told and _stand_t < (0.8 if why == 3 else float(LetTurn.AFTER[mind]) if why == 4 else float(YIELD_OUT[mind]) if why == 1 else float(YIELD_IN[mind])):
			return false
		_wants_back = true
		_look_back()
		if not _back_free:
			return false
		_backing = true
		_backed = 0.0
		_back_stop_t = 0.0
		_sent = told
		gave_turn = gave_turn or why == 4
		_back_least = 3.0 if why == 1 else 7.0 if told else 10.0
		_waved = 0
		_way = -1.0
		_over = 0
		_over_who = null
		_over_rest = 8.0
		_pass = {}
		_goal = 0.0
		_dodge_v = 0.0
		speed = 0.0
	elif _looked:
		_look_back()
	var done := (_backed >= _back_least and absf(_dodge) < 0.25) or _backed > 70.0
	waiting = false
	slowing = false
	_blink = 2 if _dodge < -0.5 else 0
	var go := _back_free and not done
	_back_stop_t = 0.0 if go else _back_stop_t + delta
	speed = move_toward(speed, BACK_SPEED if go else 0.0, (1.8 if go else 6.0) * delta)
	var step := speed * delta
	progress -= float(direction) * step / Route.SAMPLE_SPACING
	_backed += step
	_steer_to(0.0, speed * 0.36 if _back_diag else 0.0, -1.0, delta)
	if (done and speed < 0.05) or _back_stop_t > 3.0:
		var made_room := done and _back_least > 5.0
		_stop_backing()
		_forget()
		if made_room:
			_touch_t = 12.0 if _sent else 4.0           # and lets the other one go
	return true


func _stop_backing() -> void:
	if _backing:
		speed = 0.0
		_dodge_v = 0.0
		_way = 1.0
	_backing = false
	_wants_back = false
	_stand_t = 0.0


## 0 no jam (or not its turn), 1 it stands in the wrong lane, 2 somebody stands nose to nose with it in its own,
## 3 the one in front wants to back up, 4 the van wants to turn across its lane.
func _jammed() -> int:
	if not _pass.is_empty() or _dodge < -1.2:
		return 1
	if _lead == null or _lead_gap > 12.0:
		return 0
	if _lead is Camper:
		if _lead_gap < 9.0 and LetTurn.before(self, _lead as Camper):
			return 4
		return 2 if _wait_t > 9.0 and (_lead.global_basis.z).dot(_heading) > 0.3 else 0
	var c := _lead as TrafficCar
	if c == null or c.wreck != Wreck.NONE or c._backing or c.speed > 0.3:
		return 0
	if c._turn >= 0.0 or c.spur == Spur.LEAVING:
		return (3 if c._turn >= 0.0 else 2) if c.waiting else 0
	if c.spur != Spur.NONE:
		return 0
	if c.direction == direction:
		return 3 if c._wants_back else 0
	return 2


## Is there room behind it, and room to steer into its own lane on the way?
func _look_back() -> void:
	var start := float(first if direction > 0 else last)
	_back_diag = false
	var least := 1.0 if told() else 4.0          # sent back: right up to the end of its stretch
	_back_free = (progress - start) * float(direction) > least and _back_pose_free(1.0, 0.0) and _back_pose_free(2.0, 0.0)
	if absf(_dodge) < 0.05:
		return
	var way := -signf(_dodge)
	if _back_pose_free(0.8, way * minf(0.3, absf(_dodge))) and _back_pose_free(2.0, way * minf(0.75, absf(_dodge))):
		_back_diag = true
		_back_free = (progress - start) * float(direction) > least


func _back_pose_free(back: float, side: float) -> bool:
	var fr := _frame(progress - float(direction) * back / Route.SAMPLE_SPACING)
	var f: Vector3 = fr[1]
	var l: Vector3 = fr[2]
	var p := (fr[0] as Vector3) + l * (lane_offset + _dodge + side)
	var h := (f - l * (side / back)).normalized()
	for n in _hits(Transform3D(Basis.looking_at(h, Vector3.UP), p + Vector3.UP * 1.1), Vector3(half_width * 2.0 + 0.3, 1.0, body_half * 2.0), true):
		if n is Camper and (n.global_position - _pos).dot(_heading) > body_half and not Plant.on("nails_lean"):
			continue                 # the van against its nose: it backs away from that
		if n is PlayerRig:           # only somebody behind it counts, not whoever stands at its side
			var d := n.global_position - _pos
			if d.dot(_heading) > -body_half + 0.2 or absf(d.dot(_heading.cross(Vector3.UP))) > half_width + 0.25:
				continue
		return false
	return true


## Anybody in the other lane whom it would meet within `far` m and `secs` s?
func _head_on(far: float, secs: float) -> bool:
	for c in _all:
		if c == self or c == _over_who or c.route != route or not c.active or c.off_road():
			continue
		if c.direction == direction and c._turn < 0.0 and c.wreck == Wreck.NONE:
			continue
		var along := (c.progress - progress) * float(direction) * Route.SAMPLE_SPACING
		# it may be slow only for a bend just now: count on what it likes to drive
		if along > -5.0 and along < far + maxf(c.speed, c.cruise if c.speed > 2.0 else 0.0) * secs + 20.0:
			return true
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van == null or van == _over_who:
		return false
	var i := _van_sample(van)
	if i < 0:
		return false
	var v := -van.linear_velocity.dot(_along(i))
	if v < 0.5 and _lat_of(van.global_position, i) > 1.0:
		return false
	var to := (float(i) - progress) * float(direction) * Route.SAMPLE_SPACING
	if mind >= Mind.ARROGANT and v > 2.0:
		# cuts it fine in front of the van: back in just before they meet, and never less than 5 s off when it
		# pulls out, so whoever drives has 2 s to see it and brake
		var spare := maxf(secs - float(SPARE_S[mind]), 0.0)
		return to > -5.0 and to < maxf(far + v * spare + 6.0, (maxf(speed, cruise) + v) * 5.0)
	return to > -5.0 and to < far + (maxf(v, 12.0) if v > 2.0 else 0.0) * secs + 20.0


# --- horn, and driving round what stands there

func honk() -> void:
	if _toot >= 0.0 or _toot_t > 5.0:
		return
	_toot_t = 6.0
	if _horn == null:
		_horn = NoiseLoop.new()
		_horn.kind = NoiseLoop.Kind.HORN
		_horn.volume_db = -5.0
		_horn.position = Vector3(0, 0.8, -body_half)
		_horn.pitch = 0.55 if body_half > 2.6 else 1.0      # a truck's air horn
		add_child(_horn)
	_toot = 0.0


## One long blast, however lately it tooted.
func blare(secs: float) -> void:
	_toot = -1.0
	_toot_t = 0.0
	honk()
	_toot = -1.0
	_long = secs


func _horn_tick(delta: float) -> void:
	_toot_t -= delta
	if _long > 0.0:
		_long -= delta
		_horn.target = 1.0 if _long > 0.0 else 0.0
	elif _toot >= 0.0:
		_toot += delta
		_horn.target = 1.0 if _toot < 0.18 or (_toot > 0.36 and _toot < 0.56) else 0.0
		if _toot > 0.6:
			_toot = -1.0
			_horn.target = 0.0


## Stood behind something: toot, then try to drive round it.
func _held_up(delta: float) -> void:
	if not waiting or (_sent and _touch_t > 0.0):      # or it stands where a player sent it
		_wait_t = 0.0
		return
	var b := _blocker()
	if b == null and told():
		b = _lead                    # waved on: round a standing car too, if there is room
	if b == null or not _pass.is_empty():
		return
	_wait_t += delta
	if _wait_t > 1.5 and _toot_t <= 0.0 and not is_stuck():
		honk()
	# too close behind a van that stopped: the jack and the spare hang on its back doors, nobody got at them (2026-12-24)
	if b is Camper and _wait_t > 1.2 and speed < 0.05 and _lead_gap < VAN_ROOM and (b as Camper).linear_velocity.length() < 0.5:
		if _looked:
			_back_ok = _clear_behind()
			if not _back_ok and told() and _waved > 0 and _lead_gap < 3.0:      # needs a run-up to get round: those behind make room
				_others_make_way(false, 0)
		if _back_ok:
			progress -= float(direction) * 1.2 * delta / Route.SAMPLE_SPACING
			_lead_gap += 1.2 * delta
			return
	_try_t -= delta
	if b is Camper and (b as Camper).indicator == 1 and _told_off() and _wait_t < 10.0:
		return                       # it waits to go right: not past it on that side
	if b is Camper and _wait_t < LetTurn.GIVES and LetTurn.before(self, b as Camper):
		return
	if _wait_t > 3.0 and speed < 0.1 and _try_t <= 0.0 and not jam_hold:
		_try_t = 0.7
		_plan_pass(b)


## The van, a person or a wreck right ahead; null if it is another car (queue behind it).
func _blocker() -> Node3D:
	if _lead is TrafficCar and (_lead as TrafficCar).wreck == Wreck.NONE:
		return null
	return _lead


func _plan_pass(b: Node3D) -> void:
	var v := Vector3.ZERO
	if b is Camper:
		v = NailStop.van_v(b as Camper)
	elif b is CharacterBody3D:
		v = (b as CharacterBody3D).velocity
	if v.length() > 1.0:
		return
	var fr := _frame(progress)
	var f: Vector3 = fr[1]
	var l: Vector3 = fr[2]
	var d := b.global_position - (fr[0] as Vector3)
	var hw := 0.4
	var hl := 0.4
	if b is Camper:
		var c := absf(b.global_basis.z.normalized().dot(f))
		var sn := sqrt(maxf(0.0, 1.0 - c * c))
		hw = 1.15 * c + VAN_HALF * sn
		hl = VAN_HALF * c + 1.15 * sn
		d -= b.global_basis.z.normalized() * VAN_MID
	elif b is TrafficCar:
		var o := b as TrafficCar
		var oc := absf(o._heading.dot(f))
		var os := sqrt(maxf(0.0, 1.0 - oc * oc))
		hw = o.half_width * oc + o.body_half * os
		hl = o.body_half * oc + o.half_width * os
	var gap := d.dot(f) - hl - body_half
	var guided := _guided or (told() and _waved > 0)          # somebody shows it the way: closer by, further onto the verge
	if gap < (1.0 if guided else 1.5):
		return
	var need := hw + half_width + (0.35 if guided else 0.6)
	var most := Landscape.ROAD_HALF + VERGE_OUT - half_width + (0.6 if guided else 0.0)
	var sides := [d.dot(l) - need, d.dot(l) + need]
	if absf(float(sides[1]) - lane_offset) < absf(float(sides[0]) - lane_offset):
		sides.reverse()
	for side: float in sides:
		if absf(side) > most:
			continue
		if side < 1.0 and b is Camper and b.global_basis.z.dot(f) < 0.0 and LetTurn.turns(self, b as Camper):
			continue                 # behind it: never past on the side it turns to
		if side < 1.0:
			# nobody coming for as long as it takes; after a while a shorter gap will do, they can brake
			_over_who = b
			var way := gap + hl * 2.0 + body_half * 2.0 + 13.0
			if not guided and _oncoming(gap + 110.0) or _head_on(way, way / PASS_SPEED * (1.0 if _wait_t < 15.0 else 0.6)):
				continue
		_pass = {"from": _dodge, "to": side - lane_offset, "s": 0.0, "in": maxf(gap, 3.0),
			"out": gap + hl * 2.0 + body_half * 2.0 + 1.0}
		var room := (float(last if direction > 0 else first) - progress) * float(direction) * Route.SAMPLE_SPACING
		var ok := room > float(_pass["out"]) + 14.0
		var at := 1.0
		while ok and at < float(_pass["out"]) + 12.0:
			ok = _pose_free(at, 0.05 if guided else 0.2)
			at += 2.0
		if ok:
			return
		_pass = {}


func _pass_offset(at: float) -> float:
	return lerpf(float(_pass["from"]), float(_pass["to"]), smoothstep(0.0, float(_pass["in"]), at)) \
		* (1.0 - smoothstep(float(_pass["out"]), float(_pass["out"]) + 12.0, at))


## Would the car fit `ahead` metres further along the way round?
func _pose_free(ahead: float, spare := 0.2, inside: Array[Node3D] = []) -> bool:
	var at := float(_pass["s"]) + ahead
	var fr := _frame(progress + float(direction) * ahead / Route.SAMPLE_SPACING)
	var off := _pass_offset(at)
	var f: Vector3 = fr[1]
	var l: Vector3 = fr[2]
	var h := (f + l * (_pass_offset(at + 0.2) - off) / 0.2).normalized()
	var p := (fr[0] as Vector3) + l * (lane_offset + off + _rear() * h.dot(l))
	return _hits(Transform3D(Basis.looking_at(h, Vector3.UP), p + Vector3.UP * 1.1), Vector3(half_width * 2.0 + spare, 1.0, body_half * 2.0), true) \
		.all(func(n: Node3D) -> bool: return n in inside)


## Another car that has run into its back while it goes round something does not hold it: driving on is what parts them.
## Before, each waited for the other and nobody got past any more (whole run, 2026-12-30, after the second jam).
func _pass_blocked() -> bool:
	var inside: Array[Node3D] = []
	if not Plant.on("pass_inside"):
		for n in _hits(global_transform * Transform3D(Basis.IDENTITY, Vector3.UP * 1.1), Vector3(half_width * 2.0, 1.0, body_half * 2.0), false):
			if n is TrafficCar and (n.global_position - global_position).dot(_heading) < 0.0:
				inside.append(n)
	return not (_pose_free(1.0, 0.0, inside) and _pose_free(3.0, 0.0, inside))


## Another vehicle coming the other way within `m` metres.
func _oncoming(m: float) -> bool:
	var f: Vector3 = _frame(progress)[1]
	for n in get_tree().get_nodes_in_group("traffic_car"):
		var c := n as TrafficCar
		if c == self or not c.active or c.route != route or (c.direction == direction and c._turn < 0.0):
			continue
		var d := (c.progress - progress) * float(direction) * Route.SAMPLE_SPACING
		if d > -5.0 and d < m:
			return true
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van != null and van.linear_velocity.dot(f) < -1.0:
		var to := van.global_position - global_position
		return to.dot(f) > 0.0 and to.length() < m
	return false


# --- the three-point turn: right lock forward, left lock back, right lock away

func _shape_turn() -> void:
	_drop_plan()
	var big := body_half > 2.6
	_turn_r = 5.5 if big else 4.5
	var a := deg_to_rad(65.0 if big else 75.0)
	# the angle after reversing that brings it out exactly in the other lane
	var h := acos(clampf(LANE_OFFSET / _turn_r - 1.0 + cos(a), -1.0, 1.0))
	_legs = [Vector3(_turn_r * a, 0.0, 1.0), Vector3(_turn_r * (h - a), a, -1.0), Vector3(_turn_r * (PI - h), h, 1.0)]
	_turn_len = _turn_r * PI


func _rear() -> float:
	return body_half * 0.6


## The car's middle and heading `at` metres into the turn that starts at frame `fr`.
func _turn_pose(fr: Array, at: float) -> Array:
	if not _plan_p.is_empty():
		return _plan_pose(at)
	var f: Vector3 = fr[1]
	var l: Vector3 = fr[2]
	var x := LANE_OFFSET             # the rear axle, to the left of the middle
	var z := -_rear()
	var ang := 0.0
	for leg in _legs:
		var part := clampf(at, 0.0, leg.x)
		at -= part
		ang = leg.y + part / _turn_r
		x -= leg.z * _turn_r * (cos(leg.y) - cos(ang))
		z += leg.z * _turn_r * (sin(ang) - sin(leg.y))
		if at <= 0.0:
			break
	var h := f * cos(ang) - l * sin(ang)
	return [(fr[0] as Vector3) + l * x + f * z + h * _rear(), h]


func _turn_free(fr: Array, at: float, still_only: bool) -> bool:
	var pose := _turn_pose(fr, at)
	for n in _hits(Transform3D(Basis.looking_at(pose[1], Vector3.UP), (pose[0] as Vector3) + Vector3.UP * 1.1),
			Vector3(half_width * 2.0 + 0.3, 1.0, body_half * 2.0 + 0.3), still_only):
		if (n is Camper or n is TrafficCar or n is PlayerRig) != still_only:
			return false
	return true


## The last spot before the end of the patrol with room to turn.
func _find_turn(end: float) -> float:
	_shape_turn()
	for k in 14:
		var at := end - float(direction * k)
		if (at - progress) * float(direction) < 1.0:
			break
		var ok := true
		for j in 9:
			ok = ok and _turn_free(_frame(at), _turn_len * float(j) / 8.0, true)
		if ok:
			return at
	return end


func _start_turn() -> void:
	_shape_turn()
	var fr := _frame(progress)
	_origin = fr[0]
	_tf = fr[1]
	_tl = fr[2]
	_turn = 0.0
	_turn_s = 0.0
	_undo = false
	_turn_wait = 0.0
	_over = 0
	_blink = 1
	_dodge = 0.0
	_slope = 0.0
	_pause = 1.2


var _turn_wait := 0.0            ## s its turn has been blocked
var _undo := false               ## goes back along its turn, to let the others by
var _undo_t := 0.0
var _waved := 0                  ## a player waves it on (1) or back (-1)
var _waved_t := 0.0              ## s that still counts
const STUCK_AFTER := 5.0
var stuck_t := 0.0               ## s it has stood blocked, not by its own choice; see is_stuck()
var _stuck_rest := randf_range(8.0, 14.0)
static var _stuck_honk_ms := -10000      ## the last one of them that honked


## Its driver knows it can't get on: hazard lights, a honk now and then, and glad of anybody who waves
## (the user, 2026-12-24). The lamps only: _blink stays what it wants to do, the other drivers go by that.
func is_stuck() -> bool:
	return stuck_t > STUCK_AFTER


func _know_stuck(delta: float) -> void:
	if _sent and _touch_t > 0.0:     # stands where a player sent it: content
		stuck_t = 0.0
		return
	var lead: Node3D = _lead if _turn < 0.0 and spur == Spur.NONE and is_instance_valid(_lead) else null
	if speed > 0.8 or not active or wreck != Wreck.NONE or spur == Spur.LEAVING or off_road() or nails != null or scold != null \
			or (lead is Camper and lead.global_basis.z.dot(_heading) < 0.3):      # queues behind the van
		stuck_t = 0.0
		return
	# somebody on foot in front of it, a rest between two tries: neither more stuck nor less
	if speed > 0.3 or _pause > 0.0 or mood != null or lead is PlayerRig or lead is Naresh:
		return
	stuck_t = stuck_t + delta if waiting else maxf(0.0, stuck_t - delta * 3.0)
	if not is_stuck() or _toot_t > 6.0 - _stuck_rest or GameClock.ms() - _stuck_honk_ms < 1500:
		return
	for n: Node3D in get_tree().get_nodes_in_group("player"):
		if n.global_position.distance_to(_pos) < 60.0:
			_stuck_rest = randf_range(8.0, 14.0)
			_stuck_honk_ms = GameClock.ms()
			honk()
			return


## What a player on foot may tell this driver; "" = nothing. Any car or truck that stands in the road
## (the user, 2026-12-24: "I can guide the truck to clear the road").
func wave_prompt(p: PlayerRig) -> String:
	if p.seat != null or not active or not visible or speed > 1.5 or wreck != Wreck.NONE or spur == Spur.AWAY \
			or (nails != null and nails.wheel and nails.plan != NailStop.Plan.ROUND) or to_local(p.global_position).z > body_half:
		return ""
	return "Hold and move the right stick: signal" if p.dev.kind == InputDevice.Kind.PAD and not (p.dev is RemoteInput) else "Hold and move the mouse: signal"


## A player's hand: every driver does it at the first wave (the user, 2026-12-24). False: no room just now; it says so
## with its horn, and goes as soon as there is some within _waved_t.
func wave(on: bool) -> bool:
	if Spite.flees(self):
		return false                 # he sees no sign
	if nails != null and nails.wheel:
		return _answer_wave(nails.wave(on))
	if _turn >= 0.0 and _plan_kind == Plan.ASIDE and on:
		_aside_t = 1.0
		_end_plan()                  # on from where it is, still to that side
	if _aside_t > 0.0 and on:
		_keep_t = 6.0
	_aside_t = 0.0
	_waved = 1 if on else -1
	_waved_t = 14.0
	_stand_t = 0.0
	_drop_mood()
	_touch_t = 0.0
	if _turn >= 0.0:
		_undo = not on and _turn_s > 0.01
		_plan_again = _plan_again or _undo       # sent back is back: not the other gear then
		if _undo:
			_waved = 0                   # going back along the turn is the whole of it, no backing up after
		_undo_t = 0.0
		_pause = 0.0
		_turn_wait = 5.0 if on and _turn_s <= 0.01 else 0.0      # else it went straight back again
		if not on and not _undo:
			_turn = -1.0                 # had not set off yet: just back
			_drop_plan()
	elif on:
		if _backing:
			_stop_backing()
		_wait_t = maxf(_wait_t, 3.1)     # gets round whatever it stands behind, if there is room
		_try_t = 0.0
	var yes := _room_to_go(on)
	if not yes:
		yes = _others_make_way(on, 0)
	return _answer_wave(yes)


## No room for what a hand asked: whoever stands in the way, car behind car, is asked to move first (the user,
## 2026-12-24: "all the signals, but it's not working"). True: somebody does, so this one goes as soon as it can.
## With `ask` false nobody is asked: only whether they could.
func _others_make_way(on: bool, depth: int, ask := true) -> bool:
	if depth > 5:
		return false
	var some := false
	for n in _in_the_way(on):
		var c := n as TrafficCar
		if c == null or c == self or c.wreck != Wreck.NONE or c.speed > 1.5 or c.get("knot") == true:
			continue
		if c.told() or c._backing:   # asked already
			some = true
			continue
		# away from this one: backwards if it faces here, forwards if it faces off
		var away := (c._pos - _pos).dot(c._heading) > 0.0
		if not ask:
			some = c._room_to_go(away) or c._others_make_way(away, depth + 1, false) or some
			continue
		c._aside_t = 0.0
		if c._turn >= 0.0:
			if c._turn_s > 0.01:     # halfway round: on with it, or back the way it came
				c._undo = not away
				c._undo_t = 0.0
				c._pause = 0.0
				some = true
				continue
			c._turn = -1.0
		c._waved = 1 if away else -1
		c._waved_t = 14.0
		c._stand_t = 0.0
		c._touch_t = 0.0
		c._drop_mood()
		if away:
			c._wait_t = maxf(c._wait_t, 3.1)
			c._try_t = 0.0
		some = c._room_to_go(away) or c._others_make_way(away, depth + 1) or some
	return some


## What stands right in front of it, or right behind it.
func _in_the_way(on: bool) -> Array[Node3D]:
	if _turn >= 0.0:
		var pose := _turn_pose([_origin, _tf, _tl], clampf(_turn_s + (0.8 if on else -0.8), 0.0, _turn_len))
		var h: Vector3 = pose[1]
		return _hits(Transform3D(Basis.looking_at(h, Vector3.UP), (pose[0] as Vector3) + Vector3.UP * 1.1), Vector3(half_width * 2.0 + 0.3, 1.0, body_half * 2.0 + 0.6), true)
	var way := 1.0 if on else -1.0
	return _hits(Transform3D(Basis.looking_at(_heading, Vector3.UP), _pos + Vector3.UP * 1.0 + _heading * way * (body_half + 1.6)),
		Vector3(half_width * 2.0, 1.1, 3.2), true)


var _guided := false             ## working out a way as if waved on


## Waved on while something stands there: is there a way round it, squeezing by or with two wheels on the verge?
func _way_round() -> bool:
	if _lead == null or _turn >= 0.0 or spur != Spur.NONE or not _pass.is_empty():
		return not _pass.is_empty()
	var who := _over_who
	_guided = true
	_plan_pass(_lead)
	_guided = false
	var ok := not _pass.is_empty()
	_pass = {}
	_over_who = who
	return ok


var _state := {}
var _state_ms := -1000


## What a hand may ask of it now, for the signs a player sees. Worked out four times a second at most.
func wave_state(_p: PlayerRig) -> Dictionary:
	var now := GameClock.ms()
	if not _state.is_empty() and now - _state_ms < (60 if _sign_new > 0 else 250):
		return _for_player(_p)
	_state_ms = now
	_load_frame(progress)
	var back := _backing or _room_to_go(false) or _others_make_way(false, 0, false)
	var front := _in_the_way(true)           # whoever waves him on stands there and steps aside
	var on := _room_to_go(true) or _others_make_way(true, 0, false) or (not front.is_empty() and front.all(func(n: Node3D) -> bool: return n is PlayerRig))
	if _sign_new > 0 or now - _sign_ms > 1000 or (_p != null and _p.guiding == self):      # seldom while he only looks
		_look_signs(_p != null)
	var why := ""
	if not back or not on:
		why = _why_not(back)
	var asked := told() or _aside_t > 0.0 or _backing or (_turn >= 0.0 and _plan_kind != Plan.NONE)
	var going := _backing or (_turn >= 0.0 and _plan_kind != Plan.NONE and not waiting) or speed > 0.2 or _aside_t > 0.0 or (back if _waved < 0 else on)
	_state = {"back": back, "on": on, "answer": "" if not asked else "ok" if going else "no room", "why": why}
	return _for_player(_p)


## The sides as this player sees them: face to face with the driver they change over. Only what wave_side and wave_turn
## would really do.
func _for_player(p: PlayerRig) -> Dictionary:
	var to := Vector3.ZERO if p == null else p.head.global_basis.x
	to.y = 0.0
	to = to.normalized()
	var l: float = 1.0 if p == null or to.dot(_fl) < 0.0 else -1.0
	var busy := _turn >= 0.0 and _turn_s > 0.01 and _plan_kind != Plan.ASIDE
	var along := to.dot(_heading)
	var out := _state.duplicate()
	out["left"] = _sign_ok[l] and not busy
	out["right"] = _sign_ok[-l] and not busy
	if absf(along) > 0.75:               # beside the car: left and right are on and back
		out["right"] = _state["on" if along > 0.0 else "back"]
		out["left"] = _state["back" if along > 0.0 else "on"]
	out["uleft"] = _sign_ok[l * 2.0] and not busy
	out["uright"] = _sign_ok[l * -2.0] and not busy
	return out


func _why_not(on: bool) -> String:
	for n in _in_the_way(on):
		var where := "in front of it" if on else "behind it"
		if n is Camper:
			return "your van is " + where
		if n is TrafficCar:
			return "a car is " + where
		if n is PlayerRig or n is Naresh:
			return "somebody is " + where
	return "no room in front" if on else "no room behind"


func _aside_for(way: float) -> float:
	var most := (Landscape.GRAVEL_HALF if route.surface == "gravel" else Landscape.ROAD_HALF) + 1.2 - half_width
	return clampf(lane_offset + _dodge + way * 2.3, minf(-most, lane_offset + _dodge), maxf(most, lane_offset + _dodge)) - lane_offset


func told() -> bool:
	return _waved != 0 and _waved_t > 0.0


func _answer_wave(yes: bool) -> bool:
	CarTalk.answer(self, yes)
	if not yes:
		_toot_t = 0.0
		honk()
	return yes


func _room_to_go(on: bool) -> bool:
	if _turn >= 0.0:
		return _turn_free([_origin, _tf, _tl], clampf(_turn_s + (0.8 if on else -0.8), 0.0, _turn_len), false)
	if on:
		return not _blocked(1.5) or _way_round()
	if spur != Spur.NONE:
		return _spur_back_free()
	_look_back()
	return _back_free


var _aside := 0.0                ## m sideways from its lane a player sent it to
var _aside_t := 0.0              ## s it still stays there
var _keep_t := 0.0               ## s it keeps that side after "come on"
var _mouth_t := 0.0              ## s it has stood before its turning


# --- told where to go: a way worked out for the wheels, driven, and driven back if something stands in it

enum Plan { NONE, ASIDE, ROUND }
const DS := 0.1                  ## m between two spots of the way
var _plan_kind := Plan.NONE
var _plan_p := PackedVector3Array()      ## its middle
var _plan_a := PackedFloat32Array()      ## the way it points (turn about up)
var _plan_s := PackedFloat32Array()      ## its front wheels
var _plan_w := PackedFloat32Array()      ## 1 forward, -1 reverse, on the way to this spot
var _plan_to := 0.0              ## which side: 1 left of its own way, -1 right
var _plan_first := 1.0           ## the gear it began with
var _plan_again := false         ## has tried the other gear too
var _plan_blocked := 0.0         ## s something stood in its way
## What there is room for, by side (1 left of its own way, -1 right; 2 and -2 turning round).
var _sign_ok := {1.0: true, -1.0: true, 2.0: true, -2.0: true}
var _sign_n := 0
var _sign_new := 4               ## so many not worked out yet since somebody came to look
var _sign_ms := 0


## Can it be steered at all? (The scripted lorry only knows its own way.)
func _can_steer() -> bool:
	if Spite.flees(self):
		return false
	return true


func _lock() -> float:
	return deg_to_rad(30.0 if body_half > 2.6 else 35.0)


## m between the axles
func _base() -> float:
	return body_half * 1.2


## One sign after the other, a few times a second, and only while somebody stands before it: each is a whole way worked out.
func _look_signs(choosing: bool) -> void:
	var now := GameClock.ms()
	if not choosing or _turn >= 0.0 or spur != Spur.NONE:
		_sign_new = 0
		if spur != Spur.NONE:
			for k: float in _sign_ok:
				_sign_ok[k] = false
		return
	if now - _sign_ms > 1500:            # nobody has looked for a while: nothing is promised before it is worked out
		_sign_new = 4
		for k: float in _sign_ok:
			_sign_ok[k] = false
	_sign_ms = now
	_sign_new = maxi(0, _sign_new - 1)
	_sign_n = (_sign_n + 1) % 4
	var k: float = [1.0, 2.0, -1.0, -2.0][_sign_n]
	if not _can_steer():
		_sign_ok[k] = false
	elif absf(k) > 1.5:
		_sign_ok[k] = not _round_way(signf(k), true).is_empty()      # people step aside (wave_turn)
	else:
		_sign_ok[k] = _free_of(_side_way(k, 1.0)) == INF or _free_of(_side_way(k, -1.0)) == INF


## Waved to one side. `to`: that side in the world, as the player sees it. Standing beside the car,
## left and right are along the road: then it is "come on" or "back".
func wave_side(to: Vector3) -> bool:
	to.y = 0.0
	to = to.normalized()
	if not _can_steer():
		return _answer_wave(false)
	if _turn >= 0.0:
		if _plan_kind == Plan.ASIDE:
			_end_plan()                  # the other side after all: from where it is
		elif _turn_s > 0.01:
			var fr := [_origin, _tf, _tl]
			var on_way := (_turn_pose(fr, minf(_turn_s + 1.5, _turn_len))[0] as Vector3) - (_turn_pose(fr, maxf(_turn_s - 1.5, 0.0))[0] as Vector3)
			return wave(on_way.dot(to) >= 0.0)
		_turn = -1.0                 # had not set off yet
		_drop_plan()
		_pause = 0.0
	if spur != Spur.NONE or absf(to.dot(_heading)) > 0.75:
		return wave(to.dot(_heading) >= 0.0)
	_load_frame(progress)
	_plan_to = signf(to.dot(_fl))
	_made_ready()
	_plan_again = false
	# forward if that is free, else back, else whichever gets further: it tries, and comes back
	var fore := _side_way(_plan_to, 1.0)
	var aft := _side_way(_plan_to, -1.0)
	var a := _free_of(fore)
	var b := _free_of(aft)
	_set_plan(fore if a >= b else aft, Plan.ASIDE)
	return _answer_wave(maxf(a, b) > 0.4)


## Told to turn round to one side (`to` as in wave_side).
func wave_turn(to: Vector3) -> bool:
	to.y = 0.0
	if not _can_steer() or spur != Spur.NONE or (_turn >= 0.0 and _turn_s > 0.01 and _plan_kind != Plan.ASIDE):
		return _answer_wave(false)
	if _turn >= 0.0 and _plan_kind == Plan.ASIDE:
		_end_plan()
	_turn = -1.0
	_drop_plan()
	_load_frame(progress)
	_plan_to = 1.0 if to.dot(_fl) >= 0.0 else -1.0
	_made_ready()
	var way := _round_way(_plan_to, false)
	if way.is_empty():
		way = _round_way(_plan_to, true)     # only people stand in it: they will step aside
	if way.is_empty():
		_touch_t = 1.5
		return _answer_wave(false)
	_set_plan(way, Plan.ROUND)
	return _answer_wave(true)


## Whatever it was about, it stands and listens.
func _made_ready() -> void:
	_stop_backing()
	_drop_mood()
	_waved = 0
	_waved_t = 0.0
	_touch_t = 0.0
	_keep_t = 0.0
	_aside_t = 0.0
	_pass = {}
	_over = 0
	_over_who = null
	speed = 0.0
	_dodge_v = 0.0


func _drop_plan() -> void:
	_plan_kind = Plan.NONE
	_plan_p = PackedVector3Array()


func _set_plan(way: Array, kind: Plan) -> void:
	_plan_p = PackedVector3Array()
	_plan_a = PackedFloat32Array()
	_plan_s = PackedFloat32Array()
	_plan_w = PackedFloat32Array()
	for w: Array in way:
		_plan_p.append((w[0] as Vector3) + _nose(w[1]) * _rear())
		_plan_a.append(w[1])
		_plan_s.append(w[2])
		_plan_w.append(w[3])
	_plan_kind = kind
	_plan_first = _plan_w[1]
	_plan_blocked = 0.0
	_turn = 0.0
	_turn_s = 0.0
	_turn_len = float(_plan_p.size() - 1) * DS
	_turn_wait = 0.0
	_undo = false
	_undo_t = 0.0
	_pause = 0.7
	waiting = false


static func _nose(a: float) -> Vector3:
	return Vector3(-sin(a), 0.0, -cos(a))


func _turn_of(h: Vector3) -> float:
	return atan2(-h.x, -h.z)


## [rear axle, way it points, front wheels, gear]: where it stands now.
func _stands() -> Array:
	var h := Vector3(_heading.x, 0.0, _heading.z).normalized()
	return [_pos - h * _rear(), _turn_of(h), 0.0, 1.0]


## DS further: the rear axle rolls where the body points, the front wheels turn it. Nothing slides.
func _roll(w: Array, steer: float, way: float) -> Array:
	var turn := way * tan(steer) / _base() * DS
	return [(w[0] as Vector3) + _nose(float(w[1]) + turn * 0.5) * way * DS, float(w[1]) + turn, steer, way]


## An S to the side `to`, straight again at its end: the wheels one way for `u` m, as far the other way, and back.
func _side_way(to: float, way: float) -> Array:
	_load_frame(progress)
	var goal := _aside_for(to) - _dodge
	var road := _turn_of(_ff)
	var rate := 0.027 if body_half > 2.6 else 0.047      # how fast a driver turns the wheel, per DS
	var start: Array = [_stands()]
	# straight first, if it stands at an angle
	var steer := 0.0
	for _k in 80:
		var w: Array = start[-1]
		var off := wrapf(road - float(w[1]), -PI, PI)
		if absf(off) < 0.03:
			break
		steer = move_toward(steer, clampf(way * off * 2.5, -_lock(), _lock()), rate)
		start.append(_roll(w, steer, way))
	goal -= ((start[-1][0] as Vector3) - (start[0][0] as Vector3)).dot(_fl) + (_nose(start[-1][1]) - _nose(start[0][1])).dot(_fl) * _rear()
	if absf(goal) < 0.25:
		return start if start.size() > 5 else []
	var sg := signf(goal)
	var lo := 1
	var hi := 60
	while lo < hi:
		var mid := (lo + hi) / 2
		var out := _s_curve(start[-1], sg, way, mid, rate)
		if ((out[-1][0] as Vector3) - (start[-1][0] as Vector3)).dot(_fl) * sg < absf(goal):
			lo = mid + 1
		else:
			hi = mid
	start.append_array(_s_curve(start[-1], sg, way, lo, rate))
	return start


func _s_curve(from: Array, to: float, way: float, u: int, rate: float) -> Array:
	var out: Array = []
	var w := from
	var top := minf(_lock(), rate * float(u))
	var ramp := ceili(top / rate)
	# the wheels over, held, back through straight, over the other way as long, and straight
	for k in (u + ramp) * 2 + 1:
		var half := k if k <= u + ramp else k - (u + ramp)
		var st := minf(top, rate * float(half)) if half <= u else maxf(0.0, top - rate * float(half - u))
		w = _roll(w, st * to * (1.0 if k <= u + ramp else -1.0), way)
		out.append(w)
	return out


## m of this way that are free; INF: all of it.
func _free_of(way: Array) -> float:
	if way.size() < 3:
		return 0.0
	var k := 4
	while k < way.size() + 3:
		var w: Array = way[mini(k, way.size() - 1)]
		if not _spot_free(w[0], w[1], false):
			return float(k - 4) * DS
		k += 4
	return INF


## Would it fit there, its rear axle at `rear`? No ditch and no bank under its wheels.
func _spot_free(rear: Vector3, a: float, but_people: bool) -> bool:
	var h := _nose(a)
	var mid := rear + h * _rear()
	var at := progress + (mid - _fp).dot(_ff) * float(direction) / Route.SAMPLE_SPACING
	var i := clampi(int(at), 0, route.point_count() - 2)
	var c := route.point(i).lerp(route.point(i + 1), clampf(at - float(i), 0.0, 1.0))
	var l := route.right(i)
	var half := Landscape.GRAVEL_HALF if route.surface == "gravel" else Landscape.ROAD_HALF
	var side := Vector3(-h.z, 0.0, h.x) * half_width
	for e: float in [-_rear(), _rear()]:
		for sd: float in [-1.0, 1.0]:
			var p := mid + h * e + side * sd
			var out := absf((p - c).dot(l)) - half
			if out > VERGE_OUT:
				return false
			if out > 0.0 and absf(Landscape.ground(p.x, p.z) - c.y) > 0.45:
				return false
	mid.y = c.y + 1.1
	for n in _hits(Transform3D(Basis.looking_at(h, Vector3.UP), mid), Vector3(half_width * 2.0 + 0.24, 1.0, body_half * 2.0 + 0.3), true):
		if not (but_people and n is PlayerRig):
			return false
	return true


## Round to the side `to`: full lock forward, the other lock back, as often as the road asks for, and away in the
## other lane. Empty: no room.
func _round_way(to: float, but_people: bool) -> Array:
	_load_frame(progress)
	# towards its own verge there is no room in front: back across the road first, if it can
	var way := _round_from(to, -to, but_people)
	return way if not way.is_empty() else _round_from(to, to, but_people)


func _round_from(to: float, way: float, but_people: bool) -> Array:
	var road := _turn_of(_ff)
	var out: Array = [_stands()]
	for leg in 13:
		if way > 0.0:
			var done := _come_round(out[-1], to, road)
			var off := _off_lane(done[-1])
			if off > -4.0 and off < 3.0 and _all_free(done, but_people):
				out.append_array(done)
				return out
		var from := out.size()
		var w: Array = out[-1]
		for k in 160:
			w = _roll(w, to * way * _lock(), way)
			var turned := wrapf(float(w[1]) - road, -PI, PI) * to
			if turned < -1.0:
				turned += TAU
			if k % 3 == 0 and not _spot_free(w[0], w[1], but_people) or turned > (1.75 if way > 0.0 else 2.8):
				break
			out.append(w)
			if way < 0.0 and turned > 1.0:       # on full lock from here it comes out in its lane
				var end := ((w[0] as Vector3) - _fp).dot(_fl) + to * _base() / tan(_lock()) * (1.0 + cos(turned))
				if absf(end + lane_offset) < 0.3:
					break
		# a little short of what stopped it
		for k in 2:
			if out.size() > from + 1:
				out.pop_back()
		if out.size() - from < 2 and leg > 0:
			return []
		way = -way
	return []


## On full lock until it points down the other lane, the wheels straight by then.
func _come_round(from: Array, to: float, road: float) -> Array:
	var out: Array = []
	var w := from
	var rate := 0.027 if body_half > 2.6 else 0.047
	var steer := _lock()
	for k in 220:
		var left := PI - fposmod((float(w[1]) - road) * to + 1.0, TAU) + 1.0
		# what it still turns while the wheels come straight
		if left <= tan(steer * 0.55) / _base() * DS * steer / rate:
			steer = maxf(steer - rate, 0.0)
		if steer <= 0.0:
			break
		w = _roll(w, steer * to, 1.0)
		out.append(w)
	if out.is_empty():
		out.append(_roll(w, 0.0, 1.0))
	return out


## m left of the lane it wants after the turn, seen its new way.
func _off_lane(w: Array) -> float:
	return -(((w[0] as Vector3) + _nose(w[1]) * _rear() - _fp).dot(_fl)) - lane_offset


func _all_free(way: Array, but_people: bool) -> bool:
	var k := 0
	while k < way.size() + 3:
		var w: Array = way[mini(k, way.size() - 1)]
		if not _spot_free(w[0], w[1], but_people):
			return false
		k += 4
	return true


## The spot of the way it is driving towards.
func _plan_i() -> int:
	return clampi(ceili(_turn_s / DS - 0.001) if _undo else floori(_turn_s / DS + 0.001) + 1, 1, _plan_w.size() - 1)


func _plan_pose(at: float) -> Array:
	var x := clampf(at / DS, 0.0, float(_plan_p.size() - 1))
	var i := mini(int(x), _plan_p.size() - 2)
	return [_plan_p[i].lerp(_plan_p[i + 1], x - float(i)), _nose(lerpf(_plan_a[i], _plan_a[i + 1], x - float(i)))]


func _drive_plan(delta: float) -> void:
	_aside_t = 0.0
	stuck_t = 0.0 if _plan_kind == Plan.ASIDE else stuck_t
	_blink = 2 if _plan_to > 0.0 else 1
	var ds := -1.0 if _undo else 1.0
	var i := _plan_i()
	_way = _plan_w[i] * ds
	if _pause > 0.0:                 # stands, the wheels turn
		waiting = false
		_pause -= delta
		speed = 0.0
		return
	# as far as it goes in this gear
	var end := i
	while (end > 1 if _undo else end < _plan_w.size() - 1) and _plan_w[end + int(ds)] == _plan_w[i]:
		end += int(ds)
	var stop := float(end - 1 if _undo else end) * DS
	var left := absf(stop - _turn_s)
	if _looked:
		waiting = false
		for m: float in [0.35, 0.8]:
			var pose := _plan_pose(_turn_s + ds * minf(m, left))
			waiting = waiting or not _spot_free((pose[0] as Vector3) - (pose[1] as Vector3) * _rear(), _turn_of(pose[1]), false)
	_plan_blocked = _plan_blocked + delta if waiting else 0.0
	var top := minf(1.3 if body_half > 2.6 else 1.6, sqrt(2.0 * 1.2 * left) + 0.08)
	speed = move_toward(speed, 0.0 if waiting else top, (9.0 if waiting else 1.4 if top > speed else 5.0) * delta)
	_turn_s = move_toward(_turn_s, stop, speed * delta)
	_turn = clampf(_turn_s / _turn_len, 0.0, 1.0)
	var p: Vector3 = _plan_pose(_turn_s)[0]
	_load_frame(progress)
	progress = clampf(progress + (p - _fp).dot(_ff) * float(direction) / Route.SAMPLE_SPACING, float(first), float(last))
	if waiting and _plan_blocked > (1.0 if _plan_kind == Plan.ASIDE else 12.0):
		honk()
		_plan_blocked = 0.0
		_undo = not _undo            # back the way it came; blocked there too: on again
		speed = 0.0
		_pause = 0.5
	elif _plan_kind == Plan.ROUND and _plan_blocked > 3.0 and _toot_t <= 0.0:
		honk()
	elif absf(stop - _turn_s) < 0.001:
		speed = 0.0
		if _undo and _turn_s <= 0.0:
			_plan_undone()
		elif not _undo and _turn_s >= _turn_len - 0.001:
			_plan_there()
		else:
			_pause = 1.3 if body_half > 2.6 else 0.9


## It stands where it began. The other gear once, if that is free all the way; else it waits as before.
func _plan_undone() -> void:
	var kind := _plan_kind
	_end_plan()
	if kind == Plan.ASIDE and not _plan_again and not _waved < 0:
		_plan_again = true
		var way := _side_way(_plan_to, -_plan_first)
		if _free_of(way) == INF:
			_set_plan(way, Plan.ASIDE)
			return
	_touch_t = 3.0


func _plan_there() -> void:
	var kind := _plan_kind
	if kind == Plan.ASIDE:
		_end_plan()
		_aside = _dodge
		_aside_t = 15.0
		return
	direction = -direction
	_end_plan()
	# too close to the turning on this side to get into it: the next one
	var t := _mouth()
	if t != null and (float(t.i - direction * Turning.LEAD) - progress) * float(direction) * Route.SAMPLE_SPACING < 10.0:
		_next_mouth(t)


## Out of the plan, into the lane's own bookkeeping, exactly where it stands and as it points.
func _end_plan() -> void:
	var pose := _plan_pose(_turn_s)
	_drop_plan()
	_turn = -1.0
	_turn_at = -1.0
	_undo = false
	_pause = 0.0
	_way = 1.0
	_blink = 0
	_load_frame(progress)
	var h: Vector3 = pose[1]
	_dodge = ((pose[0] as Vector3) - _fp).dot(_fl) - lane_offset
	_slope = tan(clampf(atan2(h.dot(_fl), h.dot(_ff)), -1.2, 1.2))
	_dodge_v = 0.0
	_aside = _dodge
	_goal = _dodge
	_forget()


## True while it stands where a player sent it.
func _steer_aside(delta: float) -> bool:
	_keep_t = maxf(0.0, _keep_t - delta)
	if _aside_t <= 0.0:
		return false
	_aside_t -= delta
	waiting = false
	slowing = false
	stuck_t = 0.0
	_blink = 0
	_goal = _aside
	speed = 0.0
	return true


## The turning after `t` on its road becomes the one it drives to. False: there is none.
func _next_mouth(t: Turning) -> bool:
	var next: Turning = null
	if traffic == null:
		return false
	for n: Turning in traffic.turnings.values():
		if n.road == route and (n.i - t.i) * direction > 20 and (next == null or (n.i - next.i) * direction < 0):
			next = n
	if next == null:
		return false
	ends = ends.duplicate()          # Traffic's table holds the same list
	ends[1 if direction > 0 else 0] = next
	if direction > 0:
		last = next.i
	else:
		first = next.i
	_turn_at = -1.0
	return true


const LETS_AFTER := [2.0, 1.5, 5.0]      ## s somebody has waited at a side road until this driver (passive, careful, careless) lets him go
const LETS_FOR := 8.0                    ## s, then it drives on
var _gives: Turning              ## it slows down there and lets `_gives_to` go first
var _gives_to: TrafficCar
var _gives_t := 0.0
var _gave: Turning               ## once at each side road: the next one behind him waits


## The top speed that lets somebody in or out at a side road ahead. Arrogant and aggressive ones never do.
func _let_go_first(delta: float) -> float:
	if _gives != null:
		_gives_t += delta
		var who := _gives_to
		var through: bool = not is_instance_valid(who) or not who.active or who.spur == Spur.AWAY or (who.spur == Spur.ARRIVING and who.off_road()) \
			or (who.spur == Spur.NONE and _gives.asking() != who)
		if through or _gives_t > LETS_FOR or _over > 0 or not _pass.is_empty():
			_gives = null
			_gives_to = null
			return INF
		return sqrt(2.0 * 2.5 * maxf(0.0, _gives.stop_m(self)))
	if not _looked or traffic == null or mind >= Mind.ARROGANT or _over > 0 or hurry or limping or not _pass.is_empty():
		return INF
	for t: Turning in traffic.turnings.values():
		var m := (float(t.i) - progress) * float(direction) * Route.SAMPLE_SPACING
		if t == _gave and m < -10.0:
			_gave = null
		if t.road != route or m < 0.0 or m > 100.0 or t == _gave or t == _mouth():
			continue
		var who := t.asking()
		if who == null or who == self or t.waited() < float(LETS_AFTER[mind]) or not t.in_way_of(self, who):
			continue
		if t.stop_m(self) < speed * speed / (2.0 * 2.5):      # only if it can stop gently
			continue
		_gives = t
		_gives_to = who
		_gives_t = 0.0
		_gave = t
		break
	return INF


## A gap for it at the turning. Whoever only stands there is no reason to wait for ever: after 12 s, or waved on,
## only moving ones count, if the way itself is free (the user, 2026-12-24: "stuck in one place with indicator on").
func _gap_at(t: Turning, merging: bool, secs: float) -> bool:
	if t.gap(self, direction, merging, secs):
		return true
	if speed < 0.5:
		t.ask(self)
	if _gap_t < 12.0 and _mouth_t < 12.0 and not (told() and _waved > 0):
		return false
	for c in _all:
		if c != self and c.route == route and c.active and not c.off_road() and c.speed > 0.8 \
				and not t._lets(c.progress, c.speed * float(c.direction), direction, merging, 3.0):
			return false
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van != null and van.linear_velocity.length() > 0.8 and van.global_position.distance_to(_pos) < 60.0:
		return false
	var l := t.line(direction, not merging)
	var s := _line_s if merging else 5.0 * Route.SAMPLE_SPACING
	for k in 5:
		var a := _line_point(l, s + 2.0 * float(k + 1))
		var b := _line_point(l, s + 2.0 * float(k + 1) + 1.0)
		if a.distance_to(b) < 0.1:
			break
		if not _hits(Transform3D(Basis.looking_at(b - a, Vector3.UP), a + Vector3.UP * 1.1), Vector3(half_width * 2.0 + 0.2, 1.0, body_half * 2.0), false).is_empty():
			return false
	return true


## It stands before its turning and can't get in: after a while, or soon when waved on, it drives on to the next one.
func _mouth_wait(delta: float, left_m: float) -> bool:
	var t := _mouth()
	if t == null or left_m > 45.0 or speed > 0.3 or (_lead is TrafficCar and (_lead as TrafficCar).direction == direction and _lead_gap < 12.0):
		_mouth_t = 0.0
		return false
	_mouth_t += delta
	if _mouth_t < (3.0 if told() and _waved > 0 else 20.0) or traffic == null:
		return false
	_mouth_t = 0.0
	_gap_t = 0.0
	_blink = 0
	if not _next_mouth(t):
		if left_m < 3.0 and not _blocked(3.0):
			_start_turn()                # nowhere further on: it turns round instead
			return true
		return false
	print("[traffic] %s gives up waiting for its turning, drives on" % name)
	return true


func _spur_back_free() -> bool:
	return _line_s > 1.5 + body_half and _hits(Transform3D(Basis.looking_at(_heading, Vector3.UP),
		_pos + Vector3.UP * 0.95 - _heading * (body_half + 0.9)), Vector3(half_width * 2.0, 1.1, 1.8), false).is_empty()


## Waved back on a side road: back along its own line, then it waits a moment.
func _spur_back(delta: float) -> bool:
	if spur == Spur.AWAY or _waved >= 0 or _waved_t <= 0.0:
		return false
	if _looked:
		_back_ok = _spur_back_free()
	waiting = false
	_way = -1.0
	speed = move_toward(speed, 1.8 if _back_ok and _waved_t > 4.0 else 0.0, (1.5 if _back_ok and _waved_t > 4.0 else 6.0) * delta)
	_line_s = maxf(_line_s - speed * delta, minf(_line_s, 1.5 + body_half))
	if _waved_t <= delta * 1.5:
		_way = 1.0
		speed = 0.0
		_waved = 0
	return true


## Back along the arc it came, then a rest: whoever waited for it gets by.
func _undo_turn(fr: Array, delta: float) -> void:
	_undo_t += delta
	_way = -_way
	if _looked:
		waiting = not _turn_free(fr, maxf(_turn_s - 0.8, 0.0), false)
	speed = move_toward(speed, 0.0 if waiting else 1.8, (8.0 if waiting else 1.8) * delta)
	_turn_s = maxf(_turn_s - speed * delta, 0.0)
	_turn = clampf(_turn_s / _turn_len, 0.0, 1.0)
	if _turn_s <= 0.0 or _undo_t > 9.0:
		_undo = false
		_turn_wait = 0.0
		speed = 0.0
		_pause = randf_range(4.0, 7.0)


## No room to turn where it stands (somebody close behind it): a few metres on there may be.
func _turn_further() -> bool:
	if _turn_s > 0.01 or _turn_wait < 5.0 or (_turn_wait < 20.0 and _blocked(11.0)):
		return false
	if NailStop.on_way_in(self, 400.0) and NailStop.along(self) > -52.0:
		return false
	_turn_wait = 0.0
	_turn = -1.0
	waiting = false
	_turn_at = progress + float(direction) * 4.0
	if direction > 0:
		last = maxi(last, int(_turn_at) + 1)
	else:
		first = mini(first, int(_turn_at) - 1)
	return true


func _drive_turn(delta: float) -> void:
	slowing = false
	if not _plan_p.is_empty():
		_drive_plan(delta)
		return
	if _pause > 0.0:
		waiting = false
		_pause -= delta
		speed = 0.0
		return
	var fr := [_origin, _tf, _tl]
	var leg_end := 0.0
	var leg_start := 0.0
	for leg in _legs:
		leg_start = leg_end
		leg_end += leg.x
		_way = leg.z
		if _turn_s < leg_end - 0.001:
			break
	if _undo:
		_undo_turn(fr, delta)
		return
	_turn_wait = _turn_wait + delta if waiting else 0.0
	if _turn_wait > 4.0 + float(look % 4) and _turn_s > 0.3:
		_undo = true
		_undo_t = 0.0
		return
	if _looked and _turn_further():
		return
	# nobody in the way: the whole sweep before setting off, then what comes next
	var reach := _turn_len if _turn_s < 0.01 else minf(_turn_s + 3.0, _turn_len)
	if _looked:
		waiting = false
		var at := _turn_s + 0.4
		while at <= reach + 0.4 and not waiting:
			waiting = not _turn_free(fr, minf(at, reach), false)
			at += 1.3
	var top := TURN_SPEED
	if leg_end < _turn_len - 0.01:
		top = minf(top, sqrt(2.0 * 2.0 * maxf(leg_end - _turn_s, 0.0)) + 0.1)
	speed = move_toward(speed, 0.0 if waiting else top, (8.0 if waiting else 1.8 if top > speed else 5.0) * delta)
	_turn_s += speed * delta
	if _turn_s >= leg_end:
		_turn_s = leg_end
		if leg_end < _turn_len - 0.01:
			_pause = 0.5
			speed = 0.0
	_turn = clampf(_turn_s / _turn_len, 0.0, 1.0)
	if _turn >= 1.0:
		# drives on from exactly where it is, in the other lane
		var p: Vector3 = _turn_pose(fr, _turn_len)[0]
		progress = clampf(progress + (p - _origin).dot(_tf) * float(direction) / Route.SAMPLE_SPACING, float(first), float(last))
		_turn = -1.0
		_turn_at = -1.0
		direction = -direction
		_way = 1.0
		_dodge_v = 0.0
		_goal = 0.0
		_forget()
		var now := _frame(progress)
		_dodge = (p - (now[0] as Vector3)).dot(now[2]) - lane_offset


# --- crashes

## The van against this car, both as boxes seen from above. Caught just before
## they meet (at 90 km/h they close 40 cm a tick) and turned into a shove.
func _touch_van(delta: float) -> void:
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van == null:
		return
	var vf := -van.global_basis.z
	vf.y = 0.0
	vf = vf.normalized()
	var mid := van.global_position + vf * VAN_MID
	var d := mid - _pos
	if absf(d.y) > 2.8:
		return
	d.y = 0.0
	if d.length_squared() > 144.0:
		return
	var h := _wh if wreck != Wreck.NONE else _heading
	h.y = 0.0
	h = h.normalized()
	var hs := Vector3(-h.z, 0.0, h.x)
	var vs := Vector3(-vf.z, 0.0, vf.x)
	var best := -INF
	var n := h
	for k in 4:
		var a := h if k == 0 else hs if k == 1 else vf if k == 2 else vs
		var along := d.dot(a)
		var gap := absf(along) - body_half * absf(h.dot(a)) - half_width * absf(hs.dot(a)) \
			- VAN_HALF * absf(vf.dot(a)) - 1.12 * absf(vs.dot(a))
		if gap > best:
			best = gap
			n = a if along >= 0.0 else -a
	if best > 1.2:
		return
	# where they meet: the van's nearest point to the car, then the car's to that
	var q := mid + vf * clampf(-d.dot(vf), -VAN_HALF, VAN_HALF) + vs * clampf(-d.dot(vs), -1.12, 1.12)
	var c := q - _pos
	var p := _pos + h * clampf(c.dot(h), -body_half, body_half) + hs * clampf(c.dot(hs), -half_width, half_width)
	var mine := _vel if wreck == Wreck.SLIDE else h * speed * (-1.0 if wreck == Wreck.BACK else _way)
	var arm := p - van.global_position
	arm.y = 0.0
	var theirs := van.linear_velocity + van.angular_velocity.cross(arm)
	var closing := (mine - theirs).dot(n)
	if closing < 0.25 or best > closing * delta * 1.5 + 0.03:
		return
	# clear of it to the side: a fast one was caught 0.5 m "before they meet" though it drove past with 0.4 m to spare, and
	# rammed the van waiting to turn into P2's drive (2026-12-31)
	for a: Vector3 in [h, hs, vf, vs]:
		var along := d.dot(a)
		var gap := absf(along) - body_half * absf(h.dot(a)) - half_width * absf(hs.dot(a)) \
			- VAN_HALF * absf(vf.dot(a)) - 1.12 * absf(vs.dot(a))
		if gap > maxf(0.0, (mine - theirs).dot(a) * signf(along)) * delta * 1.5 + 0.03:
			if not Plant.on("passing_rams"):
				return
			print("[crash] %s drives past the van with %.2f m to spare, planted: rams it" % [name, gap])
	if van.freeze:
		if closing < 1.0:
			speed = 0.0
			_touch_t = maxf(_touch_t, 1.0)
			return
		van.freeze = false
		van._parked_t = 0.0
	var push := 1.15 * closing / (1.0 / mass_kg + 1.0 / van.mass)
	van.sleeping = false
	van.apply_impulse(n * push, arm * 0.5 + Vector3.UP * -0.3)
	var after := mine - n * push / mass_kg
	after.y = 0.0
	if mine.dot(n) > maxf(0.2, -theirs.dot(n)):      # he drove into it, not it into him
		Spite.did(self, "van")
	elif not HitStop.begin(self, van, p, closing) and closing > 0.6:
		RoadTalk.happened(self, "touched" if closing < CRASH_FROM else "crashed")
	if closing < CRASH_FROM or _hit_rest > 0.0:
		if wreck == Wreck.SLIDE:
			_vel = after
		elif wreck == Wreck.NONE:
			speed = clampf(after.dot(h), 0.0, speed)
			_touch_t = 2.0
			honk()
		else:
			speed = 0.0
		return
	_hit_rest = 0.8
	var vi := int(route.nearest(van.global_position.x, van.global_position.z)["index"])
	print("[crash] %s and the van, closing %.1f m/s. Car: %.1f m/s, way %d, sample %.0f, %.1f m left of the middle, over %d, wreck %d, spur %d. Van: %.1f m/s, sample %d, %.1f m left the car's way" % [
		name, closing, speed, direction, progress, _lat_of(_pos, clampi(int(progress), 0, route.point_count() - 1)), _over, wreck, spur,
		van.linear_velocity.dot(h), vi, _lat_of(van.global_position, vi) if vi >= 0 else 99.0])
	var local := van.to_local(Vector3(p.x, van.global_position.y, p.z))
	var damage := van.get_node_or_null("VanDamage")
	if damage != null:
		damage.call("struck", closing, local)
	else:
		Sfx.play3d("bang", p, 2.0)
	_crumple(Vector3((p - _pos).dot(hs), 0.0, -(p - _pos).dot(h)))
	if spur != Spur.NONE:                  # half off the lane: it stops where it is
		speed = 0.0
		_touch_t = 4.0
		honk()
		return
	_dead = _dead or closing > 14.0
	_vel = after
	_spin = clampf((p - _pos).cross(-n * push).y / (mass_kg * (body_half * body_half + half_width * half_width) / 3.0) * 0.6, -3.5, 3.5)
	_wp = _pos
	_wh = h
	_set_wreck(Wreck.SLIDE)
	_turn = -1.0
	_turn_at = -1.0
	_pause = 0.0
	_pass = {}
	_over = 0
	_way = 1.0
	_forget()


func _set_wreck(w: Wreck) -> void:
	_stop_backing()
	wreck = w
	_wreck_t = 0.0
	_blink = 3 if w != Wreck.NONE else 0
	if w == Wreck.STAND:
		_back_m = randf_range(10.0, 17.0) if not Spite.flees(self) else 1.2      # s it stands there first


var _at_van_t := 0.0             ## s it has stood off its lane with its nose at the standing van
var _shut_t := 0.0               ## s something has stood in its way back into the lane

func _drive_wreck(delta: float) -> void:
	_wreck_t += delta
	waiting = wreck != Wreck.REJOIN and wreck != Wreck.BACK
	slowing = false
	match wreck:
		Wreck.SLIDE:
			_vel = _vel.move_toward(Vector3.ZERO, 6.5 * delta)
			_wp += _vel * delta
			_wh = _wh.rotated(Vector3.UP, _spin * delta)
			_spin = move_toward(_spin, 0.0, 3.0 * delta)
			speed = _vel.length()
			if _looked:
				_find_place()
			if speed < 0.05 and absf(_spin) < 0.05:
				speed = 0.0
				_find_place()
				_set_wreck(Wreck.STAND)
		Wreck.STAND:
			speed = 0.0
			if _wreck_t > 1.0 and _toot_t <= 0.0:
				honk()
			if _wreck_t > _back_m and _looked:
				_wreck_t = _back_m - 1.0          # look again in a second
				if not _blocked(3.0):
					_start_rejoin()
				elif _clear_behind():
					_set_wreck(Wreck.BACK)
					_back_m = 3.5
		Wreck.BACK:
			if _looked and not _clear_behind():
				_back_m = 0.0
			speed = move_toward(speed, 1.2 if _back_m > 0.3 else 0.0, 1.5 * delta)
			_wp -= _wh * speed * delta
			_back_m -= speed * delta
			if _back_m <= 0.3 and speed < 0.1:
				_find_place()
				if _blocked(2.5):
					_set_wreck(Wreck.STAND)
				else:
					_start_rejoin()
		Wreck.REJOIN:
			var side := (Landscape.ROAD_HALF + 1.5) if _dead else lane_offset
			if _looked:
				_touch_t = 0.3 if _blocked(3.0) else 0.0
				_shut_t = _shut_t + LOOK_EVERY if _touch_t > 0.0 else 0.0
				if _shut_t > 8.0 and not Plant.on("nails_lean"):      # no way on from here: back off and try again, it stood there for ever
					_shut_t = 0.0
					_set_wreck(Wreck.STAND)
					return
			waiting = _touch_t > 0.0
			speed = move_toward(speed, 0.0 if waiting else 1.6 if _dead else 2.6, (6.0 if waiting else 1.0) * delta)
			var turn_to := clampf((side - _lat) * 0.3, -0.6, 0.6)
			_err = move_toward(_err, turn_to, speed * delta / 4.5)
			_lat += speed * sin(_err) * delta
			progress = clampf(progress + float(direction) * speed * cos(_err) * delta / Route.SAMPLE_SPACING, float(first), float(last))
			_load_frame(progress)
			_wp = _fp + _fl * _lat
			_wh = _ff * cos(_err) + _fl * sin(_err)
			var there := absf(side - _lat) < 0.2 and absf(_err) < 0.08
			if _dead:
				if there or _wreck_t > 60.0:
					speed = 0.0
					_set_wreck(Wreck.ROADSIDE)
			elif there or (_wreck_t > 60.0 and absf(_err) < 0.7):
				_dodge = _lat - lane_offset
				_dodge_v = 0.0
				_goal = 0.0
				limping = true
				_touch_t = 0.0
				_set_wreck(Wreck.NONE)
		Wreck.ROADSIDE:
			speed = 0.0


## Where on the road it came to lie, and which way it now points.
func _find_place() -> void:
	var i := int(route.nearest(_wp.x, _wp.z)["index"])
	if i < 0:
		return
	var f := route.forward(i)
	direction = 1 if f.dot(_wh) >= 0.0 else -1
	progress = clampf(float(i) + (_wp - route.point(i)).dot(f) / Route.SAMPLE_SPACING, float(first), float(last))


func _start_rejoin() -> void:
	_find_place()
	_load_frame(progress)
	_lat = (_wp - _fp).dot(_fl)
	_err = atan2(_wh.dot(_fl), _wh.dot(_ff))
	_touch_t = 0.0
	_set_wreck(Wreck.REJOIN)


func _clear_behind() -> bool:
	return _hits(Transform3D(Basis.looking_at(_heading, Vector3.UP), _pos + Vector3.UP * 0.95 - _heading * (body_half + 1.0)),
		Vector3(half_width * 2.0, 1.1, 2.0), true).is_empty()


## The dent: a panel bent up, the bumper hanging, the lamp on that corner dead.
func _crumple(at: Vector3) -> void:
	if _dents == null:
		_dents = Node3D.new()
		_dents.name = "Dents"
		add_child(_dents)
	if _dents.get_child_count() > 8:
		return
	var paint := ToonMat.make(_paint)
	var dark := ToonMat.make(Color(0.13, 0.13, 0.15))
	var side := 1.0 if at.x >= 0.0 else -1.0
	var end := 1.0 if at.z >= 0.0 else -1.0
	var w := half_width * 2.0
	if absf(at.z) > body_half - 0.7:
		_dents.add_child(Build.box(Vector3(w * 0.82, 0.05, 0.8), paint, Vector3(side * 0.08, 1.02, end * (body_half - 0.38)), Vector3(end * 24.0, side * 7.0, side * 5.0), "BentPanel"))
		_dents.add_child(Build.box(Vector3(w * 0.9, 0.16, 0.10), dark, Vector3(side * 0.12, 0.34, end * (body_half + 0.12)), Vector3(0, end * side * 6.0, -side * 11.0), "HangingBumper"))
		_dents.add_child(Build.box(Vector3(0.5, 0.36, 0.07), dark, Vector3(side * (half_width - 0.35), 0.72, end * (body_half + 0.05)), Vector3(end * 14.0, side * 18.0, 0), "Crushed"))
		for m in (_lamps if end < 0.0 else _tails):
			if signf(m.position.x) == side:
				m.visible = false
	else:
		_dents.add_child(Build.box(Vector3(0.06, 0.42, 1.1), paint, Vector3(side * (half_width + 0.03), 0.66, at.z), Vector3(4, side * 7.0, side * 12.0), "BentPanel"))
		_dents.add_child(Build.box(Vector3(0.07, 0.10, 1.3), dark, Vector3(side * (half_width + 0.04), 0.72, at.z + 0.1), Vector3(5, 0, 0), "Scrape"))


## Out of everybody's sight for a while: it has been to the garage.
func _heal() -> void:
	limping = false
	_dead = false
	if _dents != null:
		_dents.queue_free()
		_dents = null
	for m in _lamps:
		m.visible = true
	for m in _tails:
		m.visible = true
	if wreck == Wreck.ROADSIDE:
		_start_rejoin()


static var no_signal := 0.4      ## how often an arrogant or aggressive driver pulls out or turns off without a sign
var _mute := false
var _blink_was := 0


func _show_blinkers(delta: float) -> void:
	_blink_t = fmod(_blink_t + delta, 0.7)
	if _blink == 0 or _blink == 3:
		_mute = false
	elif _blink_was == 0:            # pushy ones don't always bother
		_mute = mind >= Mind.ARROGANT and randf() < no_signal
	_blink_was = _blink
	var lit := _blink_t < 0.38
	var hazards := (is_stuck() and not CarTalk.turns_off(self)) or Thanks.flashes(self)      # one for a side road shows which way
	_mute = _mute and not is_stuck()
	for k in _blinks.size():
		var on := lit and (_blink == 3 or hazards or (not _mute and ((_blink == 1 and k < 2) or (_blink == 2 and k >= 2))))
		if _blinks[k].visible != on:
			_blinks[k].visible = on


func _show_brakes(on: bool) -> void:
	if on != _braking:
		_braking = on
		if _brake_mat == null:
			_brake_mat = ToonMat.make(Color(1.0, 0.1, 0.08), 0.0, 0.4, Color(1.0, 0.06, 0.04))
		for m in _tails:
			m.material_overlay = _brake_mat if on else null
	var steer := 0.0
	if _turn >= 0.0 and not _plan_p.is_empty():
		steer = _plan_s[_plan_i()]
	elif _turn >= 0.0:
		steer = -0.5
		if _turn_s >= _legs[0].x - 0.001 and _turn_s < _legs[0].x + _legs[1].x - 0.001:
			steer = 0.5
	else:
		steer = clampf(_slope * 0.6, -0.5, 0.5)
	if absf(steer - _steer_now) < 0.004:
		return
	_steer_now = lerpf(_steer_now, steer, 0.08)
	var yaw := Basis(Vector3.UP, _steer_now)
	for k in _wheels.size():
		_wheels[k].basis = yaw * _wheel_basis[k]


func _anyone_within(r: float) -> bool:
	for n in get_tree().get_nodes_in_group("player"):
		if (n as Node3D).global_position.distance_to(global_position) < r:
			return true
	var van := get_tree().get_first_node_in_group("camper") as Node3D
	return van != null and van.global_position.distance_to(global_position) < r


func _probe_pose(length: float) -> Transform3D:
	return Transform3D(Basis.looking_at(_heading, Vector3.UP),
		global_position + Vector3.UP * 0.95 + _heading * (body_half + length * 0.5))


## The van, another car or a person in a lane-wide box over the next `length` metres.
func _blocked(length: float) -> bool:
	return not _hits(_probe_pose(length), Vector3(_probe_width(), 1.1, length), false).is_empty()


## What is in a box: vehicles and people, and with `solid` anything that
## stands there too (never the ground itself).
func _hits(at: Transform3D, size: Vector3, solid: bool) -> Array[Node3D]:
	var out: Array[Node3D] = []
	if not _probes.has(size):
		var sh := BoxShape3D.new()
		sh.size = size
		_probes[size] = sh
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _probes[size]
	q.collision_mask = 1 | 2 | 8
	q.exclude = [get_rid()]
	q.transform = at
	for hit in get_world_3d().direct_space_state.intersect_shape(q, 32):
		var body := hit["collider"] as Node3D
		if body == null or (body is Camper and body in out):      # the van is many shapes: once is enough
			continue
		if body is Camper or body is TrafficCar or body is PlayerRig:
			out.append(body)
		elif solid:
			var kind := PhysicsServer3D.shape_get_type(PhysicsServer3D.body_get_shape(hit["rid"], int(hit["shape"])))
			if kind != PhysicsServer3D.SHAPE_HEIGHTMAP and kind != PhysicsServer3D.SHAPE_CONCAVE_POLYGON:
				out.append(body)
	return out


## The road at a sample: its middle, the way this car goes, and its left.
func _frame(at: float) -> Array:
	var i := clampi(int(at), first, last - 1)
	var t := clampf(at - float(i), 0.0, 1.0)
	var f := route.forward(i).lerp(route.forward(i + 1), t) * float(direction)
	f.y = 0.0
	f = f.normalized()
	return [route.point(i).lerp(route.point(i + 1), t), f, Vector3(f.z, 0.0, -f.x)]


## The same as `_frame`, into members: nothing is allocated each tick.
func _load_frame(at: float) -> void:
	var i := clampi(int(at), first, last - 1)
	var t := clampf(at - float(i), 0.0, 1.0)
	_ff = route.forward(i).lerp(route.forward(i + 1), t) * float(direction)
	_ff.y = 0.0
	_ff = _ff.normalized()
	_fl = Vector3(_ff.z, 0.0, -_ff.x)
	_fp = route.point(i).lerp(route.point(i + 1), t)


## Height of what a tyre stands on: the road, or the ground beside it.
func _surface(p: Vector3) -> float:
	var d := p - _fp
	var at := progress + d.dot(_ff) * float(direction) / Route.SAMPLE_SPACING
	var i := clampi(floori(at), 0, route.point_count() - 2)
	var y := lerpf(route.point(i).y, route.point(i + 1).y, clampf(at - float(i), 0.0, 1.0)) + 0.05
	var out := absf(d.dot(_fl)) - (Landscape.GRAVEL_HALF if route.surface == "gravel" else Landscape.ROAD_HALF)
	return y if out <= 0.0 else lerpf(y, Landscape.ground(p.x, p.z), clampf(out / 0.8, 0.0, 1.0))


func _position_on_road() -> void:
	if route == null:
		return
	_load_frame(progress)
	var p := _fp
	if wreck != Wreck.NONE or (nails != null and nails.wheel) or (scold != null and scold.wheel):
		p = _wp
		_heading = _wh
	elif spur != Spur.NONE:
		# both axles on the line
		var fore := _line_point(_line, _line_s + body_half * 0.6)
		var aft := _line_point(_line, _line_s - body_half * 0.6)
		_pos = (fore + aft) * 0.5
		if spur == Spur.ARRIVING:
			_pos += _shift * (1.0 - smoothstep(0.0, 9.0, _line_s - _shift_s))
		var h := (fore - aft).normalized() if fore.distance_to(aft) > 0.1 else _heading
		_heading = Vector3(h.x, 0.0, h.z).normalized()
		global_transform = Transform3D(Basis.looking_at(h, Vector3.UP), _pos)
		return
	elif _turn >= 0.0:
		var pose := _turn_pose([_origin, _tf, _tl], _turn_s)
		p = pose[0]
		_heading = pose[1]
	else:
		p += _fl * (lane_offset + _dodge)
		_heading = (_ff + _fl * _slope).normalized()
	# stand on the four tyres
	var side := Vector3(-_heading.z, 0.0, _heading.x) * (half_width - 0.08)
	var axle := _heading * body_half * 0.6
	var fl := _surface(p + axle - side)
	var fr := _surface(p + axle + side)
	var bl := _surface(p - axle - side)
	var br := _surface(p - axle + side)
	p.y = (fl + fr + bl + br) * 0.25
	_pos = p
	var nose := axle * 2.0 + Vector3.UP * (fl + fr - bl - br) * 0.5
	var across := side * 2.0 + Vector3.UP * (fr + br - fl - bl) * 0.5
	var stands := Basis.looking_at(nose.normalized(), across.cross(nose).normalized())
	if nails != null and nails.flat:      # set once: read back, a body moved with the physics is still where it was
		stands = nails.lean(stands)
	elif mood != null:
		stands *= Basis(Vector3.RIGHT, -mood.dip)      # the nose dips on the brakes
	global_transform = Transform3D(stands, p)
