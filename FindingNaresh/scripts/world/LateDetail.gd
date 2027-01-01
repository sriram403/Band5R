extends Node

## The rule of FarDetail for what comes after the world is built (List 14, 1): the van and what is in it, the people, the
## drivers in the jams with their eyes and glasses, tools. FarDetail looks through the world once, at the build, so all of
## these threw a shadow for every knob and were drawn at any distance. A piece under FarDetail.SHADOW_FROM throws no
## shadow, and is left out where it is under a quarter of a pixel (so one pixel through binoculars).
## A piece that has a range of its own, glows or is see-through is left alone.

const PER_FRAME := 60            ## pieces looked at in a frame: a jam that comes is spread over a few
const QUARTER := 2800.0          ## m of range per m of size: 700 px at 1 m, four times that
const NEVER_UNDER := 120.0       ## m

var far: FarDetail
var quiet := 0                   ## pieces that throw no shadow now (tests)
var _todo: Array = []
var _next := 0


func _ready() -> void:
	name = "LateDetail"
	if DisplayServer.get_name() == "headless":               # only how it is drawn
		set_process(false)
		return
	for n in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		if not far.known.has(n.get_instance_id()):
			_todo.append(n)
	get_tree().node_added.connect(_came)


func _came(n: Node) -> void:
	if n is MeshInstance3D and not far.known.has(n.get_instance_id()):
		_todo.append(n)


func _process(_delta: float) -> void:
	if _next >= _todo.size():
		if _next > 0:
			_todo.clear()
			_next = 0
		return
	var upto := mini(_next + PER_FRAME, _todo.size())
	while _next < upto:
		var n: Variant = _todo[_next]
		_next += 1
		if is_instance_valid(n) and (n as Node).is_inside_tree():
			_treat(n)


## Inside the van's cab: its shadow falls on the cab's own floor, and from further off nobody reads a dial.
const CAB := ["Interior", "Gearbox", "Indicators", "FillerGauge"]
const CAB_SEEN := 40.0           ## m


static func in_cab(g: Node) -> bool:
	var n := g.get_parent()
	while n != null and not n is Camper:
		if String(n.name) in CAB:
			return true
		n = n.get_parent()
	return false


func _hush(g: MeshInstance3D) -> void:
	if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		quiet += 1
		g.set_meta("late_quiet", true)


func _treat(g: MeshInstance3D) -> void:
	if g.mesh == null:
		return
	if in_cab(g):
		_hush(g)
		if g.visibility_range_end <= 0.0 and g.visibility_range_begin <= 0.0:
			g.set_meta("late_far", true)
			g.visibility_range_end = CAB_SEEN
		return
	if not far._plain(g):
		return
	var s := (g.mesh.get_aabb().size * g.global_basis.get_scale()).abs()
	var size := sqrt(maxf(s.x * s.y, maxf(s.y * s.z, s.x * s.z)))
	if size >= FarDetail.SHADOW_FROM:
		return
	_hush(g)
	if size > 0.02 and g.visibility_range_end <= 0.0 and g.visibility_range_begin <= 0.0:
		g.set_meta("late_far", true)
		g.visibility_range_end = maxf(NEVER_UNDER, size * QUARTER)
