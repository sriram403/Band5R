class_name MemoryFragment
extends Node3D

## A rose petal (a Memory Fragment in the code). Three make a Memory Rose, and a rose is the only thing that saves:
## the travel journal spends it. Picked up with E; the count is shared by both players and lives in the story state.
## They lie in the places worth searching: SPOTS below, and the four older ones (LevelBuilder, CoolingStation).

const RED := Color(0.82, 0.05, 0.09)
## The four the ending asks for (Homecoming.all_optional); the rest are there to save with.
const OLD_FOUR := ["dock", "lookout", "shed", "water_works"]
## id: [the thing it lies on or in (a name in the world, or "poi:" a place), where, in that thing's own frame].
## A height of NAN is the ground there.
const SPOTS := {
	"tent": ["VanTent", Vector3(-3.55, 0.91, -3.25)],                # the start: the workbench beside the van
	"p2_suitcase": ["P2Home", Vector3(4.12, 3.565, 3.36)],
	"p2_garage": ["P2Home", Vector3(1.92, 1.37, -0.92)],       # the upper shelf in the shed, wherever that stands
	"town_shelf": ["TownFuel", Vector3(-2.6, 1.52, -11.70)],
	"windmill_top": ["Windmill", Vector3(2.7, 22.6, 1.2)],
	"loft": ["LoftBody", Vector3(-9.55, 5.075, 0.95)],
	"silo": ["SiloRail", Vector3(12.75, 13.16, -1.1)],
	"last_fuel": ["LastFuel", Vector3(-0.35, 1.10, -5.45)],
	"wreck": ["poi:wreck", Vector3(2.1, NAN, 1.2)],
	"bridge_hut": ["WindowSill", Vector3(0, 0.03, 0.95)],
	"far_hut": ["HutBench", Vector3(-1.3, 0.0, -0.2)],
	"milestone": ["poi:ghat_milestone", Vector3(0.95, NAN, 0.6)],
	"coast_tower": ["CoastTower", Vector3(-2.3, 16.56, 1.6)],
	"store": ["TeaCounter", Vector3(2.75, 0.90, 1.1)],
	"chai_kiosk": ["BessiArrival/Kiosk", Vector3(0.95, 1.02, -1.12)],
	"harbour": ["FishingHarbour", Vector3(45.0, 0.852, -19.0)],
	"gallery": ["poi:gallery_dead_end", Vector3(0, 0.0, 0)],
}

static var _mesh: ArrayMesh
var fragment_id := ""
## If set, only players whose feet are at least this high can take it (a
## petal on a roof must be climbed to, not plucked from the ground).
var min_feet_y := -INF


static func create(id: String) -> MemoryFragment:
	var f := MemoryFragment.new()
	f.fragment_id = id
	f.name = "Fragment_" + id
	return f


## Every petal of SPOTS, laid while the world is being built (it is not in the tree yet).
static func lay_all(b) -> void:
	for id: String in SPOTS:
		var on := String(SPOTS[id][0])
		var at: Vector3 = SPOTS[id][1]
		var ground := is_nan(at.y)
		if ground:
			at.y = 0.0
		if on.begins_with("poi:"):
			if not b.poi.has(on.substr(4)):
				push_error("no place for the petal " + id)
				continue
			at += b.poi[on.substr(4)]
		else:
			var n: Node = b.world.find_child(on.get_slice("/", 0), true, false)
			if n != null and on.contains("/"):
				n = n.get_node_or_null(on.get_slice("/", 1))
			if n == null:
				push_error("no place for the petal " + id)
				continue
			if n is HouseInterior:
				at += (n as HouseInterior).shed if id == "p2_garage" else Vector3.ZERO
			while n != null and n != b.world:
				if n is Node3D:
					at = (n as Node3D).transform * at
				n = n.get_parent()
		if ground:
			at.y = b._h(at.x, at.z) + (0.05 if id == "milestone" else 0.025)      # the drawn ground stands a little over the measured one
		var f := create(id)
		f.position = at
		b.world.add_child(f)
		b.poi["fragment_" + id] = at


func _ready() -> void:
	add_to_group("memory_fragment")
	var petal := MeshInstance3D.new()
	petal.name = "Petal"
	petal.mesh = _petal()
	petal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	petal.rotation.y = fragment_id.hash() % 628 / 100.0      # as it fell
	add_child(petal)
	# a little red on what it lies on: seen from the door of a dark room
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.16, 0.2)
	light.light_energy = 0.3
	light.omni_range = 1.3
	light.shadow_enabled = false
	light.position = Vector3(0, 0.22, 0)
	light.distance_fade_enabled = true
	light.distance_fade_begin = 14.0
	light.distance_fade_length = 6.0
	add_child(light)
	# one that must be climbed to answers from the ground as well, looking over the roof's edge
	var high := is_finite(min_feet_y)
	var area := Build.interact_area(Vector3(0.8, 0.8, 0.8) if high else Vector3(0.5, 0.34, 0.5), Vector3(0, 0.38 if high else 0.14, 0), "Take the rose petal", func(p):
		if _reachable(p):
			_collect(p), "FragmentArea")
	area.set_meta("blocked_fn", func(p) -> String:
		return "" if _reachable(p) else "A rose petal - out of reach up there")
	area.set_meta("petal", true)       # taken with full hands too (PlayerRig._petal_first)
	add_child(area)


## A cupped petal, 20 cm long, its foot narrow and its lip rolled a little outwards. Lies on y = 0.
static func _petal() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	const N := 10
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in N + 1:
		var v := float(i) / N                       # foot to lip
		var half := 0.088 * pow(sin(PI * pow(v, 0.72) * 0.86 + 0.09), 0.75)
		for j in N + 1:
			var u := float(j) / N * 2.0 - 1.0         # side to side
			var notch := 0.007 * v * v * exp(-u * u * 14.0)
			var y := 0.004 + 0.052 * u * u * (1.0 - 0.45 * v) + 0.05 * pow(1.0 - v, 2.0) + 0.03 * pow(v, 4.0) * (1.0 - 0.5 * absf(u))
			st.set_uv(Vector2(u, v))
			st.add_vertex(Vector3(u * half, y, (v - 0.5) * 0.2 - notch - 0.012 * u * u * v))
	for i in N:
		for j in N:
			var a := i * (N + 1) + j
			for k: int in [a, a + 1, a + N + 1, a + 1, a + N + 2, a + N + 1]:
				st.add_index(k)
	st.generate_normals()
	_mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = RED
	mat.roughness = 0.55
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.emission_enabled = true
	mat.emission = RED
	mat.emission_energy_multiplier = 0.55
	_mesh.surface_set_material(0, mat)
	return _mesh


func _reachable(p) -> bool:
	return (p as Node3D).global_position.y >= min_feet_y


func _collect(p) -> void:
	var st := get_tree().get_first_node_in_group("story") as Story
	if st != null:
		st.add_fragment(fragment_id, p)
	Sfx.play3d("glass", global_position, -2.0, 0.02)
	queue_free()
