extends Carryable
## A rigid span with two yielding grips. Only the wood follows the hands.
## Local X along the rails, yard coordinates throughout.
const HALF := 2.4
const REST := 0.055
const SHED := Vector3(-8, 0, -2)
const TREES := [Vector3(1.55,0,-2.8), Vector3(-3.8,0,-5.7), Vector3(5,0,-6.8),
	Vector3(6,0,1.7), Vector3(-5.1,0,4), Vector3(3.8,0,9)]
var yard: Node3D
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
	add_to_group("carryable")
	collision_layer = 4 # rays only. A moving rail never pushes a capsule.
	collision_mask = 0
	yard.add_child(deck)
	deck.position = centre
	yard.add_child(climb)
	climb.collision_layer = 0
	climb.collision_mask = 0
	_ground()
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


func _pine(at: Vector3) -> void:
	var trunk := Build.solid_cyl(0.28,9,timber,at+Vector3.UP*4.5)
	yard.add_child(trunk)
	_support(trunk,at)
	for i in 3:
		var r := 1.55-i*0.38
		yard.add_child(Build.cyl(r,0.66,iron,at+Vector3.UP*(7.6+i*0.83)))
		yard.add_child(Build.cyl(r+0.03,0.22,white,at+Vector3.UP*(8+i*0.83)))
	yard.add_child(Build.solid_cyl(1.25,0.18,timber,at+Vector3.UP*4.41))
	var bough := Node3D.new()
	bough.position = at+Vector3.UP*3.3
	yard.add_child(bough)
	bough.add_child(Build.box(Vector3(0.18,0.14,2.3),timber,Vector3(0,0,1.05)))
	var load_snow := Node3D.new()
	bough.add_child(load_snow)
	for i in 7:
		load_snow.add_child(Build.box(Vector3(1.5-absf(i-3)*0.19,0.24+i%3*0.07,0.36),white,Vector3(0,0.15,i*0.33+0.18)))
	branches[at] = load_snow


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
	hand.y = clampf(hand.y+0.99,0.3,1.45)
	return hand


func _side(p: PlayerRig) -> int:
	return 1 if (_feet(p)-centre).dot(axis) >= 0 else -1


func _words(p: PlayerRig) -> String:
	if leaning:
		if yard.to_local(p.ray.get_collision_point()).y > 0.65:
			return "Climb down" if _feet(p).y > 2 else "Climb the ladder"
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
	outward.y = 0
	var top := at
	if at == SHED:
		var hit := yard.to_local(p.ray.get_collision_point())
		outward = yard.global_basis.inverse()*p.ray.get_collision_normal()
		outward.y = 0
		top = Vector3(hit.x,0,hit.z)+outward.normalized()*0.2
	else:
		top += outward.normalized()*1.42 # just clear of the round floor
	if outward.length() < 0.5:
		return
	outward = outward.normalized()
	for h in holders.duplicate():
		h.drop_held()
	leaning = true
	climb.height = 4.7 # the rails stand out above the floor, to get back on
	climb.run = sqrt(4*HALF*HALF-climb.height*climb.height)
	climb.position = top + outward*climb.run
	climb.basis = Basis.looking_at(-outward,Vector3.UP)
	climb.exit_bottom = Vector3(0,0,1)
	climb.exit_top = Vector3(0,4.53,-climb.run-(0.85 if at == SHED else 0.55))
	axis = (Vector3.UP*climb.height-outward*climb.run)/(HALF*2)
	centre = climb.position + axis*HALF
	_pose()
	Sfx.play3d("hit_wood",global_position)


func _pose() -> void:
	var across := axis.cross(Vector3.UP).normalized()
	transform = Transform3D(Basis(axis,across.cross(axis),across),centre)


func _physics_process(dt: float) -> void:
	grace = maxf(0,grace-dt)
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
		if line.length() > 0.5:
			flat = flat.rotated(Vector3.UP,clampf(flat.signed_angle_to(line.normalized(),Vector3.UP),-2*dt,2*dt))
	elif holders.size() == 1:
		var p: PlayerRig = holders[0]
		var turn := clampf(wrapf(p.yaw-solo_yaw,-PI,PI),-2.3*dt,2.3*dt)
		solo_yaw += turn
		flat = flat.rotated(Vector3.UP,turn)
		var end: int = grips[p]
		var hand := _hand(p)
		slope = (hand.y-REST)*end/(HALF*2)
		mid = hand-flat*end*HALF*sqrt(1-lift*lift)
		mid.y = (hand.y+REST)*0.5
	else:
		mid.y = REST
	lift = move_toward(lift,slope,dt*0.95)
	axis = flat*sqrt(1-lift*lift)+Vector3.UP*lift
	centre = centre.move_toward(mid,dt*7)
	centre.y = maxf(centre.y,REST+absf(lift)*HALF)
	if not holders.is_empty():
		for at: Vector3 in TREES:
			var near := _nearest(at,centre,axis)
			if near.distance_to(at) < 0.63:
				_bump(at)
				centre = old
				axis = was
				break
		for i in 17:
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
	elif centre.y <= REST+0.001:
		deck.transform = Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),centre)
		deck.collision_layer = 1
		Sfx.play3d("hit_wood",yard.to_global(centre),-5)
	_pose()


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
	var spot := at+Vector3.BACK*1.22
	for i in 40:
		var d := randf_range(0.08,0.29)
		var start := spot+Vector3(randf_range(-0.8,0.8),3.2,randf_range(-1,1))
		var lump := Build.box(Vector3(d,d,d),white,start)
		yard.add_child(lump)
		var tw := lump.create_tween()
		tw.tween_property(lump,"position",Vector3(start.x,d*0.25,start.z),randf_range(0.7,0.9)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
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
