extends Node3D

# One boat answers each burst of calls. A held button counts once.
var reply := NoiseLoop.new()
var listener := Creature.new()
var calling := false
var echo := 0.0
var horns := 0
var quiet := 0.0
var waiting := 0.0
var thought := 0.0
var remembered := false
var spotted := false
var greeted := false
var cleared := false
var together := false
@onready var port := get_parent() as Node3D
@onready var bench := $"../TogetherSeat" as Node3D
@onready var bird := $"../Kingfisher" as Node3D
@onready var crane := $"../HarbourCrane" as Node3D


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
			listener.passive = false
		if crane.horn.target > 0:
			Hearing.emit(crane.global_position, Hearing.HORN, "crane_horn")
	calling = horn
	echo = maxf(0, echo - dt)
	reply.target = 1.0 if echo > 0 and echo < 0.7 else 0.0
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
		if thought == 0:
			listener.passive = false
	# Call the actual clearance, including on a manual lift.
	if crane.attached == crane.truck and crane.lift >= port.SEAT + 0.08 and not cleared and here.length() < 36:
		cleared = true
		_wave(nz, crane.global_position)
		nz.say("Both pads will fit now! Hold it there!", true)
		return
	if nz.plan_editor >= 0 or nz._bubble_t > 0 or nz.velocity.length() > 0.35 or not nz.plan_steps.is_empty() \
			or crane.rigged or bench.seated_count() > 0:
		waiting = 0
		return
	waiting += dt
	if not greeted and reply.target > 0:
		greeted = true
		_wave(nz, reply.global_position)
		nz.say("He said hello! I think. I only know one word in boat.")
	elif not spotted and here.distance_to(bench.position) < 8 and waiting > 2:
		spotted = true
		_wave(nz, bird.bird.global_position)
		nz.say("Shh. I promised him we wouldn't look.")
	elif crane.driver == null and waiting > 18 and not remembered and listener.passive and absf(here.x) < 8 and absf(here.z) < 32:
		remembered = true
		_wave(nz, listener.global_position)
		nz.say("Remember the one that followed us? The way it tilted its head?")
		_begin_thought()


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
		"thought": thought, "remembered": remembered, "spotted": spotted, "greeted": greeted, "cleared": cleared,
		"horns": horns, "quiet": quiet, "waiting": waiting, "together": together}


func restore_checkpoint(d: Dictionary) -> void:
	if d.is_empty():
		return
	bird.restore_checkpoint(d.bird)
	listener.position = d.walker
	listener.passive = d.passive
	listener.velocity = Vector3.ZERO
	listener.reset_physics_interpolation()
	thought = d.get("thought", 0.0)
	remembered = d.remembered
	spotted = d.spotted
	greeted = d.greeted
	cleared = d.cleared
	horns = d.horns
	quiet = d.quiet
	waiting = d.waiting
	together = d.together
