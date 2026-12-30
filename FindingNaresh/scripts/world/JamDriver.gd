extends Node3D
## The driver of a car in the knot, leaning out of the open right-hand window (the user, 2026-12-25: "everything needs
## to be visually seen"). Who he is shows from afar: calm nods, pushy is red and shakes his fist, the one on his phone
## has his head down over a lit screen, the arrogant one has dark glasses, folded arms and looks away.

const M := TrafficCar.Mind

var mind := 0
var head: Node3D
var arm: Node3D
var phone: Node3D
var _t := 0.0
var _jump := 0.0
var _mouth: Node3D
var _talk := 0.0
var poised := false               ## somebody stands where he can see him: his hand comes up a little, waiting for the sign
var _folded: Array[Node3D] = []
var _snub := 0.0                  ## s left of "I know there's room": looks at his gap, at you, folds his arms, window up, revs
var _glass: Node3D
var _motor: NoiseLoop
const SNUB := 5.0


func build(mind_: int, coat: Color) -> void:
	mind = mind_
	scale = Vector3.ONE * 1.35
	var angry := mind == M.AGGRESSIVE
	var skin := ToonMat.make(Color(0.86, 0.10, 0.08) if angry else Color(0.80, 0.62, 0.48))
	var dark := ToonMat.make(Color(0.06, 0.06, 0.07))
	var white := ToonMat.make(Color(0.95, 0.95, 0.95))
	var cloth := ToonMat.make(coat)
	add_child(Build.box(Vector3(0.03, 0.44, 0.62), dark, Vector3(-0.02, 0.06, 0), Vector3.ZERO, "OpenWindow"))
	add_child(Build.box(Vector3(0.26, 0.26, 0.36), cloth, Vector3(0.10, -0.14, 0), Vector3.ZERO, "Chest"))
	head = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0.16, 0.12, 0)
	add_child(head)
	head.add_child(Build.sphere(0.14, skin, Vector3.ZERO, Vector3(1, 1.15, 1), "Face"))
	head.add_child(Build.sphere(0.148, dark, Vector3(0, 0.05, 0.035), Vector3(1, 0.95, 1), "Hair"))
	head.add_child(Build.box(Vector3(0.035, 0.05, 0.05), skin, Vector3(0, -0.01, -0.15), Vector3.ZERO, "Nose"))
	for s: float in [-1.0, 1.0]:
		if mind == M.ARROGANT:
			head.add_child(Build.box(Vector3(0.10, 0.06, 0.02), dark, Vector3(0.056 * s, 0.03, -0.142), Vector3.ZERO, "Glasses"))
			continue
		head.add_child(Build.sphere(0.034, white, Vector3(0.055 * s, 0.03, -0.122), Vector3.ONE, "Eye"))
		head.add_child(Build.sphere(0.017, dark, Vector3(0.055 * s, 0.03, -0.152), Vector3.ONE, "Pupil"))
		if angry:
			head.add_child(Build.box(Vector3(0.09, 0.025, 0.03), dark, Vector3(0.055 * s, 0.078, -0.145), Vector3(0, 0, 24.0 * s), "Brow"))
	var wide := 0.10 if angry else 0.07
	_mouth = Build.box(Vector3(wide, 0.06 if angry else 0.015, 0.02), dark, Vector3(0, -0.08, -0.13), Vector3.ZERO, "Mouth")
	head.add_child(_mouth)
	arm = Node3D.new()
	arm.name = "Arm"
	arm.position = Vector3(0.24, -0.10, -0.04)
	add_child(arm)
	arm.add_child(Build.box(Vector3(0.09, 0.09, 0.44), cloth, Vector3(0, 0, -0.22), Vector3.ZERO, "Sleeve"))
	arm.add_child(Build.sphere(0.085 if angry else 0.065, skin, Vector3(0, 0, -0.48), Vector3.ONE, "Hand"))
	arm.add_child(Build.box(Vector3(0.03, 0.03, 0.12), skin, Vector3(0, 0, -0.58), Vector3.ZERO, "Finger"))
	if mind == M.ARROGANT:
		arm.visible = false
		for s: float in [-1.0, 1.0]:
			var f := Build.box(Vector3(0.09, 0.09, 0.40), cloth, Vector3(0.27, -0.12 + 0.03 * s, 0), Vector3(16.0 * s, 0, 0), "Folded")
			add_child(f)
			_folded.append(f)
	elif mind == M.CARELESS:
		phone = Node3D.new()
		phone.name = "Phone"
		# held up in his hand out of the window, lit on both sides: seen from the front, the side and behind (the user, 2026-12-28)
		phone.position = Vector3(0.30, 0.02, -0.47)
		phone.rotation_degrees = Vector3(-32, -28, 0)
		add_child(phone)
		var lit := StandardMaterial3D.new()
		lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lit.albedo_color = Color(1, 1, 1)
		phone.add_child(Build.box(Vector3(0.21, 0.37, 0.03), dark, Vector3.ZERO, Vector3.ZERO, "Case"))
		phone.add_child(Build.box(Vector3(0.18, 0.33, 0.01), lit, Vector3(0, 0, 0.017), Vector3.ZERO, "Screen"))
		phone.add_child(Build.box(Vector3(0.05, 0.05, 0.01), lit, Vector3(-0.055, 0.13, -0.017), Vector3.ZERO, "Flash"))
		for k in 4:                      # what he watches: a picture and lines under it
			phone.add_child(Build.box(Vector3(0.14, 0.12 if k == 0 else 0.018, 0.004), dark, Vector3(0, 0.08 if k == 0 else -0.02 - 0.035 * float(k), 0.023), Vector3.ZERO, "Feed"))
		var glow := OmniLight3D.new()
		glow.light_energy = 1.4
		glow.omni_range = 1.3
		glow.position = Vector3(0, 0.05, 0.12)
		phone.add_child(glow)


## Somebody knocked: he jumps and the phone is gone.
func startle() -> void:
	_jump = 0.6


## There is room behind him and he won't.
func snub() -> void:
	_snub = SNUB
	if _glass == null:
		_glass = Build.box(Vector3(0.03, 0.44, 0.62), ToonMat.make(Color(0.55, 0.57, 0.60)), Vector3.ZERO, Vector3.ZERO, "Glass")
		add_child(_glass)


func _snubs(delta: float, at: Vector3) -> void:
	_snub -= delta
	var t := SNUB - _snub
	var look := Vector3(0, -2.7, 0) if t < 1.2 else _toward(at, head.position) if t < 2.4 and at.is_finite() else Vector3(0.35, 0.2, 0)
	head.rotation = head.rotation.lerp(look, 1.0 - exp(-9.0 * delta))
	arm.visible = false
	for f in _folded:
		f.visible = t > 1.8
	# up goes the window before his folded arms, and down again at the end
	var up := smoothstep(2.6, 3.4, t) * (1.0 - smoothstep(SNUB - 0.5, SNUB, t))
	_glass.visible = up > 0.01 and _snub > 0.0
	_glass.scale.y = maxf(0.02, up)
	_glass.position = Vector3(0.36, -0.16 + 0.22 * up, 0)
	var rev := maxf(0.0, sin((t - 3.0) * 5.0)) if t > 3.0 else 0.0
	head.position.y = 0.12 + rev * 0.02 * sin(t * 60.0)
	if _motor == null:
		_motor = NoiseLoop.new()
		_motor.kind = NoiseLoop.Kind.ENGINE
		_motor.max_distance = 35.0
		add_child(_motor)
	_motor.target = rev if _snub > 0.0 else 0.0
	_motor.pitch = 1.0 + rev


## `at`: the player he looks at, INF for none. `blocker`: who is in his way, INF for none.
func tick(c: Node3D, delta: float, at: Vector3, blocker: Vector3, answer: int) -> void:
	_t += delta
	_jump = maxf(0.0, _jump - delta)
	if _snub > 0.0:
		_snubs(delta, at)
		return
	var asleep: bool = mind == M.CARELESS and not c.get("awake")
	if phone != null:
		phone.visible = asleep
	var look := Vector3(sin(_t * 0.7) * 0.05, 0, 0)
	if asleep:
		look = Vector3(-0.75 + sin(_t * 1.3) * 0.05, 0, 0)
	elif mind == M.ARROGANT:
		look = Vector3(0.35, -1.35, 0) if answer != 1 else Vector3(0.1, 0, 0)
		if answer == -1 and at.is_finite():
			look = _toward(at, head.position)
	elif at.is_finite():
		look = _toward(at, head.position)
		if mind != M.AGGRESSIVE and (answer == 1 or fmod(_t, 4.0) < 0.9):
			look.x += sin(_t * 14.0) * 0.22          # nods
	if mind == M.AGGRESSIVE:
		look.y += sin(_t * 17.0) * 0.12
	var shows := answer == -1 and blocker.is_finite()       # not he: that one there
	if shows and fmod(_t, 2.4) < 1.2:
		look = _toward(blocker, head.position)
	elif answer == -1:
		look.y += sin(_t * 15.0) * 0.45              # no
	head.rotation = head.rotation.lerp(look, 1.0 - exp(-10.0 * delta))
	var talks := CarBubble.talks(c)      # his mouth goes, he leans out to you and his hand goes with it
	_talk = move_toward(_talk, 1.0 if talks else 0.0, delta * 5.0)
	_mouth.scale.y = 1.0 + (absf(sin(_t * 19.0)) * (1.2 if mind == M.AGGRESSIVE else 4.0) if talks else 0.0)
	head.position.x = 0.16 + 0.10 * _talk
	head.position.y = 0.12 + (0.14 * sin(_jump / 0.6 * PI) if _jump > 0.0 else 0.0)
	var want := Vector3(-1.2, 0, 0)                  # hangs on the door
	if mind == M.ARROGANT:
		arm.visible = blocker.is_finite() and (shows or fmod(_t, 7.0) < 2.5)
		for f in _folded:
			f.visible = not arm.visible
	if asleep:
		want = Vector3(0.22, -0.12, 0)               # the hand under the phone
	elif shows:
		var s := _toward(blocker, arm.position)
		want = Vector3(clampf(s.x, -0.3, 0.5) + 0.12 + maxf(0.0, sin(_t * 9.0)) * 0.22, s.y, 0)
	elif answer == 1:
		want = Vector3(1.35, -0.6, 0)
	elif mind == M.AGGRESSIVE and (not blocker.is_finite() or fmod(_t, 4.0) < 2.4):
		want = Vector3(1.0 + sin(_t * 15.0) * 0.45, 0, 0)            # the fist
	elif blocker.is_finite():
		var b := to_local(blocker) - arm.position
		want = Vector3(clampf(atan2(b.y, Vector2(b.x, b.z).length()), -0.3, 0.3) + sin(_t * 6.0) * 0.08, clampf(atan2(-b.x, -b.z), -1.2, 0.9), 0)
	if poised and answer == 0 and mind != M.AGGRESSIVE:
		want = Vector3(0.75 + sin(_t * 2.5) * 0.06, -0.5, 0)
	if talks and not asleep:
		want.x += sin(_t * 11.0) * 0.10
	arm.rotation = arm.rotation.lerp(want, 1.0 - exp(-12.0 * delta))


## Pitch and yaw from `from` (his own space) to a place in the world.
func _toward(at: Vector3, from: Vector3) -> Vector3:
	var d := to_local(at) - from
	return Vector3(clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.5, 0.6), clampf(atan2(-d.x, -d.z), -1.7, 1.7), 0)
