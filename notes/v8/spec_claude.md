# v8 spec (Claude, blind), 2026-12-01

Read in `dev` (branch v8 = main cfc2ce1). Skills loaded: testing-and-verification, first-principles-solving, game-dev.
Plain words; each point names the file / function and why. "Builder" = the fresh Claude builder.

## 0. What the code and one clean run say first (measure, then decide)

- **The last clean ghat walk** (`appdata/.../points/ghat_20261127_152459_15212/walk.log`, 379 s) by step: drives
  3 / 6 / 19 = ~117 s, creature encounters 9 / 12 = 118 s (Ghat's own clocks), cooling 15 = 34 s (a clock), P2's spring
  walks 14 / 17 = 38 s, the rest = taps, holds and **teleports** (`_to_tarp_corner`, `_to_door`, `place_player`).
  The players at 2x save **~15-20 s (~5 %)**: step 14's walk finishes earlier, and that time is just waited out in step 15
  (cooling). On the ghat the real gains are the **stuck rule** (a silent stuck costs up to the step's 100-200 s limit
  today) and **measured limits**. On walks where the players and Naresh walk a lot (f3-f8) the dial is worth more.
  The creature call helps walks where a creature has to wander over.
- **The game already has a speed factor:** `PlayerRig.slow()` scales speed, acceleration, gravity (x f²) and the jump
  (x f), so a jump keeps its shape. The player's dial reuses that path.
- **At dial 1 the game stays byte-for-byte the same:** every dial use is `x * 1.0` or `x / 1.0`, which IEEE floats
  compute exactly. Proved by check C10 anyway.
- **No navmesh.** Naresh has his own A* (`Naresh._plan`, `_path_partial`). The players' helpers and the creature walk in
  straight lines.

## 1. Each mover's goal (where it comes from; no goal = not judged)

New test-only file `scripts/dev/MoverWatch.gd` (RefCounted, preloaded by LiveControl, like GateObs). It **only reads
the world**: no planner calls, no RNG, no writes to game objects. Goals:
- **P1 / P2:** a new `PlayTest.goals: Dictionary` (`"p1"` / `"p2"` -> `{to, arrive, by, detour}`). It is set when
  `_walk_to_raw` / `_pad_walk_to_raw` start and cleared when they return. LiveControl `"walk"` sets it for the whole command,
  so the 3 sidesteps (`hold D/A 1 s`) run under the same goal with `detour = true`. Teleports (`place_player`, `go_to`,
  `_to_tarp_corner`, `_to_door`), holds, taps and seated players get no goal and are not judged.
- **Naresh:** read from his own state. GO -> `go_point` (arrive 0.8). FOLLOW with the leader on foot and further than
  `FOLLOW_NEAR + 0.6` -> his current waypoint `_path[_path_i]` if he has a path, else `leader.global_position`.
  JOB / ACT with a path -> the waypoint. SEATED, WAIT, IDLE, TAKEN, KNOCKED -> no goal.
  The goal is the **waypoint** rather than the end point because his planner walks round things on purpose (farther first).
- **Van:** while `drive_until` runs (a new `PlayTest.van_goal = {road, stop_idx, ad}`, cleared before its braking loop),
  progress = **`ad.progress` along the road** (route samples), never a straight line. Hairpins fold back
  (game-dev §2). No goal while braking, parked or not driven.
- **Creature(s)** (group `creature`): goal = `goal_now`, but only when its flat distance is > 1.6 m (beyond every stop
  radius in `Creature._move`: 0.3 / 1.5 / BOX_STARE) and it is not `dormant`, not scared, and not in a "stop and look"
  (`_noticed_t < ATTEND`). A creature run by a director (the ghat's Problem) **is** judged: being stuck doesn't depend on speed.
- **Goal change:** when the goal moves > 1.0 m from the one the best distance was measured against, the best distance resets.
  So an orbit (VAN state, the ghat's round) never reads as stuck while it moves, and a stalled orbit (its goal is fixed
  relative to itself) does.

## 2. What it touches, in words a person reads

`MoverWatch.touching(mover) -> String`, from `get_slide_collision(i)` after the last `move_and_slide` (players, Naresh,
creature). Floor hits (normal.y > 0.6 on `Terrain`) are skipped; the first wall-like hit is named by `name_of(collider, at)`:
- the van (one `Hull` shape; the wheels are ray-casts): the hit point in van-local space. Within 0.7 m of a wheel position
  (`±TRACK, ±WHEELBASE`): "the van's front-left / back-right wheel". Otherwise "the van's nose / back doors / left side /
  right side", from the bigger local axis.
- a `PlayerRig`: "P1" / "P2". `Naresh`: "Naresh". A `Creature`: "the creature" (+ "Problem" when it is `ghat.problem`).
  A `Carryable`: its `item_name`.
- the `Terrain` hit from the side: "a slope / step in the ground (Δy m)".
- anything else: the node name plus its parent ("rock_12 in Thicket"), plus the hit position rounded to 0.1 m.
- The van itself: wheel contacts (`w.get_contact_body()`, cheap, every report) and, **at FAIL time only**, the body
  shape query and 3 forward rays already in `PlayTest.van_stuck_report` (move that code into `MoverWatch.van_detail()`
  **without its P2 teleport**: it moves a player).

## 3. "Path exists": honest version

A real "path exists" needs a navmesh, which the game doesn't have. Baking one is a new system to build and to test: **dropped**.
What is reported instead (each labelled for what it is, and **never judged**):
- Naresh: `"plan": "full" | "part-way" | "none"` from `_path_partial` / `_path.is_empty()` (his own planner, read only).
- players and the creature: `"line": "clear" | "blocked by <name>"`: 4 rays as in `Naresh._clear` (knee, chest, ±0.3 m
  sides), from the mover to its goal, mask `1 | 8 | 64`, excluding the mover and its held item. It says the straight line,
  never "path".
- van: `"road": off-road metres` from `route.nearest`.

## 4. Reports, the stuck rule, allow names

- **Where:** `user://live/points/<run>/movers.jsonl`, one line per watcher tick (0.1 s), beside the run's `walk.log`:
  `{"g": game_ms, "i": step, "dial": {...}, "m": {"p1": {"goal": [x,y,z]|null, "by": "walk note_stand", "d": 3.42,
  "best": 3.40, "since": 1.3, "touch": "the van's left side", "line": "clear", "v": 4.3, "detour": false}, "p2": ..., "naresh":
  {..., "plan": "full"}, "van": {"prog": 812, "road": 0.6, "wheels": "FL:Terrain,..."}, "creature": [...] }}`
  (~1.5 MB for the ghat walk). The file is buffered and flushed once per second.
- **The rule (in `LiveControl._watcher`, each tick, game ms via `PlayTest.gms()`):** a mover with a goal is **stuck** when
  it has gone **2.0 game s** without a new best distance (closer by ≥ 0.3 m; the van: `ad.progress` up ≥ 2 samples). Not judged:
  within `arrive + 0.5 m` of the goal, during a declared detour (a sidestep, the creature's `_detour_t > 0`; at most 3 per
  goal, the 4th counts), and in the first 0.5 s after a goal is set (Naresh plans, the van pulls away). Game seconds,
  because a lagging PC slows game time and the wall clock would fire early.
- **FAIL at once:** `_failed(text, "stuck", "<mover>")`. Add `"stuck"` to `walkgate.QUALIFIABLE_KINDS` (it is a game outcome).
- **Allow names (step `allow`):** `"still:p1"`, `"still:p2"`, `"still:naresh"`, `"still:van"`, `"still:creature"`, `"still:*"`.
  The old `"naresh_still"` / `"van_still"` also mean `still:naresh` / `still:van`.
- **The old 5 s van and 6 s Naresh rules stay** (CLAUDE.md: a check is removed only with the user's OK). The 2 s rule
  fires first. Q4 asks whether to remove the old ones.

## 5. The stuck picture (looked at FIRST)

- `PlayTest.shot_side(tag, mover_pos, blocker_pos) -> String`: a temporary `SubViewport` (1280x720, `world_3d =
  p1().get_world_3d()`, `UPDATE_ONCE`) with its own `Camera3D`. **It moves no player** (lesson 2026-11-11: `obs_shot`
  moved P1's camera). Camera: at the midpoint M of mover and contact point, out sideways (perpendicular to
  mover->blocker) by 4 m (6 m for the van), 1.6 m up (where a person stands), looking at M + 0.5 m up. Try the left side,
  then the right if the ray from the camera to M is blocked, then 45° above. With no blocker named, it looks side-on
  across the mover's heading. Reuse `shot`'s nodraw path (`_picture`, `render_loop_enabled`) and `_capture_row`.
  Headless: no picture; the FAIL line says "no picture: headless".
- The data (positions, contact) is caught **in the FAIL tick**; the picture is taken first thing in `_end_walk`, before
  `walk_fail`. Files: `points/<run>/stuck_<i>_<mover>.png` plus the usual `test_walk_fail.png`.
- FAIL line: `P1 stuck on: the van's back-left wheel (going to note_stand, 3.4 m short, no closer for 2.0 s; line
  blocked by van) picture: <abs path>`.
- `end.json` gets `"picture"` (the side shot, the first to look at), `"pictures"` ([side, walk_fail]), `"mover"`,
  `"blocker"`, and `"mover_tail"` (that mover's last 30 report lines). The live.py result prints `LOOK FIRST: <picture>`.

## 6. Step limits from a measurement

- `LiveControl._end_walk` adds `"step_ms": [[i, name, game_ms, dial_tag]]` to `end.json`, one row per finished step
  (game ms from the step line to the next).
- `tools/live.py`, after a **DONE fresh** run: for each step with no measurement yet, write
  `tools/live/<walk>.times.json` `{name: {"hash": sha1(step json), "dial": tag, "game_s": x, "run": id, "date": d}}`.
  It never overwrites a measurement: a slower later run would loosen the limit. A changed step (new hash or dial) counts
  as unmeasured.
- Applying: live.py puts `"limits": {name: ms}` (3 x game_s + 2 s: one stuck window, so a 1 s step isn't flaky) at the
  **top level** of the walk it sends. Not in `steps`: `walkgate.steps_hash` must not change with every new measurement,
  or each one would void the qualified points. LiveControl checks a measured limit on **game ms**. An unmeasured step keeps
  today's `max` (default 300 s) on `el_ms`, and walk.log says `limit: unmeasured (max 300 s)`.
- Expect `within` deadlines stay as written this round (Q3).

## 7. The speed dial

- **`scripts/core/SpeedDial.gd`** (`class_name SpeedDial`, statics `players := 1.0`, `naresh := 1.0`, `creatures := 1.0`).
  Only LiveControl sets it, right after `seed(...)` at the step start (`_run_walk`, ~line 902, no await between). So a
  fresh run and a resume switch it in the same tick. It goes back to 1 in `_end_walk`. A real game never sets it.
- **Walk JSON:** a top-level `"dial"` (default **1** when absent, so existing walks don't change) and a per-step `"dial"`:
  a number, or `{"players":2,"naresh":2,"creatures":1}`. It's named `dial`, not `speed`: `SPEED=fast` already means engine
  speed in method_run. `make_ghat.py` sets the walk to 2 and steps 3, 6, 9, 12, 15, 19 to 1 (drives, encounters, cooling).
- **Players** (`PlayerRig._walk`): `var f := slow() * SpeedDial.players` (speed, accel, gravity f², jump; same jump
  shape). **What the game hears and sees stays a 1x walk:** a new `gait_speed() = planar / SpeedDial.players`, used for
  `_step_phase` (same steps per **second** as at 1x), step loudness and `Hearing` level (WALK, not SPRINT), the step
  sound (pass `slow()`, not `f`, as pitch), head bob, drips, `_wet`, `sight_range()`, and `MazeFrights` lines
  193 / 375 / 391 / 438. Ladders (`_climb`) stay 1x this round.
- **Held items** (`Carryable._physics_process`): while held, `max_v` and `response` x `SpeedDial.players`. Without this a
  heavy item lags 2.4 m and is dropped (`SNAG_DISTANCE`).
- **Naresh** (`Naresh._move`): the target `dir * SpeedDial.naresh` and accel x the dial. `planar / dial` for steps and
  Hearing. His jump stays 1x.
- **Creatures** (`Creature._move`): `spd *= SpeedDial.creatures` **only in WANDER with no director**. TAKE, SEARCH, VAN,
  CURIOUS and the ghat's Problem stay 1x: those are the encounter, and their senses run on clocks (the user's own rule:
  a speed-sensitive section is 1x).
- **Van: not at all this round (my pick, Q1).** A 2x van is a different vehicle: 4x energy, 4x braking distance, heat and
  fuel from load, hairpins at twice the speed. Every drive would turn speed-sensitive. `"van"` in a dial is ignored, and
  walk.log says `van 1x (not built)`.
- **Clocks left alone, and why:** the dial changes no `delta`, `Engine.time_scale` or tick rate. Every clock still reads
  `delta`, `Time.get_ticks_msec` or `PlayTest.gms()` as before: Camper fuel (per km + `FUEL_IDLE_PER_S`), temp / coolant /
  leak rates, `Hearing.KEEP_MS` (wall ms), Ghat `phase_t` / `quiet_t` / `_window_t` / `_stop_t` / breath, Creature
  suspicion `FALL` / `_noticed_t` / `_sight_t` / `_lost_t` / `_search_t`, Naresh `_bubble_t` / `_stuck_t` / `_excuse_ms`,
  Storm / StormFront / Weather, puzzle timers, the player's flashlight / slime / wet / knocked timers.
  **Guard:** `tools/method/dial_lint.py` fails when `SpeedDial.` appears outside an allow-list of (file, function) pairs:
  PlayerRig `_walk` / `gait_speed` / `sight_range`, Carryable `_physics_process`, Naresh `_move`, Creature `_move`,
  MazeFrights, LiveControl, MoverWatch.
- **Resume:** the point records `"dial"` (the step's dial) and GateObs adds `test.@dial`. The dial is plan, not world: the
  restore doesn't set it, the step start does. This build changes the producer identity, so the ghat point 14 must be
  qualified again (autoq does it on the next failure).

## 8. The 2x -> 1x replay

- **Tool:** `tools/method/dial_replay.py <walk> --run <run>`, called by `tools/play_walk.sh` right after `autoq.py`,
  and only when `end.json` is FAILED and that step's players / naresh / creatures dial was > 1.
- **From:** the point autoq qualified for that step (`<run>/<i>`). If autoq refused it (engine on / held item / crouch),
  the nearest earlier qualified point. If there is none, a fresh run with that step at 1x, saying so (the cost is in the log).
  The message sends `"dial_override": {"<step>": 1}`, `no_last_fail: true` and `stop_after: i`.
- **Verdict:** PASS at 1x -> "speed-made fake". The step is written into `tools/live/<walk>.dial.json`
  `{name: {"dial": 1, "why": fail text, "run": id, "replay": id, "date": d}}`, and walk.log + stdout say
  `step <i> marked 1x for good`. FAIL at 1x -> "real bug at step <i>", and the original `last_fail` stays (resume default
  unchanged).
- **Kept for good:** `live.py` merges `<walk>.dial.json` into the steps when it loads the walk (it can only **lower** to 1).
  `make_<walk>.py` reads the same file when it writes the JSON, so regenerating keeps it. The dial is in the steps, so a
  marked step changes `steps_hash`: correct, because that step now plays differently.
- An autoq child's verdict is about the same dial; the replay is a separate run and never counts as a resume receipt.

## 9. The creature call

- **Command:** `{"do": "creature_call", "dist": 30}` -> `PlayTest.creature_call(dist := 30.0) -> bool`, added to
  `INPUT_CMDS` (it changes the world).
- **Which creature:** the nearest in group `creature` with no director, not dormant, not `keeps_post`.
- **Where:** 16 points round the players' midpoint at `dist` (default 30 m: past SPRINT_STEP hearing 18 m and out of
  sight). Rejected: inside either player's view cone (60°) with a clear line, within `Landscape.ROAD_HALF + 2` of a road,
  a blocked spot (a capsule shape query), or slope > 25°. Placed at `Landscape.ground + foot offset`, velocity 0,
  `reset_physics_interpolation()`; its mind is reset to WANDER (suspicion 0, no target).
- **Who may use it:** only walks with top-level `"creature_call": true` (set in `make_<walk>.py`). Otherwise it is refused
  (`ok:false` -> a `do` FAIL). Never the ghat: Problem's coming IS the test. Walks about how a creature finds the players
  never set the flag.
- walk.log: `creature call (declared setup, not proven): <name> from A to B, 30 m, out of view`.

## 10. Quick check + planted control per piece

New probe walk `tools/live/make_v8probe.py` -> `v8probe.json`. It starts from a dev-menu jump with both players, Naresh
and the van on open ground (the builder picks one, e.g. f3's start). Steps: P1 walk 15 m, P2 pad-walk 15 m, Naresh GO
15 m, creature call + a 10 s wander, a short drive, a 5 s idle clock probe. Dial 2. About 1.2 game min. Plants go in
`Plant.gd`, rows in a new `tools/method/v8_manifest.json`, proved by `tools/method/prove_v8.py` (as `prove_ghat.py`: a row is
PROVED only when the check FAILS with the plant and PASSES on the clean run). Every row also goes into `notes/CHANGE_LEDGER.md`.

| # | Plant | Check (must FAIL planted) | Clean |
|---|---|---|---|
| C1 | `rock_in_path`: a boulder `rock_planted` on P1's line | FAIL kind stuck, text names `rock_planted`, picture file exists and is named in end.json, ≤ 2.6 game s after contact | PASS |
| C2 | `rock_in_path_p2` (same on P2's pad walk) | names `rock_planted` | PASS |
| C3 | `naresh_wall`: a wall across his GO line | "Naresh stuck on: wall_planted" (or plan "part-way" + stuck) | PASS |
| C4 | `creature_wall`: a box round the called creature | "the creature stuck on: crate_planted" | PASS |
| C5 | `van_log`: a log across the drive | "van stuck on: log_planted", wheels named | PASS |
| C6 | `fuel_dial`: idle fuel x SpeedDial.players | `dial_lint.py` FAIL + clock probe: fuel drop over 5 game s = 5 x FUEL_IDLE_PER_S ± 0.001 | PASS |
| C7 | `dial_hearing`: steps use planar, not gait | 3 s 2x walk: every Hearing step = WALK_STEP, count = the 1x rate ± 1 | PASS |
| C8 | `dial_snag`: snag distance / dial | probe step FAILS at 2x; dial_replay says "fake", writes dial.json | (replay PASS at 1x) |
| C9 | `call_in_view`: placed in front of P1 | after the call: on ground ±0.3 m, dist ±2 m, outside both views, suspicion 0 after 1 s | PASS |
| C10 | `dial_leak`: default 1.0000001 | dial-1 identity: the ghat point-14 resume played in old build (main) and new build at dial 1, t3 rows + end obs bit-equal | PASS |
| C11 | `limit_tiny` (times.json with 0.1 s for a step) | FAIL kind limit, "measured 3x" | PASS |
| C12 | (no plant) call refused | creature_call in a walk without the flag -> `do` FAIL | n/a |

C1 also proves the sidesteps: 3 detours, then FAIL. C8 also proves the "real bug" path: C1's run replayed at 1x still fails.

## 11. Cost: one build, ONE check round

Build order (cheapest and surest first): (1) SpeedDial + `dial_lint` + C10; (2) MoverWatch reports (read only) + goals in
the helpers; (3) the stuck rule + names + end.json; (4) `shot_side`; (5) step_ms + times.json + limits; (6) the dial in
players / held items / Naresh / the wandering creature; (7) creature_call; (8) dial_replay + dial.json; (9) v8probe + plants +
prove_v8 + manifest + ledger; `--check-only` every script before any game run.
Check round (game min, two lanes): 1 clean v8probe (~1.2) + 10 planted probes (~1 each, most stop at the FAIL) + C8's
replay (~0.5) + C10's two resumes (~1.5 each, in parallel) + **one fresh recorded ghat walk at dial 2** (~6.3: it
measures the times, shows the dial on video, and must end DONE) = **~22 game min, ~13 wall min in two lanes**.
**Cut (say so):** the van dial; creature 2x outside WANDER; a navmesh "path exists"; the `stale_via` ghat-step-9 row
(needs point 9 qualified first: a good later row, since that hang is exactly a creature stuck on the van's nose).

## 12. Risks and open questions (A / B, my pick first)

- **R1 Player physics at 2x:** 8.6 m/s walk / 15 m/s sprint = 0.25 m per tick. Thin colliders, floor snap on crests and
  step-ups may differ (tunnelling, small hops). The self-tuning replay catches it per step, but each catch costs a run.
- **R2 Identity churn:** this build voids the qualified point 14; dial marks change `steps_hash` (meant); limits must stay
  out of it (see 6).
- **R3 Over-firing stuck rule:** a mover that is legitimately slow (Naresh waits "Excuse me!" for a player in a doorway,
  a creature leaning at a window, a heavy two-handed carry) may trip 2 s. Mitigation: the goal radius, the detours and the
  allow names; C-rows on a real walk only at the ghat run.
- **R4 The saving is small on the ghat** (~5 %, section 0). Worth more on walking walks; say it plainly to the user.
- **Q1 Van:** A) 1x this round, revisit with a bench (pick); B) a "brisk driver" (AutoDriver targets up, same physics).
- **Q2 Creature dial:** A) WANDER without a director only (pick); B) every state (changes chases).
- **Q3 Expect `within` deadlines:** A) leave them as written this round (pick); B) measure them like the step limits too.
- **Q4 Old 5 s van / 6 s Naresh rules:** A) keep until the 2 s rule has run a milestone (pick); B) remove now (needs your OK).
- **Q5 Default dial for walks with no field:** A) 1, so old walks don't change (pick); B) 2 everywhere, with self-tuning
  marking the fakes.
