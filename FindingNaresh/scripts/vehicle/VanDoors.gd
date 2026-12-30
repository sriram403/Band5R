extends Node3D
## The van's two back doors: opened and shut by hand, from outside and from inside. The spare hangs on the outside of
## the right one, the small tools on the inner sides (VanStore), so everything on a door swings with it (`carry`).
## Pulling away with them open, they fall shut. Solid while shut (VanShell).

const HINGE := Vector3(1.03, 0.0, 2.93)
const OPEN_AT := deg_to_rad(112.0)
const SWING_S := 0.7
const FALL_SHUT := 3.0           ## m/s
const SPARE_X := 0.52            ## body frame: the spare's middle, on the right door
const MID := 1.65                ## height of the doors' middle
const TALL := 1.70

var c: Camper
var open := false
var u := 0.0                     ## 0 shut .. 1 open
var side_of := {}                ## -1.0 / 1.0 -> the hinge node; a door's own parts are its children
var _carried: Array = []         ## [node, side, its place in the door's frame]
var _areas: Array[Area3D] = []
var _peering: Array = []         ## players at the open doors: their look goes past the hull
var _for_naresh := 0.0


func build(van: Camper) -> void:
	c = van
	name = "BackDoors"
	var white := ToonMat.make(Color(0.93, 0.93, 0.94))
	var red := ToonMat.make(Color(0.74, 0.09, 0.12))
	var black := ToonMat.make(Color(0.13, 0.13, 0.15))
	var steel := ToonMat.make(Color(0.62, 0.64, 0.67), 0.012, 0.4)
	for s: float in [-1.0, 1.0]:
		var d := Node3D.new()
		d.name = "HingeL" if s < 0.0 else "HingeR"
		d.position = HINGE * Vector3(s, 1, 1)
		add_child(d)
		side_of[s] = d
		var mid := s * 0.515
		_part(d, Build.box(Vector3(1.01, TALL, 0.06), white, Vector3(mid, MID, 2.96), Vector3.ZERO, "DoorL" if s < 0.0 else "DoorR"))
		_part(d, Build.box(Vector3(1.012, 0.28, 0.07), black, Vector3(mid, 0.945, 2.963), Vector3.ZERO, "DoorFoot"))
		_part(d, Build.box(Vector3(1.012, 0.30, 0.07), red, Vector3(mid, 1.29, 2.963), Vector3.ZERO, "RearBand"))
		_part(d, Build.box(Vector3(0.62, 0.42, 0.02), black, Vector3(s * 0.54, 1.96, 2.985), Vector3.ZERO, "RearGlass"))
		_part(d, Build.box(Vector3(0.05, 0.22, 0.05), steel, Vector3(s * 0.08, 1.34, 3.015), Vector3.ZERO, "RearHandle"))
		_part(d, Build.box(Vector3(0.05, 0.05, 0.22), steel, Vector3(s * 0.08, 1.16, 2.90), Vector3(90, 0, 0), "InnerHandle"))
		if s > 0.0:                  # over the gap between the two: no daylight through it
			_part(d, Build.box(Vector3(0.05, TALL, 0.012), black, Vector3(0.0, MID, 2.922), Vector3.ZERO, "GapStrip"))
		for y: float in [1.0, 2.3]:
			_part(d, Build.cyl(0.03, 0.16, steel, Vector3(s * 1.03, y, 2.985), Vector3.ZERO, 8, "Hinge"))
		var a := Build.interact_area(Vector3(1.04, TALL, 0.10), Vector3(mid, MID, 2.955), "", func(p): use(p), "BackDoor_" + ("L" if s < 0.0 else "R"))
		wire(a)
		van._body_root.add_child(a)
		carry(a, s)
		_areas.append(a)


## Makes an area work the doors; also the spare's place, while there is nothing to do with a wheel there.
func wire(a: Area3D) -> void:
	a.collision_layer = 4 | VanCabin.INNER
	a.set_meta("prompt_fn", func(_p) -> String: return word())
	a.set_meta("blocked_fn", func(_p) -> String: return "Too fast to open the doors" if not open and _fast() else "")
	a.set_meta("held_blocked_fn", func(_p, _i) -> String: return "Too fast to open the doors" if not open and _fast() else "")
	a.set_meta("held_prompt_fn", func(_p, _i) -> String: return word())
	a.set_meta("held_action", func(p, _i, _dt: float, first: bool):
		if first:
			use(p))


func word() -> String:
	return "Shut the back doors" if open else "Open the back doors"


func _fast() -> bool:
	return c.linear_velocity.length() > PlayerRig.EXIT_MAX_SPEED


func use(_p) -> void:
	if open or not _fast():
		set_open(not open)


func set_open(on: bool, at_once := false) -> void:
	if on != open:
		open = on
		Sfx.play3d("door_open" if on else "door_close", to_global(Vector3(0, 1.4, 3.0)), 0.0)
		Hearing.emit(c.global_position, Hearing.DOOR, "door")
	if at_once:
		u = 1.0 if on else 0.0
		_place()


## `n` (a child of the van's body) swings with the door on side `s` from where it is now, the doors being shut.
func carry(n: Node3D, s: float) -> void:
	_carried.append([n, s, Transform3D(n.transform.basis.orthonormalized(), n.position - HINGE * Vector3(s, 1, 1))])


## A part given in the body's frame, put on a door.
func _part(d: Node3D, n: Node3D) -> void:
	n.position -= d.position
	d.add_child(n)


## All parts are on: the still ones of each door become a few pieces (draws).
func finish() -> void:
	for s: float in side_of:
		Build.join(side_of[s], ["DoorL", "DoorR", "TailLightL", "TailLightR"])


func add_part(s: float, n: Node3D) -> void:
	_part(side_of[s], n)


func tick(delta: float) -> void:
	if open and c.linear_velocity.length() > FALL_SHUT:
		set_open(false)
		Sfx.play3d("bang", to_global(Vector3(0, 1.4, 3.0)), -8.0)
	_naresh(delta)
	var want := 1.0 if open else 0.0
	if u != want:
		u = move_toward(u, want, delta / SWING_S)
		_place()
	_look_past()


func _place() -> void:
	var k := smoothstep(0.0, 1.0, u) * OPEN_AT
	for s: float in side_of:
		(side_of[s] as Node3D).rotation.y = s * k
	for e: Array in _carried:
		var n := e[0] as Node3D
		if not is_instance_valid(n):
			continue
		var size := n.scale
		n.transform = (side_of[e[1]] as Node3D).transform * (e[2] as Transform3D)
		n.scale = size


## Bringing something to the back, he opens the doors himself, and shuts them after.
func _naresh(delta: float) -> void:
	var there := false
	for n in get_tree().get_nodes_in_group("naresh"):
		var nz := n as Naresh
		there = there or (nz != null and nz.held != null and nz.global_position.distance_to(c.rack_stand()) < 1.6)
	if there:
		if not open:
			set_open(true)
			_for_naresh = 2.5
		elif _for_naresh > 0.0:
			_for_naresh = 2.5
	elif _for_naresh > 0.0:
		_for_naresh -= delta
		if _for_naresh <= 0.0 and open:
			set_open(false)


## Whoever stands at the open doors looks and reaches past the van's solid shapes: the zones on the shelves and the table
## lie close against them.
func _look_past() -> void:
	for n in get_tree().get_nodes_in_group("player"):
		var p := n as PlayerRig
		if p == null or p.ray == null:
			continue
		var l := c._body_root.global_transform.affine_inverse() * p.global_position
		var want := u > 0.5 and p.seat == null and p.inside == null and l.z > 2.9 and l.z < 6.5 and absf(l.x) < 1.7
		if want == (p in _peering):
			continue
		if want:
			_peering.append(p)
			p.ray.add_exception(c)
		else:
			_peering.erase(p)
			if p.seat == null:          # seated, the van stays out of the way of their look (Camper.on_seat_entered)
				p.ray.remove_exception(c)
