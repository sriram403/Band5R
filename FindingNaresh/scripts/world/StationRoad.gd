class_name StationRoad
extends Node

## The road past the town's station, for people on foot (the user, 2026-12-30, List 14 no. 32 and 33): cars fly by,
## a patient one stops and waves you over, and whoever looks only one way and walks out may be hit from the other side.
## It adds no cars: it picks from those Traffic brings (out of sight, AWAY_M off). One engine sound and one pair of
## lamps are carried to the car that gets here next, so each is heard and seen before it arrives.

## On since l14_crossing has run (2026-12-30): looked one way only = one comes, looked both ways = nobody. l14_crossing makes its own.
const ON := true
const R := 60.0                ## m along the lane either way from the station
const EDGE := Landscape.ROAD_HALF
const NEAR_ROAD := 9.0           ## m from the edge: here it counts where somebody looks
const LOOKED := 0.62             ## how far the eyes must turn along the road (cosine, about 52 degrees)
const REMEMBERS := 7.0           ## s a look counts
const WARN_S := 3.2              ## s before it is here: lamps full, the engine up
const WARN_M := 40.0             ## m, the least it must have been heard from
const HIT_REST := 70.0           ## s until it may happen again
const TOP := 26.0                ## m/s, the fastest it comes
const SLOWEST := 12.0
const HOLD_M := 42.0             ## m: this near it only rolls until he walks (from 90 m off it never got here in time)
const HOLDS := 4.0               ## m/s
const WAVE_FROM := 65.0          ## m
const WAVE_REST := 14.0          ## s between two that let you over
const WAVE_FOR := 9.0            ## s one waits for you

var traffic: Traffic
var lane: Route
var at := 0                      ## the station's sample on the lane
var coming: TrafficCar           ## from the side nobody looked to
var victim: PlayerRig
var polite: TrafficCar           ## stands, or slows down, to let somebody over
var hits := 0
var waved := 0
var heard_s := 0.0               ## s the coming one has been heard and lit: a test reads it
var warned := 0.0                ## the same, at the last hit
var _guest: PlayerRig
var _looks := {}                 ## player -> [s since a look along +lane, s since a look along -lane]
var _was := {}                   ## player -> m from the middle, last tick
var _to_road := {}               ## player -> m/s towards the road
var _cruise := 0.0
var _rest := 0.0
var _ask_t := 0.0
var _wave_rest := 4.0
var _wave_t := 0.0
var _said := false
var _hit_once := false
var _honked: TrafficCar
var _engine: AudioStreamPlayer3D
var _lamps: Node3D
var _next: TrafficCar


static func make(t: Traffic) -> StationRoad:
	var s := StationRoad.new()
	s.name = "StationRoad"
	s.traffic = t
	s.lane = (t.turnings["home"] as Turning).road
	s.at = int(s.lane.nearest(t.station.x, t.station.z)["index"])
	t.add_child(s)
	return s


func _ready() -> void:
	_engine = AudioStreamPlayer3D.new()
	var s := load("res://audio/engine_loop.wav") as AudioStreamWAV
	if s != null:
		s = s.duplicate() as AudioStreamWAV
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
		_engine.stream = s
	_engine.unit_size = 14.0
	_engine.max_distance = 170.0
	_engine.volume_db = -60.0
	add_child(_engine)
	_lamps = Node3D.new()
	for x in [-0.6, 0.6]:
		var m := Build.sphere(0.30, ToonMat.glow(Color(1.0, 0.96, 0.82), 0.55), Vector3(x, 0.74, 0), Vector3(1, 1, 0.3), "Beam")
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_lamps.add_child(m)
	_lamps.visible = false
	add_child(_lamps)


func _exit_tree() -> void:
	_let_go()


## Somebody walks about here: Traffic sends more cars, more of them fast.
func busy() -> bool:
	return not _was.is_empty()


func _physics_process(delta: float) -> void:
	_rest -= delta
	_wave_rest -= delta
	_ask_t -= delta
	_watch(delta)
	if coming != null:
		_come(delta)
	elif _rest <= 0.0:
		_pick()
	_let_over(delta)
	_heard(delta)


# --- who stands where, and where they look

func _watch(delta: float) -> void:
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		var g := p.global_position
		var here := p.seat == null and p.inside == null and Vector2(g.x - traffic.station.x, g.z - traffic.station.z).length() < R
		if not here:
			_was.erase(p)
			_looks.erase(p)
			_to_road.erase(p)
			continue
		var i := int(lane.nearest(g.x, g.z)["index"])
		if i < 0:
			continue
		var d := absf(_lat(g, i))
		var v := (float(_was.get(p, d)) - d) / maxf(delta, 0.001)
		_to_road[p] = lerpf(float(_to_road.get(p, 0.0)), v, minf(1.0, delta * 8.0))
		_was[p] = d
		var l: Array = _looks.get(p, [99.0, 99.0])
		l[0] += delta
		l[1] += delta
		if d < EDGE + NEAR_ROAD:
			var eye := -p.head.global_basis.z
			eye.y = 0.0
			var along := eye.normalized().dot(lane.forward(i))
			if along > LOOKED:
				l[0] = 0.0
			elif along < -LOOKED:
				l[1] = 0.0
		else:
			l = [99.0, 99.0]
		_looks[p] = l


## + is left of the lane's middle, like a car's lane_offset.
func _lat(p: Vector3, i: int) -> float:
	return (lane.point(i) - p).dot(lane.right(i))


func _saw(p: PlayerRig, side: int) -> bool:
	return float((_looks.get(p, [99.0, 99.0]) as Array)[0 if side > 0 else 1]) < REMEMBERS


## m from its nose to the player, along the road; its own way is forward.
func _gap(c: TrafficCar, p: Node3D) -> float:
	var i := int(lane.nearest(p.global_position.x, p.global_position.z)["index"])
	return (float(i) - c.progress) * float(c.direction) * Route.SAMPLE_SPACING - c.body_half


static func _free_car(c: TrafficCar) -> bool:
	return is_instance_valid(c) and c.active and c.visible and c.spur == TrafficCar.Spur.NONE and c.wreck == TrafficCar.Wreck.NONE \
		and c._turn < 0.0 and c.nails == null and c._over == 0 and c._pass.is_empty() and not c._backing


# --- 33: looked one way only

func _pick() -> void:
	if _ask_t > 0.0:
		return
	_ask_t = 0.25
	for p: PlayerRig in _was:
		if p.knocked_t > 0.0 or float(_was[p]) > EDGE + NEAR_ROAD or float(_was[p]) < EDGE:
			continue
		if _saw(p, 1) == _saw(p, -1):
			continue
		var side := -1 if _saw(p, 1) else 1      # the way nobody looked
		var best: TrafficCar
		var near := 330.0
		for e in traffic.entries:
			var c: TrafficCar = e["car"]
			if c.route != lane or c.direction != -side or c == polite or not _free_car(c) or c.body_half > 2.6:
				continue
			var g := _gap(c, p)
			if g > 55.0 and g < near and not c._lead is TrafficCar:
				near = g
				best = c
		if best == null:                         # one of the far ones, put on the road out of sight
			var i := int(lane.nearest(p.global_position.x, p.global_position.z)["index"])
			var van := get_tree().get_first_node_in_group("camper") as Camper
			var eyes := traffic._eyes(van)
			var c := traffic._spare(TrafficCar.Temper.FAST, lane, [[i, 0.0]], eyes)
			if c == null or c.body_half > 2.6 or not traffic._bring(c, lane, i, side, -side, eyes, Traffic.AWAY_M, true):
				_ask_t = 1.0
				continue
			if _gap(c, p) > 330.0:                 # no hidden place nearer was free: it drives on by itself, this one is tried again
				_ask_t = 4.0
				continue
			best = c
		coming = best
		victim = p
		heard_s = 0.0
		_cruise = best.cruise
		best.blind_to = p
		print("[station] P%d looked one way only: %s comes from the other side, %.0f m off" % [p.index + 1, best.name, _gap(best, p)])
		return


## It times itself to the one who walks out, as far as a car can.
func _come(delta: float) -> void:
	var c := coming
	var p := victim
	if not _free_car(c) or not is_instance_valid(p) or not _was.has(p) or p.knocked_t > 0.0:
		_let_go()
		return
	var g := _gap(c, p)
	var side := -c.direction
	if g < -6.0:                                 # past: a near miss
		_let_go()
		_rest = 12.0
		return
	if _saw(p, side):                            # seen in time: from here on it drives like any other
		_let_go()
		_rest = 6.0
		return
	var d: float = _was[p]
	var v: float = _to_road[p]
	var i := int(lane.nearest(p.global_position.x, p.global_position.z)["index"])
	var from := _lat(p.global_position, i)
	var way := absf(from - c.lane_offset * float(c.direction))   # m he still has to walk to its lane
	var want := 17.0
	var low := SLOWEST
	if v > 0.6 or d < EDGE:
		want = g / maxf(way / maxf(absf(v), 1.4), 0.25)
	elif g < 90.0:
		low = HOLDS if g < HOLD_M else SLOWEST       # near enough to be there when he steps out
		want = low
	# never upon somebody before it could be heard
	if g < WARN_M and heard_s < 1.8:
		want = minf(want, g / maxf(2.0 - heard_s, 0.2))
	want = clampf(want, low, TOP)
	c.cruise = want
	if not c._lead is TrafficCar and not c._lead is Camper:
		c.speed = move_toward(c.speed, minf(want, c._curve_top), (10.0 if want > c.speed else 6.0) * delta)
	if g < WARN_S * maxf(c.speed, 6.0):
		if heard_s == 0.0:
			c.blare(0.5)
		heard_s += delta


func _let_go() -> void:
	if is_instance_valid(coming):
		coming.blind_to = null
		if _cruise > 0.0:
			coming.cruise = _cruise
	coming = null
	victim = null


## TrafficCar: its nose is at the one it did not see. True: thrown aside into the snow, not along the road.
func hit(c: TrafficCar, p: PlayerRig) -> bool:
	if c != coming or p != victim:
		return false
	var i := int(lane.nearest(p.global_position.x, p.global_position.z)["index"])
	var lat := _lat(p.global_position, i)
	var out := -lane.right(i) * (1.0 if lat > 0.0 else -1.0)      # to the nearer edge
	var need := EDGE + 3.0 - absf(lat)
	hits += 1
	warned = heard_s
	print("[station] %s hits P%d at %.1f m/s, heard for %.1f s" % [c.name, p.index + 1, c.speed, heard_s])
	p.knock(out * clampf(need * 1.05, 4.0, 7.5) + c._heading * minf(c.speed * 0.25, 5.0) + Vector3.UP * 4.2, c)
	_let_go()
	_rest = HIT_REST
	_hit_once = true
	CarBubble.say(c, "Look BOTH ways, will you!", 4.5)
	_lands(p)
	return true


## Soft snow: it flies up round them, a heap slides off as they get up.
func _lands(p: PlayerRig) -> void:
	await get_tree().create_timer(0.25).timeout
	var t := 0.0
	while is_instance_valid(p) and not p.is_on_floor() and t < 2.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	if not is_instance_valid(p) or not is_inside_tree():
		return
	var was := PlayerRig.puff_tint
	PlayerRig.puff_tint = Color(0.97, 0.98, 1.0, 0.9)
	for o: Vector3 in [Vector3.ZERO, Vector3(0.6, 0.1, 0.3), Vector3(-0.5, 0.1, -0.5)]:
		PlayerRig._dust_puff(p.global_position + o, 14.0)
	PlayerRig.puff_tint = was
	Sfx.play3d("hit_soft", p.global_position, 3.0, 0.05, 0.6)
	while is_instance_valid(p) and p.knocked_t > 0.0:
		await get_tree().physics_frame
	if is_instance_valid(p):
		p.think("Maybe I should look left and right before I cross.", 3.5, "", func() -> bool: return p.seat == null)


# --- 32: a patient one stops and waves you over, the others don't

func _let_over(delta: float) -> void:
	if polite != null:
		_wave_t += delta
		var g := _gap(polite, _guest) if is_instance_valid(_guest) else -9.0
		var still: bool = is_instance_valid(_guest) and _was.has(_guest) and _guest.knocked_t <= 0.0
		if polite.speed < 0.6 and still and not _said:
			_said = true
			_wave_t = 0.0
			waved += 1
			CarBubble.say(polite, "Both ways this time, okay? Go on!" if _hit_once else "Go on, I'll wait!", 4.0)
			_hit_once = false
			polite.honk()
		var over: bool = _said and still and float(_was[_guest]) > EDGE + 0.8 and _crossed()
		if not _free_car(polite) or not still or g < -2.0 or over or _wave_t > WAVE_FOR:
			if over and _free_car(polite):
				CarBubble.say(polite, "There you go!", 2.5)
			polite = null
			_guest = null
			_wave_rest = WAVE_REST
		return
	for p: PlayerRig in _was:
		var d: float = _was[p]
		if d < EDGE - 0.5 or d > EDGE + 2.8 or p.knocked_t > 0.0:
			continue
		for e in traffic.entries:
			var c: TrafficCar = e["car"]
			if c.route != lane or c == coming or not _free_car(c):
				continue
			var g := _gap(c, p)
			if g < 0.0 or g > WAVE_FROM:
				continue
			if c.mind in [TrafficCar.Mind.PASSIVE, TrafficCar.Mind.CAREFUL]:
				if _wave_rest <= 0.0 and coming == null and g > 8.0 + c.speed * c.speed / 7.0:
					polite = c
					_guest = p
					_said = false
					_wave_t = 0.0
					_from = signf(_lat(p.global_position, int(lane.nearest(p.global_position.x, p.global_position.z)["index"])))
					return
			elif c != _honked and g < 28.0 and c.speed > 8.0:      # he sees you there and does not lift his foot
				_honked = c
				c.blare(0.7)


var _from := 0.0                 ## the side of the road the guest started from

func _crossed() -> bool:
	var g := _guest.global_position
	return signf(_lat(g, int(lane.nearest(g.x, g.z)["index"]))) != _from


## The most a car may drive now: the patient one stops short of whoever waits (TrafficCar asks).
func top(c: TrafficCar) -> float:
	if c != polite or not is_instance_valid(_guest):
		return INF
	return sqrt(maxf(0.0, 2.0 * 2.6 * (_gap(c, _guest) - 4.5)))


# --- the next one is heard and seen before it is here

func _heard(delta: float) -> void:
	var best: TrafficCar
	var soon := 6.0
	for p: PlayerRig in _was:
		for e in traffic.entries:
			var c: TrafficCar = e["car"]
			if c.route != lane or not c.visible or c.spur != TrafficCar.Spur.NONE or c.speed < 2.0:
				continue
			var g := _gap(c, p)
			if g > -14.0 and maxf(g, 0.0) / c.speed < soon:
				soon = maxf(g, 0.0) / c.speed
				best = c
	if coming != null and heard_s > 0.0:
		best = coming
	_next = best
	_lamps.visible = best != null
	if best == null:
		_engine.volume_db = move_toward(_engine.volume_db, -60.0, 60.0 * delta)
		if _engine.playing and _engine.volume_db < -55.0:
			_engine.stop()
		return
	_lamps.global_transform = best.global_transform.translated_local(Vector3(0, 0, -best.body_half - 0.06))
	_engine.global_position = best.global_position + Vector3.UP * 0.7
	if not _engine.playing and not Sfx.muted:
		_engine.play()
	_engine.pitch_scale = (0.6 if best.body_half > 2.6 else 0.85) + clampf(best.speed / 26.0, 0.0, 1.0) * 1.1
	_engine.volume_db = -80.0 if Sfx.muted else move_toward(_engine.volume_db, 2.0, 60.0 * delta)
