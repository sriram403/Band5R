# GPT audit: the v8 amendment `spec_tspeed.md` (one round, 2026-12-01)

You are the auditor (GPT plans and audits; you write NO game code and NO test code and don't run the game).
Load the skills testing-and-verification and two-model-research by name first.
Folder: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev`, branch `v8` (do not edit anything but your report).
READ: `notes/v8/spec_tspeed.md` (the thing you audit), `notes/v8/spec_merged.md` (the audited v8 spec it amends; its §9
is what it replaces), `notes/tscale/gpt_review.md` (your own review of the test speed, whose findings it folds in),
the code it names (`FindingNaresh/scripts/dev/LiveControl.gd`, `PlayTest.gd`, `ResumeV1.gd`, `GateObs.gd`,
`tools/live.py`, `tools/live/make_ghat.py`, `tools/live/ghat.json`, `tools/play_walk.sh`, `tools/method/walkgate.py`).
DO-NOT-READ: `notes/speed_research/trial3_blind/`, `extras/referee/`.

Context: the test speed (one switch: every wait shorter and every mover faster by one factor, physics steps kept at
1/60 game s) is built and proved in the gym (`notes/CHANGE_LEDGER.md` 2026-12-01, "the test speed"). The amendment
says how the WALKS use it per step, and is what a Claude builder will build next with the rest of v8.

## Your job
1. Will it work as written in this code? Name every place the builder will hit a wall (cite file:line), and the
   smallest change to the amendment that avoids it.
2. Is anything missing that would make a 2x walk step pass or fail for the wrong reason (clocks, waits, deadlines,
   the gate, resumes, recordings, the self-tuning replay)?
3. Are its new checks (T5) able to fail on the risk each is named for? Any row to add or drop?
4. Anything that is more than needed (the user's usage is scarce: one build + one check round)?
Do not re-litigate the user's decisions (one factor for waits and movers; drives and handling at 1x; video at 1x).

## Report
Write `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\v8\audit_gpt_of_tspeed.md` (under ~60 lines): numbered
changes, each MUST / SHOULD / NOTE, with file:line, why, and the exact words to change in the amendment.
Reply with one line: the report path and the count of MUST changes.
