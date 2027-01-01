extends RefCounted

## The world as data (part of LevelBuilder, split by job: LevelLayout ->
## LevelScatter -> LevelPlaces -> LevelLandmarks -> LevelBuilder, each extending
## the one before). This bottom layer holds the handcrafted layout tables
## (tools/gen/layout_check.py keeps a copy of them: keep the two in step), the
## builder's shared state and the small helpers every layer uses.
## Other scripts read these through LevelBuilder (LevelBuilder.PONDS, ...).

# --- layout (x east, z south; metres) -------------------------------------------
const J1 := Vector2(-600, 950)          ## Windmill Junction: the route choice
const J2 := Vector2(100, 420)           ## Last Fuel: the two routes rejoin
const J3 := Vector2(560, -250)          ## east bank, foot of the Ghat
const GHAT_PASS := Vector2(1050, -80)   ## top of the hairpins
const NARESH_JN := Vector2(-1650, -900) ## Coast Road meets West Road at Naresh's home

const HOME_LANE := [Vector2(-1565, 1452), Vector2(-1500, 1540), Vector2(-1400, 1590), Vector2(-1250, 1585),
	Vector2(-1100, 1560), Vector2(-950, 1620), Vector2(-800, 1690), Vector2(-650, 1695), Vector2(-555, 1640),
	Vector2(-525, 1500), Vector2(-550, 1300), Vector2(-585, 1100), J1]
## Up to this sample the lane lies on HOME_LANE, within a hand's breadth, every second sample exactly (P2's house, the roadworks and the truck's two
## tracks are set out along it). From there on it follows HOME_BOW, out to the east and back, to J1 (the user,
## 2026-12-25: a longer road with a row of jammed side roads). Points 30 m apart: `home_lane()` makes the road of both.
const HOME_KEPT := 766
const HOME_BOW := [Vector2(-562.4, 1195.5), Vector2(-550.7, 1168.2), Vector2(-529.3, 1147.3), Vector2(-501.6, 1136.3),
	Vector2(-471.8, 1136.6), Vector2(-443.5, 1146.3), Vector2(-415.4, 1156.8), Vector2(-387.3, 1167.3),
	Vector2(-359.1, 1177.8), Vector2(-331.0, 1188.2), Vector2(-303.3, 1199.7), Vector2(-277.2, 1214.5),
	Vector2(-251.5, 1229.9), Vector2(-225.8, 1245.4), Vector2(-200.1, 1260.8), Vector2(-174.3, 1276.2),
	Vector2(-148.6, 1291.6), Vector2(-120.5, 1301.8), Vector2(-90.6, 1303.4), Vector2(-61.6, 1296.4),
	Vector2(-35.8, 1281.3), Vector2(-15.4, 1259.4), Vector2(-2.2, 1232.6), Vector2(2.7, 1203.1), Vector2(-0.4, 1173.3),
	Vector2(-5.0, 1143.7), Vector2(-9.5, 1114.0), Vector2(-15.9, 1084.8), Vector2(-30.3, 1058.6), Vector2(-52.1, 1038.2),
	Vector2(-79.1, 1025.3), Vector2(-107.1, 1014.6), Vector2(-135.2, 1003.9), Vector2(-163.2, 993.2),
	Vector2(-191.2, 982.5), Vector2(-219.3, 971.8), Vector2(-247.6, 962.1), Vector2(-277.0, 956.1),
	Vector2(-306.9, 954.3), Vector2(-336.8, 956.7), Vector2(-366.1, 963.2), Vector2(-394.6, 972.4),
	Vector2(-423.1, 981.8), Vector2(-451.6, 991.2), Vector2(-480.1, 1000.6), Vector2(-508.6, 1010.0),
	Vector2(-537.1, 1019.2), Vector2(-566.6, 1016.9), Vector2(-589.6, 998.4),
	Vector2(-597.9, 976.1), J1]
## Where the wood stands close, between the two legs of the bow and between it and the ridge track: nobody sees the
## next side road through it, and no van takes the short way (LevelScatter._forest). The bow itself is the third one.
const BOW_WOOD := [Vector2(-500, 890), Vector2(-470, 835), Vector2(-400, 775), Vector2(-300, 780), Vector2(-150, 880),
	Vector2(-60, 1010), Vector2(-277, 956), Vector2(-423, 982)]
## The side roads of the bow where a van can go round the jam over the grass, on the left.
const GO_ROUND := ["hill", "orchard", "ditch"]
const VALLEY_ROAD := [J1, Vector2(-700, 925), Vector2(-850, 875), Vector2(-960, 780), Vector2(-1005, 640),
	Vector2(-985, 500), Vector2(-900, 385), Vector2(-760, 305), Vector2(-600, 262), Vector2(-430, 250),
	Vector2(-250, 285), Vector2(-80, 330), Vector2(40, 385), J2]
const RIDGE_TRACK := [J1, Vector2(-520, 830), Vector2(-430, 720), Vector2(-340, 610), Vector2(-220, 520),
	Vector2(-60, 465), J2]
## J2 north past the water works, over the river (the bridge) to J3.
const PUMP_HOUSE_ROAD := [J2, Vector2(210, 300), Vector2(290, 160), Vector2(338, 20), Vector2(360, -90),
	Vector2(362, -170), Vector2(372, -215), Vector2(410, -240), Vector2(460, -250), Vector2(515, -252), J3]
## Two hairpins up the saddle between the Ghat peaks.
const GHAT_ROAD := [J3, Vector2(650, -230), Vector2(730, -160), Vector2(790, -95), Vector2(850, -45),
	Vector2(900, -5), Vector2(955, 20), Vector2(985, 0), Vector2(965, -40), Vector2(930, -70), Vector2(935, -100),
	Vector2(985, -105), Vector2(1020, -90), GHAT_PASS]
## Down from the pass to the Bessi loop (the end is snapped onto the loop).
const BEACH_ROAD := [GHAT_PASS, Vector2(1150, -70), Vector2(1260, -60), Vector2(1380, -40), Vector2(1470, 40),
	Vector2(1530, 200), Vector2(1570, 380), Vector2(1610, 520)]
## North from the Bessi loop (start snapped onto it) along the coast, over the
## estuary, west through the rail tunnel to Naresh's home.
const COAST_ROAD := [Vector2(1735, 520), Vector2(1730, 300), Vector2(1720, 60), Vector2(1700, -250),
	Vector2(1660, -600), Vector2(1640, -900), Vector2(1610, -1150), Vector2(1570, -1350), Vector2(1550, -1600),
	Vector2(1450, -1720), Vector2(1250, -1760), Vector2(950, -1740), Vector2(650, -1680), Vector2(400, -1640),
	Vector2(180, -1560), Vector2(-150, -1490), Vector2(-400, -1470), Vector2(-650, -1560), Vector2(-900, -1400),
	Vector2(-1200, -1180), Vector2(-1450, -1020), NARESH_JN]
## Naresh's home south to the homestead (the end snaps onto Homestead Lane).
const WEST_ROAD := [NARESH_JN, Vector2(-1720, -700), Vector2(-1745, -420), Vector2(-1700, -150),
	Vector2(-1640, 150), Vector2(-1590, 480), Vector2(-1560, 800), Vector2(-1575, 1050), Vector2(-1610, 1250),
	Vector2(-1640, 1380)]
## From West Road past the ending watchtower to P2's home (both ends snapped).
const TOWER_ROAD := [Vector2(-1560, 800), Vector2(-1420, 870), Vector2(-1270, 980), Vector2(-1100, 1100),
	Vector2(-900, 1270), Vector2(-780, 1470), Vector2(-722, 1620), Vector2(-706, 1692)]

## Road profiles: smoothed over this many metres, then held to a grade limit.
const ROAD_SMOOTH_M := 150.0
const ROAD_GRADE := 0.10
const GRAVEL_SMOOTH_M := 80.0
const GRAVEL_GRADE := 0.15
const GHAT_GRADE := 0.09
## Ground this far above a road means it runs in a tunnel there.
const TUNNEL_COVER := 9.0

const ROSE_CENTRE := Vector3(1720, 0, 640)
const BESSI_CENTRE := Vector2(1720, 640)
const BESSI_SCALE := 0.85
static var BESSI_LOOP_SHAPE := PackedVector2Array([
	Vector2(0, -150), Vector2(85, -128), Vector2(140, -55), Vector2(150, 30), Vector2(112, 105),
	Vector2(35, 152), Vector2(-48, 148), Vector2(-120, 95), Vector2(-152, 15), Vector2(-130, -70),
	Vector2(-62, -140),
])

## The river rises in the south hills, runs north through the middle and
## turns east to the sea (the estuary).
const RIVER := [Vector2(600, 1130), Vector2(560, 900), Vector2(520, 650), Vector2(482, 380), Vector2(466, 150),
	Vector2(456, -100), Vector2(462, -400), Vector2(480, -900), Vector2(455, -1250), Vector2(560, -1420),
	Vector2(900, -1470), Vector2(1300, -1520), Vector2(1760, -1480), Vector2(1950, -1470)]

## The waterline, south-going; the sea lies east of it.
const COAST := [Vector2(1850, -2100), Vector2(1800, -1500), Vector2(1740, -1000), Vector2(1770, -500),
	Vector2(1840, 0), Vector2(1900, 400), Vector2(1930, 700), Vector2(1890, 1200), Vector2(1900, 2100)]

const PONDS := [
	{"pos": Vector3(-850, 0, 660), "radius": 110.0, "depth": 7.0},    # Mirror Lake
	{"pos": Vector3(-1600, 0, 1545), "radius": 20.0, "depth": 2.4},   # homestead duck pond
]

const TUNNEL_HILL := 3        ## index in MOUNDS: the Coast Road runs under it
const MOUNDS := [
	# the roses' dune by the beach: flat top for the plaza
	{"pos": ROSE_CENTRE, "radius": 90.0, "height": 6.0, "plateau": 30.0},
	# Pine Ridge: the ridge track climbs straight over it
	{"pos": Vector3(-330, 0, 640), "radius": 210.0, "height": 30.0},
	# Radio Hill: the mast on top is a landmark from the north of the map
	{"pos": Vector3(-600, 0, -1300), "radius": 240.0, "height": 55.0},
	# Tunnel Hill: the old rail tunnel runs under it
	{"pos": Vector3(0, 0, -1520), "radius": 240.0, "height": 48.0},
	# the Ghat: two peaks with the hairpin pass between, and an east shoulder
	{"pos": Vector3(990, 0, -320), "radius": 320.0, "height": 110.0},
	{"pos": Vector3(1180, 0, 190), "radius": 320.0, "height": 95.0},
	{"pos": Vector3(1380, 0, -60), "radius": 380.0, "height": 30.0},
	# the south hills (the river's source)
	{"pos": Vector3(600, 0, 1320), "radius": 280.0, "height": 45.0},
	# the ending watchtower's hill
	{"pos": Vector3(-1300, 0, 900), "radius": 300.0, "height": 30.0},
	# hills that fill the land out
	{"pos": Vector3(-1900, 0, 250), "radius": 260.0, "height": 50.0},
	{"pos": Vector3(-1050, 0, -350), "radius": 300.0, "height": 35.0},
	{"pos": Vector3(-250, 0, -650), "radius": 260.0, "height": 30.0},
	{"pos": Vector3(1250, 0, 1150), "radius": 260.0, "height": 35.0},
	{"pos": Vector3(750, 0, -1000), "radius": 220.0, "height": 28.0},
]

const HOMESTEAD := Vector3(-1600, 0, 1480)   ## P1's home
const P2_HOME := Mountain.HOUSE
const P2_GATE := Mountain.GATE     ## where its drive meets the lane, far below
## Side turnings down into an underground road, where the lane's cars come from and go
## to (world/Turning.gd): [road, sample, side (+1 right of its direction), bends
## off along (+1) or against (-1) that direction]. They lie between the houses.
const TURNINGS := {
	"home": ["home_lane", 7, -1.0, 1.0],
	"town_west": ["home_lane", 159, -1.0, -1.0],
	"town_east": ["home_lane", 203, 1.0, 1.0],
	"town_end": ["home_lane", 467, 1.0, -1.0],
	"works": ["home_lane", 516, 1.0, -1.0],
	"p2": ["home_lane", 650 + Mountain.SHIFT, -1.0, 1.0],
	"mill": ["home_lane", 1460 + Mountain.SHIFT, 1.0, -1.0],
	"west_end": ["home_lane", 105, 1.0, -1.0],    # these three for the junctions that jam (KnotEvents.gd)
	"fields": ["home_lane", 330, 1.0, -1.0],
	"birch": ["home_lane", 868 + Mountain.SHIFT, 1.0, 1.0],
	"hill": ["home_lane", 979 + Mountain.SHIFT, 1.0, 1.0],         # and these on the bow; one can go round the next three
	"orchard": ["home_lane", 1156 + Mountain.SHIFT, 1.0, -1.0],
	"ditch": ["home_lane", 1269 + Mountain.SHIFT, 1.0, 1.0],
	"gate": ["home_lane", 1405 + Mountain.SHIFT, 1.0, -1.0],
	"valley": ["valley_road", 150, 1.0, 1.0],     # past the junction, once it is open (ThroughTraffic.gd)
}
## Traffic, per stretch of road: [road, from, to, cars, node name pattern, temper
## (0 ordinary, 1 slow, 2 fast), first number]. From and to: a turning, or a
## sample (2 m apart, negative = from the road's end) where it turns round.
## Five drive past the station, two stay east of it, six come and go by P2's
## house (the user, 2026-12-23: with four before the roadworks it looked empty). None after J2 (Traffic.gd).
const TRAFFIC := [
	["home_lane", "home", "town_east", 1, "TownCar%d", 0],
	["home_lane", "town_west", "town_end", 1, "TownCar%d", 0, 1],
	["home_lane", "home", "town_end", 1, "TownCar%d", 0, 2],
	["home_lane", "home", "town_end", 1, "TownCar%d", 0, 3],
	["home_lane", "town_east", "town_end", 1, "SlowCar%d", 1],
	["home_lane", "town_east", "town_end", 1, "FastCar%d", 2],
	["home_lane", "home", "town_end", 1, "FastCar%d", 2, 1],
	["home_lane", "works", "p2", 2, "LaneCar%d", 0],
	["home_lane", "works", "mill", 1, "LaneCar%d", 0, 2],
	["home_lane", "works", "mill", 1, "SlowCar%d", 1, 1],
	["home_lane", "works", "mill", 2, "FastCar%d", 2, 2],
	["valley_road", 20, -20, 1, "ValleyCar%d", 0],
	["valley_road", 34, -34, 1, "ValleyCar%d", 2, 1],
	["ridge_track", 20, -20, 1, "RidgeCar%d", 0],
	# enough of them to keep the lane busy round the players (Traffic._feed)
	["home_lane", "home", "mill", 3, "TownCar%d", 0, 4],
	["home_lane", "home", "mill", 3, "SlowCar%d", 1, 2],
	["home_lane", "home", "mill", 1, "FastCar%d", 2, 4],
]
## The one truck's two tracks off the lane from P2's home up to J1: the mouth it
## pulls out of, and how many lane samples (2 m) on the one it leaves by.
const LORRY_AT := Vector2(-532, 1440)
const LORRY_RUN := 108
const TOWN_FUEL := Vector3(-1250, 0, 1598)     ## forecourt meets the lane verge
const WINDMILL := Vector3(-640, 0, 990)
const LOOKOUT := Vector3(-340, 0, 665)
const BARN := Vector3(-500, 0, 205)
const BARN_YARD := Vector3(-510, 0, 210)    ## in front of the barn
const MAZE_YARD := Vector3(-512, 0, 172)    ## the barn, the 63 m maze behind it and its track (puzzle #3)
const GAS_STATION := Vector3(130, 0, 470)   ## Last Fuel, at J2
const FACILITY := Vector3(405, 0, -150)     ## pump house yard, on the west bank
const COAST_TOWER := Vector3(1395, 0, -85)
const EDGE_LAYER := 64                 ## the world's edge walls (LevelScatter._world_edge)
## Undergrowth in the woods: only the van bumps into it (people, Naresh and
## creatures walk through). The user, 2026-10-07: a van can't drive through
## a forest (LevelScatter._undergrowth).
const VAN_BLOCK := 128
const FISHING_VILLAGE := Vector3(1715, 0, -620)
const VILLAGE_JETTY_Z := 36.0          ## the jetty: this far north of the village centre
const VILLAGE_JETTY_W := 3.0           ## (the sea wall leaves a gap for it)
const SALT_PANS := Vector3(1690, 0, -1120)
const RADIO_MAST := Vector3(-600, 0, -1300)
const NARESH_HOME := Vector3(-1605, 0, -950)
const END_TOWER := Vector3(-1300, 0, 900)
const BESSI_CARPARK := Vector3(1843, 0, 856)     ## south beach car park beside the promenade

## Flat pads under buildings (centre, flat radius, blend distance).
const PADS := [
	{"pos": Vector3(Mountain.CAVE.x, 0, Mountain.CAVE.y - 6.0), "radius": 11.0, "blend": 7.0},   # the cave behind P2's house
	{"pos": FACILITY, "radius": 22.0, "blend": 14.0},
	{"pos": GAS_STATION, "radius": 14.0, "blend": 10.0},
	{"pos": HOMESTEAD, "radius": 26.0, "blend": 12.0},   # the canvas garage and the yard stand on it too
	{"pos": MAZE_YARD, "radius": 64.0, "blend": 12.0},   # the barn and its maze (puzzle #3), one level
	{"pos": P2_HOME, "radius": 16.0, "blend": 12.0, "driveway": true, "gate": Mountain.GATE},
	{"pos": Vector3(-1250, 0, 1610), "radius": 20.0, "blend": 6.0},   # behind TOWN_FUEL: level under all 26 x 18 m of it, and off the lane
	{"pos": NARESH_HOME, "radius": 18.0, "blend": 10.0},
	{"pos": FISHING_VILLAGE, "radius": 30.0, "blend": 12.0},
	{"pos": SALT_PANS, "radius": 42.0, "blend": 12.0},
	{"pos": WINDMILL, "radius": 9.0, "blend": 10.0},   # level under the four legs (puzzle #2)
	{"pos": BESSI_CARPARK, "radius": 15.0, "blend": 8.0},   # south beach car park (#8)
]

## Places kept clear of scattered trees (centre, radius).
const CLEARINGS := [
	[Vector2(1720, 640), 70.0], [Vector2(405, -150), 34.0], [Vector2(130, 470), 26.0],
	[Vector2(-1590, 1475), 75.0], [Vector2(-640, 990), 46.0], [Vector2(-340, 665), 30.0],
	[Vector2(-600, -1300), 24.0], [Vector2(-500, 205), 32.0], [Vector2(-519, 215), 20.0], [Vector2(-512, 172), 70.0], [Vector2(-490, 1590), 30.0],
	[Vector2(-1250, 1600), 150.0], [Vector2(-1440, 1585), 60.0], [Vector2(1395, -85), 40.0], [Vector2(1715, -620), 60.0],
	[Vector2(1690, -1120), 60.0], [Vector2(-1605, -950), 36.0], [Vector2(-1300, 900), 36.0],
]

const DOCK_DIR := Vector3(-1, 0, 0.1)   ## Mirror Lake's dock runs out from this shore

const SCATTER_SEED := 20260810
## World size in metres (square). `-- --extent=<m>` overrides it for load tests.
const WORLD_EXTENT := 4000.0

# Colours -----------------------------------------------------------------------
const C_TRUNK := Color(0.38, 0.26, 0.18)
const C_LEAF_A := Color(0.30, 0.56, 0.24)
const C_LEAF_B := Color(0.41, 0.66, 0.28)
const C_LEAF_C := Color(0.24, 0.45, 0.26)
const C_ROCK := Color(0.52, 0.51, 0.49)
const C_ROSE := Color(0.83, 0.14, 0.24)
const C_ROSE_DEEP := Color(0.60, 0.08, 0.18)
const C_STONE := Color(0.66, 0.63, 0.58)
const C_WOOD := Color(0.55, 0.38, 0.25)
const C_RUST := Color(0.58, 0.32, 0.20)
const C_STEEL := Color(0.62, 0.66, 0.68)

var network: RoadNetwork
var route: Route                 ## the Bessi loop (kept for the lap test)
var river: Route
var world: Node3D
var camper_spawn := Transform3D.IDENTITY
var player_spawns: Array[Transform3D] = []
var poi: Dictionary = {}         ## named points of interest, for tests and later systems
## Where a taken player wakes: [{"pos": Vector3, "near": "the windmill"}], placed
## by hand near landmarks, never in water or behind a closed gate.
var drop_points: Array = []
## Where a creature leaves Naresh: high up, 200-400 m off, within sight
## (design/NARESH.md): [{"pos": Vector3 (where he stands), "near": String}]
var naresh_drops: Array = []
var facility_xf := Transform3D.IDENTITY   ## the water works yard (its -Z points at the river)
var cooling_station: CoolingStation
var bridge_span := Vector2i.ZERO          ## Pump House Road samples over the river
var bridge_mid := 0                       ## the sample in the middle of the gap
var traffic: Traffic
## Scatter transforms by kind ("Rocks", "Trunks", ...), kept for tests and
## later systems: a headless run cannot read them back from the MultiMeshes.
var scatter: Dictionary = {}


# --- helpers -------------------------------------------------------------------

## Home Lane's control points, 4 m apart (every second sample of the road): the kept part of HOME_LANE, then the bow.
static func home_lane() -> PackedVector2Array:
	var flat := func(_x: float, _z: float) -> float: return 0.0
	var old := Route.new(PackedVector2Array(HOME_LANE), false, flat, NAN, NAN, 0)
	var out := PackedVector2Array()
	var flat2 := func(i: int) -> Vector2: return Vector2(old.point(i).x, old.point(i).z)
	for i in range(0, Mountain.LEAVES + 1, 2):
		out.append(flat2.call(i))
	out.append_array(Mountain.way(flat2.call(Mountain.LEAVES - 15), flat2.call(Mountain.LEAVES), flat2.call(Mountain.JOINS), flat2.call(Mountain.JOINS + 15),
		(Mountain.JOINS - Mountain.LEAVES + Mountain.SHIFT) / 2))
	for i in range(Mountain.JOINS + 2, HOME_KEPT + 1, 2):
		out.append(flat2.call(i))
	var before := old.point(HOME_KEPT - 15)
	var c := PackedVector2Array([Vector2(before.x, before.z), out[out.size() - 1]])
	c.append_array(PackedVector2Array(HOME_BOW))
	c.append(c[c.size() - 1] * 2.0 - c[c.size() - 2])
	var fine := PackedVector2Array()
	for k in range(1, c.size() - 2):
		for s in 60:
			fine.append(c[k].cubic_interpolate(c[k + 1], c[k - 1], c[k + 2], float(s) / 60.0))
	fine.append(J1)
	var len := 0.0
	for k in range(1, fine.size()):
		len += fine[k].distance_to(fine[k - 1])
	var n := roundi(len / (2.0 * Route.SAMPLE_SPACING))
	var gone := 0.0
	var next := 1
	for k in range(1, fine.size()):
		var d := fine[k].distance_to(fine[k - 1])
		while next < n and gone + d >= len * float(next) / float(n):
			out.append(fine[k - 1].lerp(fine[k], (len * float(next) / float(n) - gone) / d))
			next += 1
		gone += d
	out.append(J1)
	return out


func _h(x: float, z: float) -> float:
	return Landscape.ground(x, z)


func _in_pond(x: float, z: float, margin: float) -> bool:
	for p in PONDS:
		var c: Vector3 = p["pos"]
		if Vector2(x - c.x, z - c.z).length() < float(p["radius"]) + margin:
			return true
	return false


func _near_pond_shore(x: float, z: float) -> bool:
	for p in PONDS:
		var c: Vector3 = p["pos"]
		var wr := Landscape.pond_water_radius(float(p["radius"]))
		var d := Vector2(x - c.x, z - c.z).length()
		if d > wr - 2.0 and d < wr + 4.0:
			return true
	return false


## Keep landmark footprints clear of scattered trees, and the lines of sight
## from the Pine Ridge lookout to the relay boards (W4).
func _in_clearing(x: float, z: float) -> bool:
	if x > 1635 and x < 1765 and absf(z + 680) < 40 and FishingVillage.use_harbour():
		return true
	for cl in CLEARINGS:
		if (Vector2(x, z) - (cl[0] as Vector2)).length() < float(cl[1]):
			return true
	return in_view_lane(x, z) or in_tower_lane(x, z)


## #7: a lane felled from the coast watchtower towards the lighthouse (measured 2026-12-01: a pine 40 m off hid it
## from the deck), 9 m each side, as far as the trees could reach the deck's line (420 m).
static func in_tower_lane(x: float, z: float) -> bool:
	var p := Vector2(x, z)
	var a := Vector2(COAST_TOWER.x, COAST_TOWER.z)
	if p.distance_to(a) > 420.0 or Plant.on("no_tower_lane"):
		return false
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, Bessi.LIGHTHOUSE)) < 9.0


## #4: the patrol's view lanes, cut through the trees on the ridge from the
## lookout deck towards the practice boards and the places with pictures
## (real fire lookouts keep lanes like these clear). Only near the deck,
## where the trees on the ridge would hide them; stumps are left.
const VIEW_LANE_LEN := 260.0
const VIEW_LANE_HALF := 5.0
static func in_view_lane(x: float, z: float) -> bool:
	var p := Vector2(x, z)
	var deck := relay_deck()
	if p.distance_to(deck) > VIEW_LANE_LEN + 10.0:
		return false
	for bp in relay_boards():
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, deck, bp)) < 7.0:
			return true
	for t in view_targets():
		var end: Vector2 = deck + (t - deck).normalized() * VIEW_LANE_LEN
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, deck, end)) < VIEW_LANE_HALF:
			return true
	return false


## Where the pictures are, near enough (the windmill, the switch house by J1,
## the barn and its silo, Last Fuel, the water works' tower).
static func view_targets() -> Array[Vector2]:
	var silo := Vector2(BARN.x, BARN.z) + Vector2(11.0, -2.0).rotated(-deg_to_rad(28.0))
	return [Vector2(WINDMILL.x, WINDMILL.z), J1, Vector2(BARN.x, BARN.z), silo,
		Vector2(GAS_STATION.x, GAS_STATION.z), Vector2(FACILITY.x, FACILITY.z)]


## W4: the lookout deck (flat) and where its two code boards stand, out
## across the valley in the direction the deck looks.
static func relay_deck() -> Vector2:
	var f := Vector2(ROSE_CENTRE.x - LOOKOUT.x, ROSE_CENTRE.z - LOOKOUT.z).normalized()
	return Vector2(LOOKOUT.x, LOOKOUT.z) + f * 0.5


static func relay_boards() -> Array[Vector2]:
	var f := Vector2(ROSE_CENTRE.x - LOOKOUT.x, ROSE_CENTRE.z - LOOKOUT.z).normalized()
	var deck := relay_deck()
	return [deck + f.rotated(deg_to_rad(-24.0)) * 150.0, deck + f.rotated(deg_to_rad(20.0)) * 140.0]


func _xf(pos: Vector3, yaw: float, scale: Vector3) -> Transform3D:
	var b := Basis(Vector3.UP, yaw).scaled(scale)
	return Transform3D(b, pos)


## The road sample nearest a point (where a joining road meets it).
func _snap(r: Route, p: Vector2) -> Vector3:
	var near := r.nearest(p.x, p.y)
	if float(near["dist"]) < 1e8:
		return r.point(int(near["index"]))
	var best := r.point(0)
	for i in r.point_count():
		var q := r.point(i)
		if Vector2(q.x - p.x, q.z - p.y).length() < Vector2(best.x - p.x, best.z - p.y).length():
			best = q
	return best


func _tree_shape(pos: Vector3, radius: float, height: float) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = radius
	sh.height = height
	cs.shape = sh
	cs.position = pos
	return cs


func _cyl_shape(pos: Vector3, radius: float, height: float) -> CollisionShape3D:
	return _tree_shape(pos, radius, height)


func _box_shape(size: Vector3, xf: Transform3D) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.transform = xf
	return cs
