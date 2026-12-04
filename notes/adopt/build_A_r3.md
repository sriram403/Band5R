# Task: part A, small job r3: the keeper's chase clip + the teardown engine error (a fresh Claude child)

Written by the main thread (referee), 2026-12-03. You are a fresh Claude Opus 5.5 (high), PERSONAL account. One small
job, then stop.

## 0. Read-only / do-not-touch (read this first)
- The rules of `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\adopt\build_A.md` §0 and §2 apply word for
  word (work only in `...\adopt`, branch `adopt`; commit there, no push / merge; never touch main, dev, nav1, rs2,
  toolfix; do not read extras, engine_trial, diag_h1; no heredocs / `cat >>` / `sed -i`; start no agent; watch every
  run; stop games by exact pid, adopt only). Read them.
- Skills to load FIRST, by name: testing-and-verification, game-dev, project-memory, first-principles-solving.
- The first run after ANY edit runs WITHOUT `NO_CHECK=1`.

## 1. The job (hand-over item 3 + one open lead, nothing else)
Read `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\notes\adopt\adopt_result_A.md` (whole page, incl. r1 / r2).
1. **The chase clip (review row A4 / R14, the animator's role):** a real recorded clip of the keeper chasing a MOVING
   P2 round the chimney (cw_nav's chase; the log line `cw chase: starts / ends at drawn frame %d` gives the cut).
   Look in `tools/` for an existing recorder first (`tools/record_walk.sh` records walks); reuse before writing one.
   Watch the clip yourself (a frame grid), judge it as a player would (does the keeper read as chasing, round the
   chimney, no sliding / popping), and save it under `appdata/videos/` with a name that says what it is.
2. **The `p_elem->_root` (self_list.h) engine errors at a scenario's END** (seen 3 times, 9 / 8 / 8 lines; the 3rd at the
   end of cw_map in r2, so it is not cw_nav-only; not a navigation line): find the cause from the teardown order (the nav patch's free order is the lead). Reproduce first (a few
   cw_nav runs, count them); fix if it is in our code and small; then make the engine-error check also catch it, with
   a plant that FAILS it. Not reproducible in ~3 runs -> write that down with the counts and stop (no hunting).

## 2. Budget
~30-45 min builder time, **~6-10 game min (all games added up); hard cap 12 game min / 1 h, stop at 80 %.** The
referee runs a game meter on `adopt`.

## 3. Report
Add `## r3 (chase clip, teardown error)` at the end of `adopt_result_A.md`: the clip path + what you saw in it (times);
the error: reproduced n / m, cause, fix, check + plant FAIL / clean PASS, or "not reproduced"; game min, CPU. Update
the rows in place. Commit by name (diff --cached --stat first; `Co-Authored-By: Claude Opus 5.5
<noreply@anthropic.com>`). Last message, short: the clip path, what works, what doesn't, game minutes, builder time.
