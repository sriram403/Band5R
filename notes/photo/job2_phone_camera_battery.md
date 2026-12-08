# Job 2: Clean Naresh Photo Capture, Phone UI Overhaul, Camera Viewfinder, Photo Zoom, Side-by-Side Review, Gallery & Battery/Van Charger

**Working copy (ONLY edit files inside this folder — NEVER touch `main/`):**
`D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo` (branch `g17`, currently at commit `fd65eff`).

**Model:** Gemini 4 Neon (high).
**Time / game-minute budget:** ~35–55 min wall time, <= 6 game min (compile check + one watched split-screen live run inspecting every phone UI mode, photo zoom, side-by-side snap, battery drain to 0%, and 10 s van recharge).
**Mode:** Make it work first, polish later — fix anything that blocks UI readability, camera capture, battery drain/charging, or controls; park minor cosmetic nits in `notes/photo/job2_result.md`.

---

## 1. Read first (exact paths in `photo`)
1. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\CLAUDE.md`
2. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\notes\photo\job1_result.md` (what Job 1 built and exact POIs)
3. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\FindingNaresh\scripts\world\Bessi.gd`
4. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\FindingNaresh\scripts\core\PhotoCamera.gd`
5. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\FindingNaresh\scripts\ui\PhonePanel.gd`
6. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\FindingNaresh\scripts\ui\PlayerHUD.gd`
7. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\FindingNaresh\scripts\player\PlayerRig.gd` (phone_open, interact, walk speed, binoculars)
8. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\FindingNaresh\scripts\core\InputDevice.gd`
9. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\FindingNaresh\scripts\vehicle\Camper.gd` (cab/dashboard interactables)
10. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\FindingNaresh\scripts\core\SaveGame.gd` & `Sfx.gd`

---

## 2. What Job 2 builds (and what stays for Job 3)

**IN SCOPE for Job 2:**
- Un-photobombed Naresh photo capture
- Split-screen Phone UI overlap fix
- Slow walk while looking at phone
- Zoomable Naresh photo view (1x–3x)
- Live Phone Camera Viewfinder (with corner thumbnail of Naresh's photo + battery bar)
- Real photo snapping (`PhotoCamera.take`) + flash pulse + side-by-side review ("YOUR PHOTO" vs "NARESH'S PHOTO", pure visual — zero directional text hints!)
- Recent photo gallery (last 6 snaps)
- Phone battery drain (starts at 16% = 4 snaps during `#8`) -> 0% dead screen -> 10 s van dashboard recharge (restores to 20% = 5 snaps)
- Save/load persistence of `phone_battery`
- Audio cues (shutter click, dead-battery beep, charger plug-in click)

**NOT IN SCOPE for Job 2 (leave for Job 3):**
- The invisible buried stone button under `naresh_photo_spot` (2 s click + sand puff -> raises Five Roses)
- Puzzle completion / alignment scoring on match
- Camera flash dazzle effect on partner / Naresh pose / creature attention lure
Keep existing `Bessi._photo_story` compiling cleanly (you may add a clean `Bessi.on_camera_snap(p, tex)` hook stub that Job 3 will wire up!).

---

## 3. Exact specifications

### A. Clean, un-photobombed Naresh photo capture (`Bessi._take_photo`)
- Before calling `PhotoCamera.take(...)` in `Bessi._take_photo`:
  - Record and temporarily set `.visible = false` on `boot.camper` (if present), every `PlayerRig` in group `"player"`, and any active `TagMarker` / world tag nodes.
  - Place `PhotoNaresh` at `naresh_photo_spot` facing the camera (already done in Job 1).
  - Await `PhotoCamera.take(...)` (using `photo_xf` from `photo_ledge` eye height, `640x480`, `PHOTO_FOV`).
  - Immediately restore every hidden node's original `.visible` state and `queue_free()` `PhotoNaresh` (even if `take()` returns null headless!).
- Verify even if the van or P1 is parked/standing right in front of `photo_spot`, `st.photo_texture` contains ZERO van and ZERO players!

### B. Fix split-screen Phone UI overlap (`PhonePanel.gd` + `PlayerHUD.gd`)
- Tested at `1600x900` split-screen (`800x900` per player) AND solo (`1600x900`).
- Fix the overlap seen in baseline `test_live_photo_02_phone.png`:
  - Place the handset cleanly in the lower-right / right region starting BELOW the top notification banner (`_note` ends around `y ≈ 180` — start `_phone.position.y >= 195` or size `_phone` cleanly so `_phone` NEVER overlaps `_note`, `_objective`, `_badge`, or `_hint`!).
  - While `player.phone_open` is true, hide the center-screen world interaction prompt (`_prompt.visible = false` unless charging at the van, or position cleanly) so `[X] Take the map off P1` never bleeds behind/across the phone glass.

### C. Slow walking while phone is open (`PlayerRig.gd`)
- While `player.phone_open` is true on foot, cap movement speed to `CROUCH` (no sprinting), so reading the phone / framing the camera feels grounded and naturally lets the partner scout faster.

### D. Phone modes, controls, photo zoom, camera viewfinder, side-by-side review & gallery
Use existing `InputDevice` actions while `player.phone_open` is true (never bind `TAB` — `TAB` switches solo player!):
- **`phone` (`P` / `D-Right`)**: open / close phone (existing). Opening/closing closes sub-modes cleanly.
- **`zoom` (`RMB` / `LT`, `just_pressed` while `phone_open`)**: cycle modes:
  - During `#8` (`story.current()["id"] == "photo"` and not `photo_spot`):
    - **P2 (index 1):** `Messages -> Camera -> Gallery` (skip `Gallery` if empty).
    - **P1 (index 0):** `Messages` only (small footer note `"P2 has the camera"` until `#8` is solved; once `photo_spot` flag is set, BOTH P1 and P2 can use `Camera` and `Gallery` per Gate 2 Q1 = A!).
- **Mode 1: Messages (default):**
  - Shows message thread + Naresh's photo bubble + battery indicator pill at top of phone header (e.g. `16%` during `#8`).
  - Footer shows exact glyphs from `player.dev.glyph(...)`, e.g.: `"[E] Zoom photo · [RMB] Camera · [P] Close"` (only showing options currently available!).
  - Pressing `interact` (`E` / `X`) when `story.photo_texture != null` (and battery > 0 during `#8`) opens **Photo Zoom overlay**.
- **Photo Zoom overlay (inside `PhonePanel`):**
  - Displays `story.photo_texture` large and crisp inside a clean dark frame (~74% of the player's viewport width/height, centered, below `_note` and above `_hint`).
  - `zoom_in` / `zoom_out` (`Wheel Up/Down` / `RB/LB`) zooms smoothly **`1.0x` to `3.0x`** (clipped cleanly inside the frame, showing `"1.0x"`..`"3.0x"`).
  - `interact` (`E` / `X`) returns to Messages; `zoom` (`RMB` / `LT`) jumps straight to Camera; `phone` (`P` / `D-Right`) puts phone away.
- **Mode 2: Camera Viewfinder:**
  - Clean full-viewport camera frame (thin white corner brackets, subtle center crosshair, top-right **battery bar + `%` + `N shots`**, bottom-left **small crisp reference thumbnail** of Naresh's photo when available, bottom-center footer: `"[E] Snap photo · [RMB] Messages · [P] Put away"`).
  - Pressing `interact` (`E` / `X`) **takes a real photo** (subject to a `0.6 s` shutter cooldown and battery > 0 during `#8`):
    1. Plays shutter click SFX + brief bright white camera flash pulse (`0.22 s` fade on HUD + brief world flash light pulse for Job 3 to extend!).
    2. Captures the real 3D view from `player.cam.global_transform` via `PhotoCamera.take(player, player.cam.global_transform, Vector2i(640, 480), player.cam.fov)`.
    3. Saves the texture into `player.photo_gallery` (array of up to 6 `ImageTexture`s, newest first).
    4. During `#8` (before `photo_spot` is set): deducts **`0.04` (`4%`)** battery (`clampf(..., 0.0, 1.0)`), opens **Side-by-Side Review** (`"YOUR PHOTO"` on left | `"NARESH'S PHOTO"` on right, pure visual — **NO text telling the player which way to move!**), auto-dismisses after `5.0 s` or immediately on `interact` (`E`/`X`) / `phone` (`P`/`D-Right`), and calls `bessi.on_camera_snap(player, tex)` if `bessi` exists.
- **Mode 3: Gallery:**
  - Displays your recent snapped photos (up to 6) with `"Photo 1 / N"`, `zoom_in` / `zoom_out` (`Wheel` / `RB-LB`) to step prev/next, `zoom` (`RMB`/`LT`) back to Messages.

### E. Phone battery & 10-second van dashboard charger
- Store `phone_battery: float = 1.0` on `PlayerRig` (saved/loaded in `SaveGame.gd`!).
- When `#8` (`photo` step) begins (both normal arrival at Bessi AND `DevMenu._photo_jump()`), initialize P2's `phone_battery = 0.16` (**16% = 4 snaps** at `4%` each; P1 stays `1.0`). Do NOT overwrite `phone_battery` on save/load reload (Gate 2 Q8 = A: keep saved battery level!).
- While `story.current()["id"] == "photo"` and not `story.flags.has("photo_spot")`:
  - Taking a snap costs `0.04` (4%).
  - Very gentle screen-on drain while P2's phone is open: `0.0005 / s` (~3% per minute, so battery feels real without punishing reading!).
  - When `phone_battery <= 0.001`: play dead-battery beep SFX, close zoom/camera, and show a clean **Dead Battery screen** inside the phone (`"BATTERY DEAD (0%)\nPlug into the van's dashboard charger."`), blocking photo zoom and camera snaps until charged!
  - Once `photo_spot` flag is set (`#8` done): restore battery to `1.0` and stop draining so the permanent fun camera never runs dry later!
- **Van Dashboard Charger (`Camper.gd`):**
  - Add a clean interactable `PhoneCharger` node (small dashboard USB socket / cable prop on the van's center dash, reachable from either open front door/cab area on foot within interact range OR when seated in the van — make sure a player walking right up to the driver or passenger door outside the van can also aim at the dash charger OR add a clean cab-side charger point/prompt so recharging at the parked van is super easy and never fussy!).
  - When aimed at (only active when aiming player has `phone_battery < 0.35` and not already charging): prompt `"[E] Plug phone into van charger (10s)"` (using `dev.glyph("interact")`).
  - Pressing `interact` plugs the phone in (plays click SFX, closes phone, starts a **`10.0 s`** physics-delta charge timer on the player/van, shows clear progress `"Charging phone in van... 7s"` -> finishes at `10.0 s` with chime + `"Phone charged (20% — 5 shots)."` -> sets `phone_battery = 0.20`!). Moving > 4 m away from the van cancels charging with `"Unplugged from van charger."` so you actually wait by the van.

### F. Clean SFX (`Sfx.gd` / `tools/gen/` if needed)
- Add clean, subtle procedural `.wav` sounds (or reuse/generate via a tiny Python script into `FindingNaresh/audio/` and register in `Sfx.gd`, checking how `sludge.py` or other audio files work in `Sfx.gd`):
  - `camera_shutter.wav` (crisp mechanical shutter click + faint capacitor tick)
  - `phone_dead.wav` (short descending two-tone low-battery chime)
  - `charger_plug.wav` (short crisp plug-in click + gentle chime)
- Log each cue cleanly (`print("[photo_sfx] ...")` or via existing Sfx logging) so automated checks can verify them.

---

## 4. Verification (MUST run and inspect before committing!)
1. Compile check (`tools/run_game.sh --headless --import`) -> 0 script errors.
2. Run ONE short watched live run in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo` with **split-screen enabled (`boot._on_joy_changed(0, true)`)** (muted, behind windows, nothing on C:, clean `--quit`), testing and capturing screenshots in `FindingNaresh/_shots/`:
   - `j2_01_phone_messages.png`: P2 opens phone after photo arrives — verify ZERO overlap with banner/objective/prompt, battery `16%` visible, footer glyphs readable.
   - `j2_02_photo_zoom.png`: P2 opens Photo Zoom and zooms to ~2.2x — verify crisp zoomed Naresh photo in split-screen.
   - `j2_03_camera_viewfinder.png`: P2 switches to Camera Viewfinder — verify frame brackets, corner thumbnail, battery bar + shots left, clean split-screen layout.
   - `j2_04_side_by_side.png`: P2 snaps a photo — verify flash fires, `"YOUR PHOTO"` vs `"NARESH'S PHOTO"` side-by-side renders cleanly with zero directional hint text, battery drops `16% -> 12%`.
   - `j2_05_dead_battery.png`: Drain P2's remaining 3 snaps to `0%` — verify dead-battery screen blocks zoom and camera snap.
   - `j2_06_van_recharge.png`: P2 walks to van, triggers dashboard charger, waits `10 s` — verify battery restores to `20%` and camera works again.
   - `j2_07_gallery.png`: P2 opens Gallery — verify snapped photos appear and can be stepped through.
   - `j2_08_unphotobombed.png`: Park van / stand P1 right in front of `photo_spot`, re-capture Naresh's photo, save PNG — verify ZERO van and ZERO players appear in Naresh's photo!
3. **INSPECT EVERY SINGLE SCREENSHOT YOURSELF** with `read_file` and fix any UI overlap, clipping, missing texture, or unreadable text before committing!
4. Commit on branch `g17` in `../photo` by exact file name (`git add -- <files>`). Never push, never touch `main/`.
5. Write concise summary in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\notes\photo\job2_result.md` (commit SHA, files changed, verified measurements, screenshot list + findings, any parked nits).
