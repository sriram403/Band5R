class_name GroundGrip
extends Node3D

## What the van drives on, wheel by wheel (the user, 2026-12-24, list 6 no. 13:
## nothing stops you leaving the road, the ground itself makes it hard).
## - A road, its shoulder, a yard, a floor, sand: nothing here touches the van.
## - Dry grass: soft and bumpy, slower.
## - Snow lying on it: barely drivable (the user, list 8). The steering answers
##   late and washes out, full throttle spins the back wheels and the tail comes
##   round, the brakes slide. A light foot and counter-steer get you back.
## - Wet grass is mud. It packs onto each tyre with the metres and faster with
##   spinning wheels; the more of it, the less pull. Caked all round, the van
##   digs in and stays. Clean the tyres (E at each), or gas gently while the
##   other one pushes, and it crawls out. Mud wears off on the road.
## Camper.drive_forces calls tick() after it has set engine_force and brake.
## The tyres are clean after loading a save, and a changed wheel comes on clean.

const EDGE := Vector2(5.5, 8.0)       ## m from the road's middle: hard until the first, all grass from the second
const LOOK_EVERY := 6                 ## ticks between looks at what the wheels stand on
const YARD_R := 60.0                  ## a kept place up to this size is a yard: hard ground
const SPOT_R := 25.0                  ## m round a place of the game: never mud
const SAND := 80.0                    ## m inland that count as beach
const CELL := 60.0                    ## m: how finely it is remembered where it rained
const DRIES := 240.0                  ## s until the grass there is dry again

const LOAD := 5270.0                  ## N on one wheel
const PULL_DRY := 1.0                 ## what the driven tyres hold, in parts of their load
const PULL_SNOW := 0.30
const SNOW_SPIN := 0.40               ## part of that lost by wheels spinning on snow
const CLIMB := 0.46                   ## sine of the steepest snowy bank it still crawls up with the foot down
const SNOW_DRAG := 20.0               ## N per (m/s)^2: the snow piles up before the wheels
const SNOW_LATE := 0.45               ## s the van's nose is behind the steering wheel
const SNOW_SWAY := 2200.0             ## Nm: spinning back wheels wander left and right
const PULL_WET := 0.62                ## ... with clean tyres
const PULL_CAKED := 0.10
const PER_M := 0.022                 ## mud a metre with a light foot
const PER_M_SPIN := 0.022             ## ... more with the wheels spinning
const SPIN_ON_SPOT := 0.16            ## mud a second, spinning without getting anywhere
const WEAR_M := 85.0                  ## m of road that take a caked tyre clean
const CAKED := 0.92                   ## mean of the four: it digs in
const CLEAN_ENOUGH := 0.30            ## mean of the four: it can crawl out
const SINK := 0.075                   ## m
const CLEAN_S := 2.0                  ## s of E for a caked tyre
const PUSH_N := 1300.0                ## one person's shoulder
const PUSH_WALK := Vector2(3.2, 4.2)    ## m/s: from here a pusher no longer keeps up .. gives nothing. A bump start needs 2.8
const PUSH_FREE_S := 4.0              ## s of pushing with gentle gas until it rolls out of its holes
const MARKS := 360
const LUMPS := 84

const MUD_COL := Color(0.27, 0.225, 0.18)
const SNOW_COL := Color(0.90, 0.92, 0.95)

var c: Camper
var mud: Array[float] = [0.0, 0.0, 0.0, 0.0]      ## 0 clean .. 1 caked, per wheel
var soft: Array[float] = [0.0, 0.0, 0.0, 0.0]     ## 0 hard ground .. 1 grass, per wheel
var wetness := 0.0                    ## how wet the grass is here
var snow := 0.0                       ## how much lying snow counts here
var spin := 0.0                       ## 0 .. 1 how much the back wheels spin
var bogged := false
var sink := 0.0                       ## m the wheels are in the ground
var bogs := 0                         ## times it dug in (tests read it)

var _may_mud := false
var _tick := 0
var _clock := 0.0
var _rained := {}                     ## Vector2i cell -> [clock, how wet]
var _spots: PackedVector2Array = []
var _was := Vector3.INF
var _touched := false                 ## some wheel's grip is ours just now
var _spot_t := 0.0
var _free_t := 0.0
var _snd := 0.0
var _late := 0.0                      ## the steering as the front wheels feel it on snow
var _inlet: Node
var _areas: Array[Area3D] = []
var _coats: Array[MultiMesh] = []
var _skins: Array[MeshInstance3D] = []
var _mark_at: Array[Vector3] = [Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF]
var _coat_shown: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _lump_xf: Array[Transform3D] = []
var _spray: Array[CPUParticles3D] = []
var _clean_t: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _marks: MultiMesh
var _mark_n := 0
var _mark_run := 0.0


func setup(van: Camper) -> void:
	c = van
	name = "GroundGrip"
	var mat := ToonMat.make(MUD_COL, 0.0, 1.0)
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 7
	ball.rings = 4
	ball.material = mat
	var rng := RandomNumberGenerator.new()
	rng.seed = 613
	for k in LUMPS:
		# round the tread, every third one on a side wall
		var a := TAU * fmod(k * 0.618034, 1.0)
		var wall := k % 3 == 2
		var r := rng.randf_range(0.31, 0.41) if wall else 0.435
		var x := (0.165 if k % 2 == 0 else -0.165) if wall else rng.randf_range(-0.12, 0.12)
		var size := Vector3(0.05, 0.17, 0.22) if wall else Vector3(0.23, 0.085, 0.24)
		var turn := Basis(Vector3.RIGHT, a)
		_lump_xf.append(Transform3D(turn * Basis.from_scale(size * rng.randf_range(0.8, 1.25)), turn * Vector3(x, r, 0)))
	for i in 4:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = ball
		mm.instance_count = LUMPS
		mm.visible_instance_count = 0
		var coat := MultiMeshInstance3D.new()
		coat.name = "Mud"
		coat.multimesh = mm
		coat.custom_aabb = AABB(Vector3(-0.4, -0.6, -0.6), Vector3(0.8, 1.2, 1.2))
		c._wheel_meshes[i].add_child(coat)
		var skin := Build.node(SpareWheel.tyre_mesh(false), mat, Transform3D(Basis.from_scale(Vector3(1.03, 1.012, 1.012)), Vector3.ZERO), "MudSkin")
		skin.visible = false
		c._wheel_meshes[i].add_child(skin)
		_skins.append(skin)
		_coats.append(mm)
		var at: Vector3 = c._wheel_anchor[i] - Vector3(0, Camper.WHEEL_REST, 0)
		var area := Build.interact_area(Vector3(0.40, 0.95, 0.95), at, "Clean the tyre", func(_p): pass, "TyreMud%d" % i)
		area.set_meta("prompt_fn", func(p) -> String: return "Hold: clean the tyre" if p.seat == null and can_clean(i) else "")
		area.set_meta("blocked_fn", func(p) -> String: return "Muddy tyre" if p.seat == null and not can_clean(i) else "")
		area.set_meta("progress_fn", func(_p) -> float: return 1.0 - mud[i])
		area.set_meta("hold_fn", func(_p, dt: float): clean(i, dt))
		area.collision_layer = 0
		add_child(area)
		_areas.append(area)
		_spray.append(_make_spray(at))
	_marks = MultiMesh.new()
	_marks.transform_format = MultiMesh.TRANSFORM_3D
	_marks.use_colors = true
	var flat := PlaneMesh.new()
	flat.size = Vector2(0.27, 1.0)
	var fm := StandardMaterial3D.new()
	fm.vertex_color_use_as_albedo = true
	fm.vertex_color_is_srgb = true
	fm.roughness = 1.0
	flat.material = fm
	_marks.mesh = flat
	_marks.instance_count = MARKS
	_marks.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.name = "WheelMarks"
	mi.multimesh = _marks
	mi.top_level = true
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-4000, -300, -4000), Vector3(8000, 900, 8000))
	add_child(mi)


func _make_spray(at: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Clods"
	p.position = at
	p.emitting = false
	p.amount = 18
	p.lifetime = 0.8
	p.local_coords = false
	p.spread = 24.0
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.16
	var clod := SphereMesh.new()
	clod.radius = 0.05
	clod.height = 0.08
	clod.radial_segments = 6
	clod.rings = 3
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	clod.material = m
	p.mesh = clod
	p.color = MUD_COL
	add_child(p)
	return p


# --- cleaning ---------------------------------------------------------------------

func can_clean(i: int) -> bool:
	return mud[i] > 0.0 and c.linear_velocity.length() < 0.6 and spin < 0.05


func clean(i: int, dt: float) -> void:
	if not can_clean(i):
		return
	var before := mud[i]
	mud[i] = maxf(0.0, mud[i] - dt / CLEAN_S)
	if mud[i] < 0.03:
		mud[i] = 0.0
	_clean_t[i] = 0.15
	if int(before * 4.0) != int(mud[i] * 4.0) or mud[i] == 0.0:
		Sfx.play3d("squelch", _areas[i].global_position, -8.0, 0.15)


## Everything clean and level (a repair, a teleport, a load).
func reset() -> void:
	mud.fill(0.0)
	_unbog()
	sink = 0.0


func _unbog() -> void:
	bogged = false
	_free_t = 0.0
	_spot_t = 0.0


func mean() -> float:
	return (mud[0] + mud[1] + mud[2] + mud[3]) * 0.25


# --- each physics tick --------------------------------------------------------------

func tick(delta: float, throttle_in: float, brake_in: float) -> void:
	_clock += delta
	var at := c.global_position
	if _was.is_finite() and _was.distance_to(at) > 3.0:
		reset()                     # put somewhere else, not driven
	_was = at
	_tick += 1
	if _tick % LOOK_EVERY == 1:
		_look()
	# a wheel just changed comes on clean
	if c.tyre_flat and String(c.tyre.hub) != "flat":
		mud[c.flat_index()] = 0.0
	var on := (soft[0] + soft[1] + soft[2] + soft[3]) * 0.25
	var v := c.linear_velocity
	var flat_v := Vector3(v.x, 0, v.z)
	var speed := flat_v.length()
	var want := absf(c.engine_force)
	var way := -signf(c.engine_force)        # + forwards
	spin = 0.0
	_steer_late(delta, on)
	if on > 0.0:
		_drive(delta, on, flat_v, speed, want, way, brake_in)
	elif bogged:
		_unbog()
	if on <= 0.0 and not c.engine_on:
		_pushes(delta, on, false, way)       # a dead van on a road or in a yard: pushed, it rolls (bump start)
	if on <= 0.0 and _touched:
		_touched = false
		c._apply_grip()                      # back on hard ground: the van's own grip
	_soil(delta, speed)
	if not bogged and sink > 0.0:
		sink = maxf(0.0, sink - speed * delta * 0.03)
	for i in 4:
		var rest := Camper.WHEEL_REST - sink
		rest -= c.flat_sink(i)
		if absf(c._wheels[i].wheel_rest_length - rest) > 0.0005:
			c._wheels[i].wheel_rest_length = rest
	_show(delta, speed, way)


## On snow the front wheels bite late. Back on the road they catch up quickly, without a jerk.
func _steer_late(delta: float, on: float) -> void:
	var icy := on * snow * (1.0 - wetness) if on > 0.0 else 0.0
	if icy > 0.0:
		_late = lerpf(_late, c.steering, 1.0 - exp(-delta / maxf(SNOW_LATE * icy, 0.001)))
	else:
		_late = move_toward(_late, c.steering, 3.0 * delta) if absf(_late - c.steering) > 0.06 else c.steering
	if _late != c.steering:
		c.steering = _late


func _drive(delta: float, on: float, flat_v: Vector3, speed: float, want: float, way: float, brake_in: float) -> void:
	var back := (mud[2] + mud[3]) * 0.5
	var all := mean()
	var climb := 0.0
	# what the back tyres can put down
	var pull := lerpf(PULL_DRY, PULL_SNOW, snow)
	pull = lerpf(pull, lerpf(PULL_WET, PULL_CAKED, clampf(back, 0.0, 1.0)), wetness)
	pull = lerpf(1.6, pull, (soft[2] + soft[3]) * 0.5)
	var most := pull * LOAD * 2.0
	if want > most:
		spin = clampf((want - most) / want * 1.5, 0.0, 1.0)
		want = most * (1.0 - lerpf(0.25, SNOW_SPIN, snow * (1.0 - wetness)) * spin)     # a spinning tyre holds less than a rolling one
		# up a snowy bank the tyres dig down to the earth: slow, but the van never slides back with the foot down
		# (the user, 2026-12-24: "whenever I'm trying to go front, it's going backwards")
		if want > 300.0 and not Plant.on("snow_slides_back"):
			climb = clampf(-c.global_basis.z.y * way, 0.0, CLIMB) * snow * (1.0 - wetness)
			want += climb * LOAD * 2.0 * 1.15
	if bogged:
		spin = 1.0 if want > 300.0 else 0.0
		want = 0.0
	c.engine_force = -want * way
	# rolling through it
	var drag := (150.0 + 150.0 * speed) * (1.0 - 0.5 * snow)
	drag += SNOW_DRAG * speed * speed * snow * (1.0 - wetness)
	drag += wetness * (250.0 + 1500.0 * all * all) + 700.0 * sink / SINK
	drag += wetness * 9000.0 * clampf((all - CAKED + 0.05) / 0.05, 0.0, 1.0)
	if speed > 0.02:
		c.apply_central_force(-flat_v / speed * drag * on * minf(1.0, speed / 0.6))
	# the tail wanders while the back wheels spin: slow swings that come with the metres, none standing
	if spin > 0.0 and snow > 0.0:
		var sway := sin(c.odometer * 0.21) + 0.6 * sin(c.odometer * 0.083 + 1.3)
		c.apply_torque(Vector3.UP * sway * SNOW_SWAY * spin * on * snow * (1.0 - wetness) * minf(speed / 3.0, 1.0))
	# bumps
	var rough := on * minf(speed / 6.0, 1.0) * 1100.0
	if rough > 20.0:
		for i in 4:
			if soft[i] > 0.0 and c._wheels[i].is_in_contact():
				var p := c._wheels[i].global_position
				c.apply_force(Vector3.UP * rough * sin(p.x * 1.7 + i) * sin(p.z * 2.1), p - c.global_position)
	# the brakes: long on snow and mud. The handbrake holds a standing van as ever.
	if brake_in > 0.01 and not c.parking_brake:
		c.brake *= lerpf(1.0, lerpf(0.16, 0.28, wetness), on * maxf(snow, wetness * 0.8))
	# sideways grip. Standing, the tyres sit in their own prints and hold.
	var stands := speed < 0.5 and spin == 0.0
	for i in 4:
		if soft[i] <= 0.0 or (c.tyre_flat and i == c.flat_index()):
			continue
		var own := (3.1 if i < 2 else 3.6) * lerpf(1.0, Camper.WET_GRIP, c.wet)
		var g := 1.5 if i < 2 else 1.4
		var icy := (0.36 if i < 2 else lerpf(0.27, 0.10, spin)) * lerpf(1.0, 0.7, brake_in)
		var muddy := 0.85 if i < 2 else lerpf(0.75, 0.42, maxf(spin, mud[i]))
		g = lerpf(lerpf(g, icy, snow), muddy, wetness)
		if climb > 0.0:              # the tyres must hold what they pull, or they slip all the same
			g = lerpf(g, maxf(g, climb * (1.5 if i < 2 else 3.4) + 0.3), smoothstep(0.09, 0.16, climb))      # on the flat it slides as ever
		if stands or bogged:
			g = 1.8
		c._wheels[i].wheel_friction_slip = lerpf(own, g, soft[i])
	_touched = true
	_pushes(delta, on, want > 0.0 or spin > 0.0, way)
	# digging in
	if bogged:
		c.brake = maxf(c.brake, Camper.HANDBRAKE_FORCE)
		sink = move_toward(sink, SINK, (0.05 if spin > 0.0 else 0.015) * delta)
		if all < CLEAN_ENOUGH:
			_unbog()
		return
	if not _may_mud or wetness < 0.3 or on < 0.7:
		_spot_t = 0.0
		return
	_spot_t = _spot_t + delta if spin > 0.2 and speed < 0.5 and all > 0.6 else 0.0
	# mean() asked again: a push may just have freed it
	if (mean() >= CAKED and speed < 0.8) or _spot_t > 1.0:
		bogged = true
		bogs += 1
		_free_t = 0.0
		Sfx.play3d("squelch", c.global_position, 0.0)


## Mud onto the tyres off the road, and off them again on it.
func _soil(delta: float, speed: float) -> void:
	var run := speed * delta if speed > 0.4 else 0.0     # a standing van trembles
	var chased := c.attack != null and c.attack.interested()
	for i in 4:
		if soft[i] > 0.0 and wetness > 0.0 and _may_mud and c._wheels[i].is_in_contact():
			var add := run * (PER_M + PER_M_SPIN * spin) + SPIN_ON_SPOT * spin * maxf(0.0, 1.0 - speed) * delta
			var top := 0.7 if chased else 1.0        # never stuck with a creature after you
			if mud[i] < top:
				mud[i] = minf(top, mud[i] + add * soft[i] * wetness)
		elif soft[i] <= 0.0 and mud[i] > 0.0:
			mud[i] = maxf(0.0, mud[i] - run / WEAR_M)


## Someone on foot leaning on the nose or the tail of the van: on soft ground, and anywhere while the engine is off.
func _pushes(delta: float, on: float, gas: bool, way: float) -> void:
	var n := 0
	var total := 0.0
	if not c.freeze and (on > 0.3 or not c.engine_on) and not (Plant.on("push_soft_only") and on <= 0.3):
		for q in get_tree().get_nodes_in_group("player"):
			var p := q as PlayerRig
			if p == null or p.seat != null or p.held != null or p.dev == null:
				continue
			var at := c.to_local(p.global_position)
			if absf(at.x) > 1.15 or absf(at.z) < 2.2 or absf(at.z) > (4.1 if on > 0.3 else 3.5):      # on hard ground only touching it: no nudge for whoever walks up
				continue
			var to := -signf(at.z)               # local z the push goes
			var lean := -c.global_basis.z * -to
			if p.dev.move().y > 0.5 and (-p.global_basis.z).dot(lean) > 0.6:
				n += 1
				total += -to                     # + forwards
	if n == 0 or total == 0.0:
		_free_t = maxf(0.0, _free_t - delta)
		return
	if not bogged:
		c.sleeping = false
		var along := -c.global_basis.z.dot(c.linear_velocity) * signf(total)
		c.apply_central_force(-c.global_basis.z * total * PUSH_N * (1.0 - smoothstep(PUSH_WALK.x, PUSH_WALK.y, along)))
		return
	if gas and way == signf(total) or n >= 2:
		_free_t += delta * n
		if _free_t >= PUSH_FREE_S:
			_unbog()
			for i in 4:
				mud[i] = minf(mud[i], 0.35)
			Sfx.play3d("gurgle", c.global_position, -4.0)


# --- what the wheels stand on ------------------------------------------------------

func _look() -> void:
	var here := Vector2(c.global_position.x, c.global_position.z)
	# gyms are measured flat floors: as they were
	var world := not Landscape.height_fn.is_valid() and Landscape.grid_n > 0
	if not world or c.tyre_flat and c.wheel_off:
		soft.fill(0.0)
		return
	var any := false
	for i in 4:
		soft[i] = 0.0
		var w := c._wheels[i]
		if w.is_in_contact():
			var body := w.get_contact_body()
			if body != null and String(body.name) == "Terrain":
				soft[i] = softness(w.global_position)
		elif c.freeze or not _was.is_finite():
			soft[i] = softness(w.global_position)
		any = any or soft[i] > 0.0
	# where the van gets rained on the grass stays wet for a while
	var cell := Vector2i((here / CELL).floor())
	if c.wet > 0.2:
		_rained[cell] = [_clock, c.wet]
	if not any:
		return
	var left := c.wet
	if _rained.has(cell):
		var r: Array = _rained[cell]
		left = maxf(left, float(r[1]) * (1.0 - (_clock - float(r[0])) / DRIES))
	wetness = smoothstep(0.2, 0.7, left)
	var sky := get_tree().get_first_node_in_group("weather") as Weather
	snow = smoothstep(0.05, 0.3, sky.snow_cover) if sky != null else 0.0
	_may_mud = wetness > 0.0 and mud_can(here)


## 0 on roads, yards and sand .. 1 on open grass.
static func softness(p: Vector3) -> float:
	var s := smoothstep(EDGE.x, EDGE.y, Landscape.road_distance(p.x, p.z))
	if s <= 0.0:
		return 0.0
	var q := Vector2(p.x, p.z)
	for pad: Dictionary in Landscape.pads:
		var at: Vector3 = pad["pos"]
		var r := float(pad["radius"])
		s = minf(s, smoothstep(r, r + 4.0, q.distance_to(Vector2(at.x, at.z))))
	for drive: Dictionary in Landscape.driveways:
		s = minf(s, smoothstep(4.0, 6.0, q.distance_to(Geometry2D.get_closest_point_to_segment(q, drive["a"], drive["b"]))))
	for cl: Array in LevelBuilder.CLEARINGS:
		if float(cl[1]) <= YARD_R:
			s = minf(s, smoothstep(float(cl[1]) - 6.0, float(cl[1]), q.distance_to(cl[0])))
	if s > 0.0 and Landscape.coast_inland(p.x, p.z) < SAND:
		return 0.0
	return s


## Not at the places the game itself takes the van to.
func mud_can(q: Vector2) -> bool:
	for cl: Array in LevelBuilder.CLEARINGS:
		if q.distance_to(cl[0]) < float(cl[1]):
			return false
	if _spots.is_empty():
		var b = get_tree().current_scene.get("builder")
		if b != null:
			for k in b.poi:
				if b.poi[k] is Vector3:
					_spots.append(Vector2(b.poi[k].x, b.poi[k].z))
	for s in _spots:
		if q.distance_squared_to(s) < SPOT_R * SPOT_R:
			return false
	return true


# --- what you see and hear ----------------------------------------------------------

func _show(delta: float, speed: float, way: float) -> void:
	# spinning wheels turn faster than the ground goes by
	if spin > 0.0:
		for i: int in [2, 3]:
			c._spins[i] = wrapf(c._spins[i] + way * spin * 16.0 * delta, 0.0, TAU)
	# the filler hangs over the back left wheel: with empty hands you look past it at a muddy tyre
	if _inlet == null:
		_inlet = c._body_root.get_node("FuelInlet")
	if bool(_inlet.get_meta("see_through", false)) != (mud[2] > 0.0):
		_inlet.set_meta("see_through", mud[2] > 0.0)
	for i in 4:
		_areas[i].collision_layer = 4 if mud[i] > 0.0 and not (c.tyre_flat and i == c.flat_index()) else 0
		if absf(mud[i] - _coat_shown[i]) > 0.015 or (mud[i] == 0.0 and _coat_shown[i] > 0.0):
			_coat(i)
		_clean_t[i] = maxf(0.0, _clean_t[i] - delta)
		var sp := _spray[i]
		var falls := _clean_t[i] > 0.0
		var flies := i > 1 and soft[i] > 0.0 and (spin > 0.15 or speed > 4.0) and maxf(snow, wetness) > 0.3
		if falls and not sp.emitting:
			sp.direction = Vector3(signf(sp.position.x) * 0.5, -0.4, 0)
			sp.initial_velocity_min = 0.3
			sp.initial_velocity_max = 1.0
			sp.color = MUD_COL
		elif flies and not falls:
			sp.direction = Vector3(0, 0.55, way if way != 0.0 else 1.0)
			sp.initial_velocity_min = 2.0
			sp.initial_velocity_max = 3.0 + 4.0 * spin
			sp.color = MUD_COL if wetness > 0.3 else SNOW_COL
		if sp.emitting != (falls or flies):
			sp.emitting = falls or flies
	_snd -= delta
	if _snd <= 0.0 and spin > 0.25 and wetness > 0.3:
		_snd = 0.55
		Sfx.play3d("squelch", _areas[2].global_position, -7.0, 0.2)
	# the marks it leaves: ruts in the grass, dirt on the road
	_mark_run += speed * delta
	if _mark_run > 0.8:
		_mark_run = 0.0
		for i: int in [2, 3]:
			_mark(i)


func _coat(i: int) -> void:
	_coat_shown[i] = mud[i]
	var n := 0
	for k in LUMPS:
		var grown := clampf((mud[i] - 0.65 * k / LUMPS) / 0.35, 0.0, 1.0)
		if grown <= 0.02:
			break
		_coats[i].set_instance_transform(k, _lump_xf[k].scaled_local(Vector3.ONE * (0.35 + 0.65 * grown)))
		n += 1
	_coats[i].visible_instance_count = n
	_skins[i].visible = mud[i] > 0.12


func _mark(i: int) -> void:
	var w := c._wheels[i]
	if not w.is_in_contact():
		_mark_at[i] = Vector3.INF
		return
	var at := w.get_contact_point()
	var was := _mark_at[i]
	_mark_at[i] = at
	if not was.is_finite() or was.distance_to(at) > 2.5 or was.distance_to(at) < 0.1:
		return
	var col := MUD_COL
	var wide := 1.0
	if soft[i] > 0.5:
		if wetness > 0.3:
			col = MUD_COL.darkened(0.25)
		elif snow > 0.3:
			col = Color(0.42, 0.43, 0.41)
		else:
			return
	elif mud[i] > 0.05:
		wide = 0.35 + 0.65 * mud[i]
	else:
		return
	var up := w.get_contact_normal()
	# one strip from where this wheel was to where it is; they overlap: never in one plane
	var along := at - was
	var long := along.length() * (wide if wide < 1.0 else 1.0) + 0.12
	along = (along - up * along.dot(up)).normalized()
	var mid := (at + was) * 0.5
	mid += up * (c._road_raise(mid) + 0.015 + 0.0015 * (_mark_n % 4))
	_marks.set_instance_transform(_mark_n, Transform3D(Basis(along.cross(up) * wide, up, -along * long), mid))
	_marks.set_instance_color(_mark_n, col)
	_mark_n = (_mark_n + 1) % MARKS
	_marks.visible_instance_count = maxi(_marks.visible_instance_count, _mark_n)
