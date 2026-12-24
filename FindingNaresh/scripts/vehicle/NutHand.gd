extends Node3D
## The free (left) hand, palm up, with the wheel nuts lying in it (the user, List 6 no. 17: on the
## ground they looked like something to pick up). Child of the head like the torch (TorchFit), so
## the partner sees it too. TyreChange says how many nuts and when it is up.

const UP := Vector3(-0.21, -0.215, -0.50)
const DOWN := Vector3(-0.26, -0.55, -0.36)
const RISE_S := 0.22
## Where the nuts came to lie in the palm, and how each is turned.
const LIE: Array[Vector3] = [Vector3(-0.024, 0.036, 0.022), Vector3(0.026, 0.036, 0.012), Vector3(-0.004, 0.036, -0.030),
	Vector3(0.034, 0.038, -0.040), Vector3(0.004, 0.072, -0.004)]
const TURN: Array[Vector3] = [Vector3(0, 20, 90), Vector3(0, 75, 84), Vector3(0, -35, 90), Vector3(0, 10, 0), Vector3(12, 50, 76)]

var up := false                  ## wanted: held out
var _k := 0.0
var _nuts: Array[Node3D] = []


func _ready() -> void:
	name = "NutHand"
	var glove := ToonMat.make(Color(0.20, 0.20, 0.22), 0.004)
	var cuff := ToonMat.make(Color(0.80, 0.80, 0.82), 0.004)
	rotation_degrees = Vector3(26, -14, 0)              # the palm tips towards the eyes
	add_child(Build.box(Vector3(0.115, 0.028, 0.115), glove, Vector3.ZERO, Vector3.ZERO, "Palm"))
	for i in 4:                                         # fingers, curled up at the far end
		var x := -0.043 + 0.0287 * i
		var long: float = [0.046, 0.052, 0.049, 0.036][i]     # index (by the thumb) .. little finger
		add_child(Build.box(Vector3(0.025, 0.024, long), glove, Vector3(x, 0.011, -0.072), Vector3(38, 0, 0), "Finger%d" % i))
		add_child(Build.box(Vector3(0.023, 0.034, 0.021), glove, Vector3(x, 0.040, -0.092), Vector3(12, 0, 0), "Tip%d" % i))
	# a LEFT hand, palm up, fingers away from the eyes: its thumb is on the left, the outer side
	add_child(Build.box(Vector3(0.030, 0.028, 0.066), glove, Vector3(-0.066, 0.010, 0.016), Vector3(16, 36, 0), "Thumb"))
	add_child(Build.box(Vector3(0.025, 0.024, 0.044), glove, Vector3(-0.088, 0.027, -0.024), Vector3(28, 6, 0), "ThumbTip"))
	add_child(Build.box(Vector3(0.095, 0.050, 0.035), cuff, Vector3(0, -0.004, 0.072), Vector3.ZERO, "Cuff"))
	add_child(Build.box(Vector3(0.080, 0.070, 0.20), glove, Vector3(0, -0.020, 0.185), Vector3(-10, 0, 0), "Forearm"))
	for k in LIE.size():
		var n := SpareWheel.nut("Nut%d" % k)
		n.position = LIE[k]
		n.rotation_degrees = TURN[k]
		n.visible = false
		add_child(n)
		_nuts.append(n)
	for m in find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position = DOWN
	visible = false


func show_nuts(count: int) -> void:
	for k in _nuts.size():
		_nuts[k].visible = k < count


## The nuts seen in it now.
func seen() -> int:
	var n := 0
	for x in _nuts:
		if x.is_visible_in_tree():
			n += 1
	return n


## Where nut number `n` lies (world).
func place(n: int) -> Transform3D:
	var k := clampi(n, 0, LIE.size() - 1)
	return global_transform * Transform3D(Basis.from_euler(TURN[k] * (PI / 180.0)), LIE[k])


func _physics_process(delta: float) -> void:
	var was := visible
	_k = move_toward(_k, 1.0 if up else 0.0, delta / RISE_S)
	visible = _k > 0.0
	position = DOWN.lerp(UP, smoothstep(0.0, 1.0, _k))
	if visible and not was:
		reset_physics_interpolation()
