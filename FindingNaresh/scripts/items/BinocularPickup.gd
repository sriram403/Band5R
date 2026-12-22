class_name BinocularPickup
extends Node3D

## A pair of binoculars lying somewhere (the ridge lookout, the Last Fuel
## kiosk, a gym table). Taking them gives that player binoculars for good;
## hold zoom (right mouse / LT) to look through them.

var tag := ""                      ## save/test id, e.g. "gym_binoculars"


func _ready() -> void:
	add_to_group("binocular_pickup")
	set_meta("tag_name", "binoculars")
	var body := ToonMat.make(Color(0.16, 0.17, 0.16), 0.02)
	var glass := ToonMat.make(Color(0.35, 0.55, 0.65))
	for sx in [-0.055, 0.055]:
		add_child(Build.cyl(0.042, 0.15, body, Vector3(sx, 0.045, 0), Vector3(90, 0, 0), 12, "Barrel"))
		add_child(Build.cyl(0.034, 0.01, glass, Vector3(sx, 0.045, -0.076), Vector3(90, 0, 0), 12, "Lens"))
	add_child(Build.box(Vector3(0.07, 0.03, 0.06), body, Vector3(0, 0.05, 0.01), Vector3.ZERO, "Bridge"))
	var area := Build.interact_area(Vector3(0.5, 0.35, 0.5), Vector3(0, 0.1, 0), "Take the binoculars", _take, "Pickup")
	area.set_meta("tag_name", "binoculars")
	add_child(area)
	_remember_place.call_deferred()      # the gym places it after adding it


## Its place, kept on its parent: a taken pair is deleted, so `put_all_back`
## needs somewhere to read it from.
func _remember_place() -> void:
	var home := get_parent()
	if home == null:
		return
	var pairs: Dictionary = home.get_meta("binocular_pairs", {})
	if not pairs.has(tag):
		pairs[tag] = {"name": String(name), "xf": transform}
		home.set_meta("binocular_pairs", pairs)
	home.add_to_group("binocular_home")


## F1, a jump to #5 or before: every pair lies out again, none of them taken.
## The players' own `has_binoculars` is the menu's job.
static func put_all_back(tree: SceneTree) -> void:
	var st = tree.current_scene.get("story")
	for home in tree.get_nodes_in_group("binocular_home"):
		var pairs: Dictionary = home.get_meta("binocular_pairs", {})
		for t in pairs:
			if st != null:
				st.flags.erase("taken_" + String(t))
			var there := false
			for c in home.get_children():
				if c is BinocularPickup and c.tag == t:
					if c.is_queued_for_deletion():
						c.name = "TakenPair"      # just taken: frees the name for the new one
					else:
						there = true
			if there:
				continue
			var pair := BinocularPickup.new()
			pair.name = pairs[t]["name"]
			pair.tag = t
			pair.transform = pairs[t]["xf"]
			home.add_child(pair)


func _take(pl: PlayerRig) -> void:
	if pl.has_binoculars:
		pl.say("You already have a pair.", 2.5)
		return
	pl.has_binoculars = true
	Sfx.play3d("pickup", global_position, -4.0)
	pl.say("Binoculars. Hold %s to look through them; you can tag through them too." % pl.dev.glyph("zoom"), 5.0)
	var st = get_tree().current_scene.get("story")
	if st != null and tag != "":
		st.flags["taken_" + tag] = true      # saved with the story: gone after a load too
	queue_free()
