# Job 2 — Chai Brewing Puzzle, Boil-Over Stove, Naresh Runaway & Whistle Recall, Full-Height Carry & Save/Load

**Worktree:** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter` (branch `g19`, NEVER touch `main/`!)
**Model:** Gemini 4 Neon (high), fresh subagent.
**Target time:** ~30–40 min.
**Rule reminders:** Nothing on `C:`. Never use `SHOW=1` (stay behind windows, muted). Always run compile check after edits. Commit by exact file names (`git add -- <files>`) with `Co-Authored-By: Gemini 4 Neon <noreply@google.com>`. Never merge or push.

## 1. Context (read these files first)
- `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter\notes\shutter\job1_result.md` (exact node refs & POIs built in Job 1)
- `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter\FindingNaresh\scripts\world\BessiTasks.gd`
- `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter\FindingNaresh\scripts\naresh\Naresh.gd` (holding pose, whistle hook, speech, `State.JOB` / `State.GO` / `State.WAIT`)
- `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter\FindingNaresh\scripts\player\PlayerRig.gd` (whistle `Q / L3`, `Carryable` holding, solo TAB mode, head-butt `G / RB`)
- `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter\FindingNaresh\scripts\items\Carryable.gd` (`two_handed`, `SNAG_DISTANCE`)
- `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter\FindingNaresh\scripts\story\Story.gd` (`batteries` objective & hint)
- `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter\FindingNaresh\scripts\core\SaveGame.gd` (check how puzzles save/restore state)

## 2. Exact Agreed Gate 2 Design Rules (DO NOT DEVIATE!)
- **Q1 = A:** Ingredients may be added in **any order** as long as final scoop counts match and the pot is boiled (`water: 2, tea: 2, milk: 2, sugar: 2, ginger: 1, salt: 0, chilli: 0`, `boil_state == "ready"`).
- **Q2 = B:** **Stove CAN boil over and ruin the batch!** `BOIL_READY_S := 5.0` s -> steaming ready window (`5.0..11.0 s`); turning the stove OFF while ready keeps it `"ready"` safely; leaving the stove ON past `BOIL_OVER_S := 11.0` s -> **BOIL OVER!** (`tea_boil_state = "burnt"`, stove shuts off, `boil_foam.visible = true`, dark scorched liquid, hiss SFX, must rinse pot at sink and start over!).
- **Q3 = B:** **Pot contents HIDDEN!** Looking at `TeaPot` NEVER lists ingredient names or counts — only physical state (`empty`, `unboiled — turn on the stove`, `heating up...`, `steaming hot — ready to pour!`, `steaming hot! Turn off the stove before it boils over!`, or `boiled over — rinse at the sink`). Players count out loud together!
- **Q4 = A:** Van stays parked in `bessi_van_park` (already done in Job 1).
- **Q5 = A:** Recipe split between the wall `RecipeCard` (2 Water, 2 Assam Tea, 2 Milk, boil till steaming — turn off before it boils over!) and Naresh at the barred serving window (2 Sugar — NOT salt! — and 1 Ginger — NOT chilli!).
- **Q6 = A:** Reloading a save made while shut inside (`n1_slip` set, `batteries_got` false) cleanly places players outside `store_door`, shutter closed, Naresh outside following P1, and resets the shut-in so nobody is ever trapped.

## 3. What to implement in Job 2

### A. Clean Shut-In & Tea Deal (`BessiTasks.gd` + `Naresh.gd`)
1. **Naresh chain-grip pose (`Naresh.gd`):**
   - When `state == State.JOB and job == "hold" and job_target != null`, animate Naresh's `ArmL` and `ArmR` raised forward/upward gripping the chain (and facing the target) instead of standing arms-down! Also support a brief `"sip"` pose (`sip_t > 0.0`, raising one arm with a tiny visible cup mesh or arm-to-face tilt) when tasting tea at the window!
2. **Quiet slip & shut-in (`BessiTasks.gd`):**
   - Keep `tea_phase` state string on `BessiTasks`: `"idle"` -> `"need_tea"` -> `"tasting"` -> `"runaway"` -> `"returning"` -> `"done"`.
   - When Naresh holds `handle` at crouch height (`shutter_max_lift == SHUTTER_CROUCH` and `handle.amount >= 0.98`) and BOTH players are inside `inside_box` for `SLIP_AFTER := 1.8` s (and `not st.flags.has("n1_slip")`):
     - Set `st.flags["n1_slip"] = true`, `tea_phase = "need_tea"`.
     - Release Naresh cleanly WITHOUT triggering `"I'll wait here."` (e.g. a quiet helper `nz.release_quietly()` in `Naresh.gd` that ends his job and puts him in `WAIT` with zero chat spam, then walks him to `poi["store_window_out"]` facing `-X` toward the barred serving window!).
     - Shutter slams down (`handle.close_s = 0.45`, loud metallic `"bang"` + `"hit_metal_heavy"` SFX).
     - Naresh says ONE crisp, non-overlapping line:
       `"Oops! My friend was telling me something... hey, I smell tea leaves! Make me a proper chai — two spoons of sugar (NOT salt!) and one pinch of ginger — and I'll haul this shutter all the way up!"`
   - **Banging the closed shutter (`head_butt`):** Hook head-butt impact against `Shutter` (when `tea_phase in ["need_tea", "runaway", "returning"]`): loud metallic clang + shutter rattle shake + cheeky Naresh line (`"Nice try! Tea first, then I lift!"` if nearby; if runaway, `"Not coming back till you whistle!"`). Nothing breaks or opens the shutter other than the right chai!
   - **Window talk / repeat order (`tea_window`):** Interacting (`E / X`) with `TeaWindowServe` when empty-handed:
     - If `tea_phase == "need_tea"`: Naresh repeats his order clearly (`"Two spoons of sugar — NOT salt! — and one pinch of ginger. Boil it hot and pass it through the window!"`).
     - If `tea_phase == "runaway"`: prompt says `"Naresh ran off! Whistle [Q / L3] to call him back"`.

### B. Complete Chai Brewing Mechanics (`BessiTasks.gd`)
1. **State fields on `BessiTasks` (readable by tests & `Plant.gd` hooks!):**
   - `pot_counts := {"water": 0, "tea": 0, "milk": 0, "sugar": 0, "salt": 0, "ginger": 0, "chilli": 0}`
   - `stove_on := false`
   - `boil_t := 0.0` (`BOIL_READY_S := 5.0`, `BOIL_OVER_S := 11.0`)
   - `tea_boil_state := "empty"` (`"empty"`, `"raw"`, `"heating"`, `"ready"`, `"burnt"`)
   - `tea_phase := "idle"` (`"idle"`, `"need_tea"`, `"tasting"`, `"runaway"`, `"returning"`, `"done"`)
   - `bad_tea_count := 0`, `last_tea_verdict := ""`, `whistle_recalls := 0`, `boil_overs := 0`, `rinses := 0`, `shutter_bangs := 0`
   - `served_cup: Node3D = null` (brief visual cup held by Naresh while tasting)
2. **Ingredient interactions (`ingredient_nodes`):**
   - Each jar prompt: `"Add 1 measure of Water"`, `"Add 1 scoop of Assam Tea"`, `"Add 1 measure of Milk"`, `"Add 1 scoop of Sugar"`, `"Add 1 scoop of Salt"`, `"Add 1 pinch of Ginger"`, `"Add 1 pinch of Chilli"`.
   - Callback `add_ingredient(id: String, p: PlayerRig)`:
     - If `tea_boil_state == "burnt"`: `p.say("The pot boiled over and scorched. Rinse it at the sink first!", 3.0)` and return.
     - Increment `pot_counts[id] += 1`.
     - If `tea_boil_state in ["empty", "ready"]`: set `tea_boil_state = "heating" if stove_on else "raw"`, reset `boil_t = 0.0` (adding new raw ingredients needs a boil!).
     - Play pour/scoop SFX (`pour` for water/milk, `tick` for dry spices/tea/sugar/salt).
     - Toast: `p.say("Added 1 %s of %s to the pot." % [unit, display_name], 2.0)` — **NEVER list running pot totals (Q3 = B)!**
     - Update `_update_pot_visuals()` (liquid height rises with total scoops, colour shifts clear water -> dark tea -> milky white -> rich warm masala chai!).
3. **Stove (`tea_stove`) & Boil-Over (`_update_stove(delta)`):**
   - Prompt: `"Turn stove off"` if `stove_on` else `"Turn stove on"`.
   - Toggling plays `"click"` SFX, sets `burner_glow.visible = stove_on`.
   - In `_physics_process(delta)`:
     - If `stove_on` and `_pot_total() > 0` and `tea_boil_state != "burnt"`:
       - `boil_t += delta`
       - If `boil_t >= BOIL_OVER_S` (unless `Plant.on("s10_no_boilover")`):
         - **BOIL OVER!** `tea_boil_state = "burnt"`, `stove_on = false`, `burner_glow.visible = false`, `boil_foam.visible = true`, `boil_overs += 1`, scorched dark brown `pot_liquid`, play hiss/splash SFX, tell both players inside `"WHOOSH! The pot boiled over and burnt — rinse it at the sink and start fresh!"`.
       - Else if `boil_t >= BOIL_READY_S`:
         - Transition into `tea_boil_state = "ready"`, play boiling bubble cue once, tell players inside `"The chai is steaming hot! Turn off the stove before it boils over!"`.
       - Else: `tea_boil_state = "heating"`.
     - Animate simple rising translucent steam puffs under `steam_root` whenever `tea_boil_state == "ready"` (faster/bigger puffs as `boil_t` nears `BOIL_OVER_S` so players VISUALLY see it's about to boil over!).
4. **Pot (`tea_pot`) prompt (Q3 = B — NO ingredient counts!):**
   - Prompt dynamically describes ONLY physical state (`empty`, `unboiled — turn on the stove`, `heating up...`, `steaming hot — ready to pour!`, `steaming hot! Turn off stove before boil-over!`, `boiled over — rinse at the sink`).
5. **Sink (`tea_sink`):**
   - Prompt: `"Rinse and empty the pot"` (or `"Sink (pot is clean)"` if empty).
   - Callback `rinse_pot(p)`: resets `pot_counts` to all 0, `boil_t = 0.0`, `tea_boil_state = "empty"`, `stove_on = false`, `burner_glow.visible = false`, `boil_foam.visible = false`, `pot_liquid.visible = false`, clears steam, increments `rinses += 1`, plays water splash SFX, `p.say("Pot rinsed clean.", 2.0)`.
6. **Pouring a Cup (`tea_cups`) & Held `TeaCup` (`Carryable`):**
   - Prompt on `tea_cups`:
     - If `p.held != null`: `""` (hands full)
     - Else if `_pot_total() == 0`: `"Tea cups (pot is empty)"`
     - Else if `tea_boil_state == "burnt"`: `"Pot boiled over — rinse it at the sink first"`
     - Else: `"Pour a cup of tea"`
   - Pressing `E / X` spawns a small `Carryable` cup (`name = "TeaCup"`, `item_name = "cup of chai"`, `kind = "tea_cup"`, `mass = 0.4`, ceramic cup mesh + coloured liquid disc matching `pot_liquid`, storing `meta("tea_counts", pot_counts.duplicate())` and `meta("tea_boil_state", tea_boil_state)`) and hands it directly to `p.pick_up(cup)`! Play pour SFX.
   - Clean up any old unheld `TeaCup` if > 2 exist so cups never clutter the floor.

### C. Window Hand-Off, Taste Evaluation, Runaway & Whistle Recall
1. **Serving at `tea_window` (`TeaWindowServe`):**
   - Prompt when player holds a `TeaCup` (`p.held != null and p.held.kind == "tea_cup"`):
     - If `tea_phase == "runaway"` or `tea_phase == "returning"`: `"Naresh ran off! Whistle [Q / L3] to call him back"`
     - Else if `tea_phase == "need_tea"`: `"Hand cup of tea to Naresh"`
     - Else if `tea_phase == "tasting"`: `"Naresh is tasting it..."`
   - Callback `serve_tea(p)`:
     - Only accepts when `tea_phase == "need_tea"` and `p.held != null and p.held.kind == "tea_cup"` and Naresh is near `store_window_out` (`< 3.5 m`).
     - Takes the cup from `p` (`p.drop_held()`, queues cup free), switches `tea_phase = "tasting"`, triggers Naresh sip animation (`sip_t = 1.5`), plays cup clink + sip SFX!
     - After `1.4 s` taste delay, calls `evaluate_tea(counts, boil_state)`:
       - Exact match check (unless `Plant.on("s10_any_tea_wins")` or `Plant.on("s10_ignore_boil")`):
         - `salt == 0`, `chilli == 0`, `boil_state == "ready"`, `water == 2`, `tea == 2`, `milk == 2`, `sugar == 2`, `ginger == 1`.
       - **Bad tea:**
         - Pick specific priority reaction string (salt -> chilli -> unboiled -> water -> tea -> milk -> sugar -> ginger).
         - `bad_tea_count += 1`, `last_tea_verdict = fail_reason`, `tea_phase = "runaway"`.
         - Naresh says the specific reaction line + plays splutter/cough cue, then runs at `JOG` speed to `poi["store_runaway"]` (unless `Plant.on("s10_no_runaway")`) and waits there sulking!
       - **Good tea:**
         - `last_tea_verdict = "perfect"`, `tea_phase = "done"`, `st.flags["n1_tea_done"] = true`.
         - Naresh cheers: `"OH! Now THAT'S proper Bessi chai! Best cup all week! Stand back — I've got the shutter!"`
         - Play happy chime SFX.
         - Set `shutter_max_lift = SHUTTER_FULL` (`2.25 m`, unless `Plant.on("s10_no_full_lift")`).
         - Quietly send Naresh straight to hold `ShutterHandle` (`nz.start_hold_quietly(handle)`) so he marches to the bolted chain, grips it with raised arms, and hauls the shutter all the way up to `2.25 m` and holds steady!
2. **Whistle Recall (`Q / L3`):**
   - Check `PlayerRig.gd`'s whistle function (built in #9): when ANY player whistles, call `bt.on_player_whistle(self)` on `bessi_tasks`!
   - In `BessiTasks.on_player_whistle(p)`:
     - If `tea_phase == "runaway"` (unless `Plant.on("s10_whistle_ignored")`):
       - `whistle_recalls += 1`, `tea_phase = "returning"`.
       - Naresh shouts `"Okay, okay, I'm coming back! Taste it before you hand it over!"` and jogs smoothly back to `poi["store_window_out"]`.
       - When Naresh arrives within `1.2 m` of `store_window_out`, face `-X` (into the window) and set `tea_phase = "need_tea"`!

### D. Upright Carry Out, Solo TAB Partner Step-Along, Loading Bench Finish & Save/Load
1. **Solo TAB heavy-carry partner follow-step (`PlayerRig.gd` + `Carryable.gd`):**
   - In `Carryable.gd`: for `two_handed` items held by 2 players, use `SNAG_DISTANCE_COOP := 3.2` (instead of `2.4`) so real two-player doorway turns never drop unfairly.
   - In `PlayerRig.gd`: when **solo mode** (`boot.devices[1].kind != InputDevice.Kind.PAD`) and `self` is NOT the active keyboard player (`boot.active_player != index`), if `held != null and held.two_handed and held.holders.size() == 2` (unless `Plant.on("s10_no_solo_step")`):
     - Compute the active partner `other` and a gentle side-by-side target ~0.85 m beside `other` (preserving initial left/right side offset relative to `other`'s facing direction), and smoothly walk `self` toward that spot using normal `velocity` + `move_and_slide()` (no teleporting!) so a solo one-keyboard player can walk a heavy two-person crate cleanly out the doorway!
     - Keep real two-player mode (`devices[1].kind == PAD`) 100% manual!
2. **Outside Loading Bench finish (`BatteryBench`):**
   - Prompt on `battery_bench`:
     - If `st.flags.has("batteries_got")`: `"Unpacked torch battery crate"`
     - Else if crate is held by players OR within `3.2 m` of `battery_bench`: `"Unpack torch batteries on the bench"`
     - Else: `"Loading bench — bring the battery crate here"`
   - Also auto-trigger/unpack OR accept `E / X` when the crate reaches within `2.4 m` of `battery_bench` while outside (and `not Plant.on("s10_no_bench_finish")`):
     - Let's make BOTH work cleanly:
       - Pressing `E / X` on `battery_bench` when `box` is within `3.5 m` (or held by `p` within `3.5 m`), OR dropping/setting `box` right onto/beside `battery_bench` (`< 2.2 m`, outside store), unpacks it!
       - Snap `box` neatly onto the top of `battery_bench`, freeze it, tilt/pop its wooden lid open (or show glowing yellow battery cells inside!), refill BOTH players' `flashlight_seconds = 600.0`, play crisp recharge chime, set `st.flags["batteries_got"] = true`, say `"Fresh batteries loaded into both torches — plenty for the dark road ahead!"`, and tell Naresh cleanly to follow P1 again (so he lets go of the shutter and comes along for #11!).
3. **Q6 = A (Save / Load safety):**
   - In `BessiTasks._sync_store(st)` (called once on load in `_physics_process` alongside `_sync_boat(st)`):
     - If `st.flags.has("batteries_got")`: crate frozen unpacked on `battery_bench`, `tea_phase = "done"`.
     - Else if `st.flags.has("n1_slip")` (reloaded mid-shut-in!) and not `Plant.on("s10_reload_trapped")`:
       - Clear `"n1_slip"` and `"n1_tea_done"`, reset tea pot/stove/shutter to fresh closed state, place any player currently inside `inside_box` cleanly outside at `poi["store_door"] + Vector3(3.0, 0.1, +-1.0)` facing `-X`, and put Naresh outside beside them following P1!
4. **Update `Story.gd` `"batteries"` hint** to reflect the chai-for-the-shutter puzzle in Naresh's voice.

## 4. Verification before finishing Job 2
1. Compile check (`tools/run_game.sh --headless --import`) — **0 script errors!**
2. Update `t_shutter` in `PlayTest.gd` to exercise the FULL new gameplay end-to-end (arrival -> Naresh holds chain -> crouch in -> shut-in tea deal -> bad tea with Salt -> Naresh runs away -> whistle recall -> rinse at sink -> boil-over test -> rinse -> exact chai boiled -> serve at window -> Naresh opens shutter full height -> both carry crate upright out to bench -> unpack & torches refilled to 600 s -> story advances to `drum`), and run `sh tools/run_test.sh shutter,boat,step_jumps` (NO `SHOW=1`)!
3. Capture & inspect screenshots of:
   - `j2_shutter_01_naresh_hold.png` (Naresh gripping bolted chain with raised arms, shutter at crouch height)
   - `j2_shutter_02_brewing_steam.png` (stove burner glowing, rich chai liquid in pot with rising steam, Naresh visible outside window)
   - `j2_shutter_03_boilover.png` (burnt foam boil-over on stove)
   - `j2_shutter_04_bad_tea_runaway.png` (Naresh running away down the promenade after bad tea, visible through barred window!)
   - `j2_shutter_05_full_open_carry.png` (shutter raised to full standing height after right chai, both players carrying crate upright out)
   - `j2_shutter_06_bench_unpacked.png` (crate unpacked on outside loading bench, fresh batteries!)
   **Inspect EVERY screenshot with `read_file`** and fix anything off before committing!
4. Commit in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter` (branch `g19`) by exact file name with `Co-Authored-By: Gemini 4 Neon <noreply@google.com>`.
5. Write `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter\notes\shutter\job2_result.md` and report back!
