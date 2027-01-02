extends RefCounted
## The opening for two people on two PCs (List 16), New game until both drive off from P2's house. This game is the host, P1 on the
## real keys; P2 is a second game (tools/net_opening.sh starts both) whose key presses cross the line. After each step both
## PCs are asked the same: what P2 reads (phone, thoughts, list, prompt), who sits and holds what, and where every single
## thing round the players stands. `--netcut=<state|place|seen|came|home|went>` on the host breaks that part of the link: it must fail.

const HANDS := preload("res://scripts/net/NetHands.gd")
const MOST_WAIT := 150.0

var pt: PlayTest
var boot: Boot
var net: NetCoop
var c: Camper
var table: Array = []


func run(t: PlayTest) -> void:
	pt = t
	boot = pt.boot
	c = pt.camper()
	for k in 60:
		if boot.has_node("NetCoop"):
			break
		await pt.wait(0.1)
	net = boot.get_node_or_null("NetCoop") as NetCoop
	pt.check(net != null and net.is_host and net.mirror != null, "this game hosts the real world (start it with tools/net_opening.sh)")
	if net == null or net.mirror == null:
		return
	for a in Args.user():
		if a.begins_with("--netcut="):
			for x in a.get_slice("=", 1).split(","):
				net.mirror.cut[x] = true
	pt.check(await pt.until(func() -> bool: return net.mirror._live, MOST_WAIT), "the guest comes in and gets the world")
	if not net.mirror._live:
		return
	await pt.wait(2.0)
	var part := OS.get_environment("L16_PART")
	if part in ["", "all", "home"]:
		await _home()
	if part in ["", "all", "road"]:
		await _road()
	if part in ["", "all", "together"]:
		await _together()
	if part in ["all", "way"]:
		await _way()
	pt.check(net.connected, "still connected at the end")
	pt.log_line("mirror %s, sending %.0f KB/s, nodes %d" % [net.mirror.stats, net._kb_out, net.mirror.nodes.size()])
	pt.log_line("TABLE step | host and guest agree | what differs")
	for r in table:
		pt.log_line("TABLE %s | %s | %s" % r)
	tell("quit", null)
	await pt.wait(0.6)


# --- P2's hands ------------------------------------------------------------------------

func tell(what: String, data: Variant) -> void:
	net.send(&"rx_event", [what, data])


func press(action: String, s := 0.12) -> void:
	tell("press", [action, s])
	await pt.wait(s + 0.35)


func p2_look(at: Vector3) -> void:
	var p := pt.p2()
	var eye := p.global_position + Vector3.UP * p.eye_height
	p.yaw = atan2(-(at.x - eye.x), -(at.z - eye.z))
	p.rotation.y = p.yaw
	p.pitch = atan2(at.y - eye.y, Vector2(at.x - eye.x, at.z - eye.z).length())
	net.bump_epoch()
	await pt.wait(0.45)


func p2_to(at: Vector3, dist: float, side: Vector3) -> void:
	await pt.go_to(pt.p2(), at, dist, side)
	await p2_look(at)


# --- both asked the same -----------------------------------------------------------------

func ask(what: String, data: Variant) -> Variant:
	net.answers.clear()
	tell(what, data)
	await pt.until(func() -> bool: return not net.answers.is_empty(), 5.0)
	return net.answers[0] if not net.answers.is_empty() else null


func same(a: Variant, b: Variant, slack: float) -> bool:
	if a is Vector3 and b is Vector3:
		return (a as Vector3).distance_to(b) < slack
	if a is float and b is float:
		return absf(a - b) < 0.16
	return str(a) == str(b)


func step(what: String, moving := false) -> void:
	await pt.wait(1.2)
	var mine: Dictionary = HANDS.facts(boot, net)
	var ids := []
	var near := [pt.p1().global_position, pt.p2().global_position, c.global_position]
	for i in net.mirror.nodes.size():
		var n := net.mirror.node(i) as VisualInstance3D
		if n != null and n.is_inside_tree() and not net.mirror._hot.has(i) and near.any(func(q: Vector3) -> bool: return q.distance_to(n.global_position) < 14.0):
			ids.append(i)
	var here := HANDS.places(net.mirror, ids)
	var theirs: Variant = await ask("facts", null)
	var there: Variant = await ask("places", ids)
	var odd := []
	if theirs is Dictionary:
		for k: String in mine:
			if not same(mine[k], theirs[k], 4.0 if moving else 0.25):
				odd.append("%s: host '%s' guest '%s'" % [k, mine[k], theirs[k]])
	else:
		odd.append("no answer")
	var off := {}
	var seen := 0
	if there is Array and not moving:
		for k in ids.size():
			var h: Array = here[k]
			var g: Array = there[k]
			if not h.is_empty() and h[1]:
				seen += 1
			if h.is_empty() or (not h[1] and (g.is_empty() or not g[1])):
				continue
			if g.is_empty() or h[1] != g[1] or (h[0] as Vector3).distance_to(g[0]) > 0.12:
				var n := net.mirror.node(ids[k])
				if n == null or not n.is_inside_tree() or HANDS.places(net.mirror, [ids[k]])[0] != h:
					continue            # it moved while we asked
				var who := "%s/%s" % [n.get_parent().name, n.name]
				off[who] = "missing" if g.is_empty() else "host sees it, guest not" if h[1] and not g[1] else "guest sees it, host not" if g[1] and not h[1] else "%.2f m off" % (h[0] as Vector3).distance_to(g[0])
	if not off.is_empty():
		odd.append("%d things: %s" % [off.size(), str(off).left(420)])
	table.append([what, "yes" if odd.is_empty() else "NO", "; ".join(odd)])
	pt.check(odd.is_empty(), "%s: both PCs show the same (%d things looked at)%s" % [what, seen, "" if odd.is_empty() else ": " + "; ".join(odd)])


func shots(tag: String) -> void:
	tell("shot", tag)
	await pt.shot("l16_net_" + tag)


# --- the opening ---------------------------------------------------------------------------

func _home() -> void:
	var st: Story = boot.story
	var house := boot.world.get_node("P2Home") as HouseInterior
	var side: Vector3 = house.global_basis * Vector3(0, 0, 1)
	await step("New game, both at home")
	await shots("start")
	# P2 walks with her own feet
	var from := pt.p2().global_position
	tell("walk", [Vector2(0, 1), 0.7])
	await pt.wait(1.2)
	pt.check(pt.p2().global_position.distance_to(from) > 0.6, "P2 walks (%.2f m)" % pt.p2().global_position.distance_to(from))
	await step("P2 walks in the house")
	await press("phone_raise")
	await step("P2 takes the phone out")
	await shots("phone")
	for a: String in ["phone_ok", "phone_left", "phone_down", "phone_ok"]:
		await press(a)
	await pt.wait(4.0)
	await step("P2 reads the chats")
	await press("phone_raise")
	pt.check(st.opening_steps[1] == 1, "P2's phone sends them for the batteries (%s)" % [st.opening_steps])
	await p2_to(house.to_global(Vector3(-3.0, 0.85, -1.92)), 1.5, side)
	await press("interact")
	await pt.wait(0.8)
	await step("P2 opens the drawer")
	if house.battery_pack != null:
		await p2_to(house.battery_pack.global_position + Vector3.UP * 0.05, 1.3, side)
		await press("interact")
		await press("flashlight")
		await pt.wait(2.4)
	await step("batteries in, torch on")
	pt.check(pt.p2().flashlight.visible, "the torch works")
	await p2_to(house.to_global(Vector3(0, 1.3, 4.48)), 1.5, side)
	if not house.front_open:
		await press("interact")
	await pt.wait(0.8)
	await step("P2 opens the front door")
	await p2_to(house.to_global(house.shed + Vector3(0, 1.3, 3.46)), 1.5, side)
	await press("interact")
	await pt.wait(0.8)
	await p2_to(house.fuel_can.global_position + Vector3.UP * 0.2, 1.4, side)
	await press("interact")
	pt.check(pt.p2().held == house.fuel_can, "P2 takes the can")
	await step("P2 carries the can")
	await shots("can")
	await p2_to(house.drum.to_global(Vector3(0, 0.85, 0.75)), 1.25, side)
	await press("interact", 5.5)
	await p2_to(house.to_global(Vector3(7.4, 0.3, 0.6)), 1.2, side)
	await pt.wait(1.0)
	await press("interact")
	if pt.p2().held != null:
		await press("drop")
	await step("P2 fills it and puts it down")
	await p2_to((house.get_node("MapDesk") as Node3D).global_position, 1.2, side)
	await press("interact")
	await press("map")
	await step("P2 has the map up")
	await shots("map")
	await press("map")
	pt.check(st.opening_steps[1] == 4, "P2's jobs in the house are done (%s)" % [st.opening_steps])
	# P1
	await pt.tap(KEY_P, 0.2)
	for k: Key in [KEY_ENTER, KEY_LEFT, KEY_DOWN, KEY_ENTER]:
		await pt.tap(k, 0.2)
	await pt.wait(4.0)
	await pt.tap(KEY_P, 0.2)
	await step("P1 reads the phone")
	await pt.go_to(pt.p1(), c.global_transform * Vector3(-1.2, 1.2, -1.8), 2.2, -c.global_basis.x)
	await pt.hold_physics(KEY_T, 4.5)
	pt.check(not c.attack.tarped, "P1 winds the tarp off")
	await step("the tarp is off")
	var wheel := boot.world.find_child("HomeWheel", true, false) as Carryable
	await pt.look_at_point(pt.p1(), wheel.global_position)
	await pt.go_to(pt.p1(), wheel.global_position, 1.3, c.global_basis.z)
	await pt.tap(KEY_E)
	await step("P1 holds the wheel")
	pt.p1().drop_held()
	pt.get_tree().call_group("home_start", "make_ready")
	await pt.wait(1.0)
	await step("the van's wheel is on")


func _road() -> void:
	var lane: Route = boot.builder.network.road("home_lane")
	if c.tyre.held_at_home():
		pt.get_tree().call_group("home_start", "make_ready")
		await pt.wait(1.0)
	var ev: KnotEvents = boot.builder.traffic.events
	ev._deal_all()
	for at: String in KnotEvents.MAY:
		ev._due[at] = false
	ev._on_t = 0.0
	ev.on = true
	await pt.wait(4.0)
	await pt.enter_door(pt.p1(), "driver")
	await step("P1 gets in, engine on")
	# P2 comes along to look at both jams: what stands there must stand on her screen too
	for at: String in ["drive", "fields"]:
		var j := ev.standing_at(at) as KnotPuzzle
		if j == null:
			pt.check(false, "no jam at %s" % at)
			continue
		await pt.place_player(pt.p2(), j.spot(-9.0, 12.0) + Vector3.UP * 2.0, 0.0)
		await p2_look(j.global_position + Vector3.UP)
		await step("the jam at %s stands" % at)
		await shots("jam_" + at)
		await pt._solve_jam(at)
		await step("the jam at %s is solved" % at)
	await pt.enter_door(pt.p1(), "driver")
	# the drive to the nails
	var i := Roadworks.AT - 60
	var f := lane.forward(i)
	c.global_transform = Transform3D(Basis.looking_at(Vector3(f.x, 0, f.z), Vector3.UP), lane.point(i) - lane.right(i) * 2.0 + Vector3.UP * 0.8)
	c.linear_velocity = Vector3.ZERO
	c.snap_visuals()
	await pt.place_player(pt.p2(), lane.point(Roadworks.AT + 6) - lane.right(Roadworks.AT + 6) * 11.0 + Vector3.UP, 0.0)
	await p2_look(lane.point(Roadworks.AT) + Vector3.UP)
	c.engine_on = true
	c.set_parking_brake(false)
	pt.key(KEY_W, true)
	await pt.wait(2.5)
	await step("P1 drives", true)
	pt.key(KEY_W, false)
	await pt.drive_until(lane, 630, func() -> bool: return c.tyre_flat, 120.0)
	pt.check(c.tyre_flat, "the truck's nails puncture the van")
	if not c.tyre_flat:
		c.puncture(true, c.to_global(Vector3(-2.0, 0, -3.0)))
	c.set_parking_brake(true)
	await pt.wait(2.0)
	await pt.place_player(pt.p2(), c.to_global(Vector3(-6.0, 1.0, 2.0)), 0.0)
	await p2_look(c.global_position + Vector3.UP)
	await step("flat tyre, truck and nails")
	await shots("nails")
	await pt.tap(KEY_E)
	await pt.wait(1.2)
	await pt._change_tyre(pt.p1(), false)
	await pt.place_player(pt.p2(), c.to_global(Vector3(-5.0, 1.0, 0.0)), 0.0)
	await p2_look(c.global_position + Vector3.UP)
	await step("the wheel is changed")
	await shots("wheel")


## The one jam between P2's house and the windmill (KnotEvents.STRETCH): the host picks it, the guest sees the same one.
func _way() -> void:
	var tr: Traffic = boot.builder.traffic
	var ev: KnotEvents = tr.events
	var lane: Route = (tr.turnings["home"] as Turning).road
	var i := (tr.turnings["p2"] as Turning).i + 8
	var f := lane.forward(i)
	c.global_transform = Transform3D(Basis.looking_at(Vector3(f.x, 0, f.z), Vector3.UP), lane.point(i) - lane.right(i) * 2.4 + Vector3.UP * 0.8)
	c.linear_velocity = Vector3.ZERO
	c.set_parking_brake(true)
	c.snap_visuals()
	boot.story.opening_mode = false
	boot.story.index = boot.story.index_of("to_windmill")
	boot.story.flags["knot_seen"] = true
	boot.story.flags["knot_fields"] = true
	if ev._ready_at.is_empty():
		ev._deal_all()
	ev._on_t = 99.0
	ev.on = true
	await pt.wait(5.0)
	var up := ev.standing.filter(func(j: KnotPuzzle) -> bool: return j.turning.key in KnotEvents.STRETCH)
	pt.check(up.size() == 1, "online: one jam on the way to the windmill (%s)" % [up.map(func(j: KnotPuzzle) -> String: return j.turning.key)])
	if up.size() != 1:
		return
	var j: KnotPuzzle = up[0]
	tr.flow = false
	await pt.place_player(pt.p1(), j.spot(-11.0, 11.0) + Vector3.UP * 2.0, 0.0)
	await pt.place_player(pt.p2(), j.spot(-9.0, 12.0) + Vector3.UP * 2.0, 0.0)
	await p2_look(j.spot(0.0, 0.0) + Vector3.UP)
	await pt.wait(1.5)
	await step("the jam at %s stands on both PCs" % j.turning.key)


func _together() -> void:
	var house := boot.world.get_node("P2Home") as HouseInterior
	var side: Vector3 = house.global_basis * Vector3(0, 0, 1)
	var lane: Route = boot.builder.network.road("home_lane")
	if c.tyre.held_at_home():
		pt.get_tree().call_group("home_start", "make_ready")
		await pt.wait(1.0)
	for p in boot.players:
		if p.seat != null:
			p.force_exit = true
	await pt.physics_frames(3)
	var bottom := lane.point(int(lane.nearest(house.global_position.x, house.global_position.z)["index"]))
	var top := house.to_global(Vector3(0, 0.1, 4.8)).lerp(bottom, 0.25)
	var up := (top - bottom) * Vector3(1, 0, 1)
	c.global_transform = Transform3D(Basis.looking_at(up.normalized(), Vector3.UP), top + Vector3.UP * 0.9)
	c.linear_velocity = Vector3.ZERO
	c.set_parking_brake(true)
	c.snap_visuals()
	await pt.wait(2.5)
	await step("the van stands at P2's house")
	await p2_to(c.global_transform * Vector3(-0.4, 1.3 + Camper.BODY_Y, 2.96), 1.5, c.global_basis.z)
	if not c.back_doors.open:
		await press("interact")
	await pt.wait(1.0)
	pt.check(c.back_doors.open, "P2 opens the back of the van")
	await step("the back doors stand open")
	await shots("back")
	for thing: Carryable in [house.coolant_jug, house.fuel_can]:
		await p2_to(thing.global_position + Vector3.UP * 0.2, 1.4, side)
		await press("interact")
		pt.check(pt.p2().held == thing, "P2 takes the %s" % thing.item_name)
		await pt._at_shelf(pt.p2(), 1 if thing is FuelCan else 2)
		await p2_look((c._body_root.get_node("RackSlot%d" % (1 if thing is FuelCan else 2)) as Node3D).global_position)
		await press("interact")
		pt.check(thing.stowed_in != null, "and stows it in the van ('%s')" % pt.p2().prompt_text)
	await step("P2's things ride in the back")
	# up into the back with the jump key, and out again
	await pt.place_player(pt.p2(), c.to_global(Vector3(0, 0.6, 3.9)), 0.0)
	await p2_look(c.to_global(Vector3(0, 1.6, 0)))
	await press("jump")
	await pt.wait(0.8)
	pt.check(pt.p2().inside != null, "P2 jumps into the back")
	await step("P2 stands in the back")
	await shots("inside")
	tell("walk", [Vector2(0, -1), 2.5])
	await pt.wait(3.0)
	pt.check(pt.p2().inside == null, "and walks out again")
	await step("P2 is out of the back")
	# a snowball
	await pt.enter_door(pt.p1(), "driver")
	var door := c.global_transform * Vector3(1.2, 1.2, -1.8)
	await p2_to(door, 2.2, c.global_basis.x)
	await press("enter")
	await pt.wait(1.2)
	pt.check(pt.p2().seat_role == "passenger", "P2 gets in beside P1 ('%s')" % pt.p2().prompt_text)
	await step("both sit in the van")
	await shots("seats")
	if not c.engine_on:
		await pt.tap(KEY_Q)
		await pt.wait(1.0)
	c.set_parking_brake(false)
	var from := c.global_position
	pt.key(KEY_S, true)
	await pt.wait(3.0)
	await step("they drive off", true)
	pt.key(KEY_S, false)
	pt.check(c.global_position.distance_to(from) > 2.0, "the van rolls (%.1f m)" % c.global_position.distance_to(from))
	pt.check(pt.p2().seat != null and pt.p1().seat != null, "nobody fell out")
