extends RefCounted
## The user, 2026-12-24: "why is the truck floating": a tractor with its tail 2 m in the air on the verge.
## 1. the car feeder's own function, many times: is a car ever put on the lane past the end of its stretch?
## 2. every state put by hand, all along the lane: wheels, pitch
## 3. cars waved about at random round the player: wheels, pitch, two cars in one place

const GAP := 0.35
const TILT := 6.0
const AXLES := {"hatch": [-1.2, 1.15], "estate": [-1.45, 1.4], "pickup": [-1.45, 1.4], "van": [-1.45, 1.25],
	"truck": [-2.1, 1.9], "tanker": [-2.1, 1.9], "tractor": [-0.8, 1.7]}
var pt: PlayTest
var skip: Array[RID] = []
var roads: Array = []
var worst := {}                  # key -> [score, text, transform, car, gap, tilt]
var over := {}                   # pair -> [m, text]
var strays := {}
var floor_name := ""
var names := {}                  # worst key -> what lay under it


func run(p: PlayTest) -> void:
	pt = p
	await pt.fresh_hands()
	var b = pt.boot.builder
	var tr: Traffic = b.traffic
	roads = b.network.by_name.values()
	for c in TrafficCar._all:
		skip.append(c.get_rid())
	for n in pt.get_tree().get_nodes_in_group("player") + pt.get_tree().get_nodes_in_group("camper"):
		skip.append((n as CollisionObject3D).get_rid())
	var lane: Route = (tr.turnings["home"] as Turning).road
	for c in TrafficCar._all:
		pt.log_line("car %s: %s, look %d, mind %d" % [c.name, c._kind(), c.look, c.mind])
	await _nails(tr, lane, true)       # the fault put back: the picture, and proof that these checks see it
	await _nails(tr, lane, false)
	await _feeder(tr, lane)
	_sweep(tr, lane)
	await _live(tr, lane)
	_report()
	for k in ["feeder", "hand", "live"]:
		var g := 0.0
		var t := 0.0
		for key: String in worst:
			if key.begins_with(k):
				g = maxf(g, worst[key][4])
				t = maxf(t, worst[key][5])
		pt.check(g <= GAP, "%s: no wheel more than %.2f m off the ground (%.2f)" % [k, GAP, g])
		pt.check(t <= TILT, "%s: no car tilted more than %.0f deg from the ground (%.1f)" % [k, TILT, t])
	pt.check(float(worst.get("planted way -1", [0, 0, 0, 0, 0.0])[4]) > 1.0, "old rule: the tractor's wheels hang more than 1 m off (%.2f)" % float(worst.get("planted way -1", [0, 0, 0, 0, 0.0])[4]))
	pt.log_line("floor under the worst was: %s" % [names])
	pt.check(strays.is_empty(), "no car outside its own stretch %s" % [strays])
	pt.check(over.is_empty(), "no two cars in one place (%d pairs)" % over.size())


## The user's tractor: it turns round before the nails, no room there, so its turning place moves nearer
## (TrafficCar._turn_further). Then a driver's look: does it think it goes on through the nails?
func _nails(tr: Traffic, lane: Route, old_rule: bool) -> void:
	Plant.on("")
	if old_rule:
		Plant._names["nails_float"] = true
	else:
		Plant._names.erase("nails_float")
	Roadworks.spilled = true           # List 13: the nails lie there after the accident only, and cars go round them
	Roadworks.centre = -4.0            # NailStop counts from their middle: sample AT
	for d: int in [-1, 1]:
		var c := _spare(tr, lane)
		c.put_away(tr.turnings["home"], 0.0)
		c.set_physics_process(false)
		c.sync_to_physics = false
		var mind := c.mind
		c.mind = TrafficCar.Mind.CARELESS
		c.enter_lane(float(Roadworks.AT) - float(d) * 33.0, d, tr.turnings["home"], tr.turnings["mill"])
		NailStop._round_at(c, -66.0)
		c._start_turn()
		c._turn_wait = 21.0
		c._turn_further()
		c._load_frame(c.progress)
		var stop := float(c.last if d > 0 else c.first)
		NailStop.meet(c)
		pt.log_line("nails way %d: turns at sample %.0f (%.0f m before), taken for the nails: %s" % [d, stop, absf(stop - Roadworks.AT) * 2.0, c.nails != null])
		pt.check((c.nails != null) == old_rule, "way %d, %s: one that turns round before the nails %s" % [d, "old rule" if old_rule else "now",
			"was sent through them" if old_rule else "does not go through them"])
		if c.nails != null:          # what follows
			c.nails._coming(-50.0)
			if c.nails.wheel:
				for k in 1500:
					c._looked = false
					c.nails._stop = false
					c.nails._pull(1.0 / 60.0)
					c._position_on_road()
					if k % 5 == 0:
						_measure(c, "planted way %d" % d)
					if c.nails == null or NailStop.along(c) > 41.0:
						break
				_measure(c, "planted way %d" % d)
				var o := c.global_position
				pt.log_line("counts itself at %.0f m, stands at sample %d, height %.2f, pitch %.0f deg" % [NailStop.along(c), int(lane.nearest(o.x, o.z)["index"]), o.y,
					rad_to_deg(asin(-c.global_basis.z.y))])
				c._show(true)
				c.reset_physics_interpolation()
				await pt.place_player(pt.p1(), o + c.global_basis.x * 9.0 * float(1) + Vector3.UP * 0.5, 0.0)
				await _side(c, "l10_float_nails_%s" % ("on" if d > 0 else "back"))
			if c.nails != null:
				c.nails.end()
		c.mind = mind
		c.set_physics_process(true)
		c.sync_to_physics = true
		c.put_away(tr.turnings["home"], 5.0)
	Roadworks.spilled = false
	Roadworks.centre = 0.0


## From the road, low, square on its side.
func _side(c: TrafficCar, tag: String) -> void:
	await pt.wait(0.3)
	var sv := SubViewport.new()
	sv.size = Vector2i(1280, 720)
	sv.world_3d = c.get_world_3d()
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var cam := Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.fov = 45.0
	sv.add_child(cam)
	pt.add_child(sv)
	var f := -c.global_basis.z
	f.y = 0.0
	var r := f.normalized().cross(Vector3.UP)
	var from := c.global_position + r * 9.0 + f * 5.0
	from.y = Landscape.ground(from.x, from.z) + 1.8
	cam.look_at_from_position(from, c.global_position + Vector3.UP * 0.6)
	cam.current = true
	for k in 4:
		await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png(ProjectSettings.globalize_path(pt.shots_dir + "/test_%s.png" % tag))
	sv.queue_free()
	pt.log_line("picture test_%s.png" % tag)


func _spare(tr: Traffic, lane: Route) -> TrafficCar:
	for c in TrafficCar._all:
		if c._kind() == "tractor" and c.route == lane and c.traffic == tr and c.active and c.nails == null and not c is Lorry:
			return c
	return null


## The van drives, a slow one is put ahead of it: Traffic._feed, `side` = d.
func _feeder(tr: Traffic, lane: Route) -> void:
	var c := _spare(tr, lane)
	c.sync_to_physics = false
	c.set_physics_process(false)
	var n := 0
	var bad := 0
	var show := []
	var high := [0.0, Transform3D.IDENTITY]
	var none: Array[Vector3] = []
	for at in range(40, 820, 2):
		for d: int in [1, -1]:
			if not tr._bring(c, lane, at, d, d, none, Traffic.AWAY_M):
				continue
			n += 1
			var past := maxf(c.progress - float(c.last), float(c.first) - c.progress)
			if past <= 0.0:
				continue
			bad += 1
			strays["feeder"] = bad
			_measure(c, "feeder placed")
			# a player waves it aside: the nose goes off the road first
			for side: float in [-1.0, 1.0]:
				for m: float in [1.0, 2.0, 3.0, 4.0]:
					c._dodge = side * m
					c._slope = side * 0.4
					c._position_on_road()
					_measure(c, "feeder waved aside")
					if c.global_basis.z.y > float(high[0]):      # tail up
						high = [c.global_basis.z.y, c.global_transform]
			c._dodge = 0.0
			c._slope = 0.0
			if show.is_empty():
				show = [c.progress, c.first, c.last]
	pt.log_line("feeder: %d put ahead, %d past the end of their stretch, first %s" % [n, bad, show])
	pt.log_line("feeder: steepest nose down %.1f deg" % rad_to_deg(asin(float(high[0]))))
	var w := [0, 0, high[1]]
	if float(high[0]) > 0.0:
		c.global_transform = w[2]
		c._show(true)
		c.reset_physics_interpolation()
		var o: Vector3 = (w[2] as Transform3D).origin
		await pt.place_player(pt.p1(), o + (w[2] as Transform3D).basis.x * 9.0 + Vector3.UP * 0.5, 0.0)
		await pt.wait(0.4)
		pt.log_line("picture %s" % await pt.shot_side("l10_float", o, Vector3.INF, -(w[2] as Transform3D).basis.z, "", "past its stretch, waved aside"))
	c.set_physics_process(true)
	c.sync_to_physics = true
	c.put_away(tr.turnings["home"], 5.0)


func _sweep(tr: Traffic, lane: Route) -> void:
	var c := _spare(tr, lane)
	c.sync_to_physics = false
	c.spur = TrafficCar.Spur.NONE
	c._show(true)
	for d: int in [1, -1]:
		c.direction = d
		c.set_stretch(tr.turnings["home"], tr.turnings["mill"])
		for i in range(c.first, c.last, 3):
			c.progress = float(i)
			c.spur = TrafficCar.Spur.NONE
			c._turn = -1.0
			for q in [[0.0, 0.0], [1.6, 0.4], [1.6, -0.4], [2.6, 0.4], [2.6, -0.4], [2.6, 0.0], [-4.8, 0.0], [-7.4, 0.4], [-7.4, -0.4]]:
				c._dodge = q[0]
				c._slope = q[1]
				c._position_on_road()
				_measure(c, "hand lane way %d" % d)
			c._start_turn()
			for k in 9:
				c._turn_s = c._turn_len * float(k) / 8.0
				c._position_on_road()
				_measure(c, "hand turning way %d" % d)
			c._turn = -1.0
		# into a side road, from its mouth and from up to 20 samples past it
		for key: String in tr.turnings:
			var t: Turning = tr.turnings[key]
			for late: int in [0, 4, 8, 12, 20]:
				c.progress = float(t.i - d * Turning.LEAD + d * late)
				if c.progress < 12.0 or c.progress > float(c.last):
					continue
				c.spur = TrafficCar.Spur.NONE
				c._dodge = 0.0
				c._slope = 0.0
				c._position_on_road()
				var line := t.line(d, true)
				c._at = t
				c._line = line
				c._line_s = (5.0 - (float(t.i - d * Turning.LEAD) - c.progress) * float(d)) * Route.SAMPLE_SPACING
				c._shift = c._pos - (c._line_point(line, c._line_s + c.body_half * 0.6) + c._line_point(line, c._line_s - c.body_half * 0.6)) * 0.5
				c._shift_s = c._line_s
				c.spur = TrafficCar.Spur.ARRIVING
				while c._line_s < float(line.size()) * Turning.STEP - c.body_half:
					c._position_on_road()
					_measure(c, "hand into a side road, %d samples late" % late)
					c._line_s += 1.5
	c.spur = TrafficCar.Spur.NONE
	c._at = null
	c._dodge = 0.0
	c._slope = 0.0
	c.sync_to_physics = true
	c.put_away(tr.turnings["home"], 5.0)


func _live(tr: Traffic, lane: Route) -> void:
	seed(7)
	# where the user stood: by the road works, the nails' wrecks both ways, then by a side road
	var spots := [[Roadworks.AT + 24, 130], [Roadworks.AT - 24, 130], [(tr.turnings["town_end"] as Turning).i - 14, 60]]
	for spot: Array in spots:
		var at: int = spot[0]
		await pt.place_player(pt.p1(), lane.point(at) + lane.right(at) * 11.0 + Vector3.UP * 1.0, 0.0)
		pt._ts_set(6.0)
		for k in int(spot[1]):
			for j in 12:
				await pt.get_tree().physics_frame
			_all_now(k)
			if k % 8 == 0:
				_wave_one(lane.point(at))
	pt._ts_set(1.0)
	await _shoot()


func _wave_one(at: Vector3) -> void:
	var near: Array[TrafficCar] = []
	for c in TrafficCar._all:
		if c.active and c.visible and c.speed < 1.5 and c.wreck == TrafficCar.Wreck.NONE and c.spur != TrafficCar.Spur.AWAY \
				and not (c.nails != null and c.nails.wheel) and c._pos.distance_to(at) < 120.0:
			near.append(c)
	if near.is_empty():
		return
	var c: TrafficCar = near[randi() % near.size()]
	match randi() % 4:
		0: c.wave(true)
		1: c.wave(false)
		2: c.wave_side(c._heading.cross(Vector3.UP))
		3: c.wave_side(-c._heading.cross(Vector3.UP))


## The worst live one, put there again, from the side.
func _shoot() -> void:
	var best := ""
	for k: String in worst:
		if k.begins_with("live") and (best == "" or worst[k][0] > worst[best][0]):
			best = k
	if best == "":
		return
	var c: TrafficCar = worst[best][3]
	var at: Transform3D = worst[best][2]
	c.sync_to_physics = false
	c.set_physics_process(false)
	c._show(true)
	c.global_transform = at
	c.reset_physics_interpolation()
	await pt.place_player(pt.p1(), at.origin + at.basis.x * 9.0 + Vector3.UP * 0.5, 0.0)
	await pt.wait(0.4)
	pt.log_line("picture live %s" % await pt.shot_side("l10_float_live", at.origin, Vector3.INF, -at.basis.z, "", best, true))


func _state(c: TrafficCar) -> String:
	return "turn" if c._turn >= 0.0 else "spur%d" % c.spur if c.spur != 0 else "wreck%d" % c.wreck if c.wreck != 0 \
		else "nails" if c.nails != null and c.nails.wheel else "aside" if c._aside_t > 0.0 else "lane"


func _all_now(_k: int) -> void:
	var seen: Array[TrafficCar] = []
	for c in TrafficCar._all:
		if c.active and c.visible and not c._asleep and c.spur != TrafficCar.Spur.AWAY:
			_measure(c, "live " + _state(c))
			seen.append(c)
			if c.spur == TrafficCar.Spur.NONE and c.wreck == TrafficCar.Wreck.NONE and not c is Lorry \
					and (c.progress < float(c.first) - 0.5 or c.progress > float(c.last) + 0.5):
				strays[String(c.name)] = "%.0f of %d..%d %s" % [c.progress, c.first, c.last, _state(c)]
	for c in seen:
		if c.wreck == TrafficCar.Wreck.NONE and c.spur == TrafficCar.Spur.NONE and not c is Lorry:
			var i := int(c.route.nearest(c._pos.x, c._pos.z)["index"])
			if absf(float(i) - c.progress) > 6.0 and not strays.has("off " + c.name):
				strays["off " + c.name] = "at %d, counts %.0f of %d..%d %s way %d turn_at %.0f, %s" % [i, c.progress, c.first, c.last, _state(c), c.direction, c._turn_at,
					"nails way %d slot %.0f plan %d doing %d" % [c.nails.way, c.nails.slot, c.nails.plan, c.nails.doing] if c.nails != null else ""]
				pt.log_line("OFF %s %s" % [c.name, strays["off " + c.name]])
	for i in seen.size():
		for j in range(i + 1, seen.size()):
			var a := seen[i]
			var z := seen[j]
			if a._pos.distance_squared_to(z._pos) > 64.0:
				continue
			var g := JunctionJam.gap_of(JunctionJam.box_of(a), JunctionJam.box_of(z))
			var id := "%s+%s" % [a.name, z.name]
			if g < -0.15 and g < float(over.get(id, [0.0])[0]):
				over[id] = [g, "%.0f m from the player, %s %s %s speed %.1f / %s %s %s speed %.1f at sample %.0f, %.0f" % [a._pos.distance_to(pt.p1().global_position), a.name, a._kind(), _state(a), a.speed,
					z.name, z._kind(), _state(z), z.speed, a.progress, z.progress]]


## The drawn ground under a point: the ground itself or a ramp's concrete (never a prop), or the road's ribbon.
func _floor(space: PhysicsDirectSpaceState3D, p: Vector3) -> float:
	var y := -INF
	var no := skip.duplicate()
	for k in 8:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.0, p + Vector3.DOWN * 25.0, 1, no))
		if hit.is_empty():
			break
		var kind := PhysicsServer3D.shape_get_type(PhysicsServer3D.body_get_shape(hit["rid"], int(hit["shape"])))
		if kind == PhysicsServer3D.SHAPE_HEIGHTMAP or kind == PhysicsServer3D.SHAPE_CONCAVE_POLYGON:
			y = (hit["position"] as Vector3).y
			floor_name = String((hit["collider"] as Node).name)
			break
		no.append(hit["rid"])
	for r: Route in roads:
		if r.surface == "water":
			continue
		var n := r.nearest(p.x, p.z)
		var i := int(n["index"])
		if i < 0 or float(n["dist"]) > (Landscape.GRAVEL_HALF if r.surface == "gravel" else Landscape.ROAD_HALF):
			continue
		if absf(r.point(i).y - y) < 1.5 and r.point(i).y > y:
			y = r.point(i).y
			floor_name = r.name
	return y


func _measure(c: TrafficCar, what: String) -> void:
	var space := c.get_world_3d().direct_space_state
	var x := c.half_width - 0.13
	var gap := 0.0
	var ends: Array[float] = []
	var ax: Array = AXLES.get(c._kind(), [-1.2, 1.2])
	for z: float in ax:
		var sum := 0.0
		for s: float in [-1.0, 1.0]:
			var p := c.global_transform * Vector3(x * s, 0.0, z)
			var y := _floor(space, p)
			if y == -INF:
				return
			sum += y * 0.5
			if absf(p.y - y) > absf(gap):
				gap = p.y - y
		ends.append(sum)
	var ground := rad_to_deg(atan2(ends[0] - ends[1], float(ax[1]) - float(ax[0])))
	var mine := rad_to_deg(asin(clampf(-c.global_basis.z.y, -1.0, 1.0)))
	var tilt := absf(mine - ground)
	var score := maxf(absf(gap) / GAP, tilt / TILT)
	var old: Array = worst.get(what, [-1.0])
	if score > float(old[0]):
		names[what] = floor_name
		worst[what] = [score, "%s %s wheel %.2f m, pitch %.1f (ground %.1f), %s sample %.1f of %d..%d way %d dodge %.1f slope %.2f at %s" % [c.name, c._kind(), gap,
			mine, ground, c.route.name, c.progress, c.first, c.last, c.direction, c._dodge, c._slope, c._pos.snapped(Vector3.ONE * 0.1)], c.global_transform, c, absf(gap), tilt]
	else:
		old[4] = maxf(old[4], absf(gap))
		old[5] = maxf(old[5], tilt)


func _report() -> void:
	var keys := worst.keys()
	keys.sort_custom(func(a, b) -> bool: return worst[a][0] > worst[b][0])
	for k in keys.slice(0, 16):
		pt.log_line("worst %s: %s" % [k, worst[k][1]])
	var pairs := over.values()
	pairs.sort_custom(func(a, b) -> bool: return a[0] < b[0])
	for p in pairs.slice(0, 12):
		pt.log_line("overlap %.2f m: %s" % [p[0], p[1]])
