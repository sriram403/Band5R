extends Node3D

# Road centre at the truck, from the coast spline. North is -Z.
const SITE := Vector3(1654, 2.13, -680)
var concrete := ToonMat.make(Color("878482"))
var iron := ToonMat.make(Color("253849"))
var ochre := ToonMat.make(Color("ffb42e"))
var chalk := ToonMat.make(Color("f5e9cf"))
var teal := ToonMat.make(Color("197687"))
var rust := ToonMat.make(Color("b64b37"))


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
		add_child(bay)
	_shed()
	_trawler(36, 9, teal)
	_trawler(65, -9, rust)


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


func _shed() -> void:
	for x in [7,22]:
		for z in [17,30]:
			add_child(Build.solid_box(Vector3(0.3,4.6,0.3),iron,Vector3(x,2.3,z)))
	add_child(Build.box(Vector3(16.8,0.28,15),teal,Vector3(14.5,4.6,23.5)))
	add_child(Build.box(Vector3(15.4,0.95,0.2),iron,Vector3(14.5,4.07,30)))
	add_child(Build.label3d("HARBOUR   /   AXLE  WORKS",Vector3(14.5,4.05,30.12),Vector3.ZERO,0.55))
	add_child(Build.box(Vector3(0.2,0.95,13),iron,Vector3(7,4.07,23.5)))
	add_child(Build.label3d("AXLE  WORKS",Vector3(6.88,4.05,23.5),Vector3(0,-90,0),0.55))
	for p in [Vector3(26,0,22),Vector3(28,0,23),Vector3(26,0.85,22),Vector3(45,0,-19),Vector3(45,0,-21)]:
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
