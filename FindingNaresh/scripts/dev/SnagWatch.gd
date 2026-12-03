class_name SnagWatch
extends RefCounted

## Adoption C0 (spec 3 + review R2, 2026-12-03): the evidence of a carried item's SNAG, taken in the snag tick.
## The game lets a held item go in `Carryable._physics_process` when it is more than SNAG_DISTANCE from its hold point
## and prints "[carry] ... snagged ..." from the item itself (not through the walk runner), so a picture rendered later
## from a log tail cannot name the surface (the box has fallen by then).
## How: every physics tick, at the start of the frame (before the game's own _physics_process calls), a snapshot of
## every HELD carryable: its pose, its holders and their hold points, and EVERY body touching it (a shape query over
## its own collision shapes, each touching body with its contact point and normal, plus the physics engine's own
## contacts) and the holder's slide collisions. The next tick, an item that was held and has no holder now, with the
## snapshot's distance to the hold point past the game's limit, is a snag: the world is PAUSED at once (no game time
## passes), two side pictures of holder + item are rendered, and `snag_<step>_<n>.json` (+ the pictures) is written
## into the run folder with the snag tick's snapshot, a line in the game's own words, and a verdict on the surface:
## piece (a non-ground body blocks the way to the hold point), ground (only the ground's height map blocks), mixed,
## or unknown (nothing blocks in the snapshot). Test code only; no game file is touched.

const BLOCK_DOT := -0.2           ## a contact blocks when its normal points against the way to the hold point
const SNAG_EVIDENCE_M := 2.0      ## below the game's 2.4 m: a holder's own move inside the snag tick is allowed for

var lc                            ## the LiveControl running the walk
var pt: PlayTest
var _prev := {}                   ## item instance id -> the last tick's snapshot (held items only)
var n := 0                        ## snags recorded in this walk
var busy := false                 ## a snag's pictures are being rendered (the walk's end waits for it)
var records: Array = []
## the last snag's touching bodies and verdict ("Player1,Terrain | player"): the snag smoke's expect reads it
static var last_touch := ""


func _init(live) -> void:
	lc = live
	pt = live.pt


func _shape_kind(body: Object, shape_idx: int) -> String:
	if not (body is CollisionObject3D):
		return "?"
	var co := body as CollisionObject3D
	if shape_idx < 0:
		return "?"
	var owner_id := co.shape_find_owner(shape_idx)
	for j in co.shape_owner_get_shape_count(owner_id):
		if co.shape_owner_get_shape_index(owner_id, j) == shape_idx:
			var sh := co.shape_owner_get_shape(owner_id, j)
			return sh.get_class() if sh != null else "?"
	return "?"


func _v(v: Vector3) -> Array:
	return [snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001)]


func _snapshot(it: Carryable) -> Dictionary:
	var space := it.get_world_3d().direct_space_state
	var hp := Vector3.ZERO
	var hold: Array = []
	for p in it.holders:
		var q: Vector3 = p.hold_point(it)
		hp += q
		hold.append({"name": String(p.name), "pos": _v((p as Node3D).global_position), "hold_point": _v(q)})
	hp /= maxf(1.0, float(it.holders.size()))
	var to := hp - it.global_position
	var dir := to.normalized() if to.length() > 0.01 else Vector3.ZERO
	var ex: Array[RID] = [it.get_rid()]
	for p in it.holders:
		ex.append((p as CollisionObject3D).get_rid())
	# every body touching the item: a shape query per collision shape (margin 3 cm), each body's rest contact
	var touching: Array = []
	var seen := {}
	for oid in it.get_shape_owners():
		for si in it.shape_owner_get_shape_count(oid):
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = it.shape_owner_get_shape(oid, si)
			q.transform = it.global_transform * it.shape_owner_get_transform(oid)
			q.margin = 0.03
			# adoption leftover (builder 1's C0 note): EVERY body, not only the item's own mask (the partner P1 was an
			# engine contact of the snag but the item's mask left players out). Plant snag_query_old: the item's mask.
			q.collision_mask = it.collision_mask if Plant.on("snag_query_old") else 0xFFFFFFFF
			q.exclude = ex
			for h in space.intersect_shape(q, 32):
				var body: Object = h.get("collider")
				var key := "%d:%d" % [body.get_instance_id() if body != null else 0, int(h.get("shape", -1))]
				if seen.has(key):
					continue
				seen[key] = true
				var others: Array[RID] = ex.duplicate()
				var ri := {}
				for k in 4:
					ri = space.get_rest_info(q)
					if ri.is_empty() or ri.get("collider_id") == (body.get_instance_id() if body != null else -1):
						break
					others.append(ri.get("rid"))
					q.exclude = others
				q.exclude = ex
				var nrm: Vector3 = ri.get("normal", Vector3.ZERO) if not ri.is_empty() else Vector3.ZERO
				touching.append({"body": String(body.name) if body is Node else str(body),
					"path": String((body as Node).get_path()) if body is Node else "", "class": body.get_class() if body != null else "?",
					"shape": _shape_kind(body, int(h.get("shape", -1))), "point": _v(ri.get("point", Vector3.ZERO)) if not ri.is_empty() else [],
					"normal": _v(nrm), "against_hold": snappedf(nrm.dot(dir), 0.01) if nrm != Vector3.ZERO else null,
					"floor_angle_ok": nrm.y >= 0.7, "player": body is PlayerRig})
	# the physics engine's own contacts (max_contacts_reported of the item; the game's print names these)
	var eng: Array = []
	for b in it.get_colliding_bodies():
		eng.append(String(b.name))
	var slides: Array = []
	for p in it.holders:
		var cb := p as CharacterBody3D
		for k in cb.get_slide_collision_count():
			var c := cb.get_slide_collision(k)
			var o: Object = c.get_collider()
			slides.append({"holder": String(cb.name), "body": String(o.name) if o is Node else str(o), "normal": _v(c.get_normal()),
				"point": _v(c.get_position())})
	return {"frame": Engine.get_physics_frames(), "game_ms": PlayTest.gms(), "item": it.item_name, "node": String(it.name),
		"pos": _v(it.global_position), "rot_deg": _v(it.global_rotation_degrees), "vel": _v(it.linear_velocity),
		"holders": hold, "hold_point": _v(hp), "dist_to_hold": snappedf(to.length(), 0.001), "touching": touching,
		"engine_contacts": eng, "holder_slides": slides, "step": lc._cur_i}


## The surface that blocked the way to the hold point. A face the mover could stand on (the floor-angle rule: normal
## y >= 0.7) is SUPPORT, never a block (C0's tower snag listed the Terrain under the box and read "mixed"); a player is
## its own kind. -> "piece", "ground", "player", a "+" join of several, or "unknown" (nothing blocks in the snapshot).
## Plant snag_verdict_old: the old rule (floor faces counted, players as pieces, "mixed").
static func surface_verdict(s: Dictionary) -> String:
	if Plant.on("snag_verdict_old"):
		return _verdict_old(s)
	var kinds := {}
	for t in s["touching"]:
		var ah = t.get("against_hold")
		if ah == null or float(ah) > BLOCK_DOT or bool(t.get("floor_angle_ok", false)):
			continue
		if String(t["shape"]) == "HeightMapShape3D":
			kinds["ground"] = true
		elif bool(t.get("player", false)):
			kinds["player"] = true
		else:
			kinds["piece"] = true
	if kinds.is_empty():
		return "unknown"
	var ks: Array = kinds.keys()
	ks.sort()
	return "+".join(ks)


static func _verdict_old(s: Dictionary) -> String:
	var piece := false
	var ground := false
	for t in s["touching"]:
		var ah = t.get("against_hold")
		if ah == null or float(ah) > BLOCK_DOT:
			continue
		if String(t["shape"]) == "HeightMapShape3D":
			ground = true
		else:
			piece = true
	if piece and ground:
		return "mixed"
	if piece:
		return "piece"
	if ground:
		return "ground"
	return "unknown"


## Runs alongside the walk's watcher while the walk runs; one physics frame per loop, at the frame's start.
func run(ctx: Dictionary) -> void:
	while bool(ctx["running"]) and lc._fail == "":
		await pt.get_tree().physics_frame
		if pt.get_tree().paused:
			continue
		var now := {}
		for node in pt.get_tree().get_nodes_in_group("carryable"):
			var it := node as Carryable
			if it == null or not is_instance_valid(it):
				continue
			var id := it.get_instance_id()
			if not it.holders.is_empty():
				now[id] = _snapshot(it)
			elif _prev.has(id):
				var s: Dictionary = _prev[id]
				var after := 0.0
				for h in s["holders"]:
					after = maxf(after, Vector3(h["hold_point"][0], h["hold_point"][1], h["hold_point"][2]).distance_to(it.global_position))
				if float(s["dist_to_hold"]) >= SNAG_EVIDENCE_M or after >= 2.4:
					await _record(it, s, after)
		_prev = now


func _record(it: Carryable, s: Dictionary, after: float) -> void:
	busy = true
	var tree := pt.get_tree()
	var was_paused := tree.paused
	tree.paused = true                 # the world as the snag left it: no game time passes for the pictures
	n += 1
	var i := int(lc._cur_i)          # the step running at the snag (the snapshot's own index is kept in it)
	var rdir: String = ("%s/points/%s" % [lc.dir, lc._run]) if String(lc._run) != "" else String(lc.dir)
	var base: String = "%s/snag_%d_%d" % [rdir, i, n]
	var holder_pos := Vector3.INF
	if not (s["holders"] as Array).is_empty():
		var hp: Array = s["holders"][0]["pos"]
		holder_pos = Vector3(hp[0], hp[1], hp[2])
	var ip := it.global_position
	var verdict := SnagWatch.surface_verdict(s)
	var line := "[carry] %s snagged %.1f m from the hold point %s at %s (holder at %s); touching %s" % [s["item"],
		float(s["dist_to_hold"]), str(s["hold_point"]), str(s["pos"]), str(holder_pos), str(s["engine_contacts"])]
	var ex: Array[RID] = []
	for p in pt.boot.players:
		ex.append((p as CollisionObject3D).get_rid())
	ex.append(it.get_rid())
	var f0 := Engine.get_physics_frames()
	var cap := "snag %d: %s, %s (step %d)" % [n, s["item"], verdict, i]
	var a: String = await pt.shot_side("snag_a", holder_pos if holder_pos.is_finite() else ip, ip, Vector3.FORWARD, base + "_a.png", cap, false, ex)
	var b: String = await pt.shot_side("snag_b", ip, holder_pos if holder_pos.is_finite() else ip + Vector3.FORWARD, Vector3.FORWARD, base + "_b.png", cap, false, ex)
	var rec := {"snag": n, "step": i, "verdict": verdict, "line": line, "snapshot": s,
		"seen_frame": Engine.get_physics_frames(), "item_pos_at_picture": _v(ip),
		"moved_since_snapshot_m": snappedf(ip.distance_to(Vector3(s["pos"][0], s["pos"][1], s["pos"][2])), 0.001),
		"dist_to_hold_after": snappedf(after, 0.001), "pictures": [a, b], "picture_frames": Engine.get_physics_frames() - f0,
		"paused_for_pictures": true}
	records.append(rec)
	var tn: Array = []
	for t in s["touching"]:
		tn.append(String(t["body"]))
	tn.sort()
	SnagWatch.last_touch = "%s | %s" % [",".join(tn), verdict]
	var f := FileAccess.open(base + ".json", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(rec, " ", false))
		f.close()
	tree.paused = was_paused
	lc._say("SNAG %d (step %d): %s; surface: %s; evidence %s.json (pictures %s, %s)" % [n, i, line, verdict, base, a, b])
	busy = false
