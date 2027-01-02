extends Control
## The opening's list of jobs, small and quiet at the top left of this player's own half (the user, List 14: "first take
## off the tarp, then a checklist", "guiding the players one by one"). P1: the cover, then the van. P2: the message on the
## phone, then the house. White on black; red only marks the next one, and any other may be done before it. A tick is read
## from the world every time, never remembered here: a wheel taken off again loses its tick. (No class_name: preload it.)

const WaveCard := preload("res://scripts/ui/WaveCard.gd")
const AT := Vector2(18, 62)
const SIZE := 16
const ROW := 26.0
const PAD := 12.0
const GONE := 45.0               ## m from the garage: P1 is on the way, his list is over
const ARRIVED := 40.0            ## m from P2's house: the van is there to be loaded
const FULL := 0.95               ## of the radiator

var player: PlayerRig
var rows: Array = []             ## [what, done, action whose key helps or ""] (tests read it)
var title := ""
var _t := 0.0
var _a := 0.0
var _flash := {}                 ## row -> s its tick still glows
var _was := {}
var _jack_stood := -1            ## 1: the jack was under the van from the start, no job


func _init() -> void:
	name = "Checklist"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false


## The first row not done yet, -1: none.
func current() -> int:
	for k in rows.size():
		if not rows[k][1]:
			return k
	return -1


func tick(delta: float, covered: bool) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 0.2
		var story := get_tree().get_first_node_in_group("story") as Story
		var now := _rows(story) if story != null and story.boot != null and story.opening_mode else []
		if not now.is_empty():
			for r: Array in now:
				if r[1] and _was.has(_job(r)) and not _was[_job(r)]:
					_flash[_job(r)] = 1.0
			_was.clear()
			for r: Array in now:
				_was[_job(r)] = r[1]
		rows = now
	for k: String in _flash.keys():
		_flash[k] -= delta
		if _flash[k] <= 0.0:
			_flash.erase(k)
	var on := not rows.is_empty() and not covered and not player.phone_open and not player.map_open and not player.journal_open
	_a = move_toward(_a, 1.0 if on else 0.0, delta * 5.0)
	if rows.is_empty():
		_a = 0.0
	visible = _a > 0.0
	if visible:
		queue_redraw()


## The row without what is left of it ("  3 of 5", "  from P2").
func _job(r: Array) -> String:
	return String(r[0]).get_slice("  ", 0)


func _rows(story: Story) -> Array:
	var flat := _flat_rows(story)
	if not flat.is_empty():
		return flat
	return _van_rows(story) if player.index == 0 else _house_rows(story)


# --- P1: the van in the garage (HomeStart lays it out)

## A new game's first look: P1 has one thing to do, the tarp, and nothing else is on the glass, the phone's line neither
## (the user, List 15). Once the tarp was off the phone's line stays, whatever is pulled over the van again.
static func only_the_tarp(story: Story, who: int) -> bool:
	if who != 0 or not story.opening_mode or story.flags.has("phone_line") or story.opening_steps[0] > 1 or Plant.on("phone_line_early"):
		return false
	var home := int(story.flags.get("home_start", 0))
	var van: Camper = story.boot.camper if story.boot != null else null
	if home == 0 or van == null:
		return false
	if home == 1 or (van.attack != null and van.attack.tarped):
		return true
	story.flags["phone_line"] = true
	return false


## The first texts, and whose chat is still unopened. Later ones do not take the tick away again.
func _phone_row(story: Story, who: int) -> Array:
	var rows_now: Array = PhonePanel.chat_rows(story, who)
	var from: Array = rows_now.filter(func(r: Array) -> bool: return PhonePanel.unseen(story, who, r[0], true) > 0).map(func(r: Array) -> String: return r[0])
	var done: bool = from.is_empty() or story.opening_steps[who] > 0
	return ["Read the message on your phone" + ("" if done or from.size() == rows_now.size() else "  from " + " and ".join(from)), done, "phone"]


func _van_rows(story: Story) -> Array:
	var van: Camper = story.boot.camper
	var tent := story.boot.world.get_node_or_null("Homestead/VanTent") as Node3D
	if van == null or tent == null or int(story.flags.get("home_start", 0)) == 0:
		return []
	if story.opening_steps[0] > 1 or van.global_position.distance_to(tent.global_position) > GONE:
		return []
	title = "The van"
	if van.attack != null and van.attack.tarped:
		return [["Take the tarp off", false, "tarp"]]
	var tyre: Variant = van.tyre
	var whole := not van.tyre_flat
	var on_hub: bool = whole or tyre.hub == "wheel"
	var off: int = tyre.nuts_off()
	var tight: bool = whole or (on_hub and tyre.nuts.max() <= 0.0)
	if _jack_stood < 0:
		_jack_stood = 1 if tyre.jack_placed() and tyre.raised >= 1.0 else 0
	var out := [_phone_row(story, 0)]
	if _jack_stood == 0:
		out.append(["Put the jack under the van, by the missing wheel", whole or on_hub or (tyre.jack_placed() and tyre.raised >= 0.92), ""])
	out.append(["Put the front wheel on", on_hub, ""])
	out.append(["Screw the nuts tight" + ("  %d of 5" % (5 - off) if on_hub and not tight and off < 5 else ""), tight, ""])
	out.append(["Hang the wheel brace on the van", _stowed(tyre.brace, van), ""])
	out.append(["Let the van down off the jack", whole or (on_hub and tyre.raised <= 0.0), ""])
	out.append(["Hang the jack on the van", _stowed(tyre.jack, van), ""])
	var hose := not bool(van.get_node("VanDamage").call("leaking", 0))
	out.append(["Take the tape", hose or _taken(story.boot.world.get_node_or_null("HomeTape"), van), ""])
	out.append(["Tape the dripping hose", hose, ""])
	out.append(["Fill up the coolant", van.coolant >= FULL, ""])
	var can := story.boot.world.find_child("FuelCan_home_can", true, false) as FuelCan
	if can != null:
		out.append(["Pour the petrol into the van", can.litres < 0.5, ""])
	out.append(["Drive to town", false, ""])
	return out


func _stowed(it: Variant, van: Camper) -> bool:
	return is_instance_valid(it) and (it as Carryable).stowed_in != null and van.is_ancestor_of((it as Carryable).stowed_in) \
		and not (van.tyre.jack == it and van.tyre.jack_placed())


## In somebody's hands, or in the van.
func _taken(it: Node, van: Camper) -> bool:
	if it == null:
		return true                       # used up
	var c := it as Carryable
	return not c.holders.is_empty() or c.stowed_in != null or van.is_ancestor_of(c)


# --- both: the flat tyre on the mountain

## There is no spare on the van: the wheel is in P2's shed. Who carries, who jacks is up to them; each sees their own half.
func _flat_rows(story: Story) -> Array:
	var van: Camper = story.boot.camper
	if van == null or not story.opening_mode or not van.tyre_flat or not story.flags.has("opening_puncture_done"):
		return []
	var tyre: Variant = van.tyre
	var store := story.boot.world.find_child("WinterStore", true, false) as WinterStore
	var wheel: SpareWheel = store.wheel if store != null and is_instance_valid(store.wheel) else null
	var on: bool = tyre.hub == "wheel"
	var here := on or wheel == null or wheel.global_position.distance_to(van.global_position) < WHEEL_HERE
	if player.index == 0:
		title = "Flat tyre"
		return [["Jack the van up, by the flat wheel", tyre.raised >= 0.92 or on, ""],
			["Undo the nuts, take the flat wheel off", tyre.hub != "flat", ""],
			["Get the red wheel from P2: their house is right above, you can walk up", here, ""],
			["Put it on and tighten the nuts" + ("  %d of 5" % (5 - int(tyre.nuts_off())) if on else ""), on and tyre.nuts.max() <= 0.0, ""],
			["Let the van down", false, ""]]
	if player.seat != null and not here:
		return []
	title = "P1 has a flat tyre"
	var taken := here or wheel == null or store.global_position.distance_to(wheel.global_position) > 6.0 or not wheel.holders.is_empty()
	return [["Fetch the red wheel: the shed in the wood, behind the house", taken, ""],
		["Get it down to P1: roll it, or take the tub or the lift", here, ""],
		["Hold the wheel on the van for P1", on, ""],
		["Help with the nuts" + ("  %d of 5" % (5 - int(tyre.nuts_off())) if on else ""), on and tyre.nuts.max() <= 0.0, ""]]


const WHEEL_HERE := 14.0          ## m from the van: it has arrived


# --- P2: the house

func _house_rows(story: Story) -> Array:
	if player.seat != null:
		return []
	if story.story_unread(1) > 0 and story.opening_steps[1] == 0:
		title = "Home"
		return [_phone_row(story, 1)]
	var house := story.boot.world.get_node_or_null("P2Home") as HouseInterior
	if house == null:
		return []
	title = "Get ready"
	var step: int = story.opening_steps[1]
	var gear := story.gear_checklist()
	var out := [
		["Torch batteries, in the kitchen drawer", bool(gear[2][1]), ""],
		["Find the shed: through the gate behind the house", step > 2 or story.flags.has("shed_found"), ""],
		["Fill the red can at the drum in there", step > 2 or house.fuel_can.litres >= Story.P2_CAN, ""],
		["Take the map, upstairs", story.boot.map_state.holder >= 0, ""],
		["Take the journal, upstairs", house.journal_taken, ""]]
	if story._van_near("p2_home", ARRIVED):
		out.append(["Put the red can on the van", bool(gear[0][1]), ""])
		out.append(["Put the coolant jug on the van", bool(gear[1][1]), ""])
		out.append(["Get in the van", false, "enter"])
	else:
		out.append(["Wait for P1", false, ""])
	return out


# --- drawn

## The black plate, as wide as its words.
func plate() -> Rect2:
	var wide := WaveCard.text_w(title, 13)
	for r: Array in rows:
		wide = maxf(wide, 26.0 + WaveCard.text_w(r[0], SIZE) + (10.0 + WaveCard.cap_w(_key(r), 22.0) if _key(r) != "" else 0.0))
	return Rect2(AT, Vector2(wide + PAD * 2.0, 24.0 + rows.size() * ROW + PAD))


func _key(r: Array) -> String:
	return player.dev.glyph(r[2]) if r[2] != "" and not r[1] and player.dev != null else ""


func _draw() -> void:
	if rows.is_empty():
		return
	var box := plate()
	draw_style_box(WaveCard._box(Color(0.03, 0.03, 0.035, 0.72 * _a), 8), box)
	var x := box.position.x + PAD
	WaveCard.word(self, Vector2(x, box.position.y + 16.0), title, 13, Color(1, 1, 1, 0.55 * _a))
	var next := current()
	for k in rows.size():
		var r: Array = rows[k]
		var mid := box.position.y + 24.0 + (k + 0.5) * ROW + 2.0
		var c := Vector2(x + 7.0, mid)
		var glow: float = _flash.get(_job(r), 0.0)
		var ink := Color(1, 1, 1, _a * (lerpf(0.45, 1.0, glow) if r[1] else 0.95))
		if r[1]:
			draw_polyline(PackedVector2Array([c + Vector2(-6, 0), c + Vector2(-2, 5), c + Vector2(7, -6)]), ink, 2.0, true)
		elif k == next:
			draw_circle(c, 5.0, Color(WaveCard.RED, _a), true, -1.0, true)
		else:
			draw_arc(c, 5.0, 0.0, TAU, 20, Color(1, 1, 1, 0.6 * _a), 1.5, true)
		WaveCard.word(self, Vector2(x + 26.0, mid), r[0], SIZE, ink)
		var key := _key(r)
		if key != "":
			WaveCard.cap(self, Vector2(x + 36.0 + WaveCard.text_w(r[0], SIZE), mid), key, 22.0, _a)
