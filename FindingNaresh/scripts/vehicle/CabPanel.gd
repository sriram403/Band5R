extends Node3D
## Bessi's dashboard: the dials behind the wheel, the push buttons both seats can
## reach, the door handles and the cabin lamp. It only shows the van's state and
## moves its own parts; Camper decides what a press does.
## Everything is in the van body's frame. The seated eye is at y 1.98, z -1.80.

const WHITE := Color(0.93, 0.93, 0.91)
const BLACK := Color(0.045, 0.045, 0.05)
const GREY := Color(0.24, 0.24, 0.26)
const RED := Color(0.86, 0.10, 0.10)

const LOW_FUEL := 8.0        ## litres
const LOW_BATTERY := 0.2
const DEAD_BATTERY := 0.02
const PRESS_TIME := 0.22
const TRAVEL := 0.014        ## how far a button goes in
const SPEED_MAX := 100.0

var buttons: Array[Node3D] = []
var needles: Dictionary = {}          ## speed, fuel, temp -> Node3D

var _c: Camper
var _lamps: Dictionary = {}           ## name -> StandardMaterial3D
var _dial_text: Array[Label3D] = []
var _dial_mats: Array[StandardMaterial3D] = []
var _digits: Label3D
var _hover := ""
var _press_t: Dictionary = {}         ## button node's name -> seconds of the press left
var _cab_light: OmniLight3D
var _cab_bulb: StandardMaterial3D


func setup(c: Camper) -> void:
	_c = c
	name = "CabPanel"
	_build_binnacle()
	_build_console()
	_build_journal()
	for side: float in [-1.0, 1.0]:
		_build_door(side)
	_build_cab_lamp()


## Own copies, never ToonMat's shared ones: these change while the game runs.
func _mat(col: Color, glow := Color.WHITE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.9
	m.metallic_specular = 0.0
	m.emission_enabled = true
	m.emission = glow
	m.emission_energy_multiplier = 0.0
	return m


func _text(parent: Node3D, s: String, pos: Vector3, size: float, col := WHITE) -> Label3D:
	var l := Build.label3d(s, pos, Vector3.ZERO, size, col)
	l.outline_size = 0
	l.shaded = true
	parent.add_child(l)
	_dial_text.append(l)
	return l


func _build_binnacle() -> void:
	var b := Node3D.new()
	b.name = "Binnacle"
	b.position = Vector3(-0.62, 1.675, -2.47)
	b.rotation_degrees = Vector3(-24, 0, 0)     # square to the driver's eye
	add_child(b)
	var shell := ToonMat.make(GREY, 0.008)
	b.add_child(Build.box(Vector3(0.57, 0.175, 0.05), shell, Vector3(0.055, 0, -0.03), Vector3.ZERO, "Shell"))
	b.add_child(Build.box(Vector3(0.55, 0.165, 0.004), ToonMat.make(BLACK, 0.0), Vector3(0.055, 0, -0.003), Vector3.ZERO, "Plate"))
	b.add_child(Build.box(Vector3(0.58, 0.012, 0.085), shell, Vector3(0.055, 0.091, -0.012), Vector3.ZERO, "Hood"))

	var speedo := _dial(b, "speed", Vector3.ZERO, 0.080)
	for i in 11:
		var a := _speed_angle(i * 10.0)
		_tick(speedo, a, 0.080, 0.012 if i % 2 == 0 else 0.007, WHITE)
		if i % 2 == 0:
			_text(speedo, str(i * 10), _on_dial(a, 0.053, 0.006), 0.017)
	_digits = _text(speedo, "0", Vector3(0, -0.036, 0.006), 0.026)
	_dial_text.erase(_digits)      # lit by its own power, not by the backlight
	_text(speedo, "km/h", Vector3(0, -0.060, 0.006), 0.012)

	_small_dial(b, "fuel", Vector3(-0.152, 0.024, 0), "E", "F", "FUEL", true)
	_small_dial(b, "temp", Vector3(0.152, 0.024, 0), "C", "H", "TEMP", false)
	_small_dial(b, "coolant", Vector3(0.264, 0.024, 0), "E", "F", "COOLANT", true)

	_lamp(b, "fuel", "FUEL", Vector3(-0.180, -0.048, 0.002), RED)
	_lamp(b, "battery", "BATT", Vector3(-0.124, -0.048, 0.002), RED)
	_lamp(b, "hot", "HOT", Vector3(0.110, -0.048, 0.002), RED)
	_lamp(b, "handbrake", "P", Vector3(0.152, -0.048, 0.002), RED)
	_lamp(b, "headlights", "LIGHT", Vector3(0.196, -0.048, 0.002), WHITE)


func _dial(parent: Node3D, key: String, pos: Vector3, radius: float) -> Node3D:
	var d := Node3D.new()
	d.name = "Dial_" + key
	d.position = pos
	parent.add_child(d)
	d.add_child(Build.cyl(radius, 0.006, ToonMat.make(GREY, 0.0), Vector3.ZERO, Vector3(90, 0, 0), 32, "Rim"))
	d.add_child(Build.cyl(radius - 0.003, 0.006, ToonMat.make(BLACK, 0.0), Vector3(0, 0, 0.001), Vector3(90, 0, 0), 32, "Face"))
	var needle := Node3D.new()
	needle.name = "Needle"
	needle.position = Vector3(0, 0, 0.010)
	d.add_child(needle)
	var red := _mat(RED, RED)
	_dial_mats.append(red)
	needle.add_child(Build.box(Vector3(0.0045, radius * 0.86, 0.002), red, Vector3(0, radius * 0.36, 0), Vector3.ZERO, "Pin"))
	needle.add_child(Build.cyl(radius * 0.10, 0.005, ToonMat.make(GREY, 0.0), Vector3.ZERO, Vector3(90, 0, 0), 12, "Hub"))
	needles[key] = needle
	return d


func _small_dial(parent: Node3D, key: String, pos: Vector3, low: String, high: String, title: String, red_low: bool) -> void:
	var r := 0.052
	var d := _dial(parent, key, pos, r)
	for i in 5:
		var red_end := i == 0 if red_low else i == 4
		_tick(d, _part_angle(i * 0.25), r, 0.009, RED if red_end else WHITE)
	_text(d, low, _on_dial(_part_angle(0.0) + 26.0, 0.038, 0.006), 0.018)
	_text(d, high, _on_dial(_part_angle(1.0) - 26.0, 0.038, 0.006), 0.018)
	_text(d, title, Vector3(0, -0.026, 0.006), 0.012)


func _on_dial(deg: float, r: float, z: float) -> Vector3:
	var a := deg_to_rad(deg)
	return Vector3(-sin(a) * r, cos(a) * r, z)


func _tick(d: Node3D, deg: float, radius: float, length: float, col: Color) -> void:
	var m := _mat(col, col)
	_dial_mats.append(m)
	d.add_child(Build.box(Vector3(0.0025, length, 0.001), m, _on_dial(deg, radius - 0.005 - length * 0.5, 0.005), Vector3(0, 0, deg), "Tick"))


func _speed_angle(kmh: float) -> float:
	return remap(clampf(kmh, 0.0, SPEED_MAX), 0.0, SPEED_MAX, 130.0, -130.0)


func _part_angle(part: float) -> float:
	return remap(clampf(part, 0.0, 1.0), 0.0, 1.0, 60.0, -60.0)


func _lamp(parent: Node3D, key: String, tag: String, pos: Vector3, col: Color) -> void:
	var m := _mat(col.darkened(0.85), col)
	parent.add_child(Build.cyl(0.009, 0.006, m, pos, Vector3(90, 0, 0), 14, "Lamp_" + key))
	_lamps[key] = m
	_text(parent, tag, pos + Vector3(0, -0.020, 0.002), 0.013)


## The switch panel on the dash's rear edge, tipped up toward both seats, below
## the phone charger and the nav screen and clear of the steering wheel.
func _build_console() -> void:
	var p := Node3D.new()
	p.name = "Switches"
	p.position = Vector3(0, 1.41, -2.298)      # 3 cm further in sank the top of the buttons into the dash
	p.rotation_degrees = Vector3(-35, 0, 0)
	add_child(p)
	p.add_child(Build.box(Vector3(0.74, 0.23, 0.05), ToonMat.make(GREY, 0.008), Vector3(0, 0, -0.025), Vector3.ZERO, "Panel"))
	var row: Array = [
		["ignition", "START", "Start engine"], ["handbrake", "BRAKE", "Handbrake"],
		["headlights", "LIGHTS", "Headlights"], ["wipers", "WIPER", "Wipers"],
		["cab_light", "CABIN", "Cabin light"], ["nav", "NAV", "Nav screen"],
		["horn", "HORN", "Horn"]]
	for i in row.size():
		var id: String = row[i][0]
		_button(p, id, row[i][1], row[i][2], Vector3(-0.30 + i * 0.10, 0.055, 0), RED if id == "ignition" else BLACK)
	_button(p, "swap_seat", "SEATS", "Swap seats", Vector3(0, -0.055, 0), BLACK)
	_button(p, "hazard", "HAZARD", "Hazard lights", Vector3(-0.10, -0.055, 0), BLACK)
	_button(p, "radio", "RADIO", "Radio", Vector3(0.10, -0.055, 0), BLACK)
	_button(p, "demist", "HEATER", "Window heater", Vector3(0.20, -0.055, 0), BLACK)


func _button(parent: Node3D, id: String, tag: String, plain: String, pos: Vector3, col: Color) -> void:
	var b := _holder(parent, id, plain, pos)
	b.add_child(Build.box(Vector3(0.082, 0.082, 0.006), ToonMat.make(BLACK, 0.0), Vector3(0, 0, 0.002), Vector3.ZERO, "Surround"))
	var cap := _cap(b)
	var m := _mat(col)
	cap.add_child(Build.box(Vector3(0.070, 0.070, 0.022), m, Vector3(0, 0, 0.011), Vector3.ZERO, "Key"))
	b.set_meta("mat", m)
	_text(cap, tag, Vector3(0, -0.006, 0.0235), 0.019)
	var strip := _mat(Color(0.12, 0.12, 0.13))
	cap.add_child(Build.box(Vector3(0.034, 0.006, 0.002), strip, Vector3(0, 0.022, 0.0225), Vector3.ZERO, "Light"))
	b.set_meta("strip", strip)


func _holder(parent: Node3D, id: String, plain: String, pos: Vector3) -> Node3D:
	var b := Node3D.new()
	b.name = "Btn_" + id
	b.position = pos
	b.set_meta("cab_id", id)
	b.set_meta("cab_label", plain)
	parent.add_child(b)
	buttons.append(b)
	return b


func _cap(b: Node3D) -> Node3D:
	var cap := Node3D.new()
	cap.name = "Cap"
	b.add_child(cap)
	b.set_meta("cap", cap)
	return cap


## Lying on the passenger's end of the dash, clear of the nav screen's aside spot.
func _build_journal() -> void:
	var b := _holder(self, "journal", "Open the journal", Vector3(0.86, 1.60, -2.50))
	b.rotation_degrees = Vector3(-90, 8, 0)      # local +Z is up, out of the cover
	var cap := _cap(b)
	var m := _mat(BLACK)
	b.set_meta("mat", m)
	cap.add_child(Build.box(Vector3(0.150, 0.190, 0.018), ToonMat.make(WHITE, 0.004), Vector3(0.003, 0, 0.012), Vector3.ZERO, "Pages"))
	cap.add_child(Build.box(Vector3(0.160, 0.200, 0.006), m, Vector3(0, 0, 0.024), Vector3.ZERO, "Cover"))
	_text(cap, "JOURNAL", Vector3(0, 0.03, 0.0285), 0.028)


func _build_door(side: float) -> void:
	var b := _holder(self, "get_out", "Get out", Vector3(side * 1.02, 1.35, -1.90))
	b.name = "Btn_get_out_L" if side < 0.0 else "Btn_get_out_R"
	b.set_meta("door_role", "driver" if side < 0.0 else "passenger")     # each their own door
	b.rotation_degrees = Vector3(0, -side * 90.0, 0)      # local +Z into the cab
	b.add_child(Build.box(Vector3(0.22, 0.13, 0.012), ToonMat.make(GREY, 0.006), Vector3.ZERO, Vector3.ZERO, "Plate"))
	var cap := _cap(b)
	var m := _mat(WHITE.darkened(0.25))
	b.set_meta("mat", m)
	cap.add_child(Build.box(Vector3(0.16, 0.032, 0.018), m, Vector3(0, -0.02, 0.036), Vector3.ZERO, "Lever"))
	cap.add_child(Build.box(Vector3(0.028, 0.032, 0.03), m, Vector3(-0.066, -0.02, 0.018), Vector3.ZERO, "Pivot"))
	_text(b, "DOOR", Vector3(0, 0.032, 0.008), 0.034)


func _build_cab_lamp() -> void:
	var l := Node3D.new()
	l.name = "CabLamp"
	l.position = Vector3(0, 2.53, -1.60)
	add_child(l)
	l.add_child(Build.box(Vector3(0.24, 0.025, 0.13), ToonMat.make(GREY, 0.006), Vector3.ZERO, Vector3.ZERO, "Base"))
	_cab_bulb = _mat(Color(0.34, 0.34, 0.33), Color(1.0, 0.95, 0.86))
	l.add_child(Build.box(Vector3(0.19, 0.022, 0.09), _cab_bulb, Vector3(0, -0.022, 0), Vector3.ZERO, "Bulb"))
	_cab_light = OmniLight3D.new()
	_cab_light.name = "CabLight"
	_cab_light.position = Vector3(0, -0.10, 0)
	_cab_light.light_color = Color(1.0, 0.95, 0.86)
	_cab_light.light_energy = 0.9
	_cab_light.omni_range = 3.5
	_cab_light.omni_attenuation = 1.4
	_cab_light.shadow_enabled = false
	_cab_light.visible = false
	l.add_child(_cab_light)


func tick(delta: float, speed_kmh: float) -> void:
	if _c == null:
		return
	var charged := _c.battery > DEAD_BATTERY
	var power := charged or _c.engine_on
	_turn("speed", _speed_angle(absf(speed_kmh)), delta)
	_turn("fuel", _part_angle(_c.fuel / Camper.FUEL_CAPACITY), delta)
	var heat := (_c.temp - Camper.TEMP_AMBIENT) / (Camper.TEMP_MAX - Camper.TEMP_AMBIENT)
	_turn("temp", 40.0 if Plant.on("needle_stuck") else _part_angle(heat), delta)
	_turn("coolant", _part_angle(_c.coolant), delta)
	var shown := str(roundi(absf(speed_kmh))) if power else ""
	if _digits.text != shown:
		_digits.text = shown
	_digits.shaded = false

	_glow(_lamps["fuel"], power and _c.fuel < LOW_FUEL, 1.6)
	_glow(_lamps["hot"], power and _c.temp >= Camper.TEMP_WARN, 1.6)
	_glow(_lamps["battery"], power and _c.battery < LOW_BATTERY, 1.6)
	_glow(_lamps["handbrake"], power and _c.parking_brake, 1.6)
	_glow(_lamps["headlights"], charged and _c.headlights_on, 1.2)

	var back := _c.headlights_on and charged
	for l in _dial_text:
		if l.shaded == back:
			l.shaded = not back
	for m in _dial_mats:
		_glow(m, back, 0.7)

	var lamp_on: bool = _c.cab_light_on and charged
	if _cab_light.visible != lamp_on:
		_cab_light.visible = lamp_on
	_glow(_cab_bulb, lamp_on, 1.8)

	for b in buttons:
		var id: String = b.get_meta("cab_id")
		var on := _is_on(id)
		var left: float = _press_t.get(b.name, 0.0)
		var depth := TRAVEL * 0.5 if on else 0.0
		if left > 0.0:
			depth = maxf(depth, TRAVEL * sin(PI * left / PRESS_TIME))
		var cap: Node3D = b.get_meta("cap")
		cap.position.z = -depth
		var key: StandardMaterial3D = b.get_meta("mat")
		_glow(key, _at_door(b) if b.has_meta("door_role") else id == _hover, 0.22)
		if b.has_meta("strip"):
			var strip: StandardMaterial3D = b.get_meta("strip")
			_glow(strip, on and power, 1.3)
	for nm: StringName in _press_t.keys():
		_press_t[nm] = maxf(0.0, float(_press_t[nm]) - delta)


## Whoever sits at this door is looking at its handle.
func _at_door(b: Node3D) -> bool:
	var who: PlayerRig = _c.driver if String(b.get_meta("door_role")) == "driver" else _c.passenger
	return who != null and who.cab_hover == "get_out"


func _turn(key: String, deg: float, delta: float) -> void:
	var n: Node3D = needles[key]
	n.rotation_degrees.z = lerpf(n.rotation_degrees.z, deg, 1.0 - exp(-14.0 * delta))


func _glow(m: StandardMaterial3D, on: bool, energy: float) -> void:
	var want := energy if on else 0.0
	if m.emission_energy_multiplier != want:
		m.emission_energy_multiplier = want


func _nav_aside() -> bool:
	return _c.nav_aside


## The van's real state, never a memory of what was pressed.
func _is_on(id: String) -> bool:
	match id:
		"ignition": return _c.engine_on
		"handbrake": return _c.parking_brake
		"headlights": return _c.headlights_on
		"wipers": return _c.wiper_mode == 1
		"cab_light": return _c.cab_light_on
		"nav": return _nav_aside()
		"hazard": return _c.indicator == 3
		"gear_mode": return not _c.gearbox.manual
		"radio": return _c.toys != null and _c.toys.station > 0
		"demist": return _c.toys != null and _c.toys.demist
	return false


func press(id: String) -> void:
	for b in buttons:
		if b.get_meta("cab_id") == id and (not b.has_meta("door_role") or _at_door(b)):
			_press_t[b.name] = PRESS_TIME
			Sfx.play3d("click", b.global_position, -10.0)
			return


func hover(id: String) -> void:
	_hover = id


## What a press will do now; the wipers name the setting they are on.
func label_for(id: String) -> String:
	var toy := _c.toys.label(id) if _c.toys != null else ""
	if toy != "":
		return toy
	match id:
		"ignition": return "Stop engine" if _c.engine_on else "Start engine"
		"handbrake": return "Release handbrake" if _c.parking_brake else "Pull handbrake"
		"headlights": return "Headlights off" if _c.headlights_on else "Headlights on"
		"wipers": return "Wipers: " + ["auto", "on", "off"][clampi(_c.wiper_mode, 0, 2)]
		"cab_light": return "Cabin light off" if _c.cab_light_on else "Cabin light on"
		"nav": return "Nav screen to the driver" if _c.nav_aside else "Nav screen to the passenger"
		"blink_l", "blink_r", "hazard": return _c.blinkers.label(id)
		"gear", "gear_mode": return _c.gearbox.label(id)
	for b in buttons:
		if b.get_meta("cab_id") == id:
			return String(b.get_meta("cab_label"))
	return ""
