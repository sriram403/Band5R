# Task: Neon Trial Job 2 — retire 2 old patrol checks, record ONE fresh end-to-end tower walk video, and inspect it

Written by the main thread (Gemini 4 Neon referee), 2026-12-04 ~22:50 IST. You are a fresh Gemini 4 Neon (high) builder child. One small job, then stop.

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
- **Mode: Make it work first, polish later.** Fix ONLY what blocks the fresh take from passing. Do not change game code unless a true blocker appears (if a game bug blocks the fresh take, stop and report with pictures + log).

## 1. Where things stand
Job 1 (commits `9b1c51f`, `62f7e47`) pushed the entire 18-step tower walk to `WALK END: DONE` across staged runs (~9.6 game min total estimated for a fresh run). The user also approved **Option A** (2026-12-04 22:25 IST): retire the 2 old patrol checks in `prove_cw.py` that can no longer fail.

Read `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\notes\adopt\adopt_result_C.md` (Neon Job 1 section) and `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\tools\method\prove_cw.py` lines 135-175.

## 2. The job
1. **Retire the 2 old patrol checks (user OK = A, 2026-12-04 22:25 IST):**
   - In `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\tools\method\prove_cw.py`, remove the 2 unreachable `cw_navround` rows (`"nav_round_wide"` and `"keeper_no_lastbit"` on lines 149-150) and leave a one-line comment noting they were retired with the user's OK (2026-12-04). **KEEP `"keeper_no_lastbit@lastbit"` (line 154) and do NOT touch `Plant.gd` or `Creature.gd`!**
   - Add a short entry to `adopt\notes\CHANGE_LEDGER.md` and commit `prove_cw.py` + `CHANGE_LEDGER.md` by file name (`Co-Authored-By: Gemini 4 Neon <noreply@google.com>`).
2. **Run ONE fresh end-to-end recorded take (steps 1-18):**
   ```bash
   AUTOQ=0 tools/record_walk.sh tower --fresh
   ```
   - Expected cost: ~9.6 game min (~11-15 wall min at 25 fps Movie Maker + ~1 min ffmpeg encode).
   - Run it in the background (or monitor loop) and **watch it every 10-15 seconds** (current step, PASS lines, errors, CPU load).
   - **If it fails on any step:**
     - Inspect `<run>/fail_<i>.png` (or `FindingNaresh/_shots/test_walk_fail.png`) and `<run>/game.log` / `<run>/<i>.gamelog.txt` FIRST.
     - If it is a small test/walk/25fps-timing fix, fix ONLY that blocker, commit by file name, and run at most **1 fresh retry** (`AUTOQ=0 tools/record_walk.sh tower --fresh`).
     - If the retry also fails, OR if it's a game-code bug, STOP and report with pictures and logs.
3. **Once `WALK END: DONE` and `appdata/videos/tower.mp4` exists:**
   - **Update step `max` limits** in `tools/live/make_tower.py` to ~3x each step's measured time from the fresh run (keep at least 15 s floor for tiny steps) and run `python tools/live/make_tower.py` so `tower.json` stays in sync. (Do NOT rerun the walk for this.)
   - **Inspect the recorded video critically yourself** (`testing-and-verification` §4):
     - Run `ffprobe` to get exact duration, resolution, fps, audio stream.
     - Create `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\appdata\videos\tower_grids\`.
     - Extract a 1 fps strip of the first 12 s (`start_strip.jpg`, `tile=4x3`) to see the exact second when the F1 developer menu closes.
     - Extract frame grids covering the **ENTIRE** video at `fps=1/10,scale=400:-1,tile=5x6` (split into 300 s chunks: `grid_1.jpg` for 0-300 s, `grid_2.jpg` for 300-600 s, `grid_3.jpg` if >600 s — every single 10-second slice of the video must appear!).
     - Also extract close-up stills (single full-res frames) of 4 key moments: (a) box-hide at B3 (step 10), (b) gulls flushing (step 12), (c) lighthouse pin on the deck (step 15/16), (d) keeper walking off into the mist (step 17).
     - **LOOK AT EVERY GRID AND STILL WITH `read_file`!** Check critically for anything broken, floating, stuck, unreadable, dark, or ugly.
     - **Trim the F1 developer menu** from the start into `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\appdata\videos\tower_puzzle_only.mp4` (using exact seconds where the menu disappears, `-c:v libx264 -preset medium -crf 23 -pix_fmt yuv420p -c:a aac -b:a 128k -movflags +faststart`), keeping `tower.mp4` intact too. Verify frame 0 of `tower_puzzle_only.mp4` (`start_clean.jpg`) with `read_file` so the user's video starts cleanly on the van/road with no dev menu!
   - **Compute exact MM:SS step timestamps** for `tower_puzzle_only.mp4` (and `tower.mp4`) using the video's actual timeline (verified against the grids!), plus what to judge at each part.
   - **Log parked items** in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\notes\POLISH.md` (read its tail first; add a short "Parked errors (tower walk, Neon trial)" list including Job 1's parked items + any visual/cosmetic quirks you spotted in the video).
4. **Report:**
   - Append `## Neon Job 2 (fresh end-to-end recorded take)` to `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\notes\adopt\adopt_result_C.md` with:
     - Fresh run id, verdict, measured time per step (1-18), total game s / wall s, CPU samples.
     - Video paths (`tower.mp4` and `tower_puzzle_only.mp4`), duration, trim offset, audio check, grid paths, honest visual review of every grid and key frame.
     - Step-by-step MM:SS timestamp table for the user.
     - Retired patrol checks, parked items, commits.
   - Update `adopt\notes\CHANGE_LEDGER.md` and `adopt\notes\ROUGH_NOTES.md` (if anything new was learned).
   - Commit changed tracked files in `adopt` by file name (`git diff --cached --stat` first; trailer `Co-Authored-By: Gemini 4 Neon <noreply@google.com>`).
   - Return a concise final report with exact paths to `tower_puzzle_only.mp4`, the grids, the MM:SS step table, honest visual findings, game min, wall min, and commit hashes.

## 3. Budget
- Estimate: ~20-35 min wall time, ~10-15 game min.
- **Hard caps: 50 min wall time, 25 game min.** At 80% of cap, stop and report.
