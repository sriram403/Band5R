class_name SlippedLoad
extends RefCounted

## Why the truck of the first jam stands there (List 14, 11 and 12): its load has slid to one side, a strap has snapped,
## and a heap of ploughed snow at the edge hides the road before it from the driver.


## An open deck in place of the box, the crates leaning over the side the players come from. Before the parts are joined.
static func onto(n: Node3D) -> void:
	for c in n.get_children():
		var nm := String(c.name)
		if c is MeshInstance3D and (nm.begins_with("Box") or nm.begins_with("Band") or nm.begins_with("DoorBar") \
				or (absf((c as Node3D).position.z - 3.09) < 0.03 and absf((c as Node3D).position.y - 2.02) < 0.03)):
			n.remove_child(c)
			c.free()
	var dark := ToonMat.make(Color(0.13, 0.13, 0.15))
	var steel := ToonMat.make(Color(0.55, 0.56, 0.59))
	var pale := ToonMat.make(Color(0.80, 0.80, 0.82))
	var grey := ToonMat.make(Color(0.44, 0.44, 0.47))
	var red := ToonMat.make(Color(0.86, 0.08, 0.08))
	n.add_child(Build.box(Vector3(2.15, 0.16, 4.25), steel, Vector3(0, 0.99, 0.96), Vector3.ZERO, "Deck"))
	n.add_child(Build.box(Vector3(2.10, 1.15, 0.08), steel, Vector3(0, 1.64, -1.10), Vector3.ZERO, "HeadBoard"))
	# the front stack still stands, its strap over it
	n.add_child(Build.box(Vector3(1.55, 0.80, 1.05), pale, Vector3(-0.18, 1.47, -0.42), Vector3(0, 3, 0), "Crate"))
	n.add_child(Build.box(Vector3(1.30, 0.62, 0.95), grey, Vector3(-0.10, 2.18, -0.42), Vector3(0, -4, 0), "Crate"))
	n.add_child(Build.box(Vector3(1.36, 0.03, 0.09), red, Vector3(-0.10, 2.505, -0.42), Vector3(0, -4, 0), "Strap"))
	# the back ones have gone over to the right, out over the edge of the deck
	n.add_child(Build.box(Vector3(1.50, 0.85, 1.15), grey, Vector3(0.42, 1.60, 0.95), Vector3(0, 14, -13), "Crate"))
	n.add_child(Build.box(Vector3(1.20, 0.70, 1.00), pale, Vector3(0.62, 2.28, 1.00), Vector3(6, 24, -24), "Crate"))
	n.add_child(Build.box(Vector3(1.10, 0.75, 1.05), pale, Vector3(0.50, 1.52, 2.30), Vector3(0, -17, -16), "Crate"))
	# the snapped strap: one end on the deck, one hanging down over the side
	n.add_child(Build.box(Vector3(0.03, 0.95, 0.09), red, Vector3(1.18, 0.62, 1.68), Vector3(7, 0, 0), "Strap"))
	n.add_child(Build.box(Vector3(1.15, 0.02, 0.09), red, Vector3(-0.42, 1.09, 1.70), Vector3(0, 21, 0), "Strap"))
	n.add_child(Build.box(Vector3(0.12, 0.10, 0.12), dark, Vector3(1.18, 0.13, 1.74), Vector3.ZERO, "Hook"))


## The heap on his left, right before his nose, higher than his eyes; off the lane, so that nobody has to drive round it.
static func heap(j: JunctionJam, from: float) -> Node3D:
	var n := Node3D.new()
	n.name = "SnowHeap"
	j.turning.road_side().add_child(n)
	var mat := SnowMat.make(Color(0.70, 0.71, 0.74), 0.0, 0.95, 0.0, "cull_disabled")
	for q: Array in [[0.6, 5.9, 1.3, 1.9], [2.6, 6.3, 1.9, 3.1], [5.2, 6.5, 2.1, 3.5], [8.0, 6.3, 1.8, 2.8], [10.0, 6.0, 1.3, 1.7]]:
		var at := j.spot(from + float(q[0]), float(q[1]))
		n.add_child(Build.sphere(1.0, mat, at, Vector3(float(q[2]), float(q[3]), float(q[2])), "Lump"))
		var b := Build.solid_cyl(float(q[2]) * 0.85, float(q[3]), mat, at + Vector3.UP * float(q[3]) * 0.4, Vector3.ZERO, "Core")
		for m in b.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).visible = false
		n.add_child(b)
	return n
