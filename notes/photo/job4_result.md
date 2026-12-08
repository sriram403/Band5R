# Job 4 Result: Automated Checks, 10/10 Planted-Bug Proofs (`Plant.gd`) & Legacy Regression for Puzzle #8

- **Working copy:** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo` (branch `g17`)
- **Commit SHA:** `5b0f96d` (`photo job 4: 10 checks, 10 planted bugs, prove_photo8.py, legacy beach/photo fixes & ledger`)
- **Compile check (`Godot --headless --import --quit`):** PASS — 0 script errors, 0 parse errors.
- **Planted-bug proof run (`python tools/method/prove_photo8.py`, 2 lanes):** **10 / 10 PROVED** (total wall `5m11s`, 0 script errors, 0 stray failures on every planted run, 0 leftover Godot processes).
- **Legacy regression (`tools/run_test.sh beach,photo,roses`):** **PASS — 3 / 3 scenarios, 0 failures, 0 script errors** (`1m45s` wall).

---

## 1. 10 / 10 Planted-Bug Proof Table

Clean runs (2 lanes, `rc=0`, 0 failures, 0 script errors):
- `photo8_world`: `33.0 s` wall (`14.7 s` game), 5 / 5 PASS (`appdata/method/prove_photo8/photo8_world__clean__1796731777.log`)
- `photo8_mech`: `60.5 s` wall (`42.1 s` game), 5 / 5 PASS (`appdata/method/prove_photo8/photo8_mech__clean__1796731777.log`)

| # | Check ID | Plant (`Plant.gd`) | Scenario | Clean Result | Planted Result (exact named check) | Other FAILs | Wall Time | Verdict |
|---|---|---|---|---|---|---|---|---|
| 1 | `p8_jump_carpark` | `p8_van_on_prom` | `photo8_world` | PASS (`mood=0.40`, `van_dist=234.9 m`, `blocked_inside=true`) | FAIL (`van_dist=7.1 m`, `blocked_inside=false`) | none | 33.0 s | **PROVED** |
| 2 | `p8_clean_photo` | `p8_photobomb` | `photo8_world` | PASS (`restored=true`, `pixel_mad=0.329 < 1.0`) | FAIL (`restored=true`, `pixel_mad=21.938`) | none | 33.0 s | **PROVED** |
| 3 | `p8_ledge_height` | `p8_no_ledge_req` | `photo8_world` | PASS (`on_ledge=true`, `ground_rejected=true`, `bands_proud=true` x2) | FAIL (`ground_rejected=false`) | none | 33.0 s | **PROVED** |
| 4 | `p8_decoys_clues` | `p8_decoy_matches` | `photo8_world` | PASS (`decoy_rejected=true`, `fallen=true`, `boat07=true`, `radio_note=true`) | FAIL (`decoy_rejected=false`) | none | 33.5 s | **PROVED** |
| 5 | `p8_surf_splash` | `p8_no_surf_push` | `photo8_world` | PASS (`splashed=true`, `moved_inland=1.25 m >= 0.8`) | FAIL (`splashed=true`, `moved_inland=0.00 m`) | none | 34.5 s | **PROVED** |
| 6 | `p8_phone_ui_zoom` | `p8_phone_overlap` | `photo8_mech` | PASS (`y=213.5 >= 186.0`, `prompt_hidden=true`, `max_spd=2.10`, `zoom=2.2x`, `p1_no_cam=true`) | FAIL (`no_overlap=false`, `y=60.0 < 186.0`) | none | 62.0 s | **PROVED** |
| 7 | `p8_battery_charger` | `p8_no_battery_drain` | `photo8_mech` | PASS (`snap1=0.12`, `rev=true`, `dead=true`, `blocked=true`, `rechg=true`, `post_snap=true`) | FAIL (`snap1=0.16`, `dead=false`, `chg=false`) | none | 59.5 s | **PROVED** |
| 8 | `p8_save_battery` | `p8_reload_resets_bat` | `photo8_mech` | PASS (`saved=0.1186`, `restored=0.1186`, `diff=0.0000`) | FAIL (`saved=0.1186`, `restored=0.1600`, `diff=0.0414`) | none | 60.5 s | **PROVED** |
| 9 | `p8_buried_button` | `p8_old_auto_spot` | `photo8_mech` | PASS (`solo_no=true`, `run_no=true`, `clicked=true`, `bat_100=true`, `p1_cam=true`, `roses=true`, `smoke=true`) | FAIL (`solo_no=false`, `run_no=false`, `clicked=false`) | none | 56.0 s | **PROVED** |
| 10 | `p8_flash_dazzle` | `p8_no_dazzle` | `photo8_mech` | PASS (`p2_dazzle=1.55 > 1.2`, `gallery=0->1`) | FAIL (`p2_dazzle=0.00`) | none | 60.5 s | **PROVED** |

Proof logs saved under `appdata/method/prove_photo8/` and summary appended to `appdata/method/prove_photo8.txt`.

---

## 2. Legacy Regression (`beach,photo,roses`) & Fixes Found

Running `tools/run_test.sh beach,photo,roses` cleanly caught two real regressions in Job 1's `Bessi.gd` / `LevelPlaces.gd` that were fixed before committing:

1. **Sand-to-promenade step-up blocked (`z = 395`):** Job 1 Round 2 raised the promenade slab `+0.14 m` and left `SandStep` without collision, creating a vertical `14 cm` lip (`test_walk_stuck_onto_the_promenade.png`). Fixed in `Bessi.gd` (`_promenade`): replaced flat `SandStep` boxes with gentle sloped stone access ramps (mesh + collider) inside every `KERB_GAPS` gap.
2. **Dusk split-screen promenade FPS (`94 fps` < `110 fps`):** ~750 unbatched shadow-casting meshes along the 565 m sightline + per-tree `ToonMat.make()` calls dropped split-screen FPS to `94`. Fixed via `Bessi._optimize_draw_calls()` (disabling shadows on flat promenade slabs, kerb, and small `< 1.6 m` props, plus `110–260 m` distance culling on far small props while leaving `Lighthouse`, `Memorial`, `Kiosk`, `MastBoat` uncapped) and sharing 3 casuarina materials in `LevelPlaces.gd`. Verified visually pixel-identical in `test_beach_dusk_split.png`, restoring FPS to **`125–136 fps`**.

Final unbroken legacy run (`tools/run_test.sh beach,photo,roses`, alone):
- `beach`: **PASS** (`29.1 s`, `125 fps` split-screen dusk, sand-to-promenade step-up PASS, 25 lights, lamp over spire `0.00 deg` sideways)
- `photo`: **PASS** (`14.4 s`, updated only for the `2.0 s` buried stone button on `naresh_photo_spot` + `"CLUNK!"` toast)
- `roses`: **PASS** (`43.6 s`, zero regressions on `#9 The Five Roses`)
- Total: **3 / 3 scenarios, 0 failures, 0 script errors**.

---

## 3. Files Committed on `g17` (`5b0f96d`)

1. `FindingNaresh/scripts/core/Plant.gd` — documented all 10 `#8` plants
2. `FindingNaresh/scripts/dev/DevMenu.gd` — `p8_van_on_prom` plant hook
3. `FindingNaresh/scripts/world/Bessi.gd` — `p8_photobomb`, `p8_no_ledge_req`, `p8_decoy_matches`, `p8_old_auto_spot`, `p8_no_surf_push` plant hooks + kerb-gap stone access ramps + `_optimize_draw_calls()`
4. `FindingNaresh/scripts/world/LevelPlaces.gd` — shared casuarina `ToonMat` materials + `CrownTop` shadow off
5. `FindingNaresh/scripts/ui/PhonePanel.gd` — `p8_phone_overlap` plant hook
6. `FindingNaresh/scripts/player/PlayerRig.gd` — `p8_no_battery_drain` & `p8_no_dazzle` plant hooks
7. `FindingNaresh/scripts/core/SaveGame.gd` — `p8_reload_resets_bat` plant hook
8. `FindingNaresh/scripts/dev/PlayTest.gd` — `t_photo8_world`, `t_photo8_mech`, updated legacy `t_photo` trigger
9. `tools/test_plan.sh` — added `photo8_world,photo8_mech` to `set:bessi`
10. `tools/method/prove_photo8.py` — 2-lane proof runner with watchdog/PID cleanup
11. `notes/CHANGE_LEDGER.md` — `#8` Jobs 1–4 ledger entry

---

## 4. Parked Nits (Polish Stage)

- **`DevMenu.PUZZLES` row 9 (`"The Five Roses"`):** Kept `#9` untouched per Job 3/4 instructions (its description still references standing on `photo_spot` facing the memorial; can be tuned in polish).
- **`p8_save_battery` test level:** Tested at `~0.12` (one extra snap after recharge+snap) rather than `0.16` so it provably differs from `p8_reload_resets_bat`'s hardcoded `0.16` reset (`diff = 0.0414` planted vs `0.0000` clean).
