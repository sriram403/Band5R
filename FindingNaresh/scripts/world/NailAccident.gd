class_name NailAccident
extends Node3D
## The puncture on the way to P2's house (the user, 2026-12-28: "normal driving at any speed, then an accident happens
## right in front, a second before; nails, no way to avoid them"). While the van drives up the lane an open truck comes
## the other way like any other. When the two are as far apart as the van's own speed asks for, the truck's strap
## snaps: it weaves off onto its verge and its crates burst over the whole road, about a second before the van is there.
## Whoever stands, walks or creeps sees a truck drive past, and meets the next one. Afterwards the wreck stays
## (story flag "nails_at": metres from Roadworks.AT; saved with the others).

enum Is { WAIT, COMING, HAPPENS, DONE }

const FROM := -95.0              ## m along the lane where it may happen (Roadworks s) ...
const TO := 195.0                ## ... up to
const MEETS := 1.9               ## s from the strap to the van among the nails
const THROW := 1.0               ## s from the strap until the crates leave the deck
const FLIES := 0.55
const SPREADS := 0.55
const PACE := 12.0               ## m/s the truck drives
const SLOWEST := 2.0             ## m/s of the van: below that nothing happens
const VAN_NOSE := 2.95

var lane: Route
var b                            ## LevelBuilder
var state := Is.WAIT
var truck: NailTruck
var ride: NailLoad
var seen := {}                   ## for the tests: what happened when, and how fast the van was
var _t := 0.0
var _look := 0.0
var _last := Vector2(INF, 0.0)   ## the van, a tick ago
var _ran := 0.0                  ## m it has driven here in one go
var _near := 0.0                 ## s of the first nails
var _things: Array = []
var _start: Array = []
var _rest: Array = []
var _nails: MultiMeshInstance3D
var _nail_from: Array[Vector3] = []
var _bank: Node3D
var _why := ""                   ## what was in the way, for the log
var _past: Array[NailTruck] = []
var _over := false               ## the van is among the nails
var _sweep := 0
var _last_v := 0.0
var missed := 0                   ## for the tests: trucks that went past with their load on
var _hurried := {}               ## car -> its own pace, while it makes room


func _ready() -> void:
	var r := RoadScare.new()         # what runs across the road now and then, anywhere but here
	r.name = "RoadScare"
	r.b = b
	b.world.add_child.call_deferred(r)


func _story() -> Story:
	return get_tree().get_first_node_in_group("story") as Story


## Any time during the opening, refuelled or not; tests can arm it outside it.
func due() -> bool:
	var st := _story()
	return st != null and (st.opening_mode or st.flags.has("opening_puncture_armed")) and not st.flags.has("opening_puncture_done")


func _physics_process(delta: float) -> void:
	var van := get_tree().get_first_node_in_group("camper") as Camper
	var tr := b.traffic as Traffic
	if van == null or tr == null or not tr.turnings.has("home"):
		return
	_t += delta
	match state:
		Is.HAPPENS:
			_happen(van, delta)
			return
		Is.DONE:
			if van.global_position.distance_squared_to(global_position) < 90000.0:
				_kick(van)
				_over_them(van)
			return
	_look += delta
	if state == Is.WAIT and _look < 0.25:
		return
	var dt := _look
	_look = 0.0
	if _story() != null and _story().flags.has("nails_at"):
		place(float(_story().flags["nails_at"]))
		return
	NailStop.pending = due()
	if not NailStop.pending:
		_last.x = INF
		if state == Is.COMING:
			_past.append(truck)
			truck = null
			_calm()
			state = Is.WAIT
		_clear_past(van)
		return
	if van.global_position.distance_squared_to(global_position) > 700.0 * 700.0:
		_last.x = INF
		return
	var at := Roadworks.where(lane, van.global_position)
	var f := lane.forward(clampi(Roadworks.AT + int(at.x / 2.0), 1, lane.point_count() - 2))
	var v := van.linear_velocity.dot(f)
	if _last.x == INF or absf(at.x - _last.x) > 3.0 + 40.0 * dt:
		_ran = 0.0                   # put there, not driven
	else:
		_ran += absf(at.x - _last.x)
	_last = at
	if state == Is.WAIT:
		_clear_past(van)
		if van.driver != null and v > SLOWEST and absf(at.y) < 7.0:
			_send(van, tr, at.x, v)
	else:
		_coming(van, tr, at, v)


# --- the truck comes ----------------------------------------------------------------

## So far ahead that they meet about where it should be, and out of sight.
func _send(van: Camper, tr: Traffic, s: float, v: float) -> void:
	if s < -420.0 or s > TO - 40.0:
		return
	# If following a car, meet before it slows for the hairpin. Sending the truck
	# to the middle of the bend left no safe gap behind the braking car.
	var meet := maxf(-10.0, s + 60.0)
	if s < FROM and not Plant.on("nails_bend"):
		for c in TrafficCar._all:
			if c.active and c.route == lane and c.direction == 1 and not c.off_road():
				var ahead := (c.progress - Roadworks.AT) * Route.SAMPLE_SPACING - s
				if ahead > 0.0 and ahead < 90.0:
					meet = maxf(FROM + 30.0, s + 60.0)
					break
	var d := meet + (meet - s) / v * PACE
	if d - s < 120.0 or (d > 330.0 and s < -30.0):
		if d - s >= 120.0:
			return                   # not yet
		d = s + 120.0
	d = minf(d, 420.0)
	if truck == null:
		truck = NailTruck.new()
		truck.traffic = tr
		truck.configure(lane, 10, lane.point_count() - 12, Roadworks.AT + 60, -1)
		truck.ends = [tr.turnings["home"], tr.turnings["mill"]]
		b.world.add_child(truck)
		tr._rids.clear()
	var eyes := tr._eyes(van)
	for k in 8:
		var m := d + 14.0 * k
		var i := Roadworks.AT + int(m / 2.0)
		if not tr._free(truck, lane, i, -1) or not (m - s > 300.0 or tr._hidden(lane.point(i), eyes, 100.0)):
			continue
		truck.set_active(true)
		# where nothing happens it turns off into the next side road, as others do
		truck.enter_lane(float(i), -1, tr.turnings["home" if tr._jam_near((tr.turnings["town_end"] as Turning).i, 20) else "town_end"], tr.turnings["mill"])
		truck.cruise = PACE
		truck.speed = PACE
		truck.load_node.visible = true
		state = Is.COMING
		_why = ""
		print("[nails] a truck comes the other way from %.0f m, the van at %.0f m doing %.1f m/s" % [m, s, v])
		return


func _coming(van: Camper, tr: Traffic, at: Vector2, v: float) -> void:
	var there := (truck.progress - Roadworks.AT) * Route.SAMPLE_SPACING
	if not truck.active or truck.wreck != TrafficCar.Wreck.NONE or truck.spur != TrafficCar.Spur.NONE or there < at.x - 12.0:
		print("[nails] the truck went past, nothing happened: %s" % (_why if _why != "" else "the van did not drive"))
		missed += 1
		_past.append(truck)              # past, and nothing happened: the next one may come
		truck = null
		_calm()
		state = Is.WAIT
		return
	_last_v = v
	_make_room(van, tr, at.x, there, v)
	var nose := at.x + VAN_NOSE
	if van.driver == null or v < SLOWEST or at.x < FROM or at.x > TO or absf(at.y) > 7.0 or truck.speed < 5.0:
		if there - at.x < 90.0:
			_why = "van at %.0f m doing %.1f m/s, truck at %.0f m doing %.1f m/s" % [at.x, v, there, truck.speed]
		return
	var first := nose + maxf(v * MEETS, 7.0)
	var ends := there - NailLoad.way_on(clampf(truck.speed, 6.0, 14.0))
	if ends > first + 5.0 or ends < first - 14.0 or there < nose + 12.0 or not _clear(at.x, there, ends, first):
		return
	_calm()
	_near = first
	_t = 0.0
	state = Is.HAPPENS
	seen = {"v": v, "van": at.x, "truck": there}
	ride = NailLoad.begin(truck, there)
	Sfx.play3d("crack", truck._pos + Vector3.UP * 1.5, 8.0)
	truck.blare(1.0)
	print("[nails] the strap snaps: the van at %.0f m doing %.1f m/s, the truck at %.0f m" % [at.x, v, there])


## Two of four drives had another car in between, and the truck went by with its load on (2026-12-30). Whoever drives
## before the van steps on it, and the truck hangs back from those that come towards the van before him.
## In the whole drive of List 15 both trucks still went by: the van came slowly out of the jam, so the first one met it
## before the place where it may happen, and the second one had a slow car right before it. So the truck now times its
## way, and whoever is in between and out of everybody's sight is put away.
func _make_room(van: Camper, tr: Traffic, s: float, there: float, v: float) -> void:
	_sweep += 1
	if _sweep % 15 == 0 and not Plant.on("nails_no_time"):
		var eyes := tr._eyes(van)
		for e in tr.entries:
			var c: TrafficCar = e["car"]
			var m := (c.progress - Roadworks.AT) * Route.SAMPLE_SPACING
			if c.active and c.route == lane and c.spur == TrafficCar.Spur.NONE and c.wreck == TrafficCar.Wreck.NONE and not c.off_road() \
					and m > s + 40.0 and m < there + 2.0 and tr._hidden(c._pos, eyes, 100.0):
				_hurried.erase(c)
				c.put_away(tr.turnings["home"], 20.0)
	var back := false
	var near := INF
	var ahead := INF                 # m from the van to the car right before it
	for c in TrafficCar._all:
		if c == truck or not c.active or c.route != lane or c.off_road():
			continue
		var m := (c.progress - Roadworks.AT) * Route.SAMPLE_SPACING
		if m < s + 1.0 or m > there + 2.0:
			continue
		if c.direction == truck.direction:
			back = back or there - m < 90.0
			near = minf(near, there - m)
			continue
		ahead = minf(ahead, m - s)
		# nobody slows down to turn off right before the van: it stood behind him, at the very place
		var mouth := c._mouth()
		if mouth != null and mouth != tr.through.end() and c._turn < 0.0 and not Plant.on("nails_file") \
				and (float(mouth.i) - c.progress) * Route.SAMPLE_SPACING > 12.0:
			c.set_stretch(tr.turnings["home"], tr.through.end())
		if not _hurried.has(c) and (m < s + 110.0 or not Plant.on("nails_file")):                      # all of them up to the truck: the first in a file sets the pace
			_hurried[c] = c.cruise
			c.cruise = maxf(c.cruise, 23.0)
	if there - s > (75.0 if Plant.on("nails_file") else 85.0):
		truck.cruise = 7.0 if back else PACE
		if Plant.on("nails_no_time"):
			return
		if near < 60.0:
			truck.cruise = 4.0
		if ahead < 36.0 and not Plant.on("nails_file"):
			truck.cruise = 2.5           # until the one before the van has drawn away: the crates come down behind him
		var wait_m := FROM + (25.0 if v > 8.0 or Plant.on("nails_no_back") else 45.0) - s          # (slow, out of a jam: it speeds up on the way) so far the van still has to go before it may happen
		if wait_m > 0.0 and v > SLOWEST:
			var room := there - s - VAN_NOSE - maxf(v, 15.0) * MEETS - NailLoad.way_on(PACE)      # it may speed up yet
			var due_v := room * v / wait_m - v
			truck.cruise = minf(truck.cruise, clampf(due_v, 2.5, PACE))
			# even a crawl brings it too early (the van came out of a jam): out of everybody's sight it starts further back
			if due_v < 2.5 and _sweep % 15 == 0 and not Plant.on("nails_no_back"):
				_further_back(van, tr, there)
	elif not Plant.on("nails_no_time"):
		truck.cruise = PACE


func _further_back(van: Camper, tr: Traffic, there: float) -> void:
	var eyes := tr._eyes(van)
	var i := Roadworks.AT + int((there + 50.0) / Route.SAMPLE_SPACING)
	if there + 50.0 > 420.0 or not tr._hidden(truck._pos, eyes, 100.0) or not tr._hidden(lane.point(i), eyes, 100.0) or not tr._free(truck, lane, i, -1):
		return
	var v := truck.speed
	truck.enter_lane(float(i), -1, tr.turnings["home" if tr._jam_near((tr.turnings["town_end"] as Turning).i, 20) else "town_end"], tr.turnings["mill"])
	truck.speed = v
	print("[nails] the truck starts again further back, from %.0f to %.0f m" % [there, there + 50.0])


func _calm() -> void:
	for c in _hurried:
		if is_instance_valid(c):
			c.cruise = _hurried[c]
	_hurried.clear()


## Nobody else where the load comes down, on wheels or on foot, and room for the truck beside the road. Whoever has
## driven over that place before the crates are there (`first`: the first nails) may be in between.
func _clear(s: float, there: float, ends: float, first: float) -> bool:
	for c in TrafficCar._all:
		if c == truck or not c.active or c.route != lane or c.off_road():
			continue
		var m := (c.progress - Roadworks.AT) * Route.SAMPLE_SPACING
		var gone := (m > first - 1.0 if Plant.on("nails_file") else m + c.speed * (THROW + FLIES * 0.6) > first + Roadworks.DEEP + 3.0) if c.direction != truck.direction else m - c.speed * (THROW + FLIES * 0.6) < first - 5.0
		# On a bend a car can be alongside the truck when the strap snaps. In opposite
		# lanes they pass safely if both tails are clear before the load leaves the deck.
		var closing := c.speed + clampf(truck.speed, 6.0, 14.0)
		var passing := c.direction != truck.direction and c._over == 0 and c._lead == null \
			and m + closing * THROW - there > c.body_half + truck.body_half + 3.5 and not Plant.on("nails_bend")
		if gone and c.speed > 8.0 and (absf(m - there) > 14.0 or passing):
			continue
		if m > s + 1.0 and m < there + 2.0:
			_why = "%s in between at %.0f m, way %d, %.1f m/s, its lead %s; van at %.0f m doing %.1f, truck at %.0f m doing %.1f" % [c.name, m, c.direction, c.speed,
				c._lead.name if is_instance_valid(c._lead) else "nobody", s, _last_v, there, truck.speed]
			return false
	for q: PlayerRig in get_tree().get_nodes_in_group("player"):
		var w := Roadworks.where(lane, q.global_position)
		if q.seat == null and w.x > s and w.x < there and absf(w.y) < 12.0:
			_why = "somebody on foot"
			return false
	for m: float in [ends, ends + 5.0]:
		if not _verge(m):
			_why = "no room on the verge at %.0f m" % m
			return false
	return true


## Room for the truck beside the road there.
func _verge(m: float) -> bool:
	var at := Roadworks.p(lane, m, NailLoad.OUT)
	return absf(at.y - Roadworks.p(lane, m, 0.0).y) <= 1.4 \
		and truck._hits(Transform3D(Roadworks.dir(lane, m), at + Vector3.UP * 1.3), Vector3(2.2, 1.2, 6.0), true).is_empty()


## Those that drove past are gone once nobody can see them.
func _clear_past(van: Camper) -> void:
	var tr := b.traffic as Traffic
	for c: NailTruck in _past.duplicate():
		if c.spur != TrafficCar.Spur.AWAY and c.active and (c._anyone_within(70.0) or (c._anyone_within(240.0) and not tr._hidden(c._pos, tr._eyes(van), 70.0))):
			continue
		_past.erase(c)
		if c._at != null:
			c._at.parked.erase(c)
			c._at.let_go(c)
		c.queue_free()
		tr._rids.clear()


# --- it happens ----------------------------------------------------------------------

func _happen(van: Camper, delta: float) -> void:
	var s := Roadworks.where(lane, van.global_position)
	if _t < THROW:
		# the load leans out over the side as he swings about
		truck.load_node.rotation.z = -0.16 * smoothstep(0.1, THROW, _t)
		truck.load_node.position.x = 0.35 * smoothstep(0.35, THROW, _t)
		return
	if _things.is_empty():
		# as far on as the van will be: who brakes in time still has them roll up to the bumper
		var f := lane.forward(int(truck.progress))
		var v := maxf(0.0, van.linear_velocity.dot(f))
		_near = clampf(s.x + VAN_NOSE + maxf(v * (MEETS - THROW), 3.0), _near - 11.0, _near + 2.0)
		_throw()
	var u := _t - THROW
	for k in _things.size():
		var n := _things[k] as Node3D
		var a := _start[k] as Transform3D
		var z := _rest[k] as Transform3D
		var fly := clampf(u / FLIES, 0.0, 1.0)
		var slide := clampf((u - FLIES) / SPREADS, 0.0, 1.0)
		var on := fly * 0.62 + (1.0 - pow(1.0 - slide, 2.0)) * 0.38
		var at := a.origin.lerp(z.origin, on)
		at.y = lerpf(a.origin.y, z.origin.y, fly * fly) + 0.9 * fly * (1.0 - fly) + 0.25 * sin(PI * slide) * (1.0 - slide)
		var turn := Basis(Vector3(1, 0.4, 0.2).normalized(), (1.0 - on) * TAU * (0.8 + 0.3 * (k % 3)))
		n.transform = Transform3D(z.basis * turn, at)
	var out := clampf((u - FLIES * 0.8) / SPREADS, 0.0, 1.0)
	_nails.visible = out > 0.0
	if out > 0.0 and out < 1.0:
		_strew(out)
	if u >= FLIES and not seen.has("lands"):
		seen["lands"] = _t
		var mid := Roadworks.p(lane, _near + 4.0, -1.0)
		for k in 3:
			Sfx.play3d(["hit_wood_heavy", "hit_metal_heavy", "hit_metal"][k], mid, 6.0 - 2.0 * k)
		PlayerRig._dust_puff(mid, 4.0)
	if out > 0.5:
		_over_them(van)
	if ride.doing == NailStop.Doing.BROKEN and not seen.has("stands"):
		seen["stands"] = _t
		Sfx.play3d("hit_metal_heavy", truck._pos, 4.0)
		Sfx.play3d("hit_soft", truck._pos, 4.0)
	_show_bank()
	if out >= 1.0 and seen.has("stands"):
		_strew(1.0)
		state = Is.DONE


func _throw() -> void:
	var st := _story()
	_things = Roadworks.spill(lane, self, _near - Roadworks.NEAR)
	if st != null:
		st.flags["nails_at"] = Roadworks.centre
		st.flags["nails_truck"] = [ride.from, ride.v0]
	_nails = get_meta("nails")
	var from := truck.load_node.global_transform
	for k in _things.size():
		var n := _things[k] as Node3D
		_rest.append(n.transform)
		var on := Vector3([-0.45, 0.5, 0.45][k], 1.4, [-0.6, -0.55, 0.45][k]) if k < 3 else Vector3(-0.7 + 0.17 * (k - 3), 1.2, 2.0)
		_start.append(global_transform.affine_inverse() * Transform3D(from.basis, from * on))
	var xs: Array[Transform3D] = _nails.get_meta("xforms")
	for x in xs:
		# out of the crate that comes down nearest
		var best := (_rest[0] as Transform3D).origin
		for k in Roadworks.CRATES.size():
			var o := (_rest[k] as Transform3D).origin
			if o.distance_squared_to(x.origin) < best.distance_squared_to(x.origin):
				best = o
		_nail_from.append(best)
	truck.load_node.visible = false
	Sfx.play3d("creak", truck._pos, 6.0)
	print("[nails] the load is off, %.1f s after the strap: nails from %.0f m, the van at %.0f m" % [_t, _near, Roadworks.where(lane, (get_tree().get_first_node_in_group("camper") as Node3D).global_position).x])


## The nails on their way out of the crates, 0 .. 1.
func _strew(u: float) -> void:
	var xs: Array[Transform3D] = _nails.get_meta("xforms")
	var on := 1.0 - (1.0 - u) * (1.0 - u)
	for k in xs.size():
		var q := xs[k]
		var own := clampf(on * (1.15 + 0.35 * float(k % 7) / 7.0), 0.0, 1.0)
		var at := _nail_from[k].lerp(q.origin, own)
		at.y = lerpf(_nail_from[k].y, q.origin.y, own) + 0.5 * sin(PI * own) * (0.4 + 0.6 * float(k % 5) / 5.0)
		_nails.multimesh.set_instance_transform(k, Transform3D(q.basis * Basis(Vector3.RIGHT, (1.0 - own) * 9.0), at) if own < 1.0 else q)


## The earth its nose has pushed up.
func _show_bank() -> void:
	if ride == null:
		return
	if _bank == null:
		_bank = Node3D.new()
		_bank.name = "Bank"
		add_child(_bank)
		# fresh from under the snow: bare, low, crumbling out to the sides
		var earth := ToonMat.make(Color(0.40, 0.34, 0.26), 0.0)
		for q in [[0.0, 0.0, 1.2, 0.26], [-0.95, 0.2, 0.8, 0.24], [1.0, 0.15, 0.85, 0.25], [0.45, -0.7, 0.7, 0.18], [-0.5, -0.6, 0.65, 0.17]]:
			_bank.add_child(Build.dome(float(q[2]), earth, Vector3(float(q[0]), -0.05, float(q[1])), Vector3(1, float(q[3]), 0.7), "Earth"))
		var rng := RandomNumberGenerator.new()
		rng.seed = 5203
		for k in 26:
			var r := rng.randf_range(0.05, 0.15)
			_bank.add_child(Build.box(Vector3(r * 1.4, r, r * 1.2), earth, Vector3(rng.randf_range(-1.9, 1.9), r * 0.3, rng.randf_range(-1.5, 0.5)), Vector3(rng.randf() * 60.0, rng.randf() * 180.0, 0), "Clod"))
	var on := smoothstep(0.62, 1.0, ride.pose(ride.t).x / NailLoad.way_on(ride.v0))
	_bank.visible = on > 0.02
	var at := truck._wp + truck._wh * (truck.body_half + 0.35)
	at.y = Landscape.ground(at.x, at.z)
	_bank.global_transform = Transform3D(Basis.looking_at(truck._wh, Vector3.UP).scaled(Vector3.ONE * maxf(on, 0.05)), at)


# --- the van and the nails -------------------------------------------------------------

func _over_them(van: Camper) -> void:
	if _nails == null:
		return
	var hit := false
	for k in 2:
		var w := Roadworks.where(lane, van._wheels[k].global_position)
		hit = hit or (w.x > _near and w.x < Roadworks.centre + Roadworks.DEEP + 0.3 and absf(w.y) < Roadworks.HALF)
	if hit and not _over:
		_over = true
		if due():
			_story().flags["opening_puncture_done"] = true
			NailStop.pending = false
			seen["flat"] = _t
			seen["flat_v"] = van.linear_velocity.length()
			# the left one, where they lie thickest
			van.puncture(true, van.to_global(Vector3(-1.0, 0.0, -2.0)))
	elif _over and not hit:
		_over = false
		if not has_meta("driven"):
			set_meta("driven", true)
			Roadworks.scatter_tracks(_nails, van)


## The empty crates are light: the van shoves them aside.
func _kick(van: Camper) -> void:
	var side := van.global_basis.x
	for k in mini(3, _things.size()):
		var n := _things[k] as Node3D
		var at := van.to_local(n.global_position)
		if absf(at.x) > 1.55 or absf(at.z) > 3.3 or van.linear_velocity.length() < 0.3:
			continue
		n.global_position += side * (signf(at.x) if at.x != 0.0 else 1.0) * (1.6 - absf(at.x))
		if absf(at.x) < 1.2:
			Sfx.play3d("hit_wood", n.global_position, 0.0)


# --- already happened ------------------------------------------------------------------

## The whole wreck at rest, its first nails before `s0`.
func place(s0: float) -> void:
	if state == Is.DONE or state == Is.HAPPENS:
		return
	var tr := b.traffic as Traffic
	_near = s0 + Roadworks.NEAR
	_things = Roadworks.spill(lane, self, s0)
	_nails = get_meta("nails")
	if truck == null:
		truck = NailTruck.new()
		truck.traffic = tr
		truck.configure(lane, 10, lane.point_count() - 12, Roadworks.AT + 60, -1)
		truck.ends = [tr.turnings["home"], tr.turnings["mill"]]
		b.world.add_child(truck)
	truck.set_active(true)
	var was: Array = _story().flags.get("nails_truck", [_near + 5.0 + NailLoad.way_on(11.0), 11.0]) if _story() != null else [30.0, 11.0]
	var from := float(was[0])
	truck.enter_lane(Roadworks.AT + from / Route.SAMPLE_SPACING, -1, tr.turnings["home"], tr.turnings["mill"])
	truck.speed = float(was[1])
	truck.load_node.visible = false
	ride = NailLoad.begin(truck, from)
	ride.rest_now()
	truck._position_on_road()
	truck.reset_physics_interpolation()
	_show_bank()
	if _story() != null:
		_story().flags["nails_at"] = s0
	state = Is.DONE


## The van stands in the middle of the place without having driven up to it.
func dropped_in(van: Camper) -> void:
	if not due() or _ran > 25.0 or state == Is.HAPPENS or state == Is.DONE:
		return
	place(0.0)
	_over_them(van)


## Tests: as if it had never happened.
func clear() -> void:
	for n: NailStop in NailStop.all.duplicate():
		n.end()
	for n in get_children():
		if n.name != &"PunctureArea":
			n.free()
	if truck != null:
		truck.set_active(false)
		truck.load_node.rotation = Vector3.ZERO
		truck.load_node.position = Vector3.ZERO
	_things.clear()
	_start.clear()
	_rest.clear()
	_nail_from.clear()
	_nails = null
	_bank = null
	ride = null
	seen = {}
	_over = false
	if has_meta("driven"):
		remove_meta("driven")
	_last.x = INF
	Roadworks.spilled = false
	Roadworks.centre = 0.0
	_story().flags.erase("nails_at")
	_story().flags.erase("nails_truck")
	_story().flags.erase("opening_puncture_done")
	state = Is.WAIT
