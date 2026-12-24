class_name ThroughTraffic
extends Node

## The windmill junction for the ordinary cars (List 6, 18). Closed: the lane ends for them at the windmill's side
## road. Once the boom is right up they drive on over the junction and along the valley road, to a side road of its
## own there ("valley" in LevelLayout.TURNINGS), and others come the other way.
##
## How: one long road for them, the lane's own samples first (same numbers, so nobody jumps when it is swapped in),
## then a bend over the junction, then the valley road's. A car looks only at cars on its own Route: with one road
## for both there is nothing to hand over. Until the junction opens nothing here touches the traffic.

const CUT := 4                    ## samples of each road the bend over the junction replaces
const BOOM_UP := 80.0             ## degrees: only then does anybody go

var traffic: Traffic
var lane: Route
var valley: Route
var long: Route
var far: Turning                  ## where they leave the valley road
var opened := false
var shift := 0                    ## the valley road's sample + this = the long road's
var _t := 0.0


static func make(t: Traffic, b) -> ThroughTraffic:
	var me := ThroughTraffic.new()
	me.name = "ThroughTraffic"
	me.traffic = t
	me.lane = b.network.road("home_lane")
	me.valley = b.network.road("valley_road")
	me.far = Turning.open(b, "valley")
	me._join_up()
	me._apron(b.world)
	t.add_child(me)
	return me


## The turning at the far end of the cars' road as it is now.
func end() -> Turning:
	return far if opened else traffic.turnings["mill"]


func _join_up() -> void:
	var pts := PackedVector3Array()
	var n := lane.point_count()
	for i in n - CUT:
		pts.append(lane.point(i))
	var a := lane.point(n - 1 - CUT)
	var j := lane.end_point()
	var z := valley.point(CUT)
	var fine := PackedVector3Array()
	var len := 0.0
	for k in 65:
		var u := float(k) / 64.0
		fine.append(a.lerp(j, u).lerp(j.lerp(z, u), u))
		if k > 0:
			len += fine[k].distance_to(fine[k - 1])
	var steps := maxi(2, roundi(len / Route.SAMPLE_SPACING))
	var gone := 0.0
	var next := 1
	for k in range(1, 65):
		gone += fine[k].distance_to(fine[k - 1])
		if next < steps and gone >= len * float(next) / float(steps):
			pts.append(fine[k])
			next += 1
	shift = pts.size() - CUT
	for i in range(CUT, valley.point_count()):
		pts.append(valley.point(i))
	long = Route.from_points(pts)
	long.name = lane.name
	long.surface = lane.surface


## Asphalt in the inside corner of the bend, where the two roads' edges meet square.
func _apron(world: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := lane.point_count()
	var j := lane.end_point()
	var turn := 1.0 if lane.forward(n - 3).cross(valley.forward(CUT)).y > 0.0 else -1.0      # +1 to the left
	var half := Landscape.ROAD_HALF - 0.1
	var a := lane.point(n - 3 - CUT) - lane.right(n - 3 - CUT) * turn * half
	var z := valley.point(CUT + 2) - valley.right(CUT + 2) * turn * half
	# where the two edges meet, then a rounded corner between them
	var da := (lane.point(n - 3 - CUT) - j).normalized()
	var dz := (valley.point(CUT + 2) - j).normalized()
	var c := j + (da + dz) * half / maxf(0.2, sin(da.angle_to(dz)))
	var prev := a
	for k in range(1, 13):
		var u := float(k) / 12.0
		var q := a.lerp(c, u).lerp(c.lerp(z, u), u)
		for v: Vector3 in ([prev, j, q] if turn > 0.0 else [prev, q, j]):
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(v.x, v.z) * 0.1)
			st.add_vertex(Vector3(v.x, v.y + 0.047, v.z))
		prev = q
	var mat := Landscape._asphalt().duplicate() as Material
	if mat is BaseMaterial3D:
		(mat as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "JunctionCorner"
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mi)


func _physics_process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.25
	var wm := get_tree().get_first_node_in_group("windmill") as WindmillPower
	var up := wm != null and wm.boom_deg() > BOOM_UP
	if up != opened:
		if up:
			_open()
		else:
			_close()
	if opened:
		for e in traffic.entries:       # one that came back from the far end of the valley road
			var car: TrafficCar = e["car"]
			if car.ends[0] == null and car.route == long and car._turn < 0.0 and car.spur == TrafficCar.Spur.NONE:
				car.set_stretch(traffic.turnings["home"], null)      # it was turning round when the junction opened
			if car.route == long and car.ends[1] == null and car.spur == TrafficCar.Spur.NONE and car._turn < 0.0 \
					and car.direction < 0 and car.progress < float(far.i - 30):
				car.set_stretch(car.ends[0], far)


## Everybody on the lane and the valley road onto the long road, where they are. Those bound for the windmill's
## side road drive on.
func _open() -> void:
	opened = true
	var mill: Turning = traffic.turnings["mill"]
	for k in traffic.turnings:
		(traffic.turnings[k] as Turning).road = long
	far.road = long
	far.i += shift
	traffic.turnings["valley"] = far
	for e in traffic.entries:
		var car: TrafficCar = e["car"]
		if car.route == valley:
			e["valley"] = [e["first"], e["last"]]
			e["first"] += shift
			e["last"] += shift
			car.route = long
			car.first += shift
			car.last += shift
			car.progress += float(shift)
			if car._turn_at >= 0.0:
				car._turn_at += float(shift)
			if car._turn < 0.0:           # back down the lane when it comes this way
				car.set_stretch(traffic.turnings["home"], null)
		elif car.route == lane:
			car.route = long
			if car.ends[1] == mill or car.ends[1] == null:
				if car.spur == TrafficCar.Spur.NONE and car._turn < 0.0:
					car.set_stretch(car.ends[0], far)
					car._blink = 0
				elif car._turn < 0.0:
					car.ends[1] = far
					car.last = far.i
	print("[traffic] the junction is open: cars drive on along the valley road")


## The boom is down again (the puzzle started over, F1): the lane ends at the windmill as before.
func _close() -> void:
	opened = false
	var mill: Turning = traffic.turnings["mill"]
	var home: Turning = traffic.turnings["home"]
	traffic.turnings.erase("valley")
	for e in traffic.entries:
		var car: TrafficCar = e["car"]
		if car.route != long:
			continue
		if e.has("valley"):
			e["first"] = e["valley"][0]
			e["last"] = e["valley"][1]
			e.erase("valley")
			_leave(car)
			car.route = valley
			car.enter_lane(float(valley.point_count()) * 0.5, car.direction, null, null)
			car.first = e["first"]
			car.last = e["last"]
			continue
		car.route = lane
		if car.ends[1] == far or car.ends[1] == null:
			car.ends[1] = mill
			car.last = mill.i
			car._turn_at = -1.0
		if car._at == far or car.ends[0] == far or car.progress > float(mill.i - 6):
			car._turn = -1.0
			car.wreck = TrafficCar.Wreck.NONE
			car.set_stretch(home, mill)
			car.put_away(mill, randf_range(3.0, 30.0))
	for k in traffic.turnings:
		(traffic.turnings[k] as Turning).road = lane
	far.road = valley
	far.i -= shift
	far.parked.clear()
	far.moving = null


func _leave(car: TrafficCar) -> void:
	if car._at != null:
		car._at.parked.erase(car)
		if car._at.moving == car:
			car._at.moving = null
	car._at = null
	car.wreck = TrafficCar.Wreck.NONE
