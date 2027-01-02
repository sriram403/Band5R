class_name VanStore
extends RefCounted

## The cargo space (List 13): a place inside the van for each thing, with its name and its picture. Big things on two
## shelves over the back wheels, reached through the open back doors or from the aisle; the small tools on the inner
## sides of the doors. A stowed thing is out of the physics, so no crash shakes it out.
## `Camper.storage_slots`: 0 and 1 fuel cans, 2 coolant, 3 the open crate, 4 brake discs (saves keep the numbers).
## The tools are saved by TyreChange.slot_of / put_tool.

const SHELF := 1.24              ## body frame: top of the shelves over the wheels
const UPPER := 1.84              ## top of the brakes' shelf, on the left
const BACK := 2.74               ## z of the shelves' faces to the doors
## accepts, slot in the body's frame, turned (deg), its zone's middle and size, name on the label
const RACK := [
	["can", Vector3(-0.93, SHELF, 2.50), 90.0, Vector3(-0.93, 1.53, 2.50), Vector3(0.23, 0.58, 0.46), "FUEL"],
	["can", Vector3(-0.70, SHELF, 2.50), 90.0, Vector3(-0.70, 1.53, 2.50), Vector3(0.23, 0.58, 0.46), "FUEL"],
	["coolant", Vector3(-0.505, SHELF, 2.50), 90.0, Vector3(-0.505, 1.53, 2.50), Vector3(0.16, 0.58, 0.46), "COOLANT"],
	["any", Vector3(0.75, SHELF, 2.42), 0.0, Vector3(0.75, 1.55, 2.46), Vector3(0.62, 0.62, 0.56), "ANYTHING"],
	["brakes", Vector3(-0.74, UPPER + 0.11, 2.52), 0.0, Vector3(-0.74, 2.10, 2.50), Vector3(0.62, 0.50, 0.46), "BRAKE DISCS"],
]
const OWN := {"fuel_can": "can", "coolant": "coolant", "brake_kit": "brakes"}
const EMPTY := {"can": "A fuel can goes here", "coolant": "The coolant jug goes here", "brakes": "The box of brake discs goes here",
	"any": "Open crate: a wheel, a rock, whatever you bring"}
const ONLY := {"can": "Only a fuel can fits here", "coolant": "Only the coolant jug fits here", "brakes": "Only the box of brake discs fits here",
	"any": "It has its own place in the van"}
## the doors: kind -> side, slot (body frame, doors shut), turned (deg), zone middle and size, prompt name, label, label's place
const TOOLS := {
	"jack": [-1.0, Vector3(-0.39, 1.25, 2.83), Vector3(0, 180, 0), Vector3(-0.53, 1.315, 2.83), Vector3(0.96, 0.40, 0.20), "jack", "JACK", Vector3(-0.53, 1.46, 2.922)],
	"wheel_brace": [-1.0, Vector3(-0.22, 1.72, 2.86), Vector3(0, 0, 90), Vector3(-0.40, 1.84, 2.82), Vector3(0.50, 0.46, 0.18), "wheel brace", "WHEEL BRACE", Vector3(-0.40, 2.12, 2.922)],
	"tape": [1.0, Vector3(0.26, 2.02, 2.885), Vector3(90, 0, 0), Vector3(0.26, 2.02, 2.83), Vector3(0.32, 0.36, 0.16), "tape", "TAPE", Vector3(0.26, 2.17, 2.922)],
	"batteries": [1.0, Vector3(0.26, 1.50, 2.835), Vector3.ZERO, Vector3(0.26, 1.58, 2.82), Vector3(0.32, 0.36, 0.18), "batteries", "TORCH BATTERIES", Vector3(0.26, 1.74, 2.922)],
}
const FACE_IN := Vector3(0, 180, 0)

static var _ink: Material


## Small enough for a holder (the 26 kg box of batteries is a "batteries" too).
static func fits(kind: String, item) -> bool:
	return item != null and item.kind == kind and not item.two_handed


static func slot(van: Camper, kind: String) -> Node3D:
	return van.store.get(kind) as Node3D


static func _white() -> Material:
	return ToonMat.make(Color(0.93, 0.93, 0.94), 0.004)


static func _black() -> Material:
	return ToonMat.make(Color(0.10, 0.10, 0.11), 0.004)


static func _words(text: String, pos: Vector3, rot: Vector3, high: float) -> Label3D:
	var l := Build.label3d(text, pos, rot, high, Color(0.08, 0.08, 0.09))
	l.outline_size = 0
	return l


# --- the shelves -------------------------------------------------------------------------

static func build_rack(van: Camper) -> void:
	var g := Node3D.new()
	g.name = "CargoShelves"
	van._body_root.add_child(g)
	var grey := ToonMat.make(Color(0.30, 0.31, 0.34), 0.006)
	var white := _white()
	var black := _black()
	for s: float in [-1.0, 1.0]:
		g.add_child(Build.box(Vector3(0.64, 0.04, 0.50), grey, Vector3(s * 0.74, SHELF - 0.02, 2.48), Vector3.ZERO, "Shelf"))
		g.add_child(Build.box(Vector3(0.64, 0.44, 0.02), white, Vector3(s * 0.74, 1.00, BACK - 0.012), Vector3.ZERO, "Front"))
		g.add_child(Build.box(Vector3(0.02, 0.44, 0.50), white, Vector3(s * 0.43, 1.00, 2.48), Vector3.ZERO, "Side"))
		g.add_child(Build.box(Vector3(0.64, 0.05, 0.02), black, Vector3(s * 0.74, SHELF + 0.01, BACK), Vector3.ZERO, "Lip"))
		g.add_child(Build.box(Vector3(0.02, 0.05, 0.50), black, Vector3(s * 0.43, SHELF + 0.01, 2.48), Vector3.ZERO, "Lip"))
	# left: the white board the pictures are painted on, the upper shelf on two posts
	g.add_child(Build.box(Vector3(0.64, 1.30, 0.02), white, Vector3(-0.74, SHELF + 0.62, 2.235), Vector3.ZERO, "Board"))
	g.add_child(Build.box(Vector3(0.64, 0.03, 0.48), grey, Vector3(-0.74, UPPER - 0.015, 2.48), Vector3.ZERO, "Upper"))
	g.add_child(Build.box(Vector3(0.64, 0.07, 0.02), white, Vector3(-0.74, UPPER, BACK), Vector3.ZERO, "UpperLip"))
	g.add_child(Build.box(Vector3(0.02, 0.07, 0.48), white, Vector3(-0.43, UPPER, 2.48), Vector3.ZERO, "UpperLip"))
	g.add_child(Build.box(Vector3(0.03, 0.62, 0.03), black, Vector3(-0.435, SHELF + 0.31, 2.725), Vector3.ZERO, "Post"))
	for x: float in [-0.815, -0.585]:       # between can, can and jug
		g.add_child(Build.box(Vector3(0.012, 0.16, 0.44), black, Vector3(x, SHELF + 0.08, 2.48), Vector3.ZERO, "Divider"))
	# right: the crate, open on top, so a wheel stands in it
	for s: float in [-1.0, 1.0]:
		g.add_child(Build.box(Vector3(0.60, 0.16, 0.02), black, Vector3(0.75, SHELF + 0.08, 2.46 + s * 0.26), Vector3.ZERO, "Crate"))
		g.add_child(Build.box(Vector3(0.02, 0.16, 0.50), black, Vector3(0.75 + s * 0.30, SHELF + 0.08, 2.46), Vector3.ZERO, "Crate"))
	for k in RACK.size():
		_rack_place(van, g, k)
	Build.join(g)
	load("res://scripts/vehicle/StoreOutline.gd").add_chest(van)


static func _rack_place(van: Camper, g: Node3D, k: int) -> void:
	var e: Array = RACK[k]
	var what: String = e[0]
	var s := Node3D.new()
	s.name = "Slot%d" % k
	s.position = e[1]
	s.rotation_degrees.y = e[2]
	s.set_meta("accepts", what)
	van._body_root.add_child(s)
	van.storage_slots.append(s)
	var x: float = (e[1] as Vector3).x
	var upper := what == "brakes"
	# its name and picture on the face to the doors, its shape on the board behind it, its name again to the aisle
	g.add_child(_words(e[5], Vector3(x, UPPER if upper else 1.165, BACK + (0.014 if upper else 0.002)), Vector3.ZERO, 0.052 if upper or what == "any" else (0.032 if what == "coolant" else 0.05)))
	if not upper:
		_picture(g, what, Vector3(x, 1.0, BACK), 0.40 if what != "any" else 0.55, 0.0)
	if what != "any":
		_picture(g, what, Vector3(x, (UPPER + 0.24) if upper else SHELF + 0.27, 2.248), 0.9 if what != "coolant" else 0.62, 0.0)
	if upper:
		g.add_child(_words(e[5], Vector3(-0.418, UPPER, 2.48), Vector3(0, 90, 0), 0.052))
	elif what == "any":
		g.add_child(_words(e[5], Vector3(0.418, 1.10, 2.48), Vector3(0, -90, 0), 0.06))
	elif k == 1:
		g.add_child(_words("FUEL   COOLANT", Vector3(-0.418, 1.10, 2.48), Vector3(0, 90, 0), 0.052))
	# held anywhere at the shelves, a can, the jug or the discs go to their own place
	var place_for := func(item) -> Node3D:
		if van.stowed_item(s) == null and van._rack_takes(s, item):
			return s
		return van.free_slot_for(item) if OWN.has(item.kind) and not item.two_handed else null
	var a := Build.interact_area(e[4], e[3], "", func(p): van._take_from(p, s), "RackSlot%d" % k)
	a.collision_layer = 4 | VanCabin.INNER
	a.set_meta("prompt_fn", func(_p) -> String:
		var it := van.stowed_item(s)
		return "Take " + it.label() if it != null else "")
	a.set_meta("blocked_fn", func() -> String: return "" if van.stowed_item(s) != null else EMPTY[what])
	a.set_meta("see_through", true)      # empty, it lets empty hands aim past it
	a.set_meta("held_blocked_fn", func(_p, item) -> String:
		return ONLY[what] if van.stowed_item(s) == null and place_for.call(item) == null else "")
	a.set_meta("held_prompt_fn", func(_p, item) -> String:
		var to: Node3D = place_for.call(item)
		return "" if to == null else "Put away " + item.label() + (" in the crate" if to.get_meta("accepts") == "any" else ""))
	a.set_meta("held_action", func(_p, item, _dt: float, first: bool):
		var to: Node3D = place_for.call(item) if first else null
		if to != null:
			item.stow(to)
			Sfx.play3d("drop", to.global_position, -4.0))
	van._body_root.add_child(a)


# --- the tools on the doors ------------------------------------------------------------------

## The place of one tool on the inner side of its door; `take(p, item)` puts it in the hands.
static func door_place(van: Camper, kind: String, take: Callable) -> Node3D:
	var e: Array = TOOLS[kind]
	var side: float = e[0]
	var doors: Node3D = van.back_doors
	var s := Node3D.new()
	s.name = "Store_" + kind
	s.position = e[1]
	s.rotation_degrees = e[2]
	doors.add_part(side, s)
	van.store[kind] = s
	var zone: Vector3 = e[4]
	doors.add_part(side, Build.box(Vector3(zone.x, zone.y + 0.06, 0.008), _white(), Vector3((e[3] as Vector3).x, (e[3] as Vector3).y + 0.02, 2.925), Vector3.ZERO, "Sign"))
	doors.add_part(side, _words(e[6], (e[7] as Vector3) - Vector3(0, 0, 0.004), FACE_IN, 0.030 if kind == "batteries" else 0.045))
	var pic := Node3D.new()
	pic.position = Vector3((e[3] as Vector3).x, (e[3] as Vector3).y, 2.920)
	_picture(pic, kind, Vector3.ZERO, 1.0, 180.0)
	doors.add_part(side, pic)
	for q: Array in {"jack": [[-0.09, 0.0, 0.17], [0.09, 0.0, 0.17]], "wheel_brace": [[-0.24, 0.225, 0.10], [-0.07, 0.225, 0.10]],
			"tape": [[0.0, -0.02, 0.09]], "batteries": [[0.0, 0.0, 0.18]]}[kind]:
		# a hook with a turned-up lip (the batteries: a little shelf); the thing lies on it
		var at := (e[1] as Vector3) + Vector3(q[0], float(q[1]) - 0.0125, 0)
		var wide := 0.20 if kind == "batteries" else 0.035
		at.z = 2.93 - float(q[2]) * 0.5
		doors.add_part(side, Build.box(Vector3(wide, 0.025, q[2]), _black(), at, Vector3.ZERO, "Hook"))
		doors.add_part(side, Build.box(Vector3(wide, 0.05, 0.014), _black(), at + Vector3(0, 0.024, -float(q[2]) * 0.5), Vector3.ZERO, "Lip"))
	var said: String = e[5]
	var a := Build.interact_area(zone, e[3], said, func(p): take.call(p, van.stowed_item(s)), "StoreArea_" + kind)
	a.collision_layer = 4 | VanCabin.INNER
	a.set_meta("see_through", true)
	a.set_meta("prompt_fn", func(p) -> String: return "Take the " + said if p.seat == null and van.stowed_item(s) != null else "")
	a.set_meta("blocked_fn", func() -> String: return "" if van.stowed_item(s) != null else "The %s goes here" % said if said != "batteries" else "The torch batteries go here")
	a.set_meta("held_prompt_fn", func(_p, item) -> String:
		return "Put the %s away" % said if fits(kind, item) and van.stowed_item(s) == null else "")
	a.set_meta("held_action", func(_p, item, _dt: float, first: bool):
		if first and fits(kind, item) and van.stowed_item(s) == null:
			item.stow(s)
			Sfx.play3d("latch", s.global_position, -5.0))
	van._body_root.add_child(a)
	doors.carry(a, side)
	return s


## The painted shape of the thing at `at`, `k` its size, facing +Z (`turn` 180: facing -Z).
static func _picture(to: Node3D, kind: String, at: Vector3, k: float, turn: float) -> void:
	if _ink == null:
		_ink = ToonMat.make(Color(0.16, 0.16, 0.18), 0.0)
	if kind == "jack" and Plant.on("jack_paint"):
		at.x += 0.05
	var flat := Basis(Vector3.UP, deg_to_rad(turn))
	var put := func(x: float, y: float, w: float, h: float, tilt := 0.0) -> void:
		to.add_child(Build.box(Vector3(w * k, h * k, 0.004), _ink, at + flat * Vector3(x, y, 0) * k, Vector3(0, turn, tilt), "Picture"))
	var ring := func(x: float, y: float, r: float, hole: float) -> void:
		to.add_child(Build.cyl(r * k, 0.004, _ink, at + flat * Vector3(x, y, 0) * k, Vector3(90, 0, 0), 28, "Picture"))
		to.add_child(Build.cyl(hole * k, 0.006, _white(), at + flat * Vector3(x, y, 0) * k, Vector3(90, 0, 0), 24, "Picture"))
	match kind:
		"can":         # seen from its narrow end: body, grip, spout
			put.call(0.0, -0.04, 0.19, 0.42)
			put.call(0.0, 0.20, 0.12, 0.022)
			put.call(-0.05, 0.18, 0.022, 0.05)
			put.call(0.05, 0.18, 0.022, 0.05)
			put.call(0.09, 0.22, 0.04, 0.12, -30.0)
		"coolant":
			put.call(0.0, -0.06, 0.21, 0.30)
			put.call(0.05, 0.13, 0.06, 0.09)
			put.call(-0.04, 0.15, 0.11, 0.024)
			put.call(-0.085, 0.12, 0.024, 0.07)
		"brakes":
			for x: float in [-0.17, 0.0, 0.17]:
				ring.call(x, 0.0, 0.10, 0.032)
		"any":
			for y: float in [-0.10, 0.0, 0.10]:
				put.call(0.0, y, 0.40, 0.055)
			put.call(-0.17, 0.0, 0.05, 0.255)
			put.call(0.17, 0.0, 0.05, 0.255)
		"jack":
			# The centre of the sign includes the crank. Its folded screw sits 14 cm to the left.
			var jack := preload("res://scripts/items/Jack.gd")
			var rise := (jack.FOLDED - 0.03) * 0.5
			var run := sqrt(jack.ARM * jack.ARM - rise * rise)
			for side: float in [-1.0, 1.0]:
				for end: float in [-1.0, 1.0]:
					put.call(-0.14 + side * run * 0.5, end * rise * 0.5, jack.ARM, 0.030, -side * end * rad_to_deg(atan2(rise, run)))
			put.call(-0.14, -rise - 0.005, 0.24, 0.024)
			put.call(-0.14, rise, 0.12, 0.028)
			put.call(-0.05, 0, run * 2.0 + 0.18, 0.024)
			put.call(run + 0.04, -0.05, 0.024, 0.11)
			put.call(run + 0.09, -0.10, 0.10, 0.035)
		"wheel_brace":
			put.call(-0.18, 0.0, 0.05, 0.24)
			put.call(-0.02, 0.115, 0.32, 0.035)
		"tape":
			ring.call(0.0, 0.0, 0.085, 0.040)
		"batteries":
			for x: float in [-0.045, 0.045]:
				put.call(x, -0.03, 0.06, 0.13)
				put.call(x, 0.045, 0.026, 0.022)
