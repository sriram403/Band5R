# Task: part A, small job r2: the tower area pass on the final keeper code (A-close) (a fresh Claude child)

Written by the main thread (referee), 2026-12-03, trimmed 2026-12-04 (tower scenes only). You are a fresh Claude
Opus 5.5 (high), PERSONAL account. One small job, then stop.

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
- **Do NOT run other puzzles' scenes** (the user, 2026-12-04: one puzzle at a time). r1c's shared side-step change is
  already in `notes/CHANGE_LEDGER.md` ("could break: any creature's side-step"); the other puzzles are checked at the
  milestone / polish run, not now.
- Check `nav_cases.json` S2 (the frozen shell stand: TowerShell4 moved in A1): does it still hold? If not, fix the
  frozen pair (test data only) and say so.
- A red: picture of that moment + log line; decide game vs test with evidence; a test fix is fine (say so); a GAME fix
  stops the job: report it (it changes every clean receipt; the referee decides). At most 2 fix rounds per red.

## 2. Budget
~30-40 min builder time, **~8-12 game min (all games added up); hard cap 15 game min / 1 h, stop at 80 %.** Tally per
run. The referee runs a game meter on `adopt`.

## 3. Report
Add `## r2 (tower area pass, A-close)` at the end of `adopt_result_A.md`: per scene, PASS / FAIL with run log, game
min, CPU; the S2 shell stand verdict; update the A-close row in place. Commit by name (diff --cached --stat first;
`Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`). Last message, short: what passed, what didn't, game
minutes, builder time.
