# Job 3 Result — Automated Scenarios, 11/11 Planted-Bug Proofs, Split-Screen UI Shots & Zero Bessi Regressions

**Worktree:** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter` (branch `g19`)
**Commit:** `3c07622` (`Puzzle #10 Job 3: shutter10_world/mech scenarios, 11/11 planted-bug proofs & split-screen UI polish`)

## 1. Files Changed
- `FindingNaresh/scripts/core/Plant.gd` — Registered all 11 `#10` plants (`s10_jump_van_behind`, `s10_pot_leaks_counts`, `s10_no_boilover`, `s10_any_tea_wins`, `s10_ignore_boil`, `s10_no_runaway`, `s10_whistle_ignored`, `s10_no_full_lift`, `s10_no_bench_finish`, `s10_reload_trapped`, `s10_no_solo_step`) in the `#8`/`#9` docblock format.
- `FindingNaresh/scripts/world/BessiTasks.gd` — Added the 11th plant hook (`s10_pot_leaks_counts`) in `pot_status_prompt()` so Q3=B is provably red/green, plus two split-screen UI polish fixes caught from inspecting the screenshots:
  - Shortened the `"ready"` + `stove_on` boiling prompt to `"Boiling pot (steaming! Turn off stove before boil-over!)"` so it sits comfortably inside an 800 px split-screen pane with generous side padding.
  - Darkened `RecipePaper` slightly to warm weathered parchment (`Color(0.84, 0.78, 0.66)`) and deepened `RecipeCard` + pantry jar label ink (`Color(0.05, 0.04, 0.03)` with `outline_size = 4`) so labels stay sharp even when a player shines a torch directly at them.
- `FindingNaresh/scripts/dev/PlayTest.gd` — Registered `shutter10_world` and `shutter10_mech` in `all` and implemented both focused scenarios (`t_shutter10_world`, `t_shutter10_mech`, `_s10_save_shot`).
- `tools/test_plan.sh` — Added `shutter10_world,shutter10_mech` to `set:bessi`.
- `tools/method/prove_shutter10.py` — 2-lane proof runner modeled on `tools/method/prove_roses9.py`, proving clean runs PASS and all 11/11 planted bugs FAIL their exact target checks with 0 script errors, writing text + JSON summaries to `appdata/method/prove_shutter10.{txt,json}`.

## 2. Planted-Bug Proof Matrix — **11 / 11 PROVED**
Command: `python tools/method/prove_shutter10.py` (2 parallel lanes, behind windows, muted, 0 script errors, 0 timeouts).
- Clean `shutter10_world`: `rc=0`, `0 failures`, `0 script errors`, `26.8 s` (`s10/jump_van_carpark`, `s10/jump_players_facing`, `s10/world_placement`, `s10/pot_hides_counts` — all PASS).
- Clean `shutter10_mech`: `rc=0`, `0 failures`, `0 script errors`, `65.3 s` (all 10 checks PASS).

| # | Plant | Scenario | Target Check | Clean | Planted | Other FAILs | Wall | Verdict |
|---|---|---|---|---|---|---|---|---|
| 1 | `s10_jump_van_behind` | `shutter10_world` | `s10/jump_van_carpark` | PASS | FAIL | — | 23.0 s | **PROVED** |
| 2 | `s10_pot_leaks_counts` | `shutter10_world` | `s10/pot_hides_counts` | PASS | FAIL | — | 23.0 s | **PROVED** |
| 3 | `s10_no_boilover` | `shutter10_mech` | `s10/stove_boils_over` | PASS | FAIL | — | 65.5 s | **PROVED** |
| 4 | `s10_any_tea_wins` | `shutter10_mech` | `s10/decoy_salt_rejected` | PASS | FAIL | `bad_tea_runaway`, `unboiled_rejected`, `whistle_recalls`* | 60.5 s | **PROVED** |
| 5 | `s10_ignore_boil` | `shutter10_mech` | `s10/unboiled_rejected` | PASS | FAIL | — | 62.0 s | **PROVED** |
| 6 | `s10_no_runaway` | `shutter10_mech` | `s10/bad_tea_runaway` | PASS | FAIL | — | 67.5 s | **PROVED** |
| 7 | `s10_whistle_ignored` | `shutter10_mech` | `s10/whistle_recalls` | PASS | FAIL | — | 62.0 s | **PROVED** |
| 8 | `s10_no_full_lift` | `shutter10_mech` | `s10/perfect_chai_full_lift` | PASS | FAIL | — | 63.0 s | **PROVED** |
| 9 | `s10_no_bench_finish` | `shutter10_mech` | `s10/bench_unpack_and_handoff` | PASS | FAIL | — | 65.5 s | **PROVED** |
| 10 | `s10_reload_trapped` | `shutter10_mech` | `s10/reload_outside_safe` | PASS | FAIL | — | 62.1 s | **PROVED** |
| 11 | `s10_no_solo_step` | `shutter10_mech` | `s10/solo_partner_step` | PASS | FAIL | — | 61.0 s | **PROVED** |

*\*`s10_any_tea_wins` makes `evaluate_tea()` accept every cup as perfect, so unboiled tea is also accepted and Naresh never enters runaway — expected direct consequences of the plant.*

Summary artifacts: `appdata/method/prove_shutter10.txt` and `appdata/method/prove_shutter10.json`.

## 3. Split-Screen UI Screenshot Inspection (`FindingNaresh/_shots/j3_shutter_split_*.png`)
All 3 side-by-side split-screen (P1 Keyboard + Mouse | P2 Gamepad 0, 1600x900) screenshots were captured during the clean `shutter10_world` run and inspected via `read_file`:
- `j3_shutter_split_brewing.png` — P1 sees the steaming pot, glowing orange flames, Naresh peeking through the barred window, and `[E] Boiling pot (steaming! Turn off stove before boil-over!)` cleanly padded inside the 800 px pane; P2 shines the torch on the pantry shelves with crisp `GINGER`, `SALT`, `MILK`, `ASSAM TEA` labels and `[X] Add 1 scoop of Assam Tea`. Zero HUD overlap.
- `j3_shutter_split_window.png` — P1 holds `TeaCup` at the barred serving window with Naresh centered behind the bars and `[E] Hand cup of tea to Naresh`; P2 reads the `BESSI STORES CHAI` recipe card clearly in bold dark ink even under direct torch beam. Zero HUD overlap.
- `j3_shutter_split_bench.png` — Both players stand outside by the unpacked `TORCH BATTERIES` crate on `LOAD / UNPACK` `BatteryBench` with propped lid, 6 gleaming D-cell batteries, Naresh nearby, refill banner, and objective updated to `Fuel for the coast road: the drum under the upturned boat`. Zero HUD overlap.

## 4. Full Bessi Regression Suite (`#8`, `#9`, `#10`, `#11`) — **0 FAILURES**
Command: `NO_CHECK=1 sh tools/run_test.sh photo8_world,photo8_mech,roses9_world,roses9_mech,shutter,boat,step_jumps,bessi_jumps` (NO `SHOW=1`, total wall time `3m 34s`, `0 failures`, `0 script errors`):
- `photo8_world`: PASS (`14.7 s`)
- `photo8_mech`: PASS (`42.1 s`)
- `roses9_world`: PASS (`9.4 s`)
- `roses9_mech`: PASS (`36.1 s`)
- `bessi_jumps`: PASS (`10.0 s`)
- `shutter`: PASS (`38.7 s`)
- `boat`: PASS (`16.0 s`)
- `step_jumps`: PASS (`26.2 s`)

Compile check (`tools/run_game.sh --headless --import`): PASS, `0` script errors. Zero leftover Godot processes.
