# Job 2 Result — Chai Brewing Puzzle, Boil-Over Stove, Naresh Runaway & Whistle Recall, Full-Height Carry & Save/Load

**Worktree:** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter` (branch `g19`)
**Commit:** `ae18835` (`Puzzle #10 Job 2: chai brewing, boil-over stove, runaway whistle recall, upright carry & save/load`)

## 1. Files Changed
- `FindingNaresh/scripts/world/BessiTasks.gd` — Full Puzzle #10 gameplay mechanics, keeping `#11` (`_boat` / `UpturnedBoat` / `BoatDrum`) 100% untouched:
  - **Quiet shut-in & head-butt:** When Naresh holds `ShutterHandle` at crouch height (`1.28 m`) and both players are inside `inside_box` for `SLIP_AFTER = 1.8 s`, sets `st.flags["n1_slip"] = true`, `tea_phase = "need_tea"`, calls `nz.release_quietly()` + `nz.go_quietly(_poi_win_out, false)` (zero `"I'll wait here."` spam), slams the shutter (`close_s = 0.45`, loud `"bang"` + `"hit_metal_heavy"`), and delivers Naresh's single crisp chai order line. Head-butting the closed shutter triggers metallic clang, shutter rattle shake, recoil/daze, `shutter_bangs += 1`, and a cheeky Naresh line without opening it. Blocks `V` command bypasses during active tea phases (`block_naresh_command`).
  - **Chai brewing (Q1=A, Q2=B, Q3=B, Q5=A):**
    - All 7 labelled shelf jars/tins wired (`add_ingredient`): any addition order accepted as long as final counts match (`water: 2, tea: 2, milk: 2, sugar: 2, ginger: 1, salt: 0, chilli: 0`) and `tea_boil_state == "ready"`.
    - `TeaPot` (`pot_status_prompt`) NEVER lists ingredient names or counts — physical state only (`empty`, `unboiled — turn on the stove`, `heating up...`, `steaming hot! Turn off the stove before it boils over!`, `steaming hot — ready to pour!`, `boiled over — rinse at the sink`). Liquid disc rises and blends realistically from clear water / dark tea / milky white to warm caramel masala chai.
    - `TeaStove` (`toggle_stove` + `_update_stove`): glowing orange flame ring + flame tongues + warm burner `OmniLight3D`; heats to `"ready"` at `BOIL_READY_S = 5.0 s` with rising translucent steam puffs that speed up as boil-over nears; turning off while ready preserves `"ready"`; leaving on past `BOIL_OVER_S = 11.0 s` triggers **BOIL OVER** (`tea_boil_state = "burnt"`, stove shuts off, `boil_foam` + scorch drips + burnt stove puddle + dark smoke wisps, `boil_overs += 1`, must rinse at `TeaSink`).
    - `TeaSink` (`rinse_pot`) resets pot, stove, foam, liquid, and steam cleanly (`rinses += 1`).
    - `TeaCups` (`pour_cup`) spawns a small ceramic `Carryable` `TeaCup` (`kind = "tea_cup"`, `mass = 0.4`) with matching tea colour & metadata and hands it directly to the player (pruning old unheld floor cups).
  - **Window hand-off, tasting, runaway & whistle recall:**
    - `TeaWindowServe` supports both empty-handed order repeat (`E / X`) and held-`TeaCup` serving (`held_prompt_fn` / `held_action`).
    - Serving starts `tea_phase = "tasting"` (`1.4 s`) with Naresh's sip animation + held `SipCup`, then evaluates priority reaction (`salt -> chilli -> unboiled -> water -> tea -> milk -> sugar -> ginger`).
    - Bad tea increments `bad_tea_count`, records `last_tea_verdict`, triggers splutter SFX + specific reaction line, sets `tea_phase = "runaway"`, and sends Naresh jogging out onto the open promenade (`store_runaway`, centered in the barred serving window's sightline) to sulk until either player whistles (`Q / L3`), which increments `whistle_recalls`, sets `tea_phase = "returning"`, and jogs him back to `store_window_out`.
    - Perfect chai sets `last_tea_verdict = "perfect"`, `tea_phase = "done"`, `st.flags["n1_tea_done"] = true`, plays chime, raises `shutter_max_lift = SHUTTER_FULL` (`2.25 m`), and calls `nz.start_hold_quietly(handle)` to haul the shutter to full standing height.
  - **Outside Loading Bench finish (`BatteryBench`):** Unpacks via `E / X` (empty-handed or holding crate within `3.5 m`) or auto-unpacks when brought outside within `2.4 m` of `battery_bench`. Snaps and freezes `BatteryBox` onto the bench, tilts `CrateLid` open, reveals 6 glowing yellow/black D-cell `BatteryCells`, switches crate prompt to non-pickupable `"Unpacked torch battery crate"`, refills both players' torches to `600.0 s`, sets `st.flags["batteries_got"] = true`, and quietly sets Naresh to follow P1.
  - **Save / Load safety (Q6=A):** `_sync_store` + `after_load(st)` detects a mid-shut-in reload (`n1_slip` set, `batteries_got` false), clears `n1_slip` & `n1_tea_done`, resets pot/stove/shutter/crate, places any player inside `inside_box` cleanly outside `store_door` facing `-X`, and places Naresh outside following P1.
- `FindingNaresh/scripts/naresh/Naresh.gd` — Added two-handed raised chain-grip pose while holding a `Workable`, right-hand `SipCup` + sipping pose (`start_sip` / `sip_t`), quiet helpers (`release_quietly`, `go_quietly` with tighter `0.35 m` arrival, `start_hold_quietly`, `follow_quietly`), optional `secs` on `say()`, and `block_naresh_command` gate during active tea phases.
- `FindingNaresh/scripts/items/Carryable.gd` — Added `SNAG_DISTANCE_COOP = 3.2` for 2-player heavy carries through doorways.
- `FindingNaresh/scripts/player/PlayerRig.gd` — Wired `do_whistle()` into `BessiTasks.on_player_whistle(self)` (preventing duplicate `"Over here!"` overlap on runaway recall), and added solo TAB heavy-carry partner follow-step (`_walk`) when `devices[1].kind != PAD` and `boot.kbm_owner != index` (smoothly walks inactive partner side-by-side `0.85 m` beside active partner via normal `move_and_slide()`; real 2-player gamepad mode remains 100% manual).
- `FindingNaresh/scripts/story/Story.gd` — Updated `"batteries"` hint for the chai-for-the-shutter puzzle (naming both keyboard & pad keys) and added `"n1_tea_done"` to `BESSI_FLAGS`.
- `FindingNaresh/scripts/core/SaveGame.gd` — Wired `boot.get_tree().call_group("bessi_tasks", "after_load", boot.story)` in `SaveGame.apply()`.
- `FindingNaresh/scripts/dev/PlayTest.gd` — Updated `t_shutter()` to exercise the full new Puzzle #10 flow end-to-end (arrival -> hold crouch height -> crouch in -> quiet shut-in -> head-butt clang -> bad salt tea + Q3=B hidden counts -> runaway -> whistle recall -> rinse -> 11 s boil-over + foam -> rinse -> exact chai in reversed order Q1=A -> full-height 2.25 m shutter -> both carry crate upright out to bench -> unpack & 600 s torches -> story advances to `drum`), and updated the N1 block inside the Bessi journey test.

## 2. Visual Verification & Fixes Made From Inspecting Screenshots
All 6 screenshots captured in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter\FindingNaresh\_shots\` and inspected via `read_file`:
- `j2_shutter_01_naresh_hold.png` — Naresh gripping the bolted chain pulley's brass pull ring with both raised green arms; shutter lifted to crouch height (`1.28 m`) framing the back pallet & `TORCH BATTERIES` crate.
- `j2_shutter_02_brewing_steam.png` — Glowing orange stove flames + firelight under the stainless pot, gleaming warm caramel chai liquid clearly visible inside the rim, rising translucent steam puffs, Naresh peeking through the barred serving window, and physical-only pot prompt (`[E] Boiling pot (steaming hot! Turn off the stove before it boils over!)`).
- `j2_shutter_03_boilover.png` — Overflowing dark caramel/scorch boil-over foam, rim drips, burnt stove puddle, rising dark smoke wisps, stove auto-off, banner `"WHOOSH! The pot boiled over and burnt — rinse it at the sink and start fresh!"`, and prompt `[E] Boiling pot (boiled over — rinse at the sink)`.
- `j2_shutter_04_bad_tea_runaway.png` — Naresh dead-center through the barred serving window running across the open promenade after salty tea (`"BLARGH!! That's SALT, not sugar! Are you trying to pickle me?! I'm out of here!"`) with `"Naresh ran off! Whistle [Q / L3] to call him back"` on both window prompt and banner.
- `j2_shutter_05_full_open_carry.png` — Full standing-height open shutter (`2.25 m`), `TORCH BATTERIES` crate carried upright straight out toward the outside loading bench (and solo TAB follow-step verified stepping P2 smoothly alongside P1).
- `j2_shutter_06_bench_unpacked.png` — Unpacked `TORCH BATTERIES` crate sitting flush on `BatteryBench` (`LOAD / UNPACK`) with propped lid, 6 glowing yellow/black D-cell batteries, non-pickupable `"Unpacked torch battery crate"` prompt, refill banner, and story advanced to `drum`.

**Visual & gameplay issues caught & fixed during inspection:**
1. **Stove flame glow hidden under pot:** Widened `BurnerGlow` (`r = 0.178`) with 10 flame tongues around `r = 0.162` and a warm `OmniLight3D` so the lit burner is unmistakable around the pot base.
2. **Pot chai liquid buried under `PotInside` / `PotWall` top cap:** Adjusted `PotWall` height (`0.152`), `PotInside` (`y = 0.152`), and `PotLiquid` (`y = 0.154..0.160`) so the gleaming chai colour is cleanly visible inside the silver rim.
3. **Naresh off-center outside window & hidden behind pillar on runaway:** Tightened quiet `State.GO` arrival radius (`0.35 m`) so Naresh centers in the window, and placed `store_runaway` seaward-southeast on the open promenade (`z = 703.0, shore - 45.6`) so he stays dead-center in the barred serving window while running away and sulking.
4. **Unpacked crate still showed `[E] Pick up`:** Locked `BatteryBox` prompt/blocked_fn to `"Unpacked torch battery crate"` once unpacked (restored by `_refresh_prompt()` on reset).
5. **Story poll timing race in `t_shutter`:** Replaced fixed `await physics_frames(5)` with `await until(st.current()["id"] == "drum", 1.5)` to match `Story._physics_process`'s `0.25 s` poll cadence.

## 3. Plant Hooks Ready for Job 3
All 9 Job 2 Plant hooks are wired and ready for Job 3's proof matrix:
- `s10_no_boilover` (`BessiTasks._update_stove`)
- `s10_any_tea_wins` (`BessiTasks.evaluate_tea`)
- `s10_ignore_boil` (`BessiTasks.evaluate_tea`)
- `s10_no_runaway` (`BessiTasks._finish_taste`)
- `s10_no_full_lift` (`BessiTasks._finish_taste`)
- `s10_whistle_ignored` (`BessiTasks.on_player_whistle`)
- `s10_no_bench_finish` (`BessiTasks._on_bench_interact` & `_n1`)
- `s10_reload_trapped` (`BessiTasks._sync_store`)
- `s10_no_solo_step` (`PlayerRig._walk`)

## 4. Compile & Test Results
- **Compile check (`tools/run_game.sh --headless --import`):** PASS, 0 script errors.
- **Test run (`sh tools/run_test.sh shutter,boat,step_jumps`, NO `SHOW=1`):** **0 failures** (`shutter` 39.0 s PASS, `boat` 16.0 s PASS, `step_jumps` 26.2 s PASS; 0 engine/script errors).
- **Live Q6=A `after_load` check (`appdata/capture_j2.py` step 7):** Confirmed mid-shut-in reload places both players outside `store_door`, puts Naresh outside following P1, clears `n1_slip`, and resets `tea_phase = "idle"`.
