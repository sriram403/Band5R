extends RefCounted

## Other things that were no use or got lost (the user, List 12: "also check for other stuff like this"): R rights the van with
## full hands; what refuses the thing in the hands says so without a key, and E and G drop and throw it; a wave with one hand
## full; the opening ends when they drive on; tape, jug and can come back from a roof; the door says why it stays shut; nobody
## gets out onto a roof or through a wall.
## Faults put back: ARGS="--method-fixture=roof_keeps" and "--method-fixture=opening_stays" (their checks must fail).

const KINDS := {"tape": "res://scripts/items/TapeRoll.gd", "coolant jug": "res://scripts/items/CoolantJug.gd", "fuel can": "res://scripts/items/FuelCan.gd"}
const Rock := preload("res://scripts/items/Rock.gd")

var pt: PlayTest
var c: Camper


func run(t: PlayTest) -> void:
	pt = t
	await pt.fresh_hands()
	pt.boot._on_joy_changed(0, true)      # split screen, Player 2 on the pad
	c = pt.camper()
	c.repair_all()
	await _upset()
	await _refused()
	await _wave()
	await _roof()
	await _door()
	await _out()
	await _opening()


func _make(k: String, at: Vector3) -> Carryable:
	var it: Carryable = Rock.create() if k == "rock" else load(KINDS[k]).new()
	pt.boot.world.add_child(it)
	it.global_position = at
	it.reset_physics_interpolation()
	return it


func _stand(p: PlayerRig, at: Vector3, look: Vector3) -> void:
	await pt.place_player(p, pt._on_ground(at), 0.0)
	await pt.look_at_point(p, look)
	await pt.wait(0.3)


## In the hand of `p`, who stands at `at` and looks at `look`.
func _hold(p: PlayerRig, k: String, at: Vector3, look: Vector3) -> Carryable:
	p.drop_held()
	await pt.place_player(p, pt._on_ground(at), 0.0)
	var it := _make(k, p.global_position + Vector3.UP)
	p.pick_up(it)
	await _stand(p, at, look)
	return it


func _gone(it: Carryable) -> void:
	for p: PlayerRig in [pt.p1(), pt.p2()]:
		if p.held == it:
			p.drop_held()
	it.queue_free()
	await pt.physics_frames(2)


func _side(x: float, z: float) -> Vector3:
	return c.global_transform * Vector3(x, 0, z)


# --- 1: the van on its roof, a can in the hands (off its side it rolls back onto its wheels by itself: its weight is low)

func _upset() -> void:
	for row: Array in [[pt.p1(), "R"], [pt.p2(), "View"]]:
		var p: PlayerRig = row[0]
		await pt.reset_camper(75)
		await pt.place_player(pt.p2() if p == pt.p1() else pt.p1(), pt._on_ground(_side(20.0, 0.0)), 0.0)
		c.parking_brake = false
		c.freeze = false
		c.global_transform = Transform3D(c.global_basis * Basis(Vector3.BACK, PI), c.global_position + Vector3.UP * 2.0)
		await pt.wait(2.5)
		var from := c.global_position + Vector3(5.0, 0, 0)
		var it := await _hold(p, "fuel can", from, from + Vector3(5.0, 1.5, 0))
		pt.check(c.is_upset() and p.held == it, "the van lies on its roof, P%d holds a can (up %.2f, %.1f m/s)" % [p.index + 1, c.global_basis.y.y, c.linear_velocity.length()])
		pt.check(p.prompt_text.contains("Right the van") and p.prompt_text.contains("Drop"), "P%d reads both: '%s'" % [p.index + 1, p.prompt_text.replace("\n", " / ")])
		if p == pt.p1():
			await pt.shot("l12_stuck_upset")
			await pt.tap(KEY_R)
		else:
			await pt.pad_tap(JOY_BUTTON_BACK)
		await pt.wait(1.5)
		pt.check(c.global_basis.y.y > 0.95 and p.held == it, "P%d's %s puts it on its wheels, the can still in the hand" % [p.index + 1, row[1]])
		await _gone(it)


# --- 2: no use there

func _refused() -> void:
	await pt.reset_camper(75)
	await pt.wait(1.0)
	await pt.place_player(pt.p2(), pt._on_ground(_side(20.0, 0.0)), 0.0)
	var p := pt.p1()
	var rack := (c.storage_slots[0] as Node3D)
	var behind := _side(-0.76, 5.0)
	var filler := c.filler_point()
	var beside := filler - c.global_basis.x * 1.0
	c.fuel = 30.0
	await _no_use("rock", behind, rack.global_position + Vector3.UP * 0.25, "Only a fuel can fits here", func(_i): pass)
	await _no_use("fuel can", beside, filler, "This can is empty", func(i): i.litres = 0.0)
	c.fuel = Camper.FUEL_CAPACITY
	await _no_use("fuel can", beside, filler, "Tank is full", func(_i): pass)
	c.fuel = 30.0
	var it := await _hold(p, "fuel can", beside, filler)
	pt.check(p.prompt_text.contains("[E]  Hold to pour petrol in"), "with room in the tank it still pours: '%s'" % p.prompt_text)
	pt.key(KEY_E, true)
	await pt.wait(4.0)
	pt.key(KEY_E, false)
	pt.check(c.fuel > 30.5 and p.held == it, "and petrol goes in (%.1f L)" % c.fuel)
	await _gone(it)
	var house := pt.boot.world.get_node("P2Home") as HouseInterior
	var tap: Vector3 = house.drum.global_transform * Vector3(0, 0.9, 0.75)
	var front: Vector3 = house.drum.global_transform * Vector3(0, 0.0, 2.0)
	await _no_use("fuel can", front, tap, "Fuel can is full", func(_i): pass, front.y)


func _no_use(k: String, at: Vector3, look: Vector3, says: String, ready: Callable, floor_y := NAN) -> void:
	var p := pt.p1()
	for how: String in ["E", "G"]:
		var it := await _hold(p, k, at, look)
		ready.call(it)
		if not is_nan(floor_y):
			await pt.place_player(p, Vector3(at.x, floor_y + 0.1, at.z), 0.0)
			await pt.look_at_point(p, look)
		await pt.wait(0.4)
		pt.check(p.prompt_text == says, "%s: only words, no key: '%s'" % [says, p.prompt_text])
		await pt.tap(KEY_E if how == "E" else KEY_G)
		await pt.physics_frames(2)
		pt.check(p.held == null, "%s: %s %s it" % [says, how, "drops" if how == "E" else "throws"])
		await _gone(it)


# --- 3: waving

func _wave() -> void:
	var tr: Traffic = pt.boot.builder.traffic
	await pt.reset_camper(300)
	var car: TrafficCar = (await pt._l6_only(["TownCar1"]))[0]
	car.enter_lane(405.0, 1, tr.turnings["home"], tr.turnings["mill"])
	car.speed = 0.0
	car.set_physics_process(false)
	await pt.physics_frames(3)
	var at := car._pos + car._heading * (car.body_half + 3.0)
	await pt.place_player(pt.p2(), pt._on_ground(at + car._heading * 12.0), 0.0)
	var p := pt.p1()
	for k: String in ["tape", "coolant jug", "fuel can"]:
		var it := await _hold(p, k, at, car._pos + Vector3.UP)
		pt.check(p.prompt_text.contains("[E]") and p.prompt_text.contains("signal"), "a %s in the hand: '%s'" % [k, p.prompt_text])
		pt.check(p.prompt_text.contains("[%s]  Throw" % p.dev.glyph("throw")), "and the throw key, which works there too")
		pt.key(KEY_E, true)
		await pt.wait(0.5)
		pt.check(p.guiding == car and p.held == it, "E raises the other hand, the %s stays" % k)
		if k == "tape":
			await pt.shot("l12_stuck_wave")
		await pt.tap(KEY_G)
		pt.check(p.held == it, "G does not throw it meanwhile")
		car._waved = 0
		pt.mouse(Vector2(0, 90))
		await pt.wait(0.3)
		pt.key(KEY_E, false)
		await pt.wait(0.3)
		pt.check(p.guiding == null and p.held == it and car._waved == 1, "let go: the driver is waved on (%d)" % car._waved)
		await _gone(it)
	# both hands full: honest words, and E puts it down
	var wheel := SpareWheel.new()
	pt.boot.world.add_child(wheel)
	await _stand(p, at, car._pos + Vector3.UP)
	wheel.global_position = p.global_position + Vector3.UP
	p.pick_up(wheel)
	await _stand(p, at, car._pos + Vector3.UP)
	pt.check(p.prompt_text.contains("hands are full") and p.prompt_text.contains("Drop"), "a wheel in both hands: '%s'" % p.prompt_text.replace("\n", " / "))
	await pt.tap(KEY_E)
	pt.check(p.held == null and p.guiding == null, "E puts it down")
	await pt.wait(0.8)
	await pt.look_at_point(p, car._pos + Vector3.UP)
	await pt.wait(0.2)
	pt.check(p.prompt_text.contains("signal"), "and then he can be waved at: '%s'" % p.prompt_text)
	await _gone(wheel)
	car.set_physics_process(true)
	pt._l6_all_back()


# --- 5: on a roof

func _block(at: Vector3, size: Vector3, nm: String, turn := Basis()) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = nm
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	b.add_child(cs)
	b.add_child(Build.box(size, ToonMat.make(Color(0.8, 0.8, 0.8)), Vector3.ZERO))
	pt.boot.world.add_child(b)
	b.global_transform = Transform3D(turn, at)
	return b


func _roof() -> void:
	var r: Route = pt.boot.builder.route
	var p := pt.p1()
	var q := pt.p2()
	await pt.reset_camper(300)
	var mid := pt._on_ground(r.point(75))
	var away := r.forward(75)
	var shed := _block(mid + Vector3.UP * 1.5, Vector3(5, 3.6, 5), "TestShed")
	var top := mid + Vector3.UP * 3.4
	var stand := mid - away * 5.5
	await pt.place_player(q, pt._on_ground(r.point(300)), 0.0)
	for k: String in KINDS:
		var it := await _hold(p, k, stand, top)
		p.drop_held()
		it.global_position = top
		it.linear_velocity = Vector3.ZERO
		await pt.look_at_point(p, top)
		await pt.wait(8.0)
		pt.check(it.global_position.distance_to(top) < 1.0, "%s on the roof, looked at: it stays there" % k)
		# somebody up there with it
		await pt.place_player(q, top + Vector3(1.8, 0.2, 0), 0.0)
		await pt.look_at_point(q, top + Vector3(20, 0, 0))
		await pt.look_at_point(p, stand - away * 20.0 + Vector3.UP * 1.5)
		await pt.wait(3.0)
		pt.check(it.global_position.distance_to(top) < 1.0, "%s: your partner is up there: it stays" % k)
		await pt.place_player(q, pt._on_ground(r.point(300)), 0.0)
		await _stand(p, stand - away * 6.0, stand - away * 30.0 + Vector3.UP * 1.5)
		var back := await pt.until(func() -> bool: return it.global_position.distance_to(stand) < 2.5, 9.0)
		pt.check(back, "%s: nobody looks: it lies where the thrower stood (%.1f m off)" % [k, it.global_position.distance_to(stand)])
		await pt.wait(1.0)
		await _stand(p, it.global_position - away * 1.2, (it.find_children("*", "CollisionShape3D", true, false)[0] as Node3D).global_position)
		await pt.tap(KEY_E)
		await pt.wait(0.2)
		pt.check(p.held == it, "and E picks the %s up" % k)
		await _gone(it)
	shed.queue_free()
	# what can be reached stays where it was put
	var table := _block(mid + Vector3.UP * 0.4, Vector3(1.2, 1.2, 1.2), "TestTable")
	await pt.physics_frames(2)
	var on := mid + Vector3.UP * 1.1
	for k: String in KINDS:
		var it := await _hold(p, k, stand, on)
		p.drop_held()
		it.global_position = on
		it.linear_velocity = Vector3.ZERO
		await _stand(p, stand - away * 6.0, stand - away * 30.0 + Vector3.UP * 1.5)
		await pt.wait(8.0)
		pt.check(it.global_position.distance_to(on) < 0.6, "%s on a table: it stays there" % k)
		await _gone(it)
	table.queue_free()
	await _van_roof()
	await _deck()


## Thrown on the van's roof and driven 300 m: it turns up beside the van, not where it was thrown.
func _van_roof() -> void:
	var r: Route = pt.boot.builder.route
	var p := pt.p1()
	await pt.reset_camper(75)
	var it := await _hold(p, "tape", _side(5.0, 0.0), _side(20.0, 0.0))
	await pt.wait(0.8)
	p.drop_held()
	var was := it.stood.origin
	await pt.reset_camper(225)
	it.global_position = c.global_position + Vector3.UP * 2.3
	it.linear_velocity = Vector3.ZERO
	it.reset_physics_interpolation()
	var ahead := r.forward(225)
	await pt.place_player(pt.p2(), pt._on_ground(r.point(300)), 0.0)
	await pt.look_at_point(pt.p2(), r.point(300) + ahead * 20.0 + Vector3.UP * 1.5)
	await _stand(p, c.global_position + ahead * 14.0, c.global_position + ahead * 60.0 + Vector3.UP * 1.5)
	await pt.wait(2.0)
	pt.check(it.global_position.y > c.global_position.y + 1.2 and was.distance_to(c.global_position) > 100.0,
		"the tape lies on the van's roof, %.0f m from where it was held" % was.distance_to(c.global_position))
	var down := await pt.until(func() -> bool: return it.global_position.y < c.global_position.y + 0.8, 12.0)
	await pt.wait(1.0)
	var off := it.global_position.distance_to(c.global_position)
	pt.check(down and off < 6.0, "nobody looks: down beside the van (%.1f m from it)" % off)
	await _gone(it)


## Put down on a deck over the river, higher than its bank: it is in reach there and stays.
func _deck() -> void:
	var ramp := pt.get_tree().get_first_node_in_group("ramp_jump") as RampJump
	if ramp == null or Landscape.river == null:
		pt.check(false, "the river's bridge is there")
		return
	var p := pt.p1()
	var bank := ramp.near_bank
	var mid := ramp.global_transform * Vector3(0, 0, -ramp.gap_len * 0.5)
	var out := ((bank - mid) * Vector3(1, 0, 1)).normalized()
	var top := Vector3(mid.x, maxf(bank.y, ramp.water_y) + 2.0, mid.z)
	var deck := _block(top - Vector3.UP * 0.15, Vector3(6, 0.3, 6), "TestDeck")
	var it := await _hold(p, "tape", bank, bank + out * 10.0)
	await pt.wait(0.8)
	await pt.place_player(p, top + Vector3.UP * 0.1, 0.0)
	await pt.look_at_point(p, top + Vector3(1.5, 0, 0))
	await pt.wait(1.2)
	p.drop_held()
	await pt.wait(1.0)
	var lay := it.global_position
	pt.check(Carryable._over_water(lay) and lay.y > top.y - 0.1, "the tape lies on a deck over the river")
	await _stand(p, bank + out * 12.0, bank + out * 40.0 + Vector3.UP * 1.5)
	await pt.wait(8.0)
	pt.check(it.global_position.distance_to(lay) < 0.3, "nobody looks: it still lies there (%.1f m off)" % it.global_position.distance_to(lay))
	await _gone(it)
	deck.queue_free()


# --- 6: the door handle of a rolling van

func _handle(p: PlayerRig) -> Vector3:
	for b: Node3D in c.cab.get("buttons"):
		if String(b.get_meta("cab_id", "")) == "get_out" and String(b.get_meta("door_role", p.seat_role)) == p.seat_role:
			return b.global_position
	return Vector3.ZERO


func _door() -> void:
	await pt.reset_camper(75)
	await pt.wait(1.0)
	var p := pt.p1()
	var q := pt.p2()
	p.enter_seat(c, c.seat_nodes["driver"], "driver")
	q.enter_seat(c, c.seat_nodes["passenger"], "passenger")
	await pt._look_seated(q, _handle(q))
	await pt.wait(0.2)
	pt.check(q.prompt_text.contains("[") and q.prompt_text.contains("Get out"), "standing: '%s'" % q.prompt_text)
	c.set_parking_brake(false)
	c.freeze = false
	var roll := c.global_basis.z * -5.0
	for i in 20:
		c.linear_velocity = Vector3(roll.x, c.linear_velocity.y, roll.z)
		await pt.physics_frames(1)
	var said := q.prompt_text
	pt.pad_button(JOY_BUTTON_X, true)
	for i in 6:
		c.linear_velocity = Vector3(roll.x, c.linear_velocity.y, roll.z)
		await pt.physics_frames(1)
	pt.pad_button(JOY_BUTTON_X, false)
	pt.check(said == PlayerRig.TOO_FAST and q.seat != null, "rolling at %.1f m/s the handle says why: '%s'" % [c.linear_velocity.length(), said])
	await pt.shot("l12_stuck_door")
	c.linear_velocity = Vector3.ZERO
	c.set_parking_brake(true)
	await pt.wait(1.5)
	await pt.pad_tap(JOY_BUTTON_X)
	await pt.wait(0.2)
	pt.check(q.seat == null, "stopped: X on the handle lets them out")
	p.force_exit = true
	await pt.physics_frames(3)


# --- 7: getting out beside something

func _out() -> void:
	await pt.reset_camper(75)
	await pt.wait(1.5)
	await pt.place_player(pt.p2(), pt._on_ground(_side(20.0, 0.0)), 0.0)
	var turn := Basis(Vector3.UP, c.global_rotation.y)
	var l := await _get_out("free")
	pt.check(l.x < -1.5 and absf(l.z + 1.7) < 0.5, "nothing in the way: beside the own door (%s)" % l)
	# an eave over the door
	var eave := _block(_side(-3.0, -1.0) + Vector3.UP * 2.6, Vector3(3.0, 0.2, 8.0), "TestEave", turn)
	l = await _get_out("eave")
	pt.check(l.y < 1.0 and l.x < -1.5, "under an eave: on the ground, not on it (%s)" % l)
	eave.queue_free()
	# a thin wall all along that side
	var wall := _block(_side(-1.7, 0.0) + Vector3.UP * 0.5, Vector3(0.15, 4.0, 9.0), "TestWall", turn)
	l = await _get_out("wall")
	pt.check(l.x > 1.5 and l.y < 1.0, "a wall along the side: out by the other door (%s)" % l)
	var other := _block(_side(1.7, 0.0) + Vector3.UP * 0.5, Vector3(0.15, 4.0, 9.0), "TestWall2", turn)
	l = await _get_out("two walls")
	pt.check(absf(l.x) < 1.5 and l.z > 3.3 and l.y < 1.0, "walls on both sides: out at the back (%s)" % l)
	wall.queue_free()
	other.queue_free()
	await pt.physics_frames(2)
	# a car right beside the door
	var post := _block(_side(-2.1, -1.7) + Vector3.UP * 0.5, Vector3(1.2, 3.0, 1.2), "TestPost", turn)
	l = await _get_out("post")
	pt.check(l.x < -1.5 and l.z > -0.8, "something right at the door: further back on the same side (%s)" % l)
	post.queue_free()


## Out with E, in the van's own frame: where they stand half a second later (y: over the ground there).
func _get_out(what: String) -> Vector3:
	var p := pt.p1()
	await pt.physics_frames(3)
	p.enter_seat(c, c.seat_nodes["driver"], "driver")
	await pt.wait(0.4)
	await pt.tap(KEY_E)
	await pt.wait(0.5)
	pt.check(p.seat == null, "%s: E gets them out" % what)
	var l := c.global_transform.affine_inverse() * p.global_position
	await pt.shot("l12_stuck_out_" + what.replace(" ", "_"))
	l.y = p.global_position.y - Landscape.ground(p.global_position.x, p.global_position.z)
	return l


# --- 4: the opening

func _opening() -> void:
	var st: Story = pt.boot.story
	var lane: Route = pt.boot.builder.network.road("home_lane")
	var home: Vector3 = pt.boot.builder.poi["p2_home"]
	var i := int(lane.nearest(home.x, home.z)["index"])
	var p := pt.p1()
	var q := pt.p2()
	pt.c_away()
	pt.boot.builder.traffic.flow = false
	for e in pt.boot.builder.traffic.entries:
		(e["car"] as TrafficCar).set_active(false)
	st.begin_opening()
	st.opening_steps = [2, 2]                # P1 did not refuel
	c.repair_all()
	c.fuel = 8.0
	await _van_at(lane, i + 60)
	await pt.place_player(q, pt._on_ground(lane.point(i) + lane.right(i) * 6.0), 0.0)
	p.enter_seat(c, c.seat_nodes["driver"], "driver")
	await pt.wait(0.8)
	pt.check(st.opening_mode, "P1 alone drove past P2's house: the opening goes on")
	await _van_at(lane, i)
	q.enter_seat(c, c.seat_nodes["passenger"], "passenger")
	await pt.wait(0.8)
	pt.check(st.opening_mode and st.opening_steps[0] == 2, "P2 picked up with 8 L in the tank: P1's petrol is still to come")
	c.set_parking_brake(false)
	if not c.engine_on:
		await pt.tap(InputDevice.KEYS["ignition"])
		await pt.wait(2.0)
	var ad := PlayTest.AutoDriver.new(pt, lane, c)
	var t := 0.0
	while st.opening_mode and t < 40.0:
		await pt.physics_frames(1)
		t += 1.0 / 60.0
		ad.step(25.0)
	ad.release()
	var far := (int(lane.nearest(c.global_position.x, c.global_position.z)["index"]) - i) * Route.SAMPLE_SPACING
	pt.check(not st.opening_mode and st.flags.has("opening_complete") and st.current()["id"] == "to_windmill" and far < 90.0,
		"driving on together ends it %.0f m past the house: '%s'" % [far, st.objective_text(0)])
	st.opening_mode = false
	c.linear_velocity = Vector3.ZERO
	c.set_parking_brake(true)
	p.force_exit = true
	q.force_exit = true
	await pt.physics_frames(3)
	c.repair_all()
	pt._l6_all_back()


func _van_at(lane: Route, i: int) -> void:
	var f := lane.forward(i)
	c.linear_velocity = Vector3.ZERO
	c.angular_velocity = Vector3.ZERO
	c.set_parking_brake(true)
	c.global_transform = Transform3D(Basis.looking_at(Vector3(f.x, 0, f.z), Vector3.UP), lane.point(i) + Vector3.UP * 0.9)
	c.snap_visuals()
	await pt.physics_frames(20)
