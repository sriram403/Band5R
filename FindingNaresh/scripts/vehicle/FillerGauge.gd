extends Node3D

## The van's fuel filler, made plain (the user, 2026-12-23): a white plate with
## a can on its flap. The flap swings open when somebody comes with petrol, the
## cap hangs on its strap, a red ring marks the neck, and a tall sight glass
## beside it shows the tank: the red column climbs while you pour. Full: it
## burps and dribbles. Camper adds this as a child after building itself.

const AT := Vector3(-1.195, 1.40, 1.9)   ## on the left flank, in the body's frame
const REACH := 2.8                       ## m: a can this near opens the flap
const GLASS_X := 0.70                    ## the sight glass, to the right of the neck
const GLASS_LOW := -0.36
const GLASS_H := 0.90

var open := false
var shown := -1.0                        ## litres the glass shows now
var _van: Camper = null
var _hub: Node3D = null                  ## +Z out of the van, +X towards its rear
var _flap: Node3D = null
var _cap: Node3D = null
var _strap: Node3D = null
var _column: MeshInstance3D = null
var _float: MeshInstance3D = null
var _drops: CPUParticles3D = null
var _k := 0.0                            ## flap: 0 shut, 1 open
var _look_t := 0.0
var _fuel_was := -1.0
var _rising := 0.0
var _burped := false


func _ready() -> void:
	_van = get_parent() as Camper
	if _van == null or _van._body_root == null:
		set_process(false)
		return
	var body: Node3D = _van._body_root
	for nm in ["FillerFlap", "FillerCap"]:
		var old := body.get_node_or_null(nm) as Node3D
		if old != null:
			old.visible = false
	_hub = Node3D.new()
	_hub.name = "FillerGauge"
	_hub.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), AT)
	body.add_child(_hub)
	_build()
	_words(body.get_node_or_null("FuelInlet"))
	_fuel_was = _van.fuel
	_show(_van.fuel)


## The filler's few words: the amounts are on the glass, not on the screen.
func _words(inlet: Node) -> void:
	if inlet == null:
		return
	var van := _van
	inlet.set_meta("held_prompt_fn", func(_p, item) -> String:
		if item.kind != "fuel_can":
			return ""
		if item.litres <= 0.05:
			return "This can is empty"
		if van.fuel >= Camper.FUEL_CAPACITY - 0.1:
			return "Tank is full"
		return "Hold to pour petrol in")


func _build() -> void:
	var white := ToonMat.make(Color(0.93, 0.93, 0.94), 0.008)
	var black := ToonMat.make(Color(0.12, 0.12, 0.14), 0.006)
	var ink := ToonMat.make(Color(0.12, 0.12, 0.14), 0.0)
	var hole := ToonMat.make(Color(0.03, 0.03, 0.04), 0.0)
	var grey := ToonMat.make(Color(0.60, 0.61, 0.64), 0.006)
	var red := ToonMat.make(Color(0.80, 0.08, 0.10), 0.005)
	# a raised frame round a dark cup, the neck standing in it
	for s in [-1.0, 1.0]:
		_hub.add_child(Build.box(Vector3(0.05, 0.46, 0.09), white, Vector3(s * 0.205, 0, 0.045), Vector3.ZERO, "FrameV"))
		_hub.add_child(Build.box(Vector3(0.46, 0.05, 0.09), white, Vector3(0, s * 0.205, 0.045), Vector3.ZERO, "FrameH"))
	_hub.add_child(Build.box(Vector3(0.37, 0.37, 0.02), black, Vector3(0, 0, 0.0), Vector3.ZERO, "CupBack"))
	_hub.add_child(Build.cyl(0.062, 0.05, grey, Vector3(0, 0, 0.03), Vector3(90, 0, 0), 18, "Neck"))
	_hub.add_child(Build.cyl(0.050, 0.004, hole, Vector3(0, 0, 0.057), Vector3(90, 0, 0), 18, "Hole"))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.062
	ring.outer_radius = 0.098
	ring.rings = 24
	ring.ring_segments = 8
	_hub.add_child(Build.node(ring, red, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 0.04)), "Ring"))

	# the cap: in the neck, or hanging on its strap
	_cap = Node3D.new()
	_hub.add_child(_cap)
	_cap.add_child(Build.cyl(0.058, 0.03, black, Vector3.ZERO, Vector3(90, 0, 0), 16, "CapDisc"))
	_cap.add_child(Build.box(Vector3(0.09, 0.022, 0.02), grey, Vector3(0, 0, 0.022), Vector3.ZERO, "CapGrip"))
	_strap = Build.box(Vector3(0.014, 0.17, 0.006), black, Vector3(0.12, -0.19, 0.098), Vector3(0, 0, -12), "Strap")
	_hub.add_child(_strap)

	# the flap, hinged on the left, a jerrycan and a drop on it
	_flap = Node3D.new()
	_flap.position = Vector3(-0.185, 0, 0.10)
	_hub.add_child(_flap)
	_flap.add_child(Build.box(Vector3(0.37, 0.37, 0.018), white, Vector3(0.185, 0, 0), Vector3.ZERO, "FlapPlate"))
	var z := 0.011
	_flap.add_child(Build.box(Vector3(0.15, 0.17, 0.006), ink, Vector3(0.165, -0.035, z), Vector3.ZERO, "CanIcon"))
	_flap.add_child(Build.box(Vector3(0.08, 0.018, 0.006), ink, Vector3(0.185, 0.085, z), Vector3.ZERO, "CanIconGrip"))
	for gx in [0.153, 0.217]:
		_flap.add_child(Build.box(Vector3(0.014, 0.04, 0.006), ink, Vector3(gx, 0.066, z), Vector3.ZERO, "CanIconPost"))
	_flap.add_child(Build.box(Vector3(0.022, 0.08, 0.006), ink, Vector3(0.105, 0.075, z), Vector3(0, 0, 35), "CanIconSpout"))
	for r in [45.0, -45.0]:
		_flap.add_child(Build.box(Vector3(0.15, 0.014, 0.004), white, Vector3(0.165, -0.035, z + 0.003), Vector3(0, 0, r), "CanIconX"))
	_flap.add_child(Build.sphere(0.022, red, Vector3(0.058, 0.035, z), Vector3(1, 1.35, 0.3), "Drop"))
	_flap.add_child(Build.box(Vector3(0.02, 0.08, 0.03), black, Vector3(0.345, 0, 0.018), Vector3.ZERO, "Pull"))
	_word("PETROL", Vector3(0, 0.262, 0.03), 0.07, Color(0.95, 0.95, 0.96))

	# the sight glass
	var mid := GLASS_LOW + GLASS_H * 0.5
	_hub.add_child(Build.box(Vector3(0.25, GLASS_H + 0.14, 0.02), white, Vector3(GLASS_X, mid, 0.01), Vector3.ZERO, "GlassPlate"))
	_hub.add_child(Build.box(Vector3(0.085, GLASS_H + 0.02, 0.02), hole, Vector3(GLASS_X - 0.055, mid, 0.022), Vector3.ZERO, "GlassBack"))
	for s in [-1.0, 1.0]:
		_hub.add_child(Build.box(Vector3(0.12, 0.045, 0.06), black, Vector3(GLASS_X - 0.055, mid + s * (GLASS_H * 0.5 + 0.02), 0.04), Vector3.ZERO, "GlassEnd"))
	_column = Build.box(Vector3(0.062, 1.0, 0.03), ToonMat.make(Color(0.86, 0.08, 0.10), 0.0, 0.6, Color(0.35, 0.02, 0.03)),
		Vector3(GLASS_X - 0.055, 0, 0.04), Vector3.ZERO, "Column")
	_hub.add_child(_column)
	_float = Build.box(Vector3(0.066, 0.014, 0.036), white, Vector3(GLASS_X - 0.055, 0, 0.04), Vector3.ZERO, "Float")
	_hub.add_child(_float)
	for i in range(0, 8):
		var y := GLASS_LOW + GLASS_H * i / 7.0
		var big := i % 2 == 0
		_hub.add_child(Build.box(Vector3(0.05 if big else 0.03, 0.009, 0.006), ink, Vector3(GLASS_X + (0.018 if big else 0.008), y, 0.022), Vector3.ZERO, "Mark"))
		if big:
			_word(str(i * 10), Vector3(GLASS_X + 0.083, y, 0.026), 0.058, Color(0.10, 0.10, 0.12))

	_drops = CPUParticles3D.new()
	_drops.emitting = false
	_drops.one_shot = true
	_drops.amount = 14
	_drops.lifetime = 0.7
	_drops.explosiveness = 0.35
	_drops.direction = Vector3(0, 0.1, 1)
	_drops.spread = 25.0
	_drops.initial_velocity_min = 0.3
	_drops.initial_velocity_max = 0.9
	_drops.gravity = Vector3(0, -9.8, 0)
	var dm := SphereMesh.new()
	dm.radius = 0.012
	dm.height = 0.03
	dm.radial_segments = 6
	dm.rings = 3
	_drops.mesh = dm
	_drops.material_override = red
	_drops.position = Vector3(0, -0.03, 0.08)
	_hub.add_child(_drops)
	_pose()


func _word(text: String, at: Vector3, size: float, col: Color) -> void:
	var l := Build.label3d(text, at, Vector3.ZERO, size, col)
	l.outline_size = 0
	_hub.add_child(l)


func _process(delta: float) -> void:
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = 0.15
		var want := _rising > 0.0 or _can_near()
		if want != open:
			open = want
			Sfx.play3d("latch" if open else "click", _van.filler_point(), -8.0)
	var k := move_toward(_k, 1.0 if open else 0.0, delta / 0.35)
	if k != _k:
		_k = k
		_pose()
	# the glass follows the tank
	var fuel := _van.fuel
	var up := fuel - _fuel_was
	_fuel_was = fuel
	if up > 0.0001 and up < 1.0:
		_rising = 0.4
	else:
		_rising = maxf(0.0, _rising - delta)
	if absf(fuel - shown) > 0.005 or _rising > 0.0:
		_show(lerpf(shown, fuel, clampf(delta * 8.0, 0.0, 1.0)))
	if fuel >= Camper.FUEL_CAPACITY - 0.12:
		if not _burped and _rising > 0.0:
			_burp()
		_burped = true
	elif fuel < Camper.FUEL_CAPACITY - 1.0:
		_burped = false


func _burp() -> void:
	Sfx.play3d("gurgle", _van.filler_point(), 0.0, 0.05, 0.8)
	_drops.restart()


## Somebody close by with petrol in their hands, or a drum rolled up to it.
func _can_near() -> bool:
	var fp := _van.filler_point()
	for n in get_tree().get_nodes_in_group("carryable"):
		var c := n as FuelCan
		if c == null or c.stowed_in != null or (c.holders.is_empty() and not c is FuelDrum):
			continue
		if c.global_position.distance_to(fp) < REACH:
			return true
	return false


func _pose() -> void:
	var e := smoothstep(0.0, 1.0, _k)
	_flap.rotation.y = deg_to_rad(-125.0 * e)
	_cap.position = Vector3(0, 0, 0.060).lerp(Vector3(0.14, -0.285, 0.110), e)
	_cap.rotation.z = deg_to_rad(-35.0 * e)
	_strap.visible = e > 0.5
	_cap.visible = e > 0.05            # shut: behind the flap


func _show(litres: float) -> void:
	shown = clampf(litres, 0.0, Camper.FUEL_CAPACITY)
	var ripple := sin(GameClock.ms() * 0.02) * 0.004 if _rising > 0.0 else 0.0
	var h := maxf(0.004, GLASS_H * shown / Camper.FUEL_CAPACITY + ripple)
	_column.scale.y = h
	_column.position.y = GLASS_LOW + h * 0.5
	_float.position.y = GLASS_LOW + h
