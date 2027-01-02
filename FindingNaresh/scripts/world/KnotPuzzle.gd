class_name KnotPuzzle
extends JunctionJam

## The three junctions as puzzles (the user, 2026-12-25: "give me ur easy, medium and hardest … with actual solution").
## The rules and the numbers are those of `design/junctions/knot.js` and `page.html`, where a solver proves that each one
## can be solved and that no mistake locks anybody out. Here real cars drive them: the junction is laid out in spaces,
## a car fills two (a truck three) and may only roll into a space that is free. One sign on or back carries him as far
## as he gets, so the page's solution is the solution here, sign for sign.
## Column 0 is far west, 8 is the side road; row 0 the lane going east, 1 the lane going west, 2 and on down the side
## road. `narrow`: snow leaves the side road one car wide. Behind a car stands the next one of the queue (`tail`).

const CELL := 3.0                 ## m a space is long
const WEST := -3                  ## the grid's ends
const EAST := 18
const SOUTH := 9
const MOUTH := 8                  ## the column that goes into the side road
const EXTRA := 5                  ## spaces of line before and after the grid
const SEES_IT := 5.0              ## s a clear way out has to stay clear before a driver goes unasked
const M := TrafficCar.Mind
var level := "easy"
var number := 0                   ## which one of its kind (KnotLevels)
var optional := false             ## nobody has to: left alone the drivers sort it out (KnotEvents)
var narrow := false
var made := false                 ## somebody backed up behind where he stood: now the arrogant one moves too
var signs := 0                    ## given since it stands there
var moved := 0                    ## those that were followed, and the one on his phone woken
var _seen := {}                   ## space -> who is in it, new every tick
var _banks: Node3D


## One of them: where he is in spaces of his own track. `at` is the space his nose is in or rolls into.
class Piece extends JunctionJam.Car:
	var track: Array[Vector2i] = []
	var spaces := 2
	var begins := 0
	var at := 0
	var least := 0                 ## as far back as he can
	var out_no := 0                ## his nose here: out of the junction
	var stands := PackedFloat32Array()      ## m along the line with his nose in space k
	var tail := false              ## only the next one in the queue
	var into := false              ## he wants into the side road
	var tuck := -1                 ## his nose at this space or behind: back in his own lane (-1: he never left it)
	var strayed := false           ## stands in the wrong lane now
	var home_way: Array = []       ## [track, out_no] once he is back in his own lane
	var parked := false            ## nobody in it, stands there for a delivery
	var way0: Array = []           ## ... and as he stands at the start
	var called := 0                ## times he has said something about the players


static func make(t: Traffic, which: String, n := 0, at := AT, there: Turning = null) -> KnotPuzzle:
	var j: KnotPuzzle = load("res://scripts/world/KnotGate.gd").new() if which == "first" else KnotPuzzle.new()
	j.name = "Knot_%s_%d_%s" % [which, n, at]
	j.level = which
	j.number = n
	j.traffic = t
	j.turning = there if there != null else t.turnings[at]
	assert(j.turning.side > 0.0)          # the spaces are laid out for a side road on the right
	j.process_physics_priority = 20
	j.narrow = KnotLevels.ALL[which][n]["narrow"]
	t.add_child(j)
	j._make()
	if j.narrow:
		j._bank(true)
		j._bank(false)
	return j


## The spaces from one side to the other, with `EXTRA` more at both ends. Same as `track` in knot.js.
static func spaces_of(from: String, to: String, shift: Variant, slim: bool) -> Array[Vector2i]:
	var o: Array[Vector2i] = []
	var up := MOUTH if slim else MOUTH - 1
	if from == "S":
		var last := 1 if to == "W" else 0
		for r in range(SOUTH + EXTRA, last - 1, -1):
			o.append(Vector2i(up, r))
		if to == "W":
			for x in range(up - 1, WEST - EXTRA - 1, -1):
				o.append(Vector2i(x, 1))
		else:
			for x in range(up + 1, EAST + EXTRA + 1):
				o.append(Vector2i(x, 0))
		return o
	if shift is Array:                    # pulled out at shift[0], back in at shift[1] (easy.js)
		var d := 1 if from == "W" else -1
		var mine := 0 if from == "W" else 1
		var a := WEST - EXTRA if from == "W" else EAST + EXTRA
		for part: Array in [[a, int(shift[0]), mine], [int(shift[0]), int(shift[1]), 1 - mine], [int(shift[1]), EAST + EXTRA if from == "W" else WEST - EXTRA, mine]]:
			for q in range(int(part[0]), int(part[1]) + d, d):
				o.append(Vector2i(q, int(part[2])))
		return o
	var step := 1 if from == "W" else -1
	var own := 0 if from == "W" else 1
	var row := own if shift == null else 1 - own
	var x := WEST - EXTRA if from == "W" else EAST + EXTRA
	var stop := MOUTH if to == "S" else EAST + EXTRA if to == "E" else WEST - EXTRA
	while true:
		o.append(Vector2i(x, row))
		if to != "S" and shift != null and x == int(shift):
			row = own
			o.append(Vector2i(x, row))
		if x == stop:
			break
		x += step
	if to == "S":
		for r in range(row + 1, SOUTH + EXTRA + 1):
			o.append(Vector2i(MOUTH, r))
	return o


## The middle of a space on the ground.
func place(q: Vector2i) -> Vector3:
	if q.y <= 1:
		var mid := 8.0 if narrow else 7.5
		return spot((float(q.x) - mid) * CELL, 2.4 if q.y == 0 else -2.4)
	var on := (2.4 + float(q.y - 1) * CELL - 3.4) / Route.SAMPLE_SPACING
	var k := maxi(0, floori(on))
	var t := turning.track
	var p := t.point(k).lerp(t.point(k + 1), on - float(k)) if on >= 0.0 else t.point(0) + t.forward(0) * on * Route.SAMPLE_SPACING
	var off := 0.0 if narrow else -Turning.BESIDE if q.x == MOUTH else Turning.BESIDE
	p += t.right(k) * off
	p.y = turning._height(p)
	return p


func _make() -> void:
	var rows: Array = KnotLevels.ALL[level][number]["cars"]
	for k in rows.size():
		var r: Array = rows[k]
		var track := spaces_of(r[0], r[1], r[2], narrow)
		var front := EXTRA + int(r[3])
		var c := _piece(str(k + 1), r, track, front, int(r[4]), r[5], r[7], r[8])
		c.least = front - int(r[6])
		if r[2] is Array:
			c.tuck = EXTRA + absi(int(r[2][0]) - (WEST if r[0] == "W" else EAST))
			if not rows.any(func(o: Array) -> bool: return o.size() > 9):      # nothing parked there: back in his lane he stays in it
				c.tuck -= 1
				var own := spaces_of(r[0], r[1], null, narrow)
				c.home_way = [own, own.size() - 2]
				c.way0 = [c.track, c.out_no]
		c.parked = r.size() > 9
		c.tail = c.parked
		if KnotLevels.ALL[level][number].get("alone", false):
			continue
		# the next one of the queue right behind as far as he can back; the pushy never back, and down the one-car road
		# nobody can wait: the others have to get in there
		if r[5] != M.AGGRESSIVE and not (r[0] == "S" and narrow):
			var clean := spaces_of(r[0], r[1], null, narrow)
			var nose := c.least - int(r[4])
			var on := clean.find(track[nose])
			var tr := clean if on >= 0 else track
			var t := _piece("%d behind" % (k + 1), r, tr, on if on >= 0 else nose, 2, [M.PASSIVE, M.ARROGANT, M.CAREFUL][(k + number) % 3], ["hatch", "estate", "van"][k % 3], (k + 1) % 5)
			t.tail = true
			t.least = t.begins


func _piece(nm: String, r: Array, track: Array[Vector2i], front: int, long: int, mind: int, kind: String, paint: int) -> Piece:
	var c := Piece.new()
	c.jam = self
	c.name = "Knot_%s_%s" % [level, nm.replace(" ", "_")]
	c.who = nm
	c.kind = kind
	c.paint_no = paint
	c.mind = mind
	c.track = track
	c.spaces = long
	c.begins = front
	c.into = r[1] == "S"
	c.out_no = track.size() - 2
	_line_of(c)
	c.start = c.stands[front]
	c.out_at = c.stands[c.out_no] - 0.2
	c.back_to = 0.0
	c.traffic = traffic
	# into the side road he counts as going the way he came along the lane
	var way: int = {"E": 1, "W": -1, "S": 1 if r[0] == "W" else -1}[r[1]]
	c.configure(turning.road, 12, turning.road.point_count() - 12, turning.i, way)
	c.set_temper(TrafficCar.Temper.NORMAL)
	add_child(c)
	c.set_meta("prompt", "Wave")
	c.set_meta("prompt_fn", _prompt.bind(c))
	c.set_meta("callback", _pressed.bind(c))
	c.set_active(false)
	cars.append(c)
	return c


## Backed up behind where he pulled out: from here on he keeps to his own lane.
func _tuck(c: Piece) -> void:
	c.strayed = false
	if not c.home_way.is_empty():
		_take(c, c.home_way)
	print("[jam] %s is back in his own lane" % c.who)


## The same place on another way.
func _take(c: Piece, way: Array) -> void:
	var n := _nose_at(c)
	c.track = way[0]
	c.out_no = way[1]
	c.stands = PackedFloat32Array()
	_line_of(c)
	c._line = c.lines[0]
	c._line_end = float(c._line.size() - 1) * LEN
	c.out_at = c.stands[c.out_no] - 0.2
	c._line_s = lerpf(c.stands[floori(n)], c.stands[mini(ceili(n), c.stands.size() - 1)], n - floorf(n))


const FINE := 12

## His line through the middles of his spaces, the corners driven round, a point each `LEN`; and where his middle is
## on it for each space.
func _line_of(c: Piece) -> void:
	var raw := _middles(c)
	var far := PackedFloat32Array([0.0])
	for k in range(1, raw.size()):
		far.append(far[k - 1] + raw[k].distance_to(raw[k - 1]))
	var line := PackedVector3Array()
	var k := 0
	var s := 0.0
	while s < far[far.size() - 1]:
		while far[k + 1] < s:
			k += 1
		line.append(raw[k].lerp(raw[k + 1], (s - far[k]) / maxf(0.001, far[k + 1] - far[k])))
		s += LEN
	c.lines.assign([line])
	for n in c.track.size():
		var mid := clampf(float(n) - float(c.spaces - 1) * 0.5, 0.0, float(c.track.size() - 1)) * FINE
		var lo := mini(int(mid), far.size() - 2)
		c.stands.append(lerpf(far[lo], far[lo + 1], mid - float(lo)))


## The way itself, `FINE` points to a space.
func _middles(c: Piece) -> PackedVector3Array:
	var raw := PackedVector3Array()
	for k in c.track.size() - 1:
		var a := place(c.track[k])
		var b := place(c.track[k + 1])
		for f in FINE:
			raw.append(a.lerp(b, float(f) / FINE))
	raw.append(place(c.track[c.track.size() - 1]))
	for turn in 2:
		var soft := raw.duplicate()
		for k in raw.size():
			var w := mini(6, mini(k, raw.size() - 1 - k))
			var sum := Vector3.ZERO
			for q in range(k - w, k + w + 1):
				sum += raw[q]
			soft[k] = sum / float(2 * w + 1)
		raw = soft
	return raw


# --- setting it up

func start_now() -> void:
	for p: Variant in _press.keys():      # a hand still up from before means nothing to these
		_guide_ends(p)
	sleep(false)
	turning.set_narrow(narrow)
	for c: Piece in cars:
		c.route = turning.road            # it is another one once the windmill junction is open
		if not c in TrafficCar._all:
			TrafficCar._all.append(c)
	for c: Piece in cars:
		if c.tuck >= 0:
			c._line_s = c.start
			c.at = c.begins
			if not c.strayed and not c.home_way.is_empty():
				_take(c, c.way0)
			c.strayed = true
	super()
	made = false
	_way_for = ""
	_way = []
	signs = 0
	moved = 0
	for c: Piece in cars:
		c.at = c.begins
		if c.parked:
			c.man.visible = false
	_near_t = 0.0
	_plead_t = 0.0
	_pleaded = false
	_bank(narrow)
	_count()
	print("[jam] the %s junction, number %d, at %s" % [level, number, turning.key])


func clear_away() -> void:
	super()
	if turning.leaving is Car:
		turning.leaving = null


## Another one is set up: this one goes, and its snow with it.
func put_off() -> void:
	sleep(false)
	clear_away()
	_bank(false)
	turning.set_narrow(false)
	for c in cars:                        # nobody has to look at them until they are needed again
		TrafficCar._all.erase(c)


## Ploughed snow on both sides of the side road, from just off the lane to the ramp: one car wide between.
func _bank(there: bool) -> void:
	if _banks != null:
		_banks.visible = there
		_banks.process_mode = Node.PROCESS_MODE_INHERIT if there else Node.PROCESS_MODE_DISABLED
		for b in _banks.find_children("*", "CollisionShape3D", true, false):
			(b as CollisionShape3D).disabled = not there
		return
	if not there:
		return
	_banks = Node3D.new()
	_banks.name = "SnowBanks"
	turning.road_side().add_child(_banks)
	var mat := SnowMat.make(Color(0.70, 0.71, 0.74), 0.0, 0.95, 0.0, "cull_disabled")
	for side: float in [-1.0, 1.0]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var faces := PackedVector3Array()
		var before: Array = []
		for k in range(2, Turning.RAMP - 1):
			var ends := smoothstep(1.0, 4.0, float(k)) * (1.0 - smoothstep(float(Turning.RAMP - 5), float(Turning.RAMP - 2), float(k)))
			var lump := 1.0 + 0.22 * sin(float(k) * 2.1 + side) + 0.12 * sin(float(k) * 5.3)
			var now: Array = []
			for q in [[1.45, -0.15], [1.85, 0.55], [2.5, 0.85], [3.3, 0.5], [4.4, -0.2]]:
				var p := turning.track.point(k) + turning.track.right(k) * side * (float(q[0]) + 0.12 * sin(float(k) * 3.7 + float(q[0])))
				p.y += float(q[1]) * lump * ends if float(q[1]) > 0.0 else float(q[1])
				now.append(p)
			if not before.is_empty():
				for n in 4:
					Turning._quad(st, faces, before[n], before[n + 1], now[n + 1], now[n])
			before = now
		Turning._solid(_banks, st, faces, mat, "Bank")


# --- the spaces

## m along his line -> the space his nose is in, with what is left of the next one.
func _nose_at(c: Piece) -> float:
	var k := clampi(c.at, 1, c.stands.size() - 2)
	while k > 0 and c.stands[k] > c._line_s:
		k -= 1
	while k < c.stands.size() - 2 and c.stands[k + 1] <= c._line_s:
		k += 1
	return float(k) + clampf((c._line_s - c.stands[k]) / maxf(0.01, c.stands[k + 1] - c.stands[k]), 0.0, 1.0)


## Who is in which space: from his tail to his nose, and the one he rolls into.
func _count() -> void:
	_seen.clear()
	for c: Piece in cars:
		if c.knot:
			_fill(c)


func _fill(c: Piece) -> void:
	var n := _nose_at(c)
	# told to turn back he still rolls on while he brakes: that space stays his until he stands
	var roll := n + c._way * c.speed * c.speed / 12.0 / CELL
	var low := mini(floori(minf(n, roll) + 0.06), c.at) - c.spaces + 1
	for k in range(maxi(0, low), mini(c.track.size() - 1, maxi(ceili(maxf(n, roll) - 0.06), c.at)) + 1):
		_seen[c.track[k]] = c


func _open(c: Piece, k: int) -> bool:
	if k < 0 or k >= c.track.size():
		return false
	var o: Variant = _seen.get(c.track[k])
	return o == null or o == c


## The first one on his way out, by spaces; null: free.
func _on_way(c: Piece) -> Piece:
	for k in range(c.at + 1, c.out_no + 1):
		if not _open(c, k):
			return _seen[c.track[k]]
	return null


## The queue at the end: he goes as soon as everybody still on his way drives off with nothing before him.
func _may_follow(c: Piece) -> bool:
	for k in range(c.at + 1, c.out_no + 1):
		var o: Piece = _seen.get(c.track[k])
		if o != null and o != c and (o.order != ON or _on_way(o) != null):
			return false
	# nor head on into somebody who has just set off: where both go, they go the same way
	for o: Piece in cars:
		if o == c or not o.knot or o.order != ON:
			continue
		var last := -1
		for k in range(c.at + 1, c.out_no + 1):
			var n := o.track.find(c.track[k])
			if n < maxi(0, o.at - o.spaces + 1) or n > o.out_no:
				continue
			if n < last:
				return false
			last = n
	return true


## He turns across the oncoming lane: whoever comes there goes first.
func _lets_by(c: Piece) -> bool:
	if not c.into or c.track[0].y != 0:
		return false
	return cars.any(func(o: Piece) -> bool:
		var k := o.track.find(Vector2i(MOUTH, 1))
		return o != c and o.knot and not o.strayed and k >= 0 and o.at - o.spaces < k)


## Everybody of the puzzle has gone or is driving out with nothing before him: nothing can go wrong any more.
func _all_off() -> bool:
	return cars.all(func(c: Piece) -> bool: return c.tail or not c.knot or (c.order == ON and c.speed > 0.5 and _on_way(c) == null))


func _clear(c: Car) -> bool:
	return _in_his_way(c) == null


## By spaces for the cars of the knot; the van and strangers by what stands on his line.
func _in_his_way(c: Car) -> Node3D:
	var o := _on_way(c)
	if o != null:
		return o
	var near: Array[Node3D] = []
	for t in TrafficCar._all:
		if not (t is Piece and (t as Piece).knot) and t.active and t.visible and t.speed < 1.0 and t._pos.distance_squared_to(c._pos) < 900.0:
			near.append(t)
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van != null and van.global_position.distance_squared_to(c._pos) < 900.0:
		near.append(van)
	for n in near:
		var b := box_of(n)
		var s := c._line_s + 0.75
		while s < c.out_at:
			if gap_of(_box(c, s), b) < 0.25:
				return n
			s += 0.75
	return null


func _limit(c: Car) -> float:
	return c.out_at + 2.0


func _crowded(_c: Car) -> bool:
	return false


## The other cars on the lane stop before the first space from either side: in a queue of their own, out of the puzzle.
func hold_off(o: TrafficCar) -> void:
	if not on or (o is Piece and (o as Piece).jam == self):
		return
	var line := (float(WEST) - 1.0 if o.direction > 0 else float(EAST) + 1.0) - float(MOUTH)
	var along := (float(turning.i) + line * CELL / Route.SAMPLE_SPACING - o.progress) * float(o.direction) * Route.SAMPLE_SPACING
	if along > o.body_half - 1.0:
		o._consider(cars[0], along, o.lane_offset, 0.0, 0.9, 0.0, 1.0)


## Nobody sorts it out for the players.
func _give_way() -> void:
	pass


func knotted() -> int:
	return cars.filter(func(c: Piece) -> bool: return c.knot and not c.tail).size()


# --- every tick

## Those on their way down the side road stand nose to tail, and move up as the first ones are gone in the dark.
func _move_up() -> void:
	var line: Array[Car] = []
	for c in cars:
		if c.active and not c.knot and c.spur == TrafficCar.Spur.ARRIVING and c._at == turning:
			line.append(c)
	line.sort_custom(func(a: Car, b: Car) -> bool: return a._line_s > b._line_s)
	var ahead := turning.parked.filter(func(o: TrafficCar) -> bool: return o.visible).size()
	for c in line:
		c._line_end = maxf(c._line_s, float(c._line.size() - 1) * LEN - 1.5 - c.body_half - Turning.SLOT * float(ahead))
		ahead += 1
	# the last one down keeps the narrow road shut for those who want out
	if not on and not line.is_empty() and (turning.moving == null or turning.moving is Piece):
		turning.moving = line.back()


func _physics_process(delta: float) -> void:
	_hands_tick(delta)
	_move_up()
	if not on:
		_look_t -= delta
		if _look_t <= 0.0:
			_look_t = 0.5
			_tidy()
		return
	_count()
	for c in cars:
		if c.knot:
			_mood(c, delta)
	_talk(delta)
	_plead(delta)
	_think()
	_horn()
	idle = idle + delta if away() < 60.0 else idle
	var last: Piece = null
	for c: Piece in cars:
		if c.knot:
			last = c
	if last != null:                      # nobody else in or out of the side road until all are through
		turning.moving = last
		turning.leaving = last
		return
	on = false
	turning.leaving = null
	turning.moving = null
	_move_up()
	print("[jam] the %s junction is free after %d signs" % [level, signs])


## What the driver wants by himself. The same as on the page: only the pushy one moves unasked, into every gap; anybody
## else only once his whole way has been clear for a while.
func _mood(car_: Car, delta: float) -> void:
	var c := car_ as Piece
	c.knocked -= delta
	c.arm_t = maxf(0.0, c.arm_t - delta)
	_act(c, delta)
	if not c._looked:
		return
	var dt := TrafficCar.LOOK_EVERY
	if _van_gone(c, dt):
		return
	var through := _clear(c)
	c.clear_t = c.clear_t + dt if through else minf(c.clear_t, 0.0)
	if c.tail:
		if c.order == NONE and (knotted() == 0 if c.parked else _all_off()) and _may_follow(c):
			c.man.visible = true              # the parked one: its driver is back
			_go(c, ON)
		return
	if c.mind == M.CARELESS and not c.awake:
		return
	if c.speed < 0.05 and not through and c.arm_t <= 0.0:
		c.toot_in -= dt
		if c.toot_in <= 0.0 and c._anyone_within(90.0):
			c.toot_in = {M.PASSIVE: 45.0, M.CAREFUL: 35.0, M.CARELESS: 30.0, M.ARROGANT: 16.0, M.AGGRESSIVE: 10.0}[c.mind] * randf_range(0.7, 1.3)
			c.honk()
	if c.order != NONE:
		return
	var p := _in_front(c)
	if p != null and through:
		_spited(c, p, dt)
		return
	if c.spite != null and not c.forcing:
		Spite.at_last(c)
	if c.mind == M.AGGRESSIVE:
		c.room_t = c.room_t + dt if _open(c, c.at + 1) or c._line_s < c.stands[c.at] - 0.2 else 0.0
		if c.room_t > 0.6:
			_go(c, ON)
			_speak(c, "going" if through else "gap")
			c.honk()
	elif level == "second" and not cars.any(func(o: Piece) -> bool: return o.knot and o.strayed):
		c.room_t = c.room_t + dt if _may_follow(c) and not _lets_by(c) else 0.0      # all back in their lanes: they roll off one after the other
		if c.room_t > 0.7:
			_go(c, ON)
			_speak(c, "going")
	elif c.clear_t > (2.0 if level in ["first", "second"] else SEES_IT) and _may_follow(c):
		_go(c, ON)
		_speak(c, "going")


func _go(car_: Car, what: int) -> void:
	var c := car_ as Piece
	c.next = NONE
	c.late = 0.0
	c.room_t = 0.0
	if c.strayed and _nose_at(c) <= float(c.tuck) + 0.3:
		_tuck(c)
	var n := _nose_at(c)
	c.at = ceili(n - 0.06) if what == ON else floori(n + 0.06)
	if what == BACK:
		c.forcing = false
		c.gave = true
		c.until = c.stands[c.least] - 0.3
	c.order = what
	c.gap_m = 0.0
	c.order_t = 0.0
	c._look_t = 0.0


func _drive(car_: Car, delta: float) -> void:
	var c := car_ as Piece
	c._touch_t = maxf(0.0, c._touch_t - delta)
	var way := 1 if c.order == ON else -1
	# the next space, in time to roll on without stopping
	if c.order == ON:
		while c.at < c.out_no and c.stands[c.at] - c._line_s < 1.8 and _open(c, c.at + 1):
			c.at += 1
			_fill(c)
	elif c.order == BACK:
		while c.at > c.least and c._line_s - c.stands[c.at] < 1.0 and _open(c, c.at - c.spaces):
			c.at -= 1
			_fill(c)
	_van_came(c)
	var to_go := float(way) * (c.stands[c.at] - c._line_s) if c.order != NONE else 0.0
	if c._looked and c.order != NONE:
		c.gap_m = _free(c, way, 4.0, false)
	var top := 0.0
	if c.order == ON:
		top = 4.0 if c.clear_t > 0.0 or c.tail else 2.6
		if c.forcing:
			top = 6.0 if Spite.flees(c) else [1.0, 1.0, 1.2, 1.1, 4.5][c.mind]
	elif c.order == BACK:
		top = 2.2
	if c.order != NONE and float(way) * c._way < 0.0 and c.speed > 0.05:
		top = 0.0                         # stops before it changes gear
	elif c.order != NONE:
		c._way = float(way)
	if c._touch_t > 0.0:
		top = 0.0
	top = minf(top, sqrt(3.0 * maxf(0.0, minf(to_go, c.gap_m - 0.08))))
	c.speed = move_toward(c.speed, top, (6.0 if top < c.speed else 1.6) * delta)
	var step := c.speed * delta
	c._line_s += step * c._way
	made = made or c._line_s < c.stands[c.begins] - 1.0      # really backed, not only told to
	if c.forcing:
		_force(c)
	c.gap_m -= step
	c.waiting = c.speed < 0.05
	c.order_t = c.order_t + delta if c.waiting else 0.0
	if c.order != NONE and c.waiting and not _follows(c) and c.order_t > (0.8 if to_go < 0.2 else 15.0 if c._anyone_within(12.0) else 5.0):
		c.order = NONE
	if c.strayed and c.waiting and c.order == NONE and _nose_at(c) <= float(c.tuck) + 0.1:
		_tuck(c)
	var i := turning.i
	c.progress = clampf(float(i) + (c._pos - c.route.point(i)).dot(c.route.forward(i)) / Route.SAMPLE_SPACING, 0.0, float(c.route.point_count() - 2))
	c._slope = clampf(c._heading.signed_angle_to((c._line_point(c._line, c._line_s + 3.0) - c._line_point(c._line, c._line_s)).normalized(), Vector3.UP) * 1.6, -0.8, 0.8)
	c._blink = 3 if c.parked and c.order == NONE else wants(c)
	if c._line_s >= c.out_at:
		_release(c)


## The one right before him (backing: behind him) is driving off or just about to: he goes on after him, and doesn't give up
## for the moment it takes.
func _follows(c: Piece) -> bool:
	var k := c.at + 1 if c.order == ON else c.at - c.spaces
	if c.order == NONE or (c.order == ON and c.at >= c.out_no) or (c.order == BACK and c.at <= c.least) or k < 0:
		return false
	var o: Piece = _seen.get(c.track[k])
	if o == null or o == c or not o.knot:
		return o != c
	return (o.order == ON and o.at < o.out_no and _open(o, o.at + 1)) or o.speed > 0.05 or (o.mind == M.AGGRESSIVE and _open(o, o.at + 1))


func wants(car_: Car) -> int:
	var c := car_ as Piece
	var now: Vector2 = _box(c, c._line_s)[1]
	var then: Vector2 = _box(c, c.stands[mini(c.track.size() - 1, c.track.size() - EXTRA - 4 if c.into else c.track.size() - 2)])[1]
	var a := rad_to_deg(now.angle_to(then))
	var from := 12.0 if c._blink in [1, 2] else 25.0
	return 1 if a > from else 2 if a < -from else 0


## Out: an ordinary car on the lane, or on down the side road into the tunnel.
func _release(car_: Car) -> void:
	var c := car_ as Piece
	if not c.into:
		super(c)
		return
	super(c)
	var line := turning.line(c.direction, true)
	var best := 0
	for k in line.size():
		if line[k].distance_squared_to(c._pos) < line[best].distance_squared_to(c._pos):
			best = k
	c._at = turning
	c._line = line
	c._line_s = float(best) * LEN
	c.spur = TrafficCar.Spur.ARRIVING
	c.ends = [traffic.turnings["home"], turning]
	c.last = turning.i
	c._shift = c._pos - line[best]
	c._shift_s = c._line_s
	c._stuck_t = 0.0
	_move_up()


# --- the players

func _wave(p: PlayerRig, car_: Car, what: int) -> void:
	var c := car_ as Piece
	if not c.knot:
		return
	idle = 0.0
	helped = true
	signs += 1
	_hand(p, "on" if what == ON else "back", c)
	_heed(c)
	if c.mind == M.CARELESS and not c.awake:
		_speak(c, "asleep", 2.0)
		return
	var yes := will(c, what)
	if what == BACK and yes and _can_back(c) and _van_shuts(c, _back_goal(c)):
		_wait_for_van(c)
		return
	print("[jam] P%d waves %s %s: %s" % [p.index + 1, c.who, "on" if what == ON else "back", "yes" if yes else "no"])
	_answer(c, yes)
	c.say_next = ""
	var says := _reply(c, what, yes)
	c.sent_t = 0.0
	if says == "room":
		c.man.snub()                      # looks at his gap, at you, and up goes the window
	if says in ["refuse", "no_room", "blocked", "turn_taken"] and c.holder != null:
		c.sent = c.holder                 # and shows you who
		c.sent_t = 5.0
		c.arm_t = 5.0
	_speak(c, says)
	c.clear_t = maxf(c.clear_t, 0.0)
	if not yes:
		c._toot_t = 0.0
		c.honk()
		return
	moved += 1
	_helps(c, "other")
	if what == ON and not c.awake:
		c.help = "on"
	c.van_goal = _back_goal(c)
	_go(c, what)


## Back in his own lane if he left it, else one space.
func _back_goal(car_: Car) -> float:
	var c := car_ as Piece
	return c.stands[maxi(c.least, c.tuck if c.strayed and c.tuck >= 0 else mini(c.at, floori(_nose_at(c) + 0.06)) - 1)]


func _can_back(car_: Car) -> bool:
	var c := car_ as Piece
	return c.at > c.least and _open(c, c.at - c.spaces)


## `at` is the space he was rolling to: he is not there yet.
func _wait_for_van(car_: Car) -> void:
	super(car_)
	var c := car_ as Piece
	c.at = maxi(c.at, ceili(_nose_at(c) - 0.06))


func _says_backing(c: Car) -> void:
	super(c)
	moved += 1
	_helps(c, "other")


func works(car_: Car, what: int) -> bool:
	var c := car_ as Piece
	if (c.mind == M.CARELESS and not c.awake) or not will(c, what):
		return false
	if what == BACK:
		return _can_back(c) and not _van_shuts(c, _back_goal(c))
	return c.at < c.out_no and _open(c, c.at + 1) and _free(c, 1, 1.5, true) > 0.6


func _knock_window(p: PlayerRig, c: Car) -> void:
	signs += 1
	moved += 1
	super(p, c)
	c.clear_t = -2.0


## Does he do as told?
func will(c: Piece, what: int) -> bool:
	if c.tail:
		return false
	match c.mind:
		M.AGGRESSIVE: return what == ON and _open(c, c.at + 1)
		M.ARROGANT: return made or (what == ON and _clear(c))
		M.CAREFUL: return what == BACK or (_clear(c) and not c.strayed)
	return true


## What he says is true from his seat (the user, 2026-12-30): "room" there is room behind him and he won't, "no_room" somebody
## stands right behind him, "enough" he has gone back as far as he will, "queue" he only waits behind the others.
func _reply(car_: Car, what: int, yes: bool) -> String:
	var c := car_ as Piece
	c.holder = _in_his_way(c)
	if what == BACK:
		if c.tail:
			return "queue"
		if _open(c, c.at - c.spaces):
			if not yes and c.at > c.least and _van_shuts(c, _back_goal(c)):
				return "refuse"           # he won't anyway, and room there is none
			return "room" if not yes else "backing" if c.at > c.least else "enough"
		c.holder = _seen.get(c.track[c.at - c.spaces])      # who shuts it: named and pointed at
		return "no_room"
	if c.strayed and c.holder != null and not _open(c, c.at + 1):
		return _astray(c)
	if c.holder == null:
		return "going" if yes else "queue" if c.tail else "wrong_me"
	if not yes and c.mind == M.ARROGANT:
		return "refuse"
	return "little" if yes and _open(c, c.at + 1) else "turn_taken" if _further_on(c) else "blocked"


const NAMES := ["blocked", "turn_taken", "little", "close", "wrong_lane", "wrong_shut", "refuse", "no_room"]

## A driver names only somebody he sees in his way; else he says no more than that they are stuck (the user, 2026-12-30: the
## truck said "the black car first" and could not see it).
func honest(c: Piece, about: String) -> String:
	if about == "phone_again":
		var o := c.holder as Piece
		return about if o != null and o.mind == M.CARELESS and not o.awake and sees(c, o) else "help_again"
	return "help_again" if about in NAMES and (c.holder == null or not sees(c, c.holder)) else about


## Any part of `o` in his sight past the others. From the truck he looks over a car.
func sees(c: Piece, o: Node3D) -> bool:
	if not is_instance_valid(o) or not o.is_visible_in_tree():
		return false
	if not o is Piece:
		return true
	var t := o as Piece
	for at: float in [0.0, 0.8, -0.8]:
		var to := t._pos + t._heading * t.body_half * at
		var hidden := false
		for q: Piece in cars:
			if q == c or q == t or not q.active or not q.visible or (c.kind == "truck" and not q.kind in ["truck", "van"]):
				continue
			for k in range(1, 40):
				var d := c._pos.lerp(to, float(k) / 40.0) - q._pos
				if absf(d.dot(q._heading)) < q.body_half and absf(d.dot(q._heading.cross(Vector3.UP))) < q.half_width:
					hidden = true
					break
			if hidden:
				break
		if not hidden:
			return true
	return false


func _speak(c: Car, about: String, secs := 3.5) -> void:
	super(c, honest(c as Piece, about), secs)


# --- who has to go first (the user, 2026-12-28: "whom to move is unclear")

var _way: Array = []              ## the shortest way out from here: [[car, what], ...]
var _way_for := ""                ## worked out for this stand
var _task := -1
var _task_for := ""
var _got: Array = []


## Off the main thread, each time they have come to rest.
func _think() -> void:
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_way = _got
		_way_for = _task_for
	if away() > 60.0 or not quiet():
		return
	var s := stand()
	var key := str(s)
	if key == _way_for:
		return
	_task_for = key
	_got = []
	var me := solver()
	var out := _got
	_task = WorkerThreadPool.add_task(func() -> void: out.assign(me.plan(s[0], s[1], s[2])))


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)


## The one who has to move, or wake up, before anybody else can; null: not known yet, or nobody.
func first_to_go() -> Piece:
	if _way.is_empty():
		return null
	var c: Piece = _mains()[int(_way[0][0])]
	return c if c.knot else null


## They ask for help a second or so after somebody has come, in the van or on foot, and again as long as nothing happens (the
## user, 2026-12-28: "it must always be clear that you are stuck and must do something"). Best the one who has to move.
const ASK_AFTER := 1.2
const ASK_AGAIN := 7.0
const ASK_NEAR := 31.0            ## m from the nearest car
var _near_t := 0.0                ## s somebody has been there
var _plead_t := 0.0               ## s until they may ask again
var _pleaded := false

func _plead(dt: float) -> void:
	var m := INF
	for c in cars:
		if c.knot:
			m = minf(m, _ear(c))
	if m > ASK_NEAR or knotted() == 0:
		_near_t = 0.0
		return
	_near_t += dt
	_plead_t -= dt
	if _near_t < ASK_AFTER or _plead_t > 0.0 or not quiet() or (_pleaded and (idle < ASK_AGAIN or not _press.is_empty())):
		return
	_plead_t = ASK_AGAIN
	var first := first_to_go()
	if not _pleaded:
		call_out("help", first)
	elif first != null and first.mind == M.CARELESS and not first.awake:
		call_out("phone_again")           # nothing goes before he wakes: the others say so
	elif first != null and first.strayed and randf() < 0.6:
		call_out(_astray(first), first)
	else:
		call_out("help_again")
	_pleaded = true


## In the wrong lane: what he wants, or who is in the gap he came from.
func _astray(c: Piece) -> String:
	if c.van_waits and _van() != null:
		return _van_where(c)
	var k := c.at - c.spaces
	if c.at > c.least and not _open(c, k):
		c.holder = _seen[c.track[k]]
		return "wrong_shut"
	return "wrong_me"


func _state(car_: Car) -> String:
	var c := car_ as Piece
	if c.parked:
		return ""
	if c.mind == M.CARELESS and not c.awake:
		return "asleep"
	if c.speed > 0.05 or c.tail:
		return super(c)
	if c.strayed:
		return _astray(c)
	var o := c.holder as Piece
	if o != null and o.mind == M.CARELESS and not o.awake:
		return "phone_again"
	if o != null and o.strayed and o.speed < 0.05:
		return "wrong_lane"
	return super(c)


## The van's horn wakes the one on his phone as well as a knock does, from the end of the queue too (30 m did not reach, Dec 29).
const HORN_HEARD := 45.0
var _horn_ms := -1

func _horn() -> void:
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van == null or van.attack == null or van.attack.last_honk_ms == _horn_ms:
		return
	var first := _horn_ms < 0 and GameClock.ms() - van.attack.last_honk_ms > 500
	_horn_ms = van.attack.last_honk_ms
	if first:
		return
	for c in cars:
		if c.knot and c.mind == M.CARELESS and not c.awake and van.global_position.distance_to(c._pos) < HORN_HEARD:
			_wake(c)
			c.clear_t = -2.0
			signs += 1
			moved += 1
			print("[jam] the van's horn wakes %s" % c.who)


# --- by themselves, and what they say about whoever comes to help (KnotEvents)

## m from its middle to the nearest player or the van.
func away() -> float:
	var here := spot(0.0, 0.0)
	var m := INF
	for n in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("camper"):
		m = minf(m, (n as Node3D).global_position.distance_to(here))
	return m


## Far from everybody they only stand there.
func sleep(yes: bool) -> void:
	set_physics_process(not yes)
	for c in cars:
		c.set_physics_process(c.active and not yes)


func quiet() -> bool:
	return cars.all(func(c: Piece) -> bool: return not c.knot or (c.order == NONE and c.speed < 0.05))


func _mains() -> Array:
	return cars.filter(func(c: Piece) -> bool: return not c.tail)


func solver() -> KnotSolver:
	var k := KnotSolver.new()
	for c: Piece in cars:
		if c.tail:
			for n in c.spaces:
				k.walls[c.track[c.at - n]] = true
			continue
		k.tracks.append(c.track)
		k.longs.append(c.spaces)
		k.minds.append(c.mind)
		k.least.append(c.least)
		k.begins.append(c.begins)
		k.ends.append(c.track.size() - 1 - EXTRA)
		var other := c.strayed and not c.home_way.is_empty()
		k.clean.append(c.home_way[0] if other else [])
		k.tuck.append(c.tuck if other else -1)
	return k


## How it stands: [noses (-1 away), awake, made].
func stand() -> Array:
	var at := []
	var up := []
	for c: Piece in _mains():
		at.append(c.at if c.knot and c.at < c.track.size() - 1 - EXTRA else -1)
		up.append(c.awake or c.mind != M.CARELESS)
	return [at, up, made]


## Car `i` does it without a player; false: he can't now.
func by_himself(i: int, what: int) -> bool:
	var c: Piece = _mains()[i]
	if not c.knot:
		return true
	if what == KnotSolver.KNOCK:
		c.awake = true
		c.man.startle()
		_speak(c, "sorry", 2.4)
		return true
	if (what == KnotSolver.ON and not _open(c, c.at + 1)) or (what == KnotSolver.BACK and (c.at <= c.least or not _open(c, c.at - c.spaces))):
		return false
	_go(c, ON if what == KnotSolver.ON else BACK)
	_speak(c, "going" if what == KnotSolver.ON else "backing")
	return true


## One of those standing near says something about the players; who has not spoken yet comes first. Asked for help, it is
## best the one who has to move (`who`).
func call_out(about: String, who: Piece = null) -> void:
	var near: Array = cars.filter(func(c: Piece) -> bool:
		return c.active and c.visible and not c.parked and _ear(c) < HEARD and not (c.mind == M.CARELESS and not c.awake) and not Spite.busy(c) and (c.knot or about == "hero"))
	if near.is_empty():
		return
	near.shuffle()
	near.sort_custom(func(a: Piece, b: Piece) -> bool: return a.called < b.called)
	var c: Piece = who if who != null and who in near else near[0]
	c.called += 1
	Talk.helpers = get_tree().get_nodes_in_group("player").filter(func(p: Node) -> bool: return (p as PlayerRig).seat == null and (p as Node3D).global_position.distance_to(c._pos) < 45.0).size()
	_speak(c, about, 3.2)
	print("[jam] %s about the players: %s" % [c.who, CarBubble.read(c)])
