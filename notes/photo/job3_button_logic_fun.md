# Job 3: Invisible Buried Stone Button (2 s click -> Five Roses), Alignment Check, Fun Camera Flash Dazzle & Hints

**Working copy (ONLY edit files inside this folder — NEVER touch `main/`):**
`D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo` (branch `g17`, currently at commit `c4175e2`).

**Model:** Gemini 4 Neon (high).
**Time / game-minute budget:** ~30–50 min wall time, <= 6 game min (compile check + one watched split-screen live run testing every rule + inspecting screenshots).
**Mode:** Make it work first, polish later — fix anything that blocks gameplay, triggers, visuals, or audio; park minor cosmetic nits in `notes/photo/job3_result.md`.

---

## 1. Read first (exact paths in `photo`)
1. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\CLAUDE.md`
2. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\notes\photo\job1_result.md` & `job2_result.md`
3. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\FindingNaresh\scripts\world\Bessi.gd`
4. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\FindingNaresh\scripts\world\Roses.gd` (lines 1–198 & 350–440 — how `photo_spot` triggers smoke & roses!)
5. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\FindingNaresh\scripts\world\Evidence.gd` (do NOT break footprints or `#9`!)
6. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\FindingNaresh\scripts\player\PlayerRig.gd` & `FindingNaresh\scripts\ui\PlayerHUD.gd`
7. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\FindingNaresh\scripts\story\Story.gd` (lines 125–145)
8. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\FindingNaresh\scripts\audio\Sfx.gd` & `tools/gen/photo_sounds.py`
9. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\FindingNaresh\scripts\creatures\Hearing.gd` (for creature flash attention hook)

---

## 2. Exact specifications for Job 3

### A. Invisible Hidden Stone Button under `naresh_photo_spot` (`Bessi.gd`)
Replaces the old `on_spot(p)` 1.2 s auto-trigger (which let one player stand on the camera spot alone and win!):
- **Completely invisible:** NO visible plate, NO mesh, NO glow, NO interact prompt on the sand! Players find its exact spot only by lining up Naresh's photo from `photo_ledge` and guiding their partner into where Naresh stood in the frame (`b.poi["naresh_photo_spot"]`).
- **Constants & state on `Bessi`:**
  - `const BUTTON_RADIUS := 1.5` (horizontal metres around `naresh_photo_spot`)
  - `const BUTTON_HOLD_S := 2.0` (must stand still on it for 2.0 s)
  - `const BUTTON_MAX_SPEED := 1.2` (m/s horizontal — sprinting/walking straight across doesn't accidentally fire it)
  - `var button_t := 0.0` (live hold timer, readable by tests)
  - `var button_clicked := false`
  - `var button_who := -1` (index of player who clicked it)
  - `var last_snap_eval := {}` (diagnostic dict of last snap during `#8`, readable by tests)
- **Trigger logic inside `_photo_story(delta)`:**
  - Only runs when `on_photo` (`st.current()["id"] == "photo"`) and `not st.flags.has("photo_spot")` and `st.flags.has("photo_sent")` (so players actually received the photo first!).
  - Check all players in group `"player"`: is ANY player on foot (`p.seat == null`), horizontally within `BUTTON_RADIUS` of `naresh_photo_spot`, and moving slowly (`Vector2(p.velocity.x, p.velocity.z).length() <= BUTTON_MAX_SPEED`)?
  - If yes: `button_t += delta` (if `button_t` crosses `0.6 s` once per stand, emit a subtle tiny sand-shift puff at their feet).
  - If nobody is standing still on the spot: `button_t = 0.0` (reset cleanly).
  - **When `button_t >= BUTTON_HOLD_S` (2.0 s):**
    1. Set `button_clicked = true`, `button_who = standing_player.index`, `st.flags["photo_spot"] = true`.
    2. Play deep heavy stone mechanical click SFX: `stone_button_click` (`res://audio/stone_button_click.wav` — generate cleanly via `tools/gen/photo_sounds.py` and register in `Sfx.gd`; log `[photo_sfx] stone_button_click`).
    3. Spawn a clear **sand dust puff burst** (`CPUParticles3D`, one-shot, warm tan sand puffs rising ~0.6 m around the standing player's boots at `naresh_photo_spot`, auto-freed after 3 s).
    4. Subtle short camera rumble / jolt on nearby players if `PlayerRig` has a shake/jolt helper (optional, clean).
    5. Say to both players:
       `"CLUNK! Something just clicked beneath the sand right where Naresh stood... there's a hidden button buried under here."`
    6. Immediately restore P2's (and P1's) `phone_battery = 1.0` so both players have full permanent fun camera access from now on (`photo_spot` flag already unlocks Camera for P1 in Job 2!).
    7. **`Roses.gd` hand-off:** Verify `Roses.gd` automatically detects `st.flags.has("photo_spot")` and begins rolling white smoke off the sea after its `AFTER_PHOTO` delay (do NOT break `Roses.gd`!). Note: check `Roses.gd` to see if `st.current()["id"] == "roses"` triggers automatically when `photo_spot` becomes `true` — verify this live!

### B. Camera Snap Alignment Evaluation & Distant Sea Rumble (`Bessi.on_camera_snap`)
- Implement `Bessi.evaluate_shot(photographer: PlayerRig) -> Dictionary` (clean, deterministic helper for diagnostics & tests — NEVER outputs directional text hints to the player!):
  - `on_ledge`: `photographer.global_position.y >= ledge_top_y - 0.15` AND horizontal distance to `PHOTO_SPOT <= 1.6`
  - `apart`: `photo.apart_deg(photographer.cam.global_position)` (`[far_deg, cross_deg]`)
  - `far_aligned`: `apart[0] <= 1.5`
  - `cross_aligned`: `apart[1] <= 2.5`
  - `facing_ok`: angle between photographer's horizontal look and `-photo_xf.basis.z <= 22.0 deg`
  - `partner_in_spot`: another player is on foot within `BUTTON_RADIUS` (`1.5 m`) of `naresh_photo_spot`
  - `all_match`: `on_ledge and far_aligned and cross_aligned and facing_ok and partner_in_spot`
- Inside `Bessi.on_camera_snap(p: PlayerRig, _tex: ImageTexture)`:
  - Record `last_snap_eval = evaluate_shot(p)` and print `[bessi_snap] %s` for clean debugging/testing.
  - **Dusk foreshadowing:** while at Bessi (`story.current()["id"] == "photo"` and not `photo_spot`), play a very subtle, distant low sea rumble (`sea_rumble_far.wav`, generated in `tools/gen/photo_sounds.py`, registered in `Sfx.gd`, logged `[photo_sfx] sea_rumble_far`).
  - **ZERO directional hints** on missed shots (strictly pure visual side-by-side comparison per Gate 1 Q4 = A!).

### C. Permanent Phone Camera Fun Move (S1 — works after `#8` for BOTH players, and on any camera snap!)
Wire inside `PlayerRig` (called whenever ANY player takes a photo via the phone camera, both during `#8` and anywhere later in the game!):
1. **Partner Flash Dazzle:**
   - Check every other `PlayerRig` `q` (`q != self`, `q.seat == null` or visible):
     - Distance `<= 10.0 m`
     - `q` is inside photographer's camera cone (`angle <= 35.0 deg` from camera forward)
     - `q` is looking roughly toward the photographer (`angle <= 85.0 deg` between `q`'s forward and direction to photographer) so flashing the back of someone's head doesn't blind them!
     - Clear line of sight (optional raycast check or clean check without hitting self/other colliders).
   - Call `q.apply_flash_dazzle(2.0)`!
   - On `PlayerRig`: `var flash_dazzle_t := 0.0` (ticks down in `_physics_process`), and `PlayerHUD` renders a smooth bright white flash-dazzle overlay (`Color(1.0, 0.99, 0.95, alpha)` fading from `0.90` down to `0.0` over `2.0 s` — separate from the photographer's brief `0.22 s` shutter flash!).
   - `q.say("Ow! Camera flash!", 2.5)` and print `[photo_fun] flash_dazzle P%d -> P%d`.
2. **Naresh Reaction:**
   - If `boot.naresh` exists, is valid, within `12.0 m`, and inside photographer's camera cone (`<= 38.0 deg`), with a `4.0 s` cooldown:
     - Naresh says a fun reaction line (cycling `"Hey! Warn me before you flash!"`, `"Wait — did I blink? Take another!"`, `"Cheese! My friend's making a face right behind me."`), logged `[photo_fun] naresh_snap P%d`.
3. **Creature Attention Lure:**
   - If any `Creature` in group `"creature"` is within `45.0 m` (and alive/active):
     - Emit a loud attention event via `Hearing.emit(global_position, 1.0, self)` (check `Hearing.gd` signature first!) and log `[photo_fun] creature_flash P%d`. (Never hurts or stuns a creature — just draws its attention in the dark!)

### D. Updated Hints in Naresh's Voice (`Story.gd`)
- Update `"photo"` step `"hint"` in `Story.gd` so holding `H` / `R3` gives clear, accurate, in-world guidance matching the rebuilt puzzle (no mention of the old 1.2 s camera-spot auto-trigger!):
  - `"Only P2 has the photo (P / D-Right) — press E / X to zoom in and RMB / LT for the camera. Check Naresh's note at the radio chai stall. Several kiosks and masted boats look alike: scout up close, step onto the stone ledge so the lighthouse lamp sits right on the memorial spire, and guide your partner to stand still right where Naresh stood in the frame. Low battery? Plug into the van's dashboard charger."`

### E. Reset & Save/Load Cleanliness
- Update `Bessi.reset()` to reset `button_t = 0.0`, `button_clicked = false`, `button_who = -1`, `last_snap_eval = {}`.
- Confirm `DevMenu._photo_jump()` cleanly resets `Bessi`, `Roses`, `photo_sent`, `photo_spot`, and initializes P2 battery to `16%`.

---

## 3. Verification (MUST run and inspect before committing!)
1. Compile check (`tools/run_game.sh --headless --import`) -> 0 script errors.
2. Run ONE short watched split-screen live run in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo` (`boot._on_joy_changed(0, true)`, muted, behind windows, nothing on C:, clean `--quit`), proving:
   - **Negative 1 (no old solo auto-trigger):** P2 stands ON `photo_ledge` facing the memorial for `2.5 s` -> `photo_spot` stays `false`!
   - **Negative 2 (walking past doesn't trigger):** P1 sprints/walks across `naresh_photo_spot` in `< 1.0 s` -> `photo_spot` stays `false`, `button_t` resets to `0.0`!
   - **Negative 3 (decoy / ground miss):** `evaluate_shot(P2)` on flat ground behind `photo_ledge` returns `on_ledge = false, all_match = false`; on `photo_ledge` facing `photo_xf` with P1 at `naresh_photo_spot`, `evaluate_shot(P2)` returns `all_match = true`!
   - **Positive 1 (invisible buried button 2 s click -> Five Roses):** P1 stands still on `naresh_photo_spot` -> at `1.0 s` still `photo_spot = false` (`button_t ≈ 1.0`), at `2.1 s` -> `button_clicked = true`, `photo_spot = true`, `[photo_sfx] stone_button_click` logged, sand dust puff visible in `j3_01_button_click_puff.png`, P2 battery restored to `1.0`, story advances to `"roses"`, and after ~7 s `Roses.phase` becomes `"smoke"` (capture `j3_02_roses_smoke.png`)!
   - **Positive 2 (P1 camera unlock + Flash Dazzle fun move):** After `photo_spot = true`, P1 opens phone (`P`), switches to Camera (`RMB`), faces P2 (2.5 m away facing P1), snaps (`E`) -> `[photo_fun] flash_dazzle P1 -> P2` logged, P2 `flash_dazzle_t > 1.5`, capture `j3_03_flash_dazzle.png` showing bright white dazzle on P2's split-screen half!
3. **INSPECT ALL 3 SCREENSHOTS YOURSELF** with `read_file`! Fix anything off before committing.
4. Commit on branch `g17` in `../photo` by exact file name (`git add -- <files>`). Never push, never touch `main/`.
5. Write concise report in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\notes\photo\job3_result.md`.
