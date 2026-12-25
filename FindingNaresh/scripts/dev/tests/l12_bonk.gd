extends RefCounted
## The user, 2026-12-25: "player cannot bonk the car until they get to the windmill and unlock that". At home G, the left
## click and RB do nothing to the van, a car in the lane and a car of the jam; the lever's note or the first sliding leg
## teaches it to both; it is saved, an old save past the windmill has it, an F1 jump sets it right.
## Fault put back: ARGS="--method-fixture=butt_from_start" (every "locked" check must fail).
## Leaves the head-butt learned.

var pt: PlayTest
var st: Story
var rock := 0.0                   ## the furthest the van leaned
var lunge := 0.0                  ## the furthest the head went
var stars := 0.0                  ## seeing stars: the head met something solid


func _press(who: PlayerRig, how: String) -> void:
	rock = 0.0
	lunge = 0.0
	stars = 0.0
	who.dazed_t = 0.0
	match how:
		"G": pt.key(KEY_G, true)
		"left click": pt.mouse_button(MOUSE_BUTTON_LEFT, true)
		"RB": pt.pad_button(JOY_BUTTON_RIGHT_SHOULDER, true)
	for k in 45:
		await pt.get_tree().physics_frame
		rock = maxf(rock, pt.camper()._body_root.rotation.length())
		stars = maxf(stars, who.dazed_t)
		lunge = maxf(lunge, maxf(who._butt_t, who._butt_wind))
		if k == 4:
			match how:
				"G": pt.key(KEY_G, false)
				"left click": pt.mouse_button(MOUSE_BUTTON_LEFT, false)
				"RB": pt.pad_button(JOY_BUTTON_RIGHT_SHOULDER, false)


## Both players, every button, at `at` from `from`. `hit` says whether the thing took it.
func _all_ways(what: String, from: Vector3, at: Vector3, learned: bool, hit: Callable, clear: Callable) -> void:
	for row: Array in [[pt.p1(), "G"], [pt.p1(), "left click"], [pt.p2(), "RB"]]:
		var p: PlayerRig = row[0]
		var other := pt.p2() if p == pt.p1() else pt.p1()
		var away := (from - at) * Vector3(1, 0, 1)
		await pt.place_player(other, pt._on_ground(from + away.normalized() * 5.0), 0.0)
		await pt.place_player(p, pt._on_ground(from), 0.0)
		await pt.look_at_point(p, at)
		await pt.wait(0.3)
		clear.call()
		await _press(p, row[1])
		var took: bool = hit.call(p)
		if learned:
			pt.check(took and lunge > 0.0, "learned: P%d's %s butts %s" % [p.index + 1, row[1], what])
		else:
			pt.check(not took and lunge <= 0.0, "locked: P%d's %s does nothing to %s (head moved %.2f)" % [p.index + 1, row[1], what, lunge])


func _everything(learned: bool) -> void:
	var c := pt.camper()
	var side := c.global_transform * Vector3(-2.3, 0, 0)
	await _all_ways("our van", side, c.global_transform * Vector3(0, 1.2, 0), learned, func(_p) -> bool: return rock > 0.01, func(): pass)
	# a car standing in the lane
	var tr: Traffic = pt.boot.builder.traffic
	var car: TrafficCar = (await pt._l6_only(["TownCar1"]))[0]
	car.enter_lane(405.0, 1, tr.turnings["home"], tr.turnings["mill"])
	car.speed = 0.0
	car.set_physics_process(false)
	await pt.physics_frames(3)
	await _all_ways("a car in the lane", car._pos + car._heading.cross(Vector3.UP).normalized() * (car.half_width + 0.7), car._pos + Vector3.UP * 0.8, learned,
		func(_p) -> bool: return stars > 0.0, func(): pass)
	car.set_physics_process(true)
	car.set_active(false)
	# the arrogant one of the jam
	var j := tr.jam
	j.start_now()
	await pt.wait(0.5)
	var pick := j.car("pickup")
	await _all_ways("a car of the jam", pick._pos + pick._heading * (pick.body_half + 0.8), pick._pos + pick._heading * 1.9 + Vector3.UP * 0.9, learned,
		func(_p) -> bool: return pick.knocked > 0.0, func(): pick.knocked = 0.0)
	if not learned:
		# the way out without a head: another one makes room, then he listens
		j._wave(pt.p1(), pick, JunctionJam.BACK)
		pt.check(pick.order == JunctionJam.NONE, "the arrogant one does not listen yet")
		j._wave(pt.p1(), j.car("estate"), JunctionJam.BACK)
		j._wave(pt.p1(), pick, JunctionJam.BACK)
		pt.check(pick.order == JunctionJam.BACK, "signs alone move him: another one made room first")
	j.clear_away()
	pt._l6_all_back()


func _nodded() -> Array:
	var most := [0.0, 0.0]
	for k in 60:
		await pt.get_tree().physics_frame
		for i in 2:
			most[i] = maxf(most[i], (pt.boot.players[i] as PlayerRig)._butt_t)
	return most


func run(t: PlayTest) -> void:
	pt = t
	st = pt.boot.story
	var menu: DevMenu = pt.boot.dev_menu
	var wm := pt.get_tree().get_first_node_in_group("windmill") as WindmillPower
	await pt.p2_pad()
	menu.run("jump", st.index_of("read_letter"))
	await pt.wait(1.0)
	pt.check(not st.knows_headbutt(), "at home nobody knows the head-butt")
	await _everything(false)

	# the windmill: still locked by the gate, then his note teaches both
	menu.run("jump", st.index_of("windmill"))
	await pt.wait(0.5)
	wm.reslip_chance = 0.0
	wm.rng.seed = 7
	wm.spin_up = 24.0
	pt.check(not st.knows_headbutt(), "at the windmill, nothing read or held yet: not known")
	var p := pt.p1()
	var q := pt.p2()
	var note := pt.boot.world.find_child("NareshNote_wm_lever", true, false) as Node3D
	await pt.place_player(q, pt._on_ground(wm.global_transform * (WindmillPower.LEVER_AT + Vector3(3.0, 0, -3.0))), 0.0)
	await pt.place_player(p, pt._on_ground(note.global_position + note.global_basis.z * 1.6), 0.0)
	await pt.look_at_point(p, note.global_position)
	await pt.wait(0.3)
	pt.log_line("before the note: '%s'" % p.prompt_text)
	await pt.tap(KEY_E)
	var nods: Array = await _nodded()
	pt.check(st.flags.has("headbutt") and nods[0] > 0.0 and nods[1] > 0.0, "the note read: both try their skull (%.2f, %.2f)" % nods)
	await pt.shot("l12_bonk_note")

	# nobody reads it: the first leg that slides teaches it, and it can be butted back
	menu.run("jump", st.index_of("windmill"))
	await pt.wait(0.5)
	pt.check(not st.knows_headbutt(), "F1 back to the windmill: to be learned again")
	await pt.place_player(p, wm.lever_spot() + Vector3.UP * 0.1, 0.0)
	await pt.look_at_point(p, wm.global_transform * (WindmillPower.LEVER_AT + Vector3(0, 1.4, 0)))
	await pt.place_player(q, pt._on_ground(wm.leg_foot(0).lerp(wm.global_position, 0.4)), 0.0)
	pt.key(KEY_E, true)
	await pt.until(func() -> bool: return wm.sliding_leg() >= 0, 15.0)
	var k := wm.sliding_leg()
	pt.check(k >= 0 and st.flags.has("headbutt"), "a leg slides: learned")
	if k >= 0:
		var foot := wm.leg_foot(k)
		var inward := ((wm.global_position - foot) * Vector3(1, 0, 1)).normalized()
		await pt.place_player(q, pt._on_ground(foot + inward * 1.9), 0.0)
		await pt.look_at_point(q, foot.lerp(wm.global_position + Vector3.UP * WindmillPower.COLLAR_Y, 0.25))
		for n in 5:
			if wm.leg_state[k] != 1:
				break
			await pt.pad_tap(JOY_BUTTON_RIGHT_SHOULDER)
			await pt.wait(0.5)
		pt.check(wm.leg_state[k] == 2, "P2 butts the leg back at once (RB)")
	pt.key(KEY_E, false)
	await pt.wait(0.5)

	# saved and loaded, through the file's own text
	var d: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.collect(pt.boot)))
	st.flags.erase("headbutt")
	SaveGame.apply(pt.boot, d.duplicate(true))
	pt.check(st.flags.has("headbutt") and st.knows_headbutt(), "a save made at the windmill keeps it")
	for row: Array in [["choose_road", true], ["to_windmill", false]]:
		var old := d.duplicate(true)               # a save from before this: no such flag
		(old["story"]["flags"] as Dictionary).erase("headbutt")
		(old["story"]["flags"] as Dictionary).erase("windmill_power")
		old["story"]["notes"] = []
		old["story"]["objective"] = row[0]
		old["story"]["index"] = st.index_of(row[0])
		SaveGame.apply(pt.boot, old)
		pt.check(st.knows_headbutt() == row[1], "an old save at '%s': %s" % [row[0], "known" if row[1] else "not known"])
	for row: Array in [["choose_road", true], ["read_letter", false], ["photo", true], ["read_letter", false]]:
		menu.run("jump", st.index_of(row[0]))
		await pt.wait(0.3)
		pt.check(st.knows_headbutt() == row[1], "F1 to '%s': %s" % [row[0], "known" if row[1] else "not known"])

	# his note read, F1 back home, saved and loaded: still not known
	st.notes.append({"id": "wm_lever", "text": "x"})
	menu.run("jump", st.index_of("read_letter"))
	await pt.wait(0.3)
	SaveGame.apply(pt.boot, JSON.parse_string(JSON.stringify(SaveGame.collect(pt.boot))))
	pt.check(not st.knows_headbutt(), "F1 back home, saved and loaded: not known")

	# back home with it learned: the same three things take it
	st.learn_headbutt()
	await pt.wait(1.0)
	await _everything(true)
	await pt.shot("l12_bonk_learned")
	wm.spin_up = WindmillPower.SPIN_UP_S
	wm.reslip_chance = 0.25
