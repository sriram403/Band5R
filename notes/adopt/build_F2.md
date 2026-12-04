# Task: before part C, small job F2: the test players turn by real input + the stale plants re-run (a fresh Claude child)

Written by the main thread (referee), 2026-12-04, from the two result reviews. You are a fresh Claude Opus 5.5 (high),
PERSONAL account. One small job, then stop. F1 (held-item contacts, no unwatched ticks) ran before you.

## 0. Read-only / do-not-touch (read this first)
- The rules of `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\adopt\build_A.md` §0 and §2 apply word for
  word (work only in `...\adopt`, branch `adopt`; commit there, no push / merge; never touch main, dev, nav1, rs2,
  toolfix; do not read extras, engine_trial, diag_h1; no heredocs / `cat >>` / `sed -i`; start no agent; watch every
  run; stop games by exact pid, adopt only; run commands only inside `adopt`). Read them.
- Skills to load FIRST, by name: testing-and-verification, game-dev, project-memory.
- The first run after ANY edit runs WITHOUT `NO_CHECK=1`.
- **Two user rules (2026-12-04):** one puzzle at a time (tower scenes only); make it work first, polish later (fix
  only what stops this job's goal or fails a check; anything else: one "parked" line in your report, no hunting).

## 1. The job (test code only; nothing else)
Read: GPT finding 1 in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\adopt\result_SA_review_gpt.md`, the
audit's "re-run" item in `...\main\notes\adopt\result_SA_audit.md`, and the F1 section at the end of
`...\adopt\notes\adopt\adopt_result_A.md`.
1. **Turning by input (R13, real inputs only):** the routed walk helpers set the player's facing directly every
   steering tick (PlayTest.gd ~13558-13559), the shell aim writes yaw / pitch (~13602), the chase's P2 uses the
   direct-facing helper (~7214), and NavBench.gd ~786-795 moves the box to the hand and picks it up in code. Make the
   measured parts turn through the player's own look input (mouse-look or right-stick events, at a rate a person
   could; the input-driven follower at NavBench.gd ~434-447 is a start) and pick up the box by the real input from a
   declared reachable start. A plant `instant_turn` (the old direct facing back) must FAIL a check you add that the
   facing only ever changes by input (e.g. a per-tick turn larger than the input can give, or a facing write outside
   the input path, counted). Clean PASS.
   F1 left one rule unplanted: "the held box obstructed" (now "far from the hands and not closing in") had no plant
   because the old instant 180-degree turn swung the box 2.14 m out. Once turning is by input, give it a plant that
   FAILS (`box_obstruct_ignored`) and a clean PASS.
2. **Re-run what this changes, once, clean:** the short controls that use these helpers (the A3 chain, the A5 near-
   edge finish, the moving chase in cw_nav, the shell stand) on the new turning.
3. **The stale plants (the audit):** the 4 plants last proved before r1c's game change, one run each (FAIL for their
   own reason, clean reused with `CLEAN=` if no game code changed since F1; else one fresh clean). The two round plants
   `nav_round_wide` / `keeper_no_lastbit` (the user's OK is pending to retire them): do NOT run or remove them.

## 2. Budget
~40-60 min builder time, **~10-14 game min (all games added up); hard cap 18 game min / 1 h.** Tally per run. The
referee runs a game meter on `adopt`.

## 3. Report
Add `## F2 (turning by input, stale plants)` at the end of `adopt_result_A.md`: what changed (file + function, one line
each), the turn check + plant FAIL / clean PASS run ids, the re-run controls' results, the 4 plants' FAIL run ids,
game min, CPU. Ledger entry. Commit by name (diff --cached --stat first; `Co-Authored-By: Claude Opus 5.5
<noreply@anthropic.com>`). Last message, short: what is proved, game minutes, builder time.
