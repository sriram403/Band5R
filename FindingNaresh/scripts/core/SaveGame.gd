class_name SaveGame
extends RefCounted

## Saves are written only in the van's travel journal, for one Memory Rose each (the user, 2026-12-24).
## Leaving the game writes the BOOKMARK: "Continue" on the title goes on from it. There is one, always the last
## time you left, so it never brings anything back.
## A save is one JSON file per slot under user:// (MPG/appdata on this machine),
## holding everything needed to put the world back: players, the van and its
## cargo, loose items, the paper map, story progress, fragments and puzzles.
##
## Loading reloads the scene and applies the file on top of a fresh world, so
## nothing from the abandoned session can leak into the restored one.

const DIR := "user://saves"
const SLOTS := 3
const BOOKMARK := 3                 ## the slot after the journal's
const VERSION := 1

## Set before reloading the scene; Boot applies it once the world is built.
static var pending_load := -1


static func path(slot: int) -> String:
	if slot == BOOKMARK:
		return DIR + "/bookmark.json"
	return "%s/slot_%d.json" % [DIR, slot + 1]


static func exists(slot: int) -> bool:
	return FileAccess.file_exists(path(slot))


static func read(slot: int) -> Dictionary:
	if not exists(slot):
		return {}
	var f := FileAccess.open(path(slot), FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}


## One line for menus: "Slot 1 - Pump House Road - get coolant - 14:02".
static func summary(slot: int) -> String:
	var m := meta(slot)
	if m.is_empty():
		return "Slot %d  -  empty" % (slot + 1)
	return "Slot %d  -  %s  -  %s  -  %s" % [slot + 1, m.get("place", "?"), m.get("objective", "?"), m.get("saved_at", "?")]


## What a slot says about itself (place, objective, saved_at); {} for an empty or unreadable one.
## Kept until the file changes: the menus ask on every key, and a save is a big file.
static var _metas := {}

static func meta(slot: int) -> Dictionary:
	if not exists(slot):
		return {}
	var stamp := FileAccess.get_modified_time(path(slot))
	if not _metas.has(slot) or _metas[slot][0] != stamp:
		var d := read(slot)
		var m := {}
		if not d.is_empty():
			m = {"place": "?", "objective": "?", "saved_at": "?"}
			m.merge(d.get("meta", {}), true)
		_metas[slot] = [stamp, m]
	return _metas[slot][1]


## "today, 2:02 pm" or "21 Dec, 2:02 pm".
static func when(slot: int) -> String:
	var at := String(meta(slot).get("saved_at", ""))
	if at.length() < 16:
		return "time unknown"
	var hour := int(at.substr(11, 2))
	var clock := "%d:%s %s" % [(hour + 11) % 12 + 1, at.substr(14, 2), "am" if hour < 12 else "pm"]
	if at.left(10) == Time.get_date_string_from_system():
		return "today, " + clock
	const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	return "%d %s, %s" % [int(at.substr(8, 2)), MONTHS[clampi(int(at.substr(5, 2)), 1, 12) - 1], clock]


## The slot written last, or -1 with no save at all.
static func newest() -> int:
	var best := -1
	for i in SLOTS:
		if not meta(i).is_empty() and (best < 0 or String(meta(i)["saved_at"]) > String(meta(best)["saved_at"])):
			best = i
	return best


## True only when the whole save is on the disk: written beside the old one, read back, then put in its place.
static func write(boot: Node, slot: int) -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var text := JSON.stringify(collect(boot), "  ")
	var fresh := path(slot) + ".new"
	var f := FileAccess.open(fresh, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	if FileAccess.get_file_as_string(fresh) != text:
		return false
	_metas.erase(slot)
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(fresh), ProjectSettings.globalize_path(path(slot))) == OK


static func _mood(boot: Node) -> float:
	var m := boot.get_tree().get_first_node_in_group("mood") as Mood
	return m.value if m != null else 1.0


# --- gather ----------------------------------------------------------------------

## raw: the world exactly as it is, no rewind (a walk's save points, dev/LiveControl.gd:
## a resume mid-encounter must start where the step started, not before the bend)
static func collect(boot: Node, raw := false) -> Dictionary:
	var c: Camper = boot.camper
	var players := []
	for p in boot.players:
		players.append({"pos": _v(p.global_position), "yaw": p.yaw, "pitch": p.pitch,
			"torch_seconds": p.flashlight_seconds, "torch_on": p.flashlight.visible, "binoculars": p.has_binoculars,
			"phone_battery": p.phone_battery,
			"seat": p.seat_role if p.seat != null else ""})
	var stowed := {}
	for i in c.storage_slots.size():
		var it: Carryable = c.stowed_item(c.storage_slots[i])
		if it != null:
			stowed[it.name] = i
	var items := []
	for n in boot.get_tree().get_nodes_in_group("carryable"):
		var it := n as Carryable
		if it == null or it.is_queued_for_deletion():
			continue
		var e := {"name": String(it.name), "kind": it.kind, "xf": _xf(it.global_transform)}
		if it._last_safe != Transform3D():
			e["safe"] = _xf(it._last_safe)      # where it comes back to if it is lost (Carryable)
		if "litres" in it:
			e["litres"] = it.litres
		if it.kind == "tape":
			e["tape"] = it.state()
		if it.stood != Transform3D():
			e["stood"] = _xf(it.stood)       # lying on a roof, it still finds its way back
		if stowed.has(it.name):
			e["slot"] = stowed[it.name]
		var tool_at: String = c.tyre.slot_of(it)
		if tool_at != "":
			e["tool_at"] = tool_at
		items.append(e)
	var station := boot.get_tree().get_first_node_in_group("cooling_station") as CoolingStation
	var windmill := boot.get_tree().get_first_node_in_group("windmill") as WindmillPower
	var ramp := boot.get_tree().get_first_node_in_group("ramp_jump") as RampJump
	var maze := boot.get_tree().get_first_node_in_group("barn_maze") as BarnMaze
	var relay := boot.get_tree().get_first_node_in_group("lookout_relay") as LookoutRelay
	var house := boot.world.get_node_or_null("P2Home") as HouseInterior
	var town_pump := boot.world.get_node_or_null("TownFuel/WorkingPump") as FuelSource
	var bridge = boot.get_tree().get_first_node_in_group("estuary_boat_bridge")
	var tunnel = boot.get_tree().get_first_node_in_group("rail_tunnel")
	var mast = boot.get_tree().get_first_node_in_group("call_home")
	var pans := boot.get_tree().get_first_node_in_group("salt_pans") as SaltPans
	var out := {
		"estuary": bridge.save_bridge() if bridge else {},
		"rail_tunnel": tunnel.save_tunnel() if tunnel else {},
		"call_home": mast.save_mast() if mast else {},
		"salt_ride": pans.save_ride() if pans else {},
		"version": VERSION,
		"meta": {
			"saved_at": Time.get_datetime_string_from_system(false, true),
			"objective": boot.story.objective_text(0),
			"place": nearest_place(boot, c.global_position),
		},
		"players": players,
		"camper": {
			"xf": _xf(c.global_transform), "fuel": c.fuel, "temp": c.temp, "battery": c.battery,
			"odometer": c.odometer, "leak": c.coolant_leak, "fuel_leak": c.fuel_leak, "fuel_leak_s": c.attack.leak_left, "lockout": c.heat_lockout,
			"headlights": c.headlights_on, "tarp": c.attack.tarped, "coolant_added": c.coolant_added, "coolant": c.coolant,
			"park_brake": c.parking_brake, "tyre_flat": c.tyre_flat, "wheel_off": c.wheel_off, "nuts_found": c.nuts_found,
			"tyre_stage": c.tyre_stage, "tyre_work": c.tyre_work, "damage": c.get_node("VanDamage").call("damage_state"), "tyre": c.tyre.to_dict(), "brakes": c.brakes.to_dict(), "toys": c.toys.to_dict(), "lift": _lift().at_m if _lift() != null else 0.0, "flat_drags": c.flat_drags, "flat_left": c.flat_left,
			"spare_available": c.spare_available, "door_locks": c.door_locks.to_dict(),
			"boiled_dry": c.boiled_dry, "marks": [] if Plant.on("marks_unsaved") else c.marks.duplicate(true),
		},
		"items": items,
		"map": boot.map_state.to_dict(),
		"story": boot.story.to_dict(),
		"station": station.to_dict() if station else {},
		"windmill": windmill.to_dict() if windmill else {},
		"ramp_jump": ramp.to_dict() if ramp else {},
		"maze": maze.to_dict() if maze else {},
		"relay": relay.to_dict() if relay else {},
		"house": house.to_dict() if house else {},
		"town_pump_litres": town_pump.litres if town_pump else 0.0,
		"naresh": boot.naresh.save_state() if boot.naresh != null and is_instance_valid(boot.naresh) else {},
		"mood": _mood(boot),
	}
	var harbour := boot.world.get_node_or_null("FishingHarbour") as Node3D
	if harbour != null:
		# Keep transforms, vectors and integer indices intact inside the JSON journal.
		var crane := harbour.get_node("HarbourCrane")
		var data := {"bench": harbour.get_node("TogetherSeat").save_state(), "transfer": harbour.checkpoint(), "crane": crane.checkpoint(), "drums": {}}
		data.basket = harbour.get_node("PersonnelBasket").save_state()
		for drum in boot.get_tree().get_nodes_in_group("workshop_drum"):
			if harbour.is_ancestor_of(drum):
				data.drums[str(harbour.get_path_to(drum))] = drum.amount
		if boot.naresh != null and (boot.naresh.planning_enabled or not boot.naresh.plan_template.is_empty()):
			data.plan = boot._order_checkpoint()
		var in_gallery: bool = tunnel != null and tunnel.lamp != null and (tunnel.inside(boot.players[0].global_position) or tunnel.inside(boot.players[1].global_position))
		var at_mast: bool = mast != null and mast.running and (mast.foot.distance_to(boot.players[0].global_position) < 60.0 or mast.foot.distance_to(boot.players[1].global_position) < 60.0)
		if at_mast or (in_gallery and not Plant.on("tunnel_solo")) or crane.driver != null or (boot.naresh != null and boot.naresh.planning_enabled):
			data.owner = boot.kbm_owner if boot.keyboard_shared() else 0
			data.holds = [boot.devices[0].kept, boot.devices[1].kept]
		out.harbour = Marshalls.variant_to_base64(data)
	# #6: a save in the middle of the ghat's encounter goes back before it
	var gh := boot.get_tree().get_first_node_in_group("ghat") as Ghat
	if gh != null and not raw:
		gh.adjust_save(out)
	# #7: a save in the middle of the watchtower puzzle loads back at the road (spec edge case 6)
	var cw := boot.get_tree().get_first_node_in_group("coast_watch")
	if cw != null and not raw:
		cw.adjust_save(out)
	return out


const PLACE_NAMES := {"homestead": "Homestead", "town_fuel": "Town", "p2_home": "P2's house",
	"windmill": "Windmill junction", "dock": "Mirror Lake", "barn": "Red barn", "lookout": "Pine Ridge",
	"wreck": "The wreck", "gas_station": "Last Fuel", "facility": "Water works", "bridge": "Old bridge",
	"ghat_pass": "Ghat pass", "coast_tower": "Coast watchtower", "beach": "Bessi beach", "roses": "Bessi",
	"fishing_village": "Fishing village", "salt_pans": "Salt pans", "estuary_bridge": "Estuary bridge",
	"tunnel": "Rail tunnel", "radio_mast": "Radio Hill", "naresh_home": "Naresh's home",
	"end_tower": "Old watchtower"}


## "Mirror Lake", "near Last Fuel" or "on the road", for save slot labels.
static func nearest_place(boot: Node, at: Vector3) -> String:
	var best := ""
	var best_d := 1e9
	for k in PLACE_NAMES.keys():
		if boot.builder.poi.has(k):
			var p: Vector3 = boot.builder.poi[k]
			var d := Vector2(p.x - at.x, p.z - at.z).length()
			if d < best_d:
				best_d = d
				best = PLACE_NAMES[k]
	if best_d < 250.0:
		return best
	return "near " + best if best_d < 700.0 else "on the road"


# --- restore ---------------------------------------------------------------------

static func _lift() -> CableLift:
	return (Engine.get_main_loop() as SceneTree).get_first_node_in_group("cable_lift") as CableLift


static func apply(boot: Node, d: Dictionary) -> void:
	var world: Node3D = boot.world
	var c: Camper = boot.camper
	var cd: Dictionary = d.get("camper", {})
	c.freeze = false
	c.global_transform = _to_xf(cd.get("xf", []), c.global_transform)
	# saved before the mountain stood here (2027-01-01): not under it
	var at := c.global_position
	if Mountain.on_it(at.x, at.z) > 0.0:
		c.global_position.y = maxf(at.y, Landscape.ground(at.x, at.z) + 0.6)
	if _lift() != null:
		_lift().at_m = float(cd.get("lift", 0.0))
	c.linear_velocity = Vector3.ZERO
	c.angular_velocity = Vector3.ZERO
	c.fuel = float(cd.get("fuel", c.fuel))
	c.temp = float(cd.get("temp", c.temp))
	c.battery = float(cd.get("battery", c.battery))
	c.odometer = float(cd.get("odometer", 0.0))
	c.coolant_leak = bool(cd.get("leak", false))
	c.fuel_leak = float(cd.get("fuel_leak", 0.0))
	c.attack.leak_left = float(cd.get("fuel_leak_s", 0.0))
	c.heat_lockout = bool(cd.get("lockout", false))
	c.coolant_added = float(cd.get("coolant_added", 0.0))
	c.coolant = float(cd.get("coolant", 1.0))
	c.engine_on = false
	c.parking_brake = bool(cd.get("park_brake", true))
	c.toys.restore(cd.get("toys", {}))
	c.door_locks.restore(cd.get("door_locks", {}))
	c.tyre_flat = bool(cd.get("tyre_flat", false))
	c.get_node("VanDamage").call("restore", cd.get("damage", {}))
	c.flat_drags = bool(cd.get("flat_drags", true))
	c.flat_left = bool(cd.get("flat_left", false))
	c.wheel_off = bool(cd.get("wheel_off", false))
	c.nuts_found = bool(cd.get("nuts_found", false))
	c.tyre_stage = int(cd.get("tyre_stage", 0))
	c.tyre_work = float(cd.get("tyre_work", 0.0))
	c.spare_available = bool(cd.get("spare_available", true))
	c.boiled_dry = bool(cd.get("boiled_dry", false))
	c.set_marks((cd.get("marks", []) as Array).duplicate(true))
	c.tyre.from_dict(cd.get("tyre", {}), c.tyre_stage)
	c.brakes.from_dict(cd.get("brakes", {}))
	c.set_headlights(bool(cd.get("headlights", false)))
	c.attack.set_tarp(bool(cd.get("tarp", false)))
	c.snap_visuals()
	var mood := boot.get_tree().get_first_node_in_group("mood") as Mood
	if mood != null:
		mood.set_now(float(d.get("mood", 1.0)))

	# story first: other systems read from it (collected fragments, flags)
	boot.story.from_dict(d.get("story", {}))
	boot.get_tree().call_group("fishing_village", "match_story")    # F3: the key, the shed door
	boot.get_tree().call_group("salt_pans", "match_story")          # F4: the watcher up or down
	boot.get_tree().call_group("swing_bridge", "match_story")       # F5: the span open or locked
	boot.get_tree().call_group("radio_mast", "match_story")         # F7: the generator, the dishes
	boot.get_tree().call_group("homecoming", "match_story")         # F8: he's home or not
	boot.get_tree().call_group("ghat", "match_story")               # #6: Problem only mid-encounter
	boot.get_tree().call_group("coast_watch", "match_story")        # #7: a map lying on the keeper's pile
	boot.map_state.from_dict(d.get("map", {}))
	var station := boot.get_tree().get_first_node_in_group("cooling_station") as CoolingStation
	if station and d.has("station"):
		station.from_dict(d["station"], boot.story.collected)
	var line := boot.get_tree().get_first_node_in_group("power_line") as PowerLine
	if line:
		line.sync()
	for bp in boot.get_tree().get_nodes_in_group("binocular_pickup"):
		if boot.story.flags.has("taken_" + (bp as BinocularPickup).tag):
			bp.queue_free()
	var windmill := boot.get_tree().get_first_node_in_group("windmill") as WindmillPower
	if windmill and d.has("windmill"):
		windmill.from_dict(d["windmill"])
	var ramp := boot.get_tree().get_first_node_in_group("ramp_jump") as RampJump
	if ramp and d.has("ramp_jump"):
		ramp.from_dict(d["ramp_jump"])
	var maze := boot.get_tree().get_first_node_in_group("barn_maze") as BarnMaze
	if maze and d.has("maze"):
		maze.from_dict(d["maze"])
	var relay := boot.get_tree().get_first_node_in_group("lookout_relay") as LookoutRelay
	if relay and d.has("relay"):
		relay.from_dict(d["relay"])
	var house := world.get_node_or_null("P2Home") as HouseInterior
	if house and d.has("house"):
		house.from_dict(d["house"])
	var town_pump := world.get_node_or_null("TownFuel/WorkingPump") as FuelSource
	if town_pump and d.has("town_pump_litres"):
		town_pump.litres = float(d["town_pump_litres"])

	# items: match by name, recreate anything made at runtime, drop the rest
	if d.has("rail_tunnel") and not d.rail_tunnel.is_empty():
		for player in boot.players:
			if player.held is FlareGun:
				player.drop_held()
	var saved := {}
	for e in d.get("items", []):
		saved[e["name"]] = e
	for n in boot.get_tree().get_nodes_in_group("carryable"):
		if not saved.has(String(n.name)) and (cd.has("brakes") or n.kind != "brake_kit") and (n.kind != "shovel"):      # a save from before the discs: they lie in the shop
			n.queue_free()
	for e in d.get("items", []):
		var it := world.find_child(e["name"], true, false) as Carryable
		if it == null:
			it = _make_item(e)
			if it == null:
				continue
			it.name = e["name"]
			world.add_child(it)
		if it.stowed_in != null:
			it.unstow()
		if e.has("litres") and "litres" in it:
			it.litres = float(e["litres"])
			if it.has_method("_update_mass"):
				it._update_mass()
			it._refresh_prompt()
		if e.has("tape"):
			it.set_state(e["tape"])
		it.global_transform = _to_xf(e.get("xf", []), it.global_transform)
		it.linear_velocity = Vector3.ZERO
		it.load_safe(_to_xf(e.get("safe", []), Transform3D()))
		it.stood = _to_xf(e.get("stood", []), Transform3D())
		it.reset_physics_interpolation()
		if e.has("slot"):
			it.stow(c.storage_slots[int(e["slot"])])
		elif e.has("tool_at"):
			c.tyre.put_tool(it, String(e["tool_at"]))
	c.tyre.adopt_tools()
	# the ramp's wheel in the hut was made again above: the puzzle must know it
	# (it lost track: a reset after a load left the old wheel lying there)
	if ramp and not Plant.on("wheel_unlinked"):
		ramp.van_wheel = world.find_child("VanWheel", true, false) as SpareWheel

	# fragments already picked up are gone
	for f in boot.get_tree().get_nodes_in_group("memory_fragment"):
		if f.fragment_id in boot.story.collected:
			f.queue_free()

	var harbour := world.get_node_or_null("FishingHarbour") as Node3D
	var saved_port := {}
	if harbour != null:
		harbour.get_node("TogetherSeat").clear_seats()
		harbour.get_node("PersonnelBasket").clear_seats()
	if harbour != null and d.has("harbour"):
		var decoded = Marshalls.base64_to_variant(d.harbour)
		if decoded is Dictionary:
			saved_port = decoded
	if not saved_port.is_empty():
		for key in saved_port.drums:
			var drum := harbour.get_node(NodePath(key)) as Workable
			drum.amount = saved_port.drums[key]
			drum._moved() # harbour travel, stops and completion derive from the drum
		if saved_port.has("owner"):
			boot._find_keyboard(saved_port.owner)
			for p in boot.players:
				if p.dev.active:
					p.dev.take_over()
				else:
					p.dev.kept = saved_port.holds[p.index]
			boot._set_layout(boot.layout)
		harbour.get_node("HarbourCrane").restore_checkpoint(saved_port.crane, boot.players)
		harbour.restore_checkpoint(saved_port.transfer)

	# players: stand where they were; anyone seated goes back to their seat
	var pd: Array = d.get("players", [])
	for i in mini(pd.size(), boot.players.size()):
		var p: PlayerRig = boot.players[i]
		var e: Dictionary = pd[i]
		if p.seat != null:
			p.exit_vehicle()
		if not saved_port.is_empty() and p.crane != null:
			p.set_crane_cab(null, p.global_transform, true)
		p.global_position = _to_v(e.get("pos", []), p.global_position)
		if Mountain.on_it(p.global_position.x, p.global_position.z) > 0.0:      # from before the mountain
			p.global_position.y = maxf(p.global_position.y, Landscape.ground(p.global_position.x, p.global_position.z))
		p.yaw = float(e.get("yaw", 0.0))
		if not saved_port.is_empty() and saved_port.crane.driver == i:
			p.set_crane_cab(harbour.get_node("HarbourCrane"), Transform3D(Basis(Vector3.UP, p.yaw), p.global_position), true)
		p.pitch = float(e.get("pitch", 0.0))
		p.flashlight_seconds = float(e.get("torch_seconds", p.flashlight_seconds))
		p.has_binoculars = bool(e.get("binoculars", p.has_binoculars))
		p.phone_battery = 0.16 if (Plant.on("p8_reload_resets_bat") and i == 1) else float(e.get("phone_battery", 1.0))
		p._dead_beeped = p.phone_battery <= 0.001
		p.set_phone_open(false)
		p.cancel_phone_charging(false)
		p.flashlight.visible = bool(e.get("torch_on", false)) and p.flashlight_seconds > 0.0
		p.beam.visible = p.flashlight.visible
		p.velocity = Vector3.ZERO
		p.reset_physics_interpolation()
		var role: String = e.get("seat", "")
		if role != "":
			p.enter_seat(c, c.seat_nodes[role], role)

	# Naresh, where he was (or on the bench if that was somewhere bad); a save
	# from before he was found has no Naresh in it
	var nd: Dictionary = d.get("naresh", {})
	if not nd.is_empty():
		if boot.naresh == null or not is_instance_valid(boot.naresh):
			boot.naresh = Naresh.spawn(boot.world, c.global_position + Vector3(3, 0, 0))
		boot.naresh.load_state(nd, boot.players, c)
		if saved_port.has("plan"):
			boot._restore_orders(saved_port.plan)
	elif boot.gym == "" and boot.naresh != null and is_instance_valid(boot.naresh):
		boot.naresh.queue_free()
		boot.naresh = null
	if saved_port.has("bench"):
		harbour.get_node("TogetherSeat").load_state(saved_port.bench, boot.players)
	if saved_port.has("basket"):
		harbour.get_node("PersonnelBasket").load_state(saved_port.basket, boot.players)
	boot.get_tree().call_group("salt_pans", "load_ride", d.get("salt_ride", {}), boot.players)
	boot.get_tree().call_group("estuary_boat_bridge", "load_bridge", d.get("estuary", {}), boot.players)
	boot.get_tree().call_group("rail_tunnel", "load_tunnel", d.get("rail_tunnel", {}))
	boot.get_tree().call_group("call_home", "load_mast", d.get("call_home", {}))
	# #7 (job 4): after everything is back, a mid-puzzle watchtower save resets the puzzle itself (CoastWatch.after_load)
	boot.get_tree().call_group("coast_watch", "after_load", d)
	# #9 (Q7): a mid-puzzle Five Roses save resets open roses & live seal while preserving brushed sand carvings
	boot.get_tree().call_group("roses", "after_load", boot.story)
	# #10 (Q6=A): a mid-shut-in save cleanly places players outside Bessi Stores and resets the shut-in
	boot.get_tree().call_group("bessi_tasks", "after_load", boot.story)


static func _make_item(e: Dictionary) -> Carryable:
	var red := String(e.get("name", "")).begins_with("WinterWheel")
	match e.get("kind", ""):
		"fuel_can":
			return FuelCan.create(float(e.get("litres", FuelCan.CAPACITY)))
		"coolant":
			var j: CoolantJug = LeakyCan.new() if String(e.get("name", "")).begins_with("LeakyOilCan") else CoolantJug.new()
			j.litres = float(e.get("litres", CoolantJug.CAPACITY))
			return j
		"crate":
			return Crate.new()
		"spare_wheel":
			return SpareWheel.called(SpareWheel.new(), "Wheel", red)
		"flat_wheel":
			return SpareWheel.called(SpareWheel.make_flat(), "Wheel", red)
		"van_wheel":
			return SpareWheel.called(SpareWheel.make_van_wheel(), "Wheel", red)
		"jack":
			return preload("res://scripts/items/Jack.gd").new()
		"wheel_brace":
			return preload("res://scripts/items/WheelBrace.gd").new()
		"batteries":
			return BatteryPack.new()
		"tape":
			return preload("res://scripts/items/TapeRoll.gd").new()
		"brake_kit":
			return preload("res://scripts/items/BrakeBox.gd").new()
	return null


# --- (de)serialising transforms --------------------------------------------------------

static func _v(v: Vector3) -> Array:
	return [v.x, v.y, v.z]


static func _to_v(a: Array, fallback: Vector3) -> Vector3:
	return Vector3(a[0], a[1], a[2]) if a.size() == 3 else fallback


static func _xf(t: Transform3D) -> Array:
	var q := t.basis.get_rotation_quaternion()
	return [t.origin.x, t.origin.y, t.origin.z, q.x, q.y, q.z, q.w]


static func _to_xf(a: Array, fallback: Transform3D) -> Transform3D:
	if a.size() != 7:
		return fallback
	return Transform3D(Basis(Quaternion(a[3], a[4], a[5], a[6])), Vector3(a[0], a[1], a[2]))
