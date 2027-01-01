extends RefCounted
## The mountain answers a whistle and a horn twice, and nowhere else.  (Sound only: how it sounds is for ears.)

func run(pt) -> void:
	var e: MountainEcho = pt.boot.world.get_node("MountainEcho")
	var lane: Route = pt.boot.builder.network.road("home_lane")
	var p: PlayerRig = pt.p1()
	var up := Vector3(Mountain.LOOKOUT.x, 0, Mountain.LOOKOUT.y)
	up.y = Landscape.ground(up.x, up.z) + 0.4
	await pt.place_player(p, up, PI)
	await pt.wait(0.3)
	await pt.tap(KEY_Q)
	await pt.wait(3.5)
	pt.check(e.answered == 2, "a whistle on the lookout comes back twice (%d)" % e.answered)
	await pt.van_to(lane.point(900))
	e.answered = 0
	pt.camper().attack.honk_for(0.6)
	await pt.wait(4.5)
	pt.check(e.answered == 2, "the van's horn comes back twice (%d)" % e.answered)
	await pt.place_player(p, lane.point(300) + lane.right(300) * 7.0 + Vector3.UP * 0.4, 0.0)
	e.answered = 0
	await pt.wait(3.0)
	await pt.tap(KEY_Q)
	await pt.wait(3.5)
	pt.check(e.answered == 0, "no echo down on the flat (%d)" % e.answered)
