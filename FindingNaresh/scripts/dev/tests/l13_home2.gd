extends RefCounted
## List 13, no. 7 (P2's petrol), 23 (the map and the journal on the desk) and 26 (the ploughed lane and P1's drive).

var pt: PlayTest
var house: HouseInterior


func run(p_: PlayTest) -> void:
	pt = p_
	house = pt.boot.world.get_node_or_null("P2Home") as HouseInterior
	pt.check(house != null, "P2's house is there")
	if house == null:
		return
	await pt.fresh_hands()
	await pt.reset_camper(60)
	await _desk()
	await _petrol()
	_road()
	await _poles()
	await _pictures()


func _desk() -> void:
	var p := pt.p2()
	var ms: MapState = pt.boot.map_state
	var was := ms.holder
	ms.holder = -1
	house.journal_taken = false
	house._show_journal()
	var sheet := house.get_node("PaperMapOnDesk") as Node3D
	var book := house.get_node("HouseJournal") as Node3D
	for n: Node3D in [sheet, book]:
		var lit := house.find_children("*", "OmniLight3D", true, false).filter(func(l: Node3D) -> bool: return l.global_position.distance_to(n.global_position) < 1.5)
		pt.check(lit.is_empty(), "no lamp stands over the %s" % n.name)
	var img := (((sheet.get_node("Sheet") as MeshInstance3D).material_override as StandardMaterial3D).albedo_texture as ImageTexture).get_image()
	var red := 0
	var ink := 0
	for y in range(0, img.get_height(), 3):
		for x in range(0, img.get_width(), 3):
			var c := img.get_pixel(x, y)
			red += 1 if c.r > 0.6 and c.g < 0.3 else 0
			ink += 1 if c.r < 0.4 else 0
	pt.check(red > 200 and ink > 500, "roads are printed on the map and a way is marked in red (%d red, %d ink)" % [red, ink])
	await pt.go_to(p, (house.get_node("MapDesk") as Node3D).global_position, 1.2, house.global_basis.z)
	pt.check(p.prompt_text.contains("map"), "the map can be aimed at ('%s')" % p.prompt_text)
	await pt._p2_on_keyboard()
	pt.boot.kbm_owner = 1
	pt.boot._apply_kbm_owner()
	await pt.tap(KEY_E)
	await pt.wait(0.2)
	pt.check(ms.holder == 1 and not sheet.visible and book.visible, "E takes the map: it is off the desk, the journal still there")
	await pt.go_to(p, (house.get_node("JournalNote") as Node3D).global_position, 1.2, house.global_basis.z)
	pt.check(p.prompt_text.contains("journal"), "the journal can be aimed at ('%s')" % p.prompt_text)
	await pt.tap(KEY_E)
	await pt.wait(0.2)
	pt.check(house.journal_taken and not book.visible, "E takes the journal")
	ms.holder = was
	house.journal_taken = false
	house._show_journal()


func _petrol() -> void:
	var p := pt.p2()
	var can := house.fuel_can
	var story: Story = pt.boot.story
	pt.check(can.litres < 0.01 and absf(house.drum.litres - 10.0) < 0.01, "an empty can and 10 L in the drum (%.1f, %.1f)" % [can.litres, house.drum.litres])
	pt.check(not story._opening_done(1, 2), "the empty can is not done")
	house.shed_open = true
	house._show_doors(true)
	await pt.face_point(p, can.global_position + Vector3.UP * 0.2, 1.4, house.global_basis.z)
	await pt.tap(KEY_E)
	pt.check(p.held == can, "P2 takes the can")
	await pt.face_point(p, house.drum.to_global(Vector3(0, 0.85, 0.75)), 1.25, house.global_basis.z)
	await pt.hold_physics(KEY_E, 5.5)
	pt.check(absf(can.litres - 10.0) < 0.1 and house.drum.litres < 0.1, "all of it runs into the can: half full, the drum dry (%.1f, %.1f)" % [can.litres, house.drum.litres])
	pt.check(p.thought.contains("last of it"), "P2 says so ('%s')" % p.thought)
	pt.check(story._opening_done(1, 2), "and that is enough for P2's part")
	p.drop_held()
	can.stow(pt.camper().storage_slots[0])
	pt.check(story.gear_checklist()[0][1], "on the rack it ticks P1's list")
	can.unstow()
	var d := house.to_dict()
	d["drum_litres"] = 87.0
	house.from_dict(d)
	pt.check(absf(house.drum.litres - 87.0) < 0.01, "an old save keeps the drum it had")


func _road() -> void:
	var lane := pt.boot.world.get_node_or_null("PloughedLane") as PloughedRoad
	var drive := pt.boot.world.get_node_or_null("PloughedDrive") as PloughedRoad
	pt.check(lane != null and drive != null, "the lane and P1's drive are ploughed")
	if lane == null or drive == null:
		return
	var net: RoadNetwork = pt.boot.builder.network
	var snow := 0
	var on_road := 0
	var meshes := 0
	for me: PloughedRoad in [lane, drive]:
		for mi: MeshInstance3D in me.find_children("*", "MeshInstance3D", true, false):
			meshes += 1
			var a := mi.mesh.surface_get_arrays(0)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
			for i in range(0, v.size(), 5):
				if c[i].r < 0.88:
					continue
				snow += 1
				if float(net.nearest(v[i].x, v[i].z)["dist"]) < Landscape.ROAD_HALF - 0.05:
					on_road += 1
	pt.check(snow > 1000 and on_road == 0, "snow banks line it and none lies on a road (%d looked at, %d on a road)" % [snow, on_road])
	pt.check(meshes <= 12, "joined: %d meshes and as many sets of poles for 1 km" % meshes)
	pt.check(lane.find_children("*", "CollisionObject3D", true, false).is_empty(), "nothing in it blocks a wheel")


func _poles() -> void:
	var lane := pt.boot.world.get_node_or_null("PloughedLane") as PloughedRoad
	if lane == null:
		return
	var e: Dictionary = lane.pieces[2]
	var at: Vector3 = e["poles"][3]
	var up := func() -> float: return (e["mm"] as MultiMesh).get_instance_transform(3).basis.y.y
	pt.check(up.call() > 0.99, "a pole stands")
	var c := pt.camper()
	c.global_position = at + Vector3.UP * 0.9
	c.linear_velocity = Vector3.ZERO
	await pt.wait(0.4)
	pt.check(up.call() < 0.4, "the van lays it down (%.2f)" % up.call())
	await pt.reset_camper(60)
	await pt.wait(2.5)
	pt.check((e["bend"] as PackedFloat32Array)[3] < 1.42, "and is gone: it comes up again")


## What the driver and somebody on foot see.
func _pictures() -> void:
	var lane: Route = pt.boot.builder.network.road("home_lane")
	var home := pt.boot.world.get_node("Homestead") as Node3D
	var shots := [["lane_home", lane.point(40) - lane.right(40) * 2.0 + Vector3.UP * 1.95, lane.point(58)],
		["lane_town", lane.point(230) - lane.right(230) * 2.0 + Vector3.UP * 1.95, lane.point(250)],
		["forecourt", lane.point(165) - lane.right(165) * 2.0 + Vector3.UP * 1.95, lane.point(185)],
		["to_drive", lane.point(34) + lane.right(34) * 2.0 + Vector3.UP * 1.95, lane.point(17)],
		["desk", house.to_global(Vector3(-3.3, 4.95, -2.5)), house.to_global(Vector3(-3.4, 4.05, -3.45))],
		["journal", house.to_global(Vector3(-2.85, 4.75, -3.0)), house.to_global(Vector3(-2.9, 4.1, -3.38))],
		["foot", home.to_global(Vector3(-7, 1.7, 26)), home.to_global(Vector3(-14, 0, 48))]]
	for row: Array in shots:
		var cam := Camera3D.new()
		cam.near = 0.05
		cam.far = 3000.0
		cam.fov = 70.0
		cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		pt.boot.viewports[0].add_child(cam)
		cam.global_transform = Transform3D(Basis.looking_at((row[2] as Vector3) - (row[1] as Vector3), Vector3.UP), row[1])
		cam.current = true
		await pt.wait(0.4)
		await pt.shot("l13_home2_" + String(row[0]))
		cam.queue_free()
	pt.p1().cam.current = true
	pt.boot.kbm_owner = 0              # the next scenario begins with P1 at the keyboard
	pt.boot._apply_kbm_owner()
