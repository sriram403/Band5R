class_name Bessi
extends Node

## E2/E3, Bessi beach (design/BESSI.md, puzzle #8 "The photo"): a lived-in dusk
## promenade (~500 m) with a south beach car park & low stone bollards, unevenly
## spaced lit stalls (with Naresh's note at the Radio Chai Stall), 3 look-alike
## teal kiosks, 4 masted fishing boats, a camera stone ledge, upgraded memorial,
## fixed red-and-white lighthouse, and rolling evening surf.
##
## From the camera stone ledge at PHOTO_SPOT, the memorial's spire stands 129 m
## ahead with the lighthouse 207 m beyond it, its lamp perched right on the
## spire's tip (computed from LEDGE eye height, so standing flat on the ground
## visibly drops the lantern into the spire). At ~48 deg NE, the TRUE teal kiosk
## and boat "07"'s stepped mast line up straight behind the kiosk roof.

const SIGNAL_R := 420.0                      ## m from the roses: no nav signal inside this
const PHOTO_SPOT := Vector2(1877.4, 625.0)   ## E3: camera stone ledge on the seaward promenade edge
const LIGHTHOUSE := Vector2(1905.0, 290.0)   ## on the rocks, just off the north end of the beach
const MEMORIAL_AHEAD := 129.0                ## m from the photo spot to the memorial, on the line
const PROM_FROM := 315.0                     ## the promenade runs from here...
const PROM_TO := 880.0                       ## ...to here (z), along the stalls
const PROM_IN := 56.0                        ## m inland of the waterline: its landward edge
const PROM_OUT := 44.0                       ## and its seaward edge
const BEAM_TURN := 8.0                       ## s for one turn of the lighthouse beam
const LEDGE_H := 0.72                        ## m above promenade surface for the camera stone ledge
const VAN_PARK_YAW := -0.384                 ## rad (~-22 deg): parked NNE facing bollards & promenade

## E3, the photo's second pair: TRUE teal kiosk + boat "07" with stepped mast,
## ~48.4 deg clockwise from the memorial-lighthouse line (clear of BOAT_Z = 585).
const PHOTO_DIR2 := Vector2(0.80, -0.60)
const KIOSK_AT := 17.0                       ## m from PHOTO_SPOT
const MAST_AT := 43.0                        ## m from PHOTO_SPOT (boat "07" at z~599, 15 m clear of BOAT_Z=585)
const MAST_H := 8.5                          ## m mast height above hull deck
const FOUND_HOLD := 1.2                      ## legacy constant (button replaces auto-trigger)
const FACE_DEG := 35.0                       ## ...within this of the memorial
const PHOTO_DELAY := 6.0                     ## s after the photo objective starts, it arrives
const PHOTO_FOV := 58.0                      ## vertical degrees: both pairs and Naresh in frame
const BUTTON_RADIUS := 1.5                   ## horizontal m around naresh_photo_spot
const BUTTON_HOLD_S := 2.0                   ## s standing still on the buried stone button
const BUTTON_MAX_SPEED := 1.2                ## m/s horizontal: walking/sprinting past won't fire it

## Rolling evening surf (S3)
const SURF_FROM := 320.0
const SURF_TO := 880.0
const SURF_PERIOD := 8.0                     ## s per wave wash cycle
const SURF_COOLDOWN := 3.0                   ## s between wave splashes per player
const SURF_WET_S := 5.0                      ## s of wet footprints after a wave splash

## Open sand access gaps along the seaward stone kerb (each ~8.5 m wide;
## z=585.0 is the wide, smooth Boatyard Slipway Ramp aligned straight from Boat "12" to the van).
## z=395 matches PlayTest.t_beach's sand-to-promenade step check; 617 & 633 flank photo_ledge.
const KERB_GAPS := [340.0, 395.0, 455.0, 515.0, 585.0, 617.0, 633.0, 688.0, 745.0, 805.0, 860.0]

const RADIO_NOTE_TEXT := "Best tea on the beach. My friend took our picture further down the walk, where the lighthouse lamp sits right on the memorial's point. Still trying to get the boat's mast right behind the kiosk roof. - N"

var beam: Node3D
var radio: AudioStreamPlayer3D
var signal_lost := false
var lights: Array[Light3D] = []
var _roses := Vector3(1720, 0, 640)
var photo: Alignment                         ## the two pairs (E3)
var photo_xf := Transform3D.IDENTITY         ## the camera that took it
var _naresh_spot := Vector3.ZERO
var _ledge_top_y := 0.0
var _found_t := 0.0
var _photo_t := -1.0
var _taking := false
var button_t := 0.0                          ## live hold timer on buried stone button (tests read)
var button_clicked := false
var button_who := -1                         ## player index who clicked the buried stone button
var last_snap_eval := {}                     ## diagnostic dict of last snap during #8 (tests read)
var _button_shift_puffed := false

# Surf runtime state
var _surf_mat: ShaderMaterial
var _surf_t := 0.0
var _surf_cd: Dictionary = {}                ## PlayerRig -> cooldown s
var _surf_wet: Dictionary = {}               ## PlayerRig -> wet footprint timer s
var _surf_last_print: Dictionary = {}        ## PlayerRig -> Vector3
var _surf_print_side: Dictionary = {}        ## PlayerRig -> int (+/-1)
var _surf_root: Node3D


func setup(b) -> void:
	add_to_group("bessi")
	_roses = b.ROSE_CENTRE
	var root := Node3D.new()
	root.name = "BessiArrival"
	b.world.add_child(root)
	_surf_root = Node3D.new()
	_surf_root.name = "SurfPrints"
	root.add_child(_surf_root)
	_promenade(b, root)
	_carpark(b, root)
	_stalls_and_lamps(b, root)
	_camera_ledge(b, root)
	var m := _memorial(b, root)
	_lighthouse(b, root, m)
	_photo_pair(b, root)
	_decoys_and_boats(b, root)
	_build_surf(b, root)
	_optimize_draw_calls(root)


## Clean puzzle state reset (DevMenu jumps to Puzzles -> The photo).
func reset() -> void:
	_found_t = 0.0
	_photo_t = -1.0
	_taking = false
	button_t = 0.0
	button_clicked = false
	button_who = -1
	last_snap_eval = {}
	_button_shift_puffed = false
	_surf_cd.clear()
	_surf_wet.clear()
	_surf_last_print.clear()
	_surf_print_side.clear()
	if _surf_root != null:
		for c in _surf_root.get_children():
			c.queue_free()


## A waterline point: where the sand meets the sea at `z`.
static func shore_x(z: float) -> float:
	return Landscape.coast_inland(0.0, z)


func _physics_process(delta: float) -> void:
	if beam != null:
		beam.rotate_y(delta * TAU / BEAM_TURN)
	_update_surf(delta)
	_photo_story(delta)
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van != null:
		var c := _roses
		signal_lost = Vector2(van.global_position.x - c.x, van.global_position.z - c.z).length() < SIGNAL_R
		van.nav_signal_lost = signal_lost


# --- the promenade & seawall kerb ---------------------------------------------------

## Paving slabs 10 m long along the stalls, tilted to follow the sand cleanly,
## plus a low weathered stone seawall kerb along the seaward edge with wide open
## sand-access steps every ~55-65 m.
func _promenade(b, root: Node3D) -> void:
	var body := StaticBody3D.new()
	body.name = "Promenade"
	root.add_child(body)
	var paving := ToonMat.make(Color(0.76, 0.72, 0.64), 0.02)
	var slab_alt := ToonMat.make(Color(0.68, 0.65, 0.59), 0.02)
	var kerb_mat := ToonMat.make(Color(0.56, 0.54, 0.50), 0.02)
	var kerb_cap := ToonMat.make(Color(0.66, 0.63, 0.57), 0.02)
	var z := PROM_FROM
	var k := 0
	while z < PROM_TO:
		var z1 := minf(z + 10.0, PROM_TO)
		var a := _prom_point(b, z, PROM_IN)
		var c := _prom_point(b, z, PROM_OUT)
		var a1 := _prom_point(b, z1, PROM_IN)
		var c1 := _prom_point(b, z1, PROM_OUT)
		var mid := (a + c + a1 + c1) * 0.25
		var across := ((c - a) + (c1 - a1)) * 0.5
		var along := ((a1 - a) + (c1 - c)) * 0.5
		var up := along.cross(across).normalized()
		if up.y < 0.0:
			up = -up
		var basis := Basis(across.normalized(), up, along.normalized()).orthonormalized()
		var size := Vector3(across.length(), 0.6, along.length() + 0.06)
		var xf := Transform3D(basis, mid + up * (0.14 - 0.30))
		var slab := Build.box(size, paving if k % 2 == 0 else slab_alt, Vector3.ZERO, Vector3.ZERO, "Slab%d" % k)
		slab.transform = xf
		body.add_child(slab)
		body.add_child(b._box_shape(size, xf))
		z = z1
		k += 1

	# Low weathered stone seawall kerb along seaward edge (PROM_OUT) with open step gaps
	var kerb_body := StaticBody3D.new()
	kerb_body.name = "SeawallKerb"
	root.add_child(kerb_body)
	var kz := PROM_FROM + 2.0
	var seg_i := 0
	while kz < PROM_TO - 2.0:
		var kz1 := minf(kz + 6.0, PROM_TO - 2.0)
		var zm := (kz + kz1) * 0.5
		if not _in_kerb_gap(zm) and absf(zm - PHOTO_SPOT.y) > 2.2:
			var p0 := _prom_point(b, kz, PROM_OUT + 0.35)
			var p1 := _prom_point(b, kz1, PROM_OUT + 0.35)
			var mid := (p0 + p1) * 0.5
			var along := p1 - p0
			var len_z := along.length() + 0.08
			var dir_z := along.normalized()
			var right_x := Vector3.UP.cross(dir_z).normalized()
			var up_v := dir_z.cross(right_x).normalized()
			var kb := Basis(right_x, up_v, dir_z).orthonormalized()
			# Wall sits 0.45 m above promenade top (+0.14), sunk 0.35 m below
			var wall_h := 0.80
			var wxf := Transform3D(kb, mid + Vector3.UP * (0.14 + 0.45 - wall_h * 0.5))
			var wall := Build.box(Vector3(0.46, wall_h, len_z), kerb_mat, Vector3.ZERO, Vector3.ZERO, "Kerb%d" % seg_i)
			wall.transform = wxf
			kerb_body.add_child(wall)
			var cxf := Transform3D(kb, mid + Vector3.UP * (0.14 + 0.45))
			var cap := Build.box(Vector3(0.54, 0.08, len_z + 0.04), kerb_cap, Vector3.ZERO, Vector3.ZERO, "KerbCap%d" % seg_i)
			cap.transform = cxf
			kerb_body.add_child(cap)
			kerb_body.add_child(b._box_shape(Vector3(0.50, wall_h + 0.08, len_z), wxf))
			seg_i += 1
		kz = kz1

	# Smooth stone access ramps inside every kerb gap so players & rolling barrels glide cleanly
	# from sand onto the promenade. At z = 585.0 (Boatyard Slipway), build a wide, ultra-gentle
	# double-ended rolling slipway (both seaward sand->promenade AND inland promenade->grass)!
	var step_mat := ToonMat.make(Color(0.68, 0.65, 0.59), 0.016)
	var curb_mat := ToonMat.make(Color(0.54, 0.52, 0.48), 0.014)
	for gz in KERB_GAPS:
		var is_boatyard := absf(gz - 585.0) < 1.0
		var ramp_w := 10.6 if is_boatyard else 6.8
		var in_off := 0.45 if is_boatyard else 0.25
		var out_off := 5.55 if is_boatyard else 3.35
		var p_in := _prom_point(b, gz, PROM_OUT + in_off) + Vector3.UP * 0.14
		var p_out := _prom_point(b, gz, PROM_OUT - out_off) + Vector3.DOWN * 0.08
		var ramp_v := p_out - p_in
		var rx := ramp_v.normalized()
		var ry := Vector3.BACK.cross(rx).normalized()
		var rz := rx.cross(ry).normalized()
		var r_basis := Basis(rx, ry, rz).orthonormalized()
		var r_size := Vector3(ramp_v.length(), 0.36, ramp_w)
		var r_xf := Transform3D(r_basis, (p_in + p_out) * 0.5 - ry * 0.18)
		var step := Build.box(r_size, step_mat, Vector3.ZERO, Vector3.ZERO, "BoatyardSeaRamp" if is_boatyard else "SandStep")
		step.transform = r_xf
		body.add_child(step)
		body.add_child(b._box_shape(r_size, r_xf))
		if is_boatyard:
			# Subtle bevelled low edge curbs strictly outside the 10.2 m clear rolling width
			for side_s in [-1.0, 1.0]:
				var c_off: Vector3 = rz * (float(side_s) * (ramp_w * 0.5 + 0.14)) + ry * 0.05
				var c_xf := Transform3D(r_basis, (p_in + p_out) * 0.5 - ry * 0.12 + c_off)
				var curb := Build.box(Vector3(ramp_v.length() - 0.35, 0.28, 0.28), curb_mat, Vector3.ZERO, Vector3.ZERO, "BoatyardSeaCurb")
				curb.transform = c_xf
				body.add_child(curb)
			# Matching wide, gentle inland apron ramp (promenade -> grass slope toward boat_van_park)
			var land_in := _prom_point(b, gz + 1.5, PROM_IN - 0.45) + Vector3.UP * 0.14
			var land_out := _prom_point(b, gz + 1.5, PROM_IN + 5.05) + Vector3.DOWN * 0.08
			var lv := land_out - land_in
			var lx := lv.normalized()
			var ly := Vector3.FORWARD.cross(lx).normalized()
			if ly.y < 0.0:
				ly = -ly
			var lz := lx.cross(ly).normalized()
			var l_basis := Basis(lx, ly, lz).orthonormalized()
			var l_size := Vector3(lv.length(), 0.36, 11.2)
			var l_xf := Transform3D(l_basis, (land_in + land_out) * 0.5 - ly * 0.18)
			var land_ramp := Build.box(l_size, step_mat, Vector3.ZERO, Vector3.ZERO, "BoatyardLandRamp")
			land_ramp.transform = l_xf
			body.add_child(land_ramp)
			body.add_child(b._box_shape(l_size, l_xf))
			b.poi["boatyard_ramp"] = (p_in + p_out) * 0.5

	b.poi["promenade_north"] = _prom_point(b, PROM_FROM + 20.0, (PROM_IN + PROM_OUT) * 0.5) + Vector3.UP * 0.1
	b.poi["promenade_south"] = _prom_point(b, PROM_TO - 24.0, (PROM_IN + PROM_OUT) * 0.5) + Vector3.UP * 0.1


static func _in_kerb_gap(z: float) -> bool:
	for gz in KERB_GAPS:
		var half_w := 6.2 if absf(gz - 585.0) < 1.0 else 4.5
		if absf(z - gz) < half_w:
			return true
	return false


func _prom_point(b, z: float, inland: float) -> Vector3:
	var x := shore_x(z) - inland
	return Vector3(x, b._h(x, z), z)


## Keep Bessi's split-screen promenade framerate high (>= 110 fps) without
## touching any landmark needed in Naresh's photo (Lighthouse, Memorial, Kiosk, MastBoat).
func _optimize_draw_calls(root: Node3D) -> void:
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var p := String(root.get_path_to(mi))
		var max_dim := mi.mesh.get_aabb().size.length()
		if p.begins_with("Promenade/"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif p.begins_with("SeawallKerb/"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 220.0
		elif p.begins_with("SouthCarPark/"):
			if max_dim < 2.2:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 220.0
		elif p.begins_with("PromenadeStalls/"):
			if max_dim < 1.6:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.visibility_range_end = 110.0
			else:
				mi.visibility_range_end = 260.0
		elif p.begins_with("BessiDecoys/"):
			if max_dim < 1.6:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.visibility_range_end = 130.0
			else:
				mi.visibility_range_end = 260.0
		elif max_dim < 1.2 and not p.begins_with("Lighthouse/") and not p.begins_with("Memorial/"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- south beach car park & low stone bollards --------------------------------------

## Lived-in south car park (z ~ 841..871, ~230 m south of PHOTO_SPOT so the van
## is never in Naresh's photo), sealed from the promenade & sand by low stone
## bollards (0.90 m tall, 1.65 m spacing: players walk through, van is blocked).
func _carpark(b, root: Node3D) -> void:
	var cp_root := Node3D.new()
	cp_root.name = "SouthCarPark"
	root.add_child(cp_root)

	var cp_x: float = LevelBuilder.BESSI_CARPARK.x
	var cp_z: float = LevelBuilder.BESSI_CARPARK.z
	var cp_y: float = b._h(cp_x, cp_z)

	# Paved concrete/tarmac pad flush with the flattened pad terrain
	var pad_body := StaticBody3D.new()
	pad_body.name = "ParkingPad"
	cp_root.add_child(pad_body)
	var tarmac := ToonMat.make(Color(0.42, 0.43, 0.44), 0.015)
	var border_mat := ToonMat.make(Color(0.58, 0.56, 0.52), 0.015)
	var paint := ToonMat.flat(Color(0.84, 0.80, 0.68))
	var pad_size := Vector3(22.0, 0.60, 30.0)
	var pad_pos := Vector3(cp_x, cp_y + 0.05 - 0.30, cp_z)
	pad_body.add_child(Build.box(pad_size, tarmac, pad_pos, Vector3.ZERO, "Pad"))
	pad_body.add_child(b._box_shape(pad_size, Transform3D(Basis(), pad_pos)))
	# Subtle weathered concrete curb edging on north/south/east sides
	pad_body.add_child(Build.box(Vector3(22.4, 0.14, 0.35), border_mat, Vector3(cp_x, cp_y + 0.07, cp_z - 15.0), Vector3.ZERO, "EdgeN"))
	pad_body.add_child(Build.box(Vector3(22.4, 0.14, 0.35), border_mat, Vector3(cp_x, cp_y + 0.07, cp_z + 15.0), Vector3.ZERO, "EdgeS"))
	# Faded bay lines on the pad
	for bz in [-9.0, -3.5, 2.0, 7.5]:
		cp_root.add_child(Build.box(Vector3(6.2, 0.015, 0.14), paint, Vector3(cp_x + 4.5, cp_y + 0.06, cp_z + bz), Vector3.ZERO, "BayLine"))

	# Low stone bollards sealing East (promenade), North, and South edges of the car park.
	# Radius 0.22 m, height 0.90 m above ground, spacing 1.65 m -> 1.21 m clear gap
	# (players walk between easily; 2.24 m van is physically blocked).
	var bollard_body := StaticBody3D.new()
	bollard_body.name = "StoneBollards"
	bollard_body.set_meta("tag_name", "the stone bollards")
	cp_root.add_child(bollard_body)
	var b_stone := ToonMat.make(Color(0.60, 0.58, 0.53), 0.018)
	var b_cap := ToonMat.make(Color(0.72, 0.69, 0.63), 0.016)
	var b_band := ToonMat.make(Color(0.84, 0.72, 0.36), 0.01)

	var east_x := cp_x + 11.6   # ~1854.6, right between car park pad and promenade (1861.5)
	var z_n := cp_z - 15.2      # 840.8
	var z_s := cp_z + 15.2      # 871.2
	var x_w := cp_x - 8.0       # 1835.0 (keeps west/NW road approach wide open)

	# East (seaward) bollard line
	var bz := z_n
	while bz <= z_s + 0.1:
		_add_bollard(b, bollard_body, Vector2(east_x, bz), b_stone, b_cap, b_band)
		bz += 1.65
	# North bollard line (prevents driving north behind the stalls onto promenade)
	var bx := x_w
	while bx < east_x - 0.5:
		_add_bollard(b, bollard_body, Vector2(bx, z_n), b_stone, b_cap, b_band)
		bx += 1.65
	# South bollard line (prevents skirting south onto the beach)
	bx = x_w
	while bx < east_x - 0.5:
		_add_bollard(b, bollard_body, Vector2(bx, z_s), b_stone, b_cap, b_band)
		bx += 1.65

	# Flanking coastal boulders & hardy shrubs on NE and SE wings so you cannot
	# drive around either end of the bollard line onto the promenade or sand.
	var flank := StaticBody3D.new()
	flank.name = "CarParkFlanks"
	cp_root.add_child(flank)
	var rock_mat := ToonMat.make(Color(0.48, 0.47, 0.44), 0.02)
	var bush_mat := ToonMat.make(Color(0.24, 0.42, 0.25), 0.02)
	var flank_pts := [
		# SE wing curving from south bollards down to the sand edge
		Vector2(east_x + 2.2, z_s + 2.5), Vector2(east_x + 5.0, z_s + 4.0),
		Vector2(east_x + 8.5, z_s + 5.2), Vector2(east_x + 12.2, z_s + 5.8),
		Vector2(east_x + 16.0, z_s + 6.0),
		# NE wing sealing gap behind the south stalls (z = 838..826)
		Vector2(east_x + 2.2, z_n - 1.5), Vector2(east_x + 1.8, z_n - 5.0),
		Vector2(east_x + 2.0, z_n - 9.0),
		# NW wing boulder cluster bordering the approach entrance
		Vector2(x_w - 2.6, z_n - 0.5), Vector2(x_w - 5.4, z_n - 1.5),
		Vector2(x_w - 2.6, z_s + 0.5), Vector2(x_w - 5.6, z_s + 1.5),
	]
	for i in flank_pts.size():
		var fp: Vector2 = flank_pts[i]
		var fy: float = b._h(fp.x, fp.y)
		var r := 1.05 + fmod(float(i) * 0.37, 0.45)
		flank.add_child(Build.sphere(r, rock_mat, Vector3(fp.x, fy + r * 0.42, fp.y), Vector3(1.15, 0.72, 1.05), "Boulder%d" % i))
		flank.add_child(b._cyl_shape(Vector3(fp.x, fy + 0.65, fp.y), r * 0.95, 1.4))
		if i % 2 == 0:
			flank.add_child(Build.dome(r * 1.15, bush_mat, Vector3(fp.x - 0.7, fy + 0.05, fp.y + 0.6), Vector3(1.0, 0.85, 1.0), "Shrub%d" % i))

	# Weathered coastal signboard: "BESSI BEACH PROMENADE"
	var sign_pos := Vector3(east_x + 1.4, b._h(east_x + 1.4, cp_z - 5.2), cp_z - 5.2)
	var sign_node := StaticBody3D.new()
	sign_node.name = "PromenadeSign"
	sign_node.position = sign_pos
	sign_node.rotation_degrees = Vector3(0, -18, 0) # angled cleanly toward both van & promenade
	cp_root.add_child(sign_node)
	var wood := ToonMat.make(Color(0.46, 0.34, 0.22), 0.015)
	var board_mat := ToonMat.make(Color(0.20, 0.42, 0.46), 0.015)
	var frame_mat := ToonMat.make(Color(0.84, 0.78, 0.64), 0.012)
	sign_node.add_child(Build.cyl(0.08, 2.5, wood, Vector3(0, 1.05, -1.15), Vector3.ZERO, 8, "PostL"))
	sign_node.add_child(Build.cyl(0.08, 2.5, wood, Vector3(0, 1.05, 1.15), Vector3.ZERO, 8, "PostR"))
	sign_node.add_child(Build.box(Vector3(0.12, 1.05, 2.55), frame_mat, Vector3(0, 1.72, 0), Vector3.ZERO, "Frame"))
	sign_node.add_child(Build.box(Vector3(0.14, 0.92, 2.40), board_mat, Vector3(0, 1.72, 0), Vector3.ZERO, "Board"))
	sign_node.add_child(Build.box(Vector3(0.36, 0.10, 2.75), wood, Vector3(0, 2.30, 0), Vector3(0, 0, -6), "Cap"))
	sign_node.add_child(b._box_shape(Vector3(0.30, 2.4, 2.6), Transform3D(Basis(), Vector3(0, 1.2, 0))))
	# Readable from BOTH car park (-X) and promenade (+X)
	sign_node.add_child(Build.label3d("BESSI BEACH\nPROMENADE", Vector3(-0.09, 1.76, 0), Vector3(0, -90, 0), 0.24, Color(0.98, 0.94, 0.80)))
	sign_node.add_child(Build.label3d("BESSI BEACH\nPROMENADE", Vector3(0.09, 1.76, 0), Vector3(0, 90, 0), 0.24, Color(0.98, 0.94, 0.80)))

	# 2 parked block-out scooters/bicycles on the south-east bay of the car park
	_build_scooter(cp_root, Vector3(cp_x + 7.2, cp_y + 0.06, cp_z + 10.2), 118.0, Color(0.76, 0.26, 0.22), "Scooter1")
	_build_scooter(cp_root, Vector3(cp_x + 5.2, cp_y + 0.06, cp_z + 11.4), 102.0, Color(0.26, 0.52, 0.66), "Scooter2")

	# Rusted trash bin + wooden bench near the promenade entry
	_build_bin(b, cp_root, Vector3(east_x + 2.4, b._h(east_x + 2.4, cp_z + 4.8), cp_z + 4.8), "CarParkBin")
	_build_bench(b, cp_root, Vector3(east_x + 2.8, b._h(east_x + 2.8, cp_z + 1.8), cp_z + 1.8), 90.0, "CarParkBench")

	# Save POIs for DevMenu jump and navigation
	var arr_x := shore_x(cp_z) - 52.0
	var arr_y: float = b._h(arr_x, cp_z) + 0.18
	b.poi["bessi_carpark"] = Vector3(cp_x, cp_y + 0.08, cp_z)
	b.poi["bessi_van_park"] = Vector3(cp_x + 1.2, cp_y + 0.06, cp_z + 1.5)
	b.poi["bessi_arrival"] = Vector3(arr_x, arr_y, cp_z)


func _add_bollard(b, body: StaticBody3D, pos2: Vector2, stone: Material, cap: Material, band: Material) -> void:
	var y: float = b._h(pos2.x, pos2.y)
	# Sunk 0.25 m into ground; top stands 0.90 m above ground/pad
	var h := 1.15
	var center_y := y + 0.90 - h * 0.5
	body.add_child(Build.cyl(0.22, h, stone, Vector3(pos2.x, center_y, pos2.y), Vector3.ZERO, 10, "Bollard"))
	body.add_child(Build.cyl(0.24, 0.09, cap, Vector3(pos2.x, y + 0.88, pos2.y), Vector3.ZERO, 10, "BollardCap"))
	body.add_child(Build.cyl(0.228, 0.07, band, Vector3(pos2.x, y + 0.68, pos2.y), Vector3.ZERO, 10, "BollardBand"))
	body.add_child(b._cyl_shape(Vector3(pos2.x, center_y + 0.04, pos2.y), 0.23, h + 0.08))


func _build_scooter(parent: Node3D, pos: Vector3, yaw_deg: float, paint_col: Color, nm: String) -> void:
	var sc := StaticBody3D.new()
	sc.name = nm
	sc.position = pos
	sc.rotation_degrees = Vector3(0, yaw_deg, 6.0)   # slight lean on its kickstand
	parent.add_child(sc)
	var body_m := ToonMat.make(paint_col, 0.012)
	var dark := ToonMat.make(Color(0.16, 0.16, 0.18), 0.01)
	var chrome := ToonMat.make(Color(0.76, 0.78, 0.80), 0.01)
	var seat_m := ToonMat.make(Color(0.24, 0.20, 0.18), 0.01)
	# Wheels
	sc.add_child(Build.cyl(0.24, 0.12, dark, Vector3(0, 0.24, -0.62), Vector3(0, 0, 90), 12, "WheelF"))
	sc.add_child(Build.cyl(0.24, 0.12, dark, Vector3(0, 0.24, 0.58), Vector3(0, 0, 90), 12, "WheelR"))
	# Footboard, leg shield & rear cowling
	sc.add_child(Build.box(Vector3(0.42, 0.10, 0.85), dark, Vector3(0, 0.26, -0.05), Vector3.ZERO, "Floor"))
	sc.add_child(Build.box(Vector3(0.46, 0.62, 0.14), body_m, Vector3(0, 0.60, -0.48), Vector3(-12, 0, 0), "Shield"))
	sc.add_child(Build.box(Vector3(0.48, 0.36, 0.72), body_m, Vector3(0, 0.48, 0.45), Vector3.ZERO, "RearBody"))
	sc.add_child(Build.box(Vector3(0.34, 0.14, 0.62), seat_m, Vector3(0, 0.72, 0.34), Vector3.ZERO, "Seat"))
	# Steering column & handlebars + headlight
	sc.add_child(Build.cyl(0.03, 0.42, chrome, Vector3(0, 0.92, -0.52), Vector3(-12, 0, 0), 6, "Stem"))
	sc.add_child(Build.cyl(0.025, 0.66, chrome, Vector3(0, 1.06, -0.54), Vector3(0, 0, 90), 6, "Handlebar"))
	sc.add_child(Build.sphere(0.08, ToonMat.make(Color(0.95, 0.92, 0.75)), Vector3(0, 1.04, -0.60), Vector3.ONE, "Headlamp"))
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.65, 1.1, 1.75)
	cs.shape = sh
	cs.position = Vector3(0, 0.55, 0)
	sc.add_child(cs)


# --- lived-in promenade stalls, radio chai stall, lamps & string bulbs --------------

## Unevenly spaced lived-in beach stalls in natural clusters along the inland
## edge of the promenade (keeping STORE_Z = 700 completely clear for BessiTasks).
func _stalls_and_lamps(b, root: Node3D) -> void:
	var s_root := Node3D.new()
	s_root.name = "PromenadeStalls"
	root.add_child(s_root)

	# [z, kind, name, wall_col, roof_col, size(x,y,z), yaw_jiggle, lit]
	var stall_specs := [
		[822.0, "closed", "SouthSnackStall", Color(0.48, 0.64, 0.76), Color(0.86, 0.84, 0.78), Vector3(2.8, 2.3, 3.0), -2.5, true],
		[805.0, "radio_chai", "RadioChaiStall", Color(0.84, 0.46, 0.28), Color(0.95, 0.86, 0.64), Vector3(3.1, 2.5, 3.6), 1.5, true],
		[766.0, "corn_cart", "RoastedCornCart", Color(0.66, 0.44, 0.24), Color(0.88, 0.30, 0.24), Vector3(1.8, 2.2, 2.6), -4.0, true],
		[751.0, "closed", "SouthSodaStall", Color(0.82, 0.38, 0.34), Color(0.90, 0.88, 0.80), Vector3(2.9, 2.4, 2.8), 2.0, false],
		# z = 686..714 intentionally kept clear for BessiTasks BatteryStore (STORE_Z = 700.0)
		[668.0, "shells", "ShellBangleShack", Color(0.88, 0.72, 0.30), Color(0.94, 0.90, 0.82), Vector3(3.0, 2.45, 3.4), -1.8, true],
		[648.0, "closed", "IceCreamBooth", Color(0.44, 0.72, 0.56), Color(0.94, 0.92, 0.86), Vector3(2.7, 2.35, 2.7), 3.0, true],
		[568.0, "open_tea", "BajjiStall", Color(0.82, 0.48, 0.26), Color(0.76, 0.78, 0.80), Vector3(3.0, 2.4, 3.2), -2.0, true],
		[546.0, "closed", "SouvenirStall", Color(0.62, 0.58, 0.70), Color(0.88, 0.84, 0.76), Vector3(2.8, 2.3, 2.9), 1.2, true],
		[468.0, "kites", "KiteToyShack", Color(0.36, 0.58, 0.80), Color(0.94, 0.84, 0.42), Vector3(3.1, 2.5, 3.3), -1.5, true],
		[420.0, "closed", "NorthDrinkStall", Color(0.88, 0.82, 0.68), Color(0.74, 0.42, 0.34), Vector3(2.8, 2.35, 2.8), 2.5, false],
		[362.0, "open_tea", "NorthEndTeaKiosk", Color(0.48, 0.60, 0.42), Color(0.92, 0.88, 0.78), Vector3(2.9, 2.4, 3.0), -3.0, true],
	]

	var stall_positions := {}
	for spec in stall_specs:
		var z: float = float(spec[0])
		var kind: String = String(spec[1])
		var nm: String = String(spec[2])
		var wcol: Color = spec[3]
		var rcol: Color = spec[4]
		var sz: Vector3 = spec[5]
		var yaw_d: float = float(spec[6])
		var lit: bool = bool(spec[7])

		var sx := shore_x(z) - (58.2 if kind != "corn_cart" else 56.2)
		var sp := Vector3(sx, b._h(sx, z), z)
		stall_positions[z] = sp
		if kind == "corn_cart":
			_build_corn_cart(b, s_root, sp, yaw_d, wcol, rcol, nm)
		else:
			_build_stall(b, s_root, sp, sz, yaw_d, wcol, rcol, kind, nm, lit)

	# Warm overhead string bulbs slung between two natural stall clusters
	_string_bulbs(s_root, stall_positions[668.0] + Vector3(1.8, 2.8, -1.6), stall_positions[648.0] + Vector3(1.8, 2.7, 1.4), 7, "StringBulbsMid")
	_string_bulbs(s_root, stall_positions[568.0] + Vector3(1.8, 2.7, -1.5), stall_positions[546.0] + Vector3(1.8, 2.7, 1.4), 7, "StringBulbsNorth")

	# Unevenly spaced promenade lamp posts (one slightly leaning, one dead)
	var lamp_specs := [
		[342.0, true, Vector3.ZERO],
		[392.0, true, Vector3.ZERO],
		[444.0, true, Vector3(4.0, 0.0, -7.0)],    # slightly leaning coastal lamp
		[500.0, true, Vector3.ZERO],
		[558.0, true, Vector3.ZERO],
		[608.0, true, Vector3.ZERO],
		[660.0, true, Vector3.ZERO],
		[725.0, false, Vector3(0.0, 0.0, 2.0)],    # dead bulb lamp
		[784.0, true, Vector3.ZERO],
		[836.0, true, Vector3.ZERO],
		[872.0, true, Vector3.ZERO],
	]
	var steel := ToonMat.make(b.C_STEEL, 0.015)
	var glow_on := ToonMat.make(Color(1.0, 0.92, 0.70), 0.0, 0.5, Color(1.0, 0.85, 0.5))
	var glow_off := ToonMat.make(Color(0.32, 0.34, 0.36), 0.01, 0.4)
	for i in lamp_specs.size():
		var lz: float = float(lamp_specs[i][0])
		var is_on: bool = bool(lamp_specs[i][1])
		var tilt: Vector3 = lamp_specs[i][2]
		var lx := shore_x(lz) - 55.2
		var lp := Vector3(lx, b._h(lx, lz), lz)
		var post := StaticBody3D.new()
		post.name = "LampPost%d" % i
		post.position = lp
		post.rotation_degrees = tilt
		s_root.add_child(post)
		post.add_child(Build.cyl(0.14, 0.55, ToonMat.make(Color(0.42, 0.43, 0.45)), Vector3(0, 0.12, 0), Vector3.ZERO, 8, "Base"))
		post.add_child(Build.cyl(0.07, 4.6, steel, Vector3(0, 2.25, 0), Vector3.ZERO, 8, "Pole"))
		post.add_child(Build.box(Vector3(0.75, 0.07, 0.07), steel, Vector3(0.32, 4.48, 0), Vector3(0, 0, 8), "Arm"))
		post.add_child(Build.sphere(0.24, glow_on if is_on else glow_off, Vector3(0.68, 4.42, 0), Vector3(1.0, 0.8, 1.0), "Globe"))
		post.add_child(b._cyl_shape(Vector3(0, 2.2, 0), 0.12, 4.5))
		if is_on:
			var lamp := _light(Color(1.0, 0.86, 0.60), 1.35, 10.5)
			lamp.position = Vector3(0.68, 4.25, 0)
			post.add_child(lamp)
			lights.append(lamp)

	# Lived-in promenade furniture: wooden benches, crooked plastic chairs, rusted bins
	for bz in [378.0, 488.0, 594.0, 658.0, 742.0, 795.0]:
		var bx := shore_x(bz) - 54.6
		_build_bench(b, s_root, Vector3(bx, b._h(bx, bz) + 0.06, bz), 90.0 + fmod(bz, 7.0) - 3.5, "Bench_%d" % int(bz))
	for binz in [426.0, 554.0, 676.0, 758.0, 818.0]:
		var bix := shore_x(binz) - 55.6
		_build_bin(b, s_root, Vector3(bix, b._h(bix, binz) + 0.06, binz), "Bin_%d" % int(binz))
	# Crooked plastic chairs clustered near stalls
	var chair_specs := [
		[820.2, 55.5, 22.0, Color(0.86, 0.34, 0.28)],
		[818.8, 54.7, -34.0, Color(0.86, 0.34, 0.28)],
		[650.5, 55.4, 15.0, Color(0.28, 0.56, 0.82)],
		[649.1, 54.9, 62.0, Color(0.92, 0.88, 0.76)],
		[570.6, 55.3, -18.0, Color(0.32, 0.66, 0.42)],
	]
	for ci in chair_specs.size():
		var cs: Array = chair_specs[ci]
		var cx := shore_x(float(cs[0])) - float(cs[1])
		_build_plastic_chair(s_root, Vector3(cx, b._h(cx, float(cs[0])) + 0.06, float(cs[0])), float(cs[2]), cs[3], "Chair%d" % ci)


func _build_stall(b, parent: Node3D, sp: Vector3, sz: Vector3, yaw_d: float, wall_col: Color, roof_col: Color, kind: String, nm: String, lit: bool) -> void:
	var st := StaticBody3D.new()
	st.name = nm
	st.position = sp
	st.rotation_degrees = Vector3(0, yaw_d, 0)
	parent.add_child(st)
	var wall_m := ToonMat.make(wall_col, 0.016)
	var roof_m := ToonMat.make(roof_col, 0.016)
	var wood_m := ToonMat.make(b.C_WOOD, 0.014)
	var dark_in := ToonMat.make(wall_col.darkened(0.45), 0.01)
	var hx := sz.x * 0.5
	var hz := sz.z * 0.5
	var sink := 0.35

	if kind == "closed":
		st.add_child(Build.box(Vector3(sz.x, sz.y + sink, sz.z), wall_m, Vector3(0, (sz.y - sink) * 0.5, 0), Vector3.ZERO, "Body"))
		st.add_child(b._box_shape(Vector3(sz.x, sz.y + sink, sz.z), Transform3D(Basis(), Vector3(0, (sz.y - sink) * 0.5, 0))))
		# Corrugated metal shutter pulled down on front (+X)
		var shut := ToonMat.make(Color(0.56, 0.58, 0.60), 0.012)
		st.add_child(Build.box(Vector3(0.08, sz.y * 0.72, sz.z * 0.76), shut, Vector3(hx + 0.02, sz.y * 0.42, 0), Vector3.ZERO, "Shutter"))
		for ri in 5:
			st.add_child(Build.box(Vector3(0.11, 0.04, sz.z * 0.75), ToonMat.make(Color(0.44, 0.46, 0.48)), Vector3(hx + 0.03, 0.35 + ri * 0.34, 0), Vector3.ZERO, "Rib"))
	else:
		# Open-counter stall: back wall, two side walls, lower front counter wall, timber counter top
		var t := 0.16
		st.add_child(Build.box(Vector3(t, sz.y + sink, sz.z), wall_m, Vector3(-hx + t * 0.5, (sz.y - sink) * 0.5, 0), Vector3.ZERO, "Back"))
		st.add_child(Build.box(Vector3(sz.x, sz.y + sink, t), wall_m, Vector3(0, (sz.y - sink) * 0.5, -hz + t * 0.5), Vector3.ZERO, "SideL"))
		st.add_child(Build.box(Vector3(sz.x, sz.y + sink, t), wall_m, Vector3(0, (sz.y - sink) * 0.5, hz - t * 0.5), Vector3.ZERO, "SideR"))
		st.add_child(Build.box(Vector3(t, 0.92 + sink, sz.z), wall_m, Vector3(hx - t * 0.5, (0.92 - sink) * 0.5, 0), Vector3.ZERO, "FrontLow"))
		st.add_child(Build.box(Vector3(sz.x - 0.1, 0.12, sz.z - 0.1), dark_in, Vector3(0, 0.06, 0), Vector3.ZERO, "Floor"))
		# Counter ledge projecting toward the promenade (+X)
		st.add_child(Build.box(Vector3(0.58, 0.08, sz.z + 0.1), wood_m, Vector3(hx + 0.12, 0.94, 0), Vector3.ZERO, "Counter"))
		# Front corner posts holding the awning
		for sz_s in [-1.0, 1.0]:
			st.add_child(Build.box(Vector3(0.12, sz.y - 0.9, 0.12), wood_m, Vector3(hx - 0.08, 0.95 + (sz.y - 0.9) * 0.5, sz_s * (hz - 0.12)), Vector3.ZERO, "Post"))
		st.add_child(b._box_shape(Vector3(sz.x + 0.35, sz.y, sz.z), Transform3D(Basis(), Vector3(0.1, sz.y * 0.5, 0))))

	# Slanted roof / awning overhang (+X)
	st.add_child(Build.box(Vector3(sz.x + 1.15, 0.12, sz.z + 0.55), roof_m, Vector3(0.38, sz.y + 0.12, 0), Vector3(0, 0, -9), "Awning"))

	if lit:
		var bulb_p := Vector3(hx + 0.55, sz.y - 0.15, 0) if kind == "closed" else Vector3(hx - 0.25, sz.y - 0.22, 0)
		st.add_child(Build.sphere(0.10, ToonMat.make(Color(1.0, 0.94, 0.72), 0.0, 0.4, Color(1.0, 0.85, 0.5)), bulb_p, Vector3.ONE, "Bulb"))
		var l := _light(Color(1.0, 0.78, 0.48), 1.65, 8.0)
		l.position = bulb_p + Vector3(0.45, -0.1, 0)
		st.add_child(l)
		lights.append(l)

	# Kind-specific lived-in props
	if kind == "radio_chai":
		# Warm signboard
		st.add_child(Build.box(Vector3(0.08, 0.42, 2.3), ToonMat.make(Color(0.95, 0.82, 0.34)), Vector3(hx + 0.75, sz.y + 0.18, 0), Vector3.ZERO, "SignBoard"))
		st.add_child(Build.label3d("CHAI & SNACKS", Vector3(hx + 0.81, sz.y + 0.18, 0), Vector3(0, 90, 0), 0.18, Color(0.18, 0.10, 0.06)))
		# Brass/steel tea kettle + 3 mugs on the counter
		var brass := ToonMat.make(Color(0.84, 0.68, 0.28), 0.01, 0.45)
		st.add_child(Build.cyl(0.14, 0.24, brass, Vector3(hx + 0.08, 1.10, -0.95), Vector3.ZERO, 10, "Kettle"))
		st.add_child(Build.cyl(0.03, 0.16, brass, Vector3(hx + 0.22, 1.14, -0.95), Vector3(0, 0, -45), 6, "Spout"))
		st.add_child(Build.cyl(0.11, 0.03, brass, Vector3(hx + 0.08, 1.24, -0.95), Vector3.ZERO, 10, "KettleLid"))
		var mug_m := ToonMat.make(Color(0.92, 0.90, 0.84), 0.008)
		for mz in [-0.62, -0.44, 0.62]:
			st.add_child(Build.cyl(0.045, 0.09, mug_m, Vector3(hx + 0.15, 1.025, mz), Vector3.ZERO, 8, "Mug"))
		# Two wooden stools in front of the counter
		for stz in [-0.85, 0.85]:
			var sx2 := hx + 0.95
			st.add_child(Build.cyl(0.20, 0.06, wood_m, Vector3(sx2, 0.50, stz), Vector3.ZERO, 10, "StoolTop"))
			st.add_child(Build.cyl(0.05, 0.50, wood_m, Vector3(sx2, 0.25, stz), Vector3.ZERO, 6, "StoolLeg"))
		# Vintage radio softly playing radio_tune.wav
		var rad_p := Vector3(hx + 0.05, 1.10, 0.95)
		st.add_child(Build.box(Vector3(0.22, 0.24, 0.40), ToonMat.make(Color(0.55, 0.22, 0.18), 0.01), rad_p, Vector3(0, -16, 0), "RadioSet"))
		st.add_child(Build.box(Vector3(0.02, 0.14, 0.22), ToonMat.make(Color(0.86, 0.80, 0.62)), rad_p + Vector3(0.11, 0.0, -0.04), Vector3(0, -16, 0), "RadioDial"))
		radio = AudioStreamPlayer3D.new()
		radio.name = "Radio"
		var stream := load("res://audio/radio_tune.wav") as AudioStreamWAV
		if stream != null:
			stream = stream.duplicate() as AudioStreamWAV
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = int(stream.get_length() * stream.mix_rate)
			radio.stream = stream
		radio.volume_db = -10.0
		radio.unit_size = 3.0
		radio.max_distance = 45.0
		radio.autoplay = true
		radio.position = rad_p
		st.add_child(radio)
		# Naresh's note resting on the counter under/beside a teacup, angled toward the reader
		var note := NareshNote.make(st, "bessi_radio_chai", Vector3(hx + 0.24, 1.07, 0.05), 90.0, RADIO_NOTE_TEXT)
		note.rotation_degrees = Vector3(-40.0, 90.0, 0.0)
		# Small teacup holding down the note's corner on the counter
		st.add_child(Build.cyl(0.055, 0.08, ToonMat.make(Color(0.84, 0.34, 0.26), 0.008), Vector3(hx + 0.12, 1.02, 0.20), Vector3.ZERO, 8, "NoteTeacup"))
		b.poi["radio_stall"] = sp + Vector3(3.2, 0.1, 0.0)
	elif kind == "shells":
		# Back shelf with colorful shells & bangle stacks
		st.add_child(Build.box(Vector3(0.32, 0.06, sz.z - 0.5), wood_m, Vector3(-hx + 0.42, 1.45, 0), Vector3.ZERO, "Shelf"))
		var bangle_cols := [Color(0.92, 0.28, 0.34), Color(0.96, 0.78, 0.24), Color(0.28, 0.72, 0.74), Color(0.86, 0.42, 0.76)]
		for bi in 4:
			st.add_child(Build.cyl(0.07, 0.18, ToonMat.make(bangle_cols[bi], 0.008), Vector3(-hx + 0.42, 1.56, -0.9 + bi * 0.6), Vector3.ZERO, 10, "Bangles"))
		for si in 4:
			st.add_child(Build.sphere(0.08, ToonMat.make(Color(0.96, 0.90, 0.82), 0.008), Vector3(hx + 0.12, 1.03, -0.75 + si * 0.5), Vector3(1.2, 0.7, 0.9), "Shell"))
	elif kind == "kites":
		var kite_cols := [Color(0.94, 0.30, 0.26), Color(0.96, 0.82, 0.24), Color(0.34, 0.78, 0.48)]
		for ki in 3:
			st.add_child(Build.box(Vector3(0.04, 0.42, 0.42), ToonMat.make(kite_cols[ki], 0.01), Vector3(hx + 0.65, sz.y - 0.35, -0.9 + ki * 0.9), Vector3(45, 0, 0), "Kite"))
	elif kind == "open_tea":
		var brass2 := ToonMat.make(Color(0.76, 0.66, 0.34), 0.01)
		st.add_child(Build.cyl(0.12, 0.20, brass2, Vector3(hx + 0.10, 1.08, -0.4), Vector3.ZERO, 8, "Kettle"))
		for stz in [-0.6, 0.5]:
			st.add_child(Build.cyl(0.18, 0.06, wood_m, Vector3(hx + 0.85, 0.48, stz), Vector3.ZERO, 8, "StoolTop"))
			st.add_child(Build.cyl(0.045, 0.48, wood_m, Vector3(hx + 0.85, 0.24, stz), Vector3.ZERO, 6, "StoolLeg"))


func _build_corn_cart(b, parent: Node3D, sp: Vector3, yaw_d: float, wood_col: Color, canopy_col: Color, nm: String) -> void:
	var cart := StaticBody3D.new()
	cart.name = nm
	cart.position = sp
	cart.rotation_degrees = Vector3(0, yaw_d, 0)
	parent.add_child(cart)
	var wood_m := ToonMat.make(wood_col, 0.014)
	var iron_m := ToonMat.make(Color(0.24, 0.24, 0.26), 0.012)
	var canopy_m := ToonMat.make(canopy_col, 0.015)
	var stripe_m := ToonMat.make(Color(0.96, 0.92, 0.84), 0.012)
	# Cart bed + two large wooden spoked wheels
	cart.add_child(Build.box(Vector3(1.35, 0.45, 2.2), wood_m, Vector3(0, 0.78, 0), Vector3.ZERO, "Bed"))
	cart.add_child(Build.cyl(0.42, 0.10, wood_m, Vector3(0, 0.42, -1.16), Vector3(90, 0, 0), 12, "WheelL"))
	cart.add_child(Build.cyl(0.42, 0.10, wood_m, Vector3(0, 0.42, 1.16), Vector3(90, 0, 0), 12, "WheelR"))
	# Canopy posts & striped canopy
	for px in [-0.62, 0.62]:
		for pz in [-1.02, 1.02]:
			cart.add_child(Build.cyl(0.04, 1.35, wood_m, Vector3(px, 1.62, pz), Vector3.ZERO, 6, "Post"))
	cart.add_child(Build.box(Vector3(1.75, 0.10, 2.55), canopy_m, Vector3(0.05, 2.32, 0), Vector3(0, 0, -7), "Canopy"))
	cart.add_child(Build.box(Vector3(1.78, 0.12, 0.45), stripe_m, Vector3(0.05, 2.33, 0), Vector3(0, 0, -7), "CanopyStripe"))
	# Charcoal braizer with warm glowing coals + corn cobs
	cart.add_child(Build.box(Vector3(0.68, 0.22, 0.78), iron_m, Vector3(0.20, 1.08, -0.45), Vector3.ZERO, "Brazier"))
	var coal_m := ToonMat.make(Color(1.0, 0.36, 0.10), 0.0, 0.4, Color(1.0, 0.32, 0.06))
	cart.add_child(Build.box(Vector3(0.56, 0.08, 0.66), coal_m, Vector3(0.20, 1.20, -0.45), Vector3.ZERO, "Coals"))
	var corn_m := ToonMat.make(Color(0.95, 0.84, 0.28), 0.008)
	for ci in 5:
		cart.add_child(Build.cyl(0.045, 0.24, corn_m, Vector3(0.18 + (ci % 2) * 0.12, 1.06 + (ci / 3) * 0.08, 0.42 + (ci % 3) * 0.11), Vector3(0, 18 * ci, 90), 8, "Corn"))
	var ember := _light(Color(1.0, 0.56, 0.22), 1.4, 6.5)
	ember.position = Vector3(0.35, 1.48, -0.45)
	cart.add_child(ember)
	lights.append(ember)
	cart.add_child(b._box_shape(Vector3(1.5, 2.3, 2.4), Transform3D(Basis(), Vector3(0, 1.15, 0))))


func _string_bulbs(parent: Node3D, a: Vector3, c: Vector3, count: int, nm: String) -> void:
	var n := Node3D.new()
	n.name = nm
	parent.add_child(n)
	var wire_m := ToonMat.flat(Color(0.14, 0.14, 0.16))
	var bulb_m := ToonMat.make(Color(1.0, 0.88, 0.55), 0.0, 0.4, Color(1.0, 0.82, 0.42))
	var prev := a
	for i in range(1, count + 2):
		var t := float(i) / float(count + 1)
		var sag := sin(t * PI) * 0.65
		var p := a.lerp(c, t) - Vector3(0, sag, 0)
		var seg := p - prev
		var mid := (prev + p) * 0.5
		var wire := Build.cyl(0.015, seg.length(), wire_m, Vector3.ZERO, Vector3.ZERO, 4, "Wire")
		var up := seg.normalized()
		var side := up.cross(Vector3.UP)
		if side.length() < 0.01:
			side = Vector3.RIGHT
		side = side.normalized()
		wire.transform = Transform3D(Basis(side, up, side.cross(up).normalized()), mid)
		n.add_child(wire)
		if i <= count:
			n.add_child(Build.sphere(0.07, bulb_m, p + Vector3(0, -0.07, 0), Vector3.ONE, "StringBulb"))
		prev = p
	# One shared warm OmniLight in the middle of the string (keeps light budget lean)
	var mid_l := _light(Color(1.0, 0.82, 0.48), 1.2, 9.5)
	mid_l.position = a.lerp(c, 0.5) - Vector3(0, 0.75, 0)
	n.add_child(mid_l)
	lights.append(mid_l)


func _build_bench(b, parent: Node3D, pos: Vector3, yaw_deg: float, nm: String) -> void:
	var bn := StaticBody3D.new()
	bn.name = nm
	bn.position = pos
	bn.rotation_degrees = Vector3(0, yaw_deg, 0)
	parent.add_child(bn)
	var wood_m := ToonMat.make(Color(0.54, 0.39, 0.26), 0.012)
	var iron_m := ToonMat.make(Color(0.28, 0.30, 0.32), 0.012)
	bn.add_child(Build.box(Vector3(1.85, 0.08, 0.46), wood_m, Vector3(0, 0.46, 0), Vector3.ZERO, "Seat"))
	bn.add_child(Build.box(Vector3(1.85, 0.32, 0.07), wood_m, Vector3(0, 0.78, -0.22), Vector3(-10, 0, 0), "Back"))
	for lx in [-0.74, 0.74]:
		bn.add_child(Build.box(Vector3(0.08, 0.56, 0.44), iron_m, Vector3(lx, 0.24, 0), Vector3.ZERO, "Leg"))
	bn.add_child(b._box_shape(Vector3(1.9, 0.9, 0.55), Transform3D(Basis(), Vector3(0, 0.45, 0))))


func _build_bin(b, parent: Node3D, pos: Vector3, nm: String) -> void:
	var bin := StaticBody3D.new()
	bin.name = nm
	bin.position = pos
	parent.add_child(bin)
	var rust := ToonMat.make(b.C_RUST, 0.012)
	var rim := ToonMat.make(Color(0.32, 0.26, 0.22), 0.01)
	bin.add_child(Build.cyl(0.24, 0.84, rust, Vector3(0, 0.38, 0), Vector3.ZERO, 10, "Drum"))
	bin.add_child(Build.cyl(0.26, 0.06, rim, Vector3(0, 0.80, 0), Vector3.ZERO, 10, "Rim"))
	bin.add_child(b._cyl_shape(Vector3(0, 0.42, 0), 0.26, 0.86))


func _build_plastic_chair(parent: Node3D, pos: Vector3, yaw_deg: float, col: Color, nm: String) -> void:
	var ch := Node3D.new()
	ch.name = nm
	ch.position = pos
	ch.rotation_degrees = Vector3(0, yaw_deg, 0)
	parent.add_child(ch)
	var mat := ToonMat.make(col, 0.01)
	ch.add_child(Build.box(Vector3(0.46, 0.05, 0.44), mat, Vector3(0, 0.44, 0), Vector3.ZERO, "Seat"))
	ch.add_child(Build.box(Vector3(0.46, 0.44, 0.05), mat, Vector3(0, 0.68, -0.20), Vector3(-8, 0, 0), "Back"))
	for lx in [-0.19, 0.19]:
		for lz in [-0.18, 0.18]:
			ch.add_child(Build.cyl(0.025, 0.46, mat, Vector3(lx, 0.22, lz), Vector3.ZERO, 5, "Leg"))


func _light(col: Color, energy: float, rng: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.3
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = 140.0
	l.distance_fade_length = 40.0
	return l


# --- camera stone ledge at PHOTO_SPOT -----------------------------------------------

## Weathered stone seawall perch right at PHOTO_SPOT (~0.65 m tall, 2.5 x 1.2 m
## flat walkable top) with a low ~0.32 m step stone beside it so players step or
## hop up easily. The lighthouse height is computed from LEDGE eye height!
func _camera_ledge(b, root: Node3D) -> void:
	var s := _v(b, PHOTO_SPOT)
	var prom_top_y := s.y + 0.14
	_ledge_top_y = prom_top_y + LEDGE_H

	var ledge := StaticBody3D.new()
	ledge.name = "CameraLedge"
	ledge.set_meta("tag_name", "the stone ledge")
	ledge.position = Vector3(PHOTO_SPOT.x, prom_top_y, PHOTO_SPOT.y)
	root.add_child(ledge)

	var base_m := ToonMat.make(Color(0.55, 0.52, 0.47), 0.02)
	var top_m := ToonMat.make(Color(0.70, 0.67, 0.60), 0.02)
	var step_m := ToonMat.make(Color(0.62, 0.59, 0.54), 0.018)

	# Main perch plinth (sunk 0.35 m below promenade surface) + coping slab
	var base_h := LEDGE_H + 0.25
	ledge.add_child(Build.box(Vector3(1.12, base_h, 2.42), base_m, Vector3(0, LEDGE_H - 0.10 - base_h * 0.5, 0), Vector3.ZERO, "Plinth"))
	ledge.add_child(Build.box(Vector3(1.24, 0.12, 2.58), top_m, Vector3(0, LEDGE_H - 0.06, 0), Vector3.ZERO, "Coping"))
	ledge.add_child(b._box_shape(Vector3(1.24, LEDGE_H + 0.30, 2.58), Transform3D(Basis(), Vector3(0, LEDGE_H * 0.5 - 0.15, 0))))

	# Low step stone on the inland (-X) side (~0.36 m tall) for effortless stepping up
	var step_h := 0.36
	ledge.add_child(Build.box(Vector3(0.66, step_h + 0.25, 1.40), step_m, Vector3(-0.92, step_h - (step_h + 0.25) * 0.5, 0), Vector3.ZERO, "StepStone"))
	ledge.add_child(b._box_shape(Vector3(0.66, step_h + 0.25, 1.40), Transform3D(Basis(), Vector3(-0.92, step_h - (step_h + 0.25) * 0.5, 0))))

	b.poi["photo_ledge"] = Vector3(PHOTO_SPOT.x, _ledge_top_y, PHOTO_SPOT.y)
	b.poi["photo_spot"] = Vector3(PHOTO_SPOT.x, _ledge_top_y + 0.1, PHOTO_SPOT.y)


# --- the memorial and the lighthouse ------------------------------------------------

## Upgraded coastal memorial: 3-tier weathered stone stepped base, corner plinth
## bollards, tapered square obelisk column, relief collars, pointed spire up to
## exact `tip` (+11.4 m), and a readable brass memorial plaque at the base.
func _memorial(b, root: Node3D) -> Vector3:
	var s := _v(b, PHOTO_SPOT)
	var l := _v(b, LIGHTHOUSE)
	var dir := Vector2(l.x - s.x, l.z - s.z).normalized()
	var at2 := PHOTO_SPOT + dir * MEMORIAL_AHEAD
	var mp := _v(b, at2)
	var stone := ToonMat.make(b.C_STONE, 0.02)
	var dark_stone := ToonMat.make((b.C_STONE as Color).darkened(0.14), 0.02)
	var pale := ToonMat.make((b.C_STONE as Color).lightened(0.12), 0.02)
	var brass := ToonMat.make(Color(0.76, 0.60, 0.24), 0.01, 0.45)

	var body := StaticBody3D.new()
	body.name = "Memorial"
	body.set_meta("tag_name", "the memorial")
	root.add_child(body)

	# 3-tier stepped base (lowest tier sunk 0.40 m into sand so it never floats)
	var steps := [
		[Vector3(7.8, 0.75, 7.8), -0.025, dark_stone],
		[Vector3(5.8, 0.40, 5.8), 0.55, stone],
		[Vector3(3.6, 0.55, 3.6), 1.025, stone],
	]
	for sp in steps:
		body.add_child(Build.box(sp[0], sp[2], mp + Vector3(0, sp[1], 0), Vector3.ZERO, "Step"))
		body.add_child(b._box_shape(sp[0], Transform3D(Basis(), mp + Vector3(0, sp[1], 0))))

	# 4 corner plinth bollards on the outer step
	for cx in [-3.35, 3.35]:
		for cz in [-3.35, 3.35]:
			var bp := mp + Vector3(cx, 0.80, cz)
			body.add_child(Build.box(Vector3(0.44, 0.90, 0.44), dark_stone, bp, Vector3.ZERO, "CornerPost"))
			body.add_child(Build.box(Vector3(0.52, 0.10, 0.52), pale, bp + Vector3(0, 0.48, 0), Vector3.ZERO, "CornerCap"))
			body.add_child(b._box_shape(Vector3(0.46, 0.95, 0.46), Transform3D(Basis(), bp)))

	# Tapered square stone obelisk shaft (named "Column" for compatibility)
	var col_mesh := CylinderMesh.new()
	col_mesh.bottom_radius = 1.25
	col_mesh.top_radius = 0.88
	col_mesh.height = 7.6
	col_mesh.radial_segments = 4
	col_mesh.rings = 1
	var col_xf := Transform3D(Basis(Vector3.UP, deg_to_rad(45.0)), mp + Vector3(0, 5.10, 0))
	body.add_child(Build.node(col_mesh, pale, col_xf, "Column"))
	body.add_child(b._box_shape(Vector3(1.5, 7.6, 1.5), Transform3D(Basis(), mp + Vector3(0, 5.10, 0))))

	# Subtle relief collar bands on the column
	body.add_child(Build.box(Vector3(1.88, 0.22, 1.88), dark_stone, mp + Vector3(0, 2.25, 0), Vector3.ZERO, "ReliefLow"))
	body.add_child(Build.box(Vector3(1.42, 0.20, 1.42), dark_stone, mp + Vector3(0, 8.78, 0), Vector3.ZERO, "ReliefHigh"))

	# Pointed 4-sided stone spire reaching exact tip (+11.4 m)
	body.add_child(Build.cone(0.88, 2.50, pale, mp + Vector3(0, 10.15, 0), Vector3(0, 45, 0), 4, "Spire"))

	# Brass memorial plaque on the south-west (promenade-facing) face of the upper plinth
	var plaque_p := mp + Vector3(0.0, 1.15, 1.84)
	body.add_child(Build.box(Vector3(1.15, 0.52, 0.06), dark_stone, plaque_p, Vector3.ZERO, "PlaqueFrame"))
	body.add_child(Build.box(Vector3(1.02, 0.40, 0.08), brass, plaque_p + Vector3(0, 0, 0.01), Vector3.ZERO, "PlaqueBrass"))
	body.add_child(Build.label3d("IN MEMORY OF THOSE\nLOST TO THE COAST", plaque_p + Vector3(0, 0, 0.06), Vector3.ZERO, 0.11, Color(0.14, 0.10, 0.04)))
	var plaque_area := Build.interact_area(Vector3(1.6, 1.4, 1.2), plaque_p + Vector3(0, 0, 0.45), "Read the memorial plaque", func(p):
		p.say("The brass plaque reads: \"In memory of those lost to the coast.\"", 5.0), "PlaqueArea")
	plaque_area.set_meta("tag_name", "the memorial plaque")
	body.add_child(plaque_area)

	var tip := mp + Vector3(0, 11.4, 0)
	b.poi["memorial"] = mp
	b.poi["memorial_spire"] = tip
	return tip


## The lighthouse on the north rocks: tall enough that from LEDGE eye height at
## PHOTO_SPOT its glowing lantern sits right on top of the memorial's spire tip
## (+0.26 deg), while standing flat on the ground beside the ledge clearly drops
## the lantern behind the spire. Red bands computed proud (+0.07 m) of the taper.
func _lighthouse(b, root: Node3D, tip: Vector3) -> void:
	var at := _v(b, LIGHTHOUSE)
	var eye := Vector3(PHOTO_SPOT.x, _ledge_top_y + PlayerRig.STAND_HEIGHT - 0.16, PHOTO_SPOT.y)
	var d_tip := Vector2(tip.x - eye.x, tip.z - eye.z).length()
	var d_lh := Vector2(at.x - eye.x, at.z - eye.z).length()
	var lamp_y := eye.y + (tip.y - eye.y) * d_lh / d_tip + d_lh * tan(deg_to_rad(0.25))
	var rock_top := Landscape.SEA_Y + 2.5
	var tower_h := lamp_y - rock_top - 1.2

	var node := Node3D.new()
	node.name = "Lighthouse"
	node.position = Vector3(at.x, rock_top, at.z)
	root.add_child(node)
	var body := StaticBody3D.new()
	body.name = "LighthouseRock"
	body.set_meta("tag_name", "the lighthouse")
	node.add_child(body)

	var rock := ToonMat.make(Color(0.36, 0.34, 0.33), 0.03)
	var ground := minf(at.y, rock_top - 1.0)
	var rh := rock_top - ground + 1.0
	body.add_child(Build.cyl(9.0, rh, rock, Vector3(0, -rh * 0.5, 0), Vector3.ZERO, 12, "Rock"))
	body.add_child(Build.cyl(6.0, rh * 0.6, rock, Vector3(3.5, -rh * 0.35, 4.0), Vector3(0, 30, 0), 9, "Rock2"))
	body.add_child(b._cyl_shape(Vector3(0, -rh * 0.5, 0), 9.0, rh))

	var white := ToonMat.make(Color(0.95, 0.94, 0.90), 0.02)
	var red := ToonMat.make(Color(0.80, 0.15, 0.13), 0.02)
	var tower := CylinderMesh.new()
	tower.top_radius = 1.7
	tower.bottom_radius = 2.6
	tower.height = tower_h
	tower.radial_segments = 16
	body.add_child(Build.node(tower, white, Transform3D(Basis(), Vector3(0, tower_h * 0.5, 0)), "Tower"))
	body.add_child(b._cyl_shape(Vector3(0, tower_h * 0.5, 0), 2.2, tower_h))

	# Fixed proud red bands: exact tapered radii at band bottom and top + 0.07 m
	var band_frac := 0.12
	var half_h := band_frac * 0.5
	for f in [0.28, 0.58]:
		var band := CylinderMesh.new()
		band.bottom_radius = lerpf(2.6, 1.7, f - half_h) + 0.07
		band.top_radius = lerpf(2.6, 1.7, f + half_h) + 0.07
		band.height = tower_h * band_frac
		band.radial_segments = 16
		body.add_child(Build.node(band, red, Transform3D(Basis(), Vector3(0, tower_h * f, 0)), "Band"))

	var steel := ToonMat.make(b.C_STEEL, 0.02)
	body.add_child(Build.cyl(2.45, 0.28, steel, Vector3(0, tower_h, 0), Vector3.ZERO, 16, "Gallery"))
	# Gallery rail posts
	for ri in 10:
		var ra := TAU * float(ri) / 10.0
		body.add_child(Build.cyl(0.06, 0.75, steel, Vector3(cos(ra) * 2.25, tower_h + 0.45, sin(ra) * 2.25), Vector3.ZERO, 5, "RailPost"))
	var glass := ToonMat.make(Color(1.0, 0.92, 0.7), 0.0, 0.5, Color(1.0, 0.85, 0.5))
	body.add_child(Build.cyl(1.2, 2.0, glass, Vector3(0, tower_h + 1.2, 0), Vector3.ZERO, 12, "Lantern"))
	body.add_child(Build.cone(1.55, 1.5, red, Vector3(0, tower_h + 2.95, 0), Vector3.ZERO, 12, "Roof"))

	var lamp := _light(Color(1.0, 0.9, 0.7), 3.2, 42.0)
	lamp.distance_fade_enabled = false
	lamp.position = Vector3(0, tower_h + 1.2, 0)
	node.add_child(lamp)
	lights.append(lamp)

	# Turning warm beam: two soft additive cones, disable_fog so it never turns solid grey
	beam = Node3D.new()
	beam.name = "Beam"
	beam.position = Vector3(0, tower_h + 1.2, 0)
	node.add_child(beam)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.90, 0.62, 0.055)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_fog = true
	for s in [-1.0, 1.0]:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.25
		cone.bottom_radius = 7.5
		cone.height = 95.0
		cone.radial_segments = 10
		cone.cap_top = false
		cone.cap_bottom = false
		var m := Build.node(cone, mat, Transform3D(Basis(Vector3.RIGHT, s * PI * 0.5), Vector3(0, 0, -s * 47.5)), "BeamCone")
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.add_child(m)
	b.poi["lighthouse"] = Vector3(at.x, rock_top, at.z)
	b.poi["lighthouse_lamp"] = Vector3(at.x, rock_top + tower_h + 1.2, at.z)


func _v(b, p: Vector2) -> Vector3:
	return Vector3(p.x, b._h(p.x, p.y), p.y)


# --- E3: TRUE teal kiosk, TRUE boat "07", S4 clues, Naresh's stand-in spot ----------

func _photo_pair(b, root: Node3D) -> void:
	var k2 := PHOTO_SPOT + PHOTO_DIR2 * KIOSK_AT
	var m2 := PHOTO_SPOT + PHOTO_DIR2 * MAST_AT
	var kp := _v(b, k2)
	var mp := _v(b, m2)
	var s := _v(b, PHOTO_SPOT)
	var face := Basis.looking_at(Vector3(s.x - kp.x, 0, s.z - kp.z).normalized(), Vector3.UP)

	# TRUE Teal Kiosk: open counter window facing the promenade, interior bulb,
	# slanted pale corrugated roof, crooked yellow "CHAI / SNACKS" signboard.
	_build_teal_kiosk(b, root, kp, face, "Kiosk", "the kiosk", true, "CHAI / SNACKS",
		Color(0.94, 0.78, 0.24), -7.0, true, "")

	# S4 Close-up clue: wind-knocked painted signboard lying half-buried in the sand ~2.6 m beside TRUE Kiosk
	var fallen2 := k2 + Vector2(1.4, 2.2)
	var fp := _v(b, fallen2)
	var fallen := StaticBody3D.new()
	fallen.name = "FallenChaiSign"
	fallen.position = fp + Vector3(0, 0.14, 0)
	fallen.rotation_degrees = Vector3(-52.0, -35.0, 14.0)   # half-buried, tilted in sand
	root.add_child(fallen)
	var y_sign := ToonMat.make(Color(0.92, 0.76, 0.22), 0.012)
	var w_back := ToonMat.make(Color(0.48, 0.36, 0.24), 0.012)
	# Two planks: bottom plank intact, top plank snapped shorter at the right corner
	fallen.add_child(Build.box(Vector3(1.26, 0.28, 0.06), w_back, Vector3(0, -0.14, 0), Vector3.ZERO, "BackBot"))
	fallen.add_child(Build.box(Vector3(0.96, 0.28, 0.06), w_back, Vector3(-0.15, 0.14, 0), Vector3.ZERO, "BackTop"))
	fallen.add_child(Build.box(Vector3(1.18, 0.24, 0.07), y_sign, Vector3(0, -0.13, 0.01), Vector3.ZERO, "FaceBot"))
	fallen.add_child(Build.box(Vector3(0.90, 0.24, 0.07), y_sign, Vector3(-0.14, 0.13, 0.01), Vector3.ZERO, "FaceTop"))
	fallen.add_child(Build.label3d("SUNSET CHAI\nFRESH TEA & BHAJJI", Vector3(-0.08, 0.0, 0.06), Vector3.ZERO, 0.105, Color(0.18, 0.12, 0.05)))
	var fallen_area := Build.interact_area(Vector3(1.6, 1.0, 1.4), Vector3(0, 0.1, 0.2), "Read the fallen sign", func(p):
		p.say("SUNSET CHAI — FRESH TEA & BHAJJI. A corner of the yellow board is cracked off.", 6.0), "FallenSignArea")
	fallen_area.set_meta("tag_name", "the fallen signboard")
	fallen.add_child(fallen_area)
	b.poi["fallen_sign"] = fp

	# TRUE Masted Boat ("07"): blue-and-white shaped wooden fishing boat, mast
	# stepped EXACTLY at m2 so the alignment intersection is exact PHOTO_SPOT!
	var mast_top := _build_fishing_boat(b, root, mp, 22.0,
		Color(0.24, 0.44, 0.68), Color(0.90, 0.89, 0.84), "07", MAST_H, Color(0.84, 0.16, 0.14), true,
		"MastBoat", "the boat's mast", "Boat 07 — faded blue and white, coiled blue rope in the sand.")

	# Coiled blue rope (real hollow TorusMesh coils!) & wooden oar lying on the sand beside Boat 07
	var rope_p := mp + Vector3(-1.65, 0.0, 0.90)
	rope_p.y = b._h(rope_p.x, rope_p.z)
	var rope_m := ToonMat.make(Color(0.18, 0.44, 0.78), 0.008)
	for ri in 3:
		var tor := TorusMesh.new()
		tor.inner_radius = 0.20 + float(ri) * 0.045
		tor.outer_radius = 0.27 + float(ri) * 0.045
		tor.rings = 16
		tor.ring_segments = 8
		root.add_child(Build.node(tor, rope_m, Transform3D(Basis(), rope_p + Vector3(0, 0.04 + ri * 0.032, 0)), "BlueRope%d" % ri))
	# Trailing loose rope tail
	root.add_child(Build.cyl(0.03, 0.75, rope_m, rope_p + Vector3(-0.38, 0.03, 0.25), Vector3(90, 52, 0), 6, "RopeTail"))
	var oar_p := mp + Vector3(-1.35, 0.0, -0.65)
	oar_p.y = b._h(oar_p.x, oar_p.z) + 0.05
	var oar_m := ToonMat.make(Color(0.62, 0.46, 0.28), 0.01)
	root.add_child(Build.cyl(0.03, 2.2, oar_m, oar_p, Vector3(88, 35, 0), 6, "OarShaft"))
	root.add_child(Build.box(Vector3(0.18, 0.03, 0.58), oar_m, oar_p + Vector3(0.55, 0.0, 0.78), Vector3(0, 35, 0), "OarBlade"))

	var kiosk_roof := kp + Vector3(0, 2.55, 0)
	b.poi["kiosk"] = kp
	b.poi["mast_boat"] = mp
	b.poi["mast_top"] = mast_top

	photo = Alignment.new().add_pair(b.poi["memorial_spire"], b.poi["lighthouse_lamp"]).add_pair(kiosk_roof, mast_top)
	var ps: Vector3 = photo.spot()
	b.poi["photo_spot"] = Vector3(ps.x, _ledge_top_y + 0.1, ps.z)

	# Camera that took Naresh's photo: LEDGE eye height, looking midway between the two pairs
	var eye := Vector3(PHOTO_SPOT.x, _ledge_top_y + PlayerRig.STAND_HEIGHT - 0.16, PHOTO_SPOT.y)
	var d1 := Vector3(b.poi["lighthouse_lamp"].x - eye.x, 0, b.poi["lighthouse_lamp"].z - eye.z).normalized()
	var d2 := Vector3(mast_top.x - eye.x, 0, mast_top.z - eye.z).normalized()
	var mid := (d1 + d2).normalized()
	photo_xf = Transform3D(Basis.looking_at(mid + Vector3.UP * 0.06, Vector3.UP), eye)

	# Naresh's stand-in spot: ~4.2 m ahead-right of PHOTO_SPOT, clear of the kiosk,
	# leaving open empty space to his left as if room for an invisible friend.
	var ns2 := PHOTO_SPOT + Vector2(sin(deg_to_rad(37.0)), -cos(deg_to_rad(37.0))) * 4.2
	_naresh_spot = _v(b, ns2)
	b.poi["naresh_photo_spot"] = _naresh_spot + Vector3(0, 0.05, 0)


## 2 convincing look-alike decoy spots (South & North) + Boat 4 + 3 small unmasted
## fishing boats scattered naturally along the sand (all clear of BOAT_Z = 585,
## memorial, and the memorial-lighthouse sightline).
func _decoys_and_boats(b, root: Node3D) -> void:
	var d_root := Node3D.new()
	d_root.name = "BessiDecoys"
	root.add_child(d_root)

	# Decoy 1 (South, z ~ 735): look-alike teal kiosk ("ICE / SODA", closed shutter, blue trim)
	# + orange-and-white masted boat "14" with yellow pennant.
	var d1_anchor := Vector2(shore_x(735.0) - 46.0, 735.0)
	var d1_dir := Vector2(0.80, -0.60)
	var d1_k2 := d1_anchor + d1_dir * 16.5
	var d1_m2 := d1_anchor + d1_dir * 41.0
	var d1_kp := _v(b, d1_k2)
	var d1_mp := _v(b, d1_m2)
	var d1_face := Basis.looking_at(Vector3(d1_anchor.x - d1_kp.x, 0, d1_anchor.y - d1_kp.z).normalized(), Vector3.UP)
	_build_teal_kiosk(b, d_root, d1_kp, d1_face, "DecoyKiosk1", "the south teal kiosk", false, "ICE / SODA",
		Color(0.32, 0.56, 0.84), 0.0, false, "ICE / SODA — wooden shutter bolted shut, blue-trimmed sign intact.")
	_build_fishing_boat(b, d_root, d1_mp, -16.0,
		Color(0.86, 0.44, 0.20), Color(0.92, 0.90, 0.85), "14", 8.0, Color(0.94, 0.82, 0.22), false,
		"DecoyBoat14", "boat 14", "Boat 14 — orange and white hull, yellow flag at the masthead.")
	b.poi["decoy1_spot"] = _v(b, d1_anchor) + Vector3(0, 0.1, 0)
	b.poi["decoy1_kiosk"] = d1_kp

	# Decoy 2 (North, z ~ 505): look-alike teal kiosk ("SHELLS / BALLOONS")
	# + dark green-and-white masted boat "03" with faded blue pennant.
	# Placed clear of Memorial (1888, 496) and well off the memorial-lighthouse line.
	var d2_anchor := Vector2(shore_x(505.0) - 46.0, 505.0)
	var d2_dir := Vector2(0.88, -0.47).normalized()
	var d2_k2 := d2_anchor + d2_dir * 14.5
	var d2_m2 := d2_anchor + d2_dir * 36.5
	var d2_kp := _v(b, d2_k2)
	var d2_mp := _v(b, d2_m2)
	var d2_face := Basis.looking_at(Vector3(d2_anchor.x - d2_kp.x, 0, d2_anchor.y - d2_kp.z).normalized(), Vector3.UP)
	_build_teal_kiosk(b, d_root, d2_kp, d2_face, "DecoyKiosk2", "the north teal kiosk", true, "SHELLS / BALLOONS",
		Color(0.92, 0.86, 0.72), 1.5, false, "SHELLS / BALLOONS — strings of faded plastic shells behind the counter.")
	_build_fishing_boat(b, d_root, d2_mp, 32.0,
		Color(0.22, 0.44, 0.30), Color(0.88, 0.87, 0.82), "03", 7.8, Color(0.42, 0.62, 0.80), false,
		"DecoyBoat03", "boat 03", "Boat 03 — dark green and white hull, faded blue pennant.")
	b.poi["decoy2_spot"] = _v(b, d2_anchor) + Vector3(0, 0.1, 0)
	b.poi["decoy2_kiosk"] = d2_kp

	# Boat 4: extra masted fishing boat near z ~ 402 (west of memorial-lighthouse sightline)
	var b4_p := _v(b, Vector2(1881.5, 402.0))
	_build_fishing_boat(b, d_root, b4_p, -28.0,
		Color(0.72, 0.32, 0.24), Color(0.90, 0.86, 0.76), "19", 7.2, Color(0.88, 0.86, 0.80), false,
		"Boat19", "boat 19", "Boat 19 — faded red-ochre hull with a torn fishing net over the bow.")

	# 3 small unmasted fishing boats with nets & buoys scattered naturally on the sand
	var small_specs := [
		[782.0, 16.5, 28.0, Color(0.32, 0.54, 0.72), Color(0.88, 0.30, 0.24), "SmallBoat1"],
		[662.0, 13.5, -18.0, Color(0.62, 0.44, 0.28), Color(0.26, 0.48, 0.38), "SmallBoat2"],
		[352.0, 19.0, 42.0, Color(0.84, 0.72, 0.34), Color(0.82, 0.38, 0.22), "SmallBoat3"],
	]
	for ss in small_specs:
		var sz: float = float(ss[0])
		var sp := _v(b, Vector2(shore_x(sz) - float(ss[1]), sz))
		_build_small_boat(b, d_root, sp, float(ss[2]), ss[3], ss[4], String(ss[5]))


## Weathered teal sand kiosk (used for TRUE Kiosk and both Decoy kiosks).
## Local -Z faces the promenade.
func _build_teal_kiosk(b, parent: Node3D, kp: Vector3, face: Basis, nm: String, tag: String,
		open_window: bool, sign_text: String, sign_col: Color, sign_tilt: float, cracked: bool, read_text: String) -> void:
	var kiosk := StaticBody3D.new()
	kiosk.name = nm
	kiosk.set_meta("tag_name", tag)
	kiosk.position = kp
	kiosk.basis = face
	parent.add_child(kiosk)

	var teal := ToonMat.make(Color(0.24, 0.56, 0.58), 0.018)
	var teal_dark := ToonMat.make(Color(0.16, 0.36, 0.38), 0.014)
	var roof_m := ToonMat.make(Color(0.92, 0.89, 0.82), 0.018)
	var wood_m := ToonMat.make(b.C_WOOD, 0.014)
	var sink := 0.35

	if open_window:
		# Open counter window on -Z (promenade-facing) so warm interior bulb lights counter naturally
		kiosk.add_child(Build.box(Vector3(2.5, 2.35 + sink, 0.16), teal, Vector3(0, (2.35 - sink) * 0.5, 1.04), Vector3.ZERO, "Back"))
		kiosk.add_child(Build.box(Vector3(0.16, 2.35 + sink, 2.2), teal, Vector3(-1.17, (2.35 - sink) * 0.5, 0), Vector3.ZERO, "SideL"))
		kiosk.add_child(Build.box(Vector3(0.16, 2.35 + sink, 2.2), teal, Vector3(1.17, (2.35 - sink) * 0.5, 0), Vector3.ZERO, "SideR"))
		kiosk.add_child(Build.box(Vector3(2.5, 0.96 + sink, 0.18), teal, Vector3(0, (0.96 - sink) * 0.5, -1.02), Vector3.ZERO, "CounterWall"))
		kiosk.add_child(Build.box(Vector3(2.5, 0.32, 0.18), teal, Vector3(0, 2.20, -1.02), Vector3.ZERO, "Header"))
		kiosk.add_child(Build.box(Vector3(2.3, 0.10, 2.0), teal_dark, Vector3(0, 0.06, 0), Vector3.ZERO, "Floor"))
		# Timber serving counter + small props
		kiosk.add_child(Build.box(Vector3(2.65, 0.08, 0.54), wood_m, Vector3(0, 0.98, -1.08), Vector3.ZERO, "CounterShelf"))
		kiosk.add_child(Build.cyl(0.10, 0.18, ToonMat.make(Color(0.82, 0.68, 0.30)), Vector3(-0.55, 1.11, -1.05), Vector3.ZERO, 8, "Kettle"))
		kiosk.add_child(Build.cyl(0.06, 0.16, ToonMat.make(Color(0.92, 0.90, 0.84)), Vector3(0.45, 1.10, -1.02), Vector3.ZERO, 8, "Cups"))
		# Warm hanging bulb INSIDE the open counter (no harsh glare off a solid wall!)
		kiosk.add_child(Build.sphere(0.09, ToonMat.make(Color(1.0, 0.94, 0.72), 0.0, 0.4, Color(1.0, 0.85, 0.5)), Vector3(0, 1.98, -0.45), Vector3.ONE, "Bulb"))
		var kl := _light(Color(1.0, 0.80, 0.50), 1.5, 7.0)
		kl.position = Vector3(0, 1.88, -0.55)
		kiosk.add_child(kl)
		lights.append(kl)
	else:
		# Closed shutter kiosk (Decoy 1)
		kiosk.add_child(Build.box(Vector3(2.5, 2.35 + sink, 2.2), teal, Vector3(0, (2.35 - sink) * 0.5, 0), Vector3.ZERO, "Booth"))
		kiosk.add_child(Build.box(Vector3(2.0, 1.20, 0.10), wood_m, Vector3(0, 1.48, -1.10), Vector3.ZERO, "ClosedShutter"))
		kiosk.add_child(Build.box(Vector3(2.55, 0.08, 0.35), wood_m, Vector3(0, 0.90, -1.16), Vector3.ZERO, "CounterLedge"))
		var kl2 := _light(Color(1.0, 0.82, 0.54), 1.0, 5.5)
		kl2.position = Vector3(0, 2.15, -1.45)
		kiosk.add_child(kl2)
		lights.append(kl2)

	kiosk.add_child(b._box_shape(Vector3(2.5, 2.35, 2.2), Transform3D(Basis(), Vector3(0, 1.18, 0))))
	# Slanted pale corrugated roof
	kiosk.add_child(Build.box(Vector3(3.1, 0.14, 2.85), roof_m, Vector3(0, 2.46, -0.18), Vector3(-8, 0, 0), "Roof"))
	for ri in 6:
		kiosk.add_child(Build.box(Vector3(0.08, 0.04, 2.80), ToonMat.make(Color(0.80, 0.78, 0.72)), Vector3(-1.25 + ri * 0.50, 2.54, -0.18), Vector3(-8, 0, 0), "RoofRib"))

	# Mounted roof-edge signboard facing the promenade (-Z)
	var sign_node := Node3D.new()
	sign_node.name = "RoofSign"
	sign_node.position = Vector3(0, 2.66, -1.48)
	sign_node.rotation_degrees = Vector3(0, 0, sign_tilt)
	kiosk.add_child(sign_node)
	var s_mat := ToonMat.make(sign_col, 0.014)
	if cracked:
		# Two-plank yellow board with the upper-left corner snapped off cleanly
		sign_node.add_child(Build.box(Vector3(1.86, 0.22, 0.08), s_mat, Vector3(0, -0.11, 0), Vector3.ZERO, "BoardBot"))
		sign_node.add_child(Build.box(Vector3(1.48, 0.22, 0.08), s_mat, Vector3(-0.19, 0.11, 0), Vector3.ZERO, "BoardTop"))
	else:
		sign_node.add_child(Build.box(Vector3(1.85, 0.44, 0.08), s_mat, Vector3.ZERO, Vector3.ZERO, "Board"))
	# Label faces -Z (towards the promenade) -> rot_y = 180 deg
	sign_node.add_child(Build.label3d(sign_text, Vector3(-0.08 if cracked else 0.0, -0.02, -0.06), Vector3(0, 180, 0), 0.16, Color(0.16, 0.10, 0.06)))

	if read_text != "":
		var area := Build.interact_area(Vector3(2.8, 1.8, 1.2), Vector3(0, 1.2, -1.6), "Inspect the kiosk", func(p):
			p.say(read_text, 5.5), "KioskArea")
		kiosk.add_child(area)


## Shaped wooden coastal fishing boat with bow/stern taper, gunwale, thwarts,
## painted bow number, stepped wooden mast (centered at local XZ = 0 so its
## world alignment is exact!), boom, and pennant. Returns world mast_top.
func _build_fishing_boat(b, parent: Node3D, mp: Vector3, yaw_deg: float, hull_col: Color, trim_col: Color,
		bow_num: String, mast_h: float, pennant_col: Color, torn_pennant: bool, nm: String, tag: String, inspect_text: String) -> Vector3:
	var boat := StaticBody3D.new()
	boat.name = nm
	boat.set_meta("tag_name", tag)
	boat.position = mp
	boat.basis = Basis(Vector3.UP, deg_to_rad(yaw_deg))
	parent.add_child(boat)

	var hull_m := ToonMat.make(hull_col, 0.018)
	var trim_m := ToonMat.make(trim_col, 0.016)
	var deck_m := ToonMat.make(Color(0.32, 0.25, 0.19), 0.012)
	var wood_m := ToonMat.make(b.C_WOOD, 0.015)

	# Shaped open hull: lower keel/bilge + side hull walls + white gunwale rails
	# around an open recessed interior deck and wooden cross-thwart benches!
	boat.add_child(Build.box(Vector3(1.92, 0.46, 3.60), hull_m, Vector3(0, 0.14, 0.3), Vector3.ZERO, "HullBottom"))
	for sx in [-1.0, 1.0]:
		boat.add_child(Build.box(Vector3(0.16, 0.42, 3.64), hull_m, Vector3(sx * 0.90, 0.50, 0.3), Vector3.ZERO, "HullSide"))
		boat.add_child(Build.box(Vector3(0.20, 0.16, 3.72), trim_m, Vector3(sx * 0.92, 0.78, 0.3), Vector3.ZERO, "Gunwale"))
	# Tapered bow (-Z) with foredeck & raised prow
	boat.add_child(Build.box(Vector3(1.42, 0.68, 1.35), hull_m, Vector3(0, 0.26, -2.05), Vector3.ZERO, "BowMid"))
	boat.add_child(Build.box(Vector3(1.50, 0.18, 1.38), trim_m, Vector3(0, 0.72, -2.05), Vector3.ZERO, "BowTrim"))
	boat.add_child(Build.box(Vector3(0.76, 0.74, 0.95), hull_m, Vector3(0, 0.32, -3.05), Vector3(8, 0, 0), "Prow"))
	boat.add_child(Build.box(Vector3(0.82, 0.16, 0.98), trim_m, Vector3(0, 0.78, -3.05), Vector3(8, 0, 0), "ProwTrim"))
	# Tapered stern (+Z)
	boat.add_child(Build.box(Vector3(1.52, 0.64, 1.15), hull_m, Vector3(0, 0.24, 2.55), Vector3.ZERO, "Stern"))
	boat.add_child(Build.box(Vector3(1.60, 0.16, 1.18), trim_m, Vector3(0, 0.66, 2.55), Vector3.ZERO, "SternTrim"))
	# Open recessed dark wooden interior floor + 3 cross-thwart benches
	boat.add_child(Build.box(Vector3(1.66, 0.08, 3.45), deck_m, Vector3(0, 0.42, 0.3), Vector3.ZERO, "Deck"))
	for tz in [-0.85, 0.35, 1.55]:
		boat.add_child(Build.box(Vector3(1.74, 0.08, 0.30), wood_m, Vector3(0, 0.68, tz), Vector3.ZERO, "Thwart"))

	# Painted bow numbers on both sides (clearly readable up close)
	boat.add_child(Build.label3d(bow_num, Vector3(-0.77, 0.66, -2.05), Vector3(0, -90, 0), 0.34, Color(0.98, 0.96, 0.88)))
	boat.add_child(Build.label3d(bow_num, Vector3(0.77, 0.66, -2.05), Vector3(0, 90, 0), 0.34, Color(0.98, 0.96, 0.88)))

	# Stepped wooden mast centered at local XZ = (0, 0) for exact alignment!
	var deck_y := 0.85
	boat.add_child(Build.cyl(0.09, mast_h, wood_m, Vector3(0, deck_y + mast_h * 0.5, 0), Vector3.ZERO, 8, "Mast"))
	boat.add_child(Build.cyl(0.055, 3.1, wood_m, Vector3(0, deck_y + 1.4, 1.55), Vector3(90, 0, 0), 6, "Boom"))
	# Cloth pennant at the masthead
	var pen_m := ToonMat.make(pennant_col, 0.012)
	var pen_y := deck_y + mast_h - 0.15
	if torn_pennant:
		# Notched / torn twin-tail red cloth pennant for TRUE Boat "07"
		boat.add_child(Build.box(Vector3(0.05, 0.52, 0.58), pen_m, Vector3(0, pen_y, 0.30), Vector3(0, 0, 0), "PennantBase"))
		boat.add_child(Build.box(Vector3(0.04, 0.20, 0.44), pen_m, Vector3(0, pen_y + 0.14, 0.74), Vector3(10, 0, 0), "PennantTailTop"))
		boat.add_child(Build.box(Vector3(0.04, 0.18, 0.36), pen_m, Vector3(0, pen_y - 0.14, 0.68), Vector3(-12, 0, 0), "PennantTailBot"))
	else:
		boat.add_child(Build.box(Vector3(0.05, 0.48, 0.85), pen_m, Vector3(0, pen_y, 0.44), Vector3.ZERO, "Pennant"))

	# Hull + mast collision
	boat.add_child(b._box_shape(Vector3(2.0, 0.95, 6.2), Transform3D(Basis(), Vector3(0, 0.48, -0.1))))
	boat.add_child(b._cyl_shape(Vector3(0, deck_y + mast_h * 0.5, 0), 0.14, mast_h))

	if inspect_text != "":
		var area := Build.interact_area(Vector3(3.2, 1.8, 6.8), Vector3(0, 0.9, -0.2), "Inspect boat " + bow_num, func(p):
			p.say(inspect_text, 5.5), "BoatArea")
		boat.add_child(area)

	return mp + Vector3(0, deck_y + mast_h, 0)


func _build_small_boat(b, parent: Node3D, pos: Vector3, yaw_deg: float, hull_col: Color, accent_col: Color, nm: String) -> void:
	var sb := StaticBody3D.new()
	sb.name = nm
	sb.position = pos
	sb.rotation_degrees = Vector3(0, yaw_deg, 5.0)
	parent.add_child(sb)
	var hull_m := ToonMat.make(hull_col, 0.016)
	var acc_m := ToonMat.make(accent_col, 0.014)
	var wood_m := ToonMat.make(b.C_WOOD, 0.012)
	sb.add_child(Build.box(Vector3(1.5, 0.62, 3.4), hull_m, Vector3(0, 0.22, 0), Vector3.ZERO, "Hull"))
	sb.add_child(Build.box(Vector3(1.0, 0.65, 1.0), hull_m, Vector3(0, 0.26, -2.0), Vector3(8, 0, 0), "Bow"))
	sb.add_child(Build.box(Vector3(1.58, 0.14, 3.48), acc_m, Vector3(0, 0.56, 0), Vector3.ZERO, "Gunwale"))
	sb.add_child(Build.box(Vector3(1.38, 0.07, 0.28), wood_m, Vector3(0, 0.54, 0.2), Vector3.ZERO, "Bench"))
	# Small buoys & draped net mound beside the boat
	sb.add_child(Build.sphere(0.18, acc_m, Vector3(1.15, 0.16, -0.5), Vector3.ONE, "Buoy1"))
	sb.add_child(Build.sphere(0.15, ToonMat.make(Color(0.92, 0.86, 0.34)), Vector3(1.35, 0.13, -0.15), Vector3.ONE, "Buoy2"))
	sb.add_child(Build.dome(0.55, ToonMat.make(Color(0.24, 0.38, 0.34)), Vector3(-0.95, 0.0, 0.6), Vector3(1.2, 0.45, 1.5), "NetPile"))
	sb.add_child(b._box_shape(Vector3(1.6, 0.75, 4.4), Transform3D(Basis(), Vector3(0, 0.35, -0.3))))


# --- rolling evening surf at the waterline (S3) -------------------------------------

## Terrain-hugging wet dark sand strip + shader-animated foamy surf ribbon along
## z = 320..880, washing ~3.5 m up and down on an 8 s cycle.
func _build_surf(b, root: Node3D) -> void:
	var z_step := 8.0
	var nz := int((SURF_TO - SURF_FROM) / z_step) + 1
	var nx := 9      # u in [0..1] from x = water_x + 2.2 (sea) to water_x - 4.8 (inland)

	# 1. Static dark wet sand band underneath the wash zone
	var st_wet := SurfaceTool.new()
	st_wet.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in nz:
		var z := SURF_FROM + iz * z_step
		var wx := shore_x(z) + 3.33
		for ix in 5:
			var u := float(ix) / 4.0     # 0 at sea edge (wx + 1.5), 1 at inland edge (wx - 5.2)
			var x := lerpf(wx + 1.5, wx - 5.2, u)
			var y := maxf(b._h(x, z), Landscape.SEA_Y) + 0.025
			st_wet.set_normal(Vector3.UP)
			st_wet.set_uv(Vector2(u, z * 0.05))
			st_wet.add_vertex(Vector3(x, y, z))
	for iz in nz - 1:
		for ix in 4:
			var a := iz * 5 + ix
			var c := a + 5
			st_wet.add_index(a); st_wet.add_index(a + 1); st_wet.add_index(c)
			st_wet.add_index(a + 1); st_wet.add_index(c + 1); st_wet.add_index(c)
	var wet_mi := MeshInstance3D.new()
	wet_mi.name = "WetSandStrip"
	wet_mi.mesh = st_wet.commit()
	wet_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var wet_sh := Shader.new()
	wet_sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment() {
	float fade = smoothstep(1.0, 0.68, UV.x) * smoothstep(0.0, 0.15, UV.x);
	ALBEDO = vec3(0.32, 0.29, 0.22);
	ALPHA = 0.42 * fade;
}
"""
	var wet_mat := ShaderMaterial.new()
	wet_mat.shader = wet_sh
	wet_mi.material_override = wet_mat
	root.add_child(wet_mi)

	# 2. Animated rolling surf & foam sheet conforming to the terrain height
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in nz:
		var z := SURF_FROM + iz * z_step
		var wx := shore_x(z) + 3.33
		for ix in nx:
			var u := float(ix) / float(nx - 1)   # 0 at sea (wx + 2.2), 1 at inland (wx - 4.8)
			var x := lerpf(wx + 2.2, wx - 4.8, u)
			var y := maxf(b._h(x, z), Landscape.SEA_Y) + 0.05
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(u, z))
			st.add_vertex(Vector3(x, y, z))
	for iz in nz - 1:
		for ix in nx - 1:
			var a := iz * nx + ix
			var c := a + nx
			st.add_index(a); st.add_index(a + 1); st.add_index(c)
			st.add_index(a + 1); st.add_index(c + 1); st.add_index(c)
	var surf_mi := MeshInstance3D.new()
	surf_mi.name = "RollingSurf"
	surf_mi.mesh = st.commit()
	surf_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float surf_time = 0.0;
void fragment() {
	float z = UV.y;
	float phase = surf_time * 0.78539816 + z * 0.022;
	float wave = 0.5 + 0.5 * sin(phase);
	float ripple = 0.028 * sin(z * 0.14 - surf_time * 1.1) + 0.015 * cos(z * 0.27 + surf_time * 0.7);
	float reach = 0.30 + 0.50 * wave + ripple;
	float d = reach - UV.x;
	if (d < 0.0) {
		discard;
	}
	// Crisp foamy white crest at the advancing/receding edge + secondary lace ripple
	float edge_foam = smoothstep(0.14, 0.015, d) * smoothstep(0.0, 0.018, d);
	float lace = smoothstep(0.06, 0.0, abs(d - 0.19 - 0.02 * sin(z * 0.35))) * 0.55;
	float foam = clamp(edge_foam + lace, 0.0, 1.0);
	vec3 water_col = vec3(0.42, 0.68, 0.78);
	vec3 foam_col = vec3(0.94, 0.96, 0.98);
	ALBEDO = mix(water_col, foam_col, foam);
	float body_a = mix(0.46, 0.88, foam) * smoothstep(0.0, 0.06, UV.x);
	ALPHA = clamp(body_a, 0.0, 0.92);
}
"""
	_surf_mat = ShaderMaterial.new()
	_surf_mat.shader = sh
	surf_mi.material_override = _surf_mat
	root.add_child(surf_mi)


## Advance the surf wave and trigger splash + gentle inland nudge + wet
## footprints whenever a player on foot wades into an advancing wave edge.
func _update_surf(delta: float) -> void:
	_surf_t += delta
	if _surf_mat != null:
		_surf_mat.set_shader_parameter("surf_time", _surf_t)
	for n in get_tree().get_nodes_in_group("player"):
		var p := n as PlayerRig
		if _surf_cd.has(p):
			_surf_cd[p] = maxf(0.0, float(_surf_cd[p]) - delta)
		if _surf_wet.has(p) and float(_surf_wet[p]) > 0.0:
			_surf_wet[p] = maxf(0.0, float(_surf_wet[p]) - delta)
			if p.seat == null and p.is_on_floor():
				var last: Vector3 = _surf_last_print.get(p, Vector3(1e9, 0, 1e9))
				if p.global_position.distance_to(last) >= 0.55:
					_surf_last_print[p] = p.global_position
					var side: int = -int(_surf_print_side.get(p, 1))
					_surf_print_side[p] = side
					_drop_wet_footprint(p, side)
		if p.seat != null or p.swimming or p.knocked_t > 0.0:
			continue
		var pz := p.global_position.z
		if pz < SURF_FROM or pz > SURF_TO:
			continue
		var wx := shore_x(pz) + 3.33
		var phase := _surf_t * TAU / SURF_PERIOD + pz * 0.022
		var sin_v := sin(phase)
		var cos_v := cos(phase)
		var reach_u := 0.30 + 0.50 * (0.5 + 0.5 * sin_v)
		var wave_x := lerpf(wx + 2.2, wx - 4.8, reach_u)
		# Trigger when the player stands inside the advancing wave surge
		if cos_v > -0.25 and p.global_position.x >= wave_x - 0.35 and float(_surf_cd.get(p, 0.0)) <= 0.0:
			_surf_cd[p] = SURF_COOLDOWN
			_surf_wet[p] = SURF_WET_S
			_surf_last_print[p] = p.global_position
			_surf_print_side[p] = 1
			PlayerRig._splash(Vector3(p.global_position.x, p.global_position.y + 0.15, pz))
			Sfx.play3d("splat", p.global_position + Vector3.UP * 0.4, -2.0, 0.12, 0.85)
			Sfx.play3d("squelch", p.global_position + Vector3.UP * 0.3, -4.0, 0.12, 1.1)
			# Gentle ~1.2 m inland nudge without knocking the player down
			if not Plant.on("p8_no_surf_push"):
				p.nudge(Vector3(-5.4, 0.0, 0.0))
			p.say("Cold wave! Your boots are soaked.", 3.5)


func _drop_wet_footprint(p: PlayerRig, side: int) -> void:
	if _surf_root == null:
		return
	var m := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.11
	disc.bottom_radius = 0.11
	disc.height = 0.012
	disc.radial_segments = 8
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.24, 0.22, 0.17, 0.62)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	disc.material = mat
	m.mesh = disc
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var right := p.global_transform.basis.x
	var fp := p.global_position + right * (0.14 * float(side))
	fp.y = Landscape.ground(fp.x, fp.z) + 0.03
	m.position = fp
	m.rotation.y = p.yaw
	m.scale = Vector3(0.75, 1.0, 1.45)
	_surf_root.add_child(m)
	var tw := m.create_tween()
	tw.tween_interval(4.0)
	tw.tween_property(m, "transparency", 1.0, 2.0)
	tw.tween_callback(m.queue_free)


# --- E3 photo story (preserved cleanly for Jobs 2 & 3) ------------------------------

func _photo_story(delta: float) -> void:
	var st := get_tree().get_first_node_in_group("story") as Story
	if st == null or st.index_of("photo") < 0 or photo == null:
		return
	var on_photo: bool = st.current()["id"] == "photo"
	# Initialize P2's battery to 16% (4 snaps) once when #8 starts; never overwrite on save/load reload.
	if on_photo and not st.flags.has("photo_spot") and not st.flags.has("photo_battery_init"):
		st.flags["photo_battery_init"] = true
		var boot := get_tree().current_scene
		if boot != null and boot.get("players") != null and boot.players.size() > 1:
			var p2: PlayerRig = boot.players[1]
			p2.phone_battery = 0.16
			p2._dead_beeped = false
	# Once #8 is solved, restore battery to 100% permanently so the fun camera never runs dry later.
	if st.flags.has("photo_spot") and not st.flags.has("photo_battery_restored"):
		st.flags["photo_battery_restored"] = true
		for n in get_tree().get_nodes_in_group("player"):
			var pl := n as PlayerRig
			pl.phone_battery = 1.0
			pl._dead_beeped = false
			if pl.phone_charging:
				pl.cancel_phone_charging(false)
	if st.flags.has("photo_sent"):
		if st.photo_texture == null and not _taking:
			_take_photo(st, false)
	elif on_photo:
		if _photo_t < 0.0:
			_photo_t = PHOTO_DELAY
		_photo_t -= delta
		if _photo_t <= 0.0 and not _taking:
			_take_photo(st, true)
	if not on_photo or st.flags.has("photo_spot") or not st.flags.has("photo_sent"):
		if not st.flags.has("photo_spot"):
			button_t = 0.0
			_button_shift_puffed = false
		return
	if Plant.on("p8_old_auto_spot"):
		var on_any := false
		for n in get_tree().get_nodes_in_group("player"):
			var pl := n as PlayerRig
			if pl != null and pl.seat == null and on_spot(pl):
				on_any = true
				break
		_found_t = (_found_t + delta) if on_any else 0.0
		if _found_t >= FOUND_HOLD:
			st.flags["photo_spot"] = true
		return
	# Invisible buried stone button under naresh_photo_spot: must stand still for 2.0 s.
	var standing_player: PlayerRig = null
	for n in get_tree().get_nodes_in_group("player"):
		var p := n as PlayerRig
		if p == null or p.seat != null:
			continue
		var hdist := Vector2(p.global_position.x - _naresh_spot.x, p.global_position.z - _naresh_spot.z).length()
		var hspd := Vector2(p.velocity.x, p.velocity.z).length()
		if hdist <= BUTTON_RADIUS and hspd <= BUTTON_MAX_SPEED:
			standing_player = p
			break
	if standing_player != null:
		var prev_t := button_t
		button_t += delta
		if prev_t < 0.6 and button_t >= 0.6 and not _button_shift_puffed:
			_button_shift_puffed = true
			_spawn_sand_puff(Vector3(standing_player.global_position.x, _naresh_spot.y + 0.05, standing_player.global_position.z), false)
		if button_t >= BUTTON_HOLD_S:
			button_clicked = true
			button_who = standing_player.index
			st.flags["photo_spot"] = true
			st.flags["photo_battery_restored"] = true
			Sfx.play3d("stone_button_click", _naresh_spot + Vector3.UP * 0.2, 4.0, 0.03)
			Sfx.play_ui("stone_button_click", -5.0)
			print("[photo_sfx] stone_button_click P%d" % (standing_player.index + 1))
			_spawn_sand_puff(Vector3(standing_player.global_position.x, _naresh_spot.y + 0.08, standing_player.global_position.z), true)
			for n2 in get_tree().get_nodes_in_group("player"):
				var pl := n2 as PlayerRig
				if pl == null:
					continue
				pl.phone_battery = 1.0
				pl._dead_beeped = false
				if pl.phone_charging:
					pl.cancel_phone_charging(false)
				if pl.global_position.distance_to(_naresh_spot) <= 20.0:
					pl.jolt()
				pl.say("CLUNK! Something just clicked beneath the sand right where Naresh stood... there's a hidden button buried under here.", 7.0)
	else:
		button_t = 0.0
		_button_shift_puffed = false


## Spawn a warm tan sand dust puff burst around the standing player's boots.
## `full_burst = false` emits a subtle shift puff at 0.6 s; `true` emits the full 2.0 s click burst.
func _spawn_sand_puff(at: Vector3, full_burst: bool) -> void:
	var root := get_tree().get_first_node_in_group("world_root") as Node3D
	if root == null:
		return
	var p := CPUParticles3D.new()
	p.name = "SandButtonPuff" if full_burst else "SandShiftPuff"
	p.one_shot = true
	p.emitting = true
	p.amount = 44 if full_burst else 10
	p.lifetime = 1.6 if full_burst else 0.75
	p.explosiveness = 0.88 if full_burst else 0.90
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 0.56 if full_burst else 0.34
	p.emission_ring_inner_radius = 0.20 if full_burst else 0.12
	p.emission_ring_height = 0.06
	p.direction = Vector3.UP
	p.spread = 48.0 if full_burst else 55.0
	p.initial_velocity_min = 0.95 if full_burst else 0.25
	p.initial_velocity_max = 1.75 if full_burst else 0.55
	p.gravity = Vector3(0, -1.5, 0)
	p.damping_min = 1.5
	p.damping_max = 2.6
	p.scale_amount_min = 0.65 if full_burst else 0.30
	p.scale_amount_max = 1.40 if full_burst else 0.58
	var sm := SphereMesh.new()
	sm.radius = 0.14
	sm.height = 0.28
	sm.radial_segments = 8
	sm.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.86, 0.76, 0.58, 0.84 if full_burst else 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	sm.material = mat
	p.mesh = sm
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.98, 0.92, 0.95))
	ramp.add_point(0.55, Color(0.95, 0.90, 0.80, 0.75))
	ramp.set_color(1, Color(0.90, 0.84, 0.72, 0.0))
	p.color_ramp = ramp
	root.add_child(p)
	p.global_position = at
	var tw := p.create_tween()
	tw.tween_interval(3.0 if full_burst else 2.0)
	tw.tween_callback(p.queue_free)


## Clean, deterministic shot evaluation for diagnostics & tests (never outputs directional hints to players).
func evaluate_shot(photographer: PlayerRig) -> Dictionary:
	if photographer == null or photo == null:
		return {
			"on_ledge": false,
			"apart": [999.0, 999.0],
			"far_aligned": false,
			"cross_aligned": false,
			"facing_deg": 180.0,
			"facing_ok": false,
			"partner_in_spot": false,
			"all_match": false,
		}
	var horiz_ledge := Vector2(photographer.global_position.x - PHOTO_SPOT.x, photographer.global_position.z - PHOTO_SPOT.y).length()
	var on_ledge := true if Plant.on("p8_no_ledge_req") else (photographer.global_position.y >= _ledge_top_y - 0.15 and horiz_ledge <= 1.6)
	var eye := photographer.cam.global_position if photographer.cam != null else photographer.head.global_position
	var apart: Array = photo.apart_deg(eye)
	var far_aligned := apart.size() >= 1 and float(apart[0]) <= 1.5
	var cross_aligned := apart.size() >= 2 and float(apart[1]) <= 2.5
	var look_v := -photographer.cam.global_transform.basis.z if photographer.cam != null else Vector3(-sin(photographer.yaw), 0.0, -cos(photographer.yaw))
	look_v.y = 0.0
	if look_v.length_squared() < 1e-6:
		look_v = Vector3(-sin(photographer.yaw), 0.0, -cos(photographer.yaw))
	var ref_v := -photo_xf.basis.z
	ref_v.y = 0.0
	var facing_deg := rad_to_deg(look_v.normalized().angle_to(ref_v.normalized()))
	var facing_ok := facing_deg <= 22.0
	var partner_in_spot := false
	for n in get_tree().get_nodes_in_group("player"):
		var q := n as PlayerRig
		if q == null or q == photographer or q.seat != null:
			continue
		if Vector2(q.global_position.x - _naresh_spot.x, q.global_position.z - _naresh_spot.z).length() <= BUTTON_RADIUS:
			partner_in_spot = true
			break
	var all_match := on_ledge and far_aligned and cross_aligned and facing_ok and partner_in_spot
	if Plant.on("p8_decoy_matches"):
		var d1 := Vector2(shore_x(735.0) - 46.0, 735.0)
		if Vector2(photographer.global_position.x - d1.x, photographer.global_position.z - d1.y).length() <= 3.5:
			cross_aligned = true
			all_match = true
	return {
		"on_ledge": on_ledge,
		"apart": apart,
		"far_aligned": far_aligned,
		"cross_aligned": cross_aligned,
		"facing_deg": facing_deg,
		"facing_ok": facing_ok,
		"partner_in_spot": partner_in_spot,
		"all_match": all_match,
	}


## Called whenever a player snaps a photo during #8: logs diagnostics & subtle distant sea rumble.
func on_camera_snap(p: PlayerRig, _tex: Texture2D) -> void:
	last_snap_eval = evaluate_shot(p)
	print("[bessi_snap] %s" % str(last_snap_eval))
	var st := get_tree().get_first_node_in_group("story") as Story
	if st != null and String(st.current().get("id", "")) == "photo" and not st.flags.has("photo_spot"):
		Sfx.play_ui("sea_rumble_far", -14.0)
		print("[photo_sfx] sea_rumble_far P%d" % (p.index + 1))


func on_spot(p: PlayerRig) -> bool:
	if not photo.aligned(p.global_position):
		return false
	var tip: Vector3 = photo.pairs[0][0]
	var to := Vector2(tip.x - p.global_position.x, tip.z - p.global_position.z).normalized()
	var look := Vector2(-sin(p.yaw), -cos(p.yaw))
	return rad_to_deg(acos(clampf(to.dot(look), -1.0, 1.0))) <= FACE_DEG


## Take the picture: Naresh stands at `naresh_photo_spot` facing the camera,
## with empty space beside him as if leaving room for an invisible friend.
## Temporarily hides the van, every player, and every active TagMarker so
## nothing can ever photobomb Naresh's memory photo.
func _take_photo(st: Story, send: bool) -> void:
	_taking = true
	var hidden: Array = []
	var hide_node := func(n: Node) -> void:
		if n != null and is_instance_valid(n) and n is Node3D:
			var n3 := n as Node3D
			for pair in hidden:
				if pair[0] == n3:
					return
			hidden.append([n3, n3.visible])
			n3.visible = false
	var boot := get_tree().current_scene
	if not Plant.on("p8_photobomb"):
		if boot != null and boot.get("camper") != null:
			hide_node.call(boot.camper)
		for c in get_tree().get_nodes_in_group("camper"):
			hide_node.call(c)
		for p in get_tree().get_nodes_in_group("player"):
			hide_node.call(p)
		for m in TagMarker.live.values():
			hide_node.call(m)
		var root_w := get_tree().get_first_node_in_group("world_root") as Node3D
		if root_w != null:
			for child in root_w.get_children():
				if child is TagMarker:
					hide_node.call(child)
	var root := get_tree().get_first_node_in_group("world_root") as Node3D
	var fig := Naresh.make_figure()
	fig.name = "PhotoNaresh"
	root.add_child(fig)
	var at := _naresh_spot + Vector3(0, 0.04, 0)
	var to_cam := Vector3(photo_xf.origin.x - at.x, 0, photo_xf.origin.z - at.z).normalized()
	fig.global_transform = Transform3D(Basis.looking_at(to_cam, Vector3.UP), at)
	var tex := await PhotoCamera.take(self, photo_xf, Vector2i(640, 480), PHOTO_FOV)
	for pair in hidden:
		var n3 = pair[0]
		if n3 != null and is_instance_valid(n3):
			(n3 as Node3D).visible = bool(pair[1])
	if is_instance_valid(fig):
		fig.queue_free()
	st.photo_texture = tex
	_taking = false
	if send and not st.flags.has("photo_sent"):
		st.flags["photo_sent"] = true
		st._send_phone(1, "Naresh's mother", "His last message to me, the day he went quiet. I'm sending it on to you.\n\"me and him at Bessi!\"", true)
		st._send_phone(0, "Naresh's mother", "I've sent his last photo to P2. It's all I have. He's alone in it. Where is he?")
		if boot != null and boot.get("players") != null:
			boot.players[1].say("Your phone buzzes: a photo from Naresh's mother. (%s)" % boot.players[1].dev.glyph("phone"), 5.0)
			boot.players[0].say("P2's phone buzzes. Naresh's mother has sent them his photo.", 5.0)
