class_name Doors
extends RefCounted

## A door is worked with whatever is in the hands: by hand if one is free, with the hip if not (List 13, 10).
## Any use zone whose words are "Open / Close / Unlock / Slide ... door, gate, hatch, ..." is one; a zone with other words
## says so itself: set_meta("door", true). set_meta("door", false) keeps one out.

const VERBS := ["open", "close", "shut", "unlock", "slide", "push", "pull"]
const THINGS := ["door", "gate", "hatch", "shutter", "drawer", "tailgate", "chest", "toolbox", "bonnet", "hood", "lid"]


## `zone` if it is a door that has something to say to `p` now.
static func seen(p: PlayerRig, zone: Node) -> Node:
	if zone == null or Plant.on("door_needs_hands"):
		return null
	var words := _words(p, zone)
	var is_one: bool = zone.get_meta("door", _reads_so(words) or is_seat(zone))
	return zone if is_one and (words != "" or blocked(p, zone) != "") else null


static func is_seat(zone: Node) -> bool:
	return String(zone.name).begins_with("SeatPrompt_")


static func _words(p: PlayerRig, zone: Node) -> String:
	return str((zone.get_meta("prompt_fn") as Callable).call(p)) if zone.has_meta("prompt_fn") else str(zone.get_meta("prompt", ""))


static func _reads_so(words: String) -> bool:
	var w := words.to_lower()
	return VERBS.any(func(v: String) -> bool: return w.begins_with(v)) and THINGS.any(func(t: String) -> bool: return w.contains(t))


## Why it cannot be used now, "" if it can.
static func blocked(p: PlayerRig, zone: Node) -> String:
	if zone.has_meta("blocked_fn"):
		var f: Callable = zone.get_meta("blocked_fn")
		var why := str(f.call(p) if f.get_argument_count() > 0 else f.call())
		if why != "":
			return why
	if is_seat(zone) and place_for(_van(zone), p.held) == null:
		return "No room for the %s in the van: put it down first" % p.held.item_name
	return ""


static func label(p: PlayerRig, zone: Node) -> String:
	var words := _words(p, zone)
	if is_seat(zone):
		return words if words.begins_with("It's locked") else "%s (the %s goes in the back)" % [words, p.held.item_name]
	return words if p.hand_free() else words + " with your hip"


static func use(p: PlayerRig, zone: Node) -> void:
	var cb: Callable = zone.get_meta("callback", Callable())
	if not cb.is_valid():
		return
	if not p.hand_free() and not is_seat(zone):
		p.bump_hip()
	cb.call(p)


## Where it rides in this van: its own place, or a free one that takes it.
static func place_for(van: Camper, item: Carryable) -> Node3D:
	if van == null or item == null:
		return null
	var own := VanStore.slot(van, item.kind)
	if own != null and van.stowed_item(own) == null:
		return own
	return van.free_slot_for(item)


static func _van(zone: Node) -> Camper:
	var n := zone
	while n != null and not n is Camper:
		n = n.get_parent()
	return n as Camper
