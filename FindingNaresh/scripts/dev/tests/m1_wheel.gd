extends RefCounted
## No spare on the van (2027-01-01): a new game has an empty mount; the nails; the flat won't climb; the winter wheel is
## taken from P2's store with E, rolls down the hill and ends where somebody gets at it, is fitted with E, the van climbs
## on. M1=AFTER (P2 fetches it after the flat, P1 fits it), M1=BEFORE (it hangs on the van before the nails), M1=ROLL.
## Runs as a new game (Boot.opening_run).

var pt: PlayTest
var c: Camper
var st: Story
var lane: Route
var house: Node3D
var store: WinterStore


func run(t: PlayTest) -> void:
	pt = t
	c = pt.camper()
	st = pt.boot.story
	lane = pt.boot.builder.network.road("home_lane")
	house = pt.boot.world.get_node("P2Home")
	store = house.get_node("WinterStore")
	var tr: Traffic = pt.boot.builder.traffic
	tr.flow = false
	for e in tr.entries:
		(e["car"] as TrafficCar).set_active(false)
	pt.check(st.opening_mode, "a new game")
	pt.check(not c.spare_available and not c._spare_mesh.visible and not c.tyre._strap.visible, "the mount on the back door is empty")
	pt.check(c._body_root.find_child("WheelBracket", true, false) != null, "and shows its bare bracket")
	pt.get_tree().call_group("home_start", "make_ready")
	await pt.wait(0.5)
	pt.check(not c.spare_available and c.tyre.jack != null and c.tyre.jack.stowed_in != null and c.tyre.brace.stowed_in != null, "jack and brace are on the van, no spare")
	pt.check(store.wheel != null and store.wheel.red and not store.wheel.flat, "a whole wheel with a red rim stands in P2's store")
	c.fuel = 30.0
	st.flags["town_fuel_filled"] = true
	st.opening_steps = [3, 4]
	# seen from the shed's open doors (it stands inside since 2027-01-01)
	house.shed_open = true
	house._show_doors(true)
	await pt.wait(0.2)
	var eye := house.to_global(house.shed + Vector3(-0.7, 0, 4.2))
	eye.y = Landscape.ground(eye.x, eye.z) + 1.65
	var hit := c.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, store.wheel.global_position, 1 | 16))
	pt.check(hit.get("collider") == store.wheel, "from the doors nothing stands before it (%s)" % hit.get("collider"))
	await pt.place_player(pt.p2(), eye - Vector3.UP * 1.6, 0.0)
	await pt.look_at_point(pt.p2(), store.wheel.global_position)
	await pt.place_player(pt.p1(), pt._on_ground(c.to_global(Vector3(1.0, 0, 6.0))), 0.0)
	await pt.look_at_point(pt.p1(), c.tyre._strap.global_position)
	await pt.wait(0.5)
	await pt.shot("m1_wheel_from_drive")
	var how := OS.get_environment("M1")
	if how == "ROLL":
		await _roll()
	elif how == "BEFORE":
		await _before()
	else:
		await _after()


func _take() -> void:
	var p := pt.p2()
	if p.held != null:
		p.drop_held()
	await pt.go_to(p, store.wheel.global_position, 1.2, -house.global_basis.x)
	await pt.wait(0.2)
	var said := p.prompt_text
	if not pt.boot.players[1].dev.active:
		await pt.tap(KEY_TAB, 0.2)
	await pt.tap(KEY_E)
	pt.check(p.held == store.wheel, "E takes the wheel out of the store ('%s')" % said)
	await pt.wait(2.4)
	pt.check(store._fell and store._skis.rotation_degrees.z > 60.0 and store._snow.position.y < 0.8, "the skis clatter over, the roof's snow comes down")
	await pt.shot("m1_wheel_taken")


## The van on the third leg, and the nails.
func _nails() -> void:
	var i := Roadworks.AT
	_van_at(i)
	if pt.p1().seat == null:
		await pt.seat_p1_driver()
	if not c.engine_on:
		c.toggle_engine()
	st.flags["opening_puncture_done"] = true
	c.puncture(true, c.to_global(Vector3(-1.0, 0, -2.0)))
	await pt.wait(0.6)


func _van_at(i: int) -> void:
	var f := lane.forward(i)
	c.freeze = false
	c.global_transform = Transform3D(Basis.looking_at(f, Vector3.UP), lane.point(i) - lane.right(i) * 1.8 + Vector3.UP * 0.9)
	c.linear_velocity = Vector3.ZERO
	c.angular_velocity = Vector3.ZERO
	c.snap_visuals()
	c.set_parking_brake(true)


func _on_lane() -> float:
	return float(lane.nearest(c.global_position.x, c.global_position.z)["index"]) * 2.0


func _w(secs: float) -> float:
	if not pt.boot.players[0].dev.active:
		await pt.tap(KEY_TAB, 0.2)
	var from := _on_lane()
	var ad := PlayTest.AutoDriver.new(pt, lane, c)
	ad.lane = -1.8
	var n := int(secs * 60.0)
	for k in n:
		await pt.get_tree().physics_frame
		ad.step(40.0)
	ad.release()
	return _on_lane() - from


func _brake() -> void:
	pt.key(KEY_S, true)
	await pt.wait(1.0)
	pt.key(KEY_S, false)
	await pt.wait(0.2)
	c.set_parking_brake(true)
	await pt.wait(0.8)


func _after() -> void:
	await _nails()
	pt.check(c.tyre_flat and st.opening_steps[0] == 4, "the nails: a flat, and the next job is a wheel (step %d)" % st.opening_steps[0])
	pt.check(str(st.phone_threads[1]).contains("no spare"), "P2 reads that there is no spare")
	var up := await _w(12.0)
	pt.log_line("12 s of gas uphill on the flat: %.1f m, %.1f km/h, thought '%s'" % [up, pt.kmh(), pt.p1().thought])
	pt.check(up < 12.0 and pt.kmh() < 4.0, "on a flat the van does not climb on (%.1f m in 12 s)" % up)
	pt.check(pt.p1().thought.contains("on a flat"), "and the driver knows why")
	await _brake()
	# downhill and on the level it limps: turned round, W
	var f := -lane.forward(Roadworks.AT)
	c.freeze = false
	c.global_transform = Transform3D(Basis.looking_at(f, Vector3.UP), c.global_position + Vector3.UP * 0.5)
	c.snap_visuals()
	pt.key(KEY_W, true)
	var top := 0.0
	for k in 240:
		await pt.get_tree().physics_frame
		top = maxf(top, pt.kmh())
	pt.key(KEY_W, false)
	pt.check(top > 8.0 and top < 40.0, "down the hill it limps (%.1f km/h)" % top)
	_van_at(Roadworks.AT)
	await pt.wait(1.5)
	pt.p1().force_exit = true
	await pt.physics_frames(4)
	await _take()
	# P2 carries it down; the walk itself is not timed here
	var p := pt.p2()
	await _carry_to_van(p)
	if not pt.boot.players[1].dev.active:
		await pt.tap(KEY_TAB, 0.2)
	await _hang(p)
	await _fit()
	await _on()


func _before() -> void:
	_van_at(Roadworks.AT - 60)
	await pt.wait(1.5)
	await _take()
	await _carry_to_van(pt.p2())
	await _hang(pt.p2())
	pt.check(st.opening_mode, "the opening goes on, the nails are still to come")
	await _nails()
	pt.check(c.tyre_flat and st.opening_steps[0] == 4, "then the nails (step %d)" % st.opening_steps[0])
	await _brake()
	pt.p1().force_exit = true
	await pt.physics_frames(4)
	await _fit()
	await _on()


func _carry_to_van(p: PlayerRig) -> void:
	var w := p.held
	await pt.place_player(p, pt._on_ground(c.to_global(Vector3(0.5, 0, 5.2))), 0.0)
	await pt.wait(0.5)
	pt.check(p.held == w and w != null, "it comes along in the arms")


func _hang(p: PlayerRig) -> void:
	var at: Vector3 = c._spare_mesh.global_position
	await pt.face_point(p, at, 1.5, c.global_basis.z)
	await pt.wait(0.3)
	var said := p.prompt_text
	await pt.hold_physics(KEY_E, 2.4)
	await pt.wait(0.3)
	pt.check(c.spare_available and p.held == null and c.tyre.red_back, "held E hangs it on the empty mount ('%s')" % said)


func _fit() -> void:
	if not pt.boot.players[0].dev.active:
		await pt.tap(KEY_TAB, 0.2)
	await pt._change_tyre(pt.p1(), false)
	pt.check(not c.tyre_flat and c.tyre.red_on == 0 and not c.spare_available, "the red wheel is on the van (%s)" % c.tyre.state())
	await pt.wait(0.4)
	pt.check(st.opening_steps[0] >= 5, "and the story goes on (step %d)" % st.opening_steps[0])
	await pt.shot("m1_wheel_fitted")


## Both in, down there at the road: the opening is over, and the van climbs.
func _on() -> void:
	pt.check(c.global_position.distance_to(pt.boot.builder.poi["p2_home"]) > 60.0, "the van never went up to the house")
	await pt.seat_p1_driver()
	pt.p2().enter_seat(c, c.seat_nodes["passenger"], "passenger")
	await pt.wait(1.0)
	pt.check(not st.opening_mode and st.flags.has("opening_complete"), "both in the van at the road: the journey begins")
	if not c.engine_on:
		c.toggle_engine()
	var up := await _w(10.0)
	pt.check(up > 45.0, "and with the wheel on it climbs (%.0f m in 10 s)" % up)
	await _brake()


## Thrown off down the hill from several places: it stops by itself, in reach.
func _roll() -> void:
	await _take()
	var w := store.wheel
	var p := pt.p2()
	for from: Vector2 in [Vector2(0, 16), Vector2(1.5, 20), Vector2(-16, 16)]:      # beside the drive the young firs (BigWood.HEDGE) catch it since 2027-01-01
		if p.held == null:
			w.freeze = false
			w.global_position = p.global_position + Vector3.UP
			p.pick_up(w)
		var at := house.to_global(Vector3(from.x, 0, from.y))
		await pt.place_player(p, pt._on_ground(at), PI)
		await pt.wait(0.8)
		var fwd := house.global_basis.z
		await pt.look_at_point(p, p.head.global_position + fwd * 5.0)
		await pt.wait(0.3)
		var start := p.global_position
		w.throw_from(p, fwd)
		if p.held == w:
			p.held = null
		var t := 0.0
		var top := 0.0
		while t < 60.0 and (t < 2.0 or w.linear_velocity.length() > 0.2):
			await pt.get_tree().physics_frame
			t += 1.0 / 60.0
			top = maxf(top, w.linear_velocity.length())
		await pt.wait(0.5)
		var far := Vector2(w.global_position.x - start.x, w.global_position.z - start.z).length()
		var road := Landscape.road_distance(w.global_position.x, w.global_position.z)
		pt.log_line("thrown from %s: %.0f m in %.0f s, top %.1f m/s, lies at %s, %.1f m from a road, to the van's place %.0f m" % [from, far, t, top, w.global_position, road, w.global_position.distance_to(lane.point(Roadworks.AT))])
		pt.check(far > (8.0 if absf(from.x) > 4.0 else 100.0), "from %s it rolls off down the hill, or into the firs (%.0f m)" % [from, far])
		pt.check(w._within_reach() and not Carryable._over_water(w.global_position) and w.global_position.y > Landscape.ground(w.global_position.x, w.global_position.z) - 0.3, "and lies where a hand gets at it")
		await pt.face_point(p, w.global_position, 1.3)
		await pt.shot("m1_wheel_rolled")
