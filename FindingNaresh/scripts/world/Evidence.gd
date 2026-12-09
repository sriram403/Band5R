class_name Evidence
extends Node

## E5, the evidence (design/BESSI.md, 28:30): there was never a friend, and
## nobody says so. Found, not told: one set of footprints in the sand from
## Naresh's photo spot up the cleared dune trail and east steps to his camp;
## one sleeping bag slept in with two mugs (one coffee-stained, one spotless)
## and a second still rolled in translucent plastic with the shop's price tag;
## the camera on its connected tripod with the blinking red 10 s self-timer;
## his notebook, where every "we" is written over an "I". Each only says what
## you see. While you look, Naresh packs up off to the side at his duffel bag.
##
## State in the story's flags: "seen_<item>", "packing", "packed".

const STEP := 0.75                ## m between footprints
const CAMP_OUT := 6.5             ## m from the fifth rose's middle, towards the plaza's
const PACK_MIN := 3               ## things seen before he's done packing
const PACK_MAX_S := 120.0         ## or this long after he started
## [id, what the prompt calls it, what you see] — ZERO spoiler words
const ITEMS := [
	["bag", "the sleeping bag", "A sleeping bag, unrolled and slept in. A torch and a water bottle beside it. Two mugs side by side — one stained with coffee, the other spotless."],
	["spare", "the other sleeping bag", "Another sleeping bag, still rolled up tight in its plastic. The shop's price tag is still on it."],
	["camera", "the camera", "A small camera on a little tripod. The self-timer is set to ten seconds. The last picture on it: this beach from the promenade at dusk, him at the edge of the frame."],
	["notebook", "the notebook", "<bb>His notebook, open at the last page:\n\n\"[color=#9a2c1c][s] I [/s][/color] we got to Bessi today.\n[color=#9a2c1c][s] I [/s][/color] we found the roses.\n[color=#9a2c1c][s] I [/s][/color] we are going to wait here.\""],
	["prints", "the footprints", "Footprints in the sand, from the promenade up to the roses."],
]

var camp := Vector3.ZERO
var pack_spot := Vector3.ZERO
var camp_root: Node3D
var prints: MultiMeshInstance3D
var print_points: PackedVector3Array = PackedVector3Array()
var _pack_t := 0.0
var _greet_t := 0.0
var _blink_t := 0.0
var _timer_lamp_mat: StandardMaterial3D
const GREET_S := 3.0              ## s after "You came!" before he goes to pack


func setup(b) -> void:
	add_to_group("evidence")
	var seat: Vector3 = b.poi["naresh_seat"]
	var centre: Vector3 = b.ROSE_CENTRE
	var to_c := Vector3(centre.x - seat.x, 0, centre.z - seat.z).normalized()
	camp = Vector3(seat.x, 0, seat.z) + to_c * CAMP_OUT
	camp.y = b._h(camp.x, camp.z) + 0.08            # on the plaza stones
	b.poi["camp"] = camp
	camp_root = Node3D.new()
	camp_root.name = "Camp"
	camp_root.position = camp
	# Local -Z faces toward plaza centre (where viewer stands), +Z faces the 5th rose bowl
	camp_root.basis = Basis.looking_at(to_c, Vector3.UP)
	b.world.add_child(camp_root)
	_camp(b)
	_set_camp_visible(false)
	var start: Vector3 = b.poi.get("naresh_photo_spot", b.poi["photo_spot"])
	_footprints(b, start, camp)


# --- the camp -------------------------------------------------------------------------

func _camp(b) -> void:
	var blue := ToonMat.make(Color(0.20, 0.34, 0.64), 0.018)
	var blue_light := ToonMat.make(Color(0.36, 0.52, 0.78), 0.014)
	var green := ToonMat.make(Color(0.24, 0.48, 0.28), 0.018)
	var dark := ToonMat.make(Color(0.13, 0.13, 0.15), 0.010)
	var metal := ToonMat.make(Color(0.32, 0.34, 0.38), 0.008)
	var paper := ToonMat.make(Color(0.96, 0.94, 0.87), 0.008)
	var leather := ToonMat.make(Color(0.26, 0.17, 0.12), 0.010)

	# 1) Slept-in blue sleeping bag + crumpled pillow + torch + water bottle + used & spotless mugs
	var bag := _thing(b, "bag", Vector3(-1.35, 0, 0.20), Vector3(1.25, 0.45, 2.25))
	bag.add_child(Build.box(Vector3(0.92, 0.13, 2.02), blue, Vector3(0, 0.065, 0), Vector3(0, 4, 0), "Bag"))
	bag.add_child(Build.box(Vector3(0.94, 0.06, 0.36), blue_light, Vector3(0.01, 0.14, -0.58), Vector3(5, 4, 0), "Cuff"))
	bag.add_child(Build.box(Vector3(0.58, 0.16, 0.36), blue_light, Vector3(-0.04, 0.16, -0.84), Vector3(0, -11, 3), "Pillow"))
	bag.add_child(Build.cyl(0.045, 0.26, dark, Vector3(0.62, 0.05, -0.78), Vector3(0, 22, 90), 8, "Torch"))
	bag.add_child(Build.cyl(0.052, 0.04, ToonMat.make(Color(0.92, 0.88, 0.65), 0.0, 0.5), Vector3(0.74, 0.05, -0.83), Vector3(0, 22, 90), 8, "TorchLens"))
	# Water bottle beside sleeping bag
	var bottle_mat := StandardMaterial3D.new()
	bottle_mat.albedo_color = Color(0.56, 0.78, 0.94, 0.72)
	bottle_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bottle_mat.roughness = 0.2
	bag.add_child(Build.cyl(0.048, 0.24, bottle_mat, Vector3(0.68, 0.12, -0.44), Vector3.ZERO, 10, "Bottle"))
	bag.add_child(Build.cyl(0.025, 0.04, ToonMat.make(Color(0.18, 0.38, 0.72), 0.004), Vector3(0.68, 0.26, -0.44), Vector3.ZERO, 8, "BottleCap"))
	# Used mug (red ceramic with dark coffee stain inside) + second spotless unused cream mug (S3)
	var mug_used_col := ToonMat.make(Color(0.82, 0.26, 0.20), 0.008)
	bag.add_child(Build.cyl(0.055, 0.12, mug_used_col, Vector3(0.58, 0.06, -0.12), Vector3.ZERO, 10, "UsedMug"))
	bag.add_child(Build.cyl(0.044, 0.015, ToonMat.flat(Color(0.18, 0.10, 0.06)), Vector3(0.58, 0.118, -0.12), Vector3.ZERO, 10, "CoffeeStain"))
	var mug_clean_col := ToonMat.make(Color(0.95, 0.94, 0.90), 0.008)
	bag.add_child(Build.cyl(0.055, 0.12, mug_clean_col, Vector3(0.76, 0.06, -0.06), Vector3.ZERO, 10, "SpotlessMug"))
	bag.add_child(Build.cyl(0.044, 0.015, ToonMat.flat(Color(0.98, 0.98, 0.97)), Vector3(0.76, 0.118, -0.06), Vector3.ZERO, 10, "CleanInside"))

	# 2) Rolled green spare sleeping bag in visibly TRANSLUCENT plastic with readable white shop price tag
	var spare := _thing(b, "spare", Vector3(0.05, 0, -0.65), Vector3(0.95, 0.65, 0.65))
	spare.add_child(Build.cyl(0.21, 0.82, green, Vector3(0, 0.215, 0), Vector3(0, 0, 90), 14, "Roll"))
	for sx in [-0.24, 0.24]:
		spare.add_child(Build.cyl(0.218, 0.045, dark, Vector3(sx, 0.215, 0), Vector3(0, 0, 90), 14, "Strap"))
	var plastic_mat := StandardMaterial3D.new()
	plastic_mat.albedo_color = Color(0.86, 0.92, 0.96, 0.36)
	plastic_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	plastic_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	plastic_mat.roughness = 0.15
	plastic_mat.metallic_specular = 0.55
	var plastic_wrap := Build.cyl(0.242, 0.88, plastic_mat, Vector3(0, 0.215, 0), Vector3(0, 0, 90), 14, "Plastic")
	plastic_wrap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spare.add_child(plastic_wrap)
	# Dangling crisp white shop price tag on the viewer-facing (-Z) side, readable from camp camera
	var tag := Node3D.new()
	tag.name = "PriceTag"
	tag.position = Vector3(0.24, 0.24, -0.30)
	tag.rotation_degrees = Vector3(-4, 4, 5)
	spare.add_child(tag)
	var tag_paper := ToonMat.flat(Color(0.99, 0.98, 0.94))
	tag.add_child(Build.cyl(0.004, 0.11, tag_paper, Vector3(0, 0.14, 0.04), Vector3(26, 0, 0), 4, "TagString"))
	tag.add_child(Build.box(Vector3(0.24, 0.28, 0.012), tag_paper, Vector3.ZERO, Vector3.ZERO, "TagCard"))
	tag.add_child(Build.box(Vector3(0.24, 0.052, 0.015), ToonMat.flat(Color(0.84, 0.16, 0.14)), Vector3(0, 0.11, 0), Vector3.ZERO, "TagHeader"))
	var tag_front := Build.label3d("NEW\nRs 1499", Vector3(0, -0.020, -0.011), Vector3(0, 180, 0), 0.068, Color(0.08, 0.08, 0.10))
	tag_front.outline_size = 0
	tag.add_child(tag_front)
	var tag_back := Build.label3d("NEW\nRs 1499", Vector3(0, -0.020, 0.011), Vector3.ZERO, 0.068, Color(0.08, 0.08, 0.10))
	tag_back.outline_size = 0
	tag.add_child(tag_back)

	# 3) Tripod camera aimed toward the beach: 3 legs cleanly connected directly into the tripod collar/head!
	var cam := _thing(b, "camera", Vector3(1.38, 0, -0.15), Vector3(0.80, 1.45, 0.80))
	var head := Vector3(0.0, 1.06, 0.0)
	for k in 3:
		var a := TAU * float(k) / 3.0 + 0.35
		var foot := Vector3(cos(a) * 0.36, 0.0, sin(a) * 0.36)
		var v := head - foot
		var leg_len := v.length()
		var up := v.normalized()
		var side := up.cross(Vector3.UP).normalized()
		var fwd := side.cross(up).normalized()
		var leg := Build.cyl(0.018, leg_len, metal, Vector3.ZERO, Vector3.ZERO, 6, "Leg%d" % k)
		leg.transform = Transform3D(Basis(side, up, fwd), (head + foot) * 0.5)
		cam.add_child(leg)
		cam.add_child(Build.sphere(0.024, dark, foot + Vector3(0, 0.018, 0), Vector3.ONE, "Foot%d" % k))
	# Tripod collar/head + mount post
	cam.add_child(Build.cyl(0.055, 0.065, dark, head, Vector3.ZERO, 10, "TripodCollar"))
	cam.add_child(Build.cyl(0.022, 0.09, metal, head + Vector3(0, 0.065, 0), Vector3.ZERO, 8, "MountPost"))
	# Camera head aimed toward the beach (PHOTO_SPOT)
	var cam_head := Node3D.new()
	cam_head.name = "CameraHead"
	cam_head.position = head + Vector3(0, 0.145, 0)
	var cam_world := camp_root.transform * cam.position
	var to_beach := Vector3(Bessi.PHOTO_SPOT.x - cam_world.x, 0.0, Bessi.PHOTO_SPOT.y - cam_world.z).normalized()
	var local_beach := camp_root.basis.inverse() * to_beach
	cam_head.basis = Basis.looking_at(local_beach, Vector3.UP)
	cam.add_child(cam_head)
	cam_head.add_child(Build.box(Vector3(0.24, 0.15, 0.13), dark, Vector3.ZERO, Vector3.ZERO, "Camera"))
	cam_head.add_child(Build.box(Vector3(0.08, 0.04, 0.09), dark, Vector3(0, 0.09, 0.01), Vector3.ZERO, "Viewfinder"))
	cam_head.add_child(Build.cyl(0.046, 0.09, metal, Vector3(0, 0, -0.09), Vector3(90, 0, 0), 10, "Lens"))
	cam_head.add_child(Build.cyl(0.036, 0.015, ToonMat.make(Color(0.10, 0.18, 0.28), 0.0, 0.2), Vector3(0, 0, -0.132), Vector3(90, 0, 0), 10, "LensGlass"))
	# Blinking red 10 s self-timer lamp (pulsed in _physics_process)
	_timer_lamp_mat = ToonMat.make(Color(1.0, 0.14, 0.08), 0.0, 0.4, Color(1.0, 0.14, 0.06)).duplicate() as StandardMaterial3D
	_timer_lamp_mat.emission_energy_multiplier = 3.2
	cam_head.add_child(Build.sphere(0.020, _timer_lamp_mat, Vector3(0.082, 0.045, -0.068), Vector3.ONE, "TimerLamp"))
	# Small red indicator visible from the camp side too so players immediately spot the blinking timer
	cam_head.add_child(Build.sphere(0.016, _timer_lamp_mat, Vector3(0.082, 0.045, 0.068), Vector3.ONE, "TimerLampRear"))

	# 4) Warm golden lantern casting a cozy glow on the camp and Naresh
	var lan := Node3D.new()
	lan.name = "Lantern"
	lan.position = Vector3(0.68, 0, 0.28)
	camp_root.add_child(lan)
	lan.add_child(Build.cyl(0.10, 0.04, dark, Vector3(0, 0.02, 0), Vector3.ZERO, 10, "Base"))
	var glass_m := ToonMat.make(Color(1.0, 0.88, 0.56), 0.0, 0.5, Color(1.0, 0.74, 0.34)).duplicate() as StandardMaterial3D
	glass_m.emission_energy_multiplier = 2.2
	lan.add_child(Build.cyl(0.075, 0.22, glass_m, Vector3(0, 0.15, 0), Vector3.ZERO, 10, "Glass"))
	lan.add_child(Build.cyl(0.11, 0.035, dark, Vector3(0, 0.28, 0), Vector3.ZERO, 10, "Cap"))
	for ci in 4:
		var ca := TAU * float(ci) / 4.0
		lan.add_child(Build.cyl(0.008, 0.24, dark, Vector3(cos(ca) * 0.09, 0.15, sin(ca) * 0.09), Vector3.ZERO, 4, "Cage"))
	var ll := OmniLight3D.new()
	ll.light_color = Color(1.0, 0.80, 0.48)
	ll.light_energy = 2.6
	ll.omni_range = 9.0
	ll.shadow_enabled = false
	ll.position = Vector3(0, 0.65, 0)
	lan.add_child(ll)

	# 5) Open notebook on folded green jacket with cream pages, dark ruled lines & red-crossed ink strokes
	var nb := _thing(b, "notebook", Vector3(-0.18, 0, -1.42), Vector3(0.75, 0.42, 0.65))
	var jacket_m := ToonMat.make(Naresh.SUIT, 0.016)
	var jacket_dark := ToonMat.make(Naresh.SUIT.darkened(0.18), 0.012)
	nb.add_child(Build.box(Vector3(0.64, 0.10, 0.48), jacket_m, Vector3(0, 0.05, 0), Vector3(0, 5, 0), "Jacket"))
	nb.add_child(Build.box(Vector3(0.56, 0.04, 0.14), jacket_dark, Vector3(-0.02, 0.11, 0.15), Vector3(0, 12, 0), "SleeveFold"))
	# Open notebook cover, left/right cream pages, spine, ruled ink lines & red strike-throughs
	var book := Node3D.new()
	book.name = "OpenBook"
	book.position = Vector3(0, 0.125, -0.02)
	book.rotation_degrees = Vector3(0, 12, 0)
	nb.add_child(book)
	book.add_child(Build.box(Vector3(0.40, 0.014, 0.28), leather, Vector3(0, 0, 0), Vector3.ZERO, "Cover"))
	book.add_child(Build.box(Vector3(0.185, 0.016, 0.255), paper, Vector3(-0.095, 0.012, 0), Vector3(0, 0, -4), "PageL"))
	book.add_child(Build.box(Vector3(0.185, 0.016, 0.255), paper, Vector3(0.095, 0.012, 0), Vector3(0, 0, 4), "PageR"))
	book.add_child(Build.box(Vector3(0.014, 0.020, 0.26), leather, Vector3(0, 0.010, 0), Vector3.ZERO, "Spine"))
	var ink_dark := ToonMat.flat(Color(0.20, 0.20, 0.26))
	var ink_red := ToonMat.flat(Color(0.78, 0.14, 0.10))
	for li in 4:
		var lz := -0.075 + float(li) * 0.050
		book.add_child(Build.box(Vector3(0.13, 0.004, 0.010), ink_dark, Vector3(-0.095, 0.022, lz), Vector3(0, 0, -4), "LineL%d" % li))
		book.add_child(Build.box(Vector3(0.12, 0.004, 0.010), ink_dark, Vector3(0.105, 0.022, lz), Vector3(0, 0, 4), "LineR%d" % li))
		if li < 3:
			# Visible red-crossed "I" strokes on the right page
			book.add_child(Build.box(Vector3(0.042, 0.005, 0.014), ink_red, Vector3(0.048, 0.024, lz), Vector3(0, 14, 4), "RedCross%d" % li))

	# 6) Visible rolled backpack / duffel prop ~3.8 m off to the side for Naresh's packing spot
	#    (keeps Naresh well away from the notebook and player camera sightline!)
	var pack_local := Vector3(-0.18, 0.0, -1.05) if Plant.on("r9_camp_packing_blocks") else Vector3(3.65, 0.0, 1.35)
	var duffel := Node3D.new()
	duffel.name = "PackDuffel"
	duffel.position = pack_local
	duffel.rotation_degrees = Vector3(0, -28, 0)
	camp_root.add_child(duffel)
	var canvas := ToonMat.make(Color(0.46, 0.43, 0.30), 0.016)
	var strap_m := ToonMat.make(Color(0.22, 0.18, 0.14), 0.010)
	duffel.add_child(Build.cyl(0.24, 0.74, canvas, Vector3(0, 0.24, 0), Vector3(0, 0, 90), 12, "DuffelBody"))
	for ds in [-0.20, 0.20]:
		duffel.add_child(Build.cyl(0.252, 0.05, strap_m, Vector3(ds, 0.24, 0), Vector3(0, 0, 90), 12, "DuffelStrap"))
	duffel.add_child(Build.box(Vector3(0.32, 0.22, 0.18), canvas, Vector3(0, 0.44, -0.04), Vector3(8, 0, 0), "TopPocket"))
	duffel.add_child(Build.cyl(0.05, 0.10, metal, Vector3(0.46, 0.05, -0.18), Vector3.ZERO, 8, "TinCup"))
	pack_spot = camp_root.transform * pack_local
	pack_spot.y = b._h(pack_spot.x, pack_spot.z) + 0.08
	b.poi["pack_spot"] = pack_spot


## Something to look at in the camp: a body you can aim at, with its prompt.
func _thing(b, id: String, at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "Evidence_" + id
	body.position = at
	# Flat ground items (sleeping bag, open notebook) stay interactable on layer 4 without blocking Naresh/players
	if id in ["bag", "notebook"]:
		body.collision_layer = 4
	var spec: Array = _spec(id)
	body.set_meta("tag_name", spec[1])
	body.set_meta("prompt", "Look at " + String(spec[1]))
	body.set_meta("callback", func(p): look(id, p))
	body.add_child(b._box_shape(size, Transform3D(Basis(), Vector3(0, size.y * 0.5, 0))))
	camp_root.add_child(body)
	return body


static func _spec(id: String) -> Array:
	for s in ITEMS:
		if s[0] == id:
			return s
	return ["", "", ""]


## A player looks: what they see, nothing more.
func look(id: String, p: PlayerRig) -> void:
	var st := get_tree().get_first_node_in_group("story") as Story
	if st != null:
		st.flags["seen_" + id] = true
	p.say(String(_spec(id)[2]), 8.0)


func seen_count() -> int:
	var st := get_tree().get_first_node_in_group("story") as Story
	if st == null:
		return 0
	var n := 0
	for s in ITEMS:
		if st.flags.has("seen_" + String(s[0])):
			n += 1
	return n


# --- realistic pressed sand footprints ------------------------------------------------

## Build a contoured boot-sole mesh (forefoot, arch waist, heel) pressed flat into sand.
static func _boot_sole_mesh() -> ArrayMesh:
	var outline := PackedVector2Array([
		Vector2(-0.048, -0.145), Vector2(0.048, -0.145),
		Vector2(0.068, -0.075), Vector2(0.062, -0.010),
		Vector2(0.040, 0.035), Vector2(0.052, 0.090),
		Vector2(0.046, 0.140), Vector2(-0.046, 0.140),
		Vector2(-0.052, 0.090), Vector2(-0.040, 0.035),
		Vector2(-0.062, -0.010), Vector2(-0.068, -0.075),
	])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := outline.size()
	var top_y := 0.012
	var bot_y := -0.012
	for i in n:
		var a := outline[i]
		var b := outline[(i + 1) % n]
		# Top face (+Y)
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(0.0, top_y, 0.0))
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(b.x, top_y, b.y))
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(a.x, top_y, a.y))
		# Side rim
		var e := b - a
		var nrm := Vector3(e.y, 0.0, -e.x).normalized()
		var a0 := Vector3(a.x, bot_y, a.y)
		var b0 := Vector3(b.x, bot_y, b.y)
		var a1 := Vector3(a.x, top_y, a.y)
		var b1 := Vector3(b.x, top_y, b.y)
		for v in [a0, b0, b1, a0, b1, a1]:
			st.set_normal(nrm)
			st.add_vertex(v)
	return st.commit()


## One continuous left-right trail of pressed sand footprints curving naturally from
## Naresh's photo spot up the cleared sandy corridor and east stone steps into camp.
func _footprints(b, from: Vector3, to: Vector3) -> void:
	var centre: Vector3 = b.ROSE_CENTRE
	var entry: Vector3 = b.poi.get("roses_entry", to)
	var entry_in: Vector3 = centre + (Vector3(entry.x - centre.x, 0, entry.z - centre.z)).normalized() * 25.5
	var mid_sand: Vector3 = from.lerp(entry, 0.50) + Vector3(0.0, 0.0, -1.5)
	var ctrl: Array[Vector2] = [
		Vector2(from.x, from.z),
		Vector2(mid_sand.x, mid_sand.z),
		Vector2(entry.x, entry.z),
		Vector2(entry_in.x, entry_in.z),
		Vector2(to.x, to.z),
	]
	# Dense Catmull-Rom curve through waypoints, then uniform arc-length resampling at STEP
	var dense: Array[Vector2] = []
	for seg in ctrl.size() - 1:
		var p0: Vector2 = ctrl[maxi(seg - 1, 0)]
		var p1: Vector2 = ctrl[seg]
		var p2: Vector2 = ctrl[seg + 1]
		var p3: Vector2 = ctrl[mini(seg + 2, ctrl.size() - 1)]
		var sub := 24
		for j in sub:
			var t := float(j) / float(sub)
			var t2 := t * t
			var t3 := t2 * t
			var q := 0.5 * (
				(2.0 * p1) +
				(-p0 + p2) * t +
				(2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 +
				(-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
			)
			dense.append(q)
	dense.append(ctrl[ctrl.size() - 1])

	var resampled: Array[Vector2] = [dense[0]]
	var acc := 0.0
	for i in range(1, dense.size()):
		var prev := dense[i - 1]
		var cur := dense[i]
		var seg_l := prev.distance_to(cur)
		if seg_l < 0.0001:
			continue
		var d_rem := seg_l
		var p_a := prev
		while acc + d_rem >= STEP:
			var need := STEP - acc
			var u := need / d_rem
			var pt := p_a.lerp(cur, u)
			resampled.append(pt)
			p_a = pt
			d_rem -= need
			acc = 0.0
		acc += d_rem
	if resampled[resampled.size() - 1].distance_to(dense[dense.size() - 1]) > 0.35:
		resampled.append(dense[dense.size() - 1])

	var n := resampled.size()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _boot_sole_mesh()
	mm.instance_count = n
	var rng := RandomNumberGenerator.new()
	rng.seed = 51
	var plaza_y := Landscape.plateau_height(LevelBuilder.MOUNDS[0]) + 0.08
	var entry2 := Vector2(entry.x, entry.z)
	for i in n:
		var p2 := resampled[i]
		var p_prev := resampled[maxi(i - 1, 0)]
		var p_next := resampled[mini(i + 1, n - 1)]
		var dir2 := (p_next - p_prev).normalized()
		if dir2.length_squared() < 0.01:
			dir2 = Vector2(-1.0, 0.0)
		var side2 := Vector2(-dir2.y, dir2.x)
		var lr := 0.13 if i % 2 == 0 else -0.13
		var at2 := p2 + side2 * lr
		var y: float = b._h(at2.x, at2.y)
		var d_plaza := at2.distance_to(Vector2(centre.x, centre.z))
		if d_plaza < 29.8:
			y = maxf(y, plaza_y)
		elif at2.distance_to(entry2) < 4.5:
			# On the east stone steps: ease smoothly up to plaza top
			var su := clampf((35.2 - d_plaza) / 5.4, 0.0, 1.0)
			y = maxf(y, lerpf(b._h(at2.x, at2.y), plaza_y, su))
		var at := Vector3(at2.x, y + 0.024, at2.y)
		var toe_out := (0.07 if i % 2 == 0 else -0.07) + rng.randf_range(-0.06, 0.06)
		var yaw := atan2(-dir2.x, -dir2.y) + toe_out
		var xf := Transform3D(Basis(Vector3.UP, yaw), at)
		mm.set_instance_transform(i, xf)
		print_points.append(at)

	prints = MultiMeshInstance3D.new()
	prints.name = "Footprints"
	prints.multimesh = mm
	prints.material_override = ToonMat.make(Color(0.46, 0.39, 0.29), 0.0)
	prints.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.world.add_child(prints)

	# Look prompt along the sandy start of the footprint trail
	var body := StaticBody3D.new()
	body.name = "Evidence_prints"
	body.collision_layer = 4           # an interactable, not something you bump into
	body.set_meta("tag_name", "the footprints")
	body.set_meta("prompt", "Look at the footprints")
	body.set_meta("callback", func(p): look("prints", p))
	var idx_mid := clampi(int(n * 0.18), 1, n - 2)
	var mid := print_points[idx_mid]
	var dir_mid := (print_points[mini(idx_mid + 4, n - 1)] - print_points[maxi(idx_mid - 4, 0)])
	dir_mid.y = 0.0
	dir_mid = dir_mid.normalized()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.6, 0.25, 28.0)
	cs.shape = sh
	body.add_child(cs)
	body.position = mid + Vector3.UP * 0.1
	body.basis = Basis(Vector3.UP, atan2(-dir_mid.x, -dir_mid.z))
	b.world.add_child(body)
	b.poi["footprints"] = mid


# --- while he packs & camera timer blink ----------------------------------------------

## The story jumped (F1) or DevMenu reset: his packing starts over.
func match_story() -> void:
	_greet_t = 0.0
	_pack_t = 0.0


func reset() -> void:
	match_story()


func _set_camp_visible(show: bool) -> void:
	camp_root.visible = show
	for ch in camp_root.get_children():
		if ch is StaticBody3D:
			for sh in ch.get_children():
				if sh is CollisionShape3D:
					(sh as CollisionShape3D).disabled = not show


func _physics_process(delta: float) -> void:
	# Blink the camera's red 10 s self-timer lamp while camp is visible
	if camp_root != null and camp_root.visible and _timer_lamp_mat != null:
		_blink_t += delta
		var on := fmod(_blink_t, 0.95) < 0.45
		_timer_lamp_mat.emission_energy_multiplier = 3.4 if on else 0.25
		_timer_lamp_mat.albedo_color = Color(1.0, 0.16, 0.08) if on else Color(0.35, 0.06, 0.05)

	var st := get_tree().get_first_node_in_group("story") as Story
	var ro := get_tree().get_first_node_in_group("roses") as Roses
	if st == null or ro == null:
		return
	var show_camp: bool = ro.phase in ["done", "sinking", "gone"] and st.flags.has("roses_open")
	if camp_root.visible != show_camp:
		_set_camp_visible(show_camp)
	var boot := get_tree().current_scene
	var nz: Naresh = boot.naresh if boot != null else null
	if not st.flags.has("naresh_met") or nz == null or not is_instance_valid(nz):
		return
	if not st.flags.has("packing"):
		_greet_t += delta
		if _greet_t < GREET_S:
			return                  # "You came!" first
		st.flags["packing"] = true
		_pack_t = 0.0
		var p := nz.leader if nz.leader != null else (boot.players[0] as PlayerRig)
		nz.command(p, "go", null, pack_spot)
		nz.say("Hang on, let me pack up. My friend's gone for a walk, he'll be back in a bit.")
	if st.flags.has("packed"):
		return
	_pack_t += delta
	if seen_count() >= PACK_MIN or _pack_t >= PACK_MAX_S:
		st.flags["packed"] = true
		var p2 := nz.job_for if nz.job_for != null else (boot.players[0] as PlayerRig)
		nz.command(p2, "follow")
		nz.say("All packed! He says he'll catch us up.")
