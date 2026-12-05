extends SceneTree

## Online co-op test: compares what the host simulated with what the joining game showed, from the two logs both
## games write on the same PC clock (user://net/host_lag<N>.csv, join_lag<N>.csv).
##   tools/run_game.sh --headless -s res://scripts/net/NetAnalyze.gd -- <lag ms> [<lag ms> ...]
## Per lag: how far behind the joiner's picture of the van is (in ms and metres at speed), how smooth it moves
## frame to frame, how often there was no newer snapshot to move to, and the shutter's delay.
## Since the prediction (2026-12-05) also: input to screen (results_<side>_lag<N>.txt), the corrections the joiner
## made to its predicted Player 2 and van (corr_lag<N>.csv), how smooth Player 2 walks and the van drives on P2's
## screen, and CHECK lines that fail the run (exit code 1) if the prediction stops working.

## The checks: each would fail without the prediction (before it, 2026-12-05: P2 moved on its own screen 144 / 256 /
## 375 ms after the key at 0 / 100 / 200 ms lag, to 10 cm; the van 236 / 322 / 378 ms).
const WALK_FIRST_MS := 50.0      ## P2 forward -> its view moves 2 cm, every lag
const VAN_FIRST_MS := 150.0      ## P2 throttle -> the van moves 2 cm on P2's screen, every lag
const CORR_MAX_M := 0.05         ## no blended (unsnapped) foot correction bigger than this
const UNEVEN_OVER := 1.5         ## P2 walking on its screen: at most this many % points more uneven frames than P1
                                 ## walking on the host with no network (the PC's own frame pacing, ~2-4 %)
const UNEVEN_CAP := 6.0          ## ... and never above this %, however rough the host's own frames were
var failed := false

var host: Array = []     ## [t, phase, vx, vz, kmh, p1x, p1z, p2x, p2z, shutter]
var join: Array = []


func _init() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		out += _one(int(a)) + "\n"
	out += "OVERALL: %s\n" % ("FAIL" if failed else "PASS")
	print(out)
	var f := FileAccess.open("user://net/summary.txt", FileAccess.WRITE)
	f.store_string(out)
	f.close()
	quit(1 if failed else 0)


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
	s += "  last starved count (frames with no newer snapshot): %d of %d drawn\n" % [int(join[-1][9]), join.size()]
	s += _prediction(lag)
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


# --- the prediction (2026-12-05) -------------------------------------------------------------

func _probes(path: String) -> Dictionary:
	var out := {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	while not f.eof_reached():
		var c := f.get_line().split(",")
		if c.size() >= 3 and c[0] == "probe":
			out[",".join(c.slice(1, c.size() - 1))] = float(c[c.size() - 1])     # names hold commas
		elif c.size() >= 2:
			out[c[0]] = c
	return out


func _check(ok: bool, what: String) -> String:
	if not ok:
		failed = true
	return "  CHECK %s: %s\n" % ["PASS" if ok else "FAIL", what]


func _prediction(lag: int) -> String:
	var jp := _probes("user://net/results_join_lag%d.txt" % lag)
	var hp := _probes("user://net/results_host_lag%d.txt" % lag)
	var s := "  input to screen, ms (2 cm = the first visible move; 10 cm = the measure of the first numbers):\n"
	var rows := [["P2 forward, on P2's screen", jp, "walk first 2 cm (P2 presses forward)", "walk (P2 presses forward)"],
		["P1 forward, host, no network", hp, "walk first 2 cm (P1 presses forward, host, local)", "walk (P1 presses forward, host, local)"],
		["P2 throttle, van on P2's screen", jp, "drive first 2 cm (P2 presses the throttle)", "drive (P2 presses the throttle)"],
		["P1 throttle 0.8, host, no network", hp, "drive first 2 cm (P1 presses the throttle, host, local)", "drive (P1 presses the throttle, host, local)"]]
	for r in rows:
		var d: Dictionary = r[1]
		s += "    %-36s 2 cm %5s   10 cm %5s\n" % [r[0], _ms(d, r[2]), _ms(d, r[3])]
	if hp.has("host_input"):
		var h: PackedStringArray = hp["host_input"]
		s += "  host input queue: %s ticks starved (P2 waited a tick), %s steps doubled, %s dropped\n" % [h[2], h[4], h[6]]
	# corrections
	var foot: Array = []
	var foot_snaps := 0
	var foot_big := 0
	var van: Array = []
	var van_snaps := 0
	var f := FileAccess.open("user://net/corr_lag%d.csv" % lag, FileAccess.READ)
	if f != null:
		f.get_line()
		while not f.eof_reached():
			var c := f.get_line().split(",")
			if c.size() < 7:
				continue
			if c[2] == "foot":
				var sh := float(c[4])
				if int(c[5]) == 1:
					foot_snaps += 1
				elif sh > 0.001:
					foot.append(sh)
					if sh > CORR_MAX_M:
						foot_big += 1
			elif c[2] == "van":
				if int(c[5]) == 1:
					van_snaps += 1
				elif float(c[3]) > 0.002:
					van.append(float(c[3]))
	var fmax: float = _pct(foot.duplicate(), 1.0) if not foot.is_empty() else 0.0
	var fmed: float = _median(foot.duplicate()) if not foot.is_empty() else 0.0
	var vmax: float = _pct(van.duplicate(), 1.0) if not van.is_empty() else 0.0
	var vmed: float = _median(van.duplicate()) if not van.is_empty() else 0.0
	s += "  P2 on foot, corrections over 1 mm: %d blended (median %.1f cm, max %.1f cm, %d over %.0f cm), %d snapped (teleports, seats)\n" % [
		foot.size(), 100.0 * fmed, 100.0 * fmax, foot_big, 100.0 * CORR_MAX_M, foot_snaps]
	s += "  the van while P2 drives: %d snapshots off by over 2 mm (median %.1f cm, max %.1f cm), %d snapped\n" % [
		van.size(), 100.0 * vmed, 100.0 * vmax, van_snaps]
	# smoothness on P2's screen: P2 walking (cols 6, 7) and the van while P2 drives (cols 2, 3)
	var w := _uneven(["walk"], 6, 1.0)
	var v := _uneven(["p2drive"], 2, 1.0)
	var p1w := _uneven(["walk"], 2, 1.0, _read("user://net/hostview_lag%d.csv" % lag))     # P1 walking on the host, drawn: the baseline
	s += "  P2 walking, on P2's screen: %d frames, %.1f %% uneven (step >25 %% off its neighbours), %d steps backwards\n" % [w[0], w[1], w[2]]
	s += "  the van while P2 drives, on P2's screen: %d frames, %.1f %% uneven, %d steps backwards\n" % [v[0], v[1], v[2]]
	s += _check(_num(jp, "walk first 2 cm (P2 presses forward)") < WALK_FIRST_MS,
		"P2 forward -> P2's view moves within %.0f ms (got %s)" % [WALK_FIRST_MS, _ms(jp, "walk first 2 cm (P2 presses forward)")])
	s += _check(_num(jp, "drive first 2 cm (P2 presses the throttle)") < VAN_FIRST_MS,
		"P2 throttle -> the van moves on P2's screen within %.0f ms (got %s)" % [VAN_FIRST_MS, _ms(jp, "drive first 2 cm (P2 presses the throttle)")])
	s += _check(foot_big == 0, "no blended foot correction over %.0f cm (max %.1f cm)" % [100.0 * CORR_MAX_M, 100.0 * fmax])
	var base: float = clampf(p1w[1] if p1w[0] > 100 else 3.0, 3.0, UNEVEN_CAP - UNEVEN_OVER)
	s += _check(w[0] > 100 and w[1] <= base + UNEVEN_OVER and w[2] == 0,
		"P2 walks as smoothly on its own screen as P1 locally (%.1f %% uneven of %d frames; P1 on the host %.1f %%, limit %.1f %%; %d backwards)" % [
		w[1], w[0], p1w[1], base + UNEVEN_OVER, w[2]])
	return s


func _num(d: Dictionary, k: String) -> float:
	return float(d[k]) if d.has(k) and typeof(d[k]) == TYPE_FLOAT else 1e9


func _ms(d: Dictionary, k: String) -> String:
	return "%.0f" % float(d[k]) if d.has(k) and typeof(d[k]) == TYPE_FLOAT else "-"


## Frame-to-frame steps of a drawn position in the given phases: [frames, % uneven, steps backwards]. A step is uneven
## when its speed is more than 25 % off the median of the 8 steps round it (where those move faster than `min_speed`
## m/s); backwards when it goes against the way the steps round it go (a rubber band).
func _uneven(phases: Array, col: int, min_speed: float, rows: Array = join, tcol := 0) -> Array:
	var pts: Array = []     # [t, Vector2]
	for j in rows:
		if phases.has(j[1]) and j.size() > maxi(col + 1, tcol):
			pts.append([float(j[tcol]), Vector2(j[col], j[col + 1])])
	var vel: Array = []     # Vector2 per step
	for i in range(1, pts.size()):
		var dt: float = float(pts[i][0]) - float(pts[i - 1][0])
		vel.append(((pts[i][1] as Vector2) - (pts[i - 1][1] as Vector2)) / maxf(dt, 1e-4))
	var n := 0
	var rough := 0
	var back := 0
	for i in range(4, vel.size() - 4):
		var sp: Array = []
		var dir := Vector2.ZERO
		for k in range(i - 4, i + 5):
			if k != i:
				sp.append((vel[k] as Vector2).length())
				dir += vel[k]
		var med := _median(sp)
		if med < min_speed:
			continue
		n += 1
		var mv: Vector2 = vel[i]
		if absf(mv.length() / med - 1.0) > 0.25:
			rough += 1
		if mv.dot(dir) < 0.0:
			back += 1
	return [n, 100.0 * rough / maxf(n, 1), back]
