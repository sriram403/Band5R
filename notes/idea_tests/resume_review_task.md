# Task: REVIEW the idea-test-2 spec, resume "load still, then trigger" (GPT reviewer)

## Read-only / do-not-touch (read this first)
- You WRITE ONE FILE: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\idea_tests\resume_review_gpt.md`.
  Edit nothing else, build nothing, run no game, start no other agent, commit nothing.
- Skills to load first, BY NAME: testing-and-verification, first-principles-solving, game-dev. (Load them by name; do
  not open the skills library folder.)
- You may read any code and notes under `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev` (branch `g16`),
  `...\main` and `...\nav1`. Do not read `...\extras\`, `...\engine_trial\`, `...\diag_h1\`.

## What to review
`D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\idea_tests\resume_spec.md`, written by a fresh Claude planner
from `resume_plan_task.md` (same folder; read it for the why and the user's decisions D1, D2, D4). Background: your own
earlier `main\notes\brainstorm\2026-12-02_round1_gpt.md` point 4 ("stage the start directly, don't copy every
variable"). The idea test just before this one (pathfinding) is in `...\nav1\notes\idea_tests\nav_result.md` with
two reviews in `dev\notes\idea_tests\nav_result_review_gpt.md` / `nav_result_audit.md`: the lesson there was that
the result page must report side effects and "unresolved", not only "it got there".

The goal (the user's): a failed walk at any puzzle never replays from step 1 again; a resume puts the step's start
back AT REST and lets the step trigger itself, for FIXING speed only (the proof stays the final fresh clean run).
Prove it first on a few made-up scenarios with a per-scenario report. **Usage is scarce:** the spec prices ~6.25
builder h / ~57 game min full, ~5.5 h / ~30 game min lean. Idea test 1's builder took 29 min of a 2.8 h estimate.

## Your review (short, per section)
- Each scenario and each big piece: KEEP / SIMPLIFY / CUT, with the miss it guards against (or why it isn't needed
  to answer "does load-still-then-trigger work well enough to use"), and the hours / game minutes it saves.
- Facts in the spec you checked in the code: right / wrong (file + line), especially what today's resume saves and
  refuses, and the creature "switched off" / clock-stamp claims.
- Is "the resumed step plays the same way as a fresh one" measurable here without falling back into the bit-exact
  rule the user dropped (D1)? What noise is expected (keeper position), and how is a real miss told from noise?
- Can each scenario really FAIL (the planted staging mistakes): are they enough, too many?
- Is the made-up test walk for moving / must-refuse starts worth its cost, or is there a cheaper honest case?
- Your proposed final set and its cost. Say "I think" for guesses.

End with one line: DONE + your file path. About 15-20 minutes.
