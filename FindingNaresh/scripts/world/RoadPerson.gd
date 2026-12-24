class_name RoadPerson
extends Node3D

## A small driver who got out of a car at the nails (the user, 2026-12-24, List 6 point 15): the same block
## figure as the players and Naresh, in grey. Walks where told, looks at a thing, scratches its head.
## `NailStop` moves it (tick); it has no body of its own and steps aside for people and for the van.

enum Does { STAND, SCRATCH, SHRUG }

const PACE := 1.25                ## m/s
const COATS := [Color(0.34, 0.35, 0.38), Color(0.72, 0.73, 0.76), Color(0.88, 0.88, 0.89), Color(0.52, 0.53, 0.56)]

var does := Does.STAND
var goal := Vector3.INF           ## where it is walking to; INF: it stands
var gaze := Vector3.INF           ## what it looks at while it stands
var scratched := 0.0              ## s it has scratched its head so far (tests)
var curious := true               ## some look up at the players who come near, some don't
var _head: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _t := 0.0
var _step := 0.0


static func make(look: int) -> RoadPerson:
	var p := RoadPerson.new()
	p.name = "RoadPerson%d" % look
	p.add_to_group("road_person")
	var coat := ToonMat.make(COATS[look % COATS.size()], 0.018)
	var skin := ToonMat.make(Color(0.78, 0.62, 0.50), 0.018)
	var dark := ToonMat.make(Color(0.14, 0.14, 0.16), 0.018)
	var ink := ToonMat.flat(Color(0.08, 0.08, 0.08))
	p.add_child(Build.cyl(0.25, 0.66, coat, Vector3(0, 1.02, 0), Vector3.ZERO, 10, "Torso"))
	p._head = Node3D.new()
	p._head.position.y = 1.35
	p.add_child(p._head)
	p._head.add_child(Build.sphere(0.20, skin, Vector3(0, 0.18, 0), Vector3.ONE, "Head"))
	for s in [-1.0, 1.0]:
		p._head.add_child(Build.sphere(0.024, ink, Vector3(0.07 * s, 0.21, -0.18), Vector3.ONE, "Eye"))
	if look % 2 == 0:
		p._head.add_child(Build.cyl(0.215, 0.12, dark, Vector3(0, 0.33, 0), Vector3.ZERO, 12, "Cap"))
	else:
		p._head.add_child(Build.sphere(0.205, dark, Vector3(0, 0.23, 0.035), Vector3.ONE, "Hair"))
	p._arm_l = _limb(p, Vector3(-0.31, 1.30, 0), 0.62, 0.13, coat, skin)
	p._arm_r = _limb(p, Vector3(0.31, 1.30, 0), 0.62, 0.13, coat, skin)
	p._leg_l = _limb(p, Vector3(-0.12, 0.72, 0), 0.72, 0.17, dark, dark)
	p._leg_r = _limb(p, Vector3(0.12, 0.72, 0), 0.72, 0.17, dark, dark)
	p._t = float(look) * 1.7
	p.curious = look % 3 != 1
	return p


## Hangs from its joint; the last bit is the hand (or shoe).
static func _limb(p: Node3D, at: Vector3, long: float, thick: float, mat: Material, end: Material) -> Node3D:
	var n := Node3D.new()
	n.position = at
	p.add_child(n)
	n.add_child(Build.box(Vector3(thick, long - 0.1, thick), mat, Vector3(0, -(long - 0.1) * 0.5, 0), Vector3.ZERO, "Limb"))
	n.add_child(Build.box(Vector3(thick, 0.1, thick + (0.08 if end == mat else 0.0)), end, Vector3(0, 0.05 - long, -0.04 if end == mat else 0.0), Vector3.ZERO, "End"))
	return n


## True once it stands where it was sent.
func there() -> bool:
	return not goal.is_finite()


func tick(delta: float, floor_y: Callable) -> void:
	_t += delta
	var walking := false
	var face := gaze
	if goal.is_finite():
		var d := goal - global_position
		d.y = 0.0
		if d.length() < 0.06:
			goal = Vector3.INF
		else:
			walking = true
			face = goal
			global_position += d.normalized() * minf(PACE * delta, d.length())
	else:
		walking = _give_way(delta)
	global_position.y = floor_y.call(global_position)
	if face.is_finite():
		var to := face - global_position
		if Vector2(to.x, to.z).length() > 0.15:
			rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), minf(1.0, 5.0 * delta))
	_step += delta * 7.5 if walking else 0.0
	var swing := sin(_step) * 0.55 if walking else 0.0
	var k := minf(1.0, 8.0 * delta)
	_leg_l.rotation.x = lerpf(_leg_l.rotation.x, swing, k)
	_leg_r.rotation.x = lerpf(_leg_r.rotation.x, -swing, k)
	var left := Vector3(-swing * 0.8, 0, -0.06)
	var right := Vector3(swing * 0.8, 0, 0.06)
	var nod := Vector3(0.0, sin(_t * 0.5) * 0.12, 0.0)
	if not walking and does == Does.SCRATCH:
		# the hand on top of the head, rubbing; the head a little bowed
		right = Vector3(2.75 + sin(_t * 9.0) * 0.10, 0, -0.42 + sin(_t * 9.0) * 0.08)
		nod = Vector3(-0.20, sin(_t * 0.7) * 0.10, -0.12)
		scratched += delta
	elif not walking and does == Does.SHRUG:
		var up := 0.5 + 0.5 * sin(_t * 1.6)
		left = Vector3(0.6 * up, 0, -0.55 * up)
		right = Vector3(0.6 * up, 0, 0.55 * up)
	if not walking and curious and fmod(_t, 9.0) < 6.0:
		nod = _to_player(nod)
	_arm_l.rotation = _arm_l.rotation.lerp(left, k)
	_arm_r.rotation = _arm_r.rotation.lerp(right, k)
	_head.rotation = _head.rotation.lerp(nod, k)


## The head's turn towards the nearest player on foot, near and not behind it; else as it was.
func _to_player(nod: Vector3) -> Vector3:
	var near := 10.0
	for n in get_tree().get_nodes_in_group("player"):
		var p := n as PlayerRig
		if p == null or p.seat != null:
			continue
		var d := to_local(p.head.global_position) - _head.position - Vector3(0, 0.18, 0)
		var side := atan2(-d.x, -d.z)
		if d.length() < near and absf(side) < 1.7:
			near = d.length()
			nod = Vector3(clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.5, 0.5), clampf(side, -1.22, 1.22), 0)
	return nod


## Its car is gone (hit, or towed): it goes too, but never while somebody is near.
func leave() -> void:
	for n in get_tree().get_nodes_in_group("player"):
		if (n as Node3D).global_position.distance_to(global_position) < 140.0:
			get_tree().create_timer(5.0).timeout.connect(leave)
			return
	queue_free()


## Somebody right in front of it, or the van: a step out of their way.
func _give_way(delta: float) -> bool:
	for n in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("camper"):
		var away := global_position - (n as Node3D).global_position
		away.y = 0.0
		if away.length() < (3.6 if n is Camper else 0.85) and away.length() > 0.01 and not (n is PlayerRig and (n as PlayerRig).seat != null):
			global_position += away.normalized() * PACE * 1.6 * delta
			return true
	return false
