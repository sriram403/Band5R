class_name SledgeYard
extends Node3D

## The hollow, by itself (gym "sledge", SledgeDemo.bat; design/OPENING_NEW.md "Round 3" no. 1): a shed at the top, a run
## of about 105 m with two bends and a natural kicker between them, a shallow bowl beside the pull-off where the van
## stands, a stone wall towards the road, and a trodden path straight back up. The question it answers: do two friends
## drag the sledge back up for another go without being asked?
## The ground is worked out here (height), drawn and solid on a 1 m grid: the world's own 5 m grid is too coarse to ride.
## R, or "Put everything back" in the pause menu, sets it all up again.

const HALF_X := 100
const TOP_Z := -110
const LOW_Z := 118
const START_Z := -57.0
const BOWL := Vector2(0, 41)
const BOWL_R := Vector2(17, 13)
const ROAD := [Vector2(-125, 74), Vector2(-60, 71), Vector2(0, 70), Vector2(60, 72), Vector2(125, 76)]
const PATH := [Vector2(15, 36), Vector2(23, 26), Vector2(23, 6), Vector2(15, -26), Vector2(9, -56), Vector2(6, -63)]
const SHED := Vector2(11, -70)
const VAN := Vector2(-29, 47)
const SLEDGE := Vector2(0.4, -60.5)
const WHEEL := Vector2(5.4, -64.5)

static var _solid := PackedFloat32Array()     ## `height` on the 1 m grid the ground is really made of
static var _fall := PackedFloat32Array()      ## the hill's height every metre of z, from TOP_Z

var sledge: Sledge
var wheel: SpareWheel
var shovel: SnowShovel
var answers: SnowAnswers
var _pines: Array[Node3D] = []
var boot: Node
var _starts: Array[Transform3D] = []
var _van_at := Transform3D()
var _wheel_at := Transform3D()
var _shovel_at := Transform3D()


# --- the ground --------------------------------------------------------------------

static func _grade(z: float) -> float:
	return 0.31 * smoothstep(-59.0, -50.0, z) - 0.09 * smoothstep(-22.0, 2.0, z) - 0.22 * smoothstep(6.0, 33.0, z)


static func hill(z: float) -> float:
	if _fall.is_empty():
		var n := LOW_Z - TOP_Z + 1
		_fall.resize(n)
		var h := 0.0
		for i in range(n - 1, -1, -1):
			_fall[i] = h
			h += maxf(0.0, _grade(TOP_Z + i - 0.5))
	var k := clampf(z - TOP_Z, 0.0, _fall.size() - 1.001)
	return lerpf(_fall[int(k)], _fall[int(k) + 1], fposmod(k, 1.0))


## The run's middle line: x at this z.
static func run_x(z: float) -> float:
	return -11.5 * sin(PI * (z + 60.0) / 42.0) * smoothstep(-62.0, -46.0, z) * (1.0 - smoothstep(16.0, 30.0, z))


static func run_dx(z: float) -> float:
	return (run_x(z + 0.5) - run_x(z - 0.5))


## Nearest place on the run: x = its z, y = metres off its middle (+ = to the right going down).
static func on_run(x: float, z: float) -> Vector2:
	var t := z
	for i in 4:
		var d := run_dx(t)
		t += clampf(((x - run_x(t)) * d + (z - t)) / (1.0 + d * d), -4.0, 4.0) * 0.8
	var off := Vector2(x - run_x(t), z - t).length()
	return Vector2(t, off if x < run_x(t) else -off)


static func on_path(x: float, z: float) -> float:
	var best := INF
	var p := Vector2(x, z)
	for i in PATH.size() - 1:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, PATH[i], PATH[i + 1])))
	return best


static func _bumps(x: float, z: float) -> float:
	return sin(x * 0.31 + 1.7) * cos(z * 0.27) * 0.16 + sin(x * 0.11 - z * 0.13) * 0.42 + sin(x * 0.67 + z * 0.53) * 0.05


static func height(x: float, z: float) -> float:
	var low := smoothstep(26.0, 40.0, z)
	var h := hill(z + 3.5 * sin(x * 0.045 + 0.6) * (1.0 - low) * smoothstep(-58.0, -48.0, z))
	var level := smoothstep(58.0, 64.0, z) * (1.0 - smoothstep(80.0, 88.0, z))      # the road's shelf
	var yard := 1.0 - smoothstep(12.0, 20.0, Vector2(x - 5.0, z + 65.0).length())
	var pull_off := 1.0 - smoothstep(9.0, 16.0, Vector2(x - VAN.x, (z - VAN.y - 4.0)).length())
	var calm := maxf(maxf(level, yard), pull_off)
	h += _bumps(x, z) * (1.0 - calm)
	# the hollow's sides, the hill above the shed and the slope beyond the road
	h += pow(maxf(0.0, absf(x) - 42.0), 1.35) * 0.075 * (1.0 - level) + maxf(0.0, -z - 80.0) * 0.45 + maxf(0.0, z - 88.0) * 0.22
	# the path: trodden in
	var pd := on_path(x, z)
	h -= 0.16 * (1.0 - smoothstep(0.5, 1.7, pd)) * (1.0 - yard)
	# the bowl, its far lip higher than the side to the van
	var b := Vector2(x - BOWL.x, z - BOWL.y)
	var r := Vector2(b.x / BOWL_R.x, b.y / BOWL_R.y).length()
	h -= 1.5 * (1.0 - smoothstep(0.0, 1.05, r))
	var out := b.normalized()
	h += 1.25 * exp(-pow((r - 1.18) / 0.24, 2.0)) * smoothstep(-0.15, 0.55, out.y) * (1.0 - smoothstep(-0.55, -0.95, out.x))
	# the run: hollowed out, banks at its sides, higher outside the bends
	var q := on_run(x, z)
	var there := smoothstep(-60.0, -52.0, q.x) * (1.0 - smoothstep(20.0, 30.0, q.x))
	if there > 0.0 and absf(q.y) < 11.0:
		var d := absf(q.y)
		var bend := (run_dx(q.x + 1.0) - run_dx(q.x - 1.0)) * 0.5      # + = turning to +x, so its outside is at -x
		var outside := clampf(signf(q.y) * bend * 14.0, 0.0, 1.0)
		var floor_h := hill(q.x) - 0.35 + (1.0 + 1.0 * outside) * smoothstep(1.9, 6.2, d)
		floor_h += 1.25 * smoothstep(-22.0, -16.4, q.x) * (1.0 - smoothstep(-16.2, -13.6, q.x)) * (1.0 - smoothstep(2.2, 4.4, d))
		h = lerpf(h, floor_h, there * (1.0 - smoothstep(5.6, 10.5, d)))
	return h


## The ground as it is stood on: the flat triangles between the grid's points.
static func ground(x: float, z: float) -> float:
	var nx := HALF_X * 2 + 1
	var u := x + HALF_X
	var v := z - TOP_Z
	if _solid.is_empty() or u < 0.0 or v < 0.0 or u >= nx - 1 or v >= LOW_Z - TOP_Z:
		return height(x, z)
	var i := int(u)
	var j := int(v)
	u -= i
	v -= j
	var a := _solid[j * nx + i + 1]
	var b := _solid[(j + 1) * nx + i]
	if u + v <= 1.0:
		var o := _solid[j * nx + i]
		return o + (a - o) * u + (b - o) * v
	var c := _solid[(j + 1) * nx + i + 1]
	return c + (b - c) * (1.0 - u) + (a - c) * (1.0 - v)


## How deep the snow is for whatever slides on it.
static func powder(at: Vector3) -> float:
	if at.z > 60.0:
		return 0.75
	var q := on_run(at.x, at.z)
	var run := (1.0 - smoothstep(2.6, 5.6, absf(q.y))) * (1.0 - smoothstep(24.0, 36.0, q.x))
	var path := 1.0 - smoothstep(0.7, 1.6, on_path(at.x, at.z))
	var b := Vector2((at.x - BOWL.x) / BOWL_R.x, (at.z - BOWL.y) / BOWL_R.y).length()
	return clampf(maxf(1.0 - maxf(run, path), 0.0), 0.0, 1.0)


# --- building it ----------------------------------------------------------------------

static func build_in(b: LevelBuilder) -> Node3D:
	Landscape.grid_n = 0             # no 5 m grid here: Landscape.ground asks `height` itself
	Landscape.exact = false
	Landscape.height_fn = SledgeYard.height
	Landscape.EXTENT = 236.0
	SnowSlider.snow_at = SledgeYard.powder
	SpareWheel.hills = true
	PlayerRig.puff_tint = Color(0.82, 0.83, 0.86, 0.6)
	b.network = RoadNetwork.new()
	var pts := PackedVector2Array(ROAD)
	b.route = b.network.add(Route.new(pts, false, func(_x: float, _z: float) -> float: return 0.0), "home_lane")
	b.river = Route.new(PackedVector2Array([Vector2(-1420, -1520), Vector2(-1300, -1400), Vector2(-1180, -1330)]), false,
		func(_x: float, _z: float) -> float: return 0.0, NAN, NAN, 40)
	b.river.make_monotonic_descending()
	Landscape.setup(b.network, b.river, [], [])
	Landscape.set_pads([])
	b.world = Node3D.new()
	b.world.name = "World"
	b.world.add_to_group("world_root")
	b.world.add_child(b._environment())
	var sun := b._sun()
	sun.rotation_degrees = Vector3(-30, 62, 0)      # low from the side: every bank throws a shade
	b.world.add_child(sun)
	b.world.add_child(Landscape.build_road(b.route, 0.02))
	b._world_edge()
	var y := SledgeYard.new()
	y.name = "SledgeYard"
	b.world.add_child(y)
	y._ground()
	y._far()
	y._shed()
	y._wall()
	y._trees()
	y._twigs()
	y._things(b)
	return b.world


func _ready() -> void:
	boot = get_tree().current_scene
	(func() -> void:
		boot.map_state.holder = -1       # no map here: E near each other took it instead of sitting down
		for h in boot.get("huds"):
			(h._hint as Label).self_modulate.a = 0.0).call_deferred()      # nothing on the screen but what you look at


func _spot(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, Landscape.ground(p.x, p.y) + up, p.y)


func _ground() -> void:
	var nx := HALF_X * 2 + 1
	var nz := LOW_Z - TOP_Z + 1
	var hs := PackedFloat32Array()
	hs.resize(nx * nz)
	for j in nz:
		for i in nx:
			hs[j * nx + i] = height(i - HALF_X, j + TOP_Z)
	_solid = hs
	Landscape.height_fn = SledgeYard.ground
	Landscape.exact = true
	var body := StaticBody3D.new()
	body.name = "Terrain"
	add_child(body)
	var hm := HeightMapShape3D.new()
	hm.map_width = nx
	hm.map_depth = nz
	hm.map_data = hs
	var cs := CollisionShape3D.new()
	cs.shape = hm
	cs.position = Vector3(0, 0, (LOW_Z + TOP_Z) * 0.5)
	body.add_child(cs)
	var mat := ToonMat.make(Color.WHITE, 0.0, 1.0).duplicate() as StandardMaterial3D
	mat.vertex_color_use_as_albedo = true
	const TILE := 50
	for tz in range(0, nz - 1, TILE):
		for tx in range(0, nx - 1, TILE):
			var w := mini(TILE, nx - 1 - tx)
			var d := mini(TILE, nz - 1 - tz)
			var vs := PackedVector3Array()
			var ns := PackedVector3Array()
			var cols := PackedColorArray()
			var idx := PackedInt32Array()
			for j in d + 1:
				for i in w + 1:
					var gi := tx + i
					var gj := tz + j
					var h := hs[gj * nx + gi]
					var x := float(gi - HALF_X)
					var z := float(gj + TOP_Z)
					vs.append(Vector3(x, h, z))
					var l := hs[gj * nx + maxi(gi - 1, 0)]
					var r := hs[gj * nx + mini(gi + 1, nx - 1)]
					var u := hs[maxi(gj - 1, 0) * nx + gi]
					var o := hs[mini(gj + 1, nz - 1) * nx + gi]
					ns.append(Vector3(l - r, 2.0, u - o).normalized())
					cols.append(_shade(x, z, l + r + u + o - 4.0 * h))
			for j in d:
				for i in w:
					var a := j * (w + 1) + i
					idx.append_array([a, a + 1, a + w + 1, a + 1, a + w + 2, a + w + 1])
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = vs
			arr[Mesh.ARRAY_NORMAL] = ns
			arr[Mesh.ARRAY_COLOR] = cols
			arr[Mesh.ARRAY_INDEX] = idx
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			body.add_child(Build.node(mesh, mat, Transform3D.IDENTITY, "Snow_%d_%d" % [tx, tz]))


## Greys only: hollows darker, crests lighter, the run polished, the path trodden grey.
static func _shade(x: float, z: float, hollow: float) -> Color:
	var g := 0.52 + 0.015 * sin(x * 0.9 + sin(z * 0.7) * 2.0) * sin(z * 1.1) - clampf(hollow * 0.45, -0.07, 0.14)
	var q := on_run(x, z)
	var run := (1.0 - smoothstep(1.6, 3.4, absf(q.y))) * smoothstep(-59.0, -54.0, q.x) * (1.0 - smoothstep(24.0, 32.0, q.x))
	g = lerpf(g, 0.345 + 0.03 * sin(q.y * 6.0 + sin(q.x * 0.21) * 1.5), run)
	g = lerpf(g, 0.25 + 0.05 * sin(x * 3.1) * sin(z * 2.7), 1.0 - smoothstep(0.4, 1.3, on_path(x, z)))
	if z > 63.0 and z < 79.0:
		g = minf(g, 0.40)
	return Color(g, g * 1.005, g * 1.025)


## Hills all round, only to look at.
func _far() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 116
	const S := 10.0
	for j in N + 1:
		for i in N + 1:
			var x := (i - N * 0.5) * S
			var z := (j - N * 0.5) * S
			var out := maxf(absf(x) - 90.0, maxf(absf(z) - 100.0, 0.0))
			var h := height(clampf(x, -HALF_X, HALF_X), clampf(z, TOP_Z, LOW_Z))
			if absf(x) < HALF_X and z > TOP_Z and z < LOW_Z:
				h -= 7.0
			else:
				h += (sin(x * 0.011 + 1.0) * cos(z * 0.009) + 0.9) * minf(maxf(0.0, out - 20.0) * 0.16, 62.0)
			var g := 0.53 + 0.04 * sin(x * 0.05) * sin(z * 0.04)
			st.set_color(Color(g, g, g * 1.03))
			st.add_vertex(Vector3(x, h, z))
	for j in N:
		for i in N:
			var a := j * (N + 1) + i
			for v: int in [a, a + 1, a + N + 1, a + 1, a + N + 2, a + N + 1]:
				st.add_index(v)
	st.generate_normals()
	var mat := ToonMat.make(Color.WHITE, 0.0, 1.0).duplicate() as StandardMaterial3D
	mat.vertex_color_use_as_albedo = true
	var m := Build.node(st.commit(), mat, Transform3D.IDENTITY, "FarHills")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _shed() -> void:
	var s := Node3D.new()
	s.name = "Shed"
	s.position = _spot(SHED, -0.05)
	s.rotation.y = deg_to_rad(24.0)
	add_child(s)
	var plank := ToonMat.make(Color(0.42, 0.42, 0.44))
	var dark := ToonMat.make(Color(0.15, 0.15, 0.17))
	var snow := ToonMat.make(Color(0.62, 0.63, 0.65), 0.01)
	s.add_child(Build.solid_box(Vector3(5.0, 0.2, 3.8), dark, Vector3(0, 0, 0), Vector3.ZERO, "Floor"))
	s.add_child(Build.solid_box(Vector3(5.0, 2.9, 0.15), plank, Vector3(0, 1.45, -1.85), Vector3.ZERO, "Back"))
	for x in [-2.45, 2.45]:
		s.add_child(Build.solid_box(Vector3(0.15, 2.9, 3.8), plank, Vector3(x, 1.45, 0), Vector3.ZERO, "Side"))
	s.add_child(Build.solid_box(Vector3(1.3, 2.9, 0.15), plank, Vector3(-1.85, 1.45, 1.85), Vector3.ZERO, "FrontL"))
	s.add_child(Build.solid_box(Vector3(1.3, 2.9, 0.15), plank, Vector3(1.85, 1.45, 1.85), Vector3.ZERO, "FrontR"))
	s.add_child(Build.solid_box(Vector3(5.7, 0.16, 5.0), dark, Vector3(0, 3.0, 0.1), Vector3(-7, 0, 0), "Roof"))
	s.add_child(Build.box(Vector3(5.8, 0.34, 5.1), snow, Vector3(0, 3.22, 0.1), Vector3(-7, 0, 0), "RoofSnow"))
	s.add_child(Build.solid_box(Vector3(2.4, 0.9, 0.7), plank, Vector3(-1.1, 0.55, -1.35), Vector3.ZERO, "Bench"))
	Build.join(s)
	# Naresh's board, at the head of the run
	var at := Vector2(4.2, -57.6)
	var sign_n := Node3D.new()
	sign_n.name = "Board"
	sign_n.position = _spot(at)
	sign_n.rotation.y = deg_to_rad(158.0)
	add_child(sign_n)
	sign_n.add_child(Build.solid_box(Vector3(0.12, 1.5, 0.12), dark, Vector3(-0.6, 0.7, -0.07), Vector3.ZERO, "Post"))
	sign_n.add_child(Build.solid_box(Vector3(0.12, 1.6, 0.12), dark, Vector3(0.62, 0.7, -0.07), Vector3(0, 0, 3), "Post2"))
	sign_n.add_child(Build.solid_box(Vector3(1.75, 0.95, 0.06), plank, Vector3(0, 1.15, 0), Vector3(0, 0, -2), "Plank"))
	var l := Build.label3d("Left heel, left.\nRight heel, right.\nBoth: stop. Mostly.\nN.", Vector3(0, 1.15, 0.04), Vector3(0, 0, -2), 0.165, Color(0.95, 0.95, 0.96))
	l.outline_size = 0
	sign_n.add_child(l)


## Dry stone, between the bowl and the road: every stone a little different, some fallen off.
func _wall() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var tints := [ToonMat.make(Color(0.40, 0.41, 0.43)), ToonMat.make(Color(0.52, 0.53, 0.55)), ToonMat.make(Color(0.30, 0.31, 0.33))]
	var snow := ToonMat.make(Color(0.62, 0.63, 0.65), 0.0)
	var w := Node3D.new()
	w.name = "StoneWall"
	add_child(w)
	var body := StaticBody3D.new()
	body.name = "WallBody"
	add_child(body)
	var x := -13.0
	while x < 40.0:
		var len_ := rng.randf_range(0.6, 1.1)
		var z := 60.6 + sin(x * 0.13) * 1.1
		var y := Landscape.ground(x, z)
		for row in 3:
			var hgt := rng.randf_range(0.26, 0.34)
			if row == 2 and rng.randf() < 0.22:
				continue
			w.add_child(Build.box(Vector3(len_ * 1.02, hgt, 0.55 - row * 0.06), tints[rng.randi() % 3], Vector3(x + rng.randf_range(-0.2, 0.2), y + 0.12 + row * 0.29, z + rng.randf_range(-0.04, 0.04)),
				Vector3(rng.randf_range(-3, 3), rng.randf_range(-6, 6), rng.randf_range(-4, 4)), "Stone"))
		if rng.randf() < 0.7:
			w.add_child(Build.box(Vector3(len_, 0.10, 0.5), snow, Vector3(x, y + 0.93, z), Vector3(0, 0, rng.randf_range(-4, 4)), "Cap"))
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(len_ + 0.25, 1.9, 0.5)
		cs.shape = bx
		cs.position = Vector3(x, y, z)
		body.add_child(cs)
		x += len_
	Build.join(w)


func _trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var bark := ToonMat.make(Color(0.17, 0.17, 0.18))
	var green := ToonMat.make(Color(0.24, 0.25, 0.26), 0.02)
	var snow := ToonMat.make(Color(0.62, 0.63, 0.65), 0.01)
	var stone := ToonMat.make(Color(0.38, 0.39, 0.41))
	var placed: Array[Vector2] = []
	var tries := 0
	while placed.size() < 74 and tries < 3000:
		tries += 1
		var p := Vector2(rng.randf_range(-88, 88), rng.randf_range(-100, 56))
		if rng.randf() < 0.45:           # more of them near the run, where they are passed close by
			var t := rng.randf_range(-50, 24)
			p = Vector2(run_x(t) + rng.randf_range(7.5, 15.0) * (1.0 if rng.randf() < 0.5 else -1.0), t)
		var q := on_run(p.x, p.y)
		if (absf(q.y) < 7.0 and q.x > -62.0) or on_path(p.x, p.y) < 2.6 or p.distance_to(Vector2(5, -65)) < 14.0 \
				or Vector2((p.x - BOWL.x) / 24.0, (p.y - BOWL.y) / 19.0).length() < 1.0 or p.distance_to(VAN) < 13.0:
			continue
		var near := false
		for o in placed:
			near = near or o.distance_to(p) < 3.2
		if near:
			continue
		placed.append(p)
		var n := Node3D.new()
		n.name = "Tree%d" % placed.size()
		n.position = _spot(p, -0.1)
		n.rotation = Vector3(rng.randf_range(-0.04, 0.04), rng.randf() * TAU, rng.randf_range(-0.04, 0.04))
		add_child(n)
		if rng.randf() < 0.16:
			var r := rng.randf_range(0.5, 1.1)
			n.add_child(Build.sphere(r, stone, Vector3(0, r * 0.3, 0), Vector3(1.2, 0.8, 1.0), "Rock"))
			n.add_child(Build.sphere(r * 0.8, snow, Vector3(0, r * 0.62, 0), Vector3(1.15, 0.6, 0.95), "Cap"))
			n.add_child(_pillar(r * 1.05, r * 1.6))
			Build.join(n)
			continue
		var h := rng.randf_range(4.5, 9.0)
		n.add_child(Build.cyl(0.16 + h * 0.012, h * 0.5, bark, Vector3(0, h * 0.25, 0), Vector3.ZERO, 8, "Trunk"))
		n.set_meta("h", h)
		_pines.append(n)
		var cap := Node3D.new()          # its snow by itself: it can come down (fx/SnowAnswers.gd)
		cap.name = "SnowCap"
		n.add_child(cap)
		for k in 3:
			var kr := h * lerpf(0.22, 0.10, k / 2.0)
			var y := h * (0.36 + 0.23 * k)
			n.add_child(Build.cone(kr, h * 0.34, green, Vector3(0, y, 0), Vector3.ZERO, 9, "Bough"))
			cap.add_child(Build.cone(kr * 0.72, h * 0.23, snow, Vector3(0, y + h * 0.075, 0), Vector3.ZERO, 9, "Snow"))
		n.add_child(_pillar(0.24 + h * 0.012, 3.0))
		Build.join(cap)
		Build.join(n, ["SnowCap"])


func _pillar(r: float, h: float) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = h
	cs.shape = c
	cs.position.y = h * 0.5
	b.add_child(cs)
	return b


## What rushes past: dry stalks through the snow, twigs somebody stuck along the bends.
func _twigs() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.022, 1.0, 0.022)
	mesh.material = ToonMat.make(Color(0.16, 0.15, 0.15), 0.0)
	var xfs: Array[Transform3D] = []
	for i in 420:
		var t := rng.randf_range(-58, 34)
		var p := Vector2(run_x(t) + rng.randf_range(3.6, 16.0) * (1.0 if rng.randf() < 0.5 else -1.0), t)
		if absf(on_run(p.x, p.y).y) < 3.4 or on_path(p.x, p.y) < 1.2:
			continue
		for k in rng.randi_range(2, 5):
			var h := rng.randf_range(0.18, 0.6)
			var b := Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))).scaled_local(Vector3(1, h, 1))
			xfs.append(Transform3D(b, _spot(p + Vector2(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.2, 0.2)), h * 0.42)))
	# needles and bark blown onto the run itself: they show how fast you go
	for i in 260:
		var tz := rng.randf_range(-55, 30)
		var w := Vector2(run_x(tz) + rng.randf_range(-3.6, 3.6), tz)
		xfs.append(Transform3D(Basis.from_euler(Vector3(PI * 0.5, rng.randf() * TAU, 0)).scaled_local(Vector3(rng.randf_range(1.5, 4.0), rng.randf_range(0.06, 0.24), 0.6)), _spot(w, 0.02)))
	var t := -47.0
	while t < 20.0:
		var bend := run_dx(t + 1.0) - run_dx(t - 1.0)
		var side := -signf(bend)
		var nrm := Vector2(1.0, -run_dx(t)).normalized()
		var p := Vector2(run_x(t), t) + nrm * side * rng.randf_range(4.3, 5.2)
		var h := rng.randf_range(1.0, 1.5)
		xfs.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.15, 0.15), 0, rng.randf_range(-0.15, 0.15))).scaled_local(Vector3(2.0, h, 2.0)), _spot(p, h * 0.42)))
		t += rng.randf_range(3.5, 7.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "Twigs"
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _things(b: LevelBuilder) -> void:
	var down := atan2(-run_dx(-50.0) * 0.6, -1.0)
	sledge = Sledge.new()
	add_child(sledge)
	sledge.home = Transform3D(Basis(Vector3.UP, down), _spot(SLEDGE, 0.06))
	sledge.transform = sledge.home
	answers = SnowAnswers.new()
	answers.name = "SnowAnswers"
	add_child(answers)
	answers.open.call_deferred(sledge, _pines)
	wheel = SpareWheel.new()
	wheel.name = "SpareWheel"
	b.world.add_child(wheel)
	_wheel_at = Transform3D(Basis.from_euler(Vector3(0.12, 0.5, 0)), _spot(WHEEL, 0.46))
	_wheel_at.basis = Basis.from_euler(Vector3(PI * 0.5, 0, 0))
	_wheel_at.origin.y -= 0.28
	wheel.transform = _wheel_at
	shovel = SnowShovel.new()
	shovel.name = "SnowShovel"
	b.world.add_child(shovel)
	_shovel_at = Transform3D(Basis(Vector3.UP, 0.7), _spot(Vector2(3.4, -61.4), 0.08))
	shovel.transform = _shovel_at
	SnowShovel.works_on(get_node("Terrain"), get_node("Terrain"))
	_van_at = Transform3D(Basis.looking_at(Vector3(1, 0, 0.16).normalized(), Vector3.UP), _spot(VAN, 0.8))
	b.camper_spawn = _van_at
	b.poi["camper_spawn"] = _van_at.origin
	b.poi["homestead"] = _spot(SHED)
	for k in 2:
		_starts.append(Transform3D(Basis(Vector3.UP, PI - 0.12 + 0.2 * k), _spot(Vector2(2.7 - 3.2 * k, -64.6 - 0.3 * k), 0.2)))
	b.player_spawns = _starts.duplicate()


# --- again ---------------------------------------------------------------------------

func _physics_process(_delta: float) -> void:
	if boot == null or boot.get("players") == null:
		return
	for p: PlayerRig in boot.players:
		if p.dev != null and p.seat == null and not p.phone_open and p.dev.just_pressed("recover") and p._near_upset_van() == null:
			put_back()
			return


func put_back() -> void:
	for i in 2:
		var p: PlayerRig = boot.players[i]
		p.let_go_of_everything()
	sledge.put_home()
	wheel.put_back(_wheel_at)
	wheel._roll_t = -1.0
	answers.put_back()
	shovel.put_back(_shovel_at)
	for n in get_tree().get_nodes_in_group("snow_bank"):
		n.queue_free()
	sledge._weigh()
	var van: Camper = boot.camper
	van.global_transform = _van_at
	van.linear_velocity = Vector3.ZERO
	van.angular_velocity = Vector3.ZERO
	van.reset_physics_interpolation()
	for i in 2:
		var p: PlayerRig = boot.players[i]
		p.global_transform = _starts[i]
		p.yaw = _starts[i].basis.get_euler().y
		p.pitch = 0.0
		p.eye_height = PlayerRig.STAND_HEIGHT - 0.16
		p.reset_physics_interpolation()
