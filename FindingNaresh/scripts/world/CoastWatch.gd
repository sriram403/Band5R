class_name CoastWatch
extends Node3D

## D11 / #7, the coast watchtower ("the keeper's round", notes/watchtower/spec.md): the first sight of the sea and
## Bessi. A tall keeper walks a round of the tower's base; you learn to hide on foot (cover, crouch, peek, the
## cardboard boxes stacked by the road) to get up the ramp. From the deck, pin the lighthouse on the paper map.
##
## L1, the place: a lay-by with an old fence, the boxes stacked by their sign; six lived-in hiding spots on two ways
## in (H1 at the van, H2 on safe ground, then B1 the fallen hut wall, and from there way B by the hut's chimney or
## way A round the upturned boat and the rocks); a dune ridge with casuarinas on the sea side hides the sea from the
## ground (the deck is the first sight of it).
##
## The keeper only comes out once you are on foot near the tower, or the van is parked with its engine off: the
## lesson here is hiding on foot, not the van again (that was the ghat).

const WAKE := 130.0              ## m: someone on foot this close wakes it
## The keeper's round (spec L2), local: K1 (+8, Fz+3), K2 (-8, Fz+3), K3 (-8, -7), K4 (+8, -7)
const ROUND_X := 8.0
const ROUND_FRONT := -7.0
const ROUND_BACK := 3.0          ## m past the ramp's foot
## The dune ridge on the sea side (local x, z): 4-6 m high, ~26 m base, >= 25 m from the round (spec L1)
## Measured 2026-12-01 (no dunes): the sea showed from 19 of 24 ground eye points, mostly far NE (local +z) and SE,
## so the ridge wraps further round both ways, kept >= 40 m off Beach Road (it passes the front at local (32, -35)
## -> (-17, -145)).
const DUNE := [Vector2(-58, -125), Vector2(-42, -82), Vector2(-25, -40), Vector2(-35, 0), Vector2(-38, 30),
	Vector2(-30, 60), Vector2(-14, 94), Vector2(8, 122), Vector2(32, 138)]

var tower_xf := Transform3D.IDENTITY
var layby := Vector3.ZERO        ## set by the builder before setup: the lay-by on the road
var layby_fwd := Vector3.FORWARD ## down the road towards the tower there
var road: Route = null           ## Beach Road (the builder): the belt down its corridor keeps off it
var road_from := 0               ## its sample nearest the tower
var road_dir := 1                ## +1 / -1: towards Bessi
var fz := 34.0                   ## local z of the ramp's foot (measured at setup)
var foot_rel := 0.0              ## the ramp foot's ground height above the tower's base
var corners := PackedVector3Array()   ## K1..K4 on the ground (world)
var patrol := PackedVector3Array()
var spots := {}                  ## name -> {centre, hide, top, half, way, kind}
var pieces: Array = []           ## every placed piece: {node, size, kind, rock, rest_y}
var trees: Array = []            ## casuarinas: {pos (trunk foot), cone_y (cone base), r, h (cone height), top}
var shells: Array = []
var covers: Array[Node3D] = []
var boxes: Array[CardboardBox] = []
var sign_n: Node3D = null
var card: Node3D = null
var fence_posts: Array[Node3D] = []
var creature: Creature = null
var _ground: Callable
var _check_t := 0.0
var _seed := 0


## The dune ridge as terrain mounds (the builder adds them before the ground is made). Deterministic wobble so it
## doesn't read as a row of bumps. Plant `no_dunes`: none.
static func dune_mounds(tower: Vector3, face: Vector3, road_pts: Array = []) -> Array:
	if Plant.on("no_dunes"):
		return []
	var f := face - tower
	f.y = 0.0
	var xf := Transform3D(Basis.looking_at(f, Vector3.UP), tower)
	var out: Array = []
	var k := 0
	# measured 2026-12-01 (line profiles): down Beach Road towards Bessi the sea lines from the ground skim
	# 1-7 m over the land 10-45 m off the road's sea side, 100-330 m out: a low dune bank there, ~36 m off it
	for i in road_pts.size() - 1:
		var a2: Vector2 = road_pts[i]
		var b2: Vector2 = road_pts[i + 1]
		var seg := b2 - a2
		var nrm := Vector2(-seg.y, seg.x).normalized()
		if Vector3(nrm.x, 0, nrm.y).dot(xf.basis.x) > 0.0:
			nrm = -nrm
		var steps := int(seg.length() / 9.0)
		for j in steps:
			var p2 := a2 + seg * (float(j) / steps) + nrm * (36.0 + sin(k * 1.9) * 3.0)
			var dd := p2.distance_to(Vector2(tower.x, tower.z))
			if dd < 95.0 or dd > 340.0:
				continue
			out.append({"pos": Vector3(p2.x, 0, p2.y), "radius": 12.0 + sin(k * 1.3) * 1.0, "height": 2.6 + sin(k * 2.1) * 0.3})
			k += 1
	for i in DUNE.size() - 1:
		var a: Vector2 = DUNE[i]
		var b: Vector2 = DUNE[i + 1]
		var n := int(ceil(a.distance_to(b) / 8.0))
		var side := Vector2(-(b - a).y, (b - a).x).normalized()
		for j in n:
			var p := a.lerp(b, float(j) / n) + side * sin(k * 1.3) * 1.6
			var w := xf * Vector3(p.x, 0, p.y)
			out.append({"pos": Vector3(w.x, 0, w.z), "radius": 13.0 + sin(k * 1.7) * 1.2, "height": 3.0 + sin(k * 2.3) * 0.4})
			k += 1
	return out


## `xf`: the tower's frame (-Z towards Bessi, the ramp on +Z). `arrive`: the road point you come to it from.
func setup(xf: Transform3D, ramp_foot: Vector3, _arrive: Vector3, ground: Callable) -> void:
	add_to_group("coast_watch")
	tower_xf = xf
	_ground = ground
	var fl := xf.affine_inverse() * ramp_foot
	fz = fl.z - 1.5            # the poi stands 1.5 m past the ramp's end
	foot_rel = ramp_foot.y - xf.origin.y
	print("[cw] ramp foot local z (Fz) %.2f (poi %.2f), its ground %.2f m above the tower's base" % [fz, fl.z, foot_rel])
	# planted `round_small` (job 2, calibrated for cw_ramp_window): the front leg pulled back to 12 m before the ramp's
	# foot, so the keeper never walks in front of the deck (where the ramp's own slab hides anyone on it)
	var front := ROUND_FRONT if not Plant.on("round_small") else fz - 12.0
	corners = PackedVector3Array([lp(ROUND_X, fz + ROUND_BACK), lp(-ROUND_X, fz + ROUND_BACK), lp(-ROUND_X, front), lp(ROUND_X, front)])
	patrol = corners
	pile_at = lp(PILE.x, PILE.y)
	_build_layby()
	for bx in boxes:
		_stack_xf.append(bx.transform)
	_build_spots()
	_build_dressing()
	_build_trees()
	if Plant.on("rows"):
		_plant_rows()
	print("[cw] placed %d pieces, %d spots, %d trees, %d shells" % [pieces.size(), spots.size(), trees.size(), shells.size()])


# --- the frame ---------------------------------------------------------------------------

## A local (x, z) on the ground, in the world.
func lp(x: float, z: float) -> Vector3:
	var w := tower_xf * Vector3(x, 0, z)
	w.y = _ground.call(w.x, w.z)
	return w


func to_local2(w: Vector3) -> Vector2:
	var l := tower_xf.affine_inverse() * w
	return Vector2(l.x, l.z)


func _yb(yaw_deg: float) -> Basis:
	return tower_xf.basis * Basis(Vector3.UP, deg_to_rad(yaw_deg))


## The nearest point of the keeper's round to `w` (flat, world).
func round_nearest(w: Vector3) -> Vector3:
	var best := corners[0]
	var bd := INF
	for i in 4:
		var a := corners[i]
		var b := corners[(i + 1) % 4]
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var t := clampf(Vector2(w.x - a.x, w.z - a.z).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var p := a.lerp(b, t)
		var d := Vector2(w.x - p.x, w.z - p.z).length()
		if d < bd:
			bd = d
			best = p
	return best


func _rand(lo: float, hi: float) -> float:
	_seed += 1
	return lerpf(lo, hi, 0.5 + 0.5 * sin(_seed * 12.9898 + 78.233))


# --- placing things so they sit on the ground ----------------------------------------------

## A box-shaped piece sat on the ground at `w` (world xz): its bottom follows the ground's slope under it, sunk
## `sink` m, then tilted by `tilt` (deg about its own x, z) about its bottom. Registered for the grounded check.
func _place(body: Node3D, size: Vector3, w: Vector3, yaw_deg: float, kind: String, sink := 0.04, tilt := Vector2.ZERO) -> Node3D:
	var yb := _yb(yaw_deg)
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var hs: Array[float] = []
	for c in [Vector2(-hx, -hz), Vector2(hx, -hz), Vector2(-hx, hz), Vector2(hx, hz)]:
		var p := w + yb * Vector3(c.x, 0, c.y)
		hs.append(_ground.call(p.x, p.z))
	var sx := ((hs[1] + hs[3]) - (hs[0] + hs[2])) / (4.0 * maxf(hx, 0.01))
	var sz := ((hs[2] + hs[3]) - (hs[0] + hs[1])) / (4.0 * maxf(hz, 0.01))
	var X := Vector3(1, sx, 0).normalized()
	var Z := Vector3(0, sz, 1).normalized()
	var Y := Z.cross(X).normalized()
	X = Y.cross(Z).normalized()
	var lb := Basis(X, Y, Z) * Basis.from_euler(Vector3(deg_to_rad(tilt.x), 0, deg_to_rad(tilt.y)))
	var b := (yb * lb).orthonormalized()
	var bottom := Vector3(w.x, (hs[0] + hs[1] + hs[2] + hs[3]) * 0.25 - sink, w.z)
	add_child(body)
	# built before the world is in the tree: local == world here (this node and the world sit at the origin)
	body.transform = Transform3D(b, bottom + b.y * (size.y * 0.5))
	pieces.append({"node": body, "size": size, "kind": kind, "rock": false, "rest_y": NAN})
	return body


## A half-sunk rock: a squashed ball, its collision the same shape, sunk `sink` of its height.
func _rock(w: Vector3, size: Vector3, sink: float, yaw_deg: float, kind := "cover", col := Color(0.50, 0.48, 0.44)) -> Node3D:
	var body := StaticBody3D.new()
	body.name = "Rock"
	var m := SphereMesh.new()
	m.radius = 0.5
	m.height = 1.0
	m.radial_segments = 9
	m.rings = 5
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = ToonMat.make(col, 0.012)
	mi.scale = size
	body.add_child(mi)
	var pts := PackedVector3Array()
	for v in m.get_mesh_arrays()[Mesh.ARRAY_VERTEX]:
		pts.append((v as Vector3) * size)
	var sh := ConvexPolygonShape3D.new()
	sh.points = pts
	var cs := CollisionShape3D.new()
	cs.shape = sh
	body.add_child(cs)
	add_child(body)
	var g: float = _ground.call(w.x, w.z)
	body.transform = Transform3D(_yb(yaw_deg) * Basis.from_euler(Vector3(deg_to_rad(_rand(-8, 8)), 0, deg_to_rad(_rand(-8, 8)))),
		Vector3(w.x, g + size.y * (0.5 - sink), w.z))
	pieces.append({"node": body, "size": size, "kind": kind, "rock": true, "rest_y": NAN})
	return body


func _solid(size: Vector3, col: Color, nm: String) -> StaticBody3D:
	return Build.solid_box(size, ToonMat.make(col, 0.012), Vector3.ZERO, Vector3.ZERO, nm)


# --- the lay-by: fence, note post, sign and boxes ---------------------------------------------

func _build_layby() -> void:
	var fw := layby_fwd
	fw.y = 0.0
	fw = fw.normalized()
	var to_t := tower_xf.origin - layby
	to_t.y = 0.0
	var ts := Vector3(-fw.z, 0, fw.x)
	if ts.dot(to_t) < 0.0:
		ts = -ts
	var wood := Color(0.42, 0.33, 0.24)
	# an old fence on the verge behind the van: 4 posts, uneven, one leaning, sagging wire
	var along := [-4.6, -6.8, -9.7, -13.3]
	var out := [9.0, 9.35, 8.95, 9.25]
	var lean := [0.0, 0.0, 9.0, 0.0]
	var tops: Array[Vector3] = []
	for i in 4:
		var w: Vector3 = layby + fw * float(along[i]) + ts * float(out[i])
		var post := _solid(Vector3(0.13, 1.25, 0.13), wood, "FencePost%d" % i)
		_place(post, Vector3(0.13, 1.25, 0.13), w, _rand(0, 40), "post", 0.25, Vector2(0, float(lean[i])))
		fence_posts.append(post)
		tops.append(post.transform * Vector3(0, 0.45, 0))
	for i in 3:
		for hgt in [0.0, -0.4]:
			var a: Vector3 = tops[i] + Vector3.UP * hgt
			var b: Vector3 = tops[i + 1] + Vector3.UP * hgt
			var mid := (a + b) * 0.5 + Vector3.DOWN * 0.12        # the wire sags
			for seg in [[a, mid], [mid, b]]:
				var s0: Vector3 = seg[0]
				var s1: Vector3 = seg[1]
				var wire := Build.box(Vector3(0.015, 0.015, s0.distance_to(s1)), ToonMat.make(Color(0.35, 0.33, 0.30), 0.0), Vector3.ZERO, Vector3.ZERO, "Wire")
				add_child(wire)
				wire.transform = Transform3D(Basis.looking_at(s1 - s0, Vector3.UP), (s0 + s1) * 0.5)
	# the sign, its card facing the road, the post BEHIND the card (seen from the road)
	# (measured 2026-12-01: at fw 7.6 / ts 9.4 the stack stood 0.4 m off the line from H1 to the tower, so a peek
	# over the lobster pots was hidden by the top box; now ~2.5 m off that line)
	var sw := layby + fw * 1.8 + ts * 10.0
	sign_n = Node3D.new()
	sign_n.name = "BoxSign"
	add_child(sign_n)
	var face := -ts                                   # the card's front looks at the road
	var post_off := 0.06 if not Plant.on("sign_post_front") else -0.06
	var sp := _solid(Vector3(0.1, 1.5, 0.1), wood, "SignPost")
	_place(sp, Vector3(0.1, 1.5, 0.1), sw - face * post_off * 2.0, 0.0, "post", 0.3)
	card = _solid(Vector3(0.9, 0.5, 0.03), Color(0.9, 0.86, 0.72), "SignCard")
	sign_n.add_child(card)
	var g: float = _ground.call(sw.x, sw.z)
	card.transform = Transform3D(Basis.looking_at(-face, Vector3.UP), Vector3(sw.x, g + 1.05, sw.z))
	var lbl := Build.label3d("FREE BOXES\ntake one", Vector3(0, 0, 0.02), Vector3(0, 0, 0), 0.1, Color(0.2, 0.18, 0.15))
	card.add_child(lbl)
	pieces.append({"node": card, "size": Vector3(0.9, 0.5, 0.03), "kind": "sign", "rock": false, "rest_y": NAN})
	# three boxes: two side by side on the ground, one on top, a little askew (plant boxes_row: the old row)
	var bw := layby + fw * 3.6 + ts * 10.6
	var bb := Basis.looking_at(-ts, Vector3.UP)
	for k in 3:
		var bx := CardboardBox.new()
		bx.name = "TowerBox%d" % k
		add_child(bx)
		var at: Vector3
		if Plant.on("boxes_row"):
			at = bw + fw * (k * 1.1 - 1.1)
			at.y = _ground.call(at.x, at.z) + 0.02
			bx.transform = Transform3D(bb, at)
		elif k < 2:
			at = bw + fw * (0.48 if k == 0 else -0.48)
			at.y = _ground.call(at.x, at.z) + 0.02
			bx.transform = Transform3D(bb.rotated(Vector3.UP, deg_to_rad(4.0 * k)), at)
		else:
			at = bw
			at.y = maxf(_ground.call((bw + fw * 0.48).x, (bw + fw * 0.48).z), _ground.call((bw - fw * 0.48).x, (bw - fw * 0.48).z)) + CardboardBox.SIZE.y + 0.04
			bx.transform = Transform3D(bb.rotated(Vector3.UP, deg_to_rad(14.0)), at)
		boxes.append(bx)


# --- the hiding spots (spec L1, review #3: six, two ways in) -----------------------------------

## `along`: the hide sits that far along a long cover from its middle (so a peek past its end works: B1's wall).
func _spot(nm: String, centre: Vector3, top: float, half: float, way: String, kind: String, along := Vector3.ZERO) -> void:
	var near := round_nearest(centre)
	var away := centre - near
	away.y = 0.0
	away = away.normalized()
	var cover := centre + along
	var hide := cover + away * (half + 0.5)
	hide.y = _ground.call(hide.x, hide.z)
	spots[nm] = {"centre": centre, "cover": cover, "hide": hide, "top": top, "half": half, "way": way, "kind": kind}


func _build_spots() -> void:
	var low := 0.5 if Plant.on("cover_low") else 1.0
	var big := Plant.on("peek_blocked")
	var fw := layby_fwd
	fw.y = 0.0
	fw = fw.normalized()
	var to_t := tower_xf.origin - layby
	to_t.y = 0.0
	var ts := Vector3(-fw.z, 0, fw.x)
	if ts.dot(to_t) < 0.0:
		ts = -ts
	var pot := Color(0.30, 0.34, 0.30)
	# H1: lobster pots (3 stacked, 2 tumbled) and a coil of rope, on the verge a few steps from the van's door
	var h1 := layby + ts * 6.5 + fw * 1.5
	if Plant.on("first_far"):
		h1 = layby + ts * 15.0 + fw * 9.0
	h1.y = _ground.call(h1.x, h1.z)
	var yaw_h1 := rad_to_deg(Basis.looking_at(to_t).get_euler().y - tower_xf.basis.get_euler().y)
	_cover_pots(h1, yaw_h1, pot, low, big)
	_spot("H1", h1, 1.2 * low, 0.5, "start", "pots")
	# H2: a leaning concrete coast-guard post and a broken wall stub, on safe ground (>= 36 m from the round)
	var h2 := lp(45, 17)
	_cover_box(h2, Vector3(2.5, 1.3 * low, 0.4), 78.0, Color(0.62, 0.60, 0.56), "WallStub", big)
	_place(_solid(Vector3(0.35, 1.7, 0.35), Color(0.66, 0.65, 0.62), "GuardPost"), Vector3(0.35, 1.7, 0.35), h2 + _yb(78.0) * Vector3(1.6, 0, 0.3), 78.0, "post", 0.15, Vector2(12, 4))
	_spot("H2", h2, 1.3 * low, 0.2, "split", "wall stub")
	# B1: the fallen hut wall, 4.5 m long, tilted, a boarded-up window frame in it (hides you standing)
	var b1 := lp(29.5, 21)
	var wall := _cover_box(b1, Vector3(4.5, 1.6 * low, 0.3), 68.0, Color(0.70, 0.64, 0.55), "HutWall", big, Vector2(6, 0.5), 0.02)
	for fx in [-0.5, 0.5]:
		wall.add_child(Build.box(Vector3(0.08, 0.7, 0.06), ToonMat.make(Color(0.36, 0.28, 0.2)), Vector3(fx + 0.6, 0.15, 0.17)))
	for fy in [-0.2, 0.5]:
		wall.add_child(Build.box(Vector3(1.08, 0.08, 0.06), ToonMat.make(Color(0.36, 0.28, 0.2)), Vector3(0.6, fy, 0.17)))
	wall.add_child(Build.box(Vector3(0.95, 0.12, 0.04), ToonMat.make(Color(0.48, 0.38, 0.27)), Vector3(0.6, 0.15, 0.17), Vector3(0, 0, 9)))
	# the hide 1.6 m from the wall's middle towards its end nearer the tower: a sideways peek clears that end
	var wl := _yb(68.0) * Vector3(1, 0, 0)
	if (b1 + wl).distance_to(tower_xf.origin) > (b1 - wl).distance_to(tower_xf.origin):
		wl = -wl
	_spot("B1", b1, 1.6 * low, 0.15, "shared", "hut wall", wl * 1.75)
	# B3 (way B): the hut's chimney lying on its side and a rusty water barrel
	var b3 := lp(15, 29.5) if not Plant.on("spot_on_round") else lp(ROUND_X + 0.3, 29.5)
	_cover_box(b3, Vector3(1.0, 1.2 * low, 2.8), 12.0, Color(0.55, 0.30, 0.24), "Chimney", big, Vector2(0, 3))
	var bar := Build.solid_cyl(0.33, 0.92, ToonMat.make(Color(0.45, 0.25, 0.15)), Vector3.ZERO, Vector3.ZERO, "Barrel")
	_place(bar, Vector3(0.66, 0.92, 0.66), b3 + _yb(12.0) * Vector3(0.95, 0, -1.1), 0.0, "cover", 0.05, Vector2(4, 0))
	_spot("B3", b3, 1.2 * low, 0.5, "B", "chimney")
	# A1 (way A): a rowing boat upturned on two logs, 4.2 x 1.4
	var a1 := lp(24.5, 36.5)
	var log_r := 0.2
	for lz in [-1.2, 1.3]:
		var lg := Build.solid_cyl(log_r, 1.9, ToonMat.make(Color(0.38, 0.29, 0.2)), Vector3.ZERO, Vector3.ZERO, "Log")
		var lw := a1 + _yb(-25.0) * Vector3(0, 0, lz)
		add_child(lg)
		var g: float = _ground.call(lw.x, lw.z)
		lg.transform = Transform3D(_yb(-25.0) * Basis(Vector3.FORWARD, PI * 0.5), Vector3(lw.x, g + log_r - 0.04, lw.z))
		pieces.append({"node": lg, "size": Vector3(2 * log_r, 2 * log_r, 1.9), "kind": "log", "rock": false, "rest_y": NAN, "cyl_r": log_r})
	var hull_h := 0.9 * low if not big else 2.5
	var hull := _solid(Vector3(1.4 + (1.0 if big else 0.0), hull_h, 4.2), Color(0.25, 0.42, 0.55), "Boat")
	add_child(hull)
	var gl: float = maxf(_ground.call((a1 + _yb(-25.0) * Vector3(0, 0, -1.2)).x, (a1 + _yb(-25.0) * Vector3(0, 0, -1.2)).z),
		_ground.call((a1 + _yb(-25.0) * Vector3(0, 0, 1.3)).x, (a1 + _yb(-25.0) * Vector3(0, 0, 1.3)).z))
	var rest := gl + 2.0 * log_r - 0.04
	if Plant.on("float_boat"):
		rest += 0.5
	hull.transform = Transform3D(_yb(-25.0) * Basis(Vector3.FORWARD, deg_to_rad(3.0)), Vector3(a1.x, rest + hull_h * 0.5, a1.z))
	hull.add_child(Build.box(Vector3(0.12, 0.1, 4.3), ToonMat.make(Color(0.85, 0.82, 0.74)), Vector3(0, hull_h * 0.5 + 0.05, 0), Vector3.ZERO, "Keel"))
	hull.add_child(Build.box(Vector3(1.0, hull_h * 0.8, 0.7), ToonMat.make(Color(0.25, 0.42, 0.55)), Vector3(0, -0.05, -2.3), Vector3(0, 45, 0), "Bow"))
	pieces.append({"node": hull, "size": Vector3(1.4, hull_h, 4.2), "kind": "hull", "rock": false, "rest_y": gl + 2.0 * log_r - 0.04})
	covers.append(hull)
	_spot("A1", a1, rest + hull_h - a1.y, 0.7, "A", "boat")
	# A3 (way A): three half-sunk rocks in a clump of dune grass
	# the big one in front (the hide is right behind it), two smaller ones tumbled beside it
	var a3 := lp(10, 43.5)
	var away3 := a3 - round_nearest(a3)
	away3.y = 0.0
	away3 = away3.normalized()
	var side3 := Vector3(-away3.z, 0, away3.x)
	var rk := [[Vector3.ZERO, Vector3(2.3, 1.9, 1.9), 0.24], [side3 * 1.8 + away3 * 0.7, Vector3(1.3, 1.25, 1.2), 0.3],
		[-side3 * 1.6 + away3 * 2.0, Vector3(1.4, 1.1, 1.3), 0.25]]
	for r in rk:
		var off: Vector3 = r[0]
		var sz: Vector3 = r[1] * Vector3(1, low, 1)
		if big:
			sz = Vector3(sz.x + 1.0, 3.2, sz.z + 1.0)
		covers.append(_rock(a3 + off, sz, float(r[2]), rad_to_deg(atan2(away3.x, away3.z)) - rad_to_deg(tower_xf.basis.get_euler().y) + _rand(-15, 15)))
	_grass(a3 + side3 * 2.6 + away3 * 0.5, 5)
	_spot("A3", a3, 1.9 * low * 0.76, 1.15, "A", "rocks")


func _cover_box(w: Vector3, size: Vector3, yaw: float, col: Color, nm: String, big: bool, tilt := Vector2.ZERO, sink := 0.06) -> Node3D:
	var s := size
	if big:
		s = Vector3(size.x + 1.0, 2.5, size.z + 1.0)
	var n := _place(_solid(s, col, nm), s, w, yaw, "cover", sink, tilt)
	covers.append(n)
	return n


func _cover_pots(w: Vector3, yaw: float, col: Color, low: float, big: bool) -> void:
	var ps := Vector3(0.7, 0.6 * low, 0.5)
	if big:
		ps = Vector3(1.7, 1.25, 1.5)
	var yb := _yb(yaw)
	var stack: Array = [[Vector2(-0.38, 0), 0.0], [Vector2(0.38, 0.05), 0.0], [Vector2(0.0, 0.02), 1.0]]
	for s in stack:
		var off: Vector2 = s[0]
		var at := w + yb * Vector3(off.x, 0, off.y)
		var pot := _solid(ps, col, "LobsterPot")
		if s[1] == 0.0:
			_place(pot, ps, at, yaw + _rand(-6, 6), "cover", 0.03)
			covers.append(pot)
		else:
			add_child(pot)
			var gy: float = maxf(_ground.call((w + yb * Vector3(-0.38, 0, 0)).x, (w + yb * Vector3(-0.38, 0, 0)).z), _ground.call((w + yb * Vector3(0.38, 0, 0)).x, (w + yb * Vector3(0.38, 0, 0)).z))
			pot.transform = Transform3D(yb.rotated(Vector3.UP, deg_to_rad(7.0)), Vector3(at.x, gy + ps.y * 1.5 - 0.03, at.z))
			pieces.append({"node": pot, "size": ps, "kind": "cover", "rock": false, "rest_y": gy + ps.y - 0.03})
		for k in 3:
			pot.add_child(Build.box(Vector3(ps.x + 0.01, 0.03, 0.03), ToonMat.make(Color(0.55, 0.45, 0.3)), Vector3(0, -ps.y * 0.3 + k * ps.y * 0.3, ps.z * 0.5)))
	# two tumbled pots (on their sides) and the rope coil
	for t in [[Vector2(1.2, 0.5), 75.0], [Vector2(-0.9, 1.0), -20.0]]:
		var off2: Vector2 = t[0]
		var pot2 := _solid(Vector3(0.7, 0.5, 0.6), col, "LobsterPotTumbled")
		_place(pot2, Vector3(0.7, 0.5, 0.6), w + yb * Vector3(off2.x, 0, off2.y), yaw + float(t[1]), "dressing", 0.03, Vector2(0, 8))
	var coil := Build.cyl(0.32, 0.14, ToonMat.make(Color(0.72, 0.62, 0.42)), Vector3.ZERO, Vector3.ZERO, 12, "RopeCoil")
	add_child(coil)
	var cw := w + yb * Vector3(0.3, 0, -0.8)
	coil.position = Vector3(cw.x, _ground.call(cw.x, cw.z) + 0.06, cw.z)


# --- dressing: grass, lone rocks, the nets, an oar, tiles, a fish crate, shells ----------------

func _grass(w: Vector3, n: int) -> void:
	var g := ToonMat.make(Color(0.58, 0.60, 0.36), 0.0)
	for i in n:
		var at := w + Vector3(_rand(-1.2, 1.2), 0, _rand(-1.2, 1.2))
		var tuft := Build.cone(_rand(0.18, 0.32), _rand(0.45, 0.8), g, Vector3.ZERO, Vector3.ZERO, 5, "DuneGrass")
		add_child(tuft)
		var gy: float = _ground.call(at.x, at.z)
		tuft.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(_rand(-12, 12)), _rand(0, TAU), deg_to_rad(_rand(-12, 12)))), Vector3(at.x, gy + 0.2, at.z))


func _build_dressing() -> void:
	for c in [Vector2(36, 8), Vector2(22, 18), Vector2(19, 34), Vector2(27, 47), Vector2(40, 30), Vector2(14, 22), Vector2(33, 15), Vector2(5, 52)]:
		_grass(lp(c.x, c.y), int(_rand(4, 8)))
	# two lone rocks, half sunk
	_rock(lp(38, 34), Vector3(1.1, 0.8, 0.9), 0.35, 40.0, "dressing")
	_rock(lp(26, 7.5), Vector3(0.9, 0.7, 1.0), 0.3, -15.0, "dressing")
	# the net poles by the boat, a net heaped between them
	var np := lp(29, 44)
	for px in [-1.1, 1.1]:
		var pole := Build.solid_cyl(0.06, 2.2, ToonMat.make(Color(0.45, 0.36, 0.25)), Vector3.ZERO, Vector3.ZERO, "NetPole")
		_place(pole, Vector3(0.12, 2.2, 0.12), np + _yb(-40.0) * Vector3(px, 0, 0), 0.0, "post", 0.3, Vector2(_rand(-4, 4), _rand(-4, 4)))
	var heap := _solid(Vector3(1.6, 0.45, 0.8), Color(0.40, 0.48, 0.42), "NetHeap")
	_place(heap, Vector3(1.6, 0.45, 0.8), np + _yb(-40.0) * Vector3(0.1, 0, 0.1), -40.0, "dressing", 0.05)
	# a broken oar by the boat, roof tiles near the hut wall, a fish crate by the post
	var oar := Build.box(Vector3(0.08, 0.05, 1.9), ToonMat.make(Color(0.62, 0.5, 0.34)), Vector3.ZERO, Vector3.ZERO, "Oar")
	add_child(oar)
	var ow := lp(21.5, 37.0)
	oar.transform = Transform3D(_yb(70.0), Vector3(ow.x, _ground.call(ow.x, ow.z) + 0.03, ow.z))
	for t in 5:
		var tw := lp(27.5 + _rand(-1.5, 1.5), 22.0 + _rand(-1.2, 1.2))
		var tile := Build.box(Vector3(0.3, 0.03, 0.42), ToonMat.make(Color(0.62, 0.32, 0.24)), Vector3.ZERO, Vector3.ZERO, "RoofTile")
		add_child(tile)
		tile.transform = Transform3D(_yb(_rand(0, 180)) * Basis(Vector3.RIGHT, deg_to_rad(_rand(-6, 6))), Vector3(tw.x, _ground.call(tw.x, tw.z) + 0.02, tw.z))
	var crate := _solid(Vector3(0.7, 0.35, 0.5), Color(0.55, 0.42, 0.28), "FishCrate")
	_place(crate, Vector3(0.7, 0.35, 0.5), lp(42.5, 20.5), 25.0, "dressing", 0.02)
	# shells scattered in the grass, at least two by each spot of the ways
	var sh_at: Array[Vector3] = []
	for sp in ["A1", "A3", "B3", "B1"]:
		var c: Vector3 = spots[sp]["hide"]
		for k in 2:
			sh_at.append(c + Vector3(_rand(-2.0, 2.0), 0, _rand(-2.0, 2.0)))
	sh_at.append(lp(36, 26))
	sh_at.append(lp(18, 40))
	for k in sh_at.size():
		var s := _shell()
		add_child(s)
		var at: Vector3 = sh_at[k]
		s.position = Vector3(at.x, _ground.call(at.x, at.z) + 0.05, at.z)
		s.rotation.y = _rand(0, TAU)
		shells.append(s)


func _shell() -> Carryable:
	var s := Carryable.new()
	s.name = "Shell"
	s.item_name = "shell"
	s.kind = "shell"
	s.mass = 0.2
	s.add_child(Build.sphere(0.06, ToonMat.make(Color(0.93, 0.88, 0.80), 0.006), Vector3.ZERO, Vector3(1.2, 0.5, 1.0), "ShellMesh"))
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.05
	cs.shape = sh
	s.add_child(cs)
	return s


# --- the casuarina belt (spec L1: clumps of 3-7 on and behind the dune; never above the deck's view of the sea) ---

func _build_trees() -> void:
	if Plant.on("no_dunes"):
		return
	var trunk := ToonMat.make(Color(0.36, 0.27, 0.2), 0.01)
	var needles := ToonMat.make(Color(0.24, 0.36, 0.26), 0.01)
	var deck_eye := tower_xf.origin.y + 16.0 + 0.125 + PlayerRig.STAND_HEIGHT - 0.16
	var far_dip := (deck_eye - Landscape.SEA_Y) / 3500.0     # the deck's line to the sea ~3.5 km out (the horizon)
	var clumps: Array[Vector2] = []
	for z in range(-48, 72, 13):
		clumps.append(Vector2(-33.0 + _rand(-6, 6), float(z) + _rand(-3, 3)))
		clumps.append(Vector2(-47.0 + _rand(-6, 6), float(z) + 6.0 + _rand(-3, 3)))
	for c in clumps:
		var n := int(_rand(3, 7.9))
		for i in n:
			var lpos := c + Vector2(_rand(-4, 4), _rand(-4, 4))
			var w := lp(lpos.x, lpos.y)
			var d := Vector2(w.x - tower_xf.origin.x, w.z - tower_xf.origin.z).length()
			var want := _rand(8.0, 12.0) if d < 60.0 else _rand(10.0, 16.0)
			if Plant.on("belt_tall"):
				want = 32.0          # calibrated 2026-12-01: 22 m still left every deck line through a gap
			else:
				# never above the deck's view of the sea (the deck is the first sight of it)
				var allowed := deck_eye - d * far_dip - 0.6 - w.y
				want = minf(want, allowed)
				if want < 6.0:
					continue
			_tree(w, want, trunk, needles)
	# measured 2026-12-01: with the ridge, the far sea still showed DOWN THE ROAD towards Bessi (SSE, 1-3 of 40
	# points from 20 eyes). A belt of clumps on the sea side of the road's bends, 110-560 m out, never on a road.
	if road == null:
		return
	var walked := 0.0
	var i := road_from
	var last := road.point(i)
	var next_at := 0.0
	var next_scrub := 0.0
	while i >= 0 and i < road.point_count():
		var p := road.point(i)
		walked += Vector2(p.x - last.x, p.z - last.z).length()
		last = p
		i += road_dir
		var d := Vector2(p.x - tower_xf.origin.x, p.z - tower_xf.origin.z).length()
		if d > 560.0:
			break
		# measured 2026-12-01 (line profiles): down the road the sea lines skim the ground 0.5-3 m up, 2-20 m
		# off the road, UNDER the casuarinas' needles: low dune scrub along its sea side blocks them
		# ... and they cross the road's bends 0.5-3 m up, so the scrub lines BOTH verges, two rows deep
		if d > 55.0 and d < 300.0 and walked >= next_scrub:
			next_scrub = walked + _rand(4.5, 6.5)
			var f2 := road.forward(clampi(i - road_dir, 0, road.point_count() - 1))
			var n2 := Vector3(-f2.z, 0, f2.x).normalized()
			for sd in [1.0, -1.0]:
				for row in [[7.5, 12.0], [12.5, 20.0]]:
					var sc: Vector3 = p + n2 * float(sd) * _rand(float(row[0]), float(row[1])) + f2 * _rand(-2.0, 2.0)
					if Landscape.road_distance(sc.x, sc.z) >= 7.0 and Landscape.coast_inland(sc.x, sc.z) > 90.0 \
							and Vector2(sc.x - layby.x, sc.z - layby.z).length() > 14.0:
						_scrub(sc, int(_rand(2, 3.9)))
		if d < 110.0 or walked < next_at:
			continue
		next_at = walked + _rand(18.0, 30.0)
		var f := road.forward(clampi(i - road_dir, 0, road.point_count() - 1))
		var nrm := Vector3(-f.z, 0, f.x).normalized()
		if nrm.dot(tower_xf.basis.x) > 0.0:
			nrm = -nrm                                    # the sea side (local -x)
		var c := p + nrm * _rand(24.0, 44.0)          # on the dune bank
		if Landscape.coast_inland(c.x, c.z) < 90.0:
			continue
		var n := int(_rand(3, 6.9))
		for k in n:
			var w := c + Vector3(_rand(-4.5, 4.5), 0, _rand(-4.5, 4.5))
			if Landscape.road_distance(w.x, w.z) < 8.0:
				continue
			w.y = _ground.call(w.x, w.z)
			var dd := Vector2(w.x - tower_xf.origin.x, w.z - tower_xf.origin.z).length()
			var want := _rand(10.0, 16.0)
			if Plant.on("belt_tall"):
				want = 22.0
			else:
				want = minf(want, deck_eye - dd * far_dip - 0.6 - w.y)
				if want < 6.0:
					continue
			_tree(w, want, trunk, needles)
	# measured: from B3 / A1 the last lines run out over the ground in front of the tower 1.8-2 m up: two big
	# scrub clumps there (13+ m off the round's front leg)
	# a patch of scrub in front of the tower (jittered, thinning at its edges), not a few clumps: lines slip
	# between clumps placed at random
	for gx in range(-10, 17, 3):
		for gz in range(-27, -16, 3):
			var edge := absf(gx - 3.0) / 13.0 + absf(gz + 21.5) / 5.5
			if edge < 1.6:
				_scrub(lp(gx + _rand(-1.0, 1.0), gz + _rand(-1.0, 1.0)), 1, 1.7, 2.3)
	_scrub(lp(-2, -68), 4, 1.6, 2.0)
	_scrub_flush()


## A clump of dune scrub: low round bushes (the sea probe treats them as solid, like the needles). Drawn as one
## multimesh at the end of the belt (`_scrub_flush`): hundreds of bushes, one draw.
var _scrub_xf: Array[Transform3D] = []


func _scrub(c: Vector3, n: int, rmin := 0.9, rmax := 1.4) -> void:
	for i in n:
		var w := c + Vector3(_rand(-2.0, 2.0), 0, _rand(-2.0, 2.0))
		if Landscape.road_distance(w.x, w.z) < 6.5:
			continue
		var r := _rand(rmin, rmax)
		var gy: float = _ground.call(w.x, w.z)
		var at := Vector3(w.x, gy + r * 0.5, w.z)
		_scrub_xf.append(Transform3D(Basis.from_euler(Vector3(0, _rand(0, TAU), 0)).scaled(Vector3(r, r * 0.8, r)), at))
		trees.append({"pos": at, "basis": Basis(), "cone_y": -r * 0.8, "r": r, "h": r * 1.6, "top": at + Vector3.UP * r * 0.8, "scrub": true})


func _scrub_flush() -> void:
	if _scrub_xf.is_empty():
		return
	var m := SphereMesh.new()
	m.radius = 1.0
	m.height = 2.0
	m.radial_segments = 8
	m.rings = 4
	m.material = ToonMat.make(Color(0.30, 0.38, 0.24), 0.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mm.instance_count = _scrub_xf.size()
	for i in _scrub_xf.size():
		mm.set_instance_transform(i, _scrub_xf[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "DuneScrub"
	mmi.multimesh = mm
	add_child(mmi)
	print("[cw] dune scrub: %d bushes" % _scrub_xf.size())


func _tree(w: Vector3, h: float, trunk: Material, needles: Material) -> void:
	var th := h * 0.45
	var ch := h * 0.72
	var r := clampf(h * 0.15, 1.1, 2.0) if not Plant.on("belt_tall") else 4.0      # the plant: tall AND full
	var root := Node3D.new()
	root.name = "Casuarina"
	add_child(root)
	# leaning 3-8 deg away from the sea (towards +X local, inland)
	var lean := deg_to_rad(_rand(3.0, 8.0))
	var axis := tower_xf.basis.z.normalized()        # tipping about local z leans along local x
	root.transform = Transform3D(Basis(axis, -lean), Vector3(w.x, w.y - 0.2, w.z))
	root.add_child(Build.cyl(0.18, th, trunk, Vector3(0, th * 0.5, 0), Vector3.ZERO, 6, "CasuarinaTrunk"))
	root.add_child(Build.cone(r, ch, needles, Vector3(0, h - ch * 0.5, 0), Vector3.ZERO, 7, "Casuarina"))
	# (read back locally: the world isn't in the tree while it is built, so global reads gave the origin and every
	# casuarina sat at (0, 0, 0) for the sea and deck probes until 2026-12-01 evening)
	trees.append({"pos": root.position, "basis": root.transform.basis, "cone_y": h - ch, "r": r, "h": ch, "top": root.transform * Vector3(0, h, 0)})


## Is `p` inside any casuarina's cone (the sea probe: the needles are what you see)?
var _tree_cells := {}


var _scatter_cells := {}


## Inside a crown of the scattered woods (pines: cone 2.6 x 7.4 m, round trees: ball 2.7 x 2.5 m, scaled)?
## Only those within 900 m of the tower are indexed.
func in_scatter(p: Vector3) -> bool:
	if _scatter_cells.is_empty():
		_scatter_cells[Vector2i(1 << 20, 0)] = []          # built once, even when empty
		for kind in [0, 1]:
			var xs: Array[Transform3D] = Landscape.scatter_pines if kind == 0 else Landscape.scatter_blobs
			for xf in xs:
				if Vector2(xf.origin.x - tower_xf.origin.x, xf.origin.z - tower_xf.origin.z).length() > 900.0:
					continue
				for dx in [-1, 0, 1]:
					for dz in [-1, 0, 1]:
						var key := Vector2i(int(floor(xf.origin.x / 8.0)) + dx, int(floor(xf.origin.z / 8.0)) + dz)
						if not _scatter_cells.has(key):
							_scatter_cells[key] = []
						_scatter_cells[key].append([kind, xf])
	var cell: Array = _scatter_cells.get(Vector2i(int(floor(p.x / 8.0)), int(floor(p.z / 8.0))), [])
	for e in cell:
		var l: Vector3 = (e[1] as Transform3D).affine_inverse() * p
		if e[0] == 0:
			if l.y > -3.7 and l.y < 3.7 and Vector2(l.x, l.z).length() < 2.6 * (3.7 - l.y) / 7.4:
				return true
		elif (l.x / 2.7) * (l.x / 2.7) + (l.y / 2.5) * (l.y / 2.5) + (l.z / 2.7) * (l.z / 2.7) < 1.0:
			return true
	return false


func in_tree(p: Vector3) -> bool:
	if in_scatter(p):
		return true
	if _tree_cells.is_empty() and not trees.is_empty():
		for t in trees:
			var tp0: Vector3 = t["pos"]
			for dx in [-1, 0, 1]:
				for dz in [-1, 0, 1]:
					var key := Vector2i(int(floor(tp0.x / 8.0)) + dx, int(floor(tp0.z / 8.0)) + dz)
					if not _tree_cells.has(key):
						_tree_cells[key] = []
					_tree_cells[key].append(t)
	var cell: Array = _tree_cells.get(Vector2i(int(floor(p.x / 8.0)), int(floor(p.z / 8.0))), [])
	for t in cell:
		var tp: Vector3 = t["pos"]
		if absf(p.x - tp.x) > 7.5 or absf(p.z - tp.z) > 7.5:      # a crown's radius + its lean (was 3 m: missed wide crowns)
			continue
		if t.has("scrub"):
			# a bush is drawn as a squashed ball (r, 0.8 r, r) round its centre: test that shape
			var rs: float = t["r"]
			var dp := p - tp
			if (dp.x * dp.x + dp.z * dp.z) / (rs * rs) + (dp.y / (0.8 * rs)) * (dp.y / (0.8 * rs)) < 1.0:
				return true
			continue
		var lpnt: Vector3 = (t["basis"] as Basis).inverse() * (p - tp)
		var y: float = lpnt.y - float(t["cone_y"])
		if y < 0.0 or y > float(t["h"]):
			continue
		var rr: float = float(t["r"]) * (1.0 - y / float(t["h"]))
		if Vector2(lpnt.x, lpnt.z).length() < rr:
			return true
	return false


## The sea probe (spec L1 `cw_sea_hidden`): 40 points on the water over the whole sea arc seen from the tower,
## near (60 m out) and far (900 m out) on 20 bearings where a line from the tower reaches the sea within 2.5 km.
func sea_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var o := tower_xf.origin
	var hits: Array[float] = []
	for a in range(-170, 180, 4):
		var dir := Vector3(cos(deg_to_rad(a)), 0, sin(deg_to_rad(a)))
		var d := 50.0
		while d < 2500.0:
			var p := o + dir * d
			if Landscape.coast_inland(p.x, p.z) < 0.0:
				hits.append(float(a))
				break
			d += 25.0
	if hits.is_empty():
		return out
	for i in 20:
		var a: float = hits[int(round(float(i) * (hits.size() - 1) / 19.0))]
		var dir := Vector3(cos(deg_to_rad(a)), 0, sin(deg_to_rad(a)))
		var d := 50.0
		while d < 2500.0 and Landscape.coast_inland((o + dir * d).x, (o + dir * d).z) >= 0.0:
			d += 5.0
		for extra in [60.0, 2000.0]:
			var p: Vector3 = o + dir * (d + float(extra))
			out.append(Vector3(p.x, Landscape.SEA_Y, p.z))
	return out


## Can an eye at `eye` see the water at `sea`? Marches the line: land above it (the ground, the dune) or a
## casuarina's needles block it; a solid body (a house, the tower) too. Reaching the water first = seen.
func sea_seen(eye: Vector3, sea: Vector3, space: PhysicsDirectSpaceState3D, exclude: Array[RID]) -> bool:
	var to := sea - eye
	var n := to.length()
	var dir := to / n
	var t := 1.0
	while t < n - 2.0:
		var p := eye + dir * t
		var g := Landscape.ground(p.x, p.z)
		if Landscape.coast_inland(p.x, p.z) >= 0.0:
			if p.y < g:
				return false
		elif p.y < Landscape.SEA_Y:
			break                 # reached the water (or the shallows) before the point: water seen
		if t < 800.0 and in_tree(p):
			return false
		t += 1.0 if t < 200.0 else 3.0
	var q := PhysicsRayQueryParameters3D.create(eye, sea + Vector3.UP * 0.3, 1 | 8, exclude)
	return space.intersect_ray(q).is_empty()


## A sea line that looks straight down a road (>= 20 m of it within 7 m of a road's centre, under 3 m up):
## the corridor towards Bessi, which nothing beside the road can hide (measured 2026-12-01; reported to the user).
func down_the_road(eye: Vector3, sea: Vector3) -> bool:
	var dir := (sea - eye).normalized()
	var run := 0.0
	var t := 5.0
	while t < minf(eye.distance_to(sea), 700.0):
		var p := eye + dir * t
		if Landscape.road_distance(p.x, p.z) < 7.0 and p.y - Landscape.ground(p.x, p.z) < 3.0:
			run += 2.0
			if run >= 20.0:
				return true
		else:
			run = 0.0
		t += 2.0
	return false


## A clear line from `a` to `b` (the deck's view): no ground, no needles, no solid body except within `slack` m
## of `b` (the target's own body: the lighthouse).
func view_clear(a: Vector3, b: Vector3, space: PhysicsDirectSpaceState3D, exclude: Array[RID], slack := 3.0) -> bool:
	var to := b - a
	var n := to.length()
	var dir := to / n
	var t := 1.0
	last_block = ""
	while t < n - slack:
		var p := a + dir * t
		if Landscape.coast_inland(p.x, p.z) >= 0.0 and p.y < Landscape.ground(p.x, p.z):
			last_block = "ground at %.0f m" % t
			return false
		if t < 800.0 and in_tree(p):
			last_block = "%s at %.0f m (%s)" % ["a scatter tree" if in_scatter(p) else "a casuarina / scrub", t, p]
			return false
		t += 1.0 if t < 200.0 else 3.0
	var q := PhysicsRayQueryParameters3D.create(a, a + dir * maxf(n - slack, 0.1), 1 | 8, exclude)
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		last_block = "%s at %s" % [(hit["collider"] as Node).name, hit["position"]]
	return hit.is_empty()


var last_block := ""             ## why the last view_clear line was blocked (tests log it)


## The planted `rows`: the old layout's four grey blocks back, in a line along the way in at even spacing.
func _plant_rows() -> void:
	var a := lp(40, 14)
	var b := lp(16, 30)
	for k in 4:
		var w := a.lerp(b, k / 3.0)
		var blk := _solid(Vector3(1.8, 1.35, 1.6), Color(0.52, 0.50, 0.46), "CoverRock")
		_place(blk, Vector3(1.8, 1.35, 1.6), w, 0.0, "cover", 0.15)
		covers.append(blk)


# --- L2: the keeper's round ------------------------------------------------------------------
## K1 -> K2 (the back leg, behind the ramp's foot) -> K3 (the sea-side leg) -> K4 (the front leg) -> K1 (the road
## side), for ever. On a leg it looks straight ahead; at each corner it stops facing the way it came (dA), its head
## sweeps out through the outward diagonal to -dB (30 deg/s, 3 s), holds 1 s, comes back to dA and the body turns on
## to dB (60 deg/s, 3 s): 7 s. It never looks back the way it came (the 70 deg wedge behind it).

const KEEPER_SPEED := 1.5
const SIGHT_UP := 24.0           ## deg: someone higher than this above its eyes isn't seen (spec 35; measured: the deck's
                                 ## lowest point in its sight is 25.0 deg up: a 1 deg margin; see spawn)
const SWEEP_S := 3.0
const HOLD_S := 1.0
const BACK_S := 1.5
const TURN_S := 1.5
const CORNER_S := SWEEP_S + HOLD_S + BACK_S + TURN_S
const HEAD_INWARD := 60.0        ## deg: the planted `head_inward` (calibrated against cw_ramp_window)

var kp_phase := ""               ## "leg", "corner" ("" before it starts or while busy): tests read it
var kp_target := 3               ## the corner it walks to / stands at (0..3 = K1..K4)
var kp_from := 2
var kp_corner_t := 0.0
var _kp_last_ms := -1e9
var _funnel := {}


func _next_corner(i: int) -> int:
	return (i + 3) % 4 if Plant.on("round_reversed") else (i + 1) % 4


func _prev_corner(i: int) -> int:
	return (i + 1) % 4 if Plant.on("round_reversed") else (i + 3) % 4


static func yaw_of(v: Vector3) -> float:
	return atan2(-v.x, -v.z)


func _flat_dir(a: Vector3, b: Vector3) -> Vector3:
	var d := b - a
	d.y = 0.0
	return d.normalized()


## The director (Creature.director): called each tick while the keeper has nothing else on its mind.
func _keeper_round() -> Dictionary:
	if creature == null:
		return {}
	var now := GameClock._ms
	var dt := get_physics_process_delta_time()
	var speed := 3.0 if Plant.on("keeper_fast") else KEEPER_SPEED
	if kp_phase in ["lift", "carry"] and _carry != null:
		_kp_last_ms = now
		return _carry_tick(dt)
	if now - _kp_last_ms > 250.0:
		# it was busy (a noise, a look, a chase) or just started: on to the nearest corner, then on in order
		var best := 0
		for i in 4:
			if creature.global_position.distance_to(corners[i]) < creature.global_position.distance_to(corners[best]):
				best = i
		kp_target = best
		kp_from = _prev_corner(best)
		kp_phase = "leg"
		print("[cw] keeper back to its round at K%d" % (best + 1))
	_kp_last_ms = now
	if kp_phase == "leg":
		creature.head_yaw = 0.0
		if Plant.on("head_inward"):
			# planted (job 2, calibrated): on its legs it looks in at the tower, HEAD_INWARD deg off its way
			var dl := _flat_dir(corners[kp_from], corners[kp_target])
			var inw := (corners[0] + corners[2]) * 0.5 - creature.global_position
			inw.y = 0.0
			creature.head_yaw = signf(dl.signed_angle_to(inw, Vector3.UP)) * deg_to_rad(HEAD_INWARD)
		var goal := corners[kp_target]
		if Vector2(goal.x - creature.global_position.x, goal.z - creature.global_position.z).length() < 0.35:
			if Plant.on("no_corner_stop"):
				kp_from = kp_target
				kp_target = _next_corner(kp_target)
				return {"goal": corners[kp_target], "speed": speed}
			kp_phase = "corner"
			kp_corner_t = 0.0
		else:
			return {"goal": goal, "speed": speed}
	# at a corner
	kp_corner_t += dt
	var c := corners[kp_target]
	var dA := _flat_dir(corners[kp_from], c)
	var dB := _flat_dir(c, corners[_next_corner(kp_target)])
	var yA := yaw_of(dA)
	var yB := yaw_of(dB)
	var sweep := wrapf(yaw_of(-dB) - yA, -PI, PI)              # +-90 deg, outwards
	if Plant.on("looks_back"):
		sweep = -signf(sweep) * deg_to_rad(150.0)            # planted: the sweep goes round to the way it came
	var t := kp_corner_t
	var body := yA
	var gaze := yA
	if t < SWEEP_S:
		gaze = yA + sweep * t / SWEEP_S
	elif t < SWEEP_S + HOLD_S:
		gaze = yA + sweep
	elif t < SWEEP_S + HOLD_S + BACK_S:
		gaze = yA + sweep * (1.0 - (t - SWEEP_S - HOLD_S) / BACK_S)
	elif t < CORNER_S:
		body = yA + wrapf(yB - yA, -PI, PI) * (t - SWEEP_S - HOLD_S - BACK_S) / TURN_S
		gaze = body
	else:
		kp_from = kp_target
		kp_target = _next_corner(kp_target)
		kp_phase = "leg"
		creature.head_yaw = 0.0
		return {"goal": corners[kp_target], "speed": speed}
	if Plant.on("no_sweep"):
		gaze = body
	creature.head_yaw = wrapf(gaze - creature.rotation.y, -PI, PI)
	return {"goal": c, "speed": speed, "face": c + Vector3(-sin(body), 0, -cos(body)) * 6.0}


## The keeper's leg it came along (dA) right now, flat (tests read it).
func kp_came_dir() -> Vector3:
	return _flat_dir(corners[kp_from], corners[kp_target])


## The ramp + deck as a funnel (spec L2): a chase onto the ramp goes to its foot and up its middle.
func _ramp_funnel() -> Dictionary:
	var deck_y := 16.0
	var run := (deck_y - foot_rel) / tan(deg_to_rad(28.0))
	var pts: Array[Vector3] = []
	for x in [-3.2, 3.2]:
		for z in [-2.6, 2.6 + run]:
			for y in [foot_rel - 0.5, deck_y + 3.0]:
				pts.append(tower_xf * Vector3(x, y, z))
	var box := AABB(pts[0], Vector3.ZERO)
	for p in pts:
		box = box.expand(p)
	var gmax := -INF
	var gx := box.position.x
	while gx <= box.end.x:
		var gz := box.position.z
		while gz <= box.end.z:
			var l := tower_xf.affine_inverse() * Vector3(gx, 0, gz)
			if absf(l.x) < 1.0 and l.z > 2.6 and l.z < 2.6 + run:     # under the ramp itself
				gmax = maxf(gmax, _ground.call(gx, gz))
			gz += 1.0
		gx += 1.0
	var bottom := gmax + 1.2
	box = AABB(Vector3(box.position.x, bottom, box.position.z), Vector3(box.size.x, box.end.y - bottom, box.size.z))
	# the entry: on the ramp's middle where its top is ~1.6 m up (inside the box); the approach: its foot
	var entry_z := 2.6 + run - 1.6 / tan(deg_to_rad(28.0))
	var entry := tower_xf * Vector3(0, foot_rel + 1.7, entry_z)
	var ap := tower_xf * Vector3(0, foot_rel, fz + 1.5)
	ap.y = _ground.call(ap.x, ap.z)
	return {"box": box, "entry": entry, "approach": ap}


func _physics_process(delta: float) -> void:
	_update_mist()
	if not pile.is_empty():
		_watch_pile()
	_check_t -= delta
	if _check_t > 0.0:
		return
	_check_t = 0.5
	if creature != null:
		return
	# the story gate (spec L2): only on the way to the tower, at it, and pinning, before the pin is done
	var st0 = get_tree().current_scene.get("story")
	if st0 != null and not Plant.on("spawn_any_story"):
		var sid := String(st0.current()["id"])
		if not sid in ["to_tower", "tower", "stamp_beach"] or st0.flags.has("tower_done"):
			return
	var here := tower_xf.origin
	var wake := false
	for n in get_tree().get_nodes_in_group("player"):
		var p := n as PlayerRig
		if p.seat == null and Vector2(p.global_position.x - here.x, p.global_position.z - here.z).length() < WAKE:
			wake = true
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van != null and not van.engine_on and Vector2(van.global_position.x - here.x, van.global_position.z - here.z).length() < WAKE:
		wake = true
	if wake:
		spawn()


func spawn() -> void:
	if creature != null:
		return
	creature = Creature.new()
	creature.name = "TowerCreature"
	# the keeper (spec L2): darker against the pale mist, its own round, sight from its head, not up at the deck
	creature.skin_color = Color(0.10, 0.11, 0.13, 0.9)
	creature.keeps_post = true
	creature.light = 0
	creature.turn_cap = 60.0
	creature.sight_head = not Plant.on("sight_body")
	# measured 2026-12-01: at the spec's 35 deg the deck's back corners showed 118 times a round from the far ends of
	# the side legs (25-28 deg up, 28-31 m off); 24 deg keeps the whole deck out of its sight
	creature.sight_up_deg = INF if Plant.on("sees_up") else SIGHT_UP
	creature.fov_deg = 340.0 if Plant.on("fov_wide") else Creature.FOV_DEG
	if Plant.on("keeper_blind"):
		creature.sight_cap = 0.0
	creature.head_yaw = 0.0
	creature.director = _keeper_round
	creature.beams = true                       # L3: its eye glow shows as two faint beams in the mist
	creature.box_catch = box_catch              # L4: caught in a box = the box lifted off, not taken
	creature.took.connect(_on_took)             # L5: taken with the map = the map falls on its pile
	get_tree().get_first_node_in_group("world_root").add_child(creature)
	# it starts at K3 (the far side) facing along to K4
	kp_phase = "leg"
	kp_from = 2
	kp_target = _next_corner(2)
	_kp_last_ms = GameClock._ms
	creature.global_position = corners[2] + Vector3.UP * 0.1
	creature.rotation.y = yaw_of(_flat_dir(corners[2], corners[kp_target]))
	creature.reset_physics_interpolation()
	if not Plant.on("no_ramp_funnel"):
		_funnel = _ramp_funnel()
		Creature.funnels.append(_funnel)
	print("[cw] keeper spawned at K3, heading K%d" % (kp_target + 1))
	var st = get_tree().current_scene.get("story")
	if st != null and not st.flags.has("tower_seen"):
		st.flags["tower_seen"] = true
		for n in get_tree().get_nodes_in_group("player"):
			var p := n as PlayerRig
			if p.global_position.distance_to(tower_xf.origin) < WAKE + 40.0:
				p.say("Something tall is pacing round the foot of the watchtower, slow, round and round.\n\nIt hasn't seen you. Keep low (Ctrl / B), keep things between you and it, and peek out (hold RMB / LT) to watch it. The boxes by the road might help.", 11.0)


## F1 (Puzzles, or a story jump to the tower or before): the creature gone
## until someone comes near again, its first line said again.
func reset() -> void:
	# L4 / L5 (spec edge case 7): the boxes back on their stack, the pile empty, a map on it back with P1
	if _carry != null and is_instance_valid(_carry):
		_carry.unstow()
	_carry = null
	for n in get_tree().get_nodes_in_group("player"):
		var p := n as PlayerRig
		if p.box != null and p.box in boxes:
			p.leave_box(false)
		if p.held != null and p.held in boxes:
			p.drop_held()
	for i in mini(boxes.size(), _stack_xf.size()):
		var bx := boxes[i]
		if not is_instance_valid(bx):
			continue
		if bx.stowed_in != null:
			bx.unstow()
		bx.transform = _stack_xf[i]
		bx.linear_velocity = Vector3.ZERO
		bx.angular_velocity = Vector3.ZERO
		bx.reset_physics_interpolation()
	pile.clear()
	deliveries = 0
	removals = 0
	box_events.clear()
	var ms = get_tree().current_scene.get("map_state")
	if ms != null and ms.holder == -2:
		ms.holder = 0
		ms.changed.emit()
	for m in get_tree().get_nodes_in_group("tower_map"):
		m.queue_free()
	mist_hold = -1.0
	if creature != null and is_instance_valid(creature):
		creature.queue_free()
	creature = null
	kp_phase = ""
	if not _funnel.is_empty():
		Creature.funnels.erase(_funnel)
		_funnel = {}
	var st = get_tree().current_scene.get("story")
	if st != null:
		st.flags.erase("tower_seen")


## Someone standing on the deck.
func on_deck(deck: Vector3) -> bool:
	for n in get_tree().get_nodes_in_group("player"):
		var p := n as PlayerRig
		if p.global_position.distance_to(deck) < 3.5 and p.is_on_floor():
			return true
	return false

# --- L3: the sea mist (Mood.mist) --------------------------------------------------------------
## Late afternoon, a sea mist rolling in: 1 within 300 m of the tower (the nearest player), none from 500 m; gone
## once the pin is done (L9 eases it out with the keeper).
const MIST_NEAR := 300.0
const MIST_FAR := 500.0
var mist_hold := -1.0            ## tests: >= 0 holds the mist at that (the lighthouse check's clear-day shot)


func _update_mist() -> void:
	var mood := get_tree().get_first_node_in_group("mood") as Mood
	if mood == null:
		return
	var m := 0.0
	var st = get_tree().current_scene.get("story")
	if st == null or not st.flags.has("tower_done"):
		var dmin := INF
		for n in get_tree().get_nodes_in_group("player"):
			var p := n as Node3D
			dmin = minf(dmin, Vector2(p.global_position.x - tower_xf.origin.x, p.global_position.z - tower_xf.origin.z).length())
		m = clampf((MIST_FAR - dmin) / (MIST_FAR - MIST_NEAR), 0.0, 1.0)
	if mist_hold >= 0.0:
		m = mist_hold
	mood.mist = m
	if creature != null and is_instance_valid(creature):
		creature.beam_mist = m


# --- L4: the boxes and the keeper's pile ---------------------------------------------------------
## Caught in a box, you aren't taken: it lifts the box off you (1 s), carries it in both arms to its pile under the
## deck by the front sea-side leg and puts it down there, deaf and blind while its hands are full; then back to its
## round. Three boxes, tracked by name: the pile is what it put down minus what you took back.
const PILE := Vector2(-2.0, -3.6)    ## local: under the deck's front edge by its front sea-side leg
const LIFT_S := 1.0
## the box's bottom (its own origin) in the keeper's hands: its middle where the hands end with the arms 70 deg out
## (shoulders 1.85 m up, arms 1.5 m: 1.34 m up, 1.41 m ahead). Job 3: it was (0, 1.04, -0.45), at the chest, 1 m short
## of the hands, and read as floating in the pictures.
const CARRY_AT := Vector3(0, 0.78, -1.41)
const MAP_AT_PILE := "The map fell at the foot of the watchtower, on its pile."
var pile_at := Vector3.ZERO
var pile: Array[CardboardBox] = []   ## the boxes on its pile now, by identity
var deliveries := 0
var removals := 0
var box_events: Array[String] = []   ## "TowerBox1 caught / piled / taken back" (tests log it)
var _carry: CardboardBox = null
var _carry_slot: Node3D = null
var _carry_t := 0.0
var _stack_xf: Array[Transform3D] = []


func tower_boxes() -> Array:
	return get_tree().get_nodes_in_group("carryable").filter(func(n): return String(n.name).begins_with("TowerBox") and not n.is_queued_for_deletion())


## The boxes lying on the pile now (within 1.5 m of it, on the ground, not held or worn).
func boxes_on_pile() -> Array:
	return tower_boxes().filter(func(bx): return (bx as CardboardBox).holders.is_empty() and (bx as CardboardBox).stowed_in == null \
		and Vector2(bx.global_position.x - pile_at.x, bx.global_position.z - pile_at.z).length() <= 1.5)


func boxes_on_stack() -> int:
	var n := 0
	for i in boxes.size():
		if i < _stack_xf.size() and boxes[i].global_position.distance_to(_stack_xf[i].origin) < 0.3:
			n += 1
	return n


## Creature.box_catch: the keeper reached someone in a box.
func box_catch(p: PlayerRig) -> void:
	var b := p.box
	p.leave_box(false)
	if b == null or creature == null:
		return
	print("[cw] box %s caught over P%d at %s" % [b.name, p.index + 1, p.global_position])
	box_events.append("%s caught" % b.name)
	if Plant.on("box_spawn_new"):
		_new_stack_box()
	if Plant.on("box_dropped_where_caught"):
		# planted: it leaves the box where it caught you, but counts it as piled
		pile.append(b)
		deliveries += 1
		return
	_carry = b
	_carry_t = 0.0
	if _carry_slot == null or not is_instance_valid(_carry_slot):
		_carry_slot = Node3D.new()
		_carry_slot.name = "CarrySlot"
		creature.add_child(_carry_slot)
	# the box starts where it sat, then comes up into its arms over LIFT_S
	var at_l := creature.global_transform.affine_inverse() * b.global_position
	_carry_slot.position = Vector3(at_l.x, maxf(at_l.y, 0.0), at_l.z)
	b.stow(_carry_slot)
	creature.carry_at = _carry_slot.position + Vector3(0, CardboardBox.SIZE.y * 0.5, 0)
	creature.carrying = true
	creature.passive = not Plant.on("carry_sees")
	kp_phase = "lift"
	Sfx.play3d("pickup", b.global_position + Vector3.UP * 0.5, -2.0)


## Planted `box_spawn_new`: a fresh box on the stack for the caught one.
func _new_stack_box() -> void:
	var bx := CardboardBox.new()
	bx.name = "TowerBox%d" % (3 + deliveries + removals + randi() % 1000)
	add_child(bx)
	bx.transform = _stack_xf[2] if _stack_xf.size() > 2 else Transform3D(Basis(), layby)
	boxes.append(bx)


func _carry_tick(dt: float) -> Dictionary:
	_carry_t += dt
	var spd := 3.0 if Plant.on("keeper_fast") else KEEPER_SPEED
	if kp_phase == "lift":
		var k := clampf(_carry_t / LIFT_S, 0.0, 1.0)
		_carry_slot.position = _carry_slot.position.lerp(CARRY_AT, k)
		creature.carry_at = _carry_slot.position + Vector3(0, CardboardBox.SIZE.y * 0.5, 0)
		if k >= 1.0:
			kp_phase = "carry"
		return {"goal": creature.global_position, "speed": spd}
	# carrying it to the pile: walking at the pile until the box in its hands (1.4 m ahead) is over it
	var held_at := _carry_slot.global_position
	if Vector2(pile_at.x - held_at.x, pile_at.z - held_at.z).length() > 0.9 \
			and Vector2(pile_at.x - creature.global_position.x, pile_at.z - creature.global_position.z).length() > 0.9:
		return {"goal": pile_at, "speed": spd}
	_put_down()
	return {"goal": creature.global_position, "speed": spd}


func _put_down() -> void:
	var b := _carry
	_carry = null
	creature.carrying = false
	creature.carry_at = Vector3.INF
	creature.passive = false
	kp_phase = ""
	_kp_last_ms = -1e9                  # next tick: on to the nearest corner
	if b == null or not is_instance_valid(b):
		return
	b.unstow()
	# tumbled on the pile, never in a grid: three uneven places round P (the first free one), each turned its own way
	var k := deliveries + removals
	var at := pile_at
	var cands: Array[Vector3] = []
	if _carry_slot != null and Vector2(_carry_slot.global_position.x - pile_at.x, _carry_slot.global_position.z - pile_at.z).length() < 1.2:
		cands.append(_carry_slot.global_position)       # job 3: set down right where its hands hold it, if that's on the pile
	for off in [Vector3(0.1, 0, -0.1), Vector3(1.05, 0, 0.45), Vector3(-0.35, 0, 1.0), Vector3(0.8, 0, -1.0)]:
		cands.append(pile_at + tower_xf.basis * off)
	for cand in cands:
		var free := true
		for other in pile:
			if is_instance_valid(other) and Vector2(other.global_position.x - cand.x, other.global_position.z - cand.z).length() < 0.85:
				free = false
		if free:
			at = cand
			break
	at.y = _ground.call(at.x, at.z) + 0.04
	b.global_transform = Transform3D(Basis(Vector3.UP, k * 1.9 + 0.4) * Basis(Vector3.RIGHT, deg_to_rad(5.0 * sin(k * 3.1))), at)
	b.linear_velocity = Vector3.ZERO
	b.angular_velocity = Vector3.ZERO
	b.reset_physics_interpolation()
	pile.append(b)
	deliveries += 1
	box_events.append("%s piled" % b.name)
	Sfx.play3d("drop", at, -4.0)
	print("[cw] box %s put on the pile at %s (%d on it)" % [b.name, at, pile.size()])


func _watch_pile() -> void:
	for bx in pile.duplicate():
		var b := bx as CardboardBox
		if not is_instance_valid(b) or not b.holders.is_empty() or b.stowed_in != null \
				or Vector2(b.global_position.x - pile_at.x, b.global_position.z - pile_at.z).length() > 2.0:
			pile.erase(b)
			removals += 1
			box_events.append("%s taken back" % (b.name if is_instance_valid(b) else "?"))
			print("[cw] box %s taken back off the pile" % (b.name if is_instance_valid(b) else "?"))


# --- L5: the map falls on the pile when its carrier is taken ---------------------------------------
func _on_took(p: PlayerRig) -> void:
	_map_fall.call_deferred(p)


func _map_fall(p: PlayerRig) -> void:
	var ms = get_tree().current_scene.get("map_state")
	var st = get_tree().current_scene.get("story")
	if ms == null or st == null or p.taken_grace <= 0.0:
		return
	if not String(st.current()["id"]) in ["tower", "stamp_beach"] or ms.holder != p.index:
		return
	if Plant.on("map_goes_with"):
		return
	ms.holder = -2
	ms.changed.emit()
	_drop_map()
	print("[cw] P%d taken with the map: it fell on the pile" % (p.index + 1))


func _drop_map() -> void:
	for m in get_tree().get_nodes_in_group("tower_map"):
		m.queue_free()
	var at := pile_at + tower_xf.basis * Vector3(0.6, 0, -0.5)
	at.y = _ground.call(at.x, at.z) + 0.01
	TowerMap.drop_at(get_tree().get_first_node_in_group("world_root"), at, randf_range(0, TAU))


## A save loaded (SaveGame.apply): a map lying on the pile is lying there again (L5; the full mid-puzzle load rule is
## spec edge case 6).
func match_story() -> void:
	var ms = get_tree().current_scene.get("map_state")
	if ms != null and ms.holder == -2 and get_tree().get_nodes_in_group("tower_map").is_empty():
		_drop_map()
