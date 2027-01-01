extends RefCounted
## Skip to a moment of the story, or try one mechanism (the user, 2027-01-01: "so I don't waste time, I just want to test what
## we are building"). The F1 menu's first two tabs (DevMenu) and "Skip to" on the title (Boot) both come here.
## Every one starts a new world and then sets what playing up to there would have left behind, so nothing of the game before
## stays, whatever was done in it. (No class_name: preload it.)

## The story's own, in its order: [id, name, who has the keyboard when one person plays alone, what it is].
const JUMPS := [
	["drive_off", "After the tutorial", 0, "The van is whole, its tools and the can of petrol are on board. P1 stands beside it at home, P2 is at their house.\n\nDrive to the petrol station."],
	["past_jam", "After the first traffic", 0, "P1 sits in the van on the lane, the first jam behind them, the town ahead."],
	["fuelled", "After the fuel station", 0, "P1 sits in the van at the station, the tank full, everything on board.\n\nDrive to P2's house. The second jam, the mountain and the nails are still to come."],
	["before_nails", "Just before the nails", 0, "P1 sits in the van on the mountain road.\n\nDrive on, and it happens."],
	["flat", "Flat tyre", 0, "The accident is over. P1 stands by the van with the flat, P2 is in the yard behind the house and has the message about the wheel."],
	["p2_ready", "P2 gets ready", 1, "P2 stands at the front door, nothing collected yet. P1 is still at the station with a full tank."],
	["together", "Both in the van", -1, "The good wheel is on, P2's things are on board, both sit in the van past P2's house.\n\nDrive to the windmill."],
]

## One line for each mechanism: [id, name, its own small map or "" for the mountain, where both stand, what they look at (x, z),
## what else has to be made ready ("" or a function below), what it is]. A small map puts the players where it wants them.
## On the mountain: what lives from the long way down, the road's cars and the echo of the far side.
const TRIES := [
	["tub", "Bathtub", "", Mountain.RUN[0] + Vector2(2.5, 1.0), Mountain.RUN[0] + Vector2(0, 9.5), "", "Down the long slide, over the road three times.\n\nOn the mountain: the slide and the cars it flies over are the fun of it."],
	["lift", "Cable lift", "", Mountain.LIFT[0] + Vector2(1.5, -7.0), Mountain.LIFT[0], "", "The old lift beside the slide. Pull the lever, get in.\n\nOn the mountain: it hangs over the slope and the road."],
	["ball", "Giant snowball", "", Mountain.LOOKOUT + Vector2(0.5, -1.2), Mountain.LOOKOUT + Vector2(0.9, 2.2), "", "Push a lump off the lookout and watch it grow.\n\nOn the mountain: it needs the whole way down, and somebody to hit."],
	["seat", "Seat toys in the van", "traffic_yard", Vector2.ZERO, Vector2.ZERO, "_in_the_seats", "Both sit in the van: window, flask, misty glass, the driver's buttons.\n\nA small map with a road and cars."],
	["wheel", "The wheel", "wheel", Vector2.ZERO, Vector2.ZERO, "_flat_below", "P2 stands at the store with the good wheel on top of a hill, P1 at the van with the flat at its foot. Fetch it, roll it, change it.\n\nA small map."],
	["echo", "Echo", "", Mountain.LOOKOUT + Vector2(-3.5, -1.5), Mountain.LOOKOUT + Vector2(-3.5, 60.0), "", "Whistle from the lookout, the far side answers twice.\n\nOn the mountain: it is the mountain that answers."],
]

const NAILS_AT := 20.0            ## m from Roadworks.AT: where the nails lie when it has happened
const BEFORE_NAILS := -230.0      ## m from there: the truck comes round out of sight, and meets the van
const KEEPS_LEFT := 1.8           ## m from the lane's middle

static var pending := ""          ## what the world that is being built is for
static var _view := {}            ## how the screen was shared, and who had the keyboard


static func jump_names() -> Array:
	return JUMPS.map(func(j: Array) -> String: return j[1])


static func _of(list: Array, id: String) -> Array:
	for e: Array in list:
		if e[0] == id:
			return e
	return []


## Start the world for it. False: not now.
static func go(boot: Boot, id: String) -> bool:
	var t := _of(TRIES, id)
	if (t.is_empty() and _of(JUMPS, id).is_empty()) or boot.has_node("NetCoop") or boot.menu == "loading":
		return false
	_view = {"layout": boot.layout, "owner": boot.kbm_owner} if boot.started else {}
	pending = id
	Boot.gym_request = String(t[2]) if not t.is_empty() else ""
	boot.reload_with_loading("Getting it ready...")
	return true


## The world stands (Boot, at the end of its start; the loading page is still up).
static func land(boot: Boot) -> void:
	var id := pending
	pending = ""
	for k in 3:                                  # the ground can be felt from the second tick on
		await boot.get_tree().physics_frame
	var owner: int = _view.get("owner", boot.kbm_owner)
	var t := _of(TRIES, id)
	if t.is_empty():
		_story_at(boot, id)
		var who: int = _of(JUMPS, id)[2]
		owner = who if who >= 0 else owner
	else:
		if t[2] == "":
			_story_at(boot, "fuelled")
			_stand(boot, t[3], t[4])
		if t[5] != "":
			_ready_for(boot, t[5])
	if boot.keyboard_shared():
		boot._find_keyboard(owner)
	boot._set_layout(_view.get("layout", boot.layout))
	for p: PlayerRig in boot.players:
		p.clear_messages()
		p.reset_physics_interpolation()
	boot.camper.reset_physics_interpolation()
	boot.story.objective_changed.emit()
	boot._in_game()
	for d in boot.devices:
		if d.active:
			d.take_over()                        # the Enter that picked it does nothing in the game
	print("[skip] %s, steps %s, van at %s" % [id, boot.story.opening_steps, boot.camper.global_position])


# --- the story ------------------------------------------------------------------------

## As if played up to there. Each moment has all of the ones before it.
static func _story_at(boot: Boot, id: String) -> void:
	var st: Story = boot.story
	var c: Camper = boot.camper
	var far := JUMPS.map(func(j: Array) -> String: return j[0]).find(id)
	var p1: PlayerRig = boot.players[0]
	var p2: PlayerRig = boot.players[1]
	var house := boot.world.get_node("P2Home") as HouseInterior
	var lane: Route = boot.builder.network.road("home_lane")
	# the tutorial: the wheel on, the hose mended, tools, tape and the half can of petrol on board
	boot.get_tree().call_group("home_start", "make_ready")
	var nuts := boot.world.find_child("NutTray", true, false) as Node3D
	if nuts != null:
		for n in nuts.get_children():
			(n as Node3D).visible = n.name == "Tin"
	var tape := boot.world.find_child("HomeTape", true, false) as Carryable
	if tape != null:
		c.tyre.put_tool(tape, "store")
	var can := boot.world.find_child("FuelCan_home_can", true, false) as FuelCan
	if can != null:
		can.stow(c.storage_slots[0])
	var used := boot.world.find_child("HomeJug", true, false) as CoolantJug
	if used != null:                             # its coolant is in the van
		used.litres = 0.0
		used._update_mass()
		used._refresh_prompt()
	st.mark_phone_read(0, st.phone_threads[0])
	st.opening_steps[0] = 1
	if far == 0:
		boot.dev_menu._beside_van()
		return
	# the first jam
	st.flags["knot_drive"] = true
	st.flags["knot_seen"] = true
	if far == 1:
		_on_lane(boot, KnotEvents.HOME_AT + 75, true)
		_sit(p1, c, "driver")
		return
	# the station: its can stands empty by the van
	st.flags["town_fuel_filled"] = true
	st.flags["station_thought"] = true
	c.fuel = Camper.FUEL_CAPACITY
	st.opening_steps[0] = 2
	var station := boot.world.get_node("TownFuel") as TownFuel
	if far in [2, 5]:
		st.flags["town_door"] = true
		station.can.litres = 0.0
		station.can._update_mass()
		station.can._refresh_prompt()
		_van_at_station(boot, station, lane)
		_sit(p1, c, "driver")
		if far == 5:
			st.mark_phone_read(1, st.phone_threads[1])
			st.opening_steps[1] = 1
			_open_house(house, false)
			_face(p2, house.to_global(Vector3(0.0, 0.2, 5.4)), house.to_global(Vector3(0, 0, 30)))
		return
	# the second jam
	st.flags["knot_" + KnotEvents.FIRST] = true
	st.opening_steps[0] = 3
	st.flags["opening_puncture_armed"] = true
	if far == 3:
		_on_lane(boot, Roadworks.AT + int(BEFORE_NAILS / Route.SAMPLE_SPACING), true)
		_sit(p1, c, "driver")
		return
	# the nails
	st.flags["opening_puncture_done"] = true
	st.flags["nails_at"] = NAILS_AT
	(boot.world.get_node("RoadworksNails") as NailAccident).place(NAILS_AT)
	st.mark_phone_read(1, st.phone_threads[1])
	st.opening_steps[1] = 2
	_open_house(house, true)
	p2.flashlight_seconds = 600.0
	if far == 4:
		_on_lane(boot, Roadworks.AT + int((NAILS_AT + Roadworks.DEEP + 16.0) / Route.SAMPLE_SPACING), false)
		c.flat_drags = true
		c.flat_left = true
		c.tyre_flat = true
		c.refresh_tyre_visuals()
		_face(p1, c.to_global(Vector3(-2.6, 0, -2.6)), c.to_global(Vector3(-0.9, 0, -1.9)))
		_face(p2, house.to_global(Vector3(0, 0, -7.5)), house.to_global(Vector3(20, 0, -7.5)))
		return                                   # the story itself sends P2 the message about the wheel
	# the winter wheel on the van, the old one on its back door, P2's things on board: the story itself ends the opening
	var store := boot.world.find_child("WinterStore", true, false) as WinterStore
	if store != null and is_instance_valid(store.wheel):
		store.wheel.queue_free()
	c.flat_left = true
	c.tyre.red_on = c.flat_index()
	c.tyre.flat_on_back = true
	c.tyre._changed()
	c.refresh_tyre_visuals()
	house.fuel_can.litres = HouseInterior.HOME_FUEL * 0.95
	house.fuel_can._update_mass()
	house.fuel_can._refresh_prompt()
	house.fuel_can.stow(c.storage_slots[1])
	house.coolant_jug.stow(c.storage_slots[2])
	boot.map_state.holder = 1
	st.opening_steps = [5, 5]
	var gate: Vector3 = boot.builder.poi["p2_gate"]
	_on_lane(boot, int(lane.nearest(gate.x, gate.z)["index"]) + 14, true)
	_sit(p1, c, "driver")
	_sit(p2, c, "passenger")


static func _open_house(house: HouseInterior, batteries: bool) -> void:
	var d := house.to_dict()
	d["front_open"] = true
	d["shed_open"] = batteries
	d["drawer_open"] = batteries
	if batteries:
		d["drum_litres"] = 0.0 if house.fuel_can.litres > 0.0 else d["drum_litres"]
	house.from_dict(d)


# --- putting things there ---------------------------------------------------------------

static func _sit(p: PlayerRig, c: Camper, role: String) -> void:
	if p.seat == null:
		p.enter_seat(c, c.seat_nodes[role], role)


## On their feet near `at`, looking at `to`.
static func _face(p: PlayerRig, at: Vector3, to: Vector3) -> void:
	if p.seat != null:
		p.exit_vehicle()
	var menu := p.get_tree().current_scene.get("dev_menu") as DevMenu
	p.global_position = menu.safe_spot(at)
	var d := to - p.global_position
	p.yaw = atan2(-d.x, -d.z)
	p.rotation.y = p.yaw
	p.pitch = clampf(atan2(d.y - 1.5, Vector2(d.x, d.z).length()), -0.6, 0.3)
	p.velocity = Vector3.ZERO
	p.reset_physics_interpolation()


static func _stand(boot: Boot, from: Vector2, at: Vector2) -> void:
	var a := Vector3(from.x, Landscape.ground(from.x, from.y), from.y)
	var b := Vector3(at.x, Landscape.ground(at.x, at.y), at.y)
	var side := (b - a).cross(Vector3.UP)
	side.y = 0.0
	side = side.normalized() * 0.8
	_face(boot.players[0], a - side, b)
	_face(boot.players[1], a + side, b)


## In its own half of the lane at that sample, handbrake on, nobody else where it stands.
static func _on_lane(boot: Boot, i: int, running: bool) -> void:
	var lane: Route = boot.builder.network.road("home_lane")
	var f := lane.forward(i)
	var at := lane.point(i) - lane.right(i) * KEEPS_LEFT
	_clear(boot, at)
	_van(boot.camper, Transform3D(Basis.looking_at(f, Vector3.UP), at + Vector3.UP * 0.9))
	boot.camper.engine_on = running


static func _van_at_station(boot: Boot, station: TownFuel, lane: Route) -> void:
	var at := station.to_global(Vector3(0, 0, 4.0))
	var f := lane.forward(int(lane.nearest(at.x, at.z)["index"]))
	at.y = Landscape.ground(at.x, at.z) + 0.9
	_clear(boot, at)
	_van(boot.camper, Transform3D(Basis.looking_at(Vector3(f.x, 0, f.z), Vector3.UP), at))
	var by := boot.camper.to_global(Vector3(-2.2, 0, 2.4))
	by.y = Landscape.ground(by.x, by.z) + 0.1
	station.can.put_back(Transform3D(Basis(Vector3.UP, 0.6), by))


static func _van(c: Camper, at: Transform3D) -> void:
	c.freeze = false
	c.global_transform = at
	c.linear_velocity = Vector3.ZERO
	c.angular_velocity = Vector3.ZERO
	c.set_parking_brake(true)
	c.snap_visuals()


static func _clear(boot: Boot, at: Vector3) -> void:
	var tr: Traffic = boot.builder.traffic
	for e in tr.entries:
		var k: TrafficCar = e["car"]
		if k.active and k._pos.distance_to(at) < 30.0:
			k.put_away(tr.turnings["home"], 300.0)


# --- the small maps ----------------------------------------------------------------------

static func _ready_for(boot: Boot, what: String) -> void:
	match what:
		"_in_the_seats": _in_the_seats(boot)
		"_flat_below": _flat_below(boot)
		_: push_error("SkipTo: no '%s'" % what)


static func _in_the_seats(boot: Boot) -> void:
	_sit(boot.players[0], boot.camper, "driver")
	_sit(boot.players[1], boot.camper, "passenger")
	boot.camper.engine_on = true


static func _flat_below(boot: Boot) -> void:
	var c: Camper = boot.camper
	var store := boot.world.find_child("WinterStore", true, false) as WinterStore
	WinterStore.lay_wheel(boot.world)
	c.spare_available = false
	c.flat_left = true
	c.tyre_flat = true
	c.refresh_tyre_visuals()
	_face(boot.players[0], c.to_global(Vector3(-2.6, 0, -2.6)), c.to_global(Vector3(-0.9, 0, -1.9)))
	_face(boot.players[1], store.to_global(Vector3(1.0, 0, 2.2)), store.wheel.global_position - Vector3.UP * 0.3)
