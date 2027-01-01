extends Node
## P1's first jobs at home in a new game (List 13): the van stands under its cover, its right front wheel off and that
## corner on the jack. The wheel is the one thing that has to be done; a dripping hose, half a can of petrol and a jug of
## coolant wait on the bench, each under a drawing of what it is for (HomeYard). story.flags["home_start"]: 1 to be laid
## out, 2 being worked on, 3 the wheel is on. (No class_name: preload it.)

const HOME_FUEL := 10.0          ## L in the can: half
const LOW_COOLANT := 0.45        ## what is left in the van
const JUG_L := 2.5               ## L in the jug: enough to fill it up
const FAR := 6.0                 ## m the van can only have been put there, not driven

var boot: Node
var van: Camper
var _tray: Node3D
var _from := Vector3.ZERO
var _t := 0.0


static func begin(b: Node) -> void:
	var tent := b.world.get_node_or_null("Homestead/VanTent") as Node3D
	if tent == null:
		return
	var n: Node = load("res://scripts/world/HomeStart.gd").new()
	n.name = "HomeStart"
	n.boot = b
	n.van = b.camper
	b.world.add_child(n)
	n.lay_out(tent)


func lay_out(tent: Node3D) -> void:
	add_to_group("home_start")
	boot.story.flags["home_start"] = 1
	# no spare on the van (the user, 2027-01-01): a whole wheel waits in P2's winter store
	van.spare_available = false
	van.refresh_tyre_visuals()
	WinterStore.lay_wheel(boot.world)
	van.attack.set_tarp(true)
	van.coolant = LOW_COOLANT
	var dmg := van.get_node("VanDamage")
	dmg.call("_open", 0)
	dmg.set("seep", true)
	var tyre: Variant = van.tyre
	tyre.home_hold = true
	# the bench, in the order things are needed
	var brace: Carryable = tyre.brace
	brace.unstow()
	_put(brace, tent.to_global(HomeYard.ON_BENCH["brace"]), tent.global_basis * Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, -PI * 0.5))
	var tape: Carryable = preload("res://scripts/items/TapeRoll.gd").new()
	tape.name = "HomeTape"
	boot.world.add_child(tape)
	tape.set_state([3, 2])           # begun: this hose and one thing more on the road
	_put(tape, tent.to_global(HomeYard.ON_BENCH["tape"]), tent.global_basis)
	var jug := CoolantJug.new()
	jug.name = "HomeJug"
	jug.litres = JUG_L
	boot.world.add_child(jug)
	_put(jug, tent.to_global(HomeYard.ON_BENCH["jug"]), tent.global_basis * Basis(Vector3.UP, PI * 0.5))
	var can := boot.world.find_child("FuelCan_home_can", true, false) as FuelCan
	if can != null:
		can.litres = HOME_FUEL
		can._update_mass()
		can._refresh_prompt()
		_put(can, tent.to_global(HomeYard.ON_BENCH["can"]), tent.global_basis * Basis(Vector3.UP, PI * 0.5))
	# the wheel leans against the end of the bench
	var wheel := SpareWheel.make_van_wheel()
	wheel.name = "HomeWheel"
	boot.world.add_child(wheel)
	_put(wheel, tent.to_global(HomeYard.WHEEL_AT), tent.global_basis * Basis(Vector3.RIGHT, deg_to_rad(-14.0)))
	# the five nuts in a tin tray by the hub
	_tray = Node3D.new()
	_tray.name = "NutTray"
	add_child(_tray)
	var at := tent.to_global(HomeYard.TRAY_AT)
	at.y = Landscape.ground(at.x, at.z) + 0.06
	_tray.global_transform = Transform3D(tent.global_basis, at)
	_tray.add_child(Build.cyl(0.12, 0.022, ToonMat.make(Color(0.90, 0.90, 0.91), 0.006), Vector3.ZERO, Vector3.ZERO, 18, "Tin"))
	for k in 5:
		var a := TAU * k / 5.0
		var nut := SpareWheel.nut("TrayNut%d" % k)
		nut.position = Vector3(cos(a), 0, sin(a)) * 0.062 + Vector3.UP * 0.03
		nut.rotation_degrees = Vector3(0, rad_to_deg(a) + 20.0, 90 if k % 2 else 0)
		_tray.add_child(nut)


## It lies still until somebody takes it.
func _put(it: Carryable, at: Vector3, turn: Basis) -> void:
	it.freeze = true
	it.global_transform = Transform3D(turn.orthonormalized(), at)
	it.reset_physics_interpolation()


## The van has settled on its four wheels: now the corner goes up and its wheel is off.
func _lift() -> void:
	var tyre: Variant = van.tyre
	van.flat_left = false
	van.tyre_flat = true
	van.refresh_tyre_visuals()
	tyre.place_jack()
	tyre._base_r = Camper.WHEEL_RADIUS
	tyre.nuts.fill(1.0)
	tyre._fall.fill(1.0)
	tyre.nut_by.fill(-1)
	tyre.hub = "empty"
	tyre.raised = 1.0
	tyre._changed()
	_from = van.global_position
	boot.story.flags["home_start"] = 2


func _physics_process(delta: float) -> void:
	var state := int(boot.story.flags.get("home_start", 0))
	var tyre: Variant = van.tyre
	if state == 0 or state == 3:             # a save from before this, or past it
		_over()
		return
	if state == 1:
		_t += delta
		if van.freeze or _t > 6.0:
			_lift()
		return
	if _from == Vector3.ZERO:                # loaded in the middle of it
		_from = van.global_position
	if van.global_position.distance_to(_from) > FAR and tyre.held_at_home():
		make_ready()                         # put somewhere else (the F1 menu, a test)
		return
	if _tray != null:
		var nobodys: bool = tyre.nuts_off() == 5 and tyre.nut_by.max() < 0
		for n in _tray.get_children():
			if n.name != "Tin":
				(n as Node3D).visible = nobodys
	if not van.tyre_flat:
		boot.story.flags["home_start"] = 3
		boot.story.objective_changed.emit()


func _over() -> void:
	van.tyre.home_hold = false
	if _tray != null and int(boot.story.flags.get("home_start", 0)) == 0:
		_tray.queue_free()
		_tray = null
	# the hose drips on for as long as nobody has taped it and the van stands here
	var dmg := van.get_node("VanDamage")
	if not bool(dmg.call("leaking", 0)) or van.linear_velocity.length() > 3.0 or int(boot.story.flags.get("home_start", 0)) == 0:
		dmg.set("seep", false)
		set_physics_process(false)


## Everything done at once: the wheel on, the cover off, the hose whole, the tools on the van.
func make_ready() -> void:
	var tyre: Variant = van.tyre
	tyre.home_hold = false
	van.tyre_flat = false
	van.refresh_tyre_visuals()
	tyre.tools_home()
	van.attack.set_tarp(false)
	van.coolant = 1.0
	van.get_node("VanDamage").call("repair_all")
	var wheel: Node = boot.world.find_child("HomeWheel", true, false)
	if wheel != null:
		for h in (wheel as Carryable).holders.duplicate():
			h.drop_held()
		wheel.queue_free()
	boot.story.flags["home_start"] = 3


## P1's goal while the wheel is off, else "".
static func goal(story: Node) -> String:
	return "Get the van ready: its front wheel is off" if int(story.flags.get("home_start", 3)) < 3 else ""


static func hint(story: Node) -> String:
	return "Under the cover, in the canvas garage. The drawings over the bench show the wheel first, then the rest. Only the wheel has to be done." if int(story.flags.get("home_start", 3)) < 3 else ""
