extends Carryable
## A rigid span with two yielding grips. Only the wood follows the hands.
## Local X along the rails, yard coordinates throughout.
## On its small map (gym) the ground is flat; in the world (in_wood) it stands at the big tree in P2's yard, on real slopes.
const HALF := 2.4
const REST := 0.055
const SHED := Vector3(-8, 0, -2)
const TREES := [Vector3(1.55,0,-2.8), Vector3(-3.8,0,-5.7), Vector3(5,0,-6.8),
	Vector3(6,0,1.7), Vector3(-5.1,0,4), Vector3(3.8,0,9)]
## In P2's yard beside the path to the gate: no big trunk of the wood grows in the yard (BigWood._in_yard).
const YARD_TREE := Vector2(-258.5, 1533.5)
const TREE_FLOOR := 3.6           ## m: the yard falls away to one side, the ladder has to reach from there too
const TOO_STEEP := 4.74          ## m: higher than this above its foot the ladder does not reach
var yard: Node3D
var on_land := false             ## in the world: real ground, real walls
var trees: Array = []            ## the trees with a floor
var info := {}                   ## tree or shed -> {floor, round, bough, out}: heights over the yard, m
var shed_at := SHED
var _kept: Variant = null        ## what the save knows of where it is
var grips := {}
var solo_yaw := 0.0
var axis := Vector3.RIGHT
var centre := Vector3.UP * REST
var lift := 0.0
var deck := StaticBody3D.new()
var climb := Slanted.new()
var leaning := false
var branches := {}
var reload := {}
var caps := {}
var bumps := 0
var bonks := 0
var grace := 0.0
var white := ToonMat.make(Color(0.99,0.99,0.99))
var timber := ToonMat.make(Color(0.19,0.19,0.19))
var iron := ToonMat.make(Color(0.055,0.055,0.055))

class Slanted extends Ladder:
	var run := 0.0
	func point_at(h: float) -> Vector3:
		return global_transform * Vector3(0, h, STANDOFF - run * h / height)


static func gym(b: LevelBuilder) -> Node3D:
	b.camper_spawn = Transform3D(Basis(), Vector3(0,0.8,30))
	b.poi["camper_spawn"] = b.camper_spawn.origin
	b.poi["homestead"] = Vector3.ZERO
	for x in [-HALF, HALF]:
		b.player_spawns.append(Transform3D(Basis(), Vector3(x,0.1,1.15)))
	build(b.world, Transform3D.IDENTITY)
	b._world_edge()
	return b.world


static func build(parent: Node3D, at: Transform3D) -> void:
	var place := Node3D.new()
	place.name = "LadderYard"
	place.transform = at
	parent.add_child(place)
	var l = load("res://scripts/world/toys/OldLadder.gd").new()
	l.name = "OldLadder"
	l.yard = place
	place.add_child(l)
	l._assemble()
	l._scenery()


## The one in the world: leaning on the big tree, ready to climb, a floor up there and a branch full of snow over the yard.
static func in_wood(b: LevelBuilder, house: HouseInterior) -> void:
	var place := Node3D.new()
	place.name = "LadderTree"
	place.transform = Transform3D(house.transform.basis, Vector3(YARD_TREE.x, Landscape.ground(YARD_TREE.x, YARD_TREE.y), YARD_TREE.y))
	b.world.add_child(place)
	var l = load("res://scripts/world/toys/OldLadder.gd").new()
	l.name = "OldLadder"
	l.yard = place
	l.on_land = true
	place.add_child(l)
	l._assemble()
	l._big_tree(Vector3.ZERO)
	# the shed's walls take it too, and its roof carries
	l.shed_at = place.transform.affine_inverse() * (house.transform * house.shed)
	l.info[l.shed_at] = {"floor": l.shed_at.y + 3.375}
	for n in house.get_children():
		if n is StaticBody3D and (String(n.name).begins_with("ShedSide") or String(n.name).begins_with("ShedBack")):
			l._support(n, l.shed_at)
	l._lean(Vector3.ZERO, Vector3(0.9, 0, 0.35), Vector3.ZERO)


func _ready() -> void:
	pass # Carryable sets up dynamic contacts. This ladder uses a separate walking surface.


func _assemble() -> void:
	item_name = "old ladder"
	two_handed = true
	mass = 25.0
	freeze = true
	position = centre
	var red := ToonMat.make(Color(0.8,0.025,0.02))
	var grey := ToonMat.make(Color(0.43,0.43,0.43))
	for side in [-1,1]:
		add_child(Build.box(Vector3(4.8,0.1,0.075),timber,Vector3(0,0,side*0.32)))
		for end in [-1,1]:
			add_child(Build.box(Vector3(0.31,0.11,0.09),red,Vector3(end*2.22,0,side*0.32)))
			add_child(Build.box(Vector3(0.07,0.11,0.09),iron,Vector3(end*1.99,0,side*0.32)))
	for i in range(-7,8):
		add_child(Build.box(Vector3(0.09,0.06,0.6),grey,Vector3(i*0.31,0,0)))
	var shape := BoxShape3D.new()
	shape.size = Vector3(4.8,0.11,0.73)
	for body in [self,deck]:
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
		body.set_meta("prompt","Old ladder")
		body.set_meta("prompt_fn",_words)
		body.set_meta("callback",_take)
		body.set_meta("blocked_fn",func(): return "")
	if not on_land:
		add_to_group("carryable")      # in the world it keeps its own place in the save (_remember): an old save would throw it out
	collision_layer = 4 # rays only. A moving rail never pushes a capsule.
	collision_mask = 0
	yard.add_child(deck)
	deck.position = centre
	yard.add_child(climb)
	climb.collision_layer = 0
	climb.collision_mask = 0


func _scenery() -> void:
	var grey := ToonMat.make(Color(0.43,0.43,0.43))
	_ground()
	info[SHED] = {"floor": 4.5}
	for tree in TREES:
		_pine(tree)
	var shed := Build.solid_box(Vector3(4,4.3,5),grey,SHED + Vector3.UP*2.15)
	yard.add_child(shed)
	_support(shed,SHED)
	yard.add_child(Build.solid_box(Vector3(4.25,0.2,5.25),white,SHED+Vector3.UP*4.4))
	for i in 11:
		yard.add_child(Build.box(Vector3(0.04,4.3,0.055),timber,SHED+Vector3(2,2.15,i*0.48-2.4)))
	yard.add_child(Build.box(Vector3(0.08,2.35,1.45),iron,SHED+Vector3(2,1.175,0)))


func _ground() -> void:
	var snow := ToonMat.make(Color(0.78,0.78,0.78))
	# Open trench from z=3 to 11. Stepped ends let both players walk out.
	for rect: Rect2 in [Rect2(-120,-120,240,123),Rect2(-120,11,240,109),
			Rect2(-120,3,118.5,8),Rect2(1.5,3,118.5,8)]:
		var c := rect.get_center()
		yard.add_child(Build.solid_box(Vector3(rect.size.x,1,rect.size.y),snow,Vector3(c.x,-0.5,c.y)))
	yard.add_child(Build.solid_box(Vector3(3,0.2,8),timber,Vector3(0,-1,7)))
	for i in 5:
		for side in [-1,1]:
			var h := (5-i)*0.15
			yard.add_child(Build.solid_box(Vector3(3,h,0.35),snow,Vector3(0,-0.9+h/2,7+side*(3.825-i*0.35))))


## How high the ground lies there, over the yard's own zero.
func _land(at: Vector3) -> float:
	if not on_land:
		return 0.0
	var w := yard.transform*at # not to_global: asked before the world is in the tree, too
	return Landscape.ground(w.x,w.z)-yard.position.y


## The big one in P2's yard: bark and needles as the wood behind it, a floor to stand on, one branch to shake.
func _big_tree(at: Vector3) -> void:
	info[at] = {"floor": TREE_FLOOR, "round": 1.65, "bough": TREE_FLOOR-0.95, "out": 2.35}
	trees.append(at)
	var bark := ToonMat.make(BigWood.C_BARK)
	var needles := ToonMat.make(BigWood.C_NEEDLE)
	var trunk := Build.solid_cyl(0.42,13,bark,at+Vector3.UP*6.0)
	yard.add_child(trunk)
	_support(trunk,at)
	yard.add_child(Build.cyl(0.62,0.7,bark,at+Vector3.UP*0.1))
	for i in 5:
		var r := 3.3-i*0.56
		var turn := Vector3(0,i*37.0,0)
		yard.add_child(Build.cone(r,2.7,needles,at+Vector3.UP*(8.1+i*1.55),turn,9))
		yard.add_child(Build.cone(r*0.66,1.75,white,at+Vector3.UP*(8.68+i*1.55),turn,9))
	# the floor: planks as somebody nailed them, red along the edge where the ladder comes up
	yard.add_child(Build.solid_cyl(1.65,0.16,timber,at+Vector3.UP*(TREE_FLOOR-0.08)))
	for i in range(-5,6):
		var z := i*0.29
		yard.add_child(Build.box(Vector3(2*sqrt(1.6*1.6-z*z)+0.16*absf(sin(i*2.3)),0.03,0.26),bark,at+Vector3(0,TREE_FLOOR,z)))
	for a in [0.6,2.2,3.7,5.3]:
		var d := Vector3(cos(a),0,sin(a))
		yard.add_child(_beam(at+Vector3.UP*(TREE_FLOOR-1.2)+d*0.35,at+Vector3.UP*(TREE_FLOOR-0.14)+d*1.4,0.1,timber))
	_bough(at,TREE_FLOOR-0.95,3.2)


func _beam(a: Vector3, b: Vector3, thick: float, mat: Material) -> MeshInstance3D:
	var m := Build.box(Vector3(thick,thick,a.distance_to(b)),mat)
	m.transform = Transform3D(Basis.looking_at(b-a,Vector3.UP),(a+b)*0.5)
	return m


func _pine(at: Vector3) -> void:
	info[at] = {"floor": 4.5, "round": 1.25, "bough": 3.3, "out": 1.22}
	trees.append(at)
	var trunk := Build.solid_cyl(0.28,9,timber,at+Vector3.UP*4.5)
	yard.add_child(trunk)
	_support(trunk,at)
	for i in 3:
		var r := 1.55-i*0.38
		yard.add_child(Build.cyl(r,0.66,iron,at+Vector3.UP*(7.6+i*0.83)))
		yard.add_child(Build.cyl(r+0.03,0.22,white,at+Vector3.UP*(8+i*0.83)))
	yard.add_child(Build.solid_cyl(1.25,0.18,timber,at+Vector3.UP*4.41))
	_bough(at,3.3,2.3)


## A branch towards +Z with its load of snow. From the floor above it, it can be shaken: whoever stands below gets it.
func _bough(at: Vector3, up: float, long: float) -> void:
	var bough := Node3D.new()
	bough.position = at+Vector3.UP*up
	yard.add_child(bough)
	bough.add_child(Build.box(Vector3(0.18,0.14,long),timber,Vector3(0,0,long*0.5-0.1)))
	var load_snow := Node3D.new()
	bough.add_child(load_snow)
	var k := long-2.3
	for i in 7:
		load_snow.add_child(Build.box(Vector3(1.5-absf(i-3)*0.19,0.24+i%3*0.07,0.36),white,Vector3(0,0.15,k+i*0.33+0.18)))
	branches[at] = load_snow
	var grip := StaticBody3D.new()
	grip.name = "Branch"
	grip.collision_layer = 4
	grip.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.2,0.5,long)
	cs.shape = sh
	cs.position = Vector3(0,0.15,long*0.5)
	grip.add_child(cs)
	grip.set_meta("prompt","Shake the branch")
	grip.set_meta("prompt_fn",func(_p): return "" if reload.has(at) else "Shake the branch")
	grip.set_meta("blocked_fn",func(): return "")
	grip.set_meta("callback",func(_p): _bump(at))
	bough.add_child(grip)


func _support(body: StaticBody3D, at: Vector3) -> void:
	body.set_meta("held_prompt_fn",func(_p,it): return "Lean the ladder" if it == self else "")
	body.set_meta("held_action",func(p,it,_dt,first):
		if first and it == self:
			_prop(p,at))


func _feet(p: PlayerRig) -> Vector3:
	return yard.to_local(p.global_position)


func _hand(p: PlayerRig) -> Vector3:
	var f := yard.global_basis.inverse()*(-p.global_basis.z)
	var hand := _feet(p) + f*0.82
	var low := _land(hand)
	hand.y = clampf(hand.y+0.99,low+0.3,low+1.45)
	return hand


func _side(p: PlayerRig) -> int:
	return 1 if (_feet(p)-centre).dot(axis) >= 0 else -1


func _words(p: PlayerRig) -> String:
	if leaning:
		if yard.to_local(p.ray.get_collision_point()).y-climb.position.y > 0.65:
			return "Climb down" if _feet(p).y-climb.position.y > 2 else "Climb the ladder"
		for q in get_tree().get_nodes_in_group("player"):
			if q.ladder == climb:
				return ""
		return "Take ladder down"
	var end := _side(p)
	if end in grips.values() or (_feet(p)-centre-axis*HALF*end).length() > 2.65:
		return ""
	return "Lift this end" if holders.is_empty() else "Take the other end"


func _take(p: PlayerRig) -> void:
	var words := _words(p)
	if words.begins_with("Climb"):
		p.start_climb(climb)
	elif words != "":
		p.pick_up(self)


func grab(p) -> void:
	var side := _side(p)
	if leaning:
		side = -1
		leaning = false
		lift = 0.97 # comes off nearly upright, then sinks away from the wall
		axis = climb.basis.z*sqrt(1-lift*lift)+Vector3.UP*lift
		centre = climb.position + axis*HALF
	super.grab(p)
	freeze = true
	grips[p] = side
	# Shared keyboard's usual 85 cm auto-follow would fold a 4.8 m ladder.
	two_handed = holders.size() < 2
	deck.collision_layer = 0
	solo_yaw = p.yaw
	grace = 0.42


func release(p) -> void:
	super.release(p)
	grips.erase(p)
	two_handed = true
	if holders.size() == 1:
		solo_yaw = holders[0].yaw
	grace = 0.36


func throw_from(p, _dir: Vector3) -> void:
	release(p)


func speed_factor() -> float:
	return 0.85


func _prop(p: PlayerRig, at: Vector3) -> void:
	var outward := _feet(p)-at
	var hit := at
	if at == shed_at:
		hit = yard.to_local(p.ray.get_collision_point())
		outward = yard.global_basis.inverse()*p.ray.get_collision_normal()
	outward.y = 0
	if outward.length() < 0.5:
		return
	if not _lean(at,outward,hit):
		p.think("Too short on this side. Maybe another one.",3.0)
		return
	for h in holders.duplicate():
		h.drop_held()
	_pose()
	_remember()
	Sfx.play3d("hit_wood",global_position)


## Its top at the edge up there, its foot wherever its length brings it down. False: it does not reach.
func _lean(at: Vector3, outward: Vector3, hit: Vector3) -> bool:
	outward = Vector3(outward.x,0,outward.z).normalized()
	var floor_y: float = info[at]["floor"]
	var top := Vector3(hit.x,0,hit.z)+outward*0.2
	if at != shed_at:
		top = Vector3(at.x,0,at.z)+outward*(info[at]["round"]+0.17) # just clear of the round floor
	var run := 1.0
	var high := 0.0
	var foot := top
	for k in 6: # the ground under its foot depends on how far out it stands
		foot = top+outward*run
		foot.y = _land(foot)
		high = floor_y+0.2-foot.y # the rails stand out above the floor, to get back on
		if high > TOO_STEEP or high < 0.6:
			return false
		run = sqrt(4*HALF*HALF-high*high)
	leaning = true
	deck.collision_layer = 0
	climb.height = high
	climb.run = run
	climb.position = foot
	climb.basis = Basis.looking_at(-outward,Vector3.UP)
	climb.exit_bottom = Vector3(0,0,1)
	climb.exit_top = Vector3(0,floor_y+0.03-foot.y,-run-(0.85 if at == shed_at else 0.55))
	axis = (Vector3.UP*high-outward*run)/(HALF*2)
	lift = axis.y
	centre = foot+axis*HALF
	_pose()
	_on = at
	return true


# --- in the save (the story's flags): where it lies, or what it leans on ---------------------------

var _on := Vector3.ZERO          ## what it leans on

func _flags() -> Dictionary:
	var st: Variant = get_tree().current_scene.get("story") if on_land and get_tree().current_scene != null else null
	return st.flags if st != null else {}


func _remember() -> void:
	if on_land:
		_kept = [centre.x,centre.y,centre.z,axis.x,axis.y,axis.z,(2.0 if _on == shed_at else 1.0) if leaning else 0.0]
		_flags()["old_ladder"] = _kept


func _recall() -> void:
	var was: Variant = _flags().get("old_ladder")
	if was == null or is_same(was,_kept) or not holders.is_empty():
		return
	_kept = was
	centre = Vector3(was[0],was[1],was[2])
	axis = Vector3(was[3],was[4],was[5])
	leaning = was[6] > 0.0
	deck.collision_layer = 0
	if leaning:
		var away := -Vector3(axis.x,0,axis.z)
		var head := centre+axis*HALF
		leaning = _lean(shed_at if was[6] > 1.5 else Vector3.ZERO,away,head-away.normalized()*0.2)
	else:
		lift = axis.y
	_pose()


func _pose() -> void:
	var across := axis.cross(Vector3.UP).normalized()
	transform = Transform3D(Basis(axis,across.cross(axis),across),centre)


func _physics_process(dt: float) -> void:
	grace = maxf(0,grace-dt)
	if on_land:
		_recall()
	if leaning or (holders.is_empty() and deck.collision_layer != 0):
		return
	var old := centre
	var was := axis
	var flat := Vector3(axis.x,0,axis.z).normalized()
	var mid := centre
	var slope := 0.0
	if holders.size() == 2:
		var a := _hand(holders[0])
		var b := _hand(holders[1])
		mid = (a+b)*0.5
		var line: Vector3 = (b-a)*grips[holders[1]]
		line.y = 0
		if on_land:
			slope = clampf((a.y-b.y)*grips[holders[0]]/(HALF*2),-0.6,0.6)
		if line.length() > 0.5:
			flat = flat.rotated(Vector3.UP,clampf(flat.signed_angle_to(line.normalized(),Vector3.UP),-2*dt,2*dt))
	elif holders.size() == 1:
		var p: PlayerRig = holders[0]
		var turn := clampf(wrapf(p.yaw-solo_yaw,-PI,PI),-2.3*dt,2.3*dt)
		solo_yaw += turn
		flat = flat.rotated(Vector3.UP,turn)
		var end: int = grips[p]
		var hand := _hand(p)
		mid = hand-flat*end*HALF*sqrt(1-lift*lift)
		var far := REST+_land(hand-flat*end*HALF*2)
		slope = clampf((hand.y-far)*end/(HALF*2),-0.8,0.8)
		mid.y = (hand.y+far)*0.5
	else:
		slope = (_land(centre+flat*HALF)-_land(centre-flat*HALF))/(HALF*2)
		mid.y = -INF
	lift = move_toward(lift,slope,dt*0.95)
	axis = flat*sqrt(1-lift*lift)+Vector3.UP*lift
	var low := -INF # nowhere under the ground
	for t in [-1.0,0.0,1.0]:
		low = maxf(low,_land(centre+axis*HALF*t)+REST-axis.y*HALF*t)
	mid.y = maxf(mid.y,low)
	centre = centre.move_toward(mid,dt*7)
	centre.y = maxf(centre.y,low)
	if not holders.is_empty():
		for at: Vector3 in trees:
			var near := _nearest(at,centre,axis)
			if near.distance_to(at) < (0.8 if on_land else 0.63):
				_bump(at)
				centre = old
				axis = was
				break
		if on_land and _blocked(centre,axis) and not _blocked(old,was):
			centre = old
			axis = was
		for i in (0 if on_land else 17):
			var v := centre+axis*(i-8)*0.3-SHED
			if absf(v.x)<2.34 and absf(v.z)<2.84:
				centre = old
				axis = was
				break
		for h in holders.duplicate():
			if grace <= 0 and _hand(h).distance_to(centre+axis*HALF*grips[h]) > 1.85:
				h.drop_held()
		if grace <= 0:
			_sweep(old,was,dt)
	elif centre.y <= low+0.001 and absf(lift-slope) < 0.001:
		var across := axis.cross(Vector3.UP).normalized()
		deck.transform = Transform3D(Basis(axis,across.cross(axis),across),centre)
		deck.collision_layer = 1
		_remember()
		Sfx.play3d("hit_wood",yard.to_global(centre),-5)
	_pose()


## Real things in the way: trunks of the wood, the fence, walls. What both stand on does not count.
func _blocked(c: Vector3, a: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var skip: Array[RID] = []
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		skip.append(p.get_rid())
	for t in [-1.0,0.0,1.0]:
		var w := yard.to_global(c+a*HALF*t)
		w.y = Landscape.ground(w.x,w.z)
		var under := space.intersect_ray(PhysicsRayQueryParameters3D.create(w+Vector3.UP*0.25,w+Vector3.DOWN*0.6,1))
		if not under.is_empty():
			skip.append(under["rid"])
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.6,0.1,0.6)
	q.shape = box
	var across := a.cross(Vector3.UP).normalized()
	q.transform = yard.global_transform*Transform3D(Basis(a,across.cross(a),across),c+Vector3.UP*0.12)
	q.collision_mask = 1
	q.exclude = skip
	for hit in space.intersect_shape(q,4):
		if String(hit["collider"].name).begins_with("BigTrunks"): # the wood's own trees drop their snow too
			var cs := (hit["collider"] as StaticBody3D).shape_owner_get_owner((hit["collider"] as StaticBody3D).shape_find_owner(hit["shape"])) as Node3D
			var at := yard.to_local(cs.global_position)
			at.y = _land(at)
			_bump(at)
		return true
	return false


func _nearest(at: Vector3, c: Vector3, a: Vector3) -> Vector3:
	var flat := Vector3(a.x,0,a.z)
	c.y = 0
	at.y = 0
	return c+flat*clampf((at-c).dot(flat)/flat.length_squared(),-HALF,HALF)


func _sweep(old: Vector3, was: Vector3, dt: float) -> void:
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		if p in holders or p.knocked_t > 0 or p.ladder != null:
			continue
		var feet := _feet(p)
		var along := clampf((feet-centre).dot(axis),-HALF,HALF)
		var here := centre+axis*along
		var speed := (here-old-was*along)/dt
		speed.y = 0
		if speed.length() > 2.4 and here.y > feet.y+0.04 and here.y < feet.y+1.45 and (_nearest(feet,centre,axis)-Vector3(feet.x,0,feet.z)).length() < 0.57:
			p.knock(yard.global_basis*speed.normalized()*1.6+Vector3.UP*0.55)
			bonks += 1
			grace = 1.5


func _bump(at: Vector3) -> void:
	if reload.has(at):
		return
	reload[at] = true
	bumps += 1
	Sfx.play3d("hit_wood",yard.to_global(at+Vector3.UP))
	if not branches.has(at): # a tree of the wood: its snow comes down beside the trunk, the branch is far up
		_shower(at)
		get_tree().create_timer(13.0,false,true).timeout.connect(func(): reload.erase(at))
		return
	var snow: Node3D = branches[at]
	var branch := snow.get_parent() as Node3D
	var tw := branch.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(branch,"rotation:x",0.22,0.11)
	tw.tween_callback(func(): snow.visible = false)
	tw.tween_callback(_shower.bind(at))
	tw.tween_property(branch,"rotation:x",-0.1,0.14)
	tw.tween_property(branch,"rotation:x",0.0,0.22)
	tw.tween_interval(9)
	tw.tween_callback(func():
		snow.scale.y = 0.01
		snow.visible = true)
	tw.tween_property(snow,"scale:y",1.0,4)
	tw.tween_callback(func(): reload.erase(at))


func _shower(at: Vector3) -> void:
	var out: Dictionary = info.get(at,{"bough": 5.0, "out": 1.2})
	var spot: Vector3 = at+Vector3.BACK*out["out"]
	spot.y = _land(spot)
	for i in 40:
		var d := randf_range(0.08,0.29)
		var start := spot+Vector3(randf_range(-0.8,0.8),at.y+out["bough"]-0.1-spot.y,randf_range(-1,1))
		var lump := Build.box(Vector3(d,d,d),white,start)
		yard.add_child(lump)
		var tw := lump.create_tween()
		tw.tween_property(lump,"position",Vector3(start.x,_land(start)+d*0.25,start.z),randf_range(0.7,0.9)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_interval(5)
		tw.tween_property(lump,"scale",Vector3.ONE*0.01,1)
		tw.tween_callback(lump.queue_free)
	await get_tree().create_timer(0.47,false,true).timeout
	if Plant.on("ladder_dry"):
		return
	for p: PlayerRig in get_tree().get_nodes_in_group("player"):
		if _feet(p).distance_to(spot)>1.45 or caps.has(p):
			continue
		var hat := Node3D.new()
		p.add_child(hat)
		hat.position = Vector3.UP*1.66
		hat.add_child(Build.box(Vector3(0.56,0.17,0.53),white))
		hat.add_child(Build.box(Vector3(0.36,0.16,0.34),white,Vector3(0.06,0.13,0)))
		caps[p] = hat
		Sfx.play3d("hit_soft",p.head.global_position)
		var tw := hat.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tw.tween_interval(5)
		tw.tween_property(hat,"position",Vector3(0.62,1.68,0),0.31)
		tw.tween_property(hat,"position:y",0.05,0.56).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			caps.erase(p)
			hat.queue_free())
