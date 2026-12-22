class_name Naresh
extends CharacterBody3D

## Naresh (design/NARESH.md): enthusiastic, confident, well-meaning,
## unreliable; the third pair of hands on the way home. The players give him
## jobs from a small wheel (PlayerRig, the command key V / D-pad Up): follow,
## wait, go and wait there, carry it, store it, refuel, hold it, work it, get
## in the back, get out. He walks like a player (gravity, slopes, crates in
## the way), finds his way round things on a small grid, and says what he's
## doing (text only). About every 3-6 minutes he does something by himself,
## good or bad, always announced 3 s before. Left alone (nobody within 12 m)
## the creatures can take him; he is left somewhere high and far away, and
## shouts until someone comes for him.
##
## States: IDLE (stands), FOLLOW (a player), GO (to a spot, then WAIT), WAIT,
## JOB (carry / store / refuel / hold / work / get_in), SEATED (the van's
## bench), ACT (a random act), TAKEN (waiting to be fetched), KNOCKED.

signal said(text: String)

enum State { IDLE, FOLLOW, GO, WAIT, JOB, SEATED, ACT, TAKEN, KNOCKED }

const WALK := 3.9
const JOG := 6.2
const FOLLOW_NEAR := 2.8          ## m; he stops this close behind whoever he follows
const FOLLOW_JOG := 9.0           ## m; further than this he jogs to catch up
const LEFT_BEHIND := 45.0         ## m; the one he follows drove off: he waits there
const ALONE := 12.0               ## m; nobody this close and the creatures can take him
const REACH := 1.3                ## m from where he stands to use something
const COMMAND_RANGE := 60.0       ## m; how far away he can be given a job
const SNAG_RETRIES := 3           ## times he picks up a thing that snagged out of his hands
var _snags := 0
const ZOOMED_RANGE := 2.5         ## times that, looking through the binoculars (150 m)
const HEAR := 40.0                ## m; players this close hear what he says
const ACT_GAP := Vector2(180.0, 360.0)   ## s between random acts (the user's 3-6 min)
const TELEGRAPH := 3.0            ## s from "Ooh, what's that?" to the act
const RETRY_ACT := 20.0           ## s before trying again when no act fits right now
const STAND_HEIGHT := 1.78
const GRAVITY := 22.0
const JUMP := 4.7
const CELL := 1.0                 ## m; the pathfinding grid
const PATH_RADIUS := 45.0         ## m; how far the grid search reaches
const FETCH := 9.0                ## m; a player this close to where he was left fetches him
const SHOUT_EVERY := 25.0         ## s between shouts while he waits to be fetched
const SUIT := Color(0.30, 0.62, 0.34)

var index := -1                   ## not a player (Carryable reads holders' .index)
var state: int = State.IDLE
var leader: PlayerRig = null      ## the player he follows (kept through jobs and rides)
var job := ""                     ## carry, store, refuel, hold, work, get_in
var job_target: Node = null
var _has_target := false          ## a freed target reads as null: remember there was one
var job_for: PlayerRig = null     ## who asked
var job_step := 0
var salt_riding := false
var _salt_order := "salt_auto"
var _salt_pause := -1.0
var go_point := Vector3.ZERO
var held: Carryable = null
var yaw := 0.0
var van: Camper = null            ## the van he sits in (SEATED)
var pouring := false
var refuel_mistake := false       ## the scripted mistake: the next refuel uses the empty can
var act_gap := ACT_GAP
var act_t := 0.0                  ## s until the next random act
var acts_on := true
var act := ""                     ## the act running now (ACT state), or telegraphed
var act_good := true
var _tele_t := 0.0                ## > 0: an act has been announced and starts at 0
var _act_data := {}
var _last_good := false
var taken_near := ""              ## where he was left, while TAKEN
var knocked_t := 0.0
var sitting := false              ## cross-legged in the fifth rose, waiting (E4)
var bench: Node3D                 ## free to leave at once, still following the same person
var commands_given := 0           ## every command counts (the boat: told again, E6)
## Completed rows stay visible but can't be edited. Keep an open list usable
## when the van clears the truck before both players have finished here.
var training_orders := false
var harbour: Node3D
var planning_enabled: bool:
	get:
		if training_orders:
			return true
		if harbour == null:
			return false
		if plan_editor >= 0:
			return true
		for p in get_parent().get_parent().players:
			if p.global_position.distance_squared_to(harbour.global_position) < 120.0 * 120.0:
				return true
		return false
var plan_editor := -1
var plan_request := -1
var plan_steps: Array = []
var plan_template: Array = []
var plan_index := 0
var plan_cursor := 0
var plan_running := false
var plan_paused := false
var plan_blocked := ""
var plan_active := false  # command already issued, even across a pause
var plan_menu := -1
var plan_replace := false
const PLAN_LIMIT := 12
const PLAN_OPTIONS := ["Wait for signal", "Let go", "Previous row", "Next row", "Replace", "Remove", "Move earlier", "Move later", "Save list", "Recall list"]
var go_pending: bool:
	get:
		return plan_editor >= 0 and not plan_running and plan_index < plan_steps.size() and plan_steps[plan_index].id == "go"
var pending_point: Vector3:
	get:
		return plan_steps[plan_index].point if go_pending else Vector3.ZERO
var last_whistle_react_ms := -1   ## #9 S2: last time he waved back at a whistle
var last_pose_ms := -1            ## #9 S3: last time he struck a camera pose
var pose_t := 0.0                 ## s remaining in camera pose ("Get both of us!")
var _pose_target := Vector3.ZERO
var sip_t := 0.0                  ## s remaining in tea-tasting sip pose (#10)
var sip_cup: Node3D = null        ## visible ceramic cup held while sipping (#10)
var _sip_liq_mat: StandardMaterial3D = null
var _go_quiet := false            ## quiet State.GO (no "Here?" spam)
var _go_jog := false              ## jog speed during quiet State.GO
var _hold_quiet := false          ## quiet hold arrival (no "Got it!" spam)
var _wave_t := 0.0                ## s remaining in whistle wave-back
var _wave_target := Vector3.ZERO
var watching_bird := false
var bird_walk := 0.0
var bird_after_work := false
var rail_cooldown := -1.0  # negative when no return to the rail is pending
const BIRD_RAIL := Vector3(12, 0, 17)
var _whistle_line_idx := 0
var _social_active := false
const WHISTLE_LINES := ["Over here!", "Right here!", "I hear you!"]
## What he said and did, for tests: [{"t": msec, "text": ...}], [{"id", "good", "tele", "start"}]
var lines: Array = []
var acts_log: Array = []

var _mesh_root: Node3D
var _pose_stand := {}
var _bubble: Label3D
var _bubble_t := 0.0
var _plan_vel := Vector2.ZERO
var _path := PackedVector3Array()
var _path_i := 0
var _path_goal := Vector3(INF, INF, INF)
var _path_partial := false      ## the path only goes part of the way: plan again at its end
var _cells := {}
var _stuck_t := 0.0
var _stuck_mark := Vector3.ZERO
var _jumped := false
var _shout_t := 0.0
var _pour_to: Vector3 = Vector3.ZERO
var _was_following := false
var _knock_van: PhysicsBody3D = null
var _step_phase := 0.0


func _ready() -> void:
	add_to_group("naresh")
	var session := get_node_or_null("../..")
	if session != null and NetCoop.wanted() == "":
		training_orders = session.get("gym") in ["naresh", "crane", "workshop"]
		if session.get("gym") == "":
			harbour = get_parent().get_node_or_null("FishingHarbour")
	collision_layer = 2
	collision_mask = 1 | 8 | Carryable.LAYER | 64
	floor_max_angle = deg_to_rad(52)
	floor_snap_length = 0.5
	set_meta("tag_name", "Naresh")
	_build()
	act_t = randf_range(act_gap.x, act_gap.y)
	yaw = rotation.y


func _build() -> void:
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = STAND_HEIGHT
	var cs := CollisionShape3D.new()
	cs.name = "Collider"
	cs.shape = cap
	cs.position = Vector3(0, STAND_HEIGHT * 0.5, 0)
	add_child(cs)
	_mesh_root = make_figure()
	add_child(_mesh_root)
	for m in _mesh_root.get_children():
		_pose_stand[m.name] = (m as Node3D).transform
	# Small visible ceramic teacup attached to Naresh's right hand (shown only during sip_t > 0)
	var arm_r := _mesh_root.get_node_or_null("ArmR") as Node3D
	if arm_r != null:
		sip_cup = Node3D.new()
		sip_cup.name = "SipCup"
		sip_cup.position = Vector3(-0.04, -0.40, 0.0)
		sip_cup.rotation_degrees = Vector3(-95.0, 0.0, 0.0)
		var cup_mat := ToonMat.make(Color(0.95, 0.91, 0.82), 0.008)
		sip_cup.add_child(Build.cyl(0.052, 0.095, cup_mat, Vector3.ZERO, Vector3.ZERO, 10, "CupBody"))
		sip_cup.add_child(Build.box(Vector3(0.032, 0.05, 0.016), cup_mat, Vector3(0.058, 0.0, 0.0), Vector3.ZERO, "CupHandle"))
		_sip_liq_mat = StandardMaterial3D.new()
		_sip_liq_mat.albedo_color = Color(0.66, 0.42, 0.22)
		_sip_liq_mat.roughness = 0.25
		sip_cup.add_child(Build.cyl(0.045, 0.014, _sip_liq_mat, Vector3(0.0, 0.042, 0.0), Vector3.ZERO, 10, "CupLiquid"))
		sip_cup.visible = false
		arm_r.add_child(sip_cup)
	_bubble = Build.label3d("", Vector3(0, 2.25, 0), Vector3.ZERO, 0.16, Color(1, 1, 0.92))
	_bubble.name = "Speech"
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.fixed_size = true          # the same size on screen near or far (~17 px letters)
	_bubble.font_size = 48
	_bubble.outline_size = 10
	_bubble.pixel_size = 0.0006
	_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble.width = 620.0
	_bubble.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM   # grows upwards, clear of his head
	_bubble.offset = Vector2(0, 40)
	# close by the subtitle says it; the bubble shows who, from further off
	_bubble.visibility_range_begin = 7.0
	_bubble.visible = false
	add_child(_bubble)


## His body on its own (no physics, no mind): the same block-out as the
## players, taller, in green, with a red cap. Also stands in his photo (E3).
static func make_figure() -> Node3D:
	var root := Node3D.new()
	root.name = "Avatar"
	var suit := ToonMat.make(SUIT, 0.018)
	var skin := ToonMat.make(Color(0.78, 0.58, 0.42), 0.018)
	var legs := ToonMat.make(Color(0.30, 0.26, 0.22), 0.018)
	root.add_child(Build.cyl(0.28, 1.08, suit, Vector3(0, 0.64, 0), Vector3.ZERO, 10, "Torso"))
	var head := Build.sphere(0.22, skin, Vector3(0, 1.41, 0), Vector3.ONE, "Head")
	var dark := ToonMat.flat(Color(0.10, 0.08, 0.08))
	head.add_child(Build.sphere(0.026, dark, Vector3(-0.075, 0.03, -0.195), Vector3.ONE, "EyeL"))
	head.add_child(Build.sphere(0.026, dark, Vector3(0.075, 0.03, -0.195), Vector3.ONE, "EyeR"))
	head.add_child(Build.box(Vector3(0.09, 0.018, 0.018), dark, Vector3(0, -0.055, -0.205), Vector3.ZERO, "Smile"))
	root.add_child(head)
	var cap_mat := ToonMat.make(Color(0.85, 0.25, 0.22), 0.018)
	var cap := Build.cyl(0.24, 0.10, cap_mat, Vector3(0, 1.58, 0), Vector3.ZERO, 12, "Cap")
	cap.add_child(Build.box(Vector3(0.26, 0.032, 0.18), cap_mat, Vector3(0, -0.03, -0.19), Vector3(6, 0, 0), "CapBrim"))
	root.add_child(cap)
	root.add_child(Build.box(Vector3(0.16, 0.72, 0.16), suit, Vector3(-0.34, 0.78, 0), Vector3.ZERO, "ArmL"))
	root.add_child(Build.box(Vector3(0.16, 0.72, 0.16), suit, Vector3(0.34, 0.78, 0), Vector3.ZERO, "ArmR"))
	root.add_child(Build.box(Vector3(0.18, 0.64, 0.18), legs, Vector3(-0.13, 0.16, 0), Vector3.ZERO, "LegL"))
	root.add_child(Build.box(Vector3(0.18, 0.64, 0.18), legs, Vector3(0.13, 0.16, 0), Vector3.ZERO, "LegR"))
	return root


# --- talking -----------------------------------------------------------------------

## A line over his head, and on the screen of every player who can hear it
## (close by, or in the van with him). `shout` reaches everyone.
func say(text: String, shout := false, secs := 4.5) -> void:
	lines.append({"t": Time.get_ticks_msec(), "text": text})
	said.emit(text)
	_bubble.text = text
	_bubble.visible = true
	_bubble_t = maxf(4.0, secs)
	for n in get_tree().get_nodes_in_group("player"):
		var p := n as PlayerRig
		var near := p.global_position.distance_to(global_position) < HEAR
		var together: bool = van != null and p.vehicle == van
		if shout or near or together:
			p.hear("Naresh", text, secs)


## True if he said something containing `part` since `since_ms`.
func said_since(part: String, since_ms: int) -> bool:
	for l in lines:
		if int(l["t"]) >= since_ms and String(l["text"]).contains(part):
			return true
	return false


const OK_LINES := ["On it!", "OK!", "Sure thing.", "Leave it to me.", "Easy."]

func _ok(extra := "") -> void:
	var t: String = OK_LINES[randi() % OK_LINES.size()]
	if randf() < 0.2:
		t = "My friend says that's a bad idea, but OK."
	say(t + ("  " + extra if extra != "" else ""))


# --- being told what to do -------------------------------------------------------

## The jobs that make sense for what `p` is looking at: [{"id", "label"}].
## `col` is what their view ray hit (or this node), `point` where.
func jobs_for(p: PlayerRig, col: Object, _point: Vector3) -> Array:
	if state == State.TAKEN:
		return []
	var out: Array = []
	if col == self and job == "salt":
		return _salt_orders()
	var mast := get_tree().get_first_node_in_group("call_home")
	if mast != null and job_target == mast.radio and (col == self or col == mast.radio) and not mast.cues(self).is_empty():
		return mast.cues(self)
	if col == self:
		if job == "bell" and job_step == 1:
			out.append_array(_bell_cues())
		if job == "bridge" and job_step > 0:
			out.append(_bridge_cue())
		if state == State.SEATED:
			out.append({"id": "get_out", "label": "Get out"})
			out.append({"id": "follow", "label": "Get out and follow me"})
			return out
		if job == "hold" and state == State.JOB:
			out.append({"id": "let_go", "label": "Let go"})
		if state != State.FOLLOW or leader != p:
			out.append({"id": "follow", "label": "Follow me"})
		out.append({"id": "wait", "label": "Wait here"})
		return out
	var n := col as Node
	var item: Carryable = null
	var work: Workable = null
	var camper: Camper = null
	var filler := false
	while n != null:
		if n.is_in_group("tunnel_signals"):
			if job == "bell" and job_target == n and job_step == 1:
				return _bell_cues()
			return [{"id": "bell_wait", "label": "Wait by the bells"}]
		if n.is_in_group("estuary_catch") and not Plant.on("estuary_order"):
			return []
		if n is Workable and n.is_in_group("estuary_chain"):
			if n.is_done:
				return []
			if job == "bridge" and job_target == n and job_step > 0:
				return [_bridge_cue()]
			return [{"id": "bridge_wait", "label": "Wait by the chain"}]
		if n.is_in_group("salt_cart"):
			if job == "salt" and job_target == n:
				return _salt_orders()
			if n.get("rider") == null and float(n.get_parent().get("remaining")) > 0.0:
				return [{"id": "salt_auto", "label": "Take the brake"}]
			return []
		if n is Carryable and item == null:
			item = n
		if n is Workable and work == null:
			work = n
		if n.name == "FuelInlet":
			filler = true
		if n is Camper:
			camper = n
			break
		n = n.get_parent()
	if item != null and item.stowed_in == null:
		for h in item.holders:
			if h is PlayerRig:
				return []
		if item is FuelCan and (item as FuelCan).litres > 0.05 and _the_van() != null:
			out.append({"id": "refuel", "label": "Refuel the van with it"})
		out.append({"id": "carry", "label": "Bring it to me"})
		if _the_van() != null:
			out.append({"id": "store", "label": "Store it on the van"})
		return out
	if item != null and item.stowed_in != null and item is FuelCan and (item as FuelCan).litres > 0.05:
		out.append({"id": "refuel", "label": "Refuel the van with it"})
		out.append({"id": "carry", "label": "Bring it to me"})
		return out
	if work != null:
		if job == "hold" and job_target == work and state == State.JOB:
			out.append({"id": "let_go", "label": "Let go of it"})
		elif work.kind == "hold":
			out.append({"id": "hold", "label": "Hold the %s" % work.label})
		else:
			out.append({"id": "work", "label": "Work the %s" % work.label})
		return out
	if camper != null:
		if filler and _rack_can(camper, false) != null:
			out.append({"id": "refuel", "label": "Refuel the van"})
		if state == State.SEATED:
			out.append({"id": "get_out", "label": "Get out"})
		else:
			out.append({"id": "get_in", "label": "Get in the back"})
		return out
	# #16: he's waiting for his line; from the deck you can't see him, so call it down
	if mast != null and not mast.cues(self).is_empty():
		return mast.cues(self)
	if mast != null and mast.can_come_up(self, p):
		return [{"id": "follow", "label": "Come up here!"}]
	out.append({"id": "go", "label": "Go and wait there"})
	return out


func _salt_orders() -> Array:
	var orders := []
	if _salt_order != "salt_stop":
		orders.append({"id": "salt_stop", "label": "Brake now"})
	if _salt_order != "salt_go":
		orders.append({"id": "salt_go", "label": "Let it roll"})
	if _salt_order != "salt_auto":
		orders.append({"id": "salt_auto", "label": "Match our pace"})
	orders.append({"id": "wait", "label": "Step off and wait"})
	orders.append({"id": "follow", "label": "Follow me"})
	return orders


func toggle_plan(p: PlayerRig) -> void:
	if plan_editor == -1:
		plan_editor = p.index
	elif plan_editor != p.index:
		plan_request = p.index if plan_request == -1 else -1
	elif plan_request >= 0:
		plan_editor = plan_request
		plan_request = -1
		plan_menu = -1
		plan_replace = false
	elif plan_menu >= 0 or plan_replace:
		plan_menu = -1
		plan_replace = false
	elif not plan_running:
		_close_plan()


func _close_plan() -> void:
	if plan_active and state in [State.JOB, State.GO]:
		release_quietly()
	plan_steps.clear()
	plan_editor = -1
	plan_request = -1
	plan_cursor = 0
	plan_index = 0
	plan_menu = -1
	plan_replace = false
	plan_running = false
	plan_paused = false
	plan_active = false
	plan_blocked = ""


func plan_jobs(col: Node, jobs: Array) -> Array:
	if col == self:
		return [{"id": "wait", "label": "Wait for signal"}, {"id": "let_go", "label": "Let go"}]
	if col is Workable:
		var w := col as Workable
		return [{"id": w.kind, "label": w.verb.capitalize() + " the " + w.label}]
	if not jobs.is_empty() and jobs[0].id == "go":
		return [{"id": "go", "label": "Go there"}]
	return []


func _edit_current() -> void:
	# Only interrupt a suspended command if its own row is changing.
	if plan_active:
		if state in [State.GO, State.JOB]:
			release_quietly()
		plan_active = false
	plan_blocked = ""


func queue_step(p: PlayerRig, id: String, target: Node = null, point := Vector3.ZERO) -> void:
	if plan_editor != p.index or plan_running:
		return
	var w := target as Workable
	if id in ["hold", "work"] and (w == null or w.kind != id):
		return
	var row := {"id": id, "target": w, "point": point, "needs_target": false}
	var replacing := plan_replace and plan_cursor < plan_steps.size()
	if plan_cursor < plan_steps.size() and plan_steps[plan_cursor].needs_target and not replacing:
		if id != plan_steps[plan_cursor].id:
			p.message.emit("Choose a matching target or use Replace.", 2.0)
			return
		replacing = true
	if not replacing and plan_steps.size() >= PLAN_LIMIT:
		p.message.emit("12 steps already. Remove or replace one.", 2.0)
		return
	if plan_cursor == plan_index:
		_edit_current()
	if replacing:
		plan_steps[plan_cursor] = row
	else:
		plan_steps.insert(plan_cursor, row)
	plan_replace = false
	plan_cursor += 1
	if replacing:
		_focus_missing()


func _focus_missing() -> bool:
	for i in range(plan_index, plan_steps.size()):
		if plan_steps[i].needs_target:
			plan_cursor = i
			return true
	return false


func edit_plan(p: PlayerRig) -> void:
	if plan_editor != p.index or plan_running or plan_menu < 0:
		return
	var action: String = PLAN_OPTIONS[plan_menu]
	plan_menu = -1
	if action == "Wait for signal":
		queue_step(p, "wait")
		return
	if action == "Let go":
		queue_step(p, "let_go")
		return
	plan_replace = false
	match action:
		"Previous row": plan_cursor = maxi(plan_index, plan_cursor - 1)
		"Next row": plan_cursor = mini(plan_steps.size(), plan_cursor + 1)
		"Save list":
			if plan_steps.is_empty():
				return
			plan_template.clear()
			for row in plan_steps:
				plan_template.append(row.id)
			p.message.emit("List saved. Pick fresh targets on recall.", 2.0)
		"Recall list":
			if plan_paused or plan_template.is_empty():
				p.message.emit("Recall a saved list before starting.", 2.0)
				return
			plan_steps.clear()
			for id in plan_template:
				plan_steps.append({"id": id, "target": null, "point": Vector3.ZERO, "needs_target": id in ["go", "hold", "work"]})
			plan_cursor = plan_steps.size()
			_focus_missing()
		_:
			if plan_cursor >= plan_steps.size():
				p.message.emit("Select a row first.", 2.0)
				return
			if action == "Replace":
				plan_replace = true
			elif action == "Remove":
				if plan_cursor == plan_index:
					_edit_current()
				plan_steps.remove_at(plan_cursor)
			else:
				var to := plan_cursor + (-1 if action == "Move earlier" else 1)
				if to < plan_index or to >= plan_steps.size():
					return
				if mini(to, plan_cursor) == plan_index:
					_edit_current()
				var row: Dictionary = plan_steps.pop_at(plan_cursor)
				plan_steps.insert(to, row)
				plan_cursor = to


func start_plan(p: PlayerRig) -> void:
	if plan_editor != p.index:
		return
	if plan_running:
		plan_running = false
		plan_paused = true
		plan_cursor = plan_index
		return
	if plan_index >= plan_steps.size() or _focus_missing():
		p.message.emit("Choose a target first.", 2.0)
		return
	plan_blocked = ""
	plan_replace = false
	plan_running = true
	plan_paused = false
	if plan_active and plan_steps[plan_index].id == "wait":
		_step_finished()
	if plan_running and not plan_active:
		_send_step(p)


func _send_step(p: PlayerRig) -> void:
	var row: Dictionary = plan_steps[plan_index]
	if row.id in ["work", "hold"] and not is_instance_valid(row.target):
		_block_plan("I can't find that target.")
		return
	var before := commands_given
	if state == State.SEATED and row.id in ["wait", "let_go"]:
		_block_plan("I need to get out first.")
		return
	command(p, row.id, row.target, row.point)
	if commands_given == before:
		_block_plan("I can't start yet.")
		return
	plan_active = true
	if row.id == "wait":
		plan_running = false
		plan_paused = true
		plan_cursor = plan_index
	elif row.id == "let_go":
		_step_finished()


func _step_finished() -> void:
	plan_active = false
	plan_index += 1
	plan_cursor = plan_index
	if plan_index == plan_steps.size():
		_close_plan()


func _block_plan(reason: String) -> void:
	plan_running = false
	plan_paused = true
	plan_active = false
	plan_cursor = plan_index
	plan_blocked = reason
	say(reason, true)


func _tick_plan() -> void:
	if not plan_active:
		for p in get_tree().get_nodes_in_group("player"):
			if p.index == plan_editor:
				_send_step(p)
				return
		return
	var row: Dictionary = plan_steps[plan_index]
	if row.id == "go" and state == State.WAIT:
		_step_finished()
	elif row.id == "work" and is_instance_valid(row.target) and row.target.is_done and state != State.JOB:
		_step_finished()
	elif row.id == "hold" and job_step == 1 and is_instance_valid(row.target) and row.target.amount >= 1.0:
		_step_finished()
	elif state not in [State.GO, State.JOB]:
		_block_plan("I was interrupted. Try again.")


## Give him a job (from the wheel). The last command wins.
func command(p: PlayerRig, id: String, target: Node = null, point := Vector3.ZERO) -> void:
	if state == State.TAKEN:
		say("I can't get down! Come and get me!", true)
		return
	if state == State.KNOCKED:
		return
	if id == "call_cue":
		get_tree().call_group("call_home", "cue")
		return
	var bt := get_tree().get_first_node_in_group("bessi_tasks")
	if bt != null and bt.has_method("block_naresh_command") and bt.block_naresh_command(self, id, target):
		return
	if bench != null:
		bench.release_naresh()
	_cancel_act(false)
	_go_quiet = false
	_go_jog = false
	_hold_quiet = false
	commands_given += 1
	bird_after_work = false
	bird_walk = 0.0
	watching_bird = false
	_snags = 0
	# Waiting for a signal at a lever means keeping his hands on it.
	if plan_running and id == "wait" and state == State.JOB and job == "hold" and job_step == 1:
		say("I'm holding it. Give me a shout.")
		return
	var was_seated := state == State.SEATED
	if id in ["bell_near", "bell_far", "bell_strike"]:
		if state == State.JOB and job == "bell" and job_step == 1 and is_instance_valid(job_target):
			if _flat_dist(job_target.stand_point()) > 0.65:
				say("Give me a moment!", true)
			elif id == "bell_strike":
				job_target.strike()
			else:
				job_target.select_bell(id == "bell_far")
				say("Far set!" if id == "bell_far" else "Near set!", true)
		return
	if id == "bell_wait":
		while is_instance_valid(target) and not target.is_in_group("tunnel_signals"):
			target = target.get_parent()
		if target == null:
			return
		_wave_t = 0.0
		id = "bell"
	if id == "bridge_pull":
		if job == "bridge" and state == State.JOB and job_step > 0:
			_bridge_pull()
		return
	if id == "bridge_wait":
		while is_instance_valid(target) and not target.is_in_group("estuary_chain"):
			target = target.get_parent()
		if not target is Workable or target.is_done:
			return
		_wave_t = 0.0
		id = "bridge"
	if id in ["salt_go", "salt_stop", "salt_auto"]:
		if job == "salt" and (target == self or target == null):
			target = job_target
		while is_instance_valid(target) and not target.is_in_group("salt_cart"):
			target = target.get_parent()
		if not is_instance_valid(target) or target.get("rider") != null:
			return
		_salt_order = id
		if job == "salt" and target == job_target:
			match id:
				"salt_stop": say("Braking!")
				"salt_go": say("Rolling!")
				"salt_auto": say("I'll stay alongside.")
			return
		_salt_pause = -1.0
		id = "salt"
	_end_job()
	job_for = p
	match id:
		"follow":
			leader = p
			if was_seated and p.vehicle == van:
				state = State.SEATED     # you're in here with me already
				say("Right behind you. Well, next to my friend.")
				return
			if was_seated:
				_get_out()
			state = State.FOLLOW
			_ok()
		"wait":
			leader = null
			state = State.WAIT
			say("I'll wait here.")
		"go":
			leader = null
			if was_seated:
				_get_out()
			go_point = point
			state = State.GO
			_ok()
		"get_out":
			if was_seated:
				_get_out()
				state = State.WAIT
				say("Out I get.")
		"let_go":
			say("Letting go!")
			state = State.FOLLOW if leader != null else State.IDLE
		"carry", "store", "refuel", "hold", "work", "get_in", "salt", "bridge", "bell":
			if was_seated and id != "get_in":
				_get_out()
			_was_following = leader != null
			if id in ["bridge", "bell"] and held != null:
				drop_held()
			if id == "salt":
				leader = p
				_was_following = true
				if held != null:
					drop_held()
			job = id
			job_target = target
			_has_target = target != null
			job_step = 0
			state = State.JOB
			if id == "get_in" and was_seated:
				state = State.SEATED
				job = ""
				say("I'm already in!")
				return
			_ok()


## Finish or drop the current job: let go of what he holds / works.
func _end_job() -> void:
	if salt_riding:
		salt_riding = false
		if is_instance_valid(job_target):
			global_position = job_target.exit_point()
		(get_node("Collider") as CollisionShape3D).disabled = false
		reset_physics_interpolation()
	if state == State.JOB and job == "hold" and is_instance_valid(job_target):
		(job_target as Workable).release_by(self)
	if held != null and job != "":
		drop_held()
	pouring = false
	job = ""
	job_target = null
	_has_target = false
	job_step = 0
	_hold_quiet = false
	_path = PackedVector3Array()


## Quiet helpers (#10): end job / walk / hold / follow without chat-spam overlap.
func release_quietly() -> void:
	_cancel_act(false)
	_end_job()
	_go_quiet = false
	_go_jog = false
	leader = null
	state = State.WAIT


func go_quietly(at: Vector3, jog := false) -> void:
	_cancel_act(false)
	_end_job()
	if state == State.SEATED:
		_get_out()
	leader = null
	go_point = at
	_go_quiet = true
	_go_jog = jog
	state = State.GO


func start_hold_quietly(w: Workable) -> void:
	if w == null:
		return
	_cancel_act(false)
	_end_job()
	if state == State.SEATED:
		_get_out()
	_go_quiet = false
	_go_jog = false
	_was_following = leader != null
	job = "hold"
	job_target = w
	_has_target = true
	job_step = 0
	_hold_quiet = true
	state = State.JOB


func follow_quietly(p: PlayerRig) -> void:
	_cancel_act(false)
	_end_job()
	_go_quiet = false
	_go_jog = false
	if state == State.SEATED:
		_get_out()
	leader = p
	state = State.FOLLOW if p != null else State.IDLE


func start_sip(duration := 1.5, tea_color := Color(0.66, 0.42, 0.22)) -> void:
	sip_t = maxf(0.2, duration)
	_wave_t = 0.0
	if _sip_liq_mat != null:
		_sip_liq_mat.albedo_color = tea_color
	if sip_cup != null:
		sip_cup.visible = true


## A job is over: back to following whoever he was following, else stand.
func _job_done(line: String, success := true) -> void:
	print("[naresh] %s ends at step %d: \"%s\"" % [job, job_step, line])
	if line != "":
		say(line)
	_end_job()
	state = State.FOLLOW if _was_following and leader != null else State.IDLE
	if success and state == State.FOLLOW and harbour != null and planning_enabled:
		bird_after_work = true


func _job_failed(line: String) -> void:
	if plan_running and plan_active:
		var previous := leader
		release_quietly()
		if not Plant.on("gym_forget_leader"):
			leader = previous
		_block_plan(line if line != "" else "I can't do that.")
		return
	_job_done(line, false)


# --- the frame ---------------------------------------------------------------------

var _last_state := -1
var _last_step := -1

func _physics_process(delta: float) -> void:
	if bench != null and (state != State.FOLLOW or global_position.distance_to(bench.global_position) > 2.0):
		bench.release_naresh()
	if sitting or bench != null:
		if _bubble_t > 0.0:
			_bubble_t -= delta
			if _bubble_t <= 0.0:
				_bubble.visible = false
		velocity = Vector3.ZERO
		return
	if state != _last_state:
		print("[naresh] %s -> %s (job '%s' step %d)" % [State.keys()[_last_state] if _last_state >= 0 else "-", State.keys()[state], job, job_step])
		_last_state = state
	if _bubble_t > 0.0:
		_bubble_t -= delta
		if _bubble_t <= 0.0:
			_bubble.visible = false
	if _knock_van != null and is_instance_valid(_knock_van) and _knock_van.global_position.distance_to(global_position) > 5.0:
		remove_collision_exception_with(_knock_van)
		_knock_van = null
	if plan_running:
		_tick_plan()
	if plan_paused and plan_active and state in [State.GO, State.JOB]:
		if job == "hold" and job_step == 1:
			_do_job(delta)
		else:
			_stand(delta)
		return
	match state:
		State.KNOCKED:
			_knocked(delta)
			return
		State.SEATED:
			_seated(delta)
		State.TAKEN:
			_taken_wait(delta)
		State.IDLE, State.WAIT:
			_stand(delta)
		State.FOLLOW:
			if pose_t > 0.0 or (watching_bird and _wave_t > 0.0 and not plan_running):
				_stand(delta)
			else:
				_follow(delta)
		State.GO:
			if _walk_to(go_point, JOG if _go_jog else WALK, 0.35 if _go_quiet else 0.8, delta):
				state = State.WAIT
				if not _go_quiet:
					say("Here?")
				_go_quiet = false
				_go_jog = false
		State.JOB:
			_do_job(delta)
		State.ACT:
			_do_act(delta)
	_update_social_pose(delta)
	if not plan_running and not plan_paused and not (harbour != null and plan_editor >= 0):
		_random_acts(delta)


func _stand(delta: float) -> void:
	_move(Vector3.ZERO, delta)


func watching_at_rail() -> bool:
	return bird_walk > 0 and harbour != null and _flat_dist(harbour.to_global(BIRD_RAIL)) <= 0.55


func _follow(delta: float) -> void:
	if leader == null or not is_instance_valid(leader):
		state = State.IDLE
		return
	if bird_walk > 0:
		if leader.seat != null or leader.bench != null or plan_editor >= 0 or not plan_steps.is_empty() or not planning_enabled:
			bird_walk = 0.0
		else:
			bird_walk = maxf(0, bird_walk - delta)
			# Stay on the apron, behind the rail, looking out at the diving post.
			# Approach from the road through the gap behind the shed post.
			var here := harbour.to_local(global_position)
			if here.x < 4.0 and here.z < 18.5:
				_walk_to(harbour.to_global(Vector3(4, 0, 19)), 2.0, 0.35, delta)
			elif _walk_to(harbour.to_global(BIRD_RAIL), 2.0, 0.55, delta):
				_face(harbour.get_node("Kingfisher/Bird").global_position, delta)
			return
	var mast := get_tree().get_first_node_in_group("call_home")
	if mast != null and mast.guide(self, delta):
		return
	if leader.bench != null and leader.bench.invite(self, delta):
		return
	# they got into the van: in the back with them
	if leader.seat != null and leader.vehicle != null:
		var v: Camper = leader.vehicle
		if _flat_dist(v.global_position) > LEFT_BEHIND and v.linear_velocity.length() > 2.0:
			say("Hey! Wait for me!", true)
			leader = null
			state = State.WAIT
			return
		if _walk_to(_door_point(v), JOG if _flat_dist(v.global_position) > FOLLOW_JOG else WALK, 0.9, delta):
			_sit(v)
		return
	var to := leader.global_position - global_position
	to.y = 0.0
	if to.length() > FOLLOW_NEAR + 0.6:
		_walk_to(leader.global_position, JOG if to.length() > FOLLOW_JOG else WALK, FOLLOW_NEAR, delta)
	else:
		_path = PackedVector3Array()
		_face(leader.global_position, delta)
		_move(Vector3.ZERO, delta)


# --- jobs ---------------------------------------------------------------------

func _do_job(delta: float) -> void:
	if job_step != _last_step:
		print("[naresh] %s step %d (target %s, holding %s)" % [job, job_step, job_target.name if is_instance_valid(job_target) else "-", held.name if held else "-"])
		_last_step = job_step
	if _has_target and not is_instance_valid(job_target):
		_job_failed("Where did it go? It's gone.")
		return
	match job:
		"carry": _job_carry(delta)
		"store": _job_store(delta)
		"refuel": _job_refuel(delta)
		"hold": _job_hold(delta)
		"work": _job_work(delta)
		"get_in": _job_get_in(delta)
		"salt": _job_salt(delta)
		"bridge": _job_bridge(delta)
		"bell": _job_bell(delta)
		"gallery_exit": _job_gallery_exit(delta)
		_: _job_done("")


func _bell_cues() -> Array:
	return [{"id": "bell_strike", "label": "Strike " + ("far" if job_target.far_selected else "near")},
		{"id": "bell_near", "label": "Set near"}, {"id": "bell_far", "label": "Set far"}]


func _job_bell(delta: float) -> void:
	var spot: Vector3 = job_target.stand_point()
	if _flat_dist(spot) > 0.65:
		job_step = 0
	if job_step == 0:
		if not _walk_to(spot, JOG, 0.35, delta):
			return
		job_step = 1
		say("I'm at the bells. Say when!", true)
	_face(job_target.global_position, delta)
	_stand(delta)


func tunnel_load(order: Dictionary, box: Node3D, winch: Workable) -> void:
	if state in [State.SEATED, State.TAKEN, State.KNOCKED]:
		return
	if state == State.JOB and job_target in [box, winch]:
		release_quietly()
	if order.is_empty():
		return
	release_quietly()
	for p in get_tree().get_nodes_in_group("player"):
		if p.index == int(order.get("leader", -1)):
			leader = p
	job = str(order.job)
	job_target = winch if job == "hold" else box
	_has_target = true
	_was_following = leader != null
	state = State.JOB
	job_step = int(order.step)


func _job_gallery_exit(delta: float) -> void:
	var rt: RailTunnel = job_target.tunnel
	# A closed gate puts the way round well outside his local path search.
	# Walk to the first door and cross the gallery just as the scout did.
	# If the gate is still lifted, try the short route first.
	if job_step == 0:
		var past := rt.road.point(rt.gate_i + 2) + rt.road.right(rt.gate_i + 2) * 3.0
		if rt.winch_height() >= 0.45 or (global_position - rt.road.point(rt.gate_i)).dot(rt.road.forward(rt.gate_i)) > 0.0:
			if _walk_to(past, JOG, 0.5, delta):
				_job_done("Coming!")
			return
		job_step = 1
	var i := int(rt.doors[0] if job_step <= 2 else rt.doors[1])
	var offset := RailTunnel.IN_W - 1.0 if job_step in [1, 4] else rt._off
	var at := rt.road.point(i) + rt.road.right(i) * offset
	if _walk_to(at, JOG, 0.4, delta):
		if job_step < 4:
			job_step += 1
		else:
			_job_done("Here I am!")


func _bridge_cue() -> Dictionary:
	return {"id": "bridge_pull", "label": "Pull again" if job_step == 2 else "Pull the chain"}


func _job_bridge(delta: float) -> void:
	var chain := job_target as Workable
	if chain.is_done:
		_job_done("You've freed the bow!")
		return
	var spot := chain.stand_point_for(self)
	if _flat_dist(spot) > 0.9:
		job_step = 0
	if job_step == 0:
		if not _walk_to(spot, JOG, 0.4, delta):
			return
		job_step = 1
		say("I'm at the chain. Say when!", true)
		return
	_face(chain.global_position, delta)
	_stand(delta)


func _bridge_pull() -> void:
	var chain := job_target as Workable
	if chain == null or chain.is_done or _flat_dist(chain.stand_point_for(self)) > 0.9:
		return
	var pull: Callable = chain.get_meta("pull_chain")
	if pull.call():
		_job_done("The bow's free!")
	else:
		job_step = 2
		say("The rope's too tight! Tell me when to try again.", true)


func bridge_save() -> Dictionary:
	return {"step": job_step} if job == "bridge" and state == State.JOB else {}


func bridge_load(d: Dictionary) -> void:
	if d.is_empty() or state in [State.SEATED, State.TAKEN, State.KNOCKED]:
		return
	var chain := get_tree().get_first_node_in_group("estuary_chain") as Workable
	if chain == null or chain.is_done:
		return
	job = "bridge"
	job_target = chain
	_has_target = true
	_was_following = leader != null
	state = State.JOB
	job_step = int(d.get("step", 0))


func bridge_wave(at := Vector3.ZERO) -> bool:
	if state not in [State.IDLE, State.FOLLOW] or sitting or bench != null or held != null:
		return false
	if plan_editor >= 0 or _tele_t > 0.0 or _wave_t > 0.0 or pose_t > 0.0 or sip_t > 0.0:
		return false
	_wave_target = at if at != Vector3.ZERO else global_position - global_basis.z
	_wave_t = 2.4
	say("Hello there! I can see you hiding.")
	return true


func _job_salt(delta: float) -> void:
	if float(job_target.get_parent().get("remaining")) <= 0.0:
		salt_leave()
		return
	if job_target.get("rider") != null:
		_job_done("You've got the brake.")
		return
	if salt_riding:
		global_position = job_target.nz_point()
		return
	# The safe exit can shift several metres along a parked van, out of reach.
	var approach: Vector3 = job_target.nz_point() - (job_target as Node3D).global_basis.x * 0.65
	if not _walk_to(approach, JOG, 0.95, delta):
		return
	if not job_target.get("released"):
		if job_step == 0 and job_target.nz_help(self):
			job_step = 1
			if not job_target.get("released"):
				say("Your turn. I'll take the brake.")
		return
	_salt_board(job_target as Node3D)
	say("I've got the brake.")


func _salt_board(cart: Node3D) -> void:
	salt_riding = true
	(get_node("Collider") as CollisionShape3D).disabled = true
	velocity = Vector3.ZERO
	_plan_vel = Vector2.ZERO
	global_position = cart.nz_point()
	yaw = cart.global_rotation.y
	rotation.y = yaw
	reset_physics_interpolation()


func salt_duty(cart: Node3D, delta: float) -> bool:
	if not salt_riding or cart != job_target or state != State.JOB:
		return false
	var remaining := float(cart.get_parent().get("remaining"))
	if remaining <= 0.0:
		salt_leave()
		return false
	if _salt_order != "salt_auto":
		return _salt_order == "salt_go"
	# He spots the broken rail early. A direct order always overrides his nerves.
	if remaining < 10.0 and _salt_pause < 0.0:
		_salt_pause = 1.5
		say("Wait! The rails run out!")
	if _salt_pause > 0.0:
		_salt_pause = maxf(0.0, _salt_pause - delta)
		return false
	var camper := _the_van()
	if camper == null:
		return false
	var lead := cart.to_local(camper.global_position).z
	var pace := -camper.linear_velocity.dot(cart.global_basis.z)
	return float(cart.get("speed")) < pace + (1.0 - lead) * 1.5


func salt_leave() -> void:
	if job == "salt":
		_job_done("I'm off the brake.")


func salt_save() -> Dictionary:
	if job != "salt":
		return {}
	return {"order": _salt_order, "pause": _salt_pause, "riding": salt_riding, "step": job_step}


func salt_load(data: Dictionary) -> void:
	if data.is_empty():
		return
	var cart := get_tree().get_first_node_in_group("salt_cart") as Node3D
	if cart == null or cart.get("rider") != null or float(cart.get_parent().get("remaining")) <= 0.0:
		return
	job = "salt"
	job_target = cart
	_has_target = true
	_was_following = leader != null
	state = State.JOB
	job_step = int(data.get("step", 0))
	_salt_order = str(data.get("order", "salt_auto"))
	_salt_pause = float(data.get("pause", -1.0))
	if data.get("riding", false) and cart.get("released"):
		_salt_board(cart)


## Walk to an item and pick it up: 1 once it's in his hands, 0 on the way,
## -1 if a player has it now.
func _fetch(item: Carryable, delta: float) -> int:
	if held == item:
		return 1
	for h in item.holders:
		if h is PlayerRig:
			return -1
	if _walk_to(item.global_position, WALK, REACH, delta):
		pick_up(item)
		return 1 if held == item else 0
	return 0


## `_fetch` inside a job: false (and the job over) if someone else has it.
func _fetch_job(item: Carryable, delta: float) -> bool:
	var r := _fetch(item, delta)
	if r < 0:
		_job_failed("Oh, you've got it already.")
	return r == 1


## It snagged on something (a doorway, someone in the way) and slipped out of
## his hands: he picks it up again and carries on, a few times. Dropped on
## purpose (his "drop it" act) it stays dropped.
func _pick_up_again(item: Carryable) -> bool:
	if _snags >= SNAG_RETRIES or not item.holders.is_empty() or item.stowed_in != null:
		return false
	_snags += 1
	job_step = 0
	return true


func _job_carry(delta: float) -> void:
	var item := job_target as Carryable
	if item == null:
		_job_failed("")
		return
	if job_step == 0:
		if _fetch_job(item, delta):
			job_step = 1
		return
	if held != item:
		if _pick_up_again(item):
			return
		_job_failed("I dropped it.")
		return
	var who := job_for
	if who == null:
		_job_done("")
		return
	var at := who.global_position
	if who.seat != null and who.vehicle != null:
		at = _door_point(who.vehicle)
	if _walk_to(at, WALK, 1.7, delta):
		drop_held()
		if who.held == null and who.seat == null:
			who.pick_up(item)
			_job_done("Here you go.")
		else:
			_job_done("I'll put it down here.")


func _job_store(delta: float) -> void:
	var item := job_target as Carryable
	var v := _the_van()
	if item == null or v == null:
		_job_failed("Where's the van?")
		return
	if item.stowed_in != null and held != item:
		_job_done("It's on the rack already.")
		return
	if job_step == 0:
		if _fetch_job(item, delta):
			job_step = 1
		return
	if held != item:
		if _pick_up_again(item):
			return
		_job_failed("I dropped it.")
		return
	if _walk_to(v.rack_stand(), WALK, 0.8, delta):
		var slot := v.free_slot_for(item)
		if slot == null:
			drop_held()
			_job_done("The rack's full. I've left it by the van.")
			return
		_stow(item, slot)
		_job_done("On the rack.")


## Refuel: take the can (off the rack if it's there), pour it in at the filler,
## put the can back on the rack. With `refuel_mistake` armed he picks up the
## other, empty can instead, "pours" nothing and puts both back on the rack.
func _job_refuel(delta: float) -> void:
	var v := _the_van()
	if v == null:
		_job_failed("Where's the van?")
		return
	var can := job_target as FuelCan
	if job_step == 0:
		if can == null:
			can = _rack_can(v, false)
			if can == null:
				_job_failed("There's no fuel on the rack.")
				return
		if refuel_mistake:
			var wrong := _empty_can_near(v, can)
			if wrong != null:
				_act_data["mistake_full"] = can
				can = wrong
		job_target = can
		_has_target = true
		job_step = 1
		return
	if can == null:
		_job_failed("")
		return
	if job_step == 1:
		if _fetch_job(can, delta):
			job_step = 2
		return
	if job_step in [2, 3, 4] and held != can:
		_job_failed("I dropped it.")
		return
	if job_step == 2:
		if _walk_to(v.filler_stand(), WALK, 0.6, delta):
			job_step = 3
			_act_data["pour_t"] = 0.0
			_face(v.filler_point(), 1.0)
		return
	if job_step == 3:
		_face(v.filler_point(), delta)
		_move(Vector3.ZERO, delta)
		pouring = true
		held.pouring = true
		_pour_to = v.filler_point()
		var got := v.pour_fuel(can, delta)
		_act_data["pour_t"] = float(_act_data.get("pour_t", 0.0)) + delta
		# the mistake: nothing comes out of the empty can; he "checks it twice"
		var mistake := _act_data.has("mistake_full")
		var give_up := float(_act_data["pour_t"]) > (4.0 if mistake else 0.5) and got <= 0.0005
		if can.litres <= 0.05 and not mistake or v.fuel >= Camper.FUEL_CAPACITY - 0.1 or give_up:
			pouring = false
			held.pouring = false
			job_step = 4
		return
	if job_step == 4:
		# the can goes back on the rack
		if _walk_to(v.rack_stand(), WALK, 0.8, delta):
			var slot := v.free_slot_for(can)
			if slot != null:
				_stow(can, slot)
			else:
				drop_held()
			var full: FuelCan = _act_data.get("mistake_full")
			if full != null and is_instance_valid(full):
				job_step = 5
				job_target = full
				_has_target = true
				return
			_act_data.clear()
			_job_done("Tank's topped up!" if v.fuel >= Camper.FUEL_CAPACITY - 0.1 else "Done. The can's empty.")
		return
	if job_step == 5:
		# the full one onto the rack too, so it looks as if it was never touched
		var full := job_target as FuelCan
		if full.stowed_in != null:
			_mistake_done()
			return
		if held != full:
			_fetch_job(full, delta)
			return
		if _walk_to(v.rack_stand(), WALK, 0.8, delta):
			var slot := v.free_slot_for(full)
			if slot != null:
				_stow(full, slot)
			else:
				drop_held()
			_mistake_done()


func _mistake_done() -> void:
	refuel_mistake = false
	_act_data.clear()
	_job_done("Done. I even checked it twice.")


func _job_hold(delta: float) -> void:
	var w := job_target as Workable
	if w == null:
		_job_failed("")
		return
	if job_step == 0:
		if _walk_to(w.stand_point(), WALK, 0.6, delta):
			job_step = 1
			if not _hold_quiet:
				say("Got it! Go on, I've got it.")
			_hold_quiet = false
		return
	_face(w.global_position, delta)
	_move(Vector3.ZERO, delta)
	w.work_by(self, delta)


func _job_work(delta: float) -> void:
	var w := job_target as Workable
	if w == null:
		_job_failed("")
		return
	if w.is_done:
		_job_done("It's done!" if job_step > 0 else "That's already done.", job_step > 0)
		return
	if job_step == 0:
		if _walk_to(w.stand_point_for(self), WALK, 0.6, delta):
			job_step = 1
		return
	var at := w.stand_point_for(self)
	if _flat_dist(at) > 2.5:
		job_step = 0              # where he should stand changed (told the right way round)
		return
	if planning_enabled and w.has_meta("blocked_by"):
		var obstacle := w.get_meta("blocked_by") as Workable
		if not obstacle.is_done:
			_job_failed("The %s blocks the %s." % [obstacle.label, w.label])
			return
	# a thing that moves as it's worked (the boat): keep up with it, pushing
	var to := at - global_position
	to.y = 0.0
	_face(w.global_position, delta)
	_move(to.normalized() * WALK if to.length() > 0.3 else Vector3.ZERO, delta)
	w.work_by(self, delta)


func _job_get_in(delta: float) -> void:
	var v := _the_van()
	if v == null:
		_job_failed("Where's the van?")
		return
	if _walk_to(_door_point(v), WALK, 0.9, delta):
		_sit(v)
		job = ""
		job_target = null
		say("Comfy. There's room for my friend too.")


# --- the van's bench ----------------------------------------------------------------

func _the_van() -> Camper:
	if van != null:
		return van
	var best: Camper = null
	for c in get_tree().get_nodes_in_group("camper"):
		if best == null or (c as Node3D).global_position.distance_to(global_position) < best.global_position.distance_to(global_position):
			best = c
	return best


## Where he gets in: by the passenger door, a step behind it.
func _door_point(v: Camper) -> Vector3:
	return v.global_transform * Vector3(2.0, -0.6, -0.9)


func _sit(v: Camper) -> void:
	if held != null:
		drop_held()
	van = v
	state = State.SEATED
	(get_node("Collider") as CollisionShape3D).disabled = true
	velocity = Vector3.ZERO
	_plan_vel = Vector2.ZERO
	_path = PackedVector3Array()
	v.bench_by = self
	_set_seated_pose(true)
	_follow_bench()
	reset_physics_interpolation()
	Sfx.play3d("door_close", global_position, -6.0)
	Hearing.emit(v.global_position, Hearing.DOOR, "door")


func _get_out() -> void:
	if van == null:
		return
	var v := van
	var at := v.global_transform * Vector3(2.1, 0.2, -0.2)
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 3.0, at + Vector3.DOWN * 6.0, 1, [v.get_rid()])
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		at = (hit["position"] as Vector3) + Vector3.UP * 0.1
	v.bench_by = null
	van = null
	_set_seated_pose(false)
	yaw = v.global_rotation.y + PI * 0.5
	global_transform = Transform3D(Basis(Vector3.UP, yaw), at)
	velocity = v.linear_velocity
	(get_node("Collider") as CollisionShape3D).disabled = false
	reset_physics_interpolation()
	Sfx.play3d("door_open", global_position, -6.0)
	Hearing.emit(v.global_position, Hearing.DOOR, "door")
	state = State.IDLE


func _seated(_delta: float) -> void:
	if van == null or not is_instance_valid(van):
		state = State.IDLE
		return
	_follow_bench()
	velocity = Vector3.ZERO
	# whoever he follows got out and walked off: out he gets, after them
	if leader != null and leader.seat == null and van.linear_velocity.length() < 1.0 \
			and leader.global_position.distance_to(van.global_position) > 4.0:
		_get_out()
		state = State.FOLLOW


func _follow_bench() -> void:
	var b := van.bench
	global_transform = Transform3D(b.global_transform.basis, b.global_position)
	yaw = b.global_rotation.y


## The players' seated pose (PlayerRig.SEATED_POSE), hips on the bench.
func _set_seated_pose(on: bool) -> void:
	pose_t = 0.0
	sip_t = 0.0
	if sip_cup != null:
		sip_cup.visible = false
	_wave_t = 0.0
	_social_active = false
	_mesh_root.position = Vector3.ZERO
	for m in _mesh_root.get_children():
		var nd := m as Node3D
		if on and PlayerRig.SEATED_POSE.has(nd.name):
			var p: Array = PlayerRig.SEATED_POSE[nd.name]
			var e: Vector3 = p[1]
			nd.transform = Transform3D(Basis.from_euler(e * (PI / 180.0)).scaled(p[2]), p[0])
		elif on and nd.name == "Cap":
			nd.transform = Transform3D(Basis.from_scale(Vector3(0.72, 0.72, 0.72)), Vector3(0, 0.73, 0.02))
		elif _pose_stand.has(nd.name):
			nd.transform = _pose_stand[nd.name]


# --- in the fifth rose (E4) ---------------------------------------------------------

## Sat still at `xf` (the rose's plinth), no collisions, no random acts,
## until someone comes (Roses calls stand_from_seat).
func sit_at(xf: Transform3D) -> void:
	_cancel_act(false)
	_end_job()
	if van != null:
		_get_out()
	leader = null
	state = State.IDLE
	sitting = true
	acts_on = false
	global_transform = xf
	yaw = xf.basis.get_euler().y
	(get_node("Collider") as CollisionShape3D).disabled = true
	_set_seated_pose(true)
	reset_physics_interpolation()


## Up and down off the plinth, beside `p`, following them.
func stand_from_seat(p: PlayerRig) -> void:
	if not sitting:
		return
	sitting = false
	_set_seated_pose(false)
	var dir := p.global_position - global_position
	dir.y = 0.0
	var at := global_position + dir.normalized() * minf(dir.length() - 1.5, 5.5)
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 4.0, at + Vector3.DOWN * 8.0, 1, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	at.y = (hit["position"] as Vector3).y + 0.1 if not hit.is_empty() else Landscape.ground(at.x, at.z) + 0.1
	global_position = at
	(get_node("Collider") as CollisionShape3D).disabled = false
	reset_physics_interpolation()
	leader = p
	state = State.FOLLOW
	acts_on = true
	act_t = randf_range(act_gap.x, act_gap.y)


# --- social reactions: whistle wave-back (S2) & camera pose (S3) --------------------

## #9 S2: turns toward the whistler, waves his right arm overhead, and calls back.
func react_whistle(whistler: PlayerRig) -> void:
	if sitting or state in [State.SEATED, State.KNOCKED]:
		return
	if state == State.FOLLOW and (bird_walk > 0 or bird_after_work or watching_bird or rail_cooldown >= 0):
		rail_cooldown = randf_range(30.0, 60.0)
	bird_walk = 0.0
	bird_after_work = false
	watching_bird = false
	last_whistle_react_ms = GameClock.ms()
	if state == State.JOB and job in ["bell", "hold"]:
		var rt := get_tree().get_first_node_in_group("rail_tunnel") as RailTunnel
		if rt != null and rt.signals_box != null and rt._story != null and rt._story.flags.has("gate_through") and job_target in [rt.signals_box, rt.winch]:
			var leaving_winch := job_target == rt.winch
			var at_station := job_step == 1
			follow_quietly(whistler)
			if at_station:
				state = State.JOB
				job = "gallery_exit"
				job_step = 3 if leaving_winch else 0
				job_target = rt.signals_box
				_has_target = true
				_was_following = true
			say("Coming!", true)
			return
	_wave_t = 1.8
	_wave_target = whistler.global_position
	if state == State.TAKEN and taken_near == SIGNAL_DECK and not Plant.on("harbour_lost_call"):
		say("Take us down!" if riding_basket else "Up on the signal tower! Bring the basket!", true)
		return
	var line: String = WHISTLE_LINES[_whistle_line_idx % WHISTLE_LINES.size()]
	_whistle_line_idx += 1
	say(line, true)


## #9 S3: steps/leans playfully to the side leaving an empty friend-sized spot,
## drapes an arm out over thin air, holds for 4.5 s, and says "Get both of us!".
func react_camera_pose(photographer: PlayerRig) -> void:
	if Plant.on("r9_no_naresh_pose"):
		return
	if sitting or state in [State.SEATED, State.KNOCKED, State.TAKEN]:
		return
	last_pose_ms = GameClock.ms()
	pose_t = 4.5
	_pose_target = photographer.global_position
	_wave_t = 0.0
	var d := _pose_target - global_position
	if Vector2(d.x, d.z).length() > 0.05:
		yaw = atan2(-d.x, -d.z)
		rotation.y = yaw
	say("Get both of us!")


func _update_social_pose(delta: float) -> void:
	if _mesh_root == null or state in [State.SEATED, State.KNOCKED]:
		return
	if pose_t > 0.0:
		pose_t = maxf(0.0, pose_t - delta)
		_social_active = true
		_face(_pose_target, delta * 2.0)
		var k := 1.0 - exp(-delta * 10.0)
		# Step/lean playfully ~0.55 m to his left (-X), leaving an open spot beside him on +X
		_mesh_root.position = _mesh_root.position.lerp(Vector3(-0.55, 0.0, 0.0), k)
		var arm_r := _mesh_root.get_node_or_null("ArmR") as Node3D
		var arm_l := _mesh_root.get_node_or_null("ArmL") as Node3D
		var torso := _mesh_root.get_node_or_null("Torso") as Node3D
		var head_n := _mesh_root.get_node_or_null("Head") as Node3D
		var cap_n := _mesh_root.get_node_or_null("Cap") as Node3D
		if torso != null and _pose_stand.has("Torso"):
			var t0: Transform3D = _pose_stand["Torso"]
			torso.position = torso.position.lerp(t0.origin + Vector3(-0.04, 0.0, 0.0), k)
			torso.rotation_degrees = torso.rotation_degrees.lerp(Vector3(0.0, 0.0, 7.0), k)
		if head_n != null and _pose_stand.has("Head"):
			var h0: Transform3D = _pose_stand["Head"]
			head_n.position = head_n.position.lerp(h0.origin + Vector3(-0.08, 0.0, -0.02), k)
			head_n.rotation_degrees = head_n.rotation_degrees.lerp(Vector3(0.0, 0.0, -8.0), k)
		if cap_n != null and _pose_stand.has("Cap"):
			var c0: Transform3D = _pose_stand["Cap"]
			cap_n.position = cap_n.position.lerp(c0.origin + Vector3(-0.05, -0.01, -0.02), k)
			cap_n.rotation_degrees = cap_n.rotation_degrees.lerp(Vector3(0.0, 0.0, -8.0), k)
		# Right arm stretched straight out across the empty friend-sized space (+X), flush at shoulder
		if arm_r != null:
			arm_r.position = arm_r.position.lerp(Vector3(0.62, 1.07, -0.05), k)
			arm_r.rotation_degrees = arm_r.rotation_degrees.lerp(Vector3(0.0, 0.0, 85.0), k)
			arm_r.scale = arm_r.scale.lerp(Vector3(1.0, 1.24, 1.0), k)
		# Left arm jaunty on hip
		if arm_l != null:
			arm_l.position = arm_l.position.lerp(Vector3(-0.42, 0.80, -0.04), k)
			arm_l.rotation_degrees = arm_l.rotation_degrees.lerp(Vector3(0.0, 0.0, -22.0), k)
		return
	if sip_t > 0.0:
		sip_t = maxf(0.0, sip_t - delta)
		_social_active = true
		if sip_cup != null:
			sip_cup.visible = sip_t > 0.01
		var ks := 1.0 - exp(-delta * 10.0)
		var arm_r := _mesh_root.get_node_or_null("ArmR") as Node3D
		var head_n := _mesh_root.get_node_or_null("Head") as Node3D
		var cap_n := _mesh_root.get_node_or_null("Cap") as Node3D
		var sip_wave := sin(clampf((1.5 - sip_t) / 1.5, 0.0, 1.0) * PI)
		if arm_r != null:
			# Raise right arm forward & up toward his face holding the ceramic cup
			arm_r.position = arm_r.position.lerp(Vector3(0.18, 1.15 + 0.08 * sip_wave, -0.32), ks)
			arm_r.rotation_degrees = arm_r.rotation_degrees.lerp(Vector3(106.0 + 14.0 * sip_wave, 18.0, 12.0), ks)
		if head_n != null and _pose_stand.has("Head"):
			head_n.rotation_degrees = head_n.rotation_degrees.lerp(Vector3(10.0 * sip_wave, 0.0, 0.0), ks)
		if cap_n != null and _pose_stand.has("Cap"):
			cap_n.rotation_degrees = cap_n.rotation_degrees.lerp(Vector3(10.0 * sip_wave, 0.0, 0.0), ks)
		return
	if sip_cup != null and sip_cup.visible:
		sip_cup.visible = false
	if _wave_t > 0.0:
		_wave_t = maxf(0.0, _wave_t - delta)
		if _wave_t == 0.0:
			watching_bird = false
		_social_active = true
		_face(_wave_target, delta * 1.6)
		var arm_r := _mesh_root.get_node_or_null("ArmR") as Node3D
		if arm_r != null:
			var ang_deg := 148.0 + 24.0 * sin(_wave_t * 11.5)
			var rad := deg_to_rad(ang_deg)
			arm_r.position = Vector3(0.32 + sin(rad) * 0.36, 1.12 - cos(rad) * 0.36, -0.06)
			arm_r.rotation_degrees = Vector3(0.0, 0.0, ang_deg)
		return
	# Two-handed chain/lever grip pose while actively holding a Workable (#10)
	if state == State.JOB and job in ["hold", "bridge", "bell"] and is_instance_valid(job_target) and job_step >= 1:
		_social_active = true
		var kh := 1.0 - exp(-delta * 10.0)
		var arm_l := _mesh_root.get_node_or_null("ArmL") as Node3D
		var arm_r := _mesh_root.get_node_or_null("ArmR") as Node3D
		var torso := _mesh_root.get_node_or_null("Torso") as Node3D
		if arm_l != null:
			arm_l.position = arm_l.position.lerp(Vector3(-0.22, 1.24, -0.35), kh)
			arm_l.rotation_degrees = arm_l.rotation_degrees.lerp(Vector3(114.0, -14.0, 0.0), kh)
		if arm_r != null:
			arm_r.position = arm_r.position.lerp(Vector3(0.22, 1.20, -0.35), kh)
			arm_r.rotation_degrees = arm_r.rotation_degrees.lerp(Vector3(108.0, 14.0, 0.0), kh)
		if torso != null and _pose_stand.has("Torso"):
			var t0: Transform3D = _pose_stand["Torso"]
			torso.position = torso.position.lerp(t0.origin + Vector3(0.0, 0.0, 0.03), kh)
			torso.rotation_degrees = torso.rotation_degrees.lerp(Vector3(-6.0, 0.0, 0.0), kh)
		return
	if _social_active:
		var k2 := 1.0 - exp(-delta * 10.0)
		_mesh_root.position = _mesh_root.position.lerp(Vector3.ZERO, k2)
		var done := _mesh_root.position.length() < 0.01
		for m in _mesh_root.get_children():
			var nd := m as Node3D
			if _pose_stand.has(nd.name):
				var t0: Transform3D = _pose_stand[nd.name]
				nd.transform = nd.transform.interpolate_with(t0, k2)
				if nd.position.distance_to(t0.origin) > 0.01:
					done = false
		if done:
			_mesh_root.position = Vector3.ZERO
			for m in _mesh_root.get_children():
				var nd := m as Node3D
				if _pose_stand.has(nd.name):
					nd.transform = _pose_stand[nd.name]
			_social_active = false


# --- holding things (the Carryable interface, like a player's) --------------------

func pick_up(item: Carryable) -> void:
	if held != null or not item.holders.is_empty():
		return
	held = item
	item.grab(self)
	Sfx.play3d("pickup", item.global_position, -6.0)


func drop_held() -> void:
	if held == null:
		return
	var it := held
	held = null
	pouring = false
	it.pouring = false
	it.release(self)
	Sfx.play3d("drop", it.global_position, -8.0)


## Onto a rack slot out of his hands (let go properly first, or the item
## still counts him as holding it and nobody can pick it up again).
func _stow(item: Carryable, slot: Node3D) -> void:
	if held == item:
		held = null
		pouring = false
		item.pouring = false
		item.release(self)
	item.stow(slot)
	Sfx.play3d("drop", item.global_position, -8.0)


func hold_point(item: Carryable) -> Vector3:
	if pouring and item.pouring:
		return _pour_to + Vector3.UP * 0.25
	var b := Basis(Vector3.UP, yaw)
	if item.two_handed:
		return global_position + b * Vector3(0, 0.9, -1.0)
	return global_position + b * Vector3(0.36, lerpf(1.05, 0.8, item.heaviness()), -0.55)


# --- walking ------------------------------------------------------------------------

## Walk towards `goal` (round things in the way). True once within `arrive`.
func _walk_to(goal: Vector3, speed: float, arrive: float, delta: float) -> bool:
	# a place reached only one way (the village jetty, Creature.funnels): to
	# its entry first. His short planner otherwise settled in the shallows
	# outside the jetty's railing, against the sea wall (the F3 sheet walk).
	for f in Creature.funnels:
		var box: AABB = f["box"]
		var entry: Vector3 = f["entry"]
		# the entry is inside the box too: walking to it is the plain walk
		# on it means on its deck, not just in the box (wider than the deck:
		# he'd stand on the sand or in the water outside the railing "inside" it)
		var on_it := false
		for d in f.get("deck", [box]):
			on_it = on_it or (d as AABB).has_point(global_position)
		var to_entry := Vector2(entry.x - global_position.x, entry.z - global_position.z).length()
		if box.has_point(goal) and not on_it and goal.distance_to(entry) > 0.5:
			if to_entry > 1.0:
				_walk_to(entry, speed, 0.8, delta)
				return false
		# and off it the same way: back along the deck to its mouth first
		# (heading for someone on the beach he planned into the railing and
		# was stuck till "Found a way round!", the F3 walk)
		elif on_it and not box.has_point(goal) and to_entry > 1.0:
			_walk_to(entry, speed, 0.8, delta)
			return false
	walk_goal = [goal, arrive, Engine.get_physics_frames()]
	var to := goal - global_position
	to.y = 0.0
	if to.length() <= arrive:
		_path = PackedVector3Array()
		_move(Vector3.ZERO, delta)
		_stuck_t = 0.0
		_force_grid = false
		return true
	if _path_goal.distance_to(goal) > 1.5:
		_force_grid = false          # somewhere new
	if _path.is_empty() or _path_goal.distance_to(goal) > 1.5:
		_plan(goal)
	var aim := goal
	if not _path.is_empty():
		# skip ahead to the furthest point in plain view
		while not _force_grid and _path_i < _path.size() - 1 and _clear(global_position, _path[_path_i + 1]):
			_path_i += 1
		aim = _path[_path_i]
		var d := aim - global_position
		d.y = 0.0
		if d.length() < 0.6 and _path_i < _path.size() - 1:
			_path_i += 1
			aim = _path[_path_i]
		elif d.length() < 0.6 and _path_partial:
			_plan(goal)                  # the end of a part-way path: on from here
			if not _path.is_empty():
				aim = _path[0]
	var dir := aim - global_position
	dir.y = 0.0
	_face(global_position + dir, delta)
	_move(dir.normalized() * speed if dir.length() > 0.05 else Vector3.ZERO, delta)
	# stuck: jump once, plan again; still stuck: give up on it
	_stuck_t += delta
	if _stuck_t > 1.2:
		if global_position.distance_to(_stuck_mark) < 0.3:
			if not _jumped and is_on_floor():
				velocity.y = JUMP
				_jumped = true
				_path = PackedVector3Array()
				_cells.clear()
				_force_grid = true
			else:
				_stuck_long(goal)
		else:
			_jumped = false
		_stuck_mark = global_position
		_stuck_t = 0.0
	return false


## test read-out only (v8 MoverWatch, 2026-12-01): [the goal _walk_to walks to after the funnel, arrive,
## physics frame]; written here, read by the tests, never read by the game
var walk_goal: Array = []
var _stuck_count := 0
var _excuse_ms := -99999
## Stuck once on the way to this goal: plan round on the grid from now on.
## The straight-line check can't see a thing he's already touching (a ray
## that starts inside a collider doesn't hit it: the tilted boat, E6).
var _force_grid := false

func _stuck_long(goal: Vector3) -> void:
	# someone's standing in his way: he asks, and waits (never gives up on it)
	var p := _nearest_player()
	if p != null and p.global_position.distance_to(global_position) < 2.0:   # a doorway: 1.4 let him give up as you came in (F3)
		_stuck_count = 0
		if GameClock.ms() - _excuse_ms > 5000:
			_excuse_ms = GameClock.ms()
			say("Excuse me!")
		return
	_stuck_count += 1
	_path = PackedVector3Array()
	_cells.clear()
	if _stuck_count < 4:
		return
	_stuck_count = 0
	_jumped = false
	if state == State.FOLLOW and leader != null:
		# never lost for good: he turns up a few steps behind you
		var back := leader.global_transform.basis.z
		back.y = 0.0
		var at := leader.global_position + back.normalized() * 2.5
		at.y = Landscape.ground(at.x, at.z) + 0.2
		global_position = at
		reset_physics_interpolation()
		say("Found a way round!")
		return
	if state == State.JOB:
		_job_failed("I can't get there.")
	elif state == State.GO:
		state = State.WAIT
		if plan_running and plan_active:
			_block_plan("I can't get any closer than this.")
		else:
			say("I can't get any closer than this.")
	elif state == State.ACT:
		_cancel_act(true)
	var _g := goal


func _move(dir: Vector3, delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	var accel := 12.0 if is_on_floor() else 5.0
	_plan_vel = _plan_vel.move_toward(Vector2(dir.x, dir.z), accel * delta * 6.0)
	velocity.x = _plan_vel.x
	velocity.z = _plan_vel.y
	move_and_slide()
	rotation.y = yaw
	# walking into loose things nudges them, as for the players
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var rb := hit.get_collider() as RigidBody3D
		if rb != null and not rb.freeze and rb != held and not rb is VehicleBody3D:
			var push := -hit.get_normal()
			push.y = 0.0
			rb.apply_central_impulse(push.normalized() * 55.0 * delta)
	var planar := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and planar > 0.8:
		_step_phase += delta * planar * 0.55
		if _step_phase >= 1.0:
			_step_phase -= 1.0
			Sfx.play3d("step_grass", global_position, -12.0 + minf(planar, 6.0))
			Hearing.emit(global_position, Hearing.WALK_STEP if planar < WALK + 0.5 else Hearing.SPRINT_STEP, "step")
	# the safety net: never under the ground
	var g := Landscape.ground(global_position.x, global_position.z)
	if global_position.y < g - 3.0:
		global_position.y = g + 0.5
		velocity = Vector3.ZERO
		reset_physics_interpolation()


func _face(at: Vector3, delta: float) -> void:
	var d := at - global_position
	if Vector2(d.x, d.z).length() < 0.05:
		return
	yaw = lerp_angle(yaw, atan2(-d.x, -d.z), 1.0 - exp(-delta * 9.0))
	rotation.y = yaw


func _flat_dist(p: Vector3) -> float:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length()


## A clear walk from a to b: rays at knee and chest height, and at the sides.
func _clear(a: Vector3, b: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var dir := b - a
	dir.y = 0.0
	if dir.length() < 0.01:
		return true
	var side := Vector3(-dir.z, 0, dir.x).normalized() * 0.3
	var ex: Array[RID] = [get_rid()]
	if held != null:
		ex.append(held.get_rid())
	for off in [Vector3(0, 0.45, 0), Vector3(0, 1.3, 0), side + Vector3(0, 0.8, 0), -side + Vector3(0, 0.8, 0)]:
		var from: Vector3 = a + off
		var to: Vector3 = Vector3(b.x, a.y, b.z) + off
		var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 8 | 64, ex)     # 64: the world edge (the sea wall) too
		if not space.intersect_ray(q).is_empty():
			return false
	return true


## A path round what's in the way: A* on a 1 m grid near him (cells tested
## against the world as he reaches them), then walked point to point.
func _plan(goal: Vector3) -> void:
	_path_goal = goal
	_path_i = 0
	if not _force_grid and _clear(global_position, goal):
		_path = PackedVector3Array([goal])
		return
	# a far goal: the search only covers PATH_RADIUS round the midpoint, so with
	# the van 140 m off he wasn't even inside it and got no path at all (stuck
	# in the net shed with the light can, the F3 watched run). Plan part of the
	# way, towards it; at the end of that, plan again.
	var target := goal
	var flat := Vector2(goal.x - global_position.x, goal.z - global_position.z)
	var far := flat.length() > PATH_RADIUS * 1.4
	if far:
		var step := flat.normalized() * PATH_RADIUS
		target = global_position + Vector3(step.x, 0.0, step.y)
	var start := _cell(global_position)
	var end := _cell(target)
	var centre := (global_position + target) * 0.5
	var came := {start: start}
	var cost := {start: 0.0}
	var heap: Array = [[0.0, start]]
	var found := false
	var expanded := 0
	var best := start
	var best_h := INF
	while not heap.is_empty() and expanded < 2500:
		var cur: Vector2i = _heap_pop(heap)[1]
		expanded += 1
		var h0 := Vector2(cur - end).length()
		if h0 < best_h:
			best_h = h0
			best = cur
		if cur == end:
			found = true
			break
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				if dx == 0 and dz == 0:
					continue
				var nb := cur + Vector2i(dx, dz)
				var wc := _world(nb)
				if Vector2(wc.x - centre.x, wc.z - centre.z).length() > PATH_RADIUS:
					continue
				if nb != end and _blocked(nb):
					continue
				if dx != 0 and dz != 0 and (_blocked(cur + Vector2i(dx, 0)) or _blocked(cur + Vector2i(0, dz))):
					continue      # no squeezing past a corner
				var c: float = cost[cur] + (1.414 if dx != 0 and dz != 0 else 1.0)
				if not cost.has(nb) or c < cost[nb]:
					cost[nb] = c
					came[nb] = cur
					_heap_push(heap, [c + Vector2(nb - end).length(), nb])
	var last := end if found else best
	var pts := PackedVector3Array()
	var k := last
	while k != start:
		pts.append(_world(k))
		k = came[k]
	pts.reverse()
	if found and not far:
		pts.append(goal)
	_path = pts
	_path_partial = far or not found


func _cell(p: Vector3) -> Vector2i:
	return Vector2i(int(floor(p.x / CELL)), int(floor(p.z / CELL)))


func _world(c: Vector2i) -> Vector3:
	var x := (c.x + 0.5) * CELL
	var z := (c.y + 0.5) * CELL
	return Vector3(x, Landscape.ground(x, z), z)


func _blocked(c: Vector2i) -> bool:
	if _cells.has(c):
		return _cells[c]
	var at := _world(c)
	var sh := CylinderShape3D.new()
	sh.radius = 0.4
	sh.height = 1.1
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sh
	q.transform = Transform3D(Basis(), at + Vector3.UP * 1.0)
	q.collision_mask = 1 | 8 | 64      # the world edge too: he planned round the jetty through the sea wall
	q.exclude = [get_rid()]
	var b := not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
	_cells[c] = b
	return b


static func _heap_push(h: Array, e: Array) -> void:
	h.append(e)
	var i := h.size() - 1
	while i > 0:
		var p := (i - 1) / 2
		if float(h[p][0]) <= float(h[i][0]):
			break
		var t = h[p]
		h[p] = h[i]
		h[i] = t
		i = p


static func _heap_pop(h: Array) -> Array:
	var top: Array = h[0]
	var last: Array = h.pop_back()
	if not h.is_empty():
		h[0] = last
		var i := 0
		while true:
			var l := i * 2 + 1
			var r := l + 1
			var m := i
			if l < h.size() and float(h[l][0]) < float(h[m][0]):
				m = l
			if r < h.size() and float(h[r][0]) < float(h[m][0]):
				m = r
			if m == i:
				break
			var t = h[m]
			h[m] = h[i]
			h[i] = t
			i = m
	return top


# --- random acts ---------------------------------------------------------------------

## [id, good, the line 3 s before, what he says as it starts]
const ACTS := [
	["find_can", true, "Wait... I think I know something.", "My friend knew it was here!"],
	["spot_creature", true, "Hold on...", "Someone's watching us. There."],
	["hold_door", true, "Oh, let me help.", "I'll get that for you."],
	["fix_tyre", true, "I can fix that!", "Leave the wheel to me."],
	["wander", false, "Ooh, what's that over there?", "Hang on, I want to show my friend something."],
	["honk", false, "What does this button do?", "Beep beep!"],
	["headlights", false, "Isn't it dark?", "Let's have some light!"],
	["tarp_off", false, "The poor van can't breathe under that.", "There. Let it breathe a bit."],
	["drop_it", false, "This is heavier than it looks...", "Oops. Slippery."],
]


## Somewhere a random act must never happen (a timed puzzle step): any node
## in the "naresh_calm" group, with a "radius" meta, round him or a player.
func _in_calm_zone() -> bool:
	for z in get_tree().get_nodes_in_group("naresh_calm"):
		var c := (z as Node3D).global_position
		var r := float(z.get_meta("radius", 8.0))
		if Vector2(c.x - global_position.x, c.z - global_position.z).length() < r:
			return true
		for n in get_tree().get_nodes_in_group("player"):
			var p := (n as Node3D).global_position
			if Vector2(c.x - p.x, c.z - p.z).length() < r:
				return true
	return false


func _random_acts(delta: float) -> void:
	# Here the quay provides its own idle acts. Never abandon an explicit wait.
	if harbour != null and planning_enabled and not Plant.on("harbour_random_act"):
		return
	if not acts_on or state in [State.TAKEN, State.KNOCKED] or state == State.ACT:
		return
	if _tele_t > 0.0:
		_tele_t -= delta
		if _tele_t <= 0.0:
			_start_act()
		return
	act_t -= delta
	if act_t > 0.0:
		return
	# never in a timed puzzle step: a calm zone, or a crank / lever / door
	# he was told to hold or work (one let go of the mast's dish 2 mid-turn,
	# 2026-10-14; the world has no calm zones)
	if _in_calm_zone() or (state == State.JOB and job in ["hold", "work", "salt", "bridge", "bell", "gallery_exit"]):
		act_t = RETRY_ACT
		return
	var pick := _choose_act()
	if pick.is_empty():
		act_t = RETRY_ACT
		return
	act = pick[0]
	act_good = pick[1]
	_tele_t = TELEGRAPH
	acts_log.append({"id": act, "good": act_good, "tele": Time.get_ticks_msec(), "start": -1, "tele_f": Engine.get_physics_frames(), "start_f": -1})
	say(pick[2])


## An act that fits right now, roughly half good and half bad.
func _choose_act() -> Array:
	var good: Array = []
	var bad: Array = []
	for a in ACTS:
		if _act_possible(a[0]):
			(good if a[1] else bad).append(a)
	var from: Array = bad if _last_good else good
	if from.is_empty():
		from = good if not good.is_empty() else bad
	if from.is_empty():
		return []
	return from[randi() % from.size()]


func _act_possible(id: String) -> bool:
	var v := _the_van()
	var seated := state == State.SEATED
	match id:
		"find_can":
			return not seated and held == null and _hidden_can() != null
		"spot_creature":
			return _creature_near(60.0) != null
		"hold_door":
			return not seated and held == null and _door_to_hold() != null
		"fix_tyre":
			return not seated and v != null and v.tyre_flat and v.linear_velocity.length() < 0.5 \
				and v.global_position.distance_to(global_position) < 30.0
		"wander":
			return not seated and held == null and state != State.JOB and _creature_near(60.0) == null
		"honk":
			return v != null and v.battery > 0.05 and (seated or v.global_position.distance_to(global_position) < 12.0)
		"headlights":
			return v != null and not v.headlights_on and _dark() and (seated or v.global_position.distance_to(global_position) < 12.0)
		"tarp_off":
			return not seated and v != null and v.attack.tarped and v.global_position.distance_to(global_position) < 25.0
		"drop_it":
			return held != null and state == State.JOB and job in ["carry", "store"]
	return false


func _dark() -> bool:
	var m := get_tree().get_first_node_in_group("mood") as Mood
	return m != null and m.light() >= 1


func _hidden_can() -> FuelCan:
	for n in get_tree().get_nodes_in_group("naresh_find"):
		var c := n as FuelCan
		if c != null and c.holders.is_empty() and c.stowed_in == null and c.global_position.distance_to(global_position) < 80.0:
			return c
	return null


func _creature_near(r: float) -> Creature:
	for n in get_tree().get_nodes_in_group("creature"):
		var c := n as Creature
		if c != null and not c.dormant and c.global_position.distance_to(global_position) < r:
			return c
	return null


## A door or shutter a player on foot is standing at, that nobody holds.
func _door_to_hold() -> Workable:
	for n in get_tree().get_nodes_in_group("workable"):
		var w := n as Workable
		if w == null or w.kind != "hold" or w.holding_now():
			continue
		if w.global_position.distance_to(global_position) > 14.0:
			continue
		for pn in get_tree().get_nodes_in_group("player"):
			var p := pn as PlayerRig
			if p.seat == null and p.global_position.distance_to(w.global_position) < 5.0:
				return w
	return null


## Start an act now (dev menu, tests): skips the timer, still announced.
func act_now(id := "") -> bool:
	if state == State.ACT or _tele_t > 0.0 or state in [State.TAKEN, State.KNOCKED]:
		return false
	if id == "":
		var pick := _choose_act()
		if pick.is_empty():
			return false
		id = pick[0]
	for a in ACTS:
		if a[0] == id and _act_possible(id):
			act = id
			act_good = a[1]
			_tele_t = TELEGRAPH
			acts_log.append({"id": act, "good": act_good, "tele": Time.get_ticks_msec(), "start": -1, "tele_f": Engine.get_physics_frames(), "start_f": -1})
			say(a[2])
			return true
	return false


func _start_act() -> void:
	if not _act_possible(act):
		act = ""
		act_t = RETRY_ACT
		return
	for a in ACTS:
		if a[0] == act:
			say(a[3])
	if not acts_log.is_empty():
		acts_log[-1]["start"] = Time.get_ticks_msec()
		acts_log[-1]["start_f"] = Engine.get_physics_frames()   # game time (headless runs faster than the clock)
	_last_good = act_good
	_act_data = {"prev_state": state, "prev_leader": leader, "t": 0.0}
	var v := _the_van()
	match act:
		"honk":
			v.attack.honk_for(1.4)
			_act_over()
		"headlights":
			v.set_headlights(true)
			_act_over()
		"drop_it":
			var it := held
			_snags = SNAG_RETRIES          # on purpose: it stays where it falls
			drop_held()
			if it != null:
				it.linear_velocity = Vector3.UP * 1.5
				it._thrown = true      # it lands loudly
			_act_over()
		"spot_creature":
			var c := _creature_near(60.0)
			var who := leader if leader != null else _nearest_player()
			if c != null and who != null:
				TagMarker.place(who, c.global_position + Vector3.UP * 2.0, c)
			_act_over()
		_:
			if state == State.JOB:
				_end_job()
			state = State.ACT
			if act == "wander":
				_act_data["to"] = _wander_spot()
			elif act == "find_can":
				_act_data["can"] = _hidden_can()
			elif act == "hold_door":
				_act_data["door"] = _door_to_hold()
	act_t = randf_range(act_gap.x, act_gap.y)


## An act that finished at once: whatever he was doing carries on.
func _act_over() -> void:
	act = ""


func _cancel_act(say_it: bool) -> void:
	_tele_t = 0.0
	if state == State.ACT:
		if _act_data.has("door") and is_instance_valid(_act_data["door"]):
			(_act_data["door"] as Workable).release_by(self)
		if held != null:
			drop_held()
		state = State.FOLLOW if _act_data.get("prev_leader") != null else State.IDLE
		leader = _act_data.get("prev_leader")
		if say_it:
			say("Never mind.")
	act = ""


func _act_back(line: String) -> void:
	if line != "":
		say(line)
	var prev: PlayerRig = _act_data.get("prev_leader")
	act = ""
	_act_data.clear()
	leader = prev
	state = State.FOLLOW if prev != null else State.IDLE


func _do_act(delta: float) -> void:
	_act_data["t"] = float(_act_data.get("t", 0.0)) + delta
	var t: float = _act_data["t"]
	var with: PlayerRig = _act_data.get("prev_leader")
	if with != null and is_instance_valid(with) and with.seat != null and held == null:
		_act_back("Wait for me!")
		return
	match act:
		"wander":
			var to: Vector3 = _act_data["to"]
			if t > 45.0 or (_walk_to(to, WALK, 1.0, delta) and t > 30.0):
				_act_back("OK, OK, coming!")
			elif _flat_dist(to) <= 1.0:
				_act_data["there"] = true
				_move(Vector3.ZERO, delta)
		"find_can":
			var can: FuelCan = _act_data.get("can")
			if can == null or not is_instance_valid(can):
				_act_back("")
				return
			if held != can:
				if _fetch(can, delta) < 0:
					_act_back("Oh, you found it too.")
				return
			var v := _the_van()
			var who: PlayerRig = _act_data.get("prev_leader")
			if who == null:
				who = _nearest_player()
			var at := v.rack_stand() if v != null else (who.global_position if who != null else global_position)
			if _walk_to(at, WALK, 0.9 if v != null else 1.7, delta):
				var slot := v.free_slot_for(can) if v != null else null
				if slot != null:
					_stow(can, slot)
				else:
					drop_held()
				can.remove_from_group("naresh_find")
				_act_back("A fuel can! Don't ask me how I knew.")
		"hold_door":
			var w: Workable = _act_data.get("door")
			if w == null or t > 25.0:
				if w != null:
					w.release_by(self)
				_act_back("My arms are tired.")
				return
			if _flat_dist(w.stand_point()) > 0.7:
				_walk_to(w.stand_point(), JOG, 0.6, delta)
			else:
				_face(w.global_position, delta)
				_move(Vector3.ZERO, delta)
				w.work_by(self, delta)
		"fix_tyre":
			var v := _the_van()
			if v == null or not v.tyre_flat:
				_act_back("")
				return
			var at := v.global_transform * Vector3(-2.2, -0.6, -Camper.WHEELBASE)
			if _flat_dist(at) > 0.8:
				_walk_to(at, WALK, 0.7, delta)
				_act_data["work"] = 0.0
			else:
				_face(v.global_position, delta)
				_move(Vector3.ZERO, delta)
				_act_data["work"] = float(_act_data.get("work", 0.0)) + delta
				if int(_act_data["work"] * 2.0) % 3 == 0 and fmod(float(_act_data["work"]), 0.5) < delta:
					Sfx.play3d("hit_metal", at + Vector3.UP * 0.5, -10.0)
				if float(_act_data["work"]) > 20.0:
					v.naresh_fix_tyre()
					_act_back("Fixed it! Sort of. Don't go too fast.")
		"tarp_off":
			var v := _the_van()
			if v == null or not v.attack.tarped:
				_act_back("")
				return
			if _walk_to(v.global_transform * Vector3(0, -0.6, 4.4), WALK, 0.9, delta):
				v.attack.set_tarp(false)
				Hearing.emit(v.global_position, Hearing.DOOR, "tarp")
				_act_back("There. Let it breathe a bit.")
		_:
			_act_back("")


## Somewhere 45-70 m off in the open, away from the players.
func _wander_spot() -> Vector3:
	var best := global_position
	var best_score := -INF
	for k in 12:
		var a := randf() * TAU
		var d := randf_range(45.0, 70.0)
		var at := global_position + Vector3(cos(a), 0, sin(a)) * d
		at.y = Landscape.ground(at.x, at.z)
		if Landscape.EXTENT > 0.0 and (absf(at.x) > Landscape.EXTENT * 0.5 - 30.0 or absf(at.z) > Landscape.EXTENT * 0.5 - 30.0):
			continue
		var score := 0.0
		for n in get_tree().get_nodes_in_group("player"):
			score += minf((n as Node3D).global_position.distance_to(at), 80.0)
		if _clear(global_position, at):
			score += 40.0
		if score > best_score:
			best_score = score
			best = at
	return best


func _nearest_player() -> PlayerRig:
	var best: PlayerRig = null
	for n in get_tree().get_nodes_in_group("player"):
		var p := n as PlayerRig
		if best == null or p.global_position.distance_to(global_position) < best.global_position.distance_to(global_position):
			best = p
	return best


# --- cans --------------------------------------------------------------------------

## A can on the van's rack: with fuel in it (or an empty one if `empty`).
func _rack_can(v: Camper, empty: bool) -> FuelCan:
	for s in v.storage_slots:
		var it := v.stowed_item(s) as FuelCan
		if it != null and (it.litres <= 0.05) == empty:
			return it
	return null


## The empty can he'll mistake for the full one: on the rack or near the van.
func _empty_can_near(v: Camper, not_this: FuelCan) -> FuelCan:
	var c := _rack_can(v, true)
	if c != null and c != not_this:
		return c
	for n in get_tree().get_nodes_in_group("carryable"):
		var f := n as FuelCan
		if f != null and f != not_this and f.litres <= 0.05 and f.holders.is_empty() and f.global_position.distance_to(v.global_position) < 12.0:
			return f
	return null


# --- being taken ---------------------------------------------------------------------

const SIGNAL_DECK := "the signal tower past the axle works"
var riding_basket := false

## Nobody within 12 m (DESIGN.md 7): only then can a creature take him.
func alone() -> bool:
	for n in get_tree().get_nodes_in_group("player"):
		if (n as Node3D).global_position.distance_to(global_position) < ALONE:
			return false
	return true


func can_be_taken() -> bool:
	return state not in [State.TAKEN, State.SEATED, State.KNOCKED] and alone()


## A creature takes him: a wisp of smoke, and he's left somewhere high and
## far off (200-400 m), where he waits and shouts until someone fetches him.
func take(by: Node3D = null) -> void:
	if not can_be_taken():
		return
	bird_walk = 0.0
	_cancel_act(false)
	_end_job()
	var from := global_position
	var root := get_tree().get_first_node_in_group("world_root")
	if root != null:
		var puff := Taken.smoke(28, 1.6, 0.9)
		puff.direction = Vector3.UP
		puff.spread = 35.0
		puff.initial_velocity_min = 1.0
		puff.initial_velocity_max = 2.6
		puff.one_shot = true
		root.add_child(puff)
		puff.global_position = from + Vector3.UP
		puff.emitting = true
		puff.finished.connect(puff.queue_free)
	Sfx.play3d("whoosh", from + Vector3.UP, 4.0)
	var drop := _choose_drop(from)
	var at: Vector3 = drop["pos"]
	taken_near = drop["near"]
	if taken_near == SIGNAL_DECK:
		if plan_active or plan_running:
			_block_plan("I lost my place!")
		riding_basket = false
		_wave_t = 3.0
		_wave_target = at + Vector3.BACK * 5
		say("Up here! Past the axle works, above the basket!", true)
	leader = null
	state = State.TAKEN
	global_position = at + Vector3.UP * 0.2
	velocity = Vector3.ZERO
	_plan_vel = Vector2.ZERO
	var back := from - at
	if Vector2(back.x, back.z).length() > 1.0:
		yaw = atan2(-back.x, -back.z)
		rotation.y = yaw
	reset_physics_interpolation()
	_shout_t = 2.0
	if taken_near == SIGNAL_DECK:
		_shout_t = SHOUT_EVERY
		yaw = PI
		rotation.y = yaw
	var _b := by


## The builder's naresh_drops (high places, 200-400 m off), else its drop points.
func _choose_drop(from: Vector3) -> Dictionary:
	if harbour != null and harbour.to_local(from).length() < 110.0:
		return {"pos": harbour.get_node("PersonnelBasket").drop_point(), "near": SIGNAL_DECK}
	var boot := get_tree().current_scene
	var b = boot.get("builder") if boot != null else null
	var pts: Array = []
	if b != null:
		pts = b.naresh_drops if not b.naresh_drops.is_empty() else b.drop_points
	var best := {}
	var best_d := INF
	for d in pts:
		var dist := (d["pos"] as Vector3).distance_to(from)
		if dist >= 200.0 and dist <= 400.0 and dist < best_d:
			best = d
			best_d = dist
	if best.is_empty():
		for d in pts:
			var dist := (d["pos"] as Vector3).distance_to(from)
			if best.is_empty() or absf(dist - 300.0) < absf((best["pos"] as Vector3).distance_to(from) - 300.0):
				best = d
	if best.is_empty():
		return {"pos": from, "near": "here"}
	return best


func _taken_wait(delta: float) -> void:
	if harbour != null and taken_near == SIGNAL_DECK and not Plant.on("harbour_skip_basket"):
		_wait_for_basket(delta)
		return
	_move(Vector3.ZERO, delta)
	_shout_t -= delta
	if _shout_t <= 0.0:
		_shout_t = SHOUT_EVERY
		say("Over here! By %s! My friend's with me, don't worry." % taken_near, true)
		Sfx.play3d("whoosh", global_position + Vector3.UP * 2.0, -12.0)
	var p := _nearest_player()
	if p != null and p.global_position.distance_to(global_position) < FETCH:
		# down he climbs, to your side
		var side := p.global_transform.basis.x
		side.y = 0.0
		var at := p.global_position + side.normalized() * 1.6
		at.y = maxf(p.global_position.y, Landscape.ground(at.x, at.z)) + 0.2
		global_position = at
		reset_physics_interpolation()
		leader = p
		state = State.FOLLOW
		say("There you are! How did I get up there?")


## Keep TAKEN until both feet are back on the quay. Approaching underneath
## must not trigger the normal short-range rescue through the platform.
func _wait_for_basket(delta: float) -> void:
	var basket := harbour.get_node("PersonnelBasket") as Node3D
	var riders: Array = basket.riders()
	if not riding_basket:
		_move(Vector3.ZERO, delta)
		_shout_t -= delta
		if _shout_t <= 0:
			_shout_t = SHOUT_EVERY
			_wave_t = 2.4
			_wave_target = basket.global_position
			say("I'm on the signal tower! My friend says don't look down.", true)
		if riders.is_empty() or not basket.at_top():
			return
		_wave_t = 0
		riding_basket = true
		velocity = Vector3.ZERO
		_plan_vel = Vector2.ZERO
		say("Room for one more?", true, 2.5)
	var spot: Vector3 = basket.onboard_point()
	if basket.at_bottom():
		spot = basket.exit_point()
	global_position = global_position.move_toward(spot, 3.5 * delta)
	if basket.at_bottom() and global_position.is_equal_approx(spot):
		riding_basket = false
		taken_near = ""
		leader = riders.front() if not riders.is_empty() else _nearest_player()
		state = State.FOLLOW
		harbour.get_node("HarbourLife").back_on_quay(self)
		say("Thanks. Solid ground feels good.", true)


# --- hit by the van ------------------------------------------------------------------

func knock(impulse: Vector3, v: PhysicsBody3D = null) -> void:
	if state in [State.SEATED, State.KNOCKED, State.TAKEN]:
		return
	_cancel_act(false)
	_end_job()
	if v != null:
		_knock_van = v
		add_collision_exception_with(v)
	velocity = impulse
	_plan_vel = Vector2.ZERO
	knocked_t = clampf(0.9 + impulse.length() * 0.12, 1.2, 4.0)
	_act_data["knock_prev"] = leader
	state = State.KNOCKED
	Sfx.play3d("hit_soft", global_position + Vector3.UP, 4.0)
	PlayerRig._dust_puff(global_position + Vector3.UP * 0.6, impulse.length())


func _knocked(delta: float) -> void:
	knocked_t -= delta
	velocity.y -= GRAVITY * delta
	if is_on_floor():
		var h := Vector2(velocity.x, velocity.z).move_toward(Vector2.ZERO, 16.0 * delta)
		velocity.x = h.x
		velocity.z = h.y
	move_and_slide()
	_mesh_root.rotation = Vector3(-PI * 0.5, 0, 0)
	if knocked_t <= 0.0 and is_on_floor():
		_mesh_root.rotation = Vector3.ZERO
		leader = _act_data.get("knock_prev")
		_act_data.erase("knock_prev")
		state = State.FOLLOW if leader != null else State.IDLE
		say("Ow! I'm fine! My friend says you drive like my mum.")


# --- saving ----------------------------------------------------------------------------

func save_state() -> Dictionary:
	return {
		"pos": [global_position.x, global_position.y, global_position.z],
		"yaw": yaw,
		"state": State.keys()[state],
		"leader": leader.index if leader != null else -1,
		"seated": state == State.SEATED,
		"act_t": act_t,
		"bird_walk": bird_walk, "bird_after_work": bird_after_work,
		"rail_cooldown": rail_cooldown,
		"taken_near": taken_near,
		"riding_basket": riding_basket,
		"mistake": refuel_mistake,
	}


## Back as saved. A load never loses him: somewhere bad (under the map, in the
## sea) puts him on the van's bench.
func load_state(d: Dictionary, players: Array, camper: Camper) -> void:
	rail_cooldown = d.get("rail_cooldown", -1.0)
	bird_after_work = d.get("bird_after_work", false)
	bird_walk = d.get("bird_walk", 0.0) if harbour != null else 0.0
	if harbour != null:
		_close_plan()
		plan_template.clear()
	_end_job()
	_cancel_act(false)
	if van != null:
		_get_out()
	var a: Array = d.get("pos", [0, 0, 0])
	var at := Vector3(float(a[0]), float(a[1]), float(a[2]))
	var li := int(d.get("leader", -1))
	leader = players[li] if li >= 0 and li < players.size() else null
	act_t = float(d.get("act_t", act_t))
	refuel_mistake = bool(d.get("mistake", false))
	var st := String(d.get("state", "IDLE"))
	riding_basket = d.get("riding_basket", false)
	var bad := at.y < Landscape.ground(at.x, at.z) - 3.0 or Landscape.coast_inland(at.x, at.z) < -15.0
	# The concrete quays extend beyond the original coastline.
	if harbour != null:
		var local := harbour.to_local(at)
		if local.x >= 4 and local.x <= 104 and absf(local.z) >= 15 and absf(local.z) <= 35 and local.y >= -0.1:
			bad = false
	if (bool(d.get("seated", false)) or bad) and camper != null:
		_sit(camper)
		return
	global_position = at
	yaw = float(d.get("yaw", 0.0))
	rotation.y = yaw
	reset_physics_interpolation()
	if st == "TAKEN":
		taken_near = String(d.get("taken_near", "here"))
		state = State.TAKEN
		_shout_t = 3.0
	elif leader != null:
		state = State.FOLLOW
	elif st == "WAIT" or st == "GO" or st == "JOB":
		state = State.WAIT
	else:
		state = State.IDLE


## Spawns him into the world (dev menu, gyms, the fifth rose).
static func spawn(root: Node, at: Vector3, facing := 0.0) -> Naresh:
	var n := Naresh.new()
	n.name = "Naresh"
	root.add_child(n)
	n.global_position = at
	n.yaw = facing
	n.rotation.y = facing
	n.reset_physics_interpolation()
	return n
