extends Node3D
## Hand-worked light: a first version on the Try list (design/TRAFFIC_NEXT.md).


## Builds the whole small map: ground, roads, cars, van and both players' places.
static func gym(b: GymBuilder) -> Node3D:
	return b._traffic_yard()
