# Task: part A, small job r1b: plants the keeper's round can really fail on + a check for the "last bit" rule (a fresh Claude child)

Written by the main thread (referee), 2026-12-03. You are a fresh Claude Opus 5.5 (high), PERSONAL account. One small
job, then stop.

## 0. Read-only / do-not-touch (read this first)
- The rules of `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\adopt\build_A.md` §0 and §2 apply word for
  word (work only in `...\adopt`, branch `adopt`; commit there, no push / merge; never touch main, dev, nav1, rs2,
  toolfix; do not read extras, engine_trial, diag_h1; no heredocs / `cat >>` / `sed -i`; start no agent; watch every
  run; stop games by exact pid, adopt only). Read them.
- Skills to load FIRST, by name: testing-and-verification, game-dev, project-memory.
- The first run after ANY edit runs WITHOUT `NO_CHECK=1`.
- **Do NOT remove** the rows `nav_round_wide` / `keeper_no_lastbit` from the prove script or the plants file (removing
  a check needs the user's OK): mark them "not reached on the final code (r1)" and keep them.

## 1. The job (the referee's pick B on r1's finding, nothing else)
Read `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\notes\adopt\adopt_result_A.md`: the r1 section ("Why neither
can fail") and r1c if present; the review row A4 patrol / R15 in `...\main\notes\adopt\adopt_review_gpt.md` ("a
keeper-only speed / corner plant must exceed the tolerance").
1. **A keeper-only round plant** that `cw_keeper_round_time` must catch: e.g. the keeper's speed on its round off by
   5 % or its corner wait changed, keeper only (never the shared creature speed). First measure the round's
   repeatability (the clean runs you have: r1 says identical to 0.01 s) and say the tolerance it implies; the plant
   must exceed it. Plant FAILS, clean PASSES (reuse the clean `cw_navround__clean__1796315331.log` with `CLEAN=` if no
   game code changed since; else one fresh clean).
2. **A check that reaches fix 1 (route used up -> the last bit straight)**: a short scene where the keeper, ON its
   map, chases or walks to a goal inside a map hole's margin (e.g. right beside the chimney) so its route ends short of
   the goal. Clean: it reaches the goal (gap logged); plant `keeper_no_lastbit`: it holds short and FAILS. Log a count
   of the state the plant breaks (route finished, goal not reached, keeper on its map) so "reached" is shown.

## 2. Budget
~30-45 min builder time, **~8-12 game min (all games added up); hard cap 15 game min / 1 h, stop at 80 %.** The
referee runs a game meter on `adopt`.

## 3. Report
Add `## r1b (round plant + last-bit check)` at the end of `adopt_result_A.md`: the repeatability numbers and
tolerance, each new check / plant with FAIL + clean PASS run ids and the reached-state count, game min, CPU; update
the A4 rows. Ledger (`notes/CHANGE_LEDGER.md`) and mistake-log entries. Commit by name (diff --cached --stat first;
`Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`). Last message, short: what is proved, game minutes,
builder time.
