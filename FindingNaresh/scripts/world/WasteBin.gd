class_name WasteBin
extends Node3D

## Open steel skips beside the road (the user, List 7): an old tyre or any other
## rubbish can go in, with E or by throwing it. Only a choice: no task, no
## penalty. What is in it stays a real thing lying there and can be taken out
## again, so a good wheel is never lost. A save keeps it: it is saved where it
## lies, like every loose thing.

const L := 2.3                       ## m inside, along the road
const W := 1.5                       ## m inside, across
const H := 0.92                      ## m, the rim over the ground
const T := 0.06                      ## m, the steel
const FLOOR := 0.12                  ## m, its floor over the ground
const OFF := 7.7                     ## m from the road's middle to the skip's
const FLIGHT := 0.5                  ## s from the hand over the rim

## [name, road, the place it belongs to (x, z), samples (2 m) further along,
## (the road works: counted from Roadworks.AT)
## side (+1 right of the road), degrees out of line]
const AT := [
	["town_fuel", "home_lane", Vector2(-1250, 1598), 24, -1.0, 7.0],
	["roadworks", "home_lane", Vector2.ZERO, -26, 1.0, -11.0],
	["barn", "valley_road", Vector2(-500, 205), -34, -1.0, 14.0],
	["last_fuel", "pump_house_road", Vector2(130, 470), 30, 1.0, -6.0],
	["water_works", "pump_house_road", Vector2(405, -150), -38, -1.0, 10.0],
	["coast_tower", "beach_road", Vector2(1395, -85), -30, 1.0, -15.0],
	["fishing_village", "coast_road", Vector2(1715, -620), -36, 1.0, 9.0],
	["salt_works", "coast_road", Vector2(1614, -1120), -40, -1.0, -8.0],
]

var _look: Node3D
var _shake := 0.0
var _inside: Array[Carryable] = []   ## lying in it
var _taken: Array[Carryable] = []    ## being lifted out: past the walls until it is clear
var _flying: Array = []              ## [item, from, to, seconds]


static func build(b) -> void:
	for k in AT.size():
		var row: Array = AT[k]
		var road: Route = b.network.road(row[1])
		var by: Vector2 = row[2]
		if row[0] == "roadworks":
			var p := road.point(Roadworks.AT)
			by = Vector2(p.x, p.z)
		var by_road := int(road.nearest(by.x, by.y)["index"])
		if by_road < 0:                  # it only looks near by: too far off, and the bin would stand at the road's start
			push_error("WasteBin %s: no %s near %s" % [row[0], row[1], by])
			continue
		var mid := by_road + int(row[3])
		var i := _best(road, mid, row[4])
		var at := _spot(road, i, row[4])
		var face := road.point(i) - at
		face.y = 0.0
		var up := Vector3(Landscape.ground(at.x - 1.0, at.z) - Landscape.ground(at.x + 1.0, at.z), 2.0,
			Landscape.ground(at.x, at.z - 1.0) - Landscape.ground(at.x, at.z + 1.0)).normalized()
		var z := face.normalized().rotated(Vector3.UP, deg_to_rad(float(row[5])))
		var x := up.cross(z).normalized()
		var bin := WasteBin.new()
		bin.name = "WasteBin_%s" % row[0]
		bin.transform = Transform3D(Basis(x, up, x.cross(up)), at)
		b.world.add_child(bin)
		b.poi["waste_bin_%s" % row[0]] = at


static func _spot(road: Route, i: int, side: float) -> Vector3:
	var at := road.point(i) + road.right(i) * side * OFF
	at.y = Landscape.ground(at.x, at.z)
	return at


## The most level bit of verge near sample `mid`, clear of trees and side roads.
static func _best(road: Route, mid: int, side: float) -> int:
	var c := _spot(road, mid, side)
	var trees: Array[Vector3] = []
	for list: Array[Transform3D] in [Landscape.scatter_pines, Landscape.scatter_blobs]:
		for t in list:
			if absf(t.origin.x - c.x) < 32.0 and absf(t.origin.z - c.z) < 32.0:
				trees.append(t.origin)
	var best := mid
	var least := INF
	for d in range(-10, 11):
		var at := _spot(road, mid + d, side)
		var cost := absf(d) * 0.01 + absf(at.y - road.point(mid + d).y) * 0.5
		for o: Vector2 in [Vector2(1.5, 0), Vector2(-1.5, 0), Vector2(0, 1.5), Vector2(0, -1.5)]:
			cost += absf(Landscape.ground(at.x + o.x, at.z + o.y) - at.y)
		if Landscape.road_distance(at.x, at.z) < OFF - 0.8:
			cost += 20.0
		for t in trees:
			if Vector2(t.x - at.x, t.z - at.z).length() < 3.2:
				cost += 10.0
		if cost < least:
			least = cost
			best = mid + d
	return best


func _ready() -> void:
	add_to_group("waste_bin")
	_steel()
	_picture()
	Build.join(_look)
	var body := StaticBody3D.new()
	body.name = "Skip"
	add_child(body)
	_wall(body, Vector3(L + 2 * T, 0.10, W + 2 * T), Vector3(0, FLOOR - 0.05, 0))
	for s: float in [-1.0, 1.0]:
		_wall(body, Vector3(L + 2 * T, H, T), Vector3(0, H * 0.5, s * (W + T) * 0.5))
		_wall(body, Vector3(T, H, W), Vector3(s * (L + T) * 0.5, H * 0.5, 0))
	_takes(body)
	# the opening: full hands aim at it, empty hands look past it at what lies inside
	var mouth := Build.interact_area(Vector3(L, H - 0.2, W), Vector3(0, H * 0.5 + 0.1, 0), "", Callable(), "Mouth")
	mouth.remove_meta("prompt")
	mouth.remove_meta("callback")
	mouth.set_meta("see_through", true)
	mouth.set_meta("blocked_fn", func() -> String: return "empty hands")
	_takes(mouth)
	add_child(mouth)
	var feel := Area3D.new()
	feel.name = "Inside"
	feel.collision_layer = 0
	feel.collision_mask = Carryable.LAYER
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(L - 0.1, H - FLOOR - 0.1, W - 0.1)
	cs.shape = box
	cs.position.y = (H + FLOOR) * 0.5 - 0.05
	feel.add_child(cs)
	add_child(feel)
	feel.body_entered.connect(_came_in)
	feel.body_exited.connect(func(n: Node3D) -> void:
		if n is Carryable and (n as Carryable).holders.is_empty():
			_inside.erase(n))


func _takes(n: Node) -> void:
	n.set_meta("held_prompt_fn", func(_p, item: Carryable) -> String:
		if item == null or item.two_handed or item in _taken:
			return ""
		if item.kind == "flat_wheel":
			return "Throw the tyre in"
		return "Put the %s in" % item.label().trim_prefix("the "))
	n.set_meta("held_action", func(p, item: Carryable, _dt: float, first: bool) -> void:
		if first and item != null and p.held == item:
			_toss(p, item))


## From the hand in an arc over the rim, then let fall.
func _toss(p, item: Carryable) -> void:
	p.drop_held()
	var from := to_local(item.global_position)
	var side := clampf(from.x, -L * 0.5 + 0.55, L * 0.5 - 0.55)
	item.freeze = true
	_flying.append([item, item.global_transform, to_global(Vector3(side, H + 0.25, 0.0)), 0.0])


func _came_in(n: Node3D) -> void:
	var item := n as Carryable
	if item == null or not item.holders.is_empty() or item in _inside or item.stowed_in != null:
		return
	_inside.append(item)
	if is_inside_tree() and item.linear_velocity.length() > 0.8:
		_shake = 1.0
		Sfx.play3d("bang", global_position + Vector3.UP * 0.5, -4.0 if item.mass > 5.0 else -14.0)


func holds(item: Carryable) -> bool:
	return item in _inside


func _physics_process(delta: float) -> void:
	for f: Array in _flying.duplicate():
		if not is_instance_valid(f[0]) or not (f[0] as Carryable).holders.is_empty():
			_flying.erase(f)             # caught again on its way
			continue
		var item: Carryable = f[0]
		f[3] = minf(float(f[3]) + delta, FLIGHT)
		var u := float(f[3]) / FLIGHT
		var from: Transform3D = f[1]
		var at := from.origin.lerp(f[2], u) + Vector3.UP * sin(PI * u) * 0.55
		item.global_transform = Transform3D(from.basis.rotated(global_basis.x.normalized(), u * 1.1), at)
		if u >= 1.0:
			_flying.erase(f)
			item.freeze = false
			item.linear_velocity = Vector3.DOWN * 1.5
	for k in range(_inside.size() - 1, -1, -1):
		var item := _inside[k] if is_instance_valid(_inside[k]) else null
		if item == null:
			_inside.remove_at(k)
		elif not item.holders.is_empty():
			_inside.remove_at(k)         # lifted out: the wall does not hold it back
			_taken.append(item)
			item.add_collision_exception_with($Skip)
	for k in range(_taken.size() - 1, -1, -1):
		var item := _taken[k] if is_instance_valid(_taken[k]) else null
		if item == null:
			_taken.remove_at(k)
			continue
		var at := to_local(item.global_position)
		if item.holders.is_empty() or absf(at.x) > L * 0.5 + 0.6 or absf(at.z) > W * 0.5 + 0.6 or at.y > H + 0.5:
			_taken.remove_at(k)
			item.remove_collision_exception_with($Skip)
			if item.holders.is_empty() and absf(at.x) < L * 0.5 and absf(at.z) < W * 0.5:
				_inside.append(item)
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 1.6)
		var t := _shake * _shake
		_look.rotation = Vector3(sin(_shake * 41.0), 0.0, cos(_shake * 33.0)) * 0.02 * t


# --- how it looks -----------------------------------------------------------------

func _wall(body: StaticBody3D, size: Vector3, at: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position = at
	body.add_child(cs)


func _steel() -> void:
	_look = Node3D.new()
	_look.name = "Look"
	add_child(_look)
	var paint := ToonMat.make(Color(0.80, 0.80, 0.78), 0.008)
	var dark := ToonMat.make(Color(0.13, 0.13, 0.14), 0.006)
	var worn := ToonMat.make(Color(0.42, 0.41, 0.40), 0.0)
	_look.add_child(Build.box(Vector3(L + 2 * T, 0.08, W + 2 * T), dark, Vector3(0, FLOOR - 0.04, 0)))
	for s: float in [-1.0, 1.0]:
		_look.add_child(Build.box(Vector3(L + 2 * T, H - 0.08, T), paint, Vector3(0, H * 0.5 + 0.04, s * (W + T) * 0.5)))
		_look.add_child(Build.box(Vector3(T, H - 0.08, W), paint, Vector3(s * (L + T) * 0.5, H * 0.5 + 0.04, 0)))
		# the rim, the ribs, the skids it stands on (down into the grass on a slope)
		_look.add_child(Build.box(Vector3(L + 0.24, 0.07, 0.11), dark, Vector3(0, H, s * (W + T) * 0.5)))
		_look.add_child(Build.box(Vector3(0.11, 0.07, W + 0.2), dark, Vector3(s * (L + T) * 0.5, H, 0)))
		_look.add_child(Build.box(Vector3(0.14, 0.45, W), dark, Vector3(s * 0.85, FLOOR - 0.27, 0)))
		for k in 4:
			_look.add_child(Build.box(Vector3(0.07, H - 0.14, 0.05), dark, Vector3(-1.05 + 0.7 * k, H * 0.5 + 0.03, s * (W * 0.5 + T + 0.02))))
		# scuffs where years of rubbish and lorries took the paint off
		for k in 5:
			_look.add_child(Build.box(Vector3(0.10 + 0.05 * (k % 3), 0.05 + 0.04 * (k % 2), 0.004), worn,
				Vector3(-0.9 + 0.41 * k + 0.06 * s, 0.24 + 0.13 * ((k * 2) % 4), s * (W * 0.5 + T + 0.001)), Vector3(0, 0, 17.0 * k - 30.0)))


## The sign on two posts at its back: a tyre, a bottle and a red arrow down into the bin.
func _picture() -> void:
	var dark := ToonMat.make(Color(0.06, 0.06, 0.07), 0.0)
	var white := ToonMat.make(Color(0.93, 0.93, 0.92), 0.0)
	var red := ToonMat.make(Color(0.84, 0.10, 0.13), 0.0)
	var z := -W * 0.5 - T - 0.03
	for s: float in [-1.0, 1.0]:
		_look.add_child(Build.box(Vector3(0.06, 2.0, 0.05), dark, Vector3(s * 0.55, 1.0, z)))
	_look.add_child(Build.box(Vector3(1.40, 0.92, 0.03), dark, Vector3(0, 1.58, z + 0.03)))
	_look.add_child(Build.box(Vector3(1.34, 0.86, 0.03), white, Vector3(0, 1.58, z + 0.036)))
	var f := z + 0.056
	var flat := Vector3(90, 0, 0)
	_look.add_child(Build.cyl(0.21, 0.012, dark, Vector3(-0.38, 1.74, f), flat, 32))
	_look.add_child(Build.cyl(0.115, 0.014, white, Vector3(-0.38, 1.74, f + 0.002), flat, 24))
	_look.add_child(Build.cyl(0.04, 0.016, dark, Vector3(-0.38, 1.74, f + 0.003), flat, 16))
	_look.add_child(Build.box(Vector3(0.15, 0.25, 0.012), dark, Vector3(0.40, 1.68, f), Vector3(0, 0, -14)))
	_look.add_child(Build.box(Vector3(0.06, 0.13, 0.012), dark, Vector3(0.443, 1.855, f), Vector3(0, 0, -14)))
	# the bin itself, open at the top
	_look.add_child(Build.box(Vector3(0.90, 0.05, 0.012), dark, Vector3(0, 1.22, f)))
	for s: float in [-1.0, 1.0]:
		_look.add_child(Build.box(Vector3(0.05, 0.22, 0.012), dark, Vector3(s * 0.46, 1.31, f), Vector3(0, 0, -s * 12)))
	_look.add_child(Build.box(Vector3(0.09, 0.34, 0.012), red, Vector3(0, 1.72, f)))
	var tip := PrismMesh.new()
	tip.size = Vector3(0.27, 0.19, 0.012)
	_look.add_child(Build.node(tip, red, Transform3D(Basis(Vector3.BACK, PI), Vector3(0, 1.46, f)), "Tip"))
