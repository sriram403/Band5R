# Job 5: Clean Real-Input Co-op Walkthrough (`photo`) & Unbroken 1x Recorded Video

**Working copy (ONLY edit files inside this folder — NEVER touch `main/`):**
`D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo` (branch `g17`, currently at commit `5b0f96d`).

**Model:** Gemini 4 Neon (high).
**Time / game-minute budget:** ~35–55 min wall time, <= 15 game min (trial play + staged resume fixes if any + 1 unbroken fresh 25 fps recorded take).
**Mode:** Make it work first, polish later. Clean run ONLY in the video — no intentional mistakes (all mistakes/consequences are already proved 10/10 in Job 4!).

---

## 1. Read first (exact paths in `photo`)
1. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\CLAUDE.md`
2. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\notes\TESTING_METHOD.md` (watched runs, Movie Maker recording, frame grids)
3. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\notes\photo\job1_result.md`, `job2_result.md`, `job3_result.md`, `job4_result.md`
4. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\tools\live\make_tower.py` (reference style for clean real-input walk scripts)
5. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\tools\play_walk.sh` & `tools\record_walk.sh`
6. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\FindingNaresh\scripts\dev\PlayTest.gd` (check walk helpers, `pad_walk_to`, `walk_to`, `look_at_point`, etc.)
7. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\notes\ROUGH_NOTES.md` (last 10 entries — especially Neon Job 1–3 walk lessons: real inputs, pitch level after ground look, centerline waypoints, watch every run!)

---

## 2. Clean Co-op Walkthrough Plan (`tools/live/make_photo.py` -> `tools/live/photo.json`)

**Players:** Split-screen (`boot._on_joy_changed(0, true)` in setup), P1 = Keyboard + Mouse (scout + stand-in), P2 = Gamepad 0 (photo holder + photographer).
**Real inputs only:** NO teleports after `Puzzles -> The photo`! Every move between car park, radio stall, true kiosk, Boat `"07"`, stone ledge, and `naresh_photo_spot` is walked with real keys / pad sticks (`walk` commands with clean waypoints round stalls/kerbs/kiosks so nobody scrapes or stalls!).

### Steps (target ~2.5–3.5 minutes of crisp, readable normal-speed play):
1. **`01_arrive_and_zoom`** (`tspeed: 1`):
   - `Puzzles -> The photo` (drops both side-by-side on foot at `bessi_arrival` beside parked van in south car park, dusk `0.4`).
   - Brief look at car park / `"BESSI BEACH PROMENADE"` sign, then turn north up the promenade and wait for `boot.story.flags.has("photo_sent")` (`max: 12.0`).
   - P2 opens phone (`pad_tap RIGHT`), waits `1.5 s` so viewer sees Naresh's photo in Messages (`16%`), presses `X` (`pad_tap X`) to open Photo Zoom, zooms in (`pad_tap RB` x3) to inspect clues (`1.5 s`), presses `X` back to Messages, presses `D-Right` to close phone.
2. **`02_radio_stall_note`** (`tspeed: 2` walk, `1` read — or keep `1` if short):
   - Both players walk north along the promenade to `radio_stall` (`z = 805`).
   - P1 aims at Naresh's note on the counter (wait `0.3 s` after look so interact ray updates!), taps `E` to read it, pauses `2.5 s` so viewer can read the note, then pitches level looking north along the promenade.
3. **`03_walk_north_and_scout_clues`** (`tspeed: 2` walk leg):
   - P2 walks north along the promenade straight toward the stone ledge area (`z ≈ 625`, clean promenade centerline waypoints clear of stalls and kerb).
   - P1 walks north past Decoy 1 (`"ICE / SODA"`), steps down onto the sand cleanly via a promenade kerb ramp (`KERB_GAPS` — no jumping needed!), approaches the **TRUE teal kiosk (`"CHAI / SNACKS"`)** fallen signboard (`SUNSET CHAI`), looks at it (`0.3 s` settle), taps `E` to read (`1.8 s`), pitches level, then walks out to **Boat `"07"`** (`mast_boat`), looks at the hull (`0.3 s` settle), taps `E` to inspect (`1.8 s`), tags it (`T`), and pitches level.
4. **`04_ledge_viewfinder_and_pose`** (`tspeed: 1`):
   - P2 walks smoothly up the **step stone** onto **`photo_ledge`** (verify exact Y >= `ledge_top_y - 0.15` — jump `A` onto step/ledge only if needed, prefer walking up the step stone!), opens phone (`pad_tap RIGHT`), switches to **Camera Viewfinder** (`pad_axis LT 1.0` -> wait `0.2 s` -> `pad_axis LT 0.0`, or check exact `just_pressed("zoom")` trigger on pad!), and aims along `photo_xf` so BOTH alignment pairs (`memorial_spire + lighthouse_lamp` AND `kiosk + mast_top`) line up crisply inside the viewfinder with `NARESH'S PHOTO` corner thumbnail visible!
   - Meanwhile (or right after P2 is perched on the ledge), P1 walks smoothly back from Boat `"07"` onto **`naresh_photo_spot`** (arriving cleanly within `1.0 m` of `naresh_photo_spot`) and turns to face P2 on the ledge!
5. **`05_match_snap_button_and_smoke`** (`tspeed: 1`):
   - Right as P1 settles still on `naresh_photo_spot` (within the first `~0.8 s`, BEFORE the 2.0 s buried button fires, so P2's camera snap captures the exact live match with P1 posed in frame and battery drops `16% -> 12%`!):
     - P2 snaps the matching photo (`pad_tap X`) -> flash fires, `"YOUR PHOTO"` | `"NARESH'S PHOTO"` side-by-side review displays cleanly!
   - Hold still so P1 completes the **`2.0 s`** stand on `naresh_photo_spot` -> **`CLUNK!`** invisible buried stone button clicks (`button_clicked == true`, `photo_spot == true`, sand dust puff burst around P1's boots, `"CLUNK! ..."` toast, battery restored `100%`, story advances to `"roses"`!).
   - P2 closes phone (`pad_tap RIGHT`) after ~2.5 s of showing the side-by-side match, both players turn east toward the sea and wait (`until roses.phase in ["smoke", "rising"]`, `max: 12.0`), then watch `3.5 s` of the low white smoke rolling in off the sea toward the dune!
   - Final expectations: `photo_spot == true`, `button_clicked == true`, `story == "roses"`, `roses.phase in ["smoke", "rising", "up"]`, `p2.photo_gallery.size() >= 1`, `0` script errors!

---

## 3. Execution, Recording & Mandatory Visual Verification
1. **Write `tools/live/make_photo.py`** (and any minimal read-only walk helper in `PlayTest.gd` ONLY if needed — prefer existing helpers!). Keep `make_photo.py` generating `tools/live/photo.json`.
2. **Trial run first:** run `tools/play_walk.sh photo --fresh` (watched every few seconds! If a step fails, fix and resume from the failed step — never fire-and-forget!). Verify `WALK END: DONE` with 0 script errors.
3. **Unbroken fresh 25 fps recorded take:** once `play_walk.sh` passes clean end to end, run:
   `tools/record_walk.sh photo --fresh`
   Watch it while it runs! Confirm `WALK END: DONE` and `appdata/videos/photo.mp4` exists with audio.
4. **Trim the opening F1 dev menu:** inspect the first 10 seconds of `appdata/videos/photo.mp4` (`ffmpeg` 1 fps frames), find the exact timestamp right after the F1 dev menu closes cleanly on Bessi beach, and trim to `appdata/videos/photo_puzzle_only.mp4` (re-encoded cleanly with audio in sync, verify duration & `ffprobe` streams).
5. **Inspect EVERY moment of `photo_puzzle_only.mp4` with frame grids (`ffmpeg` + `read_file`):**
   - Full overview grid (`fps=1/5` or `1/6`, e.g. `appdata/videos/photo_grid_full.jpg`) showing the entire video start to finish.
   - Close-up grids / stills of key beats: (a) arrival + phone zoom, (b) radio stall + Naresh's note, (c) sand signboard + Boat `"07"`, (d) P2 on stone ledge viewfinder + side-by-side match snap, (e) buried stone button sand puff + `"CLUNK!"`, (f) white sea smoke rolling in!
   - **Check critically for:** smooth walking (no wall scraping, no jumping glitches, no staring at the floor/sky), clear split-screen readability, zero UI overlap, clear sand puff, clear sea smoke, audio present, clean start/end! If anything looks broken or awkward in the video, fix and re-record cleanly!
6. **Commit & Report:**
   - Check zero leftover Godot processes (`Get-Process -Name "*godot*"`).
   - Commit `tools/live/make_photo.py`, `tools/live/photo.json` (and any touched test helper / ledger update) on branch `g17` in `../photo` by exact file name (`git add -- <files>`). Never push, never merge into `main/`.
   - Write `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\notes\photo\job5_result.md` with: commit SHA, video file paths + duration, exact `MM:SS` timestamp table for every beat of `photo_puzzle_only.mp4`, frame grid paths + visual review notes, and any parked nits.
