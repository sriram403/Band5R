# Task: before part C, small job F1: the carried box's contacts count, and nothing goes unwatched (a fresh Claude child)

Written by the main thread (referee), 2026-12-04, from the two result reviews (both found it). You are a fresh Claude
Opus 5.5 (high), PERSONAL account. One small job, then stop. (F2, turning by input + plant re-runs, comes after you.)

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
Read: GPT finding 2 in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\adopt\result_SA_review_gpt.md` and
the audit's fix 1 + fix 2 in `...\main\notes\adopt\result_SA_audit.md` (same problem seen two ways). In short:
1. **The carried / worn item counts.** On a routed live step, the box P2 carries (or wears) can scrape a wall or the
   partner and nothing fails unless it drops (PlayTest.gd ~13513-13589: only the player's own slide collisions are
   read, the first contact per body kept, the lost item recorded after the verdict; LiveControl.gd ~425-432 reads
   only that verdict). Make the live step observe the player AND its carried / worn body every physics tick, keep a
   new episode per re-contact, and FAIL on: unintended contact of the held body with a blocker or the partner, the
   held body obstructed, or the item lost. Floor / support still left out by the floor-angle rule. Require exact
   ARRIVED for the shell stand (no "starts with").
2. **No unwatched ticks.** Taking a picture inside the loop pauses observation while physics goes on (the chase gap
   is measured on about half the chase; the keeper moves 2-2.7 m unmeasured per picture). Pictures must not suspend
   observation (sample on every physics tick, take the picture without skipping ticks), in the live step and the
   chase check. Log the observed tick count vs the elapsed ticks (must be equal).
3. **Proof (each able to fail):** plants `box_contact_ignored` (the held-body contact not counted) and
   `observe_skip_on_shot` (the old picture pause back), each FAILS its check for its own reason, the clean run PASSES.
   Controls through the SAME live entry point: a box-only brush against a wall (FAIL), a loose blocker on the line
   (FAIL), a repeat contact (two episodes), and a clean carry + turn + ramp (PASS). Keep the chimney proof. Add the
   rows to `tools/method/prove_cw.py` and the plants to `scripts/core/Plant.gd`.

## 2. Budget
~40-60 min builder time, **~8-12 game min (all games added up); hard cap 15 game min / 1 h.** Tally per run. The
referee runs a game meter on `adopt`.

## 3. Report
Add `## F1 (held-item contacts, no unwatched ticks)` at the end of
`D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\notes\adopt\adopt_result_A.md`: what changed (file + function, one
line each), each plant FAIL + clean PASS run id, the controls' results, observed / elapsed tick counts, game min, CPU.
Ledger entry (`notes/CHANGE_LEDGER.md`). Commit by name (diff --cached --stat first; `Co-Authored-By: Claude Opus 5.5
<noreply@anthropic.com>`). Last message, short: what is proved, game minutes, builder time.
