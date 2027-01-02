extends RefCounted
## The old cable lift with real keys: lever, down over the three roads, up by the cord, turned round from the deck, off
## halfway into the snow, both in one basket, the chest along, the laundry hit.  Pictures with --draw.
## Parts side by side: M1L=CHEST (ramp, chest, down together), M1L=OFF (levers, back, off halfway, laundry).

var l: CableLift
var least := {}


func _aim_area(pt, p, nm: String, from: Node) -> void:
	await pt.look_at_point(p, (from.find_child(nm, true, false) as Node3D).global_position)


func _into(pt, p, k: int, x := 0.0, z := -0.1) -> void:
	var b := l.baskets[k]
	await pt.place_player(p, b.global_transform * Vector3(x, 0.05, z), b.global_rotation.y)


## Until the lift stands; what its baskets clear on the way.
func _ride(pt, most: float, until := Callable()) -> float:
	var t := 0.0
	while t < most:
		await pt.physics_frames(1)
		t += 1.0 / 60.0
		for k in 2:
			var at := l.baskets[k].global_position
			var road := Landscape.road_distance(at.x, at.z)
			var up := at.y - Landscape.ground(at.x, at.z)
			if road < 4.0:
				least["road"] = minf(least.get("road", 99.0), up)
			elif l.at_m > 16.0 and l.at_m < l.far - 16.0:
				least["land"] = minf(least.get("land", 99.0), up)
		if ((l.going == 0 or l.halt > 0.0) and absf(l.speed) < 0.01) or (until.is_valid() and until.call()):
			break
	return t


func run(pt) -> void:
	l = pt.boot.world.get_node("CableLift")
	var p: PlayerRig = pt.p1()
	var q: PlayerRig = pt.p2()
	var top: Node3D = l.get_node("TopStation")
	var s := "line %.0f m" % l.far
	for k: Vector2 in l._knots:
		s += "  %.0f: floor %.1f over ground %.1f" % [k.x, k.y, k.y - l._land(k.x)]
	pt.log_line(s)
	var draw := DisplayServer.get_name() != "headless"
	if OS.get_environment("M1L") != "OFF":
		await _down_with_chest(pt, p, q, top, draw)
	if OS.get_environment("M1L") != "CHEST":
		await _back_and_off(pt, p, q, draw)


func _down_with_chest(pt, p: PlayerRig, q: PlayerRig, top: Node3D, draw: bool) -> void:
	var deck := l.deck_point(true)
	# on foot up the ramp and into the basket
	var ramp := top.find_child("Ramp", true, false) as Node3D
	await pt.place_player(q, deck + Vector3(0, 0.1, 0), 0.0)
	var long: float = ((ramp.find_children("*", "CollisionShape3D", true, false)[0] as CollisionShape3D).shape as BoxShape3D).size.z
	var low: Vector3 = ramp.global_transform * Vector3(0, 0, -long * 0.5 - 0.8)
	if low.y > deck.y:
		low = ramp.global_transform * Vector3(0, 0, long * 0.5 + 0.8)
	await pt.place_player(p, Vector3(low.x, Landscape.ground(low.x, low.z) + 0.1, low.z), 0.0)
	var mid_ramp := ramp.global_position
	await pt._key_walk(p, mid_ramp + (mid_ramp - low).normalized() * (long * 0.5 + 0.9))
	await pt._key_walk(p, deck)
	pt.check(absf(p.global_position.y - deck.y) < 0.15, "P1 walks up the ramp onto the deck (%.2f m off its height)" % (p.global_position.y - deck.y))
	# the chest
	await pt.look_at_point(p, l.chest.global_position + Vector3.UP * 0.3)
	var chest_side := (deck - l.chest.global_position).normalized()
	await pt.place_player(p, l.chest.global_position + chest_side * 1.5, 0.0)
	await pt.look_at_point(p, l.chest.global_position + Vector3.UP * 0.3)
	await pt.wait(0.3)
	pt.check("No keyhole" in p.thought and not "Naresh" in p.thought, "looking at the chest: \"%s\" (prompt: %s)" % [p.thought, p.prompt_text])
	if draw:
		await pt.shot("m1l_chest")
		await pt.obs_shot("m1l_hut", top.global_transform * Vector3(9, 3.5, -7), top.global_position + Vector3.UP * 1.5)
	await pt.tap(KEY_E)
	await pt.wait(0.8)
	pt.check(p.held == l.chest, "P1 has the chest in their hands")
	var mid: Vector3 = l.baskets[0].global_position
	await pt._key_walk(p, l.baskets[0].global_transform * Vector3(0, 0, 2.4), 14.0)
	await pt._key_walk(p, l.baskets[0].global_transform * Vector3(0, 0, 0.9), 8.0)
	p.yaw = l.baskets[0].global_rotation.y
	p.pitch = -0.5
	await pt.wait(0.6)
	await pt.tap(KEY_X)
	await pt.wait(1.5)
	pt.check(l._loads.has(l.chest), "the chest stands in the basket (%.1f m from its middle)" % l.chest.global_position.distance_to(mid))
	# down with both and the chest: the cord
	await _into(pt, q, 0, 0.35, 0.95)
	await _into(pt, p, 0, 0.3)
	await _aim_area(pt, p, "CordZone", l.baskets[0])
	await pt.wait(0.2)
	pt.log_line("prompt at the cord: " + p.prompt_text)
	await pt.tap(KEY_E)
	pt.check(l.going == 1, "P1 pulls the cord: it goes")
	pt.check(l.riders.size() == 2, "both ride in one basket")
	if draw:
		await _pictures(pt, p, q)
	var t := await _ride(pt, 90.0)
	pt.check(l.at_m >= l.far, "down in %.0f s" % t)
	pt.check(l.riders.get(p) == l.baskets[0] and l.riders.get(q) == l.baskets[0], "both are still in it at the foot")
	pt.check(l.chest.global_position.distance_to(l.baskets[0].global_position) < 1.5, "the chest came along")
	pt.check(float(least["road"]) > 5.2 and float(least["land"]) > 1.5, "least height over a road %.1f m, over the land %.1f m" % [least["road"], least["land"]])
	# off at the foot with the legs
	await pt._key_walk(p, l.baskets[0].global_transform * Vector3(0.1, 0, -2.6))
	pt.check(not l.riders.has(p), "P1 walks out onto the lower deck")


func _back_and_off(pt, p: PlayerRig, q: PlayerRig, draw: bool) -> void:
	# P1 at the foot, P2 in the basket down there, sent up with the lever
	l.at_m = l.far
	l.going = 0
	l.speed = 0.0
	await pt.physics_frames(3)
	await _into(pt, q, 0)
	var foot: Node3D = l.get_node("FootStation")
	var stand := foot.global_transform * Vector3(0, 0.05, 2.2)
	await pt.place_player(p, stand, 0.0)
	await _aim_area(pt, p, "LeverZone", foot)
	await pt.wait(0.2)
	pt.log_line("prompt at the lever: " + p.prompt_text)
	await pt.tap(KEY_E)
	pt.check(l.going == -1, "the lever sends P2 up again")
	await pt.wait(6.0)
	await pt.tap(KEY_E)
	pt.check(l.going == 0, "pulled on the way it stops it")
	await pt.wait(3.0)
	await pt.tap(KEY_E)
	pt.check(l.going == 1, "pulled once more it brings P2 back")
	await _ride(pt, 30.0)
	pt.check(l.at_m >= l.far, "and it stands at the foot")
	# P1 walks in beside P2, pulls the cord, and steps off halfway: out at the back, on their own legs
	var b := l.baskets[0]
	await pt.place_player(p, b.global_transform * Vector3(0.3, 0.05, -2.8), 0.0)
	await pt._key_walk(p, b.global_transform * Vector3(0.3, 0, -0.4))
	pt.check(l.riders.get(p) == b and l.riders.get(q) == b, "P1 walks in from the deck, both stand in one basket")
	await _aim_area(pt, p, "CordZone", b)
	await pt.wait(0.2)
	await pt.tap(KEY_E)
	await _ride(pt, 60.0, func() -> bool: return l.at_m < 262.0)
	p.pitch = 0.0
	p.yaw = b.global_rotation.y
	var was: Vector3 = p.global_position
	pt.key(KEY_W, true)
	await pt.wait(0.9)
	pt.key(KEY_W, false)
	await pt.wait(2.0)
	pt.check(not l.riders.has(p) and l.jumped == 1, "P1 steps off halfway and lands in the snow: %.1f m down, %d shape" % [was.y - p.global_position.y, l.jumped])
	pt.check(l.riders.get(q) == b, "P2 rides on")
	if draw:
		await pt.place_player(p, p.global_position + Vector3(1.5, 0.2, 1.5), 0.0)
		await pt.look_at_point(p, (l._snow.holes[0] as Node3D).global_position)
		await pt.shot("m1l_hole")
	await _ride(pt, 90.0)
	pt.check(l.at_m <= 0.0, "it goes on to the top without P1")
	# the laundry
	var d: Dictionary = l._clothes[0]
	var body: Node3D = d["body"]
	l._knock(d, null)
	var ball := Snowball.new()
	l.get_parent().add_child(ball)
	ball.global_position = body.global_position + Vector3(2.5, -0.5, 0)
	ball.linear_velocity = Vector3(-22, 0, 0)
	ball._thrown = true
	var n := l.knocks
	await pt.wait(0.6)
	pt.check(l.knocks == n + 1, "a snowball on the trousers knocks")
	# drivers
	pt.log_line("drivers who saw it: %d" % l.startled)


func _pictures(pt, p, q) -> void:
	var lane: Route = pt.boot.builder.network.road("home_lane")
	var at := l._spot(228.0)
	await pt.van_to(Vector3(at.x, 0, at.z))
	await pt.place_player(q, pt.camper().global_position + Vector3(4, 0.5, 5), 0.0)
	for m: float in [60.0, 140.0, 196.0, 222.0]:
		await _ride(pt, 60.0, func() -> bool: return l.at_m >= m)
		p.pitch = -0.25
		p.yaw = l.baskets[0].global_rotation.y
		await pt.look_at_point(q, l.baskets[0].global_position)
		await pt.shot("m1l_ride%d" % int(m))
	var seat: Node3D = pt.camper().seat_nodes["driver"]
	await pt.obs_shot("m1l_van", seat.global_position + Vector3.UP * 0.62 - pt.camper().global_basis.z * 0.35, l.baskets[0].global_position + Vector3.UP * 1.5)
	await pt.obs_shot("m1l_side", pt.camper().global_position + Vector3(32, 7, 12), l.baskets[0].global_position)
	await _into(pt, q, 0, 0.35, 0.95)
