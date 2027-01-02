class_name KnotEvents
extends Node

## Where and when junctions jam in the game (the user, 2026-12-25: easy "when p1 meeting p2", medium "when they are going to
## the windmill", then "random events", "a variety", "few hard, more medium and more and more easy", "optional", and "let the
## player know by the thought bubble"; "we encourage the player like a main character"). Up to the windmill for now.
##
##   MUST       has to be solved to get past: "drive", right before P1's gate, the one that teaches it (one car wrong, one wave;
##              KnotGate, List 13); "fields", a while after the station, where the last one in the row has to go first; P1 alone; "birch" medium, both; "gate" medium, the way into the
##              windmill's area
##              Before the two meet P1 comes past these two and no other.
##   MAY        help, drive round on the grass, or wait and see the drivers sort it out themselves
##   STRETCH    from P2's house to the windmill ONE of these jams per drive, another one than last time, the other junctions
##              just work (the user, 2027-01-02: "the same thing, the same traffic they see"). Which one: the story's flags,
##              so it is in the save, and the host alone decides (the guest's world runs no scripts, NetMirror shows it).
##                "knot_now"  the place; "knot_is"  "ahead" nobody has been near yet, "met", "over" solved, driven round or
##                left behind, "past" and that drive has ended: the next one may come, after CLEAR.
##
## They are set up out of sight as soon as the story leads there, all of them at once, long before anybody comes near: one that
## waited for the one before it to be over never formed when that was driven round. The far ones sleep. `now` is the one
## nearest to a player: his are the hand signs and the talk. The cars of the next one at each place are built with the world
## (half a second each, felt while driving). Which one of its kind is drawn: KnotLevels.

const HOME := "drive"
const HOME_AT := 20               ## its lane sample: P1's drive comes out at 17 (LevelLandmarks.DRIVE_AT), KnotGate.GATE_X from there
const FIRST := "fields"
const SECOND := "birch"
const GATE := "gate"
const MUST := {"drive": "first", "fields": "second", "birch": "medium", "gate": "medium"}
const MAY := ["hill", "orchard", "ditch", "west_end"]
## These leave a lane open that the van can just drive through (design/junctions/blocks.py): never where it has to be solved.
## The easy ones all shut it (easy.js).
const OPEN := {"medium": [6]}
const STRETCH := ["birch", "hill", "orchard", "ditch", "gate"]
const BUILT := 3                  ## so many of them stand ready: one may be last time's, one in view
const CLEAR := 120.0              ## s of driving after a jam before the next one that comes by chance
const CLEAR_M := 1700.0           ## m of lane between two of those: two minutes at 14 m/s (51 km/h)
const MEETS := 120.0            ## m: from here they have met it, a page read later finds the same one
const TINY := 420.0               ## m: from here a car is a few dots, nobody sees one come
const FAR := 780.0                ## m from everybody: one they left is gone
const AWAKE := 520.0              ## m: farther from everybody they stand like parked cars
const AGAIN := 240.0              ## s until the same place may jam again
const FRESH := 2.5                ## s after the game is on (a journal entry read): one the story needs may appear in sight
const CHANCE := 0.4               ## on later drives, for each place
const REST := 8.0                 ## s after one before the next by chance
const WEIGHTS := {"easy": 6, "medium": 3, "hardest": 1}
const HELPLESS := 75.0            ## s somebody stands by without helping until the drivers of an optional one do it
const MADE_OUT := 0.0045          ## of the view's height: a car this high in it can be made out (dev/tests/l15_words, pictures)
const CAR_HIGH := 1.5              ## m
const LOOKS := 45.0               ## m from the jam at which it is noticed

var traffic: Traffic
var on := false                   ## the game's own; tests and gyms switch it on themselves
var now: KnotPuzzle               ## the one that stands there
var _made := {}                   ## "level number at" -> KnotPuzzle
var _bag := {}                    ## level -> numbers still to come
var standing: Array[KnotPuzzle] = []
var _of := {}                     ## KnotPuzzle -> Stand
var _st := Stand.new()            ## the one of `now`
var _old: Array[KnotPuzzle] = []  ## free again, its last cars still driving off
var _again := {}                  ## side road -> not before (s of play)
var _clock := 0.0
var _on_t := 0.0
var _look := 0.0
var _t := 0.0
var _rest := 0.0
var driven := CLEAR               ## s driven since the last jam was over
static var _shown := ""           ## where the last one of STRETCH stood since this program runs: the same page read again brings another
var _task := -1
var _task_of: KnotPuzzle
var _found: Array = []
var _solver: KnotSolver
var _home: Turning                ## no side road: P1's drive is where it opens, its cars only go along the lane
var _barriers := {}               ## side road -> KnotBarrier


## What was thought, said and seen at one of them.
class Stand:
	var seen_t := 0.0
	var foot_t := 0.0
	var said := {}
	var stuck := {}               ## player -> what they thought in their seat
	var calls: Array = []         ## [s until, what about] the drivers' words to come
	var was := 0
	var plan: Array = []
	var alone := 0.0
	var visited := false
	var asleep := false
	var by_hand := false          ## set up by the test menu or a test


static func make(t: Traffic) -> KnotEvents:
	var e := KnotEvents.new()
	e.name = "KnotEvents"
	e.traffic = t
	t.add_child(e)
	if t.turnings.has("home"):
		var h: Turning = t.turnings["home"]
		e._home = Turning.new()
		e._home.key = HOME
		e._home.road = h.road
		e._home.track = h.track
		e._home.i = HOME_AT
		e._home._root = h._root
		e._barriers[HOME] = KnotBarrier.make(e._home, true)
	for at: String in MUST:        # the ones that have to be solved: nobody drives round them
		if t.turnings.has(at):
			e._barriers[at] = KnotBarrier.make(t.turnings[at])
	return e


func _ready() -> void:
	var boot := get_tree().current_scene
	on = boot != null and boot.get("gym") == "" and not boot.get("testing")
	for a in OS.get_cmdline_args() + Args.user():
		if a.begins_with("--playtest") or a == "--nettest" or a == "--shot":
			on = OS.get_environment("KNOT_GAME") == "1"      # a test of the start as it is in the game
	if on:
		_deal_all.call_deferred()        # now the world is still busy with its own children: they would not come into the tree


## The junction there; null: none.
func turn(at: String) -> Turning:
	return _home if at == HOME else traffic.turnings.get(at)


func _story() -> Story:
	return get_tree().get_first_node_in_group("story") as Story


## One of its kind that has not been there lately. `plain`: nobody on his phone in it (P1 alone is spared him, List 13).
func draw(level: String, shut := false, plain := false) -> int:
	var left: Array = _bag.get(level, [])
	if left.is_empty():
		left = range(KnotLevels.ALL[level].size())
		left.shuffle()
	var n := -1
	for k in range(left.size() - 1, -1, -1):
		if not (shut and left[k] in OPEN.get(level, [])) and not (plain and _phones(level, left[k])):
			n = left.pop_at(k)
			break
	if n < 0:                             # only open ones left: they wait, the bag is filled again
		_bag.erase(level)
		return draw(level, shut, plain)
	_bag[level] = left
	return n


static func _phones(level: String, n: int) -> bool:
	return (KnotLevels.ALL[level][n]["cars"] as Array).any(func(c: Array) -> bool: return c[5] == TrafficCar.Mind.CARELESS)


func _puzzle(level: String, n: int, at: String) -> KnotPuzzle:
	var id := "%s %d %s" % [level, n, at]
	if not _made.has(id):
		_made[id] = KnotPuzzle.make(traffic, level, n, at, turn(at))
	return _made[id]


## This one and no other, here and now (the test menu, tests).
func set_up(level: String, n: int, at: String, optional: bool) -> KnotPuzzle:
	for j: KnotPuzzle in standing + _old:
		j.put_off()
	standing.clear()
	_old.clear()
	_of.clear()
	var j := _puzzle(level, n, at)
	traffic.use_jam(j)
	_stand_up(j, optional)
	_st.by_hand = true
	return j


func _stand_up(j: KnotPuzzle, optional: bool) -> void:
	j.optional = optional
	if _barriers.has(j.turning.key):
		(_barriers[j.turning.key] as KnotBarrier).show_snow(not optional)
	traffic.add_jam(j)
	j.start_now()
	standing.append(j)
	var st := Stand.new()
	st.was = j.knotted()
	_of[j] = st
	_focus()


func standing_at(key: String) -> KnotPuzzle:
	for j in standing:
		if j.turning.key == key:
			return j
	return null


## The one nearest to a player.
func _focus() -> void:
	var best: KnotPuzzle
	var m := INF
	for j in standing:
		var d := j.away()
		if j.on and d < m:
			best = j
			m = d
	if best == now:
		return
	now = best
	_st = _of[best] if best != null else Stand.new()
	if best != null:
		traffic.focus(best)


# --- when

func _physics_process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.25
	_clock += 0.25
	_tend()
	_focus()
	_in_sight()
	if now != null:
		_people(0.25)
		_voices(0.25)
	_by_themselves()
	_rest -= 0.25
	if on:
		_next(0.25)


## Those that are over, those nobody needs any more, and sleep for the far ones.
func _tend() -> void:
	var story := _story()
	for j: KnotPuzzle in standing.duplicate():
		var st: Stand = _of[j]
		if not j.on:
			_over(j)
			standing.erase(j)
			_old.append(j)
			_of.erase(j)
			continue
		var m := j.away()
		st.visited = st.visited or m < 60.0
		var far := m > AWAKE
		if far != st.asleep:
			st.asleep = far
			j.sleep(far)
		# driven round and left behind; or the story went on without it (a journal entry, the test menu)
		var gone := j.optional and st.visited and m > FAR
		if m < MEETS and not st.by_hand and j.turning.key in STRETCH and _is() == "ahead":
			story.flags["knot_is"] = "met"
		var needless := on and not st.by_hand and not j.optional and story != null and not _must(j.turning.key, story) and m > 420.0
		st.alone = st.alone + 0.25 if gone or needless else 0.0
		if st.alone > (20.0 if gone else 1.0):
			_again[j.turning.key] = _clock + AGAIN
			_done_with(j)
			standing.erase(j)
			_of.erase(j)
			traffic.drop_jam(j)
	for j: KnotPuzzle in _old.duplicate():
		if j.away() > 250.0 and j.cars.all(func(c: KnotPuzzle.Piece) -> bool: return not c.active):
			_old.erase(j)
			traffic.drop_jam(j)


## What stands ready at each place; `may`: does it come on this drive.
var _ready_at := {}               ## side road -> [level, number]
var _due := {}                    ## side road before P2's house -> true
var _parked := 0.0


func _deal(at: String) -> void:
	if turn(at) == null:
		return
	var level: String = MUST.get(at, "")
	if level == "" or (_flag(at) and at != HOME):
		level = _by_weight()
	_ready_at[at] = [level, draw(level, MUST.has(at), at == FIRST and not _flag(FIRST))]
	_puzzle(level, _ready_at[at][1], at)
	if MUST.has(at) and at != HOME:
		_trees(at)                         # now, not while they drive up to it


func _deal_all() -> void:
	var t0 := Time.get_ticks_msec()
	var way := STRETCH.duplicate()
	way.shuffle()
	_due["west_end"] = false
	for at: String in [HOME, FIRST] + way.slice(0, BUILT):
		_deal(at)
	for at: String in [SECOND, GATE]:     # whichever comes later: not while they drive up to it
		if turn(at) != null:
			_trees(at)
	print("[jam] %d junctions stand ready, %d ms" % [_ready_at.size(), Time.get_ticks_msec() - t0])


func _flag(at: String) -> bool:
	var story := _story()
	return story != null and story.flags.has("knot_" + at)


## Does the story lead them past this one, and has it to be solved?
func _must(key: String, story: Story) -> bool:
	if not MUST.has(key) or _flag(key):
		return false
	if key == HOME:                        # until they have been at the station: nobody comes back for it
		return story.opening_mode and not _flag(FIRST) and int(story.opening_steps[0]) < 2
	if key == FIRST:
		return story.opening_mode
	return (not story.opening_mode or _flag(FIRST)) and not story.flags.has("windmill_power") \
		and (story.opening_mode or story.index <= story.index_of("to_windmill"))


func _next(dt: float) -> void:
	var van := get_tree().get_first_node_in_group("camper") as Camper
	var story := _story()
	var boot := get_tree().current_scene
	if van == null or story == null or not traffic.flow or not (boot.get("started") or boot.get("testing")):
		return
	_on_t += dt
	_look -= dt
	driven += dt if van.driver != null and van.linear_velocity.length() > 2.0 else 0.0
	# the cars of the next ones are built while the van stands: nobody feels it
	_parked = _parked + dt if van.linear_velocity.length() < 0.2 else 0.0
	if _parked > 3.0:
		_parked = 0.0
		for key: String in _due:
			if _due[key] and not _ready_at.has(key) and _clock > float(_again.get(key, 0.0)) and not _taken(key):
				_deal(key)
				return
		if not story.opening_mode and _ready_on_stretch().size() < 2:
			var more := STRETCH.filter(func(k: String) -> bool: return not _ready_at.has(k) and not _taken(k) and k != _last(story))
			if not more.is_empty():
				_deal(more.pick_random())
				return
	if _look > 0.0:
		return
	_look = 0.25 if _on_t < FRESH else 1.0
	for key: String in [HOME, FIRST, "west_end"]:
		if _taken(key):
			continue
		if _must(key, story):
			if _place(van, key, false):
				return
		elif not story.opening_mode and _due.get(key, false) and _ready_at.has(key) and _rest <= 0.0 and traffic.density >= 0.3 \
				and _clock > float(_again.get(key, 0.0)) and story.flags.has("knot_seen") and driven >= CLEAR and not _close(key):
			if _place(van, key, true):
				return
	_stretch(van, story)


# --- one a drive between P2's house and the windmill

func _is() -> String:
	var story := _story()
	return str(story.flags.get("knot_is", "")) if story != null else ""


## Last time's; of an old save the one it remembers as solved.
func _last(story: Story) -> String:
	return str(story.flags.get("knot_now", GATE if _flag(GATE) else SECOND if _flag(SECOND) else ""))


func _ready_on_stretch() -> Array:
	return STRETCH.filter(func(k: String) -> bool: return _ready_at.has(k))


## That drive is over: they are past either end, or off the lane.
func _off_stretch(van: Camper) -> bool:
	var a: Turning = traffic.turnings.get("p2")
	var z: Turning = traffic.turnings.get("mill")
	if a == null or z == null:
		return true
	var n := a.road.nearest(van.global_position.x, van.global_position.z)
	var i := int(n["index"])
	return i < 0 or float(n["dist"]) > 60.0 or i < a.i or i > z.i - 15


## Another jam by chance stands less than two minutes' drive from there.
func _close(key: String) -> bool:
	return standing.any(func(j: KnotPuzzle) -> bool: return absi(j.turning.i - turn(key).i) * Route.SAMPLE_SPACING < CLEAR_M)


func _stretch(van: Camper, story: Story) -> void:
	if standing.any(func(j: KnotPuzzle) -> bool: return j.turning.key in STRETCH):
		return
	var first := _must(SECOND, story) or _must(GATE, story)      # the way to the windmill: as soon as P1 is on his way to P2
	if not first and story.opening_mode:
		return
	var last := _last(story)
	var state := _is()
	if state == "" and last != "":        # an old save: that one was it on this drive
		state = "over"
		story.flags["knot_now"] = last
		story.flags["knot_is"] = state
	if state == "over":
		if not _off_stretch(van):
			return
		state = "past"
		story.flags["knot_is"] = state
	if state == "met":                     # a page read beside it: the same one again
		if not _taken(last) and not _place(van, last, not (MUST.has(last) and _must(last, story))) and why == IN_IT:
			_ready_at.erase(last)          # its queue reaches to where they stand: another one of its kind
		return
	if state == "past" and (driven < CLEAR or traffic.density < 0.3):
		return
	var keys := _ready_on_stretch().filter(func(k: String) -> bool: return k != last and not _taken(k))
	keys.shuffle()
	keys.sort_custom(func(a: String, b: String) -> bool: return a != _shown and b == _shown)
	for key: String in keys:
		if state == "past" and _close(key):
			continue
		if _place(van, key, not (state != "past" and MUST.has(key) and _must(key, story))):
			story.flags["knot_now"] = key
			story.flags["knot_is"] = "ahead"
			_shown = key
			print("[jam] on this drive it is %s%s" % [key, ", last time %s" % last if last != "" else ""])
			return


## Solved, sorted out, driven round or not needed any more.
func _done_with(j: KnotPuzzle) -> void:
	var st: Stand = _of.get(j)
	driven = 0.0
	var story := _story()
	if story != null and j.turning.key in STRETCH and not (st != null and st.by_hand):
		story.flags["knot_now"] = j.turning.key
		story.flags["knot_is"] = "over"


func _taken(key: String) -> bool:
	return turn(key) == null or (standing + _old).any(func(j: KnotPuzzle) -> bool: return j.turning.key == key)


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


## Out of everybody's sight, those cars too that are moved out of the way for it.
func _place(van: Camper, at: String, optional: bool) -> bool:
	var t := turn(at)
	var eyes := traffic._eyes(van)
	if (not optional or _is() == "met") and _on_t < FRESH:     # the page is still up: only nobody may stand where the cars come
		if not _ready_at.has(at):
			_deal(at)
		for c: KnotPuzzle.Piece in _puzzle(_ready_at[at][0], _ready_at[at][1], at).cars:
			var p := c._line_point(c.lines[0], c.start)
			if p.distance_to(van.global_position) < 9.0 or eyes.any(func(e: Vector3) -> bool: return e.distance_to(p) < 5.0):
				why = IN_IT
				return false
		for q in _players():                 # who stood on the snow when it was written down stands on it again, not in it
			if at != HOME and q.seat == null and q.global_position.distance_to(t.road.point(t.i)) < 75.0:
				q.global_position.y += 1.7
		return _put(at, optional)
	for x: float in [-KnotBarrier.LONG, -30.0, -12.0, 0.0, 12.0, 30.0, KnotBarrier.LONG]:
		if not _unseen(t.road.point(t.i + int(x / Route.SAMPLE_SPACING)), eyes, 120.0):
			why = "%.0f m of it is in view" % x
			return false
	for e in traffic.entries:
		var o: TrafficCar = e["car"]
		if o.active and o.visible and o.route == t.road and (o._at == t or absf(o.progress - float(t.i)) < 40.0) and not _unseen(o._pos, eyes, 80.0):
			why = "%s there is in view" % o.name
			return false
	return _put(at, optional)


func _put(at: String, optional: bool) -> bool:
	if not _ready_at.has(at):
		_deal(at)
	_stand_up(_puzzle(_ready_at[at][0], _ready_at[at][1], at), optional)
	_ready_at.erase(at)
	return true


func _unseen(p: Vector3, eyes: Array[Vector3], least: float) -> bool:
	return eyes.all(func(e: Vector3) -> bool: return e.distance_to(p) > TINY) or traffic._hidden(p, eyes, least)


const IN_IT := "somebody is in it"
var why := ""                     ## why none was set up at the last try (tests)

func _over(j: KnotPuzzle) -> void:
	var story := _story()
	_rest = REST
	_again[j.turning.key] = _clock + AGAIN
	_done_with(j)
	if story != null:
		story.flags["knot_seen"] = true       # they know how it is done
		if not j.optional:
			story.flags["knot_" + j.turning.key] = true
	for at: String in [FIRST, "west_end"]:    # the dice for the next time past, after it counts as solved
		if at == j.turning.key or (at == "west_end" and not _due.get(at, false)):
			_due[at] = (_flag(at) or not MUST.has(at)) and randf() < CHANCE
	for p in _players():
		if p.seat == null and j.moved > 0 and p.global_position.distance_to(j.spot(0.0, 0.0)) < 60.0:
			p.think("The road's free. Back to the van.", 4.0, "", func() -> bool: return p.seat == null)


# --- what the players think

func _players() -> Array[PlayerRig]:
	var out: Array[PlayerRig] = []
	for n in get_tree().get_nodes_in_group("player"):
		out.append(n as PlayerRig)
	return out


func _once(p: PlayerRig, key: String, text: String, secs := 4.0, glyph := "") -> void:
	var id := "%s %d" % [key, p.index]
	if _st.said.has(id) or p.thought_t > 0.0:
		return
	_st.said[id] = true
	if key.begins_with("stuck"):
		_st.stuck[p] = text
	var on_foot := p.seat == null
	var hands := p.hand_free()
	var j := now
	p.think(text, secs, glyph, func() -> bool: return j.on and j.moved == 0 and (p.seat == null) == on_foot and (key != "how full" or p.hand_free() == hands))


## A jam that has to be solved: thought of as soon as it can be made out in the player's own view, at the wheel, beside
## the driver or on foot (the user, List 15). It goes before any other thought.
func _in_sight() -> void:
	for j in standing:
		var st: Stand = _of[j]
		if j.level == "first" or j.optional or not j.on or j.moved > 0:
			continue
		for p in _players():
			var id := "in sight %d" % p.index
			if Plant.on("l15_sight") and (p.seat_role != "driver" or p.thought_t > 0.0 or p.global_position.distance_to(j.spot(0.0, 0.0)) > 120.0):
				continue                       # as it was in List 14
			if st.said.has(id) or not _makes_out(p, j):
				continue
			st.said[id] = true
			var seat := p.seat
			var still := func() -> bool: return j.on and j.moved == 0 and p.seat == seat
			if p.seat == null:
				p.think("That's a big jam... maybe I should go and clear it.", 4.0, "", still)
			elif p.vehicle is Camper and p.vehicle.driver == p:
				p.think("That's a big jam... maybe I should park at the side and clear it.", 4.0, "", still)
			else:
				p.think("That's a big jam... maybe we should park at the side and clear it.", 4.0, "", still)


const CrownSight := preload("res://scripts/world/CrownSight.gd")
var _crowns := {}                 ## side road -> CrownSight

func _trees(key: String) -> CrownSight:
	if not _crowns.has(key):
		var t := turn(key)
		_crowns[key] = CrownSight.make(t.road.point(t.i), 340.0)
	return _crowns[key]


## One of its cars is in the view of this player's camera, high enough in it, and no ground, building, tree or other car
## before it.
func _makes_out(p: PlayerRig, j: KnotPuzzle) -> bool:
	var cam := p.cam
	if cam == null or not is_instance_valid(cam) or not cam.is_inside_tree():
		return false                       # online: the other one's camera is not here
	var eye := cam.global_position
	var far := CAR_HIGH / (2.0 * tan(deg_to_rad(cam.fov) * 0.5) * MADE_OUT)
	var skip: Array[RID] = []
	for c in j.cars:
		if not c.knot or not c.visible or eye.distance_to(c._pos) > far or not cam.is_position_in_frustum(c._pos + Vector3.UP):
			continue
		if skip.is_empty():
			skip.append(p.get_rid())
			for o in j.cars:
				skip.append(o.get_rid())
			if p.vehicle is CollisionObject3D:
				skip.append(p.vehicle.get_rid())
		if get_viewport().get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, c._pos + Vector3.UP * 1.2, 1, skip)).is_empty() \
				and not _trees(j.turning.key).hides(eye, c._pos + Vector3.UP * 1.2):
			return true
	return false


func _people(dt: float) -> void:
	var story := _story()
	var first := story == null or not story.flags.has("knot_seen")
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if now.level == "first":               # there the drivers do the talking (KnotGate)
		return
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
		_st.seen_t += dt
	_st.foot_t = _st.foot_t + dt if afoot else _st.foot_t
	for p in near:
		var drives := p.seat != null and van.driver == p
		if p.seat == null and p.thought_t > 0.0 and p.thought == _st.stuck.get(p, ""):
			p.thought_t = 0.0                 # out already: no more wondering whether to get out
		if p.seat != null and _st.seen_t > 1.0 and now.moved == 0:
			if first:
				_once(p, "stuck", "Nobody's moving... maybe I should get out and help them.", 5.0)
				if _st.seen_t > 14.0:
					_once(p, "stuck again", "Still nobody's moving... maybe I should get out and wave at them.", 5.0)
			elif now.optional:
				_once(p, "stuck", "Another jam... maybe I can drive round it, or get out and help." if drives else "Another jam... maybe we can get out and help.", 5.0)
			else:
				_once(p, "stuck", "Another jam... maybe I should get out and wave at them." if drives else "Another jam... maybe we should get out and wave at them.", 5.0)
		elif p.seat == null and first and now.moved == 0 and _st.foot_t > 5.0:
			var asleep := now.cars.any(func(c: KnotPuzzle.Piece) -> bool: return c.knot and not c.tail and c.mind == TrafficCar.Mind.CARELESS and not c.awake)
			if p.hand_free():
				_once(p, "how", "Maybe if I wave at them... they'll drive on, or back up.", 6.0, p.dev.glyph("interact"))
			else:                             # and the key's line again, with a hand free
				_once(p, "how full", "I need a free hand to wave... maybe put this down first.", 6.0, p.dev.glyph("drop"))
			if asleep and _st.foot_t > 12.0:
				_once(p, "phone", "Is he on his phone? Maybe I should knock on his window... or honk.", 5.0)


# --- what the drivers say about them

func _voices(dt: float) -> void:
	if _st.foot_t > 1.5 and now._near_t > 5.0 and now.level != "first" and not _st.said.has("doubt"):
		_st.said["doubt"] = true
		_st.calls = [[0.2, "doubt"], [3.4, "hope"]]
	var n := now.knotted()
	if n < _st.was and now.moved > 0 and not _st.said.has("works") and n > 0:
		_st.said["works"] = true
		_st.calls = [[1.8, "works"]]
	if n == 0 and _st.was > 0 and now.moved > 0:
		_st.calls = [[0.6, "hero"], [3.2, "hero"]]
	_st.was = n
	if _st.calls.is_empty():
		return
	_st.calls[0][0] = float(_st.calls[0][0]) - dt
	if float(_st.calls[0][0]) <= 0.0:
		now.call_out(String((_st.calls.pop_front() as Array)[1]))


# --- an optional one nobody helps with, wherever the other player is

func _by_themselves() -> void:
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		if _of.has(_task_of) and _task_of.on and _task_of.quiet() and _task_of.idle >= HELPLESS:      # nobody has done anything meanwhile
			_of[_task_of].plan = _found
	for j in standing:
		if j.optional and j.on and _task < 0:
			_left_alone(j, _of[j])


func _left_alone(j: KnotPuzzle, st: Stand) -> void:
	if j.idle < HELPLESS:
		st.plan.clear()
		return
	if not st.visited or not j.quiet():
		return
	if st.plan.is_empty():
		_solver = j.solver()
		_task_of = j
		_found = []
		var s := j.stand()
		var me := _solver
		var out := _found
		_task = WorkerThreadPool.add_task(func() -> void: out.assign(me.plan(s[0], s[1], s[2])))
		return
	var step: Array = st.plan.pop_front()
	if not j.by_himself(int(step[0]), int(step[1])):
		st.plan.clear()                  # it stands differently by now: think again


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
