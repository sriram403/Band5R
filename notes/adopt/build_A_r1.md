# Task: part A, small job r1: re-prove the keeper's plants on the final code (a fresh Claude child)

Written by the main thread (referee), 2026-12-03. You are a fresh Claude Opus 5.5 (high), PERSONAL account. One small
job, then stop (the user, 2026-12-03: small jobs, many children; never a whole part in one window).

## 0. Read-only / do-not-touch (read this first)
- The rules of `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\adopt\build_A.md` §0 and §2 apply word for
  word (work only in `...\adopt`, branch `adopt`, commit there, no push / merge; never touch main, dev, nav1, rs2,
  toolfix; do not read extras, engine_trial, diag_h1; no heredocs / `cat >>` / `sed -i`; start no agent; watch every
  run; stop games by exact pid, adopt only). Read them.
- Skills to load FIRST, by name: testing-and-verification, game-dev, project-memory.
- **The first run after ANY edit runs WITHOUT `NO_CHECK=1`** (a parse error otherwise leaves a game idle forever:
  builder 3 lost ~10 game min that way).

## 1. The job (items 1 + 2 of the hand-over, nothing else)
Read `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\notes\adopt\adopt_result_A.md` (whole page; its HAND-OVER
section is your recipe) and the review row A4 in `...\main\notes\adopt\adopt_review_gpt.md`.
1. **Round plants:** `nav_round_wide` and `keeper_no_lastbit`, each a planted run that must FAIL `cw_keeper_round_time`
   for its own reason, reusing the clean run `appdata/method/prove_cw/cw_navround__clean__1796315331.log` via `CLEAN=`.
2. **cw_nav plants on the final keeper code:** every cw_nav row (keeper_wrong_map, keeper_no_nav, sidestep_full,
   nav_leak, nav_query_early, keeper_no_offpatch) re-run once, each must FAIL its own check; one clean cw_nav run.
- A plant that does NOT fail = a check that can't fail: picture + log, find why; at most 2 fix rounds, then stop and
  report. A fix to GAME code: say so loudly on the page (it invalidates the clean runs; the referee decides).
- Start the CPU sampler first (the hand-over's command); CPU beside every timing.

## 2. Budget
~30-45 min builder time, **~8-12 game min (all games added up); hard cap 15 game min / 1 h, stop at 80 %.** Tally
game minutes per run on the page. The referee runs a game meter on `adopt`.

## 3. Report
Add a section `## r1 (plants re-proved on the final code)` at the end of `adopt_result_A.md`: per plant, check, FAIL
run + reason, clean run, game min, CPU; update the row table (A4 rows) in place; anything new under "Open bugs and
leads". Commit by name (`git diff --cached --stat` first; message ends with
`Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`). Last message, short: what is proved, what isn't, game
minutes, builder time.
