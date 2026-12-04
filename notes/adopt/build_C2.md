# Task: part C, small job C2: push the tower walk through steps 10-18, "make it work first" (a fresh Claude child)

Written by the main thread (referee), 2026-12-04 ~18:00. You are a fresh Claude Opus 5.5 (high), PERSONAL account. One
small job, then stop. (C3, the one fresh recorded take + the video, comes after you.)

## 0. Read-only / do-not-touch (read this first)
- The rules of `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\adopt\build_A.md` §0 and §2 apply word for
  word (work only in `...\adopt`, branch `adopt`; commit there, no push / merge; never touch main, dev, nav1, rs2,
  toolfix; do not read extras, engine_trial, diag_h1; no heredocs / `cat >>` / `sed -i`; start no agent; watch every
  run; stop games by exact pid, adopt only; run commands only inside `adopt`). Read them.
- Skills to load FIRST, by name: testing-and-verification, game-dev, project-memory.
- The first run after ANY edit runs WITHOUT `NO_CHECK=1`.
- **The mode (the user, 2026-12-04: "make it work first", option A):** the goal is the walk passing steps 10-18.
  Fix only what BLOCKS a step. No new proof work (plants, prove rows, controls) unless you change GAME code (then
  one plant that fails + clean pass, nothing more). No stop at step 12. Anything non-blocking: one "parked" line in
  your report. Tower only; run no other puzzle's scenes.

## 1. The job
Read: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\notes\adopt\adopt_result_C.md` (the C1 section: the step-10
failure, the staged point 9, the retry command, the leads) and spec §6 C2 steps 2-5 in
`D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\adopt\adopt_spec.md`.
1. **Step 10:** the crouched P2's box sweeps two loose shells at P2's B1 stand. Try, in this order: (b) move P2's B1
   stand off the shells (test); (a) P2 stands up for the carry legs if B1 hides a standing player (test; check the
   keeper still doesn't see). The referee's pick on the game question ("should a crouched carrier's box ride clear
   of the ground?"): NOT now; it goes to the polish list.
2. Retries **staged from point 9** (the C1 retry command; check the selector still picks point 9 after a walk edit).
   Once step 10 passes, the same staged run goes on through 11, 12, 13-18; fix each blocking step the same way,
   staged from the nearest point. Steps 13-14 / 17-18 (ramp, deck): F1 found the carried box scrapes the ramp's
   side when carried up it; route it along the middle if a leg carries it there; too narrow for a box at all ->
   report with a picture (a level question), don't widen the ramp.
3. **Cap per step: 3 retries, then the test-bench rule** (2-3 failed fixes -> a bench) or stop and report that step.
4. When steps 10-18 all pass staged: STOP (do not record the take; C3 does it). Note the stealth line at step 12 (seen
   or not, keeper awake).

## 2. Budget
~45-75 min builder time, **~15-22 game min (all games added up); hard cap 28 game min / 1.25 h.** Part C has ~60 game
min in all, 10.4 used by C1. Tally per run. The referee runs a game meter on `adopt`.

## 3. Report
Add `## C2 (steps 10-18, make it work first)` at the end of `adopt_result_C.md`: per step PASS / FAIL with run id, what
was changed for it (one line each, test / game), retries used, the stealth line, parked items, the points left, game
min, CPU. Ledger entry. Commit by name (diff --cached --stat first; `Co-Authored-By: Claude Opus 5.5
<noreply@anthropic.com>`). Last message, short: the last step passed, what is left, game minutes, builder time.
