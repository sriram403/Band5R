extends RefCounted
## List 15, points 4, 5, 6 and 10: the leak is seen from where people stand; every hold has one bar that is the job's own
## progress and never runs by itself; a rose petal is taken with full hands. Real keys, the van as a new game leaves it.
## Plant `hold_runs`: the bar goes round by itself (what the user saw).
const Tape := preload("res://scripts/items/TapeRoll.gd")

var pt: PlayTest
var c: Camper
var p: PlayerRig
var d: Node
var hud: PlayerHUD
var second := false              ## l15_hold2: the wheel, the batteries and the petals, beside this one


func _body(at: Vector3) -> Vector3:
	return c._body_root.global_transform * at


## Standing at x, z of the van's own frame, looking at a world point.
func _from(x: float, z: float, at: Vector3) -> void:
	var g := _body(Vector3(x, 0, z))
	g.y = Landscape.ground(g.x, g.z) + 0.1
	await pt.place_player(p, g, 0.0)
	await pt.look_at_point(p, at)
	await pt.wait(0.3)
	await pt.look_at_point(p, at)
	await pt.wait(0.1)


func _give(it: Carryable) -> Carryable:
	p.drop_held()
	if it.get_parent() == null:
		pt.boot.world.add_child(it)
	it.freeze = false
	it.global_position = p.global_position + Vector3.UP
	p.pick_up(it)
	return it


## Holds the key until `over` (and 1.5 s more): the bar against the job's own figure in every tick. `real` -> 0..1.
func _hold(what: String, k: Key, real: Callable, over: Callable, most := 15.0, pic := "") -> void:
	var words := p.prompt_text
	pt.check(hud.hold_shown < 0.0, "%s: no bar before the key ('%s')" % [what, words])
	pt.key(k, true)
	var last := -1.0
	var back := 0.0
	var off := 0.0
	var seen := 0
	var t := 0.0
	var shot := pic == ""
	while t < most and not over.call():
		await pt.physics_frames(2)
		t += 2.0 / 60.0
		var b := hud.hold_shown
		if b < 0.0 or over.call():
			continue
		seen += 1
		off = maxf(off, absf(b - float(real.call())))
		back = maxf(back, last - b)
		last = b
		if not shot and b > 0.5:
			shot = true
			await pt.shot(pic)
	pt.check(over.call(), "%s: the job gets done (%.1f s)" % [what, t])
	pt.check(seen > 8 and off < 0.08, "%s: the bar is the job's own progress (%d looks, at most %.2f off)" % [what, seen, off])
	pt.check(back < 0.005, "%s: it never goes back (%.3f)" % [what, back])
	await pt.wait(0.2)
	pt.check(hud.hold_shown == 1.0 and p.hold_job.done, "%s: at the end it stands full (%.2f)" % [what, hud.hold_shown])
	if pic != "":
		await pt.shot(pic + "_done")
	await pt.wait(1.0)
	pt.check(hud.hold_shown < 0.0, "%s: then it goes, and nothing starts again with the key still down (%.2f, '%s')" % [what, hud.hold_shown, p.prompt_text])
	pt.key(k, false)
	await pt.wait(0.2)


func run(t: PlayTest) -> void:
	pt = t
	c = pt.camper()
	p = pt.p1()
	d = c.get_node("VanDamage")
	for n in pt.get_tree().root.find_children("*", "PlayerHUD", true, false):
		if (n as PlayerHUD).player == p:
			hud = n
	pt.plain_e = true
	await pt.wait(2.5)
	var a := c.attack
	if second:
		a.set_tarp(false)
		await pt.wait(4.0)          # the corner is up on the jack by then
		await _wheel()
		await _petals()
		pt.plain_e = false
		return
	await _from(2.7, 2.9, _body(VanTarp.CRANK))
	await pt.shot("l15_tarp_on")
	await _hold("the tarp", KEY_T, func() -> float: return a.tarp_progress(), func() -> bool: return not a.tarped, 10.0)
	await _leak()
	await _petrol()
	pt.plain_e = false


func _leak() -> void:
	var h: Object = d.holes[0]
	pt.check(h.state == 1 and h.root.is_visible_in_tree() and h.drip.emitting, "the hose is split and drips")
	var bumper := c._body_root.get_node("Shell").find_child("Bumper*", false, false) as MeshInstance3D
	var box: AABB = bumper.transform * bumper.get_aabb()
	for spot: Array in [["in front", 0.6, -6.0], ["to the left in front", -1.6, -5.8], ["close in front", 0.6, -5.2], ["beside", 2.6, -4.6]]:
		await _from(spot[1], spot[2], _body(h.at))
		var eye := c._body_root.global_transform.affine_inverse() * p.cam.global_position
		pt.check(box.intersects_segment(eye, h.at) == null, "%s: the bumper is not in the way of the split" % spot[0])
		pt.check(p.prompt_text.contains("eak") or spot[0] in ["beside", "to the left in front", "in front"], "%s: '%s'" % [spot[0], p.prompt_text])
		await pt.shot("l15_leak_" + String(spot[0]).replace(" ", "_"))
	# only walking up to the van, eyes level
	await _from(0.3, -7.0, _body(Vector3(0, 1.1, -3.9)))
	await pt.shot("l15_leak_coming")
	_give(Tape.new())
	await _from(0.7, -5.3, _body(h.at))
	pt.check(p.prompt_text.contains("Hold to tape the leak"), "with tape: '%s'" % p.prompt_text)
	await _hold("taping", KEY_E, func() -> float: return h.taped / 4.0, func() -> bool: return h.state == 2, 8.0, "l15_tape")
	pt.check(not h.drip.emitting and h.wraps.all(func(w: Node3D) -> bool: return w.is_visible_in_tree()), "taped: the tape is on it, no more drops")
	await pt.shot("l15_leak_taped")
	# coolant after it
	var jug := CoolantJug.new()
	jug.litres = 5.0
	c.engine_on = false
	c.temp = Camper.TEMP_AMBIENT
	_give(jug)
	await _from(0.0, -5.3, _body(Vector3(0, 1.45, -3.9)))
	await _hold("coolant", KEY_E, func() -> float: return c.coolant, func() -> bool: return c.coolant > 0.985, 10.0)


func _petrol() -> void:
	c.fuel = 5.0
	var can := FuelCan.create(10.0)
	_give(can)
	await _from(-2.4, 1.9, _body(Vector3(-1.2, 1.4, 1.9)))
	pt.check(p.prompt_text.contains("Hold to pour petrol in"), "at the filler: '%s'" % p.prompt_text)
	# half of it, let go, then the rest: it goes on from where it was
	pt.key(KEY_E, true)
	while can.litres > 6.0 and c.fuel < 14.0:
		await pt.physics_frames(2)
	pt.key(KEY_E, false)
	await pt.wait(0.8)
	pt.check(hud.hold_shown < 0.0, "let go: no bar")
	await _hold("petrol into the van", KEY_E, func() -> float: return (10.0 - can.litres) / 10.0, func() -> bool: return can.litres <= 0.05, 15.0, "l15_petrol")
	var drum: Node3D = null
	for n in pt.boot.world.find_children("*", "FuelSource", true, false):
		if not n.pump_style and n.litres > 3.0:
			drum = n
	pt.check(drum != null, "a drum with a tap to fill the can at")
	if drum == null:
		return
	var stand := drum.to_global(Vector3(0, 0, 1.75))
	await pt.place_player(p, stand + Vector3.UP * 0.1, 0.0)
	if p.held != can:
		_give(can)
	await pt.look_at_point(p, drum.to_global(Vector3(0, 0.9, 0.6)))
	await pt.wait(0.5)
	var all: float = minf(drum.litres, 20.0)
	await _hold("the can at the drum's tap", KEY_E, func() -> float: return can.litres / all, func() -> bool: return can.litres > all - 0.02, 25.0)
	p.drop_held()


func _wheel() -> void:
	var y: Variant = c.tyre
	var wheel := pt.boot.world.find_child("HomeWheel", true, false) as Carryable
	_give(wheel)
	y.fit_wheel(p, wheel)
	await pt.wait(0.3)
	pt.check(y.hub == "wheel", "the wheel is on")
	_give(y.brace)
	var nut: Vector3 = y._nut_seat(0).origin + y._nut_seat(0).basis.x * 0.06
	var g := c._body_root.global_transform.affine_inverse() * nut
	await _from(g.x + signf(g.x) * 1.3, g.z, nut)
	pt.check(p.prompt_text.contains("Tighten the nut"), "at a nut: '%s'" % p.prompt_text)
	await _hold("a nut", KEY_E, func() -> float: return 1.0 - y.nuts[0], func() -> bool: return y.nuts[0] <= 0.0, 6.0)
	y.nuts.fill(0.0)
	y._changed()
	p.drop_held()
	y.brace.global_position = _body(Vector3(5, 1, 3))
	var jack: Vector3 = y._jack_area.global_position
	var j := c._body_root.global_transform.affine_inverse() * jack
	await _from(j.x + signf(j.x) * 1.4, j.z, jack)
	pt.check(p.prompt_text.contains("Crank the jack down"), "at the jack: '%s'" % p.prompt_text)
	await _hold("the jack", KEY_E, func() -> float: return 1.0 - y.raised, func() -> bool: return y.raised <= 0.0, 12.0)
	# a muddy tyre
	var gg := c.grip
	gg.mud[1] = 1.0
	var tyre_area := gg.get_node("TyreMud1") as Node3D
	await pt.wait(0.3)
	var m := c._body_root.global_transform.affine_inverse() * tyre_area.global_position
	await _from(m.x + signf(m.x) * 1.4, m.z, tyre_area.global_position)
	pt.check(p.prompt_text.contains("clean the tyre"), "at a muddy tyre: '%s'" % p.prompt_text)
	await _hold("cleaning a tyre", KEY_E, func() -> float: return 1.0 - gg.mud[1], func() -> bool: return not gg.can_clean(1), 12.0)
	# batteries: their own bar while they go in
	_give(BatteryPack.new())
	await pt.wait(0.2)
	await pt.tap(KEY_L)
	await pt.wait(0.8)
	pt.check(hud.hold_shown > 0.2 and hud.hold_shown < 0.8 and hud._line.visible, "the batteries: a bar while they go in (%.2f)" % hud.hold_shown)
	await pt.wait(2.0)
	pt.check(hud.hold_shown < 0.0, "... gone after it")


func _petals() -> void:
	for kind in ["can", "tape", "wheel"]:
		var it: Carryable = _give(FuelCan.create(20.0) if kind == "can" else Tape.new() if kind == "tape" else SpareWheel.make_van_wheel())
		var f := MemoryFragment.create("l15_" + kind)
		pt.boot.world.add_child(f)
		var at := _body(Vector3(6.0, 0, -7.0))
		at.y = Landscape.ground(at.x, at.z) + 0.03
		f.global_position = at
		var had: int = pt.boot.story.fragments
		await _from(6.0, -8.3, at + Vector3.UP * 0.1)
		pt.check(p.prompt_text.contains("[E]  Take the rose petal"), "with the %s in hand: '%s'" % [kind, p.prompt_text])
		if kind == "can":
			await pt.shot("l15_petal")
		await pt.tap(KEY_E)
		await pt.wait(0.2)
		pt.check(pt.boot.story.fragments == had + 1 and not is_instance_valid(f), "... E takes it")
		pt.check(p.held == it, "... and the %s is still in the hand" % kind)
		p.drop_held()
		it.queue_free()
