# Task: AUDIT the results of adoption parts S, C0, B and A: fresh Claude auditor

Written by the main thread (referee), 2026-12-03. You are a fresh Claude Opus 5.5 (high), PERSONAL account. You did
not build this.

## 0. Read-only / do-not-touch (read this first)
- You WRITE ONE FILE: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\adopt\result_SA_audit.md`. Edit no
  other file, commit nothing, run no game (reading files, pictures and git history is the job).
- Skills to load first, by name (the Skill tool): testing-and-verification, game-dev, first-principles-solving,
  project-memory.
- Do not read: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\extras\`, `...\engine_trial\`, `...\diag_h1\`, and not
  `...\main\notes\adopt\result_SA_review_gpt.md` (a parallel review: stay independent).

## 1. What happened
Three fresh Claude builders worked in turn in the copy `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt` (branch
`adopt`, from `g16`): builder 1 = S, C0, B3, B4, B5; builder 2 = B1, B2, R9, the snag verdict; builder 3 = part A
(Godot pathfinding for the test bot and the tower keeper, in the GAME code). Their acceptance text: the rows of the
GPT plan review (`...\main\notes\adopt\adopt_review_gpt.md`, "Build and proof decisions"), word for word.

## 1b. Added 2026-12-04 (before you start)
- Part A was finished by five more small fresh Claude jobs, each from its own task file
  (`...\main\notes\adopt\build_A_r1.md`, `build_A_r1c.md`, `build_A_r1b.md`, `build_A_r2.md`, `build_A_r3.md`); their
  results are the sections r1, r1c, r1b, r2, r3 at the end of `adopt_result_A.md`. Audit them too.
- The chase clip: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\appdata\videos\keeper_chase_round_chimney_r3.mp4`
  (3.3 s): look at its frames (a frame grid) as a player would.
- Two user rules from today (they bind your calls): (1) **one puzzle at a time**: other puzzles' scenes are not
  re-run now; a shared change waits in the change ledger for the milestone / polish run; (2) **make it work first,
  polish later**: an error that does not stop a feature working or fail a check is PARKED in `...\main\notes\POLISH.md`
  ("Parked errors"), not fixed now. A parked error is not NOT MET by itself; DO say if one you see is in fact blocking.
- The referee lifted r2's 80 % stop (every run was short; finish to the 15 cap) and stopped r3's error hunt (rule 2):
  not a builder's rule break.

## 2. Evidence (not anyone's summary: check it yourself)
- Spec + binding amendments: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\adopt\adopt_spec.md` (§5, §9,
  §11 with the user's answers, §12); the plan review above; the tasks `...\main\notes\adopt\build_S_C0_B.md`,
  `build_B_rest.md`, `build_A.md`.
- The results `...\adopt\notes\adopt\adopt_result_S_C0_B.md`, `adopt_result_B_rest.md`, `adopt_result_A.md`; every
  picture they cite (LOOK at each, as a player would); the run folders / logs they name under `...\adopt\appdata\`.
- The code: `git -C D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt log --stat g16..adopt` and its diffs; the
  plants, manifests and prove scripts; `notes/CHANGE_LEDGER.md`; `notes/ROUGH_NOTES.md`.
- The project rules: `...\adopt\CLAUDE.md`.

## 3. Two jobs
**A. The results.** Per row (S, C0, B1-B5, B review gaps, A0-A8, A-close): does the evidence meet it? MET / PARTLY /
NOT MET / NOT SHOWN, with evidence. Look hardest at: each PROVED has a plant run that FAILS for its own reason and a
clean run that PASSES (run ids; a plant that never reached its state proves nothing); real inputs only, the REAL P1 /
P2 helpers routed; "arrived with contact" = FAIL, floor left out by angle; the keeper's agent bound to its own map
(map identity, the wrong-map plant), freed on both removal paths, a moving chase with a measured catch, the keeper
change a no-op with its switch off (prove it from the diff); trunks from live shapes with a positive count; the moved
shell from a player's height; stealth UNRESOLVED when no awake keeper watched; speed only with matched end points.
**B. The rules (short compliance check).** Followed / broken / not shown, with evidence: every run watched (any run
that sat stuck past its point); failed walks resumed from the failed step, not step 1; budget, checkpoints, caps (80 %
stop); 2-3 failed fixes -> a bench; mistake-log and ledger entries written as things happened; pictures looked at;
commits by name; nothing touched outside `adopt`. For each broken one: its cost (game minutes / builder time) and one
fix that makes it hard to break again.

## 4. Output shape (your file, then a short last message)
1. Table: row | builder's claim | your call | why (evidence pointer).
2. Up to 10 findings, most important first (what, evidence, what it changes before part C starts, the smallest fix).
3. The rules table (B).
4. One line: is part A ready for part C to build on? YES / YES AFTER <fixes> / NO.
