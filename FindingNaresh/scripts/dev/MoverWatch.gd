extends RefCounted

## v8 (TESTING_METHOD v8, notes/v8/spec_merged.md 1-5, test only): each mover's goal, what it touches,
## whether its line / plan / road is clear, and its progress, sampled by LiveControl's watcher every 6
## physics ticks. READ-ONLY: no planner calls, no RNG, no writes to game objects. No goal = not judged.
## Movers: P1 / P2 (a goal only while a walk helper owns them: PlayTest.goals), Naresh (his walk aim, as
## his _walk_to selects it after the funnel), the van (PlayTest.van_goal while drive_until drives:
## progress along the road), every creature (goal_now with its real stop radius; not dormant / scared).
## Progress: the mover's own displacement projected on the direction to its goal as of the previous
## sample, signed, summed over a sliding 2.0 game-s window. Stuck: the sum < 0.3 m, outside arrive + 0.5 m,
## the goal held >= the whole window. The van: ad.progress up by < 2 samples in 2 s.

const WINDOW_MS := 2000
const MIN_PROG := 0.3
const BEST_MS := 10000          ## the best distance to a still goal must improve by MIN_PROG within this (pacing of any shape)
const VAN_MIN_SAMPLES := 2
const TAIL := 30
const NEAR_CREATURE := 150.0

var pt                               ## PlayTest
var hist := {}                       ## key -> the mover's running record (see _rec)
var rows: Array = []                 ## movers.jsonl lines not yet written
var tails := {}                      ## key -> its last TAIL rows (end.json mover_tail)


func _init(test) -> void:
	pt = test


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


static func _f3(v: Vector3) -> Array:
	return [snappedf(v.x, 0.1), snappedf(v.y, 0.1), snappedf(v.z, 0.1)]


## [key, node, kind] for every mover there is now.
func movers() -> Array:
	var out: Array = []
	var b = pt.boot
	for i in b.players.size():
		out.append(["P%d" % (i + 1), b.players[i], "player"])
	var n = b.naresh
	if n != null and is_instance_valid(n):
		out.append(["Naresh", n, "naresh"])
	var c = b.camper
	if c != null and is_instance_valid(c):
		out.append(["van", c, "van"])
	# v8 fix round (GPT results audit #4): EVERY creature with an active goal, wherever it is; one far from the players
	# (beyond NEAR_CREATURE) that gets stuck is reported "elsewhere in the world" by LiveControl, the walk going on
	for cr in pt.get_tree().get_nodes_in_group("creature"):
		out.append(["creature:" + String(cr.name), cr, "creature"])
	return out


## The mover's goal now: {aim (the direction's point), to (the destination), arrive, by, id, owned} or {}.
func goal_of(key: String, node, kind: String) -> Dictionary:
	match kind:
		"player":
			var g: Dictionary = pt.goals.get(key.to_lower(), {})
			if g.is_empty() or node.seat != null:
				return {}
			return {"aim": g["to"], "to": g["to"], "arrive": float(g["arrive"]), "by": String(g["by"]),
				"id": "%s#%s" % [key, str(g["action_id"])], "owned": true}
		"naresh":
			var n: Naresh = node
			if not n.state in [Naresh.State.FOLLOW, Naresh.State.GO, Naresh.State.JOB, Naresh.State.ACT]:
				return {}
			if n.walk_goal.size() < 3 or Engine.get_physics_frames() - int(n.walk_goal[2]) > 3:
				return {}
			var to: Vector3 = n.walk_goal[0]
			var aim := to
			if not n._path.is_empty() and n._path_goal.distance_to(to) <= 1.5:
				aim = n._path[clampi(n._path_i, 0, n._path.size() - 1)]
			return {"aim": aim, "to": to, "arrive": float(n.walk_goal[1]), "by": "%s %s" % [Naresh.State.keys()[n.state], n.job],
				"id": "Naresh#%d" % n.state, "owned": false}
		"van":
			var vg: Dictionary = pt.van_goal
			if vg.is_empty():
				return {}
			var road: Route = vg["road"]
			var si := int(vg["stop_idx"])
			return {"aim": road.point(si), "to": road.point(si), "arrive": 0.0, "by": "the road's sample %d" % si,
				"id": "van#%d" % int(vg.get("id", 0)), "owned": false}
		"creature":
			var cr: Creature = node
			if cr.dormant or cr.scared_t > 0.0 or cr.goal_now == Vector3.ZERO:
				return {}
			var stop := 0.3 if cr.state != Creature.State.CURIOUS else (Creature.BOX_STARE if cr._box_notice else 1.5)
			# the instance in the goal's id (job 4, the watchtower walk): a creature freed and spawned again under the
			# same name (CoastWatch.reset + spawn) carried the old one's best distance, so the new one, back at its
			# start, read as "no progress for 6 s" (a false stuck, 2 runs of 2)
			return {"aim": cr.goal_now, "to": cr.goal_now, "arrive": stop, "by": Creature.State.keys()[cr.state],
				"id": "%s#goal#%d" % [key, cr.get_instance_id()], "owned": false}
	return {}


func _rec(key: String, gid: String, ms: int, pos: Vector3) -> Dictionary:
	return {"gid": gid, "since": ms, "pos": pos, "dir": Vector3.ZERO, "samples": [], "last_prog": ms,
		"touch": {}, "van": [], "ended": -1, "goal": {}, "d": 0.0, "line": "", "v": 0.0,
		"anchor": pos, "d_anchor": INF, "anchors": [], "at_n": 0, "reset_pos": Vector3.INF, "net": 0.0,
		"best_d": INF, "best_ms": ms, "best_to": Vector3.INF}


## The progress rule (v8 fix round, GPT results audit #3; replaces build changes 1, 4 and 5), pure: h = the mover's
## record, updated in place. -> true when the mover is stuck now.
## Progress = a NET step of MIN_PROG (0.3 m) from the anchor (the place of the last progress): along the direction to
## the goal on a clear line; on a blocked line (a detour round a slope / wall) its length, if it isn't mostly away from
## the goal and doesn't return within 0.3 m of the last three anchors. Pacing out and back, 5 cm nudges and backing off
## never make 0.3 m net, so they never refresh the timer. At the goal (d <= arrive + 0.5) it isn't judged; leaving the
## goal after >= 0.3 s there restarts the 2 s, but only if it has moved 0.3 m since the last such restart (a bound: a
## target shifting round a mover that stands still restarts it once). Stuck: 2.0 s without progress, a full window,
## outside the arrival margin. h["net"]: the net displacement over the last 2.0 s (the log's prog_2s).
func step_rule(h: Dictionary, ms: int, pos: Vector3, d: float, arrive: float, blocked: bool, to := Vector3.INF) -> bool:
	var dir: Vector3 = h["dir"]
	# a new target (the goal point jumped > 1 m, e.g. a patrol's next point taken before our arrival margin): the
	# distance baseline moves with it, WITHOUT any progress credit (a shifting target never refreshes the timer)
	if to != Vector3.INF:
		var tp: Vector3 = h.get("to_prev", to)
		if _flat(to - tp).length() > 1.0:
			h["d_anchor"] = d
		h["to_prev"] = to
	var ring: Array = h["samples"]
	ring.append([ms, pos])
	while ring.size() > 1 and int(ring[1][0]) <= ms - WINDOW_MS:
		ring.pop_front()
	var net_v := _flat(pos - (ring[0][1] as Vector3))
	h["net"] = net_v.length() if blocked else net_v.dot(dir)
	if float(h["d_anchor"]) == INF:
		h["d_anchor"] = d
	var at_goal := d <= arrive + 0.5
	if at_goal:
		h["at_n"] = int(h["at_n"]) + 1
	else:
		if int(h["at_n"]) >= 3 and ((h["reset_pos"] as Vector3) == Vector3.INF or _flat(pos - (h["reset_pos"] as Vector3)).length() >= MIN_PROG):
			h["anchor"] = pos
			h["d_anchor"] = d
			h["last_prog"] = ms
			h["reset_pos"] = pos
		h["at_n"] = 0
	var off := _flat(pos - (h["anchor"] as Vector3))
	var gained := off.dot(dir)
	if blocked:
		# the MOVER's own step must not point mostly away from the goal (within 120 deg of it): judged by its direction,
		# not by the distance, which also grows when the goal itself moves away (Problem following the van, 2026-12-01)
		var revisit := false
		for a in h["anchors"]:
			revisit = revisit or _flat(pos - (a as Vector3)).length() < MIN_PROG
		gained = off.length() if off.dot(dir) >= -0.5 * off.length() and not revisit else 0.0
		# v8 fix check (GPT #3): and the NET displacement over the window must be a real 0.3 m too: pacing out and back
		# of any width (0-2 m sideways at 0.2 m / 0.1 s repeats every 2 s) nets ~0.2 m and never counts
		if float(h["net"]) < MIN_PROG:
			gained = 0.0
	if gained >= MIN_PROG:
		(h["anchors"] as Array).append(h["anchor"])
		if (h["anchors"] as Array).size() > 3:
			(h["anchors"] as Array).pop_front()
		h["anchor"] = pos
		h["d_anchor"] = d
		h["last_prog"] = ms
	# The whole pacing class (GPT gaps re-check #3: 0-2 m pacing was caught, 0-3 m escaped; any width or period can
	# outrun a 2 s window): the BEST distance to a goal that stays put must improve by MIN_PROG within BEST_MS. Pacing
	# of any shape never gets closer than its best; a real detour does within 10 s. A goal that moves > 1 m (a patrol's
	# next point, a van driving off) or arriving at it starts the count again.
	if to != Vector3.INF and not Plant.on("pacing_escape"):
		var bt: Vector3 = h["best_to"]
		if at_goal or bt == Vector3.INF or _flat(to - bt).length() > 1.0 or d < float(h["best_d"]) - MIN_PROG:
			h["best_d"] = d
			h["best_ms"] = ms
			h["best_to"] = to
		elif ms - int(h["best_ms"]) >= BEST_MS:
			return true
	return not at_goal and ms - int(h["since"]) >= WINDOW_MS and ms - int(h["last_prog"]) >= WINDOW_MS


## v8 fix check (GPT #4): the "elsewhere in the world" exemption is for creatures only: a commanded Naresh (or anything
## else) stuck far from the players still FAILS the step.
static func elsewhere_ok(kind: String, far: bool) -> bool:
	return kind == "creature" and far


## Is this mover far from both players (beyond NEAR_CREATURE: not the scene the walk is about)?
func far_from_players(node) -> bool:
	var near := INF
	for p in pt.boot.players:
		near = minf(near, (p as Node3D).global_position.distance_to((node as Node3D).global_position))
	return near > NEAR_CREATURE


## One watcher sample (every 6 physics ticks). -> the movers stuck now: [{key, kind, ...}]
func sample(ms: int, step_i: int) -> Array:
	var stuck: Array = []
	var row := {"ms": ms, "i": step_i, "m": {}}
	for mv in movers():
		var key := String(mv[0])
		var node = mv[1]
		var kind := String(mv[2])
		if not is_instance_valid(node):
			continue
		var g := goal_of(key, node, kind)
		var pos: Vector3 = (node as Node3D).global_position
		var h: Dictionary = hist.get(key, {})
		if g.is_empty():
			if not h.is_empty() and int(h["ended"]) < 0:
				h["ended"] = ms                        # kept: a helper that just failed reads it
			continue
		if h.is_empty() or String(h["gid"]) != String(g["id"]) or int(h["ended"]) >= 0:
			h = _rec(key, String(g["id"]), ms, pos)
			hist[key] = h
		h["goal"] = g
		var r := {"goal": _f3(g["to"]), "by": g["by"]}
		if kind == "van":
			var ad = pt.van_goal["ad"]
			(h["van"] as Array).append([ms, int(ad.progress)])
			while (h["van"] as Array).size() > 1 and int(h["van"][1][0]) <= ms - WINDOW_MS:
				(h["van"] as Array).pop_front()
			var p0 := int(h["van"][0][1])
			var gained := int(ad.progress) - p0
			if gained > 0 and (h["van"] as Array).size() >= 2 and int(h["van"][-1][1]) > int(h["van"][-2][1]):
				h["last_prog"] = ms
			var near: Dictionary = (pt.van_goal["road"] as Route).nearest(pos.x, pos.z)
			r["prog_2s"] = gained
			r["d"] = int(pt.van_goal["stop_idx"]) - int(ad.idx)
			r["road"] = snappedf(float(near["dist"]), 0.1)
			r["touch"] = wheel_contacts(node)
			h["touch"] = {"label": r["touch"], "ms": ms}
			r["v"] = snappedf((node as RigidBody3D).linear_velocity.length(), 0.01)
			h["d"] = float(r["d"])
			if ms - int(h["since"]) >= WINDOW_MS and int(h["van"][0][0]) <= ms - WINDOW_MS + 200 and gained < VAN_MIN_SAMPLES:
				stuck.append({"key": key, "kind": kind})
		else:
			var to_aim := _flat((g["aim"] as Vector3) - pos)
			h["dir"] = to_aim.normalized() if to_aim.length() > 0.01 else Vector3.ZERO
			var d := _flat((g["to"] as Vector3) - pos).length()
			h["d"] = d
			var blocked := String(h["line"]).begins_with("line blocked")
			var stuck_now := step_rule(h, ms, pos, d, float(g["arrive"]), blocked, g["to"])
			var prog := float(h["net"])
			h["pos"] = pos
			var t := touching(node, h["dir"])
			if not t.is_empty():
				h["touch"] = t.duplicate()
				h["touch"]["ms"] = ms
			r["d"] = snappedf(d, 0.01)
			r["prog_2s"] = snappedf(prog, 0.01)
			r["touch"] = t.get("label", "")
			if kind == "naresh":
				r["plan"] = naresh_plan(node)
				h["line"] = "plan " + String(r["plan"])
			else:
				r["line"] = line(node, g["to"])
				h["line"] = "line " + String(r["line"])
			var vel: Vector3 = (node as CharacterBody3D).velocity
			r["v"] = snappedf(Vector2(vel.x, vel.z).length(), 0.01)
			if stuck_now and not bool(g["owned"]):
				stuck.append({"key": key, "kind": kind, "far": elsewhere_ok(kind, far_from_players(node))})
		row["m"][key] = r
		var tl: Array = tails.get(key, [])
		tl.append({"ms": ms, "i": step_i, key: r})
		if tl.size() > TAIL:
			tl.pop_front()
		tails[key] = tl
	rows.append(row)
	return stuck


## A helper that owns a player ended in failure: the player's record, if its last goal ended with no
## progress in its last window (the FAIL is then 'stuck', else the plain 'do' FAIL stands).
func helper_stuck(key: String, since_ms: int) -> bool:
	var h: Dictionary = hist.get(key, {})
	if h.is_empty() or int(h["since"]) < since_ms:
		return false                              # no record of THIS command's goal (an older one)
	var g: Dictionary = h["goal"]
	return not g.is_empty() and float(h.get("net", 0.0)) < MIN_PROG and float(h["d"]) > float(g["arrive"]) + 0.5


## What the mover touches now (slide collisions of its last move_and_slide; floor hits skipped; the hits
## opposing the travel direction ranked first). -> {label, pos, raw, shape, collider} or {}
func touching(node, travel: Vector3) -> Dictionary:
	var body := node as CharacterBody3D
	if body == null:
		return {}
	var best := {}
	var best_k := -INF
	for i in body.get_slide_collision_count():
		var col := body.get_slide_collision(i)
		var nrm := col.get_normal()
		if nrm.y > 0.6:
			continue
		var k := -_flat(nrm).normalized().dot(travel)
		if k > best_k:
			best_k = k
			var obj := col.get_collider()
			var hp := col.get_position()
			best = {"label": label(obj, col.get_collider_shape(), hp, body), "pos": hp,
				"raw": (str((obj as Node).get_path()) if obj is Node else str(obj)), "shape": str(col.get_collider_shape()),
				"collider": obj}
	return best


## A plain name for what was hit.
func label(obj, shape, hp: Vector3, mover: Node3D) -> String:
	if obj is Camper:
		var c := obj as Camper
		var loc := c.global_transform.affine_inverse() * hp
		for w in c._wheels:
			var wl: Vector3 = c.global_transform.affine_inverse() * (w as Node3D).global_position
			if Vector2(wl.x - loc.x, wl.z - loc.z).length() < 0.7:
				return "the van hull near the %s-%s wheel" % ["front" if wl.z < 0.0 else "back", "left" if wl.x < 0.0 else "right"]
		if loc.z < -2.2:
			return "the van's nose"
		if loc.z > 2.2:
			return "the van's back doors"
		return "the van's %s side" % ("left" if loc.x < 0.0 else "right")
	if obj is PlayerRig:
		return "P%d" % ((obj as PlayerRig).index + 1)
	if obj is Naresh:
		return "Naresh"
	if obj is Creature:
		var gh := pt.get_tree().get_first_node_in_group("ghat") as Ghat
		return "the creature" + (" (Problem)" if gh != null and gh.problem == obj else "")
	if obj is Carryable:
		return (obj as Carryable).item_name
	if obj is Node and String((obj as Node).name) == "Terrain":
		return "a slope / step in the ground (%.1f m)" % (hp.y - mover.global_position.y)
	if obj is Node:
		var nd := obj as Node
		var par := nd.get_parent()
		return "%s in %s @ %s" % [nd.name, par.name if par != null else "-", str(_f3(hp))]
	return "something @ %s" % str(_f3(hp))


## What each wheel touches (the van's report every sample).
func wheel_contacts(c) -> String:
	var on: Array = []
	for w in c._wheels:
		var cb = w.get_contact_body() if w.is_in_contact() else null
		on.append("%s:%s" % [w.name, (cb as Node).name if cb != null and cb is Node else "air"])
	return ",".join(on)


## "clear" or "blocked by <name>": 4 rays as Naresh._clear (knee, chest, both sides), mask 1|8|64,
## excluding the mover and what it holds. The tested segment is the mover -> its goal.
func line(node, to: Vector3) -> String:
	var a: Vector3 = (node as Node3D).global_position
	var dir := _flat(to - a)
	if dir.length() < 0.01:
		return "clear"
	var space := (node as Node3D).get_world_3d().direct_space_state
	var side := Vector3(-dir.z, 0, dir.x).normalized() * 0.3
	var ex: Array[RID] = [(node as CollisionObject3D).get_rid()]
	var held = node.get("held")
	if held != null and held is CollisionObject3D and is_instance_valid(held):
		ex.append((held as CollisionObject3D).get_rid())
	for off in [Vector3(0, 0.45, 0), Vector3(0, 1.3, 0), side + Vector3(0, 0.8, 0), -side + Vector3(0, 0.8, 0)]:
		var q := PhysicsRayQueryParameters3D.create(a + off, Vector3(to.x, a.y, to.z) + off, 1 | 8 | 64, ex)
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			return "blocked by %s" % label(hit["collider"], null, hit["position"], node)
	return "clear"


## Naresh's planner, read only: full | part-way | none.
func naresh_plan(n) -> String:
	if n._path.is_empty():
		return "none"
	return "part-way" if n._path_partial else "full"


## The van at FAIL time only: van_stuck_report's shape query + 3 forward rays, without its P2 teleport
## and picture. -> {blocker, pos, detail}
func van_detail(c: Camper) -> Dictionary:
	var fwd := -c.global_transform.basis.z
	var space := (c as Node3D).get_world_3d().direct_space_state
	var best := {}
	var hits: Array = []
	for hgt in [0.3, 0.8, 1.5]:
		var from: Vector3 = c.global_transform * Vector3(0, hgt - 0.9, -2.0)
		var q := PhysicsRayQueryParameters3D.create(from, from + fwd * 3.0)
		q.exclude = [c.get_rid()]
		var r := space.intersect_ray(q)
		if r.is_empty():
			hits.append("%.1f m up: clear" % hgt)
			continue
		var nm := label(r["collider"], null, r["position"], c)
		hits.append("%.1f m up: %s at %.2f m" % [hgt, nm, from.distance_to(r["position"])])
		if best.is_empty() or from.distance_to(r["position"]) < float(best["dist"]):
			best = {"label": nm, "pos": r["position"], "dist": from.distance_to(r["position"])}
	var touching_l: Array = []
	for owner_id in c.get_shape_owners():
		for k in c.shape_owner_get_shape_count(owner_id):
			var qp := PhysicsShapeQueryParameters3D.new()
			qp.shape = c.shape_owner_get_shape(owner_id, k)
			qp.transform = c.global_transform * c.shape_owner_get_transform(owner_id) * Transform3D(Basis(), Vector3(0, -0.05, 0))
			qp.exclude = [c.get_rid()]
			for hit in space.intersect_shape(qp, 8):
				var col := hit["collider"] as Node
				touching_l.append(str(c.shape_owner_get_owner(owner_id).name) + " -> " + (str(col.name) if col else "?"))
	var detail := "ahead %s; body touches %s; wheels %s" % [str(hits), str(touching_l), wheel_contacts(c)]
	if best.is_empty():
		return {"blocker": "blocker unknown", "pos": Vector3.INF, "detail": detail}
	return {"blocker": String(best["label"]), "pos": best["pos"], "detail": detail}


## The FAIL's evidence for one mover, latched in the FAIL tick: {mover, blocker, blocker_pos, mover_pos,
## heading, by, short, still_s, line}.
func latch(key: String, ms: int) -> Dictionary:
	var h: Dictionary = hist.get(key, {})
	var node = null
	var kind := ""
	for mv in movers():
		if String(mv[0]) == key:
			node = mv[1]
			kind = String(mv[2])
	if node == null or h.is_empty():
		return {"mover": key, "blocker": "blocker unknown", "blocker_pos": Vector3.INF, "mover_pos": Vector3.INF,
			"heading": Vector3.FORWARD, "by": "?", "short": 0.0, "still_s": 0.0, "line": ""}
	var pos: Vector3 = (node as Node3D).global_position
	var g: Dictionary = h["goal"]
	var heading := _flat((g.get("aim", pos) as Vector3) - pos)
	var blocker := "blocker unknown"
	var bpos := Vector3.INF
	var line_s := String(h["line"])
	if kind == "van":
		var vd := van_detail(node)
		blocker = String(vd["blocker"])
		bpos = vd["pos"]
		line_s = "road %s; %s" % [str(snappedf(float((pt.van_goal["road"] as Route).nearest(pos.x, pos.z)["dist"]), 0.1)) if not pt.van_goal.is_empty() else "-", String(vd["detail"])]
		heading = -(node as Node3D).global_transform.basis.z
		if blocker == "blocker unknown":
			blocker = "blocker unknown (wheels %s)" % wheel_contacts(node)
	else:
		var t: Dictionary = h["touch"]
		if not t.is_empty() and ms - int(t.get("ms", -99999)) <= 3000:
			blocker = String(t["label"])
			bpos = t["pos"]
	return {"mover": key, "blocker": blocker, "blocker_pos": bpos, "mover_pos": pos,
		"heading": heading.normalized() if heading.length() > 0.01 else Vector3.FORWARD,
		"by": String(g.get("by", "?")), "short": snappedf(float(h["d"]), 0.1),
		"still_s": snappedf((ms - int(h["last_prog"])) / 1000.0, 0.1), "line": line_s, "kind": kind}


## Append the buffered rows to <path> (movers.jsonl).
func flush(path: String) -> void:
	if rows.is_empty():
		return
	var f := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	for r in rows:
		f.store_line(JSON.stringify(r))
	f.close()
	rows.clear()


func tail(key: String) -> Array:
	return tails.get(key, []).duplicate()
