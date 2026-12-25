extends RefCounted
## Somebody on foot BESIDE a side road while drivers turn in there (the user, 2026-12-25: "there was no one in front
## of them but before they turn they asked me to step away"). A driver may tell a player to move only when the player
## really stands on the way he is going to take, and nobody waits before his turning with an empty road.
## R7_KEY: which side road (works). R7_CAR: 0 the truck, 1 the car, else both; R7_WAY: 1 or -1, else both.

const SPOTS := [  # [what, samples past the mouth (the way he drives), m left of the road's middle, really in his way]
	["on the verge past the turning", 4, 4.8, false],
	["at the lane's edge past the turning", 1, 3.0, false],
	["in his lane past the turning", 3, 1.7, false],
	["on the verge before the turning", -9, 4.6, false],
	["on the other verge", 0, -4.6, false],
	["in his lane before the turning", -4, 1.7, true],
]


func run(pt: PlayTest) -> void:
	var boot := pt.boot
	var tr: Traffic = boot.builder.traffic
	var t: Turning = tr.turnings[OS.get_environment("R7_KEY") if OS.get_environment("R7_KEY") != "" else "works"]
	tr.flow = false
	var cars: Array[TrafficCar] = []
	for e in tr.entries:
		var c: TrafficCar = e["car"]
		if cars.size() < 2 and (c._kind() in ["truck", "tanker"]) == cars.is_empty():
			cars.append(c)
		else:
			c.set_active(false)
	pt.reset_camper(t.i - 120)
	pt.place_player(pt.p2(), t.road.point(t.i - 115) + Vector3.UP, 0.0)
	var worst := 0.0
	RoadTalk.luck = 1.0              # no remarks to people who only stand there
	for c in cars:
		for way: int in [1, -1]:
			if OS.get_environment("R7_CAR") not in ["", str(cars.find(c))] or OS.get_environment("R7_WAY") not in ["", str(way)]:
				continue
			for s: Array in SPOTS:
				var at: int = t.i + way * int(s[1])
				var f := t.road.forward(at) * float(way)
				var left := Vector3(f.z, 0.0, -f.x).normalized()
				var p := t.road.point(at) + left * float(s[2])
				p.y = Landscape.ground(p.x, p.z) + 0.3
				pt.place_player(pt.p1(), p, atan2(f.x, f.z))
				for o in cars:
					o.set_active(o == c)
				t.moving = null
				c.mind = TrafficCar.Mind.ARROGANT
				c.enter_lane(float(t.i - way * 40), way, null if way > 0 else t, t if way > 0 else null)
				c.speed = 8.0
				CarBubble.hush(c)
				(tr.get_node("RoadTalk") as RoadTalk)._of.erase(c)      # he meets them for the first time
				var stood := 0.0
				var told := ""
				var near := INF
				var secs := 0.0
				while secs < 26.0 and c.spur == TrafficCar.Spur.NONE or (c.spur == TrafficCar.Spur.ARRIVING and not c.off_road() and secs < 34.0):
					await pt.wait(0.1)
					secs += 0.1
					if c.speed < 0.2:
						stood += 0.1
					var says := CarBubble.read(c)
					if says != "" and not says in told:
						told += " | %s (%s, %s, in front %s)" % [says, CarTalk.why(c), "mood" if c.mood != null else "-", c._lead.name if is_instance_valid(c._lead) else "-"]
						if told.count("|") == 1 and not s[3]:
							await pt.look_at_point(pt.p1(), c._pos + Vector3.UP)
							await pt.shot("r7_%s_%d_%s" % [c._kind(), way, String(s[0]).left(14).replace(" ", "_")])
				var what := "%s going %d, a player %s" % [c._kind(), way, s[0]]
				pt.log_line("%s: %.0f s, stood %.1f s, %s%s" % [what, secs, stood, TrafficCar.Spur.keys()[c.spur], told])
				if s[3]:
					pt.check(stood > 3.0 and told != "" and not "something" in told, "%s: waits and says so" % what)
				else:
					worst = maxf(worst, stood)
					pt.check(told == "", "%s: says nothing%s" % [what, told])
					pt.check(stood < 4.0, "%s: does not wait (%.1f s)" % [what, stood])
	RoadTalk.luck = -1.0
	pt.log_line("longest wait for nothing %.1f s" % worst)
