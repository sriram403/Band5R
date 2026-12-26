extends RefCounted
## With the right parts a broken-down van is mended, in any order, and drives as before (the user, list 12). And
## Player 2 fills the radiator while Player 1 sits at the wheel, engine off.
## Plant `cap_by_heat`: the cap goes by the needle as before list 12 (it blows for a minute after switching off).
const Tape := preload("res://scripts/items/TapeRoll.gd")

var pt: PlayTest
var c: Camper
var d: Node
var _ign: Key = InputDevice.KEYS["ignition"]
var _items: Array[Node] = []
var _sound := 0.0                   ## m the whole van drives in the same seconds


func run(t: PlayTest) -> void:
	pt = t
	c = pt.camper()
	d = c.get_node("VanDamage")
	# a real controller that goes to sleep is no part of this: it paused the game half-way (2026-12-26), and the
	# paused van "did not drive". The pretend pads are plugged in by _on_joy_changed itself.
	var plugs := Input.joy_connection_changed.is_connected(pt.boot._on_joy_changed)
	if plugs:
		Input.joy_connection_changed.disconnect(pt.boot._on_joy_changed)
	await pt.fresh_hands()
	await pt.p2_pad()
	c.gearbox.set_manual(false, false)
	pt.boot.builder.traffic.flow = false
	_sound = await _drive()
	pt.log_line("whole: %.1f m" % _sound)
	await _crash(true)
	await _crash(false)
	await _spots()
	await _behind_damage()
	await _top_hose()
	await _fuel()
	await _start_words()
	await _battery()
	await _push()
	await _hung()
	await _saves()
	await _bookmark()
	c.repair_all()
	pt.check(not pt.get_tree().paused, "nothing paused the game meanwhile")
	if plugs:
		Input.joy_connection_changed.connect(pt.boot._on_joy_changed)


## Handbrake on, engine off, everybody out, a whole van.
func _fresh() -> void:
	_clear_items()
	for p: PlayerRig in pt.boot.players:
		p.drop_held()
		if p.seat != null:
			p.force_exit = true
	await pt.physics_frames(3)
	c.engine_on = false
	c.start_fail_t = 0.0
	await pt.reset_camper(60)
	c.repair_all()
	c.temp = Camper.TEMP_AMBIENT
	await pt.physics_frames(4)


## Full throttle for 5 s by the keyboard: m covered. Leaves the van's state as it is.
func _drive() -> float:
	_clear_items()
	await pt.reset_camper(60)
	await pt.seat_p1_driver()
	if not c.engine_on:
		await pt.tap(_ign)
	await pt.physics_frames(4)
	if pt.get_tree().paused:
		pt.log_line("the game is paused: '%s'" % pt.boot.pause_note)
	if not c.engine_on:
		pt.log_line("it does not start: '%s'" % c.start_fail)
		return 0.0
	var from := c.global_position
	await pt.hold_physics(KEY_W, 5.0)
	var m := from.distance_to(c.global_position)
	await pt.hold_physics(KEY_S, 2.5)
	await pt.tap(_ign)
	return m


## What is held and lies about from before goes: nothing in the van's way.
func _clear_items() -> void:
	for p: PlayerRig in pt.boot.players:
		p.drop_held()
	for it in _items:
		if is_instance_valid(it):
			it.queue_free()
	_items.clear()


## What the radiator says to what this one holds: [what works, why not].
func _says(p: PlayerRig) -> Array:
	var rad := c._body_root.get_node("RadiatorCap")
	return [(rad.get_meta("held_prompt_fn") as Callable).call(p, p.held), (rad.get_meta("held_blocked_fn") as Callable).call(p, p.held)]


func _give(p: PlayerRig, item: Carryable) -> void:
	p.drop_held()
	_items.append(item)
	pt.boot.world.add_child(item)
	item.global_position = p.global_position + Vector3.UP
	p.pick_up(item)


func _jug(litres: float) -> CoolantJug:
	var j := CoolantJug.new()
	j.litres = litres
	return j


## In front of the van, `off` m from the grille, looking at `at` (the body's frame).
func _at_nose(p: PlayerRig, off: float, at := Vector3(0, 1.45, -3.9), x := 0.0) -> void:
	var b := c._body_root.global_transform
	var s := b * Vector3(x, 0, -3.9 - off)
	s.y = Landscape.ground(s.x, s.z) + 0.1
	await pt.place_player(p, s, 0.0)
	await pt.look_at_point(p, b * at)
	await pt.wait(0.3)
	await pt.look_at_point(p, b * at)


func _tape_hole(p: PlayerRig, button: Callable) -> void:
	_give(p, Tape.new())
	await _at_nose(p, 1.3, Vector3(0.75, 0.5, -4.1), 0.75)
	pt.log_line("with tape at the hose: '%s'" % p.prompt_text)
	button.call(true)
	await pt.wait(VanDamageS + 0.4)
	button.call(false)
	await pt.physics_frames(3)
	p.drop_held()

const VanDamageS := 4.0


func _pad_x(on: bool) -> void:
	pt.pad_button(JOY_BUTTON_X, on)


## A hit on the nose, driven until it is hot and the coolant is down to the split. P1 stays at the wheel.
func _crash(tape_first: bool) -> void:
	var tag := "tape, then pour" if tape_first else "pour, then tape"
	await _fresh()
	var p := pt.p1()
	var q := pt.p2()
	d.hit(8.0, Vector3(0.4, 0, -2.9), 0.0)
	pt.check(d.holes[0].state == 1, "%s: a crash splits the coolant hose" % tag)
	c.coolant = 0.45
	c.temp = 116.0
	await pt.seat_p1_driver()
	await pt.tap(_ign)
	pt.check(c.engine_on, "%s: the hot engine runs" % tag)
	if tape_first:
		await _tape_hole(q, _pad_x)
		pt.check(d.holes[0].state == 2, "%s: P2 tapes the hose, P1 in the van" % tag)
	c.temp = 116.0
	var jug := _jug(2.5)
	_give(q, jug)
	await _at_nose(q, 1.3)
	pt.check(_says(q)[0] == "" and String(_says(q)[1]).contains("engine off first"), "%s: engine running, the words say to switch it off (%s)" % [tag, _says(q)])
	# as the player reads it: needs PlayerRig's held_blocked_fn (agent "stuck")
	pt.check(q.prompt_text.contains("engine off first") and q.held == jug, "%s: and P2 sees that ('%s')" % [tag, q.prompt_text])
	await pt.tap(_ign)
	pt.check(not c.engine_on and p.seat_role == "driver", "%s: P1 switches it off and stays seated" % tag)
	await pt.physics_frames(3)
	pt.check(String(_says(q)[1]).contains("wait a few seconds"), "%s: then to wait a few seconds (%s)" % [tag, _says(q)])
	var t := 0.0
	while t < 30.0 and not q.prompt_text.contains("Hold to pour"):
		await pt.physics_frames(6)
		t += 0.1
	pt.check(t < 9.0, "%s: it can be filled %.1f s after switching off (%.0f C)" % [tag, t, c.temp])
	var blows := c.cap_blows
	_pad_x(true)
	await pt.wait(2.2)
	_pad_x(false)
	pt.log_line("%s: poured, coolant %.2f, jug %.2f, %.0f C, '%s'" % [tag, c.coolant, jug.litres, c.temp, q.prompt_text])
	pt.check(c.coolant > 0.95 and c.cap_blows == blows and p.seat != null, "%s: P2 fills it, P1 seated (%.0f%%)" % [tag, c.coolant * 100.0])
	pt.check(jug.litres > 0.2 and String(_says(q)[1]).contains("full"), "%s: a full radiator takes no more (%.1f L left in the jug)" % [tag, jug.litres])
	pt.check(c.temp < Camper.RESTART_BELOW, "%s: the cold coolant cools it (%.0f C)" % [tag, c.temp])
	if not tape_first:
		await _tape_hole(q, _pad_x)
		pt.check(d.holes[0].state == 2, "%s: P2 tapes the hose" % tag)
	var m := await _drive()
	pt.check(m > _sound * 0.95 and c.heat_power() == 1.0, "%s: it drives as before the crash (%.1f of %.1f m)" % [tag, m, _sound])


## From everywhere a person stands to do it, P1 seated or not; pressed too soon it blows once and then takes the coolant.
func _spots() -> void:
	for seated: bool in [false, true]:
		await _fresh()
		if seated:
			await pt.seat_p1_driver()
		var q := pt.p2()
		var jug := _jug(5.0)
		_give(q, jug)
		for off: float in [2.0, 1.0, 0.4, -0.2, -0.55]:
			for x: float in [0.0, 0.5]:
				c.coolant = 0.5
				jug.litres = 5.0
				if q.held != jug:
					q.pick_up(jug)
				await _at_nose(q, off, Vector3(x * 0.8, 1.45, -3.9) if off > 0.0 else Vector3(x * 0.8, 1.4, -2.9), x)
				var said := q.prompt_text
				_pad_x(true)
				await pt.wait(0.5)
				_pad_x(false)
				await pt.physics_frames(3)
				pt.check(c.coolant > 0.55 and q.held == jug, "P1 %s, P2 %.2f m off the grille, %.1f aside: it pours (%.0f%%, '%s')" % ["seated" if seated else "out", off, x, c.coolant * 100.0, said])
	# impatient
	c.engine_on = false
	c.coolant = 0.5
	c.temp = 90.0
	await pt.physics_frames(2)
	c.temp = 118.0
	var q2 := pt.p2()
	q2.drop_held()
	await _at_nose(q2, 1.3)
	var blows := c.cap_blows
	await pt.pad_tap(JOY_BUTTON_X)
	pt.check(c.cap_blows == blows + 1 and not c.hissing(), "empty hands on the hissing cap: it blows, and the pressure is out")
	_give(q2, _jug(5.0))
	await _at_nose(q2, 1.3)
	await pt.wait(0.6)
	_pad_x(true)
	await pt.wait(2.0)
	_pad_x(false)
	pt.check(c.cap_blows == blows + 1 and c.coolant > 0.7, "then it can be filled at once (%d, %.0f%%)" % [c.cap_blows - blows, c.coolant * 100.0])


## A smashed lamp and a hanging bumper do not hide the radiator from the jug.
func _behind_damage() -> void:
	await _fresh()
	for i in 5:
		d._break(i)
	c.coolant = 0.5
	var q := pt.p2()
	var jug := _jug(5.0)
	_give(q, jug)
	await _at_nose(q, 1.3, Vector3(0.62, 1.2, -3.9), 0.7)
	_pad_x(true)
	await pt.wait(0.5)
	_pad_x(false)
	pt.check(c.coolant > 0.55 and q.held == jug, "past a broken lamp: it pours ('%s')" % q.prompt_text)
	q.drop_held()
	await pt.physics_frames(2)
	_give(q, Tape.new())
	await _at_nose(q, 1.3, Vector3(0.78, 1.22, -3.9), 0.8)
	pt.check(q.prompt_text.contains("tape the headlamp"), "with tape in the hands the lamp is there again ('%s')" % q.prompt_text)
	q.drop_held()


## The story's split hose (the user, 2026-12-26: the water works stays as it was): tape and the jug from home do not get
## past it, coolant from the blue tank does.
func _top_hose() -> void:
	await _fresh()
	var st: Story = pt.boot.story
	var sta := pt.get_tree().get_first_node_in_group("cooling_station") as CoolingStation
	var was_i := st.index
	var was_f: Dictionary = st.flags.duplicate(true)
	sta.reset()
	st.index = st.index_of("coolant")
	st.flags["leak_started"] = true
	st.flags.erase("leak_fixed")
	c.coolant_added = 2.5            # poured in some other time
	c.engine_on = true
	c.spring_leak()
	await pt.wait(6.0)
	pt.check(c.coolant < 0.65 and c.temp > 70.0, "the top hose splits: it drains and heats up (%.0f%%, %.0f C)" % [c.coolant * 100.0, c.temp])
	c.engine_on = false
	await pt.seat_p1_driver()
	await pt.wait(7.0)
	var q := pt.p2()
	_give(q, Tape.new())
	await _at_nose(q, 1.3)
	pt.check(q.prompt_text.contains("tape won't hold") and q.prompt_text.contains("coolant"), "tape at the grille says why not: '%s'" % q.prompt_text)
	_pad_x(true)
	await pt.wait(4.6)
	_pad_x(false)
	var had := c.coolant
	await pt.wait(1.0)
	pt.check(c.coolant_leak and c.coolant < had, "and does not stop it (%.3f, then %.3f)" % [had, c.coolant])
	q.drop_held()
	var home := _jug(CoolantJug.CAPACITY * 0.5)        # as the one from P2's house
	_give(q, home)
	await _at_nose(q, 1.3)
	_pad_x(true)
	await pt.wait(2.6)
	_pad_x(false)
	pt.check(home.litres < 0.05 and c.coolant_leak and not st.flags.has("leak_fixed") and st.current()["id"] == "coolant", "nor does the jug from home, poured out: still '%s'" % st.current()["id"])
	_clear_items()
	await pt.physics_frames(3)
	# a save from the days the tape held: the key means nothing now, and it is not stuck
	var saved: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.collect(pt.boot)))
	pt.check(saved["camper"].has("leak"), "the van's part of the save is found")
	saved["camper"]["hose_taped"] = true
	SaveGame.apply(pt.boot, saved)
	await pt.physics_frames(5)
	pt.check(c.coolant_leak and st.current()["id"] == "coolant", "a save with the hose taped loads as split, at the same step")
	await pt.fresh_hands()
	sta.solve_quietly()
	var jug := _jug(0.0)
	_give(q, jug)
	var tap := sta.get_node("CoolantTapArea")
	for k in 60 * 8:
		(tap.get_meta("held_action") as Callable).call(q, jug, 1.0 / 60.0, false)
	pt.check(jug.litres > 4.5, "the jug fills at the blue tank (%.1f L)" % jug.litres)
	await _at_nose(q, 1.3)
	_pad_x(true)
	await pt.wait(3.2)
	_pad_x(false)
	pt.check(not c.coolant_leak and st.flags.has("leak_fixed") and st.index > st.index_of("pour_coolant"), "coolant from the blue tank mends it and the story goes on ('%s')" % st.current()["id"])
	sta.reset()
	st.index = was_i
	st.flags = was_f
	var m := await _drive()
	pt.check(m > _sound * 0.95, "... and it drives as before (%.1f of %.1f m)" % [m, _sound])


## The tank run dry through the hole: petrol, then tape; and the van says what it needs.
func _fuel() -> void:
	await _fresh()
	d.hit(8.0, Vector3(-1.1, 0, 1.5), 0.0)
	c.fuel = 0.0
	await pt.seat_p1_driver()
	await pt.tap(_ign)
	pt.check(not c.engine_on and c.start_fail.contains("no fuel") and c.start_fail.contains("tape"), "empty and leaking, it says both: '%s'" % c.start_fail)
	var p := pt.p1()
	p.force_exit = true
	await pt.physics_frames(3)
	var can := FuelCan.create(20.0)
	_give(p, can)
	await pt.face_point(p, c.filler_point(), 1.1, -c.global_basis.x)
	await pt.hold_physics(KEY_E, 4.5)
	p.drop_held()
	pt.check(c.fuel > 10.0, "petrol goes in (%.1f L)" % c.fuel)
	_give(p, Tape.new())
	await pt.face_point(p, d.holes[1].area.global_position, 1.1, -c.global_basis.x)
	await pt.hold_physics(KEY_E, 4.4)
	pt.check(d.holes[1].state == 2, "the pipe is taped")
	var had := c.fuel
	await pt.wait(1.0)
	pt.check(c.fuel == had, "and leaks no more")
	pt.check(await _drive() > _sound * 0.95, "the van drives as before")


func _start_words() -> void:
	await _fresh()
	c._why_t = 0.0
	c.fuel = 0.0
	c.boiled_dry = true
	c.coolant = 0.5
	c.heat_lockout = true
	c.temp = 115.0
	await pt.seat_p1_driver()
	await pt.tap(_ign)
	pt.log_line("all at once: '%s'" % c.start_fail)
	pt.check(c.start_fail.contains("no fuel") and c.start_fail.contains("boiled dry") and c.start_fail.contains("too hot"), "everything that is wrong is said at once")
	await _fresh()
	await pt.seat_p1_driver()
	pt.p1().thought_t = 0.0
	await pt.hold_physics(KEY_W, 1.3)
	pt.check(pt.p1().thought_t > 0.0 and pt.p1().thought.contains("engine is off"), "foot down, engine off: the driver knows why ('%s')" % pt.p1().thought)
	pt.p1().thought_t = 0.0
	c.engine_on = true
	c.temp = 118.0
	c.coolant = 0.6
	c._why_t = 0.0
	await pt.hold_physics(KEY_W, 1.2)
	pt.check(pt.p1().thought.contains("Too hot to pull") and pt.p1().thought.contains("radiator"), "hot and weak: the driver knows why ('%s')" % pt.p1().thought)
	await pt.hold_physics(KEY_S, 1.0)


func _battery() -> void:
	await _fresh()
	c.battery = 0.0
	await pt.seat_p1_driver()
	await pt.tap(_ign)
	pt.check(not c.engine_on and c.start_fail.contains("battery is flat"), "a flat battery does not start: '%s'" % c.start_fail)
	c.battery = 0.045
	await pt.wait(5.0)
	pt.check(c.battery >= 0.05, "everything off, it recovers (%.3f)" % c.battery)
	await pt.tap(_ign)
	pt.check(c.engine_on, "enough for a start")
	await pt.wait(1.0)
	pt.check(c.battery > 0.06, "running, it charges")


## A flat battery on a level road: P2 pushes at the back, P1 lets the handbrake off and starts it rolling.
func _push() -> void:
	await _fresh()
	var r: Route = pt.boot.builder.route
	var at := 60
	var flat := INF
	for i in range(40, 220):
		var rise := absf(r.point(i + 3).y - r.point(i - 1).y) + absf(r.point(i + 1).y - r.point(i).y)
		if rise < flat:
			flat = rise
			at = i
	await pt.reset_camper(at)
	await pt.wait(1.0)
	c.battery = 0.0
	c.headlights_on = true            # left on: it does not recover by itself
	await pt.seat_p1_driver()
	await pt.tap(InputDevice.KEYS["handbrake"])
	pt.check(not c.parking_brake, "the handbrake is off")
	await pt.wait(1.5)
	var by_itself := c.linear_velocity.length()
	var q := pt.p2()
	var s := c.global_transform * Vector3(0, 0, 3.45)
	s.y = Landscape.ground(s.x, s.z) + 0.1
	await pt.place_player(q, s, c.global_rotation.y)
	pt.pad_axis(JOY_AXIS_LEFT_Y, -1.0)
	var t := 0.0
	var top := 0.0
	while t < 20.0 and top < Camper.BUMP_START + 0.1:
		await pt.physics_frames(6)
		t += 0.1
		top = maxf(top, -c.global_basis.z.dot(c.linear_velocity))
	await pt.tap(_ign)
	pt.pad_axis(JOY_AXIS_LEFT_Y, 0.0)
	pt.log_line("pushed on the road (rise %.2f m): %.2f m/s by itself, %.2f after %.1f s" % [flat, by_itself, top, t])
	pt.check(by_itself < 0.5 and top > Camper.BUMP_START and c.engine_on, "one pushes, the other starts it: %.1f m/s in %.1f s, engine %s" % [top, t, c.engine_on])
	c.set_headlights(false)
	c.set_parking_brake(true)
	await pt.wait(1.5)


## Hung up with its wheels in the air, or leaning for good: "Right the van". Not when it just stands there.
func _hung() -> void:
	await _fresh()
	c.set_parking_brake(false)
	await pt.wait(4.0)
	pt.check(not c.is_upset(), "standing on the road it is not offered")
	c.set_parking_brake(true)
	await pt.wait(1.5)
	for safe: bool in [true, false]:
		await _hang(safe)
	_banks()
	await _fresh()
	var lean := c.global_transform
	lean.basis = Basis(lean.basis.z.normalized(), deg_to_rad(50.0)) * lean.basis.orthonormalized()
	lean.origin.y += 1.0
	for k in 200:
		c.freeze = false
		c.global_transform = lean
		c.linear_velocity = Vector3.ZERO
		c.angular_velocity = Vector3.ZERO
		await pt.physics_frames(1)
	pt.check(c.is_upset(), "leaning 50 degrees for good: it can be righted")
	c.recover()
	await pt.wait(2.0)
	pt.check(c.global_basis.y.y > 0.9, "and is")


## Onto a block with all wheels in the air. `safe`: it knows where it last stood; else (loaded like that) the nearest road.
func _hang(safe: bool) -> void:
	await _fresh()
	await pt.wait(1.5)
	var box := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.6, 1.7, 2.4)
	cs.shape = sh
	box.add_child(cs)
	pt.boot.world.add_child(box)
	var spot := c.global_position - c.global_basis.z * 9.0
	spot.y = Landscape.ground(spot.x, spot.z)
	box.global_transform = Transform3D(c.global_basis.orthonormalized(), spot + Vector3.UP * 0.85)
	c.set_parking_brake(false)
	c.freeze = false
	c.global_transform = Transform3D(c.global_basis.orthonormalized(), spot + Vector3.UP * 1.95)
	c.linear_velocity = Vector3.ZERO
	c.snap_visuals()
	c._has_safe = safe
	await pt.wait(5.0)
	var tag := "with a safe place" if safe else "without one"
	var p := pt.p1()
	await pt.place_player(p, spot + c.global_basis.x * 4.0 + Vector3.UP * 0.4, 0.0)
	await pt.wait(0.3)
	pt.check(c.is_upset() and c._has_safe == safe and p.prompt_text.contains("Right the van"), "%s, wheels in the air: '%s' (%s)" % [tag, p.prompt_text, c._wheels.map(func(w: VehicleWheel3D) -> bool: return w.is_in_contact())])
	await pt.tap(InputDevice.KEYS["recover"])
	await pt.wait(2.0)
	var at := c.global_position
	pt.check(not c.is_upset() and c.global_basis.y.y > 0.9 and at.distance_to(spot) > 5.0 and c.parking_brake, "%s: it stands clear of it, handbrake on" % tag)
	var n := Landscape.network.nearest(at.x, at.z)
	var along := absf((n["road"] as Route).forward(n["index"]).dot(-c.global_basis.z)) if n["road"] != null else 0.0
	pt.check(float(n["dist"]) < 4.0 and along > 0.9, "%s: on the road and along it (%.1f m off, %.2f)" % [tag, n["dist"], along])
	box.free()


## In the old bridge's gap the road it is put on is on the side the jump says, and the run-up is no way back.
func _banks() -> void:
	var ramp := pt.get_tree().get_first_node_in_group("ramp_jump") as RampJump
	pt.check(ramp != null, "the ramp is there")
	if ramp == null:
		return
	var was := c.global_transform
	var jumped := ramp.jumped
	for over: bool in [false, true]:
		ramp.jumped = over
		c.global_transform = ramp.global_transform * Transform3D(Basis(), Vector3(0, 0.5, -ramp.gap_len * 0.5))
		var z := (ramp.global_transform.affine_inverse() * c._road_spot().origin).z
		pt.check(c._road_spot() != Transform3D() and (z < -ramp.gap_len if over else z > 0.0), "in the gap, %s: a road on that side (%.0f m along)" % ["jumped" if over else "not yet over", z])
		pt.check(c.same_bank(ramp.far_start.origin) == over and c.same_bank(ramp.van_start.origin) != over, "... and only that side counts")
	c.global_transform = ramp.far_start
	pt.check(not c.same_bank(ramp.van_start.origin), "from the far side the run-up is no place to go back to")
	ramp.jumped = jumped
	c.global_transform = was


## Every breakdown saved and loaded: the same van comes back, and the same cure mends it.
func _saves() -> void:
	var rows := {
		"coolant hose open": func(): d._open(0); c.coolant = 0.45; c.temp = 112.0,
		"coolant hose half taped": func(): d._open(0); d.holes[0].taped = 2.0; c.coolant = 0.5,
		"fuel pipe open": func(): d._open(1); c.fuel = 6.0,
		"boiled dry": func(): c.boiled_dry = true; c.coolant = 0.5; c.temp = 118.0,
		"locked out": func(): c.heat_lockout = true; c.temp = 119.0; c.coolant = 0.45,
		"top hose split": func(): c.spring_leak(); c.coolant = 0.3,
		"creature's leak": func(): c.fuel_leak = 1.0; c.attack.leak_left = 0.4; c.fuel = 20.0,
		"no fuel": func(): c.fuel = 0.0,
		"flat battery": func(): c.battery = 0.0,
	}
	for nm: String in rows:
		await _fresh()
		(rows[nm] as Callable).call()
		var was := _state()
		var saved: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.collect(pt.boot)))
		c.repair_all()
		SaveGame.apply(pt.boot, saved)
		var now := _state()
		pt.check(now == was, "%s: saved and loaded the same (%s | %s)" % [nm, was, now])
		await pt.wait(0.5)
		# the parts, through the same functions the hands use
		var q := pt.p2()
		await pt.fresh_hands()
		if q.seat != null:
			q.force_exit = true
			await pt.physics_frames(3)
		for i in 2:
			if d.leaking(i):
				_give(q, Tape.new())
				d._hold_tape(i, q, q.held, 4.1)
				await pt.physics_frames(2)
		if c.fuel < 1.0:
			c.fuel = 10.0            # by hand: _fuel
		if c.battery < 0.05:
			await pt.wait(1.0)
			pt.check(c.battery > 0.0, "%s: it recovers by itself" % nm)
			c.battery = 0.05
		if c.coolant < 0.9:
			var t := 0.0
			while c.hissing() and t < 40.0:
				await pt.physics_frames(6)
				t += 0.1
			q.drop_held()
			_give(q, _jug(5.0))
			await _at_nose(q, 1.3)
			_pad_x(true)
			await pt.wait(3.0)
			_pad_x(false)
			q.drop_held()
		var m := await _drive()
		pt.check(m > _sound * 0.95, "%s: loaded, mended, it drives as before (%.1f of %.1f m)" % [nm, m, _sound])


func _state() -> String:
	return "%s %s cool %.3f temp %.1f fuel %.2f batt %.3f leak %s dry %s lock %s creature %.1f" % [d.holes[0].state, d.holes[1].state, c.coolant, c.temp,
		c.fuel, c.battery, c.coolant_leak, c.boiled_dry, c.heat_lockout, c.fuel_leak]


## The user's own van of 2026-12-25: hose taped, coolant 67 %, 112 C, the fuel pipe still open, 4 L.
func _bookmark() -> void:
	await _fresh()
	d._open(0)
	d._set_hole(0, 2)
	d._open(1)
	c.coolant = 0.675
	c.temp = 111.9
	c.fuel = 4.1
	var m := await _drive()
	pt.check(m > _sound * 0.95, "the user's saved van drives (%.1f of %.1f m, %.0f C)" % [m, _sound, c.temp])
	c.engine_on = true
	await pt.wait(20.0)
	pt.check(c.temp < Camper.TEMP_WARN, "and the needle comes down out of the red (%.0f C)" % c.temp)
