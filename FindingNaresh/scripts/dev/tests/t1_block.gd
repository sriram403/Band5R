extends RefCounted
## What a driver says to somebody who stands in his way (BlockWords): every line filled in and printed, then blocked
## for real: he speaks of what you do, remarks on it once when you do something else, and does not repeat himself.
## GYM=traffic_yard.

const AT := 62
const M := TrafficCar.Mind
const STEPS := ["tells", "honks", "rude", "again", "two", "change"]

var y: TrafficYard
var car: TrafficCar


func _all_lines(pt: PlayTest) -> void:
	var names := M.keys()
	var bad := []
	var few := []
	var templates := {}
	for about: String in BlockWords.LINES:
		for mind: int in BlockWords.LINES[about]:
			var from: Array = BlockWords.LINES[about][mind]
			if from.size() < 4:
				few.append("%s %s" % [about, names[mind]])
			for t: String in from:
				if templates.has(t):
					bad.append("twice: " + t)
				templates[t] = true
				var out := {}
				for doing: String in ["standing again" if about == "change" else BlockWords.STANDS, "crouching there", "hiding in a box", "jumping around", "lying there"]:
					for w: String in ["", " in this snow", " in this storm", " in this cold"]:
						var s := BlockWords.fill(mind, t, doing, w)
						out[s] = true
						if s.contains("{") or s.contains("  ") or s.split(" ").size() > BlockWords.WORDS or s.strip_edges() != s:
							bad.append(s)
						if (mind == M.AGGRESSIVE and s != s.to_upper()) or (mind == M.CARELESS and s != s.to_lower()):
							bad.append("case: " + s)
				pt.log_line("%s %s: %s" % [about, names[mind], " | ".join(out.keys())])
		if about in STEPS and (BlockWords.LINES[about] as Dictionary).size() < 5:
			few.append(about)
	for mind: int in BlockWords.AT_LAST:
		if (BlockWords.AT_LAST[mind] as Array).size() < 3:
			few.append("at last %s" % names[mind])
		for t: String in BlockWords.AT_LAST[mind]:
			pt.log_line("at last %s: %s" % [names[mind], t])
			for o: String in templates:          # or a complaint would pass for thanks
				if o.contains(t):
					bad.append("thanks inside: " + o)
	pt.check(bad.is_empty(), "every line whole, at most %d words, his own case %s" % [BlockWords.WORDS, bad])
	pt.check(few.is_empty(), "four lines for each mind and step, three thanks %s" % [few])


## Many cars complaining one after the other: how soon a line comes back.
func _no_repeats(pt: PlayTest) -> void:
	BlockWords._spoken.clear()
	var last: Array[String] = []
	var again := 0
	for k in 300:
		var s := BlockWords.line(k % 5, STEPS[(k / 5) % 3])
		again += 1 if s in last else 0
		last.append(s)
		if last.size() > BlockWords.FRESH:
			last.pop_front()
	pt.check(again == 0, "300 complaints of all minds: none among the last %d (%d)" % [BlockWords.FRESH, again])
	BlockWords._spoken.clear()


## Everything he says until `secs` after he first spoke; crouches `crouch` s after that.
func _round(pt: PlayTest, mind: int, secs: float, crouch := -1.0, shot := "") -> Array:
	var p := pt.p1()
	var f := y.lane.forward(AT)
	pt.key(KEY_CTRL, false)
	await pt.place_player(p, y.lane.point(AT) - y.lane.right(AT) * 2.4 + Vector3.UP * 0.2, atan2(f.x, f.z))
	await pt.place_player(pt.p2(), y.lane.point(AT) - y.lane.right(AT) * 9.4 + Vector3.UP * 0.4, 0.0)
	car.spite = null
	CarBubble.hush(car)
	car.mind = mind as TrafficCar.Mind
	car.enter_lane(float(AT) - 14.0, 1, car.ends[0], y.traffic.turnings["mill"])
	car.speed = 7.0
	var said := []
	var last := ""
	var t := 0.0
	var began := -1.0
	var down := false
	var shown := false
	while t < 40.0 and (began < 0.0 or t < began + secs):
		await pt.boot.get_tree().physics_frame
		t += 1.0 / 60.0
		var w := CarBubble.read(car)
		if w != last and w != "":
			said.append([t - began if began >= 0.0 else 0.0, w, Spite.felt(car)])
			began = t if began < 0.0 else began
		last = w
		if crouch >= 0.0 and began >= 0.0 and not down and t > began + crouch:
			down = true
			pt.key(KEY_CTRL, true)
		if shot != "" and not shown and down and w.containsn("crouching"):
			shown = true
			await pt.look_at_point(p, car._pos + Vector3.UP * 1.7)
			await pt.shot(shot)
	pt.key(KEY_CTRL, false)
	for s: Array in said:
		pt.log_line("  %s %.1f s '%s' (anger %.1f)" % [M.keys()[mind], s[0], s[1], s[2]])
	return said


func run(pt: PlayTest) -> void:
	y = pt.boot.world.get_node("TrafficYard") as TrafficYard
	y.names_on = false
	for e in y.traffic.entries:
		var c: TrafficCar = e["car"]
		if car == null and c.ends[0].key == "home" and c.ends[1].key == "mill" and c._kind() not in ["truck", "tanker", "tractor"]:
			car = c
			continue
		c.set_active(false)
	_all_lines(pt)
	_no_repeats(pt)
	pt._ts_set(1.0)
	pt.log_line("weather here: '%s'" % RoadTalk.of(car).weather_at(car._pos))
	var one := await _round(pt, M.PASSIVE, 9.0, 2.0, "t1_block_crouch")
	var named := one.filter(func(s: Array) -> bool: return float(s[0]) > 2.0 and String(s[1]).containsn("crouching"))
	pt.check(not one.is_empty() and not String(one[0][1]).containsn("crouching"), "standing: he does not speak of crouching")
	pt.check(not named.is_empty() and float(named[0][0]) > 2.5 and float(named[0][0]) < 3.6, "crouching: he names it soon after")
	var remarks := one.filter(func(s: Array) -> bool:
		return (BlockWords.LINES["change"][M.PASSIVE] as Array).any(func(l: String) -> bool: return BlockWords.fill(M.PASSIVE, l, "crouching there", "") == s[1]))
	pt.check(remarks.size() == 1, "he remarks on the change once (%d)" % remarks.size())
	var even := true
	for s: Array in one:             # his anger is the time you stand there, remark or not
		even = even and absf(float(s[2]) - float(one[0][2]) - float(s[0])) < 0.15
	pt.check(even, "the remark makes him neither angrier nor calmer")
	var two := await _round(pt, M.PASSIVE, 8.0)
	var words := two.map(func(s: Array) -> String: return s[1])
	pt.check(not two.is_empty() and one.all(func(s: Array) -> bool: return not s[1] in words), "the second time he says something else")
	pt.check(two.all(func(s: Array) -> bool: return not String(s[1]).containsn("crouching")), "and nothing of crouching while you stand")
