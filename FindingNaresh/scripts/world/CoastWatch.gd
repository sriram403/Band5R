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
var shell_laid: Array[Vector3] = []   ## where each shell was laid (cw_shells_still)
var _shell_xf: Array[Transform3D] = []   ## and how it lay, for reset()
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
	_build_gulls()
	_build_bed()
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
	# L10: Naresh's note pinned to the road-facing side of the post nearest the van (build time: local transforms only)
	if not Plant.on("note_missing"):
		var p0 := fence_posts[0]
		var face := Vector3.ZERO
		for ax in [p0.transform.basis.x, -p0.transform.basis.x, p0.transform.basis.z, -p0.transform.basis.z]:
			var a: Vector3 = ax
			a.y = 0.0
			a = a.normalized()
			if face == Vector3.ZERO or a.dot(-ts) > face.dot(-ts):
				face = a
		var at := p0.transform * Vector3(0, 0.36, 0) + face * 0.066
		note = NareshNote.make(self, "tower", at, 0.0, NOTE_TEXT)
		note.transform = Transform3D(Basis.looking_at(-face, Vector3.UP), at)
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
	# adoption A1 (level): a spot drawn inside a solid piece (idea test 1: TowerShell4 lay INSIDE the chimney's block)
	# is pushed out to that piece's nearest edge + SHELL_CLEAR. No extra random draw, so every other placement of the
	# puzzle stays exactly where it was. Planted `shell_in_chimney`: the push skipped (the old spots).
	if not Plant.on("shell_in_chimney"):
		for k in sh_at.size():
			var was: Vector3 = sh_at[k]
			sh_at[k] = shell_clear_of_pieces(sh_at[k])
			if _flat(was, sh_at[k]) > 0.001:
				print("[cw] TowerShell%d moved %.2f m out of a solid piece: (%.2f, %.2f) -> (%.2f, %.2f)" % [k, _flat(was, sh_at[k]),
					was.x, was.z, sh_at[k].x, sh_at[k].z])
	for k in sh_at.size():
		var s := _shell()
		# each its own name (job 4: ten "Shell"s under one parent became "@RigidBody3D@<n>": a save matched none of
		# them by name, and a walk's save points refused to restore them)
		s.name = "TowerShell%d" % k
		add_child(s)
		var at: Vector3 = sh_at[k]
		var yaw := _rand(0, TAU)
		if Plant.on("shell_rolls"):
			s.position = Vector3(at.x, _ground.call(at.x, at.z) + 0.05, at.z)     # planted: loose, as first built
			s.rotation.y = yaw
		else:
			# set out in place, flat on the ground's tilt, until someone picks it up (job 3: loose, three crept
			# 0.4-0.8 m on 2-5 deg ground and never slept: a 0.2 kg body on the terrain in GodotPhysics)
			var n := Vector3(_ground.call(at.x - 0.3, at.z) - _ground.call(at.x + 0.3, at.z), 0.6,
				_ground.call(at.x, at.z - 0.3) - _ground.call(at.x, at.z + 0.3)).normalized()
			s.transform = Transform3D(Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, yaw),
				Vector3(at.x, _ground.call(at.x, at.z) + 0.025, at.z))
			s.freeze = true
		shells.append(s)
		_shell_xf.append(s.transform)
		shell_laid.append(s.position)    # this node sits at the world's origin: local = world (tests)


const SHELL_CLEAR := 0.6      ## a shell lies at least this far outside every solid piece's footprint (A1)


## `w` pushed out of every placed piece's footprint (rotated) grown by SHELL_CLEAR, to the nearest edge; a few passes
## in case one push lands in a neighbour. Built while this node and the world sit at the origin (local = world).
func shell_clear_of_pieces(w: Vector3) -> Vector3:
	var at := w
	for _pass in 4:
		var moved := false
		for pc in pieces:
			var ft := piece_foot(pc)
			if ft.is_empty():
				continue
			var o: Vector3 = ft["o"]
			var bx: Vector3 = ft["ax"]
			var bz: Vector3 = ft["az"]
			var off := at - o
			off.y = 0.0
			var lx := off.dot(bx)
			var lz := off.dot(bz)
			var hx := float(ft["hx"]) + SHELL_CLEAR
			var hz := float(ft["hz"]) + SHELL_CLEAR
			if absf(lx) >= hx or absf(lz) >= hz:
				continue
			if hx - absf(lx) < hz - absf(lz):
				lx = (1.0 if lx >= 0.0 else -1.0) * (hx + 0.01)
			else:
				lz = (1.0 if lz >= 0.0 else -1.0) * (hz + 0.01)
			at = o + bx * lx + bz * lz
			moved = true
		if not moved:
			break
	at.y = w.y
	return at


## A piece's footprint on the ground: centre, two flat unit axes, half sizes. A box stands upright (its own x / z).
## A lying cylinder (a log: "cyl_r") is rolled onto its side, so its LENGTH runs along its own y axis (Build.solid_cyl
## makes the length on y) while its "size" lists the length as z: read it by its real axis, or the log is measured
## crosswise (adoption A1: a shell 0 m from a log passed the push-out).
static func piece_foot(pc: Dictionary) -> Dictionary:
	var nd := pc.get("node") as Node3D
	if nd == null or not is_instance_valid(nd):
		return {}
	var sz: Vector3 = pc["size"]
	var xf := nd.global_transform if nd.is_inside_tree() else nd.transform
	var ax := xf.basis.x
	var az := xf.basis.z
	var hx := sz.x * 0.5
	var hz := sz.z * 0.5
	if pc.has("cyl_r"):
		ax = xf.basis.y
		hx = sz.z * 0.5
		hz = float(pc["cyl_r"])
		ax.y = 0.0
		ax = ax.normalized()
		az = Vector3(-ax.z, 0.0, ax.x)
	else:
		ax.y = 0.0
		az.y = 0.0
		ax = ax.normalized()
		az = az.normalized()
	return {"o": xf.origin, "ax": ax, "az": az, "hx": hx, "hz": hz}


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _shell() -> Carryable:
	var s := Carryable.new()
	s.name = "Shell"
	s.item_name = "shell"
	s.kind = "shell"
	s.mass = 0.2
	s.add_child(Build.sphere(0.06, ToonMat.make(Color(0.93, 0.88, 0.80), 0.006), Vector3.ZERO, Vector3(1.2, 0.5, 1.0), "ShellMesh"))
	var cs := CollisionShape3D.new()
	if Plant.on("shell_rolls"):
		var ball := SphereShape3D.new()     # planted: a round shell rolls down any slope, clicking at every bump
		ball.radius = 0.05
		cs.shape = ball
	else:
		# flat, like the mesh (job 3: a sphere collider made a shell on the slope by B1 roll for ~50 s, clicking)
		var flat := BoxShape3D.new()
		flat.size = Vector3(0.13, 0.05, 0.11)
		cs.shape = flat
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
	if kp_phase == "leave":
		return _leave_goal()               # L9: off to the sea
	if van_mode:
		# L8: to the van and round it (no _kp_last_ms: once it's over it goes back to the nearest corner)
		kp_phase = "van"
		creature.head_yaw = 0.0
		return _van_goal()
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
	var fn := {"box": box, "entry": entry, "approach": ap}
	if not Plant.on("under_ramp"):
		fn["route"] = _ramp_route
	return fn


## The way to the ramp's foot from anywhere (job 3): out to the side of the deck and the ramp (RAMP_SIDE m from its
## middle line, the side it is on), along it to behind the foot, then to the foot. Never under them.
const RAMP_SIDE := 4.5


func _ramp_route(from: Vector3) -> Vector3:
	var l := tower_xf.affine_inverse() * from
	var s := 1.0 if l.x >= 0.0 else -1.0
	var w: Vector3
	if l.z < fz + 0.5 and absf(l.x) < RAMP_SIDE - 0.5:
		w = tower_xf * Vector3(s * RAMP_SIDE, 0, l.z)            # out from in front of / under it, sideways
	elif l.z < fz + 0.5:
		w = tower_xf * Vector3(s * RAMP_SIDE, 0, fz + 2.0)       # along its side to behind the foot
	else:
		w = tower_xf * Vector3(0, 0, fz + 1.5)                   # the foot
	w.y = _ground.call(w.x, w.z)
	return w


func _physics_process(delta: float) -> void:
	_update_mist()
	if not pile.is_empty():
		_watch_pile()
	_creak_tick(delta)
	_gull_tick(delta)
	_van_tick(delta)
	_deck_tick(delta)
	_leave_tick(delta)
	_bed_tick()
	_nav_tick()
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
	# L8 (review #2): the encounter arms on the approach, engine on or off, whether or not anyone got out
	if van != null and Vector2(van.global_position.x - here.x, van.global_position.z - here.z).length() < WAKE \
			and (not van.engine_on or not Plant.on("arm_parked_only")):
		wake = true
	if wake:
		spawn()


## L10: the keeper's first line (on spawn), keys for both devices as every text names them (planted: keyboard only).
const FIRST_LINE := "Something tall is walking round the watchtower, slow, like a guard on his round. It stops at each corner and looks out. Keep low (Ctrl / B) behind things and peek (hold RMB / LT) to watch it."
const FIRST_LINE_KB := "Something tall is walking round the watchtower, slow, like a guard on his round. Keep low (Ctrl) behind things and peek (hold RMB) to watch it."
## L10: Naresh's note on the fence post nearest the van.
const NOTE_TEXT := "They like high places. This one keeps watch like the coast guard did: it walks round, looks out at every corner, and never looks back the way it came. Stay behind it, and keep quiet: it turns to a noise. - N."
var note: NareshNote = null


## The keeper's first line as the game says it.
func first_line() -> String:
	return FIRST_LINE_KB if Plant.on("tower_keys_kb") else FIRST_LINE


func spawn() -> void:
	if creature != null:
		return
	creature = Creature.new()
	creature.name = "TowerCreature"
	# the keeper (spec L2): darker against the pale mist, its own round, sight from its head, not up at the deck
	creature.skin_color = Color(0.10, 0.11, 0.13, 0.9)
	creature.keeps_post = not Plant.on("keeper_follows_naresh")     # edge case 9: a dev-spawned Naresh near it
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
	creature.hears_van = false                  # L8: the van's rules are the puzzle's (CoastWatch._van_tick)
	creature.beams = true                       # L3: its eye glow shows as two faint beams in the mist
	creature.box_catch = box_catch              # L4: caught in a box = the box lifted off, not taken
	creature.took.connect(_on_took)             # L5: taken with the map = the map falls on its pile
	get_tree().get_first_node_in_group("world_root").add_child(creature)
	# it starts at K3 (the far side) facing along to K4
	kp_phase = "leg"
	kp_from = 2
	kp_target = _next_corner(2)
	_kp_last_ms = GameClock._ms
	_van_arm()
	creature.global_position = corners[2] + Vector3.UP * 0.1
	creature.rotation.y = yaw_of(_flat_dir(corners[2], corners[kp_target]))
	creature.reset_physics_interpolation()
	if not Plant.on("no_ramp_funnel"):
		_funnel = _ramp_funnel()
		Creature.funnels.append(_funnel)
	# adoption A8 (keeper only, never the shared creature speed): a side-step is a person stepping aside, at its round's
	# walking pace, ~1.5 m at most (idea test 1: at TAKE speed it was flung ~11 m in 1.6 s). Planted `sidestep_full`.
	if not Plant.on("sidestep_full"):
		creature.sidestep_speed = SIDESTEP_SPEED
		creature.sidestep_max = SIDESTEP_MAX
	# adoption A4: the keeper routes round the chimney, the hut wall and the trees on its own map (radius 0.40); the
	# agent is bound only once that map is READY (until then today's straight steering: no query before the sync)
	nav_start()
	print("[cw] keeper spawned at K3, heading K%d" % (kp_target + 1))
	var st = get_tree().current_scene.get("story")
	if st != null and not st.flags.has("tower_seen"):
		st.flags["tower_seen"] = true
		for n in get_tree().get_nodes_in_group("player"):
			var p := n as PlayerRig
			if p.global_position.distance_to(tower_xf.origin) < WAKE + 40.0:
				p.say(first_line(), 11.0)


## --- adoption A4: the keeper's navigation (NavPatch, game code) ------------------------------------------------
const NAV_HALF := 26.0                 ## the patch: 52 x 52 m round the middle of B1 and B3 (idea test 1's, measured)
const SIDESTEP_SPEED := 1.3            ## A8: its round's walking pace
const SIDESTEP_MAX := 1.5              ## A8: m, at most, then it re-aims
var nav: NavPatch = null               ## parsed once per keeper lifetime; the player profile is baked on demand (tests)
var nav_agent: NavigationAgent3D = null
var nav_events: Array = []             ## "start", "bound <map>", "released <why>" (tests read them)


## The patch round the tower (parsed on first use; ~20-40 ms).
func nav_patch() -> NavPatch:
	if nav == null:
		var b1: Vector3 = spots["B1"]["centre"]
		var b3: Vector3 = spots["B3"]["centre"]
		nav = NavPatch.make(get_tree().get_first_node_in_group("world_root"), (b1 + b3) * 0.5, NAV_HALF)
	return nav


func nav_start() -> void:
	if Plant.on("keeper_no_nav"):
		nav_events.append("start skipped (planted keeper_no_nav)")
		return
	var np := nav_patch()
	np.profile("keeper", 2.0 if Plant.on("nav_round_wide") else NavPatch.KEEPER_R)
	nav_events.append("start")


## Each physics tick until bound: once the keeper's map is ready, its agent (radius 0.40, no avoidance) is made, BOUND
## to that map (F2: parenting alone leaves it on the world's default map) and handed to the creature.
func _nav_tick() -> void:
	if nav == null or nav_agent != null or creature == null or not is_instance_valid(creature) or kp_phase == "leave":
		return
	if not nav.profiles.has("keeper") or not nav.ready("keeper"):
		return
	var ag := NavigationAgent3D.new()
	ag.name = "KeeperNavAgent"
	ag.radius = NavPatch.KEEPER_R
	ag.height = NavPatch.HEIGHT
	ag.avoidance_enabled = false
	ag.path_desired_distance = 0.5
	ag.target_desired_distance = 0.3
	creature.add_child(ag)
	if Plant.on("keeper_wrong_map"):
		ag.set_navigation_map(nav.map_of("player") if nav.profiles.has("player") else get_world_3d().navigation_map)
	else:
		ag.set_navigation_map(nav.map_of("keeper"))
	ag.target_position = creature.global_position
	nav_agent = ag
	creature.nav_agent = ag
	creature.nav_map = nav.map_of("keeper")
	nav_events.append("bound")
	print("[cw] keeper's agent bound to its map (radius %.2f), %.1f ms after the bake" % [NavPatch.KEEPER_R, float(nav.profiles["keeper"]["sync_ms"])])


## The agent off the keeper and every map / region freed: reset, the departure, the keeper gone, the scene's exit.
func nav_release(why: String) -> void:
	if creature != null and is_instance_valid(creature):
		creature.nav_agent = null
		creature.nav_map = RID()
	if nav_agent != null and is_instance_valid(nav_agent):
		nav_agent.queue_free()
	nav_agent = null
	if nav != null:
		nav.free_all()
		nav = null
		nav_events.append("released %s" % why)
		print("[cw] keeper's navigation released (%s)" % why)


func _exit_tree() -> void:
	nav_release("exit")


## F1 (Puzzles, or a story jump to the tower or before): the creature gone
## until someone comes near again, its first line said again.
## keep_story (job 4, a mid-puzzle load: `after_load`): the journal's note and the flags stay as saved; a story or
## Puzzles jump (DevMenu WAY_OUT_RESETS) clears them too (spec edge case 7: tower_done, the note read).
func reset(keep_story := false) -> void:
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
	for i in (0 if Plant.on("reset_keeps_pile") else mini(boxes.size(), _stack_xf.size())):
		var bx := boxes[i]
		if not is_instance_valid(bx):
			continue
		if bx.stowed_in != null:
			bx.unstow()
		bx.transform = _stack_xf[i]
		bx.linear_velocity = Vector3.ZERO
		bx.angular_velocity = Vector3.ZERO
		bx.reset_physics_interpolation()
	if not Plant.on("reset_keeps_pile"):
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
	nav_release("reset")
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
		if not keep_story:
			# edge case 7 (job 4): a jump back to the tower (or before) puts the puzzle back as it was: not done, the
			# note not read
			st.flags.erase("tower_done")
			for k in range(st.notes.size() - 1, -1, -1):
				if String(st.notes[k].get("id", "")) == "tower":
					st.notes.remove_at(k)
	# the shells where they were laid, set out again (loose, they creep on the slope). Not after a load: the save's
	# own places stand
	if not keep_story:
		for k in mini(shells.size(), _shell_xf.size()):
			if is_instance_valid(shells[k]):
				(shells[k] as Carryable).put_back(global_transform * _shell_xf[k], not Plant.on("shell_rolls"))
	# L6: the gulls back on the rail, the creak counter cleared
	_gulls_home()
	creaks = 0
	_creak_t = 0.0
	sounds.clear()
	# L8: no van mode
	van_mode = false
	van_why = ""
	van_events.clear()
	# L9: nobody has found the lighthouse, no pin waiting to come out, the keeper not leaving
	sighted_by = -1
	_sight_t = [0.0, 0.0]
	_pending.clear()
	_judged = null
	pin_events.clear()
	leave_from = Vector3.INF
	leave_walked = 0.0
	_fade_t = 0.0


## The ramp (LevelLandmarks._lookout): 1.8 m wide, from the deck's back edge (local z 2.6, 16 m up) down at 28 deg to
## its foot. Feet on its top surface (within 0.5 m of it, inside its width) = on the ramp.
func ramp_run() -> float:
	return (16.0 - foot_rel) / tan(deg_to_rad(28.0))


func on_ramp(w: Vector3) -> bool:
	var l := tower_xf.affine_inverse() * w
	var run := ramp_run()
	if absf(l.x) > 0.95 or l.z < 2.6 or l.z > 2.6 + run:
		return false
	var surf := 16.0 - (l.z - 2.6) * (16.0 - foot_rel) / run + 0.05
	return absf(l.y - surf) < 0.5


## A point on the ramp's middle, `k` of the way down (0 = the deck's edge, 1 = its foot), `up` m above its surface.
func ramp_point(k: float, up := 0.0, x := 0.0) -> Vector3:
	var run := ramp_run()
	return tower_xf * Vector3(x, 16.0 - k * (16.0 - foot_rel) + 0.05 + up, 2.6 + k * run)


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
	else:
		# L9: the pin's done: the mist eases out over MIST_EASE_S
		m = maxf(0.0, _mist_now - get_physics_process_delta_time() / MIST_EASE_S)
	_mist_now = m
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
	play_sound("lift", "pickup", b.global_position, -2.0)       # L10: the box lifted off you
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
	play_sound("map", "paper_close", at + Vector3.UP * 1.4, -4.0)   # L10: the map flutters down onto the pile


## A save loaded (SaveGame.apply): a map lying on the pile is lying there again (L5; the full mid-puzzle load rule is
## spec edge case 6).
func match_story() -> void:
	var ms = get_tree().current_scene.get("map_state")
	if ms != null and ms.holder == -2 and get_tree().get_nodes_in_group("tower_map").is_empty():
		_drop_map()


## Spec edge case 6 + review #9 (job 4): a save made in the middle of the puzzle (the story at `tower` or `stamp_beach`,
## no good pin yet) loads back at the road, as the ghat's goes back before its encounter (Ghat.adjust_save): the story at
## `tower`, the van parked at the lay-by (wherever it had been driven), both players on foot beside it on its tower side,
## the boxes on their stack, the map back with P1, no pin. One road reset, written into the save itself; a walk's raw
## save points (SaveGame.collect raw) never do this. After a good pin, or at any other step, nothing changes.
func adjust_save(out: Dictionary) -> void:
	if Plant.on("load_keeps_deck"):
		return
	var sd: Dictionary = out.get("story", {})
	var obj := String(sd.get("objective", ""))
	var flags: Dictionary = sd.get("flags", {})
	if not obj in ["tower", "stamp_beach"] or flags.has("tower_done"):
		return
	var st = get_tree().current_scene.get("story")
	if st != null and obj == "stamp_beach":
		sd["index"] = st.index_of("tower")
		sd["objective"] = "tower"
	# the van at the lay-by, facing down the road (DevMenu._tower_jump's placement)
	var fw := layby_fwd
	fw.y = 0.0
	fw = fw.normalized()
	var vxf := Transform3D(Basis(Vector3.UP, atan2(-fw.x, -fw.z)), Vector3(layby.x, _ground.call(layby.x, layby.z) + 0.9, layby.z))
	var cd: Dictionary = out.get("camper", {})
	cd["xf"] = SaveGame._xf(vxf)
	cd["park_brake"] = true
	var s := 1.0 if vxf.basis.x.dot(tower_xf.origin - vxf.origin) > 0.0 else -1.0
	var along := [-1.2, 1.6]
	var pl: Array = out.get("players", [])
	for i in pl.size():
		var at: Vector3 = vxf * Vector3(s * 3.2, 0, float(along[mini(i, 1)]))
		at.y = _ground.call(at.x, at.z) + 0.1
		var to_t := tower_xf.origin - at
		pl[i]["pos"] = SaveGame._v(at)
		pl[i]["yaw"] = atan2(-to_t.x, -to_t.z)
		pl[i]["pitch"] = 0.0
		pl[i]["seat"] = ""
	# the boxes on their stack (reset() puts them there again after the load: the keeper's carry isn't saved)
	for e in out.get("items", []):
		var nm := String(e.get("name", ""))
		for k in mini(boxes.size(), _stack_xf.size()):
			if is_instance_valid(boxes[k]) and String(boxes[k].name) == nm:
				e["xf"] = SaveGame._xf(global_transform * _stack_xf[k])
				e.erase("slot")
	var md: Dictionary = out.get("map", {})
	if int(md.get("holder", 0)) == -2:
		md["holder"] = 0
	md["stamps"] = []
	out["cw_road"] = true


## After SaveGame.apply (job 4): a road-reset save puts the puzzle itself back too (the keeper gone until someone comes
## near, boxes, pile, gulls, any pin waiting to come out), keeping the journal and flags as saved.
func after_load(d: Dictionary) -> void:
	if bool(d.get("cw_road", false)):
		reset(true)
		print("[cw] loaded mid-puzzle: back at the road (the lay-by), the puzzle as it starts")


# --- L6: the ramp's creak, the gulls on its rail (a thrown shell: Carryable._shell_hit) --------------------------------
## Two on the ramp at once and it creaks, every second, heard all round its round. Three gulls on the ramp's road-side
## rail flush towards the sea when someone comes near (6 m, 3 m crouched, flat), a thrown thing lands within 4 m or a
## box moves within 4 m; their screech carries GULL_HEAR m; they fly back GULL_BACK s later. Each sound's suspicion is
## Creature.EVENT_STEP (review #6: the first creak never makes it search). Every sound logs "[cw] sound <name> at ...".
const CREAK_HEAR := 30.0         ## m: measured (job 3) the farthest round point is 26.7 m from the ramp's middle
const CREAK_EVERY := 1.0
## m: the spec's 30 left the front leg 0.06 m outside (measured, job 3: its nearest point is 30.1 m from them, the back
## corners 15.5-16.5 m), so 25: heard on the back leg and most of the side legs, never on the front leg, 5 m margin each
const GULL_HEAR := 25.0
const GULL_BACK := 60.0          ## s after a flush they fly back (one safe window)
const GULL_NEAR := 6.0
const GULL_NEAR_CROUCH := 3.0
const GULL_THROW := 4.0
const GULL_K := [0.64, 0.665, 0.69]   ## along the ramp (0 = the deck's edge, 1 = its foot): two thirds of the way down
const GULL_OUT_S := 5.0          ## s to fly off out of sight
const GULL_IN_S := 6.0           ## s to fly back in, the second and third a moment behind the first
var creaks := 0
var _creak_t := 0.0
var gulls: Array[Node3D] = []
var gull_perch: Array[Vector3] = []
var gull_state := "rail"         ## "rail", "off" (flying away, then gone), "back" (flying in)
var gull_t := 0.0
var gull_flushes := 0
var gull_far: Array[float] = [0.0, 0.0, 0.0]   ## farthest each was from its perch while flying back in (tests)
var gull_why := ""
var gull_flush_ms := -1.0
var gull_home_ms := -1.0
var _gull_heard := 0


## How far their screech carries (planted `gulls_far`: 200 m).
func gull_hear() -> float:
	return 200.0 if Plant.on("gulls_far") else GULL_HEAR
var sounds: Array[String] = []   ## every sound as it happens: "creak", "gulls", ... (tests)


## L10: the wind and the surf heard from the deck only (a source over the deck, BED_HEAR m): up there the sea is close.
const BED_HEAR := 25.0
var bed_at := Vector3.INF
var _bed: Array[NoiseLoop] = []


## The bed plays only while someone is within earshot (its noise is made sample by sample: silent costs nothing).
func _bed_tick() -> void:
	var near := false
	for n in get_tree().get_nodes_in_group("player"):
		if (n as Node3D).global_position.distance_to(bed_at) < BED_HEAR + 10.0:
			near = true
	for b in _bed:
		b.target = 0.6 if near else 0.0


func _build_bed() -> void:
	bed_at = tower_xf * Vector3(0, 17.2, 0)
	for k in [NoiseLoop.Kind.WIND, NoiseLoop.Kind.WATER]:
		var n := NoiseLoop.new()
		n.name = "DeckWind" if k == NoiseLoop.Kind.WIND else "DeckSurf"
		n.kind = k
		n.max_distance = BED_HEAR
		n.volume_db = -8.0
		n.target = 0.0
		n.position = bed_at            # this node sits at the world's origin: local = world
		add_child(n)
		_bed.append(n)
	print("[cw] sound bed (wind, surf) at %s, heard within %.0f m" % [bed_at, BED_HEAR])


## A sound the players hear: the Sfx and a log line where it plays (L10, cw_sounds_logged).
func play_sound(nm: String, key: String, at: Vector3, vol := 0.0, pitch := 1.0) -> void:
	Sfx.play3d(key, at, vol, 0.08, pitch)
	sounds.append(nm)
	print("[cw] sound %s at %s" % [nm, at])


func gull_mid() -> Vector3:
	return (gull_perch[0] + gull_perch[2]) * 0.5 if gull_perch.size() == 3 else Vector3.INF


func _ramp_line(k: float) -> Vector3:
	# the ramp's middle line (LevelLandmarks._lookout: from the deck's edge 16.025 m up to its foot 0.1 under the ground)
	return Vector3(0, 16.025, 2.6).lerp(Vector3(0, foot_rel - 0.1, 2.6 + ramp_run()), k)


func _build_gulls() -> void:
	gull_perch.clear()
	var white := ToonMat.make(Color(0.95, 0.95, 0.93), 0.01)
	var grey := ToonMat.make(Color(0.60, 0.63, 0.68), 0.01)
	var yellow := ToonMat.make(Color(0.95, 0.74, 0.20), 0.006)
	for i in 3:
		# feet on the road-side rail's top (the rail: 0.95 out, 0.95 up from the ramp's middle line, 0.08 thick)
		gull_perch.append(tower_xf * (_ramp_line(GULL_K[i]) + Vector3(0.95, 0.99, 0)))
		var g := Node3D.new()
		g.name = "Gull%d" % (i + 1)
		var body := Node3D.new()
		body.name = "Body"
		g.add_child(body)
		body.add_child(Build.sphere(0.11, white, Vector3(0, 0.16, 0.02), Vector3(0.85, 0.8, 1.5), "Torso"))
		body.add_child(Build.sphere(0.065, white, Vector3(0, 0.27, -0.13), Vector3.ONE, "Head"))
		body.add_child(Build.box(Vector3(0.025, 0.025, 0.07), yellow, Vector3(0, 0.26, -0.21), Vector3.ZERO, "Beak"))
		body.add_child(Build.box(Vector3(0.14, 0.03, 0.10), grey, Vector3(0, 0.15, 0.2), Vector3(-10, 0, 0), "Tail"))
		for sx in [-1.0, 1.0]:
			var w := Node3D.new()
			w.name = "WingL" if sx < 0.0 else "WingR"
			w.position = Vector3(sx * 0.08, 0.2, 0.02)
			w.add_child(Build.box(Vector3(0.05, 0.03, 0.28), grey, Vector3(sx * 0.02, 0, 0.02), Vector3.ZERO, "Feathers"))
			body.add_child(w)
			body.add_child(Build.box(Vector3(0.012, 0.08, 0.012), yellow, Vector3(sx * 0.035, 0.04, 0), Vector3.ZERO, "Leg"))
		add_child(g)
		gulls.append(g)
	_gulls_home()


## The gulls on the rail (setup, reset), each turned its own way, as gulls stand.
func _gulls_home() -> void:
	if gulls.is_empty():
		return
	gull_state = "rail"
	gull_t = 0.0
	_gull_heard = Hearing.last_id()
	for i in gulls.size():
		var g := gulls[i]
		g.visible = true
		g.transform = Transform3D(tower_xf.basis * Basis(Vector3.UP, deg_to_rad([-70.0, -100.0, -55.0][i])), gull_perch[i])
		_gull_wings(g, 0.0, false)


## Where gull `i` flies off to: out over the dunes towards the sea (local -X), climbing.
func _gull_away(i: int) -> Vector3:
	return gull_perch[i] + tower_xf.basis * Vector3(-45.0 - 6.0 * i, 18.0 + 3.0 * i, -8.0 + 7.0 * i)


func _gull_wings(g: Node3D, t: float, flying: bool) -> void:
	for nm in ["WingL", "WingR"]:
		var w := g.get_node("Body/" + nm) as Node3D
		var sx := -1.0 if nm == "WingL" else 1.0
		w.scale = Vector3(7.0, 1.0, 1.0) if flying else Vector3.ONE
		w.rotation.z = sx * sin(t * 13.0) * 0.6 if flying else 0.0


func _gull_tick(dt: float) -> void:
	if gulls.is_empty():
		return
	gull_t += dt
	match gull_state:
		"rail":
			for i in gulls.size():
				gulls[i].position = gull_perch[i] + Vector3.UP * (0.012 * sin(gull_t * 2.1 + i * 1.7))
			var why := _gull_trigger()
			if why != "":
				_gull_flush(why)
		"off":
			for i in gulls.size():
				var s := clampf((gull_t - 0.3 * i) / GULL_OUT_S, 0.0, 1.0)
				_gull_fly(i, gull_perch[i], _gull_away(i), s)
				gulls[i].visible = s < 1.0
			if gull_t >= GULL_BACK - GULL_IN_S:     # set off back so the last lands GULL_BACK s after the flush
				gull_state = "back"
				gull_t = 0.0
				print("[cw] gulls flying back")
		"back":
			var done := true
			for i in gulls.size():
				var s := clampf((gull_t - 0.8 * i) / (GULL_IN_S - 1.6), 0.0, 1.0)
				if Plant.on("gulls_pop"):
					s = 1.0             # planted: back on the rail at once, out of nowhere
				gulls[i].visible = s > 0.0
				_gull_fly(i, _gull_away(i), gull_perch[i], s)
				if gulls[i].visible:
					gull_far[i] = maxf(gull_far[i], gulls[i].position.distance_to(gull_perch[i]))
				if s < 1.0:
					done = false
			if done:
				_gulls_home()
				gull_home_ms = GameClock._ms
				print("[cw] gulls back on the rail (flew in from %.0f / %.0f / %.0f m)" % [gull_far[0], gull_far[1], gull_far[2]])


func _gull_fly(i: int, from: Vector3, to: Vector3, s: float) -> void:
	var e := s * s * (3.0 - 2.0 * s)
	var at := from.lerp(to, e) + Vector3.UP * sin(s * PI) * 2.0
	var d := to - from
	d.y = 0.0
	var g := gulls[i]
	g.transform = Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)), at)
	_gull_wings(g, gull_t + i, s > 0.0 and s < 1.0)


## What scares them off the rail, or "".
func _gull_trigger() -> String:
	var mid := gull_mid()
	var tame := Plant.on("gulls_tame")     # planted: only someone standing near scares them
	for n in get_tree().get_nodes_in_group("player"):
		var p := n as PlayerRig
		if p.seat != null or not p.visible or (tame and (p.crouching or p.in_box)):
			continue
		var d := Vector2(p.global_position.x - mid.x, p.global_position.z - mid.z).length()
		if d < (GULL_NEAR_CROUCH if p.crouching else GULL_NEAR):
			return "P%d %.1f m off%s" % [p.index + 1, d, " crouched" if p.crouching else ""]
		if p.in_box and Vector2(p.velocity.x, p.velocity.z).length() >= 0.3 and d < GULL_THROW:
			return "a box moving %.1f m off" % d
	for s in Hearing.since(_gull_heard):
		_gull_heard = maxi(_gull_heard, int(s["id"]))
		var at: Vector3 = s["pos"]
		if not tame and String(s["what"]) in ["item", "shell"] and Vector2(at.x - mid.x, at.z - mid.z).length() < GULL_THROW:
			return "a thrown thing landed %.1f m off" % Vector2(at.x - mid.x, at.z - mid.z).length()
	return ""


func _gull_flush(why: String) -> void:
	gull_state = "off"
	gull_t = 0.0
	gull_flushes += 1
	gull_flush_ms = GameClock._ms
	for i in gull_far.size():
		gull_far[i] = 0.0
	gull_why = why
	var mid := gull_mid()
	if not Plant.on("gulls_silent"):
		Hearing.emit(mid, gull_hear(), "gulls")
	play_sound("gulls", "caw", mid, 0.0, 1.6)
	print("[cw] gulls flushed: %s" % why)


## #9 S2: a nearby player whistle flushes the perched watchtower gulls.
func flush_gulls_from_whistle(p: PlayerRig) -> bool:
	if gulls.is_empty() or gull_state != "rail":
		return false
	var mid := gull_mid()
	if mid == Vector3.INF:
		return false
	var d := p.global_position.distance_to(mid)
	if d > 55.0:
		return false
	_gull_flush("P%d whistled %.1f m off" % [p.index + 1, d])
	return true


func _creak_tick(dt: float) -> void:
	var on := 0
	for n in get_tree().get_nodes_in_group("player"):
		var p := n as PlayerRig
		if p.seat == null and p.visible and on_ramp(p.global_position):
			on += 1
	if on >= (1 if Plant.on("creak_single") else 2) and not Plant.on("creak_off"):
		_creak_t -= dt
		if _creak_t <= 0.0:
			_creak_t = CREAK_EVERY
			creaks += 1
			var mid := tower_xf * _ramp_line(0.5)
			Hearing.emit(mid, CREAK_HEAR, "creak")
			if not Plant.on("creak_silent"):
				play_sound("creak", "creak", mid, 2.0)
	else:
		_creak_t = 0.0                # the moment the second steps on, it creaks


# --- L8: leaving before the pin brings the keeper to the van (spec L8 + review #2) --------------------------------------
## Armed when the keeper appears (the van or someone on foot within WAKE m, engine on or off). Before the pin, van mode
## starts when (a) the engine goes from off to on; (b) the van, engine on, is driven > VAN_MOVE m from where it first
## came to rest; (c) the van moves > VAN_SEE_SPEED m/s within VAN_SEE m inside its head's view, or within VAN_NEAR m;
## (d) the van, engine on and never stopped (driving through), passes the departure line: on Beach Road past the tower
## and > DEPART m from it. Arriving with the engine on and leaving it idling is quiet. In van mode it walks to the van
## and round it (it still sees and takes anyone on foot); the van heats and leaks wherever it is (the ghat's rule);
## VAN_CALM s after the engine goes off it walks back to its round; it never goes more than LEASH m from the tower.
const VAN_MOVE := 10.0
const VAN_SEE := 45.0
const VAN_SEE_SPEED := 1.5
const VAN_NEAR := 15.0
const VAN_CALM := 25.0
const LEASH := 150.0
const DEPART := 70.0
const VAN_SPEED := 1.6
var van_mode := false
var van_why := ""
var van_events: Array[String] = []   ## "start: the engine started", "end: ...": tests read it
var van_mode_ms := -1.0
var van_end_ms := -1.0
var van_calm_t := 0.0
var van_rest := Vector3.INF          ## where the van first came to rest after the keeper appeared
var _van_still_t := 0.0
var _van_engine_was := false


func _van() -> Camper:
	return get_tree().get_first_node_in_group("camper") as Camper


## The keeper just appeared: the van's state now is the start (an engine already running is not "started").
func _van_arm() -> void:
	var v := _van()
	_van_engine_was = v != null and v.engine_on
	van_rest = Vector3.INF
	_van_still_t = 0.0
	van_mode = false
	van_calm_t = 0.0


func tower_done() -> bool:
	var st = get_tree().current_scene.get("story")
	return st != null and st.flags.has("tower_done")


## On Beach Road past the tower (towards Bessi) and more than DEPART m from it.
func past_departure(w: Vector3) -> bool:
	if road == null:
		return false
	var nr := road.nearest(w.x, w.z)
	if float(nr["dist"]) > 30.0:
		return false
	var flat := Vector2(w.x - tower_xf.origin.x, w.z - tower_xf.origin.z).length()
	return (int(nr["index"]) - road_from) * road_dir > 0 and flat > DEPART


func _van_tick(dt: float) -> void:
	var v := _van()
	if creature == null or not is_instance_valid(creature) or v == null:
		return
	if tower_done():
		if van_mode and not Plant.on("pin_no_release"):
			_van_end("the pin is in")
		_van_engine_was = v.engine_on
		if not (van_mode and Plant.on("pin_no_release")) and not Plant.on("leave_after_pin"):
			return
	var spd := Vector2(v.linear_velocity.x, v.linear_velocity.z).length()
	if spd < 0.3:
		_van_still_t += dt
		if _van_still_t >= 1.0 and van_rest == Vector3.INF:
			van_rest = v.global_position
			print("[cw] the van came to rest at %s (engine %s)" % [van_rest, "on" if v.engine_on else "off"])
	else:
		_van_still_t = 0.0
	if not van_mode and not kp_phase in ["lift", "carry"]:
		var why := ""
		var d := Vector2(v.global_position.x - creature.global_position.x, v.global_position.z - creature.global_position.z).length()
		if v.engine_on and not _van_engine_was and not Plant.on("leave_free"):
			why = "the engine started"
		elif v.engine_on and van_rest != Vector3.INF and not Plant.on("drive_free") \
				and Vector2(v.global_position.x - van_rest.x, v.global_position.z - van_rest.z).length() > VAN_MOVE:
			why = "driven %.0f m from where it stood" % Vector2(v.global_position.x - van_rest.x, v.global_position.z - van_rest.z).length()
		elif spd > VAN_SEE_SPEED and not Plant.on("van_unseen") and (d < VAN_NEAR or (d < VAN_SEE \
				and rad_to_deg(creature.head_forward().angle_to(Vector3(v.global_position.x - creature.global_position.x, 0,
				v.global_position.z - creature.global_position.z).normalized())) < creature.fov_deg * 0.5)):
			why = "saw it moving %.0f m off" % d
		elif v.engine_on and van_rest == Vector3.INF and past_departure(v.global_position) and not Plant.on("drive_through_free"):
			why = "it drove on past without stopping"
		elif Plant.on("trigger_on_idle") and v.engine_on:
			why = "the engine idling (planted)"
		if why != "":
			_van_start(why)
	_van_engine_was = v.engine_on
	if not van_mode:
		return
	var far := Vector2(v.global_position.x - creature.global_position.x, v.global_position.z - creature.global_position.z).length()
	if not (Plant.on("heat_near_only") and far > 60.0):
		v.attack.creature_interested(creature, dt)
	if v.engine_on:
		van_calm_t = 0.0
	else:
		van_calm_t += dt
		if van_calm_t >= VAN_CALM and not Plant.on("keeper_keeps_van"):
			_van_end("the engine off %.0f s" % VAN_CALM)


func _van_start(why: String) -> void:
	van_mode = true
	van_why = why
	van_calm_t = 0.0
	van_mode_ms = GameClock._ms
	van_events.append("start: " + why)
	print("[cw] keeper: van mode (%s)" % why)


func _van_end(why: String) -> void:
	van_mode = false
	van_end_ms = GameClock._ms
	van_events.append("end: " + why)
	van_rest = Vector3.INF            # a new rest is measured from here on
	_van_still_t = 0.0
	if kp_phase == "van":
		kp_phase = "leg"
	print("[cw] keeper: van mode over (%s)" % why)


## Van mode's goal: in to VAN_ORBIT m of the van and round it; on the leash it stands at LEASH m and faces the van.
func _van_goal() -> Dictionary:
	var v := _van()
	if v == null:
		return {}
	var c := v.global_position
	var off := creature.global_position - c
	off.y = 0.0
	var goal: Vector3
	if off.length() > VanAttack.NEAR:
		goal = c + off.normalized() * Creature.VAN_ORBIT
	else:
		var a := atan2(off.z, off.x) + 0.35
		goal = c + Vector3(cos(a), 0, sin(a)) * Creature.VAN_ORBIT
	var here := tower_xf.origin
	var out := Vector3(goal.x - here.x, 0, goal.z - here.z)
	if out.length() > LEASH and not Plant.on("no_leash"):
		goal = here + out.normalized() * LEASH
		goal.y = _ground.call(goal.x, goal.z)
		return {"goal": goal, "speed": VAN_SPEED, "face": c}
	goal.y = _ground.call(goal.x, goal.z)
	return {"goal": goal, "speed": VAN_SPEED}


# --- L9: the pin near the lighthouse (spec L9 + review #1 / #7), the deck reveal, the keeper walks off -----------------
## A good pin: within R_PIN m (flat) of the lighthouse AND on the printed beach sand (0 <= coast_inland < BEACH_W: a pin
## in the sea is wrong, review #1), placed while BOTH stand on the deck, after the OTHER one (not the map's holder) has
## found the lighthouse through the binoculars from the deck (review #7: both jobs). Anything else stays PIN_SHOW s and
## comes out again with a line saying why; only that pin comes out (a later good one stays). The first time anyone
## stands on the deck the map gets what you see from up there (not the lighthouse, not the beach).
const R_PIN := 50.0
const PIN_SHOW := 1.0
const SIGHT_DEG := 3.0           ## the lamp within this of the binoculars' centre ...
const SIGHT_HOLD := 0.5          ## ... this long (s) = found
const LEAVE_SPEED := 1.3
const LEAVE_FADE_AT := 40.0
const LEAVE_GONE_AT := 60.0
const LEAVE_FADE_S := 6.0
const MIST_EASE_S := 20.0
const COAST_REVEAL_Z := -250.0   ## the Coast Road shows from the loop north to here (world z)
const LINE_MISS := "That's not it. It doesn't match what I can see."
const LINE_ONE_UP := "You need the other one up here too: one on the binoculars, one on the map."
const LINE_NOT_SEEN := "Find it first: the one with the binoculars looks for the lighthouse from up here."
const LINE_FOUND := "There: the white lighthouse, on the rocks at the end of the beach. It isn't on the map."
var sighted_by := -1             ## who found the lighthouse through the binoculars from the deck (-1: nobody yet)
var _sight_t: Array[float] = [0.0, 0.0]
var deck_seen := false
var pin_events: Array[String] = []   ## "judged ...", "out (miss)", "good at ...": tests read it
var _judged = null               ## the stamp (by identity) last judged
var _pending: Array = []         ## [{s: stamp, t: ms, why, at: ms}]
var pin_shown_s := -1.0          ## how long the last wrong pin stayed in before it came out (tests)
var leave_from := Vector3.INF
var leave_dir := Vector3.ZERO
var leave_walked := 0.0
var _fade_t := 0.0
var _mist_now := 0.0


func _poi(key: String) -> Vector3:
	var b = get_tree().current_scene.get("builder")
	if b == null or not b.poi.has(key):
		return Vector3.INF
	return b.poi[key]


## Feet on the deck (6.4 x 5.2 m, 16 m up).
func on_deck_p(p: Node3D) -> bool:
	var l := tower_xf.affine_inverse() * p.global_position
	return absf(l.x) <= 3.2 and absf(l.z) <= 2.6 and l.y > 15.5 and l.y < 16.7


func _players() -> Array:
	var out := []
	for n in get_tree().get_nodes_in_group("player"):
		out.append(n)
	out.sort_custom(func(a, b): return a.index < b.index)
	return out


func _deck_tick(dt: float) -> void:
	var lamp := _poi("lighthouse_lamp")
	for n in _players():
		var p := n as PlayerRig
		var on := on_deck_p(p)
		if on and not deck_seen:
			_deck_reveal()
		if p.index > 1:
			continue
		if on and p.has_binoculars and p.zoom > 2.0 and lamp != Vector3.INF and not tower_done():
			var f := -p.head.global_transform.basis.z
			var to := (lamp - p.head.global_position).normalized()
			if rad_to_deg(f.angle_to(to)) < SIGHT_DEG:
				_sight_t[p.index] += dt
			else:
				_sight_t[p.index] = 0.0
			if _sight_t[p.index] >= SIGHT_HOLD and sighted_by != p.index:
				sighted_by = p.index
				p.say(LINE_FOUND, 5.0)
				print("[cw] P%d found the lighthouse through the binoculars" % (p.index + 1))
		else:
			_sight_t[p.index] = 0.0
	_pin_tick()


func _deck_reveal() -> void:
	deck_seen = true
	var ms = get_tree().current_scene.get("map_state")
	if ms == null:
		return
	for r in ms.roads:
		var nm := String(r["name"])
		if nm == "beach_road" or nm == "bessi_loop":
			(r["chunks"] as Array).fill(true)
		elif nm == "coast_road":
			# from the loop north to COAST_REVEAL_Z: the chunks from its start until the first one north of it
			var pts: PackedVector2Array = r["pts"]
			var chunks: Array = r["chunks"]
			for c in chunks.size():
				var i0: int = c * MapState.ROAD_CHUNK
				if i0 < pts.size() and pts[i0].y >= COAST_REVEAL_Z:
					chunks[c] = true
				else:
					break
	ms._reveal_landmark("roses")
	if Plant.on("lighthouse_on_map"):
		# planted: as if the lighthouse were printed on the map
		var lh := _poi("lighthouse")
		ms.landmarks.append({"id": "lighthouse", "label": "Lighthouse", "icon": "tower", "pos": Vector2(lh.x, lh.z), "revealed": true})
	ms.changed.emit()
	print("[cw] the deck: the map now shows Beach Road, the Bessi loop, the Coast Road to z %.0f and Bessi" % COAST_REVEAL_Z)


func _pin_tick() -> void:
	var ms = get_tree().current_scene.get("map_state")
	var st = get_tree().current_scene.get("story")
	if ms == null or st == null:
		return
	var now := GameClock._ms
	for pend in _pending.duplicate():
		if now < float(pend["t"]):
			continue
		_pending.erase(pend)
		for i in ms.stamps.size():
			if is_same(ms.stamps[i], pend["s"]):
				ms.stamps.remove_at(i)
				ms.changed.emit()
				_pin_line(String(pend["why"]))
				pin_events.append("out (%s)" % pend["why"])
				pin_shown_s = (now - float(pend["at"])) / 1000.0
				print("[cw] the pin came out (%s)" % pend["why"])
				break
	if ms.stamps.is_empty() or tower_done():
		return
	var s = ms.stamps[0]
	if is_same(s, _judged):
		return
	_judged = s
	if String(st.current()["id"]) != "stamp_beach":
		return
	var pos: Vector2 = s["pos"]
	var why := pin_why(pos, ms.holder)
	if why == "":
		_pin_good(pos)
	else:
		_pending.append({"s": s, "t": now + PIN_SHOW * 1000.0, "why": why, "at": now})
		pin_events.append("judged %s at (%.0f, %.0f)" % [why, pos.x, pos.y])
		print("[cw] a pin at (%.0f, %.0f): %s" % [pos.x, pos.y, why])


## The radius a good pin may be off the lighthouse (planted `pin_tiny`: 5 m).
func pin_r() -> float:
	return 5.0 if Plant.on("pin_tiny") else R_PIN


## "" for a good pin at `pos` (world xz) by the map's holder `holder`, else why not: "one up", "not seen", "miss".
func pin_why(pos: Vector2, holder: int) -> String:
	var lh := _poi("lighthouse")
	var d := pos.distance_to(Vector2(lh.x, lh.z))
	if Plant.on("pin_any"):
		return ""
	if Plant.on("pin_old_rule"):
		var bch := _poi("beach")
		return "" if pos.distance_to(Vector2(bch.x, bch.z)) < 300.0 else "miss"
	var pl := _players()
	var both: bool = pl.size() >= 2 and on_deck_p(pl[0]) and on_deck_p(pl[1])
	if not both and not Plant.on("pin_one"):
		return "one up"
	if (sighted_by < 0 or sighted_by == holder) and not Plant.on("pin_unseen"):
		return "not seen"
	var inland := Landscape.coast_inland(pos.x, pos.y)
	var sand := inland >= 0.0 and inland < Landscape.BEACH_W
	if d > pin_r() or (not sand and not Plant.on("pin_in_sea")):
		return "miss"
	return ""


func _pin_line(why: String) -> void:
	var t := LINE_MISS if why == "miss" else (LINE_ONE_UP if why == "one up" else LINE_NOT_SEEN)
	for n in _players():
		(n as PlayerRig).say(t, 4.0)


## A good pin: the puzzle's done (Story's stamp_beach reads the flag), the keeper leaves.
func _pin_good(pos: Vector2) -> void:
	var st = get_tree().current_scene.get("story")
	st.flags["tower_done"] = true
	pin_events.append("good at (%.0f, %.0f)" % [pos.x, pos.y])
	print("[cw] a good pin at (%.0f, %.0f): the keeper leaves" % [pos.x, pos.y])
	if not Plant.on("keeper_stays"):
		_keeper_leave()


## It stops, turns to the sea and walks off into the mist, fading; it never comes back (tower_done).
func _keeper_leave() -> void:
	if creature == null or not is_instance_valid(creature):
		return
	creature.passive = true
	kp_phase = "leave"
	leave_from = creature.global_position
	leave_dir = tower_xf.basis * Vector3(-1, 0, 0)
	leave_dir.y = 0.0
	leave_dir = leave_dir.normalized()
	leave_walked = 0.0
	_fade_t = 0.0
	# its walk into the mist leaves the mapped ground: off the map for good (the agent and its map freed)
	nav_release("departure")
	if not _funnel.is_empty():
		Creature.funnels.erase(_funnel)
		_funnel = {}


func _leave_tick(dt: float) -> void:
	if kp_phase != "leave" or creature == null or not is_instance_valid(creature):
		return
	leave_walked = Vector2(creature.global_position.x - leave_from.x, creature.global_position.z - leave_from.z).length()
	if leave_walked >= LEAVE_FADE_AT:
		_fade_t += dt
	var a := clampf(_fade_t / LEAVE_FADE_S, 0.0, 1.0)
	for g in creature.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).transparency = a
	if leave_walked >= LEAVE_GONE_AT:
		print("[cw] the keeper is gone into the mist (%.0f m off)" % leave_walked)
		nav_release("gone")
		creature.queue_free()
		creature = null
		kp_phase = "gone"


func _leave_goal() -> Dictionary:
	var g := leave_from + leave_dir * (LEAVE_GONE_AT + 20.0)
	g.y = _ground.call(g.x, g.z)
	return {"goal": g, "speed": LEAVE_SPEED}
