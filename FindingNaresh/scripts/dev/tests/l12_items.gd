extends RefCounted

## Nothing that can be carried gets lost (List 12): put down in the puddle under a leaking van, on the road, its shoulder and
## the grass, beside the hose, under the van, in the river, through the ground, left far behind. Picked up again with E.

const Tape := preload("res://scripts/items/TapeRoll.gd")
const KINDS := {"tape": "res://scripts/items/TapeRoll.gd", "batteries": "res://scripts/items/BatteryPack.gd", "coolant jug": "res://scripts/items/CoolantJug.gd",
	"fuel can": "res://scripts/items/FuelCan.gd", "wheel brace": "res://scripts/items/WheelBrace.gd", "jack": "res://scripts/items/Jack.gd",
	"flare gun": "res://scripts/items/FlareGun.gd", "brake box": "res://scripts/items/BrakeBox.gd", "spare wheel": "res://scripts/items/SpareWheel.gd",
	"rock": "res://scripts/items/Rock.gd", "crate": "res://scripts/items/Crate.gd", "cardboard box": "res://scripts/items/CardboardBox.gd"}
const SOLID := 1 | 8 | 16

var pt: PlayTest
var c: Camper
var d: Node


func run(t: PlayTest) -> void:
	pt = t
	await pt.fresh_hands()
	pt.boot._on_joy_changed(0, true)      # split screen, Player 2 on the pad
	c = pt.camper()
	d = c.get_node("VanDamage")
	await pt.place_player(pt.p2(), pt.boot.builder.route.point(75) + Vector3.UP * 0.2, 0.0)
	for row: Array in [["road", 0.0], ["shoulder", 4.8], ["grass", 11.0]]:
		await _spot(row[0], row[1])
	d.repair_all()
	await _end_of_reach()
	await _far()
	await _through_ground()
	await _river()
	await _over_the_water()
	await _saved_sunk(true)
	await _saved_sunk(false)
	await _zones_first()
	d.repair_all()


## Puddles under both holes of a standing van `off` metres right of the road's middle.
func _spot(nm: String, off: float) -> void:
	d.repair_all()
	await pt.reset_camper(60)
	c.set_parking_brake(true)
	if off > 0.0:
		var at := c.global_position + c.global_basis.x * off
		at.y = Landscape.ground(at.x, at.z) + 0.9
		c.global_position = at
		c.reset_physics_interpolation()
		await pt.wait(1.5)
	c.coolant = 1.0
	c.fuel = 30.0
	for i in 2:
		d._open(i)
	for i in 5:
		d._break(i)
	await pt.wait(0.4)
	for i in 2:
		d.holes[i].size = 0.84            # as after half a minute's standing
	await pt.wait(0.5)
	for i in 2:
		var h = d.holes[i]
		pt.check(h.puddle >= 0 and h.size > 0.8, "%s: a grown puddle under hole %d (%.2f m)" % [nm, i, h.size])
		if h.puddle < 0:
			continue
		var mid: Vector3 = d._spots.get_instance_transform(h.puddle).origin
		await _tape_by_hand("%s, puddle %d" % [nm, i], mid)
		if nm != "shoulder":
			for k: String in KINDS:
				await _lying(k, mid, "%s, puddle %d" % [nm, i])
	if nm == "road":
		await _under()
	else:
		await _grown_round(nm)


## The whole thing as it happened: the roll in the hand, E over the puddle, E again to have it back.
func _tape_by_hand(what: String, mid: Vector3) -> void:
	var p := pt.p1()
	var out := mid - c.global_position
	out.y = 0.0
	out = (c.global_basis.x if out.dot(c.global_basis.x) > 0.0 else -c.global_basis.x)
	var roll := _make("tape", p.global_position + Vector3.UP)
	await _stand(p, mid + out * 1.15, mid)
	p.pick_up(roll)
	await _stand(p, mid + out * 1.15, mid)
	await pt.wait(0.3)
	if p.current_target != null:            # it would go on the hose: look a little lower and nearer
		await pt.look_at_point(p, mid + out * 0.45)
		await pt.wait(0.2)
	if p.current_target == null:
		await pt.tap(KEY_E)
	else:
		p.drop_held()                       # E is the hose's here; where it falls is what counts
	pt.log_line("%s: put down with %s" % [what, "E" if p.current_target == null else "no key: '%s'" % p.prompt_text])
	await pt.wait(1.2)
	var off := Vector2(roll.global_position.x - mid.x, roll.global_position.z - mid.z).length()
	if off > 0.6:
		roll.global_position = mid + out * 0.35 + Vector3.UP * 0.25
		roll.linear_velocity = Vector3.ZERO
		await pt.wait(1.2)
	_seen(roll, what)
	await _stand(p, roll.global_position + out * 1.0, roll.global_position)
	await pt.wait(0.2)
	pt.log_line("%s: looked at from beside the van: '%s'" % [what, p.prompt_text.replace("\n", " / ")])
	await pt.shot("l12_items_" + what.replace(", ", "_").replace(" ", ""))
	await pt.tap(KEY_E)
	await pt.wait(0.3)
	pt.check(p.held == roll, "%s: E picks the tape up" % what)
	p.drop_held()
	roll.queue_free()
	await pt.physics_frames(2)


## The roll lies there first, the puddle grows round it.
func _grown_round(nm: String) -> void:
	d.repair_all()
	var at: Vector3 = c._body_root.global_transform * (d.holes[0].at as Vector3)
	at.y = Landscape.ground(at.x, at.z) + 0.3
	var roll := _make("tape", at)
	await pt.wait(2.0)
	d._open(0)
	await pt.wait(0.4)
	d.holes[0].size = 0.84
	await pt.wait(2.5)
	_seen(roll, nm + ", the puddle grown round it")
	roll.queue_free()


## Each kind put down in the puddle: seen, and offered from every side it can be seen from.
func _lying(k: String, mid: Vector3, where: String) -> void:
	var it := _make(k, mid + Vector3.UP * 0.5)
	await pt.wait(1.2)
	if k in ["tape", "batteries"]:
		_seen(it, where + ", " + k)
	var r := await _round(it, k == "tape")
	pt.check(r[0] > 0 and r[1] == r[0], "%s: the %s is offered from %d of the %d places it is seen from%s" % [where, k, r[1], r[0], r[2]])
	it.queue_free()
	await pt.physics_frames(2)


## Stands round it, up and crouched, wherever nothing solid is between: [seen from, offered from, what it said instead].
func _round(it: Carryable, crouched: bool) -> Array:
	var p := pt.p1()
	var clear := 0
	var got := 0
	var said := {}
	for low in ([false, true] if crouched else [false]):
		if low:
			pt.key(KEY_CTRL, true)
		for k in 8:
			var way := Vector3(0, 0, 1.4).rotated(Vector3.UP, c.global_rotation.y + k * TAU / 8.0)
			var at := it.global_position + way
			if _in_van(at):
				continue
			var aim := _middle(it)
			await _stand(p, at, aim)
			if low:
				await pt.wait(0.25)
				await pt.look_at_point(p, aim)
			var q := PhysicsRayQueryParameters3D.create(p.head.global_position, p.head.global_position + (aim - p.head.global_position).normalized() * PlayerRig.INTERACT_RANGE, SOLID, [p.get_rid()])
			var hit := p.get_world_3d().direct_space_state.intersect_ray(q)
			if hit.is_empty() or hit["collider"] != it:
				continue
			clear += 1
			if p.current_target == it:
				got += 1
			else:
				said[p.prompt_text] = true
		if low:
			pt.key(KEY_CTRL, false)
			await pt.wait(0.2)
	return [clear, got, "" if said.is_empty() else ", instead: " + str(said.keys())]


## Under the van, right in its middle and by every wheel: somebody crouched beside it reaches it.
func _under() -> void:
	var p := pt.p1()
	for at: Vector3 in [Vector3(0, 0, 0), Vector3(0, 0, -2.4), Vector3(0, 0, 2.4), Vector3(-0.9, 0, -1.2), Vector3(0.9, 0, 1.2)]:
		var w := c.global_transform * at
		w.y = Landscape.ground(w.x, w.z) + 0.2
		var roll := _make("tape", w)
		await pt.wait(1.0)
		pt.key(KEY_CTRL, true)
		var ok := false
		var said := ""
		for s: Vector3 in [Vector3(-2.1, 0, at.z), Vector3(2.1, 0, at.z), Vector3(at.x, 0, -3.8), Vector3(at.x, 0, 3.8)]:
			await _stand(p, c.global_transform * s, roll.global_position)
			await pt.wait(0.3)
			await pt.look_at_point(p, roll.global_position)
			said += " '%s'" % p.prompt_text
			pt.log_line("under %s from %s: eye %.2f m up, crouched %s, %.2f m to the roll, the ray meets %s at %s of the van" % [at, s, p.head.global_position.y - Landscape.ground(p.global_position.x, p.global_position.z),
				p.crouching, p.head.global_position.distance_to(roll.global_position), p.ray.get_collider(), c.global_transform.affine_inverse() * p.ray.get_collision_point()])
			if p.current_target == roll:
				await pt.tap(KEY_E)
				await pt.wait(0.2)
				ok = p.held == roll
				break
		pt.key(KEY_CTRL, false)
		pt.check(ok, "under the van at %s: reached crouched beside it (%s )" % [at, said])
		p.drop_held()
		roll.queue_free()
		await pt.wait(0.2)


## Offered from the far end of the reach, it also comes into the hand and stays there.
func _end_of_reach() -> void:
	var r: Route = pt.boot.builder.route
	var p := pt.p1()
	for k: String in ["tape", "coolant jug", "fuel can"]:
		var at := r.point(80) + r.right(80) * 5.5
		var it := _make(k, at + Vector3.UP * 0.4)
		await pt.wait(1.2)
		var from := it.global_position + r.right(80) * 2.65
		await _stand(p, from, _middle(it))
		var far := p.head.global_position.distance_to(_middle(it))
		pt.check(p.current_target == it and far > 2.9, "the %s is offered from %.2f m" % [k, far])
		await pt.tap(KEY_E)
		await pt.wait(1.2)
		pt.check(p.held == it, "and stays in the hand")
		p.drop_held()
		it.queue_free()
		await pt.physics_frames(2)


## Left lying, both players and the van gone: it is still there.
func _far() -> void:
	var r: Route = pt.boot.builder.route
	var things := []
	for k: String in ["tape", "coolant jug", "fuel can"]:
		var at := r.point(60) + r.right(60) * (5.0 + things.size()) + Vector3.UP * 0.5
		things.append(_make(k, at))
	await pt.wait(1.5)
	var was := things.map(func(i): return i.global_position)
	await pt.reset_camper(300)
	for p in [pt.p1(), pt.p2()]:
		await pt.place_player(p, r.point(300) + r.right(300) * (3.0 + p.index) + Vector3.UP * 0.2, 0.0)
	await pt.wait(6.0)
	for i in things.size():
		pt.check(things[i].global_position.distance_to(was[i]) < 0.1, "left behind (%.0f m): the %s still lies there" % [was[i].distance_to(pt.p1().global_position), things[i].item_name])
		things[i].queue_free()


## Squeezed through the ground: back near where it was put down, not where it first lay.
func _through_ground() -> void:
	var r: Route = pt.boot.builder.route
	var p := pt.p1()
	for k: String in ["tape", "coolant jug", "fuel can"]:
		var it := _make(k, r.point(290) + r.right(290) * 5.0 + Vector3.UP * 0.3)
		await pt.wait(1.5)                    # it lay here first
		p.pick_up(it)
		await pt.place_player(p, r.point(320) + r.right(320) * 5.0 + Vector3.UP * 0.2, 0.0)
		await pt.wait(1.0)
		p.drop_held()
		it._above = false
		it.global_position.y -= 6.0
		it.linear_velocity = Vector3.DOWN * 3.0
		for i in 6:
			await pt.physics_frames(15)
			pt.log_line("%s: %s from the player, %.1f m/s" % [k, it.global_position - p.global_position, it.linear_velocity.length()])
		var off := it.global_position.distance_to(p.global_position)
		pt.check(off < 4.0, "the %s went through the ground: it lies %.1f m from who dropped it" % [k, off])
		it.queue_free()


## Thrown in the river by the broken bridge, where a player only swims for the bank: washed up where they stood, once
## nobody looks, and never before.
func _river() -> void:
	var ramp := pt.get_tree().get_first_node_in_group("ramp_jump") as RampJump
	if ramp == null or Landscape.river == null:
		pt.check(false, "the river's bridge is there")
		return
	var p := pt.p1()
	var bank := ramp.near_bank
	var mid := ramp.global_transform * Vector3(0, 0, -ramp.gap_len * 0.5)
	await pt.place_player(pt.p2(), pt.boot.builder.route.point(300) + Vector3.UP * 0.2, 0.0)
	for k: String in ["tape", "coolant jug", "fuel can"]:
		await _stand(p, bank, mid)
		var it := _make(k, p.global_position + Vector3.UP)
		p.pick_up(it)
		await _stand(p, bank, mid)
		await pt.wait(1.0)
		p.drop_held()
		var deep := Vector3(mid.x, Landscape.ground(mid.x, mid.z) + 0.4, mid.z)
		it.global_position = deep
		it.linear_velocity = Vector3.ZERO
		await pt.look_at_point(p, deep)
		await pt.wait(3.0)
		pt.check(it.global_position.distance_to(deep) < 6.0 and it.global_position.y < ramp.water_y, "the %s sank, and stays down while it is looked at" % k)
		await pt.look_at_point(p, p.global_position + (bank - mid) + Vector3.UP * 1.5)
		await _stand(p, bank + (bank - mid).normalized() * 6.0, bank + (bank - mid).normalized() * 30.0)
		await pt.wait(2.0)
		var off := it.global_position.distance_to(bank)
		pt.check(off < 4.0 and it.global_position.y > ramp.water_y, "looked away: the %s is washed up on the bank (%.1f m from it)" % [k, off])
		await _stand(p, it.global_position + (bank - mid).normalized() * 1.2, _middle(it))
		await pt.tap(KEY_E)
		await pt.wait(0.3)
		pt.check(p.held == it, "and E picks the %s up there" % k)
		p.drop_held()
		it.queue_free()
		await pt.physics_frames(2)


## Let go out over the water, hanging in the air for a tick when the safe place is looked at: that is no safe place.
func _over_the_water() -> void:
	var ramp := pt.get_tree().get_first_node_in_group("ramp_jump") as RampJump
	if ramp == null:
		return
	var p := pt.p1()
	var bank := ramp.near_bank
	var mid := ramp.global_transform * Vector3(0, 0, -ramp.gap_len * 0.5)
	var land := (bank - mid).normalized()
	for k: String in ["tape", "coolant jug", "fuel can", "crate"]:      # a crate is not one of Carryable.NEEDED, which are looked after before that
		await _stand(p, bank, mid)
		var it := _make(k, p.global_position + Vector3.UP)
		p.pick_up(it)
		await _stand(p, bank, mid)
		await pt.wait(1.0)
		p.drop_held()
		it.global_position = Vector3(mid.x, ramp.water_y + 1.5, mid.z)
		it.linear_velocity = Vector3.ZERO
		it._safe_t = 0.0
		await pt.physics_frames(2)
		pt.check(it._last_safe.origin.distance_to(bank) < 4.0, "the %s let go over the water: its safe place is still the bank (%.1f m from it)" % [k, it._last_safe.origin.distance_to(bank)])
		await _stand(p, bank + land * 6.0, bank + land * 30.0)
		await pt.wait(4.0)
		pt.check(it.global_position.distance_to(bank) < 4.0 and it.global_position.y > ramp.water_y, "and it is washed up there (%.1f m from it)" % it.global_position.distance_to(bank))
		it.queue_free()
		await pt.physics_frames(2)


## Saved while it lies in the river, loaded: it still comes ashore. `old`: a save without the safe place.
func _saved_sunk(old: bool) -> void:
	var ramp := pt.get_tree().get_first_node_in_group("ramp_jump") as RampJump
	if ramp == null:
		return
	var p := pt.p1()
	var bank := ramp.near_bank
	var mid := ramp.global_transform * Vector3(0, 0, -ramp.gap_len * 0.5)
	var land := (bank - mid).normalized()
	var names := {"tape": "SunkTape", "coolant jug": "SunkJug", "fuel can": "SunkCan"}
	await _stand(p, bank, mid)                 # looking at it, so nothing comes ashore before the save
	for k: String in names:
		var it := _make(k, Vector3(mid.x, Landscape.ground(mid.x, mid.z) + 0.4, mid.z))
		it.name = names[k]
		it._last_safe = Transform3D(Basis(), bank)
	await pt.physics_frames(5)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.collect(pt.boot)))
	for e: Dictionary in saved["items"]:
		if e["name"] in names.values():
			pt.check(e.has("safe"), "%s: the save knows its safe place" % e["name"])
		if old:
			e.erase("safe")
	for k: String in names:
		pt.boot.world.find_child(names[k], true, false).free()      # made while playing: a fresh world hasn't got it
	SaveGame.apply(pt.boot, saved)
	await pt.wait(0.5)
	await _stand(p, bank + land * 6.0, bank + land * 30.0)
	await pt.wait(3.0)
	for k: String in names:
		var back := pt.boot.world.find_child(names[k], true, false) as Carryable
		pt.check(back != null and back.global_position.distance_to(bank) < 4.0 and back.global_position.y > ramp.water_y,
			"%s, sunk, saved and loaded: the %s is washed up on the bank" % ["old save" if old else "new save", k])
		if back != null:
			back.queue_free()
	await pt.physics_frames(2)


## A bigger thing lying in a zone that can be used does not take E from it: the seat, a door, a lever.
func _zones_first() -> void:
	await pt.reset_camper(60)
	var p := pt.p1()
	var seat := c._body_root.get_node("SeatPrompt_passenger") as Area3D
	c.door_locks.set_lock("passenger", false)
	if await _zone_keeps(seat, "the seat"):
		await pt.tap(KEY_E)
		await pt.wait(0.4)
		pt.check(p.seat != null and p.held == null, "E sits down")
	await pt.place_player(p, c.global_transform * Vector3(4, 0, 0), 0.0)
	var door: MazeDoor = null
	for n in pt.boot.world.find_children("*", "MazeDoor", true, false):
		if not n.is_open and await _zone_keeps(n.get_node("FrontArea"), "", true):
			door = n
			break
	pt.check(door != null, "a shut door that can be walked up to")
	if door != null and await _zone_keeps(door.get_node("FrontArea"), "the door"):
		await pt.tap(KEY_E)
		await pt.wait(0.3)
		pt.check(door.is_open and p.held == null, "E opens it")
		door.reset()
	var station := pt.get_tree().get_first_node_in_group("cooling_station")
	if await _zone_keeps(station.find_child("PumpArea", true, false) as Area3D, "the pump's lever"):
		await pt.tap(KEY_E)
		await pt.wait(0.3)
		pt.check(p.held == null, "E works it, the can stays where it is")


## Walks round a zone until it is offered, sets a can down in it under the crosshair: still the zone. `only_look`: no can.
func _zone_keeps(zone: Area3D, what: String, only_look := false) -> bool:
	var p := pt.p1()
	var mid := zone.global_position
	var space := p.get_world_3d().direct_space_state
	for k in 8:
		for far: float in [1.4, 1.9]:
			var at := mid + (zone.global_basis.x.normalized() * far).rotated(Vector3.UP, k * TAU / 8.0)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at + Vector3.DOWN * 3.0, 1))
			if hit.is_empty():
				continue
			await pt.place_player(p, hit["position"] + Vector3.UP * 0.05, 0.0)
			await pt.look_at_point(p, mid)
			if p.current_target != zone:
				continue
			if only_look:
				return true
			var can := _make("fuel can", mid)
			can.freeze = true
			can.global_transform = Transform3D(Basis(Vector3.UP, p.yaw), mid + Vector3.DOWN * 0.26)
			await pt.physics_frames(4)
			var behind := p._thing_behind_zone() == can and p.ray.get_collider() == zone
			if behind:
				pt.check(p.current_target == zone, "%s: a can in its zone does not take E from it ('%s')" % [what, p.prompt_text])
				if what == "the seat":
					can.queue_free()          # not in the way of getting in
				else:
					pt.get_tree().create_timer(3.0).timeout.connect(can.queue_free)
				return true
			can.queue_free()
			await pt.physics_frames(2)
	if not only_look:
		pt.check(false, "%s: a place where a can lies behind its zone" % what)
	return false


# --- helpers

func _make(k: String, at: Vector3) -> Carryable:
	var it: Carryable = load(KINDS[k]).create() if k == "rock" else load(KINDS[k]).new()
	pt.boot.world.add_child(it)
	it.global_position = at
	it.reset_physics_interpolation()
	return it


func _stand(p: PlayerRig, at: Vector3, look: Vector3) -> void:
	at.y = Landscape.ground(at.x, at.z) + 0.05
	await pt.place_player(p, at, 0.0)
	await pt.look_at_point(p, look)


func _in_van(at: Vector3) -> bool:
	var l := c.global_transform.affine_inverse() * at
	return absf(l.x) < 1.45 and absf(l.z) < 3.3


func _middle(it: Carryable) -> Vector3:
	for n in it.get_children():
		if n is CollisionShape3D:
			return (n as CollisionShape3D).global_position + Vector3.UP * (it._lift * 0.5 if "_lift" in it else 0.0)
	return it.global_position


## A thin thing stands out of whatever is drawn under it: the road, or a spot on it.
func _seen(it: Carryable, what: String) -> void:
	var at := it.global_position
	var g := Landscape.ground(at.x, at.z)
	var top := at.y + (0.025 if it.kind == "tape" else 0.034)
	var over := g + (0.055 if Landscape.road_distance(at.x, at.z) < Landscape.ROAD_HALF else 0.0)
	for i in d.SPOTS:
		var xf: Transform3D = d._spots.get_instance_transform(i)
		var to := xf.affine_inverse() * at
		if xf.origin.y > -400.0 and Vector2(to.x, to.z).length() < 1.0:
			over = maxf(over, xf.origin.y + 0.003)
	pt.check(top - over > 0.02, "%s: it stands %.1f cm out of what is drawn there" % [what, (top - over) * 100.0])
