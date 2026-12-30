extends RefCounted

const LateDetail := preload("res://scripts/world/LateDetail.gd")
## What the van is drawn from (List 14, 1): pieces by the part they hang on, and what each part costs in draws.


func run(pt: PlayTest) -> void:
	var c := pt.camper()
	await pt.place_player(pt.p1(), pt._on_ground(c.to_global(Vector3(5, 0, -6))), 0.0)
	await pt.look_at_point(pt.p1(), c.global_position + Vector3.UP)
	await pt.wait(4.0)                 # LateDetail takes 60 pieces a frame
	var by := {}
	var mats := {}
	var n := 0
	for g: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
		if not g.is_visible_in_tree():
			continue
		n += 1
		var up: Node = g.get_parent()
		var path := String(c.get_path_to(up))
		var key := "/".join(path.split("/").slice(0, 3))
		if not by.has(key):
			by[key] = [0, 0, 0, {}]
		by[key][0] += 1
		by[key][1] += 1 if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else 0
		by[key][2] += 1 if g.material_override != null and g.material_override.next_pass != null else 0
		if g.material_override != null:
			by[key][3][g.material_override.get_instance_id()] = true
			mats[g.material_override.get_instance_id()] = true
	var rows := by.keys()
	rows.sort_custom(func(x: String, y: String) -> bool: return by[x][0] > by[y][0])
	pt.log_line("VAN %d pieces, %d materials" % [n, mats.size()])
	for k: String in rows.slice(0, 40):
		pt.log_line("VAN   %4d pieces, %d throw a shadow, %d with an outline, %d materials: %s" % [by[k][0], by[k][1], by[k][2], by[k][3].size(), k])
	pt.check(n < 420, "the van is drawn in few pieces (%d)" % n)
	var cab := 0
	for g: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
		if LateDetail.in_cab(g) and g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			cab += 1
	pt.check(cab == 0, "nothing inside the cab throws a shadow of its own (%d)" % cab)
	await pt.shot("l14_van_draws")
