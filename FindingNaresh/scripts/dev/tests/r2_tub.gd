extends RefCounted
## The bathtub as a cart (items/Bathtub.gd, vehicle/TowHook.gd): the shed's things lie in it and ride along, it goes on the
## van's hook with one press, the shovel fills it and it is tipped out, over the road too. Real keys, the real world.
## PART=LOAD+HOOK+SNOW+ROAD runs only these.

var pt: PlayTest
var t: Bathtub
var p: PlayerRig
var q: PlayerRig
var c: Camper
var hook: TowHook


func run(test: PlayTest) -> void:
	pt = test
	p = pt.p1()
	q = pt.p2()
	c = pt.camper()
	t = (pt.boot.world.get_node("LongSlide") as LongSlide).tub
	hook = pt.get_tree().get_first_node_in_group("tow_hook")
	pt.check(hook != null, "the van has a hook")
	await pt.wait(1.0)
	t.freeze = false
	var want := OS.get_environment("PART")
	for part: String in ["LOAD", "HOOK", "SNOW", "ROAD"]:
		if want == "" or part in want.split("+"):
			pt.log_line("---- " + part)
			await call("_" + part.to_lower())
			pt.release_all()
			pt.fresh_hands()
	pt.check(t.lifted_out == 0, "never under the ground (%d)" % t.lifted_out)


func _drawn() -> bool:
	return DisplayServer.get_name() != "headless"


## Open snow near P2's house, as level as there is, away from the road.
func _by_house() -> void:
	var best := Vector3.ZERO
	var least := INF
	var space := c.get_world_3d().direct_space_state
	for x in range(-268, -208, 4):
		for z in range(1546, 1590, 4):
			var g := Landscape.ground(x, z)
			var steep := maxf(absf(Landscape.ground(x + 2, z) - Landscape.ground(x - 2, z)), absf(Landscape.ground(x, z + 2) - Landscape.ground(x, z - 2))) / 4.0
			if steep >= least or Landscape.road_distance(x, z) < 8.0:
				continue
			var room := PhysicsShapeQueryParameters3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(6, 1.4, 6)
			room.shape = box
			room.transform.origin = Vector3(x, g + 1.6, z)
			room.collision_mask = 1 | 8 | 16
			room.exclude = [t.get_rid()]
			if space.intersect_shape(room, 1).is_empty():
				least = steep
				best = Vector3(x, g + 0.1, z)
	t.put(Transform3D(Basis(Vector3.UP, 0.6), best))
	await pt.wait(1.5)
	pt.log_line("the tub at %s, slope %.2f, slid %.2f m" % [best, least, t.global_position.distance_to(best)])
	pt.check(t.global_position.distance_to(best) < 0.6, "left standing it stays")


func _in_hand(it: Carryable) -> void:
	if it.stowed_in != null:
		it.unstow()
	it.freeze = false
	it.global_position = p.hold_point(it)
	p.pick_up(it)
	await pt.physics_frames(20)


func _beside(side := 1.0) -> void:
	await pt.place_player(p, t.to_global(Vector3(1.25 * side, 0.2, 0.05)), 0.0)


func _load() -> void:
	var house: HouseInterior = pt.boot.world.get_node("P2Home")
	var sh := house.find_child("SnowShovel", true, false) as SnowShovel
	pt.check(sh != null, "the shed has a real shovel")
	var there := sh.global_position
	await pt.place_player(p, house.global_transform * (house.shed + Vector3(-1.1, 0.1, 1.4)), 0.0)
	await pt.look_at_point(p, there + Vector3.UP * 0.1)
	pt.log_line("in the shed: '%s'" % p.prompt_text)
	if _drawn():
		await pt.shot("r2_tub_shed")
	await pt.tap(KEY_E)
	pt.check(p.held == sh, "E takes the shovel")
	await _by_house()
	p.drop_held()
	if pt.boot.world.find_child("WinterWheel*", true, false) == null:
		WinterStore.lay_wheel(pt.boot.world)          # only a new game sets it out
	var things: Array[Carryable] = []
	for n: Carryable in pt.get_tree().get_nodes_in_group("carryable"):
		if String(n.name) in ["HouseFuelCan", "HouseCoolantJug", "GarageTape"] or String(n.name).begins_with("WinterWheel"):
			things.append(n)
	pt.log_line("from the shed: %s" % [things.map(func(i): return i.name)])
	pt.check(things.size() >= 4, "can, jug, tape, winter wheel found (%d)" % things.size())
	things.append(sh)
	for it in things:
		await _beside()
		await _in_hand(it)
		await pt.look_at_point(p, t.global_position + Vector3.UP * 0.5)
		var said := p.prompt_text
		if it == sh:
			await pt.tap(KEY_X)               # dropped over the tub
			if it.stowed_in == null:
				t.snow = 1.0                  # full of snow, E lays it in
				await _in_hand(it)
				await pt.look_at_point(p, t.global_position + Vector3.UP * 0.5)
				await pt.tap(KEY_E)
				t.snow = 0.0
		else:
			await pt.tap(KEY_E)
		await pt.wait(0.3)
		pt.check(it.stowed_in != null and t.is_ancestor_of(it), "%s lies in the tub ('%s')" % [it.name, said])
	if _drawn():
		await pt.shot("r2_tub_full_eyes")
		await pt.obs_shot("r2_tub_full", t.global_position + Vector3(2.0, 1.7, 1.6), t.global_position + Vector3.UP * 0.4)
	pt.check(not t.mount(p), "full of things: nobody sits in it as well")
	# they ride along
	t.linear_velocity = -t.global_basis.z * 4.0
	await pt.wait(1.5)
	pt.check(things.all(func(i): return t.is_ancestor_of(i) and i.global_position.distance_to(t.global_position) < 1.5), "they ride along")
	# one taken out by hand
	await _beside()
	var first := things[0]
	var area: Node3D = null
	for e: Array in t._cargo:
		if e[0] == first:
			area = e[2]
	pt.check(area != null, "there is a hand's place on it")
	if area == null:
		return
	await pt.look_at_point(p, area.global_position + Vector3.UP * 0.1)
	pt.log_line("over it: '%s'" % p.prompt_text)
	await pt.tap(KEY_E)
	pt.check(p.held != null and p.held.stowed_in == null, "E takes one out again (%s)" % (p.held.name if p.held != null else "nothing"))
	p.drop_held()
	# thrown in from two steps away
	await pt.wait(1.0)
	t.empty_out(Vector3.UP)
	pt.check(t._cargo.is_empty(), "all out of it again")
	await pt.wait(2.5)


func _hook() -> void:
	await pt.van_to(Vector3(Mountain.GATE.x, 0, Mountain.GATE.y))
	var back := c.global_transform * Vector3(0.4, 0, 8.3)
	back.y = LongSlide.ground(back.x, back.z) + 0.1
	t.put(Transform3D(c.global_basis.orthonormalized(), back))
	await pt.wait(0.6)
	pt.log_line("hook to rope %.1f m, glow %.1f" % [hook._gap(t), hook._shine.emission_energy_multiplier])
	pt.check(hook._shine.emission_energy_multiplier > 0.1 and t._eye_mat.emission_energy_multiplier > 0.1, "both glow when near")
	# the rope in P1's hand, walked up to the van
	await pt.place_player(p, t.to_global(Vector3(0, 0.2, -1.9)), c.global_rotation.y + PI)
	await pt.look_at_point(p, t.global_position + Vector3.UP * 0.4)
	pt.log_line("at the nose: '%s'" % p.prompt_text)
	if not hook.in_reach(t):
		await pt.tap(KEY_E)
		pt.check(t.tower == p, "E: the rope in hand")
		await pt.look_at_point(p, c._body_root.global_transform * Vector3(1.6, 1.0, 3.6))
		pt.key(KEY_W, true)
		for i in 240:
			await pt.physics_frames(1)
			if hook.in_reach(t):
				break
		pt.key(KEY_W, false)
	await pt.physics_frames(6)
	pt.log_line("with the rope: '%s', %.1f m" % [p.prompt_text, hook._gap(t)])
	if _drawn():
		await pt.obs_shot("r2_tub_near", c.global_transform * Vector3(3.4, 1.0, 7.6), c.global_transform * Vector3(0, -0.2, 4.6))
	await pt.tap(KEY_E)
	pt.check(hook.tub == t and t.tower == null, "one press: on the hook")
	# off and on again at the van's hook itself
	await pt.place_player(p, c.global_transform * Vector3(1.75, -0.6, 3.75), 0.0)      # beside the bumper, out of the tub's way
	await pt.look_at_point(p, hook.global_position + Vector3.UP * 0.05)
	pt.log_line("at the van's hook: '%s', tub at %s, %.1f m/s" % [p.prompt_text, c.to_local(t.global_position), t.linear_velocity.length()])
	await pt.tap(KEY_E)
	pt.check(hook.tub == null, "E at the hook: off")
	await pt.physics_frames(10)
	pt.log_line("again: '%s', tub at %s, P1 at %s" % [p.prompt_text, c.to_local(t.global_position), c.to_local(p.global_position)])
	await pt.tap(KEY_E)
	pt.check(hook.tub == t, "and on again")
	if _drawn():
		await pt.shot("r2_tub_hook_eyes")
		await pt.obs_shot("r2_tub_hooked", c.global_transform * Vector3(3.6, 1.0, 8.0), c.global_transform * Vector3(0, -0.2, 5.0))
	var stood := t.global_position
	await pt.wait(2.0)
	pt.check(t.global_position.distance_to(stood) < 0.3 and c.to_local(t.global_position).z > 4.3, "the van stands: the tub stands too (moved %.2f m, rope %.1f m)" % [t.global_position.distance_to(stood), hook._gap(t)])
	# the back doors over it
	c.back_doors.set_open(true)
	await pt.wait(1.0)
	pt.check(c.back_doors.u > 0.95, "the back doors open over it")
	c.back_doors.set_open(false)
	await pt.wait(0.9)
	# P2 in it, P1 drives
	await pt.place_player(q, t.to_global(Vector3(1.2, 0.2, 0.1)), 0.0)
	pt.check(t.mount(q), "P2 in it")
	await pt.seat_p1_driver()
	await pt.engine_on()
	var from := c.global_position
	var most := 0.0
	var fast := 0.0
	var slowest := INF
	var side := 0.0
	pt.key(KEY_W, true)
	for i in 540:
		await pt.physics_frames(1)
		if hook.tub == null:
			break
		most = maxf(most, hook._gap(t))
		fast = maxf(fast, c.linear_velocity.length())
		side = maxf(side, absf(c.to_local(t.global_position).x))
		if i == 300 and _drawn():
			await pt.obs_shot("r2_tub_tow", c.global_transform * Vector3(5.5, 2.5, 13.0), c.global_transform * Vector3(0, 0, 4.0))
		if i % 90 == 0:
			pt.log_line("  %d: van %.1f m/s, tub %.1f, rope %.2f m, tub at %s" % [i, c.linear_velocity.length(), t.linear_velocity.length(), hook._gap(t), c.to_local(t.global_position).snapped(Vector3.ONE * 0.1)])
	pt.key(KEY_W, false)
	pt.log_line("drove %.0f m, top %.1f m/s, rope at most %.2f m, %.1f m aside" % [from.distance_to(c.global_position), fast, most, side])
	pt.check(from.distance_to(c.global_position) > 25.0 and fast > 5.0, "the van pulls away as ever")
	pt.check(hook.tub == t and most < TowHook.LENGTH + 1.0, "the tub follows on its rope")
	pt.check(q.bench == t, "P2 still in it")
	pt.key(KEY_S, true)
	var jolt := 0.0
	var was := c.linear_velocity.length()
	for i in 240:
		await pt.physics_frames(1)
		jolt = maxf(jolt, c.linear_velocity.length() - was)
		was = c.linear_velocity.length()
		slowest = minf(slowest, c.to_local(t.global_position).z if absf(c.to_local(t.global_position).x) < 1.0 else INF)
	pt.key(KEY_S, false)
	pt.log_line("braking: tub no nearer than %.1f m to the van's middle, bumps %d, the van's biggest push in a tick %.2f m/s" % [slowest, hook.bumps, jolt])
	pt.check(slowest > 3.6, "it does not slide in under the van")
	pt.check(jolt < 1.0, "the van is never thrown")
	p.force_exit = true
	await pt.wait(0.5)
	if q.bench != null:
		t.stand(q)
	# the van taken away (a load, a tow truck): loose, nothing flies
	c.global_position += -c.global_basis.z * 60.0 + Vector3.UP * 0.5
	c.linear_velocity = Vector3.ZERO
	await pt.wait(0.5)
	pt.check(hook.tub == null and t.linear_velocity.length() < 12.0, "far apart: it came loose (%.1f m/s)" % t.linear_velocity.length())
	pt.check(t.kept(), "and stays where it is")


func _snow() -> void:
	await _by_house()
	t.snow = 0.0
	var sh := pt.boot.world.find_child("SnowShovel", true, false) as SnowShovel
	await _beside()
	await _in_hand(sh)
	await pt.look_at_point(p, t.global_position + Vector3.UP * 0.5)
	pt.log_line("with the shovel: '%s'" % p.prompt_text)
	pt.key(KEY_E, true)
	await pt.wait(3.0)
	if _drawn():
		await pt.shot("r2_tub_shovel")
	var half := t.snow
	await pt.wait(4.5)
	pt.key(KEY_E, false)
	pt.check(half > 0.3 and half < 0.8 and t.snow >= 1.0, "E held fills it (%.2f after 3 s, then %.2f)" % [half, t.snow])
	pt.check(p.held == sh, "the shovel stays in the hand")
	if _drawn():
		await pt.obs_shot("r2_tub_snow", t.global_position + Vector3(2.0, 1.7, 1.6), t.global_position + Vector3.UP * 0.4)
	p.drop_held()
	var banks := pt.get_tree().get_nodes_in_group("snow_bank").size()
	await _tip()
	await pt.wait(1.5)
	pt.check(t.snow == 0.0, "tipped: it is empty")
	pt.check(pt.get_tree().get_nodes_in_group("snow_bank").size() == banks + 1, "and there is a heap in front of it")
	if _drawn():
		await pt.obs_shot("r2_tub_tipped", t.global_position + Vector3(3.5, 2.0, 1.6), t.to_global(Vector3(0, 0.3, -1.2)))


func _tip() -> void:
	await pt.place_player(p, t.to_global(Vector3(0, 0.2, 1.75)), t.global_rotation.y)
	await pt.look_at_point(p, t.to_global(Vector3(0, 0.45, 0.9)))
	pt.log_line("behind it: '%s'" % p.prompt_text)
	await pt.tap(KEY_E)
	await pt.physics_frames(12)
	pt.log_line("pushing: '%s'" % p.prompt_text)
	pt.check(t.pusher == p and p.prompt_text.contains("Tip it out"), "pushing it, it can be tipped")
	await pt.tap(KEY_G)
	await pt.wait(0.65)
	if _drawn():
		await pt.obs_shot("r2_tub_tip", t.global_position + Vector3(3.5, 1.6, 1.0), t.to_global(Vector3(0, 0.4, -1.0)))
	await pt.tap(KEY_X)


## Over a car on the road: real snow on its roof, and the driver has something to say.
func _road() -> void:
	var car: TrafficCar = null
	for i in 40:
		for k: TrafficCar in pt.get_tree().get_nodes_in_group("traffic_car"):
			if k.active and k.visible and k.wreck == TrafficCar.Wreck.NONE and car == null:
				car = k
		if car != null:
			break
		await pt.wait(0.5)
	pt.check(car != null, "there is a car")
	if car == null:
		return
	# above its way, as from the slide's heap over the road
	var yard: Node = pt.boot.world.get_node("P2Home/SnowYard")
	var f := car._heading
	var before := CarBubble.read(car)
	var spoke := [false]
	var braked := false
	# somebody on the verge ahead to hear it
	var verge := car._pos + f * 22.0 + f.cross(Vector3.UP) * 7.0
	verge.y = Landscape.ground(verge.x, verge.z) + 0.2
	await pt.place_player(p, verge, 0.0)
	t.snow = 1.0
	t.freeze = true
	t.put(Transform3D(Basis.looking_at(f, Vector3.UP), car._pos + f * (car.speed * 0.55 - 0.5) + Vector3.UP * 3.2))
	t.empty_out(f * car.speed * 0.3, p)
	for i in 180:
		await pt.physics_frames(1)
		braked = braked or yard._slowed.has(car)
		var now := CarBubble.read(car)
		if now != "" and now != before:
			spoke[0] = true
			pt.log_line("%s: %s" % [car.name, now])
			break
	pt.check(spoke[0] or braked, "the driver under it reacts (%s: words %s, brakes %s)" % [TrafficCar.Mind.keys()[car.mind], spoke[0], braked])
	if _drawn():
		await pt.obs_shot("r2_tub_car", car._pos + Vector3(4, 2.5, 4), car._pos + Vector3.UP)
	t.freeze = false
	t.put(t.home)
