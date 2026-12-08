# Job 1 Result: Bessi Beach Layout, Props, Decoys, Lighthouse Fix, Surf & Jump Arrival

- **Working copy:** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo` (branch `g17`)
- **Commit SHA:** `fd65eff` (`photo job 1: Bessi beach layout, car park bollards, decoys, ledge, lighthouse fix, surf, jump arrival`)
- **Compile check (`tools/run_game.sh --headless --import`):** PASS — 0 script errors, 0 parse errors (both before and after Round 2 visual fixes).

---

## 1. Files Changed

1. `FindingNaresh/scripts/world/Bessi.gd`: South car park + low stone bollards + flanking boulders/shrubs + `"BESSI BEACH PROMENADE"` sign + scooters/bench/bin; ~565 m promenade (`z = 315..880`) with weathered seawall kerb and 11 open sand-access gaps; 11 unevenly spaced lived-in stalls in clusters (Radio Chai Stall at `z = 805` with radio + kettle/mugs/stools + `NareshNote`, roasted corn cart, shell & bangle shack, kite shack, bajji stall, shuttered stalls, overhead string bulbs, 11 lamp posts incl. 1 leaning + 1 dead, 25 lights total); camera stone ledge (`0.72 m` tall + `0.36 m` step stone) at `PHOTO_SPOT`; upgraded memorial (3-tier stepped base, 4 corner bollards, tapered square obelisk, relief collars, brass plaque); fixed lighthouse with proud red bands (`+0.07 m` over exact taper) and height derived from ledge eye height (`+0.25 deg`); TRUE teal kiosk (open counter, interior bulb, crooked snapped yellow `"CHAI / SNACKS"` sign) + S4 half-buried `"SUNSET CHAI"` sand signboard + shaped open-hull Boat `"07"` (`MastBoat`, `8.5 m` mast centered at exact `m2`, torn red pennant, coiled blue rope + oar); Decoy 1 (`z = 735`, `"ICE / SODA"`, Boat `"14"`, yellow pennant); Decoy 2 (`z = 505`, `"SHELLS / BALLOONS"`, Boat `"03"`, faded blue pennant); Boat 4 (`"19"`, `z = 402`, west of sightline) + 3 small unmasted boats; rolling evening surf (`z = 320..880`, wet sand strip + shader-animated foam sheet + splash/nudge/wet footprints); `reset()`.
2. `FindingNaresh/scripts/dev/DevMenu.gd`: Added `_photo_jump()` for `Puzzles -> The photo` and `Story -> photo` (van parked at `bessi_van_park` facing NNE, repaired, engine off, handbrake on, lights off; both players side-by-side on foot at `bessi_arrival` facing north; `Mood` set immediately to `0.4`; binoculars on both; `MapState` holder + napin; `Bessi.reset()` + `Roses.reset()`; `#9 The Five Roses` preserved cleanly); added `bessi_arrival`, `bessi_carpark`, `photo_ledge` to Travel menu.
3. `FindingNaresh/scripts/world/LevelLayout.gd`: Added `BESSI_CARPARK = Vector3(1843, 0, 856)` and flat terrain pad (`radius: 15.0, blend: 8.0`).
4. `FindingNaresh/scripts/world/LevelScatter.gd`: Added `_in_bessi_carpark()` post-RNG filter keeping the south car park and its SE Bessi loop approach clear of trees/rocks/undergrowth with zero scatter RNG drift anywhere else on the 4 km map.
5. `FindingNaresh/scripts/world/LevelPlaces.gd`: Replaced the rigid 45 m greybox stall/lamp/boat/casuarina grid in `_beach()` with irregular multi-tier natural casuarina clumps behind the promenade (clear of road loop, `ROSE_CENTRE` dune, and car park + approach).
6. `FindingNaresh/scripts/naresh/Naresh.gd`: Added eyes + smile (children of `Head`) and forward-facing red cap brim (child of `Cap`) in `make_figure()` so Naresh clearly faces the camera in his photo and seated poses move them automatically.
7. `FindingNaresh/scripts/player/PlayerRig.gd`: Added `nudge(vel: Vector3)` helper reusing `_shove` for the gentle surf wave push without knocking down.

---

## 2. Measured Coordinates, POIs & Clearances

- `bessi_carpark`: `(1843.0, ~1.0, 856.0)` (~233 m south of `PHOTO_SPOT`, van never appears in Naresh's photo)
- `bessi_van_park`: `(1844.2, 1.8, 857.5)`, yaw `-22.0 deg` (engine off, handbrake on, full fuel, upright)
- `bessi_arrival`: P1 `(1864.4, 1.0, 856.0)` & P2 `(1866.6, 0.8, 856.0)`, both yaw `0.0` (side-by-side facing north)
- `radio_stall`: `z = 805.0`, `bessi.radio.playing = true`, `NareshNote_bessi_radio_chai` readable via `[E]` and logged to journal
- `photo_ledge` / `photo_spot`: `(1877.4, ledge_top_y, 625.0)` — `75.2 m` north of `BessiTasks` `BatteryStore` (`STORE_Z = 700.0`, stall gap `z = 686..714` completely clear)
- `kiosk` (TRUE): `(1891.0, ground, 614.8)` (`17.0 m` along `PHOTO_DIR2 = (0.80, -0.60)`, `48.4 deg` off memorial-lighthouse line)
- `mast_boat` (TRUE Boat `"07"`): `(1911.8, ground, 599.2)` (`43.0 m` along `PHOTO_DIR2`, **`15.2 m` clear** of `BessiTasks` `UpturnedBoat` at `BOAT_Z = 585.0`)
- `naresh_photo_spot`: `~4.2 m` ahead-right of `PHOTO_SPOT` (`37 deg` E of N), clear of kiosk with open space to Naresh's left
- `memorial` / `memorial_spire`: `(1888.0, 10.56, 496.4)` (`129.0 m` ahead along lighthouse line)
- `lighthouse_lamp`: `(1905.0, 25.34, 290.0)`
- **Perspective & alignment measurements (Round 2 live run):**
  - **On `photo_ledge`** (`eye_y = 2.43 m`): `el_tip = 3.605 deg`, `el_lamp = 3.854 deg` (**`+0.249 deg`** right on spire tip), horizontal alignment `apart = [0.0000 deg, 0.0001 deg]`.
  - **Flat on promenade ground right behind ledge on exact line** (`eye_y = 1.78 m`, `-0.65 m` lower): `el_tip = 3.816 deg`, `el_lamp = 3.934 deg` (**`+0.118 deg`**, horizontal `0.0000 deg`) — gallery & lower half of lantern visibly sink behind the spire tip.
- **Lights count:** `25` (`>= 20` requirement preserved). `Roses.phase = "sunk"` on jump.

---

## 3. Live Functional Checks

- **`Puzzles -> The photo` jump:** PASS — `mood = 0.4` immediately, both players side-by-side on foot facing north (`yaw = 0.0`), both have binoculars (`[true, true]`), `MapState` holder + napin active, van parked in south car park (repaired, engine off, handbrake on), `Roses` sunk.
- **Bollard van-block test:** PASS — seated P1 in van at `(1844.2, 1.8, 857.5)` yaw `-22 deg`, started engine (`X`), held full throttle (`W`) for `3.5 s` directly at the stone bollards. Van stopped dead at `(1849.9, 1.8, 844.1)` (`0.2 km/h`, upright), front bumper pinned squarely against the `z = 840.8` stone bollard line (`blocked_inside = true`, `x = 1849.9 < east_bollard_x 1854.6`).
- **Rolling surf wading check (S3):** PASS — placed P1 at advancing wave wash (`x = 1923.3, z = 615.0`); wave triggered splash burst, splash SFX, gentle **`1.25 m`** inland push (`1923.3 -> 1922.05`), `"Cold wave! Your boots are soaked."`, and spawned dark wet footprints (`surf_prints = 2` immediately while sliding inland).

---

## 4. Screenshots Inspected (`FindingNaresh/_shots/`)

All screenshots were opened and inspected visually with `read_file`:

- `test_live_j1_01_arrival_carpark.png`: South car park pad, parked camper van, scooters, wooden bench, rusted bin, low stone bollards with yellow bands, and crisp `"BESSI BEACH PROMENADE"` signboard — all grounded, readable, zero floating.
- `test_live_j1_01b_arrival_north.png`: Round 1 caught terrain grass poking through the south promenade slab from the car park pad blend; Round 2 shrunk pad blend (`15 m / 8 m`) and raised slab clearance (`+0.14 m`) -> completely clean paving north along the stalls, kerb, and lighthouse.
- `test_live_j1_02_radio_stall.png`: Warm lit Radio Chai Stall counter with vintage red radio, brass kettle, white mugs, red teacup, and Naresh's note (`[E] Read Naresh's note`) readable and collecting into journal.
- `test_live_j1_03_decoy1.png`: South look-alike teal kiosk (`"ICE / SODA"`, closed wooden shutter, blue sign) with Boat `"14"` mast + yellow pennant aligned behind roof.
- `test_live_j1_04_decoy2.png`: North look-alike teal kiosk (`"SHELLS / BALLOONS"`) with Boat `"03"` mast + faded blue pennant and the upgraded memorial close behind it.
- `test_live_j1_05_ledge_view.png` & `test_live_j1_05c_ledge_lighthouse.png`: Standing ON `photo_ledge`, showing both (a) memorial spire + fixed bold red-banded lighthouse lamp perched squarely on the spire tip with turning beam, and (b) TRUE teal kiosk (`"CHAI / SNACKS"`) + Boat `"07"` mast & torn red flag rising dead-center behind roof.
- `j1_05b_naresh_photo.png`: Naresh's generated photo from ledge eye height — Naresh faces straight at the camera with clear eyes/smile/red cap brim, empty open space to his left for his invisible friend, both alignment pairs crisp in frame.
- `test_live_j1_06_ground_vs_ledge.png`: Standing flat on the promenade on the exact memorial-lighthouse line right behind the stone ledge (`0.65 m` lower) — stone ledge & step visible at feet, lighthouse lantern clearly drops behind the memorial spire tip, mast drifts off kiosk center.
- `test_live_j1_07_clues_closeup.png`: Round 1 caught fake dark/beige corner boxes on the cracked signs; Round 2 rebuilt both `"CHAI / SNACKS"` roof sign and half-buried `"SUNSET CHAI — FRESH TEA & BHAJJI"` sand signboard from two snapped planks -> clean, readable, grounded.
- `test_live_j1_07b_boat07.png`: Round 1 caught solid closed white gunwale lid and disc-cake rope; Round 2 rebuilt shaped open-hull Boat `"07"` with white gunwale rails, recessed dark floor, 3 wooden thwarts, bold `"07"` bow markings, wooden oar, and hollow `TorusMesh` coiled blue rope + trailing end (`[E] Inspect boat 07`).
- `test_live_j1_07c_memorial.png`: Upgraded 3-tier memorial base, corner bollards, tapered shaft, relief collar, and readable brass plaque `"IN MEMORY OF THOSE LOST TO THE COAST"`.
- `test_live_j1_08_surf.png`: Rolling white foamy surf ribbon + wet dark sand strip hugging the coastline smoothly, plus fixed bold red-and-white lighthouse clearly visible in the background.
- `test_live_j1_09_bollard_block.png`: Driver's view after 3.5 s full throttle straight into the north bollards — van halted at `0 km/h` inside the car park.

---

## 5. Parked Nits (Polish Stage)

- **Car park pad approach transition:** Natural green grass runs between the SE Bessi asphalt loop and the west car park entrance; a short gravel spur strip could be added in polish if desired (currently completely flat/clear and driveable).
- **Kiosk roof sign readability under HUD banner:** When `photo_spot` triggers immediately before inspecting the kiosk, the story toast sits near upper-center screen for 7 s; irrelevant in real play since Job 3 replaces auto-trigger with the camera/button flow.
- **Radio stall note tilt:** Currently propped at `-40 deg` beside the red teacup so it's immediately visible from standing height on the promenade; could optionally add a saucer mesh in polish.
