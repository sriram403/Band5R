class_name SnowYard
extends Node3D

## What P2 does until P1 comes (list 12): snowballs. By the front door lies the snow shovelled off the drive, and two
## old pans and a bell hang from the washing line across from it. At the foot of the drive, behind a low garden wall
## above the lane, lies a second heap: there you throw at what drives by. Every driver answers in his own character,
## drives on with the snow on his car, and tells it to P1 if they meet. A slate by the wall keeps the count in chalk:
## Naresh's old row (N), and yours under it.
## The van arriving ends it: a line is drawn under the row. Hit the van itself and it gets its own drawing.
## Child of HouseInterior "P2Home" and in its frame: the front is +Z, the lane 46 m down that way.
## Reused: Snowball, LookoutRelay.make_snowball, RoadTalk / RoadWords ("snowball", "snowed").

const FOOT := 74.0                 ## m the drive is longer since the house stands on the mountain
const HEAPS := [Vector2(-3.7, 9.6), Vector2(-7.3, 32.9 + FOOT)]
const LINE := [Vector2(-10.5, 14.0), Vector2(-6.0, 17.5)]      ## the washing line's two posts
const LINE_Y := 0.5
const WALL_Z := 34.4 + FOOT
const WALL_X := Vector2(-9.4, -4.4)
const SLATE := Vector2(-10.4, 33.0 + FOOT)
const NARESH := 14                ## what he once got
const ROOM := 50                  ## strokes that fit under it
const GROW := 0.35                ## m round a car that still counts: a snowball is quick, and so is the car
const COUNTS := 75.0              ## m from the wall
const DRIVE := Rect2(-3.5, 3.0, 7.0, 38.0 + FOOT)      ## the drive in the house's frame, short of the lane (its middle is 45 m out)
const NEAR := 60.0                ## m from the house: standing still there is arriving too
const STANDS := 2.0               ## s
const SPLATS := 3                 ## on one car at most
const SPLAT_S := 420.0            ## s they last in this cold
const HEAP := Vector2(1.45, 1.15)  ## half its length and width
const HEAP_H := 0.72
const FRONT := Vector2(0.55, -0.83) ## the side of a heap one comes to, from the house
const BALLS := 4                  ## somebody rolled these and left them lying
const TELLS := 28.0               ## m from the van

var count := 0
var ready_balls := [BALLS, BALLS]   ## still lying on each heap
var _heaps: Array[Dictionary] = [] ## node, mesh, balls, scoops, k
var closed := false               ## P1 has come: the row is finished
var van_hit := false
var told := false                 ## P1 has heard about the record
var pans: Array[Dictionary] = []  ## pivot, body, r, key, pitch, swing (s since it was hit, < 0 at rest), push
var _flying: Array[Snowball] = []
var _slowed := {}                 ## car -> [s left, m/s]
var _snowed := {}                 ## car hit from here -> who threw, null once it has told the van
var _stood := 0.0                 ## s the van has stood near
var _chalk: MultiMesh
var _under: Node3D
var _strike: Node3D
var _drawing: Node3D
var _t := 0.0


static func build(house: Node3D) -> SnowYard:
	var y := SnowYard.new()
	y.name = "SnowYard"
	for k in HEAPS.size():
		y._heap(house, HEAPS[k], k)
	y._washing_line(house)
	y._wall(house)
	y._slate(house)
	house.add_child(y)
	return y


func _ready() -> void:
	add_to_group("snow_target")
	_show()


## A spot on the ground there, in the house's frame.
static func _at(house: Node3D, p: Vector2, up := 0.0) -> Vector3:
	var w := house.transform * Vector3(p.x, 0, p.y)
	return Vector3(p.x, Landscape.ground(w.x, w.z) - house.position.y + up, p.y)


# --- what stands there ---------------------------------------------------------

## Loose snow off the shovel, and it looks it (the user, 2027-01-02): lumpy, clods rolled off it, hollows where hands dug
## in with the fingers' grooves, and a few balls lying ready. Every ball made leaves one more hollow.
func _heap(house: Node3D, at: Vector2, k: int) -> void:
	var snow := ToonMat.make(Color(0.93, 0.95, 0.98), 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + k
	var n := Node3D.new()
	n.name = "SnowHeap%d" % k
	n.position = _at(house, at)
	n.rotation.y = 0.5 * k
	add_child(n)
	var body := StaticBody3D.new()
	body.name = "Core"
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.1, 0.9, 0.8)
	cs.shape = box
	cs.position.y = -0.05
	body.add_child(cs)
	n.add_child(body)
	# the ground under it, in the heap's own frame
	var lie := func(x: float, z: float) -> float:
		var w: Vector3 = house.transform * (n.transform * Vector3(x, 0, z))
		return Landscape.ground(w.x, w.z) - house.position.y - n.position.y
	var mi := MeshInstance3D.new()
	mi.name = "Loose"
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mi.material_override = m
	n.add_child(mi)
	var side := Vector2(-FRONT.y, FRONT.x)
	var heap := {"node": n, "mesh": mi, "k": k, "lie": lie, "balls": [], "scoops": [[FRONT * 0.52 + side * 0.34, FRONT], [FRONT * 0.40 - side * 0.42, (FRONT - side * 0.5).normalized()], [side * 0.72 - FRONT * 0.1, side]]}
	_heaps.append(heap)
	_model(heap)
	var clods := Node3D.new()
	n.add_child(clods)
	for j in 16:
		var a := rng.randf_range(0.0, TAU)
		var out := rng.randf_range(0.78, 1.12)
		var p := Vector2(cos(a) * HEAP.x, sin(a) * HEAP.y) * out
		var r := rng.randf_range(0.02, 0.06)
		clods.add_child(Build.sphere(r, snow, Vector3(p.x, _high(heap, p) + lie.call(p.x, p.y) + r * 0.45, p.y), Vector3(1.2, 0.85, 1.0), "Clod"))
	Build.join(clods)
	# three and one on top, on the near foot of the heap
	var mid := FRONT * 0.86
	for j in BALLS:
		var p := mid + (Vector2.from_angle(TAU * j / 3.0 + 0.4) * 0.108 if j < 3 else Vector2.ZERO)
		var y: float = _high(heap, mid) + lie.call(mid.x, mid.y) + (Snowball.R * 0.8 if j < 3 else Snowball.R * 2.25)
		var ball := Build.sphere(Snowball.R, ToonMat.make(Color(0.94, 0.96, 0.99), 0.01), Vector3(p.x, y, p.y), Vector3.ONE, "ReadyBall%d" % j)
		n.add_child(ball)
		heap["balls"].append(ball)
	var area := Build.interact_area(Vector3(2.5, 1.1, 2.2), Vector3(0, 0.35, 0), "", func(p) -> void: _take(k, p), "SnowArea")
	area.set_meta("tag_name", "snow")
	area.set_meta("prompt_fn", func(p) -> String:
		return "" if p.held != null else "Take a snowball" if ready_balls[k] > 0 else "Make a snowball")
	n.add_child(area)


## How high the loose snow lies over the ground at `p` of the heap.
static func _high(heap: Dictionary, p: Vector2) -> float:
	var d := Vector2(p.x / HEAP.x, p.y / HEAP.y).length()
	var k: int = heap["k"]
	var lumps := 0.13 * sin(p.x * 5.1 + k) * cos(p.y * 6.3 - k) + 0.08 * sin(p.x * 11.0 + p.y * 8.0 + k * 2.0) + 0.05 * sin(p.y * 17.0 - p.x * 9.0)
	var h := HEAP_H * (1.0 - smoothstep(0.0, 1.0, d)) * (1.0 + lumps) + 0.05 * (1.0 - smoothstep(0.8, 1.0, d))
	for s: Array in heap["scoops"]:
		var q: Vector2 = p - s[0]
		var along := q.dot(s[1])
		var across := q.dot((s[1] as Vector2).orthogonal())
		var hollow := maxf(0.0, 1.0 - Vector2(along / 0.27, across / 0.20).length_squared())
		h -= hollow * 0.18
	return maxf(h, 0.0)


func _model(heap: Dictionary) -> void:
	const NX := 46
	const NZ := 38
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in NZ + 1:
		for i in NX + 1:
			var p := Vector2((i * 2.0 / NX - 1.0) * HEAP.x, (j * 2.0 / NZ - 1.0) * HEAP.y)
			var dug := 0.0
			for s: Array in heap["scoops"]:
				dug = maxf(dug, 1.0 - p.distance_to(s[0]) / 0.25)
			st.set_color(Color(0.93, 0.95, 0.98).lerp(Color(0.66, 0.70, 0.78), clampf(dug * 1.4, 0.0, 0.8)))
			var h := _high(heap, p)
			st.add_vertex(Vector3(p.x, float(heap["lie"].call(p.x, p.y)) + h - 0.05 * (1.0 - smoothstep(0.0, 0.12, h)), p.y))
	for j in NZ:
		for i in NX:
			var a := j * (NX + 1) + i
			for v: int in [a, a + 1, a + NX + 1, a + 1, a + NX + 2, a + NX + 1]:
				st.add_index(v)
	st.generate_normals()
	(heap["mesh"] as MeshInstance3D).mesh = st.commit()
	# four fingers went down each hollow
	var old := (heap["node"] as Node3D).get_node_or_null("Fingers")
	if old != null:
		old.free()
	var marks := Node3D.new()
	marks.name = "Fingers"
	(heap["node"] as Node3D).add_child(marks)
	var shade := ToonMat.make(Color(0.56, 0.61, 0.72), 0.0)
	for s: Array in heap["scoops"]:
		var way: Vector2 = s[1]
		for j in 4:
			var mid: Vector2 = s[0] + way.orthogonal() * (j - 1.5) * 0.055 - way * (0.05 + 0.02 * (j % 3))
			var ends: Array = []
			for e: float in [-0.08, 0.08]:
				var p := mid + way * e
				ends.append(Vector3(p.x, float(heap["lie"].call(p.x, p.y)) + _high(heap, p), p.y))
			var f := Build.sphere(0.5, shade, Vector3.ZERO, Vector3.ONE, "Finger")
			f.transform = Transform3D(Basis.looking_at(((ends[1] as Vector3) - ends[0]).normalized(), Vector3.UP).scaled_local(Vector3(0.026, 0.016, 0.19)), ((ends[0] as Vector3) + ends[1]) * 0.5)
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			marks.add_child(f)
	Build.join(marks)


func _take(k: int, p) -> void:
	if p.held != null:
		return
	make_snowball(p)
	if not p.held is Snowball:
		return
	if ready_balls[k] > 0:
		ready_balls[k] -= 1
		_show_balls(k)
		return
	# a handful out of the side one stands at
	var heap := _heaps[k]
	var to: Vector3 = (heap["node"] as Node3D).to_local(p.global_position)
	var d := Vector2(to.x, to.z).normalized().rotated(randf_range(-0.5, 0.5))
	var scoops: Array = heap["scoops"]
	if scoops.size() > 8:
		scoops.remove_at(3)                  # the snow slides together again
	scoops.append([d * randf_range(0.35, 0.6), d])
	_model(heap)


func _show_balls(k: int) -> void:
	for j in BALLS:
		(_heaps[k]["balls"][j] as Node3D).visible = j < ready_balls[k]


func make_snowball(p) -> void:
	var relay := get_tree().get_first_node_in_group("lookout_relay") as LookoutRelay
	if relay == null or p.held != null:
		return
	relay.make_snowball(p)
	if p.held is Snowball:
		_flying.append(p.held)


## A hub cap, a frying pan and the small red bell, each with its own note.
func _washing_line(house: Node3D) -> void:
	var a := Vector3(LINE[0].x, LINE_Y, LINE[0].y)
	var b := Vector3(LINE[1].x, LINE_Y, LINE[1].y)
	var wood := ToonMat.make(Color(0.34, 0.34, 0.37))
	var steel := ToonMat.make(Color(0.62, 0.63, 0.66))
	var dark := ToonMat.make(Color(0.16, 0.16, 0.18))
	var red := ToonMat.make(Color(0.80, 0.07, 0.06))
	var posts := Node3D.new()
	posts.name = "WashingLine"
	add_child(posts)
	for e: Vector2 in LINE:
		var foot := _at(house, e, -0.4)
		var h := LINE_Y + 0.12 - foot.y
		posts.add_child(Build.solid_cyl(0.06, h, wood, foot + Vector3.UP * h * 0.5, Vector3.ZERO, "Post"))
	var rope := Build.cyl(0.012, a.distance_to(b), dark, Vector3.ZERO, Vector3.ZERO, 6, "Rope")
	rope.transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5)
	posts.add_child(rope)
	Build.join(posts)
	# they face who throws from the heap
	var to := Vector3(HEAPS[0].x, 0, HEAPS[0].y) - (a + b) * 0.5
	var yaw := atan2(to.x, to.z)
	for row: Array in [[0.24, 0.27, 0.40, "hit_metal_heavy", 0.75, steel], [0.52, 0.20, 0.55, "hit_metal", 0.9, dark], [0.78, 0.12, 0.38, "bell", 1.0, red]]:
		var r: float = row[1]
		var hang: float = row[2]
		var piv := Node3D.new()
		piv.position = a.lerp(b, row[0])
		piv.rotation.y = yaw
		piv.name = "Pan%d" % pans.size()
		add_child(piv)
		piv.add_child(Build.cyl(0.008, hang, dark, Vector3(0, -hang * 0.5, 0), Vector3.ZERO, 6, "Cord"))
		var body: StaticBody3D
		if row[3] == "bell":
			body = Build.solid_cyl(r, 0.22, row[5], Vector3(0, -hang - 0.11, 0), Vector3.ZERO, "Bell")
			body.add_child(Build.cyl(r * 1.25, 0.03, row[5], Vector3(0, -0.11, 0), Vector3.ZERO, 16, "Lip"))
			body.add_child(Build.sphere(0.035, dark, Vector3(0, -0.14, 0), Vector3.ONE, "Clapper"))
		else:
			body = Build.solid_cyl(r, 0.035, row[5], Vector3(0, -hang - r, 0), Vector3(90, 0, 0), "Pan")
			body.add_child(Build.cyl(r * 0.55, 0.045, dark if row[5] == steel else steel, Vector3.ZERO, Vector3.ZERO, 16, "Dish"))
		var k := pans.size()
		body.set_meta("on_hit", func(_item, speed: float) -> void: ring(k, speed))      # a stone does it too
		piv.add_child(body)
		body.set_meta("hangs", -0.11 if row[3] == "bell" else r)      # snow on it swings along and slips off (Snowball._slip)
		pans.append({"pivot": piv, "body": body, "r": maxf(r, 0.15), "key": row[3], "pitch": row[4], "swing": -1.0, "push": 0.0})


func _wall(house: Node3D) -> void:
	var stone := ToonMat.make(Color(0.56, 0.57, 0.60), 0.012)
	var cap := ToonMat.make(Color(0.36, 0.36, 0.39), 0.012)
	var n := Node3D.new()
	n.name = "GardenWall"
	add_child(n)
	var parts := 5
	var w := (WALL_X.y - WALL_X.x) / parts
	for k in parts:
		var at := _at(house, Vector2(WALL_X.x + (k + 0.5) * w, WALL_Z))
		n.add_child(Build.solid_box(Vector3(w, 1.5, 0.32), stone, at + Vector3.UP * -0.17, Vector3.ZERO, "Stone"))
		n.add_child(Build.box(Vector3(w + 0.03, 0.07, 0.42), cap, at + Vector3.UP * 0.61, Vector3.ZERO, "Cap"))
	Build.join(n)


## The slate on two posts; it can be read from the drive, going down and coming up.
func _slate(house: Node3D) -> void:
	var n := Node3D.new()
	n.name = "Slate"
	n.position = _at(house, SLATE)
	n.rotation.y = atan2(1.0, -0.35)
	add_child(n)
	var still := Node3D.new()
	n.add_child(still)
	var wood := ToonMat.make(Color(0.34, 0.34, 0.37))
	var old := ToonMat.make(Color(0.52, 0.53, 0.55), 0.0)
	var white := ToonMat.make(Color(0.96, 0.96, 0.94), 0.0)
	for x: float in [-0.95, 0.95]:
		still.add_child(Build.solid_box(Vector3(0.09, 2.5, 0.09), wood, Vector3(x, 0.65, -0.07), Vector3.ZERO, "Post"))
	still.add_child(Build.box(Vector3(2.2, 1.25, 0.05), wood, Vector3(0, 1.25, -0.015), Vector3.ZERO, "Frame"))
	still.add_child(Build.solid_box(Vector3(2.08, 1.13, 0.05), ToonMat.make(Color(0.10, 0.11, 0.12), 0.0), Vector3(0, 1.25, 0.0), Vector3.ZERO, "Board"))
	for i in NARESH:
		still.add_child(Build.node(_stroke(), old, _stroke_at(i, 0), "Old"))
	Build.join(still)
	for row: Array in [["N", 1.58, old], ["ME", 1.22, white]]:
		var l := Build.label3d(row[0], Vector3(-0.86, row[1], 0.032), Vector3.ZERO, 0.22, (row[2] as StandardMaterial3D).albedo_color)
		l.outline_size = 0
		l.visibility_range_end = 60.0
		n.add_child(l)
	_chalk = MultiMesh.new()
	_chalk.transform_format = MultiMesh.TRANSFORM_3D
	_chalk.mesh = _stroke()
	_chalk.instance_count = ROOM
	_chalk.visible_instance_count = 0
	for i in ROOM:
		_chalk.set_instance_transform(i, _stroke_at(i, 1))
	var mine := MultiMeshInstance3D.new()
	mine.name = "Mine"
	mine.multimesh = _chalk
	mine.material_override = white
	mine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mine.visibility_range_end = 60.0
	n.add_child(mine)
	_strike = _line(n, white, Vector3(0.02, 1.58, 0.034), 1.45, 3.0, "Strike")
	_under = _line(n, white, Vector3(0.0, 0.76, 0.03), 1.75, -1.5, "Under")
	# the van, as one draws it with a bit of chalk
	_drawing = Node3D.new()
	_drawing.name = "VanDrawing"
	_drawing.position = Vector3(0.80, 0.86, 0.03)
	n.add_child(_drawing)
	for e: Array in [[0.0, 0.20, 0.34, 0.0], [0.0, 0.02, 0.34, 0.0], [-0.17, 0.11, 0.18, 90.0], [0.17, 0.11, 0.18, 90.0], [0.09, 0.11, 0.09, 90.0]]:
		_drawing.add_child(Build.box(Vector3(e[2], 0.013, 0.006), white, Vector3(e[0], e[1], 0), Vector3(0, 0, e[3]), "Stroke"))
	for x: float in [-0.10, 0.10]:
		_drawing.add_child(Build.cyl(0.035, 0.006, white, Vector3(x, 0.0, 0), Vector3(90, 0, 0), 12, "Wheel"))
	Build.join(_drawing)


static func _line(n: Node3D, mat: Material, at: Vector3, long: float, tilt: float, nm: String) -> Node3D:
	var m := Build.box(Vector3(long, 0.016, 0.006), mat, at, Vector3(0, 0, tilt), nm)
	n.add_child(m)
	return m


static func _stroke() -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(0.016, 0.2, 0.006)
	return m


## The i-th stroke: four and one across, five bundles in a line; by hand, so none quite upright. Row 0 is Naresh's.
static func _stroke_at(i: int, row: int, grown := 1.0) -> Transform3D:
	var k := i % 5
	var g := i / 5
	var x := -0.62 + (g % 5) * 0.32
	var y := 1.58 if row == 0 else 1.22 - 0.28 * (g / 5)
	var tilt := 0.07 * sin(i * 2.3 + row)
	var size := Vector3(1, grown, 1)
	if k == 4:
		x += 0.09
		tilt = 1.05
		size.y *= 1.4
	else:
		x += 0.06 * k
	return Transform3D(Basis(Vector3.BACK, tilt) * Basis.from_scale(size), Vector3(x, y, 0.032))


# --- what happens ----------------------------------------------------------------

func _physics_process(delta: float) -> void:
	for i in range(_flying.size() - 1, -1, -1):
		if not is_instance_valid(_flying[i]) or _flying[i].is_queued_for_deletion():
			_flying.remove_at(i)
			continue
		var sb := _flying[i]
		if sb._thrown and sb.holders.is_empty() and not sb._burst:
			var car := _car_at(sb.global_position)
			if car != null:
				sb._on_hit(car)          # bursts, and tells every snow_target: snowball_hit below
	for c in _slowed.keys():
		if not is_instance_valid(c):
			_slowed.erase(c)
			continue
		var s: Array = _slowed[c]
		s[0] = float(s[0]) - delta
		if float(s[0]) <= 0.0 or c.wreck != TrafficCar.Wreck.NONE:
			_slowed.erase(c)
		elif c.speed > float(s[1]) and c._over != 2 and c._over != 3:      # never while it is out in the other lane
			c.speed = maxf(float(s[1]), c.speed - TrafficCar.HARD_BRAKE * delta)
	for pan in pans:
		if float(pan["swing"]) >= 0.0:
			_swing(pan, delta)
	_t -= delta
	if _t <= 0.0:
		_look_round(0.25 - _t)
		_t = 0.25


static func _swing(pan: Dictionary, delta: float) -> void:
	var t: float = float(pan["swing"]) + delta
	var left := float(pan["push"]) * exp(-t * 0.8)
	pan["swing"] = t if left > 0.01 else -1.0
	(pan["pivot"] as Node3D).rotation.x = left * sin(t * 5.2) if left > 0.01 else 0.0


## The van, four times a second: has it come, does one with snow on his car drive past it.
func _look_round(dt: float) -> void:
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van == null:
		return
	if not closed and _has_come(van, dt):
		closed = true
		print("[snow] the van is here: %d on the slate" % count)
		_show()
	if _snowed.is_empty() or van.driver == null:
		return
	for c in _snowed.keys():
		if not is_instance_valid(c):
			_snowed.erase(c)
			continue
		var who := _snowed[c] as PlayerRig
		if who == null or c._pos.distance_to(van.global_position) > TELLS or not c.visible or c._heading.dot(van.global_position - c._pos) < 0.0:
			continue
		if who.seat != null or who.global_position.distance_to(c._pos) < 60.0:
			continue                     # who threw it would hear it themselves
		var talk := RoadTalk.of(c)
		if talk != null and talk._speak(c, "snowed"):
			_snowed[c] = null


## On the drive, or standing still close by. Driving past on the lane is not arriving.
func _has_come(van: Camper, dt: float) -> bool:
	var p := global_transform.affine_inverse() * van.global_position
	if absf(p.y) < 15.0 and DRIVE.has_point(Vector2(p.x, p.z)):
		return true
	_stood = _stood + dt if Vector2(p.x, p.z).length() < NEAR and van.linear_velocity.length() < 1.0 else 0.0
	return _stood > STANDS


## Every snowball that bursts, wherever (Snowball calls the group "snow_target").
func snowball_hit(at: Vector3) -> void:
	var ball: Snowball = null
	for sb in _flying:
		if is_instance_valid(sb) and sb._burst and sb.global_position.distance_to(at) < 0.05:
			ball = sb
	for k in pans.size():
		if (pans[k]["body"] as Node3D).global_position.distance_to(at) < float(pans[k]["r"]) + 0.2:
			ring(k, Snowball.SPEED)
			return
	var car := _car_at(at)
	if car != null:
		_hit_car(car, at, ball._thrower as PlayerRig if ball != null else null)
		return
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van == null or van_hit or van.global_position.distance_to(global_position) > COUNTS:
		return
	# by what it burst on: told a tick later, it has bounced a good way off the side
	if ball != null and ball._van_of(ball.struck) == van:
		van_hit = true
		_scratch()
		_show()


func _car_at(at: Vector3) -> TrafficCar:
	for c: TrafficCar in get_tree().get_nodes_in_group("traffic_car"):
		if not c.active or not c.visible or c._pos.distance_squared_to(at) > 60.0:
			continue
		var p := c.global_transform.affine_inverse() * at
		if absf(p.x) < c.half_width + GROW and absf(p.z) < c.body_half + GROW and p.y > -0.1 and p.y < (3.1 if c.body_half > 2.6 else 1.6) + GROW:
			return c
	return null


func _hit_car(c: TrafficCar, at: Vector3, who: PlayerRig) -> void:
	_splat(c, at)
	RoadTalk.happened(c, "snowball")
	match c.mind:
		TrafficCar.Mind.PASSIVE:
			c.honk()
		TrafficCar.Mind.CAREFUL:
			c.honk()
			_slowed[c] = [1.6, 6.0]
		TrafficCar.Mind.CARELESS:
			_slowed[c] = [0.8, 9.0]
		TrafficCar.Mind.ARROGANT:
			c.blare(1.2)
		TrafficCar.Mind.AGGRESSIVE:
			c.blare(2.2)
			_slowed[c] = [2.2, 4.0]
	if closed or at.distance_to(global_transform * Vector3(WALL_X.y, -6.0, WALL_Z)) > COUNTS:
		return
	if who != null:
		_snowed[c] = who
	count += 1
	print("[snow] %s, %d on the slate" % [c.name, count])
	_scratch()
	_show()
	var i := count - 1
	if i < ROOM:
		create_tween().tween_method(func(g: float) -> void: _chalk.set_instance_transform(i, _stroke_at(i, 1, g)), 0.05, 1.0, 0.25)
	_record()


## More than Naresh ever got: his row is struck through, and P1 hears of it on the road.
func _record() -> void:
	if count <= NARESH or told:
		return
	told = true
	var story := get_tree().current_scene.get("story") as Story
	if story != null and story.opening_mode:
		story._send_phone(0, "P2", "%d cars with a snowball. Naresh only ever got %d. If one honks at you, that was me." % [count, NARESH])


## Snow on the car, where it hit: it stays on while he drives on.
func _splat(c: TrafficCar, at: Vector3) -> void:
	var there := c.get_children().filter(func(n: Node) -> bool: return n.has_meta("snow_splat") and not n.is_queued_for_deletion())
	if there.size() >= SPLATS:
		(there[0] as Node).queue_free()
	var mid := c.global_position + Vector3.UP * 0.8
	var q := PhysicsRayQueryParameters3D.create(at + (at - mid).normalized() * 0.5, mid, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty() and hit["collider"] == c:
		at = hit["position"]
	var s := Build.sphere(0.2, ToonMat.make(Color(0.95, 0.97, 1.0), 0.01), Vector3.ZERO, Vector3(1.1, 0.8, 1.1), "SnowSplat")
	s.set_meta("snow_splat", true)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.visibility_range_end = 140.0
	c.add_child(s)
	s.global_position = at
	var tw := s.create_tween()
	tw.tween_interval(SPLAT_S)
	tw.tween_property(s, "scale", s.scale * 0.2, 30.0)
	tw.tween_callback(func() -> void:
		s.queue_free()
		if c.get_children().filter(func(n: Node) -> bool: return n.has_meta("snow_splat")).size() <= 1:
			_snowed.erase(c))


func ring(k: int, speed: float) -> void:
	var pan := pans[k]
	if speed < 1.5 or (float(pan["swing"]) >= 0.0 and float(pan["swing"]) < 0.15):
		return
	pan["swing"] = 0.0
	pan["push"] = clampf(speed * 0.05, 0.2, 0.8)
	Sfx.play3d(pan["key"], (pan["body"] as Node3D).global_position, 2.0, 0.02, pan["pitch"])


func _scratch() -> void:
	Sfx.play3d("tick", global_transform * Vector3(SLATE.x, -5.2, SLATE.y), -2.0)


func _show() -> void:
	_chalk.visible_instance_count = mini(count, ROOM)
	_strike.visible = count > NARESH
	_under.visible = closed and count > 0
	_drawing.visible = van_hit


# --- save --------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"count": count, "closed": closed, "van": van_hit, "told": told, "balls": ready_balls.duplicate()}


func from_dict(d: Dictionary) -> void:
	count = int(d.get("count", 0))
	closed = bool(d.get("closed", false))
	van_hit = bool(d.get("van", false))
	told = bool(d.get("told", false))
	var left: Array = d.get("balls", [BALLS, BALLS])
	for k in _heaps.size():
		ready_balls[k] = int(left[k])
		_show_balls(k)
	for i in ROOM:
		_chalk.set_instance_transform(i, _stroke_at(i, 1))
	_show()
