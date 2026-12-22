class_name CallHome
extends RadioMast

## #16 "Call Home", the finale's mast (design/PUZZLE_CHANGES.md section 16).
## One climbs, one works the hill, Naresh holds the radio's talk button.
##  dish 1 (tunnel): a torn cable holds it short; unhook it at the top, or
##         rock the dish back and forth until it tears (loud).
##  dish 2 (home): gusts push it off; bring it round in a lull and drop the pin
##         at the top. Left on target through a lull it catches by itself.
##  dish 3 (far tower): hidden in cloud, shown by lightning or a flare; only
##         holds at full power.
## Power: quiet and slow, or loud and fast (they come). Lightning warns: cage
## for the climber, earth switch for the dishes. Pinned dishes stay pinned.
## Online and --legacy-mast keep RadioMast as it was.

const Seats := preload("res://scripts/world/MastSeats.gd")
const HALF := 3.5                      ## m, half the deck
const QUIET_DEG := 5.0
const FULL_DEG := 12.0
const START_ERR := [75.0, -62.0, 95.0]   ## deg each dish starts off its target
const CABLE := Vector2(28.0, 120.0)    ## the cable lets dish 1 turn only this far off its target
const TEARS := 6                       ## times the cable is snatched before it tears
const GUST_S := 7.0
const LULL_S := 6.0
const WIND_DEG := 9.0
const LOUD := 200.0                   ## (they wait ~170 m off, down the hill)
const QUIET := 12.0
const WARN_S := 5.0
const WARN_SOLO := 10.0
const GRACE := 20.0                    ## s after a load with no strike
const DEMO_AFTER := 14.0
const NEXT_AFTER := 20.0
const SHOWN_S := 6.0
const LINES := {
	"first": [["cue", "Is anyone there?"], ["naresh", "Is anyone there?"], ["static", ""]],
	"home": [["mother", "Naresh?"], ["cue", "Tell her you're all right"], ["naresh", "You're all right."],
		["mother", "I know I am. Where are you?"], ["static", ""]],
	"last": [["cue", "Say we're bringing you home"], ["naresh", "We're bringing you home."], ["mother", "I am home."],
		["naresh", "I'm coming home, Amma."], ["mother", "I'll watch the road."]],
}

var wheels_left: Array[Workable] = []
var hook: Workable
var pin: Workable
var radio: Workable
var lever_area: Area3D
var earth_area: Area3D
var ladder: Ladder
var seats: Node3D
var cage_at := Vector3.ZERO            ## local to the foot
var full_power := false
var earthed := false
var coughing := false
var coughed := false
var cable_free := false
var snatches := 0
var wind_t := GUST_S                   ## starts in a lull
var warn := -1.0                       ## s left of the warning (-1 none)
var wait_strike := DEMO_AFTER
var struck := [false, false, false]    ## one strike at most per dish
var strikes := 0
var last_blown := false                ## tests: the last strike caught the climber
var grace := 0.0
var shown := 0.0                       ## s the far tower stays lit
var pending: Array = []                ## call parts waiting
var call_part := ""
var call_i := 0
var call_t := 0.0
var talking := 0.0                     ## s they still drift off
var said := []                         ## tests: every line of the call
var climb_h := -1.0                    ## Naresh on the ladder (-1 not)
var _climbed := -1.0
var _far_t := 9.0
var _cough_t := 0.0
var _last_dir := 0
var _gen: Node3D
var _lever: Node3D
var _earth: Node3D
var _cable: Node3D
var _gate: Array[Node] = []
var _cloud: StandardMaterial3D
var _cloud_root: Node3D
var _bolt: DirectionalLight3D
var _bolt_mesh: Node3D
var _rain: GPUParticles3D
var _wind: NoiseLoop
var _patter: NoiseLoop
var _steel: NoiseLoop
var _mother: AudioStreamPlayer3D
var _socks: Array[Node3D] = []
var _flares := 0
var _guard := 0.0
var _open := 0.0
var _away := 0.0
var _said_radio := false
var _screen_off: MeshInstance3D


static func call_home() -> bool:
	return NetCoop.wanted() == "" and not OS.get_cmdline_user_args().has("--legacy-mast")


func setup(b) -> void:
	super(b)
	add_to_group("call_home")
	_gen = b.world.get_node("Generator")
	_gen.set_meta("on_headbutt", func(_p): _clear_cough())
	_gen.set_meta("tag_name", "the generator")
	_boards(b)
	_weather(b)
	for w: Workable in [cord, choke, radio, hook, pin] + cranks + wheels_left:
		_one_hand(w, func(p, dt, _first): w.work_by(p, dt))
	_one_hand(lever_area, func(_p, _dt, first): if first: set_power(not full_power))
	_one_hand(earth_area, func(_p, _dt, first): if first: set_earth(not earthed))
	for k in 3:
		b.poi["dish_%d" % (k + 1)] = dishes[k].position
	b.poi["mast_cage"] = foot + cage_at


## Worked with the flare gun in your other hand (E would drop it instead).
func _one_hand(n: Node, use: Callable) -> void:
	n.set_meta("held_prompt_fn", func(p, item: Carryable) -> String:
		if item.two_handed:
			return ""
		if n.has_meta("prompt_fn"):
			return (n.get_meta("prompt_fn") as Callable).call(p)
		return "Hold to %s the %s" % [n.verb, n.label])
	n.set_meta("held_action", func(p, _item, dt: float, first: bool): use.call(p, dt, first))


# --- building it ------------------------------------------------------------------------

func _rail(b, body: Node3D, size: Vector3, at: Vector3) -> Array[Node]:
	var steel := ToonMat.make(Color(0.45, 0.47, 0.50))
	var out: Array[Node] = []
	for y in [0.5, 1.0]:
		var m := Build.box(Vector3(maxf(size.x, 0.07), 0.07, maxf(size.z, 0.07)), steel, at + Vector3(0, y, 0), Vector3.ZERO, "Rail")
		body.add_child(m)
		out.append(m)
	for s in [-0.5, 0.5]:
		var post := Build.box(Vector3(0.08, 1.05, 0.08), steel, at + Vector3(size.x * s, 0.52, size.z * s), Vector3.ZERO, "Post")
		body.add_child(post)
		out.append(post)
	var cs: CollisionShape3D = b._box_shape(Vector3(maxf(size.x, 0.1), 1.1, maxf(size.z, 0.1)), Transform3D(Basis(), at + Vector3(0, 0.55, 0)))
	body.add_child(cs)
	out.append(cs)
	return out


func _platform(b) -> void:
	var steel := ToonMat.make(Color(0.45, 0.47, 0.50))
	var body := StaticBody3D.new()
	body.name = "MastPlatform"
	body.position = foot
	b.world.add_child(body)
	var deck := Vector3(HALF * 2.0, 0.2, HALF * 2.0)
	body.add_child(Build.box(deck, steel, Vector3(0, PLAT_Y - 0.1, 0), Vector3.ZERO, "Deck"))
	body.add_child(b._box_shape(deck, Transform3D(Basis(), Vector3(0, PLAT_Y - 0.1, 0))))
	for a in 4:       # struts down to the mast
		var d := Vector3(1, 0, 1).rotated(Vector3.UP, a * PI * 0.5).normalized()
		var strut := Build.box(Vector3(0.12, 0.12, 5.0), steel, Vector3.ZERO, Vector3.ZERO, "Strut")
		strut.transform = Transform3D(Basis.looking_at(d * 4.0 + Vector3.UP * 3.0, Vector3.UP), Vector3(0, PLAT_Y - 1.75, 0) + d * 2.4)
		body.add_child(strut)
	var y := PLAT_Y
	_rail(b, body, Vector3(HALF * 2.0, 0, 0), Vector3(0, y, -HALF))
	_rail(b, body, Vector3(0, 0, HALF * 2.0), Vector3(HALF, y, 0))
	# west: the stretch by the seats comes off once the storm has gone
	_rail(b, body, Vector3(0, 0, 1.0), Vector3(-HALF, y, -3.0))
	_gate = _rail(b, body, Vector3(0, 0, 3.0), Vector3(-HALF, y, -1.0))
	_rail(b, body, Vector3(0, 0, 3.0), Vector3(-HALF, y, 2.0))
	# south, the ladder comes up in the gap
	_rail(b, body, Vector3(HALF - 0.6, 0, 0), Vector3(-(HALF + 0.6) * 0.5, y, HALF))
	_rail(b, body, Vector3(HALF - 0.6, 0, 0), Vector3((HALF + 0.6) * 0.5, y, HALF))
	var root := Node3D.new()
	root.name = "MastLadderRoot"
	root.position = foot
	b.world.add_child(root)
	ladder = Ladder.make(root, Vector3(0, 0, HALF + 0.42), PLAT_Y + 0.05, Vector3(0, 0, -1), Vector3(0, PLAT_Y + 0.1, 2.5), "MastLadder")
	b.poi["mast_platform"] = foot + Vector3(0, PLAT_Y + 0.1, 1.8)
	# the wire cage: roof and three sides of wire, open towards the middle
	cage_at = Vector3(2.35, PLAT_Y, -2.35)
	var copper := ToonMat.make(Color(0.72, 0.42, 0.22))
	var c := StaticBody3D.new()
	c.name = "LightningCage"
	c.position = cage_at
	c.set_meta("tag_name", "the wire cage")
	body.add_child(c)
	var w := 0.95
	for k in 7:
		var o := lerpf(-w, w, k / 6.0)
		c.add_child(Build.box(Vector3(0.035, 2.3, 0.035), copper, Vector3(o, 1.15, -w)))
		c.add_child(Build.box(Vector3(0.035, 2.3, 0.035), copper, Vector3(w, 1.15, o)))
		c.add_child(Build.box(Vector3(0.035, 0.035, w * 2.0), copper, Vector3(o, 2.3, 0)))
		c.add_child(Build.box(Vector3(w * 2.0, 0.035, 0.035), copper, Vector3(0, 2.3, o)))
	for h in [0.75, 1.5]:
		c.add_child(Build.box(Vector3(w * 2.0, 0.035, 0.035), copper, Vector3(0, h, -w)))
		c.add_child(Build.box(Vector3(0.035, 0.035, w * 2.0), copper, Vector3(w, h, 0)))
	c.add_child(Build.box(Vector3(0.08, 2.3, 0.08), copper, Vector3(-w, 1.15, w)))
	c.add_child(b._box_shape(Vector3(w * 2.0, 2.3, 0.06), Transform3D(Basis(), Vector3(0, 1.15, -w))))
	c.add_child(b._box_shape(Vector3(0.06, 2.3, w * 2.0), Transform3D(Basis(), Vector3(w, 1.15, 0))))
	c.add_child(Build.label3d("STAND IN HERE\nWHEN THE STEEL SINGS", Vector3(-0.1, 1.95, -w + 0.04), Vector3.ZERO, 0.1, Color(1, 0.95, 0.8)))
	seats = Seats.new()
	seats.name = "MastSeats"
	seats.mast = self
	seats.transform = Transform3D(Basis(Vector3.UP, PI * 0.5), foot + Vector3(-HALF, PLAT_Y - 0.55, -1.0))
	b.world.add_child(seats)


func _targets(b) -> void:
	super(b)
	# the far tower stands in cloud: only light inside the cloud shows it
	_cloud_root = Node3D.new()
	_cloud_root.name = "FarCloud"
	b.world.add_child(_cloud_root)
	_cloud = StandardMaterial3D.new()
	_cloud.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cloud.disable_fog = true
	_cloud.albedo_color = Color(0.20, 0.22, 0.27, 1.0)
	var at := targets[2]
	var to := (foot - at)
	to.y = 0.0
	to = to.normalized()
	var side := to.cross(Vector3.UP)
	var rng := RandomNumberGenerator.new()
	rng.seed = 61
	for k in 15:
		var size := Vector3(rng.randf_range(62, 105), rng.randf_range(16, 30), 30)
		var x := (k - 7) * 27.0 + rng.randf_range(-12, 12)
		var s := Build.sphere(1.0, _cloud, at + to * (170.0 + 5.0 * k) + side * x + Vector3.UP * (float(k * 7 % 4) * 17.0 - 12.0), size, "Cloud")
		s.set_meta("size", size)
		s.set_meta("slide", side * (1.0 if x >= 0.0 else -1.0) * maxf(0.0, 150.0 - absf(x)))
		s.set_meta("at", s.position)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_cloud_root.add_child(s)


func _dish_spot(k: int) -> Vector3:
	var o := HALF + 0.85
	if Plant.on("mast_dish_low"):
		return Vector3(0, DISH_Y[k], 0)
	match k:
		0: return Vector3(o, PLAT_Y + 1.5, 1.2) if targets[0].x > foot.x else Vector3(-1.2, PLAT_Y + 1.5, -o)
		1: return Vector3(-o, PLAT_Y + 1.5, 2.4)
	return Vector3(2.4, PLAT_Y + 1.5, o)


func _bearing(k: int) -> float:
	var t := targets[k] - (foot + _dish_spot(k))
	return atan2(-t.x, -t.z)


func _dishes(b) -> void:
	var white := ToonMat.make(Color(0.88, 0.88, 0.86))
	var grey := ToonMat.make(Color(0.4, 0.4, 0.42))
	for k in 3:
		var spot := _dish_spot(k)
		var inward := Vector3(-signf(spot.x), 0, 0) if absf(spot.x) > HALF else Vector3(0, 0, -signf(spot.z))
		var arm := Build.box(Vector3(0.14, 0.14, 1.0), grey, Vector3.ZERO, Vector3.ZERO, "DishArm")
		arm.transform = Transform3D(Basis.looking_at(inward), foot + spot + inward * 0.4 + Vector3.DOWN * 1.55)
		b.world.add_child(arm)
		b.world.add_child(Build.cyl(0.09, 1.6, grey, foot + spot + Vector3.DOWN * 0.8, Vector3.ZERO, 10, "DishPost"))
		var piv := Node3D.new()
		piv.name = "Dish%d" % (k + 1)
		piv.position = foot + spot
		b.world.add_child(piv)
		piv.add_child(Build.box(Vector3(0.14, 0.14, 0.4), grey, Vector3(0, 0, -0.15), Vector3.ZERO, "Arm"))
		piv.add_child(Build.cyl(0.7, 0.14, white, Vector3(0, 0, -0.4), Vector3(90, 0, 0), 20, "Dish"))
		piv.add_child(Build.box(Vector3(0.06, 0.06, 0.6), grey, Vector3(0, 0, -0.75), Vector3.ZERO, "Feed"))
		piv.add_child(Build.label3d(str(k + 1), Vector3(0, 0, -0.32), Vector3.ZERO, 0.5, Color(0.15, 0.15, 0.15)))
		yaw[k] = _bearing(k) + deg_to_rad(START_ERR[k])
		piv.rotation.y = yaw[k]
		dishes.append(piv)
		if k == 2:
			continue
		var reach := _handle(b, "CableHook" if k == 0 else "DishPin", "torn cable" if k == 0 else "dish 2 pin",
			"unhook" if k == 0 else "drop", foot + Vector3(spot.x, PLAT_Y + 1.05, spot.z) + inward * 1.05, 1.6 if k == 0 else 0.7, 0.4)
		reach.basis = Basis.looking_at(-inward)
		reach.stand = Vector3(0, -1.05, 0.9)
		for c in reach.get_children():
			if c is CollisionShape3D:
				((c as CollisionShape3D).shape as BoxShape3D).size = Vector3(0.7, 0.6, 0.4)
		if k == 0:
			hook = reach
		else:
			pin = reach
			var lbl := Build.label3d("PIN", Vector3(0, 0.22, 0.06), Vector3.ZERO, 0.14, Color(1, 0.95, 0.8))
			reach.add_child(lbl)
	# the cable: from the hook to the rim of dish 1
	_cable = Node3D.new()
	_cable.name = "TornCable"
	b.world.add_child(_cable)
	_cable.add_child(Build.box(Vector3(0.06, 0.06, 1.0), ToonMat.make(Color(0.12, 0.12, 0.13)), Vector3(0, 0, -0.5)))
	# a red streamer by each dish shows the wind
	for x in [-HALF, HALF]:
		var sock := Node3D.new()
		sock.position = foot + Vector3(x, PLAT_Y + 1.15, HALF)
		b.world.add_child(sock)
		sock.add_child(Build.box(Vector3(0.02, 0.16, 1.1), ToonMat.make(Color(0.85, 0.15, 0.12)), Vector3(0, 0, -0.55)))
		_socks.append(sock)
	var low := Node3D.new()
	low.position = Vector3(foot.x - 4.6, b._h(foot.x - 4.6, foot.z + 1.2) + 2.6, foot.z + 1.2)
	b.world.add_child(low)
	b.world.add_child(Build.cyl(0.04, 2.7, grey, low.position + Vector3.DOWN * 1.3, Vector3.ZERO, 8, "SockPole"))
	low.add_child(Build.box(Vector3(0.03, 0.24, 1.4), ToonMat.make(Color(0.85, 0.15, 0.12)), Vector3(0, 0, -0.7)))
	_socks.append(low)


func _screen(b) -> void:
	super(b)
	var gold := ToonMat.make(Color(0.9, 0.7, 0.2))
	for k in 3:
		var right := cranks[k]
		var mid := right.position
		right.position += Vector3(0.27, 0, 0)
		right.label = "dish %d to the right" % (k + 1)
		right.set_meta("tag_name", "dish %d, right" % (k + 1))
		var wheel := right.get_node("Wheel") as Node3D
		wheel.position.x = -0.27
		wheel.scale = Vector3(1.35, 1.35, 1.0)
		for c in right.get_children():
			if c is CollisionShape3D:
				((c as CollisionShape3D).shape as BoxShape3D).size = Vector3(0.5, 0.6, 0.5)
		right.add_child(Build.label3d(">", Vector3(0.12, -0.34, 0.02), Vector3.ZERO, 0.24, Color.WHITE))
		var left := Workable.new()
		left.name = "DishCrankLeft%d" % (k + 1)
		left.kind = "hold"
		left.label = "dish %d to the left" % (k + 1)
		left.verb = "turn"
		left.work_s = 0.3
		left.close_s = 0.3
		left.stand = Vector3(0, -1.15, 0.9)
		left.position = mid - Vector3(0.27, 0, 0)
		left.set_meta("tag_name", "dish %d, left" % (k + 1))
		left.add_child(b._box_shape(Vector3(0.5, 0.6, 0.5), Transform3D.IDENTITY))
		left.add_child(Build.box(Vector3(0.05, 0.05, 0.22), gold, Vector3(-0.02, 0, 0.11)))
		left.add_child(Build.label3d("<", Vector3(-0.12, -0.34, 0.02), Vector3.ZERO, 0.24, Color.WHITE))
		for w: Workable in [left, right]:
			var way := "left" if w == left else "right"
			w.set_meta("prompt_fn", func(_p): return "Hold to turn dish %d %s" % [k + 1, way])
		b.world.add_child(left)
		wheels_left.append(left)
		b.world.add_child(Build.label3d("DISH %d" % (k + 1), mid + Vector3(0, -0.46, -0.03), Vector3.ZERO, 0.11, Color(1, 0.95, 0.8)))


func _creatures(b) -> void:
	super(b)
	for cr in creatures:
		var at := cr.position
		cr.patrol = PackedVector3Array([at, at + Vector3(9, 0, 5), at + Vector3(2, 0, -9)])
		cr.director = _drift.bind(cr)


func _toggle(b, nm: String, at: Vector3, title: String, cb: Callable, prompt: Callable, color: Color) -> Array:
	var steel := ToonMat.make(Color(0.3, 0.32, 0.34))
	var body := Build.solid_box(Vector3(0.7, 1.5, 0.25), steel, at + Vector3(0, 0.75, 0), Vector3.ZERO, nm)
	b.world.add_child(body)
	body.add_child(Build.label3d(title, Vector3(0, 0.6, 0.14), Vector3.ZERO, 0.1, Color(1, 0.95, 0.8)))
	var area := Build.interact_area(Vector3(0.7, 0.9, 0.4), Vector3(0, 0.25, 0.2), title, cb, "Switch")
	area.set_meta("prompt_fn", prompt)
	area.set_meta("tag_name", nm)
	body.add_child(area)
	var arm := Node3D.new()
	arm.position = Vector3(0, 0.1, 0.16)
	body.add_child(arm)
	arm.add_child(Build.box(Vector3(0.07, 0.42, 0.07), ToonMat.make(color), Vector3(0, 0.2, 0.02)))
	arm.add_child(Build.sphere(0.075, ToonMat.make(color), Vector3(0, 0.42, 0.02)))
	return [area, arm]


func _ground(b, x: float, z: float) -> Vector3:
	return Vector3(foot.x + x, b._h(foot.x + x, foot.z + z), foot.z + z)


func _boards(b) -> void:
	var a := _toggle(b, "the power lever", _ground(b, 5.9, 2.4), "LOUD", func(_p): set_power(not full_power),
		func(_p): return "Pull the power down (quiet, slow)" if full_power else "Push the power up (loud, fast)", Color(0.9, 0.7, 0.2))
	lever_area = a[0]
	_lever = a[1]
	lever_area.get_parent().add_child(Build.label3d("QUIET", Vector3(0, -0.45, 0.14), Vector3.ZERO, 0.1, Color(1, 0.95, 0.8)))
	var e := _toggle(b, "the earth switch", _ground(b, 7.0, 2.4), "EARTH\nLIGHTNING", func(_p): set_earth(not earthed),
		func(_p): return "Throw the earth switch back (power on)" if earthed else "Throw the earth switch (lightning goes to ground)", Color(0.85, 0.15, 0.12))
	earth_area = e[0]
	_earth = e[1]
	b.poi["mast_power"] = lever_area.get_parent().position + lever_area.position
	b.poi["mast_earth"] = earth_area.get_parent().position + earth_area.position
	# the radio, on its own little table
	var at := _ground(b, -6.0, 3.4)
	var wood := ToonMat.make(Color("8a5a38"))
	b.world.add_child(Build.solid_box(Vector3(1.1, 0.9, 0.6), wood, at + Vector3(0, 0.45, 0), Vector3.ZERO, "RadioTable"))
	radio = _handle(b, "CallRadio", "talk button", "press", at + Vector3(0, 1.15, 0.05), 0.4, 0.3)
	radio.stand = Vector3(0, -1.15, 1.0)
	radio.add_to_group("call_radio")
	radio.set_meta("tag_name", "the radio")
	radio.add_child(Build.box(Vector3(0.8, 0.45, 0.32), ToonMat.make(Color(0.25, 0.30, 0.28)), Vector3(0, 0, -0.18)))
	radio.add_child(Build.cyl(0.13, 0.04, ToonMat.make(Color(0.1, 0.1, 0.1)), Vector3(-0.22, 0, 0), Vector3(90, 0, 0), 14, "Speaker"))
	radio.add_child(Build.cyl(0.012, 1.3, ToonMat.make(Color(0.7, 0.7, 0.72)), Vector3(0.35, 0.8, -0.2), Vector3.ZERO, 6, "Aerial"))
	radio.add_child(Build.label3d("RADIO", Vector3(0.18, 0.15, -0.01), Vector3.ZERO, 0.09, Color(1, 0.95, 0.8)))
	radio.set_meta("prompt_fn", func(_p): return "Press the talk button (it's Naresh's call: hold V to ask him)")
	b.poi["mast_radio"] = radio.position
	_mother = AudioStreamPlayer3D.new()
	_mother.unit_size = 14.0
	_mother.max_distance = 90.0
	radio.add_child(_mother)


func _weather(b) -> void:
	_rain = GPUParticles3D.new()
	_rain.name = "HillRain"
	_rain.amount = 1400
	_rain.lifetime = 1.5
	_rain.position = foot + Vector3(0, 30, 0)
	_rain.visibility_aabb = AABB(Vector3(-32, -36, -32), Vector3(64, 42, 64))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(24, 1, 24)
	pm.direction = Vector3(-0.2, -1, 0.05)
	pm.spread = 1.0
	pm.initial_velocity_min = 20.0
	pm.initial_velocity_max = 25.0
	pm.gravity = Vector3.ZERO
	_rain.process_material = pm
	var drop := BoxMesh.new()
	drop.size = Vector3(0.014, 0.6, 0.014)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.72, 0.76, 0.84, 0.34)
	drop.material = mat
	_rain.draw_pass_1 = drop
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rain.emitting = false
	b.world.add_child(_rain)
	_bolt = DirectionalLight3D.new()
	_bolt.light_color = Color(0.85, 0.9, 1.0)
	_bolt.light_energy = 0.0
	_bolt.rotation = Vector3(deg_to_rad(-60), deg_to_rad(25), 0)
	_bolt.visible = false
	b.world.add_child(_bolt)
	_bolt_mesh = Node3D.new()
	_bolt_mesh.position = foot + Vector3(0, 42, 0)
	_bolt_mesh.visible = false
	b.world.add_child(_bolt_mesh)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.disable_fog = true
	glow.albedo_color = Color(0.92, 0.95, 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 16
	var from := Vector3.ZERO
	for k in 9:
		var to := from + Vector3(rng.randf_range(-5, 5), 13, rng.randf_range(-5, 5))
		var seg := Build.box(Vector3(0.5, 0.5, from.distance_to(to) + 0.3), glow)
		seg.transform = Transform3D(Basis.looking_at(to - from, Vector3.RIGHT), (from + to) * 0.5)
		_bolt_mesh.add_child(seg)
		from = to


func _loops() -> void:
	if _wind != null:
		return
	_wind = _loop(NoiseLoop.Kind.WIND, -2.0, foot + Vector3(0, 8, 0), 90.0)
	_patter = _loop(NoiseLoop.Kind.RAIN, -8.0, foot + Vector3(0, 3, 0), 70.0)
	_steel = _loop(NoiseLoop.Kind.HUM, 2.0, foot + Vector3(0, 10, 0), 120.0)
	_steel.pitch = 5.0


func _loop(kind: int, db: float, at: Vector3, far: float) -> NoiseLoop:
	var n := NoiseLoop.new()
	n.kind = kind
	n.volume_db = db
	n.max_distance = far
	add_child(n)
	n.global_position = at
	return n


# --- what the players do ------------------------------------------------------------------

func powered() -> bool:
	return running and not earthed and not coughing


func set_power(on: bool) -> void:
	full_power = on
	Sfx.play3d("latch", lever_area.global_position, 2.0)


func set_earth(on: bool) -> void:
	earthed = on
	Sfx.play3d("hit_metal_heavy", earth_area.global_position, 2.0)
	print("[mast] earth switch ", "thrown" if on else "back")


func _clear_cough() -> void:
	if not coughing:
		return
	coughing = false
	Sfx.play3d("bang", _gen.global_position, 0.0)
	_tell_near("The generator coughs once more and catches.", 3.0)


func err(k: int) -> float:
	return rad_to_deg(angle_difference(_bearing(k), yaw[k]))


func _set_err(k: int, deg: float) -> void:
	yaw[k] = wrapf(_bearing(k) + deg_to_rad(deg), -PI, PI)
	dishes[k].rotation.y = yaw[k]


func gusting() -> bool:
	return wind_t < GUST_S


func in_cage(p: Node3D) -> bool:
	var d := p.global_position - foot - cage_at
	return absf(d.x) < 1.0 and absf(d.z) < 1.0 and absf(d.y) < 1.5


func up_top(p: Node3D) -> bool:
	return p.global_position.y > foot.y + PLAT_Y - 1.0 and Vector2(p.global_position.x - foot.x, p.global_position.z - foot.z).length() < 8.0


func solo() -> bool:
	var boot := get_tree().current_scene
	return boot.devices.size() > 1 and boot.devices[1].kind == InputDevice.Kind.KBM


func _players() -> Array:
	return get_tree().get_nodes_in_group("player")


func _nz() -> Naresh:
	var n = get_tree().current_scene.get("naresh")
	return n if n != null and is_instance_valid(n) else null


# --- running it -------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if _story == null:
		_story = get_tree().get_first_node_in_group("story") as Story
		if _story == null:
			return
		match_story()
	var near := false
	for p in _players():
		if (p as Node3D).global_position.distance_to(foot) < 130.0:
			near = true
	var over := _story.flags.has("mast_done")
	if over:
		# (kept up, not set once: a loaded game starts from the grey it was saved in)
		var mood := get_tree().get_first_node_in_group("mood") as Mood
		if mood != null:
			mood.target = maxf(mood.target, 0.7)
	_loops()
	var stormy := Creature.on_return and not over
	_rain.emitting = near and stormy
	_wind.target = 0.0 if not stormy or not near else (0.95 if gusting() else 0.2)
	_patter.target = 0.6 if near and stormy else 0.0
	_show(delta)
	_naresh_steps()
	if not near and not running:
		return
	wind_t = fmod(wind_t + delta, GUST_S + LULL_S)
	if not running:
		_try_start()
		return
	_call(delta)
	if over:
		return
	_noise_t -= delta
	if _noise_t <= 0.0:
		_noise_t = 0.5
		# never "engine": that sends them to the van instead
		if powered() and talking <= 0.0:
			Hearing.emit(cord.global_position, LOUD if full_power else QUIET, "engine" if Plant.on("mast_van_lure") else "dynamo")
	_cough(delta)
	_turn(delta)
	_storm_tick(delta)
	if locked[0] and locked[1] and locked[2]:
		_done(true)


func _cough(delta: float) -> void:
	if coughing:
		if cord.amount > 0.99:
			_clear_cough()
		return
	if coughed or locked.count(true) != 1 or earthed:
		return
	_cough_t += delta
	if _cough_t > 9.0 and warn < 0.0:
		coughed = true
		coughing = true
		cord.amount = 0.0
		Sfx.play3d("bang", _gen.global_position, 0.0)
		_tell_near("The generator coughs and sulks. Give it a knock with your head, or pull the cord.", 6.0)


func _turn(delta: float) -> void:
	var nz := _nz()
	var rate := FULL_DEG if full_power else QUIET_DEG
	for k in 3:
		if locked[k] and not (k == 1 and Plant.on("mast_pin_wind")):
			continue
		var e := err(k)
		var before := e
		var dir := 0
		if powered():
			if cranks[k].holding_now():
				dir -= 1              # to the right: the way the picture moves
			if wheels_left[k].holding_now():
				dir += 1
			if dir != 0 and nz != null and not _wrong_done and (nz in cranks[k].holders_now() or nz in wheels_left[k].holders_now()):
				if _wrong < 0:
					_wrong = k
					_wrong_cmds = nz.commands_given
					nz.say("Turning! Is it going the right way? It looks the right way.")
				if _wrong == k:
					dir = -dir
		if dir != 0:
			e = wrapf(e + dir * rate * delta, -180.0, 180.0)
			screen_dish = k
			if Engine.get_physics_frames() % 40 == 0:
				Sfx.play3d("creak", dishes[k].global_position, -14.0)
		# the wind works on dish 2 only
		if k == 1 and gusting():
			# always the same way, off the sea: full power can just hold it
			if e > START_ERR[1]:
				e -= WIND_DEG * delta
		if k == 0 and not cable_free:
			var held := clampf(e, CABLE.x, CABLE.y)
			if held != e and dir != 0 and _last_dir != dir:
				_last_dir = dir
				_snatch()
			e = held
			# rocking: back off a few degrees, then into the cable again
			if dir != 0 and dir != _last_dir and absf(e - CABLE.x) > 3.0 and absf(e - CABLE.y) > 3.0:
				_last_dir = 0
		_set_err(k, e)
		if locked[k]:
			continue
		var on := absf(e) < LOCK_DEG
		var need := LOCK_AFTER
		if k == 1:
			if pin.amount > 0.98 and not pin.has_meta("tried"):
				pin.set_meta("tried", true)
				if absf(e) < LOCK_DEG + 1.5:
					_lock(k, true)
					continue
				Sfx.play3d("hit_metal", pin.global_position, 0.0)
				for p in _players():
					if up_top(p):
						p.say("The pin won't drop. Dish 2 isn't on the house.", 3.0)
			elif pin.amount < 0.3 and pin.has_meta("tried"):
				pin.remove_meta("tried")
			on = on and not gusting()
			need = 2.5
		elif k == 2:
			on = on and full_power and powered()
		elif not cable_free:
			on = false
		if on and dir == 0:
			_off_t[k] += delta
			if _off_t[k] >= need:
				_lock(k, true)
		else:
			_off_t[k] = 0.0
		if absf(before) > LOCK_DEG and absf(e) <= LOCK_DEG:
			Sfx.play3d("click", _lamps[k].global_position, 0.0)
	if not cable_free and hook.amount > 0.99:
		_free_cable("The torn cable comes off its hook. Dish 1 swings free.")
	if nz != null and _wrong >= 0 and not _wrong_done and nz.commands_given > _wrong_cmds:
		_wrong_done = true
		nz.say("Oh! The OTHER way. Right.")


func _snatch() -> void:
	snatches += 1
	Sfx.play3d("hit_metal_heavy", dishes[0].global_position, 2.0)
	Hearing.emit(dishes[0].global_position, LOUD, "item")
	if snatches == 1:
		_tell_near("Dish 1 jerks to a stop. Something up there has hold of it.", 5.0)
	elif snatches == 3:
		_tell_near("The cable is fraying.", 3.0)
	if snatches >= TEARS:
		_free_cable("The cable tears. Dish 1 swings free.")


func _free_cable(text: String) -> void:
	cable_free = true
	Sfx.play3d("bang", dishes[0].global_position, 0.0)
	_tell_near(text, 4.0)


func _lock(k: int, tell: bool) -> void:
	super(k, tell)
	_off_t[k] = 0.0
	if k == 0:
		cable_free = true
	if not tell:
		return
	var n := locked.count(true)
	wait_strike = NEXT_AFTER
	print("[mast] dish %d pinned (%d)" % [k + 1, n])
	if n == 1:
		pending.append("first")
	if k == 1:
		pending.append("home")
	if n == 3:
		pending.append("last")
	Sfx.play3d("click", radio.global_position, 4.0)
	var nz := _nz()
	if nz != null and not radio.holding_now() and nz.state != Naresh.State.TAKEN:
		nz.say("The radio's hissing! Let me hold the button!" if not _said_radio else "The radio again!", true)
		_said_radio = true


# --- the storm --------------------------------------------------------------------------

func _storm_tick(delta: float) -> void:
	grace = maxf(0.0, grace - delta)
	# flashes far off light the cloud round the tower: no climber or flare needed
	_far_t -= delta
	if _far_t <= 0.0:
		_far_t = randf_range(13.0, 19.0)
		reveal(4.0)
	var used := int(_story.flags.get("flares_used", 0))
	if used > _flares:
		for p in _players():
			if (p as Node3D).global_position.distance_to(foot) < 90.0:
				reveal(12.0)
	_flares = used
	var climbing := false
	var above := false
	for p: PlayerRig in _players():
		climbing = climbing or p.ladder == ladder
		above = above or up_top(p)
	climbing = (climbing or climb_h >= 0.0) and not Plant.on("mast_ladder_strike")
	if warn >= 0.0:
		warn -= delta
		# on the ladder it holds off until they're on the deck or the ground
		if warn < 0.0:
			if climbing:
				warn = 1.0
			else:
				_strike()
		return
	var n := locked.count(true)
	if n > 2 or struck[n] or grace > 0.0 or climbing or not powered() or talking > 0.0:
		return
	if strikes == 0 and above:
		return                     # the first one is only ever a warning
	wait_strike -= delta
	if wait_strike <= 0.0:
		warn = WARN_SOLO if solo() else WARN_S
		struck[n] = true
		print("[mast] the steel sings (%.0f s)" % warn)
		_tell_near("The steel starts to sing. The lamps flicker.", 4.0)
		var nz := _nz()
		if nz != null and nz.global_position.distance_to(foot) < 60.0:
			nz.say("My hair's standing up!", true)


func _strike() -> void:
	warn = -1.0
	strikes += 1
	wait_strike = NEXT_AFTER
	last_blown = false
	var blown: Array = []
	print("[mast] strike %d, earthed %s" % [strikes, earthed])
	Sfx.play3d("crack", foot + Vector3(0, 12, 0), 8.0)
	Sfx.play3d("bang", foot + Vector3(0, 20, 0), 8.0)
	reveal(SHOWN_S)
	_bolt_mesh.visible = true
	_bolt.visible = true
	_bolt.light_energy = 3.0
	var tw := create_tween()
	tw.tween_property(_bolt, "light_energy", 0.4, 0.12)
	tw.tween_property(_bolt, "light_energy", 2.4, 0.05)
	tw.tween_property(_bolt, "light_energy", 0.0, 0.35)
	tw.tween_callback(func():
		_bolt.visible = false
		_bolt_mesh.visible = false)
	if not earthed:
		for k in 3:
			if not locked[k]:
				var e := err(k)
				_set_err(k, (1.0 if e >= 0.0 else -1.0) * clampf(absf(e) + 45.0, 45.0, 110.0))
	for p: PlayerRig in _players():
		if up_top(p) and not in_cage(p):
			last_blown = true
			var mid := foot - p.global_position
			mid.y = 0.0
			p.knock(mid.normalized() * 3.0 + Vector3.UP * 2.0)
			blown.append(p)
			_guard = 5.0
	if strikes == 1:
		_tell_near("Lightning hits the mast. The dishes swing. When the steel sings: the climber into the wire cage, someone on the earth switch.", 8.0)
	elif earthed:
		_tell_near("The lightning goes to ground. Nothing moved. Throw the switch back.", 5.0)
	else:
		_tell_near("The loose dishes have swung away. The pinned ones held.", 5.0)
	for p: PlayerRig in blown:
		p.say("The lightning knocks you flat. The wire cage would have taken it.", 6.0)


func reveal(secs: float) -> void:
	shown = maxf(shown, secs)


func _show(delta: float) -> void:
	shown = maxf(0.0, shown - delta)
	var over := _story.flags.has("mast_done")
	# solid cloud: the middle opens while it is lit, all of it goes once the storm has
	_open = move_toward(_open, 1.0 if over or shown > 0.0 else 0.0, delta * (1.6 if not over else 0.12))
	_away = move_toward(_away, 1.0 if over else 0.0, delta * 0.06)
	for k in _cloud_root.get_child_count():
		var s := _cloud_root.get_child(k) as Node3D
		s.position = (s.get_meta("at") as Vector3) + (s.get_meta("slide") as Vector3) * smoothstep(0.0, 1.0, _open)
		s.scale = (s.get_meta("size") as Vector3) * maxf(0.01, 1.0 - _away)
	_beacons[2].scale = Vector3.ONE * (4.0 if shown > 0.0 and not over else 1.6)
	var c := _cloud.albedo_color
	var lit := 0.85 if shown > 0.0 and not over else 0.24
	c.r = move_toward(c.r, lit, delta * 3.0)
	c.g = c.r
	c.b = minf(1.0, c.r + 0.06)
	_cloud.albedo_color = c
	_cloud_root.visible = _away < 0.99 and (Creature.on_return or Plant.on("mast_cloud_early"))
	_steel.target = 1.0 if warn >= 0.0 else 0.0
	# the warning shows on the desk too: every lamp flickers
	for k in 3:
		_lamps[k].visible = warn < 0.0 or int(warn * 9.0 + k) % 2 == 0
	_lever.rotation.x = lerpf(_lever.rotation.x, 0.0 if full_power else 2.4, 0.2)
	_earth.rotation.x = lerpf(_earth.rotation.x, 2.4 if earthed else 0.0, 0.2)
	var blow := 1.35 if not over and gusting() else 0.25
	for s in _socks:
		var flap := sin(Time.get_ticks_msec() * 0.012 + s.position.x) * 0.12 * blow
		s.rotation = Vector3(lerpf(s.rotation.x, blow - 1.45, 0.06), PI * 0.5 + flap, 0)
	_cable.visible = not cable_free
	if not cable_free:
		var from := hook.global_position
		var to := dishes[0].global_transform * Vector3(0.5, 0, -0.4)
		_cable.global_transform = Transform3D(Basis.looking_at((to - from).normalized()), from)
		_cable.scale = Vector3(1, 1, from.distance_to(to))
	if _hum != null:
		_hum.target = (0.9 if full_power else 0.3) if powered() else 0.0
		if not over:
			_hum.pitch = 1.25 if full_power else 0.8
	if _guard > 0.0:
		_guard -= delta
		for p: PlayerRig in _players():
			var d := p.global_position - foot
			if d.y > PLAT_Y - 1.5 and absf(d.x) < 6.0 and absf(d.z) < 6.0 and p.ladder == null:
				p.global_position = foot + Vector3(clampf(d.x, -3.1, 3.1), maxf(d.y, PLAT_Y), clampf(d.z, -3.1, 3.1))


func _start(tell: bool) -> void:
	running = true
	_story.flags["gen_running"] = true
	for bc in _beacons:
		bc.visible = true
	if _hum == null:
		_hum = _loop(NoiseLoop.Kind.HUM, -6.0, cord.global_position, 70.0)
	for cr in creatures:
		cr.dormant = false
	if tell:
		Sfx.play3d("bang", cord.global_position, 2.0)
		_tell_near("The generator catches and settles to a low hum. Two red lights blink far off. The third is somewhere in the cloud.", 7.0)


func _done(tell: bool) -> void:
	_story.flags["mast_done"] = true
	warn = -1.0
	coughing = false
	for cr in creatures:
		cr.scare(foot, 600.0)
	_open_edge(true)
	if tell:
		_tell_near("All three dishes hold. The rain stops, and the clouds break over the West Road. Sit up on the edge a while, if you like.", 8.0)


func _open_edge(open: bool) -> void:
	for n in _gate:
		if n is CollisionShape3D:
			n.set_deferred("disabled", open)
		else:
			n.visible = not open


## They drift off while he talks, and come back when he stops.
func _drift(cr: Creature) -> Dictionary:
	if talking <= 0.0:
		return {}
	var away := cr.global_position - radio.global_position
	away.y = 0.0
	return {"goal": cr.global_position + away.normalized() * 12.0, "speed": 2.6}


# --- the call ---------------------------------------------------------------------------

func on_radio(nz: Naresh) -> bool:
	return nz.state == Naresh.State.JOB and nz.job == "hold" and nz.job_target == radio and nz.job_step == 1


func cue_text() -> String:
	if call_part == "" or not powered():
		return ""
	var line: Array = LINES[call_part][call_i]
	return line[1] if line[0] == "cue" else ""


## The wheel's extra slice, on him or on the radio.
func cues(nz: Naresh) -> Array:
	var t := cue_text()
	return [{"id": "call_cue", "label": t}] if t != "" and on_radio(nz) else []


## Afterwards, from the deck: he's under your feet and out of sight.
func can_come_up(nz: Naresh, p: PlayerRig) -> bool:
	return _story != null and _story.flags.has("mast_done") and up_top(p) and not up_top(nz) and nz.state != Naresh.State.SEATED \
		and (nz.state != Naresh.State.FOLLOW or nz.leader != p) and nz.global_position.distance_to(foot) < 60.0


func cue() -> void:
	if cue_text() != "":
		_next_line()


func _next_line() -> void:
	call_i += 1
	call_t = 0.0
	if call_i >= LINES[call_part].size():
		print("[mast] call part done: ", call_part)
		if call_part == "last":
			_story.flags["mast_call"] = true
		call_part = ""
		return
	_say_line()


func _say_line() -> void:
	var line: Array = LINES[call_part][call_i]
	call_t = 3.2
	if line[0] != "cue":
		talking = 6.0
	match line[0]:
		"cue":
			var nz := _nz()
			if nz != null:
				nz._wave_t = 1.2
			for p: PlayerRig in _players():
				if p.global_position.distance_to(foot) < 90.0:
					p.say("Naresh looks round at you. What should he say?  Hold [%s]." % p.dev.glyph("command"), 5.0)
		"naresh":
			said.append(line[1])
			var nz := _nz()
			nz.say(line[1], true)
			nz._wave_t = 1.6          # he waves at people who can't see him
		"mother":
			said.append(line[1])
			_voice(line[1])
			for p: PlayerRig in _players():
				if p.global_position.distance_to(foot) < 90.0:
					p.hear("Mother", line[1], 4.5)
		"static":
			call_t = 2.0
			_voice("")


func _call(delta: float) -> void:
	talking = maxf(0.0, talking - delta)
	if talking > 0.0:
		for cr in creatures:
			if cr.state != Creature.State.TAKE:
				cr.suspicion = 0.0
				cr._noticed_t = 99.0
	var nz := _nz()
	if nz == null or not on_radio(nz) or not powered():
		return
	if call_part == "":
		if pending.is_empty():
			return
		call_part = pending.pop_front()
		call_i = 0
		_say_line()
		return
	if LINES[call_part][call_i][0] == "cue":
		return
	call_t -= delta
	if call_t <= 0.0:
		_next_line()


## A small, crackly voice: one bump per syllable, no words to make out.
func _voice(text: String) -> void:
	if Sfx.muted:
		return
	var rate := 11025
	var beats := maxi(3, int(text.length() / 3.0))
	var secs := beats * 0.17 + 0.3
	var data := PackedByteArray()
	data.resize(int(secs * rate) * 2)
	var ph := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(text)
	var hiss := 0.0
	for i in int(secs * rate):
		var t := float(i) / rate
		var beat := fmod(t, 0.17) / 0.17
		var on := sin(beat * PI) if text != "" and t < beats * 0.17 else 0.0
		var f := 215.0 + 45.0 * sin(int(t / 0.17) * 2.4) - 20.0 * t
		ph = fmod(ph + f / rate, 1.0)
		var v := 0.0
		for h in [1, 2, 3, 4, 6]:
			v += sin(TAU * ph * h) / (1.0 + absf(h * f - 700.0) / 260.0)
		hiss = lerpf(hiss, rng.randf_range(-1, 1), 0.6)
		var s := v * on * 0.26 + hiss * 0.10 + (rng.randf_range(-0.6, 0.6) if rng.randf() < 0.003 else 0.0)
		data.encode_s16(i * 2, int(clampf(s, -0.95, 0.95) * 32000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	_mother.stream = wav
	_mother.play()


# --- Naresh on the ladder (afterwards, if he's following someone up there) -----------------

func guide(nz: Naresh, delta: float) -> bool:
	if _story == null or not _story.flags.has("mast_done") or nz.leader == null:
		return false
	var lead_up := up_top(nz.leader)
	var on_deck := up_top(nz) and climb_h < 0.0
	if climb_h < 0.0 and lead_up == on_deck:
		if not on_deck:
			return false
		if nz.leader.bench == seats and seats.invite(nz, delta):
			return true
		var to := nz.leader.global_position - nz.global_position
		to.y = 0.0
		nz._face(nz.leader.global_position, delta)
		nz._move(to.normalized() * 1.6 if to.length() > 1.5 else Vector3.ZERO, delta)
		return true
	if climb_h < 0.0 and nz.leader.ladder != null:
		return on_deck and _hold_still(nz, delta)
	if climb_h < 0.0:
		if nz.global_position.distance_to(foot) > 40.0 and not on_deck:
			return false
		if on_deck:
			var top := ladder.global_transform * ladder.exit_top
			var to := top - nz.global_position
			to.y = 0.0
			if to.length() > 0.5:
				nz._move(to.normalized() * 1.8, delta)
				return true
			climb_h = ladder.height
		else:
			if not nz._walk_to(ladder.global_transform * ladder.exit_bottom, Naresh.WALK, 0.5, delta):
				return true
			climb_h = 0.0
			nz.say("I'm not looking down.", true)
	var was := climb_h
	climb_h += (1.0 if lead_up else -1.0) * 1.9 * delta
	nz.velocity = Vector3.ZERO
	nz.yaw = ladder.climb_yaw()
	nz.rotation.y = nz.yaw
	if climb_h >= ladder.height or climb_h <= 0.0:
		nz.global_position = ladder.global_transform * (ladder.exit_top if climb_h > 1.0 else ladder.exit_bottom) + Vector3.UP * 0.05
		if climb_h > 1.0:
			nz.say("I looked down.")
		climb_h = -1.0
		return true
	nz.global_position = ladder.point_at(climb_h)
	if int(was / Ladder.RUNG) != int(climb_h / Ladder.RUNG):
		Sfx.play3d("hit_metal", nz.global_position, -18.0)
	return true


func _hold_still(nz: Naresh, delta: float) -> bool:
	nz._move(Vector3.ZERO, delta)
	return true


## Told something else halfway up: he comes back down, he never drops.
func _naresh_steps() -> void:
	var nz := _nz()
	if climb_h < 0.0 or nz == null:
		if nz == null:
			climb_h = -1.0
		return
	if nz.state != Naresh.State.FOLLOW:
		nz.global_position = ladder.global_transform * ladder.exit_bottom + Vector3.UP * 0.05
		nz.velocity = Vector3.ZERO
		climb_h = -1.0


# --- saves and jumps ----------------------------------------------------------------------

func _reset() -> void:
	running = false
	full_power = false
	earthed = false
	coughing = false
	coughed = false
	cable_free = false
	snatches = 0
	wind_t = GUST_S
	warn = -1.0
	wait_strike = DEMO_AFTER
	struck = [false, false, false]
	strikes = 0
	grace = 0.0
	shown = 0.0
	pending = []
	call_part = ""
	call_i = 0
	talking = 0.0
	said = []
	climb_h = -1.0
	_cough_t = 0.0
	_wrong = -1
	_wrong_done = false
	_said_radio = false
	_last_dir = 0
	_flares = int(_story.flags.get("flares_used", 0))
	cord.amount = 0.0
	if cord.has_meta("spluttered"):
		cord.remove_meta("spluttered")
	for bc in _beacons:
		bc.visible = false
	for cr in creatures:
		cr.dormant = true
	for k in 3:
		locked[k] = false
		_off_t[k] = 0.0
		_lamps[k].material_override = _red
		_set_err(k, START_ERR[k])


func match_story() -> void:
	if _story == null:
		_story = get_tree().get_first_node_in_group("story") as Story
	if _story == null:
		return
	seats.clear_seats()
	_reset()
	if _story.flags.has("gen_running"):
		_start(false)
	for k in 3:
		if _story.flags.has("dish_%d" % (k + 1)):
			_lock(k, false)
	_open_edge(_story.flags.has("mast_done"))


func save_mast() -> Dictionary:
	var off := []
	for k in 3:
		off.append(err(k))
	var nz := _nz()
	var held := ""
	if nz != null and nz.state == Naresh.State.JOB and nz.job == "hold" and is_instance_valid(nz.job_target):
		held = str((nz.job_target as Node).name)
	var on := []
	for p: PlayerRig in _players():
		if p.ladder == ladder:
			on.append(p.index)
	var out := {"off": off, "full": full_power, "earthed": earthed, "coughing": coughing, "coughed": coughed, "cable": cable_free,
		"snatches": snatches, "wind": wind_t, "wait": wait_strike, "struck": struck.duplicate(), "strikes": strikes, "cough_t": _cough_t,
		"pending": pending.duplicate(), "part": call_part, "line": call_i, "said": said.duplicate(), "wrong": _wrong, "wrong_done": _wrong_done,
		"naresh": held, "leader": nz.leader.index if nz != null and nz.leader != null else -1, "climb": climb_h, "on_ladder": on,
		"dish": screen_dish, "radio_said": _said_radio, "seats": seats.save_state(), "warned": warn >= 0.0,
		"creatures": []}
	for cr in creatures:
		out.creatures.append(cr.tunnel_save())
	if Plant.on("mast_call_lost"):
		out.pending = []
		out.part = ""
	return out


func load_mast(d: Dictionary) -> void:
	if d.is_empty() or _story == null:
		return
	full_power = d.full
	earthed = d.earthed
	coughing = d.coughing
	coughed = d.coughed
	cable_free = d.cable
	snatches = int(d.snatches)
	wind_t = float(d.wind)
	wait_strike = float(d.wait)
	strikes = int(d.strikes)
	for k in 3:
		struck[k] = bool(d.struck[k])
		if not locked[k]:
			_set_err(k, float(d.off[k]))
	# a strike that was on its way comes again later
	if d.warned:
		struck[mini(2, locked.count(true))] = false
	grace = GRACE
	_cough_t = float(d.cough_t)
	pending = d.pending.duplicate()
	call_part = str(d.part)
	call_i = int(d.line)
	call_t = 1.0
	said = d.said.duplicate()
	_wrong = int(d.wrong)
	_wrong_done = d.wrong_done
	_said_radio = d.radio_said
	screen_dish = int(d.dish)
	_flares = int(_story.flags.get("flares_used", 0))
	for k in creatures.size():
		if running and not _story.flags.has("mast_done"):
			creatures[k].tunnel_load(d.creatures[k])
	for p: PlayerRig in _players():
		if p.index in d.on_ladder or float(p.index) in d.on_ladder:
			p.start_climb(ladder)
	var nz := _nz()
	if nz != null:
		for p: PlayerRig in _players():
			if p.index == int(d.leader):
				nz.leader = p
		if str(d.naresh) != "":
			for w in [radio, choke, cord, hook, pin] + cranks + wheels_left:
				if str(w.name) == str(d.naresh):
					var lead := nz.leader
					nz.start_hold_quietly(w)
					nz.leader = lead
					nz._was_following = lead != null
		climb_h = float(d.climb)
		if climb_h >= 0.0 and nz.leader != null:
			nz.follow_quietly(nz.leader)
	seats.load_state(d.seats, _players())
