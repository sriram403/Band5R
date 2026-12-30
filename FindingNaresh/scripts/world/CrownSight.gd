extends RefCounted
## Do the crowns of the trees round a place hide it? They have no body, only their trunks have one: a ray goes through
## them. (No class_name: preload it.) The trees are the forest's own (Landscape.scatter_pines, scatter_blobs; the meshes'
## sizes from LevelScatter). Gathered once, while the world is loading; asked a few times a second (KnotEvents).

const CONE_R := 2.6               ## pine: cone, foot at -3.7, tip at +3.7
const CONE_H := 3.7
const BLOB := Vector3(2.7, 2.5, 2.7)

var _at := PackedVector3Array()
var _reach := PackedFloat32Array()      ## m from its middle that the crown takes up at most
var _into: Array[Transform3D] = []
var _pines := 0                         ## the first so many are pines


static func make(middle: Vector3, radius: float) -> RefCounted:
	var s: RefCounted = new()
	s._gather(Landscape.scatter_pines, middle, radius, Vector2(CONE_R, CONE_H).length())
	s._pines = s._at.size()
	s._gather(Landscape.scatter_blobs, middle, radius, BLOB.x)
	return s


func _gather(all: Array[Transform3D], middle: Vector3, radius: float, size: float) -> void:
	var r2 := radius * radius
	for xf in all:
		if xf.origin.distance_squared_to(middle) < r2:
			var k := xf.basis.get_scale()
			_at.append(xf.origin)
			_reach.append(size * maxf(k.x, maxf(k.y, k.z)))
			_into.append(xf.affine_inverse())


## Is there a crown between the two?
func hides(eye: Vector3, to: Vector3) -> bool:
	var way := to - eye
	var l2 := maxf(way.length_squared(), 0.01)
	for i in _at.size():
		var o := _at[i]
		var near := eye + way * clampf((o - eye).dot(way) / l2, 0.0, 1.0)
		if near.distance_squared_to(o) > _reach[i] * _reach[i]:
			continue
		var a := _into[i] * eye
		var b := _into[i] * to
		if i < _pines:
			var two := Geometry3D.get_closest_points_between_segments(a, b, Vector3(0, -CONE_H, 0), Vector3(0, CONE_H, 0))
			if two[0].distance_to(two[1]) < CONE_R * (CONE_H - two[1].y) / (2.0 * CONE_H):
				return true
		else:
			a /= BLOB
			b /= BLOB
			if Geometry3D.get_closest_point_to_segment(Vector3.ZERO, a, b).length_squared() < 1.0:
				return true
	return false
