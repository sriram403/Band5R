# Finding Naresh: how the game is built

Rules: `AGENTS.md`. Status: `HANDOFF.md`. Testing: `notes/TESTING_METHOD.md`.
The old status, rules and next steps are in `notes/archive/MASTER_PROMPT_history.md`
(moved 2026-12-23). Section numbers are kept, other notes point to them.

## 1. The project in one paragraph

A two-player, local split-screen, first-person co-op road-trip adventure. Two friends
drive a battered camper van to find Naresh, who vanished on his way to "Bessi and the
5 Roses" with a "friend" nobody ever met (the twist: the friend was imaginary, left
ambiguous). Half driving and van upkeep (fuel, heat, coolant, tyres, battery, cargo),
half on-foot exploration, co-op puzzles, paper-map navigation, physics comedy.
Creatures you hide from (no killing; a hidden flare gun scares them off). Target: a
polished demo (the 30-minute cap is relaxed: up to ~3 h is fine, pacing matters),
Windows PC, keyboard + mouse for P1 and a controller for P2. The full story arc is in
`DESIGN.md`. Engine: Godot 4.7.1, GDScript, everything built
in code (no hand-made scenes beyond `scenes/Main.tscn` running `Boot.gd`).

GitHub: <https://github.com/sriram403/Band5R> (branch `main`). **Push only as
the `sriram403` account, never `sriram-lexbolt`** (both are in this PC's
credential manager; the repo's local git config pins
`credential.https://github.com.username = sriram403` and, since 2026-12-24, a helper that
always gives that login, whichever account is active; a fresh clone needs both again). The user is
**sriram**; refer to them as "the user"/"you", pronouns
they/them.

---

## 4. How the project is built (architecture)

```
MPG/
  Play.bat / OpenEditor.bat     launchers (with the APPDATA redirect)
  tools/run_game.sh             shell launcher with the same redirect (use this)
  tools/godot/                  portable Godot 4.7.1 (+ ._sc_ marker); exes NOT in git
  appdata/                      user:// data (settings, logs, saves) - gitignored
  design/                       map, beat chart, approved opening; D/E/F and
                                puzzle/creature/Naresh proposals
  tools/run_test.sh             the play-test launcher (behind other windows)
  tools/gen/                    generators: glug.py (pour sound), map_plan.py (plan image)
  DESIGN.md                     the agreed design (pushed)
  notes/                        MASTER_PROMPT.md, TODO.md, CODE_REVIEW.md
  assets_src/                   downloaded CC0 packs - gitignored
  FindingNaresh/                the Godot project
    scenes/Main.tscn            one node running Boot.gd
    audio/                      the CC0 sound files actually used
    _shots/                     screenshots from tests - gitignored
    scripts/
      core/Boot.gd              session root: world, players, split-screen, menus
                                (title/pause/load/quit-confirm), device assignment,
                                map explore ticks, save/load entry (load_slot, mark_saved)
      core/InputDevice.gd       per-player input; KEYS/MOUSE/BUTTONS tables; polled in
                                PHYSICS; taps latched from events; glyph() for prompts
      core/SaveGame.gd          journal save slots (JSON in user://saves); collect/apply
      core/ToonMat.gd, Build.gd materials; primitive builders; interact_area()
      player/PlayerRig.gd       first person, carrying, map, journal, seats, footsteps
      items/Carryable.gd        physics items (+ FuelCan, CoolantJug, Crate, MemoryFragment,
                                CardboardBox (worn over you), BinocularPickup)
      player/TagMarker.gd       the tag pin both players see (one per player, 20 s)
      creatures/Hearing.gd      sound registry: emit(pos, radius, what); creatures poll since(id)
      creatures/Creature.gd     sight, hearing, suspicion, states WANDER/CURIOUS/SEARCH/TAKE/VAN
      creatures/Taken.gd        caught = whiteout, wake at a drop point (builder.drop_points)
      vehicle/VanAttack.gd      the van's noises, the creature attack stages, the tarp, the horn
      world/Traffic.gd, TrafficCar.gd, Lorry.gd   table-driven traffic, density dial, the one lorry
      world/Mood.gd             the mood dial (sky, fog, sun, grade, birds, traffic, creature light)
      ui/BinocularView.gd, BoxView.gd   eyepiece and box-slit overlays (shaders)
      vehicle/Camper.gd         VehicleBody3D van: driving, fuel/temp/coolant/battery,
                                dashboard, nav screen, filler, radiator, rear rack, seats
      vehicle/EngineAudio.gd    CC0 engine loop pitched by a virtual gearbox, starter chug,
                                procedural road roar
      world/Route.gd            spline centrelines (open/closed, pinned junction heights)
      world/RoadNetwork.gd      all roads, nearest queries, chain()
      world/Landscape.gd        height layers; grid-stamped terrain (ArrayMesh +
                                HeightMapShape3D); roads, river, pads; static state
      world/LevelBuilder.gd     the world's assembly (build order, roads, spawns, items);
                                split by job, each file extending the one before:
                                LevelLayout (layout data, poi{}, helpers) -> LevelScatter
                                (trees, rocks, backdrop) -> LevelPlaces (greybox places)
                                -> LevelLandmarks (Milestone A landmarks, signs) -> LevelBuilder
      world/Spinner.gd          windmill blades / blinking beacon
      map/MapState.gd, PaperMap.gd   shared discovery + stamps; drawn paper map (zoom)
      story/Story.gd            objectives, hints, beats, fragments/roses, flags
      puzzles/CoolingStation.gd water works co-op puzzle
      audio/Sfx.gd, NoiseLoop.gd     sample one-shots by name; procedural steam/wind/water
      audio/Ambience.gd         forest bed + birds (CC0 loops), water emitters, cab muffle,
                                `liveliness` dial for the mood curve
      ui/PlayerHUD.gd, JournalPanel.gd  per-player HUD, notes, objective, journal
      dev/PlayTest.gd           automated play-test (section 5)
                               Quick/Full presets and per-scenario elapsed time
      dev/DevMenu.gd            F1 developer menu (teleport, van, spawn, skip, gyms)
      naresh/Naresh.gd          Naresh: state machine, jobs, grid pathing, random acts,
                                taken / fetched, the van's bench (`Camper.bench`), save
      world/Workable.gd         things held or worked (shutter, lever, crank) by players or Naresh
      ui/CommandWheel.gd        the job wheel round the crosshair (PlayerRig.wheel_*)
      world/Bessi.gd            E2 the beach: promenade, lights, radio, memorial on the
                                photo line, lighthouse, the nav's "NO SIGNAL"
      world/Alignment.gd, core/PhotoCamera.gd   E3: landmark pairs; a one-shot SubViewport photo
      world/Roses.gd            E4: the Five Roses (sunk, smoke, rise, carvings, his seat)
      world/Evidence.gd         E5: his camp, footprints, packing up
      world/BessiTasks.gd       E6: the store (shutter, box of batteries), the upturned boat
      items/FuelDrum.gd         E6: the 40 L drum, carried by two
      world/StormFront.gd       E7: the storm bank over the Beach Road (flag storm_on)
      world/Storm.gd            F1/F2: gusts, rain, fog, lightning, wet road (per player / van);
                                StormFront gives it its zone over the old road, the dead end
      world/FishingVillage.gd   F3: jetty, net shed, roof key, two cans, the refuel mistake
      world/SaltPans.gd         F4: the gantry watcher's gaze, salt heaps
      puzzles/SwingBridge.gd    F5: the estuary swing span, cranks, brake, tide gauge
      world/RailTunnel.gd       F6: dark tunnel, flood gate, service gallery, winch
      items/FlareGun.gd         F6: 3 flares, Creature.scare (80 m, 90 s)
      puzzles/RadioMast.gd      F7: generator, beacons, dishes, cranks, the dish screen
      world/Homecoming.gd       F8: Naresh's home, the tracker, site lights, the end screen
      world/GymBuilder.gd       gyms: small flat test maps (extends LevelBuilder)
      world/NareshNote.gd       G: a note Naresh left (E reads it; Story.notes; the
                                journal's second page, A / D or pad D-Left)
      items/LeakyCan.gd         G: the water works' leaky oil can (4 L, 1 L a minute)
      (G, the water works)      CoolingStation: pump in the pump house (strokes), the
                                key on the water tower, the sludge burst, the gulp, the
                                brass tap, the bench; PlayerRig.slime / slow() (slow
                                motion), PlayerHUD's sludge overlay; tools/gen/sludge.py
      dev/DevMenu.gd            F1 Puzzles tab: PUZZLES (16 rows: reset + story step +
                                place), reset_way_out() on every Story jump, van_jug()
```

World layout (see the consts in `LevelLayout.gd` and `LevelBuilder.gd`'s header comment): 4 × 4 km,
sea on the east. Homestead (SW) → Homestead Lane east through the town (Town Fuel) →
P2's home → north to Windmill Junction J1 → Valley Road (Mirror Lake + dock, billboard,
barn) or Ridge Track (gravel, lookout, wreck) → J2 Last Fuel → Pump House Road → water
works → broken bridge → J3 → Ghat hairpins → pass → Beach Road past the coast
watchtower → Bessi loop around the Five Roses (dune by the beach). Way back: Coast Road
→ fishing village → salt pans → estuary bridge → rail tunnel → radio mast → Naresh's
home → West Road home (Tower Road branch past the ending watchtower to P2).
`builder.poi` holds named positions (j1, j2, j3, ghat_pass, facility, bridge,
bridge_barrier_near, roses, beach, memorial, coast_tower(_deck), end_tower(_deck),
p2_home, town_fuel, fishing_village, net_shed, salt_pans, estuary_bridge, tunnel,
tunnel_portal, naresh_home, lookout_deck, dock, shed_roof, pump_handle, valve_a/b,
letter, …).

Story objective chain (`Story.gd`): read_letter → spare_can → to_windmill →
choose_road → refuel → pump_road → coolant → pour_coolant → to_bridge → end_a
("the bridge is out; milestone B"). Milestone B continues from `end_a`.

---

## 7. Hard-won technical lessons (don't relearn these)

- **Input** is polled in `Boot._physics_process` (before players/van read it); quick
  taps are latched from events in `InputDevice.feed_event`. Polling per render frame
  lost taps at 144 Hz. The dev machine: RTX 3060, 144 Hz 1080p.
- **Physics interpolation is on.** Cameras are placed in `PlayerRig._process` from
  `get_global_transform_interpolated()` and have interpolation OFF. Call
  `reset_physics_interpolation()` after every teleport.
- **Seated players are never reparented** into the van (it launched the van at
  19 000 km/h). They are snapped to seat markers each tick with collision off.
- **VehicleBody3D:** positive `engine_force` pushes this rig toward +Z, so drive forces
  are negated; `steering` is positive-left. **Handbrake model (user-approved):**
  `Camper.parking_brake` toggled by Space/pad B (driver or passenger), P lamp; it is the
  ONLY hold (no auto-hold): off = the van rolls on slopes, even with nobody in it.
  Throttle/reverse with the engine running releases it. With the engine off, S always
  brakes. A van stopped on the handbrake with wheels down is `freeze`d (raycast brakes
  creep). Tests must park with the handbrake (`reset_camper`/`van_to` set it) or the
  van rolls away mid-test (this once cascaded into 18 failures).
- **Terrain** is solved on a 5 m grid: roads and river are stamped segment-by-segment
  (distance + height), mesh is an ArrayMesh, collision is `HeightMapShape3D` (heights
  /STEP, shape scaled by STEP). World build ~1 s (it was 5.8 s with per-vertex nearest
  queries). `Landscape.ground(x,z)` = bilinear on the grid once built. Buildings need
  **pads** (`LevelBuilder.PADS`) or they sit on slopes.
- **Roads/river** follow `Landscape.base_height` (no roads/river) so they never chase
  their own cuts; junction heights are pinned; the road ribbon is omitted over the
  river (bridge decks carry it).
- **Label3D text faces +Z; `Basis.looking_at(t)` points -Z at t.** Signs had their text
  facing away from drivers until this was fixed — aim -Z *away* from the viewer.
- **Carryables**: held items are real bodies steered to a hold point low-right of the
  view; collision exception with the holder; a safety net returns anything that falls
  under the ground to its last resting spot (physics once shot a crate to y = -248).
  `pouring` tilts items at fillers — clear it on drop/throw.
- **CharacterBody**: keep the intended horizontal velocity (`_plan_vel`) rather than
  the post-collision velocity, or you can never jump onto a crate you are touching. A
  two-crate stack is a wall; climbing needs a staircase (1 crate, then 2).
- **Interactables**: metas on Area3D/bodies: `prompt`, `prompt_fn(player)`,
  `blocked_fn()` or `blocked_fn(player)`, `callback(player)`, `hold_fn(player, dt)`,
  and for held items `held_prompt_fn(player, item)` + `held_action(player, item, dt,
  first)` + `pour` flag. Hold-to-use continues while E is held and you stay within 3 m.
- **Editing files from the shell:** heredocs with backslashes and `\n` inside Python
  strings got mangled by the shell repeatedly. Write patch scripts with the file-write
  tool (Python with raw strings `r'''...'''` and `assert old in s` before replacing),
  run them, then delete them from `tools/`.
- **GDScript** can't infer types from Variant sources (`var x := dict["k"]`, `get_node`
  results, ternaries with untyped sides): give explicit types.
- **Godot editor** rewrites `project.godot` (drops comments/defaults) when the user
  opens it — that's fine.
- **Audio**: `Sfx.play3d(name, pos, db)` picks a random CC0 variant; `NoiseLoop` for
  procedural loops (silent ones push zero buffers, cheap). Looping imported WAVs: set
  `loop_mode`/`loop_end` on a duplicate at runtime. You cannot listen: verify sounds by
  state (playing, pitch, gain) in tests and ask for the user's ears. CC0 sources that
  worked: Kenney packs, OpenGameArt (check each page's licence; curl into
  `assets_src/`; `C:/Windows/System32/tar.exe` extracts .7z). Pillow and numpy exist in
  the system Python; do NOT pip install (C: drive rule).
- **Camera far plane** is 2600 m (backdrop ridges); fog ends at 1500 m.
- **Players knocked by the van**: `PlayerRig.knock(impulse, van)` (collision exception
  until clear); `Camper._check_pedestrians` detects just ahead of the hull, because a
  kinematic player would stop the van dead.
- **Split-screen shots**: `shot()` captures the window. With no connected pad,
  solo view shows the keyboard owner's view and TAB swaps the keyboard/view.
  With P2 on a pad, TAB leaves the keyboard with P1; use a split layout to
  inspect both views.
- **Gyms**: GymBuilder must provide what other systems read from a builder: `network`,
  `route` (AutoDriver, reset_camper), `river` (MapState), `poi` ("homestead",
  "camper_spawn"), `camper_spawn`, `player_spawns`. Story and MapState skip their
  world-specific parts when `boot.gym != ""`. In gyms PlayTest runs only `["gym"]`.
- A van dropped onto a slope needs ~2 s to settle on its springs before it freezes;
  measure holds after that.
- **Mirrors are expensive**: every SubViewport camera re-renders the world incl.
  directional shadow cascades, with a fixed cost (far plane made no difference). All
  three every frame: 58 fps; one per frame: 109; one every 2nd frame: ~130. Any new
  render-to-texture (binoculars, CCTV, photo) must budget for this the same way.
- **Private visual layers**: layer `1 << (1 + i)` is masked out of player i's camera
  only. Use it to hide things from one player (own avatar, the nav when aside).
- Performance: ~130 fps with both views while driving (mirrors on); keep >= 120.
- **Terrain winding:** tile triangles are wound [a, a+1, c] so faces point up.
  The old [a, c, a+1] order made the double-sided material flip the normals: the
  ground was lit as if the sun were below it (flat sand looked dark khaki). The
  terrain albedo is 0.6 to keep the approved brightness under full sun.
- **Road profiles** (`Route` smooth_m/max_grade): the ground noise alone has ~20 %
  slopes, so roads blur the ground over 150 m and then clamp to 10 % (gravel 15,
  ghat 9); junction heights are the mean ground over a 50 m disk. Check a layout
  with `python tools/gen/layout_check.py` before building it.
- **Tunnels**: a road whose profile ignores a hill (height_fn minus that mound)
  gets `Route.tunnel` flags where the ground is > 9 m above it; the terrain is only
  cut as a narrow slot there (TUNNEL_FLAT/BLEND) and `_tunnel()` builds walls, a
  roof and earth fill over it. No heightmap holes needed.
- **Build time traps:** adding thousands of shapes to one body then reparenting
  them is O(n²) (scatter took 94 s); create per-tile bodies up front. The terrain
  grid solve pre-filters hills/lakes/pads per row (`_base_fast`).
- **World build speed (2026-09-24, cloud):** ~7.0 s -> ~4.7 s headless with the
  world bit-for-bit the same (hashes of the height/road/river grids, normals,
  colours, every tile mesh array and every scatter transform/colour/collider
  compared before and after). Noise factors per row/column (64-bit, same
  expression order), tile index lists shared, the scatter's grid lookups by
  hand, scatter colliders as shape owners instead of 59 000 CollisionShape3D
  nodes. Tried and dropped: filling MultiMeshes from one buffer (slower to
  build in script than the per-instance calls, and not measurable headless).
- **Headless runs:** `frame_post_draw` never fires (so `shot()` returns early),
  viewport textures are null, and MultiMesh instance transforms read back as
  zero (use `builder.scatter[...]`). Without `--fixed-fps` a slow CPU runs
  physics behind real-time waits and timing checks fail at random.
- **Mouse look reads `screen_relative`**, not `relative`: `relative` is scaled by
  the canvas_items stretch, so look speed changed with the window size.
- The coast blend must not leave a step at its inland edge (a line of "white
  dashes" in overhead shots was exactly that).
- **Full preset order:** save/load reloads the scene and ends the test process,
  so `routes` must run before `save`. The launcher runs the gym as a separate
  process before the world; do not overlap game instances.
- **Test helpers vs input latching:** `InputDevice.feed_event` latches every
  pressed event as a tap, so re-sending a held key each tick reads as 60 taps
  a second. `hold_physics` only re-sends a press that a focus change dropped,
  and waits 3 ticks after release (a pour holds the can at the filler until
  the release lands). Never edit PlayTest.gd while a run is going: later
  segments load the file fresh.
- **Teleporting players (`go_to`)**: cast down from just above the target's
  own height, or inside the house you land on the upper floor.
- **Driving into P2's drive:** the auto-driver's 8-12 m look-ahead cuts the
  90-degree corner onto the bank. Feed it a turning arc (9 m tangents) and a
  short look-ahead; check the van is on the slab (across < 1.4 m), not just
  near the house.
- **Walk, don't teleport, to find layout bugs:** `walk_to` turns the player
  and holds W tick by tick, logging and screenshotting where they get stuck.
  Teleport-based checks (`go_to`, `face_point`) passed while P2 could not get
  out of the house or onto the stairs. Every walkable space gets a walk test.
- **Terrain under narrow features:** the terrain grid is 5 m, so anything
  narrower (the 4.6 m drive) needs the terrain lowered at least one grid step
  either side, or the triangles between vertices poke through it.
- **Town traffic clearance:** the van is 2.24 m wide; cars sit 2.4 m off the
  centre and look ahead with a 1.8 m box, so a van down the middle passes.
- **Split HUD:** the top-left objective and top-centre fading controls
  overlapped in 800 px views. The controls now wrap at bottom right, clear of
  the gauges. Checked on foot and from both seats.
- **Class names must not clash with Godot's:** `class_name Noise` hid Godot's
  own `Noise`, every script using it failed to parse and the game hung on
  the parse error. It is `Hearing` now. Run tests under `timeout 300-400` and
  `taskkill //F //IM "Godot*"` afterwards, so a parse error can't hang a run.
- **Patch files, not heredocs:** bash heredocs mangled `·` and quotes in
  GDScript. Write a small Python patch script with the Write tool, read with
  `newline=''` and normalise CRLF (PlayerHUD.gd once had mixed endings).
  Never edit game scripts while a test run is going; new files are safe.
- **Long sequences in tests must be cancellable:** a running `Taken` sequence
  teleported P1 in the middle of later checks. `Taken.cancel()` and the
  "taken" group; `calm_creature()` cancels them and clears the creature's
  van interest. Timers that outlive a node: use a tween owned by the node,
  not `create_timer(...).connect(lambda)` (freed-lambda errors).
- **Creature tests:** place players off the cover pieces (a placement on the
  rock looked like "can't move"), flatten direction vectors before scaling
  them into distances, and remember a van settling on its springs at the
  start has a vertical speed (only horizontal speed counts as driving).
- **E while holding the box means "get under it":** toss it with G/LMB to
  put it down.
- **Contact callbacks report the speed after the bounce:** `body_entered`
  on a RigidBody gives the already-slowed velocity. A thrown item carries a
  `_thrown` flag so its first landing is always loud.
- **Things left lying around make tests flaky:** a tossed box between the
  rock and the creature hid the peeking player one run in three. Tests put
  such items back where they belong before the next check.
- **Interactables need a `prompt` meta**: `PlayerRig._find_interactable` walks up
  to the first node with `prompt`; `prompt_fn` alone is ignored (the ladder was
  unusable). **Story steps by id**, never by number (`Story.index_of`): adding
  the windmill step shifted a hard-coded `index >= 5`. Named scenarios outside
  the `all` list run after `save`, which reloads the scene, so they never run:
  add new world scenarios to `all` before `save`.
- **Background runs and edits:** a Quick run in the background still loads
  later segments fresh, so editing any game script while it runs spoils it.
  Check `tasklist | grep -i godot` before editing; write only new files then.
- **Untyped builder:** `boot.builder` is untyped in PlayTest, so `var x :=
  boot.builder.foo...` is a parse error that stops the whole world segment
  (0 passes): give such variables a type.
- **Python patches through bash heredocs:** `"\n"` in a GDScript string
  didn't match; use the Edit tool for lines with backslash escapes.
- **`Route.nearest` only searches the hash cells round the point:** for a
  place well off a road (the coast tower, 40 m) it can return a far sample.
  Scan the road's points by hand for "nearest bit of road to X".
- **Checks must be tight enough to fail:** "higher than deck - 0.6 m" passed
  while the lookout ramp stopped short of every deck. Check the exact thing
  (feet on the deck, within its footprint).
- **Pretend pads leak between scenarios:** tests that call
  `boot._on_joy_changed(0, true)` leave P2 on a pad; `_run` now calls
  `_unplug_test_pad()` after each scenario (skipped when a real pad is in).
- **Tests must find things the way a player does:** `t_relay` set
  `has_binoculars = true`, so nobody noticed the binoculars were never placed
  in the world. Pick items up with the real keys where the test can.
- **Tests set up their own state:** the smoke order runs tests in a new
  sequence and exposed ones that leaned on what came before (the story's spare
  can skipped once the dev menu's fix filled the tank; the pad test couldn't
  start an engine an earlier drive had overheated). Each scenario sets what
  it needs (`camper().repair_all()`, the fuel, the story index).
- **A real controller plugged in changes the tests:** P2 goes onto it and TAB
  leaves the keyboard with P1. The opening scenarios put P2 on the keyboard
  first (`_p2_on_keyboard`); check `pads=` on the first log line.
- **A failing gym segment stops the Quick run** (`|| exit`), so later
  segments don't run at all: read which segment failed, fix, and rerun Quick.
  (Superseded: since the resume work a failing segment no longer stops the run.)
- **A freed object reads as null:** `job_target != null and not
  is_instance_valid(job_target)` never fired once the target was freed
  (Godot 4 compares a freed object equal to null). Keep a flag that there
  was a target (`Naresh._has_target`).
- **Stowing from someone's hands:** `Carryable.stow` lets go through each
  holder's `drop_held()`; setting `held = null` first skipped the release and
  the item kept its holder (nobody could pick it up again). Release, then
  stow (`Naresh._stow`).
- **Label3D `fixed_size`:** `pixel_size` then means screen size: 0.0006 at
  font 48 gives ~17 px letters at any distance (0.0011 at 96 was ~60 px).
  `offset` is in those pixels too; `visibility_range_begin` hides it close up.
- **Naresh's debug lines:** `[naresh] <state> -> <state>`, job steps and job
  ends are printed to the log; tests also log what he says.
- **A story jump must set up the world, not just the objective:** each
  Bessi step's flags are set / cleared in `Story._bessi_state_for`, the
  groups `roses`, `evidence`, `bessi_tasks`, `storm_front` get
  `match_story`, and `DevMenu.go_to_step` moves both players, Naresh and the
  van there. A new story step needs a row in `STEP_PLACES` and in
  `t_step_jumps`.
- **World tests pass alone but fail in order** when an earlier one leaves
  state behind (the lorry gone, a can on the rack, a running engine): each
  test resets what it uses (`Roses.reset()`, `Lorry.reset()`, `engine_on()`
  rather than toggling).
- **A tilted collider wedges a character:** keep pushable things' colliders
  upright; a stuck Naresh falls back to grid A* (`_force_grid`).
- **Two game instances at once are fine here** (112 vs 144 fps); the NVIDIA
  driver still crashes now and then on long runs (nvoglv64.dll): resume.

---

- **Live walk expressions run on PlayTest** (`Expression.execute([], pt)`):
  call its helpers (`station()`, `p1()`, `ww_at(x, y, z)`) but no class
  names or class constants; nodes by `find_child('Name', true, false)`.
- **Items off the van's rack go straight to your hands** (`Camper._take_from`):
  popped up inside the rack's bars on a slope they snagged and dropped.
- **Typed variables from a ternary or an untyped source:** `var x := a if c
  else b` with a Variant side is a parse error that stops every script
  depending on it; give the type (`var x: bool = ...`). Check changed
  scripts with `tools/run_game.sh --headless --check-only --script
  res://scripts/<file>` right after editing.
- **Scripts without class_name** (the LevelBuilder chain's middle:
  LevelLandmarks) can't be named elsewhere; reach their constants through
  `LevelBuilder`.
- **A freed object fails a typed argument:** a helper that may get a freed
  node takes it untyped (`Workable.free_reward(n: Variant, ...)`).
