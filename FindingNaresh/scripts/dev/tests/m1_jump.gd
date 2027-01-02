extends RefCounted
## "Skip to" and "Try a mechanism" (dev/SkipTo.gd) with real keys and the mouse: every moment twice, in mixed order, its state
## and that the story goes on from there; every mechanism twice; the title without Continue and with "Skip to".
## M1J= one part, they are independent: STORY1 and STORY2 (the moments), TRY1 (the mountain) and TRY2 (small maps), TITLE. KNOT_GAME=1: the jams as in the game. Pictures with --draw.

const SKIP := preload("res://scripts/dev/SkipTo.gd")
const MIXED := {"STORY1": ["flat", "drive_off", "together", "flat", "drive_off", "together"],
	"STORY2": ["before_nails", "p2_ready", "past_jam", "fuelled", "fuelled", "before_nails", "past_jam", "p2_ready"]}
const MIXED_TRIES := {"TRY1": ["tub", "ball", "lift", "echo", "tub", "lift", "ball", "echo"], "TRY2": ["wheel", "seat", "wheel", "wheel", "seat"], "TRY3": ["tow", "ladder", "tow"],
	"TRY4": ["jam_easy", "jam_medium", "jam_easy", "jam_hardest", "jam_medium", "jam_hardest"]}

var pt: PlayTest
var b: Boot
var st: Story
var c: Camper
var longest := 0.0
var seen := {}


func run(t: PlayTest) -> void:
	pt = t
	b = pt.boot
	await pt.wait(1.0)
	Boot.as_player = true
	pt.reparent(pt.get_tree().root)              # this test outlives the scene
	var part := OS.get_environment("M1J")
	for k: String in MIXED:
		if part in ["", k]:
			await _story(MIXED[k])
	for k: String in MIXED_TRIES:
		if part in ["", k]:
			await _tries(MIXED_TRIES[k])
	if not SKIP._of(SKIP.TRIES, part).is_empty():
		await _tries([part, part])               # M1J=lift: this one alone, twice
	var all := []
	for l: Array in MIXED.values() + MIXED_TRIES.values():
		all.append_array(l)
	for e: Array in SKIP.JUMPS + SKIP.TRIES.filter(func(t: Array) -> bool: return not String(t[2]).begins_with("toy_")):
		pt.check(all.count(e[0]) >= 2, "'%s' is taken twice in one of the parts" % e[0])      # a toy has its own test
	for e: Array in SKIP.TRIES:
		pt.check(e[2] == "" or e[2] in GymBuilder.GYMS, "'%s' has a map" % e[0])
	if part in ["", "TITLE"]:
		await _title()
	if part in ["", "LOAD"]:
		await _load_from_small_map()
	pt.log_line("the longest way there: %.1f s" % longest)
	Boot.as_player = false
	Boot.gym_request = "?"
	pt.get_tree().auto_accept_quit = true
	pt.reparent(b)


## A save of the real world, opened while a small map is up, opens the real world.
func _load_from_small_map() -> void:
	var at := c_now().global_position
	pt.check(SaveGame.write(b, 2), "the real world is saved")
	if not await _by_menu("Try", "Tub on a rope", true):
		return
	pt.check(b.gym == "toy_tow", "the small map is up: '%s'" % b.gym)
	var was := b.get_instance_id()
	b.load_slot(2)
	if await _next(was, Time.get_ticks_msec()):
		pt.check(b.gym == "" and b.world.get_node_or_null("P2Home") != null, "the save opens the real world ('%s')" % b.gym)
		pt.check(c.global_position.distance_to(at) < 5.0, "the van stands where it was saved (%.1f m off)" % c.global_position.distance_to(at))


func c_now() -> Camper:
	return b.camper


func _p(i: int) -> PlayerRig:
	return b.players[i]


## Until the next world stands and is being played (or its title is up).
func _next(was: int, t0: int, title := false) -> bool:
	for i in 7200:
		await pt.get_tree().process_frame
		var sc := pt.get_tree().current_scene
		if sc is Boot and sc.get_instance_id() != was and (sc as Boot).players.size() == 2 and ((sc as Boot).menu == "title" if title else ((sc as Boot).started and (sc as Boot).menu == "")):
			b = sc
			pt.boot = b
			st = b.story
			c = b.camper
			longest = maxf(longest, (Time.get_ticks_msec() - t0) / 1000.0)
			pt.log_line("there after %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
			await pt.wait(1.2)
			return true
	pt.check(false, "no world came")
	return false


## F1, the tab, the row, Enter: or one click on the row.
func _by_menu(tab: String, name: String, click: bool) -> bool:
	await pt.tap(KEY_F1)
	var m: DevMenu = b.dev_menu
	pt.check(m.open, "F1 opens the menu")
	var to := DevMenu.TABS.find(tab)
	for i in 8:
		if m.tab == to:
			break
		await pt.tap(KEY_RIGHT)
	var row := -1
	for i in m._rows.size():
		if m._rows[i]["text"] == name:
			row = i
	pt.check(row >= 0, "'%s' has a row in '%s'" % [name, tab])
	if not seen.has(tab):
		seen[tab] = true
		await pt.shot("m1j_tab_%s" % tab.to_lower())
	var was := b.get_instance_id()
	var t0 := Time.get_ticks_msec()
	if click and m._list.get_global_rect().has_point(m._list.global_position + m._list.get_item_rect(row).get_center()):      # further down: by the keys
		var at: Vector2 = m._list.global_position + m._list.get_item_rect(row).get_center()
		at = b.get_viewport().get_final_transform() * at
		for down: bool in [true, false]:
			var e := InputEventMouseButton.new()
			e.position = at
			e.global_position = at
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = down
			Input.parse_input_event(e)
			Input.flush_buffered_events()
			if is_instance_valid(b) and b.menu != "loading":
				await pt.get_tree().process_frame
	else:
		for i in m._rows.size():
			if m._sel[m.tab] == row:
				break
			await pt.tap(KEY_DOWN if m._sel[m.tab] < row else KEY_UP)
		await pt.tap(KEY_ENTER)
	return await _next(was, t0)


func _on_ground(p: PlayerRig, who: String) -> void:
	var up := p.global_position.y - Landscape.ground(p.global_position.x, p.global_position.z)
	pt.check(p.seat != null or (p.is_on_floor() and up > -0.25), "%s stands (%.2f m over the land)" % [who, up])


# --- the story -------------------------------------------------------------------------

func _story(list: Array) -> void:
	var been := {}
	for k in list.size():
		var id: String = list[k]
		var name := ""
		for j: Array in SKIP.JUMPS:
			if j[0] == id:
				name = j[1]
		pt.log_line("---- %s%s" % [id, " again" if been.has(id) else ""])
		if not await _by_menu("Skip", name, k % 2 == 1):
			return
		_state(id)
		if not been.has(id):
			await pt.shot("m1j_%s" % id)
			if id in ["drive_off", "fuelled", "flat", "together"]:
				await pt.obs_shot("m1j_%s_out" % id, c.to_global(Vector3(-7, 3.5, -8)), c.to_global(Vector3(0, 1, 0)))
			if id in ["flat", "p2_ready"]:
				await pt.obs_shot("m1j_%s_p2" % id, _p(1).global_position + _p(1).global_basis * Vector3(1.5, 2.4, 4.0), _p(1).global_position + Vector3.UP)
		else:
			await _goes_on(id)                   # the second time it is played on
		been[id] = true


func _state(id: String) -> void:
	var at := SKIP.JUMPS.map(func(j: Array) -> String: return j[0]).find(id)
	var p := _p(0)
	var q := _p(1)
	var tools: bool = c.tyre.jack != null and c.tyre.jack.stowed_in != null and c.tyre.brace.stowed_in != null
	var tape: Carryable = b.world.find_child("HomeTape", true, false)
	var can: FuelCan = b.world.find_child("FuelCan_home_can", true, false)
	pt.check(int(st.flags.get("home_start", 0)) == 3 and not c.attack.tarped and c.coolant > 0.9, "%s: the tutorial is done" % id)
	pt.check(tools and tape != null and tape.stowed_in != null and can != null and can.stowed_in != null and can.litres < 0.5, "jack, brace, tape and the can, poured out (%.0f L), are on board" % (can.litres if can != null else 0.0))
	pt.check(not c.spare_available, "no spare on the van")
	pt.check(c.tyre_flat == (id == "flat"), "the tyre is %s" % ("flat" if c.tyre_flat else "whole"))
	pt.check(c.parking_brake and c.linear_velocity.length() < 0.3 and c.global_basis.y.y > 0.95, "the van stands on its brake (%.2f m/s, upright %.2f)" % [c.linear_velocity.length(), c.global_basis.y.y])
	pt.check(c.fuel > 60.0 if at >= 2 else (c.fuel > 12.0 and c.fuel < 20.0), "%.0f L in the tank" % c.fuel)
	pt.check(st.phone_unread(0) == 0, "P1 has read the phone")
	pt.check(st.flags.has("knot_drive") == (at >= 1) and st.flags.has("knot_fields") == (at in [3, 4, 6]), "the jams behind them: %s" % [st.flags.keys().filter(func(f: String) -> bool: return f.begins_with("knot"))])
	var steps: Array = {"drive_off": [1, 0], "past_jam": [1, 0], "fuelled": [3, 0], "before_nails": [3, 0], "flat": [4, 2], "p2_ready": [3, 1]}.get(id, [Story.P1_OPENING.size(), Story.P2_OPENING.size()])
	pt.check(st.opening_steps == steps, "the jobs: %s, should be %s ('%s' / '%s')" % [st.opening_steps, steps, st.objective_text(0), st.objective_text(1)])
	pt.check(st.opening_mode == (id != "together") and (id != "together" or String(st.current()["id"]) == "to_windmill"), "the story: '%s'" % st.objective_text(0))
	pt.check((p.seat_role == "driver" and p.seat != null) == (id not in ["drive_off", "flat"]), "P1 %s" % ("sits at the wheel" if p.seat != null else "is on foot, %.1f m from the van" % p.global_position.distance_to(c.global_position)))
	pt.check(p.global_position.distance_to(c.global_position) < 6.0, "P1 is at the van")
	pt.check((q.seat != null) == (id == "together"), "P2 %s" % ("sits beside" if q.seat != null else "is on foot"))
	if id != "together":
		pt.check(q.global_position.distance_to(b.builder.poi["p2_home"]) < 16.0, "P2 is at the house")
	_on_ground(p, "P1")
	_on_ground(q, "P2")
	if b.keyboard_shared():
		pt.check(b.kbm_owner == 1 if id == "p2_ready" else (b.kbm_owner == 0 or id == "together"), "the keyboard is P%d's" % (b.kbm_owner + 1))
	pt.check(b.viewports[0].get_camera_3d() == p.cam and b.viewports[1].get_camera_3d() == q.cam and b.devices[b.kbm_owner].active, "each has the own view and hands")
	if id == "flat":
		pt.check(str(st.phone_threads[1]).count("Flat tyre!") == 1, "P2 has the message about the wheel, once")
		pt.check((b.world.get_node("RoadworksNails") as NailAccident).state == NailAccident.Is.DONE, "the lorry lies there")
		pt.check((b.world.find_child("WinterStore", true, false) as WinterStore).wheel != null, "the good wheel waits in the store")
	if id == "together":
		var jug: Carryable = b.world.find_child("HouseCoolantJug", true, false)
		var red: Carryable = b.world.find_child("HouseFuelCan", true, false)
		pt.check(jug.stowed_in != null and red.stowed_in != null, "P2's can and jug are on board")
	if OS.get_environment("KNOT_GAME") == "1" and id in ["fuelled", "p2_ready"]:
		pt.check((b.builder.traffic.events as KnotEvents).standing_at("fields") != null, "the second jam stands ahead")


func _drive(secs: float, until := Callable()) -> float:
	if b.kbm_owner != 0:
		await pt.tap(KEY_TAB, 0.2)
	if not c.engine_on:
		await pt.tap(KEY_Q)
		await pt.wait(1.2)
	var from := c.global_position
	if c.parking_brake:
		await pt.tap(KEY_SPACE)
	var lane: Route = b.builder.network.road("home_lane")
	var ad := PlayTest.AutoDriver.new(pt, lane, c)
	ad.lane = -2.0
	ad.careful = true
	for i in int(secs * 60.0):
		await pt.get_tree().physics_frame
		ad.step(45.0)
		if until.is_valid() and until.call():
			break
	ad.release()
	return from.distance_to(c.global_position)


## The story from there on: the next step comes.
func _goes_on(id: String) -> void:
	match id:
		"drive_off":
			await pt.enter_door(_p(0), "driver")
			await pt.wait(0.8)                   # still climbing in: Q does nothing before that (as in l14_yard)
			if not c.engine_on:
				await pt.tap(KEY_Q)
				await pt.wait(1.0)
			pt.check(c.engine_on, "the engine starts (%s, '%s')" % [_p(0).seat_role, c.start_fail])
			await pt.van_to(b.builder.poi["town_fuel"] + Vector3(0, 0, 0))
			await pt.wait(0.6)
			pt.check(st.opening_steps[0] == 2, "at the station the next job comes (%d)" % st.opening_steps[0])
		"past_jam":
			var m := await _drive(70.0, func() -> bool: return st.opening_steps[0] == 2)
			pt.check(st.opening_steps[0] == 2, "P1 drives on into town, %.0f m, and the next job comes (%d)" % [m, st.opening_steps[0]])
		"fuelled":
			var m := await _drive(9.0)
			pt.check(m > 25.0, "P1 drives off from the pumps (%.0f m in 9 s)" % m)
		"before_nails":
			var m := await _drive(60.0, func() -> bool: return c.tyre_flat)
			await pt.wait(0.6)
			pt.check(c.tyre_flat, "the accident happens after %.0f m" % m)
			pt.check(st.opening_steps[0] == 4 and str(st.phone_threads[1]).contains("Flat tyre!"), "the next job is a wheel, P2 is told (%d)" % st.opening_steps[0])
			await pt.shot("m1j_nails")
		"flat":
			c.tyre_flat = false
			c.refresh_tyre_visuals()
			await pt.wait(0.6)
			pt.check(st.opening_steps[0] == 5, "with a good wheel on the next job comes (%d)" % st.opening_steps[0])
		"p2_ready":
			var q := _p(1)
			var at := q.global_position
			pt.key(KEY_W, true)
			await pt.wait(1.0)
			pt.key(KEY_W, false)
			pt.check(at.distance_to(q.global_position) > 1.0, "P2 walks at once (%.1f m)" % at.distance_to(q.global_position))
			var house := b.world.get_node("P2Home") as HouseInterior
			await pt.go_to(q, house.to_global(Vector3(-3.0, 0.85, -1.92)), 1.5, house.global_basis.z)
			await pt.tap(KEY_E)
			pt.check(house.drawer_open and house.battery_pack != null, "the batteries are still in the drawer")
			q.flashlight_seconds = 600.0
			await pt.wait(0.6)
			pt.check(st.opening_steps[1] >= 2, "with the torch alight the next job comes (%d)" % st.opening_steps[1])
		"together":
			var m := await _drive(9.0)
			pt.check(m > 25.0 and not c.tyre_flat, "off to the windmill (%.0f m in 9 s)" % m)
			var was := st.index
			await pt.van_to(b.builder.poi["windmill_gate"])
			await pt.wait(0.8)
			pt.check(st.index > was, "at the windmill the next step comes ('%s')" % st.objective_text(0))


# --- the mechanisms ----------------------------------------------------------------------

func _tries(list: Array) -> void:
	var been := {}
	for k in list.size():
		var id: String = list[k]
		var t: Array = []
		for e: Array in SKIP.TRIES:
			if e[0] == id:
				t = e
		pt.log_line("---- %s%s" % [id, " again" if been.has(id) else ""])
		if not await _by_menu("Try", t[1], k % 2 == 0):
			return
		pt.check(b.gym == t[2], "its map: '%s'" % b.gym)
		var p := _p(0)
		var q := _p(1)
		_on_ground(p, "P1")
		_on_ground(q, "P2")
		if not been.has(id):
			await pt.shot("m1j_try_%s" % id)     # as they land, before it is used
		await _ready(id, p, q)
		been[id] = true


func _near(p: PlayerRig, q: PlayerRig, at: Vector3, m: float, what: String) -> void:
	pt.check(p.global_position.distance_to(at) < m and q.global_position.distance_to(at) < m, "both at the %s (%.1f and %.1f m)" % [what, p.global_position.distance_to(at), q.global_position.distance_to(at)])


## It lies ready; then it is used, so that the next time shows whether it was put back.
func _ready(id: String, p: PlayerRig, q: PlayerRig) -> void:
	match id:
		"tub":
			var tub: Bathtub = (b.world.get_node("LongSlide") as LongSlide).tub
			_near(p, q, tub.global_position, 5.0, "tub")
			pt.check(tub.global_position.distance_to(tub.home.origin) < 0.5, "it lies at the top")
			tub.freeze = false
			tub.global_position += Vector3(0, 2, 60)
		"lift":
			var l := b.world.get_node("CableLift") as CableLift
			_near(p, q, l.deck_point(true), 2.5, "lift")
			pt.check(l.at_m < 0.1 and l.going == 0, "its basket waits at the top")
			l.pull_lever(p)
			await pt.wait(1.5)
			pt.check(l.at_m > 0.2, "it runs (%.1f m)" % l.at_m)
		"ball":
			_near(p, q, SnowballBrow.now.global_position, 6.0, "lumps")
			var lumps := pt.get_tree().get_nodes_in_group("giant_snowball")
			pt.check(lumps.size() == SnowballBrow.LUMPS.size() and lumps.all(func(g: GiantSnowball) -> bool: return g.stuck > 0.0), "all %d lumps lie ready" % lumps.size())
			for g: GiantSnowball in lumps:
				g.queue_free()
		"jam_easy", "jam_medium", "jam_hardest":
			var y := b.world.get_node("TrafficYard") as TrafficYard
			var j := y.traffic.jam as KnotPuzzle
			pt.check(j != null and j.level == id.trim_prefix("jam_") and j.on, "its jam stands: %s %d" % [j.level if j != null else "none", j.number if j != null else -1])
			if j == null:
				return
			pt.check(j.number == 0, "the same one every time (%d)" % j.number)
			_near(p, q, j.turning.road.point(j.turning.i), 16.0, "junction")
			pt.check(j.cars.all(func(o: TrafficCar) -> bool: return o._pos.distance_to(p.global_position) > 3.0 and o._pos.distance_to(q.global_position) > 3.0), "nobody stands in a car's way")
			await pt.wait(3.0)
			pt.check(j.on and j.cars.all(func(o: TrafficCar) -> bool: return o.speed < 1.0), "they wait for a sign")
		"seat":
			pt.check(p.seat_role == "driver" and p.vehicle == c and q.seat_role == "passenger" and q.vehicle == c, "both sit in the van")
			pt.check(c.toys.open == 0.0 and c.engine_on, "the window is shut, the engine runs")
			c.toys.open = 1.0
		"wheel":
			var w := b.world.find_child("WinterWheel*", true, false) as SpareWheel
			pt.check(c.tyre_flat and not c.spare_available, "the van stands on a flat, no spare")
			pt.check(p.global_position.distance_to(c.global_position) < 5.0, "P1 at the van (%.1f m)" % p.global_position.distance_to(c.global_position))
			pt.check(w != null and q.global_position.distance_to(w.global_position) < 6.0, "P2 at the good wheel (%.1f m)" % q.global_position.distance_to(w.global_position))
			pt.check(q.global_position.y - p.global_position.y > 8.0, "the wheel is %.0f m higher up" % (q.global_position.y - p.global_position.y))
			if b.kbm_owner != 1:
				await pt.tap(KEY_TAB, 0.2)
			await pt.go_to(q, w.global_position, 1.3, (b.world.find_child("Shed", true, false) as Node3D).global_basis.z)
			await pt.wait(0.2)
			await pt.tap(KEY_E)
			pt.check(q.held == w, "E takes it ('%s')" % q.prompt_text)
			if q.held != null and not seen.has("rolled"):
				seen["rolled"] = true
				await _fit_it(p, q, w)
		"echo":
			var e := b.world.get_node("MountainEcho") as MountainEcho
			pt.check(e.answered == 0, "quiet")
			if b.kbm_owner != 0:
				await pt.tap(KEY_TAB, 0.2)
			await pt.tap(KEY_Q)
			await pt.wait(3.5)
			pt.check(e.answered == 2, "a whistle comes back twice (%d)" % e.answered)


## Thrown down the slope it rolls; carried to the van it goes on.
func _fit_it(p: PlayerRig, q: PlayerRig, w: SpareWheel) -> void:
	await pt.place_player(q, pt._on_ground(Vector3(0, 0, -50)), PI)
	await pt.wait(0.4)
	var from := w.global_position
	pt.mouse_button(MOUSE_BUTTON_LEFT, true)
	await pt.wait(0.1)
	pt.mouse_button(MOUSE_BUTTON_LEFT, false)
	await pt.wait(6.0)
	pt.check(q.held == null and from.y - w.global_position.y > 5.0, "thrown down the slope the wheel rolls %.0f m, %.0f m down" % [from.distance_to(w.global_position), from.y - w.global_position.y])
	pt.check(c.tyre.good_wheel_about(), "the van's side knows a good wheel is about")
	p.pick_up(w)
	pt.check(p.held == w, "P1 has it at the van")


# --- the title -----------------------------------------------------------------------------

func _pick(what: String) -> void:
	var to: int = b._menu_items().find(what)
	pt.check(to >= 0, "'%s' is on the page: %s" % [what, b._menu_items()])
	for i in 14:
		if b.menu_sel == to or to < 0:
			break
		await pt.tap(KEY_DOWN)
	await pt.tap(KEY_ENTER)


func _title() -> void:
	pt.check(not Boot.CONTINUE and not Boot.with_continue, "Continue is switched off")
	var mark := ProjectSettings.globalize_path(SaveGame.path(SaveGame.BOOKMARK))
	pt.check(SaveGame.write(b, SaveGame.BOOKMARK) and FileAccess.file_exists(mark), "a game was left: its bookmark is written")
	for name: String in ["After the tutorial", "Flat tyre"]:
		var was := b.get_instance_id()
		b.to_main_menu()
		if not await _next(was, Time.get_ticks_msec(), true):
			return
		for i in 240:
			await pt.get_tree().process_frame
		pt.check(not "Continue" in b._menu_items() and b._menu_items()[0] == "New game", "the title: %s" % [b._menu_items()])
		await pt.shot("m1j_title")
		await _pick("Skip to")
		pt.check(b.menu == "skip" and b._menu_items().size() == SKIP.JUMPS.size() + 1, "its page: %s" % [b._menu_items()])
		await pt.shot("m1j_title_skip")
		await pt.tap(KEY_ESCAPE)
		pt.check(b.menu == "title" and b._menu_items()[b.menu_sel] == "Skip to", "Esc goes back to where it was")
		await pt.tap(KEY_ENTER)
		was = b.get_instance_id()
		await _pick(name)
		if not await _next(was, Time.get_ticks_msec()):
			return
		_state("drive_off" if name == "After the tutorial" else "flat")
	# a new game: no question about the one left behind
	var w := b.get_instance_id()
	b.to_main_menu()
	if not await _next(w, Time.get_ticks_msec(), true):
		return
	for i in 240:
		await pt.get_tree().process_frame
	await _pick("New game")
	pt.check(b.menu != "fresh_confirm", "New game asks nothing")
	for i in 600:
		await pt.get_tree().process_frame
		if b.started:
			break
	pt.check(b.started and st.opening_mode and st.opening_steps == [0, 0] and int(st.flags.get("home_start", 0)) < 3, "and starts at the very beginning (%s)" % [st.opening_steps])
	DirAccess.remove_absolute(mark)
