class_name Roses
extends Node

## E4, the Five Roses (design/BESSI.md, 26:30-28:00). Until the photo spot is
## found they lie sunk under the plaza (the dune is still the rose-shaped
## hill from the coast tower). Then white sea-smoke rolls in off the sea and
## pools on the dune, and the five dark-stone & crimson roses rise out of it,
## rumbling. Each has a pure-stone carving at its base and a recessed stone
## floor pressure seal in front of it, linked by glowing channels to a central
## stone compass medallion. Touch them in the order you travelled (windmill,
## water drop, ramp, wave, star); each right one opens like a flower; a wrong
## one and the smoke surges and they all close again. When the fifth opens its
## bloom unfolds flat into a sky-open crimson rose bowl at ground level on the
## plaza, and Naresh is sitting in it.
##
## State lives in the story's flags (saved): "roses_up", "roses_open" (how
## many are open, in order), "naresh_met".

signal opened(k: int)

const ORDER := ["windmill", "water", "ramp", "wave", "star"]       ## the way you travelled
## Which carving each rose (ring slot 0-4, round the plaza) has: not in order
## round the ring, so it's the journey that tells you, not the layout.
const SLOT_SYMBOL := ["ramp", "star", "windmill", "wave", "water"]
const SINK := 48.0                 ## m below the plaza while sunk
const SMOKE_S := 7.5               ## s of smoke rolling in before they rise
const AFTER_PHOTO := 6.0           ## s after the photo spot is found before the smoke comes
                                   ## (so "He stood exactly here" is read first)
const RISE_S := 7.5                ## SMOKE_S + RISE_S = 15 s spectacle
const OPEN_S := 2.0
const BLOOM_DOWN_S := 6.0
const MEET := 7.0                  ## m: come this close and Naresh sees you

var roses: Array = []              ## the monuments (scaled Node3D)
var bodies: Array = []             ## their plinth and stem colliders
var carvings: Array = []           ## StaticBody3D per rose
var seal_positions: Array[Vector3] = []   ## world center of each floor pressure seal
var seals: Array = []              ## Node3D root per floor pressure seal
var centre := Vector3.ZERO
var phase := "sunk"                ## sunk, smoke, rising, up, done
var open_amount: Array = [0.0, 0.0, 0.0, 0.0, 0.0]
var naresh_seat := Vector3.ZERO    ## where he sits, at ground height in the fifth bowl
var _up_y: Array = []
var _carving_up_y: Array = []
var _t := 0.0
var _bloom_t := 0.0
var _pulse_t := 0.0
var _smoke_roll: CPUParticles3D
var _smoke_pool: CPUParticles3D
var _smoke_wisps: CPUParticles3D
var _smoke_ring: CPUParticles3D
var _rumble: AudioStreamPlayer3D
var _sea_at := Vector3.ZERO
var _wait_t := -1.0

var _seal_states: Array[String] = ["idle", "idle", "idle", "idle", "idle"]
var _seal_discs: Array = []
var _seal_ring_mats: Array[StandardMaterial3D] = []
var _channel_mats: Array[StandardMaterial3D] = []
var _medallion_ring_mat: StandardMaterial3D
var _bowl_heart: Node3D
var _bowl_light: OmniLight3D
static var _cloud_tex: ImageTexture = null


func setup(b, rose_nodes: Array, rose_bodies: Array, plaza_centre: Vector3) -> void:
	add_to_group("roses")
	roses = rose_nodes
	bodies = rose_bodies
	centre = plaza_centre
	seal_positions.clear()
	seals.clear()
	_seal_discs.clear()
	_seal_ring_mats.clear()
	_channel_mats.clear()
	for k in roses.size():
		var r := roses[k] as Node3D
		_up_y.append(r.position.y)
		var c := _carving(b, k)
		carvings.append(c)
		_carving_up_y.append(c.position.y)
		_build_seal(k)
	_build_plaza_channels()
	var star_k := SLOT_SYMBOL.find("star")
	var star := roses[star_k] as Node3D
	naresh_seat = Vector3(star.position.x, centre.y + 0.14, star.position.z)
	b.poi["naresh_seat"] = naresh_seat
	_build_bowl_heart(star)
	for k in roses.size():
		b.poi["rose_" + String(SLOT_SYMBOL[k])] = (carvings[k] as Node3D).position
	# smoke off the sea: from the waterline east of the dune
	_sea_at = Vector3(Landscape.coast_inland(0.0, centre.z) + 10.0, Landscape.SEA_Y + 0.5, centre.z)
	_set_sunk(true)


# --- the pure-stone journey carvings --------------------------------------------------

## A weathered chiseled coastal stone stele on the plinth's edge facing the plaza,
## with a raised dark-stone journey symbol and ZERO text labels.
func _carving(b, k: int) -> StaticBody3D:
	var r := roses[k] as Node3D
	var sc := r.scale.x
	var to_c := centre - r.position
	to_c.y = 0.0
	to_c = to_c.normalized()
	var at := r.position + to_c * (1.72 * sc + 0.35)
	at.y = r.position.y
	var body := StaticBody3D.new()
	body.name = "Carving%d" % k
	body.position = at
	body.basis = Basis.looking_at(-to_c, Vector3.UP)     # the face (+Z) towards the centre
	var frame_stone := ToonMat.make(Color(0.22, 0.21, 0.24), 0.022)
	var face_stone := ToonMat.make(Color(0.47, 0.45, 0.42), 0.012)
	var cap_stone := ToonMat.make(Color(0.28, 0.27, 0.29), 0.02)
	# Stepped coastal stone stele: foot, main body, top cap, and recessed lighter-slate panel
	body.add_child(Build.box(Vector3(2.14, 0.28, 0.50), frame_stone, Vector3(0, 0.14, 0), Vector3.ZERO, "SteleFoot"))
	body.add_child(Build.box(Vector3(1.94, 1.88, 0.38), frame_stone, Vector3(0, 1.22, 0), Vector3.ZERO, "Plaque"))
	body.add_child(Build.box(Vector3(2.08, 0.16, 0.44), cap_stone, Vector3(0, 2.22, 0), Vector3.ZERO, "SteleCap"))
	body.add_child(Build.box(Vector3(1.56, 1.56, 0.06), face_stone, Vector3(0, 1.22, 0.18), Vector3.ZERO, "Panel"))
	var cs: CollisionShape3D = b._box_shape(Vector3(1.95, 2.35, 0.52), Transform3D(Basis(), Vector3(0, 1.18, 0)))
	cs.name = "CarvingShape"
	body.add_child(cs)
	var glyph := _symbol(String(SLOT_SYMBOL[k]))
	glyph.position = Vector3(0, 1.22, 0.215)
	body.add_child(glyph)
	body.set_meta("tag_name", "the %s carving" % _symbol_name(String(SLOT_SYMBOL[k])))
	body.set_meta("prompt", "Touch the carving")
	body.set_meta("prompt_fn", func(_p) -> String:
		if phase != "up" or open_amount[k] > 0.5:
			return ""
		return "Touch the carving")
	body.set_meta("callback", func(p): touch(k, p))
	var root := (roses[k] as Node3D).get_parent()
	root.add_child(body)
	return body


static func _symbol_name(s: String) -> String:
	return {"windmill": "windmill", "water": "water drop", "ramp": "ramp", "wave": "wave", "star": "star"}[s]


## Pure-stone relief symbols (~1.25 m across), chiseled proud of the panel with ZERO text.
func _symbol(s: String) -> Node3D:
	var n := Node3D.new()
	n.name = "Symbol_" + s
	var relief := ToonMat.make(Color(0.16, 0.15, 0.18), 0.008)
	var accent := ToonMat.make(Color(0.24, 0.22, 0.25), 0.006)
	match s:
		"windmill":
			# Tapered stone tower + circular hub + 4 bold crossed blades + base plinth
			n.add_child(Build.box(Vector3(0.44, 0.10, 0.07), relief, Vector3(0, -0.58, 0.02), Vector3.ZERO, "Base"))
			n.add_child(Build.node(_flat_poly(PackedVector2Array([
				Vector2(-0.18, -0.54), Vector2(0.18, -0.54), Vector2(0.09, 0.16), Vector2(-0.09, 0.16)
			]), 0.07), relief, Transform3D.IDENTITY, "Tower"))
			for a in [45.0, 135.0]:
				n.add_child(Build.box(Vector3(1.16, 0.15, 0.07), relief, Vector3(0, 0.16, 0.045), Vector3(0, 0, a), "Blade"))
			n.add_child(Build.cyl(0.12, 0.09, accent, Vector3(0, 0.16, 0.05), Vector3(90, 0, 0), 10, "Hub"))
		"water":
			# Sculpted teardrop + curved ripple ring underneath
			n.add_child(Build.sphere(0.32, relief, Vector3(0, -0.14, 0.02), Vector3(1.0, 1.0, 0.24), "Drop"))
			n.add_child(Build.node(_flat_poly(PackedVector2Array([
				Vector2(-0.29, -0.02), Vector2(0.29, -0.02), Vector2(0.0, 0.56)
			]), 0.07), relief, Transform3D.IDENTITY, "Tip"))
			n.add_child(Build.box(Vector3(0.86, 0.06, 0.05), accent, Vector3(0, -0.56, 0.015), Vector3.ZERO, "Ripple"))
		"ramp":
			# Unmistakable pure-stone relief: broken bridge abutments on left & right with
			# a clear open river gap, an angled launch ramp rising from the left deck, and
			# a stone jump-arc leaping across the gap onto the far deck. ZERO text labels.
			# Left broken bridge abutment + pier
			n.add_child(Build.box(Vector3(0.42, 0.12, 0.07), relief, Vector3(-0.46, -0.12, 0.02), Vector3.ZERO, "LeftDeck"))
			n.add_child(Build.box(Vector3(0.16, 0.44, 0.07), relief, Vector3(-0.48, -0.38, 0.02), Vector3.ZERO, "LeftPier"))
			# Right broken bridge abutment + pier (wide clear gap in the middle!)
			n.add_child(Build.box(Vector3(0.40, 0.12, 0.07), relief, Vector3(0.47, -0.12, 0.02), Vector3.ZERO, "RightDeck"))
			n.add_child(Build.box(Vector3(0.16, 0.44, 0.07), relief, Vector3(0.48, -0.38, 0.02), Vector3.ZERO, "RightPier"))
			# Subtle low river line down inside the gap
			n.add_child(Build.box(Vector3(0.54, 0.05, 0.05), accent, Vector3(0.01, -0.56, 0.01), Vector3.ZERO, "GapWater"))
			# Angled launch ramp wedge rising sharply from left deck up to the gap lip
			n.add_child(Build.node(_flat_poly(PackedVector2Array([
				Vector2(-0.56, -0.06), Vector2(-0.08, -0.06), Vector2(-0.08, 0.24)
			]), 0.08), relief, Transform3D.IDENTITY, "RampWedge"))
			# Crisp curved jump-arc stones leaping across the gap from ramp lip to right deck
			var arc_segs := [
				[Vector2(-0.02, 0.31), Vector2(0.12, 0.42)],
				[Vector2(0.16, 0.43), Vector2(0.32, 0.36)],
				[Vector2(0.36, 0.31), Vector2(0.46, 0.14)],
			]
			for ai in arc_segs.size():
				var p0: Vector2 = arc_segs[ai][0]
				var p1: Vector2 = arc_segs[ai][1]
				var mid := (p0 + p1) * 0.5
				var dv := p1 - p0
				var ang := rad_to_deg(atan2(dv.y, dv.x))
				n.add_child(Build.box(Vector3(dv.length(), 0.085, 0.07), relief, Vector3(mid.x, mid.y, 0.03), Vector3(0, 0, ang), "Arc%d" % ai))
			# Small arrowhead tip pointing onto the far deck
			n.add_child(Build.node(_flat_poly(PackedVector2Array([
				Vector2(0.38, 0.14), Vector2(0.56, 0.16), Vector2(0.47, 0.01)
			]), 0.075), relief, Transform3D.IDENTITY, "ArcTip"))
		"wave":
			# Bold double coastal ocean wave relief
			for row in [[0.14, 0.10], [-0.28, 0.075]]:
				var y_off: float = float(row[0])
				var half_t: float = float(row[1])
				var pts := PackedVector2Array()
				for i in 25:
					var x := -0.62 + 1.24 * float(i) / 24.0
					pts.append(Vector2(x, y_off + 0.19 * sin(x * TAU * 1.15) + half_t))
				for i in range(24, -1, -1):
					var x := -0.62 + 1.24 * float(i) / 24.0
					pts.append(Vector2(x, y_off + 0.19 * sin(x * TAU * 1.15) - half_t))
				n.add_child(Build.node(_flat_poly(pts, 0.07), relief, Transform3D.IDENTITY, "Wave"))
		"star":
			# Crisp 5-pointed chiseled stone star
			var sp := PackedVector2Array()
			for i in 10:
				var a := PI * 0.5 + TAU * float(i) / 10.0
				var rr := 0.58 if i % 2 == 0 else 0.24
				sp.append(Vector2(cos(a), sin(a)) * rr)
			n.add_child(Build.node(_flat_poly(sp, 0.075), relief, Transform3D.IDENTITY, "Star"))
			n.add_child(Build.cyl(0.11, 0.09, accent, Vector3(0, 0, 0.045), Vector3(90, 0, 0), 10, "StarCore"))
	return n


## Extruded stone relief polygon (front face + side edges), proud by `depth` m.
static func _flat_poly(pts: PackedVector2Array, depth := 0.06) -> ArrayMesh:
	var c := Vector2.ZERO
	for p in pts:
		c += p
	c /= float(pts.size())
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := pts.size()
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		# Front face (+Z)
		for v in [c, b, a]:
			st.set_normal(Vector3(0, 0, 1))
			st.add_vertex(Vector3((v as Vector2).x, (v as Vector2).y, depth))
		# Extruded side quad
		var edge := b - a
		var nrm := Vector3(edge.y, -edge.x, 0.0).normalized()
		var a0 := Vector3(a.x, a.y, 0.0)
		var b0 := Vector3(b.x, b.y, 0.0)
		var a1 := Vector3(a.x, a.y, depth)
		var b1 := Vector3(b.x, b.y, depth)
		for v in [a0, b0, b1, a0, b1, a1]:
			st.set_normal(nrm)
			st.add_vertex(v)
	return st.commit()


# --- floor pressure seals, glowing channels & central stone medallion ----------------

func _build_seal(k: int) -> void:
	var c := carvings[k] as Node3D
	var to_c := centre - c.position
	to_c.y = 0.0
	to_c = to_c.normalized()
	var at := Vector3(c.position.x, centre.y + 0.08, c.position.z) + to_c * 2.0
	seal_positions.append(at)

	var root := (roses[k] as Node3D).get_parent()
	var snode := Node3D.new()
	snode.name = "FloorSeal%d" % k
	snode.position = at
	root.add_child(snode)
	seals.append(snode)

	# Outer recessed stone bezel ring (flush & walkable, no shadow)
	var bezel_m := ToonMat.make(Color(0.24, 0.23, 0.26), 0.014)
	var bezel := TorusMesh.new()
	bezel.inner_radius = 1.00
	bezel.outer_radius = 1.18
	bezel.rings = 24
	bezel.ring_segments = 8
	var b_mi := Build.node(bezel, bezel_m, Transform3D(Basis.from_scale(Vector3(1.0, 0.35, 1.0)), Vector3(0, 0.015, 0)), "Bezel")
	b_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	snode.add_child(b_mi)

	# Movable pressure disc (sinks ~6 cm when held) + crimson inlay ring
	var disc := Node3D.new()
	disc.name = "Disc"
	disc.position = Vector3(0, 0.018, 0)
	snode.add_child(disc)
	_seal_discs.append(disc)

	var disc_mi := Build.cyl(0.98, 0.055, ToonMat.make(Color(0.20, 0.19, 0.22), 0.012), Vector3(0, -0.01, 0), Vector3.ZERO, 20, "Pad")
	disc_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.add_child(disc_mi)

	var ring_mat := ToonMat.make(Color(0.45, 0.08, 0.10), 0.0, 0.65, Color(0.55, 0.06, 0.09)).duplicate() as StandardMaterial3D
	ring_mat.emission_energy_multiplier = 0.25
	_seal_ring_mats.append(ring_mat)

	var inlay := TorusMesh.new()
	inlay.inner_radius = 0.68
	inlay.outer_radius = 0.80
	inlay.rings = 24
	inlay.ring_segments = 6
	var in_mi := Build.node(inlay, ring_mat, Transform3D(Basis.from_scale(Vector3(1.0, 0.25, 1.0)), Vector3(0, 0.02, 0)), "GlowRing")
	in_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.add_child(in_mi)


## Clean visual state API for floor pressure seals (Step 1 + Step 2 Mist Relay).
## Supported states: "idle", "held", "locked", "warning".
func set_seal_state(k: int, state: String) -> void:
	if k < 0 or k >= _seal_discs.size():
		return
	_seal_states[k] = state
	var disc := _seal_discs[k] as Node3D
	var mat := _seal_ring_mats[k]
	match state:
		"held":
			disc.position.y = -0.042
			mat.albedo_color = Color(0.95, 0.18, 0.22)
			mat.emission = Color(0.98, 0.18, 0.20)
			mat.emission_energy_multiplier = 1.9
		"locked":
			disc.position.y = -0.016
			mat.albedo_color = Color(0.96, 0.10, 0.16)
			mat.emission = Color(1.0, 0.10, 0.16)
			mat.emission_energy_multiplier = 2.5
		"warning":
			disc.position.y = -0.036
			mat.albedo_color = Color(1.0, 0.42, 0.08)
			mat.emission = Color(1.0, 0.36, 0.05)
			mat.emission_energy_multiplier = 2.6
		_:
			disc.position.y = 0.018
			mat.albedo_color = Color(0.38, 0.08, 0.10)
			mat.emission = Color(0.45, 0.06, 0.08)
			mat.emission_energy_multiplier = 0.25


func _build_plaza_channels() -> void:
	var root := (roses[0] as Node3D).get_parent()
	var med := Node3D.new()
	med.name = "PlazaMedallion"
	med.position = Vector3(centre.x, centre.y + 0.08, centre.z)
	root.add_child(med)

	var dark_stone := ToonMat.make(Color(0.24, 0.23, 0.26), 0.014)
	var mid_stone := ToonMat.make(Color(0.36, 0.34, 0.34), 0.01)
	var outer := Build.cyl(3.25, 0.030, dark_stone, Vector3(0, 0.012, 0), Vector3.ZERO, 28, "OuterRing")
	outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	med.add_child(outer)
	var inner := Build.cyl(2.85, 0.036, mid_stone, Vector3(0, 0.015, 0), Vector3.ZERO, 24, "InnerDisc")
	inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	med.add_child(inner)
	# 8 carved stone rose/compass rays
	for ri in 8:
		var ra := TAU * float(ri) / 8.0
		var ray_len := 2.65 if ri % 2 == 0 else 2.15
		var ray_w := 0.22 if ri % 2 == 0 else 0.14
		var ray := Build.box(Vector3(ray_w, 0.022, ray_len), dark_stone,
			Vector3(cos(ra) * (ray_len * 0.5), 0.028, sin(ra) * (ray_len * 0.5)),
			Vector3(0, -rad_to_deg(ra) + 90.0, 0), "Ray%d" % ri)
		ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		med.add_child(ray)

	_medallion_ring_mat = ToonMat.make(Color(0.42, 0.07, 0.10), 0.0, 0.6, Color(0.75, 0.06, 0.10)).duplicate() as StandardMaterial3D
	_medallion_ring_mat.emission_energy_multiplier = 0.22
	var m_tor := TorusMesh.new()
	m_tor.inner_radius = 1.04
	m_tor.outer_radius = 1.24
	m_tor.rings = 28
	m_tor.ring_segments = 6
	var m_ring := Build.node(m_tor, _medallion_ring_mat, Transform3D(Basis.from_scale(Vector3(1.0, 0.25, 1.0)), Vector3(0, 0.032, 0)), "CenterRing")
	m_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	med.add_child(m_ring)

	# 5 recessed stone floor channels connecting each seal straight into the central medallion
	for k in seal_positions.size():
		var sp := seal_positions[k]
		var to_c := Vector3(centre.x - sp.x, 0.0, centre.z - sp.z)
		var total_d := to_c.length()
		var dir := to_c.normalized()
		var p_start := sp + dir * 1.15
		var p_end := Vector3(centre.x, centre.y + 0.08, centre.z) - dir * 3.18
		var seg_len := maxf(1.0, total_d - 1.15 - 3.18)
		var mid := (p_start + p_end) * 0.5
		mid.y = centre.y + 0.08
		var ch := Node3D.new()
		ch.name = "FloorChannel%d" % k
		ch.position = mid
		ch.basis = Basis.looking_at(dir, Vector3.UP)
		root.add_child(ch)

		var trough := Build.box(Vector3(0.32, 0.022, seg_len), dark_stone, Vector3(0, 0.008, 0), Vector3.ZERO, "Trough")
		trough.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ch.add_child(trough)

		var cmat := ToonMat.make(Color(0.24, 0.10, 0.12), 0.0, 0.65, Color(0.95, 0.08, 0.14)).duplicate() as StandardMaterial3D
		cmat.emission_energy_multiplier = 0.05
		_channel_mats.append(cmat)
		var strip := Build.box(Vector3(0.14, 0.028, seg_len), cmat, Vector3(0, 0.012, 0), Vector3.ZERO, "GlowStrip")
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ch.add_child(strip)


## Clean circular ground-level weathered stone heart + seamless crimson petal bed
## inside the 5th rose's unfolded sky-open crimson bowl (visible only as it lowers).
func _build_bowl_heart(star: Node3D) -> void:
	var root := star.get_parent()
	_bowl_heart = Node3D.new()
	_bowl_heart.name = "FifthRoseHeart"
	_bowl_heart.position = Vector3(star.position.x, centre.y + 0.08, star.position.z)
	_bowl_heart.visible = false
	root.add_child(_bowl_heart)

	# Seamless crimson petal bed saucer underneath the inner petals (zero gaps or puddles)
	var bed_mat := ToonMat.make(Color(0.58, 0.05, 0.08), 0.0, 0.85, Color(0.55, 0.04, 0.06)).duplicate() as StandardMaterial3D
	bed_mat.emission_energy_multiplier = 0.85
	var bed := Build.cyl(2.65, 0.05, bed_mat, Vector3(0, 0.018, 0), Vector3.ZERO, 24, "PetalBed")
	bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bowl_heart.add_child(bed)

	# Clean circular ground-level stone heart (~2.15 m radius) where Naresh sits
	var heart_mat := ToonMat.make(Color(0.44, 0.41, 0.38), 0.015)
	var heart := Build.cyl(2.15, 0.07, heart_mat, Vector3(0, 0.032, 0), Vector3.ZERO, 24, "StoneHeart")
	heart.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bowl_heart.add_child(heart)

	var rim_mat := ToonMat.make(Color(0.28, 0.25, 0.26), 0.01)
	var h_tor := TorusMesh.new()
	h_tor.inner_radius = 1.98
	h_tor.outer_radius = 2.18
	h_tor.rings = 24
	h_tor.ring_segments = 6
	var h_rim := Build.node(h_tor, rim_mat, Transform3D(Basis.from_scale(Vector3(1.0, 0.3, 1.0)), Vector3(0, 0.058, 0)), "HeartRim")
	h_rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bowl_heart.add_child(h_rim)

	# Warm lantern-like light illuminating Naresh inside the open crimson bowl
	_bowl_light = OmniLight3D.new()
	_bowl_light.name = "BowlLight"
	_bowl_light.light_color = Color(1.0, 0.82, 0.54)
	_bowl_light.light_energy = 2.2
	_bowl_light.omni_range = 9.0
	_bowl_light.shadow_enabled = false
	_bowl_light.position = Vector3(0, 1.65, 0)
	_bowl_heart.add_child(_bowl_light)


# --- sinking, height-stratified white sea-smoke and rising ----------------------------

func _set_sunk(on: bool) -> void:
	for k in roses.size():
		_place(k, -SINK if on else 0.0)


func _place(k: int, dy: float) -> void:
	var r := roses[k] as Node3D
	r.position.y = float(_up_y[k]) + dy
	(bodies[k] as Node3D).position.y = float(_up_y[k]) + dy
	(carvings[k] as Node3D).position.y = float(_carving_up_y[k]) + dy
	r.visible = dy > -SINK + 0.5
	(carvings[k] as Node3D).visible = r.visible


## The photo spot was found: the smoke comes, then they rise.
func begin() -> void:
	if phase != "sunk":
		return
	phase = "smoke"
	_t = 0.0
	# A low billowing bank of white sea-smoke rolling in off the water onto the dune (~7.5 s)
	_smoke_roll = _smoke(95, 9.0, Vector3(14.0, 1.0, 56.0), 0.28, 4.5, 7.5)
	_smoke_roll.global_position = _sea_at + Vector3(0, 1.4, 0)
	_smoke_roll.direction = (Vector3(centre.x, _sea_at.y + 1.5, centre.z) - _sea_at).normalized()
	_smoke_roll.spread = 8.0
	_smoke_roll.initial_velocity_min = 21.0
	_smoke_roll.initial_velocity_max = 28.0
	_smoke_roll.damping_min = 0.25
	_smoke_roll.damping_max = 0.5
	_smoke_roll.gravity = Vector3(0, 0.04, 0)
	_smoke_roll.emitting = true
	for n in get_tree().get_nodes_in_group("player"):
		(n as PlayerRig).say("Out at sea, a low white bank of smoke rolls in over the water... towards the dune.", 6.0)


## Shared multi-lobe billowing cloud sprite (reads as swirling sea-smoke, never sparse polka-dots).
static func _get_cloud_tex() -> ImageTexture:
	if _cloud_tex != null:
		return _cloud_tex
	const S := 64
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	# 7 overlapping soft cloud lobes inside the unit square
	var lobes := [
		[0.50, 0.50, 0.32, 0.85],
		[0.36, 0.46, 0.25, 0.72],
		[0.64, 0.48, 0.24, 0.72],
		[0.44, 0.36, 0.22, 0.65],
		[0.58, 0.62, 0.23, 0.65],
		[0.34, 0.60, 0.19, 0.52],
		[0.66, 0.36, 0.18, 0.50],
	]
	for py in S:
		var vy := (float(py) + 0.5) / float(S)
		for px in S:
			var vx := (float(px) + 0.5) / float(S)
			var a := 0.0
			for lb in lobes:
				var dx := vx - float(lb[0])
				var dy := vy - float(lb[1])
				var r := float(lb[2])
				var d := sqrt(dx * dx + dy * dy) / r
				if d < 1.0:
					var w := pow(1.0 - d * d, 1.8) * float(lb[3])
					a = maxf(a, w)
			# Soft edge mask so no pixel touches the quad border
			var ex := absf(vx - 0.5) * 2.0
			var ey := absf(vy - 0.5) * 2.0
			var border := 1.0 - smoothstep(0.72, 0.98, sqrt(ex * ex + ey * ey))
			img.set_pixel(px, py, Color(1.0, 1.0, 1.0, clampf(a * border, 0.0, 1.0)))
	_cloud_tex = ImageTexture.create_from_image(img)
	return _cloud_tex


## Soft, performance-lean swirling white sea-smoke puffs (no shadows, no depth write, balanced
## alpha so towering dark stone stems & crimson blooms loom unmistakably through the mist).
func _smoke(amount: int, life: float, box: Vector3, alpha: float, sc_min := 6.5, sc_max := 11.5) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.albedo_texture = _get_cloud_tex()
	mat.albedo_color = Color(0.95, 0.97, 1.0, alpha)
	mat.vertex_color_use_as_albedo = true
	mat.disable_receive_shadows = true
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	quad.material = mat
	p.mesh = quad
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.20, Color(1, 1, 1, 1))
	fade.add_point(0.75, Color(1, 1, 1, 0.80))
	p.color_ramp = fade
	p.one_shot = false
	p.explosiveness = 0.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box
	p.gravity = Vector3(0, -0.05, 0)
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -10.0
	p.angular_velocity_max = 10.0
	p.scale_amount_min = sc_min
	p.scale_amount_max = sc_max
	p.damping_min = 1.0
	p.damping_max = 1.8
	var root := get_tree().get_first_node_in_group("world_root")
	root.add_child(p)
	return p


## Back as at the start: sunk, closed, no smoke, the fifth bloom & plinth back up
## cleanly (the dev menu, tests).
func reset() -> void:
	phase = "sunk"
	_t = 0.0
	_bloom_t = 0.0
	_wait_t = -1.0
	for k in open_amount.size():
		open_amount[k] = 0.0
		set_seal_state(k, "idle")
	for p in [_smoke_roll, _smoke_pool, _smoke_wisps, _smoke_ring]:
		if p != null and is_instance_valid(p):
			p.queue_free()
	_smoke_roll = null
	_smoke_pool = null
	_smoke_wisps = null
	_smoke_ring = null
	if _rumble != null and is_instance_valid(_rumble):
		_rumble.queue_free()
	_rumble = null
	var star_k := SLOT_SYMBOL.find("star")
	var r := roses[star_k] as Node3D
	var base := r.get_node_or_null("Base") as Node3D
	if base != null:
		base.position.y = 0.0
		base.visible = true
	var bloom := r.get_node("Bloom") as Node3D
	bloom.position.y = float(bloom.get_meta("base_y", 12.2))
	bloom.scale = Vector3.ONE
	var calyx := bloom.get_node_or_null("Calyx") as Node3D
	if calyx != null:
		calyx.visible = true
	for h in bloom.get_children():
		if h.has_meta("r0"):
			var dir: Vector3 = h.get_meta("dir")
			var r0: float = float(h.get_meta("r0"))
			var y0: float = float(h.get_meta("y0"))
			(h as Node3D).position = Vector3(dir.x * r0, y0, dir.z * r0)
			if h.get_child_count() > 0:
				(h.get_child(0) as Node3D).rotation_degrees.x = -float(h.get_meta("t0"))
	var stem := r.get_node("Stem") as Node3D
	stem.scale.y = 1.0
	stem.position.y = 6.6
	stem.visible = true
	var core := bloom.get_node_or_null("Core") as Node3D
	if core != null:
		core.scale = Vector3.ONE
		core.visible = true
	for c in r.get_children():
		if c.name.begins_with("Leaf") or c.name.begins_with("Thorn"):
			(c as Node3D).visible = true
	var star_body := bodies[star_k] as Node
	var stem_shape := star_body.get_node_or_null("StemShape") as CollisionShape3D
	if stem_shape != null:
		stem_shape.disabled = false
	var base_shape := star_body.get_node_or_null("BaseShape") as CollisionShape3D
	if base_shape != null:
		base_shape.disabled = false
	var star_carv := carvings[star_k] as Node3D
	star_carv.position.y = float(_carving_up_y[star_k])
	var carv_shape := star_carv.get_node_or_null("CarvingShape") as CollisionShape3D
	if carv_shape != null:
		carv_shape.disabled = false
	if star_k < seals.size():
		var star_seal := seals[star_k] as Node3D
		star_seal.position.y = centre.y + 0.08
		star_seal.visible = true
	if _bowl_heart != null:
		_bowl_heart.visible = false
		_bowl_heart.scale = Vector3.ONE
	_show_open(1.0)
	_set_sunk(true)


## The story jumped (F1): back to sunk and start again from its flags, and
## Naresh where that step has him (sitting in the rose, or met and along).
func match_story() -> void:
	reset()
	var boot := get_tree().current_scene
	var st := get_tree().get_first_node_in_group("story") as Story
	if boot == null or st == null:
		return
	var nz: Naresh = boot.naresh
	if not st.flags.has("roses_open"):
		# before the fifth opens there's no Naresh in the world
		if nz != null and is_instance_valid(nz) and boot.gym == "":
			nz.queue_free()
			boot.naresh = null
		return
	if st.flags.has("naresh_met"):
		if nz == null or not is_instance_valid(nz):
			nz = Naresh.spawn(boot.world, naresh_seat, 0.0)
			boot.naresh = nz
		nz.sitting = false
		(nz.get_node("Collider") as CollisionShape3D).disabled = false
		nz._set_seated_pose(false)
		var p := boot.players[0] as PlayerRig
		var at := ro_ground(naresh_seat + (centre - naresh_seat).normalized() * 6.0)
		nz.global_position = at
		nz.reset_physics_interpolation()
		nz.command(p, "follow")


func ro_ground(at: Vector3) -> Vector3:
	return Vector3(at.x, Landscape.ground(at.x, at.z) + 0.2, at.z)


## The storm (E7): they sink back into the sand, rumbling (or at once,
## after a load). The plaza and his camp stay.
func sink_away(at_once := false) -> void:
	if phase in ["sinking", "gone"]:
		return
	if at_once or phase == "sunk":
		phase = "gone"
		_set_sunk(true)
		return
	phase = "sinking"
	_t = 0.0
	_pool(false)
	if _smoke_ring != null and is_instance_valid(_smoke_ring):
		_smoke_ring.emitting = false
	_rumble = AudioStreamPlayer3D.new()
	_rumble.stream = load("res://audio/rumble_rise.wav")
	_rumble.unit_size = 40.0
	_rumble.max_distance = 400.0
	_rumble.volume_db = 2.0
	add_child(_rumble)
	_rumble.global_position = centre
	_rumble.play()


## Straight up, as after a load.
func rise_now() -> void:
	phase = "up"
	_set_sunk(false)
	_pool(true)


## Height-stratified white sea-smoke:
##  1) Thick swirling ground blanket hugging plaza & east trail (y = 0..5.5 m)
##  2) Softer wispy mist ribbons drifting around lower-mid dark stone stems (y = 5..15 m)
## Keeps towering dark stone stems & deep crimson blooms (25..35 m) unmistakably visible
## through the smoke on BOTH near and far sides of the 44 m ring.
func _pool(on: bool) -> void:
	if on:
		if _smoke_pool == null:
			_smoke_pool = _smoke(85, 8.5, Vector3(29.0, 0.8, 29.0), 0.24, 4.2, 6.8)
			_smoke_pool.global_position = centre + Vector3(0, 2.2, 0)
			_smoke_pool.direction = Vector3(-1.0, 0.04, 0.2).normalized()
			_smoke_pool.spread = 180.0
			_smoke_pool.initial_velocity_min = 0.35
			_smoke_pool.initial_velocity_max = 1.15
			_smoke_pool.gravity = Vector3(-0.10, 0.01, 0.03)
			_smoke_pool.emitting = true
		else:
			_smoke_pool.emitting = true
		if _smoke_wisps == null:
			_smoke_wisps = _smoke(32, 9.0, Vector3(25.0, 2.0, 25.0), 0.13, 3.5, 5.8)
			_smoke_wisps.global_position = centre + Vector3(0, 9.0, 0)
			_smoke_wisps.direction = Vector3(-1.0, 0.05, 0.15).normalized()
			_smoke_wisps.spread = 180.0
			_smoke_wisps.initial_velocity_min = 0.45
			_smoke_wisps.initial_velocity_max = 1.25
			_smoke_wisps.gravity = Vector3(-0.12, 0.04, 0.02)
			_smoke_wisps.emitting = true
		else:
			_smoke_wisps.emitting = true
	else:
		if _smoke_pool != null and is_instance_valid(_smoke_pool):
			_smoke_pool.emitting = false
		if _smoke_wisps != null and is_instance_valid(_smoke_wisps):
			_smoke_wisps.emitting = false


## Post-reveal mist easing (phase == "done"): ease plaza smoke back into a low
## ankle-high ring around the outer plaza edge (radius 26..33 m, y = 0.3..1.4 m)
## so Naresh and his camp read crystal clear.
func _set_reveal_mist() -> void:
	_pool(false)
	if _smoke_ring == null:
		_smoke_ring = _smoke(52, 8.0, Vector3.ONE, 0.18, 2.4, 4.0)
		_smoke_ring.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		_smoke_ring.emission_ring_axis = Vector3.UP
		_smoke_ring.emission_ring_radius = 32.0
		_smoke_ring.emission_ring_inner_radius = 27.0
		_smoke_ring.emission_ring_height = 0.6
		_smoke_ring.global_position = centre + Vector3(0, 0.9, 0)
		_smoke_ring.initial_velocity_min = 0.15
		_smoke_ring.initial_velocity_max = 0.50
		_smoke_ring.gravity = Vector3(0, -0.04, 0)
		_smoke_ring.emitting = true


func _physics_process(delta: float) -> void:
	var st := get_tree().get_first_node_in_group("story") as Story
	if st == null or st.index_of("roses") < 0:
		return
	# Pulse any seal currently in "warning" state
	_pulse_t += delta
	for k in _seal_states.size():
		if _seal_states[k] == "warning":
			var pulse := 1.4 + 1.6 * absf(sin(_pulse_t * 7.5))
			_seal_ring_mats[k].emission_energy_multiplier = pulse
	# the story's state, after a load or a jump
	if st.flags.has("storm_on") and phase not in ["sinking", "gone"] and phase != "done" and phase != "up":
		phase = "gone"
		_set_sunk(true)
		return
	if phase in ["sinking", "gone"]:
		if phase == "sinking":
			_t += delta
			var ks := smoothstep(0.0, 1.0, _t / RISE_S)
			for i in roses.size():
				_place(i, -SINK * ks)
			if _t >= RISE_S:
				phase = "gone"
		return
	if phase == "sunk" and st.flags.has("roses_up"):
		rise_now()
		for k in int(st.flags.get("roses_open", 0)):
			var slot := SLOT_SYMBOL.find(ORDER[k])
			open_amount[slot] = 1.0
			set_seal_state(slot, "locked")
		if st.flags.has("naresh_met"):
			phase = "done"
			_bloom_t = BLOOM_DOWN_S
			_set_reveal_mist()
	if phase == "sunk" and st.flags.has("photo_spot"):
		if _wait_t < 0.0:
			_wait_t = AFTER_PHOTO
		_wait_t -= delta
		if _wait_t <= 0.0:
			begin()
	match phase:
		"smoke":
			_t += delta
			if _t >= SMOKE_S:
				phase = "rising"
				_t = 0.0
				if _smoke_roll != null and is_instance_valid(_smoke_roll):
					_smoke_roll.emitting = false
					var roll_ref := _smoke_roll
					var tw_r := roll_ref.create_tween()
					tw_r.tween_interval(9.5)
					tw_r.tween_callback(func():
						if is_instance_valid(roll_ref):
							roll_ref.queue_free())
					_smoke_roll = null
				_pool(true)
				_rumble = AudioStreamPlayer3D.new()
				_rumble.stream = load("res://audio/rumble_rise.wav")
				_rumble.unit_size = 40.0
				_rumble.max_distance = 400.0
				_rumble.volume_db = 4.0
				add_child(_rumble)
				_rumble.global_position = centre
				_rumble.play()
		"rising":
			_t += delta
			var k := smoothstep(0.0, 1.0, _t / RISE_S)
			for i in roses.size():
				_place(i, -SINK * (1.0 - k))
			if _t >= RISE_S:
				phase = "up"
				st.flags["roses_up"] = true
				for n in get_tree().get_nodes_in_group("player"):
					(n as PlayerRig).say("Out of the smoke: five stone roses, taller than houses, in a ring on the dune. Each has a carving at its foot.", 7.0)
	_show_open(delta)
	if phase == "done" or (phase == "up" and int(st.flags.get("roses_open", 0)) >= 5):
		_bring_bloom_down(delta, st)


# --- the order puzzle -------------------------------------------------------------------

## Someone touches rose k's carving.
func touch(k: int, p: PlayerRig) -> void:
	var st := get_tree().get_first_node_in_group("story") as Story
	if phase != "up" or st == null:
		return
	var n := int(st.flags.get("roses_open", 0))
	if n >= 5 or open_amount[k] > 0.5:
		return
	if SLOT_SYMBOL[k] == ORDER[n]:
		st.flags["roses_open"] = n + 1
		set_seal_state(k, "locked")
		Sfx.play3d("bong", (carvings[k] as Node3D).global_position + Vector3.UP * 2.0, 2.0)
		opened.emit(k)
		if n + 1 < 5:
			p.say("The %s. The rose above it opens, petal by petal." % _symbol_name(String(SLOT_SYMBOL[k])), 4.0)
	else:
		# wrong: the smoke surges and they all close
		st.flags["roses_open"] = 0
		for si in seals.size():
			set_seal_state(si, "idle")
		Sfx.play3d("bang", centre + Vector3.UP * 3.0, 6.0)
		var puff := _smoke(55, 2.4, Vector3(24, 1.8, 24), 0.52, 4.0, 7.5)
		puff.global_position = centre + Vector3(0, 1.2, 0)
		puff.initial_velocity_min = 2.5
		puff.initial_velocity_max = 5.5
		puff.direction = Vector3.UP
		puff.spread = 65.0
		var tw := puff.create_tween()
		tw.tween_interval(1.1)
		tw.tween_property(puff, "emitting", false, 0.0)
		tw.tween_interval(2.8)
		tw.tween_callback(puff.queue_free)
		for n2 in get_tree().get_nodes_in_group("player"):
			(n2 as PlayerRig).say("The smoke surges up round your feet with a boom, and the roses close again.", 4.0)


## Opening (or closing after a wrong one): each rose's crimson petals unfold radially,
## its crimson self-glow warms, and its stone floor channel lights into the central medallion.
func _show_open(delta: float) -> void:
	var st := get_tree().get_first_node_in_group("story") as Story
	var n := int(st.flags.get("roses_open", 0)) if st != null else 0
	var base_energies := [0.72, 0.92, 1.15]
	var open_energies := [1.35, 1.65, 2.05]
	var sum_open := 0.0
	for k in roses.size():
		var want := 1.0 if ORDER.find(SLOT_SYMBOL[k]) < n else 0.0
		open_amount[k] = move_toward(open_amount[k], want, delta / OPEN_S)
		var amt := float(open_amount[k])
		sum_open += amt
		# Update glowing floor channel from seal k to central medallion
		if k < _channel_mats.size():
			var cmat := _channel_mats[k]
			cmat.albedo_color = Color(0.24, 0.10, 0.12).lerp(Color(0.95, 0.10, 0.15), amt)
			cmat.emission_energy_multiplier = lerpf(0.05, 2.35, amt)
		# Keep seal visuals in sync with open/closed unless externally held/warning
		if _seal_states[k] in ["idle", "locked"]:
			var target_state := "locked" if amt > 0.5 else "idle"
			if _seal_states[k] != target_state:
				set_seal_state(k, target_state)
		var bloom := (roses[k] as Node3D).get_node_or_null("Bloom")
		if bloom == null:
			continue
		if bloom.has_meta("petal_mats"):
			var pmats: Array = bloom.get_meta("petal_mats")
			for mi in mini(pmats.size(), 3):
				(pmats[mi] as StandardMaterial3D).emission_energy_multiplier = lerpf(float(base_energies[mi]), float(open_energies[mi]), amt)
		for h in bloom.get_children():
			if h.has_meta("t0") and h.get_child_count() > 0:
				var tilt := lerpf(float(h.get_meta("t0")), float(h.get_meta("t_open")), amt)
				(h.get_child(0) as Node3D).rotation_degrees.x = -tilt
	if _medallion_ring_mat != null:
		var frac := sum_open / 5.0
		_medallion_ring_mat.albedo_color = Color(0.42, 0.07, 0.10).lerp(Color(0.98, 0.12, 0.18), frac)
		_medallion_ring_mat.emission_energy_multiplier = lerpf(0.22, 2.6, frac)


## The fifth rose (star): retracts its tall plinth, stem, thorns, leaves, calyx,
## and carving cleanly into the plaza, disables plinth & stem colliders, and unfolds
## its bloom into ONE continuous sky-open crimson rose bowl (~6.8 m diameter) at ground
## level with Naresh sitting cross-legged in the lantern-lit circular stone heart.
func _bring_bloom_down(delta: float, st: Story) -> void:
	var star_k := SLOT_SYMBOL.find("star")
	var r := roses[star_k] as Node3D
	var bloom := r.get_node("Bloom") as Node3D
	var stem := r.get_node("Stem") as Node3D
	var base := r.get_node_or_null("Base") as Node3D
	var calyx := bloom.get_node_or_null("Calyx") as Node3D
	_bloom_t = minf(BLOOM_DOWN_S, _bloom_t + delta)
	var k := smoothstep(0.0, 1.0, _bloom_t / BLOOM_DOWN_S)
	var base_y := float(bloom.get_meta("base_y", 12.2))

	# Retract plinth, stem, leaves, thorns & carving cleanly into the plaza floor
	if base != null:
		base.position.y = -1.35 * k
		base.visible = k < 0.85
	stem.scale.y = lerpf(1.0, 0.02, k)
	stem.position.y = lerpf(6.6, -0.4, k)
	stem.visible = k < 0.85
	if calyx != null:
		calyx.visible = k < 0.45
	for c in r.get_children():
		if c.name.begins_with("Leaf") or c.name.begins_with("Thorn"):
			(c as Node3D).visible = k < 0.35
	var star_carv := carvings[star_k] as Node3D
	star_carv.position.y = float(_carving_up_y[star_k]) - 2.6 * k
	star_carv.visible = k < 0.85
	var carv_shape := star_carv.get_node_or_null("CarvingShape") as CollisionShape3D
	if carv_shape != null:
		carv_shape.disabled = k > 0.35
	# Also retract the 5th rose's floor pressure seal & ease its channel glow so
	# Naresh's camp sits on clean weathered stone right in front of the open bowl!
	if star_k < seals.size():
		var star_seal := seals[star_k] as Node3D
		star_seal.position.y = centre.y + 0.08 - 0.18 * k
		star_seal.visible = k < 0.65
	if star_k < _channel_mats.size():
		var sc_mat := _channel_mats[star_k]
		sc_mat.albedo_color = Color(0.95, 0.10, 0.15).lerp(Color(0.32, 0.16, 0.16), k)
		sc_mat.emission_energy_multiplier = lerpf(2.35, 0.25, k)

	# Disable BOTH stem and tall plinth colliders so players walk smoothly up to Naresh
	var star_body := bodies[star_k] as Node
	var stem_shape := star_body.get_node_or_null("StemShape") as CollisionShape3D
	if stem_shape != null:
		stem_shape.disabled = k > 0.35
	var base_shape := star_body.get_node_or_null("BaseShape") as CollisionShape3D
	if base_shape != null:
		base_shape.disabled = k > 0.35

	# Lower bloom to ground level and unfold smoothly into ONE continuous sky-open crimson bowl
	bloom.position.y = lerpf(base_y, 0.01, k)
	bloom.scale = Vector3.ONE * lerpf(1.0, 0.21, k)
	for h in bloom.get_children():
		if h.has_meta("r_bowl"):
			var dir: Vector3 = h.get_meta("dir")
			var hr := lerpf(float(h.get_meta("r0")), float(h.get_meta("r_bowl")), k)
			var hy := lerpf(float(h.get_meta("y0")), float(h.get_meta("y_bowl")), k)
			(h as Node3D).position = Vector3(dir.x * hr, hy, dir.z * hr)
			if h.get_child_count() > 0:
				var tilt := lerpf(float(h.get_meta("t_open")), float(h.get_meta("t_bowl")), k)
				(h.get_child(0) as Node3D).rotation_degrees.x = -tilt

	# Shrink inner core bud away; bring up the circular stone heart & warm lantern glow
	var core := bloom.get_node_or_null("Core") as Node3D
	if core != null:
		core.scale = Vector3.ONE * maxf(0.01, 1.0 - k * 1.4)
		core.visible = k < 0.65
	if _bowl_heart != null:
		_bowl_heart.visible = k > 0.45
		var hs := smoothstep(0.45, 1.0, k)
		_bowl_heart.scale = Vector3(maxf(0.01, hs), 1.0, maxf(0.01, hs))

	if _bloom_t >= BLOOM_DOWN_S and phase != "done":
		phase = "done"
		_set_reveal_mist()
		_seat_naresh(st)
	if phase == "done" and not st.flags.has("naresh_met"):
		_await_meeting(st)


func _seat_naresh(_st: Story) -> void:
	var boot := get_tree().current_scene
	if boot == null:
		return
	var nz: Naresh = boot.naresh
	if nz == null or not is_instance_valid(nz):
		nz = Naresh.spawn(boot.world, naresh_seat, 0.0)
		boot.naresh = nz
	nz.sit_at(Transform3D(Basis.looking_at(Vector3(centre.x - naresh_seat.x, 0, centre.z - naresh_seat.z).normalized(), Vector3.UP), naresh_seat))
	for n in get_tree().get_nodes_in_group("player"):
		(n as PlayerRig).say("The fifth rose sinks down its stem and opens on the plaza. There's someone sitting in it, cross-legged.", 7.0)


func _await_meeting(st: Story) -> void:
	var boot := get_tree().current_scene
	var nz: Naresh = boot.naresh if boot != null else null
	if nz == null:
		return
	for n in get_tree().get_nodes_in_group("player"):
		var p := n as PlayerRig
		if p.global_position.distance_to(naresh_seat) < MEET:
			st.flags["naresh_met"] = true
			nz.stand_from_seat(p)
			nz.say("You came! He said you would.")
			return
