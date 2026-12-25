class_name KnotEvents
extends Node

## Where and when junctions jam in the game (the user, 2026-12-25: easy "when p1 meeting p2", medium "when they are going to
## the windmill", then "random events", "a variety", "few hard, more medium and more and more easy", "optional", and "let the
## player know by the thought bubble"; "we encourage the player like a main character"). Up to the windmill for now.
##
##   MUST       has to be solved to get past: "fields" easy, P1 alone; "birch" medium, both; "gate" medium, the way into the
##              windmill's area
##   MAY        two of these on the drive, others on the way back: help, drive round on the grass, or wait and see the
##              drivers sort it out themselves
##
## A junction is set up out of sight, long before the van gets there. The cars of the next one at each place are built with
## the world (half a second each, felt while driving). Which one of its kind is drawn: KnotLevels.

const FIRST := "fields"
const SECOND := "birch"
const GATE := "gate"
const MUST := {"fields": "easy", "birch": "medium", "gate": "medium"}
const MAY := ["hill", "orchard", "ditch", "west_end"]
const ON_THE_WAY := 2             ## so many of the first three of MAY on a drive to the windmill
const TINY := 420.0               ## m: from here a car is a few dots, nobody sees one come
const FAR := 700.0                ## m of road: from here on it may form
const NEAR := 150.0               ## closer than this it is too late
const CHANCE := 0.4               ## on later drives, for each place
const REST := 8.0                 ## s after one before the next by chance
const WEIGHTS := {"easy": 6, "medium": 3, "hardest": 1}
const HELPLESS := 75.0            ## s somebody stands by without helping until the drivers of an optional one do it
const LOOKS := 45.0               ## m from the jam at which it is noticed

var traffic: Traffic
var on := false                   ## the game's own; tests and gyms switch it on themselves
var now: KnotPuzzle               ## the one that stands there
var _made := {}                   ## "level number at" -> KnotPuzzle
var _bag := {}                    ## level -> numbers still to come
var _t := 0.0
var _rest := 0.0
var _seen_t := 0.0
var _foot_t := 0.0
var _said := {}                   ## what was thought or called out at this one
var _stuck := {}                  ## player -> what they thought in their seat
var _calls: Array = []            ## [s until, what about] the drivers' words to come
var _was := 0
var _plan: Array = []
var _task := -1
var _solver: KnotSolver
var _signs := 0
var _barriers := {}               ## side road -> KnotBarrier


static func make(t: Traffic) -> KnotEvents:
	var e := KnotEvents.new()
	e.name = "KnotEvents"
	e.traffic = t
	t.add_child(e)
	for at: String in MUST:        # the ones that have to be solved: nobody drives round them
		if t.turnings.has(at):
			e._barriers[at] = KnotBarrier.make(t.turnings[at])
	return e


func _ready() -> void:
	var boot := get_tree().current_scene
	on = boot != null and boot.get("gym") == "" and not boot.get("testing")
	for a in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		if a.begins_with("--playtest") or a == "--nettest" or a == "--shot":
			on = false
	if on:
		_deal_all()


func _story() -> Story:
	return get_tree().get_first_node_in_group("story") as Story


## One of its kind that has not been there lately.
func draw(level: String) -> int:
	var left: Array = _bag.get(level, [])
	if left.is_empty():
		left = range(KnotLevels.ALL[level].size())
		left.shuffle()
	var n: int = left.pop_back()
	_bag[level] = left
	return n


func _puzzle(level: String, n: int, at: String) -> KnotPuzzle:
	var id := "%s %d %s" % [level, n, at]
	if not _made.has(id):
		_made[id] = KnotPuzzle.make(traffic, level, n, at)
	return _made[id]


func set_up(level: String, n: int, at: String, optional: bool) -> KnotPuzzle:
	now = _puzzle(level, n, at)
	now.optional = optional
	if _barriers.has(at):
		(_barriers[at] as KnotBarrier).show_snow(not optional)
	traffic.use_jam(now)
	now.start_now()
	_seen_t = 0.0
	_foot_t = 0.0
	_said.clear()
	_calls.clear()
	_plan.clear()
	_was = now.knotted()
	_signs = 0
	return now


# --- when

func _physics_process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.25
	_gone()
	if now != null and now.on:
		_people(0.25)
		_voices(0.25)
		_by_themselves()
		return
	if now != null:
		_over()
		now = null
	_rest -= 0.25
	if on:
		_next(0.25)


## What stands ready at each place; `may`: does it come on this drive.
var _ready_at := {}               ## side road -> [level, number]
var _due := {}                    ## side road -> true
var _parked := 0.0


func _deal(at: String) -> void:
	if not traffic.turnings.has(at):
		return
	var level: String = MUST.get(at, "")
	if level == "" or _flag(at):
		level = _by_weight()
	_ready_at[at] = [level, draw(level)]
	_puzzle(level, _ready_at[at][1], at)


func _deal_all() -> void:
	var t0 := Time.get_ticks_msec()
	var way := MAY.slice(0, 3)
	way.shuffle()
	for k in way.size():
		_due[way[k]] = k < ON_THE_WAY
	_due["west_end"] = false
	for at: String in MUST.keys() + MAY:
		if MUST.has(at) or _due[at]:
			_deal(at)
	print("[jam] %d junctions stand ready, %d ms" % [_ready_at.size(), Time.get_ticks_msec() - t0])


func _flag(at: String) -> bool:
	var story := _story()
	return story != null and story.flags.has("knot_" + at)


## Does the story bring them past this one now, and has it to be solved?
func _must(at: String, story: Story) -> bool:
	if not MUST.has(at) or _flag(at):
		return false
	if at == FIRST:
		return story.opening_mode
	return not story.opening_mode and not story.flags.has("windmill_power") and story.current()["id"] == "to_windmill"


func _next(dt: float) -> void:
	var van := get_tree().get_first_node_in_group("camper") as Camper
	var story := _story()
	if van == null or story == null or traffic.density < 0.3 or not traffic.flow or (traffic.jam != null and traffic.jam.on):
		return
	# the cars of the next ones are built while the van stands: nobody feels it
	_parked = _parked + dt if van.linear_velocity.length() < 0.2 else 0.0
	if _parked > 3.0:
		_parked = 0.0
		for at: String in _due:
			if _due[at] and not _ready_at.has(at):
				_deal(at)
				return
	if van.driver == null:
		return
	for at: String in MUST.keys() + MAY:
		var m := _comes(van, at)
		if m == 0.0:
			continue
		if m > 0.0 and _must(at, story):
			if _place(van, at, false):
				return
		elif _due.get(at, false) and _ready_at.has(at) and _rest <= 0.0 and story.flags.has("knot_seen"):
			if _place(van, at, true):
				return


static func _by_weight() -> String:
	var all := 0
	for k in WEIGHTS:
		all += int(WEIGHTS[k])
	var dice := randi() % all
	for k: String in WEIGHTS:
		dice -= int(WEIGHTS[k])
		if dice < 0:
			return k
	return "easy"


## m of road until the van is there; negative: it comes from the far side; 0: it doesn't come, or too near or far.
func _comes(van: Camper, at: String) -> float:
	var t: Turning = traffic.turnings.get(at)
	if t == null:
		return 0.0
	var n := t.road.nearest(van.global_position.x, van.global_position.z)
	if int(n["index"]) < 0 or float(n["dist"]) > 12.0:
		return 0.0
	var m := float(t.i - int(n["index"])) * Route.SAMPLE_SPACING
	if absf(m) < NEAR or absf(m) > FAR or van.linear_velocity.dot(t.road.forward(int(n["index"]))) * signf(m) < 2.0:
		return 0.0
	return m


## Out of everybody's sight, those cars too that are moved out of the way for it.
func _place(van: Camper, at: String, optional: bool) -> bool:
	var t: Turning = traffic.turnings[at]
	var eyes := traffic._eyes(van)
	for x: float in [-KnotBarrier.LONG, -30.0, -12.0, 0.0, 12.0, 30.0, KnotBarrier.LONG]:
		if not _unseen(t.road.point(t.i + int(x / Route.SAMPLE_SPACING)), eyes, 120.0):
			why = "%.0f m of it is in view" % x
			return false
	for e in traffic.entries:
		var o: TrafficCar = e["car"]
		if o.active and o.visible and o.route == t.road and (o._at == t or absf(o.progress - float(t.i)) < 40.0) and not _unseen(o._pos, eyes, 80.0):
			why = "%s there is in view" % o.name
			return false
	if not _ready_at.has(at):
		_deal(at)
	set_up(_ready_at[at][0], _ready_at[at][1], at, optional)
	_ready_at.erase(at)
	return true


func _unseen(p: Vector3, eyes: Array[Vector3], least: float) -> bool:
	return eyes.all(func(e: Vector3) -> bool: return e.distance_to(p) > TINY) or traffic._hidden(p, eyes, least)


## Everybody drove off and left it: gone when they come back.
var _alone := 0.0
var why := ""                     ## why none was set up at the last try (tests)

func _gone() -> void:
	if now == null or not now.on or now.cars[0]._anyone_within(FAR + 80.0):
		_alone = 0.0
		return
	_alone += 0.25
	if _alone > 20.0:
		now.put_off()
		now = null
		_rest = 30.0


func _over() -> void:
	var story := _story()
	_rest = REST
	for at: String in MUST.keys() + MAY:      # the dice for the next time past
		if at == now.turning.key or (at == "west_end" and not _due.get(at, false)):
			_due[at] = (_flag(at) or not MUST.has(at)) and randf() < CHANCE
	if story != null:
		story.flags["knot_seen"] = true       # they know how it is done
		if not now.optional:
			story.flags["knot_" + now.turning.key] = true
	for p in _players():
		if p.seat == null and _signs > 0 and p.global_position.distance_to(now.spot(0.0, 0.0)) < 60.0:
			p.think(["That worked. I'm pretty good at this!", "And the road is free. You're welcome, everybody!"].pick_random(), 4.0)


# --- what the players think

func _players() -> Array[PlayerRig]:
	var out: Array[PlayerRig] = []
	for n in get_tree().get_nodes_in_group("player"):
		out.append(n as PlayerRig)
	return out


func _once(p: PlayerRig, key: String, text: String, secs := 4.0, glyph := "") -> void:
	var id := "%s %d" % [key, p.index]
	if _said.has(id) or p.thought_t > 0.0:
		return
	_said[id] = true
	if key.begins_with("stuck"):
		_stuck[p] = text
	p.think(text, secs, glyph)


func _people(dt: float) -> void:
	_signs = now.signs
	var story := _story()
	var first := story == null or not story.flags.has("knot_seen")
	var van := get_tree().get_first_node_in_group("camper") as Camper
	var near: Array[PlayerRig] = []
	var afoot := false
	for p in _players():
		var m := INF
		for c in now.cars:
			if c.knot:
				m = minf(m, p.global_position.distance_to(c._pos))
		if m < LOOKS:
			near.append(p)
			afoot = afoot or (p.seat == null and m < 22.0)
	if near.is_empty() or van == null:
		return
	if van.linear_velocity.length() < 1.5 or afoot:
		_seen_t += dt
	_foot_t = _foot_t + dt if afoot else _foot_t
	for p in near:
		var drives := p.seat != null and van.driver == p
		if p.seat == null and p.thought_t > 0.0 and p.thought == _stuck.get(p, ""):
			p.thought_t = 0.0                 # out already: no more wondering whether to get out
		if p.seat != null and _seen_t > 1.0 and now.signs == 0:
			if first:
				_once(p, "stuck", "Nobody's moving. Maybe I should get out and help them.", 5.0)
				if _seen_t > 14.0:
					_once(p, "stuck again", "They're not going to sort this out without me.", 5.0)
			elif now.optional:
				_once(p, "stuck", "Another jam. I could help them, or just wait." if drives else "Should we help them, or just wait?", 5.0)
			else:
				_once(p, "stuck", "Not again. OK, I know how to do this." if drives else "What a mess. We should help them.", 5.0)
		elif p.seat == null and first and now.signs == 0 and _foot_t > 5.0:
			var asleep := now.cars.any(func(c: KnotPuzzle.Piece) -> bool: return c.knot and not c.tail and c.mind == TrafficCar.Mind.CARELESS and not c.awake)
			_once(p, "how", "If I wave at them, they'll drive on or back up.", 6.0, p.dev.glyph("interact"))
			if asleep and _foot_t > 25.0:
				_once(p, "phone", "Is that one on his phone? I'll knock on his window.", 5.0)


# --- what the drivers say about them

func _voices(dt: float) -> void:
	if _foot_t > 1.5 and not _said.has("doubt"):
		_said["doubt"] = true
		_calls = [[0.2, "doubt"], [3.4, "hope"], [3.4, "doubt"], [9.0, "hope"]]
	var n := now.knotted()
	if n < _was and now.signs > 0 and not _said.has("works") and n > 0:
		_said["works"] = true
		_calls = [[1.8, "works"]]
	if n == 0 and _was > 0 and now.signs > 0:
		_calls = [[0.6, "hero"], [3.2, "hero"]]
	_was = n
	if _calls.is_empty():
		return
	_calls[0][0] = float(_calls[0][0]) - dt
	if float(_calls[0][0]) <= 0.0:
		now.call_out(String((_calls.pop_front() as Array)[1]))


# --- an optional one nobody helps with

func _by_themselves() -> void:
	if not now.optional:
		return
	if now.idle < HELPLESS:
		_plan.clear()
		return
	if _seen_t <= 0.0 or not now.quiet():
		return
	if _task >= 0:
		if WorkerThreadPool.is_task_completed(_task):
			WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1
		return
	if _plan.is_empty():
		_solver = now.solver()
		var s := now.stand()
		var me := _solver
		_task = WorkerThreadPool.add_task(func() -> void: _plan.assign(me.plan(s[0], s[1], s[2])))
		return
	var step: Array = _plan.pop_front()
	if not now.by_himself(int(step[0]), int(step[1])):
		_plan.clear()                     # it stands differently by now: think again


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
