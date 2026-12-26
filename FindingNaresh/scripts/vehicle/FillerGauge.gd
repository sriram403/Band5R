extends Node3D

## The van's fuel filler, as on a real van (the user, 2026-12-23: the big framed
## red ring looked like an emergency button, the meter was far too big): a white
## flap a hand wide with PETROL on it. It folds down when somebody comes with
## petrol; when they pour, the black cap unscrews and hangs on its strap and the
## neck, tilted up to take the stream, is open. Beside it a dial as
## big as a jam-jar lid: its red needle climbs while you pour. Full: it burps
## and dribbles. Camper adds this as a child after building itself.

const AT := Vector3(-1.195, 1.40, 1.9)   ## on the left flank, in the body's frame
const REACH := 2.8                       ## m: a can this near opens the flap
const MOUTH := Vector3(0, 0.008, 0.022)   ## the neck's open end, in the hub's frame ...
const NECK := Vector3(0, 0.574, 0.819)   ## ... and the way it points
const DIAL := Vector3(0.33, 0.0, 0.0)    ## the dial, to the right of the neck
const DIAL_R := 0.062
const SWEEP := 120.0                     ## degrees either side of straight up

var open := false
var shown := -1.0                        ## litres the dial shows now
var _van: Camper = null
var _hub: Node3D = null                  ## +Z out of the van, +X towards its rear
var _flap: Node3D = null
var _cap: Node3D = null
var _strap: MeshInstance3D = null
var _needle: Node3D = null
var _drops: CPUParticles3D = null
var _k := 0.0                            ## flap: 0 shut, 1 open
var _cap_k := 0.0                        ## cap: 0 screwed on, 1 hanging
var _pour := false                       ## petrol comes, or is about to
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


## The filler's few words: the amount is on the dial, not on the screen.
func _words(inlet: Node) -> void:
	if inlet == null:
		return
	var van := _van
	inlet.set_meta("held_blocked_fn", func(_p, item) -> String:
		if item.kind != "fuel_can":
			return ""
		if item.litres <= 0.05:
			return "This can is empty"
		if van.fuel >= Camper.FUEL_CAPACITY - 0.1:
			return "Tank is full"
		return "")
	# too far is no refusal: with the key held it pours as soon as you are near enough
	inlet.set_meta("held_prompt_fn", func(p, item) -> String:
		if item.kind != "fuel_can":
			return ""
		if item is FuelCan and not item.two_handed and not FuelCan.reaches(van, p):
			return "Come closer to pour petrol in"
		return "Hold to pour petrol in")


func _build() -> void:
	var white := ToonMat.make(Color(0.93, 0.93, 0.94), 0.008)
	var black := ToonMat.make(Color(0.12, 0.12, 0.14), 0.006)
	var ink := ToonMat.make(Color(0.12, 0.12, 0.14), 0.0)
	var hole := ToonMat.make(Color(0.03, 0.03, 0.04), 0.0)
	var grey := ToonMat.make(Color(0.60, 0.61, 0.64), 0.006)
	var red := ToonMat.make(Color(0.80, 0.08, 0.10), 0.005)
	# a shallow dark cup in the flank, the neck standing in it
	_hub.add_child(Build.box(Vector3(0.205, 0.205, 0.02), black, Vector3(0, 0, 0.002), Vector3.ZERO, "Cup"))
	_hub.add_child(Build.cyl(0.036, 0.05, grey, MOUTH - NECK * 0.025, Vector3(55, 0, 0), 18, "Neck"))
	_hub.add_child(Build.cyl(0.029, 0.004, hole, MOUTH, Vector3(55, 0, 0), 18, "Hole"))

	# the cap: in the neck, or hanging on its strap
	_cap = Node3D.new()
	_hub.add_child(_cap)
	_cap.add_child(Build.cyl(0.038, 0.022, black, Vector3.ZERO, Vector3(90, 0, 0), 16, "CapDisc"))
	_cap.add_child(Build.box(Vector3(0.058, 0.014, 0.014), grey, Vector3(0, 0, 0.015), Vector3.ZERO, "CapGrip"))
	_strap = Build.cyl(0.004, 1.0, black, Vector3.ZERO, Vector3.ZERO, 6, "Strap")
	_hub.add_child(_strap)

	# the flap, hinged along its bottom: folded down it is out of the can's way
	_flap = Node3D.new()
	_flap.position = Vector3(0, -0.095, 0.054)
	_hub.add_child(_flap)
	_flap.add_child(Build.box(Vector3(0.19, 0.19, 0.010), white, Vector3(0, 0.095, 0), Vector3.ZERO, "FlapPlate"))
	_flap.add_child(Build.box(Vector3(0.045, 0.010, 0.012), black, Vector3(0, 0.176, 0.008), Vector3.ZERO, "Pull"))
	for side in 2:                 # on the outside, and again inside for whoever pours
		var l := Build.label3d("PETROL", Vector3(0.0, 0.088, 0.0065 if side == 0 else -0.0065), Vector3(180.0 * side, 0, 0), 0.032, Color(0.10, 0.10, 0.12))
		l.outline_size = 0
		_flap.add_child(l)

	# the dial
	_hub.add_child(Build.cyl(DIAL_R + 0.008, 0.026, black, DIAL + Vector3(0, 0, 0.010), Vector3(90, 0, 0), 28, "DialRim"))
	_hub.add_child(Build.cyl(DIAL_R, 0.004, white, DIAL + Vector3(0, 0, 0.0245), Vector3(90, 0, 0), 28, "DialFace"))
	for i in 8:
		var big := i % 2 == 0
		var a := deg_to_rad(SWEEP - 2.0 * SWEEP * i / 7.0)
		var out := Vector3(-sin(a), cos(a), 0)
		var len := 0.012 if big else 0.007
		_hub.add_child(Build.box(Vector3(0.0028, len, 0.002), ink, DIAL + out * (DIAL_R - 0.004 - len * 0.5) + Vector3(0, 0, 0.0272), Vector3(0, 0, rad_to_deg(a)), "Mark"))
		if big:
			_word(str(i * 10), DIAL + out * (DIAL_R - 0.027) + Vector3(0, 0, 0.0275), 0.019, Color(0.10, 0.10, 0.12))
	_needle = Node3D.new()
	_needle.position = DIAL + Vector3(0, 0, 0.031)
	_hub.add_child(_needle)
	_needle.add_child(Build.box(Vector3(0.005, 0.050, 0.002), ToonMat.make(Color(0.86, 0.08, 0.10), 0.0), Vector3(0, 0.020, 0), Vector3.ZERO, "Needle"))
	_needle.add_child(Build.cyl(0.007, 0.005, ink, Vector3.ZERO, Vector3(90, 0, 0), 12, "Boss"))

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
		_look_t = 0.05
		var want := _can_near() or _rising > 0.0
		if want != open:
			open = want
			Sfx.play3d("latch" if open else "click", _van.filler_point(), -8.0)
	var k := move_toward(_k, 1.0 if open else 0.0, delta / 0.35)
	var ck := move_toward(_cap_k, 1.0 if _pour or _rising > 0.0 else 0.0, delta / 0.28)
	if k != _k or ck != _cap_k:
		_k = k
		_cap_k = ck
		_pose()
	# the dial follows the tank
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
	var near := false
	_pour = false
	for n in get_tree().get_nodes_in_group("carryable"):
		var c := n as FuelCan
		if c == null or c.stowed_in != null or (c.holders.is_empty() and not c is FuelDrum):
			continue
		if c.global_position.distance_to(fp) < REACH:
			near = true
			_pour = _pour or c.pouring_out()
	return near


func _pose() -> void:
	var e := smoothstep(0.0, 1.0, _k)
	_flap.rotation.x = deg_to_rad(165.0 * e)
	# the cap: round and out of the neck, then over to hang on its strap
	var off := clampf(_cap_k / 0.5, 0.0, 1.0)
	var over := smoothstep(0.5, 1.0, _cap_k)
	_cap.position = (MOUTH + NECK * (0.010 + 0.05 * off)).lerp(Vector3(0.150, -0.055, 0.030), over)
	_cap.basis = Basis(Vector3.RIGHT, deg_to_rad(-35.0 * (1.0 - over))) * Basis(Vector3.BACK, -off * TAU * 0.75)
	_cap.visible = e > 0.3             # shut: behind the flap
	_strap.visible = _cap.visible
	FuelCan.lay(_strap, Vector3(0.095, 0.045, 0.012), _cap.position)


func _show(litres: float) -> void:
	shown = clampf(litres, 0.0, Camper.FUEL_CAPACITY)
	var shake := sin(GameClock.ms() * 0.02) * 0.6 if _rising > 0.0 else 0.0
	_needle.rotation.z = deg_to_rad(SWEEP - 2.0 * SWEEP * shown / Camper.FUEL_CAPACITY + shake)
