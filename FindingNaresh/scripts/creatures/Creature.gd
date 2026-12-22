class_name Creature
extends CharacterBody3D

## One of them (design/CREATURES.md). Tall, thin, hard to see straight on, two
## glowing eyes. It never hurts anyone; it takes things away. It sees (no cones
## drawn: you read its eyes and hear its whine) and hears (`Hearing`), and one
## suspicion value from 0 to 1 decides what it does:
##   0-0.3 wander its patrol, 0.3-0.7 curious (walks to what it noticed),
##   0.7-1 searching (faster, around that spot), 1 takes: straight for you.
## It gives up a chase 10 s after losing sight of you.
## The van draws it (its engine, its lights, seeing it move): it circles it
## within 15 m and does it harm while it stays (VanAttack), until the van
## drives off or goes under the tarp.
## They follow Naresh (design/NARESH.md): within 60 m one drifts towards him
## and circles him; if nobody is within 12 m of him it walks in and takes him.

signal took(player: PlayerRig)

enum State { WANDER, CURIOUS, SEARCH, TAKE, VAN }

const BODY_R := 0.3               ## its collision capsule's radius (tests measure clearances against it)
const FOV_DEG := 110.0
const CLOSE_SENSE := 3.0          ## m; nearer than this it notices you whatever you do
const CATCH := 1.5
const SPEED := {State.WANDER: 1.3, State.CURIOUS: 1.9, State.SEARCH: 3.2, State.TAKE: 7.0, State.VAN: 1.6}
const RISE_NEAR := 1.0 / 1.5      ## suspicion per second when seen at 10 m
const RISE_EDGE := 1.0 / 4.0      ## ... at the edge of sight
const FALL := 0.07                ## per second when nothing is noticed
const SOUND_STEP := 0.25          ## a sound raises it a step, never past SOUND_CAP
const LURE_STEP := 0.35           ## a loud one (a thrown thing landing) is enough to go and look
const BOX_RISE := 1.0 / 1.5       ## per second while it watches a box move
const BOX_CAP := 0.65             ## a moving box makes it curious, never more
const BOX_STARE := 4.5            ## m; it walks up to a box that moved this close, and stares
const SOUND_CAP := 0.9            ## sounds alone make it search, only sight makes it take
## #7 the watchtower (review #6): the ramp's creak and the gulls' screech carry 25-30 m but are plain sounds (one step:
## the first never sends it searching); a shell's click makes it stop and look, never walk over ("a helper only")
const EVENT_STEP := {"creak": 0.25, "gulls": 0.25, "shell": 0.25}
const EVENT_CAP := {"shell": 0.29}
const GIVE_UP := 10.0             ## s after losing sight of the one it chases
const ATTEND := 2.5               ## s it stops and stares towards anything it noticed
const SIGHT_HZ := 10.0
const VAN_ORBIT := 7.0            ## m from the van's middle while it circles it
const VAN_LIT := [40.0, 80.0, 80.0]   ## m it notices headlights from (day / dusk / night)
const VAN_MOVING := 45.0          ## m it notices the van moving from
const VAN_MEMORY := Vector2(20.0, 40.0)   ## s of interest after it last noticed the van
const NARESH_DRAW := 60.0         ## m; within this it drifts towards Naresh
## On the return (from the storm, F3; design/CREATURES.md) they're drawn from
## 120 m, keep after him to 300 m once they are, drift slowly (a decoy buys
## time), and go for him even sat in the van (they can't take him there).
static var on_return := false
const RETURN_DRAW := 120.0
const RETURN_KEEP := 300.0
const RETURN_DRIFT := 0.9         ## m/s
## Places reached only one way (the village jetty): {box: AABB, entry: Vector3}.
## A creature going for something inside walks to the entry first.
static var funnels: Array = []
var _following := false
## Walks its patrol and never drifts to Naresh (one shut in the tunnel's
## gallery would press against the wall towards him in the van).
var keeps_post := false
var _lure_at := Vector3.ZERO
var _lure_t := 0.0
## A flare (FlareGun): it runs from it and keeps away, ignoring everything.
var scared_t := 0.0
var _scare_from := Vector3.ZERO
const FLEE := 80.0                ## m from the flare it runs to
const NARESH_ORBIT := 7.0         ## m; it circles him while he isn't alone
const HEIGHT := 2.6
const GRAVITY := 22.0

var patrol := PackedVector3Array()   ## wander path (loops); empty = stand
var light := 0                       ## 0 day, 1 dusk, 2 night (sight ranges shrink)
var suspicion := 0.0
var state := State.WANDER
var last_noticed := Vector3.ZERO
var target: PlayerRig = null         ## the player it is after
var seen_now: Array = []             ## players it can see right now (tests read this)
var box_moved := false               ## it is watching a box move right now (tests read this)
var _box_notice := false             ## what it last noticed was a box
var _item_ms := -99999               ## when and where the last item it heard landed
var passive := false                 ## only walks its patrol and shows itself (a glimpse)
var sight_cap := INF                ## the furthest it can see anyone now (fog: the ghat sets it)
var dormant := false                 ## switched off (the Naresh gym's creature switch)
var naresh_drawn := false            ## drifting towards Naresh right now (tests read this)
var goal_now := Vector3.ZERO          ## where it's heading this frame (the live line shows it)
## Stuck against something on its straight line (it has no path planning):
## wanting to move but not moving for STUCK_S, it steps aside for DETOUR_S,
## then heads on. One stood wedged by the net shed's crate stack for good,
## so the shed side never cleared (the decoy test, 2026-10-03).
const STUCK_S := 1.5
const DETOUR_S := 1.6
const SNAG_LIFT := 0.03                ## a side-step starts this far up (off a ground snag: r1c)
var _stuck_mark := Vector3.INF
var _stuck_t := 0.0
var _detour := Vector3.ZERO
var _detour_t := 0.0
var _detour_side := 1.0
var _detours := 0                     ## sidesteps in a row that didn't free it
## Idea test 1 (notes/idea_tests/nav_spec.md A6; a trial, off by default): a NavigationAgent3D on a baked map. When
## set, it steers at the agent's next path point instead of straight at its goal; the goal, the stop radius (on the
## FINAL goal), the funnels and _unstick stay as they are. null = the straight steering, unchanged. Only the
## NavBench (test code) sets it.
var nav_agent: NavigationAgent3D = null
## adoption A4 (U4 = A): the map the agent routes on. A goal off that mapped ground (the deck, a player beyond the
## patch) is chased the ordinary way (straight, the funnels, _unstick), as before; perception is unchanged.
var nav_map := RID()
var nav_off_goal := false             ## the current goal lies off the map (> NAV_OFF m from it)
const NAV_OFF := 1.0
## adoption A8 (set by its owner, e.g. the coast keeper; -1 = as before: the speed it was going at): a side-step's
## pace and its longest run (m) before it re-aims
var sidestep_speed := -1.0
var sidestep_max := INF
var sidestep_log: Array = []          ## each side-step: {"at": Vector3, "ms": game ms} (tests measure the excursion)
var unstick_sidesteps := 0            ## every side-step _unstick starts (counted always; the trial reads them)
var unstick_hops := 0                 ## every hop back _unstick makes (a stuck event the game hides)
var van_interest := 0.0              ## s left of wanting to be at the van
## A puzzle steering it (the ghat's Problem): called while it has nothing
## else on its mind; returns {"goal": Vector3, "speed": float, "face":
## Vector3} or {}. It still sees and hears players as usual, and leaves the
## van to the puzzle (no van senses of its own, no harm at the van).
var director: Callable
var _dir_speed := -1.0
## Body language (#6, Problem): "stand", "lean" (bends in to look: curious),
## "crouch" (folds down low and sniffs: searching), "slump" (head down,
## shoulders back: it gives up). A puzzle sets these; plain creatures stand.
var pose := "stand"
var look_point := Vector3.INF        ## the head turns to this (within reach of its neck)
var show_interest := -1.0            ## 0..1, eyes and whine follow this when >= 0 (else suspicion)
var face_rate := 2.5                 ## how fast it turns to a director's "face" point
var turn_cap := 0.0                  ## deg/s at most while turning to "face" (0 = no cap)
## #7, the watchtower's keeper (CoastWatch); all off by default, so no other creature changes:
var sight_head := false              ## its field of view is centred on its head (head_forward), not its body
var sight_up_deg := INF              ## someone more than this above its eyes' horizontal isn't seen
## #7 (job 3): false = the engine and the horn don't draw it to the van (the watchtower's keeper: its puzzle decides
## when the van matters, spec L8); a horn is then an ordinary noise
var hears_van := true
var head_yaw := NAN                  ## a puzzle turns the head itself (rad from the body; NAN: look_point)
var fov_deg := FOV_DEG               ## its field of view
var skin_color := Color(0.16, 0.17, 0.2, 0.82)
## #7 L4: someone it catches in a box: called instead of taking them (the keeper lifts the box off and carries it)
var box_catch: Callable
var carrying := false                ## its arms forward, holding something (the keeper's box)
var carry_at := Vector3.INF          ## (its own frame) the middle of what it holds: the hands reach for it
var _arms: Array[Node3D] = []
var _rig: Node3D                     ## everything you see, hinged at the feet
var _head: Node3D
var _lean := 0.0
var _crouch := 0.0
var _slump := 0.0
var _sniff_t := 0.0
var sniffs := 0                      ## sniffs so far (tests read it)
## Where it stands at the start (its first tick): a story jump puts it back
## here, calm (`back_to_post`). One-off creatures (the stall's, the developer
## menu's) are removed by a jump instead: one left on the road after a stall
## came for the van when the user jumped back to the village (2026-10-04).
var home := Vector3.INF
var one_off := false
var _van_memory := randf_range(VAN_MEMORY.x, VAN_MEMORY.y)   ## this one's patience with the van
var _item_at := Vector3.ZERO
var _pi := 0
var _sight_t := 0.0
var _noticed_t := 99.0               ## s since it last noticed anything
var _lost_t := 0.0                   ## s since it last saw its target
var _heard_id := 0
var _search_t := 0.0
var _eyes: Array[MeshInstance3D] = []
var _eye_mat: StandardMaterial3D
var _glow_mat: StandardMaterial3D
var _hum: NoiseLoop


func _ready() -> void:
	add_to_group("creature")
	collision_layer = 32
	collision_mask = 1 | 8 | 64
	set_meta("tag_name", "it")
	_build()
	_heard_id = Hearing.last_id()


func _build() -> void:
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = BODY_R
	cap.height = HEIGHT
	cs.shape = cap
	cs.position = Vector3(0, HEIGHT * 0.5, 0)
	add_child(cs)
	_rig = Node3D.new()
	_rig.name = "Rig"
	add_child(_rig)
	var skin := StandardMaterial3D.new()
	skin.albedo_color = skin_color
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.roughness = 1.0
	_rig.add_child(Build.cyl(0.2, HEIGHT - 0.5, skin, Vector3(0, (HEIGHT - 0.5) * 0.5, 0), Vector3.ZERO, 8, "Body"))
	_rig.add_child(Build.box(Vector3(0.9, 0.08, 0.1), skin, Vector3(0, HEIGHT - 0.75, 0), Vector3(0, 0, 8), "Shoulders"))
	for sx in [-0.42, 0.42]:
		# hinged at the shoulder (the same arm as before: its middle 0.75 m below), so it can hold things out (#7)
		var sh := Node3D.new()
		sh.name = "Shoulder"
		sh.position = Vector3(sx, HEIGHT - 0.75, 0)
		_rig.add_child(sh)
		sh.add_child(Build.cyl(0.05, 1.5, skin, Vector3(0, -0.75, 0), Vector3(0, 0, sx * 6.0), 6, "Arm"))
		_arms.append(sh)
	# the head turns on its own neck (eyes and glow with it)
	_head = Node3D.new()
	_head.name = "HeadPivot"
	_head.position = Vector3(0, HEIGHT - 0.42, 0)
	_rig.add_child(_head)
	_head.add_child(Build.sphere(0.2, skin, Vector3(0, 0.12, 0), Vector3(0.8, 1.25, 0.8), "Head"))
	_eye_mat = StandardMaterial3D.new()
	_eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_eye_mat.albedo_color = Color(0.85, 0.95, 1.0)
	_eye_mat.emission_enabled = true
	_eye_mat.emission = Color(0.7, 0.9, 1.0)
	# a soft additive halo around each eye: the thing you learn to watch for,
	# visible as two points of light well before the body is
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	tex.gradient = g
	_glow_mat = StandardMaterial3D.new()
	_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_glow_mat.albedo_texture = tex
	_glow_mat.albedo_color = Color(0.6, 0.85, 1.0)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.34, 0.34)
	for sx in [-0.07, 0.07]:
		var e := Build.sphere(0.045, _eye_mat, Vector3(sx, 0.15, -0.16), Vector3.ONE, "Eye")
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_head.add_child(e)
		_eyes.append(e)
		var halo := MeshInstance3D.new()
		halo.name = "Glow"
		halo.mesh = quad
		halo.material_override = _glow_mat
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		halo.position = Vector3(sx, 0.15, -0.22)
		_head.add_child(halo)
	if beams:
		_add_beams()
	_hum = NoiseLoop.new()
	_hum.kind = NoiseLoop.Kind.HUM
	_hum.volume_db = -4.0
	_hum.position = Vector3(0, HEIGHT - 0.4, 0)
	add_child(_hum)


## #7 L3: two faint beams from its eyes, along where its head looks, seen in the sea mist (spec L3): a cone 0.03 m at
## the eye to 1.0 m at its end, 14 m long, unshaded, added light, fading out along its length; no collision, no
## shadow, on layer 1 (both players). Strength 0.10 x the mist x (0.5 + 0.5 x how lit its eyes are).
const BEAM_LEN := 14.0
const BEAM_STRENGTH := 0.35
const BEAM_SHADER := "shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 col = vec3(0.62, 0.86, 1.0);
uniform float strength = 0.0;
uniform float half_len = 7.0;
uniform float soft_m = 1.5;
uniform float path_cap = 1.0;
uniform bool hard = false;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying float along;
varying vec3 axis_v;
void vertex() {
	along = clamp((VERTEX.y + half_len) / (2.0 * half_len), 0.0, 1.0);
	axis_v = (MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
}
void fragment() {
	// job 4 (the main thread's look at job 3's pictures): seen from the side the cone read as a pale slab with hard
	// straight edges across the tree trunks. Now it glows like lit mist: as bright as the length of beam the eye
	// looks through (a round beam's chord ~ ndv / sin^2 of the angle to its axis, capped), so its sides fade to
	// nothing (no silhouette line) and seen end-on it still glows; and it fades out within soft_m of anything behind
	// it (no cut line where it meets the ground or a trunk).
	float ndv = abs(dot(NORMAL, VIEW));
	float s = max(length(cross(VIEW, normalize(axis_v))), 0.02);
	// q = how near the beam's middle this pixel is, from any angle (1 on the axis, 0 at its silhouette); the glow
	// falls off as (1 - x^2)^2 across it (no step at the edge) and grows with the slant length looked through (1/s)
	// (the slant factor capped at path_cap = 2: at 6 a beam pointed near the camera saturated into a flat slab with
	// hard edges, seen in the gulls picture)
	float q = clamp(ndv / s, 0.0, 1.0);
	float path = q * q * q * q * min(1.0 / s, path_cap);
	float d = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	vec4 sp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	sp.xyz /= sp.w;
	float soft = clamp((VERTEX.z - sp.z) / soft_m, 0.0, 1.0);
	ALBEDO = col;
	// and it fades out within ~6 m of the eye looking at it: the keeper looking at you from 16 m put its beam's wide
	// end right by your face as a pale band across the view (the gulls picture, job 4)
	float near_fade = smoothstep(1.5, 6.0, -VERTEX.z);
	// brightest at its eyes and gone well before its end (along^2.5): seen from the side at eye height, an evenly
	// lit beam read as a long pale band across the trees (the gulls picture), not as eyes glowing in the mist
	float fall = pow(max(along, 1e-4), 2.5);
	ALPHA = clamp(strength * fall * path * soft * near_fade, 0.0, 1.0);
	if (hard) {
		ALPHA = strength * along * sqrt(ndv);   // planted beam_hard: job 2's beams
	}
}
"
var beams := false
var beam_mist := 0.0
var _beams: Array[MeshInstance3D] = []
var _beam_mat: ShaderMaterial
var _beams_shown := true


func _add_beams() -> void:
	var sh := Shader.new()
	sh.code = BEAM_SHADER
	_beam_mat = ShaderMaterial.new()
	_beam_mat.shader = sh
	_beam_mat.set_shader_parameter("half_len", BEAM_LEN * 0.5)
	_beam_mat.set_shader_parameter("hard", Plant.on("beam_hard"))
	if Plant.on("beam_slab"):
		_beam_mat.set_shader_parameter("path_cap", 6.0)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.03
	cone.bottom_radius = 1.0
	cone.height = BEAM_LEN
	cone.radial_segments = 12
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	var on_body := Plant.on("beams_body")
	for sx in [-0.07, 0.07]:
		var m := MeshInstance3D.new()
		m.name = "EyeBeam"
		m.mesh = cone
		m.material_override = _beam_mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# the cone's narrow top (+Y) at the eye, its length out along -Z (where the head looks)
		var eye := Vector3(sx, 0.15, -0.16)
		if on_body:
			eye += _head.position          # planted: fixed to the body, not the head
		m.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), eye + Vector3(0, 0, -BEAM_LEN * 0.5))
		(_rig if on_body else _head).add_child(m)
		_beams.append(m)
		if Plant.on("beam_collide"):
			var body := StaticBody3D.new()
			body.name = "BeamBody"
			var cs := CollisionShape3D.new()
			var cyl := CylinderShape3D.new()
			cyl.radius = 0.5
			cyl.height = BEAM_LEN
			cs.shape = cyl
			body.add_child(cs)
			m.add_child(body)
		if Plant.on("beam_zfight"):
			# planted: the beam solid, and a second solid beam a hair off it (the two fight for the same pixels)
			var m2 := MeshInstance3D.new()
			m2.name = "EyeBeamTwin"
			m2.mesh = cone
			var mat2 := StandardMaterial3D.new()
			mat2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat2.albedo_color = Color(1.0, 0.55, 0.2)
			m2.material_override = mat2
			m2.transform = Transform3D(Basis(Vector3.UP, 0.0004), Vector3(0.0003, 0.0, 0.0))
			m.add_child(m2)
			var mat1 := StandardMaterial3D.new()
			mat1.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat1.albedo_color = Color(0.62, 0.86, 1.0)
			m.material_override = mat1


## The beams' strength now (tests read it): 0 with no mist.
func beam_alpha() -> float:
	if _beam_mat == null or not _beams_shown:
		return 0.0
	return float(_beam_mat.get_shader_parameter("strength"))


## Tests: the beams off / on at the same pose (beam-on vs beam-off pictures).
func set_beams_shown(on: bool) -> void:
	_beams_shown = on
	for m in _beams:
		m.visible = on


## Back to nothing on its mind, as at the start (a story jump or load puts
## it back at its post: FishingVillage.match_story).
func calm() -> void:
	_lure_t = 0.0
	if _gallery() != null:
		seen_now.clear()
		_sight_t = 0.0
	suspicion = 0.0
	state = State.WANDER
	target = null
	van_interest = 0.0
	scared_t = 0.0
	_noticed_t = 99.0
	last_noticed = global_position
	naresh_drawn = false
	_pi = 0
	_detour_t = 0.0
	_detours = 0
	_stuck_mark = Vector3.INF


## A story jump: back where it started (its patrol's first point, or where it
## stood), with nothing on its mind; one-off creatures go.
func back_to_post() -> void:
	if one_off:
		remove_from_group("creature")
		queue_free()
		return
	var at := patrol[0] if patrol.size() > 0 else home
	if at != Vector3.INF:
		global_position = at + Vector3(0, 0.2, 0)
	velocity = Vector3.ZERO
	reset_physics_interpolation()
	calm()


## A flare went up at `from`: run, and stay away `seconds`.
func scare(from: Vector3, seconds: float) -> void:
	_lure_t = 0.0
	if _gallery() != null:
		seen_now.clear()
		_detour_t = 0.0
	scared_t = seconds
	_scare_from = from
	suspicion = 0.0
	target = null
	van_interest = 0.0
	state = State.WANDER
	var tk := get_tree().get_nodes_in_group("taken")
	for t in tk:
		if t.has_method("cancel") and t.get("creature") == self:
			t.cancel()


## Straight away from the flare. In the gallery that line runs into a wall
## (it caught on the sight slots after 1.4 m), so there it runs down the
## middle of the passage, away from the flare, to the far end.
func _flee_dir(away: Vector3) -> Vector3:
	var straight := away.normalized() if away.length() > 0.1 else Vector3.RIGHT
	var rt := _gallery()
	if rt == null or Plant.on("tunnel_flee"):
		return straight
	var i := int(rt.road.nearest(global_position.x, global_position.z)["index"])
	var way := 1 if away.dot(rt.road.forward(i)) >= 0.0 else -1
	var k := clampi(i + way * 2, int(rt.doors[0]), int(rt.doors[1]))
	var to := rt.road.point(k) + rt.road.right(k) * rt._off - global_position
	to.y = 0.0
	return to.normalized() if to.length() > 0.5 else Vector3.ZERO


## Only the gallery watcher. The coast keeper also keeps its post.
func _gallery() -> RailTunnel:
	if not keeps_post or not is_inside_tree() or not RailTunnel.last_lamp():
		return null
	var rt := get_tree().get_first_node_in_group("rail_tunnel") as RailTunnel
	return rt if rt != null and rt.watcher == self else null


func _in_gallery(rt: RailTunnel, pos: Vector3) -> bool:
	var i := int(rt.road.nearest(pos.x, pos.z)["index"])
	if i < rt.doors[0] - 2 or i > rt.doors[1] + 2:
		return false
	var side := (pos - rt.road.point(i)).dot(rt.road.right(i))
	return side >= RailTunnel.IN_W + RailTunnel.WALL and side <= rt._off + RailTunnel.GAL_W * 0.5 + RailTunnel.BRANCH


## Keep the latest cue even during a chase. It only takes effect out of sight.
func tunnel_lure(at: Vector3, kind: String) -> void:
	if dormant or passive or scared_t > 0.0 or _gallery() == null:
		return
	if kind not in ["lamp", "tap", "bell", "winch"]:
		return
	_lure_at = at
	_lure_t = _flat_dist(at) / float(SPEED[State.SEARCH]) + ATTEND


func _follow_lure(delta: float) -> void:
	_lure_t = maxf(0.0, _lure_t - delta)
	if not seen_now.is_empty():
		return
	if state != State.CURIOUS or last_noticed.distance_to(_lure_at) > 2.0:
		_detour_t = 0.0
	target = null
	state = State.CURIOUS
	suspicion = 0.6
	_notice(_lure_at)
	if _flat_dist(_lure_at) <= 1.5:
		_lure_t = minf(_lure_t, ATTEND)
	if _lure_t <= 0.0:
		suspicion = 0.2
		_noticed_t = ATTEND


func tunnel_save() -> Dictionary:
	var seen := []
	for p in seen_now:
		if is_instance_valid(p):
			seen.append(p.index)
	return {
		"pos": SaveGame._v(global_position), "yaw": rotation.y, "velocity": SaveGame._v(velocity),
		"patrol": _pi, "state": state, "suspicion": suspicion,
		"target": target.index if is_instance_valid(target) else -1, "seen": seen,
		"last": SaveGame._v(last_noticed), "noticed": _noticed_t, "box": _box_notice,
		"sight": _sight_t, "lost": _lost_t, "search": _search_t,
		"item": SaveGame._v(_item_at), "item_age": GameClock.ms() - _item_ms,
		"lure": SaveGame._v(_lure_at), "lure_t": _lure_t,
		"scare": SaveGame._v(_scare_from), "scared": scared_t,
		"mark": [] if _stuck_mark == Vector3.INF else SaveGame._v(_stuck_mark),
		"stuck": _stuck_t, "detour": SaveGame._v(_detour), "detour_t": _detour_t,
		"side": _detour_side, "detours": _detours,
	}


func tunnel_load(d: Dictionary) -> void:
	back_to_post()
	_heard_id = Hearing.last_id()
	_item_ms = GameClock.ms() - int(d.get("item_age", 99999))
	_item_at = SaveGame._to_v(d.get("item", []), Vector3.ZERO)
	seen_now.clear()
	global_position = SaveGame._to_v(d.get("pos", []), global_position)
	rotation.y = float(d.get("yaw", 0.0))
	velocity = SaveGame._to_v(d.get("velocity", []), Vector3.ZERO)
	_pi = clampi(int(d.get("patrol", 0)), 0, maxi(0, patrol.size() - 1))
	state = int(d.get("state", State.WANDER)) as State
	suspicion = float(d.get("suspicion", 0.0))
	for p in get_tree().get_nodes_in_group("player"):
		if p.index == int(d.get("target", -1)):
			target = p as PlayerRig
		for idx in d.get("seen", []):
			if p.index == int(idx):
				seen_now.append(p)
	if state == State.TAKE and target == null:
		_give_up()
	last_noticed = SaveGame._to_v(d.get("last", []), global_position)
	_noticed_t = float(d.get("noticed", 99.0))
	_box_notice = bool(d.get("box", false))
	_sight_t = float(d.get("sight", 0.0))
	_lost_t = float(d.get("lost", 0.0))
	_search_t = float(d.get("search", 0.0))
	_lure_at = SaveGame._to_v(d.get("lure", []), Vector3.ZERO)
	_lure_t = float(d.get("lure_t", 0.0))
	_scare_from = SaveGame._to_v(d.get("scare", []), Vector3.ZERO)
	scared_t = float(d.get("scared", 0.0))
	_stuck_mark = SaveGame._to_v(d.get("mark", []), Vector3.INF)
	_stuck_t = float(d.get("stuck", 0.0))
	_detour = SaveGame._to_v(d.get("detour", []), Vector3.ZERO)
	_detour_t = float(d.get("detour_t", 0.0))
	_detour_side = float(d.get("side", 1.0))
	_detours = int(d.get("detours", 0))
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if home == Vector3.INF:
		home = global_position
	if scared_t > 0.0:
		scared_t -= delta
		suspicion = 0.0
		target = null
		van_interest = 0.0
		naresh_drawn = false
		var away := global_position - _scare_from
		away.y = 0.0
		var v := Vector3.ZERO
		if away.length() < FLEE:
			v = _flee_dir(away) * float(SPEED[State.SEARCH])
			rotation.y = lerp_angle(rotation.y, atan2(-v.x, -v.z), 1.0 - exp(-delta * 8.0))
		velocity = Vector3(v.x, velocity.y - GRAVITY * delta if not is_on_floor() else 0.0, v.z)
		_walk_confined()
		_show(delta)
		_heard_id = Hearing.last_id()
		return
	if dormant:
		suspicion = 0.0
		state = State.WANDER
		target = null
		naresh_drawn = false
		velocity = Vector3(0, velocity.y - GRAVITY * delta if not is_on_floor() else 0.0, 0)
		move_and_slide()
		_show(delta)
		_heard_id = Hearing.last_id()
		return
	if passive:
		state = State.WANDER
		_noticed_t = 99.0
		_move(delta)
		_show(delta)
		return
	_noticed_t += delta
	_sight_t += delta
	van_interest = maxf(0.0, van_interest - delta)
	if _sight_t >= 1.0 / SIGHT_HZ:
		_look(_sight_t)
		_sight_t = 0.0
	_listen()
	if _lure_t > 0.0:
		_follow_lure(delta)
	if _noticed_t > 1.0 and state != State.TAKE and not _going_to_look():
		suspicion = maxf(0.0, suspicion - FALL * delta)
	if state == State.TAKE:
		if target == null or not is_instance_valid(target) or not _can_take(target):
			_give_up()
		elif not seen_now.has(target):
			_lost_t += delta
			if _lost_t > GIVE_UP:
				_give_up()
	_update_state()
	_move(delta)
	_show(delta)
	var v := _van()
	if state == State.VAN and v != null and _flat_dist(v.global_position) <= VanAttack.NEAR:
		v.attack.creature_near(self, delta)
	# the heat rule: while it wants the van, the van heats and leaks, near or far
	if v != null and van_interest > 0.0 and not director.is_valid():
		v.attack.creature_interested(self, delta)
	var nz := _naresh()
	if nz != null and state == State.WANDER and nz.can_be_taken() and _flat_dist(nz.global_position) < CATCH:
		nz.take(self)


## Naresh, if he's out in the open within reach of its interest.
func _naresh() -> Naresh:
	var n := get_tree().get_first_node_in_group("naresh") as Naresh
	if n == null or n.state in [Naresh.State.TAKEN, Naresh.State.KNOCKED] or (n.state == Naresh.State.SEATED and not on_return):
		_following = false
		return null
	var reach := NARESH_DRAW
	if on_return:
		reach = RETURN_KEEP if _following else RETURN_DRAW
	if _flat_dist(n.global_position) > reach:
		_following = false
		return null
	_following = on_return
	return n


# --- senses --------------------------------------------------------------------

func _look(dt: float) -> void:
	seen_now.clear()
	box_moved = false
	var eye := global_position + Vector3.UP * (HEIGHT - 0.27)
	var fwd := head_forward() if sight_head else -global_transform.basis.z
	var space := get_world_3d().direct_space_state
	var rt := _gallery()
	for n in get_tree().get_nodes_in_group("player"):
		var p := n as PlayerRig
		if p.seat != null or not _can_take(p):
			continue
		var to := p.global_position - global_position
		var d := to.length()
		var reach: float = minf(p.sight_range(light), sight_cap)
		if rt != null:
			if d > PlayerRig.SIGHT_TORCH or not _in_gallery(rt, p.global_position):
				continue
			if not p.in_box and rt.lights_player(p.global_position):
				reach = minf(PlayerRig.SIGHT_TORCH, sight_cap)
		# a box is a box, but a box that moves gets looked at from as far as
		# it would see you standing ("that box moved")
		var box_reach := 0.0
		if p.in_box and Vector2(p.velocity.x, p.velocity.z).length() >= 0.3 and not Plant.on("box_ignored"):
			box_reach = minf(float(PlayerRig.SIGHT_STAND[clampi(light, 0, 2)]), sight_cap)
		if d > maxf(maxf(reach, box_reach), CLOSE_SENSE):
			continue
		if d > CLOSE_SENSE:
			var flat := Vector3(to.x, 0, to.z).normalized()
			if rad_to_deg(fwd.angle_to(flat)) > fov_deg * 0.5:
				continue
			if sight_up_deg < 90.0:
				var mid := p.global_position + Vector3.UP * (p.eye_height * 0.55)
				if rad_to_deg(atan2(mid.y - eye.y, Vector2(mid.x - eye.x, mid.z - eye.z).length())) > sight_up_deg:
					continue
		if d > CLOSE_SENSE or rt != null:
			# the head ray follows the head: peeking puts it out past the cover
			if not _line_clear(space, eye, p, p.head.global_position + Vector3.UP * 0.1) \
					and not _line_clear(space, eye, p, p.global_position + Vector3.UP * (p.eye_height * 0.55)):
				continue
		if d > maxf(reach, CLOSE_SENSE):
			box_moved = true
			if suspicion < BOX_CAP:
				suspicion = minf(BOX_CAP, suspicion + BOX_RISE * dt)
			_notice(p.global_position)
			_box_notice = true
			continue
		seen_now.append(p)
		var near := clampf((d - 10.0) / maxf(reach - 10.0, 1.0), 0.0, 1.0)
		suspicion = minf(1.0, suspicion + lerpf(RISE_NEAR, RISE_EDGE, near) * dt)
		_notice(p.global_position)
		if target == null or target == p or (rt != null and not seen_now.has(target)) or d < global_position.distance_to(target.global_position):
			target = p
	if target != null and seen_now.has(target):
		_lost_t = 0.0
	_look_van(space, eye, fwd)


## The van, unless it is under the tarp: from close by it is simply there;
## further off it takes lights or movement to catch its eye.
func _look_van(space: PhysicsDirectSpaceState3D, eye: Vector3, fwd: Vector3) -> void:
	var v := _van()
	# one at its post (the rail tunnel's gallery) doesn't go for the van: from
	# close by the van is "simply there" with no sight line, so it sensed the
	# van through the gallery wall, went for it and stood against the wall
	# for good (the F6 watched run)
	if v == null or v.attack.tarped or keeps_post or director.is_valid():
		return
	var d := _flat_dist(v.global_position)
	var reach := VanAttack.NEAR
	if v.headlights_on:
		reach = maxf(reach, VAN_LIT[clampi(light, 0, 2)])
	if Vector2(v.linear_velocity.x, v.linear_velocity.z).length() > 1.5:    # driving, not settling on its springs
		reach = maxf(reach, VAN_MOVING)
	if d > reach:
		return
	if d > VanAttack.NEAR:
		var to := v.global_position - global_position
		if rad_to_deg(fwd.angle_to(Vector3(to.x, 0, to.z).normalized())) > FOV_DEG * 0.5:
			return
		var q := PhysicsRayQueryParameters3D.create(eye, v.global_position + Vector3.UP * 0.5, 1 | 8, [get_rid(), v.get_rid()])
		if not space.intersect_ray(q).is_empty():
			return
	_want_van()


func _want_van() -> void:
	van_interest = maxf(van_interest, _van_memory)


func _van() -> Camper:
	return get_tree().get_first_node_in_group("camper") as Camper


func _line_clear(space: PhysicsDirectSpaceState3D, from: Vector3, p: PlayerRig, to: Vector3) -> bool:
	var ex: Array[RID] = [get_rid(), p.get_rid()]
	if p.held != null:
		ex.append(p.held.get_rid())     # your own box does not hide you from yourself
	var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 8 | Carryable.LAYER, ex)
	return space.intersect_ray(q).is_empty()


func _listen() -> void:
	for s in Hearing.since(_heard_id):
		_heard_id = maxi(_heard_id, int(s["id"]))
		var pos: Vector3 = s["pos"]
		if pos.distance_to(global_position) <= float(s["radius"]):
			var rt := _gallery()
			if rt != null and (not seen_now.is_empty() or not _in_gallery(rt, pos)):
				continue
			# the engine running only draws it to the van; the horn does both
			if s["what"] == "engine":
				if hears_van:
					_want_van()
				continue
			if s["what"] == "horn" and hears_van:
				_want_van()
				continue
			# a door or the tarp: it looks at the van's side, not into its middle
			if s["what"] == "door" or s["what"] == "tarp":
				var out := global_position - pos
				out.y = 0.0
				if out.length() > 4.0:
					pos += out.normalized() * 4.0
			# a thrown thing bouncing is one sound, not three
			var bounce: bool = s["what"] == "item" and int(s["t"]) - _item_ms < 1500 				and pos.distance_to(_item_at) < 4.0
			if s["what"] == "item":
				_item_ms = int(s["t"])
				_item_at = pos
			var step := LURE_STEP if float(s["radius"]) >= Hearing.ITEM_LANDS else SOUND_STEP
			var cap := SOUND_CAP
			var what := String(s["what"])
			if EVENT_STEP.has(what):
				# #7 (review #6): the watchtower's sounds each raise it one set step, whatever their radius; a shell
				# stops it and turns it to look, never more (planted `shell_lure`: a shell is a lure like a thrown can)
				step = EVENT_STEP[what]
				cap = EVENT_CAP.get(what, SOUND_CAP)
				if what == "shell" and Plant.on("shell_lure"):
					step = LURE_STEP
					cap = SOUND_CAP
			if suspicion < cap and not bounce:
				suspicion = minf(cap, suspicion + step)
			_notice(pos)


func _notice(pos: Vector3) -> void:
	last_noticed = pos
	_noticed_t = 0.0
	_search_t = 0.0
	_box_notice = false


## Curious and not there yet: it keeps its interest until it has had a look.
func _going_to_look() -> bool:
	return state == State.CURIOUS and _noticed_t < 20.0 \
		and _flat_dist(last_noticed) > (BOX_STARE if _box_notice else 1.5) + 0.5


func _can_take(p: PlayerRig) -> bool:
	return p.taken_grace <= 0.0 and p.visible


# --- deciding and moving -------------------------------------------------------

func _update_state() -> void:
	if state == State.TAKE:
		return
	if suspicion >= 1.0 and target != null:
		state = State.TAKE
		_lost_t = 0.0
		Sfx.play3d("whoosh", global_position + Vector3.UP * 2.0, 2.0)
	elif suspicion >= 0.7:
		state = State.SEARCH
	elif suspicion >= 0.3:
		state = State.CURIOUS
	elif van_interest > 0.0 and _van() != null:
		state = State.VAN
		target = null
	else:
		state = State.WANDER
		target = null


func _give_up() -> void:
	state = State.SEARCH
	suspicion = 0.69
	target = null


func _move(delta: float) -> void:
	var goal := global_position
	naresh_drawn = false
	match state:
		State.WANDER:
			var nz := _naresh() if not passive and not keeps_post else null      # a watcher at its post stays put
			naresh_drawn = nz != null and _noticed_t >= ATTEND
			if _noticed_t < ATTEND:
				goal = global_position       # stop and look (below)
			elif nz != null:
				# drawn to him: in to take him if he's alone, else round and round
				var off := global_position - nz.global_position
				off.y = 0.0
				if nz.can_be_taken() or off.length() < 0.5:
					goal = nz.global_position
				elif off.length() > NARESH_ORBIT + 2.0:
					goal = nz.global_position + off.normalized() * NARESH_ORBIT
				else:
					var a := atan2(off.z, off.x) + 0.35
					goal = nz.global_position + Vector3(cos(a), 0, sin(a)) * NARESH_ORBIT
			elif patrol.size() > 0:
				goal = patrol[_pi]
				if _flat_dist(goal) < 1.0:
					_pi = (_pi + 1) % patrol.size()
		State.CURIOUS:
			goal = last_noticed
		State.VAN:
			# walk in, then round and round it
			var c := _van().global_position
			var off := global_position - c
			off.y = 0.0
			if off.length() > VanAttack.NEAR:
				goal = c + off.normalized() * VAN_ORBIT
			else:
				var a := atan2(off.z, off.x) + 0.35
				goal = c + Vector3(cos(a), 0, sin(a)) * VAN_ORBIT
		State.SEARCH:
			# circle the spot it last noticed something
			_search_t += delta
			var a := _search_t * 0.6
			goal = last_noticed + Vector3(cos(a), 0, sin(a)) * 3.5
		State.TAKE:
			# it only knows where you are while it can see you
			goal = target.global_position if seen_now.has(target) else last_noticed
			if global_position.distance_to(target.global_position) < CATCH and (_gallery() == null or seen_now.has(target)):
				var p := target
				state = State.WANDER
				suspicion = 0.2
				target = null
				if p.in_box and box_catch.is_valid() and not Plant.on("box_caught_takes"):
					box_catch.call(p)           # #7: the keeper lifts the box off you instead of taking you
				else:
					took.emit(p)
					Taken.take(p, self)
	_dir_speed = -1.0
	if _lure_t > 0.0 and seen_now.is_empty():
		_dir_speed = float(SPEED[State.SEARCH])
	var face := Vector3.INF
	if director.is_valid() and state == State.WANDER and _noticed_t >= ATTEND:
		var dd: Dictionary = director.call()
		if dd.has("goal"):
			goal = dd["goal"]
			_dir_speed = float(dd.get("speed", -1.0))
			face = dd.get("face", Vector3.INF)
	elif not is_nan(head_yaw):
		head_yaw = 0.0                   # its own business (a noise, a chase): the head looks where the body does
	for f in funnels:
		var box: AABB = f["box"]
		if box.has_point(goal) and not box.has_point(global_position):
			var en0: Vector3 = f["entry"]
			var gnd := Landscape.ground(global_position.x, global_position.z)
			if f.has("approach") and global_position.y > gnd + 0.6 and not Plant.on("stuck_at_entry"):
				continue        # up on the ramp already: on up it (job 3: at its entry its feet were still under the
				                # box, so it was sent to the entry it stood on, for ever)
			goal = en0
			# #7: a funnel with an "approach" (the watchtower's ramp): off the ramp's line it goes to the ramp's
			# foot first, then straight up the middle (not through the rails from the side)
			if f.has("approach"):
				var ap: Vector3 = f["approach"]
				var en: Vector3 = f["entry"]
				var me := Vector3(global_position.x, 0, global_position.z)
				var on := Geometry3D.get_closest_point_to_segment(me, Vector3(ap.x, 0, ap.z), Vector3(en.x, 0, en.z))
				if me.distance_to(on) > 0.6:
					# round the ramp's side, never under the deck and the ramp (job 3: from the front it walked under
					# them and stuck where the ramp comes down)
					goal = (f["route"] as Callable).call(global_position) if f.has("route") else ap
	goal_now = goal
	var to := goal - global_position
	to.y = 0.0
	var v := Vector3.ZERO
	var stop := 0.3 if state != State.CURIOUS else (BOX_STARE if _box_notice else 1.5)
	if to.length() > stop:
		var spd := float(SPEED[State.CURIOUS if naresh_drawn and state == State.WANDER else state])
		if naresh_drawn and state == State.WANDER and on_return:
			spd = RETURN_DRIFT
		if _dir_speed > 0.0:
			spd = _dir_speed
		if nav_agent != null and Plant.on("keeper_nav_slow"):
			spd *= 0.95                  # planted (A4 r1b): 5 % slower while its map is bound (only the keeper has one)
		v = (to if nav_agent == null else _nav_dir(goal, to)).normalized() * spd
		v = _unstick(v, delta)
		var want := atan2(-v.x, -v.z) if v.length() > 0.05 else atan2(-to.x, -to.z)
		if turn_cap > 0.0:
			# capped while walking too (it set off and snapped its last 17 deg, 66 deg/s)
			rotation.y = rotate_toward(rotation.y, want, deg_to_rad(turn_cap) * delta)
		else:
			rotation.y = lerp_angle(rotation.y, want, 1.0 - exp(-delta * (10.0 if state == State.TAKE else 4.0)))
	elif face != Vector3.INF:
		var look2 := face - global_position
		if Vector2(look2.x, look2.z).length() > 0.2:
			var want_y := atan2(-look2.x, -look2.z)
			if turn_cap > 0.0:
				rotation.y = rotate_toward(rotation.y, want_y, deg_to_rad(turn_cap) * delta)
			else:
				rotation.y = lerp_angle(rotation.y, want_y, 1.0 - exp(-delta * face_rate))
	elif (state != State.WANDER or _noticed_t < ATTEND) and last_noticed != global_position:
		var look := last_noticed - global_position
		if Vector2(look.x, look.z).length() > 0.2:
			rotation.y = lerp_angle(rotation.y, atan2(-look.x, -look.z), 1.0 - exp(-delta * 4.0))
	velocity.x = v.x
	velocity.z = v.z
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	_walk_confined()


## The doors open onto the road. A chase, sidestep or flare must never
## push the watcher through one. Leave unrelated creatures unchanged.
func _walk_confined() -> void:
	var before := global_position
	move_and_slide()
	var rt := _gallery()
	if rt != null and not _in_gallery(rt, global_position):
		global_position = Vector3(before.x, global_position.y, before.z)


## Straight at the goal unless that has stopped working: then sideways (the
## other side each time) for a moment, round whatever is in the way.
func _unstick(v: Vector3, delta: float) -> Vector3:
	if _detour_t > 0.0:
		_detour_t -= delta
		return _detour * (v.length() if sidestep_speed <= 0.0 else sidestep_speed)
	if _stuck_mark == Vector3.INF or global_position.distance_to(_stuck_mark) > 0.4:
		_stuck_mark = global_position
		_stuck_t = 0.0
		_detours = 0
		return v
	_stuck_t += delta
	if _stuck_t < STUCK_S:
		return v
	_stuck_t = 0.0
	_detours += 1
	if _detours > 3 and _gallery() == null:
		# sidesteps don't free it: it's caught in something (one stood frozen
		# in the shed's crate stack in a long test run, no direction free):
		# a hop back the way it came, out of it
		_detours = 0
		unstick_hops += 1
		global_position += -v.normalized() * 1.2 + Vector3.UP * 0.2
		reset_physics_interpolation()
		return Vector3.ZERO
	unstick_sidesteps += 1
	# r1c (2026-12-03): stood still, the capsule can sit caught on the height-map ground itself (Godot physics; 0.1 mm
	# deep, a flat-floor contact blocking 6-8 of 8 directions at zero travel, which ones changing with 0.01 mm of pose):
	# then no side-step moves it (pinned 3 of 5 runs beside the chimney, cw_sidestep_short). Lifted 5 mm every direction
	# was free (measured): the side-step starts 3 cm up and the floor snap sets it down. Planted `sidestep_no_lift`.
	if is_on_floor() and not Plant.on("sidestep_no_lift"):
		global_position.y += SNAG_LIFT
	_detour_side = -_detour_side
	var side := Vector3(-v.z, 0.0, v.x).normalized() * _detour_side
	_detour = (side + v.normalized() * 0.3).normalized()
	_detour_t = DETOUR_S
	sidestep_log.append({"at": global_position, "ms": GameClock._ms})
	if sidestep_speed > 0.0:
		_detour_t = minf(DETOUR_S, sidestep_max / sidestep_speed)
		return _detour * sidestep_speed
	return _detour * v.length()


## Idea test 1: the direction to the nav agent's next path point (the agent re-plans when the goal moves > 0.5 m).
## Falls back to the straight line when the agent has nothing to give (at the end of its path).
var _nav_was_off := false             ## the keeper stood off its map last tick (adoption A4): re-route when back on


func _nav_dir(goal: Vector3, to: Vector3) -> Vector3:
	if nav_agent.target_position.distance_to(goal) > 0.5:
		nav_agent.target_position = goal
		# adoption A4 (U4): a goal off the mapped ground -> the ordinary pursuit (straight), as before
		if nav_map.is_valid():
			var cp := NavigationServer3D.map_get_closest_point(nav_map, goal)
			nav_off_goal = Vector2(cp.x - goal.x, cp.z - goal.z).length() > NAV_OFF or absf(cp.y - goal.y) > 2.0
	if nav_off_goal:
		if Plant.on("keeper_no_offpatch"):
			# planted (A4): it stops at the map's edge (the pick the user turned down, U4)
			if nav_agent.is_navigation_finished():
				return Vector3.ZERO
			var nx0 := nav_agent.get_next_path_position() - global_position
			nx0.y = 0.0
			return nx0
		return to
	# the keeper ITSELF off the mapped ground (its round's K3 / K4 side runs past the patch's edge): its ordinary
	# steering until it is back on the map. Without it the agent drags it sideways onto the map first, through the
	# tower's slanted leg (measured: a 1.5 s stop + a side-step, its first leg 59 % late; cw_keeper_round_time)
	if nav_map.is_valid() and not Plant.on("keeper_offmap_drag"):
		var cs := NavigationServer3D.map_get_closest_point(nav_map, global_position)
		if Vector2(cs.x - global_position.x, cs.z - global_position.z).length() > NAV_OFF:
			_nav_was_off = true
			return to
		if _nav_was_off:
			# back on the map: a new route from HERE (the old one began where it stood off the map, behind it: it
			# walked 5 m back to that route's first point, measured)
			_nav_was_off = false
			nav_agent.target_position = goal
	# the route used up but the goal not reached (a goal in the map's edge margin, e.g. corner K4 0.6 m off the patch's
	# border): the last bit straight, as the ordinary pursuit always did (U4; the walk helpers' last-bit rule, A5).
	# Without it the agent holds at the map's nearest point and the round stalls there (cw_keeper_round_time).
	if nav_agent.is_navigation_finished() and not Plant.on("keeper_no_lastbit"):
		return to
	var nx := nav_agent.get_next_path_position() - global_position
	nx.y = 0.0
	return nx if nx.length() > 0.05 else to


func _flat_dist(p: Vector3) -> float:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length()


## Eyes brighten and the whine rises with suspicion (or a puzzle's interest);
## the body leans, folds down or slumps, and the head turns to what it looks at.
func _show(delta: float) -> void:
	var level := maxf(suspicion, show_interest)
	var glow := lerpf(0.4, 6.0, level)
	_eye_mat.emission_energy_multiplier = glow
	_glow_mat.albedo_color.a = lerpf(0.35, 1.0, level)
	_hum.target = 0.35 + level * 0.65
	_hum.pitch = 1.0 + level * 1.6
	if _beam_mat != null:
		# measured 2026-12-01 (job 2, beams on / off at 51 m): the spec's 0.10 added < 2 % light, invisible in the
		# picture; 0.35 makes a soft beam you can see
		_beam_mat.set_shader_parameter("strength", 0.0 if Plant.on("beams_off") else BEAM_STRENGTH * beam_mist * (0.5 + 0.5 * level))
	if _rig == null:
		return
	# arms out in front, 70 deg, while it holds something (the keeper's box); hanging otherwise. With `carry_at` (job 3:
	# the box hung 1 m short of its hands, floating) the hands reach for that point (its own frame), down to a box on
	# the ground as it lifts it, splayed 2 deg so they sit on the box's sides
	var arm_x := deg_to_rad(70.0) if carrying else 0.0
	if carrying and carry_at != Vector3.INF:
		var sh_y := HEIGHT - 0.75
		arm_x = clampf(atan2(-carry_at.z, sh_y - carry_at.y), 0.0, deg_to_rad(110.0))
	for a in _arms:
		a.rotation.x = lerpf(a.rotation.x, arm_x, 1.0 - exp(-delta * 6.0))
		a.rotation.z = lerpf(a.rotation.z, signf(a.position.x) * deg_to_rad(2.0) if carrying else 0.0, 1.0 - exp(-delta * 6.0))
	var k := 1.0 - exp(-delta * 3.0)
	_lean = lerpf(_lean, 1.0 if pose == "lean" else 0.0, k)
	_crouch = lerpf(_crouch, 1.0 if pose == "crouch" else 0.0, k)
	_slump = lerpf(_slump, 1.0 if pose == "slump" else 0.0, 1.0 - exp(-delta * 1.2))
	# hinged at the feet: forward is -Z, so a forward bend is a negative X turn
	_rig.rotation.x = -0.38 * _lean - 0.55 * _crouch + 0.10 * _slump
	_rig.scale = Vector3(1.0, 1.0 - 0.38 * _crouch, 1.0)
	# the head: towards what it looks at (within 110 deg of its body), nodding down when slumped
	var yaw := 0.0
	var pitch := -0.65 * _slump + 0.25 * _crouch
	if look_point != Vector3.INF:
		var lp := global_transform.affine_inverse() * look_point
		yaw = clampf(atan2(-lp.x, -lp.z), deg_to_rad(-110.0), deg_to_rad(110.0))
		var flat := Vector2(lp.x, lp.z).length()
		pitch += clampf(atan2(lp.y - (HEIGHT - 0.3), maxf(flat, 0.3)), -0.7, 0.5)
	if not is_nan(head_yaw):
		_head.rotation.y = head_yaw              # a puzzle turns it (the keeper's sweep), exactly
	else:
		_head.rotation.y = lerp_angle(_head.rotation.y, yaw, 1.0 - exp(-delta * 5.0))
	_head.rotation.x = lerpf(_head.rotation.x, pitch, 1.0 - exp(-delta * 4.0))
	# crouched down at something, it sniffs
	if pose == "crouch" and _crouch > 0.7:
		_sniff_t -= delta
		if _sniff_t <= 0.0:
			_sniff_t = randf_range(1.4, 2.4)
			sniffs += 1
			Sfx.play3d("sniff", _head.global_position, -2.0)
	else:
		_sniff_t = 0.4


## Could it see someone standing still at `feet` right now? Its real sight rules (range for standing, the field of
## view from its head or body, the up limit, a clear line to the head or the body), for a point with nobody there:
## the #7 probes (the ramp's safe window, the deck) ask this.
func sees_standing_at(feet: Vector3) -> bool:
	var eye := global_position + Vector3.UP * (HEIGHT - 0.27)
	var to := feet - global_position
	var d := to.length()
	var reach := minf(float(PlayerRig.SIGHT_STAND[clampi(light, 0, 2)]), sight_cap)
	if d > maxf(reach, CLOSE_SENSE):
		return false
	if d <= CLOSE_SENSE:
		return true
	var fwd := head_forward() if sight_head else -global_transform.basis.z
	if rad_to_deg(fwd.angle_to(Vector3(to.x, 0, to.z).normalized())) > fov_deg * 0.5:
		return false
	var head := feet + Vector3.UP * (PlayerRig.STAND_HEIGHT - 0.06)
	var mid := feet + Vector3.UP * ((PlayerRig.STAND_HEIGHT - 0.16) * 0.55)
	if sight_up_deg < 90.0 and rad_to_deg(atan2(mid.y - eye.y, Vector2(mid.x - eye.x, mid.z - eye.z).length())) > sight_up_deg:
		return false
	var space := get_world_3d().direct_space_state
	for t in [head, mid]:
		var q := PhysicsRayQueryParameters3D.create(eye, t, 1 | 8 | Carryable.LAYER, [get_rid()])
		if space.intersect_ray(q).is_empty():
			return true
	return false


## Where its eyes are (tests and the puzzles read it).
func eye_point() -> Vector3:
	return _head.global_position + _head.global_transform.basis.y * 0.15 if _head != null else global_position + Vector3.UP * (HEIGHT - 0.27)


## Which way its head faces, flat (tests read it).
func head_forward() -> Vector3:
	var f := -_head.global_transform.basis.z if _head != null else -global_transform.basis.z
	f.y = 0.0
	return f.normalized()
