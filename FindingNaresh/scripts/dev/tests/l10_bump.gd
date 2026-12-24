extends RefCounted
## Is the ground anywhere above the road? (a truck's wheels were 0.6 m under it at sample 592 of the home road)


func run(pt: PlayTest) -> void:
	var sp: PhysicsDirectSpaceState3D = pt.camper().get_world_3d().direct_space_state
	for nm: String in ["home_lane"]:
		var r: Route = pt.boot.builder.network.road(nm)
		var bad := 0
		for i in r.point_count():
			for s: float in [-2.4, 0.0, 2.4]:
				var p := r.point(i) + r.right(i) * s
				var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.5, p + Vector3.DOWN * 2.0, 1)
				var h: Dictionary = sp.intersect_ray(q)
				if not h.is_empty() and h["collider"].name == "Terrain" and h["position"].y - p.y > 0.15:
					bad += 1
					if bad < 40:
						pt.log_line("bump %s %d side %.1f: ground %.2f m over the road, map says %.2f, at %s" % [nm, i, s, h["position"].y - p.y, Landscape.ground(p.x, p.z) - p.y, p])
		pt.check(bad == 0, "%s: the ground never covers the road (%d places)" % [nm, bad])
