# Task: part A, small job r1c: why the keeper pins on the chimney's corner in cw_sidestep_short (a fresh Claude child)

Written by the main thread (referee), 2026-12-03. You are a fresh Claude Opus 5.5 (high), PERSONAL account. One small
job, then stop.

## 0. Read-only / do-not-touch (read this first)
- The rules of `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\adopt\build_A.md` §0 and §2 apply word for
  word (work only in `...\adopt`, branch `adopt`; commit there, no push / merge; never touch main, dev, nav1, rs2,
  toolfix; do not read extras, engine_trial, diag_h1; no heredocs / `cat >>` / `sed -i`; start no agent; watch every
  run; stop games by exact pid, adopt only). Read them.
- Skills to load FIRST, by name: testing-and-verification, first-principles-solving, game-dev, project-memory.
- The first run after ANY edit runs WITHOUT `NO_CHECK=1`.

## 1. The job (one open bug, nothing else)
Read `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\notes\adopt\adopt_result_A.md`: "Open bugs and leads", the
entry **(r1, NEW) cw_sidestep_short stalls in 3 of 5 runs**, and the r1 section. Look at its two pictures first.
- **Find the condition that splits pass from fail** (testing skill §3b "a random failure has a condition"): log the
  state of everything involved at the chimney contact (keeper pose, velocity, its unstick state `_detour_side`,
  `_stuck_*`, `_detours`, its nav state, P2's pose and take state, the chase's catch time, the frame / tick phase)
  until a passing and a failing run differ. The lead: state carried over from the chase scene before it (failing
  runs caught P2 at 2.37 s, passing at 2.40-2.62 s). Suspect the test's carried state as much as the game.
- Do it on a **bench**: the side-step part alone where you can (a scene / fixture that starts it with a declared
  setup, the carried state set both ways), not the full cw_nav each time.
- Then: **test bug** (the scene doesn't reset what it inherits) -> fix the test, say so. **Game bug** (the keeper can
  pin on a corner in real play) -> the smallest fix in the keeper's unstick / nav steering, plus a plant that brings
  the pin back and FAILS the check; say loudly that it is a GAME change (the area pass comes after you, so that is
  fine).
- **Proof:** the clean check passes 5 / 5 in a row on the final code (count them); its plant(s) still FAIL
  (`sidestep_full`, and yours if you added one).
- Two fix rounds without a clear cause: stop and report what you measured (no hunting).

## 2. Budget
~30-45 min builder time, **~8-10 game min (all games added up); hard cap 13 game min / 1 h, stop at 80 %.** The
referee runs a game meter on `adopt`.

## 3. Report
Add `## r1c (side-step corner pin)` at the end of `adopt_result_A.md`: the splitting condition with numbers, cause
(test / game), fix, 5 / 5 clean run ids, plant FAIL run ids, game min, CPU, pictures looked at; update the entry under
"Open bugs and leads". Mistake log (`notes/ROUGH_NOTES.md`) and ledger (`notes/CHANGE_LEDGER.md`) entries. Commit by
name (diff --cached --stat first; `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`). Last message, short:
cause, fix, proof, game minutes, builder time.
