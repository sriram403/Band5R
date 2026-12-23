class_name Turning
extends RefCounted

## A side turning off the lane with a shed at its far end: where the ordinary
## cars come from and go to (the user, 2026-12-23: they went round in a loop).
## One gravel track, square off the lane, then bending away behind a thicket.
## Table: `LevelLayout.TURNINGS`. Nothing vanishes here while anybody can see it
## (`TrafficCar._seen`); until then a car just stands in front of the shed.

const STEP := 0.5                 ## m between two points of a driven line
const LEAD := 8                   ## samples from the mouth where a car leaves or joins its lane
const SLOT := 8.0                 ## m between cars standing on the track
const SHED := Vector3(6.4, 3.4, 9.0)

var key := ""
var road: Route
var track: Route
var i := 0                        ## the lane's sample at its mouth
var side := 1.0                   ## +1 right of the lane's own direction
var moving: TrafficCar            ## the one car driving on the track now
var parked: Array[TrafficCar] = []
var _lines := {}


## The tracks are roads like any other: the ground, the trees and the map know them.
static func lay(b) -> void:
	for k in b.TURNINGS:
		var row: Array = b.TURNINGS[k]
		var r: Route = b.network.road(row[0])
		var at := r.point(row[1])
		var out := r.right(row[1]) * float(row[2])
		out.y = 0.0
		out = out.normalized()
		var on := r.forward(row[1]) * float(row[3])
		on.y = 0.0
		on = on.normalized()
		var pts := PackedVector2Array()
		for q in [[3.4, 0.0], [16.0, 0.0], [30.0, 5.0], [42.0, 18.0], [49.0, 36.0], [52.0, 52.0]]:
			var p: Vector3 = at + out * float(q[0]) + on * float(q[1])
			pts.append(Vector2(p.x, p.z))
		b._road("turning_" + String(k), pts, at.y, NAN, "gravel")


static func open(b, k: String) -> Turning:
	var row: Array = b.TURNINGS[k]
	var t := Turning.new()
	t.key = k
	t.road = b.network.road(row[0])
	t.i = row[1]
	t.side = row[2]
	t.track = b.network.road("turning_" + k)
	t._build(b, float(row[3]))
	return t


func _build(b, bend: float) -> void:
	var root := Node3D.new()
	root.name = "Turning_" + key
	var out := road.right(i) * side
	out.y = 0.0
	root.transform = Transform3D(Basis.looking_at(out.normalized(), Vector3.UP), road.point(i))
	b.world.add_child(root)
	# the shed stands over the track's end, its open front to the track
	var n := track.point_count()
	var f := track.forward(n - 3)
	f.y = 0.0
	f = f.normalized()
	var at := track.point(n - 1) - f * (SHED.z * 0.5 - 1.0)
	var shed := Node3D.new()
	shed.name = "Shed"
	b.world.add_child(shed)
	shed.global_transform = Transform3D(Basis.looking_at(f, Vector3.UP), at)
	var wall := ToonMat.make(Color(0.36, 0.37, 0.40))
	var roof := ToonMat.make(Color(0.20, 0.20, 0.23))
	var post := ToonMat.make(Color(0.80, 0.81, 0.83))
	for s in [-1.0, 1.0]:
		shed.add_child(Build.solid_box(Vector3(0.18, SHED.y + 1.0, SHED.z), wall, Vector3(s * SHED.x * 0.5, SHED.y * 0.5 - 0.5, 0), Vector3.ZERO, "Side"))
		shed.add_child(Build.solid_box(Vector3(0.24, SHED.y + 1.0, 0.24), post, Vector3(s * (SHED.x * 0.5 - 0.02), SHED.y * 0.5 - 0.5, SHED.z * 0.5 + 0.10), Vector3.ZERO, "Post"))
	shed.add_child(Build.solid_box(Vector3(SHED.x, SHED.y + 1.0, 0.18), wall, Vector3(0, SHED.y * 0.5 - 0.5, -SHED.z * 0.5), Vector3.ZERO, "Back"))
	shed.add_child(Build.solid_box(Vector3(SHED.x + 0.9, 0.16, SHED.z + 1.0), roof, Vector3(0, SHED.y + 0.12, 0), Vector3(3, 0, 0), "Roof"))
	shed.add_child(Build.box(Vector3(SHED.x, 0.34, 0.16), post, Vector3(0, SHED.y - 0.26, SHED.z * 0.5 + 0.14), Vector3.ZERO, "Lintel"))
	Build.join(shed)
	# growth in the bend, between the lane and the shed's open front
	var on := road.forward(i) * bend
	on.y = 0.0
	var mid := road.point(i) + out.normalized() * 30.0 + on.normalized() * 21.0
	Build.join(Thicket.grow(b.world, mid, 4.5, 5200 + i, "Thicket_" + key))


## The line a car drives, 0.5 m a point: from its own lane onto the track (`into`)
## or from the shed out to its lane. `d` is the way it goes along the lane.
func line(d: int, into: bool) -> PackedVector3Array:
	var k := d * (1 if into else -1)
	var id := "%d%s" % [d, into]
	if _lines.has(id):
		return _lines[id]
	var raw := PackedVector3Array()
	for j in range(-LEAD - 5, -4):
		raw.append(_lane(i + j * k, d))
	var a := raw[raw.size() - 1]
	var fa := road.forward(i - 5 * k) * float(k)
	var first := 5
	var z := track.point(first)
	var fz := track.forward(first)
	var reach := a.distance_to(z) * 0.5
	for j in range(1, 17):
		var t := float(j) / 16.0
		var p := a.bezier_interpolate(a + fa * reach, z - fz * reach, z, t)
		raw.append(p)
	for j in range(first + 1, track.point_count()):
		raw.append(track.point(j))
	var out := PackedVector3Array([raw[0]])
	var need := STEP
	for j in raw.size() - 1:
		var p := raw[j]
		var left := p.distance_to(raw[j + 1])
		while left >= need:
			p = p.move_toward(raw[j + 1], need)
			left -= need
			need = STEP
			out.append(p)
		need -= left
	for j in out.size():
		out[j].y = _height(out[j])
	if not into:
		out.reverse()
	_lines[id] = out
	return out


func _lane(at: int, d: int) -> Vector3:
	return road.point(at) - road.right(at) * TrafficCar.LANE_OFFSET * float(d)


func _height(p: Vector3) -> float:
	var on_lane := road.nearest(p.x, p.z)
	var on_track := track.nearest(p.x, p.z)
	var a := float(on_lane["height"])
	if int(on_track["index"]) < 0:
		return a + 0.05
	return lerpf(a, float(on_track["height"]), smoothstep(3.0, 6.0, float(on_lane["dist"]))) + 0.05


## Does a car going `d` along the lane cross the other lane here?
func crosses(d: int) -> bool:
	return side * float(d) > 0.0


## Is there a gap for `who`? Merging also needs its own lane clear behind it.
func gap(who: TrafficCar, d: int, merging: bool, secs: float) -> bool:
	for c in TrafficCar._all:
		if c == who or c.route != road or not c.active or c.off_road():
			continue
		var v := c.speed * float(c.direction)
		if not _lets(c.progress, v, d, merging, secs):
			return false
	var van := who.get_tree().get_first_node_in_group("camper") as Camper
	if van != null:
		var n := road.nearest(van.global_position.x, van.global_position.z)
		if int(n["index"]) >= 0 and float(n["dist"]) < 7.0:
			return _lets(float(n["index"]), van.linear_velocity.dot(road.forward(int(n["index"]))), d, merging, secs)
	return true


func _lets(at: float, v: float, d: int, merging: bool, secs: float) -> bool:
	var m := (float(i) - at) * Route.SAMPLE_SPACING
	if absf(m) < 8.0:
		return false
	if absf(v) < 0.8:
		return true
	var way := 1 if v > 0.0 else -1
	if not ((way == d and merging) or (way != d and crosses(d))):
		return true
	var to := m * float(way)
	return to < 0.0 or to / absf(v) > secs
