extends RefCounted
## List 13, 10 and 28: a door opens whatever is in the hands, carried things give way to frames, leaves and the van, and
## a throw leaves at once and lands where one looks. Everything with the real keys (E, G, W) and the pad's.

const KINDS := {"tape": "TapeRoll", "batteries": "BatteryPack", "coolant jug": "CoolantJug", "fuel can": "FuelCan", "wheel brace": "WheelBrace",
	"jack": "Jack", "flare gun": "FlareGun", "brake box": "BrakeBox", "rock": "Rock", "snowball": "Snowball"}
const BIG := {"spare wheel": "SpareWheel", "crate": "Crate", "cardboard box": "CardboardBox", "fuel drum": "FuelDrum"}

var pt: PlayTest
var house: HouseInterior
var p: PlayerRig


func run(t: PlayTest) -> void:
	pt = t
	p = pt.p1()
	house = pt.boot.world.get_node("P2Home") as HouseInterior
	pt.log_line("faults put back on purpose: %s" % [Plant.all()])
	var mood := pt.get_tree().get_first_node_in_group("mood") as Mood
	var mood_was := mood.value
	await pt.fresh_hands()
	await pt.reset_camper(60)
	pt.camper().set_parking_brake(true)
	if _part("cars"):
		await _cars()
	(pt.boot.builder.traffic as Traffic).density = 0.0      # a car put away has no body
	for row: Array in [["throws", _throws], ["doors", _doors], ["van", _van_doors], ["through", _through], ["wall", _wall], ["glass", _glass]]:
		if _part(row[0]):
			await (row[1] as Callable).call()
	(pt.boot.builder.traffic as Traffic).density = 1.0
	# standing on the coast road greyed the day, and with it went the cars of the test after this one (l12_waiting)
	mood.set_now(mood_was)


## ARGS="--hands=wall,glass" runs these parts only.
func _part(name: String) -> bool:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--hands="):
			return name in a.get_slice("=", 1).split(",")
	return true


func _make(k: String, at: Vector3) -> Carryable:
	var it: Carryable = (load("res://scripts/items/%s.gd" % (KINDS.get(k, BIG.get(k)))) as GDScript).call("create") if k == "rock" \
		else (load("res://scripts/items/%s.gd" % (KINDS.get(k, BIG.get(k)))) as GDScript).new()
	pt.boot.world.add_child(it)
	it.global_position = at
	return it


func _give(k: String) -> Carryable:
	if p.held != null:
		var was := p.held
		p.drop_held()
		was.queue_free()
	var it := _make(k, p.head.global_position - p.head.global_basis.z * 0.8)
	p.pick_up(it)
	await pt.wait(0.8)
	return it


func _ground(at: Vector3) -> Vector3:
	return Vector3(at.x, Landscape.ground(at.x, at.z) + 0.05, at.z)


# --- throwing ------------------------------------------------------------------

## Press to flight, speed, and how far beside the middle of the view it meets a board 5, 10 and 20 m off.
func _throws() -> void:
	for on_pad: bool in [false, true]:
		if on_pad:
			await pt.p2_pad()
			p = pt.p2()
			await pt.place_player(pt.p1(), pt.boot.builder.route.point(66) + Vector3.UP * 0.2, 0.0)
		for k: String in (["snowball"] if on_pad else ["snowball", "tape", "wheel brace", "rock", "jack"]):
			for m: float in [5.0, 10.0, 20.0]:
				if m > {"snowball": 20.0, "tape": 20.0, "wheel brace": 10.0, "rock": 5.0, "jack": 5.0}[k]:
					continue
				await _throw_at_board(k, m, on_pad)
	p = pt.p1()


func _throw_at_board(k: String, m: float, on_pad: bool) -> void:
	var r: Route = pt.boot.builder.route
	var from := r.point(75) + Vector3.UP * 0.1
	var to := r.point(110) - from
	to.y = 0.0
	to = to.normalized()
	await pt.place_player(p, from, atan2(-to.x, -to.z))
	var it := await _give(k)
	var mid := p.head.global_position + to * m
	var board := Build.solid_box(Vector3(5, 5, 0.1), ToonMat.make(Color.WHITE), mid, Vector3.ZERO, "Board")
	pt.boot.world.add_child(board)
	board.look_at_from_position(mid, mid + to)
	await pt.look_at_point(p, mid)
	await pt.wait(0.3)
	var hit := [Vector3.INF]
	it.body_entered.connect(func(b): if b == board and hit[0] == Vector3.INF: hit[0] = it.global_position)
	if on_pad:
		pt.pad_button(JOY_BUTTON_RIGHT_SHOULDER, true)
	else:
		pt.key(KEY_G, true)
	var pressed := Time.get_ticks_usec()
	var left := -1
	var frame := Engine.get_process_frames()
	var frames := 99
	var ms := 0.0
	var fastest := 0.0
	var n := 0
	while hit[0] == Vector3.INF and n < 180 and is_instance_valid(it):
		await pt.get_tree().physics_frame
		n += 1
		if is_instance_valid(it):
			fastest = maxf(fastest, it.linear_velocity.length())
			if left < 0 and p.held == null:
				left = n
				frames = Engine.get_process_frames() - frame
				ms = (Time.get_ticks_usec() - pressed) / 1000.0
				if m == 10.0 and not on_pad:
					pt.shot("l13_throw_" + k.replace(" ", ""))
	if on_pad:
		pt.pad_button(JOY_BUTTON_RIGHT_SHOULDER, false)
	else:
		pt.key(KEY_G, false)
	var off := INF if hit[0] == Vector3.INF else ((hit[0] as Vector3) - mid - to * ((hit[0] as Vector3) - mid).dot(to)).length()
	pt.log_line("THROW %s%s %d m: left the hand after %d ticks, %d drawn frames (%.0f ms), %.1f m/s, met the board after %d ticks, %.2f m off the middle" % [k, " (pad)" if on_pad else "", m, left, frames, ms, fastest, n, off])
	# the keys are read once a drawn frame: on a busy PC that is several ticks. On a fast one several frames fit into the
	# 2 ticks (1/30 s) a throw takes, so either measure will do (Dec 29: 3 and 4 frames in 2 ticks failed)
	pt.check(left >= 0 and (frames <= 2 or left <= 2), "%s: thrown within 2 drawn frames or 2 ticks of the press (%d, %d ticks)" % [k, frames, left])
	pt.check(off < 0.35, "%s at %d m lands where one looks (%.2f m off)" % [k, m, off])
	board.queue_free()
	if is_instance_valid(it):
		it.queue_free()
	await pt.physics_frames(5)


## A car driving past at 9 m/s: the view's middle on the car itself as the ball is thrown, 5, 10 and 20 m off.
func _cars() -> void:
	var lane: Route = pt.boot.builder.network.road("home_lane")
	var traffic: Traffic = pt.boot.builder.traffic
	traffic.flow = false
	for m: float in [5.0, 10.0, 20.0]:
		var got := 0
		for k in 4:
			for e in traffic.entries:
				(e["car"] as TrafficCar).put_away(traffic.turnings["home"], 300.0)
			var car: TrafficCar = traffic.entries[0]["car"]
			car.spite = null
			car.mood = null
			car.wreck = TrafficCar.Wreck.NONE
			car.mind = TrafficCar.Mind.PASSIVE
			var w := house.to_global(Vector3(SnowYard.WALL_X.y, 0, SnowYard.WALL_Z))
			var at := float(lane.nearest(w.x, w.z)["index"])
			car.enter_lane(at - 14.0 / Route.SAMPLE_SPACING, 1, null, null)
			car.speed = 9.0
			car.cruise = 9.0
			await pt.physics_frames(3)
			# beside the lane, square to it, where the car will be in a second
			var ahead := car._pos + car._heading * 9.0
			var side := car._heading.cross(Vector3.UP).normalized() * (1.0 if k % 2 == 0 else -1.0)
			var stand := ahead + side * m
			await pt.place_player(p, _ground(stand), 0.0)
			var ball := await _give("snowball") as Snowball
			var space: PhysicsDirectSpaceState3D = pt.boot.world.get_world_3d().direct_space_state
			var q := PhysicsRayQueryParameters3D.create(p.head.global_position, car._pos + Vector3.UP * 0.8, 1, [p.get_rid()])
			var see: Dictionary = space.intersect_ray(q)
			await pt.look_at_point(p, car._pos + car._heading * car.speed * 5.0 / 60.0 + Vector3.UP * 0.8)
			pt.key(KEY_G, true)
			var hit := false
			for i in 120:
				await pt.get_tree().physics_frame
				if not is_instance_valid(ball) or ball._burst:
					hit = is_instance_valid(ball) and ball.struck == car
					break
				if i == 4:
					pt.key(KEY_G, false)
			pt.key(KEY_G, false)
			if see.is_empty() or see["collider"] != car:
				pt.log_line("CAR %d m, try %d: something stands between (%s)" % [m, k, see.get("collider")])
			got += int(hit or car.get_children().any(func(c: Node) -> bool: return c.has_meta("snow_splat")))
			for c in car.get_children():
				if c.has_meta("snow_splat"):
					c.queue_free()
			await pt.physics_frames(3)
		pt.log_line("CAR %d m: %d of 4 hit" % [m, got])
		pt.check(got >= 3, "snowballs thrown straight at a car driving past at 9 m/s, %d m off: %d of 4 hit" % [m, got])
	traffic.flow = true


# --- doors ---------------------------------------------------------------------

## [what, handle zone, is it open?]: the doors of the opening
func _all_doors() -> Array:
	var out := []
	out.append(["front door", house.get_node("FrontDoor/Handle"), func(): return house.front_open])
	out.append(["shed door", house.get_node("ShedDoor/Handle"), func(): return house.shed_open])
	return out


func _face(zone: Node3D, d: float, way: float) -> void:
	var mid: Vector3 = (zone.get_child(0) as Node3D).global_position
	var n := zone.global_basis.z.normalized() * way
	var at := mid + n * d
	at.y = mid.y - 1.0
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.8, at + Vector3.DOWN * 2.0, 1)
	var hit := p.get_world_3d().direct_space_state.intersect_ray(q)
	await pt.place_player(p, hit["position"] + Vector3.UP * 0.03 if not hit.is_empty() else _ground(at), 0.0)
	await pt.look_at_point(p, mid + Vector3.DOWN * 0.1)
	await pt.wait(0.15)


func _doors() -> void:
	for d: Array in _all_doors():
		var zone := d[1] as Node3D
		for k: String in KINDS.keys() + BIG.keys():
			await _face(zone, 1.3, 1.0)
			var it := await _give(k)
			var was: bool = d[2].call()
			await _face(zone, 1.3, 1.0)
			var said := p.prompt_text.replace("\n", " / ")
			await pt.tap(KEY_E)
			await pt.wait(0.9)
			pt.check(d[2].call() != was and p.held == it, "%s with the %s in hand: E moves the door, it stays in hand ('%s')" % [d[0], k, said])
			if k in ["tape", "spare wheel"]:
				await pt.shot("l13_door_%s_%s" % [String(d[0]).replace(" ", ""), k.replace(" ", "")])
			if d[2].call() != was:
				zone.get_meta("callback").call(p)
				await pt.wait(0.9)
		pt.log_line("door done: %s" % d[0])


func _van_doors() -> void:
	var c := pt.camper()
	for k: String in ["tape", "fuel can", "brake box", "spare wheel"]:
		await pt.place_player(p, c.to_global(Vector3(-2.4, -0.5, -1.8)), 0.0)
		var it := await _give(k)
		await pt.place_player(p, _ground(c.to_global(Vector3(-2.4, 0, -1.8))), 0.0)
		await pt.look_at_point(p, c._body_root.to_global(Vector3(-1.27, 1.74, -1.8)))
		await pt.wait(0.2)
		var said := p.prompt_text
		await pt.tap(KEY_E)
		await pt.wait(0.4)
		pt.check(p.seat != null, "the van's cab door opens with the %s in hand ('%s')" % [k, said])
		pt.check(is_instance_valid(it) and it.global_position.distance_to(c.global_position) < 5.0, "  the %s is still with the van (%s)" % [k, it.stowed_in])
		if p.seat != null:
			p.force_exit = true
			await pt.wait(0.3)
		if it.stowed_in != null:
			it.unstow()
		it.queue_free()
		p.held = null
		await pt.physics_frames(3)


# --- giving way ----------------------------------------------------------------

func _seen_from_body(it: Carryable) -> bool:
	var q := PhysicsRayQueryParameters3D.create(p.global_position + Vector3.UP * 0.9, it.global_position, 1 | 8, [p.get_rid(), it.get_rid()])
	return p.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## In and out of the front door, looking askew as one does, with everything big.
func _through() -> void:
	house.front_open = true
	house._show_doors(true)
	for k: String in ["fuel can", "brake box", "crate", "spare wheel", "cardboard box", "fuel drum"]:
		for look: float in [0.0, 35.0, -35.0, 80.0]:
			for way: float in [1.0, -1.0]:
				var a := house.to_global(Vector3(0, 0.1, 4.02 + way * 1.7))
				var b := house.to_global(Vector3(0, 0.1, 4.02 - way * 1.5))
				var go := b - a
				await pt.place_player(p, a, atan2(-go.x, -go.z))
				var it := await _give(k)
				p.yaw += deg_to_rad(look)
				await pt.wait(0.3)
				var farthest := 0.0          # m from the bearer's middle: it never shoots off
				var fastest := 0.0
				var behind := 0
				var i := 0
				var limit := 600 if k == "fuel drum" else 240
				while i < limit and house.to_local(p.global_position).z * way > (4.02 * way - 1.2):
					# steer for the middle of the opening with W A S D, whichever way the eyes point
					var wish := (b - p.global_position).rotated(Vector3.UP, -p.yaw)
					pt.key(KEY_W, wish.z < -0.2)
					pt.key(KEY_S, wish.z > 0.2)
					pt.key(KEY_A, wish.x < -0.2)
					pt.key(KEY_D, wish.x > 0.2)
					await pt.get_tree().physics_frame
					i += 1
					farthest = maxf(farthest, it.global_position.distance_to(p.global_position + Vector3.UP * 0.9))
					fastest = maxf(fastest, it.linear_velocity.length())
					if not _seen_from_body(it):
						behind += 1
				if i >= limit:
					var by := []
					for h in p.get_slide_collision_count():
						by.append(str((p.get_slide_collision(h).get_collider() as Node).get_path()).right(60))
					pt.log_line("STUCK at %s of the house, wants %s, touches %s, held layer %d" % [house.to_local(p.global_position), house.to_local(b), by, it.collision_layer])
				for key: Key in [KEY_W, KEY_A, KEY_S, KEY_D]:
					pt.key(key, false)
				pt.check(i < limit and p.held == it and behind <= 6 and farthest < (2.0 if it.two_handed else 1.5), "%s through the front door %s, looking %d deg aside: %s in %.1f s, held %s, behind a wall %d ticks, at most %.1f m from the body, fastest %.1f m/s" % [
					k, "in" if way > 0.0 else "out", look, "through" if i < limit else "STUCK", i / 60.0, p.held == it, behind, farthest, fastest])
		if k == "crate":
			await pt.shot("l13_through_crate")


## Nose against the house wall and round on the spot: it comes in to the body, never to the other side, and put down
## there it stays by the feet.
func _wall() -> void:
	for k: String in ["fuel can", "crate", "spare wheel", "brake box", "tape"]:
		await pt.place_player(p, house.to_global(Vector3(1.0, 0.1, -4.6)), house.global_rotation.y + PI)      # the back wall has no window there
		var it := await _give(k)
		var behind := 0
		var fastest := 0.0
		for i in 120:
			p.yaw += deg_to_rad(6.0)
			pt.key(KEY_W, i % 40 < 20)
			await pt.get_tree().physics_frame
			behind += int(not _seen_from_body(it))
			fastest = maxf(fastest, it.linear_velocity.length())
			if it.linear_velocity.length() > 12.0:
				pt.log_line("%s tick %d: %.1f m/s, turned %d deg, arm drawn to %.2f, hip %.2f, bearer %.1f m/s" % [k, i, it.linear_velocity.length(), i * 6 % 360, it._draw, it._hip, p.get_real_velocity().length()])
		pt.key(KEY_W, false)
		p.yaw = house.global_rotation.y + PI
		await pt.wait(0.4)
		if k in ["fuel can", "crate"]:
			await pt.shot("l13_wall_" + k.replace(" ", ""))
		pt.check(p.held == it and behind <= 6, "%s turned round against the wall: held %s, behind it %d of 120 ticks, fastest %.1f m/s" % [k, p.held == it, behind, fastest])
		pt.check(fastest < 16.0, "  and is drawn in, not flung (%.1f m/s)" % fastest)      # 30 to 33 before it felt ahead
		if k == "crate":
			var t0 := Time.get_ticks_usec()
			for i in 200:
				it._room_at(p, p.head.global_position + Vector3.DOWN * 0.5, 0.3)
			var each := (Time.get_ticks_usec() - t0) / 200.0
			pt.log_line("feeling out the room once: %.0f us, %d times a tick" % [each, Carryable.LOOK_ROUND.size() * 2 + 3])
			pt.check(each * (Carryable.LOOK_ROUND.size() * 2 + 3) < 1500.0, "  and costs little (%.2f ms a tick)" % (each * (Carryable.LOOK_ROUND.size() * 2 + 3) / 1000.0))
		p.pitch = 0.6                       # looks up at the sky: E puts it down
		await pt.wait(0.2)
		p.drop_held()
		var top := 0.0
		for i in 60:
			await pt.get_tree().physics_frame
			top = maxf(top, it.linear_velocity.length())
		var to := it.global_position - p.global_position
		pt.check(Vector2(to.x, to.z).length() < 1.6 and top < 7.0 and absf(to.y) < 1.0, "  put down there it lies by the feet (%.1f m off, fastest %.1f m/s)" % [to.length(), top])
		it.queue_free()
		await pt.physics_frames(3)


## The user's favourite: something heavy through the shop window. Thrown it goes through at once, tape only pats it, and
## the box of discs carried into it at a run knocks on it as it did.
func _glass() -> void:
	var t := pt.boot.world.get_node("TownFuel") as TownFuel
	var k := 0
	for row: Array in [["tape", false], ["brake box", true], ["jack", true], ["spare wheel", true]]:
		var pane: TownFuel.Pane = t._panes[k]
		var mid := t.to_global(Vector3(pane.x, 1.5, TownFuel.FRONT))
		await pt.place_player(p, pt._on_ground(t.to_global(Vector3(pane.x, 0, TownFuel.FRONT + 2.0))), t.global_rotation.y)
		var it := await _give(row[0])
		await pt.look_at_point(p, mid)
		await pt.wait(0.3)
		await pt.tap(KEY_G)
		await pt.wait(0.15)
		if row[0] == "brake box":
			await pt.shot("l13_glass")
		await pt.wait(0.8)
		pt.check(p.held == null and pane.gone == row[1], "the %s thrown at the shop window: %s" % [row[0], "through it" if pane.gone else "the glass holds"])
		it.queue_free()
		await pt.physics_frames(3)
		if row[1]:
			k += 1
	var last: TownFuel.Pane = t._panes[k]
	await pt.place_player(p, pt._on_ground(t.to_global(Vector3(last.x, 0, TownFuel.FRONT + 2.6))), t.global_rotation.y)
	var box := await _give("brake box")
	pt.key(KEY_W, true)
	await pt.wait(1.0)
	pt.key(KEY_W, false)
	pt.check(p.held == box and (last.hits > 0 or last.gone), "walked into the glass with it in the arms: it cracks (%d blows, out: %s)" % [last.hits, last.gone])
