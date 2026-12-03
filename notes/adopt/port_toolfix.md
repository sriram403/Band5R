# Task: PORT three test-tool bug fixes from `adopt` to `main` and prove them there (a fresh Claude child)

Written by the main thread (referee), 2026-12-03. You are a fresh Claude Opus 5.5 (high), work account. One job.

## 0. Read-only / do-not-touch (read this first)
- You work in a NEW copy: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\toolfix`, branch `toolfix`, made from `main`
  (`git -C D:\mine\Agentics\T3_Code_Works\FindingNaresh\main worktree add ..\toolfix -b toolfix main`; copy
  `tools\godot` from `...\main\tools\godot`, it is not in git). Commit there only. No push, no merge: the referee
  fast-forwards `main` and pushes.
- Never change `...\main` (the referee works there), `...\adopt` (builder 2 runs games there now), `...\dev`, `...\nav1`,
  `...\rs2`. Never run any stop / kill tool against another copy or lane: only `toolfix`'s own lane(s), by EXACT pid.
- Do not read `...\FindingNaresh\extras\`, `...\engine_trial\`, `...\diag_h1\`.
- Python heredocs, `cat >>` and `sed -i` are blocked or break: use Write / Edit. Watch `cd` inside background
  commands (builder 1 ran commands in the wrong copy that way): use absolute paths.
- Start no other agent. Skills to load FIRST, by name: testing-and-verification, project-memory.

## 1. The job
`adopt` (branch `adopt`) holds three pure test-tool bug fixes, proved there; read their commits and the result page
`...\adopt\notes\adopt\adopt_result_S_C0_B.md` ("Commits for main", the B3 / B4 rows, "Changes from the spec"):
1. `0d7f504` (B3): an outside stop ends the walk AND its wrapper and lane lock; every walk ends on one `WALK END:`
   line. Its check `tools/method/stop_lane_check.sh` uses walks `slcwait` (in that commit) and `snagsmoke` (two walk
   files from `56e21d4`: bring ONLY the walk files the check needs; `snagsmoke` needs the C0 snag hook? If it does,
   switch those cases to a walk main already has, or to `slcwait`, and say so). Expect a conflict in main's
   `tools/play_walk.sh` (main lacks rs2's `WALK_T0` lines): keep main's lines plus the fix.
2. `6133318` (B4): a failed walk's picture and game log kept in its run folder (check `evidence_check.py`).
3. `00a4f2e`: `stop_lane.sh a` was blind to lane a (check case 6). Builder 1 fixed the check's stale-log capture but
   never re-ran case 6 PLANTED: run it here.
Cherry-pick them in that order onto `toolfix`; keep each its own commit (resolve conflicts inside it); bring nothing
else from `adopt` (no StageV2, no nav, no game code). The compile check first. Then prove on `toolfix`: **every clean
case of each check, and each plant once** (they were proved on `adopt`; here the clean runs show the port works and
one plant each shows the checks still fail). Add the rows to `tools/method/v8_manifest.json` if the commits didn't,
and one entry to `notes/CHANGE_LEDGER.md` (what changed, could break, results with run ids). Watch every run every
few seconds; note the CPU beside timings (`tools/method/cpu_sampler.ps1`).

## 2. Budget
About 0.75 h, ~10-15 game min (builder 1's B3 check took ~15 game min with all plants; here fewer). **Hard cap 1.25 h,
18 game min; stop at 80 %** and report. A loop past 3 rounds on one item: stop and report.

## 3. Report (your last message, short)
The `toolfix` commits (ids), each check's clean PASS and plant FAIL with run ids, game minutes and CPU, what you had
to change from `adopt`'s version and why, what was NOT proved. Commit by name; messages end with
`Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
