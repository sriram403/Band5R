extends Node3D

# Road centre at the truck, from the coast spline. North is -Z.
const SITE := Vector3(1654, 2.13, -680)
var concrete := ToonMat.make(Color("878482"))
var iron := ToonMat.make(Color("253849"))
var ochre := ToonMat.make(Color("ffb42e"))
var chalk := ToonMat.make(Color("f5e9cf"))
var teal := ToonMat.make(Color("197687"))
var rust := ToonMat.make(Color("b64b37"))

const SEAT := 1.12 # hoist height with the rear tyres on the 85 cm pads
const TURN := -1.48
var supported := false
var guide := 0.0
var last_guide_frame := -1
var helm := Node3D.new()
var _fresh := {}                 # crane and harbour as first built
var _box_home: Array[Transform3D] = []
@onready var machine: Node3D = $HarbourCrane


# Stamp only this inlet, before the shared terrain mesh and heightmap are made.
static func excavate(n: int, origin: float, step: float, heights: PackedFloat32Array) -> void:
	for j in range(maxi(0, roundi((-725-origin)/step)), mini(n, roundi((-635-origin)/step)+1)):
		var z := absf(origin + j * step - SITE.z)
		for i in range(maxi(0, roundi((1640-origin)/step)), mini(n, roundi((1780-origin)/step)+1)):
			var x := origin + i * step
			var k := j*n+i
			if x >= 1665 and z <= 20:
				heights[k] = -6.0
			elif x < 1650 and z <= 12:
				heights[k] = SITE.y - 0.07
			elif x >= 1660 and x <= 1755 and z <= 35:
				heights[k] = SITE.y - 0.12


func _init() -> void:
	name = "FishingHarbour"
	position = SITE
	_quays()
	_bluff()
	var crane := preload("res://scripts/world/HarbourCrane.gd").new()
	crane.name = "HarbourCrane"
	crane.position = Vector3(-2.8, 0, 9)
	add_child(crane)
	for light in [false, true]:
		var bay := preload("res://scripts/world/Workshop.gd").new()
		bay.name = "CartBay" if light else "Workshop"
		bay.light_cart = light
		bay.position = Vector3(9 if light else 15.5, 0, 26)
		# Leave a clear diagonal from the axle handle back to the road.
		if light and not Plant.on("harbour_block_return"):
			bay.position.z = 28.5
		var z := 21.8 if light else 18.72
		for point in [Vector3(bay.position.x, 0, z + 1.4), Vector3(bay.position.x, 0, z),
				Vector3(5.6, 0, z), Vector3(3, 0, 18.72), Vector3(0, 0, 14),
				Vector3(0, 0, 7), Vector3(-1.71, 0, 4), Vector3(-1.71, 0, 0)]:
			bay.route.append(point - bay.position)
		bay.winch.obstruction = _snag.bind(bay)
		add_child(bay)
	_shed()
	_trawler(36, 9, teal)
	_trawler(65, -9, rust)
	var bench := preload("res://scripts/world/TogetherSeat.gd").new()
	bench.name = "TogetherSeat"
	bench.position = Vector3(25, 0, 19)
	add_child(bench)
	var bird := preload("res://scripts/world/Kingfisher.gd").new()
	bird.name = "Kingfisher"
	bird.position = Vector3(25, 0, 0)
	add_child(bird)
	var basket := preload("res://scripts/world/PersonnelBasket.gd").new()
	basket.name = "PersonnelBasket"
	basket.position = Vector3(34, 0, 21)
	add_child(basket)
	var life := preload("res://scripts/world/HarbourLife.gd").new()
	life.name = "HarbourLife"
	add_child(life)
	for i in 2:
		var crate := Crate.new()
		crate.name = "FishBox%d" % i
		crate.position = Vector3(24.6 + _box_offset() + i * 0.8, 0.05, 22.7 + i * 0.2)
		add_child(crate)


func _ready() -> void:
	machine.transfer = self
	add_child(Build.box(Vector3(2.6, 0.025, 0.12), ochre, Vector3(-1.71, 0.02, 0)))
	add_child(Build.label3d("II", Vector3(-3.22, 0.045, 0), Vector3(-90, 0, 0), 0.42))
	# A ground control by the intact front axle. It stays put as the tail swings.
	var control := Build.interact_area(Vector3(0.95, 1.45, 0.55), Vector3(2.2, 0.88, 2.05),
			"Hold to guide the truck", func(_p): pass, "Guide")
	control.set_meta("blocked_fn", _guide_issue)
	control.set_meta("hold_fn", _guide)
	add_child(control)
	control.add_child(Build.box(Vector3(0.17, 1.05, 0.18), iron, Vector3(0, -0.36, 0)))
	control.add_child(Build.box(Vector3(0.7, 0.12, 0.48), iron, Vector3(0, -0.82, 0)))
	add_child(Build.box(Vector3(0.065, 0.065, 2.05), rust, Vector3(2.2, 0.05, 1.025)))
	add_child(Build.cyl(0.09, 0.5, iron, Vector3(2.2, 0.25, 0)))
	control.add_child(Build.label3d("GUIDE", Vector3(0, -0.17, 0.11), Vector3.ZERO, 0.14))
	control.add_child(helm)
	helm.position = Vector3(0, 0.27, 0.1)
	helm.add_child(Build.cyl(0.31, 0.12, teal, Vector3.ZERO, Vector3(90, 0, 0)))
	helm.add_child(Build.box(Vector3(0.1, 0.54, 0.08), ochre, Vector3(0, 0, 0.08)))
	helm.add_child(Build.cyl(0.055, 0.17, iron, Vector3(0, 0.22, 0.17), Vector3(90, 0, 0)))
	# As first built, before any save is applied: what reset() goes back to.
	add_to_group("fishing_harbour")
	_fresh = {"crane": machine.checkpoint(), "transfer": checkpoint()}
	for i in 2:
		_box_home.append((get_node("FishBox%d" % i) as Node3D).transform)


## F1 (Puzzles, or a story jump to the harbour or before): back to how you
## first find it. The same order as a load: winches, crane, then the rest.
func reset() -> void:
	if Plant.on("harbour_no_reset"):
		return
	var boot := get_tree().current_scene
	for p: PlayerRig in boot.players:
		if p.crane == machine:
			p.set_crane_cab(null, p.global_transform, true)
	$TogetherSeat.clear_seats()
	$PersonnelBasket.clear_seats()
	for bay: Node3D in [$Workshop, $CartBay]:
		bay.winch.amount = 0.0
		bay.winch._moved()      # the trolley, is_done and the stops follow
		bay.platform.reset_physics_interpolation()
	machine.restore_checkpoint(_fresh.crane, boot.players)
	$HarbourLife.listener.back_to_post()
	restore_checkpoint(_fresh.transfer)
	last_guide_frame = -1
	# by name from the world: a box that rode on the van's rack hangs there now
	for i in 2:
		var crate := boot.world.find_child("FishBox%d" % i, true, false) as Carryable
		if crate != null:
			crate.put_back(global_transform * (_box_home[i] as Transform3D))
	var nz: Naresh = boot.naresh
	if nz != null and is_instance_valid(nz):
		if nz.state == Naresh.State.TAKEN and nz.taken_near == Naresh.SIGNAL_DECK:
			nz.riding_basket = false
			nz.taken_near = ""
			nz.state = Naresh.State.IDLE
		nz.bird_walk = 0.0
		nz.bird_after_work = false
		nz.watching_bird = false
		nz.rail_cooldown = -1.0


func _snag(mark: float, bay: Node3D) -> String:
	if supported and not bay.light_cart:
		return "The truck is resting on the trolley"
	if mark <= bay.winch.amount:
		if not bay.light_cart and bay.winch.is_done and machine.lift < SEAT + 0.08:
			return "Lift the truck clear of the pads"
		return ""
	var other: Node3D = $Workshop if bay.light_cart else $CartBay
	# Leave room at the fork for the first cart to back out.
	if other.remaining() < 23.0 and bay.remaining() <= 23.1:
		return "Return the other cart to the shed"
	if bay.remaining() > 2.55:
		return ""
	if bay.light_cart:
		return "350 kg cart cannot take 2150 kg"
	if machine.attached != machine.truck or machine.lift < SEAT + 0.08:
		return "Raise the rear above 1.2 m"
	return ""


func lower_limit() -> float:
	if $Workshop.winch.is_done:
		return SEAT
	return SEAT + 0.08 if $Workshop.remaining() < 2.55 else 0.0


func _guide_issue() -> String:
	if guide >= 1.0:
		return "At the end of the turn"
	if not supported:
		return "No weight on the axle trolley"
	if machine.attached == machine.truck:
		return "Unclip the rear sling"
	return ""


func _guide(_p: PlayerRig, dt: float) -> void:
	if _guide_issue() != "" or last_guide_frame == Engine.get_physics_frames():
		return
	last_guide_frame = Engine.get_physics_frames()
	guide = minf(1.0, guide + dt / 6.0)
	machine.truck.rotation.y = TURN * guide
	_steer()
	if guide == 1.0:
		Sfx.play3d("bong", $Guide.global_position, -6.0)


func _steer() -> void:
	helm.rotation.z = guide * TAU * 2.0
	var truck: Node3D = machine.truck
	var rear := machine.position + truck.transform * Vector3(-4, 0, 0)
	var platform: Node3D = $Workshop.platform
	platform.transform = Transform3D(Basis(Vector3.UP, -PI / 2 + TURN * guide),
			Vector3(rear.x, 0, rear.z) - $Workshop.position)
	for wheel in $Workshop.wheels:
		wheel.rotation.z = ($Workshop.route_length - TURN * guide * 4.0) / $Workshop.TYRE


func checkpoint() -> Dictionary:
	return {"supported": supported, "guide": guide, "life": $HarbourLife.checkpoint()}


func restore_checkpoint(data: Dictionary) -> void:
	$HarbourLife.restore_checkpoint(data.get("life", {}))
	supported = data.get("supported", false)
	guide = data.get("guide", 0.0)
	helm.rotation.z = guide * TAU * 2.0
	if supported:
		_steer()
		$Workshop.platform.reset_physics_interpolation()


func _quays() -> void:
	# The head wall and two unloading aprons meet at the road shoulder.
	add_child(Build.solid_box(Vector3(5, 8, 30), concrete, Vector3(6.5,-4,0)))
	add_child(Build.solid_box(Vector3(10, 0.6, 15), concrete, Vector3(-9,-0.3,0)))
	_rail(Vector3(4.7,0,0), 30, 0)
	for side in [-1,1]:
		add_child(Build.solid_box(Vector3(100,8,20), concrete, Vector3(54,-4,side*25)))
		_rail(Vector3(54.35,0,side*15.35), 99.3, 90)
		_rail(Vector3(103.6,0,side*25), 20, 0)
		for x in [21, 31, 42, 57, 72, 91]:
			var at := Vector3(x,0,side*16.25)
			add_child(Build.solid_cyl(0.31,0.82,iron,at+Vector3.UP*0.41))
			add_child(Build.cyl(0.39,0.14,ochre,at+Vector3.UP*0.84))
			add_child(Build.cyl(0.6,0.45,iron,Vector3(x,-2.8,side*14.9),Vector3(90,0,0)))
	# Concrete kerbs on the landward drop to the beach.
	for side in [-1,1]:
		_rail(Vector3(67,0,side*34.65), 74, 90)


func _rail(at: Vector3, length: float, yaw: float) -> void:
	var rail := Node3D.new()
	rail.position = at
	rail.rotation_degrees.y = yaw
	add_child(rail)
	rail.add_child(Build.solid_box(Vector3(0.36,0.62,length),concrete,Vector3.UP*0.31))
	rail.add_child(Build.solid_box(Vector3(0.14,0.15,length),ochre,Vector3.UP*1.07))
	var count := ceili(length/2.8)
	for i in count+1:
		rail.add_child(Build.box(Vector3(0.12,0.55,0.12),iron,Vector3(0,0.83,length*(float(i)/count-0.5))))


func _bluff() -> void:
	# The cut bends around the crane's loading bay. Its far end runs into the woods.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1281
	for x in range(-22,-130,-10):
		_rock(Vector3(x,-2,rng.randf_range(-3,3)),Vector3(13,rng.randf_range(10,20),16),rng)
	for p in [Vector3(-13,-1,-10), Vector3(-12,-2,13), Vector3(-14,-2,23),
			Vector3(-16,-2,34), Vector3(-18,-3,38), Vector3(-15,-1,-24), Vector3(-17,-2,-32)]:
		_rock(p,Vector3(8,10,8),rng)
	# Retaining wall behind the ice loading bay. Its end leaves a footpath by the broken axle.
	add_child(Build.solid_box(Vector3(10,4,3),concrete,Vector3(-9.85,1,-3.3)))
	for i in 6:
		add_child(Build.box(Vector3(0.04,0.28,0.23),ochre,Vector3(-4.83,1.05,-2.04-i*0.46),Vector3(25,0,0)))


func _rock(at: Vector3, size: Vector3, rng: RandomNumberGenerator) -> void:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 7
	mesh.rings = 4
	mesh.radius = 1
	mesh.height = 2
	var points := mesh.get_faces()
	for i in points.size():
		points[i] *= size
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	var body := StaticBody3D.new()
	body.position = at
	body.rotation.y = rng.randf_range(-0.38,0.38)
	var shape := CollisionShape3D.new()
	shape.shape = hull
	body.add_child(shape)
	var mat := ToonMat.make(Color("685d56").lightened(rng.randf_range(0,0.23)))
	body.add_child(Build.node(mesh,mat,Transform3D(Basis.from_scale(size),Vector3.ZERO)))
	add_child(body)


# Keep the basket-to-workshop aisle open for a follower cutting the corner.
func _box_offset() -> float:
	return 0.0 if Plant.on("harbour_box_trap") else 13.0


func _shed() -> void:
	for x in [7,22]:
		for z in [17,30]:
			add_child(Build.solid_box(Vector3(0.3,4.6,0.3),iron,Vector3(x,2.3,z)))
	add_child(Build.box(Vector3(16.8,0.28,15),teal,Vector3(14.5,4.6,23.5)))
	add_child(Build.box(Vector3(15.4,0.95,0.2),iron,Vector3(14.5,4.07,30)))
	add_child(Build.label3d("HARBOUR   /   AXLE  WORKS",Vector3(14.5,4.05,30.12),Vector3.ZERO,0.55))
	add_child(Build.box(Vector3(0.2,0.95,13),iron,Vector3(7,4.07,23.5)))
	add_child(Build.label3d("AXLE  WORKS",Vector3(6.88,4.05,23.5),Vector3(0,-90,0),0.55))
	var x_box := 26.0 + _box_offset()
	for p in [Vector3(x_box,0,22),Vector3(x_box+2,0,23),Vector3(x_box,0.85,22),Vector3(45,0,-19),Vector3(45,0,-21)]:
		add_child(Build.solid_box(Vector3(1.6,0.85,1.2),teal,p+Vector3.UP*0.425))
		add_child(Build.box(Vector3(1.68,0.14,1.28),chalk,p+Vector3.UP*0.76))


func _trawler(x: float, z: float, paint: Material) -> void:
	var boat := Node3D.new()
	boat.position = Vector3(x,Landscape.SEA_Y-SITE.y,z)
	add_child(boat)
	boat.add_child(Build.box(Vector3(14,2.4,4.2),paint,Vector3.UP*0.25))
	boat.add_child(Build.box(Vector3(14.2,0.24,4.35),chalk,Vector3.UP*1.45))
	boat.add_child(Build.box(Vector3(4,2.5,3.4),chalk,Vector3(-2,2.8,0)))
	boat.add_child(Build.box(Vector3(4.1,0.85,3.5),iron,Vector3(-2,3.4,0)))
	boat.add_child(Build.box(Vector3(4.6,0.23,3.9),paint,Vector3(-2,4.14,0)))
	boat.add_child(Build.cyl(0.1,7,iron,Vector3(1,5,0)))
	boat.add_child(Build.box(Vector3(1.65,0.85,0.08),ochre,Vector3(1.8,8,0)))
	for side in [-1,1]:
		boat.add_child(Build.cyl(0.08,6.4,iron,Vector3(3.8,4.4,side*1.7),Vector3(0,0,-24)))
	boat.add_child(Build.cyl(0.09,3.6,iron,Vector3(5.1,7.3,0),Vector3(90,0,0)))
