class_name NoiseLoop
extends Node3D

## A shaped-noise sound made on the fly, for things there is no sample of:
## pouring (a low gurgle), steam (a bright hiss), wind (a slow, soft rush) and
## water (a babbling river or lapping lake shore).
## Set `target` 0..1 to fade it in and out; nothing is played while silent.

enum Kind { POUR, STEAM, WIND, WATER, HUM, HORN, RAIN, SQUEAL, ENGINE }

const MIX_RATE := 22050.0

var kind := Kind.STEAM
var target := 0.0                  ## desired loudness 0..1
var positional := true
var volume_db := -6.0
var pitch := 1.0                   ## HUM: 1 = the low hum, higher = the rising whine
var max_distance := 50.0           ## m, positional: heard no further (#7: the deck's wind and surf, 25 m)

var _player: Node
var _playback: AudioStreamGeneratorPlayback
var _gain := 0.0
var _lp := 0.0
var _lp2 := 0.0
var _phase := 0.0
var _gurgle := 0.0
var _near := true
var _near_t := 0.0
var _rng := RandomNumberGenerator.new()
## No picture and no sound in this run (`--headless`): the samples are not worked out, all else goes on as ever. They were
## 7 of the 12 ms a tick of every test, for a loudspeaker that isn't there (2027-01-01).
static var deaf := DisplayServer.get_name() == "headless" and not Plant.on("noise_deaf_off")


func _ready() -> void:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = MIX_RATE
	gen.buffer_length = 0.3
	if positional:
		var p3 := AudioStreamPlayer3D.new()
		p3.unit_size = 5.0
		p3.max_distance = max_distance
		_player = p3
	else:
		_player = AudioStreamPlayer.new()
	_player.stream = gen
	_player.volume_db = volume_db
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback()


func _process(delta: float) -> void:
	if _playback == null:
		return
	var goal := 0.0 if Sfx.muted else target
	_gain = lerpf(_gain, goal, clampf(delta * 4.0, 0.0, 1.0))
	var frames := _playback.get_frames_available()
	_near_t -= delta
	if _near_t <= 0.0 and goal > 0.0:            # 39 of them asked for every player every frame (List 14, 1)
		_near_t = 0.15
		_near = _in_earshot()
	if deaf:
		return
	if (_gain < 0.002 and goal == 0.0) or not _near:
		if frames < int(MIX_RATE * 0.1) and not Plant.on("noise_every_frame"):
			return                       # still a fifth of a second of silence in store
		# silent: feed zeros in one call instead of a per-sample loop
		var z := PackedVector2Array()
		z.resize(frames)
		_playback.push_buffer(z)
		return
	# A little each frame: filling all that is free made every loop work in the
	# same frame (30 ms hitches on the radio hill). Past half empty, fill it all.
	if not Plant.on("noise_bursts") and frames < int(MIX_RATE * 0.15):
		frames = mini(frames, int(delta * MIX_RATE * 1.4) + 32)
	for _i in frames:
		var n := _rng.randf_range(-1.0, 1.0)
		var v := 0.0
		match kind:
			Kind.STEAM:
				# bright: high-passed noise
				_lp = lerpf(_lp, n, 0.25)
				v = (n - _lp) * 0.5
			Kind.POUR:
				# low gurgle: dark noise, chopped by random bubbles
				_lp = lerpf(_lp, n, 0.08)
				_gurgle = maxf(0.0, _gurgle - 0.0006)
				if _rng.randf() < 0.0009:
					_gurgle = _rng.randf_range(0.5, 1.0)
				v = _lp * (0.6 + _gurgle) * 1.6
			Kind.WIND:
				# slow gusts: very dark noise with a wandering level
				_lp = lerpf(_lp, n, 0.02)
				_lp2 = lerpf(_lp2, _lp, 0.05)
				_phase += 1.0 / MIX_RATE
				v = _lp2 * 3.0 * (0.6 + 0.4 * sin(_phase * 0.7) * sin(_phase * 0.23))
			Kind.WATER:
				# babbling: mid-band noise with a quick, wandering flutter
				_lp = lerpf(_lp, n, 0.35)
				_lp2 = lerpf(_lp2, _lp, 0.06)
				_phase += 1.0 / MIX_RATE
				_gurgle = maxf(0.0, _gurgle - 0.0004)
				if _rng.randf() < 0.0012:
					_gurgle = _rng.randf_range(0.3, 0.9)
				v = (_lp - _lp2) * (0.7 + 0.3 * sin(_phase * 5.3) * sin(_phase * 1.7) + _gurgle) * 1.4
			Kind.RAIN:
				# heavy rain: a steady mid-band hiss, with the patter of single
				# drops on top
				_lp = lerpf(_lp, n, 0.45)
				_lp2 = lerpf(_lp2, _lp, 0.2)
				_gurgle *= 0.92
				if _rng.randf() < 0.004:
					_gurgle = _rng.randf_range(0.3, 1.0) * signf(n)
				v = (_lp - _lp2) * 1.1 + _gurgle * 0.35
			Kind.HORN:
				# an old van's two-note horn: two clipped tones a third apart
				_phase += 1.0 / MIX_RATE
				# (pitch below 1: a truck's air horn)
				var a := clampf(sin(TAU * 415.0 * pitch * _phase) * 3.0, -1.0, 1.0)
				var b := clampf(sin(TAU * 523.0 * pitch * _phase) * 3.0, -1.0, 1.0)
				v = (a + b) * 0.2
				if _phase > 1000.0:
					_phase -= 1000.0
			Kind.SQUEAL:
				# tyres: two high notes that waver and rasp
				_lp = lerpf(_lp, n, 0.004)
				_phase += (1.0 + _lp * 1.5) * pitch / MIX_RATE
				v = (sin(TAU * 1080.0 * _phase) + 0.6 * sin(TAU * 1390.0 * _phase)) * 0.22 * (0.75 + 0.25 * n) + n * 0.03
			Kind.ENGINE:
				v = engine_sample(n)
			Kind.HUM:
				# a creature: a low beating hum, and a thin whine that climbs with pitch
				_phase += 1.0 / MIX_RATE
				_lp = lerpf(_lp, n, 0.01)
				var hum := sin(TAU * 55.0 * _phase) * (0.6 + 0.4 * sin(TAU * 0.7 * _phase))
				var whine := sin(TAU * 420.0 * pitch * _phase + sin(TAU * 5.0 * _phase) * 2.0)
				v = hum * 0.35 + whine * 0.12 * clampf(pitch - 1.0, 0.0, 1.0) + _lp * 0.8
				if _phase > 1000.0:
					_phase -= 1000.0
		var s := clampf(v * _gain, -1.0, 1.0)
		_playback.push_frame(Vector2(s, s))


## A rough old engine: 32 bangs a second idling, more and louder as `pitch` revs it up; every fourth cylinder is
## a bit weak, so it lopes. `n`: noise -1..1. `_lp2` is the revs it has got to (no jumps between two frames).
func engine_sample(n: float) -> float:
	_lp2 = pitch if _lp2 <= 0.0 else lerpf(_lp2, pitch, 0.0008)
	_phase = fposmod(_phase + 32.0 * _lp2 / MIX_RATE, 4.0)
	var bang := fposmod(_phase, 1.0)
	_lp = lerpf(_lp, n, 0.18)
	var push := exp(-3.5 * bang) * minf(1.0, bang * 30.0)
	var tone := sin(TAU * bang) * 0.5 + sin(TAU * 2.0 * bang) * 0.42 + sin(TAU * 3.0 * bang) * 0.28 + sin(TAU * 5.0 * bang) * 0.14
	var weak := 0.7 if _phase >= 3.0 else 1.0
	return (tone * 0.55 + _lp * push * 1.3) * weak * clampf(0.35 + 0.3 * (_lp2 - 1.0), 0.35, 0.9)


## False when everyone listening is past the distance the player itself goes
## silent at: no need to work out samples nobody can hear.
func _in_earshot() -> bool:
	var p3 := _player as AudioStreamPlayer3D
	if p3 == null or p3.max_distance <= 0.0 or Plant.on("noise_far"):
		return true
	var known := false
	for v in get_tree().get_nodes_in_group("player"):
		var rig := v as PlayerRig
		if rig == null or rig.cam == null or not rig.cam.is_inside_tree():
			continue
		var cam := rig.cam.get_viewport().get_camera_3d()
		if cam == null:
			continue
		known = true
		if cam.global_position.distance_to(global_position) < p3.max_distance + 5.0:
			return true
	return not known
