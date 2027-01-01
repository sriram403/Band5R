extends Node3D

## What a crash does to the van (the user, 2026-12-23: careless driving has to
## show). The Camper adds this as a child. A hit leaves small scratches and
## breaks parts: a lamp goes dark, a mirror or the bumper hangs loose. How much
## follows the speed and the weight of what it met: a car is minor (a part, a
## leak at most), a truck major (the whole corner, both leaks). Leaks drip,
## leave a trail on the road and a puddle where the van stands. Parts and leaks
## are mended by hand with a roll of tape (items/TapeRoll.gd), nothing else.
## The story's own split hose is `camper.coolant_leak`; a crash never touches it and tape does not mend it: that takes coolant (the user, 2026-12-26).

const TOUCH := 2.8              ## m/s (10 km/h): less than this leaves nothing
const MEDIUM := 5.5             ## m/s: a leak
const HEAVY := 12.0             ## m/s: both leaks and a lamp
const FUEL_PER_S := 1.0 / 12.0  ## L a second out of the fuel line
const FUEL_HOLE := 6.0          ## L: the hole is above these last ones
const COOLANT_PER_S := 0.004    ## 0..1 of the cooling system a second
const COOLANT_HOLE := 0.45      ## what stays below the split: hot, but it still drives
const CAR_KG := 1250.0          ## what the speeds above are meant for
const TRUCK_KG := 2500.0        ## from here on a hit is a major one; below it never is
const TAPE_S := 4.0             ## s of holding to wrap it
const WRAPS := 5
const SPOTS := 110              ## drips on the ground, the oldest used again
const SPOT_EVERY := 1.1         ## m driven between two drips of the trail
const PUDDLE := 0.85            ## m, as wide as a puddle gets
const HOSE := Vector3(0.64, 0.68, -4.085)      ## in the body's frame: out in the open, in front of the bumper (List 15)
const PIPE := Vector3(-1.10, 0.60, 0.75)
const COOLANT_COL := Color(0.80, 0.07, 0.10)
const FUEL_COL := Color(0.05, 0.05, 0.06)

enum Leak { NONE, OPEN, TAPED }
enum { LAMP_L, LAMP_R, MIRROR_L, MIRROR_R, BUMPER, TAIL_L, TAIL_R }

## A part that can break off its mounts: 0 whole, 1 broken, 2 taped back.
class Part:
	var name := ""
	var state := 0
	var taped := 0.0
	var at := Vector3.ZERO            ## in the body's frame
	var nodes: Array[Node3D] = []
	var home: Array[Transform3D] = []
	var pivot := Vector3.ZERO
	var hang := Basis.IDENTITY        ## how it hangs when broken
	var askew := Basis.IDENTITY       ## how it sits when taped
	var shards: Node3D = null         ## what shows of a lamp without its glass
	var tape: Array[Node3D] = []
	var area: Area3D = null

## One leaking place: 0 the coolant hose, 1 the fuel line.
class Hole:
	var state := Leak.NONE
	var taped := 0.0                  ## s of tape wound on so far
	var at := Vector3.ZERO
	var root: Node3D
	var wraps: Array[Node3D] = []
	var drip: CPUParticles3D
	var area: Area3D
	var last := Vector3.INF           ## where its last spot fell
	var puddle := -1                  ## the spot growing under the standing van
	var size := 0.0
	var flow: AudioStreamPlayer3D     ## its running and dripping, heard from where it is

var camper: Camper
var holes: Array[Hole] = []
var hits: Array = []                 ## [level, x, y, z] of each visible dent (saved)
var parts: Array[Part] = []
var seep := false                    ## at home the open hose keeps dripping, however low it is
var last_hit := 0.0                  ## m/s of the last one (tests, the log)
var _dents: Node3D
var _bumper: Node3D = null           ## scratches on the nose sit on it and hang with it
var _marks: Array[Node3D] = []
var _steam: CPUParticles3D
var _spots: MultiMesh
var _spot_n := 0
var _v1 := Vector3.ZERO              ## the van's speed one, two and three ticks ago
var _v2 := Vector3.ZERO
var _v3 := Vector3.ZERO
var _rest := 2.0                     ## s before the next hit counts
var _spot_t := 0.0
var _warn: LeakWarning                ## the sign on the back door and the lamp on the dash


func _init() -> void:
	name = "VanDamage"


func _ready() -> void:
	camper = get_parent() as Camper
	# enough to know whether the hull touched something; no signals needed
	camper.max_contacts_reported = maxi(camper.max_contacts_reported, 4)
	_dents = Node3D.new()
	_dents.name = "Dents"
	camper._body_root.add_child(_dents)
	_build_hole(HOSE, COOLANT_COL, "CoolantLeak", Vector3(0.64, -0.04, -4.14), Vector3(0.64, 0.62, 0.56))
	_build_hole(PIPE, FUEL_COL, "FuelLeak", Vector3(-1.38, -0.02, 0.75), Vector3(0.7, 0.54, 0.7))
	_build_parts()
	_build_steam()
	_build_spots()
	_warn = LeakWarning.build(camper)


# --- being hit

func _physics_process(delta: float) -> void:
	_rest -= delta
	var v := camper.linear_velocity
	if _rest <= 0.0 and not camper.freeze:
		var dv := v - _v3
		var flat := Vector2(dv.x, dv.z).length()
		# a landing or a bump is mostly up and down; a stop put in by hand
		# (a teleport, a reset) touches nothing
		if flat > TOUCH and flat > absf(dv.y) * 1.2 and _touching():
			var kg := _hitter_kg()
			var away := camper.global_basis.inverse() * -dv
			away.y = 0.0
			var k := minf(1.12 / maxf(absf(away.x), 0.001), 2.9 / maxf(absf(away.z), 0.001))
			struck(flat, away * k, kg)
	_v3 = _v2
	_v2 = _v1
	_v1 = v
	_leak(delta, v.length())


## Does the hull touch anything but a person or a thing one carries?
func _touching() -> bool:
	var st := PhysicsServer3D.body_get_direct_state(camper.get_rid())
	if st == null:
		return false
	for i in st.get_contact_count():
		var o := st.get_contact_collider_object(i)
		if not (o is CharacterBody3D or o is Carryable):      # nor a can rolling about in the back
			return true
	return false


## The weight of what the hull touches; 0 for a wall, a tree, the ground.
func _hitter_kg() -> float:
	var st := PhysicsServer3D.body_get_direct_state(camper.get_rid())
	if st == null:
		return 0.0
	var kg := 0.0
	for i in st.get_contact_count():
		var o := st.get_contact_collider_object(i)
		if o is CharacterBody3D or o is Carryable or o == null:
			continue
		if "mass_kg" in o:
			kg = maxf(kg, float(o.get("mass_kg")))
		elif o is RigidBody3D:
			kg = maxf(kg, (o as RigidBody3D).mass)
	return kg


## The vehicle nearest to the van: a caller that names no weight is the one touching it.
func _nearest_kg() -> float:
	var best := 11.0
	var kg := CAR_KG
	for n in get_tree().get_nodes_in_group("traffic_car"):
		var d := (n as Node3D).global_position.distance_to(camper.global_position)
		if d < best and "mass_kg" in n:
			best = d
			kg = float(n.get("mass_kg"))
	return kg


## A hit felt by the van or told by a car: `speed` m/s closing, where in the
## van's frame, `kg` how heavy the other one is (left out: found; 0: a wall).
func struck(speed: float, local_point: Vector3, kg := -1.0) -> void:
	if _rest > 0.0:
		return
	hit(speed, local_point, _nearest_kg() if kg < 0.0 else kg)


## 0 nothing, 1 scratches and at most one small part, 2 also a leak, 3 the whole corner.
static func level_of(speed: float, kg: float) -> int:
	if speed < TOUCH:
		return 0
	if kg > 0.0:
		speed *= clampf(sqrt(kg / CAR_KG), 0.4, 2.0)
	var level := 1 if speed < MEDIUM else 2 if speed < HEAVY else 3
	if kg >= TRUCK_KG:
		return maxi(level, 2)
	return level if kg <= 0.0 else mini(level, 2)


func hit(speed: float, local_point: Vector3, kg := CAR_KG) -> void:
	var level := level_of(speed, kg)
	if level == 0:
		return
	_rest = 0.7
	last_hit = speed
	var at := _on_skin(local_point)
	var front := at.z < -2.9
	var rear := at.z > 2.9
	print("[crash] the van was hit at %.1f m/s by %.0f kg, level %d, at %s" % [speed, kg, level, at])
	var where := camper._body_root.global_transform * at
	match level:
		1:
			Sfx.play3d("hit_metal", where, 2.0)
			Sfx.play3d("glass", where, -12.0)
		2:
			Sfx.play3d("hit_metal_heavy", where, 5.0)
			Sfx.play3d("bang", where, 1.0)
		_:
			Sfx.play3d("bang", where, 7.0)
			Sfx.play3d("hit_metal_heavy", where, 5.0)
			Sfx.play3d("glass", where, 2.0)
	if hits.size() < 10:
		var h := [level, at.x, at.y, at.z]
		hits.append(h)
		_build_scratches(h)
	# the parts nearest to it give way
	var left := at.x < 0.0
	if front:
		_break(LAMP_L if left else LAMP_R)
		if level == 3 or (level == 2 and (kg >= TRUCK_KG or speed >= HEAVY)):
			_break(BUMPER)
		if level == 3:
			_break(LAMP_R if left else LAMP_L)
			_break(MIRROR_L if left else MIRROR_R)
	elif rear:
		_break(TAIL_L if left else TAIL_R)
		if level == 3:
			_break(TAIL_R if left else TAIL_L)
	elif at.z < 0.0 or level == 3:
		_break(MIRROR_L if left else MIRROR_R)
	if level == 3 or (level == 2 and front):
		_open(0)
	if level == 3 or (level == 2 and not front):
		_open(1)


const MALLET := 9                 ## a hit's level: an angry driver's rubber mallet (HitStop)


## One swing of a rubber mallet: a small dent in the side, nothing breaks.
func mallet(local_point: Vector3) -> void:
	var at := Vector3(1.188 if local_point.x >= 0.0 else -1.188, 1.0, clampf(local_point.z, -2.6, 2.3))
	Sfx.play3d("bang", camper._body_root.global_transform * at, 3.0)
	print("[hit] the mallet dents the van at %s" % at)
	if hits.size() < 14:
		var h := [MALLET, at.x, at.y, at.z]
		hits.append(h)
		_build_scratches(h)


## A shallow round bowl: the shadow in it, its lit lower rim.
func _build_mallet_dent(at: Vector3) -> void:
	var n := Node3D.new()
	n.name = "MalletDent"
	n.position = at
	n.rotation.y = PI * 0.5 * signf(at.x)
	_dents.add_child(n)
	_marks.append(n)
	for k in 3:
		var g := 0.46 - 0.13 * k
		n.add_child(Build.cyl(0.15 - 0.042 * k, 0.008 + 0.004 * k, ToonMat.make(Color(g, g, g + 0.02), 0.0, 0.6), Vector3(0, 0.010 * k, 0), Vector3(90, 0, 0), 18, "Bowl"))
	for k in 5:
		var a := deg_to_rad(-150.0 + 30.0 * k)
		n.add_child(Build.box(Vector3(0.085, 0.014, 0.014), ToonMat.make(Color(0.93, 0.93, 0.94), 0.0, 0.3),
			Vector3(cos(a) * 0.152, sin(a) * 0.152, 0.004), Vector3(0, 0, rad_to_deg(a) + 90.0), "Rim"))


## The nearest place on the bodywork, in the body's frame.
func _on_skin(p: Vector3) -> Vector3:
	if p.z < -2.4:
		return Vector3(clampf(p.x, -0.95, 0.95), 0.76, -3.935)
	if p.z > 2.5:
		return Vector3(clampf(p.x, -0.95, 0.95), 1.0, 2.995)
	return Vector3(1.188 if p.x >= 0.0 else -1.188, 1.10, clampf(p.z, -2.6, 2.3))


## A few thin scratches where it touched, none longer than a hand.
func _build_scratches(h: Array) -> void:
	var at := Vector3(float(h[1]), float(h[2]), float(h[3]))
	if int(h[0]) == MALLET:
		_build_mallet_dent(at)
		return
	var bare := ToonMat.make(Color(0.70, 0.72, 0.75), 0.0, 0.3)
	var n := Node3D.new()
	n.name = "Scratches"
	var on := _dents
	n.position = at
	# its own +Z looks out of the bodywork
	if absf(at.z) < 2.9:
		n.rotation.y = PI * 0.5 * signf(at.x)
	elif at.z < 0.0:
		n.rotation.y = PI
		if _bumper != null:
			on = _bumper
			n.position = at - parts[BUMPER].home[0].origin
	on.add_child(n)
	_marks.append(n)
	var tilt := -1.0 if hits.size() % 2 == 0 else 1.0
	for k in 2 + int(h[0]):
		n.add_child(Build.box(Vector3(0.20 - k * 0.028, 0.006, 0.008), bare,
			Vector3(k * 0.035 * tilt, 0.045 - k * 0.024, 0.0), Vector3(0, 0, tilt * (7.0 + k * 2.0)), "Scratch"))


# --- parts that break

func _build_parts() -> void:
	var root := camper._body_root
	for k in 7:
		var p := Part.new()
		p.name = ["headlamp", "headlamp", "mirror", "mirror", "bumper", "tail lamp", "tail lamp"][k]
		parts.append(p)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		_lamp_part(parts[LAMP_L + i], camper._lamp_faces[i], -1.0, 0.19, Vector3(0.42, 0.42, 0.20), 0.15)
		_lamp_part(parts[TAIL_L + i], camper._tail_faces[i], 1.0, 0.075, Vector3(0.40, 0.34, 0.40), 0.18)
		var m := parts[MIRROR_L + i]
		var way: VanMirrors.Arm = camper.mirrors.arms[i]
		for c in way.pieces:
			m.nodes.append(c)
		m.pivot = way.foot
		m.at = Vector3(s * 1.28, 1.72, way.foot.z)      # where it hangs then
		m.hang = way.hang
		m.askew = Basis(Vector3.BACK, -s * deg_to_rad(5.0))
		for t in 3:
			m.tape.append(_strip(Vector3(0.036, 0.066, 0.066), way.foot + way.along * (0.02 + t * 0.032), Vector3(5.0 * t - 5.0, 0, 0)))
		_part_area(m, Vector3(0.28, 0.62, 0.55), Vector3(s * 1.31, 1.66, way.foot.z))      # no further out than eyes come: a ray does not see a box it starts in
	var b := parts[BUMPER]
	for c in root.get_node("Shell").get_children():
		if c is MeshInstance3D and is_equal_approx((c as MeshInstance3D).visibility_range_end, Camper.LOOSE_PART):
			if String(c.name).begins_with("Bumper"):
				_bumper = c
				b.nodes.push_front(c)
			else:
				b.nodes.append(c)
	b.pivot = Vector3(1.0, 0.74, -3.80)
	b.at = Vector3(-0.75, 0.66, -3.95)
	b.hang = Basis(Vector3.BACK, deg_to_rad(10.0)) * Basis(Vector3.UP, deg_to_rad(-3.0))   # the left end down and out
	b.askew = Basis(Vector3.BACK, deg_to_rad(1.6))
	for x in [-0.72, -0.62]:
		b.tape.append(_strip(Vector3(0.075, 0.36, 0.30), Vector3(x, 0.74, -3.80), Vector3(0, 0, 4.0 if x < -0.7 else -5.0)))
	_part_area(b, Vector3(0.95, 0.50, 0.60), Vector3(-0.68, 0.60, -4.16))
	for p in parts:
		for n in p.nodes:
			p.home.append(n.transform)
		_set_part(p, 0)


func _strip(size: Vector3, at: Vector3, rot: Vector3) -> Node3D:
	var n := Build.box(size, ToonMat.make(Color(0.90, 0.90, 0.91), 0.004), at, rot, "Tape")
	n.visible = false
	camper._body_root.add_child(n)
	return n


## A lamp: its glass goes, a dark socket with splinters stays; mended, tape in a cross.
func _lamp_part(p: Part, face: MeshInstance3D, way: float, r: float, reach: Vector3, out: float) -> void:
	p.nodes.append(face)
	p.pivot = face.position
	p.at = face.position + Vector3(0, 0, way * 0.05)
	p.shards = Node3D.new()
	p.shards.name = "BrokenLamp"
	p.shards.position = face.position
	camper._body_root.add_child(p.shards)
	p.shards.add_child(Build.cyl(r, 0.06, ToonMat.make(Color(0.06, 0.06, 0.07)), Vector3.ZERO, Vector3(90, 0, 0), 14, "Socket"))
	for k in 5:
		var a := TAU * (float(k) + 0.3) / 5.0
		p.shards.add_child(Build.box(Vector3(r * 0.5, r * 0.36, 0.012), ToonMat.make(Color(0.80, 0.82, 0.85), 0.0, 0.2),
			Vector3(cos(a) * r * 0.74, sin(a) * r * 0.74, way * 0.045), Vector3(0, 0, rad_to_deg(a) + 20.0), "Shard"))
	for k in 2:
		p.tape.append(_strip(Vector3(r * 2.3, 0.045 if r > 0.1 else 0.028, 0.012),
			face.position + Vector3(0, 0, way * (0.058 if r > 0.1 else 0.036) + way * 0.006 * k), Vector3(0, 0, 42.0 if k == 0 else -47.0)))
	_part_area(p, reach, face.position + Vector3(signf(face.position.x) * 0.06, 0, way * (out + reach.z * 0.5)))


## A zone at the part, there only while it is broken.
func _part_area(p: Part, size: Vector3, at: Vector3) -> void:
	p.area = Build.interact_area(size, at, "", func(_p): pass, "Tape_" + p.name.replace(" ", "_"))
	p.area.set_meta("see_through", p.name == "mirror")      # empty hands aim past it, at the cab door
	p.area.set_meta("blocked_fn", func() -> String: return "Broken %s, needs tape" % p.name)
	p.area.set_meta("held_prompt_fn", func(who, item) -> String:
		return "Hold to tape the %s" % p.name if _can_tape(who, item) else "")
	p.area.set_meta("progress_fn", func(_p) -> float: return p.taped / TAPE_S)
	p.area.set_meta("held_action", func(who, item, dt: float, _first: bool): _tape_part(p, who, item, dt))
	camper._body_root.add_child(p.area)


func _break(i: int) -> void:
	var p := parts[i]
	if p.state == 1 or p.nodes.is_empty():
		return
	p.taped = 0.0
	_set_part(p, 1)
	if i != BUMPER:
		Sfx.play3d("glass", camper._body_root.global_transform * p.at, -4.0)


func _set_part(p: Part, state: int) -> void:
	p.state = state
	var turn := p.hang if state == 1 else p.askew if state == 2 else Basis.IDENTITY
	for k in p.nodes.size():
		p.nodes[k].transform = Transform3D(turn, p.pivot - turn * p.pivot) * p.home[k]
	if p.shards != null:
		p.shards.visible = state == 1
		p.nodes[0].visible = state != 1
		var i := parts.find(p)
		if i <= LAMP_R:
			(camper._headlight_nodes[i] as SpotLight3D).light_energy = [7.0, 0.0, 4.5][state]
	p.area.collision_layer = 4 if state == 1 else 0
	for t in p.tape:
		t.visible = state == 2


## How many things need tape now: loose or smashed parts and open leaks.
func broken() -> int:
	return parts.filter(func(p: Part) -> bool: return p.state == 1).size() + holes.filter(func(h: Hole) -> bool: return h.state == Leak.OPEN).size()


## 0 the coolant hose, 1 the fuel line.
func leaking(i: int) -> bool:
	return holes[i].state == Leak.OPEN


## The zones that only want tape: whoever holds a jug looks past them at the radiator (CoolantJug).
func zones() -> Array:
	return parts.map(func(p: Part) -> Area3D: return p.area) + holes.map(func(h: Hole) -> Area3D: return h.area)


func _can_tape(who: Node, item: Node) -> bool:
	return item != null and String(item.get("kind")) == "tape" and not item.done() and who.get("seat") == null and camper.linear_velocity.length() <= 0.6


func _tape_part(p: Part, who: Node, item: Node, dt: float) -> void:
	if p.state != 1 or not _can_tape(who, item):
		return
	var was := floori(p.taped / TAPE_S * float(WRAPS))
	p.taped += dt
	var now := floori(p.taped / TAPE_S * float(WRAPS))
	if now != was:
		Sfx.play3d("paper_open", p.area.global_position, -4.0, 0.12, 1.5)
	for k in p.tape.size():
		p.tape[k].visible = float(now) / float(WRAPS) > float(k) / float(p.tape.size())
	if p.taped >= TAPE_S:
		_set_part(p, 2)
		item.used()
		Sfx.play3d("latch", p.area.global_position, -8.0)


# --- leaking

func _open(i: int) -> void:
	var h := holes[i]
	if h.state == Leak.OPEN:
		return
	h.taped = 0.0
	h.last = Vector3.INF
	h.puddle = -1
	_set_hole(i, Leak.OPEN)


func _set_hole(i: int, state: Leak) -> void:
	var h := holes[i]
	h.state = state
	h.root.visible = state != Leak.NONE
	h.drip.emitting = state == Leak.OPEN
	h.area.collision_layer = 4 if state == Leak.OPEN else 0
	_show_wraps(h)


func _show_wraps(h: Hole) -> void:
	var on := WRAPS if h.state == Leak.TAPED else floori(h.taped / TAPE_S * float(WRAPS))
	for k in h.wraps.size():
		h.wraps[k].visible = k < on


func _leak(delta: float, speed: float) -> void:
	var cool_open := holes[0].state == Leak.OPEN
	# it hangs a little further out than the cover
	holes[0].root.visible = holes[0].state != Leak.NONE and not (camper.attack != null and camper.attack._tarp != null and camper.attack._tarp.visible)
	var fuel_open := holes[1].state == Leak.OPEN
	if cool_open and camper.coolant > COOLANT_HOLE:
		camper.coolant = maxf(COOLANT_HOLE, camper.coolant - COOLANT_PER_S * delta)
	if fuel_open and camper.fuel > FUEL_HOLE:
		camper.fuel = maxf(FUEL_HOLE, camper.fuel - FUEL_PER_S * delta)
	var steaming := cool_open and camper.temp > 75.0 and camper.coolant > COOLANT_HOLE
	if _steam.emitting != steaming:
		_steam.emitting = steaming
	_warn.show_it(cool_open, fuel_open)
	if not cool_open and not fuel_open:
		_run(holes[0], false)
		_run(holes[1], false)
		return
	_spot_t -= delta
	if _spot_t > 0.0:
		return
	_spot_t = 0.1
	_drop(holes[0], cool_open and (seep or camper.coolant > COOLANT_HOLE), COOLANT_COL, speed)
	_drop(holes[1], fuel_open and camper.fuel > FUEL_HOLE, FUEL_COL, speed)


## It runs, seen and heard, or it does not.
func _run(h: Hole, on: bool) -> void:
	if not on and Plant.on("leak_stays"):
		return
	if h.drip.emitting != on:
		h.drip.emitting = on
	var heard := on and not Sfx.muted and not Plant.on("leak_faint")
	if h.flow.playing != heard:
		if heard:
			h.flow.play(randf() * 1.5)
		else:
			h.flow.stop()


## A spot on the ground every couple of metres; standing, one that grows.
func _drop(h: Hole, running: bool, col: Color, speed: float) -> void:
	_run(h, running)
	if not running:
		return
	var from := camper._body_root.global_transform * h.at
	var moved := INF if not h.last.is_finite() else h.last.distance_to(from)
	if moved > 0.5 and (speed < 0.6 or moved > (1.8 if Plant.on("leak_faint") else SPOT_EVERY)):
		h.last = from
		h.size = 0.5 if seep and h == holes[0] else randf_range(0.10, 0.19)      # at home it has dripped all night
		h.puddle = _spot(from, h.size, col)
	elif speed < 0.6 and h.puddle >= 0 and h.size < PUDDLE:
		h.size += (0.0018 if Plant.on("leak_faint") else 0.006) * (2.0 - h.size)
		var xf := _spots.get_instance_transform(h.puddle)
		_spots.set_instance_transform(h.puddle, Transform3D(xf.basis.orthonormalized() * Basis.from_scale(Vector3(h.size, 1.0, h.size * 0.8)), xf.origin))


func _spot(from: Vector3, size: float, col: Color) -> int:
	var q := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.2, from + Vector3.DOWN * 2.5, 1, [camper.get_rid()])
	var hit_at := get_world_3d().direct_space_state.intersect_ray(q)
	if hit_at.is_empty():
		return -1
	var up: Vector3 = hit_at["normal"]
	var at: Vector3 = hit_at["position"]
	var side := up.cross(Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)).normalized()
	var i := _spot_n % SPOTS
	_spot_n += 1
	for h in holes:
		if h.puddle == i:
			h.puddle = -1
	_spots.set_instance_color(i, col)
	_spots.set_instance_transform(i, Transform3D(Basis(side, up, side.cross(up)) * Basis.from_scale(Vector3(size, 1.0, size * 0.8)),
		at + up * 0.055))
	return i


# --- mending

func _hold_tape(i: int, p: Node, item: Node, dt: float) -> void:
	var h := holes[i]
	if h.state != Leak.OPEN or not _can_tape(p, item):
		return
	var was := floori(h.taped / TAPE_S * float(WRAPS))
	h.taped += dt
	if floori(h.taped / TAPE_S * float(WRAPS)) != was:
		Sfx.play3d("paper_open", h.root.global_position, -4.0, 0.12, 1.5)
	if h.taped >= TAPE_S:
		_set_hole(i, Leak.TAPED)
		item.used()
		Sfx.play3d("latch", h.root.global_position, -8.0)
	else:
		_show_wraps(h)


## Everything as new (the developer menu; the Camper's own repair_all).
func repair_all() -> void:
	for i in holes.size():
		holes[i].taped = 0.0
		_set_hole(i, Leak.NONE)
	for p in parts:
		p.taped = 0.0
		_set_part(p, 0)
	hits.clear()
	for m in _marks:
		m.queue_free()
	_marks.clear()
	for i in SPOTS:
		_spots.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -500, 0)))
	_steam.emitting = false
	_rest = 0.5


func damage_state() -> Dictionary:
	return {"coolant": holes[0].state, "coolant_tape": holes[0].taped, "fuel": holes[1].state, "fuel_tape": holes[1].taped,
		"hits": hits.duplicate(true), "parts": parts.map(func(p: Part) -> int: return p.state)}


func restore(d: Dictionary) -> void:
	repair_all()
	_rest = 2.0
	var list: Array = d.get("hits", [])
	for e in list:
		var h: Array = e
		if h.size() == 4:
			hits.append(h.duplicate())
			_build_scratches(h)
	var states: Array = d.get("parts", d.get("lamps", []))      # older saves knew only the headlamps
	for i in mini(parts.size(), states.size()):
		_set_part(parts[i], clampi(int(states[i]), 0, 2))
	for i in 2:
		var key := "coolant" if i == 0 else "fuel"
		holes[i].taped = float(d.get(key + "_tape", 0.0))
		holes[i].last = Vector3.INF
		holes[i].puddle = -1
		_set_hole(i, clampi(int(d.get(key, 0)), 0, 2) as Leak)


# --- building

## A stub of pipe low on the bodywork, its split, its drips and its tape.
func _build_hole(at: Vector3, col: Color, nm: String, reach_at: Vector3, reach: Vector3) -> void:
	var h := Hole.new()
	h.at = at
	h.root = Node3D.new()
	h.root.name = nm
	h.root.position = at
	camper._body_root.add_child(h.root)
	var front := at.z < -2.0
	var along := Vector3.ZERO if front else Vector3(90, 0, 0)
	var way := Vector3.UP if front else Vector3.BACK
	if front:
		h.root.add_child(_hose())
		# what runs down from the split to the lowest point, where the drops let go
		h.root.add_child(Build.box(Vector3(0.022, 0.17, 0.012), ToonMat.make(col, 0.0, 0.2), Vector3(0, -0.09, -0.044), Vector3.ZERO, "Run"))
	else:
		h.root.add_child(Build.cyl(0.045, 0.62, ToonMat.make(Color(0.20, 0.20, 0.22)), Vector3.ZERO, along, 10, "Pipe"))
	h.root.add_child(Build.cyl(0.049, 0.05, ToonMat.make(Color(0.74, 0.09, 0.12)), way * 0.02, along, 10, "Split"))
	for k in WRAPS:
		var w := Build.cyl(0.058 + 0.003 * float(k % 2), 0.055, ToonMat.make(Color(0.90, 0.90, 0.91)), way * (0.045 * (float(k) - 2.0) + 0.02), along, 12, "Tape")
		w.rotation_degrees += Vector3(0, 6.0 if k % 2 == 0 else -6.0, 0)
		w.visible = false
		h.root.add_child(w)
		h.wraps.append(w)
	var drip := CPUParticles3D.new()
	drip.name = "Drip"
	drip.emitting = false
	drip.amount = 8 if Plant.on("leak_faint") else 22
	drip.lifetime = 0.45
	drip.position = Vector3(0, -0.22, -0.03) if front else way * 0.02 + Vector3.DOWN * 0.05
	drip.direction = Vector3.DOWN
	drip.spread = 6.0
	drip.initial_velocity_min = 0.1
	drip.initial_velocity_max = 0.3
	drip.gravity = Vector3(0, -7.0, 0)
	var ball := SphereMesh.new()
	ball.radius = 0.024 if front else 0.018
	ball.height = 0.066 if front else 0.05
	ball.radial_segments = 6
	ball.rings = 3
	ball.material = ToonMat.make(col, 0.0, 0.2)
	drip.mesh = ball
	h.root.add_child(drip)
	h.drip = drip
	h.flow = LeakWarning.flow(col == FUEL_COL)
	h.root.add_child(h.flow)
	var i := holes.size()
	h.area = Build.interact_area(reach, Vector3(reach_at.x, at.y + reach_at.y + 0.02, reach_at.z), "", func(_p): pass, nm + "Tape")
	h.area.set_meta("blocked_fn", func() -> String: return "Leaking, needs tape")
	h.area.set_meta("held_prompt_fn", func(p, item) -> String: return "Hold to tape the leak" if _can_tape(p, item) else "")
	h.area.set_meta("progress_fn", func(_p) -> float: return h.taped / TAPE_S)
	h.area.set_meta("held_action", func(p, item, dt: float, _first: bool): _hold_tape(i, p, item, dt))
	camper._body_root.add_child(h.area)
	holes.append(h)
	_set_hole(i, Leak.NONE)


## The coolant hose: out from under the grille, over the bumper, down in front of it and back below. Light grey on the
## black bumper; one mesh.
func _hose() -> MeshInstance3D:
	var pts: Array[Vector3] = [Vector3(0, 0.27, 0.32), Vector3(0, 0.285, 0.06), Vector3(0, 0.25, 0.015), Vector3(0, 0.18, 0),
		Vector3(0, -0.13, 0), Vector3(0, -0.17, 0.02), Vector3(0, -0.185, 0.07), Vector3(0, -0.17, 0.34)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in pts.size():
		var joint := SphereMesh.new()
		joint.radius = 0.045
		joint.height = 0.09
		joint.radial_segments = 12
		joint.rings = 6
		st.append_from(joint, 0, Transform3D(Basis.IDENTITY, pts[k]))
		if k > 0:
			var d := pts[k] - pts[k - 1]
			var rod := CylinderMesh.new()
			rod.top_radius = 0.045
			rod.bottom_radius = 0.045
			rod.height = d.length()
			rod.radial_segments = 12
			rod.rings = 1
			var y := d.normalized()
			st.append_from(rod, 0, Transform3D(Basis(Vector3.RIGHT, y, Vector3.RIGHT.cross(y)), (pts[k] + pts[k - 1]) * 0.5))
	return Build.node(st.commit(), ToonMat.make(Color(0.50, 0.50, 0.52), 0.004), Transform3D.IDENTITY, "Pipe") as MeshInstance3D


func _build_steam() -> void:
	_steam = CPUParticles3D.new()
	_steam.name = "LeakSteam"
	_steam.position = HOSE + Vector3(0, 0.25, -0.1)
	_steam.emitting = false
	_steam.amount = 14
	_steam.lifetime = 1.3
	_steam.direction = Vector3(0, 1, -0.4)
	_steam.spread = 20.0
	_steam.initial_velocity_min = 0.5
	_steam.initial_velocity_max = 1.2
	_steam.gravity = Vector3(0, 0.8, 0)
	_steam.scale_amount_min = 0.4
	_steam.scale_amount_max = 1.0
	var puff := SphereMesh.new()
	puff.radius = 0.14
	puff.height = 0.28
	puff.radial_segments = 8
	puff.rings = 4
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 1, 1, 0.32)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material = m
	_steam.mesh = puff
	camper._body_root.add_child(_steam)


## All the spots on the ground are one draw; they stay where they fell.
func _build_spots() -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.006
	disc.radial_segments = 14
	disc.rings = 1
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.12
	disc.material = m
	_spots = MultiMesh.new()
	_spots.transform_format = MultiMesh.TRANSFORM_3D
	_spots.use_colors = true
	_spots.mesh = disc
	_spots.instance_count = SPOTS
	for i in SPOTS:
		_spots.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -500, 0)))
		_spots.set_instance_color(i, FUEL_COL)
	var n := MultiMeshInstance3D.new()
	n.name = "Spots"
	n.top_level = true
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.multimesh = _spots
	add_child(n)
	n.global_transform = Transform3D.IDENTITY
