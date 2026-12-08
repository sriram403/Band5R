# Job 2 Result: Clean Naresh Photo Capture, Phone UI Overhaul, Camera Viewfinder, Photo Zoom, Side-by-Side Review, Gallery & Battery/Van Charger

- **Working copy:** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo` (branch `g17`)
- **Commit SHA:** `c4175e2` (`photo job 2: clean Naresh photo capture, phone UI overhaul, camera viewfinder, zoom, review, gallery, battery & van charger`)
- **Compile check (`Godot --headless --import --quit`):** PASS — 0 script errors, 0 parse errors (verified both before and after live-run fixes).

---

## 1. Files Changed (18 files)

1. `FindingNaresh/scripts/world/Bessi.gd`: Clean un-photobombed `_take_photo()` hiding `boot.camper`, every `PlayerRig` in `"player"`, and every active `TagMarker` before `PhotoCamera.take(...)` and restoring original `.visible` states immediately afterward (even if headless returns null); one-time P2 battery init to `16%` (`photo_battery_init`) on entering `#8` (never overwriting save/load reloads) + restore to `100%` (`photo_battery_restored`) once `photo_spot` is set; `on_camera_snap(p, tex)` hook stub for Job 3.
2. `FindingNaresh/scripts/core/PhotoCamera.gd`: Added optional `cull_mask := 1` parameter so `Bessi._take_photo` stays on shared world layer `1` while player camera snaps pass `PlayerRig.cull_mask_for(index)` (showing the partner's avatar while hiding the photographer's own head).
3. `FindingNaresh/scripts/player/PlayerRig.gd`: Slow walk capped at `CROUCH` (`2.1 m/s`, no sprinting) while `phone_open` is true; phone mode state machine (`messages`, `zoom` 1.0x-3.0x, `camera`, `gallery` up to 6 recent snaps newest-first); `take_camera_photo()` with `0.6 s` shutter cooldown, shutter SFX, `0.22 s` HUD + world `OmniLight3D` flash pulse, `4%` snap drain during `#8`, `5.0 s` side-by-side review auto-dismiss (or instant on `interact`/`phone`), and `0.0005 / s` screen-on drain; dead-battery (`<= 0.1%`) lock + beep; `10.0 s` physics-delta van charger timer with `> 4.0 m` unplug cancel -> `20%` (`5 shots`); gamepad/KB conflict guards (`RB` headbutt, `RMB/LT` peek, charger-only interact while dead).
4. `FindingNaresh/scripts/ui/PhonePanel.gd`: Complete split-screen-safe overhaul for `800x900` split-screen and `1600x900` solo — dynamic `_safe_top_y()` / `_vf_top_y()` clearing `_note` banners and `_hint` footer; Messages handset with header battery pill and exact device glyphs (`"P2 has the camera"` for P1 during `#8`); Dead Battery dark screen with empty red battery icon; Photo Zoom (`1.0x`-`3.0x`) clipped cleanly inside dark frame; Camera Viewfinder (corner brackets, center reticle, top-right battery bar + `%` + shots left, bottom-left Naresh reference thumbnail, bottom-center footer); pure-visual Side-by-Side Review (`"YOUR PHOTO"` vs `"NARESH'S PHOTO"`, zero directional hints); Recent Photo Gallery (`"Photo K / N"`).
5. `FindingNaresh/scripts/ui/PlayerHUD.gd`: Stored `phone_panel` reference; hid world `_prompt` while `phone_open` is true (unless aiming at van charger) and hid `_crosshair` in full-screen phone modes; suppressed `"sprinting"` role label while `phone_open`; added `camera_flash(0.22)` overlay and `PhoneChargePanel` (`"Charging phone in van... Ns"` + green progress bar).
6. `FindingNaresh/scripts/vehicle/Camper.gd`: Added `PhoneCharger` dashboard 12V USB socket + status LED + coiled cord under `Interior` with interior `PhoneChargerDash` interactable (reachable when seated) and cab-side exterior `PhoneChargerSideL`/`R` reach areas (active only when a player has `< 35%` battery); `phone_charger_anchor()`; guarded `swap_seat` (`LB`) while `phone_open`.
7. `FindingNaresh/scripts/core/SaveGame.gd`: Persisted `phone_battery` per player in `collect()` and restored it cleanly in `apply()` (without overwriting on `#8` reload).
8. `FindingNaresh/scripts/story/Story.gd` & `FindingNaresh/scripts/dev/DevMenu.gd` & `FindingNaresh/scripts/core/Boot.gd`: Added `photo_battery_init`/`photo_battery_restored` to `BESSI_FLAGS`; initialized P1 `1.0` / P2 `0.16` and reset gallery/phone/charging in `DevMenu._photo_jump()`; routed `Boot._esc_dismiss()` through `p.set_phone_open(false)`.
9. `tools/gen/photo_sounds.py`, `FindingNaresh/audio/{camera_shutter,phone_dead,charger_plug}.wav` (+ `.import`), `FindingNaresh/scripts/audio/Sfx.gd`: Procedural shutter click, dead-battery descending two-tone chime, and charger plug-in click/chime registered in `Sfx.FAMILIES` with `[photo_sfx]` log lines.

---

## 2. Verified Live Measurements (Split-Screen `1600x900` = `800x900` per player, 0 script errors)

- **Arrival state (`Puzzles -> The photo`):** `layout = SIDE_BY_SIDE`, P1 battery `1.0`, P2 battery `0.16` (`4 shots`). P1 opening phone stays in `messages` (`can_use_camera() == false`, footer `"P2 has the camera"`).
- **Prompt bleed suppression:** Standing next to P1 showed `[X]  Take the map off P1` before opening phone -> immediately cleared (`""`, `_prompt.visible = false`) on opening phone.
- **Slow walk while phone open:** Holding `L3` (sprint) + full forward `LY = -1.0` capped speed to exact **`2.10 m/s`** (`PlayerRig.CROUCH`).
- **Photo Zoom:** `X` opened `zoom`; 4x `RB` stepped `1.0x -> 1.3x -> 1.6x -> 1.9x -> 2.2x` smoothly clipped inside the frame.
- **Camera Viewfinder & Battery Drain:**
  - Start: `16%` (`4 shots`), screen-on drain verified (`0.0005 / s`, e.g. `0.16 -> 0.15976` over `0.48 s`).
  - Snap 1: `16% -> 12%` (`3 shots left`), flash + `[photo_sfx] camera_shutter P2`, gallery size `1`, Side-by-Side Review opened cleanly with zero directional text hints.
  - Snaps 2, 3, 4: `12% -> 8% -> 4% -> 0%` (`gallery.size() == 4`), `[photo_sfx] phone_dead P2`, `phone_is_dead() == true`, returned to Dead Battery screen; `X` and `LT` stayed blocked while dead.
- **10 s Van Dashboard Charger:**
  - Aiming at cab-side charger outside van showed `[X]  Plug phone into van charger (10s)`.
  - Pressing `X` logged `[photo_sfx] charger_plug P2`, closed phone, displayed `"Charging phone in van... 9s"` progress bar, completed after **`9.9 s`** (`10.0 s` physics timer) with `[photo_sfx] charger_done P2 battery=0.20` and `"Phone charged (20% — 5 shots)."`.
  - Post-recharge snap while standing right outside the van looking at it snapped cleanly (`phone_charging == false`, `20% -> 16%`, `4 shots left`, gallery size `5`) without re-plugging into the charger.
- **Post-`#8` unlock:** Verified automatically during an earlier pass when `photo_spot` triggered: battery immediately restored to `100%` (`1.0`), gallery capped cleanly at `6`, and no further battery drain occurred.
- **Un-photobombed Naresh photo capture:** Parked camper van at `(1878.4, 0.6, 618.9)`, stood P1 at `(1879.1, -0.1, 622.2)`, and placed a live `TagMarker` (`T`) right in front of `naresh_photo_spot`; forced recapture -> `j2_08_unphotobombed.png` contains ZERO van, ZERO players, and ZERO TagMarker, and all hidden nodes restored `[true, true, true]`.

---

## 3. Screenshots Inspected (`FindingNaresh/_shots/`)

All 8 screenshots were inspected visually with `read_file` (two issues caught and fixed during inspection: (1) post-recharge snap near van accidentally re-plugged into charger while `phone_open` was alive -> restricted phone-open charger intercept to `phone_is_dead()` only; (2) viewfinder top-right battery pill overlapped the top `_note` toast when opened within 5 s of arrival -> added `_vf_top_y()` clearing visible `_note`):

- `test_live_j2_01_phone_messages.png`: P2 handset cleanly below top toast banner, zero `[X] Take the map off P1` bleed, `16%` header battery pill, readable single-line footer `[X] Zoom photo · [LT] Camera · [D-Right] Close`.
- `test_live_j2_02_photo_zoom.png`: Crisp `2.2x` zoomed Naresh photo clipped cleanly inside dark frame with header readout and glyph footer.
- `test_live_j2_03_camera_viewfinder.png`: Clean viewfinder brackets, center reticle, `16% · 4 shots` battery bar cleanly BELOW visible toast banner, bottom-left `NARESH'S PHOTO` reference thumbnail, bottom-center footer above control hints — zero overlap.
- `test_live_j2_04_side_by_side.png`: `"YOUR PHOTO"` (with P1 visible in front of TRUE kiosk & lighthouse) vs `"NARESH'S PHOTO"`, `Battery: 12% (3 shots left)`, zero directional hints.
- `test_live_j2_05_dead_battery.png`: Dark Dead Battery screen with red empty battery icon, `"BATTERY DEAD (0%)\nPlug into the van's dashboard charger."`, `0%` pill, blocking zoom/camera.
- `test_live_j2_06_van_recharge.png`: `"Charging phone in van... 9s"` green progress panel cleanly centered below crosshair with top toast and `[D-Right] Phone (DEAD)` badge.
- `test_live_j2_07_gallery.png`: `"GALLERY"` / `"Photo 2 / 5"` cleanly below `"Phone charged (20% — 5 shots)."` toast, stepping smoothly via `LB`/`RB`.
- `j2_08_unphotobombed.png`: Recaptured Naresh photo with van, P1, and TagMarker parked directly in front of `photo_spot` — completely clean, zero van/players/tags.

---

## 4. Parked Nits (Polish Stage)

- **Van charger visual visibility from outside cab:** The 12V USB socket + LED + coiled cord sit inside on the center dash under the nav screen (visible when seated or peeking through the side glass); an exterior subtle sticker or door-sill cord detail could be added in polish if desired, though the cab-side prompt triggers cleanly on approach from either front door.
- **Gamepad photo zoom pan:** Photo Zoom currently zooms smoothly from center (`1.0x`-`3.0x`) per spec; optional pan offset while zoomed could be considered in polish if players want to inspect extreme frame corners at `3.0x`.
