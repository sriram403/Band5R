extends Carryable

## A roll of strong tape, looted from the station's shop: the only thing that
## mends what a crash broke on the van (vehicle/VanDamage.gd). One roll is good
## for one lot of damage (the user, 2026-12-24): taken, it is counted how many
## things are broken; it mends that many, four at most, and is used up. More than
## four need a second roll. The roll gets thinner. (No class_name: preload it.)

const MOST := 4

var took := 0                    ## things it was good for when it was taken; 0: the van was whole, counted at the first use
var left := 0
var _wound: Node3D


func _ready() -> void:
	item_name = "roll of tape"
	kind = "tape"
	mass = 0.3
	small = true
	in_hand = Vector3(0.19, -0.15, -0.58)
	angular_damp = 4.0
	# black cloth tape with a red label round its hole: told apart on the white mat and on the grey floor
	_wound = Build.cyl(0.080, 0.050, ToonMat.make(Color(0.13, 0.13, 0.15), 0.006), Vector3.ZERO, Vector3.ZERO, 24, "Tape")
	add_child(_wound)
	add_child(Build.cyl(0.060, 0.053, ToonMat.make(Color(0.80, 0.08, 0.10), 0.0), Vector3.ZERO, Vector3.ZERO, 20, "Label"))
	add_child(Build.cyl(0.046, 0.0545, ToonMat.make(Color(0.93, 0.93, 0.94), 0.0), Vector3.ZERO, Vector3.ZERO, 16, "Core"))
	add_child(Build.cyl(0.039, 0.056, ToonMat.make(Color(0.05, 0.05, 0.06), 0.0), Vector3.ZERO, Vector3.ZERO, 16, "Hole"))
	add_child(Build.box(Vector3(0.05, 0.046, 0.003), ToonMat.make(Color(0.95, 0.95, 0.96), 0.004), Vector3(0.03, 0, 0.081), Vector3(0, 6, 0), "LooseEnd"))
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.08
	sh.height = 0.056
	cs.shape = sh
	add_child(cs)
	super._ready()


func _damage() -> Node:
	var c := get_tree().get_first_node_in_group("camper") if is_inside_tree() else null
	return c.get_node_or_null("VanDamage") if c != null else null


## Taken off its place: the damage is counted. Once started on, it stays what it was.
func grab(p) -> void:
	super.grab(p)
	var d := _damage()
	if d == null or left < took:
		return
	var n: int = d.broken()
	took = mini(n, MOST)
	left = took
	if n > MOST and p is PlayerRig:
		p.think("One roll won't do for all of it... maybe tape the leaks first.", 3.0, "", func() -> bool: return p.held == self)


## It has just mended one thing.
func used() -> void:
	if took == 0:
		var d := _damage()
		took = mini((d.broken() if d != null else 0) + 1, MOST)
		left = took
	left -= 1
	_show()
	if left <= 0:
		_gone.call_deferred()


func done() -> bool:
	return took > 0 and left <= 0


func _show() -> void:
	var k := lerpf(0.78, 1.0, float(left) / float(took)) if took > 0 else 1.0
	_wound.scale = Vector3(k, 1.0, k)
	(get_node("LooseEnd") as Node3D).position.z = 0.081 * k


func _gone() -> void:
	for p in holders.duplicate():
		p.drop_held()
		if p is PlayerRig:
			p.think("The tape's all gone... maybe there's another roll in a shop.", 2.5)
	queue_free()


func state() -> Array:
	return [took, left]


func set_state(s: Array) -> void:
	took = int(s[0])
	left = int(s[1])
	_show()


## A spare roll on somebody's bench or shelf, `at` in `on`'s frame. The world is not in the tree yet.
static func lay(world: Node3D, on: Node3D, at: Vector3, nm: String) -> void:
	if on == null:
		push_error("no place for the roll of tape " + nm)
		return
	var xf := Transform3D(Basis(), at)
	var n: Node = on
	while n != null and n != world:
		if n is Node3D:
			xf = (n as Node3D).transform * xf
		n = n.get_parent()
	var t: Carryable = load("res://scripts/items/TapeRoll.gd").new()
	t.name = nm
	t.transform = Transform3D(Basis(Vector3.UP, nm.length() * 1.3), xf.origin)
	t.freeze = true
	world.add_child(t)


## Looked at, wherever it lies, it says what it is good for; in the hand its name is enough.
func label() -> String:
	var of := "" if took == 0 else " (%d left)" % left
	return item_name + ": mends broken van parts" + of if holders.is_empty() else item_name + of
