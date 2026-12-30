class_name VanPlaces
extends RefCounted
## Every flat surface inside the van (List 14, 25 and 26): whatever is in the hands is put down where you look, on the
## table, the cupboard, the floor, or on top of what stands there already. VanCabin keeps the things (`_lying`).
## All places in the body's frame. Key E on them; any other key: `VanPlaces.put_down(p)`.

## name -> [x, z of the surface as a Rect2, its height]
const FLATS := {
	"table": [Rect2(-1.05, 0.70, 0.48, 1.50), 1.465],
	"cupboard": [Rect2(0.78, -0.55, 0.28, 0.90), 1.480],
	"floor": [Rect2(-1.02, -0.98, 1.76, 1.66), 0.78],
	"aisle": [Rect2(-0.55, 0.68, 0.97, 2.10), 0.78],
}
const LIES := "lies"              ## meta of a thing that came to rest by itself: how it is turned (VanShell), a Basis
const TOP := 2.45                ## under the roof
const EDGE := 0.05               ## m a thing may stick out over the edge of a narrow surface
const STEP := 0.07
const BOOK := AABB(Vector3(-0.98, 1.465, 0.85), Vector3(0.36, 0.05, 0.40))      ## the travel journal on the table

var cabin: VanCabin
var _areas: Array[Area3D] = []


func setup(of: VanCabin) -> void:
	cabin = of
	for k: String in FLATS:
		var r: Rect2 = FLATS[k][0]
		var a := Build.interact_area(Vector3(r.size.x, 0.02, r.size.y), Vector3(r.get_center().x, float(FLATS[k][1]) - 0.01, r.get_center().y), "", Callable(), "Flat_" + k)
		wire(a)
		a.set_meta("see_through", true)
		a.set_meta("prompt_fn", func(_p) -> String: return "")
		a.set_meta("blocked_fn", func(_p = null) -> String: return " ")
		cabin.c._body_root.add_child(a)
		_areas.append(a)


## E with something in the hands puts it where they look.
func wire(a: Area3D) -> void:
	a.collision_layer = VanCabin.INNER
	a.set_meta("held_prompt_fn", func(p, item) -> String: return "" if spot(p, item).is_empty() else "Put the %s here" % item.label())
	a.set_meta("held_action", func(p, _i, _dt: float, first: bool):
		if first:
			put_down(p))


## Through the open back doors the surfaces are reached from outside too.
func reach(opened: bool) -> void:
	for a in _areas:
		a.collision_layer = (4 | VanCabin.INNER) if opened else VanCabin.INNER


## True if the thing in their hands now stands where they look.
func put_down(p: PlayerRig) -> bool:
	if p.held == null:
		return false
	var it := p.held
	var s := spot(p, it)
	if s.is_empty():
		return false
	p.drop_held()
	cabin.lay_at(it, s.at, s.yaw)
	Sfx.play3d("drop", it.global_position, -5.0)
	return true


## Where `it` would stand if `p` put it down now: {at, yaw}, empty if they look at no surface or there is no room.
func spot(p: PlayerRig, it: Carryable) -> Dictionary:
	if not p.ray.is_colliding():
		return {}
	var on := p.ray.get_collider() as Node
	var body := cabin.c._body_root.global_transform.orthonormalized()
	var l := body.affine_inverse() * p.ray.get_collision_point()
	var way := snappedf(wrapf(p.yaw - cabin._heading(), -PI, PI), PI * 0.5)
	for e: Array in cabin._lying:
		if e[1] == on:                # on top of that one
			var under := box_of(e)
			var mid := under.get_center()
			for yaw: float in [way, way + PI * 0.5]:
				var top := Vector3(mid.x, under.end.y, mid.z)
				if stands(it, top, yaw, under):
					return {"at": top, "yaw": yaw}
			l = Vector3(l.x, under.position.y, l.z)      # no: beside it
			return near(it, l, way)
	if on in _areas:
		return near(it, l, way)
	return {}


## The free place nearest to `l` on the surface at that place and height.
func near(it: Carryable, l: Vector3, way: float) -> Dictionary:
	var best := {}
	var far := 0.75
	for k: String in FLATS:
		var r: Rect2 = FLATS[k][0]
		var y: float = FLATS[k][1]
		if absf(l.y - y) > 0.12 or not r.grow(0.1).has_point(Vector2(l.x, l.z)):
			continue
		for yaw: float in [way, way + PI * 0.5]:
			var size := size_of(it, yaw).size
			if size.x > r.size.x + EDGE * 2.0 or size.z > r.size.y + EDGE * 2.0:
				continue
			var room := r.grow_individual(EDGE - size.x * 0.5, EDGE - size.z * 0.5, EDGE - size.x * 0.5, EDGE - size.z * 0.5)
			for i in range(-8, 9):
				for j in range(-8, 9):
					var at := Vector3(clampf(l.x + i * STEP, room.position.x, room.end.x), y, clampf(l.z + j * STEP, room.position.y, room.end.y))
					var d := Vector2(at.x - l.x, at.z - l.z).length()
					if d < far - 0.001 and _clear(_box(it, at, yaw), []):
						far = d
						best = {"at": at, "yaw": yaw}
	return best


## On top of `under`: wide enough to stand there, nothing in the way, below the roof.
func stands(it: Carryable, at: Vector3, yaw: float, under: AABB) -> bool:
	var b := _box(it, at, yaw)
	return b.end.y < TOP and under.size.x > b.size.x * 0.6 and under.size.z > b.size.z * 0.6 and _clear(b, [])


func _clear(b: AABB, but: Array) -> bool:
	if BOOK.intersects(b):
		return false
	for e: Array in cabin._lying:
		if not e in but and cabin.c.stowed_item(e[0]) != null and box_of(e).grow(-0.004).intersects(b):
			return false
	return true


## The thing's own box, its foot at the origin's height, turned by `yaw`; `position.y` says how far it reaches below its middle.
static func size_of(it: Carryable, yaw: float, lies: Variant = null) -> AABB:
	var out := AABB()
	var turn := Basis(Vector3.UP, yaw) * ((lies as Basis) if lies != null else lies_of(it))
	for n in it.get_children():
		if n is CollisionShape3D and (n as CollisionShape3D).shape != null:
			var b := _reach_of((n as CollisionShape3D).shape, Transform3D(turn, Vector3.ZERO) * (n as CollisionShape3D).transform)
			out = b if out.size == Vector3.ZERO else out.merge(b)
	return out if out.size != Vector3.ZERO else AABB(Vector3(-0.1, 0, -0.1), Vector3(0.2, 0.2, 0.2))


static func lies_of(it: Carryable) -> Basis:
	return it.get_meta(LIES, Basis.IDENTITY)


## The upright box round a shape turned any way: round things by their own roundness, not by the corners of their box.
static func _reach_of(sh: Shape3D, xf: Transform3D) -> AABB:
	if not (sh is CylinderShape3D or sh is SphereShape3D):
		return xf * sh.get_debug_mesh().get_aabb()
	var half := Vector3.ONE * float(sh.get("radius"))
	if sh is CylinderShape3D:
		var up := xf.basis.y.normalized()
		for i in 3:
			half[i] = absf(up[i]) * (sh as CylinderShape3D).height * 0.5 + half[i] * sqrt(maxf(0.0, 1.0 - up[i] * up[i]))
	return AABB(xf.origin - half, half * 2.0)


## Its box when its foot stands in the middle of `at`.
static func _box(it: Carryable, at: Vector3, yaw: float) -> AABB:
	var s := size_of(it, yaw).size
	return AABB(at - Vector3(s.x * 0.5, 0, s.z * 0.5), s)


func box_of(e: Array) -> AABB:
	var it := cabin.c.stowed_item(e[0])
	return AABB() if it == null else _box(it, e[2], e[3])


## Something was taken from under a stack: what stood on it comes down.
func settle() -> void:
	var all: Array = cabin._lying.duplicate()
	all.sort_custom(func(a: Array, b: Array) -> bool: return (a[2] as Vector3).y < (b[2] as Vector3).y)
	for i in all.size():
		var b := box_of(all[i])
		var y := VanShell.top_under(b.get_center() - Vector3(0, b.size.y * 0.5, 0))
		for k: String in FLATS:
			var foot := b.get_center()
			if (FLATS[k][0] as Rect2).has_point(Vector2(foot.x, foot.z)) and float(FLATS[k][1]) <= b.position.y + 0.01:
				y = maxf(y, FLATS[k][1])
		for j in i:
			var o := box_of(all[j])
			if o.end.y <= b.position.y + 0.01 and Rect2(o.position.x, o.position.z, o.size.x, o.size.z).grow(-0.004).intersects(Rect2(b.position.x, b.position.z, b.size.x, b.size.z)):
				y = maxf(y, o.end.y)
		if y < b.position.y - 0.005 and cabin.c.stowed_item(all[i][0]).has_meta(LIES):
			cabin.c.shell.wake(all[i])        # it fell there by itself: it falls again
		elif y < b.position.y - 0.005:
			cabin.move(all[i], Vector3(all[i][2].x, y, all[i][2].z))
			Sfx.play3d("drop", (all[i][0] as Node3D).global_position, -3.0)
