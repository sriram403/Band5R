class_name Story
extends Node

## Shared story progress: the current objective, its hint, and the one-off
## story beats (letters, old texts from Naresh) that fire as the players
## travel. One instance per session; both HUDs read from it, and `flags` is
## what the save system stores.

signal objective_changed

var boot: Node
var flags: Dictionary = {}          ## story facts: "letter_read", "text_j1", ...
var fragments := 0                  ## Memory Fragments held (3 make a Memory Rose)
var collected: Array = []           ## ids of fragments already picked up
## Naresh's notes read so far, in order: [{"id", "text"}] (the journal's
## second page; `NareshNote`)
var notes: Array = []
var roses_spent := 0                ## Memory Roses used up by saving
var index := 0                      ## current objective
var _t := 0.0
var opening_mode := false
var opening_steps := [0, 0]
var phone_threads := [[], []]
var phone_seen := [0, 0]
## Naresh's photo (E3): a snapshot taken by Bessi.gd; not saved (retaken on load)
var photo_texture: Texture2D = null

const HOME_START := preload("res://scripts/world/HomeStart.gd")
const P1_OPENING := [
	["Read the message from Naresh's mother (Up arrow / D-pad right)", "The phone opens with the up arrow or D-pad right. Messages arrive by themselves."],
	["Start the van and drive to the petrol station in town", "The fuel lamp is on. Q / D-pad up starts the engine; release the handbrake before driving."],
	["Find petrol at the station and get it into the van", "The pumps are frozen and the shop is shut. Somebody may have left a can inside: get in and have a look round. The van's filler is on its left side, towards the back: hold E / X there with a can in your hands."],
	["Drive on to P2", "Along the lane, out of town and up the mountain. P2's house stands at the top, above the road."],
	["Find a good wheel and fit it", "The jack and the brace hang on the back doors, but there is no spare. P2 has a winter wheel, in the shed in the wood behind the house: right above you, you can walk up. The van won't climb on a flat."],
	["Meet P2", "Down at the road or up at the house. The drive is steep: Space or B sets the handbrake."],
	["Take P2's fuel can and coolant jug along, if you like", "They stand in the shed. Carry each to the rear rack and press E / X. Cans fit any slot; the jug only fits the right-hand one."],
	["Wait for P2, then set off together", "Both of you need to be in the van before the shared journey begins."],
]
const P2_OPENING := [
	["Read the message from Naresh's mother (Up arrow / D-pad right)", "The up arrow or D-pad right opens your read-only phone."],
	["Find batteries in the kitchen drawer and fit them", "The torch is dead. Open the kitchen drawer with E / X, carry the batteries and press F / Y."],
	["Open the shed and get what petrol is left into the red can", "The shed stands in the wood: through the gate behind the house and along the path. Carry the empty can to the drum and hold E / X. The drum is nearly dry: it gives about half a can."],
	["Take the paper map from the desk upstairs", "It's on the desk in the upstairs room. There's only the one map: whoever has it opens it with M (D-pad down); the other has to take it off them."],
	["Watch for P1's van", "The upstairs window looks out over the lane. Or go down to the road and get in there."],
	["Take the can and the coolant jug along, if you like", "Both are in the shed. Stow them on P1's van. The jug only fits the rack's right-hand slot."],
	["Get into the van with P1", "Wherever the van stands."],
]

## #7 the coast watchtower (spec L9 / L10): the hints. Keys name both devices, "(keyboard / pad)", as every text does
## (`t_hud_text`'s key scan); planted `tower_keys_kb`: keyboard keys only.
const TOWER_HINT := "It walks round the tower and looks out at each corner, never back the way it came. Move when its back is to you: one peeks and says go, the other moves, then swap. One up the ramp at a time: two on it and it creaks. Mind the gulls on the rail. The boxes by the road: keep still when it looks."
const TOWER_HINT_KB := "It walks round the tower and looks out at each corner. Keep low (Ctrl) and peek (hold RMB). One up the ramp at a time: two on it and it creaks."
const STAMP_HINT := "One looks through the binoculars (hold RMB / LT): the white lighthouse stands on the rocks at the north end of Bessi beach. It isn't on the map: tell the one with the map where it is, against the shore and the roads. Open the map (M / D-Down), zoom in (wheel / Y) and stick the napin on it (LMB / A)."
const STAMP_HINT_KB := "One looks through the binoculars (hold RMB): the white lighthouse stands on the rocks. Open the map (M), zoom in (wheel) and stick the napin on it (LMB)."

## Objectives in order. `done` is checked a few times a second.
var objectives: Array = []


func setup(b: Node) -> void:
	boot = b
	if b.gym != "":
		objectives = [{"id": "gym", "text": "GYM: %s  -  F1 test menu" % b.gym,
			"hint": "A test map. F1 opens the test menu: add things, bring the van, back to the game.",
			"done": func(): return false}]
		return
	objectives = [
		{"id": "read_letter", "text": "Read the note on the porch",
			"hint": "The homestead porch, right by where you start. Look at the paper on the crate and press E / X.",
			"done": func(): return flags.has("letter_read")},
		{"id": "spare_can", "text": "Take the spare fuel can and stow it on the van's rack",
			"hint": "The red can is by the garage door. Pick it up (E / X), carry it to the back of the van and stow it on the rack (E / X). The van is low on fuel.",
			"done": func(): return _can_on_rack() or boot.camper.fuel >= 40.0},
		{"id": "to_windmill", "text": "Drive up the lane to the windmill",
			"hint": "Driver's door is on the left of the van. Q / D-pad up starts the engine, W / RT to go. The windmill is where the lane ends.",
			"done": func(): return _van_near("windmill_gate", 45.0) or _van_near("j1", 45.0)},
		{"id": "windmill", "text": "The junction gate has no power. Get the windmill turning",
			"hint": "Naresh's note on the starter lever: \"Hold it down till she catches the wind, don't let go. The footings are cracked and the legs walk when she spins up. Head-butt them back (G / RB). Works every time.\" One holds the lever (E / X) and watches the legs; the other runs to whichever leg slides and butts it back.",
			"done": func(): return flags.has("windmill_power") or _van_near("j2", 70.0)},
		{"id": "napin", "text": "The ladder's down: climb the windmill",
			"hint": "Up the rope ladder at the back of the windmill (E / X, then forward) to the walkway by the fan. There's a chest up there. Come down the same way (look at the top of the ladder, E / X, then back).",
			"done": func(): return flags.has("napin") or _van_near("j2", 70.0)},
		{"id": "choose_road", "text": "Pick a road to Bessi: Valley Road or Ridge Track",
			"hint": "Both reach Last Fuel. The ridge track is shorter but steep - watch the temperature gauge. The signpost and your map (M / D-pad down) help.",
			"done": func(): return _van_near("j2", 70.0)},
		{"id": "refuel", "text": "Top up the tank - the pumps at Last Fuel are dead",
			"hint": "Cans are stashed behind the kiosk. Not all of them are full: an empty can is light, a full one is a lug. Pour at the filler on the van's left side.",
			"done": func(): return boot.camper.fuel >= 40.0},
		{"id": "pump_road", "text": "Follow Pump House Road north toward the river",
			"hint": "The board at Last Fuel shows the way: north past the water works to the old bridge. Bessi is across the river.",
			"done": func(): return boot.camper.coolant_leak or flags.has("leak_fixed")},
		{"id": "coolant", "text": "The engine is boiling! Get coolant from the water works",
			"hint": "From Naresh's notes at the water works: \"LOCKED. Key's up the water tower, on the walkway round the top.\" \"One push every time the handle comes back up. Keep the needle in the GREEN. Water to the BLUE tank. Whoever's at the valves tells you how the tanks look. NEVER let them turn a valve while you pump.\" \"Coolant comes out at the tap once the blue tank's full. Bring your own can.\"",
			"done": func(): return _station_solved() or flags.has("leak_fixed")},
		{"id": "pour_coolant", "text": "Pour the coolant into the van's radiator",
			"hint": "Naresh's note on the tap: \"Coolant comes out here once the blue tank's full. Bring your own can.\" Fill the coolant jug (P2's, on the van's rack) at the blue tank's brass tap, carry it to the front of the van and hold E / X at the grille.",
			"done": func(): return flags.has("leak_fixed")},
		{"id": "to_bridge", "text": "Carry on north to the old bridge",
			"hint": "Pump House Road continues past the water works to the river crossing. Follow the lit poles.",
			"done": func(): return _van_near("ramp_approach", 45.0)},
		{"id": "bridge", "text": "The bridge is gone, but someone left a ramp. Get the van over",
			"hint": "Naresh's note on the post by the ramp: \"My friend said 60 was plenty. It was. Mostly.\" Back up the road for a long run-up and keep your foot down.",
			"done": func(): return flags.has("ramp_jumped")},
		{"id": "wheel", "text": "Your wheel went through the hut's shutter. Get it back on",
			"hint": "The hut's door is bolted from inside and the shutter is high. Stand the crate under it; one crouches on the crate (Ctrl / B), the other jumps up off their back. Slide the bolt, take the wheel and the new nuts from the toolbox. At the van: handbrake on, set the jack, fit the wheel, lower the jack.",
			"done": func(): return not boot.camper.wheel_off},
		{"id": "cross", "text": "Cross the river and drive on to the ghat road",
			"hint": "Over the bridge, Pump House Road runs on to the junction at the foot of the hills.",
			"done": func(): return _van_near("j3", 60.0)},
		{"id": "ghat", "text": "Up the ghat road to the pass. Fog on the hairpins",
			"hint": "Passenger: swing the nav to your side (N / pad A) and it reads out pace notes for the bends ahead - call them to the driver, who can hardly see.",
			"done": func(): return _van_near("ghat_pass", 50.0) or flags.has("first_attack")},
		{"id": "hide_van", "text": "Something has seen the van. Hide it until it loses interest",
			"hint": "You can't drive away from it: the needle climbs while it's interested, and the engine will boil. When it stops: handbrake, both out, hold E / X at a back corner each to pull the tarp over the van. Then get in and keep still and quiet until it gives up.",
			"done": func(): return flags.has("first_attack_over")},
		{"id": "ghat_fix", "text": "The radiator boiled dry. Fill it, then on over the pass",
			"hint": "Coolant from the rack, if you have some. If not, plain water works: there are spring pipes on the bends below, each with an old steel pot. Wait until the hissing stops before you open the radiator cap.",
			"done": func(): return not boot.camper.boiled_dry and boot.camper.engine_on},
		{"id": "to_tower", "text": "Over the pass towards the sea: stop at the coast watchtower",
			"hint": "Beach Road runs down from the pass. The watchtower stands off the road on the left, high on its legs. From up there you'd see the whole coast.",
			"done": func(): return _near_on_foot("coast_tower", 100.0) or _van_near("coast_tower", 100.0)},
		{"id": "tower", "text": "Something paces round the watchtower. Get up it without being seen",
			"hint": TOWER_HINT_KB if Plant.on("tower_keys_kb") else TOWER_HINT,
			"done": func(): return _on_deck("coast_tower_deck")},
		{"id": "stamp_beach", "text": "From the top: find the lighthouse at Bessi and put the napin on it",
			"hint": STAMP_HINT_KB if Plant.on("tower_keys_kb") else STAMP_HINT,
			# #7 L9: the watchtower judges the pin (the lighthouse, on the sand, both up, the other one found it)
			"done": func(): return flags.has("tower_done")},
		{"id": "to_beach", "text": "Down to Bessi beach",
			"hint": "Down the Beach Road to the loop round the rose-shaped hill, then east to the sea: the promenade with the stalls.",
			"done": func(): return _near_on_foot("beach", 90.0) or _near_on_foot("photo_spot", 60.0) \
				or (_near_on_foot("lighthouse", 120.0) and not Plant.on("to_beach_old"))},
		{"id": "photo", "text": "Find where Naresh's photo was taken",
			"hint": "Only P2 has the photo (up arrow / D-Right): it is in the chat, right arrow / A looks closer, and the camera is on the phone's first page. Check Naresh's note at the radio chai stall. Several kiosks and masted boats look alike: scout up close, step onto the stone ledge so the lighthouse lamp sits right on the memorial spire, and guide your partner to stand still right where Naresh stood in the frame. Low battery? Plug into the van's dashboard charger.",
			"done": func(): return flags.has("photo_spot")},
		{"id": "roses", "text": "Wake the Five Roses",
			"hint": "\"Five stops from our road here, carved in stone. Brush the sand off with E / X, stand on a stone seal to wake it, and keep it held down while your partner catches the next before the mist surges. Lost in the smoke? Tag a stone (T / RT) or whistle (Q / L3).\"",
			"done": func(): return int(flags.get("roses_open", 0)) >= 5},
		{"id": "naresh", "text": "Someone is sitting in the fifth rose",
			"hint": "Go up to it.",
			"done": func(): return flags.has("naresh_met")},
		{"id": "look_around", "text": "Naresh is packing up. Look around while he does",
			"hint": "His camp is in the fifth rose, on the plaza. Have a look at what's there (E / X).",
			"done": func(): return flags.has("packed")},
		{"id": "batteries", "text": "Torch batteries for the dark road: in the store with the heavy shutter",
			"hint": "Bessi Stores on the promenade. Ask Naresh to hold the outside chain pulley (V / D-pad up on the chain: Hold the shutter), then both crouch under (Ctrl / B). When he shuts you in for chai, read the wall recipe card, ask him his taste through the barred window (E / X), boil the pot on the stove — turn it off before it boils over! — and pass a cup through the bars. Bad tea? Whistle (Q / L3) to call him back! Then carry the battery crate out together to the loading bench.",
			"done": func(): return flags.has("batteries_got")},
		{"id": "drum", "text": "Fuel for the coast road: the drum under the upturned boat",
			"hint": "On the sand by the water, read Naresh's note on the fisherman's crate. Untie the bow mooring rope (E / X), brush away the wet sand berm on the sea side (E / X), lean on or wedge the wooden pry-beam (E / X or V / D-pad up for Naresh) to tuck all three palm rollers under the hull, then have Naresh push (V / D-pad up on the boat) and heave together on a rising wave. Watch which side he goes to! Once the drum is free, roll it (G / RB) or carry it up to the van and pour at least 20 L into the fuel filler.",
			"done": func(): return flags.has("drum_free") and (flags.has("boat_van_fuelled") or Plant.on("b11_no_fuel_gate"))},
		{"id": "storm", "text": "The storm is coming. Everyone in the van, north on the coast road",
			"hint": "Naresh too: have him follow you and he gets in the back, or V / D-pad up on the van (Get in the back). The coast road leaves the loop going north, past the lighthouse.",
			"done": func(): return flags.has("storm_on") and _north_with_naresh()},
		{"id": "end_e", "text": "North on the coast road",
			"hint": "The coast road leaves Bessi going north, past the lighthouse, to a fishing village.",
			"done": func(): return flags.has("fuel_low") or _van_near("fishing_village", 120.0)},
		# F3, the fishing village (design/RETURN.md decision 5)
		{"id": "village", "text": "Nearly out of fuel. The fishing village: the fuel's in the net shed",
			"hint": "The net shed is padlocked: look around it, and above it. Two of them pace the village and keep turning towards Naresh: send him away (V / D-pad up on the ground far off, the end of the jetty: Go and wait there), and call him back (V on him: Follow me) before one reaches him.",
			"done": func(): return flags.has("shed_open")},
		{"id": "fuel", "text": "Fuel into the van",
			"hint": "The heavy can's the full one. At the van: hold E / X at the fuel filler with the can in your hands.",
			"done": func(): return flags.has("mistake_done") or (boot.camper != null and boot.camper.fuel > 8.0)},
		{"id": "drive_on", "text": "North on the coast road",
			"hint": "On towards the salt pans.",
			"done": func(): return flags.has("stalled") or not flags.has("mistake_done")},
		{"id": "stalled", "text": "The van's dry. Pour the full can in yourself, quickly",
			"hint": "The full can's on the rack at the back. Hold E / X at the filler with it. Then get going.",
			"done": func(): return flags.has("stall_fixed") or not flags.has("mistake_done")},
		{"id": "end_f3", "text": "North on the coast road, to the salt pans",
			"hint": "The coast road runs on north along the shore.",
			"done": func(): return _van_near("salt_pans_start", 90.0)},
		# F4, the salt pans (R2): across the open ground without being seen
		{"id": "salt_pans", "text": "Open salt flats, and something on the old gantry watching the road",
			"hint": "Its gaze is the pale beam. Move while it looks away; stop behind a salt heap when it turns your way (the heap must be between you and it). Stopped in the open it sees you too, unless the tarp's on. The passenger can watch it; Naresh calls out, not always right.",
			"done": func(): return flags.has("pans_crossed")},
		{"id": "end_f4", "text": "North on the coast road, to the estuary bridge",
			"hint": "The coast road runs on north to where the river meets the sea.",
			"done": func(): return _van_near("swing_near", 60.0)},
		# F5, the estuary bridge (R3): the three-hand swing bridge
		{"id": "swing", "text": "The estuary bridge is swung open. Turn it back across",
			"hint": "A fishing boat is tied to the moving bridge. The wheels turn it either way. Follow the ropes to the landing. The little lever holds the bridge still." if SwingBridge.boat_crossing() else "On the near bank: two cranks and a brake lever. It only comes round while the brake is held off AND a crank is turned; let the brake go and the current swings it open again. Three pairs of hands: Naresh can hold the brake (V on the lever). Watch the tide gauge by the pier.",
			"done": func(): return flags.has("swing_locked")},
		{"id": "end_f5", "text": "Over the bridge and on, to the old rail tunnel",
			"hint": "The coast road turns inland, under Tunnel Hill.",
			"done": func(): return _van_near("tunnel_in", 70.0)},
		# F6, the old rail tunnel (R4): the flood gate and the dark gallery
		{"id": "tunnel", "text": "A flood gate is down across the road in the old rail tunnel",
			"hint": "Its winch is in the service gallery: the doors in the tunnel's right-hand wall. It's pitch dark and something walks it: it hears footsteps and sees a torch from far off. The arrows at the forks are painted: you need a light to read them. One holds the winch, the other drives through.",
			"done": func(): return flags.has("gate_through")},
		{"id": "end_f6", "text": "Out of the tunnel. Up to the radio mast on the hill",
			"hint": "The red and white mast on Radio Hill, above the road past the tunnel. No road goes up: park and walk.",
			"done": func(): return _player_near("mast_foot", 30.0)},
		# F7, the finale: point the dishes home
		{"id": "mast", "text": "Point the mast's three dishes, as the plaque says",
			"hint": "One climbs, one stays on the hill. The generator first: hold the choke, pull the cord. The desk turns the dishes either way and shows what they see. Quiet power is slow, loud power brings them. When the steel sings: the climber into the wire cage, someone on the earth switch. Naresh wants the radio." if CallHome.call_home() else "First the generator: one pulls the cord while the other holds the choke. It's loud: they'll come. The plaque names each dish's target; the red beacons mark them (climb the mast to see them all, and tag them). Each dish's crank turns it one way, round and round; the screen shows what it sees. Let go with it on its beacon and it locks.",
			"done": func(): return flags.has("mast_done")},
		{"id": "end_f7", "text": "Down to the van, and take Naresh home",
			"hint": "His home is on the ridge to the west, where the coast road ends.",
			"done": func(): return flags.has("naresh_home_done")},
		# F8: the drive home in the sun
		{"id": "drive_home", "text": "Home along the West Road",
			"hint": "The West Road runs south past the old watchtower (its Tower Road branch goes on to P2's). From the top you can see the whole way you came.",
			"done": func(): return flags.has("end_reached")},
		{"id": "the_end", "text": "The end of part one",
			"hint": "Thanks for playing.",
			"done": func(): return false},
	]
	if FishingVillage.use_harbour():
		objectives[index_of("village")] = {"id": "village", "text": "Fish truck blocking the coast road",
			"hint": "The rear axle has snapped. Get the van past the truck and back on the road north.",
			"done": _past_fish_truck}
		# Retain the old slots for saves, but pass straight through to end_f3.
		for id in DECOY_STEPS:
			objectives[index_of(id)]["done"] = func(): return true
	# Boot decides: a new game in the world (never a gym, never an older
	# play-test scenario, which expects the Milestone A start).
	if b.opening_run:
		begin_opening()


const DECOY_STEPS := ["fuel", "drive_on", "stalled"]

func _past_fish_truck() -> bool:
	var pos: Vector3 = boot.camper.global_position
	if pos.z >= -690.0:
		return false
	var road: Route = boot.builder.network.road("coast_road")
	return road.nearest(pos.x, pos.z)["dist"] <= Landscape.ROAD_HALF


func current() -> Dictionary:
	return objectives[mini(index, objectives.size() - 1)]


func objective_text(player_index := -1) -> String:
	if opening_mode:
		var who := maxi(player_index, 0)
		var s: Array = P1_OPENING if who == 0 else P2_OPENING
		if who == 0 and opening_steps[0] == 1 and HOME_START.goal(self) != "":
			return HOME_START.goal(self)
		return s[mini(opening_steps[who], s.size() - 1)][0]
	var st := _works()
	if st != null and not Plant.on("ww_goal_stuck"):
		return st.goal_text()
	return current()["text"]


func hint_text(player_index := -1) -> String:
	if not opening_mode and current()["id"] == "tunnel" and RailTunnel.last_lamp():
		return "Service gallery on the right. Listen to the lamp wheels and watch the slots. Try the rail and trace the bell wires. The gate winch needs a steady hand until the van clears."
	if opening_mode:
		var who := maxi(player_index, 0)
		var s: Array = P1_OPENING if who == 0 else P2_OPENING
		if who == 0 and opening_steps[0] == 1 and HOME_START.hint(self) != "":
			return HOME_START.hint(self)
		return s[mini(opening_steps[who], s.size() - 1)][1]
	# the water works while it is the goal: before the ramp down the road, whose hint reached into the pump house
	var st := _works()
	if st != null and not Plant.on("ww_hint_all"):
		return st.hint_step()
	# a place's own hint wins while you're there (#4, the lookout)
	if is_inside_tree():
		for n in get_tree().get_nodes_in_group("place_hint"):
			var ph := String(n.call("hint_for", player_index))
			if ph != "":
				return ph
	return current()["hint"]


## The water works while it is the goal: it words its own goal and hint, step by step.
func _works() -> CoolingStation:
	if opening_mode or not is_inside_tree() or not current()["id"] in ["coolant", "pour_coolant"]:
		return null
	return get_tree().get_first_node_in_group("cooling_station") as CoolingStation


func _physics_process(delta: float) -> void:
	if boot == null or not boot.started:
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.25
	if opening_mode:
		_opening_update()
		return
	# several can complete at once (e.g. the tank was already full)
	var advanced := false
	while index < objectives.size() - 1 and (objectives[index]["done"] as Callable).call():
		index += 1
		advanced = true
	if advanced:
		objective_changed.emit()
	_beats()


## Developer menu "skip": during the two-player opening, skip the rest of
## it (both players' steps, as if you'd met up at P2's house) and carry on at
## "drive to the windmill"; after it, the next objective in the chain.
func skip() -> void:
	_home_ready()
	if opening_mode:
		opening_steps = [P1_OPENING.size(), P2_OPENING.size()]
		flags["opening_skipped"] = true
		_opening_update()
		return
	index = mini(index + 1, objectives.size() - 1)
	objective_changed.emit()


## Developer menu: straight to objective `i` (ends the opening if it's on).
## Earlier objectives' flags are not faked: things they'd have set up (a
## solved puzzle) stay as they are in the world.
## Past the start the van has all its wheels.
func _home_ready() -> void:
	if int(flags.get("home_start", 3)) < 3:
		get_tree().call_group("home_start", "make_ready")


func jump_to(i: int) -> void:
	_home_ready()
	if opening_mode:
		opening_steps = [P1_OPENING.size(), P2_OPENING.size()]
		flags["opening_skipped"] = true
		_opening_update()
	index = clampi(i, 0, objectives.size() - 1)
	_bessi_state_for(String(objectives[index]["id"]))
	objective_changed.emit()


## Bessi's steps depend on each other's state (the roses up, him met): a
## jump there sets what the earlier steps would have, and a jump back before
## them puts it all away again, so the world matches the objective.
## Bessi and on (E, F3): a jump to one of these sets the flags of every step before it.
const BESSI_STEPS := ["photo", "roses", "naresh", "look_around", "batteries", "drum", "storm", "end_e",
	"village", "fuel", "drive_on", "stalled", "end_f3", "salt_pans", "end_f4", "swing", "end_f5", "tunnel", "end_f6", "mast", "end_f7", "drive_home", "the_end"]
const BESSI_FLAGS := ["photo_spot", "photo_battery_init", "photo_battery_restored", "roses_up", "roses_open", "rose_brushed_ramp", "rose_brushed_wave", "naresh_met", "packing", "packed",
	"n1_slip", "n1_tea_done", "batteries_got",
	"boat_rope_untied", "boat_sand_cleared", "boat_rollers_n", "boat_heaves", "boat_van_fuelled",
	"n2_wrong_done", "drum_free", "storm_on",
	"fuel_low", "key_got", "shed_open", "mistake_done", "stalled", "stall_fixed",
	"pans_seen", "pans_crossed", "swing_locked", "swing_waved", "gate_through",
	"gen_running", "dish_1", "dish_2", "dish_3", "mast_done",
	"naresh_home_done", "tracker", "tower_view", "end_reached", "flares_used"]

func _bessi_state_for(id: String) -> void:
	var k := BESSI_STEPS.find(id)
	if k < 0 and index > index_of("photo") and index_of("photo") >= 0:
		return                  # somewhere after Bessi (later milestones): leave it
	for f in BESSI_FLAGS:
		if f == "flares_used" and Plant.on("mast_flares_stay"):
			continue
		flags.erase(f)
	for f in flags.keys():
		if String(f).begins_with("seen_"):
			flags.erase(f)      # what they'd looked at in his camp
	# anyone at Bessi has come the way out: its one-off moments are behind
	# them (driving back over the ghat must not burst the hose or start the
	# first attack again)
	if k >= 0:
		for f in ["text_j1", "text_j2", "leak_started", "leak_fixed", "ghat_glimpse", "first_attack", "first_attack_over", "tower_seen"]:
			flags[f] = true
	if k >= 1:                  # the spot found
		flags["photo_spot"] = true
		flags["photo_sent"] = true
	if k >= 2:                  # the roses up and all open: the bloom comes down
		flags["roses_up"] = true
		flags["roses_open"] = 5
		flags["rose_brushed_ramp"] = true
		flags["rose_brushed_wave"] = true
	if k >= 3:
		flags["naresh_met"] = true
	if k >= 4:
		flags["packing"] = true
		flags["packed"] = true
	if k >= 5:
		flags["n1_slip"] = true
		flags["batteries_got"] = true
	if k >= 6:                  # the storm step: the drum found & van fuelled, the storm begun
		flags["boat_rope_untied"] = true
		flags["boat_sand_cleared"] = true
		flags["boat_rollers_n"] = 3
		flags["boat_heaves"] = 3
		flags["n2_wrong_done"] = true
		flags["drum_free"] = true
		flags["boat_van_fuelled"] = true
		flags["storm_on"] = true
	if k >= 8 and not FishingVillage.use_harbour():
		flags["fuel_low"] = true
	if k >= 9 and not FishingVillage.use_harbour():
		flags["key_got"] = true
		flags["shed_open"] = true
	if k >= 14:                 # F4: across the salt pans
		flags["pans_crossed"] = true
	if k >= 20:                 # F7: the dishes pointed
		flags["gen_running"] = true
		flags["dish_1"] = true
		flags["dish_2"] = true
		flags["dish_3"] = true
		flags["mast_done"] = true
	if k >= 21:                 # F8: he's home
		flags["naresh_home_done"] = true
	if k >= 18:                 # F6: through the tunnel
		flags["gate_through"] = true
	if k >= 16:                 # F5: the swing bridge shut
		flags["swing_locked"] = true
		flags["swing_waved"] = true
	if k >= 12 and not FishingVillage.use_harbour():
		flags["mistake_done"] = true
		flags["stalled"] = true
		flags["stall_fixed"] = true
	get_tree().call_group("roses", "match_story")
	get_tree().call_group("evidence", "match_story")
	get_tree().call_group("bessi_tasks", "match_story")
	get_tree().call_group("storm_front", "match_story")
	get_tree().call_group("fishing_village", "match_story")
	get_tree().call_group("salt_pans", "match_story")
	get_tree().call_group("swing_bridge", "match_story")
	get_tree().call_group("radio_mast", "match_story")
	get_tree().call_group("homecoming", "match_story")
	# Bessi is at dusk (you'd have walked onto the beach to get here)
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	if k >= 0 and mood != null and mood.value > 0.4:
		mood.set_now(0.4)


func begin_opening() -> void:
	opening_mode = true
	opening_steps = [0, 0]
	phone_threads = [[], []]
	phone_seen = [0, 0]
	flags["opening_started"] = true
	_texts_quiet = true               # these were there before you picked it up
	var windmill: Vector3 = boot.builder.poi["j1"]
	boot.map_state.reveal_around(Vector2(windmill.x, windmill.z), 140.0)
	_send_phone(0, "Naresh's mother", "He's gone. He hasn't answered in four days. Please find him and bring him home.")
	_send_phone(1, "Naresh's mother", "He's gone. He hasn't answered in four days. Please help find him.")
	_send_phone(0, "P2", "I'm free. Come get me. I'll get the gear ready.")
	_send_phone(1, "P1", "I'll come get you. Bring:", false, "gear")
	_texts_quiet = false
	objective_changed.emit()


func _send_phone(who: int, sender: String, body: String, photo := false, checklist := "") -> void:
	var msg := {"from": sender, "body": body}
	if photo:
		msg["photo"] = true
	if checklist != "":
		msg["checklist"] = checklist
	phone_threads[who].append(msg)
	if not _texts_quiet and boot != null and who < boot.players.size():
		# it lies in their pocket: whoever stands beside them hears it too
		Sfx.play3d(PING, boot.players[who].head.global_position, -6.0, 0.0, 1.5)


const PING := "bong"
const TEXT_MAX := 90              ## letters in a text the players write
var _texts_quiet := false


## What one player writes to the other. Marked as theirs: the story never waits for it to be read.
func send_text(from: int, body: String) -> bool:
	body = body.strip_edges().left(TEXT_MAX)
	if body == "":
		return false
	_send_phone(1 - from, "P%d" % (from + 1), body)
	phone_threads[1 - from].back()["typed"] = true
	return true


## A message as the phone shows it: P1's checklist ticks itself (S5) as each
## thing is done or on the van's rack.
func message_body(m: Dictionary) -> String:
	if String(m.get("checklist", "")) != "gear":
		return String(m["body"])
	var lines := [String(m["body"])]
	for item in gear_checklist():
		lines.append("%s %s" % ["[x]" if item[1] else "[  ]", item[0]])
	return "\n".join(lines)


## P1's list for P2 (the opening): [what, done]. Not blocking: the opening
## ends when you're both in the van, whatever's left behind.
func gear_checklist() -> Array:
	var house: HouseInterior = boot.world.get_node_or_null("P2Home") as HouseInterior if boot != null and boot.world != null else null
	var can := false
	var jug := false
	if boot != null and boot.camper != null:
		for slot in boot.camper.storage_slots:
			var item: Carryable = boot.camper.stowed_item(slot)
			if item != null:
				can = can or (item.name == "HouseFuelCan" and item.litres >= P2_CAN)
				jug = jug or item.name == "HouseCoolantJug"
	var batteries: bool = house != null and house.drawer_open and boot.players[1].flashlight_seconds > 0.0
	return [["the red fuel can, with what is left in the drum in the shed", can],
		["the white coolant jug from the shed", jug],
		["torch batteries (kitchen drawer)", batteries or opening_steps[1] >= 2]]


func checklist_sig() -> String:
	return str(gear_checklist())


func phone_text(who: int) -> String:
	var lines := []
	for msg in phone_threads[who]:
		lines.append("%s\n%s" % [msg["from"], msg["body"]])
	return "\n\n".join(lines)


## Texts not read yet, over all chats. Each text knows it itself ("seen"); phone_seen is for saves from before that.
func phone_unread(who: int) -> int:
	return PhonePanel.unseen(self, who)


## The story's own texts not read yet: what the players write to each other holds nothing up.
func story_unread(who: int) -> int:
	return PhonePanel.unseen(self, who, "", not Plant.on("typed_blocks"))


## These texts were on the screen: read. The other chats stay as they are.
func mark_phone_read(who: int, texts: Array) -> void:
	for m: Dictionary in (phone_threads[who] if Plant.on("phone_reads_all") else texts):
		m["seen"] = true
	var n := 0
	while n < phone_threads[who].size() and phone_threads[who][n].get("seen", false):
		n += 1
	phone_seen[who] = n


## P1 drives up to the town's petrol station with little left: a thought, so they know to stop. Not with petrol already
## along (List 17), and it goes once they are past, out or have some.
const STATION_NEAR := 100.0
const LOW := 12.0                 ## L
const CAN_COUNTS := 1.0           ## L in a can

func _wants_fuel(who: PlayerRig) -> bool:
	var van: Camper = boot.camper
	if van == null or van.driver != who or van.fuel >= LOW or not _van_near("town_fuel", STATION_NEAR):
		return false
	for n in get_tree().get_nodes_in_group("carryable"):
		var can := n as FuelCan
		if can != null and can.litres >= CAN_COUNTS and (not can.holders.is_empty() or can.global_position.distance_to(van.global_position) < 4.0):
			return false
	return true


func _station_thoughts() -> void:
	var who: PlayerRig = boot.camper.driver as PlayerRig if boot.camper != null else null
	if who == null or not boot.builder.poi.has("town_fuel") or flags.has("town_fuel_filled") or flags.has("station_thought") \
			or who.thought_t > 0.0 or not _wants_fuel(who):
		return
	flags["station_thought"] = true
	who.think("Maybe I should get some fuel here...", 4.0, "", _wants_fuel.bind(who))


func _opening_update() -> void:
	_station_thoughts()
	_wood_thoughts()
	var changed := false
	# getting in the van together at P2's house ends the opening, whatever
	# was left undone (the gear is a checklist, not a gate: the user, 2026-10-05)
	# and so does going on towards the windmill together with P1's jobs left out: it stayed open for ever (List 12)
	# wherever the van stands once the nails are behind them: P2 may come down to the road
	var together: bool = boot.players[0].seat != null and boot.players[1].seat != null
	if flags.has("opening_puncture_done") and boot.camper.tyre_flat and opening_steps[0] > 4 and opening_steps[0] < P1_OPENING.size():
		opening_steps[0] = 4             # they had met already when the tyre went
		changed = true
	if not boot.camper.tyre_flat and ((together and opening_steps[0] >= 5 and (_van_near("p2_home", 60.0) or flags.has("opening_puncture_done"))) \
			or _both_past_p2()):
		if opening_steps[0] < P1_OPENING.size() or opening_steps[1] < P2_OPENING.size():
			opening_steps = [P1_OPENING.size(), P2_OPENING.size()]
			changed = true
	for who in 2:
		var limit := P1_OPENING.size() if who == 0 else P2_OPENING.size()
		while opening_steps[who] < limit and _opening_done(who, opening_steps[who]):
			var finished: int = opening_steps[who]
			opening_steps[who] += 1
			changed = true
			if who == 0 and finished == 2:
				flags["opening_puncture_armed"] = true
			if who == 0 and finished == 3 and flags.has("opening_puncture_done"):
				if boot.players[1].global_position.distance_to(boot.camper.global_position) > 40.0:
					_send_phone(1, "P1", "Flat tyre! I'm on the road right under your house, and there's no spare on the van. That red winter wheel in your shed, is it any good? Bring it down!")
			if who == 1 and finished == 1:
				_send_phone(0, "P2", "Found the torch batteries. I'll get the can ready.")
			if who == 0 and finished == 5 and _van_near("p2_home", 30.0):
				_send_phone(1, "P1", "I'm here. The van's on the drive.")
	if changed:
		objective_changed.emit()
	if opening_steps[0] >= P1_OPENING.size() and opening_steps[1] >= P2_OPENING.size():
		opening_mode = false
		flags["opening_complete"] = true
		flags.erase("opening_puncture_armed")
		index = 2  # the shared Milestone A journey resumes at the windmill
		_tell_all("You're together. Naresh is out there; take the road to the windmill.", 6.0)
		objective_changed.emit()


## What P2 thinks on the way to the shed, and what both make of the flat tyre (the user, 2027-01-01: P2 did not know what to do).
var _flat_s := 0.0


func _wood_thoughts() -> void:
	var p2: PlayerRig = boot.players[1]
	var p1: PlayerRig = boot.players[0]
	var house := boot.world.get_node_or_null("P2Home") as HouseInterior
	if house == null:
		return
	var at := house.to_local(p2.global_position)
	if not flags.has("shed_found") and p2.global_position.distance_to(house.to_global(house.shed)) < 9.0:
		flags["shed_found"] = true
	if p2.seat == null and not flags.has("round_the_back") and not flags.has("shed_found") and at.z > 4.6 and at.z < 14.0 and absf(at.x) < 12.0:
		flags["round_the_back"] = true
		p2.think("The shed's round the back. Through the gate, into the wood.", 5.0)
	if not boot.camper.tyre_flat or not flags.has("opening_puncture_done"):
		return
	_flat_s += 0.25
	var apart := p2.global_position.distance_to(boot.camper.global_position) > 60.0
	if not flags.has("heard_bang") and apart:
		flags["heard_bang"] = true
		var way: Vector3 = (boot.camper.global_position - p2.global_position).normalized()
		Sfx.play3d("rose_boom", p2.global_position + way * 9.0, -4.0, 0.05, 1.5)
		p2.think("What was that bang? Down on the road!", 4.0)
	if not flags.has("walk_up") and apart and _flat_s > 9.0 and p1.seat == null:
		flags["walk_up"] = true
		p1.think("That's their house, right up there. I could just walk up and get them.", 6.0)
	if not flags.has("their_wheel") and apart and p2.seat == null and story_unread(1) == 0 and _flat_s > 4.0:
		flags["their_wheel"] = true
		p2.think("The red wheel in the shed! I have to get it down to them. Somehow.", 5.0)


const P2_CAN := HouseInterior.HOME_FUEL * 0.9      ## L in P2's can: all but the last drops of the drum
const PAST_P2 := 60.0             ## m of the lane beyond P2's drive


## Both players are on the lane beyond P2's house, on the way to the windmill.
func _both_past_p2() -> bool:
	var lane: Route = boot.builder.network.road("home_lane")
	if lane == null or not boot.builder.poi.has("p2_home") or Plant.on("opening_stays"):
		return false
	var home: Vector3 = boot.builder.poi["p2_gate"]
	var from := int(lane.nearest(home.x, home.z)["index"])
	if from < 0:
		return false
	for p: PlayerRig in boot.players:
		if int(lane.nearest(p.global_position.x, p.global_position.z)["index"]) < from + int(PAST_P2 / Route.SAMPLE_SPACING):
			return false
	return true


func _opening_done(who: int, step: int) -> bool:
	var house := boot.world.get_node_or_null("P2Home") as HouseInterior
	if who == 0:
		match step:
			0: return story_unread(0) == 0 or _opening_done(0, 1)      # in town with a chat unopened: the story does not wait for it
			1: return _van_near("town_fuel", 35.0)
			2: return flags.has("town_fuel_filled") and boot.camper.fuel >= 12.0
			3: return flags.has("opening_puncture_done") or _van_near("p2_home", 30.0) or _van_near("p2_gate", 20.0)   # even if it came before the refuel; or they got round the nails
			4: return not boot.camper.tyre_flat and (not boot.camper.spare_available or not flags.has("opening_puncture_done"))
			5: return (_van_near("p2_home", 30.0) and boot.camper.parking_brake) or boot.players[1].global_position.distance_to(boot.camper.global_position) < 12.0
			6: return _opening_gear_stowed() or boot.players[1].seat != null
			7: return boot.players[0].seat != null and boot.players[1].seat != null
	else:
		match step:
			0: return story_unread(1) == 0 or _opening_done(1, 1)
			1: return house != null and house.drawer_open and boot.players[1].flashlight_seconds > 0.0
			2: return house != null and house.fuel_can.litres >= P2_CAN
			3: return boot.map_state.holder == 1
			4:
				# from the window, or already out at the drive when the van pulls up
				var p2: PlayerRig = boot.players[1]
				return p2.global_position.distance_to(boot.camper.global_position) < 20.0 or ((_van_near("p2_home", 40.0) or _van_near("p2_gate", 130.0)) \
					and p2.global_position.distance_to(boot.builder.poi["p2_window"]) < 6.0)
			5: return _opening_gear_stowed() or boot.players[1].seat != null
			6: return boot.players[1].seat != null
	return false


func _opening_gear_stowed() -> bool:
	var can := false
	var jug := false
	for slot in boot.camper.storage_slots:
		var item: Carryable = boot.camper.stowed_item(slot)
		if item != null:
			can = can or item.name == "HouseFuelCan"
			jug = jug or item.name == "HouseCoolantJug"
	return can and jug


## One-off story moments, each fires once.
func _beats() -> void:
	if boot.gym != "":
		return
	_old_places()
	if _van_near("j1", 60.0) and not flags.has("text_j1"):
		flags["text_j1"] = true
		_tell_all("Your phone finds one bar. An old message from Naresh, sent eight days ago:\n\n\"found the road!! we're taking the ridge, he says it's quicker. I mean I am. whatever. bessi tomorrow\"")
	# the hose goes on the climb toward the water works, whichever way you came
	if not flags.has("leak_started") and _van_near("facility", 150.0) and index >= index_of("pump_road"):
		flags["leak_started"] = true
		boot.camper.spring_leak()
		_tell_all("A bang from under the bonnet, then a long hiss. Steam pours out of the grille - the coolant hose has split! The needle is climbing. The water works is just ahead.")
	if flags.has("leak_started") and not boot.camper.coolant_leak and not flags.has("leak_fixed"):
		flags["leak_fixed"] = true
	if _van_near("j2", 70.0) and not flags.has("text_j2"):
		flags["text_j2"] = true
		_tell_all("Another old message from Naresh:\n\n\"last fuel is closed lol. we left a can behind the shop for the way back. i left it. one of us did\"")


## Places nobody lives or works in any more, on the way to Naresh -> m from the middle at which one is passed.
const OLD_PLACES := {"barn": 60.0, "gas_station": 70.0, "bridge_hut": 35.0}
const OLD_WORDS := ["Nobody's been in there for years. Might be worth a look around.", "Another empty place. Who knows what they left behind."]


## Whoever passes an abandoned place thinks of searching it: once for each place, twice in all (the user, 2027-01-02).
func _old_places() -> void:
	var said := OLD_PLACES.keys().filter(func(k: String) -> bool: return flags.has("old_place_" + k)).size()
	if said >= OLD_WORDS.size():
		return
	for k: String in OLD_PLACES:
		if flags.has("old_place_" + k) or not boot.builder.poi.has(k):
			continue
		var at: Vector3 = boot.builder.poi[k]
		var who: PlayerRig = null
		for p: PlayerRig in boot.players:          # the passenger has the time to look; else whoever is there
			if Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() < OLD_PLACES[k] and p.thought_t <= 0.0 \
					and (who == null or who == boot.camper.driver):
				who = p
		if who != null:
			flags["old_place_" + k] = true
			who.think(OLD_WORDS[said], 5.0)
			return


# --- actions from the world ---------------------------------------------------

func read_letter(p) -> void:
	flags["letter_read"] = true
	if opening_mode:
		p.say("Dear both,\n\nNaresh said he was going to Bessi with a friend. He would not tell us the friend's name. He stopped answering four days ago. Please bring him home.\n\n- Mum & Dad\n\nP.S. The van's journal keeps your days only when you write in it, and it wants a rose for that. Three petals make one. Look in the empty places.", 16.0)
		return
	var letter := """Dear both,

Thank you for doing this. Naresh set off for that place on the old billboards - "Bessi and the 5 Roses" - eight days ago. He said he was going with a friend. We have never met this friend. He would not tell us a name.

He stopped answering four days ago. Please bring him home.

The van is low on fuel; take the spare can from by the garage. Bessi is north-east, across the river.

- Mum & Dad

P.S. The van's travel journal only keeps your progress when you write in it, and writing takes a Memory Rose: three petals. Look in the empty places. Nothing is saved for you. Be careful out there."""
	p.say(letter, 16.0)
	objective_changed.emit()


## The head-butt (the user: "keep the head butt on the windmill puzzle itself"): learned there, by both at once, from
## his note on the lever or when the first leg slides. Past the windmill (an old save, an F1 jump) and in gyms: known.
func knows_headbutt() -> bool:
	return flags.has("headbutt") or flags.has("windmill_power") or index > index_of("windmill") or Plant.on("butt_from_start")


func learn_headbutt() -> void:
	if knows_headbutt():
		return
	flags["headbutt"] = true
	for p in get_tree().get_nodes_in_group("player"):
		(p as PlayerRig).try_skull()
	var net := boot.get_node_or_null("NetCoop") as NetCoop
	if net != null and net.is_host and net.connected:
		net.send(&"rx_event", ["headbutt", true])
	print("[story] the head-butt is learned")


## A note of Naresh's read (once each), for the journal's notes page.
func add_note(id: String, text: String) -> void:
	if id == "wm_lever":
		learn_headbutt()
	for n in notes:
		if n["id"] == id:
			return
	notes.append({"id": id, "text": text})


func add_fragment(id: String, p) -> void:
	if id in collected:
		return
	collected.append(id)
	fragments += 1
	# the count is of both together: each hears of the other's, or "3 of 3" comes out of nowhere (the user, 2027-01-02)
	var have := "You two have %d of 3." % (fragments % 3 if fragments % 3 != 0 else 3)
	if fragments % 3 == 0:
		have += "\nThe three petals fold together into a Memory Rose. The van's journal takes it to save."
	p.say("A rose petal. It is warm. " + have, 6.0)
	for q in p.get_tree().get_nodes_in_group("player"):
		if q is PlayerRig and q != p:
			q.say("P%d found a rose petal. %s" % [p.index + 1, have], 6.0)


## Memory Roses ready to spend: every three fragments make one.
func roses() -> int:
	return fragments / 3 - roses_spent


## Fragments towards the next rose (0..2).
func petals() -> int:
	return fragments % 3


## Changes whenever something worth saving changes; compared against the value
## at the last save/load to warn about quitting with unsaved progress.
func progress_signature() -> String:
	return "%d|%d|%d|%d|%s|%s" % [index, fragments, collected.size(), flags.size(), str(opening_steps), str(opening_mode)]


func _station_solved() -> bool:
	var st := get_tree().get_first_node_in_group("cooling_station")
	return st != null and st.solved


func _tell_all(text: String, secs := 9.0) -> void:
	for pl in boot.players:
		pl.say(text, secs)


# --- helpers -------------------------------------------------------------------

## E7: the van well up the coast road, north of Bessi, with Naresh in it.
func _north_with_naresh() -> bool:
	var v: Camper = boot.camper
	var nz: Naresh = boot.naresh
	return v.global_position.z < 380.0 and v.global_position.x > 1600.0 and nz != null 		and is_instance_valid(nz) and nz.van == v and (v.driver != null or v.passenger != null)


## Either player within `radius` m of a named place (flat distance).
func _player_near(poi_id: String, radius: float) -> bool:
	var poi: Dictionary = boot.builder.poi
	if not poi.has(poi_id):
		return false
	var at: Vector3 = poi[poi_id]
	for p in boot.players:
		if Vector2((p as Node3D).global_position.x - at.x, (p as Node3D).global_position.z - at.z).length() < radius:
			return true
	return false


func _van_near(poi_id: String, radius: float) -> bool:
	var p: Vector3 = boot.builder.poi[poi_id]
	var v: Vector3 = boot.camper.global_position
	return Vector2(p.x - v.x, p.z - v.z).length() < radius


func _can_on_rack() -> bool:
	for s in boot.camper.storage_slots:
		var it = boot.camper.stowed_item(s)
		if it != null and it.kind == "fuel_can":
			return true
	return false


func _near_on_foot(key: String, r: float) -> bool:
	var poi: Dictionary = boot.builder.poi
	if not poi.has(key):
		return false
	var at: Vector3 = poi[key]
	for p in boot.players:
		if p.seat == null and Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() < r:
			return true
	return false


func _on_deck(key: String) -> bool:
	var poi: Dictionary = boot.builder.poi
	if not poi.has(key):
		return false
	for p in boot.players:
		if p.global_position.distance_to(poi[key]) < 3.5:
			return true
	return false


## A stamp on the paper map near a place (world metres).
func _stamp_near(key: String, r: float) -> bool:
	var poi: Dictionary = boot.builder.poi
	if not poi.has(key):
		return false
	var at: Vector3 = poi[key]
	for s in boot.map_state.stamps:
		var sp: Vector2 = s["pos"]
		if sp.distance_to(Vector2(at.x, at.z)) < r:
			return true
	return false


## Where an objective is in the chain (-1 if there is none by that id).
func index_of(id: String) -> int:
	for i in objectives.size():
		if objectives[i]["id"] == id:
			return i
	return -1


func to_dict() -> Dictionary:
	# the objective's id too: an objective added later must not shift old saves
	return {"flags": flags.duplicate(), "index": index, "objective": current()["id"] if index < objectives.size() else "", "fragments": fragments,
		"collected": collected.duplicate(), "roses_spent": roses_spent,
		"opening_mode": opening_mode, "opening_steps": opening_steps.duplicate(),
		"phone_threads": phone_threads.duplicate(true), "phone_seen": phone_seen.duplicate(),
		"notes": notes.duplicate(true)}


func from_dict(d: Dictionary) -> void:
	flags = (d.get("flags", {}) as Dictionary).duplicate()
	index = int(d.get("index", 0))
	var by_id := index_of(String(d.get("objective", "")))
	if by_id >= 0:
		index = by_id
	fragments = int(d.get("fragments", 0))
	collected = (d.get("collected", []) as Array).duplicate()
	roses_spent = int(d.get("roses_spent", 0))
	opening_mode = bool(d.get("opening_mode", false))
	var steps: Array = d.get("opening_steps", [0, 0])
	opening_steps = [int(steps[0]), int(steps[1])]
	phone_threads = (d.get("phone_threads", [[], []]) as Array).duplicate(true)
	var seen: Array = d.get("phone_seen", [0, 0])
	phone_seen = [int(seen[0]), int(seen[1])]
	notes = (d.get("notes", []) as Array).duplicate(true)
	if notes.any(func(n) -> bool: return n["id"] == "wm_lever"):       # an old save at the windmill, his note read
		flags["headbutt"] = true
	objective_changed.emit()
