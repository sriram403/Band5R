# Task: Neon Trial Job 3 — fix step 12 walk script (staged verify), then record ONE fresh end-to-end tower walk video and inspect it

Written by the main thread (Gemini 4 Neon referee), 2026-12-04 ~23:11 IST. You are a fresh Gemini 4 Neon (high) builder child. One small job, then stop.

## 0. Load skills FIRST, and read-only / do-not-touch rules
- **FIRST: load these skills in full before any other work** by reading each SKILL.md:
  - `D:\mine\Agentics\Skills\skills\testing-and-verification\SKILL.md`
  - `D:\mine\Agentics\Skills\skills\game-dev\SKILL.md`
  - `D:\mine\Agentics\Skills\skills\first-principles-solving\SKILL.md`
  - `D:\mine\Agentics\Skills\skills\project-memory\SKILL.md`
- **Work ONLY in** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt` (branch `adopt`). Commit there ONLY by file name (`git add <file1> <file2>` and check `git diff --cached --stat`). No push, no merge into `g16` or `main`, no other branch, no deleting files/branches. Do NOT stage CRLF-noise files (`ghat.json`, `v8untilfail.json`).
- **Read-only, never change:** `...\main`, `...\dev`, `...\nav1`, `...\rs2`, `...\toolfix`. Never stop/kill another copy's Godot: only `adopt`'s lane `a` (`tools/method/stop_lane.sh a --own`).
- **Do not read:** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\extras\`, `...\engine_trial\`, `...\diag_h1\`.
- **No heredocs (`<<EOF`), no `cat >>`, no `sed -i`:** use `edit_file` / `write_file`.
- **Start no other agent / subagent.** Do the work yourself.
- **Running shell scripts on Windows:** use Git Bash (`& "C:\Program Files\Git\bin\bash.exe" -lc "cd /d/mine/Agentics/T3_Code_Works/FindingNaresh/adopt && ..."`). Always use absolute paths.
- **Watch every run while it runs (NEVER fire and forget):** check progress every 10-15 seconds (`appdata/videos/tower.parts/part1.client.log`, `appdata/live_run.log`, CPU load). The moment a step fails or stalls, stop it (`tools/method/stop_lane.sh a --own`), look at the fail picture + log, and diagnose.
- **Mode: Make it work first, polish later.** Fix ONLY what blocks the fresh take from passing. No game-code edits needed (and do not touch game code unless a real blocker forces it — if one does, stop and report).

## 1. Where things stand (so close!)
Job 2 (`tower_20261204_225725_15648`, 25 fps Movie Maker fresh recording) PASSED **steps 1 through 11 cleanly** (0 alerts, 0 contacts, 0 held contacts, `sus_max 0.00`), and failed on **step 12** for two clear, pure test/walk reasons (confirmed in `test_navwalk_contact_live_walk_to_[1376.3,_27.7,_-105.3].png` and `fail_11.png`):
1. After `look(1, "expr:tw_shell_at()", 0.3)` + `tap E`, step 12 never pitches P1's head back up, so P1 walks crouched staring straight down at the grass and dips the held shell into Terrain (4 ticks).
2. From `tw_shell_stand()` in the tight pocket between the B3 chimney block and the brown `Barrel`, `nav(1, "expr:tw_throw_stand()", 0.5, 15)` squeezed right past the Barrel (8 ticks) instead of stepping out on the open left side of B3.

Read `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\tools\live\make_tower.py` (around step 12, lines 150-168) and `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\notes\adopt\adopt_result_C.md` (Neon Job 2 section).

## 2. The job
1. **Fix step 12 in `tools/live/make_tower.py`** (and run `python tools/live/make_tower.py` to regenerate `tools/live/tower.json`):
   - Right after picking up the shell (`{"do": "tap", "key": "E"}, wait(0.4)`):
     - Pitch P1's head back level before moving: `look(1, "expr:tw_throw_stand() + Vector3(0, 1.0, 0)", 0.3)` (so the held shell stays well clear of the grass and P1 looks ahead naturally).
     - Step back out of the chimney/barrel pocket onto the open left side behind B3 (still in cover!): `nav(1, "expr:tw_hide('B3', -0.9, 1.8)", 0.5, 15)` (or `tw_hide('B3', -1.8, 1.8)` if `-0.9` still clips the barrel — verify in step 2 below!).
     - Then `until("tw_at_k3()", 120), nav(1, "expr:tw_throw_stand()", 0.5, 15), call("tw_throw_gulls", "p1"), wait(1.0)`.
2. **Verify step 12-18 STAGED FIRST (~2.5 game min — NEVER jump straight into a 10-min recording without checking the fix!):**
   - Run `--gate-check` first for `tower_20261204_225725_15648/11` (step 12 start).
   - Run staged (WITHOUT `NO_CHECK=1`, watched every 10 s):
     ```bash
     STAGE=1 AUTOQ=0 FROM_POINT=tower_20261204_225725_15648/11 tools/play_walk.sh tower --from "12 P1 picks up a shell, and when it stops at the far front corner creeps ~8 m closer and throws it among the gulls"
     ```
   - Confirm step 12 PASSES with 0 contacts, 0 held contacts, gulls flushed, stealth unseen, AND steps 13-18 ALL PASS to `WALK END: DONE`!
   - If step 12 still brushes anything, inspect the picture/log, adjust the waypoint (max 2 retries), and re-verify staged.
   - Commit the verified `make_tower.py` + `tower.json` by file name (`Co-Authored-By: Gemini 4 Neon <noreply@google.com>`).
3. **Run ONE fresh end-to-end recorded take (steps 1-18):**
   ```bash
   AUTOQ=0 tools/record_walk.sh tower --fresh
   ```
   - Expected cost: ~9.6 game min (~13-15 wall min at 25 fps + ~1 min ffmpeg encode).
   - **Watch it every 10-15 seconds** (`appdata/videos/tower.parts/part1.client.log`, `appdata/live_run.log`, CPU load). If any step fails or stalls, stop it (`tools/method/stop_lane.sh a --own`), inspect picture + log, and report (do NOT burn a second full recording without referee OK if it fails late).
4. **Once `WALK END: DONE` and `appdata/videos/tower.mp4` exists:**
   - **Update step `max` limits** in `tools/live/make_tower.py` to ~3x each step's measured time from the fresh run (keep at least a 15 s floor for tiny steps) and run `python tools/live/make_tower.py` so `tower.json` stays in sync. (Do NOT rerun the walk for this.)
   - **Inspect the recorded video critically yourself** (`testing-and-verification` §4):
     - Run `ffprobe` on `appdata/videos/tower.mp4` (exact duration, resolution, fps, audio stream).
     - Create `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\appdata\videos\tower_grids\`.
     - Extract a 1 fps strip of the first 12 s (`start_strip.jpg`, `tile=4x3`) to find the exact second when the F1 developer menu closes.
     - Extract frame grids covering the **ENTIRE** video at `fps=1/10,scale=400:-1,tile=5x6` (split into 300 s chunks: `grid_1.jpg` for 0-300 s, `grid_2.jpg` for 300-600 s, `grid_3.jpg` if >600 s).
     - Extract 4 full-res key-moment stills: (a) `key_box_hide.jpg` (step 10 box-hide at B3), (b) `key_gulls.jpg` (step 12 gulls flushing), (c) `key_pin.jpg` (step 15/16 lighthouse pin on the deck), (d) `key_leave.jpg` (step 17 keeper walking off into the mist).
     - **LOOK AT EVERY GRID AND STILL WITH `read_file`!** Check critically for anything broken, floating, stuck, unreadable, dark, or ugly.
     - **Trim the F1 developer menu** from the start into `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\appdata\videos\tower_puzzle_only.mp4` (starting right after the menu closes, `-c:v libx264 -preset medium -crf 23 -pix_fmt yuv420p -c:a aac -b:a 128k -movflags +faststart`), keeping `tower.mp4` intact too. Extract frame 0 (`start_clean.jpg`) and verify with `read_file` that it opens cleanly on the road/van with no dev menu.
   - **Compute exact MM:SS step timestamps** for `tower_puzzle_only.mp4` (and `tower.mp4`), verified against the grids, plus what to judge at each part.
5. **Report & notes:**
   - Append `## Neon Job 3 (step 12 fix + fresh end-to-end recorded take)` to `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\notes\adopt\adopt_result_C.md` with:
     - Staged verify run id + fresh recorded run id, verdict, measured time per step (1-18), game min, wall min, CPU samples.
     - Video paths (`tower.mp4`, `tower_puzzle_only.mp4`), duration, trim offset, audio check, grid paths, honest visual review of every grid and still.
     - Exact MM:SS step table for the user + what to judge.
     - Any newly spotted parked items added to `adopt\notes\POLISH.md`.
   - Update `adopt\notes\CHANGE_LEDGER.md` and `adopt\notes\ROUGH_NOTES.md` (if anything new was learned).
   - Commit all changed tracked files in `adopt` by file name (`git diff --cached --stat` first; trailer `Co-Authored-By: Gemini 4 Neon <noreply@google.com>`).
   - Return a concise final report with exact paths to `tower_puzzle_only.mp4`, the grids, the MM:SS step table, honest visual findings, game min, wall min, and commit hashes.

## 3. Budget
- Estimate: ~22-30 min wall time, ~12-15 game min.
- **Hard caps: 45 min wall time, 22 game min.** At 80% of cap, stop and report.
