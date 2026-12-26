extends RefCounted
## The card before a stopped car (keys and pad, each choice) and the prompt line with the bar of a hold (List 8).


func run(pt: PlayTest) -> void:
	var cars: Array = await pt._l6_only(["SlowCar1", "TownCar1"])
	var tr: Traffic = pt.boot.builder.traffic
	pt._ts_set(1.0)
	pt.boot._on_joy_changed(0, true)
	await pt.wait(0.3)
	pt.check(pt.boot.devices[1].kind == InputDevice.Kind.PAD, "player 2 has a pad")
	var huds := [_hud(pt, pt.p1()), _hud(pt, pt.p2())]
	await _stand(pt, cars, tr)
	for k in 2:
		pt.check(huds[k].wave_card.visible and not huds[k]._line.visible, "player %d before a car sees the card, not the line" % (k + 1))
	await pt.shot("l8_ui_idle")
	# back: held, on both
	_both(pt, true)
	await pt.wait(0.2)
	pt.check(huds[0].wave_card.chosen == "", "E alone picks nothing yet")
	pt.mouse(Vector2(0, -90) / pt.p1().dev.look_sensitivity)
	pt.pad_axis(JOY_AXIS_RIGHT_Y, -1.0)
	await pt.wait(0.4)
	for k in 2:
		pt.check(huds[k].wave_card.chosen == "back", "player %d held: Back is lit ('%s')" % [k + 1, huds[k].wave_card.chosen])
	await pt.shot("l8_ui_back")
	pt.pad_axis(JOY_AXIS_RIGHT_Y, 0.0)
	_both(pt, false)
	# on snow: a white ground laid over the lane for the picture
	var snow := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.96, 0.98)
	pm.material = mat
	snow.mesh = pm
	pt.boot.world.add_child(snow)
	await _stand(pt, cars, tr)
	snow.global_position = (cars[0]._pos + cars[1]._pos) * 0.5 + Vector3.UP * 0.12
	_both(pt, true)
	await pt.wait(0.1)
	pt.mouse(Vector2(90, 0) / pt.p1().dev.look_sensitivity)
	pt.pad_axis(JOY_AXIS_RIGHT_X, -1.0)
	await pt.wait(0.4)
	pt.check(huds[0].wave_card.chosen == "right", "E and the mouse: Right is lit ('%s')" % huds[0].wave_card.chosen)
	pt.check(huds[1].wave_card.chosen == "left", "X and the stick: Left is lit ('%s')" % huds[1].wave_card.chosen)
	await pt.shot("l8_ui_sides_snow")
	pt.pad_axis(JOY_AXIS_RIGHT_X, 0.0)
	_both(pt, false)
	await _stand(pt, cars, tr)
	_both(pt, true)
	await pt.wait(0.08)
	_both(pt, false)
	await pt.wait(0.25)
	for k in 2:
		pt.check(huds[k].wave_card.chosen == "", "player %d tapped: a tap says nothing ('%s')" % [k + 1, huds[k].wave_card.chosen])
	# Come on: held and pulled towards you
	_both(pt, true)
	await pt.wait(0.1)
	pt.mouse(Vector2(0, 90) / pt.p1().dev.look_sensitivity)
	pt.pad_axis(JOY_AXIS_RIGHT_Y, 1.0)
	await pt.wait(0.4)
	for k in 2:
		pt.check(huds[k].wave_card.chosen == "on", "player %d held: Come on is lit ('%s')" % [k + 1, huds[k].wave_card.chosen])
	await pt.shot("l8_ui_on_snow")
	pt.pad_axis(JOY_AXIS_RIGHT_Y, 0.0)
	_both(pt, false)
	# a hold: the old flat onto the van's back
	var c := pt.camper()
	c.spare_available = false
	c.tyre.spare_out = true
	c.tyre.flat_on_back = false
	c.refresh_tyre_visuals()
	var mount := c._spare_mesh.global_position
	var behind := mount + c.global_basis.z.normalized() * 1.5
	snow.global_position = Vector3(behind.x, c.global_position.y - 0.4, behind.z)
	await pt.place_player(pt.p1(), Vector3(behind.x, c.global_position.y + 0.3, behind.z), 0.0)
	var w := SpareWheel.make_flat()
	pt.boot.world.add_child(w)
	w.global_position = behind
	pt.p1().pick_up(w)
	await pt.wait(0.4)
	pt.look_at_point(pt.p1(), mount)
	await pt.wait(0.3)
	pt.check(not huds[0].wave_card.visible and huds[0]._line.visible, "away from the cars: the line again")
	pt.key(KEY_E, true)
	await pt.wait(0.9)
	pt.log_line("prompt '%s', bar %.2f" % [pt.p1().prompt_text, huds[0].hold_shown])
	pt.check(huds[0].hold_shown > 0.1 and huds[0].hold_shown < 1.0, "hanging the flat shows how far it is (%.2f)" % huds[0].hold_shown)
	await pt.shot("l8_ui_flat")
	pt.key(KEY_E, false)
	snow.queue_free()
	await pt._unplug_test_pad()
	pt._l6_all_back()


func _hud(pt: PlayTest, p: PlayerRig) -> PlayerHUD:
	for n in pt.get_tree().root.find_children("*", "PlayerHUD", true, false):
		if (n as PlayerHUD).player == p:
			return n
	return null


func _both(pt: PlayTest, down: bool) -> void:
	pt.key(KEY_E, down)
	pt.pad_button(JOY_BUTTON_X, down)


## Each before their own car, 40 m apart.
func _stand(pt: PlayTest, cars: Array, tr: Traffic) -> void:
	for k in 2:
		var c: TrafficCar = cars[k]
		c.enter_lane(405.0 + k * 20.0, 1, tr.turnings["home"], tr.turnings["mill"])
		c.speed = 0.0
		var h := c._heading
		await pt.place_player(pt.boot.players[k], c._pos + h * (c.body_half + 3.0) + Vector3.UP * 0.3, atan2(h.x, h.z))
	await pt.wait(0.7)
