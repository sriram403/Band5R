# GPT check of the v8 fix round (SCOPE-LIMITED, 2026-12-01)

You are the auditor (no code, no game runs). Load testing-and-verification by name first.
Folder `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev`, branch `v8` (head `7724bff`). Edit nothing but your report.
DO-NOT-READ: `notes/speed_research/trial3_blind/`, `extras/referee/`.

**Scope (the user's decision): check ONLY that these six are fixed, each with a check that can fail.** Do NOT raise
new findings outside them, unless one of these fixes broke something. The other audit items are parked on purpose.
Read `notes/v8/fix_task.md` (the six), the "Fix round" section of `notes/v8/build_result.md`, `git diff ce211ea..7724bff`,
and the runs it names. Your earlier `notes/v8/audit_gpt_of_result.md` items #3, #4, #7, #9, #11 are the source.

For each of the six: FIXED / NOT FIXED / FIXED BUT UNPROVED (say what proof is missing, in one line).

## Report
Write `notes/v8/audit_gpt_of_fix.md` (under ~25 lines). Reply with one line: the path and how many NOT FIXED.
