# Task: REVIEW the adoption spec, pathfinding + staged resume (GPT reviewer)

## Read-only / do-not-touch (read this first)
- You WRITE ONE FILE: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\adopt\adopt_review_gpt.md`.
  Edit nothing else, build nothing, run no game, start no other agent, commit nothing.
- Skills: if your session can load skills by name, load testing-and-verification, first-principles-solving, game-dev.
  If it can't, carry on: the review rules you need are in this file. Never open the skills library folder.
- You may read any code and notes under `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main`, `...\dev` (branch
  `g16`), `...\nav1` and `...\rs2`. Do not read `...\extras\`, `...\engine_trial\`, `...\diag_h1\`.

## What to review
`D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\adopt\adopt_spec.md`, written by a fresh Claude planner from
`plan_task.md` (same folder: read it first for the why, the user's decisions and the list of review findings the spec
must cover). Evidence behind it: the result pages `...\nav1\notes\idea_tests\nav_result.md` and
`...\rs2\notes\idea_tests\resume_result.md`; the four reviews in `...\dev\notes\idea_tests\`
(`nav_result_review_gpt.md` and `resume_result_review_gpt.md` are your own earlier reviews; `nav_result_audit.md`,
`resume_result_audit.md` are a Claude auditor's). Fix-up 4 is already in `main` (`88f5394`).

The goal (the user's): adopt Godot pathfinding for the walk bot and the tower keeper, and the staged resume ("load
still, then trigger") for fixing speed, with every finding the reviews raised fixed and proven; then play the tower
walk with both. **Usage is scarce:** compare the spec's cost with the last two builders (idea test 1: 29 min of a 2.8 h
estimate; idea test 2: ~1.0 h, 25.7 game min of a 4-5 h / 24-30 min estimate).

## Your review (short, per part)
- Each part and each check: KEEP / SIMPLIFY / CUT, with the miss it guards against (or why it isn't needed), and the
  hours / game minutes the change saves. Write each change so the referee can apply it word for word.
- Facts in the spec you checked in the code: right / wrong (file + line), especially the bake's source list, the tree
  colliders, the shell inside the chimney, the keeper's nav branch, the stop script, the compare tool.
- Does every check have a planted bug that makes it FAIL and a clean run that PASSES? Any check that can't fail?
- Is "arrived with contact" measurable without false alarms (the player touching the ground, a box it carries)?
- The role view for the game-changing parts: any question missing, any pick you'd change, and why.
- Is the tower-walk part honest about n = 1 ("fails at step 10 every time") and about steps 11 / 12?
- Your proposed final set, its cost, and the order. Say "I think" for guesses.

End with one line: DONE + your file path. About 15-20 minutes.
