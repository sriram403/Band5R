extends RefCounted
## Round of 2027-01-02, points 5, 6, 24: each drop is heard as it lands and only by who can see it; the loading page says
## what was picked; the passenger's own hand draws in the mist and the heater's knob glows and clears it.
## R2_ONLY=TITLE (the whole world): back to the title, its words, and no drop heard there. R2_WAV=<file>: the sound as a wav.

const START := preload("res://scripts/core/Start.gd")
const STEPS_SAY := "Building the world"

var pt: PlayTest
var c: Camper


func run(t: PlayTest) -> void:
	pt = t
	if OS.get_environment("R2_ONLY") == "TITLE":
		await _title()
		return
	c = pt.camper()
	await _drops()
	_sound()
	_words()
	await _mist()


func _drops() -> void:
	var p := pt.p1()
	var d := c.get_node("VanDamage")
	c.set_parking_brake(true)
	d._open(0)
	var drip: Variant = d.holes[0].drip
	await pt.place_player(p, c.to_global(Vector3(0.64, 0, -6.2)), 0)
	await pt.look_at_point(p, c._body_root.to_global(Vector3(0.64, 0.2, -4.2)))
	await pt.wait(0.6)
	# every landing is one sound, in the same moment, at the drop's own place
	var bad := 0
	var n0: int = drip.landed
	var h0: int = drip.heard
	var ms := Time.get_ticks_msec()
	while drip.landed - n0 < 14 and Time.get_ticks_msec() - ms < 15000:
		await pt.get_tree().process_frame
		if drip.landed - n0 != drip.heard - h0:
			bad += 1
	pt.check(drip.landed - n0 >= 14 and bad == 0, "%d drops landed, each heard in the same picture (%d not)" % [drip.landed - n0, bad])
	for k in 60:
		if drip._falling.size() > 0 and drip._rings.size() > 0:
			break
		await pt.get_tree().process_frame
	await pt.shot("r2_drop")
	_wav(d)
	# the tarp over it, far away, in the cab, behind the title: not seen, not heard
	await pt.place_player(p, c.to_global(Vector3(0.64, 0, -18)), 0)
	await _quiet(drip, "far away")
	await pt.seat_p1_driver()
	await pt.place_player(pt.p2(), c.to_global(Vector3(3, 0, 20)), 0)
	await _quiet(drip, "in the cab")
	p.exit_vehicle()
	await pt.wait(1.0)
	await pt.place_player(p, c.to_global(Vector3(0.64, 0, -6.2)), 0)
	pt.boot.started = false
	await _quiet(drip, "behind a title menu")
	pt.boot.started = true
	d._set_hole(0, 2)
	await pt.wait(0.6)
	await _quiet(drip, "taped")


func _quiet(drip: Variant, where: String) -> void:
	await pt.wait(0.6)
	var was: int = drip.heard
	await pt.wait(1.5)
	pt.check(drip.heard == was, "%s: %d heard" % [where, drip.heard - was])


## Level and shape, by numbers: round and soft, gone before the next, no clipping, petrol lower.
func _sound() -> void:
	for petrol in [false, true]:
		for k in LeakWarning.TONES:
			var w := LeakWarning.plip(petrol, k)
			var n := w.data.size() / 2
			var top := 0.0
			var turns := 0
			var late := 0.0
			var jump := 0.0
			var was := 0.0
			for i in n:
				var v := w.data.decode_s16(i * 2) / 32768.0
				top = maxf(top, absf(v))
				jump = maxf(jump, absf(v - was))
				if (v >= 0.0) != (was >= 0.0) and i < n / 3:
					turns += 1
				if i > n * 9 / 10:
					late = maxf(late, absf(v))
				was = v
			var hz := turns * 0.5 / (n / 3.0 / LeakWarning.RATE)
			pt.check(top > 0.2 and top < 0.6 and late < 0.02 and jump < 0.20 and (hz < 800.0 if petrol else hz < 1500.0),
				"%s %d: peak %.2f, end %.3f, %.0f Hz, steepest step %.2f" % ["petrol" if petrol else "water", k, top, late, hz, jump])


## What was played in the last seconds, put together at the same moments.
func _wav(d: Variant) -> void:
	var to := OS.get_environment("R2_WAV")
	if to == "":
		return
	var l: Array = d.holes[0].drip.played
	var buf := PackedFloat32Array()
	buf.resize(LeakWarning.RATE * 6)
	for e: Array in l:
		var at := int((int(e[0]) - int(l[0][0])) * 0.001 * LeakWarning.RATE)
		var w := LeakWarning.plip(false, e[1])
		for i in w.data.size() / 2:
			if at + i < buf.size():
				buf[at + i] += w.data.decode_s16(i * 2) / 32768.0
	var out := AudioStreamWAV.new()
	out.format = AudioStreamWAV.FORMAT_16_BITS
	out.mix_rate = LeakWarning.RATE
	var data := PackedByteArray()
	data.resize(buf.size() * 2)
	var sum := 0.0
	for i in buf.size():
		sum += buf[i] * buf[i]
		data.encode_s16(i * 2, int(clampf(buf[i], -1, 1) * 32000.0))
	out.data = data
	pt.log_line("wav %s: %s, mean level %.1f dB" % [to, error_string(out.save_to_wav(to)), linear_to_db(sqrt(sum / buf.size()))])


func _shown(page: Node) -> String:
	var out := ""
	for l: Label in page.get_node("Note").get_children():
		if l.modulate.a > 0.5:
			out += l.text
	return out


func _words() -> void:
	for w in ["Back to the main menu...", "Closing the game...", "Opening your save..."]:
		pt.boot._cover(w)
		var page := pt.boot._start_page() as Control
		var all := true
		for k in START.STEPS.size():
			START.roll(page, 0.5, k, 0.1)
			all = all and _shown(page) == w
		pt.check(all, "the page says only '%s' (now '%s')" % [w, _shown(page)])
		page.get_parent().free()
	var first := START.page()
	START.roll(first, 0.5, 2, 0.1)
	pt.check(_shown(first).begins_with(STEPS_SAY), "the first start still builds: '%s'" % _shown(first))
	first.free()


func _mist() -> void:
	var y := c.toys
	await pt.p2_pad()
	pt.boot._set_layout(Boot.Layout.SIDE_BY_SIDE)
	await pt.seat_p1_driver()
	var q := pt.p2()
	q.force_exit = false
	q.enter_seat(c, c.seat_nodes["passenger"], "passenger")
	y.cold = 1.0
	y.mist = 0.9
	await pt.wait(0.5)
	var mid := c._body_root.to_global(Vector3(0.50, 2.10, -2.94))
	await pt._look_seated(q, mid)
	pt.check(q.prompt_text.contains("Draw") and not y._draws.visible, "no hand before: '%s'" % q.prompt_text)
	pt.pad_button(JOY_BUTTON_X, true)
	await pt.wait(0.4)
	var far := 0.0
	for k in 20:
		await pt._look_seated(q, mid + c._body_root.global_basis * (Vector3(cos(TAU * k / 19.0) - 1.0, sin(TAU * k / 19.0), 0) * 0.14))
		await pt.physics_frames(2)
		var tip := y.panes[0].to_local(y._draws.global_position)
		far = maxf(far, absf(tip.z) + Vector2(tip.x, tip.y).distance_to(y._last_at))
	var arm: Node3D = q.body.root.get_node("ArmR")
	pt.check(y._draws.visible and far < 0.02, "the finger tip is on the glass where the line is: at most %.3f m off" % far)
	pt.check(y._sleeve.all(func(n: Node3D) -> bool: return n.is_visible_in_tree()) and not arm.visible, "an arm to the shoulder, and no third one in the lap")
	pt.check(y.panes[0].stamps > 5, "it leaves a line (%d)" % y.panes[0].stamps)
	await pt.shot("r2_hand")
	pt.pad_button(JOY_BUTTON_X, false)
	await pt.wait(0.5)
	pt.check(not y._draws.visible and arm.visible, "let go: the hand is back in the lap")
	# the heater
	var knob: Node3D = y._knob
	await pt._look_seated(q, knob.global_position)
	pt.check(q.prompt_text.contains("heater on"), "the passenger finds the knob: '%s'" % q.prompt_text)
	await pt._look_seated(pt.p1(), knob.global_position)
	pt.check(pt.p1().prompt_text.contains("heater on"), "the driver too: '%s'" % pt.p1().prompt_text)
	await pt.shot("r2_knob_cold")
	pt.pad_button(JOY_BUTTON_X, true)
	await pt.physics_frames(5)
	pt.pad_button(JOY_BUTTON_X, false)
	await pt.wait(2.6)
	pt.check(y.demist and y._glow.emission_energy_multiplier > 1.5, "it glows: %.1f" % y._glow.emission_energy_multiplier)
	await pt._look_seated(q, c._body_root.to_global(Vector3(0.45, 1.85, -2.8)))
	await pt.shot("r2_clearing")
	await pt.wait(8.0)
	pt.check(y.mist < 0.05, "and the glass is clear: %.2f" % y.mist)


func _title() -> void:
	pt.reparent(pt.get_tree().root)
	Boot.as_player = true
	Boot._opened = false
	var was := pt.boot
	was.to_main_menu()
	var said := {}
	var ms := Time.get_ticks_msec()
	while Time.get_ticks_msec() - ms < 60000:
		await pt.get_tree().process_frame
		var page := pt.get_tree().root.get_node_or_null(START.STAYS + "/StartPage")
		if page != null:
			said[_shown(page)] = true
		var sc := pt.get_tree().current_scene
		if sc is Boot and sc != was and sc.is_node_ready() and page == null:
			break
	pt.boot = pt.get_tree().current_scene
	Boot.as_player = false
	said.erase("")
	pt.check(said.keys() == ["Back to the main menu..."], "on the way to the title only: %s" % [said.keys()])
	c = pt.boot.camper
	var drip: Variant = c.get_node("VanDamage").holes[0].drip
	await pt.get_tree().create_timer(6.0).timeout
	pt.check(pt.boot.menu == "title" and not pt.boot.started, "the title is up")
	# the cover hangs over the hose there: nothing to be seen, nothing to be heard
	var seen: bool = drip.is_visible_in_tree()
	pt.check(drip.heard == 0 and (drip.landed > 0) == seen, "behind the title: hose seen %s, %d drops, %d heard" % [seen, drip.landed, drip.heard])
	pt.get_tree().root.get_texture().get_image().save_png(pt.shots_dir + "/test_r2_title.png") if not pt.headless else null
	pt.boot._in_game()
