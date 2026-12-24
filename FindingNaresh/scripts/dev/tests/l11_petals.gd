extends RefCounted
## Every rose petal (the user, 2026-12-24: roses only for saving): there, lying on something, a player can stand by it,
## look at it and take it; twenty-one of them make seven roses. A picture of each from a standing player's eyes.


func run(pt: PlayTest) -> void:
	await pt.fresh_hands()
	pt._ts_set(1.0)
	var all: Array[MemoryFragment] = []
	for n in pt.get_tree().get_nodes_in_group("memory_fragment"):
		all.append(n)
	pt.check(all.size() == MemoryFragment.SPOTS.size() + MemoryFragment.OLD_FOUR.size() and all.size() % 3 == 0,
		"every petal lies in the world, in whole roses: %d" % all.size())
	var want := OS.get_environment("PETALS").split(",", false)
	for f in all:
		if want.is_empty() or f.fragment_id in want:
			if f.fragment_id == "shed":
				await _from_the_ground(pt, f)
			await _one(pt, f)


## The one on the shed's roof: seen from the yard it says it is out of reach, and stays.
func _from_the_ground(pt: PlayTest, f: MemoryFragment) -> void:
	var p := pt.p1()
	var out: Vector3 = (pt.boot.world.get_node("WaterFacility") as Node3D).global_basis * Vector3(0, 0, -1)
	for up: float in [0.05, 0.15, 0.3, 0.45]:
		await pt.face_point(p, f.global_position + Vector3.UP * up, 2.0, out)
		await pt.wait(0.3)
		pt.log_line("shed from the ground, aimed %.2f over it: '%s'" % [up, p.prompt_text])
		if up == 0.15:
			await pt.shot("l11_shed_ground")
			pt.check(p.prompt_text.contains("out of reach"), "shed: out of reach from the ground")
	var had: int = pt.boot.story.fragments
	await pt.tap(KEY_E)
	pt.check(pt.boot.story.fragments == had, "shed: E from the ground takes nothing")


func _one(pt: PlayTest, f: MemoryFragment) -> void:
	var p := pt.p1()
	var id := f.fragment_id
	var at := f.global_position
	var space := p.get_world_3d().direct_space_state
	# far places wake up only with somebody near
	p.global_position = at + Vector3.UP * 0.4
	await pt.physics_frames(3)
	var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.12, at + Vector3.DOWN * 2.0, 1))
	var gap: float = at.y - (down["position"] as Vector3).y if not down.is_empty() else INF
	# where a person can stand: feet on something, room for the body, the petal in sight, within an arm's reach
	var best := Vector3.INF
	var score := INF
	for ring: float in [0.8, 1.1, 1.4, 1.7]:
		for k in 24:
			var a := TAU * k / 24.0
			var c := at + Vector3(cos(a), 0, sin(a)) * ring
			for up: float in [1.9, 0.9]:
				var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(c + Vector3.UP * up, c + Vector3.DOWN * 2.2, 1))
				if h.is_empty() or (h["normal"] as Vector3).y < 0.75:
					continue
				var feet: Vector3 = h["position"]
				var drop := at.y - feet.y
				if drop < -0.35 or drop > 1.75:
					continue
				var q := PhysicsShapeQueryParameters3D.new()
				var cap := CapsuleShape3D.new()
				cap.radius = 0.3
				cap.height = 1.7
				q.shape = cap
				q.collision_mask = 1
				q.transform = Transform3D(Basis(), feet + Vector3.UP * 0.93)
				if not space.intersect_shape(q, 1).is_empty():
					continue
				if not space.intersect_ray(PhysicsRayQueryParameters3D.create(feet + Vector3.UP * 1.6, at + Vector3.UP * 0.1, 1)).is_empty():
					continue
				var s := absf(ring - 1.1) + absf(drop - 0.9) * 0.2
				if s < score:
					score = s
					best = feet
	pt.check(best != Vector3.INF, "%s: a player can stand by it and see it" % id)
	if best == Vector3.INF:
		await _pic(pt, id, at, at + Vector3(1.2, 1.4, 1.2))
		return
	await pt.place_player(p, best + Vector3.UP * 0.1, 0.0)
	await pt.wait(0.5)
	var stood := p.global_position.distance_to(best)
	await pt.look_at_point(p, at + Vector3.UP * 0.1)
	await pt.wait(0.3)
	pt.log_line("%s: %.2f m over what is under it, player %.2f m off, prompt '%s'" % [id, gap, stood, p.prompt_text])
	pt.check(absf(gap) < (0.06 if id in ["shed", "milestone"] else 0.03) or id in ["town_shelf", "bridge_hut", "chai_kiosk"], "%s: it lies on something (%.2f m)" % [id, gap])      # those three: a board drawn without a body; shed, milestone: drawn 4 cm over the body (pictures)
	await _pic(pt, id, at, p.head.global_position.move_toward(at, 0.4))
	var had: int = pt.boot.story.fragments
	await pt.tap(KEY_E)
	await pt.wait(0.3)
	pt.check(pt.boot.story.fragments == had + 1 and (not is_instance_valid(f) or f.is_queued_for_deletion()), "%s: looked at and taken with E" % id)


func _pic(pt: PlayTest, id: String, at: Vector3, from: Vector3) -> void:
	var cam := Camera3D.new()
	cam.near = 0.05
	cam.fov = 62.0
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	pt.boot.viewports[0].add_child(cam)
	cam.global_transform = Transform3D(Basis.looking_at(at - from, Vector3.UP), from)
	cam.current = true
	await pt.wait(0.25)
	await pt.shot("l11_petal_" + id)
	cam.queue_free()
	pt.p1().cam.current = true
