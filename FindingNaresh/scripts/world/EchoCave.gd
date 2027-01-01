class_name EchoCave
extends Node3D

## The cave behind P2's house (design/FUN.md no. 6). Two things to play with, both reach the friend on the road:
## - Naresh's old mountain horn lies in it. Blow it and the mountain carries the sound: it comes out of a hole in the rocks
##   beside the road, a good second later and much louder, snow shoots out, whoever drives past brakes and says so.
##   It goes the other way too: honk the van beside the hole and the cave booms.
## - Torch off, and the light that comes in through one little hole throws the road upside down on the back wall, as in any
##   dark room with a hole in it. The van creeps along the ceiling.
## Origin: on the ground in the cave's mouth, +Z out of it. Needs a level pad of 9 m round (0, 0, -6).

const LONG := 11.0
const WIDE := 3.4                 ## half
const HIGH := 3.1
const HOLE := Vector2(-300, 1641.5)        ## beside the third leg, on the hill's side
const LATE := 1.1                 ## s the sound needs through the mountain
const REACH := 55.0               ## m round the hole in which drivers get a fright
const REST := 3.0
const NEAR_HOLE := 26.0           ## m: a van honking here is heard in the cave

var hole: Node3D
var blown := 0                    ## how often (saved by nobody: it is a toy)
var _t := 0.0
var _b                            ## LevelBuilder
var _bell: Node3D
var _pot: Node3D
var _pot_v := 0.0
var _pot_state := 0               ## 0 hangs, 1 falls, 2 lies
var _hit: PlayerRig
var _wall: MeshInstance3D
var _mat: StandardMaterial3D
var _eye: SubViewport
var _cam: Camera3D
var _seen := 0.0
var _at := Vector3.ZERO
var _slow := {}
var _told := {}
var _honked := 0.0
var _puff: Array[CPUParticles3D] = []
static var _wav: AudioStreamWAV


static func build(b, at: Transform3D) -> EchoCave:
	var c := EchoCave.new()
	c.name = "EchoCave"
	c._b = b
	c.transform = at
	b.world.add_child(c)
	c._rocks()
	c._horn()
	c._pinhole()
	c._make_hole()
	return c


# --- what stands there ---------------------------------------------------------------

func _rocks() -> void:
	var rock := ToonMat.make(Color(0.30, 0.30, 0.33), 0.02)
	var dark := ToonMat.make(Color(0.13, 0.13, 0.15), 0.0)
	var snow := ToonMat.make(Color(0.93, 0.94, 0.97), 0.01)
	var n := Node3D.new()
	n.name = "Rock"
	add_child(n)
	n.add_child(Build.solid_box(Vector3(WIDE * 2.0, 0.3, LONG), dark, Vector3(0, -0.13, -LONG * 0.5), Vector3.ZERO, "Floor"))
	n.add_child(Build.solid_box(Vector3(WIDE * 2.0 + 2.4, HIGH + 1.0, 1.2), dark, Vector3(0, HIGH * 0.5, -LONG - 0.6), Vector3.ZERO, "Back"))
	n.add_child(Build.solid_box(Vector3(WIDE * 2.0 + 2.4, 1.2, LONG + 0.6), dark, Vector3(0, HIGH + 0.6, -LONG * 0.5 - 0.3), Vector3.ZERO, "Roof"))
	for s: float in [-1.0, 1.0]:
		n.add_child(Build.solid_box(Vector3(1.2, HIGH + 1.0, LONG), dark, Vector3(s * (WIDE + 0.6), HIGH * 0.5, -LONG * 0.5), Vector3.ZERO, "Side"))
		# the mouth is narrow and bent, so it is dark inside
		n.add_child(Build.solid_box(Vector3(WIDE - 0.3, HIGH, 1.0), dark, Vector3(s * (WIDE * 0.5 + 0.75), HIGH * 0.5, -0.5), Vector3(0, 8.0 * s, 0), "Lip"))
	n.add_child(Build.solid_box(Vector3(3.6, HIGH, 0.7), dark, Vector3(-0.4, HIGH * 0.5, -3.1), Vector3(0, 6, 0), "Screen"))
	Build.join(n)
	# boulders and snow over it
	var hull := Node3D.new()
	hull.name = "Boulders"
	add_child(hull)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for k in 46:
		var a := rng.randf_range(0.0, TAU)
		var r := rng.randf_range(1.1, 2.3)
		# outside the walls by its own size: nothing of it shows inside
		var at := Vector3(cos(a) * 9.0, rng.randf_range(0.0, 2.4), sin(a) * 12.0)
		at.x = clampf(at.x, -WIDE - 0.35 - r, WIDE + 0.35 + r)
		at.z = clampf(at.z, -LONG * 0.5 - 0.5 - r * 1.2, LONG * 0.5 - 0.7 + r * 1.2) - LONG * 0.5
		if at.z > -1.0 and absf(at.x) < 1.6 + r:
			at = Vector3(at.x, HIGH + 1.2 + r * 0.3, -0.9)            # never in the doorway
		hull.add_child(Build.sphere(r, rock, at, Vector3(1.0, rng.randf_range(0.7, 1.1), rng.randf_range(0.8, 1.2)), "Boulder"))
	for k in 12:
		hull.add_child(Build.sphere(rng.randf_range(2.0, 3.2), snow, Vector3(rng.randf_range(-WIDE, WIDE), HIGH + 2.0, rng.randf_range(-LONG, -1.2)), Vector3(1.1, 0.45, 1.1), "Snow"))
	Build.join(hull)


func _horn() -> void:
	var wood := ToonMat.make(Color(0.24, 0.24, 0.26), 0.01)
	var red := ToonMat.make(Color(0.78, 0.07, 0.08), 0.01)
	_bell = Node3D.new()
	_bell.name = "Horn"
	_bell.position = Vector3(2.3, 0, -6.4)
	add_child(_bell)
	# two forks hold it, its mouth goes into a crack in the rock
	for z: float in [0.9, -1.1]:
		_bell.add_child(Build.solid_box(Vector3(0.08, 1.0, 0.08), wood, Vector3(0, 0.5, z), Vector3.ZERO, "Fork"))
	_bell.add_child(Build.cyl(0.055, 2.8, wood, Vector3(0, 1.08, 0.2), Vector3(90, 0, 0), 12, "Tube"))
	_bell.add_child(Build.cone(0.34, 0.9, red, Vector3(0, 1.08, -1.55), Vector3(90, 0, 0), 16, "Bell"))
	_bell.add_child(Build.sphere(0.07, red, Vector3(0, 1.08, 1.62), Vector3.ONE, "Mouthpiece"))
	_bell.add_child(Build.interact_area(Vector3(0.9, 1.1, 1.6), Vector3(0, 1.05, 1.3), "Blow the horn", blow, "HornUse"))
	# Naresh's tin pot hangs over whoever blows
	_pot = Build.cyl(0.17, 0.2, ToonMat.make(Color(0.62, 0.63, 0.66), 0.01), Vector3(2.3, HIGH - 0.25, -4.1), Vector3.ZERO, 14, "TinPot")
	add_child(_pot)


func _pinhole() -> void:
	_eye = SubViewport.new()
	_eye.name = "Pinhole"
	_eye.size = Vector2i(768, 432)
	_eye.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_eye.msaa_3d = Viewport.MSAA_DISABLED
	_eye.positional_shadow_atlas_size = 0
	add_child(_eye)
	_cam = Camera3D.new()
	_cam.fov = 42.0
	_cam.far = 1500.0
	_eye.add_child(_cam)
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_texture = _eye.get_texture()
	_mat.uv1_scale = Vector3(-1, -1, 1)          # upside down and the wrong way round, as light through a hole falls
	_mat.uv1_offset = Vector3(1, 1, 0)
	_mat.albedo_color = Color(0.85, 0.87, 0.9, 0.0)
	var quad := QuadMesh.new()
	quad.size = Vector2(5.3, 2.98)
	_wall = Build.node(quad, _mat, Transform3D(Basis.IDENTITY, Vector3(-0.5, 1.55, -LONG + 0.03)), "Picture")
	_wall.visible = false
	add_child(_wall)


## The hole beside the road: a heap of rocks with a black throat.
func _make_hole() -> void:
	hole = Node3D.new()
	hole.name = "HornHole"
	_b.world.add_child(hole)
	hole.position = Vector3(HOLE.x, Landscape.ground(HOLE.x, HOLE.y), HOLE.y)      # its throat looks at the road, +Z
	var rock := ToonMat.make(Color(0.30, 0.30, 0.33), 0.02)
	var black := ToonMat.make(Color(0.03, 0.03, 0.04), 0.0)
	var n := Node3D.new()
	hole.add_child(n)
	for e: Array in [[-1.15, 0.5, 0.1, 0.9], [1.1, 0.45, 0.0, 0.85], [0.0, 1.75, -0.3, 1.0], [-0.7, 1.3, -0.5, 0.95], [0.75, 1.25, -0.5, 0.9], [0.0, 0.6, -1.4, 1.5]]:
		n.add_child(Build.sphere(e[3], rock, Vector3(e[0], e[1], e[2]), Vector3(1.0, 0.85, 1.0), "Rock"))
	n.add_child(Build.solid_box(Vector3(2.8, 2.0, 1.6), rock, Vector3(0, 0.6, -0.7), Vector3.ZERO, "Core"))
	n.add_child(Build.sphere(0.55, black, Vector3(0, 0.75, 0.12), Vector3(1.0, 0.95, 0.35), "Throat"))
	Build.join(n)
	for place: Node3D in [hole, self]:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 0.75
		p.amount = 70
		p.lifetime = 1.3
		p.position = Vector3(0, 0.8, 0.4) if place == hole else Vector3(2.2, HIGH - 0.1, -4.6)
		p.direction = Vector3(0, 0.25, 1) if place == hole else Vector3.DOWN
		p.spread = 22.0 if place == hole else 60.0
		p.initial_velocity_min = 5.0 if place == hole else 0.5
		p.initial_velocity_max = 13.0 if place == hole else 1.5
		p.gravity = Vector3(0, -5, 0)
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.6
		var m := SphereMesh.new()
		m.radius = 0.09
		m.height = 0.18
		m.radial_segments = 6
		m.rings = 3
		m.material = ToonMat.make(Color(0.95, 0.96, 1.0), 0.0)
		p.mesh = m
		place.add_child(p)
		_puff.append(p)


# --- what happens --------------------------------------------------------------------

func blow(p: PlayerRig) -> void:
	if _t > 0.0:
		return
	_t = REST
	blown += 1
	_sound(_bell.global_position + Vector3.UP, -4.0, 1.0, 30.0)
	_puff[1].restart()                # the snow on the ledges comes down on your neck
	if _pot_state == 0:
		_pot_state = 1
		_hit = p
	get_tree().create_timer(LATE, false).timeout.connect(_come_out)


## Out by the road: twice as loud and half a tone lower.
func _come_out() -> void:
	_sound(hole.global_position + Vector3.UP, 9.0, 0.94, 160.0)
	_puff[0].restart()
	for c: TrafficCar in get_tree().get_nodes_in_group("traffic_car"):
		if not c.active or not c.visible or c._pos.distance_to(hole.global_position) > REACH:
			continue
		_slow[c] = [2.6, 1.5]
		if c.mind in [TrafficCar.Mind.ARROGANT, TrafficCar.Mind.AGGRESSIVE]:
			c.blare(1.6)
		else:
			c.honk()
		RoadTalk.happened(c, "mountain_horn")


func _physics_process(delta: float) -> void:
	_t = maxf(0.0, _t - delta)
	_honked = maxf(0.0, _honked - delta)
	for c in _slow.keys():
		if not is_instance_valid(c):
			_slow.erase(c)
			continue
		var s: Array = _slow[c]
		s[0] = float(s[0]) - delta
		if float(s[0]) <= 0.0 or c.wreck != TrafficCar.Wreck.NONE:
			_slow.erase(c)
		elif c.speed > float(s[1]) and c._over != 2 and c._over != 3:
			c.speed = maxf(float(s[1]), c.speed - TrafficCar.HARD_BRAKE * delta)
	if _pot_state == 1:
		_fall(delta)
	# the van honks beside the hole: the cave answers
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van != null and _honked <= 0.0 and van.attack != null and van.attack.is_honking() and van.global_position.distance_to(hole.global_position) < NEAR_HOLE:
		_honked = 4.0
		get_tree().create_timer(LATE, false).timeout.connect(func() -> void:
			_sound(_bell.global_position + Vector3.UP, 3.0, 1.5, 45.0)
			_puff[1].restart())
	_picture(delta)


func _fall(delta: float) -> void:
	_pot_v += 9.8 * delta
	_pot.position.y -= _pot_v * delta
	_pot.rotation.x += 4.0 * delta
	if _hit != null and is_instance_valid(_hit):
		var head := to_local(_hit.head.global_position)
		if Vector2(head.x - _pot.position.x, head.z - _pot.position.z).length() < 0.55 and _pot.position.y < head.y + 0.25:
			Sfx.play3d("tick", _pot.global_position, 4.0, 0.0, 0.5)
			_hit.think("Ow. Naresh and his pots.", 2.5)
			_hit = null
			_pot.position += Vector3(0.45, 0, 0.1)
			_pot_v = 0.5
	if _pot.position.y < 0.13:
		_pot.position.y = 0.13
		_pot.rotation = Vector3(0, 0.4, PI * 0.5)
		_pot_state = 2
		Sfx.play3d("tick", _pot.global_position, 2.0, 0.0, 0.6)


## Somebody in here with every torch off, for a second or two: the eyes get used to the dark and there it is.
func _picture(delta: float) -> void:
	var inside := false
	var lit := false
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		var at := to_local(p.global_position)
		if absf(at.x) < WIDE and at.z < -0.5 and at.z > -LONG and at.y > -1.0 and at.y < HIGH:
			inside = true
			lit = lit or p.flashlight.visible
	var to := 0.95 if inside and not lit else 0.0
	_seen = move_toward(_seen, to, delta * (0.45 if to > _seen else 2.5))
	_mat.albedo_color.a = smoothstep(0.25, 0.95, _seen) * 0.95
	_wall.visible = _seen > 0.25
	_eye.render_target_update_mode = SubViewport.UPDATE_ALWAYS if _wall.visible else SubViewport.UPDATE_DISABLED
	if _wall.visible:
		_eye.world_3d = get_world_3d()
		var from := Vector3(Mountain.LOOKOUT.x, 0, Mountain.LOOKOUT.y + 4.0)
		from.y = Landscape.ground(from.x, from.z) + 2.5
		var at := Vector3(-330, 44, 1672)
		var van := get_tree().get_first_node_in_group("camper") as Node3D
		if van != null and Mountain.on_it(van.global_position.x, van.global_position.z) > 0.5 and van.global_position.z > from.z:
			_cam.fov = move_toward(_cam.fov, clampf(2400.0 / van.global_position.distance_to(from), 10.0, 24.0), 20.0 * delta)
			at = van.global_position         # the hole is where the van can be seen from: P1 creeps along the ceiling
		_cam.look_at_from_position(from, _at.lerp(at, 0.05) if _at != Vector3.ZERO else at)
		_at = _at.lerp(at, 0.05) if _at != Vector3.ZERO else at


func _sound(at: Vector3, db: float, pitch: float, far: float) -> void:
	if Sfx.muted:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = _tone()
	p.volume_db = db
	p.pitch_scale = pitch
	p.unit_size = 14.0
	p.max_distance = far * 4.0
	add_child(p)
	p.global_position = at
	p.play()
	p.finished.connect(p.queue_free)


## A long wooden horn: a low note that leans up into place, its overtones coming in as it swells.
static func _tone() -> AudioStreamWAV:
	if _wav != null:
		return _wav
	const RATE := 22050
	const S := 2.6
	var n := int(RATE * S)
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		var f := 92.0 * (1.0 - 0.06 * exp(-t * 9.0)) * (1.0 + 0.004 * sin(TAU * 4.6 * t))
		ph += TAU * f / RATE
		var full := smoothstep(0.0, 0.5, t)
		var v := sin(ph) * 0.5
		for h in range(2, 9):
			v += sin(ph * h) * 0.55 / h * lerpf(0.25, 1.0, full) * (1.0 if h < 5 else full)
		v *= smoothstep(0.0, 0.09, t) * (1.0 - smoothstep(S - 0.7, S, t))
		data.encode_s16(i * 2, int(clampf(v * 0.62, -0.97, 0.97) * 32000.0))
	_wav = AudioStreamWAV.new()
	_wav.format = AudioStreamWAV.FORMAT_16_BITS
	_wav.mix_rate = RATE
	_wav.data = data
	return _wav
