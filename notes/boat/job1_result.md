# Job 1 Result — Puzzle #11 ("The upturned boat"): Haul-Out Spot, Shaped Boat & Fixed Arrival Jump

**Branch:** `g20` (`D:\mine\Agentics\T3_Code_Works\FindingNaresh\boat`)
**Status:** PASS (0 compile errors, 5/5 inspected screenshots clean, 5/5 regression scenarios PASS)

## What Was Built
1. **Shaped Upturned Wooden Fishing Boat `"12"` & Terrain-Hugging Pose Helper (`FindingNaresh/scripts/world/BessiTasks.gd`):**
   - Replaced the 2-box placeholder hull with a hollow upturned wooden fishing boat matching `#8`'s craft: weathered coastal blue hull planks, pale cream gunwale stripe, dark timber keel & rub-rails, recessed dark wooden inner ribs & cross-thwarts, tapered bow/stern with dark stem post & iron bow mooring ring, crisp `"12"` bow numbers on both flanks, and a weathered dark-green fishing net with cork floats draped over the stern corner.
   - Positioned `BoatDrum` (`40 L` blue steel drum) at `(1906.1, -1.15, 585.15)` under the raised landward (`-X`) hull rim (`BOAT_REST_TILT_DEG = -20.0`) so it clearly peeks out at player eye height from arrival while remaining protected behind `boat`'s collider until launch.
   - Added `boat_pose_at(slide_m, pry_deg = 0.0)` and `apply_boat_pose(slide_m, pry_deg = 0.0)` sampling real `Landscape.ground` across width and length. Anchors the seaward gunwale on the sand at rest and eases the hull smoothly onto the real beach grade (`rot_z = -2.0 deg`, `y = -1.42 m` at `slide_m = 5.5 m`) with zero floating gap and zero detached shadow. Wired into `_slide_off()`, `_sync_boat()`, and `match_story()`.
2. **Lived-in Coastal Haul-Out Props (all strictly inside `x = 1894..1916`, `z = 574..591.5`, exposed on `BessiTasks` for Job 2):**
   - `mooring_post` (`BoatMooringPost`) + `bow_rope` (`BoatBowRope`) with `bow_rope_taut` (linking post eye-ring straight to boat bow ring) and hidden `bow_rope_loose` (coiled on sand for Job 2 swap), plus layer-4 `"Untie the bow mooring rope"` stub.
   - `sand_berm` (`BoatSandBerm`): 5 organic flattened dark-wet sand domes + embedded driftwood sticks & shells along the seaward rim, snug collider leaving `x_local = +2.9` open for Naresh's wrong-side push, plus `"Brush away the wet sand berm"` stub.
   - `pry_pivot` (`BoatPryPivot`), `pry_beam` (`BoatPryBeam`), `PryFulcrum` boulder, and red-banded wooden chock `pry_wedge` (`BoatPryWedge`) at `z_rel = -1.80` (clear of `t_boat` push spots), with inner blade tip tucked cleanly under the cream gunwale rim and `"Lean on the pry-beam"` stub.
   - `rollers: Array[Carryable]` (`BoatRoller_0..2`, `kind = "boat_roller"`, `item_name = "palm roller log"`, `two_handed = false`, `mass = 10.0`, `r = 0.14 m`, `length = 2.05 m`, dark bark rings & bevelled end caps, `_roller_spawns` stored) and `roller_slots` (`BoatRollerSlot_0..2` at `z_rel = -1.8, 0.0, +1.8`, terrain-sloped flat sand grooves + wood chock markers + `roller_slot_pos` + ground-level `RollerSlotArea` disabled automatically once `boat.is_done` so the revealed drum is always cleanly grab-targetable).
   - Overturned slatted fisherman's crate (`BoatFishermanCrate`) with Naresh's haul-out note `boat_note` (`id = "bessi_boat_haul"`), coiled hemp rope, leaned wooden oar, two battered buckets, and half-buried beach stone.
   - `gull_piling` (`BoatGullPiling`, twin mossy pilings + crossbar) + 3 perched low-poly toon sea-gulls (`boat_gulls`, `_gull_spawns`), offset along `-Z` so all 3 silhouette cleanly against the sea on arrival.
3. **Boatyard Roadside Lay-by & Signpost (`b.poi["boat_van_park"]`, `b.poi["boat_van_yaw"]`):**
   - Sampled `bessi_loop` closest to `(1842.0, 588.0)` -> `boat_van_park = (1837.52, 1.74, 589.78)`, `boat_van_yaw = +23.88 deg` (facing NNW along the paved loop road toward Coast Road north).
   - Placed weathered wooden `"BOATYARD / BEACH ACCESS"` double-sided signpost on the seaward verge (`(1843.3, y, 587.2)`). Verified visually that the grass -> open promenade gap (`z = 572..644`) -> kerb access ramp (`z = 575`) -> boat corridor has ZERO blocking trees, rocks, or stalls (no `LevelLayout` / `LevelScatter` changes needed).
4. **Fixed `DevMenu.gd` Row 11 (`"The upturned boat"`, step `"drum"`):**
   - Added `_boat_jump()` parking the van at `boat_van_park` facing north with `fuel = 14.0 L`, `engine_on = false`, `parking_brake = true`; placing P1 at `_boat_base + (-5.0, 0.1, -1.2)` and P2 at `_boat_base + (-5.0, 0.1, +1.2)` facing `+X` straight at Boat `"12"` & peeking drum; placing Naresh at `_boat_base + (-6.2, 0.1, 0.0)` following P1; setting `mood = 0.4`, `has_binoculars = true`, `flashlight_seconds = 600.0`, and resetting `BessiTasks` via `match_story()`.
   - Updated `DevMenu.PUZZLES` row 11 description and updated `t_step_jumps()` in `PlayTest.gd` to check `poi["boat_van_park"]` for `"drum"` (matching `#10`'s `bessi_van_park` check).

## Key Measurements
- `boat` (`_boat_base`): `(1906.5, -1.18, 585.0)`
- `drum` (`_drum_at`): `(1906.1, -1.15, 585.15)`
- Clearance to `#8`'s Boat `"07"` (`(1911.8, -1.32, 599.2)`): **15.16 m**
- `boat_pose_at(0.0)`: `pos = (1906.5, -0.91, 585.0)`, `rot_z = -20.0 deg`, `slope_z = -2.0 deg`
- `boat_pose_at(5.5)`: `pos = (1912.0, -1.42, 585.0)`, `rot_z = -2.0 deg` (flush on beach grade)
- `boat_van_park`: `(1837.52, 1.74, 589.78)`, `yaw = +23.88 deg`, van fuel `14.0 L`

## Verification & Timings
- **Compile check (`tools/run_game.sh --headless --import`):** PASS (`EXIT=0`, 0 `SCRIPT ERROR` / `ERROR:` lines, ~10 s).
- **Live visual inspection & screenshots (all 5 inspected via `read_file`, 0 errors in `appdata/live_run.log`):**
  - `FindingNaresh/_shots/job1_01_arrival.png`
  - `FindingNaresh/_shots/job1_02_drum_and_pry.png`
  - `FindingNaresh/_shots/job1_03_rope_note_gulls.png`
  - `FindingNaresh/_shots/job1_04_clearance_boat07.png`
  - `FindingNaresh/_shots/job1_05_van_layby.png`
- **Regression suite (`NO_CHECK=1 tools/run_test.sh boat,bessi_jumps,step_jumps,photo8_world,shutter10_world`):** **5/5 PASS, 0 failures** in 1m 33s wall time (`photo8_world` 14.7 s, `bessi_jumps` 10.0 s, `shutter10_world`, `boat` 16.0 s, `step_jumps` 27.3 s).
  - First pass caught a real interaction bug: `RollerSlotArea` (layer 4) overlapped the ray to `BoatDrum` after the boat slid off, blocking pickup in `t_boat`. Fixed by sizing `RollerSlotArea` snug at ground level and disabling `RollerSlotArea` via `_set_roller_slots_active(false)` once the boat launches.

## Notes for Job 2
- All interactive prop nodes & state hooks are ready on `BessiTasks`: `mooring_post`, `bow_rope`, `bow_rope_taut`, `bow_rope_loose`, `sand_berm`, `pry_pivot`, `pry_beam`, `pry_wedge`, `rollers` (`kind = "boat_roller"`, `_roller_spawns`), `roller_slots` (`BoatRollerSlot_0..2` with `RollerSlotArea`, `roller_slot_pos`), `boat_note`, `gull_piling`, `boat_gulls` (`_gull_spawns`).
- Use `apply_boat_pose(slide_m, pry_deg)` whenever prying the hull rim (`pry_deg > 0`) or sliding/launching the boat (`slide_m: 0 -> BOAT_SLIDE`) so terrain hugging stays exact at every frame.
- Remember to keep `_set_roller_slots_active(false)` when launched (or per-slot once a roller log is tucked in) so layer-4 areas never intercept grabbing `BoatDrum`.
