extends RefCounted

## List 14, 30 and 31: the stone, and the frozen pump that answers. The road past the station: l14_crossing.

var pt: PlayTest
var p: PlayerRig
var t: TownFuel


func run(test: PlayTest) -> void:
	pt = test
	p = pt.p1()
	await pt.fresh_hands()
	t = pt.boot.world.get_node("TownFuel")
	await _stone()
	await _pump()


func _stand(local: Vector3, look: Vector3) -> void:
	await pt.place_player(p, pt._on_ground(t.to_global(local)), t.global_rotation.y)
	await pt.look_at_point(p, t.to_global(look))
	await pt.wait(0.4)


func _stone() -> void:
	pt.check(t.rocks.size() >= 9, "stones lie about the shop (%d)" % t.rocks.size())
	await _stand(Vector3(3.2, 0, -2.9), Vector3(3.0, 0.1, -5.0))
	await pt.shot("l14_stone")
	var lump := t.rocks[0].get_node("Lump") as MeshInstance3D
	pt.check(lump.mesh.get_surface_count() == 2, "a stone with snow on it")


func _pump() -> void:
	await _stand(Vector3(3.1, 0, 4.4), Vector3(3.05, 1.1, 1.5))
	await pt.shot("l14_pump")
	await _stand(Vector3(1.6, 0, 2.7), Vector3(2.55, 1.15, 1.5))
	pt.log_line("at the pump: '%s'" % p.prompt_text)
	pt.check(p.prompt_text.contains("nozzle"), "the pump offers itself")
	var hand := t.find_child("Nozzle3", true, false) as Node3D
	var home := hand.position
	for k in 2:
		await pt.tap(KEY_E)
		var moved := 0.0
		for f in 12:
			await pt.physics_frames(1)
			moved = maxf(moved, hand.position.distance_to(home))
		await pt.wait(1.6)
		pt.check(moved > 0.003 and hand.position.distance_to(home) < 0.002, "pull %d: it rattles and stays on (%.3f m)" % [k + 1, moved])
	await pt.shot("l14_pump_used")
	pt.check(hand.get_node_or_null("LooseIcicle") == null, "the second pull breaks the icicle off")
