# Task: REVIEW the results of adoption parts S, C0, B and A: GPT reviewer

Written by the main thread (referee), 2026-12-03. You are GPT Astra 6.2 (high). You REVIEW; you write no game code,
no test code, and run no game.

## 0. Read-only / do-not-touch (read this first)
- You WRITE ONE FILE: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\adopt\result_SA_review_gpt.md`.
  Nothing else is edited, committed or run (reading files, pictures and `git log` / `git diff` / `git show` is fine).
- Skills to load, BY NAME: testing-and-verification, game-dev, first-principles-solving. (By name; do not open the
  skills library folder.)
- Do not read: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\extras\`, `...\engine_trial\`, `...\diag_h1\`, and not
  `...\main\notes\adopt\result_SA_audit.md` (a parallel audit: stay independent).

## 1. What happened
Three fresh Claude builders, one after the other, worked in the copy `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt`
(branch `adopt`, made from `g16`): builder 1 = S (the copy), C0 (a second fresh tower run on the unchanged game), B3,
B4, B5 (resume tool fix-ups); builder 2 = B1, B2, the B review gaps (R9), the snag verdict; builder 3 = A (Godot
pathfinding for real: the shell placement fix, tree trunks in the map, contact = FAIL, the keeper on nav bound to its
map, the last-bit rule, engine errors, the stealth line, the keeper's side-step). You reviewed the plan before; your
review's "Build and proof decisions" rows were the builders' acceptance text, word for word.

## 1b. Added 2026-12-04 (before you start)
- Part A was finished by five more small fresh Claude jobs, each from its own task file
  (`...\main\notes\adopt\build_A_r1.md`, `build_A_r1c.md`, `build_A_r1b.md`, `build_A_r2.md`, `build_A_r3.md`); their
  results are the sections r1, r1c, r1b, r2, r3 at the end of `adopt_result_A.md`. Judge them too.
- The chase clip: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\appdata\videos\keeper_chase_round_chimney_r3.mp4`
  (3.3 s). Look at its frames if you can; say if you could not.
- Two user rules from today (they bind your calls): (1) **one puzzle at a time**: other puzzles' scenes are not
  re-run now; a shared change waits in the change ledger for the milestone / polish run; (2) **make it work first,
  polish later**: an error that does not stop a feature working or fail a check is PARKED in `...\main\notes\POLISH.md`
  ("Parked errors"), not fixed now. A parked error is not NOT MET by itself; DO say if one you see is in fact blocking.

## 2. Read, in order
1. The spec and its binding amendments: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\adopt\adopt_spec.md`
   (§5 part A, §9 the result template, §11 the user's answers U1-U4 all A, §12 F1-F5 / R1-R22); your own plan review
   `...\main\notes\adopt\adopt_review_gpt.md` (its rows S, C0, B1-B5, B review gaps, A0-A8, A-close).
2. The builder tasks: `...\main\notes\adopt\build_S_C0_B.md`, `build_B_rest.md`, `build_A.md`.
3. The results: `...\adopt\notes\adopt\adopt_result_S_C0_B.md`, `adopt_result_B_rest.md`, `adopt_result_A.md`, and
   every picture they cite (LOOK at them).
4. The code: `git -C D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt log --stat g16..adopt` and the diffs; the
   plants (`scripts/core/Plant.gd`), the manifests / prove scripts they name, `notes/CHANGE_LEDGER.md`,
   `notes/ROUGH_NOTES.md` (the adoption entries).
5. The run folders and logs the result pages name (under `...\adopt\appdata\`). The referee adds the measured game
   minutes itself.

## 3. What to judge (strict; every claim with evidence: a file + line, a log line, a picture; else "I think")
Per row of your plan review (S, C0, B1, B2, B3, B4, B5 eligibility, B5 CPU, B review gaps, A0-A8, A-close): **does the
evidence meet the row word for word?** MET / PARTLY / NOT MET / NOT SHOWN, with the reason. In particular:
- **Every check able to fail:** each PROVED needs its plant run FAIL for its OWN reason and the clean run PASS, with
  run ids. A plant that never reached the state it breaks proves nothing.
- **Real path:** real inputs only in the measured parts (no position sets, no steering by setting a facing, no item
  handed over in code); the REAL P1 / P2 walk helpers routed (R13), not only a bench follower.
- **Contact:** "arrived with contact" counted as FAIL; per-tick contacts with collider, point, normal; the floor left
  out by the floor-angle rule, not by a name; the carried item by identity.
- **The keeper (F2, R14, R15, R19):** its agent bound to the keeper map (map identity checked; the wrong-map plant
  FAILS); nav objects freed on both removal paths; a MOVING P2 chase with a real take and a measured catch; the
  side-step change keeper-only; with the switch off, the old behaviour unchanged (prove from the diff).
- **The map (F1, R12):** trunks from live physics shapes with a positive count; a nearby walkable control; the shell
  fix (R11) looked at from a player's height.
- **Stealth (R18):** seen / unseen only from an awake keeper on the real leg; missing observations = UNRESOLVED.
- **Speed:** only with matched end points and the CPU load beside it.
- **Game bugs and tool fixes:** anything changed beyond the spec, and whether it should go to `main`.
- Anything a result page claims that the evidence doesn't show; anything the rows asked for that no page mentions.

## 4. Output shape (your file)
1. One table: row | builder's claim | your call (MET / PARTLY / NOT MET / NOT SHOWN) | why (one line, evidence pointer).
2. Up to 10 findings, most important first, each: what, evidence, what it changes before part C (the tower walk)
   starts, and the smallest fix.
3. One line: is part A ready for part C to build on? YES / YES AFTER <fixes> / NO.
End your last message with `DONE + <the file path>`.
