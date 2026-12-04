## (no class_name: preloaded by LiveControl, test only)
extends RefCounted

## Idea test 2 (2026-12-02, notes/idea_tests/resume_spec.md + its REVIEW AMENDMENTS R1-R6): a STAGED resume.
## "Load still, then trigger": a step's start is put back from its save point (the game save + what a puzzle DECLARES
## below), the world runs a short still hold with the creatures and the active puzzle held, the start is checked
## against the point (tolerant: it proves the start, not bit-exactness), three pictures are taken, then the step's own
## actions trigger it. No exactness layers, no qualifying games (D1: a resume is for FIXING speed; the final fresh run
## proves). A start the declared entries can't rebuild cheaply is REFUSED and an earlier point is used (tools/live.py
## searches nearest first).
##
## At every point (fresh run and staged run alike) `collect` adds a `stage` block: the active puzzle's plain vars and
## its creature, the continuous inputs held (signed axes), each player's hands / box / crouch / map, the movers'
## speeds, the declared stamps as AGES, the tower tracker's test state, and the REFUSAL reasons judged while the live
## objects are there (R2: Python can't evaluate the scene tree on a saved point).
## `step_begin` starts a step-local observer in BOTH arms (R4): keeper suspicion / states / takes, sounds, creaks,
## gulls, box events, hands, the map, the van, coolant, director calls (a witnessed call, R2) -> <i>.stepobs.json.
## Plants (test-side, --method-fixture): stage_no_hold (step 4 skips the pick-up), stage_stale_stamp (the release
## doesn't re-age the declared stamps).
## Adoption B1 / B2 / R9 (2026-12-03, adopt_spec 4 + 12 R3 R4 R9): a worn box is picked up and WORN again (plant
## stage_no_wear: picked up, not worn); the test event logger's state (LiveControl._ev) is saved in the stage block and
## restored at the release (plant stage_ev_fresh: left empty, the old phantom `cool104`); the hold is observed EVERY
## tick, not only its two ends (plant stage_hold_blip: a coolant change at hold tick 10 that reverses at tick 20); the
## step observer samples the keeper's path at matched game ages (every 0.25 s) and the step's first PHYSICAL input
## apart from its dispatch (plant stage_kp_perturb: the restored keeper moved 2 m along its leg at the release); every
## picture writes the on-screen UI texts beside it (<tag>_ui.json) so a UI overlay difference is logged. The van's
## cap_blows (left out by the game save) is saved, restored and checked (plant stage_no_capblows: left at the save's 0).
## The van's temperature (it runs on through the hold: the van is not held) is set back at the release and checked
## (plant stage_temp_drift); the event logger's state is checked field by field at the release (plant stage_ev_fresh).

const VERSION := "stage-1"
## The per-puzzle declaration (spec 1.3): data, never code per step. The property holding the creature, its own
## spawn, the GameClock stamps (ms; < 0 = unset), the vars the stage check compares, the tell line.
const DECL := {
	"coast_watch": {"creature": "creature", "stamps_ms": ["_kp_last_ms", "gull_flush_ms", "gull_home_ms", "van_mode_ms", "van_end_ms"],
		"discrete": ["kp_phase", "kp_target", "kp_from", "gull_state", "van_mode", "creaks", "gull_flushes", "deliveries", "removals", "sighted_by"],
		"float": ["kp_corner_t"], "tell": "[cw] keeper back to its round"},
}
## continuous controls a staged start may hold again (R2: never an interaction press)
const CONT_KEYS := [KEY_CTRL, KEY_SHIFT, KEY_W, KEY_A, KEY_S, KEY_D]
const CONT_PAD := [JOY_BUTTON_B]
const CONT_MOUSE := [MOUSE_BUTTON_RIGHT]
const HOLD_TICKS := 30           ## the still hold: 0.5 game s at 60 ticks

var lc
var pt: PlayTest
var _held_modes := {}            ## node -> its process_mode before the hold
var _obs := {}                   ## the step observer's record
var _dir_rec := {"calls": 0, "stale": 0, "first": {}}
var _wrapped: Object = null      ## the creature whose director is wrapped
var release_ms := -1


func _init(l) -> void:
	lc = l
	pt = l.pt


func _cw() -> Node:
	return pt.get_tree().get_first_node_in_group("coast_watch")


func _active_cw() -> bool:
	var cw := _cw()
	if cw == null:
		return false
	if cw.get("creature") != null:
		return true
	var near := INF
	for p in pt.boot.players:
		near = minf(near, (p as Node3D).global_position.distance_to((cw.get("tower_xf") as Transform3D).origin))
	return near < 250.0


func _items_near(r: float) -> Array:
	var out: Array = []
	for n in pt.get_tree().get_nodes_in_group("carryable"):
		var it := n as Carryable
		if it == null or it.is_queued_for_deletion():
			continue
		var near := INF
		for p in pt.boot.players:
			near = minf(near, (p as Node3D).global_position.distance_to(it.global_position))
		if near < r:
			out.append(it)
	out.sort_custom(func(x, y): return String(x.name) < String(y.name))
	return out


func _creatures_near(r: float) -> Array:
	var out: Array = []
	for cr in pt.get_tree().get_nodes_in_group("creature"):
		var near := INF
		for p in pt.boot.players:
			near = minf(near, (p as Node3D).global_position.distance_to((cr as Node3D).global_position))
		if near < r:
			out.append(cr)
	return out


static func _f3(v: Vector3) -> Array:
	return [snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001)]


# --- collect (at every point, same tick) ---------------------------------------------------------------

func collect(obs0: Dictionary) -> Dictionary:
	var s := {"v": VERSION}
	var refuse: Array = []
	# inputs (signed axes: GateObs keeps only which axis moved, R2)
	var keys: Array = []
	for k in GateObs_KEYS():
		if Input.is_physical_key_pressed(k):
			keys.append(int(k))
	var pads: Array = []
	for b in range(JOY_BUTTON_SDL_MAX):
		if Input.is_joy_button_pressed(0, b as JoyButton):
			pads.append(b)
	var axes := {}
	for a in range(JOY_AXIS_SDL_MAX):
		var v := Input.get_joy_axis(0, a as JoyAxis)
		if absf(v) > 0.0:
			axes[str(a)] = v
	var mice: Array = []
	for m in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
		if Input.is_mouse_button_pressed(m):
			mice.append(int(m))
	# a release the driver already sent can still be queued in this tick (seen 2026-12-02: W read "held" at the bench's
	# rolling boundary right after its `up W`): the driver's LAST sent value per input decides; an input with no record
	# left in the trace keeps what Input reads
	var last := {}
	for e in pt.input_trace:
		last["%s:%d" % [String(e[1]), int(e[2])]] = float(e[3])
	var read := {"keys": keys.duplicate(), "pad": pads.duplicate(), "axes": axes.duplicate(), "mouse": mice.duplicate()}
	keys = keys.filter(func(k): return float(last.get("key:%d" % int(k), 1.0)) != 0.0)
	pads = pads.filter(func(b): return float(last.get("button:%d" % int(b), 1.0)) != 0.0)
	mice = mice.filter(func(m): return float(last.get("mouse:%d" % int(m), 1.0)) != 0.0)
	for a in axes.keys():
		if last.has("axis:%s" % a):
			if float(last["axis:%s" % a]) == 0.0:
				axes.erase(a)
			else:
				axes[a] = float(last["axis:%s" % a])
	s["inputs"] = {"keys": keys, "pad": pads, "axes": axes, "mouse": mice, "read": read}
	for k in keys:
		if not k in CONT_KEYS:
			refuse.append("an interaction key held (%s): never replayed" % OS.get_keycode_string(k))
	for b in pads:
		if not b in CONT_PAD:
			refuse.append("an interaction pad button held (%d): never replayed" % b)
	for m in mice:
		if not m in CONT_MOUSE:
			refuse.append("a mouse button held (%d): never replayed" % m)
	# players
	var pls: Array = []
	for p in pt.boot.players:
		var pl := p as PlayerRig
		var pm = pl.get("paper_map")
		var ui_open := pm != null and (pm as CanvasItem).visible
		var e := {"pos": _f3(pl.global_position), "yaw": pl.yaw, "seat": pl.seat_role if pl.seat != null else "",
			"held": String(pl.held.name) if pl.held != null else "", "in_box": pl.in_box,
			"box": String(pl.box.name) if pl.box != null else "", "crouching": pl.crouching, "peeking": pl.peeking,
			"ladder": pl.ladder != null, "knocked_t": pl.knocked_t, "taken_grace": pl.taken_grace,
			"on_floor": pl.is_on_floor(), "speed": snappedf(pl.velocity.length(), 0.001), "map_open": pl.map_open, "map_ui": ui_open}
		pls.append(e)
		var who := "p%d" % (pl.index + 1)
		if pl.seat == null:
			if not pl.is_on_floor():
				refuse.append("%s not on the floor (jumping / falling)" % who)
			if pl.velocity.length() > 0.5:
				refuse.append("%s moving %.2f m/s on foot" % [who, pl.velocity.length()])
		if pl.knocked_t > 0.0:
			refuse.append("%s knocked down" % who)
		if pl.taken_grace > 0.0:
			refuse.append("%s taken (the white-out)" % who)
		if pl.ladder != null:
			refuse.append("%s on a ladder" % who)
		if pl.map_open or ui_open:
			refuse.append("%s has the map open (map_open %s, the map on screen %s)" % [who, pl.map_open, ui_open])
	s["players"] = pls
	# movers
	var c: Camper = pt.boot.camper
	s["van"] = {"pos": _f3(c.global_position), "speed": snappedf(c.linear_velocity.length(), 0.001), "engine_on": c.engine_on,
		"parking_brake": c.parking_brake, "up_y": snappedf(c.global_transform.basis.y.y, 0.001), "cap_blows": c.cap_blows,
		"temp": var_to_str(c.temp)}
	if c.linear_velocity.length() > 0.3:
		refuse.append("van moving %.2f m/s (> 0.3): start earlier" % c.linear_velocity.length())
	var items: Array = []
	for it in _items_near(60.0):
		var ci := it as Carryable
		var held_now := not ci.holders.is_empty()
		items.append({"name": String(ci.name), "pos": _f3(ci.global_position), "up": _f3(ci.global_transform.basis.y),
			"speed": snappedf(ci.linear_velocity.length(), 0.001), "spin": snappedf(ci.angular_velocity.length(), 0.001),
			"sleeping": ci.sleeping, "held": held_now, "stowed": ci.stowed_in != null})
		if not held_now and ci.stowed_in == null and (ci.linear_velocity.length() > 0.3 or ci.angular_velocity.length() > 1.0):
			refuse.append("item %s moving %.2f m/s / spinning %.2f rad/s" % [ci.name, ci.linear_velocity.length(), ci.angular_velocity.length()])
	s["items"] = items
	# creatures within 150 m: on their plain round only
	for cr in _creatures_near(150.0):
		var k := cr as Creature
		if k.state != Creature.State.WANDER:
			refuse.append("creature %s not on its plain round (%s)" % [k.name, Creature.State.keys()[k.state]])
		if k.scared_t > 0.0:
			refuse.append("creature %s scared" % k.name)
	# Naresh: only the states a step starts from (a job or a ride isn't put back)
	var nz: Naresh = pt.boot.naresh
	if nz != null and is_instance_valid(nz) and not nz.state in [Naresh.State.FOLLOW, Naresh.State.WAIT, Naresh.State.GO, Naresh.State.IDLE]:
		refuse.append("Naresh in %s (a job or a ride isn't put back)" % Naresh.State.keys()[nz.state])
	# test state (from the boundary's own observation, same tick)
	var f: Dictionary = obs0.get("fields", {})
	if String(f.get("tree.@tweens", "0")) != "0":
		refuse.append("tweens running (%s)" % String(f.get("tree.@tweens", "")))
	if String(f.get("test.@helpers_running", "0")) != "0":
		refuse.append("a spawned helper runs (%s)" % String(f.get("test.@helpers_running", "")))
	if String(f.get("test.@open_watches", "[]")) != "[]":
		refuse.append("open watches %s" % String(f.get("test.@open_watches", "")))
	if String(f.get("test.@needs", "[]")) != "[]":
		refuse.append("needs not met %s" % String(f.get("test.@needs", "")))
	# the active puzzle (R2: only the active one takes part)
	var groups := {}
	if _active_cw():
		var cw := _cw()
		var d: Dictionary = DECL["coast_watch"]
		var e := {"vars": lc._snap_vars(cw), "stamps": {}}
		var now := float(GameClock._ms)
		for nm in d["stamps_ms"]:
			var v := float(cw.get(nm))
			e["stamps"][nm] = {"unset": true, "v": v} if v < 0.0 else {"unset": false, "age": now - v}
		var cr = cw.get("creature")
		if cr is Creature and is_instance_valid(cr):
			var k := cr as Creature
			e["creature"] = {"xf": var_to_str(k.global_transform), "vars": lc._snap_vars(k), "pos": _f3(k.global_position),
				"yaw": k.rotation.y, "head_yaw": null if is_nan(k.head_yaw) else k.head_yaw, "state": int(k.state), "suspicion": k.suspicion,
				"target": pt.boot.players.find(k.target) if k.target != null else -1,
				"item_age": now - float(k._item_ms) if k._item_ms > -99999 else null}
		var kp := String(cw.get("kp_phase"))
		if kp in ["lift", "carry", "leave"]:
			refuse.append("coast_watch: the keeper is busy (%s)" % kp)
		if bool(cw.get("van_mode")):
			refuse.append("coast_watch: the keeper is on the van")
		if not (cw.get("pile") as Array).is_empty():
			refuse.append("coast_watch: boxes on the keeper's pile")
		if not pt.get_tree().get_nodes_in_group("tower_map").is_empty():
			refuse.append("coast_watch: the map lies on the keeper's pile (a run-time node)")
		groups["coast_watch"] = e
	var gh := pt.get_tree().get_first_node_in_group("ghat") as Ghat
	if gh != null and gh.problem != null and is_instance_valid(gh.problem):
		var near := INF
		for p in pt.boot.players:
			near = minf(near, (p as Node3D).global_position.distance_to(gh.problem.global_position))
		if near < 150.0 and gh.phase != "" and gh.breath_state in ["wait", "holding", "fogged", "gasped"]:
			refuse.append("ghat: Problem mid-encounter (phase %s, breath %s)" % [gh.phase, gh.breath_state])
	s["groups"] = groups
	# the tower tracker's test state (tw_clean): carried, so a resume judges the same "since it started"
	if pt.get("_tw") is Dictionary and bool((pt.get("_tw") as Dictionary).get("on", false)):
		var tw: Dictionary = pt.get("_tw")
		s["tw"] = {"bad": (tw.get("bad", []) as Array).duplicate(), "sus_max": float(tw.get("sus_max", 0.0)),
			"creaks0": int(tw.get("creaks0", 0)), "p1_box": bool(tw.get("p1_box", false)), "logged": tw.has("logged")}
	s["refuse"] = refuse
	# adoption B2 (R4): the test event logger's state, so a staged run's logger starts where the fresh one stood
	s["ev"] = (lc._ev as Dictionary).duplicate()
	return s


static func GateObs_KEYS() -> Array:
	return [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT, KEY_SPACE, KEY_CTRL, KEY_E, KEY_X, KEY_F, KEY_L, KEY_R, KEY_C, KEY_ESCAPE,
		KEY_H, KEY_Q, KEY_TAB, KEY_M, KEY_G]


# --- the load (after SaveGame.apply + the existing live restore, before any step input) --------------------

## -> "" or the STAGE BAD text. Called with the world just restored by LiveControl (save, ghat, creature positions,
## held items, Naresh). Runs the hold (game time passes: HOLD_TICKS), checks, takes the pictures, releases.
## adoption B5 (GPT finding 7, 2026-12-03): may this point be staged at all? "" = yes, else the refusal. The game does
## not trust the tool (tools/method/stagesel.py has the same rule): a stage record with NO refusal list, a list of the
## wrong type, or a non-empty list is refused. LiveControl asks this BEFORE the walk's setup (no world change, no
## input); load_point asks again (a direct caller). Plant stage_refuse_old = the old trust (`.get("refuse", [])`).
static func eligibility(point: Dictionary) -> String:
	var st = point.get("stage")
	if typeof(st) != TYPE_DICTIONARY:
		return "no stage record (an older point: ineligible)"
	if Plant.on("stage_refuse_old"):
		var old = st.get("refuse", [])
		return "" if typeof(old) != TYPE_ARRAY or (old as Array).is_empty() else "refused: " + "; ".join((old as Array).map(func(x): return str(x)))
	if not st.has("refuse"):
		return "stage record has no refusal list"
	var rf = st["refuse"]
	if typeof(rf) != TYPE_ARRAY:
		return "stage record's refusal list is not a list (%s)" % type_string(typeof(rf))
	if not (rf as Array).is_empty():
		return "refused: " + "; ".join((rf as Array).map(func(x): return str(x)))
	return ""


func load_point(point: Dictionary, idx: int, rdir: String) -> String:
	var elig := eligibility(point)
	if elig != "":
		return "REFUSED before loading: " + elig
	var st: Dictionary = point.get("stage", {})
	var t_load := Time.get_ticks_msec()
	var groups: Dictionary = st.get("groups", {})
	var cw := _cw()
	# 3. the puzzle: spawn FIRST (R2), then its fields and the creature's
	if groups.has("coast_watch") and cw != null:
		var e: Dictionary = groups["coast_watch"]
		if e.has("creature") and cw.get("creature") == null:
			cw.call("spawn")
		elif not e.has("creature") and cw.get("creature") != null:
			return "a keeper is out but the point had none (no declared despawn: spec doubt 8)"
		lc._unsnap_vars(cw, e["vars"])
		if e.has("creature"):
			var k := cw.get("creature") as Creature
			lc._unsnap_vars(k, e["creature"]["vars"])
			k.global_transform = str_to_var(String(e["creature"]["xf"]))
			k.velocity = Vector3.ZERO
			k.reset_physics_interpolation()
		_restamp(st)
	# 4. hands and boxes (held items: LiveControl's loop did the pick-up; a worn box: pick up, then wear, in order)
	var pls: Array = st.get("players", [])
	for i in mini(pls.size(), pt.boot.players.size()):
		var pl: PlayerRig = pt.boot.players[i]
		var e2: Dictionary = pls[i]
		if Plant.on("stage_no_hold") and pl.held != null and String(e2.get("held", "")) != "":
			# planted (test only): the pick-up skipped: drop what LiveControl's loop picked up
			print("[stage] PLANT stage_no_hold: P%d's %s left where the save put it" % [i + 1, pl.held.name])
			lc._say("stage: PLANT stage_no_hold executed (P%d's %s not in hand)" % [i + 1, pl.held.name])
			pl.drop_held()
		if bool(e2.get("in_box", false)) and pl.box == null:
			var bx := pt.boot.world.find_child(String(e2.get("box", "")), true, false) as Carryable
			if bx == null:
				return "p%d's box %s not found" % [i + 1, e2.get("box", "")]
			if pl.held != null:
				pl.drop_held()
			pl.pick_up(bx)
			if Plant.on("stage_no_wear"):
				# planted (test only, adoption B1): the wear skipped: the box stays in P's hands
				print("[stage] PLANT stage_no_wear: P%d's %s picked up, not worn" % [i + 1, bx.name])
				lc._say("stage: PLANT stage_no_wear executed (P%d's %s picked up, not worn)" % [i + 1, bx.name])
			else:
				pl.enter_box()
	# 5. the van: engine and brake set directly (D1; toggle_engine has side effects)
	var c: Camper = pt.boot.camper
	var vd: Dictionary = st.get("van", {})
	c.engine_on = bool(vd.get("engine_on", false))
	c.parking_brake = bool(vd.get("parking_brake", c.parking_brake))
	# the hot cap's blow count (a counter the game save leaves out; the ghat compares it with its own _cap_blows_seen,
	# so a second blow must bring the Problem back): found by the B2 compare (a staged `cap 0` event), 2026-12-03
	if vd.has("cap_blows"):
		if Plant.on("stage_no_capblows"):
			lc._say("stage: PLANT stage_no_capblows executed (the van's cap_blows left at %d, the point had %d)" % [c.cap_blows, int(vd["cap_blows"])])
		else:
			c.cap_blows = int(vd["cap_blows"])
	# 6. the continuous inputs held again, through the driver's own calls
	var ins: Dictionary = st.get("inputs", {})
	for k in ins.get("keys", []):
		pt.key(int(k) as Key, true)
	for b in ins.get("pad", []):
		pt.pad_button(int(b) as JoyButton, true)
	var ax: Dictionary = ins.get("axes", {})
	for a in ax:
		pt.pad_axis(int(a) as JoyAxis, float(ax[a]))
	for m in ins.get("mouse", []):
		pt.mouse_button(int(m) as MouseButton, true)
	# adoption C2 (the first staged load of a CROUCHED point, tower point 6): parse_input_event is buffered until the
	# next frame, so the hold's first snapshot read no keys and tick 0 read CTRL + B: "gameplay events during the hold"
	# for the restore's own presses. Apply them now, before the snapshot (no game time passes)
	Input.flush_buffered_events()
	# 7. clocks and sounds: the declared stamps (above) and rv1's (the problem's item, items, the van's cap, frame
	# stamps, the hearing queue + its serial), reused as is
	lc.rv.apply_clock(point, [])
	# 8. the still hold: physics runs (items settle, capsules crouch), the creatures and the active puzzle held
	var ev0 := _events_now()
	_hold_on()
	var f0 := Engine.get_physics_frames()
	var g0 := PlayTest.gms()
	# R9 (the review's quiet-hold gap): EVERY held tick is compared with the hold's start, so a change that reverses
	# before the release is still seen (the ends-only compare is kept beside it in the log line, for the proof)
	var during: Array = []
	var seen_k := {}
	var blip_c := 0.0
	for _k in HOLD_TICKS:
		if Plant.on("stage_hold_blip") and (_k == 10 or _k == 20):
			# planted (test only): a gameplay value changes at hold tick 10 and changes back at tick 20
			var c0: Camper = pt.boot.camper
			blip_c = 0.1 if _k == 10 else -0.1
			c0.coolant += blip_c
			lc._say("stage: PLANT stage_hold_blip executed (coolant %+.1f at hold tick %d)" % [blip_c, _k])
		await pt.get_tree().physics_frame
		var evk := _events_now()
		for k in ev0:
			if str(ev0[k]) != str(evk.get(k, "<gone>")) and not seen_k.has(k):
				seen_k[k] = true
				during.append("%s %s -> %s (hold tick %d)" % [k, str(ev0[k]), str(evk.get(k, "<gone>")), _k])
	var ev1 := _events_now()
	var ends: Array = []
	for k in ev0:
		if str(ev0[k]) != str(ev1.get(k, "<gone>")):
			ends.append(k)
	lc._say("stage: held still %d physics ticks (%.2f game s); gameplay events during the hold (every tick): %s; ends-only compare: %s" % [
		Engine.get_physics_frames() - f0, (PlayTest.gms() - g0) / 1000.0, "none" if during.is_empty() else ", ".join(during),
		"none" if ends.is_empty() else ", ".join(ends)])
	# 9. the stage check + the pictures, paused (no game time passes for them)
	var tree := pt.get_tree()
	tree.paused = true
	var diffs := check(st)
	_json(rdir + "/%d.stage_check.json" % idx, {"diffs": diffs, "during_hold": during, "point": String(point.get("point_id", ""))})
	await pictures("stage_%d" % idx, rdir)
	if not during.is_empty():
		diffs.append("gameplay events during the hold: " + ", ".join(during))
	# 10. release: the stamps re-aged again (the hold aged them), the held nodes back to their own mode
	if not Plant.on("stage_stale_stamp"):
		_restamp(st)
		lc.rv.apply_clock(point, [])
	else:
		print("[stage] PLANT stage_stale_stamp: the declared stamps NOT re-aged at release")
		lc._say("stage: PLANT stage_stale_stamp executed (stamps not re-aged at release)")
	_hold_off()
	_restore_tw(st)
	# B2 (R4): the test event logger restored before the resumed observation (its first tick after the release)
	if Plant.on("stage_ev_fresh"):
		lc._ev = {}
		lc._say("stage: PLANT stage_ev_fresh executed (the event logger left empty, as before B2)")
	else:
		lc._ev = _ev_restore(st.get("ev", {}))
		lc._say("stage: event logger restored from the point (%d fields)" % (lc._ev as Dictionary).size())
	# B2 check: the logger's state equals the point's, field by field (the plant above leaves it empty -> STAGE BAD)
	var ev_want := _ev_restore(st.get("ev", {}))
	var ev_bad: Array = []
	for k in ev_want:
		if str((lc._ev as Dictionary).get(k, "<missing>")) != str(ev_want[k]):
			ev_bad.append("%s: %s vs %s" % [k, str(ev_want[k]), str((lc._ev as Dictionary).get(k, "<missing>"))])
	if not ev_bad.is_empty():
		diffs.append("event logger state differs from the point (%d): %s" % [ev_bad.size(), ", ".join(ev_bad.slice(0, 4))])
	# B2 finding (2026-12-03): the van is not held (a disabled RigidBody leaves the physics space), so its temperature
	# kept cooling through the hold (0.48 game s x 0.35 C/s): the retry's cool-down ran ~0.5 s ahead (cool104 at
	# 103.8 vs 104.0). Set it back at the release, and check it (plant stage_temp_drift: not set back)
	var vd2: Dictionary = st.get("van", {})
	if vd2.has("temp"):
		var t_pt := float(str_to_var(String(vd2["temp"])))
		var t_now := c.temp
		if Plant.on("stage_temp_drift"):
			lc._say("stage: PLANT stage_temp_drift executed (the van's temperature left at %.4f, the point had %.4f)" % [t_now, t_pt])
		else:
			c.temp = t_pt
			lc._say("stage: the van's temperature set back to the point's (%.4f -> %.4f: it ran on through the hold)" % [t_now, t_pt])
		if absf(c.temp - t_pt) > 0.0001:
			diffs.append("van.temp at the release: %.4f vs %.4f (it ran on through the hold)" % [t_pt, c.temp])
	# R9 control: the restored keeper's leg perturbed AFTER the stage check (the keeper-path compare must see it)
	if Plant.on("stage_kp_perturb") and cw != null and cw.get("creature") is Creature:
		var kq := cw.get("creature") as Creature
		kq.global_position += -kq.global_transform.basis.z * 2.0
		kq.reset_physics_interpolation()
		lc._say("stage: PLANT stage_kp_perturb executed (the keeper moved 2.0 m along its facing at the release)")
	tree.paused = false
	release_ms = PlayTest.gms()
	lc._say("stage: load + hold + check + pictures %d wall ms" % (Time.get_ticks_msec() - t_load))
	if not diffs.is_empty():
		return "STAGE BAD: " + "; ".join(diffs.slice(0, 12))
	lc._say("stage: check PASS (%s)" % String(point.get("point_id", "")))
	return ""


## The logger's saved state back in its own types (JSON brings every number back as a float: a count read "3.0" vs
## "3" would log a phantom change on the first tick).
static func _ev_restore(saved) -> Dictionary:
	var out := {}
	if typeof(saved) != TYPE_DICTIONARY:
		return out
	for k in saved:
		out[k] = saved[k]
	for k in ["restarts", "cap"]:
		if out.has(k):
			out[k] = int(out[k])
	return out


func _restamp(st: Dictionary) -> void:
	var groups: Dictionary = st.get("groups", {})
	var cw := _cw()
	if not groups.has("coast_watch") or cw == null:
		return
	var e: Dictionary = groups["coast_watch"]
	var now := float(GameClock._ms)
	var stamps: Dictionary = e.get("stamps", {})
	for nm in stamps:
		var s: Dictionary = stamps[nm]
		cw.set(nm, float(s["v"]) if bool(s["unset"]) else now - float(s["age"]))
	var k = cw.get("creature")
	if k is Creature and e.has("creature") and e["creature"].get("item_age") != null:
		(k as Creature)._item_ms = int(round(now - float(e["creature"]["item_age"])))


func _hold_nodes() -> Array:
	var out: Array = []
	var cw := _cw()
	if cw != null and _active_cw():
		out.append(cw)
	var gh := pt.get_tree().get_first_node_in_group("ghat")
	if gh != null:
		out.append(gh)
	for cr in _creatures_near(150.0):
		out.append(cr)
	return out


func _hold_on() -> void:
	_held_modes.clear()
	for n in _hold_nodes():
		_held_modes[n] = (n as Node).process_mode
		(n as Node).process_mode = Node.PROCESS_MODE_DISABLED


func _hold_off() -> void:
	for n in _held_modes:
		if is_instance_valid(n):
			(n as Node).process_mode = _held_modes[n]
	_held_modes.clear()


func _restore_tw(st: Dictionary) -> void:
	if not st.has("tw"):
		return
	var tw: Dictionary = st["tw"]
	var d := {"on": true, "bad": (tw.get("bad", []) as Array).duplicate(), "sus_max": float(tw.get("sus_max", 0.0)),
		"creaks0": int(tw.get("creaks0", 0)), "p1_box": bool(tw.get("p1_box", false))}
	if bool(tw.get("logged", false)):
		d["logged"] = true
	pt.set("_tw", d)
	pt.call("_tw_track")             # the tracker's loop (not awaited): observing from the release on
	lc._say("stage: the tower tracker carried from the point (bad %s, sus_max %.2f) and started before the first action" % [str(d["bad"]), float(d["sus_max"])])


## Gameplay counters that must not move during the hold.
func _events_now() -> Dictionary:
	var d := {}
	var cw := _cw()
	if cw != null:
		d["cw.sounds"] = (cw.get("sounds") as Array).size()
		d["cw.box_events"] = (cw.get("box_events") as Array).size()
		d["cw.creaks"] = int(cw.get("creaks"))
		d["cw.gull_flushes"] = int(cw.get("gull_flushes"))
		d["cw.gull_state"] = String(cw.get("gull_state"))
		var k = cw.get("creature")
		if k is Creature:
			d["keeper.state"] = int((k as Creature).state)
			d["keeper.suspicion"] = snappedf((k as Creature).suspicion, 0.001)
			# R9: the keeper's movement (held: it must not move a centimetre)
			d["keeper.pos"] = str(_f3((k as Node3D).global_position).map(func(x): return snappedf(float(x), 0.01)))
	for p in pt.boot.players:
		var pl := p as PlayerRig
		d["p%d.taken" % (pl.index + 1)] = pl.taken_grace > 0.0
		d["p%d.held" % (pl.index + 1)] = String(pl.held.name) if pl.held != null else ""
		d["p%d.in_box" % (pl.index + 1)] = pl.in_box
		# R9: what a held item carries (the ghat's pot: its water) must not change while held
		if pl.held != null and pl.held.get("litres") != null:
			d["p%d.held_litres" % (pl.index + 1)] = snappedf(float(pl.held.get("litres")), 0.0001)
	# R9: the van's coolant, and the inputs the driver holds (a gameplay input must not start or stop in the hold)
	d["van.coolant"] = snappedf(pt.boot.camper.coolant, 0.0001)
	var keys: Array = []
	for kk in GateObs_KEYS():
		if Input.is_physical_key_pressed(kk):
			keys.append(int(kk))
	var pads: Array = []
	for b in range(JOY_BUTTON_SDL_MAX):
		if Input.is_joy_button_pressed(0, b as JoyButton):
			pads.append(b)
	d["inputs"] = "%s|%s" % [str(keys), str(pads)]
	d["messages"] = lc._messages.size()
	return d


# --- the stage check (spec 1.5, tolerant) ----------------------------------------------------------------

func check(st: Dictionary) -> Array:
	var diffs: Array = []
	var pls: Array = st.get("players", [])
	for i in mini(pls.size(), pt.boot.players.size()):
		var pl: PlayerRig = pt.boot.players[i]
		var e: Dictionary = pls[i]
		var who := "p%d" % (i + 1)
		var pp: Array = e["pos"]
		var d := Vector3(float(pp[0]), float(pp[1]), float(pp[2])).distance_to(pl.global_position)
		if d > 0.15:
			diffs.append("%s.pos %.2f m off" % [who, d])
		var dy := absf(rad_to_deg(wrapf(pl.yaw - float(e["yaw"]), -PI, PI)))
		if dy > 3.0:
			diffs.append("%s.yaw %.1f deg off" % [who, dy])
		var now := {"seat": pl.seat_role if pl.seat != null else "", "held": String(pl.held.name) if pl.held != null else "",
			"in_box": pl.in_box, "box": String(pl.box.name) if pl.box != null else "", "crouching": pl.crouching,
			"map_open": pl.map_open}
		for k in now:
			if str(now[k]) != str(e.get(k, "")):
				diffs.append("%s.%s: %s vs %s" % [who, k, str(e.get(k, "")), str(now[k])])
	var c: Camper = pt.boot.camper
	var vd: Dictionary = st.get("van", {})
	var vp: Array = vd.get("pos", [0, 0, 0])
	var dv := Vector3(float(vp[0]), float(vp[1]), float(vp[2])).distance_to(c.global_position)
	if dv > 0.15:
		diffs.append("van.pos %.2f m off" % dv)
	if bool(vd.get("engine_on", false)) != c.engine_on:
		diffs.append("van.engine_on: %s vs %s" % [vd.get("engine_on"), c.engine_on])
	if bool(vd.get("parking_brake", false)) != c.parking_brake:
		diffs.append("van.parking_brake: %s vs %s" % [vd.get("parking_brake"), c.parking_brake])
	if vd.has("cap_blows") and int(vd["cap_blows"]) != c.cap_blows:
		diffs.append("van.cap_blows: %s vs %s" % [vd["cap_blows"], c.cap_blows])
	for it in st.get("items", []):
		if bool(it.get("held", false)) or bool(it.get("stowed", false)):
			continue
		var n := pt.boot.world.find_child(String(it["name"]), true, false) as Node3D
		if n == null:
			diffs.append("item %s missing" % it["name"])
			continue
		if not (n as Carryable).holders.is_empty():
			continue                 # worn now (the box on a player): the player's check covers it
		var ip: Array = it["pos"]
		var di := Vector3(float(ip[0]), float(ip[1]), float(ip[2])).distance_to(n.global_position)
		if di > 0.15:
			diffs.append("item %s %.2f m off" % [it["name"], di])
		var up: Array = it["up"]
		var ang := rad_to_deg(Vector3(float(up[0]), float(up[1]), float(up[2])).angle_to(n.global_transform.basis.y))
		if ang > 10.0:
			diffs.append("item %s tipped %.0f deg" % [it["name"], ang])
	var groups: Dictionary = st.get("groups", {})
	var cw := _cw()
	if groups.has("coast_watch") and cw != null:
		var e: Dictionary = groups["coast_watch"]
		var d: Dictionary = DECL["coast_watch"]
		var saved := {}
		for nm in d["discrete"] + d["float"]:
			if e["vars"].has(nm):
				saved[nm] = bytes_to_var(Marshalls.base64_to_raw(String(e["vars"][nm]).substr(4)))
		for nm in d["discrete"]:
			if saved.has(nm) and str(saved[nm]) != str(cw.get(nm)):
				diffs.append("cw.%s: %s vs %s" % [nm, str(saved[nm]), str(cw.get(nm))])
		for nm in d["float"]:
			if saved.has(nm) and absf(float(saved[nm]) - float(cw.get(nm))) > 0.05:
				diffs.append("cw.%s: %.3f vs %.3f" % [nm, float(saved[nm]), float(cw.get(nm))])
		var k = cw.get("creature")
		if e.has("creature"):
			if not (k is Creature):
				diffs.append("keeper missing")
			else:
				var kc: Dictionary = e["creature"]
				var kk := k as Creature
				var kp: Array = kc["pos"]
				var dk := Vector3(float(kp[0]), float(kp[1]), float(kp[2])).distance_to(kk.global_position)
				if dk > 0.15:
					diffs.append("keeper.pos %.2f m off" % dk)
				var dyk := absf(rad_to_deg(wrapf(kk.rotation.y - float(kc["yaw"]), -PI, PI)))
				if dyk > 5.0:
					diffs.append("keeper.yaw %.1f deg off" % dyk)
				var hy := float(kc["head_yaw"]) if kc["head_yaw"] != null else NAN
				if not (is_nan(hy) and is_nan(kk.head_yaw)) and (is_nan(hy) != is_nan(kk.head_yaw) or absf(rad_to_deg(wrapf(kk.head_yaw - hy, -PI, PI))) > 5.0):
					diffs.append("keeper.head_yaw %s vs %s" % [str(hy), str(kk.head_yaw)])
				if int(kc["state"]) != int(kk.state):
					diffs.append("keeper.state %d vs %d" % [int(kc["state"]), int(kk.state)])
				if absf(float(kc["suspicion"]) - kk.suspicion) > 0.01:
					diffs.append("keeper.suspicion %.3f vs %.3f" % [float(kc["suspicion"]), kk.suspicion])
				var tgt: int = pt.boot.players.find(kk.target) if kk.target != null else -1
				if int(kc["target"]) != tgt:
					diffs.append("keeper.target %d vs %d" % [int(kc["target"]), tgt])
				if Creature.funnels.count(cw.get("_funnel")) != 1:
					diffs.append("the keeper's funnel registered %d times" % Creature.funnels.count(cw.get("_funnel")))
	return diffs


# --- pictures (3.3): both players' views (the split screen) and one high side view, paused -------------------

func pictures(tag: String, rdir: String) -> Array:
	var out: Array = []
	await pt.shot(tag + "_views")
	var src := ProjectSettings.globalize_path(pt.shots_dir + "/test_%s_views.png" % tag)
	var dst := rdir + "/%s_views.png" % tag
	DirAccess.copy_absolute(src, dst)
	out.append(dst)
	# R9: the UI overlay texts on screen at this picture (a fresh / staged pair's overlay differences are logged)
	_json(rdir + "/%s_ui.json" % tag, {"texts": ui_texts()})
	var pts: Array = []
	for p in pt.boot.players:
		pts.append((p as Node3D).global_position)
	var cw := _cw()
	var k = cw.get("creature") if cw != null else null
	if k is Creature:
		pts.append((k as Node3D).global_position)
	elif pt.boot.players[0].seat != null:
		pts.append(pt.boot.camper.global_position)
	var mid := Vector3.ZERO
	for p3 in pts:
		mid += p3
	mid /= float(pts.size())
	var span := 0.0
	for p3 in pts:
		span = maxf(span, (p3 as Vector3).distance_to(mid))
	var path := rdir + "/%s_side.png" % tag
	var got := await _high_view(mid, maxf(span, 4.0), path)
	out.append(got)
	lc._say("stage pictures: %s" % ", ".join(out))
	return out


## Every visible 2D text on screen (labels: prompts, messages, HUD lines), as "<parent>/<node>: text", sorted.
func ui_texts() -> Array:
	var out: Array = []
	var stack: Array = [pt.get_tree().root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for ch in n.get_children():
			stack.append(ch)
		if (n is Label or n is RichTextLabel) and (n as CanvasItem).is_visible_in_tree():
			var t := String(n.get("text")).strip_edges()
			if t != "":
				out.append("%s/%s: %s" % [n.get_parent().name, n.name, t.replace("\n", " | ")])
	out.sort()
	return out


func _high_view(mid: Vector3, span: float, path: String) -> String:
	var world: World3D = pt.boot.viewports[0].find_world_3d()
	var sv := SubViewport.new()
	sv.size = Vector2i(1280, 720)
	sv.world_3d = world
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cam := Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.fov = 60.0
	sv.add_child(cam)
	pt.add_child(sv)
	# off to the side and up: ~1.6x the group's radius out, 0.9x up, looking at its middle
	var c: Camper = pt.boot.camper
	var away := Vector3(mid.x - c.global_position.x, 0, mid.z - c.global_position.z)
	if away.length() < 1.0:
		away = Vector3(1, 0, 0)
	var side := Vector3(-away.z, 0, away.x).normalized()
	var at := mid + side * (span * 1.8 + 6.0) + Vector3.UP * (span * 0.9 + 5.0)
	cam.global_transform = Transform3D(Basis.looking_at(mid + Vector3.UP * 0.5 - at, Vector3.UP), at)
	cam.current = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image()
	sv.queue_free()
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if img == null or img.save_png(path) != OK:
		return "no picture: " + path
	return path


# --- the step-local observer (both arms, R4) ---------------------------------------------------------------

func step_begin(i: int, rdir: String) -> void:
	_wrap_director()
	var cw := _cw()
	_obs = {"i": i, "g0": PlayTest.gms(), "sus_max": 0.0, "seen_first_s": -1.0, "states": [], "takes": [],
		"dir_calls": 0, "dir_stale": 0, "held": [[], []], "in_box": [[], []], "map_open": [[], []], "engine": [], "tells": []}
	if cw != null:
		_obs["creaks0"] = int(cw.get("creaks"))
		_obs["gulls0"] = int(cw.get("gull_flushes"))
		_obs["box0"] = (cw.get("box_events") as Array).size()
		_obs["sounds0"] = (cw.get("sounds") as Array).size()
	_obs["coolant0"] = pt.boot.camper.coolant
	# R9: the step's dispatch (its first `do` begins now) apart from its first PHYSICAL input (the driver's first
	# send into Input, from the input trace); the keeper's path at matched game ages
	_obs["dispatch_unix"] = Time.get_unix_time_from_system()
	_obs["trace0"] = pt.input_trace.size()
	_obs["kp_path"] = []
	_obs["kp_next"] = 0.0
	_obs["dir0"] = int(_dir_rec["calls"])
	_obs["stale0"] = int(_dir_rec["stale"])
	var tw = pt.get("_tw")
	_obs["tw_at_entry"] = {"on": bool((tw as Dictionary).get("on", false)), "bad": ((tw as Dictionary).get("bad", []) as Array).duplicate()} if tw is Dictionary else {}
	_observe(i, rdir)


func _observe(i: int, rdir: String) -> void:
	var rec := _obs
	while lc._cur_i == i and lc._fail == "" and lc._walk_running:
		await pt.get_tree().physics_frame
		if not is_same(rec, _obs):
			break
		_sample(rec)
	_sample(rec)
	_finish(rec, rdir)


func _sample(rec: Dictionary) -> void:
	var t := (PlayTest.gms() - int(rec["g0"])) / 1000.0
	var cw := _cw()
	var k = cw.get("creature") if cw != null else null
	if k is Creature and is_instance_valid(k):
		var kk := k as Creature
		rec["sus_max"] = maxf(float(rec["sus_max"]), kk.suspicion)
		if kk.suspicion >= 0.3 and float(rec["seen_first_s"]) < 0.0:
			rec["seen_first_s"] = snappedf(t, 0.01)
		var sn := String(Creature.State.keys()[kk.state])
		var sts: Array = rec["states"]
		if sts.is_empty() or String(sts[-1][1]) != sn:
			sts.append([snappedf(t, 0.01), sn])
		# R9: the keeper's path, one sample at the first tick at / after each 0.25 game s of the step
		if t >= float(rec["kp_next"]):
			var kpos := kk.global_position
			(rec["kp_path"] as Array).append([snappedf(t, 0.001), snappedf(kpos.x, 0.01), snappedf(kpos.z, 0.01),
				String(cw.get("kp_phase")), int(cw.get("kp_target"))])
			rec["kp_next"] = float(rec["kp_next"]) + 0.25
	if not rec.has("first_input") and pt.input_trace.size() > int(rec["trace0"]):
		var e0: Array = pt.input_trace[int(rec["trace0"])]
		rec["first_input"] = {"game_s": snappedf((int(e0[0]) - int(rec["g0"])) / 1000.0, 0.001), "seen_unix": Time.get_unix_time_from_system(),
			"what": "%s:%s=%s" % [str(e0[1]), str(e0[2]), str(e0[3])]}
	for p in pt.boot.players:
		var pl := p as PlayerRig
		var j := pl.index
		if pl.taken_grace > 0.0 and not ("P%d" % (j + 1)) in rec["takes"]:
			rec["takes"].append("P%d" % (j + 1))
		for pair in [["held", String(pl.held.name) if pl.held != null else ""], ["in_box", pl.in_box], ["map_open", pl.map_open]]:
			var arr: Array = rec[pair[0]][j]
			if arr.is_empty() or str(arr[-1][1]) != str(pair[1]):
				arr.append([snappedf(t, 0.01), pair[1]])
	var eng: Array = rec["engine"]
	if eng.is_empty() or bool(eng[-1][1]) != pt.boot.camper.engine_on:
		eng.append([snappedf(t, 0.01), pt.boot.camper.engine_on])


func _finish(rec: Dictionary, rdir: String) -> void:
	var cw := _cw()
	var out := rec.duplicate(true)
	if cw != null and rec.has("creaks0"):
		out["creaks"] = int(cw.get("creaks")) - int(rec["creaks0"])
		out["gull_flushes"] = int(cw.get("gull_flushes")) - int(rec["gulls0"])
		out["box_events"] = (cw.get("box_events") as Array).slice(int(rec["box0"]))
		out["sounds"] = (cw.get("sounds") as Array).slice(int(rec["sounds0"]))
	out["coolant1"] = pt.boot.camper.coolant
	out["dir_calls"] = int(_dir_rec["calls"]) - int(rec["dir0"])
	out["dir_stale"] = int(_dir_rec["stale"]) - int(rec["stale0"])
	out["first_dir"] = _dir_rec["first"].duplicate()
	out["end_game_s"] = snappedf((PlayTest.gms() - int(rec["g0"])) / 1000.0, 0.01)
	out["fail"] = lc._fail
	# B2 (F4): the observer's receipt: done, with the number of event lines the logger wrote in this step (a lost log
	# and a step with no events are told apart by the compare tool)
	out["events_n"] = int((lc._ev_n as Dictionary).get(str(int(rec["i"])), 0))
	out["observer_done"] = true
	out.erase("kp_next")
	var tw = pt.get("_tw")
	out["tw_at_end"] = {"on": bool((tw as Dictionary).get("on", false)), "bad": ((tw as Dictionary).get("bad", []) as Array).duplicate(),
		"sus_max": float((tw as Dictionary).get("sus_max", 0.0))} if tw is Dictionary else {}
	_json(rdir + "/%d.stepobs.json" % int(rec["i"]), out)


## A witnessed director call (R2): the keeper's director wrapped (test only, calls the game's own one): each call
## counted, and whether its round stamp was stale (> 250 game ms: the game then prints "back to its round").
func _wrap_director() -> void:
	var cw := _cw()
	if cw == null:
		return
	var k = cw.get("creature")
	if not (k is Creature) or not is_instance_valid(k) or k == _wrapped:
		return
	var kk := k as Creature
	var orig: Callable = kk.director
	if not orig.is_valid():
		return
	_wrapped = kk
	var rec := _dir_rec
	var me := self
	kk.director = func() -> Dictionary:
		var c2 := me._cw()
		var stale := false
		var ph := ""
		if c2 != null:
			ph = String(c2.get("kp_phase"))
			stale = float(GameClock._ms) - float(c2.get("_kp_last_ms")) > 250.0 and not ph in ["lift", "carry", "leave"] and not bool(c2.get("van_mode"))
		rec["calls"] = int(rec["calls"]) + 1
		if stale:
			rec["stale"] = int(rec["stale"]) + 1
		if (rec["first"] as Dictionary).is_empty() and me.release_ms >= 0:
			rec["first"] = {"game_ms_after_release": PlayTest.gms() - me.release_ms, "stale": stale, "phase": ph}
		var r: Dictionary = orig.call()
		if stale and me.release_ms >= 0 and PlayTest.gms() - me.release_ms < 1000:
			me.lc._say("stage: TELL: the keeper's director ran stale %d game ms after the release ([cw] keeper back to its round)" % (PlayTest.gms() - me.release_ms))
			me.lc._failed("STAGE BAD after release: the keeper went back to its round (stale stamp) %d game ms after the release" % (PlayTest.gms() - me.release_ms), "stage", "tell")
		return r


func _json(path: String, d: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(d, " ", false))
	f.close()
