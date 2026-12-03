# Task: BUILD the rest of part B of the adoption (builder 2, a fresh Claude child)

Written by the main thread (referee), 2026-12-03. You are a fresh Claude Opus 5.5 (high), work account. One job, then
stop: B1, B2, the review gaps (R9) and two small leftovers. Part A (pathfinding) is the next builder's job.

## 0. Read-only / do-not-touch (read this first)
- You work in the existing copy `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt`, branch `adopt`. Commit there
  only. No push, no merge into `g16` or `main`, no other branch.
- Read only, never change: `...\main` (the referee works there), `...\toolfix` (another child ports tool fixes to
  main there and runs games), `...\dev`, `...\nav1`, `...\rs2`. Never run a stop / kill tool against another copy:
  only `adopt`'s own lanes, by EXACT pid, excluding your own shell. Builder 1 lost time running commands in the wrong
  copy through a `cd` inside a background command: use absolute paths.
- Do not read `D:\mine\Agentics\T3_Code_Works\FindingNaresh\extras\`, `...\engine_trial\`, `...\diag_h1\`.
- Python heredocs, `cat >>` and `sed -i` are blocked or break: use Write / Edit.
- Start no other agent. No game code changes (test tools only: `scripts/dev/`, `scripts/core/Plant.gd`, `tools/`).
- `adopt` has uncommitted line-ending-only diffs in `tools/live/tower.json`, `tools/live/v8untilfail.json` and an
  untracked `tools/live/snagsmoke.times.json` from builder 1: look, then leave or restore them; never commit them by
  accident (`git add` by name).
- Skills to load FIRST, by name: testing-and-verification, game-dev, first-principles-solving, project-memory.

## 1. The job
Read: the spec `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\adopt\adopt_spec.md` §4 (part B) and **§12
REVIEW AMENDMENTS** (binding; the review wins where they differ), the review
`...\main\notes\adopt\adopt_review_gpt.md` rows **B1, B2, "B review gaps"** (your acceptance text, word for word) and
"What the source establishes" (F4: the compare tool), and builder 1's result page
`...\adopt\notes\adopt\adopt_result_S_C0_B.md` + the mistake-log entries it wrote in `...\adopt\notes\ROUGH_NOTES.md`
(read them before you start: several cost real game minutes).
Build, in this order:
1. **B1** the worn-box start (R3): a real worn point by real input on a short bench; resume the following step; the
   skip-wear plant executes and FAILS before release.
2. **B2** the compare tool (F4 + R4): events per step by the step index, a per-step "observer done" receipt, the
   false-total and phantom-event fixtures, the logger state restored, an offline dropped / changed event -> DIFFERENT,
   missing evidence -> UNRESOLVED; the live ghat fresh / staged / skip-restore runs.
3. **R9** the review gaps on the same short runs (quiet hold, keeper path after release, the old default's receipt,
   dispatch vs first input, UI overlay differences).
4. Leftovers from builder 1: the **snag hook's verdict** (exclude floor-angle faces; query every touching body with the
   full mask; its fix is written in builder 1's notes) with a check that fails on the old verdict; the side picture
   that starts inside a hull (`snagsmoke` picture a inside the van): fix if small, else say so.
Every check: its plant FAILS, the clean run PASSES; rows in `tools/method/v8_manifest.json` / `prove_v8.py`, entries
in `notes/CHANGE_LEDGER.md`; mistakes into `notes/ROUGH_NOTES.md` at once. Reuse clean runs across checks.

## 2. Rules (the user's, from `main\CLAUDE.md`)
- Watch every run every few seconds (step, movement, errors); off plan -> stop it at once, look, write it down. A
  planted run that goes past its point: stop it (builder 1 lost 1.3 game min letting one play out).
- A failed walk resumes from the failed step, never step 1 for a fix after it. Debug from pictures; look at every
  picture you cite. After 2-3 failed fixes: a bench. CPU load beside every timing.
- Commit by name, read `git diff --cached --stat`; messages end with
  `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- A loop past 3 rounds on one item: stop and report.

## 3. Budget (the user's usage is scarce)
- Estimate (builder 1's): B1 ~0.5 h / 3-5 game min; B2 ~1 h / ~20 game min; R9 0.3-0.6 h / 2-5; leftovers ~0.3 h /
  ~2. **Hard caps: 3 h builder time, 40 game min in all; at 80 % (32 game min) stop and write the report.** Tally game
  minutes per run on the result page. The referee runs a game meter on `adopt`.
- Another child runs games in `toolfix` at the same time: two games on the PC are fine; a frame-rate check that fails
  while both run is rerun alone before it is believed.

## 4. Report
The result page `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\notes\adopt\adopt_result_B_rest.md` in the spec's
§9 template (per item: works Y / N / UNRESOLVED, the check, its plant FAIL + clean PASS with run ids, game min, CPU;
pictures named and looked at; not tested; changes from the spec and why; mistake-log and ledger entries; any commit
that is a pure tool bug fix for `main`). Commit it. Your last message, short: what works, what doesn't, game minutes
and builder time used, any commits for `main`.
