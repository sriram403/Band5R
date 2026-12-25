extends RefCounted
## Thanks as a reward (Thanks): a driver somebody really helped thanks in his own way, one nobody helped does not, and
## with the dice the other way there is only the plain line.

const M := TrafficCar.Mind
const HELPS := ["on", "other", "woke", "van", "aside"]
## one of these must be in every line about that kind of help
const NAMES := {
	"on": "wav|direct|guid", "other": "car|that one|him|he's", "woke": "wak|woke|knock",
	"van": "van|mov|room|fit|park", "aside": "aside|room|mov|let|hitting|feet",
}

var y: TrafficYard


func _lines(pt: PlayTest) -> void:
	var last := ""
	for mind: int in M.values():
		for help: String in HELPS:
			var all: Array = Thanks.LINES[mind][help]
			var re := RegEx.create_from_string("(?i)" + NAMES[help])
			var bad := all.filter(func(t: String) -> bool: return t.split(" ").size() > 8 or t.contains("?") or re.search(t) == null)
			pt.check(all.size() >= 3 and bad.is_empty(), "driver %d, helped by '%s': three short lines about it %s" % [mind, help, bad])
			for k in 12:
				var t := Thanks.line(mind, help)
				if t == last:
					pt.check(false, "twice in a row: " + t)
				last = t


func _put(c: TrafficCar, at: float, mind: int) -> void:
	c.spite = null
	c.mind = mind as TrafficCar.Mind
	c.enter_lane(at, 1, y.traffic.turnings["home"], y.traffic.turnings["mill"])
	c.speed = 4.0


## He was held up by `why` and drives on now; CarTalk finds out for itself.
func _freed(pt: PlayTest, c: TrafficCar, mind: int, van: Node3D, moved: bool) -> Dictionary:
	_put(c, 205.0, mind)
	var talk := y.traffic.get_node("CarTalk") as CarTalk
	var r := Vector3(-c._heading.z, 0, c._heading.x)
	await pt.place_player(pt.p1(), c._pos + c._heading * 9.0 - r * 5.0 + Vector3.UP * 0.2, 0.0)
	talk._forget(c)
	talk.said.erase(c)
	RoadTalk.of(c)._notes(c)["rest"] = 1.0      # he has just been complaining: no small talk in between
	CarBubble.hush(c)
	talk._why[c] = {"why": ["other", "your van", ""] if moved else ["other", "the white car", ""], "words": "", "s": 1.0,
		"by": van if moved else null, "by_at": van.global_position + Vector3(5, 0, 0), "at": c._pos, "to": c._heading}
	var got := {"words": "", "flash": 0, "toots": 0, "low": 99.0, "arm": false, "at": -1.0, "late": "", "long": 0.0, "real": false}
	var lit := false
	var shot := false
	var loud := false
	for k in 130:
		await pt.wait(0.05)
		if k % 4 == 0:
			await pt.look_at_point(pt.p1(), c._pos + Vector3.UP * 1.3)
		var now := CarBubble.read(c)
		var t := Thanks.of(c)
		got["real"] = got["real"] or t != null
		if now != "" and got["words"] == "":
			got["words"] = now
			got["at"] = k * 0.05
		elif now != "" and now != got["words"]:
			got["late"] = now
		var four := c._blinks[0].visible and c._blinks[2].visible
		got["flash"] += 1 if four and not lit else 0
		lit = four
		var on := c._horn != null and c._horn.target > 0.0
		got["toots"] += 1 if on and not loud else 0
		got["long"] += 0.05 if on else 0.0
		loud = on
		if k < 50:
			got["low"] = minf(got["low"], c.speed)
		if c.get_node_or_null("WaveArm") != null and not got["arm"]:
			got["arm"] = true
			await pt.look_at_point(pt.p1(), c._pos + Vector3.UP * 1.3)
			await pt.wait(0.2)
			await pt.shot("t1_thanks_arm")
		if mind == M.PASSIVE and moved and four and not shot and Thanks.luck == 0.0:
			shot = true
			await pt.shot("t1_thanks_lamps")
	pt.log_line("%s moved %s: %s" % [M.find_key(mind), moved, got])
	return got


func run(pt: PlayTest) -> void:
	y = pt.boot.world.get_node("TrafficYard") as TrafficYard
	pt._ts_set(1.0)
	y.names_on = false
	_lines(pt)
	var van := pt.get_tree().get_first_node_in_group("camper") as Node3D
	pt.check(van != null, "the van is there")
	for e in y.traffic.entries:
		(e["car"] as TrafficCar).put_away(y.traffic.turnings["home"], 90.0)
	var c: TrafficCar = y.traffic.entries[0]["car"]
	for mind: int in M.values():
		Thanks.luck = 0.0
		var g := await _freed(pt, c, mind, van, true)
		pt.check(g["words"] in Thanks.LINES[mind]["van"], "driver %d thanks for the van: '%s'" % [mind, g["words"]])
		pt.check(g["late"] == "", "and then nothing more '%s'" % g["late"])
		match mind:
			M.PASSIVE: pt.check(g["flash"] == 2, "hazard lights twice (%d)" % g["flash"])
			M.CAREFUL: pt.check(g["toots"] == 3 and g["long"] < 0.6, "three tiny toots (%d, %.2f s)" % [g["toots"], g["long"]])
			M.CARELESS: pt.check(g["arm"] and g["at"] > 1.2, "waves late (%.1f s)" % g["at"])
			M.ARROGANT: pt.check(g["toots"] == 0 and g["low"] < 2.5, "no toot, slows (%.1f m/s)" % g["low"])
			M.AGGRESSIVE: pt.check(g["toots"] == 1 and g["long"] > 1.2, "one long horn (%.2f s)" % g["long"])
	var none := await _freed(pt, c, M.PASSIVE, van, false)
	pt.check(not none["real"] and none["flash"] == 0, "nobody helped him: no thanks '%s'" % none["words"])
	Thanks.luck = 1.0
	var plain := await _freed(pt, c, M.PASSIVE, van, true)
	pt.check(not plain["real"] and plain["words"] in CarWords.LINES[ "thanks"][M.PASSIVE], "the dice the other way: the plain line '%s'" % plain["words"])

	# the knot: who remembers what was done for him
	Thanks.luck = 0.0
	var j := y.traffic.jam
	j.start_now()
	await pt.place_player(pt.p1(), j.spot(9.0, 8.0) + Vector3.UP * 0.3, 0.0)
	await pt.wait(1.5)
	var phone := j.car("hatch")
	var pushy := j.car("estate")
	var truck := j.car("lorry")
	pt.log_line("in the way: hatch %s, estate %s, lorry %s" % [phone.holder, pushy.holder, truck.holder])
	pt.check(phone.help + pushy.help + truck.help == "", "nobody helped yet")
	j._knock_window(pt.p1(), phone)
	pt.check(phone.help == "woke", "the sleepy one was woken")
	j._wave(pt.p1(), pushy, JunctionJam.BACK)
	pt.log_line("helped: hatch %s, estate %s, lorry %s" % [phone.help, pushy.help, truck.help])
	var said := {}
	for k in 500:
		await pt.wait(0.1)
		for o: JunctionJam.Car in [phone, pushy, truck]:
			var t := Thanks.of(o)
			if t != null and not said.has(o):
				said[o] = t.words
				pt.log_line("%s thanks for '%s': %s" % [o.who, t.help, t.words])
				pt.check(t.help == o.help and t.words in Thanks.LINES[o.mind][o.help], "%s thanks for what was done" % o.who)
				if o == phone:
					await pt.wait(2.0)
					await pt.look_at_point(pt.p1(), o._pos + Vector3.UP)
					await pt.shot("t1_thanks_knot")
		if j.knotted() == 0:
			break
	pt.check(said.has(phone), "the woken one thanks")
	for o: JunctionJam.Car in [phone, pushy, truck]:
		pt.check(o.help != "" or not said.has(o), "%s: no help, no thanks" % o.who)
	Thanks.luck = -1.0
