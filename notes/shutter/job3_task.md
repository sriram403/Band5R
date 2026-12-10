# Job 3 — Automated Scenarios, 11/11 Planted-Bug Proofs, Split-Screen UI Shots & Zero Bessi Regressions

**Worktree:** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter` (branch `g19`, NEVER touch `main/`!)
**Model:** Gemini 4 Neon (high), fresh subagent.
**Target time:** ~25–35 min.
**Rule reminders:** Nothing on `C:`. Never use `SHOW=1` (stay behind windows, muted). Always run compile check after edits. Commit by exact file names (`git add -- <files>`) with `Co-Authored-By: Gemini 4 Neon <noreply@google.com>`. Never merge or push.

## 1. Context (read these files first)
- `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter\notes\shutter\job2_result.md`
- `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter\FindingNaresh\scripts\core\Plant.gd` (follow the exact `#8`/`#9` naming & registry style)
- `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter\tools\method\prove_roses9.py` (use as exact template for `prove_shutter10.py`!)
- `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter\FindingNaresh\scripts\dev\PlayTest.gd` (check `t_roses9_world` / `t_roses9_mech` and `SCENARIOS`)
- `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter\tools\test_plan.sh`

## 2. What to build & prove in Job 3

### A. Register all 11 `#10` plants in `Plant.gd` (plus add the 11th hook `s10_pot_leaks_counts` in `BessiTasks.gd`)
1. Add one tiny hook in `BessiTasks.pot_status_prompt()` for `s10_pot_leaks_counts`: if `Plant.on("s10_pot_leaks_counts")` and `_pot_total() > 0`, append `" (water:%d tea:%d)"` to the prompt so our Q3=B check is genuinely provable red/green!
2. Register all **11 `#10` plants** in `Plant.gd`:
   - `s10_jump_van_behind` (van dumped on hillside behind store instead of south car park)
   - `s10_pot_leaks_counts` (pot prompt leaks ingredient counts, violating Q3=B)
   - `s10_no_boilover` (stove fails to boil over past 11 s, violating Q2=B)
   - `s10_any_tea_wins` (salty/wrong tea falsely accepted as perfect)
   - `s10_ignore_boil` (raw/unboiled tea falsely accepted as perfect)
   - `s10_no_runaway` (Naresh doesn't run away after drinking bad tea)
   - `s10_whistle_ignored` (whistling doesn't call runaway Naresh back)
   - `s10_no_full_lift` (perfect chai leaves shutter stuck at crouch height 1.28 m instead of 2.25 m)
   - `s10_no_bench_finish` (outside loading bench fails to unpack crate / refill torches)
   - `s10_reload_trapped` (reloading a save made mid-shut-in leaves players trapped inside, violating Q6=A)
   - `s10_no_solo_step` (solo TAB inactive partner fails to step along during 2-man heavy carry)

### B. Build `t_shutter10_world` and `t_shutter10_mech` in `PlayTest.gd` (and register in `SCENARIOS` + `tools/test_plan.sh`)
1. **`t_shutter10_world`** (world, layout, jump, placement, UI readability — proves `s10_jump_van_behind` + `s10_pot_leaks_counts`):
   - Jump via `DevMenu -> Puzzles -> 10. The store shutter` (`play_puzzle(9)`):
     - Check `[s10/jump_van_carpark]`: van is parked within 5 m of `bessi_van_park`, engine off, handbrake on (caught by `s10_jump_van_behind`!).
     - Check `[s10/jump_players_facing]`: P1 & P2 side-by-side outside `store_door`, facing `-X` toward Bessi Stores, Naresh standing nearby in `FOLLOW`, dusk mood `<= 0.42`, both torches at partial charge (`< 200 s`), binoculars + map/napin ready.
   - Check physical world placement (nothing floating/sunk, clear spacing):
     - Store tiled floor flush & above terrain corners, bolted chain pulley (`ShutterHandle`) attached to front pillar (within 0.35 m of front wall), barred serving window open sightline (`TeaWindowServe`), all 7 pantry jars (`water`, `tea`, `milk`, `sugar`, `salt`, `ginger`, `chilli`) present & spaced `>= 0.50 m` apart, `RecipeCard` & `StoreIOUNote` readable, `BatteryBox` on back pallet with `"TORCH BATTERIES"` label facing `+X`, `BatteryBench` outside clear of doorway.
   - Add 1 scoop of water + 1 scoop of tea -> check `[s10/pot_hides_counts]`: `TeaPot` prompt shows physical state only and does NOT contain `"water"` / `"tea"` / counts (caught by `s10_pot_leaks_counts`!).
   - Capture split-screen (P1 kbm + P2 pad) UI verification screenshots:
     - `j3_shutter_split_brewing.png` (P1 at stove/pot steaming, P2 at pantry shelves with torch on)
     - `j3_shutter_split_window.png` (P1 holding TeaCup at barred window looking at Naresh, P2 at Recipe Card)
     - `j3_shutter_split_bench.png` (both outside by unpacked Battery Crate on bench)
2. **`t_shutter10_mech`** (all 9 gameplay/AI/carry/reload rules — proves the other 9 plants cleanly and fast!):
   - `[s10/shutter_crouch_and_shut_in]`: Naresh holds chain (`1.28 m`), both crouch in, quiet shut-in (zero `"I'll wait here"`), shutter slams shut (`<= 0.02`), head-butt shutter clangs without opening.
   - `[s10/unboiled_rejected]`: add exact ingredients (`2W, 2T, 2M, 2Su, 1G`) WITHOUT boiling -> pour cup -> serve at window -> rejected as unboiled/cold (`last_tea_verdict == "unboiled"`, caught by `s10_ignore_boil`!).
   - `[s10/bad_tea_runaway]` & `[s10/whistle_recalls]`: after unboiled/bad tea, Naresh runs away (`> 8 m` from `store_window_out`, caught by `s10_no_runaway`!) -> P1 whistles (`Q`) -> `whistle_recalls >= 1` and Naresh returns within `1.5 m` of `store_window_out` (caught by `s10_whistle_ignored`!).
   - `[s10/decoy_salt_rejected]`: rinse at sink -> add salty batch (`salt: 1` + boil to ready) -> pour & serve -> rejected with `"salt"` verdict and `tea_phase != "done"` (caught by `s10_any_tea_wins`!). Recall Naresh & rinse at sink.
   - `[s10/stove_boils_over]`: add ingredients -> turn stove ON -> wait past `BOIL_OVER_S` -> `tea_boil_state == "burnt"`, `boil_overs >= 1`, `boil_foam.visible == true`, stove auto-off (caught by `s10_no_boilover`!). Rinse at sink -> clean again.
   - `[s10/reload_outside_safe]`: while still shut in (`n1_slip == true`, `batteries_got == false`), test `SaveGame.collect` + `SaveGame.apply` (or `bt.after_load(st)` after real save/load) -> both players placed outside `store_door` (NOT inside `inside_box`), `n1_slip` cleared, Naresh outside following (caught by `s10_reload_trapped`!). Then re-enter quickly (or run reload check at the very end on a fresh shut-in state so it doesn't add re-entry seconds — even faster!).
   - `[s10/perfect_chai_full_lift]`: brew exact chai in mixed order (`ginger, sugar, milk, tea, water` — Q1=A!), boil to `"ready"`, turn stove OFF (stays `"ready"`), pour cup, serve at window -> `last_tea_verdict == "perfect"`, `tea_phase == "done"`, Naresh holds chain and shutter rises to `>= 2.15 m` (caught by `s10_no_full_lift`!).
   - `[s10/solo_partner_step]`: in solo mode (no pad), both P1 & P2 grab `BatteryBox` -> P1 walks forward `2.5 m` -> P2 automatically steps forward `>= 1.5 m` alongside P1 and `box.holders.size() == 2` (caught by `s10_no_solo_step`!).
   - `[s10/bench_unpack_and_handoff]`: carry `BatteryBox` out to `BatteryBench` -> unpacks onto bench, `batteries_got == true`, both torches refilled to `>= 599.0 s`, story advances to `"drum"` (caught by `s10_no_bench_finish`!).

### C. Write `tools/method/prove_shutter10.py` and PROVE all 11 / 11 planted bugs!
- Follow `tools/method/prove_roses9.py` (clean run PASS, then each plant run FAILS its exact target check, 0 unexpected failures, writes JSON/summary report).
- Run `python tools/method/prove_shutter10.py` (stay behind windows, muted; use 2 lanes if supported cleanly, or sequential fast runs — each scenario is ~25-40 s!). Confirm **11 / 11 PROVED**!

### D. Zero-Regression Check across ALL Bessi puzzles (`#8`, `#9`, `#10`, `#11`)
- Run `sh tools/run_test.sh photo8_world,photo8_mech,roses9_world,roses9_mech,shutter,boat,step_jumps,bessi_jumps` (NO `SHOW=1`) and confirm **0 failures**!
- Inspect all 3 split-screen screenshots (`j3_shutter_split_*.png`) with `read_file` and fix any UI overlap or visual nit!

## 3. Finish Job 3
1. Commit in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter` (branch `g19`) by exact file name with `Co-Authored-By: Gemini 4 Neon <noreply@google.com>`.
2. Write `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter\notes\shutter\job3_result.md` with the full 11/11 planted-bug proof table, regression suite results, and screenshot notes, and report back!
