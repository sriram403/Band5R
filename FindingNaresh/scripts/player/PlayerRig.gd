class_name PlayerRig
extends CharacterBody3D

## First-person player. One instance per local player.
##
## The camera does NOT live under this node: each player renders into its own
## SubViewport, so the split-screen shell owns the Camera3D and this script
## drives its transform every frame from the head marker.

signal prompt_changed(text: String)
signal message(text: String, seconds: float)   ## a note, board or story line to read
signal speech(who: String, text: String, seconds: float)   ## someone talking (Naresh)
signal messages_cleared                        ## hide the note and speech on screen

const WALK := 4.3
const SPRINT := 7.6
const CROUCH := 2.1
const ACCEL_GROUND := 12.0
## Enough air control that a standing jump carries you onto a crate you are
## pressed against; with 2.5 you had to back off and take a run-up every time.
const ACCEL_AIR := 7.0
const JUMP_VELOCITY := 4.7
const GRAVITY := 22.0
const STAND_HEIGHT := 1.72
const CROUCH_HEIGHT := 1.05
const INTERACT_RANGE := 3.2
const SEAT_YAW_LIMIT := deg_to_rad(125.0)
const PITCH_LIMIT := deg_to_rad(85.0)
const SEATED_EYE := 0.62
const SEATED_PITCH := deg_to_rad(-5.0)   ## settle slightly down the road, not at the roof
const EXIT_MAX_SPEED := 2.5              ## m/s; the doors stay shut above a crawl
const BINOCULAR_ZOOM := 4.0              ## magnification when first raised
## The wheel / pad RB-LB steps the binoculars between these, like a real
## zoom pair (the user, 2026-10-14: realistic, not 12x).
const ZOOM_MIN := 2.0
const ZOOM_MAX := 8.0
## Above this the view sways with your breathing and pulse; crouching or
## resting on a rail (group "binocular_rest") steadies it.
const SWAY_FROM := 5.0
const SWAY_RAD := 0.0045                 ## the sway's size at ZOOM_MAX, standing free

var index := 0
var dev: InputDevice
var body_color := Color(0.90, 0.62, 0.24)

var head: Node3D
var flashlight: SpotLight3D
var torch_fit: TorchFit = null         ## the batteries going into the torch, while it is seen
var flashlight_seconds := 600.0       ## one set lasts about ten minutes of use
var beam: MeshInstance3D
var ray: RayCast3D
var _capsule: CapsuleShape3D
var _mesh_root: Node3D
var body: PlayerBody                   ## the figure your partner sees

var cam: Camera3D                      ## injected by the split-screen shell
var yaw := 0.0
var pitch := 0.0
var eye_height := STAND_HEIGHT
var crouching := false
var bob_t := 0.0
var bob_offset := Vector3.ZERO
var cam_roll := 0.0

var seat: Node3D = null                ## non-null while seated in the camper
var crane: Node3D = null               ## fixed cab, independent of the camper
var towing: Node3D = null              ## the sledge whose rope or back edge is in these hands (items/Sledge.gd)
var bench: Node3D                      ## shared outdoor bench, keeps on-foot camera and commands
var vehicle = null                     ## Camper reference while seated
var seat_role := ""                    ## "driver" | "passenger"
var _seat_yaw := 0.0

var current_target: Node = null
var prompt_text := ""
var held: Carryable = null             ## item in this player's hands
var paper_map: PaperMap = null         ## injected by this player's HUD
var _map_zoom_held := 0.0
var thought := ""
var thought_key := ""
var thought_t := 0.0
var thought_while := Callable()          ## it goes at once when this is no longer true
var map_open := false
const MAP_LOOK_M := 4.0                ## your partner this near: you can look at the map in their hands
var _map_sheet: Node3D = null          ## the open map in my hands, as the others see it
var _map_vp: SubViewport = null
var maze_plan: MazePlan = null         ## the barn maze's plan (round 3), injected by the HUD
var plan_open := false
var _plan_t := 0.0                     ## s since the plan was opened
var _plan_vel := Vector2.ZERO          ## intended horizontal velocity (see _walk)
var journal_open := false              ## reading the van's travel journal
var phone_open := false                ## handset open (messages / photo zoom / camera / gallery)
var phone_mode := "messages"           ## "home" | "chats" (the list) | "messages" (one chat) | "write" (a text to the partner) | "van" | "zoom" | "camera" | "gallery"
var phone_pick := 0                    ## the marked app (home) or door (van page)
var phone_scroll := 0                  ## texts scrolled back from the newest in the chat
var phone_older := false               ## there is something older above what the chat shows (PhonePanel sets it)
var phone_contact := ""                ## whose chat is up, or marked in the list ("" = PhonePanel picks)
var phone_draft := ""                  ## the text being written; kept until it is sent
var phone_quick: Array = []            ## the ready words on the write page (phone_pick marks one, -1 = your own line)
var phone_zoom := 1.0                  ## 1.0..3.0 zoom inside Photo Zoom overlay
var phone_battery := 1.0               ## 0..1; starts at 0.16 (4 snaps) for P2 during #8
var photo_gallery: Array[ImageTexture] = []   ## recent snaps (up to 6, newest first)
var gallery_index := 0
var phone_review_tex: Texture2D = null ## side-by-side snap review texture (non-null while showing)
var phone_review_t := 0.0              ## s left before side-by-side auto-dismisses
var phone_charging := false            ## plugged into the van dashboard charger
var phone_charge_left := 0.0           ## s remaining on the 10 s van charge
var _charge_van: Node3D = null
var _shutter_cd := 0.0
var _snapping := false
var _dead_beeped := false
var _camera_flash_light: OmniLight3D = null
var _camera_flash_t := 0.0
var flash_dazzle_t := 0.0                ## s left of partner camera flash dazzle (fades over 2.0 s)
var _flash_dazzle_len := 2.0
const FLASH_DAZZLE_S := 2.0
const NARESH_SNAP_LINES := [
	"Hey! Warn me before you flash!",
	"Wait — did I blink? Take another!",
	"Cheese! My friend's making a face right behind me.",
]
static var _naresh_snap_ms := -99999
static var _naresh_snap_idx := 0
const PHONE_SNAP_COST := 0.04
const PHONE_SCREEN_DRAIN := 0.0005
const PHONE_CHARGE_S := 10.0
const PHONE_CHARGE_RANGE := 4.0
const PHONE_CHARGE_TARGET := 0.20
const PHONE_REVIEW_S := 5.0
const PHONE_SHUTTER_CD := 0.6
const PHONE_FLASH_S := 0.22
const PHONE_GALLERY_MAX := 6
var journal_sel := 0
var journal_confirm := false
var journal_note := ""
var journal_page := 0                  ## 0 the save slots, 1 Naresh's notes
var _step_phase := 0.0
var _was_on_floor := true
var _using: Node = null                ## thing being used with the held item while E is held
var force_exit := false            ## request an exit from outside the physics step
var _out_of: Camper = null        ## the van just got out of, passed through for `_out_ticks` more
var _out_ticks := 0
var knocked_t := 0.0                   ## > 0 while tumbling after being hit by the van
var _tumble_spin := 0.0
var _knock_van: PhysicsBody3D = null   ## no collision with it until we are clear of it
var _pose_stand := {}                  ## avatar part name -> standing transform
var has_binoculars := false
var zoom := 1.0                        ## current magnification (eases to zoom_level)
var zoom_level := BINOCULAR_ZOOM       ## where the binoculars are set (kept between raises)
var sway := Vector2.ZERO               ## the binocular sway now (yaw, pitch rad), on the camera only
var _sway_t := 0.0
var _sway_amp := 1.0                   ## eased steadiness: 1 free, ~0.2 crouched / resting
var base_fov := 78.0                   ## the layout's field of view, set by Boot
var taken_grace := 0.0                 ## s left in which no creature can take you
var taken_hold := 0.0                  ## s left frozen while being taken (Taken.gd)
var whiteout := 0.0                    ## 0..1 white over this player's view
const WHITE_FADE := Color(0.97, 0.97, 1.0)
var fade_color := WHITE_FADE           ## the colour `whiteout` fades to (a pit: black)
var _smoke_white_t := 0.0              ## s left of brief smoke whiteout (decays without clobbering Taken)
var _smoke_white_len := 2.0
var whistle_cd := 0.0                  ## s until next whistle call-out
var last_whistle_ms := -1
var whistle_count := 0
const WHISTLE_CD := 1.6
const WHISTLE_HEAR := 32.0
var straw_t := 0.0                     ## s of straw left on your view (out of the maze's drain)
var in_box := false                    ## hiding under the cardboard box
var box: CardboardBox = null           ## the box you are in
var peeking := false                   ## leaning out from cover
var ladder: Ladder = null              ## the ladder you are on
var _climb_h := 0.0
var _climb_since := 0
var peek_offset := Vector3.ZERO        ## head offset while peeking (body space)
var _peek_side := Vector3.ZERO         ## the way you last leaned (kept while it works)
var _box_slot: Node3D
## Covered in sludge (the water works' grey tank): s left. Everything you do
## runs in slow motion (`slow()`), the last few seconds easing back.
var slime_t := 0.0
const SLIME_SLOW := 0.4
const SLIME_EASE := 5.0
var _drip_t := 0.0
var _slow_use_t := 0.0                 ## a tap on something, still on its slow way
var _slow_use_target: Node = null
var _sludge_mat: Material = null
## Giving Naresh a job: hold the command key, a wheel of the jobs that fit
## what you look at; point (mouse / right stick) at one and let go. A quick
## tap gives the first one. Not the driver.
const WHEEL_PICK := 110.0              ## px of pointer travel to the edge of the wheel
const WHEEL_DEAD := 26.0               ## px; nearer the middle picks nothing
const WHEEL_TAP := 0.28                ## s; let go quicker than this: the first job
var wheel_open := false
var _wheel_planning := false
var wheel_jobs: Array = []             ## [{"id", "label"}]
var wheel_target: Object = null
var wheel_point := Vector3.ZERO
var wheel_sel := -1
var wheel_cursor := Vector2.ZERO
var _wheel_t := 0.0
## Guiding a car by hand (E / X held before a stopped car, JunctionJam sets it): feet and view stand still, the mouse
## or the right stick moves `guide_cursor` (x right, y down) and that picks the sign you give.
var guiding: TrafficCar = null
var guide_cursor := Vector2.ZERO
## The fun mechanics (puzzle #2, the user 2026-10-07): the head-butt (G /
## pad RB, empty hands, on foot), taking the map off your partner (E, looking
## at them), and pushing them out of the van (seated: G, pad hold RB).
const BUTT_REACH := 1.8
const BUTT_COOLDOWN := 0.5
const SNATCH_REACH := 2.3
const PUSH_HOLD := 0.5                 ## pad: hold RB this long (a tap opens the journal)
var _butt_cd := 0.0
var _butt_t := 0.0                     ## > 0 while the head lunges forward
## Round 2 (the user: show the "ramping" and the impact): a wind-up before
## the strike (the head rears back), a shake when it lands, stars after.
const BUTT_WINDUP := 0.14
var _butt_wind := 0.0                  ## > 0 while rearing back
var _shake_t := 0.0                    ## > 0: the view shakes (a butt landed)
## the camera shake's own random numbers (v8, GPT review of tscale #10): drawn once per DRAWN frame, so from the
## global generator the number of frames drawn (the test speed, the PC's load) changed the creature's patience /
## sniff draws. Static: outside the players' observed instance state (GPT audit #13), cosmetic only.
static var _shake_rng := RandomNumberGenerator.new()
var dazed_t := 0.0                     ## > 0: stars circling your view
## In the river at the gap (`RampJump`): you swim to `_swim_to` on the van's
## bank and climb out soaked (`wet_t`: drips and shivers for a while)
var swimming := false
var wet_t := 0.0
var _swim_to := Vector3.ZERO
var _swim_y := 0.0
var _swim_t := 0.0
var _wet_drip := 0.0
var _shiver_t := 0.0
const LEGUP_VELOCITY := 9.2           ## off a crouched partner's back: feet ~1.9 m up (a plain jump: 0.5 m)
const SWIM := 1.5                     ## m/s
const WET_S := 40.0
var _shove := Vector3.ZERO             ## a stagger from being butted, dying away
var _push_hold := 0.0
var _coop_side_sign := 0.0             ## solo TAB heavy-carry side offset (+1 right / -1 left) (#10)
## Online co-op test (net/NetCoop.gd), the joining game only: this rig is Player 2's PREDICTED body. `_walk` then
## only moves it (the same movement code as the host's), with no sounds, noises, pushes, boosts or toggles: the
## host does those, and a correction from the host may replay the same tick several times.
var net_predict := false
## The host side of the same test: no new step from the joining Player 2 this tick, so this rig skips the tick
## (stands where it is) instead of walking the old step twice (see net/RemoteInput.gd).
var net_hold := false
var hold_job := HoldJob.new()          ## how far the job is that they hold a key on: the bar (PlayerHUD draws it)
var _hold_done := {}                   ## action -> true: that hold is finished, nothing more until the key is let go
var _torch_offs := 0                   ## times they put the torch out themselves: after TORCH_TAUGHT the key is not shown
const TORCH_TAUGHT := 3
var inside: VanCabin = null            ## on their feet in the back of the van (vehicle/VanCabin.gd)
var climb: SeatClimb = null            ## on the way into or out of a seat; `seat` is already the new one
var through := false                   ## SeatClimb is at it: the door makes its own sounds


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1 | 8 | Carryable.LAYER | 64   # world, vehicle body, loose items, the world edge
	floor_max_angle = deg_to_rad(52)
	floor_snap_length = 0.5
	_build()


func _build() -> void:
	_capsule = CapsuleShape3D.new()
	_capsule.radius = 0.34
	_capsule.height = STAND_HEIGHT
	var cs := CollisionShape3D.new()
	cs.name = "Collider"
	cs.shape = _capsule
	cs.position = Vector3(0, STAND_HEIGHT * 0.5, 0)
	add_child(cs)

	head = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, STAND_HEIGHT - 0.16, 0)
	add_child(head)

	_box_slot = Node3D.new()
	_box_slot.name = "BoxSlot"
	add_child(_box_slot)

	flashlight = SpotLight3D.new()
	flashlight.name = "Flashlight"
	flashlight.light_color = Color(1.0, 0.95, 0.82)
	flashlight.light_energy = 5.5
	flashlight.spot_range = 34.0
	flashlight.spot_angle = 33.0
	flashlight.spot_angle_attenuation = 0.7
	flashlight.spot_attenuation = 1.1
	flashlight.shadow_enabled = true
	flashlight.position = Vector3(0.22, -0.12, 0.0)
	flashlight.visible = false
	head.add_child(flashlight)

	var cone := CylinderMesh.new()
	cone.top_radius = 0.05
	cone.bottom_radius = 3.4
	cone.height = 11.0
	cone.radial_segments = 14
	beam = Build.node(cone, ToonMat.glow(Color(1.0, 0.96, 0.80), 0.045),
		Transform3D(Basis.from_euler(Vector3(deg_to_rad(90), 0, 0)), Vector3(0, 0, -5.5)), "Beam")
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.visible = false
	flashlight.add_child(beam)

	ray = RayCast3D.new()
	ray.name = "InteractRay"
	ray.target_position = Vector3(0, 0, -INTERACT_RANGE)
	ray.collide_with_areas = true
	ray.collide_with_bodies = true
	ray.collision_mask = 1 | 4 | 8 | Carryable.LAYER
	head.add_child(ray)

	# Brief world flash light pulse when snapping a phone photo (extended in Job 3)
	_camera_flash_light = OmniLight3D.new()
	_camera_flash_light.name = "CameraFlashLight"
	_camera_flash_light.light_color = Color(1.0, 0.98, 0.92)
	_camera_flash_light.light_energy = 0.0
	_camera_flash_light.omni_range = 14.0
	_camera_flash_light.shadow_enabled = false
	_camera_flash_light.position = Vector3(0.0, 0.0, -0.35)
	_camera_flash_light.visible = false
	head.add_child(_camera_flash_light)

	# A small visible avatar so the other player can see you in their view.
	_mesh_root = Node3D.new()
	_mesh_root.name = "Avatar"
	add_child(_mesh_root)
	body = PlayerBody.new(_mesh_root, index)
	_pose_stand["Head"] = Transform3D(Basis(), PlayerBody.HEAD)
	_pose_crouch["Head"] = Transform3D(Basis(), PlayerBody.HEAD_LOW)


## Crouched (and under a box) the avatar squats, leaning forward. Before (job 3, 2026-12-01) it stood upright whatever
## you did: a boxed player's head stuck out of the box's top (1.58 m vs the box's 1.12) and a crouched one looked
## standing to the partner. Hat top crouched: 1.08 m. The figure and its poses: `PlayerBody`.
var _pose_crouch := {}
var _crouch_k := 0.0                    ## 0 standing .. 1 squatting: the avatar your partner sees


## Each step on foot: the avatar eases into / out of the squat (0.2 s); a box put over you snaps it at once, so
## nothing of you shows above the box even for a frame.
func _pose_avatar(delta: float) -> void:
	if seat != null or _mesh_root == null or _pose_crouch.is_empty():
		return
	var want := 1.0 if crouching and not Plant.on("box_head_out") else 0.0
	if in_box and want > 0.0:
		_crouch_k = 1.0
	else:
		_crouch_k = move_toward(_crouch_k, want, delta / 0.2)
	# a network copy is posed once per drawn frame (delta 1) and has no velocity: its legs go by the ground covered
	var copy := delta >= 1.0
	var dt := get_process_delta_time() if copy else delta
	var v := body.covered(global_position, dt)
	if not copy:
		v = Vector2(velocity.x, velocity.z).length()
	var hold := 0
	if ladder != null or map_open or plan_open or towing != null or (held != null and held.two_handed):
		hold = 2
	elif held != null or phone_open:
		hold = 1
	body.walk(dt, v, _crouch_k, pitch, hold, in_box)


## Seated, the standing avatar poked through the roof: fold it into the seat,
## hips on the cushion (0.14 below the seat marker), head at the eye point. (Naresh sits by this table; the players by `PlayerBody.sit`.)
const SEATED_POSE := {
	"Torso": [Vector3(0, 0.19, 0.02), Vector3(0, 0, 0), Vector3(0.80, 0.56, 0.80)],
	"Head": [Vector3(0, 0.60, 0.02), Vector3(0, 0, 0), Vector3(0.72, 0.72, 0.72)],
	"ArmL": [Vector3(-0.25, 0.28, -0.18), Vector3(-65, 0, 0), Vector3(0.8, 0.75, 0.8)],
	"ArmR": [Vector3(0.25, 0.28, -0.18), Vector3(-65, 0, 0), Vector3(0.8, 0.75, 0.8)],
	"LegL": [Vector3(-0.12, -0.10, -0.28), Vector3(90, 0, 0), Vector3(0.85, 0.85, 0.85)],
	"LegR": [Vector3(0.12, -0.10, -0.28), Vector3(90, 0, 0), Vector3(0.85, 0.85, 0.85)],
}


func _set_seated_pose(on: bool) -> void:
	if on:
		body.sit()
	else:
		_crouch_k = 0.0
		body.stand(0.0, 0.0, false)


func set_view_camera(c: Camera3D) -> void:
	cam = c


## Visual layer 1 is the shared world. Each player's own avatar and light cone
## live on a private layer that their own camera masks out, so you see your
## partner's body but never the inside of your own head.
func set_player_index(i: int) -> void:
	if i != index:
		for m in _mesh_root.get_children():
			_mesh_root.remove_child(m)
			m.queue_free()
		body = PlayerBody.new(_mesh_root, i)
	index = i
	var layer := 1 << (1 + i)
	for m in body.meshes():
		m.layers = layer
	beam.layers = layer


static func cull_mask_for(i: int) -> int:
	return 0xFFFFF & ~(1 << (1 + i)) & ~CarBubble.IN_MIRRORS


## The player's colour on maps and tags; the clothes are `PlayerBody`'s own.
func recolor(c: Color) -> void:
	body_color = c


# --- frame ---------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if dev == null or net_hold:
		return
	_still_true()
	if climb != null and climb.broken():
		climb.stop()
	if bench != null and not bench.has_method("ride_controls") and global_position.distance_to(bench.global_position) > 2.0:
		bench.stand(self)
	if crane != null:
		rotation.y = yaw
		head.rotation.x = pitch
		# Signal a prepared list without leaving the load. Aiming and
		# editing still happen on foot, away from the control panel.
		if dev.just_pressed("headlights") or dev.just_pressed("swap_seat"):
			var nz := get_tree().get_first_node_in_group("naresh") as Naresh
			if nz != null and nz.harbour != null and nz.plan_editor >= 0:
				if dev.just_pressed("headlights"):
					if nz.plan_editor != index or nz.plan_request >= 0:
						nz.toggle_plan(self)
				else:
					nz.start_plan(self)
		crane.drive(self, delta)
		return
	dev.set_phone_up(phone_open)
	dev.set_typing(phone_open and phone_mode == "write")
	var phone_was := phone_open
	if phone_open:
		if dev.just_pressed("phone_raise"):      # P, on a keyboard
			set_phone_open(false)
	elif dev.just_pressed("phone_raise"):
		set_phone_open(true)
	elif dev.just_pressed("phone") and not (seat != null and vehicle != null and vehicle.blinkers.owns_dpad(self)):
		# the up arrow has other work in the journal, the command wheel and Naresh's list
		if not dev.phone_by_arrows() or not (map_open or plan_open or journal_open or wheel_open or (seat == null and _editing_naresh())):
			set_phone_open(true)
	if not phone_open and (phone_mode != "messages" or phone_review_tex != null):
		phone_mode = "messages"
		phone_review_tex = null
		phone_review_t = 0.0
		phone_zoom = 1.0
	_shutter_cd = maxf(0.0, _shutter_cd - delta)
	flash_dazzle_t = maxf(0.0, flash_dazzle_t - delta)
	whistle_cd = maxf(0.0, whistle_cd - delta)
	if _smoke_white_t > 0.0:
		_smoke_white_t = maxf(0.0, _smoke_white_t - delta)
		if taken_hold <= 0.0:
			whiteout = 0.92 * clampf(_smoke_white_t / maxf(_smoke_white_len, 0.01), 0.0, 1.0)
	if _camera_flash_t > 0.0:
		_camera_flash_t = maxf(0.0, _camera_flash_t - delta)
		if _camera_flash_light != null:
			_camera_flash_light.visible = _camera_flash_t > 0.001
			_camera_flash_light.light_energy = 7.5 * clampf(_camera_flash_t / PHONE_FLASH_S, 0.0, 1.0)
	_update_phone_charging(delta)
	_update_phone_battery(delta)
	if flashlight.visible:
		flashlight_seconds = maxf(0.0, flashlight_seconds - delta)
		if flashlight_seconds <= 0.0:
			flashlight.visible = false
			beam.visible = false
		elif flashlight_seconds < 60.0:
			# Short, increasingly frequent brownouts before the cells die.
			var flicker := sin(Time.get_ticks_msec() * 0.027) > 0.94 - (60.0 - flashlight_seconds) * 0.004
			flashlight.light_energy = 1.5 if flicker else 5.5
		else:
			flashlight.light_energy = 5.5
	taken_grace = maxf(0.0, taken_grace - delta)
	straw_t = maxf(0.0, straw_t - delta)
	if slime_t > 0.0:
		slime_t -= delta
		if slime_t <= 0.0:
			slime(0.0)
			say("The sludge has dried and flaked off. You can move properly again.", 3.0)
	if _out_ticks > 0:
		_out_ticks -= 1
		if _out_ticks == 0 and is_instance_valid(_out_of) and _out_of != _knock_van:
			remove_collision_exception_with(_out_of)
	if force_exit:
		force_exit = false
		exit_vehicle()
	if knocked_t > 0.0:
		_knocked(delta)
		return
	if taken_hold > 0.0:
		taken_hold -= delta
		velocity = Vector3.ZERO
		_plan_vel = Vector2.ZERO
		return
	if swimming:
		_swim(delta)
		return
	if _knock_van != null and is_instance_valid(_knock_van) and _knock_van.global_position.distance_to(global_position) > 5.0:
		remove_collision_exception_with(_knock_van)
		_knock_van = null
	_butt_cd = maxf(0.0, _butt_cd - delta)
	_butt_t = maxf(0.0, _butt_t - delta)
	_shake_t = maxf(0.0, _shake_t - delta)
	_throw_t = maxf(0.0, _throw_t - delta)
	dazed_t = maxf(0.0, dazed_t - delta)
	if _butt_wind > 0.0:
		_butt_wind -= delta
		if _butt_wind <= 0.0:
			_strike()
	if climb != null and climb.step(delta):
		return
	if seat != null and _cab_controls():
		if seat != null:
			_seated(delta)
		return
	if seat != null and can_push() and not (vehicle is Camper and (vehicle as Camper).toys.busy(self)):
		_push_controls(delta)
		if seat == null:
			return
	# Look itself is applied per rendered frame in _process; the physics step
	# only copies the result onto the body, the head and the interaction ray.
	if bench != null:
		head.rotation = Vector3(pitch, yaw - rotation.y, 0)
	else:
		rotation.y = yaw
		head.rotation = Vector3(pitch, _seat_yaw - VanMirrors.aside(self) if seat != null else 0.0, 0)
	if journal_open:
		_journal_controls()
		if seat != null:
			_seated(delta)
		return
	_update_map()
	if seat != null:
		_seated(delta)
	elif ladder != null:
		_climb(delta)
	elif inside != null:
		inside.walk(self, delta)
	elif bench == null:
		_walk(delta)
	var was_holding := held != null     # G that throws doesn't also head-butt
	if plan_open:
		_plan_controls(get_physics_process_delta_time())
	elif map_open:
		_map_controls()
	elif phone_open:
		if phone_was:                # not with the press that took it out
			_phone_controls(delta)
	else:
		_scan()
		if dev.just_pressed("tag") and can_tag():
			tag_look()
		var looking := can_zoom() and dev.held("zoom")
		if looking:
			# the wheel (pad RB / LB) turns the zoom, like the ring on real binoculars
			if dev.just_pressed("zoom_in"):
				zoom_level = minf(zoom_level + 1.0, ZOOM_MAX)
			elif dev.just_pressed("zoom_out"):
				zoom_level = maxf(zoom_level - 1.0, ZOOM_MIN)
		# no head-butt with the binoculars at your eyes or phone open (on the pad RB is zoom)
		if seat == null and bench == null and ladder == null and held == null and not was_holding and not in_box and not looking \
				and not phone_open and zoom < 1.2 and dev.just_pressed("throw"):
			headbutt()
		# on-foot whistle / partner call-out (Q on keyboard; L3 when standing still on pad)
		if seat == null and ladder == null and not in_box and not wheel_open \
				and whistle_cd <= 0.0 and dev.just_pressed("whistle"):
			var pad_still := dev.kind != InputDevice.Kind.PAD or (dev.move().length() < 0.25 and Vector2(velocity.x, velocity.z).length() < 0.9)
			if pad_still:
				do_whistle()
	_command_controls(delta)
	if seat != null and not map_open and not phone_open and dev.just_pressed("journal") and _van_parked() \
			and not vehicle.gearbox.owns_bumpers(self):
		_open_journal()


## Look and camera run every rendered frame, not every physics tick, so the
## view stays smooth on high-refresh monitors. Positions come from the
## interpolated transforms, so movement and driving are smooth too.
func _process(delta: float) -> void:
	if dev != null and not get_tree().paused:
		var want := zoom_level if can_zoom() and dev.held("zoom") else 1.0
		zoom = lerpf(zoom, want, 1.0 - exp(-delta * 14.0))
		if absf(zoom - want) < 0.01:
			zoom = want
		_update_sway(delta)
		if plan_open and maze_plan != null:
			maze_plan.move_cursor(dev.cursor_delta(delta))
		elif map_open and paper_map != null:
			if dev.kind == InputDevice.Kind.PAD:
				paper_map.pan(dev.cursor_delta(delta))
			else:
				paper_map.move_cursor(dev.cursor_delta(delta))
		elif wheel_open:
			_wheel_point(delta)
		elif guiding != null:
			guide_cursor = (guide_cursor + dev.cursor_delta(delta)).limit_length(WHEEL_PICK)
		elif taken_hold <= 0.0:
			_look(delta)
	if cam == null:
		return
	cam.fov = rad_to_deg(2.0 * atan(VanMirrors.half_view(self, delta) / zoom))      # wide enough for the driver's mirrors
	var xf: Transform3D
	if climb != null and climb.late(delta):
		climb.stop()
	if climb != null:
		xf = climb.view()
	elif seat != null:
		var sx := seat.get_global_transform_interpolated()
		xf = sx * VanMirrors.seat_view(self, _seat_yaw, pitch)
	elif inside != null:
		xf = inside.eye(self)
	else:
		var lunge := sin(clampf(_butt_t / 0.22, 0.0, 1.0) * PI) * 0.32
		var rear := sin(clampf(1.0 - _butt_wind / BUTT_WINDUP, 0.0, 1.0) * PI * 0.5) * 0.16 if _butt_wind > 0.0 else 0.0
		var shake := Vector3(_shake_rng.randf_range(-1, 1), _shake_rng.randf_range(-1, 1), 0) * 0.035 * (_shake_t / 0.18) if _shake_t > 0.0 else Vector3.ZERO
		var origin := get_global_transform_interpolated().origin + Basis(Vector3.UP, yaw) * (Vector3(0, eye_height - lunge * 0.3 + rear * 0.3, -lunge + rear) + peek_offset + shake) + bob_offset
		var av_head := _mesh_root.get_node_or_null("Head") as Node3D
		if av_head != null and _pose_stand.has("Head") and seat == null and crane == null and bench == null and knocked_t <= 0.0:
			var head0 := (_pose_stand["Head"] as Transform3D).origin
			if _pose_crouch.has("Head"):
				head0 = head0.lerp((_pose_crouch["Head"] as Transform3D).origin, _crouch_k)
			av_head.position = head0 + Vector3(0, -lunge * 0.3, -lunge * 1.4 + rear * 1.2)
		xf = Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0)), origin)
	var b := xf.basis.rotated(xf.basis.z.normalized(), cam_roll)
	if sway != Vector2.ZERO:
		b = b * Basis.from_euler(Vector3(sway.y, sway.x, 0.0))
	if _throw_t > 0.0 and seat == null:
		# the shoulder goes with it: down and to the left, and back
		var swung := sin(sqrt(1.0 - _throw_t / THROW_S) * PI)
		b = b * Basis.from_euler(Vector3(-0.030, 0.022, 0.018) * swung)
	cam.global_transform = Transform3D(b, xf.origin)


## Binoculars above SWAY_FROM shake with your breathing (slow, up and down)
## and your pulse and hands (small, quick). Crouching or resting against a
## rail (a "binocular_rest" node within its radius, standing still) steadies
## them; walking makes it worse. On the camera only: aim and tags stay put.
func _update_sway(delta: float) -> void:
	if zoom <= SWAY_FROM:
		sway = Vector2.ZERO
		return
	_sway_t += delta
	var want := 1.0
	var still := Vector2(velocity.x, velocity.z).length() < 0.3
	if not still:
		want = 1.6
	elif resting():
		want = 0.18 if crouching else 0.22
	elif crouching:
		want = 0.35
	_sway_amp = lerpf(_sway_amp, want, 1.0 - exp(-delta * 2.0))
	var t := _sway_t
	var breath := Vector2(sin(t * 1.55) * 0.35, sin(t * 1.55 + 0.6) * 1.0)      # ~4 s a breath
	var hands := Vector2(sin(t * 7.3) * 0.45 + sin(t * 11.9) * 0.25, sin(t * 8.7 + 1.0) * 0.35 + sin(t * 13.1) * 0.2)
	var k := clampf((zoom - SWAY_FROM) / (ZOOM_MAX - SWAY_FROM), 0.0, 1.0)
	sway = (breath + hands * 0.6) * SWAY_RAD * k * _sway_amp


## Leaning on something solid: standing at a rail. A "binocular_rest" node
## marks the strip of floor in front of one (its `half` meta: a box's half
## size round the node, e.g. along the lookout deck's front rail).
func resting() -> bool:
	if seat != null or bench != null:
		return true          # elbows on the van's door
	for n in get_tree().get_nodes_in_group("binocular_rest"):
		var r := n as Node3D
		var half: Vector3 = r.get_meta("half", Vector3.ONE)
		var l := r.global_transform.affine_inverse() * global_position
		if absf(l.x) < half.x and absf(l.y) < half.y and absf(l.z) < half.z:
			return true
	return false


func _look(delta: float) -> void:
	var d := dev.look(delta) / zoom * slow()      # the view moves as far on screen, zoomed or not
	if seat != null and vehicle != null and vehicle.gearbox.takes_look(self, d):
		return                       # the hand is on the gear lever: the mouse moves that
	if seat != null:
		_seat_yaw = clampf(_seat_yaw - d.x, -SEAT_YAW_LIMIT, SEAT_YAW_LIMIT)
	else:
		yaw = wrapf(yaw - d.x, -PI, PI)
	pitch = clampf(pitch - d.y, -PITCH_LIMIT, PITCH_LIMIT)


func _walk(delta: float) -> void:
	var want_crouch := dev.held("crouch") or in_box
	if want_crouch != crouching:
		crouching = want_crouch
		_capsule.height = CROUCH_HEIGHT if crouching else STAND_HEIGHT
		var cs := get_node("Collider") as CollisionShape3D
		cs.position.y = _capsule.height * 0.5
	_pose_avatar(delta)

	var target_eye: float = (CROUCH_HEIGHT if crouching else STAND_HEIGHT) - 0.16
	eye_height = lerp(eye_height, target_eye, 1.0 - pow(0.001, delta))
	_update_peek(delta)
	head.position = Vector3(peek_offset.x, eye_height + peek_offset.y, 0.0)

	# in slow motion a jump is the same height, just slower: velocity * f,
	# gravity * f * f
	var f := slow()
	if not is_on_floor():
		velocity.y -= GRAVITY * f * f * delta
	elif dev.just_pressed("jump") and guiding == null and not map_open and not plan_open and not in_box:
		var back := Hands.open_back(self) if not net_predict else null
		if back != null and held != null and held.two_handed:
			think("Too big to climb in with... maybe put it in from out here.", 2.5)
		elif back != null:
			back.jump_in(self)            # up and in, no button (List 14, 27)
			if inside != null:
				inside.walk(self, delta)  # this tick already: no standstill in a run
				return
		var lp := _legup_partner() if not net_predict else null
		if lp != null:
			# off their back: higher still if they're crouched on something (a
			# crate): you step up on it first, then on them
			var up := maxf(0.0, lp.global_position.y - global_position.y) * 1.5
			velocity.y = sqrt(LEGUP_VELOCITY * LEGUP_VELOCITY + 2.0 * GRAVITY * up) * f
			lp.boosted(self)
		else:
			velocity.y = JUMP_VELOCITY * f

	var mv := movement_input()
	if map_open:
		mv *= 0.4        # shuffle along while reading
	if plan_open:
		mv = Vector2.ZERO
	var dir := (transform.basis.x * mv.x + -transform.basis.z * mv.y)
	dir.y = 0.0
	if dir.length() > 1.0:
		dir = dir.normalized()

	var solo_step := false
	var boot := get_tree().current_scene
	if held != null and held.two_handed and held.holders.size() == 2 \
			and boot != null and boot.get("devices") != null and boot.devices.size() >= 2 \
			and boot.has_method("keyboard_shared") and boot.keyboard_shared() and int(boot.get("kbm_owner")) != index \
			and not Plant.on("s10_no_solo_step"):
		var other: PlayerRig = null
		for h in held.holders:
			if h is PlayerRig and h != self:
				other = h as PlayerRig
				break
		if other != null and other.seat == null:
			solo_step = true
			var other_right := Basis(Vector3.UP, other.yaw).x
			other_right.y = 0.0
			other_right = other_right.normalized() if other_right.length() > 0.01 else Vector3.RIGHT
			if absf(_coop_side_sign) < 0.5:
				var rel := global_position - other.global_position
				_coop_side_sign = 1.0 if rel.dot(other_right) >= 0.0 else -1.0
			var goal := other.global_position + other_right * (_coop_side_sign * 0.85)
			var to_goal := goal - global_position
			to_goal.y = 0.0
			yaw = lerp_angle(yaw, other.yaw, clampf(delta * 7.0, 0.0, 1.0))
			rotation.y = yaw
			if to_goal.length() > 0.14:
				dir = to_goal.normalized() * clampf(to_goal.length() / 0.45, 0.25, 1.0)
			else:
				dir = Vector3.ZERO
	else:
		_coop_side_sign = 0.0

	var speed := WALK
	var heavy_load := held != null and held.heaviness() > 0.4
	if crouching or phone_open:
		speed = CROUCH
	elif dev.held("sprint") and mv.y > 0.1 and not heavy_load:
		speed = SPRINT
	if held != null:
		speed *= held.speed_factor()
		if solo_step:
			speed *= 1.15
	if towing != null:
		speed = towing.tow_speed(self, speed)
	if Plant.on("ramp_slow"):
		# planted (#7 job 3, cw_ramp_window): the watchtower's ramp only lets you climb at a crouch's pace
		var cwr = get_tree().get_first_node_in_group("coast_watch")
		if cwr != null and cwr.on_ramp(global_position):
			speed = minf(speed, CROUCH)
	speed *= f
	if Plant.on("walk_frames"):
		speed /= Engine.time_scale     # test speed plant: a walk paced per frame, not per second

	var accel := (ACCEL_GROUND if is_on_floor() else ACCEL_AIR) * f
	var target := dir * speed
	# Accelerate the *intended* horizontal velocity, not what is left after the
	# last collision: pressing into a crate side zeroed velocity every tick, so
	# a jump from against it never had the momentum to carry you on top.
	_plan_vel = _plan_vel.move_toward(Vector2(target.x, target.z), accel * delta * 6.0)
	velocity.x = _plan_vel.x + _shove.x
	velocity.z = _plan_vel.y + _shove.z
	_shove = _shove.move_toward(Vector3.ZERO, 12.0 * delta)
	if is_on_floor():
		_over_lip()
	move_and_slide()
	if net_predict:
		return
	# Walking into loose items nudges them along instead of stopping dead.
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var rb := hit.get_collider() as RigidBody3D
		if rb != null and not rb.freeze and rb != held and not rb is VehicleBody3D:
			var push := -hit.get_normal()
			push.y = 0.0
			rb.apply_central_impulse(push.normalized() * 55.0 * delta)

	# footsteps and landings, by surface
	var planar := Vector2(velocity.x, velocity.z).length()
	if is_on_floor():
		if not _was_on_floor:
			Sfx.play3d(_step_sound(), global_position, -2.0, 0.08, f)
			Hearing.emit(global_position, Hearing.LANDING, "landing")
		elif planar > 0.8:
			_step_phase += delta * planar * 0.55
			if _step_phase >= 1.0:
				_step_phase -= 1.0
				Sfx.play3d(_step_sound(), global_position, -10.0 + minf(planar, 7.0) + (6.0 if slime_t > 0.0 else 0.0), 0.08, f)
				var loud := Hearing.WALK_STEP
				if crouching:
					loud = Hearing.CROUCH_STEP
				elif planar > WALK + 0.5:
					loud = Hearing.SPRINT_STEP
				Hearing.emit(global_position, loud, "step")
	_was_on_floor = is_on_floor()
	if slime_t > 0.0 and is_on_floor():
		_drip_t -= delta
		if _drip_t <= 0.0:
			_drip_t = 0.35 if planar > 0.4 else 1.2
			_drip()
	if wet_t > 0.0:
		_wet(delta, planar)

	# head bob keyed to actual ground speed
	if is_on_floor() and planar > 0.4:
		bob_t += delta * planar * 1.55
		var amp: float = 0.032 * clampf(planar / SPRINT, 0.3, 1.0)
		bob_offset = Vector3(cos(bob_t) * amp * 0.7, absf(sin(bob_t)) * amp, 0.0)
		cam_roll = lerp(cam_roll, cos(bob_t) * 0.008, 0.2)
	else:
		bob_offset = bob_offset.lerp(Vector3.ZERO, 0.12)
		cam_roll = lerp(cam_roll, 0.0, 0.12)

	if dev.just_pressed("flashlight"):
		toggle_flashlight()


func _seated(_delta: float) -> void:
	_follow_seat()
	velocity = Vector3.ZERO
	bob_offset = bob_offset.lerp(Vector3.ZERO, 0.2)
	if dev.just_pressed("flashlight"):
		toggle_flashlight()


## Hit by the van: thrown along `impulse`, tumbling, then back on your feet
## after a moment that grows with the hit.
## Gentle horizontal push (e.g. evening surf wave nudge) without knocking down.
func nudge(vel: Vector3) -> void:
	_shove = Vector3(vel.x, 0.0, vel.z)


func knock(impulse: Vector3, van: PhysicsBody3D = null) -> void:
	if seat != null or inside != null or knocked_t > 0.0:
		return
	# in the log: a throw the user saw (2026-10-04) left no trace to explain it
	print("[knock] P%d thrown %.1f m/s (%s) at %s, van %.1f m/s" % [index + 1, impulse.length(), impulse,
		global_position, (van as RigidBody3D).linear_velocity.length() if van is RigidBody3D else 0.0])
	leave_box(false)
	ladder = null
	drop_held()
	set_map_open(false)
	set_phone_open(false)
	cancel_phone_charging(false)
	journal_open = false
	if van != null:
		_knock_van = van
		add_collision_exception_with(van)
	velocity = impulse
	_plan_vel = Vector2.ZERO
	var hit := impulse.length()
	knocked_t = clampf(0.9 + hit * 0.12, 1.2, 4.0)
	_tumble_spin = (1.0 if randf() < 0.5 else -1.0) * clampf(hit * 0.8, 3.0, 14.0)
	Sfx.play3d("hit_soft", global_position + Vector3.UP, 4.0)
	Sfx.play3d("hit_metal_heavy", global_position + Vector3.UP, -2.0)
	_dust_puff(global_position + Vector3.UP * 0.6, hit)


func _knocked(delta: float) -> void:
	knocked_t -= delta
	velocity.y -= GRAVITY * delta
	if is_on_floor():
		# sliding along the ground, the spin dies away
		var h := Vector2(velocity.x, velocity.z).move_toward(Vector2.ZERO, 16.0 * delta)
		velocity.x = h.x
		velocity.z = h.y
		_tumble_spin = move_toward(_tumble_spin, 0.0, 24.0 * delta)
		eye_height = lerpf(eye_height, 0.35, 1.0 - pow(0.01, delta))
	move_and_slide()
	cam_roll += _tumble_spin * delta
	_mesh_root.rotation = Vector3(-PI * 0.5, 0.0, cam_roll)
	head.position.y = eye_height
	if knocked_t <= 0.0:
		if is_on_floor():
			# get up: the roll unwinds to level in _walk
			knocked_t = 0.0
			cam_roll = wrapf(cam_roll, -PI, PI)
			_mesh_root.rotation = Vector3.ZERO
			velocity = Vector3.ZERO
		else:
			knocked_t = 0.05     # wait until we land


const PUFF := Color(0.72, 0.64, 0.52, 0.55)
static var puff_tint := PUFF      ## what a hard landing throws up; white where all is snow

static func _dust_puff(at: Vector3, strength: float) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var root := tree.get_first_node_in_group("world_root") if tree else null
	if root == null:
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = int(clampf(10.0 + strength * 1.5, 12.0, 40.0))
	p.lifetime = 1.1
	p.explosiveness = 0.9
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 2.0 + strength * 0.15
	p.gravity = Vector3(0, -1.5, 0)
	p.damping_min = 2.0
	p.damping_max = 3.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var sm := SphereMesh.new()
	sm.radius = 0.18
	sm.height = 0.36
	sm.radial_segments = 8
	sm.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = puff_tint
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = mat
	p.mesh = sm
	root.add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)


func toggle_flashlight() -> void:
	if is_instance_valid(torch_fit):
		return                   # both hands are busy with it
	if held is BatteryPack:
		var pack := held
		held = null
		_using = null
		ray.remove_exception(pack)
		pack.queue_free()
		flashlight_seconds = 600.0
		torch_fit = TorchFit.start(self, func():
			flashlight.visible = true
			beam.visible = true)
		return
	if flashlight_seconds <= 0.0:
		message.emit("Your torch is dead. It needs new batteries.", 2.5)
		return
	flashlight.visible = not flashlight.visible
	beam.visible = flashlight.visible
	if not flashlight.visible:
		_torch_offs += 1


# --- interaction ---------------------------------------------------------------

## The key is down and its hold is not finished yet. Every hold on a thing goes through here (List 14, 17).
func holding(act: String) -> bool:
	return dev.held(act) and not _hold_done.has(act)


## After one tick of a hold: the thing asks for something else now (or nothing) = done. Let go first, then hold again.
func _hold_ended(act: String, was: String, now: String, node: Node) -> void:
	if was == now or Plant.on("hold_again") or (is_instance_valid(node) and node is Workable and (node as Workable).kind == "hold"):
		return
	_hold_done[act] = true
	hold_job.end()
	dev.drop(act)


func _scan() -> void:
	for a: String in _hold_done.keys():
		if not dev.held(a) and not dev._ignore.has(a):
			_hold_done.erase(a)
	if bench != null:
		if bench.has_method("ride_controls"):
			bench.ride_controls(self)
			return
		var hint := "[%s]  Stand up" % dev.glyph("enter")
		if hint != prompt_text:
			prompt_text = hint
			prompt_changed.emit(hint)
		if not wheel_open and dev.just_pressed("enter"):
			bench.stand(self)
		return
	if _petal_first():
		return
	if towing != null:
		towing.tow_controls(self)
		return
	if in_box:
		_scan_box()
		return
	if ladder != null:
		var t := "[%s/%s]  Climb     [%s]  Let go" % [dev.glyph("fwd"), dev.glyph("back"), dev.glyph("drop")]
		if t != prompt_text:
			prompt_text = t
			prompt_changed.emit(t)
		current_target = null
		return
	if VanAttack.look(self):         # the van under its cover: only the cover, whatever is behind it (T)
		return
	if held != null:
		_scan_holding()
		return
	var target: Node = null
	var act := "interact"
	var text := ""
	# an empty rack slot ("see_through") doesn't catch the aim of empty hands:
	# look past it (the can in the right-hand slot, aimed at from the middle of
	# the van's back, sat behind the empty middle slot's zone)
	var skipped: Array[CollisionObject3D] = []
	while ray.is_colliding() and skipped.size() < 3:
		var sc := ray.get_collider() as CollisionObject3D
		if sc == null or not sc.get_meta("see_through", false) or (sc.get_meta("blocked_fn") as Callable).call() == "":
			break
		skipped.append(sc)
		ray.add_exception(sc)
		ray.force_raycast_update()
	var aim_at := ray.get_collision_point()
	if ray.is_colliding():
		var col := ray.get_collider()
		var node := _find_interactable(col)
		if node != null:
			# An optional "blocked_fn" explains why something cannot be used
			# right now, instead of offering a button that does nothing.
			var blocked := ""
			if node.has_meta("blocked_fn"):
				var bf: Callable = node.get_meta("blocked_fn")
				# blocked_fn may take the player (for reach checks) or nothing
				blocked = bf.call(self) if bf.get_argument_count() > 0 else bf.call()
			if blocked != "":
				text = blocked
			else:
				var label: String = (node.get_meta("prompt_fn") as Callable).call(self) if node.has_meta("prompt_fn") else node.get_meta("prompt", "Use")
				if label != "":
					target = node
					act = Hands.act_of(node, label)
					text = "[%s]  %s" % [dev.glyph(act), label]
		if seat == null and inside == null and (col is Area3D or (crouching and col is Camper)):
			var thing := _thing_behind_zone()
			if thing != null and (target == null or (thing.small and not thing.freeze)):
				target = thing
				act = "interact"
				aim_at = thing.global_position      # not the zone's near face: a partner between the two comes first
				text = "[%s]  %s" % [dev.glyph("interact"), (thing.get_meta("prompt_fn") as Callable).call(self)]
	# a stuck driver sees you wave from further off than you can touch him
	if target == null and text == "" and seat == null:
		var knot: Node = get_tree().get_first_node_in_group("jam")
		var stuck: Node = knot.call("waved_at", self) if knot != null else null
		if stuck != null:
			target = stuck
			text = "[%s]  %s" % [dev.glyph("interact"), knot.call("prompt_for", self, stuck)]
	# your partner with the map, nearer than what the ray found behind them
	# (the ray looks through people: P1 climbed the windmill's ladder behind
	# P2 instead of taking the map, the 2026-10-07 walk)
	var snatch := _snatch_target()
	if snatch != null and target != null and ray.is_colliding() \
			and head.global_position.distance_to(aim_at) > head.global_position.distance_to(snatch.head.global_position):
		target = null
		text = ""
	elif target != null:
		snatch = null
	for sc in skipped:
		ray.remove_exception(sc)
	if text == "" and snatch != null:
		text = "[%s]  Take the map off P%d\n[%s]  Look at the map" % [dev.glyph("interact"), snatch.index + 1, dev.glyph("map")]
	if text == "" and _near_upset_van() != null:
		text = "[%s]  Right the van" % dev.glyph("recover")
	if text == "":
		var lp := _legup_partner()
		if lp != null:
			text = "[%s]  Leg-up off P%d's back" % [dev.glyph("jump"), lp.index + 1]
	if text == "" and seat == null and flashlight.visible and _torch_offs < TORCH_TAUGHT:
		text = "[%s]  Torch off" % dev.glyph("flashlight")
	if seat != null and (text == "" or cab_hover != ""):
		text = _seated_prompt()
		if cab_hover != "":
			target = null
			snatch = null

	if text != prompt_text:
		prompt_text = text
		prompt_changed.emit(text)
	current_target = target

	_right_the_van()

	# in sludge a tap takes a while to land (your hand moves in slow motion)
	if _slow_use_t > 0.0:
		_slow_use_t -= get_physics_process_delta_time()
		if _slow_use_t <= 0.0 and _slow_use_target != null and is_instance_valid(_slow_use_target) and _slow_use_target == target:
			var scb: Callable = target.get_meta("callback", Callable())
			if scb.is_valid():
				scb.call(self)
	# a thing can have its own key: set_meta("act", "tarp" / "enter" / ...), any action of InputDevice; else Hands.act_of
	if target == null:
		act = "interact"
	if dev.just_pressed(act):
		if target != null:
			var cb: Callable = target.get_meta("callback", Callable())
			if cb.is_valid():
				if slow() < 0.99 and not target.has_meta("no_slow"):
					_slow_use_t = 0.5 / slow() - 0.5
					_slow_use_target = target
				else:
					cb.call(self)
		elif snatch != null:
			take_map_from(snatch)
	if seat != null and dev.just_pressed("enter") and (target == null or act != "enter"):
		_leave_seat()
		return
	# things you hold E on (pump handles, cranks) get called every tick
	if target != null and is_instance_valid(target) and target.has_meta("hold_fn") and holding(act):
		var hdt := get_physics_process_delta_time()
		var was := Hands.job_of(self, target)
		hold_job.tick(self, target)
		(target.get_meta("hold_fn") as Callable).call(self, hdt if target.has_meta("no_slow") else hdt * slow())
		_hold_ended(act, was, Hands.job_of(self, target), target)


# --- giving Naresh jobs ----------------------------------------------------------

func hear(who: String, text: String, seconds := 4.5) -> void:
	speech.emit(who, text, seconds)


## On foot or from the passenger seat, nothing else open.
func can_command() -> bool:
	return seat_role != "driver" and not map_open and not journal_open and not phone_open \
		and knocked_t <= 0.0 and taken_hold <= 0.0 and not in_box and ladder == null


func _editing_naresh() -> bool:
	var nz := get_tree().get_first_node_in_group("naresh") as Naresh
	return nz != null and nz.plan_editor == index and not nz.plan_running


func _edit_controls(nz: Naresh) -> bool:
	var keys := dev.kind == InputDevice.Kind.KBM
	if dev.just_pressed("recover"):
		nz.plan_menu = 0 if nz.plan_menu < 0 else -1
		return true
	var direction := 0
	if keys:
		direction = int(dev.just_pressed("menu_down")) - int(dev.just_pressed("menu_up"))
	if nz.plan_menu >= 0:
		if dev.just_pressed("command"):
			direction = 1
		nz.plan_menu = posmod(nz.plan_menu + direction, Naresh.PLAN_OPTIONS.size())
		if (dev.just_pressed("swap_seat") and not dev.held("zoom")) or (keys and dev.just_pressed("menu_ok")):
			nz.edit_plan(self)
		return true
	if direction != 0:
		nz.plan_cursor = clampi(nz.plan_cursor + direction, nz.plan_index, nz.plan_steps.size())
		nz.plan_replace = false
		return true
	return false


func _command_controls(delta: float) -> void:
	var nz := get_tree().get_first_node_in_group("naresh") as Naresh
	if wheel_open:
		_wheel_t += delta
		if nz == null or not can_command() or (_wheel_planning and not dev.active):
			wheel_open = false
		elif not dev.held("command"):
			_wheel_choose(nz)
		return
	if nz == null:
		return
	# L / D-Left and C / LB are free on foot. LB still zooms out.
	if nz.planning_enabled and seat == null and can_command() and not plan_open:
		if dev.just_pressed("headlights"):
			nz.toggle_plan(self)
			return
		if nz.plan_editor == index:
			if not nz.plan_running and _edit_controls(nz):
				return
			if dev.just_pressed("swap_seat") and not dev.held("zoom"):
				nz.start_plan(self)
				return
	if not dev.just_pressed("command"):
		return
	if seat_role == "driver":
		# on a pad D-Up is the ignition here; only the keyboard's V says why
		if dev.kind == InputDevice.Kind.KBM:
			message.emit("Only the passenger can give Naresh jobs from the van. Eyes on the road.", 3.0)
		return
	if not can_command():
		return
	if nz.plan_editor != -1 and (nz.plan_editor != index or nz.plan_running or seat != null):
		message.emit("P%d has the list. Use %s on foot to request it." % [nz.plan_editor + 1, dev.glyph("headlights")] if nz.plan_editor != index else "Pause the list on foot to edit it.", 2.0)
		return
	var pick := command_look(nz)
	var col: Object = pick.get("col")
	if col == null:
		message.emit("Too far for Naresh to see what you mean.", 2.5)
		return
	var jobs := nz.jobs_for(self, col, pick["point"])
	_wheel_planning = nz.plan_editor == index
	if _wheel_planning:
		jobs = nz.plan_jobs(col as Node, jobs)
		if jobs.is_empty():
			message.emit("Aim at the ground, a mechanism or Naresh.", 2.5)
			return
	if jobs.is_empty():
		if nz.state == Naresh.State.TAKEN:
			nz.command(self, "follow")         # he answers from where he was left
		else:
			message.emit("Nothing for Naresh to do there.", 2.5)
		return
	wheel_jobs = jobs
	wheel_target = col
	wheel_point = pick["point"]
	wheel_cursor = Vector2.ZERO
	wheel_sel = 0 if jobs.size() == 1 else -1
	_wheel_t = 0.0
	wheel_open = true
	if prompt_text != "":
		prompt_text = ""
		prompt_changed.emit("")


## Let go of the key: the job pointed at (a quick tap: the first one).
func _wheel_choose(nz: Naresh) -> void:
	wheel_open = false
	var sel := wheel_sel
	if sel < 0 and _wheel_t < WHEEL_TAP:
		sel = 0
	if sel < 0 or sel >= wheel_jobs.size():
		return
	var tgt: Node = null
	if is_instance_valid(wheel_target):
		tgt = wheel_target as Node
	if _wheel_planning:
		if seat != null or tgt == null:
			return
		nz.queue_step(self, wheel_jobs[sel]["id"], tgt, wheel_point)
	elif nz.plan_editor == -1:
		nz.command(self, wheel_jobs[sel]["id"], tgt, wheel_point)
	Sfx.play_ui("tick", -8.0)


## The pointer moves over the wheel instead of the view: slices go clockwise
## from the top.
func _wheel_point(delta: float) -> void:
	wheel_cursor += dev.cursor_delta(delta)
	if wheel_cursor.length() > WHEEL_PICK:
		wheel_cursor = wheel_cursor.normalized() * WHEEL_PICK
	var n := wheel_jobs.size()
	if n <= 1:
		wheel_sel = 0 if n == 1 else -1
		return
	if wheel_cursor.length() < WHEEL_DEAD:
		wheel_sel = -1
		return
	var a := fposmod(atan2(wheel_cursor.x, -wheel_cursor.y), TAU)
	wheel_sel = int(round(a / (TAU / n))) % n


## What the command key points at: Naresh himself (a generous aim, he's who
## you talk to), else the first thing the view ray hits (items, handles and
## doors, the van, the ground), up to Naresh.COMMAND_RANGE away.
func command_look(nz: Naresh) -> Dictionary:
	var xf := head.global_transform
	var from := xf.origin
	var fwd := -xf.basis.z
	# from the passenger seat, looking round at the bench behind you
	if seat != null and nz.state == Naresh.State.SEATED and nz.van == vehicle and absf(_seat_yaw) > deg_to_rad(95.0):
		return {"col": nz, "point": nz.global_position}
	var ex: Array[RID] = [get_rid()]
	if held != null:
		ex.append(held.get_rid())
	if vehicle != null:
		ex.append(vehicle.get_rid())
		for a in vehicle.find_children("*", "CollisionObject3D", true, false):
			ex.append((a as CollisionObject3D).get_rid())
	var space := get_world_3d().direct_space_state
	# through the binoculars he can be told from much further (the decoy, F3)
	var reach := Naresh.COMMAND_RANGE * (Naresh.ZOOMED_RANGE if zoom > 2.0 else 1.0)
	if nz.state != Naresh.State.SEATED:
		var chest := nz.global_position + Vector3.UP * (0.46 if nz.bench != null else 1.1)
		var along := (chest - from).dot(fwd)
		# While editing, his usual generous aim assist can cover the visible
		# control beside him. Use his actual capsule radius for the list.
		var radius := 0.34 if nz.plan_editor == index else 0.55 + along * 0.012
		if along > 0.3 and along < reach and (from + fwd * along).distance_to(chest) < radius:
			var ex2: Array[RID] = ex.duplicate()
			ex2.append(nz.get_rid())
			var q0 := PhysicsRayQueryParameters3D.create(from, chest, 1 | 8, ex2)
			if space.intersect_ray(q0).is_empty():
				return {"col": nz, "point": nz.global_position}
	var to := from + fwd * reach
	var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 8 | Carryable.LAYER, ex)
	var hit := space.intersect_ray(q)
	var qa := PhysicsRayQueryParameters3D.create(from, to, 4, ex)
	qa.collide_with_areas = true
	qa.collide_with_bodies = false
	var hit_a := space.intersect_ray(qa)
	if not hit_a.is_empty() and (hit.is_empty() or from.distance_to(hit_a.position) < from.distance_to(hit.position)):
		hit = hit_a
	if hit.is_empty():
		return {}
	return {"col": hit["collider"], "point": hit["position"]}


# --- climbing ------------------------------------------------------------------

## Onto a ladder, at whatever height you are next to it (the foot, or the top).
func start_climb(l: Ladder) -> void:
	if held != null or seat != null or in_box:
		return
	ladder = l
	_climb_h = clampf(global_position.y - l.global_position.y, 0.0, l.height)
	_climb_since = Engine.get_physics_frames()
	if crouching:
		crouching = false
		_capsule.height = STAND_HEIGHT
		(get_node("Collider") as CollisionShape3D).position.y = STAND_HEIGHT * 0.5
	velocity = Vector3.ZERO
	_plan_vel = Vector2.ZERO
	yaw = l.climb_yaw()
	rotation.y = yaw
	global_position = l.point_at(_climb_h)
	Sfx.play3d("hit_metal", global_position + Vector3.UP, -12.0)


## W / S up and down the rungs; off the top onto the platform, off the bottom
## onto the ground; E or jump lets go.
func _climb(delta: float) -> void:
	var mv := dev.move()
	var before := _climb_h
	_climb_h += mv.y * Ladder.SPEED * slow() * delta
	velocity = Vector3.ZERO
	_pose_avatar(delta)
	if _climb_h >= ladder.height and mv.y > 0.1:
		var top := ladder.global_transform * ladder.exit_top
		ladder = null
		global_position = top + Vector3.UP * 0.05
		return
	if _climb_h <= 0.0 and mv.y < -0.1:
		var foot := ladder.global_transform * ladder.exit_bottom
		ladder = null
		global_position = foot + Vector3.UP * 0.05
		return
	_climb_h = clampf(_climb_h, 0.0, ladder.height)
	global_position = ladder.point_at(_climb_h)
	if int(before / Ladder.RUNG) != int(_climb_h / Ladder.RUNG):
		Sfx.play3d("hit_metal", global_position + Vector3.UP * 0.4, -18.0)
		Hearing.emit(global_position, Hearing.WALK_STEP, "step")
	if Engine.get_physics_frames() > _climb_since + 3 and (dev.just_pressed("jump") or dev.just_pressed("drop") or dev.just_pressed("interact")):
		ladder = null      # let go


# --- hiding --------------------------------------------------------------------

## Under the box you are crouched, can't jump, can't use or pick anything up.
func enter_box() -> void:
	var b := held as CardboardBox
	if b == null or seat != null:
		return
	drop_held()
	box = b
	in_box = true
	b.wear(self, _box_slot)
	Sfx.play3d("drop", global_position + Vector3.UP * 0.5, -12.0)


## Out of the box: lifted off and held again (`hold`), or left where you are
## (being taken, knocked down).
func leave_box(hold := true) -> void:
	if box == null:
		in_box = false
		return
	var b := box
	box = null
	in_box = false
	b.take_off()
	if hold:
		pick_up(b)


## #7 S1, box your partner (spec L7): holding a box, your partner right in front of you (within 1.6 m, in your
## aim), on their feet with empty hands, not in a box, not taken, not seated or on a ladder.
## measured 2026-12-01 (job 2): the held box itself (0.95 m) keeps a partner 1.9 m off, so the spec's 1.6 m never
## reached anyone standing in front of you; 2.3 m
const BOX_PARTNER_REACH := 2.3


func _box_partner_target() -> PlayerRig:
	if not held is CardboardBox or seat != null or in_box or Plant.on("box_partner_off"):
		return null
	for n in get_tree().get_nodes_in_group("player"):
		var q := n as PlayerRig
		if q == self or q.seat != null or q.ladder != null or q.held != null or q.in_box or not q.is_on_floor() \
				or q.taken_grace > 0.0 or not q.visible or q.knocked_t > 0.0:
			continue
		var to := q.global_position - global_position
		to.y = 0.0
		var aim := -head.global_transform.basis.z
		aim.y = 0.0
		if to.length() < BOX_PARTNER_REACH and aim.length() > 0.01 and aim.angle_to(to) < deg_to_rad(40.0):
			return q
	return null


## Put the box you hold over your partner: they are under it, crouched, as if they had got under it themselves.
func box_partner(q: PlayerRig) -> void:
	var b := held as CardboardBox
	if b == null or q == null:
		return
	drop_held()
	q.box = b
	q.in_box = true
	b.wear(q, q._box_slot)
	Sfx.play3d("drop", q.global_position + Vector3.UP * 0.5, -10.0)
	q.say("P%d put a box over you. [%s] lifts it off." % [index + 1, q.dev.glyph("interact")], 3.0)
	print("[box] P%d put %s over P%d" % [index + 1, b.name, q.index + 1])


func _scan_box() -> void:
	var text := "[%s]  Lift the box off" % dev.glyph("interact")
	if text != prompt_text:
		prompt_text = text
		prompt_changed.emit(text)
	current_target = null
	if dev.just_pressed("interact"):
		leave_box(true)


## Peeking (CREATURES.md): crouched right behind cover, hold RMB / LT and your
## head comes up over it or out past its side, wherever the view is clear.
## While you peek a creature sees you as if you stood (your head is out).
const PEEK_UP := 0.72        ## crouched eye up to standing eye
const PEEK_SIDE := 0.6
const PEEK_COVER := 1.3      ## m; cover must be this close in front of you

func _update_peek(delta: float) -> void:
	var want := Vector3.ZERO
	peeking = false
	if crouching and not in_box and held == null and not map_open and not phone_open and knocked_t <= 0.0 and dev.held("zoom"):
		want = _peek_offset()
		peeking = want != Vector3.ZERO
	_peek_side = want
	peek_offset = peek_offset.lerp(want, 1.0 - exp(-delta * 10.0))
	if peek_offset.length() < 0.005:
		peek_offset = Vector3.ZERO


## Where the head goes to see past the cover in front, or zero if there is no
## cover right in front or no clear way past it.
func _peek_offset() -> Vector3:
	var space := get_world_3d().direct_space_state
	var b := Basis(Vector3.UP, yaw)
	var fwd := b * Vector3.FORWARD
	var eye := global_position + Vector3.UP * (CROUCH_HEIGHT - 0.16)
	if not _blocked(space, eye, eye + fwd * PEEK_COVER):
		return Vector3.ZERO
	var tries: Array = [Vector3(0, PEEK_UP, 0), Vector3(-PEEK_SIDE, 0, 0), Vector3(PEEK_SIDE, 0, 0)]
	if _peek_side != Vector3.ZERO:
		tries.push_front(_peek_side)
	for t in tries:
		var at: Vector3 = eye + b * (t as Vector3)
		if _blocked(space, eye, at):
			continue           # never lean through the thing you hide behind
		if not _blocked(space, at, at + fwd * (PEEK_COVER + 0.8)):
			return t
	return Vector3.ZERO


func _blocked(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1 | 8 | Carryable.LAYER, [get_rid()])
	return not space.intersect_ray(q).is_empty()


# --- being seen ----------------------------------------------------------------

## How far away a creature can see you, by what you are doing (CREATURES.md,
## "Sight"). `light`: 0 day, 1 dusk, 2 night. Walls are the creature's job.
const SIGHT_STAND := [35.0, 25.0, 15.0]
const SIGHT_SPRINT := [45.0, 35.0, 20.0]
const SIGHT_TORCH := 40.0

func sight_range(light: int) -> float:
	if seat != null:
		return 0.0
	light = clampi(light, 0, 2)
	var planar := Vector2(velocity.x, velocity.z).length()
	var r: float = SIGHT_STAND[light]
	if in_box:
		r = (10.0 if Plant.on("box_seen_far") else 3.0) if planar < 0.3 else 6.0
	elif crouching and not peeking:
		r *= 0.5
	elif planar > WALK + 0.5:
		r = SIGHT_SPRINT[light]
	if flashlight.visible and light >= 2:
		r = maxf(r, SIGHT_TORCH)
	return r


# --- binoculars ----------------------------------------------------------------

## Hands free, on foot or as the passenger, nothing else open.
func can_zoom() -> bool:
	return has_binoculars and held == null and not map_open and not journal_open and not phone_open \
		and knocked_t <= 0.0 and seat_role != "driver" and not peeking and not in_box


# --- tagging -------------------------------------------------------------------

## On foot or from the passenger seat. The driver's RT is the throttle.
func can_tag() -> bool:
	return not phone_open and not journal_open and knocked_t <= 0.0 and seat_role != "driver"


## Tags what you are looking at, up to TagMarker.RANGE away. Solid things and
## the small interactable areas (levers, handles) both count; big invisible
## trigger volumes do not. Returns the marker, or null if nothing was in reach.
func tag_look() -> TagMarker:
	var xf := head.global_transform
	var from := xf.origin
	var to := from - xf.basis.z * (TagMarker.RANGE_ZOOMED if zoom > 2.0 else TagMarker.RANGE)
	var space := get_world_3d().direct_space_state
	var ex: Array[RID] = [get_rid()]
	if held != null:
		ex.append(held.get_rid())
	if vehicle != null:
		# from a seat, look past the van itself: its body and its handles
		ex.append(vehicle.get_rid())
		for a in vehicle.find_children("*", "CollisionObject3D", true, false):
			ex.append((a as CollisionObject3D).get_rid())
	# a far light looked at straight on (the relay beacons, F7): taggable at
	# any distance, if nothing stands in the way
	var look := -xf.basis.z
	for n in get_tree().get_nodes_in_group("far_tag"):
		var fl := n as Node3D
		if not fl.is_visible_in_tree():
			continue
		var d := fl.global_position - from
		if look.angle_to(d) < deg_to_rad(0.6 if zoom > 2.0 else 1.2):
			var qf := PhysicsRayQueryParameters3D.create(from, fl.global_position, 1, ex)
			if space.intersect_ray(qf).is_empty():
				return TagMarker.place(self, fl.global_position, fl)
	var q := PhysicsRayQueryParameters3D.create(from, to, TagMarker.MASK & ~4, ex)
	var hit := space.intersect_ray(q)
	var qa := PhysicsRayQueryParameters3D.create(from, to, 4, ex)
	qa.collide_with_areas = true
	qa.collide_with_bodies = false
	var hit_a := space.intersect_ray(qa)
	if not hit_a.is_empty() and (hit.is_empty() or from.distance_to(hit_a.position) < from.distance_to(hit.position)):
		hit = hit_a
	if hit.is_empty():
		Sfx.play_ui("ui_error", -12.0)
		return null
	return TagMarker.place(self, hit.position, hit.collider)


# --- head-butts, the map snatch, the push -----------------------------------------

## A quick lunge of the head at whatever is right in front: a windmill leg
## (its "on_headbutt"), your partner, Naresh, the van, loose things. Not a
## weapon: a creature only hears it. Learned at the windmill (`Story.knows_headbutt`): before that nothing happens.
func headbutt() -> void:
	var st := get_tree().get_first_node_in_group("story") as Story
	if st != null and not st.knows_headbutt():
		return
	if _butt_cd > 0.0 or _butt_wind > 0.0 or knocked_t > 0.0 or taken_hold > 0.0:
		return
	_butt_cd = BUTT_COOLDOWN + BUTT_WINDUP
	_butt_wind = BUTT_WINDUP
	Sfx.play3d("pluck", head.global_position, -16.0, 0.1, 0.6)


## The head-butt is learned: two short nods, each with a knock on your own skull. The other one sees your head go too.
func try_skull() -> void:
	if seat != null or ladder != null or knocked_t > 0.0 or taken_hold > 0.0:
		return
	var tw := create_tween()
	for k in 2:
		tw.tween_callback(func():
			_butt_t = 0.22
			_shake_t = 0.12
			Sfx.play3d("hit_wood", head.global_position, -2.0, 0.05, 1.25))
		tw.tween_interval(0.38)


## The strike, after the wind-up: the lunge, then whatever it lands on.
func _strike() -> void:
	if knocked_t > 0.0 or taken_hold > 0.0 or seat != null or ladder != null:
		return
	_butt_t = 0.22
	var xf := head.global_transform
	var fwd := -xf.basis.z
	var flat := Vector3(fwd.x, 0, fwd.z).normalized()
	_plan_vel += Vector2(flat.x, flat.z) * 2.0
	var space := get_world_3d().direct_space_state
	var ex: Array[RID] = [get_rid()]
	# Permanent fun move (#11 S1): G / RB on any FuelDrum on the ground within 2.8 m rolls/bowls it!
	var bowl_drum: FuelDrum = null
	if current_target is FuelDrum:
		var cd := current_target as FuelDrum
		if cd.holders.is_empty() and cd.stowed_in == null and not cd.freeze \
				and head.global_position.distance_to(cd.global_position + Vector3.UP * 0.4) <= 2.9:
			bowl_drum = cd
	if bowl_drum == null:
		for drop in [0.0, 0.45, 0.85]:
			var b_from: Vector3 = xf.origin + Vector3.DOWN * drop
			var bq := PhysicsRayQueryParameters3D.create(b_from, b_from + fwd * 2.8, Carryable.LAYER, ex)
			var bh := space.intersect_ray(bq)
			if not bh.is_empty() and bh["collider"] is FuelDrum:
				var fd := bh["collider"] as FuelDrum
				if fd.holders.is_empty() and fd.stowed_in == null and not fd.freeze:
					bowl_drum = fd
					break
	if bowl_drum == null:
		for n_c in get_tree().get_nodes_in_group("carryable"):
			if n_c is FuelDrum:
				var fd := n_c as FuelDrum
				if not fd.holders.is_empty() or fd.stowed_in != null or fd.freeze:
					continue
				var to_d := (fd.global_position + Vector3.UP * 0.4) - xf.origin
				if to_d.length() <= 2.8 and to_d.normalized().dot(fwd) >= 0.72:
					bowl_drum = fd
					break
	if bowl_drum != null:
		cam_roll += 0.04
		_shake_t = 0.14
		bowl_drum.bowl_push(self)
		return
	var hit := {}
	# straight ahead, then a little lower (a butt at a chest still lands)
	for drop in [0.0, 0.4, 0.8]:
		var from: Vector3 = xf.origin + Vector3.DOWN * drop
		var q := PhysicsRayQueryParameters3D.create(from, from + fwd * BUTT_REACH, 1 | 2 | 8 | Carryable.LAYER | 32, ex)
		hit = space.intersect_ray(q)
		if not hit.is_empty():
			break
	if hit.is_empty():
		# not dead on: anything butt-able in a ball just in front of the
		# head counts (a thin leaning windmill leg beside your head, the
		# 2026-10-07 walk: the rays missed it)
		var ball := SphereShape3D.new()
		ball.radius = 0.6
		var sq := PhysicsShapeQueryParameters3D.new()
		sq.shape = ball
		sq.transform = Transform3D(Basis(), xf.origin + fwd * 1.0 + Vector3.DOWN * 0.2)
		sq.collision_mask = 1 | 2 | 8 | Carryable.LAYER
		sq.exclude = ex
		for h in space.intersect_shape(sq, 8):
			var o: Object = h["collider"]
			var m := o as Node
			while m != null and not m.has_meta("on_headbutt"):
				m = m.get_parent()
			if m != null or o is PlayerRig or o is Naresh or o is Camper or o is Carryable:
				hit = {"collider": o, "position": (o as Node3D).global_position if o is Node3D else xf.origin}
				break
	Hearing.emit(global_position, Hearing.LANDING, "bonk")
	if hit.is_empty():
		print("[butt] P%d butts nothing (from %s along %s)" % [index + 1, xf.origin, fwd])
		Sfx.play3d("pluck", head.global_position, -14.0)
		return
	var col: Object = hit["collider"]
	print("[butt] P%d butts %s" % [index + 1, (col as Node).name if col is Node else "?"])
	cam_roll += 0.05
	_shake_t = 0.18
	var n := col as Node
	while n != null and not n.has_meta("on_headbutt"):
		n = n.get_parent()
	if n != null:
		(n.get_meta("on_headbutt") as Callable).call(self)
		return
	Sfx.play3d("hit_soft", hit["position"], 0.0)
	var at: Vector3 = hit["position"]
	if col is PlayerRig or col is Naresh or col is Camper or col is RigidBody3D:
		ButtFx.impact(at, col is Camper)
	if col is PlayerRig:
		(col as PlayerRig).butted(self, flat)
	elif col is Naresh:
		var nz := col as Naresh
		var bt := get_tree().get_first_node_in_group("bessi_tasks")
		if bt != null and bt.has_method("on_naresh_headbutt") and bt.on_naresh_headbutt(self, nz):
			return
		nz.knock(flat * 3.0 + Vector3.UP * 1.5)
		nz.say(["Oi!", "Really?", "What was that for?", "My head!"][randi() % 4])
	elif col is Camper:
		(col as Camper).thump(hit["position"], flat)
	elif col is RigidBody3D:
		var rb := col as RigidBody3D
		if rb is Carryable:
			var it := rb as Carryable
			if not it.holders.is_empty() or it.stowed_in != null:
				return
			it.freeze = false        # one set out in place (a shelf, a drawer) goes flying too
			it.sleeping = false
		elif rb.freeze:
			return
		# up and away: a straight shove only slid a can half a metre on grass
		rb.apply_central_impulse((flat * 6.0 + Vector3.UP * 4.0) * rb.mass)
		Sfx.play3d("hit_wood", hit["position"], -4.0)
	elif not col is Creature:
		# S8: something solid (a wall, a tree, a post): a dull thunk and you
		# stagger back a step, seeing stars
		var nrm: Vector3 = hit.get("normal", -flat)
		if nrm.y < 0.7:
			ButtFx.impact(at, false, "THUNK")
			Sfx.play3d("hit_wood_heavy", at, 2.0)
			_shove = -flat * 3.5
			dazed_t = 0.7


## Butted by your partner: you stagger back, your view jolts, stars.
func butted(by: PlayerRig, dir: Vector3) -> void:
	if seat != null or knocked_t > 0.0 or ladder != null:
		return
	_shove = dir * 5.5
	dazed_t = 1.1
	_shake_t = 0.18
	cam_roll += 0.18 * (1.0 if randf() < 0.5 else -1.0)
	pitch = clampf(pitch + 0.12, -PITCH_LIMIT, PITCH_LIMIT)
	Sfx.play3d("hit_wood", head.global_position, 2.0)
	say("* BONK * P%d head-butted you." % (by.index + 1), 2.0)


## Your partner, if they have the map, are within reach and you look at them.
func _snatch_target() -> PlayerRig:
	var ms := paper_map.state if paper_map != null else null
	if ms == null or ms.holder == index or ms.holder < 0 or knocked_t > 0.0:
		return null
	for n in get_tree().get_nodes_in_group("player"):
		var o := n as PlayerRig
		if o == self or o.index != ms.holder:
			continue
		var to := o.head.global_position - head.global_position
		var aim := -head.global_transform.basis.z
		if to.length() < SNATCH_REACH and aim.angle_to(to) < deg_to_rad(35.0):
			return o
	return null


## The map changes hands (out of theirs, even open, into your pocket).
func take_map_from(o: PlayerRig) -> void:
	var ms := paper_map.state
	if ms == null or ms.holder != o.index:
		return
	o.set_map_open(false)
	ms.holder = index
	ms.changed.emit()
	Sfx.play3d("paper_close", head.global_position, 0.0)
	say("You've got the map.", 2.0)
	o.say("P%d snatched the map off you!" % (index + 1), 2.5)
	print("[map] P%d took the map from P%d" % [index + 1, o.index + 1])


## The push is the barn maze's reward (puzzle #3, the user 2026-10-08):
## Naresh's note in its feed chest teaches it.
func can_push() -> bool:
	var st := get_tree().get_first_node_in_group("story") as Story
	return st != null and st.flags.has("push")


## Straw all over your view for `seconds` (out of the maze's drain).
func straw(seconds: float) -> void:
	straw_t = maxf(straw_t, seconds)


## A fright: the view jolts.
func jolt() -> void:
	_shake_t = 0.3


## Seated: G (pad: hold RB) shoves the other one out of their door, at any
## speed. Pad RB is also the journal in a parked van, so the pad holds.
func _push_controls(delta: float) -> void:
	if map_open or knocked_t > 0.0:
		_push_hold = 0.0
		return
	var go := false
	if dev.kind == InputDevice.Kind.KBM:
		go = dev.just_pressed("throw")
	elif dev.held("throw"):
		if _push_hold >= 0.0:
			_push_hold += delta
			if _push_hold >= PUSH_HOLD:
				go = true
				_push_hold = -1.0       # until RB is let go
	else:
		_push_hold = 0.0
	if not go or vehicle == null:
		return
	var other: PlayerRig = vehicle.passenger if seat_role == "driver" else vehicle.driver
	if other == null:
		return
	journal_open = false
	vehicle.push_out(other, self)


# --- phone, camera, gallery, battery & van charger (Bessi #8, Job 2) -------------

func is_photo_puzzle_active() -> bool:
	var st := get_tree().get_first_node_in_group("story") as Story
	return st != null and String(st.current().get("id", "")) == "photo" and not st.flags.has("photo_spot")


func phone_battery_active() -> bool:
	return is_photo_puzzle_active() and index == 1


func phone_is_dead() -> bool:
	return phone_battery_active() and phone_battery <= 0.001


func phone_shots_left() -> int:
	if phone_battery <= 0.001:
		return 0
	return maxi(1, ceili((phone_battery - 0.0005) / PHONE_SNAP_COST))


func can_use_camera() -> bool:
	var st := get_tree().get_first_node_in_group("story") as Story
	if st == null:
		return false
	if st.flags.has("photo_spot"):
		return true
	return String(st.current().get("id", "")) == "photo" and index == 1


func has_story_photo(st: Story = null) -> bool:
	var s := st if st != null else get_tree().get_first_node_in_group("story") as Story
	if s == null or s.photo_texture == null:
		return false
	for m in s.phone_threads[index]:
		if m.get("photo", false):
			return true
	return false


## The chat on show has the photo in it.
func chat_has_photo(st: Story) -> bool:
	return has_story_photo(st) and st.phone_threads[index].any(func(m: Dictionary) -> bool: return m.get("photo", false) and m["from"] == phone_contact)


func set_phone_open(open: bool) -> void:
	if open and phone_charging:
		say("Phone is plugged into the van charger (%ds left)." % maxi(1, ceili(phone_charge_left)), 2.5)
		return
	phone_open = open
	if dev != null:
		dev.set_phone_up(open)
	var story := get_tree().get_first_node_in_group("story") as Story if is_inside_tree() else null
	# something new: straight to the list of chats
	phone_mode = "messages" if not open else ("chats" if story != null and story.phone_unread(index) > 0 else "home")
	if dev != null:
		dev.set_typing(false)
	phone_pick = 0
	phone_scroll = 0
	phone_contact = ""
	phone_zoom = 1.0
	phone_review_tex = null
	phone_review_t = 0.0
	if open:
		if map_open:
			set_map_open(false)
		if plan_open:
			set_plan_open(false)
		if prompt_text != "":
			prompt_text = ""
			prompt_changed.emit("")
		if phone_is_dead() and not _dead_beeped:
			_trigger_phone_dead()


func _trigger_phone_dead() -> void:
	_dead_beeped = true
	phone_review_tex = null
	phone_review_t = 0.0
	phone_mode = "home"
	Sfx.play_ui("phone_dead", -3.0)
	print("[photo_sfx] phone_dead P%d" % (index + 1))


func _update_phone_battery(delta: float) -> void:
	if not phone_battery_active():
		return
	if phone_open and phone_battery > 0.0:
		phone_battery = maxf(0.0, phone_battery - PHONE_SCREEN_DRAIN * delta)
	if phone_battery <= 0.001 and not _dead_beeped:
		_trigger_phone_dead()


func start_phone_charging(van: Node3D) -> void:
	if phone_charging or phone_battery >= 0.35:
		return
	set_phone_open(false)
	phone_charging = true
	phone_charge_left = PHONE_CHARGE_S
	_charge_van = van
	Sfx.play3d("charger_plug", head.global_position, -2.0, 0.04)
	Sfx.play_ui("charger_plug", -4.0)
	print("[photo_sfx] charger_plug P%d" % (index + 1))
	say("Plugged phone into van charger (10s). Stay close to the van.", 3.5)


func cancel_phone_charging(announce := true) -> void:
	if not phone_charging:
		return
	phone_charging = false
	phone_charge_left = 0.0
	_charge_van = null
	if announce:
		say("Unplugged from van charger.", 3.0)


func _update_phone_charging(delta: float) -> void:
	if not phone_charging:
		return
	if _charge_van == null or not is_instance_valid(_charge_van):
		cancel_phone_charging(true)
		return
	var anchor: Vector3 = _charge_van.phone_charger_anchor() if _charge_van.has_method("phone_charger_anchor") else _charge_van.global_position
	var dist := minf(global_position.distance_to(anchor), global_position.distance_to(_charge_van.global_position))
	if seat == null and dist > PHONE_CHARGE_RANGE:
		cancel_phone_charging(true)
		return
	phone_charge_left = maxf(0.0, phone_charge_left - delta)
	if phone_charge_left <= 0.0:
		phone_charging = false
		_charge_van = null
		phone_battery = maxf(phone_battery, PHONE_CHARGE_TARGET)
		_dead_beeped = false
		Sfx.play_ui("charger_plug", -2.0)
		print("[photo_sfx] charger_done P%d battery=%.2f" % [index + 1, phone_battery])
		say("Phone charged (20% — 5 shots).", 4.5)


func _scan_phone_charger() -> Node:
	var target: Node = null
	var text := ""
	if phone_battery < 0.35 and not phone_charging and ray.is_colliding():
		var col := ray.get_collider()
		var node := _find_interactable(col)
		if node != null and node.get_meta("phone_charger", false):
			var label: String = (node.get_meta("prompt_fn") as Callable).call(self) if node.has_meta("prompt_fn") else node.get_meta("prompt", "")
			if label != "":
				target = node
				text = "[%s]  %s" % [dev.glyph("interact"), label]
	if text != prompt_text:
		prompt_text = text
		prompt_changed.emit(text)
	current_target = target
	return target


## Back to the home page, the mark on the app you came from.
func _phone_home() -> void:
	phone_pick = {"messages": 0, "chats": 0, "van": 1, "camera": 2, "gallery": 3}.get(phone_mode, 0)
	phone_mode = "home"
	phone_contact = ""
	Sfx.play_ui("ui_back", -8.0)


func _phone_open_app() -> void:
	match PhonePanel.APPS[phone_pick]:
		"chat": phone_mode = "chats"
		"van": phone_mode = "van"
		"camera":
			if not can_use_camera():
				Sfx.play_ui("tick", -14.0)
				return
			phone_mode = "camera"
		"photos":
			if photo_gallery.is_empty():
				Sfx.play_ui("tick", -14.0)
				return
			phone_mode = "gallery"
			gallery_index = 0
	phone_pick = 0
	Sfx.play_ui("ui_move", -8.0)


func _phone_controls(delta: float) -> void:
	# Allow plugging into the van charger while the dead-battery screen is open;
	# while the phone is alive (Messages / Zoom / Camera / Gallery), E/X always operates the phone.
	if phone_is_dead():
		var charger := _scan_phone_charger()
		if charger != null and dev.just_pressed("interact"):
			var cb: Callable = charger.get_meta("callback", Callable())
			if cb.is_valid():
				cb.call(self)
			return
	elif prompt_text != "" or current_target != null:
		prompt_text = ""
		current_target = null
		prompt_changed.emit("")

	# a pad: in = A (X as well), back = B, the D-pad moves the mark. A keyboard: the arrows alone, on every page:
	# right = in, left = back, up / down = choose (Enter, E, Esc and Backspace still work, unnamed)
	var arrows := dev.phone_by_arrows()
	var right := arrows and dev.just_pressed("phone_right")
	var use := right or dev.just_pressed("phone_ok") or dev.just_pressed("interact")
	var back := dev.just_pressed("phone_back") or dev.just_pressed("phone_back2") or (arrows and dev.just_pressed("phone_left"))
	var dx := 0 if arrows else int(dev.just_pressed("phone_right")) - int(dev.just_pressed("phone_left"))
	var dy := int(dev.just_pressed("phone_down")) - int(dev.just_pressed("phone_up"))
	var wheel := int(dev.just_pressed("zoom_in")) - int(dev.just_pressed("zoom_out"))

	# your photo beside his: goes by itself after 5 s, or with in / back
	if phone_review_tex != null:
		phone_review_t -= delta
		if phone_review_t <= 0.0 or use or back:
			phone_review_tex = null
			phone_review_t = 0.0
		return

	# Dead battery: nothing works until charged at the van
	if phone_is_dead():
		phone_mode = "home"
		if back:
			set_phone_open(false)
		elif use:
			Sfx.play_ui("phone_dead", -4.0)
			print("[photo_sfx] phone_dead P%d" % (index + 1))
		return

	var st := get_tree().get_first_node_in_group("story") as Story
	# right mouse / LT (not the driver's: the gear lever, the brake): straight to the camera, from the pages that are not one
	if dev.just_pressed("zoom") and seat_role != "driver" and can_use_camera() and phone_mode in ["home", "chats", "messages", "zoom"]:
		phone_mode = "camera"
		Sfx.play_ui("ui_move", -8.0)
		return
	match phone_mode:
		"chats":
			if phone_contact == "":
				phone_contact = PhonePanel.list_start(st, index, is_photo_puzzle_active())
			if back:
				_phone_home()
			elif use and phone_contact != "":
				phone_mode = "messages"
				phone_scroll = 0
				Sfx.play_ui("ui_move", -8.0)
			elif dy + dx != 0:
				var to := PhonePanel.list_step(st, index, phone_contact, signi(dy + dx))
				if to != phone_contact:
					phone_contact = to
					Sfx.play_ui("tick", -8.0)
		"messages":
			if back:
				phone_mode = "chats"         # the mark on the chat you were in
				Sfx.play_ui("ui_back", -8.0)
			elif dev.just_pressed("phone_ok") and phone_contact == PhonePanel.partner(index):
				phone_mode = "write"
				phone_scroll = 0
				phone_quick = PhonePanel.quick(self, st)
				phone_pick = -1 if dev.can_type() else 0
				dev.set_typing(true)
				Sfx.play_ui("ui_move", -8.0)
			elif right and not chat_has_photo(st):
				_phone_next_chat(st, 1)
			elif use and has_story_photo(st):
				phone_mode = "zoom"
				phone_zoom = 1.0
				Sfx.play_ui("ui_move", -8.0)
			elif dx != 0:
				_phone_next_chat(st, dx)
			elif (dy < 0 and phone_older) or (dy > 0 and phone_scroll > 0):
				phone_scroll -= dy
				Sfx.play_ui("tick", -8.0)
		"write":
			for letter in dev.take_typed():
				phone_pick = -1
				phone_draft = phone_draft.left(-1) if letter == "\b" else (phone_draft + letter).left(Story.TEXT_MAX)
				Sfx.play_ui("tick", -18.0)
			if back:
				_phone_written()
				Sfx.play_ui("ui_back", -8.0)
			elif use and not (right and phone_pick < 0):
				if st.send_text(index, phone_draft if phone_pick < 0 else String(phone_quick[phone_pick])):
					if phone_pick < 0:
						phone_draft = ""
					_phone_written()
					Sfx.play_ui("ui_ok", -8.0)
			elif dy + dx != 0:
				var least := -1 if dev.can_type() else 0
				_phone_mark(wrapi(phone_pick + signi(dy + dx), least, phone_quick.size()))
		"home":
			if back:
				set_phone_open(false)
			elif use:
				_phone_open_app()
			elif dy + dx != 0:
				# one list, down and round (a pad's right and left go down and up too, as on the van page)
				_phone_mark(PHONE_DOWN[posmod(PHONE_DOWN.find(phone_pick) + signi(dy + dx), PHONE_DOWN.size())])
		"van":
			var van := get_tree().get_first_node_in_group("camper") as Camper
			if back:
				_phone_home()
			elif use and van != null:
				var role: String = PhonePanel.DOORS[phone_pick]
				van.door_locks.set_lock(role, not van.door_locks.locked[role])
				Sfx.play_ui("ui_move", -8.0)
			else:
				# the doors are listed one under the other; the padlocks above stand left and right
				_phone_mark(clampi(phone_pick + dy + dx, 0, PhonePanel.DOORS.size() - 1))
		"zoom":
			if back or dev.just_pressed("interact"):
				phone_mode = "messages"
				Sfx.play_ui("ui_back", -8.0)
			elif right:
				if _phone_next_chat(st, 1):
					phone_mode = "messages"
			elif wheel - dy != 0:
				phone_zoom = clampf(snappedf(phone_zoom + 0.3 * signi(wheel - dy), 0.1), 1.0, 3.0)
		"camera":
			if back:
				_phone_home()
			elif use:
				take_camera_photo()
		"gallery":
			if back or photo_gallery.is_empty():
				_phone_home()
				return
			var turn := signi(dx + wheel + (dy + int(right) if arrows else 0))
			if turn != 0:
				gallery_index = wrapi(gallery_index + turn, 0, photo_gallery.size())
				Sfx.play_ui("tick", -8.0)


## From the write page back to the chat.
func _phone_written() -> void:
	phone_mode = "messages"
	phone_pick = 0
	dev.set_typing(false)


## The next chat, false when there is no other.
func _phone_next_chat(st: Story, step: int) -> bool:
	var other := PhonePanel.next_contact(st, index, phone_contact, step)
	if other == phone_contact:
		return false
	phone_contact = other
	phone_scroll = 0
	Sfx.play_ui("tick", -8.0)
	return true


const PHONE_DOWN := [0, 1, 2, 3]       ## the four apps (PhonePanel.APPS, one list) in the order Down walks them
func _phone_mark(at: int) -> void:
	if at != phone_pick:
		phone_pick = at
		Sfx.play_ui("tick", -8.0)


func take_camera_photo() -> void:
	if _shutter_cd > 0.0 or _snapping or cam == null:
		return
	if phone_is_dead():
		Sfx.play_ui("phone_dead", -4.0)
		print("[photo_sfx] phone_dead P%d" % (index + 1))
		return
	_snapping = true
	_shutter_cd = PHONE_SHUTTER_CD
	Sfx.play_ui("camera_shutter", -2.0)
	Sfx.play3d("camera_shutter", head.global_position, -4.0, 0.04)
	print("[photo_sfx] camera_shutter P%d" % (index + 1))

	var tex := await PhotoCamera.take(self, cam.global_transform, Vector2i(640, 480), cam.fov, cull_mask_for(index))

	# Brief bright white flash pulse on HUD + brief world flash light pulse (0.22 s)
	_camera_flash_t = PHONE_FLASH_S
	if _camera_flash_light != null:
		_camera_flash_light.visible = true
		_camera_flash_light.light_energy = 7.5
	var boot := get_tree().current_scene
	if boot != null and boot.get("huds") != null and index < boot.huds.size():
		boot.huds[index].camera_flash(PHONE_FLASH_S)

	_trigger_camera_fun_effects()

	if tex != null:
		photo_gallery.push_front(tex)
		while photo_gallery.size() > PHONE_GALLERY_MAX:
			photo_gallery.pop_back()
		gallery_index = 0

	var puzzle_on := is_photo_puzzle_active()
	if puzzle_on:
		if phone_battery_active() and not Plant.on("p8_no_battery_drain"):
			phone_battery = clampf(phone_battery - PHONE_SNAP_COST, 0.0, 1.0)
		var bessi := get_tree().get_first_node_in_group("bessi") as Bessi
		if bessi != null:
			bessi.on_camera_snap(self, tex)
		if phone_is_dead():
			_trigger_phone_dead()
		elif tex != null:
			phone_review_tex = tex
			phone_review_t = PHONE_REVIEW_S
	elif tex != null:
		say("Photo saved to gallery (%d / %d)." % [photo_gallery.size(), PHONE_GALLERY_MAX], 2.5)
	_snapping = false


## Partner camera flash dazzle (separate from the photographer's brief 0.22 s shutter flash).
func apply_flash_dazzle(seconds := FLASH_DAZZLE_S) -> void:
	flash_dazzle_t = maxf(flash_dazzle_t, seconds)
	_flash_dazzle_len = maxf(seconds, 0.01)


## Brief white smoke whiteout (e.g. Five Roses boom / surge), decays cleanly without fighting Taken.
func apply_smoke_whiteout(seconds := 2.0) -> void:
	fade_color = WHITE_FADE
	_smoke_white_t = maxf(_smoke_white_t, seconds)
	_smoke_white_len = maxf(seconds, 0.01)
	if taken_hold <= 0.0:
		whiteout = maxf(whiteout, 0.92)


## Permanent fun mechanic (S2): on-foot whistle / call-out with 3D ripple, partner direction,
## Naresh wave-back, watchtower gull flush, and creature hearing (32 m).
func do_whistle() -> void:
	whistle_cd = WHISTLE_CD
	last_whistle_ms = GameClock.ms()
	whistle_count += 1
	var head_pos := head.global_position
	Sfx.play3d("whistle", head_pos, 3.0, 0.04)

	# Expanding translucent 3D sound ring at head height (0.4 m -> 6.0 m over 1.1 s)
	var root := get_tree().get_first_node_in_group("world_root")
	if root != null:
		var tor := TorusMesh.new()
		tor.inner_radius = 0.88
		tor.outer_radius = 1.0
		tor.rings = 28
		tor.ring_segments = 8
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mat.albedo_color = Color(0.92, 0.96, 1.0, 0.72)
		tor.material = mat
		var ring := MeshInstance3D.new()
		ring.name = "WhistleRipple"
		ring.mesh = tor
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.add_to_group("whistle_ripple")
		root.add_child(ring)
		ring.global_position = head_pos
		ring.scale = Vector3(0.4, 0.12, 0.4)
		var tw := ring.create_tween()
		tw.set_parallel(true)
		tw.tween_property(ring, "scale", Vector3(6.0, 0.12, 6.0), 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(mat, "albedo_color:a", 0.0, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.chain().tween_callback(ring.queue_free)

	# Partner directional callout when > 8.0 m away
	for n in get_tree().get_nodes_in_group("player"):
		var q := n as PlayerRig
		if q == null or q == self:
			continue
		var dist := global_position.distance_to(q.global_position)
		if dist > 8.0:
			var to_me := global_position - q.global_position
			to_me.y = 0.0
			var q_fwd := -q.global_transform.basis.z
			q_fwd.y = 0.0
			q_fwd = q_fwd.normalized() if q_fwd.length() > 0.01 else Vector3.FORWARD
			var q_right := q.global_transform.basis.x
			q_right.y = 0.0
			q_right = q_right.normalized() if q_right.length() > 0.01 else Vector3.RIGHT
			var dn := to_me.normalized() if to_me.length() > 0.01 else q_fwd
			var f_dot := q_fwd.dot(dn)
			var r_dot := q_right.dot(dn)
			var dir_txt := "ahead"
			if f_dot >= 0.5:
				dir_txt = "ahead"
			elif f_dot <= -0.5:
				dir_txt = "behind you"
			elif r_dot > 0.0:
				dir_txt = "to your right"
			else:
				dir_txt = "to your left"
			q.say("Partner whistled — %s (%d m)" % [dir_txt, int(round(dist))], 3.5)

	# #10 Bessi Stores chai runaway recall (takes priority over generic "Over here!" line)
	var recall_handled := false
	var bt := get_tree().get_first_node_in_group("bessi_tasks")
	if bt != null and bt.has_method("on_player_whistle"):
		recall_handled = bool(bt.on_player_whistle(self))

	# Naresh turns, waves and calls back within 50 m
	if not recall_handled and not Plant.on("r9_no_whistle_hear"):
		var boot := get_tree().current_scene
		var nz: Naresh = boot.naresh if (boot != null and boot.get("naresh") != null) else null
		if nz != null and is_instance_valid(nz) and not nz.sitting and global_position.distance_to(nz.global_position) <= 50.0:
			nz.react_whistle(self)

	# Watchtower gulls flush if within 55 m
	var cw := get_tree().get_first_node_in_group("coast_watch") as CoastWatch
	if cw != null:
		cw.flush_gulls_from_whistle(self)

	# Creatures hear it within 32 m
	if not Plant.on("r9_no_whistle_hear"):
		Hearing.emit(global_position, WHISTLE_HEAR, "whistle")


## Permanent phone camera fun move (S1): partner flash dazzle, Naresh reaction, creature lure.
func _trigger_camera_fun_effects() -> void:
	if cam == null:
		return
	var cam_pos := cam.global_position
	var cam_fwd := -cam.global_transform.basis.z.normalized()
	var space := get_world_3d().direct_space_state

	# 1. Partner Flash Dazzle (<= 10 m, in camera cone <= 35 deg, partner facing <= 85 deg, clear LOS)
	for n in get_tree().get_nodes_in_group("player"):
		var q := n as PlayerRig
		if q == null or q == self or not q.visible or q.in_box:
			continue
		var q_eye := q.head.global_position
		var to_q := q_eye - cam_pos
		var dist := to_q.length()
		if dist > 10.0 or dist < 0.05:
			continue
		if rad_to_deg(cam_fwd.angle_to(to_q / dist)) > 35.0:
			continue
		var q_fwd := -q.head.global_transform.basis.z.normalized()
		if rad_to_deg(q_fwd.angle_to(-to_q / dist)) > 85.0:
			continue
		var rq := PhysicsRayQueryParameters3D.create(cam_pos, q_eye, 1, [get_rid(), q.get_rid()])
		if not space.intersect_ray(rq).is_empty():
			continue
		if not Plant.on("p8_no_dazzle"):
			q.apply_flash_dazzle(FLASH_DAZZLE_S)
		q.say("Ow! Camera flash!", 2.5)
		print("[photo_fun] flash_dazzle P%d -> P%d" % [index + 1, q.index + 1])

	# 2. Naresh Camera Pose Reaction (<= 16 m, not sitting, roughly inside camera frame)
	var boot := get_tree().current_scene
	var nz: Naresh = boot.naresh if (boot != null and boot.get("naresh") != null) else null
	if nz != null and is_instance_valid(nz) and nz.visible and not nz.sitting:
		var nz_eye := nz.global_position + Vector3.UP * 1.45
		var to_nz := nz_eye - cam_pos
		var nz_dist := to_nz.length()
		if nz_dist <= 16.0 and nz_dist > 0.05 and cam_fwd.dot(to_nz / nz_dist) > 0.65:
			nz.react_camera_pose(self)
			print("[photo_fun] naresh_snap P%d" % (index + 1))

	# 3. Creature Attention Lure (any active creature within 45 m hears the bright flash)
	var lured := false
	for n in get_tree().get_nodes_in_group("creature"):
		var cr := n as Creature
		if cr == null or not is_instance_valid(cr) or not cr.visible or cr.dormant or cr.passive:
			continue
		if cr.global_position.distance_to(global_position) <= 45.0:
			lured = true
			break
	if lured:
		Hearing.emit(global_position, 45.0, "camera_flash")
		print("[photo_fun] creature_flash P%d" % (index + 1))


# --- paper map -----------------------------------------------------------------

## The map can be read on foot, or in the van while it is stopped.
func can_read_map() -> bool:
	if seat == null:
		return true
	return vehicle != null and vehicle.linear_velocity.length() < 1.0


func _update_map() -> void:
	# the same key puts the maze's plan away: it mustn't open the map as well
	if paper_map == null or plan_open:
		return
	if not paper_map.homed:
		paper_map.go_home(index)
	if dev.just_pressed("map"):
		var ms := paper_map.state
		var from := _map_partner() if ms != null and ms.holder != index else null
		if not map_open and ms != null and ms.holder != index and from == null:
			say(ms.who_has_it(index), 3.0)
			return
		if not map_open and from != null and from.map_open and from.paper_map != null:
			paper_map.copy_view(from.paper_map)
		set_map_open(not map_open and can_read_map())
		paper_map.looking = map_open and from != null
	elif map_open and paper_map.looking and _map_partner(1.5) == null:
		set_map_open(false)      # they walked off with it
	elif map_open and not can_read_map():
		set_map_open(false)      # the van pulled away: fold it up


## Your partner, if they have the map and stand (or sit) near enough to look over their shoulder.
func _map_partner(extra := 0.0) -> PlayerRig:
	for n in get_tree().get_nodes_in_group("player"):
		var o := n as PlayerRig
		if o != self and o.index == paper_map.state.holder and o.head.global_position.distance_to(head.global_position) < MAP_LOOK_M + extra:
			return o
	return null


## The open map as a sheet of paper in my hands, the same picture on both sides.
func _show_map_in_hands(on: bool) -> void:
	if on and _map_sheet == null:
		_map_vp = SubViewport.new()
		_map_vp.size = Vector2i(720, 720)
		_map_vp.disable_3d = true
		add_child(_map_vp)
		var copy := PaperMap.new()
		copy.in_hands_of = paper_map
		copy.bind(paper_map.state)
		_map_vp.add_child(copy)
		copy.visible = true
		_map_sheet = Node3D.new()
		head.get_parent().add_child(_map_sheet)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.86, 0.86, 0.86)
		mat.albedo_texture = _map_vp.get_texture()
		for back in 2:
			var side := MeshInstance3D.new()
			var quad := QuadMesh.new()
			quad.size = Vector2(0.62, 0.62)
			side.mesh = quad
			side.material_override = mat
			side.layers = 1 << (1 + index)      # my own view has the big one
			side.rotation.y = PI * back
			_map_sheet.add_child(side)
	if _map_sheet == null:
		return
	_map_sheet.visible = on
	_map_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if on:
		_map_sheet.position = head.position + Vector3(0, -0.40, -0.56)
		_map_sheet.rotation.x = -0.6


func set_map_open(open: bool) -> void:
	if open != map_open:
		Sfx.play3d("paper_open" if open else "paper_close", head.global_position, -4.0)
	map_open = open
	if paper_map != null:
		paper_map.put_away_key = dev.glyph("map") if dev != null else "M"
		paper_map.visible = open
		paper_map.grabbed = false
		if not open:
			paper_map.looking = false
		_show_map_in_hands(open and paper_map.state != null and paper_map.state.holder == index)
		paper_map.queue_redraw()
	if open and prompt_text != "":
		prompt_text = ""
		prompt_changed.emit("")


func _map_controls() -> void:
	# the left button held drags the paper, a click of it pins; a pad's A pins at once
	var mouse := dev.kind == InputDevice.Kind.KBM or (dev is RemoteInput and dev.held("throw") and dev.held("map_place"))
	var pins := false
	if paper_map.grabbed:
		if not dev.held("map_place"):
			pins = paper_map.let_go()
	elif dev.just_pressed("map_place"):
		if mouse:
			paper_map.grab()
		else:
			pins = true
	if pins:
		if paper_map.place_stamp():
			Sfx.play3d("stamp", head.global_position, -2.0)
		else:
			Sfx.play_ui("ui_error", -10.0)
	elif dev.just_pressed("map_remove"):
		if paper_map.remove_stamp():
			Sfx.play3d("page", head.global_position, -6.0)
	var notches := dev.take_wheel()
	if notches != 0:
		paper_map.zoom_by(pow(1.5, notches))
	elif dev.just_pressed("map_zoom_in") and not (Plant.on("pad_no_zoom") and index == 1):   # planted: P2's pad can't
		paper_map.zoom_by(1.5)
	elif dev.just_pressed("map_zoom_out"):
		paper_map.zoom_by(1.0 / 1.5)
	# kept held (or a wheel spun fast): it goes on by itself
	var way := (1.0 if dev.held("map_zoom_in") else 0.0) - (1.0 if dev.held("map_zoom_out") else 0.0)
	_map_zoom_held = _map_zoom_held + get_physics_process_delta_time() if way != 0.0 else 0.0
	if _map_zoom_held > 0.3 and not (Plant.on("pad_no_zoom") and index == 1):
		paper_map.zoom_by(pow(3.0, way * get_physics_process_delta_time()))
	# the pad's triggers zoom too, but not the driver's: those are the pedals
	if dev.kind == InputDevice.Kind.PAD and seat_role != "driver":
		var squeeze := dev.throttle() - dev.brake()
		if absf(squeeze) > 0.1:
			paper_map.zoom_by(pow(4.0, squeeze * get_physics_process_delta_time()))
	if dev.just_pressed("map_next"):
		paper_map.cycle_stamp(1)
		Sfx.play3d("tick", head.global_position, -8.0)
	elif dev.just_pressed("map_prev"):
		paper_map.cycle_stamp(-1)
		Sfx.play3d("tick", head.global_position, -8.0)


# --- the barn maze's plan (round 3) ---------------------------------------------------

func open_plan(m: BarnMaze) -> void:
	if maze_plan == null:
		return
	maze_plan.maze = m
	maze_plan.player = self
	_plan_t = 0.0
	set_plan_open(true)


func set_plan_open(open: bool) -> void:
	if open != plan_open:
		Sfx.play3d("paper_open" if open else "paper_close", head.global_position, -4.0)
	plan_open = open
	if maze_plan != null:
		maze_plan.visible = open
		maze_plan.draw_t = 0.0
		maze_plan.queue_redraw()
	if open and prompt_text != "":
		prompt_text = ""
		prompt_changed.emit("")


## Hold E: draw in what the walker found. Click / A: a pencil cross (S15);
## right-click / X: rub one out. M / D-Down (or E with nothing new) puts it away.
func _plan_controls(dt: float) -> void:
	_plan_t += dt
	var m := maze_plan.maze
	if m == null or seat != null or global_position.distance_to(m.get_parent().global_transform * Vector3(12.7, 13.2, -4.1)) > 4.0:
		set_plan_open(false)
		return
	if _plan_t < 0.3:
		return                         # the E that opened it
	if dev.just_pressed("map"):
		set_plan_open(false)
		return
	if dev.held("interact") and not m.pending.is_empty():
		maze_plan.draw_t += dt
		if maze_plan.draw_t >= MazePlan.DRAW_S:
			maze_plan.draw_t = 0.0
			m.draw_pending()
			Sfx.play3d("page", head.global_position, -2.0)
			say("You draw in what they've found.", 2.0)
	else:
		maze_plan.draw_t = 0.0
		if dev.just_pressed("interact") and m.pending.is_empty():
			set_plan_open(false)
			return
	if dev.just_pressed("map_place"):
		m.add_cross(maze_plan.cursor_cell())
		Sfx.play3d("tick", head.global_position, -6.0)
	elif dev.just_pressed("map_remove"):
		if m.remove_cross(maze_plan.cursor_cell()):
			Sfx.play3d("page", head.global_position, -8.0)


## This character's own thought, in a bubble in their view (ui/ThoughtBubble.gd); `key`: the key that helps; `while_true`:
## what has to stay true for it to make sense (List 17: "the engine is off" stood there with the engine on).
func think(text: String, seconds := 2.5, key := "", while_true := Callable()) -> void:
	thought_while = while_true
	thought = text
	thought_key = key
	thought_t = seconds


func _still_true() -> void:
	if thought_t > 0.0 and not thought_while.is_null() and not Plant.on("stale_thoughts") \
			and not (thought_while.is_valid() and thought_while.call()):
		thought_t = 0.0


func say(text: String, seconds := 6.0) -> void:
	message.emit(text, seconds)
	Sfx.play3d("page", head.global_position, -10.0)


## The key is held on `_using`, and it is still within reach.
func _at_work() -> bool:
	return is_instance_valid(_using) and holding("interact") and (_using as Node3D).global_position.distance_to(head.global_position) < 3.0


## A rose petal looked at comes first, whatever is in the hands (or on the rope); nothing is put down for it (List 15).
func _petal_first() -> bool:
	if (held == null and towing == null) or seat != null or guiding != null or _at_work() or not ray.is_colliding():
		return false
	var n := _find_interactable(ray.get_collider())
	if n == null or not n.has_meta("petal") or (n.get_meta("blocked_fn") as Callable).call(self) != "":
		return false
	_using = null
	if held != null:
		held.pouring = false
	var text := "[%s]  %s     [%s]  %s" % [dev.glyph("interact"), n.get_meta("prompt"), dev.glyph("drop"), "Drop" if held != null else "Let go"]
	if text != prompt_text:
		prompt_text = text
		prompt_changed.emit(text)
	current_target = n
	if dev.just_pressed("interact"):
		(n.get_meta("callback") as Callable).call(self)
	elif dev.just_pressed("drop"):
		if towing != null:
			towing.let_go(self)
		else:
			drop_held()
	return true


func _nothing_for_held(col: Object) -> bool:
	if col is Carryable:
		return (col as Carryable).stowed_in != null
	var a := col as Area3D
	return a != null and a.get_meta("see_through", false) \
		and (not a.has_meta("held_prompt_fn") or (a.get_meta("held_prompt_fn") as Callable).call(self, held) == "") \
		and (not a.has_meta("held_blocked_fn") or (a.get_meta("held_blocked_fn") as Callable).call(self, held) == "")


## While carrying: E uses the item on what you are looking at (pour, stow, put it down on a table...) and never drops it;
## X lets go of it; throw flings it.
## A target's optional "held_blocked_fn" (player, item) says why the item is no use there: shown without a key; X and
## throw work as always.
func _scan_holding() -> void:
	var ctx: Node = null
	var ctx_text := ""
	var no := ""
	# a tool on the door, or its empty place, with no word for what is held lets the aim past it: the wheel's place lies behind
	var past: Array[CollisionObject3D] = []
	while ray.is_colliding() and past.size() < 3 and _nothing_for_held(ray.get_collider()):
		past.append(ray.get_collider())
		ray.add_exception(past[-1])
		ray.force_raycast_update()
	for sc in past:
		ray.remove_exception(sc)
	if ray.is_colliding():
		var n := ray.get_collider() as Node
		while n != null and not n.has_meta("held_prompt_fn") and not n.has_meta("held_blocked_fn"):
			n = n.get_parent()
		if n != null and n.has_meta("held_blocked_fn"):
			no = (n.get_meta("held_blocked_fn") as Callable).call(self, held)
		if n != null and no == "" and n.has_meta("held_prompt_fn"):
			ctx_text = (n.get_meta("held_prompt_fn") as Callable).call(self, held)
			if ctx_text != "":
				ctx = n
	# a hold that is going goes on with the aim a little off the thing: its line and bar stay (List 15)
	if ctx == null and no == "" and _at_work():
		ctx_text = (_using.get_meta("held_prompt_fn") as Callable).call(self, held) if _using.has_meta("held_prompt_fn") else ""
		if ctx_text != "":
			ctx = _using
	# a stuck driver: one free hand is enough to wave
	var stuck: Node = null
	var full := false
	if ctx == null and no == "":
		var knot: Node = get_tree().get_first_node_in_group("jam")
		stuck = knot.call("waved_at", self) if knot != null else null
		if stuck != null:
			ctx_text = knot.call("prompt_for", self, stuck)
			if not hand_free():
				full = true
				stuck = null
	# a door looked at is what the key is for, whatever is in the hands (List 13, 10)
	var door: Node = null
	if ctx == null and no == "" and stuck == null and ray.is_colliding():
		door = Doors.seen(self, _find_interactable(ray.get_collider()))
		if door != null:
			full = false
			no = Doors.blocked(self, door)
			if no != "":
				door = null
	var act := "interact"
	if ctx != null:
		act = Hands.act_of(ctx, ctx_text)
	elif door != null:
		act = Hands.act_of(door, Doors.label(self, door))
	var top := Hands.top_seen(self) if ctx == null and no == "" and stuck == null and door == null and guiding == null and not held is CardboardBox else {}
	var text := ""
	if door != null:
		text = "[%s]  %s     [%s]  %s" % [dev.glyph(act), Doors.label(self, door), dev.glyph("throw"), "Fire a flare" if held.has_method("fire") else "Throw"]
	elif ctx != null or stuck != null:
		text = "[%s]  %s" % [dev.glyph(act), ctx_text]
		if stuck != null:
			text += "     [%s]  %s" % [dev.glyph("throw"), "Fire a flare" if held.has_method("fire") else "Throw"]
	elif no != "":
		text = no
	elif not top.is_empty():
		text = "[%s]  Put the %s down here     [%s]  Drop" % [dev.glyph("interact"), held.item_name, dev.glyph("drop")]
	else:
		text = "%s     [%s]  Drop     [%s]  Throw" % [held.label().capitalize(), dev.glyph("drop"), dev.glyph("throw")]
		if held.has_method("fire"):
			text = "%s     [%s]  Drop     [%s]  Fire a flare" % [held.label().capitalize(), dev.glyph("drop"), dev.glyph("throw")]
		if held is CardboardBox:
			text = "Cardboard box     [%s]  Get under it     [%s]  Drop     [%s]  Throw" % [dev.glyph("interact"), dev.glyph("drop"), dev.glyph("throw")]
			var bq := _box_partner_target()
			if bq != null:
				text = "[%s]  Put the box over P%d     [%s]  Throw" % [dev.glyph("interact"), bq.index + 1, dev.glyph("throw")]
		if held is BatteryPack:
			text = "[%s]  Fit the batteries in your torch     [%s]  Drop" % [dev.glyph("flashlight"), dev.glyph("drop")]
	if full:
		text += "\nBoth hands are full: put it down to signal"
	if _near_upset_van() != null:
		text += "\n[%s]  Right the van" % dev.glyph("recover")
	if text != prompt_text:
		prompt_text = text
		prompt_changed.emit(text)
	current_target = ctx if ctx != null else (door if door != null else stuck)
	_right_the_van()
	if guiding != null:
		return                       # the free hand is busy with a driver

	if dev.just_pressed("throw") and not (ctx != null and ctx.has_meta("pour")):     # at the filler a can is poured, never thrown
		throw_held()
		return
	if dev.just_pressed("drop"):
		drop_held()
		return
	if dev.just_pressed(act):
		if ctx != null:
			_using = ctx
			_use_held(act, true)
		elif door != null:
			Doors.use(self, door)
		elif stuck != null:
			(stuck.get_meta("callback") as Callable).call(self)
		elif held is CardboardBox:
			var bq2 := _box_partner_target()
			if bq2 != null:
				box_partner(bq2)
			else:
				enter_box()
		elif not top.is_empty():
			Hands.put_down(self, top)
		return
	if _using != null:
		# Keep pouring while E is held and you are still right there, even if
		# the aim wobbles off the (small) target for a moment.
		var still_there := _using == ctx or (is_instance_valid(_using) and (_using as Node3D).global_position.distance_to(head.global_position) < 3.0)
		if holding("interact") and still_there and held != null:
			_use_held("interact", false)
			if held != null:  # an action may consume the carried item
				held.pouring = _using.has_meta("pour")
			else:
				_using = null
		else:
			_using = null
			if held != null:
				held.pouring = false


## One tick of what is in the hand on `_using`; the same thing asking for something else after it = that hold is done.
func _use_held(act: String, first: bool) -> void:
	var on := _using
	var item := held
	var was := Hands.job_of(self, on, item)
	hold_job.tick(self, on)
	(on.get_meta("held_action") as Callable).call(self, item, get_physics_process_delta_time(), first)
	var still := is_instance_valid(item) and held == item
	_hold_ended(act, was, Hands.job_of(self, on, item) if still else "", on)


# --- carrying ------------------------------------------------------------------

## One hand is free to wave: nothing in them, or a thing carried in the other.
func hand_free() -> bool:
	return held == null or not (held.two_handed or held is CardboardBox or held is SpareWheel or held.mass >= 24.0)


## Where a held item is steered to: low and to the right of the view, so it
## never covers the crosshair or what you are about to use it on. Heavier
## things hang lower; two-handed things are carried out in front.
func hold_point(item: Carryable) -> Vector3:
	var xf := head.global_transform
	var fwd := -xf.basis.z
	var right := xf.basis.x
	if item.two_handed:
		return xf.origin + fwd * 1.6 + Vector3.DOWN * 0.7
	# pouring: bring it down to just above the filler you are using
	if item.pouring and is_instance_valid(_using):
		return (_using as Node3D).global_position + Vector3.UP * 0.25 + right * 0.1
	# really heavy things (a 25 kg stone) are hugged at the belly, level,
	# wherever you look: held out where you looked, a stone carried up the
	# sloping deck with eyes down was pushed into the deck,
	# lagged and was let go (#5, 2026-10-17)
	if item.mass >= 24.0:
		var flat := Vector3(fwd.x, 0.0, fwd.z).normalized()
		return xf.origin + flat * 0.75 + right * 0.2 + Vector3.DOWN * 0.8
	var sag := lerpf(0.42, 0.72, item.heaviness())
	return xf.origin + fwd * 1.0 + right * 0.42 + Vector3.DOWN * sag


## What the feet are on: road, gravel track, wood (decks, crates, boards) or grass.
## 1 normally; SLIME_SLOW while covered in sludge, easing back to 1 over the
## last SLIME_EASE seconds.
func slow() -> float:
	if slime_t <= 0.0:
		return 1.0
	if slime_t >= SLIME_EASE:
		return SLIME_SLOW
	return lerpf(1.0, SLIME_SLOW, slime_t / SLIME_EASE)


## Covered in sludge for `seconds` (0 = clean). Your partner sees you brown.
func slime(seconds: float) -> void:
	slime_t = maxf(0.0, seconds)
	if seconds > 0.0 and is_inside_tree():
		Sfx.play3d("squelch", global_position + Vector3.UP, 4.0, 0.1, 0.7)
	if _sludge_mat == null:
		_sludge_mat = ToonMat.make(Color(0.36, 0.30, 0.22), 0.02)
	for mi in body.meshes():
		mi.material_override = _sludge_mat if slime_t > 0.0 else null


## Under the standpipe: `rinse_s` of rinsing washes off all `total` s of it.
func rinse(dt: float, rinse_s: float, total: float) -> void:
	if slime_t <= 0.0:
		return
	slime_t -= dt * total / rinse_s
	if fmod(slime_t, 1.5) < dt * total / rinse_s:
		Sfx.play3d("pour_glug", global_position + Vector3.UP, -6.0)
	if slime_t <= 0.0:
		slime(0.0)
		say("Rinsed off. Soaked, but you can move properly again.", 3.0)


func _step_sound() -> String:
	return "squelch" if slime_t > 0.0 else _surface_step()


## A drip of sludge on the ground where you stand, fading away.
## Into the river (#5): splash, drop whatever you held (it sinks), and swim
## for `bank` with your head just above the water `water_y`.
func fall_in_water(water_y: float, bank: Vector3) -> void:
	if swimming or seat != null:
		return
	leave_box(false)
	ladder = null
	drop_held()
	set_map_open(false)
	set_phone_open(false)
	cancel_phone_charging(false)
	journal_open = false
	knocked_t = 0.0
	cam_roll = 0.0
	_mesh_root.rotation = Vector3.ZERO
	swimming = true
	_swim_to = bank
	_swim_y = water_y - 1.3
	_swim_t = 0.0
	velocity = Vector3.ZERO
	_plan_vel = Vector2.ZERO
	Sfx.play3d("splat", global_position + Vector3.UP, 6.0, 0.1, 0.5)
	Sfx.play3d("gurgle", global_position + Vector3.UP, 2.0)
	_splash(Vector3(global_position.x, water_y, global_position.z))
	Hearing.emit(global_position, Hearing.LANDING, "splash")
	say("SPLASH! Into the river. It's freezing - swim for the bank!", 4.0)


func _swim(delta: float) -> void:
	_swim_t += delta
	_pose_avatar(delta)
	rotation.y = yaw
	head.rotation = Vector3(pitch, 0, 0)
	eye_height = lerpf(eye_height, STAND_HEIGHT - 0.16, 0.2)
	head.position = Vector3(0, eye_height, 0)
	var to := _swim_to - global_position
	to.y = 0.0
	if to.length() < 0.7:
		swimming = false
		global_position = _swim_to + Vector3.UP * 0.1
		velocity = Vector3.ZERO
		reset_physics_interpolation()
		wet_t = WET_S
		_shiver_t = 2.0
		say("You drag yourself out onto the bank, soaked through and shivering.", 4.0)
		return
	var p := global_position + to.normalized() * minf(SWIM * delta, to.length())
	var g := Landscape.ground(p.x, p.z)
	p.y = maxf(_swim_y + sin(_swim_t * 2.6) * 0.06, g)
	global_position = p
	bob_offset = Vector3(0, sin(_swim_t * 2.6) * 0.05, 0)
	cam_roll = sin(_swim_t * 1.3) * 0.03
	if fmod(_swim_t, 1.1) < delta:
		Sfx.play3d("gurgle", global_position + Vector3.UP * 1.3, -8.0, 0.15)


## Soaked: you drip where you walk and shiver now and then.
func _wet(delta: float, planar: float) -> void:
	wet_t -= delta
	_wet_drip -= delta
	if _wet_drip <= 0.0 and is_on_floor():
		_wet_drip = 0.4 if planar > 0.4 else 1.0
		_drip(Color(0.32, 0.40, 0.48, 0.55))
	_shiver_t -= delta
	if _shiver_t <= 0.0:
		_shiver_t = randf_range(5.0, 8.0)
		_shake_t = 0.18
	if wet_t <= 0.0:
		say("You've stopped dripping. Still cold, though.", 3.0)


static func _splash(at: Vector3) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var root := tree.get_first_node_in_group("world_root") if tree else null
	if root == null:
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 40
	p.lifetime = 1.2
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 35.0
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 5.5
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.0
	var sm := SphereMesh.new()
	sm.radius = 0.08
	sm.height = 0.16
	sm.radial_segments = 6
	sm.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.92, 0.98, 0.8)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = mat
	p.mesh = sm
	root.add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)


## The leg-up (fun mechanic 5, learned at the far hut): your partner crouched right in front of
## you, both on your feet, your hands free: your jump goes off their back.
## Works anywhere from then on.
func _legup_partner() -> PlayerRig:
	if crouching or held != null or seat != null or in_box or swimming:
		return null
	for n in get_tree().get_nodes_in_group("player"):
		var q := n as PlayerRig
		if q == self or q.seat != null or not q.crouching or q.swimming or q.knocked_t > 0.0 or not q.is_on_floor():
			continue
		var d := q.global_position - global_position
		# level with you, or up to a crate's height above (crouched on it)
		if d.y > -0.4 and d.y < 0.75 and Vector2(d.x, d.z).length() < 1.1:
			return q
	return null


## Your partner just jumped up off your back.
func boosted(by: PlayerRig) -> void:
	_shake_t = 0.18
	pitch = clampf(pitch - 0.08, -PITCH_LIMIT, PITCH_LIMIT)
	Sfx.play3d("hit_soft", global_position + Vector3.UP * 0.8, -2.0)
	say("Oof! P%d jumps up off your back." % (by.index + 1), 2.0)


func _drip(col := Color(0.30, 0.25, 0.18, 0.9)) -> void:
	var root := get_tree().get_first_node_in_group("world_root")
	if root == null:
		return
	var m := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	var r := randf_range(0.08, 0.16)
	disc.top_radius = r
	disc.bottom_radius = r
	disc.height = 0.01
	disc.radial_segments = 8
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	disc.material = mat
	m.mesh = disc
	root.add_child(m)
	m.global_position = global_position + Vector3(randf_range(-0.2, 0.2), 0.03, randf_range(-0.2, 0.2))
	var tw := m.create_tween()
	tw.tween_interval(6.0)
	tw.tween_property(m, "transparency", 1.0, 4.0)
	tw.tween_callback(m.queue_free)


func _surface_step() -> String:
	var floor_body: Object = null
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y > 0.6:
			floor_body = c.get_collider()
	if floor_body != null and (floor_body as Node).name != "Terrain":
		return "step_wood"
	var d := Landscape.road_distance(global_position.x, global_position.z)
	if d < Landscape.ROAD_HALF + 0.5:
		var r = Landscape.network.nearest(global_position.x, global_position.z)["road"] if Landscape.network else null
		return "step_gravel" if r != null and r.surface == "gravel" else "step_road"
	return "step_grass"


func pick_up(item: Carryable) -> void:
	if held != null or seat != null:
		return
	if not item.holders.is_empty() and not item.two_handed:
		return
	held = item
	item.grab(self)
	ray.add_exception(item)
	Sfx.play3d("pickup", item.global_position, -4.0)
	if inside != null:
		inside.take_in_hand(self)


func drop_held() -> void:
	if held == null:
		return
	var it := held
	held = null
	_using = null
	it.pouring = false
	ray.remove_exception(it)
	it.release(self)
	Sfx.play3d("drop", it.global_position, -8.0)


## Slowed by a load they had no swing to get over a low edge: with a full can one stood stuck at P2's front step, where
## the drive begins 0.1 m higher (List 13, 10). They lift their feet over it. With empty hands too: P2 caught there and in
## the shed's door as well, now and then (Dec 29).
const LIP := 0.16
func _over_lip() -> void:
	var go := Vector3(velocity.x, 0.0, velocity.z)
	if go.length() < 0.3 or Plant.on("carry_jams"):
		return
	go = go.normalized() * 0.10
	var hit := KinematicCollision3D.new()
	if not test_move(global_transform, go, hit) or not hit.get_collider() is StaticBody3D:
		return
	if hit.get_normal().y > 0.7 and get_real_velocity().length() > 0.3:
		return                       # a slope: that is walked, not stepped over (standing still on it: caught in a floor's seam)
	var up := global_transform.translated(Vector3.UP * LIP)
	if test_move(global_transform, Vector3.UP * LIP) or test_move(up, go):
		return
	if test_move(up.translated(go), Vector3.DOWN * LIP, hit) and hit.get_normal().y > 0.7:
		global_position.y += LIP - hit.get_travel().length() + 0.01


## Both hands full: the hip against the door.
func bump_hip() -> void:
	var ahead := Vector3(0, 0, -1).rotated(Vector3.UP, yaw)
	_plan_vel += Vector2(ahead.x, ahead.z) * 1.2
	cam_roll += 0.05
	Sfx.play3d("hit_soft", global_position + ahead * 0.5 + Vector3.UP * 0.9, -6.0)


const THROW_S := 0.26
var _throw_t := 0.0                    ## s left of the body's swing behind a throw (only seen: the throw has left already)


func throw_held() -> void:
	if held == null:
		return
	if held.has_method("fire"):
		held.fire(self)          # the flare gun: the throw button fires it
		return
	var it := held
	held = null
	_using = null
	it.pouring = false
	ray.remove_exception(it)
	it.throw_from(self, -head.global_transform.basis.z)
	_throw_t = THROW_S
	body.throwing = 1.0
	Sfx.play3d("pluck", it.global_position, -4.0, 0.08, lerpf(1.25, 0.6, it.heaviness()))
	if it.heaviness() > 0.15:
		cam_roll += 0.03


## The camper, if it is tipped over and this player is in it or close by.
func _near_upset_van():
	var van = vehicle
	if van == null:
		for c in get_tree().get_nodes_in_group("camper"):
			if (c as Node3D).global_position.distance_to(global_position) < 9.0:
				van = c
	if van != null and van.is_upset():
		return van
	return null


## With full hands too: it was not to be had while holding anything (List 12).
func _right_the_van() -> void:
	if dev.just_pressed("recover") and not _editing_naresh():
		var van = _near_upset_van()
		if van != null:
			van.recover()


# --- travel journal ---------------------------------------------------------------

func _van_parked() -> bool:
	return vehicle != null and vehicle.linear_velocity.length() < 0.3


func _open_journal() -> void:
	set_map_open(false)
	journal_open = true
	journal_page = 0
	Sfx.play3d("paper_open", head.global_position, -4.0)
	journal_confirm = false
	journal_note = ""
	if prompt_text != "":
		prompt_text = ""
		prompt_changed.emit("")


func _journal_controls() -> void:
	if not _van_parked() or seat == null:
		journal_open = false
		return
	var up := dev.just_pressed("menu_up") or (dev.kind == InputDevice.Kind.KBM and dev.just_pressed("fwd"))
	var down := dev.just_pressed("menu_down") or (dev.kind == InputDevice.Kind.KBM and dev.just_pressed("back"))
	# A / D (pad: D-Left) turn to Naresh's notes and back
	var flip := dev.just_pressed("left") or dev.just_pressed("right") if dev.kind == InputDevice.Kind.KBM else dev.just_pressed("headlights")
	if flip:
		journal_page = 1 - journal_page
		Sfx.play3d("page", head.global_position, -8.0)
	if journal_page == 1:
		if dev.just_pressed("journal") or dev.just_pressed("menu_back"):
			journal_open = false
		return
	if up or down:
		journal_sel = wrapi(journal_sel + (1 if down else -1), 0, SaveGame.SLOTS)
		journal_confirm = false
		journal_note = ""
	if dev.just_pressed("journal") or dev.just_pressed("menu_back"):
		journal_open = false
		return
	if dev.just_pressed("menu_ok") or dev.just_pressed("interact"):
		var st := get_tree().get_first_node_in_group("story") as Story
		if st == null or st.roses() < 1:
			journal_note = "You have no Memory Rose to spend."
			return
		var no: String = get_tree().current_scene.save_block()
		if no != "":
			journal_note = no
			return
		if not journal_confirm:
			journal_confirm = true
			return
		st.roses_spent += 1
		Sfx.play3d("bong", head.global_position, -6.0)
		var boot := get_tree().current_scene
		if SaveGame.write(boot, journal_sel):
			if boot.has_method("mark_saved"):
				boot.mark_saved()
			journal_open = false
			for pl in get_tree().get_nodes_in_group("player"):
				pl.say("You write the day into the travel journal. The Memory Rose crumbles to petals between the pages.\n(Saved to slot %d.)" % (journal_sel + 1), 5.0)
		else:
			st.roses_spent -= 1
			journal_note = "The journal would not take the ink. (Could not write the save file.)"
		journal_confirm = false


const TOO_FAST := "Too fast to get out"


func _can_exit() -> bool:
	return vehicle == null or vehicle.linear_velocity.length() < EXIT_MAX_SPEED


## Out by your own door, if it lets you (forced exits call exit_vehicle themselves).
func _leave_seat() -> void:
	if not _can_exit() and cab_hover != "get_out":      # looked at, the handle says it itself
		think(TOO_FAST + "... maybe brake first.", 2.0)
	if _can_exit() and (not vehicle is Camper or vehicle.door_locks.pull(self, seat_role)):
		SeatClimb.leave(self)


## Dashboard button -> the action whose key does the same thing.
const CAB_KEYS := {"ignition": "ignition", "handbrake": "handbrake", "headlights": "headlights",
	"wipers": "wipers", "cab_light": "cab_light", "nav": "nav_swing", "horn": "horn",
	"swap_seat": "swap_seat", "journal": "journal", "get_out": "enter",
	"blink_l": "blink_l", "blink_r": "blink_r", "hazard": "interact", "gear": "interact", "gear_mode": "interact",
	"radio": "interact", "demist": "interact", "crank": "interact", "flask": "interact", "cup": "interact", "coaster": "interact",
	"give": "interact", "drink": "interact", "mist": "interact", "hand": "interact", "answer": "interact", "ask": "whistle"}
const CAB_AIM := 0.061             ## rad (3.5 degrees): how near the centre of the view a button must be
var cab_hover := ""                ## the dashboard button this player is looking at
var _cab_horn := false             ## the horn button is being held down


## While seated: only the button you're looking at, and its key.
func _seated_prompt() -> String:
	var cab := _cab()
	if cab == null or cab_hover == "":
		return ""
	var label := String(cab.call("label_for", cab_hover))
	if cab_hover == "get_out" and not _can_exit():
		return TOO_FAST              # no key: it would do nothing
	if cab_hover == "get_out" and vehicle is Camper:
		label = vehicle.door_locks.prompt(seat_role, label)
	var action := String(CAB_KEYS[cab_hover])
	if cab_hover == "gear" and vehicle.gearbox.manual and seat_role == "driver":
		action = "gear_hand"
	elif Gearbox.on_pad(dev) and ((cab_hover == "headlights" and vehicle.blinkers.owns_dpad(self)) \
			or (cab_hover in ["blink_l", "blink_r"] and not vehicle.blinkers.owns_dpad(self)) \
			or (cab_hover == "swap_seat" and vehicle.gearbox.owns_bumpers(self))):
		action = "interact"          # its shortcut has the other job just now; the button itself always works
	var key := dev.glyph(action)
	return label if key == "?" else "[%s]  %s" % [key, label]


func _cab() -> Node3D:
	if vehicle == null:
		return null
	var c: Variant = vehicle.get("cab")
	return c as Node3D if is_instance_valid(c) else null


func _set_cab_hover(id: String) -> void:
	if id == cab_hover:
		return
	cab_hover = id
	var cab := _cab()
	if cab == null:
		return
	# the van shows one lit button: letting go of mine gives it back to my partner's
	var lit := id
	if lit == "":
		var other: PlayerRig = vehicle.passenger if seat_role == "driver" else vehicle.driver
		if other != null and other != self:
			lit = other.cab_hover
	cab.call("hover", lit)


## The button nearest the centre of the view, "" for none.
func _find_cab_button() -> String:
	var cab := _cab()
	if cab == null or map_open or plan_open or phone_open or journal_open or wheel_open or phone_charging or zoom > 1.2:
		return ""
	# from the seat, not the camera: the camera is a frame behind a moving van
	var view := seat.global_transform * VanMirrors.seat_view(self, _seat_yaw, pitch)
	var toys: CabToys = vehicle.toys if vehicle is Camper else null
	if toys != null and toys.look_first(self, view) != "":
		return toys.look_first(self, view)
	var best := ""
	var best_a := CAB_AIM
	for b in cab.get("buttons"):
		var n := b as Node3D
		if n == null or not n.is_visible_in_tree():
			continue
		var id := String(n.get_meta("cab_id", ""))
		# the passenger has no ignition; the horn only by reaching over for it (CabToys)
		if not CAB_KEYS.has(id) or (seat_role != "driver" and id in ["ignition", "blink_l", "blink_r"]):
			continue
		if String(n.get_meta("door_role", seat_role)) != seat_role:
			continue             # the other seat's door
		var a := (-view.basis.z).angle_to(n.global_position - view.origin)
		if a < best_a:
			if toys != null and not toys.allowed(self, id):
				continue
			best_a = a
			best = id
	return best if best != "" or toys == null else toys.look(self, view)


## Dashboard buttons: look at one and click (pad: the interact button).
## True when a press was used up, so nothing else reads it this tick.
func _cab_controls() -> bool:
	_set_cab_hover(_find_cab_button())
	if vehicle is Camper and not journal_open:
		if vehicle.toys.first_press(self):
			return true
		vehicle.toys.controls(self)
	if not journal_open:
		if dev.just_pressed("wipers"):
			_press_cab("wipers")
		if dev.just_pressed("cab_light"):
			_press_cab("cab_light")
	# "map_place" is the left mouse button alone ("throw" is also G). An online
	# partner's mouse arrives as both together, whatever device they play on.
	var mouse := dev.kind == InputDevice.Kind.KBM or (dev is RemoteInput and dev.held("throw") and dev.held("map_place"))
	var action := "map_place" if mouse else "interact"
	# E works the button you look at too: it used to throw you out of the van (the user, 2026-12-23)
	if cab_hover != "horn" or not (dev.held(action) or dev.held("interact")):
		_cab_horn = false
	var clicked := cab_hover != "" and (dev.just_pressed(action) or dev.just_pressed("interact"))
	if clicked:
		if cab_hover == "horn" and seat_role == "driver":
			_cab_horn = true
			_cab().call("press", "horn")
		else:
			_press_cab(cab_hover)
	if _cab_horn and vehicle.attack != null:
		vehicle.attack.honk_for(0.1)
	if seat != null and vehicle != null and not journal_open:
		vehicle.blinkers.controls(self)
		vehicle.gearbox.controls(self, clicked)
	return clicked


## Does what the button's key does, under the same conditions.
func _press_cab(id: String) -> void:
	if vehicle is Camper and vehicle.toys.meddle(self, id):
		return
	var cab := _cab()
	if cab != null:
		cab.call("press", id)
	_do_cab(id)


func _do_cab(id: String) -> void:
	match id:
		"ignition":
			vehicle.toggle_engine()
		"handbrake":
			if vehicle.breath_lock != self or Plant.on("no_breath_lock"):
				vehicle.set_parking_brake(not vehicle.parking_brake)
		"headlights":
			vehicle.set_headlights(not vehicle.headlights_on)
		"wipers":
			if vehicle.has_method("cycle_wipers"):
				vehicle.cycle_wipers()
		"cab_light":
			if vehicle.has_method("toggle_cab_light"):
				vehicle.toggle_cab_light()
		"nav":
			vehicle.swing_nav()
		"blink_r", "blink_l", "hazard":
			vehicle.blinkers.press({"blink_r": 1, "blink_l": 2, "hazard": 3}[id])
		"gear_mode":
			vehicle.gearbox.set_manual(not vehicle.gearbox.manual)
		"swap_seat":
			vehicle.swap_roles()
		"journal":
			if _van_parked():
				_open_journal()
		"get_out":
			_leave_seat()
		_:
			if vehicle is Camper:
				vehicle.toys.press(self, id)


## What lies right under the crosshair with only a zone in the air before it: the tape in the puddle under a split hose
## could not be taken, the zone round the hose said "Leaking, needs tape" (List 12). It wins where the zone has nothing
## to do for empty hands; a small loose thing always.
func _thing_behind_zone() -> Carryable:
	if Plant.on("zone_first"):
		return null
	var xf := ray.global_transform
	var q := PhysicsRayQueryParameters3D.create(xf.origin, xf * ray.target_position, 1 | 8 | Carryable.LAYER, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var van: Camper = null if hit.is_empty() else hit["collider"] as Camper
	if van != null and crouching and not Plant.on("no_reach_under"):
		# crouched by the van you reach under its edge: the line to a roll in the middle met the skirt by 5 cm
		q.exclude = [get_rid(), van.get_rid()]
		hit = get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and not van.is_under(hit["position"]):
			return null
	var thing: Carryable = null if hit.is_empty() else hit["collider"] as Carryable
	if thing == null or not thing.holders.is_empty() or (thing.get_meta("blocked_fn") as Callable).call() != "":
		return null
	return thing if (thing.get_meta("prompt_fn") as Callable).call(self) != "" else null


func _find_interactable(col: Object) -> Node:
	var n := col as Node
	while n != null:
		if n.has_meta("prompt"):
			return n
		n = n.get_parent()
	return null


# --- vehicle -------------------------------------------------------------------

func movement_input() -> Vector2:
	if guiding != null:              # both hands busy with a driver: the feet stay put
		return Vector2.ZERO
	# Raw movement keys still down across Tab belong to the previous player.
	if dev.kind == InputDevice.Kind.KBM and dev.active and not dev._ignore.is_empty():
		return Vector2(int(dev.held("right")) - int(dev.held("left")),
			int(dev.held("fwd")) - int(dev.held("back"))).limit_length(1.0)
	return dev.move()


func set_crane_cab(machine: Node3D, at: Transform3D, restoring := false) -> void:
	crane = machine
	var aboard := crane != null
	# Cab controls skip the on-foot handlers that normally dismiss these.
	if aboard:
		if not Plant.on("crane_stuck_wheel"):
			wheel_open = false
		if not Plant.on("crane_stuck_map"):
			set_map_open(false)
		if plan_open:
			set_plan_open(false)
		if phone_open:
			set_phone_open(false)
	set_seat_body(aboard, at)
	if not restoring:
		Sfx.play3d("door_close" if aboard else "door_open", global_position, -4.0)


func set_seat_body(aboard: bool, at: Transform3D) -> void:
	if climb != null:
		climb.stop()
	velocity = Vector3.ZERO
	_plan_vel = Vector2.ZERO
	bob_offset = Vector3.ZERO
	peek_offset = Vector3.ZERO
	cam_roll = 0.0
	eye_height = SEATED_EYE if aboard else STAND_HEIGHT - 0.16
	head.position = Vector3.UP * eye_height
	yaw = at.basis.get_euler().y
	pitch = -0.12 if aboard else 0.0
	head.rotation = Vector3(pitch, 0, 0)
	global_transform = at
	(get_node("Collider") as CollisionShape3D).disabled = aboard
	_set_seated_pose(aboard)
	reset_physics_interpolation()
	current_target = null
	prompt_text = ""
	prompt_changed.emit("")

## Seating never reparents the player. The body stays in the world with its
## collider switched off and is snapped onto the seat marker every physics tick.
## Reparenting a CharacterBody3D under a moving VehicleBody3D made GodotPhysics
## blow the vehicle apart on exit, and this is simpler besides.
func enter_seat(v, seat_node: Node3D, role: String) -> void:
	if climb != null:                # called directly, it is done at once
		climb.stop()
	if bench != null:
		bench.stand(self)
	if seat != null:
		return
	# the flare gun comes along: onto the van's rack (its "any item" slot), not
	# dropped on the road. Getting in with it left it behind at every boarding
	# (the F8 watched run), so after the tunnel you had none for the mast
	# (and since List 13 whatever else has a place in there)
	if held != null and v is Camper:
		var slot := Doors.place_for(v as Camper, held)
		if slot != null:
			var thing := held
			thing.stow(slot)
			message.emit("The %s goes in the back of the van." % thing.item_name, 3.0)
	drop_held()
	if inside != null:
		inside.leave(self)
	if not through:
		Sfx.play3d("door_close", global_position, -4.0)
	vehicle = v
	seat = seat_node
	seat_role = role
	velocity = Vector3.ZERO
	crouching = false
	_capsule.height = STAND_HEIGHT
	(get_node("Collider") as CollisionShape3D).disabled = true
	head.position = Vector3(0, SEATED_EYE, 0)
	eye_height = SEATED_EYE
	_seat_yaw = 0.0
	pitch = SEATED_PITCH
	bob_offset = Vector3.ZERO
	cam_roll = 0.0
	_set_seated_pose(true)
	_follow_seat()
	reset_physics_interpolation()
	if v.has_method("on_seat_entered"):
		v.on_seat_entered(self, role)


func exit_vehicle() -> void:
	if climb != null:
		climb.stop()
	_set_cab_hover("")
	_cab_horn = false
	if seat == null:
		return
	var v = vehicle
	if not through:
		Sfx.play3d("door_open", global_position, -4.0)
	var exit_xf: Transform3D = v.exit_transform_for(seat_role)
	yaw = exit_xf.basis.get_euler().y
	pitch = 0.0
	global_transform = Transform3D(Basis(Vector3.UP, yaw), exit_xf.origin)
	reset_physics_interpolation()
	head.rotation = Vector3(pitch, 0, 0)
	head.position = Vector3(0, STAND_HEIGHT - 0.16, 0)
	eye_height = STAND_HEIGHT - 0.16
	# Inherit the camper's motion so stepping out of a rolling van does not
	# resolve as a violent interpenetration on the next physics tick.
	velocity = v.linear_velocity
	_plan_vel = Vector2.ZERO
	# The physics takes the new place over a tick later: until then this body still sits inside the van, and turning
	# solid there it kicked a van that had only just stopped. The two pass through each other for that moment.
	if v is Camper and not Plant.on("exit_kick"):
		add_collision_exception_with(v)
		_out_of = v
		_out_ticks = 3
	(get_node("Collider") as CollisionShape3D).disabled = false
	_set_seated_pose(false)
	if v.has_method("on_seat_exited"):
		v.on_seat_exited(self, seat_role)
	seat = null
	vehicle = null
	seat_role = ""


## A menu jump: end whatever this player is in or doing, so nothing carries on
## at the new place. Torch, phone charge, binoculars and photos stay as they are.
## A running Taken is not ended here: cancel it first (DevMenu does).
func let_go_of_everything() -> void:
	if Plant.on("menu_no_let_go"):
		return
	leave_box(false)
	drop_held()
	_using = null
	_slow_use_t = 0.0
	_slow_use_target = null
	ladder = null
	if crane != null:
		crane.leave(self)
	if bench != null:
		bench.stand(self)
	if towing != null:
		towing.let_go(self)
	exit_vehicle()
	if inside != null:
		inside.step_out(self)
	force_exit = false
	set_map_open(false)
	set_plan_open(false)
	set_phone_open(false)
	cancel_phone_charging(false)
	journal_open = false
	journal_confirm = false
	wheel_open = false
	swimming = false
	knocked_t = 0.0
	taken_hold = 0.0
	taken_grace = 0.0
	_butt_wind = 0.0
	_butt_t = 0.0
	dazed_t = 0.0
	straw_t = 0.0
	_smoke_white_t = 0.0
	flash_dazzle_t = 0.0
	wet_t = 0.0
	_shiver_t = 0.0
	_shake_t = 0.0
	_shove = Vector3.ZERO
	bob_offset = Vector3.ZERO
	peek_offset = Vector3.ZERO
	cam_roll = 0.0
	whiteout = 0.0
	fade_color = WHITE_FADE
	_mesh_root.rotation = Vector3.ZERO
	slime(0.0)
	velocity = Vector3.ZERO
	_plan_vel = Vector2.ZERO
	if _knock_van != null and is_instance_valid(_knock_van):
		remove_collision_exception_with(_knock_van)
	_knock_van = null
	if dev != null:
		dev.kept.clear()


## Hides the note and the speech line on this player's HUD.
func clear_messages() -> void:
	messages_cleared.emit()


func _follow_seat() -> void:
	global_transform = Transform3D(seat.global_transform.basis, seat.global_position)
	body.look(pitch, _seat_yaw)
