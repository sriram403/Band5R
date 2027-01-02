class_name TowHook
extends Node3D

## The hook under the van's back doors, for the bathtub's rope (the user, 2027-01-02). A pull-only line: the tub is pulled,
## the van never feels it (a thing wedged to the van once threw it off at 117 m/s). Hook and rope end glow when they are
## close to each other. Nothing of it is saved: after a load the tub is simply loose.

const AT := Vector3(0, 0.56, 3.36)        ## the van's body frame, lower than the doors swing
const LENGTH := 3.4                       ## m from the hook to the tub's nose; also how close it has to be to hook it on
const GLOWS := 8.0
const SNAPS := 3.5                        ## m more than LENGTH: caught on something, or one of them is gone
const BEHIND := 4.5                       ## m from the van's middle to the tub's, it comes no closer

var van: Camper
var tub: Bathtub = null                   ## on the hook
var bumps := 0                            ## against the van's back (tests)
var _shine: StandardMaterial3D
var _ring: Node3D
var _t := 0.0
var _bump_cd := 0.0
var _seen := {}                           ## cars that have hooted at an empty tub on a rope


static func add(to: Camper) -> void:
	var h := TowHook.new()
	h.name = "TowHook"
	h.van = to
	h.position = AT
	to._body_root.add_child(h)


static func red() -> StandardMaterial3D:
	var m := ToonMat.make(Color(0.85, 0.05, 0.05), 0.0).duplicate() as StandardMaterial3D
	m.emission_enabled = true
	m.emission = Color(1.0, 0.05, 0.03)
	m.emission_energy_multiplier = 0.0
	return m


func _ready() -> void:
	add_to_group("tow_hook")
	var black := ToonMat.make(Color(0.08, 0.08, 0.09), 0.006)
	_shine = red()
	add_child(Build.box(Vector3(0.10, 0.09, 0.52), black, Vector3(0, -0.05, -0.27), Vector3.ZERO, "Bar"))
	add_child(Build.cyl(0.035, 0.14, black, Vector3(0, 0.02, 0), Vector3.ZERO, 10, "Neck"))
	_ring = Build.sphere(0.07, _shine, Vector3(0, 0.11, 0), Vector3.ONE, "Ball")
	add_child(_ring)
	var a := Build.interact_area(Vector3(0.44, 0.40, 0.40), AT + Vector3(0, 0.04, 0.04), "", func(_p) -> void: use(), "TowHookArea")
	a.set_meta("prompt_fn", func(_p) -> String:
		if tub != null:
			return "Unhook the tub"
		return "Hook the tub on" if in_reach(near()) else "")
	van._body_root.add_child(a)


## The tub that is closest, if there is one.
func near() -> Bathtub:
	var best: Bathtub = null
	for t: Bathtub in get_tree().get_nodes_in_group("bathtub"):
		if not t.freeze and t.is_visible_in_tree() and (best == null or _gap(t) < _gap(best)):
			best = t
	return best


func _gap(t: Bathtub) -> float:
	return global_position.distance_to(t.to_global(Bathtub.EYE))


func in_reach(t: Bathtub) -> bool:
	return t != null and _gap(t) <= LENGTH


func use() -> void:
	if tub != null:
		let_go()
	elif in_reach(near()):
		hook_on(near())


func hook_on(t: Bathtub) -> void:
	tub = t
	t.hook = self
	for p: PlayerRig in [t.tower, t.pusher]:
		if p != null:
			t.let_go(p)
	t.add_collision_exception_with(van)
	Sfx.play3d("hit_metal", global_position, -6.0, 0.1, 1.3)
	print("[tow] the tub is on the hook")


func let_go(torn := false) -> void:
	if is_instance_valid(tub):
		tub.hook = null
		tub.by_hand = true
		tub.remove_collision_exception_with(van)
		Sfx.play3d("hit_metal" if torn else "creak", tub.global_position, -4.0)
		print("[tow] the tub is %s" % ("torn loose" if torn else "loose"))
	tub = null
	_seen.clear()


## Every tick after the tub's own sliding. Only the tub's speed is ever changed.
func pull_tub(_dt: float) -> void:
	if Plant.on("tow_no_pull"):
		return
	var eye := tub.to_global(Bathtub.EYE)
	var d := global_position - eye
	var far := d.length()
	if far > LENGTH + SNAPS:
		let_go(true)
		return
	var v := tub.linear_velocity
	if far > LENGTH:
		var u := d / far
		if tub.grounded:
			u = (u - tub.normal * u.dot(tub.normal)).normalized()
		var hook_v := van.linear_velocity + van.angular_velocity.cross(global_position - van.global_position)
		var short := hook_v.dot(u) + minf((far - LENGTH) * 5.0, 6.0) - v.dot(u)
		if short > 0.0:
			v += u * short
	# braking and backing up: it stops at the van's back instead of sliding in underneath
	var l := van.to_local(tub.global_position)
	var nose := van.global_basis.inverse() * tub.global_basis.z
	var out := Sledge.VAN + Vector2(absf(nose.x), absf(nose.z)) * 0.9 + Vector2.ONE * 0.2
	if l.z > 0.0 and absf(l.x) < 1.3:
		out.y = BEHIND
	var in_x := out.x - absf(l.x)
	var in_z := out.y - absf(l.z)
	if in_x > 0.0 and in_z > 0.0 and absf(l.y) < 2.2:
		var n := van.global_basis.x * signf(l.x) if in_x < in_z else van.global_basis.z * signf(l.z)
		n = Vector3(n.x, 0, n.z).normalized()
		var late := van.linear_velocity.dot(n) + minf(minf(in_x, in_z) * 5.0, 5.0) - v.dot(n)
		if late > 0.0:
			v += n * late
			tub._late.clear()
			if late > 1.5 and _bump_cd <= 0.0:
				_bump_cd = 1.0
				bumps += 1
				Sfx.play3d("bell", tub.global_position, -4.0, 0.1, 0.45)
	tub.linear_velocity = v.limit_length(SnowSlider.TOP)
	tub._was = tub.linear_velocity           # a pull on the rope is no crash


func _physics_process(dt: float) -> void:
	_t += dt
	_bump_cd -= dt
	if tub != null and not is_instance_valid(tub):
		tub = null
	var t := tub if tub != null else near()
	var shine := 0.0
	if t != null and tub == null and _gap(t) < GLOWS:
		shine = (3.0 if in_reach(t) else 1.2) * (0.75 + 0.45 * sin(_t * (9.0 if in_reach(t) else 5.0)))
	_shine.emission_energy_multiplier = shine
	_ring.scale = Vector3.ONE * (1.0 + 0.12 * shine)
	if t != null:
		t.shine(shine)
	if tub != null and tub.riders == [null, null] and van.linear_velocity.length() > 4.0 and Engine.get_physics_frames() % 20 == 0:
		_hoot()


## A bathtub on a rope with nobody in it: whoever meets it hoots once. With somebody in it they have words for it (LongSlide).
func _hoot() -> void:
	for c: TrafficCar in get_tree().get_nodes_in_group("traffic_car"):
		if c.active and c.visible and not _seen.has(c) and c._pos.distance_to(tub.global_position) < 16.0:
			_seen[c] = true
			c.honk()
