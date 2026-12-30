extends RefCounted
## The outside made bigger and rougher with the same face (List 14, 29): only pictures, the hull, the seats, the doors and the
## wheels' places stay as they were. And the check for two faces in one plane (`shared`, point 4).

static var found: Array[String] = []       ## what `shared` found, filled only in a test run

const LIFT := 0.13               ## m the roof's middle and the rack stand higher


static func dress(van: Node3D, g: Node3D, rack: Node3D) -> void:
	var white := ToonMat.make(Color(0.93, 0.93, 0.94))
	var black := ToonMat.make(Color(0.13, 0.13, 0.15))
	var steel := ToonMat.make(Color(0.62, 0.64, 0.67), 0.012, 0.4)
	# a raised roof under the rack
	g.add_child(Build.box(Vector3(1.84, 0.15, 4.72), white, Vector3(0, 2.765, 0.30), Vector3.ZERO, "HighRoof"))
	for s: float in [-1.0, 1.0]:
		g.add_child(Build.cyl(0.075, 4.72, white, Vector3(s * 0.92, 2.763, 0.30), Vector3(90, 0, 0), 12, "HighRoofEdge"))
	rack.position.y += LIFT
	for s: float in [-1.0, 1.0]:
		# wide flares outside the arches, bolted on
		for wz: float in [-1.95, 1.95]:
			for k in range(2 if wz < 0.0 else 0, 11):      # in front it ends above the jack's mark and its arrow
				var ang := PI * (float(k) + 0.5) / 11.0
				var turn := Vector3(90.0 - rad_to_deg(ang), 0, 0)
				g.add_child(Build.box(Vector3(0.17, 0.09, 0.225), black, Vector3(s * 1.315, 0.655 + sin(ang) * 0.555, wz + cos(ang) * 0.70), turn, "Flare"))
				if k % 2 == 1:
					g.add_child(Build.box(Vector3(0.02, 0.035, 0.035), steel, Vector3(s * 1.402, 0.655 + sin(ang) * 0.555, wz + cos(ang) * 0.70), turn, "FlareBolt"))
		# the rear bumper's corners, the step stays free between them
		g.add_child(Build.box(Vector3(0.40, 0.25, 0.30), black, Vector3(s * 1.00, 0.575, 3.075), Vector3.ZERO, "RearBumper"))
		# the front bumper's ends turn up
		g.add_child(Build.box(Vector3(0.26, 0.20, 0.30), black, Vector3(s * 1.045, 0.985, -3.90), Vector3.ZERO, "BumperHorn"))
	# a steel plate under the nose
	g.add_child(Build.box(Vector3(1.30, 0.05, 0.50), steel, Vector3(0, 0.535, -3.78), Vector3(-28, 0, 0), "SkidPlate"))
	if " ".join(OS.get_cmdline_user_args()).contains("l14_van"):
		found = shared(g)


## Boxes under `root` with a face in the same plane, facing the same way, in different colours, one over the other: they flicker.
static func shared(root: Node3D, near := 0.0025) -> Array[String]:
	var all: Array = []
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if not m.mesh is BoxMesh or not m.is_visible_in_tree():
			continue
		var xf := Transform3D.IDENTITY
		var up: Node = m
		while up != root:
			xf = (up as Node3D).transform * xf
			up = up.get_parent()
		var square := true
		for v: Vector3 in [xf.basis.x, xf.basis.y, xf.basis.z]:
			var q := v.normalized().abs()
			square = square and maxf(q.x, maxf(q.y, q.z)) > 0.99999
		if square:
			all.append([m, xf * m.mesh.get_aabb()])
	var out: Array[String] = []
	for i in all.size():
		for j in i:
			var a: AABB = all[i][1]
			var b: AABB = all[j][1]
			if _mat(all[i][0]) == _mat(all[j][0]):
				continue
			for ax in 3:
				var u := (ax + 1) % 3
				var w := (ax + 2) % 3
				if minf(a.end[u], b.end[u]) - maxf(a.position[u], b.position[u]) < 0.01 or minf(a.end[w], b.end[w]) - maxf(a.position[w], b.position[w]) < 0.01:
					continue
				for side in 2:
					var pa: float = a.end[ax] if side == 1 else a.position[ax]
					var pb: float = b.end[ax] if side == 1 else b.position[ax]
					if absf(pa - pb) < near:
						out.append("%s / %s at %s%s %.3f, y %.2f, z %.2f" % [all[i][0].name, all[j][0].name, "-+"[side], "xyz"[ax], pa, a.get_center().y, a.get_center().z])
	return out


static func _mat(m: MeshInstance3D) -> Material:
	return m.material_override if m.material_override != null else m.mesh.surface_get_material(0)
