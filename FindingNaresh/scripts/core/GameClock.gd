class_name GameClock
extends RefCounted

## The game's own clock: milliseconds of game time, summed from the physics
## step (Boot._physics_process ticks it). Game timers that once read the PC's
## clock (Time.get_ticks_msec) read this instead, so they keep step with every
## other clock in the game: it stops while the game is paused, and it runs
## faster when a test runs the whole game faster (Engine.time_scale, the test
## speed, the user's decision 2026-12-01: shrink every wait and speed every
## mover by one factor). At 1x in a real game it matches the PC's clock.

static var _ms := 0.0


static func ms() -> int:
	if Plant.on("pc_clock"):
		return Time.get_ticks_msec()
	return int(_ms)


static func tick(delta: float) -> void:
	_ms += delta * 1000.0
