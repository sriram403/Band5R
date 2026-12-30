class_name NetMirror
extends Node

## Online in the real world (List 16): the host's world, shown on the guest's PC. Both games build the same world from the
## same seed (Boot), so every node in it gets the same number on both. The host then sends what is different since:
##   - a node that moved or was hidden / shown (`_roll` looks at all of them, about twice a second; one that moves is looked
##     at for every snapshot and drawn smoothly by NetCoop, its last place goes out once more, surely);
##   - a node that came (a whole branch of it: class, plain properties, meshes, materials), went, or changed its parent;
##   - the plain values of scripts (story, players, van, things): the guest's own phone, thoughts, lists and prompts read
##     them as on one PC. Its world runs no scripts, so nothing there answers back.
## Only data crosses the line: no objects are decoded (Godot's allow_objects stays off), classes come from a short list.

const ROLL_S := 0.5                  ## a look at every node takes this long
const STATE_S := 1.5                 ## ... at every script's values
const SETTLE := 12                   ## snapshots without a move: it stands
const NEAR := 160.0                  ## m from Player 2: beyond it a moving thing is sent ten times rarer
const CHUNK := 400                   ## changes in one message

const NO_NODE := ["AudioStreamPlayer3D", "AudioStreamPlayer2D", "AudioStreamPlayer", "Timer", "SubViewport", "Camera3D", "HTTPRequest", "AnimationPlayer"]
const RES_OK := ["Material", "Mesh", "Texture", "Shape3D", "Image", "Shader", "Gradient", "Curve", "MultiMesh", "LabelSettings", "Font", "Skin", "Environment"]
const SKIP_PROP := ["script", "owner", "multiplayer", "scene_file_path", "unique_name_in_owner", "editor_description", "name",
	"process_mode", "process_physics_priority", "process_priority", "physics_interpolation_mode", "disable_mode"]
## Player 2's body and view have their own way (NetCoop), and what each PC's own screen made belongs to it.
const NOT_OF_PLAYER := ["index", "dev", "yaw", "pitch", "eye_height", "crouching", "seat_role", "prompt_text", "_seat_yaw", "_plan_vel", "_shove",
	"base_fov", "net_predict", "net_hold", "bob_offset", "bob_t", "cam_roll", "zoom", "_was_on_floor", "phone_older"]
const NOT_OF_STORY := ["_t"]
## Values that name another node (their own prompt, the thing in the hands); everything else that is an object stays home.
const REFS := ["held", "current_target", "guiding", "crane", "ladder", "towing", "bench"]

var net: NetCoop
var boot: Boot
var nodes: Array = []                ## number -> node (on both PCs)
var ids := {}                        ## instance id -> number
var _xf: Array = []                  ## host: the transform last sent for good
var _vis: PackedByteArray = []
var _look := {}                      ## host: number -> [mesh, material, text ...] last sent
var _up: PackedInt32Array = []       ## host: the parent's number
var _hot := {}                       ## host: number -> snapshots since it moved
var _own := {}                       ## numbers NetCoop places itself (players, the van, its wheels)
var _at := 0
var _came: Array = []                ## host: nodes that came in since the last message
var _went := {}
var _res := {}                       ## host: resource instance id -> number / guest: number -> resource
var _res_keep: Array = []            ## host: so that no instance id is ever given twice
var _scripted: Array = []            ## [object, kind, id key]
var _state := {}                     ## host: key -> {name: value last sent}
var _state_at := 0
var _names := {}                     ## script -> its plain variables
var _live := false                   ## the guest has everything up to now
var _tick := 0
var stats := {"moves": 0, "came": 0, "went": 0, "moved_home": 0, "states": 0, "bytes": 0, "bad": 0, "us": 0}
var built := 0                       ## what the world looked like when it was numbered: equal on both, or nothing fits
var _marks := PackedInt32Array()
var cut := {}                        ## test only: kinds of news the host keeps to itself (the link broken on purpose)


func setup(n: NetCoop) -> void:
	net = n
	boot = n.boot
	name = "NetMirror"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_number(boot.world, -1)
	for p in boot.players:
		_own[ids[p.get_instance_id()]] = true
	_own[ids[boot.camper.get_instance_id()]] = true
	for w in net.wheels:
		_own[ids[(w as Node).get_instance_id()]] = true
	_marks.resize(nodes.size())
	for i in nodes.size():
		var nd: Node = nodes[i]
		var h := hash(nd.get_class()) ^ (nd.get_child_count() * 7919)
		if nd is MeshInstance3D and (nd as MeshInstance3D).mesh != null:
			var ab := (nd as MeshInstance3D).mesh.get_aabb()
			h ^= hash(Vector3i((ab.size * 50.0).round()))
			var m := (nd as MeshInstance3D).get_active_material(0) as BaseMaterial3D if (nd as MeshInstance3D).mesh.get_surface_count() > 0 else null
			if m != null:
				h ^= m.albedo_color.to_rgba32()
		_marks[i] = h & 0x7fffffff
	built = hash(_marks)
	if net.is_host:
		boot.get_tree().node_added.connect(_on_came)
		boot.get_tree().node_removed.connect(_on_went)
		Sfx.heard = _on_sound
		var p2: PlayerRig = boot.players[1]
		p2.message.connect(func(t: String, s: float): tell("message", [t, s]))
		p2.speech.connect(func(w: String, t: String, s: float): tell("speech", [w, t, s]))
		p2.messages_cleared.connect(func(): tell("cleared", []))
	print("[mirror] %d nodes numbered, %d scripts, mark %d" % [nodes.size(), _scripted.size(), built])


func _exit_tree() -> void:
	if net != null and net.is_host:
		Sfx.heard = Callable()


func _skips(n: Node) -> bool:
	return n.get_class() in NO_NODE


func _number(n: Node, up: int) -> void:
	if _skips(n):
		return
	var i := nodes.size()
	_book(n, i, up)
	for c in n.get_children():
		_number(c, i)


func _book(n: Node, i: int, up: int) -> void:
	while nodes.size() <= i:
		nodes.append(null)
		_xf.append(Transform3D())
		_vis.append(1)
		_up.append(-1)
	nodes[i] = n
	ids[n.get_instance_id()] = i
	_up[i] = up
	if n is Node3D:
		_xf[i] = (n as Node3D).transform
		_vis[i] = 1 if (n as Node3D).visible else 0
		var l := _looks(n)
		if not l.is_empty():
			_look[i] = l
	if n.get_script() != null and not (n is TrafficCar and n.get_script().resource_path == ""):
		_scripted.append(n)


func node(i: int) -> Node:
	if i < 0 or i >= nodes.size() or not is_instance_valid(nodes[i]):
		return null
	return nodes[i]


func id_of(n: Variant) -> int:
	return int(ids.get((n as Object).get_instance_id(), -1)) if is_instance_valid(n) else -1


# --- host: what is new ------------------------------------------------------------

func _on_came(n: Node) -> void:
	if ids.has(n.get_instance_id()) or boot.world.is_ancestor_of(n):
		_came.append(n)


func _on_went(n: Node) -> void:
	var i := int(ids.get(n.get_instance_id(), -1))
	if i >= 0:
		_went[i] = true


func _on_sound(what: Array) -> void:
	if _live:
		tell("sound", what)


func tell(what: String, data: Array) -> void:
	if net.connected and not cut.has(what):
		net.send(&"rx_news", [what, data])


## The guest has numbered its world and says how it looks.
func guest_ready(mark: int, marks: PackedInt32Array) -> void:
	var odd := 0
	if mark != built:
		for i in mini(marks.size(), _marks.size()):
			if marks[i] != _marks[i]:
				odd += 1
				if odd <= 5 and node(i) != null:
					print("[mirror] differs: %d %s" % [i, node(i).get_path()])
		push_error("[mirror] the two worlds are not the same: %d of %d nodes, sizes %d and %d" % [odd, _marks.size(), marks.size(), _marks.size()])
	print("[mirror] RESULT same world: %s (%d differ)" % [mark == built, odd])
	# the first word: all that happened on this side since both were built
	_flush_tree()
	_roll(nodes.size())
	_state_roll(_scripted.size())
	_live = true
	tell("ready", [])


func marks() -> Array:
	return [built, _marks]


## Every physics tick on the host.
func host_tick() -> void:
	if not _live or not net.connected:
		return
	var t0 := Time.get_ticks_usec()
	_tick += 1
	_flush_tree()
	_roll(ceili(nodes.size() / (ROLL_S * 60.0)))
	_state_roll(ceili(_scripted.size() / (STATE_S * 60.0)))
	if _tick % 5 == 0:
		_people()
	stats.us = maxi(stats.us, Time.get_ticks_usec() - t0)


## What the screens read all the time goes out twelve times a second.
func _people() -> void:
	var out := []
	for o: Object in [boot.players[1], boot.players[0], boot.story, boot.map_state]:
		_state_of(o, out)
	for b in get_tree().get_nodes_in_group("car_bubbles"):
		_state_of(b, out)
	if not out.is_empty():
		tell("state", out)


func _flush_tree() -> void:
	var gone := []
	for i: int in _went:
		var n := node(i)
		if n == null or not n.is_inside_tree() or n.is_queued_for_deletion():
			gone.append(i)
			if n == null:
				_forget(i)
	_went.clear()
	var home := []
	var new := []
	var bag: Array = []
	for n: Variant in _came:
		if not is_instance_valid(n) or not (n as Node).is_inside_tree() or n.is_queued_for_deletion():
			continue
		var nd := n as Node
		var up := id_of(nd.get_parent())
		var i := id_of(nd)
		if i >= 0:
			if i in gone:
				gone.erase(i)
			if up >= 0 and _up[i] != up:
				_up[i] = up
				home.append([i, up, (nd as Node3D).transform if nd is Node3D else Transform3D()])
				if nd is Node3D:
					_xf[i] = (nd as Node3D).transform
			continue
		if up < 0 or _skips(nd):         # its parent comes itself and brings it along
			continue
		var d := _describe(nd, up, bag)
		if not d.is_empty():
			new.append([up, d])
	_came.clear()
	if not new.is_empty():
		stats.came += new.size()
		tell("came", [bag, new])
	if not home.is_empty():
		stats.moved_home += home.size()
		tell("home", home)
	if not gone.is_empty():
		stats.went += gone.size()
		tell("went", gone)


func _forget(i: int) -> void:
	_hot.erase(i)
	_look.erase(i)
	_state.erase(i)


func _looks(n: Node) -> Array:
	if n is MeshInstance3D:
		return [(n as MeshInstance3D).mesh, (n as MeshInstance3D).material_override]
	if n is Label3D:
		return [(n as Label3D).text, (n as Label3D).modulate]
	if n is Light3D:
		return [(n as Light3D).light_energy, (n as Light3D).light_color]
	return []


## Looks at the next `count` nodes.
func _roll(count: int) -> void:
	var sure := []
	var seen := []
	var looks := []
	var bag: Array = []
	for _k in mini(count, nodes.size()):
		_at = (_at + 1) % nodes.size()
		var i := _at
		if not is_instance_valid(nodes[i]):
			continue
		var n := nodes[i] as Node3D
		if n == null or not n.is_inside_tree():
			continue
		var v := 1 if n.visible else 0
		if v != _vis[i]:
			_vis[i] = v
			seen.append(i if v == 1 else -i)
		if not _own.has(i) and not _hot.has(i) and n.transform != _xf[i]:
			if _live:
				_hot[i] = 0
			_xf[i] = n.transform
			sure.append([i, n.transform])
		if _look.has(i):
			var l := _looks(n)
			if l != _look[i]:
				_look[i] = l
				looks.append([i, _enc(l, bag)])
	_tell_much("place", sure)
	if not seen.is_empty():
		tell("seen", seen)
	if not looks.is_empty():
		tell("looks", [bag, looks])


func _tell_much(what: String, list: Array) -> void:
	for k in range(0, list.size(), CHUNK):
		tell(what, list.slice(k, k + CHUNK))


## For a snapshot: whatever moves now, number -> transform.
func moves() -> Dictionary:
	var out := {}
	if not _live or cut.has("place"):
		return out
	var rest := []
	var p2: Vector3 = boot.players[1].global_position
	for i: int in _hot.keys():
		var n := node(i) as Node3D
		if n == null or not n.is_inside_tree():
			_hot.erase(i)
			continue
		var far: bool = _hot[i] >= 0 and (i + _tick) % 10 > 1 and n.global_position.distance_to(p2) > NEAR
		if far:
			continue
		if n.transform == _xf[i]:
			_hot[i] += 1
			if _hot[i] >= SETTLE:
				_hot.erase(i)
				rest.append([i, n.transform])
				continue
		else:
			_hot[i] = 0
			_xf[i] = n.transform
		if n.is_visible_in_tree():
			out[i] = n.transform
	stats.moves = maxi(stats.moves, out.size())
	_tell_much("place", rest)
	return out


# --- host: a new branch in plain data -------------------------------------------------

func _describe(n: Node, up: int, bag: Array) -> Dictionary:
	var i := nodes.size()
	_book(n, i, up)
	var d := {"i": i, "c": n.get_class(), "n": String(n.name), "p": _props(n, SKIP_PROP, bag)}
	var s := n.get_script() as Script
	if s != null:
		d["s"] = _script_name(s)
		var g := []
		for x in n.get_groups():
			if not String(x).begins_with("_"):
				g.append(String(x))
		d["g"] = g
	var kids := []
	for c in n.get_children():
		if not _skips(c) and not c.is_queued_for_deletion() and not ids.has(c.get_instance_id()):
			kids.append(_describe(c, i, bag))
	d["k"] = kids
	return d


## [path] or [path, class inside]; the nearest one with a file of its own.
func _script_name(s: Script) -> Array:
	while s != null:
		if s.resource_path.begins_with("res://") and not s.resource_path.contains("::"):
			return [s.resource_path]
		if s == JunctionJam.Car:
			return ["res://scripts/world/JunctionJam.gd", "Car"]
		s = s.get_base_script()
	return []


func _props(o: Object, skip: Array, bag: Array) -> Dictionary:
	var out := {}
	var cls := o.get_class()
	for p in o.get_property_list():
		var nm: String = p["name"]
		if not int(p["usage"]) & PROPERTY_USAGE_STORAGE or int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE or nm in skip or nm.begins_with("metadata/"):
			continue
		var v: Variant = o.get(nm)
		var usual: Variant = ClassDB.class_get_property_default_value(cls, nm)
		if v == null or (typeof(v) == typeof(usual) and v == usual):
			continue
		var e: Variant = _enc(v, bag)
		if e != null:
			out[nm] = e
	return out


## Plain data; a resource becomes {"§": number} and its own data goes into the bag once.
func _enc(v: Variant, bag: Array) -> Variant:
	match typeof(v):
		TYPE_OBJECT:
			var r := v as Resource
			if r == null:
				return null
			if not RES_OK.any(func(c: String) -> bool: return r.is_class(c)) or r.is_class("ViewportTexture"):
				return null
			var key := r.get_instance_id()
			if not _res.has(key):
				var i := _res.size()
				_res[key] = i
				_res_keep.append(r)
				if r.resource_path.begins_with("res://") and not r.resource_path.contains("::"):
					bag.append([i, r.resource_path])
				else:
					var p := _props(r, ["resource_path", "resource_name", "resource_local_to_scene", "script"], bag)
					bag.append([i, r.get_class(), p])      # after what it is made of
			return {"§": _res[key]}
		TYPE_ARRAY:
			var a := []
			for x in v:
				a.append(_enc(x, bag))
			return a
		TYPE_DICTIONARY:
			var d := {}
			for k in v:
				d[k] = _enc(v[k], bag)
			return d
		TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID, TYPE_NODE_PATH:
			return null
	return v


# --- host: the values of scripts ------------------------------------------------------

func _state_roll(count: int) -> void:
	var out := []
	var p2: Vector3 = boot.players[1].global_position
	for _k in mini(count, _scripted.size()):
		_state_at = (_state_at + 1) % _scripted.size()
		var o: Variant = _scripted[_state_at]
		if not is_instance_valid(o) or not (o as Node).is_inside_tree() or o is PlayerRig:
			continue
		if o is TrafficCar and (o as Node3D).global_position.distance_to(p2) > 40.0:
			continue
		_state_of(o, out)
	if not out.is_empty():
		tell("state", out)


func _names_of(o: Object) -> Array:
	var s: Script = o.get_script()
	if not _names.has(s):
		var list := []
		for p in o.get_property_list():
			if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
				var nm: String = p["name"]
				if (o is PlayerRig and nm in NOT_OF_PLAYER) or (o is Story and nm in NOT_OF_STORY):
					continue
				if o is PlayerRig and nm in REFS:
					list.append(nm)
				elif int(p["type"]) in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_STRING_NAME, TYPE_VECTOR2, TYPE_VECTOR3, TYPE_COLOR, TYPE_ARRAY, TYPE_DICTIONARY, TYPE_NIL]:
					list.append(nm)
		_names[s] = list
	return _names[s]


func _key(o: Object) -> int:
	return -2 if o == boot.story else -3 if o == boot.map_state else id_of(o)


func _state_of(o: Object, out: Array) -> void:
	var key := _key(o)
	if key == -1:
		return
	var had: Dictionary = _state.get_or_add(key, {})
	var new := {}
	for nm: String in _names_of(o):
		var v: Variant = o.get(nm)
		if o is PlayerRig and nm in REFS:
			v = id_of(v) if v != null and is_instance_valid(v) else -1
		elif not _plain(v, 0):
			continue
		if had.has(nm) and typeof(had[nm]) == typeof(v) and had[nm] == v:
			continue
		had[nm] = v.duplicate(true) if v is Array or v is Dictionary else v
		new[nm] = had[nm]
	if not new.is_empty():
		stats.states += 1
		out.append([key, new])


func _plain(v: Variant, deep: int) -> bool:
	match typeof(v):
		TYPE_NIL, TYPE_OBJECT, TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID:
			return false
		TYPE_ARRAY:
			if deep > 4 or (v as Array).size() > 200 or (v as Array).get_typed_builtin() == TYPE_OBJECT:
				return false
			for x in v:
				if x != null and not _plain(x, deep + 1):
					return false
		TYPE_DICTIONARY:
			if deep > 4 or (v as Dictionary).size() > 200:
				return false
			for k in v:
				if not _plain(k, deep + 1) or (v[k] != null and not _plain(v[k], deep + 1)):
					return false
	return true


# --- guest ----------------------------------------------------------------------------

func hear(what: String, data: Array) -> void:
	match what:
		"ready":
			_live = true
			print("[mirror] RESULT the guest has the host's world")
		"place":
			for m in data:
				var n := node(int(m[0])) as Node3D
				if n != null:
					n.transform = m[1]
		"seen":
			for i: int in data:
				var n := node(absi(i)) as Node3D
				if n != null:
					n.visible = i > 0
		"looks":
			_unpack(data[0])
			for m in data[1]:
				_set_looks(node(int(m[0])), _dec(m[1]))
		"came":
			_unpack(data[0])
			for m in data[1]:
				var up := node(int(m[0]))
				if up != null:
					var late := []
					up.add_child(_make(m[1], int(m[0]), late))
					for l: Array in late:          # its script comes once it stands: nothing of it starts by itself
						_dress(l[0], l[1])
				else:
					stats.bad += 1
			stats.came += (data[1] as Array).size()
		"home":
			for m in data:
				var n := node(int(m[0]))
				var up := node(int(m[1]))
				if n == null or up == null:
					stats.bad += 1
					continue
				if n.get_parent() != up:
					n.reparent(up, false)
				if n is Node3D:
					(n as Node3D).transform = m[2]
		"went":
			for i: int in data:
				var n := node(i)
				if n != null and not n is PlayerRig:
					n.queue_free()
			stats.went += data.size()
		"state":
			for m in data:
				_set_state(int(m[0]), m[1])
		"sound":
			Sfx.play3d(data[0], data[1], data[2], data[3], data[4])
		"message":
			boot.players[1].message.emit(data[0], data[1])
		"speech":
			boot.players[1].speech.emit(data[0], data[1], data[2])
		"cleared":
			boot.players[1].messages_cleared.emit()


## Between two snapshots.
func draw_moves(a: Dictionary, b: Dictionary, k: float) -> void:
	for i: int in b:
		var n := node(i) as Node3D
		if n != null:
			n.transform = (a[i] as Transform3D).interpolate_with(b[i], k) if a.has(i) else b[i]


func _set_looks(n: Node, l: Array) -> void:
	if n is MeshInstance3D:
		(n as MeshInstance3D).mesh = l[0]
		(n as MeshInstance3D).material_override = l[1]
	elif n is Label3D:
		(n as Label3D).text = l[0]
		(n as Label3D).modulate = l[1]
	elif n is Light3D:
		(n as Light3D).light_energy = l[0]
		(n as Light3D).light_color = l[1]


func _set_state(key: int, new: Dictionary) -> void:
	var o: Object = boot.story if key == -2 else boot.map_state if key == -3 else node(key)
	if o == null or o.get_script() == null:
		return
	stats.states += 1
	for nm: String in new:
		var v: Variant = new[nm]
		if o is PlayerRig and nm in REFS:
			var n := node(int(v))
			if n != null and n.get_script() == null:
				n = null
			o.set(nm, n)
		elif v is Array and o.get(nm) is Array:
			(o.get(nm) as Array).assign(v)
		else:
			o.set(nm, v)
	if key == -2:
		(o as Story).objective_changed.emit()


func _unpack(bag: Array) -> void:
	for b in bag:
		if b.size() == 2:
			if String(b[1]).begins_with("res://") and ResourceLoader.exists(b[1]):
				_res[int(b[0])] = load(b[1])
			continue
		var cls := String(b[1])
		if not RES_OK.any(func(c: String) -> bool: return ClassDB.is_parent_class(cls, c)) or not ClassDB.can_instantiate(cls):
			stats.bad += 1
			continue
		var r := ClassDB.instantiate(cls) as Resource
		for nm: String in b[2]:
			r.set(nm, _dec(b[2][nm]))
		_res[int(b[0])] = r


func _dec(v: Variant) -> Variant:
	if v is Array:
		return (v as Array).map(_dec)
	if v is Dictionary:
		if v.has("§"):
			return _res.get(int(v["§"]))
		var d := {}
		for k in v:
			d[k] = _dec(v[k])
		return d
	return v


func _make(d: Dictionary, up: int, late: Array) -> Node:
	var cls := String(d["c"])
	var n: Node = ClassDB.instantiate(cls) if ClassDB.is_parent_class(cls, "Node3D") or cls == "Node" or ClassDB.is_parent_class(cls, "Control") else null
	if n == null:
		n = Node.new()
	n.name = d["n"]
	for nm: String in d["p"]:
		n.set(nm, _dec(d["p"][nm]))
	if n is RigidBody3D:
		(n as RigidBody3D).disable_mode = CollisionObject3D.DISABLE_MODE_MAKE_STATIC
	elif n is PhysicsBody3D:
		(n as PhysicsBody3D).disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
	_book(n, int(d["i"]), up)
	if d.has("s"):
		late.append([n, d])
	for k in d["k"]:
		n.add_child(_make(k, int(d["i"]), late))
	return n


func _dress(n: Node, d: Dictionary) -> void:
	var s: Array = d["s"]
	if s.is_empty() or not String(s[0]).begins_with("res://scripts/") or not ResourceLoader.exists(s[0]):
		return
	var sc := load(s[0]) as Script
	if s.size() > 1:
		sc = sc.get_script_constant_map().get(s[1]) as Script
	if sc == null or not n.is_class(sc.get_instance_base_type()):
		return
	n.set_script(sc)
	for g: String in d["g"]:
		n.add_to_group(g)
