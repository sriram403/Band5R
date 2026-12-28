extends RefCounted
## Out of P1's garage and down the drive to the lane: nothing laid out there for List 13 may hold the van (2026-12-28).


func run(pt: PlayTest) -> void:
	var c := pt.camper()
	await pt.enter_door(pt.p1(), "driver")
	pt.get_tree().call_group("home_start", "make_ready")
	await pt.wait(1.0)
	if not c.engine_on:
		await pt.tap(KEY_Q)
		await pt.wait(1.0)
	pt.check(c.engine_on, "the van starts")
	c.contact_monitor = true
	c.max_contacts_reported = 12
	var lane: Route = pt.boot.builder.network.road("home_lane")
	pt.log_line("from %s, basis z %s" % [c.global_position, c.global_basis.z])
	var from := lane.nearest(c.global_position.x, c.global_position.z)
	var hits := {}
	var t := 0
	var watch := func() -> bool:
		t += 1
		for b in c.get_colliding_bodies():
			var n := String(b.get_path())
			if not hits.has(n):
				hits[n] = true
				pt.log_line("touches %s at %s" % [n, c.global_position])
		return false
	await pt.drive_until(lane, int(from["index"]) + 30, watch, 60.0)
	pt.log_line("brake %s, gear %d, temp %.0f, engine %s, kmh %.1f, tarp %s, flat %s" % [c.parking_brake, c.gearbox.gear, c.temp, c.engine_on, pt.kmh(), c.attack.tarped, c.tyre_flat])
	await pt.shot("l13_out_seat")
	for car in pt.get_tree().get_nodes_in_group("traffic"):
		if car is Node3D and (car as Node3D).global_position.distance_to(c.global_position) < 40.0:
			pt.log_line("near: %s at %s" % [car.name, (car as Node3D).global_position])
	var near := lane.nearest(c.global_position.x, c.global_position.z)
	pt.check(float(near["dist"]) < 5.0, "it comes out of the garage and onto the lane (%.1f m from it, at %s)" % [float(near["dist"]), c.global_position])
	for w in c.find_children("*", "VehicleWheel3D", true, false):
		var g := (w as VehicleWheel3D).get_contact_body()
		pt.log_line("%s on %s at %s" % [w.name, g.get_path() if g != null else "nothing", w.global_position])
