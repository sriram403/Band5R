class_name Lorry
extends TrafficCar

## The one truck on the windmill road. Nobody sees it wait (the user, 2026-12-24):
## it comes up from behind, from out of sight, fast, overtakes when the other lane
## is free, settles in front, dawdles until the van is on its tail, stamps on the
## brakes, then roars off weaving, and throws itself into a track that bends away
## among the trees. It stays at the end of that one: it never vanishes.
## `first` and `last` are the lane samples of the two track mouths. All it
## drives is one curve, `_path`, `_s` metres along.

enum Phase { PARKED, PULL_OUT, AHEAD, BRAKE, TEAR_OFF, TURN_IN, DONE }

const BACK := 260                       ## samples of lane before the first mouth it may come from
const TRIGGER := Vector2(28.0, 100.0)   ## PlayTest.t_lorry still names it
const COMES := Vector2(20.0, 240.0)     ## m the van is still short of the first mouth when it sets off
const FASTER := 13.0                    ## m/s quicker than the van
const TOP := 30.0                       ## m/s
const DAWDLE := 7.5                     ## m/s in front of you
const TAIL := 24.0                      ## m middle to middle: close enough to be brake-checked
const CRAWL := 1.3                      ## m/s it brakes down to
const STAMP := 6.5                      ## m/s2 of that braking
const FLAT_OUT := 22.0                  ## m/s
const CORNER := 12.0                    ## m of lane its left turns take
# the tracks' middles, from the lane outward: metres left of the lane's middle, metres along it
const TRACK_OUT := [Vector2(3.9, 0), Vector2(12, 0), Vector2(20, -1.5), Vector2(30, -6), Vector2(40, -13), Vector2(48, -21)]
const TRACK_IN := [Vector2(3.9, 0), Vector2(12, 0), Vector2(20, -1), Vector2(31, -6), Vector2(43, -16), Vector2(57, -30), Vector2(72, -44), Vector2(86, -53)]

var phase := Phase.PARKED
var held_up_s := 0.0             ## s the van spent close behind it (tests, tuning)
var deep := 90.0                 ## m the second track may reach from the lane (a gym has less room)
var _path: Curve3D
var _s := 0.0
var _out := 0.0                  ## m right of its lane: overtaking
var _start := 0                  ## sample its curve begins at
var _look_again := 0.0
var _s_lane := 0.0               ## in the lane
var _s_turn := 0.0               ## leaves the lane
var _s_end := 0.0
var _t := 0.0                    ## s in this phase
var _smoke: CPUParticles3D


## The truck in its track, and both tracks. `a` and `b`: the mouths, as samples of `lane`.
static func place(world: Node3D, lane: Route, a: int, b: int, nm: String, reach := 90.0) -> Lorry:
	var lo := Lorry.new()
	lo.name = nm
	lo.deep = reach
	lo.configure(lane, a, b, a, 1)
	world.add_child(lo)
	var root := Node3D.new()
	root.name = nm + "Tracks"
	world.add_child(root)
	_track(root, lane, a, _within(TRACK_OUT, reach), true)
	_track(root, lane, b, _within(TRACK_IN, reach), false)
	return lo


static func _within(pts: Array, reach: float) -> Array:
	return pts.filter(func(p: Vector2) -> bool: return p.x <= reach)


## World point (y 0) `lat` m left of the lane's middle at sample i, `along` m on from there.
static func _spot_at(lane: Route, i: int, lat: float, along: float) -> Vector3:
	var p := lane.point(i) - lane.right(i) * lat + lane.forward(i) * along
	return Vector3(p.x, 0.0, p.z)


## A smooth curve through flat points.
static func _smooth(pts: Array[Vector3]) -> Curve3D:
	var c := Curve3D.new()
	c.bake_interval = 0.25
	for k in pts.size():
		var a := pts[maxi(k - 1, 0)]
		var b := pts[mini(k + 1, pts.size() - 1)]
		var d := (b - a).normalized()
		c.add_point(pts[k], -d * pts[k].distance_to(a) / 3.0, d * pts[k].distance_to(b) / 3.0)
	return c


static func _middle(lane: Route, i: int, track: Array) -> Curve3D:
	var pts: Array[Vector3] = []
	for q: Vector2 in track:
		pts.append(_spot_at(lane, i, q.x, q.y))
	return _smooth(pts)


## Nothing grows on the two tracks, nor right beside the mouths (LevelScatter).
static func keeps_clear(lane: Route, a: int, b: int) -> Array[Curve3D]:
	return [_middle(lane, a, TRACK_OUT), _middle(lane, b, TRACK_IN)]


func _kind() -> String:
	return "truck"


func _ready() -> void:
	_lay_path()
	super._ready()
	_show(false)
	_smoke = CPUParticles3D.new()
	_smoke.name = "Exhaust"
	_smoke.amount = 26
	_smoke.lifetime = 1.6
	_smoke.emitting = false
	_smoke.position = Vector3(half_width - 0.2, 0.5, body_half * 0.7)
	_smoke.direction = Vector3(0.4, 0.5, 1.0)
	_smoke.spread = 22.0
	_smoke.initial_velocity_min = 1.0
	_smoke.initial_velocity_max = 2.4
	_smoke.gravity = Vector3(0, 0.7, 0)
	_smoke.scale_amount_min = 0.5
	_smoke.scale_amount_max = 1.5
	var puff := SphereMesh.new()
	puff.radius = 0.28
	puff.height = 0.56
	puff.radial_segments = 8
	puff.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.16, 0.17, 0.4)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material = mat
	_smoke.mesh = puff
	add_child(_smoke)


func _lay_path() -> void:
	var pts: Array[Vector3] = []
	_start = maxi(14, first - BACK)
	var steps := int(CORNER / Route.SAMPLE_SPACING)
	for i in range(_start, last - steps - 1, 3):
		pts.append(_spot_at(route, i, LANE_OFFSET, 0.0))
	for u in [0.0, 0.2, 0.45, 0.7]:        # and left out of it
		pts.append(_spot_at(route, last, lerpf(LANE_OFFSET, 12.0, u * u), -CORNER * (1.0 - u) * (1.0 - u)))
	var into := _within(TRACK_IN, deep)
	for k in range(1, into.size()):
		pts.append(_spot_at(route, last, into[k].x, into[k].y))
	_path = _smooth(pts)
	_s_turn = _path.get_closest_offset(_spot_at(route, last, LANE_OFFSET, -CORNER))
	_s_end = _path.get_baked_length() - 4.0
	_s = 2.5


## Not on the road yet (the dev menu, tests after a long drive set it off).
func reset() -> void:
	_s = 2.5
	_out = 0.0
	_go(Phase.PARKED)
	speed = 0.0
	_show(false)
	progress = float(_start)
	held_up_s = 0.0
	_blink = 0
	_position_on_road()


func _go(p: Phase) -> void:
	phase = p
	_t = 0.0
	if _smoke != null:
		_smoke.emitting = p == Phase.PULL_OUT or p == Phase.TEAR_OFF


func _physics_process(delta: float) -> void:
	if route == null or not active:
		return
	if phase == Phase.DONE:
		return
	if phase == Phase.PARKED:
		_look_again -= delta
		if _look_again > 0.0:
			return
		_look_again = 0.25
		if not _comes():
			return
		_go(Phase.PULL_OUT)
	_t += delta
	_horn_tick(delta)
	var gap := _van_gap()
	var want := 0.0
	var brake := 5.0
	var pull := 2.6
	match phase:
		Phase.PULL_OUT:
			brake = 7.0
			pull = 4.0
			var v := _van_ahead()
			want = clampf(v.y + FASTER, 14.0, TOP)
			var side := 0.0
			var o := _next_ahead(v)      # the van, or a car driving behind it
			if v.x > -14.0 or o.x < 11.0:              # not past it yet
				var beside := o.x < 11.0
				if beside or (o.x < 45.0 and _s < _s_turn - 170.0 and _lane_free(v)):
					side = LANE_OFFSET * 2.0 - 0.2
				elif o.x < 60.0:         # behind it, until the road is clear
					want = clampf(o.y + (o.x - 16.0) * 0.5, 0.0, want)
					if o.x < 25.0:
						honk()
			elif _out < 0.3:
				_s_lane = _s
				_go(Phase.AHEAD)
			_blink = 1 if side > _out + 0.5 else 2 if side < _out - 0.5 else 0
			_out = move_toward(_out, side, minf(2.6, speed * 0.2) * delta)
			if _s > _s_turn - 60.0 and _out < 0.3:
				_s_lane = _s - 30.0
				_go(Phase.TEAR_OFF)      # never got by: off home
		Phase.AHEAD:
			want = DAWDLE
			var far := _s - _s_lane
			if gap < 0.0 and far > 12.0:
				_go(Phase.TEAR_OFF)          # the van went by, or turned off
			elif (far > 25.0 and gap < TAIL) or far > (_s_turn - _s_lane) * 0.45:
				_toot_t = 0.0
				honk()
				_go(Phase.BRAKE)
		Phase.BRAKE:
			want = CRAWL
			brake = STAMP
			if _t > 2.8:
				_toot_t = 0.0
				honk()
				_go(Phase.TEAR_OFF)
		Phase.TEAR_OFF:
			want = minf(FLAT_OUT, sqrt(49.0 + 2.0 * 5.0 * maxf(0.0, _s_turn - _s)))
			pull = 5.0
			brake = 6.5
			_blink = 2 if _s > _s_turn - 25.0 else 0
			if _s >= _s_turn:
				_go(Phase.TURN_IN)
		Phase.TURN_IN:
			want = minf(7.0, sqrt(2.0 * 1.8 * maxf(0.0, _s_end - _s)) + 0.1)
			if _s >= _s_end - 0.05:
				speed = 0.0
				_blink = 0
				_show_blinkers(delta)
				_go(Phase.DONE)
	# whatever stands in its way, it stops for
	var closing := speed
	var ahead := _next_ahead(_van_ahead())
	if phase == Phase.PULL_OUT and ahead.x > 0.0 and ahead.x < 90.0:
		closing = maxf(0.0, speed - ahead.y)      # the van drives on too: no need to stand
	waiting = _blocked(snappedf(LOOK_AHEAD * 0.7 + closing * closing / 14.0, 3.0))
	if waiting:
		want = 0.0
		brake = 9.0
	if phase == Phase.PULL_OUT or phase == Phase.AHEAD or phase == Phase.BRAKE:
		if gap > 0.0 and gap < 30.0:
			held_up_s += delta
	var was := speed
	speed = move_toward(speed, want, (brake if want < speed else pull) * delta)
	_s = minf(_s + speed * delta, _s_end)
	_position_on_road()
	_show_brakes(phase == Phase.DONE or waiting or speed < was - 0.5 * delta or phase == Phase.BRAKE)
	_show_blinkers(delta)


## How far it weaves, m left of its line: only while it tears off.
func _weave(at: float) -> float:
	if phase != Phase.TEAR_OFF:
		return 0.0
	var room := minf(at - _s_lane, _s_turn - at)
	return sin(at * 0.16) * 0.55 * clampf(room / 25.0, 0.0, 1.0) * clampf(_t / 1.5, 0.0, 1.0)


func _spot(at: float) -> Vector3:
	var p := _path.sample_baked(at, true)
	var f := _path.sample_baked(at + 0.3, true) - _path.sample_baked(at - 0.3, true)
	return p + Vector3(f.z, 0.0, -f.x).normalized() * (_weave(at) - _out)


## It drives on lane before `first` too (from _start), where the base would hold the frame at `first`.
func _load_frame(at: float) -> void:
	var mouth := first
	first = _start
	super._load_frame(at)
	first = mouth


## On its curve, both axles on it, standing on the lane or the ground (TrafficCar).
func _position_on_road() -> void:
	if _path == null:
		return
	_wh = (_spot(_s + 1.9) - _spot(_s - 1.9)).normalized()
	_wp = _spot(_s)
	_load_frame(progress)
	progress = clampf(progress + (_wp - _fp).dot(_ff) / Route.SAMPLE_SPACING, float(_start), float(last))
	wreck = Wreck.SLIDE              # the base takes _wp and _wh as they are
	super._position_on_road()
	wreck = Wreck.NONE


## Metres along the road from the van (behind) to the lorry; -1 if the van is
## not on this road, or not behind it.
func _van_gap() -> float:
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van == null:
		return -1.0
	var n := route.nearest(van.global_position.x, van.global_position.z)
	if int(n["index"]) < 0 or float(n["dist"]) > 8.0:
		return -1.0
	var along := (progress - float(n["index"])) * Route.SAMPLE_SPACING * float(direction)
	return along if along > 0.0 else -1.0


## The van ahead on this road: (m middle to middle along it, below 0 behind; its m/s along it).
func _van_ahead() -> Vector2:
	var van := get_tree().get_first_node_in_group("camper") as Camper
	var n := route.nearest(van.global_position.x, van.global_position.z) if van != null else {"index": -1}
	var i := int(n["index"])
	if i < 0 or float(n["dist"]) > 8.0:
		return Vector2(-99.0, 12.0)
	return Vector2((float(i) - progress) * Route.SAMPLE_SPACING, van.linear_velocity.dot(route.forward(i)))


## The nearest thing in its own lane it has not passed yet: the van (`v`, _van_ahead) or a car (m, m/s; x INF: nothing).
func _next_ahead(v: Vector2) -> Vector2:
	var o := v if v.x > -14.0 else Vector2(INF, 0.0)
	for c: TrafficCar in _all:
		if c == self or not c.active or not c.visible or c.route != route or c.off_road() or c.direction < 0:
			continue
		var m := (c.progress - progress) * Route.SAMPLE_SPACING
		if m > -14.0 and m < o.x:
			o = Vector2(m, c.speed)
	return o


## Nobody comes the other way for as long as it still takes to get past the van and back in: the nearer
## it is to done, the less road it needs, so it does not give up halfway.
func _lane_free(v: Vector2) -> bool:
	var fast := clampf(v.y + FASTER, 14.0, TOP)
	var secs := (v.x + 14.0) / maxf(fast - v.y, 3.0) + maxf(0.0, fast - speed) / 8.0 + 1.0
	for c: TrafficCar in _all:
		if c == self or not c.active or not c.visible or c.route != route or c.off_road() or c.direction > 0:
			continue
		var m := (c.progress - progress) * Route.SAMPLE_SPACING
		if m > -5.0 and m < 15.0 + (fast + c.speed) * secs:
			return false
	return true


## The van drives towards the first mouth: from a place behind it nobody can see, already at speed.
func _comes() -> bool:
	var van := get_tree().get_first_node_in_group("camper") as Camper
	var jam := get_tree().get_first_node_in_group("jam") as JunctionJam
	if van == null or (jam != null and jam.traffic.jams.any(func(j: JunctionJam) -> bool: return j.on and j.turning.i > first - 100 and j.turning.i < first + 170)):      # it would come up behind a queue
		return false
	var n := route.nearest(van.global_position.x, van.global_position.z)
	var i := int(n["index"])
	if i < 0 or float(n["dist"]) > 6.0:
		return false
	var short := float(first - i) * Route.SAMPLE_SPACING
	var v := van.linear_velocity.dot(route.forward(i))
	if short < COMES.x or short > COMES.y or v < 5.0:
		return false
	# it can't drive round the wreck at the nails: it came up from before it as the accident happened, pulled out past the
	# queue and stood nose to nose with those coming round, for good (2026-12-30). Now it comes from beyond the nails only
	var nails := not Plant.on("nails_lorry")
	if nails and NailStop.pending:
		return false
	for m in range(110, 480, 15):
		var at := i - int(float(m) / Route.SAMPLE_SPACING)
		if nails and Roadworks.spilled and at < int(NailStop.at()) + 30:
			return false
		if at < _start + 4:
			return false
		var p := _spot_at(route, at, LANE_OFFSET, 0.0) + Vector3.UP * route.point(at).y
		if _all.any(func(c: TrafficCar) -> bool: return c != self and c.active and c.visible and c._pos.distance_to(p) < 25.0) or not _unseen(p):
			continue
		progress = float(at)
		_s = _path.get_closest_offset(Vector3(p.x, 0.0, p.z))
		_out = 0.0
		speed = clampf(v + FASTER, 14.0, TOP)
		_position_on_road()
		_show(true)
		reset_physics_interpolation()
		print("[traffic] the truck comes up from behind, %d m off" % m)
		return true
	return false


## Solid ground in between; or so far behind everybody that it is a dot in the mirror.
func _unseen(p: Vector3) -> bool:
	var van := get_tree().get_first_node_in_group("camper") as Camper
	var space := get_world_3d().direct_space_state
	for who: PlayerRig in get_tree().get_nodes_in_group("player"):
		var eye := who.global_position + Vector3.UP * 1.6
		var d := eye.distance_to(p)
		if d > 700.0 or (d > 240.0 and (p - eye).dot(-who.head.global_basis.z) < 0.0):
			continue
		var across := (p - eye).cross(Vector3.UP).normalized() * 1.3
		for o: Vector3 in [Vector3.UP * 3.2, across + Vector3.UP * 2.0, -across + Vector3.UP * 2.0]:
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, p + o, 1, [van.get_rid(), get_rid()])).is_empty():
				return false
	return true


# --- the tracks: two ruts between worn verges, a field gate standing open

static func _track(root: Node3D, lane: Route, i: int, pts: Array, yard: bool) -> void:
	var c := _middle(lane, i, pts)
	var len := c.get_baked_length()
	var bed := SurfaceTool.new()
	var ruts := SurfaceTool.new()
	for st in [bed, ruts]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array = []
	var n := int(ceil(len))
	for k in n + 1:
		var at := len * float(k) / float(n)
		var p := c.sample_baked(at, true)
		var f := (c.sample_baked(at + 0.4, true) - c.sample_baked(at - 0.4, true)).normalized()
		var l := Vector3(f.z, 0.0, -f.x)
		# wide at the lane where wheels swing in, ragged edges further on
		var w := 1.75 + 0.18 * sin(at * 0.7 + float(i)) + 0.12 * sin(at * 1.9)
		w += 4.2 * pow(clampf(1.0 - at / 9.0, 0.0, 1.0), 1.7)
		var row: Array[Vector3] = []
		for q in [[-w - 0.8, -0.25], [-w, 0.13], [-1.28, 0.15], [-1.18, 0.08], [-0.78, 0.08], [-0.66, 0.16], [0.0, 0.20],
				[0.66, 0.16], [0.78, 0.08], [1.18, 0.08], [1.28, 0.15], [w, 0.13], [w + 0.8, -0.25]]:
			var v := p + l * float(q[0])
			v.y = Landscape.ground(v.x, v.z) + float(q[1])
			row.append(v)
		rows.append(row)
	for k in n:
		for j in 12:
			var st: SurfaceTool = ruts if j == 3 or j == 8 else bed
			var a: Vector3 = rows[k][j]
			var b: Vector3 = rows[k][j + 1]
			var d: Vector3 = rows[k + 1][j]
			var e: Vector3 = rows[k + 1][j + 1]
			for v in [a, d, b, b, d, e]:
				st.add_vertex(v)
	for st in [bed, ruts]:
		st.generate_normals()
	root.add_child(Build.node(bed.commit(), SnowMat.make(Color(0.42, 0.41, 0.40), 0.0, 0.95, -0.12, "cull_disabled"), Transform3D.IDENTITY, "Bed"))
	var mud := StandardMaterial3D.new()
	mud.albedo_color = Color(0.17, 0.165, 0.16)
	mud.roughness = 0.9
	mud.cull_mode = BaseMaterial3D.CULL_DISABLED
	root.add_child(Build.node(ruts.commit(), mud, Transform3D.IDENTITY, "Ruts"))
	_gate(root, c, 9.0 if yard else 13.0)
	if yard:
		_timber(root, c, len)


## Posts either side, the gate swung back along the track, a bit of rail fence each way.
static func _gate(root: Node3D, c: Curve3D, at: float) -> void:
	var wood := SnowMat.make(Color(0.30, 0.29, 0.28), 0.01, 0.95, -0.1)
	var steel := ToonMat.make(Color(0.72, 0.73, 0.75), 0.008)
	var p := c.sample_baked(at, true)
	var f := (c.sample_baked(at + 0.4, true) - c.sample_baked(at - 0.4, true)).normalized()
	var l := Vector3(f.z, 0.0, -f.x)
	for s in [-1.0, 1.0]:
		var post := _down(p + l * float(s) * 2.7)
		root.add_child(Build.solid_box(Vector3(0.22, 1.9, 0.22), wood, post + Vector3(0, 0.75, 0), Vector3(0, 12.0 * s, 0), "GatePost"))
		var last := post
		for k in [1, 2]:
			var next := _down(p + l * float(s) * (2.7 + 2.4 * k) + f * 0.25 * float(k))
			root.add_child(Build.solid_box(Vector3(0.15, 1.5, 0.15), wood, next + Vector3(0, 0.5, 0), Vector3(0, 9.0 * k, 3.0 * s), "Post"))
			for h in [0.55, 1.0]:
				_bar(root, last + Vector3(0, h, 0), next + Vector3(0, h - 0.03 * k, 0), 0.05, wood)
			last = next
	# the gate itself, open, back against the track's edge
	var a := _down(p + l * 2.55)
	var b := _down(p + l * 3.3 + f * 3.9)
	for h in [0.3, 0.55, 0.8, 1.15]:
		_bar(root, a + Vector3(0, h, 0), b + Vector3(0, h, 0), 0.03, steel)
	_bar(root, b + Vector3(0, 0.3, 0), b + Vector3(0, 1.15, 0), 0.03, steel)
	_bar(root, a + Vector3(0, 0.3, 0), b + Vector3(0, 1.15, 0), 0.025, steel)


static func _down(p: Vector3) -> Vector3:
	return Vector3(p.x, Landscape.ground(p.x, p.z), p.z)


static func _bar(root: Node3D, a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	var d := (b - a).normalized()
	var side := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var m := Build.cyl(r, a.distance_to(b), mat, Vector3.ZERO, Vector3.ZERO, 7, "Rail")
	m.transform = Transform3D(Basis(side, d, side.cross(d)), (a + b) * 0.5)
	root.add_child(m)


## Felled trunks stacked beside the track for loading.
static func _timber(root: Node3D, c: Curve3D, len: float) -> void:
	var bark := ToonMat.make(Color(0.24, 0.22, 0.21), 0.015)
	var cut := ToonMat.make(Color(0.70, 0.69, 0.67), 0.0)
	var at := minf(len - 8.0, 25.0)
	var p := c.sample_baked(at, true)
	var f := (c.sample_baked(at + 0.4, true) - c.sample_baked(at - 0.4, true)).normalized()
	var l := Vector3(f.z, 0.0, -f.x)
	for r in 3:
		for k in 4 - r:
			var q := _down(p + l * (4.2 + (float(k) + float(r) * 0.5) * 0.74))
			var y := q.y + 0.33 + float(r) * 0.62
			var slip := 0.18 * sin(float(k * 5 + r * 3))
			var a := Vector3(q.x, y, q.z) - f * (2.6 - slip)
			var b := Vector3(q.x, y, q.z) + f * (2.6 + slip)
			_bar(root, a, b, 0.35, bark)
			_bar(root, a - f * 0.02, b + f * 0.02, 0.30, cut)
	var hull := Build.solid_box(Vector3(2.9, 1.9, 5.2), bark, Vector3.ZERO, Vector3.ZERO, "TimberHull")
	hull.transform = Transform3D(Basis.looking_at(f, Vector3.UP), _down(p + l * 5.3) + Vector3(0, 0.95, 0))
	for m in hull.get_children():
		if m is MeshInstance3D:
			m.visible = false
	root.add_child(hull)


## Waiting in its own track, or home in the other one: not on the lane. It counted as standing in the side road's mouth, so
## everybody who wanted in there waited for nothing and shouted at nobody (the user, 2026-12-25).
func off_road() -> bool:
	return phase == Phase.PARKED or phase == Phase.DONE or super()


func _can_steer() -> bool:
	return false                     # it drives one drawn way, that is all it can
