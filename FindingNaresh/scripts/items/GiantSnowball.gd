class_name GiantSnowball
extends AnimatableBody3D

## The world's longest snowball (design/FUN.md, 3): pushed off the brow it rolls down by the slope's own pull, grows with
## the way it has gone over snow, hops over the road and bursts on whatever is hard: the van, a car, a tree, a wall; or it
## stands still and slumps. Who stands in its way rides along inside and comes out where it bursts.
## Hands: E takes hold, walking pushes, X lets go; it is let go by itself when it runs away. What it does to those it hits
## is in world/SnowballBrow.gd (one in the world, it keeps the heaps and the tracks as well).
## It rolls on the ground by its own sums (no RigidBody): it never falls through and ten of them cost next to nothing.

const FOOTBALL := 0.12
const LUMP := 0.30                   ## the ready ones on the brow
const MOST := 1.45                   ## m radius
const GROWS := 0.0046                ## m radius a metre rolled ...
const GROWS_SMALL := 0.05            ## ... and while still as small as a football
const TOP := 17.0                    ## m/s
const AIR := 0.0036
const LOOSE_S := 2.6                 ## s one person shoves until a frozen lump gives; two are quicker
const PUSH := 1.5                    ## m/s one person walks it
const SWALLOWS := 0.55               ## m radius from which it takes people along; smaller, it knocks them over
const GROUND := 1                    ## layer: land, slabs, walls, trees, cars

var r := LUMP
var vel := Vector3.ZERO
var stuck := 0.0                     ## 1 frozen to the snow .. 0 loose
var gone := 0.0                      ## m rolled
var free_m := 0.0                    ## m rolled with nobody's hands on it
var still_t := 0.0
var air_t := 0.0
var hops := 0
var fastest := 0.0
var burst := false
var inside: Array[PlayerRig] = []
var hands: Array[PlayerRig] = []
var last_by: PlayerRig = null        ## who pushed it last
var on_snow := true
var _look: Node3D
var _shape: SphereShape3D
var _probe := SphereShape3D.new()
var _wall_query := PhysicsShapeQueryParameters3D.new()
var _floor_query := PhysicsRayQueryParameters3D.new()
var _slope_at := Vector3.INF
var _normal := Vector3.UP
var _rumble: NoiseLoop
var _spare := {}                     ## who it has just touched: PlayerRig -> s
var _ride_t := 0.0
var _creak := 0.0
var _axis := Vector3.RIGHT
var _rock := 0.0


static var _mesh: ArrayMesh


func _init() -> void:
	name = "GiantSnowball"
	add_to_group("giant_snowball")
	collision_layer = Carryable.LAYER
	collision_mask = 0
	sync_to_physics = false
	_wall_query.shape = _probe
	_wall_query.collision_mask = GROUND
	_floor_query.collision_mask = GROUND
	_shape = SphereShape3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = _shape
	add_child(cs)
	_look = Node3D.new()
	_look.name = "Look"
	add_child(_look)
	var white := MeshInstance3D.new()
	white.mesh = _ball()
	_look.add_child(white)
	set_meta("prompt", "Push it")
	set_meta("prompt_fn", func(p: PlayerRig) -> String:
		return "" if p in hands or vel.length() > 3.0 else ("Help push" if not hands.is_empty() else "Push it"))
	set_meta("callback", take)


## A lumpy unit ball with grey patches and bits of grass in it: one sees it turn. Made once.
static func _ball() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var out := ArrayMesh.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 20
	s.rings = 10
	for part in 3:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		if part == 0:
			st.append_from(s, 0, Transform3D(Basis.from_scale(Vector3.ONE * 0.95), Vector3.ZERO))
		for k in [16, 9, 12][part]:
			var d := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
			var size: float = [rng.randf_range(0.30, 0.50), rng.randf_range(0.20, 0.34), rng.randf_range(0.03, 0.05)][part]
			var flat := Basis(Quaternion(Vector3.UP, d)) * Basis.from_scale(Vector3(size, [0.20, 0.10, 0.16][part], size))
			st.append_from(s, 0, Transform3D(flat, d * [0.84, 0.94, 0.96][part]))
		st.commit(out)
		out.surface_set_material(part, ToonMat.make([Color(0.93, 0.95, 0.98), Color(0.70, 0.72, 0.77), Color(0.22, 0.22, 0.20)][part], 0.0))
	_mesh = out
	return out


func _ready() -> void:
	_resize()
	_rumble = NoiseLoop.new()
	_rumble.kind = NoiseLoop.Kind.RAIN
	_rumble.volume_db = 0.0
	_rumble.target = 0.0
	add_child(_rumble)


func _resize() -> void:
	_shape.radius = r
	_look.scale = Vector3.ONE * r


func put(at: Vector3, radius: float, frozen := 0.0) -> void:
	_slope_at = Vector3.INF
	r = radius
	stuck = frozen
	vel = Vector3.ZERO
	_resize()
	global_position = Vector3(at.x, _floor(at + Vector3.UP * 1.0) + r * 0.93, at.z)
	_look.rotation = Vector3(randf() * TAU, randf() * TAU, 0)
	reset_physics_interpolation()


# --- hands on it (PlayerRig.towing, as the sledge) ------------------------------------

func take(p: PlayerRig) -> void:
	if burst or p.towing != null or p.held != null or p.seat != null or p.bench != null or p in hands:
		return
	hands.append(p)
	p.towing = self
	add_collision_exception_with(p)
	p.add_collision_exception_with(self)
	Sfx.play3d("hit_soft", global_position, -10.0, 0.1, 1.2)


func let_go(p: PlayerRig) -> void:
	hands.erase(p)
	if p.towing == self:
		p.towing = null
	remove_collision_exception_with(p)
	p.remove_collision_exception_with(self)
	_spare[p] = 1.2


func tow_speed(p: PlayerRig, v: float) -> float:
	var d := p.global_position - global_position
	# hands on it: never into it
	if p.movement_input().y > 0.2 and Vector2(d.x, d.z).length() < maxf(0.45, r) + 0.45:
		return 0.0 if stuck > 0.0 else minf(v, Vector2(vel.x, vel.z).length() * 0.9)
	return minf(v, 0.5 if stuck > 0.0 else maxf(PUSH * (1.0 + 0.4 * (hands.size() - 1)), vel.length() + 0.4))


func tow_controls(p: PlayerRig) -> void:
	var text := "[%s]  Push     [%s]  Let go" % [p.dev.glyph("fwd"), p.dev.glyph("drop")]
	if text != p.prompt_text:
		p.prompt_text = text
		p.prompt_changed.emit(text)
	p.current_target = null
	var d := p.global_position - global_position
	d.y = 0.0
	if p.knocked_t > 0.0 or p.seat != null or p.bench != null or p.dev.just_pressed("drop"):
		let_go(p)
	elif d.length() > r + 1.5:
		var ran := vel.length() > 1.8
		let_go(p)
		if ran:
			p.think(["Uh oh.", "There it goes...", "Oh no. Oh no no no.", "And it's off!", "Was that a good idea?"].pick_random(), 2.5)


## What the hands on it do this tick: m/s2 along the ground.
func _pushed(delta: float) -> Vector3:
	var sum := Vector3.ZERO
	for p: PlayerRig in hands:
		var mv := p.movement_input()
		if mv.y < 0.2:
			continue
		var f := Basis(Vector3.UP, p.yaw) * Vector3.FORWARD
		var to := global_position - p.global_position
		to.y = 0.0
		if to.normalized().dot(f) < 0.2:
			continue
		last_by = p
		sum += f * mv.y
	if sum == Vector3.ZERO:
		stuck = minf(1.0, stuck + delta * 0.3) if stuck > 0.0 else 0.0
		return sum
	if stuck > 0.0:
		stuck -= delta * sum.length() / LOOSE_S
		_rock += delta * 9.0
		_creak -= delta
		if _creak <= 0.0:
			_creak = 0.55
			Sfx.play3d("creak", global_position, -12.0, 0.2, 1.5)
		_look.position = sum.normalized() * sin(_rock) * 0.05 * (1.2 - stuck)
		if stuck <= 0.0:
			stuck = 0.0
			_look.position = Vector3.ZERO
			Sfx.play3d("hit_soft", global_position, 0.0, 0.1, 0.7)
			SnowballBrow.puff(global_position - Vector3.UP * r * 0.7, 0.7)
		return Vector3.ZERO
	# a walk's speed, and less with a big one unless there are two
	var most := PUSH * clampf(0.9 / r, 0.35, 1.0) * (1.5 if hands.size() > 1 else 1.0)
	var v := Vector3(vel.x, 0, vel.z)
	return sum.normalized() * clampf((most - v.dot(sum.normalized())) * 6.0, 0.0, 9.0)


# --- rolling --------------------------------------------------------------------------

func _floor(at: Vector3) -> float:
	var g := Landscape.ground(at.x, at.z)
	_floor_query.from = at + Vector3.UP * r * 0.4
	_floor_query.to = Vector3(at.x, g - 0.3, at.z)
	var hit := get_world_3d().direct_space_state.intersect_ray(_floor_query)
	return maxf(g, hit["position"].y) if not hit.is_empty() and not hit["collider"] is TrafficCar else g


static var spent := 0                ## us all of them took so far (tests)

func _physics_process(delta: float) -> void:
	if burst:
		return
	var t0 := Time.get_ticks_usec()
	_roll(delta)
	spent += Time.get_ticks_usec() - t0


func _roll(delta: float) -> void:
	for p: PlayerRig in _spare.keys():
		_spare[p] -= delta
		if _spare[p] <= 0.0:
			_spare.erase(p)
	var push := _pushed(delta)
	if stuck > 0.0 or (push == Vector3.ZERO and vel == Vector3.ZERO and still_t > 1.0):
		still_t += delta
		_rest_ends()
		return
	var at := global_position
	# Sample the slope every quarter metre on the 5 m terrain grid. Floor contact still runs every tick.
	if at.distance_squared_to(_slope_at) >= 0.0625:
		_slope_at = at
		var e := maxf(0.5, r)
		_normal = Vector3(Landscape.ground(at.x - e, at.z) - Landscape.ground(at.x + e, at.z), 2.0 * e,
			Landscape.ground(at.x, at.z - e) - Landscape.ground(at.x, at.z + e)).normalized()
	var n := _normal
	var v := vel
	if air_t <= 0.0:
		var flat := Vector3(v.x, 0, v.z)
		var fall := Vector3(n.x, 0, n.z) * n.y * 9.8 * 0.714
		flat += (fall + push) * delta
		var slow := lerpf(0.075, 0.035, clampf(r, 0.0, 1.0)) * 9.8 + AIR * flat.length_squared()
		flat = flat.move_toward(Vector3.ZERO, slow * delta)
		v = flat.limit_length(TOP) + Vector3.UP * v.y
	v.y -= 9.8 * delta
	var to := at + v * delta
	var low := _floor(to) + r * lerpf(1.0, 0.94, float(air_t <= 0.0))
	if to.y <= low + (0.03 if air_t <= 0.0 else 0.0):
		if air_t > 0.0:
			var hard := maxf(0.0, (low - at.y) / delta - v.y)
			if air_t > 0.15:
				hops += 1
				SnowballBrow.puff(Vector3(to.x, low - r * 0.8, to.z), clampf(hard * 0.25, 0.4, 2.0))
				Sfx.play3d("hit_soft", to, clampf(hard - 6.0, -8.0, 5.0), 0.15, 0.6)
			v.y = hard * 0.28 if hard > 2.0 else 0.0
			air_t = 0.0
		else:
			# follows the ground; over an edge it leaves it with the climb it had
			v.y = clampf((low - at.y) / delta, -14.0, 6.0)
		to.y = maxf(low, to.y)
	else:
		air_t += delta
	var hit := _hard(to, v)
	if not hit.is_empty() and v.length() < 2.4:
		vel = Vector3.ZERO                # leant against it, nothing more
		still_t += delta
		_rest_ends()
		return
	vel = v
	global_position = to
	var step := Vector2(v.x, v.z).length() * delta
	fastest = maxf(fastest, v.length())
	gone += step
	free_m += step if hands.is_empty() else 0.0
	on_snow = air_t <= 0.0 and Landscape.road_distance(to.x, to.z) > Landscape.ROAD_HALF + 0.5
	if on_snow and r < MOST:
		r = minf(MOST, r + step * lerpf(GROWS_SMALL, GROWS, clampf((r - 0.08) / 0.2, 0.0, 1.0)))
		_resize()
	if step > 0.0005:
		_axis = Vector3(v.z, 0, -v.x).normalized()
		_look.rotate(_axis, step / r)
	_rumble.target = clampf(v.length() / 11.0, 0.0, 1.0) * clampf(r, 0.3, 1.0) * (1.0 if air_t <= 0.0 else 0.3)
	var brow := SnowballBrow.now
	if brow != null:
		brow.track(self, Vector3(to.x, low - r * 0.94, to.z) if on_snow else Vector3.INF, n)
	_carry(delta)
	if not hit.is_empty():
		_burst(hit["what"], hit["at"])
		return
	_people()
	if step / delta < 0.35 and push == Vector3.ZERO:
		still_t += delta
		if still_t > 0.5 and n.y > 0.995:
			vel = Vector3.ZERO
		_rest_ends()
	else:
		still_t = 0.0


## It always ends: run down and standing it slumps; only nudged and forgotten it does so later; the ready ones wait.
func _rest_ends() -> void:
	if stuck <= 0.0 and hands.is_empty() and still_t > (2.0 if free_m > 12.0 or not inside.is_empty() else 60.0):
		_burst(null, global_position)


## What hard thing is there: {what, at}. The van and cars by their own boxes, the rest by the physics.
func _hard(to: Vector3, v: Vector3) -> Dictionary:
	var van := get_tree().get_first_node_in_group("camper") as Camper
	if van != null and van.global_position.distance_squared_to(to) < 64.0:
		var l: Vector3 = van._body_root.to_local(to)
		var near := l.clamp(Vector3(-1.12, 0.35, -3.95), Vector3(1.12, 2.84, 2.95))
		if near.distance_to(l) < r:
			return {"what": van, "at": van._body_root.to_global(near)}
	for c in TrafficCar._all:
		if not c.active or not c.visible or c._pos.distance_squared_to(to) > 64.0:
			continue
		var l := c.global_transform.affine_inverse() * to
		var near := l.clamp(Vector3(-c.half_width, 0.1, -c.body_half), Vector3(c.half_width, 3.0 if c.body_half > 2.6 else 1.5, c.body_half))
		if near.distance_to(l) < r:
			return {"what": c, "at": c.global_transform * near}
	# trees and walls: the upper part of the ball, so that a step or a stone is rolled over
	var q := _wall_query
	_probe.radius = r * 0.72
	q.transform.origin = to + Vector3.UP * r * 0.28 + v.normalized() * r * 0.1
	for h in get_world_3d().direct_space_state.intersect_shape(q, 6):
		var o := h["collider"] as Node
		if o == null or o.name == "Terrain" or o is TrafficCar or o is SnowBank:
			continue
		var what: Object = o
		var mid := to + v.normalized() * r
		if o.get_parent() != null and o.get_parent().name == "TreeColliders":
			var b := o as CollisionObject3D
			var who := b.shape_find_owner(h["shape"])
			if b.shape_owner_get_shape(who, 0) is CylinderShape3D:
				mid = b.global_transform * b.shape_owner_get_transform(who).origin
				return {"what": "tree", "at": mid}
		return {"what": what, "at": mid}
	return {}


# --- people ---------------------------------------------------------------------------

func _people() -> void:
	if vel.length() < 2.5:
		return
	for p: Node3D in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("naresh"):
		if _spare.has(p) or p in inside or p.global_position.distance_to(global_position) > r + 1.6:
			continue
		var l := p.global_position - global_position
		var near := Vector3(l.x, clampf(0.0, l.y, l.y + 1.6), l.z)
		if near.length() > r + 0.3 or float(p.get("knocked_t")) > 0.0:
			continue
		var q := p as PlayerRig
		if q != null and (q.seat != null or q.inside != null or q.bench != null or q.ladder != null or q.crane != null or q.taken_hold > 0.0):
			continue
		if q == null or r < SWALLOWS:
			p.call("knock", vel * 0.5 + Vector3.UP * 2.5)
			if q != null:
				_spare[q] = 2.0
			continue
		swallow(q)


func swallow(p: PlayerRig) -> void:
	if p.towing != null:
		p.towing.let_go(p)
	p.leave_box(false)
	p.drop_held()
	p.set_map_open(false)
	p.set_phone_open(false)
	inside.append(p)
	p.bench = self
	p.set_seat_body(true, Transform3D(Basis(Vector3.UP, atan2(-vel.x, -vel.z)), global_position))
	p._set_seated_pose(false)
	Sfx.play3d("splat", global_position, 2.0, 0.1, 0.7)
	Sfx.play3d("gasp", global_position, 2.0)
	SnowballBrow.puff(global_position, 1.0)
	print("[giant] P%d is in it, %.1f m across, %.1f m/s" % [p.index + 1, r * 2.0, vel.length()])
	_carry(0.0)


## PlayerRig asks it each tick in place of everything else the hands could do.
func ride_controls(p: PlayerRig) -> void:
	if p.prompt_text != "":
		p.prompt_text = ""
		p.prompt_changed.emit("")
	p.current_target = null


## Those inside: the others see head and feet come round in turn; they themselves see sky, snow, sky, snow.
func _carry(delta: float) -> void:
	if inside.is_empty():
		return
	_ride_t += delta * clampf(vel.length() / r, 1.5, 4.2)      # slower than it turns: one is to laugh, not to be sick
	var go := Vector3(vel.x, 0, vel.z).normalized()
	for i in inside.size():
		var p := inside[i]
		var a := _ride_t + PI * i
		var up := cos(a)
		p.yaw = atan2(-go.x, -go.z) if go != Vector3.ZERO else p.yaw
		p.pitch = -0.25 - 0.55 * sin(a)
		p.cam_roll = 0.28 * sin(a * 0.5)
		p.whiteout = smoothstep(0.1, -0.5, up) * 0.96
		var eye := global_position + Vector3.UP * r * (0.35 + 0.85 * maxf(up, -0.2)) + go * r * 0.3
		p.global_position = eye - Vector3.UP * p.eye_height
		# along a chord just under the skin: 1.7 m of him, the ends stick out
		var turn := _look.global_basis.orthonormalized()
		var out := turn * (Vector3.UP if i == 0 else Vector3.DOWN)
		var along := turn * Vector3.FORWARD
		var deep := sqrt(maxf(0.0, r * r - 0.20))
		p._mesh_root.global_transform = Transform3D(Basis(along.cross(out), along, along.cross(out).cross(along)), global_position + out * deep - along * 0.82)


func stand(p: PlayerRig) -> void:
	_out(p, global_position - Vector3(vel.x, 0, vel.z).normalized() * 0.4, Vector3.ZERO)


func _out(p: PlayerRig, at: Vector3, throw: Vector3) -> void:
	inside.erase(p)
	p.bench = null
	p.whiteout = 0.0
	p._mesh_root.transform = Transform3D.IDENTITY
	var yaw := p.yaw
	p.set_seat_body(false, Transform3D(Basis(Vector3.UP, yaw), _room(p, at)))
	_spare[p] = 3.0
	if throw != Vector3.ZERO:
		p.knock(throw)
		p.knocked_t = 1.3


## A free place for somebody near `at`, back along the way it came first.
func _room(p: PlayerRig, at: Vector3) -> Vector3:
	var back := -Vector3(vel.x, 0, vel.z).normalized()
	if back == Vector3.ZERO:
		back = Vector3.BACK
	var s := CapsuleShape3D.new()
	s.radius = 0.36
	s.height = 1.7
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = s
	q.collision_mask = 1 | 8 | 64
	q.exclude = [p.get_rid()]
	for m: float in [0.0, 0.8, 1.6, 2.4, 3.4]:
		for turn: float in [0.0, 0.8, -0.8, 1.6, -1.6]:
			var w := at + back.rotated(Vector3.UP, turn) * m
			w.y = _floor(w + Vector3.UP * 1.0) + 0.15
			q.transform.origin = w + Vector3.UP * 1.15
			if get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				return w
	var g := at + back * 3.0
	return Vector3(g.x, Landscape.ground(g.x, g.z) + 0.3, g.z)


# --- the end --------------------------------------------------------------------------

func _burst(what: Variant, at: Vector3) -> void:
	burst = true
	var go := Vector3(vel.x, 0, vel.z)
	for p: PlayerRig in hands.duplicate():
		let_go(p)
	var k := 0
	for p: PlayerRig in inside.duplicate():
		_out(p, global_position - go.normalized() * 0.5, -go.normalized().rotated(Vector3.UP, 0.8 * k - 0.4) * 1.6 + Vector3.UP * 3.0)
		k += 1
	if SnowballBrow.now != null:
		SnowballBrow.now.burst(self, what, at, go)
	queue_free()


func _exit_tree() -> void:
	for p: PlayerRig in hands.duplicate():
		if is_instance_valid(p):
			let_go(p)
	for p: PlayerRig in inside.duplicate():
		if is_instance_valid(p):
			p.bench = null
			p.whiteout = 0.0
