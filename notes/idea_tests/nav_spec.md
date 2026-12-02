# Idea test 1: the engine's own pathfinding (spec)

Planner: a fresh Claude (Opus 5.5), 2026-12-02, from `nav_plan_task.md`. Read-only planning: nothing built, no game run.
For: GPT review -> a fresh Claude builder -> a per-scenario report to the user. Skills used: game-dev,
testing-and-verification, first-principles-solving, project-memory.

**The core, one line:** can Godot's built-in navigation give a test bot (and the keeper) that gets from A to B round
the tower's clutter with NO hand-placed waypoints, so a route never again costs ~8 minutes per retry? Scarce: the
user's real time per route fix (job 4: ~10 fresh runs, 66.8 game min, 6 hand-written detour helpers, still stuck at
step 12).

**This is a trial, not a product.** It answers YES / NO / PARTLY per scenario, with pictures. Nothing merges before
the user's OK.

---

## 0. Facts found in the code (dev, branch `g16`)

| What | Where | What it means for the trial |
|---|---|---|
| No engine pathfinding anywhere | grep `Navigation*` / `AStar` in `FindingNaresh/**/*.gd, *.tscn`: one hit, a comment (`scripts/vehicle/Camper.gd:417`) | Everything below is new; nothing to unpick |
| `goal_set` only RECORDS a goal (for the stuck watcher); it moves nothing | `scripts/dev/PlayTest.gd:4850` | The movement is in the walk helpers below |
| P1's walk: turns the player by setting `p.yaw` straight at the target each tick, holds W; stuck = < 0.3 m in 1.5 s -> `WALK STUCK` + a shot | `PlayTest.gd:12467-12500` (`_walk_to_raw`) | A straight line. Anything between start and goal is walked into |
| P2's walk: same, with the left stick at -1 (stuck: < 0.3 m in 2 s) | `PlayTest.gd:16263-16290` (`_pad_walk_to_raw`) | Same straight line |
| The tower walk's detours are hand-made per failure: `tw_h1_out` (8268), `tw_round_end` (8197), `tw_hide(.., back)` (8182), `tw_stack_stand` (8282), `tw_box_up`'s stand point (8334), `_tw_walk` (8363) | `PlayTest.gd`; each comment names the run that broke ("job 4 walk run 3: ... runs into the pots") | Each is a waypoint a navmesh would find by itself. Step 12 needs a seventh |
| The keeper steers straight at its goal: `to = goal - position`, `v = to.normalized() * speed` | `scripts/creatures/Creature.gd:675-795` (`_move`) | Same root cause as the walk bot |
| Its unstick: after 1.5 s without 0.4 m of progress it side-steps 1.6 s (alternating sides); after 3 tries it **teleports 1.2 m back** | `Creature.gd:798-825` (`_unstick`), the hop at `:817` | A "stuck" the game hides by moving it in code. Count hops as stuck events |
| The ramp is special-cased by hand ("funnels": go to the foot, then up the middle; `_ramp_route` round the side) | `Creature.gd:739-757`; `scripts/world/CoastWatch.gd:998-1050` | Another hand route a navmesh would find. Left as is in the trial (section 2.3) |
| The keeper: radius 0.3, height 2.6; speeds walk 1.3, curious 1.9, search 3.2, **take 7.0** m/s; `dormant` switch exists; `sees_standing_at(feet)` exists | `Creature.gd:21, 66, 25, 81, 890` | Its own navmesh (taller, thinner). `dormant` = a declared setup to keep it out of a traversal scenario |
| The player: capsule radius 0.34, standing 1.72 m, crouched 1.05 m; walk 4.3, crouch 2.1 m/s; jump 4.7 m/s; max floor angle 52 deg; floor snap 0.5 m | `scripts/player/PlayerRig.gd:181, 23, 24, 14, 16, 21, 174, 175` | The player bake's numbers (section 1.2) |
| The chimney: a box 1.0 x 1.2 x 2.8 m lying on its side, yaw 12 deg, at tower-local (15, 29.5), and a rusty barrel (cylinder r 0.33, 0.92 m) beside it | `CoastWatch.gd:366-368` | A low, wide StaticBody: exactly what a navmesh cuts round |
| Every tower piece is a StaticBody3D sat on the ground (`_place`) or a convex-hull rock (`_rock`), listed in `CoastWatch.pieces` | `CoastWatch.gd:164-217, 39` | The bake sees them all from their collision shapes |
| The tower: deck 16 m up; a ramp 1.8 m wide at 28 deg from the deck's back edge to its foot, box collision + two rail boxes (1.0 m high) | `CoastWatch.gd:1222-1240`; built in `scripts/world/LevelLandmarks.gd:426-480` (`_lookout`) | Walkable by slope (28 < 52); narrow once the radius is taken off both rails (section 6, doubt 4) |
| The ground: ONE HeightMapShape3D for the whole map | `scripts/world/Landscape.gd:605` | Do not hand the whole map to the bake (section 1.2) |
| No ladder or jump at the coast tower; ladders exist at the water tower (`LevelLandmarks.gd:699`, poi `water_tower_catwalk`), the radio mast (`scripts/puzzles/RadioMast.gd:104`), a loft and a silo. A ladder = Area3D: E to get on, W to climb, steps off at the top | `scripts/world/Ladder.gd:1-19` | S7's link is tried on the water-tower ladder, not at the tower |
| The Puzzles jump "tower" puts the van at the lay-by, both players on foot | `scripts/dev/DevMenu.gd:31, 908-980` | The bench's start (section 1.1) |
| v8 mover watcher: progress toward the goal summed over a 2.0 game-s window, stuck = < 0.3 m; it also captions the stuck shot ("stuck on: Chimney") | `scripts/dev/MoverWatch.gd:1-20` | The trial's stuck rule = this rule, so "stuck" means what it means in the walks |
| Test speed switch `_ts_set(k)` (proved only in gym ghat) | `PlayTest.gd:13381`; `main/notes/TESTING_METHOD.md` v8 item 2 | The trial runs 1x (section 7) |
| The straight-line walker has bitten before, at least 4 times | `dev/notes/ROUGH_NOTES.md` lines ~280, ~489, ~781 (the Problem against the van), ~1073 (the box stack) | The idea attacks a repeating cause, not a one-off |

---

## 1. The bench

### 1.1 Where it runs, and how it's reached in seconds
- **A scenario file, not a walk:** `t_nav_<sN>` entries in `PlayTest.gd` (one line each, calling into a NEW test file
  `scripts/dev/NavBench.gd`, so the 16k-line PlayTest gets ~30 lines, not 800). Run with
  `tools/run_test.sh nav_s1,nav_s2,...` (one scenario or a list), lane a or b like any scenario.
- **Start:** the Puzzles jump to `tower` (the dev menu's own code path, `DevMenu.gd:908`), then a **declared setup**
  that places the bot at the scenario's start with `place_player` (allowed: setup is declared and never claimed as
  proven; the measured part is movement only). The keeper: per scenario, either `dormant = true` at a far corner
  (traversal scenarios) or live on its round.
- **S2 starts beside the real chimney** (GPT's shortcut): P1 at step 12's start pose (B3's hide, the -0.9 side,
  1.8 m back, crouched, as job 4's take 2 had it), not after steps 1-11.
- **Expected wall time from launch to the bot's first move at the chimney: ~40-60 s** (compile check + world load +
  jump + bake). Measured in the trial (section 4).

### 1.2 What is baked, and how
- **Our own source geometry, a 180 x 180 m square round the tower** (centre: the tower; it covers the lay-by, H1-B3,
  A1, the round, the ramp foot), built by `NavBench.gd`:
  - the ground: a 1 m grid of `Landscape.ground(x, z)` inside the square, added as faces
    (`NavigationMeshSourceGeometryData3D.add_faces`). Why not the engine's parser on the terrain: the HeightMapShape3D
    covers the whole map (`Landscape.gd:605`); parsing all of it to keep a 180 m square is the slow way. *If* the
    engine's parser with `filter_baking_aabb` turns out fast (measure once: ms), use it instead and say so.
  - the clutter: `NavigationServer3D.parse_source_geometry_data` on the CoastWatch node and the coast tower's node
    (static colliders), plus the parked van's and the stacked boxes' collision shapes as they stand at bake time
    (they are RigidBodies, so the static parse skips them: added by hand, declared; a moved box makes the mesh stale,
    see doubt 3).
  - `parsed_geometry_type = STATIC_COLLIDERS`, `geometry_collision_mask` = the world layer only (not players, not
    items).
- **Two navigation maps, baked from the SAME parsed geometry (parse once, bake twice):**

  | Map | agent_radius | agent_height | agent_max_climb | agent_max_slope | cell size / height | Why |
  |---|---|---|---|---|---|---|
  | `players` | 0.40 (0.34 + 6 cm) | 1.75 (standing; crouched passes too) | 0.35 | 40 deg | 0.2 / 0.1 | the ramp is 28 deg; 0.2 m cells so the narrow ramp survives |
  | `keeper` | 0.35 (0.3 + 5 cm) | 2.6 | 0.35 | 40 deg | 0.2 / 0.1 | taller, thinner; a separate map because agents of different sizes don't share one |

  Each map's own `cell_size` / `cell_height` set to match its mesh (Godot warns on a mismatch and paths go wrong).
- **Bake on the trial's start, async** (`bake_from_source_geometry_data_async`), then **wait until the map has synced**
  (its iteration id > 0) before the first path query: a query on a fresh map returns an empty path (a classic gotcha).
- **Log the bake's cost:** ms to parse, ms to bake each map, polygon count. A picture of the mesh from above (debug
  draw on, test only) is the first picture of the trial: does it hug the chimney, pots, wall stub, hut wall, boat,
  rocks; is the ramp on it, connected to the ground at its foot and to the deck at its top.

---

## 2. The bot and the keeper

### 2.1 The test bot (test code, `NavBench.gd`)
- **Path:** a `NavigationAgent3D` added under the player at setup (test only; removed at teardown), on the `players`
  map; `target_position` = the goal; `path_desired_distance` 0.5, `target_desired_distance` = the step's arrive.
  Re-plans when the target moves > 1 m or every 2 s.
- **Real inputs only:** each physics tick, the next path point -> a direction ->
  - turn with the **real look input** toward it (P1 the mouse via `PlayTest.mouse()`, P2 the right stick), at a
    human rate (cap ~180 deg/s), and walk with **W (P1) / the left stick (P2)**. Crouch = its real key / button.
  - Fallback if the look-input turn proves fiddly in the first 20 builder minutes: set `p.yaw` toward the point as
    every walk helper does today (`PlayTest.gd:12483`) and say so in the report. Positions are never set.
- **Noticing it isn't getting closer:** the MoverWatch rule (progress toward the next path point summed over 2.0
  game s < 0.3 m, outside the arrive radius). On a stall: one re-plan from where it stands; a second stall within
  6 s = **STUCK**: release all inputs, log the blocker (the collider the body is touching, by node name), take
  `shot_side` from the side (`PlayTest.gd`, the stuck picture) and stop the scenario (no side-step tricks: the point
  is to see whether the path alone is enough).
- **Links (climb / jump):** paths are asked through `NavigationServer3D.query_path` with path metadata (types), so the
  bot knows when the next point is a `NavigationLink3D`. At a link start it does the link's own real action: a ladder
  -> walk into it, E, hold W until it steps off at the top; a jump -> run at it, Space. The link carries which action
  in its metadata (`"ladder"` / `"jump"`).
- **No path:** before moving, `is_target_reachable()` / the path's last point vs the target. Further than the arrive
  radius + 0.5 m -> **NO PATH**, reported within 0.5 game s, no input sent.
- **Other movers (S5):** the agent's avoidance on (`avoidance_enabled`, radius 0.4); the keeper carries a
  `NavigationObstacle3D` (radius 0.4, its velocity fed each tick); the bot turns the safe velocity
  (`velocity_computed`) into its stick / key direction. Fallback if avoidance can't be driven through inputs cleanly:
  the wait rule (stand still while the keeper is within 2.5 m of the next 4 m of the path; go when it has passed).

### 2.2 The keeper on the navmesh (a GAME change, off by default)
- `Creature.gd` gets `var nav_agent: NavigationAgent3D = null` (null = today's straight steering, unchanged byte for
  byte). When set, `_move` keeps choosing its goal exactly as now (state, director, funnels), and only the last part
  changes: instead of `to = goal - global_position` it steers at `nav_agent.get_next_path_position()` (target = goal,
  re-set when the goal moves > 0.5 m). `_unstick` stays as a safety net and **every side-step and every hop is
  counted** (a hop = a stuck event in the report).
- In the trial, only `NavBench.gd` sets `nav_agent` (on the `keeper` map). The game's default stays off: nothing in
  the shipped game changes until the user agrees.
- If adopted later (not in this trial): CoastWatch bakes at spawn and sets it; it gets its own check and a planted
  bug (`keeper_no_nav`: the agent ignored) per the check-list rule.

### 2.3 What stays as is in the trial
The keeper's ramp funnels and `_ramp_route`, the walk's `tw_*` helpers, LiveControl, resume. The trial compares
"path" against "straight" on the same ground; it does not rewrite the walk.

---

## 3. The scenarios

Every scenario runs **twice on the same seed: BASELINE (today's straight helper / steering) and NAV**. The baseline
proves the scenario can fail (it should reproduce job 4's sticks where it says so). Keeper `dormant` unless stated.
Each run writes one line to `appdata/playtest/nav/result.jsonl` and its pictures to `.../nav/shots/`.

| # | What it tries | Setup (declared) | Should happen (NAV) | Measure | Picture |
|---|---|---|---|---|---|
| S1 plain | Open ground, the easy leg | P1 at the van's door at the lay-by -> the ramp's foot (~45-60 m) | arrives, 0 stuck | arrived, game s vs (path length / 4.3), stuck count; path length vs straight distance | from above: the baked mesh with the path drawn |
| S2 the hard case | Step 12's leg past the chimney | P1 crouched at B3's hide (step 12's start pose) -> `tw_shell_stand()` | goes round the chimney's end on the cover side, never touches it; BASELINE must stick on the chimney (job 4 take 2) | as S1 + min clearance to the chimney / barrel; which side it went round | side-on shot at the chimney's end (`shot_side`); from above with the path |
| S2b same, crouched all the way | as S2, crouch held | as S2 at 2.1 m/s | as S2 | one side-on shot |
| S3 random | ~10 seeded start / end pairs on the `players` mesh within 70 m of the tower (`map_get_random_point`, seed 7), each 15-60 m apart, both on the mesh, reachable | P1 placed at each start, keeper dormant | >= 9 / 10 arrive, 0 hops / teleports, time within 1.5x of path length / speed | per pair: arrived, time, stuck count + blocker; totals; BASELINE totals for contrast | a top-down sheet: 10 small maps, each path drawn, failures red |
| S4 the keeper round the chimney | The keeper chases someone on the far side of the chimney (its real failure: TAKE at 7 m/s) | keeper live, sight on; P2 standing still in the open 4 m beyond the chimney's far side; the keeper placed 8 m on the tower side; 3 angles: end-on, broadside, past the barrel | reaches catch range (< 1.5 m) every time, 0 side-steps / hops; BASELINE sticks at least once (as in the picture `shots_job4/take2_step12_keeper_stuck_chimney.png`) | time to catch, side-steps, hops, min clearance to the chimney | side-on shot at the chimney mid-chase, per angle |
| S5 a creature in the way | The bot's path crosses the keeper's round while it walks it | keeper live on its round, **blind for this scenario** (`sight_cap = 0`, declared: this tests bodies, not sight); P1's leg timed to meet it mid-leg | goes round it or waits; never closer than 0.3 m capsule to capsule; arrives | min gap to the keeper, waits (count, s), arrived, time | side-on at the closest moment |
| S6 cover | Cross from H2 to B1 to B3 unseen with the keeper live (sight on) | P1 at H2; the keeper at 3 different start points on its round (3 runs) | arrives at B3 unseen (`tw_clean()` rules: suspicion < 0.3, not taken) in >= 2 / 3 | arrived, seen (max suspicion), time, waits | from above per run: path + where it waited |
| S7 a link | Climb a ladder through a `NavigationLink3D` with the real climb input | the water-tower ladder (poi `water_tower_catwalk`): a small extra bake round it, a link foot -> top exit; P1 15 m from the foot -> a point on the catwalk | walks to the foot, E, climbs, steps off, walks on | arrived, time, link used (yes / no) | side-on on the ladder |
| S7b the ramp | The coast tower's 28-deg ramp to the 16 m deck (no link: walkable) | P1 at the lay-by -> the deck's middle | path goes round to the ramp's foot and up it; arrives on the deck | arrived, time, stuck count (rails!) | from beside the ramp, P1 half way up |
| S8 must refuse | A target with no route | 3 targets: inside the chimney's footprint, the far side of the dune ridge's sea (off the mesh), on the deck with the ramp's link cut (the ramp's polygons removed by an extra obstruction) | says NO PATH within 0.5 s, sends no input; BASELINE walks into the wall until its timer | time to the verdict, inputs sent (must be 0) | none (a log line) |

**S6, how the route is picked** (GPT's point: a fixed cost can't say WHEN):
- **Where:** try the engine's own costs first: the band the round's legs see (the ring within ~15 m of the round,
  outside the cover spots) as its own `NavigationRegion3D` with `travel_cost` 4 and `enter_cost` 10, edge-connected to
  the rest. Time-box 30 builder minutes. If the split regions won't connect cleanly, fall back to **cover waypoints**:
  ask the navmesh for each leg between the six spots, score each chain by metres inside the band, take the lowest.
  Say which one ran (doubt 1).
- **When (the wait-for-cover rule):** at each cover, before an open leg, go only when `sees_standing_at(p)` is false
  for points every 2 m along the next leg, now AND as predicted 2 s ahead from the keeper's leg and speed
  (`kp_phase`, `kp_target`, its position). **Declared:** this reads game state a human gets by peeking; it is an
  oracle wait, the same way the walk's waits already read the round (`PlayTest.gd:8090` header).

**Optional, only if the budget allows (in this order):**
- S3c carrying: 3 of the S3 pairs with P2 carrying a box held out in front (job 4 run 5: the box snagged the wall
  stub). Needs a third map with radius ~0.9. It tells us whether a carried box needs its own bake.
- S2c a knocked box: after the bake, a box set on S2's path (declared). The bot must report STUCK with the box's name
  or re-plan after an async rebake of the square (ms logged); never loop.

---

## 4. The measures the user gets (the report)

One page, `notes/idea_tests/nav_result.md`, plain words first, one row per scenario:

| Scenario | Today (straight) | Pathfinding | Time | Stuck | Picture | Verdict |
|---|---|---|---|---|---|---|

plus:
- **Minutes from a change to seeing the bot try again** at the chimney (S2): the wall clock from saving an edit
  (code or a goal) to the bot's first input there, measured 3 times; compared with today's ~8 min (job 4: 7.9 game
  min for take 2 to reach step 12).
- **Hand waypoints needed:** today's tower walk needed 6 detour helpers for steps 7-11 and a 7th for step 12; how many
  the nav bot needs for the same legs (S2, S3 cover the shapes).
- The bake's cost (ms) and its picture.
- Each scenario's honest limit (what it didn't test).

Verdicts per scenario: **YES** (NAV passes, BASELINE fails or is slower), **PARTLY** (passes with a named catch),
**NO** (fails; the Godot limit named), **SAME** (both pass: nothing gained there).

---

## 5. Game code vs test code; where it lives

| Part | Kind | File |
|---|---|---|
| The bake, the maps, the bot, scenarios, pictures, the result file | test code | NEW `scripts/dev/NavBench.gd`; `t_nav_*` entries in `PlayTest.gd` (their own list, NOT added to `QUICK_WORLD` / smoke) |
| `Creature.nav_agent` + the steer-at-next-point branch + the side-step / hop counters | **GAME** (off by default) | `scripts/creatures/Creature.gd` |
| A `NavigationObstacle3D` on the keeper | test code (added by NavBench at setup) | `NavBench.gd` |

- **Branch:** `nav1` from `g16`. **Where (my pick):** its own worktree
  `D:\mine\Agentics\T3_Code_Works\FindingNaresh\nav1` with its own `appdata/` and a copy of `tools/godot`, because
  `dev` has uncommitted files right now (`notes/tscale/*`, `meter_held_build*.log`) that another thread owns. The main
  thread may pick `dev` instead; either way, nothing merges before the user's OK.
- Change ledger: one entry for the Creature change (what it could break: nothing while `nav_agent` is null; the
  `ghat_looks` / `cw_*` keeper checks cover the default path).

---

## 6. Doubts before a single run (read these first)

1. **Godot has no per-polygon area cost that moves.** Unreal's nav modifiers mark an area costly at runtime; Godot's
   costs are per region (`travel_cost` / `enter_cost`), so "the keeper's view" can't be a moving cost. S6 therefore
   uses a fixed band + the wait rule, and may fall back to our own cover-chain scoring (a little of our own code).
   **This is the first candidate for "a specific Godot limit" to try in UE5**, if S6 fails natively.
2. **The terrain is one map-wide height map.** The bench builds its own ground faces for a 180 m square; that's ~40
   lines of our code, not plug and play. Measure the engine's parser with an AABB filter once before deciding.
3. **A navmesh knows only what was there at the bake.** Boxes are carried, stacked, knocked and thrown at this puzzle;
   P2 holding a box is ~1.6 m long, not 0.4 m round (job 4 run 5). Moving clutter needs a rebake or obstacles, and a
   carrying player needs a wider map. S3c / S2c probe it; the core scenarios don't.
4. **The ramp is narrow for a navmesh:** 1.8 m between rails less 2 x 0.4 m radius leaves ~1.0 m; with 0.2 m cells
   it should hold, with 0.25 m it may break into pieces. If S7b fails here it is a bake setting, not a Godot limit
   (try 0.15 m cells before calling it).
5. **Pathfinding fixes the walking legs only.** Of job 4's failures, steps 7, 11 and 12 were walking legs; steps 8 and
   9 were aiming / a wrong control (P2 walked with P1's key); those stay. Expect the tower walk to still need fixes.
6. **The tower walk's start still costs ~8 min to reach step 12** until resume is solved (idea test 2). The bench
   proves the bot at the chimney in ~1 min; the real walk's cycle only shrinks with resume too.
7. **Cost told before vs this spec:** the brainstorm told the user "~1-1.5 h"; this full set is ~5.3 builder h
   (section 7). A lean core (S1, S2, S3, S4, S8) is ~3.8 h. Say so to the user before starting.
8. **Two pathing systems on the keeper:** with `nav_agent` set, the funnel still rewrites the goal near the ramp; the
   nav path then leads to that goal. Fine for the trial (S4 is away from the ramp); for real use the funnel can go.
9. **S6's wait rule reads game state** (`sees_standing_at`), which no human can. Declared; a test bot doing what a
   peeking player does, faster.
10. **Avoidance (S5) steers by velocity; our players move by inputs.** Turning a safe velocity into stick input may
    wobble; the fallback is the simple wait rule. If both fail, that's a named PARTLY, not a Godot limit.

---

## 7. Cost, per part

Speed: **1x for every run.** Why: time is a measure here, the keeper's timing decides S5 / S6, and test speed 2x is
proved only in gym ghat (TESTING_METHOD v8 item 2); navigation and avoidance at 2x would add an untested variable.
Lanes: one game at a time is enough; lane b if the main thread runs something on lane a.

| Part | Builder h | Game min (incl. BASELINE runs) |
|---|---|---|
| Worktree, NavBench skeleton, the bake (geometry, two maps, sync, ms log, mesh picture) | 1.0 | 3 |
| The bot (path, look + walk inputs, stall / STUCK, NO PATH, shots) | 1.0 | - |
| S1, S2, S2b, S8 (+ baselines) | 0.5 | 4 |
| S3 random (+ baseline, top-down sheet) | 0.4 | 6 |
| The keeper's nav branch (game) + S4 x 3 angles (+ baselines) | 0.6 | 4 |
| S5 (avoidance or the wait rule) | 0.4 | 2 |
| S6 (native costs time-boxed, or cover chain; the wait rule; 3 runs) | 0.6 | 6 |
| S7 ladder link + S7b ramp | 0.4 | 3 |
| Report, pictures looked at, ledger, commit | 0.4 | - |
| **Total** | **~5.3 h** | **~28 game min one pass; budget 50 game min with re-runs; stop and report at 80 %** |

Lean core if the main thread wants it first: bake + bot + S1, S2, S3, S4, S8 + report = **~3.8 builder h, ~18 game min**; then
S5-S7 as a second job if the core says YES.

Watching (the project's rule): every run is watched every few seconds (the result line, the bot's step, errors); off
plan -> stop it, look at the picture, say so.

---

## 8. What we will NOT do in this trial
- The real tower walk, its route helpers, its video, its step 12 fix.
- Resume (idea test 2), save points, autoq.
- Other puzzles, Naresh's walking, the van's driving.
- Turning the keeper's nav on in the game by default, removing the funnels, any merge into `g16` / `main`.
- New checks / plants for the manifest (only if the user adopts it: then the keeper's nav gets its check + plant).
- GPT live play.

---

## 9. The builder's report shape (its last message)
Per scenario the verdict row (section 4), the change-to-retry minutes, the bake's ms, the pictures' paths, the
running game-minute tally, what it had to change from this spec and why, and any Godot limit it hit (named, with the
smallest case that shows it: that case is what UE5 would be tried on).

---

## REVIEW AMENDMENTS (referee, main thread, 2026-12-02 ~10:55 PM) -- these OVERRIDE everything above

Source: GPT Astra 6.2 high's review `nav_review_gpt.md` (work Codex, Standard tier). The referee applied its changes
as written; no spec of the referee's own. **Disputes: none** (nothing sent to the user). The referee checked GPT's three
code corrections in the code before applying them (LiveControl.gd 412-421, MoverWatch.gd 117-155, job4_report.md
step-12 row): all three are right.

### A1. Scope: the lean set only
- **Run: S1, S2, S3, S4, S8**, all on the ground round the real chimney.
- **Cut, reported as UNTESTED with the reason:** S2b (same stance and goal as S2 once crouch is held), S5 (avoidance;
  the keeper and the players pass through each other under today's collision masks, so arrival tells nothing), S6
  (cover: a stealth failure on a walkable route is about WHEN, not an engine reason; revisit only if exposure is what
  is left blocking step 12), S7 / S7b (ladder link, ramp: not on the failed leg), S3c / S2c (a carried box snagging,
  a moved box making the map stale: real possible misses, never priced).

### A2. Budget, checkpoint, stop
- **~2.8 builder h, 10-17 game min for one pass** (none of these are measured build times).
- **Checkpoint at 90 builder minutes:** write it into the result file: the local mesh picture, the straight and the
  routed chimney attempts (S2), the elapsed retry time, what is still missing. If the keeper (S4) hasn't run, its
  verdict is PENDING.
- A budget stop = **INCOMPLETE** for the cases not reached, with the measured cost and where it got.

### A3. Baseline rule
- Paired BASELINE (today's straight helper / steering) runs ONLY where a known failure is the reason: **S2 and S4.**
- S1 is the positive control (both modes run it, both must arrive within the deadline: a failure there isolates
  controls, mesh placement or timing before any clutter). S8 is the negative control (NAV only).
- If the straight route clears the chimney, keep that result. Check the start pose and the obstruction against the
  original take before claiming an improvement. **Never tune the baseline until it fails.**

### A4. The bench and the bake (replaces 1.2's 180 m square and its two maps)
- **A patch covering only the chosen cases** (the chimney / B3 / shell stand area and S3's pairs). Omit the distant van
  and box stack; include nearby obstacles exactly as actually placed.
- **One conservative clearance profile for both bodies** if a ground-level route fits both: radius >= the player's
  (0.34 m + margin, so 0.40), height >= the keeper's 2.6 m. Say in the report that narrower passages and low ceilings
  stay untested with it. (Two maps only if this one profile can't route round the chimney; say so if used.)
- After baking: **check a top view against the physical chimney and barrel** and **query a known connected pair**
  (an iteration id alone cannot show the latest geometry is present).
- **The terrain:** one scaled height map on a **5 m grid** (`Landscape.gd:14, 605-616`); a 1 m sampled patch is a
  reconstruction. Check real floor contact and obstacle alignment before blaming the engine.
- The Puzzles jump parks near a lay-by picked ~90 m from the tower (`LevelBuilder.gd:139-160`, `DevMenu.gd:974-1001`).

### A5. The bot (replaces 2.1 where they differ)
- **Keep:** real P1 look, crouch and movement inputs; a deadline; stall evidence (side shot + the touching collider).
- **One path per fixed goal, one retry on a stall.** Skip P2 steering, link metadata, periodic re-planning.
- Direct yaw (setting `p.yaw`) may be used to DIAGNOSE steering only; a result driven by it earns at most **PARTLY**
  for real controls.
- **A moving waypoint must not restart the stall deadline each tick.**
- **The stuck rule (correction):** section 0's MoverWatch line is out of date. The current rule
  (`MoverWatch.gd:117-155`) is displacement from an anchor, an arrival margin, and special handling for blocked lines
  and pacing. Either read MoverWatch's own verdict, or label the bench's own deadline as a separate rule (never call
  it "the MoverWatch rule").

### A6. The keeper (2.2-2.3, kept with two additions)
- Keep: the opt-in steering change (null = today's code, byte for byte), normal goal selection, the existing recovery
  and its side-step / hop counters.
- **Keep the FINAL goal's stopping radius separate from the intermediate path points**, or it stops short of a corner.
- **Check the default steering with the switch OFF** (unchanged behaviour).

### A7. The cases (replace section 3's rows for S1, S2, S3, S4, S8)
- **S1 open (simplified):** a short, visibly clear leg beside B3 (not from the lay-by). Both modes arrive within the
  deadline.
- **S2 chimney (kept, sharpened):** crouched throughout, from the ACTUAL step-11 end to the ACTUAL shell stand. Freeze
  and log both endpoints, the shell's identity, the nearby box and P2's placement. The nominal hide point is an
  approximation: check it against the recorded feet and shell positions of job 4's take 2 (step 11 accepts an AREA;
  step 12 asks for 0.4 m arrival, `tools/live/make_tower.py:132-135`; the goal depends on the nearest surviving
  shell, `PlayTest.gd:8370-8394`). Identical setups for both modes.
  - BASELINE: **the walk's real helper wraps the straight walk in up to 3 alternating side-steps**
    (`LiveControl.gd:412-421`). Record the first stall / contact (the raw helper's result = "first obstruction",
    labelled so) AND whether the side-step recovery eventually arrives.
  - NAV: physical arrival within the walk's 0.4 m, no stall, no hand detour; record the side it went round. With the
    keeper asleep either clear side answers traversal; an exposed route leaves stealth unresolved (say so).
- **S3 sample (simplified):** ten short pairs inside the baked patch, **coordinates frozen (written to a file and
  committed) before running.** Include lines that cross clutter. Don't keep only pairs the tested planner calls
  reachable (that hides missing connections): publish every result, including rejected endpoints and why; physically
  check disputed pairs. A timeout, a wrong level or one genuine stall is a reported miss even at 9 / 10. **No baseline
  runs, no ten-picture sheet.**
- **S4 keeper (kept, sharpened):** one witnessed blocking angle first (the angle of
  `shots_job4/take2_step12_keeper_stuck_chimney.png`). P1 kept away. Before blaming a stall, verify the keeper is in
  TAKE, chasing the intended target, with the chase goal expected. Count every side-step and hop; require the ACTUAL
  catch. A second angle only if the baseline simply strolls through. Neither reproduces -> report that. TAKE can
  switch to a last-seen goal and give up (`Creature.gd:458-465, 716-728`): log a loss of pursuit separately from a
  stall. Its fourth failed recovery moves it 1.2 m back and 0.2 m up (`:798-824`). The keeper is on layer 32 and
  omits players from its mask (`:154-155`); players omit 32 (`PlayerRig.gd:172-173`).
- **S8 no route (simplified):** ONE physically isolated walkable target with a clear gap, on the same synced map
  (NOT inside the chimney: that point can fall inside the arrival tolerance). Verify start and target each lie on
  their intended surface. A partial path, a nearest-point snap or movement toward the gap does not count as arrival.
  Pass = zero movement input and a refusal within 0.5 game s after the map is ready.

### A8. Measures and report (section 4, corrected)
- One row per case; the path drawn over the actual ground; a side view at each meaningful stall; parse and bake
  time; the **local edit-to-first-input wall time across three launches**.
- **Timing correction:** take 2 ENTERED step 12 at **6:56** on the recording clock; 7:52 is the whole failed take
  (`notes/watchtower/job4_report.md:58-73`). Report bench seconds from a saved edit to the first movement; a speed-up
  claim needs matched wall-clock endpoints.
- **Hand waypoints:** count only for legs actually run. Several of the six `tw_*` helpers pick interaction poses or
  send controls, so "six detours eliminated" is unproven: don't claim it.
- Kept: 1x watched runs, lane-specific outputs, ledger entry, no merge. Omitted: the full walk, resume, adoption work.

### A9. When a failure points at UE5
A reproducible failure merits a UE5 comparison only after checking that the collision geometry, the connected mesh,
the endpoint, the chase state and the input follower explain none of it. Then carry the SAME minimal failing geometry,
actor sizes, endpoints and success measure into UE5. The cost of moving engines has no bearing on that comparison.

### A10. Where (referee ruling on section 5's open pick)
Its own worktree `D:\mine\Agentics\T3_Code_Works\FindingNaresh\nav1`, branch `nav1` from `g16` (the spec's pick:
`dev` has another thread's uncommitted files). Made by the referee before the builder starts.
