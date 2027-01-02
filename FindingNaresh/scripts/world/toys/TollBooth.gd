extends Node3D

## Toll booth gone mad (design/TRAFFIC_NEXT.md, 3): two lanes, a bar each, nobody in the booth. Somebody put the two plugs on
## the board back the wrong way round. Nothing here knows "solved": a coin, a lever or the microphone sends its current down
## its own cable, and the motor the cable's plug sits in gets it. A bar is where motor, crank, shoulders, gravity and whatever
## is underneath put it, and a driver goes when he sees it is high enough for him.
## Local space: cars come from +Z and go to -Z, lane 0 is left of the booth (its window), the others right (its blind wall).
## Easy: one lane, its machine knocked over, a crank. Medium: two lanes, their plugs crossed. Hard: three lanes, the plugs one
## on, one of them drops out unless somebody holds it. No levers, no fuse there ("plain"; the user, 2027-01-02: "i don't
## understand what to do ... why kettle is there connected to a button"); a fuse of 2 still works, for a variation. There the van's own bar is the heavy one, iced up, and its crank
## has lost its handle: the motor alone and one shoulder alone get it half up. Two shoulders do it, or one and the motor.
const Man := preload("res://scripts/world/JamDriver.gd")
## What each level has. lanes: x of each lane's middle; right: where the snow bank begins; plugs: cable -> socket (-1 none);
## dead: the machine lies there, no cable left; loose: the cable whose plug drops out; fuse: things it carries at once, 0 any;
## heavy: the lane whose bar one person or the motor gets only half up, without a crank; van: z where it waits.
## queue: lane, z of the middle, kind, paint, mind
const M := TrafficCar.Mind
const LEVELS := [
	{"lanes": [-3.3], "right": 3.9, "plugs": [-1], "dead": true, "loose": -1, "fuse": 0, "heavy": -1, "van": 12.2, "queue": [
		[0, 3.3, "hatch", 0, M.PASSIVE], [0, 21.0, "pickup", 1, M.ARROGANT], [0, 27.5, "hatch", 4, M.PASSIVE]]},
	{"lanes": [-3.3, 3.5], "right": 8.0, "plugs": [1, 0], "dead": false, "loose": -1, "fuse": 0, "heavy": -1, "van": 17.6, "queue": [
		[0, 3.3, "hatch", 0, M.PASSIVE], [0, 9.0, "estate", 3, M.CAREFUL], [0, 26.5, "pickup", 1, M.ARROGANT], [0, 33.0, "hatch", 4, M.PASSIVE],
		[1, 3.6, "estate", 4, M.AGGRESSIVE], [1, 9.6, "van", 2, M.PASSIVE], [1, 16.4, "truck", 0, M.CAREFUL], [1, 23.6, "hatch", 1, M.PASSIVE]]},
	{"lanes": [-3.3, 3.5, 9.3], "right": 13.8, "plugs": [1, 2, -1], "dead": false, "loose": 2, "fuse": 0, "plain": true, "heavy": 0, "van": 17.6, "queue": [
		[0, 3.6, "estate", 3, M.CAREFUL], [0, 9.6, "van", 0, M.PASSIVE], [0, 26.5, "pickup", 1, M.ARROGANT], [0, 33.0, "hatch", 4, M.PASSIVE],
		[1, 3.6, "estate", 4, M.AGGRESSIVE], [1, 9.6, "hatch", 2, M.PASSIVE], [1, 16.4, "pickup", 0, M.CAREFUL],
		[2, 4.5, "truck", 2, M.PASSIVE], [2, 11.6, "van", 4, M.ARROGANT], [2, 18.0, "hatch", 1, M.CAREFUL]]},
]
const PIVOT := 2.15                           ## m from there to the bar's post, on the driver's side
const POST_Y := 1.0
const BAR := 4.1
const UP := 80.0                              ## degrees
const STOP := 1.3                             ## z where the first nose waits
const SLOT_Z := 2.3
const OPEN_S := 6.5                           ## s a coin buys
const RAM := 4.0                              ## m/s
const END := 112.0                            ## the tunnels: out of sight
const BOOTH := Vector3(0, 0, 5.2)
const COLOURS := ["white", "black", "striped"]   ## cable 0 and socket 0, 1 and 1, 2 and 2
const DROPS := 2.2                            ## s the loose plug stays in by itself
const HALF_UP := 34.0                         ## degrees: as far as one person, or the motor, gets the heavy bar
const SHOULDER := 2.05                        ## m, how high a bar is carried

const SAYS := {
	"stuck": ["I put a coin in. Nothing!", "I've paid! Why won't it open?", "Is anybody in there?", "The kettle's on, so where is he?", "Hey! Can you get this thing open?"],
	"cheated": ["Hey! I paid, not him!", "That was MY coin!", "Wrong one! The wrong one!"],
	"lucky": ["Mine's going up? I didn't pay!", "Free? Go, go, go!", "Thanks, whoever that was!"],
	"no money": ["I'm not putting money in that.", "You try it first.", "It ate the other man's coin."],
	"roof": ["My roof!", "Ow! Who did that?", "It's sitting on my car!"],
	"crank": ["Keep turning!", "That's it! Higher!"],
	"shoulder": ["You're as strong as an ox!", "Don't drop it on me!"],
	"ram": ["He broke it! Go, go, go!", "HA! About time!"],
	"ram angry": ["Are you mad?!", "I paid for that bar!"],
	"voice": ["Who said that?!", "Is that the booth talking?", "I can hear you! Who's there?"],
	"works": ["It works! It really works!", "Look at that. One coin, one bar."],
	"later": ["You fixed the booth? Nice one!", "Morning! Goes like a dream now."],
	"later broken": ["Somebody drove right through it, I heard.", "No bar today? Lovely."],
	"treat": ["Go on, red van. This one's on me."],
	"bye": ["Safe drive, you two!", "Bye, red van!"],
	"bye easy": ["Hey! And who cranks for me now?", "Bye, red van! ... Hello? Anybody?"],
	"dark": ["Now it's all dead!", "Who blew the fuse?", "Did somebody put the kettle on?"],
	"low": ["I'm flat enough! Keep it there!", "Mind my aerial!"],
	"iced": ["It's stuck halfway! Somebody lift!", "It's iced up. Give it a shove!", "So close! Push it!"],
	"two": ["Look at those two! Heave!", "Hold it there! I'm coming!"],
	"move": ["Mind out!", "You're in my way!"],
	"jackpot": ["He won! He WON!", "That's my money coming out!"],
	"knock": ["I've got no coins left. Try the machine.", "Can't you do something? You're out already."],
}


## One in the queue: the game's own car, driven along its lane from here.
class Car extends TrafficCar:
	var kind := "hatch"
	var coat := Color(0.86, 0.86, 0.88)
	var lane := 0
	var z := 0.0
	var paid := false
	var round := 0                ## times it has been through
	var wait := 0.0
	var awake := true
	var man: Man
	var roofed := 0.0
	var _spun := 0.0
	var high := 1.5

	func _kind() -> String:
		return kind

	func _ready() -> void:
		super()
		high = {"hatch": 1.5, "estate": 1.85, "pickup": 1.5, "van": 2.3, "truck": 2.9}[kind]
		var eye := Vector3(half_width + 0.02, 1.24, -0.05)
		if kind == "truck":
			eye = Vector3(half_width + 0.04, 1.95, -body_half + 0.78)
		elif kind == "van":
			eye = Vector3(half_width + 0.02, 1.62, -body_half + 1.75)
		man = Man.new()
		man.name = "Driver"
		man.position = eye
		man.build(mind, coat)
		add_child(man)

	func is_stuck() -> bool:
		return false

	func _position_on_road() -> void:
		pass

	func _physics_process(_d: float) -> void:
		pass                      # the booth moves it

	func put(at: Transform3D, delta: float) -> void:
		global_transform = at
		_pos = at.origin
		_heading = -at.basis.z
		_spun -= speed * delta / 0.33
		for i in _wheels.size():
			_wheels[i].basis = Basis(Vector3.RIGHT, _spun) * _wheel_basis[i]
		_horn_tick(delta)


## A lane's bar and what moves it.
class Bar extends RefCounted:
	var k := 0
	var pivot: Node3D
	var body: AnimatableBody3D
	var a := 0.0                  ## degrees
	var v := 0.0                  ## degrees a second, falling
	var motor := 0.0              ## s of current left
	var fed := -1                 ## the cable the last current came down
	var cranked := 0.0            ## s ago: below 0.1 somebody turns it
	var geared := false           ## the crank's ratchet lets it down slowly
	var wheel: Node3D
	var bearer: PlayerRig
	var mate: PlayerRig           ## the second one under the heavy bar
	var took := 0
	var broken := false
	var rests := false            ## on somebody's roof or head
	var heavy := false
	var hang: Node3D
	var swing := 0.0
	var swing_v := 0.0
	var lamp: MeshInstance3D
	var hum: NoiseLoop


var level := 1
var has: Dictionary = LEVELS[1]
var lanes: Array = has["lanes"]
var route: Route
var bars: Array[Bar] = []
var cars: Array[Car] = []
var socket_of: Array = [1, 0]        ## cable -> the socket its plug sits in, -1 none. THE FAULT: they are crossed
var hands := {}                       ## player -> cables held, the first one goes in first
var trust := [false, false, false]           ## the last coin in this lane opened this lane: its drivers pay by themselves again
var through := 0                      ## times the van has come through
var rammed := 0
var bonks := 0
var coins := 0
var treated := 0
var van: Camper
var plugs: Array[Node3D] = []
var cables := []                      ## per cable: its pieces
var board: Node3D
var _watch := []                      ## [lane, s until he looks whether his own bar went up]
var _levers: Array[Node3D] = []
var _lever_t := [1.0, 1.0, 1.0]
var power := true                     ## the fuse is in
var blown := 0                        ## times it has gone
var _fuse: Node3D
var _grip_t := 9.0                    ## s since somebody held the loose plug in
var dropped := 0                      ## times it fell out
var _siren := 0.0
var _siren_loop: NoiseLoop
var _beacon: MeshInstance3D
var _steam: Array[MeshInstance3D] = []
var _kettle := true
var _t := 0.0
var _said := {}                       ## what about -> until when nobody says it again
var _count := {}                      ## ... and how often, so the next line comes next
var _bonk_t := {}
var _van_z := 99.0
var _treat_t := 0.0
var _treat_rest := 0.0
var _stream := 0.0
var _rng := RandomNumberGenerator.new()
var snow := ToonMat.make(Color(0.80, 0.80, 0.83))
var white := ToonMat.make(Color(0.90, 0.90, 0.90))
var grey := ToonMat.make(Color(0.50, 0.50, 0.52))
var black := ToonMat.make(Color(0.07, 0.07, 0.08))
var road := ToonMat.make(Color(0.25, 0.25, 0.27))
var red := ToonMat.make(Color(0.85, 0.04, 0.04))
var lit := ToonMat.make(Color(1, 1, 1), 0.0, 0.4, Color(1, 1, 1))
var alarm := ToonMat.make(Color(1, 0.1, 0.1), 0.0, 0.4, Color(1, 0.05, 0.05))
var glow := ToonMat.make(Color(0.30, 0.30, 0.31))


## Builds the whole small map: ground, road, cars, van and both players' places.
static func gym(b: GymBuilder) -> Node3D:
	Landscape.height_fn = func(_x: float, _z: float) -> float: return 0.0
	Landscape.EXTENT = 1200.0
	Landscape.setup(null, null, [], [])
	b.network = RoadNetwork.new()
	b.route = b._road("home_lane", [Vector2(0, 300), Vector2(0, 100), Vector2(0, -100), Vector2(0, -300)], NAN, NAN)
	b.river = Route.new(PackedVector2Array([Vector2(-420, -520), Vector2(-300, -400), Vector2(-180, -330)]), false, Landscape.base_height, NAN, NAN, 40)
	b.river.make_monotonic_descending()
	Landscape.setup(b.network, b.river, [], [])
	Landscape.set_pads([])
	b.world = Node3D.new()
	b.world.name = "World"
	b.world.add_to_group("world_root")
	b.world.add_child(b._environment())
	b.world.add_child(b._sun())
	b.world.add_child(Landscape.build_terrain())
	var field := ToonMat.make(Color(0.70, 0.70, 0.73)).duplicate() as StandardMaterial3D      # all of it under snow
	field.cull_mode = BaseMaterial3D.CULL_DISABLED
	for tile: MeshInstance3D in b.world.get_node("Terrain/TerrainMesh").get_children():
		tile.material_override = field
	b.world.add_child(Landscape.build_river())
	var toy = build(b.world, Transform3D.IDENTITY, b.route, b.level())
	b._world_edge()
	b.camper_spawn = Transform3D(Basis(), Vector3(toy.lanes[0], 0.8, toy.has["van"]))
	b.poi["camper_spawn"] = b.camper_spawn.origin
	b.player_spawns.append(Transform3D(Basis(Vector3.UP, 0.1), Vector3(-0.5, 0.25, 12.5)))
	b.player_spawns.append(Transform3D(Basis(Vector3.UP, -0.2), Vector3(0.6, 0.25, 14.0)))
	return b.world


## The booth with its lanes, tunnels and drivers, at a place of its own.
static func build(parent: Node3D, at: Transform3D, r: Route, which := 1):
	var toy := new()
	toy.level = which
	toy.has = LEVELS[which]
	toy.lanes = toy.has["lanes"]
	toy.socket_of = (toy.has["plugs"] as Array).duplicate()
	toy.name = "TollBooth"
	toy.transform = at
	toy.route = r
	parent.add_child(toy)
	return toy


func _ready() -> void:
	process_physics_priority = 10             # after the players: its word about the bar on a shoulder is the last one
	_rng.seed = 7
	_ground()
	_booth()
	for k in lanes.size():
		_lane(k)
	if not has["dead"]:
		_board()
	_queue()


# --- what stands there

func _ground() -> void:
	var right: float = has["right"]
	var wide := right + 6.2
	var mid := (right - 6.2) * 0.5
	add_child(Build.box(Vector3(wide, 0.04, 250), road, Vector3(mid, 0.02, 0), Vector3.ZERO, "Plaza"))
	if lanes.size() > 2:
		add_child(Build.box(Vector3(1.5, 0.05, 7.0), grey, Vector3(6.3, 0.045, 1.4), Vector3.ZERO, "Island2"))
	add_child(Build.box(Vector3(2.5, 0.05, 11.0), grey, Vector3(0, 0.045, 3.2), Vector3.ZERO, "Island"))
	for z: float in [-60.0, -38.0, -19.0, 24.0, 41.0, 59.0, 78.0]:
		for k in range(1, lanes.size()):
			add_child(Build.box(Vector3(0.14, 0.01, 4.5), white, Vector3((lanes[k - 1] + lanes[k]) * 0.5, 0.045, z), Vector3.ZERO, "Dash"))
	# ploughed up on both sides, no two heaps alike
	for s: int in [-1, 1]:
		var z := -46.0
		while z < 62.0:
			var r := _rng.randf_range(1.3, 2.3)
			var x := right + r * 0.35 if s > 0 else -7.8 - r * 0.35
			add_child(Build.sphere(r, snow, Vector3(x, _rng.randf_range(-0.35, 0.0), z), Vector3(1.0, 0.62, _rng.randf_range(1.1, 1.7)), "Heap"))
			z += r * _rng.randf_range(1.1, 1.5)
		var wall := StaticBody3D.new()
		wall.name = "Bank"
		wall.add_child(_shape(Vector3(1.6, 1.4, 108), Vector3(right + 0.5 if s > 0 else -8.2, 0.5, 8)))
		add_child(wall)
	# a tunnel at either end: cars come out of it and go into it
	for s: int in [-1, 1]:
		var t := Node3D.new()
		t.name = "Tunnel"
		t.position = Vector3(mid, 0, s * 92.0)
		add_child(t)
		t.add_child(Build.box(Vector3(wide, 5.2, 0.3), black, Vector3(0, 2.6, s * 34.0)))
		for w: int in [-1, 1]:
			t.add_child(Build.solid_box(Vector3(1.2, 5.6, 34), black, Vector3(w * (wide * 0.5 + 0.6), 2.8, s * 17.0)))
			t.add_child(Build.box(Vector3(1.8, 6.2, 1.0), grey, Vector3(w * (wide * 0.5 + 0.7), 3.1, 0)))
			t.add_child(Build.sphere(9.0, snow, Vector3(w * (wide * 0.5 + 8.7), -1.0, s * 9.0), Vector3(1.0, 0.9, 1.0)))
		t.add_child(Build.box(Vector3(wide + 2.0, 0.5, 34), black, Vector3(0, 5.5, s * 17.0)))
		t.add_child(Build.box(Vector3(wide + 3.2, 1.2, 1.0), grey, Vector3(0, 5.8, 0)))
		t.add_child(Build.sphere(11.0, snow, Vector3(1.5, 3.0, s * 13.0), Vector3(1.4, 0.55, 1.1)))


func _shape(size: Vector3, at: Vector3) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position = at
	return cs


func _booth() -> void:
	var b := Node3D.new()
	b.name = "Booth"
	b.position = BOOTH
	add_child(b)
	# the window wall (lane 0), the blind wall (lane 1), the front with its blind down, the doorway at the back
	b.add_child(Build.solid_box(Vector3(0.1, 0.95, 3.2), white, Vector3(-1.1, 0.475, 0)))
	b.add_child(Build.solid_box(Vector3(0.1, 0.45, 3.2), white, Vector3(-1.1, 2.275, 0)))
	for z: float in [-1.5, 1.5]:
		b.add_child(Build.solid_box(Vector3(0.1, 1.1, 0.2), white, Vector3(-1.1, 1.5, z)))
	b.add_child(Build.solid_box(Vector3(0.1, 2.5, 3.2), white, Vector3(1.1, 1.25, 0)))
	b.add_child(Build.solid_box(Vector3(2.3, 2.5, 0.1), white, Vector3(0, 1.25, -1.6)))
	for s: int in [-1, 1]:
		b.add_child(Build.solid_box(Vector3(0.6, 2.5, 0.1), white, Vector3(s * 0.85, 1.25, 1.6)))
	b.add_child(Build.solid_box(Vector3(2.7, 0.12, 3.8), black, Vector3(0, 2.56, 0)))
	b.add_child(Build.sphere(1.5, snow, Vector3(0.05, 2.58, 0.05), Vector3(0.92, 0.2, 1.27)))
	b.add_child(Build.box(Vector3(0.05, 2.0, 1.0), grey, Vector3(0.62, 1.05, 2.1), Vector3(0, 8, 0), "OpenDoor"))
	b.add_child(Build.box(Vector3(1.5, 1.1, 0.03), grey, Vector3(0, 1.65, -1.53), Vector3.ZERO, "BlindDown"))
	for k in 8:
		b.add_child(Build.box(Vector3(1.5, 0.015, 0.02), black, Vector3(0, 1.17 + k * 0.135, -1.51)))
	# the counter under the window
	b.add_child(Build.solid_box(Vector3(0.5, 0.06, 2.9), grey, Vector3(-0.8, 0.92, 0)))
	b.add_child(Build.solid_cyl(0.22, 0.5, black, Vector3(-0.25, 0.25, -0.95)))
	b.add_child(Build.box(Vector3(0.32, 0.012, 0.24), white, Vector3(-0.78, 0.957, 1.0), Vector3(0, 17, 0), "Paper"))
	b.add_child(Build.cyl(0.045, 0.09, white, Vector3(-0.68, 0.995, 0.72), Vector3.ZERO, 12, "Cup"))
	# his coat still hangs there, his cap on it
	b.add_child(Build.box(Vector3(0.34, 0.85, 0.13), black, Vector3(0.82, 1.35, 1.48), Vector3(0, 0, 3), "Coat"))
	b.add_child(Build.sphere(0.13, grey, Vector3(0.82, 1.86, 1.45), Vector3(1, 0.5, 1), "Cap"))
	# the kettle
	var kettle := Node3D.new()
	kettle.position = Vector3(-0.8, 0.95, -1.1)
	b.add_child(kettle)
	kettle.add_child(Build.cyl(0.15, 0.03, black, Vector3(0, 0.015, 0)))
	kettle.add_child(Build.sphere(0.12, grey, Vector3(0, 0.13, 0), Vector3(1, 0.95, 1)))
	kettle.add_child(Build.cyl(0.02, 0.14, grey, Vector3(0, 0.17, 0.13), Vector3(50, 0, 0), 8))
	kettle.add_child(Build.box(Vector3(0.02, 0.02, 0.18), black, Vector3(0, 0.29, 0)))
	var steam := StandardMaterial3D.new()
	steam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	steam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	steam.albedo_color = Color(1, 1, 1, 0.28)
	for k in 5:
		var puff := Build.sphere(0.05, steam)
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		kettle.add_child(puff)
		_steam.append(puff)
	if not has.get("plain", false):
		kettle.add_child(Build.interact_area(Vector3(0.35, 0.4, 0.4), Vector3(0, 0.15, 0), "Kettle", _on_kettle, "Kettle"))
	# the microphone
	var mic := Node3D.new()
	mic.position = Vector3(-0.85, 0.95, 0.35 if lanes.size() < 3 else 0.55)
	b.add_child(mic)
	mic.add_child(Build.cyl(0.07, 0.03, black, Vector3(0, 0.015, 0)))
	mic.add_child(Build.cyl(0.012, 0.25, black, Vector3(0, 0.14, 0), Vector3(0, 0, 12), 6))
	mic.add_child(Build.sphere(0.04, grey, Vector3(-0.03, 0.28, 0)))
	mic.add_child(Build.interact_area(Vector3(0.25, 0.4, 0.3), Vector3(0, 0.18, 0), "Speak", _on_mic, "Mic"))
	# two levers that keep a bar up as long as they are held
	for k in (0 if has["dead"] or has.get("plain", false) else lanes.size()):
		var lever := Node3D.new()
		lever.name = "Lever%d" % k
		lever.position = Vector3(-0.72, 0.95, -0.68 + 0.38 * k + (0.08 if lanes.size() > 2 else 0.0))
		b.add_child(lever)
		lever.add_child(Build.box(Vector3(0.2, 0.05, 0.16), _paint(k), Vector3(0, 0.02, 0)))
		var stick := Node3D.new()
		lever.add_child(stick)
		stick.add_child(Build.cyl(0.014, 0.24, grey, Vector3(0, 0.12, 0), Vector3.ZERO, 8))
		stick.add_child(Build.sphere(0.035, _paint(k), Vector3(0, 0.25, 0)))
		_levers.append(stick)
		var a := Build.interact_area(Vector3(0.3, 0.38, 0.3), Vector3(0, 0.15, 0), "", func(_p: PlayerRig) -> void: pass, "LeverArea%d" % k)
		a.set_meta("prompt_fn", func(_p: PlayerRig) -> String: return "Hold to keep the bar up")
		a.set_meta("hold_fn", func(_p: PlayerRig, _dt: float) -> void: _lever_t[k] = 0.0)
		lever.add_child(a)
	# on the roof: a loudspeaker for each lane, and the alarm
	for s: int in [-1, 1]:
		b.add_child(Build.cone(0.24, 0.42, grey, Vector3(s * 1.15, 2.95, -1.3), Vector3(0, 0, s * 75.0)))
	b.add_child(Build.cyl(0.13, 0.08, black, Vector3(0, 2.93, 0.9)))
	if has["fuse"] > 0:
		_fuse_box(b)
	_beacon = Build.sphere(0.13, red, Vector3(0, 3.03, 0.9))
	b.add_child(_beacon)
	_siren_loop = NoiseLoop.new()
	_siren_loop.kind = NoiseLoop.Kind.HORN
	_siren_loop.volume_db = -6.0
	_siren_loop.position = Vector3(0, 3, 0.9)
	b.add_child(_siren_loop)


## Each cable's own colour; the third is striped, for one piece it takes turns.
func _paint(c: int, j := 0) -> Material:
	return white if c == 0 or (c == 2 and j % 2 == 0) else black


## By the door, low on the front wall: one big switch for all there is, and the kettle's lead goes into it as well.
func _fuse_box(b: Node3D) -> void:
	var at := Node3D.new()
	at.name = "Fuse"
	at.position = Vector3(0.78, 1.5, -1.5)
	b.add_child(at)
	at.add_child(Build.box(Vector3(0.34, 0.5, 0.08), black))
	at.add_child(Build.box(Vector3(0.06, 0.3, 0.03), grey, Vector3(0, 0, 0.05)))
	_fuse = Node3D.new()
	_fuse.position = Vector3(0, 0, 0.06)
	at.add_child(_fuse)
	_fuse.add_child(Build.box(Vector3(0.05, 0.05, 0.16), grey, Vector3(0, 0, 0.07)))
	_fuse.add_child(Build.box(Vector3(0.2, 0.07, 0.06), red, Vector3(0, 0, 0.16)))
	var a := Build.interact_area(Vector3(0.45, 0.6, 0.4), Vector3(0, 0, 0.15), "", func(p: PlayerRig) -> void: _fuse_in(p), "FuseArea")
	a.set_meta("prompt_fn", func(_p: PlayerRig) -> String: return "" if power else "Push the switch back up")
	at.add_child(a)
	for seg in [[Vector3(-0.78, 1.0, -1.28), Vector3(-0.78, 1.28, -1.5)], [Vector3(-0.78, 1.28, -1.5), Vector3(0.62, 1.33, -1.5)]]:
		var d: Vector3 = seg[1] - seg[0]
		var n := Build.cyl(0.014, d.length(), red, (seg[0] + seg[1]) * 0.5, Vector3.ZERO, 6, "KettleLead")
		n.basis = Basis(Quaternion(Vector3.UP, d.normalized()))
		b.add_child(n)


func _lane(k: int) -> void:
	var x: float = lanes[k] + PIVOT
	var bar := Bar.new()
	bar.k = k
	bar.heavy = k == has["heavy"]
	bars.append(bar)
	add_child(Build.solid_box(Vector3(0.34, 1.25, 0.34), grey, Vector3(x + 0.1, 0.625, 0), Vector3.ZERO, "Post"))
	add_child(Build.sphere(0.24, snow, Vector3(x + 0.1, 1.25, 0), Vector3(1, 0.4, 1)))
	bar.pivot = Node3D.new()
	bar.pivot.name = "Pivot%d" % k
	bar.pivot.position = Vector3(x, POST_Y, -0.28)
	add_child(bar.pivot)
	bar.pivot.add_child(Build.box(Vector3(0.5, 0.22, 0.14), black, Vector3(0.28, 0, 0), Vector3.ZERO, "Weight"))
	bar.pivot.add_child(Build.box(Vector3(0.45, 0.13, 0.09), white, Vector3(-0.2, 0, 0), Vector3.ZERO, "Stub"))
	bar.body = AnimatableBody3D.new()
	bar.body.name = "Bar%d" % k
	bar.body.sync_to_physics = false
	bar.body.add_child(_shape(Vector3(BAR - 0.4, 0.14, 0.08), Vector3(-0.4 - (BAR - 0.4) * 0.5, 0, 0)))
	_stripes(bar.body, Vector3.ZERO)
	if bar.heavy:                              # an iron rail under it, iced over
		bar.body.add_child(Build.box(Vector3(BAR - 0.7, 0.1, 0.12), black, Vector3(-0.3 - BAR * 0.5, -0.11, 0)))
		for j in 7:
			bar.body.add_child(Build.cone(0.025, 0.16 + 0.05 * (j % 3), snow, Vector3(-0.8 - j * 0.48, -0.23, 0), Vector3(180, 0, 0), 6))
	bar.body.set_meta("prompt", "Take it on your shoulder")
	bar.body.set_meta("prompt_fn", func(p: PlayerRig) -> String:
		if bar.a > 50.0 or p.seat != null or p in [bar.bearer, bar.mate]:
			return ""
		if bar.bearer == null:
			return "Take it on your shoulder"
		return "Lift with your friend" if bar.heavy and bar.mate == null else "")
	bar.body.set_meta("callback", func(p: PlayerRig) -> void: shoulder(k, p))
	bar.pivot.add_child(bar.body)
	# the crank on the post's far side from the cars
	bar.wheel = Node3D.new()
	bar.wheel.position = Vector3(x + 0.34, 0.95, 0)
	add_child(bar.wheel)
	bar.wheel.add_child(Build.cyl(0.05, 0.16, black, Vector3.ZERO, Vector3(0, 0, 90), 8))
	if bar.heavy:                              # its handle has snapped off and lies there
		bar.wheel.add_child(Build.box(Vector3(0.04, 0.08, 0.05), black, Vector3(0.07, 0.03, 0), Vector3(12, 0, 0)))
		add_child(Build.box(Vector3(0.05, 0.04, 0.3), black, Vector3(x + 0.75, 0.09, -0.75), Vector3(0, 35, 0), "SnappedHandle"))
	else:
		bar.wheel.add_child(Build.box(Vector3(0.04, 0.34, 0.05), black, Vector3(0.07, 0.15, 0)))
		bar.wheel.add_child(Build.cyl(0.03, 0.18, red, Vector3(0.16, 0.30, 0), Vector3(0, 0, 90), 8))
	var crank := Build.interact_area(Vector3(0.45, 0.8, 0.7), Vector3(x + 0.48, 0.98, 0), "", func(_p: PlayerRig) -> void: pass, "Crank%d" % k)
	crank.set_meta("prompt_fn", func(_p: PlayerRig) -> String: return "Hold to turn the crank")
	crank.set_meta("hold_fn", func(_p: PlayerRig, _dt: float) -> void: bar.cranked = 0.0)
	if bar.heavy:
		crank.free()
	else:
		add_child(crank)
	bar.hum = NoiseLoop.new()
	bar.hum.kind = NoiseLoop.Kind.ENGINE
	bar.hum.volume_db = -14.0
	bar.hum.max_distance = 30.0
	bar.hum.position = Vector3(x, 1, 0)
	add_child(bar.hum)
	# the coin machine by the driver's window, its cup full of coins it gave back
	var m := Node3D.new()
	m.name = "Machine%d" % k
	m.position = Vector3(x + 0.1, 0, SLOT_Z)
	add_child(m)
	var box := Build.solid_box(Vector3(0.4, 1.35, 0.5), _paint(k), Vector3(0, 0.675, 0), Vector3(0, 0, 2.0 if k == 1 else -1.0))
	if k == 2:
		for j in 3:
			m.add_child(Build.box(Vector3(0.41, 0.2, 0.51), black, Vector3(0, 0.25 + j * 0.4, 0), Vector3(0, 0, -1)))
	if has["dead"]:                            # somebody drove into it: it leans, its cable torn off
		m.rotation_degrees = Vector3(0, 0, -17)
		m.position.y = -0.04
		for j in 3:
			m.add_child(Build.cyl(0.02, 0.32, black, Vector3(0.05 + 0.1 * j, 0.10 + 0.05 * j, 0.36 + 0.1 * j), Vector3(50 + 20 * j, 30 * j, 20), 6, "TornCable"))
	box.set_meta("on_headbutt", func(p: PlayerRig) -> void: _butt(k, p))
	m.add_child(box)
	m.add_child(Build.sphere(0.27, snow, Vector3(0, 1.35, 0), Vector3(0.8, 0.35, 1)))
	m.add_child(Build.box(Vector3(0.02, 0.16, 0.05), red, Vector3(-0.21, 1.12, 0)))
	m.add_child(Build.box(Vector3(0.14, 0.08, 0.26), grey, Vector3(-0.25, 0.74, 0)))
	for j in 9:
		m.add_child(Build.cyl(0.03, 0.008, grey if j % 2 else white, Vector3(-0.25 + _rng.randf_range(-0.05, 0.05), 0.79 + 0.006 * j, _rng.randf_range(-0.09, 0.09)), Vector3(_rng.randf_range(-20, 20), 0, _rng.randf_range(-20, 20)), 10))
	m.add_child(Build.interact_area(Vector3(0.65, 0.8, 0.65), Vector3(-0.05, 1.0, 0), "Put a coin in", func(p: PlayerRig) -> void: coin(k, p), "Slot%d" % k))


func _stripes(n: Node3D, at: Vector3) -> void:
	for j in 8:
		var l := (BAR - 0.4) / 8.0
		n.add_child(Build.box(Vector3(l, 0.14, 0.08), red if j % 2 else white, at + Vector3(-0.4 - l * (j + 0.5), 0, 0)))


## On the blind wall: two sockets with a lamp each, and a cable from each machine.
func _board() -> void:
	board = Node3D.new()
	board.name = "Board"
	board.position = BOOTH + Vector3(1.03, 1.3, -0.3)
	add_child(board)
	board.add_child(Build.box(Vector3(0.05, 0.8, 1.3 if lanes.size() < 3 else 1.95), grey, Vector3(0, 0, 0)))
	for s in lanes.size():
		var at := _socket(s)
		board.add_child(Build.box(Vector3(0.03, 0.34, 0.34), _paint(s), at + Vector3(0.0, 0, 0)))
		if s == 2:
			for j in 3:
				board.add_child(Build.box(Vector3(0.032, 0.34, 0.06), black, at + Vector3(0.0, 0, -0.11 + 0.11 * j)))
		board.add_child(Build.cyl(0.07, 0.05, black if s != 1 else white, at + Vector3(-0.005, 0, 0), Vector3(0, 0, 90), 14))
		# which way its lane lies: an arrow towards the window, one towards the wall behind it
		bars[s].lamp = Build.sphere(0.055, glow, at + Vector3(0, 0.3, 0))
		board.add_child(bars[s].lamp)
		var a := Build.interact_area(Vector3(0.3, 0.42, 0.42), at + Vector3(-0.1, -0.02, 0), "", func(p: PlayerRig) -> void: use_socket(s, p), "Socket%d" % s)
		a.set_meta("prompt_fn", func(p: PlayerRig) -> String: return _socket_word(s, p))
		if has["loose"] >= 0:                    # only the plug that won't stay in asks for it
			a.set_meta("hold_fn", func(_p: PlayerRig, _dt: float) -> void:
				if _in_socket(s) == has["loose"]: _grip_t = 0.0)
		board.add_child(a)
	for c in lanes.size():
		var plug := Node3D.new()
		plug.name = "Plug%d" % c
		board.add_child(plug)
		plug.add_child(Build.cyl(0.055, 0.14, red, Vector3(-0.07, 0, 0), Vector3(0, 0, 90), 12))
		plug.add_child(Build.cyl(0.03, 0.08, _paint(c), Vector3(-0.17, 0, 0), Vector3(0, 0, 90), 8))
		var a := Build.interact_area(Vector3(0.3, 0.25, 0.3), Vector3(-0.08, 0, 0), "", func(p: PlayerRig) -> void: take_plug(c, p), "PlugArea%d" % c)
		a.set_meta("prompt_fn", func(_p: PlayerRig) -> String: return "Pick up the %s plug" % COLOURS[c] if _loose(c) else "")
		plug.add_child(a)
		plugs.append(plug)
		var line := []
		for j in 10:
			var piece := Build.cyl(0.02, 1.0, _paint(c, j), Vector3.ZERO, Vector3.ZERO, 6)
			board.add_child(piece)
			line.append(piece)
		cables.append(line)
	# ... and outside, along the ground, from each machine to the booth
	for c in lanes.size():
		var from := Vector3(lanes[c] + PIVOT + 0.1, 0.075, SLOT_Z + 0.25)
		var to := Vector3(-0.9 if c == 0 else 1.2, 0.075, BOOTH.z - 1.65 if c == 0 else BOOTH.z - 0.6 + 0.5 * (c - 1))
		var bits := 1 if c < 2 else 24
		for j in bits:
			_wire(from.lerp(to, float(j) / bits), from.lerp(to, float(j + 1) / bits), _paint(c, j))


func _wire(a: Vector3, b: Vector3, mat: Material) -> void:
	var d := b - a
	var n := Build.cyl(0.03, d.length(), mat, (a + b) * 0.5, Vector3.ZERO, 6)
	n.basis = Basis(Quaternion(Vector3.UP, d.normalized()))
	add_child(n)


func _socket(s: int) -> Vector3:
	return Vector3(-0.06, 0.02, ((lanes.size() - 1) * 0.5 - s) * 0.64)


func _queue() -> void:
	for row in has["queue"]:
		var c := Car.new()
		c.name = "Toll%d" % cars.size()
		c.lane = row[0]
		c.z = row[1]
		c.kind = row[2]
		c.look = row[3]
		c.mind = row[4]
		c.coat = [Color(0.86, 0.86, 0.88), Color(0.25, 0.25, 0.28), Color(0.55, 0.55, 0.58)][cars.size() % 3]
		c.paid = c.z < 5.0
		c.configure(route, 2, route.point_count() - 2, route.point_count() / 2, 1)
		add_child(c)
		c.set_meta("prompt", "Knock")
		c.set_meta("callback", func(_p: PlayerRig) -> void: _knock(c))
		cars.append(c)
		_place(c, 0.0)


# --- hands on things

func coin(k: int, by: Node3D) -> void:
	coins += 1
	var at := to_global(Vector3(lanes[k] + PIVOT - 0.1, 1.1, SLOT_Z))
	Sfx.play3d("glass", at, -2.0, 0.1, 1.5)
	print("[toll] coin %d in lane %d's slot, its plug sits in %d" % [coins, k, socket_of[k]])
	_send(k, OPEN_S)
	_watch.append([k, 1.5])
	if by is PlayerRig and coins % 5 == 0:
		_jackpot(k)
	if has["dead"]:                            # straight through and out at the bottom
		_spill(k, 1)
	if (socket_of[k] == -1 or not power) and by is PlayerRig:
		(by as PlayerRig).think("Clonk. Nothing at all.", 2.0)


## Current down cable k: whatever its plug sits in gets it.
func _send(k: int, secs: float) -> void:
	var s: int = k if Plant.on("toll_straight") else socket_of[k]
	if s < 0 or not power:
		return
	var b := bars[s]
	if b.motor <= 0.0:
		Sfx.play3d("latch", b.pivot.global_position, 0.0)
	b.motor = maxf(b.motor, secs)
	b.fed = k
	b.geared = false


func _butt(k: int, p: PlayerRig) -> void:
	Sfx.play3d("hit_metal_heavy", p.head.global_position, 0.0)
	p.think("It took that for a coin.", 2.0)
	_spill(k, 3)
	coin(k, null)


func _jackpot(k: int) -> void:
	Sfx.play3d("bell", to_global(Vector3(lanes[k] + PIVOT, 1.2, SLOT_Z)), 2.0, 0.0, 1.5)
	_spill(k, 26)
	_say_near(k, "jackpot")


## Real coins on the road; they lie there for a while.
func _spill(k: int, n: int) -> void:
	for j in n:
		var c := RigidBody3D.new()
		c.name = "Coin"
		c.collision_layer = 0
		c.collision_mask = 1
		c.mass = 0.05
		var cs := CollisionShape3D.new()
		var s := CylinderShape3D.new()
		s.radius = 0.05
		s.height = 0.02
		cs.shape = s
		c.add_child(cs)
		c.add_child(Build.cyl(0.05, 0.016, white if j % 3 else grey, Vector3.ZERO, Vector3.ZERO, 12))
		add_child(c)
		c.position = Vector3(lanes[k] + PIVOT - 0.38, 0.8, SLOT_Z + randf_range(-0.08, 0.08))
		c.linear_velocity = global_basis * Vector3(randf_range(-3.2, -0.8), randf_range(1.0, 3.6), randf_range(-1.6, 1.6))
		c.angular_velocity = Vector3(randf(), randf(), randf()) * 12.0
		get_tree().create_timer(25.0 + randf() * 8.0).timeout.connect(func() -> void:
			if is_instance_valid(c): c.queue_free())
		if j % 5 == 0:
			get_tree().create_timer(j * 0.05).timeout.connect(func() -> void: Sfx.play3d("glass", to_global(Vector3(lanes[k] + 1.6, 0.3, SLOT_Z)), -5.0, 0.3, 1.6))


func _on_kettle(p: PlayerRig) -> void:
	if not power:
		p.think("No current.", 2.0)
		return
	_kettle = not _kettle
	Sfx.play3d("click", p.head.global_position)
	p.think("Still hot. He can't be far." if not _kettle else "Tea for two, then.", 2.5)


## Said to the window; it comes out where the white cable goes.
func _on_mic(p: PlayerRig) -> void:
	var s: int = 0 if has["dead"] else socket_of[0] if power else -1
	Sfx.play3d("gurgle", p.head.global_position, -12.0, 0.1, 1.6)
	if s < 0:
		p.think("It's dead.", 2.0)
		return
	Sfx.play3d("gurgle", to_global(BOOTH + Vector3(1.3 * (-1 if s == 0 else 1), 2.9, -1.3)), 6.0, 0.1, 1.9)
	_say_near(s, "voice", 0.7, true)


func _loose(c: int) -> bool:
	return socket_of[c] < 0 and not hands.values().any(func(h: Array) -> bool: return c in h)


func _in_socket(s: int) -> int:
	return socket_of.find(s)


func _socket_word(s: int, p: PlayerRig) -> String:
	var c := _in_socket(s)
	if c >= 0:
		return "Hold the plug in" if c == has["loose"] else "Pull the plug"
	var h: Array = hands.get(p, [])
	return "Plug in the %s one" % COLOURS[h[0]] if not h.is_empty() else ""


func use_socket(s: int, p: PlayerRig) -> void:
	var c := _in_socket(s)
	var h: Array = hands.get(p, [])
	var at := board.to_global(_socket(s))
	if c >= 0 and c == has["loose"]:
		_grip_t = 0.0                          # it comes out by itself as soon as you let go
	elif c >= 0:
		socket_of[c] = -1
		hands[p] = h + [c]
		bars[s].motor = 0.0
		Sfx.play3d("pluck", at, 2.0)
		_spark(at)
	elif not h.is_empty():
		socket_of[h[0]] = s
		hands[p] = h.slice(1)
		_grip_t = 0.0
		Sfx.play3d("charger_plug", at, 2.0)
		_spark(at)
		# the motor twitches: you see and hear that something is there
		if bars[s].a < 1.0 and not bars[s].broken:
			bars[s].motor = 0.12 if power else 0.0
	print("[toll] plugs now: %s" % [socket_of])


## Nobody holds it: the worn plug sinks out of its socket and hangs there.
func _slips(dt: float) -> void:
	var c: int = has["loose"]
	if c < 0 or socket_of[c] < 0:
		return
	_grip_t += dt
	if _grip_t < (DROPS if not Plant.on("toll_glued") else INF):
		return
	var s: int = socket_of[c]
	socket_of[c] = -1
	bars[s].motor = 0.0
	dropped += 1
	var at := board.to_global(_socket(s))
	Sfx.play3d("pluck", at, 0.0, 0.1, 0.8)
	Sfx.play3d("hit_wood", at + Vector3.DOWN * 0.8, -6.0)
	_spark(at)
	print("[toll] the %s plug drops out" % COLOURS[c])


## One fuse for the motors and the kettle. Too much at once: bang, dark, and every bar that was up comes down.
func _load() -> int:
	return bars.filter(func(b: Bar) -> bool: return b.motor > 0.0).size() + (1 if _kettle else 0)


func _fuses() -> void:
	if has["fuse"] <= 0 or not power or _load() <= has["fuse"] or Plant.on("toll_nofuse"):
		return
	power = false
	blown += 1
	print("[toll] the fuse goes: %d motors, kettle %s" % [_load() - (1 if _kettle else 0), _kettle])
	for b in bars:
		b.motor = 0.0
	var at := _fuse.global_position
	Sfx.play3d("bang", at, 2.0, 0.1, 1.5)
	Sfx.play3d("glass", at, 0.0)
	for j in 3:
		_spark(at + global_basis * Vector3(0, 0, 0.1 * j))
	for k in bars.size():
		_say_near(k, "dark", 0.8 + k * 1.3, k == 0)


func _fuse_in(p: PlayerRig) -> void:
	if power:
		return
	power = true
	Sfx.play3d("latch", _fuse.global_position, 2.0)
	Sfx.play3d("bong", _fuse.global_position, -6.0)
	p.think("And the kettle's on again." if _kettle else "There we go.", 2.5)
	for b in bars:                             # a twitch in every motor that has a plug
		if _in_socket(b.k) >= 0 and b.a < 1.0 and not b.broken and not _kettle:
			Sfx.play3d("click", b.pivot.global_position)


func take_plug(c: int, p: PlayerRig) -> void:
	if _loose(c):
		hands[p] = (hands.get(p, []) as Array) + [c]
		Sfx.play3d("pickup", p.head.global_position)


func _spark(at: Vector3) -> void:
	for j in 5:
		var s := Build.sphere(0.018, lit)
		add_child(s)
		s.global_position = at
		var tw := s.create_tween()
		tw.tween_property(s, "global_position", at + global_basis * Vector3(randf_range(-0.5, -0.1), randf_range(-0.5, 0.2), randf_range(-0.3, 0.3)), 0.25)
		tw.tween_callback(s.queue_free)


func shoulder(k: int, p: PlayerRig) -> void:
	var b := bars[k]
	if b.broken or p.seat != null or p in [b.bearer, b.mate]:
		return
	if b.bearer != null:
		if b.heavy and b.mate == null:
			b.mate = p
			p.set_meta("holds_bar", true)
			b.took = Engine.get_physics_frames()
			p.add_collision_exception_with(b.body)
			Sfx.play3d("creak", b.pivot.global_position, 2.0, 0.1, 0.8)
			_say_near(k, "two", 0.8)
			print("[toll] both under bar %d" % k)
		return
	b.bearer = p
	p.set_meta("holds_bar", true)
	b.took = Engine.get_physics_frames()
	p.add_collision_exception_with(b.body)
	Sfx.play3d("creak", b.pivot.global_position, 0.0)
	Sfx.play3d("pickup", p.head.global_position)
	_say_near(k, "shoulder", 1.0)


func put_down(b: Bar) -> void:
	if b.bearer == null:
		return
	_steps_out(b, b.bearer)
	b.bearer = b.mate                          # whoever is left has it alone
	b.mate = null
	b.geared = false


func _steps_out(b: Bar, p: PlayerRig) -> void:
	if is_instance_valid(p):
		p.remove_meta("holds_bar")
		if b.body != null:
			p.remove_collision_exception_with(b.body)
		_bonk_t[p] = _t + 1.2                  # he steps out from under it


# --- every tick

func _physics_process(dt: float) -> void:
	_t += dt
	if van == null:
		van = get_tree().get_first_node_in_group("camper") as Camper
	_booth_tick(dt)
	_slips(dt)
	for k in _levers.size():
		_lever(k, dt)
	_fuses()
	for b in bars:
		_bar(b, dt)
	for w: Array in _watch.duplicate():
		w[1] -= dt
		if w[1] <= 0.0:
			_watch.erase(w)
			_looked(w[0])
	for c in cars:
		_drive(c, dt)
	_talk(dt)
	_van_through(dt)


## Whoever paid looks at his own bar: that decides whether the next one puts money in.
func _looked(k: int) -> void:
	var was: bool = trust[k]
	# up on somebody else's coin does not count
	trust[k] = not bars[k].broken and bars[k].a > 30.0 and bars[k].motor > 0.0 and (bars[k].fed == k or Plant.on("toll_anycoin"))
	if trust[k] and not was:
		_say_near(k, "works", 0.3, true)
	elif not trust[k] and not bars[k].broken:
		var other := -1
		for b in bars:
			if b.k != k and b.motor > 0.0 and b.a > 30.0 and b.k == socket_of[k]:
				other = b.k
		_say_near(k, "cheated" if other >= 0 else "stuck", 0.0, true)
		if other >= 0:
			_say_near(other, "lucky", 0.9, true)


func _lever(k: int, dt: float) -> void:
	_lever_t[k] += dt
	var held: bool = _lever_t[k] < 0.1
	_levers[k].rotation.z = lerpf(_levers[k].rotation.z, 0.6 if held else -0.35, minf(1.0, dt * 14.0))
	var s: int = socket_of[k]
	if held and s >= 0 and bars[s].motor > 0.0 and not Plant.on("toll_lever"):    # it keeps the current on, it can't start it
		bars[s].motor = maxf(bars[s].motor, 0.25)


func _bar(b: Bar, dt: float) -> void:
	# the coin ran out while somebody holds it half up: whoever still stands before it has to pay again
	if b.motor > 0.0 and b.motor <= dt and b.heavy and b.bearer != null and b.mate == null and not Plant.on("toll_paidstays"):
		for c in cars:
			if c.lane == b.k and c.z - c.body_half > b.pivot.position.z:
				c.paid = false
	b.motor = maxf(0.0, b.motor - dt)
	b.cranked += dt
	if b.lamp != null:
		b.lamp.material_override = lit if b.motor > 0.0 else glow
	var turns := b.cranked < 0.1
	if turns:
		b.wheel.rotation.x -= dt * 7.0
		if int(_t * 7.0) != int((_t - dt) * 7.0):
			Sfx.play3d("tick", b.wheel.global_position, -4.0)
	var was := b.a
	if b.broken:
		b.a = move_toward(b.a, UP if b.motor > 0.0 or turns else 0.0, 60.0 * dt)
		b.pivot.rotation_degrees.z = -b.a
		_hang(b, dt)
		return
	if b.bearer != null:
		_carry(b, dt)
	elif turns:
		b.a = minf(UP, b.a + 26.0 * dt)
		b.geared = true
		b.v = 0.0
		if was < 20.0 and b.a >= 20.0:
			_say_near(b.k, "crank", 0.0)
	elif b.motor > 0.0:
		# iced up: it pulls and shakes halfway; what somebody lifted past the ice it holds
		var iced: bool = b.heavy and not Plant.on("toll_light")
		b.a = minf(UP if not iced else maxf(b.a, HALF_UP), b.a + 62.0 * dt)
		b.v = 0.0
		if iced and absf(b.a - HALF_UP) < 1.0:
			b.a = HALF_UP + sin(_t * 31.0) * 0.6
			_say_near(b.k, "iced", 0.0)
	else:
		_lower(b, dt)
	b.hum.target = 0.7 if b.motor > 0.0 and absf(b.a - was) > 0.01 else 0.0
	_pushed_up(b)
	b.pivot.rotation_degrees.z = -b.a
	if was > 0.0 and b.a <= 0.0:
		Sfx.play3d("hit_metal_heavy" if b.v > 40.0 else "hit_metal", b.pivot.to_global(Vector3(-2, 0, 0)), 0.0)
		b.v = 0.0
		# down again before he got under it: his coin is used up, he has to pay again
		for c in cars:
			if c.lane == b.k and c.z - c.body_half > b.pivot.position.z and not Plant.on("toll_paidstays"):
				c.paid = false


## The motor lowers it evenly, the crank's ratchet slowly; with no plug in its motor it just drops.
func _lower(b: Bar, dt: float) -> void:
	if b.a <= 0.0:
		return
	var powered := _in_socket(b.k) >= 0 and power
	b.v = 15.0 if b.geared else 48.0 if powered else minf(190.0, b.v + 260.0 * dt)
	var to := maxf(0.0, b.a - b.v * dt)
	var under := _under(b, to)
	if under.is_empty():
		b.rests = false
		b.a = to
		return
	for n: Node3D in under:
		if n is PlayerRig:
			_bonk(b, n)
		elif not b.rests:
			b.rests = true
			_on_roof(b, n)


func _bonk(b: Bar, p: PlayerRig) -> void:
	if float(_bonk_t.get(p, 0.0)) > _t:
		return
	_bonk_t[p] = _t + 2.6
	bonks += 1
	b.a = minf(UP, b.a + 14.0)                  # it jumps off a hard head
	p.dazed_t = 1.1
	p.cam_roll += 0.16
	Sfx.play3d("hit_wood", p.head.global_position, 4.0)
	Sfx.play3d("hit_metal", p.head.global_position, 0.0, 0.1, 0.7)
	p.say("* BONK *", 1.6)
	_say_near(b.k, "roof", 9.0)
	print("[toll] bar %d bonks P%d" % [b.k, p.index + 1])


func _on_roof(b: Bar, n: Node3D) -> void:
	Sfx.play3d("bang", n.global_position + Vector3.UP * 1.6, 0.0, 0.1, 1.3)
	print("[toll] bar %d lands on %s" % [b.k, n.name])
	if n is Car:
		var c := n as Car
		c.man.startle()
		c.honk()
		_say(c, "roof")
		c.roofed = 1.0


## Who or what the bar would be in at this angle: cars, the van, people.
func _under(b: Bar, a: float) -> Array:
	if Plant.on("toll_ghost"):
		return []
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(BAR - 0.5, 0.12, 0.06)
	q.shape = box
	var turn := Basis(Vector3.BACK, deg_to_rad(-a))
	q.transform = global_transform * Transform3D(turn, b.pivot.position + turn * Vector3(-0.45 - (BAR - 0.5) * 0.5, 0, 0))
	q.collision_mask = 1 | 2 | 8
	q.exclude = [b.body.get_rid()]
	var out := []
	for h in get_world_3d().direct_space_state.intersect_shape(q, 12):
		var n: Object = h["collider"]
		if (n is Car or n is Camper or n is PlayerRig) and not n in [b.bearer, b.mate] and not n in out:
			out.append(n)
	return out


## What slides along beneath lifts it. A bar that is down is no roof rack: it stops them.
func _pushed_up(b: Bar) -> void:
	if b.a < 14.0 or b.bearer != null:
		return
	for j in 30:
		if b.a >= UP or not _under(b, b.a).any(func(n: Node3D) -> bool: return not n is PlayerRig):
			return
		b.a += 1.0


## The nearer you walk to its post the higher it goes. The heavy one asks for two, or for one and the motor.
func _carry(b: Bar, _dt: float) -> void:
	if b.mate != null and not _carries(b, b.mate):
		_steps_out(b, b.mate)
		b.mate = null
	if not _carries(b, b.bearer):
		if is_instance_valid(b.bearer):
			var at := to_local(b.bearer.global_position) - b.pivot.position
			print("[toll] bar %d slips off P%d: %.2f m from the post, %.2f m along the road, knocked %.1f" % [b.k, b.bearer.index + 1, -at.x, at.z, b.bearer.knocked_t])
		put_down(b)
		return
	var goal := _lift(b, b.bearer)
	if b.mate != null:
		goal = maxf(goal, _lift(b, b.mate))
	if b.heavy and b.motor > 0.0:
		goal = UP
	elif b.heavy and b.mate == null and not Plant.on("toll_light"):
		if goal > HALF_UP and b.a >= HALF_UP - 1.0 and float(_said.get("heavy", 0.0)) < _t:
			_said["heavy"] = _t + 6.0
			b.bearer.think("Too heavy. That's all I've got!", 2.5)
			Sfx.play3d("creak", b.pivot.global_position, 0.0)
			_say_near(b.k, "low", 1.0)
		goal = minf(goal, HALF_UP + sin(_t * 23.0) * 0.5)
	var to := move_toward(b.a, clampf(goal, 0.0, UP), 1.6)
	# a roof beneath it carries it
	if to > b.a or not _under(b, to).any(func(n: Node3D) -> bool: return not n is PlayerRig):
		b.a = to
	for p: PlayerRig in [b.mate, b.bearer]:
		if p == null:
			continue
		var text := "[%s]  Let the bar down" % p.dev.glyph("interact")
		if p.prompt_text != text:
			p.prompt_text = text
			p.prompt_changed.emit(text)
		if Engine.get_physics_frames() > b.took + 5 and p.dev.just_pressed("interact"):
			if p == b.mate:
				_steps_out(b, p)
				b.mate = null
			else:
				put_down(b)


func _carries(b: Bar, p: PlayerRig) -> bool:
	if not is_instance_valid(p) or p.seat != null or p.knocked_t > 0.0:
		return false
	var l := to_local(p.global_position)
	var d := b.pivot.position.x - l.x
	return d >= 0.15 and d <= BAR and absf(l.z - b.pivot.position.z) <= 1.1


func _lift(b: Bar, p: PlayerRig) -> float:
	var d := b.pivot.position.x - to_local(p.global_position).x
	return rad_to_deg(atan2((1.45 if p.crouching else SHOULDER) - POST_Y, maxf(0.3, d)))


## Down, or held half up by somebody who waits for the motor: then a coin is worth it.
func _wants_coin(b: Bar) -> bool:
	return b.motor <= 0.0 and (b.a < 5.0 or (b.heavy and b.bearer != null and b.a < HALF_UP + 2.0))


func _hang(b: Bar, dt: float) -> void:
	b.swing_v += (-9.0 * sin(b.swing) - 0.35 * b.swing_v) * dt
	b.swing += b.swing_v * dt
	b.hang.rotation.x = b.swing


# --- the van against the bar

## Fast enough and it snaps: the rest of it hangs on a string from its post from then on.
func _ram() -> void:
	if van == null:
		return
	var l := to_local(van.global_position)
	var v := global_basis.inverse() * van.linear_velocity
	for b in bars:
		if b.broken or absf(l.x - lanes[b.k]) > 2.6 or absf(v.z) < RAM:
			continue
		# its nose is 3.95 m before its origin, its back doors 2.9 m behind it
		var ahead := signf((global_basis.inverse() * -van.global_basis.z).z) == signf(v.z)
		var gap := absf(l.z - b.pivot.position.z) - (3.95 if ahead else 2.9)
		if signf(l.z - b.pivot.position.z) == signf(v.z) or gap > maxf(0.35, absf(v.z) * 0.07) or gap < -3.0:
			continue
		if not _under(b, b.a).is_empty() and b.a > 30.0:
			continue
		# would it hit: how high is the bar over the van's near side
		if POST_Y + (b.pivot.position.x - l.x - 1.12) * tan(deg_to_rad(b.a)) > 2.75:
			continue
		if not Plant.on("toll_steel"):
			snap(b, v)


func snap(b: Bar, v: Vector3) -> void:
	rammed += 1
	b.broken = true
	put_down(b)
	put_down(b)                                # the second one too
	var at := b.pivot.to_global(Vector3(-1.9, 0, 0))
	print("[toll] the van breaks bar %d at %.1f m/s" % [b.k, v.length()])
	b.body.queue_free()
	b.body = null
	van.linear_velocity *= 0.88
	Sfx.play3d("bang", at, 5.0)
	Sfx.play3d("crack", at, 4.0)
	b.hang = Node3D.new()
	b.hang.name = "HangingBar"
	b.hang.position = b.pivot.position + Vector3(-0.35, 0.1, 0)
	add_child(b.hang)
	b.hang.add_child(Build.cyl(0.008, 0.35, black, Vector3(0, -0.17, 0), Vector3.ZERO, 5))
	var piece := Node3D.new()
	piece.position = Vector3(0, -0.35, 0)
	piece.rotation_degrees = Vector3(0, 0, 62)
	b.hang.add_child(piece)
	for j in 2:
		piece.add_child(Build.box(Vector3(0.46, 0.14, 0.08), red if j % 2 else white, Vector3(-0.23 - 0.46 * j, 0, 0)))
	b.swing_v = clampf(-v.z * 0.5, -3.4, 3.4)          # along with the van, never over the post
	# the rest flies off in front of the van
	for j in 4:
		var bit := RigidBody3D.new()
		bit.name = "BarBit"
		bit.collision_layer = 0
		bit.collision_mask = 1
		bit.mass = 2.0
		var size := Vector3(0.9 if j % 2 else 0.5, 0.14, 0.08)
		bit.add_child(_shape(size, Vector3.ZERO))
		bit.add_child(Build.box(size, red if j % 2 else white))
		add_child(bit)
		bit.global_position = b.pivot.to_global(Vector3(-1.3 - 0.75 * j, 0.1, 0))
		bit.linear_velocity = global_basis * Vector3(randf_range(-2.5, 2.5), randf_range(3.0, 5.5), v.z * randf_range(0.9, 1.3))
		bit.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
	_siren = 9.0
	_say_near(b.k, "ram", 0.8, true)
	if bars.size() > 1:
		_say_near((b.k + 1) % bars.size(), "ram angry", 2.2, true)


# --- the drivers

func _place(c: Car, dt: float) -> void:
	c.put(global_transform * Transform3D(Basis(), Vector3(lanes[c.lane], 0.04, c.z)), dt)


## Could he get under it with half a hand to spare?
func clears(b: Bar, c: Car) -> bool:
	return b.broken or POST_Y + (PIVOT - c.half_width) * tan(deg_to_rad(b.a)) > c.high + (0.25 if c.z - c.body_half > 0.0 else 0.0)


func _drive(c: Car, dt: float) -> void:
	var b := bars[c.lane]
	var nose := c.z - c.body_half
	if c.z < -END:
		_again(c)
		return
	var gap := 60.0
	var who: Node3D = null
	for o in cars:
		if o != c and o.lane == c.lane and o.z < c.z:
			var g := nose - (o.z + o.body_half) - 1.5
			if g < gap:
				gap = g
				who = o
	if van != null and not Plant.on("toll_blind"):
		var l := to_local(van.global_position)
		var f :=global_basis.inverse() * -van.global_basis.z
		var along := absf(f.z) * 3.45 + absf(f.x) * 1.2
		var wide := absf(f.x) * 3.45 + absf(f.z) * 1.2
		if absf(l.x - lanes[c.lane]) < wide + c.half_width + 0.1 and l.y > -2.0:
			var mid := l.z + f.z * 0.5
			if mid < c.z and nose - (mid + along) - 1.6 < gap:
				gap = nose - (mid + along) - 1.6
				who = van
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		if p.seat != null or p.vehicle != null:
			continue
		var l := to_local(p.global_position)
		if absf(l.x - lanes[c.lane]) < c.half_width + 0.42 and l.z < c.z and nose - l.z - 1.1 < gap:
			gap = nose - l.z - 1.1
			who = p
	# it came down on his bonnet: he backs out from under it, and with no room behind he shoves on through
	var caught := not b.broken and nose < STOP - 0.5 and nose > -1.5 and b.a < 25.0 and b.motor <= 0.0 and b.bearer == null \
		and b.cranked > 0.1 and not clears(b, c) and not Plant.on("toll_caught")
	if caught:
		c.paid = false
		if _behind(c) > 0.5:
			c.speed = 0.0
			c.wait = 0.0
			c.z += 1.3 * dt
			_place(c, dt)
			return
		b.a = maxf(b.a, 14.0)
	# the bar: he stops before it until it is high enough for him
	if not caught and nose > -0.4 and not b.broken and (not clears(b, c) or (nose > STOP - 0.6 and b.motor <= 0.0 and b.bearer == null and b.cranked > 0.1)):
		if nose - STOP < gap:
			gap = maxf(0.0, nose - STOP) if nose > 0.1 else 0.0
			who = b.pivot
	var top := 8.5 if nose < -6.0 or nose > 30.0 else 5.0
	var want := clampf(sqrt(maxf(0.0, 2.0 * 2.6 * gap)), 0.0, top) if gap > 0.05 else 0.0
	c.speed = move_toward(c.speed, want, (7.5 if want < c.speed else 2.6) * dt)
	if gap <= 0.02:
		c.speed = 0.0
	c.z -= c.speed * dt
	c._show_brakes(c.speed < 0.3 or want < c.speed - 0.3)
	_place(c, dt)
	c.wait = c.wait + dt if c.speed < 0.05 else 0.0
	if who is PlayerRig and c.wait > 1.5:
		c.honk()
		_say(c, "move")
	_pays(c, b, nose)
	# he turns to whoever is nearest, and points at the bar
	var at := Vector3.INF
	var near := 14.0
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		var d := p.head.global_position.distance_to(c.man.global_position)
		if d < near:
			near = d
			at = p.head.global_position
	if near < 14.0 or c.wait > 0.0:
		c.man.tick(c, dt, at, b.pivot.to_global(Vector3(-1.5, 0, 0)) if c.wait > 1.0 and who == b.pivot else Vector3.INF, 0)


## m free behind him: the next one, the van, anybody on foot.
func _behind(c: Car) -> float:
	var back := c.z + c.body_half
	var room := 9.0
	for o in cars:
		if o != c and o.lane == c.lane and o.z > c.z:
			room = minf(room, o.z - o.body_half - back)
	var who: Array = get_tree().get_nodes_in_group("player").filter(func(p: PlayerRig) -> bool: return p.seat == null)
	if van != null:
		who.append(van)
	for n: Node3D in who:
		var l := to_local(n.global_position)
		var half := 3.95 if n is Camper else 0.4
		if l.z > c.z and absf(l.x - lanes[c.lane]) < c.half_width + (1.2 if n is Camper else 0.4):
			room = minf(room, l.z - half - back)
	return room


## First at the bar, he puts his coin in, if the last one here got what he paid for.
func _pays(c: Car, b: Bar, nose: float) -> void:
	if b.broken or c.paid or c.wait < 0.9 or nose > STOP + 0.9 or nose < 0.0:
		return
	if trust[c.lane]:
		if _wants_coin(b):
			c.paid = true
			coin(c.lane, c)
	elif c.wait > 3.0:
		_say(c, "no money")


## Out of sight in the far tunnel; it comes again out of the other one.
func _again(c: Car) -> void:
	c.speed = 0.0
	for o in cars:
		if o != c and o.lane == c.lane and o.z > END - 14.0:
			return
	if van != null and to_local(van.global_position).z > 75.0:
		return
	c.z = END
	c.paid = false
	c.round += 1
	_place(c, 0.0)
	c.reset_physics_interpolation()


func first(k: int) -> Car:
	var out: Car = null
	for c in cars:
		if c.lane == k and c.z + c.body_half > 0.0 and (out == null or c.z < out.z):
			out = c
	return out


func _knock(c: Car) -> void:
	Sfx.play3d("hit_metal", c.man.global_position)
	c.man.startle()
	_said.erase("knock")
	_say(c, "knock" if c.wait > 0.0 and c.round == 0 else "later" if trust[c.lane] else "later broken" if bars[c.lane].broken else "stuck")


func _say_near(k: int, about: String, after := 0.0, anyway := false) -> void:
	if after > 0.0:
		get_tree().create_timer(after, false, true).timeout.connect(func() -> void: _say_near(k, about, 0.0, anyway))
		return
	var c := first(k)
	if c != null and c.z < 30.0:
		if anyway:
			_said.erase(about)
		_say(c, about)


func _say(c: Car, about: String) -> void:
	if float(_said.get(about, -1.0)) > _t:
		return
	_said[about] = _t + (11.0 if about in ["stuck", "no money", "crank", "shoulder", "move"] else 5.0)
	var lines: Array = SAYS[about]
	var n: int = _count.get(about, 0)
	_count[about] = n + 1
	CarBubble.say(c, lines[n % lines.size()], 3.5, Vector3.ZERO, 2)


## Those at the bars say what is wrong; later, when it runs, somebody who comes by says so.
func _talk(dt: float) -> void:
	var still := false
	for k in lanes.size():
		var c := first(k)
		if c == null or c.z > 9.0:
			continue
		if c.wait > 4.0 and not trust[k] and not bars[k].broken:
			still = true
			if _t > 3.0 and fposmod(_t + k * 7.0, 14.0) < 0.05:
				_said.erase("stuck")
				_say(c, "stuck" if c.paid else "no money")
				if k == 1:
					c.honk()
	_stream = 0.0 if still else _stream + dt
	if _stream > 22.0:
		_stream = 0.0
		for k in lanes.size():
			var c := first(k)
			if c != null and c.z < 22.0 and c.round > 0 and (trust[k] or bars[k].broken):
				_say(c, "later" if trust[k] else "later broken")
				c.honk()
				return


func _lane_at(x: float) -> int:
	var best := 0
	for k in lanes.size():
		if absf(x - lanes[k]) < absf(x - lanes[best]):
			best = k
	return best


func _van_through(dt: float) -> void:
	if van == null:
		return
	_ram()
	var l := to_local(van.global_position)
	if _van_z > -4.5 and l.z <= -4.5 and _van_z < 20.0 and l.x > -6.2 and l.x < has["right"]:
		through += 1
		print("[toll] the van is through, %d" % through)
		var c := first(_lane_at(l.x))
		if c != null:
			c.honk()
			_say_near(c.lane, "bye easy" if has["dead"] else "bye", 0.6, true)
	_van_z = l.z
	# the van stands first in a lane that works: somebody in the queue treats them
	_treat_rest -= dt
	var k := _lane_at(l.x)
	var b := bars[k]
	var there: bool = l.z > 3.0 and l.z < 7.5 and absf(l.x - lanes[k]) < 1.4 and van.linear_velocity.length() < 0.4
	_treat_t = _treat_t + dt if there and trust[k] and _wants_coin(b) else 0.0
	if _treat_t > 2.5 and _treat_rest <= 0.0:
		var best: Car = null
		for c in cars:
			if absf(c.z - l.z) < 16.0 and (best == null or absf(c.z - l.z) < absf(best.z - l.z)):
				best = c
		if best != null:
			_treat_rest = 15.0
			treated += 1
			_said.erase("treat")
			_say(best, "treat")
			_throw_coin(best, k)


## His coin through the air into the slot of the van's lane.
func _throw_coin(c: Car, k: int) -> void:
	var n := Build.cyl(0.05, 0.016, white, Vector3.ZERO, Vector3.ZERO, 12)
	add_child(n)
	var from := to_local(c.man.global_position)
	var to := Vector3(lanes[k] + PIVOT - 0.12, 1.12, SLOT_Z)
	var fly := func(f: float) -> void:
		n.position = from.lerp(to, f) + Vector3.UP * 3.0 * 4.0 * f * (1.0 - f) * 0.7
		n.rotation.x = f * 30.0
	var tw := n.create_tween()
	tw.tween_method(fly, 0.0, 1.0, 1.1)
	tw.tween_callback(func() -> void:
		n.queue_free()
		coin(k, c))


# --- the booth itself

func _booth_tick(dt: float) -> void:
	for j in _steam.size():
		var f := fposmod(_t * 0.5 + j * 0.2, 1.0)
		_steam[j].visible = _kettle and power
		_steam[j].position = Vector3(sin(_t * 1.7 + j) * 0.03, 0.27 + f * 0.6, 0.18 + 0.05 * f)
		_steam[j].scale = Vector3.ONE * (0.4 + f * 1.1) * (1.0 - smoothstep(0.7, 1.0, f) * 0.95)
	if _fuse != null:
		_fuse.rotation.x = lerpf(_fuse.rotation.x, -0.6 if power else 0.7, minf(1.0, dt * 18.0))
	_siren = maxf(0.0, _siren - dt)
	_siren_loop.target = 0.8 if _siren > 0.0 else 0.0
	_siren_loop.pitch = 1.5 if fmod(_siren, 0.9) < 0.45 else 1.1
	_beacon.material_override = alarm if _siren > 0.0 and fmod(_siren, 0.45) < 0.25 else red
	if board == null:
		return
	for p: PlayerRig in hands.keys():
		if not is_instance_valid(p):
			hands.erase(p)
		elif p.seat != null or p.head.global_position.distance_to(board.global_position) > 2.6:
			if not (hands[p] as Array).is_empty():
				Sfx.play3d("pluck", p.head.global_position, 2.0, 0.1, 0.7)
				p.think("The cable's too short.", 2.0)
			hands.erase(p)
	for c in plugs.size():
		_plug(c)


func _plug(c: int) -> void:
	var plug := plugs[c]
	var foot := ((lanes.size() - 1) * 0.5 - c) * (1.0 if lanes.size() < 3 else 0.7)
	var at := Vector3(-0.07, -0.55, foot)            # hangs down off the board
	var turn := Basis(Vector3.BACK, 1.3)
	if socket_of[c] >= 0:
		at = _socket(socket_of[c]) + Vector3(-0.03, 0, 0)
		turn = Basis()
		if c == has["loose"]:                    # worn: it sags, and slides out bit by bit
			var out := clampf(_grip_t / DROPS, 0.0, 1.0)
			at.x -= 0.09 * out
			turn = Basis(Vector3.BACK, 0.08 + 0.35 * out + 0.03 * sin(_t * 31.0))
	else:
		for p: PlayerRig in hands:
			var i: int = (hands[p] as Array).find(c)
			if i >= 0:
				at = board.to_local(p.head.global_transform * Vector3(0.24 if i == 0 else -0.24, -0.26, -0.5))
				turn = board.global_basis.inverse() * p.head.global_basis * Basis(Vector3.UP, PI * 0.5)
	plug.transform = Transform3D(turn.orthonormalized(), at)
	# in a socket or a hand it is not in the way of what you look at
	(plug.get_node("PlugArea%d" % c) as Area3D).collision_layer = 4 if _loose(c) else 0
	# its cable: out of the floor on its own side, hanging to the plug
	var a := Vector3(-0.03, -1.25, foot)
	var z := plug.transform * Vector3(-0.2, 0, 0)
	var last := a
	for j in 10:
		var f := (j + 1) / 10.0
		var q := a.lerp(z, f) + Vector3(-0.22 * sin(f * PI), -0.10 * sin(f * PI), 0)
		var d := q - last
		(cables[c][j] as Node3D).transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())).scaled_local(Vector3(1, d.length() * 1.05, 1)), (last + q) * 0.5)
		last = q
