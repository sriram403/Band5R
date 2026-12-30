class_name Hands
extends RefCounted
## Which key a thing asks for, when a hold is done, and where a thing in the hand can be put down (List 14: 14 to 17, 26, 27).

const IN_WORDS := ["sit ", "climb into", "get into", "get in "]
const REACH := 2.6               ## m from the eyes: as far as an arm and a step put a thing
const LEVEL := 0.85              ## a surface this flat holds it
## Where things can be put down inside the van, body frame: [height, Rect2(x, z)]. The cabin's own `surfaces` comes first.
const VAN_TOPS := [[1.465, Rect2(-1.03, 0.72, 0.44, 1.46)], [1.48, Rect2(0.80, -0.53, 0.24, 0.86)], [1.30, Rect2(0.58, 1.28, 0.44, 0.46)]]


## The action whose key works `node`: its own "act", else F for getting in and sitting, B for the bonnet, else E.
static func act_of(node: Node, words := "") -> String:
	if node == null:
		return "interact"
	if node.has_meta("act"):
		return node.get_meta("act")
	var n := String(node.name)
	var w := words.to_lower()
	if n.begins_with("SeatPrompt_") or n.begins_with("ToSeat_") or n == "BackWay" or IN_WORDS.any(func(s: String) -> bool: return w.begins_with(s)):
		return "enter"
	if w.begins_with("open the bonnet") or w.begins_with("shut the bonnet"):
		return "bonnet"
	return "interact"


## What a hold is about, without how far it has come: "Hold to pour fuel  -  tank 5 / 60 L" -> "Hold to pour fuel".
static func job(words: String) -> String:
	for cut: String in ["  -  ", " ("]:
		words = words.get_slice(cut, 0)
	return words.strip_edges()


static func job_of(p: PlayerRig, node: Node, item: Node = null) -> String:
	if not is_instance_valid(node):
		return ""
	if item != null:
		return job(str((node.get_meta("held_prompt_fn") as Callable).call(p, item))) if node.has_meta("held_prompt_fn") else ""
	return job(str((node.get_meta("prompt_fn") as Callable).call(p)) if node.has_meta("prompt_fn") else str(node.get_meta("prompt", "")))


## The level surface looked at, above the ground: {"at": world point, "cabin": the van's or null}, {} if there is none.
static func top_seen(p: PlayerRig) -> Dictionary:
	if p.held == null or p.held.two_handed or p.held.mass >= 24.0 or p.seat != null:
		return {}
	var xf := p.head.global_transform
	if p.inside != null:
		var c: Camper = p.inside.c
		var inv := c._body_root.global_transform.affine_inverse()
		var from := inv * xf.origin
		var dir := inv.basis * -xf.basis.z
		var own: Variant = p.inside.get("surfaces")
		var tops: Array = own if own is Array else VAN_TOPS
		var best := {}
		var near := REACH
		for t: Array in tops:
			var k := (float(t[0]) - from.y) / dir.y if dir.y < -0.05 else -1.0
			var at := from + dir * k
			if k > 0.0 and k < near and (t[1] as Rect2).has_point(Vector2(at.x, at.z)):
				near = k
				best = {"at": c._body_root.global_transform * at, "local": at, "cabin": p.inside}
		if best.is_empty() and dir.y < -0.05:      # the van's floor, where they look
			var at := from + dir * ((VanCabin.FLOOR_Y - from.y) / dir.y)
			if at.distance_to(from) < REACH and VanCabin._free(at):
				best = {"at": c._body_root.global_transform * at, "local": at, "cabin": p.inside}
		return best
	var q:= PhysicsRayQueryParameters3D.create(xf.origin, xf.origin - xf.basis.z * REACH, 1, [p.get_rid(), p.held.get_rid()])
	var hit := p.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or not hit["collider"] is StaticBody3D or (hit["normal"] as Vector3).y < LEVEL:
		return {}
	if (hit["position"] as Vector3).y < p.global_position.y + 0.3:
		return {}                    # the ground: X drops it there
	return {"at": hit["position"], "cabin": null}


static func put_down(p: PlayerRig, top: Dictionary) -> void:
	var it := p.held
	p.drop_held()
	if top["cabin"] != null:
		var r: Dictionary = top["cabin"].riders.get(p, {})
		if not r.is_empty():
			r.item = null
		top["cabin"].lay(it, top["local"])
		return
	var low := 0.0
	for n in it.get_children():
		var cs := n as CollisionShape3D
		if cs != null and cs.shape != null:
			low = minf(low, (cs.transform * cs.shape.get_debug_mesh().get_aabb()).position.y)
	it.global_transform = Transform3D(Basis(Vector3.UP, p.yaw), (top["at"] as Vector3) + Vector3.UP * (0.02 - low))
	it.linear_velocity = Vector3.ZERO
	it.angular_velocity = Vector3.ZERO
	it.reset_physics_interpolation()


## Space at the open back doors, looking in: the van to jump into, or null.
static func open_back(p: PlayerRig) -> Camper:
	if p.seat != null or p.inside != null or p.bench != null:
		return null
	for n in p.get_tree().get_nodes_in_group("camper"):
		var c := n as Camper
		if c == null or c.back_doors == null or c.back_doors.u <= 0.6 or c.linear_velocity.length() > PlayerRig.EXIT_MAX_SPEED:
			continue
		var inv := c._body_root.global_transform.affine_inverse()
		var at := inv * p.global_position
		var look := inv.basis * (Basis(Vector3.UP, p.yaw) * Vector3.FORWARD)
		if absf(at.x) < 0.85 and at.z > 2.7 and at.z < 4.6 and absf(at.y) < 1.2 and look.z < -0.5:
			return c
	return null
