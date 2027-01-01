extends RefCounted
## Where one tick of a test goes (nothing drawn): the whole tick by the PC's clock, then the engine alone, then each script.
## SPEED_AT=town: in the town's traffic instead of at the start.

var pt: PlayTest


func _tick(n := 90) -> float:
	await pt.get_tree().physics_frame
	var t := Time.get_ticks_usec()
	for k in n:
		await pt.get_tree().physics_frame
	return (Time.get_ticks_usec() - t) / 1000.0 / n


func _all(n: Node, out: Array) -> void:
	out.append(n)
	for c in n.get_children(true):
		_all(c, out)


func _groups() -> Dictionary:
	var all := []
	_all(pt.boot, all)
	var g := {}
	for n: Node in all:
		if n == pt or n == pt.boot or n.get_script() == null or not (n.is_processing() or n.is_physics_processing()):
			continue
		var k := String(n.get_script().resource_path).get_file()
		if not g.has(k): g[k] = []
		g[k].append([n, n.is_physics_processing(), n.is_processing()])
	return g


func run(p: PlayTest) -> void:
	pt = p
	await pt.wait(1.0)
	var base := await _tick(150)
	pt.log_line("SPEED a tick %.2f ms; monitors: physics %.2f, process %.2f, navigation %.2f; %d awake, %d pairs, %d nodes" % [base,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.TIME_NAVIGATION_PROCESS) * 1000.0,
		int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)), int(Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS)),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])
	var g := _groups()
	var rows := []
	for k: String in g:
		for e in g[k]:
			e[0].set_physics_process(false); e[0].set_process(false)
		var without := await _tick(40)
		for e in g[k]:
			if is_instance_valid(e[0]):
				e[0].set_physics_process(e[1]); e[0].set_process(e[2])
		rows.append([without, k, g[k].size()])
	var again := await _tick(90)
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	pt.log_line("SPEED again all on: %.2f ms" % again)
	for r in rows.slice(0, 22):
		pt.log_line("SPEED   without %s (%d): %.2f ms, saves %.2f" % [r[1], r[2], r[0], (base + again) * 0.5 - r[0]])
	for k: String in g:
		for e in g[k]:
			if is_instance_valid(e[0]):
				e[0].set_physics_process(false); e[0].set_process(false)
	pt.log_line("SPEED no script but Boot: %.2f ms" % await _tick(90))
	pt.boot.set_physics_process(false); pt.boot.set_process(false)
	pt.log_line("SPEED no script at all: %.2f ms" % await _tick(90))
	PhysicsServer3D.set_active(false)
	pt.log_line("SPEED physics off as well: %.2f ms" % await _tick(90))
	PhysicsServer3D.set_active(true)
	pt.boot.world.visible = false
	pt.log_line("SPEED world hidden: %.2f ms" % await _tick(90))
	pt.check(true, "measured")
