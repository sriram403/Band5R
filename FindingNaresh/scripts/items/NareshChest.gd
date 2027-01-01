class_name NareshChest
extends Carryable

## The first chest (design/CHESTS.md): heavy, an N on the lid, shut, no keyhole. Only Naresh will open it, one day.
## Alone you lug it, two together walk with it.

const SIZE := Vector3(0.78, 0.46, 0.50)


func _ready() -> void:
	item_name = "old chest"
	kind = "naresh_chest"
	mass = 26.0
	two_handed = true
	var wood := ToonMat.make(Color(0.20, 0.20, 0.21), 0.012)
	var iron := ToonMat.make(Color(0.06, 0.06, 0.07), 0.01)
	add_child(Build.box(Vector3(SIZE.x, 0.32, SIZE.z), wood, Vector3(0, 0.16, 0), Vector3.ZERO, "Body"))
	add_child(Build.box(Vector3(SIZE.x + 0.03, 0.14, SIZE.z + 0.03), wood, Vector3(0, 0.39, 0), Vector3.ZERO, "Lid"))
	for x: float in [-0.27, 0.27]:
		add_child(Build.box(Vector3(0.07, SIZE.y + 0.02, SIZE.z + 0.05), iron, Vector3(x, SIZE.y * 0.5, 0), Vector3.ZERO, "Band"))
	var n := Build.label3d("N", Vector3(0, SIZE.y + 0.015, 0), Vector3(-90, 0, 0), 0.34, Color(0.93, 0.93, 0.94))
	n.outline_size = 0
	add_child(n)
	var front := Build.label3d("N", Vector3(0, 0.2, SIZE.z * 0.5 + 0.012), Vector3.ZERO, 0.26, Color(0.93, 0.93, 0.94))
	front.outline_size = 0
	add_child(front)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = SIZE
	cs.shape = sh
	cs.position = Vector3(0, SIZE.y * 0.5, 0)
	add_child(cs)
	super._ready()


func speed_factor() -> float:
	return 0.48 if holders.size() < 2 else 0.85


func label() -> String:
	return "old chest (shut, no keyhole)"
