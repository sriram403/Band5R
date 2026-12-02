# Task: REVIEW the results of idea test 2 (resume "load still, then trigger"): GPT reviewer

Written by the main thread (referee), 2026-12-03. You are GPT Astra 6.2 (high). You REVIEW; you write no game code,
no test code, and run no game.

## 0. Read-only / do-not-touch (read this first)
- You WRITE ONE FILE: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\idea_tests\resume_result_review_gpt.md`.
  Nothing else is edited, committed or run (reading files and `git log` / `git diff` / `git show` is fine).
- Skills to load first, BY NAME: testing-and-verification, game-dev, first-principles-solving. (Load them by name;
  do not open the skills library folder.)
- Do not read: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\extras\`, `...\engine_trial\`, `...\diag_h1\`, and not
  `...\dev\notes\idea_tests\resume_result_audit.md` (a parallel audit: stay independent).

## 1. What happened
A fresh Claude builder built and ran a trial: can a failed test walk be picked up at a step's start by putting the
world back AT REST (players placed, items in hand, the creature ready), a short still hold, then letting the step
trigger itself, instead of replaying from step 1? Resume is for fixing speed only; the proof stays the final fresh
run. Set (spec REVIEW AMENDMENTS R1-R6): S1 tower step 12, S3 moving van (must refuse and start earlier), S4-16 ghat
pour from a held pot, S5 unsupported start on a short bench, S6 the worn box, an edited bench retry, two plants.

## 2. Read, in order
1. The spec + REVIEW AMENDMENTS (R1-R6 override the rest):
   `D:\mine\Agentics\T3_Code_Works\FindingNaresh\rs2\notes\idea_tests\resume_spec.md`; your own plan review:
   `...\dev\notes\idea_tests\resume_review_gpt.md`.
2. The builder's task: `...\rs2\notes\idea_tests\build_rs2.md`.
3. The result: `...\rs2\notes\idea_tests\resume_result.md` and every picture it names (LOOK at them).
4. The code: `git -C D:\mine\Agentics\T3_Code_Works\FindingNaresh\rs2 log --oneline g16..rs2` and `diff g16..rs2`.
5. The run logs under `...\rs2\appdata\` the result page points to.

## 3. What to judge (strict; every claim with evidence: a file + line, a log line, a picture; else "I think")
Per scenario: **does the evidence support the builder's verdict (YES / PARTLY / NO / UNRESOLVED / INCOMPLETE)?**
AGREE / CHANGE TO <verdict> / NOT SHOWN, with the reason. In particular, from your own plan review:
- Spawn first, then restore; the keeper faces the saved leg and walks it after release.
- ZERO gameplay events during the hold and ONE first action after release (not "dormant").
- Observation started before the first action in BOTH arms; missing observer / picture / producer = UNRESOLVED.
- "Same outcome" judged on the agreed material list (seen threshold 0.3, a take, a blocker, a transfer), not log-line
  equality and not bit-exactness (the user dropped that rule).
- Each plant: the named check failed, evidence the plant ran, a clean counterpart.
- Refusals: the right reason strings; nearest-first fallback; what the OLD default would have picked.
- Timings with matched end points only.
- Game code touched? If so, is it justified and off by default?
- Anything the result page claims that the evidence doesn't show.

## 4. Output shape (your file)
1. Table: scenario | builder's verdict | your call | why (evidence pointer).
2. Up to 8 findings, most important first (what, evidence, what it changes for the user's decision).
3. One line: is "load still, then trigger" good enough to use for fixing speed? YES / PARTLY / NO / NOT SHOWN.
End your last message with `DONE + <the file path>`.
