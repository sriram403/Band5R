extends RefCounted
## The old ladder in the world (world/toys/OldLadder.gd in_wood) and the thought at abandoned places (Story._old_places).
## M1=TREE: seen from the path, up, the branch over the other one, down, taken off, laid on the slope, fence, shed, save.
## M1=PLACES: passed by each abandoned place. Pictures with --draw.

var pt
var l
var p: PlayerRig
var q: PlayerRig


func run(t) -> void:
	pt = t
	p = pt.p1()
	q = pt.p2()
	await pt.p2_pad()
	if OS.get_environment("M1") in ["", "TREE"]:
		await _tree()
	if OS.get_environment("M1") in ["", "PLACES"]:
		await _places()


func _stand(who: PlayerRig, x: float, z: float) -> void:
	await pt.place_player(who, Vector3(x, Landscape.ground(x, z) + 0.15, z), 0.0)


func _trace(what: String) -> void:
	pt.log_line("%s: P %s [%s] leaning %s centre %s axis %s held %d" % [what, p.global_position, p.prompt_text, l.leaning, l.centre, l.axis, l.holders.size()])


func _tree() -> void:
	l = pt.boot.world.get_node("LadderTree/OldLadder")
	var near := INF
	for k in 17:
		var w: Vector3 = l.yard.to_global(l.centre + l.axis * (k - 8) * 0.3)
		near = minf(near, BigWood.off_path(w.x, w.z))
	pt.check(l.leaning and near > 1.6 and near < 7.0, "leans on the tree, %.1f m from the middle of the path" % near)
	# seen by whoever walks by
	await _stand(p, -248.5, 1534.5)
	await pt.look_at_point(p, l.yard.to_global(Vector3(0, 3.5, 0)))
	await pt.wait(0.4)
	await pt.shot("r2l_path")
	var eye: Vector3 = p.head.global_position
	var ray := PhysicsRayQueryParameters3D.create(eye, l.global_position, 1)
	pt.check(pt.boot.world.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(), "nothing hides it from the path")
	# up
	await pt._key_walk(p, l.climb.global_transform * Vector3(0, 0, 1.0), 10.0)
	await pt.look_at_point(p, l.global_position)
	_trace("at its foot")
	await pt.tap(KEY_E)
	pt.check(p.ladder == l.climb, "on the rungs")
	pt.key(KEY_W, true)
	for i in 240:
		await pt.physics_frames(1)
		if p.ladder == null:
			break
	pt.key(KEY_W, false)
	await pt.physics_frames(20)
	_trace("up")
	var up: float = p.global_position.y - l.yard.global_position.y
	pt.check(p.ladder == null and p.is_on_floor() and up > 3.4, "stands on the floor, %.1f m up" % up)
	# the other one under the branch
	var under: Vector3 = l.yard.to_global(Vector3(0, 0, 2.4))
	await _stand(q, under.x, under.z)
	await pt.look_at_point(p, p.head.global_position + Vector3(0.2, -0.4, 2.0))
	await pt.shot("r2l_floor")
	await pt._key_walk(p, l.yard.to_global(Vector3(0.1, 3.6, 1.1)), 4.0)
	await pt.look_at_point(p, l.yard.to_global(Vector3(0, 2.8, 2.3)))
	_trace("over the branch")
	pt.check(p.prompt_text.contains("Shake"), "the branch can be shaken: [%s]" % p.prompt_text)
	await pt.tap(KEY_E)
	await pt.wait(0.9)
	pt.check(l.caps.has(q) and not l.caps.has(p), "the snow lands on the one below")
	await pt.obs_shot("r2l_snow", l.yard.to_global(Vector3(5.5, 2.5, 8)), l.yard.to_global(Vector3(0, 2.6, 1)))
	await pt.wait(6.5)
	pt.check(l.caps.is_empty(), "and slides off their head later")
	await pt.look_at_point(p, l.yard.to_global(Vector3(20, 2, 60)))
	await pt.shot("r2l_view")
	# down again
	p.global_position = l.climb.global_transform * l.climb.exit_top
	await pt.physics_frames(10)
	await pt.look_at_point(p, l.yard.to_global(l.centre + l.axis * 2.34))
	_trace("back to the ladder")
	await pt.tap(KEY_E)
	pt.check(p.ladder == l.climb, "onto the rungs from the top")
	pt.key(KEY_S, true)
	for i in 240:
		await pt.physics_frames(1)
		if p.ladder == null:
			break
	pt.key(KEY_S, false)
	await pt.physics_frames(15)
	pt.check(p.ladder == null and p.global_position.y < l.climb.global_position.y + 0.5, "down on the ground")
	# every side of the tree reaches
	var short := 0
	for k in 12:
		if not l._lean(Vector3.ZERO, Vector3(cos(TAU * k / 12.0), 0, sin(TAU * k / 12.0)), Vector3.ZERO):
			short += 1
		pt.log_line("side %d: %.2f m high" % [k * 30, l.climb.height])
	pt.check(short == 0, "it reaches from every side of the tree (%d of 12 too short)" % short)
	l._lean(Vector3.ZERO, Vector3(0.9, 0, 0.35), Vector3.ZERO)
	# off, and down on the slope
	await pt.look_at_point(p, l.climb.global_position + Vector3.UP * 0.2)
	await pt.tap(KEY_E)
	await pt.wait(1.5)
	_trace("taken off")
	pt.check(p.held == l, "taken off the tree")
	await pt.tap(KEY_X)
	await pt.wait(1.5)
	_lies("where it was taken off")
	await pt.obs_shot("r2l_lies", l.yard.to_global(l.centre + Vector3(3, 3, 5)), l.global_position)
	# a fence holds it
	l.centre = l.yard.to_local(Vector3(-262.0, 0, 1527.2))
	l.centre.y = l._land(l.centre) + 1.2
	l.axis = Vector3(0, 0, 1)
	var over: Vector3 = l.yard.to_local(Vector3(-254.5, 0, 1522.45))
	over.y = l._land(over) + 0.7
	pt.check(l._blocked(over, Vector3(0, 0, 1)), "the fence is in its way")
	var free: Vector3 = l.yard.to_local(Vector3(-262.0, 0, 1540.0))
	free.y = l._land(free) + 0.9
	pt.check(not l._blocked(free, Vector3(1, 0, 0)), "the open yard is not")
	# the save: what it knew comes back, leaning and lying
	l._lean(Vector3.ZERO, Vector3(-0.2, 0, 1), Vector3.ZERO)
	l._remember()
	var c: Vector3 = l.centre
	var d: Dictionary = JSON.parse_string(JSON.stringify(pt.boot.story.to_dict()))
	l._lean(Vector3.ZERO, Vector3(1, 0, 0), Vector3.ZERO)
	l._remember()
	pt.boot.story.from_dict(d)
	await pt.physics_frames(4)
	pt.check(l.leaning and l.centre.distance_to(c) < 0.05, "a save puts it back where it leaned (%.2f m off)" % l.centre.distance_to(c))
	# the shed's roof
	var s: Vector3 = l.shed_at
	var best := Vector3.ZERO
	for o: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, -1)]:
		var ok: bool = l._lean(s, o, s + o * (3.13 if o.z != 0.0 else 2.6))
		pt.log_line("shed from %s: %s, %.2f m" % [o, ok, l.climb.height])
		if ok and best == Vector3.ZERO:
			best = o
	pt.check(best != Vector3.ZERO, "it reaches the shed's roof")
	if best == Vector3.ZERO:
		return
	l._lean(s, best, s + best * (3.13 if best.z != 0.0 else 2.6))
	p.global_position = l.climb.global_transform * Vector3(0, 0.1, 1.0)
	await pt.physics_frames(10)
	await pt.look_at_point(p, l.global_position)
	_trace("at the shed")
	await pt.tap(KEY_E)
	pt.key(KEY_W, true)
	for i in 240:
		await pt.physics_frames(1)
		if p.ladder == null and i > 20:
			break
	pt.key(KEY_W, false)
	await pt.physics_frames(20)
	_trace("roof")
	pt.check(p.is_on_floor() and p.global_position.y - l.yard.to_global(s).y > 3.2, "stands on the shed's roof")
	await pt.obs_shot("r2l_shed", l.yard.to_global(s + best * 9 + Vector3(0, 4, 6)), l.yard.to_global(s + Vector3.UP * 2))


func _lies(what: String) -> void:
	var worst := 0.0
	var sunk := 0.0
	for k in 5:
		var w: Vector3 = l.centre + l.axis * (k - 2) * 1.2
		worst = maxf(worst, w.y - l._land(w))
		sunk = minf(sunk, w.y - l._land(w))
	pt.check(l.deck.collision_layer == 1 and sunk > -0.03 and worst < 0.35, "%s it lies on the ground (gap %.2f m, sunk %.2f m)" % [what, worst, -sunk])


func _places() -> void:
	var st: Story = pt.boot.story
	var poi: Dictionary = pt.boot.builder.poi
	# a road goes by each, near enough
	for k: String in Story.OLD_PLACES:
		var near := INF
		for r: Route in pt.boot.builder.network.roads:
			for i in r.point_count():
				var w := r.point(i)
				near = minf(near, Vector2(w.x - poi[k].x, w.z - poi[k].z).length())
		pt.check(near < Story.OLD_PLACES[k] - 5.0, "the van passes %s at %.0f m" % [k, near])
	st.opening_mode = false
	st.index = 2
	# at the chest: nothing of it
	var chest: Node3D = pt.boot.world.get_node("CableLift").chest
	await _stand(p, chest.global_position.x + 2.0, chest.global_position.z)
	await pt.wait(1.0)
	pt.check(_said() == 0, "nothing at the chest")
	var all: Array = Story.OLD_PLACES.keys()
	for k in all.size():
		p.thought_t = 0.0
		q.thought_t = 0.0
		p.thought = ""
		var at: Vector3 = poi[all[k]]
		await _stand(p, at.x + 20.0, at.z + 20.0)
		await pt.wait(1.0)
		var want := k < 2
		pt.check((p.thought in Story.OLD_WORDS) == want and _said() == mini(k + 1, 2), "%s: \"%s\"" % [all[k], p.thought])
		if k == 0:
			await pt.shot("r2l_place")
			p.thought_t = 0.0
			p.thought = ""
			await pt.wait(1.0)
			pt.check(p.thought == "" and _said() == 1, "once for each place")


func _said() -> int:
	return Story.OLD_PLACES.keys().filter(func(k: String) -> bool: return pt.boot.story.flags.has("old_place_" + k)).size()
