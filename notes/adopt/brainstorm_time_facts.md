# Where the time went: the tower walk (puzzle #7, the coast watchtower), facts for the brainstorm

Written by the adoption referee thread, 2026-12-04 ~18:05, when the user said: "stop whatever you're doing, let's talk
about why it's taken so long in a brainstorming session in a new thread, this is insane how much time we are wasting".
Numbers from git (`adopt` log `g16..adopt`), the game meters and the result pages. Read with
`notes/handoff_watchtower_build.md` (LIVE STATUS stack, newest first) and `notes/TODO.md` "Right now".

## The goal, and where it stands
- Goal: the tower puzzle's walk (18 steps, both players + the keeper) passes end to end; one recorded video for the user.
- **Now: steps 1-9 pass** (fresh run, C1, 2026-12-04 17:16). **Step 10 has failed in every run since before
  2026-12-02**; steps 11-18 have never run. Nothing of the user's visible puzzle changed in two days.
- The build itself started 2026-12-01 (~6:40 PM hand-over: "puzzle #7, the coast watchtower: the BUILD, from job 3").

## Timeline (wall clock)
| When | What | Result |
|---|---|---|
| 12-01 evening -> 12-02 ~1 PM | walk jobs; step 10 keeps failing (the box snags) | stuck at step 10 |
| 12-02 ~1:55 PM | **brainstorm 1** (the user: "stop the subagent, brainstorming, in a new thread") | rounds 1-3 to ~10 PM |
| 12-02 ~10:30 PM -> 12-03 ~0:50 | idea test 1 (Godot pathfinding at the tower) + idea test 2 (staged resume) | both "worked", reviewed |
| 12-03 ~0:50 -> 12:00 | the adoption job planned: spec by a Claude child, GPT review, the user's U1-U4 | spec + 25 review amendments |
| 12-03 12:00 -> 14:10 | parts S, C0, B (copy, second tower baseline, resume tool fixes) | proved; 2 tool bug fixes |
| 12-03 15:45 -> 22:48 | part A, pathfinding in the game (builder 3 + r1, r1c, r1b) | proved; ~65 game min |
| 12-03 22:49 -> 12-04 13:40 | **idle**: personal account limit (reset 2 am), the session not resumed until 13:40 | ~15 h lost |
| 12-04 13:40 -> 14:25 | r2 (tower scenes pass), r3 (chase clip; engine error parked) | done |
| 12-04 14:25 -> 14:50 | GPT review + Claude audit of S..A | "ready for C after test fixes" |
| 12-04 14:50 -> 17:02 | F1 (box contacts count), F2 (turning by input; ~35 min lost to the limit again) | done; found the box hits a barrel |
| 12-04 17:05 -> 17:23 | C1: the walk routed, one fresh run | steps 1-9 pass, step 10 fails (box sweeps shells) |
| 12-04 ~18:00 | C2 (steps 10-18) started, then STOPPED by the user | |

## Cost
- Game minutes on the adoption job: part A ~85 (planned 25-40), S/C0/B ~45, F1 ~10, F2 ~15.5, C1 10.4, C2 ~7. Total
  roughly 170+ game min since 12-03 noon.
- Fresh children since 12-03: ~13 builders / auditors / reviewers, each from its own task file.

## The referee's honest causes (to test in the brainstorm, not conclusions)
1. **Infrastructure before the goal.** The walk failed at step 10; instead of fixing that step, we built pathfinding
   for the keeper AND the test bot in the game, a staged-resume system, plants for every check, two reviews of every
   result. The level itself was not tested for two days.
2. **Proof overhead.** Each check is proved able to fail (plant + clean run), reviewed by GPT and a Claude auditor;
   review findings spawn fix jobs (F1, F2) that spawn new findings. Each realism step (box contacts, input turning)
   uncovered a new real snag (barrel, shells), all at the SAME step 10.
3. **Estimates always low** (A: 25-40 planned, ~85 used); per-job caps hid the part's total.
4. **Account limits**: two stops (~15 h overnight, ~35 min today), no fallback taken.
5. **Rules the user had to restate today:** one puzzle at a time (r2 almost re-ran other puzzles' scenes); make it
   work first, polish later (r3 hunted a harmless engine error). Both were the referee's mistakes.
6. **This is the second brainstorm on the same tower and the same step-10 problem** (the first: 12-02 1:55 PM).

## State left for whatever is decided
- `adopt` branch head `810661f`; uncommitted C2 edits: `scripts/dev/StageV2.gd`, `tools/live/make_tower.py` (C2 was
  cancelled mid-job; nothing judged). Point 9 (step 10's start) saved: run `tower_20261204_171608_12344`.
- Open question to the user (removing checks needs OK): retire the 2 old patrol plants that can't fail (pick A).
- Task files: `notes/adopt/build_C2.md` (steps 10-18, "make it work first"), not finished.
