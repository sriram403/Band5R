extends RefCounted
## List 16, 2 and List 17, 1 (door mirrors on the doors, the rear one in the middle): all three mirrors in the driver's picture, in every split, size and field of view, nothing before them, and
## what they show. GYM=traffic_yard. Fails with the old ones: ARGS="--method-fixture=old_mirrors".

const NAMES := ["left", "right", "rear-view"]
const EDGE := 0.02                ## of the picture stays free round every glass
const LEAST := [Vector2(50, 90), Vector2(36, 60), Vector2(80, 26)]      ## px, on the smallest window; the far one is 2.4 m away, as in a real van
const CAR_PX := 14.0              ## a car 10 m behind is at least this wide on the screen
const TURN := 25.0                ## deg the driver looks aside

const VD := preload("res://scripts/vehicle/VanDamage.gd")

var pt: PlayTest
var c: Camper
var p: PlayerRig
var tris: Array = []              ## [name, faces in the van's body frame]


func _rect(cam: Camera3D, g: MeshInstance3D) -> Rect2:
	var s := (g.mesh as QuadMesh).size * 0.5
	var out := Rect2()
	for k in 4:
		var at := g.global_transform * Vector3(s.x * (1 if k % 2 == 0 else -1), s.y * (1 if k < 2 else -1), 0)
		if cam.is_position_behind(at):
			return Rect2(-9999, -9999, 1, 1)
		var q := cam.unproject_position(at)
		out = Rect2(q, Vector2.ZERO) if k == 0 else out.expand(q)
	return out


## Real pixels a unit of the view's own measure has.
func _sharp() -> float:
	var v := p.cam.get_viewport() as SubViewport
	return float(v.size.x) / v.get_visible_rect().size.x


func _inside(r: Rect2) -> bool:
	var px := p.cam.get_viewport().get_visible_rect().size
	return Rect2(px * EDGE, px * (1.0 - 2.0 * EDGE)).encloses(r)


func _clear_glass(m: Material) -> bool:
	return m is BaseMaterial3D and (m as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED


## Every triangle of the van the driver's camera draws, but see-through glass, the wipers and the mirrors' own quads.
func _collect() -> void:
	tris.clear()
	var inv := c._body_root.global_transform.affine_inverse()
	for n in c.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if m is MistPane and (m as MistPane).mist <= 0.35:      # breath on the glass (2027-01-01): a thin veil, the heater clears it
			continue
		if m.mesh == null or not m.is_visible_in_tree() or m in c.mirrors.glasses or (p.cam.cull_mask & m.layers) == 0 or String(c.get_path_to(m)).contains("Wipers"):
			continue
		var xf := inv * m.global_transform
		for s in m.mesh.get_surface_count():
			var mat := m.material_override if m.material_override != null else m.get_active_material(s)
			if _clear_glass(mat):
				continue
			var a := m.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: Variant = a[Mesh.ARRAY_INDEX]
			var f := PackedVector3Array()
			if ix == null or (ix as PackedInt32Array).is_empty():
				for q in v:
					f.append(xf * q)
			else:
				for i: int in ix:
					f.append(xf * v[i])
			tris.append([String(m.name), f])


## What of the van stands between two places in its body frame.
func _between(a: Vector3, b: Vector3) -> String:
	for t: Array in tris:
		var f: PackedVector3Array = t[1]
		for i in range(0, f.size() - 2, 3):
			if Geometry3D.segment_intersects_triangle(a, b, f[i], f[i + 1], f[i + 2]) != null:
				return t[0]
	return ""


func _free(why: String) -> void:
	_collect()
	var inv := c._body_root.global_transform.affine_inverse()
	var eye := inv * p.cam.global_position
	for k in 3:
		var g: MeshInstance3D = c.mirrors.glasses[k]
		var s := (g.mesh as QuadMesh).size * 0.48
		var hidden := []
		for i in 11 * 21:                  # 2 cm apart: a rod is 3 cm thick
			var at := inv * (g.global_transform * Vector3(s.x * (i % 11 - 5) * 0.2, s.y * (i / 11 - 10) * 0.1, 0.004))
			var by := _between(eye, at)
			if by != "":
				hidden.append("%s at %d,%d" % [by, i % 11, i / 11])
		pt.check(hidden.is_empty(), "%s: nothing between the driver's eye and the %s mirror %s" % [why, NAMES[k], hidden])


func _cases() -> void:
	var b := pt.boot
	for px: Vector2i in [Vector2i(2560, 1440), Vector2i(1600, 900)]:
		pt.get_window().size = px
		await pt.wait(0.3)
		for l: int in [Boot.Layout.SOLO, Boot.Layout.SIDE_BY_SIDE, Boot.Layout.STACKED]:
			for add: float in [-10.0, 0.0, 20.0]:
				b.settings.fov_add = add
				b._set_layout(l)
				await pt.wait(0.4)
				var where := "%s %d fov %+d" % [["side", "stacked", "solo"][l], px.x, add]
				for turn: float in [0.0, TURN, -TURN]:
					p._seat_yaw = deg_to_rad(turn)
					p.pitch = PlayerRig.SEATED_PITCH
					for i in 3:
						await pt.get_tree().process_frame
					var seen := []
					var says := []
					for k in 3:
						var r := _rect(p.cam, c.mirrors.glasses[k])
						var real := r.size * _sharp()
						seen.append(_inside(r))
						says.append("%s %s %dx%d px" % [NAMES[k], "in" if seen[k] else "OUT", real.x, real.y])
						if turn == 0.0:
							pt.check(seen[k], "%s: the %s mirror whole in the picture" % [where, NAMES[k]])
							var least: Vector2 = LEAST[k] * (0.8 if add == 20.0 else 1.0)      # who sets it wider wants all smaller
							pt.check(real.x >= least.x and real.y >= least.y, "%s: the %s mirror is %dx%d px" % [where, NAMES[k], real.x, real.y])
					pt.log_line("MIRROR %s, looks %+d: %s, view %.0f deg high" % [where, turn, ", ".join(says), p.cam.fov])
					if turn != 0.0:
						pt.check(seen[0 if turn > 0.0 else 1], "%s, looks 25 degrees %s: that side's mirror stays in the picture" % [where, "left" if turn > 0.0 else "right"])
					else:
						_road(where)
					if add == 0.0 or (turn == 0.0 and px.x == 2560):
						await pt.shot("l16_mirrors_%s_%d_%d_%d" % [["side", "stacked", "solo"][l], px.x, add, turn])
				p._seat_yaw = 0.0
	b.settings.fov_add = 0.0


## The road ahead from 14 m on (nearer, a real door mirror does cover some of the other lane), both lanes and a car's height over them, behind no glass.
func _road(where: String) -> void:
	var hidden := []
	for z: float in [14.0, 20.0, 35.0, 60.0]:
		for x: float in [-6.0, -4.4, -2.2, 0.0, 1.8]:
			for y: float in [0.3, 1.6]:
				var q := p.cam.unproject_position(c._body_root.global_transform * Vector3(x, y, -1.8 - z))
				for g in c.mirrors.glasses:
					if _rect(p.cam, g).has_point(q):
						hidden.append([g.name, x, y, z])
	pt.check(hidden.is_empty(), "%s: no mirror stands before the road %s" % [where, hidden])


func _put_car(car: TrafficCar, at: Vector3, heading := 0.0) -> void:
	car.set_physics_process(false)
	car.set_process(false)
	car.visible = true
	var w := c._body_root.global_transform * at
	w.y = c._body_root.global_transform.origin.y + 0.2      # the ground, wheels on it
	car.global_transform = Transform3D(Basis(Vector3.UP, c.global_rotation.y + heading), w)
	car.reset_physics_interpolation()


## Where on the glass (0 inner edge .. 1 outer edge, or left .. right for the rear-view) and how wide on the screen; w 0 = not seen.
func _in_mirror(k: int, at: Vector3, half: float) -> Vector2:
	var cam := c.mirrors.views[k].get_child(0) as Camera3D
	var px := Vector2(c.mirrors.views[k].size)
	var body := c._body_root.global_transform
	var from := (cam.get_meta("local") as Transform3D).origin - Vector3(0, Camper.BODY_Y, 0)
	var mid := body * at
	if cam.is_position_behind(mid):
		return Vector2.ZERO
	var q := cam.unproject_position(mid)
	var a := cam.unproject_position(body * (at - Vector3(half, 0, 0)))
	var b := cam.unproject_position(body * (at + Vector3(half, 0, 0)))
	if not Rect2(Vector2.ZERO, px).has_point(q) or _between(from + (at - from).normalized() * 0.3, at) != "":
		return Vector2.ZERO
	var x := 1.0 - q.x / px.x      # flipped
	return Vector2(1.0 - x if k == 0 else x, absf(a.x - b.x) / px.x * _rect(p.cam, c.mirrors.glasses[k]).size.x * _sharp())


func _shows() -> void:
	var b := pt.boot
	var y := b.world.get_node("TrafficYard") as TrafficYard
	pt.get_window().size = Vector2i(1600, 900)
	b._set_layout(Boot.Layout.SIDE_BY_SIDE)
	await pt.wait(1.0)
	_collect()
	var cars: Array[TrafficCar] = []
	for e in y.traffic.entries.slice(1, 4):
		cars.append(e["car"])
	var back := 3.0 + 10.0 + 2.0
	_put_car(cars[0], Vector3(0, 0, back))
	_put_car(cars[1], Vector3(-3.4, 0, 3.5))
	_put_car(cars[2], Vector3(3.4, 0, 3.5))
	var q := pt.p2()
	q.global_position = c._body_root.global_transform * Vector3(0.3, 0.25, 4.6)
	await pt.wait(0.8)
	var rear := _in_mirror(2, Vector3(0, 1.0, back), 0.9)
	pt.log_line("MIRROR car 10 m behind: %s in the rear-view, left %s, right %s" % [rear, _in_mirror(0, Vector3(-0.8, 1.0, back), 0.9), _in_mirror(1, Vector3(0.8, 1.0, back), 0.9)])
	pt.check(rear.y >= CAR_PX, "a car 10 m behind is %.0f px wide in the rear-view mirror, in the smallest picture" % rear.y)
	for k in 2:
		var s := -1.0 if k == 0 else 1.0
		var side := _in_mirror(k, Vector3(s * 3.4, 1.0, 3.5), 0.9)
		var next := _in_mirror(k, Vector3(s * 3.4, 1.0, back), 0.9)
		var other := _in_mirror(1 - k, Vector3(s * 3.4, 1.0, 3.5), 0.9)
		var skin := _in_mirror(k, Vector3(s * 1.21, 1.2, 1.4), 0.05)
		pt.log_line("MIRROR %s: overtaking %s, 10 m back in that lane %s, own side at %.2f" % [NAMES[k], side, next, skin.x])
		pt.check(side.y > 0.0 and other.y == 0.0, "one overtaking on the %s shows in that mirror only" % NAMES[k])
		pt.check(next.y >= CAR_PX, "10 m behind in the %s lane: %.0f px wide" % [NAMES[k], next.y])
		pt.check(skin.y > 0.0 and skin.x < 0.35 and side.x > skin.x + 0.2, "%s mirror: the van's own side at the inner edge (%.2f), the other car further out (%.2f)" % [NAMES[k], skin.x, side.x])
	var head := _in_mirror(2, Vector3(0.3, 1.85, 4.6), 0.2)
	pt.check(head.y > 0.0, "someone 1.5 m behind the back doors shows in the rear-view mirror (%s)" % head)
	for l: int in [Boot.Layout.SOLO, Boot.Layout.SIDE_BY_SIDE, Boot.Layout.STACKED]:
		for px: Vector2i in [Vector2i(2560, 1440), Vector2i(1600, 900)]:
			pt.get_window().size = px
			b._set_layout(l)
			await pt.wait(0.6)
			await pt.shot("l16_mirrors_cars_%s_%d" % [["side", "stacked", "solo"][l], px.x])
	if pt.headless or pt.nodraw:
		return
	for k in 3:
		c.mirrors.views[k].get_texture().get_image().save_png(pt.shots_dir + "/test_l16_mirrors_glass_%d.png" % k)


## What the three cost, a drawn view.
func _cost() -> void:
	if pt.headless or pt.nodraw:
		return
	for sv in c.mirrors.views:
		RenderingServer.viewport_set_measure_render_time(sv.get_viewport_rid(), true)
	var ms := [0.0, 0.0, 0.0]
	var draws := [0, 0, 0]
	var n := [0, 0, 0]
	for i in 240:
		await pt.get_tree().process_frame
		await RenderingServer.frame_post_draw
		for k in 3:
			var rid := c.mirrors.views[k].get_viewport_rid()
			var took := RenderingServer.viewport_get_measured_render_time_gpu(rid) + RenderingServer.viewport_get_measured_render_time_cpu(rid)
			draws[k] = maxi(draws[k], RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
			if took > 0.0:
				ms[k] += took
				n[k] += 1
	var px := 0
	for sv in c.mirrors.views:
		px += sv.size.x * sv.size.y
	pt.log_line("MIRROR cost, ms a drawn view: %s, draws %s, %d pixels in all three" % [range(3).map(func(k: int) -> String: return "%.2f" % (ms[k] / maxi(1, n[k]))), draws, px])


## Knocked off, hanging, taped; under the cover; from outside.
func _outside() -> void:
	var b := pt.boot
	var dmg := c.get_node("VanDamage")
	var home: Array = c.mirrors.glasses.map(func(g: MeshInstance3D) -> Transform3D: return g.transform)
	pt.get_window().size = Vector2i(1600, 900)
	b._set_layout(Boot.Layout.SOLO)
	b.kbm_owner = 1
	b._set_layout(Boot.Layout.SOLO)
	var q := pt.p2()
	for step: String in ["whole", "broken", "taped", "cover"]:
		match step:
			"broken":
				dmg._break(VD.MIRROR_L)
				dmg._break(VD.MIRROR_R)
				for k in 2:
					var g: MeshInstance3D = c.mirrors.glasses[k]
					pt.check(g.position.distance_to(home[k].origin) > 0.15 and g.position.y < home[k].origin.y, "the %s mirror hangs down when it breaks" % NAMES[k])
			"taped":
				dmg._set_part(dmg.parts[VD.MIRROR_L], 2)
				dmg._set_part(dmg.parts[VD.MIRROR_R], 2)
			"cover":
				dmg._set_part(dmg.parts[VD.MIRROR_L], 0)
				dmg._set_part(dmg.parts[VD.MIRROR_R], 0)
				for k in 2:
					pt.check((c.mirrors.glasses[k] as Node3D).transform.is_equal_approx(home[k]), "mended: the %s mirror is back in its place" % NAMES[k])
				c.attack.set_tarp(true)
		for s: float in [1.0, -1.0]:
			await pt.place_player(q, pt._on_ground(c._body_root.global_transform * Vector3(s * 3.2, 0, -6.6)), 0.0)
			await pt.look_at_point(q, c._body_root.global_transform * Vector3(s * 0.6, 1.5, -3.2))
			await pt.wait(0.5 if step != "cover" else 2.0)
			await pt.shot("l16_mirrors_out_%s_%s" % [step, "right" if s > 0.0 else "left"])
	c.attack.set_tarp(false)
	b.kbm_owner = 0


func run(t: PlayTest) -> void:
	pt = t
	c = pt.camper()
	p = pt.p1()
	var b := pt.boot
	var y := b.world.get_node("TrafficYard") as TrafficYard
	var win := pt.get_window().size
	var layout0: int = b.layout
	var fov0: float = b.settings.fov_add
	y.names_on = false
	for e in y.traffic.entries:
		(e["car"] as TrafficCar).put_away(y.traffic.turnings["home"], 300.0)
	var i := 150
	c.global_transform = Transform3D(Basis.looking_at(y.lane.forward(i), Vector3.UP), y.lane.point(i) + y.lane.right(i) * 2.2 + Vector3.UP * 0.7)
	c.linear_velocity = Vector3.ZERO
	c.parking_brake = true
	c.reset_physics_interpolation()
	await pt.wait(1.0)
	await pt.seat_p1_driver()
	await pt.wait(1.0)
	_free("driving")
	await pt.tap(KEY_N)
	await pt.wait(0.8)
	_free("nav swung aside")
	await pt.tap(KEY_N)
	await pt.wait(0.6)
	await _cases()
	await _shows()
	await _cost()
	await _outside()
	pt.get_window().size = win
	b.settings.fov_add = fov0
	b._set_layout(layout0)
