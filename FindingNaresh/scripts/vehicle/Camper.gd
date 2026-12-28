class_name Camper
extends VehicleBody3D

## The shared camper van: chassis, driving model, seats, dashboard gauges.
##
## All tuning constants live at the top so the driving feel can be adjusted
## without touching logic.

# --- tuning --------------------------------------------------------------------
const MASS := 2150.0
const ENGINE_PEAK := 7000.0        ## N at low speed
const ENGINE_FADE := 30.0          ## m/s at which the engine runs out of pull
const REVERSE_FORCE := 2100.0
const BRAKE_FORCE := 70.0         ## full pedal at a crawl and backwards; at speed BrakeKit.gd stops the van
const HANDBRAKE_FORCE := 90.0
const STEER_MAX := 0.55            ## rad at standstill
const STEER_MIN := 0.15            ## rad at high speed
const STEER_SPEED := 3.4           ## how fast the wheels reach the target angle
const STEER_RETURN := 5.2
const IDLE_DRAG := 0.35
## Hitting someone on foot faster than this (m/s, towards them) knocks them flying.
const KNOCK_SPEED := 2.5
## A flat battery: rolling forwards faster than this (m/s), the ignition
## bump-starts it (R5: roll it down a hill, F6)
const BUMP_START := 2.8

const FUEL_CAPACITY := 70.0
const LOOSE_PART := 900.0        ## m: marks a mesh that stays its own piece, so a crash can break it off (VanDamage)
const FUEL_PER_KM := 2.5           ## game-readable, not realistic: ~17 km of driving on a tank (4 x 4 km map)
const FUEL_FAST := 3.7             ## and what the air costs on top at FUEL_FAST_AT, growing much faster than the speed (burn_per_km)
const FUEL_FAST_AT := 22.2         ## m/s, 80 km/h
const FUEL_IDLE_PER_S := 0.015       ## ~0.9 L a minute ticking over: switch off when you stop
const IDLE_HEAT := 7.0                ## no airflow when standing: idling runs hotter than cruising
const POUR_RATE := 5.0             ## litres per second from a can into the tank
const CARGO_FUEL_KG := 300.0       ## each 300 kg of cargo adds 100% fuel burn
const TEMP_AMBIENT := 62.0
const TEMP_MAX := 122.0
const TEMP_NORMAL := 88.0          ## where the needle sits in ordinary driving
const TEMP_WARN := 104.0           ## warning lamp
const TEMP_CLIMB_GAIN := 30.0      ## extra degrees per unit of load above flat full throttle
const TEMP_RISE_RATE := 1.2        ## deg/s toward the target
const TEMP_FALL_RATE := 0.8
const LEAK_HEAT := 55.0            ## an empty radiator: extra target heat with the engine running
const COOLANT_ENOUGH := 0.65       ## from here up it cools as well as a full one
const LEAK_RISE_RATE := 2.4
const LEAK_COOL_RATE := 0.35       ## engine off with the leak: cools, but slowly (fix it, don't wait)
const HOT_DERATE := 112.0          ## above this the engine loses power
const RESTART_BELOW := 100.0       ## after a heat cut-out it will not restart until this cool

const WHEEL_RADIUS := 0.44
const WHEEL_REST := 0.30
const TRACK := 1.00
const WHEELBASE := 1.95

## The chassis origin sits at the suspension mounting point, which is
## WHEEL_RADIUS + WHEEL_REST above the road. Everything visible and everything
## the players sit on hangs off _body_root, shifted down by this much so the van
## rides on its wheels instead of floating above them.
const BODY_Y := -(WHEEL_RADIUS + WHEEL_REST) - 0.11

# --- state ---------------------------------------------------------------------
var engine_on := false
var headlights_on := false
## The handbrake (Space / pad B, driver or passenger). On, the van is held; off,
## it rolls on any slope, engine running or not, driver or no driver. Throttle
## (or reverse) with the engine running lets it off, like a drive-away assist.
var parking_brake := true
## The nav screen swung over to the passenger (N / pad A, either seat). Then only
## the passenger can read it: its display is on the driver's private visual
## layer, which the driver's camera never draws. They have to talk.
var nav_aside := false
var nav_override: Callable              ## returns text to show instead (the ghat's pace notes), or ""
var nav_signal_lost := false           ## Bessi: no signal (the screen flickers "NO SIGNAL")
var _nav: Node3D
var _nav_t := 0.0                  ## 0 = middle, 1 = aside (animated)
var _charger_areas: Array[Area3D] = []
var _charger_led: MeshInstance3D
var _charger_lamps: Array[MeshInstance3D] = []   ## five on the charger: how full the phone is
var _mirrors: Array[SubViewport] = []
var _mirror_turn := 0
var _mirror_frame := 0
var _mirror_env: Environment = null
const MIRROR_FOLLOWS: Array[StringName] = [&"ambient_light_energy", &"adjustment_saturation", &"adjustment_brightness",
	&"fog_light_color", &"fog_depth_begin", &"fog_depth_end", &"fog_density", &"fog_sky_affect", &"fog_height", &"fog_height_density"]
const NAV_MIDDLE := [Vector3(0.02, 1.735, -2.52), Vector3(-18, 22, 0)]
const NAV_ASIDE := [Vector3(0.50, 1.735, -2.415), Vector3(-14, 62, 0)]
## Starts low on purpose: the lamp comes on around Last Fuel, where the pumps
## are dead but cans are lying about - the first refuel teaches the cans.
var fuel := 26.0
var temp := TEMP_AMBIENT
var battery := 1.0
var odometer := 0.0
var rpm_norm := 0.0                ## 0..1, drives audio and the tacho

var driver: PlayerRig = null
var passenger: PlayerRig = null

var seat_nodes := {}               ## role -> Node3D
## Naresh's place: the bench in the back, on the right, leaving room beside him
var bench: Node3D
var bench_by: Node = null
var _steer := 0.0
var _wheels: Array[VehicleWheel3D] = []
var _wheel_meshes: Array[Node3D] = []
var _teleport_hold := 0.0            ## s after a teleport before it may freeze again
var _wheel_spin := 0.0             ## rad rolled by a round wheel, from the ground covered and nothing else
var _spins: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _roll_from := Vector3.INF      ## where the van was when the wheels were last turned
var _needles := {}                 ## "nav_label" and "temp" (CabPanel's needle): the checks read them
var door_locks := DoorLocks.new()  ## the cab doors' locks, from the phone
var cab: Node3D                    ## the dash, its buttons and the roof lamp (CabPanel.gd)
var cab_light_on := false
var wiper_mode := 0                ## 0 by themselves in rain, 1 on, 2 off (until the rain is over)
var _wheel_anchor: Array[Vector3] = []
var _wheel_drop: Array[float] = [] ## m from the wheel's mount down to the drawn wheel's centre; NAN = place it at once
var _lamp_faces: Array[MeshInstance3D] = []
var _tail_faces: Array[MeshInstance3D] = []
var _tail_state := -1              ## 0 dark, 1 tail light, 2 braking
var _lamp_state := -1
var _braking := false
var _steering_wheel: Node3D
var _headlight_nodes: Array[Node3D] = []
var _body_root: Node3D
var _audio: EngineAudio
var debug_throttle := 0.0          ## used by the dev capture mode only
var debug_steer := 0.0
var indicator := 0                 ## 0 off, 1 right, 2 left, 3 hazards (the numbers of TrafficCar._blink)
var blinkers: Indicators           ## the stalk and the amber lamps (Indicators.gd)
var gearbox: Gearbox               ## the gear lever, automatic or by hand (Gearbox.gd)
var brakes: BrakeKit               ## worn drums, or the discs fitted (BrakeKit.gd)
var grip: GroundGrip               ## grass, snow and mud under the wheels (GroundGrip.gd)
var _nav_timer := 0.0
var storage_slots: Array[Node3D] = []
var coolant_leak := false:         ## the story's split top hose
	set(on):
		if on and not coolant_leak:
			coolant_added = 0.0    # what went in before the split seals nothing
		coolant_leak = on
## The hot radiator's pressure, 1..0: while there is any it hisses, and the cap blows. Full while the engine runs hot (or
## a Problem watches), gone a few seconds after it is switched off, or at once when the cap has blown.
var cap_pressure := 0.0
const HISS_S := 6.0                ## s after switching off until it can be opened
const HISS_BOILED_S := 25.0        ## s when a Problem boiled it dry (the ghat: the wait is part of the scare)
const CAP_LOSS := 0.05             ## coolant the blow costs
const POUR_COOLS := 60.0           ## deg a whole cold filling takes off a hot engine
const BATTERY_REST := 0.08         ## a flat battery, everything off, recovers this far by itself ...
const BATTERY_REST_S := 60.0       ## ... in this many s: enough for one start
var _temp_last := TEMP_AMBIENT
var _why_t := 0.0                  ## s of throttle without the van answering
## litres a minute dripping out of the tank (a creature has been at it)
var fuel_leak := 0.0
const CREATURE_LEAK := 1.0
var attack: VanAttack                ## creatures: their noises, their attack, the tarp
var heat_lockout := false          ## cut out from overheating; no restart until cool
var boiled_dry := false            ## a Problem boiled the radiator: no restart until coolant (or water) goes in
const COOLANT_RUN := 0.75          ## coolant it needs to run again after boiling dry
const TICK_FROM := 100.0           ## C from which the hot engine ticks
var cap_blows := 0                 ## S2: times the hot cap blew steam (the ghat listens)
var breath_lock: Node = null       ## S3: this seated player is holding their breath (crouch, not the handbrake)
var _cap_t := -99.0             ## game s of the last cap blow (GameClock: starts at 0, so not 0 here)
var _window_fog := {}              ## "driver"/"passenger" -> the mist on that side window
var hot_ticks := 0                 ## ticks so far (tests read it)
var _tick_t := 0.0


## Seconds between the hot engine's ticks: 1.1 s at 100 C, 0.16 s at boiling.
func tick_every() -> float:
	return lerpf(1.1, 0.16, clampf((temp - TICK_FROM) / (TEMP_MAX - TICK_FROM), 0.0, 1.0))
var start_fail := ""               ## why the last start attempt failed, for the HUD
var start_fail_t := 0.0
var _steam: CPUParticles3D
var _hiss: NoiseLoop
var _glug: AudioStreamPlayer3D
var _pour_t := 0.0
var coolant_added := 0.0
var _stood := 0.0                  ## s since the leaking engine was switched off
var coolant := 1.0                 ## 0..1 of the cooling system's fill; the split hose drains it
## A puncture is a front wheel, either side; the ramp takes the front left one off
## (flat_index). The change itself, by hand, is TyreChange.gd.
var tyre_flat := false
## The ramp jump's landing: the front-left wheel gone, the van on its hub. The
## wheel change works as for a flat, with no nuts to undo; it
## needs new nuts (`nuts_found`) from the far hut's toolbox.
var wheel_off := false
var nuts_found := false
var _bare_hub: Node3D               ## the front left one; _hubs has both front wheels
var _hubs: Array[Node3D] = []
var tyre: Node3D                    ## TyreChange.gd: jack, brace, nuts and what is on the hub
const FLAT_PULL := Vector2(0.08, 0.36)      ## of the lock at that speed: how hard the flat pulls to its own side, at first and in the end
const FLAT_GROWS := 10.0            ## s of driving on it from the first to the last
const FLAT_TOP := Vector2(9.0, 4.2) ## m/s the engine manages on it, at first and in the end
const FLAT_SINKS := 0.14            ## m the springs of that corner give as well
const RIM_TOP := 5.5                ## m/s (20 km/h) on a flat with no spare left
const FLAT_BRAKE := 60.0            ## the bare hub digging in
var spare_available := true
var tyre_stage := 0                 ## told by TyreChange: 0 spare, 1 jack, 2 nuts, 3 flat off, 4 wheel on, 5 nuts and jack down
var tyre_work := 0.0
var _spare_mesh: Node3D
const COOLANT_DRAIN := 0.03        ## per second through the split hose (engine running)
const COOLANT_L := 4.0             ## litres to go from empty to full   ## rear rack positions; a stowed Carryable is the slot's child
var _parked_t := 0.0
## The safety net (F9): squeezed through the ground (reversing hard into a
## house: the ground is only a surface), the van fell for ever. Where it last
## stood safely on its wheels is kept; under the ground it goes back there.
var _safe_xf := Transform3D()
var _safe_t := 0.0
var _has_safe := false
const SAFE_EVERY := 1.0
const FELL := 6.0                  ## m under the ground: it fell through
## the road is wet (the storm sets it): grip times lerp(1, WET_GRIP, wet)
var wet := 0.0
const WET_GRIP := 0.6
const WET_BRAKE := 0.7
## the wipers run by themselves in the rain while the engine runs
var wipers_on := false
var _wipers: Array[Node3D] = []
var _wipe_t := 0.0
const WIPE_REST := -88.0
const WIPE_UP := -6.0
const WIPE_PERIOD := 1.3           ## s for one sweep there and back


func _ready() -> void:
	add_to_group("camper")
	mass = MASS
	collision_layer = 8
	collision_mask = 1 | 2 | 64 | LevelBuilder.VAN_BLOCK     # the woods' undergrowth too
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, -0.30, 0)
	continuous_cd = true
	_body_root = Node3D.new()
	_body_root.name = "Body"
	_body_root.position = Vector3(0, BODY_Y, 0)
	add_child(_body_root)
	_build_collision()
	_build_wheels()
	_build_body()
	_build_wipers()
	_build_interior()
	_build_seats()
	_build_service()
	_build_mirrors()
	attack = VanAttack.new(self)
	add_child(attack)
	_audio = EngineAudio.new()
	add_child(_audio)
	blinkers = Indicators.new()
	_body_root.add_child(blinkers)
	blinkers.setup(self)
	gearbox = Gearbox.new()
	_body_root.add_child(gearbox)
	gearbox.setup(self)
	VanStore.setup(self)
	brakes = BrakeKit.setup(self)
	for f: String in ["res://scripts/vehicle/VanDamage.gd", "res://scripts/vehicle/FillerGauge.gd"]:
		if ResourceLoader.exists(f):
			var part: Node = (load(f) as GDScript).new()
			add_child(part)


# --- construction --------------------------------------------------------------

func _build_collision() -> void:
	var cs := CollisionShape3D.new()
	cs.name = "Hull"
	var box := BoxShape3D.new()
	box.size = Vector3(2.24, 2.00, 5.80)
	cs.shape = box
	cs.position = Vector3(0, BODY_Y + 1.70, 0)
	add_child(cs)


## Below the hull and within its outline.
func is_under(at: Vector3) -> bool:
	var l := global_transform.affine_inverse() * at
	return absf(l.x) < 1.12 and absf(l.z) < 2.9 and l.y < BODY_Y + 0.70


func _build_wheels() -> void:
	var layout := [
		{"nm": "FL", "pos": Vector3(-TRACK, 0.0, -WHEELBASE), "steer": true},
		{"nm": "FR", "pos": Vector3(TRACK, 0.0, -WHEELBASE), "steer": true},
		{"nm": "RL", "pos": Vector3(-TRACK, 0.0, WHEELBASE), "steer": false},
		{"nm": "RR", "pos": Vector3(TRACK, 0.0, WHEELBASE), "steer": false},
	]
	for w in layout:
		var wheel := VehicleWheel3D.new()
		wheel.name = "Wheel" + str(w["nm"])
		wheel.position = w["pos"]
		wheel.use_as_steering = w["steer"]
		wheel.use_as_traction = not w["steer"]
		wheel.wheel_radius = WHEEL_RADIUS
		wheel.wheel_rest_length = WHEEL_REST
		wheel.wheel_friction_slip = 3.6 if not w["steer"] else 3.1
		wheel.suspension_travel = 0.30
		wheel.suspension_stiffness = 34.0
		wheel.suspension_max_force = 9500.0
		wheel.damping_compression = 0.75
		wheel.damping_relaxation = 1.15
		wheel.wheel_roll_influence = 0.22
		add_child(wheel)
		_wheels.append(wheel)
		_wheel_anchor.append(w["pos"] as Vector3)
		_wheel_drop.append(NAN)

		var holder := Node3D.new()
		holder.name = "Spin"
		wheel.add_child(holder)
		holder.add_child(Build.node(SpareWheel.tyre_mesh(false), SpareWheel.rubber(), Transform3D.IDENTITY, "Tyre"))
		var side: float = signf(float(w["pos"].x))
		SpareWheel.add_rim(holder, side)
		for k in 5:         # each nut in its own hole
			var na := TAU * k / 5.0
			var nut := SpareWheel.nut("Nut%d" % k)
			nut.position = Vector3(side * 0.196, sin(na) * SpareWheel.NUT_RING, cos(na) * SpareWheel.NUT_RING)
			holder.add_child(nut)
		_wheel_meshes.append(holder)


## Panelled construction: thin slabs so the interior surfaces are real geometry
## and the van reads correctly from inside as well as outside.
## The look (the user, 2026-12-23, "make the van cooler"): an old overland
## camper. Black underneath, a red band and nose, a white top with rounded
## edges, wheel arches, a bull bar, a light bar and a loaded roof. Every
## surface the game uses (doors, filler, bonnet top, rack, spare) is where it was.
func _build_body() -> void:
	var white := ToonMat.make(Color(0.93, 0.93, 0.94))
	var red := ToonMat.make(Color(0.74, 0.09, 0.12))
	var black := ToonMat.make(Color(0.13, 0.13, 0.15))
	var dark := ToonMat.make(Color(0.25, 0.26, 0.29))
	var steel := ToonMat.make(Color(0.62, 0.64, 0.67), 0.012, 0.4)
	var glass := _glass()

	var g := Node3D.new()
	g.name = "Shell"
	_body_root.add_child(g)

	# floor / roof, the roof's long edges rounded off
	g.add_child(Build.box(Vector3(2.24, 0.12, 5.80), dark, Vector3(0, 0.72, 0), Vector3.ZERO, "Floor"))
	g.add_child(Build.box(Vector3(2.06, 0.14, 5.60), white, Vector3(0, 2.63, 0.05), Vector3.ZERO, "Roof"))
	for s in [-1.0, 1.0]:
		var x: float = s * 1.12
		g.add_child(Build.cyl(0.15, 5.60, white, Vector3(s * 1.03, 2.55, 0.05), Vector3(90, 0, 0), 14, "RoofEdge"))
		g.add_child(Build.box(Vector3(0.04, 0.05, 5.60), black, Vector3(s * 1.18, 2.42, 0.05), Vector3.ZERO, "Gutter"))
		# side walls, split so there is a window band you can actually see out of
		g.add_child(Build.box(Vector3(0.10, 0.40, 5.80), black, Vector3(x, 0.94, 0), Vector3.ZERO, "Skirt"))
		g.add_child(Build.box(Vector3(0.12, 0.30, 5.80), red, Vector3(x, 1.29, 0), Vector3.ZERO, "Band"))
		g.add_child(Build.box(Vector3(0.13, 0.05, 5.80), white, Vector3(x, 1.12, 0), Vector3.ZERO, "Pinstripe"))
		g.add_child(Build.box(Vector3(0.10, 0.08, 5.80), white, Vector3(x, 1.47, 0), Vector3.ZERO, "WindowSill"))
		g.add_child(Build.box(Vector3(0.10, 0.34, 5.80), white, Vector3(x, 2.33, 0), Vector3.ZERO, "UpperWall"))
		# window band: glass + pillars, black so the windows read as one strip
		g.add_child(Build.box(Vector3(0.04, 0.66, 5.60), glass, Vector3(x, 1.83, 0), Vector3.ZERO, "SideGlass"))
		for pz in [-2.84, -1.15, 0.55, 2.75]:
			g.add_child(Build.box(Vector3(0.12, 0.70, 0.12 if pz != 2.75 else 0.30), black, Vector3(x, 1.83, pz), Vector3.ZERO, "Pillar"))
		# the cab door: its seams and handle
		for dz in [-2.62, -1.12]:
			g.add_child(Build.box(Vector3(0.135, 0.66, 0.025), black, Vector3(x, 1.16, dz), Vector3.ZERO, "DoorSeam"))
		g.add_child(Build.box(Vector3(0.05, 0.05, 0.22), steel, Vector3(s * 1.20, 1.38, -1.32), Vector3.ZERO, "DoorHandle"))
		g.add_child(Build.box(Vector3(0.24, 0.07, 1.30), steel, Vector3(s * 1.20, 0.66, -0.55), Vector3.ZERO, "SideStep"))
		# wheel arches: half a ring of short black slabs
		for wz in [-WHEELBASE, WHEELBASE]:
			for k in 9:
				var ang := PI * (float(k) + 0.5) / 9.0
				g.add_child(Build.box(Vector3(0.20, 0.10, 0.24), black,
					Vector3(s * 1.17, 0.66 + sin(ang) * 0.50 + 0.02, wz + cos(ang) * 0.66), Vector3(rad_to_deg(ang) - 90.0, 0, 0) * -1.0, "Arch"))
		# rounded back corners
		g.add_child(Build.cyl(0.10, 1.70, white, Vector3(s * 1.07, 1.72, 2.87), Vector3.ZERO, 12, "Corner"))

	# rear wall + doors
	g.add_child(Build.box(Vector3(2.14, 1.90, 0.10), white, Vector3(0, 1.70, 2.90), Vector3.ZERO, "Rear"))
	g.add_child(Build.box(Vector3(2.24, 0.40, 0.12), black, Vector3(0, 0.94, 2.90), Vector3.ZERO, "RearSkirt"))
	for s in [-1.0, 1.0]:
		g.add_child(Build.box(Vector3(0.98, 1.30, 0.06), white, Vector3(s * 0.52, 1.50, 2.96), Vector3.ZERO, "DoorL" if s < 0.0 else "DoorR"))
		g.add_child(Build.box(Vector3(1.00, 0.30, 0.07), red, Vector3(s * 0.52, 1.29, 2.963), Vector3.ZERO, "RearBand"))
		g.add_child(Build.box(Vector3(0.62, 0.42, 0.02), black, Vector3(s * 0.56, 1.86, 2.985), Vector3.ZERO, "RearGlass"))
		g.add_child(Build.box(Vector3(0.05, 0.22, 0.05), steel, Vector3(s * 0.08, 1.34, 3.01), Vector3.ZERO, "RearHandle"))
	# spare wheel on the back, a steel hub with a red centre
	_spare_mesh = Build.cyl(0.44, 0.26, ToonMat.make(Color(0.12, 0.12, 0.14)), Vector3(0.0, 2.05, 3.10), Vector3(90, 0, 0), 20, "Spare")
	_spare_mesh.add_child(Build.cyl(0.25, 0.28, steel, Vector3.ZERO, Vector3.ZERO, 14, "SpareHub"))
	_spare_mesh.add_child(Build.cyl(0.10, 0.31, red, Vector3.ZERO, Vector3.ZERO, 10, "SpareCap"))
	g.add_child(_spare_mesh)

	# nose: the bonnet's top stays high enough to meet the windscreen, so the
	# driver's sightline starts just above the dash instead of into bodywork
	# (red, not white: a pale bonnet glared across the bottom of the windscreen)
	g.add_child(Build.box(Vector3(1.96, 0.72, 0.90), red, Vector3(0, 1.30, -3.32), Vector3.ZERO, "Bonnet"))
	for s in [-1.0, 1.0]:
		g.add_child(Build.cyl(0.14, 0.90, red, Vector3(s * 0.97, 1.52, -3.32), Vector3(90, 0, 0), 14, "BonnetEdge"))
		g.add_child(Build.box(Vector3(0.20, 0.52, 0.90), red, Vector3(s * 1.01, 1.24, -3.32), Vector3.ZERO, "Wing"))
		g.add_child(Build.box(Vector3(0.24, 0.12, 0.92), black, Vector3(s * 1.01, 0.96, -3.32), Vector3.ZERO, "WingSkirt"))
		for k in 3:
			g.add_child(Build.box(Vector3(0.02, 0.05, 0.34), black, Vector3(s * 1.115, 1.22 + k * 0.10, -3.24), Vector3(-8, 0, 0), "Vent"))
	# shut: a rounded lip, thin seams where the lid meets the wings, two clips
	g.add_child(Build.cyl(0.08, 1.94, red, Vector3(0, 1.58, -3.77), Vector3(0, 0, 90), 14, "BonnetLip"))
	g.add_child(Build.box(Vector3(1.72, 0.014, 0.02), black, Vector3(0, 1.495, -3.77), Vector3.ZERO, "BonnetSeam"))
	for s in [-1.0, 1.0]:
		g.add_child(Build.box(Vector3(0.014, 0.012, 0.76), black, Vector3(s * 0.86, 1.658, -3.38), Vector3.ZERO, "BonnetSeam"))
		g.add_child(Build.box(Vector3(0.07, 0.13, 0.03), steel, Vector3(s * 0.62, 1.50, -3.845), Vector3.ZERO, "BonnetClip"))
	g.add_child(Build.box(Vector3(0.50, 0.05, 0.46), red, Vector3(0, 1.665, -3.40), Vector3.ZERO, "Scoop"))
	g.add_child(Build.box(Vector3(0.42, 0.018, 0.02), black, Vector3(0, 1.674, -3.63), Vector3.ZERO, "ScoopMouth"))
	# the black strip between bonnet and windscreen
	g.add_child(Build.box(Vector3(2.20, 0.06, 0.34), black, Vector3(0, 1.66, -3.00), Vector3.ZERO, "Cowl"))
	# face: a black panel, slats, two big round lamps in steel rings
	g.add_child(Build.box(Vector3(2.02, 0.50, 0.06), black, Vector3(0, 1.22, -3.77), Vector3.ZERO, "Grille"))
	for k in 4:
		g.add_child(Build.box(Vector3(0.98, 0.045, 0.05), steel, Vector3(0, 1.06 + k * 0.11, -3.81), Vector3.ZERO, "Slat"))
	g.add_child(Build.sphere(0.075, red, Vector3(0, 1.23, -3.85), Vector3(1, 1, 0.5), "Badge"))
	for s in [-1.0, 1.0]:
		g.add_child(Build.cyl(0.255, 0.10, steel, Vector3(s * 0.78, 1.22, -3.78), Vector3(90, 0, 0), 20, "LampRing"))
	# bumper and bull bar, winch in the middle, two hooks
	g.add_child(Build.box(Vector3(2.24, 0.26, 0.26), black, Vector3(0, 0.74, -3.80), Vector3.ZERO, "Bumper"))
	(g.get_child(-1) as MeshInstance3D).visibility_range_end = LOOSE_PART
	g.add_child(Build.cyl(0.11, 0.5, steel, Vector3(0, 0.90, -3.86), Vector3(0, 0, 90), 12, "Winch"))
	for s in [-1.0, 1.0]:
		g.add_child(Build.cyl(0.035, 0.72, black, Vector3(s * 0.48, 1.12, -3.91), Vector3.ZERO, 8, "BullBar"))
		g.add_child(Build.box(Vector3(0.09, 0.09, 0.10), red, Vector3(s * 0.86, 0.70, -3.95), Vector3.ZERO, "Hook"))
		(g.get_child(-1) as MeshInstance3D).visibility_range_end = LOOSE_PART
	g.add_child(Build.cyl(0.035, 0.98, black, Vector3(0, 1.47, -3.91), Vector3(0, 0, 90), 8, "BullBar"))
	# the windscreen leans back, foot on the bonnet, head on the roof (2026-12-23:
	# it leaned forward over the bonnet and looked like a lid standing open)
	g.add_child(Build.box(Vector3(2.14, 1.06, 0.06), glass, Vector3(0, 2.16, -2.96), Vector3(18, 0, 0), "Windscreen"))
	for s in [-1.0, 1.0]:
		g.add_child(Build.box(Vector3(0.09, 1.08, 0.10), black, Vector3(s * 1.10, 2.16, -2.96), Vector3(18, 0, 0), "ScreenPost"))
		# the small three-cornered window between that post and the door
		var corner := PrismMesh.new()
		corner.size = Vector3(0.32, 0.98, 0.04)
		corner.left_to_right = 0.0
		g.add_child(Build.node(corner, glass, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(s * 1.12, 2.15, -2.96)), "CornerGlass"))
	g.add_child(Build.box(Vector3(2.12, 0.16, 0.14), white, Vector3(0, 2.62, -2.77), Vector3.ZERO, "Header"))
	g.add_child(Build.box(Vector3(2.16, 0.05, 0.22), black, Vector3(0, 2.69, -2.90), Vector3(-8, 0, 0), "Visor"))

	# light bar over the cab: four round lamps on a black rail
	g.add_child(Build.box(Vector3(1.90, 0.06, 0.08), black, Vector3(0, 2.78, -2.62), Vector3.ZERO, "LightRail"))
	for k in 4:
		g.add_child(Build.cyl(0.125, 0.12, black, Vector3(-0.72 + k * 0.48, 2.90, -2.64), Vector3(90, 0, 0), 14, "SpotRing"))
		g.add_child(Build.cyl(0.10, 0.13, ToonMat.make(Color(0.97, 0.96, 0.90), 0.0, 0.2), Vector3(-0.72 + k * 0.48, 2.90, -2.645), Vector3(90, 0, 0), 14, "Spot"))
	# snorkel up the screen post, passenger side
	g.add_child(Build.box(Vector3(0.10, 1.30, 0.10), black, Vector3(1.20, 2.19, -2.97), Vector3(18, 0, 0), "Snorkel"))
	g.add_child(Build.box(Vector3(0.18, 0.13, 0.22), black, Vector3(1.15, 1.56, -3.19), Vector3.ZERO, "SnorkelFoot"))
	g.add_child(Build.box(Vector3(0.17, 0.20, 0.20), black, Vector3(1.20, 2.88, -2.78), Vector3.ZERO, "SnorkelHead"))

	# roof: rack, a folded roof tent, a crate, two cans, the awning on its side
	var rack := Node3D.new()
	rack.name = "Rack"
	g.add_child(rack)
	for rz in [-1.9, -0.8, 0.3, 1.4, 2.4]:
		rack.add_child(Build.box(Vector3(2.10, 0.05, 0.07), black, Vector3(0, 2.75, rz), Vector3.ZERO, "Bar"))
	for rs in [-1.0, 1.0]:
		rack.add_child(Build.box(Vector3(0.05, 0.05, 4.70), black, Vector3(rs * 1.04, 2.95, 0.15), Vector3.ZERO, "Rail"))
		for rz in [-2.1, -0.9, 0.3, 1.4, 2.4]:
			rack.add_child(Build.box(Vector3(0.05, 0.22, 0.05), black, Vector3(rs * 1.04, 2.84, rz), Vector3.ZERO, "RailPost"))
	rack.add_child(Build.box(Vector3(1.50, 0.30, 2.00), dark, Vector3(-0.18, 2.94, 1.00), Vector3.ZERO, "RoofTent"))
	rack.add_child(Build.box(Vector3(1.54, 0.05, 2.04), white, Vector3(-0.18, 3.10, 1.00), Vector3.ZERO, "RoofTentLid"))
	for tz in [0.45, 1.55]:
		rack.add_child(Build.box(Vector3(1.56, 0.34, 0.06), red, Vector3(-0.18, 2.95, tz), Vector3.ZERO, "Strap"))
	rack.add_child(Build.box(Vector3(0.95, 0.42, 0.72), ToonMat.make(Color(0.60, 0.61, 0.64)), Vector3(-0.40, 2.99, -0.75), Vector3(0, 6, 0), "RoofCrate"))
	rack.add_child(Build.box(Vector3(0.97, 0.05, 0.10), black, Vector3(-0.40, 3.12, -0.75), Vector3(0, 6, 0), "CrateStrap"))
	for k in 2:
		rack.add_child(Build.box(Vector3(0.18, 0.44, 0.34), dark, Vector3(0.52 + k * 0.24, 3.00, -0.80), Vector3.ZERO, "RoofCan"))
	rack.add_child(Build.box(Vector3(0.22, 0.05, 1.45), steel, Vector3(0.83, 2.98, 1.0), Vector3.ZERO, "SandLadder"))
	rack.add_child(Build.cyl(0.11, 2.60, dark, Vector3(1.24, 2.60, 0.55), Vector3(90, 0, 0), 12, "RolledAwning"))
	for lz in range(5):
		g.add_child(Build.box(Vector3(0.05, 0.05, 0.44), black, Vector3(1.22, 0.95 + lz * 0.36, 2.52), Vector3.ZERO, "LadderRung"))
	for ls in [-1.0, 1.0]:
		g.add_child(Build.box(Vector3(0.05, 1.90, 0.05), black, Vector3(1.22, 1.75, 2.52 + ls * 0.20), Vector3.ZERO, "LadderRail"))
	# mud flaps
	for s in [-1.0, 1.0]:
		g.add_child(Build.box(Vector3(0.34, 0.36, 0.03), black, Vector3(s * 1.0, 0.50, 2.66), Vector3.ZERO, "MudFlap"))

	# headlights
	for hs in [-1.0, 1.0]:
		var lamp := Build.cyl(0.20, 0.10, _lamp_mat(false),
			Vector3(hs * 0.78, 1.22, -3.81), Vector3(90, 0, 0), 18, "LampL" if hs < 0.0 else "LampR")
		g.add_child(lamp)
		_lamp_faces.append(lamp)
		var sl := SpotLight3D.new()
		sl.name = "Headlight"
		sl.position = Vector3(hs * 0.78, 1.20, -3.82)
		# a spot shines along its -Z: the nose is -Z (it pointed back into the cab)
		sl.rotation_degrees = Vector3(-3.0, 0, 0)
		sl.light_color = Color(1.0, 0.96, 0.86)
		sl.light_energy = 7.0
		sl.spot_range = 60.0
		sl.spot_angle = 40.0
		sl.spot_angle_attenuation = 0.6
		sl.shadow_enabled = false
		sl.visible = false
		g.add_child(sl)
		_headlight_nodes.append(sl)
	for ts in [-1.0, 1.0]:
		var tail := Build.box(Vector3(0.26, 0.14, 0.06), _tail_mat(0),
			Vector3(ts * 0.88, 1.42, 2.96 if Plant.on("tail_flush") else 2.985), Vector3.ZERO, "TailLightL" if ts < 0.0 else "TailLightR")   # proud of the doors (coplanar at 2.96 they flickered, 2026-11-10)
		g.add_child(tail)
		_tail_faces.append(tail)
	Build.join(g, ["DoorL", "DoorR", "LampL", "LampR", "TailLightL", "TailLightR", "Spare"])


func _lamp_mat(lit: bool) -> StandardMaterial3D:
	if lit:
		return ToonMat.make(Color(1.0, 0.97, 0.88), 0.012, 0.2, Color(1.0, 0.95, 0.82))
	return ToonMat.make(Color(0.50, 0.50, 0.50), 0.012, 0.2)


func _tail_mat(state: int) -> StandardMaterial3D:
	match state:
		2: return ToonMat.make(Color(1.0, 0.14, 0.12), 0.01, 0.3, Color(1.0, 0.08, 0.05))
		1: return ToonMat.make(Color(0.75, 0.10, 0.11), 0.01, 0.3, Color(0.32, 0.02, 0.02))
	return ToonMat.make(Color(0.34, 0.05, 0.06), 0.01, 0.3)


## The bulbs follow the battery: left on, they die with it (and come back once
## the engine has put some charge in).
func _update_lights() -> void:
	var lit := headlights_on and battery > 0.02
	for l in _headlight_nodes:
		if l.visible != lit:
			l.visible = lit
	if _lamp_state != int(lit):
		_lamp_state = int(lit)
		for m in _lamp_faces:
			m.material_override = _lamp_mat(lit)
	var tail := 2 if _braking and battery > 0.02 else int(lit)
	if _tail_state != tail:
		_tail_state = tail
		for m in _tail_faces:
			m.material_override = _tail_mat(tail)
	if battery <= 0.02:
		cab_light_on = false


func toggle_cab_light() -> void:
	cab_light_on = not cab_light_on and battery > 0.02


func cycle_wipers() -> void:
	wiper_mode = 2 if wipers_on or wiper_mode == 1 else 1


## Two wiper arms on the outside of the windscreen, parked flat along its foot.
func _build_wipers() -> void:
	var glass := Node3D.new()
	glass.name = "Wipers"
	glass.position = Vector3(0, 2.16, -2.96)
	glass.rotation_degrees = Vector3(18, 0, 0)
	_body_root.add_child(glass)
	var black := ToonMat.make(Color(0.08, 0.08, 0.09))
	for x in [-0.62, 0.18]:
		var pivot := Node3D.new()
		pivot.name = "WiperPivot"
		pivot.position = Vector3(x, -0.47, -0.05)
		pivot.rotation_degrees.z = WIPE_REST
		glass.add_child(pivot)
		pivot.add_child(Build.box(Vector3(0.014, 0.80, 0.014), black, Vector3(0, 0.40, 0), Vector3.ZERO, "Arm"))
		pivot.add_child(Build.box(Vector3(0.022, 0.72, 0.02), black, Vector3(0, 0.44, -0.015), Vector3.ZERO, "Blade"))
		_wipers.append(pivot)


func _update_wipers(delta: float) -> void:
	if wiper_mode == 2 and wet < 0.05:
		wiper_mode = 0          # switched off in the last rain: the next one starts them again
	wipers_on = engine_on and battery > 0.02 and (wiper_mode == 1 or (wiper_mode == 0 and wet > 0.2))
	if wipers_on or _wipe_t > 0.0:
		_wipe_t += delta / WIPE_PERIOD
		if _wipe_t >= 1.0:
			_wipe_t = fmod(_wipe_t, 1.0) if wipers_on else 0.0
	var a := lerpf(WIPE_REST, WIPE_UP, 0.5 - 0.5 * cos(_wipe_t * TAU))
	for w in _wipers:
		w.rotation_degrees.z = a


func _build_interior() -> void:
	var g := Node3D.new()
	g.name = "Interior"
	_body_root.add_child(g)

	var uph := ToonMat.make(Color(0.46, 0.37, 0.48), 0.012)
	var dashmat := ToonMat.make(Color(0.30, 0.31, 0.36), 0.012)
	var wood := ToonMat.make(Color(0.62, 0.46, 0.30), 0.012)

	# Cab layout is measured from the seated eye point (seat marker y 1.36,
	# z -1.80, eye 0.62 above it, so eye y = 1.98):
	#   windscreen bottom  ~18 deg below the horizon: road visible from ~6 m out
	#   whole dash         below that line, so nothing floats across the road
	g.add_child(Build.box(Vector3(2.10, 0.60, 0.50), dashmat, Vector3(0, 1.30, -2.62), Vector3.ZERO, "Dash"))
	g.add_child(Build.box(Vector3(0.10, 0.10, 0.55), dashmat, Vector3(-0.62, 1.36, -2.42), Vector3(28, 0, 0), "Column"))
	door_locks.name = "DoorLocks"
	door_locks.van = self
	add_child(door_locks)
	cab = preload("res://scripts/vehicle/CabPanel.gd").new()
	cab.setup(self)
	g.add_child(cab)
	_needles["temp"] = cab.needles["temp"]

	# Black boxes over the wheels and a firewall. The tyres stand higher than the
	# floor (top about 1.06, steered they reach in to x 0.63), so from the seats
	# they showed through it. The boxes end just under the seat cushions.
	var tub := ToonMat.make(Color(0.05, 0.05, 0.06), 0.0)
	for s in [-1.0, 1.0]:
		for wz in [-WHEELBASE, WHEELBASE]:
			g.add_child(Build.box(Vector3(0.50, 0.46, 1.08), tub, Vector3(s * 0.835, 0.97, wz), Vector3.ZERO, "WheelTub"))
	g.add_child(Build.box(Vector3(2.14, 0.92, 0.06), tub, Vector3(0, 1.18, -2.86), Vector3.ZERO, "Firewall"))

	# steering wheel
	_steering_wheel = Node3D.new()
	_steering_wheel.name = "SteeringWheel"
	_steering_wheel.position = Vector3(-0.62, 1.50, -2.18)
	_steering_wheel.rotation_degrees = Vector3(-62, 0, 0)
	g.add_child(_steering_wheel)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.15
	torus.outer_radius = 0.19
	torus.rings = 24
	torus.ring_segments = 8
	var rim := Build.node(torus, ToonMat.make(Color(0.16, 0.16, 0.18), 0.01), Transform3D(Basis.from_euler(Vector3(deg_to_rad(90), 0, 0)), Vector3.ZERO), "Rim")
	_steering_wheel.add_child(rim)
	_steering_wheel.add_child(Build.box(Vector3(0.30, 0.03, 0.05), ToonMat.make(Color(0.20, 0.20, 0.22), 0.008), Vector3.ZERO, Vector3.ZERO, "Spoke"))

	# Navigation screen on the centre console, turned toward the passenger.
	# The label is a child sitting just proud of the glass, so it can never end
	# up buried inside the screen box.
	var nav := Node3D.new()
	nav.name = "NavScreen"
	nav.position = NAV_MIDDLE[0]
	nav.rotation_degrees = NAV_MIDDLE[1]
	g.add_child(nav)
	_nav = nav
	nav.add_child(Build.box(Vector3(0.40, 0.25, 0.04), ToonMat.make(Color(0.16, 0.17, 0.20), 0.01), Vector3.ZERO, Vector3.ZERO, "Bezel"))
	nav.add_child(Build.box(Vector3(0.36, 0.21, 0.01), ToonMat.flat(Color(0.05, 0.13, 0.14)), Vector3(0, 0, 0.021), Vector3.ZERO, "Glass"))
	nav.add_child(Build.cyl(0.012, 0.06, ToonMat.make(Color(0.16, 0.17, 0.20), 0.0), Vector3(0, -0.135, -0.01), Vector3.ZERO, 10, "Foot"))      # stands on the dash (top 1.60)
	var navlabel := Build.label3d("", Vector3(0, 0, 0.03), Vector3.ZERO, 0.040, Color(0.50, 0.98, 0.82))
	navlabel.outline_size = 0
	nav.add_child(navlabel)
	_needles["nav_label"] = navlabel

	# Dashboard 12V USB phone charger socket + coiled cable (Bessi #8, Job 2).
	# Lives under Interior (not a direct Area3D child of _body_root) so seated
	# players can also aim at it; side cab areas activate only when battery < 35%.
	var charger := Node3D.new()
	charger.name = "PhoneCharger"
	charger.position = Vector3(0.0, 1.56, -2.36)      # on the dash face (z -2.37), over the switches, under the nav
	g.add_child(charger)
	var usb_dark := ToonMat.make(Color(0.12, 0.13, 0.15), 0.008)
	var usb_metal := ToonMat.make(Color(0.68, 0.70, 0.74), 0.008, 0.4)
	_charger_led = Build.sphere(0.009, ToonMat.flat(Color(0.93, 0.93, 0.94)), Vector3(0.0, 0.018, 0.045), Vector3.ONE, "ChargerLED")
	charger.add_child(_charger_led)
	# its face on the dash (z -0.01 here): a white plate, the black socket, a row of five lamps
	# that light one by one while a phone charges (List 5 no. 13: no panel on the screen)
	charger.add_child(Build.box(Vector3(0.12, 0.058, 0.03), ToonMat.make(Color(0.93, 0.93, 0.94), 0.0), Vector3(0, -0.009, 0.0), Vector3.ZERO, "Plate"))
	charger.add_child(Build.cyl(0.013, 0.006, usb_dark, Vector3(-0.030, 0.004, 0.017), Vector3(90, 0, 0), 14, "Socket"))
	_charger_led.position = Vector3(0.030, 0.004, 0.015)
	for k in 5:
		var lamp := Build.sphere(0.008, ToonMat.flat(Color(0.12, 0.12, 0.13)), Vector3(-0.044 + 0.022 * k, -0.025, 0.015), Vector3.ONE, "ChargeLamp%d" % k)
		charger.add_child(lamp)
		_charger_lamps.append(lamp)
	# Small coiled black USB cord hung flat on the dash face beside the socket
	var cord := TorusMesh.new()
	cord.inner_radius = 0.024
	cord.outer_radius = 0.036
	cord.rings = 14
	cord.ring_segments = 6
	charger.add_child(Build.node(cord, usb_dark, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.11, -0.005, -0.002)), "UsbCord"))
	charger.add_child(Build.cyl(0.005, 0.058, usb_dark, Vector3(0.049, -0.005, -0.002), Vector3(0, 0, 90), 8, "UsbLead"))
	charger.add_child(Build.cyl(0.005, 0.03, usb_metal, Vector3(0.11, 0.013, 0.0), Vector3(90, 0, 0), 8, "UsbPeg"))
	var wire_fn := func(a: Area3D) -> void:
		a.set_meta("phone_charger", true)
		a.set_meta("tag_name", "the van charger")
		a.set_meta("prompt_fn", func(p) -> String:
			if p.phone_battery < 0.35 and not p.phone_charging:
				return "Plug phone into van charger (10s)"
			return "")
		a.set_meta("callback", func(p):
			if p.phone_battery < 0.35 and not p.phone_charging:
				p.start_phone_charging(self))
	var dash_area := Build.interact_area(Vector3(0.22, 0.10, 0.10), Vector3(0.04, 0.04, 0.0), "", func(_p): pass, "PhoneChargerDash")
	wire_fn.call(dash_area)
	charger.add_child(dash_area)
	for side_i in [-1.0, 1.0]:
		var side_area := Build.interact_area(Vector3(0.85, 1.40, 0.90),
			Vector3(side_i * 1.38, -0.06, -0.58), "", func(_p): pass,
			"PhoneChargerSideL" if side_i < 0.0 else "PhoneChargerSideR")
		wire_fn.call(side_area)
		side_area.collision_layer = 0
		charger.add_child(side_area)
		_charger_areas.append(side_area)

	# seats
	for s in [-1.0, 1.0]:
		var sx: float = s * 0.62
		g.add_child(Build.box(Vector3(0.58, 0.16, 0.58), uph, Vector3(sx, 1.14, -1.55), Vector3.ZERO, "SeatBase"))
		g.add_child(Build.box(Vector3(0.58, 0.80, 0.14), uph, Vector3(sx, 1.62, -1.26), Vector3(8, 0, 0), "SeatBack"))

	# living area: bunk, table, cupboards, and the travel journal
	g.add_child(Build.box(Vector3(2.10, 0.12, 1.60), wood, Vector3(0, 1.55, 2.00), Vector3.ZERO, "Bunk"))
	g.add_child(Build.box(Vector3(2.10, 0.60, 1.60), uph, Vector3(0, 1.20, 2.00), Vector3.ZERO, "BunkBase"))
	g.add_child(Build.box(Vector3(0.80, 0.06, 0.70), wood, Vector3(-0.55, 1.44, 0.30), Vector3.ZERO, "Table"))
	g.add_child(Build.cyl(0.05, 0.62, ToonMat.make(Color(0.55, 0.56, 0.58)), Vector3(-0.55, 1.10, 0.30), Vector3.ZERO, 8, "TableLeg"))
	g.add_child(Build.box(Vector3(0.70, 0.70, 0.60), wood, Vector3(0.72, 1.13, 0.10), Vector3.ZERO, "Cupboard"))
	g.add_child(Build.box(Vector3(0.26, 0.05, 0.34), ToonMat.make(Color(0.72, 0.24, 0.28), 0.01), Vector3(-0.55, 1.49, 0.30), Vector3(0, 18, 0), "Journal"))


func _build_seats() -> void:
	for role in ["driver", "passenger"]:
		var s := Node3D.new()
		s.name = "Seat_" + role
		var sx := -0.62 if role == "driver" else 0.62
		s.position = Vector3(sx, 1.36, -1.80)
		_body_root.add_child(s)
		seat_nodes[role] = s

		# The prompt volume sits just outside the door so the ray can reach it.
		var area := Build.interact_area(
			# above the wheel arch and close to the door: lower and thicker, it
			# caught the look of someone working on the wheel below
			Vector3(0.30, 1.20, 1.6),
			Vector3(signf(sx) * 1.27, 1.74, -1.80),
			"Sit in the %s seat" % ("driver's" if role == "driver" else "passenger"),
			func(p: PlayerRig): _try_seat(p, role),
			"SeatPrompt_" + role)
		area.set_meta("prompt_fn", func(_p) -> String:
			return door_locks.prompt(role, "Sit in the %s seat" % ("driver's" if role == "driver" else "passenger")))
		area.set_meta("blocked_fn", func() -> String:
			# under the tarp you can still get in and hide
			var taken: PlayerRig = driver if role == "driver" else passenger
			return "" if taken == null else "Seat taken - P%d is in it" % (taken.index + 1))
		# holding the flare gun, E / X at the door still gets you in (it goes on
		# the rack); before, it meant "drop" and the gun stayed on the road
		area.set_meta("held_prompt_fn", func(_p, item) -> String:
			var taken: PlayerRig = driver if role == "driver" else passenger
			if not (item is FlareGun) or taken != null:
				return ""
			return door_locks.prompt(role, "Sit in the %s seat (the flare gun on the rack)" % ("driver's" if role == "driver" else "passenger")))
		area.set_meta("held_action", func(p, item, _dt: float, first: bool):
			if first and item is FlareGun:
				_try_seat(p, role))
		_body_root.add_child(area)
	# the bunk in the back is his bench (hips 0.14 below the marker, as the seats)
	bench = Node3D.new()
	bench.name = "Seat_bench"
	bench.position = Vector3(0.5, 1.75, 1.7)
	_body_root.add_child(bench)


## Fuel filler on the driver's side and a storage rack across the back.
func _build_service() -> void:
	var dark := ToonMat.make(Color(0.20, 0.20, 0.22), 0.01)
	var steel := ToonMat.make(Color(0.55, 0.58, 0.60), 0.01)

	# fuel filler: cap on the left flank, behind the cab
	_body_root.add_child(Build.box(Vector3(0.05, 0.26, 0.26), dark, Vector3(-1.19, 1.40, 1.9), Vector3.ZERO, "FillerFlap"))
	_body_root.add_child(Build.cyl(0.07, 0.06, ToonMat.make(Color(0.85, 0.70, 0.20), 0.008), Vector3(-1.22, 1.40, 1.9), Vector3(0, 0, 90), 10, "FillerCap"))
	var inlet := Build.interact_area(Vector3(0.7, 0.8, 0.9), Vector3(-1.45, 1.40, 1.9), "", func(_p): pass, "FuelInlet")
	inlet.remove_meta("prompt")
	inlet.set_meta("prompt", "Fuel filler")
	inlet.set_meta("prompt_fn", func(_p) -> String:
		var d := _nearby_fuel_drum()
		if d != null and fuel < FUEL_CAPACITY - 0.1:
			return "Hold to pour from fuel drum  -  tank %d / %d L, drum %d L" % [int(fuel), int(FUEL_CAPACITY), int(round(d.litres))]
		return "")
	inlet.set_meta("blocked_fn", func() -> String:
		var d := _nearby_fuel_drum()
		if d != null:
			if fuel >= FUEL_CAPACITY - 0.1:
				return "Tank is full"
			return ""
		return "Fuel filler" + (": the pipe further forward is leaking, needs tape" if _leaking(1) else ""))
	inlet.set_meta("hold_fn", func(_p, dt: float):
		var d := _nearby_fuel_drum()
		if d != null and fuel < FUEL_CAPACITY - 0.1 and d.open_up():
			pour_fuel(d, dt))
	inlet.set_meta("held_prompt_fn", func(_p, item) -> String:
		if item.kind != "fuel_can" or _filler_refuses(item) != "":
			return ""
		return "Hold to pour fuel  -  tank %d / %d L, can %d L" % [int(fuel), int(FUEL_CAPACITY), int(round(item.litres))])
	inlet.set_meta("held_blocked_fn", func(_p, item) -> String: return _filler_refuses(item))
	inlet.set_meta("pour", true)
	inlet.set_meta("held_action", func(_p, item, dt: float, _first: bool):
		if item.kind == "fuel_can" and (not item is FuelDrum or item.litres <= 0.05 or item.open_up()):
			pour_fuel(item, dt))
	_body_root.add_child(inlet)

	# radiator filler under the bonnet, reached from the front of the van
	# the cap opens with empty hands too (S2: open it while it still hisses and
	# it blows steam in your face; cool, it just comes off)
	var rad := Build.interact_area(Vector3(1.4, 0.8, 0.8), Vector3(0, 1.45, -4.0), "", func(p): _open_cap(p), "RadiatorCap")
	rad.set_meta("prompt_fn", func(_p) -> String:
		if attack != null and attack.tarped:
			return ""
		if boiled_dry or temp > TEMP_WARN or hissing():
			return "Open the radiator cap  -  %s%s" % [_radiator_word(), ", hissing" if hissing() else ""]
		return "")
	rad.set_meta("blocked_fn", func() -> String:
		if attack != null and attack.tarped:
			return "The net is over the bonnet. Pull it off first."
		# boiled or hissing, the cap can be opened (a blocked text would hide it)
		if (boiled_dry or temp > TEMP_WARN or hissing()) and not Plant.on("cap_text"):
			return ""
		if coolant_leak:
			return "Radiator: the top hose has split and it's boiling dry. It needs coolant."
		return "Radiator - " + _radiator_word())
	# pressed up against the bonnet the eyes are inside the zone, and a ray does not see a box it starts in: the key put
	# the jug down. A second slab, just before the hull, is still ahead of them there.
	var deep := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(1.4, 1.2, 0.1)
	deep.shape = slab
	deep.position = Vector3(0, -0.2, 1.0)
	rad.add_child(deep)
	rad.set_meta("held_prompt_fn", func(_p, item) -> String:
		if item.kind != "coolant" or _radiator_refuses(item) != "":
			return ""
		return "Hold to pour coolant into the radiator  -  coolant %d%%" % int(coolant * 100.0))
	rad.set_meta("held_blocked_fn", func(_p, item) -> String: return _radiator_refuses(item))
	rad.set_meta("pour", true)
	rad.set_meta("held_action", func(_p, item, dt: float, _first: bool):
		if item.kind != "coolant" or (attack != null and attack.tarped):
			return
		if Plant.on("cap_by_heat") and temp > TEMP_WARN:
			_blow_cap(_p)
			return
		if hissing():          # nobody takes the cap off now with the jug in their hands; empty hands can (S2)
			return
		if GameClock.ms() / 1000.0 - _cap_t < 1.0:        # just jumped back
			return
		var got: float = item.pour(minf(1.6 * dt, _radiator_room()))
		coolant_added += got
		coolant = minf(1.0, coolant + got / COOLANT_L)
		# cold liquid in a hot engine; never while a Problem is interested (the needle only climbs then)
		if attack == null or not attack.interested():
			temp = maxf(minf(temp, TEMP_AMBIENT), temp - got / COOLANT_L * POUR_COOLS)
		if boiled_dry and coolant >= COOLANT_RUN and not Plant.on("no_fix"):
			boiled_dry = false
			for pl in get_tree().get_nodes_in_group("player"):
				if (pl as Node3D).global_position.distance_to(global_position) < 12.0:
					pl.say("The radiator is full again.", 4.0)
		if got > 0.0005:
			_glug_at(Vector3(0, 1.45, -3.6))
		if coolant_leak and coolant_added >= 3.0:
			fix_leak()
			for pl in get_tree().get_nodes_in_group("player"):
				pl.say("The coolant gurgles in and the sealant in the mix grabs the split. The hissing stops.", 5.0))
	_body_root.add_child(rad)
	_build_tyre_service()

	# steam from the grille when it's boiling
	_steam = CPUParticles3D.new()
	_steam.position = Vector3(0, 1.8, -3.6)
	_steam.emitting = false
	_steam.amount = 40
	_steam.lifetime = 1.6
	_steam.direction = Vector3(0, 1, -0.3)
	_steam.spread = 25.0
	_steam.initial_velocity_min = 1.0
	_steam.initial_velocity_max = 2.5
	_steam.gravity = Vector3(0, 1.0, 0)
	_steam.scale_amount_min = 0.4
	_steam.scale_amount_max = 1.0
	var sm := SphereMesh.new()
	sm.radius = 0.25
	sm.height = 0.5
	var steam_mat := StandardMaterial3D.new()
	steam_mat.albedo_color = Color(1, 1, 1, 0.45)
	steam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	steam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = steam_mat
	_steam.mesh = sm
	_body_root.add_child(_steam)
	_hiss = NoiseLoop.new()
	_hiss.kind = NoiseLoop.Kind.STEAM
	_hiss.volume_db = -10.0
	_hiss.position = Vector3(0, 1.6, -3.6)
	_body_root.add_child(_hiss)
	# glugging while liquid actually flows from a can or jug (audio/pour_glug.wav)
	_glug = AudioStreamPlayer3D.new()
	_glug.name = "Glug"
	var gs := load("res://audio/pour_glug.wav") as AudioStreamWAV
	if gs != null:
		gs = gs.duplicate() as AudioStreamWAV
		gs.loop_mode = AudioStreamWAV.LOOP_FORWARD
		gs.loop_begin = 0
		gs.loop_end = int(gs.get_length() * gs.mix_rate)
		_glug.stream = gs
	_glug.volume_db = -3.0
	_glug.unit_size = 4.0
	_glug.max_distance = 40.0
	_body_root.add_child(_glug)

	# rear rack on the back bumper: two places shaped for fuel cans, one for the
	# coolant jug, and an open crate for whatever else you bring
	var rack := Node3D.new()
	rack.name = "RearRack"
	rack.position = Vector3(0, 0.62, 3.26)
	_body_root.add_child(rack)
	rack.add_child(Build.box(Vector3(2.0, 0.06, 0.46), steel, Vector3(0, 0, 0), Vector3.ZERO, "Shelf"))
	rack.add_child(Build.box(Vector3(2.0, 0.05, 0.05), steel, Vector3(0, 0.45, 0.2), Vector3.ZERO, "Bar"))
	for bx in [-1.0, 1.0]:
		rack.add_child(Build.box(Vector3(0.05, 0.5, 0.05), steel, Vector3(bx, 0.22, 0.2), Vector3.ZERO, "Upright"))
	var labels := ["can", "can", "coolant", "any"]
	var xs := [-0.76, -0.32, 0.07, 0.62]
	for k in 4:
		var slot := Node3D.new()
		slot.name = "Slot%d" % k
		slot.position = Vector3(xs[k], 0.04, 0.0)
		slot.set_meta("accepts", labels[k])
		rack.add_child(slot)
		storage_slots.append(slot)
		_build_rack_place(rack, xs[k], labels[k])
		var area := Build.interact_area(Vector3([0.42, 0.42, 0.34, 0.70][k], 0.7, 0.8), rack.position + slot.position + Vector3(0, 0.3, 0.25), "", func(p): _take_from(p, slot), "RackSlot%d" % k)
		area.set_meta("prompt_fn", func(_p) -> String:
			var it := stowed_item(slot)
			return "Take " + it.label() if it != null else "")
		area.set_meta("blocked_fn", func() -> String:
			return "" if stowed_item(slot) != null else {"can": "A fuel can goes here", "coolant": "The coolant jug goes here", "any": "Open crate: a wheel, a rock, whatever you bring"}[labels[k]])
		area.set_meta("see_through", true)   # empty, it lets empty hands aim past it
		area.set_meta("held_blocked_fn", func(_p, item) -> String:
			if stowed_item(slot) == null and not _rack_takes(slot, item):
				return {"can": "Only a fuel can fits here", "coolant": "Only the coolant jug fits here", "any": "It has its own place on the van's side" if item.kind in ["tape", "batteries"] else "It has its own place on the rack"}[labels[k]]
			return "")
		area.set_meta("held_prompt_fn", func(_p, item) -> String:
			if stowed_item(slot) != null:
				return ""
			return "Stow " + item.label() + (" in the crate" if labels[k] == "any" else " on the rack"))
		area.set_meta("held_action", func(_p, item, _dt: float, first: bool):
			if not first or stowed_item(slot) != null:
				return
			if not _rack_takes(slot, item):
				return
			item.stow(slot))
		_body_root.add_child(area)


## Fuel cans and the jug only in their own shape; the crate takes the rest, and one
## of those only when its own places are full.
func _rack_takes(slot: Node3D, item) -> bool:
	var own: String = {"fuel_can": "can", "coolant": "coolant"}.get(item.kind, "any")
	var place := String(slot.get_meta("accepts", "any"))
	if VanStore.fits("tape", item) or VanStore.fits("batteries", item):      # their holder is on the side
		return place == "any" and stowed_item(VanStore.slot(self, item.kind)) != null
	if place != "any" or own == "any":
		return place == own
	for s in storage_slots:
		if String(s.get_meta("accepts")) == own and stowed_item(s) == null:
			return false
	return true


## One place on the rack: a tray that fits the thing's foot, and behind it a white
## board with the thing's own shape on it, like the tool board in a workshop.
func _build_rack_place(rack: Node3D, x: float, what: String) -> void:
	var black := ToonMat.make(Color(0.10, 0.10, 0.11), 0.006)
	var shape := ToonMat.make(Color(0.24, 0.24, 0.27), 0.0)
	var white := ToonMat.make(Color(0.93, 0.93, 0.94), 0.006)
	var foot := Vector2(0.27, 0.19)
	if what == "can":
		foot = Vector2(0.37, 0.18)
	elif what == "any":
		foot = Vector2(0.66, 0.40)
	var high := 0.18 if what == "any" else 0.055
	for s in [-1.0, 1.0]:
		rack.add_child(Build.box(Vector3(foot.x + 0.036, high, 0.018), black, Vector3(x, 0.03 + high * 0.5, s * (foot.y * 0.5 + 0.009)), Vector3.ZERO, "Tray"))
		rack.add_child(Build.box(Vector3(0.018, high, foot.y), black, Vector3(x + s * (foot.x * 0.5 + 0.009), 0.03 + high * 0.5, 0), Vector3.ZERO, "Tray"))
	if what == "any":
		return
	var z := -0.17
	var high_board := 0.72 if what == "can" else 0.52
	rack.add_child(Build.box(Vector3(foot.x + 0.055, high_board, 0.012), white, Vector3(x, 0.03 + high_board * 0.5, z), Vector3.ZERO, "ShapeBoard"))
	z += 0.008
	var parts: Array = [[Vector3(0.26, 0.36, 0.006), Vector3(0, 0.22, 0), 0.0], [Vector3(0.10, 0.08, 0.006), Vector3(0.06, 0.44, 0), 0.0],
		[Vector3(0.06, 0.12, 0.006), Vector3(-0.08, 0.44, 0), 0.0]]
	if what == "can":
		parts = [[Vector3(0.36, 0.44, 0.006), Vector3(0, 0.26, 0), 0.0], [Vector3(0.19, 0.022, 0.006), Vector3(0.05, 0.565, 0), 0.0],
			[Vector3(0.025, 0.09, 0.006), Vector3(-0.03, 0.52, 0), 0.0], [Vector3(0.025, 0.09, 0.006), Vector3(0.13, 0.52, 0), 0.0],
			[Vector3(0.05, 0.17, 0.006), Vector3(-0.15, 0.53, 0.001), 27.0]]
	for q in parts:
		rack.add_child(Build.box(q[0], shape, Vector3(x, 0, z) + (q[1] as Vector3), Vector3(0, 0, q[2]), "Shape"))


## `drags`: ripped open (the nail road), it pulls the van to its side, gently at first and more and more, and slows it;
## whoever steers against it still goes where they like (the user, 2026-12-28). A creature's slow puncture pulls less.
var flat_drags := true
var flat_worn := 0.0             ## 0 just gone .. 1 as bad as it gets
var flat_fx: FlatFx
## `over`: what it ran over (world); the front wheel nearer to it goes. Else the right.
func puncture(drags := true, over := Vector3.INF) -> void:
	if tyre_flat:
		return
	flat_drags = drags
	flat_left = over.is_finite() and to_local(over).x < 0.0
	tyre_flat = true
	flat_worn = 0.0
	refresh_tyre_visuals()
	var at := _wheels[flat_index()].global_position
	flat_fx.bang(at)
	Sfx.play3d("bang", at, 8.0)
	Sfx.play3d("hit_metal_heavy", at, 2.0)
	Hearing.emit(at, Hearing.DOOR, "thump")


## The wheel in trouble, always a front one: the punctured side, the ramp's left. The van
## pulls towards it (the user, 2026-12-23: left flat, left; right flat, right).
var flat_left := false
func flat_index() -> int:
	return 0 if wheel_off or flat_left else 1


## The landing: the wheel's off and gone. See `RampJump`.
func snap_wheel() -> void:
	tyre_flat = true
	wheel_off = true
	tyre_work = 0.0
	tyre.torn_off()
	refresh_tyre_visuals()


## Call after changing tyre_flat / wheel_off / spare_available.
func refresh_tyre_visuals() -> void:
	tyre.sync()
	tyre_stage = tyre.stage()
	_apply_grip()
	var hub: String = tyre.hub
	for i in 2:
		var mine := i == flat_index() and tyre_flat
		var r := WHEEL_RADIUS
		if mine and hub == "flat":
			r *= 0.78
		elif mine and hub == "empty":
			r *= 0.5          # down on the bare hub
		_wheels[i].wheel_radius = r
		var holder := _wheel_meshes[i]
		holder.visible = not (mine and hub == "empty")
		_hubs[i].visible = mine and hub == "empty"
		# the rubber sags and bulges, the steel in it stays round
		var rubber := holder.get_node("Tyre") as MeshInstance3D
		rubber.mesh = SpareWheel.tyre_mesh(mine and hub == "flat")
		rubber.rotation = Vector3.ZERO
		for k in 5:           # the ones being worked on are TyreChange's
			(holder.get_node("Nut%d" % k) as Node3D).visible = not mine
	var spare_on: bool = spare_available and not tyre.spare_out
	_spare_mesh.visible = spare_on or tyre.flat_on_back
	(_spare_mesh as MeshInstance3D).mesh = SpareWheel.tyre_mesh(not spare_on)


## m the springs over wheel `i` give because its tyre is flat (GroundGrip sets them).
func flat_sink(i: int) -> float:
	return FLAT_SINKS if tyre_flat and i == flat_index() and String(tyre.hub) == "flat" else 0.0


## A wet road (the storm): every tyre grips less, so gusts shove the van
## further and it takes longer to stop. 0 dry .. 1 soaked.
func set_wet(w: float) -> void:
	if absf(w - wet) < 0.01:
		return
	wet = w
	_apply_grip()


func _apply_grip() -> void:
	var mul := lerpf(1.0, WET_GRIP, wet)
	for i in _wheels.size():
		var dry := 3.1 if i < 2 else 3.6
		if i == flat_index() and tyre_flat and tyre.hub != "wheel":
			dry = 0.7 if wheel_off else 1.0
		_wheels[i].wheel_friction_slip = dry * mul


func _build_tyre_service() -> void:
	# the spare is one of the van's own wheels
	for n in _spare_mesh.get_children():
		_spare_mesh.remove_child(n)
		n.queue_free()
	_spare_mesh.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0, 2.05, 3.17))
	(_spare_mesh as MeshInstance3D).material_override = SpareWheel.rubber()
	SpareWheel.add_rim(_spare_mesh, 1.0)
	var spare := Build.interact_area(Vector3(0.9, 0.9, 0.5), Vector3(0, 2.10, 3.15), "", func(p):
		if _spare_ready():
			tyre.take_spare(p)
		elif _old_flat_ready():
			tyre.take_old_flat(p), "SpareMount")
	spare.set_meta("prompt_fn", func(_p) -> String:
		if _old_flat_ready():
			return "Take the old flat off the back"
		return "Take the spare wheel" if _spare_ready() else "")
	spare.set_meta("blocked_fn", func() -> String:
		return "No spare on the back" if tyre_flat and not spare_available else "")
	# back onto the empty mount: one not needed after all, or (puzzle #3) the
	# spare from the barn maze's chest
	spare.set_meta("held_prompt_fn", func(_p, item) -> String:
		if item.kind == "spare_wheel" and tyre.flat_on_back:
			return "The old flat hangs here: take it off first"
		if item.kind == "flat_wheel" and _mount_empty():
			return "Hold to hang the old flat on the back"
		return "Hold to mount the spare on the back" if item.kind == "spare_wheel" and _mount_empty() else "")
	spare.set_meta("held_action", func(p, item, dt: float, first: bool):
		if (item.kind == "spare_wheel" or item.kind == "flat_wheel") and _mount_empty():
			tyre_work = dt if first else tyre_work + dt
			if tyre_work >= 2.0:
				p.drop_held()
				item.queue_free()
				tyre_work = 0.0
				if item.kind == "flat_wheel":
					tyre.flat_on_back = true
				else:
					spare_available = true
					tyre.spare_out = false
				Sfx.play3d("latch", _spare_mesh.global_position, -2.0)
				refresh_tyre_visuals())
	_body_root.add_child(spare)

	# the bare hubs, for when the wheel is off
	for i in 2:
		var hub := Build.cyl(WHEEL_RADIUS * 0.5, 0.2, ToonMat.make(Color(0.42, 0.42, 0.43), 0.015, 0.5), Vector3.ZERO, Vector3(0, 0, 90), 12, "BareHub")
		hub.visible = false
		_wheels[i].add_child(hub)      # on the wheel's node, so it rides the suspension
		_hubs.append(hub)
	_bare_hub = _hubs[0]
	tyre = preload("res://scripts/vehicle/TyreChange.gd").new()
	add_child(tyre)
	tyre.setup(self)
	flat_fx = FlatFx.make(self)
	grip = GroundGrip.new()
	add_child(grip)
	grip.setup(self)


func _spare_ready() -> bool:
	return tyre_flat and spare_available and not tyre.spare_out and linear_velocity.length() < 0.8


func _mount_empty() -> bool:
	return (not spare_available or bool(tyre.spare_out)) and not tyre.flat_on_back


func _old_flat_ready() -> bool:
	return tyre.flat_on_back and linear_velocity.length() < 0.8


## Nearby unheld FuelDrum resting next to the filler cap (within 2.6 m horizontally)
## so a solo or co-op player who rolled the drum beside the van can pour directly.
func _nearby_fuel_drum() -> FuelDrum:
	var tree := get_tree()
	if tree == null:
		return null
	var fp := filler_point()
	for n in tree.get_nodes_in_group("carryable"):
		if n is FuelDrum:
			var d := n as FuelDrum
			if d.stowed_in == null and not d.freeze and d.litres > 0.05:
				var hdist := Vector2(d.global_position.x - fp.x, d.global_position.z - fp.z).length()
				if hdist <= 2.6 and absf(d.global_position.y - fp.y) <= 2.5:
					return d
	return null


## One tick of pouring a can into the tank; returns the litres that went in.
func pour_fuel(can, dt: float) -> float:
	var room := FUEL_CAPACITY - fuel
	var got: float = can.pour(minf(POUR_RATE * dt, room))
	fuel += got
	if got > 0.0005:           # an empty can (or a full tank) makes no pouring sound
		_glug_at(Vector3(-1.2, 1.4, 1.9))
	return got


## The filler cap, and where to stand to pour into it (on the ground).
func filler_point() -> Vector3:
	return _body_root.global_transform * Vector3(-1.22, 1.40, 1.9)


func filler_stand() -> Vector3:
	return _on_ground(_body_root.global_transform * Vector3(-2.05, 1.0, 1.9))


## Where to stand at the rear rack.
func rack_stand() -> Vector3:
	return _on_ground(_body_root.global_transform * Vector3(0, 1.0, 4.35))


func _on_ground(at: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.0, at + Vector3.DOWN * 6.0, 1, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return (hit["position"] as Vector3) if not hit.is_empty() else Vector3(at.x, Landscape.ground(at.x, at.z), at.z)


## A free rack slot for `item`: cans in the can slots first, anything in the last.
func free_slot_for(item: Carryable) -> Node3D:
	for s in storage_slots:
		if stowed_item(s) != null:
			continue
		if _rack_takes(s, item):
			return s
	return null


## Naresh's own tyre fix (a random act): slowly, badly, but it holds.
func naresh_fix_tyre() -> void:
	if not tyre_flat:
		return
	tyre_flat = false
	tyre_work = 0.0
	wheel_off = false
	spare_available = false
	refresh_tyre_visuals()


func stowed_item(slot: Node3D) -> Carryable:
	for c in slot.get_children():
		if c is Carryable:
			return c
	return null


func _take_from(p, slot: Node3D) -> void:
	var it := stowed_item(slot)
	if it != null:
		p.pick_up(it)
		# straight into your hands: popped up inside the rack's bars on a
		# slope it snagged and dropped (the water works, 2026-10-05)
		if p.held == it:
			it.global_position = p.hold_point(it)
			it.linear_velocity = Vector3.ZERO
			it.reset_physics_interpolation()


## Everything stowed on the rack, in kg: heavier cargo burns more fuel.
func cargo_mass() -> float:
	var m := 0.0
	for s in storage_slots:
		var it := stowed_item(s)
		if it != null:
			m += it.mass
	return m


func _glass() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.62, 0.80, 0.86, 0.16)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Glossy glass put a hard sun glint in the middle of the driver's view.
	m.roughness = 0.45
	m.metallic = 0.0
	m.metallic_specular = 0.15
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	return m


# --- seating -------------------------------------------------------------------

func _try_seat(p: PlayerRig, role: String) -> void:
	if role == "driver" and driver != null:
		return
	if role == "passenger" and passenger != null:
		return
	if not door_locks.pull(p, role):
		return
	p.enter_seat(self, seat_nodes[role], role)


func on_seat_entered(p: PlayerRig, role: String) -> void:
	if role == "driver":
		driver = p
	else:
		passenger = p
	Hearing.emit(global_position, Hearing.DOOR, "door")
	# The hull and the door prompt volumes must not block the seated player's
	# view ray, or they permanently show "sit in the seat you are already in".
	p.ray.add_exception(self)
	for c in _body_root.get_children():
		if c is Area3D:
			p.ray.add_exception(c)


func on_seat_exited(p: PlayerRig, role: String) -> void:
	if role == "driver":
		driver = null
	else:
		passenger = null
	Hearing.emit(global_position, Hearing.DOOR, "door")
	p.ray.remove_exception(self)
	for c in _body_root.get_children():
		if c is Area3D:
			p.ray.remove_exception(c)


## Where somebody gets out: beside their own door; where a house, a wall or a car leaves no room there, further along that
## side, on the other side, behind or in front. Never onto a roof or through a wall (List 12).
func exit_transform_for(role: String) -> Transform3D:
	var side := -1.0 if role == "driver" else 1.0
	var spots: Array[Vector3] = []
	for s: float in [side, -side]:
		for z: float in [-1.7, 0.2, 2.0]:
			spots.append(Vector3(s * 2.1, 0, z))
	spots.append_array([Vector3(0, 0, 4.6), Vector3(0, 0, -4.4)])
	# level, also when the van lies on its side
	var turn := Basis(Vector3.UP, global_transform.basis.get_euler().y)
	for strict: bool in [true, false]:       # at a cliff, better a long step down than a wall
		for at: Vector3 in spots:
			var feet := _room_at(turn, at, 1.6 if strict else 7.0)
			if feet == Vector3.INF:
				continue
			var yaw := turn.get_euler().y + (PI * 0.5 * signf(at.x) if at.x != 0.0 else PI if at.z < 0.0 else 0.0)      # facing the van
			return Transform3D(Basis(Vector3.UP, yaw), feet + Vector3.UP * 0.1)
	# walled in on every side: on the ground at the own door, as it always was
	var tight := global_position + turn * spots[0]
	tight.y = Landscape.ground(tight.x, tight.z) + 0.1
	return Transform3D(Basis(Vector3.UP, turn.get_euler().y + PI * 0.5 * side), tight)


## The ground at `at` (level, in the van's heading) if a person fits there and nothing solid stands between it and the van.
func _room_at(turn: Basis, at: Vector3, drop: float) -> Vector3:
	const WORLD := 1 | 64
	var space := get_world_3d().direct_space_state
	var to := global_position + turn * at
	var from := global_position + turn * Vector3(clampf(at.x, -0.9, 0.9), 0, clampf(at.z, -2.6, 2.6))
	var g := Landscape.ground(to.x, to.z)
	if g > to.y and g < to.y + 1.6:          # the bank beside the road
		to.y = g
	var q := PhysicsRayQueryParameters3D.create(to + Vector3.UP * 1.0, to + Vector3.DOWN * drop, WORLD, [get_rid()])
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return Vector3.INF
	var feet: Vector3 = hit["position"]
	for h: float in [0.0, 0.6]:              # hip and chest: the van's middle is 0.7 m up
		var way := PhysicsRayQueryParameters3D.create(from + Vector3.UP * h, Vector3(to.x, maxf(feet.y + 0.7, from.y) + h, to.z), WORLD, [get_rid()])
		if not space.intersect_ray(way).is_empty():
			return Vector3.INF
	var body := CapsuleShape3D.new()
	body.radius = 0.32
	body.height = 1.4
	var room := PhysicsShapeQueryParameters3D.new()
	room.shape = body
	room.transform = Transform3D(Basis(), feet + Vector3.UP * 1.0)
	room.collision_mask = WORLD | 8          # the van itself too: it may lie on its side
	return feet if space.intersect_shape(room, 1).is_empty() else Vector3.INF


## Shoved out of their door by the other seat (a fun mechanic, the user
## 2026-10-07): at any speed, thrown with the van's speed plus a shove
## sideways, the same tumble as being hit by it. A pushed driver leaves the
## van rolling on with nobody at the wheel.
func push_out(victim: PlayerRig, by: PlayerRig) -> void:
	if victim.seat == null or victim.vehicle != self:
		return
	var role := victim.seat_role
	if door_locks.locked[role]:
		door_locks.rattle(role)      # shoved against a locked door: it stays shut
		by.think("Their door is locked...", 2.0)
		return
	var side := -1.0 if role == "driver" else 1.0
	var v := linear_velocity
	victim.exit_vehicle()
	print("[push] P%d pushed P%d out of the %s's door at %.1f m/s" % [by.index + 1, victim.index + 1, role, v.length()])
	victim.knock(v + global_transform.basis.x * side * 4.0 + Vector3.UP * 2.5, self)
	Sfx.play3d("door_open", victim.global_position, 2.0)
	victim.say("P%d shoved you out of the van!" % (by.index + 1), 3.0)


## A head-butt: a hollow thump and the body rocks on its springs.
func thump(at: Vector3, dir: Vector3) -> void:
	Sfx.play3d("hit_metal", at, 2.0)
	Hearing.emit(at, Hearing.DOOR, "thump")
	if not freeze:
		apply_impulse(dir * 260.0, at - global_position)
	var local := global_transform.basis.inverse() * dir
	var tw := create_tween()
	tw.tween_property(_body_root, "rotation", Vector3(-local.z * 0.05, 0, local.x * 0.05), 0.08)
	tw.tween_property(_body_root, "rotation", Vector3(local.z * 0.03, 0, -local.x * 0.03), 0.18)
	tw.tween_property(_body_root, "rotation", Vector3.ZERO, 0.3)


func swap_roles() -> void:
	if linear_velocity.length() > 1.0:
		return
	var d := driver
	var p := passenger
	if d != null:
		d.exit_vehicle()
	if p != null:
		p.exit_vehicle()
	if d != null:
		d.enter_seat(self, seat_nodes["passenger"], "passenger")
	if p != null:
		p.enter_seat(self, seat_nodes["driver"], "driver")


# --- driving -------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	var leak := attack.leak_rate() if attack != null else fuel_leak
	if leak > 0.0:
		fuel = maxf(0.0, fuel - leak / 60.0 * delta)
	var speed := linear_velocity.length()
	var fwd_speed := -global_transform.basis.z.dot(linear_velocity)

	var throttle_in := debug_throttle
	var brake_in := 0.0
	var steer_in := debug_steer
	var clutch_in := -1.0              # a racing wheel's clutch pedal; -1 = none, it works by itself

	if driver != null and driver.dev != null and not driver.journal_open:
		var dev := driver.dev
		throttle_in = maxf(debug_throttle, dev.throttle())
		brake_in = dev.brake()
		clutch_in = dev.clutch()
		steer_in = dev.steer() if absf(dev.steer()) > 0.001 else debug_steer
		if dev.just_pressed("handbrake") and (breath_lock != driver or Plant.on("no_breath_lock")):
			set_parking_brake(not parking_brake)
		# on a keyboard Q is the map's "previous stamp" while the map is up
		if dev.just_pressed("ignition") and (not driver.map_open or Gearbox.on_pad(dev) or dev.rim_pressed("ignition")):
			toggle_engine()
		if (dev.just_pressed("headlights") and not blinkers.owns_dpad(driver)) or dev.rim_pressed("headlights"):
			set_headlights(not headlights_on)
		if dev.just_pressed("swap_seat") and not driver.phone_open and not gearbox.owns_bumpers(driver):
			swap_roles()
			return
		if dev.just_pressed("nav_swing") and not driver.map_open:
			swing_nav()
	if passenger != null and passenger.dev != null and not passenger.journal_open:
		var pdev := passenger.dev
		# the lever sits between the seats: the passenger can pull it too
		if pdev.just_pressed("handbrake") and (breath_lock != passenger or Plant.on("no_breath_lock")):
			set_parking_brake(not parking_brake)
		if pdev.just_pressed("headlights"):
			set_headlights(not headlights_on)
		if pdev.just_pressed("nav_swing") and not passenger.map_open:
			swing_nav()
		# LB turns the binoculars' zoom while they are up (and gallery/photo zoom while phone is open)
		if pdev.just_pressed("swap_seat") and passenger.zoom < 1.2 and not passenger.phone_open:
			swap_roles()
			return

	_braking = brake_in > 0.05 and (fwd_speed > 0.6 or not engine_on or gearbox.manual)      # else the pedal is reverse
	drive_forces(delta, throttle_in, brake_in, steer_in, clutch_in)
	_update_parked(delta, speed)
	_safety_net(delta)
	_look_hung(delta)

	_update_condition(delta, speed, throttle_in)
	_update_visuals(delta, speed, fwd_speed)
	blinkers.tick(delta)
	gearbox.tick(delta)
	tyre.tick(delta, speed)
	_update_phone_charger()
	_check_pedestrians(speed)
	if attack != null:
		attack.tick(delta, speed, throttle_in)


## Steering, engine and brakes from the pedals: the part of the tick that moves the van. Also run on its own by the
## online co-op test's joining game (net/NetCoop.gd) to predict the van while its Player 2 drives.
func drive_forces(delta: float, throttle_in: float, brake_in: float, steer_in: float, clutch_in := -1.0) -> void:
	var speed := linear_velocity.length()
	var fwd_speed := -global_transform.basis.z.dot(linear_velocity)
	# steering: less lock the faster you go, springs back to centre
	var lock: float = lerp(STEER_MAX, STEER_MIN, clampf(speed / 24.0, 0.0, 1.0))
	var target := steer_in * lock
	var rate := STEER_SPEED if absf(steer_in) > 0.05 else STEER_RETURN
	# A flat pulls the steering wheel to its own side, more the longer it is driven on, never so hard that the driver
	# can't hold it straight or turn the other way. With no spare left it can be nursed on: slow, pulling, but it goes where you steer.
	var rim: bool = tyre_flat and not wheel_off and tyre.on_the_rim()
	var bad: bool = tyre_flat and tyre.hub != "wheel"      # a good wheel on loose nuts drives, until it comes off
	var dragged := bad and not wheel_off and flat_drags and not rim
	var to_flat := -1.0 if flat_index() == 0 else 1.0      # our steering: + is right
	if dragged and speed > 0.15:
		flat_worn = minf(1.0, flat_worn + clampf(speed / 4.0, 0.0, 1.0) * delta / FLAT_GROWS)
		target = clampf(target + to_flat * lock * lerpf(FLAT_PULL.x, FLAT_PULL.y, flat_worn), -lock, lock)
	_steer = move_toward(_steer, target, rate * lock * delta)
	# Godot's `steering` is positive-left; our input is positive-right.
	steering = -_steer + (0.055 if bad and wheel_off and speed > 2.0 else 0.0) - (0.055 * to_flat if bad and not wheel_off and not dragged and speed > 0.5 else 0.0)

	# engine
	var out := 0.0
	if gearbox.manual:
		out = gearbox.drive(delta, throttle_in, fwd_speed, clutch_in) * heat_power()
	elif engine_on and fuel > 0.0:
		if throttle_in > 0.01:
			var fade: float = clampf(1.0 - maxf(fwd_speed, 0.0) / ENGINE_FADE, 0.04, 1.0)
			out = ENGINE_PEAK * throttle_in * fade * heat_power() * (0.0 if Plant.on("no_power") and coolant_added > 0.0 else 1.0)
		elif brake_in > 0.01 and fwd_speed < 0.6:
			out = -REVERSE_FORCE * brake_in
	# Measured: positive engine_force pushes this rig toward +Z, but the van's
	# nose is -Z, so drive forces are negated here rather than flipping the mesh.
	if bad:
		out *= 0.52
	if dragged:
		out *= clampf(2.0 - speed * 2.0 / lerpf(FLAT_TOP.x, FLAT_TOP.y, flat_worn), 0.0, 1.0)
	elif rim:
		out *= clampf(2.0 - speed * 2.0 / RIM_TOP, 0.0, 1.0)
	if attack != null:
		out *= attack.power()
	if tyre.dug_in:              # down on the bare hub: it stops here, whatever the pedals say
		if speed < 0.4 and throttle_in < 0.01 and brake_in < 0.01:
			tyre.dug_in = false
		else:
			out = 0.0
	engine_force = -out
	if gearbox.manual and clutch_in >= 0.0 and out != 0.0 and sleeping:
		sleeping = false         # it can creep off without a pedal pressed

	var b := 0.0
	# S brakes while moving forward; stopped (or rolling back) with the engine
	# running it is reverse. With the engine off it is always the brake pedal,
	# which is what stops a van rolling back after a stall on a hill.
	# With manual gears it is only ever the brake: reverse is a gear.
	if brake_in > 0.01 and (fwd_speed > 0.6 or not engine_on or gearbox.manual):
		# on a wet road the tyres give up sooner: the pedal does less
		if not brakes.press(brake_in, fwd_speed):
			b = BRAKE_FORCE * brake_in * lerpf(1.0, WET_BRAKE, wet)
	if not engine_on or throttle_in < 0.01:
		b += IDLE_DRAG
	if gearbox.manual:
		b += gearbox.drag        # the engine holds it back in a low gear
	if dragged:
		b += lerpf(1.0, 12.0, clampf((speed - lerpf(FLAT_TOP.x, FLAT_TOP.y, flat_worn)) / 6.0, 0.0, 1.0))
	if tyre.dug_in:
		b = maxf(b, FLAT_BRAKE)
	# Drive-away: pulling off (or reversing) with the engine running lets the
	# handbrake off. Otherwise it holds, and nothing else does: no hidden
	# auto-hold, so a van left with it off rolls down any slope.
	if parking_brake and engine_on and fuel > 0.0 and (throttle_in > 0.01 or (brake_in > 0.01 and fwd_speed < 0.6)) \
			and (not gearbox.manual or (gearbox.gear != Gearbox.N and throttle_in > 0.01 and gearbox.bites())):
		set_parking_brake(false)
	if parking_brake:
		b = maxf(b, HANDBRAKE_FORCE)
	brake = b
	# A wheel with engine_force on it ignores `brake` (an impulse a tick): with a clutch pedal the van creeps by itself,
	# so the brake is taken off the pull here, else a light foot could not hold it. Rolling against the pull (back down
	# a hill) the two work together: nothing to take off.
	if gearbox.manual and clutch_in >= 0.0 and out * fwd_speed > -0.05 * absf(out):
		engine_force = -signf(out) * maxf(absf(out) - b / delta, 0.0)
	grip.tick(delta, throttle_in, brake_in)      # last: what the ground under each wheel makes of it


## Litres a km: the engine and tyres cost the same at any speed, the air far more the faster you go (the user,
## 2026-12-28: "driving fast uses more fuel than driving slowly"). `load`: the pedal, and a hill on top of it.
static func burn_per_km(speed: float, load: float) -> float:
	var air := FUEL_FAST * pow(maxf(speed, 0.0) / FUEL_FAST_AT, 2.5)
	return (FUEL_PER_KM * 0.6 + air) * (0.75 + 0.5 * load)


func _update_condition(delta: float, speed: float, throttle_in: float) -> void:
	odometer += speed * delta
	var temp_was := temp
	if coolant_leak:
		coolant = maxf(0.08, coolant - COOLANT_DRAIN * delta * (1.0 if engine_on else 0.25))
	if engine_on:
		var load: float = throttle_in * (1.0 + clampf(_grade() * 4.0, 0.0, 1.6))
		var km := speed * delta / 1000.0
		var cargo := 1.0 + cargo_mass() / CARGO_FUEL_KG
		fuel = maxf(0.0, fuel - km * burn_per_km(speed, load) * cargo * (1.35 if tyre_flat else 1.0)
			- FUEL_IDLE_PER_S * delta * lerpf(1.0, 0.2, clampf(speed / 6.0, 0.0, 1.0)))
		# Equilibrium model: heat target rises with load, falls with airflow.
		# Ordinary driving settles near TEMP_NORMAL; only load beyond flat full
		# throttle (climbing, towing) pushes it toward the warning lamp.
		var target_temp: float = TEMP_NORMAL + maxf(0.0, load - 0.9) * TEMP_CLIMB_GAIN - clampf(speed, 0.0, 25.0) * 0.25
		if speed < 2.0:
			target_temp += IDLE_HEAT
		# the less coolant, the hotter it runs
		target_temp += maxf(0.0, 1.0 - coolant / COOLANT_ENOUGH) * LEAK_HEAT
		target_temp = clampf(target_temp, TEMP_AMBIENT, TEMP_MAX + 4.0)
		var rise := LEAK_RISE_RATE if coolant < 0.6 else TEMP_RISE_RATE
		temp = move_toward(temp, target_temp, (rise if target_temp > temp else TEMP_FALL_RATE) * delta)
		_problem_heat(temp_was, delta, speed, throttle_in, true)
		if temp >= TEMP_MAX:
			# boiled: the engine cuts out and will not restart until it cools
			engine_on = false
			heat_lockout = true
			if attack != null and attack.interested():
				boil_dry()
			else:
				_fail_start("The engine cut out - it's boiling. It won't restart until it cools.")
		battery = minf(1.0, battery + 0.02 * delta)
		rpm_norm = clampf(0.16 + throttle_in * 0.55 + clampf(speed / 26.0, 0.0, 1.0) * 0.42, 0.0, 1.0)
		if fuel <= 0.0:
			toggle_engine()
			_fail_start("The engine sputters and dies: the tank is empty." + _leak_word())
	else:
		temp = maxf(TEMP_AMBIENT, temp - (LEAK_COOL_RATE if coolant < 0.6 and (boiled_dry or coolant_leak) else 1.6) * delta)
		_problem_heat(temp_was, delta, speed, throttle_in, false)
		if Plant.on("free_coolant") and attack != null and attack.interested() and fmod(Time.get_ticks_msec() / 1000.0, 5.0) < delta:
			coolant = minf(1.0, coolant + 0.05)
		if temp >= TEMP_MAX and attack != null and attack.interested() and not boiled_dry:
			heat_lockout = true
			boil_dry()
		if heat_lockout and temp < RESTART_BELOW:
			heat_lockout = false
		rpm_norm = maxf(0.0, rpm_norm - 1.8 * delta)
		if headlights_on:
			battery = maxf(0.0, battery - 0.004 * delta)
		if cab_light_on:
			battery = maxf(0.0, battery - 0.0005 * delta)
		if battery < BATTERY_REST and not headlights_on and not cab_light_on and indicator == 0:
			battery += BATTERY_REST / BATTERY_REST_S * delta
	# the pressure under the cap; `_temp_last`: got hot at once (a load)
	if temp > TEMP_WARN and (engine_on or _temp_last <= TEMP_WARN or (attack != null and attack.interested())):
		cap_pressure = 1.0
	else:
		cap_pressure = maxf(0.0, cap_pressure - delta / (HISS_BOILED_S if boiled_dry else HISS_S))
	_temp_last = temp
	_tell_driver(delta, throttle_in, speed)
	if _audio:
		var thr := 0.0
		if driver != null and driver.dev != null and engine_on:
			thr = driver.dev.throttle()
		_audio.set_state(engine_on, rpm_norm, speed, maxf(thr, debug_throttle))


## The heat rule (VanAttack): while a Problem is interested the needle never
## falls and climbs by its rate (harder driving, faster), and once steaming the
## coolant boils away.
func _problem_heat(temp_was: float, delta: float, speed: float, throttle_in: float, running: bool) -> void:
	if attack == null or (not attack.interested() and not Plant.on("heat_always")):
		return
	var add := attack.heat_rate(speed, throttle_in, running) * delta
	var t := minf(TEMP_MAX + 4.0, maxf(temp, temp_was) + add)
	attack.heat_added += t - temp
	temp = t
	if temp > TEMP_WARN:
		coolant = maxf(0.05, coolant - VanAttack.BOIL_AWAY * delta)
		if coolant < 0.6:
			boiled_dry = true


## Boiled by a Problem: a kettle's hiss, half the coolant gone as steam, and
## it won't start again until the radiator is filled.
func boil_dry() -> void:
	boiled_dry = true
	coolant = minf(coolant, VanAttack.BOILED_TO)
	Sfx.play3d("hit_metal", global_transform * Vector3(0, 1.2, -3.4), -2.0)
	_fail_start("The engine coughs and dies. Steam pours from the grille: the radiator has boiled dry.")


## Uphill grade, 0 on the flat or downhill. The nose is -Z, so a raised nose
## makes basis.z point down.
func _grade() -> float:
	return maxf(0.0, -global_transform.basis.z.y)


func _update_visuals(delta: float, speed: float, _fwd_speed: float) -> void:
	_roll_wheels()
	_rest_wheels(delta)
	if _steering_wheel:
		_steering_wheel.rotation_degrees.z = -rad_to_deg(_steer) * 3.6

	var kmh := speed * 3.6
	cab.tick(delta, kmh)
	if start_fail_t > 0.0:
		start_fail_t -= delta
	if _steam:
		_steam.emitting = coolant_leak or hissing()
		# only on a change: setting `amount` resets every particle (even to the
		# same value), which every tick meant the steam never got to rise
		var puffs := 60 if coolant_leak else 24
		if _steam.amount != puffs:
			_steam.amount = puffs
	if _hiss:
		# the split hose: a hiss while it runs, down to a quiet simmer once it stands
		_stood = 0.0 if engine_on or not coolant_leak or Plant.on("ww_hiss_on") else _stood + delta
		_hiss.target = (0.9 if engine_on else lerpf(0.4, 0.06, clampf(_stood / 12.0, 0.0, 1.0))) if coolant_leak else (0.3 if hissing() else 0.0)
		# boiled dry: a kettle on the boil until it cools below the warning
		if boiled_dry and hissing():
			_hiss.target = 1.0
	# hot metal ticks, faster the hotter it gets (#6: the engine ticks hotter)
	if temp > TICK_FROM:
		_tick_t -= delta
		if _tick_t <= 0.0:
			_tick_t = tick_every()
			hot_ticks += 1
			Sfx.play3d("click", global_transform * Vector3(0, 1.0, -3.2), -16.0 + 8.0 * clampf((temp - TICK_FROM) / 22.0, 0.0, 1.0))
	else:
		_tick_t = 0.0
	if _glug:
		_pour_t -= delta
		var flowing := _pour_t > 0.0 and not Sfx.muted
		if flowing and not _glug.playing:
			_glug.play()
		elif not flowing and _glug.playing:
			_glug.stop()
	_update_lights()
	_update_wipers(delta)
	_update_nav_screen(delta)
	_nav_timer -= delta
	var nav: Label3D = _needles.get("nav_label")
	if nav and _nav_timer <= 0.0:
		_nav_timer = 0.25
		var t := _nav_text()
		if t != nav.text:
			nav.text = t
			# shrink the text to fit the glass (0.36 x 0.21 m): pace notes run long
			var longest := 1
			var lines := t.split("
")
			for l in lines:
				longest = maxi(longest, l.length())
			var size := minf(0.040, minf(0.33 / (longest * 0.6), 0.17 / (lines.size() * 1.35)))
			nav.pixel_size = size / 96.0


## Broad direction only, per the design: no map, no route, just where Bessi is.
## Points at the most recent stamp on the paper map - wherever you decided to
## go - not at Bessi. Finding the way is the players' job.
func _nav_text() -> String:
	if battery <= 0.02:
		return ""
	if nav_signal_lost:
		# a flicker: the screen keeps trying and losing it
		var k := int(Time.get_ticks_msec() / 250) % 11
		if k == 3 or k == 7:
			return ""
		return "NO SIGNAL" if k < 6 else "NO SIGNAL
searching..."
	if nav_override.is_valid():
		var t: String = nav_override.call()
		if t != "":
			return t
	var ms := get_tree().get_first_node_in_group("map_state") as MapState
	if ms == null or ms.stamps.is_empty():
		return "NAV\nno pin\nput the napin on the map" if ms != null and ms.napin else "NAV\nno pin"
	var st: Dictionary = ms.stamps[ms.stamps.size() - 1]
	var goal: Vector2 = st["pos"]
	var to := Vector3(goal.x, 0, goal.y) - global_position
	to.y = 0.0
	var local := global_transform.basis.inverse() * to
	var ang := rad_to_deg(atan2(local.x, -local.z))
	var dir := "AHEAD"
	if absf(ang) > 150.0:
		dir = "BEHIND"
	elif ang > 30.0:
		dir = "RIGHT >"
	elif ang < -30.0:
		dir = "< LEFT"
	return "%s  %.2f km\n%s\nODO %.1f km" % [String(st["type"]).to_upper(), to.length() * 0.001, dir, odometer * 0.001]


## The wheels turn by the ground the van has really covered along its own nose:
## engine or no engine, forwards or back. Locked by the handbrake they slide.
## Under ROLL_STEP nothing turns yet, so a standing van's trembling never adds up.
const ROLL_STEP := 0.004

func _roll_wheels() -> void:
	if freeze or parking_brake or not _roll_from.is_finite():
		_roll_from = global_position
		return
	var d := -global_transform.basis.z.dot(global_position - _roll_from)
	if absf(d) < ROLL_STEP:
		return
	_roll_from = global_position
	if absf(d) > 3.0:
		return                # put somewhere else, not driven
	_wheel_spin = wrapf(_wheel_spin + d / WHEEL_RADIUS, 0.0, TAU)
	for i in _spins.size():
		var r: float = tyre.standing_radius() if i == flat_index() and tyre_flat else WHEEL_RADIUS
		_spins[i] = wrapf(_spins[i] + d / r, 0.0, TAU)


## How a drawn wheel is turned. Set outright: Godot spins the wheel's own node
## as well, by its own reckoning, and the two together looked like nonsense.
func _wheel_basis(i: int) -> Basis:
	var b := global_transform.basis.orthonormalized()
	if i < 2:
		b = b * Basis(Vector3.UP, steering)
	if tyre_flat and i == flat_index() and String(tyre.hub) == "wheel" and tyre.nuts_off() > 0 and linear_velocity.length() > 0.3:
		b = b * Basis(Vector3.BACK, sin(_spins[i]) * 0.09)      # loose on its studs
	return b * Basis(Vector3.RIGHT, -_spins[i])


## Draws each wheel standing on the ground you see. The physics wheel stops on
## the collider, but the road is drawn a few cm above it, and a frozen van's
## wheels are not moved at all. In the air they hang at full reach.
func _rest_wheels(delta: float) -> void:
	var space := get_world_3d().direct_space_state
	var up := global_transform.basis.y.normalized()
	for i in _wheels.size():
		var radius := WHEEL_RADIUS
		var lifted := 0.0
		if i == flat_index() and tyre_flat:
			radius = tyre.standing_radius()
			lifted = tyre.rise()           # hanging, the van on the jack
		var mount := global_transform * _wheel_anchor[i]
		var from := mount + up * 0.2
		var q := PhysicsRayQueryParameters3D.create(from, mount - up * 1.1, collision_mask & ~LevelBuilder.VAN_BLOCK, [get_rid()])
		var hit := space.intersect_ray(q)
		var drop := WHEEL_REST
		if not hit.is_empty():
			var at: Vector3 = hit["position"]
			var n: Vector3 = hit["normal"]
			var d := from.distance_to(at) - 0.2 - _road_raise(at) * up.y - radius / maxf(n.dot(up), 0.75)
			if d < WHEEL_REST + 0.12:
				drop = maxf(d, -0.05) + grip.sink
		_wheel_drop[i] = drop if is_nan(_wheel_drop[i]) else lerpf(_wheel_drop[i], drop, 1.0 - exp(-25.0 * delta))
		var centre := mount - up * (_wheel_drop[i] - lifted)
		_wheel_meshes[i].global_transform = Transform3D(_wheel_basis(i), centre)
		if i == flat_index() and tyre_flat:        # the rim turns in it; the flat stays where the ground is
			(_wheel_meshes[i].get_node("Tyre") as Node3D).rotation = Vector3(_spins[i], 0, 0) if String(tyre.hub) == "flat" else Vector3.ZERO
		if i < _hubs.size():
			_hubs[i].global_transform = Transform3D(_wheel_basis(i) * Basis(Vector3.BACK, PI * 0.5), centre)


## How far the drawn road lies above the ground's collider here (Landscape.build_road).
func _road_raise(at: Vector3) -> float:
	var off := Landscape.road_distance(at.x, at.z)
	if off > Landscape.ROAD_HALF + Landscape.SHOULDER or Landscape.grid_n <= 0:
		return 0.0
	var road_y := Landscape._grid_sample(Landscape.grid_road_h, at.x, at.z, NAN)
	if is_nan(road_y):
		return 0.0
	var raise := road_y + (0.055 if off <= Landscape.ROAD_HALF else 0.03) - at.y
	return raise if raise > 0.0 and raise < 0.2 else 0.0      # else: a bridge deck, a kerb, another level


## Raycast-wheel brakes still let a van creep a few cm/s on a steep grade. Once
## it has stopped on the handbrake with its wheels down, freeze it in place;
## letting the handbrake off releases it on the same tick.
func _update_parked(delta: float, speed: float) -> void:
	if _teleport_hold > 0.0:
		_teleport_hold -= delta
		if freeze:
			freeze = false
		# the wheels are put in place by the physics over the first ticks; draw
		# them where they are each tick, not smoothed from where the van had been
		for w in _wheels:
			w.reset_physics_interpolation()
			for n in w.find_children("*", "Node3D", true, false):
				(n as Node3D).reset_physics_interpolation()
		return
	var grounded := true
	for w in _wheels:
		if not w.is_in_contact():
			grounded = false
	# once frozen, stay frozen: a frozen body's wheels stop reporting contact,
	# and dropping out on that crept the van downhill a few cm at a time
	var settle := parking_brake and speed < 0.25 and (grounded or freeze)
	_parked_t = _parked_t + delta if settle else 0.0
	var want := _parked_t > 0.6
	if want != freeze:
		freeze = want


func _safety_net(delta: float) -> void:
	var g := Landscape.ground(global_position.x, global_position.z)
	if global_position.y < g - FELL or global_position.y < -150.0:
		if _has_safe:
			linear_velocity = Vector3.ZERO
			angular_velocity = Vector3.ZERO
			global_transform = _safe_xf
			snap_visuals()
			for pl in get_tree().get_nodes_in_group("player"):
				if (pl as Node3D).global_position.distance_to(global_position) < 30.0 or pl.get("vehicle") == self:
					pl.say("The van lurches and drops, and somehow it's back on solid ground where it was a moment ago.", 5.0)
		return
	_safe_t += delta
	if _safe_t < SAFE_EVERY:
		return
	_safe_t = 0.0
	var grounded := true
	for w in _wheels:
		grounded = grounded and w.is_in_contact()
	if grounded and global_transform.basis.y.y > 0.9 and absf(global_position.y - g) < 3.0:
		_safe_xf = global_transform
		_has_safe = true


## The developer menu's "fix everything": fuel, heat, coolant, leaks, the
## battery, a flat tyre, whatever a creature did, and back on its wheels.
func repair_all() -> void:
	var dmg := get_node_or_null("VanDamage")
	if dmg != null:
		dmg.call("repair_all")
	fuel = FUEL_CAPACITY
	temp = TEMP_NORMAL
	coolant = 1.0
	coolant_leak = false
	coolant_added = 0.0
	cap_pressure = 0.0
	heat_lockout = false
	boiled_dry = false
	fuel_leak = 0.0
	battery = 1.0
	tyre_flat = false
	wheel_off = false
	nuts_found = false
	spare_available = true
	tyre.spare_out = false
	tyre.flat_on_back = false
	tyre.tools_home()
	grip.reset()
	refresh_tyre_visuals()
	if attack != null:
		attack.reset()
		attack.set_tarp(false)
	if global_transform.basis.y.y < 0.9:
		recover()


## On its side or roof and not going anywhere; or leaning, or hung up with its wheels off the ground, for a while.
func is_upset() -> bool:
	return (global_transform.basis.y.y < 0.5 and linear_velocity.length() < 3.0) or _hung_t > HUNG_S


const LEANS := 0.77                ## cosine: past 40 degrees no road or bank it could have driven up
const HUNG_S := 2.5
var _hung_t := 0.0

## Two wheels or more in the air and not moving, or leaning steeply. Not on the jack; a frozen van's wheels report nothing.
func _look_hung(delta: float) -> void:
	var off := 0
	if not freeze and float(tyre.raised) <= 0.0:
		for w in _wheels:
			off += int(not w.is_in_contact())
	var stuck := linear_velocity.length() < 0.5 and (off >= 2 or global_transform.basis.y.y < LEANS)
	_hung_t = _hung_t + delta if stuck else 0.0


## Where it is set down from now on: the ramp jump's far side (RampJump), before it has stood there itself.
func set_safe(xf: Transform3D) -> void:
	_safe_xf = xf
	_has_safe = true
	_safe_t = 0.0


## Is the way there free of the river? Righting the van must never carry it across. In the old bridge's gap the side
## is the one the ramp jump says.
func same_bank(to: Vector3) -> bool:
	var from := global_position
	if Landscape.river_distance(from.x, from.z) < Landscape.RIVER_HALF + 1.0:
		var ramp := get_tree().get_first_node_in_group("ramp_jump") as RampJump
		if ramp == null or ramp.global_position.distance_to(from) > 45.0:
			return Landscape.river_distance(to.x, to.z) < Landscape.RIVER_HALF or from.distance_to(to) < 30.0      # on some other bridge
		from = ramp.global_transform * Vector3(0, 0, -ramp.gap_len - 10.0 if ramp.jumped else RampJump.RAMP_LEN + 6.0)
	var n := maxi(1, ceili(from.distance_to(to) / 2.0))
	for k in n + 1:
		var p := from.lerp(to, float(k) / n)
		if Landscape.river_distance(p.x, p.z) < 4.0:
			return false
	return true


## The nearest free place on a road, on this side of the river, along the road the way the van points. None: identity.
func _road_spot() -> Transform3D:
	if Landscape.network == null:
		return Transform3D()
	var here := global_position
	var near := []
	for r in Landscape.network.roads:
		for i in range(2, r.point_count() - 2):
			var p := r.point(i)
			var d := here.distance_to(p)
			if d > 7.0 and d < 200.0 and Landscape.river_distance(p.x, p.z) > Landscape.RIVER_HALF + 12.0:
				near.append([d, r, i])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.4, 1.6, 7.4)
	q.shape = box
	q.collision_mask = 1 | 2 | 8 | 64 | LevelBuilder.VAN_BLOCK
	q.exclude = [get_rid()]
	for e: Array in near.slice(0, 200):
		var r: Route = e[1]
		var f := r.forward(e[2])
		f = f if f.dot(-global_basis.z) >= 0.0 else -f
		var xf := Transform3D(Basis.looking_at(f, Vector3.UP), r.point(e[2]) + Vector3.UP * 0.9)
		q.transform = xf.translated(Vector3.UP * 0.7)
		if same_bank(xf.origin) and get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			return xf
	return Transform3D()


## Put the van back on its wheels where it lies, facing the way it was.
## There is no other way out of a roll, so this must always be available.
func recover() -> void:
	# hung up on something: set down on top of it again it would hang again, so back where it last stood on its wheels,
	# or onto the nearest road
	if global_transform.basis.y.y >= 0.5:
		var to := _safe_xf if _has_safe and global_position.distance_to(_safe_xf.origin) < 30.0 and same_bank(_safe_xf.origin) else _road_spot()
		if to != Transform3D():
			_hung_t = 0.0
			freeze = false
			_parked_t = 0.0
			linear_velocity = Vector3.ZERO
			angular_velocity = Vector3.ZERO
			global_transform = to.translated(Vector3.UP * 0.15)
			set_parking_brake(true)
			snap_visuals()
			return
	_hung_t = 0.0
	var fwd := -global_transform.basis.z
	fwd.y = 0.0
	if fwd.length() < 0.1:
		fwd = global_transform.basis.y
		fwd.y = 0.0
	fwd = fwd.normalized()
	freeze = false
	_parked_t = 0.0
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_transform = Transform3D(Basis.looking_at(fwd, Vector3.UP), global_position + Vector3.UP * 1.6)
	snap_visuals()


## After the van is moved by hand (a teleport, righting it): draw it and every
## part of it where it is now. Resetting only the body left the wheels drawn
## back where the van had been (a van with no tyres) until it moved again.
func snap_visuals() -> void:
	# a parked van is frozen and asleep, and then its wheels are never moved:
	# after a teleport they stayed where the van had been. Wake it and keep it
	# unfrozen a moment so the wheels settle here.
	freeze = false
	sleeping = false
	_parked_t = 0.0
	_teleport_hold = 1.0
	_wheel_drop.fill(NAN)
	_roll_from = Vector3.INF
	reset_physics_interpolation()
	for n in find_children("*", "Node3D", true, false):
		(n as Node3D).reset_physics_interpolation()


# --- mirrors and the nav screen ---------------------------------------------------

## Two door mirrors and a rear-view mirror. Each is a small camera looking back,
## drawn into a texture on the mirror glass (flipped, like a real mirror). They
## only render while someone sits in the van.
func _build_mirrors() -> void:
	var dark := ToonMat.make(Color(0.16, 0.16, 0.18), 0.01)
	var eye := Vector3(-0.62, 1.98, -1.80)            # the driver's eye, body space
	for side in [-1.0, 1.0]:
		var pos := Vector3(side * 1.36, 1.92, -2.72)
		_body_root.add_child(Build.box(Vector3(0.16, 0.05, 0.05), dark, Vector3(side * 1.24, 1.80, -2.74), Vector3.ZERO, "MirrorArm"))
		var face := Basis.looking_at(-(eye - pos).normalized(), Vector3.UP)   # +Z at the driver
		_body_root.add_child(Build.box(Vector3(0.25, 0.19, 0.03), dark, pos - face.z * 0.03, face.get_euler() * (180.0 / PI), "MirrorBack"))
		_add_mirror(pos, face, Vector2(0.23, 0.17), Vector2i(256, 190),
			Vector3(side * 1.40, 1.95, -2.55), side * 9.0, 32.0, "Mirror%s" % ("L" if side < 0 else "R"))
	# rear-view: inside, top middle of the windscreen; its camera sits on the
	# back of the roof (the van has no rear window)
	var rpos := Vector3(0.0, 2.36, -2.62)
	var rface := Basis.looking_at(-(eye - rpos).normalized(), Vector3.UP)
	_body_root.add_child(Build.box(Vector3(0.38, 0.11, 0.04), dark, rpos - rface.z * 0.025, rface.get_euler() * (180.0 / PI), "RearMirrorBack"))
	_add_mirror(rpos, rface, Vector2(0.34, 0.09), Vector2i(420, 112), Vector3(0.0, 2.75, 3.05), 0.0, 22.0, "RearMirror")


func _add_mirror(pos: Vector3, face: Basis, size: Vector2, px: Vector2i, cam_pos: Vector3, yaw_out: float, fov: float, nm: String) -> void:
	var sv := SubViewport.new()
	sv.name = nm + "View"
	sv.size = px
	sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	sv.positional_shadow_atlas_size = 0
	sv.mesh_lod_threshold = 4.0
	add_child(sv)
	var cam := Camera3D.new()
	cam.name = nm + "Cam"
	cam.fov = fov
	cam.cull_mask = 0xFFFFF & ~CarBubble.IN_EYES
	cam.near = 0.3
	cam.far = 120.0              # plenty behind a van, and far cheaper to draw
	sv.add_child(cam)
	# looking back (+Z in the van's frame), turned a little outward
	cam.set_meta("local", Transform3D(Basis(Vector3.UP, PI + deg_to_rad(yaw_out)) * Basis(Vector3.RIGHT, deg_to_rad(-4.0)), cam_pos + Vector3(0, BODY_Y, 0)))
	var q := QuadMesh.new()
	q.size = size
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = sv.get_texture()
	mat.uv1_scale = Vector3(-1, 1, 1)                  # a mirror shows it flipped
	mat.uv1_offset = Vector3(1, 0, 0)
	var glass := MeshInstance3D.new()
	glass.name = nm
	glass.mesh = q
	glass.material_override = mat
	glass.transform = Transform3D(face, pos)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body_root.add_child(glass)
	_mirrors.append(sv)


## Mirrors follow the rendered frame, not the physics tick.
func _process(_delta: float) -> void:
	_update_mirrors()


## Each mirror is a whole extra view of the world, with a fixed cost however
## little it shows. They take turns: one mirror is redrawn every second frame
## (one every frame was tried on 2026-12-23: 2.7 ms more a frame on a busy PC
## and hardly steadier). What a palm-sized glass can't show is left out
## (_mirror_look).
func _update_mirrors() -> void:
	var occupied := driver != null or passenger != null
	if not occupied or _mirrors.is_empty():
		for sv in _mirrors:
			sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	_mirror_frame += 1
	if _mirror_frame % 2 == 1:
		return
	_mirror_turn = (_mirror_turn + 1) % _mirrors.size()
	var sv := _mirrors[_mirror_turn]
	var cam := sv.get_child(0) as Camera3D
	cam.global_transform = get_global_transform_interpolated() * (cam.get_meta("local") as Transform3D)
	cam.environment = _mirror_look()
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE


## The world's own light, sky and fog, without the corner shading and glow
## (each a few full passes per view). Follows the weather and the hour.
func _mirror_look() -> Environment:
	var env := get_world_3d().environment
	if env == null:
		return null
	if _mirror_env == null:
		_mirror_env = env.duplicate() as Environment
		_mirror_env.ssao_enabled = false
		_mirror_env.glow_enabled = false
	for k in MIRROR_FOLLOWS:
		_mirror_env.set(k, env.get(k))
	return _mirror_env


func swing_nav() -> void:
	nav_aside = not nav_aside
	Sfx.play3d("creak", global_transform * Vector3(0.3, 1.0, -2.4), -10.0)


func _update_nav_screen(delta: float) -> void:
	if _nav == null:
		return
	_nav_t = move_toward(_nav_t, 1.0 if nav_aside else 0.0, delta * 3.0)
	var k := smoothstep(0.0, 1.0, _nav_t)
	_nav.position = (NAV_MIDDLE[0] as Vector3).lerp(NAV_ASIDE[0], k)
	_nav.rotation_degrees = (NAV_MIDDLE[1] as Vector3).lerp(NAV_ASIDE[1], k)
	# aside: draw the display only for eyes other than the driver's - when
	# there are two screens. In the solo view one person plays (or tests)
	# both, so hiding it from the only view would just hide it.
	var layer := 1
	var boot = get_tree().current_scene
	var solo: bool = boot != null and boot.get("layout") == Boot.Layout.SOLO
	if nav_aside and driver != null and not solo:
		layer = 1 << (1 + driver.index)
	for n in _nav.get_children():
		if n is Label3D and (n as Label3D).layers != layer:
			(n as Label3D).layers = layer


# --- systems -------------------------------------------------------------------

## World position of the dashboard phone charger socket (used for charging distance check).
func phone_charger_anchor() -> Vector3:
	return _body_root.global_transform * Vector3(0.0, 1.56, -2.36)


## Enable cab-side charger reach areas only when at least one player needs a charge (< 35%).
func _update_phone_charger() -> void:
	if _charger_areas.is_empty():
		return
	var need := false
	var active_charging := false
	var full := 0.0
	for n in get_tree().get_nodes_in_group("player"):
		var pl := n as PlayerRig
		if pl != null:
			if pl.phone_battery < 0.35 and not pl.phone_charging:
				need = true
			if pl.phone_charging:
				active_charging = true
				full = maxf(full, 1.0 - pl.phone_charge_left / PlayerRig.PHONE_CHARGE_S)
	var want_layer := 4 if need else 0
	for a in _charger_areas:
		if a.collision_layer != want_layer:
			a.collision_layer = want_layer
	if _charger_led != null:
		var pulse := active_charging and fmod(Time.get_ticks_msec() / 1000.0, 0.8) < 0.4
		var col := Color(0.86, 0.08, 0.10) if pulse else (Color(0.93, 0.93, 0.94) if battery > 0.02 else Color(0.25, 0.25, 0.28))
		var mat := _charger_led.material_override as StandardMaterial3D
		if mat == null or mat.albedo_color != col:
			_charger_led.material_override = ToonMat.flat(col)
	for k in _charger_lamps.size():
		var on := active_charging and full * 5.0 >= float(k)
		if on != bool(_charger_lamps[k].get_meta("on", false)):
			_charger_lamps[k].set_meta("on", on)
			_charger_lamps[k].material_override = ToonMat.flat(Color(0.86, 0.08, 0.10) if on else Color(0.12, 0.12, 0.13))


func set_parking_brake(on: bool) -> void:
	if on == parking_brake:
		return
	parking_brake = on
	Sfx.play3d("creak" if on else "latch", global_transform * Vector3(0, 1.0, -1.6), -8.0)


## Where the glug plays from (the fuel filler or the radiator), for 0.2 s more.
func _glug_at(local: Vector3) -> void:
	_pour_t = 0.2
	if _glug:
		_glug.position = local


## Someone on foot in the van's path gets knocked flying, harder the faster
## the van is going. Checked a little ahead of the hull: a player is a
## kinematic body, so if the van actually touched them it would stop dead.
func _check_pedestrians(speed: float) -> void:
	if speed < KNOCK_SPEED:
		return
	var inv := global_transform.affine_inverse()
	var reach := 0.45 + speed * get_physics_process_delta_time() * 2.0
	for node in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("naresh"):
		var p := node as CharacterBody3D
		if p == null or float(p.get("knocked_t")) > 0.0 or (p is PlayerRig and (p as PlayerRig).seat != null) \
				or (p is Naresh and (p as Naresh).state in [Naresh.State.SEATED, Naresh.State.TAKEN]):
			continue
		var local := inv * (p.global_position + Vector3.UP * 0.9)
		local.y -= BODY_Y + 1.70
		if absf(local.x) > 1.12 + 0.34 + reach or absf(local.z) > 2.9 + 0.34 + reach or absf(local.y) > 1.9:
			continue
		var rel := linear_velocity - p.velocity
		var away := p.global_position - global_position
		away.y = 0.0
		if rel.dot(away.normalized()) < KNOCK_SPEED:
			continue
		var push := rel * 1.15
		push.y = 0.0
		push += Vector3.UP * (2.5 + rel.length() * 0.35)
		p.call("knock", push, self)


func toggle_engine() -> void:
	Sfx.play3d("click", global_position, -6.0)
	if engine_on:
		engine_on = false
		return
	var no := _start_troubles()
	# R5, the push start (F6): rolling fast enough, let the clutch out
	var bumped := battery < 0.05 and -global_transform.basis.z.dot(linear_velocity) > BUMP_START
	if bumped:
		no.pop_front()
	if not no.is_empty():
		# the first in full, the others short: every one of them has to be put right, in any order
		var why := String(no[0][0])
		if no.size() > 1:
			why += " Also: %s." % ", ".join(no.slice(1).map(func(t: Array) -> String: return t[1]))
		_fail_start(why)
		return
	if bumped:
		battery = maxf(battery, 0.06)
		for pl in get_tree().get_nodes_in_group("player"):
			if (pl as Node3D).global_position.distance_to(global_position) < 20.0:
				pl.say("A jolt, a cough, and it catches: bump-started, rolling. Keep it running a while to charge the battery.", 6.0)
	engine_on = true
	temp = maxf(temp, TEMP_AMBIENT + 1.0)


## Everything that keeps the engine from starting: [the whole sentence, a few words].
func _start_troubles() -> Array:
	var out := []
	if battery < 0.05:
		out.append(["Click... click. The battery is flat. Lights off, it recovers enough for one start in a minute. Or handbrake off and one of you pushes: rolling over 10 km/h it would bump-start.", "the battery is flat"])
	if fuel <= 0.0:
		out.append(["The engine turns over but won't catch - no fuel." + _leak_word(), "no fuel"])
	if boiled_dry:
		out.append(["The starter turns, the engine won't catch: the radiator is boiled dry. It needs coolant, or water.", "the radiator is boiled dry"])
	if heat_lockout:
		out.append(["Too hot to start - %d C. Needs to cool below %d.%s" % [int(temp), int(RESTART_BELOW), " Coolant in the radiator cools it quickly." if coolant < COOLANT_RUN else ""],
			"too hot, %d C" % int(temp)])
	if attack != null and attack.tarped:
		out.append(["It's under the tarp. Get out and pull it off first (hold E / X at a back corner).", "the tarp is over it"])
	return out


## Why nothing goes into the radiator from what is in the hands now; "" = it does, or it is no jug.
func _radiator_refuses(item) -> String:
	if item.kind == "tape" and coolant_leak and not (attack != null and attack.tarped):
		return "The hose has split along its whole length, tape won't hold it. It needs coolant."
	if item.kind != "coolant":
		return ""
	if attack != null and attack.tarped:
		return "The net is over the bonnet. Pull it off first."
	if item.litres <= 0.05:
		return "The %s is empty" % ("jug" if Plant.on("ww_jug_word") else item.item_name)
	if hissing():
		return "Too hot, it would blow steam: switch the engine off first" if engine_on else "Still hissing, it would blow steam: wait %s" % ("until the hissing stops" if boiled_dry else "a few seconds")
	if _radiator_room() <= 0.001:
		return "The radiator is full"
	return ""


func _filler_refuses(item) -> String:
	if item.kind != "fuel_can":
		return ""
	if item.litres <= 0.05:
		return "This can is empty"
	return "Tank is full" if fuel >= FUEL_CAPACITY - 0.1 else ""


func _leaking(i: int) -> bool:
	var d := get_node_or_null("VanDamage")
	return d != null and bool(d.call("leaking", i))


func _leak_word() -> String:
	return " The fuel pipe on the left side is leaking: it needs tape." if _leaking(1) else ""


func hissing() -> bool:
	return cap_pressure > 0.0


func _radiator_word() -> String:
	return "%d C, coolant %d%%%s" % [int(temp), int(coolant * 100.0), ", leaking down at the bumper: needs tape" if _leaking(0) else ""]


## Litres that go in now. Through a split hose it runs right through until the sealant has grabbed.
func _radiator_room() -> float:
	return INF if coolant_leak else maxf(0.0, (1.0 - coolant) * COOLANT_L)


## Foot down and the van doesn't answer: the driver thinks why (neutral and a stall: Gearbox).
func _tell_driver(delta: float, throttle_in: float, speed: float) -> void:
	if driver == null or throttle_in < 0.5 or driver.thought_t > 0.0 or start_fail_t > 0.0:
		_why_t = minf(_why_t, 0.0) + (delta if _why_t < 0.0 else 0.0)
		return
	var why := ""
	var k := ""
	if not engine_on:
		var no := _start_troubles()
		why = "The engine is off." if no.is_empty() else "It won't start: %s." % no[0][1]
		k = driver.dev.glyph("ignition") if no.is_empty() and driver.dev != null else ""
	elif tyre_flat and not wheel_off and tyre.hub == "flat" and speed < 6.0:
		why = "The front %s tyre is flat." % ("left" if flat_index() == 0 else "right")
	elif heat_power() < 0.95:
		why = "Too hot to pull." + (" The radiator is only %d%% full." % int(coolant * 100.0) if coolant < COOLANT_ENOUGH else "")
	_why_t = _why_t + delta if why != "" or _why_t < 0.0 else 0.0
	if _why_t > 0.8 and why != "":
		_why_t = -8.0
		driver.think(why, 3.0, k)


## S2 (#6): the radiator cap opened while it still hisses. A WHOOSH of steam
## in your face (a white screen, a yelp), some coolant lost, and the noise
## carries: a Problem that had given up comes back.
func _blow_cap(p) -> void:
	if GameClock.ms() / 1000.0 - _cap_t < 3.0:
		return
	_cap_t = GameClock.ms() / 1000.0
	cap_blows += 1
	coolant = maxf(0.05, coolant - CAP_LOSS)
	cap_pressure = 0.0             # it is out; a running engine makes it again at once
	var at: Vector3 = global_transform * Vector3(0, 1.5, -3.7)
	Sfx.play3d("hit_metal_heavy", at, 2.0)
	Sfx.play3d("gasp", (p as Node3D).global_position + Vector3.UP * 1.5, 4.0)
	Hearing.emit(at, 60.0, "yelp")
	if _steam != null:
		_steam.restart()
	var huds = get_tree().current_scene.get("huds")
	if huds != null and (p as PlayerRig).index < (huds as Array).size():
		(huds[(p as PlayerRig).index] as PlayerHUD).steam_flash(1.4)
	(p as PlayerRig).say("WHOOSH! Boiling steam blasts out of the radiator. You jump back with a yelp. " + ("(Wait until the hissing stops.)" if Plant.on("ww_hiss_text") or (attack != null and attack.interested()) else "(Engine off first, and let it cool down a few seconds.)" if engine_on else "(The pressure is out now. Fill it and it will cool down.)"), 5.0)


## E at the radiator with empty hands: the cap. Hot, it blows (S2).
func _open_cap(p) -> void:
	if attack != null and attack.tarped:
		return
	if hissing():
		_blow_cap(p)
	else:
		(p as PlayerRig).say("The cap comes off. The radiator is %d%% full: pour in coolant, or water." % int(coolant * 100.0), 4.0)


# --- #6 L5: marks that stay -----------------------------------------------------

## What Problems did to the van, for good (saved): long thin handprints on the
## glass and the bonnet, dents, scrapes down the back doors. By the end of the
## game the van shows how far you've come.
var marks: Array = []                ## {kind, p: [x, y, z] in the body's frame, s: seed, enc: encounter}
var _marks_root: Node3D


func add_mark(kind: String, local: Vector3, seed: int, enc: int) -> void:
	var m := {"kind": kind, "p": [local.x, local.y, local.z], "s": seed, "enc": enc}
	marks.append(m)
	_build_mark(m)


## The saved list back on the van (a load), or [] for a clean van.
func set_marks(list: Array) -> void:
	marks = []
	if _marks_root != null:
		for ch in _marks_root.get_children():
			ch.queue_free()
	for m in list:
		marks.append(m)
		_build_mark(m)


## An unfinished encounter's marks off again (quit mid-encounter: replayed).
func drop_marks(enc: int) -> void:
	set_marks(marks.filter(func(m): return int(m["enc"]) != enc))


func _build_mark(m: Dictionary) -> void:
	if _marks_root == null:
		_marks_root = Node3D.new()
		_marks_root.name = "Marks"
		_body_root.add_child(_marks_root)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(m["s"])
	var p: Array = m["p"]
	var root := Node3D.new()
	root.name = "Mark_" + String(m["kind"])
	root.position = Vector3(float(p[0]), float(p[1]), float(p[2]))
	_marks_root.add_child(root)
	var kind := String(m["kind"])
	# each mark is drawn in its own XY plane; local +Z is the surface's normal
	match kind:
		"hand_glass":
			root.rotation_degrees = Vector3(0, 90.0 * signf(float(p[0])), rng.randf_range(-25.0, 25.0))
			_hand(root, Color(0.93, 0.96, 1.0, 0.6), rng)
		"hand_bonnet":
			root.rotation_degrees = Vector3(-90, rng.randf_range(-40.0, 40.0), 0)
			_hand(root, Color(0.10, 0.11, 0.12, 0.55), rng)
		"dent":
			root.rotation_degrees = Vector3(-90, rng.randf_range(0.0, 180.0), 0)
			var dk := _mark_mat(Color(0.05, 0.05, 0.06, 0.45))
			root.add_child(Build.sphere(0.11, dk, Vector3(0, 0, 0.004), Vector3(1.4, 0.8, 0.02), "Dent"))
			root.add_child(Build.sphere(0.13, _mark_mat(Color(1, 1, 1, 0.18)), Vector3(0.02, 0.03, 0.002), Vector3(1.4, 0.8, 0.01), "DentRim"))
		"scrape":
			root.rotation_degrees = Vector3(0, 0, rng.randf_range(-35.0, -10.0))
			var bare := _mark_mat(Color(0.78, 0.79, 0.80, 0.85))
			for k in 4:
				root.add_child(Build.box(Vector3(rng.randf_range(0.35, 0.6), 0.012, 0.004), bare, Vector3(rng.randf_range(-0.04, 0.04), k * 0.035, 0.0), Vector3.ZERO, "Scrape"))


## A long thin hand: a narrow palm and four long fingers, slightly spread.
func _hand(root: Node3D, col: Color, rng: RandomNumberGenerator) -> void:
	var mat := _mark_mat(col)
	root.add_child(Build.sphere(0.06, mat, Vector3(0, 0, 0.003), Vector3(1.0, 1.35, 0.03), "Palm"))
	for k in 4:
		var fx := -0.045 + k * 0.03
		var len := 0.17 + (0.03 if k in [1, 2] else 0.0) + rng.randf_range(-0.01, 0.01)
		var f := Build.box(Vector3(0.016, len, 0.004), mat, Vector3(fx, 0.07 + len * 0.5, 0.003), Vector3(0, 0, (k - 1.5) * 4.0), "Finger")
		root.add_child(f)
	root.add_child(Build.box(Vector3(0.016, 0.11, 0.004), mat, Vector3(-0.075, 0.0, 0.003), Vector3(0, 0, 40.0), "Thumb"))


func _mark_mat(col: Color) -> StandardMaterial3D:
	var mt := StandardMaterial3D.new()
	mt.albedo_color = col
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mt


## S3: the mist of your breath on a side window ("driver" / "passenger"), 0..1.
func fog_window(role: String, amount: float) -> void:
	var m: MeshInstance3D = _window_fog.get(role)
	if m == null:
		var sx := -1.0 if role == "driver" else 1.0
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.92, 0.94, 0.96, 0.0)
		var tex := GradientTexture2D.new()
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		tex.gradient = g
		mat.albedo_texture = tex
		var q := QuadMesh.new()
		q.size = Vector2(0.6, 0.42)
		m = MeshInstance3D.new()
		m.name = "BreathFog_" + role
		m.mesh = q
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = Vector3(sx * 1.08, 1.86, -1.75)
		m.rotation_degrees = Vector3(0, -90.0 * sx, 0)
		_body_root.add_child(m)
		_window_fog[role] = m
	var mt := m.material_override as StandardMaterial3D
	mt.albedo_color.a = move_toward(mt.albedo_color.a, 0.75 * amount, 0.04)
	m.visible = mt.albedo_color.a > 0.01


## How misted a side window is now, 0..0.75 (tests read it).
func window_fog(role: String) -> float:
	var m: MeshInstance3D = _window_fog.get(role)
	return (m.material_override as StandardMaterial3D).albedo_color.a if m != null else 0.0


func _fail_start(why: String) -> void:
	Sfx.play3d("latch", global_position, -4.0)
	start_fail = why
	start_fail_t = maxf(4.0, why.length() * 0.05)      # long enough to read


## 1.0 normally; fades toward 0.4 as the engine runs past HOT_DERATE.
func heat_power() -> float:
	return lerpf(1.0, 0.4, clampf((temp - HOT_DERATE) / (TEMP_MAX - HOT_DERATE), 0.0, 1.0))


## The top hose splits: steam, and the temperature starts climbing hard.
func spring_leak() -> void:
	coolant_leak = true
	coolant = minf(coolant, 0.7)      # the bang is a good part of it going at once
	Sfx.play3d("hit_metal_heavy", global_transform * Vector3(0, 0.6, -3.5), 2.0)


func fix_leak() -> void:
	coolant_leak = false
	heat_lockout = heat_lockout and temp >= RESTART_BELOW


func set_headlights(on: bool) -> void:
	headlights_on = on
	_update_lights()
