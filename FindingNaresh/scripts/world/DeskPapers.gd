class_name DeskPapers
extends RefCounted

## What lies on the desk upstairs at P2's house (List 13 no. 23), told by the things themselves: a road map somebody
## had half unfolded, its cover still showing, the real roads on it and the way to the windmill gone over in red pencil;
## and a worn journal shut on the pen that was writing in it. Beside them the pencil, a mug and its ring.

const PANEL := Vector2(0.125, 0.225)     ## m, one folded panel
const OPEN := 4                          ## panels across that lie open; the rest is still folded under the cover
const FOLD := 0.013                      ## m the creases stand up
const PX := 200                          ## pixels a panel is wide
## The part of the world the open sheet shows (x, z): from P1's home to the coast.
const SHOWS := Rect2(-1850, -350, 2300, 2070)

const PAPER := Color(0.95, 0.94, 0.90)
const INK := Color(0.20, 0.20, 0.22)
const RED := Color(0.80, 0.07, 0.06)


## Into `n`: the sheet's middle at 0, its top towards -Z, as it lies before whoever sits there.
static func map(n: Node3D) -> void:
	var w := PANEL.x * OPEN
	var x0 := -w * 0.5 - PANEL.x * 0.35
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in OPEN:
		for j in 2:
			var c: Array = []
			for e: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var u := i + e.x
				var v := j + e.y
				# mountain and valley folds in turn; the near edge has been smoothed flat, one corner lifts
				var y := 0.002 + (FOLD * (1.0 if u % 2 == 1 else 0.0)) * (1.0 - 0.35 * v) + (0.006 if v == 1 else 0.0)
				if u == 0 and v == 2:
					y += 0.018
				c.append([Vector3(x0 + u * PANEL.x, y, (v - 1) * PANEL.y), Vector2(float(u) / OPEN, v / 2.0)])
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_uv(c[k][1])
				st.add_vertex(c[k][0])
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _sheet()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.95
	mat.metallic_specular = 0.0
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	n.add_child(Build.node(st.commit(), mat, Transform3D.IDENTITY, "Sheet"))
	# still folded: a thick little stack of panels, the cover on top
	var pale := ToonMat.make(PAPER, 0.0)
	var dark := ToonMat.make(INK, 0.0)
	var stack := Node3D.new()
	stack.name = "Folded"
	stack.position = Vector3(x0 + w + PANEL.x * 0.5 - 0.004, 0, -PANEL.y * 0.5)
	n.add_child(stack)
	for k in 5:
		stack.add_child(Build.box(Vector3(PANEL.x - 0.002 * (k % 2), 0.0022, PANEL.y - 0.002), pale if k % 2 == 0 else ToonMat.make(Color(0.80, 0.79, 0.76), 0.0),
			Vector3(0.0015 * (k % 2), 0.003 + 0.0034 * k, 0), Vector3(0, 0, 0.7 * (k % 3)), "Fold"))
	stack.add_child(Build.box(Vector3(PANEL.x, 0.002, PANEL.y), dark, Vector3(0, 0.0205, 0), Vector3.ZERO, "Cover"))
	stack.add_child(Build.box(Vector3(PANEL.x * 0.84, 0.0008, 0.075), pale, Vector3(0, 0.0218, 0.045), Vector3.ZERO, "CoverBand"))
	Build.join(stack)
	for t: Array in [["ROAD", -0.072, 0.034, PAPER], ["MAP", -0.036, 0.040, PAPER], ["BESSI\nAND THE COAST", 0.045, 0.0135, INK]]:
		var l := Build.label3d(t[0], Vector3(0, 0.0228, t[1]), Vector3(-90, 0, 0), t[2], t[3])
		l.outline_size = 0
		l.visibility_range_end = 12.0
		stack.add_child(l)


## The printed side: the world's own roads and river, a grid, and the way out in red pencil.
static func _sheet() -> ImageTexture:
	var size := Vector2i(PX * OPEN, int(PX * 2 * PANEL.y / PANEL.x))
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
	img.fill(PAPER)
	var k := Vector2(size) / SHOWS.size
	var thin := Color(0.80, 0.80, 0.78)
	# woods as grey patches, so that it looks like land
	for y in range(0, size.y, 4):
		for x in range(0, size.x, 4):
			var wx := SHOWS.position.x + x / k.x
			var wz := SHOWS.position.y + y / k.y
			if sin(wx * 0.0061 + 1.3 * sin(wz * 0.0043)) + sin(wz * 0.0083 + wx * 0.0021) > 0.75:
				img.fill_rect(Rect2i(x, y, 4, 4), Color(0.86, 0.87, 0.85))
	for m in range(1, 8):
		img.fill_rect(Rect2i(size.x * m / 8, 0, 1, size.y), thin)
		img.fill_rect(Rect2i(0, size.y * m / 8, size.x, 1), thin)
	if Landscape.river != null:
		_line(img, Landscape.river, 0, -1, k, 15, Color(0.70, 0.73, 0.76))
	var net := Landscape.network
	if net != null:
		for r: Route in net.roads:
			_line(img, r, 0, -1, k, 9, INK)
		for r: Route in net.roads:
			_line(img, r, 0, -1, k, 4, Color(0.98, 0.98, 0.96) if r.surface != "gravel" else Color(0.70, 0.70, 0.69))
		if net.by_name.has("home_lane"):
			var lane := net.road("home_lane")
			var home := int(lane.nearest(LevelBuilder.P2_HOME.x, LevelBuilder.P2_HOME.z)["index"])
			_line(img, lane, home, -1, k, 7, RED)
			var end := (Vector2(lane.end_point().x, lane.end_point().z) - SHOWS.position) * k
			for a in 150:       # the pencil went round it one and a half times
				var t := TAU * 1.6 * a / 150.0
				var q := end + Vector2(cos(t), sin(t) * 0.9) * (34.0 + 3.0 * sin(t * 0.6))
				img.fill_rect(Rect2i(int(q.x) - 3, int(q.y) - 3, 6, 6), RED)
			var at := (Vector2(LevelBuilder.P2_HOME.x, LevelBuilder.P2_HOME.z) - SHOWS.position) * k
			img.fill_rect(Rect2i(int(at.x) - 9, int(at.y) - 9, 18, 18), INK)      # the house
	img.fill_rect(Rect2i(0, 0, size.x, 5), INK)
	img.fill_rect(Rect2i(0, size.y - 5, size.x, 5), INK)
	img.fill_rect(Rect2i(0, 0, 5, size.y), INK)
	# worn white where it has been folded for years
	for i in range(1, OPEN):
		img.fill_rect(Rect2i(PX * i - 1, 0, 3, size.y), Color(0.99, 0.99, 0.98) if i % 2 else Color(0.72, 0.71, 0.69))
	img.fill_rect(Rect2i(0, size.y / 2 - 1, size.x, 3), Color(0.72, 0.71, 0.69))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _line(img: Image, r: Route, from: int, to: int, k: Vector2, px: int, c: Color) -> void:
	var last := r.point_count() if to < 0 else to
	for i in range(from, last, 2):
		var p := r.point(i)
		var q := (Vector2(p.x, p.z) - SHOWS.position) * k
		if q.x > -px and q.y > -px and q.x < img.get_width() + px and q.y < img.get_height() + px:
			img.fill_rect(Rect2i(int(q.x) - px / 2, int(q.y) - px / 2, px, px), c)


## Into `n`: the book lies on 0, its spine to the left (-X).
static func journal(n: Node3D) -> void:
	var hide := ToonMat.make(Color(0.17, 0.16, 0.16), 0.004)
	var worn := ToonMat.make(Color(0.47, 0.45, 0.43), 0.0)
	var pages := ToonMat.make(Color(0.90, 0.88, 0.82), 0.0)
	var old := ToonMat.make(Color(0.74, 0.72, 0.66), 0.0)
	var steel := ToonMat.make(Color(0.80, 0.81, 0.83), 0.0)
	var red := ToonMat.make(RED, 0.0)
	var w := 0.185
	var h := 0.255
	var still := Node3D.new()
	n.add_child(still)
	still.add_child(Build.box(Vector3(w, 0.004, h), hide, Vector3(0, 0.002, 0), Vector3.ZERO, "Back"))
	for k in 9:      # swollen with damp and things stuck in: no two leaves lie quite even
		still.add_child(Build.box(Vector3(w - 0.014 - 0.003 * (k % 3), 0.0034, h - 0.012 - 0.002 * ((k * 2) % 3)), pages if k % 3 else old,
			Vector3(0.001 * (k % 2), 0.0062 + 0.0036 * k, 0), Vector3(0, 0.5 * (k % 3) - 0.5, 0), "Leaves"))
	still.add_child(Build.box(Vector3(0.007, 0.044, h), hide, Vector3(-w * 0.5, 0.022, 0), Vector3.ZERO, "Spine"))
	# a photo and a slip sticking out at the top
	still.add_child(Build.box(Vector3(0.055, 0.001, 0.05), steel, Vector3(0.03, 0.024, -h * 0.5 - 0.008), Vector3(0, 7, 0), "Photo"))
	# the pen it was shut on: the cover does not close over it
	var pen := Node3D.new()
	pen.position = Vector3(0.075, 0.043, 0.045)
	pen.rotation_degrees = Vector3(0, 24, 0)
	still.add_child(pen)
	pen.add_child(Build.cyl(0.0052, 0.125, hide, Vector3.ZERO, Vector3(0, 0, 90), 10, "Pen"))
	pen.add_child(Build.cyl(0.0056, 0.012, steel, Vector3(0.012, 0, 0), Vector3(0, 0, 90), 10, "PenRing"))
	pen.add_child(Build.box(Vector3(0.036, 0.002, 0.003), steel, Vector3(0.040, 0.006, 0), Vector3.ZERO, "PenClip"))
	var lid := Node3D.new()
	lid.position = Vector3(-w * 0.5, 0.041, 0)
	lid.rotation_degrees.z = 5.5
	still.add_child(lid)
	lid.add_child(Build.box(Vector3(w, 0.004, h), hide, Vector3(w * 0.5, 0.002, 0), Vector3.ZERO, "Cover"))
	for e: Vector2 in [Vector2(w - 0.013, -h * 0.5 + 0.013), Vector2(w - 0.013, h * 0.5 - 0.013)]:      # corners rubbed bare
		lid.add_child(Build.box(Vector3(0.027, 0.0046, 0.027), worn, Vector3(e.x, 0.0022, e.y), Vector3.ZERO, "Corner"))
	lid.add_child(Build.box(Vector3(0.115, 0.0008, 0.062), pages, Vector3(w * 0.5, 0.0044, -0.045), Vector3(0, -1.5, 0), "Label"))
	# the ribbon, and the strap undone beside it
	still.add_child(Build.box(Vector3(0.009, 0.0012, 0.075), red, Vector3(-0.03, 0.022, h * 0.5 + 0.030), Vector3(14, 6, 0), "Ribbon"))
	still.add_child(Build.box(Vector3(0.075, 0.002, 0.014), worn, Vector3(w * 0.5 + 0.034, 0.002, 0.05), Vector3(0, -18, 0), "Strap"))
	Build.join(still)
	var l := Build.label3d("JOURNAL", Vector3(w * 0.5, 0.0054, -0.045), Vector3(-90, 0, 1.5), 0.024, INK)
	l.outline_size = 0
	l.visibility_range_end = 12.0
	lid.add_child(l)


## Left by whoever sat here: a red pencil by the map, a mug and the ring it made, a wrapped sweet. `top`: the desk's top.
static func left_behind(decor: Node3D, top: float) -> void:
	var red := ToonMat.make(RED, 0.0)
	var wood := ToonMat.make(Color(0.82, 0.79, 0.72), 0.0)
	var ink := ToonMat.make(INK, 0.0)
	var pencil := Node3D.new()
	pencil.position = Vector3(-3.47, top + 0.005, -3.21)
	pencil.rotation_degrees.y = 34.0
	decor.add_child(pencil)
	pencil.add_child(Build.cyl(0.0045, 0.14, red, Vector3.ZERO, Vector3(0, 0, 90), 6, "Pencil"))
	pencil.add_child(Build.cone(0.0045, 0.016, wood, Vector3(-0.078, 0, 0), Vector3(0, 0, 90), 6, "PencilTip"))
	decor.add_child(Build.cyl(0.040, 0.095, ToonMat.make(Color(0.90, 0.90, 0.91), 0.004), Vector3(-3.17, top + 0.048, -3.62), Vector3.ZERO, 18, "Mug"))
	decor.add_child(Build.cyl(0.034, 0.002, ink, Vector3(-3.17, top + 0.0955, -3.62), Vector3.ZERO, 18, "Tea"))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.035
	ring.outer_radius = 0.040
	decor.add_child(Build.node(ring, ToonMat.make(Color(0.36, 0.35, 0.36), 0.0), Transform3D(Basis.from_scale(Vector3(1, 0.1, 1)), Vector3(-3.24, top + 0.001, -3.50)), "MugRing"))
