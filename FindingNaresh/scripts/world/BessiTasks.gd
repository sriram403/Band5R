class_name BessiTasks
extends Node

## E6, Naresh's two teaching puzzles (design/BESSI.md 29:00-30:00):
## N1, the store: the torch batteries for the dark road are in a box too
##   heavy for one, in a store whose heavy shutter only stays up while
##   someone holds its handle outside. You both have to go in: Naresh holds
##   it ("hold it"). The first time, with you both inside, he lets go (his
##   friend was telling him something) and you're shut in, then he opens it.
## N2, the boat: the fuel drum is under an upturned boat on the sand. It
##   takes three pushing at once: you two and Naresh ("work it"). The first
##   time he pushes from the wrong side until someone tells him again.
##
## State in the story's flags: "n1_slip", "batteries_got", "n2_wrong_done",
## "drum_free".

const STORE_Z := 700.0                  ## on the stall row, between two stalls (reserved z=686..714)
const STORE := Vector3(6.5, 3.4, 7.6)   ## outside size: depth (x), height, width (z)
const SHUTTER_CROUCH := 1.28            ## m it rises when Naresh first holds it (crouch only)
const SHUTTER_FULL := 2.25              ## m it rises after the right chai (walk out standing)
const SHUTTER_UP := SHUTTER_CROUCH      ## legacy alias kept for compatibility
const SLIP_AFTER := 1.8                 ## s with you both inside before he lets go (#10)
const BOIL_READY_S := 5.0               ## s on the lit stove before chai is steaming hot
const BOIL_OVER_S := 11.0               ## s on the lit stove before it boils over & burns (Q2=B)
const TASTE_DELAY_S := 1.4              ## s Naresh sips at the window before judging
const BOAT_Z := 585.0
const BOAT_SLIDE := 6.0                 ## m it slides towards the sea across 3 wave-timed heaves (3 x 2.0 m)
const BOAT_REST_TILT_DEG := -20.0       ## deg initial landward-lifted tilt over the drum
const BOAT_WAVE_SURGE_SIN := 0.38       ## sin(phase) >= 0.38 -> exact 3.00 s wave surge window per 8.0 s cycle

const RECIPE_TEXT := "BESSI STORES CHAI\n2 Water  ·  2 Assam Tea  ·  2 Milk\nBoil till steaming — turn off before it boils over!\nSugar & spice to customer's taste."
const IOU_TEXT := "Borrowed the torch batteries — my friend says we'll pay you back after the storm! — N"
const RECIPE_TARGET := {"water": 2, "tea": 2, "milk": 2, "sugar": 2, "ginger": 1, "salt": 0, "chilli": 0}
const INGREDIENT_INFO := {
	"water": {"unit": "measure", "name": "Water", "prompt": "Add 1 measure of Water", "liquid": true},
	"tea": {"unit": "scoop", "name": "Assam Tea", "prompt": "Add 1 scoop of Assam Tea", "liquid": false},
	"milk": {"unit": "measure", "name": "Milk", "prompt": "Add 1 measure of Milk", "liquid": true},
	"sugar": {"unit": "scoop", "name": "Sugar", "prompt": "Add 1 scoop of Sugar", "liquid": false},
	"salt": {"unit": "scoop", "name": "Salt", "prompt": "Add 1 scoop of Salt", "liquid": false},
	"ginger": {"unit": "pinch", "name": "Ginger", "prompt": "Add 1 pinch of Ginger", "liquid": false},
	"chilli": {"unit": "pinch", "name": "Chilli", "prompt": "Add 1 pinch of Chilli", "liquid": false},
}

var store: Node3D
var shutter: StaticBody3D
var handle: Workable
var box: Carryable
var boat: Workable
var boat_body: Node3D
var drum: FuelDrum
# Puzzle #11 ("The upturned boat") coastal haul-out props (exposed for Job 2 & tests)
var mooring_post: StaticBody3D
var bow_rope: StaticBody3D
var bow_rope_taut: Node3D
var bow_rope_loose: Node3D
var sand_berm: StaticBody3D
var pry_beam: Workable
var pry_pivot: Node3D
var pry_wedge: MeshInstance3D
var rollers: Array[Carryable] = []
var roller_slots: Array[Node3D] = []
var roller_slot_pos: Array[Vector3] = []
var boat_note: NareshNote
var gull_piling: StaticBody3D
var boat_gulls: Array[Node3D] = []
# Puzzle #11 ("The upturned boat") gameplay state (readable by tests & save/load)
var boat_rope_untied := false
var boat_sand_cleared := false
var boat_pry_wedged := false
var boat_pry_held_by: Array = []
var boat_rollers_tucked := [false, false, false]
var boat_rollers_placed := 0
var boat_heaves := 0
var boat_wave_surge := false
var braced_players: Array = []
var naresh_splashes := 0
var dry_heave_fails := 0
var gulls_scattered := false
var drum_poured_l := 0.0
var boat_van_fuelled := false
var _roller_spawns: Array[Transform3D] = []
var _gull_spawns: Array[Transform3D] = []
var _slot_roller: Array = [null, null, null]
var _wedge_rest_xf := Transform3D.IDENTITY
var _wedge_under_xf := Transform3D.IDENTITY
var _wedge_tween: Tween = null
var _pry_press_t := {}
var _was_pried := false
var _heave_hold_t := {}
var _heave_cd := 0.0
var _boat_rock_t := 0.0
var _boat_tween_active := false
var _boat_local_surf_t := 0.0
var _prev_sin_v := 0.0
var _was_wave_surge := false
var _naresh_splashed_this_surge := false
var _wave_call_cd := 0.0
var _surge_foam: MeshInstance3D = null
var _surge_foam_mat: ShaderMaterial = null
var _gull_tweens: Array[Tween] = []
var _gull_flap_t := 0.0
var _boat_slide_m := 0.0
var _boat_pry_deg := 0.0
var _boat_tween: Tween = null
var inside_box: AABB                    ## the store's floor space, in world coordinates
var shutter_max_lift := SHUTTER_CROUCH  ## raised to SHUTTER_FULL in Job 2 after right chai
var tea_window: Area3D
var tea_stove: StaticBody3D
var tea_pot: StaticBody3D
var pot_liquid: MeshInstance3D
var boil_foam: MeshInstance3D
var steam_root: Node3D
var burner_glow: MeshInstance3D
var tea_cups: StaticBody3D
var tea_sink: StaticBody3D
var battery_bench: StaticBody3D
var recipe_card: Node3D
var iou_note: NareshNote
var ingredient_nodes := {}              ## id (String) -> StaticBody3D
# Chai brewing & puzzle #10 state (readable by tests & Plant hooks)
var pot_counts := {"water": 0, "tea": 0, "milk": 0, "sugar": 0, "salt": 0, "ginger": 0, "chilli": 0}
var stove_on := false
var boil_t := 0.0
var tea_boil_state := "empty"           ## "empty", "raw", "heating", "ready", "burnt"
var tea_phase := "idle"                 ## "idle", "need_tea", "tasting", "runaway", "returning", "done"
var bad_tea_count := 0
var last_tea_verdict := ""
var whistle_recalls := 0
var boil_overs := 0
var rinses := 0
var shutter_bangs := 0
var served_cup: Node3D = null
var naresh_wrong := false
var _wrong_at := -1
var _slip_t := 0.0
var _taste_t := -1.0
var _taste_counts := {}
var _taste_boil := ""
var _boil_announced := false
var _steam_puffs: Array[Dictionary] = []
var _shutter_rattle_t := 0.0
var _shutter_base_x := 0.0
var _crate_lid: MeshInstance3D = null
var _crate_cells: Node3D = null
var _tea_cups_spawned: Array[Carryable] = []
var _cup_seq := 0
var _poi_door := Vector3.ZERO
var _poi_win_out := Vector3.ZERO
var _poi_runaway := Vector3.ZERO
var _boat_base := Vector3.ZERO
var _drum_at := Vector3.ZERO
var _box_at := Vector3.ZERO
var _bench_drop_at := Vector3.ZERO
var _synced := false


func setup(b) -> void:
	add_to_group("bessi_tasks")
	_store(b)
	_boat(b)


# --- N1, the store (Bessi Stores) -----------------------------------------------------

func _store(b) -> void:
	var shore := Bessi.shore_x(STORE_Z)
	var hx := STORE.x * 0.5             # 3.25
	var hz := STORE.z * 0.5             # 3.80
	var front_x := shore - Bessi.PROM_IN # promenade landward edge (shore - 56.0)
	var store_x := front_x - hx          # store extends inland (-X)

	# Sample terrain across the whole footprint so the tiled concrete floor sits
	# cleanly above the highest corner (zero bare grass inside, zero floating walls).
	var max_g := -1e9
	for sx in [-hx, 0.0, hx]:
		for sz in [-hz, 0.0, hz]:
			max_g = maxf(max_g, b._h(store_x + sx, STORE_Z + sz))
	var prom_door_y: float = b._h(front_x + 1.5, STORE_Z - 1.35) + 0.14
	var floor_y := maxf(max_g + 0.08, prom_door_y + 0.04)
	var at := Vector3(store_x, floor_y, STORE_Z)

	store = Node3D.new()
	store.name = "BatteryStore"
	store.position = at
	b.world.add_child(store)

	# Palette: weathered coastal plaster, terracotta dado, timber & dark iron
	var cream := ToonMat.make(Color(0.89, 0.85, 0.76), 0.016)
	var dado := ToonMat.make(Color(0.66, 0.34, 0.25), 0.016)
	var conc := ToonMat.make(Color(0.52, 0.51, 0.48), 0.014)
	var tile_a := ToonMat.make(Color(0.69, 0.66, 0.61), 0.008)
	var tile_b := ToonMat.make(Color(0.61, 0.59, 0.54), 0.008)
	var grout := ToonMat.make(Color(0.42, 0.41, 0.39), 0.008)
	var wood_dark := ToonMat.make(Color(0.38, 0.25, 0.16), 0.014)
	var wood_mid := ToonMat.make(Color(0.56, 0.39, 0.24), 0.014)
	var wood_light := ToonMat.make(Color(0.72, 0.55, 0.36), 0.012)
	var roof_mat := ToonMat.make(Color(0.48, 0.30, 0.24), 0.016)
	var iron := ToonMat.make(Color(0.20, 0.22, 0.25), 0.012, 0.45)
	var steel := ToonMat.make(Color(0.58, 0.61, 0.64), 0.014, 0.40)
	var steel_bright := ToonMat.make(Color(0.76, 0.79, 0.82), 0.01, 0.32)
	var brass := ToonMat.make(Color(0.86, 0.68, 0.24), 0.01, 0.35)

	# --- 1. Tiled concrete floor, sunk foundation skirt & threshold ramp ---
	var floor_body := StaticBody3D.new()
	floor_body.name = "StoreFloor"
	store.add_child(floor_body)
	# Sunk foundation skirt (~1.1 m below floor top so nothing floats on coastal slope)
	var skirt := Build.box(Vector3(STORE.x + 0.24, 1.10, STORE.z + 0.24), conc, Vector3(0, -0.565, 0), Vector3.ZERO, "FoundationSkirt")
	skirt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	floor_body.add_child(skirt)
	# Grout bed slightly recessed below tiles (zero z-fighting)
	var bed := Build.box(Vector3(STORE.x - 0.04, 0.06, STORE.z - 0.04), grout, Vector3(0, -0.045, 0), Vector3.ZERO, "FloorBed")
	bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	floor_body.add_child(bed)
	# Checker concrete tiles flush at y = 0.0 (6 x 7 grid)
	var cols := 6
	var rows := 7
	var tw := (STORE.x - 0.26) / float(cols)
	var td := (STORE.z - 0.26) / float(rows)
	for ix in cols:
		for iz in rows:
			var tx := -hx + 0.13 + (float(ix) + 0.5) * tw
			var tz := -hz + 0.13 + (float(iz) + 0.5) * td
			var tile := Build.box(Vector3(tw - 0.025, 0.02, td - 0.025), tile_a if (ix + iz) % 2 == 0 else tile_b, Vector3(tx, -0.01, tz), Vector3.ZERO, "Tile_%d_%d" % [ix, iz])
			tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			floor_body.add_child(tile)
	# Clean flat floor collider with top at exact y = 0.0
	floor_body.add_child(b._box_shape(Vector3(STORE.x, 0.40, STORE.z), Transform3D(Basis(), Vector3(0, -0.20, 0))))

	# Smooth wide concrete threshold ramp across the shutter doorway & front porch apron
	var prom_rel_y := prom_door_y - floor_y
	var ramp_len := 1.65
	var p_in := Vector3(hx - 0.05, 0.0, 0.0)
	var p_out := Vector3(hx + ramp_len, minf(prom_rel_y - 0.03, -0.04), 0.0)
	var rv := p_out - p_in
	var rx := rv.normalized()
	var ry := Vector3.BACK.cross(rx).normalized()
	var rz := rx.cross(ry).normalized()
	var r_basis := Basis(rx, ry, rz).orthonormalized()
	var r_size := Vector3(rv.length() + 0.08, 0.45, STORE.z + 0.20)
	var r_xf := Transform3D(r_basis, (p_in + p_out) * 0.5 - ry * 0.225)
	var ramp_mesh := Build.box(r_size, conc, Vector3.ZERO, Vector3.ZERO, "ThresholdRamp")
	ramp_mesh.transform = r_xf
	ramp_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	floor_body.add_child(ramp_mesh)
	floor_body.add_child(b._box_shape(r_size, r_xf))

	# --- 2. Thick coastal plaster walls with real shutter & serving-window cutouts ---
	var walls := StaticBody3D.new()
	walls.name = "StoreWalls"
	store.add_child(walls)
	var wt := 0.22
	var dado_h := 1.15
	var add_wall := func(sz: Vector3, pos: Vector3, nm: String, split_dado: bool = true) -> void:
		if split_dado and pos.y - sz.y * 0.5 < dado_h and pos.y + sz.y * 0.5 > dado_h:
			var y0 := pos.y - sz.y * 0.5
			var y1 := pos.y + sz.y * 0.5
			var h_lo := dado_h - y0
			var h_hi := y1 - dado_h
			walls.add_child(Build.box(Vector3(sz.x, h_lo, sz.z), dado, Vector3(pos.x, y0 + h_lo * 0.5, pos.z), Vector3.ZERO, nm + "_Lo"))
			walls.add_child(Build.box(Vector3(sz.x, h_hi, sz.z), cream, Vector3(pos.x, dado_h + h_hi * 0.5, pos.z), Vector3.ZERO, nm + "_Hi"))
			walls.add_child(Build.box(Vector3(sz.x + 0.03, 0.045, sz.z + 0.03), wood_dark, Vector3(pos.x, dado_h, pos.z), Vector3.ZERO, nm + "_Rail"))
		else:
			var mat := dado if (pos.y + sz.y * 0.5 <= dado_h + 0.05) else cream
			walls.add_child(Build.box(sz, mat, pos, Vector3.ZERO, nm))
		walls.add_child(b._box_shape(sz, Transform3D(Basis(), pos)))

	# Back wall (-X), North wall (-Z), South wall (+Z)
	add_wall.call(Vector3(wt, STORE.y, STORE.z), Vector3(-hx + wt * 0.5, STORE.y * 0.5, 0), "BackWall", true)
	add_wall.call(Vector3(STORE.x, STORE.y, wt), Vector3(0, STORE.y * 0.5, -hz + wt * 0.5), "NorthWall", true)
	add_wall.call(Vector3(STORE.x, STORE.y, wt), Vector3(0, STORE.y * 0.5, hz - wt * 0.5), "SouthWall", true)

	# Front wall (+X) segmented cleanly around:
	#   Shutter doorway: z = -2.80 .. +0.10 (width 2.90, height 0 .. 2.35)
	#   Serving window:  z = +1.35 .. +2.85 (width 1.50, height 1.05 .. 2.15)
	var fx := hx - wt * 0.5
	add_wall.call(Vector3(wt, STORE.y, 1.00), Vector3(fx, STORE.y * 0.5, -3.30), "FrontNorthPillar", true)
	add_wall.call(Vector3(wt, STORE.y - 2.35, 2.90), Vector3(fx, 2.35 + (STORE.y - 2.35) * 0.5, -1.35), "FrontShutterHeader", false)
	add_wall.call(Vector3(wt, STORE.y, 1.25), Vector3(fx, STORE.y * 0.5, 0.725), "FrontCenterPillar", true)
	add_wall.call(Vector3(wt, 1.05, 1.50), Vector3(fx, 0.525, 2.10), "FrontWindowBelow", false)
	add_wall.call(Vector3(wt, STORE.y - 2.15, 1.50), Vector3(fx, 2.15 + (STORE.y - 2.15) * 0.5, 2.10), "FrontWindowHeader", false)
	add_wall.call(Vector3(wt, STORE.y, 0.95), Vector3(fx, STORE.y * 0.5, 3.325), "FrontSouthPillar", true)

	# Solid roof, timber fascia & overhanging slanted front awning
	var roof_sz := Vector3(STORE.x + 0.55, 0.24, STORE.z + 0.55)
	walls.add_child(Build.box(roof_sz, roof_mat, Vector3(0, STORE.y + 0.12, 0), Vector3.ZERO, "Roof"))
	walls.add_child(b._box_shape(roof_sz, Transform3D(Basis(), Vector3(0, STORE.y + 0.12, 0))))
	walls.add_child(Build.box(Vector3(STORE.x + 0.62, 0.14, STORE.z + 0.62), wood_dark, Vector3(0, STORE.y + 0.04, 0), Vector3.ZERO, "Fascia"))
	# Overhanging slanted timber front awning (+X) supported only at extreme front corners
	var awn := Build.box(Vector3(2.05, 0.11, STORE.z + 0.45), roof_mat, Vector3(hx + 0.95, 3.10, 0), Vector3(0, 0, -11.0), "FrontAwning")
	walls.add_child(awn)
	walls.add_child(b._box_shape(Vector3(2.05, 0.14, STORE.z + 0.45), awn.transform))
	# Awning cross-beam & two corner timber posts (z = +-3.70, well clear of shutter & window)
	walls.add_child(Build.box(Vector3(0.14, 0.16, STORE.z + 0.15), wood_dark, Vector3(hx + 1.82, 2.84, 0), Vector3.ZERO, "AwningBeam"))
	for sz_s in [-1.0, 1.0]:
		var pz: float = float(sz_s) * 3.70
		var post_bot := minf(prom_rel_y - 0.15, -0.35)
		var post_h := 2.84 - post_bot
		walls.add_child(Build.box(Vector3(0.13, post_h, 0.13), wood_dark, Vector3(hx + 1.82, post_bot + post_h * 0.5, pz), Vector3.ZERO, "AwningPost"))
		walls.add_child(Build.box(Vector3(0.24, 0.24, 0.24), conc, Vector3(hx + 1.82, post_bot + 0.18, pz), Vector3.ZERO, "AwningFoot"))
		walls.add_child(b._box_shape(Vector3(0.18, post_h, 0.18), Transform3D(Basis(), Vector3(hx + 1.82, post_bot + post_h * 0.5, pz))))
		# Decorative angled timber rafter brace up high
		walls.add_child(Build.box(Vector3(0.10, 0.65, 0.10), wood_mid, Vector3(hx + 1.58, 2.66, pz), Vector3(0, 0, 38), "AwningBrace"))

	# Framed painted timber signboard mounted prominently on the front awning fascia
	var sign_bg := ToonMat.make(Color(0.13, 0.34, 0.38), 0.012)
	var sign_x := hx + 1.88
	var sign_y := 2.76
	var sign_z := -1.10
	walls.add_child(Build.box(Vector3(0.10, 0.56, 4.10), wood_dark, Vector3(sign_x, sign_y, sign_z), Vector3.ZERO, "SignFrame"))
	walls.add_child(Build.box(Vector3(0.12, 0.46, 3.96), sign_bg, Vector3(sign_x + 0.01, sign_y, sign_z), Vector3.ZERO, "SignBoard"))
	store.add_child(Build.label3d("BESSI STORES", Vector3(sign_x + 0.09, sign_y + 0.09, sign_z), Vector3(0, 90, 0), 0.21, Color(1.0, 0.96, 0.84)))
	store.add_child(Build.label3d("CHAI · TORCHES · BATTERIES", Vector3(sign_x + 0.09, sign_y - 0.12, sign_z), Vector3(0, 90, 0), 0.105, Color(0.98, 0.84, 0.42)))

	# Warm hanging porch bulb + OmniLight3D under the awning
	var porch_p := Vector3(hx + 0.95, 2.74, 0.50)
	store.add_child(Build.cyl(0.012, 0.32, iron, porch_p + Vector3(0, 0.20, 0), Vector3.ZERO, 6, "PorchCord"))
	store.add_child(Build.cone(0.16, 0.10, ToonMat.make(Color(0.16, 0.36, 0.28), 0.01), porch_p + Vector3(0, 0.05, 0), Vector3.ZERO, 10, "PorchShade"))
	store.add_child(Build.sphere(0.075, ToonMat.make(Color(1.0, 0.94, 0.74), 0.0, 0.4, Color(1.0, 0.86, 0.52)), porch_p, Vector3.ONE, "PorchBulb"))
	var porch_light := OmniLight3D.new()
	porch_light.name = "PorchLight"
	porch_light.light_color = Color(1.0, 0.84, 0.56)
	porch_light.light_energy = 1.35
	porch_light.omni_range = 9.0
	porch_light.position = porch_p + Vector3(0.15, -0.10, 0)
	store.add_child(porch_light)

	# --- 3. Wide corrugated steel rolling shutter, guide tracks & roller hood ---
	var sh_z := -1.35
	var sh_w := 2.86
	var sh_h := 2.38
	# Side steel guide tracks bolted to doorway jambs
	walls.add_child(Build.box(Vector3(0.12, 2.50, 0.08), iron, Vector3(hx + 0.04, 1.25, -2.82), Vector3.ZERO, "ShutterTrackL"))
	walls.add_child(Build.box(Vector3(0.12, 2.50, 0.08), iron, Vector3(hx + 0.04, 1.25, 0.12), Vector3.ZERO, "ShutterTrackR"))
	# Upper steel roller drum hood (shutter rolls cleanly up into this box)
	walls.add_child(Build.box(Vector3(0.36, 0.56, 3.16), iron, Vector3(hx + 0.14, 2.66, sh_z), Vector3.ZERO, "ShutterHood"))
	walls.add_child(Build.cyl(0.24, 3.04, steel, Vector3(hx + 0.16, 2.64, sh_z), Vector3(90, 0, 0), 12, "ShutterDrum"))

	shutter = StaticBody3D.new()
	shutter.name = "Shutter"
	shutter.position = Vector3(hx + 0.04, 0.0, sh_z)
	var look := Node3D.new()
	look.name = "Look"
	shutter.add_child(look)
	look.add_child(Build.box(Vector3(0.08, sh_h, sh_w), steel, Vector3(0, sh_h * 0.5, 0), Vector3.ZERO, "Panel"))
	var rib_mat := ToonMat.make(Color(0.42, 0.45, 0.48), 0.01)
	for k in 8:
		look.add_child(Build.box(Vector3(0.105, 0.045, sh_w - 0.02), rib_mat, Vector3(0.01, 0.22 + float(k) * 0.28, 0), Vector3.ZERO, "Rib%d" % k))
	# Bottom steel angle bar + red-painted pull lip (does not squash as shutter rolls up)
	var lip_mat := ToonMat.make(Color(0.76, 0.22, 0.18), 0.01)
	shutter.add_child(Build.box(Vector3(0.14, 0.09, sh_w + 0.02), lip_mat, Vector3(0.02, 0.045, 0), Vector3.ZERO, "PullLip"))
	for gz in [-0.65, 0.65]:
		shutter.add_child(Build.box(Vector3(0.08, 0.04, 0.24), iron, Vector3(0.09, 0.06, gz), Vector3.ZERO, "PullLoop"))
	var sh_col := CollisionShape3D.new()
	sh_col.name = "ShutterCol"
	var sh_col_shape := BoxShape3D.new()
	sh_col_shape.size = Vector3(0.14, sh_h, sh_w)
	sh_col.shape = sh_col_shape
	sh_col.position = Vector3(0, sh_h * 0.5, 0)
	shutter.add_child(sh_col)
	_shutter_base_x = shutter.position.x
	shutter.set_meta("on_headbutt", func(p: PlayerRig): _on_shutter_headbutt(p))
	store.add_child(shutter)

	# --- 4. Wall-mounted iron chain-pulley box bolted onto center front pillar ---
	handle = Workable.new()
	handle.name = "ShutterHandle"
	handle.kind = "hold"
	handle.label = "shutter"
	handle.verb = "hold up"
	handle.work_s = 1.4
	handle.close_s = 0.45
	handle.stand = Vector3(0.84, 0, 0)
	handle.position = Vector3(hx + 0.08, 1.15, 0.50)
	# Wall backing plate & steel brackets bolted onto concrete pillar (y_store = 1.90 -> y_rel = +0.75)
	handle.add_child(Build.box(Vector3(0.06, 0.42, 0.36), iron, Vector3(-0.06, 0.75, 0), Vector3.ZERO, "MountPlate"))
	for by in [0.60, 0.90]:
		handle.add_child(Build.box(Vector3(0.16, 0.05, 0.30), iron, Vector3(0.0, by, 0), Vector3.ZERO, "Bracket"))
	# Cast-iron gearbox housing & sprocket wheel
	handle.add_child(Build.box(Vector3(0.20, 0.30, 0.26), iron, Vector3(0.08, 0.75, 0), Vector3.ZERO, "Gearbox"))
	handle.add_child(Build.cyl(0.13, 0.07, steel, Vector3(0.11, 0.75, 0.14), Vector3(90, 0, 0), 12, "Sprocket"))
	# Hanging vertical metal chain loop (y_store = 0.75..1.90 -> y_rel = -0.40..+0.75)
	for li in 11:
		var ly := -0.38 + float(li) * 0.105
		var rot_a := Vector3(0, 0, 0) if li % 2 == 0 else Vector3(0, 90, 0)
		handle.add_child(Build.box(Vector3(0.032, 0.075, 0.018), steel_bright, Vector3(0.11, ly, -0.055), rot_a, "ChainL_%d" % li))
		handle.add_child(Build.box(Vector3(0.032, 0.075, 0.018), steel_bright, Vector3(0.11, ly, 0.055), rot_a, "ChainR_%d" % li))
	# Bottom loop connector & bright brass/yellow pull-ring grip right at y = 1.15 (y_rel = 0.0)
	handle.add_child(Build.box(Vector3(0.035, 0.035, 0.14), iron, Vector3(0.11, -0.41, 0), Vector3.ZERO, "ChainLoopBot"))
	handle.add_child(Build.box(Vector3(0.042, 0.036, 0.17), brass, Vector3(0.12, 0.08, 0), Vector3.ZERO, "PullRingTop"))
	handle.add_child(Build.box(Vector3(0.042, 0.044, 0.17), brass, Vector3(0.12, -0.08, 0), Vector3.ZERO, "PullRingBot"))
	handle.add_child(Build.box(Vector3(0.042, 0.16, 0.036), brass, Vector3(0.12, 0.0, -0.072), Vector3.ZERO, "PullRingL"))
	handle.add_child(Build.box(Vector3(0.042, 0.16, 0.036), brass, Vector3(0.12, 0.0, 0.072), Vector3.ZERO, "PullRingR"))
	# Clean targeting collider enclosing chain, pull ring & gearbox
	handle.add_child(b._box_shape(Vector3(0.46, 1.35, 0.46), Transform3D(Basis(), Vector3(0.10, 0.20, 0))))
	handle.on_amount = func(a: float):
		var lift := shutter_max_lift * a
		shutter.position.y = lift
		look.scale.y = clampf((sh_h - lift) / sh_h, 0.04, 1.0)
		var rem := maxf(0.14, sh_h - lift)
		sh_col_shape.size.y = rem
		sh_col.position.y = rem * 0.5
	store.add_child(handle)

	# --- 5. Barred serving window (z = +1.35 .. +2.85, y = 1.05 .. 2.15) ---
	var win_z := 2.10
	# Timber window surround & inside/outside serving sill ledge
	walls.add_child(Build.box(Vector3(0.50, 0.06, 1.62), wood_mid, Vector3(fx, 1.04, win_z), Vector3.ZERO, "WindowSill"))
	walls.add_child(b._box_shape(Vector3(0.50, 0.06, 1.62), Transform3D(Basis(), Vector3(fx, 1.04, win_z))))
	walls.add_child(Build.box(Vector3(0.28, 0.07, 1.60), wood_dark, Vector3(fx, 2.16, win_z), Vector3.ZERO, "WindowTopTrim"))
	walls.add_child(Build.box(Vector3(0.26, 1.12, 0.07), wood_dark, Vector3(fx, 1.60, 1.35), Vector3.ZERO, "WindowJambL"))
	walls.add_child(Build.box(Vector3(0.26, 1.12, 0.07), wood_dark, Vector3(fx, 1.60, 2.85), Vector3.ZERO, "WindowJambR"))
	# 4 thin dark iron bars with a clean pass-through serving gap at sill level (y = 1.05..1.35)
	for bi in 4:
		var bz := 1.59 + float(bi) * 0.34
		if bi == 1 or bi == 2:
			walls.add_child(Build.cyl(0.014, 0.80, iron, Vector3(fx + 0.04, 1.76, bz), Vector3.ZERO, 8, "WindowBarMid%d" % bi))
		else:
			walls.add_child(Build.cyl(0.014, 1.10, iron, Vector3(fx + 0.04, 1.60, bz), Vector3.ZERO, 8, "WindowBar%d" % bi))
	# Horizontal crossbar framing the teacup pass-through slot
	walls.add_child(Build.box(Vector3(0.032, 0.032, 1.48), iron, Vector3(fx + 0.04, 1.36, win_z), Vector3.ZERO, "WindowPassBar"))
	# Dedicated layer-4 interactable node for serving window (never blocks walking or sight)
	tea_window = Build.interact_area(Vector3(0.65, 0.95, 1.40), Vector3(fx, 1.50, win_z), "Serving window",
		func(p): _on_window_talk(p), "TeaWindowServe")
	tea_window.set_meta("blocked_fn", func() -> String:
		if tea_phase in ["runaway", "returning"]:
			return "Naresh ran off! Whistle [Q / L3] to call him back"
		if tea_phase == "tasting":
			return "Naresh is tasting it..."
		return "")
	tea_window.set_meta("prompt_fn", func(_p) -> String:
		if tea_phase == "need_tea":
			return "Ask Naresh for his tea order"
		return "Serving window")
	tea_window.set_meta("held_prompt_fn", func(_p, item: Carryable) -> String:
		if item == null or item.kind != "tea_cup":
			return ""
		if tea_phase in ["runaway", "returning"]:
			return "Naresh ran off! Whistle [Q / L3] to call him back"
		if tea_phase == "tasting":
			return "Naresh is tasting it..."
		if tea_phase == "need_tea":
			return "Hand cup of tea to Naresh"
		return "")
	tea_window.set_meta("held_action", func(p, item: Carryable, _dt: float, first: bool):
		if first and item != null and item.kind == "tea_cup":
			serve_tea(p))
	store.add_child(tea_window)

	# --- 6. Warm dim interior ceiling bulb (readable without torches, torches sharpen labels) ---
	var bulb_p := Vector3(0.0, 2.90, 0.25)
	store.add_child(Build.cyl(0.012, 0.50, iron, Vector3(0.0, 3.15, 0.25), Vector3.ZERO, 6, "InteriorCord"))
	store.add_child(Build.cone(0.18, 0.10, ToonMat.make(Color(0.22, 0.38, 0.34), 0.01), bulb_p + Vector3(0, 0.06, 0), Vector3.ZERO, 10, "InteriorShade"))
	store.add_child(Build.sphere(0.07, ToonMat.make(Color(1.0, 0.90, 0.65), 0.0, 0.4, Color(1.0, 0.82, 0.48)), bulb_p, Vector3.ONE, "InteriorBulb"))
	var light := OmniLight3D.new()
	light.name = "InteriorLight"
	light.light_color = Color(1.0, 0.82, 0.56)
	light.light_energy = 0.75
	light.omni_range = 7.5
	light.position = bulb_p - Vector3(0, 0.14, 0)
	store.add_child(light)

	# --- 7. L-shaped tea counter under the serving window (top at y = 0.90) ---
	var counter := StaticBody3D.new()
	counter.name = "TeaCounter"
	store.add_child(counter)
	# Main leg against front-south wall: x = +1.70 .. +3.02, z = +0.75 .. +3.55
	var c_main_sz := Vector3(1.32, 0.84, 2.80)
	var c_main_p := Vector3(2.36, 0.42, 2.15)
	counter.add_child(Build.box(c_main_sz, wood_dark, c_main_p, Vector3.ZERO, "CounterBase"))
	counter.add_child(Build.box(Vector3(1.40, 0.06, 2.88), wood_light, Vector3(2.34, 0.87, 2.15), Vector3.ZERO, "CounterTop"))
	counter.add_child(b._box_shape(Vector3(1.40, 0.90, 2.88), Transform3D(Basis(), Vector3(2.34, 0.45, 2.15))))
	# South L-return holding the wash sink: x = +0.92 .. +1.70, z = +2.85 .. +3.55
	counter.add_child(Build.box(Vector3(0.80, 0.84, 0.70), wood_dark, Vector3(1.32, 0.42, 3.20), Vector3.ZERO, "SinkBase"))
	counter.add_child(Build.box(Vector3(0.86, 0.06, 0.76), wood_light, Vector3(1.32, 0.87, 3.20), Vector3.ZERO, "SinkTop"))
	counter.add_child(b._box_shape(Vector3(0.86, 0.90, 0.76), Transform3D(Basis(), Vector3(1.32, 0.45, 3.20))))

	# Gas/kerosene stove (`TeaStove`) with side control deck & red knob
	tea_stove = StaticBody3D.new()
	tea_stove.name = "TeaStove"
	tea_stove.position = Vector3(2.25, 0.90, 1.45)
	tea_stove.add_child(Build.box(Vector3(0.50, 0.13, 0.68), iron, Vector3(0, 0.065, -0.10), Vector3.ZERO, "StoveBody"))
	tea_stove.add_child(Build.cyl(0.17, 0.04, ToonMat.make(Color(0.14, 0.15, 0.17)), Vector3(0, 0.14, 0.04), Vector3.ZERO, 14, "BurnerRing"))
	# 4 cast-iron grate prongs
	for gi in 4:
		var ang := float(gi) * PI * 0.5 + PI * 0.25
		tea_stove.add_child(Build.box(Vector3(0.03, 0.03, 0.14), iron, Vector3(cos(ang) * 0.13, 0.155, 0.04 + sin(ang) * 0.13), Vector3(0, rad_to_deg(-ang), 0), "Grate%d" % gi))
	# Red control knob facing -X (toward aisle) on the north control deck
	var knob_mat := ToonMat.make(Color(0.86, 0.18, 0.16), 0.008)
	tea_stove.add_child(Build.box(Vector3(0.04, 0.08, 0.20), steel, Vector3(-0.25, 0.07, -0.30), Vector3.ZERO, "KnobPlate"))
	tea_stove.add_child(Build.cyl(0.035, 0.06, knob_mat, Vector3(-0.29, 0.07, -0.30), Vector3(0, 0, 90), 10, "RedKnob"))
	tea_stove.add_child(Build.cyl(0.018, 0.22, brass, Vector3(-0.18, 0.06, -0.14), Vector3(90, 0, 0), 8, "FuelPipe"))
	# Glowing burner ring + flame tongues + warm burner OmniLight (visible around pot base when stove ON)
	var flame_mat := ToonMat.make(Color(1.0, 0.52, 0.12), 0.0, 0.2, Color(1.0, 0.44, 0.06))
	var flame_tip := ToonMat.make(Color(1.0, 0.82, 0.22), 0.0, 0.2, Color(1.0, 0.72, 0.14))
	burner_glow = Build.cyl(0.178, 0.024, flame_mat, Vector3(0, 0.152, 0.04), Vector3.ZERO, 16, "BurnerGlow")
	for fl_i in 10:
		var fa := float(fl_i) * TAU / 10.0
		burner_glow.add_child(Build.cone(0.022, 0.052, flame_tip if fl_i % 2 == 0 else flame_mat,
			Vector3(cos(fa) * 0.162, 0.022, sin(fa) * 0.162), Vector3.ZERO, 6, "Flame%d" % fl_i))
	var b_light := OmniLight3D.new()
	b_light.name = "BurnerLight"
	b_light.light_color = Color(1.0, 0.50, 0.14)
	b_light.light_energy = 1.0
	b_light.omni_range = 2.6
	b_light.position = Vector3(0, 0.08, 0)
	burner_glow.add_child(b_light)
	burner_glow.visible = false
	tea_stove.add_child(burner_glow)
	# Collider centered on stove base + side knob deck so TeaPot above stays cleanly targetable
	tea_stove.add_child(b._box_shape(Vector3(0.56, 0.18, 0.36), Transform3D(Basis(), Vector3(-0.04, 0.09, -0.26))))
	tea_stove.set_meta("prompt", "Turn stove on")
	tea_stove.set_meta("prompt_fn", func(_p) -> String: return "Turn stove off" if stove_on else "Turn stove on")
	tea_stove.set_meta("callback", func(p): toggle_stove(p))
	store.add_child(tea_stove)

	# Stainless steel boiling pot (`TeaPot`) sitting on the stove grate
	tea_pot = StaticBody3D.new()
	tea_pot.name = "TeaPot"
	tea_pot.position = Vector3(2.25, 1.06, 1.49)
	tea_pot.add_child(Build.cyl(0.155, 0.152, steel_bright, Vector3(0, 0.076, 0), Vector3.ZERO, 16, "PotWall"))
	tea_pot.add_child(Build.cyl(0.143, 0.008, ToonMat.make(Color(0.20, 0.22, 0.24)), Vector3(0, 0.152, 0), Vector3.ZERO, 16, "PotInside"))
	# Insulated pot handle sticking toward the aisle (-X / -Z)
	tea_pot.add_child(Build.box(Vector3(0.20, 0.032, 0.036), iron, Vector3(-0.22, 0.13, -0.02), Vector3(0, 12, -8), "PotHandle"))
	# Liquid surface disc (sits cleanly ABOVE PotInside inside the silver rim so chai colour gleams!)
	var liq_mat := StandardMaterial3D.new()
	liq_mat.albedo_color = Color(0.60, 0.78, 0.88, 1.0)
	liq_mat.roughness = 0.22
	pot_liquid = Build.cyl(0.139, 0.012, liq_mat, Vector3(0, 0.158, 0), Vector3.ZERO, 16, "PotLiquid")
	pot_liquid.visible = false
	tea_pot.add_child(pot_liquid)
	# Boil-over foam/scorch crown & spill lobes (hidden by default; revealed on boil-over past 11 s)
	var foam_mat := ToonMat.make(Color(0.46, 0.28, 0.16), 0.008)
	var foam_dark := ToonMat.make(Color(0.18, 0.10, 0.06), 0.008)
	var foam_light := ToonMat.make(Color(0.82, 0.68, 0.50), 0.008)
	boil_foam = Build.cyl(0.162, 0.048, foam_mat, Vector3(0, 0.166, 0), Vector3.ZERO, 14, "BoilFoam")
	for fi in 7:
		var fa := float(fi) * TAU / 7.0 + 0.2
		var fr := 0.115 + (0.035 if fi % 2 == 0 else 0.012)
		var f_rad := 0.052 if fi % 2 == 0 else 0.040
		var fy := 0.022 if fi % 2 == 0 else 0.008
		boil_foam.add_child(Build.sphere(f_rad, foam_light if fi % 3 == 0 else foam_mat, Vector3(cos(fa) * fr, fy, sin(fa) * fr), Vector3(1.15, 0.72, 1.15), "FoamLobe%d" % fi))
	boil_foam.add_child(Build.sphere(0.068, foam_dark, Vector3(0.01, 0.025, -0.01), Vector3(1.1, 0.55, 1.1), "FoamCenter"))
	# Scorched drips down the rim + burnt puddle on the stove deck
	for di in 4:
		var da := float(di) * PI * 0.5 + 0.4
		boil_foam.add_child(Build.cyl(0.024, 0.11, foam_dark, Vector3(cos(da) * 0.156, -0.055, sin(da) * 0.156), Vector3.ZERO, 8, "ScorchDrip%d" % di))
	boil_foam.add_child(Build.cyl(0.21, 0.012, foam_dark, Vector3(0, -0.155, 0), Vector3.ZERO, 14, "StoveScorchPuddle"))
	boil_foam.visible = false
	tea_pot.add_child(boil_foam)
	# Steam anchor node & deterministic translucent puff pool
	steam_root = Node3D.new()
	steam_root.name = "SteamRoot"
	steam_root.position = Vector3(0, 0.19, 0)
	tea_pot.add_child(steam_root)
	_build_steam_pool()
	tea_pot.add_child(b._box_shape(Vector3(0.36, 0.26, 0.36), Transform3D(Basis(), Vector3(0, 0.12, 0))))
	tea_pot.set_meta("prompt", "Boiling pot (empty)")
	tea_pot.set_meta("prompt_fn", func(_p) -> String: return pot_status_prompt())
	tea_pot.set_meta("callback", func(p): p.say(pot_status_prompt() + ".", 2.5))
	store.add_child(tea_pot)

	# Clean ceramic chai cups (`TeaCups`) on a small wooden tray beside the stove
	tea_cups = StaticBody3D.new()
	tea_cups.name = "TeaCups"
	tea_cups.position = Vector3(2.25, 0.90, 2.25)
	tea_cups.add_child(Build.box(Vector3(0.34, 0.025, 0.40), wood_mid, Vector3(0, 0.0125, 0), Vector3.ZERO, "CupTray"))
	var cup_cream := ToonMat.make(Color(0.95, 0.92, 0.84), 0.008)
	var cup_clay := ToonMat.make(Color(0.76, 0.42, 0.28), 0.008)
	var cup_offsets := [Vector3(-0.06, 0.025, -0.09), Vector3(0.06, 0.025, 0.08), Vector3(-0.04, 0.025, 0.09)]
	for ci in cup_offsets.size():
		var co: Vector3 = cup_offsets[ci]
		var cm := cup_cream if ci != 1 else cup_clay
		tea_cups.add_child(Build.cyl(0.045, 0.085, cm, co + Vector3(0, 0.0425, 0), Vector3.ZERO, 10, "Cup%d" % ci))
		tea_cups.add_child(Build.box(Vector3(0.03, 0.045, 0.015), cm, co + Vector3(-0.05, 0.045, 0), Vector3.ZERO, "CupHandle%d" % ci))
	tea_cups.add_child(b._box_shape(Vector3(0.38, 0.18, 0.44), Transform3D(Basis(), Vector3(0, 0.09, 0))))
	tea_cups.set_meta("prompt", "Tea cups")
	tea_cups.set_meta("prompt_fn", func(p) -> String:
		if p != null and p.held != null:
			return ""
		if _pot_total() == 0 and tea_boil_state != "burnt":
			return "Tea cups (pot is empty)"
		if tea_boil_state == "burnt":
			return "Pot boiled over — rinse it at the sink first"
		return "Pour a cup of tea")
	tea_cups.set_meta("callback", func(p): pour_cup(p))
	store.add_child(tea_cups)

	# Brass cash tin & Naresh's funny IOU note at window/south end of counter
	var cash_p := Vector3(2.45, 0.90, 2.92)
	store.add_child(Build.box(Vector3(0.26, 0.14, 0.18), brass, cash_p + Vector3(0.10, 0.07, 0.18), Vector3(0, -14, 0), "CashTin"))
	store.add_child(Build.box(Vector3(0.27, 0.025, 0.19), iron, cash_p + Vector3(0.10, 0.145, 0.18), Vector3(0, -14, 0), "CashLid"))
	iou_note = NareshNote.make(store, "bessi_store_iou", Vector3(2.35, 1.03, 2.90), -90.0, IOU_TEXT)
	iou_note.name = "StoreIOUNote"
	iou_note.rotation_degrees = Vector3(-42.0, -90.0, 0.0)

	# Shop wash sink & curved brass tap (`TeaSink`) on the south L-return
	tea_sink = StaticBody3D.new()
	tea_sink.name = "TeaSink"
	tea_sink.position = Vector3(1.35, 0.90, 3.15)
	tea_sink.add_child(Build.box(Vector3(0.56, 0.05, 0.48), steel_bright, Vector3(0, 0.025, 0), Vector3.ZERO, "SinkRim"))
	tea_sink.add_child(Build.box(Vector3(0.46, 0.03, 0.38), ToonMat.make(Color(0.32, 0.35, 0.38)), Vector3(0, 0.042, 0), Vector3.ZERO, "SinkBasin"))
	tea_sink.add_child(Build.cyl(0.035, 0.02, iron, Vector3(0, 0.052, 0), Vector3.ZERO, 8, "Drain"))
	# Curved brass gooseneck tap rising from back (+Z) of sink
	tea_sink.add_child(Build.cyl(0.022, 0.24, brass, Vector3(0, 0.15, 0.19), Vector3.ZERO, 8, "TapStem"))
	tea_sink.add_child(Build.box(Vector3(0.04, 0.04, 0.16), brass, Vector3(0, 0.26, 0.12), Vector3.ZERO, "TapNeck"))
	tea_sink.add_child(Build.cyl(0.018, 0.07, brass, Vector3(0, 0.23, 0.05), Vector3.ZERO, 8, "TapSpout"))
	tea_sink.add_child(Build.box(Vector3(0.10, 0.025, 0.025), brass, Vector3(-0.08, 0.10, 0.19), Vector3.ZERO, "TapValve"))
	tea_sink.add_child(b._box_shape(Vector3(0.60, 0.34, 0.52), Transform3D(Basis(), Vector3(0, 0.17, 0))))
	tea_sink.set_meta("prompt", "Sink (pot is clean)")
	tea_sink.set_meta("prompt_fn", func(_p) -> String:
		return "Sink (pot is clean)" if (_pot_total() == 0 and tea_boil_state == "empty") else "Rinse and empty the pot")
	tea_sink.set_meta("callback", func(p): rinse_pot(p))
	store.add_child(tea_sink)

	# --- 8. Weathered Wall Chai Recipe Card (`RecipeCard`) on south wall at eye height ---
	recipe_card = Node3D.new()
	recipe_card.name = "RecipeCard"
	recipe_card.position = Vector3(0.10, 1.58, 3.55)
	recipe_card.add_child(Build.box(Vector3(1.64, 0.72, 0.045), wood_dark, Vector3.ZERO, Vector3.ZERO, "RecipeFrame"))
	recipe_card.add_child(Build.box(Vector3(1.52, 0.60, 0.052), ToonMat.make(Color(0.84, 0.78, 0.66), 0.008), Vector3(0, 0, -0.006), Vector3.ZERO, "RecipePaper"))
	for px in [-0.68, 0.68]:
		for py in [-0.24, 0.24]:
			recipe_card.add_child(Build.sphere(0.016, ToonMat.flat(Color(0.80, 0.20, 0.16)), Vector3(px, py, -0.036), Vector3.ONE, "Pin"))
	var rec_lbl := Build.label3d(RECIPE_TEXT, Vector3(0, 0, -0.042), Vector3(0, 180, 0), 0.054, Color(0.05, 0.04, 0.03))
	rec_lbl.outline_size = 4
	rec_lbl.outline_modulate = Color(0.05, 0.04, 0.03)
	recipe_card.add_child(rec_lbl)
	recipe_card.add_child(Build.interact_area(Vector3(1.62, 0.78, 0.55), Vector3(0, 0, -0.25), "Read chai recipe card",
		func(p): p.say(RECIPE_TEXT, 8.0), "RecipeReadArea"))
	store.add_child(recipe_card)

	# --- 9. Pantry shelves & 7 distinct, clearly labelled ingredient jars/tins ---
	var shelves := StaticBody3D.new()
	shelves.name = "PantryShelves"
	store.add_child(shelves)
	# 2-tier wooden pantry unit along back-south wall (x = -2.76, z = +0.20 .. +3.45)
	shelves.add_child(Build.box(Vector3(0.50, 0.06, 3.28), wood_mid, Vector3(-2.76, 0.93, 1.82), Vector3.ZERO, "ShelfLower"))
	shelves.add_child(Build.box(Vector3(0.46, 0.05, 3.28), wood_mid, Vector3(-2.78, 1.49, 1.82), Vector3.ZERO, "ShelfUpper"))
	shelves.add_child(Build.box(Vector3(0.46, 0.05, 3.28), wood_dark, Vector3(-2.78, 2.08, 1.82), Vector3.ZERO, "ShelfTop"))
	# Side uprights at outer edges + recessed back center spine (front stays 100% unobstructed!)
	for uz in [0.22, 3.42]:
		shelves.add_child(Build.box(Vector3(0.48, 2.10, 0.07), wood_dark, Vector3(-2.77, 1.05, uz), Vector3.ZERO, "ShelfPost"))
	shelves.add_child(Build.box(Vector3(0.08, 2.10, 0.08), wood_dark, Vector3(-2.98, 1.05, 1.82), Vector3.ZERO, "ShelfBackSpine"))
	shelves.add_child(b._box_shape(Vector3(0.52, 0.96, 3.30), Transform3D(Basis(), Vector3(-2.76, 0.48, 1.82))))

	# Build the 7 distinct ingredients (>= 0.68 m spacing on each shelf: zero raycast mis-hits!)
	ingredient_nodes.clear()
	_add_ingredient(b, "water", "WATER", "Water Jug", Vector3(-2.74, 0.96, 0.72), "jug",
		ToonMat.make(Color(0.74, 0.80, 0.86), 0.01, 0.30), ToonMat.make(Color(0.28, 0.56, 0.76), 0.01))
	_add_ingredient(b, "tea", "ASSAM TEA", "Assam Tea Tin", Vector3(-2.74, 0.96, 1.75), "tin_rect",
		ToonMat.make(Color(0.76, 0.18, 0.16), 0.012), brass)
	_add_ingredient(b, "milk", "MILK", "Milk Can", Vector3(-2.74, 0.96, 2.68), "milk_can",
		steel_bright, ToonMat.make(Color(0.22, 0.46, 0.78), 0.01))
	# Upper eye-level shelf: Sugar & Salt look-alike pair, Ginger & Chilli look-alike pair
	_add_ingredient(b, "sugar", "SUGAR", "Sugar Jar", Vector3(-2.74, 1.52, 0.70), "jar",
		ToonMat.make(Color(0.95, 0.94, 0.90), 0.008), wood_light)
	_add_ingredient(b, "salt", "SALT", "Salt Jar", Vector3(-2.74, 1.52, 1.38), "jar",
		ToonMat.make(Color(0.92, 0.92, 0.90), 0.008), ToonMat.make(Color(0.56, 0.58, 0.62), 0.01))
	_add_ingredient(b, "ginger", "GINGER", "Ginger Tin", Vector3(-2.74, 1.52, 2.22), "spice",
		ToonMat.make(Color(0.84, 0.62, 0.24), 0.01), brass)
	_add_ingredient(b, "chilli", "CHILLI", "Chilli Tin", Vector3(-2.74, 1.52, 2.90), "spice",
		ToonMat.make(Color(0.78, 0.32, 0.20), 0.01), ToonMat.make(Color(0.58, 0.14, 0.12), 0.01))

	# --- 10. Back-north stockroom pallet & upgraded heavy Battery Crate ---
	var pallet := StaticBody3D.new()
	pallet.name = "StockPallet"
	pallet.position = Vector3(-1.90, 0.0, sh_z)
	for rz_off in [-0.40, 0.0, 0.40]:
		pallet.add_child(Build.box(Vector3(1.12, 0.08, 0.10), wood_dark, Vector3(0, 0.04, rz_off), Vector3.ZERO, "Runner"))
	for px_off in [-0.46, -0.23, 0.0, 0.23, 0.46]:
		pallet.add_child(Build.box(Vector3(0.18, 0.04, 1.00), wood_mid, Vector3(px_off, 0.10, 0), Vector3.ZERO, "DeckBoard"))
	pallet.add_child(b._box_shape(Vector3(1.14, 0.12, 1.02), Transform3D(Basis(), Vector3(0, 0.06, 0))))
	store.add_child(pallet)

	# Heavy Battery Crate (`BatteryBox`, Carryable) aligned directly with shutter doorway
	box = Carryable.new()
	box.name = "BatteryBox"
	box.item_name = "box of torch batteries"
	box.kind = "batteries"
	box.two_handed = true
	box.mass = 26.0
	var crate_sz := Vector3(0.58, 0.46, 0.88) # broad 0.88 m face points +X straight out the doorway!
	var crate_wood := ToonMat.make(Color(0.68, 0.49, 0.26), 0.012)
	var hazard_y := ToonMat.make(Color(0.96, 0.78, 0.18), 0.008)
	var rope_m := ToonMat.make(Color(0.78, 0.68, 0.46), 0.01)
	box.add_child(Build.box(crate_sz, crate_wood, Vector3(0, 0.23, 0), Vector3.ZERO, "CrateBody"))
	# Timber reinforcement battens & yellow hazard band
	box.add_child(Build.box(Vector3(crate_sz.x + 0.03, 0.08, crate_sz.z + 0.03), hazard_y, Vector3(0, 0.09, 0), Vector3.ZERO, "HazardBand"))
	_crate_lid = Build.box(Vector3(crate_sz.x + 0.02, 0.05, crate_sz.z + 0.02), wood_dark, Vector3(0, 0.435, 0), Vector3.ZERO, "CrateLid")
	box.add_child(_crate_lid)
	# Bright yellow/black D-cell torch batteries revealed inside when unpacked on BatteryBench
	_crate_cells = Node3D.new()
	_crate_cells.name = "BatteryCells"
	var cell_dark := ToonMat.make(Color(0.14, 0.16, 0.18), 0.008)
	var cell_glow := ToonMat.make(Color(0.98, 0.80, 0.14), 0.008, 0.35, Color(0.55, 0.42, 0.06))
	for ci_x in [-0.14, 0.14]:
		for ci_z in [-0.26, 0.0, 0.26]:
			_crate_cells.add_child(Build.cyl(0.062, 0.22, cell_dark, Vector3(ci_x, 0.42, ci_z), Vector3.ZERO, 10, "CellBody"))
			_crate_cells.add_child(Build.cyl(0.064, 0.085, cell_glow, Vector3(ci_x, 0.47, ci_z), Vector3.ZERO, 10, "CellTop"))
			_crate_cells.add_child(Build.cyl(0.022, 0.025, brass, Vector3(ci_x, 0.54, ci_z), Vector3.ZERO, 8, "CellNub"))
	_crate_cells.visible = false
	box.add_child(_crate_cells)
	# Dark iron corner brackets
	for bx_s in [-1.0, 1.0]:
		for bz_s in [-1.0, 1.0]:
			box.add_child(Build.box(Vector3(0.08, 0.47, 0.08), iron, Vector3(bx_s * (crate_sz.x * 0.5 - 0.02), 0.235, bz_s * (crate_sz.z * 0.5 - 0.02)), Vector3.ZERO, "Corner"))
	# Rope side grips on -Z and +Z ends
	for bz_s in [-1.0, 1.0]:
		box.add_child(Build.box(Vector3(0.24, 0.045, 0.055), rope_m, Vector3(0, 0.28, bz_s * (crate_sz.z * 0.5 + 0.025)), Vector3.ZERO, "RopeGrip"))
	# Crisp "TORCH BATTERIES" labels on BOTH +X (facing doorway) and -X faces
	var lbl_f := Build.label3d("TORCH\nBATTERIES", Vector3(crate_sz.x * 0.5 + 0.022, 0.26, 0), Vector3(0, 90, 0), 0.115, Color(0.14, 0.10, 0.05))
	lbl_f.outline_size = 10
	lbl_f.outline_modulate = Color(0.98, 0.92, 0.72)
	box.add_child(lbl_f)
	var lbl_b := Build.label3d("TORCH\nBATTERIES", Vector3(-crate_sz.x * 0.5 - 0.022, 0.26, 0), Vector3(0, -90, 0), 0.115, Color(0.14, 0.10, 0.05))
	lbl_b.outline_size = 10
	lbl_b.outline_modulate = Color(0.98, 0.92, 0.72)
	box.add_child(lbl_b)
	var bcs := CollisionShape3D.new()
	var bsh := BoxShape3D.new()
	bsh.size = crate_sz
	bcs.shape = bsh
	bcs.position = Vector3(0, 0.23, 0)
	box.add_child(bcs)
	b.world.add_child(box)
	_box_at = at + Vector3(-1.90, 0.13, sh_z)
	box.position = _box_at

	# --- 11. Outside wooden loading bench (`BatteryBench`) on promenade north-front ---
	var bench_wx := front_x + 2.95
	var bench_wz := STORE_Z - 4.05
	var bench_wy: float = b._h(bench_wx, bench_wz) + 0.14
	battery_bench = StaticBody3D.new()
	battery_bench.name = "BatteryBench"
	battery_bench.position = Vector3(bench_wx, bench_wy, bench_wz)
	battery_bench.add_child(Build.box(Vector3(0.92, 0.08, 1.42), wood_mid, Vector3(0, 0.74, 0), Vector3.ZERO, "BenchTop"))
	battery_bench.add_child(Build.box(Vector3(0.05, 0.16, 1.32), wood_dark, Vector3(0.43, 0.63, 0), Vector3.ZERO, "BenchApron"))
	battery_bench.add_child(Build.box(Vector3(0.84, 0.05, 1.32), wood_dark, Vector3(0, 0.22, 0), Vector3.ZERO, "BenchShelf"))
	for lx in [-0.38, 0.38]:
		for lz in [-0.62, 0.62]:
			battery_bench.add_child(Build.box(Vector3(0.09, 0.74, 0.09), wood_dark, Vector3(lx, 0.37, lz), Vector3.ZERO, "Leg"))
	# Stencilled plate "LOAD / UNPACK" on top & front apron
	battery_bench.add_child(Build.box(Vector3(0.54, 0.012, 0.92), ToonMat.make(Color(0.24, 0.26, 0.28)), Vector3(0, 0.785, 0), Vector3.ZERO, "StencilPlate"))
	battery_bench.add_child(Build.label3d("LOAD / UNPACK", Vector3(0, 0.798, 0), Vector3(-90, 90, 0), 0.095, Color(0.96, 0.86, 0.42)))
	battery_bench.add_child(Build.label3d("LOAD / UNPACK", Vector3(0.468, 0.63, 0), Vector3(0, 90, 0), 0.075, Color(0.96, 0.86, 0.42)))
	battery_bench.add_child(b._box_shape(Vector3(0.94, 0.78, 1.44), Transform3D(Basis(), Vector3(0, 0.39, 0))))
	battery_bench.set_meta("prompt", "Loading bench — bring the battery crate here")
	battery_bench.set_meta("prompt_fn", func(_p) -> String:
		var st := get_tree().get_first_node_in_group("story") as Story
		if st != null and st.flags.has("batteries_got"):
			return "Unpacked torch battery crate"
		if box != null and is_instance_valid(box) and not inside(box) and box.global_position.distance_to(battery_bench.global_position) <= 3.5:
			return "Unpack torch batteries on the bench"
		return "Loading bench — bring the battery crate here")
	battery_bench.set_meta("callback", func(p): _on_bench_interact(p))
	battery_bench.set_meta("held_prompt_fn", func(_p, item: Carryable) -> String:
		var st := get_tree().get_first_node_in_group("story") as Story
		if item == box and (st == null or not st.flags.has("batteries_got")):
			return "Unpack torch batteries on the bench"
		return "")
	battery_bench.set_meta("held_action", func(p, item: Carryable, _dt: float, first: bool):
		if first and item == box:
			_on_bench_interact(p))
	b.world.add_child(battery_bench)
	_bench_drop_at = battery_bench.position + Vector3(0, 0.79, 0)

	# --- 12. Lived-in coastal props (strictly along walls / corners, never blocking paths!) ---
	var props := StaticBody3D.new()
	props.name = "StoreProps"
	store.add_child(props)
	# North interior wall: hollow coiled rope loop hanging on wooden peg, stacked crates, hanging spare torch, broom
	props.add_child(Build.cyl(0.025, 0.14, wood_dark, Vector3(-0.30, 1.54, -3.52), Vector3(90, 0, 0), 6, "RopePeg"))
	for ri in 10:
		var ra := float(ri) * TAU / 10.0
		var rx_c := -0.30 + cos(ra) * 0.17
		var ry_c := 1.38 + sin(ra) * 0.19
		props.add_child(Build.box(Vector3(0.115, 0.048, 0.065), rope_m, Vector3(rx_c, ry_c, -3.49), Vector3(0, 0, rad_to_deg(ra) + 90.0), "RopeSeg%d" % ri))
	# Hanging spare torch on north wall hook
	props.add_child(Build.cyl(0.032, 0.24, ToonMat.make(Color(0.22, 0.24, 0.28)), Vector3(0.45, 1.46, -3.52), Vector3(0, 0, 8), 8, "SpareTorchBody"))
	props.add_child(Build.cyl(0.048, 0.06, brass, Vector3(0.47, 1.34, -3.52), Vector3(0, 0, 8), 8, "SpareTorchHead"))
	# Stacked green & red provision crates neatly tight against north wall
	var cr_g := ToonMat.make(Color(0.26, 0.48, 0.30), 0.012)
	var cr_r := ToonMat.make(Color(0.72, 0.26, 0.22), 0.012)
	props.add_child(Build.box(Vector3(0.58, 0.38, 0.46), cr_g, Vector3(1.10, 0.19, -3.32), Vector3(0, 4, 0), "ProvCrate1"))
	props.add_child(Build.box(Vector3(0.54, 0.36, 0.44), cr_r, Vector3(1.12, 0.56, -3.30), Vector3(0, -6, 0), "ProvCrate2"))
	props.add_child(Build.box(Vector3(0.56, 0.38, 0.46), wood_mid, Vector3(1.80, 0.19, -3.32), Vector3(0, -3, 0), "ProvCrate3"))
	props.add_child(b._box_shape(Vector3(1.30, 0.76, 0.50), Transform3D(Basis(), Vector3(1.45, 0.38, -3.32))))
	# Wooden broom leaning in back-north corner
	props.add_child(Build.cyl(0.018, 1.25, wood_light, Vector3(-2.88, 0.64, -3.36), Vector3(-12, 0, 10), 6, "BroomStick"))
	props.add_child(Build.box(Vector3(0.28, 0.14, 0.09), ToonMat.make(Color(0.76, 0.64, 0.36)), Vector3(-2.76, 0.08, -3.22), Vector3(0, 20, 0), "BroomHead"))
	# Exterior beside south porch corner: two stacked plastic soda crates + faded stool near window
	var ramp_y := func(xl: float) -> float:
		var t_r := clampf((xl - p_in.x) / maxf(p_out.x - p_in.x, 0.01), 0.0, 1.0)
		return lerpf(p_in.y, p_out.y, t_r)
	var crate_y: float = ramp_y.call(hx + 0.55)
	var stool_y: float = ramp_y.call(hx + 1.15)
	var soda_b := ToonMat.make(Color(0.22, 0.48, 0.76), 0.012)
	var soda_r := ToonMat.make(Color(0.80, 0.26, 0.22), 0.012)
	props.add_child(Build.box(Vector3(0.46, 0.34, 0.46), soda_b, Vector3(hx + 0.55, crate_y + 0.17, 3.35), Vector3(0, 8, 0), "SodaCrate1"))
	props.add_child(Build.box(Vector3(0.46, 0.34, 0.46), soda_r, Vector3(hx + 0.53, crate_y + 0.51, 3.33), Vector3(0, -5, 0), "SodaCrate2"))
	props.add_child(b._box_shape(Vector3(0.50, 0.70, 0.50), Transform3D(Basis(), Vector3(hx + 0.55, crate_y + 0.35, 3.35))))
	# Faded wooden stool beside south end of serving window (well clear of window center z=+2.10)
	props.add_child(Build.cyl(0.19, 0.055, wood_mid, Vector3(hx + 1.15, stool_y + 0.48, 3.05), Vector3.ZERO, 10, "PorchStoolTop"))
	for sl in 4:
		var sa := float(sl) * PI * 0.5 + PI * 0.25
		props.add_child(Build.cyl(0.024, 0.48, wood_dark, Vector3(hx + 1.15 + cos(sa) * 0.12, stool_y + 0.24, 3.05 + sin(sa) * 0.12), Vector3.ZERO, 6, "StoolLeg%d" % sl))
	props.add_child(b._cyl_shape(Vector3(hx + 1.15, stool_y + 0.25, 3.05), 0.22, 0.52))

	# --- 13. Bounds & POIs ---
	inside_box = AABB(at + Vector3(-hx + 0.15, -0.5, -hz + 0.15), Vector3(STORE.x - 0.30, 4.0, STORE.z - 0.30))
	var door_wx := front_x + 1.6
	var door_wz := STORE_Z + sh_z
	var win_out_wx := front_x + 1.35
	var win_out_wz := STORE_Z + win_z
	# Seaward open promenade dead-center in the barred serving window's sightline while running & sulking
	var run_wz := STORE_Z + 3.0
	var run_wx := Bessi.shore_x(run_wz) - 45.6
	b.poi["store"] = at
	_poi_door = Vector3(door_wx, b._h(door_wx, door_wz) + 0.14, door_wz)
	_poi_win_out = Vector3(win_out_wx, b._h(win_out_wx, win_out_wz) + 0.14, win_out_wz)
	_poi_runaway = Vector3(run_wx, b._h(run_wx, run_wz) + 0.14, run_wz)
	b.poi["store_door"] = _poi_door
	b.poi["store_handle"] = at + handle.position
	b.poi["battery_box"] = _box_at
	b.poi["store_window_in"] = at + Vector3(1.15, 0.0, win_z)
	b.poi["store_window_out"] = _poi_win_out
	b.poi["store_stove"] = at + tea_stove.position
	b.poi["store_pot"] = at + tea_pot.position
	b.poi["store_sink"] = at + tea_sink.position
	b.poi["store_bench"] = battery_bench.position
	b.poi["store_recipe"] = at + recipe_card.position
	b.poi["store_iou"] = at + iou_note.position
	b.poi["store_runaway"] = _poi_runaway


func _add_ingredient(b, id: String, label_txt: String, nice_name: String, pos: Vector3, shape_kind: String, body_mat: Material, accent_mat: Material) -> void:
	var n := StaticBody3D.new()
	n.name = "Ingredient_" + id
	n.position = pos
	n.set_meta("ingredient_id", id)
	var info: Dictionary = INGREDIENT_INFO.get(id, {"prompt": nice_name})
	n.set_meta("prompt", String(info.get("prompt", nice_name)))
	n.set_meta("callback", func(p): add_ingredient(id, p))
	var sticker_mat := ToonMat.make(Color(0.98, 0.96, 0.88), 0.004)
	var lbl_x := 0.125
	var lbl_y := 0.16
	var lbl_sz := 0.048
	match shape_kind:
		"jug":
			# Tall stainless water jug with handle (-Z), lid & side pouring spout (+Z)
			n.add_child(Build.cyl(0.115, 0.34, body_mat, Vector3(0, 0.17, 0), Vector3.ZERO, 12, "Body"))
			n.add_child(Build.cyl(0.118, 0.045, accent_mat, Vector3(0, 0.33, 0), Vector3.ZERO, 12, "Lid"))
			n.add_child(Build.box(Vector3(0.03, 0.18, 0.045), accent_mat, Vector3(0, 0.21, -0.14), Vector3.ZERO, "Handle"))
			n.add_child(Build.box(Vector3(0.04, 0.055, 0.06), body_mat, Vector3(0, 0.30, 0.125), Vector3(24, 0, 0), "Spout"))
			n.add_child(Build.box(Vector3(0.01, 0.11, 0.22), sticker_mat, Vector3(0.118, 0.17, 0), Vector3.ZERO, "Sticker"))
			lbl_x = 0.128
			lbl_y = 0.17
			lbl_sz = 0.046
		"tin_rect":
			# Red rectangular Assam Tea tin with gold trim
			n.add_child(Build.box(Vector3(0.20, 0.30, 0.28), body_mat, Vector3(0, 0.15, 0), Vector3.ZERO, "Body"))
			n.add_child(Build.box(Vector3(0.21, 0.04, 0.29), accent_mat, Vector3(0, 0.31, 0), Vector3.ZERO, "Lid"))
			n.add_child(Build.box(Vector3(0.01, 0.13, 0.25), sticker_mat, Vector3(0.104, 0.15, 0), Vector3.ZERO, "Sticker"))
			lbl_x = 0.114
			lbl_y = 0.15
			lbl_sz = 0.040
		"milk_can":
			# Steel milk churn with blue stripe & tapered neck
			n.add_child(Build.cyl(0.12, 0.26, body_mat, Vector3(0, 0.13, 0), Vector3.ZERO, 12, "Body"))
			n.add_child(Build.cyl(0.123, 0.055, accent_mat, Vector3(0, 0.06, 0), Vector3.ZERO, 12, "BlueBand"))
			n.add_child(Build.cyl(0.085, 0.09, body_mat, Vector3(0, 0.30, 0), Vector3.ZERO, 12, "Neck"))
			n.add_child(Build.cyl(0.095, 0.03, accent_mat, Vector3(0, 0.355, 0), Vector3.ZERO, 12, "Cap"))
			n.add_child(Build.box(Vector3(0.01, 0.10, 0.20), sticker_mat, Vector3(0.122, 0.16, 0), Vector3.ZERO, "Sticker"))
			lbl_x = 0.132
			lbl_y = 0.16
			lbl_sz = 0.050
		"jar":
			# White ceramic jar (Sugar / Salt look-alikes with distinct cap tint)
			n.add_child(Build.cyl(0.105, 0.24, body_mat, Vector3(0, 0.12, 0), Vector3.ZERO, 12, "Body"))
			n.add_child(Build.cyl(0.095, 0.05, accent_mat, Vector3(0, 0.26, 0), Vector3.ZERO, 12, "Lid"))
			n.add_child(Build.sphere(0.025, accent_mat, Vector3(0, 0.295, 0), Vector3.ONE, "Knob"))
			n.add_child(Build.box(Vector3(0.01, 0.10, 0.21), sticker_mat, Vector3(0.108, 0.12, 0), Vector3.ZERO, "Sticker"))
			lbl_x = 0.118
			lbl_y = 0.12
			lbl_sz = 0.046
		"spice":
			# Cylindrical spice tin (Ginger / Chilli look-alikes)
			n.add_child(Build.cyl(0.095, 0.22, body_mat, Vector3(0, 0.11, 0), Vector3.ZERO, 12, "Body"))
			n.add_child(Build.cyl(0.100, 0.04, accent_mat, Vector3(0, 0.23, 0), Vector3.ZERO, 12, "Lid"))
			n.add_child(Build.box(Vector3(0.01, 0.10, 0.21), sticker_mat, Vector3(0.099, 0.11, 0), Vector3.ZERO, "Sticker"))
			lbl_x = 0.109
			lbl_y = 0.11
			lbl_sz = 0.044
	var lbl := Build.label3d(label_txt, Vector3(lbl_x, lbl_y, 0), Vector3(0, 90, 0), lbl_sz, Color(0.05, 0.04, 0.03))
	lbl.outline_size = 4
	lbl.outline_modulate = Color(0.05, 0.04, 0.03)
	n.add_child(lbl)
	n.add_child(b._box_shape(Vector3(0.32, 0.36, 0.34), Transform3D(Basis(), Vector3(0.02, 0.18, 0))))
	store.add_child(n)
	ingredient_nodes[id] = n


func inside(p: Node3D) -> bool:
	return inside_box.has_point(p.global_position + Vector3.UP * 0.5)


# --- N2, the boat (Puzzle #11: "The upturned boat") -----------------------------------

## Real terrain-hugging pose for the upturned boat at `slide_m` m seaward of
## `_boat_base`, with optional `pry_deg` extra tilt lifting the landward (-X) rim.
## Keeps the seaward (+X) gunwale anchored in the sand at rest and eases the full
## hull smoothly onto the real sloping sand as it slides seaward (zero floating).
func boat_pose_at(slide_m: float, pry_deg: float = 0.0) -> Dictionary:
	var bx := _boat_base.x + slide_m
	var bz := _boat_base.z
	var h_c := Landscape.ground(bx, bz)
	var h_w := Landscape.ground(bx - 1.0, bz)
	var h_e := Landscape.ground(bx + 1.0, bz)
	var h_n := Landscape.ground(bx, bz - 2.4)
	var h_s := Landscape.ground(bx, bz + 2.4)
	var slope_rz := atan2(h_e - h_w, 2.0)
	var pitch_rx := atan2(h_n - h_s, 4.8)
	var frac := clampf(slide_m / BOAT_SLIDE, 0.0, 1.0)
	var rest_rz := deg_to_rad(BOAT_REST_TILT_DEG - pry_deg)
	var rz := lerpf(rest_rz, slope_rz, frac)
	var y_flat := minf(h_c, minf((h_w + h_e) * 0.5, (h_n + h_s) * 0.5)) - 0.05
	var y := y_flat + 1.05 * (sin(slope_rz) - sin(rz))
	return {
		"pos": Vector3(bx, y, bz),
		"rot_z": rz,
		"rot_x": pitch_rx,
		"slope_z": slope_rz,
	}


func apply_boat_pose(slide_m: float, pry_deg: float = 0.0) -> void:
	_boat_slide_m = slide_m
	_boat_pry_deg = pry_deg
	var pose := boat_pose_at(slide_m, pry_deg)
	boat.position = pose["pos"]
	boat_body.rotation = Vector3(float(pose["rot_x"]), 0.0, float(pose["rot_z"]))
	_update_tucked_rollers_for_slide(slide_m)


func _update_tucked_rollers_for_slide(slide_m: float) -> void:
	if slide_m <= 0.001:
		return
	var shift_x := slide_m * 0.425
	for si in 3:
		if si < boat_rollers_tucked.size() and boat_rollers_tucked[si] and si < _slot_roller.size():
			var item: Carryable = _slot_roller[si] as Carryable
			if item != null and is_instance_valid(item) and item.freeze:
				var base_sp: Vector3 = roller_slot_pos[si]
				var rx := base_sp.x + shift_x
				var rz := base_sp.z
				var ry := Landscape.ground(rx, rz) + 0.14
				var slope_rz := atan2(Landscape.ground(rx + 0.9, rz) - Landscape.ground(rx - 0.9, rz), 1.8)
				item.global_transform = Transform3D(Basis(Vector3.BACK, slope_rz), Vector3(rx, ry, rz))
				item.reset_physics_interpolation()


func _boat(b) -> void:
	var shore := Bessi.shore_x(BOAT_Z)
	_boat_base = Vector3(shore - 12.0, 0.0, BOAT_Z)
	_boat_base.y = b._h(_boat_base.x, _boat_base.z)

	# 40 L blue fuel drum on the sand, positioned so it clearly peeks out under the
	# raised landward (-X) rim of Boat "12" from player eye height
	drum = FuelDrum.create_drum()
	drum.name = "BoatDrum"
	b.world.add_child(drum)
	var drum_x := _boat_base.x - 0.40
	var drum_z := _boat_base.z + 0.15
	_drum_at = Vector3(drum_x, b._h(drum_x, drum_z) + 0.02, drum_z)
	drum.position = _drum_at
	drum.freeze = true

	boat = Workable.new()
	boat.name = "UpturnedBoat"
	boat.kind = "work"
	boat.label = "boat"
	boat.verb = "push"
	boat.need_hands = 3
	boat.work_s = 99999.0        # driven by 3 wave-timed heaves in attempt_heave(), never auto-finished
	boat.set_meta("tag_name", "the upturned boat")
	# players push from the landward side, towards the sea; Naresh at first
	# goes round the other side and pushes back
	boat.stand = Vector3(-2.4, 0, 0)
	boat.stand_fn = func(who) -> Vector3:
		if who is Naresh:
			return boat.global_transform * Vector3(2.9 if naresh_wrong else -2.5, 0, 1.2 if naresh_wrong else 1.9)
		return boat.global_transform * Vector3(-2.4, 0, 0.0)
	boat.helps = func(who) -> bool:
		return not (who is Naresh and naresh_wrong)

	boat_body = Node3D.new()
	boat_body.name = "Hull"
	boat.add_child(boat_body)
	_build_upturned_hull(boat_body)

	# Upright box collider around the tilted hull: blocks grabbing the drum early
	# and keeps Naresh from getting wedged on the seaward side
	boat.add_child(b._box_shape(Vector3(2.3, 1.35, 6.0), Transform3D(Basis(), Vector3(0, 0.65, 0))))
	b.world.add_child(boat)
	apply_boat_pose(0.0, 0.0)

	# Override Workable default metas AFTER add_child so Stage 1 prep gate, braced
	# push stance toggle, roller tucking on the hull rim, and wave-timed 3-heave
	# gameplay work seamlessly for solo & co-op.
	boat.set_meta("prompt_fn", func(p) -> String: return _boat_prompt(p))
	boat.set_meta("blocked_fn", func() -> String:
		return "The boat is in the surf" if boat.is_done else "")
	boat.set_meta("callback", func(p): _on_boat_press(p))
	boat.set_meta("hold_fn", func(p, dt: float): _on_boat_hold(p, dt))
	boat.set_meta("held_prompt_fn", func(_p, item: Carryable) -> String:
		if item == null or item.kind != "boat_roller" or boat_rollers_placed >= 3 or boat.is_done:
			return ""
		if not is_boat_pried() and not Plant.on("b11_tuck_unpried"):
			return "Tuck palm roller (pry hull rim up first!)"
		return "Tuck palm roller log under the hull")
	boat.set_meta("held_action", func(p, item: Carryable, _dt: float, first: bool):
		if first and item != null and item.kind == "boat_roller":
			var si := _nearest_empty_roller_slot(p.global_position)
			if si >= 0:
				tuck_roller(si, p, item))

	# Coastal haul-out props (strictly inside z = 574.0..591.5, x = 1894.0..1916.0)
	var prop_root := Node3D.new()
	prop_root.name = "BoatHaulOutProps"
	b.world.add_child(prop_root)
	_build_boat_props(b, prop_root)
	_build_boat_surge_foam(b, prop_root)
	_build_boat_layby(b, prop_root)

	b.poi["boat"] = _boat_base
	b.poi["boat_push"] = _boat_base + Vector3(-2.6, 0, 0)
	b.poi["drum"] = _drum_at
	b.poi["boat_rope"] = bow_rope.position
	b.poi["boat_sand"] = sand_berm.position
	b.poi["boat_pry"] = pry_pivot.position + Vector3(-1.45, 0, 0)
	b.poi["boat_wedge"] = pry_wedge.position


## Shaped upturned wooden fishing boat "12" matching #8's coastal boat craft:
## hollow interior with dark wooden ribs/thwarts, weathered blue hull planks,
## pale cream gunwale stripe, dark timber keel & rub-rails, tapered bow/stern,
## bow iron mooring ring, crisp painted "12" bow numbers, and draped stern net.
func _build_upturned_hull(root: Node3D) -> void:
	var hull_m := ToonMat.make(Color(0.24, 0.44, 0.68), 0.018)
	var hull_low := ToonMat.make(Color(0.20, 0.37, 0.58), 0.018)
	var trim_m := ToonMat.make(Color(0.90, 0.88, 0.81), 0.015)
	var keel_m := ToonMat.make(Color(0.28, 0.19, 0.13), 0.014)
	var rib_m := ToonMat.make(Color(0.36, 0.25, 0.16), 0.012)
	var iron_m := ToonMat.make(Color(0.22, 0.23, 0.25), 0.01, 0.45)
	var net_m := ToonMat.make(Color(0.18, 0.33, 0.25), 0.014)
	var net_dark := ToonMat.make(Color(0.13, 0.25, 0.19), 0.012)
	var cork_m := ToonMat.make(Color(0.84, 0.44, 0.22), 0.008)

	# Midship hollow side walls (z = -1.65..+1.75) + cream gunwale trim along bottom rim
	for sx in [-1.0, 1.0]:
		root.add_child(Build.box(Vector3(0.14, 0.54, 3.45), hull_m, Vector3(sx * 0.99, 0.28, 0.05), Vector3.ZERO, "HullSide"))
		root.add_child(Build.box(Vector3(0.20, 0.14, 3.55), trim_m, Vector3(sx * 1.01, 0.05, 0.05), Vector3.ZERO, "Gunwale"))
		# Sloped upper bilge plank curving inward toward the upturned bottom
		root.add_child(Build.box(Vector3(0.42, 0.20, 3.48), hull_low, Vector3(sx * 0.78, 0.64, 0.05), Vector3(0, 0, sx * 28.0), "BilgeStrake"))
		# Longitudinal dark timber rub-rails along the upturned bottom
		root.add_child(Build.box(Vector3(0.08, 0.07, 4.10), keel_m, Vector3(sx * 0.56, 0.82, 0.0), Vector3.ZERO, "RubRail"))

	# Upturned bottom planks & crown
	root.add_child(Build.box(Vector3(1.36, 0.16, 3.55), hull_low, Vector3(0, 0.78, 0.05), Vector3.ZERO, "BottomPlanks"))
	root.add_child(Build.box(Vector3(0.88, 0.12, 3.65), hull_low, Vector3(0, 0.87, 0.02), Vector3.ZERO, "BottomCrown"))
	# Dark timber keel beam along the spine
	root.add_child(Build.box(Vector3(0.14, 0.14, 5.75), keel_m, Vector3(0, 0.93, -0.04), Vector3.ZERO, "Keel"))

	# Recessed dark wooden inner ribs & cross-thwarts peeking under the raised side
	# (kept clear of z = +0.15 where BoatDrum sits!)
	for rz in [-1.30, -0.60, 0.85, 1.50]:
		root.add_child(Build.box(Vector3(1.86, 0.07, 0.09), rib_m, Vector3(0, 0.68, rz), Vector3.ZERO, "InnerRibTop"))
		for sx in [-1.0, 1.0]:
			root.add_child(Build.box(Vector3(0.08, 0.52, 0.09), rib_m, Vector3(sx * 0.88, 0.36, rz), Vector3.ZERO, "InnerRibSide"))
	for tz in [-1.15, 1.20]:
		root.add_child(Build.box(Vector3(1.82, 0.07, 0.28), rib_m, Vector3(0, 0.24, tz), Vector3.ZERO, "InnerThwart"))

	# Tapered bow (-Z): angled side flanks, fore-bottom, pointed prow, dark stem post & mooring ring
	for sx in [-1.0, 1.0]:
		root.add_child(Build.box(Vector3(0.14, 0.54, 1.28), hull_m, Vector3(sx * 0.72, 0.28, -2.14), Vector3(0, sx * 21.0, 0), "BowSide"))
		root.add_child(Build.box(Vector3(0.19, 0.14, 1.32), trim_m, Vector3(sx * 0.74, 0.05, -2.14), Vector3(0, sx * 21.0, 0), "BowGunwale"))
	root.add_child(Build.box(Vector3(1.36, 0.22, 1.20), hull_low, Vector3(0, 0.72, -2.05), Vector3(-5.0, 0, 0), "BowBottom"))
	root.add_child(Build.box(Vector3(0.76, 0.68, 0.88), hull_m, Vector3(0, 0.36, -2.68), Vector3(-6.0, 0, 0), "Prow"))
	root.add_child(Build.box(Vector3(0.82, 0.14, 0.90), trim_m, Vector3(0, 0.06, -2.68), Vector3(-6.0, 0, 0), "ProwTrim"))
	root.add_child(Build.box(Vector3(0.16, 0.78, 0.22), keel_m, Vector3(0, 0.44, -3.02), Vector3(14.0, 0, 0), "StemPost"))
	# Iron bow mooring ring at local (0, 0.22, -3.12)
	var bow_ring := TorusMesh.new()
	bow_ring.inner_radius = 0.045
	bow_ring.outer_radius = 0.075
	bow_ring.rings = 10
	bow_ring.ring_segments = 6
	root.add_child(Build.node(bow_ring, iron_m, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.22, -3.14)), "BowMooringRing"))

	# Crisp painted "12" bow numbers on both flanks (proud of hull planks, readable from both sides)
	root.add_child(Build.label3d("12", Vector3(-0.83, 0.36, -2.16), Vector3(0, -111.0, 0), 0.36, Color(0.98, 0.96, 0.88)))
	root.add_child(Build.label3d("12", Vector3(0.83, 0.36, -2.16), Vector3(0, 111.0, 0), 0.36, Color(0.98, 0.96, 0.88)))

	# Tapered stern (+Z) & transom
	for sx in [-1.0, 1.0]:
		root.add_child(Build.box(Vector3(0.14, 0.54, 1.18), hull_m, Vector3(sx * 0.84, 0.28, 2.28), Vector3(0, -sx * 12.0, 0), "SternSide"))
		root.add_child(Build.box(Vector3(0.19, 0.14, 1.22), trim_m, Vector3(sx * 0.86, 0.05, 2.28), Vector3(0, -sx * 12.0, 0), "SternGunwale"))
	root.add_child(Build.box(Vector3(1.56, 0.22, 1.16), hull_low, Vector3(0, 0.74, 2.26), Vector3(4.0, 0, 0), "SternBottom"))
	root.add_child(Build.box(Vector3(1.56, 0.74, 0.16), hull_m, Vector3(0, 0.38, 2.86), Vector3(6.0, 0, 0), "Transom"))
	root.add_child(Build.box(Vector3(1.64, 0.14, 0.19), trim_m, Vector3(0, 0.06, 2.86), Vector3(6.0, 0, 0), "TransomTrim"))

	# Weathered dark-green fishing net draped organically across the stern corner (+Z/+X)
	root.add_child(Build.box(Vector3(1.05, 0.10, 1.25), net_m, Vector3(0.32, 0.88, 2.20), Vector3(6.0, 14.0, -10.0), "NetTop"))
	root.add_child(Build.box(Vector3(0.14, 0.68, 1.15), net_dark, Vector3(0.96, 0.42, 2.24), Vector3(4.0, -10.0, 8.0), "NetSideDrape"))
	root.add_child(Build.box(Vector3(0.92, 0.56, 0.14), net_dark, Vector3(0.36, 0.44, 2.95), Vector3(10.0, 0.0, 0.0), "NetSternDrape"))
	for fi in 4:
		var fz := 1.75 + float(fi) * 0.34
		root.add_child(Build.sphere(0.055, cork_m, Vector3(1.02, 0.14 + fmod(float(fi) * 0.07, 0.14), fz), Vector3(1.0, 0.8, 1.2), "NetFloat%d" % fi))


func _build_boat_props(b, root: Node3D) -> void:
	var iron_rust := ToonMat.make(Color(0.46, 0.26, 0.17), 0.015, 0.55)
	var iron_dark := ToonMat.make(Color(0.24, 0.22, 0.21), 0.012, 0.50)
	var hemp_m := ToonMat.make(Color(0.69, 0.57, 0.37), 0.01)
	var wet_sand := ToonMat.make(Color(0.55, 0.49, 0.38), 0.008)
	var wet_sand_b := ToonMat.make(Color(0.51, 0.45, 0.35), 0.008)
	var drift_m := ToonMat.make(Color(0.56, 0.46, 0.34), 0.014)
	var wood_dark := ToonMat.make(Color(0.36, 0.24, 0.15), 0.014)
	var wood_mid := ToonMat.make(Color(0.54, 0.38, 0.24), 0.014)
	var rock_m := ToonMat.make(Color(0.48, 0.47, 0.44), 0.02)
	var red_band := ToonMat.make(Color(0.80, 0.22, 0.18), 0.01)
	var shell_m := ToonMat.make(Color(0.90, 0.86, 0.78), 0.008)
	var galv_m := ToonMat.make(Color(0.58, 0.61, 0.63), 0.012, 0.42)

	# --- 1. Beach mooring post & bow rope (taut initially, coiled loose hidden for Job 2) ---
	var mp := Vector3(_boat_base.x - 0.4, 0.0, _boat_base.z - 4.6)
	mp.y = b._h(mp.x, mp.z)
	mooring_post = StaticBody3D.new()
	mooring_post.name = "BoatMooringPost"
	mooring_post.position = mp
	mooring_post.set_meta("tag_name", "the beach mooring post")
	mooring_post.add_child(Build.cyl(0.095, 1.35, iron_rust, Vector3(0, 0.25, 0), Vector3(0, 0, -4.0), 10, "PostShaft"))
	mooring_post.add_child(Build.cyl(0.115, 0.08, iron_dark, Vector3(0, 0.90, 0), Vector3(0, 0, -4.0), 10, "PostCap"))
	mooring_post.add_child(Build.dome(0.24, rock_m, Vector3(0, -0.09, 0), Vector3(1.12, 0.65, 1.12), "PostCollar"))
	var post_ring := TorusMesh.new()
	post_ring.inner_radius = 0.045
	post_ring.outer_radius = 0.072
	post_ring.rings = 10
	post_ring.ring_segments = 6
	mooring_post.add_child(Build.node(post_ring, iron_dark, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.02, 0.56, 0.08)), "EyeRing"))
	mooring_post.add_child(b._cyl_shape(Vector3(0, 0.46, 0), 0.14, 1.0))
	root.add_child(mooring_post)

	bow_rope = StaticBody3D.new()
	bow_rope.name = "BoatBowRope"
	bow_rope.position = mp
	bow_rope.set_meta("tag_name", "the bow mooring rope")
	root.add_child(bow_rope)

	# Taut rope directly linking mooring post eye-ring to boat bow mooring ring
	bow_rope_taut = Node3D.new()
	bow_rope_taut.name = "BowRopeTaut"
	bow_rope.add_child(bow_rope_taut)
	var knot_tor := TorusMesh.new()
	knot_tor.inner_radius = 0.085
	knot_tor.outer_radius = 0.135
	knot_tor.rings = 12
	knot_tor.ring_segments = 6
	bow_rope_taut.add_child(Build.node(knot_tor, hemp_m, Transform3D(Basis(), Vector3(0, 0.56, 0)), "PostKnot0"))
	bow_rope_taut.add_child(Build.node(knot_tor, hemp_m, Transform3D(Basis(), Vector3(0, 0.62, 0)), "PostKnot1"))
	var post_anchor := mp + Vector3(0.02, 0.56, 0.09)
	var bow_ring_world := boat.transform * (boat_body.transform * Vector3(0.0, 0.22, -3.14))
	var r_vec := bow_ring_world - post_anchor
	var r_len := maxf(0.2, r_vec.length())
	var r_mid := (post_anchor + bow_ring_world) * 0.5 - mp
	var r_dir := r_vec.normalized()
	var r_right := Vector3.UP.cross(r_dir).normalized()
	if r_right.length() < 0.01:
		r_right = Vector3.RIGHT
	var r_fwd := r_dir.cross(r_right).normalized()
	var r_basis := Basis(r_right, r_dir, r_fwd).orthonormalized()
	var rope_mi := Build.cyl(0.028, r_len, hemp_m, Vector3.ZERO, Vector3.ZERO, 8, "TautLine")
	rope_mi.transform = Transform3D(r_basis, r_mid)
	bow_rope_taut.add_child(rope_mi)

	# Coiled loose rope on sand beside post (hidden initially; Job 2 swaps taut -> loose)
	bow_rope_loose = Node3D.new()
	bow_rope_loose.name = "BowRopeLoose"
	bow_rope_loose.visible = false
	bow_rope.add_child(bow_rope_loose)
	for ri in 3:
		var lt := TorusMesh.new()
		lt.inner_radius = 0.16 + float(ri) * 0.04
		lt.outer_radius = 0.21 + float(ri) * 0.04
		lt.rings = 14
		lt.ring_segments = 6
		bow_rope_loose.add_child(Build.node(lt, hemp_m, Transform3D(Basis(), Vector3(-0.36, 0.04 + float(ri) * 0.03, 0.26)), "LooseCoil%d" % ri))
	bow_rope_loose.add_child(Build.cyl(0.026, 0.65, hemp_m, Vector3(-0.18, 0.03, 0.52), Vector3(90, 32, 0), 6, "LooseTail"))

	var rope_area := Build.interact_area(Vector3(1.1, 1.2, 1.4), Vector3(0.0, 0.55, 0.35), "Untie the bow mooring rope", func(p):
		untie_bow_rope(p), "BowRopeArea")
	rope_area.set_meta("prompt_fn", func(_p) -> String:
		return "" if (boat_rope_untied or boat.is_done) else "Untie the bow mooring rope")
	rope_area.set_meta("tag_name", "the bow mooring rope")
	bow_rope.add_child(rope_area)

	# --- 2. Natural wet sand berm banked along the seaward (+X) hull rim ---
	var bp := Vector3(_boat_base.x + 1.35, 0.0, _boat_base.z)
	bp.y = b._h(bp.x, bp.z)
	sand_berm = StaticBody3D.new()
	sand_berm.name = "BoatSandBerm"
	sand_berm.position = bp
	sand_berm.set_meta("tag_name", "the wet sand berm")
	var berm_specs := [
		[Vector3(-0.08, 0.0, -1.85), 0.80, Vector3(0.95, 0.36, 1.10), wet_sand],
		[Vector3(0.06, 0.0, -0.92), 0.88, Vector3(1.05, 0.42, 1.22), wet_sand_b],
		[Vector3(-0.04, 0.0, 0.05), 0.92, Vector3(1.02, 0.44, 1.26), wet_sand],
		[Vector3(0.08, 0.0, 1.02), 0.84, Vector3(1.00, 0.40, 1.16), wet_sand_b],
		[Vector3(-0.05, 0.0, 1.88), 0.76, Vector3(0.90, 0.34, 1.06), wet_sand],
	]
	for bi in berm_specs.size():
		var sp: Array = berm_specs[bi]
		var loc: Vector3 = sp[0]
		var wy: float = b._h(bp.x + loc.x, bp.z + loc.z) - bp.y - 0.10
		sand_berm.add_child(Build.dome(float(sp[1]), sp[3], Vector3(loc.x, wy, loc.z), sp[2], "BermMound%d" % bi))
	# Driftwood bits & pale shells embedded on top of the flattened sand berm
	var stick_specs := [
		[Vector3(0.22, 0.24, -1.25), Vector3(84, 28, 12), 0.78],
		[Vector3(0.26, 0.28, 0.48), Vector3(88, -36, -8), 0.90],
		[Vector3(0.20, 0.22, 1.52), Vector3(82, 48, 10), 0.65],
	]
	for si in stick_specs.size():
		var st: Array = stick_specs[si]
		sand_berm.add_child(Build.cyl(0.036, float(st[2]), drift_m, st[0], st[1], 6, "BermDrift%d" % si))
	for sh_p in [Vector3(0.46, 0.16, -0.55), Vector3(0.36, 0.24, 0.12), Vector3(0.50, 0.14, 1.20), Vector3(0.32, 0.20, -1.60)]:
		sand_berm.add_child(Build.sphere(0.068, shell_m, sh_p, Vector3(1.2, 0.45, 0.9), "BermShell"))
	# Low snug collider right against seaward hull (leaves x_local = +2.9 wide open for Naresh)
	var berm_col: CollisionShape3D = b._box_shape(Vector3(0.95, 0.42, 4.1), Transform3D(Basis(), Vector3(0.0, 0.18, 0.0)))
	berm_col.name = "SandBermCol"
	sand_berm.add_child(berm_col)
	var berm_area := Build.interact_area(Vector3(1.6, 1.1, 4.4), Vector3(0.25, 0.45, 0.0), "Brush away the wet sand berm", func(p):
		clear_sand_berm(p), "SandBermArea")
	berm_area.set_meta("prompt_fn", func(_p) -> String:
		return "" if (boat_sand_cleared or boat.is_done) else "Brush away the wet sand berm")
	berm_area.set_meta("tag_name", "the wet sand berm")
	sand_berm.add_child(berm_area)
	root.add_child(sand_berm)

	# --- 3. Pry-beam over beach boulder fulcrum + red-banded chock wedge ---
	var fx := _boat_base.x - 1.70
	var fz := _boat_base.z - 1.80
	var fy: float = b._h(fx, fz)
	var fulcrum := StaticBody3D.new()
	fulcrum.name = "PryFulcrum"
	fulcrum.position = Vector3(fx, fy, fz)
	fulcrum.add_child(Build.sphere(0.42, rock_m, Vector3(0, 0.18, 0), Vector3(1.15, 0.78, 1.05), "FulcrumRock"))
	fulcrum.add_child(Build.sphere(0.20, rock_m, Vector3(-0.30, 0.06, 0.25), Vector3(1.1, 0.6, 1.0), "FulcrumStone"))
	fulcrum.add_child(b._cyl_shape(Vector3(0, 0.22, 0), 0.40, 0.44))
	root.add_child(fulcrum)

	pry_pivot = Node3D.new()
	pry_pivot.name = "BoatPryPivot"
	pry_pivot.position = Vector3(fx, fy + 0.50, fz)
	pry_pivot.rotation.z = deg_to_rad(-6.5)    # outer (-X) end angled up, inner (+X) tip tucked cleanly under rim
	root.add_child(pry_pivot)

	pry_beam = Workable.new()
	pry_beam.name = "BoatPryBeam"
	pry_beam.kind = "hold"
	pry_beam.label = "pry-beam"
	pry_beam.verb = "hold down"
	pry_beam.work_s = 0.45
	pry_beam.close_s = 0.45
	pry_beam.stand = Vector3(-1.85, 0.0, 0.0)
	pry_beam.stand_fn = func(_who) -> Vector3:
		var sx := fx - 1.95
		return Vector3(sx, Landscape.ground(sx, fz), fz)
	pry_beam.set_meta("tag_name", "the wooden pry-beam")
	pry_pivot.add_child(pry_beam)
	# ~2.9 m sturdy driftwood/oar timber: inner tip at +0.92 m (under rim), outer end at -1.98 m
	pry_beam.add_child(Build.box(Vector3(2.90, 0.11, 0.14), drift_m, Vector3(-0.53, 0.06, 0), Vector3.ZERO, "BeamTimber"))
	pry_beam.add_child(Build.box(Vector3(0.45, 0.08, 0.22), wood_mid, Vector3(0.76, 0.06, 0), Vector3.ZERO, "BeamBladeTip"))
	pry_beam.add_child(Build.box(Vector3(0.12, 0.13, 0.16), iron_rust, Vector3(0.0, 0.06, 0), Vector3.ZERO, "FulcrumBand"))
	pry_beam.add_child(Build.box(Vector3(0.16, 0.12, 0.15), red_band, Vector3(-1.72, 0.06, 0), Vector3.ZERO, "HandleBand"))
	pry_beam.add_child(b._box_shape(Vector3(2.90, 0.14, 0.18), Transform3D(Basis(), Vector3(-0.53, 0.06, 0))))
	var pry_prompt_fn := func(_p) -> String:
		if boat.is_done or boat_rollers_placed >= 3:
			return ""
		if boat_pry_wedged:
			return "Hold to lean on pry-beam  ·  Tap to remove wedge"
		return "Hold to lean on pry-beam  ·  Tap to wedge it"
	var pry_blocked_fn := func() -> String:
		return "All 3 palm rollers are tucked" if (boat.is_done or boat_rollers_placed >= 3) else ""
	pry_beam.set_meta("prompt_fn", pry_prompt_fn)
	pry_beam.set_meta("blocked_fn", pry_blocked_fn)
	pry_beam.set_meta("callback", func(p): _on_pry_press(p))
	pry_beam.set_meta("hold_fn", func(p, dt: float): _on_pry_hold(p, dt))
	var pry_area := Build.interact_area(Vector3(1.5, 1.0, 1.0), Vector3(-1.45, 0.20, 0), "Lean on the pry-beam", func(p):
		_on_pry_press(p), "PryBeamArea")
	pry_area.set_meta("prompt_fn", pry_prompt_fn)
	pry_area.set_meta("blocked_fn", pry_blocked_fn)
	pry_area.set_meta("hold_fn", func(p, dt: float): _on_pry_hold(p, dt))
	pry_area.set_meta("tag_name", "the wooden pry-beam")
	pry_beam.add_child(pry_area)

	# Chunky red-banded wooden chock wedge resting on the sand beside the fulcrum (solo-friendly brace)
	var wx := fx - 0.18
	var wz := fz - 0.78
	var wy: float = b._h(wx, wz)
	var wedge_mesh := PrismMesh.new()
	wedge_mesh.size = Vector3(0.36, 0.22, 0.26)
	wedge_mesh.left_to_right = 0.15
	_wedge_rest_xf = Transform3D(Basis(Vector3.UP, deg_to_rad(18.0)), Vector3(wx, wy + 0.09, wz))
	var wux := fx - 0.62
	var wuz := fz
	_wedge_under_xf = Transform3D(Basis(Vector3.UP, deg_to_rad(0.0)), Vector3(wux, b._h(wux, wuz) + 0.22, wuz))
	pry_wedge = Build.node(wedge_mesh, wood_mid, _wedge_rest_xf, "BoatPryWedge")
	pry_wedge.add_child(Build.box(Vector3(0.30, 0.045, 0.272), red_band, Vector3(0.0, -0.055, 0), Vector3.ZERO, "WedgeBand"))
	var wedge_area := Build.interact_area(Vector3(0.85, 0.75, 0.85), Vector3(0.0, 0.12, 0.0), "Wedge the pry-beam", func(p):
		set_pry_wedged(not boat_pry_wedged, p), "PryWedgeArea")
	wedge_area.set_meta("prompt_fn", func(_p) -> String:
		if boat.is_done or boat_rollers_placed >= 3:
			return ""
		return "Remove wooden wedge" if boat_pry_wedged else "Wedge the pry-beam (prop hull up)")
	wedge_area.set_meta("tag_name", "the wooden wedge")
	pry_wedge.add_child(wedge_area)
	root.add_child(pry_wedge)

	# --- 4. Three ringed palm-trunk beach roller logs (Carryable) & 3 underside sand-groove slots ---
	rollers.clear()
	_roller_spawns.clear()
	var roller_specs := [
		[Vector3(-5.8, 0.0, -4.4), 24.0],     # near the north-inland crate
		[Vector3(-4.6, 0.0, 4.4), -32.0],     # inland-south on the sand
		[Vector3(-9.2, 0.0, -7.8), 14.0],     # near the beach kerb access steps (z ~ 577)
	]
	for ri in roller_specs.size():
		var rs: Array = roller_specs[ri]
		var off: Vector3 = rs[0]
		var rx := _boat_base.x + off.x
		var rz := _boat_base.z + off.z
		var ry: float = b._h(rx, rz) + 0.15
		var log_item := _make_palm_roller(ri)
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(float(rs[1]))), Vector3(rx, ry, rz))
		log_item.transform = xf
		log_item.sleeping = true
		b.world.add_child(log_item)
		rollers.append(log_item)
		_roller_spawns.append(xf)

	roller_slots.clear()
	roller_slot_pos.clear()
	var groove_m := ToonMat.flat(Color(0.56, 0.49, 0.37))
	for si in 3:
		var sz_rel := -1.8 + float(si) * 1.8
		var sx := _boat_base.x - 1.05
		var sz := _boat_base.z + sz_rel
		var sy: float = b._h(sx, sz)
		var g_slope := rad_to_deg(atan2(b._h(sx + 0.9, sz) - b._h(sx - 0.3, sz), 1.2))
		var slot := Node3D.new()
		slot.name = "BoatRollerSlot_%d" % si
		slot.position = Vector3(sx, sy, sz)
		var groove := Build.box(Vector3(1.35, 0.024, 0.36), groove_m, Vector3(0.30, -0.004, 0), Vector3(0, 0, g_slope), "SandGroove")
		groove.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		slot.add_child(groove)
		slot.add_child(Build.box(Vector3(0.14, 0.08, 0.16), wood_mid, Vector3(-0.36, 0.03, 0), Vector3(0, 12, 0), "ChockMarker"))
		var slot_idx := si
		var s_area := Build.interact_area(Vector3(0.95, 0.65, 0.72), Vector3(-0.32, 0.32, 0), "Roller groove (bring a palm roller log)", func(p):
			p.say("A pressed sand groove under the raised hull rim — pry the hull up and tuck a palm roller log in here.", 4.5), "RollerSlotArea")
		s_area.set_meta("prompt_fn", func(_p) -> String:
			return "" if (boat_rollers_tucked[slot_idx] or boat.is_done) else "Roller groove (bring a palm roller log)")
		s_area.set_meta("held_prompt_fn", func(_p, item: Carryable) -> String:
			if item == null or item.kind != "boat_roller" or boat_rollers_tucked[slot_idx] or boat.is_done:
				return ""
			if not is_boat_pried() and not Plant.on("b11_tuck_unpried"):
				return "Tuck palm roller (pry hull rim up first!)"
			return "Tuck palm roller log under the hull")
		s_area.set_meta("held_action", func(p, item: Carryable, _dt: float, first: bool):
			if first and item != null and item.kind == "boat_roller":
				tuck_roller(slot_idx, p, item))
		s_area.set_meta("tag_name", "the roller groove")
		slot.add_child(s_area)
		root.add_child(slot)
		roller_slots.append(slot)
		roller_slot_pos.append(Vector3(_boat_base.x - 0.15, b._h(_boat_base.x - 0.15, sz) + 0.14, sz))

	# --- 5. Overturned fisherman's crate + Naresh's haul-out note (S2) + coastal props ---
	var cx := _boat_base.x - 4.4
	var cz := _boat_base.z - 3.1
	var cy: float = b._h(cx, cz)
	var crate := StaticBody3D.new()
	crate.name = "BoatFishermanCrate"
	crate.position = Vector3(cx, cy, cz)
	crate.rotation_degrees = Vector3(0, -24.0, 0)    # +Z face angled cleanly toward arriving players
	crate.add_child(Build.box(Vector3(0.86, 0.66, 0.66), wood_mid, Vector3(0, 0.29, 0), Vector3.ZERO, "CrateCore"))
	for slat_y in [0.10, 0.30, 0.50]:
		crate.add_child(Build.box(Vector3(0.90, 0.12, 0.70), wood_dark, Vector3(0, slat_y, 0), Vector3.ZERO, "Slat"))
	for sx in [-0.40, 0.40]:
		for sz_c in [-0.30, 0.30]:
			crate.add_child(Build.box(Vector3(0.08, 0.68, 0.08), wood_dark, Vector3(sx, 0.30, sz_c), Vector3.ZERO, "Corner"))
	crate.add_child(b._box_shape(Vector3(0.90, 0.66, 0.70), Transform3D(Basis(), Vector3(0, 0.31, 0))))
	root.add_child(crate)

	# Naresh's Haul-Out Note pinned cleanly to the front (+Z) face of the fisherman's crate
	boat_note = NareshNote.make(crate, "bessi_boat_haul", Vector3(0.0, 0.46, 0.36), 0.0,
		"Heavy old hull. We untied the bow rope, brushed the wet sand off the seaward side, pried the rim to tuck three palm rollers under, and waited for a big wave to lift her. Don't let anyone push from the sea side! - N")

	# Non-blocking coastal props around the crate: coiled rope, leaned wooden oar, 2 battered buckets, beach stone
	for ci in 3:
		var ct := TorusMesh.new()
		ct.inner_radius = 0.18 + float(ci) * 0.04
		ct.outer_radius = 0.24 + float(ci) * 0.04
		ct.rings = 14
		ct.ring_segments = 6
		crate.add_child(Build.node(ct, hemp_m, Transform3D(Basis(), Vector3(-0.76, 0.04 + float(ci) * 0.032, 0.22)), "CrateRope%d" % ci))
	# Weathered wooden oar leaned naturally against the outside north (-Z) wall of the crate
	var oar := Node3D.new()
	oar.name = "CrateOar"
	oar.position = Vector3(-0.10, 0.0, -0.68)
	oar.rotation_degrees = Vector3(17.0, 6.0, 0.0)
	oar.add_child(Build.cyl(0.028, 1.95, drift_m, Vector3(0, 0.98, 0), Vector3.ZERO, 8, "OarShaft"))
	oar.add_child(Build.box(Vector3(0.18, 0.54, 0.03), wood_mid, Vector3(0, 0.28, 0), Vector3.ZERO, "OarBlade"))
	crate.add_child(oar)
	# Two battered buckets (one upright, one tipped on its side)
	crate.add_child(Build.cyl(0.16, 0.32, iron_rust, Vector3(0.76, 0.16, 0.18), Vector3(0, 0, 4.0), 10, "RustedBucket"))
	crate.add_child(Build.cyl(0.15, 0.30, galv_m, Vector3(0.95, 0.14, -0.26), Vector3(86.0, 38.0, 0), 10, "TippedBucket"))
	# Half-buried coastal beach stone nearby
	var sx_r := _boat_base.x - 3.2
	var sz_r := _boat_base.z + 3.6
	root.add_child(Build.sphere(0.42, rock_m, Vector3(sx_r, b._h(sx_r, sz_r) + 0.08, sz_r), Vector3(1.25, 0.52, 0.95), "HaulOutBeachStone"))

	# --- 6. Coastal wooden mooring piling + 3 perched low-poly toon sea-gulls (S4) ---
	var gx := _boat_base.x + 2.8
	var gz := _boat_base.z - 6.2
	var gy: float = b._h(gx, gz)
	gull_piling = StaticBody3D.new()
	gull_piling.name = "BoatGullPiling"
	gull_piling.position = Vector3(gx, gy, gz)
	gull_piling.set_meta("tag_name", "the coastal mooring piling")
	var pile_m := ToonMat.make(Color(0.38, 0.30, 0.22), 0.016)
	var moss_m := ToonMat.make(Color(0.24, 0.34, 0.22), 0.014)
	# Main thick timber piling (top at y = 2.0) + companion piling offset north (-Z) so all 3 gulls silhouette cleanly from arrival
	gull_piling.add_child(Build.cyl(0.21, 2.60, pile_m, Vector3(0.0, 0.70, 0.0), Vector3(0, 0, 3.0), 10, "MainPiling"))
	gull_piling.add_child(Build.cyl(0.22, 0.55, moss_m, Vector3(0.0, 0.22, 0.0), Vector3(0, 0, 3.0), 10, "MainMoss"))
	gull_piling.add_child(Build.cyl(0.16, 2.02, pile_m, Vector3(0.18, 0.41, -0.82), Vector3(-3.0, 0, -4.0), 10, "SidePiling"))
	gull_piling.add_child(Build.box(Vector3(0.14, 0.10, 0.96), drift_m, Vector3(0.09, 1.12, -0.41), Vector3(0, -12.0, 0), "Crossbar"))
	for wi in 3:
		gull_piling.add_child(Build.cyl(0.23, 0.035, hemp_m, Vector3(0.0, 1.10 + float(wi) * 0.045, 0.0), Vector3.ZERO, 10, "RopeWrap%d" % wi))
	gull_piling.add_child(b._cyl_shape(Vector3(0.08, 0.95, -0.40), 0.58, 2.0))
	root.add_child(gull_piling)

	boat_gulls.clear()
	_gull_spawns.clear()
	var gull_specs := [
		[Vector3(-0.04, 2.01, 0.0), 155.0],       # on top of main piling looking toward boat
		[Vector3(0.20, 1.43, -0.84), -75.0],      # on top of north companion piling looking seaward
		[Vector3(0.09, 1.18, -0.44), 115.0],      # perched on the crossbar rail
	]
	for gi in gull_specs.size():
		var gs: Array = gull_specs[gi]
		var gull := _make_seagull(gi)
		var gxf := Transform3D(Basis(Vector3.UP, deg_to_rad(float(gs[1]))), gs[0])
		gull.transform = gxf
		gull_piling.add_child(gull)
		boat_gulls.append(gull)
		_gull_spawns.append(gxf)


func _make_palm_roller(idx: int) -> Carryable:
	var item := Carryable.new()
	item.name = "BoatRoller_%d" % idx
	item.kind = "boat_roller"
	item.item_name = "palm roller log"
	item.two_handed = false
	item.mass = 10.0
	item.angular_damp = 14.0
	item.linear_damp = 2.0
	var bark := ToonMat.make(Color(0.48, 0.34, 0.22), 0.015)
	var ring_m := ToonMat.make(Color(0.28, 0.19, 0.13), 0.012)
	var cut_m := ToonMat.make(Color(0.76, 0.62, 0.42), 0.012)
	# Horizontal palm trunk along local X (length = 2.05 m, radius = 0.14 m)
	item.add_child(Build.cyl(0.14, 2.05, bark, Vector3.ZERO, Vector3(0, 0, 90), 12, "LogBody"))
	for k in 7:
		var lx := -0.84 + float(k) * 0.28
		item.add_child(Build.cyl(0.145, 0.036, ring_m, Vector3(lx, 0, 0), Vector3(0, 0, 90), 12, "Ring%d" % k))
	for sx in [-1.0, 1.0]:
		item.add_child(Build.cyl(0.125, 0.04, cut_m, Vector3(sx * 1.03, 0, 0), Vector3(0, 0, 90), 12, "EndCap"))
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.14
	sh.height = 2.05
	cs.shape = sh
	cs.rotation_degrees = Vector3(0, 0, 90)
	item.add_child(cs)
	return item


func _make_seagull(idx: int) -> Node3D:
	var g := Node3D.new()
	g.name = "BoatGull_%d" % idx
	var white := ToonMat.make(Color(0.95, 0.96, 0.97), 0.008)
	var grey := ToonMat.make(Color(0.58, 0.62, 0.67), 0.008)
	var tip := ToonMat.make(Color(0.16, 0.17, 0.20), 0.006)
	var beak := ToonMat.make(Color(0.94, 0.72, 0.16), 0.006)
	var feet := ToonMat.make(Color(0.88, 0.50, 0.18), 0.006)
	# Legs & feet
	for sx in [-0.045, 0.045]:
		g.add_child(Build.cyl(0.010, 0.12, feet, Vector3(sx, 0.06, 0.0), Vector3.ZERO, 6, "Leg"))
		g.add_child(Build.box(Vector3(0.035, 0.012, 0.06), feet, Vector3(sx, 0.008, -0.015), Vector3.ZERO, "Foot"))
	# Plump white body + folded grey wings + dark tail tip
	g.add_child(Build.sphere(0.11, white, Vector3(0, 0.18, 0.02), Vector3(0.85, 0.80, 1.55), "Body"))
	for sx in [-1.0, 1.0]:
		var w := Node3D.new()
		w.name = "WingL" if sx < 0 else "WingR"
		w.position = Vector3(sx * 0.08, 0.20, 0.02)
		w.add_child(Build.box(Vector3(0.045, 0.11, 0.28), grey, Vector3(sx * 0.015, -0.01, 0.04), Vector3(-10.0, 0, sx * 8.0), "WingBlade"))
		g.add_child(w)
	g.add_child(Build.box(Vector3(0.09, 0.025, 0.14), tip, Vector3(0, 0.16, 0.21), Vector3(-14.0, 0, 0), "TailTip"))
	# Head, bright yellow beak, tiny dark eyes
	g.add_child(Build.sphere(0.072, white, Vector3(0, 0.29, -0.10), Vector3(0.92, 0.95, 1.05), "Head"))
	g.add_child(Build.cone(0.024, 0.095, beak, Vector3(0, 0.28, -0.195), Vector3(-92.0, 0, 0), 6, "Beak"))
	for sx in [-0.052, 0.052]:
		g.add_child(Build.sphere(0.012, tip, Vector3(sx, 0.305, -0.135), Vector3.ONE, "Eye"))
	return g


## Boatyard roadside lay-by on the paved Bessi loop road behind the open promenade
## gap (z = 572..644), facing north toward Coast Road north, with a weathered
## "BOATYARD / BEACH ACCESS" signpost on the seaward verge.
func _build_boat_layby(b, root: Node3D) -> void:
	var loop_road: Route = b.network.road("bessi_loop")
	if loop_road == null or loop_road.point_count() < 2:
		return
	var target_xz := Vector2(1842.0, 588.0)
	var near := loop_road.nearest(target_xz.x, target_xz.y)
	var i0 := int(near["index"])
	if i0 < 0:
		i0 = 0
		var best_d := 1e18
		for i in loop_road.point_count():
			var q := loop_road.point(i)
			var dd := Vector2(q.x - target_xz.x, q.z - target_xz.y).length()
			if dd < best_d:
				best_d = dd
				i0 = i
	var pt := loop_road.point(i0)
	var fwd := loop_road.forward(i0)
	fwd.y = 0.0
	if fwd.length() < 0.01:
		fwd = Vector3(0, 0, -1)
	else:
		fwd = fwd.normalized()
	# Face north (-Z) toward the Coast Road exit
	if fwd.z > 0.0:
		fwd = -fwd
	var park_yaw := atan2(-fwd.x, -fwd.z)
	var park_pos := Vector3(pt.x, b._h(pt.x, pt.z) + 0.05, pt.z)
	b.poi["boat_van_park"] = park_pos
	b.poi["boat_van_yaw"] = park_yaw

	# Small weathered wooden signpost on the seaward (+X) verge beside the lay-by
	var sx := pt.x + 5.8
	var sz := pt.z - 2.6
	var sy: float = b._h(sx, sz)
	var post := StaticBody3D.new()
	post.name = "BoatyardAccessSign"
	post.position = Vector3(sx, sy, sz)
	post.rotation_degrees = Vector3(0, -14.0, 0)
	var wood := ToonMat.make(Color(0.45, 0.33, 0.21), 0.015)
	var board_m := ToonMat.make(Color(0.21, 0.38, 0.44), 0.015)
	var frame_m := ToonMat.make(Color(0.84, 0.78, 0.65), 0.012)
	post.add_child(Build.cyl(0.065, 2.25, wood, Vector3(0, 0.92, -0.78), Vector3.ZERO, 8, "PostL"))
	post.add_child(Build.cyl(0.065, 2.25, wood, Vector3(0, 0.92, 0.78), Vector3.ZERO, 8, "PostR"))
	post.add_child(Build.box(Vector3(0.10, 0.78, 1.82), frame_m, Vector3(0, 1.56, 0), Vector3.ZERO, "Frame"))
	post.add_child(Build.box(Vector3(0.12, 0.68, 1.70), board_m, Vector3(0, 1.56, 0), Vector3.ZERO, "Board"))
	post.add_child(Build.box(Vector3(0.26, 0.08, 1.94), wood, Vector3(0, 1.99, 0), Vector3(0, 0, -5), "Cap"))
	post.add_child(b._box_shape(Vector3(0.26, 2.1, 1.88), Transform3D(Basis(), Vector3(0, 1.05, 0))))
	# Readable from BOTH the paved loop road (-X) and the beach promenade (+X)
	post.add_child(Build.label3d("BOATYARD\nBEACH ACCESS", Vector3(-0.08, 1.58, 0), Vector3(0, -90, 0), 0.17, Color(0.98, 0.95, 0.82)))
	post.add_child(Build.label3d("BOATYARD\nBEACH ACCESS", Vector3(0.08, 1.58, 0), Vector3(0, 90, 0), 0.17, Color(0.98, 0.95, 0.82)))
	root.add_child(post)


func _set_roller_slots_active(active: bool) -> void:
	for si in roller_slots.size():
		_set_roller_slot_active(si, active)


func _set_roller_slot_active(si: int, active: bool) -> void:
	if si < 0 or si >= roller_slots.size():
		return
	var slot := roller_slots[si]
	if not is_instance_valid(slot):
		return
	var a := slot.get_node_or_null("RollerSlotArea") as Area3D
	if a != null:
		a.collision_layer = 4 if active else 0
		a.monitorable = active


## Visible foaming surge ribbon on the sand right beside the boat's seaward rim,
## synced 1:1 with Bessi's ocean wave cycle so players read the 3.0 s heave window!
func _build_boat_surge_foam(b, root: Node3D) -> void:
	var z_from := BOAT_Z - 5.5
	var z_to := BOAT_Z + 5.5
	var nz := 11
	var nx := 9
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in nz:
		var v := float(iz) / float(nz - 1)
		var z := lerpf(z_from, z_to, v)
		var x_sea := Bessi.shore_x(z) + 2.6
		var x_in := _boat_base.x + 0.85
		for ix in nx:
			var u := float(ix) / float(nx - 1)   # 0 at sea, 1 at boat's seaward rim
			var x := lerpf(x_sea, x_in, u)
			var y := maxf(b._h(x, z), Landscape.SEA_Y) + 0.06
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(u, v))
			st.add_vertex(Vector3(x, y, z))
	for iz in nz - 1:
		for ix in nx - 1:
			var a := iz * nx + ix
			var c := a + nx
			st.add_index(a); st.add_index(a + 1); st.add_index(c)
			st.add_index(a + 1); st.add_index(c + 1); st.add_index(c)
	_surge_foam = MeshInstance3D.new()
	_surge_foam.name = "BoatSurgeFoam"
	_surge_foam.mesh = st.commit()
	_surge_foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float surf_time = 0.0;
uniform float surge_on = 0.0;
void fragment() {
	float phase = surf_time * 0.78539816 + 585.0 * 0.022;
	float s = sin(phase);
	float ripple = 0.032 * sin(UV.y * 14.0 - surf_time * 1.4) + 0.018 * cos(UV.y * 23.0 + surf_time * 0.9);
	float reach = 0.24 + 0.72 * smoothstep(-0.35, 0.85, s) + ripple;
	float d = reach - UV.x;
	if (d < 0.0) {
		discard;
	}
	float z_fade = smoothstep(0.0, 0.18, UV.y) * smoothstep(1.0, 0.82, UV.y);
	float edge_foam = smoothstep(0.16, 0.015, d) * smoothstep(0.0, 0.02, d);
	float lace = smoothstep(0.065, 0.0, abs(d - 0.22 - 0.025 * sin(UV.y * 18.0))) * 0.6;
	float foam = clamp(edge_foam + lace, 0.0, 1.0);
	vec3 water_col = mix(vec3(0.34, 0.66, 0.78), vec3(0.38, 0.80, 0.92), surge_on);
	vec3 foam_col = mix(vec3(0.92, 0.96, 0.99), vec3(0.98, 1.0, 1.0), surge_on);
	ALBEDO = mix(water_col, foam_col, foam);
	float alpha = mix(0.45, 0.92, foam) * smoothstep(0.0, 0.08, UV.x) * z_fade * mix(0.75, 1.0, surge_on);
	ALPHA = clamp(alpha, 0.0, 0.94);
}
"""
	_surge_foam_mat = ShaderMaterial.new()
	_surge_foam_mat.shader = sh
	_surge_foam.material_override = _surge_foam_mat
	root.add_child(_surge_foam)


func _spawn_sand_burst(at: Vector3) -> void:
	var root := get_tree().get_first_node_in_group("world_root")
	if root == null:
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 34
	p.lifetime = 1.1
	p.explosiveness = 0.92
	p.direction = Vector3.UP
	p.spread = 55.0
	p.initial_velocity_min = 1.4
	p.initial_velocity_max = 3.4
	p.gravity = Vector3(0, -6.5, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var sm := SphereMesh.new()
	sm.radius = 0.12
	sm.height = 0.24
	sm.radial_segments = 6
	sm.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.78, 0.69, 0.52, 0.82)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = mat
	p.mesh = sm
	root.add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)


func _tell_boat(text: String, secs := 4.5) -> void:
	for n in get_tree().get_nodes_in_group("player"):
		var pl := n as PlayerRig
		if pl != null and pl.global_position.distance_to(boat.global_position) < 28.0:
			pl.say(text, secs)


# --- Puzzle #11 Stage 1 actions: rope, sand berm, pry-beam/wedge, 3 palm rollers -------

func untie_bow_rope(p: PlayerRig) -> void:
	if boat_rope_untied or boat.is_done:
		return
	boat_rope_untied = true
	var st := get_tree().get_first_node_in_group("story") as Story
	if st != null:
		st.flags["boat_rope_untied"] = true
	if bow_rope_taut != null:
		bow_rope_taut.visible = false
	if bow_rope_loose != null:
		bow_rope_loose.visible = true
	if bow_rope != null:
		var a := bow_rope.get_node_or_null("BowRopeArea") as Area3D
		if a != null:
			a.collision_layer = 0
			a.monitorable = false
	Sfx.play3d("tick", bow_rope.global_position + Vector3.UP * 0.5, -1.0)
	Sfx.play3d("hit_soft", bow_rope.global_position + Vector3.UP * 0.5, -1.0)
	if p != null:
		p.say("Bow mooring rope untied!", 4.0)
	else:
		_tell_boat("Bow mooring rope untied!", 4.0)


func clear_sand_berm(p: PlayerRig) -> void:
	if boat_sand_cleared or boat.is_done:
		return
	boat_sand_cleared = true
	var st := get_tree().get_first_node_in_group("story") as Story
	if st != null:
		st.flags["boat_sand_cleared"] = true
	if sand_berm != null:
		sand_berm.visible = false
		sand_berm.collision_layer = 0
		for c in sand_berm.get_children():
			if c is CollisionShape3D:
				(c as CollisionShape3D).disabled = true
		var a := sand_berm.get_node_or_null("SandBermArea") as Area3D
		if a != null:
			a.collision_layer = 0
			a.monitorable = false
		_spawn_sand_burst(sand_berm.global_position + Vector3(0, 0.25, -1.1))
		_spawn_sand_burst(sand_berm.global_position + Vector3(0, 0.25, 0.0))
		_spawn_sand_burst(sand_berm.global_position + Vector3(0, 0.25, 1.1))
		Sfx.play3d("sand_brush", sand_berm.global_position + Vector3.UP * 0.3, 2.0)
	if p != null:
		p.say("Cleared the wet sand banked against the hull!", 4.0)
	else:
		_tell_boat("Cleared the wet sand banked against the hull!", 4.0)


func is_boat_pried() -> bool:
	if boat.is_done:
		return false
	return boat_pry_wedged or not boat_pry_held_by.is_empty()


func _on_pry_press(p: PlayerRig) -> void:
	if boat.is_done or boat_rollers_placed >= 3:
		return
	_pry_press_t[p] = 0.001


func _on_pry_hold(p: PlayerRig, dt: float) -> void:
	if boat.is_done or boat_rollers_placed >= 3:
		return
	pry_beam.work_by(p, dt)
	if _pry_press_t.has(p):
		_pry_press_t[p] = float(_pry_press_t[p]) + dt


func set_pry_wedged(on: bool, p: PlayerRig = null) -> void:
	if on and (boat.is_done or boat_rollers_placed >= 3):
		return
	if boat_pry_wedged == on:
		return
	boat_pry_wedged = on
	if _wedge_tween != null and _wedge_tween.is_running():
		_wedge_tween.kill()
	if pry_wedge != null:
		var target_xf := _wedge_under_xf if on else _wedge_rest_xf
		_wedge_tween = pry_wedge.create_tween()
		_wedge_tween.tween_property(pry_wedge, "transform", target_xf, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	Sfx.play3d("hit_wood_heavy", pry_pivot.global_position, 0.0)
	if on:
		Sfx.play3d("creak", boat.global_position + Vector3.UP * 0.5, 0.0)
		if p != null:
			p.say("Wedged the pry-beam — the hull rim is propped up for the palm rollers!", 4.0)
	else:
		if p != null:
			p.say("Pulled the wooden wedge out.", 3.0)


func _snap_roller_in_slot(slot_idx: int, item: Carryable) -> void:
	if item == null or not is_instance_valid(item) or slot_idx < 0 or slot_idx >= roller_slot_pos.size():
		return
	for h in item.holders.duplicate():
		h.drop_held()
	if item.stowed_in != null:
		item.unstow()
	var base_sp: Vector3 = roller_slot_pos[slot_idx]
	var rx := base_sp.x + _boat_slide_m * 0.425
	var rz := base_sp.z
	var sp := Vector3(rx, Landscape.ground(rx, rz) + 0.14, rz)
	var slope_rz := atan2(Landscape.ground(sp.x + 0.9, sp.z) - Landscape.ground(sp.x - 0.9, sp.z), 1.8)
	item.collision_layer = 0
	item.collision_mask = 0
	item.freeze = true
	item.linear_velocity = Vector3.ZERO
	item.angular_velocity = Vector3.ZERO
	item.global_transform = Transform3D(Basis(Vector3.BACK, slope_rz), sp)
	item.reset_physics_interpolation()


func _nearest_empty_roller_slot(pos: Vector3) -> int:
	var best := -1
	var best_d := 1e18
	for si in roller_slots.size():
		if si < boat_rollers_tucked.size() and not boat_rollers_tucked[si]:
			var d := pos.distance_to(roller_slots[si].global_position)
			if d < best_d:
				best_d = d
				best = si
	return best


func tuck_roller(slot_idx: int, p: PlayerRig, item: Carryable) -> bool:
	if slot_idx < 0 or slot_idx >= 3 or boat_rollers_tucked[slot_idx] or boat.is_done:
		return false
	if item == null or not is_instance_valid(item) or item.kind != "boat_roller":
		return false
	if not is_boat_pried() and not Plant.on("b11_tuck_unpried"):
		Sfx.play3d("hit_wood", roller_slots[slot_idx].global_position, -1.0)
		if p != null:
			p.say("The hull rim is too low — lean on or wedge the pry-beam first!", 4.0)
		return false
	_snap_roller_in_slot(slot_idx, item)
	boat_rollers_tucked[slot_idx] = true
	_slot_roller[slot_idx] = item
	var count := 0
	for t in boat_rollers_tucked:
		if t:
			count += 1
	boat_rollers_placed = count
	var st := get_tree().get_first_node_in_group("story") as Story
	if st != null:
		st.flags["boat_rollers_n"] = boat_rollers_placed
	_set_roller_slot_active(slot_idx, false)
	Sfx.play3d("hit_wood_heavy", roller_slot_pos[slot_idx], 2.0)
	if boat_rollers_placed < 3:
		var msg := "Palm roller %d of 3 tucked under the hull!" % boat_rollers_placed
		if p != null:
			p.say(msg, 4.0)
		else:
			_tell_boat(msg, 4.0)
	else:
		# All 3 tucked: pop wedge loose, release Naresh from pry-beam if holding, settle hull onto rollers
		if boat_pry_wedged:
			set_pry_wedged(false, null)
		var boot := get_tree().current_scene
		var nz: Naresh = boot.naresh if (boot != null and boot.get("naresh") != null) else null
		if nz != null and is_instance_valid(nz) and nz.state == Naresh.State.JOB and nz.job == "hold" and nz.job_target == pry_beam:
			nz.release_quietly()
			if p != null:
				nz.follow_quietly(p)
		apply_boat_pose(_boat_slide_m, 2.0)
		_tell_boat("All 3 rollers tucked! Now get Naresh pushing and heave together on a big wave!", 6.0)
	return true


# --- Puzzle #11 Stage 2: prep gate, braced stance, wave-timed 3 heaves & gulls --------

func boat_prep_ready() -> bool:
	var rope_ok := boat_rope_untied or Plant.on("b11_skip_rope")
	var sand_ok := boat_sand_cleared or Plant.on("b11_skip_sand")
	return rope_ok and sand_ok and boat_rollers_placed >= 3


func _missing_prep_line() -> String:
	if not boat_rope_untied and not Plant.on("b11_skip_rope"):
		return "Untie the bow mooring rope first!"
	if not boat_sand_cleared and not Plant.on("b11_skip_sand"):
		return "Brush away the wet sand berm on the sea side first!"
	return "Tuck all 3 palm rollers under the hull first (%d/3)!" % boat_rollers_placed


func _naresh_pushing_land_side(nz: Naresh) -> bool:
	if nz == null or not is_instance_valid(nz) or naresh_wrong:
		return false
	if nz.state != Naresh.State.JOB or nz.job != "work" or nz.job_target != boat:
		return false
	return nz.job_step >= 1 and nz.global_position.x < boat.global_position.x + 0.2


func ready_hands() -> int:
	var unique_players: Array = []
	for p in braced_players:
		if p is PlayerRig and is_instance_valid(p) and not p in unique_players:
			unique_players.append(p)
	for h in boat.holders_now():
		if h is PlayerRig and is_instance_valid(h) and not h in unique_players:
			unique_players.append(h)
	var count := unique_players.size()
	var boot := get_tree().current_scene
	var nz: Naresh = boot.naresh if (boot != null and boot.get("naresh") != null) else null
	if _naresh_pushing_land_side(nz):
		count += 1
	return count


func _boat_prompt(p: PlayerRig) -> String:
	if boat.is_done:
		return ""
	if not boat_prep_ready():
		if not boat_rope_untied and not Plant.on("b11_skip_rope"):
			return "Push the boat (untie bow rope first)"
		if not boat_sand_cleared and not Plant.on("b11_skip_sand"):
			return "Push the boat (clear wet sand berm first)"
		return "Push the boat (tuck palm rollers first: %d/3)" % boat_rollers_placed
	if naresh_wrong:
		return "Push the boat (Naresh is on the sea side!)"
	var hands := ready_hands()
	var wave_tag := "BIG WAVE — HEAVE NOW!" if boat_wave_surge else "wait for big wave"
	if p in braced_players:
		if hands >= 3:
			return "HEAVE THE BOAT! (%d/3 heaves  ·  %s)" % [boat_heaves, wave_tag]
		return "Braced against hull (%d/3 ready  ·  %s)" % [hands, wave_tag]
	if hands >= 2:
		return "Brace & heave the boat (%d/3 ready  ·  %s)" % [hands, wave_tag]
	return "Brace against the boat (%d/3 ready  ·  %s)" % [hands, wave_tag]


func _on_boat_press(p: PlayerRig) -> void:
	if boat.is_done or p == null:
		return
	if not boat_prep_ready():
		_boat_rock_t = 0.45
		Sfx.play3d("creak", boat.global_position + Vector3.UP, 1.0)
		p.say(_missing_prep_line(), 4.0)
		return
	if naresh_wrong:
		attempt_heave(p)
		return
	if not p in braced_players:
		braced_players.append(p)
		Sfx.play3d("hit_wood", boat.global_position + Vector3.UP * 0.5, -5.0)
		var hands := ready_hands()
		if hands >= 3:
			if boat_wave_surge or Plant.on("b11_ignore_wave"):
				attempt_heave(p)
			else:
				p.say("All 3 braced! Wait for the big wave surge, then press E / X to heave!", 4.0)
		else:
			var boot := get_tree().current_scene
			var nz: Naresh = boot.naresh if (boot != null and boot.get("naresh") != null) else null
			if not _naresh_pushing_land_side(nz):
				p.say("Braced! Get your partner braced & tell Naresh to push (V on the boat).", 4.0)
			else:
				p.say("Braced! Waiting on your partner to brace against the hull.", 4.0)
		return
	# Already braced: pressing E / X fires heave if all 3 are ready
	if ready_hands() >= 3:
		attempt_heave(p)
	else:
		var boot := get_tree().current_scene
		var nz: Naresh = boot.naresh if (boot != null and boot.get("naresh") != null) else null
		if not _naresh_pushing_land_side(nz):
			p.say("Braced! Waiting on your partner & Naresh (V on the boat).", 3.5)
		else:
			p.say("Braced! Waiting on your partner to brace against the hull.", 3.5)


func _on_boat_hold(p: PlayerRig, dt: float) -> void:
	if boat.is_done or p == null:
		return
	boat.work_by(p, dt)
	_heave_hold_t[p] = float(_heave_hold_t.get(p, 0.0)) + dt
	if not boat_prep_ready():
		return
	if float(_heave_hold_t[p]) >= 0.25 and _heave_cd <= 0.0 and not _boat_tween_active:
		if naresh_wrong:
			attempt_heave(p)
		elif ready_hands() >= 3:
			attempt_heave(p)


func attempt_heave(p: PlayerRig = null) -> bool:
	if boat.is_done or _heave_cd > 0.0 or _boat_tween_active:
		return false
	if not boat_prep_ready():
		_boat_rock_t = 0.45
		Sfx.play3d("creak", boat.global_position + Vector3.UP, 1.0)
		if p != null:
			p.say(_missing_prep_line(), 4.0)
		return false
	var boot := get_tree().current_scene
	var nz: Naresh = boot.naresh if (boot != null and boot.get("naresh") != null) else null
	if naresh_wrong:
		_heave_cd = 2.0
		_boat_rock_t = 0.6
		Sfx.play3d("creak", boat.global_position + Vector3.UP, 2.0)
		if nz != null and is_instance_valid(nz):
			nz.say("Are you guys even pushing?!", true, 4.0)
		_tell_boat("Naresh is pushing from the sea side! Tell him again (V on the boat), whistle (Q), or head-butt him!", 4.5)
		return false
	if ready_hands() < 3:
		return false
	_heave_cd = 2.0
	var st := get_tree().get_first_node_in_group("story") as Story
	# Q2 = A: Dry-sand mistake when heaving outside the wave surge!
	if not boat_wave_surge and not Plant.on("b11_ignore_wave"):
		dry_heave_fails += 1
		_boat_rock_t = 0.55
		Sfx.play3d("creak", boat.global_position + Vector3.UP, 3.0)
		Sfx.play3d("hit_wood_heavy", boat.global_position + Vector3.UP, 3.0)
		braced_players.clear()
		for n in get_tree().get_nodes_in_group("player"):
			var pl := n as PlayerRig
			if pl != null and pl.seat == null and pl.global_position.distance_to(boat.global_position) < 5.0:
				pl._shove = Vector3(-4.2, 0.0, 0.0)
		if not Plant.on("b11_no_roller_pop"):
			_pop_one_roller(st)
		_tell_boat("Dry sand! A palm roller popped loose — pry it up, tuck it back, and wait for the big wave!", 5.5)
		return false
	# SUCCESSFUL WAVE-TIMED HEAVE (1..3)!
	boat_heaves = mini(3, boat_heaves + 1)
	if st != null:
		st.flags["boat_heaves"] = boat_heaves
	boat.amount = float(boat_heaves) / 3.0
	var from_s := _boat_slide_m
	var to_s := float(boat_heaves) * 2.0
	if _boat_tween != null and _boat_tween.is_running():
		_boat_tween.kill()
	_boat_tween_active = true
	_boat_tween = boat.create_tween()
	if Plant.on("b11_boat_floats"):
		var fixed_y := float(boat_pose_at(0.0, 0.0)["pos"].y)
		_boat_tween.tween_method(func(s: float):
			_boat_slide_m = s
			boat.position = Vector3(_boat_base.x + s, fixed_y, _boat_base.z)
			boat_body.rotation = Vector3.ZERO
		, from_s, to_s, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_boat_tween.tween_method(func(s: float): apply_boat_pose(s, 0.0), from_s, to_s, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_boat_tween.tween_callback(func(): _boat_tween_active = false)
	PlayerRig._splash(boat.global_position + Vector3(1.2, 0.4, 0.0))
	PlayerRig._splash(boat.global_position + Vector3(1.2, 0.4, -1.5))
	Sfx.play3d("hit_wood_heavy", boat.global_position + Vector3.UP, 3.0)
	Sfx.play3d("splat", boat.global_position + Vector3(1.0, 0.5, 0.0), 2.0)
	# S3: Progressive storm foreshadowing on each heave
	var sf := get_tree().get_first_node_in_group("storm_front") as StormFront
	if sf != null:
		sf.foreshadow_step(boat_heaves)
	if boat_heaves >= 3:
		_finish_boat_launch(st, nz)
		_boat_tween.tween_callback(_release_tucked_rollers)
	else:
		_tell_boat("Heave %d of 3! She slid 2 metres seaward — step up and catch the next big wave!" % boat_heaves, 4.5)
	return true


func _pop_one_roller(st: Story) -> void:
	var pop_k := -1
	for k in [2, 1, 0]:
		if boat_rollers_tucked[k]:
			pop_k = k
			break
	if pop_k < 0:
		return
	boat_rollers_tucked[pop_k] = false
	var count := 0
	for t in boat_rollers_tucked:
		if t:
			count += 1
	boat_rollers_placed = count
	if st != null:
		st.flags["boat_rollers_n"] = boat_rollers_placed
	_set_roller_slot_active(pop_k, true)
	var item: Carryable = _slot_roller[pop_k] as Carryable
	_slot_roller[pop_k] = null
	if item == null or not is_instance_valid(item):
		for r in rollers:
			if is_instance_valid(r) and r.freeze:
				item = r
				break
	if item != null and is_instance_valid(item):
		var z_off := -1.8 + float(pop_k) * 1.8
		var px := _boat_base.x - 2.8
		var pz := _boat_base.z + z_off
		item.collision_layer = Carryable.LAYER
		item.collision_mask = 1 | 2 | 8 | Carryable.LAYER | 64
		item.freeze = false
		item.sleeping = false
		item.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(18.0)), Vector3(px, Landscape.ground(px, pz) + 0.35, pz))
		item.linear_velocity = Vector3(-2.4, 2.2, 0.3)
		item.angular_velocity = Vector3(0.0, 1.4, 2.2)
		item.reset_physics_interpolation()


func _finish_boat_launch(st: Story, nz: Naresh) -> void:
	boat.is_done = true
	boat.amount = 1.0
	if st != null:
		st.flags["drum_free"] = true
	braced_players.clear()
	_set_roller_slots_active(false)
	drum.freeze = false
	drum.sleeping = false
	# S4: Sand burst around the revealed blue drum + startled sea-gulls taking flight!
	_spawn_sand_burst(_drum_at + Vector3(0, 0.25, 0))
	if not Plant.on("b11_no_gull_scatter"):
		_scatter_gulls()
	# Naresh celebrates near the drum
	if nz != null and is_instance_valid(nz):
		nz.release_quietly()
		var stand_p := _drum_at + Vector3(-2.4, 0.0, -1.2)
		stand_p.y = Landscape.ground(stand_p.x, stand_p.z)
		nz.go_quietly(stand_p, false)
		nz.say("Whoa! A full fuel drum! Told you my friend knew where it was! Roll it [G / RB] or carry it up to the van!", true, 7.0)
	_tell_boat("The boat slides into the surf! Under it: a full 40 L blue fuel drum — roll it [G / RB] or carry it up to the van!", 6.5)


func _release_tucked_rollers() -> void:
	# Unfreeze the 3 tucked rollers cleanly seaward of BoatDrum (>= 1.45 m edge-to-edge
	# clearance from _drum_at and >= 1.40 m inland of the launched hull) so grabbing or
	# barrel-rolling BoatDrum inland never bumps or snags on a roller log.
	var z_offs := [-2.0, -0.35, 2.0]
	for k in 3:
		var item: Carryable = _slot_roller[k] as Carryable
		_slot_roller[k] = null
		if item == null and k < rollers.size():
			item = rollers[k]
		if item != null and is_instance_valid(item) and item.freeze:
			var rx := _boat_base.x + 2.40
			var rz := _boat_base.z + float(z_offs[k])
			item.collision_layer = Carryable.LAYER
			item.collision_mask = 1 | 2 | 8 | Carryable.LAYER | 64
			item.freeze = false
			item.sleeping = false
			item.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(k - 1) * 10.0)), Vector3(rx, Landscape.ground(rx, rz) + 0.16, rz))
			item.linear_velocity = Vector3.ZERO
			item.angular_velocity = Vector3.ZERO
			item.reset_physics_interpolation()


func _scatter_gulls() -> void:
	gulls_scattered = true
	for tw in _gull_tweens:
		if tw != null and tw.is_running():
			tw.kill()
	_gull_tweens.clear()
	if gull_piling != null:
		Sfx.play3d("caw", gull_piling.global_position + Vector3.UP * 2.0, 2.0, 0.12, 1.35)
		Sfx.play3d("caw", gull_piling.global_position + Vector3.UP * 2.2, 0.0, 0.15, 1.52)
	var flight_targets := [
		Vector3(16.0, 12.0, -8.0),
		Vector3(19.0, 14.5, -14.0),
		Vector3(14.0, 10.5, 5.0),
	]
	for gi in boat_gulls.size():
		var g: Node3D = boat_gulls[gi]
		if not is_instance_valid(g):
			continue
		g.visible = true
		var dest: Vector3 = g.position + flight_targets[gi % flight_targets.size()]
		var tw := g.create_tween()
		tw.set_parallel(true)
		tw.tween_property(g, "position", dest, 3.2 + float(gi) * 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(g, "rotation_degrees", Vector3(-16.0, -78.0 + float(gi) * 18.0, 12.0), 0.7)
		tw.chain().tween_callback(func():
			if is_instance_valid(g):
				g.visible = false)
		_gull_tweens.append(tw)


func _fix_naresh_wrong(st: Story, nz: Naresh) -> void:
	if not naresh_wrong:
		return
	naresh_wrong = false
	if st != null:
		st.flags["n2_wrong_done"] = true
	if nz != null and is_instance_valid(nz):
		nz.say("Oh! THAT way! Right!", true, 4.5)


func on_naresh_headbutt(_p: PlayerRig, nz: Naresh) -> bool:
	if not naresh_wrong or boat.is_done or nz == null:
		return false
	var st := get_tree().get_first_node_in_group("story") as Story
	ButtFx.impact(nz.global_position + Vector3.UP * 1.1, false, "BONK!")
	Sfx.play3d("hit_soft", nz.global_position + Vector3.UP, 2.0)
	_fix_naresh_wrong(st, nz)
	return true


# --- the frame --------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	var st := get_tree().get_first_node_in_group("story") as Story
	var boot := get_tree().current_scene
	if st == null or boot == null or st.index_of("batteries") < 0:
		return
	var nz: Naresh = boot.naresh
	if not _synced:
		_synced = true
		_sync_boat(st)          # after a load: restore #11 stage/pose/rollers/safety
		_sync_store(st, boot)   # after a load: Q6=A safety reset or unpacked crate
	_n1(delta, st, nz, boot)
	_n2(delta, st, nz)
	# Spawn/reset pins the drum. After the first heave it can be lifted,
	# so never pin it again mid-drop or mid-throw.
	if Plant.on("b11_freeze_release") and not boat.is_done and drum.holders.is_empty():
		drum.freeze = true


# --- Chai brewing, stove boil-over, tasting, runaway & loading bench (#10) ------------

func _pot_total() -> int:
	var tot := 0
	for k in pot_counts.keys():
		tot += int(pot_counts[k])
	return tot


func pot_status_prompt() -> String:
	# Q3 = B: NEVER list ingredient names or counts — only physical state!
	var base := "Boiling pot"
	match tea_boil_state:
		"empty":
			base = "Boiling pot (empty)"
		"raw":
			base = "Boiling pot (unboiled — turn on the stove)"
		"heating":
			base = "Boiling pot (heating up...)"
		"ready":
			if stove_on:
				base = "Boiling pot (steaming! Turn off stove before boil-over!)"
			else:
				base = "Boiling pot (steaming hot — ready to pour!)"
		"burnt":
			base = "Boiling pot (boiled over — rinse at the sink)"
	if Plant.on("s10_pot_leaks_counts") and _pot_total() > 0:
		base += " (water:%d tea:%d)" % [int(pot_counts.get("water", 0)), int(pot_counts.get("tea", 0))]
	return base


func _pot_liquid_color() -> Color:
	if tea_boil_state == "burnt":
		return Color(0.14, 0.08, 0.05)
	var w := float(pot_counts.get("water", 0))
	var t := float(pot_counts.get("tea", 0))
	var m := float(pot_counts.get("milk", 0))
	var ch := float(pot_counts.get("chilli", 0))
	var g := float(pot_counts.get("ginger", 0))
	var col := Color(0.62, 0.78, 0.86) # clear water tint
	if m > 0.0 and t <= 0.0:
		col = Color(0.94, 0.92, 0.86)  # milky white
	elif t > 0.0 and m <= 0.0:
		col = Color(0.28, 0.13, 0.06)  # dark brewed tea
	elif t > 0.0 and m > 0.0:
		var m_ratio := clampf(m / maxf(m + t, 1.0), 0.15, 0.85)
		col = Color(0.32, 0.15, 0.07).lerp(Color(0.86, 0.72, 0.54), m_ratio)
	if g > 0.0:
		col = col.lerp(Color(0.76, 0.52, 0.22), 0.18)
	if ch > 0.0:
		col = col.lerp(Color(0.78, 0.22, 0.12), 0.28)
	if w <= 0.0 and t <= 0.0 and m <= 0.0:
		col = Color(0.82, 0.76, 0.66)  # dry spice/sugar powder bed
	return col


func _update_pot_visuals() -> void:
	if pot_liquid == null:
		return
	var total := _pot_total()
	if total <= 0 and tea_boil_state != "burnt":
		pot_liquid.visible = false
		if boil_foam != null:
			boil_foam.visible = false
		return
	pot_liquid.visible = true
	var fill := clampf(float(total) / 9.0, 0.15, 1.0)
	pot_liquid.position.y = lerpf(0.154, 0.160, fill)
	var mat := pot_liquid.material_override as StandardMaterial3D
	if mat != null:
		mat.albedo_color = _pot_liquid_color()
	if boil_foam != null:
		boil_foam.visible = (tea_boil_state == "burnt")


func _build_steam_pool() -> void:
	_steam_puffs.clear()
	for i in 8:
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		sm.albedo_color = Color(0.96, 0.96, 0.98, 0.0)
		var puff := Build.sphere(0.055, sm, Vector3.ZERO, Vector3.ONE, "SteamPuff%d" % i)
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puff.visible = false
		steam_root.add_child(puff)
		_steam_puffs.append({
			"node": puff,
			"mat": sm,
			"phase": float(i) / 8.0,
			"angle": float(i) * 2.39996,
			"rad": 0.025 + float(i % 3) * 0.022,
		})


func _clear_steam() -> void:
	for sp in _steam_puffs:
		var nd := sp["node"] as MeshInstance3D
		if nd != null:
			nd.visible = false


func _update_steam(delta: float) -> void:
	if _steam_puffs.is_empty():
		return
	var active := false
	var speed := 0.55
	var max_h := 0.52
	var base_scale := 1.0
	var base_alpha := 0.48
	var col := Color(0.96, 0.96, 0.98)
	if tea_boil_state == "ready":
		active = true
		var urgency := clampf((boil_t - BOIL_READY_S) / maxf(BOIL_OVER_S - BOIL_READY_S, 0.1), 0.0, 1.0) if stove_on else 0.0
		speed = lerpf(0.65, 1.45, urgency)
		max_h = lerpf(0.54, 0.92, urgency)
		base_scale = lerpf(1.05, 1.85, urgency)
		base_alpha = lerpf(0.50, 0.72, urgency)
	elif tea_boil_state == "heating" and stove_on and boil_t >= 2.2:
		active = true
		speed = 0.42
		max_h = 0.34
		base_scale = 0.72
		base_alpha = 0.28
	elif tea_boil_state == "burnt":
		active = true
		speed = 0.40
		max_h = 0.62
		base_scale = 1.25
		base_alpha = 0.46
		col = Color(0.28, 0.25, 0.24)
	if not active:
		_clear_steam()
		return
	for sp in _steam_puffs:
		var ph := fmod(float(sp["phase"]) + delta * speed, 1.0)
		sp["phase"] = ph
		var nd := sp["node"] as MeshInstance3D
		var mat := sp["mat"] as StandardMaterial3D
		var ang: float = float(sp["angle"]) + ph * 1.4
		var r: float = float(sp["rad"]) * (1.0 + ph * 1.6)
		nd.visible = true
		nd.position = Vector3(cos(ang) * r, ph * max_h, sin(ang) * r)
		var sc := base_scale * lerpf(0.55, 1.65, ph)
		nd.scale = Vector3(sc, sc * 0.85, sc)
		var a := base_alpha * sin(ph * PI)
		mat.albedo_color = Color(col.r, col.g, col.b, a)


func _tell_inside(text: String, secs := 4.5) -> void:
	for n in get_tree().get_nodes_in_group("player"):
		var p := n as PlayerRig
		if p != null and (inside(p) or p.global_position.distance_to(store.global_position) < 9.0):
			p.say(text, secs)


func add_ingredient(id: String, p: PlayerRig) -> void:
	if not INGREDIENT_INFO.has(id):
		return
	if tea_boil_state == "burnt":
		p.say("The pot boiled over and scorched. Rinse it at the sink first!", 3.0)
		Sfx.play_ui("ui_error", -10.0)
		return
	pot_counts[id] = int(pot_counts.get(id, 0)) + 1
	if tea_boil_state in ["empty", "ready"]:
		tea_boil_state = "heating" if stove_on else "raw"
		boil_t = 0.0
		_boil_announced = false
	var info: Dictionary = INGREDIENT_INFO[id]
	if bool(info.get("liquid", false)):
		Sfx.play3d("pour_glug", tea_pot.global_position, -4.0)
	else:
		Sfx.play3d("tick", tea_pot.global_position, -4.0)
	# Q3 = B: toast ONLY what was just added — NEVER list running pot totals!
	p.say("Added 1 %s of %s to the pot." % [String(info["unit"]), String(info["name"])], 2.0)
	_update_pot_visuals()


func toggle_stove(p: PlayerRig) -> void:
	stove_on = not stove_on
	if burner_glow != null:
		burner_glow.visible = stove_on
	Sfx.play3d("click", tea_stove.global_position, -2.0)
	if stove_on:
		if tea_boil_state == "burnt":
			p.say("The pot is scorched — rinse it at the sink first!", 2.5)
		elif _pot_total() == 0:
			p.say("Stove lit, but the pot is empty.", 2.0)
		elif tea_boil_state == "raw":
			tea_boil_state = "heating"
			p.say("Stove on — heating the chai.", 2.0)
		else:
			p.say("Stove on.", 1.5)
	else:
		if tea_boil_state == "ready":
			p.say("Stove off — chai is steaming hot and ready to pour!", 2.5)
		else:
			p.say("Stove off.", 1.5)


func _update_stove(delta: float) -> void:
	if stove_on and _pot_total() > 0 and tea_boil_state != "burnt":
		boil_t += delta
		if boil_t >= BOIL_OVER_S and not Plant.on("s10_no_boilover"):
			# Q2 = B: BOIL OVER past 11 s ruins the batch!
			tea_boil_state = "burnt"
			stove_on = false
			if burner_glow != null:
				burner_glow.visible = false
			boil_overs += 1
			_update_pot_visuals()
			Sfx.play3d("splat", tea_pot.global_position, 2.0)
			Sfx.play3d("gurgle", tea_pot.global_position, 2.0)
			Sfx.play3d("sand_brush", tea_pot.global_position, 2.0)
			_tell_inside("WHOOSH! The pot boiled over and burnt — rinse it at the sink and start fresh!", 5.0)
		elif boil_t >= BOIL_READY_S:
			if tea_boil_state != "ready":
				tea_boil_state = "ready"
				if not _boil_announced:
					_boil_announced = true
					Sfx.play3d("gurgle", tea_pot.global_position, -2.0)
					_tell_inside("The chai is steaming hot! Turn off the stove before it boils over!", 4.5)
		else:
			tea_boil_state = "heating"
	_update_steam(delta)


func rinse_pot(p: PlayerRig) -> void:
	for k in pot_counts.keys():
		pot_counts[k] = 0
	boil_t = 0.0
	_boil_announced = false
	tea_boil_state = "empty"
	stove_on = false
	if burner_glow != null:
		burner_glow.visible = false
	if boil_foam != null:
		boil_foam.visible = false
	if pot_liquid != null:
		pot_liquid.visible = false
	_clear_steam()
	rinses += 1
	Sfx.play3d("pour_glug", tea_sink.global_position, -2.0)
	Sfx.play3d("splat", tea_sink.global_position, -8.0)
	p.say("Pot rinsed clean.", 2.0)


func _cleanup_old_cups(max_keep := 2) -> void:
	var alive: Array[Carryable] = []
	for c in _tea_cups_spawned:
		if is_instance_valid(c) and not c.is_queued_for_deletion():
			alive.append(c)
	_tea_cups_spawned = alive
	var unheld: Array[Carryable] = []
	for c in _tea_cups_spawned:
		if c.holders.is_empty():
			unheld.append(c)
	while unheld.size() > max_keep:
		var old := unheld.pop_front() as Carryable
		_tea_cups_spawned.erase(old)
		old.queue_free()


func pour_cup(p: PlayerRig) -> void:
	if p == null or p.held != null:
		return
	if _pot_total() == 0 and tea_boil_state != "burnt":
		p.say("The pot is empty — add ingredients from the shelves first.", 2.5)
		return
	if tea_boil_state == "burnt":
		p.say("The pot boiled over and burnt — rinse it at the sink first!", 2.5)
		return
	_cleanup_old_cups(1)
	var cup := Carryable.new()
	_cup_seq += 1
	cup.name = "TeaCup" if _cup_seq == 1 else "TeaCup_%d" % _cup_seq
	cup.item_name = "cup of chai"
	cup.kind = "tea_cup"
	cup.two_handed = false
	cup.mass = 0.4
	var col := _pot_liquid_color()
	var cup_mat := ToonMat.make(Color(0.95, 0.91, 0.82), 0.008)
	var liq_m := StandardMaterial3D.new()
	liq_m.albedo_color = col
	liq_m.roughness = 0.25
	cup.add_child(Build.cyl(0.056, 0.105, cup_mat, Vector3(0, 0.0525, 0), Vector3.ZERO, 12, "CupBody"))
	cup.add_child(Build.box(Vector3(0.036, 0.055, 0.018), cup_mat, Vector3(0.062, 0.056, 0), Vector3.ZERO, "CupHandle"))
	cup.add_child(Build.cyl(0.049, 0.014, liq_m, Vector3(0, 0.098, 0), Vector3.ZERO, 12, "CupLiquid"))
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.06
	sh.height = 0.11
	cs.shape = sh
	cs.position = Vector3(0, 0.055, 0)
	cup.add_child(cs)
	cup.set_meta("tea_counts", pot_counts.duplicate())
	cup.set_meta("tea_boil_state", tea_boil_state)
	cup.set_meta("tea_color", col)
	var root := get_tree().get_first_node_in_group("world_root")
	(root if root != null else get_tree().current_scene).add_child(cup)
	cup.global_position = tea_cups.global_position + Vector3(0, 0.16, 0)
	cup.reset_physics_interpolation()
	_tea_cups_spawned.append(cup)
	p.pick_up(cup)
	Sfx.play3d("pour_glug", tea_cups.global_position, -3.0)
	p.say("Poured a cup of tea. Pass it to Naresh through the barred window.", 2.5)


func _on_window_talk(p: PlayerRig) -> void:
	var boot := get_tree().current_scene
	var nz: Naresh = boot.naresh if (boot != null and boot.get("naresh") != null) else null
	if tea_phase == "need_tea":
		if nz != null and is_instance_valid(nz):
			nz.say("Two spoons of sugar — NOT salt! — and one pinch of ginger. Boil it hot and pass it through the window!", true, 6.0)
		else:
			p.say("Naresh wants two spoons of sugar (NOT salt!) and one pinch of ginger, boiled hot.", 4.5)
	elif tea_phase in ["runaway", "returning"]:
		p.say("Naresh ran off! Whistle [Q / L3] to call him back.", 3.5)
	elif tea_phase == "tasting":
		p.say("Naresh is tasting the chai...", 2.0)
	else:
		p.say("The barred serving window looks straight out onto the promenade.", 3.5)


func serve_tea(p: PlayerRig) -> void:
	if p == null or p.held == null or p.held.kind != "tea_cup":
		return
	if tea_phase in ["runaway", "returning"]:
		p.say("Naresh ran off! Whistle [Q / L3] to call him back.", 3.0)
		return
	if tea_phase != "need_tea":
		return
	var boot := get_tree().current_scene
	var nz: Naresh = boot.naresh if (boot != null and boot.get("naresh") != null) else null
	if nz == null or not is_instance_valid(nz) or nz.global_position.distance_to(_poi_win_out) > 3.5:
		p.say("Wait for Naresh to reach the serving window.", 2.5)
		return
	var cup := p.held
	_taste_counts = (cup.get_meta("tea_counts", {}) as Dictionary).duplicate()
	_taste_boil = String(cup.get_meta("tea_boil_state", "raw"))
	var col: Color = cup.get_meta("tea_color", Color(0.66, 0.42, 0.22))
	p.drop_held()
	_tea_cups_spawned.erase(cup)
	cup.queue_free()
	tea_phase = "tasting"
	_taste_t = TASTE_DELAY_S
	nz.start_sip(1.5, col)
	served_cup = nz.sip_cup
	Sfx.play3d("glass", tea_window.global_position, -2.0)
	nz.say("Ooh, let me try a sip...", true, 2.0)


## Q1 = A: any ingredient addition order works as long as final counts match & boiled ready!
func evaluate_tea(counts: Dictionary, boil_state: String) -> Dictionary:
	if Plant.on("s10_any_tea_wins"):
		return {"ok": true, "verdict": "perfect", "line": ""}
	if int(counts.get("salt", 0)) > 0:
		return {"ok": false, "verdict": "salt", "line": "BLARGH!! That's SALT, not sugar! Are you trying to pickle me?! I'm out of here!"}
	if int(counts.get("chilli", 0)) > 0:
		return {"ok": false, "verdict": "chilli", "line": "AAAH! MY TONGUE! That's CHILLI, not ginger! I need sea breeze!"}
	if boil_state != "ready" and not Plant.on("s10_ignore_boil"):
		return {"ok": false, "verdict": "unboiled", "line": "Yuck — it's cold and raw! Boil it on the stove till it steams! I can't drink this!"}
	if int(counts.get("water", 0)) != 2:
		return {"ok": false, "verdict": "water", "line": "Ugh, the water's all wrong! The card says TWO measures of water! I'm walking off!"}
	if int(counts.get("tea", 0)) != 2:
		return {"ok": false, "verdict": "tea", "line": "Blegh — wrong amount of Assam tea! Check the wall card: TWO scoops!"}
	if int(counts.get("milk", 0)) != 2:
		return {"ok": false, "verdict": "milk", "line": "Ew, the milk's completely off! TWO measures of milk! Call me when it's proper!"}
	if int(counts.get("sugar", 0)) != 2:
		return {"ok": false, "verdict": "sugar", "line": "Way off on the sugar! I asked for TWO spoons of sugar! I'm out!"}
	if int(counts.get("ginger", 0)) != 1:
		return {"ok": false, "verdict": "ginger", "line": "Wrong ginger! ONE pinch of ginger — no more, no less! I'm sulking over there!"}
	return {"ok": true, "verdict": "perfect", "line": ""}


func _finish_taste(st: Story, nz: Naresh) -> void:
	served_cup = null
	var res := evaluate_tea(_taste_counts, _taste_boil)
	if bool(res["ok"]):
		last_tea_verdict = "perfect"
		tea_phase = "done"
		st.flags["n1_tea_done"] = true
		Sfx.play3d("ui_ok", tea_window.global_position, 2.0)
		Sfx.play3d("bong", tea_window.global_position, -4.0)
		if not Plant.on("s10_no_full_lift"):
			shutter_max_lift = SHUTTER_FULL
		if nz != null and is_instance_valid(nz):
			nz.say("OH! Now THAT'S proper Bessi chai! Best cup all week! Stand back — I've got the shutter!", true, 7.0)
			nz.start_hold_quietly(handle)
	else:
		bad_tea_count += 1
		last_tea_verdict = String(res["verdict"])
		tea_phase = "runaway"
		Sfx.play3d("gasp", tea_window.global_position, 2.0)
		Sfx.play3d("splat", tea_window.global_position, -4.0)
		if nz != null and is_instance_valid(nz):
			nz.say(String(res["line"]), true, 6.0)
			if not Plant.on("s10_no_runaway"):
				nz.go_quietly(_poi_runaway, true)
		_tell_inside("Naresh ran off! Whistle [Q / L3] to call him back.", 5.0)


func on_player_whistle(p: PlayerRig) -> bool:
	if tea_phase == "runaway" and not Plant.on("s10_whistle_ignored"):
		whistle_recalls += 1
		tea_phase = "returning"
		var boot := get_tree().current_scene
		var nz: Naresh = boot.naresh if (boot != null and boot.get("naresh") != null) else null
		if nz != null and is_instance_valid(nz):
			nz.last_whistle_react_ms = GameClock.ms()
			nz.say("Okay, okay, I'm coming back! Taste it before you hand it over!", true, 5.5)
			nz.go_quietly(_poi_win_out, true)
		return true
	if naresh_wrong and not boat.is_done and p != null:
		var boot2 := get_tree().current_scene
		var nz2: Naresh = boot2.naresh if (boot2 != null and boot2.get("naresh") != null) else null
		var st := get_tree().get_first_node_in_group("story") as Story
		if nz2 != null and is_instance_valid(nz2) and p.global_position.distance_to(nz2.global_position) <= 12.0:
			nz2.last_whistle_react_ms = GameClock.ms()
			_fix_naresh_wrong(st, nz2)
			return true
	return false


func block_naresh_command(nz: Naresh, _id: String, _target: Node) -> bool:
	if tea_phase not in ["need_tea", "tasting", "runaway", "returning"]:
		return false
	match tea_phase:
		"runaway":
			nz.say("Not coming back till you whistle!", true, 4.0)
		"returning":
			nz.say("Coming, coming! Meet me at the window!", true, 3.5)
		"tasting":
			nz.say("Hang on, let me taste this first!", true, 3.0)
		"need_tea":
			nz.say("No deal! Make me my chai first — two sugar, one ginger!", true, 4.5)
	return true


func _on_shutter_headbutt(p: PlayerRig) -> void:
	shutter_bangs += 1
	_shutter_rattle_t = 0.45
	Sfx.play3d("bang", shutter.global_position + Vector3.UP, 6.0)
	Sfx.play3d("hit_metal_heavy", shutter.global_position + Vector3.UP, 5.0)
	ButtFx.impact(shutter.global_position + Vector3(0, 1.15, 0), true, "CLANG!")
	if p != null:
		var back := p.head.global_transform.basis.z
		back.y = 0.0
		if back.length() > 0.01:
			p._shove = back.normalized() * 3.2
		p.dazed_t = 0.55
	var boot := get_tree().current_scene
	var nz: Naresh = boot.naresh if (boot != null and boot.get("naresh") != null) else null
	if nz != null and is_instance_valid(nz) and tea_phase in ["need_tea", "runaway", "returning"]:
		if tea_phase == "runaway":
			nz.say("Not coming back till you whistle!", true, 4.0)
		elif nz.global_position.distance_to(shutter.global_position) < 12.0:
			nz.say("Nice try! Tea first, then I lift!", true, 4.0)


func _on_bench_interact(p: PlayerRig) -> void:
	var st := get_tree().get_first_node_in_group("story") as Story
	var boot := get_tree().current_scene
	if st == null or boot == null:
		return
	if st.flags.has("batteries_got"):
		p.say("Fresh batteries already loaded into both torches.", 2.5)
		return
	if box != null and is_instance_valid(box) and not inside(box) and box.global_position.distance_to(battery_bench.global_position) <= 3.5:
		if not Plant.on("s10_no_bench_finish"):
			_finish_batteries(st, boot)
	else:
		p.say("Bring the heavy battery crate out here and set it on this bench.", 3.5)


func _set_crate_unpacked(unpacked: bool) -> void:
	if _crate_lid != null:
		if unpacked:
			_crate_lid.position = Vector3(-0.24, 0.54, 0.0)
			_crate_lid.rotation_degrees = Vector3(0.0, 0.0, 56.0)
		else:
			_crate_lid.position = Vector3(0.0, 0.435, 0.0)
			_crate_lid.rotation_degrees = Vector3.ZERO
	if _crate_cells != null:
		_crate_cells.visible = unpacked
	if box != null and is_instance_valid(box):
		if unpacked:
			box.set_meta("prompt", "Unpacked torch battery crate")
			box.set_meta("prompt_fn", func(_p) -> String: return "")
			box.set_meta("blocked_fn", func() -> String: return "Unpacked torch battery crate")
		else:
			box._refresh_prompt()


func _finish_batteries(st: Story, boot) -> void:
	if st.flags.has("batteries_got"):
		return
	st.flags["batteries_got"] = true
	tea_phase = "done"
	for h in box.holders.duplicate():
		h.drop_held()
	box.global_position = _bench_drop_at
	box.rotation = Vector3.ZERO
	box.linear_velocity = Vector3.ZERO
	box.angular_velocity = Vector3.ZERO
	box.freeze = true
	box.reset_physics_interpolation()
	_set_crate_unpacked(true)
	Sfx.play3d("ui_ok", battery_bench.global_position + Vector3.UP, 2.0)
	Sfx.play3d("bong", battery_bench.global_position + Vector3.UP, -4.0)
	for n in get_tree().get_nodes_in_group("player"):
		var p := n as PlayerRig
		p.flashlight_seconds = 600.0
		p.say("Fresh batteries loaded into both torches — plenty for the dark road ahead!", 6.0)
	var nz: Naresh = boot.naresh if boot.get("naresh") != null else null
	if nz != null and is_instance_valid(nz) and boot.players.size() > 0:
		nz.follow_quietly(boot.players[0])


func _n1(delta: float, st: Story, nz: Naresh, boot) -> void:
	# Stove boil & boil-over timer + rising steam
	_update_stove(delta)

	# Shutter rattle animation after a head-butt clang
	if _shutter_rattle_t > 0.0:
		_shutter_rattle_t = maxf(0.0, _shutter_rattle_t - delta)
		if _shutter_rattle_t > 0.0:
			shutter.position.x = _shutter_base_x + sin(_shutter_rattle_t * 68.0) * 0.032 * (_shutter_rattle_t / 0.45)
		else:
			shutter.position.x = _shutter_base_x

	# Loading bench auto-unpack once the heavy crate is brought outside right to the bench
	if not st.flags.has("batteries_got") and not Plant.on("s10_no_bench_finish") \
			and box != null and is_instance_valid(box) and not inside(box) \
			and box.global_position.distance_to(battery_bench.global_position) < 2.4:
		_finish_batteries(st, boot)

	if nz == null or not is_instance_valid(nz):
		return

	# Keep Naresh focused on the chai puzzle (no random acts interrupting mid-order)
	if tea_phase in ["need_tea", "tasting", "runaway", "returning"]:
		nz.act_t = maxf(nz.act_t, 30.0)

	# Tasting timer
	if tea_phase == "tasting":
		nz._face(store.global_position + Vector3(0.0, 0.0, 2.10), delta)
		_taste_t -= delta
		if _taste_t <= 0.0:
			_finish_taste(st, nz)
		return

	# Returning from runaway after whistle recall
	if tea_phase == "returning":
		if Vector2(nz.global_position.x - _poi_win_out.x, nz.global_position.z - _poi_win_out.z).length() < 0.55:
			nz.release_quietly()
			nz._face(store.global_position + Vector3(0.0, 0.0, 2.10), 1.0)
			tea_phase = "need_tea"
		return

	# Waiting at barred serving window: keep facing -X toward players inside
	if tea_phase == "need_tea":
		if nz.state == Naresh.State.WAIT and Vector2(nz.global_position.x - _poi_win_out.x, nz.global_position.z - _poi_win_out.z).length() < 2.2:
			nz._face(store.global_position + Vector3(0.0, 0.0, 2.10), delta)
		return

	# Quiet slip & shut-in once both players are inside while Naresh holds shutter at crouch height
	if tea_phase != "idle" or st.flags.has("n1_slip"):
		return
	var holding := nz.state == Naresh.State.JOB and nz.job == "hold" and nz.job_target == handle \
		and shutter_max_lift <= SHUTTER_CROUCH + 0.01 and handle.amount >= 0.98
	var both_in := true
	for n in get_tree().get_nodes_in_group("player"):
		both_in = both_in and inside(n as Node3D)
	if holding and both_in:
		_slip_t += delta
		if _slip_t >= SLIP_AFTER:
			_slip_t = 0.0
			st.flags["n1_slip"] = true
			tea_phase = "need_tea"
			handle.close_s = 0.45
			nz.release_quietly()
			nz.go_quietly(_poi_win_out, false)
			Sfx.play3d("bang", shutter.global_position + Vector3.UP, 6.0)
			Sfx.play3d("hit_metal_heavy", shutter.global_position + Vector3.UP, 4.0)
			nz.say("Oops! My friend was telling me something... hey, I smell tea leaves! Make me a proper chai — two spoons of sugar (NOT salt!) and one pinch of ginger — and I'll haul this shutter all the way up!", true, 7.5)
	else:
		_slip_t = 0.0


func _n2(delta: float, st: Story, nz: Naresh) -> void:
	_heave_cd = maxf(0.0, _heave_cd - delta)
	_wave_call_cd = maxf(0.0, _wave_call_cd - delta)
	_boat_rock_t = maxf(0.0, _boat_rock_t - delta)

	# 1. Ocean wave surge window (synced 1:1 with Bessi._surf_t, exact 3.00 s of 8.0 s cycle)
	var bessi := get_tree().get_first_node_in_group("bessi") as Bessi
	var surf_t: float = bessi._surf_t if bessi != null else _boat_local_surf_t
	_boat_local_surf_t += delta
	var phase := surf_t * TAU / Bessi.SURF_PERIOD + BOAT_Z * 0.022
	var sin_v := sin(phase)
	boat_wave_surge = (sin_v >= BOAT_WAVE_SURGE_SIN)
	if _surge_foam_mat != null:
		_surge_foam_mat.set_shader_parameter("surf_time", surf_t)
		_surge_foam_mat.set_shader_parameter("surge_on", 1.0 if boat_wave_surge else 0.0)

	# 2. Gull wing flapping while startled gulls are flying away
	if gulls_scattered:
		_gull_flap_t += delta
		var flap := sin(_gull_flap_t * 22.0) * 42.0
		for gi in boat_gulls.size():
			var g: Node3D = boat_gulls[gi]
			if is_instance_valid(g) and g.visible:
				var wl := g.get_node_or_null("WingL") as Node3D
				var wr := g.get_node_or_null("WingR") as Node3D
				if wl != null:
					wl.rotation_degrees.z = -55.0 + flap
				if wr != null:
					wr.rotation_degrees.z = 55.0 - flap

	# 3. Stage 3: track litres poured from BoatDrum into the van -> completes "drum" & arms storm!
	if drum != null and is_instance_valid(drum):
		drum_poured_l = maxf(drum_poured_l, FuelDrum.DRUM_L - drum.litres)
	if st.flags.has("drum_free") and not boat_van_fuelled:
		if drum_poured_l >= 20.0 or Plant.on("b11_no_fuel_gate"):
			boat_van_fuelled = true
			st.flags["boat_van_fuelled"] = true
			for n in get_tree().get_nodes_in_group("player"):
				(n as PlayerRig).say("Tank's fuelled for the coast road! Look back over the hills...", 6.0)

	# 4. Stage 1 & Stage 2 active loop while boat is not yet launched
	if boat.is_done:
		naresh_wrong = false
		boat_pry_held_by.clear()
		braced_players.clear()
		_prev_sin_v = sin_v
		_was_wave_surge = boat_wave_surge
		return

	# Sync pry-beam holders & tap-to-wedge detection
	var cur_pry_holders: Array = []
	if pry_beam != null:
		for h in pry_beam.holders_now():
			if is_instance_valid(h):
				cur_pry_holders.append(h)
	boat_pry_held_by = cur_pry_holders
	for p_key in _pry_press_t.keys():
		if not is_instance_valid(p_key):
			_pry_press_t.erase(p_key)
		elif not p_key in boat_pry_held_by:
			if float(_pry_press_t[p_key]) < 0.35:
				set_pry_wedged(not boat_pry_wedged, p_key as PlayerRig)
			_pry_press_t.erase(p_key)

	var pried := is_boat_pried()
	if pried and not _was_pried:
		Sfx.play3d("creak", boat.global_position + Vector3.UP * 0.5, 0.0)
	_was_pried = pried
	if pry_pivot != null:
		var want_piv := deg_to_rad(9.5) if pried else deg_to_rad(-6.5)
		pry_pivot.rotation.z = lerpf(pry_pivot.rotation.z, want_piv, clampf(delta * 8.0, 0.0, 1.0))
	if not _boat_tween_active:
		var want_pry := 9.5 if pried else (2.0 if (boat_rollers_placed >= 3 and boat_heaves == 0) else 0.0)
		_boat_pry_deg = lerpf(_boat_pry_deg, want_pry, clampf(delta * 7.0, 0.0, 1.0))
		apply_boat_pose(_boat_slide_m, _boat_pry_deg)
		if _boat_rock_t > 0.0:
			boat_body.rotation.x += sin(_boat_rock_t * 36.0) * 0.045 * (_boat_rock_t / 0.55)

	# Clean up braced players & heave hold timers
	var kept_braced: Array = []
	for bp in braced_players:
		if bp is PlayerRig and is_instance_valid(bp):
			var pl := bp as PlayerRig
			var hd := Vector2(pl.global_position.x - boat.global_position.x, pl.global_position.z - boat.global_position.z).length()
			if pl.seat == null and pl.knocked_t <= 0.0 and pl.dazed_t <= 0.0 and pl.held == null and hd <= 4.6:
				kept_braced.append(pl)
	braced_players = kept_braced
	var cur_boat_holders := boat.holders_now()
	for hk in _heave_hold_t.keys():
		if not is_instance_valid(hk) or not hk in cur_boat_holders:
			_heave_hold_t.erase(hk)

	# Naresh wrong-side gag, sea-side splash & wave call-outs
	if nz != null and is_instance_valid(nz):
		var on_boat := nz.state == Naresh.State.JOB and nz.job == "work" and nz.job_target == boat
		if on_boat and not st.flags.has("n2_wrong_done") and _wrong_at < 0 and not Plant.on("b11_no_wrong_side"):
			naresh_wrong = true
			_wrong_at = nz.commands_given
			nz.say("Pushing! Is it moving? It's not moving.")
		elif naresh_wrong and nz.commands_given > _wrong_at:
			_fix_naresh_wrong(st, nz)

		if not boat_wave_surge:
			_naresh_splashed_this_surge = false
		elif naresh_wrong and nz.global_position.x > boat.global_position.x + 1.0 \
				and not _naresh_splashed_this_surge and not Plant.on("b11_no_naresh_splash"):
			_naresh_splashed_this_surge = true
			naresh_splashes += 1
			PlayerRig._splash(nz.global_position + Vector3(0, 0.5, 0))
			Sfx.play3d("splat", nz.global_position + Vector3.UP * 0.5, 2.0)
			Sfx.play3d("squelch", nz.global_position + Vector3.UP * 0.3, 0.0)
			nz.velocity += Vector3(2.2, 1.5, 0.0)
			nz.say("Pffft! Salty! Are you guys even pushing?!", true, 4.5)

		if boat_prep_ready() and not naresh_wrong:
			if _prev_sin_v < 0.15 and sin_v >= 0.15 and _wave_call_cd <= 0.0:
				_wave_call_cd = 14.0
				if nz.global_position.distance_to(boat.global_position) < 18.0:
					nz.say("Big wave coming — brace up!", false, 3.0)
			if boat_wave_surge and not _was_wave_surge:
				Sfx.play3d("sea_rumble_far", boat.global_position + Vector3(4.0, 0.5, 0.0), -6.0)
				if ready_hands() >= 3:
					nz.say("NOW! Heave!", false, 2.5)
	_prev_sin_v = sin_v
	_was_wave_surge = boat_wave_surge


## Q6 = A: Restore Puzzle #11 state cleanly after load (rope, sand berm, tucked rollers,
## heaves, terrain-hugging pose, gulls, van fuel flag, and anti-clipping boat safety).
func _sync_boat(st: Story) -> void:
	if st == null:
		return
	var free := st.flags.has("drum_free")
	boat_rope_untied = st.flags.has("boat_rope_untied") or free
	boat_sand_cleared = st.flags.has("boat_sand_cleared") or free
	boat_rollers_placed = 3 if free else clampi(int(st.flags.get("boat_rollers_n", 0)), 0, 3)
	boat_heaves = 3 if free else clampi(int(st.flags.get("boat_heaves", 0)), 0, 3)
	if boat_heaves >= 3:
		free = true
	boat_van_fuelled = st.flags.has("boat_van_fuelled")
	gulls_scattered = free
	boat_pry_wedged = false
	boat_pry_held_by.clear()
	braced_players.clear()
	_pry_press_t.clear()
	_heave_hold_t.clear()
	_heave_cd = 0.0
	_boat_rock_t = 0.0
	_boat_tween_active = false
	if _boat_tween != null and _boat_tween.is_running():
		_boat_tween.kill()
	if _wedge_tween != null and _wedge_tween.is_running():
		_wedge_tween.kill()

	# Rope visual & interactable
	if bow_rope_taut != null:
		bow_rope_taut.visible = not boat_rope_untied
	if bow_rope_loose != null:
		bow_rope_loose.visible = boat_rope_untied
	if bow_rope != null:
		var ra := bow_rope.get_node_or_null("BowRopeArea") as Area3D
		if ra != null:
			ra.collision_layer = 0 if boat_rope_untied else 4
			ra.monitorable = not boat_rope_untied

	# Sand berm visual & colliders
	if sand_berm != null:
		sand_berm.visible = not boat_sand_cleared
		sand_berm.collision_layer = 0 if boat_sand_cleared else 1
		for c in sand_berm.get_children():
			if c is CollisionShape3D:
				(c as CollisionShape3D).disabled = boat_sand_cleared
		var ba := sand_berm.get_node_or_null("SandBermArea") as Area3D
		if ba != null:
			ba.collision_layer = 0 if boat_sand_cleared else 4
			ba.monitorable = not boat_sand_cleared

	# Pry-beam & wedge
	if pry_pivot != null:
		pry_pivot.rotation.z = deg_to_rad(-6.5)
	if pry_wedge != null:
		pry_wedge.transform = _wedge_rest_xf

	# Rollers & slots
	_slot_roller = [null, null, null]
	if free:
		boat_rollers_tucked = [true, true, true]
		_set_roller_slots_active(false)
		for r in rollers:
			if is_instance_valid(r) and r.stowed_in == null:
				r.collision_layer = Carryable.LAYER
				r.collision_mask = 1 | 2 | 8 | Carryable.LAYER | 64
				r.freeze = false
	else:
		for si in 3:
			if si < boat_rollers_placed and si < rollers.size():
				boat_rollers_tucked[si] = true
				_slot_roller[si] = rollers[si]
				_snap_roller_in_slot(si, rollers[si])
				_set_roller_slot_active(si, false)
			else:
				boat_rollers_tucked[si] = false
				_set_roller_slot_active(si, true)
				if si < rollers.size() and is_instance_valid(rollers[si]) and rollers[si].stowed_in == null:
					rollers[si].collision_layer = Carryable.LAYER
					rollers[si].collision_mask = 1 | 2 | 8 | Carryable.LAYER | 64
					rollers[si].freeze = false

	# Boat pose & drum
	boat.amount = 1.0 if free else float(boat_heaves) / 3.0
	boat.is_done = free
	var settle_pry := 2.0 if (not free and boat_rollers_placed >= 3 and boat_heaves == 0) else 0.0
	apply_boat_pose(float(boat_heaves) * 2.0, settle_pry)
	if free and drum.stowed_in == null:
		drum.freeze = false
	if drum != null and is_instance_valid(drum):
		drum_poured_l = maxf(drum_poured_l, FuelDrum.DRUM_L - drum.litres)

	# Gulls
	for gi in boat_gulls.size():
		var g: Node3D = boat_gulls[gi]
		if is_instance_valid(g):
			g.visible = not gulls_scattered

	# Anti-clipping safety: if any player or Naresh reloaded inside/on top of the boat AABB,
	# move them cleanly 3.0 m inland on the sand facing the boat.
	var boat_aabb := AABB(boat.global_position - Vector3(1.65, 0.5, 3.4), Vector3(3.3, 2.6, 6.8))
	var boot := get_tree().current_scene
	if boot != null and boot.get("players") != null:
		for i in boot.players.size():
			var pl: PlayerRig = boot.players[i]
			if pl != null and pl.seat == null and boat_aabb.has_point(pl.global_position + Vector3.UP * 0.5):
				var sx := boat.global_position.x - 3.2
				var sz := boat.global_position.z + (-1.0 if i == 0 else 1.0)
				pl.global_position = Vector3(sx, Landscape.ground(sx, sz) + 0.1, sz)
				pl.yaw = -PI * 0.5
				pl.rotation.y = pl.yaw
				pl.velocity = Vector3.ZERO
				pl.reset_physics_interpolation()
		var nz: Naresh = boot.naresh if boot.get("naresh") != null else null
		if nz != null and is_instance_valid(nz) and not nz.sitting and nz.state != Naresh.State.SEATED \
				and boat_aabb.has_point(nz.global_position + Vector3.UP * 0.5):
			var nsx := boat.global_position.x - 3.6
			var nsz := boat.global_position.z
			nz.global_position = Vector3(nsx, Landscape.ground(nsx, nsz) + 0.1, nsz)
			nz.yaw = -PI * 0.5
			nz.rotation.y = nz.yaw
			nz.velocity = Vector3.ZERO
			nz.reset_physics_interpolation()


func _reset_tea_state() -> void:
	for k in pot_counts.keys():
		pot_counts[k] = 0
	stove_on = false
	boil_t = 0.0
	tea_boil_state = "empty"
	_boil_announced = false
	_taste_t = -1.0
	_taste_counts = {}
	_taste_boil = ""
	served_cup = null
	_shutter_rattle_t = 0.0
	if shutter != null:
		shutter.position.x = _shutter_base_x
	if burner_glow != null:
		burner_glow.visible = false
	if boil_foam != null:
		boil_foam.visible = false
	if pot_liquid != null:
		pot_liquid.visible = false
	_clear_steam()
	for c in _tea_cups_spawned:
		if is_instance_valid(c):
			for h in c.holders.duplicate():
				h.drop_held()
			c.queue_free()
	_tea_cups_spawned.clear()


## Q6 = A: Reloading a save made while shut inside cleanly places players outside
## store_door, shutter closed, Naresh outside following P1, and resets the shut-in.
func _sync_store(st: Story, boot) -> void:
	if st == null or boot == null:
		return
	if st.flags.has("batteries_got"):
		tea_phase = "done"
		shutter_max_lift = SHUTTER_FULL
		_reset_tea_state()
		for h in box.holders.duplicate():
			h.drop_held()
		box.global_position = _bench_drop_at
		box.rotation = Vector3.ZERO
		box.linear_velocity = Vector3.ZERO
		box.angular_velocity = Vector3.ZERO
		box.freeze = true
		box.reset_physics_interpolation()
		_set_crate_unpacked(true)
	elif st.flags.has("n1_slip") and not Plant.on("s10_reload_trapped"):
		st.flags.erase("n1_slip")
		st.flags.erase("n1_tea_done")
		_slip_t = 0.0
		tea_phase = "idle"
		shutter_max_lift = SHUTTER_CROUCH
		_reset_tea_state()
		handle.amount = 0.0
		if handle.on_amount.is_valid():
			handle.on_amount.call(0.0)
		for h in box.holders.duplicate():
			h.drop_held()
		box.global_position = _box_at
		box.rotation = Vector3.ZERO
		box.linear_velocity = Vector3.ZERO
		box.angular_velocity = Vector3.ZERO
		box.freeze = false
		box.reset_physics_interpolation()
		_set_crate_unpacked(false)
		for i in boot.players.size():
			var p: PlayerRig = boot.players[i]
			if inside(p):
				var z_off := -1.0 if i == 0 else 1.0
				p.global_position = _poi_door + Vector3(3.0, 0.1, z_off)
				p.yaw = PI * 0.5
				p.pitch = 0.0
				p.velocity = Vector3.ZERO
				p.reset_physics_interpolation()
		var nz: Naresh = boot.naresh if boot.get("naresh") != null else null
		if nz != null and is_instance_valid(nz) and boot.players.size() > 0:
			nz.global_position = _poi_door + Vector3(3.5, 0.1, 0.0)
			nz.yaw = PI * 0.5
			nz.rotation.y = PI * 0.5
			nz.velocity = Vector3.ZERO
			nz.follow_quietly(boot.players[0])
			nz.reset_physics_interpolation()


func after_load(st: Story) -> void:
	var boot := get_tree().current_scene
	_synced = true
	_sync_boat(st)
	_sync_store(st, boot)


# --- the story jumped (F1) ------------------------------------------------------------

func match_story() -> void:
	var st := get_tree().get_first_node_in_group("story") as Story
	var got := st != null and st.flags.has("batteries_got")
	var free := st != null and st.flags.has("drum_free")
	_slip_t = 0.0
	_wrong_at = -1
	naresh_wrong = false
	bad_tea_count = 0
	last_tea_verdict = ""
	whistle_recalls = 0
	boil_overs = 0
	rinses = 0
	shutter_bangs = 0
	tea_phase = "done" if got else "idle"
	_reset_tea_state()
	shutter_max_lift = SHUTTER_FULL if got else SHUTTER_CROUCH
	handle.amount = 0.0
	if handle.on_amount.is_valid():
		handle.on_amount.call(0.0)
	for h in box.holders.duplicate():
		h.drop_held()
	box.global_position = _box_at if not got else _bench_drop_at
	box.rotation = Vector3.ZERO
	box.linear_velocity = Vector3.ZERO
	box.angular_velocity = Vector3.ZERO
	box.freeze = got
	box.reset_physics_interpolation()
	_set_crate_unpacked(got)
	if _boat_tween != null and _boat_tween.is_running():
		_boat_tween.kill()
	if _wedge_tween != null and _wedge_tween.is_running():
		_wedge_tween.kill()
	for tw in _gull_tweens:
		if tw != null and tw.is_running():
			tw.kill()
	_gull_tweens.clear()
	_boat_tween_active = false
	boat_rope_untied = free
	boat_sand_cleared = free
	boat_pry_wedged = false
	boat_pry_held_by.clear()
	boat_rollers_tucked = [free, free, free]
	boat_rollers_placed = 3 if free else 0
	boat_heaves = 3 if free else 0
	boat_wave_surge = false
	braced_players.clear()
	naresh_splashes = 0
	dry_heave_fails = 0
	gulls_scattered = free
	drum_poured_l = 0.0
	boat_van_fuelled = st != null and st.flags.has("boat_van_fuelled")
	_slot_roller = [null, null, null]
	_pry_press_t.clear()
	_was_pried = false
	_heave_hold_t.clear()
	_heave_cd = 0.0
	_boat_rock_t = 0.0
	_naresh_splashed_this_surge = false
	_wave_call_cd = 0.0
	boat.amount = 1.0 if free else 0.0
	boat.is_done = free
	_set_roller_slots_active(not free)
	apply_boat_pose(BOAT_SLIDE if free else 0.0, 0.0)
	if bow_rope_taut != null:
		bow_rope_taut.visible = not free
	if bow_rope_loose != null:
		bow_rope_loose.visible = free
	if bow_rope != null:
		var ra := bow_rope.get_node_or_null("BowRopeArea") as Area3D
		if ra != null:
			ra.collision_layer = 0 if free else 4
			ra.monitorable = not free
	if sand_berm != null:
		sand_berm.visible = not free
		sand_berm.collision_layer = 0 if free else 1
		for c in sand_berm.get_children():
			if c is CollisionShape3D:
				(c as CollisionShape3D).disabled = free
		var ba := sand_berm.get_node_or_null("SandBermArea") as Area3D
		if ba != null:
			ba.collision_layer = 0 if free else 4
			ba.monitorable = not free
	if pry_pivot != null:
		pry_pivot.rotation.z = deg_to_rad(-6.5)
	if pry_wedge != null:
		pry_wedge.transform = _wedge_rest_xf
	for ri in rollers.size():
		var log_item: Carryable = rollers[ri]
		if not is_instance_valid(log_item):
			continue
		for h in log_item.holders.duplicate():
			h.drop_held()
		if log_item.stowed_in != null:
			log_item.unstow()
		log_item.collision_layer = Carryable.LAYER
		log_item.collision_mask = 1 | 2 | 8 | Carryable.LAYER | 64
		log_item.global_transform = _roller_spawns[ri]
		log_item.linear_velocity = Vector3.ZERO
		log_item.angular_velocity = Vector3.ZERO
		log_item.freeze = false
		log_item.sleeping = true
		log_item.reset_physics_interpolation()
	for gi in boat_gulls.size():
		var g: Node3D = boat_gulls[gi]
		if is_instance_valid(g) and gi < _gull_spawns.size():
			g.visible = not free
			g.transform = _gull_spawns[gi]
			var wl := g.get_node_or_null("WingL") as Node3D
			var wr := g.get_node_or_null("WingR") as Node3D
			if wl != null:
				wl.rotation = Vector3.ZERO
			if wr != null:
				wr.rotation = Vector3.ZERO
	for h in drum.holders.duplicate():
		h.drop_held()
	if drum.stowed_in != null:
		drum.unstow()
	drum.litres = FuelDrum.DRUM_L
	drum.bowl_hits = 0
	drum.last_bowl_target = ""
	drum.reset_upright()
	drum._refresh_prompt()
	drum.global_position = _drum_at
	drum.rotation = Vector3.ZERO
	drum.linear_velocity = Vector3.ZERO
	drum.angular_velocity = Vector3.ZERO
	drum.freeze = not free
	drum.reset_physics_interpolation()
