extends RefCounted
## The gear lever by a sloppy hand (the user, List 8): slanted 1-2-3 and R, never automatic by the lever, AUTO only by
## its button, the card bottom left while the right mouse button is held, the lever's own sensitivity. GYM=base

var g: Gearbox
var pt: PlayTest


func run(t: PlayTest) -> void:
	pt = t
	var boot := pt.boot
	var c := pt.camper()
	var p := pt.p1()
	g = c.gearbox
	var s: GameSettings = boot.settings
	var sens_was := s.gear_sens
	s.gear_sens = 1.0
	await pt._l6_ready(Vector3(-300, 0, 560))
	g.set_manual(false)
	pt.mouse_button(MOUSE_BUTTON_RIGHT, true)
	await pt.wait(0.2)
	pt.check((_card(0) == null or not _card(0).visible) and not g.manual and g.hand_by == null, "automatic, right button held: no card, no hand, nothing shifts")
	pt.mouse_button(MOUSE_BUTTON_RIGHT, false)
	await _press_auto(p)
	pt.check(g.manual, "the AUTO button: by hand now")
	p.pitch = -0.05
	p._seat_yaw = 0.0
	pt.check(_card(0) == null or not _card(0).visible, "no card without the hand")
	pt.mouse_button(MOUSE_BUTTON_RIGHT, true)
	await pt.wait(0.1)
	# every move leans 20 to 25 degrees off, like a hand that isn't looking
	await _hand(Vector2(-1.1, 0.4))
	await _hand(Vector2(0.4, 1.1))
	pt.check(g.gear == 1, "sloppy left, forward: first (%d, %s)" % [g.gear, g.lever])
	pt.key(KEY_W, true)
	await pt.wait(1.2)
	await pt.shot("l8_gears_first")
	await _hand(Vector2(0.8, -2.0))
	pt.check(g.gear == 2, "sloppy back: second (%d, %s)" % [g.gear, g.lever])
	await pt.wait(1.2)
	await _hand(Vector2(1.5, 1.9))
	pt.check(g.gear == 3, "one slanted sweep: third (%d, %s)" % [g.gear, g.lever])
	pt.check(pt.kmh() > 10.0, "and it drives on (%.0f km/h)" % pt.kmh())
	var card := _card(0)
	var half := (card.get_parent() as Control).get_global_rect()
	var r := card.get_global_rect()
	pt.check(card.visible and half.encloses(r) and r.end.x < half.size.x * 0.4 and r.position.y > half.size.y * 0.6, "the card stands bottom left in the view (%s in %s)" % [r, half])
	pt.check(card.gear == 3 and card.lever.distance_to(g.lever) < 0.1, "it shows the lever where it is (%d, %s, %s)" % [card.gear, card.lever, g.lever])
	pt.check(boot.huds[1].get_node_or_null("GearView") == null or not _card(1).visible, "the partner's view has none")
	await pt.shot("l8_gears_third")
	var layout: int = boot.layout
	for l: int in [Boot.Layout.SIDE_BY_SIDE, Boot.Layout.STACKED, Boot.Layout.SOLO]:
		boot._set_layout(l)
		await pt.wait(0.3)
		half = (card.get_parent() as Control).get_global_rect()
		pt.check(half.encloses(card.get_global_rect()), "layout %d: inside the view" % l)
		await pt.shot("l8_gears_layout%d" % l)
	boot._set_layout(layout)
	# far right at speed: no reverse, no automatic
	await _hand(Vector2(0, -1.0))
	await _hand(Vector2(2.4, 0.3))
	await _hand(Vector2(0.3, -1.3))
	pt.check(g.gear == 4 and g.grinds == 0 and g.manual, "shoved right and back at speed: fourth, not reverse (%d)" % g.gear)
	await _hand(Vector2(0, 1.0))
	await _hand(Vector2(2.4, 0.3))
	await _hand(Vector2(0.2, 1.4))
	pt.check(g.manual and g.gear == 3, "right and forward, where automatic was: still by hand (%d)" % g.gear)
	pt.key(KEY_W, false)
	pt.mouse_button(MOUSE_BUTTON_RIGHT, false)
	await pt.wait(0.1)
	pt.check(not card.visible, "let go: the card is gone")
	await pt._l6_stop()
	pt.mouse_button(MOUSE_BUTTON_RIGHT, true)
	await pt.wait(0.1)
	await _hand(Vector2(0, -1.0))
	await _hand(Vector2(1.3, -0.4))
	await _hand(Vector2(-0.3, -1.2))
	pt.check(g.gear == Gearbox.R, "standing, sloppy right and back: reverse (%d, %s)" % [g.gear, g.lever])
	await pt.shot("l8_gears_reverse")
	await _hand(Vector2(0, 1.0))
	await pt.wait(0.6)
	pt.check(g.gear == Gearbox.N and g.lever.length() < 0.1, "out of it: neutral, in the middle (%s)" % g.lever)
	# the setting
	s.gear_sens = 0.5
	await _hand(Vector2(0, 0.7))
	pt.check(g.gear == Gearbox.N, "half the sensitivity: the same push is not enough")
	await pt.wait(0.4)
	s.gear_sens = 1.0
	await _hand(Vector2(0, 0.7))
	pt.check(g.gear == 3, "at normal it is (%d)" % g.gear)
	pt.mouse_button(MOUSE_BUTTON_RIGHT, false)
	s.gear_sens = 1.7
	s.save()
	var again := GameSettings.new()
	again.load_file()
	pt.check(is_equal_approx(again.gear_sens, 1.7), "the setting is kept")
	s.gear_sens = sens_was
	s.save()
	await _press_auto(p)
	pt.check(not g.manual and g.gear == Gearbox.N, "the AUTO button: automatic again")
	await pt._look_seated(p, pt._l6_cab_button("gear_mode").global_position)
	await pt.shot("l8_gears_auto")
	c.set_parking_brake(true)


func _card(i: int) -> GearView:
	return pt.boot.huds[i].get_node_or_null("GearView") as GearView


func _press_auto(p: PlayerRig) -> void:
	await pt._look_seated(p, pt._l6_cab_button("gear_mode").global_position)
	await pt.physics_frames(4)
	await pt._l6_click()
	await pt.wait(0.2)


## Gate steps, forward up; the mouse's own pixels.
func _hand(steps: Vector2) -> void:
	await pt._l6_hand(Vector2(steps.x, -steps.y) / (0.0022 * Gearbox.HAND))
