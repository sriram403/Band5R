extends SwingBridge

## Fixed shore frame. Positive Z runs back towards the salt pans.
const WATER := -1.55
const SPEED := 5.0
var dock := Node3D.new()
var boat = preload("res://scripts/world/EstuaryBoat.gd").new()
var rope = preload("res://scripts/world/EstuaryRope.gd").new()
var chain := Workable.new()
var parked := false
var _kicked := false
var _tight := false
var _panel_state := ""
var _wave_delay := 0.0
var _lever_arm: Node3D


func _setup_controls(b, road: Route, mid: int, steel: Material, red: Material) -> void:
	add_to_group("estuary_boat_bridge")
	var xf := Transform3D(Basis.looking_at(_fwd), pivot)
	for part in [dock, boat, rope]:
		part.transform = xf
		b.world.add_child(part)
	dock.name = "SouthLanding"
	boat.name = "FishingSkiff"
	rope.name = "SternRope"
	_landing(steel)
	boat.setup(b, WATER)
	rope.setup(b)
	var wood := ToonMat.make(Color("9c6741"))
	var gold := ToonMat.make(Color("efba52"))
	# Both hand wheels and the catch are within reach of one operator.
	crank_a = _crank(b, "CloseSpan", xf * Vector3(7.45, -0.07, 10.46), xf.basis, steel)
	crank_b = _crank(b, "OpenSpan", xf * Vector3(8.55, -0.07, 10.46), xf.basis, steel)
	crank_a.label = "closing wheel"
	crank_b.label = "reverse wheel"
	for wheel in [crank_a, crank_b]:
		wheel.set_meta("blocked_fn", _wheel_block)
		wheel.add_child(Build.label3d("CLOSE" if wheel == crank_a else "BACK", Vector3(0,0.56,0.05), Vector3.ZERO, 0.12))
	brake = _lever(b, xf * Vector3(9.48,-0.07,10.46), xf.basis, red, steel)
	brake.name = "ParkingCatch"
	brake.add_to_group("estuary_catch")
	_lever_arm = brake.get_node("Arm")
	brake.label = "parking catch"
	brake.set_meta("prompt_fn", func(_p): return "Free wheel" if parked else "Park wheel")
	brake.set_meta("callback", _park)
	brake.set_meta("hold_fn", func(_p,_dt): pass)
	brake.on_amount = Callable()
	panel = Build.label3d("", Vector3(8,2.23,10.46), Vector3.ZERO, 0.115)
	dock.add_child(panel)
	chain.name = "BowChain"
	chain.label = "release chain"
	chain.verb = "pull"
	chain.add_to_group("estuary_chain")
	chain.position = Vector3(5.32,1.22,12.05)
	chain.stand = Vector3(0.28,-1,1.0)
	chain.set_meta("pull_chain", pull_chain)
	chain.set_meta("callback", _hand_pull)
	chain.set_meta("hold_fn", func(_p,_dt): pass)
	chain.set_meta("prompt_fn", func(_p): return "Pull bow chain")
	chain.set_meta("blocked_fn", func(): return "Bow free" if boat.released else "")
	chain.add_child(Build.box(Vector3(0.21,1.85,0.17),wood,Vector3(0,-0.08,-0.16)))
	chain.add_child(Build.box(Vector3(0.24,0.12,0.59),steel,Vector3(0,0.75,0)))
	for i in 9:
		chain.add_child(Build.cyl(0.05,0.09,steel,Vector3(0,0.7-i*0.083,0.21),Vector3.ZERO,6))
	chain.add_child(Build.box(Vector3(0.44,0.1,0.11),gold,Vector3(0,-0.08,0.21),Vector3.ZERO,"Grip"))
	chain.add_child(b._box_shape(Vector3(0.65,1.8,0.62),Transform3D.IDENTITY))
	dock.add_child(chain)
	var hook := Build.interact_area(Vector3(0.65,1.2,0.6),Vector3(12.6,1,10.4),"Hold to push the bow away",func(_p): pass,"BoatHook")
	hook.set_meta("hold_fn",func(_p,dt): boat.hook(dt))
	hook.set_meta("blocked_fn",func(): return "" if boat.released else "Boat hook")
	hook.add_child(Build.cyl(0.045,3.2,wood,Vector3(0,-0.1,-1.3),Vector3(65,0,0)))
	hook.add_child(Build.box(Vector3(0.29,0.09,0.12),steel,Vector3(0,-0.77,-2.74)))
	dock.add_child(hook)
	dock.add_child(Build.cyl(0.085,1.0,wood,Vector3(12.6,0.72,10.47)))
	b.poi["swing_controls"] = xf * Vector3(8.0,0.22,12.05)
	b.poi["swing_crank_a"] = crank_a.position
	b.poi["swing_crank_b"] = crank_b.position
	b.poi["swing_brake"] = brake.position
	b.poi["swing_chain"] = xf * chain.position
	b.poi["swing_near"] = road.point(mid-19)


func _landing(steel: Material) -> void:
	var oak := ToonMat.make(Color("916949"))
	var dark := ToonMat.make(Color("292928"))
	var stone := ToonMat.make(Color("666561"))
	# Retaining walls enclose the raised water at the old tidal lock.
	dock.add_child(Build.plane(Vector2(44,28), ToonMat.water(Color(0.17,0.47,0.48,0.92)), Vector3(0,WATER,0)))
	for s in [-1.0,1.0]:
		dock.add_child(Build.solid_box(Vector3(44,25,1),stone,Vector3(0,-13,14*s)))
		dock.add_child(Build.solid_box(Vector3(1,25,28),stone,Vector3(22*s,-13,0)))
		for z in [-10,0,10]:
			dock.add_child(Build.box(Vector3(1.4,25.5,1.1),steel,Vector3(22*s,-13,z)))
	dock.add_child(Build.solid_box(Vector3(11.75,0.32,7.5),oak,Vector3(10.15,0.06,13.75)))
	for i in 25:
		dock.add_child(Build.box(Vector3(11.72,0.012,0.016),dark,Vector3(10.15,0.22,10.02+i*0.30)))
	for x in [5.0,8.0,11.0,14.0,15.7]:
		dock.add_child(Build.cyl(0.15,6,oak,Vector3(x,-3.0,10.33)))
		var tyre := TorusMesh.new()
		tyre.outer_radius = 0.53
		tyre.inner_radius = 0.23
		dock.add_child(Build.node(tyre,dark,Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3(x,-0.85,9.86))))
		dock.add_child(Build.cyl(0.025,0.65,oak,Vector3(x,-0.16,9.86)))


func _wheel_block() -> String:
	return "Bolted home" if locked else ("Parking catch on" if parked else "")


func _park(_who) -> void:
	if locked:
		return
	parked = not parked
	Sfx.play3d("latch",brake.global_position,0)
	_apply()


func _hand_pull(p: PlayerRig) -> void:
	if not pull_chain():
		p.say("The bow rope's tight.",2.0)


func pull_chain() -> bool:
	if boat.released or locked:
		return false
	Sfx.play3d("hit_metal_heavy",chain.global_position,-4)
	if not boat.slack:
		return Plant.on("estuary_chain")
	boat.release_bow()
	chain.is_done = true
	chain.get_node("Grip").position.y = -0.34
	Sfx.play3d("latch",chain.global_position)
	return true


func _physics_process(delta: float) -> void:
	super(delta)
	if _story == null:
		return
	for p in get_tree().get_nodes_in_group("player"):
		if p is PlayerRig and p.global_position.distance_squared_to(pivot) < 850:
			var at := dock.to_local(p.global_position)
			if absf(at.x)<22 and absf(at.z)<14 and at.y < WATER:
				p.fall_in_water(pivot.y+WATER, dock.to_global(Vector3(11,0.3,12)))
	if locked:
		rope.tick(delta,boat.stern)


func _turn(dt: float, drift: float, boot: Node) -> bool:
	var before := angle
	var near := false
	for p in boot.players:
		if p.global_position.distance_squared_to(pivot) < 2500:
			near = true
	if not near and not _tide_on:
		return false
	rope.tick(dt,boat.stern)
	var closing := crank_a.holding_now()
	var reverse := crank_b.holding_now()
	if not parked or Plant.on("estuary_catch"):
		if reverse:
			angle += SPEED * dt
		elif closing:
			if not boat.jammed:
				angle -= SPEED * dt
		else:
			angle += drift * dt
	angle = clampf(angle,0.0,OPEN_DEG)
	boat.tick(dt,angle,tide,rope.guide,rope.length)
	if boat.jammed and not _kicked and closing and not parked:
		angle = minf(OPEN_DEG,angle+2)
		Sfx.play3d("hit_wood_heavy",boat.to_global(boat.bow),1)
		_tell_near("She's wedged against the bridge!",2.0)
		_kicked = true
	if reverse or not closing:
		_kicked = false
	if (not boat.released or boat.jammed) and angle <= 0.0:
		angle = 0.5
	if _tight != boat.slack:
		_tight = boat.slack
		Sfx.play3d("latch" if _tight else "creak",chain.global_position,-4)
	var nz: Naresh = boot.get("naresh")
	if is_instance_valid(nz) and not _story.flags.has("swing_waved") and nz.global_position.distance_to(chain.global_position) < 12.0:
		if nz.bridge_wave(boat.to_global(boat.bow)):
			_story.flags["swing_waved"] = true
			_wave_delay = 1.2
	if _wave_delay > 0:
		_wave_delay -= dt
		if _wave_delay <= 0:
			boat.wave()
	return before != angle


func _apply() -> void:
	super()
	if panel == null:
		return
	_lever_arm.rotation.x = deg_to_rad(-65.0) if parked else 0.0
	var line := "BOW FREE" if boat.released else ("SLACK" if boat.slack else "TAUT")
	var status := "LOCKED" if locked else "%d deg   %s" % [roundi(angle),"PARKED" if parked else "FREE"]
	if not locked:
		status += "\n" + ("JAMMED" if boat.jammed else line)
	if status != _panel_state:
		panel.text = status
		_panel_state = status


func match_story() -> void:
	super()
	parked = false
	_kicked = false
	_wave_delay = 0
	if locked:
		boat.park()
	else:
		boat.load_state({})
	rope.load_state({},get_tree().current_scene.players)
	chain.is_done = locked
	chain.get_node("Grip").position.y = -0.34 if locked else -0.08
	_apply()


func save_bridge() -> Dictionary:
	var nz: Naresh = get_tree().current_scene.get("naresh")
	return {"angle": angle, "parked": parked, "tide": tide, "running": _tide_on,
		"boat": boat.save_state(), "rope": rope.save_state(), "delay": _wave_delay,
		"orders": nz.bridge_save() if is_instance_valid(nz) else {}}


func load_bridge(d: Dictionary, players: Array) -> void:
	if d.is_empty():
		return
	angle = 0.0 if locked else float(d.angle)
	parked = bool(d.parked)
	tide = float(d.tide)
	_tide_on = bool(d.running)
	_wave_delay = float(d.delay)
	boat.load_state(d.boat)
	rope.load_state(d.rope,players)
	chain.is_done = boat.released
	chain.get_node("Grip").position.y = -0.34 if chain.is_done else -0.08
	var nz: Naresh = get_tree().current_scene.get("naresh")
	if is_instance_valid(nz):
		nz.bridge_load(d.orders)
	_apply()
