# Job 3 Result — Puzzle #11 ("The upturned boat"): Dedicated Checks, 11/11 Planted-Bug Proofs & Full Bessi Regression Suite

**Branch:** `g20` (`D:\mine\Agentics\T3_Code_Works\FindingNaresh\boat`)
**Status:** PASS (0 compile errors, **11 / 11 PROVED** in `prove_boat11.py`, **10 / 10 PASS** in full Bessi + Storm regression suite, 0 `SCRIPT ERROR` lines)

## Referee Polish Catches Fixed & Verified
1. **Middle palm roller (`BoatRoller_1`) clearance from `BoatDrum` after Heave 3 (`FindingNaresh/scripts/world/BessiTasks.gd`):**
   - Added `_update_tucked_rollers_for_slide(slide_m)` called from `apply_boat_pose()` so tucked rollers travel smoothly seaward (`+slide_m * 0.425`) under the sliding hull, and updated `_release_tucked_rollers()` to unfreeze all 3 rollers cleanly seaward at `x = _boat_base.x + 2.40` (`z_offs = [-2.0, -0.35, 2.0]`).
   - Verified in both `[b11/wave_heave_terrain_hug]` (`min_roller_clear = 2.85 m >= 1.1 m`, `y_err = 0.05 m < 0.25 m`) and visually in `FindingNaresh/_shots/test_job2_03_heaved_drum_gulls.png`: all 3 rollers settle cleanly in the shallow surf far seaward of `BoatDrum`, leaving the inland grab and barrel-roll path completely unobstructed.
2. **Stale `"Fresh batteries loaded"` toast on `#11` jump (`FindingNaresh/scripts/dev/DevMenu.gd`):**
   - Added `for h in boot.huds: h.dismiss_note()` at the end of `_boat_jump()` and `_shutter_jump()` so any prior HUD toast from an earlier puzzle/scenario is cleared on arrival.
   - Verified in `[b11/jump_arrival_and_van]` (`no_stale_toast = true`) and visually in `FindingNaresh/_shots/test_job2_01_pried_rollers.png` (captured right after `shutter10_mech` in the same session: zero battery toast on P1 or P2).

## What Was Added
1. **Dedicated scenarios in `FindingNaresh/scripts/dev/PlayTest.gd` (registered in `all` and `tools/test_plan.sh` `set:bessi`):**
   - `t_boat11_world()` (6 `[b11/...]` checks): `jump_arrival_and_van`, `unpried_roller_blocked`, `pry_and_tuck_three`, `rope_gate`, `sand_gate`, `reload_mid_progress`.
   - `t_boat11_mech()` (8 `[b11/...]` checks): `naresh_wrong_side`, `naresh_sea_splash`, `dry_sand_rejected`, `dry_sand_pops_roller`, `wave_heave_terrain_hug`, `gulls_scatter`, `barrel_roll_bowl_hits`, `fuel_gate_and_storm`.
2. **All 11 `#11` plants documented in `FindingNaresh/scripts/core/Plant.gd`.**
3. **2-lane proof runner `tools/method/prove_boat11.py`** mirroring `tools/method/prove_shutter10.py` (logs + JSON/text summary under `appdata/method/prove_boat11*`).

## Verification & Timings

### 1. Headless Compile Check
- `tools/run_game.sh --headless --import` -> **PASS** (`EXIT=0`, 0 `SCRIPT ERROR` lines).

### 2. 11/11 Planted-Bug Proof Suite (`python tools/method/prove_boat11.py`)
- **Total wall time:** `5m 39s` (2 lanes, `EXIT=0`, **0 `SCRIPT ERROR` lines** across all 13 runs).
- **Clean runs:**
  - `boat11_world` — `rc=0`, `0` failures, `0` script errors, `25.0s` wall (`2.3s` scenario), 6/6 PASS (`van_d=0.01m`, `fuel=14.0L`, `b07_d=15.16m`, `no_stale_toast=true`, `reload_mid_progress` `p_x=1903.30`).
  - `boat11_mech` — `rc=0`, `0` failures, `0` script errors, `56.0s` wall (`33.4s` scenario), 8/8 PASS (`y_err=0.05m`, `roller_clear=2.85m`, `gulls min_rise=6.69m`, `roll_dist=14.48m`, `bowl_hits=1` on `'naresh'`, `fuel=34.2L`, `step='storm'`, `roses='sinking'`).

| # | Plant | Scenario | Target Check ID | Verdict | Other FAILs | Wall |
|---|---|---|---|---|---|---|
| 1 | `b11_skip_rope` | `boat11_world` | `b11/rope_gate` | **PROVED** | `-` | 30.0s |
| 2 | `b11_skip_sand` | `boat11_world` | `b11/sand_gate` | **PROVED** | `-` | 26.0s |
| 3 | `b11_tuck_unpried` | `boat11_world` | `b11/unpried_roller_blocked` | **PROVED** | `-` | 24.5s |
| 4 | `b11_no_wrong_side` | `boat11_mech` | `b11/naresh_wrong_side` | **PROVED** | `b11/naresh_sea_splash` *(expected cascade)* | 47.5s |
| 5 | `b11_no_naresh_splash` | `boat11_mech` | `b11/naresh_sea_splash` | **PROVED** | `-` | 64.1s |
| 6 | `b11_ignore_wave` | `boat11_mech` | `b11/dry_sand_rejected` | **PROVED** | `b11/dry_sand_pops_roller` *(expected cascade)* | 51.5s |
| 7 | `b11_no_roller_pop` | `boat11_mech` | `b11/dry_sand_pops_roller` | **PROVED** | `-` | 55.0s |
| 8 | `b11_boat_floats` | `boat11_mech` | `b11/wave_heave_terrain_hug` | **PROVED** | `-` | 55.0s |
| 9 | `b11_no_gull_scatter` | `boat11_mech` | `b11/gulls_scatter` | **PROVED** | `-` | 55.5s |
| 10 | `b11_no_bowl_hit` | `boat11_mech` | `b11/barrel_roll_bowl_hits` | **PROVED** | `-` | 55.0s |
| 11 | `b11_no_fuel_gate` | `boat11_mech` | `b11/fuel_gate_and_storm` | **PROVED** | `-` | 52.5s |

### 3. 10-Scenario Bessi + Storm Regression Suite
- Command: `NO_CHECK=1 tools/run_test.sh photo8_world,photo8_mech,roses9_world,roses9_mech,shutter10_world,shutter10_mech,boat,storm,bessi_jumps,step_jumps`
- **Result:** **10 / 10 PASS, 0 failures, 0 `SCRIPT ERROR` lines**, `4m 24s` total wall time (`EXIT=0`).

| # | Scenario | Result | Scenario Time |
|---|---|---|---|
| 1 | `photo8_world` | **PASS** | 14.7 s |
| 2 | `photo8_mech` | **PASS** | 42.1 s |
| 3 | `roses9_world` | **PASS** | 9.4 s |
| 4 | `roses9_mech` | **PASS** | 36.1 s |
| 5 | `bessi_jumps` | **PASS** | 10.1 s |
| 6 | `shutter10_world` | **PASS** | 2.6 s |
| 7 | `shutter10_mech` | **PASS** | 41.1 s |
| 8 | `boat` | **PASS** | 30.6 s |
| 9 | `storm` | **PASS** | 27.3 s |
| 10 | `step_jumps` | **PASS** | 27.4 s |
