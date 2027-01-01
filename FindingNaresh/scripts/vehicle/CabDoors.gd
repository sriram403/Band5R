class_name CabDoors
extends Node3D
## The two cab doors on their hinges (List 15, 9). Hinged in front, they swing out for whoever climbs in or out
## (SeatClimb) and fall shut behind them. Only pictures: the hull, the locks and the prompts are where they were.

const FROM := -2.62              ## body frame z: the hinge...
const TO := -1.12                ## ...and the edge with the handle
const X := 1.12
const WIDE := TO - FROM
const OPEN_AT := deg_to_rad(80.0)
const OPEN_S := 0.20
const SHUT_S := 0.24
const WAIT_S := 3.0              ## it waits this long for somebody standing in its way

var c: Camper
var hinge := {}                  ## role -> Node3D
var angle := {"driver": 0.0, "passenger": 0.0}
var _user := {"driver": null, "passenger": null}      ## the SeatClimb that holds it open
var _cap := {"driver": 0.0, "passenger": 0.0}
var _waited := 0.0


static func side(role: String) -> float:
	return -1.0 if role == "driver" else 1.0


## A long strip of the side wall, given as if whole: left open where the door is.
static func strip(g: Node3D, size: Vector3, mat: Material, x: float, y: float, nm: String) -> void:
	var half := size.z * 0.5
	for r: Vector2 in [Vector2(-half, FROM), Vector2(TO, half)]:
		g.add_child(Build.box(Vector3(size.x, size.y, r.y - r.x), mat, Vector3(x, y, (r.x + r.y) * 0.5), Vector3.ZERO, nm))


func build(van: Camper, red: Material, white: Material, black: Material, steel: Material, dark: Material, glass: Material) -> void:
	c = van
	name = "CabDoors"
	var mid := WIDE * 0.5
	var long := WIDE - 0.03          # the seams stay on the body
	for role: String in hinge_roles():
		var s := side(role)
		var d := Node3D.new()
		d.name = "CabDoor_" + role
		d.position = Vector3(s * X, 0, FROM)
		add_child(d)
		hinge[role] = d
		d.add_child(Build.box(Vector3(0.12, 0.29, long), red, Vector3(0, 1.295, mid), Vector3.ZERO, "Panel"))
		d.add_child(Build.box(Vector3(0.10, 0.08, long), white, Vector3(0, 1.47, mid), Vector3.ZERO, "Sill"))
		d.add_child(Build.box(Vector3(0.04, 0.65, long), glass, Vector3(0, 1.83, mid), Vector3.ZERO, "Window"))
		d.add_child(Build.box(Vector3(0.07, 0.035, long), black, Vector3(0, 2.138, mid), Vector3.ZERO, "FrameTop"))
		for z: float in [WIDE - 0.095]:      # none in front: it would stand before the door mirror (List 17)
			d.add_child(Build.box(Vector3(0.07, 0.64, 0.035), black, Vector3(0, 1.83, z), Vector3.ZERO, "Frame"))
		d.add_child(Build.box(Vector3(0.05, 0.05, 0.22), steel, Vector3(s * 0.08, 1.38, WIDE - 0.20), Vector3.ZERO, "Handle"))
		# inside: a dark lining, a grab bar, the catch
		d.add_child(Build.box(Vector3(0.02, 0.24, long - 0.08), dark, Vector3(-s * 0.068, 1.30, mid), Vector3.ZERO, "Lining"))
		d.add_child(Build.box(Vector3(0.045, 0.045, 0.42), black, Vector3(-s * 0.095, 1.37, WIDE - 0.50), Vector3.ZERO, "GrabBar"))
		d.add_child(Build.box(Vector3(0.03, 0.03, 0.12), steel, Vector3(-s * 0.09, 1.30, WIDE - 0.18), Vector3.ZERO, "Catch"))
		Build.join(d, ["Window"] if role == "passenger" else [])      # the passenger's winds down (CabToys)


static func hinge_roles() -> Array[String]:
	return ["driver", "passenger"]


func hold(role: String, by: SeatClimb, cap: float) -> void:
	if _user[role] == null and angle[role] < 0.05:
		Sfx.play3d("door_open", at(role), -3.0)
	_user[role] = by
	_cap[role] = cap


func release(role: String, by: SeatClimb) -> void:
	if _user[role] == by:
		_user[role] = null
		_waited = 0.0


func at(role: String) -> Vector3:
	return c._body_root.global_transform * Vector3(side(role) * 1.2, 1.4, -1.6)


## A place in the body frame seen from the hinge: (how far, the door's angle that points at it).
static func bearing(l: Vector3, s: float) -> Vector2:
	var dx := l.x * s - X
	var dz := l.z - FROM
	return Vector2(Vector2(dx, dz).length(), atan2(dx, dz))


func tick(delta: float) -> void:
	for role: String in hinge:
		var a: float = angle[role]
		var to := 0.0
		if _user[role] != null:
			to = maxf(a, minf(OPEN_AT, _cap[role]))
		elif a > 0.0 and _waited < WAIT_S and _in_the_way(role, a):
			_waited += delta
			continue
		if a == to:
			continue
		angle[role] = move_toward(a, to, delta * OPEN_AT / (OPEN_S if to > a else SHUT_S))
		(hinge[role] as Node3D).rotation.y = side(role) * float(angle[role])
		if angle[role] == 0.0:
			Sfx.play3d("door_close", at(role), -2.0)


func _in_the_way(role: String, a: float) -> bool:
	if c.linear_velocity.length() > PlayerRig.EXIT_MAX_SPEED:
		return false
	var inv := c._body_root.global_transform.affine_inverse()
	for n in get_tree().get_nodes_in_group("player"):
		var p := n as PlayerRig
		if p == null or p.seat != null or p.inside != null:
			continue
		var b := bearing(inv * p.global_position, side(role))
		if b.x < WIDE + 0.15 and b.y > -0.1 and b.y < a + 0.15:
			return true
	return false
