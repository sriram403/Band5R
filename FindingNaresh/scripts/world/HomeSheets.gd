extends RefCounted
## Naresh's drawings over the bench in P1's garage: what to do, drawn in black with red arrows, two or three words under
## each. Every sheet is a node whose +Z faces the reader. (No class_name: preload it.)

const INK := Color(0.09, 0.09, 0.10)
const PAPER := Color(0.95, 0.95, 0.94)


static func _m(c: Color) -> Material:
	return ToonMat.make(c, 0.0)


static func _red() -> Material:
	return _m(Color(0.84, 0.07, 0.09))


static func _box(n: Node3D, x: float, y: float, w: float, h: float, mat: Material, z := 0.012, turn := 0.0) -> void:
	n.add_child(Build.box(Vector3(w, h, 0.004), mat, Vector3(x, y, z), Vector3(0, 0, turn), "Ink"))


static func _disc(n: Node3D, x: float, y: float, r: float, mat: Material, z := 0.012) -> void:
	n.add_child(Build.cyl(r, 0.004, mat, Vector3(x, y, z), Vector3(90, 0, 0), 28, "Ink"))


## `turn`: degrees, 0 points right.
static func _arrow(n: Node3D, x: float, y: float, l: float, turn: float, thick := 0.022) -> void:
	var d := Vector2.from_angle(deg_to_rad(turn))
	_box(n, x - d.x * 0.02, y - d.y * 0.02, l - 0.04, thick, _red(), 0.022, turn)
	var tip := PrismMesh.new()
	tip.size = Vector3(thick * 3.0, thick * 2.6, 0.004)
	n.add_child(Build.node(tip, _red(), Transform3D(Basis(Vector3.BACK, deg_to_rad(turn - 90.0)),
		Vector3(x + d.x * l * 0.5, y + d.y * l * 0.5, 0.022)), "Tip"))


static func _wheel(n: Node3D, x: float, y: float, r: float, nuts: Material) -> void:
	_disc(n, x, y, r, _m(INK))
	_disc(n, x, y, r * 0.60, _m(PAPER), 0.014)
	_disc(n, x, y, r * 0.16, _m(INK), 0.016)
	for k in 5:
		var a := TAU * k / 5.0 + PI * 0.5
		_disc(n, x + cos(a) * r * 0.38, y + sin(a) * r * 0.38, r * 0.085, nuts, 0.016)


## The front corner of the van from the side: nose to the right, an arch.
static func _corner(n: Node3D, x: float, y: float) -> void:
	_box(n, x, y + 0.13, 0.42, 0.10, _m(INK))
	_box(n, x - 0.12, y + 0.24, 0.18, 0.14, _m(INK))
	_box(n, x - 0.10, y + 0.24, 0.10, 0.08, _m(PAPER), 0.014)
	_disc(n, x + 0.02, y, 0.125, _m(PAPER), 0.014)


static func _hub(n: Node3D, x: float, y: float) -> void:
	_disc(n, x, y, 0.032, _m(INK), 0.018)
	for k in 16:
		var a := TAU * k / 16.0
		_disc(n, x + cos(a) * 0.10, y + sin(a) * 0.10, 0.006, _m(INK), 0.018)


static func _jack(n: Node3D, x: float, y: float, h: float) -> void:
	for s in [-1.0, 1.0]:
		var a: float = rad_to_deg(atan2(h * 0.5, 0.075)) * s
		_box(n, x - 0.0375, y + h * 0.5 + s * h * 0.25, 0.10, 0.012, _m(INK), 0.018, a)
		_box(n, x + 0.0375, y + h * 0.5 + s * h * 0.25, 0.10, 0.012, _m(INK), 0.018, -a)
	_box(n, x, y, 0.08, 0.012, _m(INK), 0.018)
	_box(n, x + 0.12, y + h * 0.5, 0.09, 0.008, _m(INK), 0.018)


static func _words(n: Node3D, number: String, text: String, w: float, h: float) -> void:
	for e in [[number, Vector3(-w * 0.5 + 0.055, h * 0.5 - 0.055, 0.016), 0.085], [text, Vector3(0, -h * 0.5 + 0.045, 0.016), 0.052]]:
		var l := Build.label3d(e[0], e[1], Vector3.ZERO, e[2], INK)
		l.outline_size = 0
		l.name = "Words"
		n.add_child(l)


static func sheet(what: String, number: String, text: String, w := 0.56, h := 0.62) -> Node3D:
	var n := Node3D.new()
	n.name = "Sheet_" + what
	n.add_child(Build.box(Vector3(w, h, 0.012), _m(PAPER), Vector3(0, 0, 0.002), Vector3.ZERO, "Paper"))
	for s in [-1.0, 1.0]:
		_disc(n, s * (w * 0.5 - 0.025), h * 0.5 - 0.022, 0.009, _m(INK))
	var ink := _m(INK)
	var paper := _m(PAPER)
	match what:
		"wheel":
			_corner(n, -0.06, 0.02)
			_hub(n, -0.04, 0.02)
			_wheel(n, 0.19, -0.13, 0.085, ink)
			_arrow(n, 0.08, -0.06, 0.13, 146.0)
		"nuts":
			_wheel(n, 0.0, 0.03, 0.19, _red())
			# the brace on the top nut
			_box(n, 0.09, 0.155, 0.19, 0.016, ink, 0.020, 30.0)
			_box(n, 0.175, 0.13, 0.016, 0.14, ink, 0.020)
			_arrow(n, 0.225, 0.10, 0.14, -90.0)
		"down":
			_corner(n, 0.03, 0.02)
			_wheel(n, 0.05, 0.02, 0.10, ink)
			_box(n, 0.0, -0.10, 0.48, 0.010, ink)
			_jack(n, -0.13, -0.09, 0.11)
			_arrow(n, -0.215, -0.02, 0.13, -90.0)
		"tape":
			# a hose with a split and drops, and the same wrapped round
			for e in [[0.13, false], [-0.09, true]]:
				var y: float = e[0]
				_box(n, 0, y, 0.44, 0.055, ink)
				if e[1]:
					for k in 5:
						_box(n, -0.07 + k * 0.035, y, 0.026, 0.085, paper, 0.016, 12.0)
						_box(n, -0.07 + k * 0.035, y, 0.004, 0.085, ink, 0.018, 12.0)
					_disc(n, 0.13, y + 0.02, 0.055, ink, 0.020)
					_disc(n, 0.13, y + 0.02, 0.026, paper, 0.022)
				else:
					_box(n, 0, y - 0.012, 0.07, 0.014, _red(), 0.016, 8.0)
					for k in 3:
						_disc(n, 0.004 * k, y - 0.05 - k * 0.03, 0.011 - k * 0.002, _red())
			_arrow(n, -0.17, 0.02, 0.10, -90.0)
		"coolant":
			# the nose from the side, its lid up, the jug over the cap
			_box(n, -0.02, -0.08, 0.30, 0.14, ink)
			_box(n, -0.17, 0.06, 0.10, 0.28, ink)
			_box(n, -0.055, 0.075, 0.18, 0.016, ink, 0.012, 62.0)
			_disc(n, 0.08, -0.004, 0.018, _red(), 0.018)
			_wheel(n, -0.07, -0.15, 0.055, ink)
			_box(n, 0.17, 0.17, 0.11, 0.13, ink, 0.012, 40.0)
			_box(n, 0.17, 0.17, 0.07, 0.05, paper, 0.014, 40.0)
			_arrow(n, 0.095, 0.075, 0.11, -100.0)
		"fuel":
			# the van's left side: the filler low behind the cab, the can at it
			_box(n, -0.02, 0.10, 0.46, 0.17, ink)
			_box(n, -0.20, 0.05, 0.10, 0.09, ink)
			for k in 3:
				_box(n, -0.13 + k * 0.12, 0.13, 0.085, 0.055, paper, 0.014)
			_wheel(n, -0.15, 0.0, 0.045, ink)
			_wheel(n, 0.12, 0.0, 0.045, ink)
			_disc(n, 0.13, 0.075, 0.016, _red(), 0.018)
			_box(n, 0.05, -0.13, 0.10, 0.12, ink)
			_box(n, 0.05, -0.145, 0.07, 0.012, paper, 0.014)
			_box(n, 0.08, -0.060, 0.025, 0.04, ink)
			_arrow(n, 0.13, -0.035, 0.12, 90.0)
	Build.join(n)
	_words(n, number, text, w, h)
	return n
