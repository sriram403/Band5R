# v8 amendment: the TEST SPEED per step (replaces spec_merged.md §9, the dial; 2026-12-01 evening)

## THE USER'S DECISIONS (brainstorm 2026-12-01, after GPT's audit; these override T2 / T4 below)
1. **A failure at 2x is first judged: speed, or something else?** Look at the stuck picture and what broke. Clearly
   not speed (a missing item, a wrong text, a broken rule) -> a real bug: fix it, no 1x rerun (else every real bug
   would get hidden behind "run it at normal speed"). Could be speed -> rerun THAT step at 1x.
2. **Not a one-way ticket:** the 1x rerun covers only the failing step; the walk carries on at 2x from the next step.
3. **Fails at 1x too -> a real bug:** fixed (tested at 1x), then the final test runs at 2x again.
4. **Tell the user in ONE plain line** (no technical terms): what the issue is and the plan to solve it.
5. **Restarts from a save point run at 2x too** (2x is proved to work; no reason to drop to 1x). So T2's
   "resumes at 1x" is out: GPT audit items on resuming at speed (#1, #2, #8, #9) stay in the build.
6. **The AI judges "speed or not"** from the stuck picture and what broke (the user: my pick). No automatic replay
   tool: T4 below is OUT, and with it GPT audit items #6, #7, #12 (the automatic replay / pin flow).
   How the AI reruns one step at 1x: set that step's `tspeed` to 1 in `make_ghat.py` (or the walk's generator) and
   resume from the nearest qualified point: a changed step resumes as REPAIR (the existing flow). The steps after it
   stay 2x.
7. **A step proved speed-sensitive stays 1x in later runs**, like the drives (the user: my pick): its `tspeed: 1`
   stays in the generator with a comment saying why.
8. **The one plain line to the user also says WHY normal speed** ("step 9 failed at double speed: the creature
   overshot its stop, which looks like speed; rerunning just that step at normal speed").

Why: the user (2026-12-01, A): shrink every wait and speed every mover by ONE factor, so proportions hold; drives and
handling tuning stay 1x; the user's real-time play-test catches fine-timing bugs. Built and proved on branch `tscale`
(merged into `v8` first): `GameClock` (the game's own clock; the game timers that read the PC clock moved to it, the
resume stamps too), `PlayTest._ts_set(k)` (`Engine.time_scale = k`, physics ticks k times as often so every step stays
1/60 game s), gym `ghat`, five `ts_` checks, `tools/method/tscale_diff.py`. Proof: `notes/CHANGE_LEDGER.md`
2026-12-01 "the test speed" (1x vs 2x: 5 / 5 SAME; 5 / 5 plants DIFFERENT). §9's dial (movers only, clocks 1x) is
dropped: it broke proportions and saved ~5 %.

## T1. The walk field
- `"tspeed"`: top-level (absent = 1, so every old walk is unchanged) and per step (a number, overrides the top level).
- `make_ghat.py` writes top-level 2 and steps 3, 5, 6 (the drives: up the hill, back on up, the hairpin until it boils)
  and every later step that drives = 1. live.py REFUSES a walk where a step that drives (the builder lists the drive
  actions / helpers: AutoDriver, van_to, ...) has tspeed > 1: "drives stay 1x (the user)".
- It is part of the step, so it changes `steps_hash` (meant, as the dial did; R2).

## T2. Applying it (LiveControl)
- At each step's start, right AFTER the gate's release check (no await between), `pt._ts_set(step tspeed)`.
- `pt._ts_set(1)` before every save point, every gate observation and gate hold, at a FAIL, and at walk end: points,
  observations and resumes are always taken at 1x. A resume sets the step's tspeed only after its release check.
- Recording (Movie Maker, `record_walk.sh`) forces 1 for every step (the user's video plays at real speed);
  walk.log says "tspeed 1 (recording)". walk.log's step line shows the step's tspeed.

## T3. Game time in the test code (found while proving)
- `PlayTest.gms()` = physics frames x 1000 / physics_ticks_per_second: wrong once the tick rate changes. Base it on
  `GameClock._ms` (identical at 1x). Check every caller: step_ms (§6), `el_ms` deadlines, the gate's paused-hold
  accounting (GameClock stops while paused; physics frames don't: the hold's log line changes meaning, say so in it).
- `PlayTest.wait()` uses `create_timer(s, true, false, true)` (ignores time_scale): at k it waits k x s game s. Make it
  game time (`ignore_time_scale = false`), keeping the pause guard. Helpers counting physics frames
  (`hold_physics`, `physics_frames`, `_walk_to_raw`'s t += 1/60) already count game time (ticks per game s stay 60).
- §6's limits are game s (3 x measured + 2 s), so a step's limit is the same at any tspeed.

- Every other duration a step's actions use goes on game time too (GPT review of `tscale` #2): pad holds, keyboard
  taps, condition polls (`LiveControl` ~278 / ~296), the resume's +3 s sample (~597). External watchdogs and the
  paused hand-shakes stay on the wall clock. Control: elapsed game time across 1 -> 2 -> 1 with a pause between.

## T3b. Small safety items from the GPT review of `tscale`
- (#1) `--test-speed`, `_ts_set` and the walk's tspeed act only in a test run (PlayTest present); a plain game
  ignores them.
- (#8) New gate observations and points carry `"clock": "game"`; for that clock a finite `stamp_ms` is REQUIRED
  (no silent fall-back to `wall_ms`); `ResumeV1.collect` stores the real wall time separately from the stamp clock.
  The walk's tspeed policy is part of the receipt identity (`tools/live.py` ~98) before any resume runs at k > 1.
- (#10) The camera shake (`PlayerRig` ~419) draws from its own RandomNumberGenerator, not the global one the creature's
  patience / sniff timing uses (`Creature` ~120, ~671), so how many frames are drawn can't change a gameplay draw.

## T4. Self-tuning (TESTING_METHOD v8 item 2, the user)
- A step that FAILS at tspeed > 1: `tools/play_walk.sh`, after autoq, replays that step at 1x from its resume point
  (message `"tspeed_override": {"<step>": 1}`, `no_last_fail`, `stop_after`) exactly as §9's audited replay flow, with
  "dial" read as "tspeed". PASS at 1x -> "speed-made fake": `tools/live/<walk>.tspeed.json` pins that step to 1 (merged
  by live.py and every `make_<walk>.py`; can only lower to 1). FAIL at 1x -> a real bug. No qualified point -> say so,
  no replay. A different failure / refusal / unclosed watch never pins (§9's controls `drop_override`,
  `pin_on_refusal`).

## T5. Checks added to §8 (frozen before any run)
| Row | Plant | Must FAIL planted with | Clean |
|---|---|---|---|
| v8/tspeed_walk | `wait_frames`: `wait()` back on the frame clock | the 2x walk's step game times differ from the 1x walk's (> 3 %) | the fresh 2x ghat walk ends DONE; every non-drive step's game time within 3 % (or 0.5 s) of the recorded 1x walk's |
| v8/tspeed_drive | (offline) a walk with a drive step at 2 | live.py refuses it | n/a |
| v8/tspeed_pin | `tspeed_fake`: a step that fails only at k > 1 (planted) | replay PASS at 1x -> pinned in `<walk>.tspeed.json`, regenerated walk keeps it | n/a |
| v8/tspeed_1x_points | (offline) a point / observation taken while tspeed 2 | refused | n/a |
Check round add: ONE fresh UNRECORDED ghat walk at tspeed 2 (~6.3 game min, ~3-4 wall min) next to the recorded 1x
one. Budget 25 -> 33 game min. v8/tspeed_walk must name, per step, the three walk risks the gym doesn't cover (GPT
review #5): the net pulled by BOTH players (keyboard then pad: exactly one toggle, the work at the hand-over), P2's pad
spring trip with both pours and the restart against the same cooling, and the cap-triggered return with both windows
(each window's hold and release logged; a missed hold restarts the search). Each lane's wall time is logged ALONE
(GPT #9: lanes share the CPU), so the real saving per step is measured, not extrapolated.
