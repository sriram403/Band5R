extends RefCounted
## The three junctions of the demo (KnotPuzzle): the desk's buttons set them up, the page's solutions solve them with real
## cars, nobody touches anybody, and after wrong signs there is still a way out (each position goes to the log as STATE;
## `node design/junctions/ingame.js <log>` asks the solver about every one of them).
## Parts: EASY MEDIUM HARDEST (solution), WRONG (random signs; WRONG1..3 one level), HAND (easy with keys and mouse).

const ON := JunctionJam.ON
const BACK := JunctionJam.BACK
const KNOCK := 0
## List 13: the easy ones are new (nobody wants to go the wrong way any more); their solution is read from KnotLevels.
var WAYS := {
	"easy": way_of("easy", 0),
	"medium": [[2, KNOCK], [2, BACK], [4, ON], [3, ON], [3, BACK], [4, BACK], [2, ON], [3, ON], [4, ON]],
	"hardest": [[3, BACK], [5, KNOCK], [1, BACK], [5, BACK], [2, BACK], [6, BACK], [5, ON], [6, ON], [2, ON], [3, ON], [1, ON]],
}


static func way_of(level: String, n: int) -> Array:
	var out := []
	for s: String in String(KnotLevels.ALL[level][n]["way"]).split(" "):
		if s[1] != "*":
			out.append([int(s[0]), {"k": KNOCK, "+": ON, "-": BACK}[s[1]]])
	return out


var y: TrafficYard
var pt: PlayTest
var j: KnotPuzzle
var bumps := {}                   ## "a b": a car of the junction and another inside each other


## Every tick, closer than the board's own count, and only the junction's cars.
func _watch() -> void:
	if j == null or not j.on:
		return
	for c in j.cars:
		if not c.knot:
			continue
		for o in TrafficCar._all:
			if o != c and o.active and o.visible and o._pos.distance_squared_to(c._pos) < 80.0 and JunctionJam.gap_of(JunctionJam.box_of(c), JunctionJam.box_of(o)) < -0.02 \
					and not bumps.has("%s %s" % [c.name, o.name]) and not bumps.has("%s %s" % [o.name, c.name]):
				bumps["%s %s" % [c.name, o.name]] = true
				pt.log_line("BUMP %s at %d and %s, sample %.0f, %.1f m/s" % [c.name, c.at, o.name, o.progress, o.speed])


func _still(most := 25.0) -> void:
	var quiet := 0.0
	while most > 0.0 and quiet < 0.8:
		await pt.wait(0.1)
		most -= 0.1
		var busy := j.cars.any(func(c: KnotPuzzle.Piece) -> bool: return c.knot and (c.speed > 0.02 or c.order != JunctionJam.NONE or (c.mind == TrafficCar.Mind.AGGRESSIVE and j._open(c, c.at + 1))))
		quiet = 0.0 if busy else quiet + 0.1


func _state() -> String:
	var p := []
	var a := []
	for c: KnotPuzzle.Piece in j.cars:
		if not c.tail:
			var at := c.at - KnotPuzzle.EXTRA
			p.append(at if c.knot and at < c.track.size() - 1 - 2 * KnotPuzzle.EXTRA else -1)
			a.append(1 if c.awake or c.mind != TrafficCar.Mind.CARELESS else 0)
	return "STATE %s %s %s %d" % [j.level, ",".join(p), ",".join(a), 1 if j.made else 0]


func _press(which: String) -> void:
	var names := {"easy": "Easy", "medium": "Medium", "hardest": "Hardest"}
	for n in y.get_node("Desk").find_children("Button*", "Area3D", true, false):
		if n.get_meta("prompt", "") == names[which]:
			(n.get_meta("callback") as Callable).call(pt.p1())
	j = y.traffic.jam as KnotPuzzle
	pt.check(j != null and j.level == which and j.on, "%s: its button sets it up" % which)
	await pt.place_player(pt.p1(), j.spot(-6.0, 10.0) + Vector3.UP * 0.3, 0.0)
	await pt.wait(1.0)


func _do(who: int, what: int) -> void:
	var c := j.car(str(who))
	if what == KNOCK:
		j._knock_window(pt.p1(), c)
	else:
		j._wave(pt.p1(), c, what)


func _view(tag: String) -> void:
	var cam := Camera3D.new()
	var was: Camera3D = pt.boot.viewports[0].get_camera_3d()
	pt.boot.viewports[0].add_child(cam)
	cam.global_position = j.spot(-6.0, 17.0) + Vector3.UP * 25.0
	cam.look_at(j.spot(0.0, -7.0), Vector3.UP)
	cam.fov = 70.0
	cam.current = true
	await pt.wait(0.3)
	await pt.shot(tag)
	was.current = true
	cam.queue_free()


func _solve(which: String) -> void:
	await _press(which)
	var touched := bumps.size()
	pt.log_line(_state())
	await _view("t1_three_" + which)
	pt.check(j.cars.all(func(c: KnotPuzzle.Piece) -> bool: return c.at == c.begins), "%s: nobody leaves by himself" % which)
	for s: Array in WAYS[which]:
		var c := j.car(str(s[0])) as KnotPuzzle.Piece
		if not c.knot:
			pt.log_line("%s is away already" % c.who)
			continue
		_do(s[0], s[1])
		await _still()
		pt.log_line("%s %s -> %s" % [s[0], ["knock", "on", "back"][s[1]], _state()])
	for k in 40:
		if j.knotted() == 0:
			break
		await pt.wait(1.0)
	pt.check(j.knotted() == 0, "%s: solved with the page's solution (%d signs)" % [which, j.signs])
	for k in 60:
		if not j.on:
			break
		await pt.wait(1.0)
	pt.check(not j.on, "%s: the queues behind them get away too" % which)
	for c: KnotPuzzle.Piece in j.cars:
		if c.knot:
			pt.log_line("left: %s at %d of %d, order %d, way %s" % [c.who, c.at, c.out_no, c.order, j._in_his_way(c)])
	pt.check(bumps.size() == touched, "%s: nobody touches anybody (%d)" % [which, bumps.size() - touched])


func _wrong(which: String) -> void:
	await _press(which)
	var touched := bumps.size()
	for k in 26:
		var on := j.cars.filter(func(c: KnotPuzzle.Piece) -> bool: return c.knot and not c.tail)
		if on.is_empty():
			break
		var c: KnotPuzzle.Piece = on[randi() % on.size()]
		_do(int(c.who), KNOCK if c.mind == TrafficCar.Mind.CARELESS and not c.awake else [ON, BACK][randi() % 2])
		if k % 3 == 2:
			await pt.wait(0.7)        # the next sign while they are still rolling
		else:
			await _still(12.0)
			pt.log_line(_state())
	pt.check(bumps.size() == touched, "%s, wrong signs: nobody touches anybody (%d)" % [which, bumps.size() - touched])


## As a player does it: walk up, look, hold E and move the mouse.
func _by_hand() -> void:
	await _press("easy")
	var p := pt.p1()
	for s: Array in WAYS["easy"]:
		var c := j.car(str(s[0])) as KnotPuzzle.Piece
		if not c.knot:
			continue
		var r := Vector3(-c._heading.z, 0, c._heading.x)
		var nose: bool = s[1] != KNOCK
		var from := c._pos + (c._heading * (c.body_half + 1.6) + r * 1.5 if nose else r * (c.half_width + 0.9) + c._heading * 0.3)
		await pt.place_player(p, from + Vector3.UP * 0.2, 0.0)
		await pt.look_at_point(p, c._pos + Vector3.UP * 1.2 + (r * c.half_width if not nose else Vector3.ZERO))
		await pt.wait(0.4)
		pt.log_line("before %s: '%s'" % [c.who, p.prompt_text])
		await pt.shot("t1_three_hand_%s_%d" % [c.who, s[1]])
		var was := j.signs
		if nose:
			pt.key(KEY_E, true)
			await pt.wait(0.4)
			pt.mouse(Vector2(0, 90 if s[1] == ON else -90))
			await pt.wait(0.3)
			pt.key(KEY_E, false)
		else:
			await pt.tap(KEY_E)
		await pt.wait(0.3 if nose else 4.0)        # just woken he says sorry first
		pt.check(j.signs == was + 1, "by hand: car %s gets the sign" % c.who)
		if s[1] == ON:
			await pt.place_player(p, j.spot(-3.0, 10.0) + Vector3.UP * 0.3, 0.0)
		await _still()
	await pt.wait(14.0)
	pt.check(j.knotted() == 0, "by hand: easy is solved")


func run(t: PlayTest) -> void:
	pt = t
	y = pt.boot.world.get_node("TrafficYard") as TrafficYard
	pt._ts_set(2.0)
	pt.get_tree().physics_frame.connect(_watch)
	var only := OS.get_environment("T1_ONLY")
	if "DESK" in only:
		var d := y.get_node("Desk") as Node3D
		await pt.place_player(pt.p1(), d.to_global(Vector3(2.4, 0.2, 2.6)), 0.0)
		await pt.look_at_point(pt.p1(), d.to_global(Vector3(2.4, 0.7, 0.0)))
		await pt.wait(0.4)
		await pt.shot("t1_three_desk")
	for which: String in WAYS:
		if only == "" or which.to_upper() in only:
			await _solve(which)
	if only == "" or "WRONG" in only:
		seed(5)
		for k in 3:
			if only in ["", "WRONG"] or "WRONG%d" % (k + 1) in only:
				await _wrong(WAYS.keys()[k])
	if only == "" or "HAND" in only:
		pt._ts_set(1.0)
		await _by_hand()
	y._knot()
	await pt.wait(1.0)
	pt.check(y.traffic.jam.few and y.traffic.jam.on and (j == null or not j.on), "KNOT AT D puts the first knot back")
