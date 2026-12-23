class_name FuelDrum
extends FuelCan

## A 40 L fuel drum (E6, under the upturned boat): heavy, a two-person carry
## back to the van, pours into the tank like a can, AND can be rolled / bowled
## across the beach and promenade with G / RB (Puzzle #11 permanent fun move).

const DRUM_L := 40.0
const ROLL_RADIUS := 0.30
const ROLL_INIT_SPEED := 6.2
const ROLL_DRAG := 1.05
const BOWL_MIN_SPEED := 1.8
const BOWL_HIT_R := 0.95
const BOWL_HIT_CD := 1.2

var rolling := false
var roll_dir := Vector3.ZERO
var roll_speed := 0.0
var roll_bowler: PlayerRig = null
var bowl_hits := 0
var last_bowl_target := ""

var _vis: Node3D = null
var _roll_angle := 0.0
var _roll_sound_dist := 0.0
var _hit_cd := {}
var _sight: Array[MeshInstance3D] = []   ## the petrol in the three windows down its side
var _hose: Array[MeshInstance3D] = []    ## from the hand pump on its lid
var _nozzle: MeshInstance3D = null

const PUMP_TOP := Vector3(-0.17, 0.545, 0)     ## in the drum's own picture, its middle at 0
const HOSE_REST := Vector3(-0.335, 0.20, 0.0)  ## the hose's end, hooked over the rim
const SIGHT_H := 0.36


static func create_drum(fill := DRUM_L) -> FuelDrum:
	var d := FuelDrum.new()
	d.litres = fill
	return d


func _ready() -> void:
	super._ready()
	item_name = "fuel drum"
	two_handed = true
	_refresh_prompt()


func label() -> String:
	if litres <= 0.05:
		return "fuel drum (empty)"
	if litres >= DRUM_L - 0.05:
		return "fuel drum (full)"
	return "fuel drum (%d L)" % int(round(litres))


func _refresh_prompt() -> void:
	set_meta("prompt", "Pick up " + label() + " / [G/RB] Roll")
	set_meta("prompt_fn", func(p) -> String:
		if holders.is_empty():
			var roll_key := "RB" if (p != null and p.get("dev") != null and p.dev.kind == InputDevice.Kind.PAD) else "G"
			return "Pick up %s  ·  [%s] Roll barrel" % [label(), roll_key]
		if two_handed and holders.size() == 1 and not p in holders:
			return "Help carry " + label()
		return "")
	set_meta("blocked_fn", func() -> String: return "")
	set_meta("callback", func(p): p.pick_up(self))


func _build() -> void:
	for c in get_children():
		c.queue_free()
	var body := ToonMat.make(Color(0.52, 0.54, 0.57), 0.012)
	var red := ToonMat.make(Color(0.78, 0.09, 0.11), 0.0)
	var dark := ToonMat.make(Color(0.18, 0.18, 0.20), 0.01)
	_vis = Node3D.new()
	_vis.name = "DrumVisual"
	_vis.position = Vector3(0, 0.425, 0)
	add_child(_vis)
	_vis.add_child(Build.cyl(ROLL_RADIUS, 0.85, body, Vector3.ZERO, Vector3.ZERO, 14, "Drum"))
	for y_off in [-0.225, 0.225]:
		_vis.add_child(Build.cyl(0.31, 0.04, dark, Vector3(0, y_off, 0), Vector3.ZERO, 14, "Hoop"))
	# rolled rims standing over a sunk lid, a big bung and a small one across from it
	for y_off in [-0.415, 0.415]:
		_vis.add_child(Build.cyl(0.308, 0.03, dark, Vector3(0, y_off, 0), Vector3.ZERO, 18, "Rim"))
	_vis.add_child(Build.cyl(0.045, 0.03, red, Vector3(0.17, 0.44, 0), Vector3.ZERO, 12, "Bung"))
	_vis.add_child(Build.cyl(0.022, 0.024, dark, Vector3(-0.17, 0.437, 0), Vector3.ZERO, 10, "SmallBung"))
	# a hand pump screwed into the small bung, with a hose: that is how petrol leaves a drum this heavy
	_vis.add_child(Build.cyl(0.028, 0.12, dark, Vector3(-0.17, 0.485, 0), Vector3.ZERO, 12, "Pump"))
	_vis.add_child(Build.box(Vector3(0.016, 0.016, 0.16), dark, Vector3(-0.17, 0.535, 0.06), Vector3.ZERO, "PumpHandle"))
	_hose.clear()
	for i in 10:
		var rod := Build.cyl(0.012, 1.0, dark, Vector3.ZERO, Vector3.ZERO, 8, "Hose")
		_vis.add_child(rod)
		_hose.append(rod)
	_nozzle = Build.cyl(0.016, 0.12, ToonMat.make(Color(0.86, 0.87, 0.89), 0.0), Vector3.ZERO, Vector3.ZERO, 10, "Nozzle")
	_vis.add_child(_nozzle)
	_pose_hose()
	# three windows round its side show what is left
	_sight.clear()
	for i in 3:
		var turn := Node3D.new()
		turn.rotation.y = TAU * (i + 0.25) / 3.0
		_vis.add_child(turn)
		turn.add_child(Build.box(Vector3(0.07, SIGHT_H + 0.02, 0.01), dark, Vector3(0, 0, 0.299), Vector3.ZERO, "SightRim"))
		turn.add_child(Build.box(Vector3(0.05, SIGHT_H, 0.01), ToonMat.make(Color(0.86, 0.87, 0.89), 0.0), Vector3(0, 0, 0.302), Vector3.ZERO, "Sight"))
		var lv := Build.box(Vector3(0.04, SIGHT_H, 0.01), ToonMat.make(Color(0.10, 0.09, 0.10), 0.0), Vector3(0, 0, 0.305), Vector3.ZERO, "Level")
		turn.add_child(lv)
		_sight.append(lv)
	_stream.clear()
	_build_stream()
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = ROLL_RADIUS
	sh.height = 0.85
	cs.shape = sh
	cs.position = Vector3(0, 0.425, 0)
	add_child(cs)


func _update_mass() -> void:
	super._update_mass()
	var k := clampf(litres / DRUM_L, 0.0, 1.0)
	for m in _sight:
		m.visible = k > 0.003
		m.scale.y = maxf(0.003, k)
		m.position.y = SIGHT_H * (k - 1.0) * 0.5


## It is pumped out through the hose: nobody tips a drum in the air.
func _hold_basis(yaw: float) -> Basis:
	return Basis(Vector3.UP, yaw)


func _process(delta: float) -> void:
	var was := _cap_k
	_phase += delta * 2.0
	super._process(delta)
	if _cap_k > 0.0 or was > 0.0:
		_pose_hose()


## The nozzle just over the van's open neck.
func _lip() -> Vector3:
	return _van.filler_point() - _van.global_basis.x * 0.09 + Vector3.UP * 0.11


## From the pump: hooked over the rim, or reaching across to the van's filler.
func _pose_hose() -> void:
	var e := smoothstep(0.0, 1.0, _cap_k)
	var end := HOSE_REST
	var point := Vector3.DOWN
	if e > 0.0 and _van != null and is_instance_valid(_van):
		var inv := _vis.global_transform.affine_inverse()
		var to := (inv.basis * (_van.filler_point() - _lip())).normalized()
		end = HOSE_REST.lerp(inv * _lip() - to * 0.12, e)
		point = Vector3.DOWN.lerp(to, e).normalized()
	var top := (PUMP_TOP + end) * 0.5
	top.y = maxf(PUMP_TOP.y, end.y) + 0.10 + 0.08 * e
	if e <= 0.0:
		top.x = end.x
	var from := PUMP_TOP
	for i in _hose.size():
		var t := float(i + 1) / _hose.size()
		var to2 := PUMP_TOP.lerp(top, t).lerp(top.lerp(end, t), t)
		lay(_hose[i], from, to2)
		from = to2
	var side := point.cross(Vector3.FORWARD if absf(point.z) < 0.9 else Vector3.RIGHT).normalized()
	_nozzle.transform = Transform3D(Basis(side, point, side.cross(point)), end + point * 0.06)


func reset_upright() -> void:
	rolling = false
	roll_speed = 0.0
	roll_dir = Vector3.ZERO
	roll_bowler = null
	gravity_scale = 1.0
	_roll_angle = 0.0
	_roll_sound_dist = 0.0
	_hit_cd.clear()
	if _vis != null and is_instance_valid(_vis):
		_vis.position = Vector3(0, 0.425, 0)
		_vis.basis = Basis.IDENTITY


func grab(p) -> void:
	if rolling:
		_stop_rolling()
	reset_upright()
	super.grab(p)


## Permanent fun move (Puzzle #11 S1): shove/roll the heavy drum sideways across sand,
## ramps, promenade, and grass; bowls into partner, Naresh, or the van!
func bowl_push(p: PlayerRig) -> bool:
	if not holders.is_empty() or stowed_in != null or freeze:
		return false
	var dir := Vector3.ZERO
	if p != null and is_instance_valid(p):
		var fwd := -p.head.global_transform.basis.z
		dir = Vector3(fwd.x, 0.0, fwd.z)
		if dir.length_squared() < 0.01:
			dir = global_position - p.global_position
			dir.y = 0.0
	if dir.length_squared() < 0.01:
		dir = Vector3.FORWARD
	roll_dir = dir.normalized()
	rolling = true
	roll_speed = ROLL_INIT_SPEED
	roll_bowler = p
	_roll_sound_dist = 0.0
	freeze = false
	sleeping = false
	gravity_scale = 0.0
	global_rotation = Vector3.ZERO
	linear_velocity = roll_dir * roll_speed
	angular_velocity = Vector3.ZERO
	_update_roll_visual()
	Sfx.play3d("hit_metal_heavy", global_position + Vector3.UP * 0.4, 2.0)
	ButtFx.impact(global_position + Vector3.UP * 0.45, true, "ROLL!")
	Hearing.emit(global_position, Hearing.ITEM_LANDS, "barrel")
	return true


func _stop_rolling() -> void:
	rolling = false
	roll_speed = 0.0
	gravity_scale = 1.0
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO


func _update_roll_visual() -> void:
	if _vis == null or not is_instance_valid(_vis) or roll_dir.length_squared() < 0.01:
		return
	var axle := Vector3.UP.cross(roll_dir).normalized()
	if axle.length_squared() < 0.01:
		axle = Vector3.RIGHT
	var base := Basis(roll_dir, axle, Vector3.UP).orthonormalized()
	_vis.basis = base * Basis(Vector3.UP, _roll_angle)
	_vis.position = Vector3(0, ROLL_RADIUS, 0)


func _ground_y_at(wx: float, wz: float, ref_y: float) -> float:
	var space := get_world_3d().direct_space_state
	if space != null:
		var q := PhysicsRayQueryParameters3D.create(
			Vector3(wx, ref_y + 1.8, wz),
			Vector3(wx, ref_y - 3.5, wz),
			1,
			[get_rid()]
		)
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			return (hit["position"] as Vector3).y
	return Landscape.ground(wx, wz)


func _hit_van(van: Camper) -> void:
	if van == null or not is_instance_valid(van):
		return
	var key := van.get_instance_id()
	if float(_hit_cd.get(key, 0.0)) > 0.0:
		return
	_hit_cd[key] = BOWL_HIT_CD
	var axle := Vector3.UP.cross(roll_dir).normalized()
	van.apply_torque_impulse(axle * 650.0)
	van.thump(global_position + Vector3.UP * 0.4, roll_dir)
	ButtFx.impact(global_position + Vector3.UP * 0.5, true, "CLANG!")
	Sfx.play3d("hit_metal_heavy", global_position + Vector3.UP * 0.5, 4.0)
	bowl_hits += 1
	last_bowl_target = "van"


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	for k in _hit_cd.keys():
		var rem := float(_hit_cd[k]) - delta
		if rem <= 0.0:
			_hit_cd.erase(k)
		else:
			_hit_cd[k] = rem
	if not rolling:
		return
	if not holders.is_empty() or stowed_in != null or freeze:
		_stop_rolling()
		return
	var g_now := _ground_y_at(global_position.x, global_position.z, global_position.y)
	var probe := global_position + roll_dir * 0.65
	var g_next := _ground_y_at(probe.x, probe.z, global_position.y)
	var slope := clampf((g_next - g_now) / 0.65, -0.45, 0.45)
	roll_speed = clampf(roll_speed + (-ROLL_DRAG - slope * 2.2) * delta, 0.0, 9.8)
	if roll_speed <= 0.15:
		_stop_rolling()
		return
	var step := roll_speed * delta
	var space := get_world_3d().direct_space_state
	if space != null:
		var from := global_position + Vector3.UP * 0.50
		var to := from + roll_dir * (step + 0.38)
		var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 8, [get_rid()])
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			var col: Object = hit["collider"]
			if col is Camper:
				if roll_speed >= BOWL_MIN_SPEED and not Plant.on("b11_no_bowl_hit"):
					_hit_van(col as Camper)
				_stop_rolling()
				return
			var nrm: Vector3 = hit.get("normal", Vector3.UP)
			if nrm.y < 0.45:
				Sfx.play3d("hit_metal", hit["position"], -2.0)
				_stop_rolling()
				return
	var next_p := global_position + roll_dir * step
	var gy_c := _ground_y_at(next_p.x, next_p.z, global_position.y)
	var gy_f := _ground_y_at(next_p.x + roll_dir.x * ROLL_RADIUS, next_p.z + roll_dir.z * ROLL_RADIUS, gy_c)
	var target_y := maxf(gy_c, gy_f - 0.04) + 0.015
	var smooth_y := lerpf(global_position.y, target_y, clampf(22.0 * delta, 0.0, 1.0))
	global_position = Vector3(next_p.x, smooth_y, next_p.z)
	global_rotation = Vector3.ZERO
	linear_velocity = roll_dir * roll_speed
	angular_velocity = Vector3.ZERO
	_roll_angle += step / ROLL_RADIUS
	_update_roll_visual()
	_roll_sound_dist += step
	if _roll_sound_dist >= 1.35:
		_roll_sound_dist = 0.0
		Sfx.play3d("hit_metal", global_position + Vector3.UP * 0.3, -10.0, 0.12, 0.78)
	if roll_speed >= BOWL_MIN_SPEED and not Plant.on("b11_no_bowl_hit"):
		_check_bowl_hits()


func _check_bowl_hits() -> void:
	var tree := get_tree()
	if tree == null:
		return
	# 1. Other players (not the bowler)
	for n in tree.get_nodes_in_group("player"):
		var other := n as PlayerRig
		if other == null or not is_instance_valid(other) or other == roll_bowler:
			continue
		if other.seat != null or other.knocked_t > 0.0:
			continue
		var key := other.get_instance_id()
		if float(_hit_cd.get(key, 0.0)) > 0.0:
			continue
		var d2 := Vector2(other.global_position.x - global_position.x, other.global_position.z - global_position.z).length()
		if d2 <= BOWL_HIT_R and absf(other.global_position.y - global_position.y) <= 1.5:
			_hit_cd[key] = BOWL_HIT_CD
			other._shove = roll_dir * 5.2
			other.dazed_t = 0.85
			ButtFx.impact(other.global_position + Vector3.UP * 0.7, true, "BONG!")
			Sfx.play3d("hit_metal_heavy", global_position + Vector3.UP * 0.4, 3.0)
			other.say("Ow! Watch the rolling barrel!", 2.5)
			bowl_hits += 1
			last_bowl_target = "player"
	# 2. Naresh
	for n in tree.get_nodes_in_group("naresh"):
		var nz := n as Naresh
		if nz == null or not is_instance_valid(nz):
			continue
		if nz.sitting or nz.state in [Naresh.State.SEATED, Naresh.State.KNOCKED, Naresh.State.TAKEN]:
			continue
		var key := nz.get_instance_id()
		if float(_hit_cd.get(key, 0.0)) > 0.0:
			continue
		var d2 := Vector2(nz.global_position.x - global_position.x, nz.global_position.z - global_position.z).length()
		if d2 <= BOWL_HIT_R and absf(nz.global_position.y - global_position.y) <= 1.5:
			_hit_cd[key] = BOWL_HIT_CD
			nz.velocity += roll_dir * 4.5 + Vector3.UP * 2.0
			ButtFx.impact(nz.global_position + Vector3.UP * 0.7, true, "BONG!")
			Sfx.play3d("hit_metal_heavy", global_position + Vector3.UP * 0.4, 3.0)
			nz.say("Whoa! Watch my shins! My friend said duck!", true, 4.0)
			bowl_hits += 1
			last_bowl_target = "naresh"
	# 3. Camper (the van)
	for n in tree.get_nodes_in_group("camper"):
		var van := n as Camper
		if van == null or not is_instance_valid(van):
			continue
		var lv := van.global_transform.affine_inverse() * global_position
		if absf(lv.x) <= 1.85 and absf(lv.z) <= 3.75 and absf(lv.y) <= 2.2:
			_hit_van(van)
			_stop_rolling()
			return
