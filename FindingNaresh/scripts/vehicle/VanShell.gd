class_name VanShell
extends Node
## The van as a solid thing: hollow, open at the back while the doors are (List 16, 3). It was one box, and whatever was
## thrown in at the open doors bounced off the air. Boxes only, all of them shapes of the van's own body.
## A loose thing in the back is an ordinary body until it lies still; then it is handed to the cabin just as it lies
## (`VanCabin.lay_at`) and rides along out of the physics, so it can neither shake the van nor fall through it.

const OUT := Vector3(1.12, 2.70, 2.90)      ## the outside: half its width, its top, half its length (body frame)
const LOW := 0.70                ## the underside
const IN_X := 1.05
const HEAD := 2.56               ## the roof's inside
const CAB_Z := -1.0              ## back of the seats
const DASH_Z := -2.37
const GAP := 0.33                ## seat centres at +/-0.62, each 0.58 wide
const DOOR_Z := 2.82
## name -> [from, to] in the body's frame, where the things stand that are drawn there
const WALLS := {
	"Floor": [Vector3(-1.12, 0.70, -2.90), Vector3(1.12, 0.78, 2.90)],
	"Top": [Vector3(-1.12, 2.56, -2.90), Vector3(1.12, 2.70, 2.90)],
	"Cab": [Vector3(-1.12, 0.78, -2.90), Vector3(1.12, 2.56, DASH_Z)],
	"SeatL": [Vector3(-1.12, 0.78, DASH_Z), Vector3(-GAP, 2.56, CAB_Z)],
	"SeatR": [Vector3(GAP, 0.78, DASH_Z), Vector3(1.12, 2.56, CAB_Z)],
	"WallL": [Vector3(-1.12, 0.78, -1.0), Vector3(-1.05, 2.56, 2.90)],
	"WallR": [Vector3(1.05, 0.78, -1.0), Vector3(1.12, 2.56, 2.90)],
}
const DOORS := {
	"LeafL": [Vector3(-1.05, 0.78, 2.82), Vector3(0.0, 2.56, 2.90)],
	"LeafR": [Vector3(0.0, 0.78, 2.82), Vector3(1.05, 2.56, 2.90)],
}
const INSIDE := {
	"TableTop": [Vector3(-1.05, 1.415, 0.70), Vector3(-0.57, 1.465, 2.20)],
	"TableLeg": [Vector3(-1.05, 0.78, 0.72), Vector3(-0.61, 1.415, 0.76)],
	"TubL": [Vector3(-1.05, 0.78, 1.41), Vector3(-0.585, 1.20, 2.22)],
	"TubR": [Vector3(0.585, 0.78, 1.77), Vector3(1.05, 1.20, 2.22)],
	"Cupboard": [Vector3(0.78, 0.78, -0.55), Vector3(1.05, 1.48, 0.35)],
	"Chair0": [Vector3(0.53, 0.78, 0.54), Vector3(1.05, 1.30, 1.14)],
	"Chair1": [Vector3(0.53, 0.78, 1.22), Vector3(1.05, 1.30, 1.82)],
	"ChairBack0": [Vector3(0.96, 1.30, 0.55), Vector3(1.05, 1.91, 1.13)],
	"ChairBack1": [Vector3(0.96, 1.30, 1.23), Vector3(1.05, 1.91, 1.81)],
	"Journal": [Vector3(-0.95, 1.465, 0.86), Vector3(-0.65, 1.515, 1.24)],
	"ShelfL": [Vector3(-1.05, 0.78, 2.23), Vector3(-0.42, 1.24, 2.75)],
	"ShelfR": [Vector3(0.42, 0.78, 2.23), Vector3(1.05, 1.24, 2.75)],
	"Board": [Vector3(-1.05, 1.24, 2.225), Vector3(-0.42, 2.54, 2.245)],
	"UpperShelf": [Vector3(-1.05, 1.81, 2.24), Vector3(-0.42, 1.84, 2.73)],
}
const DOOR_SOLID := 0.3          ## the leaves are solid when less open than this; open, they catch nothing
const STILL_V := 0.25            ## m/s against the van ...
const STILL_S := 0.25            ## ... for so long: it lies
const LONGEST := 3.0             ## s after which it is laid down whatever it does (a can rolling to and fro)
const LOOK_EVERY := 0.1          ## s between two looks for things that came in

var c: Camper
var loose := {}                  ## Carryable -> {still, age, last (in the body's frame), world}
var caught := 0                  ## how often one had to be put back in from the wall it went through (tests)
var _leaves: Array[CollisionShape3D] = []
var _solids := {}                ## slot -> [the thing in it, its shapes on the van]
var _look_t := 0.0
static var thrown := {}          ## Carryable -> s: just thrown, watched every tick: at 18 m/s it is in and through the floor between two looks


static func build(van: Camper) -> VanShell:
	var s := VanShell.new()
	s.c = van
	s.name = "Shell"
	s.process_physics_priority = 100      # after the hands: what was taken this tick is solid for nobody any more
	var hull := _box([Vector3(-OUT.x, LOW, -OUT.z), OUT], "Hull")       # the outline (RailTunnel measures it)
	van.add_child(hull)
	if not Plant.on("van_box"):
		hull.disabled = true
		for set_: Dictionary in [WALLS, DOORS, INSIDE]:
			for k: String in set_:
				var cs := _box(set_[k], "Shell" + k)
				van.add_child(cs)
				if set_ == DOORS:
					s._leaves.append(cs)
		if Plant.on("cab_block"):
			van.add_child(_box([Vector3(-GAP, LOW, DASH_Z), Vector3(GAP, HEAD, CAB_Z)], "BlockedAisle"))
	# several shapes, one weight: it turns and leans as the one box did, about the same middle
	var size := (hull.shape as BoxShape3D).size
	var off := hull.position - van.center_of_mass
	if not hull.disabled:
		van.add_child(s)
		return s
	van.inertia = Vector3(size.y * size.y + size.z * size.z, size.x * size.x + size.z * size.z, size.x * size.x + size.y * size.y) * van.mass / 12.0 \
		+ Vector3(off.y * off.y + off.z * off.z, off.x * off.x + off.z * off.z, off.x * off.x + off.y * off.y) * van.mass
	van.max_contacts_reported = maxi(van.max_contacts_reported, 12)
	van.add_child(s)
	return s


static func _box(e: Array, called: String) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	cs.name = called
	var box := BoxShape3D.new()
	box.size = (e[1] as Vector3) - (e[0] as Vector3)
	cs.shape = box
	cs.position = ((e[0] as Vector3) + (e[1] as Vector3)) * 0.5 + Vector3(0, Camper.BODY_Y, 0)
	return cs


## The top of the highest thing standing in here under `foot`.
static func top_under(foot: Vector3) -> float:
	var y := VanCabin.FLOOR_Y
	for k: String in INSIDE:
		var a: Vector3 = INSIDE[k][0]
		var b: Vector3 = INSIDE[k][1]
		if b.y <= foot.y + 0.01 and foot.x > a.x and foot.x < b.x and foot.z > a.z and foot.z < b.z:
			y = maxf(y, b.y)
	return y


func _body() -> Transform3D:
	return c._body_root.global_transform.orthonormalized()


static func _within(l: Vector3) -> bool:
	return absf(l.x) < IN_X and l.y > VanCabin.FLOOR_Y - 0.03 and l.y < HEAD and l.z < OUT.z \
		and (l.z > CAB_Z or (absf(l.x) < GAP and l.z > DASH_Z))


static func _is_loose(it: Carryable) -> bool:
	return is_instance_valid(it) and not it.is_queued_for_deletion() and it.holders.is_empty() and it.stowed_in == null and not it.freeze \
		and it.process_mode != Node.PROCESS_MODE_DISABLED and it.kind != "snowball"


func _physics_process(delta: float) -> void:
	if Plant.on("van_box") or c.back_doors == null or c.cabin == null:
		return
	var shut: bool = c.back_doors.u < DOOR_SOLID
	for l in _leaves:
		if l.disabled == shut:
			l.set_deferred("disabled", not shut)
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = LOOK_EVERY
		var body := _body().affine_inverse()
		for n in get_tree().get_nodes_in_group("carryable"):
			var it := n as Carryable
			if it != null and not loose.has(it) and _is_loose(it) and _within(body * _middle(it)):
				watch(it)
	for it: Variant in thrown.keys():
		if not is_instance_valid(it) or not _is_loose(it) or thrown[it] > 3.0:
			thrown.erase(it)
			continue
		thrown[it] += delta
		if not loose.has(it) and _within(_body().affine_inverse() * _middle(it)):
			watch(it)
	for it: Variant in loose.keys():
		if not is_instance_valid(it) or not _is_loose(it):
			loose.erase(it)
		else:
			_follow(it, loose[it], delta)
	_solid_things()


## Its middle, in the world.
static func _middle(it: Carryable) -> Vector3:
	return it.global_transform * _centre(it)


static func _centre(it: Carryable) -> Vector3:
	return VanPlaces.size_of(it, 0.0, Basis.IDENTITY).get_center()


## From now on it is looked after until it lies.
func watch(it: Carryable) -> void:
	loose[it] = {"still": 0.0, "age": 0.0, "last": _body().affine_inverse() * it.global_transform, "world": it.global_position}


func _follow(it: Carryable, e: Dictionary, delta: float) -> void:
	var body := _body()
	var now := body.affine_inverse() * it.global_transform
	var last: Transform3D = e.last
	# hard onto the floor it is some way into it, or through, before the physics know: it stops on top
	var own := VanPlaces.size_of(it, 0.0, now.basis.orthonormalized())
	var deep := VanCabin.FLOOR_Y - (now.origin.y + own.position.y)
	if deep > 0.012 and (last * _centre(it)).y > VanCabin.FLOOR_Y and absf(now.origin.x) < OUT.x and now.origin.z < OUT.z and now.origin.z > DASH_Z:
		now.origin.y += deep
		it.global_transform = body * now
		var up := body.basis.y
		var against := it.linear_velocity - c.linear_velocity
		it.linear_velocity = c.linear_velocity + (against - up * against.dot(up)) * 0.7
	var mid := now * _centre(it)
	if not _within(mid):
		var was := last * _centre(it)
		var stayed := it.global_position.distance_to(e.world) < 1.0      # it did not go: the van was put elsewhere
		if was.z > OUT.z - 0.45 and c.back_doors.u >= DOOR_SOLID or (now.origin.distance_to(last.origin) > 1.5 and not stayed):
			loose.erase(it)              # out of the doors, or somebody put it elsewhere
			return
		caught += 1
		print("[van] %s went through the wall at %s, back to %s" % [it.name, mid, was])
		it.global_transform = body * last
		it.linear_velocity = c.linear_velocity
		it.angular_velocity = Vector3.ZERO
		it.reset_physics_interpolation()
		e.world = it.global_position
		return
	e.last = now
	e.world = it.global_position
	e.age += delta
	var along := c.linear_velocity + c.angular_velocity.cross(it.global_position - c.global_position)
	if e.age > 0.4 and it.get_contact_count() > 0:      # the mat takes its slide, its roll and its rattle: it lies within a second or so
		it.linear_velocity = along + (it.linear_velocity - along) * pow(0.012, delta)
		it.angular_velocity = c.angular_velocity + (it.angular_velocity - c.angular_velocity) * pow(0.004, delta)
	var v := it.linear_velocity - along
	e.still = e.still + delta if v.length() < STILL_V and (it.angular_velocity - c.angular_velocity).length() < 1.0 else 0.0
	if (e.still > STILL_S or e.age > LONGEST) and c.global_basis.y.y > 0.5:
		loose.erase(it)
		_lay(it, now)


## It rides along from here, in the place and the way it came to rest.
func _lay(it: Carryable, at: Transform3D) -> void:
	var turned := at.basis.orthonormalized()
	var own := VanPlaces.size_of(it, 0.0, turned)
	var mid := own.get_center()
	var foot := at.origin + Vector3(mid.x, own.position.y, mid.z)
	foot.y = maxf(foot.y, VanCabin.FLOOR_Y)
	foot.z = minf(foot.z, DOOR_Z - 0.01 - own.size.z * 0.5)      # clear of the doors
	it.set_meta(VanPlaces.LIES, turned)
	it._thrown = false
	c.cabin.lay_at(it, foot, 0.0)
	print("[van] %s lies at %s" % [it.name, foot])


## What it lay on has gone: a body again, until it has come down. `e`: its entry in VanCabin._lying.
func wake(e: Array) -> void:
	var it := c.stowed_item(e[0])
	var at := it.global_transform
	it.unstow()
	it.global_transform = at
	it.linear_velocity = c.linear_velocity + c.angular_velocity.cross(at.origin - c.global_position)
	it.angular_velocity = c.angular_velocity
	it.reset_physics_interpolation()
	watch(it)


## What lies or stands in here is solid for the next thing thrown in.
func _solid_things() -> void:
	var slots: Array = c.storage_slots + c.cabin._lying.map(func(e: Array) -> Node3D: return e[0])
	for s: Variant in _solids.keys():
		if not is_instance_valid(s) or c.stowed_item(s) != _solids[s][0]:
			for cs: CollisionShape3D in _solids[s][1]:
				cs.queue_free()
			_solids.erase(s)
	for s: Node3D in slots:
		var it := c.stowed_item(s) if not s.is_queued_for_deletion() else null
		if it == null:
			continue
		var at := (_body().affine_inverse() * it.global_transform).orthonormalized()
		if not _solids.has(s):
			var made: Array = []
			for n in it.get_children():
				if n is CollisionShape3D and (n as CollisionShape3D).shape != null:
					var cs := CollisionShape3D.new()
					cs.shape = (n as CollisionShape3D).shape
					cs.set_meta("home", (n as CollisionShape3D).transform)
					made.append(cs)
			_solids[s] = [it, made, Transform3D()]
			for cs: CollisionShape3D in made:
				c.add_child(cs)
		if not (_solids[s][2] as Transform3D).is_equal_approx(at):
			_solids[s][2] = at
			for cs: CollisionShape3D in _solids[s][1]:
				cs.transform = Transform3D(Basis(), Vector3(0, Camper.BODY_Y, 0)) * at * (cs.get_meta("home") as Transform3D)
