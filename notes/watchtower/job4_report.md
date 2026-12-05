# Build job 4 (the fix list, L8 rows + edges, walk `tower`, ONE clean recording): the builders' report

First builder: a fresh Claude (Opus 5.5), 2026-12-01 23:00 - ~01:00, stopped by the user mid-walk. Did step 0 (a-d,
`77a9177`, `65ffa8d`) and step 1 (`e35df0b`), and set up walk `tower` (kept, `90c7dab`). Its game minutes are not
known (no tally was written): the tally below starts at 0 with the second builder.
Second builder (this report): a fresh Claude (Opus 5.5), 2026-12-02 11:52 - 13:20. Branch `g16` in `dev`.
**STOPPED AT THE BUDGET'S 80% MARK (game minutes) with the walk not yet clean: no clean video.**

## In short
- Step 2 (the scoped all-systems check): **done, clean.** Two frame-rate misses while two games ran; both pass alone.
- Step 3 (walk `tower` until clean): **not done.** Steps 1-11 now pass (take 2); step 12 fails (P1's route to the shell
  runs into the chimney). Steps 13-18 have not run in this job.
- Step 4 (ONE clean recording): **not done.** Two fresh takes, both failed (steps 9 and 12). No video to send.
- Every rerun was fresh from step 1: walk `tower` cannot resume (the resume tools know only the ghat, see Open).

## Items
| Item | State |
|---|---|
| Step 0 a-d, step 1 (first builder) | done, `77a9177`, `65ffa8d`, `e35df0b` (ledger entries 2026-12-01 / 12-02) |
| Step 2 smoke (base gym + world, 24 scenarios, lane a) | 155 PASS, 1 FAIL: beach "promenade at dusk keeps the frame rate" 97 fps (< 110) with lane b running beside it |
| Step 2 lane b set (snowball, carry, decoy, saltpans, mast, ghat_looks) | 1 FAIL: mast "dish screen keeps the frame rate" 102 fps with lane a beside it; rest PASS |
| Step 2 frame-rate reruns ALONE (`beach,mast`, nothing else running) | **PASS 2 / 2: beach 143 fps, mast 128 fps** (`appdata/playtest/runs/j4_fps_alone.out`) |
| Step 3 walk `tower` until clean | NOT done: steps 1-11 PASS (take 2), step 12 FAILS |
| Step 3 every `max` = 3x its measured time | NOT done (needs the first clean run) |
| Step 3 keyboard check (focus watcher) | done on every run (below): the game never stayed in front of the user |
| Step 4 ONE clean recording, frame grid, beam-pass frames, copy to `watchtower_clean_<date>.mp4` | NOT done (no clean take) |
| Pictures to `notes/watchtower/shots_job4/` | the 3 pictures I judged from (below); no clean set exists yet |

## Checks and plants
- No new checks or plants in this part: the changes are walk / test-tool code only. Step 0 / 1 plants (first builder):
  PROVED, see `notes/CHANGE_LEDGER.md` 2026-12-02 (throw_hits_self, keeper_follows_naresh, box_wide,
  reset_keeps_pile, load_keeps_deck, the 6 L8 rows).
- The lane-guard fix was checked by hand: a lane-b run_test game alive -> lane a "ok", lane b "REFUSED".

## The walk (all fresh from step 1; AUTOQ=0 from run 4: a tower point can never qualify, so its 2 extra games are waste)
| Run | Failed at | What I saw (picture / log) | Fix |
|---|---|---|---|
| 1-2 | 8 | P2 came back without a box: the aim was 0.5 m over the box's base point, stand point beyond the stack | aim at the box's middle, stand on the tower side |
| 3-4 | 7 | top-down pictures: straight from the lobster pots to H2 runs into the pots, the stack 5 m off | back 2.2 m off, out past the stack's far side (bench-proved live) |
| 5 | 9 | `[carry] ... snagged ... WallStub`: the box held out in front caught the stub's end | round the end of the cover first (`tw_round_end`) |
| 6-7 | 9 | P2 at the same spot to the mm both runs; P1's view pressed into a wall | the box helper walked with **W, P1's key**: P2 never moved. P2 now walks with its stick; the set-down aimed at the ground (it flew ~6.7 m) |
| 8 | 11 | P1 stuck on the hut wall's end, then 1 m short inside the chimney's footprint | P1 rounds the end too, 1.8 m back from the chimney |
| take 1 | 9 | frames: the set-down box lay on its side; P2's press aimed past it | aim at the box's middle, press again on a miss |
| take 2 | 12 | keeper picture: P1, walking from the chimney cover to the shell, stuck on the chimney; the side-steps took P1 out into the open on the tower side; seen (suspicion 0.32), taken; then the keeper stuck on the chimney | **not fixed (budget)**: see Open 1 |

## Keyboard check (focus watcher on every walk and take)
- Runs 2, 3 (watcher ran to its end): the game took focus 5 / 4 times, longest 1 / 5 ms, never above the user's window.
- Runs 5, 7 and takes 1, 2 (watcher stopped with the run): the game came to the front once at each launch, ~47 ms,
  then went back behind. Take 2: twice "game above" while Windows' search / shell flyout had focus (single samples,
  not the user's window). Never clipped. Logs: `notes/watchtower/focus_*.log`.

## The video
- **No clean video.** The partial takes are kept for the next builder, not for the user:
  `dev\appdata\videos\tower.parts\part1.mp4` (take 2, 7:52, steps 1-12, fails at 7:43).
- Step times from take 2 (recording clock; video time = frame / 25). Not a clean run: for the next builder's table.

| Step | Video mm:ss | Took | What to judge there (once a clean take exists) |
|---|---|---|---|
| 1 jump, both in the van | 00:03 | 0:04 | the video opens on the developer menu for ~3 s (cut it, or start after the jump) |
| 2 drive in, stop at the lay-by | 00:10 | 0:17 | stops at the lay-by, engine off |
| 3 both out | 00:27 | 0:01 | both on the tower side |
| 4 the note | 00:28 | 0:09 | the note readable |
| 5 pots, binoculars | 00:37 | 0:23 | the keeper stops at a corner, seen through the binoculars |
| 6 the beam pan | 01:00 | 0:11 | mist and beams: no flicker, soft edges |
| 7 to the wall stub | 01:11 | 0:23 | round the pots and the stack, nothing knocked |
| 8 a box from the stack | 01:35 | 0:17 | the "FREE BOXES" sign, the box taken off the top |
| 9 hop 1 to the hut wall | 01:51 | 1:43 | the go cues; P2 round the stub's end; the box set down at the feet and picked up |
| 10 P2 under the box at the chimney | 03:34 | 2:47 | it walks past the box and never knows |
| 11 lift off, P1 comes on | 06:21 | 0:35 | P1 bumps the hut wall's end twice and side-steps (visible: still to fix for a clean take) |
| 12 the shell, the gulls | 06:56 | (failed) | here P1 walks into the chimney and is taken |

## Pictures I looked at (copied to `notes/watchtower/shots_job4/`)
- `take2_step12_keeper_stuck_chimney.png`: the keeper caught on the chimney going to take P1; P2's box by the chimney.
- `take1_step9_grid_4s.png`: P2's "[X] Put the box over P1" prompt beside P1, the box thrown, landing on its side,
  then P2 back at the wall empty-handed.
- `take2_grid_10s.png` (whole take, every 10 s): steps 1-11 as planned. Noticed: the developer menu in the first
  frames; P1's view is the hut wall for ~4 min while crouched at B1 (a dull stretch of video: let P1 face along
  the wall or peek); P1's view goes inside the chimney at 6:58 (step 12's failure).
- Earlier runs: `test_walk_fail.png` / `test_walk_stuck_*` of runs 6-8 (seen above in the walk table).

## What I changed from the spec, and why
1. **Run 9 onwards recorded directly** (`record_walk.sh tower --fresh`) instead of a clean `play_walk` and then a
   recording: at 51 game minutes, two separate ~12-minute runs would have crossed the 80% mark; a clean take is a
   clean walk with the same checks. It didn't come clean, so this saved nothing in the end.
2. **AUTOQ=0** from walk run 4: tower points can't qualify (the gate's static `Creature.funnels 2 -> 1`), so each
   failed run's autoq spent 2 games for nothing.
3. **The walk's routes** (test code, no game code): steps 7-11 as in the walk table. The set-down now drops the box
   by the feet (the spec says "sets the box down at its feet"; it had been thrown ~6.7 m).
4. **The lane guard** (`tools/method/godot_guard.py`) reads run_test's lane-b progress path (a lane-b scenario run
   had refused a lane-a walk).

## Commits (g16, after `90c7dab`)
- `58f1abb` lane guard; walk steps 7-8.
- `4954ade` walk steps 9-11; runs 5-8 logs, focus logs.
- (this report's commit) step 12 diagnosis, take 1-2 fixes, report, pictures, logs.

## Running tally (second builder; game minutes = each run's own time lines; wall minutes; lanes)
| When | What | Lane | Game min | Total |
|---|---|---|---|---|
| 11:52-11:56 | step 2: smoke (base gym + world, 24 scenarios; lane b ran beside it) | a | 2.5 | 2.5 |
| 11:53-12:05 | step 2: snowball, carry, decoy, saltpans, mast, ghat_looks (lane a ran beside it) | b | 8.9 | 11.4 |
| 11:58-12:01 | walk run 1 (fresh; failed step 8) + its autoq resume (refused: no tower resume) | a | 3.0 | 14.4 |
| 12:02-12:05 | walk run 2 (fresh, stop after 8: the same failure at 174 s) | a | 2.9 | 17.3 |
| 12:06-12:20 | live look: the walk to step 7 + step 8 by hand (pictures) | a | 4.0 | 21.3 |
| 12:12-12:14 | walk run 3 (fresh; failed step 7: stuck on the pots) + autoq try | a | 1.4 | 22.7 |
| 12:15-12:16 | walk run 4 (fresh, AUTOQ=0; failed step 7) | a | 1.2 | 23.9 |
| 12:16-12:21 | bench (live game): to step 6, then steps 7-8 by hand, top-down pictures | a | 4.5 | 28.4 |
| 12:23-12:28 | walk run 5 (fresh): steps 1-8 PASS, failed step 9 (the box caught the wall stub) | a | 5.1 | 33.5 |
| 12:29-12:34 | walk run 6 (fresh): steps 1-8 PASS, step 9 round the stub ok, then P2 never moved to its box | a | 5.1 | 38.6 |
| 12:36-12:41 | walk run 7 (fresh): the same stuck spot to the mm: the box helper walked P1's W key, not P2's stick | a | 5.1 | 43.7 |
| 12:43-12:50 | walk run 8 (fresh): steps 1-10 PASS; step 11 P1 stuck on B1's end, then 1 m short against the chimney | a | 7.0 | 50.7 |
| 12:51-12:59 | recording take 1 (fresh, 1x; as the clean walk too, see "changed"): failed step 9, the set-down box lay on its side and P2's press aimed past it | a | 5.2 | 55.9 |
| 13:00-13:12 | recording take 2 (fresh, 1x): steps 1-11 PASS, failed step 12 (P1 into the chimney, seen, taken) | a | 7.9 | 63.8 |
| 13:12-13:15 | step 2: `beach,mast` alone (frame rate): PASS 2 / 2 | a | 3.0 | 66.8 |

**Totals: 66.8 game minutes of ~90 (74%; stopped before the 72-minute mark because a take costs ~12); builder time
11:52-13:20, ~1.5 h of ~3.5.**

## Open (the next builder's order)
1. **Step 12's route:** P1 at B3 (the -0.9 side, 1.8 m back) walks straight to `tw_shell_stand()` through the
   chimney. Proposed: first a leg round the chimney's end on the shell's side (like `tw_round_end`, with the side
   picked by which side of the cover the shell lies), then to the shell; check the shell spot itself is on the
   cover's far side from the tower (it is: the stand is 0.8 m beyond the shell, away from the tower).
2. **Step 11's bump:** P1's `tw_round_end('B1', 'B3')` leg still stuck twice on B1's end before side-stepping round
   it (visible in the video): give the round-end point more room for P1 (2.0 -> 3.0 m out), or P1's own leg.
3. Then `tools/record_walk.sh tower --fresh` until a clean take; each take ~12 game min (~18 wall min, recording
   runs at ~70% speed). Steps 13-18 have never run in this job: expect more route fixes there (the ramp, the map pin,
   the walk-off, back to the van).
4. After the clean take: every step's `max` = 3x its time (make_tower.py), the frame grid at `fps=1/10`, frame by
   frame round step 6 (the beam pass) for mist / beam flicker, the gulls, the pin, the walk-off; copy to
   `dev\appdata\videos\watchtower_clean_<date>.mp4`; cut the first ~3 s (the developer menu).
5. **Walk `tower` cannot resume** (every fix costs a fresh ~7-8 minutes to get back to step 12). Making tower points
   resumable is tools work of hours (ROUGH_NOTES 2026-12-02); worth asking the user whether to do it before more takes.
6. For the polish list: a box held by P2 covers about half of P2's view; P1 facing the hut wall for minutes.
