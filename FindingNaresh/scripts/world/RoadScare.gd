class_name RoadScare
extends Node3D
## Now and then something runs or rolls across the road in front of the car the van follows: it brakes as hard as it
## can, its tyres scream and leave black tracks, and whoever drives too close behind hits it (List 14, 37).
## Never near the nails or a jam. The animal gets away: it stops, looks at the car, then runs on over the field.

enum What { FOX, DEER, DOG, TYRE }

const EVERY := Vector2(70.0, 130.0)     ## s of driving behind somebody between two
const WORDS := {
	What.FOX: ["A fox! Did you see that?!", "Bloody fox!"],
	What.DEER: ["Whoa! A deer!", "Oh God, a deer!"],
	What.DOG: ["Whose dog is that?!", "Get off the road, dog!"],
	What.TYRE: ["Who lost a TYRE?!", "Where did that come from?!"],
}

var b                            ## LevelBuilder
var car: TrafficCar              ## the one that brakes
var thing: Node3D
var what := What.FOX
var count := 0
var _wait := 35.0
var _look := 0.0
var _t := 0.0
var _way := Vector3.RIGHT        ## across the road
var _mid := Vector3.ZERO         ## where it crosses that car's lane
var _x := 0.0                    ## m from there
var _legs: Array[Node3D] = []
var _tracks: Array[Node3D] = []
var _said := false


func _physics_process(delta: float) -> void:
	if thing != null:
		_run(delta)
		return
	if b == null or b.traffic == null:
		return
	_look += delta
	if _look < 0.25:
		return
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van != null and van.driver != null and van.linear_velocity.length() > 5.0:
		_wait -= _look
		if _wait <= 0.0:
			var c := ahead(van)
			if c != null:
				begin(c)
	_look = 0.0


## The car the van follows, if this is a place for it.
func ahead(van: Camper) -> TrafficCar:
	var best: TrafficCar = null
	var near := 60.0
	for c in TrafficCar._all:
		if not c.active or c is NailTruck or c.off_road() or c.spur != TrafficCar.Spur.NONE or c._turn >= 0.0 or c._over != 0 \
				or c.wreck != TrafficCar.Wreck.NONE or c.nails != null or c.speed < 6.0 or not c._pass.is_empty():
			continue
		var d := c._pos - van.global_position
		var on := d.dot(-van.global_basis.z)
		if on < 10.0 or on > near or c._heading.dot(-van.global_basis.z) < 0.8 or absf(d.dot(van.global_basis.x)) > 6.0:
			continue
		if (b.traffic as Traffic)._jam_near(int(c.progress), 90) or (NailStop._on_it(c) and (NailStop.pending or Roadworks.spilled) and absf(NailStop.along(c)) < 520.0):
			continue
		best = c
		near = on
	return best


func begin(c: TrafficCar, kind := -1) -> void:
	car = c
	count += 1
	what = (kind if kind >= 0 else randi() % What.size()) as What
	_wait = randf_range(EVERY.x, EVERY.y)
	_t = 0.0
	_said = false
	# it can just stop: its own way on, and a little
	var far := c.speed * c.speed / (2.0 * TrafficCar.HARD_BRAKE) + c.speed * 0.25 + c.body_half + 3.5
	var i := clampi(int(c.progress + far * c.direction / Route.SAMPLE_SPACING), 1, c.route.point_count() - 2)
	var f := c.route.forward(i) * float(c.direction)
	var left := Vector3(f.z, 0.0, -f.x).normalized()
	_mid = c.route.point(i) + left * c.lane_offset
	_way = left * (1.0 if randf() < 0.5 else -1.0)
	_x = -7.5
	thing = _make()
	add_child(thing)
	_put()
	thing.reset_physics_interpolation()
	c.scare = 2.4
	c.honk()
	Sfx.play3d("creak", c._pos, 6.0, 0.05, 2.2)      # the tyres
	print("[scare] %s crosses in front of %s, %.0f m ahead at %.1f m/s" % [What.keys()[what], c.name, far, c.speed])


func _run(delta: float) -> void:
	_t += delta
	var pace := {What.FOX: 8.0, What.DEER: 9.0, What.DOG: 7.0, What.TYRE: 5.5}[what] as float
	# in the lane it freezes and stares at the car, as animals do
	var stares := what != What.TYRE and _x > -0.6 and _x < 0.6 and _t < 2.0
	if not stares:
		_x += pace * delta
	_put()
	if what == What.TYRE:
		(thing.get_child(0) as Node3D).rotate_object_local(Vector3.UP, pace / 0.33 * delta)
	else:
		for k in _legs.size():
			_legs[k].rotation.x = 0.0 if stares else sin(_t * 22.0 + PI * float(k % 2)) * 0.7
	if is_instance_valid(car):
		if car.speed > 1.0 and car.scare > 0.0:
			_mark()
		elif not _said and _t > 0.8:
			_said = true
			CarBubble.say(car, (WORDS[what] as Array).pick_random(), 3.5)
	if absf(_x) > 45.0 or _t > 12.0:
		thing.queue_free()
		thing = null
		_legs.clear()


func _put() -> void:
	var p := _mid + _way * _x
	p.y = Landscape.ground(p.x, p.z) if absf(_x) > 4.0 + car_side() else _mid.y + 0.05
	thing.global_transform = Transform3D(Basis.looking_at(_way, Vector3.UP), p)
	if what != What.TYRE and _x > -0.6 and _x < 0.6 and _t < 2.0 and is_instance_valid(car):
		thing.get_node("Head").look_at(car._pos + Vector3.UP, Vector3.UP)
	elif what == What.DEER:
		thing.position.y += absf(sin(_t * 7.0)) * 0.35


func car_side() -> float:
	return 2.4


## Black rubber behind both wheels; the snow takes it back after a while.
func _mark() -> void:
	var back := car._pos - car._heading * car.body_half * 0.6
	if not _tracks.is_empty() and _tracks.back().global_position.distance_to(back) < 0.8:
		return
	var n := Node3D.new()
	add_child(n)
	n.global_transform = Transform3D(car.global_basis, back + Vector3.UP * 0.03)
	for s: float in [-0.7, 0.7]:
		n.add_child(Build.box(Vector3(0.2, 0.012, 0.95), ToonMat.make(Color(0.05, 0.05, 0.05), 0.0), Vector3(s, 0, 0)))
	_tracks.append(n)
	if _tracks.size() > 30:
		_tracks.pop_front().queue_free()


# --- development blocks ------------------------------------------------------------------

func _make() -> Node3D:
	var n := Node3D.new()
	n.name = "Crosses"
	var dark := ToonMat.make(Color(0.10, 0.10, 0.10))
	if what == What.TYRE:
		var w := Build.cyl(0.33, 0.22, dark, Vector3(0, 0.33, 0), Vector3(0, 0, 90))
		w.add_child(Build.cyl(0.17, 0.24, ToonMat.make(Color(0.75, 0.75, 0.75))))
		w.add_child(Build.box(Vector3(0.1, 0.25, 0.3), ToonMat.make(Color(0.9, 0.9, 0.9))))      # so its rolling shows
		n.add_child(w)
		return n
	# size, coat, leg length: the fox low with a brush, the deer tall with antlers, the dog in between
	var big: float = {What.FOX: 0.7, What.DEER: 1.45, What.DOG: 0.85}[what]
	var leg: float = {What.FOX: 0.3, What.DEER: 0.85, What.DOG: 0.42}[what]
	var coat := ToonMat.make({What.FOX: Color(0.78, 0.10, 0.08), What.DEER: Color(0.30, 0.30, 0.30), What.DOG: Color(0.12, 0.12, 0.12)}[what])
	var pale := ToonMat.make(Color(0.92, 0.92, 0.92))
	n.add_child(Build.box(Vector3(0.32, 0.36, 1.0) * big, coat, Vector3(0, leg + 0.15 * big, 0)))
	for k in 4:
		var hip := Node3D.new()
		hip.position = Vector3(0.11 * big * (1 if k in [0, 3] else -1), leg, 0.38 * big * (-1 if k < 2 else 1))
		hip.add_child(Build.box(Vector3(0.09 * big, leg, 0.09 * big), coat, Vector3(0, -leg * 0.5, 0)))
		n.add_child(hip)
		_legs.append(hip)
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, leg + (0.75 if what == What.DEER else 0.42) * big, -0.6 * big)
	head.add_child(Build.box(Vector3(0.24, 0.24, 0.28) * big, coat))
	head.add_child(Build.box(Vector3(0.12, 0.11, 0.2) * big, pale, Vector3(0, -0.05, -0.22) * big))
	for s: float in [-1.0, 1.0]:
		head.add_child(Build.box(Vector3(0.06, 0.16, 0.04) * big, coat, Vector3(0.08 * s, 0.18, 0.05) * big))
		if what == What.DEER:
			head.add_child(Build.box(Vector3(0.03, 0.36, 0.03) * big, pale, Vector3(0.13 * s, 0.32, 0.06) * big, Vector3(0, 0, -22.0 * s)))
	n.add_child(head)
	if what == What.DEER:
		n.add_child(Build.box(Vector3(0.16, 0.5, 0.18) * big, coat, Vector3(0, leg + 0.45 * big, -0.5 * big), Vector3(-15, 0, 0)))
	n.add_child(Build.box(Vector3(0.12, 0.12, 0.5 if what == What.FOX else 0.18) * big, pale if what == What.DEER else coat, Vector3(0, leg + 0.25 * big, 0.68 * big)))
	return n
