class_name HitStop
extends RefCounted
## The players' van scratched or hit somebody's car (the user, List 14, points 42 and 43): he pulls over onto the verge,
## gets out, walks to the scratch, looks at it, looks at you. Arrogant and pushy ones fetch a rubber mallet from the
## boot, walk to the van, one huge swing: a small dent that stays, the horn squeaks, he nods, walks back, drives off.
## Get 25 m away before that and he shakes his fist, shouts and leaves. The others only want a sorry: the horn, E at
## him, or waiting settles it. One at a time; everybody else, and whoever is part of a jam, only scolds from his seat.
## `TrafficCar.scold` holds it; `drive` has the car while it returns true. Not sent to a guest's PC: he sees the car
## stand on the verge, and hears nothing of it.

enum At { HIT, PULL, OUT, LOOK, STARE, ASK, BOOT, TO_VAN, SWING, NOD, FIST, BACK, LEAVE }

const M := TrafficCar.Mind
const LEAST := 0.35               ## m/s closing: less is no scratch
const GONE := 25.0                ## m: the van has got away
const VERGE_AIR := 0.35           ## m between the asphalt and his car
const HURRY := 1.45               ## times RoadPerson's pace
const PATIENCE := 14.0            ## s the calm one waits for his sorry
const LONGEST := 75.0             ## s, then he has had enough whatever happens
const REST := 40.0                ## s in which the same car does not stop again
const WIND_UP := 1.15             ## s
const LINES := {
	M.PASSIVE: {"see": "Oh. That's a scratch.", "ask": "A sorry would be nice!", "ok": "Thank you! It's fine, really.", "wait": "No? Well, drive carefully.", "gone": "Hey! Not even a sorry?"},
	M.CAREFUL: {"see": "Oh no. Oh no, look at that.", "ask": "Could you at least say sorry?", "ok": "Thank you. Now I feel better.", "wait": "OK. I'll just go then.", "gone": "Wait! You hit my car!"},
	M.CARELESS: {"see": "huh. was that there before?", "ask": "so, do i get a sorry?", "ok": "nice. all good then", "wait": "whatever. bye", "gone": "um, you hit me? hello?"},
	M.ARROGANT: {"see": "Look at this. Look at it.", "ask": "Wait right there.", "sorry": "Sorry doesn't fix my paint.", "ok": "Now we're even.", "wait": "Forget it. You're not worth it.", "gone": "Come back here, you coward!"},
	M.AGGRESSIVE: {"see": "YOU SCRATCHED MY CAR!", "ask": "DON'T YOU MOVE!", "sorry": "SORRY? I'LL SHOW YOU SORRY!", "ok": "NOW WE'RE EVEN!", "wait": "AH, FORGET IT!", "gone": "COME BACK HERE! I'LL FIND YOU!"},
}

## Off until dev/tests/l14_hit.gd has been seen to pass; off, drivers only scold, as before.
static var on := false
static var now: HitStop           ## the one that is out there

var car: TrafficCar
var van: Camper
var at := At.HIT
var wheel := false                 ## it says where the car stands
var person: RoadPerson
var spot := Vector3.ZERO           ## the scratch, in the car's frame
var spots := Vector3.ZERO          ## where he stands to look at it
var swings := 0                    ## (tests)
var seen: Array[int] = []          ## the steps so far (tests)
var settled := ""                  ## "sorry", "horn", "wait", "gone", "mallet" (tests)
var _t := 0.0
var _all_t := 0.0
var _from := Vector3.ZERO          ## where the van was when it hit
var _driven := 0.0
var _backed := 0.0
var _stood := 0.0
var _side := 0.0
var _stop := false
var _path: Array[Vector3] = []
var _plan_t := 0.0
var _heard := -1
var _sorry := false
var _replied := false
var _boot: Node3D
var _door: MeshInstance3D
var _door_t := 0.0
var _mallet: Node3D
var _r := Vector3.INF              ## how he holds his arms now; INF: RoadPerson does it
var _l := Vector3.INF
var _bow := 0.0


## The van touched `c` at `p` (world), closing at `closing`. True: he gets out about it.
static func begin(c: TrafficCar, van_: Camper, p: Vector3, closing: float) -> bool:
	if not on or closing < LEAST:
		return false
	if c.scold != null:
		return true
	var ms := Time.get_ticks_msec()
	if now != null and is_instance_valid(now.car) and now.car.scold == now:
		return false
	if not c.active or c._far or c.spur != TrafficCar.Spur.NONE or c._turn >= 0.0 or c.nails != null or c is NailTruck or Spite.flees(c) \
			or (c is JunctionJam.Car and ((c as JunctionJam.Car).knot or (c as JunctionJam.Car).jam.on)) \
			or (c.traffic != null and c.traffic._jam_near(int(c.progress), 25)) \
			or ms < int(c.get_meta("scolded", -1)):
		return false
	var h := HitStop.new()
	h.car = c
	h.van = van_
	h._from = van_.global_position
	var d := p - c._pos
	var f := c._heading
	var x := d.dot(Vector3(-f.z, 0, f.x))
	var z := -d.dot(f)
	var end := absf(z) > c.body_half - 0.35 and absf(x) < c.half_width - 0.05
	if end:
		h.spot = Vector3(x, 0.62, signf(z) * (c.body_half + 0.01))
		h.spots = h.spot + Vector3(0, 0, signf(z) * 0.75)
	else:
		h.spot = Vector3((1.0 if x >= 0.0 else -1.0) * (c.half_width + 0.01), 0.72, clampf(z, -c.body_half + 0.3, c.body_half - 0.3))
		h.spots = h.spot + Vector3(signf(h.spot.x) * 0.75, 0, 0)
	h._scratch(end)
	h._heard = van_.attack.last_honk_ms if van_.attack != null else -1
	c.scold = h
	now = h
	print("[hit] %s (mind %d) stops for the van's scratch, closing %.1f m/s" % [c.name, c.mind, closing])
	return true


func angry() -> bool:
	return car.mind >= M.ARROGANT


## Three thin bare lines where it touched.
func _scratch(end: bool) -> void:
	if car._dents == null:
		car._dents = Node3D.new()
		car._dents.name = "Dents"
		car.add_child(car._dents)
	if car._dents.get_child_count() > 14:
		return
	var bare := ToonMat.make(Color(0.72, 0.74, 0.77) if car._paint.get_luminance() < 0.5 else Color(0.16, 0.16, 0.18), 0.0, 0.3)
	var n := Node3D.new()
	n.name = "VanScratch"
	n.position = spot
	if not end:
		n.rotation.y = PI * 0.5 * signf(spot.x)
	elif spot.z < 0.0:
		n.rotation.y = PI
	for k in 3:
		n.add_child(Build.box(Vector3(0.52 - k * 0.11, 0.014, 0.012), bare, Vector3(k * 0.05, 0.05 - k * 0.045, 0.0), Vector3(0, 0, 6.0 + k * 3.0), "Scratch"))
	car._dents.add_child(n)


## On the verge: nobody on the road has to mind his car.
func aside() -> bool:
	return wheel and at > At.PULL and at < At.LEAVE and absf(car._lat) > Landscape.ROAD_HALF + car.half_width - 0.2


func _say(key: String) -> void:
	var words: String = LINES[car.mind].get(key, "")
	if words == "":
		return
	if person != null:
		CarBubble.hush(car)
		var b := CarBubble.of(person)
		if b != null:
			b.mind = car.mind
		CarBubble.say(person, words, 3.5, Vector3(0, 1.5, 0), 2).mind = car.mind
	else:
		CarBubble.say(car, words, 3.5)


func _go(to: At) -> void:
	at = to
	_t = 0.0
	seen.append(to)
	print("[hit] %s: %s" % [car.name, At.keys()[to]])


func _van_gap() -> float:
	return van.global_position.distance_to(car._pos) if is_instance_valid(van) else 999.0


func _got_away() -> bool:
	return _van_gap() > GONE and (not is_instance_valid(van) or van.global_position.distance_to(_from) > 10.0)


## One tick; false: the car is not his to move (it still slides, or it is over).
func drive(delta: float) -> bool:
	if not car.active or car.spur != TrafficCar.Spur.NONE:
		end()
		return false
	if car.wreck == TrafficCar.Wreck.SLIDE:
		return false
	_t += delta
	_all_t += delta
	if car.wreck != TrafficCar.Wreck.NONE or not wheel:      # it lies still after the slide, or was only touched
		if not wheel and car.wreck == TrafficCar.Wreck.NONE and _t < 0.5:
			return false
		if car.wreck == TrafficCar.Wreck.NONE:
			car._wp = car._pos
			car._wh = car._heading
		_take()
	car.slowing = false
	car.waiting = true
	car._blink = 3
	if person != null:
		_live(delta)
	_swing_door(delta)
	match at:
		At.HIT:
			_go(At.PULL)
		At.PULL:
			_pull(delta)
		At.LEAVE:
			_leave(delta)
		_:
			car.speed = 0.0
			_act(delta)
	return car.scold == self


func _take() -> void:
	car.wreck = TrafficCar.Wreck.NONE
	car._dead = false
	car._pass = {}
	car._over = 0
	car._drop_mood()
	wheel = true
	car._find_place()
	car._load_frame(car.progress)
	car._lat = (car._wp - car._fp).dot(car._fl)
	car._err = atan2(car._wh.dot(car._fl), car._wh.dot(car._ff))


## Rolls towards `side` (m left of the road's middle) like the wreck that rejoins. True: there, and straight.
func _roll(side: float, top: float, delta: float) -> bool:
	if car._looked:
		_stop = car._blocked(2.2)
	_stood = _stood + delta if _stop else 0.0
	var back := _stop and _stood > 0.8 and _backed < 4.0 and car._clear_behind()
	car.waiting = _stop
	car.speed = move_toward(car.speed, 1.1 if back else 0.0 if _stop else top, (6.0 if _stop and not back else 1.8) * delta)
	if back:
		_backed += car.speed * delta
		car._wp -= car._wh * car.speed * delta
		_take()
		return false
	var turn_to := clampf((side - car._lat) * 0.3, -0.6, 0.6)
	car._err = move_toward(car._err, turn_to, car.speed * delta / 4.0)
	car._lat += car.speed * sin(car._err) * delta
	car.progress = clampf(car.progress + float(car.direction) * car.speed * cos(car._err) * delta / Route.SAMPLE_SPACING, float(car.first), float(car.last))
	_driven += car.speed * delta
	car._load_frame(car.progress)
	car._wp = car._fp + car._fl * car._lat
	car._wh = car._ff * cos(car._err) + car._fl * sin(car._err)
	return absf(side - car._lat) < 0.2 and absf(car._err) < 0.08


func _pull(delta: float) -> void:
	if _side == 0.0:
		_side = Landscape.ROAD_HALF + car.half_width + VERGE_AIR
		_say("see")
		car.honk()
	if car._looked and car._lat > car.lane_offset + 0.6 and _solid_ahead():      # a post, a tree: no further off the road
		_side = maxf(car.lane_offset, car._lat)
	var there := _roll(_side, 3.4, delta)
	if (there and _driven > 1.0) or _t > 14.0 or _driven > 45.0:
		car.speed = 0.0
		_go(At.OUT)


func _solid_ahead() -> bool:
	return not car._hits(car._probe_pose(3.0), Vector3(1.8, 0.9, 3.0), true).is_empty()


func _leave(delta: float) -> void:
	if _t < 1.0 or (_t < 9.0 and car.speed < 0.1 and _somebody_comes()):
		car.speed = 0.0
		return
	if _roll(car.lane_offset, minf(car.cruise, 6.0), delta) or _t > 40.0:
		end()


## Anything on the road that would reach his place in the next moments.
func _somebody_comes() -> bool:
	for c in TrafficCar._all:
		if c != car and c.active and not c.off_road() and c.speed > 1.0:
			var d := car._pos - c._pos
			if absf(d.y) < 4.0 and d.length() < 12.0 + c.speed * 3.0 and d.dot(c._heading) > 0.0 and c._heading.dot(car._ff) > 0.3:
				return true
	return is_instance_valid(van) and van.linear_velocity.length() > 2.0 and _van_gap() < 22.0 and (car._pos - van.global_position).dot(van.linear_velocity) > 0.0


# --- on foot -------------------------------------------------------------------------

func _spot_at(local: Vector3) -> Vector3:
	return car._pos + car._wh * -local.z + Vector3(-car._wh.z, 0.0, car._wh.x) * local.x


func _act(delta: float) -> void:
	var gone := _got_away()
	if person != null and gone and at in [At.LOOK, At.STARE, At.ASK, At.BOOT, At.TO_VAN]:
		settled = "gone"
		_say("gone")
		_drop_path()
		_go(At.FIST)
	if at not in [At.BACK, At.FIST, At.OUT] and _all_t > LONGEST:
		settled = "wait"
		_say("wait")
		_go(At.BACK)
		_walk(_spot_at(Vector3(car.half_width + 0.6, 0, 0.1)))
	match at:
		At.OUT:
			if person == null and _t > 0.7:
				_get_out()
			elif person != null and _here():
				_go(At.LOOK)
				_walk(_spot_at(spots))
		At.LOOK:                          # at the scratch: bends down to it
			if not _here():
				_t = 0.0
				return
			person.gaze = _spot_at(spot)
			_bow = -0.55
			_arms(Vector3(0.9, 0, 0.1) if _t > 0.6 else Vector3.INF, Vector3.INF)
			if _t > 2.2:
				_bow = 0.0
				_go(At.STARE)
		At.STARE:                         # and at you
			person.gaze = _you()
			_arms(Vector3(0.35, 0, 0.75), Vector3(0.35, 0, -0.75))
			if _t > 1.6:
				_say("ask")
				_arms(Vector3.INF, Vector3.INF)
				_go(At.BOOT if angry() else At.ASK)
				if angry():
					_walk(_spot_at(Vector3(0, 0, car.body_half + 0.65)))
		At.ASK:
			person.gaze = _you()
			_arms(Vector3(0.75, 0, 0.35), Vector3(0.75, 0, -0.35))
			var horn := _honked()
			if _sorry or horn or _t > PATIENCE:
				settled = "sorry" if _sorry else "horn" if horn else "wait"
				_say("wait" if settled == "wait" else "ok")
				_go(At.NOD)
		At.BOOT:
			if not _here():
				_t = 0.0
				return
			person.gaze = car._pos
			if _boot == null and _t > 0.4:
				_open_boot()
			_bow = -0.5
			_arms(Vector3(1.2, 0, 0), Vector3(1.2, 0, 0))
			if _t > 1.7:
				_take_mallet()
				_bow = 0.0
				_arms(Vector3.INF, Vector3.INF)
				_go(At.TO_VAN)
				_plan_t = 0.0
		At.TO_VAN:
			_plan_t -= delta
			var goal := _beside_van(0.98)
			if _plan_t <= 0.0:
				_plan_t = 0.4
				if _flat(goal - person.global_position) > 0.18:
					_walk(goal)
			if _flat(goal - person.global_position) < 0.25 and van.linear_velocity.length() < 0.6:
				_drop_path()
				_go(At.SWING)
			elif _t > 30.0:
				settled = "wait"
				_say("wait")
				_go(At.BACK)
				_walk(_spot_at(Vector3(car.half_width + 0.6, 0, 0.1)))
		At.SWING:
			person.gaze = _beside_van(0.0)
			if _flat(_beside_van(0.98) - person.global_position) > 0.7:      # it rolled away under his swing
				_arms(Vector3.INF, Vector3.INF)
				_go(At.TO_VAN)
				return
			if _t < WIND_UP:
				_arms(Vector3(2.85, 0, -0.12), Vector3(2.75, 0, 0.35))
				_bow = 0.15
			else:
				_arms(Vector3(0.38, 0, -0.12), Vector3(0.42, 0, 0.35))
				_bow = -0.25
				if _t > WIND_UP + 0.13:
					_strike()
					_go(At.NOD)
		At.NOD:
			person.gaze = _you() if not angry() or _t > 0.9 else _beside_van(0.0)
			if angry() and _t < 0.9:
				return
			_arms(Vector3.INF, Vector3.INF)
			_bow = -0.35 * maxf(0.0, sin((_t - 0.9) * 7.0)) if _t < 2.6 else 0.0
			if _t > 2.8:
				_go(At.BACK)
				_walk(_spot_at(Vector3(car.half_width + 0.6, 0, 0.1)))
		At.FIST:
			person.gaze = van.global_position if is_instance_valid(van) else _you()
			if angry():
				_arms(Vector3(2.5 + 0.35 * sin(_t * 15.0), 0, 0.15), Vector3(0.3, 0, -0.5))
			else:
				_arms(Vector3(1.0, 0, 0.5), Vector3(1.0, 0, -0.5))
			if _t > 3.2:
				_arms(Vector3.INF, Vector3.INF)
				_go(At.BACK)
				_walk(_spot_at(Vector3(car.half_width + 0.6, 0, 0.1)))
		At.BACK:
			_bow = 0.0
			if _here() or _t > 40.0:
				_get_in()
				_go(At.LEAVE)


func _flat(d: Vector3) -> float:
	return Vector2(d.x, d.z).length()


func _here() -> bool:
	return _path.is_empty() and person.there()


func _drop_path() -> void:
	_path.clear()
	person.goal = Vector3.INF


func _arms(r: Vector3, l: Vector3) -> void:
	_r = r
	_l = l


## The nearest player's eyes.
func _you() -> Vector3:
	var best := INF
	var out := van.global_position if is_instance_valid(van) else car._pos
	for p: PlayerRig in car.get_tree().get_nodes_in_group("player"):
		var d := p.global_position.distance_to(person.global_position)
		if d < best:
			best = d
			out = p.global_position
	return out


func _honked() -> bool:
	return is_instance_valid(van) and van.attack != null and van.attack.last_honk_ms > _heard


func _on_sorry(_p: Variant = null) -> void:
	_sorry = true
	if angry() and not _replied and at < At.SWING:
		_replied = true
		_say("sorry")


## m from the van's side nearest to him, at the height of its waist.
func _beside_van(out: float) -> Vector3:
	var l := van.to_local(person.global_position)
	return van.to_global(Vector3((1.0 if l.x >= 0.0 else -1.0) * (1.188 + out), 1.0, clampf(l.z, -2.0, 2.0)))


func _get_out() -> void:
	person = RoadPerson.make(car.look)
	person.curious = false
	car.get_parent().add_child(person)
	person.global_position = _spot_at(Vector3(car.half_width - 0.2, 0, 0.1))
	person.global_position.y = car._surface(person.global_position)
	person.rotation.y = atan2(-car._wh.z, car._wh.x)
	person.reset_physics_interpolation()
	person.goal = _spot_at(Vector3(car.half_width + 0.62, 0, 0.1))
	person.add_child(Build.interact_area(Vector3(0.9, 1.9, 0.9), Vector3(0, 0.95, 0), "Say sorry", _on_sorry, "Sorry"))
	_door_t = 2.2
	Sfx.play3d("door_open", car._pos, -4.0)
	if _door == null:
		_door = Build.box(Vector3(0.05, 0.62, 0.95), ToonMat.make(car._paint), Vector3.ZERO, Vector3.ZERO, "OpenDoor")
		car.add_child(_door)


func _get_in() -> void:
	Sfx.play3d("door_close", car._pos, -2.0)
	_door_t = 0.8
	person.queue_free()
	person = null
	_mallet = null
	if _boot != null:
		_boot.queue_free()
		_boot = null
		Sfx.play3d("hit_metal", _spot_at(Vector3(0, 0, car.body_half)), -6.0)
	_stood = 0.0
	_backed = 0.0


func _swing_door(delta: float) -> void:
	if _door == null:
		return
	_door_t -= delta
	_door.visible = _door_t > 0.0
	var turn := Basis(Vector3.UP, smoothstep(0.0, 0.5, _door_t) * deg_to_rad(62.0))
	_door.transform = Transform3D(turn, Vector3(car.half_width + 0.01, 0.70, -0.55) + turn * Vector3(0, 0, 0.475))


func _open_boot() -> void:
	_boot = Node3D.new()
	_boot.name = "OpenBoot"
	_boot.position = Vector3(0, 1.12, car.body_half - 0.55)
	_boot.rotation.x = deg_to_rad(-48.0)
	_boot.add_child(Build.box(Vector3(car.half_width * 1.6, 0.05, 0.75), ToonMat.make(car._paint), Vector3(0, 0, 0.375), Vector3.ZERO, "Lid"))
	car.add_child(_boot)
	Sfx.play3d("latch", _spot_at(Vector3(0, 0, car.body_half)), 0.0)


## Red: the one thing to look at.
func _take_mallet() -> void:
	_mallet = Node3D.new()
	_mallet.name = "Mallet"
	_mallet.position = Vector3(0, -0.58, 0)
	_mallet.add_child(Build.cyl(0.024, 0.74, ToonMat.make(Color(0.86, 0.86, 0.87)), Vector3(0, 0, -0.27), Vector3(90, 0, 0), 8, "Handle"))
	_mallet.add_child(Build.cyl(0.105, 0.34, ToonMat.make(Color(0.80, 0.07, 0.08)), Vector3(0, 0, -0.62), Vector3.ZERO, 14, "Rubber"))
	person._arm_r.add_child(_mallet)
	Sfx.play3d("pickup", person.global_position, 0.0)


func _strike() -> void:
	swings += 1
	settled = "mallet"
	var hit := _beside_van(0.0)
	var damage := van.get_node_or_null("VanDamage")
	if damage != null:
		damage.call("mallet", van.to_local(hit))
	if not van.freeze:
		var push := hit - person.global_position
		push.y = 0.0
		van.sleeping = false
		van.apply_impulse(push.normalized() * van.mass * 0.3, Vector3.UP * 0.8)
	# the horn gives a squeak, also with an empty battery
	var n := NoiseLoop.new()
	n.kind = NoiseLoop.Kind.HORN
	n.pitch = 2.3
	n.volume_db = -3.0
	n.position = Vector3(0, 0.9, -3.0)
	van.add_child(n)
	n.target = 1.0
	var tree := van.get_tree()
	tree.create_timer(0.24).timeout.connect(func() -> void:
		if is_instance_valid(n):
			n.target = 0.0)
	tree.create_timer(1.2).timeout.connect(func() -> void:
		if is_instance_valid(n):
			n.queue_free())
	_say("ok")


## His body, each tick: walks its path, or stands and holds the pose.
func _live(delta: float) -> void:
	if not is_instance_valid(person):
		person = null
		return
	if person.there() and not _path.is_empty():
		person.goal = _path.pop_front()
	var rolling := is_instance_valid(van) and van.linear_velocity.length() > 2.0
	if rolling and _flat(van.global_position - person.global_position) < 4.6:      # out of its way first
		var keep := person.goal
		person.goal = Vector3.INF
		person.tick(delta, car._surface)
		person.goal = keep
	elif not person.there():
		person.tick(delta * (HURRY if at != At.LOOK or angry() else 1.0), car._surface)
		_hold_mallet(delta)
		_stop_traffic(delta)
	else:
		_stand(delta)
	_stop_traffic(delta)


func _hold_mallet(delta: float) -> void:
	if _mallet != null:
		person._arm_r.rotation = person._arm_r.rotation.lerp(Vector3(0.25, 0, 0.08), minf(1.0, 14.0 * delta))


func _stand(delta: float) -> void:
	person.global_position.y = car._surface(person.global_position)
	if person.gaze.is_finite():
		var to := person.gaze - person.global_position
		if _flat(to) > 0.15:
			person.rotation.y = lerp_angle(person.rotation.y, atan2(-to.x, -to.z), minf(1.0, 7.0 * delta))
	var k := minf(1.0, 8.0 * delta)
	var fast := minf(1.0, (24.0 if at == At.SWING and _t >= WIND_UP else 6.0) * delta)
	person._leg_l.rotation.x = lerpf(person._leg_l.rotation.x, 0.0, k)
	person._leg_r.rotation.x = lerpf(person._leg_r.rotation.x, 0.0, k)
	person._arm_r.rotation = person._arm_r.rotation.lerp(_r if _r.is_finite() else Vector3(0.1, 0, 0.06), fast)
	person._arm_l.rotation = person._arm_l.rotation.lerp(_l if _l.is_finite() else Vector3(0, 0, -0.06), fast)
	person._head.rotation = person._head.rotation.lerp(Vector3(_bow, 0, 0), minf(1.0, 12.0 * delta))


## Whoever drives up to him on the road brakes for him.
func _stop_traffic(delta: float) -> void:
	for c in TrafficCar._all:
		if c == car or not c.active or c._far or c.speed <= 0.0:
			continue
		var d := person.global_position - c._pos
		var on := d.dot(c._heading) - c.body_half
		if on > 0.0 and on < 2.5 + c.speed * c.speed / 11.0 and absf(d.dot(Vector3(-c._heading.z, 0, c._heading.x))) < c.half_width + 0.45 and absf(d.y) < 3.0:
			c.speed = move_toward(c.speed, 0.0, TrafficCar.HARD_BRAKE * delta)
			c._touch_t = maxf(c._touch_t, 0.4)


# --- the way on foot: round his car and the van, never through them --------------------

func _boxes() -> Array:
	var out := [[car._pos, car._wh, car.half_width, car.body_half]]
	if is_instance_valid(van):
		var f := -van.global_basis.z
		f.y = 0.0
		f = f.normalized()
		out.append([van.global_position + f * TrafficCar.VAN_MID, f, 1.12, TrafficCar.VAN_HALF])
	return out


static func _crosses(a: Vector3, b: Vector3, box: Array, air: float) -> bool:
	var f: Vector3 = box[1]
	var r := Vector3(-f.z, 0, f.x)
	var p := Vector2((a - box[0]).dot(r), (a - box[0]).dot(f))
	var q := Vector2((b - box[0]).dot(r), (b - box[0]).dot(f)) - p
	var lo := 0.0
	var hi := 1.0
	for k in 2:
		var h: float = float(box[2 + k]) + air
		if absf(q[k]) < 0.0001:
			if absf(p[k]) >= h:
				return false
			continue
		var u := (-h - p[k]) / q[k]
		var v := (h - p[k]) / q[k]
		lo = maxf(lo, minf(u, v))
		hi = minf(hi, maxf(u, v))
	return lo < hi


## Shortest way over the corners of both.
func _walk(to: Vector3) -> void:
	var boxes := _boxes()
	var pts: Array[Vector3] = [person.global_position, to]
	for b: Array in boxes:
		var f: Vector3 = b[1]
		var r := Vector3(-f.z, 0, f.x)
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				pts.append(b[0] + r * sx * (float(b[2]) + 0.62) + f * sz * (float(b[3]) + 0.62))
	var cost: Array[float] = []
	var prev: Array[int] = []
	var done: Array[bool] = []
	for i in pts.size():
		cost.append(0.0 if i == 0 else INF)
		prev.append(-1)
		done.append(false)
	for n in pts.size():
		var best := -1
		for i in pts.size():
			if not done[i] and cost[i] < INF and (best < 0 or cost[i] < cost[best]):
				best = i
		if best < 0 or best == 1:
			break
		done[best] = true
		for i in pts.size():
			if done[i] or boxes.any(func(b: Array) -> bool: return _crosses(pts[best], pts[i], b, 0.45)):
				continue
			var c := cost[best] + _flat(pts[i] - pts[best])
			if c < cost[i]:
				cost[i] = c
				prev[i] = best
	_path.clear()
	if prev[1] < 0:                     # wedged between them: straight there
		person.goal = to
		return
	var i := 1
	while i > 0:
		_path.push_front(pts[i])
		i = prev[i]
	person.goal = _path.pop_front()


## Over: an ordinary car again, from where it is.
func end() -> void:
	if person != null and is_instance_valid(person):
		person.queue_free()
	person = null
	for n: Node3D in [_boot, _door]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_boot = null
	_door = null
	if now == self:
		now = null
	if not is_instance_valid(car) or car.scold != self:
		return
	car.scold = null
	car.set_meta("scolded", Time.get_ticks_msec() + int(REST * 1000.0))
	car._blink = 0
	if wheel and car.wreck == TrafficCar.Wreck.NONE:
		car._dodge = car._lat - car.lane_offset
		car._slope = tan(clampf(car._err, -0.7, 0.7))
		car._dodge_v = 0.0
		car._goal = 0.0
		car._touch_t = 0.0
		car._turn_at = -1.0
		car._forget()
	wheel = false
	print("[hit] %s drives on (%s)" % [car.name, settled])
