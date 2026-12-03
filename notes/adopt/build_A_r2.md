# Task: part A, small job r2: the tower area pass on the final keeper code (A-close) (a fresh Claude child)

Written by the main thread (referee), 2026-12-03. You are a fresh Claude Opus 5.5 (high), PERSONAL account. One small
job, then stop.

## 0. Read-only / do-not-touch (read this first)
- The rules of `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\adopt\build_A.md` §0 and §2 apply word for
  word (work only in `...\adopt`, branch `adopt`; commit there, no push / merge; never touch main, dev, nav1, rs2,
  toolfix; do not read extras, engine_trial, diag_h1; no heredocs / `cat >>` / `sed -i`; start no agent; watch every
  run; stop games by exact pid, adopt only). Read them.
- Skills to load FIRST, by name: testing-and-verification, game-dev, project-memory.
- The first run after ANY edit runs WITHOUT `NO_CHECK=1`.

## 1. The job (hand-over item 4 = review row A-close, nothing else)
Read `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\notes\adopt\adopt_result_A.md` (whole page, incl. the r1
section) and the review rows A-close / R20 in `...\main\notes\adopt\adopt_review_gpt.md` and spec §12 R20.
- **ONE clean pass** of every tower (cw_*) scene on the final keeper code, cw_round first (sight, ramp funnel, speed,
  corners: most at risk from the steering change), then cw_jump, cw_place, cw_mist and the box / L8 / L9 scenes. Clean
  runs only (their plants were proved before; R20: reuse clean receipts, no re-runs for the report). Two games at once
  (lanes a + b) where the scenes don't share files.
- **Also every OTHER creature scene's clean run** (r1c changed `Creature.gd _unstick`, shared by every creature: the
  side-step now starts 3 cm off the ground): the ghat's creature scenes, the creature gyms, any scene whose creature
  side-steps. Find them with grep (`_unstick`, the creature scenes in the manifests). Clean runs only; a red there is
  judged game vs test the same way.
- Check `nav_cases.json` S2 (the frozen shell stand: TowerShell4 moved in A1): does it still hold? If not, fix the
  frozen pair (test data only) and say so.
- A red: picture of that moment + log line; decide game vs test with evidence; a test fix is fine (say so); a GAME fix
  stops the job: report it (it changes every clean receipt; the referee decides). At most 2 fix rounds per red.

## 2. Budget
~40-60 min builder time, **~15-20 game min (all games added up); hard cap 25 game min / 1.25 h, stop at 80 %.** Tally per
run. The referee runs a game meter on `adopt`.

## 3. Report
Add `## r2 (tower area pass, A-close)` at the end of `adopt_result_A.md`: per scene, PASS / FAIL with run log, game
min, CPU; the S2 shell stand verdict; update the A-close row in place. Commit by name (diff --cached --stat first;
`Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`). Last message, short: what passed, what didn't, game
minutes, builder time.
