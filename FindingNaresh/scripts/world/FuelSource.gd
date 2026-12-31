class_name FuelSource
extends Node3D

## An opening fuel drum or the working Town Fuel pump. A carried empty can
## fills while E is held, with its weight and label changing as it fills.

var source_name := "fuel drum"
var pump_style := false
var litres := HouseInterior.HOME_FUEL      ## P2's drum, nearly dry
var flow_rate := 5.0



## A 200 L drum (0.58 x 0.88 m) lying on a tall timber stand, as on a farm: the
## tap is at chest height, so a can is held up under it in plain view.
const LIFT := 0.62                            ## m the drum lies higher than on a low cradle
const TAP_END := Vector3(0, 1.215, 0.625)     ## the spout's end
const PUMP_END := Vector3(0, 1.27, 0.40)      ## the same for a pump
func _lying_drum(dark: Material) -> void:
	var steel := ToonMat.make(Color(0.52, 0.54, 0.57))
	var timber := ToonMat.make(Color(0.74, 0.74, 0.73))
	var red := ToonMat.make(Color(0.78, 0.09, 0.11), 0.0)
	var mid := Vector3(0, 0.88 + LIFT, 0)
	var lie := Vector3(90, 0, 0)
	add_child(Build.solid_box(Vector3(0.56, 1.14 + LIFT, 0.86), steel, Vector3(0, 0.60 + LIFT * 0.5, 0), Vector3.ZERO, "Tank"))
	(get_node("Tank").find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).visible = false
	add_child(Build.cyl(0.285, 0.86, steel, mid, lie, 24, "Drum"))
	for z in [-0.43, -0.15, 0.15, 0.43]:
		add_child(Build.cyl(0.295, 0.03, dark, mid + Vector3(0, 0, z), lie, 24, "Rim"))
	add_child(Build.cyl(0.268, 0.004, steel, mid + Vector3(0, 0, 0.446), lie, 24, "EndPlate"))
	for z in [-0.30, 0.30]:
		add_child(Build.box(Vector3(0.70, 0.10, 0.09), timber, Vector3(0, 0.545 + LIFT, z), Vector3.ZERO, "Saddle"))
		for x in [-0.30, 0.30]:
			add_child(Build.box(Vector3(0.09, 0.50 + LIFT, 0.09), timber, Vector3(x, 0.27 + LIFT * 0.5, z), Vector3.ZERO, "Leg"))
			add_child(Build.box(Vector3(0.10, 0.12, 0.09), timber, Vector3(x * 0.93, 0.645 + LIFT, z), Vector3(0, 0, 28.0 * signf(x)), "Chock"))
	for x in [-0.30, 0.30]:
		add_child(Build.box(Vector3(0.05, 0.08, 0.52), timber, Vector3(x, 0.14, 0), Vector3.ZERO, "Runner"))
		add_child(Build.box(Vector3(0.04, 0.07, 0.86), timber, Vector3(x * 1.2, 0.66, 0), Vector3(44, 0, 0), "Brace"))
	# the generator's hose comes down from the back end
	add_child(Build.cyl(0.012, LIFT + 0.02, dark, Vector3(0.14, 0.70 + LIFT * 0.5, -0.455), Vector3.ZERO, 8, "HoseDown"))
	add_child(Build.cyl(0.012, 0.04, dark, Vector3(0.14, 0.70, -0.44), Vector3(90, 0, 0), 8, "HoseBend"))
	# the tap: a pipe out of the low edge, a spout down, a red lever on top; a drip tin under it
	add_child(Build.cyl(0.018, 0.20, dark, Vector3(0, 0.68 + LIFT, 0.535), lie, 12, "TapPipe"))
	add_child(Build.cyl(0.016, 0.09, dark, Vector3(0, 0.64 + LIFT, 0.625), Vector3.ZERO, 12, "TapSpout"))
	add_child(Build.box(Vector3(0.12, 0.018, 0.025), red, Vector3(0.03, 0.712 + LIFT, 0.60), Vector3.ZERO, "TapLever"))
	add_child(Build.cyl(0.11, 0.05, dark, Vector3(0, 0.05, 0.625), Vector3.ZERO, 16, "DripTin"))
	# the petrol sign on the end: a white diamond with a black flame
	add_child(Build.box(Vector3(0.17, 0.17, 0.006), ToonMat.make(Color(0.90, 0.90, 0.90), 0.0), mid + Vector3(0, 0.06, 0.450), Vector3(0, 0, 45), "Diamond"))
	add_child(Build.cone(0.034, 0.10, ToonMat.make(Color(0.10, 0.10, 0.11), 0.0), mid + Vector3(0, 0.065, 0.440), Vector3.ZERO, 12, "Flame"))


func _ready() -> void:
	var main := ToonMat.make(Color(0.20, 0.55, 0.35) if pump_style else Color(0.68, 0.17, 0.12))
	var trim := ToonMat.make(Color(0.19, 0.20, 0.22))
	if pump_style:
		add_child(Build.solid_box(Vector3(0.8, 1.6, 0.55), main, Vector3(0, 0.8, 0), Vector3.ZERO, "PumpBody"))
		add_child(Build.box(Vector3(0.5, 0.38, 0.04), trim, Vector3(0, 1.13, 0.3), Vector3.ZERO, "Meter"))
	else:
		_lying_drum(trim)
	if pump_style:
		add_child(Build.box(Vector3(0.18, 0.24, 0.3), trim, Vector3(0, 1.4, 0.18), Vector3.ZERO, "Spout"))
	# up to just over the tap: whoever aims at it has the tap and the can in view
	var area := Build.interact_area(Vector3(1.2, 1.25, 0.45), Vector3(0, 0.80, 0.75),
		"Bring an empty fuel can", func(_p): pass, "FillCan")
	area.set_meta("held_blocked_fn", func(_p, item) -> String:
		if not item is FuelCan:
			return ""
		if litres <= 0.01:
			return "%s is empty" % source_name
		if item.litres >= FuelCan.CAPACITY - 0.01:
			return "Fuel can is full"
		return "")
	area.set_meta("held_prompt_fn", func(_p, item) -> String:
		return "Hold to fill can at %s" % source_name if item is FuelCan else "")
	# the can's level against what it can reach here: its brim, or all that is left in the drum
	area.set_meta("progress_fn", func(p) -> float:
		var it: FuelCan = p.held as FuelCan
		return it.litres / maxf(it.litres + minf(litres, FuelCan.CAPACITY - it.litres), 0.01) if it != null else -1.0)
	area.set_meta("held_action", func(_p, item, dt: float, _first: bool):
		if not item is FuelCan or litres <= 0.0:
			return
		var moved: float = minf(flow_rate * dt, minf(litres, FuelCan.CAPACITY - item.litres))
		if moved <= 0.0 or not item.under_tap(self, PUMP_END if pump_style else TAP_END):
			return                   # full, or the cap is still coming off
		item.filled(moved)
		litres -= moved
		if litres <= 0.001 and not pump_style:      # the last of it: heard and said
			litres = 0.0
			Sfx.play3d("hit_metal_heavy", global_position + Vector3.UP * 1.4, -8.0, 0.02, 0.6)
			if _p is PlayerRig:
				_p.think("That was the last of it... maybe I can take the can out to the van now.", 3.0, "", func() -> bool: return _p.held == item)
		if pump_style and moved > 0.0:
			var story := get_tree().get_first_node_in_group("story") as Story
			if story != null:
				story.flags["town_fuel_filled"] = true)
	add_child(area)
