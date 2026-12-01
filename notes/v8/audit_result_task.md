# GPT results audit: the v8 build (one check, 2026-12-01)

You are the auditor (GPT audits; you write NO game code and NO test code and don't run the game).
Load the skills testing-and-verification and two-model-research by name first.
Folder: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev`, branch `v8` (head `b6abad3`). Edit nothing but your report.
READ: `notes/v8/build_result.md` (the builder's report), `notes/v8/spec_merged.md` §1-8, `notes/v8/spec_tspeed.md`
(the user's decisions at its top win), `notes/v8/audit_gpt_of_tspeed.md` (your audit; items #6, #7, #12 were dropped
by the user), `notes/v8/meter.log`, `git diff 3b1d556..b6abad3`, and the run folders / pictures the report names.
DO-NOT-READ: `notes/speed_research/trial3_blind/`, `extras/referee/`.

## Your job
1. Does each row the report calls PROVED really prove it (planted FAILS for the named reason, clean PASSES, the
   picture is from the failure)? Name any row you would not accept, with the evidence.
2. The builder's 11 spec changes (report section e): is any of them wrong, or does any hide a real problem (e.g.
   judging only creatures within 150 m; "at its goal restarts the window"; "any distance counts when the line is
   blocked")? Say which could let a real stuck pass silently.
3. The two ghat walks (1x recorded, 2x unrecorded): do the logs show the same outcomes step by step, at the speeds
   scheduled (drives 1x)? Anything at 2x that only passed by luck?
4. What the report says was NOT done (point-14 re-qualification, the test-speed proof re-run, the Naresh row): is that
   list complete? Anything else untested that the report presents as done?
Be strict but brief; the user's usage is scarce. Don't re-open the user's decisions.

## Report
Write `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\v8\audit_gpt_of_result.md` (under ~60 lines): numbered
findings, each MUST / SHOULD / NOTE, file:line or run folder, why, and the smallest fix.
Reply with one line: the report path and the count of MUST findings.
