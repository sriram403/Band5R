# Job 5 Result: Clean Real-Input Co-op Walkthrough (`photo`) & Unbroken 1x Recorded Video

- **Working copy:** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo` (branch `g17`)
- **Commit SHA:** `e3f790c` (`photo job 5: clean real-input co-op walk (make_photo.py), photo.json & ledger`)
- **Trial play (`tools/play_walk.sh photo --fresh`):** **PASS** — 5 / 5 steps (`WALK END: DONE`, `121 s` game / `1m 55s` wall, 0 script errors, `all_match: true`, `apart: [0.004 deg, 0.021 deg]`, `facing_deg: 0.024 deg`).
- **Unbroken 25 fps take (`tools/record_walk.sh photo --fresh`):** **PASS** — 5 / 5 steps, 1 single unbroken part (`WALK END: DONE`, `121 s` game, `recorded in 00:03:24 (63% of real-time speed)`, 0 script errors, `all_match: true`, `apart: [0.015 deg, 0.066 deg]`, `facing_deg: 0.077 deg`).
- **Godot process check at exit:** 0 leftover Godot processes.

---

## 1. Video Deliverables

- **Raw unbroken recording:** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\appdata\videos\photo.mp4` (`129.88 s`, `1600x900 @ 25 fps`, H.264 + AAC 48 kHz stereo)
- **Clean trimmed puzzle video (F1 menu trimmed at `00:05.00`):** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\appdata\videos\photo_puzzle_only.mp4`
  - **Duration:** `124.88 s` (`02:05`)
  - **Streams (`ffprobe`):** Video `h264`, `1600x900`, `25 fps` (`yuv420p`) | Audio `aac`, `48000 Hz`, stereo (`mean_volume: -31.1 dB`, `max_volume: 0.0 dB` — live game audio verified in sync)

---

## 2. Beat Timestamp Table (`photo_puzzle_only.mp4`, `00:00` – `02:05`)

| Time (`MM:SS`) | Step | Beat |
|---|---|---|
| `00:00` | `01_arrive_and_zoom` | Clean split-screen arrival on foot at Bessi beach south promenade (dusk `0.4`, zero F1 menu frames) |
| `00:02`–`00:03` | `01_arrive_and_zoom` | Glance at `"BESSI BEACH PROMENADE"` signboard, stone bollards, and parked camper van in south car park |
| `00:05` | `01_arrive_and_zoom` | Phone buzz toast: Naresh's mother sends his last photo to P2 |
| `00:06`–`00:08` | `01_arrive_and_zoom` | P2 opens Phone Messages (`16%` battery, Naresh's photo thumbnail, zero toast overlap) |
| `00:09`–`00:12` | `01_arrive_and_zoom` | P2 opens Photo Zoom (`NARESH'S PHOTO`, `1.3x -> 1.9x`) inspecting clues, then returns to Messages and closes phone |
| `00:13`–`00:25` | `02_radio_stall_note` | Both players jog north along the clear promenade centerline to the Radio Chai Stall (`z = 805`) |
| `00:26`–`00:29` | `02_radio_stall_note` | P1 reads Naresh's note (`[E]`) on the warm lit counter (`"Best tea on the beach..."`) while P2 watches from the promenade, then pitches level |
| `00:30`–`00:56` | `03_walk_north_and_scout_clues` | P2 jogs north along the curved promenade centerline to the stone ledge approach (`z = 625`), framing `CameraLedge`, `StepStone`, TRUE teal kiosk, and Boat `"07"` |
| `00:56`–`01:17` | `03_walk_north_and_scout_clues` | P1 jogs north past Decoy 1 (`"ICE / SODA"`) and walks cleanly down the `z = 633` kerb-gap stone ramp onto dry sand |
| `01:21`–`01:25` | `03_walk_north_and_scout_clues` | P1 reaches TRUE teal kiosk (`"CHAI / SNACKS"`) and reads the half-buried snapped yellow `"SUNSET CHAI — FRESH TEA & BHAJJI"` signboard (`[E]`) |
| `01:26`–`01:35` | `03_walk_north_and_scout_clues` | P1 walks out to Boat `"07"`, inspects hull (`[E] Inspect boat 07` beside bold `"07"` bow & coiled blue rope), and tags it (`[T]`, `P1: that 44 m` visible to P2) |
| `01:37`–`01:39` | `04_ledge_viewfinder_and_pose` | P2 hops smoothly up `StepStone` onto `CameraLedge` (`photo_ledge`) |
| `01:40`–`01:47` | `04_ledge_viewfinder_and_pose` | P2 opens Camera Viewfinder (`16% · 4 shots`, `NARESH'S PHOTO` corner thumbnail) aligned along `photo_xf` (both pairs locked: lighthouse lamp on memorial spire + Boat `"07"` mast behind TRUE kiosk roof) while P1 walks around north side of kiosk |
| `01:48` | `05_match_snap_button_and_smoke` | P1 steps onto `naresh_photo_spot` and turns to face P2 on the ledge |
| `01:48`–`01:50` | `05_match_snap_button_and_smoke` | P2 snaps matching photo (`all_match: true`, camera flash briefly dazzles P1 `"Ow! Camera flash!"`, `"YOUR PHOTO"` \| `"NARESH'S PHOTO"` side-by-side review displays with `Battery: 12% (3 shots left)`) |
| `01:50`–`01:52` | `05_match_snap_button_and_smoke` | P2 lowers phone right before `2.0 s` stand completes -> **`CLUNK!`** invisible buried stone button clicks with clear unobstructed warm tan sand dust puff burst around P1's boots, `"CLUNK!..."` toast, battery restored `100%`, story advances to `"roses"` |
| `01:53`–`02:04` | `05_match_snap_button_and_smoke` | Both players turn east toward the sea; at `01:57` `"Out at sea, a low white bank of smoke rolls in..."` triggers and low white smoke puffs roll across the water and sand toward the dune through `02:05` |

---

## 3. Frame Grids Inspected (all checked via `read_file`)

1. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\appdata\videos\photo_grid_full.jpg` (`fps=1/5`, `5x5` full overview): Clean start/end, smooth promenade & sand movement, zero stuck frames, zero floor/sky staring, crisp split-screen readability throughout.
2. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\appdata\videos\photo_grid_01_arrive_zoom.jpg` (`00:00`–`00:15`, `1 fps`): Zero F1 menu frames at `00:00`; crisp car park sign/bollards/van glance; Messages handset (`16%`) cleanly below toast banner; Photo Zoom (`1.3x -> 1.9x`) clean.
3. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\appdata\videos\photo_grid_02_radio_note.jpg` (`00:14`–`00:33`, `1 fps`): Clean promenade sprint, Radio Chai Stall counter props & `[E] Read Naresh's note` readable, smooth level pitch after reading.
4. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\appdata\videos\photo_grid_03_clues_sand.jpg` (`01:12`–`01:40`, `1 fps`): Clean descent down `z = 633` kerb-gap stone ramp, `"SUNSET CHAI"` fallen signboard readable, Boat `"07"` bow & coiled rope clear, tag diamond visible on P2's view.
5. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\appdata\videos\photo_grid_04_ledge_climax.jpg` (`01:38`–`02:05`, `1 fps`): Clean `StepStone -> CameraLedge` climb, aligned Camera Viewfinder (`16% · 4 shots`, zero UI overlap), side-by-side `"YOUR PHOTO"` \| `"NARESH'S PHOTO"`, clear sand dust puff on `"CLUNK!"`, clear low white sea smoke rolling in toward the dune.
6. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\appdata\videos\photo_grid_05_snap_clunk_4fps.jpg` (`01:48`–`01:56`, `4 fps`): Quarter-second verification of the climax — bright flash + P1 `"Ow! Camera flash!"` dazzle + crisp side-by-side review (`12% · 3 shots left`) -> clean phone dismissal -> unobstructed warm tan sand dust puff ring bursting around P1's boots at `CLUNK!`.

---

## 4. Files Committed on `g17` (`e3f790c`)

1. `tools/live/make_photo.py`
2. `tools/live/photo.json`
3. `tools/live/photo.times.json`
4. `notes/CHANGE_LEDGER.md`

---

## 5. Parked Nits (Polish Stage)

- **Camera flash dazzle during `#8` pose snap:** Because P1 poses `4.2 m` directly facing P2's camera on `naresh_photo_spot`, P2's matching snap naturally triggers the S1 partner Flash Dazzle (`"Ow! Camera flash!"`) on P1's screen right before the `"CLUNK!"` button click. It reads as a fun co-op detail and fades smoothly in `2.0 s` without blocking any UI; if desired in polish, flash dazzle could optionally stay enabled (fun) or be skipped for the first matching snap.
- **Sequential promenade jog (~55 s total):** P2 and P1 run the `180 m` promenade leg back-to-back (`00:30`–`01:17`) because `LiveControl` executes `walk` commands sequentially; smooth and readable at `02:05` total runtime with zero idle stalling.
