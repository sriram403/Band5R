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
	# the station
	var lane: Route = pt.boot.builder.network.road("home_lane")
	var town: Vector3 = pt.boot.builder.poi["town_fuel"]
	var at := int(lane.nearest(town.x, town.z)["index"])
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
	p.thought_t = 0.0
	st.opening_mode = false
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
