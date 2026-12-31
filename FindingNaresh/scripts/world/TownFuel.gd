class_name TownFuel
extends Node3D

## The town's petrol station (the user, 2026-12-23): shut, its pumps frozen.
## A price sign by the road, a canopy over two pump islands, a glazed shop. The
## door is locked. Anything hard and heavy enough goes through the glass: one of
## the rocks lying about, a head. The only can, partly filled, stands at the back
## behind the counter, not to be seen from outside: whoever climbs in has to look round
## (the user, 2026-12-24, List 6 no. 11). A roll of tape lies on the counter
## under its own little sign: it mends the van.
## Local frame: +Z faces the lane, the shop at the back.

const Rock = preload("res://scripts/items/Rock.gd")

const Tape = preload("res://scripts/items/TapeRoll.gd")
const BrakeBox = preload("res://scripts/items/BrakeBox.gd")
const BRAKES_AT := Vector3(-3.05, 1.195, -9.10)      ## on the first shelf unit's top board, the side facing the door

const FRONT := -6.5              ## z of the shop's glazed front
const BACK := -12.0
const SHOP_L := -6.0
const SHOP_R := 5.0
const SHOP_H := 3.4
const SILL := 0.55
const HEAD := 2.65
const DOOR_L := -0.05            ## the door's hinge side; 1.1 m wide
const DOOR_W := 1.1
const DOOR_H := 2.2
const SHELF := 0.75              ## top of the display shelf behind the glass
const COUNTER_PANE := 3          ## the pane in front of the counter and its tape
const CAN_AT := Vector3(3.6, 0.09, -10.6)     ## behind the counter; further back it shows through the far left pane
const CAN_LITRES := 16.0
const CANOPY_Y := 4.2            ## m clear under the canopy

const TAPE_AT := Vector3(3.35, 1.095, -9.42)   ## on its mat on the counter

const STONE := Color(0.66, 0.66, 0.67)     ## rough stones: paler than the dark forecourt, darker than the snow on them
const TRIED := Vector3(2.62, 1.42, FRONT)  ## somebody threw one before: a hole, cracks all round it

const TAP := 3.0                 ## m/s, for a rock: slower than this only knocks
const SMASH := 11.0              ## at once; between the two: first a star, then through


class Pane:
	var x := 0.0
	var w := 0.0
	var body: StaticBody3D = null
	var hits := 0
	var gone := false


var can: FuelCan = null          ## the only one, behind the counter
var tape: Carryable = null       ## on the counter
var brakes: Carryable = null     ## the box of brake discs, on the first shelf unit
var broken := false              ## a pane is out
var door_open := false
var rocks: Array[Carryable] = []
var _panes: Array[Pane] = []
var _live: Node3D = null         ## everything that moves or changes (never merged)
var _kicks: Array[StaticBody3D] = []
var _jambs: Array[StaticBody3D] = []     ## the wall either side of the door, and its leaf
var _door: Node3D = null
var _door_area: Area3D = null
var _hit_ms := -1000
var _t := 0.0


static func build(b) -> Node3D:
	var root := TownFuel.new()
	root.name = "TownFuel"
	var pos: Vector3 = b.TOWN_FUEL
	pos.y = b._h(pos.x, pos.z)
	var road: Vector3 = b._snap(b.network.road("home_lane"), Vector2(pos.x, pos.z))
	var to_road := road - pos
	to_road.y = 0.0
	root.basis = Basis.looking_at(-to_road, Vector3.UP)
	root.position = pos - to_road.normalized() * 3.0      # the levelled ground lies behind TOWN_FUEL (LevelLayout.PADS)
	root._live = Node3D.new()
	root._live.name = "Live"
	root.add_child(root._live)
	root._forecourt()
	root._sign()
	root._shop()
	root._inside()
	root._clutter()
	Build.join(root, ["Live"])
	b.world.add_child(root)
	b.poi["town_fuel"] = pos
	root._items(b)
	return root


# --- the look: development blocks, white, black and greys ----------------------

static func _white() -> Material:
	return ToonMat.dev(Color(0.93, 0.93, 0.94), 0.012)


static func _grey() -> Material:
	return ToonMat.dev(Color(0.60, 0.61, 0.64), 0.012)


static func _black() -> Material:
	return ToonMat.make(Color(0.14, 0.14, 0.16), 0.012)


static func _steel() -> Material:
	return ToonMat.make(Color(0.46, 0.47, 0.50), 0.008)


static func _snow() -> Material:
	return ToonMat.make(Color(0.96, 0.97, 0.99), 0.0)


static func _glass() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.80, 0.86, 0.90, 0.20)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.15
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _text(on: Node3D, text: String, at: Vector3, yaw: float, size: float, col := Color(0.10, 0.10, 0.12)) -> void:
	var l := Build.label3d(text, at, Vector3(0, yaw, 0), size, col)
	l.outline_size = 0
	on.add_child(l)


func _forecourt() -> void:
	add_child(Build.box(Vector3(26, 0.40, 16), ToonMat.dev(Color(0.40, 0.40, 0.43), 0.0), Vector3(0, -0.14, 1.4), Vector3.ZERO, "Forecourt"))
	# patches of blown snow, and oil under where cars stood
	for e in [[-10.5, 4.0, 2.4], [9.2, -2.5, 2.0], [-2.0, -4.6, 1.6], [3.6, 7.6, 1.9]]:
		add_child(Build.sphere(1.0, _snow(), Vector3(float(e[0]), 0.02, float(e[1])), Vector3(float(e[2]), 0.09, float(e[2]) * 0.6), "Blown"))
	add_child(Build.cyl(0.6, 0.012, ToonMat.make(Color(0.22, 0.22, 0.24), 0.0), Vector3(3.2, 0.065, 4.2), Vector3.ZERO, 14, "Oil"))

	# the canopy: two columns standing on the islands, a deep fascia, dead lights
	var mid_z := 1.5
	add_child(Build.box(Vector3(15.0, 0.22, 8.2), _grey(), Vector3(0, CANOPY_Y + 0.11, mid_z), Vector3.ZERO, "Soffit"))
	for s in [-1.0, 1.0]:
		add_child(Build.box(Vector3(15.4, 1.0, 0.2), _white(), Vector3(0, CANOPY_Y + 0.5, mid_z + s * 4.1), Vector3.ZERO, "Fascia"))
		add_child(Build.box(Vector3(15.46, 0.22, 0.26), _black(), Vector3(0, CANOPY_Y + 0.14, mid_z + s * 4.1), Vector3.ZERO, "FasciaBand"))
		add_child(Build.box(Vector3(0.2, 1.0, 8.0), _white(), Vector3(s * 7.6, CANOPY_Y + 0.5, mid_z), Vector3.ZERO, "FasciaEnd"))
		add_child(Build.box(Vector3(0.26, 0.22, 8.0), _black(), Vector3(s * 7.6, CANOPY_Y + 0.14, mid_z), Vector3.ZERO, "FasciaEndBand"))
		_text(self, "TOWN FUEL", Vector3(s * 7.72, CANOPY_Y + 0.62, mid_z), 90.0 * s, 0.62)
	add_child(Build.box(Vector3(14.9, 0.16, 7.8), _snow(), Vector3(0, CANOPY_Y + 1.0, mid_z), Vector3.ZERO, "RoofSnow"))
	_text(self, "TOWN FUEL", Vector3(-2.6, CANOPY_Y + 0.62, mid_z + 4.22), 0.0, 0.72)
	var dead := ToonMat.make(Color(0.74, 0.75, 0.77), 0.006)
	for lx in [-4.6, 0.1, 4.5]:
		for lz in [-0.6, 3.7]:
			if lx > 4.0 and lz > 3.0:
				# one hangs by its cable
				add_child(Build.box(Vector3(1.3, 0.09, 0.32), dead, Vector3(lx, CANOPY_Y - 0.24, lz), Vector3(4, 8, 17), "LightLoose"))
				add_child(Build.cyl(0.012, 0.3, _black(), Vector3(lx + 0.45, CANOPY_Y - 0.08, lz), Vector3.ZERO, 6, "Cable"))
			else:
				add_child(Build.box(Vector3(1.3, 0.07, 0.32), dead, Vector3(lx, CANOPY_Y - 0.035, lz), Vector3.ZERO, "Light"))

	for ix in [-4.2, 4.2]:
		add_child(Build.solid_box(Vector3(4.6, 0.16, 1.15), _white(), Vector3(ix, 0.08, mid_z), Vector3.ZERO, "Island"))
		add_child(Build.solid_box(Vector3(0.36, CANOPY_Y, 0.36), _white(), Vector3(ix, CANOPY_Y * 0.5, mid_z), Vector3.ZERO, "Column"))
		add_child(Build.box(Vector3(0.40, 0.9, 0.40), _black(), Vector3(ix, 0.6, mid_z), Vector3.ZERO, "ColumnFoot"))
		for s in [-1.0, 1.0]:
			# steel hoops guard the ends
			var ex: float = ix + s * 2.1
			add_child(Build.solid_cyl(0.06, 0.8, _steel(), Vector3(ex, 0.5, mid_z), Vector3(3.0 * s, 0, 0), "Guard"))
	_pump(Vector3(-5.35, 0.16, mid_z), 1.0, "1")
	_pump(Vector3(-3.0, 0.16, mid_z + 0.05), -1.0, "2")
	_pump(Vector3(3.05, 0.16, mid_z), -1.0, "3")
	_pump(Vector3(5.3, 0.16, mid_z - 0.04), 1.0, "4")
	_pump_paper(Vector3(-3.0, 0.93, mid_z + 0.05), 3.0)
	_pump_paper(Vector3(3.05, 0.93, mid_z), -4.0)


## A pump frozen and broken, to be seen: its pipe burst behind it, ice down the front, a dead display with a crack,
## the hose stiff as a rod, the nozzle in a lump of ice.
func _pump(at: Vector3, face: float, number: String) -> void:
	var p := Node3D.new()
	p.name = "Pump" + number
	p.position = at
	p.rotation.y = 0.0 if face > 0.0 else PI
	add_child(p)
	p.add_child(Build.solid_box(Vector3(0.80, 1.55, 0.50), _white(), Vector3(0, 0.775, 0), Vector3.ZERO, "PumpBody"))
	p.add_child(Build.box(Vector3(0.84, 0.16, 0.54), _black(), Vector3(0, 0.08, 0), Vector3.ZERO, "PumpFoot"))
	p.add_child(Build.box(Vector3(0.90, 0.34, 0.56), _black(), Vector3(0, 1.72, 0), Vector3.ZERO, "PumpHead"))
	p.add_child(Build.box(Vector3(0.80, 0.10, 0.50), _snow(), Vector3(0.02, 1.92, 0), Vector3.ZERO, "PumpSnow"))
	for s in [-1.0, 1.0]:
		p.add_child(Build.box(Vector3(0.52, 0.30, 0.03), _black(), Vector3(-0.06, 1.24, 0.255 * s), Vector3.ZERO, "Dial"))
		p.add_child(Build.box(Vector3(0.46, 0.012, 0.01), _steel(), Vector3(-0.06, 1.25, 0.273 * s), Vector3(0, 0, 24.0 * s), "DialCrack"))
		p.add_child(Build.box(Vector3(0.20, 0.010, 0.01), _steel(), Vector3(0.04, 1.20, 0.273 * s), Vector3(0, 0, -48.0 * s), "DialCrack"))
		# ice run down from the head over the dial's rim
		for i in 7:
			var long: float = [0.16, 0.30, 0.12, 0.22, 0.38, 0.14, 0.26][(i + int(number)) % 7]
			p.add_child(Build.cone(0.028, long, _ice(), Vector3(-0.36 + i * 0.12, 1.56 - long * 0.5, 0.285 * s), Vector3(180, 0, 0), 6, "Icicle"))
		_text(p, number, Vector3(0, 1.72, 0.29 * s), 0.0 if s > 0.0 else 180.0, 0.26, Color(0.93, 0.93, 0.94))
	# holster and nozzle on the right end; the hose loops from the head
	p.add_child(Build.box(Vector3(0.08, 0.34, 0.20), _black(), Vector3(0.43, 0.98, 0), Vector3.ZERO, "Holster"))
	# frozen stiff: it stands out from the pump instead of hanging
	var pts := [Vector3(0.44, 1.62, 0.12), Vector3(0.78, 1.46, 0.20), Vector3(0.98, 0.98, 0.24), Vector3(0.80, 0.62, 0.20),
		Vector3(0.50, 0.86, 0.06)]
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var c: Vector3 = pts[i + 1]
		var y := (c - a).normalized()
		var x := y.cross(Vector3.BACK).normalized()
		p.add_child(Build.node(_tube(0.02, a.distance_to(c) + 0.02), _black(), Transform3D(Basis(x, y, x.cross(y)), (a + c) * 0.5), "Hose"))
		if i < 3:                    # ice along it, icicles under it
			p.add_child(Build.node(_tube(0.034, a.distance_to(c) * 0.55), _ice(), Transform3D(Basis(x, y, x.cross(y)), (a + c) * 0.5), "HoseIce"))
			for k in 2:
				var h := 0.13 + 0.06 * ((i + k) % 3)
				p.add_child(Build.cone(0.016, h, _ice(), a.lerp(c, 0.3 + 0.4 * k) + Vector3(0, -h * 0.5, 0), Vector3(180, 0, 0), 6, "Icicle"))
	_burst(p)
	var hand := Node3D.new()
	hand.name = "Nozzle" + number
	hand.transform = p.transform * Transform3D(Basis(), Vector3(0.50, 1.0, 0))
	_live.add_child(hand)
	hand.add_child(Build.box(Vector3(0.05, 0.22, 0.05), _steel(), Vector3(0, 0, 0), Vector3(0, 0, -8), "Grip"))
	hand.add_child(Build.box(Vector3(0.05, 0.05, 0.16), _steel(), Vector3(0, 0.11, 0.03), Vector3.ZERO, "Head"))
	hand.add_child(Build.cyl(0.014, 0.2, _steel(), Vector3(-0.05, 0.05, 0.0), Vector3(0, 0, 40), 8, "Pipe"))
	# the nozzle sits in a lump of ice that holds it to the pump
	for e in [[Vector3(0.49, 0.94, 0.0), Vector3(0.10, 0.16, 0.13)], [Vector3(0.47, 1.10, 0.05), Vector3(0.08, 0.09, 0.09)], [Vector3(0.50, 0.78, 0.02), Vector3(0.055, 0.12, 0.07)]]:
		p.add_child(Build.sphere(1.0, _ice(), e[0], e[1], "NozzleIce"))
	var loose := Build.cone(0.022, 0.26, _ice(), Vector3(0, -0.28, 0.02), Vector3(180, 0, 0), 6, "LooseIcicle")
	hand.add_child(loose)
	var area := Build.interact_area(Vector3(1.25, 1.7, 0.95), Vector3(0.10, 0.95, 0), "Take the nozzle", func(_p): pass, "PumpArea" + number)
	area.set_meta("callback", func(who): _try_pump(hand, who))
	p.add_child(area)


static func _tube(r: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 8
	m.rings = 1
	return m


static func _ice() -> Material:
	return ToonMat.make(Color(0.80, 0.86, 0.91), 0.0, 0.25)


## The supply pipe comes out of the island beside the pump: split open, the water stands frozen as it shot out.
func _burst(p: Node3D) -> void:
	var at := Vector3(-0.62, 0, 0.12)
	p.add_child(Build.cyl(0.055, 0.46, _steel(), at + Vector3(0, 0.23, 0), Vector3.ZERO, 12, "PipeLow"))
	p.add_child(Build.cyl(0.055, 0.34, _steel(), at + Vector3(0.03, 0.86, 0), Vector3(0, 0, -9), 12, "PipeHigh"))
	p.add_child(Build.cyl(0.055, 0.26, _steel(), at + Vector3(0.14, 1.04, 0), Vector3(0, 0, 90), 12, "PipeIn"))
	for i in 6:                      # the metal bent open round the split
		var a := TAU * i / 6.0
		p.add_child(Build.box(Vector3(0.045, 0.15, 0.010), _steel(), at + Vector3(sin(a) * 0.075, 0.51, cos(a) * 0.075), Vector3(28.0 * cos(a), rad_to_deg(a), 0), "Torn"))
	p.add_child(Build.sphere(1.0, _ice(), at + Vector3(0, 0.58, 0.03), Vector3(0.12, 0.17, 0.12), "BurstIce"))
	for e in [[-0.10, 0.10, 0.50, -30.0], [-0.02, 0.17, 0.58, 0.0], [0.08, 0.13, 0.44, 24.0], [-0.15, 0.02, 0.38, -48.0]]:
		var h: float = e[2]
		p.add_child(Build.cone(0.045, h, _ice(), at + Vector3(float(e[0]), 0.60 - h * 0.5, float(e[1])), Vector3(180, 0, float(e[3]) * 0.3), 7, "BurstIcicle"))
	p.add_child(Build.sphere(1.0, _ice(), at + Vector3(-0.02, 0.01, 0.10), Vector3(0.34, 0.07, 0.36), "IceFloor"))


const TRIES := ["It's frozen on... maybe there's petrol somewhere else here.", "The pipe's burst... maybe there's a can in the shop.", "This pump's dead... maybe there's a can in the shop."]

## It answers every time: the nozzle rattles in its ice and stays on; the second pull breaks the icicle off it.
func _try_pump(hand: Node3D, who = null) -> void:
	if hand.has_meta("busy"):
		return
	hand.set_meta("busy", true)
	var n := int(hand.get_meta("tries", 0))
	hand.set_meta("tries", n + 1)
	var home := hand.position
	var at := hand.global_position
	Sfx.play3d("hit_metal", at, 0.0)
	var tw := create_tween()
	for k in 5:
		tw.tween_property(hand, "position", home + Vector3(0.012 if k % 2 == 0 else -0.008, 0.012, 0), 0.05)
		tw.parallel().tween_property(hand, "rotation:z", 0.07 if k % 2 == 0 else -0.07, 0.05)
	tw.tween_callback(func(): Sfx.play3d("crack", at, -10.0))
	tw.tween_property(hand, "position", home, 0.06)
	tw.parallel().tween_property(hand, "rotation:z", 0.0, 0.06)
	_crumbs(at, 7)
	var loose := hand.get_node_or_null("LooseIcicle") as Node3D
	if n >= 1 and loose != null:
		tw.tween_property(loose, "position:y", loose.position.y - 0.62, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			Sfx.play3d("glass", at + Vector3.DOWN * 0.8, -10.0, 0.05, 1.5)
			_crumbs(at + Vector3.DOWN * 0.75, 12)
			loose.queue_free())
	tw.tween_callback(func():
		hand.remove_meta("busy")
		if is_instance_valid(who) and who is PlayerRig:
			var empty: bool = who.held is FuelCan      # with a can along nobody wonders where to find one
			if not empty or who.held.litres < 1.0:
				who.think(TRIES[0 if empty else mini(n, TRIES.size() - 1)], 3.5, "", func() -> bool: return who.seat == null and (who.held is FuelCan) == empty and not (empty and who.held.litres >= 1.0)))


## Bits of ice off the pump.
func _crumbs(at: Vector3, n: int) -> void:
	var f := CPUParticles3D.new()
	f.one_shot = true
	f.amount = n
	f.lifetime = 0.7
	f.explosiveness = 0.9
	f.direction = Vector3.UP
	f.spread = 70.0
	f.initial_velocity_min = 0.4
	f.initial_velocity_max = 1.3
	f.gravity = Vector3(0, -9.8, 0)
	var m := BoxMesh.new()
	m.size = Vector3(0.022, 0.016, 0.02)
	f.mesh = m
	f.material_override = _ice()
	_live.add_child(f)
	f.global_position = at
	f.emitting = true
	f.finished.connect(f.queue_free)


## The owner's paper, taped to the pumps nearest the drive: the same words as on the shop's door.
func _pump_paper(at: Vector3, tilt: float) -> void:
	for s in [-1.0, 1.0]:
		var on := Node3D.new()
		on.name = "PumpPaper"
		on.position = at + Vector3(0, 0, 0.262 * s)
		on.rotation_degrees = Vector3(0, 0.0 if s > 0.0 else 180.0, tilt * s)
		add_child(on)
		on.add_child(Build.box(Vector3(0.62, 0.58, 0.006), ToonMat.make(Color(0.96, 0.96, 0.94), 0.0), Vector3.ZERO, Vector3.ZERO, "Paper"))
		for x in [-0.25, 0.25]:
			on.add_child(Build.box(Vector3(0.12, 0.045, 0.004), _black(), Vector3(x, 0.275, 0.005), Vector3(0, 0, 38.0 * signf(-x)), "PaperTape"))
		_text(on, "Pipes frozen.\nPump's done.\nGone to my\nsister's.", Vector3(0, 0, 0.007), 0.0, 0.098)


## The price sign by the road, square to the traffic: digits gone, one on the ground.
func _sign() -> void:
	var at := Vector3(10.6, 0, 7.6)
	add_child(Build.solid_box(Vector3(1.0, 0.5, 1.9), _grey(), at + Vector3(0, 0.25, 0), Vector3.ZERO, "SignFoot"))
	for s in [-1.0, 1.0]:
		add_child(Build.solid_box(Vector3(0.22, 7.6, 0.22), _black(), at + Vector3(0, 3.8, s * 0.72), Vector3.ZERO, "SignPost"))
	add_child(Build.box(Vector3(0.42, 1.5, 2.7), _black(), at + Vector3(0, 7.35, 0), Vector3.ZERO, "SignHead"))
	add_child(Build.box(Vector3(0.36, 2.5, 2.5), _white(), at + Vector3(0, 5.30, 0), Vector3.ZERO, "SignBoard"))
	add_child(Build.box(Vector3(0.46, 0.14, 2.7), _snow(), at + Vector3(0, 8.14, 0), Vector3.ZERO, "SignSnow"))
	var rows := [["PETROL", "1_ .9", 6.0], ["DIESEL", " _ .", 5.2], ["GAS", "", 4.4]]
	for s in [-1.0, 1.0]:
		var yaw: float = 90.0 * s
		_text(self, "TOWN", at + Vector3(0.22 * s, 7.70, 0), yaw, 0.72, Color(0.95, 0.95, 0.96))
		_text(self, "FUEL", at + Vector3(0.22 * s, 7.02, 0), yaw, 0.72, Color(0.95, 0.95, 0.96))
		for r in rows:
			var y: float = r[2]
			# seen from this side, left is +Z for the +X face
			_text(self, String(r[0]), at + Vector3(0.19 * s, y, 0.58 * s), yaw, 0.34)
			add_child(Build.box(Vector3(0.03, 0.56, 1.05), _black(), at + Vector3(0.185 * s, y, -0.60 * s), Vector3.ZERO, "Digits"))
			_text(self, String(r[1]), at + Vector3(0.205 * s, y, -0.60 * s), yaw, 0.46, Color(0.93, 0.93, 0.94))
	# a digit plate that came down
	add_child(Build.box(Vector3(0.34, 0.02, 0.52), _black(), at + Vector3(-1.25, 0.08, -0.7), Vector3(0, 34, 3), "FallenDigit"))
	var l := Build.label3d("7", at + Vector3(-1.25, 0.10, -0.7), Vector3(-90, 34, 0), 0.44, Color(0.93, 0.93, 0.94))
	l.outline_size = 0
	add_child(l)


# --- the shop -------------------------------------------------------------------

func _wall(x0: float, x1: float, y0: float, y1: float, nm: String, mat: Material) -> StaticBody3D:
	var w := Build.solid_box(Vector3(x1 - x0, y1 - y0, 0.2), mat, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, FRONT), Vector3.ZERO, nm)
	add_child(w)
	return w


func _shop() -> void:
	var white := _white()
	var mid_z := (FRONT + BACK) * 0.5
	var mid_x := (SHOP_L + SHOP_R) * 0.5
	var depth := FRONT - BACK
	add_child(Build.box(Vector3(SHOP_R - SHOP_L, 0.08, depth), _grey(), Vector3(mid_x, 0.03, mid_z), Vector3.ZERO, "ShopFloor"))
	for x in [SHOP_L, SHOP_R]:
		add_child(Build.solid_box(Vector3(0.2, SHOP_H, depth + 0.2), white, Vector3(x, SHOP_H * 0.5, mid_z), Vector3.ZERO, "SideWall"))
	add_child(Build.solid_box(Vector3(SHOP_R - SHOP_L, SHOP_H, 0.2), white, Vector3(mid_x, SHOP_H * 0.5, BACK), Vector3.ZERO, "BackWall"))
	var roof := Build.solid_box(Vector3(SHOP_R - SHOP_L + 0.8, 0.26, depth + 0.9), _black(), Vector3(mid_x, SHOP_H + 0.13, mid_z), Vector3.ZERO, "ShopRoof")
	(roof.get_child(0) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # daylight inside: the can must be seen
	add_child(roof)
	var top := Build.box(Vector3(SHOP_R - SHOP_L + 0.6, 0.16, depth + 0.7), _snow(), Vector3(mid_x, SHOP_H + 0.32, mid_z), Vector3.ZERO, "ShopSnow")
	top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(top)

	# the front: low wall, glass, header; the door between the two windows
	var dl := DOOR_L
	var dr := DOOR_L + DOOR_W
	_wall(SHOP_L, -5.6, 0.0, HEAD, "Pier", white)
	_jambs.append(_wall(-0.55, dl, 0.0, HEAD, "Pier", white))
	_jambs.append(_wall(dr, 1.55, 0.0, HEAD, "Pier", white))
	_wall(4.6, SHOP_R, 0.0, HEAD, "Pier", white)
	_wall(dl, dr, DOOR_H, HEAD, "DoorHead", white)
	_wall(SHOP_L, SHOP_R, HEAD, SHOP_H, "Header", white)
	_kicks.append(_wall(-5.6, -0.55, 0.0, SILL, "KickL", _black()))
	_kicks.append(_wall(1.55, 4.6, 0.0, SILL, "KickR", _black()))
	add_child(Build.box(Vector3(5.6, 0.62, 0.10), _black(), Vector3(-2.7, 3.03, FRONT + 0.14), Vector3.ZERO, "ShopSign"))
	_text(self, "SHOP", Vector3(-2.7, 3.03, FRONT + 0.20), 0.0, 0.46, Color(0.95, 0.95, 0.96))
	_glazing(-5.6, -0.55, 3)
	_glazing(1.55, 4.6, 2)
	_build_door()


func _glazing(x0: float, x1: float, n: int) -> void:
	var w := (x1 - x0) / n
	for i in n + 1:
		add_child(Build.box(Vector3(0.07, HEAD - SILL, 0.14), _black(), Vector3(x0 + w * i, (SILL + HEAD) * 0.5, FRONT), Vector3.ZERO, "Mullion"))
	for y in [SILL + 0.03, HEAD - 0.03]:
		add_child(Build.box(Vector3(x1 - x0, 0.06, 0.16), _black(), Vector3((x0 + x1) * 0.5, y, FRONT), Vector3.ZERO, "Rail"))
	for i in n:
		var p := Pane.new()
		p.x = x0 + w * (i + 0.5)
		p.w = w
		var k := _panes.size()
		_panes.append(p)
		p.body = Build.solid_box(Vector3(w - 0.05, HEAD - SILL - 0.08, 0.05), _glass(), Vector3(p.x, (SILL + HEAD) * 0.5, FRONT), Vector3.ZERO, "Glass%d" % k)
		var sheet := p.body.get_child(0) as MeshInstance3D
		sheet.scale.z = 0.3
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# frost creeping up from the bottom corners
		var frost := ToonMat.glow(Color(0.9, 0.93, 0.97), 0.16)
		for s in [-1.0, 1.0]:
			p.body.add_child(Build.box(Vector3(w * 0.34, 0.20 + 0.05 * (k % 3), 0.02), frost, Vector3(s * w * 0.31, -(HEAD - SILL) * 0.5 + 0.17, 0.0), Vector3.ZERO, "Frost"))
		p.body.set_meta("on_hit", func(item, speed: float): _thing_hits(k, item, speed))
		p.body.set_meta("on_headbutt", func(who): _head_hits(k, who))
		# a stone in the hand, looking at the glass: it says what the two are for
		p.body.set_meta("held_prompt_fn", func(_p, item) -> String:
			return "Throw it through the glass" if item is Carryable and item.kind == "rock" else "")
		p.body.set_meta("held_action", func(who, _item, _delta: float, first: bool) -> void:
			if first:
				who.throw_held())
		_live.add_child(p.body)


func _build_door() -> void:
	_door = Node3D.new()
	_door.name = "Door"
	_door.position = Vector3(DOOR_L, 0, FRONT)
	_live.add_child(_door)
	var leaf := Build.solid_box(Vector3(DOOR_W - 0.04, DOOR_H - 0.06, 0.07), _black(), Vector3(DOOR_W * 0.5, DOOR_H * 0.5, 0), Vector3.ZERO, "Leaf")
	_door.add_child(leaf)
	_jambs.append(leaf)
	leaf.add_child(Build.box(Vector3(0.05, 0.34, 0.16), _steel(), Vector3(0.42, -0.05, 0), Vector3.ZERO, "Handle"))
	leaf.add_child(Build.box(Vector3(0.22, 0.05, 0.05), _steel(), Vector3(0.40, 0.32, -0.06), Vector3.ZERO, "Bolt"))
	# the owner's note, taped on not quite straight
	leaf.add_child(Build.box(Vector3(0.46, 0.56, 0.006), ToonMat.make(Color(0.94, 0.94, 0.92), 0.0), Vector3(-0.06, 0.42, 0.040), Vector3(0, 0, 3), "Paper"))
	var note := Build.label3d("CLOSED\n\nPipes frozen.\nPump's done.\nGone to my\nsister's.\n- Mani", Vector3(-0.06, 0.42, 0.046), Vector3(0, 0, 3), 0.062, Color(0.12, 0.12, 0.16))
	note.outline_size = 0
	leaf.add_child(note)
	_door_area = Build.interact_area(Vector3(DOOR_W, DOOR_H, 0.34), Vector3(DOOR_L + DOOR_W * 0.5, DOOR_H * 0.5, FRONT), "Shop door", func(p): _try_door(p), "ShopDoor")
	_door_area.set_meta("prompt_fn", func(p) -> String: return "Slide the bolt" if _is_inside(p) else "Shop door")
	_door_area.set_meta("door", true)
	# with the can in your hands too: this is the way it goes out
	_door_area.set_meta("held_prompt_fn", func(p, _item) -> String: return "Slide the bolt" if _is_inside(p) else "")
	_door_area.set_meta("held_action", func(p, _item, _delta: float, first: bool): if first: _try_door(p))
	_live.add_child(_door_area)
	# snow blown up against it
	add_child(Build.sphere(1.0, _snow(), Vector3(0.7, 0.0, FRONT + 0.45), Vector3(1.25, 0.34, 0.55), "Drift"))
	add_child(Build.sphere(1.0, _snow(), Vector3(-0.5, 0.0, FRONT + 0.35), Vector3(0.9, 0.20, 0.40), "Drift2"))


func _is_inside(p: Node3D) -> bool:
	var at := to_local(p.global_position)
	return at.z < FRONT and at.z > BACK and at.x > SHOP_L and at.x < SHOP_R


func _try_door(p: Node3D) -> void:
	if door_open:
		return
	if _is_inside(p):
		_open_door(false)
		return
	Sfx.play3d("latch", _door.global_position, 0.0)
	var tw := create_tween()
	for a in [0.7, -0.5, 0.6, 0.0]:
		tw.tween_property(_door, "rotation:y", deg_to_rad(float(a)), 0.05)


func _open_door(quiet: bool) -> void:
	door_open = true
	_door_area.collision_layer = 0
	_flag("town_door", true)
	_passes(_jambs)              # it caught on the door frame and was torn out of the hands
	var to := deg_to_rad(100.0)          # inwards, away from the snow
	if quiet:
		_door.rotation.y = to
		return
	Sfx.play3d("latch", _door.global_position, 2.0)
	var tw := create_tween()
	tw.tween_interval(0.25)
	tw.tween_callback(func(): Sfx.play3d("creak", _door.global_position, -2.0))
	tw.tween_property(_door, "rotation:y", to, 0.9).set_trans(Tween.TRANS_SINE)


## Shelves almost bare: people took what they could carry.
func _inside() -> void:
	var white := _white()
	var steel := _steel()
	# the display shelf behind the left-hand panes
	add_child(Build.solid_box(Vector3(3.2, 0.06, 0.55), white, Vector3(-3.75, SHELF - 0.03, FRONT - 0.55), Vector3.ZERO, "Display"))
	for x in [-5.2, -3.75, -2.3]:
		add_child(Build.box(Vector3(0.05, SHELF - 0.06, 0.45), steel, Vector3(x, (SHELF - 0.06) * 0.5, FRONT - 0.55), Vector3.ZERO, "DisplayLeg"))
	add_child(Build.box(Vector3(0.22, 0.16, 0.18), _black(), Vector3(-4.85, SHELF + 0.08, FRONT - 0.6), Vector3(0, 22, 0), "OilBox"))
	add_child(Build.cyl(0.05, 0.02, steel, Vector3(-4.4, SHELF + 0.01, FRONT - 0.45), Vector3.ZERO, 10, "Lid"))
	# two shelf units down the middle, one pushed askew
	for e in [[Vector3(-3.4, 0, -9.3), 4.0], [Vector3(-0.9, 0, -9.7), -9.0]]:
		var u := Node3D.new()
		u.name = "Shelves"
		u.position = e[0]
		u.rotation_degrees.y = float(e[1])
		add_child(u)
		u.add_child(Build.solid_box(Vector3(1.7, 1.45, 0.06), white, Vector3(0, 0.725, 0), Vector3.ZERO, "ShelfBack"))
		for y in [0.18, 0.62, 1.06]:
			if y > 1.0:      # the top one carries the brake discs
				u.add_child(Build.solid_box(Vector3(1.7, 0.03, 0.66), white, Vector3(0, y, 0), Vector3.ZERO, "ShelfBoard"))
			else:
				u.add_child(Build.box(Vector3(1.7, 0.03, 0.66), white, Vector3(0, y, 0), Vector3.ZERO, "ShelfBoard"))
	var tins := [Vector3(-3.95, 0.71, -9.05), Vector3(-3.75, 0.71, -9.15), Vector3(-2.8, 1.15, -9.1), Vector3(-1.3, 0.27, -9.4), Vector3(-0.5, 0.71, -9.55), Vector3(-1.9, 0.12, -8.5)]
	for i in tins.size():
		var last := i == tins.size() - 1
		add_child(Build.cyl(0.045, 0.13, steel, tins[i], Vector3(90, 40, 0) if last else Vector3.ZERO, 10, "Tin"))
	add_child(Build.box(Vector3(0.30, 0.20, 0.24), _grey(), Vector3(-2.3, 0.17, -10.6), Vector3(0, 31, 0), "Carton"))
	# wall shelf at the back, bare but for a box
	for y in [1.0, 1.5]:
		add_child(Build.box(Vector3(3.6, 0.04, 0.35), white, Vector3(-3.4, y, BACK + 0.28), Vector3.ZERO, "WallShelf"))
	add_child(Build.box(Vector3(0.26, 0.18, 0.2), _black(), Vector3(-4.3, 1.11, BACK + 0.28), Vector3(0, -14, 0), "Box"))
	# the counter, its till open and empty
	add_child(Build.solid_box(Vector3(2.5, 1.0, 0.65), white, Vector3(3.0, 0.5, -9.6), Vector3.ZERO, "Counter"))
	add_child(Build.solid_box(Vector3(2.6, 0.06, 0.75), _black(), Vector3(3.0, 1.03, -9.6), Vector3.ZERO, "CounterTop"))
	add_child(Build.box(Vector3(0.42, 0.24, 0.36), steel, Vector3(2.5, 1.18, -9.65), Vector3(0, 6, 0), "Till"))
	add_child(Build.box(Vector3(0.38, 0.06, 0.26), _black(), Vector3(2.52, 1.09, -9.9), Vector3(0, 6, 0), "TillDrawer"))
	# (a stool lay behind it by the second can: its steel leg read as a tool to take. Gone: List 5 no. 11)
	# the white cutting mat the tape lies on, square to the counter's edge
	add_child(Build.box(Vector3(0.42, 0.006, 0.30), white, TAPE_AT + Vector3(0, -0.032, 0), Vector3.ZERO, "TapeMat"))
	_tape_sign()
	for e in [[1.4, -8.1, 20.0], [0.6, -8.9, -35.0], [2.2, -8.4, 70.0]]:
		add_child(Build.box(Vector3(0.21, 0.004, 0.30), ToonMat.make(Color(0.90, 0.90, 0.89), 0.0), Vector3(float(e[0]), 0.076, float(e[1])), Vector3(0, float(e[2]), 0), "Sheet"))


## The shop's own card behind the tape, leaning back on its strut: what it is good for
## (the user, 2026-12-24, List 6 no. 12). Read from the counter and through the window.
func _tape_sign() -> void:
	var s := Node3D.new()
	s.name = "TapeSign"
	s.position = Vector3(TAPE_AT.x + 0.02, 1.062, -9.70)
	s.rotation_degrees = Vector3(-9, 3, 0)
	add_child(s)
	s.add_child(Build.box(Vector3(0.96, 0.46, 0.016), _black(), Vector3(0, 0.23, 0), Vector3.ZERO, "Edge"))
	s.add_child(Build.box(Vector3(0.92, 0.42, 0.016), ToonMat.make(Color(0.95, 0.95, 0.94), 0.0), Vector3(0, 0.23, 0.004), Vector3.ZERO, "Card"))
	s.add_child(Build.box(Vector3(0.10, 0.36, 0.012), _black(), Vector3(0, 0.17, -0.055), Vector3(17, 0, 0), "Strut"))
	_text(s, "STRONG TAPE", Vector3(0, 0.34, 0.016), 0.0, 0.122)
	_text(s, "mends a van when\nsomething breaks", Vector3(0, 0.145, 0.016), 0.0, 0.092)


func _clutter() -> void:
	var tyre := _black()
	# air and water, its hose coiled
	var post := Vector3(-11.0, 0, -2.6)
	add_child(Build.solid_box(Vector3(0.42, 1.3, 0.34), _white(), post + Vector3(0, 0.65, 0), Vector3(0, 24, 0), "AirPost"))
	add_child(Build.cyl(0.17, 0.05, tyre, post + Vector3(0.08, 1.05, 0.18), Vector3(90, 24, 0), 16, "AirDial"))
	_text(self, "AIR\nWATER", post + Vector3(0.075, 0.66, 0.175), 24.0, 0.13)
	var coil := TorusMesh.new()
	coil.inner_radius = 0.17
	coil.outer_radius = 0.25
	add_child(Build.node(coil, tyre, Transform3D(Basis(Vector3.RIGHT, 0.12), post + Vector3(0.5, 0.09, 0.35)), "Coil"))
	# tyres beside the shop: a leaning stack, one rolled off
	var ring := TorusMesh.new()
	ring.inner_radius = 0.19
	ring.outer_radius = 0.36
	for i in 4:
		add_child(Build.node(ring, tyre, Transform3D(Basis(Vector3.UP, i * 0.7), Vector3(-7.3 + sin(i * 2.1) * 0.05, 0.13 + i * 0.17, -7.4 + cos(i * 1.7) * 0.05)), "Tyre"))
	add_child(Build.node(ring, tyre, Transform3D(Basis(Vector3.FORWARD, 1.35), Vector3(-6.45, 0.36, -7.0)), "TyreLeaning"))
	var stack := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.36
	sh.height = 0.75
	cs.shape = sh
	stack.position = Vector3(-7.3, 0.375, -7.4)
	stack.add_child(cs)
	add_child(stack)
	# the ice chest, of all things
	add_child(Build.solid_box(Vector3(1.5, 0.95, 0.75), _white(), Vector3(-7.4, 0.475, -9.1), Vector3(0, 86, 0), "IceChest"))
	add_child(Build.box(Vector3(1.54, 0.09, 0.79), _black(), Vector3(-7.4, 0.99, -9.1), Vector3(0, 86, 0), "IceLid"))
	_text(self, "ICE", Vector3(-7.4 + 0.02, 0.55, -8.33), -4.0, 0.34)
	_text(self, "ICE", Vector3(-7.79, 0.55, -9.1), -94.0, 0.34)
	# bins: one by an island, one blown over
	add_child(Build.solid_cyl(0.24, 0.8, _black(), Vector3(-1.35, 0.4, 1.75), Vector3.ZERO, "Bin"))
	add_child(Build.solid_cyl(0.24, 0.8, _black(), Vector3(10.6, 0.24, -3.4), Vector3(90, 63, 0), "BinDown"))
	# the flower bed, its kerb broken: where the rocks come from
	var bed := Vector3(7.7, 0, -6.3)
	add_child(Build.sphere(1.0, ToonMat.make(Color(0.25, 0.25, 0.27), 0.0), bed, Vector3(1.6, 0.16, 0.8), "Soil"))
	add_child(Build.sphere(1.0, _snow(), bed + Vector3(0.5, 0.02, -0.2), Vector3(1.0, 0.19, 0.5), "BedSnow"))
	var stones := [[-1.45, 0.55, 8.0], [-0.75, 0.86, -4.0], [0.05, 0.98, 27.0], [1.1, 0.82, -11.0], [1.62, 0.25, 74.0], [-1.72, -0.1, 97.0]]
	for e in stones:
		add_child(Build.box(Vector3(0.62, 0.20, 0.15), _grey(), bed + Vector3(float(e[0]), 0.09, float(e[1])), Vector3(0, float(e[2]), 4.0 if float(e[2]) > 20.0 else 0.0), "KerbStone"))
	for e in [[-0.9, 0.1, 12.0], [-0.3, -0.2, -18.0], [0.2, 0.25, 7.0]]:
		add_child(Build.cyl(0.012, 0.5, _black(), bed + Vector3(float(e[0]), 0.33, float(e[1])), Vector3(float(e[2]), 0, float(e[2])), 5, "DeadStalk"))


## The shop floor and the forecourt are drawn 6-7 cm over the ground everything stands on: a roll of tape
## (5 cm) put down there lay inside them, gone (List 5 no. 9). Solid for small things only.
func _drawn_floors() -> void:
	var body := StaticBody3D.new()
	body.name = "DrawnFloors"
	body.collision_layer = Carryable.DRAWN
	body.collision_mask = 0
	var mid := Vector3((SHOP_L + SHOP_R) * 0.5, 0.07 - 0.25, (FRONT + BACK) * 0.5)
	for e in [[Vector3(SHOP_R - SHOP_L, 0.5, FRONT - BACK), mid], [Vector3(26, 0.5, 16), Vector3(0, 0.06 - 0.25, 1.4)]]:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = e[0]
		cs.shape = sh
		cs.position = e[1]
		body.add_child(cs)
	_live.add_child(body)


## The cans and the rocks lie in the world itself, like every loose thing.
func _items(b) -> void:
	_drawn_floors()
	can = _put_can(b, CAN_LITRES, "town_can", CAN_AT, -0.5)
	_tried_before()
	tape = Tape.new()
	tape.name = "TownTape"
	b.world.add_child(tape)
	tape.position = transform * TAPE_AT
	tape.rotation.y = rotation.y + 0.6
	brakes = BrakeBox.new()
	brakes.name = "BrakeBox"
	b.world.add_child(brakes)
	brakes.position = transform * BRAKES_AT
	brakes.rotation.y = rotation.y + 0.14
	# pieces of the broken kerb: three in front of the cracked pane, one inside under its hole, the rest by the bed and beside the shop
	var spots := [[2.75, -4.55, 1.3], [3.65, -5.35, 1.1], [1.6, -5.2, 1.2], [6.9, -4.7, 1.15], [-6.6, -5.1, 1.1], [3.05, -7.75, 1.2],
		[5.75, -5.7, 1.25], [6.3, -6.6, 1.05], [5.55, -7.3, 1.35], [-6.9, -6.0, 1.2]]
	for i in spots.size():
		var at: Vector3 = transform * Vector3(float(spots[i][0]), 0, float(spots[i][1]))
		at.y = b._h(at.x, at.z)
		var r: Carryable = Rock.create(float(spots[i][2]), i * 1.3, STONE)
		r.name = "TownRock%d" % i
		b.world.add_child(r)
		r.collision_mask |= Carryable.DRAWN      # on the drawn forecourt, not half sunk in it
		r.position = at + Vector3.UP * 0.2
		r.rotation.y = i * 2.1
		rocks.append(r)
	# crumbs of the same kerb round them
	for e in [[2.35, -4.75, 0.05], [3.1, -4.95, 0.035], [2.95, -4.2, 0.03], [1.95, -5.45, 0.045], [4.3, -5.0, 0.04], [2.5, -5.8, 0.03]]:
		_live.add_child(Build.sphere(1.0, ToonMat.make(STONE, 0.006), Vector3(float(e[0]), 0.07, float(e[1])), Vector3(1.3, 0.7, 1.0) * float(e[2]), "KerbCrumb"))


## The pane by the counter was tried before: a hole the size of a stone, cracks out to the frame; the next good blow takes it out.
func _tried_before() -> void:
	var p := _panes[COUNTER_PANE]
	p.hits = 1
	_star(p, transform * TRIED, 2.4)
	var c := TRIED - Vector3(p.x, (SILL + HEAD) * 0.5, FRONT)
	p.body.add_child(Build.cyl(0.13, 0.034, _black(), c, Vector3(90, 0, 0), 7, "Hole"))


func _put_can(b, fill: float, tag: String, at: Vector3, turn: float) -> FuelCan:
	var c := FuelCan.create(fill)
	c.name = "FuelCan_" + tag
	c.set_meta("town_petrol", true)
	b.world.add_child(c)
	c.position = transform * at
	c.rotation.y = rotation.y + turn
	b.poi[tag] = c.position
	return c


# --- the glass --------------------------------------------------------------------

## The middle of the pane in front of the counter (world).
func window_point() -> Vector3:
	return to_global(Vector3(_panes[COUNTER_PANE].x, 1.3, FRONT))


## Something thrown (or swung) meets a pane: heavier hits harder than a rock at the same speed.
func _thing_hits(k: int, item, speed: float) -> void:
	var c := item as Carryable
	if c == null or c.mass < 0.8:
		return                       # snow, a shell: a pat on the glass
	if not c.holders.is_empty():
		hit_window(speed, k, c.global_position)      # swung in the hands: no run-up behind it
		return
	hit_window(speed * sqrt(c.mass / 2.4), k, c.global_position)


func _head_hits(k: int, who) -> void:
	var p := who as PlayerRig
	if p == null:
		return
	hit_window(TAP + 2.0, k, p.head.global_position - p.head.global_transform.basis.z * 0.6)
	p.dazed_t = 0.6


## One blow at `speed` m/s (a rock's): slow only knocks, the first good one cracks it, the next goes through; a hard one at once.
func hit_window(speed: float, pane := COUNTER_PANE, at := Vector3.INF) -> void:
	var p := _panes[pane]
	var now := GameClock.ms()
	if p.gone or now - _hit_ms < 200:
		return
	_hit_ms = now
	var where := at if at.is_finite() else to_global(Vector3(p.x, 1.3, FRONT))
	if speed < TAP:
		Sfx.play3d("click", where, -6.0)
		return
	p.hits += 1
	print("[town] pane %d hit at %.1f m/s (hit %d)" % [pane, speed, p.hits])
	if p.hits >= 2 or speed >= SMASH:
		_shatter(pane, false)
		return
	Sfx.play3d("crack", where, 2.0)
	Sfx.play3d("glass", where, -6.0)
	Hearing.emit(where, Hearing.LANDING, "glass")
	_star(p, where)


## A white star where it was hit, running out over the pane.
func _star(p: Pane, where: Vector3, size := 1.0) -> void:
	var hw := p.w * 0.5 - 0.06
	var hh := (HEAD - SILL) * 0.5 - 0.08
	var c := (global_transform if is_inside_tree() else transform).affine_inverse() * where - p.body.position
	c = Vector3(clampf(c.x, -hw * 0.7, hw * 0.7), clampf(c.y, -hh * 0.7, hh * 0.7), 0.0)
	var line := ToonMat.make(Color(0.97, 0.98, 1.0), 0.0)
	var lens := [0.55, 0.34, 0.70, 0.28, 0.48, 0.62, 0.30, 0.52, 0.40]
	for i in lens.size():
		var a := TAU * i / lens.size() + sin(i * 5.0) * 0.18
		var dir := Vector2(cos(a), sin(a))
		var l: float = lens[i] * size
		if absf(dir.x) > 0.01:
			l = minf(l, (hw - signf(dir.x) * c.x) / absf(dir.x))
		if absf(dir.y) > 0.01:
			l = minf(l, (hh - signf(dir.y) * c.y) / absf(dir.y))
		l = maxf(l, 0.05)
		p.body.add_child(Build.box(Vector3(l, 0.009 * size, 0.03), line, c + Vector3(dir.x, dir.y, 0) * l * 0.5, Vector3(0, 0, rad_to_deg(a)), "Crack"))
		if i % 2 == 0:
			var b := a + TAU / lens.size() * 0.5
			p.body.add_child(Build.box(Vector3(0.13 * size, 0.007 * size, 0.03), line, c + Vector3(cos(b), sin(b), 0) * 0.17 * size, Vector3(0, 0, rad_to_deg(b) + 90.0), "CrackRing"))
	p.body.add_child(Build.cyl(0.035, 0.03, line, c, Vector3(90, 0, 0), 9, "CrackHeart"))


func _shatter(k: int, quiet: bool) -> void:
	var p := _panes[k]
	if p.gone:
		return
	p.gone = true
	broken = true
	p.body.queue_free()
	p.body = null
	_jagged(p, k)
	_passes(_kicks)              # a full can hangs low: it may not catch on the low wall on its way out
	if quiet:
		return
	var mask := int(_flags().get("town_glass", 0))
	_flag("town_glass", mask | (1 << k))
	var at := to_global(Vector3(p.x, (SILL + HEAD) * 0.5, FRONT))
	Sfx.play3d("glass", at, 6.0)
	Sfx.play3d("glass", at, 2.0, 0.1, 0.7)
	Sfx.play3d("bang", at, -8.0)
	Hearing.emit(at, Hearing.DOOR, "glass")
	_fall(p)


func _passes(walls: Array[StaticBody3D]) -> void:
	if is_instance_valid(can):
		for w in walls:
			can.add_collision_exception_with(w)


## Teeth of glass left round the frame, splinters on the ground on both sides.
func _jagged(p: Pane, k: int) -> void:
	var mat := ToonMat.make(Color(0.80, 0.86, 0.90), 0.0, 0.2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + k
	var hw := p.w * 0.5 - 0.04
	var mid := (SILL + HEAD) * 0.5
	var hh := (HEAD - SILL) * 0.5 - 0.05
	for i in 16:
		var tooth := PrismMesh.new()
		var h := rng.randf_range(0.06, 0.22)
		tooth.size = Vector3(rng.randf_range(0.08, 0.20), h, 0.012)
		tooth.left_to_right = rng.randf()
		var edge := i % 4
		var t := rng.randf_range(-0.9, 0.9)
		var at := Vector3(p.x + t * hw, mid - hh + h * 0.5, FRONT)
		var turn := 0.0
		if edge == 1:
			at = Vector3(p.x + t * hw, mid + hh - h * 0.5, FRONT)
			turn = PI
		elif edge == 2:
			at = Vector3(p.x - hw + h * 0.5, mid + t * hh, FRONT)
			turn = -PI * 0.5
		elif edge == 3:
			at = Vector3(p.x + hw - h * 0.5, mid + t * hh, FRONT)
			turn = PI * 0.5
		_live.add_child(Build.node(tooth, mat, Transform3D(Basis(Vector3.BACK, turn), at), "Tooth"))
	for i in 14:
		var bit := PrismMesh.new()
		bit.size = Vector3(rng.randf_range(0.04, 0.14), rng.randf_range(0.04, 0.14), 0.01)
		var z := FRONT + (rng.randf_range(0.15, 0.9) if i % 2 == 0 else -rng.randf_range(0.9, 1.5))
		var b := Basis(Vector3.UP, rng.randf_range(0, TAU)) * Basis(Vector3.RIGHT, PI * 0.5)
		_live.add_child(Build.node(bit, mat, Transform3D(b, Vector3(p.x + rng.randf_range(-hw, hw), 0.085, z)), "Splinter"))


func _fall(p: Pane) -> void:
	var f := CPUParticles3D.new()
	f.one_shot = true
	f.amount = 46
	f.lifetime = 0.75
	f.explosiveness = 0.92
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	f.emission_box_extents = Vector3(p.w * 0.45, (HEAD - SILL) * 0.42, 0.02)
	f.direction = Vector3(0, 0.1, -1)
	f.spread = 60.0
	f.initial_velocity_min = 0.3
	f.initial_velocity_max = 1.9
	f.gravity = Vector3(0, -9.8, 0)
	f.angle_min = 0.0
	f.angle_max = 360.0
	f.scale_amount_min = 0.5
	f.scale_amount_max = 1.5
	var m := PrismMesh.new()
	m.size = Vector3(0.10, 0.12, 0.01)
	f.mesh = m
	f.material_override = ToonMat.make(Color(0.86, 0.91, 0.95), 0.0, 0.2)
	f.position = Vector3(p.x, (SILL + HEAD) * 0.5, FRONT)
	_live.add_child(f)
	f.emitting = true
	f.finished.connect(f.queue_free)


# --- saved with the story: which panes are out, the door ---------------------------

func _flags() -> Dictionary:
	if not is_inside_tree():
		return {}
	var story := get_tree().get_first_node_in_group("story") as Story
	return story.flags if story != null else {}


func _flag(key: String, value: Variant) -> void:
	_flags()[key] = value


func _physics_process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.5
	var f := _flags()
	var mask := int(f.get("town_glass", 0))
	for k in _panes.size():
		if mask & (1 << k) and not _panes[k].gone:
			_shatter(k, true)
	if bool(f.get("town_door", false)) and not door_open:
		_open_door(true)
