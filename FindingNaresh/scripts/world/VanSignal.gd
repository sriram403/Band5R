class_name VanSignal
extends Node
## What the other drivers make of the van's indicator, each after his own character (List 15, 13). Child of RoadTalk.
##   beside the road, blinking into it: the kind one stops and flashes his headlights, the careful one lets it in if he
##   can stop gently, the careless one sees it late and brakes hard, the arrogant and the pushy one speed up and honk
##   on the road before him: the first ones keep back, the last two crowd (they watch it closely, so they can still stop)
##   hazards on a standing van: past it slowly, the kind one asks
##   turning or pulling out with none, or the wrong one, or one left on for long: somebody says so
## TrafficCar asks: `top`, `eager`, `headway`, `forgotten`. `Plant.on("signal_blind")`: nobody sees it.

const M := TrafficCar.Mind
const EVERY := 0.1
const MORE := false              ## written, never tried, so switched off: missing, wrong or forgotten blinker complaints, hazards
const BEHIND := false            ## keeping back from, or crowding, the blinking van before him: not tested yet (l15_indicator BEHIND), so off
const SEE := 120.0
const OFF_ROAD := 4.0            ## m from the road's middle: further out the van's middle is beside it
const STOPS := 8.0               ## m he leaves before the van's way out
const BRAKES := [3.0, 2.0, 6.5]  ## m/s2, how hard he brakes for it (passive, careful, careless)
const LETS := [9.0, 5.0, 6.0]    ## s he stands there at most
const PUSH := [1.0, 1.0, 1.0, 1.2, 1.3]
const HEADWAY := [2.0, 1.6, 1.3, 0.6, 0.5]
const HAZARD_TOP := [6.0, 7.0, 9.0]
const OLD_S := 18.0              ## s and m under way until nobody believes the blinking any more
const OLD_M := 180.0

static var _me: VanSignal

var van: Camper
var side := 0                    ## as Camper.indicator: 0, 1 right, 2 left, 3 hazards
var on_t := 0.0
var on_m := 0.0
var _t := 0.0
var _last := 0                   ## the last side it blinked, and how long ago
var _last_t := 99.0
var _old_rest := 0.0
var _road: Route
var _dir := 0.0                  ## the way it drove while straight on the road
var _dir_t := 99.0
var _off_t := 0.0
var _off_dir := 0.0              ## the way its indicator promised while it stood beside the road
var _out_t := 99.0               ## s since it came onto the road
var _owed := ""                  ## a complaint nobody has made yet
var _owed_t := 0.0


func _init() -> void:
	name = "VanSignal"


func _enter_tree() -> void:
	_me = self


func _exit_tree() -> void:
	if _me == self:
		_me = null


static func forgotten() -> bool:
	return _me != null and _me.side in [1, 2] and _me.on_t > OLD_S and _me.on_m > OLD_M


func _physics_process(delta: float) -> void:
	_t += delta
	if _t < EVERY:
		return
	var dt := _t
	_t = 0.0
	van = get_tree().get_first_node_in_group("camper") as Camper
	var now := 0 if van == null or Plant.on("signal_blind") else van.indicator
	if now != side:
		side = now
		on_t = 0.0
		on_m = 0.0
	if van == null or not is_instance_valid(van.driver):
		_road = null
		_owed = ""
		return
	on_t += dt
	on_m += van.linear_velocity.length() * dt
	_last_t += dt
	if side != 0:
		_last = side
		_last_t = 0.0
	_old_rest -= dt
	if not MORE:
		return
	if forgotten() and _old_rest <= 0.0 and _tell("still_on", false):
		_old_rest = 60.0
	_watch_turns(dt)
	if _owed != "":
		_owed_t -= dt
		if _owed_t < 0.0 or _tell(_owed, true):
			_owed = ""


# --- what the van really does

func _watch_turns(dt: float) -> void:
	var c := _nearest()
	if c == null:
		_road = null
		return
	if c.route != _road:
		_road = c.route
		_dir = 0.0
		_off_t = 0.0
		_out_t = 99.0
	var mid := van.global_position - van.global_basis.z * TrafficCar.VAN_MID
	var n := _road.nearest(mid.x, mid.z)
	var f := _road.forward(int(n["index"]))
	var nose := _flat(-van.global_basis.z)
	var lat := absf((mid - _road.point(int(n["index"]))).dot(Vector3(f.z, 0.0, -f.x)))
	var v := van.linear_velocity.length()
	_dir_t += dt
	_out_t += dt
	if lat > OFF_ROAD + 0.2:
		_off_t += dt
		if side in [1, 2]:
			var to := _flat(van.global_basis.x) * (1.0 if side == 1 else -1.0)
			_off_dir = signf(to.dot(f)) if absf(nose.dot(f)) < 0.6 else 0.0
		elif _last_t > 4.0:
			_off_dir = 0.0
	elif lat < OFF_ROAD - 0.4 and v > 1.0:
		if _off_t > 1.0:                 # it just came onto the road
			_out_t = 0.0
			if _last_t > 4.0:
				_complain("no_blinker")
		_off_t = 0.0
	if lat < 5.0 and v > 2.0 and absf(nose.dot(f)) > 0.96:
		_dir = signf(nose.dot(f))
		_dir_t = 0.0
		if _out_t < 6.0 and _off_dir != 0.0 and _off_dir != _dir:
			_complain("wrong_blinker")
		_off_dir = 0.0
	elif _dir != 0.0 and _dir_t < 6.0 and v > 1.2 and lat < 9.0 and absf(nose.dot(f)) < 0.8 and nose.dot(f) * _dir > -0.3:
		var way := f * _dir
		var to := 1 if nose.dot(Vector3(-way.z, 0.0, way.x)) > 0.0 else 2
		_dir = 0.0                       # once, until it drives straight again
		if _last_t > 4.0:
			_complain("no_blinker")
		elif _last in [1, 2] and _last != to:
			_complain("wrong_blinker")


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z).normalized()


func _complain(about: String) -> void:
	_owed = about
	_owed_t = 2.5


func _cars() -> Array:
	return TrafficCar._all.filter(func(c: TrafficCar) -> bool:
		return c.active and c.visible and c.route != null and _free(c) and c._pos.distance_to(van.global_position) < 60.0)


func _nearest() -> TrafficCar:
	var best: TrafficCar = null
	for c: TrafficCar in _cars():
		if best == null or c._pos.distance_squared_to(van.global_position) < best._pos.distance_squared_to(van.global_position):
			best = c
	return best


## The nearest one who saw it says it. `hit_by_it`: only one who had to deal with it, coming towards it.
func _tell(about: String, hit_by_it: bool) -> bool:
	if Plant.on("signal_blind"):
		return false
	var all := _cars().filter(func(c: TrafficCar) -> bool:
		var along := c._along_to(van)
		return not hit_by_it or (along > -4.0 and along < 38.0))
	all.sort_custom(func(a: TrafficCar, b: TrafficCar) -> bool:
		return a._pos.distance_squared_to(van.global_position) < b._pos.distance_squared_to(van.global_position))
	for c: TrafficCar in all:
		if say(c, about):
			if hit_by_it and c.mind >= M.ARROGANT:
				c.honk()
			return true
	return false


func say(c: TrafficCar, about: String) -> bool:
	return (get_parent() as RoadTalk)._speak(c, about)


# --- what a driver does about it

## One with nothing else on his hands. Those of a jam somebody sorts out have their own rules.
static func _free(c: TrafficCar) -> bool:
	return not c is JunctionJam.Car and not c.jam_hold and c.spur == TrafficCar.Spur.NONE and c._turn < 0.0 \
		and c.wreck == TrafficCar.Wreck.NONE and not c._backing and not Spite.busy(c)


static func _seen(c: TrafficCar) -> bool:
	return _me != null and is_instance_valid(_me.van) and _me.side != 0 and _me.on_t >= float(TrafficCar.SEES_SIGNAL[c.mind]) and not forgotten()


## m from his nose to the van that stands beside the road (`joins`: and blinks into his lane), INF if it doesn't.
func _gap(c: TrafficCar, joins: bool) -> float:
	var mid := van.global_position - van.global_basis.z * TrafficCar.VAN_MID
	if mid.distance_to(c._pos) > SEE + 15.0 or absf(mid.y - c._pos.y) > 6.0:
		return INF
	var n := c.route.nearest(mid.x, mid.z)
	var i := int(n["index"])
	var f := c._along(i)
	var left := Vector3(f.z, 0.0, -f.x)
	var lat := c._lat_of(mid, i)
	if absf(lat) > 12.0:
		return INF
	var nose := _flat(-van.global_basis.z)
	if joins:
		if absf(lat) < OFF_ROAD or van.linear_velocity.length() > 5.0:
			return INF
		var road := -left * signf(lat)
		var to := _flat(van.global_basis.x) * (1.0 if side == 1 else -1.0)
		var faces := nose.dot(road)
		if faces < -0.5 or (faces < 0.5 and to.dot(road) < 0.3):
			return INF
		if lat < 0.0 and (to if faces > 0.5 else nose).dot(f) < 0.3:
			return INF                   # from the other side, and not his way: never in his lane
	var along := (float(i) - c.progress) * float(c.direction) * Route.SAMPLE_SPACING + (mid - c.route.point(i)).dot(f)
	return along - TrafficCar.VAN_HALF * absf(nose.dot(f)) - 1.12 * absf(nose.dot(left)) - c.body_half


## The most he drives because of it; called every tick.
static func top(c: TrafficCar, delta: float) -> float:
	c.flash_t = maxf(0.0, c.flash_t - delta)
	return _me._top(c, delta) if _me != null and is_instance_valid(_me.van) else INF


func _top(c: TrafficCar, delta: float) -> float:
	if not c._looked:
		if c.lets_van:
			c.lets_t += delta
			c._sign_gap -= c.speed * delta
			return _stop_at(c)
		return c._van_top
	c._van_top = INF
	c.pushes_van = false
	if side == 0 or not _seen(c) or not _free(c) or c._over > 0 or c.limping:
		c.lets_van = false
		if side == 0:
			c.let_van = false
		return INF
	if c._lead == van:
		c.lets_van = false
		if BEHIND:
			_behind(c)
		return INF
	if side == 3 and not MORE:
		return INF
	if side == 3:
		var g := _gap(c, false)
		if van.linear_velocity.length() < 1.0 and g < 28.0 and g > -9.0 and c.mind < M.ARROGANT:
			c._van_top = HAZARD_TOP[c.mind]
			if g < 18.0:
				say(c, "hazards")
		return c._van_top
	var g := _gap(c, true) if is_instance_valid(van.driver) else INF
	c._sign_gap = g
	if g == INF or g < -1.0:
		c.lets_van = false
		return INF
	if c.mind >= M.ARROGANT:
		if g < 75.0 and c.speed > 3.0 and c._lead_gap > 15.0:
			c.pushes_van = true
			if g < 40.0:
				if c.mind == M.AGGRESSIVE and c._toot_t <= 0.0:
					c.blare(1.1)
				else:
					c.honk()
				say(c, "not_you")
		return INF
	if c.lets_van:
		c.lets_t += delta
		if c.lets_t > float(LETS[c.mind]) + 6.0 or (c.speed < 0.3 and _stood(c, delta) > float(LETS[c.mind])):
			c.lets_van = false
			c.let_van = true             # once: then he drives on
			return INF
		say(c, "let_in")
		return _stop_at(c)
	if c.let_van or g > SEE or c._lead_gap < g - 2.0:      # only the first of a queue
		return INF
	var needs := c.speed * c.speed / (2.0 * float(BRAKES[c.mind]))
	if g - STOPS < needs:
		return INF                       # too late to stop: he drives on past
	if c.mind == M.CARELESS and (g - STOPS > needs + 4.0 or _tailed(c)):
		return INF                       # hasn't looked up yet
	c.lets_van = true
	c.lets_t = 0.0
	c.lets_stood = 0.0
	if c.mind == M.PASSIVE:
		c.flash_t = 1.8
	return _stop_at(c)


func _stood(c: TrafficCar, _delta: float) -> float:
	if c.lets_stood == 0.0 and c.mind == M.PASSIVE:
		c.flash_t = 1.8                  # and again, now that he stands
	c.lets_stood += TrafficCar.LOOK_EVERY
	return c.lets_stood


static func _stop_at(c: TrafficCar) -> float:
	return sqrt(2.0 * float(BRAKES[c.mind]) * maxf(0.0, c._sign_gap - STOPS))


## Somebody close behind him: no stamping on the brakes.
static func _tailed(c: TrafficCar) -> bool:
	for o in TrafficCar._all:
		if o != c and o.active and o.route == c.route and o.direction == c.direction and not o.off_road():
			var m := (c.progress - o.progress) * float(c.direction) * Route.SAMPLE_SPACING - c.body_half - o.body_half
			if m > -2.0 and m < 6.0 + o.speed * 1.2:
				return true
	return false


## The van drives before him and blinks: what he says to that.
func _behind(c: TrafficCar) -> void:
	if side == 3 or on_t < 2.0 or c._lead_gap > 16.0 or van.linear_velocity.dot(c._heading) < 0.5 or not is_instance_valid(van.driver):
		return
	if say(c, "turns" if side == 1 else "pulls_over") and c.mind >= M.ARROGANT:
		c.honk()


## The speed he would like: more of it if the van wants in before him.
static func eager(c: TrafficCar, v: float) -> float:
	return minf(v * float(PUSH[c.mind]), c._curve_top) if c.pushes_van else v


## Times the distance he keeps behind the van.
static func headway(c: TrafficCar) -> float:
	return float(HEADWAY[c.mind]) if BEHIND and _seen(c) and _me.side != 3 else 1.0


static func crowds(c: TrafficCar) -> bool:
	return headway(c) < 1.0


## Headlights flashed: "after you".
static func show_flash(c: TrafficCar) -> void:
	var on := c.flash_t > 0.0 and fmod(c.flash_t, 0.45) > 0.2
	if on and c._flash == null:
		c._flash = Node3D.new()
		c.add_child(c._flash)
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
		g.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(0.5, 0.0)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.albedo_texture = tex
		var q := QuadMesh.new()
		q.size = Vector2(1.1, 1.1)
		q.material = m
		for sx: float in [-1.0, 1.0]:
			var l := MeshInstance3D.new()
			l.mesh = q
			l.position = Vector3(sx * (c.half_width - 0.27), 0.76, -c.body_half - 0.25)
			l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			c._flash.add_child(l)
	if c._flash != null:
		c._flash.visible = on
		if c.flash_t <= 0.0:
			c._flash.queue_free()
			c._flash = null
