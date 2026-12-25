class_name KnotSolver
extends RefCounted

## The way out of a KnotPuzzle from where the cars stand now, for drivers who sort it out by themselves. The same rules as
## design/junctions/knot.js, one sign as far as he gets. Plain numbers only, so it can run on a worker thread.

const ON := 1
const BACK := 2
const KNOCK := 0

var tracks: Array = []            ## per car: Array[Vector2i]
var longs: Array[int] = []
var minds: Array[int] = []
var least: Array[int] = []
var begins: Array[int] = []
var ends: Array[int] = []         ## his nose here: he is away
var walls := {}                   ## spaces of the cars that wait behind


func _cells(at: Array, but: int) -> Dictionary:
	var d := walls.duplicate()
	for i in at.size():
		if i == but or at[i] < 0:
			continue
		for k in longs[i]:
			if at[i] - k >= 0:
				d[tracks[i][at[i] - k]] = true
	return d


## The pushy ones take every space before them.
func _settle(at: Array) -> void:
	var again := true
	while again:
		again = false
		for i in at.size():
			if minds[i] != TrafficCar.Mind.AGGRESSIVE or at[i] < 0:
				continue
			var d := _cells(at, i)
			while at[i] >= 0 and not d.has(tracks[i][at[i] + 1]):
				at[i] = at[i] + 1 if at[i] + 1 < ends[i] else -1
				again = true


## State: [noses, awake, made]. Empty: he won't.
func _after(s: Array, i: int, what: int) -> Array:
	var at: Array = s[0].duplicate()
	var awake: Array = s[1]
	var made: bool = s[2]
	if at[i] < 0:
		return []
	if what == KNOCK:
		if awake[i]:
			return []
		awake = awake.duplicate()
		awake[i] = true
		return [at, awake, made]
	if not awake[i] or minds[i] == TrafficCar.Mind.AGGRESSIVE or (minds[i] == TrafficCar.Mind.ARROGANT and not made):
		return []
	if what == ON and minds[i] == TrafficCar.Mind.CAREFUL:
		var d := _cells(at, i)
		for k in range(at[i] + 1, ends[i] + 1):
			if d.has(tracks[i][k]):
				return []
	var moved := false
	while at[i] >= 0:
		var d := _cells(at, i)
		if what == ON:
			if d.has(tracks[i][at[i] + 1]):
				break
			at[i] = at[i] + 1 if at[i] + 1 < ends[i] else -1
		else:
			if at[i] <= least[i] or d.has(tracks[i][at[i] - longs[i]]):
				break
			at[i] -= 1
			made = made or at[i] < begins[i]
		moved = true
		_settle(at)
	return [at, awake, made] if moved else []


## [[car, what], ...] until all are away; empty when there is none (or it is solved).
func plan(at: Array, awake: Array, made: bool) -> Array:
	var from := [at.duplicate(), awake.duplicate(), made]
	_settle(from[0])
	var todo := [from]
	var came := [[-1, 0, 0]]
	var seen := {str(from): true}
	var h := 0
	while h < todo.size() and h < 20000:
		var s: Array = todo[h]
		if s[0].all(func(p: int) -> bool: return p < 0):
			var way := []
			while came[h][0] >= 0:
				way.push_front([came[h][1], came[h][2]])
				h = came[h][0]
			return way
		for i in s[0].size():
			for what: int in [ON, BACK, KNOCK]:
				var n := _after(s, i, what)
				if n.is_empty():
					continue
				var key := str(n)
				if seen.has(key):
					continue
				seen[key] = true
				todo.append(n)
				came.append([h, i, what])
		h += 1
	return []
