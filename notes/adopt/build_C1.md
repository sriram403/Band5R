# Task: part C, small job C1: the tower walk routed + one fresh producer run (a fresh Claude child)

Written by the main thread (referee), 2026-12-04. You are a fresh Claude Opus 5.5 (high), PERSONAL account. One small
job, then stop. (C2, the step 10-12 retries, is the NEXT child's job, written from your result.)

## 0. Read-only / do-not-touch (read this first)
- The rules of `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\adopt\build_A.md` §0 and §2 apply word for
  word (work only in `...\adopt`, branch `adopt`; commit there, no push / merge; never touch main, dev, nav1, rs2,
  toolfix; do not read extras, engine_trial, diag_h1; no heredocs / `cat >>` / `sed -i`; start no agent; watch every
  run; stop games by exact pid, adopt only). Read them.
- Skills to load FIRST, by name: testing-and-verification, game-dev, project-memory.
- The first run after ANY edit runs WITHOUT `NO_CHECK=1`.
- **Two user rules (2026-12-04):** one puzzle at a time (the tower only; run no other puzzle's scenes); make it work
  first, polish later (fix only what stops the walk or fails a check; any other error / oddity: one line in your
  report as "parked", no hunting).

## 1. The job (spec §6 C1 + C2 step 1, nothing else)
Read: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\adopt\adopt_spec.md` §6 (part C), §12 R21 / R25 and the
user's answers (U2, U3: all A); `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\notes\adopt\adopt_result_A.md`
(the hand-over and r1-r3); C0's step-10 finding in `...\adopt\notes\adopt\adopt_result_S_C0_B.md` (line ~20 and the
`snag_9_1_b.png` row): **P2 carries the box INTO P1 behind B1's fallen wall** (the partner, not a piece or a bump).
1. **C1, route the walk** (`tools/live/make_tower.py`, test code): the problem legs first (R21): every on-foot leg
   inside the tower patch gets `"route": "nav"` where it replaces a hand detour that only dodged pieces; keep the box
   stands, the stealth stands (B1 / B3 hides, the throw stand), the van clearance and the ramp / deck paths until a
   routed leg serves the same interaction. Step 12's stand follows the shell's new spot (A1). In the step-10 leg,
   look at where P1 stands while P2 carries the box: P1 must not be on P2's carrying line (move P1's wait stand, test
   side, if it is; say so). List every leg changed (old -> new, one line each).
   **F1's finding (2026-12-04):** carrying the box up the tower's ramp scrapes the ramp's side for ~1.2 s (the box
   rides at the ramp's edge), and the live step now FAILS on that. If a walk leg carries the box on the ramp: route
   it along the ramp's middle (test side) first; if the ramp is too narrow for a carried box at all, that is a GAME
   (level) question: report it with a picture, do not widen the ramp yourself.
   **F2's finding (2026-12-04):** with turning by real input (F2), the carried box brushes a barrel on the routed
   carry the same way every run (the old instant turn swung it clear by luck), so the carried-box clear-route check
   now FAILS. Fix it in C1 first, test side: a "carrying" route profile for P2's box legs (radius = the player's 0.45
   m + the box's reach in front, measured from `hold_point`; spec §6 C2 step 2). That check PASSES clean after it.
2. **One fresh producer run** with part A in: `STAGE_SHOTS=9,10,11 AUTOQ=0 tools/play_walk.sh tower --fresh`
   (~7.5-15 game min). Watched. On a FAIL: the evidence is in the run folder (B4); look at the pictures of that moment
   and say game vs test with evidence. Do NOT start fix retries (that is C2), except: a typo-level test mistake in
   your own C1 edit may be fixed and the producer run again ONCE.

## 2. Budget
~40-60 min builder time, **~12-18 game min (all games added up); hard cap 22 game min / 1.25 h.** Walks are slower
since F2 (turning by input): note the producer's time per step. Tally per run. The
referee runs a game meter on `adopt`.

## 3. Report
Add `## C1 (walk routed, fresh producer)` at the end of
`D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\notes\adopt\adopt_result_C.md` (new file; the spec §9 template
shape, only the parts you reached): legs changed, the producer run's id, how far it got (last step passed, the
failing step + its picture + log line + your game / test call), the stealth line if step 12 was reached, the staged
points it left (9, 10, 11) for C2, game min, CPU. Ledger entry (`notes/CHANGE_LEDGER.md`). Commit by name (diff
--cached --stat first; `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`). Last message, short: how far the
walk got, what failed and why, game minutes, builder time.
