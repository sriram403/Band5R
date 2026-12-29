class_name KnotBarrier
extends Node3D

## Nobody drives round a junction that has to be solved (the user, 2026-12-25). Two parts:
##   the field's fence   there from the start: an old farm fence with bushes in it, from near the lane on both sides out
##                       into the wood, with narrow gaps for people. It ends `OPEN` m short of the lane, so that at an
##                       optional jam the van can still get round over the grass.
##   the ploughed snow   high banks along both edges of the lane and of the side road, heaped against the ends of the
##                       fence. Only once a jam that must be solved stood here (KnotEvents.set_up, out of sight); they stay.
## People climb over the snow anywhere; the van sticks in it (LevelBuilder.VAN_BLOCK along the crest).
## Everything is laid out from the lane's samples and the side road's own line, so it follows any bend and the ground.

const LONG := 58.0                ## m of lane each way
const CREST := 6.7                ## m from the lane's middle to the crest: its foot leaves 1.2 m beside a car
const FLANK := 6.0                ## the same along the side road
const OPEN := 15.0                ## m from the lane's middle where the fence begins
const DOWN := 9                   ## samples the banks go on beside the ramp: from there its walls are too high to drop in
const HIGH := 1.25
const REACH := 240.0              ## m the fence may need to the wood
const DEEP := 45.0                ## m it goes on in there: single trees at the edge stop nobody
## Across the bank, seen from its crest: [m, part of the height].
const SHAPE := [[-2.0, -0.2], [-1.15, 0.5], [-0.35, 0.97], [0.4, 1.0], [1.35, 0.52], [2.5, -0.2]]

var turning: Turning
var snow: Node3D
var _rng := RandomNumberGenerator.new()


## `lane_only`: by P1's drive, where no side road comes in: just the banks along the lane.
static func make(t: Turning, lane_only := false) -> KnotBarrier:
	var b := KnotBarrier.new()
	b.name = "KnotBarrier_" + t.key
	b.turning = t
	b._rng.seed = 8800 + t.i
	t.road_side().add_child(b)
	if lane_only:
		b._lane_snow()
		b._gate_posts()
	else:
		b._fences()
		b._snow()
	b.show_snow(false)
	return b


## Only where nobody sees it.
func show_snow(there: bool) -> void:
	snow.visible = there
	for c in snow.find_children("*", "CollisionShape3D", true, false):
		(c as CollisionShape3D).set_deferred("disabled", not there)


# --- where things are

## `x` m along the lane from the side road, `y` m to its left.
func _at(x: float, y: float) -> Vector3:
	var r := turning.road
	var s := float(turning.i) + x / Route.SAMPLE_SPACING
	var k := clampi(floori(s), 0, r.point_count() - 2)
	var p := r.point(k).lerp(r.point(k + 1), clampf(s - float(k), 0.0, 1.0)) - r.right(k).lerp(r.right(k + 1), clampf(s - float(k), 0.0, 1.0)).normalized() * y
	return Vector3(p.x, 0.0, p.z)


## The ground that is seen there, the earth beside the ramp too.
func _ground(p: Vector3) -> float:
	var h := Landscape.ground(p.x, p.z)
	var on := turning.track.nearest(p.x, p.z)
	var k := int(on["index"])
	if k >= Turning.RAMP and float(on["dist"]) < 16.0:
		h = maxf(h, turning._earth_top(k, (p - turning.track.point(k)).dot(turning.track.right(k))))
	return h


## Along the lane: +1 or -1, away from where the side road bends to.
func _free_side() -> float:
	var t := turning.track
	var f := turning.road.forward(turning.i)
	return -1.0 if (t.point(t.point_count() - 1) - t.point(4)).dot(f) > 0.0 else 1.0


## Where the fences meet the snow: [m along the lane, +1 left / -1 right of it].
func _ends() -> Array:
	return [[-7.0 * _free_side(), turning.side], [21.0 * _free_side(), -turning.side]]


# --- the fence

func _fences() -> void:
	var root := Node3D.new()
	root.name = "Field"
	add_child(root)
	for e: Array in _ends():
		var way := float(e[1])
		var from := _at(e[0], way * OPEN)
		var out := (_at(e[0], way * (OPEN + 6.0)) - from).normalized()
		var pts: Array = [from]
		var gone := 0.0
		var wood := 0.0
		var p := from
		while gone < REACH and wood < DEEP:
			var step := _rng.randf_range(13.0, 21.0)
			p = from + out * (gone + step) + out.cross(Vector3.UP) * _rng.randf_range(-3.2, 3.2)
			if _on_road(p) or Landscape.river_distance(p.x, p.z) < Landscape.RIVER_HALF + 2.0:
				break
			gone += step
			pts.append(p)
			wood = wood + step if _trees(p) >= 6 else 0.0
		print("[jam] the fence at %s, %s: %.0f m, wood %s" % [turning.key, "left" if way > 0.0 else "right", gone, wood > 0.0])
		_fence(root, pts, 9100 + turning.i * 2 + int(way))
		_bushes(root, pts)


## A road one sees there: not the lane it starts from, nor one that runs under the ground.
func _on_road(p: Vector3) -> bool:
	for r: Route in Landscape.network.roads:
		var on := r.nearest(p.x, p.z)
		if int(on["index"]) >= 0 and float(on["dist"]) < 9.0 and not r.in_tunnel(int(on["index"])):
			return true
	return false


func _trees(p: Vector3) -> int:
	var n := 0
	for list: Array[Transform3D] in [Landscape.scatter_pines, Landscape.scatter_blobs]:
		for x in list:
			if absf(x.origin.x - p.x) < 13.0 and absf(x.origin.z - p.z) < 13.0:
				n += 1
	return n


## In pieces: every now and then a gap a person slips through and a van does not.
func _fence(root: Node3D, pts: Array, no: int) -> void:
	var piece: Array = [pts[0]]
	for k in range(1, pts.size()):
		var a: Vector3 = pts[k - 1]
		var b: Vector3 = pts[k]
		var f := (b - a).normalized()
		if k % 2 == 1:
			var g := a.lerp(b, _rng.randf_range(0.4, 0.6))
			piece.append(g - f * 0.65)
			Build.join(Fence.build(root, piece, no + k * 7, "Fence%d" % k))
			piece = [g + f * 0.65]
		piece.append(b)
	if piece.size() > 1:
		Build.join(Fence.build(root, piece, no, "FenceEnd"))


## What grows up in a fence nobody mows: here thick, there nothing, and not in the gaps.
func _bushes(root: Node3D, pts: Array) -> void:
	var green := [SnowMat.tree(Color(0.30, 0.46, 0.20), 0.012), SnowMat.tree(Color(0.25, 0.37, 0.19), 0.012), SnowMat.tree(Color(0.37, 0.40, 0.24), 0.012)]
	var all := Node3D.new()
	all.name = "Growth"
	root.add_child(all)
	for k in range(1, pts.size()):
		var a: Vector3 = pts[k - 1]
		var b: Vector3 = pts[k]
		var f := (b - a).normalized()
		for clump in _rng.randi_range(1, 2):
			var u := _rng.randf_range(0.04, 0.3) if clump == 0 else _rng.randf_range(0.72, 0.96)
			for n in _rng.randi_range(2, 5):
				var p := a.lerp(b, u) + f * _rng.randf_range(-1.6, 1.6) + f.cross(Vector3.UP) * _rng.randf_range(-0.8, 0.8)
				var s := _rng.randf_range(0.4, 0.95)
				p.y = _ground(p) + s * 0.35
				all.add_child(Build.sphere(s, green[_rng.randi() % 3], p, Vector3(1.2, _rng.randf_range(0.7, 1.15), 1.0), "Bush"))
	Build.join(all)


# --- the snow

const GATE := -6.0                 ## m along the lane: the middle of P1's gate (KnotGate.GATE_X)

## Two posts and a bit of fence each: the van fits through, and past the cars before them it doesn't.
func _gate_posts() -> void:
	var white := ToonMat.make(Color(0.93, 0.93, 0.94))
	var black := ToonMat.make(Color(0.09, 0.09, 0.10))
	var root := Node3D.new()
	root.name = "Gate"
	add_child(root)
	for e: float in [-1.0, 1.0]:
		var p := _at(GATE + e * 3.1, -CREST - 0.6)
		p.y = _ground(p)
		root.add_child(Build.solid_box(Vector3(0.34, 1.7, 0.34), white, p + Vector3.UP * 0.85, Vector3.ZERO, "GatePost"))
		root.add_child(Build.box(Vector3(0.42, 0.14, 0.42), black, p + Vector3.UP * 1.76, Vector3.ZERO, "Cap"))
		var q := _at(GATE + e * 7.6, -CREST - 0.9)
		q.y = _ground(q)
		Build.join(Fence.build(root, [p, q], 77 + int(e), "Wing"))


func _lane_snow() -> void:
	snow = Node3D.new()
	snow.name = "Snow"
	add_child(snow)
	# opposite the gate in one go, from past the side road the cars come out of; on the gate's side up to its posts
	for e: Array in [[1.0, -13.0, 36.0], [-1.0, GATE - 40.0, GATE - 5.5], [-1.0, GATE + 5.5, 36.0]]:
		var line := PackedVector3Array()
		var x := float(e[1])
		while x <= float(e[2]):
			line.append(_at(x, float(e[0]) * CREST))
			x += 2.0
		_bank(line, float(e[0]) + x * 0.1, true, float(e[0]))


func _snow() -> void:
	snow = Node3D.new()
	snow.name = "Snow"
	add_child(snow)
	var s := turning.side
	var left := PackedVector3Array()            # the edge opposite the side road, in one go
	var x := -LONG
	while x <= LONG:
		left.append(_at(x, s * CREST))
		x += 2.0
	_bank(left, s, true, s)
	for e: float in [-1.0, 1.0]:                # the other edge, round the corner and down beside the side road
		var line := PackedVector3Array()
		x = LONG
		while x >= 13.0:
			line.append(_at(e * x, -s * CREST))
			x -= 2.0
		var t := turning.track
		var way := signf(t.right(4).dot(turning.road.forward(turning.i))) * e
		for k in range(5, Turning.RAMP + DOWN):
			line.append(t.point(k) + t.right(k) * way * FLANK)
		for soft in 2:                          # the corner, as the plough leaves it
			var was := line.duplicate()
			for k in range(1, line.size() - 1):
				line[k] = (was[k - 1] + was[k] * 2.0 + was[k + 1]) / 4.0
		_bank(line, e * 3.0, true, e * s)
	for e: Array in _ends():                    # and heaped against the ends of the fence
		var line := PackedVector3Array()
		var y := CREST + 0.6
		while y < OPEN + 3.5:
			line.append(_at(float(e[0]) + 0.5 * sin(y), float(e[1]) * y))
			y += 1.5
		_bank(line, float(e[1]) * 5.0, false)


## One bank along `line`, a row every metre. `inner`: the lane is on its right (+1) or left (-1): there the van stops
## at the foot already, else it squeezed past between the cars and the crest. Thrown up by a plough, load by load: no two metres alike.
func _bank(line: PackedVector3Array, odd: float, thins := true, inner := 0.0) -> void:
	var far := PackedFloat32Array([0.0])
	for k in line.size():
		line[k].y = 0.0
		if k > 0:
			far.append(far[k - 1] + line[k].distance_to(line[k - 1]))
	var long := far[far.size() - 1]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var faces := PackedVector3Array()
	var shut := StaticBody3D.new()
	shut.name = "Deep"
	shut.collision_layer = LevelBuilder.VAN_BLOCK
	shut.collision_mask = 0
	snow.add_child(shut)
	var clods := Node3D.new()
	clods.name = "Clods"
	snow.add_child(clods)
	var mat := SnowMat.make(Color(0.80, 0.81, 0.84), 0.0, 0.95, 0.0, "cull_disabled")
	var noise := FastNoiseLite.new()
	noise.seed = int(turning.i * 10 + odd * 3.0)
	noise.frequency = 0.16
	var before: Array = []
	var last := Vector3.ZERO
	var k := 0
	var rows := int(long)
	for n in rows + 1:
		var s := minf(float(n) * long / float(rows), long - 0.01)
		while far[k + 1] < s:
			k += 1
		var f := (line[k + 1] - line[k]).normalized()
		var r := Vector3(-f.z, 0.0, f.x)
		var p := line[k].lerp(line[k + 1], (s - far[k]) / maxf(0.01, far[k + 1] - far[k]))
		var lump := 1.0 + 0.32 * noise.get_noise_1d(s) + 0.16 * noise.get_noise_1d(s * 4.0 + 300.0)
		var ends := smoothstep(-0.5, 7.0, s) * smoothstep(-0.5, 7.0, long - s) if thins else 1.0
		var row: Array = []
		for q: Array in SHAPE:
			var side := float(q[0])
			var v := p + r * (side * (0.85 + 0.15 * lump) + 0.16 * noise.get_noise_2d(s * 3.0, side * 9.0))
			var up := float(q[1])
			v.y = _ground(v) + (up * HIGH * lump * ends * (1.0 + 0.22 * noise.get_noise_2d(s * 5.0, side * 14.0 + 80.0)) if up > 0.0 else up)
			row.append(v)
		if not before.is_empty():
			for m in SHAPE.size() - 1:
				Turning._quad(st, faces, before[m], before[m + 1], row[m + 1], row[m])
		before = row
		if n % 2 == 0:
			var here := Vector3(p.x, _ground(p), p.z)
			if n > 0 and ends > 0.45:
				var cs := CollisionShape3D.new()
				var box := BoxShape3D.new()
				box.size = Vector3(0.7 + 1.1 * absf(inner), 3.4, here.distance_to(last) + 0.35)
				cs.shape = box
				cs.transform = Transform3D(Basis.looking_at((here - last).normalized(), Vector3.UP), (here + last) * 0.5 + Vector3.UP * 0.9 + r * inner * 0.55)
				shut.add_child(cs)
			last = here
		if _rng.randf() < 0.3 * ends:             # frozen lumps that rolled off the crest
			var c := p + r * _rng.randf_range(-1.5, 2.6)
			var z := _rng.randf_range(0.10, 0.30)
			var top := maxf(0.0, 1.0 - absf(c.distance_to(p)) / 1.9) * HIGH * lump * ends
			c.y = _ground(c) + top + z * 0.2
			var ball := SphereMesh.new()
			ball.radius = z
			ball.height = z * 1.5
			ball.radial_segments = 6
			ball.rings = 3
			clods.add_child(Build.node(ball, mat, Transform3D(Basis.from_euler(Vector3(_rng.randf() * 3.0, _rng.randf() * 6.0, 0.0)), c), "Clod"))
	Turning._solid(snow, st, faces, mat, "Bank")
	Build.join(clods)
