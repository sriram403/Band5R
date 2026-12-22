class_name DevMenu
extends Control

## Developer menu (F1): set up any moment of the game in seconds. A window
## with tabs: Travel (teleport both players to a named place, along the
## journey), Story (skip, or jump to any objective), Van, Spawn, World (the
## mood) and Gyms. The game pauses while it is open.
##
## Keys: Left / Right change tab, Up / Down pick, Page Up / Down jump, a
## letter jumps to the next place starting with it, Enter does it, F1 or Esc
## closes. The mouse works too: click a tab, click an item, double-click (or
## the button) to do it.
##
## Teleports never drop you into a building: `safe_spot` looks outwards from
## the place for somewhere a player can stand (a floor, a deck or the ground,
## with room above it) and turns you to face the place.

const TABS := ["Travel", "Story", "Puzzles", "Van", "Spawn", "World", "Gyms"]

## The Puzzles tab (the user, 2026-10-05: to replay a puzzle after doing it):
## the 16 puzzles of `notes/TEST_PUZZLES.md`, in journey order. Enter puts it
## back to how you first find it, sets the story to its step and puts you
## there. [name, story step, place ("" = the step's own place), what it is]
const PUZZLES := [
	["The water works", "coolant", "facility", "Pump and valves; valve B slips twice. Reward: coolant."],
	["The windmill", "windmill", "", "Hold the starter lever; head-butt the legs back as they slide; the ladder, the napin. You start in the van at the gate."],
	["The barn maze", "choose_road", "maze_gate", "Optional (Valley Road): the guide up the silo, the walker in the hedges; snow from the middle."],
	["The lookout boards", "choose_road", "lookout", "Optional (Ridge Track): pictures on the landmarks, the patrol's riddles, snowballs, the dials."],
	["The ramp jump", "bridge", "", "Not a puzzle: the old ramp at the gap. 60 km/h from the run-up, a bang, your wheel through the far hut's shutter. In with the crate and a leg-up; new nuts in the toolbox; the jack. You start in the van at the run-up."],
	["The ghat pace notes", "ghat", "", "Fog on the hairpins, the notes on the swung nav, the glimpse, the first attack. You start in the van at J3."],
	["The coast watchtower", "tower", "coast_layby", "Sneak past the keeper on its round, climb the ramp, pin the lighthouse. You start at the lay-by by the van."],
	["The photo", "photo", "", "Only P2 has the photo: find where it was taken."],
	["The Five Roses", "roses", "", "Sea-smoke rolls in and the five stone roses rise on the dune. Hold the previous seal while your partner opens the next in travel order."],
	["The store shutter", "batteries", "", "Naresh holds the shutter, then slips and shuts you in. Brew him the chai he wants inside Bessi Stores, pass it through the barred window so he lifts the shutter all the way, and haul the heavy battery crate out to the loading bench."],
	["The upturned boat", "drum", "", "An upturned fishing boat hides a 40 L fuel drum on the sand. Untie the bow rope, brush away the wet sand berm, pry the rim to tuck three palm rollers under, and launch her with Naresh and a rising wave."],
	["The fishing village (the decoy)", "village", "", "Naresh as bait on the jetty; the roof key; his refuel mistake."],
	["The salt pans", "salt_pans", "", "Red light, green light with the gantry's watcher."],
	["The swing bridge", "swing", "", "Turn the span back across the estuary."],
	["The rail tunnel", "tunnel", "", "The flood gate, the dark gallery, the flare gun, the push start."],
	["The radio mast", "mast", "", "The generator, the three dishes, Naresh's crank, the creatures."],
]

## Way-out puzzles and the step each belongs to: a jump (Story or Puzzles) to
## that step or before puts it back to how you first find it.
const WAY_OUT_RESETS := [["windmill", "windmill"], ["barn_maze", "choose_road"],
	["lookout_relay", "choose_road"], ["cooling_station", "coolant"], ["ramp_jump", "bridge"],
	["ghat", "ghat"], ["coast_watch", "tower"]]

## The journey, in order: [section, [[poi key, name, what's there], ...]].
## Places missing from the world (a gym) are left out; every other named
## point is listed at the end under "All named points".
const PLACES := [
	["The opening", [
		["homestead", "Homestead", "Home: the van, the garage can, the letter on the porch."],
		["letter", "The porch letter", "Mum and Dad's note."],
		["town_fuel", "Town Fuel", "The working pump in town."],
		["roadworks_nails", "Roadworks", "Where the opening's puncture happens."],
		["p2_home", "P2's house", "P2's home and drive, on the lane north of town."],
		["house_kitchen", "P2's kitchen", "The drawer with the torch batteries."],
		["p2_window", "P2's upstairs window", "Where P2 watches for the van."],
	]],
	["The way out", [
		["j1", "Windmill junction (J1)", "The road choice: Valley Road or Ridge Track."],
		["windmill", "The windmill", "Puzzle #2: the starter lever, the sliding legs, the junction gate."],
		["windmill_gate", "The junction gate", "Closed until the windmill turns."],
		["windmill_top", "Windmill walkway", "Up top, by the fan: the chest with the napin."],
		["dock", "Mirror Lake dock", "Valley Road: a Memory Fragment, Naresh's bench."],
		["billboard", "The billboard", "Valley Road: 'Bessi and the 5 Roses'."],
		["barn", "The barn", "Valley Road: W2, the hay maze on its west side."],
		["silo_top", "Barn silo top", "Above the maze: where the guide stands."],
		["maze_gate", "Hedge maze: the way in", "The front gate, the flag rack."],
		["maze", "Hedge maze (the middle)", "The courtyard and the bell."],
		["lookout", "Pine Ridge lookout", "Ridge Track: binoculars on the deck; W4, the code boards."],
		["lookout_deck", "Pine Ridge lookout deck", "Up top, with the binoculars."],
		["relay_box", "Lookout supply box", "The picture dials at the ramp's foot."],
		["wreck", "The wreck", "Ridge Track: the car on its roof."],
		["j2", "Last Fuel (J2)", "The dead pumps and the cans; the note on the kiosk door."],
		["facility", "Water works", "The valves, the pump and the blue tank."],
		["turbine", "The turbine", "It starts when the blue tank fills."],
		["bridge_hut", "Dead bridge hut", "The levers, no power, no bridge left to lift."],
		["ramp_foot", "The ramp", "The old trailer ramp at the gap. Naresh's note on the post."],
		["far_hut", "The hut over the gap", "Where your wheel ends up."],
		["bridge_far", "Far side of the gap", "Over the river, towards J3."],
		["j3", "Foot of the ghat (J3)", "Where the hairpins start."],
		["hairpin_1", "First hairpin", "Fog; the pace notes."],
		["hairpin_2", "Second hairpin", "The glimpse between the trees."],
		["ghat_pass", "The pass", "The first creature comes for the van here."],
		["coast_tower", "Coast watchtower", "Hiding on foot; stamp the beach from the top."],
		["coast_tower_deck", "Coast watchtower deck", "The first sight of the sea."],
	]],
	["Bessi and the coast", [
		["bessi_arrival", "Bessi south arrival", "South promenade beside the car park and bollards."],
		["bessi_carpark", "Bessi south car park", "Paved car park with low stone bollards."],
		["beach", "Bessi beach", "Milestone E."],
		["roses_entry", "The Five Roses entrance", "East dune steps and Naresh's note on the driftwood post."],
		["roses", "The Five Roses", "The plaza on the dune."],
		["memorial", "The memorial", "On the sand, its spire in line with the lighthouse."],
		["promenade_north", "The promenade", "The stalls, lit and empty; a radio in one of them."],
		["radio_stall", "The radio stall", "The Radio Chai Stall with Naresh's note."],
		["photo_ledge", "Camera stone ledge", "The weathered stone perch at the photo spot."],
		["photo_spot", "The photo spot (E3)", "Where Naresh's photo was taken: the lamp just over the spire."],
		["fishing_village", "Fishing village", "The coast road north."],
		["net_shed", "The net shed", "In the fishing village."],
		["salt_pans", "Salt pans", "The coast road."],
		["estuary_bridge", "Estuary bridge", "The coast road."],
	]],
	["The way back", [
		["tunnel", "Rail tunnel", "Under Tunnel Hill."],
		["radio_mast", "Radio mast", "The return."],
		["naresh_home", "Naresh's home", "His mother and sister."],
		["end_tower", "The old watchtower", "Tower Road, near the end."],
		["end_tower_deck", "Old watchtower deck", "The view of every puzzle site."],
	]],
]

const MOODS := [
	[1.0, "1.0  bright (the start)"], [0.85, "0.85  Last Fuel"], [0.7, "0.7  the pass"],
	[0.6, "0.6  the coast"], [0.4, "0.4  dusk"], [0.2, "0.2  night"],
]

var boot: Node
var open := false
var tab := 0
var _sel := {}                   ## tab -> selected row
var _rows: Array = []            ## this tab's rows: {text, action, arg, detail, header}
var _note := ""
var _was_paused := false
var _mouse_was := Input.MOUSE_MODE_VISIBLE
var _dim: ColorRect
var _panel: PanelContainer
var _title: Label
var _context: Label
var _tabs: Array[Button] = []
var _list: ItemList
var _detail: RichTextLabel
var _go: Button
var _status: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	visible = false


# --- building the window ---------------------------------------------------------

func _build() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0.45)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(1000, 620)
	_panel.add_theme_stylebox_override("panel", _box(Color(0.07, 0.08, 0.10, 0.97), Color(0.95, 0.78, 0.30), 2, 18))
	centre.add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_panel.add_child(v)
	# title row
	var head := HBoxContainer.new()
	v.add_child(head)
	_title = _label("DEVELOPER MENU", 22, Color(0.98, 0.82, 0.35))
	head.add_child(_title)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	head.add_child(_label("F1 / Esc to close  ·  the game is paused", 14, Color(0.6, 0.64, 0.7)))
	_context = _label("", 15, Color(0.78, 0.82, 0.88))
	_context.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_context)
	# tabs
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	v.add_child(tabs)
	for i in TABS.size():
		var b := Button.new()
		b.text = "  %s  " % TABS[i]
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_stylebox_override("normal", _box(Color(0.13, 0.15, 0.18), Color(0.25, 0.28, 0.32), 1, 8))
		b.add_theme_stylebox_override("hover", _box(Color(0.18, 0.2, 0.24), Color(0.5, 0.5, 0.5), 1, 8))
		b.add_theme_stylebox_override("pressed", _box(Color(0.95, 0.78, 0.30), Color(0.95, 0.78, 0.30), 1, 8))
		b.add_theme_color_override("font_pressed_color", Color(0.08, 0.08, 0.1))
		b.add_theme_color_override("font_hover_pressed_color", Color(0.08, 0.08, 0.1))
		b.pressed.connect(func(): set_tab(i))
		tabs.add_child(b)
		_tabs.append(b)
	# the list and the details side by side
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	v.add_child(body)
	_list = ItemList.new()
	_list.custom_minimum_size = Vector2(560, 0)
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.focus_mode = Control.FOCUS_NONE
	_list.add_theme_font_size_override("font_size", 16)
	_list.add_theme_stylebox_override("panel", _box(Color(0.05, 0.06, 0.07), Color(0.2, 0.22, 0.25), 1, 8))
	_list.add_theme_stylebox_override("selected", _box(Color(0.30, 0.25, 0.10), Color(0.95, 0.78, 0.30), 1, 4))
	_list.add_theme_stylebox_override("selected_focus", _box(Color(0.30, 0.25, 0.10), Color(0.95, 0.78, 0.30), 1, 4))
	_list.item_selected.connect(func(i: int): _select(i, false))
	_list.item_activated.connect(func(i: int): _select(i, false); activate())
	body.add_child(_list)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 10)
	body.add_child(side)
	var dpanel := PanelContainer.new()
	dpanel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dpanel.add_theme_stylebox_override("panel", _box(Color(0.10, 0.11, 0.13), Color(0.2, 0.22, 0.25), 1, 12))
	side.add_child(dpanel)
	_detail = RichTextLabel.new()
	_detail.bbcode_enabled = true
	_detail.scroll_active = true
	_detail.add_theme_font_size_override("normal_font_size", 15)
	_detail.add_theme_font_size_override("bold_font_size", 17)
	dpanel.add_child(_detail)
	_go = Button.new()
	_go.text = "Do it  (Enter)"
	_go.focus_mode = Control.FOCUS_NONE
	_go.add_theme_font_size_override("font_size", 17)
	_go.custom_minimum_size = Vector2(0, 44)
	_go.add_theme_stylebox_override("normal", _box(Color(0.95, 0.78, 0.30), Color(0.95, 0.78, 0.30), 1, 8))
	_go.add_theme_stylebox_override("hover", _box(Color(1.0, 0.86, 0.45), Color(1.0, 0.86, 0.45), 1, 8))
	_go.add_theme_color_override("font_color", Color(0.08, 0.08, 0.1))
	_go.add_theme_color_override("font_hover_color", Color(0.08, 0.08, 0.1))
	_go.pressed.connect(activate)
	side.add_child(_go)
	_status = _label("", 15, Color(0.56, 0.89, 0.6))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(_status)
	v.add_child(_label("Left / Right: tab   ·   Up / Down: pick   ·   a letter: jump to it   ·   Enter or double-click: do it", 14, Color(0.6, 0.64, 0.7)))


func _box(bg: Color, border: Color, width: int, margin: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(margin)
	return sb


func _label(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l


# --- opening, closing, keys -------------------------------------------------------

func toggle() -> void:
	open = not open
	visible = open
	_note = ""
	var tree := get_tree()
	if open:
		_was_paused = tree.paused
		tree.paused = true
		_mouse_was = Input.mouse_mode
		if not boot.testing:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_refresh()
	else:
		tree.paused = _was_paused or boot.paused
		if not boot.testing:
			Input.mouse_mode = _mouse_was


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_F1:
		toggle()
		get_viewport().set_input_as_handled()
		return
	if not open:
		return
	if event is InputEventMouse:
		return            # the window's controls take the mouse; nothing reaches the game (paused)
	get_viewport().set_input_as_handled()      # no key or pad press reaches the game while open
	if not (event is InputEventKey) or not event.pressed:
		return
	var k := (event as InputEventKey).keycode
	match k:
		KEY_LEFT:
			set_tab(wrapi(tab - 1, 0, TABS.size()))
		KEY_RIGHT:
			set_tab(wrapi(tab + 1, 0, TABS.size()))
		KEY_UP:
			_move(-1)
		KEY_DOWN:
			_move(1)
		KEY_PAGEUP:
			_move(-10)
		KEY_PAGEDOWN:
			_move(10)
		KEY_HOME:
			_select(_first_selectable(0, 1), true)
		KEY_ENTER, KEY_KP_ENTER:
			activate()
		KEY_ESCAPE:
			toggle()
		_:
			if k >= KEY_A and k <= KEY_Z and not event.echo:
				_jump_letter(char(k).to_lower())


var _ctx_t := 0.0


func _process(delta: float) -> void:
	if not open:
		return
	_ctx_t -= delta
	if _ctx_t <= 0.0:
		_ctx_t = 0.5
		_update_context()


func set_tab(i: int) -> void:
	tab = i
	_note = ""
	_refresh()


# --- rows for each tab -----------------------------------------------------------

func _row(text: String, action: String, arg = null, detail := "") -> Dictionary:
	return {"text": text, "action": action, "arg": arg, "detail": detail, "header": false}


func _header(text: String) -> Dictionary:
	return {"text": text, "action": "", "arg": null, "detail": "", "header": true}


## Every place the Travel tab offers, in order (tests teleport to each).
func travel_keys() -> Array:
	var out: Array = []
	for r in _travel_rows():
		if not r["header"]:
			out.append(r["arg"])
	return out


func _travel_rows() -> Array:
	var poi: Dictionary = boot.builder.poi
	var rows: Array = []
	var listed := {}
	for sec in PLACES:
		var entries: Array = []
		for e in sec[1]:
			if poi.has(e[0]):
				entries.append(_row(e[1], "teleport", e[0], "[b]%s[/b]\n\n%s\n\n[color=#8a9099]point: %s[/color]" % [e[1], e[2], e[0]]))
				listed[e[0]] = true
		if not entries.is_empty():
			rows.append(_header(sec[0]))
			rows.append_array(entries)
	var rest: Array = []
	for key in poi.keys():
		if not listed.has(key) and poi[key] is Vector3:
			rest.append(key)
	rest.sort()
	if not rest.is_empty():
		rows.append(_header("All named points"))
		for key in rest:
			rows.append(_row(String(key).replace("_", " "), "teleport", key, "[b]%s[/b]\n\nA named point used by the game and its tests.\n\n[color=#8a9099]point: %s[/color]" % [key, key]))
	return rows


func _rows_for(t: int) -> Array:
	match TABS[t]:
		"Travel":
			return _travel_rows()
		"Story":
			var st: Story = boot.story
			var rows: Array = [_header("Quick")]
			rows.append(_row("Skip: %s" % ("end the opening" if st.opening_mode else "the next objective"), "skip", null,
				"[b]Skip[/b]\n\nDuring the two-player opening this skips the rest of it (as if you'd met at P2's house). After it, it moves on one objective."))
			rows.append(_header("Jump to an objective"))
			for i in st.objectives.size():
				var o: Dictionary = st.objectives[i]
				if o["id"] in Story.DECOY_STEPS and FishingVillage.use_harbour():
					continue
				var now := i == st.index and not st.opening_mode
				var label := "%s%2d. %s" % ["> " if now else "   ", i + 1, o["text"]]
				if o["id"] == "village" and FishingVillage.use_harbour():
					label = o["text"]
				rows.append(_row(label, "jump", i,
					"[b]%s[/b]\n\n%s\n\n[color=#8a9099]id: %s%s[/color]" % [o["text"], o.get("hint", ""), o["id"], "  (now)" if now else ""]))
			return rows
		"Puzzles":
			var rows: Array = [_row("Solo testing: TAB keeps holding: %s" % ("on" if boot.keep_holding else "off"), "keep_holding", null,
				"[b]Solo testing[/b]\n\nWith no controller, TAB moves the keyboard to the other player. With this on, the player you leave keeps holding what they held: E on a lever or a crank, W up a ladder. Their screen says HOLDING. TAB back and let go to release."),
				_header("Reset a puzzle and go there")]
			for k in PUZZLES.size():
				var e := _puzzle(k)
				rows.append(_row("%2d. %s" % [k + 1, e[0]], "puzzle", k,
					"[b]%d. %s[/b]

%s

Puts it back to how you first find it, sets the story to its step and puts you both there. Steps: notes/TEST_PUZZLES.md." % [k + 1, e[0], e[3]]))
			return rows
		"Van":
			var c: Camper = boot.camper
			return [
				_row("Bring the van here (fixed)", "van_here", null, "[b]Bring the van[/b]\n\nParks it on clear ground just in front of P1, handbrake on, and fixes everything (as below)."),
				_row("Fix the van: everything", "van_fix", null, "[b]Fix everything[/b]\n\nFull tank, normal temperature, coolant, no leaks, a charged battery, the flat tyre, whatever a creature did, the tarp off, and back on its wheels."),
				_row("Both in: P1 drives, P2 alongside", "van_seat", null, "[b]Both in[/b]\n\nPuts P1 in the driver's seat and P2 in the passenger seat."),
				_row("Both out", "van_out", null, "[b]Both out[/b]"),
				_row("Tarp: %s" % ("on (take it off)" if c.attack.tarped else "off (put it on)"), "van_tarp", null, "[b]The tarp[/b]\n\nWhat hides the van from creatures."),
				_row("Headlights: %s" % ("on" if c.headlights_on else "off"), "van_lights", null, "[b]Headlights[/b]"),
				_row("Handbrake: %s" % ("on" if c.parking_brake else "off"), "van_brake", null, "[b]Handbrake[/b]"),
				_row("Flatten the battery", "van_flat", null, "[b]A flat battery[/b]\n\nThe engine off, the battery dead: try a push start (roll it over 10 km/h, then X)."),
			]
		"Spawn":
			return [
				_row("A full fuel can", "spawn_can", 1.0, "[b]Fuel can, full[/b]\n\nAt P1's feet."),
				_row("An empty fuel can", "spawn_can", 0.0, "[b]Fuel can, empty[/b]\n\nAt P1's feet."),
				_row("A coolant jug", "spawn_jug", null, "[b]Coolant jug[/b]\n\nAt P1's feet."),
				_row("A crate", "spawn_crate", null, "[b]Crate[/b]\n\nIn front of P1."),
				_row("A cardboard box", "spawn_box", null, "[b]Cardboard box[/b]\n\nPick it up (E), then E again to get under it."),
				_row("A creature, 25 m in front", "spawn_creature", null, "[b]Creature[/b]\n\n25 m in front of P1, facing them."),
				_row("Binoculars for both", "binoculars", null, "[b]Binoculars[/b]\n\nHold RMB / LT to look."),
				_row("Naresh, next to P1", "spawn_naresh", null, "[b]Naresh[/b]\n\nNext to P1 (moved there if he's already about), following P1. Hold V / D-Up looking at something to give him a job."),
				_row("Naresh: a random act now", "naresh_act", null, "[b]A random act[/b]\n\nOne of the acts that fits right now, announced 3 s before as usual."),
				_row("Naresh: arm the refuel mistake", "naresh_mistake", null, "[b]The scripted mistake[/b]\n\nThe next time he's told to refuel, he picks up the empty can instead, and says he checked it twice."),
			]
		"World":
			var rows: Array = [_header("Mood (sky, fog, birds, traffic, creatures' light)")]
			for m in MOODS:
				rows.append(_row(m[1], "mood", m[0], "[b]Mood %.2f[/b]\n\n1 is the bright start; the way out falls to 0.6 at the coast; dusk and night come later." % m[0]))
			var st := get_tree().get_first_node_in_group("storm") as Storm
			if st != null:
				rows.append(_header("The storm"))
				rows.append(_row("Storm: %s" % ("on (turn off)" if st.intensity > 0.01 else "off (turn on)"), "storm_toggle", null, "[b]The storm[/b]\n\nRain, fog to ~60 m, lightning, gusts, a wet road."))
				rows.append(_row("A full gust now", "storm_gust", 1.0, "[b]A full gust[/b]\n\nAcross the wind. It tips the van above ~45 km/h; under 25 km/h it never can."))
				rows.append(_row("Lightning now", "storm_flash", null, "[b]Lightning[/b]\n\nA flash, thunder a moment later."))
			return rows
		"Gyms":
			var rows: Array = [_row("The game world", "load", "", "[b]The game world[/b]\n\nReloads the world (the session starts over).")]
			rows.append(_header("Test maps"))
			for g in GymBuilder.GYMS:
				rows.append(_row(g, "load", g, "[b]Gym: %s[/b]\n\nA small test map for one mechanic. Reloads the scene." % g))
			return rows
	return []


# --- showing and picking ---------------------------------------------------------

func _refresh() -> void:
	if not open:
		return
	for i in _tabs.size():
		_tabs[i].button_pressed = i == tab
	_rows = _rows_for(tab)
	_list.clear()
	for r in _rows:
		var idx := _list.add_item(("   " + r["text"]) if not r["header"] else String(r["text"]).to_upper())
		if r["header"]:
			_list.set_item_selectable(idx, false)
			_list.set_item_disabled(idx, true)
			_list.set_item_custom_fg_color(idx, Color(0.95, 0.78, 0.30))
	var sel: int = _sel.get(tab, -1)
	if sel < 0 or sel >= _rows.size() or _rows[sel]["header"]:
		sel = _first_selectable(0, 1)
	_select(sel, true)
	_update_context()


func _update_context() -> void:
	var st: Story = boot.story
	var p1: PlayerRig = boot.players[0]
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	_context.text = "%s   ·   P1 near: %s   ·   objective: %s   ·   mood %.2f   ·   %d fps" % [
		"gym: " + boot.gym if boot.gym != "" else "game world", SaveGame.nearest_place(boot, p1.global_position),
		st.objective_text(0), mood.value if mood != null else 1.0, Engine.get_frames_per_second()]
	_status.text = _note


func _select(i: int, scroll: bool) -> void:
	if i < 0 or i >= _rows.size():
		return
	_sel[tab] = i
	_list.select(i)
	if scroll:
		_list.ensure_current_is_visible()
	_detail.text = _rows[i]["detail"]


func _first_selectable(from: int, step: int) -> int:
	var i := from
	while i >= 0 and i < _rows.size():
		if not _rows[i]["header"]:
			return i
		i += step
	return -1


func _move(d: int) -> void:
	var cur: int = _sel.get(tab, 0)
	var step := 1 if d > 0 else -1
	var target := clampi(cur + d, 0, _rows.size() - 1)
	var i := _first_selectable(target, step)
	if i < 0:
		i = _first_selectable(target, -step)
	if i >= 0:
		_select(i, true)


func _jump_letter(c: String) -> void:
	var cur: int = _sel.get(tab, 0)
	for n in range(1, _rows.size() + 1):
		var i := (cur + n) % _rows.size()
		var r: Dictionary = _rows[i]
		if not r["header"] and String(r["text"]).strip_edges().to_lower().begins_with(c):
			_select(i, true)
			return


## Pick the Travel row for a place (tests, and a handy call from elsewhere).
func select_place(key: String) -> bool:
	set_tab(TABS.find("Travel"))
	for i in _rows.size():
		if _rows[i]["action"] == "teleport" and _rows[i]["arg"] == key:
			_select(i, true)
			return true
	return false


## Pick a row in the current tab by its action (tests).
func select_action(action: String) -> bool:
	for i in _rows.size():
		if _rows[i]["action"] == action:
			_select(i, true)
			return true
	return false


func activate() -> void:
	var i: int = _sel.get(tab, -1)
	if i < 0 or i >= _rows.size() or _rows[i]["header"]:
		return
	run(_rows[i]["action"], _rows[i]["arg"])
	_refresh()


# --- doing it -------------------------------------------------------------------

func run(action: String, arg = null) -> void:
	var p1: PlayerRig = boot.players[0]
	var c: Camper = boot.camper
	match action:
		"teleport":
			teleport_to(String(arg))
			_note = "Teleported both players to %s." % _place_name(String(arg))
		"skip":
			boot.story.skip()
			_note = "Objective: " + boot.story.objective_text(0)
		"jump":
			boot.story.jump_to(int(arg))
			reset_way_out(int(arg))
			var where := go_to_step(String(boot.story.current()["id"]))
			_note = "Objective: " + boot.story.objective_text(0) + ("   (you're at %s)" % where if where != "" else "")
		"puzzle":
			_note = play_puzzle(int(arg))
		"keep_holding":
			boot.keep_holding = not boot.keep_holding
			_note = "TAB keeps holding: %s." % ("on" if boot.keep_holding else "off")
		"van_flat":
			c.engine_on = false
			c.battery = 0.0
			_note = "The battery's flat."
		"van_here":
			var fwd := -p1.global_transform.basis.z
			fwd.y = 0.0
			var at := van_spot(p1.global_position + fwd.normalized() * 8.0)
			van_to(at, p1.yaw)
			c.repair_all()
			_note = "The van is in front of P1, fixed, handbrake on."
		"van_fix":
			c.repair_all()
			_note = "The van is fixed: fuel, heat, coolant, leaks, battery, tyres, creature damage."
		"van_seat":
			var q: PlayerRig = boot.players[1]
			if p1.seat == null:
				p1.enter_seat(c, c.seat_nodes["driver"], "driver")
			if q.seat == null:
				q.enter_seat(c, c.seat_nodes["passenger"], "passenger")
			_note = "Both in the van."
		"van_out":
			for p in boot.players:
				if p.seat != null:
					p.exit_vehicle()
			_note = "Both out of the van."
		"van_tarp":
			c.attack.set_tarp(not c.attack.tarped)
			_note = "Tarp " + ("on." if c.attack.tarped else "off.")
		"van_lights":
			c.set_headlights(not c.headlights_on)
			_note = "Headlights " + ("on." if c.headlights_on else "off.")
		"van_brake":
			c.set_parking_brake(not c.parking_brake)
			_note = "Handbrake " + ("on." if c.parking_brake else "off.")
		"spawn_can":
			var can := FuelCan.create(FuelCan.CAPACITY * float(arg))
			boot.world.add_child(can)
			can.global_position = _in_front(p1, 2.0)
			_note = "A %s can at P1's feet." % ("full" if float(arg) > 0.5 else "empty")
		"spawn_jug":
			var jug := CoolantJug.new()
			boot.world.add_child(jug)
			jug.global_position = _in_front(p1, 2.0)
			_note = "A coolant jug at P1's feet."
		"spawn_crate":
			var cr := Crate.new()
			boot.world.add_child(cr)
			cr.global_position = _in_front(p1, 2.5)
			_note = "A crate in front of P1."
		"spawn_creature":
			var cr := Creature.new()
			cr.one_off = true
			boot.world.add_child(cr)
			cr.global_position = _in_front(p1, 25.0)
			cr.rotation.y = p1.yaw
			_note = "A creature 25 m in front of P1, facing them."
		"spawn_box":
			var bx := CardboardBox.new()
			boot.world.add_child(bx)
			bx.global_position = _in_front(p1, 2.0)
			_note = "A cardboard box at P1's feet (E to pick it up, E again to get under it)."
		"spawn_naresh":
			var at := _in_front(p1, 2.5)
			if boot.naresh == null or not is_instance_valid(boot.naresh):
				boot.naresh = Naresh.spawn(boot.world, at, p1.yaw + PI)
			else:
				boot.naresh.command(p1, "wait")
				boot.naresh.global_position = at
				boot.naresh.reset_physics_interpolation()
			boot.naresh.command(p1, "follow")
			_note = "Naresh is next to P1, following. V / D-Up (hold) gives him jobs."
		"naresh_act":
			if boot.naresh == null:
				_note = "No Naresh here: spawn him first."
			elif boot.naresh.act_now():
				_note = "Naresh: %s (in 3 s)." % boot.naresh.act
			else:
				_note = "No random act fits right now."
		"naresh_mistake":
			if boot.naresh != null:
				boot.naresh.refuel_mistake = true
			_note = "The next refuel will use the empty can." if boot.naresh != null else "No Naresh here: spawn him first."
		"binoculars":
			for p in boot.players:
				p.has_binoculars = true
			_note = "Both have binoculars (hold RMB / LT)."
		"storm_toggle", "storm_gust", "storm_flash":
			var st := get_tree().get_first_node_in_group("storm") as Storm
			if st != null:
				match action:
					"storm_toggle":
						st.intensity = 0.0 if st.intensity > 0.01 else 1.0
						_note = "The storm is %s." % ("on" if st.intensity > 0.01 else "off")
					"storm_gust":
						st.gust_now(float(arg))
						_note = "A gust is coming."
					"storm_flash":
						st.lightning()
						_note = "Lightning."
		"mood":
			var mood := get_tree().get_first_node_in_group("mood") as Mood
			if mood != null:
				mood.set_now(float(arg))
			_note = "Mood %.2f." % float(arg)
		"load":
			Boot.gym_request = String(arg)
			get_tree().paused = false
			get_tree().reload_current_scene()


## Bessi's steps (E): where each one happens, so a jump there puts you both
## on the spot, Naresh at your side (from the evidence on) and the van close
## by (for the storm, at the start of the coast road, ready to go).
## [poi, what the note calls it]
const STEP_PLACES := {
	"photo": ["bessi_arrival", "the south promenade beside the parked van"],
	"roses": ["roses_entry", "the dune steps by the Five Roses"],
	"naresh": ["roses", "the Five Roses"],
	"look_around": ["camp", "his camp"],
	"batteries": ["store_door", "the store"],
	"drum": ["boat_push", "the upturned boat"],
	"storm": ["", "the van, at the start of the coast road, pointing north; the storm is behind it"],
	"end_e": ["", "the van, at the start of the coast road, pointing north; the storm is behind it"],
	"village": ["", "the van, just short of the fishing village, on its last litre"],
	"fuel": ["net_shed_door", "the net shed, open"],
	"salt_pans": ["", "the van, just short of the salt pans, Naresh in the back"],
	"swing": ["swing_controls", "the swing bridge's controls, the van by the bridge"],
	"tunnel": ["", "the van inside the rail tunnel, short of the flood gate"],
	"mast": ["mast_foot", "the foot of the radio mast (the van on the road below)"],
	"end_f7": ["", "the van on the road to Naresh's home, him in the back"],
	"drive_home": ["", "the van at Naresh's home, him at home, the West Road ahead"],
}

const BINOCULAR_STEPS := ["photo", "roses", "naresh", "look_around", "batteries", "drum", "storm", "end_e",
	"village", "fuel", "salt_pans", "swing", "tunnel", "mast", "end_f7", "drive_home"]
## Past the rail tunnel you'd have the flare gun (its gallery): a jump there
## hands it to P2, as it does the binoculars (the F7 sheet says "fire a
## flare" when the generator's noise brings two of them; after a jump there
## was none, the F7 walk plan)
const FLARE_STEPS := ["end_f6", "mast", "end_f7", "drive_home"]

func go_to_step(id: String) -> String:
	if boot.gym != "" or not STEP_PLACES.has(id):
		return ""
	var spec: Array = STEP_PLACES[id]
	var poi: Dictionary = boot.builder.poi
	# every creature back at its post, calm, and one-off ones gone: whatever
	# earlier play left them doing (the stall's creature came for the van
	# after a jump back to the village, the user's F3 play, 2026-10-04)
	for cr in get_tree().get_nodes_in_group("creature"):
		(cr as Creature).back_to_post()
	var c: Camper = boot.camper
	var at: Vector3
	if id in ["storm", "end_e"]:
		# the van on the coast road where it leaves the loop, facing north
		var road: Route = boot.builder.network.road("coast_road")
		var i0 := 0
		for i in road.point_count():
			if road.point(i).z < 470.0:
				i0 = i
				break
		van_to(road.point(i0), atan2(-road.forward(i0).x, -road.forward(i0).z))
		c.repair_all()
		at = c.global_transform * Vector3(-3.2, 0, -1.0)
	elif id == "tunnel":
		# Stop before the first service door so both players see the approach.
		var road: Route = boot.builder.network.road("coast_road")
		var gate: Vector3 = poi["tunnel_gate"]
		var i0 := int(road.nearest(gate.x, gate.z)["index"]) - 13
		if RailTunnel.last_lamp():
			var tunnel := get_tree().get_first_node_in_group("rail_tunnel") as RailTunnel
			i0 = int(tunnel.doors[0]) - 5
			tunnel.load_tunnel({})
			for carrier in tunnel.gun.holders.duplicate():
				carrier.drop_held()
			tunnel.gun.unstow()
			if not Plant.on("tunnel_replay"):
				tunnel.gun.global_transform = Transform3D(Basis.IDENTITY, poi.flare_gun)
			tunnel.gun.linear_velocity = Vector3.ZERO
			tunnel.gun.angular_velocity = Vector3.ZERO
			tunnel.gun.reset_physics_interpolation()
			boot.story.flags.erase("flares_used")
			boot.story.flags.erase("flare_gun_found")
		van_to(road.point(i0), atan2(-road.forward(i0).x, -road.forward(i0).z))
		c.repair_all()
		at = c.global_transform * Vector3(-3.0, 0, -1.0)
	elif id == "salt_pans":
		# on the coast road ~100 m short of the open ground, facing it
		var road: Route = boot.builder.network.road("coast_road")
		var start: Vector3 = poi["salt_pans_start"]
		var i0 := int(road.nearest(start.x, start.z)["index"]) - 50
		van_to(road.point(i0), atan2(-road.forward(i0).x, -road.forward(i0).z))
		c.repair_all()
		at = c.global_transform * Vector3(-3.2, 0, -1.0)
	elif id == "village" and FishingVillage.use_harbour():
		var road: Route = boot.builder.network.road("coast_road")
		for i in range(1, road.point_count()):
			if road.point(i).z <= -642.0:
				var a := road.point(i - 1)
				var b := road.point(i)
				van_to(a.lerp(b, inverse_lerp(a.z, b.z, -642.0)), atan2(a.x - b.x, a.z - b.z))
				break
		var litres := c.fuel
		c.repair_all()
		c.fuel = litres
		at = c.global_transform * Vector3(-3.2, 0, -1.0)
		spec = ["", "the van on the harbour road"]
	elif id == "village":
		# on the coast road ~150 m short of the village, facing it, nearly dry
		var road: Route = boot.builder.network.road("coast_road")
		var vz: float = LevelBuilder.FISHING_VILLAGE.z + 150.0
		var i0 := 0
		for i in road.point_count():
			if road.point(i).z < vz:
				i0 = i
				break
		van_to(road.point(i0), atan2(-road.forward(i0).x, -road.forward(i0).z))
		c.repair_all()
		c.fuel = FishingVillage.LOW_FUEL
		at = c.global_transform * Vector3(-3.2, 0, -1.0)
	elif id == "end_f7" or id == "drive_home":
		# on the coast road ~200 m short of Naresh's home (him aboard), or at it
		var road: Route = boot.builder.network.road("coast_road")
		var home: Vector3 = poi["naresh_home_road"]
		var i0 := int(road.nearest(home.x, home.z)["index"]) - (100 if id == "end_f7" else 0)
		i0 = clampi(i0, 0, road.point_count() - 2)
		van_to(road.point(i0), atan2(-road.forward(i0).x, -road.forward(i0).z))
		c.repair_all()
		at = c.global_transform * Vector3(-3.2, 0, -1.0)
	elif id == "swing" and SwingBridge.boat_crossing():
		var sb := get_tree().get_first_node_in_group("swing_bridge") as SwingBridge
		van_to(sb.pivot - sb._fwd * 27.0, atan2(-sb._fwd.x,-sb._fwd.z))
		c.repair_all()
		at = poi["swing_controls"]
	elif id == "photo":
		_photo_jump()
		return String(spec[1])
	elif id == "roses":
		_roses_jump()
		return String(spec[1])
	elif id == "batteries":
		_shutter_jump()
		return String(spec[1])
	elif id == "drum":
		_boat_jump()
		return String(spec[1])
	elif id == "mast":
		var road_at: Vector3 = poi["mast_road"]
		van_to(van_spot(road_at), 0.0)
		c.repair_all()
		at = poi["mast_foot"]
	else:
		at = poi[spec[0]]
		van_to(van_spot(at + Vector3(-18, 0, 6)), 0.0)
		c.repair_all()
	teleport(at)
	if id == "tunnel" and RailTunnel.last_lamp():
		for pl: PlayerRig in boot.players:
			var side := 2.1 if pl.index == 0 else 3.6
			pl.global_position = safe_spot(c.global_transform * Vector3(side, 0, -3.6))
			var ahead: Vector3 = poi["gallery_door"] - pl.global_position
			pl.yaw = atan2(-ahead.x, -ahead.z)
			pl.rotation.y = pl.yaw
			pl.pitch = 0.0
			pl.reset_physics_interpolation()
	if id == "swing" and SwingBridge.boat_crossing():
		var landing = get_tree().get_first_node_in_group("estuary_boat_bridge")
		var mate: PlayerRig = boot.players[1]
		mate.global_position = landing.dock.to_global(Vector3(11.7,0.26,13.9))
		for pl in boot.players:
			var delta: Vector3 = landing.boat.to_global(landing.boat.stern)-pl.global_position
			pl.yaw = atan2(-delta.x,-delta.z)
			pl.rotation.y = pl.yaw
			pl.pitch = -0.28
			pl.reset_physics_interpolation()
	if id == "village" and FishingVillage.use_harbour():
		for player: PlayerRig in boot.players:
			if player.index == 1:
				player.global_position = safe_spot(c.global_transform * Vector3(3.4,0,-2.0))
			var ahead := Vector3(1654,4,-680) - player.global_position
			player.yaw = atan2(-ahead.x,-ahead.z)
			player.rotation.y = player.yaw
			player.reset_physics_interpolation()
	# by Bessi you'd have the binoculars (Last Fuel / the ridge lookout): a
	# jump there hands them over (the F3 decoy needs them from the beach)
	if id in BINOCULAR_STEPS:
		for p in boot.players:
			(p as PlayerRig).has_binoculars = true
	if id in FLARE_STEPS:
		var rt := get_tree().get_first_node_in_group("rail_tunnel") as RailTunnel
		var q := boot.players[1] as PlayerRig
		if rt != null and rt.gun != null and is_instance_valid(rt.gun) and rt.gun.holders.is_empty() and q.held == null:
			rt.gun.global_position = q.global_position + Vector3.UP
			q.pick_up(rt.gun)
	# Naresh with you from the evidence on (before that he's in the rose, or not yet found)
	var nz: Naresh = boot.naresh
	if id == "fuel":
		c.fuel = FishingVillage.LOW_FUEL
	if id in ["storm", "end_e", "village", "fuel", "salt_pans", "swing", "tunnel", "mast", "end_f7"]:
		# the return's dusk at once (it would ease down from the day over a minute)
		var mood := get_tree().get_first_node_in_group("mood") as Mood
		if mood != null:
			mood.set_now(StormFront.MOOD)
	if nz != null and is_instance_valid(nz) and id in ["look_around", "batteries", "drum", "storm", "end_e", "village", "fuel", "salt_pans", "swing", "tunnel", "mast", "end_f7"]:
		var p1: PlayerRig = boot.players[0]
		if nz.sitting:
			nz.stand_from_seat(p1)
		nz.global_position = safe_spot(p1.global_position + p1.global_transform.basis * Vector3(1.5, 0, 1.5))
		nz.reset_physics_interpolation()
		nz.command(p1, "follow")
	return String(spec[1])


## The way-out puzzles at or after story step `i` back to how you first find
## them (the user replays a puzzle by jumping to it); one before it that the
## step needs (the water works' power for the bridge) as if done.
func reset_way_out(i: int) -> void:
	var st: Story = boot.story
	var photo := st.index_of("photo")
	for r in WAY_OUT_RESETS:
		var node := get_tree().get_first_node_in_group(r[0])
		if node != null and i <= st.index_of(r[1]):
			node.reset()
	var sta := get_tree().get_first_node_in_group("cooling_station") as CoolingStation
	if sta != null and i > st.index_of("coolant") and (photo < 0 or i < photo):
		sta.solve_quietly()
	# past the ramp: over it, the wheel back on; at the "wheel" step, just landed
	var rj := get_tree().get_first_node_in_group("ramp_jump") as RampJump
	if rj != null and i >= st.index_of("wheel"):
		if i == st.index_of("wheel"):
			rj.just_landed()
			st.flags["ramp_jumped"] = true
			if boot.camper != null:
				var fw: Vector3 = -rj.far_start.basis.z
				var at: Vector3 = boot.builder.poi["bridge_far"]
				van_to(at, atan2(-fw.x, -fw.z))
				boot.camper.repair_all()
				boot.camper.snap_wheel()
				boot.camper.parking_brake = true
				boot.camper.refresh_tyre_visuals()
		else:
			rj.solve_quietly()
			st.flags["ramp_jumped"] = true
	# past the water works the hose has split and been fixed: a jump to the
	# bridge (150 m from the works) split it again, with steam and the
	# "coolant hose has split" text (found 2026-10-18)
	if i > st.index_of("pour_coolant"):
		st.flags["leak_started"] = true
		st.flags["leak_fixed"] = true
		if boot.camper != null:
			boot.camper.coolant_leak = false
	# the one map: P2 has it after the pick-up; the napin once you're past
	# the windmill's chest, none at the windmill or before (it's in the chest)
	var ms: MapState = boot.map_state
	if ms != null:
		if ms.holder < 0:
			ms.holder = 1
		if i <= st.index_of("windmill"):
			ms.lose_napin()
		elif i > st.index_of("napin"):
			ms.find_napin()
		var wm := get_tree().get_first_node_in_group("windmill") as WindmillPower
		if wm != null and i > st.index_of("windmill") and not wm.caught:
			wm.from_dict({"caught": true, "chest_open": i > st.index_of("napin"), "napin_taken": i > st.index_of("napin")})


## P2's coolant jug on the van's rack with `litres` in it, as after the
## opening (the water works fills it at its tap: round 2, the user said to
## test as if it's on the van already).
func van_jug(litres: float) -> void:
	var c: Camper = boot.camper
	var jug := boot.world.find_child("HouseCoolantJug", true, false) as CoolantJug
	if jug == null:
		jug = CoolantJug.new()
		jug.name = "HouseCoolantJug"
		boot.world.add_child(jug)
	for h in jug.holders.duplicate():
		h.drop_held()
	if jug.stowed_in != null:
		jug.unstow()
	jug.litres = litres
	jug._update_mass()
	jug._refresh_prompt()
	var slot := c.storage_slots[2]
	var other := c.stowed_item(slot)
	if other != null and other != jug:
		other.unstow()
		other.global_position = c.global_transform * Vector3(3.5, 0.5, 0.0)   # beside the van, not where you stand at the rack
	jug.stow(slot)


func _puzzle(k: int) -> Array:
	var e: Array = PUZZLES[k]
	if e[1] == "village" and FishingVillage.use_harbour():
		return ["Fish truck", "village", "", "Get the van past the broken truck on the harbour road."]
	return e


## The Puzzles tab: puzzle `k` fresh, the story at its step, you both there.
func play_puzzle(k: int) -> String:
	var e := _puzzle(k)
	var st: Story = boot.story
	run("jump", st.index_of(e[1]))
	var where := String(e[0])
	if e[1] == "ghat":
		# in the van at the foot of the hairpins, facing up the road
		var road: Route = boot.builder.network.road("ghat_road")
		van_to(road.point(3), atan2(-road.forward(3).x, -road.forward(3).z))
		boot.camper.repair_all()
		teleport(boot.camper.global_transform * Vector3(-3.2, 0, -1.0))
		run("van_seat")
		for p in boot.players:
			(p as PlayerRig).has_binoculars = true
	elif e[1] == "tower" and not Plant.on("jump_at_tower"):
		_tower_jump()
	elif String(e[2]) != "":
		# planted (jump_at_tower, cw_jump_place): the tower's old placement, at the tower's middle
		var place := "coast_tower" if e[1] == "tower" else String(e[2])
		teleport_to(place)
		if st.index_of(e[1]) < st.index_of("photo"):
			var at: Vector3 = boot.builder.poi[place]
			van_to(van_spot(at + Vector3(-18, 0, 6)), 0.0)
			boot.camper.repair_all()
	if String(e[2]) == "maze_gate":
		# the van parked in the yard in front of the barn, facing the road;
		# both just out of it
		var yard: Vector3 = boot.builder.poi["barn_yard"]
		# facing along the track round the maze
		var mzn := get_tree().get_first_node_in_group("barn_maze") as BarnMaze
		var dir: Vector3 = mzn.global_transform.basis * (BarnMaze.TRACK[1] - BarnMaze.TRACK[0])
		van_to(yard, atan2(-dir.x, -dir.z))
		boot.camper.repair_all()
		# as on a real run: the opening's puncture used the spare
		boot.camper.spare_available = false
		boot.camper.refresh_tyre_visuals()
		teleport(boot.camper.global_transform * Vector3(-3.2, 0, -1.0))
	if e[1] == "windmill":
		# in the van on the lane, 30 m short of the junction gate, facing it
		var lane: Route = boot.builder.network.road("home_lane")
		var g: Vector3 = boot.builder.poi["windmill_gate"]
		var gi := 0
		for i in lane.point_count():
			if lane.point(i).distance_to(g) < lane.point(gi).distance_to(g):
				gi = i
		var vi := gi
		while vi > 0 and lane.point(vi).distance_to(g) < 30.0:
			vi -= 1
		van_to(lane.point(vi), atan2(-lane.forward(vi).x, -lane.forward(vi).z))
		boot.camper.repair_all()
		teleport(boot.camper.global_transform * Vector3(-3.2, 0, -1.0))
		run("van_seat")
	if e[1] == "bridge":
		# in the van at the run-up, facing the ramp
		var rj := get_tree().get_first_node_in_group("ramp_jump") as RampJump
		var fw: Vector3 = -rj.van_start.basis.z
		van_to(rj.van_start.origin, atan2(-fw.x, -fw.z))
		boot.camper.repair_all()
		teleport(boot.camper.global_transform * Vector3(-3.2, 0, -1.0))
		run("van_seat")
	if e[1] == "coolant":
		# the van just outside the yard's gate, where you'd pull in
		var sta := get_tree().get_first_node_in_group("cooling_station") as CoolingStation
		van_to(van_spot(sta.global_transform * Vector3(1.5, 0, 15.0)), atan2(-(sta.global_transform.basis.z).x, -(sta.global_transform.basis.z).z))
		boot.camper.repair_all()
		van_jug(0.0)
		# the hose split on the way in (the van needs the coolant)
		st.flags["leak_started"] = true
		st.flags.erase("leak_fixed")
		boot.camper.coolant_leak = true
	if e[0] == "The photo":
		st.flags.erase("photo_sent")
		st.flags.erase("photo_spot")
		st.photo_texture = null
		var bessi := get_tree().get_first_node_in_group("bessi") as Bessi
		if bessi != null:
			bessi.reset()
		var ro := get_tree().get_first_node_in_group("roses") as Roses
		if ro != null:
			ro.reset()
	if st.index_of(e[1]) < st.index_of("photo"):
		# the way out is bright (a jump back from the dark return)
		var mood := get_tree().get_first_node_in_group("mood") as Mood
		if mood != null:
			# #7 (spec L0, measured 2026-12-01): at the lay-by (90 m out) the curve never reaches the tower's 0.62
			# by itself (it stayed 1.0): the jump sets it (plant jump_bright keeps it 1.0)
			mood.set_now(0.62 if e[1] == "tower" and not Plant.on("jump_bright") else 1.0)
	return "%d. %s: reset, the story at its step, you're there." % [k + 1, where]


## #8 (The photo): park the van cleanly in the south car park, drop both players
## side by side on foot at bessi_arrival facing north up the promenade, set dusk
## immediately, hand over binoculars & map+napin, and reset Bessi & Roses.
func _photo_jump() -> void:
	var poi: Dictionary = boot.builder.poi
	var c: Camper = boot.camper
	var van_at: Vector3 = poi["photo_spot"] + Vector3(-4.0, 0.0, 6.0) if Plant.on("p8_van_on_prom") else poi.get("bessi_van_park", poi["beach"] + Vector3(-18, 0, 6))
	van_to(van_at, Bessi.VAN_PARK_YAW)
	c.repair_all()
	c.engine_on = false
	c.parking_brake = true
	c.set_headlights(false)
	var arr: Vector3 = poi.get("bessi_arrival", poi["beach"])
	var taken: Array[Vector3] = []
	var offsets := [-1.1, 1.1]
	for i in boot.players.size():
		var p: PlayerRig = boot.players[i]
		if p.seat != null:
			p.exit_vehicle()
		var spot := safe_spot(arr + Vector3(float(offsets[mini(i, 1)]), 0.0, 0.0), taken)
		taken.append(spot)
		p.global_position = spot
		p.yaw = 0.0      # facing north (-Z) along the promenade, side by side
		p.rotation.y = p.yaw
		p.pitch = 0.0
		p.velocity = Vector3.ZERO
		p._plan_vel = Vector2.ZERO
		p.has_binoculars = true
		p.set_phone_open(false)
		p.cancel_phone_charging(false)
		p.photo_gallery.clear()
		p.gallery_index = 0
		p.phone_battery = 0.16 if i == 1 else 1.0
		p._dead_beeped = false
		p.flash_dazzle_t = 0.0
		p.reset_physics_interpolation()
	boot.story.flags.erase("photo_sent")
	boot.story.flags.erase("photo_spot")
	boot.story.photo_texture = null
	boot.story.flags["photo_battery_init"] = true
	boot.story.flags.erase("photo_battery_restored")
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	if mood != null:
		mood.set_now(0.4)
	var ms: MapState = boot.map_state
	if ms != null:
		if ms.holder < 0:
			ms.holder = 1
		ms.find_napin()
	var bessi := get_tree().get_first_node_in_group("bessi") as Bessi
	if bessi != null:
		bessi.reset()
	var ro := get_tree().get_first_node_in_group("roses") as Roses
	if ro != null:
		ro.reset()


## #9 (The Five Roses): park the van safely in the south car park, drop both
## players side by side on foot at the east dune steps facing the plaza, set dusk
## immediately, hand over binoculars, full phone battery & map+napin, reset Roses
## & Evidence, and kick off the ~15 s sea-smoke roll & Five Roses rise right away.
func _roses_jump() -> void:
	var poi: Dictionary = boot.builder.poi
	var c: Camper = boot.camper
	var van_at: Vector3 = poi["photo_spot"] + Vector3(-4.0, 0.0, 6.0) if Plant.on("r9_jump_wrong_spot") else poi.get("bessi_van_park", poi["beach"] + Vector3(-18, 0, 6))
	van_to(van_at, Bessi.VAN_PARK_YAW)
	c.repair_all()
	c.engine_on = false
	c.parking_brake = true
	c.set_headlights(false)
	var centre: Vector3 = poi.get("roses", LevelBuilder.ROSE_CENTRE)
	var entry: Vector3 = poi.get("roses_entry", centre + Vector3(31.0, 0.0, 7.0))
	var to_plaza := Vector3(centre.x - entry.x, 0.0, centre.z - entry.z).normalized()
	var right := Vector3(-to_plaza.z, 0.0, to_plaza.x)
	var taken: Array[Vector3] = []
	var offsets := [-1.1, 1.1]
	for i in boot.players.size():
		var p: PlayerRig = boot.players[i]
		if p.seat != null:
			p.exit_vehicle()
		var spot := safe_spot(entry + right * float(offsets[mini(i, 1)]), taken)
		taken.append(spot)
		p.global_position = spot
		var d := centre - spot
		p.yaw = atan2(-d.x, -d.z)
		p.rotation.y = p.yaw
		p.pitch = 0.0
		p.velocity = Vector3.ZERO
		p._plan_vel = Vector2.ZERO
		p.has_binoculars = true
		p.set_phone_open(false)
		p.cancel_phone_charging(false)
		p.phone_battery = 1.0
		p._dead_beeped = false
		p.flash_dazzle_t = 0.0
		p.reset_physics_interpolation()
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	if mood != null:
		mood.set_now(0.4)
	var ms: MapState = boot.map_state
	if ms != null:
		if ms.holder < 0:
			ms.holder = 1
		ms.find_napin()
	var st: Story = boot.story
	for f in ["roses_up", "roses_open", "naresh_met", "packing", "packed"]:
		st.flags.erase(f)
	st.flags["photo_spot"] = true
	st.flags["photo_sent"] = true
	var ev := get_tree().get_first_node_in_group("evidence") as Evidence
	if ev != null:
		ev.reset()
	var ro := get_tree().get_first_node_in_group("roses") as Roses
	if ro != null:
		ro.reset()
		ro._wait_t = 0.2


## #10 (The store shutter): park the van cleanly in the south car park, place
## both players side by side on the promenade facing -X straight at Bessi Stores,
## put Naresh standing beside them following P1, set dusk mood & partial torch
## batteries (120 s), and reset BessiTasks #10 cleanly.
func _shutter_jump() -> void:
	var poi: Dictionary = boot.builder.poi
	var c: Camper = boot.camper
	var door: Vector3 = poi.get("store_door", poi.get("store", poi["beach"]))
	var van_at: Vector3 = van_spot(door + Vector3(-18.0, 0.0, 6.0)) if Plant.on("s10_jump_van_behind") else poi.get("bessi_van_park", poi["beach"] + Vector3(-18, 0, 6))
	van_to(van_at, 0.0 if Plant.on("s10_jump_van_behind") else Bessi.VAN_PARK_YAW)
	c.repair_all()
	c.engine_on = false
	c.parking_brake = true
	c.set_headlights(false)
	var taken: Array[Vector3] = []
	var offsets := [-1.1, 1.1]
	for i in boot.players.size():
		var p: PlayerRig = boot.players[i]
		if p.seat != null:
			p.exit_vehicle()
		if p.held != null:
			p.drop_held()
		var spot := safe_spot(door + Vector3(3.4, 0.0, float(offsets[mini(i, 1)])), taken)
		taken.append(spot)
		p.global_position = spot
		p.yaw = PI * 0.5          # facing -X straight at Bessi Stores
		p.rotation.y = p.yaw
		p.pitch = 0.0
		p.velocity = Vector3.ZERO
		p._plan_vel = Vector2.ZERO
		p.has_binoculars = true
		p.set_phone_open(false)
		p.cancel_phone_charging(false)
		p.phone_battery = 1.0
		p._dead_beeped = false
		p.flash_dazzle_t = 0.0
		p.flashlight_seconds = 120.0
		p.reset_physics_interpolation()
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	if mood != null:
		mood.set_now(0.4)
	var ms: MapState = boot.map_state
	if ms != null:
		if ms.holder < 0:
			ms.holder = 1
		ms.find_napin()
	var st: Story = boot.story
	st.flags.erase("n1_slip")
	st.flags.erase("batteries_got")
	var nz: Naresh = boot.naresh
	var nz_spot := safe_spot(door + Vector3(2.8, 0.0, 2.3), taken)
	if nz == null or not is_instance_valid(nz):
		nz = Naresh.spawn(boot.world, nz_spot, PI * 0.5)
		boot.naresh = nz
	if nz.sitting:
		nz.stand_from_seat(boot.players[0])
	nz.command(boot.players[0], "wait")
	nz.global_position = nz_spot
	nz.rotation.y = PI * 0.5
	nz.reset_physics_interpolation()
	nz.command(boot.players[0], "follow")
	var bt := get_tree().get_first_node_in_group("bessi_tasks") as BessiTasks
	if bt != null:
		bt.match_story()
	for h in boot.huds:
		h.dismiss_note()


## #11 (The upturned boat): park the van cleanly at the paved Bessi loop road
## boatyard lay-by facing north with low fuel (14 L, ~20% of 70 L), place both
## players side by side on the sand facing +X straight at Boat "12" & its peeking
## blue drum, put Naresh standing behind them following P1, set dusk mood,
## binoculars & fresh torches (600 s), and reset BessiTasks cleanly.
func _boat_jump() -> void:
	var poi: Dictionary = boot.builder.poi
	var c: Camper = boot.camper
	var boat_base: Vector3 = poi.get("boat", poi["beach"])
	var van_at: Vector3 = poi.get("boat_van_park", poi.get("bessi_van_park", boat_base + Vector3(-60, 0, 0)))
	var van_yaw: float = float(poi.get("boat_van_yaw", 0.0))
	van_to(van_at, van_yaw)
	c.repair_all()
	c.engine_on = false
	c.parking_brake = true
	c.set_headlights(false)
	c.fuel = 14.0
	var p_offsets := [Vector3(-5.0, 0.0, -1.2), Vector3(-5.0, 0.0, 1.2)]
	for i in boot.players.size():
		var p: PlayerRig = boot.players[i]
		if p.seat != null:
			p.exit_vehicle()
		if p.held != null:
			p.drop_held()
		var off: Vector3 = p_offsets[mini(i, 1)]
		var sx := boat_base.x + off.x
		var sz := boat_base.z + off.z
		var spot := Vector3(sx, Landscape.ground(sx, sz) + 0.1, sz)
		p.global_position = spot
		p.yaw = -PI * 0.5         # facing +X straight at the upturned boat & peeking drum
		p.rotation.y = p.yaw
		p.pitch = 0.0
		p.velocity = Vector3.ZERO
		p._plan_vel = Vector2.ZERO
		p.has_binoculars = true
		p.set_phone_open(false)
		p.cancel_phone_charging(false)
		p.phone_battery = 1.0
		p._dead_beeped = false
		p.flash_dazzle_t = 0.0
		p.flashlight_seconds = 600.0
		p.reset_physics_interpolation()
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	if mood != null:
		mood.set_now(0.4)
	var ms: MapState = boot.map_state
	if ms != null:
		if ms.holder < 0:
			ms.holder = 1
		ms.find_napin()
	var st: Story = boot.story
	for f in ["boat_rope_untied", "boat_sand_cleared", "boat_rollers_n", "boat_heaves", "boat_van_fuelled", "n2_wrong_done", "drum_free", "storm_on"]:
		st.flags.erase(f)
	var nz: Naresh = boot.naresh
	var nz_x := boat_base.x - 6.2
	var nz_z := boat_base.z
	var nz_spot := Vector3(nz_x, Landscape.ground(nz_x, nz_z) + 0.1, nz_z)
	if nz == null or not is_instance_valid(nz):
		nz = Naresh.spawn(boot.world, nz_spot, -PI * 0.5)
		boot.naresh = nz
	if nz.sitting:
		nz.stand_from_seat(boot.players[0])
	nz.command(boot.players[0], "wait")
	nz.global_position = nz_spot
	nz.rotation.y = -PI * 0.5
	nz.reset_physics_interpolation()
	nz.command(boot.players[0], "follow")
	var bt := get_tree().get_first_node_in_group("bessi_tasks") as BessiTasks
	if bt != null:
		bt.match_story()
	for h in boot.huds:
		h.dismiss_note()


## #7 (spec L0, review #15): the van parked in the lay-by ~90 m from the tower, facing down the road towards it,
## engine off, handbrake on; both out on its TOWER side at two spots along it, facing the tower; P2 the
## binoculars, P1 the map with the napin (one pair: the jobs split). Out of the keeper's round.
func _tower_jump() -> void:
	var poi: Dictionary = boot.builder.poi
	var lay: Vector3 = poi["coast_layby"]
	var fw: Vector3 = poi["coast_layby_fwd"]
	var tower: Vector3 = poi["coast_tower"]
	van_to(lay, atan2(-fw.x, -fw.z))
	var c: Camper = boot.camper
	c.repair_all()
	c.engine_on = false
	c.parking_brake = true
	c.set_headlights(false)
	var vx := c.global_transform
	var to_t := tower - vx.origin
	var s := 1.0 if vx.basis.x.dot(to_t) > 0.0 else -1.0
	print("[cw] jump: the van's tower-facing side is local %s x (%s)" % ["+" if s > 0.0 else "-", "right" if s > 0.0 else "left"])
	var taken: Array[Vector3] = []
	var along := [-1.2, 1.6]
	for i in boot.players.size():
		var p: PlayerRig = boot.players[i]
		if p.seat != null:
			p.exit_vehicle()
		var spot := safe_spot(vx * Vector3(s * 3.2, 0, float(along[mini(i, 1)])), taken)
		taken.append(spot)
		p.global_position = spot
		var d := tower - spot
		p.yaw = atan2(-d.x, -d.z)
		p.rotation.y = p.yaw
		p.pitch = 0.0
		p.velocity = Vector3.ZERO
		p._plan_vel = Vector2.ZERO
		p.reset_physics_interpolation()
	if not Plant.on("jump_no_kit"):
		for i in boot.players.size():
			(boot.players[i] as PlayerRig).has_binoculars = i == 1
		boot.map_state.holder = 0
		boot.map_state.napin = true
		boot.map_state.stamps.clear()
	var cw := get_tree().get_first_node_in_group("coast_watch")
	if cw != null:
		cw.reset()


func _place_name(key: String) -> String:
	for sec in PLACES:
		for e in sec[1]:
			if e[0] == key:
				return e[1]
	return key.replace("_", " ")


func _in_front(p: PlayerRig, dist: float) -> Vector3:
	var at := p.global_position - p.global_transform.basis.z * dist
	return Vector3(at.x, Landscape.ground(at.x, at.z) + 0.4, at.z)


# --- safe places to stand ---------------------------------------------------------

## Both players to a named place: somewhere each can stand near it (P2 a
## little to the side), out of the van if seated, facing the place.
func teleport_to(key: String) -> void:
	teleport(boot.builder.poi[key])


func teleport(at: Vector3) -> void:
	var taken: Array[Vector3] = []
	for i in boot.players.size():
		var p: PlayerRig = boot.players[i]
		if p.seat != null:
			p.exit_vehicle()
		var spot := safe_spot(at, taken)
		taken.append(spot)
		p.global_position = spot
		var d := at - spot
		if Vector2(d.x, d.z).length() > 0.5:
			p.yaw = atan2(-d.x, -d.z)
			p.rotation.y = p.yaw
		p.pitch = 0.0
		p.velocity = Vector3.ZERO
		p._plan_vel = Vector2.ZERO
		p.reset_physics_interpolation()


## Where a player can stand near `at`: rings outwards from it; at each spot
## a ray down from just above the place's own height (so decks and floors
## count, and a roof overhead doesn't), then a capsule-sized check that
## nothing solid is there. `avoid`: spots already taken (the other player).
var last_search := {}           ## why candidate spots were turned down (tests read it)


func safe_spot(at: Vector3, avoid: Array[Vector3] = []) -> Vector3:
	last_search = {"no_hit": 0, "steep": 0, "under": 0, "sea": 0, "taken": 0, "blocked": 0}
	var space := (boot.players[0] as Node3D).get_world_3d().direct_space_state
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = PlayerRig.STAND_HEIGHT + 0.1
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = 1 | 8
	var exclude: Array[RID] = []
	for p in boot.players:
		exclude.append((p as CollisionObject3D).get_rid())
	q.exclude = exclude
	for r in [0.0, 1.5, 3.0, 4.5, 6.5, 9.0, 12.0, 16.0, 22.0, 30.0]:
		var n := 1 if r == 0.0 else 12
		for k in n:
			var a := TAU * k / n
			var xz: Vector3 = at + Vector3(cos(a), 0, sin(a)) * float(r)
			var ground := Landscape.ground(xz.x, xz.z)
			var top := maxf(at.y, ground) + 2.2
			var ray := PhysicsRayQueryParameters3D.create(Vector3(xz.x, top, xz.z), Vector3(xz.x, ground - 2.0, xz.z), 1 | 8, exclude)
			var hit := space.intersect_ray(ray)
			if hit.is_empty():
				last_search["no_hit"] += 1
				continue
			var feet: Vector3 = hit["position"]
			if (hit["normal"] as Vector3).y < 0.7:
				last_search["steep"] += 1
				continue                              # too steep to stand on
			if feet.y < ground - 0.3:
				last_search["under"] += 1
				continue                              # under the ground
			if Landscape.coast_inland(feet.x, feet.z) < 2.0 and feet.y < Landscape.SEA_Y + 0.3:
				last_search["sea"] += 1
				continue                              # in the sea (inland ground can be lower)
			var near_taken := false
			for t in avoid:
				if t.distance_to(feet) < 1.2:
					near_taken = true
			if near_taken:
				last_search["taken"] += 1
				continue
			q.transform = Transform3D(Basis(), feet + Vector3.UP * (shape.height * 0.5 + 0.08))
			var hits := space.intersect_shape(q, 1)
			if hits.is_empty():
				return feet + Vector3.UP * 0.08
			last_search["blocked"] += 1
			last_search["by"] = String((hits[0]["collider"] as Node).name) if hits[0]["collider"] is Node else "?"
	return Vector3(at.x, Landscape.ground(at.x, at.z) + 0.3, at.z)


## Clear ground for the van near `at` (a box the van's size, on the ground).
func van_spot(at: Vector3) -> Vector3:
	var space := (boot.players[0] as Node3D).get_world_3d().direct_space_state
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.8, 2.6, 6.6)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = 1 | 8
	var exclude: Array[RID] = [(boot.camper as CollisionObject3D).get_rid()]
	for p in boot.players:
		exclude.append((p as CollisionObject3D).get_rid())
	q.exclude = exclude
	for r in [0.0, 3.0, 6.0, 10.0, 15.0, 22.0]:
		var n := 1 if r == 0.0 else 12
		for k in n:
			var a := TAU * k / n
			var xz: Vector3 = at + Vector3(cos(a), 0, sin(a)) * float(r)
			var g := Landscape.ground(xz.x, xz.z)
			q.transform = Transform3D(Basis(), Vector3(xz.x, g + 1.6, xz.z))
			if space.intersect_shape(q, 1).is_empty():
				return Vector3(xz.x, g, xz.z)
	return at


func van_to(at: Vector3, yaw: float) -> void:
	var c: Camper = boot.camper
	for p in boot.players:
		if p.seat != null:
			p.exit_vehicle()
	c.freeze = false
	c.linear_velocity = Vector3.ZERO
	c.angular_velocity = Vector3.ZERO
	c.parking_brake = true
	c.global_transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(at.x, Landscape.ground(at.x, at.z) + 0.9, at.z))
	c.snap_visuals()
	c.set_deferred("freeze", false)
