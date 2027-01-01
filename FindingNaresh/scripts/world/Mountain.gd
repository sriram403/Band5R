class_name Mountain
extends RefCounted

## P2's mountain (design/OPENING_NEW.md, last sections; the user, 2027-01-01): their house near the top, P1's road up to it
## in three legs, one above the other on the south side, so whoever stands on the porch sees the van on all of them and
## whoever slides down crosses the road three times. Over the top the road goes down the north side, back to the lane.
## This file is the shape only: where the road runs, how high everything is, where trees stand. Nothing is built here.
## The land is a smooth blend of `WAY` (x, z, height; the road) and `LAND` (the rest), see `shape`.

## From the lane's old sample LEAVES to its old sample JOINS. Between two points the height goes evenly.
const LEAVES := 490
const JOINS := 650
const WAY := [Vector3(-669, 4, 1698),
	# leg 1, easy, to the east
	Vector3(-600, 6, 1719), Vector3(-530, 9, 1762), Vector3(-440, 14, 1796), Vector3(-340, 19, 1805), Vector3(-262, 23, 1796),
	# first bend, left
	Vector3(-233, 24, 1786), Vector3(-224, 25, 1764), Vector3(-233, 26, 1742), Vector3(-262, 27, 1733),
	# leg 2, steeper, back west
	Vector3(-340, 32.5, 1728), Vector3(-425, 39, 1722),
	# second bend, right
	Vector3(-453, 40.5, 1712), Vector3(-463, 42, 1690), Vector3(-453, 43.5, 1667), Vector3(-427, 44.5, 1657),
	# leg 3, under the porch, to the east: here the nails fall
	Vector3(-340, 50, 1650), Vector3(-240, 57, 1650), Vector3(-140, 63, 1640), Vector3(-62, 66, 1602),
	# over the top and down the north side
	Vector3(-30, 64, 1530), Vector3(-60, 57, 1452), Vector3(-130, 50, 1402), Vector3(-220, 43, 1380), Vector3(-320, 35, 1380),
	Vector3(-395, 28, 1394), Vector3(-444, 23, 1418), Vector3(-471, 19, 1456),
	# third bend, back onto the lane
	Vector3(-475, 16, 1488), Vector3(-483, 14, 1508), Vector3(-500, 12.5, 1516), Vector3(-518, 11, 1508), Vector3(-526, 8.5, 1489)]
const LAND := [Vector3(-292, 99, 1541), Vector3(-284, 97, 1534), Vector3(-300, 97, 1536), Vector3(-292, 74, 1572), Vector3(-310, 66, 1585), Vector3(-270, 68, 1590), Vector3(-320, 72, 1545), Vector3(-291, 60, 1596),      # the last one: hollow, so a ball let go at the lookout stays in sight to the road
	
	Vector3(-240, 81, 1530), Vector3(-240, 82, 1505), Vector3(-215, 83, 1520), Vector3(-180, 86, 1500), Vector3(-130, 84, 1520),
	Vector3(-240, 76, 1560), Vector3(-240, 70, 1590), Vector3(-300, 74, 1500), Vector3(-340, 64, 1505), Vector3(-340, 62, 1530), Vector3(-340, 57, 1580),
	Vector3(-400, 56, 1540), Vector3(-400, 50, 1590), Vector3(-430, 40, 1560), Vector3(-280, 62, 1450), Vector3(-200, 68, 1450), Vector3(-370, 46, 1450),
	Vector3(-120, 72, 1460), Vector3(-100, 78, 1570), Vector3(-160, 76, 1580), Vector3(-480, 24, 1600), Vector3(-540, 10, 1640), Vector3(-530, 8, 1570),
	Vector3(-130, 44, 1720), Vector3(-130, 24, 1800), Vector3(-30, 42, 1690), Vector3(40, 42, 1560), Vector3(40, 22, 1700), Vector3(0, 34, 1440),
	Vector3(-260, 10, 1850), Vector3(-400, 5, 1850), Vector3(-540, 2, 1820), Vector3(-120, 24, 1340), Vector3(-300, 14, 1330), Vector3(-420, 12, 1350)]
## How many samples longer the lane is with the mountain in it: everything that stood at an old sample past JOINS stands at
## that number + SHIFT. The way's own length is made to fit it (a sample is 2 m, give or take a centimetre or two).
const SHIFT := 818

const MIDDLE := Vector2(-270, 1590)
const WIDE := Vector2(390, 292)      ## half the mountain's size; outside it the land is as it was
const REACH := 27.0                  ## m: how far one point of the lists counts
const CELL := 10.0

const HOUSE := Vector3(-240, 0, 1530)
const GATE := Vector2(-240, 1650)    ## where P2's drive meets the road
const LOOKOUT := Vector2(-291, 1543)  ## the rock beside the house, higher than the yard: from here the whole road up lies below you
const HUT := Vector2(-340, 1505)     ## the old cable lift
const LIFT := [Vector2(-331, 1503), Vector2(-299, 1825)]     ## its line: the top station beside the long slide's start, the foot south of the lowest road (CableLift)
const RUN := [Vector2(-340, 1512), Vector2(-340, 1560), Vector2(-344, 1620), Vector2(-345, 1690), Vector2(-350, 1765), Vector2(-356, 1840)]     ## the long slide

static var _grid := PackedFloat32Array()
static var _nx := 0
static var _nz := 0


## The lane's points on the mountain, `n` even steps from `a` to `b` (both on the old lane, with the points before and after).
static func way(before: Vector2, a: Vector2, b: Vector2, after: Vector2, n: int) -> PackedVector2Array:
	var c := PackedVector2Array([before, a])
	for k in range(1, WAY.size()):
		c.append(Vector2(WAY[k].x, WAY[k].z))
	c.append(b)
	c.append(after)
	var fine := PackedVector2Array()
	for k in range(1, c.size() - 2):
		for s in 60:
			fine.append(c[k].cubic_interpolate(c[k + 1], c[k - 1], c[k + 2], float(s) / 60.0))
	fine.append(b)
	var length := 0.0
	for k in range(1, fine.size()):
		length += fine[k].distance_to(fine[k - 1])
	var step := length / float(n)
	if absf(step - 4.0) > 0.03:
		push_warning("Mountain.SHIFT does not fit the way: %.1f m long, a sample every %.3f m, %d would fit" % [length, step * 0.5, roundi(length / 4.0) * 2 - (JOINS - LEAVES)])
	var out := PackedVector2Array()
	var gone := 0.0
	var next := 1
	for k in range(1, fine.size()):
		var d := fine[k].distance_to(fine[k - 1])
		while next < n and gone + d >= step * next:
			out.append(fine[k - 1].lerp(fine[k], (step * next - gone) / d))
			next += 1
		gone += d
	out.append(b)
	return out


## 0 outside the mountain, 1 well on it.
static func on_it(x: float, z: float) -> float:
	var d := Vector2((x - MIDDLE.x) / WIDE.x, (z - MIDDLE.y) / WIDE.y).length()
	return 1.0 - smoothstep(0.78, 1.0, d)


static func row_near(z: float) -> bool:
	return absf(z - MIDDLE.y) < WIDE.y


## The land's height there, `h` what it would be without the mountain.
static func shape(x: float, z: float, h: float) -> float:
	if absf(x - MIDDLE.x) >= WIDE.x or absf(z - MIDDLE.y) >= WIDE.y:
		return h
	var w := on_it(x, z)
	if w <= 0.0:
		return h
	if _grid.is_empty():
		_solve()
	var u := (x - MIDDLE.x + WIDE.x) / CELL
	var v := (z - MIDDLE.y + WIDE.y) / CELL
	var i := clampi(int(u), 0, _nx - 2)
	var j := clampi(int(v), 0, _nz - 2)
	var a := lerpf(_grid[j * _nx + i], _grid[j * _nx + i + 1], u - i)
	var b := lerpf(_grid[(j + 1) * _nx + i], _grid[(j + 1) * _nx + i + 1], u - i)
	# the old hills' small waves stay on it, a little, or it looks poured
	return lerpf(h, lerpf(a, b, v - j) + 0.12 * h * smoothstep(12.0, 30.0, _off_way(x, z)), w)


static func _off_way(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var best := INF
	for k in WAY.size() - 1:
		var a := Vector2(WAY[k].x, WAY[k].z)
		var b := Vector2(WAY[k + 1].x, WAY[k + 1].z)
		if absf(p.x - a.x) < 130.0 and absf(p.y - a.y) < 130.0:
			best = minf(best, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	return sqrt(best)


static func _solve() -> void:
	var pts := PackedVector3Array()
	for k in WAY.size() - 1:
		var n := maxi(1, roundi(Vector2(WAY[k].x - WAY[k + 1].x, WAY[k].z - WAY[k + 1].z).length() / 16.0))
		for s in n:
			pts.append((WAY[k] as Vector3).lerp(WAY[k + 1], float(s) / n))
	pts.append(WAY[WAY.size() - 1])
	for p: Vector3 in LAND:
		pts.append(p)
	_nx = int(WIDE.x * 2.0 / CELL) + 2
	_nz = int(WIDE.y * 2.0 / CELL) + 2
	_grid.resize(_nx * _nz)
	const K := -0.5 / (REACH * REACH)
	for j in _nz:
		var z := MIDDLE.y - WIDE.y + j * CELL
		for i in _nx:
			var x := MIDDLE.x - WIDE.x + i * CELL
			var top := 0.0
			var all := 0.0
			var d_best := INF
			var h_best := 0.0
			for p in pts:
				var d2 := (p.x - x) * (p.x - x) + (p.z - z) * (p.z - z)
				if d2 < d_best:
					d_best = d2
					h_best = p.y
				if d2 < 14000.0:
					var w := exp(d2 * K)
					top += w * p.y
					all += w
			_grid[j * _nx + i] = (top + 1e-6 * h_best) / (all + 1e-6)


## How white the ground is up there, whatever the weather does to the land below.
static func snow(x: float, z: float, y: float) -> float:
	return on_it(x, z) * smoothstep(7.0, 20.0, y)


# --- what grows there -----------------------------------------------------------------

## How thick the wood is there, 0 to 1; -1: not on the mountain.
static func forest(x: float, z: float) -> float:
	if on_it(x, z) < 0.5:
		return -1.0
	# the wood to roam in: behind the house and over to the hut, down to the road on the north side
	if z < 1540.0 and z > 1385.0 and x > -440.0 and x < -60.0:
		return 0.62
	# the open south side: the porch looks over it
	if x > -440.0 and x < -130.0 and z > 1540.0:
		return 0.12
	return 0.45


## Nothing grows here: the house and its yard, the paths of the great wood, and all that is `built`.
static func bare(x: float, z: float) -> bool:
	if absf(z - MIDDLE.y) >= WIDE.y or absf(x - MIDDLE.x) >= WIDE.x:
		return false
	return Vector2(x, z).distance_to(Vector2(HOUSE.x, HOUSE.z)) < 24.0 or built(x, z) or BigWood.keeps_clear(x, z)


## The drive, the hut, the lift, the rock with the view, the long slide.
static func built(x: float, z: float) -> bool:
	var p := Vector2(x, z)
	if p.distance_to(HUT) < 15.0 or p.distance_to(LOOKOUT) < 14.0:
		return true
	if absf(x - GATE.x) < 9.0 and z > HOUSE.z and z < GATE.y:
		return true
	if p.distance_to(Geometry2D.get_closest_point_to_segment(p, LIFT[0], LIFT[1])) < 5.5 or p.distance_to(LIFT[1]) < 11.0:
		return true
	for k in RUN.size() - 1:
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, RUN[k], RUN[k + 1])) < 8.5:
			return true
	return false
