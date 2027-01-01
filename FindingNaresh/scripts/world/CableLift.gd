class_name CableLift
extends Node3D

## The old goods lift from P2's mountain down over P1's road (2027-01-01, first rough version). Two open baskets on one
## rope: one comes up while the other goes down. Levers at both ends and a cord in each basket: pulled at rest it goes,
## pulled on the way the lever turns it round and the cord stops it. The baskets are moved here, along the rope, and whoever
## stands in one is carried with it; they walk, look, throw and step off as anywhere.
## Where it runs: Mountain.LIFT. All heights come from Landscape.ground, and the rope is lifted until it clears road and land.

const R := 1.9                     ## m: half the way between the two ropes, the wheels' radius
const HANG := 2.75                 ## m from the rope down to a basket's floor
const SPEED := 8.0                 ## m/s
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
var baskets: Array[AnimatableBody3D] = []
var chest: NareshChest
var riders := {}                   ## PlayerRig -> basket
var jumped := 0                    ## how many shapes lie in the snow (tests)
var knocks := 0                    ## how often the laundry was hit (tests)
var startled := 0                  ## drivers who said something (tests)

var _from := Vector2.ZERO
var _way := Vector2.ZERO
var _knots: Array[Vector2] = []    ## m along, height of a basket's floor: the two ends and the masts
var _sways: Array[Node3D] = []
var _swing := [0.0, 0.0]
var _swing_v := [0.0, 0.0]
var _clothes: Array[Dictionary] = []
var _wheels: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _loads := {}                   ## Carryable -> [basket, place in it]
var _still := {}                   ## Carryable -> s it has lain in there
var _off := {}                     ## PlayerRig -> [height they left a basket at, s since]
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


func deck_point(top: bool) -> Vector3:
	var p := _spot(-3.6 if top else far + 3.6)
	p.y = _knots[0].y if top else _knots[-1].y
	return p


func speed_of(k: int) -> Vector3:
	return (_basket_at(k) - baskets[k].global_position) * 60.0 if not baskets.is_empty() else Vector3.ZERO


# --- building it ------------------------------------------------------------------------

func _make() -> void:
	_plan()
	_grey = ToonMat.make(Color(0.46, 0.46, 0.48), 0.01)
	_dark = ToonMat.make(Color(0.10, 0.10, 0.11), 0.01)
	_pale = ToonMat.make(Color(0.80, 0.81, 0.83), 0.01)
	_red = ToonMat.make(Color(0.84, 0.10, 0.13), 0.01)
	var face := Basis.looking_at(Vector3(_way.x, 0, _way.y), Vector3.UP)     # -Z down the line, +X to the right of it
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
		return "Pull the lever" if going == 0 else "Pull the lever: turn it round"))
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
	var s := Node3D.new()                     # what sways; the solid part stays level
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
	Build.join(s)
	b.add_child(_pull(Vector3(0.34, 0.9, 0.34), Vector3(0.5, 1.5, -0.2), "CordZone", func(p): pull_cord(p), func() -> String:
		return "Pull the cord: go" if going == 0 else "Pull the cord: stop"))
	baskets.append(b)
	_sways.append(s)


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
	_go(_next() if going == 0 else -going, p)


func pull_cord(p = null) -> void:
	_go(_next() if going == 0 else 0, p)


var _last_way := 1


func _next() -> int:
	if at_m < 0.5:
		return 1
	if at_m > far - 0.5:
		return -1
	return _last_way


func _go(way: int, p) -> void:
	going = way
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
	var was := [baskets[0].global_position, baskets[1].global_position]
	_drive(dt)
	for k in 2:
		_carry(k, was[k], _basket_at(k), dt)
	_landed()
	_laundry(dt)
	_below(dt)
	_look()
	_noises(dt)


func _drive(dt: float) -> void:
	var left := (far - at_m) if going > 0 else at_m
	var want := going * minf(SPEED, 0.5 + sqrt(2.0 * 1.3 * maxf(left, 0.0)))
	var held := speed
	speed = move_toward(speed, want, (GAIN if speed * want >= 0.0 and absf(want) > absf(speed) else 3.2) * dt)
	at_m += speed * dt
	if going != 0 and (at_m >= far if going > 0 else at_m <= 0.0) or at_m < 0.0 or at_m > far:
		at_m = clampf(at_m, 0.0, far)
		speed = 0.0
		going = 0
		for w in _wheels:
			Sfx.play3d("hit_metal_heavy", w.global_position, 0.0, 0.05, 0.7)
	for k in 2:
		_swing_v[k] += (speed - held) * -0.05 + (-3.5 * _swing[k] - 0.5 * _swing_v[k]) * dt + sin(_clock * 1.7 + k * 2.0) * 0.0006 * absf(speed)
		_swing[k] = clampf(_swing[k] + _swing_v[k] * dt, -0.09, 0.09)
		_sways[k].rotation = Vector3(_swing[k] * (1.0 if k == 0 else -1.0), 0, sin(_clock * 1.1 + k) * 0.012)
	for w in _wheels:
		w.rotate_y((1.0 if w == _wheels[0] else 1.0) * speed * dt / R)


func _inside(b: Node3D, at: Vector3, spare := 0.0) -> bool:
	var l := b.global_transform.affine_inverse() * at
	return absf(l.x) < FLOOR.x * 0.5 + spare and absf(l.z) < FLOOR.y * 0.5 + spare and l.y > -0.25 and l.y < 2.3


func _carry(k: int, was: Vector3, to: Vector3, dt: float) -> void:
	var b := baskets[k]
	var by := to - was
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		var on: bool = p.seat == null and p.inside == null and _inside(b, p.global_position)
		if on and not riders.has(p):
			riders[p] = b
			if p.platform_floor_layers != 0:
				p.set_meta("lift_floors", p.platform_floor_layers)
			p.platform_floor_layers = 0          # carried here, not by the physics as well
			_swing_v[k] += 0.12
			Sfx.play3d("creak", to, -8.0, 0.1, 1.2)
		elif not on and riders.get(p) == b:
			riders.erase(p)
			_swing_v[k] -= 0.15
			_off[p] = [p.global_position.y, 0.0]
			if p.seat == null:
				p.nudge(by / dt * 0.8)
		if riders.get(p) == b:
			p.global_position += by
	_goods(b, by, dt)
	b.global_position = to


## What lies in a basket stays where it lies in it until somebody takes it.
func _goods(b: Node3D, by: Vector3, dt: float) -> void:
	for it: Carryable in get_tree().get_nodes_in_group("carryable"):
		if it.global_position.distance_squared_to(b.global_position) > 16.0:
			continue
		if _loads.has(it):
			if _loads[it][0] != b:
				continue
			if not it.holders.is_empty() or not it.freeze or it.stowed_in != null:
				_loads.erase(it)
				_still.erase(it)
			else:
				it.global_position += by
				if it is NareshChest:
					_aside(b, it, by, dt)
			continue
		if not it.holders.is_empty() or it.freeze or it.stowed_in != null or not _inside(b, it.global_position, -0.05):
			_still.erase(it)
			continue
		it.global_position += by
		_still[it] = float(_still.get(it, 0.0)) + dt
		if _still[it] > 0.35 and (it.get_contact_count() > 0 or it.sleeping or _still[it] > 1.5):
			it.freeze = true
			_loads[it] = [b, 0]


## The chest in the middle left no way past it: it slides along the floor to the side, lengthwise.
func _aside(b: Node3D, it: Node3D, by: Vector3, dt: float) -> void:
	var frame := Transform3D(b.global_basis, b.global_position + by)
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
				CarBubble.say(c, (PERSON if full else UP_THERE)[startled % 4], 4.0)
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
			p.think("An N on the lid. Shut, and no keyhole. Maybe I should check abandoned places on the way to Naresh.", 8.0)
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
