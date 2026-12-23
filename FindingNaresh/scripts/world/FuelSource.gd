class_name FuelSource
extends Node3D

## An opening fuel drum or the working Town Fuel pump. A carried empty can
## fills while E is held, with its weight and label changing as it fills.

var source_name := "fuel drum"
var pump_style := false
var litres := 120.0
var flow_rate := 5.0



## A 200 L drum (0.58 x 0.88 m) lying in a timber cradle, its tap at the front
## end high enough for a can to stand under it.
func _lying_drum(dark: Material) -> void:
	var steel := ToonMat.make(Color(0.52, 0.54, 0.57))
	var timber := ToonMat.make(Color(0.74, 0.74, 0.73))
	var red := ToonMat.make(Color(0.78, 0.09, 0.11), 0.0)
	var mid := Vector3(0, 0.88, 0)
	var lie := Vector3(90, 0, 0)
	add_child(Build.solid_box(Vector3(0.56, 1.14, 0.86), steel, Vector3(0, 0.60, 0), Vector3.ZERO, "Tank"))
	(get_node("Tank").find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).visible = false
	add_child(Build.cyl(0.285, 0.86, steel, mid, lie, 24, "Drum"))
	for z in [-0.43, -0.15, 0.15, 0.43]:
		add_child(Build.cyl(0.295, 0.03, dark, mid + Vector3(0, 0, z), lie, 24, "Rim"))
	add_child(Build.cyl(0.268, 0.004, steel, mid + Vector3(0, 0, 0.446), lie, 24, "EndPlate"))
	for z in [-0.30, 0.30]:
		add_child(Build.box(Vector3(0.70, 0.10, 0.09), timber, Vector3(0, 0.545, z), Vector3.ZERO, "Saddle"))
		for x in [-0.30, 0.30]:
			add_child(Build.box(Vector3(0.09, 0.50, 0.09), timber, Vector3(x, 0.27, z), Vector3.ZERO, "Leg"))
			add_child(Build.box(Vector3(0.10, 0.12, 0.09), timber, Vector3(x * 0.93, 0.645, z), Vector3(0, 0, 28.0 * signf(x)), "Chock"))
	for x in [-0.30, 0.30]:
		add_child(Build.box(Vector3(0.05, 0.08, 0.52), timber, Vector3(x, 0.14, 0), Vector3.ZERO, "Runner"))
	# the tap: a pipe out of the low edge, a spout down, a red lever on top; a drip tin under it
	add_child(Build.cyl(0.018, 0.13, dark, Vector3(0, 0.68, 0.50), lie, 12, "TapPipe"))
	add_child(Build.cyl(0.016, 0.09, dark, Vector3(0, 0.645, 0.555), Vector3.ZERO, 12, "TapSpout"))
	add_child(Build.box(Vector3(0.12, 0.018, 0.025), red, Vector3(0.03, 0.712, 0.545), Vector3.ZERO, "TapLever"))
	add_child(Build.cyl(0.11, 0.05, dark, Vector3(0, 0.05, 0.555), Vector3.ZERO, 16, "DripTin"))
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
	var area := Build.interact_area(Vector3(1.2, 1.4, 0.45), Vector3(0, 0.85, 0.75),
		"Bring an empty fuel can", func(_p): pass, "FillCan")
	area.set_meta("held_prompt_fn", func(_p, item) -> String:
		if not item is FuelCan:
			return ""
		if litres <= 0.01:
			return "%s is empty" % source_name
		if item.litres >= FuelCan.CAPACITY - 0.01:
			return "Fuel can is full"
		return "Hold to fill can at %s" % source_name)
	area.set_meta("held_action", func(_p, item, dt: float, _first: bool):
		if not item is FuelCan or litres <= 0.0:
			return
		var moved: float = minf(flow_rate * dt, minf(litres, FuelCan.CAPACITY - item.litres))
		item.litres += moved
		item._update_mass()
		item._refresh_prompt()
		litres -= moved
		if pump_style and moved > 0.0:
			var story := get_tree().get_first_node_in_group("story") as Story
			if story != null:
				story.flags["town_fuel_filled"] = true)
	add_child(area)
