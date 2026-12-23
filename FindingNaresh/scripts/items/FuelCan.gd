class_name FuelCan
extends Carryable

## A 20 L jerrycan. Its weight follows its contents, so a full can is a
## two-hand lug and an empty one swings about - which is also how an attentive
## player can tell a can is empty without being told. A slot down its sides
## shows the petrol inside.
##
## Pouring (the user, 2026-12-23): it is lifted beside the van's filler, its
## spout goes into the neck, it tips further as it empties, and the petrol is
## seen running. Let go and it comes back upright.

const CAPACITY := 20.0
const EMPTY_MASS := 2.0
const KG_PER_L := 0.8

const SPOUT_TIP := Vector3(-0.22, 0.66, 0)   ## the spout's mouth, in the can's own frame
const TILT_FULL := 68.0                      ## degrees over when it starts to run ...
const TILT_EMPTY := 108.0                    ## ... and for the last drop
const LIFT_S := 0.35                         ## s from the button to the first petrol
const SLOT_LOW := 0.07                       ## the level slot, bottom and height
const SLOT_H := 0.34

var litres := CAPACITY
var _tip := 0.0                  ## 0 carried upright .. 1 at the filler
var _pour_s := 0.0               ## s it has been at the filler
var _flow_t := 0.0               ## > 0: petrol ran in the last moments
var _phase := 0.0
var _levels: Array[MeshInstance3D] = []
var _stream: MeshInstance3D = null
var _van: Camper = null          ## the van being poured into


static func create(fill := CAPACITY) -> FuelCan:
	var c := FuelCan.new()
	c.litres = fill
	return c


func _ready() -> void:
	item_name = "fuel can"
	kind = "fuel_can"
	_build()
	_update_mass()
	super._ready()


func _update_mass() -> void:
	mass = EMPTY_MASS + litres * KG_PER_L
	var k := clampf(litres / CAPACITY, 0.0, 1.0)
	for m in _levels:
		m.visible = k > 0.003
		m.scale.y = maxf(0.003, k)
		m.position.y = SLOT_LOW + SLOT_H * k * 0.5


func label() -> String:
	if litres <= 0.05:
		return "fuel can (empty)"
	if litres >= CAPACITY - 0.05:
		return "fuel can (full)"
	return "fuel can (%d L)" % int(round(litres))


## Pour up to `amount` litres out; returns how much actually came out.
func pour(amount: float) -> float:
	if not holders.is_empty() and not two_handed and _pour_s < LIFT_S:
		return 0.0               # still being lifted to the neck
	var out := minf(amount, litres)
	litres -= out
	_update_mass()
	_refresh_prompt()
	if out > 0.0005:
		_flow_t = 0.12
		_tell_story()
	return out


## The opening waits for petrol to go into the van: the station's can, or any other they brought.
func _tell_story() -> void:
	if not is_inside_tree():
		return
	var story := get_tree().get_first_node_in_group("story") as Story
	if story != null and (has_meta("town_petrol") or story.opening_mode):
		story.flags["town_fuel_filled"] = true


func _physics_process(delta: float) -> void:
	if not two_handed:
		var at_filler := pouring and not holders.is_empty()
		if at_filler:
			_van = _near_van()
			_pour_s += delta
		else:
			_pour_s = 0.0
		_tip = move_toward(_tip, 1.0 if at_filler and _van != null else 0.0, delta / 0.45)
		_phase += delta * (2.0 + minf(linear_velocity.length(), 5.0) * 1.3)
	super._physics_process(delta)


func _process(delta: float) -> void:
	_flow_t = maxf(0.0, _flow_t - delta)
	if _stream == null:
		return
	var on := _flow_t > 0.0 and pouring and _van != null and is_instance_valid(_van)
	_stream.visible = on
	if not on:
		return
	# from the spout down into the neck, wavering a little
	var a := global_transform * SPOUT_TIP
	var b := _van.filler_point()
	var d := b - a
	var l := d.length()
	if l < 0.02 or l > 0.8:
		_stream.visible = false
		return
	var y := d / l
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var w := 1.0 + sin(_phase * 9.0) * 0.2
	_stream.global_transform = Transform3D(Basis(x * w, y * l, x.cross(y) * w), (a + b) * 0.5)


func _near_van() -> Camper:
	for n in get_tree().get_nodes_in_group("camper"):
		var c := n as Camper
		if c != null and c.filler_point().distance_to(global_position) < 3.5:
			return c
	return null


## At the filler: end-on to the van, spout towards it, further over the emptier it is.
func _pour_basis() -> Basis:
	var out := -_van.global_transform.basis.x
	out.y = 0.0
	out = out.normalized()
	var tilt := lerpf(TILT_EMPTY, TILT_FULL, clampf(litres / CAPACITY, 0.0, 1.0)) + sin(_phase * 2.2) * 1.4
	return Basis(out, Vector3.UP, out.cross(Vector3.UP)) * Basis(Vector3.BACK, deg_to_rad(tilt))


func _hold_target(p) -> Vector3:
	if two_handed or not pouring or _van == null or not is_instance_valid(_van):
		return super._hold_target(p)
	var out := -_van.global_transform.basis.x
	var mouth := _van.filler_point() + out * 0.09 + Vector3.UP * 0.11
	return mouth - _pour_basis() * SPOUT_TIP


func _hold_basis(yaw: float) -> Basis:
	if two_handed:
		return super._hold_basis(yaw)
	# carried: an empty one swings, a full one barely moves
	var sway := deg_to_rad(lerpf(8.0, 2.0, heaviness())) * clampf(linear_velocity.length() / 3.0, 0.0, 1.0)
	var carry := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, sin(_phase) * sway)
	if _tip <= 0.0 or _van == null or not is_instance_valid(_van):
		return carry
	var k := smoothstep(0.0, 1.0, _tip)
	return Basis(carry.get_rotation_quaternion().slerp(_pour_basis().get_rotation_quaternion(), k))


func _build() -> void:
	var red := ToonMat.make(Color(0.78, 0.09, 0.11), 0.010)
	var dark := ToonMat.make(Color(0.13, 0.13, 0.15), 0.008)
	var pale := ToonMat.make(Color(0.86, 0.87, 0.89), 0.0)
	var petrol := ToonMat.make(Color(0.10, 0.09, 0.10), 0.0)
	add_child(Build.box(Vector3(0.36, 0.40, 0.165), red, Vector3(0, 0.215, 0), Vector3.ZERO, "Body"))
	add_child(Build.box(Vector3(0.33, 0.03, 0.14), dark, Vector3(0, 0.012, 0), Vector3.ZERO, "Foot"))
	add_child(Build.box(Vector3(0.28, 0.06, 0.15), red, Vector3(0.015, 0.435, 0), Vector3.ZERO, "Shoulder"))
	# the pressed X on both faces, left of the level slot
	for s in [-1.0, 1.0]:
		for r in [48.0, -48.0]:
			add_child(Build.box(Vector3(0.32, 0.028, 0.016), red, Vector3(-0.045, 0.22, 0.086 * s), Vector3(0, 0, r), "Rib"))
	# three carrying bars on two posts
	for hz in [-0.045, 0.0, 0.045]:
		add_child(Build.box(Vector3(0.19, 0.022, 0.022), dark, Vector3(0.05, 0.525, hz), Vector3.ZERO, "Grip"))
	for hx in [-0.035, 0.135]:
		add_child(Build.box(Vector3(0.025, 0.08, 0.12), dark, Vector3(hx, 0.49, 0), Vector3.ZERO, "GripPost"))
	# the neck, its cap hanging open, and the spout, leaning to -X
	add_child(Build.cyl(0.038, 0.07, dark, Vector3(-0.125, 0.475, 0), Vector3(0, 0, 27), 12, "Neck"))
	add_child(Build.cyl(0.021, 0.17, pale, Vector3(-0.18, 0.577, 0), Vector3(0, 0, 27), 10, "Spout"))
	add_child(Build.cyl(0.027, 0.02, dark, SPOUT_TIP + Vector3(0.004, -0.008, 0), Vector3(0, 0, 27), 10, "SpoutLip"))
	add_child(Build.cyl(0.036, 0.022, dark, Vector3(-0.13, 0.42, 0.092), Vector3(90, 0, 0), 12, "Cap"))
	# the level slot: both faces and the narrow end that faces whoever pours
	var slots := [[Vector3(0.145, 0, 0.0835), Vector3(0.042, SLOT_H, 0.006)], [Vector3(0.145, 0, -0.0835), Vector3(0.042, SLOT_H, 0.006)],
		[Vector3(0.181, 0, 0), Vector3(0.006, SLOT_H, 0.05)]]
	for e in slots:
		var at: Vector3 = e[0]
		var sz: Vector3 = e[1]
		add_child(Build.box(sz, pale, at + Vector3(0, SLOT_LOW + SLOT_H * 0.5, 0), Vector3.ZERO, "Slot"))
		var lv := Build.box(Vector3(maxf(0.0105, sz.x - 0.008), SLOT_H, maxf(0.0105, sz.z - 0.008)), petrol, at, Vector3.ZERO, "Level")
		add_child(lv)
		_levels.append(lv)
	_stream = Build.cyl(0.013, 1.0, ToonMat.make(Color(0.80, 0.12, 0.12), 0.0, 0.4, Color(0.25, 0.02, 0.02)), Vector3.ZERO, Vector3.ZERO, 8, "Stream")
	_stream.top_level = true
	_stream.visible = false
	_stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_stream)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.36, 0.52, 0.17)
	cs.shape = sh
	cs.position = Vector3(0, 0.26, 0)
	add_child(cs)
