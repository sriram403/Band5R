# v8 build task (Claude builder, 2026-12-01)

AUDITED: D:/mine/Agentics/T3_Code_Works/FindingNaresh/dev/notes/v8/audit_gpt_of_claude.md
AUDITED: D:/mine/Agentics/T3_Code_Works/FindingNaresh/dev/notes/v8/audit_gpt_of_tspeed.md
(GPT-6.2 Astra audited Claude's spec; and Claude audited GPT's spec: notes/v8/audit_claude_of_gpt.md); `spec_merged.md` applies both audits' changes, disputes ruled with reasons in it.
`spec_tspeed.md` (the test speed per step, replacing spec_merged §9): build it WITH GPT's audit
`audit_gpt_of_tspeed.md` applied (its MUST items are part of the spec), EXCEPT items #6, #7 and #12 (the automatic
replay; dropped with T4 by the user's decisions at the top of spec_tspeed.md, which win over anything below them).
Its SHOULD items #13 and #14 are in; #15 (the check-round list) is in.

READ-ONLY: `notes/v8/spec_claude.md`, `spec_gpt.md`, `audit_*.md`, `brief.md`, `audit_brief.md`, `notes/tscale/*`
(background only; the specs you build are `spec_merged.md` §1-8 and `spec_tspeed.md`). Do not edit anything in
`D:\mine\Agentics\T3_Code_Works\FindingNaresh\main`.
DO-NOT-READ: `notes/speed_research/trial3_blind/`, `extras/referee/` (sealed trial material, unrelated).

## Your job
Build EXACTLY `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\v8\spec_merged.md` sections 1-8 AND
`notes\v8\spec_tspeed.md` (T1-T5; spec_merged §9, the dial, is dropped: do NOT build it), in
`D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev` on branch `v8` (checked out). **Carry on from what is there:** a
first builder was stopped half-way; its work is commit `9bc889b` ("v8 WIP ... NOT compiled or tested": MoverWatch.gd,
goals in PlayTest / Naresh). Read that commit's diff FIRST (`git show 9bc889b`), keep what fits the spec, finish it.
The test speed itself is already built and proved (merged from `tscale`: `GameClock`, `PlayTest._ts_set`, gym `ghat`,
`ts_` checks, `tools/method/tscale_diff.py`; ledger 2026-12-01 "the test speed"): reuse it, don't rebuild it; its proof
must still pass at the end (`tools/method/tscale_run.sh` clean: 5 / 5 SAME). Add no ideas of your own; when the code
forces a change to the spec, make the smallest one and list it in your report under "Spec changes I had to make" with
the reason.

## Rules (the project's; break none)
- First read `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\CLAUDE.md` (rules only; skip its read order) and the
  last ~25 entries of `notes/ROUGH_NOTES.md` "Assumed -> reality -> fix". Load the skills testing-and-verification and
  game-dev (Skill tool, by name) first.
- Text edits with Edit / Write only (a guard blocks Python-through-heredoc and `sed -i`). In PlayTest, anything read
  through `boot.` gets an explicit type (`var x: int = boot.layout`): `:=` there doesn't compile.
- ONE build + ONE check round (the user's usage is scarce). Order: build all; run every script's `--check` /
  compile check first (`tools/run_test.sh` compiles first); offline rows; then the live rows of spec section 8 in its
  order; then ONE fresh recorded ghat walk (`tools/record_walk.sh ghat --fresh`, 1x: the user's video) and, beside it,
  ONE fresh UNRECORDED ghat walk at tspeed 2 (spec_tspeed T5); then the point-14 re-qualification resumes; last, the
  test speed's proof again (`tools/method/tscale_run.sh`). No second build round: a row that fails for a reason you
  can't fix in a few lines is reported INCOMPLETE.
- **Budget: 33 game minutes total** across all runs. Keep `notes/v8/meter.log`: one line per game run (start time,
  what, game s, wall s, exit, CPU note). Stop and report when the budget would be passed.
- **Watch every run** (CLAUDE.md "never fire and forget"): a background run plus a Monitor on its log / walk.log that
  emits only check lines, failures and the end; off plan -> stop it, look at the picture first, then the logs.
- Two lanes at most (`LANE=b` for a second game). Nothing on C:. Tests stay behind the user's windows.
- `git add` each file by name, `git diff --cached --stat` before each commit; commit on `v8` after each sub-step.
  Never merge, never push, never touch `main`.
- New plants are listed in `scripts/core/Plant.gd`'s header; every row goes into `notes/CHANGE_LEDGER.md` with its
  result.

## Report
Write `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\v8\build_result.md` (under ~120 lines, plain words):
(a) what was built (files / functions), (b) each manifest row: PROVED / FAILED / INCOMPLETE with the run folder and the
picture path, (c) the ghat walks: each DONE or not, the 1x video path, the measured step times written, the 2x walk's
per-step game times next to the 1x walk's and each walk's wall time, (d) the point-14 resumes:
SAME or not, (e) spec changes you had to make, (f) what was not tested, (g) the meter total. Then reply with one line:
the report path, the commit hash, rows proved / total, and the video path.
