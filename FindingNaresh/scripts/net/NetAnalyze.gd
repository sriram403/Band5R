extends SceneTree

## Online co-op test: compares what the host simulated with what the joining game showed, from the two logs both
## games write on the same PC clock (user://net/host_lag<N>.csv, join_lag<N>.csv).
##   tools/run_game.sh --headless -s res://scripts/net/NetAnalyze.gd -- <lag ms> [<lag ms> ...]
## Per lag: how far behind the joiner's picture of the van is (in ms and metres at speed), how smooth it moves
## frame to frame, how often there was no newer snapshot to move to, and the shutter's delay.

var host: Array = []     ## [t, phase, vx, vz, kmh, p1x, p1z, p2x, p2z, shutter]
var join: Array = []


func _init() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		out += _one(int(a)) + "\n"
	print(out)
	var f := FileAccess.open("user://net/summary.txt", FileAccess.WRITE)
	f.store_string(out)
	f.close()
	quit()


func _read(path: String) -> Array:
	var rows: Array = []
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return rows
	f.get_line()
	while not f.eof_reached():
		var l := f.get_line()
		if l == "":
			continue
		var c := l.split(",")
		var r: Array = []
		for i in c.size():
			r.append(c[i] if i == 1 else float(c[i]))
		rows.append(r)
	return rows


## Host value of column `col` (and col+1) at time t, interpolated.
func _host_at(t: float, col: int) -> Vector2:
	if col + 1 >= (host[0] as Array).size():
		var v := _host_at_one(t, col)
		return Vector2(v, 0.0)
	var lo := 0
	var hi := host.size() - 1
	if t <= float(host[0][0]):
		return Vector2(host[0][col], host[0][col + 1])
	if t >= float(host[hi][0]):
		return Vector2(host[hi][col], host[hi][col + 1])
	while hi - lo > 1:
		var m := (lo + hi) / 2
		if float(host[m][0]) <= t:
			lo = m
		else:
			hi = m
	var k := (t - float(host[lo][0])) / maxf(float(host[hi][0]) - float(host[lo][0]), 1e-6)
	return Vector2(host[lo][col], host[lo][col + 1]).lerp(Vector2(host[hi][col], host[hi][col + 1]), k)


func _median(a: Array) -> float:
	if a.is_empty():
		return NAN
	a.sort()
	return a[a.size() / 2]


func _pct(a: Array, p: float) -> float:
	if a.is_empty():
		return NAN
	a.sort()
	return a[clampi(int(a.size() * p), 0, a.size() - 1)]


func _one(lag: int) -> String:
	host = _read("user://net/host_lag%d.csv" % lag)
	join = _read("user://net/join_lag%d.csv" % lag)
	if host.is_empty() or join.is_empty():
		return "lag %d: no logs" % lag
	var delays: Array = []
	var tau := _drive_delay()
	var trails: Array = []
	var steps_ratio: Array = []
	var dup := 0
	var frames := 0
	var prev: Array = []
	var rtts: Array = []
	for j in join:
		if float(j[10]) > 0.0:
			rtts.append(float(j[10]))
		if j[1] != "drive":
			prev = []
			continue
		var t: float = j[0]
		var jp := Vector2(j[2], j[3])
		var hp := _host_at(t, 2)
		trails.append(jp.distance_to(hp))
		if frames % 4 == 0:
			# the delay that best matches: the joiner shows the host's van of tau seconds ago
			var best := 1e9
			var bt := 0.0
			for ms in range(0, 1200, 2):
				var d := jp.distance_to(_host_at(t - ms / 1000.0, 2))
				if d < best:
					best = d
					bt = ms
			delays.append(bt)
		if not prev.is_empty():
			var dt: float = t - float(prev[0])
			var step := jp.distance_to(Vector2(prev[2], prev[3]))
			var h0 := _host_at(float(prev[0]) - tau, 2)
			var h1 := _host_at(t - tau, 2)
			var want := h0.distance_to(h1)          # what a perfectly smooth picture moves in that frame
			if want > 0.05 and dt > 0.0:
				steps_ratio.append(step / want)
				if step < 0.01:
					dup += 1
		frames += 1
		prev = j
	# how uneven the motion is: frames whose step is more than 25 % off a smooth one
	var rough := 0
	for r in steps_ratio:
		if absf(r - 1.0) > 0.25:
			rough += 1
	# the shutter: the delay at which the joiner's shutter matches the host's
	var sh_delays: Array = []
	for j in join:
		if j[1] != "shutter" and j[1] != "release":
			continue
		var a: float = j[8]
		if a < 0.05 or a > 0.95:
			continue
		var best := 1e9
		var bt := 0.0
		for ms in range(0, 1200, 4):
			var d := absf(a - _host_at(float(j[0]) - ms / 1000.0, 9).x)
			if d < best:
				best = d
				bt = ms
		sh_delays.append(bt)
	var s := "fake round trip %d ms:\n" % lag
	s += "  ping seen: median %.0f ms\n" % _median(rtts)
	s += "  van (P2's screen vs the host): %.0f ms behind (median; 90 %%: %.0f), %.2f m behind at ~48 km/h (median; max %.2f)\n" % [
		_median(delays.duplicate()), _pct(delays.duplicate(), 0.9), _median(trails.duplicate()), _pct(trails.duplicate(), 1.0)]
	s += "  van motion: %d frames while driving, %.1f %% uneven (step >25 %% off smooth), %d frames with no movement\n" % [
		frames, 100.0 * rough / maxf(steps_ratio.size(), 1), dup]
	s += "  shutter on P2's screen: %.0f ms behind (median of %d frames)\n" % [_median(sh_delays), sh_delays.size()]
	s += "  last starved count (frames with no newer snapshot): %d of %d drawn" % [int(join[-1][9]), join.size()]
	return s


## A first pass: the median delay of the van while driving (s), used to judge each frame's step against a smooth one.
func _drive_delay() -> float:
	var ds: Array = []
	var n := 0
	for j in join:
		if j[1] != "drive":
			continue
		n += 1
		if n % 20 != 0:
			continue
		var jp := Vector2(j[2], j[3])
		var best := 1e9
		var bt := 0.0
		for ms in range(0, 1200, 2):
			var d := jp.distance_to(_host_at(float(j[0]) - ms / 1000.0, 2))
			if d < best:
				best = d
				bt = ms
		ds.append(bt)
	return _median(ds) / 1000.0 if not ds.is_empty() else 0.2


func _host_at_one(t: float, col: int) -> float:
	var lo := 0
	var hi := host.size() - 1
	if t <= float(host[0][0]):
		return host[0][col]
	if t >= float(host[hi][0]):
		return host[hi][col]
	while hi - lo > 1:
		var m := (lo + hi) / 2
		if float(host[m][0]) <= t:
			lo = m
		else:
			hi = m
	var k := (t - float(host[lo][0])) / maxf(float(host[hi][0]) - float(host[lo][0]), 1e-6)
	return lerpf(host[lo][col], host[hi][col], k)
