extends RefCounted
## Round of 2027-01-02, points 8, 9, 11, 12, 13: P2's house seen from the nails, the thick wood, the petals' count, the heap
## of loose snow by the door, and snow on a pan that goes with it, slips off and falls.   R2=LOOK: pictures, R2=NAILS: only the one from the nails (t.py --draw)

var pt: PlayTest
var house: HouseInterior
var wood: BigWood
var heard := {}


func run(t: PlayTest) -> void:
	pt = t
	house = pt.boot.world.get_node("P2Home")
	wood = pt.boot.world.get_node("BigWood")
	pt.boot.builder.traffic.flow = false
	if not pt.boot.players[1].dev.active:
		await pt.tap(KEY_TAB, 0.2)
	if OS.get_environment("R2") in ["LOOK", "NAILS"]:
		await _looks()
		return
	_sight()
	_thick()
	await _heap()
	await _pans()
	await _petals()


func _nails() -> Vector2:
	var p: Vector3 = (pt.boot.builder.network.road("home_lane") as Route).point(Roadworks.AT)
	return Vector2(p.x, p.z)


## 8: the smoke and the lit window stand free: no ground, nothing solid, no boughs between them and P1 at the nails.
func _sight() -> void:
	pt.check(BigWood.SIGHT[0].distance_to(_nails()) < 6.0, "the gap in the trees starts at the nails (%.1f m off)" % BigWood.SIGHT[0].distance_to(_nails()))
	var smoke := house.get_node_or_null("ChimneySmoke") as CPUParticles3D
	pt.check(smoke != null and smoke.emitting, "the chimney smokes")
	var lane: Route = pt.boot.builder.network.road("home_lane")
	var window := house.to_global(Vector3(-2.9, 7.55, 4.4))
	var top := house.to_global(Vector3(-1.3, 11.5, -1.4))
	var space: PhysicsDirectSpaceState3D = pt.boot.world.get_world_3d().direct_space_state
	# every tree: foot, height, how wide its boughs are at the foot of the crown
	var all: Array = []
	for t in wood.trees:
		all.append([t, 4.6])
	for t in wood.young:
		all.append([t, 1.8 * t.y / 6.2])
	for node in pt.boot.world.find_children("*", "MultiMeshInstance3D", true, false):
		if wood.is_ancestor_of(node) and node.name != "YardHedge":
			continue
		var mm := (node as MultiMeshInstance3D).multimesh
		if mm == null or mm.mesh == null or mm.mesh.get_aabb().size.y < 1.5:
			continue
		var box := mm.mesh.get_aabb()
		for i in mm.instance_count:
			var xf := (node as MultiMeshInstance3D).global_transform * mm.get_instance_transform(i)
			if Geometry2D.get_closest_point_to_segment(Vector2(xf.origin.x, xf.origin.z), BigWood.SIGHT[0], BigWood.SIGHT[1]).distance_to(Vector2(xf.origin.x, xf.origin.z)) < 25.0:
				var size := xf.basis.get_scale()
				all.append([Vector3(xf.origin.x, (xf.origin.y + box.end.y * size.y) - Landscape.ground(xf.origin.x, xf.origin.z), xf.origin.z), box.size.x * size.x * 0.5])
	for e: Array in [["lit window", window], ["smoke", top], ["pennant", house.to_global(Vector3(-3.0, 27.0, 2.2))]]:
		for s: float in [-6.0, 0.0, 6.0]:
			var eye := Roadworks.p(lane, s, 3.4, 1.65)
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, e[1], 1))
			var far := Vector2(e[1].x - eye.x, e[1].z - eye.z)
			var ways := 0
			for t: Array in all:
				var f: Vector3 = t[0]
				var u := clampf(Vector2(f.x - eye.x, f.z - eye.z).dot(far) / far.length_squared(), 0.0, 1.0)
				var q: Vector3 = eye.lerp(e[1], u)
				var g := Landscape.ground(f.x, f.z)
				if u > 0.0 and u < 1.0 and q.y < g + f.y and Vector2(q.x - f.x, q.z - f.z).length() < float(t[1]) * clampf((g + f.y - q.y) / f.y * 1.3, 0.0, 1.0):
					ways += 1
			pt.check(hit.is_empty() and ways == 0, "the %s from %d m along at the nails: %d trees before it, %s" % [e[0], int(s), ways, "nothing solid" if hit.is_empty() else str(hit["collider"].get_path())])
	for k in range(1, 20):
		var q := BigWood.SIGHT[0].lerp(BigWood.SIGHT[1], k / 20.0) as Vector2
		if not Mountain.bare(q.x, q.y):
			pt.check(false, "the valley's trees may grow in the gap at %s" % q)
	# and who stands before the front door does not look down on them
	var door := house.to_global(Vector3(0, 1.75, 6.5))
	var road := Roadworks.p(lane, 0.0, 0.0, 1.0)
	pt.check(not space.intersect_ray(PhysicsRayQueryParameters3D.create(door, road, 1)).is_empty(), "from the front door the nails are out of sight")


## 9: thick, and one still walks between.
func _thick() -> void:
	pt.check(wood.trees.size() > 850 and wood.young.size() > 900, "%d giants, %d young firs (it was 516 and none)" % [wood.trees.size(), wood.young.size()])
	var near := INF
	for t in wood.young:
		near = minf(near, BigWood.off_path(t.x, t.z) - 1.8 * t.y / 6.2)
	pt.check(near > 2.3, "no young fir's boughs nearer than %.1f m to the middle of a path" % near)
	# the clear way between two trunks that stand next to each other
	var all: Array[Vector3] = []          # x, z, radius
	for t in wood.trees:
		all.append(Vector3(t.x, t.z, 0.55 * 1.25 * t.y / 26.0))
	for t in wood.young:
		all.append(Vector3(t.x, t.z, 0.16 * t.y / 6.2))
	var tight := INF
	for i in all.size():
		for j in range(i + 1, all.size()):
			if absf(all[i].x - all[j].x) < 4.0 and absf(all[i].y - all[j].y) < 4.0:
				tight = minf(tight, Vector2(all[i].x - all[j].x, all[i].y - all[j].y).length() - all[i].z - all[j].z)
	pt.check(tight > 0.85, "the narrowest way between two trunks: %.2f m" % tight)


## 12: a ready ball is there and goes into the hand; when they are gone one digs, and the hollow stays.
func _heap() -> void:
	var p := pt.p2()
	var yard := house.get_node("SnowYard") as SnowYard
	var heap := yard.get_node("SnowHeap0") as Node3D
	await pt.place_player(p, BigWood.at(Vector2(heap.global_position.x + 1.1, heap.global_position.z - 1.7), 0.15), 0.0)
	for k in SnowYard.BALLS + 1:
		await pt.look_at_point(p, heap.global_position + Vector3.UP * 0.3)
		await pt.physics_frames(4)
		var said := p.prompt_text
		var mesh := (heap.get_node("Loose") as MeshInstance3D).mesh
		await pt.tap(KEY_E)
		await pt.physics_frames(4)
		var left := 0
		for j in SnowYard.BALLS:
			left += 1 if (heap.get_node("ReadyBall%d" % j) as Node3D).visible else 0
		if k < SnowYard.BALLS:
			pt.check(p.held is Snowball and said.contains("Take a snowball") and left == SnowYard.BALLS - 1 - k, "'%s': in hand, %d left lying" % [said, left])
		else:
			pt.check(p.held is Snowball and said.contains("Make a snowball") and mesh != (heap.get_node("Loose") as MeshInstance3D).mesh, "'%s': in hand, a new hollow in the heap" % said)
		if p.held != null:
			var b: Node = p.held
			p.drop_held()
			b.queue_free()
			await pt.physics_frames(3)


## 13: snow on each pan and the bell swings along, slips off, and lies on the ground.
func _pans() -> void:
	var yard := house.get_node("SnowYard") as SnowYard
	for k in yard.pans.size():
		var body := yard.pans[k]["body"] as Node3D
		var piv := yard.pans[k]["pivot"] as Node3D
		var ball := Snowball.new()
		pt.boot.world.add_child(ball)
		ball.global_position = body.global_position + piv.global_basis.z * 1.5
		ball._thrown = true
		ball.linear_velocity = -piv.global_basis.z * Snowball.SPEED
		var mark: Node3D = null
		var with_it := true
		var moved := 0.0
		var near := Vector3.INF
		for i in 50:
			await pt.get_tree().physics_frame
			if mark == null:
				for m in pt.boot.world.find_children("SnowMark*", "", true, false):
					if (m as Node3D).global_position.distance_to(body.global_position) < 0.6 and not m.has_meta("seen"):
						mark = m
						m.set_meta("seen", true)
						near = body.to_local(mark.global_position)
			elif is_instance_valid(mark):
				moved = maxf(moved, absf(piv.rotation.x))
				with_it = with_it and body.to_local(mark.global_position).distance_to(near) < 0.03
		pt.check(mark != null and moved > 0.1 and with_it, "%s: the snow on it swings along (%.2f rad)" % [piv.name, moved])
		if k == 1 and DisplayServer.get_name() != "headless":
			await pt.shot("r2_pan_snow")
		await pt.wait(2.2)
		var g := Landscape.ground(mark.global_position.x, mark.global_position.z) if is_instance_valid(mark) else 0.0
		pt.check(is_instance_valid(mark) and absf(mark.global_position.y - g) < 0.3, "... then it slips off and lies on the ground (%.2f m over it)" % (mark.global_position.y - g))


## 11: the count starts at none, goes up by one, and both hear it is theirs together.
func _petals() -> void:
	var st: Story = pt.boot.story
	pt.check(st.fragments == 0 and st.collected.is_empty(), "a new game: no petals yet")
	for p: PlayerRig in [pt.p1(), pt.p2()]:
		p.message.connect(func(text: String, _s: float) -> void: heard[p.index] = text)
	var who: Array = [pt.p1(), pt.p2(), pt.p2()]
	var ids: Array = ["tent", "p2_suitcase", "p2_garage"]
	for k in 3:
		var f := pt.boot.world.get_node("Fragment_" + ids[k]) as MemoryFragment
		heard.clear()
		f._collect(who[k])
		for p: PlayerRig in [pt.p1(), pt.p2()]:
			pt.check(_said(p).contains("You two have %d of 3" % (k + 1)), "P%d hears: '%s'" % [p.index + 1, _said(p)])
	preload("res://scripts/dev/SkipTo.gd")._story_at(pt.boot, "p2_ready")
	pt.check(st.fragments == 3, "Skip to takes none and gives none (%d)" % st.fragments)


func _said(p: PlayerRig) -> String:
	return String(heard.get(p.index, ""))


func _as(who: int) -> void:
	if not pt.boot.players[who].dev.active:
		await pt.tap(KEY_TAB, 0.2)


func _looks() -> void:
	var lane: Route = pt.boot.builder.network.road("home_lane")
	var p := pt.p1()
	await _as(0)
	await pt.van_to(lane.point(Roadworks.AT))
	await pt.place_player(p, Roadworks.p(lane, 0.0, 3.4, 0.1), 0.0)
	await pt.look_at_point(p, house.global_position + Vector3.UP * 9.0)
	await pt.wait(1.5)
	await pt.shot("r2_nails")
	if OS.get_environment("R2") == "NAILS":
		return
	var heap := house.get_node("SnowYard/SnowHeap0") as Node3D
	await pt.place_player(p, BigWood.at(Vector2(heap.global_position.x + 1.5, heap.global_position.z - 2.3), 0.1), 0.0)
	await pt.look_at_point(p, heap.global_position + Vector3.UP * 0.2)
	await pt.wait(0.8)
	await pt.shot("r2_heap")
	await pt.place_player(p, BigWood.at(Vector2(-246, 1556), 0.1), 0.0)
	await pt.look_at_point(p, house.global_position + Vector3.UP * 6.0)
	await pt.wait(0.8)
	await pt.shot("r2_front")
	var main := BigWood.line("main")
	for e: Array in [["path", main[24], main[40], 2.2], ["gate", main[17], main[30], 2.2], ["deep", main[75], Vector2(-285, 1470), 3.0]]:
		await pt.place_player(p, BigWood.at(e[1], 0.1), 0.0)
		await pt.look_at_point(p, BigWood.at(e[2], e[3]))
		await pt.wait(0.8)
		await pt.shot("r2_" + String(e[0]))
