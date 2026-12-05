# Task: AUDIT the results of idea test 1 (Godot pathfinding at the tower chimney): fresh Claude auditor

Written by the main thread (referee), 2026-12-02. You are a fresh Claude Opus 5.5 (high). You did not build this.

## 0. Read-only / do-not-touch (read this first)
- You WRITE ONE FILE: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\idea_tests\nav_result_audit.md`.
  Edit no other file, commit nothing, run no game (reading files, pictures and git history is the job).
- Skills to load first, by name (the Skill tool): testing-and-verification, game-dev, first-principles-solving,
  project-memory.
- Do not read: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\extras\`, `...\engine_trial\`, `...\diag_h1\`, and do
  not read `...\dev\notes\idea_tests\nav_result_review_gpt.md` (a parallel review: stay independent).

## 1. What happened
A fresh Claude builder built and ran a trial: can Godot's built-in navigation route a test bot (real inputs) and the
keeper creature round the watchtower's chimney, where today's straight-line moves get stuck? Lean set S1, S2, S3, S4,
S8 (spec section "REVIEW AMENDMENTS" A1-A10).

## 2. Evidence (not anyone's summary: check it yourself)
- Spec + amendments: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\nav1\notes\idea_tests\nav_spec.md`; the builder's
  task: `...\nav1\notes\idea_tests\build_nav1.md`.
- The result `...\nav1\notes\idea_tests\nav_result.md`, the pictures `...\nav1\notes\idea_tests\shots_nav\` (LOOK at
  every one, as a player would), the run logs under `...\nav1\appdata\playtest\`.
- The code: `git -C D:\mine\Agentics\T3_Code_Works\FindingNaresh\nav1 log --stat g16..nav1` and `diff g16..nav1`.
- The project rules: `...\nav1\CLAUDE.md`.

## 3. Two jobs
**A. The results.** Per scenario: does the evidence (logs, pictures, code) support the builder's verdict? AGREE /
CHANGE TO <verdict> / NOT SHOWN, with the evidence. Look hardest at: real inputs only (no position sets; `p.yaw`
steering earns at most PARTLY); baselines on S2 / S4 using the same setup and the walk's real side-stepping helper;
S3 pairs committed before the runs; the keeper in TAKE before a stall is blamed, a real catch, and the keeper change a
no-op with its switch off (prove it from the diff); S8 zero input and refusal within 0.5 game s; the bake's top view
against the chimney and barrel; contact with the chimney during a NAV "arrival" (an early S2 run arrived with
`touched { "Chimney": 22 }`, min gap -0.01 m, marked PASS: is scraping the obstacle an answer?); any failure blamed on Godot that the bot, the bake or the endpoint explains.
Also: a run of `nav_s2,tower` (~22:56) FAILED the old tower check "stamping the beach: done; the nav points there"
(`PlayTest.gd:6772`, the story route pointer). Is that failure pre-existing on `g16` or caused by `nav1`'s change?
Answer from evidence (the builder's report / a `g16` run log / the diff); NOT SHOWN if neither proves it.
**B. The rules (short compliance check).** Mark followed / broken / not shown, with evidence: every run watched (any
sign of a fire-and-forget run: a run that sat stuck past its point); the budget / 90-min checkpoint / cap; the mistake
log entries; the ledger entry; pictures looked at; commits by name. For each broken one: its cost and one fix that
makes it hard to break again.

## 4. Output shape (your file, then a short last message)
1. Table: scenario | builder's verdict | your call | why (evidence pointer).
2. Up to 8 findings, most important first (what, evidence, what it changes for the user's decision).
3. The rules table (B).
4. One line: is "Godot's pathfinding fixes the chimney sticking for the test bot / for the keeper" supported? YES /
   PARTLY / NO / NOT SHOWN.
