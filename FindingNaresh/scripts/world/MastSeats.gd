extends "res://scripts/world/TogetherSeat.gd"
## Three places on the edge of the mast's deck, legs over (#16, afterwards).
## Local -Z looks out; the middle one is Naresh's.

const DECK := 0.55
var mast: Node


func _init() -> void:
	super()
	for c in get_children():
		if c is Area3D:
			c.position = Vector3(0, 0.8, 0.25)
			c.set_meta("prompt", "Sit on the edge")
		else:
			remove_child(c)
			c.free()


func _blocked(p: PlayerRig) -> String:
	if not mast._story.flags.has("mast_done"):
		return "Not in this storm"
	return "Hands full - put it down first" if p.held != null else super(p)


func _place(side: int, seated: bool) -> Transform3D:
	var offset := Vector3(side * SPACING, DECK + 0.08, 0.1) if seated else Vector3(side * SPACING, DECK + 0.05, 1.0)
	return global_transform * Transform3D(Basis.IDENTITY, offset)


## Only once he is up on the deck (CallHome.guide brings him up the ladder).
func invite(nz: Naresh, dt: float) -> bool:
	if naresh_here():
		return true
	if nz.held != null or nz.act != "" or not mast.up_top(nz):
		return false
	var front := _place(0, false).origin
	var to := front - nz.global_position
	to.y = 0.0
	if to.length() > 0.3:
		nz._move(to.normalized() * 1.6, dt)
		return true
	_friend = nz
	_pose(nz, true)
	return true


func save_state() -> Dictionary:
	var out := super()
	out.invited = naresh_here()
	return out
