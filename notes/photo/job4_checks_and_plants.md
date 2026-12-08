# Job 4: Automated Checks + Planted-Bug Proofs (`Plant.gd`) for Puzzle #8

**Working copy (ONLY edit files inside this folder — NEVER touch `main/`):**
`D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo` (branch `g17`, currently at commit `72afa33`).

**Model:** Gemini 4 Neon (high).
**Time / game-minute budget:** ~35–55 min wall time, <= 14 game min (compile check + clean suite + 10 planted-bug proofs — run in 2 parallel lanes max, fast where safe, normal speed where UI/visual/physics need it).
**Mode:** Make it work first, polish later. Every check MUST be seen FAILING on its planted bug and PASSING on the clean game (`testing-and-verification` §3b).

---

## 1. Read first (exact paths in `photo`)
1. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\CLAUDE.md`
2. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\notes\photo\job1_result.md`, `job2_result.md`, `job3_result.md`
3. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\FindingNaresh\scripts\core\Plant.gd` (lines 1–80 & bottom 50 lines)
4. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\FindingNaresh\scripts\dev\PlayTest.gd` (around `t_beach` line 16592, `t_photo` line 18330, `t_roses` line 18410, and how scenarios are registered in `_run` / `test_plan.sh`)
5. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\tools\test_plan.sh`
6. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\tools\method\prove_cw.py` (first 80 lines for clean proof-runner style)

---

## 2. Exact scope for Job 4

### A. Add 10 off-by-default planted bugs in `Plant.gd` (and wire each single line in game code)
Every plant is OFF by default (`Plant.on("<name>")` is `false` unless `--method-fixture=<name>` is passed); nothing judges by `Plant.on(...)`!
1. `p8_van_on_prom`: in `DevMenu._photo_jump()`, parks the van on the promenade near `photo_spot` instead of `bessi_van_park`.
2. `p8_photobomb`: in `Bessi._take_photo()`, skips hiding the camper van and players before `PhotoCamera.take(...)`.
3. `p8_no_ledge_req`: in `Bessi.evaluate_shot()`, ignores the ledge height check (`on_ledge = true` always).
4. `p8_decoy_matches`: in `Bessi.evaluate_shot()`, accepts Decoy 1 / ignores `cross_aligned` (so decoy looks like a match).
5. `p8_phone_overlap`: in `PhonePanel.gd`, reverts handset `position.y` to overlap the top notification banner (`y = 60.0`).
6. `p8_no_battery_drain`: in `PlayerRig` / `PhonePanel`, skips deducting `0.04` battery on camera snaps during `#8`.
7. `p8_reload_resets_bat`: in `SaveGame.apply()`, resets P2's `phone_battery = 0.16` instead of restoring the saved battery.
8. `p8_old_auto_spot`: in `Bessi._photo_story()`, restores the old solo 1.2 s auto-trigger on `photo_spot` (ignoring the buried button).
9. `p8_no_dazzle`: in `PlayerRig._trigger_camera_fun_effects()`, skips `apply_flash_dazzle(2.0)`.
10. `p8_no_surf_push`: in `Bessi._update_surf()`, skips pushing the wading player inland (`nudge`).

### B. Add focused `photo8` test scenarios in `PlayTest.gd` (and register in `test_plan.sh`)
Keep them fast and split cleanly into 2 quick scenarios (so each planted run only needs to run the relevant scenario, saving game minutes!):
- **Scenario `photo8_world`** (~20–30 s):
  - `p8_jump_carpark`: `Puzzles -> The photo` -> mood `0.4`, van in south car park (`> 180 m` from `photo_spot`), players side-by-side at `bessi_arrival`, full-throttle van drive blocked by stone bollards (`blocked_inside`).
  - `p8_clean_photo`: park van + P1 directly in front of `photo_spot`, recapture Naresh's photo (`Bessi._take_photo`), verify hidden nodes restored AND captured image matches clean baseline (pixel check: mean abs diff against clean capture `< 1.0`, whereas photobombed van/P1 produces huge diff `> 10.0`!).
  - `p8_ledge_height`: `evaluate_shot(P2)` on `photo_ledge` facing `photo_xf` with P1 at `naresh_photo_spot` -> `on_ledge = true, all_match = true`; flat ground behind ledge -> `on_ledge = false, all_match = false`; also verify lighthouse red band meshes sit proud (`> tower radius`).
  - `p8_decoys_clues`: standing behind Decoy 1 (`ICE / SODA`) -> `evaluate_shot.all_match == false`; verify TRUE kiosk fallen signboard, Boat `"07"`, and Radio Chai Stall `NareshNote` prompts/interact work cleanly.
  - `p8_surf_splash`: place P1 in advancing surf wash -> splash triggers and moves P1 inland `>= 0.8 m`.
- **Scenario `photo8_mech`** (~35–45 s):
  - `p8_phone_ui_zoom`: split-screen (`1600x900`), P2 opens phone -> handset rect does NOT overlap `_note` banner rect (`phone.position.y >= note_bottom`), `_prompt.visible == false`, sprint-walk speed capped `<= CROUCH + 0.15`, zoom steps to `2.2x`, P1 `can_use_camera() == false` during `#8`.
  - `p8_battery_charger`: P2 starts at `0.16`, snap 1 drops to `0.12` + opens pure-visual side-by-side review (`YOUR PHOTO` / `NARESH'S PHOTO`, no directional hint text); 3 more snaps hit `0.00` (`phone_is_dead() == true`, snap blocked); walk/stand by van charger, plug in, wait `10.5 s` -> battery restored to `0.20` (`5 shots`) and snap works again.
  - `p8_save_battery`: at `0.16` after recharge+snap, `SaveGame.collect()` + `apply()` preserves exact battery (`abs(p2.phone_battery - saved) < 0.005`).
  - `p8_buried_button`: P2 stands on `photo_ledge` alone for `2.3 s` -> `photo_spot == false`; P1 runs across `naresh_photo_spot` (`< 1.0 s`) -> `photo_spot == false`; P1 stands still on `naresh_photo_spot` for `2.2 s` -> `button_clicked == true`, `photo_spot == true`, battery restored `1.0`, P1 `can_use_camera() == true`, story advances to `"roses"`, and `Roses.phase` enters `"smoke"` within `8.0 s`.
  - `p8_flash_dazzle`: P1 opens camera, faces P2 (`2.5 m`), snaps -> `P2.flash_dazzle_t > 1.2`, gallery size increments.

### C. Update legacy `t_photo` (and check `t_beach`, `t_roses` in `PlayTest.gd`)
- Read `t_photo` (around `PlayTest.gd:18330`): update ONLY where it relied on the old `photo_spot` 1.2 s auto-trigger (now P1 stands on `naresh_photo_spot` for `2.2 s`!), and run `beach,photo,roses` once clean to confirm ZERO regressions on `#9` or existing Bessi checks!

### D. Prove all 10 plants with `tools/method/prove_photo8.py`
- Write a clean, minimal proof script `tools/method/prove_photo8.py` that:
  1. Runs clean `photo8_world` and `photo8_mech` -> BOTH must exit 0 with 0 failed checks.
  2. Runs each of the 10 plants against ONLY its own scenario (`photo8_world` for plants 1–4, 10; `photo8_mech` for plants 5–9) with `--method-fixture=<plant>`, up to 2 lanes (`LANE=a`, `LANE=b`) behind windows, muted, nothing on C:, and verifies the exact named check FAILS (`PROVED` only when clean PASS + planted named check FAIL!).
  3. Writes a concise proof table into `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\notes\photo\job4_result.md`.
- Note: also update `DevMenu.PUZZLES` row 9 (`"The Five Roses"`) ONLY if needed — wait, keep `#9` untouched (`job3_result.md` parked that nit cleanly).
- Add a clean ledger entry for `#8` (Jobs 1–4) in `notes/CHANGE_LEDGER.md` inside `../photo`.

---

## 3. Rules & Exit Criteria
- Compile clean (`--headless --import`, 0 script errors).
- `photo8_world`, `photo8_mech`, AND legacy `beach,photo,roses` ALL PASS clean (0 failures).
- **10 / 10 planted bugs PROVED** (each named check fails on its plant and passes clean).
- Watch every run (stop dead/hung games immediately by exact PID, never fire-and-forget, zero leftover Godot processes at exit).
- Commit on branch `g17` in `../photo` by exact file name (`git add -- <files>`). Never push, never touch `main/`.
- Write `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\notes\photo\job4_result.md` with commit SHA, exact proof table (check, plant, clean result, plant result, wall time), `beach,photo,roses` result, and any parked nits.
