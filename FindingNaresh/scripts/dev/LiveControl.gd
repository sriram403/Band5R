class_name LiveControl
extends RefCounted

## The live control line (2026-10-02, the user: test closed-loop, the way a
## human does: look, act, check, fix, go on). The game started with
## `--playtest=live` waits on a command file; `tools/live.py` writes one
## command (or a short list), the game does it with the real input (keys,
## pad, mouse: the PlayTest helpers), and writes back the result, the state
## and the latest messages, with a screenshot when asked. A list stops at
## the first command that fails.
##
## Commands ({"do": ..., ...}); a position is [x, y, z], "poi:<name>" or an
## expression ("expr:<GDScript expression on PlayTest>"):
##   state                         just the state
##   eval   expr                   an expression on PlayTest (instant), its value back
##   wait   s
##   until  expr, max, late    wait till an expression on PlayTest is true (e.g. "creature_to_naresh() < 15")
##   tap / hold / down / up   key ("E", "F1", "SPACE", ...), s for hold
##   pad_tap / pad_hold  btn ("A","B","X","Y","LB","RB","UP","DOWN","LEFT","RIGHT","BACK","L3","R3"), s
##   pad_axis  axis ("LX","LY","RX","RY","LT","RT"), v
##   mouse  btn ("left","right","middle"), down (bool)
##   look   who (1/2), at
##   walk   who (1 keyboard / 2 pad), to, arrive (m), max (s)
##   job    who, at, job ("go", "follow", "hold", ...), zoom (bool: binoculars)
##   menu   tab, row (the text it contains): F1, the tab, the row, Enter, F1
##   drive  road, to (a position on it), until (expression), kmh, max
##   shot   name
##
## A watched run (v4, notes/TESTING_METHOD.md): {"walk": {...}, "from": step}
## plays a planned walk's steps back to back, not waiting for the client. A
## walk: {"name", "setup": [cmds, run every time], "steps": [{"name", "needs":
## [watch names], "do": [cmds], "expect": [{"name", "expr", "within" (s),
## "watch" (true: checked alongside the next steps; else waited for here),
## "late" (true: only works later in the walk, so the dry check reads it but doesn't try it)}],
## "allow": [what's fine in this step: "taken", "naresh_still", or a line
## like "Found a way round!"]}]}. A watcher checks every 0.1 s, alongside the
## actions: the open watches and the always-on rules (Naresh stuck while he
## should be moving, a give-up line, a player taken, a script error the
## client saw in the log). The first failure stops the actions; the game
## stays open and the report goes back. Every step starts with a save point
## (user://live/points/<walk>_<n>.json): "from" loads that step's save into a
## fresh game and plays on from there.
## RESUME IS THE DEFAULT (the user, 2026-11-10): a failed run writes
## points/<walk>_last_fail.json; tools/live.py --walk (and tools/play_walk.sh,
## tools/record_walk.sh) then start from that step unless --fresh. A save
## point is the game's save taken raw (no rewind mid-encounter) plus the live
## part a game save leaves out: what's in hand, Naresh, the creatures, and the
## script variables of the puzzle nodes in LIVE_GROUPS and their creature
## (#6: Problem's phase, timers, suspicion), so a resume starts where the step did.

## T4 v2 (speed research, 2026-11-11): save points are IMMUTABLE, one folder per walk run
## (points/<run>/<i>.json, never overwritten; last_fail names the point ID "<run>/<i>"); each point
## has an independent observation taken in the same tick (<i>.obs.json, dev/GateObs.gd) and a +3 game s
## sample of the step as it really played (<i>.t3.json: observation, walk lines, messages, inputs).
## A resume names its point by ID, restores, observes again at once (before any await: layer 2), then
## waits for tools/method/walkgate.py's verdict before the step's first input. The first FAIL closes
## the input gate and cancels helpers (PlayTest.cancel_inputs) before the failure picture.
## Lanes: instance.json (pid, lane) lets the client refuse a misrouted command.

## v8 (notes/v8/spec_merged.md 1-8 + spec_tspeed.md, 2026-12-01): every mover with a goal is watched for progress
## (MoverWatch, sampled every 6 physics ticks = 0.1 game s at any speed): no progress for 2.0 game s -> FAIL kind
## `stuck`, naming the mover and what it touches, with a side picture (points/<run>/stuck_<i>_<mover>.png, looked at
## first). end.json carries each completed step's game ms (`step_ms`); the message's `limits` (from
## tools/live/<walk>.times.json, written by tools/live.py) bound a measured step on game ms. A step's test speed
## (`tspeed`, 1 or 2; drives 1) goes on right after its boundary (the point and its observation are taken at 1x)
## and back to 1 at a failure, a probe stop and the walk's end; a recording plays every step at 1.
const MoverWatch := preload("res://scripts/dev/MoverWatch.gd")
const GateObs := preload("res://scripts/dev/GateObs.gd")
const ResumeV1 := preload("res://scripts/dev/ResumeV1.gd")
## idea test 2 (2026-12-02): the staged resume ("load still, then trigger"); a point's `stage` block, the step observer
const StageV2 := preload("res://scripts/dev/StageV2.gd")
## helpers that drive the van (refused above 1x: drives stay 1x, the user) and the helpers reviewed as safe at 2x
const DRIVE_FNS := ["drive_until", "van_to", "seat_p1_driver", "mz_pad_drive", "ramp_drive_off", "t_drive", "auto_drive"]
const REVIEWED_2X := ["place_player", "_to_tarp_corner", "_to_door", "walk_breath_bot", "go_to"]
## fields a resume re-applies from the point's record at release (wall / frame stamps, the hearing queue's times)
var _rx_stamps := RegEx.create_from_string(r"^(problem\._item_ms|item\[.*\]\._last_hit_t|van\._cap_t|static\.Hearing\.recent|van\.attack\._(last_pull|hold_start|done_f)|p[12]\._climb_since)$")

var pt: PlayTestWorld
var dir := ""
var _run := ""                   ## this walk run's points folder name (T4 v2)
var _trace_msgs: Array = []      ## [game ms, who, sees/hears, text]: the +3 s sample reads it
var _last_id := -1
var _messages: Array = []
var _events: Array = []          ## [who, "sees"/"hears", text] for the watcher
var _fail := ""                  ## the watched run's first failure ("" = none)
var _log: Array = []             ## the watched run's PASS / FAIL lines
var _walk_name := ""
var _fail_kind := ""             ## autoq (2026-11-17): what failed: expect / watch / do / limit / needs / gate / abort / break / van_stuck / naresh / taken
var _fail_check := ""            ## the check / rule / command that failed (no diagnostics)
var _fail_i := -1                ## the step index running when it failed
var _fail_g := -1                ## game ms at the first failure (end.json fail_to_end_g_ms: how long the walk ran on after it)
var _cur_i := -1                 ## the step running now
var _outcomes: Array = []        ## [step index, "PASS"/"FAIL", check] in order (end.json)
var _no_last_fail := false       ## autoq child / probe runs never write or delete last_fail
var _stopped := false            ## a runtime stop_after ended the walk early (restore check probes)
var _wide := false               ## WIDE_OBS: the generic diagnostic observation at points and after a restore
var rv                           ## ResumeV1 (resume fix v1, 2026-11-17)
var mw                           ## MoverWatch (v8)
var _stuck := {}                 ## v8: the stuck FAIL's latch (MoverWatch.latch + its picture path), {} = none
var _walk := {}                  ## the walk running now (its top-level flags: creature_call, tspeed)
var _step_ms: Array = []         ## v8: [i, name, game ms] of every completed step (end.json)
var _step_rec: Array = []        ## v8: [i, name, tspeed asked, engine scale, ticks/s, game ms, wall ms] (end.json)
var _limits := {}                ## v8: {step name: game ms} from the message (measured steps)
var _allow_logged := {}          ## v8: "<step>|<allow name>" logged once
var sv                           ## StageV2 (idea test 2)
var snag: SnagWatch = null       ## adoption C0: a carried item's snag, evidence in the snag tick (SnagWatch.gd)
var _walk_running := false       ## a watched walk is playing its steps (the step observer stops with it)
var _first_unix := {}            ## step index -> unix time of its first action (idea test 2's timing, both arms)
var _stage_info := {}            ## a staged resume's record (end.json "stage")
var _t0_unix := 0.0              ## when the retry / run was invoked (tools/play_walk.sh's WALK_T0), unix s


func _init(test: PlayTestWorld) -> void:
	pt = test
	rv = ResumeV1.new(self)
	sv = StageV2.new(self)
	mw = MoverWatch.new(test)


## v8: the test speed (PlayTest._ts_set) with the walk's rules: only in a test run (this object exists only there),
## 1 or 2, and 1 while a movie is recorded (the user's video plays at real speed).
func _ts(k: float) -> void:
	if pt._recording():
		k = 1.0
	pt._ts_set(k)


## A step's effective test speed: its own `tspeed`, else the walk's, else 1. -> [k, why] (k < 0: invalid).
func _step_ts(st: Dictionary) -> Array:
	var v = st.get("tspeed", _walk.get("tspeed", 1))
	if not (v is float or v is int) or not (is_equal_approx(float(v), 1.0) or is_equal_approx(float(v), 2.0)):
		return [-1.0, "tspeed %s is not 1 or 2" % str(v)]
	if pt._recording():
		return [1.0, "recording"]
	return [float(v), ""]


## Is this command driving the van? v8 fix round (GPT results audit #11): THE shared rule in drive_rule.json (also read
## by tools/method/steptimes.py): a drive, a drive helper, a throttle / brake / steer input of any length, any seat.
var _drive_rule := {}


func _drives(c: Dictionary) -> bool:
	if _drive_rule.is_empty():
		_drive_rule = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/dev/drive_rule.json"))
	var r := _drive_rule
	var what := String(c.get("do", ""))
	if what in r["cmds"]:
		return true
	if what in ["call", "spawn"]:
		var fn := String(c.get("fn", ""))
		if fn in r["fns"]:
			return true
		for w in r["fn_words"]:
			if fn.contains(String(w)):
				return true
		return false
	if what in r["key_cmds"] and String(c.get("key", "")) in r["keys"]:
		return true
	if what in r["axis_cmds"] and String(c.get("axis", "")) in r["axes"]:
		return true
	# seat-dependent pad buttons (B = the handbrake when seated, crouch on foot): a drive only when P2 (the pad) is seated
	if what in r["pad_btn_cmds"] and String(c.get("btn", "")) in r["seated_pad_btns"]:
		return pt.p2().seat != null
	return false


func run() -> void:
	dir = ProjectSettings.globalize_path("user://live")
	DirAccess.make_dir_recursive_absolute(dir)
	for f in ["cmd.json", "res.json"]:
		if FileAccess.file_exists(dir + "/" + f):
			DirAccess.remove_absolute(dir + "/" + f)
	for i in pt.boot.players.size():
		var p: PlayerRig = pt.boot.players[i]
		var who := "P%d" % (i + 1)
		p.message.connect(func(t, _s):
			_messages.append("%s sees: %s" % [who, t])
			_events.append([who, "sees", String(t)])
			_trace_msgs.append([PlayTest.gms(), who, "sees", String(t)]))
		p.speech.connect(func(w, t, _s):
			_messages.append("%s hears %s: %s" % [who, w, t])
			_events.append([who, "hears", String(t)])
			_trace_msgs.append([PlayTest.gms(), who, "hears", String(t)]))
	# T4 v2 lanes: who answers here (tools/live.py refuses an answer from another lane's game)
	var lane := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lane="):
			lane = a.substr(7)
	var inst := FileAccess.open(dir + "/instance.json", FileAccess.WRITE)
	inst.store_string(JSON.stringify({"pid": OS.get_process_id(), "lane": lane, "dir": dir, "shots": ProjectSettings.globalize_path(pt.shots_dir),
		"recording": Engine.get_write_movie_path()}))
	inst.close()
	print("[live] ready, commands in %s/cmd.json" % dir)
	_write({"id": -1, "ready": true, "state": state()})
	_heartbeat()
	while true:
		await pt.get_tree().create_timer(0.05, true, false, true).timeout
		var path := dir + "/cmd.json"
		if not FileAccess.file_exists(path):
			continue
		var txt := FileAccess.get_file_as_string(path)
		var data = JSON.parse_string(txt)
		if typeof(data) != TYPE_DICTIONARY or int(data.get("id", -1)) == _last_id:
			continue
		_last_id = int(data["id"])
		if data.has("walk"):
			var rep: Dictionary = await _run_walk(data["walk"], String(data.get("from", "")), data)
			pt.flush_inputs = false      # walks only (GPT results audit #2): later commands keep the old timing
			_messages.clear()
			rep["id"] = _last_id
			rep["state"] = state()
			_write(rep)
			continue
		var cmds: Array = data.get("cmds", [])
		# a new client batch that sends input opens the gate a failed walk closed (eval / state don't)
		for c0 in cmds:
			if String(c0.get("do", "")) in INPUT_CMDS:
				pt.open_inputs()
				break
		var results: Array = []
		var shot_path := ""
		for c in cmds:
			var r: Dictionary = await _do(c)
			results.append(r)
			if r.has("shot"):
				shot_path = r["shot"]
			if not bool(r.get("ok", true)):
				break
		if bool(data.get("quit", false)):
			_write({"id": _last_id, "results": results, "bye": true})
			pt.get_tree().quit()
			return
		var msgs := _messages.duplicate()
		_messages.clear()
		_write({"id": _last_id, "results": results, "messages": msgs, "state": state(), "shot": shot_path})


const INPUT_CMDS := ["tap", "hold", "down", "up", "pad_tap", "pad_hold", "pad_down", "pad_up", "pad_axis", "mouse", "look", "walk", "job", "menu", "drive", "call", "spawn", "creature_call"]


## T4 v2 lanes: physics frames written every 0.5 s (a sentinel reads it advancing)
func _heartbeat() -> void:
	while true:
		var f := FileAccess.open(dir + "/heartbeat.tmp", FileAccess.WRITE)
		f.store_string(JSON.stringify({"pid": OS.get_process_id(), "physics_frames": Engine.get_physics_frames(), "wall_ms": Time.get_ticks_msec()}))
		f.close()
		_replace(dir + "/heartbeat.tmp", dir + "/heartbeat.json")
		await pt.get_tree().create_timer(0.5, true, false, true).timeout


func _write(d: Dictionary) -> void:
	var tmp := dir + "/res.tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	f.store_string(JSON.stringify(d, "  "))
	f.close()
	_replace(tmp, dir + "/res.json")


func _v3(v) -> Vector3:
	if v is Array and v.size() == 3:
		return Vector3(float(v[0]), float(v[1]), float(v[2]))
	if v is String and String(v).begins_with("poi:"):
		return pt.boot.builder.poi.get(String(v).substr(4), Vector3.INF)
	if v is String and String(v).begins_with("expr:"):
		var r = _eval(String(v).substr(5))
		return r if r is Vector3 else Vector3.INF
	return Vector3.INF


func _eval(code: String):
	var e := Expression.new()
	if e.parse(code) != OK:
		return "parse error: " + e.get_error_text()
	var r = e.execute([], pt, true)
	if e.has_execute_failed():
		return "error: " + e.get_error_text()
	return r


## A walk's true / false expression -> [is it true, what is wrong with it ("" = nothing)]. A failed evaluation comes back
## from _eval as text, and bool(text) is a script error: it broke the whole walk off with no reason ("FAILED at None").
func _truth(code: String) -> Array:
	var v = _eval(code)
	if v is bool or v is int or v is float:
		return [bool(v), ""]
	if v == null:
		return [false, ""]           # nothing there yet: not true yet
	if v is String and (String(v).begins_with("error: ") or String(v).begins_with("parse error: ")):
		return [false, String(v)]
	return [false, "gives %s, not true / false" % type_string(typeof(v))]


## --- the dry check (2026-12-23) ------------------------------------------------
## Before step 1 (after the setup, before a resume's restore) every expression of the walk is READ, and those of the
## expect / until / drive-until conditions are also tried once: an expression that errors (a property that doesn't
## exist: 35 s into a recording once) stops the walk here, all of them listed together. False is fine. Never tried:
## `eval` actions and "expr:" targets (read only), a condition marked "late": true (it can only work later in the walk),
## and the test helpers in DRY_CHANGES, which change the test's own state.
## The engine reports some errors in the log only (a missing node or meta), so each try is announced there ("[dry] <where>")
## and tools/live.py, which reads the log, has the last word (dry.json -> dry_verdict.json) while the world stands still.
const DRY_CHANGES := ["tw_clean(", "tw_p1_never_box(", "snag_replay(", "set_meta(", ".set(", ".call(", ".callv("]


## The expressions in a list of actions, added to out as [where, expression, try it too].
func _dry_cmds(cmds: Array, at: String, out: Array) -> void:
	for k in cmds.size():
		var c: Dictionary = cmds[k]
		var what := String(c.get("do", ""))
		var where := "%s, action %d (%s)" % [at, k + 1, what]
		var late := bool(c.get("late", false))
		if what == "eval":
			out.append([where, String(c.get("expr", "")), false])
		elif what == "until":
			out.append([where, String(c.get("expr", "false")), not late])
		elif what == "drive" and c.has("until"):
			out.append([where, String(c["until"]), not late])
		var targets: Array = [c.get("at"), c.get("to")]
		targets.append_array(c.get("args", []))
		for t in targets:
			if t is String and String(t).begins_with("expr:"):
				out.append([where, String(t).substr(5), false])


## -> the expressions that don't work: [{"where", "expr", "error"}] (nothing is awaited: no game time passes).
func _dry_check(walk: Dictionary) -> Array:
	var items: Array = []
	_dry_cmds(walk.get("setup", []), "setup", items)
	var steps: Array = walk.get("steps", [])
	for i in steps.size():
		var st: Dictionary = steps[i]
		var at := "step %d \"%s\"" % [i + 1, String(st.get("name", ""))]
		_dry_cmds(st.get("do", []), at, items)
		for e in st.get("expect", []):
			items.append(["%s, expect \"%s\"" % [at, String(e.get("name", ""))], String(e.get("expr", "true")), not bool(e.get("late", false))])
	var problems: Array = []
	var tried := 0
	for it in items:
		var where := String(it[0])
		var code := String(it[1])
		var ex := Expression.new()
		if ex.parse(code) != OK:
			problems.append({"where": where, "expr": code, "error": "can't be read: " + ex.get_error_text()})
			continue
		var try_it := bool(it[2])
		for w in DRY_CHANGES:
			if code.contains(String(w)):
				try_it = false
		if not try_it:
			continue
		tried += 1
		print("[dry] " + where)
		var v = ex.execute([], pt, false)
		if ex.has_execute_failed():
			problems.append({"where": where, "expr": code, "error": ex.get_error_text()})
		elif v != null and not (v is bool or v is int or v is float):
			problems.append({"where": where, "expr": code, "error": "gives %s, not true / false" % type_string(typeof(v))})
	print("[dry] end: %d expressions read, %d tried, %d problem(s)" % [items.size(), tried, problems.size()])
	return problems


func _who(c: Dictionary) -> PlayerRig:
	return pt.p2() if int(c.get("who", 1)) == 2 else pt.p1()


const PAD := {"A": JOY_BUTTON_A, "B": JOY_BUTTON_B, "X": JOY_BUTTON_X, "Y": JOY_BUTTON_Y, "LB": JOY_BUTTON_LEFT_SHOULDER,
	"RB": JOY_BUTTON_RIGHT_SHOULDER, "UP": JOY_BUTTON_DPAD_UP, "DOWN": JOY_BUTTON_DPAD_DOWN, "LEFT": JOY_BUTTON_DPAD_LEFT,
	"RIGHT": JOY_BUTTON_DPAD_RIGHT, "BACK": JOY_BUTTON_BACK, "START": JOY_BUTTON_START, "L3": JOY_BUTTON_LEFT_STICK, "R3": JOY_BUTTON_RIGHT_STICK}
const AXIS := {"LX": JOY_AXIS_LEFT_X, "LY": JOY_AXIS_LEFT_Y, "RX": JOY_AXIS_RIGHT_X, "RY": JOY_AXIS_RIGHT_Y,
	"LT": JOY_AXIS_TRIGGER_LEFT, "RT": JOY_AXIS_TRIGGER_RIGHT}


func _key(name: String) -> Key:
	return OS.find_keycode_from_string(name) as Key


func _do(c: Dictionary) -> Dictionary:
	var what := String(c.get("do", ""))
	var r := {"do": what, "ok": true}
	if Engine.time_scale > 1.01 and _drives(c):
		# v8 (spec_tspeed T1, GPT audit #3): drives stay 1x (the user); tools/live.py refuses such a walk first
		return {"do": what, "ok": false, "error": "drives stay 1x (the user): refused at test speed %.0f" % Engine.time_scale}
	match what:
		"stall":
			# TEST ONLY (v8 fix round, audit #9 control): a busy PC: the whole game stops for ms of wall time (no game
			# time passes)
			OS.delay_msec(int(c.get("ms", 3000)))
			_say("stall (test only): the game held %d wall ms" % int(c.get("ms", 3000)))
		"creature_call":
			# v8 (spec 7): only in a walk that declares it (never the ghat); the declared setup, not proven
			if not bool(_walk.get("creature_call", false)):
				r["ok"] = false
				r["error"] = "creature_call refused: this walk has no top-level \"creature_call\": true"
				_say("creature call refused: the walk doesn't declare \"creature_call\": true")
			else:
				r["ok"] = pt.creature_call(float(c.get("dist", 15.0)))
				_say(pt.call_info)
				if r["ok"]:
					# its record starts again at the new spot (the move isn't progress)
					mw.hist.erase("creature:" + String((pt.call_spot["creature"] as Node).name))
		"state":
			pass
		"eval":
			r["value"] = str(_eval(String(c.get("expr", ""))))
		"wait":
			await pt.wait(float(c.get("s", 1.0)))
		"call":
			# a PlayTest helper, awaited ("walk_in_driver", args ["p1"]): "p1",
			# "p2" and "expr:..." args are resolved first
			var args: Array = []
			for a in c.get("args", []):
				if a is String and a == "p1":
					args.append(pt.p1())
				elif a is String and a == "p2":
					args.append(pt.p2())
				elif a is String and String(a).begins_with("expr:"):
					args.append(_eval(String(a).substr(5)))
				elif a is float and is_equal_approx(a, roundf(a)):
					args.append(int(a))          # JSON has no ints: 0 came as 0.0 for an int parameter
				else:
					args.append(a)
			var v = await pt.callv(String(c.get("fn", "")), args)
			if v is bool:
				r["ok"] = v
			r["value"] = str(v)
		"spawn":
			# a PlayTest helper started alongside, not waited for (a second
			# player's job: P2 on guard with the flare gun); counted while it runs (T4 v2:
			# a boundary with a running helper is refused)
			_spawn_helper(String(c.get("fn", "")), c.get("args", []))
		"marker":
			# T4 v2: one drawn frame of solid magenta, its drawn-frame number logged, so the
			# recording's drawn-frame -> movie-frame mapping can be proved (tools/method/join_check.py)
			var cl := CanvasLayer.new()
			cl.layer = 128
			var rect := ColorRect.new()
			rect.color = Color(1, 0, 1)
			rect.set_anchors_preset(Control.PRESET_FULL_RECT)
			cl.add_child(rect)
			pt.add_child(cl)
			await RenderingServer.frame_post_draw
			var mf := Engine.get_frames_drawn()
			cl.queue_free()
			r["frame"] = mf
			_say("marker at frame %d" % mf)
		"until":
			# wait in the game till an expression is true (checked every 0.1 s):
			# a shell loop round the client broke on a missing tool (bc) and
			# Naresh was taken while it spun
			# v8 (GPT audit #4): elapsed GAME time from start / end stamps (adding 0.1 per poll lost time)
			var g0 := PlayTest.gms()
			var mx := float(c.get("max", 60.0))
			r["ok"] = false
			# 2026-12-03 (found by idea test 2's stale plant): a FAIL raised meanwhile (a watcher, a limit) ends the
			# wait at once; before, the run idled to this wait's max (up to 150 s) with the inputs cut and the world
			# going on. Plant `until_ignores_fail` = the old loop; check v8fix/until_fail (tools/live/v8untilfail.json)
			while PlayTest.gms() - g0 < int(mx * 1000.0) and (_fail == "" or Plant.on("until_ignores_fail")):
				var chk := _truth(String(c.get("expr", "false")))
				if String(chk[1]) != "":
					r["error"] = String(chk[1])
					break
				if bool(chk[0]):
					r["ok"] = true
					break
				await pt.wait(0.1)
			r["after"] = snappedf((PlayTest.gms() - g0) / 1000.0, 0.1)
		"tap":
			await pt.tap(_key(String(c["key"])))
		"hold":
			await pt.hold_physics(_key(String(c["key"])), float(c.get("s", 1.0)))
		"down":
			pt.key(_key(String(c["key"])), true)
		"up":
			pt.key(_key(String(c["key"])), false)
		"pad_tap":
			pt.pad_button(PAD[String(c["btn"])], true)
			await pt.physics_frames(5)
			pt.pad_button(PAD[String(c["btn"])], false)
			await pt.physics_frames(3)
		"pad_hold":
			pt.pad_button(PAD[String(c["btn"])], true)
			await pt.wait(float(c.get("s", 1.0)))
			pt.pad_button(PAD[String(c["btn"])], false)
			await pt.physics_frames(3)
		"pad_down":
			pt.pad_button(PAD[String(c["btn"])], true)
			await pt.physics_frames(2)
		"pad_up":
			pt.pad_button(PAD[String(c["btn"])], false)
			await pt.physics_frames(2)
		"pad_axis":
			pt.pad_axis(AXIS[String(c["axis"])], float(c.get("v", 0.0)))
			await pt.physics_frames(2)
		"mouse":
			var b := MOUSE_BUTTON_RIGHT if String(c.get("btn", "right")) == "right" else (MOUSE_BUTTON_MIDDLE if String(c.get("btn", "")) == "middle" else MOUSE_BUTTON_LEFT)
			pt.mouse_button(b, bool(c.get("down", true)))
			await pt.physics_frames(3)
		"look":
			var at := _v3(c.get("at"))
			r["ok"] = at != Vector3.INF
			if r["ok"]:
				if String(c.get("by", "")) == "input":
					# F2 (opt-in, the tower walk's looks): turned by the player's own mouse / right stick, watched
					var lt: Dictionary = await pt.look_at_input(_who(c), at)
					r["ok"] = bool(lt["ok"]) and bool(lt["aimed"])
					r["look"] = lt
					if not r["ok"]:
						r["error"] = "look by input: %s" % str(lt)
				else:
					await pt.look_at_point(_who(c), at)
		"walk":
			var to := _v3(c.get("to"))
			if to == Vector3.INF:
				r["ok"] = false
			elif String(c.get("route", "")) == "nav":
				# adoption A3 / A5 (opt-in): routed on the player's map round the tower; no side-steps; a contact, a stall
				# or no path ends the step (the leg's verdict and contacts in the reply and the walk log)
				var two := int(c.get("who", 1)) == 2
				# C1: "profile": "carry" routes a box carry wide enough for the box held out in front (nav_carry_radius)
				var nr: Dictionary = await pt.nav_walk_to(pt.p2() if two else pt.p1(), to, "live walk to %s" % str(_f3(to)),
					float(c.get("arrive", 0.8)), float(c.get("max", 40.0)), two, String(c.get("profile", "player")))
				r["ok"] = String(nr["verdict"]) == "ARRIVED"
				# F1: the held / worn box's contacts, the episodes, the item kept, the ticks observed vs elapsed in the reply
				var hb: Array = []
				var eps: Dictionary = {}
				for e in nr.get("held_contacts", []):
					hb.append("%s:%s:%s" % [e["src"], e["kind"], e["body"]])
				for e in (nr["contacts"] as Array) + (nr["loose"] as Array) + (nr.get("held_contacts", []) as Array):
					var ek := "%s:%s" % [e["src"], e["body"]]
					eps[ek] = int(eps.get(ek, 0)) + 1
				r["nav"] = {"verdict": nr["verdict"], "contacts": (nr["contacts"] as Array).size(), "loose": (nr["loose"] as Array).size(),
					"held": hb.size(), "held_bodies": hb, "episodes_by_body": eps, "item_lost": nr.get("item_lost", false),
					"obstructed": nr.get("obstructed", false), "hold_gap_max": snappedf(float(nr.get("hold_gap_max", 0.0)), 0.01),
					"support": nr.get("support", {}),
					"ticks": [int(nr.get("ticks_observed", -1)), int(nr.get("ticks_elapsed", -2))],
					"last_bit": nr.get("last_bit", 0.0), "end_gap": nr.get("end_gap", -1.0), "turn": nr.get("turn", {})}
				if not r["ok"]:
					r["error"] = "routed walk: %s" % nr["verdict"]
			elif int(c.get("who", 1)) == 2:
				r["ok"] = await pt.pad_walk_to(pt.p2(), to, float(c.get("arrive", 0.8)), float(c.get("max", 40.0)))
			else:
				# stuck (a tree, a corner): step aside and go on, as a person
				# would; three tries. v8: ONE goal (one action id) across the tries and the sidesteps, so
				# MoverWatch's progress isn't reset between them (GPT audit 1)
				var gk := pt.goal_set("p1", to, float(c.get("arrive", 0.8)), "live walk to %s" % str(_f3(to)))
				for k in 4:
					r["ok"] = await pt.walk_to(pt.p1(), to, "live", float(c.get("arrive", 0.8)), float(c.get("max", 40.0)))
					if r["ok"] or k == 3:
						break
					await pt.hold_physics(KEY_D if k % 2 == 0 else KEY_A, 1.0)
					r["sidesteps"] = k + 1
				pt.goal_clear(gk)
		"job":
			var at := _v3(c.get("at"))
			if at == Vector3.INF:
				# a bad position aimed at nothing and looked like the game's
				# fault (Expression knows no Vector3.UP: write Vector3(0, 1, 0))
				return {"do": what, "ok": false, "error": "no position from %s" % str(c.get("at"))}
			var p := _who(c)
			var zoom := bool(c.get("zoom", false))
			if zoom:
				if p == pt.p2():
					pt.pad_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
				else:
					pt.mouse_button(MOUSE_BUTTON_RIGHT, true)
				await pt.wait(0.6)
			if p == pt.p2():
				await pt.look_at_point(p, at)
				pt.pad_button(JOY_BUTTON_DPAD_UP, true)
				await pt.physics_frames(5)
				pt.pad_button(JOY_BUTTON_DPAD_UP, false)
				await pt.physics_frames(4)
				r["ok"] = true
			else:
				r["ok"] = await pt.naresh_job(p, at, String(c.get("job", "follow")))
			if zoom:
				pt.pad_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
				pt.mouse_button(MOUSE_BUTTON_RIGHT, false)
		"menu":
			r["ok"] = await pt.menu_pick(String(c.get("tab", "Story")), String(c.get("row", "")))
		"drive":
			var rn := String(c.get("road", "coast_road"))
			var road: Route = pt.tunnel().road if rn == "tunnel" else pt.boot.builder.network.road(rn)
			var to := _v3(c.get("to"))
			var stop := road.point_count() - 2 if to == Vector3.INF else int(road.nearest(to.x, to.z)["index"])
			var cond := String(c.get("until", "false"))
			await pt.drive_until(road, stop, func() -> bool: return bool(_truth(cond)[0]), float(c.get("max", 120.0)), float(c.get("kmh", -1.0)), float(c.get("lane", -1.8)))
			pt.key(KEY_W, false)
		"shot":
			var nm := "live_" + String(c.get("name", "x"))
			await pt.shot(nm)
			r["shot"] = ProjectSettings.globalize_path(pt.shots_dir + "/test_%s.png" % nm)
		_:
			r["ok"] = false
			r["error"] = "unknown command"
	return r


## T4 control only (WALK_FAIL_AT): a deliberate break s game seconds into a step, as a take broken
## by something outside the game would be (the join verifier's demo needs a failed part).
func _break_after(nm: String, s: float) -> void:
	var g0 := PlayTest.gms()
	while PlayTest.gms() - g0 < int(s * 1000.0):
		await pt.get_tree().physics_frame
	if _fail == "":
		_failed("deliberate break (test-only control) %.1f game s into '%s'" % [s, nm], "break", nm)


func _spawn_helper(fn: String, args: Array) -> void:
	pt.helpers_running += 1
	await pt.callv(fn, args)
	pt.helpers_running -= 1


func _f3(v: Vector3) -> Array:
	return [snappedf(v.x, 0.1), snappedf(v.y, 0.1), snappedf(v.z, 0.1)]


## What a player would see and know, in a few lines.
func state() -> Dictionary:
	var b := pt.boot
	var d := {}
	for i in b.players.size():
		var p: PlayerRig = b.players[i]
		d["p%d" % (i + 1)] = {"pos": _f3(p.global_position), "yaw": snappedf(rad_to_deg(p.yaw), 1.0), "seat": p.seat_role if p.seat != null else "",
			"held": p.held.name if p.held != null else "", "prompt": p.prompt_text, "binoculars": p.has_binoculars,
			"zoom": snappedf(p.zoom, 0.1), "torch": p.flashlight.visible, "ladder": p.ladder != null}
	var n: Naresh = b.naresh
	if n != null and is_instance_valid(n):
		d["naresh"] = {"pos": _f3(n.global_position), "state": Naresh.State.keys()[n.state], "job": n.job,
			"leader": n.leader.name if n.leader != null else "", "holding": n.held.name if n.held != null else ""}
	# creatures within 150 m of a player: where, doing what, how far from him
	var cs: Array = []
	for cr in pt.get_tree().get_nodes_in_group("creature"):
		var near := INF
		for p in b.players:
			near = minf(near, (p as Node3D).global_position.distance_to(cr.global_position))
		if near < 150.0:
			cs.append({"pos": _f3(cr.global_position), "state": Creature.State.keys()[cr.state],
				"to_goal": snappedf(Vector2(cr.goal_now.x - cr.global_position.x, cr.goal_now.z - cr.global_position.z).length(), 0.1),
				"to_naresh": snappedf(cr.global_position.distance_to(n.global_position), 0.1) if n != null else -1.0})
	d["creatures"] = cs
	var c: Camper = b.camper
	d["van"] = {"pos": _f3(c.global_position), "kmh": snappedf(c.linear_velocity.length() * 3.6, 0.1), "fuel": snappedf(c.fuel, 0.1),
		"engine": c.engine_on, "handbrake": c.parking_brake, "battery": snappedf(c.battery, 0.01), "upright": c.global_transform.basis.y.y > 0.8}
	if b.story != null:
		d["story"] = {"id": b.story.current()["id"], "text": b.story.current()["text"]}
	var m := pt.get_tree().get_first_node_in_group("mood") as Mood
	if m != null:
		d["mood"] = snappedf(m.value, 0.01)
	d["menu_open"] = b.dev_menu.open
	return d


# --- the watched run ------------------------------------------------------------

func _say(line: String) -> void:
	_log.append(line)
	print("[walk] " + line)
	var path := dir + "/walk.log"
	var f := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	f.seek_end()
	f.store_line(line)
	f.close()
	if _run != "":
		# T4 v2: the run's own copy (walk.log is replaced by the next walk; the gate reads this one)
		var rp := "%s/points/%s/walk.log" % [dir, _run]
		var g := FileAccess.open(rp, FileAccess.READ_WRITE if FileAccess.file_exists(rp) else FileAccess.WRITE)
		g.seek_end()
		g.store_line(line)
		g.close()


func _release() -> void:
	for k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT, KEY_E, KEY_SPACE]:
		pt.key(k, false)
	pt.mouse_button(MOUSE_BUTTON_RIGHT, false)
	for a in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		pt.pad_axis(a, 0.0)
	for b in PAD.values():
		pt.pad_button(b, false)


func _failed(why: String, kind: String = "other", check: String = "") -> void:
	if _fail == "":
		_fail = why
		_fail_kind = kind
		_fail_check = check
		_fail_i = _cur_i
		_fail_g = PlayTest.gms()
		_outcomes.append([_cur_i, "FAIL", kind + ":" + check])
		_ts(1.0)                     # v8 (GPT audit #1): back to 1x at a failure, before its pictures
		_say("FAIL " + why)
		mw.flush(_movers_path())
		# T4 v2: cancel helpers and close the input gate at once (before the failure picture)
		pt.cancel_inputs("walk FAIL: " + why.substr(0, 80))


func _movers_path() -> String:
	return "%s/points/%s/movers.jsonl" % [dir, _run] if _run != "" else dir + "/movers.jsonl"


## v8 (spec 4-5): a mover stuck. The evidence is latched in THIS tick (MoverWatch.latch: mover, blocker and their
## positions, the contact); the side picture is rendered first thing in _end_walk, before the releases.
func _fail_stuck(key: String) -> void:
	if _fail != "":
		return
	var lt: Dictionary = mw.latch(key, PlayTest.gms())
	var pic := "%s/points/%s/stuck_%d_%s.png" % [dir, _run, _cur_i, key.replace(":", "_").replace(" ", "_")]
	lt["picture"] = pic
	lt["frame"] = Engine.get_physics_frames()
	_stuck = lt
	var who := "the creature (%s)" % key.substr(9) if key.begins_with("creature:") else key
	_failed("%s stuck on: %s (going to %s, %.1f m short, no progress for %.1f s; %s) picture: %s" % [who,
		String(lt["blocker"]), String(lt["by"]), float(lt["short"]), maxf(2.0, float(lt["still_s"])), String(lt["line"]), pic],
		"stuck", key)
	_stuck_shot()                    # v8 build (spec change 3): rendered now, not when the running command returns


## An expect's elapsed time for its deadline: GAME ms since it was armed (v8 fix round, audit #9). Planted
## `wall_deadline`: the old max(wall, game), which a busy PC's stall fails.
func _w_el(w: Dictionary) -> int:
	if Plant.on("wall_deadline"):
		return pt.el_ms(w["from"])
	return PlayTest.gms() - int(w.get("from_g", PlayTest.gms()))


## v8 fix round (GPT results audit #4): a creature stuck far from the players (not this walk's scene): named, with its
## picture, written to walk.log and end.json "elsewhere", once per stuck spell (again only after it made progress);
## the walk goes on. The picture is rendered now (its own coroutine), in this run's folder.
var _elsewhere: Array = []
var _elsewhere_seen := {}


func _elsewhere_report(key: String) -> void:
	var h: Dictionary = mw.hist.get(key, {})
	var spell := int(h.get("last_prog", -1))
	if int(_elsewhere_seen.get(key, -2)) == spell:
		return
	_elsewhere_seen[key] = spell
	var lt: Dictionary = mw.latch(key, PlayTest.gms())
	var near := INF
	for p in pt.boot.players:
		near = minf(near, (p as Node3D).global_position.distance_to(lt["mover_pos"]))
	var pic := "%s/points/%s/elsewhere_%d_%s.png" % [dir, _run, _cur_i, key.replace(":", "_")]
	var rec := {"mover": key, "blocker": String(lt["blocker"]), "by": String(lt["by"]), "short": float(lt["short"]),
		"still_s": float(lt["still_s"]), "from_players_m": snappedf(near, 1.0), "step": _cur_i, "game_ms": PlayTest.gms(),
		"picture": pic}
	_elsewhere.append(rec)
	pt.v8_elsewhere_n += 1           # the remote-creature walk's final expect requires it (GPT fix check #4)
	_say("ELSEWHERE in the world (%.0f m from the players, not this walk's scene; the walk goes on): %s stuck on: %s (going to %s, %.1f m short, no progress for %.1f s) picture: %s" % [
		near, key, String(lt["blocker"]), String(lt["by"]), float(lt["short"]), float(lt["still_s"]), pic])
	var ex: Array[RID] = []
	for p in pt.boot.players:
		ex.append((p as CollisionObject3D).get_rid())
	var got: String = await pt.shot_side("elsewhere_" + key.replace(":", "_"), lt["mover_pos"], lt["blocker_pos"], lt["heading"], pic,
		"elsewhere: %s stuck on: %s" % [key, String(lt["blocker"])], false, ex)
	rec["picture"] = got


## The stuck picture, started in the FAIL tick (the walk's end waited for the running command: a van's braking, a
## drive's time limit; the picture came 6.7-15.5 m late). _end_walk waits for it.
func _stuck_shot() -> void:
	var now_pos := Vector3.INF
	for mv in mw.movers():
		if String(mv[0]) == String(_stuck["mover"]) and is_instance_valid(mv[1]):
			now_pos = (mv[1] as Node3D).global_position
	var cap := "%s stuck on: %s" % [String(_stuck["mover"]), String(_stuck["blocker"])]
	var ex: Array[RID] = []
	for p in pt.boot.players:
		ex.append((p as CollisionObject3D).get_rid())
	var f0 := Engine.get_physics_frames()
	var pic: String = await pt.shot_side("stuck_%s" % String(_stuck["mover"]), _stuck["mover_pos"], _stuck["blocker_pos"],
		_stuck["heading"], String(_stuck["picture"]), cap, String(_stuck.get("kind", "")) == "van", ex)
	var moved := 0.0
	for mv in mw.movers():
		if String(mv[0]) == String(_stuck["mover"]) and is_instance_valid(mv[1]) and now_pos.is_finite():
			moved = ((mv[1] as Node3D).global_position - (_stuck["mover_pos"] as Vector3)).length()
	_stuck["picture_result"] = pic
	_stuck["shot_done"] = true
	_say("stuck picture: %s (taken %d physics ticks after the failure; the mover moved %.2f m since)" % [pic,
		Engine.get_physics_frames() - f0, moved])


## --- a save point's live part (test only) -------------------------------------
## The game's own save is for players: it rewinds a half-done encounter and
## doesn't keep a creature's mind. A resumed walk needs the world as the step
## found it, so a save point also keeps the script variables of the puzzle
## nodes below (plain values only; a player reference as its index) and of the
## creature they run.

const LIVE_GROUPS := ["ghat"]
const _PLAIN := [TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_STRING_NAME, TYPE_VECTOR2,
	TYPE_VECTOR3, TYPE_TRANSFORM3D, TYPE_BASIS, TYPE_COLOR, TYPE_PACKED_VECTOR3_ARRAY, TYPE_PACKED_FLOAT32_ARRAY]


func _plain(v) -> bool:
	var t := typeof(v)
	if t in _PLAIN or t == TYPE_NIL:
		return true
	if t == TYPE_ARRAY:
		for x in v:
			if not _plain(x):
				return false
		return true
	if t == TYPE_DICTIONARY:
		for k in v:
			if not _plain(k) or not _plain(v[k]):
				return false
		return true
	return false


func _snap_vars(o: Object) -> Dictionary:
	var out := {}
	for p in o.get_property_list():
		if not (int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var v = o.get(p["name"])
		if v is PlayerRig:
			out[p["name"]] = "player:%d" % pt.boot.players.find(v)
		elif v == null and int(p["type"]) == TYPE_OBJECT and String(p["class_name"]) == "PlayerRig":
			out[p["name"]] = "player:-1"
		elif typeof(v) != TYPE_OBJECT and _plain(v):
			# resume fix v1 (R1, 2026-11-17): bit-exact (var_to_str lost a float's last digit: _safe_t,
			# _slump, a child's _lp came back 1 ulp off)
			out[p["name"]] = "b64:" + Marshalls.raw_to_base64(var_to_bytes(v))
	return out


func _unsnap_vars(o: Object, d: Dictionary) -> void:
	for k in d:
		var s := String(d[k])
		if s.begins_with("player:"):
			var pi := int(s.substr(7))
			o.set(k, pt.boot.players[pi] if pi >= 0 and pi < pt.boot.players.size() else null)
		elif s.begins_with("b64:"):
			o.set(k, bytes_to_var(Marshalls.base64_to_raw(s.substr(4))))
		else:
			o.set(k, str_to_var(s))


func _snap_live(point: Dictionary) -> void:
	var live := {}
	for g in LIVE_GROUPS:
		var n := pt.get_tree().get_first_node_in_group(g)
		if n == null:
			continue
		var e := {"vars": _snap_vars(n)}
		var cr = n.get("problem")
		if cr is Creature and is_instance_valid(cr):
			e["creature"] = {"xf": var_to_str((cr as Node3D).global_transform), "vars": _snap_vars(cr)}
		live[g] = e
	point["live_puzzles"] = live


func _restore_live(point: Dictionary) -> void:
	var live: Dictionary = point.get("live_puzzles", {})
	for g in live:
		var n := pt.get_tree().get_first_node_in_group(g)
		if n == null:
			continue
		var e: Dictionary = live[g]
		if n is Ghat:
			var gh := n as Ghat
			if e.has("creature") and (gh.problem == null or not is_instance_valid(gh.problem)):
				gh._spawn_problem(gh.road.point(gh.hairpins[gh.seen_hp()]), pt.camper())
			elif not e.has("creature") and gh.problem != null and is_instance_valid(gh.problem):
				gh.problem.queue_free()
				gh.problem = null
				gh.attacker = null
		_unsnap_vars(n, e["vars"])
		if n is Ghat:
			# the fog only reaches the mood when it changes: show it as restored
			var mood := pt.get_tree().get_first_node_in_group("mood") as Mood
			if mood != null:
				mood.fog_boost = (n as Ghat).fog
				mood.apply()
		if e.has("creature"):
			var cr = n.get("problem")
			if cr is Creature:
				_unsnap_vars(cr, e["creature"]["vars"])
				(cr as Node3D).global_transform = str_to_var(String(e["creature"]["xf"]))
				(cr as Node3D).reset_physics_interpolation()


## autoq (2026-11-17): a rename onto a file the client is reading fails on Windows; one failed rename lost a walk's
## result (the client waited 13 min). Retry until it lands (~2 s at most, blocking: the writes are small); say so if not.
func _replace(tmp: String, path: String) -> void:
	for k in 200:
		if DirAccess.rename_absolute(tmp, path) == OK:
			return
		OS.delay_msec(10)
	push_error("LiveControl: could not replace %s (still locked after 2 s)" % path)


func _json_out(path: String, d: Dictionary) -> void:
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	f.store_string(JSON.stringify(d, "", true, true))
	f.close()
	_replace(path + ".tmp", path)


## The +3 game s sample of a step (layer 3's evidence): taken while the step's actions run.
func _t3_sample(path: String, idx: int, step: String, gms0: int, log0: int, msg0: int, in0: int) -> void:
	var ticks: Array = []
	# v8 build (spec change 6): exactly 180 physics ticks (3 game s at any speed) from the first tick: on the game clock
	# (which ticks at the END of a physics frame) a resume started from the paused hold read one tick earlier and its
	# window held one input more than the fresh run's (179 / 180; point-14 resume 1, 2026-12-01)
	for _k in 180:
		await pt.get_tree().physics_frame
		if ticks.size() < 12:
			var row: Array = [PlayTest.gms() - gms0, Engine.get_frames_drawn(), snappedf(Input.get_joy_axis(0, JOY_AXIS_LEFT_Y), 0.001)]
			for pl in pt.boot.players:
				var p3: Vector3 = (pl as Node3D).global_position
				var v3: Vector3 = (pl as CharacterBody3D).velocity
				row.append([snappedf(p3.x, 0.0001), snappedf(p3.y, 0.0001), snappedf(p3.z, 0.0001), snappedf(v3.length(), 0.001), (pl as CharacterBody3D).is_on_floor()])
			ticks.append(row)
	var obs := GateObs.observe(pt)
	var msgs: Array = []
	for m in _trace_msgs.slice(msg0):
		msgs.append([int(m[0]) - gms0, m[1], m[2], m[3]])
	var ins: Array = []
	for e in pt.input_trace.slice(in0):
		ins.append([int(e[0]) - gms0, e[1], e[2], e[3]])
	var lines: Array = []
	for ln in _log.slice(log0):
		lines.append(String(ln))
	_json_out(path, {"index": idx, "step": step, "at_game_ms": maxi(PlayTest.gms() - gms0, 3000), "ticks_n": 180, "obs": obs,
		"lines": lines, "messages": msgs, "inputs": ins, "failed_before": _fail, "ticks": ticks})


## A gate verdict file written by the client (tools/live.py); waits on the wall clock, also while paused.
func _gate_verdict(path: String):
	var t0 := Time.get_ticks_msec()
	while not FileAccess.file_exists(path) and Time.get_ticks_msec() - t0 < 30000:
		await pt.get_tree().create_timer(0.05, true, false, true).timeout
	return JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null


## autoq: the test-only controls a run was started with (their receipts never count: walkgate)
func _controls(msg: Dictionary) -> Array:
	var out: Array = []
	for k in ["drop", "perturb", "fail_at", "l2_continue"]:
		if msg.has(k) and not (msg[k] is Array and (msg[k] as Array).is_empty()) and not (msg[k] is Dictionary and (msg[k] as Dictionary).is_empty()) and not (msg[k] is bool and not msg[k]):
			out.append(k)
	return out


func _run_walk(walk: Dictionary, from: String, msg: Dictionary = {}) -> Dictionary:
	_walk_name = String(walk.get("name", "walk"))
	_fail = ""
	_fail_kind = ""
	_fail_check = ""
	_fail_i = -1
	_fail_g = -1
	_cur_i = -1
	_outcomes.clear()
	_no_last_fail = bool(msg.get("no_last_fail", false))
	_stopped = false
	_wide = bool(msg.get("wide", false))
	# v8
	_walk = walk
	_ev = {}
	_ev_n = {}
	_stuck = {}
	_elsewhere = []
	_elsewhere_seen = {}
	_step_ms.clear()
	_step_rec.clear()
	_allow_logged.clear()
	_limits = msg.get("limits", {}) if msg.get("limits", {}) is Dictionary else {}
	_walk_running = true
	_first_unix = {}
	_stage_info = {}
	_t0_unix = float(msg.get("t0_unix", 0.0))
	mw = MoverWatch.new(pt)
	pt.goals.clear()
	pt.van_goal = {}
	_ts(1.0)
	for st0 in walk.get("steps", []):
		var tv: Array = _step_ts(st0)
		if float(tv[0]) < 0.0:
			return {"ok": false, "fail": "step '%s': %s (only 1 or 2)" % [String(st0.get("name", "")), String(tv[1])], "log": []}
	var stop_after := int(msg.get("stop_after", -1))
	_log.clear()
	pt.open_inputs()
	pt.flush_inputs = true
	pt.input_trace.clear()
	_trace_msgs.clear()
	# T4 v2: this run's own, never-overwritten points folder
	_run = String(msg.get("run", ""))
	if _run == "":
		_run = "%s_%s_%d" % [_walk_name, Time.get_datetime_string_from_system().replace(":", "").replace("-", ""), OS.get_process_id()]
	var rdir := "%s/points/%s" % [dir, _run]
	if DirAccess.dir_exists_absolute(rdir):
		return {"ok": false, "fail": "points folder %s exists already (a run ID is used once)" % _run, "log": []}
	DirAccess.make_dir_recursive_absolute(rdir)
	print("[live] run %s" % _run)   # adoption B4: binds the kept game.log to its run
	var identity: Dictionary = msg.get("identity", {})
	_json_out(rdir + "/walk.json", walk)
	_json_out(rdir + "/run.json", {"run": _run, "walk": _walk_name, "identity": identity, "from": from,
		"from_point": String(msg.get("from_point", "")), "pid": OS.get_process_id(), "recording": Engine.get_write_movie_path(),
		"mode": String(msg.get("mode", "")), "no_last_fail": _no_last_fail, "stop_after": int(msg.get("stop_after", -1)),
		"wide": bool(msg.get("wide", false)), "control": _controls(msg), "plants": Plant.all(), "limits": _limits,
		"debug_build": OS.is_debug_build(),
		# adoption R9: what the OLD default (no STAGE) would have chosen for this retry, decided by the client under
		# this run's identity (tools/live.py; checked by tools/method/old_default_check.py)
		"old_default": msg.get("old_default", null)})
	for old in ["walk.log", "abort"]:
		if FileAccess.file_exists(dir + "/" + old):
			DirAccess.remove_absolute(dir + "/" + old)
	DirAccess.make_dir_recursive_absolute(dir + "/points")
	var steps: Array = walk.get("steps", [])
	var start := 0
	if from != "":
		start = -1
		for k in steps.size():
			if String(steps[k].get("name", "")) == from:
				start = k
		if start < 0:
			return {"ok": false, "fail": "no step named " + from, "log": []}
	var t0 := pt.clk()
	var ctx := {"watches": [], "passed": {}, "allow": [], "running": true}
	# adoption B5: a STAGED resume's point is judged BEFORE the setup (no world change, no input yet); the game does
	# not trust the client's selector (a direct send, STAGE_DIRECT=1, bypasses it)
	if start > 0 and bool(msg.get("stage", false)):
		var sp := "%s/points/%s.json" % [dir, String(msg.get("from_point", ""))]
		var spoint = JSON.parse_string(FileAccess.get_file_as_string(sp)) if FileAccess.file_exists(sp) else null
		var elig: String = StageV2.eligibility(spoint) if typeof(spoint) == TYPE_DICTIONARY else "point %s unreadable" % sp
		if elig != "":
			print("[stage] REFUSED before setup: %s" % elig)
			return {"ok": false, "fail": "stage: REFUSED before setup (no world change, no input): " + elig, "log": []}
	for c in walk.get("setup", []):
		await _do(c)
	# the dry check: every expression read, the conditions tried, before step 1 (no game time passes meanwhile)
	var tree0 := pt.get_tree()
	var was_paused := tree0.paused
	tree0.paused = true
	_json_out(rdir + "/dry.json", {"problems": _dry_check(walk)})
	var dv = await _gate_verdict(rdir + "/dry_verdict.json")
	tree0.paused = was_paused
	if typeof(dv) != TYPE_DICTIONARY or String(dv.get("verdict", "")) != "OK":
		_walk_running = false
		var found: Array = dv.get("problems", []) if typeof(dv) == TYPE_DICTIONARY else [{"where": "the dry check", "expr": "", "error": "no answer from tools/live.py in 30 s"}]
		return {"ok": false, "refused": "dry check", "fail": "dry check: %d expression(s) don't work" % found.size(),
			"problems": found, "run": _run, "log": []}
	var gate := {}
	if start > 0:
		# T4 v2: the point is named by its ID ("<run>/<i>"), checked by the client (identity, refusal
		# rules) before this command was sent; here: it exists and is this step's
		var pid := String(msg.get("from_point", ""))
		var pp := "%s/points/%s.json" % [dir, pid]
		if pid == "" or not FileAccess.file_exists(pp):
			return {"ok": false, "fail": "resume needs a point ID (from_point); '%s' not found" % pid, "log": []}
		var point = JSON.parse_string(FileAccess.get_file_as_string(pp))
		if typeof(point) != TYPE_DICTIONARY or String(point.get("live_step", "")) != from:
			return {"ok": false, "fail": "point %s is not step '%s'" % [pid, from], "log": []}
		gate = {"point": pid, "l2": "%s/%d.l2.json" % [rdir, start]}
		_cur_i = start
		SaveGame.apply(pt.boot, point)
		# a puzzle's live state the game's own save leaves out or rewinds
		# (#6: a save mid-encounter goes back before the bend; Problem isn't saved)
		# autoq restore-check control (TEST ONLY): GATE_DROP=groups skips it, as a new puzzle missing from LIVE_GROUPS would
		if not "groups" in msg.get("drop", []):
			_restore_live(point)
		# the creatures aren't in a game save: put them back where they were
		# (after a resume they started elsewhere, which changed the situation)
		var crs := pt.get_tree().get_nodes_in_group("creature")
		var was: Array = point.get("live_creatures", [])
		for k in mini(crs.size(), was.size()):
			(crs[k] as Node3D).global_position = Vector3(float(was[k][0]), float(was[k][1]), float(was[k][2]))
		var held: Array = point.get("live_held", [])
		for k in mini(held.size(), pt.boot.players.size()):
			if String(held[k]) == "":
				continue
			var item := pt.boot.world.find_child(String(held[k]), true, false) as Carryable
			var pl: PlayerRig = pt.boot.players[k]
			if item != null and pl.held == null:
				pl.pick_up(item)
		var ln: Dictionary = point.get("live_naresh", {})
		var nz: Naresh = pt.boot.naresh
		if not ln.is_empty() and nz != null:
			# only the states a step starts from; a job or a ride isn't put back
			var st0 := int(ln["state"])
			if st0 in [Naresh.State.FOLLOW, Naresh.State.WAIT, Naresh.State.GO, Naresh.State.IDLE]:
				if nz.state == Naresh.State.SEATED:
					nz.command(null, "get_out")
				nz.global_position = Vector3(float(ln["pos"][0]), float(ln["pos"][1]), float(ln["pos"][2]))
				nz.reset_physics_interpolation()
				var li := int(ln["leader"])
				nz.leader = pt.boot.players[li] if li >= 0 else null
				nz.go_point = Vector3(float(ln["go"][0]), float(ln["go"][1]), float(ln["go"][2]))
				nz.state = st0
		var staged := bool(msg.get("stage", false))
		if staged:
			# idea test 2: the STAGED resume (StageV2): the declared puzzle + hands + van + inputs + clocks, a still hold,
			# the stage check and pictures, then the step triggers itself. No rv1 gate, no exactness layers (D1).
			_stage_info = {"point": pid, "target": String(msg.get("stage_target", from)), "search": msg.get("stage_search", []),
				"t0_unix": float(msg.get("t0_unix", 0.0))}
			if not point.has("stage"):
				_failed("stage: point %s has no stage record (an older point: ineligible)" % pid, "stage", "record")
			else:
				var bad: String = await sv.load_point(point, start, rdir)
				if bad != "":
					_failed("stage: %s" % bad, "stage", "check")
			gate["seed"] = int(point.get("rng_seed", 0))
			var nz3: Naresh = pt.boot.naresh
			_say("resumed (STAGED) at %s from its save point %s (Naresh %s, creatures %s)" % [from, pid,
				"none" if nz3 == null or not is_instance_valid(nz3) else Naresh.State.keys()[nz3.state], str(was.slice(0, 3))])
		else:
			# resume fix v1 (2026-11-17): what the restore above still lost (bodies' stored speeds and freeze,
			# van / item / player vars, players' full pose, Problem's children, clocks as ages, hearing)
			var drop: Array = msg.get("drop", [])
			var rv1 := String(point.get("resume_v", "")) == ResumeV1.VERSION
			if rv1:
				rv.restore(point, drop)
				gate["seed"] = int(point.get("rng_seed", 0))
				if not drop.is_empty():
					_say("gate control (TEST ONLY): restore without %s" % str(drop))
			# the paused hold (GPT audit #1): no game time passes between the restore and the step's first
			# action, as in the fresh run (h1's 1 s running settle and the running verdict wait are gone)
			var tree := pt.get_tree()
			var hold0 := [Time.get_ticks_msec(), Engine.get_physics_frames(), PlayTest.gms()]
			if rv1:
				tree.paused = true
				await tree.process_frame
				await tree.process_frame
				rv.apply_clock(point, drop)
			# T4 v2 layer 2: observe NOW, before any game time passes (rv1: after 2 paused frames for deferred work)
			_json_out("%s/%d.restored.obs.json" % [rdir, start], GateObs.observe(pt, {"test.@open_watches": "[]", "test.@needs": "[]"}))
			if _wide:
				_json_out("%s/%d.restored.wide.json" % [rdir, start], GateObs.wide(pt))
			_say("gate: restored observation written (%s)" % String(gate["point"]))
			var pert: Dictionary = msg.get("perturb", {})
			if not rv1:
				# test-only control (T4 v2 layer 3): move an actor AFTER the immediate observation
				if not pert.is_empty() and String(pert.get("what", "")) == "van":
					pt.camper().global_position += Vector3(float(pert.get("dx", 0.0)), 0, 0)
					_say("gate control: van moved %.2f m after the immediate observation" % float(pert.get("dx", 0.0)))
				await pt.wait(1.0)
			# the client's layer 1+2 verdict before the step's first input (rv1: still paused)
			var v = await _gate_verdict(String(gate["l2"]))
			if typeof(v) == TYPE_DICTIONARY and String(v.get("verdict", "")) != "SAME" and bool(msg.get("l2_continue", false)):
				# test-only control (GATE_L2_CONTINUE): go on past a layer 1+2 DIFFERENT so layer 3 can be shown live;
				# the receipt keeps the DIFFERENT (such a run never counts as a resume)
				_say("gate control (TEST ONLY): layer 1+2 %s, continuing to show layer 3" % String(v.get("verdict", "")))
			elif typeof(v) != TYPE_DICTIONARY or String(v.get("verdict", "")) != "SAME":
				_failed("gate: %s before any input (%s)" % ["no layer 1+2 verdict in 30 s" if typeof(v) != TYPE_DICTIONARY else "layer 1+2 " + String(v.get("verdict", "?")),
					"" if typeof(v) != TYPE_DICTIONARY else String(v.get("why", "")).substr(0, 200)], "gate", "layer1+2")
			else:
				_say("gate: layer 1+2 SAME (%s)" % String(gate["point"]))
			if rv1 and _fail == "":
				# the final pre-input check (GPT audit #1): the world as it will start the step must still equal the point
				rv.apply_clock(point, drop)
				var fobs := GateObs.observe(pt, {"test.@open_watches": "[]", "test.@needs": "[]"})
				_json_out("%s/%d.final.obs.json" % [rdir, start], fobs)
				var vf = await _gate_verdict("%s/%d.l2f.json" % [rdir, start])
				if typeof(vf) != TYPE_DICTIONARY or String(vf.get("verdict", "")) != "SAME":
					if not bool(msg.get("l2_continue", false)):
						_failed("gate: final pre-input check %s (%s)" % ["missing" if typeof(vf) != TYPE_DICTIONARY else String(vf.get("verdict", "?")),
							"" if typeof(vf) != TYPE_DICTIONARY else String(vf.get("why", "")).substr(0, 200)], "gate", "final")
				else:
					_say("gate: final pre-input check SAME (%s)" % String(gate["point"]))
				rv.apply_clock(point, drop)
				# the release check (GPT results audit #3): no await from here to the step's first input, so compare
				# NOW, in this tick, with the observation the client approved (clock / frame stamps re-applied from the
				# point, so they are left out); anything else that moved during the wait for the verdict fails it
				var rel := GateObs.observe(pt, {"test.@open_watches": "[]", "test.@needs": "[]"})
				_json_out("%s/%d.release.obs.json" % [rdir, start], rel)
				if _fail == "" and fobs.has("fields"):
					var moved: Array = []
					for k in rel["fields"]:
						if _rx_stamps.search(String(k)) == null and String(rel["fields"][k]) != String(fobs["fields"].get(k, "<absent>")):
							moved.append(String(k))
					for k in fobs["fields"]:
						if not rel["fields"].has(k):
							moved.append(String(k) + " (gone)")
					if not moved.is_empty() and not bool(msg.get("l2_continue", false)):
						_failed("gate: release check: changed while waiting for the verdict: %s" % ", ".join(moved.slice(0, 8)), "gate", "release")
					elif moved.is_empty():
						_say("gate: release check SAME (%s)" % String(gate["point"]))
				# test-only control (layer 3): move an actor after the release check, just before the step
				if not pert.is_empty() and String(pert.get("what", "")) == "van":
					pt.camper().global_position += Vector3(float(pert.get("dx", 0.0)), 0, 0)
					_say("gate control: van moved %.2f m after the release check" % float(pert.get("dx", 0.0)))
			if rv1:
				tree.paused = false
				# (v8: game ms is the GameClock now, which stands still while paused: +0 = no game time passed held)
				_say("gate: held paused %d wall ms; physics frames +%d, game ms +%d while held" % [Time.get_ticks_msec() - int(hold0[0]),
					Engine.get_physics_frames() - int(hold0[1]), PlayTest.gms() - int(hold0[2])])
			# no Naresh in some puzzles (#6): the old line read his state and died on it
			var nz2: Naresh = pt.boot.naresh
			var nar := "none" if nz2 == null or not is_instance_valid(nz2) else "%s %s" % [Naresh.State.keys()[nz2.state], _f3(nz2.global_position)]
			var gh2 := pt.get_tree().get_first_node_in_group("ghat") as Ghat
			_say("resumed at %s from its save point (Naresh %s, creatures %s%s)" % [from, nar, str(was.slice(0, 2)),
				"" if gh2 == null else ", ghat phase '%s', Problem %s" % [gh2.phase, "out" if gh2.problem != null else "none"]])
	if _fail != "":
		return await _end_walk(steps, start, from, t0)
	_watcher(ctx)
	snag = SnagWatch.new(self)       # adoption C0: every tick, a held item's snapshot; a snag pauses for its pictures
	snag.run(ctx)
	var i := start
	while i < steps.size() and _fail == "":
		if FileAccess.file_exists(dir + "/abort"):
			_failed("the client saw in the log: " + FileAccess.get_file_as_string(dir + "/abort").strip_edges(), "abort", "client")
			break
		var st: Dictionary = steps[i]
		var nm := String(st.get("name", "step %d" % i))
		_cur_i = i
		# v8 (GPT audit #1): every boundary is entered at 1x; the step's own speed goes on after its point
		_ts(1.0)
		# T4 v2: the boundary's independent observation, in the same tick as the point (no await between)
		var open_w: Array = []
		for w0 in ctx["watches"]:
			open_w.append(String(w0["name"]))
		var needs_open: Array = []
		for nd0 in st.get("needs", []):
			if not ctx["passed"].has(nd0):
				needs_open.append(String(nd0))
		# the wide diagnostic (WIDE_OBS) BEFORE the point, same tick: its capture time never sits between the point's
		# clocks and the step's start (a resume lines its clocks up with the point)
		if _wide:
			_json_out("%s/%d.wide.json" % [rdir, i], GateObs.wide(pt))
		var obs0 := GateObs.observe(pt, {"test.@open_watches": JSON.stringify(open_w), "test.@needs": JSON.stringify(needs_open)})
		_json_out("%s/%d.obs.json" % [rdir, i], obs0)
		var point := SaveGame.collect(pt.boot, true)
		point["live_step"] = nm
		point["point_id"] = "%s/%d" % [_run, i]
		point["identity"] = identity
		_snap_live(point)
		var crs: Array = []
		for cr in pt.get_tree().get_nodes_in_group("creature"):
			var cp: Vector3 = (cr as Node3D).global_position
			crs.append([cp.x, cp.y, cp.z])
		point["live_creatures"] = crs
		# a game save doesn't keep what's in hand or where Naresh stands and
		# whom he follows (a resume put him at the van, P1's hands empty)
		var held: Array = []
		for pl in pt.boot.players:
			held.append(String(pl.held.name) if pl.held != null else "")
		point["live_held"] = held
		var nz: Naresh = pt.boot.naresh
		if nz != null and is_instance_valid(nz):
			point["live_naresh"] = {"pos": [nz.global_position.x, nz.global_position.y, nz.global_position.z],
				"state": int(nz.state), "leader": pt.boot.players.find(nz.leader) if nz.leader != null else -1,
				"go": [nz.go_point.x, nz.go_point.y, nz.go_point.z]}
		# v8 (GPT audit #9): the game clock's stamp is REQUIRED (no fall-back to the PC clock)
		rv.collect(point, int(obs0["meta"]["stamp_ms"]), int(obs0["meta"]["physics_frames"]))
		# idea test 2: the stage block (same tick), with its refusal reasons judged on the live objects
		point["stage"] = sv.collect(obs0)
		_json_out("%s/%d.json" % [rdir, i], point)
		# idea test 2 (3.3): the producer's pictures at its points (STAGE_SHOTS), paused: no game time passes for them
		var shots_at: Array = (msg.get("stage_shots", []) as Array).map(func(x): return int(x))   # JSON numbers come as floats
		if i in shots_at and not (i == start and bool(msg.get("stage", false))):
			pt.get_tree().paused = true
			await sv.pictures("point_%d" % i, rdir)
			pt.get_tree().paused = false
		# v8 (spec_tspeed T2): the step's speed, right after its point, before any needs wait, sample or action
		var tsv: Array = _step_ts(st)
		_ts(float(tsv[0]))
		ctx["allow"] = st.get("allow", [])
		# v8 fix round (GPT results audit #9): the step's timer and limit start HERE, before its needs wait (the previous
		# step's stayed armed through it), and that wait counts in the step's time
		var lim_ms := int(_limits.get(nm, -1))
		ctx["step_from"] = pt.clk()
		ctx["step_g0"] = PlayTest.gms()
		ctx["step_w0"] = Time.get_ticks_msec()
		ctx["step_max_ms"] = int(float(st.get("max", 300.0)) * 1000.0)
		ctx["step_limit_game"] = lim_ms
		ctx["step_name"] = nm
		# what this step needs from earlier watches
		for need in st.get("needs", []):
			var armed: bool = ctx["passed"].has(need)
			for w in ctx["watches"]:
				armed = armed or w["name"] == need
			if not armed:
				# a watch from a step before the resume point: arm it now (a
				# resumed run waited 23 min for a watch nobody had armed)
				var plan := {}
				# autoq (GPT audit #1): the nearest definition BEFORE this step (it took the last one in the whole
				# walk, so a later step's edit could change what an earlier step re-arms)
				for st2 in steps.slice(0, i):
					for e2 in st2.get("expect", []):
						if String(e2.get("name", "")) == need:
							plan = e2
				if plan.is_empty():
					_failed("%s needs '%s', which no earlier step expects" % [nm, need], "needs", need)
					break
				ctx["watches"].append({"name": need, "expr": String(plan.get("expr", "true")), "step": nm,
					"within_ms": int(float(plan.get("within", 5.0)) * 1000.0), "from": pt.clk(), "from_g": PlayTest.gms()})
				_say("armed '%s' again (resumed past the step that set it)" % need)
			while not ctx["passed"].has(need) and _fail == "":
				await pt.wait(0.1)
		if _fail != "":
			break
		# the frame: a recording at a fixed fps cuts a resumed take here (tools/record_walk.sh)
		_say("step %s (%.0f s, frame %d)" % [nm, pt.el_ms(t0) / 1000.0, Engine.get_frames_drawn()])
		# v8 (GPT audit #5): the step line above stays byte-compatible; speed and limit go on their own line
		_say("  speed: tspeed %s (%s; engine %.2fx, %d ticks/s); limit: %s" % [str(float(tsv[0])),
			String(tsv[1]) if String(tsv[1]) != "" else "asked %s" % str(st.get("tspeed", _walk.get("tspeed", 1))),
			Engine.time_scale, Engine.physics_ticks_per_second,
			("%.1f game s (measured: 3 x + 2 s)" % (lim_ms / 1000.0)) if lim_ms > 0 else "unmeasured (max %d s)" % int(float(st.get("max", 300.0)))])
		_t3_sample("%s/%d.t3.json" % [rdir, i], i, nm, PlayTest.gms(), _log.size() - 2, _trace_msgs.size(), pt.input_trace.size())
		var fa: Dictionary = msg.get("fail_at", {})
		if not fa.is_empty() and int(fa.get("step", -1)) == i:
			_break_after(nm, float(fa.get("s", 0.0)))
		# seed-v1 (resume fix): the global RNG from the same seed right before the step's first action, in the
		# fresh run (its own point's seed) and in a resume (the restored point's seed)
		seed(int(gate["seed"]) if i == start and gate.has("seed") else int(point.get("rng_seed", 0)))
		# idea test 2: the step-local observer (both arms, R4) and the first action's time
		sv.step_begin(i, rdir)
		_first_unix[str(i)] = Time.get_unix_time_from_system()
		if i == start and not _stage_info.is_empty():
			_say("stage: first action of %s at unix %.3f (%.1f s after the retry was invoked)" % [nm, float(_first_unix[str(i)]),
				float(_first_unix[str(i)]) - float(_stage_info.get("t0_unix", 0.0))])
		for c in st.get("do", []):
			if _fail != "":
				break
			var c_g0 := PlayTest.gms()
			var r: Dictionary = await _do(c)
			if not bool(r.get("ok", true)) and _fail == "":
				# v8 (spec 4): a walk helper that owned a player failed with no progress: the FAIL is `stuck`
				# (blocker, picture), else the plain `do` FAIL stands
				var pk := "P2" if String(c.get("do", "")) == "walk" and int(c.get("who", 1)) == 2 else "P1"
				if String(c.get("do", "")) == "walk" and mw.helper_stuck(pk, c_g0):
					_say("  walk: %s gave up after %d sidestep(s)" % [pk, int(r.get("sidesteps", 0))])
					_fail_stuck(pk)
				else:
					var err := " (%s)" % String(r["error"]) if r.has("error") else ""
					_failed("%s: '%s' did not work%s %s" % [nm, String(c.get("do", "")), err, JSON.stringify(c)], "do", "%d:%s" % [st.get("do", []).find(c), String(c.get("do", ""))])
		for e in st.get("expect", []):
			if _fail != "":
				break
			var within := float(e.get("within", 5.0))
			var w := {"name": String(e.get("name", nm)), "expr": String(e.get("expr", "true")), "step": nm,
				"within_ms": int(within * 1000.0), "from": pt.clk(), "from_g": PlayTest.gms()}
			if bool(e.get("watch", false)):
				ctx["watches"].append(w)
				continue
			while _fail == "" and not ctx["passed"].has(w["name"]):
				# v8 fix round (GPT results audit #9): expect deadlines on GAME time (a busy PC stalls the wall clock)
				var chk := _truth(String(w["expr"]))
				if String(chk[1]) != "":
					_failed("%s: '%s' can't be checked: %s (%s)" % [nm, w["name"], chk[1], w["expr"]], "expect", String(w["name"]))
				elif bool(chk[0]):
					ctx["passed"][w["name"]] = true
					_say("PASS %s (%.1f s)" % [w["name"], (PlayTest.gms() - int(w["from_g"])) / 1000.0])
					_outcomes.append([_cur_i, "PASS", String(w["name"])])
				elif _w_el(w) > int(w["within_ms"]):
					_failed("%s: expected '%s' (%s) within %.0f s" % [nm, w["name"], w["expr"], within], "expect", String(w["name"]))
				else:
					await pt.wait(0.1)
		if _fail == "":
			# v8 (spec 6): the step's game ms from entry to completion (+ its speed and wall ms, GPT audit #5)
			var gms_st := PlayTest.gms() - int(ctx["step_g0"])
			_step_ms.append([i, nm, gms_st])
			_step_rec.append([i, nm, float(tsv[0]), Engine.time_scale, Engine.physics_ticks_per_second, gms_st,
				Time.get_ticks_msec() - int(ctx["step_w0"])])
			mw.flush(_movers_path())
			i += 1
			if stop_after >= 0 and i > stop_after:
				_stopped = true
				_ts(1.0)
				_say("stopped after step %s (stop_after, a probe)" % nm)
				break
	# the open watches still get their time once the steps are done
	while _fail == "" and not _stopped and not ctx["watches"].is_empty() and not FileAccess.file_exists(dir + "/abort"):
		await pt.wait(0.1)
	ctx["running"] = false
	return await _end_walk(steps, i, from, t0)


func _end_walk(steps: Array, i: int, from: String, t0: Vector2i) -> Dictionary:
	# 2026-12-03: game ms from the first FAIL to here, before the pictures (v8fix/until_fail: a FAIL ends the walk at once)
	var fail_to_end := PlayTest.gms() - _fail_g if _fail_g >= 0 else -1
	_ts(1.0)                         # v8: the walk ends at 1x
	_walk_running = false
	# adoption B2: the world at the walk's end, in the stage block's shape (the compare tool's end state of the LAST
	# step played, which has no next point); taken before any picture or release
	if _run != "":
		_json_out("%s/points/%s/end_stage.json" % [dir, _run], {"next_i": i, "failed": _fail != "", "stopped": _stopped,
			"stage": sv.collect({})})
	# v8 (spec 5, RULING): the stuck picture FIRST, before the releases: from the side, a temporary camera (no
	# player moved); how far the mover went since the latch is logged, and named on the picture if > 0.3 m
	var pictures: Array = []
	if snag != null:                 # adoption C0: a snag's pictures being rendered finish first
		var ws := Time.get_ticks_msec()
		while snag.busy and Time.get_ticks_msec() - ws < 5000:
			await pt.get_tree().process_frame
	if not _stuck.is_empty():
		var w0 := Time.get_ticks_msec()
		while not bool(_stuck.get("shot_done", false)) and Time.get_ticks_msec() - w0 < 5000:
			await pt.get_tree().process_frame
		var pic := String(_stuck.get("picture_result", "no picture: not rendered in 5 s"))
		_stuck["picture_result"] = pic
		if not pic.begins_with("no picture"):
			pictures.append(pic)
	_release()
	pt.release_everything()
	# T4 v2 (found by the cancel control, run A): the releases are queued input events; until they
	# are flushed the old presses still read as held (CTRL was "held" at the picture). Flush, then
	# check and take the picture.
	Input.flush_buffered_events()
	await pt.get_tree().physics_frame
	var held_at_shot: Array = []
	for k in GateObs.KEYS:
		if Input.is_physical_key_pressed(k):
			held_at_shot.append("key:%d" % k)
	for bt in range(JOY_BUTTON_SDL_MAX):
		if Input.is_joy_button_pressed(0, bt as JoyButton):
			held_at_shot.append("pad:%d" % bt)
	var shot := ""
	if _fail != "":
		_say("inputs held at the failure picture: %s; presses dropped by the gate so far: %d" % [str(held_at_shot), pt.blocked_sends])
		await pt.shot("walk_fail")
		shot = ProjectSettings.globalize_path(pt.shots_dir + "/test_walk_fail.png")
		pictures.append(shot)
		# adoption B4 (2026-12-03): the failure picture KEPT in the run folder (fail_<i>.png); the shared
		# test_walk_fail.png is overwritten by the next failing run. Plant: EVIDENCE_OFF=1 / pic skips it.
		var eoff := OS.get_environment("EVIDENCE_OFF")
		if _run != "" and eoff != "1" and eoff != "pic":
			var kept := "%s/points/%s/fail_%d.png" % [dir, _run, _fail_i]
			var cp := DirAccess.copy_absolute(shot, ProjectSettings.globalize_path(kept))
			if cp == OK:
				pictures.append(ProjectSettings.globalize_path(kept))
			else:
				_say("evidence: the failure picture could not be kept in the run folder (error %d)" % cp)
	mw.flush(_movers_path())
	pt.goals.clear()
	pt.van_goal = {}
	var st_extra := {"step_ms": _step_ms.duplicate(), "step_rec": _step_rec.duplicate(), "pictures": pictures,
		"picture": pictures[0] if not pictures.is_empty() else "", "plants": Plant.all(), "limits": _limits,
		"elsewhere": _elsewhere.duplicate(true), "first_action_unix": _first_unix.duplicate(), "stage": _stage_info.duplicate(true),
		"t0_unix": _t0_unix, "fail_to_end_g_ms": fail_to_end,
		"snags": snag.records.map(func(r): return {"snag": r["snag"], "step": r["step"], "verdict": r["verdict"], "line": r["line"], "pictures": r["pictures"]}) if snag != null else []}
	if not _stuck.is_empty():
		st_extra["mover"] = String(_stuck["mover"])
		st_extra["blocker"] = String(_stuck["blocker"])
		st_extra["mover_tail"] = mw.tail(String(_stuck["mover"]))
		st_extra["stuck"] = {"by": String(_stuck["by"]), "short": float(_stuck["short"]), "still_s": float(_stuck["still_s"]),
			"line": String(_stuck["line"]), "picture": String(_stuck.get("picture_result", "")), "latch_frame": int(_stuck["frame"])}
	if not pictures.is_empty():
		_say("LOOK FIRST: %s" % String(pictures[0]))
	_say("%s %s in %.0f s" % ["FAILED" if _fail != "" else "DONE", _walk_name, pt.el_ms(t0) / 1000.0])
	var failed_step := String(steps[mini(i, steps.size() - 1)].get("name", "")) if _fail != "" and steps.size() > 0 else ""
	# where the next run starts by default (tools/live.py: resume from the last failed step)
	# autoq (GPT audit #3): the run's structured end record
	if _run != "":
		_json_out("%s/points/%s/end.json" % [dir, _run], {"status": "FAILED" if _fail != "" else ("STOPPED" if _stopped else "DONE"),
			"failed_index": _fail_i if _fail != "" else -1, "failed_step": failed_step, "kind": _fail_kind, "check": _fail_check,
			"text": _fail, "outcomes": _outcomes.duplicate(), "steps": steps.size(), "from": from}.merged(st_extra))
	var lf := "%s/points/%s_last_fail.json" % [dir, _walk_name]
	if _no_last_fail or _stopped:
		pass                             # autoq child / probe: last_fail is the producer's, never touched here
	elif _fail != "":
		var ff := FileAccess.open(lf, FileAccess.WRITE)
		ff.store_string(JSON.stringify({"step": failed_step, "index": mini(i, steps.size() - 1), "fail": _fail,
			"from": from, "at": Time.get_datetime_string_from_system(), "run": _run,
			"point": "%s/%d" % [_run, mini(i, steps.size() - 1)]}))
		ff.close()
	elif FileAccess.file_exists(lf):
		DirAccess.remove_absolute(lf)
	return {"ok": _fail == "", "fail": _fail, "failed_step": failed_step, "picture": st_extra["picture"],
		"log": _log.duplicate(), "shot": shot, "run": _run, "held_at_shot": held_at_shot,
		"blocked_sends": pt.blocked_sends, "input_sends": pt.input_sends, "walk_gen": pt.walk_gen}


## v8 (spec_tspeed T5, GPT audit #11): the ghat's events the 1x / 2x comparison judges (tools/method/tspeed_walk.py),
## read-only, one line per change into points/<run>/events.jsonl: the net put on (and each player's pulling work
## since the last toggle: P1 = E held, P2 = the pad's X held), each pour (coolant up), the radiator cooling to 104 C
## after a boil, the engine on / off, each window it leans in at, each held breath (P1 Ctrl, P2 the pad's B) and its
## release, the search's phase / restarts and the cap blowing.
var _ev := {}
## adoption B2 (F4): event lines written per step index (str) in this run; the step observer's receipt carries it
var _ev_n := {}


func _events_tick() -> void:
	var g := pt.get_tree().get_first_node_in_group("ghat") as Ghat
	var c: Camper = pt.camper()
	if g == null or c == null or c.attack == null:
		return
	var ms := PlayTest.gms()
	var rows: Array = []
	var now := {"tarped": c.attack.tarped, "work": c.attack.tarp_work, "engine": c.engine_on, "coolant": c.coolant,
		"window": String(g.breath_p.seat_role) if g.breath_p != null else "", "p1_hold": Input.is_physical_key_pressed(KEY_CTRL),
		"p2_hold": Input.is_joy_button_pressed(0, JOY_BUTTON_B), "phase": g.phase, "restarts": g.search_restarts,
		"cap": c.cap_blows, "boiled": c.boiled_dry, "temp": c.temp}
	if _ev.is_empty():
		_ev = now.duplicate()
		_ev["w1"] = 0.0
		_ev["w2"] = 0.0
		_ev["pour0"] = -1.0
		_ev["hot"] = c.boiled_dry
	var dw := float(now["work"]) - float(_ev["work"])
	if dw > 0.0:
		if Input.is_physical_key_pressed(KEY_E):
			_ev["w1"] = float(_ev["w1"]) + dw
		if Input.is_joy_button_pressed(0, JOY_BUTTON_X):
			_ev["w2"] = float(_ev["w2"]) + dw
	if bool(now["tarped"]) != bool(_ev["tarped"]):
		rows.append({"ev": "net_on" if now["tarped"] else "net_off", "p1_work": snappedf(float(_ev["w1"]), 0.01), "p2_work": snappedf(float(_ev["w2"]), 0.01)})
		_ev["w1"] = 0.0
		_ev["w2"] = 0.0
	var dc := float(now["coolant"]) - float(_ev["coolant"])
	if dc > 0.005 and float(_ev["pour0"]) < 0.0:
		_ev["pour0"] = float(_ev["coolant"])
	elif dc <= 0.0005 and float(_ev["pour0"]) >= 0.0:
		rows.append({"ev": "pour", "from": snappedf(float(_ev["pour0"]), 0.001), "to": snappedf(float(now["coolant"]), 0.001)})
		_ev["pour0"] = -1.0
	# armed once per boil (on the change to boiled dry), so "cool104" is one event, not one per sample
	if bool(now["boiled"]) and not bool(_ev["boiled"]):
		_ev["hot"] = true
	if bool(_ev["hot"]) and float(now["temp"]) <= 104.0:
		rows.append({"ev": "cool104", "temp": snappedf(float(now["temp"]), 0.1)})
		_ev["hot"] = false
	for k in ["engine", "window", "p1_hold", "p2_hold", "phase", "restarts", "cap"]:
		if str(now[k]) != str(_ev[k]):
			rows.append({"ev": k, "v": now[k]})
	for k in now:
		_ev[k] = now[k]
	if rows.is_empty() or _run == "":
		return
	var path := "%s/points/%s/events.jsonl" % [dir, _run]
	var f := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	for r in rows:
		r["ms"] = ms
		r["i"] = _cur_i
		f.store_line(JSON.stringify(r))
		_ev_n[str(_cur_i)] = int(_ev_n.get(str(_cur_i), 0)) + 1
	f.close()


const GIVE_UP := ["I can't get there.", "I can't get any closer than this.", "Found a way round!"]

## Alongside the steps, every 0.1 s: the open watches and the always-on rules.
func _watcher(ctx: Dictionary) -> void:
	_events.clear()
	var mark := Vector3.INF
	var still := 0.0
	var van_mark := Vector3.INF
	var van_still := 0.0
	var n_samples := 0
	while bool(ctx["running"]) and _fail == "":
		# v8 (spec 4): every 6 physics ticks = 0.1 game s at any test speed (pt.wait(0.1) ignored the time scale)
		for _k in 6:
			await pt.get_tree().physics_frame
		if not bool(ctx["running"]) or _fail != "":
			break
		if FileAccess.file_exists(dir + "/abort"):
			_failed("the client saw in the log: " + FileAccess.get_file_as_string(dir + "/abort").strip_edges(), "abort", "client")
			break
		# v8: each mover with a goal, progress over the last 2.0 game s (MoverWatch); a step's allow
		# "<mover>_still" (p1_still, p2_still, naresh_still, van_still, creature_still) exempts that mover only
		if not pt.get_tree().paused:
			_events_tick()
			var stuck: Array = mw.sample(PlayTest.gms(), _cur_i)
			n_samples += 1
			if n_samples % 10 == 0:
				mw.flush(_movers_path())
			for s in stuck:
				var key := String(s["key"])
				if bool(s.get("far", false)):
					_elsewhere_report(key)       # v8 fix round (audit #4): reported, the walk goes on
					continue
				var an := ("creature" if key.begins_with("creature:") else key.to_lower()) + "_still"
				if an in ctx["allow"]:
					var lk := "%d|%s|%s" % [_cur_i, an, key]
					if not _allow_logged.has(lk):
						_allow_logged[lk] = true
						_say("allowed: %s would be stuck (no progress 2.0 s) in this step (allow %s)" % [key, an])
					continue
				_fail_stuck(key)
				break
			if _fail != "":
				break
		# read fresh each tick: there's no Naresh before a jump, and a jump
		# makes a new one (the first watcher read him once and died on it).
		# No Naresh (the bridge, #5) must not switch the rest off: it skipped
		# the step limits and the watches too, and a stuck van sat 90 s
		# unwatched (the user, 2026-10-20)
		var n: Naresh = pt.boot.naresh
		var has_n := n != null and is_instance_valid(n)
		var allow: Array = ctx["allow"]
		var watches: Array = ctx["watches"]
		# v8 (spec 6): a measured step's limit on GAME ms (3 x measured + 2 s); unmeasured: its max on el_ms as before
		if ctx.has("step_from") and int(ctx.get("step_limit_game", -1)) > 0:
			if PlayTest.gms() - int(ctx["step_g0"]) > int(ctx["step_limit_game"]):
				_failed("step %s took longer than its measured limit (%.1f game s)" % [ctx["step_name"], int(ctx["step_limit_game"]) / 1000.0], "limit", String(ctx["step_name"]))
				break
		elif ctx.has("step_from") and pt.el_ms(ctx["step_from"]) > int(ctx["step_max_ms"]):
			_failed("step %s took longer than its limit" % ctx["step_name"], "limit", String(ctx["step_name"]))
			break
		for w in watches.duplicate():
			var chk := _truth(String(w["expr"]))
			if String(chk[1]) != "":
				_failed("%s: '%s' can't be checked: %s (%s) (watched)" % [w["step"], w["name"], chk[1], w["expr"]], "watch", String(w["name"]))
			elif bool(chk[0]):
				ctx["passed"][w["name"]] = true
				watches.erase(w)
				_say("PASS %s (%.1f s, watched)" % [w["name"], (PlayTest.gms() - int(w.get("from_g", PlayTest.gms()))) / 1000.0])
				_outcomes.append([_cur_i, "PASS", String(w["name"])])
			elif _w_el(w) > int(w["within_ms"]):    # game time (audit #9)
				_failed("%s: expected '%s' (%s) in time (watched)" % [w["step"], w["name"], w["expr"]], "watch", String(w["name"]))
		# the van: someone driving with the throttle down, and it doesn't move
		# for 5 s = stuck (the skill's "nothing that should move stands still")
		var c: Camper = pt.camper()
		var pushing := c != null and c.engine_on and pt.p1().seat != null and Input.is_physical_key_pressed(KEY_W)
		if pushing and van_mark != Vector3.INF and c.global_position.distance_to(van_mark) < 0.3:
			van_still += 0.1
			if van_still > 5.0 and not "van_still" in allow:
				_failed("the van stuck for 5 s, throttle down: " + await pt.van_stuck_report(), "van_stuck", "van")
				break
		elif c != null:
			van_still = 0.0
			van_mark = c.global_position
		if not has_n:
			continue
		for ev in _events:
			var t := String(ev[2])
			if ev[1] == "hears" and t in GIVE_UP and not t in allow:
				_failed("Naresh: '%s' (%s at %s, job '%s')" % [t, Naresh.State.keys()[n.state], _f3(n.global_position), n.job], "naresh", t)
			elif ev[1] == "sees" and t.begins_with("You wake up") and not "taken" in allow:
				_failed("%s was taken: %s" % [ev[0], t], "taken", String(ev[0]))
		_events.clear()
		if n.state == Naresh.State.TAKEN and not "naresh_taken" in allow:
			_failed("Naresh was taken (near %s)" % n.taken_near, "taken", "naresh")
			break
		# Naresh should be moving: on his way somewhere, or following someone far off
		var moving := n.state == Naresh.State.GO or (n.state == Naresh.State.FOLLOW and n.leader != null
			and not n.watching_at_rail() and Vector2(n.leader.global_position.x - n.global_position.x, n.leader.global_position.z - n.global_position.z).length() > 4.0)
		if moving and mark != Vector3.INF and n.global_position.distance_to(mark) < 0.3:
			still += 0.1
			if still > 6.0 and not "naresh_still" in allow:
				_failed("Naresh stuck for 6 s in %s at %s (job '%s')" % [Naresh.State.keys()[n.state], _f3(n.global_position), n.job], "naresh", "still")
		else:
			still = 0.0
			mark = n.global_position
