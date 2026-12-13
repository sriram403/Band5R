extends Node3D
## Three places facing local -Z. The middle one is for a companion.

const SPACING := 0.86
const HIP := 0.63
var _places := {}  # PlayerRig -> signed side
var _friend: Naresh
var _invitation := -1


func _init() -> void:
	var wood := ToonMat.make(Color("b17348"))
	var frame := ToonMat.make(Color("185966"))
	for x in [-1.08, 1.08]:
		add_child(Build.box(Vector3(0.1, 0.44, 0.12), frame, Vector3(x, 0.22, -0.19)))
		add_child(Build.box(Vector3(0.1, 0.95, 0.1), frame, Vector3(x, 0.475, 0.29)))
		add_child(Build.box(Vector3(0.11, 0.09, 0.6), frame, Vector3(x, 0.39, 0)))
	add_child(Build.solid_box(Vector3(2.94, 0.08, 0.54), wood, Vector3(0, 0.45, 0)))
	add_child(Build.solid_box(Vector3(2.94, 0.23, 0.07), wood, Vector3(0, 0.84, 0.22)))
	var area := Build.interact_area(Vector3(3, 0.75, 0.7), Vector3(0, 0.64, 0), "Sit down", _sit)
	area.set_meta("blocked_fn", _blocked)
	add_child(area)


func seated_count() -> int:
	return _places.size()


func is_seated(p: PlayerRig) -> bool:
	return _places.has(p)


func naresh_here() -> bool:
	return is_instance_valid(_friend)


func _blocked(p: PlayerRig) -> String:
	if p.seat != null or p.bench != null or p.held != null or not p.is_on_floor():
		return "Stand beside the bench first"
	return ""


func _place(side: int, seated: bool) -> Transform3D:
	var offset := Vector3(side * SPACING, HIP, 0) if seated else Vector3(side * SPACING, 0.04, -0.93)
	return global_transform * Transform3D(Basis.IDENTITY, offset)


func _sit(p: PlayerRig) -> void:
	if _blocked(p) != "":
		return
	var side := -1 if to_local(p.global_position).x <= 0 else 1
	if side in _places.values():
		side = -side
	_places[p] = side
	p.bench = self
	p.set_seat_body(true, _place(side, true))
	var nz := get_tree().get_first_node_in_group("naresh") as Naresh
	if nz != null and nz.leader == p:
		_invitation = nz.commands_given


func stand(p: PlayerRig) -> void:
	var at := _place(_places[p], false)
	if p.global_position.distance_to(global_position) > 2.0:
		at.origin = p.global_position  # a story jump has already moved this player
	_places.erase(p)
	p.bench = null
	var pitch := p.pitch
	at.basis = Basis(Vector3.UP, p.yaw)
	p.set_seat_body(false, at)
	p.pitch = pitch
	if naresh_here() and _friend.leader == p:
		release_naresh()


## Called by Follow only. A later command always supersedes this invitation.
func invite(nz: Naresh, dt: float) -> bool:
	if nz.commands_given != _invitation or nz.held != null or nz.act != "" \
			or nz.plan_running or nz.plan_paused or nz.plan_blocked != "":
		return false
	var front := _place(0, false).origin
	if nz.global_position.distance_to(front) > 6.0:
		return false
	# Walk round the nearest end if the backrest is between him and the seat.
	# The terrain grid under an elevated quay can be below the actual deck.
	var local := to_local(nz.global_position)
	if local.z > -0.68:
		var side := -2.22 if local.x < 0 else 2.22
		var z := 0.93 if absf(local.x) < 1.94 and local.z > 0 else -1.0
		nz._walk_to(to_global(Vector3(side, 0, z)), Naresh.WALK, 0.18, dt)
		return true
	if nz._walk_to(front, Naresh.WALK, 0.56, dt):
		_friend = nz
		_pose(nz, true)
	return true


func _pose(nz: Naresh, seated: bool) -> void:
	nz.bench = self if seated else null
	nz.velocity = Vector3.ZERO
	nz._plan_vel = Vector2.ZERO
	if seated or nz.global_position.distance_to(global_position) < 2.0:
		nz.global_transform = _place(0, seated)
	nz.yaw = nz.rotation.y
	nz.get_node("Collider").disabled = seated
	nz._set_seated_pose(seated)
	nz.reset_physics_interpolation()


func release_naresh() -> void:
	if naresh_here():
		_pose(_friend, false)
	_friend = null
	_invitation = -1


func clear_seats() -> void:
	for p in _places.keys():
		stand(p)
	release_naresh()


func save_state() -> Dictionary:
	var sides := {}
	for p in _places:
		sides[p.index] = _places[p]
	var nz := get_tree().get_first_node_in_group("naresh") as Naresh
	return {"sides": sides, "joined": naresh_here(), "invited": nz != null and nz.commands_given == _invitation}


func load_state(data: Dictionary, players: Array) -> void:
	for i in data.get("sides", {}):
		var p: PlayerRig = players[int(i)]
		var side := int(data.sides[i])
		_places[p] = side
		p.bench = self
		var view := Vector2(p.yaw, p.pitch)
		p.set_seat_body(true, _place(side, true))
		p.yaw = view.x
		p.pitch = view.y
	var nz := get_tree().get_first_node_in_group("naresh") as Naresh
	if nz != null and data.get("invited", false):
		_invitation = nz.commands_given
		if data.get("joined", false):
			_friend = nz
			_pose(nz, true)
