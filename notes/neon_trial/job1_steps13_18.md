# Task: Neon Trial Job 1 — push the tower walk through steps 13-18 (staged, make it work first)

Written by the main thread (Gemini 4 Neon referee), 2026-12-04 ~22:25 IST. You are a fresh Gemini 4 Neon (high) builder child. One small job, then stop. (Job 2 — the one fresh recorded take + video — comes after you.)

## 0. Load skills FIRST, and read-only / do-not-touch rules
- **FIRST: load these skills in full before any other work** by reading each SKILL.md:
  - `D:\mine\Agentics\Skills\skills\testing-and-verification\SKILL.md`
  - `D:\mine\Agentics\Skills\skills\game-dev\SKILL.md`
  - `D:\mine\Agentics\Skills\skills\first-principles-solving\SKILL.md`
  - `D:\mine\Agentics\Skills\skills\project-memory\SKILL.md`
- **Work ONLY in** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt` (branch `adopt`). Commit there ONLY by file name (`git add <file1> <file2>` and check `git diff --cached --stat`). No push, no merge into `g16` or `main`, no other branch, no deleting files/branches without asking.
- **Read-only, never change:** `...\main`, `...\dev`, `...\nav1`, `...\rs2`, `...\toolfix`. Never run a stop / kill tool against another copy: only `adopt`'s own lane `a`, by EXACT pid (`tools/method/stop_lane.sh a --own`), excluding your own shell.
- **Do not read:** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\extras\`, `...\engine_trial\`, `...\diag_h1\`.
- **No heredocs (`<<EOF`), no `cat >>`, no `sed -i`:** use `edit_file` / `write_file`.
- **Start no other agent / subagent.** Do the work yourself.
- **The first run after ANY edit runs WITHOUT `NO_CHECK=1`.**
- **Running shell scripts on Windows:** `tools/play_walk.sh` is a bash script. Run it with Git Bash (`& "C:\Program Files\Git\bin\bash.exe" -lc "cd /d/mine/Agentics/T3_Code_Works/FindingNaresh/adopt && ..."` — check `where.exe bash` if needed, never run from `main`). Always use absolute paths.
- **Watch every run while it runs (NEVER fire and forget):** start the walk run, check its output / `appdata/live_run.log` / `walk.log` every 5-10 seconds while it runs (step, movement, errors). The moment it goes off plan or stalls, stop it at once (`tools/method/stop_lane.sh a --own`), look at the picture + log, and fix.
- **Mode: Make it work first, polish later.** Fix ONLY what BLOCKS a step from passing. No new proof work (plants, prove rows, controls) unless you change GAME code (then one plant that fails + clean pass, nothing more). Anything non-blocking (engine warnings, small looks) goes as one "parked" line in your report. Tower only; run no other puzzle's scenes.

## 1. Where things already stand (huge head start!)
The cancelled C2 run `tower_20261204_175325_21136` in `adopt` ALREADY PASSED steps 7, 8, 9, **10, 11, and 12** cleanly (0 contacts, 0 held contacts, stealth unseen, gulls flushed) and had already reached the deck in step 13 when it was cancelled!
It left:
1. Two helpful uncommitted edits in `adopt`:
   - `FindingNaresh/scripts/dev/StageV2.gd`: adds `Input.flush_buffered_events()` so staged loads of crouched points apply buffered keys before the hold snapshot.
   - `tools/live/make_tower.py` (+ regenerated `tools/live/tower.json`): moves P2's B1 stand back 1.5 m (`tw_hide('B1', -0.9, 3.3)`), clearing the two loose shells that blocked step 10.
   - Note: `tools/live/ghat.json` and `tools/live/v8untilfail.json` show CRLF line-ending-only diffs; do NOT stage or commit them.
2. An **eligible staged save point for step 13**: `tower_20261204_175325_21136/12` (verified offline with `--gate-check`: `ELIGIBLE`, 0 steps back!).

## 2. The job
Read `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\tools\live\make_tower.py` (especially steps 13-18) and `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\notes\adopt\adopt_result_C.md`.

1. **Commit the proven C2 edits cleanly first** (by file name ONLY: `FindingNaresh/scripts/dev/StageV2.gd`, `tools/live/make_tower.py`, `tools/live/tower.json`; check `git diff --cached --stat`; trailer `Co-Authored-By: Gemini 4 Neon <noreply@google.com>`). Verify `--gate-check` still says `ELIGIBLE` for `tower_20261204_175325_21136/12`.
2. **Run steps 13-18 staged from point 12** (watched every few seconds!):
   ```bash
   STAGE=1 AUTOQ=0 FROM_POINT=tower_20261204_175325_21136/12 tools/play_walk.sh tower --from "13 P1 walks to the ramp's foot and up to the deck"
   ```
   (Remember: NO `NO_CHECK=1` on the first run after edits; tests stay behind the user's windows — `play_walk.sh` handles this.)
3. **If any step (13, 14, 15, 16, 17, 18) FAILS:**
   - Look at the fail picture (`<run>/fail_<i>.png` or `FindingNaresh/_shots/test_walk_fail.png`) and `<run>/game.log` / `<run>/<i>.gamelog.txt` FIRST.
   - Fix ONLY what blocks the step. Prefer test/walk fixes (`make_tower.py` + regenerate `tower.json`) when it's a walk/waypoint/timing/crouch issue; if it's a genuine game bug (e.g. ramp too narrow, map pin broken, keeper won't leave), take a clear picture, verify whether it's a 1-line fix or needs a decision — remember changing game code invalidates earlier staged points! If a game bug needs a small fix, fix it + prove with one plant that fails + clean pass; if it's a big level/design call or takes >1 game edit, stop and report with pictures so the referee decides.
   - Resume staged from the nearest eligible point of the latest run (`FROM_POINT=<latest_run>/<i>`, verified with `--gate-check` first).
   - **Cap per step: 3 retries**, then move to a small test bench or stop and report that step with pictures and logs.
4. **When steps 13-18 ALL PASS staged (`DONE`):** STOP! Do NOT record the fresh video (Job 2 does `tools/record_walk.sh tower --fresh`).
   - Also record the measured time of each step (1-6 from `tower_20261204_171608_12344`, 7-12 from `tower_20261204_175325_21136`, 13-18 from your passing run) so Job 2 knows what to expect.
   - Check if `tools/method/cpu_sampler.ps1` or `end.json` records CPU; note CPU load beside timings.

## 3. Budget
- Estimate: ~20-40 min builder time, ~5-12 game min.
- **Hard caps: 50 min builder time, 20 game min (all games added up).** At 80% of cap (16 game min or 40 min), stop and write the report.

## 4. Report
1. Append `## Neon Job 1 (steps 13-18 staged, make it work first)` to `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\notes\adopt\adopt_result_C.md`:
   - Summary of already-passed steps 7-12 (`tower_20261204_175325_21136`, stealth resolved: unseen at step 12) + per-step PASS / FAIL table for steps 13-18 with run id, measured step seconds, what was changed (test / game), retries used.
   - Any pictures looked at (file path + what you saw).
   - Parked non-blocking items (one line each).
   - Running tally (run, game s, CPU, total game min).
   - Eligible points left.
2. Add a ledger entry to `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\notes\CHANGE_LEDGER.md` and any assumed->reality->fix lessons to `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\notes\ROUGH_NOTES.md`.
3. Commit your changes in `adopt` by file name (`git diff --cached --stat` first; trailer `Co-Authored-By: Gemini 4 Neon <noreply@google.com>`).
4. Return a short final message: last step passed, what changed, any open issues/parked items, game minutes and wall minutes used, commit hash(es).
