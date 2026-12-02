# Idea test 2: resume "load still, then trigger": RESULT

Builder: a fresh Claude Opus 5.5 (high), task `notes/idea_tests/build_rs2.md`, spec `resume_spec.md` (+ REVIEW
AMENDMENTS R1-R6, which override). Branch `rs2` (from `g16` at `ab22ea7`), lane a, 1x, every run watched.

- **Start (PC clock): 2026-12-02 23:27** (the main thread's "builder started" commit `aa1b211`). Turn 1 stopped at
  the personal account's 5-hour limit (~23:52, mid tower producer); turn 2 (work account) from **23:57**.
- Mechanism commit: `fcd5c3c` (StageV2.gd, LiveControl wiring, `stagesel.py`, `stage_bench.py`, bench walk).

## Running tally (PC clock read each time; game min = sum of runs' game time at 1x)

| When | Run | Game min | Total |
|---|---|---|---|
| to 23:52 | bench producer v1 + S3 staged + bench producer v2 (pictures) + tower producer (to step 10's FAIL) | 9.8 | 9.8 |
| 23:58-00:03 | S1' staged tower step 10 (the producer's failed step; 221 game s) | 3.7 | 13.5 |
| 00:03- | ghat producer (fresh, to step 16's end) | (running) | |

## How it works (what was built)

- `StageV2.gd` (test code, preloaded by `LiveControl.gd`): at every point (fresh and staged alike) `collect` adds a
  `stage` block: the active puzzle's declared vars + its creature (leg, target, phase, facing), continuous inputs held
  (from the driver's own send log, not an `Input` poll: see ROUGH_NOTES), each player's hands / box / crouch / map,
  movers' speeds, declared GameClock stamps as AGES, the tower tracker's test state, and the REFUSAL reasons judged
  while the live objects exist (R2).
- Load (R2 order): the game save -> spawn the creature FIRST, then the declared puzzle / keeper fields -> hands
  (pick-up / wear through the game's own functions, never an interaction press) -> the van (engine, brake set
  directly) -> continuous inputs held again -> stamps re-aged -> a still HOLD of 30 physics ticks (0.48 game s) with
  the creature and the active puzzle's node held (prior process mode restored after) -> the stage check (tolerant)
  -> three pictures -> release; the step's own actions are the trigger.
- Selection (R3): `tools/method/stagesel.py`, nearest compatible point first, each closer point's refusal printed;
  one opt-in path (`STAGE=1` on the normal `--from` retry). rv1 / autoq untouched.
- Step observer (R4): `step_begin` starts in BOTH arms before the first action -> `<i>.stepobs.json` (suspicion,
  keeper states, takes, sounds, creaks, gulls, box events, hands over time, map, van, coolant, witnessed director
  calls). Compare: `tools/method/stage_bench.py <fresh run> <staged run>`.

## Scenarios

### S1' tower step 10 (the producer's real failed step, retried staged) -- replaces S1 (step 12), see S1
- **Why this one:** the tower producer `tower_20261202_234143_10920` (fresh, `STAGE_SHOTS=10,11`) FAILED at step 10,
  not step 12: P2's box snagged on the ground rounding the hut wall (B1) at 84 s into the step, the box left P2's hands,
  P2 walked on unboxed into the keeper's road-side leg: seen (0.32) at 147.4 s, taken at 149.3 s, then the step's 220 s
  limit. So points 10 / 11 (S6, S1) never existed. The real use case is exactly this: the walk failed at step N, retry
  step N. Staging step 10 is the same start S2 described (P2 HOLDS a box, both crouched at B1, keeper on its round).
- Target start: tower step 10; **staged at step 10 itself (0 earlier)**; refused at: none (`stagesel`: point 9
  ELIGIBLE). Run `tower_20261202_235910_16196`.
- Stage check: **PASS**; hold 30 ticks (0.48 game s), gameplay events during the hold: none; tower tracker carried from
  the point (bad [], sus 0) and ON before the first action (R4); tells after release: none (`[cw] keeper back to its
  round` not printed; `dir_stale` 1 in BOTH arms, the same one stale director call the fresh run had).
- **Same outcome as the fresh run? Y.** Expect: fresh FAIL "took longer than its limit" | staged the same FAIL (same
  kind: the step limit, no stuck, no `do` failure). The only differing log line is the walk total ("FAILED tower in
  430 s" vs "221 s", run length, not the step).
- Side effects (fresh | staged): box snag `[carry] snagged 2.4 m from the hold point` at (1358.58, 27.54, -93.99)
  touching Terrain | at (1358.26, 27.46, -93.19) touching Terrain + HutWall: SAME episode (one snag, same place within
  0.9 m; the staged one also brushed the hut wall); P2's box left hands at 84.22 s | 83.78 s; keeper states WANDER ->
  CURIOUS 147.38 -> SEARCH 148.67 -> TAKE 149.25 -> WANDER 150.93 | **identical times**; seen first 147.38 | 147.38;
  max suspicion 1.0 | 1.0; takes [P2] | [P2]; P2 taken at (1365.837, -105.516) | (1365.825, -105.500): 2 cm apart;
  creaks 0 | 0; gull flushes 0 | 0; box events none | none; sounds none | none; in_box never | never; map never |
  never: **all SAME**. Director calls 12770 | 12774.
- Second staged run: not needed (no DIFFERENT).
- **What the old failure really cost:** the OLD default (`tools/live.py --gate-check`, run 00:03) refuses point 9 with
  4 reasons: `inputs held ["key:4194326","pad:1"]` (CTRL + pad B), `p1 crouching`, `p2 crouching`, `p2 holds a
  carryable` -> START fresh: a replay from step 1. Staging: **RESOLVED** for this start.
- **Speed (retry invoked -> first input of step 10), matched end points:** staged **19.7 s wall** (point search +
  game boot + load + hold + check + pictures; the stage itself 887 wall ms) | replay = the fresh producer's own launch
  -> step 10's first action **228.5 s wall** (~210 game s of steps 1-9). ~11.6x.
- Pictures (looked at): staged `points/tower_20261202_235910_16196/stage_9_views.png`: P1 crouched facing the hut
  wall's planks close up; P2 crouched, the box filling the right of the view, prompt "Cardboard box [X] Get under it
  [RB] Throw" (held, as saved). `stage_9_side.png`: the high view is too far out to read the players (the tower, the
  keeper beyond it, the box stack visible; nothing floating) -- a weak picture, see "say so". Fresh pair: **none**
  (the producer's shots were set for points 10, 11 for S1 / S6 and the walk never got there); the stage check compared
  the point's positions instead. Fail pictures `_shots/test_walk_fail.png` fresh vs staged: the same (P1 at the hut
  wall, P2 respawned back on Beach Road after the take).
- Game s / process s: ~221 game s + ~20 s boot; lane a; CPU not sampled (one game on the PC).
- **Verdict: YES** (staged retry of the real failed step reproduced the fresh failure chain event for event, 11x
  sooner). Caveat (doubt 2): one start, one puzzle state; P2 holding a box is covered, worn is not (S6).

### S1 tower step 12 (the costly case) -- UNRESOLVED: the point never existed
- The producer failed at step 10 (above) and the staged retry showed the step-10 failure is not keeper noise: the same
  box snag at the same spot, the same sighting at the same game second. A second fresh producer would almost surely
  fail at step 10 again (~7.5 game min for nothing), and fixing step 10 is "fixing the tower walk" (task 2: never; spec
  doubt 6 / R6: report the case UNRESOLVED). So: no point at step 12, no S1. Its question (a staged start at a
  two-crouch, keeper-on-round point reproduces the fresh failure chain) is answered for step 10 by S1' instead.
- Game bug? Not shown: the snag is the game's designed drop (a held box more than 2.4 m from the hold point is let
  go); the walk's route round B1's end with the box held out in front is what meets it (job 4 saw the box catch walls
  too). For the tower-walk repair job: step 10's leg `tw_round_end('B1', 'B3')` with a held box.

### S3 a moving van (bench step 3): refused, staged one step earlier
- Producer `stage_bench_20261202_233737_16372` (bench v1, fresh, all PASS); staged run `stage_bench_20261202_233850_13588`.
  Bench steps: 1 F1 + declared van up the road (engine on, both in) / 2 throttle down Beach Road then off the
  throttle, still rolling / 3 brake to a stop, handbrake on / 4 engine off, both out / 5 P1 walks beside the van /
  6 P1 opens the map / 7 P1 closes the map (v2 only).
- Target start: bench step 3; **refused at step 3: "van moving 6.51 m/s (> 0.3): start earlier"** (point 2, judged
  live at the point); **staged at step 2 (1 earlier)**, step 2's real inputs replayed (throttle, then off), then step 3.
- Stage check: PASS (incl. `van.parking_brake` as saved: the tower arrival setup releases it on purpose; the staged
  views show the "Pull handbrake" prompt = off, as fresh); hold 0.48 s, events during the hold: none; tells: none.
- **Same outcome as the fresh run? Y.** Step 2: "PASS rolling faster than 5 m/s, off the throttle" both, 1.30 | 1.30
  game s; step 3: "PASS stopped, handbrake on" both, 1.77 | 1.77 game s; steps 4-6 PASS both.
- Side effects: engine on throughout both; suspicion 0 | 0; no takes, creaks, gulls, box events, sounds; hands empty;
  map closed; coolant 1.0 | 1.0: all SAME.
- What the old failure really cost: n/a as a cost (a made-up walk); the old resume would refuse an engine-on point
  outright (CLAUDE.md: engine-on points stay refused). Staging: the refusal named the speed and fell back one step.
- Speed (invoked -> first input of step 3): staged 21.1 s | fresh 28.3 s (both include boot; the prefix is short, so
  little to save -- expected).
- Pictures: staged `stage_bench_20261202_233850_13588/stage_1_views.png`: both seated (DRIVER / NAVIGATOR), engine on,
  0 km/h, the tower ahead, handbrake off; vs the v2 producer's `stage_bench_20261202_234047_17992/point_1_views.png`
  (the v1 producer took no pictures): the same, except the fresh one shows the puzzle's intro note card (a staged start
  doesn't re-show it: right for a mid-puzzle start; say so).
- **Verdict: YES.** Not shown: a refusal for a moving van in a real walk (no real walk stops a mover mid-motion).
- Tool bug found on the way (test side): that run's `live.py` crashed after DONE in the rv1 gate's final judge
  (`-1.obs.json`), because the gate was armed for a staged start; fixed in `fcd5c3c` (the gate is armed only for a
  non-staged resume).

## Plants

| Plant | Check that must FAIL | FAIL with plant? | executed (log line) | PASS clean? | PROVED? |
|---|---|---|---|---|---|

## Not tested, one line each

## Spec "say so" items
