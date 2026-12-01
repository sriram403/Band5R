class_name TowerMap
extends Node3D

## #7 L5 (notes/watchtower/spec.md, review #9 / #13): the paper map, fallen at the foot of the watchtower on the
## keeper's pile when its carrier was taken there. Lying on the ground, folded; E / X picks it up and it is that
## player's again. While it lies here MapState.holder is -2 (only this pickup has it; the desk at P2's is -1).

const FALL_S := 0.45             ## s it takes to flutter down onto the ground
const SIZE := Vector3(0.3, 0.02, 0.2)

var rest := Vector3.ZERO         ## where it lies on the ground
var landed := false
var _from := Vector3.ZERO
var _t := 0.0
var _yaw := 0.0


static func drop_at(parent: Node, at: Vector3, yaw: float) -> TowerMap:
	var m := TowerMap.new()
	m.name = "TowerMap"
	m.rest = at
	m._yaw = yaw
	parent.add_child(m)
	return m


func _ready() -> void:
	add_to_group("tower_map")
	var paper := ToonMat.make(Color(0.94, 0.88, 0.66), 0.006)
	add_child(Build.box(SIZE, paper, Vector3(0, SIZE.y * 0.5, 0), Vector3.ZERO, "MapSheet"))
	# the fold line and a pencil ring on it, so it reads as Naresh's map, not a card
	add_child(Build.box(Vector3(0.006, 0.003, SIZE.z * 0.98), ToonMat.make(Color(0.62, 0.56, 0.42)), Vector3(0, SIZE.y + 0.001, 0), Vector3.ZERO, "Fold"))
	add_child(Build.box(Vector3(0.09, 0.003, 0.012), ToonMat.make(Color(0.25, 0.25, 0.3)), Vector3(0.07, SIZE.y + 0.001, 0.04), Vector3(0, 30, 0), "Pencil"))
	if not Plant.on("map_pickup_dead"):
		var a := Build.interact_area(Vector3(0.9, 0.5, 0.9), Vector3(0, 0.2, 0), "Pick up the map", _pick, "PickUpMap")
		add_child(a)
	_from = rest + Vector3.UP * 1.4
	global_position = _from
	rotation = Vector3(0.6, _yaw, 0.3)
	print("[cw] the map fell at the pile, %s" % rest)


func _physics_process(delta: float) -> void:
	if landed:
		return
	_t += delta
	var k := clampf(_t / FALL_S, 0.0, 1.0)
	# a paper sheet: it drops, rocking a little, and lands flat
	global_position = _from.lerp(rest, k * k) + Vector3(sin(_t * 14.0) * 0.12 * (1.0 - k), 0, 0)
	rotation = Vector3(0.6 * (1.0 - k), _yaw + 0.4 * (1.0 - k), 0.3 * (1.0 - k) * cos(_t * 11.0))
	if k >= 1.0:
		landed = true
		global_position = rest
		rotation = Vector3(0, _yaw, 0)
		Sfx.play3d("paper_close", rest + Vector3.UP * 0.2, -6.0)


func _pick(p) -> void:
	var ms = get_tree().current_scene.get("map_state")
	if ms == null or ms.holder != -2:
		return
	ms.holder = (p as PlayerRig).index
	ms.changed.emit()
	Sfx.play3d("paper_close", (p as PlayerRig).global_position + Vector3.UP, -2.0)
	(p as PlayerRig).say("The paper map, back off its pile. M opens it.", 3.0)
	print("[cw] P%d picked the map up off the pile" % ((p as PlayerRig).index + 1))
	queue_free()
