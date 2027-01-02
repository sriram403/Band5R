class_name CableLift
extends Node3D

## The old goods lift from P2's mountain down over P1's road (2027-01-01, first rough version). Two open baskets on one
## rope: one comes up while the other goes down. Levers at both ends and a cord in each basket: pulled at rest it goes,
## pulled on the way they stop it; the lever pulled once more sends it back the other way. Once started it goes round and
## round by itself: at the ends it waits a little, then turns back (the user, 2027-01-02). The baskets hang and swing, floor,
## riders and load with them; near the stations rails hold them still. The baskets are moved here, along the rope, and whoever
## stands in one is carried with it; they walk, look, throw and step off as anywhere.
## Where it runs: Mountain.LIFT. All heights come from Landscape.ground, and the rope is lifted until it clears road and land.

const R := 1.9                     ## m: half the way between the two ropes, the wheels' radius
const HANG := 2.75                 ## m from the rope down to a basket's floor
const SPEED := 8.0                 ## m/s
const HALT := 6.0                  ## s it waits at an end: time to hop on or off
const SWING := 0.32                ## rad it swings along the rope at most, and ...
const ROLL := 0.10                 ## ... sideways
const RAILS := 9.0                 ## m from an end within which it is held more and more
const GAIN := 1.8                  ## m/s2
const ROAD_CLEAR := 5.8            ## m from a road to a basket's floor
const LAND_CLEAR := 2.0
const MASTS := [30.0, 118.0, 172.0, 208.0, 309.0]
const FLOOR := Vector2(1.7, 2.6)
const DECK := Vector2(8.4, 7.6)
const CLOTHES := [["trousers", 9.0], ["shirt", 13.0], ["johns", 17.5], ["shirt", 176.0], ["trousers", 180.0]]   ## what, m along the rope ahead of the first basket

var at_m := 0.0                    ## m the first basket is down the line
var speed := 0.0                   ## m/s, + = the first basket goes down
var going := 0                     ## the way it is asked to go: 1, -1, 0 stopped
var far := 0.0                     ## m from end to end
var halt := 0.0                    ## s left of the wait at an end
var baskets: Array[AnimatableBody3D] = []
var chest: NareshChest
var riders := {}                   ## PlayerRig -> basket
var jumped := 0                    ## how many shapes lie in the snow (tests)
var knocks := 0                    ## how often the laundry was hit (tests)
var startled := 0                  ## drivers who said something (tests)

var _from := Vector2.ZERO
var _way := Vector2.ZERO
var _face := Basis.IDENTITY
var _knots: Array[Vector2] = []    ## m along, height of a basket's floor: the two ends and the masts
var _sways: Array[Node3D] = []
var _swing := [0.0, 0.0]
var _swing_v := [0.0, 0.0]
var _roll := [0.0, 0.0]
var _roll_v := [0.0, 0.0]
var _clothes: Array[Dictionary] = []
var _wheels: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _loads := {}                   ## Carryable -> [basket, place in it]
var _still := {}                   ## Carryable -> s it has lain in there
var _feet := {}                    ## PlayerRig -> where their feet are in the basket's frame
var _off := {}                     ## PlayerRig -> [height they left a basket at, s since]
var _hung := {}                    ## Bathtub -> {k, t s since, from: where it was in the basket's frame}
var _seen := {}                    ## TrafficCar -> s since it was flown over
var _told := {}
var _snow: SnowAnswers
var _squeals: Array[NoiseLoop] = []
var _shutter: Node3D
var _bang: AudioStreamPlayer3D
var _bang_t := 3.0
var _creak_t := 0.0
var _clock := 0.0
var _found := false
var _said_van := false
var _grey: Material
var _dark: Material
var _pale: Material
var _red: Material


static func build(b: LevelBuilder) -> CableLift:
	var l := CableLift.new()
	l.name = "CableLift"
	b.world.add_child(l)
	l._make()
	b.poi["lift_top"] = l.deck_point(true)
	b.poi["lift_foot"] = l.deck_point(false)
	return l


# --- the line -------------------------------------------------------------------------

func _spot(s: float, x := 0.0) -> Vector3:
	var p := _from + _way * s
	return Vector3(p.x - _way.y * x, 0.0, p.y + _way.x * x)


func _land(s: float) -> float:
	var top := -INF
	for x: float in [-2.6, 0.0, 2.6]:
		var p := _spot(s, x)
		top = maxf(top, Landscape.ground(p.x, p.z))
	return top


func _road(s: float) -> float:
	var p := _spot(s)
	return Landscape.road_distance(p.x, p.z)


func _line(s: float) -> float:
	for i in range(1, _knots.size()):
		if s <= _knots[i].x or i == _knots.size() - 1:
			return lerpf(_knots[i - 1].y, _knots[i].y, clampf((s - _knots[i - 1].x) / (_knots[i].x - _knots[i - 1].x), 0.0, 1.0))
	return 0.0


## Height of a basket's floor, rounded off over the masts.
func floor_y(s: float) -> float:
	var w := clampf(minf(s, far - s) * 0.5, 0.0, 3.0)
	return (_line(s - w) + _line(s - w * 0.5) + _line(s) + _line(s + w * 0.5) + _line(s + w)) * 0.2


func _plan() -> void:
	_from = Mountain.LIFT[0]
	far = _from.distance_to(Mountain.LIFT[1])
	_way = ((Mountain.LIFT[1] as Vector2) - _from) / far
	var top := _land(0.0) + 1.1
	var foot := _land(far) + 0.4
	for k in 8:                        # a deck lies over the highest ground under it
		top = maxf(top, _land(-k * 1.1) + 0.3)
		foot = maxf(foot, _land(far + k * 1.1) + 0.3)
	_knots = [Vector2(0.0, top)]
	for m: float in MASTS:
		var s := m
		while _road(s) < 7.0:
			s += 0.5
		_knots.append(Vector2(s, _land(s) + 4.0))
	_knots.append(Vector2(far, foot))
	for turn in 300:
		var fine := true
		var s := 12.0
		while s < far - 8.0:
			var short := _land(s) + (ROAD_CLEAR if _road(s) < 6.5 else LAND_CLEAR) - floor_y(s)
			if short > 0.0:
				fine = false
				var best := 1
				for i in range(2, _knots.size() - 1):
					if absf(_knots[i].x - s) < absf(_knots[best].x - s):
						best = i
				_knots[best].y += short + 0.05
			s += 1.5
		if fine:
			break


## The rope is a loop: down one side, round the lower wheel, up the other, round the upper one. -> where, and which way it goes.
func _on_rope(q: float) -> Array:
	var bend := PI * R
	q = fposmod(q, 2.0 * (far + bend))
	var s := 0.0
	var x := 0.0
	var a := 0.0
	if q < far:
		s = q
		x = -R
	elif q < far + bend:
		a = (q - far) / R
		s = far + R * sin(a)
		x = -R * cos(a)
	elif q < 2.0 * far + bend:
		s = 2.0 * far + bend - q
		x = R
		a = PI
	else:
		a = PI + (q - 2.0 * far - bend) / R
		s = R * sin(a)
		x = -R * cos(a)
	var p := _spot(s, x)
	p.y = floor_y(clampf(s, 0.0, far)) + HANG
	return [p, a]


func _basket_at(k: int) -> Vector3:
	return (_on_rope(at_m + k * (far + PI * R))[0] as Vector3) - Vector3.UP * HANG


## Where a basket hangs: turned about its clamp on the rope, its origin in the middle of its floor.
func _basket_xf(k: int) -> Transform3D:
	var held := smoothstep(0.0, RAILS, minf(at_m, far - at_m))
	var turn := _face * Basis.from_euler(Vector3(_swing[k] * held, 0, _roll[k] * held))
	return Transform3D(turn, _basket_at(k) + Vector3.UP * HANG + turn * Vector3.DOWN * HANG)


func deck_point(top: bool) -> Vector3:
	var p := _spot(-3.6 if top else far + 3.6)
	p.y = _knots[0].y if top else _knots[-1].y
	return p


# --- building it ------------------------------------------------------------------------

func _make() -> void:
	_plan()
	_grey = ToonMat.make(Color(0.46, 0.46, 0.48), 0.01)
	_dark = ToonMat.make(Color(0.10, 0.10, 0.11), 0.01)
	_pale = ToonMat.make(Color(0.80, 0.81, 0.83), 0.01)
	_red = ToonMat.make(Color(0.84, 0.10, 0.13), 0.01)
	_face = Basis.looking_at(Vector3(_way.x, 0, _way.y), Vector3.UP)     # -Z down the line, +X to the right of it
	var face := _face
	var still := Node3D.new()
	still.name = "Line"
	add_child(still)
	for side: float in [-R, R]:
		var s := 0.0
		while s < far:
			var e := minf(s + 6.0, far)
			var a := _spot(s, side) + Vector3.UP * (floor_y(s) + HANG)
			var c := _spot(e, side) + Vector3.UP * (floor_y(e) + HANG)
			still.add_child(_bar(a, c, 0.035, _dark))
			s = e
	for i in range(1, _knots.size() - 1):
		var s := _knots[i].x
		var foot := _spot(s)
		foot.y = Landscape.ground(foot.x, foot.z) - 0.6
		var head := floor_y(s) + HANG + 0.30
		still.add_child(Build.solid_cyl(0.20, head - foot.y, _grey, Vector3(foot.x, (head + foot.y) * 0.5, foot.z), Vector3.ZERO, "Mast%d" % i))
		var arm := Build.box(Vector3(R * 2.0 + 0.7, 0.16, 0.20), _grey, Vector3.ZERO, Vector3.ZERO, "Arm")
		arm.transform = Transform3D(face, Vector3(foot.x, head, foot.z))
		still.add_child(arm)
		for side: float in [-R, R]:
			var wheel := Build.cyl(0.17, 0.08, _dark, Vector3.ZERO, Vector3.ZERO, 12, "Roller")
			wheel.transform = Transform3D(face * Basis(Vector3.FORWARD, PI * 0.5), _spot(s, side) + Vector3.UP * (head - 0.20))
			still.add_child(wheel)
	Build.join(still)
	_station(true, face)
	_station(false, face * Basis(Vector3.UP, PI))
	for k in 2:
		_basket(k, face)
	for c: Array in CLOTHES:
		_garment(c[0], c[1])
	_snow = SnowAnswers.new()
	_snow.name = "Snow"
	add_child(_snow)
	add_to_group("snow_target")
	add_to_group("cable_lift")
	process_physics_priority = -5            # before the players: they are carried, then walk


static func _bar(a: Vector3, c: Vector3, r: float, mat: Material) -> MeshInstance3D:
	var m := Build.box(Vector3(r * 2.0, r * 2.0, a.distance_to(c)), mat, Vector3.ZERO, Vector3.ZERO, "Rope")
	m.transform = Transform3D(Basis.looking_at((c - a).normalized(), Vector3.UP), (a + c) * 0.5)
	return m


## Local: -Z out along the rope, the basket's near edge at z = 0, the deck behind it.
func _station(top: bool, face: Basis) -> void:
	var n := Node3D.new()
	n.name = "TopStation" if top else "FootStation"
	var mid := _spot(-FLOOR.y * 0.5 - 0.04 if top else far + FLOOR.y * 0.5 + 0.04)
	mid.y = _knots[0].y if top else _knots[-1].y
	n.transform = Transform3D(face, mid)
	add_child(n)
	var deep := DECK.y if top else 5.0
	n.add_child(Build.solid_box(Vector3(DECK.x, 0.16, deep), _grey, Vector3(0, -0.08, deep * 0.5), Vector3.ZERO, "Deck"))
	var gaps := Node3D.new()
	n.add_child(gaps)
	for k in int(DECK.x / 0.42):
		gaps.add_child(Build.box(Vector3(0.025, 0.006, deep), _dark, Vector3(-DECK.x * 0.5 + 0.42 * (k + 1), 0.003, deep * 0.5), Vector3.ZERO, "Gap"))
	var x := DECK.x * 0.5
	for p: Vector2 in [Vector2(-x + 0.1, 0.1), Vector2(x - 0.1, 0.1), Vector2(-x + 0.1, deep - 0.1), Vector2(x - 0.1, deep - 0.1)]:
		var up := 4.1 if top else 1.0
		if not top and p.y < 1.0:
			up = 0.0
		n.add_child(Build.solid_box(Vector3(0.18, up + 4.0, 0.18), _dark, Vector3(p.x, up * 0.5 - 2.0, p.y), Vector3.ZERO, "Post"))
	# the way up onto it: from the side, a ramp down to the ground (the house's side at the top, the road's at the foot)
	var w := n.transform
	var out := 1.0 if (w * Vector3(5, 0, 0)).x > (w * Vector3(-5, 0, 0)).x else -1.0
	var z0 := deep - 1.3
	var a := Vector3(out * x, -0.06, z0)
	var run := 3.0
	var c := a
	while run < 12.0:
		c = w * Vector3(out * (x + run), 0, z0)
		c.y = Landscape.ground(c.x, c.z) - 0.15
		c = w.affine_inverse() * c
		if a.y - c.y < run * 0.33:
			break
		run += 0.5
	var ramp := Build.solid_box(Vector3(2.2, 0.12, a.distance_to(c) + 0.1), _grey, Vector3.ZERO, Vector3.ZERO, "Ramp")
	ramp.transform = Transform3D(Basis.looking_at((c - a).normalized(), Vector3.UP), (a + c) * 0.5)
	n.add_child(ramp)
	# the wheel between the two ropes
	var post := Vector3(0, 0, -FLOOR.y * 0.5 - 0.04)
	n.add_child(Build.solid_cyl(0.18, HANG + 4.4, _dark, post + Vector3.UP * (HANG - 4.0) * 0.5, Vector3.ZERO, "WheelPost"))
	var wheel := Node3D.new()
	wheel.name = "Wheel"
	wheel.position = post + Vector3.UP * HANG
	n.add_child(wheel)
	var rim := TorusMesh.new()
	rim.inner_radius = R - 0.14
	rim.outer_radius = R + 0.02
	rim.rings = 32
	rim.ring_segments = 6
	wheel.add_child(Build.node(rim, _dark, Transform3D.IDENTITY, "Rim"))
	for k in 3:
		wheel.add_child(Build.box(Vector3(R * 1.9, 0.07, 0.12), _grey, Vector3.ZERO, Vector3(0, k * 60.0, 0), "Spoke"))
	_wheels.append(wheel)
	var squeal := NoiseLoop.new()
	squeal.kind = NoiseLoop.Kind.SQUEAL
	squeal.volume_db = -14.0
	squeal.max_distance = 160.0
	squeal.position = wheel.position
	n.add_child(squeal)
	_squeals.append(squeal)
	# the lever, the one red thing
	var lever := Node3D.new()
	lever.name = "Lever"
	lever.position = Vector3(0, 0.55, 0.75)
	n.add_child(Build.solid_box(Vector3(0.34, 0.55, 0.34), _dark, Vector3(0, 0.275, 0.75), Vector3.ZERO, "LeverBox"))
	lever.add_child(Build.box(Vector3(0.07, 0.75, 0.07), _red, Vector3(0, 0.36, 0), Vector3.ZERO, "Rod"))
	lever.add_child(Build.sphere(0.09, _red, Vector3(0, 0.76, 0), Vector3.ONE, "Knob"))
	n.add_child(lever)
	_arms.append(lever)
	n.add_child(_pull(Vector3(0.5, 1.1, 0.5), Vector3(0, 1.0, 0.75), "LeverZone", func(p): pull_lever(p), func() -> String:
		return "Pull the lever: go" if _rests() else "Pull the lever: stop"))
	n.add_child(_drift(Vector3(-out * 3.4, 0, 2.7)))
	if top:
		_hut(n, deep, x, out)
	gaps.reparent(n, false)
	Build.join(n, ["Wheel", "Lever", "Shutter"])


func _pull(size: Vector3, at: Vector3, nm: String, does: Callable, says: Callable) -> Area3D:
	var a := Build.interact_area(size, at, "Pull", does, nm)
	a.set_meta("prompt_fn", func(_p) -> String: return says.call())
	a.set_meta("held_prompt_fn", func(_p, _i) -> String: return says.call())
	a.set_meta("held_action", func(p, _i, _dt, first) -> void:
		if first:
			does.call(p))
	return a


## Snow blown onto the deck, a few steps from the baskets: snowballs for the way.
func _drift(at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = "Drift"
	n.position = at
	for p: Array in [[Vector3.ZERO, Vector3(0.72, 0.42, 0.85)], [Vector3(0.1, 0, 0.55), Vector3(0.5, 0.28, 0.5)], [Vector3(-0.1, 0, -0.6), Vector3(0.45, 0.2, 0.45)]]:
		n.add_child(Build.sphere(1.0, _pale, p[0], p[1], "Snow"))
	for k in 4:                       # balls somebody made and left
		n.add_child(Build.sphere(Snowball.R, _pale, Vector3(0.52 - 0.11 * (k % 2), 0.31 - 0.03 * k, -0.25 + 0.19 * k), Vector3.ONE, "Left"))
	var a := Build.interact_area(Vector3(1.4, 0.9, 1.9), Vector3(0, 0.3, 0), "", _make_ball, "DriftZone")
	a.set_meta("prompt_fn", func(p) -> String: return "Make a snowball" if p.held == null else "")
	n.add_child(a)
	return n


func _make_ball(p) -> void:
	for y in get_tree().get_nodes_in_group("snow_target"):
		if y is SnowYard:
			y.make_snowball(p)        # his list of balls in the air: the drivers they hit
			return


func _hut(n: Node3D, deep: float, x: float, out: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# planks: the back, the side away from the way in, and half of the other
	var walls := [[Vector3(-x, 0, deep), Vector3(x, 0, deep)], [Vector3(-out * x, 0, 1.6), Vector3(-out * x, 0, deep)], [Vector3(out * x, 0, 1.6), Vector3(out * x, 0, deep - 2.6)]]
	for w: Array in walls:
		var a: Vector3 = w[0]
		var c: Vector3 = w[1]
		var long := a.distance_to(c)
		var turn := atan2(-(c - a).z, (c - a).x)
		n.add_child(_wall(Vector3(long, 3.3, 0.06), (a + c) * 0.5 + Vector3.UP * 1.65, turn))
		var k := 0.14
		while k < long:
			if rng.randf() > 0.07:
				var high := 3.3 - rng.randf() * 0.35
				var board := Build.box(Vector3(0.26, high, 0.05), _grey if rng.randf() > 0.3 else _dark, a.lerp(c, k / long) + Vector3.UP * high * 0.5, Vector3(0, rad_to_deg(turn), rng.randf_range(-1.6, 1.6)), "Plank")
				n.add_child(board)
			k += 0.285
	n.add_child(Build.solid_box(Vector3(x * 2.0 + 0.9, 0.12, deep + 0.3), _dark, Vector3(0, 3.95, deep * 0.5 + 0.3), Vector3(-5, 0, 0), "Roof"))
	n.add_child(Build.box(Vector3(x * 2.0 + 0.6, 0.22, deep), _pale, Vector3(0, 4.12, deep * 0.5 + 0.35), Vector3(-5, 0, 1), "RoofSnow"))
	# a loose shutter on the house's side: it bangs in the wind
	_shutter = Node3D.new()
	_shutter.name = "Shutter"
	_shutter.position = Vector3(out * (x + 0.06), 1.9, 2.2)
	_shutter.add_child(Build.box(Vector3(0.05, 1.0, 0.8), _dark, Vector3(0, 0, 0.4), Vector3.ZERO, "Leaf"))
	n.add_child(_shutter)
	_bang = AudioStreamPlayer3D.new()
	_bang.unit_size = 16.0
	_bang.max_distance = 190.0
	_shutter.add_child(_bang)
	# junk
	n.add_child(Build.solid_box(Vector3(1.9, 0.75, 0.7), _dark, Vector3(-out * 2.9, 0.37, deep - 0.6), Vector3(0, 4, 0), "Bench"))
	n.add_child(Build.solid_cyl(0.30, 0.85, _grey, Vector3(out * 0.4, 0.43, deep - 0.55), Vector3.ZERO, "Drum"))
	n.add_child(Build.solid_box(Vector3(0.6, 0.5, 0.5), _grey, Vector3(-out * 3.5, 0.25, deep - 2.1), Vector3(0, 24, 0), "Box1"))
	n.add_child(Build.box(Vector3(0.16, 0.06, 2.6), _pale, Vector3(-out * 1.5, 0.5, deep - 0.85), Vector3(-28, 12, 0), "FallenPlank"))
	chest = NareshChest.new()
	chest.name = "NareshChest"
	add_child(chest)
	chest.transform = n.transform * Transform3D(Basis(Vector3.UP, PI - 0.5 * out), Vector3(-out * 1.9, 0.02, deep - 1.9))


func _wall(size: Vector3, at: Vector3, turn: float) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = "Wall"
	b.transform = Transform3D(Basis(Vector3.UP, turn), at)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	b.add_child(cs)
	return b


func _basket(k: int, face: Basis) -> void:
	var b := AnimatableBody3D.new()
	b.name = "Basket%d" % k
	b.sync_to_physics = false
	b.collision_layer = 8
	b.collision_mask = 0
	b.transform = Transform3D(face, _basket_at(k))
	add_child(b)
	var s := Node3D.new()                     # what is seen
	s.name = "Sway"
	s.position.y = HANG
	b.add_child(s)
	var x := FLOOR.x * 0.5
	var z := FLOOR.y * 0.5
	var parts := [[Vector3(FLOOR.x, 0.10, FLOOR.y), Vector3(0, -0.05, 0)], [Vector3(0.06, 0.92, FLOOR.y), Vector3(-x, 0.46, 0)], [Vector3(0.06, 0.92, FLOOR.y), Vector3(x, 0.46, 0)]]
	for p: Array in parts:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = p[0]
		cs.shape = sh
		cs.position = p[1]
		b.add_child(cs)
	s.add_child(Build.box(Vector3(FLOOR.x, 0.10, FLOOR.y), _grey, Vector3(0, -HANG - 0.05, 0), Vector3.ZERO, "Floor"))
	for side: float in [-x, x]:
		for h: float in [0.18, 0.52, 0.88]:
			s.add_child(Build.box(Vector3(0.05, 0.16, FLOOR.y), _grey, Vector3(side, h - HANG, 0), Vector3.ZERO, "Board"))
		for e: float in [-z + 0.05, z - 0.05]:
			s.add_child(Build.box(Vector3(0.07, 1.0, 0.07), _dark, Vector3(side, 0.5 - HANG, e), Vector3.ZERO, "Corner"))
			s.add_child(_bar(Vector3(side, 1.0 - HANG, e), Vector3(0, -0.12, 0), 0.02, _dark))
	s.add_child(Build.box(Vector3(0.16, 0.22, 0.5), _dark, Vector3.ZERO, Vector3.ZERO, "Clamp"))
	s.add_child(Build.box(Vector3(0.025, 1.0, 0.025), _pale, Vector3(0.5, 1.75 - HANG, -0.2), Vector3.ZERO, "Cord"))
	s.add_child(Build.box(Vector3(0.16, 0.05, 0.05), _pale, Vector3(0.5, 1.25 - HANG, -0.2), Vector3.ZERO, "Handle"))
	b.add_child(_pull(Vector3(0.34, 0.9, 0.34), Vector3(0.5, 1.5, -0.2), "CordZone", func(p): pull_cord(p), func() -> String:
		return "Pull the cord: go" if _rests() else "Pull the cord: stop"))
	# two arms over the outer rail: the bathtub hangs there, lengthwise
	var o := _outer(k)
	for e: float in [-0.95, 0.95]:
		s.add_child(_bar(Vector3(o * x, 0.98 - HANG, e), Vector3(o * 1.55, 1.24 - HANG, e), 0.03, _dark))
		s.add_child(_bar(Vector3(o * x, 0.60 - HANG, e), Vector3(o * 1.25, 1.15 - HANG, e), 0.02, _dark))
		s.add_child(_bar(Vector3(o * 1.47, 1.24 - HANG, e), Vector3(o * 1.47, 0.93 - HANG, e * 0.97), 0.014, _pale))
		s.add_child(Build.box(Vector3(0.05, 0.03, 0.10), _pale, Vector3(o * 1.47, 0.92 - HANG, e * 0.95), Vector3.ZERO, "Hook"))
	Build.join(s)
	var hook := _pull(Vector3(0.34, 0.45, 0.62), Vector3(o * 0.92, 1.0, -0.85), "HookZone", func(p): _hook(k, p), func() -> String:
		return "Let the bathtub go" if _tub_on(k) != null else ("Hang the bathtub on" if _tub_near(k) != null else ""))
	b.add_child(hook)
	baskets.append(b)
	_sways.append(s)


# --- the bathtub on its arm (2027-01-02) ---------------------------------------------------

func _outer(k: int) -> float:
	return -1.0 if k == 0 else 1.0


func _tub_on(k: int) -> Bathtub:
	for t: Bathtub in _hung:
		if _hung[t].k == k:
			return t
	return null


func _tub_place(k: int) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(_outer(k) * 1.47, 0.25, 0))


## One lying close enough to heave it over, at a station only: on the way the basket is too high.
func _tub_near(k: int) -> Bathtub:
	if absf(speed) > 0.1:
		return null
	for s in get_tree().get_nodes_in_group("sledge"):
		if s is Bathtub and not _hung.has(s) and not s.freeze and s.linear_velocity.length() < 2.0 and s.global_position.distance_to(baskets[k].global_transform * _tub_place(k).origin) < 4.5:
			return s
	return null


func _hook(k: int, _p = null) -> void:
	var t := _tub_on(k)
	if t != null:
		_unhook(t, true)
		return
	t = _tub_near(k)
	if t == null:
		return
	for who in [t.tower, t.pusher]:
		if who != null:
			t.let_go(who)
	t.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	t.freeze = true
	t.set_meta("on_lift", true)
	_hung[t] = {"k": k, "t": 0.0, "from": baskets[k].global_transform.affine_inverse() * t.global_transform}
	t.add_collision_exception_with(baskets[k])
	Sfx.play3d("creak", t.global_position, 2.0)
	print("[lift] the tub goes onto basket %d" % k)


## Off the hooks: it falls with the basket's own speed, and whoever sits in it with it.
func _unhook(t: Bathtub, heard: bool) -> void:
	var k: int = _hung[t].k
	var v: Vector3 = _hung[t].get("v", Vector3.ZERO)
	_hung.erase(t)
	_rest(t)
	t.remove_meta("on_lift")
	t.freeze = false
	t.grounded = false
	t.linear_velocity = v
	t.angular_velocity = Vector3.ZERO
	t._was = v
	t._late.clear()
	_swing_v[k] += 0.25
	_roll_v[k] += 0.5 * _outer(k)          # rid of the weight, the basket jumps
	var b := baskets[k]
	get_tree().create_timer(1.5, false, true).timeout.connect(func() -> void:
		if is_instance_valid(t) and not _hung.has(t):
			t.remove_collision_exception_with(b))
	if heard:
		Sfx.play3d("latch", t.global_position, 4.0)
		_echo("bell", t.global_position, -4.0)
	print("[lift] the tub is let go, %.1f m over the ground" % (t.global_position.y - Landscape.ground(t.global_position.x, t.global_position.z)))


## What its riders asked of it in the air is not saved up for the landing.
func _rest(t: Bathtub) -> void:
	t.pull = Vector3.ZERO
	t.steer = 0.0
	t.drag_n = 0.0
	t.tuck = 0.0
	t.face = NAN


func _carry_tubs(k: int, dt: float) -> void:
	for t in _hung.keys():
		if not is_instance_valid(t):
			_hung.erase(t)
			continue
		var h: Dictionary = _hung[t]
		if h.k != k:
			continue
		if not t.freeze or (h.has("at") and t.global_position.distance_to(h.at) > 1.0):      # somebody put it elsewhere
			_unhook(t, false)
			continue
		h.t += dt
		var u := smoothstep(0.0, 1.0, float(h.t) / 1.1)
		var from: Transform3D = h.from
		var at := from.orthonormalized().interpolate_with(_tub_place(k), u)
		at.origin.y += sin(u * PI) * 0.35
		if h.t >= 1.1 and h.t - dt < 1.1:
			Sfx.play3d("bell", t.global_position, 0.0, 0.1, 0.45)
			_roll_v[k] -= 0.35 * _outer(k)
		var was: Vector3 = h.get("at", t.global_position)
		t.global_transform = baskets[k].global_transform * at
		h.at = t.global_position
		h.v = (t.global_position - was) / dt
		_rest(t)


## Frozen stiff on the rope.
func _garment(what: String, q: float) -> void:
	var b := AnimatableBody3D.new()
	b.name = "Laundry_" + what
	b.sync_to_physics = false
	b.collision_layer = Carryable.LAYER
	b.collision_mask = 0
	add_child(b)
	var mat := _red if what == "johns" else (_pale if what == "shirt" else _dark)
	var s := Node3D.new()
	s.name = "Cloth"
	b.add_child(s)
	if what == "shirt":
		s.add_child(Build.box(Vector3(0.07, 0.72, 0.52), mat, Vector3(0, -0.50, 0), Vector3.ZERO, "Front"))
		for z: float in [-1.0, 1.0]:
			s.add_child(Build.box(Vector3(0.07, 0.17, 0.62), mat, Vector3(0, -0.26, z * 0.55), Vector3(z * 9.0, 0, 0), "Sleeve"))
	else:
		s.add_child(Build.box(Vector3(0.09, 0.26, 0.46), mat, Vector3(0, -0.24, 0), Vector3.ZERO, "Seat"))
		for z: float in [-1.0, 1.0]:
			s.add_child(Build.box(Vector3(0.09, 0.90, 0.19), mat, Vector3(0, -0.78, z * 0.17), Vector3(-z * 7.0, 0, 0), "Leg"))
	for z: float in [-0.16, 0.16]:
		s.add_child(Build.box(Vector3(0.04, 0.14, 0.03), _grey, Vector3(0, -0.06, z), Vector3.ZERO, "Peg"))
	Build.join(s)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.14, 1.1, 0.6)
	cs.shape = sh
	cs.position.y = -0.68
	b.add_child(cs)
	var d := {"what": what, "q": q, "body": b, "cloth": s, "a": 0.0, "v": 0.0, "t": 0.0}
	b.set_meta("on_headbutt", func(p): _knock(d, p))
	_clothes.append(d)
	_hang(d)


func _hang(d: Dictionary) -> void:
	var r := _on_rope(at_m + float(d["q"]))
	(d["body"] as Node3D).global_transform = Transform3D(Basis.looking_at(Vector3(_way.x, 0, _way.y), Vector3.UP) * Basis(Vector3.UP, -float(r[1])), r[0])


# --- working it --------------------------------------------------------------------------

func pull_lever(p = null) -> void:
	for a in _arms:
		var tw := create_tween()
		tw.tween_property(a, "rotation:x", -0.7, 0.12)
		tw.tween_property(a, "rotation:x", 0.0, 0.5)
	_go(_next(-_last_way) if _rests() else 0, p)


func pull_cord(p = null) -> void:
	_go(_next(_last_way) if _rests() else 0, p)


var _last_way := 1


## Stopped, or waiting at an end: a pull sends it off at once.
func _rests() -> bool:
	return going == 0 or halt > 0.0


func _next(way: int) -> int:
	if at_m < 0.5:
		return 1
	if at_m > far - 0.5:
		return -1
	return way


func _go(way: int, p) -> void:
	going = way
	halt = 0.0
	if way != 0:
		_last_way = way
	var at: Vector3 = (p as Node3D).global_position if p is Node3D else global_position
	Sfx.play3d("latch", at + Vector3.UP, 2.0)
	for w in _wheels:
		_echo("creak", w.global_position, 2.0)
	for k in 2:
		_swing_v[k] += 0.5
	print("[lift] %s, %.0f m down the line" % [["goes back", "stopped", "goes"][way + 1], at_m])


## A sound, and the far side of the valley gives it back.
func _echo(key: String, at: Vector3, db: float) -> void:
	Sfx.play3d(key, at, db, 0.05, 0.7)
	for k in 2:
		get_tree().create_timer(0.55 + 0.5 * k, false, true).timeout.connect(func():
			Sfx.play3d(key, at + Vector3(20.0 - 45.0 * k, -6, 24), db - 9.0 - 5.0 * k, 0.02, 0.66))


func _physics_process(dt: float) -> void:
	_clock += dt
	_drive(dt)
	for k in 2:
		_carry(k, _basket_xf(k), dt)
	_landed()
	_laundry(dt)
	_below(dt)
	_look()
	_noises(dt)


func _drive(dt: float) -> void:
	if halt > 0.0:
		halt -= dt
		if halt <= 0.0:
			going = -1 if at_m > far * 0.5 else 1
			_last_way = going
			for w in _wheels:
				_echo("creak", w.global_position, -2.0)
	var left := (far - at_m) if going > 0 else at_m
	var want := 0.0 if halt > 0.0 else going * minf(SPEED, 0.5 + sqrt(2.0 * 1.3 * maxf(left, 0.0)))
	var held := speed
	speed = move_toward(speed, want, (GAIN if speed * want >= 0.0 and absf(want) > absf(speed) else 3.2) * dt)
	at_m += speed * dt
	if halt <= 0.0 and going != 0 and (at_m >= far if going > 0 else at_m <= 0.0) or at_m < 0.0 or at_m > far:
		at_m = clampf(at_m, 0.0, far)
		speed = 0.0
		if Plant.on("lift_once"):
			going = 0
		elif going != 0:
			halt = HALT
		for w in _wheels:
			Sfx.play3d("hit_metal_heavy", w.global_position, 0.0, 0.05, 0.7)
	for k in 2:
		_hang_loose(k, (speed - held) * (1.0 if k == 0 else -1.0), absf(speed) * dt, dt)
	for w in _wheels:
		w.rotate_y((1.0 if w == _wheels[0] else 1.0) * speed * dt / R)


## A basket is a pendulum under its clamp: what speeds up or brakes leaves it behind, every mast's rollers give it a knock,
## the wind pushes, and whoever stands at one end tips it. -Z is down the line; `faster` m/s gained that way in this tick.
func _hang_loose(k: int, faster: float, moved: float, dt: float) -> void:
	var tip := Vector3.ZERO
	for p: PlayerRig in riders:
		if riders[p] == baskets[k]:
			tip += (baskets[k].global_transform.affine_inverse() * p.global_position).limit_length(1.5)
	if _tub_on(k) != null:
		tip.x += _outer(k)
	for i in range(1, _knots.size() - 1):
		var s := at_m if k == 0 else far - at_m
		if absf(s - _knots[i].x) <= moved * 0.5:
			_swing_v[k] += 0.16 * signf(_swing_v[k] + 0.001)
			_roll_v[k] += 0.10 * (1.0 if i % 2 == 0 else -1.0)
	var fast := absf(speed) / SPEED
	_swing_v[k] -= faster / HANG * cos(_swing[k])
	_swing_v[k] += (-9.8 / HANG * sin(_swing[k] - tip.z * 0.05) - 0.16 * _swing_v[k] + sin(_clock * 1.8 + k * 2.0) * 0.07 * fast) * dt
	_roll_v[k] += (-9.8 / HANG * sin(_roll[k] + tip.x * 0.05) - 0.35 * _roll_v[k] + sin(_clock * 1.3 + k) * 0.05 * (0.4 + fast)) * dt
	_swing[k] += _swing_v[k] * dt
	_roll[k] += _roll_v[k] * dt
	if absf(_swing[k]) > SWING:
		_swing[k] = signf(_swing[k]) * SWING
		_swing_v[k] = 0.0
	if absf(_roll[k]) > ROLL:
		_roll[k] = signf(_roll[k]) * ROLL
		_roll_v[k] = 0.0


func _inside(b: Node3D, at: Vector3, spare := 0.0) -> bool:
	var l := b.global_transform.affine_inverse() * at
	return absf(l.x) < FLOOR.x * 0.5 + spare and absf(l.z) < FLOOR.y * 0.5 + spare and l.y > -0.25 and l.y < 2.3


func _carry(k: int, to: Transform3D, dt: float) -> void:
	var b := baskets[k]
	var by := to * b.global_transform.affine_inverse()          # how this tick moves whatever is in it
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		var on: bool = p.seat == null and p.inside == null and _inside(b, p.global_position)
		if on and not riders.has(p):
			riders[p] = b
			if p.platform_floor_layers != 0:
				p.set_meta("lift_floors", p.platform_floor_layers)
			p.platform_floor_layers = 0          # carried here, not by the physics as well
			_swing_v[k] += 0.12
			Sfx.play3d("creak", to.origin, -8.0, 0.1, 1.2)
		elif not on and riders.get(p) == b:
			riders.erase(p)
			_feet.erase(p)
			_swing_v[k] -= 0.15
			_off[p] = [p.global_position.y, 0.0]
			if p.seat == null:
				p.nudge((by * p.global_position - p.global_position) / dt * 0.8)
		if riders.get(p) == b:
			# standing still, the feet stay where they are on the floor, however it tilts
			var at := b.global_transform.affine_inverse() * p.global_position
			var stood: Vector3 = _feet.get(p, Vector3.INF)
			if stood.distance_to(at) < 0.6 and p._plan_vel.length() < 0.05 and p._shove.length() < 0.05 and p.knocked_t <= 0.0 and p.velocity.y < 0.5 and not Plant.on("feet_slip"):
				at = stood
			_feet[p] = at
			p.global_position = to * at
			if p.held is Snowball:           # thrown over the side it does not burst on the basket's own boards
				p.held.add_collision_exception_with(b)
			# the head goes a little with the floor
			var lean := b.global_basis.x * b.rotation.x + b.global_basis.z * b.rotation.z
			p.cam_roll = lerpf(p.cam_roll, lean.dot(Basis(Vector3.UP, p.yaw).z) * 0.5, 0.5)
	_goods(b, by, to, dt)
	if Plant.on("lift_level"):           # as it was: only the picture swings, the floor stays level
		_sways[k].transform = Transform3D(_face.inverse() * to.basis, Vector3.UP * HANG)
		to = Transform3D(_face, _basket_at(k))
	b.global_transform = to
	_carry_tubs(k, dt)


## What lies in a basket stays where it lies in it until somebody takes it.
func _goods(b: Node3D, by: Transform3D, to: Transform3D, dt: float) -> void:
	for it: Carryable in get_tree().get_nodes_in_group("carryable"):
		if it.global_position.distance_squared_to(b.global_position) > 16.0:
			continue
		if _loads.has(it):
			if _loads[it][0] != b:
				continue
			if not it.holders.is_empty() or not it.freeze or it.stowed_in != null:
				var from: Vector3 = b.global_transform * (_loads[it][1] as Vector3)
				_loads.erase(it)
				_still.erase(it)
				_wade(it, false)
				_come_down(b, from)
			else:
				it.global_transform = to * (b.global_transform.affine_inverse() * it.global_transform).orthonormalized()
				if it is NareshChest:
					_aside(to, it, dt)
				elif it is Snowball:
					it._life = Snowball.MELT_S      # out in the cold it keeps
			continue
		if not it.holders.is_empty() or it.freeze or it.stowed_in != null or not _inside(b, it.global_position, -0.05):
			_still.erase(it)
			continue
		if it is Snowball and it._thrown:
			var who = it._thrower
			if who is PlayerRig and riders.get(who) == b and not it.has_meta("aimed"):
				it.set_meta("aimed", true)
				b.collision_layer = 0        # aimed past the boards, at what is behind them
				it.linear_velocity = it._aim(who, -who.head.global_basis.z, it.throw_speed())
				b.collision_layer = 8
			continue
		if it is Snowball:
			it.remove_collision_exception_with(b)
		it.global_transform = by * it.global_transform
		_still[it] = float(_still.get(it, 0.0)) + dt
		# a snowball sticks where it touches down; anything else gets a moment to settle
		var down: bool = it.get_contact_count() > 0 or it.sleeping
		if (_still[it] > 0.35 and (down or _still[it] > 1.5)) or (it is Snowball and down and _still[it] > 0.05 and not Plant.on("ball_rolls_off")):
			it.freeze = true
			_loads[it] = [b, b.global_transform.affine_inverse() * it.global_position]
			_wade(it, true)


## A heap of snowballs is no wall: people walk through it to get in and out.
func _wade(it: Carryable, through: bool) -> void:
	if not it is Snowball:
		return
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		if through:
			it.add_collision_exception_with(p)
			p.add_collision_exception_with(it)
		else:
			p.remove_collision_exception_with(it)
			if not p in it.holders and it._thrower != p:
				it.remove_collision_exception_with(p)


## Something was taken out of a heap: what lay on it comes down.
func _come_down(b: Node3D, from: Vector3) -> void:
	for it: Carryable in _loads.keys():
		if _loads[it][0] == b and it is Snowball and it.global_position.y > from.y + 0.03 and it.global_position.distance_to(from) < 0.6:
			_loads.erase(it)
			_still.erase(it)
			it.freeze = false


## The chest in the middle left no way past it: it slides along the floor to the side, lengthwise.
func _aside(frame: Transform3D, it: Node3D, dt: float) -> void:
	var l := frame.affine_inverse() * it.global_transform
	if absf(l.origin.x + 0.55) < 0.005:
		return
	l.origin.x = move_toward(l.origin.x, -0.55, dt * 1.1)
	l.origin.z = move_toward(l.origin.z, clampf(l.origin.z, -0.85, 0.85), dt * 1.1)
	l.basis = Basis(l.basis.get_rotation_quaternion().slerp(Quaternion(Vector3.UP, PI * 0.5), clampf(dt * 7.0, 0.0, 1.0)))
	if absf(l.origin.x + 0.55) < 0.005:
		l.basis = Basis(Vector3.UP, PI * 0.5)
		Sfx.play3d("hit_wood_heavy", it.global_position, -4.0, 0.08, 0.8)
	it.global_transform = frame * l


## Off on the way down: soft, deep snow, and your shape in it for good.
func _landed() -> void:
	for p: PlayerRig in _off.keys():
		_off[p][1] += get_physics_process_delta_time()
		if riders.has(p):
			_off.erase(p)
		elif p.seat != null:
			p.platform_floor_layers = p.get_meta("lift_floors")
			_off.erase(p)
		elif p.is_on_floor() and _off[p][1] > 0.2:
			var fell: float = _off[p][0] - p.global_position.y
			_off.erase(p)
			p.platform_floor_layers = p.get_meta("lift_floors")
			if fell > 1.4 and absf(p.global_position.y - Landscape.ground(p.global_position.x, p.global_position.z)) < 0.5:
				jumped += 1
				p._plan_vel = Vector2.ZERO
				p.cam_roll += 0.12
				_snow._hole(p)
				_snow._snow_on(p, 1.0)
				PlayerRig._dust_puff(p.global_position + Vector3.UP * 0.3, 6.0)
				Sfx.play3d("hit_soft", p.global_position, 4.0, 0.1, 0.7)


# --- the laundry ------------------------------------------------------------------------------

func _laundry(dt: float) -> void:
	for d in _clothes:
		_hang(d)
		d["t"] = maxf(0.0, float(d["t"]) - dt)
		d["v"] += (-30.0 * d["a"] - 1.1 * d["v"]) * dt + sin(_clock * 2.3 + float(d["q"])) * 0.004
		d["a"] += d["v"] * dt
		(d["cloth"] as Node3D).rotation.x = d["a"]
		if absf(speed) < 0.5 or float(d["t"]) > 0.0:
			continue
		var at: Vector3 = (d["body"] as Node3D).global_position + Vector3.DOWN * 0.9
		for p: PlayerRig in get_tree().get_nodes_in_group("player"):
			if p.seat == null and not riders.has(p) and p.head.global_position.distance_to(at) < 0.75:
				_knock(d, null)
				p.nudge(Vector3(_way.x, 0, _way.y) * signf(speed) * 2.5)
				p.jolt()
				p.think("Knocked down by %s." % {"shirt": "a shirt", "trousers": "a pair of trousers", "johns": "long johns"}[d["what"]], 3.0)


## Frozen: it knocks like wood and swings.
func _knock(d: Dictionary, p) -> void:
	knocks += 1
	d["t"] = 2.0
	d["v"] += 5.0
	var at: Vector3 = (d["body"] as Node3D).global_position + Vector3.DOWN * 0.6
	Sfx.play3d("hit_wood", at, 3.0, 0.1, 1.15)
	get_tree().create_timer(0.35, false, true).timeout.connect(func(): Sfx.play3d("hit_wood", at, -8.0, 0.05, 1.3))
	if p is PlayerRig:
		p.think(["Hard as a board.", "Who hangs washing on a lift?", "Somebody is missing these."].pick_random(), 2.5)


func snowball_hit(at: Vector3) -> void:
	for d in _clothes:
		if ((d["body"] as Node3D).global_position + Vector3.DOWN * 0.65).distance_to(at) < 1.0:
			_knock(d, null)


# --- who sees it from below ---------------------------------------------------------------------

const UP_THERE := ["Is that... washing?", "Trousers! There are trousers in the sky!", "Whoa! Look up!", "That old thing still runs?!"]
const PERSON := ["There's somebody up there!", "Hey! Are you out of your mind?!", "Hold on tight up there!", "Is that thing safe?!"]
const TUB := ["A bathtub. Flying. Right.", "Is that a BATHTUB up there?!", "Somebody's bath just went over us!"]
const LATER := ["I saw a pair of trousers fly today.", "My wife won't believe me. Flying trousers.", "You didn't lose any trousers, did you?"]


func _below(dt: float) -> void:
	for c in _seen.keys():
		if not is_instance_valid(c):
			_seen.erase(c)
			continue
		_seen[c] += dt
		if _seen[c] > 30.0 and not _told.has(c) and c.visible and CarBubble.near(c) and CarBubble.read(c) == "" \
				and CarBubble.say(c, LATER[_told.size() % LATER.size()], 4.0) != null:
			_told[c] = true
	if absf(speed) < 1.0:
		return
	var things := [baskets[0], baskets[1]]
	for d in _clothes:
		things.append(d["body"])
	for c: TrafficCar in get_tree().get_nodes_in_group("traffic_car"):
		if _seen.has(c) or not c.active or not c.visible:
			continue
		for t: Node3D in things:
			var to := t.global_position - c._pos
			if to.y > 2.0 and to.y < 14.0 and Vector2(to.x, to.z).length() < 16.0:
				_seen[c] = 0.0
				startled += 1
				var full: bool = t in riders.values()
				c.honk()
				var said: Array = TUB if t in baskets and _tub_on(baskets.find(t)) != null else (PERSON if full else UP_THERE)
				CarBubble.say(c, said[startled % said.size()], 4.0)
				break
	if _said_van:
		return
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		if p.seat == null or p.vehicle == null:
			continue
		for d in _clothes:
			var to: Vector3 = (d["body"] as Node3D).global_position - p.global_position
			if Vector2(to.x, to.z).length() < 20.0 and to.y < 14.0 and not _said_van:
				_said_van = true
				p.think("Did a pair of trousers just fly over us?", 4.0)


# --- the chest, the noises -----------------------------------------------------------------------

func _look() -> void:
	if _found or not is_instance_valid(chest):
		return
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		if p.current_target == chest or p.held == chest:
			_found = true
			p.think("Locked. No keyhole. Maybe someone can open it.", 5.0)
			Sfx.play3d("hit_wood_heavy", chest.global_position, -6.0, 0.05, 0.7)


func _noises(dt: float) -> void:
	for q in _squeals:
		q.target = clampf(absf(speed) / SPEED, 0.0, 1.0) * 0.5
	_creak_t -= dt * absf(speed) / SPEED
	if _creak_t <= 0.0:
		_creak_t = randf_range(2.2, 5.0)
		if absf(speed) > 1.0:
			for b in baskets:
				Sfx.play3d("creak", b.global_position + Vector3.UP * 2.5, -6.0, 0.15, 0.9)
	_bang_t -= dt
	# the shutter: swings open in the wind, then slams
	var open := clampf(_bang_t / 0.25, 0.0, 1.0) if _bang_t < 0.25 else minf(1.0, _bang_t)
	_shutter.rotation.y = open * (0.55 + 0.2 * sin(_clock * 2.9))
	if _bang_t <= 0.0:
		_bang_t = [0.7, 2.6, 5.5, 8.0].pick_random() * randf_range(0.8, 1.2)
		if not Sfx.muted:
			_bang.stream = Sfx._pick("hit_wood_heavy")
			_bang.pitch_scale = randf_range(0.75, 0.9)
			_bang.play()
