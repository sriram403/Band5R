class_name Turning
extends RefCounted

## A side turning off the lane that goes down into an underground road: where the
## ordinary cars come from and go to (the user, 2026-12-23: at a shed they queued
## "like zombies"). One gravel track, square off the lane, bending away behind a
## thicket, then a concrete ramp between two walls into a dark tunnel mouth.
## Table: `LevelLayout.TURNINGS`. Only traffic uses it: `Keeper` stops the players
## softly in front of the ramp. The ground grid (5 m) is too coarse for a cutting,
## so it is dug wide and deep (`Route.tunnel`) and `_earth` lays the land back over
## it, up to the walls.

const STEP := 0.5                 ## m between two points of a driven line
const LEAD := 8                   ## samples from the mouth where a car leaves or joins its lane
const SLOT := 8.0                 ## m between cars standing on the track
const BESIDE := 1.6               ## m left of the middle that everybody keeps on the track
const RAMP := 28                  ## the track's sample where the ramp starts
const RAMP_M := 34.0              ## its length ...
const DEPTH := 5.0                ## ... and how deep it goes
const MOUTH := 44                 ## the sample of the tunnel mouth
const HALF := 3.4                 ## m from the middle to the walls
const CLEAR := 3.9                ## m under the tunnel's roof
const BLACK := 14.0               ## m inside the mouth where nothing can be seen any more
const SINK := 0.35                ## the dug ground lies this far under the concrete floor
const HEIGHT_BAR := 3.6

var key := ""
var road: Route
var track: Route
var i := 0                        ## the lane's sample at its mouth
var side := 1.0                   ## +1 right of the lane's own direction
var moving: TrafficCar            ## the one driving in now
var leaving: TrafficCar           ## the one driving out: they pass each other (two cars wide since 2026-12-25)
var parked: Array[TrafficCar] = []
var _lines := {}
var narrow := false               ## one car wide (snow on both sides): in and out down the middle, one at a time (KnotPuzzle)
var _root: Node3D


## The tracks are roads like any other: the ground, the trees and the map know them.
static func lay(b) -> void:
	for k in b.TURNINGS:
		var row: Array = b.TURNINGS[k]
		var r: Route = b.network.road(row[0])
		var at := r.point(row[1])
		var out := r.right(row[1]) * float(row[2])
		out.y = 0.0
		out = out.normalized()
		var on := r.forward(row[1]) * float(row[3])
		on.y = 0.0
		on = on.normalized()
		var pts := PackedVector2Array()
		for q in [[3.4, 0.0], [16.0, 0.0], [30.0, 5.0], [42.0, 18.0], [49.0, 36.0], [52.0, 52.0], [53.0, 70.0], [53.0, 92.0]]:
			var p: Vector3 = at + out * float(q[0]) + on * float(q[1])
			pts.append(Vector2(p.x, p.z))
		var t: Route = b._road("turning_" + String(k), pts, at.y, NAN, "gravel")
		t.tunnel.resize(t.point_count())
		t.tunnel.fill(0)
		for j in range(RAMP, t.point_count()):
			var s := float(j - RAMP) * Route.SAMPLE_SPACING
			t.points[j].y -= DEPTH * smoothstep(0.0, RAMP_M, s) + _sunk(j)
			t.tunnel[j] = 1
		_tangents(t)


static func _sunk(j: int) -> float:
	return SINK * smoothstep(0.0, 6.0, float(j - RAMP) * Route.SAMPLE_SPACING)


static func _tangents(t: Route) -> void:
	for j in t.point_count():
		t.forwards[j] = t._tangent(j)


static func open(b, k: String) -> Turning:
	var row: Array = b.TURNINGS[k]
	var t := Turning.new()
	t.key = k
	t.road = b.network.road(row[0])
	t.i = row[1]
	t.side = row[2]
	t.track = b.network.road("turning_" + k)
	t._build(b, float(row[3]))
	for d: int in [1, -1]:            # now, not when the first car needs it: 13 ms each, a stutter
		t.line(d, true)
		t.line(d, false)
	return t


func _build(b, bend: float) -> void:
	var root := Node3D.new()
	root.name = "Turning_" + key
	var out := road.right(i) * side
	out.y = 0.0
	root.transform = Transform3D(Basis.looking_at(out.normalized(), Vector3.UP), road.point(i))
	b.world.add_child(root)
	_root = b.world
	# the ground is dug: from here on the track is the ramp's floor, for the cars too
	if not track.has_meta("floor"):
		track.set_meta("floor", true)
		for j in range(RAMP, track.point_count()):
			track.points[j].y += _sunk(j)
		_tangents(track)
	var ramp := Node3D.new()
	ramp.name = "Ramp_" + key
	b.world.add_child(ramp)
	_concrete(ramp)
	_earth(ramp)
	_height_bar(ramp)
	var keeper := Keeper.new()
	keeper.name = "Keeper"
	keeper.turning = self
	ramp.add_child(keeper)
	# growth in the bend, between the lane and the ramp
	var on := road.forward(i) * bend
	on.y = 0.0
	var mid := road.point(i) + out.normalized() * 30.0 + on.normalized() * 21.0
	Build.join(Thicket.grow(b.world, mid, 4.5, 5200 + i, "Thicket_" + key))


## The land beside and over the cutting, as it was before it was dug: the same sum
## as Landscape's, without this track.
func _land(p: Vector3) -> float:
	var n := Landscape.natural_height(p.x, p.z)
	var on := road.nearest(p.x, p.z)
	return lerpf(float(on["height"]), n, smoothstep(Landscape.FLAT_RADIUS, Landscape.BLEND_RADIUS, float(on["dist"])))


## Any row across the ramp, also past the track's end: [middle of the floor, right].
func _row(j: int) -> Array:
	var n := track.point_count()
	var r := track.right(j)
	var p := track.point(j)
	if j >= n:
		var f := Vector3(r.z, 0.0, -r.x)
		p += f * float(j - n + 1) * Route.SAMPLE_SPACING
	return [p, r]


## Top of the earth in row `j`, `x` m right of the middle.
func _earth_top(j: int, x: float) -> float:
	var row := _row(j)
	var p: Vector3 = row[0] + (row[1] as Vector3) * x
	var h := _land(p) + 0.06
	# heaped over the tunnel where the land is too low to cover it
	var over := float((_row(maxi(j, MOUTH))[0] as Vector3).y) + CLEAR + 0.5
	h = maxf(h, over - 0.3 * maxf(0.0, absf(x) - HALF - 1.0) - 0.45 * float(maxi(MOUTH - j, 0)) * Route.SAMPLE_SPACING)
	# at the ramp's top it comes up out of the ground that is there
	var ground := Landscape.ground(p.x, p.z)
	h = lerpf(ground - 0.12, h, smoothstep(0.0, 10.0, float(j - RAMP) * Route.SAMPLE_SPACING))
	if absf(x) > 16.0:
		h = maxf(h, ground + 0.04)
	if absf(x) > 20.0:
		h = ground - 0.4
	return h


static func _quad(st: SurfaceTool, faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ca := Color.WHITE, cb := Color.WHITE) -> void:
	# a-b is one end, d-c the other
	for v in [[a, ca], [b, ca], [c, cb], [a, ca], [c, cb], [d, cb]]:
		st.set_color(v[1])
		st.add_vertex(v[0])
		faces.append(v[0])


static func _solid(root: Node3D, st: SurfaceTool, faces: PackedVector3Array, mat: Material, nm: String) -> void:
	st.generate_normals()
	root.add_child(Build.node(st.commit(), mat, Transform3D.IDENTITY, nm))
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	var body := StaticBody3D.new()
	body.name = nm + "Body"
	body.add_child(cs)
	root.add_child(body)


## The ramp's floor, the two walls that hold the earth, the face over the mouth
## and the tunnel, which goes from grey to black.
func _concrete(root: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var faces := PackedVector3Array()
	var up := Vector3.UP
	for j in range(RAMP, MOUTH):
		var a := _row(j)
		var c := _row(j + 1)
		var pa: Vector3 = a[0]
		var pc: Vector3 = c[0]
		var ra: Vector3 = a[1]
		var rc: Vector3 = c[1]
		var lift := up * 0.05
		_quad(st, faces, pa - ra * HALF + lift, pa + ra * HALF + lift, pc + rc * HALF + lift, pc - rc * HALF + lift)
		for s: float in [-1.0, 1.0]:
			var ta := up * (_wall_top(j, s) - pa.y)
			var tc := up * (_wall_top(j + 1, s) - pc.y)
			var ia := pa + ra * HALF * s
			var ic := pc + rc * HALF * s
			var oa := pa + ra * (HALF + 0.4) * s
			var oc := pc + rc * (HALF + 0.4) * s
			_quad(st, faces, ia - up * 0.6, ia + ta, ic + tc, ic - up * 0.6)
			_quad(st, faces, ia + ta, oa + ta, oc + tc, ic + tc)
			_quad(st, faces, oa + ta, oa - up * 0.6, oc - up * 0.6, oc + tc)
			if j == RAMP:
				_quad(st, faces, ia - up * 0.6, oa - up * 0.6, oa + ta, ia + ta)
	# the face over the mouth, a little proud of the walls
	var m := _row(MOUTH)
	var p: Vector3 = m[0]
	var r: Vector3 = m[1]
	var f := Vector3(r.z, 0.0, -r.x)
	var top := maxf(maxf(_wall_top(MOUTH, -1.0), _wall_top(MOUTH, 1.0)), p.y + CLEAR + 1.3) - p.y
	for z: float in [-0.25, 0.35]:
		var q := p + f * z
		_quad(st, faces, q - r * (HALF + 0.6) + up * CLEAR, q + r * (HALF + 0.6) + up * CLEAR, q + r * (HALF + 0.6) + up * top, q - r * (HALF + 0.6) + up * top)
	for y: float in [CLEAR, top]:
		var q := p + up * y
		_quad(st, faces, q - r * (HALF + 0.6) - f * 0.25, q + r * (HALF + 0.6) - f * 0.25, q + r * (HALF + 0.6) + f * 0.35, q - r * (HALF + 0.6) + f * 0.35)
	for s: float in [-1.0, 1.0]:
		var q := p + r * (HALF + 0.6) * s
		_quad(st, faces, q - f * 0.25 + up * CLEAR, q + f * 0.35 + up * CLEAR, q + f * 0.35 + up * top, q - f * 0.25 + up * top)
	var grey := ToonMat.make(Color(0.62, 0.63, 0.65), 0.0).duplicate() as StandardMaterial3D
	grey.cull_mode = BaseMaterial3D.CULL_DISABLED
	_solid(root, st, faces, grey, "Concrete")

	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	faces = PackedVector3Array()
	var last := track.point_count() - 1
	for j in range(MOUTH, last):
		var a := _row(j)
		var c := _row(j + 1)
		var ends := []
		for e in [a, c]:
			var q: Vector3 = e[0]
			var w: Vector3 = (e[1] as Vector3) * HALF
			ends.append([q - w + up * 0.05, q + w + up * 0.05, q + w + up * CLEAR, q - w + up * CLEAR])
		var ca := _gloom(j)
		var cc := _gloom(j + 1)
		for k in 4:
			var n := (k + 1) % 4
			_quad(st, faces, ends[0][k], ends[0][n], ends[1][n], ends[1][k], ca, cc)
	_sheet(st, faces, float(last - MOUTH) * Route.SAMPLE_SPACING - 0.1, Color.BLACK)
	var dark := ToonMat.flat(Color.WHITE)
	dark.vertex_color_use_as_albedo = true
	dark.vertex_color_is_srgb = true
	dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	_solid(root, st, faces, dark, "Tunnel")
	# the dark itself, in sheets: a car driving in fades and is gone
	for e in [[5.0, 0.30], [7.0, 0.35], [9.0, 0.45], [11.0, 0.60], [BLACK, 1.0]]:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_sheet(st, PackedVector3Array(), e[0], Color.WHITE)
		var veil := ToonMat.flat(Color(0, 0, 0, e[1]))
		veil.cull_mode = BaseMaterial3D.CULL_DISABLED
		if float(e[1]) < 1.0:
			veil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var mi := Build.node(st.commit(), veil, Transform3D.IDENTITY, "Dark")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)


## A sheet across the whole tunnel, `s` m inside its mouth.
func _sheet(st: SurfaceTool, faces: PackedVector3Array, s: float, c: Color) -> void:
	var at := s / Route.SAMPLE_SPACING
	var a := _row(MOUTH + int(at))
	var b := _row(MOUTH + int(at) + 1)
	var p := (a[0] as Vector3).lerp(b[0], at - floorf(at))
	var w := (a[1] as Vector3) * HALF
	_quad(st, faces, p - w, p + w, p + w + Vector3.UP * CLEAR, p - w + Vector3.UP * CLEAR, c, c)


func _gloom(j: int) -> Color:
	var g := 0.34 * pow(1.0 - smoothstep(0.0, 10.0, float(j - MOUTH) * Route.SAMPLE_SPACING), 1.5)
	return Color(g, g, g * 1.04)


## A parapet above the earth, so nobody walks off the edge.
func _wall_top(j: int, s: float) -> float:
	var low := maxf(_earth_top(j, (HALF + 0.4) * s), (_row(j)[0] as Vector3).y)
	return low + lerpf(0.12, 0.95, smoothstep(0.0, 8.0, float(j - RAMP) * Route.SAMPLE_SPACING))


## The land laid back over the dug ground: up to the walls beside the ramp, right
## over the tunnel, out to where the ground was left alone.
func _earth(root: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var xs := [-21.0, -17.0, -14.0, -11.0, -7.0, -HALF - 0.3, HALF + 0.3, 7.0, 11.0, 14.0, 17.0, 21.0]
	var rows := track.point_count() + 11
	var pts := []
	for j in range(RAMP, rows):
		var row := _row(j)
		var line := PackedVector3Array()
		for x: float in xs:
			var p: Vector3 = row[0] + (row[1] as Vector3) * x
			p.y = _earth_top(j, x)
			if j == rows - 1:
				p.y = Landscape.ground(p.x, p.z) - 0.4
			line.append(p)
		pts.append(line)
	for k in pts.size() - 1:
		for x in xs.size() - 1:
			if xs[x] == -HALF - 0.3 and k + RAMP < MOUTH:
				continue             # the ramp itself, open to the sky
			var quad := [pts[k][x], pts[k][x + 1], pts[k + 1][x + 1], pts[k + 1][x]]
			for v: int in [0, 2, 1, 0, 3, 2]:
				var p: Vector3 = quad[v]
				st.set_color(Landscape._ground_color(p.x, p.z, p.y, 0.0, 1e9, 1e9, false))
				st.add_vertex(p)
				faces.append(p)
	var mat := SnowMat.make(Color(0.6, 0.6, 0.6), 0.0, 0.95, 0.0, "cull_disabled").duplicate() as ShaderMaterial
	mat.set_shader_parameter("use_vcol", true)
	mat.set_shader_parameter("vcol_mask", true)
	_solid(root, st, faces, mat, "Earth")


## What a driver reads before going down: a height bar and whose road it is.
func _height_bar(root: Node3D) -> void:
	var f := track.forward(RAMP)
	f.y = 0.0
	var bar := Node3D.new()
	bar.name = "HeightBar"
	bar.transform = Transform3D(Basis.looking_at(f.normalized(), Vector3.UP), track.point(RAMP))
	root.add_child(bar)
	var white := ToonMat.make(Color(0.92, 0.92, 0.93))
	var black := ToonMat.make(Color(0.10, 0.10, 0.11))
	for s: float in [-1.0, 1.0]:
		bar.add_child(Build.solid_box(Vector3(0.16, HEIGHT_BAR + 1.0, 0.16), black, Vector3(s * (HALF + 0.2), HEIGHT_BAR * 0.5 - 0.3, 0.0), Vector3.ZERO, "Post"))
	var n := 9
	var wide := (HALF + 0.2) * 2.0 / float(n)
	for k in n:
		bar.add_child(Build.box(Vector3(wide, 0.22, 0.12), black if k % 2 == 0 else white, Vector3((float(k) - float(n - 1) * 0.5) * wide, HEIGHT_BAR + 0.11, 0.0), Vector3.ZERO, "Bar"))
	bar.add_child(Build.box(Vector3(3.0, 0.9, 0.06), white, Vector3(0, HEIGHT_BAR + 0.75, 0.0), Vector3.ZERO, "Sign"))
	bar.add_child(Build.label3d("LOCAL TRAFFIC\nONLY", Vector3(0, HEIGHT_BAR + 0.75, 0.04), Vector3.ZERO, 0.32, Color(0.08, 0.08, 0.09)))


## So deep in the tunnel that nobody can see a car whose middle is there
## (`TrafficCar._seen` asks).
func dark(p: Vector3) -> bool:
	var n := track.nearest(p.x, p.z)
	return float(n["dist"]) < HALF and int(n["index"]) >= MOUTH + int(BLACK / Route.SAMPLE_SPACING) + 2


## The players don't go down there: they have a friend to find. No wall, only their
## way forward runs out over the last metres; back and sideways stay free.
class Keeper extends Node:
	const LINE := RAMP - 2            ## the sample nobody walks past
	const VAN_NOSE := 4.2             ## m from the van's origin to its nose
	const AGAIN := 12.0               ## s before the same player says it again
	const WORDS := ["Not that way. I should go and get Naresh.", "That's not the way to Naresh.", "No time for that road. Naresh is waiting."]

	var turning: Turning
	var said := {}                    ## player -> [seconds left, how often]
	var _was := {}                    ## player -> m past the line a tick ago

	func _ready() -> void:
		process_physics_priority = 20     # after the player has moved

	func _physics_process(delta: float) -> void:
		var at := turning.track.point(LINE)
		var f := turning.track.forward(LINE)
		f.y = 0.0
		f = f.normalized()
		for n in get_tree().get_nodes_in_group("player"):
			var p := n as PlayerRig
			if said.has(p):
				said[p][0] -= delta
			if p.seat != null or p.global_position.distance_squared_to(at) > 10000.0 or not _on_track(p.global_position):
				_was.erase(p)
				continue
			var s := (p.global_position - at).dot(f)
			var step := s - float(_was.get(p, s))
			var may := maxf(0.0, -s + step) * 3.0 * delta
			if s > -3.0 and step > may and step < 1.0:
				p.global_position -= f * (step - may)
				p.velocity -= f * maxf(0.0, p.velocity.dot(f) - may / delta)
				s -= step - may
				if s > -0.8:
					_say(p)
			_was[p] = s
		var van := get_tree().get_first_node_in_group("camper") as Camper
		if van == null or van.freeze or van.global_position.distance_squared_to(at) > 10000.0 or not _on_track(van.global_position):
			return
		# along the track, so that it starts braking in the bend
		var i := int(turning.track.nearest(van.global_position.x, van.global_position.z)["index"])
		var on := turning.track.forward(i)
		var left := float(LINE - i) * Route.SAMPLE_SPACING - (van.global_position - turning.track.point(i)).dot(on) - VAN_NOSE
		var v := van.linear_velocity.dot(on)
		var top := sqrt(2.0 * 3.5 * maxf(0.0, left))
		if v > top:
			van.linear_velocity -= on * minf(v - top, 9.0 * delta)
			if left < 6.0 and van.driver != null:
				_say(van.driver)

	## On the track or the ramp, not on the grass over the tunnel.
	func _on_track(p: Vector3) -> bool:
		var n := turning.track.nearest(p.x, p.z)
		return float(n["dist"]) < HALF and p.y < float(n["height"]) + 2.6

	func _say(p: PlayerRig) -> void:
		var e: Array = said.get(p, [0.0, 0])
		if float(e[0]) <= 0.0:
			p.hear("You", WORDS[int(e[1]) % WORDS.size()], 4.5)
			said[p] = [AGAIN, int(e[1]) + 1]


## The line a car drives, 0.5 m a point: from its own lane onto the track (`into`)
## or from the tunnel out to its lane. `d` is the way it goes along the lane.
func line(d: int, into: bool) -> PackedVector3Array:
	var k := d * (1 if into else -1)
	var id := "%d%s" % [d, into]
	if _lines.has(id):
		return _lines[id]
	var raw := PackedVector3Array()
	for j in range(-LEAD - 5, -4):
		raw.append(_lane(i + j * k, d))
	var a := raw[raw.size() - 1]
	var fa := road.forward(i - 5 * k) * float(k)
	var first := 5
	var z := _beside(first, into)
	var fz := track.forward(first)
	var reach := a.distance_to(z) * 0.5
	for j in range(1, 17):
		var t := float(j) / 16.0
		var p := a.bezier_interpolate(a + fa * reach, z - fz * reach, z, t)
		raw.append(p)
	for j in range(first + 1, track.point_count()):
		raw.append(_beside(j, into))
	var out := PackedVector3Array([raw[0]])
	var need := STEP
	for j in raw.size() - 1:
		var p := raw[j]
		var left := p.distance_to(raw[j + 1])
		while left >= need:
			p = p.move_toward(raw[j + 1], need)
			left -= need
			need = STEP
			out.append(p)
		need -= left
	for j in out.size():
		out[j].y = _height(out[j])
	if not into:
		out.reverse()
	_lines[id] = out
	return out


func _beside(j: int, into: bool) -> Vector3:
	return track.point(j) - track.right(j) * (0.0 if narrow else BESIDE) * (1.0 if into else -1.0)


func set_narrow(yes: bool) -> void:
	if narrow != yes:
		narrow = yes
		_lines.clear()


## Where things that belong to the side road are put (world coordinates).
func road_side() -> Node3D:
	return _root


func let_go(c: TrafficCar) -> void:
	if moving == c:
		moving = null
	if leaving == c:
		leaving = null


func _lane(at: int, d: int) -> Vector3:
	return road.point(at) - road.right(at) * TrafficCar.LANE_OFFSET * float(d)


func _height(p: Vector3) -> float:
	var on_lane := road.nearest(p.x, p.z)
	var on_track := track.nearest(p.x, p.z)
	var a := float(on_lane["height"])
	if int(on_track["index"]) < 0:
		return a + 0.05
	# between two samples: on the ramp they lie 0.4 m apart in height
	var k := int(on_track["index"])
	var f := track.forward(k)
	var h := float(on_track["height"]) + (Vector2(p.x, p.z) - Vector2(track.point(k).x, track.point(k).z)).dot(Vector2(f.x, f.z)) * f.y / maxf(0.1, Vector2(f.x, f.z).length_squared())
	return lerpf(a, h, smoothstep(3.0, 6.0, float(on_lane["dist"]))) + 0.05


## Does a car going `d` along the lane cross the other lane here?
func crosses(d: int) -> bool:
	return side * float(d) > 0.0


## May `who` drive in? Whoever comes out has his own half; the next one in follows on behind the first.
func lets_in(who: TrafficCar) -> bool:
	if narrow and leaving != null and leaving != who:
		return false
	if moving == null or moving == who:
		return true
	return moving.spur == TrafficCar.Spur.ARRIVING and moving._line_s >= 26.0 and not moving.waiting


var _asks: TrafficCar             ## stands here and finds no gap
var _ask_from := 0                ## physics frames: since when, and when last
var _ask_last := -9999


func ask(who: TrafficCar) -> void:
	var now := Engine.get_physics_frames()
	if asking() == null:
		_asks = who
		_ask_from = now
	if who == _asks:                  # one at a time, the first one first
		_ask_last = now


## Who has been standing here for a gap, or null. He looks ten times a second.
func asking() -> TrafficCar:
	if not is_instance_valid(_asks) or not _asks.active or Engine.get_physics_frames() - _ask_last > Engine.physics_ticks_per_second / 2:
		return null
	return _asks


func waited() -> float:
	return float(Engine.get_physics_frames() - _ask_from) / float(Engine.physics_ticks_per_second) * Engine.time_scale


## m `c` may still drive to stop clear of the mouth.
func stop_m(c: TrafficCar) -> float:
	return (float(i) - c.progress) * float(c.direction) * Route.SAMPLE_SPACING - 9.0 - c.body_half


## Is `c`, on the lane, one that `who` has to wait for? The same as `_lets` asks.
func in_way_of(c: TrafficCar, who: TrafficCar) -> bool:
	var merging := who.spur == TrafficCar.Spur.LEAVING
	return (c.direction == who.direction and merging) or (c.direction != who.direction and crosses(who.direction))


## Is there a gap for `who`? Merging also needs its own lane clear behind it.
func gap(who: TrafficCar, d: int, merging: bool, secs: float) -> bool:
	for c in TrafficCar._all:
		if c == who or c.route != road or not c.active or c.off_road():
			continue
		if c._gives == self and c._gives_to == who and c.speed < 5.0 and stop_m(c) > c.speed * c.speed / 9.0:
			continue                 # it slows down and lets him go
		var v := c.speed * float(c.direction)
		if not _lets(c.progress, v, d, merging, secs):
			return false
	var van := who.get_tree().get_first_node_in_group("camper") as Camper
	if van != null:
		var n := road.nearest(van.global_position.x, van.global_position.z)
		if int(n["index"]) >= 0 and float(n["dist"]) < 7.0:
			return _lets(float(n["index"]), van.linear_velocity.dot(road.forward(int(n["index"]))), d, merging, secs)
	return true


func _lets(at: float, v: float, d: int, merging: bool, secs: float) -> bool:
	var m := (float(i) - at) * Route.SAMPLE_SPACING
	if absf(m) < 8.0:
		return false
	if absf(v) < 0.8:
		return true
	var way := 1 if v > 0.0 else -1
	if not ((way == d and merging) or (way != d and crosses(d))):
		return true
	var to := m * float(way)
	return to < 0.0 or to / absf(v) > secs
