class_name HoldJob
extends RefCounted
## How far the job this player holds a key on really is (the user, List 15: 5 and 6). PlayerRig (and the tarp's _pull)
## tell it before each tick of a hold; PlayerHUD draws `shown()` as the bar. The one place for it.
## A thing says how far it has come by meta "progress_fn" (player) -> 0..1, or -1 for "nothing to show". Without one its
## prompt's own figures count ("40%", "5 of 20 L"), and with neither there is no bar: nothing here runs by itself.

const DONE_MS := 700             ## a finished bar stands full this long

static var _pct := RegEx.create_from_string("([0-9]+)%")
static var _of := RegEx.create_from_string("([0-9.]+) ?(?:of|/) ?([0-9.]+)")

var done := false                ## the full bar of a finished job is showing
var _u := -1.0
var _node: Node = null
var _frame := -100               ## the physics tick it was last worked in
var _full := false               ## it came to the end in this very hold: nothing more until the key is let go
var _until := 0


static func read(p: PlayerRig, node: Node) -> float:
	if Plant.on("hold_runs"):
		return fmod(GameClock.ms() / 1100.0, 1.0)
	if node.has_meta("progress_fn"):
		return float((node.get_meta("progress_fn") as Callable).call(p))
	if node is Workable:
		return (node as Workable).amount
	var m := _pct.search(p.prompt_text)
	if m != null:
		return m.get_string(1).to_float() / 100.0
	m = _of.search(p.prompt_text)
	if m != null and m.get_string(2).to_float() > 0.0:
		return m.get_string(1).to_float() / m.get_string(2).to_float()
	return -1.0


## The key is held on `node` this tick.
func tick(p: PlayerRig, node: Node) -> void:
	var now := Engine.get_physics_frames()
	if now - _frame > 3 or node != _node:
		_u = -1.0
		_full = false
		_until = 0
	_frame = now
	_node = node
	if _full:
		return
	var v := read(p, node)
	_u = -1.0 if v < 0.0 else clampf(v, 0.0, 1.0)
	if _u >= 0.999:
		_finish()


## The job stopped asking for more. Close to its end that is its end; else it only broke off.
func end() -> void:
	if not _full and _u > 0.95 and Engine.get_physics_frames() - _frame <= 3:
		_finish()
	elif not _full:
		_u = -1.0
	_full = true


func _finish() -> void:
	_full = true
	_u = 1.0
	_until = GameClock.ms() + DONE_MS


## 0..1, or -1: no bar.
func shown() -> float:
	done = GameClock.ms() < _until
	if done:
		return 1.0
	if _full or Engine.get_physics_frames() - _frame > 3:
		return -1.0
	return _u
