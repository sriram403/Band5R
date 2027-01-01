extends RefCounted
## The lane's bow (LevelLayout.HOME_BOW) with its side roads that jam: where the old part lies, how steep it is, from how
## far each side road is out of sight (the same question KnotEvents asks), the grass to go round on, nothing in the way,
## and a van over the whole of it. Pictures: each side road as the driver sees it, and from 60 m up.

const SITES := ["birch", "hill", "orchard", "ditch", "gate", "mill"]
const EYE := 2.6                  ## m over the road: the driver
const HALF := Vector3(1.12, 0.7, 2.4)     ## half the van, a little low

var pt: PlayTest
var b: LevelBuilder
var lane: Route
var tr: Traffic


func run(p: PlayTest) -> void:
	pt = p
	b = pt.boot.builder
	lane = b.network.road("home_lane")
	tr = b.traffic
	_shape()
	tr.set_physics_process(false)
	for e in tr.entries:
		(e["car"] as TrafficCar).set_active(false)
	await pt.wait(0.3)
	var van := pt.camper()
	van.freeze = true
	for k: String in SITES:
		await _sight(k)
	for k: String in SITES:
		_free(k)
		await _pictures(k)
	await _look("r1_all", Vector3(-290, 430, 1420), Vector3(-290, 0, 1120), 75.0)
	await _look("r1_neck", Vector3(-600, 90, 1200), Vector3(-540, 0, 1060), 75.0)
	await _look("r1_gate_fence", Vector3(-560, 60, 1040), Vector3(-540, 0, 930), 75.0)
	van.freeze = false
	await _drive()


func _shape() -> void:
	var old := Route.new(PackedVector2Array(b.HOME_LANE), false, func(_x: float, _z: float) -> float: return 0.0, NAN, NAN, 0)
	var off := 0.0
	for i in b.HOME_KEPT + 1:
		if i > Mountain.LEAVES and i < Mountain.JOINS:
			continue                     # the mountain lies in between since 2027-01-01 (m1_mountain)
		var n := i if i <= Mountain.LEAVES else i + Mountain.SHIFT
		off = maxf(off, Vector2(old.point(i).x - lane.point(n).x, old.point(i).z - lane.point(n).z).length())
	var s := Mountain.SHIFT
	var truck := lane.point(656 + s).distance_to(Vector3(old.point(656).x, lane.point(656 + s).y, old.point(656).z)) \
		+ lane.point(764 + s).distance_to(Vector3(old.point(764).x, lane.point(764 + s).y, old.point(764).z))
	pt.check(off < 0.25 and truck < 0.01, "the lane up to sample %d lies where it was (at most %.2f m off, at the truck's tracks %.3f)" % [b.HOME_KEPT, off, truck])
	var worst := [0.0, 0.0]
	var tight := [INF, INF]
	var step := 0.0
	for i in range(8, lane.point_count() - 9):
		var part := 0 if i <= b.HOME_KEPT + s else 1
		worst[part] = maxf(worst[part], absf(lane.point(i + 5).y - lane.point(i).y) / 10.0)
		var turn := absf(Vector2(lane.forward(i - 4).x, lane.forward(i - 4).z).angle_to(Vector2(lane.forward(i + 4).x, lane.forward(i + 4).z)))
		tight[part] = minf(tight[part], 16.0 / maxf(turn, 0.0001))
		step = maxf(step, absf(lane.point(i).distance_to(lane.point(i + 1)) - 2.0))
	pt.log_line("lane: %d samples, %.0f m; steepest %.1f %% before, %.1f %% on the bow; tightest bend %.0f m before, %.0f m on the bow; samples within %.2f m of 2 m" % [
		lane.point_count(), lane.point_count() * 2.0, worst[0] * 100.0, worst[1] * 100.0, tight[0], tight[1], step])
	pt.check(worst[1] <= worst[0], "the bow is no steeper than the lane before it")
	var last := -1
	for k: String in SITES:
		var i: int = b.TURNINGS[k][1]
		if last > 0 and k != "mill":
			pt.check(i - last >= 109, "%s: %d samples after the one before" % [k, i - last])
		last = i
		var f := lane.forward(i)
		var bend := 0.0
		for u in range(-20, 21, 4):
			bend = maxf(bend, rad_to_deg(Vector2(f.x, f.z).angle_to(Vector2(lane.forward(i + u).x, lane.forward(i + u).z))))
		if k != "mill":
			pt.check(absf(bend) < 6.0, "%s: the road is straight for 40 m each way (%.1f degrees)" % [k, bend])


## The question KnotEvents._place asks, with the van at every 10 m before it.
func _sight(k: String) -> void:
	var i: int = b.TURNINGS[k][1]
	var van := pt.camper()
	var yes := []
	var no := []
	for m in range(150, 401, 10):
		@warning_ignore("integer_division")
		var at := i - m / 2
		_van_at(at)
		await pt.physics_frames(2)
		var eyes: Array[Vector3] = [van.global_position + Vector3.UP * 1.8]
		var ok := true
		for x: float in [-30.0, -12.0, 0.0, 12.0, 30.0]:
			ok = ok and tr._hidden(lane.point(i + int(x / Route.SAMPLE_SPACING)), eyes, 120.0)
		(yes if ok else no).append(m)
	pt.log_line("SIGHT %s: hidden at %s; seen at %s m before" % [k, yes, no])
	if k != "mill":
		pt.check(yes.size() >= 4, "%s: out of sight often enough on the way there (%d of 26 places)" % [k, yes.size()])


func _van_at(i: int) -> void:
	var f := lane.forward(i)
	pt.camper().global_transform = Transform3D(Basis.looking_at(f, Vector3.UP), lane.point(i) - lane.right(i) * 1.7 + Vector3.UP * 0.6)


## Nothing solid on the lane, the track up to the ramp, or (three of them) the grass on the left; and how that grass lies.
func _free(k: String) -> void:
	var t: Turning = tr.turnings[k]
	var hit := {}
	for u in range(-26, 27, 1):
		_box(lane.point(t.i + u), lane.forward(t.i + u), hit, Vector3(3.4, 0.6, 1.0))
	for j in range(3, Turning.RAMP - 2):
		_box(t.track.point(j), t.track.forward(j), hit, Vector3(3.0, 0.6, 1.0))
	pt.check(hit.is_empty(), "%s: the lane and the side road are clear %s" % [k, hit.keys()])
	if not b.GO_ROUND.has(k):
		return
	hit.clear()
	var steep := 0.0
	for u in range(-24, 25, 1):
		var f := lane.forward(t.i + u)
		var r := lane.right(t.i + u)
		for w: float in [7.0, 10.0, 13.0]:
			var q := lane.point(t.i + u) - r * w
			q.y = Landscape.ground(q.x, q.z)
			_box(q, f, hit, Vector3(1.6, 0.6, 1.0))
			var out := q - r * 2.0
			var on := q + f * 2.0
			steep = maxf(steep, maxf(absf(Landscape.ground(out.x, out.z) - q.y), absf(Landscape.ground(on.x, on.z) - q.y)) / 2.0)
	pt.log_line("GRASS %s: steepest %.0f %%" % [k, steep * 100.0])
	pt.check(hit.is_empty() and steep < 0.35, "%s: 8 m of open grass on the left to go round (steepest %.0f %%) %s" % [k, steep * 100.0, hit.keys()])


func _box(at: Vector3, f: Vector3, hit: Dictionary, half: Vector3) -> void:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := BoxShape3D.new()
	s.size = half * 2.0
	q.shape = s
	q.collision_mask = 1 | b.VAN_BLOCK
	q.transform = Transform3D(Basis.looking_at(f, Vector3.UP), at + Vector3.UP * (half.y + 0.75))
	q.exclude = [pt.camper().get_rid()]
	for h in pt.camper().get_world_3d().direct_space_state.intersect_shape(q, 4):
		if not (h["collider"] is CharacterBody3D):
			hit[str((h["collider"] as Node).get_path()).right(60)] = true


func _pictures(k: String) -> void:
	var i: int = b.TURNINGS[k][1]
	_van_at(i - 60)
	await _look("r1_%s_road" % k, lane.point(i - 20) - lane.right(i - 20) * 1.7 + Vector3.UP * EYE, lane.point(i) + Vector3.UP * 1.2, 72.0)
	await _look("r1_%s_above" % k, lane.point(i) + Vector3.UP * 60.0 - lane.forward(i) * 42.0, lane.point(i) + lane.right(i) * 12.0, 75.0)


func _look(tag: String, from: Vector3, to: Vector3, fov: float) -> void:
	var cam := Camera3D.new()
	var was: Camera3D = pt.boot.viewports[0].get_camera_3d()
	pt.boot.viewports[0].add_child(cam)
	cam.global_position = from
	cam.look_at(to, Vector3.UP)
	cam.fov = fov
	cam.far = 3000.0
	cam.current = true
	await pt.wait(0.4)
	await pt.shot(tag)
	was.current = true
	cam.queue_free()


## The van set down every 60 m, let go for a moment: it stands on the road, level with it.
func _drive() -> void:
	var van := pt.camper()
	var worst := 0.0
	var turned := 0.0
	for i in range(b.HOME_KEPT + Mountain.SHIFT - 6, lane.point_count() - 40, 30):      # short of the boom
		_van_at(i)
		van.linear_velocity = lane.forward(i) * 9.0
		van.angular_velocity = Vector3.ZERO
		await pt.wait(0.9)
		var n := lane.nearest(van.global_position.x, van.global_position.z)
		worst = maxf(worst, absf(van.global_position.y - float(n["height"]) - 0.4))
		var lean := rad_to_deg(van.global_basis.y.angle_to(Vector3.UP))
		if lean > 14.0:
			pt.log_line("LEAN %.0f degrees at sample %d, %.1f m from the middle" % [lean, i, float(n["dist"])])
		turned = maxf(turned, lean)
	pt.log_line("van set rolling every 60 m: at most %.2f m off its height over the road, %.0f degrees tilted" % [worst, turned])
	pt.check(worst < 0.7 and turned < 14.0, "the van stays on the ground all along the bow")
	van.linear_velocity = Vector3.ZERO
