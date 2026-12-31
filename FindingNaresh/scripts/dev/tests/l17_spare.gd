extends RefCounted
## List 17: the wheel on the back door comes off from wherever you see it, the doors open or shut. Its map: traffic_yard.

var pt: PlayTest
var c: Camper


## A point of the wheel in the world, wherever its door is.
func _at(x: float, y: float, z := 3.17) -> Vector3:
	var hinge: Node3D = c.back_doors.side_of[1.0]
	return hinge.global_transform * (Vector3(0.52 + x, 2.05 + y, z) - c.back_doors.HINGE * Vector3(1, 1, 1))


func _wheel_on() -> void:
	c.tyre_flat = true
	c.spare_available = true
	c.tyre.spare_out = false
	c.tyre.flat_on_back = false
	c.refresh_tyre_visuals()


## All round it: what the hands are offered.
func _round(tag: String, want: String) -> Array:
	var p := pt.p1()
	var good := []
	var bad := []
	var mid := _at(0, 0)
	for far: float in [0.9, 1.5, 2.2]:
		for i in 16:
			var a := TAU * i / 16.0
			var at := mid + Vector3(sin(a), 0, cos(a)) * far
			var l := c._body_root.global_transform.affine_inverse() * at
			if l.x < (0.1 if c.back_doors.open else -0.8) or (l.z < 3.4 and l.x < 1.5) or (l.z < 3.6 and not c.back_doors.open):
				continue          # in the van, or its other door between
			await pt.place_player(p, Vector3(at.x, c.global_position.y + 0.02, at.z), 0.0)
			for d: Vector2 in [Vector2.ZERO, Vector2(0.3, 0), Vector2(-0.3, 0), Vector2(0, 0.3), Vector2(0, -0.3)]:
				await pt.look_at_point(p, _at(d.x, d.y))
				var say := "%.1f m, %d deg (%.1f, %.1f), at %s" % [far, i * 22, l.x, l.z, d]
				if p.prompt_text.contains(want):
					good.append([at, d])
				else:
					bad.append("%s: '%s'" % [say, p.prompt_text])
	for b: String in bad:
		pt.log_line(b)
	pt.check(bad.is_empty() and good.size() >= 20, "%s: '%s' from all of %d looks (%d not)" % [tag, want, good.size() + bad.size(), bad.size()])
	return good


func run(t: PlayTest) -> void:
	pt = t
	c = pt.camper()
	c.parking_brake = true
	var p := pt.p1()
	await pt.wait(1.0)
	for on: bool in [false, true]:
		var tag := "doors open" if on else "doors shut"
		c.back_doors.set_open(on, true)
		_wheel_on()
		await pt.wait(0.3)
		var good := await _round(tag, "Take the spare wheel")
		# really taken, from three of the places far apart
		for k in 3:
			if good.is_empty():
				break
			var g: Array = good[(good.size() - 1) * k / 2]
			_wheel_on()
			await pt.place_player(p, Vector3((g[0] as Vector3).x, c.global_position.y + 0.02, (g[0] as Vector3).z), 0.0)
			await pt.look_at_point(p, _at((g[1] as Vector2).x, (g[1] as Vector2).y))
			if k == 1:
				await pt.shot("l17_spare_%s" % ("open" if on else "shut"))
			await pt.tap(KEY_E)
			await pt.wait(0.3)
			pt.check(p.held is SpareWheel and c.tyre.spare_out, "%s: in the hands (%d)" % [tag, k])
			var w := p.held
			p.drop_held()
			if w != null:
				w.queue_free()
			await pt.wait(0.1)
		_wheel_on()
		c.spare_available = false
		c.tyre.flat_on_back = true
		c.refresh_tyre_visuals()
		await _round(tag, "Take the old flat")
		# and hung there
		c.tyre.flat_on_back = false
		c.tyre.spare_out = true
		c.refresh_tyre_visuals()
		var f := SpareWheel.make_flat()
		pt.boot.world.add_child(f)
		f.global_position = p.global_position + Vector3.UP
		p.pick_up(f)
		await pt.wait(0.3)
		await _round(tag, "Hold to hang the old flat")
		p.drop_held()
		f.queue_free()
		await pt.wait(0.1)
		_wheel_on()
		# lower down it is still the door
		await pt.place_player(p, _at(0, 0) + c.global_basis.z * 1.3 - Vector3.UP * (_at(0, 0).y - c.global_position.y), 0.0)
		await pt.look_at_point(p, _at(-0.1, -0.85, 2.96))
		pt.check(p.prompt_text.contains("the back doors"), "%s: below the wheel, the doors ('%s')" % [tag, p.prompt_text])
	c.back_doors.set_open(false, true)
	c.tyre.flat_on_back = false
	c.tyre_flat = false
	c.spare_available = true
	c.refresh_tyre_visuals()
