extends RefCounted
## Does any traffic car stand off the ground? The four tyres' lowest points against what is drawn under
## them: the ground (a ray) or the road's ribbon (no collision of its own, 5 cm over the line).

const MOST := 0.12
const AXLES := {"hatch": [-1.2, 1.15], "estate": [-1.45, 1.4], "pickup": [-1.45, 1.4], "van": [-1.45, 1.25],
	"truck": [-2.1, 1.9], "tanker": [-2.1, 1.9], "tractor": [-0.8, 1.7]}
var pt: PlayTest
var skip: Array[RID] = []
var roads: Array = []
var verge := {}                  ## stretch -> [places over the limit, places]
var worst := {}                  ## car/state -> [gap up, gap down, text, transform]


func run(p: PlayTest) -> void:
	pt = p
	var b = pt.boot.builder
	var tr: Traffic = b.traffic
	roads = b.network.by_name.values()
	for c in TrafficCar._all:
		skip.append(c.get_rid())
	for n in pt.get_tree().get_nodes_in_group("player") + pt.get_tree().get_nodes_in_group("camper"):
		skip.append((n as CollisionObject3D).get_rid())
	var lane: Route = (tr.turnings["home"] as Turning).road
	var mid := int(lane.point_count() * 0.5)
	await _stand(lane, mid)
	# 1. as they drive, by themselves
	await _watch("drive", 14.0)
	# 2. everybody near turns round in the road
	tr.flow = false
	for c in TrafficCar._all:
		if c.active and c.visible and c.spur == TrafficCar.Spur.NONE and c.wreck == TrafficCar.Wreck.NONE and c._turn < 0.0 and c.nails == null:
			c._start_turn()
	await _watch("turn", 9.0)
	# 3. put by hand all along each road: in the lane, on the edge, on the verge, square across
	await pt.get_tree().physics_frame
	var car: TrafficCar
	for want in ["truck", "hatch"]:
		for c in TrafficCar._all:
			if c.active and c._kind() == want and c.nails == null and c.route == lane and not c is Lorry:
				car = c
		if car == null:
			continue
		car.set_physics_process(false)
		car.sync_to_physics = false     # else its place reads back as it was a tick ago
		car.spur = TrafficCar.Spur.NONE
		car._turn = -1.0
		car._show(true)
		var was := [car.route, car.first, car.last, car.progress]
		for nm in ["home_lane", "valley_road", "ridge_track"]:
			var r: Route = b.network.by_name.get(nm)
			if r == null:
				continue
			car.route = r
			car.first = 12
			car.last = r.point_count() - 12
			car.wreck = TrafficCar.Wreck.STAND
			for i in range(14, r.point_count() - 14, 5):
				for q in [[2.4, 0.0, "lane"], [-2.4, 0.0, "wrong lane"], [4.2, 0.1, "edge"], [6.0, 0.2, "verge"], [0.0, 1.4, "across"]]:
					car.progress = float(i)
					car._load_frame(car.progress)
					car._wp = car._fp + car._fl * float(q[0])
					car._wh = car._ff.rotated(Vector3.UP, float(q[1]))
					car._position_on_road()
					_measure(car, "put %s %s" % [nm, q[2]])
		car.wreck = TrafficCar.Wreck.NONE
		car.route = was[0]
		car.first = was[1]
		car.last = was[2]
		car.progress = was[3]
		# 4. the side roads, in and out
		for k in tr.turnings:
			var t: Turning = tr.turnings[k]
			for into in [true, false]:
				car._at = t
				car.spur = TrafficCar.Spur.LEAVING
				car._line = t.line(1, into)
				var s := car.body_half
				while s < float(car._line.size()) * Turning.STEP - car.body_half:
					car._line_s = s
					car._position_on_road()
					_measure(car, "put side road %s" % k)
					s += 1.5
		car.spur = TrafficCar.Spur.NONE
	for c in TrafficCar._all:
		if c.active and c._kind() == "truck" and not c is Lorry and not c.is_physics_processing():
			car = c
	await _from_afar(car, lane, mid)
	# what was found
	var keys := worst.keys()
	keys.sort_custom(func(x, y) -> bool: return worst[x][0] > worst[y][0])
	for k in keys:
		pt.log_line("float %-34s up %.2f  sunk %.2f  %s" % [k, worst[k][0], worst[k][1], worst[k][2]])
	if not keys.is_empty():
		var w: Array = worst[keys[0]]
		var at: Transform3D = w[3]
		var show: TrafficCar = w[4]
		show.set_physics_process(false)
		show.sync_to_physics = false
		show._show(true)
		show.global_transform = at
		show.reset_physics_interpolation()
		await pt.place_player(pt.p1(), at.origin + at.basis.x * 9.0 + Vector3.UP * 0.5, 0.0)
		await pt.wait(0.4)
		pt.log_line("picture: %s %s" % [keys[0], await pt.shot_side("l7_float", at.origin, Vector3.INF, -at.basis.z, "", String(keys[0]), true)])
	pt.log_line("verge places over the limit, of all: %s" % verge)
	for g in ["drive", "turn", "put"]:
		var top := 0.0
		var who := "none"
		for k: String in keys:
			if k.begins_with(g) and worst[k][0] > top:
				top = worst[k][0]
				who = k
		pt.check(top <= MOST, "%s: no tyre more than %.2f m off the ground (most %.2f, %s)" % [g, MOST, top, who])


## From 230 m off, as through the binoculars: a body without its front wheels hangs in the air.
func _from_afar(c: TrafficCar, r: Route, i: int) -> void:
	var gone := []
	for o in TrafficCar._all:
		for w in o._wheels:
			var e := (w as MeshInstance3D).visibility_range_end
			if e > 0.0 and not "%s to %.0f m" % [o._kind(), e] in gone:
				gone.append("%s to %.0f m" % [o._kind(), e])
	var ranges := []
	for m in c.get_children():
		if m is MeshInstance3D:
			ranges.append("%s %.0f" % [m.name, m.visibility_range_end])
	pt.log_line("afar: %s, drawn up to (0 = always): %s" % [c.name, ranges])
	c.route = r
	c.wreck = TrafficCar.Wreck.STAND
	c.progress = float(i)
	c._load_frame(c.progress)
	c._wp = c._fp + c._fl * 2.4
	c._wh = c._ff
	c._position_on_road()
	# from up in the air: the trees have no crowns a ray would find
	var from := c.global_position + c.global_basis.x * 190.0 + Vector3.UP * 130.0
	if from != Vector3.INF:
		c.reset_physics_interpolation()
		await _picture(c, from, "l7_float_afar")
		var was := []
		for w in c._wheels:
			was.append((w as MeshInstance3D).visibility_range_end)
			(w as MeshInstance3D).visibility_range_end = 0.0
		await _picture(c, from, "l7_float_afar_fixed")
		for k in was.size():
			(c._wheels[k] as MeshInstance3D).visibility_range_end = was[k]
	c.wreck = TrafficCar.Wreck.NONE
	pt.log_line("afar: seen from %s, car at %s" % [from, c.global_position])
	pt.check(gone.is_empty(), "far off a car keeps its front wheels as long as its body is drawn %s" % [gone])


func _picture(c: TrafficCar, from: Vector3, tag: String) -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(1280, 720)
	sv.world_3d = c.get_world_3d()
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var cam := Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.fov = 2.2
	sv.add_child(cam)
	pt.add_child(sv)
	cam.look_at_from_position(from, c.global_position + Vector3.UP * 1.0)
	cam.current = true
	for k in 4:
		await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png(ProjectSettings.globalize_path(pt.shots_dir + "/test_%s.png" % tag))
	sv.queue_free()


func _stand(r: Route, i: int) -> void:
	await pt.place_player(pt.p1(), r.point(i) + r.right(i) * 9.0 + Vector3.UP * 1.0, 0.0)
	await pt.wait(0.6)


func _watch(what: String, secs: float) -> void:
	for k in int(secs / 0.25):
		await pt.wait(0.25)
		await pt.get_tree().physics_frame
		for c in TrafficCar._all:
			if c.active and c.visible:
				_measure(c, what)


func _measure(c: TrafficCar, what: String) -> void:
	var space := c.get_world_3d().direct_space_state
	var x := c.half_width - 0.13
	var up := -INF
	var low := INF
	var txt := ""
	for z: float in AXLES.get(c._kind(), [-1.2, 1.2]):
		for s: float in [-1.0, 1.0]:
			var p := c.global_transform * Vector3(x * s, 0.0, z)
			var y := -INF
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.2, p + Vector3.DOWN * 8.0, 1, skip))
			if not hit.is_empty():
				y = (hit["position"] as Vector3).y
			for r: Route in roads:
				if r.surface == "water":
					continue
				var n := r.nearest(p.x, p.z)
				var i := int(n["index"])
				if i < 0 or float(n["dist"]) > 6.0:
					continue
				var along := (p - r.point(i)).dot(r.forward(i)) / Route.SAMPLE_SPACING
				var ry := lerpf(r.point(i).y, r.point(i + (1 if along > 0.0 else -1)).y, minf(absf(along), 1.0))
				var half := Landscape.GRAVEL_HALF if r.surface == "gravel" else Landscape.ROAD_HALF
				if float(n["dist"]) < half + Landscape.SHOULDER:
					ry += 0.05 if float(n["dist"]) < half else 0.025
					if ry < p.y + 1.2:
						y = maxf(y, ry)
			if y == -INF:
				continue
			if p.y - y > up:
				up = p.y - y
				txt = "drawn %.2f off, %s wheel %.1f %.1f at %s, on %s" % [c.get_global_transform_interpolated().origin.y - c.global_position.y, c.name, x * s, z, p.snapped(Vector3.ONE * 0.1), hit.get("collider")]
			low = minf(low, p.y - y)
	if up == -INF:
		return
	if what.ends_with("verge"):
		var n: Array = verge.get(what, [0, 0])
		verge[what] = [int(n[0]) + (1 if up > MOST else 0), int(n[1]) + 1]
		if up > MOST:
			var ax := -c.global_basis.z * c.body_half * 0.6
			var sd := c.global_basis.x * (c.half_width - 0.08)
			var o := c.global_position
			txt += "; twist %.2f" % ((c._surface(o + ax - sd) + c._surface(o - ax + sd) - c._surface(o + ax + sd) - c._surface(o - ax - sd)) * 0.25)
	var state := "turn" if c._turn >= 0.0 else "spur%d" % c.spur if c.spur != 0 else "wreck%d" % c.wreck if c.wreck != 0 else "lane"
	var key := what if what.begins_with("put") else "%s %s %s" % [what, state, c.name]
	txt += "; %s %s way %d sample %.0f (%d..%d) dodge %.1f back %s nails %s far %s asleep %s" % [c._kind(), c.route.name, c.direction, c.progress,
		c.first, c.last, c._dodge, c._backing, c.nails != null, c._far, c._asleep]
	var old: Array = worst.get(key, [-INF, 0.0, "", Transform3D.IDENTITY, c])
	var sunk := maxf(float(old[1]), -low)
	worst[key] = [up, sunk, txt, c.global_transform, c] if up > float(old[0]) else [old[0], sunk, old[2], old[3], old[4]]
