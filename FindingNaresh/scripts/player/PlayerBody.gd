class_name PlayerBody
extends RefCounted

## The players' own two figures (the user, 2026-12-24): the block people of `RoadPerson`, a step nicer.
## P1: white jacket, black brimmed hat with a red band. P2: black jacket, hair in a bun, pale backpack with a red
## pocket. Each part is one merged mesh, so a whole person is 9 (P2: 10) meshes. Poses only; no physics here.

const HIP := 0.66
const BONE := 0.33                      ## thigh, and shin with the shoe
const SHOULDER := Vector3(0.31, 1.10, 0)
const ARM := 0.31                       ## arm's middle under the shoulder (the rope and the jam's wave use it)
const HEAD := Vector3(0, 1.36, 0)
const HEAD_LOW := Vector3(0, 0.81, -0.08)   ## crouched: hat top 1.08 m, under the box's 1.12

var throwing := 0.0               ## 1 as a thing leaves the hand, 0 when the arm is down again
var root: Node3D
var speed := 0.0                        ## planar m/s the legs show
var swing := 0.0                        ## rad, the stride's size now
var _phase := 0.0
var _hold_l := 0.0
var _hold_r := 0.0
var glance := Vector2.ZERO              ## rad, left and up: the head turned to the partner
var _last := Vector3.INF
var _parts := {}                        ## Material -> SurfaceTool, for the mesh being made


func _init(into: Node3D, who: int) -> void:
	root = into
	var white := ToonMat.make(Color(0.90, 0.90, 0.91), 0.014)
	var black := ToonMat.make(Color(0.09, 0.09, 0.10), 0.014)
	var grey := ToonMat.make(Color(0.52, 0.53, 0.56), 0.014)
	var red := ToonMat.make(Color(0.78, 0.08, 0.08), 0.008)
	var skin := ToonMat.make(Color(0.86, 0.67, 0.52) if who == 0 else Color(0.62, 0.43, 0.31), 0.014)
	var ink := ToonMat.flat(Color(0.05, 0.05, 0.05))
	var eye := ToonMat.flat(Color(0.95, 0.95, 0.95))
	var coat: Material = white if who == 0 else black
	var trim: Material = black if who == 0 else grey
	var trousers: Material = black if who == 0 else grey

	# jacket: wider at the shoulders, zip, collar, belt
	_add(_cyl(0.255, 0.225, 0.50), coat, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(1, 1, 0.80))
	_add(_cyl(0.235, 0.235, 0.07), trim, Vector3(0, -0.255, 0), Vector3.ZERO, Vector3(1, 1, 0.80))
	_add(_cyl(0.13, 0.17, 0.08), trim, Vector3(0, 0.285, 0))
	_add(_cube(Vector3(0.022, 0.46, 0.02)), trim, Vector3(0, 0.02, -0.192))
	for s in [-1.0, 1.0]:
		_add(_cube(Vector3(0.11, 0.025, 0.02)), trim, Vector3(0.12 * s, -0.09, -0.165), Vector3(0, -0.45 * s, 0.25 * s))
	var torso := _done("Torso", root)

	_add(_ball(0.20), skin)
	for s in [-1.0, 1.0]:
		_add(_ball(0.045), eye, Vector3(0.075 * s, 0.025, -0.165))
		_add(_cube(Vector3(0.085, 0.02, 0.03)), ink, Vector3(0.078 * s, 0.09, -0.180), Vector3(0, 0, -0.12 * s))
		_add(_ball(0.045), skin, Vector3(0.198 * s, 0.0, 0.01))
	_add(_cube(Vector3(0.045, 0.065, 0.06)), skin, Vector3(0, -0.025, -0.205))
	_add(_cube(Vector3(0.075, 0.014, 0.02)), ink, Vector3(0, -0.095, -0.175))
	if who == 0:
		_add(_ball(0.205), ink, Vector3(0, 0.0, 0.03), Vector3.ZERO, Vector3(0.98, 0.85, 0.98))
		_add(_cyl(0.33, 0.33, 0.024), black, Vector3(0, 0.125, 0))
		_add(_cyl(0.165, 0.20, 0.13), black, Vector3(0, 0.195, 0))
		_add(_cyl(0.203, 0.206, 0.035), red, Vector3(0, 0.153, 0))
	else:
		_add(_ball(0.215), black, Vector3(0, 0.045, 0.045))
		_add(_cube(Vector3(0.26, 0.06, 0.08)), black, Vector3(0, 0.145, -0.125), Vector3(-0.5, 0, 0))
		_add(_ball(0.095), black, Vector3(0, 0.165, 0.17))
		_add(_cube(Vector3(0.30, 0.20, 0.09)), black, Vector3(0, -0.11, 0.15))
	var skull := _done("Head", root)
	for s in [-1.0, 1.0]:
		_add(_ball(0.025), ink, Vector3(0.075 * s, 0.025, -0.198))
	_done("Pupils", skull)

	for s in [-1.0, 1.0]:
		_add(_cube(Vector3(0.13, 0.52, 0.14)), coat, Vector3(0, 0.07, 0))
		_add(_cube(Vector3(0.14, 0.04, 0.15)), trim, Vector3(0, -0.20, 0))
		_add(_cube(Vector3(0.095, 0.12, 0.11)), skin, Vector3(0, -0.275, 0))
		_add(_cube(Vector3(0.035, 0.07, 0.04)), skin, Vector3(-0.055 * s, -0.255, -0.045))
		_done("ArmL" if s < 0.0 else "ArmR", root)
	for s in [-1.0, 1.0]:
		_add(_cube(Vector3(0.175, BONE + 0.05, 0.19)), trousers, Vector3(0, -BONE * 0.5, 0))
		var thigh := _done("LegL" if s < 0.0 else "LegR", root)
		_add(_cube(Vector3(0.155, BONE - 0.08, 0.17)), trousers, Vector3(0, -(BONE - 0.08) * 0.5, 0))
		_add(_cube(Vector3(0.165, 0.075, 0.27)), black if who == 1 else grey, Vector3(0, 0.0575 - BONE, -0.045))
		_add(_cube(Vector3(0.175, 0.022, 0.285)), white if who == 1 else ink, Vector3(0, 0.011 - BONE, -0.045))
		_done("Shin", thigh).position.y = -BONE
	if who == 1:
		_add(_cube(Vector3(0.34, 0.44, 0.17)), white, Vector3(0, 0.03, 0.27))
		_add(_cyl(0.075, 0.075, 0.38), grey, Vector3(0, 0.29, 0.27), Vector3(0, 0, PI * 0.5))
		_add(_cube(Vector3(0.22, 0.15, 0.05)), red, Vector3(0, -0.07, 0.37))
		for s in [-1.0, 1.0]:
			_add(_cube(Vector3(0.045, 0.42, 0.02)), white, Vector3(0.13 * s, 0.05, -0.188), Vector3(0, -0.4 * s, 0))
		_done("Pack", torso)
	stand(0.0, 0.0, false)


# --- poses -----------------------------------------------------------------------

## Speed (m/s) for the legs from the ground covered: a network copy has no velocity of its own.
func covered(at: Vector3, dt: float) -> float:
	var d := at - _last if _last.is_finite() else Vector3.ZERO
	_last = at
	var v := Vector2(d.x, d.z).length() / maxf(dt, 0.001)
	return lerpf(speed, v if v < 14.0 else 0.0, minf(1.0, 10.0 * dt))


## On foot. `low`: 0 standing .. 1 squatting. `hold`: 0 nothing, 1 in the right hand, 2 in both.
func walk(dt: float, v: float, low: float, pitch: float, hold: int, boxed: bool) -> void:
	speed = v if v > 0.15 else 0.0
	var want := clampf(speed / 4.3 * 0.55, 0.16, 0.80) * lerpf(1.0, 0.6, low) if speed > 0.0 else 0.0
	swing = move_toward(swing, want, dt * 4.0)
	if speed > 0.0:
		_phase = wrapf(_phase + speed * dt * 0.6 * PI / (4.0 * BONE * sin(maxf(want, 0.16))), 0.0, TAU)
	_hold_r = move_toward(_hold_r, 1.0 if hold > 0 else 0.0, dt * 6.0)
	_hold_l = move_toward(_hold_l, 1.0 if hold > 1 else 0.0, dt * 6.0)
	throwing = move_toward(throwing, 0.0, dt / 0.35)
	_look_round(dt, pitch, hold > 1 or boxed)
	stand(low, pitch, boxed)


## The head turns to the partner close by and in front, unless this player is looking at something of their own:
## up or down, at a thing they can use, a map.
func _look_round(dt: float, pitch: float, taken: bool) -> void:
	var want := Vector2.ZERO
	var me := root.get_parent() as PlayerRig
	if me != null and not taken and absf(pitch) < 0.45 and me.prompt_text == "":
		for n in root.get_tree().get_nodes_in_group("player"):
			var other := n as PlayerRig
			if other == null or other == me:
				continue
			var d := root.to_local(other.head.global_position) - _part("Head").position
			var flat := Vector2(d.x, d.z).length()
			var side := atan2(-d.x, -d.z)
			if flat > 0.3 and d.length() < 6.0 and absf(side) < 1.45:
				want = Vector2(clampf(side, -1.22, 1.22), clampf(atan2(d.y, flat), -0.52, 0.52))
				want.y -= clampf(pitch * 0.7, -0.75, 0.75)       # `stand` adds the player's own
	# the eyes go first, the head follows
	var ahead := (want - glance).clampf(-0.5, 0.5)
	(_part("Head/Pupils") as Node3D).position = Vector3(-ahead.x * 0.05, ahead.y * 0.04, 0)
	glance = glance.lerp(want, minf(1.0, 5.0 * dt))


func stand(low: float, pitch: float, boxed: bool) -> void:
	var hip := Vector3(0.115, lerpf(HIP, BONE, low), lerpf(0.0, 0.12, low))
	var thigh := [0.0, 0.0]
	var shin := [0.0, 0.0]
	var foot := INF
	for i in 2:
		var ph := _phase + PI * i
		thigh[i] = lerpf(0.0, PI * 0.5, low) + sin(ph) * swing
		# the knee bends while that leg comes forward
		shin[i] = sin(ph) * swing - maxf(0.0, cos(ph)) * swing * 1.3
		foot = minf(foot, hip.y - BONE * cos(thigh[i]) - BONE * cos(shin[i]))
	hip.y -= foot      # the lower foot stays on the ground
	for i in 2:
		_leg(i, Vector3(hip.x * (i * 2 - 1), hip.y, hip.z), thigh[i], shin[i], 1.0)
	_part("Torso").transform = Transform3D(Basis.from_euler(Vector3(-0.22 * low - 0.10 * swing, 0, 0)).scaled_local(Vector3(1, lerpf(1.0, 0.66, low), 1)),
		Vector3(0, lerpf(0.90, 0.49, low) - foot, lerpf(0.0, 0.02, low)))
	var h := _part("Head")
	h.transform = Transform3D(Basis.from_euler(Vector3(0.0 if boxed else clampf(pitch * 0.7, -0.75, 0.75) + glance.y, glance.x, 0)), HEAD.lerp(HEAD_LOW, low))
	var joint := SHOULDER.lerp(Vector3(0.29, 0.62, -0.05), low)
	for i in 2:
		var hold := _hold_r if i == 1 else _hold_l
		var a := lerpf(lerpf(0.0, 0.65, low) - sin(_phase + PI * i) * swing * 0.85, 1.20 + clampf(pitch, -0.8, 0.8) * 0.6, hold)
		if i == 1 and throwing > 0.0:
			a = lerpf(a, 2.7 * throwing + 0.3, minf(1.0, throwing * 2.0))      # from over the shoulder down and through
		_arm(i, Vector3(joint.x * (i * 2 - 1), joint.y - foot, joint.z), a, 0.06 * (1.0 - hold), lerpf(1.0, 0.82, low))
	_pack(not boxed)


## In a seat: hips on the cushion (0.14 under the marker), knees over its edge, hands forward.
func sit() -> void:
	swing = 0.0
	speed = 0.0
	_hold_l = 0.0
	_hold_r = 0.0
	_last = Vector3.INF
	glance = Vector2.ZERO
	_part("Head/Pupils").position = Vector3.ZERO
	_part("Torso").transform = Transform3D(Basis().scaled(Vector3(0.85, 0.90, 0.85)), Vector3(0, 0.16, 0.04))
	look(0.0, 0.0)
	for i in 2:
		_leg(i, Vector3(0.11 * (i * 2 - 1), -0.05, 0.0), 1.5, 0.25, 0.88)
		_arm(i, Vector3(0.25 * (i * 2 - 1), 0.36, 0.02), 1.05, 0.0, 0.85)
	_pack(false)      # it lies behind the seat


## The seated head follows the eyes.
func look(pitch: float, yaw: float) -> void:
	_part("Head").transform = Transform3D(Basis.from_euler(Vector3(clampf(pitch * 0.7, -0.5, 0.5), clampf(yaw, -1.4, 1.4), 0)).scaled_local(Vector3.ONE * 0.78), Vector3(0, 0.58, 0.02))


func meshes() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for m in root.find_children("*", "MeshInstance3D", true, false):
		out.append(m as MeshInstance3D)
	return out


func _part(nm: String) -> Node3D:
	return root.get_node(nm) as Node3D


func _pack(shown: bool) -> void:
	var p := root.get_node_or_null("Torso/Pack") as Node3D
	if p != null:
		p.visible = shown


## Angles from straight down, forward positive; the shin's is its own, not the knee's.
func _leg(i: int, hip: Vector3, thigh: float, shin: float, size: float) -> void:
	var l := _part("LegR" if i == 1 else "LegL")
	l.transform = Transform3D(Basis(Vector3.RIGHT, thigh).scaled_local(Vector3.ONE * size), hip)
	(l.get_node("Shin") as Node3D).rotation.x = shin - thigh


func _arm(i: int, joint: Vector3, fwd: float, out: float, size: float) -> void:
	var b := Basis.from_euler(Vector3(fwd, 0, out * (i * 2 - 1))).scaled_local(Vector3.ONE * size)
	_part("ArmR" if i == 1 else "ArmL").transform = Transform3D(b, joint + b * Vector3(0, -ARM, 0))


# --- building --------------------------------------------------------------------

func _add(mesh: Mesh, mat: Material, at := Vector3.ZERO, rot := Vector3.ZERO, size := Vector3.ONE) -> void:
	if not _parts.has(mat):
		_parts[mat] = SurfaceTool.new()
	(_parts[mat] as SurfaceTool).append_from(mesh, 0, Transform3D(Basis.from_euler(rot).scaled_local(size), at))


func _done(nm: String, into: Node3D) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	for mat: Material in _parts:
		(_parts[mat] as SurfaceTool).commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
	_parts = {}
	var mi := Build.node(mesh, null, Transform3D.IDENTITY, nm)
	into.add_child(mi)
	return mi


static func _cube(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


static func _ball(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 14
	m.rings = 7
	return m


static func _cyl(top: float, bottom: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = 14
	m.rings = 0
	return m
