extends RefCounted
## List 14, no. 22, 35 and 38: the bubble thinks (dots, then word by word, and stays from its last word on), the town's
## petrol station and a big jam in sight are thought of from the driver's seat.

var pt: PlayTest


func _van(lane: Route, i: int) -> void:
	var c := pt.camper()
	var f := lane.forward(i)
	c.freeze = false
	c.global_transform = Transform3D(Basis.looking_at(Vector3(f.x, 0, f.z), Vector3.UP), lane.point(i) - lane.right(i) * 2.4 + Vector3.UP * 0.8)
	c.linear_velocity = Vector3.ZERO
	c.angular_velocity = Vector3.ZERO
	c.set_parking_brake(true)
	c.snap_visuals()
	c.reset_physics_interpolation()


## List 17: "the engine is off" goes as soon as it runs, and does not come with it running.
func _no_longer_true(p: PlayerRig) -> void:
	var c := pt.camper()
	c.freeze = false
	c.set_parking_brake(true)
	await pt.seat_p1_driver()
	c.engine_on = false
	c.fuel = 20.0
	await pt.key(KEY_W, true)
	pt.check(await pt.until(func() -> bool: return p.thought_t > 0.0 and p.thought.contains("engine is off"), 4.0), "foot down, engine off: '%s'" % p.thought)
	await pt.key(KEY_W, false)
	c.engine_on = true
	pt.check(await pt.until(func() -> bool: return p.thought_t <= 0.0, 0.5), "the engine runs: the thought is gone at once")
	c.engine_on = false
	await pt.physics_frames(2)
	# too hot AND a flat tyre, at speed: the heat is thought of, and it stays while the van slows down
	c.engine_on = true
	var hub: String = c.tyre.hub
	c.tyre_flat = true
	c.tyre.hub = "flat"
	c.temp = 121.0
	c._why_t = 0.0
	c._tell_driver(1.0, 1.0, 9.0)
	pt.check(p.thought_t > 0.0 and p.thought.contains("too hot"), "fast, hot and flat: '%s'" % p.thought)
	await pt.physics_frames(20)
	pt.check(p.thought_t > 0.0 and p.thought.contains("too hot"), "it is still there 20 ticks later, the van standing")
	c.temp = 60.0
	pt.check(await pt.until(func() -> bool: return p.thought_t <= 0.0, 0.5), "cooled down: gone")
	c.tyre_flat = false
	c.tyre.hub = hub
	c.engine_on = false
	p.exit_vehicle()
	await pt.wait(0.5)


## The dead pump sends nobody with a can to look for a can; with petrol in it, nothing at all.
func _pump(p: PlayerRig, can: FuelCan) -> void:
	var town := pt.get_tree().root.find_children("*", "TownFuel", true, false)[0] as TownFuel
	var hand := town.find_child("Nozzle3", true, false) as Node3D
	hand.set_meta("tries", 1)
	p.thought_t = 0.0
	town._try_pump(hand, p)
	pt.check(await pt.until(func() -> bool: return p.thought_t > 0.0 and p.thought.contains("can in the shop"), 2.0), "empty hands at the pump: '%s'" % p.thought)
	can.litres = 0.0
	can.freeze = false
	p.pick_up(can)
	pt.check(await pt.until(func() -> bool: return p.thought_t <= 0.0, 0.5), "a can in the hand: that is gone")
	town._try_pump(hand, p)
	pt.check(await pt.until(func() -> bool: return p.thought_t > 0.0, 2.0) and p.thought.contains("somewhere else"), "an empty can in the hand: '%s'" % p.thought)
	can.litres = 8.0
	pt.check(await pt.until(func() -> bool: return p.thought_t <= 0.0, 0.5), "filled: gone")
	town._try_pump(hand, p)
	await pt.wait(1.5)
	pt.check(p.thought_t <= 0.0, "with petrol in the hand the pump makes nobody wonder")
	p.drop_held()


func run(t: PlayTest) -> void:
	pt = t
	var c := pt.camper()
	var p := pt.p1()
	var st: Story = pt.boot.story
	var bub: Control = (pt.boot.huds.filter(func(h: PlayerHUD) -> bool: return h.player == p)[0] as PlayerHUD).bubble
	await pt.fresh_hands()
	p.think("Hm... maybe the engine is off?", 2.0)
	await pt.wait(0.35)
	pt.check(bub.visible and bub._said == 0, "first only dots")
	await pt.shot("l14_think_0_dots")
	await pt.until(func() -> bool: return bub._said > 0, 2.0)
	pt.check(bub._said > 0 and not bub.done(), "then word by word: '%s'" % bub._text.left(bub._said))
	await pt.until(func() -> bool: return bub._said > 10, 3.0)
	await pt.shot("l14_think_1_words")
	pt.check(await pt.until(func() -> bool: return bub.done(), 5.0) and p.thought_t > 1.8, "the time runs from the last word (%.2f)" % p.thought_t)
	await pt.shot("l14_think_2_done")
	pt.check(await pt.until(func() -> bool: return p.thought_t <= 0.0, 3.0), "and it goes")
	await _no_longer_true(p)
	# the station
	var lane: Route = pt.boot.builder.network.road("home_lane")
	var town: Vector3 = pt.boot.builder.poi["town_fuel"]
	var at := int(lane.nearest(town.x, town.z)["index"])
	c.fuel = 6.0
	p.enter_seat(c, c.seat_nodes["driver"], "driver")
	st.flags.erase("town_fuel_filled")
	st.opening_mode = true
	st.opening_steps = [1, 0]
	_van(lane, at - int(130.0 / Route.SAMPLE_SPACING))
	await pt.wait(1.0)
	pt.check(not st.flags.has("station_thought"), "far from the station: nothing yet (%.0f m)" % c.global_position.distance_to(town))
	_van(lane, at - int(70.0 / Route.SAMPLE_SPACING))
	pt.check(await pt.until(func() -> bool: return p.thought_t > 0.0 and p.thought.contains("some fuel here"), 3.0), "in sight of it: '%s'" % p.thought)
	await pt.wait(3.0)
	await pt.shot("l14_think_3_station")
	# List 17: past it nothing calls them back, and with petrol along it never comes
	p.thought_t = 4.0
	_van(lane, at + int(190.0 / Route.SAMPLE_SPACING))
	pt.check(await pt.until(func() -> bool: return p.thought_t <= 0.0, 0.5), "past the station that thought is gone")
	await pt.wait(1.5)
	pt.check(p.thought_t <= 0.0, "and nothing says to turn back ('%s')" % (p.thought if p.thought_t > 0.0 else ""))
	st.flags.erase("station_thought")
	var can: FuelCan = await pt.reset_can("home_can", 8.0)
	can.freeze = true
	_van(lane, at - int(70.0 / Route.SAMPLE_SPACING))
	can.global_position = c.global_position + Vector3.UP * 1.5
	await pt.wait(1.5)
	pt.check(p.thought_t <= 0.0, "a can with petrol in the van: no thought of fuel at the station")
	can.litres = 0.0
	pt.check(await pt.until(func() -> bool: return p.thought_t > 0.0 and p.thought.contains("some fuel here"), 2.0), "the can empty: it comes")
	can.litres = 8.0
	pt.check(await pt.until(func() -> bool: return p.thought_t <= 0.0, 0.5), "filled: it goes at once")
	st.opening_mode = false
	p.exit_vehicle()
	await pt.wait(0.5)
	await _pump(p, can)
	can.freeze = true
	can.global_position = Vector3(0, -50, 0)
	p.enter_seat(c, c.seat_nodes["driver"], "driver")
	# a jam that has to be solved, seen from afar
	var ev := pt.get_tree().root.find_children("KnotEvents", "", true, false)[0] as KnotEvents
	var j := ev.set_up("second", 0, "fields", false)
	var i := j.turning.i
	_van(lane, i - int(450.0 / Route.SAMPLE_SPACING))      # List 15, no. 12: it comes much sooner; here the hill still hides it
	await pt.wait(1.0)
	pt.check(not p.thought.contains("big jam"), "450 m off, behind the hill: nothing yet")
	p.thought_t = 0.0
	_van(lane, i - int(95.0 / Route.SAMPLE_SPACING))
	pt.check(await pt.until(func() -> bool: return p.thought_t > 0.0 and p.thought.contains("big jam"), 3.0), "in sight: '%s' (%.0f m from the junction)" % [p.thought, c.global_position.distance_to(lane.point(i))])
	await pt.wait(3.5)
	await pt.shot("l14_think_4_jam")
	# the first of its cars moved: nobody goes on wondering whether to help
	p.thought_t = 0.0
	ev.now = j
	ev._once(p, "stuck", "Nobody's moving... maybe I should get out and help them.", 5.0)
	await pt.physics_frames(5)
	pt.check(p.thought_t > 0.0 and p.thought.contains("Nobody's moving"), "beside the jam: '%s'" % p.thought)
	j.moved = 1
	pt.check(await pt.until(func() -> bool: return p.thought_t <= 0.0, 0.5), "one drove on: gone")
