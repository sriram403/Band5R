extends Workable

## Each catch is a real, aimable order target. The drum owns all travel,
## including reverse travel. A catch is done only while aligned with its mark.
var drum: Workable
var mark: float


static func fit(drive: Workable, center: Vector3, paint: Material) -> void:
	var stops := []
	for i in 3:
		var stop := new()
		stop.install(drive, center + Vector3.RIGHT * (i - 1) * 0.4,
				[0.0, 0.4, 0.75][i], ["Home", "I", "II"][i], paint)
		stops.append(stop)
	var move_load := drive.on_amount
	drive.on_amount = func(value: float):
		move_load.call(value)
		for stop in stops:
			stop._sync()


func install(winch: Workable, at: Vector3, fraction: float, title: String, paint: Material) -> void:
	drum = winch
	mark = fraction
	name = str(drum.name) + title
	label = drum.label + " to " + title
	verb = "wind"
	kind = "work"
	position = at
	stand_fn = func(who): return drum.stand_point_for(who)
	var size := Vector3(0.36, 0.26, 0.16)
	add_child(Build.box(size, paint))
	add_child(Build.label3d(title, Vector3(0, 0, 0.085), Vector3.ZERO, 0.105))
	var hit := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	hit.shape = box
	add_child(hit)
	set_meta("blocked_fn", func(): return "At " + title if is_done else drum.snag(mark))
	drum.get_parent().add_child(self)
	_sync()


func _sync() -> void:
	is_done = is_equal_approx(drum.amount, mark)
	amount = 1.0 if is_done else 0.0


func work_by(who: Node, dt: float) -> void:
	if is_done or dt <= 0.0:
		return
	if not drum.can_turn(who, mark) or not drum.claim_turn():
		return
	if not who in _hands:
		_hands.append(who)
	var before := drum.amount
	drum.amount = move_toward(before, mark, dt / drum.work_s)
	if is_equal_approx(drum.amount, mark) and not Plant.on("workshop_short_stop"):
		drum.amount = mark
	drum.is_done = drum.amount >= 1.0
	drum._moved()
	if is_done:
		Sfx.play3d("bong", global_position, -6.0)
		finished.emit()
	elif int(before * 12) != int(drum.amount * 12):
		Sfx.play3d("tick", global_position, -8.0)
