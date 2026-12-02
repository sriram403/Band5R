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
| 00:03-00:07 | ghat producer (fresh, stopped after step 19 began; ~325 game s) | 5.5 | 19.0 |
| 00:11-00:15 | S4-16 staged (63 game s of walk to DONE) + **~3.6 min idle**: its game outlived my stop (ROUGH_NOTES) | 4.6 | 23.6 |
| 00:16 | plant `stage_no_hold` (fails at the stage check) | 0.1 | 23.7 |
| 00:17-00:18 | plant `stage_stale_stamp` take 1 (FAIL fired, the walk didn't end: killed at ~80 s) | 1.4 | 25.1 |
| 00:19 | plant `stage_stale_stamp` take 2 (after the `until` fix; ends 1 s after the FAIL) | 0.1 | 25.2 |
| 00:19-00:20 | S5 staged (steps 6-7) | 0.1 | 25.3 |
| 00:23-00:24 | S1b fresh edited reference (16 game s) + S1b staged (steps 5-7) | 0.4 | **25.7** |

Builder clock: 23:27 -> 00:26 = ~1.0 h (incl. the ~5 min limit pause). Under the 2 h checkpoint, the 36 game min
report line and the 45 cap.

## Summary

| # | Start | Verdict | Same outcome? | Old resume here | Speed (invoked -> first target input) |
|---|---|---|---|---|---|
| S1' | tower step 10 (the real failed step; P2 holds a box, both crouched, keeper on its round) | **YES** | Y (every keeper state at the same game second, same take, same snag) | refused (4 reasons) -> replay from step 1 | staged 19.7 s vs replay 228.5 s |
| S1 | tower step 12 | **UNRESOLVED** | point never existed (walk fails at step 10, reproducibly) | - | - |
| S3 | bench step 3, van rolling 6.51 m/s | **YES** | Y | n/a (made-up walk) | 21.1 s vs fresh 28.3 s (short prefix) |
| S4-16 | ghat step 16, P2 HOLDS the full pot | **YES** | Y (pour 0.05 -> 0.675 both) | point refused (6 reasons) -> fresh in `rs2`; in `main`, the qualified step-14 point | staged 20.2 s vs replay ~219 s |
| S5 | bench step 7, P1's map open | **YES** (refused, staged 1 earlier) | Y | n/a | 20.5 s vs fresh 33.8 s |
| S1b | bench step 5 EDITED, pre-edit point | **YES** | Y vs the fresh edited run | n/a | 19.8 s vs fresh 30.8 s |
| S6 | tower step 11, box WORN | **UNRESOLVED** | point never existed | - | - |
| plants | `stage_no_hold`, `stage_stale_stamp` | **both PROVED** | | | |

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

### S4-16 the ghat, P2 HOLDS the full pot and pours (a start rv1 refuses)
- Producer `ghat_20261203_000339_11524` (fresh, `STAGE_SHOTS=15`, steps 1-18 PASS; stopped after step 19 began, to
  save ~2 game min). Staged run `ghat_20261203_001159_11960`.
- Target start: ghat step 16 "P2 pours the water into the radiator"; **staged at step 16 itself (0 earlier)**;
  refused at: none (`stagesel`: point 15 ELIGIBLE).
- Stage check: **PASS** (P2 holds GhatPot2, re-taken through the game's pick-up); hold 0.48 s, events during the hold:
  none; tells: none (no keeper here; the Problem is not near).
- **Same outcome as the fresh run? Y.** "PASS the water went in" both, 2.82 | 2.82 game s.
- Side effects (R4's agreed set, fresh | staged): pot ownership P2 holds `GhatPot2` from 0.0 s to the step's end |
  the same; the pour event `{"ev":"pour","from":0.05,"to":0.675}` | the same (water out of the pot, coolant gained
  0.625 both); coolant 0.05 -> 0.675 | 0.05 -> 0.675; no takes, sounds, suspicion: **all SAME**. (The staged game, left
  running by my stop mistake, also played steps 17-20 to DONE, second pour 0.675 -> 1.0 as fresh: not certified,
  doubt 2.)
- **What the old failure really cost:** the OLD gate on this point (`--from` step 16, run 00:08) REFUSES it: the
  Problem's hearing serial can't be restored, P2 holds a carryable, rv1 record malformed (Problem child poses / script
  fields), unconsumed hearing events, the global RNG (Creature._sniff_t). The old DEFAULT in `rs2`: "START fresh: no
  failed run on record" (no qualified point under `rs2`'s identity). In `main` it would take the qualified ghat step-14
  point (CLAUDE.md: "~4 of ~6.4 min saved per repair") and replay 14-15 (~53 game s, 248 -> 301 s in this producer)
  before the pour. Not re-measured (R1: no rv1 speed quoted unless measured under a comparable identity). Staging
  here: **RESOLVED** (starts at 16 itself).
- **Speed (retry invoked -> first input of step 16), matched end points:** staged **20.2 s wall** (the stage 852 ms)
  | replay = the producer's launch (00:03:20) -> its point 15 written (00:06:59.3) **~219 s wall**. vs rv1: not
  comparable (not measured).
- Pictures (looked at): producer `ghat_20261203_000339_11524/point_15_views.png` | staged
  `ghat_20261203_001159_11960/stage_15_views.png`: P1 at the bonnet, "[E] Open the radiator cap - 103 C" both; P2
  "Steel Pot (2.5 L Of Water) [X] Drop [RB] Throw", the pot in front, both. **One visible difference:** the fresh shot
  still shows fading steam above the windscreen and a steam puff on the bonnet's right; the staged shot has no steam
  and a round white puff on the bonnet's left. The steam particles are run-time effect state, not saved (doubt 3);
  the hiss had already stopped (step 15 "cool enough"), so it is looks only, no game effect; a player resuming here
  would see the steam vanish. `stage_15_side.png`: both players at the van's nose on the hairpin, nothing floating.
- Game s / process s: 2.82 game s for the step (+ the orphaned remainder, tally); lane a; CPU not sampled.
- **Verdict: YES.** The held-pot start the old resume refuses was staged and poured the same litres.

### S5 an open map (bench step 7): refused, staged one step earlier
- Producer `stage_bench_20261202_234047_17992` (bench v2, fresh, all PASS, pictures at every point); staged run
  `stage_bench_20261203_002002_16348`.
- Target start: bench step 7 "P1 closes the map (M)"; **refused at step 7: "p1 has the map open (map_open true, the
  map on screen true)"**: "on screen" is the map node's own `CanvasItem.visible`, read live at the point, not the
  flag; the producer's `point_6_views.png` shows the ROSE VALLEY road map filling P1's view at that boundary. Refused
  before any input (the gate check printed it before the game started). **Staged at step 6 (1 earlier)**, the
  closed-map start.
- Stage check: PASS; hold 0.48 s, no events; tells: none.
- **Same outcome? Y.** Step 6 "PASS P1's map open, on screen" both (0.97 | 0.97 game s; the map opens 0.02 s in,
  both); step 7 "PASS P1's map closed" both (0.77 | 0.77 game s).
- Side effects: no suspicion, takes, sounds; hands empty: SAME.
- Speed (invoked -> first input of step 7): staged 20.5 s | fresh 33.8 s (a short prefix: little to save).
- Pictures: producer `point_6_views.png` (map open, P2 at the van door) and `point_5_views.png`; staged
  `stage_bench_20261203_002002_16348/stage_5_views.png` (map closed, as point 5).
- **Verdict: YES** (the refusal named the real reason, the fall-back start opened and closed the map normally).

### S1b the edited retry (bench step 5, its ACTION edited, the pre-edit point reused)
- The edit (`tools/live/make_stage_bench.py` -> `stage_bench_edit.json`): step 5's walk target and its expect moved
  4 m along the van (`van_side(-3.0, -1.0)` -> `van_side(-3.0, -5.0)`); nothing else.
- Reference: a FRESH run of the edited walk `stage_bench_20261203_002335_17656` (all PASS). Staged: the edited walk
  retried from the PRE-edit producer's point 4 (`stage_bench_20261202_234047_17992/4`), run
  `stage_bench_20261203_002418_17272`.
- Stage check PASS; `stagesel` notes "test changed since the producer (allowed: test side)".
- **The edited action executed:** P1's position at step 5's end (point 5): staged (1257.501, -63.377) | fresh edited
  (1257.503, -63.374), 3 mm apart | the pre-edit producer (1253.837, -63.680), 3.7 m off.
- **Same outcome as the fresh edited run? Y**: steps 5, 6, 7 PASS both, 1.13 / 0.97 / 0.77 game s both; map
  open / close at the same ticks.
- **Which source edits still invalidate a point** (`stagesel.py`): (1) any GAME-code edit (identity `game` hash):
  every point is out; (2) an edit to the walk's setup or to ANY step BEFORE the point (they made the world it holds);
  (3) a point missing the `stage` block (older producers) or with a non-empty `refuse`. Allowed: the target step and
  everything after it, test code (`testcode` / `test` identity changes are printed as notes).
- Speed (invoked -> first input of step 5): staged 19.8 s | fresh edited 30.8 s. Failure -> edit -> retry was not
  timed (a made-up edit), so no failure-to-input number.
- Pictures: staged `stage_bench_20261203_002418_17272/stage_4_side.png`: the van on Beach Road, P2 by its side door,
  P1 hidden behind the van, and a slope cuts the left corner (the high camera is weak where the ground rises);
  producer `point_4_*` for the same start.
- **Verdict: YES.**

### S6 the WORN box at tower step 11 -- UNRESOLVED
- Point 10 (step 11's start) never existed: the producer failed at step 10 (S1'). Not run. Worn-box staging is built
  but unproven on a real point; P1's bump count on B1's end not measured.

## Plants

| Plant | Check that must FAIL | FAIL with plant? | executed (log line) | PASS clean? | PROVED? |
|---|---|---|---|---|---|
| `stage_no_hold` (S4-16: the pick-up skipped) | the stage check "p2.held" | **Y**: `FAIL stage: STAGE BAD: p2.held: GhatPot2 vs ` (run `ghat_20261203_001630_4544`, ended in 1 s); its picture shows the pot on the road and no hand prompt | `stage: PLANT stage_no_hold executed (P2's GhatPot2 not in hand)` | Y: S4-16 clean, "stage: check PASS" | **PROVED** |
| `stage_stale_stamp` (S1': stamps not re-aged at release) | the tell: a WITNESSED stale director call within 1 s of release + the game's own `[cw] keeper back to its round` | **Y**: `stage: TELL: the keeper's director ran stale 16 game ms after the release` + `[cw] keeper back to its round at K3` -> `FAIL STAGE BAD after release` (take 2, run ended 1 s later; take 1 the same at 17 ms) | `stage: PLANT stage_stale_stamp executed (stamps not re-aged at release)` | Y: S1' clean, first director call 17 ms after release, `stale: false`, phase `leg`, no tell | **PROVED** |

Negative controls (R5): the two refused real points, each paired with an earlier start that worked: S3 (moving van
-> step 2 worked), S5 (open map -> step 6 worked).

**Test-tool bug found by the stale plant (pre-existing, also in `main`), fixed in `rs2`:** a FAIL raised while a
walk's `until` action waits didn't end the wait; take 1 cut the inputs (P1's held crouch with them), and the run went
on for ~80 s until I killed it, P1 standing up at B1 and being taken with the map. `LiveControl.gd` `"until"`: the
loop also ends on `_fail != ""`. Take 2 ended 1 s after the FAIL. Ledger entry written.

## Not tested, one line each
- S1 (tower step 12): its point never existed (the producer failed at step 10, reproducibly); see S1.
- S6 (tower step 11, the WORN box next to the keeper): its point never existed (same reason). Worn-box staging
  (pick up + wear, in order) is built (`StageV2.load_point` step 4) but never ran on a real point.
- S2 as a separate retry (R1 cut). Its start (P2 HOLDS a box at B1) was staged anyway as S1'; "carrying a box past
  obstacles on resume" did happen in S1' (the snag reproduced at the same spot).
- S4-14 re-run, rv1 requalifying, an rv1 speed (R1 cut): only the recorded qualified comparison is quoted.
- The map left on the keeper's pile (R1 cut; the refusal line exists in `collect`, never reached).
- S6's pause-length sweep; the forced-unsafe-load, bypassed-checks and yaw (`stage_mid_turn`) plants (R1 cut).
- Starts with gulls in flight, ladders, swimming, seated driving with the van moving, Naresh in a job, a ride: none
  reached (moving van refused in S3).
- Anything AFTER a staged step (doubt 2): steps that followed a staged start are not certified by this test.

## Spec "say so" items
- **Doubt 9, the ghat's lean-in refusal:** built as "the Problem within 150 m of a player AND a ghat phase AND
  `breath_state` in wait / holding / fogged / gasped" (`StageV2.collect`), from `Ghat.gd`'s breath machine; not
  measured on a mid-encounter point (none in the final set).
- **R2, the hold:** the creature and the active puzzle node are held by `process_mode` (not `dormant`), prior modes
  restored at release; every staged run so far logged "gameplay events during the hold: none". ONE first action after
  release: the step's own first input, logged with its unix time.
- **R2, the stale stamp:** the trap is checked as a WITNESSED director call (`_wrap_director`), not a changed target:
  S1' clean: first call 17 game ms after release, `stale: false`, phase `leg`.
- **R2, held vs worn:** hands are rebuilt through the game's own pick-up / wear functions, never by replaying an
  interaction press; S1' showed the first real press path intact (P2 walked on with the box until the snag, as fresh).
- **R2, signed axes:** held inputs come from the driver's own send log (`pt.input_trace`), signed values kept; GateObs'
  unsigned read is stored beside it as `read` only.
- **R3, the old default** is inspected per scenario (S1': refused point 9 for 4 reasons -> fresh).
- **The side picture** frames both players and the creature from high up; on the tower it is too far out to read the
  players (S1'). Not fixed here (test code only, a picture tweak): note for the next use.
- **A staged start doesn't re-show the puzzle's intro note** (S3 pictures): right for a mid-puzzle start.
