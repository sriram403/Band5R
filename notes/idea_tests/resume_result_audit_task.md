# Task: AUDIT the results of idea test 2 (resume "load still, then trigger"): fresh Claude auditor

Written by the main thread (referee), 2026-12-03. You are a fresh Claude Opus 5.5 (high). You did not build this.

## 0. Read-only / do-not-touch (read this first)
- You WRITE ONE FILE: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\idea_tests\resume_result_audit.md`.
  Edit no other file, commit nothing, run no game (reading files, pictures and git history is the job).
- Skills to load first, by name (the Skill tool): testing-and-verification, game-dev, first-principles-solving,
  project-memory.
- Do not read: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\extras\`, `...\engine_trial\`, `...\diag_h1\`, and not
  `...\dev\notes\idea_tests\resume_result_review_gpt.md` (a parallel review: stay independent).

## 1. What happened
A fresh Claude builder built and ran a trial: can a failed test walk be picked up at a step's start by putting the
world back AT REST, a short still hold, then letting the step trigger itself, instead of replaying from step 1?
For fixing speed only; the proof stays the final fresh run. Set: spec REVIEW AMENDMENTS R1-R6.

## 2. Evidence (not anyone's summary: check it yourself)
- Spec + amendments: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\rs2\notes\idea_tests\resume_spec.md`; the
  builder's task: `...\rs2\notes\idea_tests\build_rs2.md`.
- The result `...\rs2\notes\idea_tests\resume_result.md`, the pictures it names (LOOK at every one), the run logs
  under `...\rs2\appdata\`.
- The code: `git -C D:\mine\Agentics\T3_Code_Works\FindingNaresh\rs2 log --stat g16..rs2` and `diff g16..rs2`.
- The project rules: `...\rs2\CLAUDE.md`.

## 3. Two jobs
**A. The results.** Per scenario: does the evidence support the builder's verdict? AGREE / CHANGE TO <verdict> /
NOT SHOWN. Look hardest at: does a resumed step really play the same way as a fresh one on the material points (a
sighting, a take, a transfer, a blocker), with observation running from before the first action in both arms; zero
gameplay events during the hold; the keeper walking its saved leg after release; each plant caught by its named check
with a clean counterpart; refusals giving the right reason and a working earlier start; timings with matched end
points; any game-code change and whether it is off by default; anything claimed that the evidence doesn't show.
**B. The rules (short compliance check).** Mark followed / broken / not shown, with evidence: every run watched (a run
that sat stuck past its point = broken); the budget / 2 h checkpoint / 36-min report / cap; every required result
page field (section 4 of the task); the mistake log; the ledger; pictures looked at critically; commits by name. For
each broken one: its cost and one fix that makes it hard to break again.

## 4. Output shape (your file, then a short last message)
1. Table: scenario | builder's verdict | your call | why (evidence pointer).
2. Up to 8 findings, most important first.
3. The rules table (B).
4. One line: is "load still, then trigger" good enough to use for fixing speed? YES / PARTLY / NO / NOT SHOWN.
