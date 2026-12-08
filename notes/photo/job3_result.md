# Job 3 Result: Invisible Buried Stone Button (2 s click -> Five Roses), Alignment Check, Fun Camera Flash Dazzle & Hints

- **Working copy:** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo` (branch `g17`)
- **Commit SHA:** `72afa33` (`photo job 3: buried stone button, shot evaluation, camera flash dazzle, Naresh/creature fun reactions & hints`)
- **Compile check (`Godot --headless --import --quit`):** PASS — 0 script errors, 0 parse errors; `stone_button_click.wav` and `sea_rumble_far.wav` imported cleanly.

---

## 1. Files Changed (11 files)

1. `FindingNaresh/scripts/world/Bessi.gd`:
   - Replaced the old `on_spot(p)` 1.2 s auto-trigger in `_photo_story()` with the **completely invisible buried stone button** under `naresh_photo_spot` (`BUTTON_RADIUS = 1.5 m`, `BUTTON_HOLD_S = 2.0 s`, `BUTTON_MAX_SPEED = 1.2 m/s`, `button_t`, `button_clicked`, `button_who`, `last_snap_eval`; requires `photo_sent` first, zero visible plate/mesh/glow/prompt).
   - Emits a subtle sand-shift puff at `0.6 s` once per stand; at `2.0 s` sets `button_clicked = true`, `button_who`, `st.flags["photo_spot"] = true`, plays `stone_button_click` (`[photo_sfx] stone_button_click P%d`), spawns a warm tan sand dust puff ring (`CPUParticles3D`, auto-freed after 3 s), jolts nearby players (`jolt()`), announces `"CLUNK! Something just clicked beneath the sand right where Naresh stood... there's a hidden button buried under here."`, and restores both players' `phone_battery = 1.0`.
   - Added deterministic `evaluate_shot(photographer: PlayerRig) -> Dictionary` (`on_ledge`, `apart`, `far_aligned`, `cross_aligned`, `facing_deg`, `facing_ok`, `partner_in_spot`, `all_match`) and wired `on_camera_snap()` to record `last_snap_eval`, log `[bessi_snap] ...`, and play subtle distant sea rumble (`sea_rumble_far`, `[photo_sfx] sea_rumble_far P%d`) during `#8` with zero directional hints.
   - Updated `Bessi.reset()` to reset `button_t`, `button_clicked`, `button_who`, `last_snap_eval`, and `_button_shift_puffed`.
2. `FindingNaresh/scripts/player/PlayerRig.gd` & `FindingNaresh/scripts/ui/PlayerHUD.gd`:
   - Added permanent phone camera fun move (`S1`) in `_trigger_camera_fun_effects()` called on every camera snap (during `#8` and anywhere after):
     1. **Partner Flash Dazzle:** within `10.0 m`, in camera cone `<= 35 deg`, partner looking within `<= 85 deg`, clear world LOS -> `q.apply_flash_dazzle(2.0)`, `"Ow! Camera flash!"`, `[photo_fun] flash_dazzle P%d -> P%d`. `PlayerHUD` renders a separate smooth `FlashDazzle` overlay (`Color(1.0, 0.99, 0.95, alpha)` fading `0.90 -> 0.0` over `2.0 s`).
     2. **Naresh Reaction:** within `12.0 m`, cone `<= 38 deg`, `4.0 s` cooldown -> cycles the 3 reaction lines via `nz.say(...)`, `[photo_fun] naresh_snap P%d`.
     3. **Creature Attention Lure:** any active creature within `45.0 m` -> `Hearing.emit(global_position, 45.0, "camera_flash")`, `[photo_fun] creature_flash P%d`.
3. `FindingNaresh/scripts/story/Story.gd`: Updated `"photo"` objective `"hint"` text to the exact rebuilt puzzle hint in Naresh's voice.
4. `FindingNaresh/scripts/dev/DevMenu.gd`: Confirmed and hardened `_photo_jump()` to explicitly erase `photo_sent`, `photo_spot`, clear `photo_texture`, reset `flash_dazzle_t = 0.0`, reset `Bessi` & `Roses`, and initialize P2 battery to `16%`.
5. `tools/gen/photo_sounds.py`, `FindingNaresh/audio/{stone_button_click,sea_rumble_far}.wav` (+ `.import`), `FindingNaresh/scripts/audio/Sfx.gd`: Generated procedural heavy buried stone click (`0.78 s`) and subtle distant sea rumble (`1.85 s`) and registered both in `Sfx.FAMILIES`.

---

## 2. Verified Live Split-Screen Checks (`1600x900`, 0 script errors)

- **Arrival (`Puzzles -> The photo`):** `layout = SIDE_BY_SIDE`, `story = "photo"`, `P1 battery = 1.0`, `P2 battery = 0.16`, `button_t = 0.0`, `button_clicked = false`, `roses.phase = "sunk"`, updated hint active.
- **Negative 1 (no old solo auto-trigger):** P2 stood ON `photo_ledge` facing the memorial (`on_spot(p2) == true`) for `2.5 s` -> `photo_spot = false`, `button_t = 0.0`.
- **Negative 2 (walking/sprinting past doesn't trigger):** P1 sprinted straight across `naresh_photo_spot` in `0.9 s` -> `photo_spot = false`, `button_t = 0.0`.
- **Negative 3 (ground miss vs ledge + partner match):**
  - P2 on flat promenade ground behind `photo_ledge`: `evaluate_shot(P2)` -> `on_ledge = false, partner_in_spot = false, all_match = false`.
  - P2 ON `photo_ledge` facing `photo_xf` with P1 at `naresh_photo_spot`: `evaluate_shot(P2)` -> `on_ledge = true, apart = [0.000001, 0.000115], far_aligned = true, cross_aligned = true, facing_deg = 0.000002, facing_ok = true, partner_in_spot = true, all_match = true`.
  - Live camera snap on ledge logged `[bessi_snap] ... all_match: true`, `[photo_sfx] camera_shutter P2`, `[photo_sfx] sea_rumble_far P2`, drained battery `16% -> 12%`, zero directional hints.
- **Positive 1 (invisible buried button 2 s click -> Five Roses):**
  - P1 standing still on `naresh_photo_spot`: at `1.0 s` -> `photo_spot = false, button_t = 1.12 s, button_clicked = false`.
  - At `2.15 s` -> `button_clicked = true, button_who = 0, photo_spot = true`, `[photo_sfx] stone_button_click P1` logged, warm tan sand dust puff burst visible around P1's boots, both players' batteries restored to `1.0`, story advanced to `"roses"`.
  - After `~7.5 s` (`Roses.AFTER_PHOTO = 6.0 s`) -> `Roses.phase = "smoke"`, white smoke bank rolling in off the sea toward the dune.
- **Positive 2 (P1 camera unlock + Flash Dazzle + Naresh & Creature lure):**
  - After `photo_spot = true`: `P1.can_use_camera() == true`, P1 opened phone (`P`), switched to Camera (`RMB`), snapped (`E`) facing P2 (`2.5 m` away facing P1) -> `[photo_sfx] camera_shutter P1`, `[photo_fun] flash_dazzle P1 -> P2`, `P2.flash_dazzle_t = 1.68 s` (`> 1.5 s`), `"Ow! Camera flash!"` toast and bright white flash dazzle covering P2's split-screen half.
  - Bonus check with spawned Naresh (`2.5 m` ahead) and Creature (`25 m` ahead): snapping logged `[photo_fun] naresh_snap P1` (`"Hey! Warn me before you flash!"`) and `[photo_fun] creature_flash P1`.

---

## 3. Screenshots Inspected (`FindingNaresh/_shots/`)

All 3 screenshots were opened and visually inspected via `read_file`:

- `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\FindingNaresh\_shots\test_live_j3_01_button_click_puff.png`: Split-screen moment right at the `2.0 s` buried stone button click — P1 on `naresh_photo_spot` (completely invisible button on bare sand), P2 on `photo_ledge` seeing the clear warm tan sand dust puff ring bursting around P1's boots, `"CLUNK! ..."` toast cleanly displayed, objective updated to `> The Five Roses: open them in the order you travelled`, P2 phone badge battery restored.
- `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\FindingNaresh\_shots\test_live_j3_02_roses_smoke.png`: `Roses.phase = "smoke"` hand-off ~7.5 s after click — soft white smoke puffs rolling off the sea across the sand toward the dune with `"Out at sea, a low white bank of smoke rolls in over the water... towards the dune."` on both views.
- `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\FindingNaresh\_shots\test_live_j3_03_flash_dazzle.png`: P1 live camera viewfinder unlocked after `#8` (`100%` green battery pill, `"Photo saved to gallery (1 / 6)."`), P2 split-screen half covered by the bright warm-white `FlashDazzle` overlay fading smoothly over `2.0 s` with `"Ow! Camera flash!"`.

---

## 4. Parked Nits (Polish Stage)

- **DevMenu `#9 The Five Roses` puzzle jump description:** `DevMenu.PUZZLES` row 9 (`"The Five Roses"`) still has the legacy description `"Stand on the photo spot facing the memorial: the roses rise..."` and starts at step `"photo"` on `photo_spot` (with the new buried stone button, jumping to `Story -> roses` or updating row 9 to trigger `photo_spot` directly / jump to `"roses"` can be tuned in polish or Job 4 tests without touching `#9` gameplay now).
- **Pre-existing exit leak note:** On `--quit` after spawning a one-off creature in Stage 6, Godot printed the usual exit cleanup note (`10 ObjectDB instances were leaked at exit`); zero script errors occurred during gameplay.
