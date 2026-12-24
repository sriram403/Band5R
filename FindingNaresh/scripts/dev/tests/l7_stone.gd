extends RefCounted

## The town station: the stones and what they are for are seen from the van, one is picked up, thrown, the way in is open.


func _sees(pt: PlayTest, p: PlayerRig, t: TownFuel, rock: Node3D) -> bool:
	var q := PhysicsRayQueryParameters3D.create(p.head.global_position, rock.global_position + Vector3.UP * 0.05, 1 | 8 | Carryable.LAYER)
	q.exclude = [p.get_rid(), pt.p2().get_rid()]
	var hit := t.get_world_3d().direct_space_state.intersect_ray(q)
	return not hit.is_empty() and hit["collider"] == rock


func run(pt: PlayTest) -> void:
	var p := pt.p1()
	await pt.fresh_hands()
	var t := pt.boot.world.get_node("TownFuel") as TownFuel
	var rock: Carryable = t.rocks[0]
	var pane: TownFuel.Pane = t._panes[TownFuel.COUNTER_PANE]
	await pt.place_player(p, pt._on_ground(t.to_global(Vector3(0.6, 0, 9.0))), 0.0)
	await pt.look_at_point(p, t.to_global(Vector3(2.3, 1.0, TownFuel.FRONT)))
	await pt.wait(1.0)
	for i in t.rocks.size():
		var at := t.to_local(t.rocks[i].global_position)
		pt.log_line("stone %d at %s" % [i, at])
		if i < 3:
			pt.check(at.y > 0.10 and at.y < 0.22, "stone %d lies on the forecourt, not in it (%.2f)" % [i, at.y])
	pt.check(_sees(pt, p, t, rock), "from the van the first stone is in clear sight")
	pt.check(not t.broken and not pane.gone, "the glass is still in")
	await pt.shot("l7_stone_1_van")
	await pt._key_walk(p, t.to_global(Vector3(0.3, 0, -0.6)))      # between the pump islands
	pt.check(await pt._key_walk(p, t.to_global(Vector3(2.6, 0, -1.2))), "P1 walks to the shop")
	await pt.look_at_point(p, t.to_global(Vector3(2.5, 0.8, TownFuel.FRONT)))
	await pt.wait(0.3)
	await pt.shot("l7_stone_2_shop")
	pt.check(await pt._key_walk(p, t.to_global(Vector3(2.7, 0, -3.3))), "P1 walks to the stone")
	await pt.look_at_point(p, rock.global_position)
	await pt.wait(0.3)
	pt.log_line("at the stone: '%s'" % p.prompt_text)
	pt.check(p.prompt_text.contains("Pick up"), "the stone offers itself")
	await pt.shot("l7_stone_3_pick")
	await pt.tap(KEY_E)
	pt.check(p.held == rock, "it is in the hand")
	await pt._key_walk(p, t.to_global(Vector3(2.5, 0, -4.3)))
	await pt.look_at_point(p, t.window_point())
	await pt.wait(0.6)
	pt.log_line("at the glass: '%s'" % p.prompt_text)
	pt.check(p.prompt_text.contains("Throw it through the glass"), "at the glass the stone says what to do")
	await pt.shot("l7_stone_4_aim")
	await pt.tap(KEY_E)
	await pt.wait(0.25)
	await pt.shot("l7_stone_5_smash")
	await pt.wait(0.9)
	pt.check(p.held == null and pane.gone and t.broken, "one throw and the glass is out")
	await pt.place_player(p, pt._on_ground(t.to_global(Vector3(2.31, 0, -5.2))), 0.0)
	await pt.look_at_point(p, t.to_global(Vector3(2.31, 1.3, -9.0)))
	await pt.shot("l7_stone_6_open")
	pt.key(KEY_W, true)
	for k in 5:
		await pt.tap(KEY_SPACE)
		await pt.wait(0.45)
	pt.key(KEY_W, false)
	await pt.wait(0.2)
	pt.check(t._is_inside(p), "P1 climbs in through the window")
	# an untouched pane: first it cracks, then it breaks
	t.hit_window(6.0, 0)
	pt.check(t._panes[0].hits == 1 and not t._panes[0].gone, "a whole pane cracks first")
	await pt.wait(0.3)
	t.hit_window(6.0, 0)
	pt.check(t._panes[0].gone, "then it breaks")
