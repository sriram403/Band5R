extends RefCounted
## P1's start at home (List 13), played by the player's own keys: the cover off, the wheel on, tape, bonnet, coolant,
## petrol, then away. Before the wheel is on the van stays; skipping from the menu leaves it whole.

var pt: PlayTest
var c: Camper
var p: PlayerRig
var tent: Node3D
var walked := 0.0


func _at(x: float, z: float) -> Vector3:
	var g := tent.to_global(Vector3(x, 0, z))
	g.y = Landscape.ground(g.x, g.z)
	return g


func _walk(x: float, z: float, what := "a step") -> void:
	var to := _at(x, z)
	walked += Vector2(to.x - p.global_position.x, to.z - p.global_position.z).length()
	pt.check(await pt.walk_to(p, to, what, 0.35, 15.0), "walks to %s" % what)
	await pt.physics_frames(12)


func _look(at: Vector3) -> String:
	await pt.look_at_point(p, at)
	await pt.wait(0.35)
	await pt.look_at_point(p, at)
	await pt.wait(0.1)
	return p.prompt_text


func _body(x: float, y: float, z: float) -> Vector3:
	return c._body_root.global_transform * Vector3(x, y, z)


func _item(nm: String) -> Carryable:
	return pt.boot.world.find_child(nm, true, false) as Carryable


func _take(nm: String) -> void:
	var it := _item(nm)
	var off: Vector3 = {"wheel_brace": Vector3(0.14, 0, 0), "tape": Vector3.ZERO}.get(it.kind, Vector3(0, 0.08, 0))
	var says := await _look(it.global_transform * off)
	await pt.tap(KEY_E)
	await pt.wait(0.4)
	pt.check(p.held == it, "E takes %s ('%s')" % [nm, says])


## Put down with the key, on the free floor beside.
func _down(x: float, z: float) -> void:
	var it := p.held
	await _look(_at(x, z))
	await pt.tap(KEY_X)
	await pt.wait(0.5)
	pt.check(p.held == null, "%s is put down with the key" % (it.item_name if it != null else "nothing"))


func run(t: PlayTest) -> void:
	pt = t
	c = pt.camper()
	p = pt.p1()
	var st: Story = pt.boot.story
	tent = pt.boot.world.get_node("Homestead/VanTent")
	var ty: Variant = c.tyre
	await pt.wait(1.5)
	var from_clk := pt.clk()
	var lane: Route = pt.boot.builder.network.road("home_lane")
	var town: Vector3 = pt.boot.builder.poi["town_fuel"]
	var a := int(lane.nearest(c.global_position.x, c.global_position.z)["index"])
	var b := int(lane.nearest(town.x, town.z)["index"])
	var km := (absi(b - a) * Route.SAMPLE_SPACING + 40.0) / 1000.0
	pt.log_line("HOME fuel: %.2f km to the first station = %.1f L; tank %.1f L, can %.1f L" % [km, km * Camper.FUEL_PER_KM, c.fuel, (_item("FuelCan_home_can") as FuelCan).litres])
	pt.log_line("ground in the garage %s" % HomeYard.ground_under(pt.boot.builder, pt.boot.world.get_node("Homestead"), Vector2(-12, 15), Vector2(8.4, 11)))
	pt.check(c.attack.tarped and c.attack._tarp.visible, "the van starts under its cover")
	pt.check(ty.hub == "empty" and ty.raised >= 1.0 and ty.jack_placed() and ty.side() > 0.0, "right front wheel off, that corner on the jack: %s" % ty.state())
	pt.check(c.coolant < 0.5 and c.get_node("VanDamage").leaking(0), "coolant low, its hose drips")
	await pt.shot("l13_home_0_spawn")
	pt.tap(KEY_P, 0.2)
	await pt.wait(0.4)
	for k: Key in [KEY_ENTER, KEY_LEFT, KEY_DOWN, KEY_ENTER]:      # List 15: a list of chats, each read on its own
		await pt.tap(k, 0.2)
		await pt.wait(0.5)
	await pt.tap(KEY_P, 0.2)
	await pt.wait(0.5)
	pt.log_line("goal: '%s' / '%s'" % [st.objective_text(0), st.hint_text(0)])
	pt.check(st.objective_text(0).contains("front wheel"), "after the phone the goal is the wheel")
	# the cover
	await _walk(1.0, 9.0, "the garage")
	await _look(_body(0, 1.6, -3.5))
	await pt.shot("l13_home_1_cover")
	await _walk(-1.7, 6.0, "the van's nose")
	var says := await _look(_body(1.2, 1.2, -3.9))
	pt.check(says.contains("wind the tarp off") and says.contains("[T]"), "the cover offers itself at the nose: '%s'" % says)
	pt.key(KEY_T, true)              # T is the tarp's own key since List 14
	await pt.wait(1.1)
	await pt.shot("l13_home_2_pulling")
	await pt.wait(1.4)
	pt.key(KEY_T, false)
	pt.check(not c.attack.tarped and not c.attack._tarp.visible and c.attack._roll.visible, "held: it is off and rolled up")
	await pt.wait(6.0)          # the line on the screen goes
	await _pic("l13_home_3_garage", Vector3(3.4, 2.0, 7.2), Vector3(-1.6, 1.0, 0.5))
	await _pic("l13_home_3b_bench", Vector3(-1.5, 1.65, -0.3), Vector3(-4.0, 1.45, -0.5))
	await _pic("l13_home_3c_back", Vector3(3.6, 1.8, -4.6), Vector3(-2.5, 0.9, 0.5))
	# it cannot leave
	p.enter_seat(c, c.seat_nodes["driver"], "driver")
	await pt.wait(0.8)
	await pt.tap(KEY_Q)
	await pt.wait(1.5)
	var stood := c.global_position
	await pt.tap(KEY_SPACE)
	await pt.wait(0.2)
	pt.check(p.thought.contains("jack"), "the driver knows why the handbrake stays on: '%s'" % p.thought)
	await pt.hold_physics(KEY_W, 2.5)
	pt.check(c.global_position.distance_to(stood) < 0.05 and ty.raised >= 1.0, "without the wheel it does not leave (%.2f m)" % c.global_position.distance_to(stood))
	if c.engine_on:
		await pt.tap(KEY_Q)
	p.exit_vehicle()
	await pt.wait(0.5)
	# a save in the middle comes back as it was
	var kept: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.collect(pt.boot)))
	SaveGame.apply(pt.boot, kept)
	await pt.wait(1.5)
	pt.check(ty.hub == "empty" and ty.raised >= 1.0 and ty.jack_placed() and _item("HomeWheel") != null and ty.home_hold, "saved and loaded: still on the jack, the wheel still there")
	# the wheel
	await pt.place_player(p, _at(-2.4, 5.6) + Vector3.UP * 0.1, 0.0)
	await _walk(-2.55, 1.75, "the wheel")
	await _take("HomeWheel")
	await _walk(-2.55, 2.6, "the hub")
	says = await _look(ty.point("wheel"))
	pt.check(says.contains("Put the wheel on"), "the hub takes it: '%s'" % says)
	await pt.shot("l13_home_4_hub")
	await pt.tap(KEY_E)
	await pt.wait(0.4)
	pt.check(ty.hub == "wheel", "E puts it on")
	await _walk(-2.65, 0.65, "the brace on the bench")
	await _take("VanWheelBrace")
	await _walk(-2.35, 2.6, "the nuts")
	for k in 5:
		await pt.look_at_point(p, ty.point("nut%d" % k))
		await pt.wait(0.2)
		await pt.look_at_point(p, ty.point("nut%d" % k))
		pt.key(KEY_E, true)
		await pt.wait(1.45)
		pt.key(KEY_E, false)
		await pt.wait(0.15)
		if k == 1:
			await pt.shot("l13_home_5_nuts")
	pt.check(ty.nuts.max() <= 0.0, "five nuts tight: %s" % str(ty.nuts))
	await _down(-3.0, 3.6)
	await _walk(-2.7, 2.0, "the jack")
	says = await _look(ty.point("jack"))
	pt.key(KEY_E, true)
	await pt.wait(3.6)
	pt.key(KEY_E, false)
	pt.check(ty.raised <= 0.0 and not c.tyre_flat, "the jack is down, the wheel is on ('%s')" % says)
	await pt.wait(1.0)
	pt.check(int(st.flags.get("home_start", 0)) == 3 and not ty.home_hold and st.objective_text(0).contains("petrol station"), "the van may leave: '%s'" % st.objective_text(0))
	var wheel_s := pt.el_ms(from_clk) / 1000.0
	# the rest, each thing once
	await _walk(-2.6, -0.3, "the tape")
	await _take("HomeTape")
	await _walk(-2.6, 5.0, "the front")
	await _walk(-1.0, 6.0, "the hose")
	says = await _look(_body(0.75, 0.5, -4.1))
	await pt.shot("l13_home_6_hose")
	pt.check(says.contains("tape"), "the drip wants tape: '%s'" % says)
	await pt.hold_physics(KEY_E, 4.4)
	pt.check(not c.get_node("VanDamage").leaking(0), "taped")
	pt.check(is_instance_valid(p.held) and p.held.left == 1, "some tape is left for the road")
	await _down(-2.4, 6.2)
	await _walk(-0.2, 6.0, "the bonnet")
	says = await _look(_body(0, 1.45, -3.7))
	pt.check(says.contains("Open the bonnet"), "the bonnet: '%s'" % says)
	await pt.tap(KEY_B)
	await pt.wait(0.7)
	pt.check(c.bonnet.open, "B opens it")
	await pt.shot("l13_home_7_bonnet")
	await _pic("l13_home_7b_bay", Vector3(-1.4, 2.35, 5.5), Vector3(0.0, 1.45, 4.0))
	await _walk(-2.5, 5.4, "round the corner")
	await _walk(-2.6, -1.1, "the jug")
	await _take("HomeJug")
	await _walk(-2.6, 5.4, "back to the front")
	await _walk(-0.2, 6.0, "the radiator")
	says = await _look(_body(0, 1.45, -3.7))
	await pt.hold_physics(KEY_E, 2.2)
	pt.check(c.coolant > 0.95, "the coolant is in: %d%% ('%s')" % [int(c.coolant * 100.0), says])
	await _down(1.4, 7.0)
	await _look(_body(0, 1.45, -3.7))
	await pt.tap(KEY_B)
	await pt.wait(0.6)
	pt.check(not c.bonnet.open, "and shut again")
	await _walk(-2.6, 5.4, "round the corner")
	await _walk(-2.6, -1.8, "the can")
	await _take("FuelCan_home_can")
	await _walk(-2.5, -3.5, "the back")
	await _walk(2.4, -3.5, "round the back")
	await _walk(2.35, -1.2, "the filler")
	says = await _look(_body(-1.22, 1.4, 1.9))
	var had := c.fuel
	pt.key(KEY_E, true)
	await pt.wait(1.2)
	await pt.shot("l13_home_8_fuel")
	await pt.wait(2.2)
	pt.key(KEY_E, false)
	pt.check(c.fuel - had > 9.8, "half a can in: %.1f to %.1f L ('%s')" % [had, c.fuel, says])
	pt.check(not st.flags.has("town_fuel_filled"), "petrol from home does not count as the station's")
	await _down(3.0, -2.2)
	await _walk(2.4, 1.8, "the driver's door")
	says = await _look(_body(-1.15, 1.5, -1.9))
	await pt.tap(KEY_F)
	await pt.wait(1.0)
	pt.check(p.seat != null, "in at the driver's door ('%s')" % says)
	if p.seat == null:
		return
	var all_s := pt.el_ms(from_clk) / 1000.0
	pt.log_line("HOME time: wheel on after %.0f s, everything after %.0f s, %.0f m walked, by a player who knows every step" % [wheel_s, all_s, walked])
	await pt.tap(KEY_Q)
	await pt.wait(1.5)
	stood = c.global_position
	await pt.tap(KEY_SPACE)
	await pt.hold_physics(KEY_W, 3.0)
	pt.check(c.global_position.distance_to(stood) > 5.0, "and away (%.1f m)" % c.global_position.distance_to(stood))
	pt.check(not c.tyre_flat, "the wheel holds")
	await pt.hold_physics(KEY_S, 1.5)
	# the F1 menu's skip from the very start leaves a whole van
	SaveGame.apply(pt.boot, kept)
	await pt.wait(1.0)
	pt.check(ty.hub == "empty", "back to the save: the wheel is off")
	st.skip()
	await pt.wait(0.6)
	pt.check(not c.tyre_flat and not c.attack.tarped and c.coolant > 0.9 and _item("HomeWheel") == null, "a jump past the start: all wheels on, no cover")
	# an old save, from before any of this
	SaveGame.apply(pt.boot, kept)
	await pt.wait(0.6)
	var old := kept.duplicate(true)
	(old["story"]["flags"] as Dictionary).erase("home_start")
	old["camper"]["tyre_flat"] = false
	old["camper"]["tarp"] = false
	old["camper"].erase("tyre")
	old["camper"].erase("damage")
	old["items"] = (old["items"] as Array).filter(func(e: Dictionary) -> bool: return not String(e["name"]).begins_with("Home"))
	SaveGame.apply(pt.boot, old)
	await pt.wait(0.8)
	pt.check(not c.tyre_flat and ty.hub == "wheel" and not ty.home_hold and not c.attack.tarped, "an old save has all its wheels on")


## A look round, from and to in the garage's frame.
func _pic(tag: String, from: Vector3, to: Vector3) -> void:
	var cam := Camera3D.new()
	cam.near = 0.05
	cam.fov = 70.0
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	pt.boot.viewports[0].add_child(cam)
	var a := tent.to_global(from)
	cam.global_transform = Transform3D(Basis.looking_at(tent.to_global(to) - a, Vector3.UP), a)
	cam.current = true
	await pt.wait(0.2)
	await pt.shot(tag)
	cam.queue_free()
	p.cam.current = true
