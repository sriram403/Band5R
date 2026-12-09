# Job 4 Result — Puzzle #9 ("The Five Roses"): Clean Co-op Walkthrough & Unbroken 25 fps Video

**Branch:** `g18-neon` (inside `D:\mine\Agentics\T3_Code_Works\FindingNaresh\roses_neon`)
**Commit:** `a0508b2` on `g18-neon` (`Co-Authored-By: Gemini 4 Neon <noreply@google.com>`)

## 1. Deliverables & Verification
- **Walkthrough script & plan:**
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\roses_neon\tools\live\make_roses.py`
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\roses_neon\tools\live\roses.json`
  - Clean split-screen co-op run ONLY (zero intentional mistakes, zero teleports after `F1 -> Puzzles -> The Five Roses`; P1 = Keyboard + Mouse, P2 = Gamepad 0).
- **Real-game bug caught & fixed during watched trial run (`FindingNaresh/scripts/world/Evidence.gd`):**
  - Trial run 1 (`roses_20261209_204044_19752`) revealed that `camp_root.visible = false` hid camp meshes before `phase == "done"`, **but left `StaticBody3D` camp colliders enabled right on top of the `star` floor pressure seal** (`stuck_2_P1.png`: P1 blocked by invisible `Evidence_notebook` / `Evidence_spare`).
  - Trial run 2 (`roses_20261209_204334_7788`) also showed flat floor item `Evidence_bag` blocking Naresh when walking from the crimson bowl to `PackDuffel` (`stuck_3_Naresh.png`).
  - Fix in `Evidence.gd`: `_set_camp_visible(show)` disables all camp `CollisionShape3D`s while hidden and re-enables them when `camp_root.visible` flips true; flat floor items (`bag`, `notebook`) use `collision_layer = 4` (interactable raycast, non-blocking).
  - Re-verified `tools/run_test.sh roses9_world`: **5/5 PASS, 0 failures** (`9.4 s`).
- **Trial run (`tools/play_walk.sh roses --fresh`):** `WALK END: DONE` in `117 s` (`roses_20261209_204628_17264`), 0 script errors, 0 sidesteps.
- **Unbroken fresh 25 fps take (`tools/record_walk.sh roses --fresh`):**
  - `PART 1` (`roses_20261209_204949_18920`), 5/5 steps PASS, `WALK END: DONE`, 0 joins, 0 script errors, `3103` frames (`124.160 s` raw `appdata/videos/roses.mp4`).
- **Trimmed puzzle-only video (`roses_puzzle_only.mp4`):**
  - Exact path: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\roses_neon\appdata\videos\roses_puzzle_only.mp4`
  - Trimmed cleanly at `5.52 s` (exact frame after F1 dev menu closes on east dune steps; verified via 0.1 s intro frame strip).
  - `ffprobe` confirmation:
    - Duration: **`118.640 s` (`01:58.6`)**, size `19,959,849` bytes (`19.04 MiB`)
    - Video stream: `h264`, `1600x900`, `25/1 fps`, `yuv420p`, `+faststart`
    - Audio stream: `aac`, `48000 Hz`, `2 ch` (stereo), cleanly synced

## 2. Timestamp Table (`roses_puzzle_only.mp4`, `MM:SS`)

| Time | Beat |
|---|---|
| `00:00` | Arrival on east dune steps (F1 menu trimmed cleanly); white sea-smoke starts rolling in off the sea |
| `00:05` | P1 walks around north stone cheek to DriftwoodPost & reads Naresh's entrance note (`"Five stops on our road here..."`) |
| `00:09` | Five towering dark-stone & crimson roses rise out of the billowing white sea-smoke on both split-screen halves |
| `00:16` | All 5 roses standing tall in height-stratified swirling mist (`roses.phase == 'up'`) |
| `00:22` | P1 arrives at sand-crusted `ramp` stele (slot 0) and holds `E` to brush coastal dune sand off |
| `00:25` | Pure-stone broken-bridge + angled launch ramp + jump-arc carving uncovered (zero text labels) |
| `00:34` | P2 arrives at sand-crusted `wave` stele (slot 3) and holds `X` to brush sand off (`Brushing sand... 47% -> 100%`) |
| `00:44` | Mist Relay #1: P1 stands on `windmill` floor seal (slot 2) & taps `E` — Rose 1 blooms & crimson channel glows; P1 holds seal |
| `00:49` | Mist Relay #2: P2 stands on `water` floor seal (slot 4) & taps `X` — Rose 2 blooms & locks Rose 1 permanently |
| `00:53` | P1 steps off locked Rose 1 and presses `Q` to whistle across the mist (`Partner whistled — behind you (22 m)` on P2 HUD) |
| `00:58` | Mist Relay #3: P1 wakes `ramp` (slot 0) — locks Rose 2 |
| `01:03` | Mist Relay #4: P2 wakes `wave` (slot 3) — locks Rose 3 |
| `01:07` | Mist Relay #5: P1 wakes `star` (slot 1) — all 5 roses lock; P1 & P2 step back toward plaza center |
| `01:09–01:15` | 5th rose lowers plinth & stem flush and unfolds into ONE sky-open crimson rose bowl with Naresh sitting cross-legged in lantern light |
| `01:21` | P1 meets Naresh at the crimson bowl (`"You came! He said you would."`); Naresh walks off to `PackDuffel` to pack up |
| `01:25` | P1 inspects `Evidence_camera` (connected tripod + blinking red 10 s self-timer) |
| `01:29` | P1 inspects `Evidence_spare` (rolled green spare sleeping bag in translucent plastic + `"NEW Rs 1499"` shop price tag) |
| `01:33` | P1 inspects `Evidence_notebook` (`"~~I~~ we got to Bessi today..."`); Naresh finishes packing (`"All packed! He says he'll catch us up."`) |
| `01:39` | P1 opens Phone -> Camera viewfinder framing Naresh and snaps a photo (`E`) |
| `01:41` | Naresh leans aside with outstretched arm (`"Get both of us!"`) clearly visible on both split-screen views |
| `01:52–01:58` | P1 & P2 walk out to the east dune steps and look down the cleared sandy footprint trail toward Bessi beach (clean ending) |

## 3. Contact-Sheet Frame Grids & Honest Visual Review

All 5 contact sheets were generated from `roses_puzzle_only.mp4` and inspected directly via `read_file`:
- `D:\mine\Agentics\T3_Code_Works\FindingNaresh\roses_neon\appdata\videos\roses_grid_full.jpg` (5×6 full overview, 1 frame every 4 s)
- `D:\mine\Agentics\T3_Code_Works\FindingNaresh\roses_neon\appdata\videos\roses_grid_1_intro_rise.jpg` (3×3 detail, `0:00–0:24`: entrance note + sea-smoke & 5 roses rising)
- `D:\mine\Agentics\T3_Code_Works\FindingNaresh\roses_neon\appdata\videos\roses_grid_2_brush_relay.jpg` (3×3 detail, `0:24–1:06`: sand brushing + Mist Relay leapfrog + whistle)
- `D:\mine\Agentics\T3_Code_Works\FindingNaresh\roses_neon\appdata\videos\roses_grid_3_bowl_camp.jpg` (3×3 detail, `1:06–1:38`: 5th rose crimson bowl reveal + meeting Naresh + camp inspection)
- `D:\mine\Agentics\T3_Code_Works\FindingNaresh\roses_neon\appdata\videos\roses_grid_4_pose_prints.jpg` (3×3 detail, `1:38–1:58.6`: camera viewfinder + `"Get both of us!"` pose + cleared footprint trail)

### Honest Visual Critique
- **Strengths:**
  - Zero F1 dev-menu frames leak into `roses_puzzle_only.mp4`; clean opening on east dune steps and clean ending looking down the cleared sandy footprint corridor.
  - Tower-scale dark-stone stems & deep crimson blooms rising out of billowing height-stratified white sea-smoke read unmistakably on both split-screen halves.
  - Pure-stone relief carvings (especially the uncovered broken-bridge + angled ramp + jump-arc relief and wave mid-brush progress `"47%"`) are bold, crisp, and text-free.
  - Glowing crimson floor channels, central compass medallion, and `Partner whistled — behind you (22 m)` callout read cleanly at split-screen resolution.
  - 5th rose lowers flush into ONE continuous sky-open crimson rose bowl with Naresh sitting cross-legged; camp props (connected tripod + red timer lamp, translucent plastic spare bag with crisp `"NEW Rs 1499"` tag, open notebook with red strike-through `"I"`) are cleanly framed and unobstructed while Naresh packs off to the side.
  - `"Get both of us!"` lean & outstretched arm pose reads unmistakably on BOTH P1's front view and P2's side view right after P1 lowers the phone.
- **Parked polish nits noticed while inspecting:**
  1. At `01:25` (`roses_grid_3_bowl_camp.jpg` cell 6), when Naresh arrives at `PackDuffel` via `nz.command(p, "go", null, pack_spot)`, `Naresh.gd`'s generic `GO` arrival triggers his `"Here?"` line before `"All packed!"` — harmless, worth suppressing for autonomous packing during polish.
  2. At `01:39` (`roses_grid_4_pose_prints.jpg` cell 1), the notebook inspection toast (`8.0 s` duration) is still visible at the top of P1's phone camera viewfinder for ~0.5 s right before clearing cleanly on snap (does not obscure Naresh or viewfinder controls).
