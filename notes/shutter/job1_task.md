# Job 1 — Lived-in Bessi Stores, Bolted Chain Pulley, Chai Kitchen Props & Fixed Arrival Jump

**Worktree:** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter` (branch `g19`, NEVER touch `main/`!)
**Model:** Gemini 4 Neon (high), fresh subagent.
**Target time:** ~25–35 min.
**Rule reminders:** Nothing on `C:`. Never use `SHOW=1` (stay behind windows, muted). Always run compile check after edits. Commit by exact file names (`git add -- <files>`) with `Co-Authored-By: Gemini 4 Neon <noreply@google.com>`. Never merge or push.

## 1. Context (read these files first)
- `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter\FindingNaresh\scripts\world\BessiTasks.gd`
- `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter\FindingNaresh\scripts\world\Bessi.gd` (around `STORE_Z = 700.0`, `_promenade`, `_stalls_and_lamps`, `VAN_PARK_YAW`, `bessi_van_park`)
- `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter\FindingNaresh\scripts\dev\DevMenu.gd` (`PUZZLES` row 10, `STEP_PLACES["batteries"]`, `go_to_step`, `_roses_jump`, `play_puzzle`)
- `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter\FindingNaresh\scripts\world\Workable.gd`
- `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter\FindingNaresh\scripts\core\Plant.gd` (see how `#8`/`#9` plants are named)

## 2. What to build in Job 1 (Environment, Props, Colliders, Arrival Jump — NO tea state machine yet, Job 2 wires mechanics!)

### A. Replace the tiny bare red box in `BessiTasks.gd` with a spacious, lived-in **Bessi Stores**
- Keep **#11 (`_boat` / `UpturnedBoat` / `BoatDrum`) 100% untouched!**
- Keep `STORE_Z := 700.0` (fits inside Bessi's reserved `z = 686..714` promenade slot, zero overlap with `ShellBangleShack` at `z = 668`, `LampPost7` at `z = 725`, `SouthSodaStall` at `z = 751`, or `Bin_676`).
- **Dimensions & floor:**
  - Spacious coastal shop: `STORE := Vector3(6.5, 3.4, 7.6)` (depth `x = 6.5 m`, height `y = 3.4 m`, width `z = 7.6 m`).
  - Front wall (`+X`) sits right at the promenade's landward edge (`shore_x(STORE_Z) - 56.0`), extending inland (`-X`).
  - **Proper tiled concrete floor** (checker/tiled subtle two-tone concrete slab, `StaticBody3D` + collider) whose top sits cleanly flush with or slightly above the highest terrain point across the store's 4 corners AND meets the promenade paving via a **smooth wide concrete threshold ramp** across the shutter doorway — ZERO bare grass inside, ZERO floating walls, ZERO step-snags! Sink foundation skirt ~0.8 m below the floor.
  - Keep walls thick (`0.22 m`), weathered coastal plaster (warm cream upper / muted coastal terracotta dado lower), solid roof, timber fascia, overhanging slanted **timber front awning** with support posts (well clear of shutter & window!), warm hanging **porch bulb + `OmniLight3D`**, and a framed **painted timber signboard** above the awning/header: `"BESSI STORES"` / `"CHAI · TORCHES · BATTERIES"`.
- **Front wall layout (`+X`, facing the promenade & sea):**
  1. **Wide rolling steel shutter doorway** centered at `z_local = -1.35`, width `2.9 m` (`z_local = -2.80 .. +0.10`), clear opening height `2.35 m`:
     - Keep `SHUTTER_CROUCH := 1.28` (crouch height when Naresh first holds it) and `SHUTTER_FULL := 2.25` (full standing walk-out height after the right chai!).
     - Corrugated steel shutter with horizontal ribs, bottom steel angle bar + red-painted pull lip, side steel guide tracks (`ShutterTrackL/R`) bolted to the doorway jambs, and an upper **shutter roller drum hood** at `y = 2.45..3.0` so the shutter visibly rolls cleanly into the hood (no weird floating collider poking through the roof — or keep visual slats clipping cleanly into the hood while collider rises cleanly).
     - Keep `handle.on_amount` working smoothly with a `shutter_max_lift` property (default `SHUTTER_CROUCH` until Job 2 raises it to `SHUTTER_FULL` after right tea) so existing `t_shutter` still works cleanly!
  2. **Wall-mounted iron chain-pulley box (`ShutterHandle`, `Workable`)** bolted solidly onto the front concrete pillar right beside the shutter (`z_local = +0.50`, `x_local = +hx + 0.08`):
     - NO floating yellow stick! Build a dark steel wall-mounted gearbox housing bolted with brackets onto the pillar at `y = 1.9 m`, sprocket wheel, and a **hanging vertical metal chain loop** (`y = 0.75..1.90 m`) with a bright brass/yellow pull ring grip at `y = 1.15 m`.
     - `handle.stand` set cleanly in front of the chain on the promenade (`Vector3(0.95, 0, 0)`), collision box cleanly enclosing the chain & grip so `V / D-Up` and `E / X` target it effortlessly.
  3. **Barred serving window (`TeaWindow`)** on the front wall right beside the chain pulley (`z_local = +2.10`, opening width `1.5 m`, sill at `y = 1.05 m`, top at `y = 2.15 m`):
     - Real cut-out opening in the front wall (solid wall below sill `0..1.05`, solid header above `2.15..3.4`, solid jamb pillars on both sides) so players inside can look **straight through the window out onto the promenade and sea** and clearly see Naresh standing outside!
     - 4 vertical dark iron bars (spaced ~0.32 m apart, thin enough for crisp sightlines) + wooden serving sill ledge extending slightly inside & outside + a small pass-through gap at sill level (`y = 1.05..1.35`) where a teacup slides across!
     - Place a dedicated interactable collider node (`TeaWindowServe`, layer 4 so it never blocks walking or sight, with prompt `"Serving window"` placeholder for Job 2).
- **Interior layout (spacious, readable, warm dim lighting — NO blackout!):**
  - Dim cosy warm interior ceiling bulb (`OmniLight3D`, `energy = 0.75`, `omni_range = 7.5`, warm `Color(1.0, 0.82, 0.56)`) hanging on a cord from the ceiling — readable without torches, while switching on torches (`F / Y`) illuminates jar labels sharply!
  - **Tea counter (front-south, right under the barred serving window, `z_local = +0.75..+3.45`, `x_local = +1.55..+2.95`):**
    - Solid timber counter (`y = 0.90 m` top) with clean walking aisle (`>= 1.8 m` wide!) between the counter and the back shelves.
    - **Gas/kerosene stove (`TeaStove`):** cast-iron burner stand on the counter (`x_local = +2.25, z_local = +1.45`), red control knob, and a glowing burner ring mesh (`BurnerGlow`, hidden by default for Job 2 to toggle).
    - **Steel boiling pot (`TeaPot`):** stainless pot with handle sitting on the stove grate, inner **liquid disc mesh (`PotLiquid`)** (hidden when empty, colour updated by Job 2), and a **boil-over foam/scorch ring (`BoilFoam`)** + **steam node (`SteamRoot`)** ready for Job 2!
    - **Clean ceramic tea cups (`TeaCups`):** neat stack of 3 small cream/terracotta chai cups on the counter beside the stove (`x_local = +2.25, z_local = +2.25`).
    - **Shop sink & brass tap (`TeaSink`):** inset steel wash basin & curved brass faucet at the south end of the counter (`x_local = +1.35, z_local = +3.10`, facing `-Z` into the aisle) for rinsing ruined batches.
    - **Brass cash tin & Naresh's funny IOU note (`StoreIOUNote`):** at the window end of the counter (`x_local = +2.45, z_local = +2.90`), readable with `E / X`: `"Borrowed the torch batteries — my friend says we'll pay you back after the storm! — N"`.
  - **Weathered Wall Chai Recipe Card (`RecipeCard`):** mounted at eye height (`y = 1.55 m`) on the south interior wall (`z_local = +3.55, x_local = +0.20`, facing `-Z`):
    - Framed wooden recipe board with legible `Label3D` AND interactable (`E / X` to read clearly):
      `"BESSI STORES CHAI\n2 Water  ·  2 Assam Tea  ·  2 Milk\nBoil till steaming — turn off before it boils over!\nSugar & spice to customer's taste."`
  - **Pantry shelves & 7 distinct, clearly labelled ingredient jars/tins** (along the back wall `x_local = -2.85`, south half `z_local = +0.50..+3.30`, plus water pitcher on counter/shelf, generously spaced `>= 0.52 m` apart so raycast targeting NEVER mis-hits a neighbour!):
    1. `Ingredient_water` — tall stainless **Water Jug** (`"WATER"`)
    2. `Ingredient_tea` — red rectangular **Assam Tea Tin** (`"ASSAM TEA"`)
    3. `Ingredient_milk` — steel **Milk Can** with blue band (`"MILK"`)
    4. `Ingredient_sugar` — white ceramic jar (`"SUGAR"`)
    5. `Ingredient_salt` — look-alike white ceramic jar (`"SALT"`, decoy! Placed right beside Sugar with subtle grey cap/label so you actually look!)
    6. `Ingredient_ginger` — warm ochre spice tin (`"GINGER"`)
    7. `Ingredient_chilli` — look-alike reddish-ochre spice tin (`"CHILLI"`, decoy! Placed right beside Ginger!)
    - Each ingredient is a `StaticBody3D` (layer 4 or standard with clear box collider) with front-facing crisp `Label3D` readable at standing & torch distance and metadata `ingredient_id` (`"water"`, `"tea"`, `"milk"`, `"sugar"`, `"salt"`, `"ginger"`, `"chilli"`) ready for Job 2!
  - **Back-north stockroom pallet & Heavy Battery Crate (`BatteryBox`, `Carryable`):**
    - Directly aligned with the shutter doorway (`x_local = -1.90, z_local = -1.35`) so carrying it straight out `+X` has a 100% clear path!
    - Low wooden shipping pallet on the tiled floor (`height = 0.14 m`).
    - Upgraded sturdy wooden-and-steel **Battery Crate** (`0.88 x 0.46 x 0.58 m`, timber slats, dark iron corner brackets, rope side grips, yellow hazard stripe, AND `"TORCH BATTERIES"` label facing **`+X` toward the doorway** AND `-X` so it's readable from both sides!).
  - **Outside wooden loading bench (`BatteryBench`):**
    - Placed neatly on the promenade outside to the north-front of the store (`x_local = +hx + 3.2, z_local = -2.8`, well clear of Naresh & doorway) with a subtle stencilled plate `"LOAD / UNPACK"` — Job 2 uses this as the real crate drop-off & torch refill station!
  - **Lived-in coastal props (never blocking walkways or colliders!):**
    - North interior wall (`z_local = -3.45`): coiled rope on pegs, stacked green/red provision crates, hanging spare torch, broom leaning in the back corner.
    - Exterior beside porch: two stacked plastic soda crates & a faded stool near the serving window.
  - **Export/store useful references & POIs on `BessiTasks` and `b.poi`:**
    - Keep `store`, `shutter`, `handle`, `box`, `inside_box` (updated to match the new `6.5 x 7.6` interior floor!).
    - Add refs: `tea_window`, `tea_stove`, `tea_pot`, `pot_liquid`, `boil_foam`, `steam_root`, `burner_glow`, `tea_cups`, `tea_sink`, `battery_bench`, `recipe_card`, `iou_note`, `ingredient_nodes` (dict `id -> StaticBody3D`), `shutter_max_lift` (float, defaults to `SHUTTER_CROUCH`).
    - Add POIs: `store`, `store_door` (promenade right in front of shutter), `store_handle` (world pos of chain grip), `battery_box`, `store_window_in`, `store_window_out`, `store_stove`, `store_pot`, `store_sink`, `store_bench`, `store_recipe`, `store_iou`, `store_runaway` (~25 m north along the promenade at `z = 674.0`, clear of stalls and benches!).

### B. Fix `DevMenu.gd` arrival jump (`_shutter_jump()`) & puzzle description
- Update `DevMenu.PUZZLES` row 10 description to reflect the new chai-and-shutter puzzle (plain words).
- Add `_shutter_jump()` in `DevMenu.gd` (called from `go_to_step("batteries")` and `play_puzzle` for `"The store shutter"`, modeled directly on `_roses_jump()`):
  - Park the van cleanly in `bessi_van_park` (south beach car park, `Bessi.VAN_PARK_YAW`, engine off, handbrake on, headlights off — unless `Plant.on("s10_jump_van_behind")`, which puts it at the old hillside spot so Job 3 can prove the check!).
  - Place P1 and P2 side by side on foot on the promenade (`store_door + Vector3(3.4, 0, -1.1)` and `+1.1`), **facing `-X` straight at Bessi Stores** (so neither stares into the other's back or out to sea!).
  - Place Naresh cleanly beside them (`store_door + Vector3(2.8, 0, 2.3)`), standing (`sitting = false`), `leader = p1`, `state = FOLLOW`.
  - Set dusk mood `0.4`, `has_binoculars = true`, map + napin ready, close phones, set both players' `flashlight_seconds = 120.0` (partial charge so torches work inside AND refilling to `600.0` is meaningful!), and reset `BessiTasks` #10 cleanly (clear `"n1_slip"`, `"batteries_got"`, call `bt.match_story()`).
- Check `PlayTest.gd` `t_step_jumps` line 20078: for `id == "batteries"`, allow `van_near` to check `c.global_position.distance_to(poi["bessi_van_park"]) < 15.0` (since the user specifically chose Q4=A: van parked neatly in the south car park for #10!). Also add a plant flag check if needed (Job 3 will add full `Plant.gd` entries).

## 3. Verification before finishing Job 1
1. Run compile check (`tools/run_game.sh --headless --import`) — **0 script errors!**
2. Run a short watched `live` session behind windows (muted, clean `--quit`) to verify:
   - `DevMenu -> Puzzles -> 10. The store shutter` arrives cleanly facing the store, van in south car park, Naresh beside players.
   - Capture player-height screenshots in `FindingNaresh/_shots/`:
     - `j1_shutter_01_arrival.png` (arrival view facing store exterior, awning, sign, chain pulley, window)
     - `j1_shutter_02_pulley_window.png` (close-up of bolted chain pulley + barred serving window + outside bench)
     - `j1_shutter_03_interior_counter.png` (inside view: stove, pot, cups, sink, barred window looking out at Naresh, recipe card, IOU note)
     - `j1_shutter_04_shelves_jars.png` (close-up of the 7 labelled ingredient jars including Sugar/Salt & Ginger/Chilli decoys)
     - `j1_shutter_05_battery_crate.png` (back pallet, front-labelled Battery Crate, clear exit line to shutter)
   - **INSPECT EVERY SINGLE SCREENSHOT YOURSELF** with `read_file`! Fix anything floating, sunk, unreadable, overlapping, or cramped before finishing!
3. Run `tools/run_test.sh shutter,boat` (NO `SHOW=1`) to confirm existing `shutter` and `boat` tests still compile & pass with our new store!
4. Commit your changes in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter` (branch `g19`) by exact file name with `Co-Authored-By: Gemini 4 Neon <noreply@google.com>`.
5. Write a crisp summary to `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter\notes\shutter\job1_result.md` (files changed, commit hash, screenshot paths & what you checked, test results, any notes for Job 2) and reply back to the parent!
