extends RefCounted
## The shape of the van's cover: sewn to fit it, down over the nose, up the windscreen, over the roof rack, and
## hanging in folds to a hem above the wheels' middle. In the van's body frame. (No class_name: preload it.)

const HALF := 1.32            ## m from the middle to the sides
const FRONT := -4.12
const BACK := 3.45
const ROUND := 0.30           ## corner radius seen from above
const HEM := 0.58
const SHOULDER := 2.72        ## above this it narrows over the rack
## [z, height] along the middle
const TOP := [[-4.12, 1.60], [-3.92, 1.77], [-3.45, 1.86], [-3.24, 2.00], [-3.08, 2.86], [-2.86, 3.08], [-2.62, 3.14], [-2.15, 3.40], [2.45, 3.43],
	[2.80, 3.36], [3.05, 2.95], [3.45, 2.80]]

static var _mesh: ArrayMesh


static func top_at(z: float) -> float:
	for k in TOP.size() - 1:
		if z <= float(TOP[k + 1][0]):
			return lerpf(TOP[k][1], TOP[k + 1][1], clampf((z - float(TOP[k][0])) / (float(TOP[k + 1][0]) - float(TOP[k][0])), 0.0, 1.0))
	return TOP[-1][1]


## The pockets over the outside mirrors (VanMirrors), the right one on the wing, the left one from the roof: (how far up
## into it, 0..1; its top).
static func _pocket(x: float, z: float) -> Vector2:
	if Plant.on("old_mirrors"):
		return Vector2.ZERO
	if x > 0.0:
		return Vector2(1.0 - smoothstep(0.10, 0.42, Vector2(x - clampf(x, 0.74, 1.11), z + 4.05).length()), 2.17)
	return Vector2(1.0 - smoothstep(0.10, 0.42, Vector2(x - clampf(x, -1.20, -0.94), z - clampf(z, -3.55, -3.0)).length()), 2.72)


static func _half_at(z: float) -> float:
	var d := minf(z - FRONT, BACK - z)
	if d >= ROUND:
		return HALF
	var k := 1.0 - clampf(d / ROUND, 0.0, 1.0)
	return HALF - ROUND + ROUND * sqrt(1.0 - k * k)


## The outline from above, once round: [point, way out, metres along].
static func _outline() -> Array:
	var out := []
	var corners := [[Vector2(HALF - ROUND, FRONT + ROUND), -90.0], [Vector2(HALF - ROUND, BACK - ROUND), 0.0],
		[Vector2(-HALF + ROUND, BACK - ROUND), 90.0], [Vector2(-HALF + ROUND, FRONT + ROUND), 180.0]]
	var pts := []
	for e in corners:
		for k in 9:
			var a := deg_to_rad(float(e[1]) + 90.0 * k / 8.0)
			pts.append([(e[0] as Vector2) + Vector2(cos(a), sin(a)) * ROUND, Vector2(cos(a), sin(a))])
	pts.append(pts[0])
	var run := 0.0
	for k in pts.size() - 1:
		var a: Vector2 = pts[k][0]
		var b: Vector2 = pts[k + 1][0]
		var l := a.distance_to(b)
		var n := maxi(1, int(ceil(l / 0.08)))
		for i in n:
			out.append([a.lerp(b, float(i) / n), (pts[k][1] as Vector2).lerp(pts[k + 1][1], float(i) / n).normalized(), run + l * i / n])
		run += l
	out.append([pts[0][0], pts[0][1], run])
	return out


static func mesh() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	# the skirt
	var ring := _outline()
	const ROWS := 12
	var total: float = ring[-1][2]
	for e in ring:
		var p: Vector2 = e[0]
		var o: Vector2 = e[1]
		var s: float = float(e[2]) / total * TAU
		var pocket := _pocket(p.x, p.y)
		var high := 0.0                    # its edge lies on the top's; where that is steep, a little over it, or the seam gapes
		for near: float in [-0.05, 0.0, 0.05]:
			var z := clampf(p.y - o.y * 0.05 + near, FRONT, BACK)
			var at := _pocket(p.x, z)
			var y := minf(top_at(z), SHOULDER) + 0.02
			high = maxf(high, lerpf(y, maxf(y, at.y), at.x))
		# whole numbers of folds, so the two ends meet
		var fold := 0.5 + 0.5 * sin(s * 23.0 + 1.4 * sin(s * 5.0))
		var fine := 0.5 + 0.5 * sin(s * 51.0 + 2.0 * sin(s * 3.0))
		for r in ROWS + 1:
			var v := float(r) / ROWS
			var loose := pow(1.0 - v, 0.8)
			var out := loose * (0.105 * fold * fold + 0.025 * fine) - 0.05 * smoothstep(0.90, 1.0, v)
			var fore := out + 0.09 * pocket.x * smoothstep(0.3, 0.8, v)      # over the glass in front
			var y := lerpf(HEM + 0.025 * sin(s * 23.0), high, v)
			st.add_vertex(Vector3(p.x + o.x * out, y, p.y + o.y * fore))
	var w := ROWS + 1
	for k in ring.size() - 1:
		for r in ROWS:
			var a := k * w + r
			for i: int in [a, a + w, a + 1, a + w, a + w + 1, a + 1]:
				st.add_index(i)
	# the top
	var base := ring.size() * w
	const LONG := 100
	const WIDE := 26
	st.set_smooth_group(1)
	for i in LONG + 1:
		var z := lerpf(FRONT, BACK, float(i) / LONG)
		var hw := _half_at(z) - 0.05
		var top := top_at(z)
		var low := minf(top, SHOULDER)
		for j in WIDE + 1:
			var u := lerpf(-1.0, 1.0, float(j) / WIDE)
			var up := smoothstep(0.0, 0.24, 1.0 - absf(u))
			# it hangs a little between the things on the rack, and creases towards the edge
			var sag := 0.055 * pow(sin(z * 2.3 + 0.6), 2.0) * up * (1.0 - 0.5 * u * u) if top > 3.2 else 0.012 * sin(u * 9.0 + z * 4.0) * up
			var crease := 0.018 * sin(z * 17.0) * (1.0 - up)
			var y := lerpf(low, top, up) + 0.03 * up - sag + crease
			var pocket := _pocket(u * hw, z)
			st.add_vertex(Vector3(u * hw, lerpf(y, maxf(y, pocket.y), pocket.x), z - 0.09 * pocket.x * smoothstep(-3.95, FRONT, z)))
	for i in LONG:
		for j in WIDE:
			var a := base + i * (WIDE + 1) + j
			for k: int in [a, a + 1, a + WIDE + 1, a + WIDE + 1, a + 1, a + WIDE + 2]:
				st.add_index(k)
	st.generate_normals()
	_mesh = st.commit()
	return _mesh
