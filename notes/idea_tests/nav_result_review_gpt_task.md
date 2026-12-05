# Task: REVIEW the results of idea test 1 (Godot pathfinding at the tower chimney): GPT reviewer

Written by the main thread (referee), 2026-12-02. You are GPT Astra 6.2 (high). You REVIEW; you write no game code,
no test code, and run no game.

## 0. Read-only / do-not-touch (read this first)
- You WRITE ONE FILE: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\idea_tests\nav_result_review_gpt.md`.
  Nothing else is edited, committed or run (reading files and `git log` / `git diff` / `git show` is fine).
- Skills to load first, BY NAME: testing-and-verification, game-dev, first-principles-solving. (Load them by name;
  do not open the skills library folder.)
- Do not read: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\extras\`, `...\engine_trial\`, `...\diag_h1\`.

## 1. What happened
A fresh Claude builder built and ran a trial: can Godot's built-in navigation route a test bot (real inputs) and the
keeper creature round the watchtower's chimney, where today's straight-line moves get stuck? Lean set: S1 (short open
leg, both modes), S2 (the step-12 leg past the chimney, straight vs routed), S3 (ten frozen random pairs, routed
only), S4 (the keeper chasing round the chimney, straight vs routed), S8 (an unreachable target must be refused fast).

## 2. Read, in order
1. The spec + its REVIEW AMENDMENTS (A1-A10 override the rest):
   `D:\mine\Agentics\T3_Code_Works\FindingNaresh\nav1\notes\idea_tests\nav_spec.md`; your own earlier review of the
   plan: `...\nav1\notes\idea_tests\nav_review_gpt.md`.
2. The builder's task: `...\nav1\notes\idea_tests\build_nav1.md`.
3. The result: `...\nav1\notes\idea_tests\nav_result.md` and every picture in `...\nav1\notes\idea_tests\shots_nav\`
   (LOOK at them).
4. The code: `git -C D:\mine\Agentics\T3_Code_Works\FindingNaresh\nav1 log --oneline g16..nav1` and
   `git -C ... diff g16..nav1` (NavBench.gd, PlayTest.gd entries, Creature.gd).
5. The run logs under `...\nav1\appdata\playtest\` (the nav result lines, run logs). The referee adds the measured
   game minutes itself.

## 3. What to judge (strict; every claim with evidence: a file + line, a log line, a picture; else "I think")
Per scenario: **does the evidence support the builder's verdict (YES / PARTLY / NO / SAME / INCOMPLETE)?** Say
AGREE / CHANGE TO <verdict> / NOT SHOWN, with the reason. In particular:
- **Real path:** did the bot move by real look / crouch / walk inputs only? Any position set, any `p.yaw` steering
  (A5: at most PARTLY), any teleport during the measured part?
- **Baselines (S2, S4):** same start, same goal, same obstacles as the NAV run? Was the baseline the walk's real
  helper with its side-steps (A7)? Did it reproduce job 4's failure, and if not, is that reported honestly?
- **Contact counts as a miss to explain:** the referee saw an early S2 NAV run "arrive" with `touched { "Chimney": 22 }`
  and a min gap of -0.01 m, marked PASS. Does an arrival that scrapes the obstacle the trial is about answer the
  question? Check the final runs' touch counts and gaps, and whether the clearance profile explains it.
- **The old tower check that failed:** a `nav_s2,tower` run (~22:56) failed "stamping the beach: done; the nav points
  there" (`PlayTest.gd:6772`). Pre-existing on `g16`, or caused by `nav1`? Evidence or NOT SHOWN.
- **S3:** pairs frozen and committed BEFORE the runs (check commit order)? Rejected endpoints published? Any stall
  hidden in a "9 / 10"?
- **S4:** was the keeper really in TAKE, chasing the intended target, before a stall was blamed? Side-steps / hops
  counted? A real catch? Is the keeper change a no-op with the switch off (read the diff)?
- **S8:** zero movement input, refusal within 0.5 game s, target really unreachable (not just off-mesh by a snap)?
- **The bake:** does the top view match the chimney and barrel? One clearance profile used, and its untested limits
  named?
- **Measures:** edit-to-first-input seconds (3 launches), bake ms, honest about matched endpoints (A8)?
- **Tester before system:** any failure blamed on Godot that the bot, the bake, the endpoint or the chase state could
  explain (A9)?
- Anything the result page claims that the evidence doesn't show.

## 4. Output shape (your file)
1. One table: scenario | builder's verdict | your call | why (one line, with evidence pointer).
2. Up to 8 findings, most important first, each: what, evidence, what it changes for the user's decision.
3. One line: is "Godot's pathfinding fixes the chimney sticking for the test bot / for the keeper" supported? YES /
   PARTLY / NO / NOT SHOWN.
End your last message with `DONE + <the file path>`.
