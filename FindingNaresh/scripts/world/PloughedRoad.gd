class_name PloughedRoad
extends Node3D

## A road or a drive cleared by a snow plough, so that it can be read from the driver's seat and on foot (List 13 no. 26):
## a snow bank along each edge, a rim of pale slush where the asphalt ends, dark wheel tracks, and snow poles, which give
## way to the van and stand up again. The snow has no body: you wade through it.
##   PloughedRoad.lay(b, "name", road, from, to, gaps)     along any Route, sample to sample
##   PloughedRoad.lay_drive(b, "name", line)               along a line of points on the ground (a drive, a mountain track)
## One mesh with its own colours for every PIECE samples, and one for its poles: two draws, gone in the distance.

const PIECE := 60                 ## samples (2 m) in one mesh
const FOOT := 4.85                ## m from a road's middle to the foot of its bank
const BANK := Vector2(2.3, 0.50)  ## width and height by a road ...
const DRIVE_BANK := Vector2(1.5, 0.40)   ## ... and by a drive
const POLE_EVERY := 9             ## samples
const POLE_H := 1.25
const DRIVE_HALF := 2.3
const SEEN := 420.0               ## m
const NEAR := 30.0                ## m from the van: poles that may be under it

const SNOW := Color(0.92, 0.94, 0.97)
const SLUSH := Color(0.72, 0.74, 0.77)
const DARK := Color(0.20, 0.20, 0.225)
const TRACK := Color(0.155, 0.155, 0.175)

static var _mat: StandardMaterial3D = null

## Each piece: {"at", "poles": feet, "bend": 0..1.45 each, "mm"}
var pieces: Array[Dictionary] = []
var _st: SurfaceTool = null
var _n := 0
var _poles: Array[Vector3] = []


## `gaps`: [place, metres]: no bank there (a drive's mouth, a forecourt). Other roads and the traffic's turnings are left open.
static func lay(b, nm: String, road: Route, from: int, to: int, gaps: Array = []) -> PloughedRoad:
	var me := PloughedRoad.new()
	me.name = nm
	b.world.add_child(me)
	var lift := 0.075 + 0.004 * maxi(0, b.network.roads.find(road))      # as LevelBuilder lifts the roads, over the paint
	var a := maxi(1, from)
	var end := mini(road.point_count() - 2, to)
	var open := [_open(b.network, road, a, end, -1.0, gaps), _open(b.network, road, a, end, 1.0, gaps)]
	while a < end:
		var z := mini(a + PIECE, end)
		me._begin()
		for off: float in [-2.85, -1.25, 1.25, 2.85]:
			var rows: Array = []
			for i in range(a, z + 1):
				var r := road.right(i)
				var p := road.point(i) + Vector3.UP * lift
				rows.append([p + r * (off - 0.22), p + r * (off + 0.22)])
			me._skin(rows, TRACK)
		for s in 2:
			var side := -1.0 if s == 0 else 1.0
			var feet: Array = []
			var rim: Array = []
			for i in range(a, z + 2):
				if i <= z and not (open[s] as Dictionary).has(i):
					var out := road.right(i) * side
					var p := road.point(i)
					feet.append([_down(p + out * FOOT), out, _ends(open[s], i, from, to)])
					rim.append([p + out * (Landscape.ROAD_HALF - 0.12 + 0.10 * sin(i * 1.3)) + Vector3.UP * lift, p + out * (FOOT + 0.25) + Vector3.UP * (lift - 0.03)])
					if i % POLE_EVERY == 4 and i < z:
						me._poles.append(_down(p + out * (FOOT + 1.0)))
					continue
				me._bank(feet, BANK)
				me._skin(rim, SLUSH)
				feet = []
				rim = []
		me._finish()
		a = z
	return me


## `line`: points on the ground from the house to the road, the last ones at the asphalt's edge.
static func lay_drive(b, nm: String, line: Array, bank_from: int) -> PloughedRoad:
	var me := PloughedRoad.new()
	me.name = nm
	b.world.add_child(me)
	me._begin()
	# where it runs onto the road it lies under the road's own surface: two dark layers there flickered (List 14, 4)
	var on := func(q: Vector3, up: float) -> Vector3:
		return _down(q, up if float(b.network.nearest(q.x, q.z)["dist"]) > Landscape.ROAD_HALF else 0.03)
	var last := line.size() - 1
	var road: Array = []
	var wheels := [[], []]
	var rims := [[], []]
	var banks := [[], []]
	for i in line.size():
		var p: Vector3 = line[i]
		var d: Vector3 = (line[mini(i + 1, last)] as Vector3) - (line[maxi(i - 1, 0)] as Vector3)
		var side := Vector3(d.x, 0, d.z).normalized().cross(Vector3.UP)
		var wide := DRIVE_HALF + 2.6 * smoothstep(last - 7.0, last, i)      # it opens out where it meets the road
		var row: Array = []
		for k in 7:
			row.append(on.call(p + side * lerpf(-wide, wide, k / 6.0), 0.085))
		road.append(row)
		for s in 2:
			var o := side * (-1.0 if s == 0 else 1.0)
			wheels[s].append([on.call(p + o * 0.62, 0.115), on.call(p + o * 1.06, 0.115)])
			rims[s].append([on.call(p + o * (wide - 0.42 + 0.10 * sin(i * 1.7 + s)), 0.13), on.call(p + o * (wide + 0.12), 0.11)])
			var clear := true               # neither edge of the bank on the road it comes out on
			for m: float in [wide, wide + DRIVE_BANK.x]:
				var q := p + o * m
				clear = clear and float(b.network.nearest(q.x, q.z)["dist"]) > Landscape.ROAD_HALF + 0.5
			if i >= bank_from and i < last - 3 and clear:
				banks[s].append([_down(p + o * wide), o, minf(1.0, minf(i - bank_from, last - 4 - i) / 2.0)])
				if (i - bank_from) % 8 == 3:
					me._poles.append(_down(p + o * (wide + 0.75)))
	me._skin(road, DARK)
	for s in 2:
		me._skin(wheels[s], TRACK)
		me._skin(rims[s], SLUSH)
		me._bank(banks[s], DRIVE_BANK)
	me._finish()
	return me


static func _down(p: Vector3, up := 0.0) -> Vector3:
	return Vector3(p.x, Landscape.ground(p.x, p.z) + up, p.z)


## Where nothing may lie on this side: samples of a gap, of another road or of a turning the traffic uses.
static func _open(net: RoadNetwork, road: Route, a: int, z: int, side: float, gaps: Array) -> Dictionary:
	var out := {}
	for i in range(a, z + 1):
		var p := road.point(i) + road.right(i) * side * 6.0
		var free := false
		for g: Array in gaps:
			free = free or Vector2(p.x - g[0].x, p.z - g[0].z).length() < float(g[1])
		for r: Route in net.roads:
			free = free or (r != road and float(r.nearest(p.x, p.z)["dist"]) < 9.0)
		for k in LevelBuilder.TURNINGS:
			var t: Array = LevelBuilder.TURNINGS[k]
			free = free or (t[0] == road.name and float(t[2]) == side and absi(int(t[1]) - i) < 14)
		if free:
			out[i] = true
	return out


## 0..1: a bank runs out flat before a gap and at the ends of the stretch, not where two pieces meet.
static func _ends(open: Dictionary, i: int, from: int, to: int) -> float:
	for k in 5:
		if open.has(i - k) or open.has(i + k) or i - k <= from or i + k >= to:
			return maxf(0.0, (k - 1) / 4.0)
	return 1.0


static func _rough(x: float, z: float) -> float:
	return sin(x * 2.3 + 1.7 * sin(z * 1.9)) * 0.5 + sin(z * 3.1 + x * 1.3) * 0.3 + sin(x * 6.1 - z * 5.3) * 0.2


## `feet`: [foot on the road's side, away from the road, 0..1 of its height] each. Steep where the blade cut, soft behind.
func _bank(feet: Array, size: Vector2) -> void:
	var rows: Array = []
	for f: Array in feet:
		var p: Vector3 = f[0]
		var h := size.y * (0.85 + 0.25 * _rough(p.x * 0.45, p.z * 0.45) + 0.12 * _rough(p.x * 1.5, p.z * 1.7)) * float(f[2])
		var row: Array = []
		for c: Vector2 in [Vector2(0.0, 0.0), Vector2(0.13, 0.62), Vector2(0.30, 1.0), Vector2(0.52, 0.86), Vector2(0.76, 0.38), Vector2(1.0, 0.0)]:
			row.append(_down(p + (f[1] as Vector3) * size.x * c.x, (h + 0.08) * c.y - 0.06))
		rows.append(row)
	_skin(rows, SNOW)


func _begin() -> void:
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_n = 0


## A surface through rows of points, facing up whichever way the rows run.
func _skin(rows: Array, c: Color) -> void:
	if rows.size() < 2:
		return
	var w: int = rows[0].size()
	for i in rows.size():
		for k in w:
			var along: Vector3 = (rows[mini(i + 1, rows.size() - 1)][k] as Vector3) - (rows[maxi(i - 1, 0)][k] as Vector3)
			var across: Vector3 = (rows[i][mini(k + 1, w - 1)] as Vector3) - (rows[i][maxi(k - 1, 0)] as Vector3)
			var n := along.cross(across).normalized()
			_st.set_color(c)
			_st.set_normal(n if n.y >= 0.0 else -n)
			_st.add_vertex(rows[i][k])
	for i in rows.size() - 1:
		for k in w - 1:
			var a := _n + i * w + k
			# front faces up (clockwise from above), or the light falls on the wrong side of it
			var u: Vector3 = (rows[i + 1][k + 1] as Vector3) - (rows[i][k] as Vector3)
			var v: Vector3 = (rows[i][k + 1] as Vector3) - (rows[i + 1][k] as Vector3)
			for t: int in ([a, a + 1, a + w + 1, a, a + w + 1, a + w] if u.cross(v).y > 0.0 else [a, a + w + 1, a + 1, a, a + w, a + w + 1]):
				_st.add_index(t)
	_n += rows.size() * w


static func _paint() -> StandardMaterial3D:
	if _mat == null:
		_mat = ToonMat.make(Color.WHITE, 0.0, 0.98).duplicate()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _mat


func _finish() -> void:
	var mesh := _st.commit()
	_st = null
	if mesh.get_surface_count() == 0:
		return
	var mid := mesh.get_aabb().get_center()
	var mi := Build.node(mesh, _paint(), Transform3D.IDENTITY, "Ploughed")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = SEEN
	add_child(mi, true)
	if _poles.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _pole()
	mm.instance_count = _poles.size()
	var bend := PackedFloat32Array()
	bend.resize(_poles.size())
	for i in _poles.size():
		mm.set_instance_transform(i, Transform3D(Basis(), _poles[i]))
	var mp := MultiMeshInstance3D.new()
	mp.name = "Poles"
	mp.multimesh = mm
	mp.material_override = _paint()
	mp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mp.visibility_range_end = SEEN
	add_child(mp, true)
	pieces.append({"at": mid, "reach": mesh.get_aabb().size.length() * 0.5 + NEAR, "poles": _poles.duplicate(), "bend": bend, "mm": mm})
	_poles.clear()


## White with a black band near the top; six sides.
static func _pole() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for part: Array in [[0.0, POLE_H - 0.30, SNOW], [POLE_H - 0.30, POLE_H - 0.08, Color(0.08, 0.08, 0.09)], [POLE_H - 0.08, POLE_H, SNOW]]:
		for k in 7:
			var a := TAU * k / 6.0
			for y: float in [part[0], part[1]]:
				st.set_color(part[2])
				st.set_normal(Vector3(cos(a), 0, sin(a)))
				st.add_vertex(Vector3(cos(a) * 0.04, y, sin(a) * 0.04))
		for k in 6:
			for t: int in [0, 1, 3, 0, 3, 2]:
				st.add_index(n + k * 2 + t)
		n += 14
	return st.commit()


## The van lays the poles down as it goes over them; they come up again slowly.
func _physics_process(delta: float) -> void:
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van == null:
		return
	var inv := van.global_transform.affine_inverse()
	for e in pieces:
		if van.global_position.distance_to(e["at"]) > float(e["reach"]):
			continue
		var bend: PackedFloat32Array = e["bend"]
		var feet: Array = e["poles"]
		var changed := false
		for i in feet.size():
			var l: Vector3 = inv * (feet[i] as Vector3)
			var under := absf(l.x) < 1.3 and absf(l.z) < 3.2 and absf(l.y) < 2.0
			if not under and bend[i] <= 0.0:
				continue
			bend[i] = move_toward(bend[i], 1.42 if under else 0.0, delta * (10.0 if under else 0.8))
			changed = true
			var way := van.global_basis.z if van.linear_velocity.dot(van.global_basis.z) > 0.0 else -van.global_basis.z
			way = Vector3(way.x, 0, way.z).normalized()
			(e["mm"] as MultiMesh).set_instance_transform(i, Transform3D(Basis(Vector3.UP.cross(way).normalized(), bend[i]), feet[i]))
		if changed:
			e["bend"] = bend
