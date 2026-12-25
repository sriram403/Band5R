class_name EngineNote
extends NoiseLoop

## The pushy driver in the knot can't wait: "vroom, vroom" as his car rocks (JunctionJam.Car._position_on_road).
## Child of his car; silent once he is out of the knot.

const BLIP := 4.2                ## rad/s, the same as the rocking
const AHEAD := 0.2               ## s from working a sample out to hearing it (NoiseLoop's buffer)

var car: JunctionJam.Car


func _init() -> void:
	name = "EngineNote"
	kind = Kind.ENGINE
	volume_db = -11.0                # the horn: -5
	max_distance = 40.0
	position = Vector3(0, 0.8, -1.2)


func _ready() -> void:
	super()
	car = get_parent() as JunctionJam.Car


func _process(delta: float) -> void:
	target = 1.0 if car != null and car.active and car.knot else 0.0
	if target > 0.0:
		if car.speed < 0.05 and car.order != JunctionJam.BACK:
			pitch = rev(float(Engine.get_physics_frames()) / 60.0 + AHEAD)
		else:
			pitch = 1.3 + car.speed * 0.25
	super(delta)


## 1 idling .. 2.8 the foot down, at the moment `t`.
static func rev(t: float) -> float:
	return 1.0 + 1.8 * maxf(0.0, sin(t * BLIP))
