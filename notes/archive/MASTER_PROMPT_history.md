# Master prompt: the parts that are history (moved 2026-12-23)

Not rules any more. The rules: `AGENTS.md`.

# Master prompt: Finding Naresh — Bessi and the 5 Roses (continue to completion)

**Current 2026-12-21.** #14 approved locally on g22. #15 both gates all A.
See design/PUZZLE_CHANGES.md §15 and notes/jobs15/checks.md for the
local tunnel. TEST_MILESTONE_F.md F6 describes the original version.

**Previous.** #12 on commands/g22. home12 passed rescue through safe repeat, work and departure. See repeat12 for two whistle recalls, afterjob12 for the post-winch detour and wander12 for the no-order rescue. Await player review.

**Background tests, 2026-12-12.** Use headless tests or tools/run_game.sh on a private Windows desktop. Verify [test desktop] in rendered test logs. Stop if isolation fails. No SHOW, direct Godot windows, global input or focus hand-back. Check each working copy before launching. Rendered --playtest runs start a separate, minimized Finding Naresh spectator by default. Click its taskbar icon or use Alt+Tab to watch. Never activate it for the user. Minimize to stop requesting pictures, or close it without stopping the game. Headless and --nodraw runs have no viewer.


See [the handoff](handoff_village.md) and
[Right now](TODO.md). Gate 2 approved. Split-screen command playground first.
The overhead prototype was rejected. The first-person command playground was accepted. The crane is local on g22.
Follow AGENTS.md for the latest GPT roles and automatic notes-only pushes.
Older status, model assignments and conflicting push instructions are historical.

You are taking over an in-progress Godot 4.7 game project from a previous session.
Read this whole file (`notes/MASTER_PROMPT.md`) first, then `DESIGN.md` (the agreed story arc, world, creatures and
the professional build process with gyms; it supersedes the original spec's plan),
`notes/TODO.md` (live progress; its "Right now" line says exactly where work stopped),
`notes/LESSONS.md` (what to do and not to do: read it, and add to it as you learn),
`notes/PRINCIPLES.md` (how the user wants the work done: first principles, never
assume an untested limit, the algorithm; also in `CLAUDE.md`),
`notes/POLISH.md` (agreed changes for after the milestones),
`README.md`, `FUTURE.md`, `CREDITS.md`, `design/map_plan_v1.png`, and only then the
original spec `Finding_Naresh_Game_Demo_Build_Prompt.md`, all in
`D:\mine\Agentics\T3_Code_Works\FindingNaresh\main` (was `MPG` until 2026-11-20; old notes
saying `MPG` / `../MPG_dev` mean `main` / `../dev`). Then continue from section 6. Everything below
is established fact unless it says otherwise.

**This file is kept current** (rule 11): it is updated whenever a part is finished and
tested, so a new session (any model) can resume if the previous one ran out.
Last updated: 2026-11-06. **The ramp jump is approved, merged and pushed
(main `97eeefd`); the test-method research is done (`notes/method_research/FINAL.md`;
its code stays on branch `g14-final`, not merged). Next: puzzle #6, the ghat
pace notes: the user plays F1 → Puzzles → 6 and says what to change.**
Before that, 2026-11-05: the ramp built on `g12`; the user played it ("the whole thing works").
Before that, 2026-10-20 (later). **#5 CUT by the user:** the seesaw
bridge comes out of the game; its full brief is a model benchmark at
`D:\mine\Agentics\T3_Code_Works\FutureModelTestTasks\bridge-puzzle-from-naresh.md` (also there since 2026-12-02:
`keeper-heard-behind-cover.md`, the keeper hearing test + the heist, 4 tiers); the
build stays on `g11`, tag `bridge-puzzle-reference` (never merged). In its
place a ramp jump (a fun thing: jump the gap, a tyre breaks off, found in
the far hut). **Next: the user's answers to the ramp proposal, then branch
`g12` from `g11`: delete the bridge, build the ramp.** New phase noted:
"fun things to do" after the puzzle polish (TODO, Milestone G).
Before that, the same day: **#5, the lift bridge, round 2b (a lively
seesaw: one person tips it, 12 deg at rest, four blocks, a 12 m flap) built
on `../MPG_dev` branch `g11`, not merged, not pushed; waiting for the
user's OK on the videos** (`appdata/videos/puzzle5.mp4`, `puzzle5b.mp4`,
`puzzle5d.mp4`). Fixed this thread: the blank test window (pushed to main
`d7f503e`), the van stalling on the seesaw (3 causes, ROUGH_NOTES
2026-10-20), the shove, the flaky hut test. `seesaw_live`, `seesaw_dip`,
`shove_bench`, `bridge_mistakes` pass; `bridge` fails at its old crossing
bot (left alone). New rules (CLAUDE.md / AGENTS.md): always record, never
fire and forget, fix what you see, debug with pictures, test bench after
2-3 failed fixes, "note this" = general, proactive. Next: the user's OK ->
merge g11 into main, push (sriram403); or their changes after playing
F1 -> Puzzles -> 5. Before that, on 2026-10-17: #4, the lookout boards, reworked, approved
("continue") and pushed** (branch `g10`, main `f2026b2`): pictures on six
landmarks, the patrol's riddles, the handle that scrambles the dials,
snowballs and the snowy sign, binoculars 2x-8x with sway, view lanes, the
barn's snow shower made realistic, hints (hold H) that get clearer. Also
pushed: test windows can't take the user's mouse / keyboard. **Next: #5,
the lift bridge** (the user plays F1 → Puzzles → 5 and says what to
change; remember it must not be powered by the water works any more).
Before that: Milestone G, the puzzle talk: #1-#3 done and
pushed; the full run after #3 read and its 6 failures fixed (branch `g7`,
merged and pushed); then `g8` (the full run split into 22 segments so none passes the 3600 s limit) and `g9` (Naresh's random acts never interrupt a hold / work job; the save test's rack slot), all pushed (main `e2c2bf0`). The full run started after that was stopped by the user (no full run per push any more, rule 26): nothing to read in the new thread; the spare
tyre is now used up. **Next: puzzle #4, the lookout boards, in a new
thread** (the user starts it by sending this file, then plays F1 →
Puzzles → 4 and says what to change).
Milestones A-F are done, approved by the user and pushed. One part at a
time, their check before each push (rule 2), by a recorded walkthrough
first (rule 22); every change proposed first (rule 23).
Start at section 6.

---

## 2. Status right now (2026-09-29; latest at the top, 2026-10-07)

- **2026-11-09: puzzle #6, the ghat, BUILT on `g15` (`../MPG_dev`), NOT merged, NOT pushed:
  waits for the user's look at the video.** L1-L5 built and tested (`notes/TODO.md`,
  `notes/CHANGE_LEDGER.md` #6). L6: the test method ported (`tools/method_run.sh ghat`,
  `GHAT=` / `FIXTURE=`), 116 required checks, `dev/GhatWatch.gd` H1-H3, `core/Plant.gd`
  (planted bugs, off by default), `tools/method/prove_ghat.py`; each scenario passes under
  the method. The user's answers while building: Q1 Problem watches from hairpin 1; Q2 the
  UI to the polish phase (`notes/POLISH.md`). Then: the walk `tools/live/make_ghat.py`,
  `tools/record_walk.sh ghat`, the user's OK, merge into `main`, push as sriram403.

- **2026-10-17: puzzle #4, the lookout boards, done and pushed** (main
  `f2026b2`, `design/PUZZLE_CHANGES.md` #4, `notes/CHANGE_LEDGER.md` #4).
  The user's asks: codes on the landmarks, scroll zoom (realistic, 8x
  max), hardness 7-8. Built: `puzzles/LookoutRelay.gd` rewritten,
  `items/Snowball.gd` (fun mechanic 4), PlayerRig zoom / sway / rest,
  `LevelLayout.in_view_lane`, the barn's curtain (`BarnMaze`), place
  hints (`Story.hint_text` asks group `place_hint`). Walk `puzzle4`
  recorded and sent. New rules: realistic, simple to read (PRINCIPLES 13).
  Open: the `mouse` gym test fails only in `MPG_dev` (passes in `MPG`).

- **2026-10-14: the full run after #3 read and fixed; the spare used up.**
  The run (`appdata/full_after_push3.log`, resumed twice; 108 scenarios)
  had 6 failures and one script error, all fixed in `../MPG_dev` branch
  `g7` (`notes/CHANGE_LEDGER.md` #2 / #3 "Found later"): an empty rack slot
  caught the aim of a can behind it (game); the maze's snow curtain hid for
  both players if one was near (game, now per player); the weather and
  crash tests (a player left at the maze; a van flipped at speed); and
  `puzzle_resets` stopped by the old windmill's names (its 16 checks had
  not run). The user's answer: the spare is used up (no "Take the spare"
  without one; the mount says so). Frame rate alone: 143-144 fps.
- **2026-10-13: puzzle #3, the barn maze, approved ("all good") and pushed**
  (main `0f2f077`) after three rounds: a 63 m hedge maze behind the barn,
  the silo as the guide's tower, flags (two; hidden gaps snag one; marker
  flags), pits, doors in the snow half (one-way, fake, a loop), the guide's
  plan drawn in as the walker finds it, the van run round a track to the
  back gate, frights only when the walker goes round in circles, the chest
  (spare, fuel, coolant) and the push out of the van (moved here from the
  windmill). **The weather across the journey** came with it: a cloud sky,
  light snow from the windmill, the world whitening after the maze, each
  player's own fog. Frame rate alone: 144 fps. A full run in the background
  (`appdata/full_after_push3.log`, section 6).
- **2026-10-08: puzzle #2 approved and pushed** (main `e96c48b`) after
  round 2 (butt visuals, legs that show each butt, the chest in front of
  the ladder, the switch house and the wire's spark, a proper gate, woods
  that stop the van, the meadow fence and stile, the fall rule, the
  storm-wrecked lamps). New ways of working: lived in, never programmatic;
  built for humans; the change ledger and long runs only after a push
  (rules 25-26). A full run is going in the background (section 6).
- **2026-10-07: puzzle #2, the windmill, agreed and built** (`../MPG_dev`
  branch `g4`, not merged, not pushed): the 24 m windmill, the J1 gate,
  the starter lever held for 45 s, legs head-butted back, the fall and
  restart, the ladder, the napin; one paper map held by one player; the
  three fun mechanics (head-butt, map snatch, push out of the van).
  `design/PUZZLE_CHANGES.md` #2 "As built". Walk `puzzle2` recorded and
  sent; **waiting for the user's look at the video**, then merge + push.
  New design rules (rule 25).

- **2026-10-05 (late): puzzle #1, the water works, reworked, approved and
  pushed; hand-over to a new thread for puzzle #2, the windmill.** G is
  running as the puzzle talk: the user plays each puzzle from
  `notes/TEST_PUZZLES.md` (all 16, reached by **F1 → Puzzles**, which
  resets a puzzle and puts you there), says what to change, I propose
  (shaped to fit the world, with my own ideas S1, S2, ...), they answer,
  I build in `../MPG_dev`, test, record the walk, send the video, they OK,
  push. Everything per puzzle is in `design/PUZZLE_CHANGES.md`. The
  water works now: the pump inside the brick pump house (key up the water
  tower), rhythm pumping, the grey "sludge" tank bursting over the yard
  (slow motion until rinsed or dry), valve turns under pressure gulping
  blue into grey, P2's coolant jug from the opening filled at a brass tap,
  Naresh's notes giving the how-to (and a journal page), the fragment and
  a leaky oil can on the bench; the opening's gear is a self-ticking
  checklist on P2's phone, not a gate.
- **2026-10-05: hand-over to a new thread** for Milestone G (the user
  starts it by sending this file). POLISH: screenshots in the sheets
  dropped; puzzle changes discussed together later.
- **2026-10-05: Milestone F approved and pushed** (main `c1235d8`). The
  user asked me to play F3 and record it instead of testing it; I
  recorded F3-F8 (`tools/record_walk.sh`, videos in `appdata/videos/`),
  all walks passing; the user watched them: "all okay", decisions
  confirmed. Fixed on the way: a story jump now puts every creature back
  at its post, calm (the stall's creature came for the van after a jump
  back to F3). Parked: P1 once flung across the map after getting out
  to refuel (not reproduced; knocks and takes are now logged; the user
  says when it happens again and I read the session log).
- **2026-10-04: hand-over to a new thread.** The test sheet F3-F8 is
  rewritten in plain words; everything proven and merged locally, not
  pushed; **waiting for the user's test** (section 6). The user starts the
  new thread by sending this file.
- **2026-10-03: Milestone F (the return) built (F1-F9); F1, F2 approved and
  pushed; F3-F8 each proven as a watched run** (`notes/TESTING_METHOD.md`,
  `tools/live/make_f*.py`, `tools/live_all.sh`): every step of the user's
  test sheet played with real keys and pad, bugs fixed on the way (list in
  `notes/TODO.md`). Merged into main locally, **not pushed**: the user tests
  from F3 on first. Then push (as sriram403), then Milestone G (remind the
  user of `notes/POLISH.md`).
- **Stage 1** (prototype + feel pass) and **Milestone A** (homestead -> road trip ->
  water works -> broken bridge): done, approved, pushed.
- **Design agreed and pushed** in `DESIGN.md`: two homes + split tutorial, the way out
  teaching every mechanic, Bessi = an empty dusk beach inspired by Besant Nagar
  (Elliot's) Beach with the Five Roses rising from supernatural smoke (Naresh in the
  fifth), the return by a different road with Naresh (creatures follow him; he can be
  taken), Naresh's home + hidden tracker, the sunny drive home and the LiveStander
  teaser. Colour/mood curve bright -> grey -> dark -> bright. No health system: being
  caught separates you. Art stays block-out until a polish stage at the very end.
- **Small fixes** (ESC, handbrake, brakes, wheels, seated pose, van hits player,
  engine/pour/nature sounds, horizon ridges): done, 171 play-test checks pass,
  **approved and pushed** (main at `603fe46`).
- **Milestone B (foundations)**: done, approved and pushed (2026-09-24):
  - map plan v1 (`design/map_plan_v1.png`, `tools/gen/map_plan.py`) approved;
  - gyms done: `world/GymBuilder.gd` (`base` gym), `-- --gym=<name>`,
    `GYM=base tools/run_test.sh`, scenario `t_gym`; `Landscape.height_fn` lets a gym
    define its own ground; `Boot.gym_request` ("?" = none, "" = world) survives a
    scene reload;
  - developer menu done: `dev/DevMenu.gd` (F1), scenario `t_dev`;
  - chunked terrain done: `Landscape.build_terrain()` makes 250 m tiles (near 5 m
    mesh, far 20 m mesh with skirts, `visibility_range` switch at 800 m); world size
    is `Landscape.EXTENT` (static var, set by the builder; `--extent=<m>` override,
    `ARGS="--extent=4000" tools/run_test.sh perf` for load tests). 4 km: 144 fps,
    4.8 s build;
  - beat chart v1 (`design/BEAT_CHART.md`) **approved** ("happy");
  - mirrors + nav swing (user request) done: `Camper._build_mirrors()` (two door
    mirrors + rear-view: SubViewport cameras looking back, texture flipped on a quad,
    rendered only while someone is seated, round-robin one mirror every 2nd rendered
    frame from `Camper._process`; costs ~14 fps: 144 -> ~130 with both views
    driving). `Camper.swing_nav()` / `nav_aside` (N key, pad A, either seat): the nav
    label moves to the driver's private visual layer so only the passenger's camera
    draws it. Scenario `t_mirrors`;
  - full play-test after mirrors: 180 checks, 0 failures, ~130 fps;
  - **4 x 4 km greybox done** (second thread): layout data in `LevelLayout.gd`
    consts (was `LevelBuilder.gd`), mirrored in `tools/gen/layout_check.py` (checks grades/cuts/gaps,
    `--draw` makes `design/greybox_layout.png`). Roads: home_lane (homestead ->
    town -> P2 -> J1), valley_road, ridge_track, pump_house_road (J2 -> bridge ->
    J3), ghat_road (2 hairpins to the pass), beach_road (-> bessi_loop around the
    roses by the beach), coast_road (Bessi -> fishing village, salt pans, estuary
    bridge, under Tunnel Hill -> Naresh's home), west_road (-> homestead),
    tower_road (west_road -> ending watchtower -> P2). Sea + beach east, trees
    tiled, world builds ~7 s. Fixed an old bug: terrain triangles faced down
    (ground lit from below); albedo 0.6 keeps the approved brightness.
  - full suite on the new map: 180 checks pass (after fixing a lake-sound and
    two test-placement issues).
  - every road driven and timed (`tools/run_test.sh routes`, not in the default
    list; 16 min of driving at ~60 km/h). Fuel use lowered (FUEL_PER_KM 2.5).
  - **Milestone B approved by the user ("tested all good") and pushed.**
- The plan for B-G, with sub-steps, is in `notes/TODO.md`.
- **Cloud PRs #1–#6 reviewed and merged into `main` (2026-09-24):** #1 added
  Linux headless tests and GitHub CI; #4 fixed nine bugs (including the steam
  cloud and controller disconnect) and added `notes/CODE_REVIEW.md`; #5 made
  world building about 1.5 times faster with identical generated world data;
  #6 split LevelBuilder into five files without intended behavior changes;
  #2 added valve B's two kick-backs and `design/PUZZLES.md`; #3 added five
  design proposal pages for D/E/F, creatures and Naresh. A follow-up to #6
  fixed the layout test for a connected P2 pad and restored its starting layout.
  All six GitHub PRs are closed as merged. Local `main` was pulled after #3.
  The last complete windowed run, on the #2 preview with the pad connected,
  recorded **191 passes, 0 failures**. The #3 docs-only preview was stopped
  after 161 passes, 0 failures because a full gameplay run was unnecessary.
  The valve B feel remains a human judgment; the user chose the automated
  result only for this review. Treat the new design pages as proposals, not
  approved implementation decisions.
- **Three test levels done locally (2026-09-25, not pushed):** scenario timing
  added to `PlayTest.gd`. Baseline old suite: 951 seconds of scenarios, zero
  failures (`journey` 488 s, `waterworks` 91 s, `lap` 69 s). Default
  `tools/run_test.sh` now runs basic mechanic checks in the base gym, then
  teleported world checks: Quick 265 s (~4.5 min), zero failures, no script
  errors. `tools/run_test.sh full` runs the gym plus the old broad world suite
  and all eight roads: 2010 s (~33.5 min), zero failures, no script errors.
  `python tools/gen/layout_check.py` takes ~2 s, "no problems". A screenshot
  review found the fading control reminder over the objective in split view;
  it was moved to bottom right and checked on foot and in both seats (0
  failures). Current local commits are beyond the merged cloud PRs; do not
  push before the user's milestone approval.
- **Milestone C started:** `notes/TODO.md` has the approved opening's detailed
  checklist. The tyre gym has a fixed trap, a physical spare-wheel swap, flat
  handling and a 20% handbrake slope. Its 17 checks pass in 33.5 s; the
  default Quick repeat including it finished with zero failures and script
  errors. The world puncture is after Town Fuel; its story-gated teleport
  check passes (three checks). The house gym then passed 15 checks: battery
  search and torch, doors, shed, full can, real stair walk and window sightline.
  The same house now replaces P2's world block, and Town Fuel has a working
  pump; seven world checks pass. Traffic gym passed three obstruction checks;
  four cars are placed on the town lane and six world checks pass. P2's drive
  measures 20.9%, holds the van with the handbrake and rolls it without one;
  the terrain joins the slab and its screenshot was inspected. The default
  Quick repeat across all three opening gyms, base gym and world passed with
  zero failures and no script errors. The phone, per-player objectives, split
  start, pick-up and save/load of the opening followed.
- **Milestone C review (2026-09-25, Claude):** eleven fixes to the earlier
  work, listed in `notes/TODO.md` under "Review fixes" (controller journal
  button, Town Fuel off the road, town cars jamming, gym crash, tyre and nail
  visuals, phone redesign, test helper bugs). `opening_full` plays the whole
  opening with the real controls: see TODO.md for its timing. The user's test
  then found P2's house unusable (stairs, doors, drive lip) and the nails
  gated behind the refuel; fixed, `opening_p2` added to Quick (P2 walked for
  real), and Milestone C was approved and pushed.
- **Milestone D (the way out) done:**
  the way-out and creature pages were approved with every recommended answer.
  Gyms done, each with its own test, all in Quick: `tagging` (T / MMB / RT,
  a pin both players see, 200 m, 20 s), `binoculars` (pick-up, RMB / LT 4x),
  `stealth` (creature sight, hearing, suspicion, chase; being taken to a drop
  point; the cardboard box, peeking, thrown lures) and `creature` (the van:
  engine/door/horn noises, the staged attack, the tarp). Then D5 traffic
  (table-driven, `world/Traffic.gd`, the one `Lorry`) and D6 the mood curve
  (`world/Mood.gd`). Metrics are in `DESIGN.md` 6.1. D7 the windmill brake
  (`puzzles/WindmillBrake.gd`, `world/Ladder.gd`, `t_windmill`, saved) done.
  D8 the power line (`puzzles/PowerLine.gd`, bridge hut, `t_power`) done.
  D9 the lift bridge (`puzzles/LiftBridge.gd`, `t_bridge`) and D10 the ghat
  (`world/Ghat.gd`: fog, pace notes, glimpse, first attack; `t_ghat`) done.
  D11 the coast watchtower (`world/CoastWatch.gd`, `t_tower`) and D12
  (`puzzles/BarnMaze.gd`, `puzzles/LookoutRelay.gd`, `t_maze`, `t_relay`)
  done. D13 `t_way_out` (Full only) drives J1 -> the watchtower on both
  routes. Full: 525 checks (1 fixed and rerun); Quick 436, 0 failures.
  **Pushed 2026-09-26 at the user's request (main `43df9fa`)**; the user's own
  test (`notes/TEST_MILESTONE_D.md`) is pending: the windmill was checked
  ("like it"), the rest not yet.
  The tarp and the cardboard box are block-outs awaiting the user's look
  approval.
- **Milestone E started (2026-09-27, new thread):** the command key chosen by
  the user: **V / D-pad Up**. E1 built: `naresh/Naresh.gd` (follow, wait, go,
  carry, store, refuel, hold, work, get in / out of the van's bench, the
  scripted refuel mistake, nine random acts every 3-6 min announced 3 s
  before and never in a `naresh_calm` zone, taken when alone by a creature
  and left high up 200-400 m off, shouting until fetched, knocked by the van,
  save / load), `world/Workable.gd` (hold / work things), the command wheel
  (`PlayerRig`, `ui/CommandWheel.gd`), his subtitles (`PlayerHUD`), the
  `naresh` gym, F1 rows, `t_naresh` (0 failures, ~5 min). set:gyms 21
  scenarios 0 failures. **Approved by the user and pushed (2026-09-27).**
- **Milestone E done (2026-09-27 to 29), each part approved and pushed**
  (test sheets and decisions: `notes/TEST_MILESTONE_E.md`):
  E2 the Bessi beach (`world/Bessi.gd`; promenade, stall lights, the radio
  tune `tools/gen/radio.py`, the memorial on the photo line, lighthouse, the
  nav's NO SIGNAL); E3 the photo (`world/Alignment.gd`, `core/PhotoCamera.gd`:
  line up two landmarks within 2 m, the photo goes to P2's phone); E4 the
  roses (`world/Roses.gd`: sunk until the photo spot is found, smoke, they
  rise, carvings, Naresh sitting in the fifth); E5 the evidence
  (`world/Evidence.gd`: his camp, footprints for one, packing up); E6 the
  store and the boat (`world/BessiTasks.gd`, `items/FuelDrum.gd`: batteries
  from the rolled-up store, the 40 L drum under an upturned boat that needs
  three pairs of hands, Naresh on the wrong side first); E7 the storm
  (`world/StormFront.gd`: a black bank over the Beach Road, rain, lightning,
  thunder `tools/gen/thunder.py`; the roses sink; "my friend says we should
  go north"; Bessi ends on the coast road north with Naresh in the back).
  F1 → Story jumps to any Bessi step set the world up (`Story._bessi_state_for`)
  and put both players, Naresh and the van at the step (`DevMenu.go_to_step`).
  Tests: `set:bessi` (11 scenarios), `t_bessi_save`, `t_bessi_run` (Full).
- **Working in two copies (user, 2026-09-27):** `main` runs the long tests,
  `../dev` (a git worktree, branch per part) builds the next part at the
  same time; two game instances measured fine (112 vs 144 fps). The user's
  principles: `notes/PRINCIPLES.md`, `CLAUDE.md`.

---

## 3. Rules the user has set (follow exactly)

1. **Nothing on the C: drive.** All tools, downloads, caches, user data stay inside the
   MPG folder on D:. Godot's `user://` is rooted at `%APPDATA%`; `Play.bat`,
   `OpenEditor.bat` and `tools/run_game.sh` set `APPDATA`/`LOCALAPPDATA` to
   `MPG\appdata`. **Always launch Godot through `tools/run_game.sh` (from a shell) or
   the .bat files, never the exe directly.** `config/custom_user_dir_name` alone does
   NOT move user data off C: (it appends under %APPDATA%). Verify, don't assume.
2. **Milestone gate.** Finish a milestone (or a part the user asks to see), play-test
   it yourself until you are satisfied, then **stop and hand over for the user's own
   test.** Only after they approve: **push to GitHub**, then start the next part.
   Never push untested/unapproved work. Commit locally as you go (small, descriptive
   commits).
3. **"Let's discuss" means discuss.** Do not build anything the user marked "let's
   discuss" in `FUTURE.md` until you have talked it through with them and agreed a
   design. Small clear bug reports can be fixed directly (say so in your report).
4. **`notes/TODO.md` is the live checklist.** Since 2026-09-24 it is pushed to GitHub
   (the user asked, for safety); commit it with the work. Keep it up to date LIVE
   and in DETAIL: a "Right now" line at the top, `[~]` for the item in progress, and
   sub-steps added and ticked as each small piece lands, not only when a whole
   feature is done. The user opens it at any time to see exactly where the work is.
5. **`notes/MASTER_PROMPT.md` (this file) is pushed too** (since 2026-09-24).
6. **Autonomous play-test-and-fix loop.** Play the game yourself with the automated
   play-test (section 5), find problems, fix them, re-test, and only stop when
   everything you can find is fixed or you truly need the user's input. The user does
   not want to be the tester for things you can detect yourself.
7. **Report format at hand-over:** (a) what you could not test, (b) what is done,
   (c) the next step. Plain language; the user is not a professional developer.
   Screenshots from `_shots/` are welcome.
8. **Assets:** CC0 packs are approved (credit them in `CREDITS.md`; keep source zips in
   `assets_src/`, which is gitignored; copy only used files into `FindingNaresh/`). The
   user wants to **agree on the look of every new asset before it is populated** into
   the world (FUTURE item 19) — show them first. Blender use must be discussed first.
9. **Commit attribution:** use only attribution that truthfully reflects the
   contributor and follows your environment's instructions.
10. Don't spawn sub-agents unless the user asks.
11. **Keep the notes current at every step, not only at part ends** (user, 2026-09-24:
    a thread can stop at any moment and the next one must carry on seamlessly).
    - Before starting a task: write it in `notes/TODO.md` "Right now" and mark it `[~]`.
    - After every finished sub-step or test run: tick it, add the result (pass/fail,
      numbers, what was fixed) and what comes next.
    - Every time a part is finished and tested: also update sections 2, 4, 6 and 7
      here, and add any hard-won lesson to section 7.
    - Commit locally often (small commits), so an unfinished change is always either
      committed or visible in `git status` / `git diff` for the next thread.
    - Pushing still follows rule 2 (only approved work), except when the user asks
      to push the notes.
12. **Test runs must not disturb the user** (they watch videos / work meanwhile): use
    `tools/run_test.sh` (window behind all others, focus handed back, muted).
13. **Professional process** (`DESIGN.md` section 6): design first, a gym (test map)
    per mechanic, then greybox in the world, automated tests, dev menu, 144 fps budget.
14. **Working mode while the user is away (user, 2026-09-26):** build the
    milestones one after another. For each: build, play-test until clean
    (Quick after each part, Full at the end), write
    `notes/TEST_MILESTONE_<X>.md` (a step-by-step checklist for the user,
    like `TEST_MILESTONE_D.md`: what to do, what should happen, what to
    report, plus "Decisions to confirm"), **push** (allowed in this mode),
    then start the next milestone. Open design questions: use the
    provisional answers in section 6 and list them for review. **If the
    user sends a message, go back to rule 2** (one milestone at a time, their
    approval before pushing). Their reports on earlier milestones come first.

15. **The polish list, `notes/POLISH.md`** (user, 2026-09-26): changes the
    user has agreed but wants left until every milestone is built. Don't
    build them during the milestones; add to the list whenever the user
    agrees something "for later"; **remind the user of it when all the
    milestones are done, or whenever they ask.**
16. **Lessons, written as you learn them (user, 2026-09-27):** every big
    lesson (a bug's real cause, a testing mistake, a design insight from the
    user's play, a Godot trap) goes into `notes/LESSONS.md` **at once**, not
    at the end of a milestone or a full test run: a thread can be compacted or
    stop at any moment. Before leaving a milestone or a thread, go through
    the work and add what's missing.
18. **Work from first principles (user, 2026-09-27):** `notes/PRINCIPLES.md`.
    Break a problem down, test the assumption with the smallest experiment,
    then decide; never assume a limit (speed, cost) you haven't measured.
    Build in `../dev` (a git worktree) while long tests run in `main`.
17. **At the end of each milestone (user, changed 2026-10-15):** follow the
    `project-memory` skill §4 (`D:\mine\Agentics\Skills`): update the notes,
    suggest a new thread in a short message, wait 3 min; no answer → carry
    on here. Second milestone: same; still no answer → stop suggesting and
    just work. If the user asks for a new thread after X, finish X and stop.
    (Was: stop and ask before every milestone.)
19. **Remember mistakes (user, 2026-10-02):** every time an assumption meets
    a different reality, write *assumed -> reality -> fix -> habit* in the
    mistake log in `notes/ROUGH_NOTES.md` at once; read it before starting
    something similar. Every learning goes in the rough notes as it happens.
20. **"Update the md files" (user, 2026-10-02)** means every file listed in
    `CLAUDE.md` / `AGENTS.md` ("Remember mistakes...") that the change
    touches, including the user's skill `first-principles-solving` (general
    lessons only) and `AGENTS.md` for GPT and other models.
21. **Test by the watched run (user, 2026-10-02):** planned steps with
    expected outcomes, checked in parallel inside the game, stop on the first
    failure, resume from that step's save point; don't stop to check steps
    that worked (`notes/TESTING_METHOD.md`).
22. **The recorded walkthrough (the user, 2026-10-05):** keep writing the
    test sheet (`notes/TEST_MILESTONE_<X>.md`) as now; once its steps are
    written, play them myself as a watched run and **record it as a video**
    (`tools/record_walk.sh <walk>` -> `appdata/videos/<walk>.mp4`), check the
    video (frame grids), and send it with what happens at which time and what
    to judge. The user verifies by watching it instead of playing straight
    away: it shows visually what was built and done.
    (`notes/TESTING_METHOD.md` v5.) Bugs from the user's own play that I
    can't reproduce are parked: they tell me after closing the game and I
    read that session's log (`appdata/FindingNaresh/logs/`).
23. **Fit the world, propose first, add your own ideas (the user,
    2026-10-05).** When the user asks for "a room", "water", "wind"...,
    design it as the thing that belongs to that puzzle and place, write a
    short proposal (with numbers) in `design/PUZZLE_CHANGES.md` plus my own
    ideas marked S1, S2, ... (yes / no each), wait for the answers, then
    build. Puzzles keep both players on their toes the whole time
    (`notes/PRINCIPLES.md` 10).
24. **Instructions in Naresh's words (the user, 2026-10-05).** How-to's,
    "it's locked", the hints (hold H): on the way out as notes he left
    where he passed (`world/NareshNote.gd`, read with E, kept in the
    journal) and his old texts; from Bessi on, him saying it. The
    objective line (top left) stays a short plain goal; plain narration
    only for what you see, hear and feel. Done puzzle by puzzle as each is
    reworked, then one pass at the end for the rest (the opening, drives).
25. **Both out of the van, no repeats, fun mechanics (the user,
    2026-10-06).** Every stop makes the van stop and needs both players
    on foot, each with a job. Never repeat a puzzle (how it plays or what
    it's for); when the user's ask repeats an earlier puzzle or idea, say
    so and suggest a way round. A challenge can replace a puzzle (rewards:
    a view, the challenge, a new ability). At least three fun mechanics
    like the head-butt. Mistakes have real consequences
    (`design/PUZZLE_CHANGES.md` top).
26. **The change ledger; the full run only at a milestone checkpoint (the
    user, 2026-10-08; changed 2026-10-14).** A bug fix or a tuned puzzle
    is tested on its own, thoroughly: its own scenarios, its area set,
    smoke. Never the whole game for one change, and **no full run after a
    push** (the old "full run in the background after every push" made a
    loop on 2026-10-14: four full runs in a day, each finding something,
    each fix pushed, each push another run). The full run is for the end
    of a whole milestone: e.g. when every puzzle is tuned and the user
    says it all looks right, one final full run. Every change gets its
    entry in `notes/CHANGE_LEDGER.md` as it lands (what changed, what it
    could break, the tests), so the AI doing that final run can match each
    failure to its change.
27. **Bug fixes are pushed as they are solved (the user, 2026-10-14).**
    A fix to a bug (found by a long run, a test or the user) is pushed as
    soon as it is solved and its tests pass: commit, merge into `main`,
    push (as sriram403), without asking and without holding it for the
    next feature. This is the exception to rule 2, which still holds for
    new features and puzzle changes. When a new session starts, the game
    up to that point is clean as far as we know.
28. **Watch the user's real time (the user, 2026-10-14).** Before a run,
    know its cost in minutes; say it when it is long. Notice loops (a run
    finds something -> fix -> push -> another run) and stop to tell the
    user rather than going round again.
29. **Hardest idea first, then tone down (the user, 2026-10-19).** In a
    proposal, give the hardest, craziest version first (10 / 10) and what
    it costs in time; the user tones it down. Plain words, no technical
    terms (`notes/PRINCIPLES.md` 14).

---

## 5. The automated play-test (your main tool)

- **Test levels (user, 2026-09-26), like a professional team:** while fixing,
  run only the scenarios for the change (`tools/run_test.sh a,b`, seconds to
  a minute or two); then **smoke** (`tools/run_test.sh`, ~2.5 min: base gym
  controls + one short world check per system); an **area set** when a whole
  area changed (`set:opening / gyms / puzzles / creatures / driving / world`,
  3-6 min each); **full** (`tools/run_test.sh full`) before a push or a
  hand-over. The GitHub run (`.github/workflows/playtest.yml`) is
  **manual only** since 2026-10-06 (the user): start it by hand for a
  release check; on a failure it writes the failing lines as public
  annotations (read them with the GitHub API, no login needed). Don't rerun the opening or
  the long playthroughs for an unrelated fix. The plans live in
  `tools/test_plan.sh` (shared with the headless runner); `SMOKE_GYM` /
  `SMOKE_WORLD` in `PlayTest.gd`.
- **Resume (user, 2026-09-27):** a run that broke off (crash, hang killed by
  `TIMEOUT`, default 3600 s per game process, closed window, restart) goes on
  with `tools/run_test.sh resume`: PlayTest writes each finished scenario and
  its failures to `appdata/playtest/runs/progress.txt` (`--progress=`), a
  resumed segment skips those and carries their failures; finished segments
  are skipped. A failing segment no longer stops the run; one summary at the
  end (`runs/summary.txt`, logs `runs/seg_N.log`), SCRIPT ERRORs reported.
  Starting any other run clears the progress. Scenarios named on the command line run in
  the `all` list's order, not the order typed; the window
  starts at the screen edge, then PlayTest moves it BEHIND all windows and hands focus
  back (run_test.sh passes the user's window as --refocus); muted unless focused, no
  mouse grab. The user asked for this: runs must not cover what they are doing, but
  they can click the window to watch. `SHOW=1` shows it on screen. Output lines start with `[test]` (`PASS`/`FAIL`, logs,
  `shot test_x.png`). Screenshots land in `FindingNaresh/_shots/test_*.png`; view them.
- It drives the REAL input path (`Input.parse_input_event`): keys, mouse, a simulated
  gamepad on device 0; a physical P2 pad can also be connected. Add a scenario
  as `func t_<name>()` in `PlayTest.gd` and add the
  name to the `all` list in `_run()`. Helpers: `tap(KEY_X)`, `key(k, down)`, `mouse()`,
  `pad_axis()`, `pad_button()`, `wait()`, `physics_frames()`, `place_player()`,
  `face_point(p, target, dist, side)`, `van_to(poi)`, `reset_camper(i)`,
  `seat_p1_driver()`, `reset_can(tag, litres)`, `AutoDriver` (keyboard auto-driving
  along a Route; `boot.builder.network.chain([...])` makes a path), `check(ok, what)`,
  `shot(tag)`.
- Every scenario starts via `fresh_hands()` (empty hands, map/journal closed). Order
  matters: `map` runs early because others reveal the map. The `save` scenario reloads
  the scene; the test resumes in `t_save_verify` through static `PlayTest.resume`.
- **(Superseded 2026-09-26 by the levels above.)** Three test levels (2026-09-25): Quick (default, ~4.5 min): basic
  input/vehicle checks in the base gym, then world map, story, water works,
  carrying, controller, performance and save/load by teleport. Road check:
  `python tools/gen/layout_check.py`, ~2 s, when roads or hills change. Full:
  `tools/run_test.sh full`, ~33.5 min (gym, old broad suite, `journey`, all
  eight routes), when roads change and before a milestone hand-over.
- On this Windows PC, invoke
  `tools/run_test.sh` through Git Bash, capture the output to a log, and keep
  only one game instance running. Read the `[test]` PASS/FAIL lines and the
  final failure count; Godot warnings on stderr can make a PowerShell pipeline
  report exit code 1 even when the suite passes. The script now exits nonzero
  if any test check fails.
- **Real input leaks in** only with `SHOW=1` (quiet runs never get focus); if a check
  fails spuriously, re-run that scenario. Re-run single scenarios to
  confirm before chasing a failure. Tell the user when long runs are going.
- New `class_name` scripts need `tools/run_game.sh --headless --import` once before
  they can be referenced, otherwise "Identifier not declared".
- **Headless (Linux / GitHub, since 2026-09-24):** `tools/run_test_headless.sh
  [scenarios]` runs the same play-test with no window or GPU, `--fixed-fps 60`
  (deterministic: every frame is one 1/60 s physics step), Quick by default.
  Screenshots are skipped and frame-rate / audio checks only logged
  (`PlayTest.headless`). GitHub runs it plus the road check on every push
  (`.github/workflows/playtest.yml`). Use it for logic; keep `tools/run_test.sh`
  for looks, sound and fps. The headless script requires a Linux Godot binary;
  this Windows PC uses the windowed script locally and GitHub runs the Linux job.
- Also available: `-- --shot` (old capture mode); `t_overview` (top-down orthographic
  map shots) and `t_tour` (landmark screenshots) are great for checking world changes.
- **Connected-pad windowed runs:** the `layout` test now handles P2's physical
  controller and restores the initial view layout before `pad`. If the Godot
  window is minimized, physics stops and the suite can appear to hang; restore
  it behind other windows before diagnosing a test timeout. Automated pad events
  verify actions but cannot establish whether a mechanic feels fun.

---

## 6. What to do next

**Update (2026-11-06):** #1-#4 approved and pushed; #5 cut, the ramp jump in its place, merged and pushed (main `97eeefd`). **Next: #6, the ghat pace notes:** the user plays F1 → Puzzles → 6 and says what to change; then propose (hardest idea first), build in `../MPG_dev` on a new branch from `main`, record, push after their OK. Then #7 on, in `TEST_PUZZLES.md` order. The test method (`notes/method_research/FINAL.md`, `bash tools/method_run.sh ramp`) lives on `g14-final`, not merged; porting it to #6 is untested (~1 hour). The older updates below are history.

**Where it stands (2026-10-05, late): Milestone G, the puzzle talk.**
Puzzle #1 (the water works) done in two rounds, approved, pushed. **Next:
puzzle #2, the windmill**, in a new thread: wait for the user to play it
(F1 → Puzzles → 2) and say what to change; then propose (rule 23), build
in `../MPG_dev` (a new branch from main), test, write its steps in
`notes/TEST_PUZZLES.md` #2, make `tools/live/make_puzzle2.py`, record
(`tools/record_walk.sh puzzle2`), send the video with times, push after
their OK. While reworking it, turn its instructions into Naresh's notes
(rule 24). The order after that: the 16 puzzles in `TEST_PUZZLES.md`
order, then the rest of G (sound and music, settings, the .exe, the final
playthrough; the user's answers on those are still open, see `TODO.md`).

**Update (2026-10-08):** #2 (the windmill) done in two rounds, approved
("push") and pushed (main `e96c48b`). A full run was started in the
background in `MPG` right after the push (`appdata/full_after_push2.log`,
rule 26): **in a new thread, first read its result** (the FAIL and
"==== RUN" lines; if it broke off, `tools/run_test.sh resume`), match
failures to `notes/CHANGE_LEDGER.md` #2 ("could break"), write them under
"Found later", fix in `../MPG_dev`. **Next: #3, the barn maze** (the user
plays F1 → Puzzles → 3 and says what to change; propose, build, record,
push). Remember for #5: the lift bridge must not be powered by the water
works any more (the windmill already makes power to open a way).

**Update (2026-10-13):** #3 (the barn maze, rounds 1-3, and the weather)
approved ("all good") and pushed (main `0f2f077`). A full run started in
the background in `MPG` right after (`appdata/full_after_push3.log`): **in a
new thread, read its result first** (FAIL / "==== RUN" / "broke off";
`tools/run_test.sh resume` if it broke off), match failures to
`notes/CHANGE_LEDGER.md` #2 and #3, fix in `../MPG_dev`. The previous full
run (after #2) broke off at its last segment with 4 failures: two frame-rate
checks taken with two games running (rerun alone: 144 fps) and two in the
fishing village refuel ("P1 takes the full can off the rack", "the tank's
filled"): still to look at. **Next: #4, the lookout boards** (the user
plays F1 → Puzzles → 4); the snowball (agreed for #4: old snow on the high
ridge). Open question for the user: the van has never run out of spares
(the "Take the spare" prompt ignores `spare_available`).

**Update (2026-10-14):** the full run after #3 read; its failures fixed
in `g7` (section 2), the spare used up (the user's yes). `g7` merged into
main; push it when the user says so (or with #4). **This is the hand-over
to a new thread for #4, the lookout boards:** the user plays F1 → Puzzles
→ 4 and says what to change; then propose (rule 23, with the snowball:
old snow on the high ridge), build in `../MPG_dev` (a new branch from
main, `g8`), record, push after their OK, full run in the background.

**Before (2026-10-05):** Milestones A-F approved and pushed (main
`c1235d8`). F was approved from recorded walkthroughs: I played every part
of `notes/TEST_MILESTONE_F.md` (F3-F8) as a watched run and recorded it
(`tools/record_walk.sh f3` ... `f8`, videos in `appdata/videos/`); the user
watched them: "all okay", every decision confirmed (`design/RETURN.md`).

**Next, in this order:**

1. **This is a new thread (hand-over 2026-10-05).** The user chose a new
   thread for G and was reminded of `notes/POLISH.md`: screenshots in the
   sheets dropped (the videos replace them); **almost every puzzle needs a
   few changes, to be discussed together some other time** (don't change
   puzzles before that talk).
2. **Milestone G** (`notes/TODO.md`, `DESIGN.md`): read what G is, tell
   the user in plain words, and discuss its open questions with them first
   (rule 3); then build part by part.
3. **For every part from now on (rule 22):** write the test sheet in plain
   words, make its walk (`tools/live/make_<part>.py`), prove it as a watched
   run, then `tools/record_walk.sh <part>`, watch the video (frame grids),
   and send it with times and what to judge. The user verifies from the
   video; push after their OK (as sriram403, no AI attribution).
4. **Parked:** P1 flung across the map after getting out to refuel (the
   user's F3 play, 2026-10-04; not reproduced). The game logs `[knock]` and
   `[taken]`; when the user says it happened, read their latest session log
   in `appdata/FindingNaresh/logs/`. Other open questions: the end of
   `notes/ROUGH_NOTES.md`.

**How we test now (the user's method, `notes/TESTING_METHOD.md` v5):** a
planned walk per sheet part, expected outcomes checked in parallel inside
the game, stop at the first failure, fix, resume from that step's save
point; then the walk recorded as a video for the user. Long runs in the
background (`tools/run_test.sh resume` carries on a broken-off run). Every
learning into `notes/ROUGH_NOTES.md` at once, mistakes as *assumed ->
reality -> fix -> habit*; read that list before similar work.

## 8. Resuming in a new thread

**The user starts a new thread by sending this file** (they asked for short
threads with good notes instead of one long one, 2026-10-04). Then:

1. Read this file, `CLAUDE.md`, `notes/TODO.md` ("Right now"),
   `design/PUZZLE_CHANGES.md` (the puzzle talk so far: the rules for every
   puzzle at the top, #1 in full as the worked example),
   `notes/TEST_PUZZLES.md` (the sheet the user plays from), the mistake
   log in `notes/ROUGH_NOTES.md` and `notes/TESTING_METHOD.md` (v5 and the
   walk-writing notes).
2. Check `git status` and `git log -3` in `main` and `../dev`.
3. Tell the user in two or three plain lines where things stand and what
   comes next (section 6). Don't start new work unasked.

Read the files listed at the top, check `git status` / `git log -3` (and `git diff` if
anything is uncommitted: that is the last thread's unfinished work), read
`notes/TODO.md`'s "Right now" and the `[~]` items, tell the user in two or three plain
lines where things stand and what you will do next, then continue from exactly there
(section 6 for the order). Do not redo finished items. From then on follow rule 11:
keep `notes/TODO.md` and this file current after every step, so the thread after you
can resume the same way.
