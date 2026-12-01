# v8 build result (Claude builder, 2026-12-01; branch `v8` in `dev`, not merged)

Built `spec_merged.md` 1-8 and `spec_tspeed.md` (with GPT audit `audit_gpt_of_tspeed.md` MUST items minus #6 / #7 / #12,
SHOULD #13 / #14), carrying on from WIP `9bc889b`. Commits: `4ebd04e`, `6c302ef`, `bcfb8fa`, `098e254`, `635fe9b`,
`6f4f8c7` + the final notes commit. Budget used: **~32.0 of 33 game min** (`notes/v8/meter.log`).

## (a) What was built
- `FindingNaresh/scripts/dev/MoverWatch.gd` (new, test only, read-only): goals for P1 / P2 (walk helpers, one action id
  across sidesteps), Naresh (his `_walk_to` aim after the funnel), the van (`drive_until`, along-road progress), creatures
  within 150 m; progress over 2.0 game s; `touching()` names (van part, P1/P2, Naresh, creature, item, slope, node in
  parent @ pos); `line()` 4 rays; Naresh `plan`; `van_detail()` (no teleport); `latch()`; `movers.jsonl`.
- `LiveControl.gd`: watcher every 6 physics ticks; FAIL kind `stuck` (`_fail_stuck`), allow `p1_still` / `p2_still` /
  `naresh_still` / `van_still` / `creature_still` (that mover only, logged); helper-owned players: `stuck` when the
  walk command fails with no progress; the side picture rendered in the FAIL tick; `end.json` gets `picture` (look
  first), `pictures`, `mover`, `blocker`, `mover_tail`, `stuck`, `step_ms`, `step_rec`, `plants`, `limits`; `LOOK
  FIRST` line; measured `limits` checked on game ms, else `max` on `el_ms`; per-step `tspeed` (1 or 2) set right after
  each boundary point, 1 at points, failures, probe stops, the walk's end and in recordings; drives / drive helpers /
  seated throttle refused above 1x; `creature_call` (only with the walk's `"creature_call": true`); `events.jsonl`
  (net toggles + each player's pulling work, pours, 104 C, engine, windows, held breaths, phase, restarts, cap);
  `until` / limits / +3 s sample on game time (sample = exactly 180 ticks).
- `PlayTest.gd`: `gms()` on `GameClock._ms`; `wait()` = `game_wait()` (game time; paused parts on the PC clock);
  `goal_set` / `van_goal`; `shot_side()`; `creature_call()` / `call_ok()` / `creature_wander_to()`; `v8_plant()`;
  probe helpers `v8_pick`, `v8_van_on_road`, `v8_drive`, `v8_rest_others`, `v8_behind_p1`; drive / walk helpers stop
  at a walk FAIL; scenario `t_v8_wait`; `_ts_set` 1x in a release build.
- Game code: `PlayerRig.gd` camera shake on its own static RNG; `Plant.gd` plants only in the debug build, 7 new plants
  listed in its header; `GateObs.gd` / `ResumeV1.gd` records carry `clock: game`, `stamp_ms`, real wall ms, speed.
- Tools: `tools/live.py` (tspeed resolved into every step + refusals, `limits` in the message, `times.json` write,
  identity `tspeed` + `clock`), `tools/method/steptimes.py` (new), `walkgate.py` (`stuck` qualifiable, `clock_rules`
  for points / boundary observations, `; limit:` normalised in layer 3), `tree_id.py` (times files excluded),
  `make_ghat.py` (2x, steps 3 / 5 / 6 / 19 at 1x), `tools/live/make_v8probe.py` (+ `v8probe_scope.json`),
  `tools/method/v8_manifest.json`, `prove_v8.py`, `v8_offline.py`, `tspeed_walk.py`, `play_walk.sh` (`PLANT=`).

## (b) Manifest rows (clean probe `v8probe_20261201_113450_3368`: DONE, 7 / 7 steps)
Pictures under `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\appdata\playtest[_b]\FindingNaresh\live\points\<run>\`.
| Row | Result | Run (lane) / picture |
|---|---|---|
| v8/p1 | PROVED (P1 on `rock_planted`, after 3 sidesteps) | `v8probe_20261201_113724_17692` (a) / `stuck_1_P1.png` |
| v8/p1_scope | PROVED (allow `p2_still` didn't exempt P1) | `v8probe_scope_20261201_113012_15080` (a) / `stuck_1_P1.png` |
| v8/p2 | PROVED | `v8probe_20261201_113018_11184` (b) / `stuck_2_P2.png` |
| v8/naresh | INCOMPLETE: stuck on `wall_planted` + picture right; his plan reads `full`, not part-way / none (the pen goes up after he plans; his planner replans only after its own, later stuck rule) | `v8probe_20261201_113358_2392` (a) / `stuck_5_Naresh.png` |
| v8/creature | PROVED (on `crate_planted`, 2.0 s since last progress) | `v8probe_20261201_113405_16716` (b) / `stuck_5_creature_VillageCreature1.png` |
| v8/van | PROVED (on `log_planted`, wheels on Terrain) | `v8probe_20261201_113455_13764` (b) / `stuck_6_van.png` |
| v8/call | PROVED (`call_ok` FAILs when P2's view is ignored) | `v8probe_20261201_113556_4996` (b) / `FindingNaresh/_shots_b/test_walk_fail.png` |
| v8/call_flag, v8/limit, v8/tspeed_drive, v8/tspeed_1x_points | PROVED offline: `v8_offline.py` 51 / 51 (each with must-refuse and must-pass cases; #9 field-drop / NaN controls) | - |
| v8/tspeed_walk | PROVED: plant `wait_frames` -> a 1.0 s wait at 2x lasts 2000 game ms (FAIL; clean 1000); clean = (c) below; its 3 risk controls each fail by name | GYM=ghat `t_v8_wait`, lane b |
| v8/tspeed_pin | dropped (T4 out, the user's decision 6) | - |
**11 / 12 PROVED, 1 INCOMPLETE** (pin row not counted). Caveat: the probe rows were last proved before commits
`635fe9b` / `6f4f8c7` (at-goal restart, detours count, 180-tick sample); those touch the creature rule; not re-proved (budget).

## (c) The ghat walks
- **1x recorded: DONE** (`ghat_20261201_115513_19084`, 374 game s, 20 / 20). Video:
  `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\appdata\videos\ghat.mp4` (382 s, one part, no joins). I watched a
  frame grid: drive + pace notes, the note, fog + boil, net, window visits, cap, spring trips, pours, pass, marks.
- **2x unrecorded: DONE** (`ghat_20261201_114622_15212`, 373 game s); wrote `tools/live/ghat.times.json` (20 steps).
- Game s per step, 1x / 2x (drives 3, 5, 6, 19 at 1x in both): 1 2.75/2.77 · 2 2.48/2.48 · 3 56.23/56.48 ·
  4 10.85/10.83 · 5 4.67/4.67 · 6 33.08/33.12 · 7 7.83/7.83 · 8 2.13/2.13 · 9 71.20/69.40 · 10 8.90/8.90 ·
  11 8.37/8.37 · 12 44.40/44.50 · 13 5.73/5.73 · 14 18.93/19.02 · 15 34.20/34.20 · 16 2.82/2.82 · 17 18.32/18.42 ·
  18 2.82/2.82 · 19 28.47/28.68 · 20 10.12/10.12. All within max(0.5 s, 3 %); step 9 (the random search) -1.8 s.
- Wall in steps, each alone: 1x 538 s (Movie Maker, 68 % speed: no saving inferred from it), 2x 249 s.
- Walk risks present in both runs: one net toggle per net step with work from both players (e.g. 2.07 / 1.80), both
  pours, 104 C before the restart, both windows held and released in both searches, no restart.
- Earlier attempts (meter.log) failed on the rule, not the speed: a village creature ~1 km off stuck on fish crates;
  Problem failed the tick its director gave the next stop; Problem's slow leave round a slope. Same failures at 1x.

## (d) Point-14 resumes
Resume 1 (`ghat_20261201_115116_18492`, from producer point `ghat_20261201_114622_15212/13`): layers 1+2 SAME, final
check SAME, **layer 3 DIFFERENT** (179 / 180 inputs, P2 0.056 m apart): the +3 s window was one tick longer in the
resume (the game clock ticks at the end of a physics frame). Fixed (the sample counts 180 ticks), which changes the
test code, so this producer's points no longer qualify. **Re-qualification NOT done: INCOMPLETE** (needs a new 2x
producer walk + 2 resumes, ~10 game min, over the budget).

## (e) Spec changes I had to make
1. Stuck also needs 2.0 s without progress, where progress = closer to the goal than ever (5 cm) or a real step toward
   it (5 cm in 0.1 s): backing off a wall made the signed sum fail at 1.7 s while the FAIL line says 2.0.
2. Creatures judged only within 150 m of a player: the ghat walk failed on a creature ~1 km away.
3. The stuck picture is taken in the FAIL tick and the drive / walk helpers stop at a FAIL (the RULING's "first thing in
   `_end_walk`" came 6.7-25 s late, the mover 15.5 m away).
4. A mover at its goal restarts its 2 s (Problem posed at a stop, then got its next stop).
5. With the straight line to the goal blocked, the distance moved counts (detours).
6. The +3 s sample counts 180 physics ticks (the clock's phase changed with `gms()` on GameClock).
7. The window must be full (2 s) before judging (WIP's choice; "goal older than 0.5 s" alone fired early).
8. Probe: every other creature rested (declared); the Naresh pen goes up after he is sent; planted rows ran with
   `v8probe.times.json` moved aside, because a measured limit (3 x 3.35 + 2 = 12 s) fires before P1's 4 tries (~15 s).
9. The clock format is bound by the run identity's `clock` (no `SCHEMA` bump, so old fixtures and controls still load).
10. Speed / limit on their own walk.log line; layer 3 ignores the `; limit:` text.
11. `events.jsonl` added (the evidence T5's three risks need).

## (f) Not tested
- `tools/method/tscale_run.sh` (the test speed's own proof): not rerun (~6 game min, over budget). My changes it
  touches: `gms()`, `wait()`, `_ts_set`.
- Point-14 re-qualification; the 180-tick sample fix live; the at-goal / detour rule changes against the planted rows.
- A release build (#14); `rv1_controls.py`, `autoq_controls.py`, `t3_controls.py` (not run).
- The `cool104` recorder fix (once per boil) is compiled, not run.

## (g) Meter
~1920 game s = **32.0 game min** of 33 (24 game runs; `notes/v8/meter.log`).
Found in the world (not fixed, game code): a fishing-village creature stuck on the net shed's fish crates for 18.7 s
(picture: `appdata/playtest_b/FindingNaresh/live/points/ghat_20261201_113838_19348/stuck_2_creature_VillageCreature2.png`).

## Fix round (2026-12-01, `notes/v8/fix_task.md`; budget 18 game min, used ~17.4)
Run folders below sit under `appdata/playtest[_b]/FindingNaresh/live/points/`.
1. **#3 stuck rule: FIXED.** Progress is now a net 0.3 m step from the place of the last progress (on a blocked line
   its length, if the mover's own step isn't pointing away from the goal and doesn't return to the last 3 places);
   leaving a goal restarts the 2 s only after 0.3 s there and 0.3 m moved since the last restart. Controls
   (`t_v8_stuckrule`, 10 / 10): a shifting target, pacing at a wall, 5 cm nudges and backing off FAIL; a halt FAILs
   2.0 s after its last progress; a walk, the slow slope detour, arrive-then-next, a goal jump and a goal driving off
   never do. v8/creature re-proved: `v8probe_20261201_123750_8476` (stuck on `crate_planted`, 2.0 s) vs clean
   `v8probe_20261201_123843_16592` DONE. Two real-walk false stucks found and fixed on the way (a patrol's next point;
   Problem following the van); the 2x ghat walk then passed steps 1-9 (`ghat` probe run, batch 4).
2. **#4 far creatures: FIXED.** Every creature is watched; one stuck > 150 m from the players is written as
   `ELSEWHERE in the world` (name, blocker, picture, end.json `elsewhere`) and the walk goes on. Shown with the old
   village leg (plant `shed_patrol`): `v8elsewhere_20261201_123951_5928` (lane b): "VillageCreature2 stuck on:
   FishCrates in NetShed", picture `elsewhere_1_creature_VillageCreature2.png` (it at the crate stairs), walk DONE.
   Note: two 1x tries slid round the crates; the stall showed at 2x (as in both earlier ghat walks).
3. **#7 autoq: FIXED** (offline). Both reads go through `autoq.load_walk` (speeds resolved as live.py saves them).
   `v8_offline.py`: the raw file differs from the saved walk (the bug), the resolved one equals it, a step-2 speed
   edit refuses a point-14 resume.
4. **#9 deadlines: FIXED.** The step's timer and limit start before its needs wait (counted in `step_ms`); expect
   and watch deadlines on game ms (unmeasured `max` on max(wall, game) kept as the watchdog). `v8deadline` walk with a
   3 s whole-game stall (test-only `stall`): clean DONE; plant `wall_deadline` (the old deadline) FAILS the watch.
5. **#11 driving inputs: FIXED** (offline). One rule file `scripts/dev/drive_rule.json` read by `steptimes.drives`
   and `LiveControl._drives`: W / S / A / D / SPACE taps, holds and presses and pad LT / RT / LX, any seat, refused
   at 2x; an on-foot step (walk, E, pad X / B) passes; 8 / 8 cases. The game-side refusal wasn't run live.
6. **Village patrol: FIXED.** VillageCreature2 now goes (14, 26) -> (4, 18) -> (6, 4), round the shed's land side.
   New check `t_patrol_legs` (world): clean PASS (11 legs, 0 blocked); plant `shed_patrol` FAILS ("VillageCreature2
   leg 2 -> 3: FishCrates in NetShed"). Ledger entry written.
- **Point 14: NOT re-qualified.** It needs a fresh DONE 2x walk + two SAME resumes (~10 game min); with the
  required test-speed re-run it would pass 18. The batch-4 2x ghat run (steps 1-9) is a probe, not a producer.
- **tscale re-run:** `tools/method/tscale_run.sh` clean: **5 / 5 SAME** (1x vs 2x, 180.5 game s per lane).
- **Meter:** ~17.4 of 18 game min (`notes/v8/meter.log`).

### Fix check (GPT `audit_gpt_of_fix.md`, 3 gaps; budget 6 game min, used ~5.6)
1. **#3 wide pacing: FIXED.** On a blocked line a step counts as progress only if the NET displacement over the 2 s
   window is 0.3 m too. New control beside the 0.2 m one: 0-2 m sideways and back at 0.2 m / 100 ms, goal across a
   wall: FAILS at 3.8 s (2.0 s after its last progress). The slow detour, a goal jump and a goal driving away still
   never stick; a halt still fails at 2.0 s (`t_v8_stuckrule`, all PASS, lane b).
2. **#4 creatures only: FIXED.** `MoverWatch.elsewhere_ok`: only a far CREATURE is reported elsewhere (scenario check
   PASS). Live: `v8farnaresh_20261201_125508_19696` (plant `naresh_wall`, both players moved > 160 m off): FAIL kind
   stuck, "Naresh stuck on: wall_planted", picture `stuck_1_Naresh.png`; clean run DONE. The remote-creature walk now
   ends with the expect "the elsewhere report came" (`v8_elsewhere_n > 0`): unplanted it FAILS (report missing);
   plant `far_box` (the far creature boxed in: a certain stuck) PASSES, ELSEWHERE "VillageCreature2 stuck on:
   crate_far, 1224 m" (`v8elsewhere`, lane b). The old patrol (`shed_patrol`) stalled in 1 of 2 tries at 2x, so it
   isn't the positive control.
3. **#11 pad B: FIXED.** The shared `drive_rule.json` has seat-dependent pad buttons (`seated_pad_btns`: B, the
   handbrake when seated). The game's classifier (`LiveControl._drives`, P2's seat) and `steptimes.drives(seated=)`
   read it. In game (`t_v8_padb`): a seated B tap is a drive input (refused at 2x), the same tap on foot is not; offline
   the same both ways (66 / 66). The preflight can't see seats, so it leaves B to the game's check (said in the file).
- **Not done:** #7's end-to-end qualification control (optional; skipped for budget).
- **Found:** a measured step limit (3 x + 2 s) can fail an F1-menu jump step: one planted run's menu navigation took
  > 10.2 game s against a measured 2.7 (119 menu taps dropped after the FAIL). The rerun used no times file.
