extends Node3D

# One boat answers each burst of calls. A held button counts once.
var reply := NoiseLoop.new()
var listener := QuayWalker.new()
var calling := false
var echo := 0.0
var horns := 0
var quiet := 0.0
var waiting := 0.0
var thought := 0.0
var remembered := false
var rescued := false
var spotted := false
var greeted := false
var cleared := false
var together := false
@onready var port := get_parent() as Node3D
@onready var bench := $"../TogetherSeat" as Node3D
@onready var bird := $"../Kingfisher" as Node3D
@onready var crane := $"../HarbourCrane" as Node3D


# The memory draws this one to Naresh. Three blasts also draw its attention
# to players and the van. Keep ordinary creature behaviour everywhere else.
class QuayWalker extends Creature:
	var near_end := true
	var drawn_by_thought := false:
		set(value):
			drawn_by_thought = value
			director = _watch_road if value else Callable()

	func _watch_road() -> Dictionary:
		var nz := _naresh()
		if nz == null or nz.can_be_taken() or Plant.on("harbour_circle_rocks"):
			return {}
		# Pace the open shoulder while someone is guarding him.
		if absf(position.z - (18.0 if near_end else 23.0)) < 0.45:
			near_end = not near_end
		# Leave the driving lane clear once the rear of the truck is out of the way.
		var road_open: bool = get_parent().port.guide >= 0.999
		var shoulder := -4.8 if road_open and not Plant.on("harbour_block_van") else -1.0
		return {"goal": get_parent().to_global(Vector3(shoulder, 0, 18 if near_end else 23))}

	func _look(dt: float) -> void:
		if not drawn_by_thought:
			super(dt)

	func _listen() -> void:
		if not drawn_by_thought:
			super()

	func _naresh() -> Naresh:
		var nz := super()
		if drawn_by_thought and nz != null and (nz.state == Naresh.State.JOB or nz.plan_running):
			return null
		return nz


func _ready() -> void:
	reply.kind = NoiseLoop.Kind.HORN
	reply.position = Vector3(34, 2, 9)
	reply.pitch = 0.68
	reply.max_distance = 95
	reply.volume_db = 9
	add_child(reply)
	# Visible on the road shoulder before he ever mentions it.
	listener.name = "QuayWalker"
	listener.position = Vector3(-6, 0.35, 26)
	listener.passive = true
	listener.patrol = PackedVector3Array([to_global(Vector3(-6, 0, 26)), to_global(Vector3(-4, 0, 21))])
	if Plant.on("harbour_hidden_patrol"):
		listener.position = Vector3(2, 0.15, -21)
		listener.patrol = PackedVector3Array([to_global(Vector3(2, 0, -21)), to_global(Vector3(-3, 0, -21))])
	add_child(listener)


func _physics_process(dt: float) -> void:
	var nz := get_tree().get_first_node_in_group("naresh") as Naresh
	var van := get_tree().get_first_node_in_group("camper") as Camper
	var close_van := van != null and van.global_position.distance_squared_to(global_position) < 6400
	var horn: bool = crane.horn.target > 0 or (close_van and van.attack.is_honking())
	quiet += dt
	if horn and not calling:
		if quiet > 10:
			horns = 0
		quiet = 0
		horns += 1
		bird.startle()
		echo = 1.55
		if horns >= 3:
			listener.drawn_by_thought = false
			listener.passive = false
		if crane.horn.target > 0:
			Hearing.emit(crane.global_position, Hearing.HORN, "crane_horn")
	calling = horn
	echo = maxf(0, echo - dt)
	reply.target = 1.0 if echo > 0 and echo < 0.7 else 0.0
	if listener.drawn_by_thought and (nz == null or nz.state in [Naresh.State.TAKEN, Naresh.State.SEATED] or not nz.planning_enabled):
		listener.drawn_by_thought = false
		listener.passive = true
	if nz != null and nz.rail_cooldown >= 0:
		if not nz.planning_enabled or nz.state in [Naresh.State.SEATED, Naresh.State.TAKEN]:
			nz.rail_cooldown = -1.0
		else:
			nz.rail_cooldown = maxf(0, nz.rail_cooldown - dt)
	if nz != null and nz.bird_after_work and (nz.state != Naresh.State.FOLLOW or not nz.planning_enabled):
		nz.bird_after_work = false
	if nz == null or nz.harbour != port or not nz.planning_enabled:
		thought = 0
		waiting = 0
		return
	if bench.naresh_here():
		thought = 0
		if not together:
			nz.say("See that blue flash? He comes back to the same post.")
		together = true
		waiting = 0
		return
	together = false
	var free := nz.state in [Naresh.State.FOLLOW, Naresh.State.IDLE] and nz.held == null \
		and not nz.plan_running and not nz.plan_paused and not nz.sitting
	var here := to_local(nz.global_position)
	if not free or here.length() > 55:
		thought = 0
		waiting = 0
		return
	if thought > 0:
		thought = maxf(0, thought - dt)
		if thought == 0 and listener.passive:
			listener.drawn_by_thought = true
			listener.passive = false
			_detour(nz)
	# Call the actual clearance, including on a manual lift.
	if crane.attached == crane.truck and crane.lift >= port.SEAT + 0.08 and not cleared and here.length() < 36:
		cleared = true
		_wave(nz, crane.global_position)
		nz.say("Both pads will fit now! Hold it there!", true)
		return
	if bench.seated_count() > 0 or Plant.on("harbour_silent_approach"):
		return
	waiting += dt
	if not greeted and reply.target > 0:
		greeted = true
		_wave(nz, reply.global_position)
		nz.say("He said hello! I think. I only know one word in boat.")
	elif nz._bubble_t > 0 or nz.pose_t > 0:
		return
	elif not spotted and waiting > 3 and here.distance_to(bench.position) < 40:
		spotted = true
		_wave(nz, bird.bird.global_position)
		nz.watching_bird = nz.plan_steps.is_empty() and nz.plan_editor < 0
		nz.say("Kingfisher! Just one dive. Then I'll help. Promise.", true)
	elif (nz.bird_after_work or nz.rail_cooldown == 0) and remembered and waiting > 14 and thought == 0 and here.length() < 43 \
			and (listener.passive or listener.drawn_by_thought) and not Plant.on("harbour_one_chance"):
		_detour(nz)
	elif waiting > 11 and not remembered and listener.passive and here.length() < 43:
		remembered = true
		_wave(nz, listener.global_position)
		nz.say("Remember the one that followed us? The way it tilted its head?", true)
		_begin_thought()


# The bird can still tempt him, but the same memory only costs one rescue.
# A deliberate three-horn alert remains a separate risk.
func back_on_quay(nz: Naresh) -> void:
	rescued = true
	remembered = true
	thought = 0
	nz.rail_cooldown = randf_range(30.0, 60.0)


func _detour(nz: Naresh) -> void:
	if nz.rail_cooldown > 0 or (nz.rail_cooldown == 0 and Plant.on("harbour_final_whistle")):
		return
	if not spotted or nz.state != Naresh.State.FOLLOW or not nz.plan_steps.is_empty() or nz.plan_editor >= 0 \
			or Plant.on("harbour_no_detour"):
		return
	nz.bird_after_work = false
	if not rescued or Plant.on("harbour_repeat_trap"):
		listener.drawn_by_thought = true
		listener.passive = false
	nz.bird_walk = 17.0
	if nz.rail_cooldown == 0:
		nz.rail_cooldown = -1.0
		nz.say("Did you see that splash by the boat? Just one look!", true)
	else:
		nz.say("There he goes! I can see him better from the rail.", true)


func _begin_thought() -> void:
	if Plant.on("harbour_instant_thought"):
		listener.passive = false
	else:
		thought = 3.5


func _wave(nz: Naresh, at: Vector3) -> void:
	nz._wave_target = at
	nz._wave_t = 2.4


func checkpoint() -> Dictionary:
	return {"bird": bird.checkpoint(), "walker": listener.position, "passive": listener.passive,
		"thought": thought, "drawn": listener.drawn_by_thought, "near_end": listener.near_end,
		"rescued": rescued, "remembered": remembered, "spotted": spotted, "greeted": greeted, "cleared": cleared,
		"horns": horns, "quiet": quiet, "waiting": waiting, "together": together}


func restore_checkpoint(d: Dictionary) -> void:
	if d.is_empty():
		return
	bird.restore_checkpoint(d.bird)
	listener.position = d.walker
	listener.passive = d.passive
	listener.drawn_by_thought = d.get("drawn", false)
	listener.near_end = d.get("near_end", true)
	listener.velocity = Vector3.ZERO
	listener.reset_physics_interpolation()
	thought = d.get("thought", 0.0)
	rescued = d.get("rescued", false) and not Plant.on("harbour_forget_rescue")
	remembered = d.remembered
	spotted = d.spotted
	greeted = d.greeted
	cleared = d.cleared
	horns = d.horns
	quiet = d.quiet
	waiting = d.waiting
	together = d.together
