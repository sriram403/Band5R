# Task: Neon Trial Job 4 — record ONE clean fresh end-to-end tower walk video, inspect all frames, trim dev menu, and finish

Written by the main thread (Gemini 4 Neon referee), 2026-12-04 ~23:40 IST. You are a fresh Gemini 4 Neon (high) builder child. One focused job, then stop.

## 0. Load skills FIRST, and read-only / do-not-touch rules
- **FIRST: load these skills in full before any other work** by reading each SKILL.md:
  - `D:\mine\Agentics\Skills\skills\testing-and-verification\SKILL.md`
  - `D:\mine\Agentics\Skills\skills\game-dev\SKILL.md`
  - `D:\mine\Agentics\Skills\skills\first-principles-solving\SKILL.md`
  - `D:\mine\Agentics\Skills\skills\project-memory\SKILL.md`
- **Work ONLY in** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt` (branch `adopt`, head `3deddb9`). Commit there ONLY by file name (`git add <file1> <file2>` and check `git diff --cached --stat`). No push, no merge into `g16` or `main`, no other branch, no deleting files/branches. Do NOT stage CRLF-noise files (`ghat.json`, `v8untilfail.json`).
- **Read-only, never change:** `...\main`, `...\dev`, `...\nav1`, `...\rs2`, `...\toolfix`. Never stop/kill another copy's Godot: only `adopt`'s lane `a` (`tools/method/stop_lane.sh a --own`).
- **Do not read:** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\extras\`, `...\engine_trial\`, `...\diag_h1\`.
- **No heredocs (`<<EOF`), no `cat >>`, no `sed -i`:** use `edit_file` / `write_file`.
- **Start no other agent / subagent.** Do the work yourself.
- **Running shell scripts on Windows:** use Git Bash (`& "C:\Program Files\Git\bin\bash.exe" -lc "cd /d/mine/Agentics/T3_Code_Works/FindingNaresh/adopt && ..."`). Always use absolute paths.
- **Watch every run while it runs (NEVER fire and forget):** check progress every 10-15 seconds (`appdata/videos/tower.parts/part1.client.log`, `appdata/live_run.log`, CPU load). The moment any step fails or stalls, stop it at once (`tools/method/stop_lane.sh a --own`), inspect the fail picture + log, and diagnose.

## 1. Where things stand (everything verified, ready to record!)
Every single step 1-18 has now been verified cleanly on `adopt` (`HEAD` `3deddb9`), with 0 game-code changes:
- Steps 1-11 passed fresh at 25 fps in Job 2 (`tower_20261204_225725_15648`), and Job 3 fixed the `tw_box_up` 180-deg turn snap in step 9 (`2552af8`, verified passing in `tower_20261204_233320_20592`).
- Steps 11-18 passed cleanly in Job 3 (`tower_20261204_231839_8568`, `WALK END: DONE`, 0 contacts, 0 held contacts, gulls flushed, unseen, 0.0 m pin error, both back in van).

Read `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\notes\adopt\adopt_result_C.md` (tail: Neon Job 3 section) before starting.

## 2. The job
1. **Run ONE fresh end-to-end recorded take (steps 1-18):**
   ```bash
   AUTOQ=0 tools/record_walk.sh tower --fresh
   ```
   - Expected duration: ~9.6-10 game min (~13-16 wall min at 25 fps Movie Maker + ~1 min ffmpeg encode).
   - **Watch it every 15 seconds** (current step, PASS lines, any `[carry] ... snagged` or `FAIL`, CPU load).
   - **If it fails on any step:**
     - Stop lane `a` (`tools/method/stop_lane.sh a --own`), read the fail picture (`fail_<i>.png` / `_shots/test_walk_fail.png`) and `game.log` / `<i>.gamelog.txt`.
     - If it is a small obvious test/walk fix (NOT game code), fix ONLY that blocker, commit by file name, verify that step staged if quick, and stop/report if budget would pass 80% (do NOT burn a second full recording past 80% budget).
     - If it is a game bug or unclear, stop and report with pictures and logs.
2. **Once `WALK END: DONE` and `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\appdata\videos\tower.mp4` exists:**
   - **Update step `max` limits** in `tools/live/make_tower.py` to ~3x each step's measured game-time from this fresh run (floor of 15 s for tiny 1-4 s steps; keep step names and actions unchanged!) and run `python tools/live/make_tower.py` so `tower.json` matches. (Do NOT re-run the walk for this.)
   - **Inspect the recorded video critically yourself** (`testing-and-verification` §4):
     - Run `ffprobe` on `appdata/videos/tower.mp4` to confirm duration, resolution (`1600x900`), fps (`25`), and audio stream.
     - Create / clean `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\appdata\videos\tower_grids\` (only write new images there; don't delete unrelated files).
     - Extract a 1 fps strip of the first 12 s (`start_strip.jpg`, `tile=4x3`) to see the exact second when the F1 developer menu closes.
     - Extract frame grids covering the **ENTIRE** video at `fps=1/10,scale=400:-1,tile=5x6` (300 s per grid: `grid_1.jpg` for 0-300 s, `grid_2.jpg` for 300-600 s, `grid_3.jpg` if >600 s — every single 10-second slice of the whole video must be visible!).
     - Extract 4 full-res key-moment stills from the video:
       - `key_box_hide.jpg` (step 10: P2 under the box at B3 as keeper passes)
       - `key_gulls.jpg` (step 12: P1 throwing shell / gulls flushing)
       - `key_pin.jpg` (step 15/16: deck binoculars & lighthouse pin on map)
       - `key_leave.jpg` (step 17: keeper walking off into the mist)
     - **LOOK AT EVERY GRID AND KEY STILL WITH `read_file`!** Check critically for anything broken, stuck, floating, dark, unreadable, or clipped.
     - **Produce the clean menu-trimmed video** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\appdata\videos\tower_puzzle_only.mp4` starting right after the F1 developer menu closes (`-ss <exact_s> -i tower.mp4 -c:v libx264 -preset medium -crf 23 -pix_fmt yuv420p -c:a aac -b:a 128k -movflags +faststart`), keeping `tower.mp4` intact too. Extract frame 0 (`start_clean.jpg`) and verify with `read_file` that it opens cleanly on the van/road with no dev menu!
     - **Compute exact MM:SS step timestamps** for `tower_puzzle_only.mp4` (and note the trim offset from `tower.mp4`), verified against the frame grids, plus a plain-words "what to judge" note for each part of the video.
3. **Report & notes:**
   - Append `## Neon Job 4 (fresh end-to-end recorded take: DONE)` to `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\notes\adopt\adopt_result_C.md`:
     - Fresh run id, `WALK END: DONE`, measured time per step (1-18), total game s / wall s, recording speed %, CPU samples.
     - Video paths (`tower.mp4`, `tower_puzzle_only.mp4`), duration, trim offset, audio check, all grid & key-still paths, honest visual review of every grid and still.
     - Step-by-step MM:SS timestamp table for `tower_puzzle_only.mp4`.
     - Any newly spotted cosmetic/non-blocking items appended to `adopt\notes\POLISH.md`.
   - Update `adopt\notes\CHANGE_LEDGER.md` (the 3x `max` update + fresh recorded proof) and `adopt\notes\ROUGH_NOTES.md` (if anything new was learned).
   - Commit all changed tracked files in `adopt` by file name (`git diff --cached --stat` first; trailer `Co-Authored-By: Gemini 4 Neon <noreply@google.com>`).
   - Return a concise final report with exact paths to `tower_puzzle_only.mp4`, `tower.mp4`, all grids & stills, the MM:SS step table, honest visual findings, game min, wall min, and commit hash(es).

## 3. Budget
- Estimate: ~20-28 min wall time, ~10-12 game min.
- **Hard caps: 45 min wall time, 20 game min.** At 80% of cap, stop and report.
