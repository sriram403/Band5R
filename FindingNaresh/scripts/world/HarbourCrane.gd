extends Node3D

## Cross travel along the yard beam. All positions are relative to the cab.
const TIP := Vector3(-0.55, 7.4, -9)
const REST := Vector3(-0.55, 1.98, -9)
const TRAVEL := 1.6
const SPEED := 0.65

const LEFT_END := -7.9
const CAPACITY := 2500
const CENTRED := 0.30
const MAX_REACH := 0.72
const CLEARANCE := 1.62

var driver: PlayerRig
var hook := Node3D.new()
var cable: MeshInstance3D
var straps: Array[MeshInstance3D] = []
var ribbon: MeshInstance3D
var trolley := Node3D.new()
var travel_speed := 0.0
var wind_time := 0.0
var wind := 0.0
var swing := 0.0 # horizontal displacement from the sheave, metres
var swing_speed := 0.0
var cargo: Array[Node3D] = []
var attached: Node3D
var truck: Node3D
var transfer: Node3D # only the real harbour has a workshop track
var warning := ""
var lift := 0.0
var rigged: bool:
	get: return attached != null
var lever := Node3D.new()
const BUTTONS := ["Left", "Right", "Up", "Down", "Brake", "Wipe", "Horn"]
var panel := Node3D.new()
var buttons: Array[MeshInstance3D] = []
var aimed := ""
var pressed := ""
var horn := NoiseLoop.new()
var wipers_on := false
var blade := Node3D.new()
var spray := ShaderMaterial.new()
var wipe_phase := 0.0
var wetness := 1.0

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
	_pallet("Ice", -2.95, 900, blue)
	_pallet("Nets", -6.1, 450, yellow)
	_pallet("Ballast", LEFT_END, 3200, steel)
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
	_controls()
	_windscreen()


func _controls() -> void:
	panel.position = Vector3(-0.20, 2.105, -0.78)
	panel.rotation.x = deg_to_rad(-55)
	add_child(panel)
	panel.add_child(Build.box(Vector3(0.91, 0.14, 0.08), steel, Vector3(0, 0, -0.04)))
	for i in BUTTONS.size():
		var key := Build.box(Vector3(0.115, 0.10, 0.024), blue, Vector3((i - 3) * 0.128, 0, 0.012))
		key.name = BUTTONS[i]
		panel.add_child(key)
		buttons.append(key)
		key.add_child(Build.label3d(key.name, Vector3(0, 0, 0.014), Vector3.ZERO, 0.035))
	horn.kind = NoiseLoop.Kind.HORN
	horn.volume_db = 2
	horn.position = Vector3(0, 3.4, -0.75)
	add_child(horn)


func _aim(cam: Camera3D) -> String:
	var ray := panel.global_transform.affine_inverse() * cam.global_transform
	var hit = Plane(Vector3.BACK, 0.024).intersects_ray(ray.origin, -ray.basis.z)
	if hit != null and absf(hit.y) < 0.06:
		for key in buttons:
			if absf(hit.x - key.position.x) < 0.064:
				return key.name
	return ""


func _windscreen() -> void:
	# Salt spray sits on the front pane. Use the blade's angle and length
	# in pane metres so even the unswept corners stay wet when looking around.
	var pane := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.92, 1.22)
	pane.mesh = quad
	pane.position = Vector3(0, 2.66, -1.0)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spray.shader = Shader.new()
	spray.shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float cleared = 0.0;
uniform float wet = 1.0;
uniform float unswept = 1.0;
void fragment() {
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y) * vec2(1.92, 1.22);
	float angle = atan(p.y, p.x);
	float film = length(p) < 0.94 ? (angle < cleared ? wet : unswept) : 1.0;
	vec2 cell = p * vec2(21.0, 17.0);
	vec3 seed = fract(sin(dot(floor(cell), vec2(41.37, 73.51)) + vec3(1., 2., 3.)) * 4375.5);
	vec2 d = fract(cell) - 0.2 - seed.xy * 0.6;
	float r = length(d) / (0.05 + seed.z * 0.13);
	ALBEDO = mix(vec3(0.035, 0.12, 0.19), vec3(0.86, 0.97, 1.0), smoothstep(-0.06, 0.03, d.y));
	ALPHA = film * (0.07 + 0.57 * (1.0 - smoothstep(0.72, 1.0, r)));
}
"""
	pane.material_override = spray
	add_child(pane)
	blade.position = Vector3(0, 2.05, -1.02)
	add_child(blade)
	blade.add_child(Build.box(Vector3(0.48, 0.014, 0.016), steel, Vector3(0.24, 0, 0)))
	blade.add_child(Build.box(Vector3(0.76, 0.025, 0.015), steel, Vector3(0.56, 0, 0.012)))


func _wipe(delta: float) -> void:
	if wipers_on or wipe_phase > 0:
		wipe_phase += delta / 1.6
		if wipe_phase >= 1:
			wipe_phase = fmod(wipe_phase, 1.0) if wipers_on else 0.0
		blade.rotation.z = PI * 0.5 * (1.0 - cos(TAU * wipe_phase))
		if wipe_phase > 0 and wipe_phase < 0.5 and wetness > 0:
			spray.set_shader_parameter("unswept", wetness)
			spray.set_shader_parameter("cleared", blade.rotation.z)
			spray.set_shader_parameter("wet", 0.0)
		else:
			wetness = 0
			spray.set_shader_parameter("cleared", PI)
			spray.set_shader_parameter("wet", wetness)
	elif wetness < 1:
		wetness = minf(1, wetness + delta / 15.0)
		spray.set_shader_parameter("wet", wetness)


func _enter(p: PlayerRig) -> void:
	if driver != null or p.seat != null:
		return
	driver = p
	p.set_crane_cab(self, global_transform * Transform3D(Basis(Vector3.UP, -0.18), Vector3(0, 1.82, 0)))


## Out of the cab, beside its door. The load stays as it hangs.
func leave(p: PlayerRig) -> void:
	lever.rotation = Vector3.ZERO
	pressed = ""
	aimed = ""
	wipers_on = false
	driver = null
	p.set_crane_cab(null, global_transform * Transform3D(Basis(), Vector3(0, 0.08, 2.35)))


func drive(p: PlayerRig, _delta: float) -> void:
	if p.dev.just_pressed("interact"):
		leave(p)
		return
	aimed = _aim(p.cam)
	# Latch a button on press so looking back up never changes direction.
	if p.dev.just_pressed("throw"):
		pressed = aimed
	if not p.dev.held("throw"):
		pressed = ""
	if p.dev.just_pressed("flashlight") or (p.dev.just_pressed("throw") and pressed == "Wipe"):
		wipers_on = not wipers_on
	var state := "Free hook" if not rigged else "%s kg" % attached.get_meta("kg")
	var controls := "Stick travel / hoist" if p.dev.kind == InputDevice.Kind.PAD else "A/D Travel   W/S Hoist"
	var focus := pressed if pressed != "" else aimed
	if focus != "":
		controls = "[%s] %s" % [p.dev.glyph("throw"), focus]
	var text := "%s   %.1f m   %s   [%s] Brake\n[%s] Wiper %s   [%s] Horn   [%s] Exit" % [
		warning if warning != "" else state, lift, controls, p.dev.glyph("handbrake"),
		p.dev.glyph("flashlight"), "on" if wipers_on else "off", p.dev.glyph("horn"), p.dev.glyph("interact")]
	if text != p.prompt_text:
		p.prompt_text = text
		p.prompt_changed.emit(text)


func park_controls(device: InputDevice) -> void:
	# Only sustained actions survive switching. Never repeat exit, horn or wiper toggle.
	var brake := device.held("handbrake")
	device.park_keeping()
	device.kept.erase("interact")
	if pressed in ["Left", "Right", "Up", "Down", "Brake"]:
		device.kept["throw"] = true
	else:
		pressed = ""
	if brake:
		device.kept["handbrake"] = true


const SAVE_FIELDS := ["travel_speed", "wind_time", "wind", "swing", "swing_speed",
	"lift", "wipers_on", "wipe_phase", "wetness", "warning", "pressed"]


func checkpoint() -> Dictionary:
	var data := {"driver": driver.index if driver != null else -1,
		"attached": str(attached.name) if rigged else "",
		"trolley": trolley.position, "truck": truck.transform, "cargo": {}}
	for field in SAVE_FIELDS:
		data[field] = get(field)
	for body in cargo:
		data.cargo[str(body.name)] = body.transform
	return data


func restore_checkpoint(data: Dictionary, players: Array[PlayerRig]) -> void:
	driver = players[data.driver] if data.driver >= 0 else null
	attached = get_node(NodePath(data.attached)) if data.attached != "" else null
	for field in SAVE_FIELDS:
		set(field, data[field])
	if Plant.on("crane_drop_on_load"):
		lift = 0.0
	trolley.position = data.trolley
	truck.transform = data.truck
	for body in cargo:
		body.transform = data.cargo[str(body.name)]
	aimed = ""
	if driver == null or driver.dev.active:
		pressed = ""
	blade.rotation.z = 0
	spray.set_shader_parameter("cleared", PI)
	spray.set_shader_parameter("wet", wetness)
	_wipe(0)
	_update_lines()
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	var axis := Vector2.ZERO
	var brake := true
	var honk := false
	if driver != null:
		axis = driver.movement_input()
		match pressed:
			"Left": axis.x = -1
			"Right": axis.x = 1
			"Up": axis.y = 1
			"Down": axis.y = -1
		brake = driver.dev.held("handbrake") or pressed == "Brake"
		if not driver.dev.active and axis.x == 0:
			brake = true
		honk = driver.dev.held("horn") or pressed == "Horn"
	horn.target = 1.0 if honk else 0.0
	_wipe(delta)
	var active := [axis.x < 0, axis.x > 0, axis.y > 0, axis.y < 0, brake, wipers_on, honk]
	for i in buttons.size():
		var key := buttons[i]
		key.position.z = 0.003 if active[i] else 0.012
		key.material_override = yellow if active[i] or key.name == aimed else (red if key.name == "Brake" else blue)
	lever.rotation = Vector3(-axis.y * 0.55, 0, -axis.x * 0.45)
	wind_time += delta
	wind = 0.44 * sin(1.1 * wind_time) + 0.19 * sin(2.3 * wind_time)
	var old_speed := travel_speed
	var target := 0.0 if brake else axis.x * 1.6
	var accel := 8.0 if brake else (2.4 if target != 0 else 0.8)
	travel_speed = move_toward(travel_speed, target, accel * delta)
	var limits := Vector2(LEFT_END, TIP.x)
	if rigged:
		if attached == truck or lift == 0:
			var x := _centre(attached)
			# A swinging pallet may land beyond normal reach. Allow travel
			# back towards it without snapping the carriage on touchdown.
			limits.x = minf(trolley.position.x, maxf(LEFT_END, x - MAX_REACH))
			limits.y = maxf(trolley.position.x, minf(TIP.x, x + MAX_REACH))
		else:
			limits = _cargo_limits()
	var next := trolley.position.x + travel_speed * delta
	trolley.position.x = clampf(next, limits.x, limits.y)
	# Compare with the stops directly. Storing a float in Vector3 rounds it.
	if next < limits.x or next > limits.y or (Plant.on("crane_false_stop") and next != trolley.position.x):
		travel_speed = 0
	var issue := _lift_issue()
	var previous_lift := lift
	if axis.y <= 0 or issue == "":
		lift = clampf(lift + axis.y * SPEED * delta, 0, TRAVEL)
	if rigged and attached == truck:
		if transfer != null:
			var floor_height: float = transfer.lower_limit()
			# The trolley can arrest a descent, never hoist a grounded truck.
			if previous_lift >= floor_height or Plant.on("harbour_auto_lift"):
				lift = maxf(lift, floor_height)
			transfer.supported = floor_height == transfer.SEAT and lift == floor_height
			if transfer.supported:
				issue = "On trolley. Unclip sling"
			elif floor_height > transfer.SEAT and lift == floor_height:
				issue = "Trolley still moving under truck"
		truck.rotation.z = -asin(lift / 5.35)
	_settle(delta, travel_speed - old_speed)
	_update_lines()
	if issue != warning:
		warning = issue
		if warning != "" and driver != null:
			driver.say(warning, 1.4)


func _lift_issue() -> String:
	if not rigged:
		return ""
	if attached.get_meta("kg") > CAPACITY:
		return "Over %d kg" % CAPACITY
	if lift == 0 or attached == truck:
		var offset := trolley.position.x - _centre(attached)
		if absf(offset) > CENTRED:
			return "Move left to centre" if offset > 0 else "Move right to centre"
	return ""


func _centre(body: Node3D) -> float:
	return TIP.x if body == truck else body.position.x


func _cargo_limits() -> Vector2:
	# Loaded pallets cannot pass through each other or the truck, even at full hoist.
	var bounds := Vector2(LEFT_END, -1.8)
	for other in cargo:
		if other == attached:
			continue
		if other.position.x < attached.position.x:
			bounds.x = maxf(bounds.x, other.position.x + CLEARANCE)
		else:
			bounds.y = minf(bounds.y, other.position.x - CLEARANCE)
	return bounds


func _settle(delta: float, speed_change: float) -> void:
	if rigged and (attached == truck or lift == 0):
		# A grounded load takes up the sideways pull through its slings.
		swing = 0.75 * (_centre(attached) - trolley.position.x)
		swing_speed = 0
		if attached != truck:
			attached.rotation.z = 0
			attached.position.y = 0
		return
	# Small-angle pendulum. A sudden trolley stop leaves the load moving.
	var length := TIP.y - REST.y - lift
	var drag := 1.0 if not rigged else 600.0 / float(attached.get_meta("kg"))
	swing_speed -= speed_change
	swing_speed += (wind * drag - 9.81 * swing / length - 0.68 * swing_speed) * delta
	swing += swing_speed * delta
	if rigged:
		var bounds := _cargo_limits()
		var x := trolley.position.x + swing
		attached.position.x = clampf(x, bounds.x, bounds.y)
		if x < bounds.x or x > bounds.y:
			swing = attached.position.x - trolley.position.x
			swing_speed = 0
		attached.rotation.z = atan2(swing, length) * minf(lift * 3, 1)
		attached.position.y = lift + 0.7 * absf(sin(attached.rotation.z))


func _hoist() -> void:
	add_child(Build.solid_box(Vector3(0.74, 7.5, 0.8), yellow, Vector3(-1.7, 3.75, 0)))
	add_child(Build.box(Vector3(2.05, 0.52, 0.8), steel, Vector3(-1.13, 7.43, 0)))
	add_child(Build.box(Vector3(0.5, 0.52, 10.6), yellow, Vector3(TIP.x, TIP.y, -4)))
	add_child(Build.box(Vector3(8.6, 0.42, 0.46), yellow, Vector3(-4.15, 7.65, -9)))
	add_child(Build.solid_box(Vector3(0.42, 7.65, 0.46), yellow, Vector3(-8.7, 3.825, -9)))
	trolley.name = "Trolley"
	trolley.position = TIP
	add_child(trolley)
	trolley.add_child(Build.cyl(0.4, 0.56, steel, Vector3.ZERO, Vector3(90, 0, 0)))
	cable = Build.box(Vector3(0.05, 1, 0.05), steel)
	add_child(cable)
	hook.name = "Hook"
	add_child(hook)
	hook.add_child(Build.box(Vector3(0.34, 0.4, 0.32), yellow, Vector3(0, 0.24, 0)))
	hook.add_child(Build.cyl(0.1, 0.43, steel, Vector3(0, 0.24, 0), Vector3(90, 0, 0)))
	hook.add_child(Build.box(Vector3(0.22, 0.09, 0.12), red))
	ribbon = Build.box(Vector3(0.075, 1, 0.025), red)
	add_child(ribbon)
	for i in 2:
		var strap := Build.box(Vector3(0.07, 1, 0.07), red)
		add_child(strap)
		straps.append(strap)


func _line(mesh: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var span := b - a
	mesh.position = (a + b) * 0.5
	mesh.basis = Basis(Quaternion(Vector3.UP, span.normalized())) * Basis.from_scale(Vector3(1, span.length(), 1))


func _update_lines() -> void:
	hook.position = Vector3(trolley.position.x + swing, REST.y + lift, REST.z)
	_line(cable, hook.position, trolley.position)
	var end_knot := hook.position + Vector3(0, 0.44, 0.16)
	_line(ribbon, end_knot, end_knot + Vector3(wind, -0.19, 0.08).normalized() * 0.58)
	for i in straps.size():
		var end := hook.position + Vector3(0, -1.05, 0.12 * (2 * i - 1))
		if rigged:
			var eye: Node3D = attached.get_meta("eyes")[i]
			end = attached.transform * eye.position
		_line(straps[i], hook.position, end)


func _lifting_point(body: Node3D, point: Vector3) -> void:
	var label := "Attach rear sling" if body == truck else "Attach sling"
	var eye := Build.interact_area(Vector3(0.96, 1.48, 0.48), point, label, _toggle.bind(body), "SlingEye")
	eye.set_meta("prompt_fn", func(_p) -> String:
		if attached != body:
			return label
		return "Unclip sling" if warning == "" or (transfer != null and transfer.supported) else warning + "  /  Unclip sling")
	eye.set_meta("blocked_fn", _blocked.bind(body))
	eye.add_child(Build.box(Vector3(0.4, 0.23, 0.14), yellow))
	eye.add_child(Build.box(Vector3(0.19, 0.1, 0.16), steel))
	body.add_child(eye)
	if not body.has_meta("eyes"):
		body.set_meta("eyes", [])
	body.get_meta("eyes").append(eye)


func _blocked(body: Node3D) -> String:
	if rigged and attached != body:
		return "Unclip the other load first"
	if transfer != null and body == truck and transfer.supported:
		if rigged:
			return ""
		if transfer.guide > 0:
			return "Beyond hook reach"
		if absf(lift - transfer.SEAT) > 0.08:
			return "Bring hook to 1.1 m"
		if absf(hook.position.x - TIP.x) > MAX_REACH or absf(trolley.position.x - TIP.x) > MAX_REACH:
			return "Bring hook closer"
		return ""
	if lift != 0:
		return "Set the load down first" if rigged else "Lower the hook"
	if not rigged and (absf(trolley.position.x - _centre(body)) > MAX_REACH or absf(hook.position.x - _centre(body)) > MAX_REACH):
		return "Bring hook closer"
	return ""


func _toggle(p: PlayerRig, body: Node3D) -> void:
	if _blocked(body) != "":
		return
	attached = null if rigged else body
	if rigged:
		if body == truck and transfer != null and transfer.supported:
			lift = transfer.SEAT
		swing = 0.75 * (_centre(body) - trolley.position.x)
		swing_speed = 0
	_update_lines()
	p.say("Sling secured." if rigged else "Sling clear.", 1.8)


func _pallet(id: String, x: float, kg: int, paint: Material) -> void:
	var body := Node3D.new()
	body.name = id
	body.position = Vector3(x, 0, TIP.z)
	body.set_meta("kg", kg)
	add_child(body)
	cargo.append(body)
	body.add_child(Build.solid_box(Vector3(1.4, 0.18, 1.36), steel, Vector3(0, 0.09, 0)))
	body.add_child(Build.solid_box(Vector3(1.28, 0.84, 1.24), paint, Vector3(0, 0.6, 0)))
	for side in [-1, 1]:
		body.add_child(Build.box(Vector3(0.075, 1.03, 1.31), white, Vector3(side * 0.46, 0.53, 0)))
		body.add_child(Build.label3d("%s\n%d kg" % [id, kg], Vector3(0, 0.48, side * 0.64),
			Vector3(0, 90 - side * 90, 0), 0.18))
		_lifting_point(body, Vector3(0, 0.94, side * 0.69))


func _fish_truck() -> void:
	# Origin on the front axle. The rear tyre pair lies canted on the broken stub.
	var body := Node3D.new()
	body.name = "FishTruck"
	truck = body
	body.set_meta("kg", 2150) # supported rear weight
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
	for sign_z in [-1, 1]:
		body.add_child(Build.box(Vector3(4.49, 0.25, 0.03), blue, Vector3(-2.85, 0.76, sign_z * 1.11)))
		body.add_child(Build.label3d("COLD  •  FISH", Vector3(-2.85, 1.75, sign_z * 1.12),
			Vector3(0, 90 - sign_z * 90, 0), 0.44, Color("11638a")))
		body.add_child(Build.box(Vector3(0.19, 0.22, 0.36), red, Vector3(-5.35, 0.25, sign_z * 0.75)))
		_lifting_point(body, Vector3(-5.35, 0.38, sign_z * 1.08))
		for axle in [0, -4]:
			var centre := Vector3(axle, 0, sign_z * 0.95)
			var angle := Vector3(90, 0, 0)
			if axle != 0:
				angle.x += sign_z * 28
				centre.y = 0.02
			body.add_child(Build.solid_cyl(0.5, 0.34, steel, centre, angle))
			body.add_child(Build.cyl(0.24, 0.38, white, centre, angle))

