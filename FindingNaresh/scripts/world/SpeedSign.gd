class_name SpeedSign
extends RefCounted

## The speed limit boards beside the home lane (the user, 2026-12-24, List 6
## no. 8): round, white, a red ring, "40 mph", and a small plate below with the
## same in km/h, because the van's dial counts in those. On the left verge for
## the traffic they face. Nobody is held to them: they only say what the road is
## for. The cars read `limit_ms`.

static var limit_ms := 17.9          ## 40 mph

const OFF := 6.15                    ## m from the lane's middle: on the verge, past the shoulder (5.5)
const MID_Y := 2.25                  ## m, the middle of the round plate
const R := 0.50                      ## m, over the red ring

## [lane sample (2 m apart), +1 for traffic up the lane, -1 for traffic back
## towards home, how crooked it has got (degrees: turned, leaning)].
## Clear of the side turnings (LevelLayout.TURNINGS) and the houses' doors.
const AT := [
	[30, 1, 3.0, 0.8],               # after home
	[130, 1, -2.0, -0.6],            # before Town Fuel
	[234, -1, 4.0, 1.2],             # before Town Fuel, coming back
	[268, 1, -3.0, 0.5],             # after the station
	[448, 1, 2.0, -1.4],             # before the road works
]


static func build(b) -> void:
	var lane: Route = b.network.road("home_lane")
	for k in AT.size():
		var row: Array = AT[k]
		var i: int = row[0]
		var way: float = row[1]
		var f := lane.forward(i) * way
		f.y = 0.0
		var at := lane.point(i) - lane.right(i) * way * OFF
		at.y = b._h(at.x, at.z)
		var n := _one()
		n.name = "SpeedSign%d" % k
		n.transform = Transform3D(Basis.looking_at(f.normalized(), Vector3.UP)
			* Basis(Vector3.UP, deg_to_rad(float(row[2]))) * Basis(Vector3.BACK, deg_to_rad(float(row[3]))), at)
		b.world.add_child(n)
		b.poi["speed_sign_%d" % k] = at


## One board; its face looks along +Z, towards who comes.
static func _one() -> Node3D:
	var n := Node3D.new()
	var steel := ToonMat.make(Color(0.46, 0.47, 0.50), 0.008)
	var white := ToonMat.make(Color(0.94, 0.94, 0.95), 0.0)
	n.add_child(Build.solid_cyl(0.045, MID_Y + 0.75, steel, Vector3(0, (MID_Y - 0.05) * 0.5, -0.05), Vector3.ZERO, "Post"))
	n.add_child(Build.cyl(R, 0.03, steel, Vector3(0, MID_Y, 0.0), Vector3(90, 0, 0), 40, "Back"))
	n.add_child(Build.cyl(R - 0.005, 0.03, ToonMat.make(Color(0.84, 0.10, 0.13), 0.0), Vector3(0, MID_Y, 0.012), Vector3(90, 0, 0), 40, "Ring"))
	n.add_child(Build.cyl(R - 0.105, 0.03, white, Vector3(0, MID_Y, 0.022), Vector3(90, 0, 0), 40, "Face"))
	n.add_child(Build.box(Vector3(0.76, 0.27, 0.03), steel, Vector3(0, MID_Y - 0.70, 0.0), Vector3.ZERO, "SmallBack"))
	n.add_child(Build.box(Vector3(0.72, 0.23, 0.03), white, Vector3(0, MID_Y - 0.70, 0.010), Vector3.ZERO, "SmallPlate"))
	_words(n, "40", Vector3(0, MID_Y + 0.07, 0.045), 0.50)
	_words(n, "mph", Vector3(0, MID_Y - 0.22, 0.045), 0.19)
	_words(n, "64 km/h", Vector3(0, MID_Y - 0.70, 0.032), 0.18)
	Build.join(n)
	return n


static func _words(n: Node3D, text: String, at: Vector3, size: float) -> void:
	var l := Build.label3d(text, at, Vector3.ZERO, size, Color(0.06, 0.06, 0.08))
	l.outline_size = 0
	n.add_child(l)
