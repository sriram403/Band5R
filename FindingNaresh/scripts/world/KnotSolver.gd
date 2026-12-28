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
## He pulled out into the wrong lane: backed up to space `tuck` he is in his own again and goes on along `clean`; from then
## on his place is counted from OWN. -1: he never was in the wrong one.
const OWN := 1000
var clean: Array = []
var tuck: Array[int] = []
var walls := {}                   ## spaces of the cars that wait behind


## The space `p` of car `i`.
func _space(i: int, p: int) -> Vector2i:
	return clean[i][p - OWN] if p >= OWN - 100 else tracks[i][p]


func _on(i: int, p: int) -> int:
	return -1 if p + 1 >= (OWN + ends[i] - 2 if p >= OWN - 100 else ends[i]) else p + 1


func _last(i: int, p: int) -> int:
	return OWN + ends[i] - 2 if p >= OWN - 100 else ends[i]


func _cells(at: Array, but: int) -> Dictionary:
	var d := walls.duplicate()
	for i in at.size():
		if i == but or at[i] < 0:
			continue
		for k in longs[i]:
			d[_space(i, at[i] - k)] = true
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
			while at[i] >= 0 and not d.has(_space(i, at[i] + 1)):
				at[i] = _on(i, at[i])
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
		for k in range(at[i] + 1, _last(i, at[i]) + 1):
			if d.has(_space(i, k)):
				return []
	var moved := false
	while at[i] >= 0:
		var d := _cells(at, i)
		if what == ON:
			if d.has(_space(i, at[i] + 1)):
				break
			at[i] = _on(i, at[i])
		else:
			var own := OWN if at[i] >= OWN - 100 else 0
			if at[i] - own <= least[i] or d.has(_space(i, at[i] - longs[i])):
				break
			at[i] -= 1
			made = made or at[i] - own < begins[i]
			if own == 0 and tuck[i] >= 0 and at[i] <= tuck[i]:
				at[i] += OWN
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
