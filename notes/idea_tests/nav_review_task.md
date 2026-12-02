# Task: REVIEW the idea-test-1 spec (GPT reviewer)

## Read-only / do-not-touch (read this first)
- You WRITE ONE FILE: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\idea_tests\nav_review_gpt.md`. Edit
  nothing else, build nothing, run no game, start no other agent, commit nothing. Load no skills.
- You may read any code and notes under `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev` (branch `g16`) and
  `...\main`.

## What to review
`D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\idea_tests\nav_spec.md`, written by a fresh Claude planner
from `nav_plan_task.md` (same folder; read it for the why). Background: `main\notes\brainstorm\2026-12-02_round1.md`
and your own earlier `..._round1_gpt.md`.

The goal of this trial (the user's): find out, on a few made-up scenarios beside the real tower chimney, whether the
engine's own pathfinding gives a test bot (and the keeper creature) that gets from A to B without getting stuck, so
a route fix no longer costs ~8 minutes per retry. The user sees a per-scenario report and decides. If a specific Godot
limit survives, the same case is tried in UE5 (moving engines is NOT a cost factor). Usage is scarce: the user was
told ~1-1.5 h; the spec says ~5.3 builder h full, ~3.8 h lean (S1, S2, S3, S4, S8).

## Your review (short, per section)
- Each scenario and each big piece: KEEP / SIMPLIFY / CUT, with the miss it guards against (or why it's not needed
  to answer the user's question), and the hours it saves.
- Facts in the spec you checked in the code: right / wrong (file + line).
- Can each scenario really FAIL (the "straight-line baseline must stick" idea): is that worth its cost?
- Is S6 (cover) needed to answer "is Godot enough, or try UE5"? Is the lean set enough to decide?
- Your proposed final set and its cost. Say "I think" for guesses.

End with one line: DONE + your file path. About 15-20 minutes.
