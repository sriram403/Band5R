extends Node3D

## First lift. Positions are relative to the cab. The hoist owns the rope
## and sling, each load supplies its own lifting points and motion.
const TIP := Vector3(-0.55, 7.4, -9)
const REST := Vector3(-0.55, 1.98, -9)
const TRAVEL := 1.6
const SPEED := 0.65

var driver: PlayerRig
var hook := Node3D.new()
var cable: MeshInstance3D
var straps: Array[MeshInstance3D] = []
var eyes: Array[Node3D] = []
var move_load: Callable
var lift := 0.0
var rigged := false
var lever := Node3D.new()

var steel := ToonMat.make(Color("283846"))
var yellow := ToonMat.make(Color("ffb425"))
var red := ToonMat.make(Color("dc4427"))
var glass := ToonMat.make(Color("26516a"))
var white := ToonMat.make(Color("e4eee9"))
var blue := ToonMat.make(Color("1787aa"))


func _ready() -> void:
	_cab()
	_hoist()
	_fish_truck()
	_update_lines()


func _cab() -> void:
	add_child(Build.solid_box(Vector3(2.5, 1.2, 2.5), steel, Vector3(0, 0.6, 0)))
	add_child(Build.solid_box(Vector3(2.25, 0.65, 2.25), yellow, Vector3(0, 1.52, 0)))
	add_child(Build.box(Vector3(2.4, 0.16, 2.4), yellow, Vector3(0, 3.35, 0)))
	for side in [-1, 1]:
		for end in [-1, 1]:
			add_child(Build.box(Vector3(0.09, 1.55, 0.09), steel, Vector3(side, 2.57, end)))
		add_child(Build.box(Vector3(0.08, 1.8, 0.08), yellow, Vector3(side * 0.38, 1.0, 1.38)))
	for step in 5:
		add_child(Build.box(Vector3(0.8, 0.065, 0.17), steel, Vector3(0, 0.24 + step * 0.31, 1.38)))
	add_child(Build.box(Vector3(0.86, 1.47, 0.08), glass, Vector3(0, 2.48, 1.09)))
	add_child(Build.label3d("CRANE", Vector3(0, 2.26, 1.15), Vector3.ZERO, 0.19))
	var entry := Build.interact_area(Vector3(1.15, 2.3, 0.48), Vector3(0, 1.47, 1.36), "Climb into crane", _enter, "CabLadder")
	entry.set_meta("blocked_fn", func() -> String: return "Cab occupied" if driver != null else "")
	add_child(entry)
	add_child(Build.box(Vector3(0.64, 0.18, 0.6), steel, Vector3(0, 1.73, 0)))
	add_child(Build.box(Vector3(0.66, 0.87, 0.16), steel, Vector3(0, 2.05, 0.34)))
	add_child(Build.box(Vector3(1.87, 0.22, 0.45), steel, Vector3(0, 1.94, -0.85)))
	lever.position = Vector3(0.36, 2.05, -0.74)
	add_child(lever)
	lever.add_child(Build.cyl(0.024, 0.18, white, Vector3(0, 0.09, 0)))
	lever.add_child(Build.sphere(0.06, red, Vector3(0, 0.18, 0)))


func _enter(p: PlayerRig) -> void:
	if driver != null or p.seat != null:
		return
	driver = p
	p.set_crane_cab(self, global_transform * Transform3D(Basis(Vector3.UP, -0.18), Vector3(0, 1.82, 0)))


func drive(p: PlayerRig, delta: float) -> void:
	if p.dev.just_pressed("interact"):
		lever.rotation.x = 0
		driver = null
		p.set_crane_cab(null, global_transform * Transform3D(Basis(), Vector3(0, 0.08, 2.35)))
		return
	var axis := p.dev.move().y
	lever.rotation.x = -axis * 0.55
	var next := clampf(lift + axis * SPEED * delta, 0, TRAVEL)
	if next != lift:
		lift = next
		if rigged:
			move_load.call(lift)
		_update_lines()
	var state := "Rigged" if rigged else "Free hook"
	var text := "%s  %.1f m    [%s/%s] Hoist    [%s] Exit" % [state, lift,
		p.dev.glyph("fwd"), p.dev.glyph("back"), p.dev.glyph("interact")]
	if text != p.prompt_text:
		p.prompt_text = text
		p.prompt_changed.emit(text)


func _hoist() -> void:
	add_child(Build.solid_box(Vector3(0.74, 7.5, 0.8), yellow, Vector3(-1.7, 3.75, 0)))
	add_child(Build.box(Vector3(2.05, 0.52, 0.8), steel, Vector3(-1.13, 7.43, 0)))
	add_child(Build.box(Vector3(0.5, 0.52, 10.6), yellow, Vector3(TIP.x, TIP.y, -4)))
	add_child(Build.cyl(0.4, 0.56, steel, TIP, Vector3(0, 0, 90)))
	cable = Build.box(Vector3(0.05, 1, 0.05), steel)
	add_child(cable)
	hook.name = "Hook"
	add_child(hook)
	hook.add_child(Build.box(Vector3(0.34, 0.4, 0.32), yellow, Vector3(0, 0.24, 0)))
	hook.add_child(Build.cyl(0.1, 0.43, steel, Vector3(0, 0.24, 0), Vector3(90, 0, 0)))
	hook.add_child(Build.box(Vector3(0.22, 0.09, 0.12), red))


func _line(mesh: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var span := b - a
	mesh.position = (a + b) * 0.5
	mesh.basis = Basis(Quaternion(Vector3.UP, span.normalized())) * Basis.from_scale(Vector3(1, span.length(), 1))


func _update_lines() -> void:
	hook.position = REST + Vector3.UP * lift
	_line(cable, hook.position, TIP)
	for i in straps.size():
		var end := to_local(eyes[i].global_position) if rigged else hook.position + Vector3(0, -1.05, 0.12 * (2 * i - 1))
		_line(straps[i], hook.position, end)


func _lifting_point(load: Node3D, point: Vector3, motion: Callable) -> void:
	var eye := Build.interact_area(Vector3(0.96, 1.48, 0.48), point, "Attach rear sling", _toggle, "SlingEye")
	eye.set_meta("prompt_fn", func(_p) -> String: return "Unclip sling" if rigged else "Attach rear sling")
	eye.set_meta("blocked_fn", func() -> String:
		if lift == 0:
			return ""
		return "Set the load down first" if rigged else "Lower the hook to the bumper")
	eye.add_child(Build.box(Vector3(0.4, 0.23, 0.14), yellow))
	eye.add_child(Build.box(Vector3(0.19, 0.1, 0.16), steel))
	load.add_child(eye)
	eyes.append(eye)
	move_load = motion
	var strap := Build.box(Vector3(0.07, 1, 0.07), red)
	add_child(strap)
	straps.append(strap)


func _toggle(p: PlayerRig) -> void:
	if lift != 0:
		return
	rigged = not rigged
	_update_lines()
	p.say("Rear sling secured." if rigged else "Sling clear.", 1.8)


func _fish_truck() -> void:
	# Origin on the front axle. The rear tyre pair lies canted on the broken stub.
	var body := Node3D.new()
	body.name = "FishTruck"
	body.position = Vector3(5, 0.5, -9)
	add_child(body)
	body.add_child(Build.solid_box(Vector3(6.5, 0.32, 2.08), steel, Vector3(-2.12, 0.26, 0)))
	body.add_child(Build.solid_box(Vector3(4.48, 2.37, 2.2), white, Vector3(-2.85, 1.63, 0)))
	body.add_child(Build.solid_box(Vector3(1.65, 1.15, 2.12), blue, Vector3(0.25, 0.91, 0)))
	body.add_child(Build.solid_box(Vector3(1.48, 0.83, 2.04), glass, Vector3(0.21, 1.87, 0)))
	body.add_child(Build.box(Vector3(1.64, 0.12, 2.18), blue, Vector3(0.21, 2.32, 0)))
	body.add_child(Build.box(Vector3(0.53, 0.52, 1.46), white, Vector3(-0.36, 2.65, 0)))
	for i in 5:
		body.add_child(Build.box(Vector3(0.04, 0.05, 1.1), steel, Vector3(-0.08, 2.48 + i * 0.08, 0)))
	var tilt := func(h: float): body.rotation.z = -asin(h / 5.35)
	for sign_z in [-1, 1]:
		body.add_child(Build.box(Vector3(4.49, 0.25, 0.03), blue, Vector3(-2.85, 0.76, sign_z * 1.11)))
		body.add_child(Build.label3d("COLD  •  FISH", Vector3(-2.85, 1.75, sign_z * 1.12),
			Vector3(0, 90 - sign_z * 90, 0), 0.44, Color("11638a")))
		body.add_child(Build.box(Vector3(0.19, 0.22, 0.36), red, Vector3(-5.35, 0.25, sign_z * 0.75)))
		_lifting_point(body, Vector3(-5.35, 0.38, sign_z * 1.08), tilt)
		for axle in [0, -4]:
			var centre := Vector3(axle, 0, sign_z * 0.95)
			var angle := Vector3(90, 0, 0)
			if axle != 0:
				angle.x += sign_z * 28
				centre.y = 0.02
			body.add_child(Build.solid_cyl(0.5, 0.34, steel, centre, angle))
			body.add_child(Build.cyl(0.24, 0.38, white, centre, angle))

