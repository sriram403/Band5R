extends RefCounted
## Beside the driver (CabToys): window, mist, meddling and the smack, tea, "are we there yet". P1 drives on the keyboard, P2 has the pad.

var pt: PlayTest
var c: Camper
var y: CabToys


func _at(p: PlayerRig, id: String) -> void:
	for b: Node3D in c.cab.buttons:
		if b.get_meta("cab_id") == id and b.is_visible_in_tree():
			await pt._look_seated(p, b.global_position)
			return


func _x(down: bool) -> void:
	pt.pad_button(JOY_BUTTON_X, down)


func _tap_x() -> void:
	_x(true)
	await pt.physics_frames(5)
	_x(false)
	await pt.physics_frames(5)


func _pics(tag: String) -> void:
	await pt.wait(0.1)
	await pt.shot("m1_" + tag)


func _ahead(p: PlayerRig) -> void:
	await pt._look_seated(p, c._body_root.to_global(Vector3(-0.5, 1.9, -6)))


func run(t: PlayTest) -> void:
	pt = t
	c = pt.camper()
	y = c.toys
	await pt.p2_pad()
	pt.boot._set_layout(Boot.Layout.SIDE_BY_SIDE)
	await pt._l6_ready(c.global_position)
	var q := pt.p2()
	q.enter_seat(c, c.seat_nodes["passenger"], "passenger")
	await pt.physics_frames(5)
	pt.plain_e = true                  # E is E: the driver smacks without looking at anything
	var only := OS.get_environment("M1_ONLY")
	if only in ["", "CAR"]:
		await _neighbour()
	if only in ["", "CAB"]:
		await _meddling()
		await _tea()
		await _there_yet()
		await _one_keyboard()
	if only == "":
		pt.release_all()
		await pt._l6_stop()
		await pt.p2_pad()
	if only in ["", "ROAD"]:
		await _window()
		await _drawing()
		await _saved()
	pt.release_all()
	pt.plain_e = false


func _meddling() -> void:
	var p := pt.p1()
	var q := pt.p2()
	await _ahead(p)
	await _at(q, "hazard")
	pt.check(q.prompt_text.contains("Hazard"), "the passenger looks at the hazards: '%s'" % q.prompt_text)
	await _tap_x()
	pt.check(y._out() and c.indicator == 0, "the hand is on its way, nothing pressed yet")
	await pt.tap(KEY_E)
	await pt.physics_frames(30)
	pt.check(y.smacks == 1 and c.indicator == 0, "smacked in time: no hazards")
	pt.check(CarBubble.read(q) == "Ow!", "'%s'" % CarBubble.read(q))
	await pt.wait(1.0)
	await _tap_x()
	await pt.wait(0.5)
	pt.check(c.indicator == 3, "not smacked: the hazards blink")
	await pt._look_seated(p, c._body_root.to_global(Vector3(0.0, 1.5, -2.5)))
	pt.check(p.prompt_text.contains("Smack"), "the driver sees it: '%s'" % p.prompt_text)
	await _pics("hand")
	await pt.tap(KEY_E)
	pt.check(y.smacks == 2 and c.indicator == 0, "smacked late: off again")
	await pt.wait(1.2)
	await _at(q, "horn")
	_x(true)
	await pt.wait(0.9)
	pt.check(c.attack.is_honking(), "the passenger leans on the horn")
	await pt.tap(KEY_E)
	await pt.wait(0.4)
	pt.check(not c.attack.is_honking(), "until smacked")
	_x(false)
	await pt.wait(1.0)
	await _at(q, "radio")
	await _tap_x()
	await pt.wait(0.8)
	pt.check(y.station == 1, "the radio is on")
	await pt.wait(1.6)


func _tea() -> void:
	var p := pt.p1()
	var q := pt.p2()
	await _at(q, "flask")
	_x(true)
	await pt.wait(1.2)
	await _pics("pour")
	await pt.wait(0.9)
	_x(false)
	await pt.physics_frames(5)
	pt.check(y.level > 0.5, "tea in the cup: %.2f" % y.level)
	await _at(q, "cup")
	await _tap_x()
	pt.check(y.cup_by == q, "the passenger has it")
	await pt._look_seated(q, p.seat.to_global(Vector3(0, 0.55, 0)))
	pt.check(q.prompt_text.contains("Hand over"), "'%s'" % q.prompt_text)
	await _tap_x()
	pt.check(y.cup_by == p, "the driver has it")
	var had := y.level
	await _ahead(p)
	pt.key(KEY_E, true)
	await pt.wait(0.9)
	await _pics("drink")
	pt.key(KEY_E, false)
	pt.check(y.level < had - 0.1, "the driver drinks: %.2f to %.2f" % [had, y.level])
	await _at(p, "coaster")
	await pt.tap(KEY_E)
	pt.check(y.cup_by == null, "back on the dash")


func _there_yet() -> void:
	var p := pt.p1()
	var q := pt.p2()
	for k in 3:
		await pt.pad_tap(JOY_BUTTON_LEFT_STICK)
		await pt.wait(0.4)
	pt.check(y.asked == 3 and CarBubble.read(q) == CabToys.ASKS[2] and p.thought_t > 0.0, "three times: '%s'" % CarBubble.read(q))
	pt.check(CarBubble.read(p) == "", "the driver's old words make way for it")
	await _ahead(p)
	await pt.wait(1.2)
	await _pics("there_yet")
	await pt.tap(KEY_E)
	pt.check(CarBubble.read(p) in CabToys.ANSWERS, "the driver: '%s'" % CarBubble.read(p))


func _window() -> void:
	var q := pt.p2()
	y.level = 0.97                 # the cup has to stand the bends
	await _at(q, "crank")
	_x(true)
	await pt.wait(CabToys.WIND_S * 0.5)
	_x(false)
	await pt.physics_frames(5)
	pt.check(absf(y.open - 0.5) < 0.15, "the window is half down: %.2f" % y.open)
	var nose := c.global_basis.z
	var spilt := y.spilt
	var notes := {}
	var fast := 0.0
	pt.key(KEY_W, true)
	for k in 60 * 9:
		await pt.physics_frames(1)
		fast = maxf(fast, pt.kmh())
		if y.note >= 0:
			notes[y.note] = true
		match k:
			300: pt.key(KEY_D, true)
			350: pt.key(KEY_D, false)
			351: pt.key(KEY_A, true)
			401: pt.key(KEY_A, false)
			420: await _pics("driving")
	pt.check(fast > 25.0 and notes.size() >= 3, "the gas pedal plays the window: notes %s up to %.0f km/h" % [notes.keys(), fast])
	pt.check(nose.angle_to(c.global_basis.z) > 0.02, "the driver steers (%.2f rad)" % nose.angle_to(c.global_basis.z))
	pt.check(y.spilt > spilt and y.dash.stamps > 0, "the tea goes over in the bend: %.2f" % (y.spilt - spilt))
	await pt._l6_stop()
	c.set_parking_brake(true)
	await pt._look_seated(q, c._body_root.to_global(Vector3(0.6, 1.6, -2.55)))
	await _pics("stain")


func _drawing() -> void:
	var q := pt.p2()
	for n in 3:
		if y.open <= 0.0:
			break
		await _at(q, "crank")
		_x(true)
		await pt.wait(CabToys.WIND_S * 1.1)
		_x(false)
		await pt.physics_frames(8)
	pt.check(y.open <= 0.0 and y.cold > 0.3, "the window is up, the glass cold (%.2f)" % y.cold)
	await pt.wait(7.0)
	pt.check(y.mist > 0.6, "the windscreen mists over: %.2f" % y.mist)
	var mid := Vector3(0.62, 2.10, -2.94)
	await pt._look_seated(q, c._body_root.to_global(mid + Vector3(0.14, 0, 0)))
	pt.check(q.prompt_text.contains("Draw"), "'%s'" % q.prompt_text)
	_x(true)
	for k in 25:
		await pt._look_seated(q, c._body_root.to_global(mid + Vector3(cos(TAU * k / 24.0), sin(TAU * k / 24.0), 0) * 0.14))
	await _pics("drawing")
	_x(false)
	var ws: MistPane = y.panes[0]
	var seen := 0
	for px in ws.image.get_data():
		seen += 1 if px > 200 else 0
	pt.check(ws.stamps > 15 and seen > 300, "a ring in the mist: %d touches, %d px wiped clear" % [ws.stamps, seen])
	await _at(q, "demist")
	await _tap_x()
	await pt.wait(11.0)
	pt.check(y.mist < 0.05, "the heater clears it: %.2f" % y.mist)
	await _tap_x()
	await pt.wait(7.0)
	var top := 0
	for px in ws.image.get_data():
		top = maxi(top, px)
	pt.check(y.mist > 0.2 and top > 60 and top < 160, "misted again, the ring is there, fainter (%d of 255)" % top)
	await pt._look_seated(q, c._body_root.to_global(mid))
	await _pics("ghost")


func _saved() -> void:
	var d: Dictionary = JSON.parse_string(JSON.stringify(y.to_dict()))
	var was := y.dash.image.get_data()
	y.restore({})
	pt.check(y.dash.stamps == 0 and y.dash.image.get_data() != was, "a new van is clean")
	y.restore(d)
	pt.check(y.dash.image.get_data() == was and y.panes[0].stamps > 0, "stain and drawing come back from a save")


## Standing beside another car with a drawing on the glass: he notices, and draws one back.
func _neighbour() -> void:
	var q := pt.p2()
	var car: TrafficCar
	for t: TrafficCar in TrafficCar._all:
		if t.active and t.is_visible_in_tree() and t._kind() in ["hatch", "estate", "pickup"]:
			car = t
			break
	pt.check(car != null, "there is a car to stand beside")
	if car == null:
		return
	car.set_physics_process(false)      # it stands, as in a jam
	car.speed = 0.0
	await pt.wait(0.5)
	var side := car.global_basis.x.normalized()
	c.linear_velocity = Vector3.ZERO
	c.global_transform = Transform3D(car.global_basis.orthonormalized(), car.global_position - side * 2.9 + car.global_basis.z.normalized() * 3.2 + Vector3.UP * 0.9)      # its driver ahead of the passenger, not behind the door post
	c.snap_visuals()
	c.set_parking_brake(true)
	y.cold = 1.0
	y.mist = 0.8
	for k in 30:
		y.panes[1].stroke(Vector2(-0.3 + 0.02 * k, 0.0), Vector2(-0.28 + 0.02 * k, 0.05 * sin(k)))
	await pt.wait(7.0)
	pt.log_line("car %s, %.1f m away, %.1f m/s, %s" % [car._kind(), car.global_position.distance_to(c.global_position), car.speed, y._replies.keys()])
	pt.check(y._replies.has(car) and y._replies[car][0].stamps > 20, "the driver beside them draws a face back")
	if not y._replies.has(car):
		return
	await pt._look_seated(q, (y._replies[car][0] as Node3D).global_position)
	await _pics("face")
	y.open = 1.0                     # through the open window it is clearer
	y._glass.scale.y = 0.04
	y.panes[1].down = 0.6
	await _pics("face_open")


## One keyboard for both: TAB, and the gas stays down.
func _one_keyboard() -> void:
	var q := pt.p2()
	_x(false)
	await pt._p2_on_keyboard()
	pt.key(KEY_W, true)
	await pt.wait(1.5)
	await pt.tap(KEY_TAB)
	pt.key(KEY_W, false)
	pt.check(pt.boot.kbm_owner == 1 and pt.boot.keyboard_shared(), "TAB: the keyboard is the passenger's")
	var was := y.asked
	await pt.tap(KEY_Q)
	pt.check(y.asked == was + 1 and c.engine_on, "Q asks, the engine runs on")
	await _at(q, "hazard")
	await pt.tap(KEY_E)
	await pt.wait(0.5)
	pt.check(c.indicator == 3 and pt.kmh() > 5.0, "E meddles while the van drives on at %.0f km/h" % pt.kmh())
