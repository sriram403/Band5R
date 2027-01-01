class_name DevMenu
extends Control

## Test menu (F1): set up any moment of the game in seconds. First two tabs in
## big rows, one click each (dev/SkipTo.gd): Skip to (the story so far) and Try
## a mechanism. Then: Puzzles (start one fresh), Places (both players to a place), Story (the
## moments between the puzzles) and Tools (the van, things, light and
## weather). The game pauses while it is open. Cut down to what is used (the
## user, 2026-12-22): actions with no row still work for the tests.
##
## Keys: Left / Right change tab, Up / Down pick, Page Up / Down jump, a
## letter jumps to the next row starting with it, Enter does it, F2 light or
## dark, F1 or Esc closes. The mouse works too: click a tab, click an item,
## double-click (or the button) to do it.
##
## Teleports never drop you into a building: `safe_spot` looks outwards from
## the place for somewhere a player can stand (a floor, a deck or the ground,
## with room above it) and turns you to face the place.

## The tabs' names in the code; what the user reads is TAB_NAMES.
const TABS := ["Skip", "Try", "Puzzles", "Travel", "Story", "Van"]
const TAB_NAMES := ["Skip to", "Try a mechanism", "Puzzles", "Places", "Story", "Tools"]
const BIG := ["Skip", "Try"]            ## these in big rows, done with one click

## The Puzzles tab (the user, 2026-10-05: to replay a puzzle after doing it):
## the 16 puzzles of `notes/TEST_PUZZLES.md`, in journey order. Enter puts it
## back to how you first find it, sets the story to its step and puts you
## there. [name, story step, place ("" = the step's own place), what it is]
const PUZZLES := [
	["The windmill", "windmill", "", "One holds the lever, the other head-butts the sliding legs back. Then climb up for the map pin.\n\nYou start in the van at the closed gate."],
	["The coolant", "coolant", "facility", "One pumps, one turns the valves, and neither sees the other's side. Fill the blue tank for coolant, at the water works.\n\nYou start by the van at the gate."],
	["The barn maze", "choose_road", "maze_gate", "Optional. One guides from the top of the silo, the other walks the hedges. Snow comes halfway.\n\nYou start by the van at the barn."],
	["The lookout boards", "choose_road", "lookout", "Optional. One finds pictures through the binoculars, the other solves riddles and sets the dials.\n\nYou start at the box with the dials."],
	["The ramp jump", "bridge", "", "Jump the river at about 60 km/h, then get your wheel out of the hut and back on.\n\nYou start in the van on the run-up."],
	["The ghat pace notes", "ghat", "", "Fog on the hill road. The passenger reads out the bends. Then something sees the van.\n\nYou start in the van at the foot of the hill."],
	["The coast watchtower", "tower", "coast_layby", "Sneak past the creature walking round the tower, climb up and pin the lighthouse on the map.\n\nYou start by the van at the lay-by."],
	["The photo", "photo", "", "Only P2 has Naresh's photo. Find the spot and take it again.\n\nYou start on the promenade."],
	["The Five Roses", "roses", "", "Wake the stones in the order of your trip. One holds a stone down while the other finds the next.\n\nYou start at the dune steps."],
	["The store shutter", "batteries", "", "Naresh holds the shutter, then shuts you in. Make his chai, get out and carry the battery crate.\n\nYou start outside the store with him."],
	["The upturned boat", "drum", "", "There is fuel under the boat. Free it, put rollers under it and push with the wave.\n\nYou start on the sand with Naresh."],
	["The fishing village (the decoy)", "village", "", "Naresh as bait on the jetty, the roof key, his refuel mistake."],
	["The salt pans", "salt_pans", "", "Cross open salt with something watching from a tower. Hide behind salt heaps or a moving wind screen.\n\nYou start by the van with Naresh."],
	["The estuary bridge", "swing", "", "Turn the bridge back across the water with a boat tied to it. One works the wheel, one the rope.\n\nYou start at the landing with Naresh."],
	["The Last Lamp (rail tunnel)", "tunnel", "", "A gate blocks the tunnel. One moves a lamp from the road, the other sneaks through the dark passage to raise it.\n\nYou start by the van with Naresh."],
	["Call Home (radio mast)", "mast", "", "Point three dishes in a storm. One climbs, one works the hill, Naresh talks on the radio.\n\nYou start at the foot of the mast. P2 has the flare gun."],
]

## Way-out puzzles and the step each belongs to: a jump (Story or Puzzles) to
## that step or before puts it back to how you first find it.
const WAY_OUT_RESETS := [["windmill", "windmill"], ["barn_maze", "choose_road"],
	["lookout_relay", "choose_road"], ["cooling_station", "coolant"], ["ramp_jump", "bridge"],
	["ghat", "ghat"], ["coast_watch", "tower"], ["fishing_harbour", "village"]]

## The trip, in order: [section, [[poi key, name, what's there], ...]].
## Places missing from the world (a gym) are left out.
const PLACES := [
	["The opening", [
		["homestead", "Home", "P1's house, with the van outside."],
		["town_fuel", "Town Fuel", "Dead pumps, a locked shop."],
		["p2_home", "P2's house", "P2's home, at the top of the steep drive."],
	]],
	["The way out", [
		["j1", "Junction by the windmill", "Valley Road or Ridge Track."],
		["windmill", "Windmill", "Puzzle 1."],
		["windmill_top", "Top of the windmill", "The chest with the map pin."],
		["dock", "Mirror Lake dock", "Valley Road. Naresh's bench."],
		["billboard", "Billboard", "Valley Road. \"Bessi and the 5 Roses\"."],
		["barn", "Barn", "Valley Road. The maze is behind it."],
		["silo_top", "Top of the silo", "Where the maze guide stands. Puzzle 3."],
		["maze_gate", "Maze entrance", "The gate and the flags."],
		["lookout", "Lookout", "Ridge Track. Puzzle 4."],
		["lookout_deck", "Top of the lookout", "The binoculars are here."],
		["gas_station", "Last Fuel", "Dead pumps, with fuel cans behind the kiosk."],
		["facility", "Water works", "Puzzle 2, the coolant."],
		["ramp_foot", "Ramp", "Puzzle 5. Naresh's note is on the post."],
		["bridge_far", "Over the river", "Where the van lands, by the hut."],
		["j3", "Foot of the hill road", "Puzzle 6 starts here."],
		["ghat_pass", "Top of the pass", "The road down to the sea begins."],
		["coast_layby", "Lay-by before the watchtower", "Puzzle 7 starts here."],
		["coast_tower_deck", "Top of the coast watchtower", "First sight of the sea."],
	]],
	["Bessi", [
		["beach", "Bessi beach", "The sand by the promenade."],
		["radio_stall", "Radio chai stall", "Naresh's note is here."],
		["photo_spot", "Photo spot", "The stone ledge to stand on. Puzzle 8."],
		["roses", "Five Roses", "Puzzle 9."],
		["camp", "Naresh's camp", "Inside the fifth rose."],
		["store_door", "Bessi Stores", "Puzzle 10."],
		["boat_push", "Upturned boat", "Puzzle 11."],
	]],
	["The way back", [
		["fishing_village", "Fishing harbour", "The fish truck and the crane. Puzzle 12."],
		["salt_pans_start", "Start of the salt pans", "Puzzle 13."],
		["estuary_bridge", "Estuary bridge", "Puzzle 14."],
		["tunnel", "Tunnel gate", "Inside the hill. Puzzle 15."],
		["tunnel_out", "Tunnel exit", "The road out, below the radio mast."],
		["radio_mast", "Radio mast", "On top of the hill. Puzzle 16."],
		["naresh_home", "Naresh's home", "His mother and sister live here."],
		["end_tower_deck", "Top of the old watchtower", "You can see the whole trip from here."],
	]],
]

## Which way both of you look on landing: [look at, from which side, how far
## back (0 = where that side's point is), clear view in front], in metres. A
## place not here looks along its longest open view.
const FACING := {
	"homestead": ["letter", "camper_spawn", 9.0, 5.0],
	"town_fuel": ["town_fuel", "town_can", 7.0, 3.0],
	"p2_home": ["p2_home", "p2_drive_mid", 11.0, 5.0],
	"j1": ["windmill", "j1", 0.0, 8.0],
	"windmill": ["windmill", "windmill_lever", 10.0, 4.0],
	"dock": ["fragment_dock", "dock", 0.0, 4.0],
	"barn": ["barn", "barn_yard", 0.0, 6.0],
	"maze_gate": ["maze_gate", "barn_yard", 5.0, 3.0],
	"lookout": ["lookout", "lookout_ramp_foot", 12.0, 4.0],
	"relay_box": ["relay_box", "lookout_ramp_foot", 3.5, 2.0],
	"gas_station": ["gas_station", "j2", 12.0, 5.0],
	"facility": ["valve_a", "radiator_yard", 6.0, 3.0],
	"ramp_foot": ["ramp_lip", "ramp_approach", 20.0, 6.0],
	"bridge_far": ["far_hut", "bridge_far", 0.0, 4.0],
	"j3": ["hairpin_1", "j3", 0.0, 8.0],
	"coast_layby": ["coast_tower", "coast_layby", 0.0, 8.0],
	"beach": ["lighthouse", "beach", 0.0, 8.0],
	"radio_stall": ["radio_stall", "beach", 4.5, 2.0],
	"photo_spot": ["memorial_spire", "photo_spot", 0.0, 4.0],
	"roses": ["rose_windmill", "roses", 0.0, 3.0],
	"store_door": ["store", "store_door", 0.0, 1.5],
	"boat_push": ["boat", "boat_push", 0.0, 1.5],
	"fishing_village": [Vector3(1654, 4, -680), Vector3(1651, 4, -642), 0.0, 8.0],
	"salt_pans_start": ["salt_gantry", "salt_pans_start", 0.0, 8.0],
	"estuary_bridge": ["swing_controls", "swing_near", 0.0, 6.0],
	"tunnel": ["tunnel_gate", "tunnel_in", 8.0, 5.0],
	"radio_mast": ["radio_mast", "mast_foot", 9.0, 3.0],
	"mast_foot": ["generator", "mast_foot", 5.0, 2.0],
	"naresh_home": ["naresh_door", "naresh_home_road", 0.0, 4.0],
}

## The Story tab: the moments between the puzzles. [section, [[step, name,
## where you start], ...]]. Each puts you both and the van there.
const STORY_ROWS := [
	["The way out", [
		["read_letter", "The start: the note on the porch", "By the porch at home."],
		["napin", "Climb the windmill", "At the ladder, the windmill turning."],
		["choose_road", "Pick a road", "In the van at the junction. Valley Road or Ridge Track."],
		["refuel", "Find fuel at Last Fuel", "At the dead pumps, the tank low."],
		["pour_coolant", "Pour the coolant in", "At the water works, the blue tank full."],
		["wheel", "Get your wheel back", "Over the river, the wheel in the hut."],
		["hide_van", "Hide the van", "In the van on the hill road, just before something sees you."],
		["to_tower", "Drive down to the watchtower", "In the van at the top of the pass."],
		["to_beach", "Drive down to Bessi", "In the van past the watchtower."],
	]],
	["Bessi", [
		["naresh", "Meet Naresh", "At the open roses."],
		["look_around", "Look round his camp", "At his camp while he packs."],
		["storm", "The storm is coming", "By the van on the coast road with Naresh."],
	]],
	["The way back", [
		["end_f3", "Drive to the salt pans", "In the van past the fish truck."],
		["end_f4", "Drive to the estuary bridge", "In the van past the salt pans."],
		["end_f5", "Drive to the rail tunnel", "In the van over the bridge."],
		["end_f6", "Go up to the radio mast", "In the van outside the tunnel, the flare gun on its rack."],
		["end_f7", "Take Naresh home", "By the van near his home."],
		["drive_home", "Drive home in the sun", "By the van outside Naresh's home."],
		["the_end", "The end", "In the van close to home. The ending plays."],
	]],
]

## Story steps that start in the van on a road: [road, near this place, metres
## on towards the next, the next place, the light].
const DRIVE_STEPS := {
	"choose_road": ["home_lane", "j1", 0.0, "j1", 1.0],
	"hide_van": ["ghat_road", "hairpin_1", -60.0, "ghat_pass", 0.8],
	"to_tower": ["beach_road", "ghat_pass", 6.0, "beach", 0.7],
	"to_beach": ["beach_road", "coast_layby", 25.0, "beach", 0.62],
	"end_f3": ["coast_road", Vector3(1654, 4, -680), 70.0, "salt_pans_start", StormFront.MOOD],
	"end_f4": ["coast_road", "salt_pans_end", 12.0, "swing_near", StormFront.MOOD],
	"end_f5": ["coast_road", "estuary_bridge", 60.0, "tunnel_in", StormFront.MOOD],
	"end_f6": ["coast_road", "tunnel_out", 10.0, "naresh_home_road", StormFront.MOOD],
	"the_end": ["west_road", "homestead", -110.0, "homestead", 1.0],
}

const MOODS := [
	[1.0, "Bright day", "Leaving home, and the drive home."], [0.62, "Grey", "The coast watchtower."],
	[0.4, "Dusk", "Bessi."], [0.3, "Storm dark", "The way back."],
]

## The look: black, white and red, red only on the button that does it.
const DARK := {"bg": Color(0.05, 0.05, 0.05, 0.97), "panel": Color(0.09, 0.09, 0.09), "line": Color(0.28, 0.28, 0.28),
	"edge": Color(0.9, 0.9, 0.9), "text": Color(0.96, 0.96, 0.96), "soft": Color(0.66, 0.66, 0.66), "pick": Color(0.22, 0.22, 0.22)}
const LIGHT := {"bg": Color(0.98, 0.98, 0.98, 0.98), "panel": Color(1, 1, 1), "line": Color(0.78, 0.78, 0.78),
	"edge": Color(0.08, 0.08, 0.08), "text": Color(0.06, 0.06, 0.06), "soft": Color(0.36, 0.36, 0.36), "pick": Color(0.88, 0.88, 0.88)}
const RED := Color(0.80, 0.09, 0.11)

var light_look := false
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
	var cfg := ConfigFile.new()
	if cfg.load(GameSettings.PATH) == OK:
		light_look = bool(cfg.get_value("test_menu", "light", false))
	_build()
	visible = false


## F2 or the button at the top: light or dark, remembered.
func set_light_look(on: bool) -> void:
	light_look = on
	if not boot.testing:
		var cfg := ConfigFile.new()
		cfg.load(GameSettings.PATH)
		cfg.set_value("test_menu", "light", on)
		cfg.save(GameSettings.PATH)
	for n in get_children():
		remove_child(n)
		n.queue_free()
	_tabs.clear()
	_build()
	_refresh()


# --- building the window ---------------------------------------------------------

func _build() -> void:
	var k: Dictionary = LIGHT if light_look else DARK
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
	_panel.custom_minimum_size = Vector2(1000, 780)
	_panel.add_theme_stylebox_override("panel", _box(k.bg, k.edge, 1, 20))
	centre.add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_panel.add_child(v)
	# title row
	var head := HBoxContainer.new()
	v.add_child(head)
	_title = _label("TEST MENU", 22, k.text)
	head.add_child(_title)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	head.add_child(_label("Game paused. F1 or Esc closes this.    ", 14, k.soft))
	var look := Button.new()
	look.text = "Dark (F2)" if light_look else "Light (F2)"
	look.focus_mode = Control.FOCUS_NONE
	look.add_theme_font_size_override("font_size", 14)
	for state in ["normal", "hover", "pressed"]:
		look.add_theme_stylebox_override(state, _box(k.panel if state == "normal" else k.pick, k.line, 1, 6))
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		look.add_theme_color_override(state, k.text)
	look.pressed.connect(func(): set_light_look(not light_look))
	head.add_child(look)
	_context = _label("", 15, k.soft)
	_context.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_context)
	# tabs
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	v.add_child(tabs)
	for i in TABS.size():
		var b := Button.new()
		b.text = "  %s  " % TAB_NAMES[i]
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_stylebox_override("normal", _box(k.panel, k.line, 1, 8))
		b.add_theme_stylebox_override("hover", _box(k.pick, k.edge, 1, 8))
		b.add_theme_stylebox_override("pressed", _box(k.edge, k.edge, 1, 8))
		b.add_theme_stylebox_override("hover_pressed", _box(k.edge, k.edge, 1, 8))
		b.add_theme_color_override("font_color", k.text)
		b.add_theme_color_override("font_hover_color", k.text)
		b.add_theme_color_override("font_pressed_color", k.bg)
		b.add_theme_color_override("font_hover_pressed_color", k.bg)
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
	_list.add_theme_stylebox_override("panel", _box(k.panel, k.line, 1, 8))
	for state in ["selected", "selected_focus", "hovered_selected", "hovered_selected_focus"]:
		_list.add_theme_stylebox_override(state, _box(k.pick, k.edge, 1, 4))
	_list.add_theme_stylebox_override("hovered", _box(k.pick, k.pick, 1, 4))
	_list.add_theme_color_override("font_color", k.text)
	_list.add_theme_color_override("font_hovered_color", k.text)
	_list.add_theme_color_override("font_selected_color", k.text)
	_list.add_theme_color_override("font_hovered_selected_color", k.text)
	_list.add_theme_color_override("guide_color", Color(0, 0, 0, 0))
	_list.item_selected.connect(func(i: int): _select(i, false))
	_list.item_clicked.connect(func(i: int, _at: Vector2, b: int) -> void:
		if b == MOUSE_BUTTON_LEFT and TABS[tab] in BIG:
			_select(i, false)
			activate())
	_list.item_activated.connect(func(i: int): _select(i, false); activate())
	body.add_child(_list)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 10)
	body.add_child(side)
	var dpanel := PanelContainer.new()
	dpanel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dpanel.add_theme_stylebox_override("panel", _box(k.panel, k.line, 1, 14))
	side.add_child(dpanel)
	_detail = RichTextLabel.new()
	_detail.bbcode_enabled = true
	_detail.scroll_active = true
	_detail.add_theme_font_size_override("normal_font_size", 17)
	_detail.add_theme_color_override("default_color", k.text)
	_detail.add_theme_font_size_override("bold_font_size", 19)
	dpanel.add_child(_detail)
	_go = Button.new()
	_go.text = "Go  (Enter)"
	_go.focus_mode = Control.FOCUS_NONE
	_go.add_theme_font_size_override("font_size", 17)
	_go.custom_minimum_size = Vector2(0, 44)
	_go.add_theme_stylebox_override("normal", _box(RED, RED, 1, 8))
	_go.add_theme_stylebox_override("hover", _box(RED.lightened(0.12), RED.lightened(0.12), 1, 8))
	_go.add_theme_stylebox_override("pressed", _box(RED.darkened(0.2), RED.darkened(0.2), 1, 8))
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		_go.add_theme_color_override(state, Color.WHITE)
	_go.pressed.connect(activate)
	side.add_child(_go)
	_status = _label("", 16, k.text)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(_status)
	v.add_child(_label("Left / Right: tabs   ·   Up / Down: pick   ·   Letter: find   ·   Enter or double-click: go", 14, k.soft))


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
		KEY_F2:
			set_light_look(not light_look)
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
	for sec in PLACES:
		var entries: Array = []
		for e in sec[1]:
			if poi.has(e[0]):
				entries.append(_row(e[1], "teleport", e[0], _about(e[1], e[2])))
		if not entries.is_empty():
			rows.append(_header(sec[0]))
			rows.append_array(entries)
	return rows


func _about(title: String, text: String) -> String:
	return "[b]%s[/b]\n\n%s" % [title, text]


func _rows_for(t: int) -> Array:
	match TABS[t]:
		"Skip":
			return Boot.SKIP.JUMPS.map(func(j: Array) -> Dictionary: return _row(j[1], "skip_to", j[0], _about(j[1], j[3])))
		"Try":
			return Boot.SKIP.TRIES.map(func(m: Array) -> Dictionary: return _row(m[1], "skip_to", m[0], _about(m[1], m[6])))
		"Travel":
			return _travel_rows()
		"Story":
			var st: Story = boot.story
			var rows: Array = [_row("Skip the opening" if st.opening_mode else "Skip to the next step", "skip", null,
				_about("Skip", "Carry on as if you had met at P2's house." if st.opening_mode else "Moves the story on one step. You stay where you are."))]
			for sec in STORY_ROWS:
				var entries: Array = []
				for e in sec[1]:
					var i := st.index_of(e[0])
					if i < 0:
						continue
					var now := i == st.index and not st.opening_mode
					entries.append(_row(String(e[1]) + ("   (now)" if now else ""), "jump", i, _about(e[1], e[2])))
				if not entries.is_empty():
					rows.append(_header(sec[0]))
					rows.append_array(entries)
			return rows
		"Puzzles":
			var rows: Array = [_header("Start a puzzle fresh")]
			for k in PUZZLES.size():
				var e := _puzzle(k)
				rows.append(_row("%2d. %s" % [k + 1, e[0]], "puzzle", k, _about("%d. %s" % [k + 1, e[0]], e[3])))
			for q in [["first", "at P1's gate", KnotEvents.HOME, "right before P1's gate"], ["second", "after the station", KnotEvents.FIRST, "on P1's way to P2"], ["easy", "Easy", KnotEvents.FIRST, "somewhere on the way back"], ["medium", "Medium", KnotEvents.SECOND, "on the way to the windmill"], ["hardest", "Hard", KnotEvents.SECOND, "on the way to the windmill"]]:
				rows.append(_row("Jammed junction: %s" % String(q[1]).to_lower(), "jam", q, _about("Jammed junction: %s" % String(q[1]).to_lower(),
					"Cars stuck at a side road %s. Get out and wave them on or back.\n\nAnother one of its kind every time. You start in the van, just before it." % q[3])))
			rows.append(_header("Playing alone"))
			rows.append(_row("TAB keeps your hold: %s" % ("on" if boot.keep_holding else "off"), "keep_holding", null,
				_about("Playing alone", "TAB swaps players. When this is on, the player you leave keeps holding what they held, and their screen says HOLDING. TAB back and let go to release.")))
			return rows
		"Van":
			var rows: Array = [_header("The van"),
				_row("Bring the van here, fixed", "van_here", null, _about("Bring the van here", "Parks it near P1 with the handbrake on. Everything works.")),
				_row("Fix the van", "van_fix", null, _about("Fix the van", "Full tank, coolant, battery and tyres. Damage gone, tarp off, back on its wheels.")),
				_row("Both get in", "van_seat", null, _about("Both get in", "P1 drives, P2 sits beside.")),
				_header("Add things"),
				_row("Full fuel can", "spawn_can", 1.0, _about("Full fuel can", "In front of P1.")),
				_row("Cardboard box to hide in", "spawn_box", null, _about("Cardboard box", "In front of P1. Press E to pick it up, E again to get under it.")),
				_row("Creature, 25 m away", "spawn_creature", null, _about("Creature", "In front of P1, looking at them.")),
				_row("Binoculars for both", "binoculars", null, _about("Binoculars", "Hold the right mouse button or LT to look.")),
				_row("Naresh, beside P1", "spawn_naresh", null, _about("Naresh", "He follows P1. Hold V or D-pad up to give him a job.")),
				_header("Light and weather")]
			for m in MOODS:
				rows.append(_row(m[1], "mood", m[0], _about(m[1], "%s\n\nThe story may change it back." % m[2])))
			var st := get_tree().get_first_node_in_group("storm") as Storm
			if st != null:
				rows.append(_row("Stop the storm" if st.intensity > 0.01 else "Start the storm", "storm_toggle", null, _about("The storm", "Rain, thick fog, lightning, wind and a wet road.")))
			if boot.gym != "":
				rows.append(_header("Practice map"))
				rows.append(_row("Back to the game", "load", "", _about("Back to the game", "Starts the world again.")))
			return rows
	return []


# --- showing and picking ---------------------------------------------------------

func _refresh() -> void:
	if not open:
		return
	for i in _tabs.size():
		_tabs[i].button_pressed = i == tab
	_rows = _rows_for(tab)
	var big: bool = TABS[tab] in BIG
	_list.add_theme_font_size_override("font_size", 28 if big else 16)
	_list.add_theme_constant_override("v_separation", 26 if big else 4)
	_list.clear()
	for r in _rows:
		var idx := _list.add_item(("   " + r["text"]) if not r["header"] else String(r["text"]).to_upper())
		if r["header"]:
			_list.set_item_selectable(idx, false)
			_list.set_item_custom_fg_color(idx, (LIGHT if light_look else DARK).soft)
	var sel: int = _sel.get(tab, -1)
	if sel < 0 or sel >= _rows.size() or _rows[sel]["header"]:
		sel = _first_selectable(0, 1)
	_select(sel, true)
	_update_context()


func _update_context() -> void:
	var st: Story = boot.story
	var p1: PlayerRig = boot.players[0]
	_context.text = "%sP1 is near %s   ·   Now: %s   ·   %d fps" % [
		"Practice map   ·   " if boot.gym != "" else "", SaveGame.nearest_place(boot, p1.global_position),
		st.objective_text(0), Engine.get_frames_per_second()]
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
	if is_inside_tree():
		_refresh()


# --- doing it -------------------------------------------------------------------

func run(action: String, arg = null) -> void:
	var p1: PlayerRig = boot.players[0]
	var c: Camper = boot.camper
	if action in ["teleport", "jump", "puzzle", "van_seat", "van_here"]:
		_let_go_all()
	match action:
		"skip_to":
			if boot.has_node("NetCoop"):
				_note = "Not in an online game."
				return
			if open:
				toggle()
			Boot.SKIP.go(boot, String(arg))
		"teleport":
			teleport_to(String(arg))
			_note = "You're both at: %s." % _place_name(String(arg))
			_clear_messages()
		"skip":
			boot.story.skip()
			_note = "Now: " + boot.story.objective_text(0)
		"jump":
			boot.story.jump_to(int(arg))
			_fresh_kit()
			reset_way_out(int(arg))
			go_to_step(String(boot.story.current()["id"]))
			_note = "Now: " + boot.story.objective_text(0)
			_clear_messages()
		"puzzle":
			_note = play_puzzle(int(arg))
			_clear_messages()
		"jam":
			_let_go_all()
			var ev: KnotEvents = boot.builder.traffic.events
			var j := ev.set_up(arg[0], ev.draw(arg[0]), arg[2], false)
			var there := j.from_van()
			van_to(there.origin, there.basis.get_euler().y)
			c.repair_all()
			_seat_both()
			_note = "The road is jammed ahead."
			_clear_messages()
		"keep_holding":
			boot.keep_holding = not boot.keep_holding
			_note = "TAB keeps holding: %s." % ("on" if boot.keep_holding else "off")
		"van_flat":
			c.engine_on = false
			c.battery = 0.0
			_note = "The battery's flat."
		"van_here":
			var at := _van_beside(p1)
			van_to(at, p1.yaw)
			c.repair_all()
			var off := Vector2(at.x - p1.global_position.x, at.z - p1.global_position.z).length()
			_note = "The van is here, fixed, handbrake on." if off <= 10.0 else "The van is %d m away, on the nearest clear ground. Fixed, handbrake on." % roundi(off)
		"van_fix":
			c.repair_all()
			_note = "The van is fixed."
		"van_seat":
			_seat_both()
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
			_note = "%s can is in front of P1." % ("A full" if float(arg) > 0.5 else "An empty")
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
			_note = "A creature is 25 m in front of P1."
		"spawn_box":
			var bx := CardboardBox.new()
			boot.world.add_child(bx)
			bx.global_position = _in_front(p1, 2.0)
			_note = "A cardboard box is in front of P1."
		"spawn_naresh":
			var at := _in_front(p1, 2.5)
			if boot.naresh == null or not is_instance_valid(boot.naresh):
				boot.naresh = Naresh.spawn(boot.world, at, p1.yaw + PI)
			else:
				boot.naresh.command(p1, "wait")
				boot.naresh.global_position = at
				boot.naresh.reset_physics_interpolation()
			boot.naresh.command(p1, "follow")
			_note = "Naresh is following P1."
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
			_note = "You both have binoculars."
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
			_note = "The light has changed."
			for m in MOODS:
				if is_equal_approx(m[0], float(arg)):
					_note = "Light: %s." % String(m[1]).to_lower()
		"load":
			Boot.gym_request = String(arg)
			get_tree().paused = false
			get_tree().reload_current_scene()


func _seat_both() -> void:
	var c: Camper = boot.camper
	var p1: PlayerRig = boot.players[0]
	var q: PlayerRig = boot.players[1]
	if p1.seat == null:
		p1.enter_seat(c, c.seat_nodes["driver"], "driver")
	if q.seat == null:
		q.enter_seat(c, c.seat_nodes["passenger"], "passenger")


## Before any jump: whatever either player is in the middle of ends here (a
## ladder, the crane, the water, a box, being taken, a delayed pull-back).
func _let_go_all() -> void:
	if Plant.on("menu_no_let_go"):
		return
	for tk in get_tree().get_nodes_in_group("taken"):
		tk.cancel()
	get_tree().call_group("menu_let_go", "let_go_all")
	for p in boot.players:
		(p as PlayerRig).let_go_of_everything()


## Messages of the place you left don't follow you.
func _clear_messages() -> void:
	for p in boot.players:
		(p as PlayerRig).clear_messages()


## Every jump starts with full torches and phones (#8 and #10 then set their own).
func _fresh_kit() -> void:
	if Plant.on("kit_stays"):
		return
	for p: PlayerRig in boot.players:
		p.flashlight_seconds = 600.0
		p.phone_battery = 1.0
		p._dead_beeped = false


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
	if boot.gym != "":
		return ""
	if DRIVE_STEPS.has(id):
		_drive_step(id)
		return ""
	if _way_out_step(id) or not STEP_PLACES.has(id):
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
		c.repair_all()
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
	if id in ["storm", "end_e", "salt_pans", "end_f7", "drive_home"]:
		_beside_van()
	elif id == "mast":
		land("mast_foot")
	elif id == "naresh":
		land("roses")
	else:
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
	_hand_flare_gun(id)
	# Naresh with you from the evidence on (before that he's in the rose, or not yet found)
	var nz: Naresh = boot.naresh
	if id == "fuel":
		c.fuel = FishingVillage.LOW_FUEL
	if id in ["storm", "end_e", "village", "fuel", "salt_pans", "swing", "tunnel", "mast", "end_f7"]:
		# the return's dusk at once (it would ease down from the day over a minute)
		var mood := get_tree().get_first_node_in_group("mood") as Mood
		if mood != null:
			mood.set_now(StormFront.MOOD)
	if id in ["look_around", "batteries", "drum", "storm", "end_e", "village", "fuel", "salt_pans", "swing", "tunnel", "mast", "end_f7"]:
		_naresh_beside()
	return String(spec[1])


func _hand_flare_gun(id: String) -> void:
	if id in FLARE_STEPS:
		var rt := get_tree().get_first_node_in_group("rail_tunnel") as RailTunnel
		var q := boot.players[1] as PlayerRig
		if rt != null and rt.gun != null and is_instance_valid(rt.gun) and rt.gun.holders.is_empty() and q.held == null:
			if rt.gun.stowed_in != null:
				rt.gun.unstow()
			rt.gun.global_position = q.global_position + Vector3.UP
			q.pick_up(rt.gun)
			rt.gun._refresh_prompt()


func _naresh_beside() -> void:
	var nz: Naresh = boot.naresh
	if nz == null or not is_instance_valid(nz):
		return
	var p1: PlayerRig = boot.players[0]
	if nz.sitting:
		nz.stand_from_seat(p1)
	var by: Vector3 = p1.global_position + p1.global_transform.basis * Vector3(1.5, 0, 1.5)
	if p1.seat != null:
		by = boot.camper.global_transform * Vector3(-3.2, 0, 2.0)
	nz.global_position = safe_spot(by)
	nz.reset_physics_interpolation()
	nz.command(p1, "follow")


## A story step on the road: the van there, both of you in it.
func _drive_step(id: String) -> void:
	var spec: Array = DRIVE_STEPS[id]
	var st: Story = boot.story
	for cr in get_tree().get_nodes_in_group("creature"):
		(cr as Creature).back_to_post()
	if id == "hide_van":
		# the creature comes by itself round the first bend: the hill as first found
		var gh := get_tree().get_first_node_in_group("ghat")
		if gh != null:
			gh.reset()
		for f in ["ghat_glimpse", "first_attack", "first_attack_over"]:
			st.flags.erase(f)
	elif id in ["to_tower", "to_beach"]:
		for f in ["ghat_glimpse", "first_attack", "first_attack_over"]:
			st.flags[f] = true
	var road: Route = boot.builder.network.road(spec[0])
	var near := _at(spec[1])
	var goal := _at(spec[3])
	var i := int(road.nearest(near.x, near.z)["index"])
	var to := int(road.nearest(goal.x, goal.z)["index"])
	var way := 1 if to >= i else -1
	if float(spec[2]) < 0.0 and to == i:
		way = 1 if i > road.point_count() / 2 else -1       # short of a road's end, facing it
	var left := absf(float(spec[2]))
	var step := way if float(spec[2]) >= 0.0 else -way
	while left > 0.0 and i + step >= 1 and i + step < road.point_count() - 1:
		left -= road.point(i).distance_to(road.point(i + step))
		i += step
	var f := road.forward(i) * float(way)
	van_to(road.point(i), atan2(-f.x, -f.z))
	boot.camper.repair_all()
	_beside_van()
	_hand_flare_gun(id)          # hands must be free of the seat; getting in puts it on the rack
	_seat_both()
	var back := id.begins_with("end_f")
	for p: PlayerRig in boot.players:
		if back or id in ["to_tower", "to_beach", "the_end"]:
			p.has_binoculars = true
	if back:
		_naresh_beside()
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	if mood != null:
		mood.set_now(float(spec[4]))


## The way out's steps on foot. True if `id` is one of them.
func _way_out_step(id: String) -> bool:
	if id not in ["read_letter", "napin", "refuel", "pour_coolant", "wheel"]:
		return false
	var st: Story = boot.story
	var poi: Dictionary = boot.builder.poi
	var c: Camper = boot.camper
	match id:
		"read_letter":
			var home: Transform3D = boot.builder.camper_spawn
			van_to(home.origin, home.basis.get_euler().y)
			c.repair_all()
			c.fuel = 26.0
			land("homestead")
		"napin":
			var wm := get_tree().get_first_node_in_group("windmill") as WindmillPower
			wm.from_dict({"caught": true, "chest_open": false, "napin_taken": false})
			st.flags["windmill_power"] = true
			st.flags.erase("napin")
			boot.map_state.lose_napin()
			_van_before_gate()
			land_at(poi["windmill"], poi["windmill_ladder"], 0.0, 1.5)
		"refuel":
			var road: Route = boot.builder.network.road("pump_house_road")
			var j: Vector3 = poi["j2"]
			var i := clampi(int(road.nearest(j.x, j.z)["index"]), 6, road.point_count() - 7)
			van_to(road.point(i), atan2(-road.forward(i).x, -road.forward(i).z))
			c.repair_all()
			c.fuel = 12.0
			land("gas_station")
		"pour_coolant":
			_van_at_works()
			st.flags["leak_started"] = true
			st.flags.erase("leak_fixed")
			c.coolant_leak = true
			land_at(c.global_position, poi["radiator_yard"], 0.0, 2.0)
		"wheel":
			var hut: Vector3 = poi["far_hut"]
			land_at(hut, c.global_transform * Vector3(-3.2, 0, -1.0), 0.0, 3.0)
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	if mood != null:
		mood.set_now(1.0)
	return true


func _van_at_works() -> void:
	var sta := get_tree().get_first_node_in_group("cooling_station") as CoolingStation
	var z := sta.global_transform.basis.z
	van_to(van_spot(sta.global_transform * Vector3(1.5, 0, 15.0)), atan2(-z.x, -z.z))
	boot.camper.repair_all()
	van_jug(0.0)


## On the lane, 30 m short of the junction gate, facing it.
func _van_before_gate() -> void:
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
	# before Last Fuel nobody has binoculars yet: both pairs back in their places
	if i <= st.index_of("bridge") and not Plant.on("bino_stay_taken"):
		for p: PlayerRig in boot.players:
			p.has_binoculars = false
		BinocularPickup.put_all_back(get_tree())
	var sta := get_tree().get_first_node_in_group("cooling_station") as CoolingStation
	if sta != null and i > st.index_of("coolant") and i <= st.index_of("bridge"):
		sta.put_loose_back()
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
		return ["The fish truck", "village", "", "A broken truck blocks the harbour road. Lift it with the crane and roll something under it, or find your own way past.\n\nYou start by the van with Naresh."]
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
		_seat_both()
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
		land_at(boot.builder.poi["maze_gate"], boot.camper.global_transform * Vector3(-3.6, 0, -1.0), 0.0, 4.0)
	if e[1] == "windmill":
		_van_before_gate()
		teleport(boot.camper.global_transform * Vector3(-3.2, 0, -1.0))
		_seat_both()
	if e[1] == "bridge":
		# in the van at the run-up, facing the ramp
		var rj := get_tree().get_first_node_in_group("ramp_jump") as RampJump
		var fw: Vector3 = -rj.van_start.basis.z
		van_to(rj.van_start.origin, atan2(-fw.x, -fw.z))
		boot.camper.repair_all()
		teleport(boot.camper.global_transform * Vector3(-3.2, 0, -1.0))
		_seat_both()
	if e[1] == "coolant":
		# the van just outside the yard's gate, where you'd pull in
		_van_at_works()
		# the hose split on the way in (the van needs the coolant)
		st.flags["leak_started"] = true
		st.flags.erase("leak_fixed")
		boot.camper.coolant_leak = true
	if String(e[2]) == "lookout":
		land("relay_box")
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
	return "%d. %s is ready." % [k + 1, where]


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
	_let_go_all()
	if Plant.on("menu_old_landing"):
		teleport(boot.builder.poi[key])
	else:
		land(key)


## A named place or a spot, as a spot.
func _at(place: Variant) -> Vector3:
	return place if place is Vector3 else boot.builder.poi[place]


## Both side by side at a place, looking at what's there (FACING).
func land(key: String) -> void:
	var at: Vector3 = boot.builder.poi[key]
	var f: Array = FACING.get(key, [])
	if not f.is_empty() and (f[0] is Vector3 or boot.builder.poi.has(f[0])) and (f[1] is Vector3 or boot.builder.poi.has(f[1])):
		if land_at(_at(f[0]), _at(f[1]), f[2], f[3]):
			return
	_land_open(at)


## Side by side, looking at `look` from the side `from` is on, `back` metres
## off it (0: at `from`). Tries further back and round it until both can stand
## and see `clear` metres ahead.
func land_at(look: Vector3, from: Vector3, back: float, clear: float) -> bool:
	var out := Vector3(from.x - look.x, 0, from.z - look.z)
	if out.length() < 0.5:
		out = Vector3(0, 0, 1)
	var dist := out.length() if back <= 0.0 else back
	out = out.normalized()
	for extra in [0.0, 1.5, 3.0, 5.0, 7.0]:
		for turn in ([0.0, 8.0, -8.0, 16.0, -16.0] if dist > 25.0 else [0.0, 20.0, -20.0, 45.0, -45.0, 75.0, -75.0, 110.0, -110.0, 150.0, -150.0, 180.0]):
			var o := out.rotated(Vector3.UP, deg_to_rad(turn if dist <= 25.0 else rad_to_deg(float(turn) * 0.25 / dist * 4.0)))
			var mid := look + o * (dist + float(extra))
			mid.y = from.y
			if _pair(mid, -o, clear):
				return true
	_land_open(from)
	return true


## Somewhere near `at`, looking along the longest open view.
func _land_open(at: Vector3) -> void:
	for r in [0.0, 1.0, 2.0, 3.0, 4.5, 6.5, 9.0]:
		for k in (1 if r == 0.0 else 8):
			var mid: Vector3 = at + Vector3(cos(TAU * k / 8.0), 0, sin(TAU * k / 8.0)) * float(r)
			for clear in [12.0, 4.0]:
				for d in 12:
					var dir := Vector3(sin(TAU * d / 12.0), 0, -cos(TAU * d / 12.0))
					if _pair(mid, dir, clear):
						return
	print("[menu] no clear landing at %s" % at)
	teleport(at)


## Both on their feet 1.1 m either side of `mid` (0.75 m where it's narrow),
## facing `dir`, with `clear` metres free ahead. False if they don't fit.
func _pair(mid: Vector3, dir: Vector3, clear: float) -> bool:
	var right := dir.cross(Vector3.UP).normalized()
	var space := (boot.players[0] as Node3D).get_world_3d().direct_space_state
	var exclude := _player_rids()
	for half in [1.1, 0.75]:
		var feet: Array[Vector3] = []
		for side in [-1.0, 1.0]:
			var at := _feet_at(mid + right * float(side) * float(half), mid.y)
			if at == Vector3.INF:
				break
			var free := true
			for off in [-0.3, 0.0, 0.3]:
				var eye: Vector3 = at + Vector3.UP * 1.55 + right * float(off)
				if not space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + dir * clear, 1 | 8, exclude)).is_empty():
					free = false
			if not free:
				break
			feet.append(at)
		if feet.size() < 2 or absf(feet[0].y - feet[1].y) > 0.6:
			continue
		for i in boot.players.size():
			var p: PlayerRig = boot.players[i]
			if p.seat != null:
				p.exit_vehicle()
			p.global_position = feet[mini(i, 1)]
			p.yaw = atan2(-dir.x, -dir.z)
			p.rotation.y = p.yaw
			p.pitch = 0.0
			p.velocity = Vector3.ZERO
			p._plan_vel = Vector2.ZERO
			p.reset_physics_interpolation()
		return true
	return false


## Out of the van, side by side on its left, looking the way it points.
func _beside_van() -> void:
	var t: Transform3D = boot.camper.global_transform
	var fw := Vector3(-t.basis.z.x, 0, -t.basis.z.z).normalized()
	for side in [-4.0, 4.0]:
		for along in [-1.0, -3.0, 1.0, -5.0]:
			if _pair(t * Vector3(side, 0, along), fw, 5.0):
				return
	teleport(t * Vector3(-3.2, 0, -1.0))


## Clear, dry ground for the van close to a player: ahead, beside or behind.
func _van_beside(p: PlayerRig) -> Vector3:
	var fwd := -p.global_transform.basis.z
	fwd = Vector3(fwd.x, 0, fwd.z).normalized()
	for r in [5.0, 6.5, 8.0, 10.0]:
		for a in [0.0, 90.0, -90.0, 180.0, 45.0, -45.0, 135.0, -135.0]:
			var at := p.global_position + fwd.rotated(Vector3.UP, deg_to_rad(a)) * float(r)
			var g := Landscape.ground(at.x, at.z)
			if absf(g - p.global_position.y) < 2.5 and _van_fits(at):
				return Vector3(at.x, g, at.z)
	return van_spot(p.global_position)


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
	for r in [0.0, 1.5, 3.0, 4.5, 6.5, 9.0, 12.0, 16.0, 22.0, 30.0]:
		var n := 1 if r == 0.0 else 12
		for k in n:
			var a := TAU * k / n
			var feet := _feet_at(at + Vector3(cos(a), 0, sin(a)) * float(r), at.y, avoid)
			if feet != Vector3.INF:
				return feet
	return Vector3(at.x, Landscape.ground(at.x, at.z) + 0.3, at.z)


func _player_rids() -> Array[RID]:
	var out: Array[RID] = []
	for p in boot.players:
		out.append((p as CollisionObject3D).get_rid())
	return out


func _turned_down(why: String) -> Vector3:
	last_search[why] = int(last_search.get(why, 0)) + 1
	return Vector3.INF


## Where feet would stand at `xz` on the floor nearest height `y`; INF if a
## player can't stand there.
func _feet_at(xz: Vector3, y: float, avoid: Array[Vector3] = []) -> Vector3:
	var space := (boot.players[0] as Node3D).get_world_3d().direct_space_state
	var exclude := _player_rids()
	var ground := Landscape.ground(xz.x, xz.z)
	var top := maxf(y, ground) + 2.2
	var ray := PhysicsRayQueryParameters3D.create(Vector3(xz.x, top, xz.z), Vector3(xz.x, ground - 2.0, xz.z), 1 | 8, exclude)
	var hit := space.intersect_ray(ray)
	if hit.is_empty():
		return _turned_down("no_hit")
	var feet: Vector3 = hit["position"]
	if (hit["normal"] as Vector3).y < 0.7:
		return _turned_down("steep")                  # too steep to stand on
	if feet.y < ground - 0.3:
		return _turned_down("under")                  # under the ground
	if Landscape.coast_inland(feet.x, feet.z) < 2.0 and feet.y < Landscape.SEA_Y + 0.3:
		return _turned_down("sea")                    # in the sea (inland ground can be lower)
	for t in avoid:
		if t.distance_to(feet) < 1.2:
			return _turned_down("taken")
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = PlayerRig.STAND_HEIGHT + 0.1
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = 1 | 8
	q.exclude = exclude
	q.transform = Transform3D(Basis(), feet + Vector3.UP * (shape.height * 0.5 + 0.08))
	var hits := space.intersect_shape(q, 1)
	if hits.is_empty():
		return feet + Vector3.UP * 0.08
	last_search["by"] = String((hits[0]["collider"] as Node).name) if hits[0]["collider"] is Node else "?"
	return _turned_down("blocked")


## Clear ground for the van near `at` (a box the van's size, on the ground).
func van_spot(at: Vector3) -> Vector3:
	for r in [0.0, 3.0, 6.0, 10.0, 15.0, 22.0]:
		var n := 1 if r == 0.0 else 12
		for k in n:
			var a := TAU * k / n
			var xz: Vector3 = at + Vector3(cos(a), 0, sin(a)) * float(r)
			if _van_fits(xz):
				return Vector3(xz.x, Landscape.ground(xz.x, xz.z), xz.z)
	return at


func _van_fits(at: Vector3) -> bool:
	var space := (boot.players[0] as Node3D).get_world_3d().direct_space_state
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.8, 2.6, 6.6)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = 1 | 8
	q.exclude = _player_rids() + [(boot.camper as CollisionObject3D).get_rid()] as Array[RID]
	q.transform = Transform3D(Basis(), Vector3(at.x, Landscape.ground(at.x, at.z) + 1.6, at.z))
	return space.intersect_shape(q, 1).is_empty()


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
