# Adoption parts S, C0, B: RESULT

Builder: Claude Opus 5.5, work account (a fresh builder child of the referee thread), start 12:08 IST, end 13:25 IST
(1.3 h of the 4 h budget). Branch `adopt` (from `g16` 0eee66b), commits: 34ca2e9, 333f6a2 (merges nav1, rs2), 820565b
(main's until fix), 7534c90 (S), 56e21d4 + d4b4ef8 (C0), 0d7f504 (B3), 6133318 (B4), 00a4f2e (lane-a stop fix),
d2b58a9 (B5), plus the notes commit with this page.

**STOPPED AT THE B CAP.** B used 23.7 game-process min of its 28 (85 %; 20.5 min if two games running at once count
once). The rule is "at 80 % stop and write the report", so B1, B2 and the review gaps (R9) were NOT started. S and C0
stayed inside their caps.

## Checkpoints
- **After S (12:16):** S done: nav1 + rs2 merged (2 conflicts, notes only, both sides kept), main's until fix in,
  compile clean, `v8fix/until_fail` PROVED, cw_place baseline 0 failures, selector check PASS (positive and negative,
  offline and through the real caller).
- **After C0 (12:32):** n answer: **2 / 2** fresh runs on the compared setups failed at step 10 on its time limit after
  the box snag, but **not at one spot and not on one piece**: the spots are 3.25 m apart and the blockers differ (take
  1: the ground only; take 2: the partner P1 and a loose shell, TowerShell7). Snag picture
  `points/tower_20261203_122346_13116/snag_9_1_a.png`: crouched P2 holds the box out, jammed against P1 behind B1's
  fallen wall, a shell at its corner. So C0's surface is "mixed / unknown" (the partner), not a fixed piece or a bump.
- **After B3 + B4 (13:09):** B3 (an outside stop ends the game, its wrapper and its lock; one `WALK END:` last line)
  and B4 (a failed walk's picture and game log kept in its run folder) both PROVED, each its own tool-only commit for
  main: 0d7f504, 6133318.

## Running tally (game-process minutes from `appdata/cpu/session.tsv`, the CPU sampler beside every run)
| when | run | lane | game min | CPU mean / max while a game ran | total game min |
|---|---|---|---|---|---|
| 12:10-12:12 | S: v8untilfail planted + clean (PROVED) | a | 1.0 | 35 / 79 % | 1.0 |
| 12:12-12:16 | S: cw_place baseline (scenario, 0 failures) | a | 0.7 | ~37 / 79 % | 1.7 |
| 12:16-12:23 | C0: snag smoke walk, 4 rounds (`snagsmoke_*`) | a | 3.6 | 39 / 74 % | 5.3 |
| 12:23-12:31 | C0: tower fresh `tower_20261203_122346_13116` (FAILED step 10, snag) | a | 7.3 | 33 / 76 % | 12.6 |
| 12:32-12:40 | B3: stop bench runs (v8untilfail, boot-time stops) | a | ~1.9 | ~45 / 90 % | 14.5 |
| 12:40-13:00 | B3: stop_lane_check cases 1-5 + plants (case 1 runs TWO games) | a + b | 15.1 | 48 / 93 % | 29.6 |
| 13:04-13:09 | B4: evidence_check play x2, plants x3, record x2 + plant | a | 3.0 | 41 / 76 % | 32.6 |
| 13:13-13:14 | B5: stage_elig_check live (one game, 4 sends) | a | 0.6 | 45 / 64 % | 33.2 |
| 13:15-13:17 | lane-a fix: stop_lane_check 6 clean + plant | a | 1.0 | 42 / 59 % | 34.2 |
| 13:17-13:19 | B5: plant stage_refuse_old (played step 10 until stopped) | a | 1.4 | 38 / 60 % | 35.6 |
Per part: **S 1.7** (cap 5), **C0 10.9** (cap 15), **B 23.7** (cap 28; 20.5 counting wall time with a game). Sampler
interval ~2.5 s. No speed claim is made anywhere on this page, so no speed needs the CPU line.

## Per item
| Item | Works? | Check(s) | Plant FAILS? (run, line) | Clean PASS? (run, line) | PROVED? |
|---|---|---|---|---|---|
| S merges + compile | Y | headless compile; `v8fix/until_fail` | until_ignores_fail: `v8untilfail_20261203_121044_17568` runs on | `v8untilfail_20261203_121134_9180` ends 16 ms after the FAIL | Y |
| S placement baseline | Y | cw_place scenario | (baseline only) | 0 failures | n/a |
| S stage selector | Y | `tools/method/stagesel_check.py` | negative: game hash changed -> FRESH on all 9 points ("game code") | positive PICK `/9` on the producer identity; real caller (`live.py --gate-check`, STAGE=1) as expected | Y |
| C0 snag hook | Y (verdict flaw below) | `snagsmoke` walk | (a hook, no plant: the smoke's held box moved 3 m must record a SNAG) | `snagsmoke_20261203_122214_4940`: SNAG with 2 pictures + json | n/a |
| C0 n answer | Y | tower fresh + idea test 2's take | | 2 / 2 failed at step 10 after the snag; different spot and blockers | answered |
| B3 stop + end line | Y | `stop_lane_check.sh 1-5` | STOP_LANE_OLD=1: case 1 FAIL 12:47:59, case 5 FAIL 12:56:33; END_LINE_OFF=1: case 2 FAIL 12:41:09 | case 1 12:45:46 + 13:00 (kill path), case 2 12:41:07, case 3 12:57:16, case 4 12:58:04, case 5 12:55:03 | Y |
| B3 follow-up: `stop_lane.sh a` | Y | `stop_lane_check.sh 6` | LANE_A_RAW=1 FAIL 13:17:29 (wrapper + lock survived) | 13:16:37 | Y (plant run captured early, see below) |
| B4 evidence kept | Y | `evidence_check.py play / record` | EVIDENCE_OFF=1 FAIL 13:05:53; =pic FAIL 13:06:22; =log FAIL 13:06:48; record =log FAIL 13:07:54 | play 13:05:16 (`v8untilfail_20261203_130442_15888`, `..._130509_11124`: run 1's files byte-identical after run 2); record 13:08:36 | Y |
| B5 eligibility | Y | `stage_elig_check.py offline / live` | SEL_OLD=1 offline FAIL 13:13:50; PLANT=stage_refuse_old live FAIL 13:18:58 | offline 13:13:50; live 13:14:23 (3 direct sends + selector-off send all refused before setup, 0 steps begun) | Y |
| B5 CPU and framing | Y (simplified: the existing sampler beside each run, this tally); framing CUT | this page's tally | report-only, no plant | n/a | n/a |
| B1 worn box | NOT STARTED (cap) | | | | |
| B2 total / events | NOT STARTED (cap) | | | | |
| B review gaps (R9) | NOT STARTED (cap) | | | | |

## Movement rows
| Leg | result | contacts | loose contacts | last_bit m | same route? | picture |
|---|---|---|---|---|---|---|
| tower step 10, P2 to the chimney (C0 fresh) | STUCK -> FAILED on the step limit after the box snag (~84 s into the step) | engine contacts at the snag: Player1, TowerShell7 (wall-angled, against the hold -0.68), Terrain (support) | TowerShell7 | n/a | n/a (no routed bot here) | `snag_9_1_a.png`, `snag_9_1_b.png`, `fail_9.png` |

## Stealth
| Leg | stealth |
|---|---|
| tower step 10 (C0) | UNRESOLVED: the step failed on its time limit, not on being seen; the keeper was not reached |

## Speed
Not comparable: no matched end points were run in this job; no speed claim.

## Pictures (every one named AND looked at)
| File | what it shows | judged |
|---|---|---|
| `points/tower_20261203_122346_13116/snag_9_1_a.png` | crouched P2 holding the box out; it is jammed against P1 behind B1's fallen hut wall; a loose shell at the box's corner | the snag is against the partner, not a static piece |
| `.../snag_9_1_b.png` | the same moment from behind: P2 (blue) crouched on the left, P1 (yellow) right behind the box, the box pressed against P1 beside B1's fallen wall (the one with the window), two small shells on the ground at their feet | the box is held against the PARTNER; the json adds rot z 176 deg and the hold point 0.9 m below the box (numbers, not visible here) |
| `.../fail_9.png` | the two views at the failure: P1's view is the fallen wall up close; P2's view looks back along the road, nothing of the chimney or the box in sight | the step ran out of time with P2 nowhere near the chimney |
| `.../point_9_side.png`, `point_9_views.png` | the step-10 start: both players by the hut, box in P2's hands | a clean start |
| `points/snagsmoke_20261203_122214_4940/snag_*_a.png` | picture a sits INSIDE the van (the side camera started inside a hull) | shot_side can't see a hull it starts in: noted, not fixed |
| `points/v8untilfail_20261203_130442_15888/fail_1.png` | the van on the road from behind, P1's HUD; the planned failure moment | B4's kept picture decodes and is the run's own |

## Not tested, one line each
- B1 (worn-box staged start), B2 (compare tool: events per step, false-total and phantom-event fixtures, ghat
  fresh / staged / skip-restore), R9 (quiet hold, keeper path after release, old default's receipt, dispatch vs
  first input, UI overlay): not started, the B cap. Estimate for the next builder: B1 ~0.5 h / 3-5 game min, B2 ~1 h /
  ~20 game min (three ghat walks at ~6.4 min each) or ~0.5 h / 0 offline-only, R9 0.3-0.6 h / 2-5 game min.
- `stop_lane_check.sh 6` with the plant was not re-run after the stale-walk.log fix (its FAIL reasons, the wrapper
  and the lock surviving, still hold).
- B3 / B4 / the lane-a fix are proved on adopt only; "prove on main before publishing" stays with the referee.
- The SnagWatch verdict fix (exclude floor-angle faces; query every touching body with the full mask) is written down,
  not made.

## Changes from the spec, and why
- S: the selector check uses the producer's own identity (rs2's producer no longer matches adopt's game after nav1);
  a second positive on this job's own C0 producer (as the review asked: matching identity).
- C0: the smoke walk hands the box over by code AT the hold point, then moves it 3 m (a code pickup from metres away
  snagged in the same tick, before any snapshot). The tower run itself uses only real inputs.
- B3: one tool (`lanestop.py`) for both stops; external stops get an abort file and a 25 s grace before killing
  (graceful first, kill second, both verified by creation time). The task's "booting game missed" finding was MY
  mistake (wrong folder, see the mistake log), not a tool miss.
- B4: the game prints `[live] run <id>` so the kept game.log names its run (the review: "run ID").
- B5: the game's guard sits BEFORE the walk's setup in LiveControl (the review: "refusal before side effects /
  input"), plus the same rule at `load_point`; a test-only `STAGE_DIRECT=1` sends past the selector; all live sends
  share one game (saves ~1.5 game min). B5 CPU: SIMPLIFY as the review says (this tally); framing CUT.
- New, not in the spec: the lane-a stop fix (found by the B5 check), its check case 6.

## Game bugs seen (picture + log line), fixed or reported
- None in game code. The tower step-10 snag is test-walk behaviour (P2 carrying the box into P1 behind B1), not a game
  bug: `[carry] cardboard box snagged 2.4 m from the hold point ... touching [&"Player1"]` in
  `points/tower_20261203_122346_13116/game.log` (kept there by hand: B4 did not exist yet), pictures above.

## Mistake-log entries written (ROUGH_NOTES), ledger entries written (CHANGE_LEDGER)
- ROUGH_NOTES: the `:=` REPEAT (2026-11-06's); new class_name needs the import; `cd X && (...) &` ran my commands in
  MAIN (a false finding + main's old stop_lane run on main's empty lane a + main's cmd.json deleted); empty heredocs x3;
  same-tick smoke snag; snag verdict counted the floor; MSYS breaks Godot's parent chain; the planted walk in the first
  stop check; stop checks never named lane a; a planted run that proceeds plays its whole step; a stale walk.log.
- CHANGE_LEDGER: S, C0, B3 (0d7f504), B4 (6133318), the lane-a fix (00a4f2e), B5 (d2b58a9).

## Commits for main (pure tool bug fixes)
- **0d7f504** B3: an outside stop ends the walk AND its wrapper and lock; every walk ends on one `WALK END:` line.
  Cases 2 and 4 of its check use walk `snagsmoke` (56e21d4's two walk files) and case 1 / 5 use `slcwait` (in
  0d7f504); main's play_walk.sh lacks rs2's WALK_T0 lines: expect a conflict there.
- **6133318** B4: a failed walk's picture and game log kept in its run folder (after 0d7f504: same wrapper lines).
- **00a4f2e** `stop_lane.sh a` was blind to lane a (after 0d7f504).
- Prove each on main before publishing (the review, B4 row).
