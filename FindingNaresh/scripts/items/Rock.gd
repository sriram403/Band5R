extends Carryable

## A loose rock, fist and a half big: picked up and thrown like anything else.
## Heavy enough to go through a window. (No class_name: preload it.)
## A rough broken stone, no two alike, snow on its top (the user, 2026-12-30: it did not look like a rock).

const GREY := Color(0.52, 0.53, 0.56)
const CUTS := 9                  ## flat faces broken off it


static func create(size := 1.0, turn := 0.0, col := GREY, snow := true) -> Carryable:
	var r: Carryable = (load("res://scripts/items/Rock.gd") as GDScript).new()
	r.item_name = "rock"
	r.kind = "rock"
	r.mass = 2.4 * size
	r.angular_damp = 3.0
	var lump := MeshInstance3D.new()
	lump.name = "Lump"
	lump.mesh = _stone(size, turn, col, snow)
	r.add_child(lump)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()      # flat-sided, so it stays where it lies
	sh.size = Vector3(0.22, 0.15, 0.18) * size
	cs.shape = sh
	r.add_child(cs)
	return r


## A ball with pieces broken off along flat planes; each face catches the light by itself.
static func _stone(size: float, turn: float, col: Color, snow: bool) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%.2f %.2f" % [size, turn])
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 16
	ball.rings = 9
	var cuts: Array[Plane] = [Plane(Vector3.DOWN, 0.70)]        # what it lies on
	for i in CUTS:
		var a := TAU * float(i) / CUTS + rng.randf_range(-0.3, 0.3)
		cuts.append(Plane(Vector3(cos(a), rng.randf_range(-0.7, 1.0), sin(a)).normalized(), rng.randf_range(0.60, 0.88)))
	var arr := ball.get_mesh_arrays()
	var from: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var half := Vector3(0.150, 0.112, 0.120) * size
	var pts := PackedVector3Array()
	for v in from:
		var k := 1.0
		for c in cuts:
			var d := c.normal.dot(v)
			if d > 0.01:
				k = minf(k, c.d / d)
		pts.append(Basis(Vector3.UP, turn) * (v * k * half))
	var stone := SurfaceTool.new()
	var white := SurfaceTool.new()
	for st: SurfaceTool in [stone, white]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var capped := false
	for t in range(0, index.size(), 3):
		var a := pts[index[t]]
		var b := pts[index[t + 1]]
		var c := pts[index[t + 2]]
		var n := (c - a).cross(b - a)
		if n.length() < 1e-7:
			continue
		n = n.normalized()
		for p: Vector3 in [a, b, c]:
			stone.set_normal(n)
			stone.add_vertex(p)
		if snow and n.y > 0.62:
			capped = true
			for p: Vector3 in [a, b, c]:
				white.set_normal(Vector3.UP)
				white.add_vertex(p * Vector3(0.94, 1.0, 0.94) + Vector3.UP * 0.014 * size)
	var out := stone.commit()
	out.surface_set_material(0, ToonMat.make(col, 0.0))
	if capped:
		white.commit(out)
		out.surface_set_material(1, ToonMat.make(Color(0.96, 0.97, 0.99), 0.0))
	return out


## It lies on a floor drawn over the ground, not half sunk in it.
func _solid() -> void:
	super._solid()
	collision_mask |= DRAWN
