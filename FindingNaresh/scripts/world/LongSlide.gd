class_name LongSlide
extends Node3D

## The long slide down P2's mountain (Mountain.RUN): a strip of trodden snow on a 1 m grid, because the land's own 5 m grid
## is too coarse to ride. Where it meets the road the plough has heaped the snow up: the strip runs up that heap and ends
## in the air over the road, and goes on below it. At its top lie an old bathtub and the bonnet sledge.
## Every row lies along x at one z (the run goes south all the way), so a place on it is z and metres beside the middle.
## LongSlide.build(world) after the ground stands. Landscape.ground knows nothing of it: ask LongSlide.ground.

const FROM := 1518
const START := 3.8                   ## m of snow heaped up at the top: its slope gives the first speed
const TO := 1846
const LIP := 6.6                     ## m before the road's middle the heap ends
const LAND := 6.4                    ## m after it the strip goes on
const LIP_UP := 4.2                 ## m over the road: a van fits under it
const LIFT := 0.3                    ## m the strip lies on the land
const COLS := [-4.7, -3.6, -2.4, -1.2, 0.0, 1.2, 2.4, 3.6, 4.7]
const BANK := [0.85, 0.42, 0.06, 0.0, 0.0, 0.0, 0.06, 0.42, 0.85]
const SEES := 48.0                   ## m: a driver sees it coming
const BACK_S := 40.0                 ## s nobody near it before it lies at the top again

static var here: LongSlide

var tub: Bathtub
var sledge: Sledge
var crossings: Array[float] = []     ## z of the road's middle, from the top down
var road_y: Array[float] = []
var met := {}                        ## car -> who rode past it, null once it has told the van
var greeted := 0
var told := 0
var _mid := PackedFloat32Array()     ## x of the middle, every row
var _top := PackedFloat32Array()     ## height of the middle, NAN over the road
var _slow := {}                      ## car -> [s, m/s]
var _alone := {}                     ## sledge -> s nobody was near
var _t := 0.0


static func build(world: Node3D) -> LongSlide:
	var s := LongSlide.new()
	s.name = "LongSlide"
	world.add_child(s)
	here = s                          # the world is not in the tree yet: without it its own snow was not there for it, and the tub lay under the heap
	s._line()
	s._snow()
	s._things()
	return s


func _enter_tree() -> void:
	here = self


func _exit_tree() -> void:
	if here == self:
		here = null


# --- where it runs -------------------------------------------------------------------

func _line() -> void:
	var c := Curve2D.new()
	var r: Array = Mountain.RUN
	for k in r.size():
		var t: Vector2 = ((r[mini(k + 1, r.size() - 1)] as Vector2) - r[maxi(k - 1, 0)]) / 6.0
		c.add_point(r[k], -t, t)
	var line := c.tessellate_even_length(6, 1.0)
	var n := TO - FROM + 1
	_mid.resize(n)
	_top.resize(n)
	var j := 0
	for i in n:
		var z := float(FROM + i)
		while j < line.size() - 2 and line[j + 1].y < z:
			j += 1
		var k := clampf((z - line[j].y) / maxf(line[j + 1].y - line[j].y, 0.01), 0.0, 1.0)
		_mid[i] = lerpf(line[j].x, line[j + 1].x, k)
	var g := PackedFloat32Array()
	var d := PackedFloat32Array()
	for i in n:
		g.append(Landscape.ground(_mid[i], FROM + i))
		d.append(float(Landscape.network.nearest(_mid[i], FROM + i)["dist"]))
	for i in range(1, n - 1):
		if d[i] < 1.2 and d[i] <= d[i - 1] and d[i] < d[i + 1]:
			crossings.append(float(FROM + i))
			road_y.append(float(Landscape.network.nearest(_mid[i], FROM + i)["height"]))
	for i in n:
		_top[i] = g[i] + LIFT + START * (1.0 - smoothstep(4.0, 46.0, float(i)))
	for k in crossings.size():
		for i in n:
			var b := crossings[k] - LIP - (FROM + i)      # m before the lip
			if b >= -0.5 and b < 42.0:
				var y := road_y[k] + LIP_UP - 0.28 * b + 0.0175 * b * b if b < 16.0 else road_y[k] + LIP_UP + 0.16 * (b - 16.0)
				_top[i] = maxf(_top[i], y)
	# no kinks, but the lips stay sharp
	for round_ in 3:
		var was := _top.duplicate()
		for i in range(2, n - 2):
			var z := float(FROM + i)
			var near := false
			for q in crossings:
				near = near or (z > q - LIP - 3.5 and z < q + LAND + 1.0)
			if not near:
				_top[i] = maxf(g[i] + 0.18, (was[i - 2] + was[i - 1] + was[i] + was[i + 1] + was[i + 2]) / 5.0)
	for q in crossings:
		for i in n:
			var z := float(FROM + i)
			if z > q - LIP + 0.5 and z < q + LAND:
				_top[i] = NAN
			elif z >= q + LAND and z < q + LAND + 9.0:
				_top[i] = lerpf(g[i] + 0.08, _top[i], (z - q - LAND) / 9.0)


## The slide's own height there, or the land's where it is not.
static func middle_x(z: float) -> float:
	return here._mid[int(z) - FROM] if here != null and z >= FROM and z < TO else INF


static func ground(x: float, z: float) -> float:
	var land := Landscape.ground(x, z)
	if here == null or z < FROM or z >= TO:
		return land
	var i := int(z) - FROM
	var u := absf(x - here._mid[i])
	if u > 4.7 or is_nan(here._top[i]) or is_nan(here._top[i + 1]):
		return land
	return maxf(land, lerpf(here._top[i], here._top[i + 1], fposmod(z, 1.0)) + 0.85 * smoothstep(2.2, 4.7, u))


## How deep the snow is for whatever slides: hard on the run, as everywhere beside it.
static func powder(at: Vector3) -> float:
	if here == null or at.z < FROM or at.z >= TO:
		return SnowSlider.PLAIN
	return SnowSlider.PLAIN * smoothstep(3.0, 5.0, absf(at.x - here._mid[int(at.z) - FROM])) + 0.9 * smoothstep(TO - 12.0, TO, at.z)


func middle(z: float) -> Vector3:
	var x := _mid[clampi(int(z) - FROM, 0, _mid.size() - 1)]
	return Vector3(x, LongSlide.ground(x, z), z)


# --- the snow -------------------------------------------------------------------------

func _snow() -> void:
	var mat := ToonMat.make(Color.WHITE, 0.0, 1.0).duplicate() as StandardMaterial3D
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var from := 0
	for i in _top.size() + 1:
		if i == _top.size() or is_nan(_top[i]):
			if i - from > 3:
				_piece(from, i - 1, mat)
			from = i + 1


func _piece(a: int, b: int, mat: Material) -> void:
	var n := COLS.size() + 2
	var vs := PackedVector3Array()
	var cols := PackedColorArray()
	for i in range(a - 1, b + 2):
		var end := i < a or i > b            # its two ends go down into the land
		var k := clampi(i, a, b)
		var z := float(FROM + k) + (0.35 if i > b else ((-6.5 if a == 0 else -1.5) if i < a else 0.0))
		for c in n:
			var side := -1.0 if c == 0 else 1.0
			var edge := c == 0 or c == n - 1
			var u := 0.0
			if edge:
				var tall := maxf(0.0, _top[k] - Landscape.ground(_mid[k] + side * 5.5, z))
				u = side * (5.6 + tall * 1.4)
			else:
				u = COLS[c - 1]
			var x := _mid[k] + u
			var land := Landscape.ground(x, z)
			var y := land - 0.5
			if i < a and a > 0 and not edge:
				y = land - 0.04              # below a road it begins flush: the tub comes down just there
			if not edge and not end:
				y = maxf(land + 0.08, _top[k] + float(BANK[c - 1]))
			vs.append(Vector3(x, y, z))
			var w := 0.90 if edge else lerpf(0.66, 0.90, smoothstep(1.0, 3.8, absf(u)))
			w += 0.02 * sin(z * 1.7 + u * 2.3)
			cols.append(Color(w, w * 1.01, w * 1.03))
	var idx := PackedInt32Array()
	var faces := PackedVector3Array()
	for r in (b - a + 2):
		for c in n - 1:
			var p := r * n + c
			for v: int in [p, p + 1, p + n, p + 1, p + n + 1, p + n]:
				idx.append(v)
				faces.append(vs[v])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in vs.size():
		st.set_color(cols[v])
		st.add_vertex(vs[v])
	for v in idx:
		st.add_index(v)
	st.generate_normals()
	var body := StaticBody3D.new()
	body.name = "Snow%d" % a
	add_child(body)
	body.add_child(Build.node(st.commit(), mat, Transform3D.IDENTITY, "Look"))
	var sh := ConcavePolygonShape3D.new()
	sh.set_faces(faces)
	sh.backface_collision = true
	var cs := CollisionShape3D.new()
	cs.shape = sh
	body.add_child(cs)


func _things() -> void:
	tub = Bathtub.new()
	sledge = Sledge.new()
	var answers := SnowAnswers.new()
	answers.name = "SnowAnswers"
	for s: Sledge in [tub, sledge]:
		add_child(s)
		var at := middle(FROM + 3.5 if s == tub else FROM + 2.5) + Vector3(0.0 if s == tub else 3.1, 0, 0)
		at.y = LongSlide.ground(at.x, at.z) + 0.14
		# lying on the slope, not level in it: with a corner in the snow it fell right through
		var n := Vector3(0, 2.0, LongSlide.ground(at.x, at.z - 1.0) - LongSlide.ground(at.x, at.z + 1.0)).normalized()
		s.home = Transform3D(Basis.looking_at((Basis(Vector3.UP, PI + (0.0 if s == tub else 0.5)) * Vector3.FORWARD).slide(n), n), at)
		s.transform = s.home
		s.freeze = true
		s.van_roof.connect(_on_van)
	add_child(answers)
	answers.open(tub, [])
	sledge.crashed.connect(func(lost: float, was: Vector3) -> void:
		answers.sledge = sledge
		answers._crashed(lost, was)
		answers.sledge = tub)


# --- who sees it ----------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	for c in _slow.keys():
		if not is_instance_valid(c):
			_slow.erase(c)
			continue
		var s: Array = _slow[c]
		s[0] = float(s[0]) - delta
		if float(s[0]) <= 0.0 or c.wreck != TrafficCar.Wreck.NONE:
			_slow.erase(c)
		elif c.speed > float(s[1]) and c._over != 2 and c._over != 3:
			c.speed = maxf(float(s[1]), c.speed - TrafficCar.HARD_BRAKE * delta)
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.2
	for s: Sledge in [tub, sledge]:
		if s.has_meta("on_lift"):        # CableLift has it
			continue
		if s.freeze:                     # the world is still going up: it fell through the heap before that was solid
			var h := s.home.origin
			var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(h + Vector3.UP * 2.0, h + Vector3.DOWN, 1))
			if not hit.is_empty() and absf((hit["position"] as Vector3).y - h.y) < 0.3:
				s.put(s.home)
				s.freeze = false
			continue
		var at := s.global_position
		if at.y < LongSlide.ground(at.x, at.z) - 0.5:
			print("[slide] %s was under the snow at %s" % [s.name, at])
			s.lifted_out += 1
			s.global_position.y = LongSlide.ground(at.x, at.z) + 0.1
			s.reset_physics_interpolation()
		if s.riders != [null, null] and s.linear_velocity.length() > 4.0:
			_cars_see(s)
		_back_up(s, 0.2)
	_tell()


func _cars_see(s: Sledge) -> void:
	for c: TrafficCar in get_tree().get_nodes_in_group("traffic_car"):
		if not c.active or not c.visible or met.has(c) or c.wreck != TrafficCar.Wreck.NONE:
			continue
		var to := s.global_position - c._pos
		if to.length() > SEES or absf(to.y) > 14.0 or (c._heading.dot(to) < 0.0 and to.length() > 12.0):
			continue
		met[c] = s.riders[0] if s.riders[0] != null else s.riders[1]
		greeted += 1
		_slow[c] = [2.6, 0.0 if c._heading.dot(to) > 0.0 else 6.0]
		if c.mind == TrafficCar.Mind.AGGRESSIVE or c.mind == TrafficCar.Mind.ARROGANT:
			c.blare(1.8)
		else:
			c.honk()
		RoadTalk.happened(c, "tub" if s is Bathtub else "sledge")
		print("[slide] %s sees them" % c.name)


## Further on he meets the van: he has to tell somebody.
func _tell() -> void:
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van == null or van.driver == null:
		return
	for c in met.keys():
		if not is_instance_valid(c):
			met.erase(c)
			continue
		var who := met[c] as PlayerRig
		if who == null or who == van.driver or who.seat != null or c._pos.distance_to(van.global_position) > SnowYard.TELLS or not c.visible \
				or c._heading.dot(van.global_position - c._pos) < 0.0 or who.global_position.distance_to(c._pos) < 50.0:
			continue
		var talk := RoadTalk.of(c)
		if talk != null and talk._speak(c, "tub_told"):
			met[c] = null
			told += 1


## On the van's roof: a thud over the driver's head, the snow off the roof comes down over the glass.
func _on_van(van: Camper, hard: float) -> void:
	Sfx.play3d("bang", van.global_position + Vector3.UP * 2.6, clampf(hard, 0.0, 5.0), 0.1, 0.7)
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		if p.seat != null and p.global_position.distance_to(van.global_position) < 5.0:
			p.set("_shake_t", 0.3)
			p.think("Something just landed on the roof!")
	if van.has_node("RoofSnow"):
		return
	var glass := Node3D.new()
	glass.name = "RoofSnow"
	van.add_child(glass)
	glass.position = Vector3(0, 2.18, -3.03)
	glass.rotation_degrees = Vector3(18, 0, 0)
	var white := ToonMat.make(Color(0.93, 0.95, 0.99), 0.004)
	for i in 13:
		var m := Build.sphere(randf_range(0.10, 0.24), white, Vector3(randf_range(-0.95, 0.95), randf_range(-0.1, 0.5), 0), Vector3(1.4, 1.0, 0.25), "Lump")
		glass.add_child(m)
		var tw := m.create_tween()
		tw.tween_interval(randf_range(1.5, 5.0))
		tw.tween_property(m, "position:y", -0.55, randf_range(2.5, 7.0)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(m, "scale", Vector3.ONE * 0.05, 0.8)
	get_tree().create_timer(14.0, false).timeout.connect(func() -> void:
		if is_instance_valid(glass):
			glass.queue_free())


# --- another go -----------------------------------------------------------------------

## Left lying, with nobody near it or near the top, and nobody looking: it lies at the top again.
func _back_up(s: Sledge, dt: float) -> void:
	var away := s.global_position.distance_to(s.home.origin) > 12.0
	_alone[s] = float(_alone.get(s, 0.0)) + dt if away and s.riders == [null, null] and s.tower == null and s.pusher == null \
		and s.load_item() == null and not s.kept() and _unseen(s.global_position, 35.0) else 0.0      # never with somebody's wheel on it
	if float(_alone[s]) > BACK_S and _unseen(s.home.origin, 25.0):
		_alone[s] = 0.0
		s.put_home()
		print("[slide] %s lies at the top again" % s.name)


func _unseen(at: Vector3, near: float) -> bool:
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		var d := p.global_position.distance_to(at)
		if d < near or (d < 260.0 and p.cam.is_position_in_frustum(at)):
			return false
	return true
