# Job 1: Bessi beach layout, lived-in props, look-alikes, lighthouse fix, surf, and jump arrival

**Working copy (ONLY edit files inside this folder — NEVER touch `main/`):**
`D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo` (branch `g17`, branched from `main` `bad7495`).

**Model:** Gemini 4 Neon (high).
**Time / game-minute budget:** ~35–55 min wall time, <= 6 game min (short compile + one watched live verification run taking player-height screenshots + bollard van-block check).
**Mode:** Make it work first, polish later — fix anything that blocks gameplay, movement, visibility, or checks; park minor cosmetic/engine nits in `notes/photo/job1_result.md`.

---

## 1. Read first (exact paths in `photo`)
1. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\CLAUDE.md` (project rules: built for humans, lived-in never programmatic, nothing floating or sunk, nothing on C:, test behind user's windows, watch every run).
2. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\FindingNaresh\scripts\world\Bessi.gd` (current beach arrival, promenade, lights, memorial, lighthouse, kiosk, mast boat, alignment).
3. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\FindingNaresh\scripts\world\LevelPlaces.gd` (`_beach()`, lines 166–205).
4. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\FindingNaresh\scripts\world\LevelLayout.gd` (lines 55–90: `ROSE_CENTRE`, `BESSI_LOOP_SHAPE`, `COAST`).
5. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\FindingNaresh\scripts\world\BessiTasks.gd` (`STORE_Z = 700.0`, `BOAT_Z = 585.0` — MUST keep these clear!).
6. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\FindingNaresh\scripts\world\Roses.gd` + `Evidence.gd` (lines 1–65 — do NOT break `photo_spot`, `roses`, `footprints`, or `#9`).
7. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\FindingNaresh\scripts\dev\DevMenu.gd` (`PUZZLES` row `"The photo"`, `STEP_PLACES["photo"]`, `go_to_step`, `reset_way_out`).
8. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\FindingNaresh\scripts\world\NareshNote.gd` (how Naresh notes are placed and read).
9. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\notes\ROUGH_NOTES.md` (last 20 entries of `Assumed -> reality -> fix`).

---

## 2. What Job 1 builds (and what stays for Jobs 2 & 3)

**IN SCOPE for Job 1:** the physical Bessi beach world, props, landmarks, look-alikes, camera ledge, Naresh's stand-in spot POI, fixed lighthouse, rolling surf, south car park + bollards, Naresh's note at the radio stall, and clean `Puzzles -> The photo` jump arrival.
**NOT IN SCOPE for Job 1 (leave for Jobs 2 & 3):** phone UI / camera viewfinder / photo zoom / battery / van charger (Job 2), buried stone button 2 s click logic / photo matching / flash dazzle (Job 3). Keep existing `_photo_story` compiling and working cleanly for now!

### A. South beach car park + low stone bollards (keeping the van out of the beach & photo)
- Place a flat, lived-in **south beach car park** at the south end of the promenade (`z ≈ 835..875`, inland side of the promenade near `shore_x(z) - 68` to `-82`, cleanly reachable from the Bessi road loop and well ~220 m south of `PHOTO_SPOT` `(1871, 620)` so the parked van is NEVER in Naresh's photo!).
- Include: paved parking pad flush with the ground, a weathered coastal signboard `"BESSI BEACH PROMENADE"`, 1–2 parked block-out scooters/bicycles, a rusted trash bin, and a wooden bench.
- Place a line of **low stone bollards** (height ~0.85 m, radius ~0.22 m, spaced ~1.7 m center-to-center — wide enough for players to walk freely between them, narrow enough that the ~2.2 m-wide van is physically blocked!) along the seaward/north edges of the car park (plus flanking bushes/boulders/posts where needed so you can't just drive around the bollards onto the promenade or sand).
- Save POIs: `b.poi["bessi_carpark"]`, `b.poi["bessi_van_park"]`, `b.poi["bessi_arrival"]` (on foot on the south promenade beside the parked van, facing north along the promenade!).

### B. Fix `Puzzles -> The photo` jump (`DevMenu.gd`)
- Update `DevMenu.gd` so `Puzzles -> The photo` (and `Story -> photo`) parks the van cleanly in the south car park (`bessi_van_park`, facing north/east cleanly, handbrake on, repaired, engine off) and drops BOTH players **on foot at `bessi_arrival` on the south promenade beside the van, facing north up the promenade** (side by side, NOT staring into the back of each other's head!).
- Set `Mood` immediately to `0.4` (dusk) on the jump (so it's dusk right away), give both players binoculars (`BINOCULAR_STEPS`), ensure `MapState` has a holder + napin, and reset `Bessi` puzzle state cleanly (`photo_sent`, `photo_spot` cleared when jumping via Puzzles tab, `Roses` sunk).

### C. Lived-in ~500 m Bessi promenade (`LevelPlaces._beach` + `Bessi.gd`)
- Replace the rigid programmatic 45 m grid of identical boxes in `LevelPlaces._beach` (and matching lights in `Bessi._stall_lights`):
  - Keep the walkable promenade (`z = 315..880`, tilted to follow sand cleanly with no trip lips), and add a **low weathered stone seawall kerb** (~0.45 m tall) along its seaward edge with **wide open steps / gaps every ~55–70 m** down to the sand so players walk on/off easily.
  - Replace the 14 identical cubes with **~10–12 unevenly spaced, lived-in beach stalls** in natural clusters along the inland edge of the promenade (keeping `STORE_Z = 700.0` completely clear for `BessiTasks`'s BatteryStore!). Vary colours, sizes, roofs, shutters, and props:
    - **The Radio Chai Stall** (near the south arrival, e.g. `z ≈ 805` — NOT right on top of the memorial! Move `RADIO_STALL` / `poi["radio_stall"]` here so players encounter it naturally as they walk north from the car park!): open counter with a brass/steel tea kettle, mugs, wooden stools, warm awning light, the softly playing old radio (`radio_tune.wav`), AND **Naresh's note (`NareshNote`)** resting on the counter under a teacup:
      - Text: `"Best tea on the beach. My friend took our picture further down the walk, where the lighthouse lamp sits right on the memorial's point. Still trying to get the boat's mast right behind the kiosk roof. - N"`
      - Register cleanly with `NareshNote` (check `NareshNote.gd` API so it collects into the journal!).
    - Other varied stalls along the promenade: a **roasted corn cart** with warm glowing coals/canopy, a **shell & bangle shack** with an open shelf, **shuttered closed snack stalls**, **crooked plastic chairs**, **wooden beach benches**, **rusted bins**, **unevenly spaced lamp posts** (some warm lit, one slightly leaning, one dead), and **warm overhead string bulbs** between a couple stall clusters.
    - Replace the two rigid rows of cone casuarinas behind the promenade with **irregular natural clumps** of varied heights and leans (never a straight row or grid, and keeping the road loop + `ROSE_CENTRE` dune path completely clear!).

### D. 3 look-alike teal kiosks + 4 masted fishing boats + up-close sand clues (S4) + camera stone ledge + Naresh's stand-in spot
- Keep `PHOTO_SPOT` near `(1871, 620)` (or adjust slightly only if needed to sit cleanly on the seaward promenade edge — keep it clear of `STORE_Z = 700.0` and `BOAT_Z = 585.0`!).
- **Camera Stone Ledge (`b.poi["photo_ledge"]`):** right at `PHOTO_SPOT`, build a weathered **stone seawall perch / bench ledge** (~0.60 m tall, ~2.4 m × 1.1 m flat walkable top, with a low ~0.30 m step stone beside it so players can easily step or jump onto it!).
  - **Crucial perspective geometry:** Compute the lighthouse tower height (`_lighthouse`) from the **LEDGE eye height** (`ledge_top_y + PlayerRig.STAND_HEIGHT - 0.16`) so that:
    - Standing **ON the ledge** at `PHOTO_SPOT`: the lighthouse lantern sits **right on the tip** of the memorial spire (e.g. `+0.25°` to `+0.35°` above tip)!
    - Standing **FLAT ON THE GROUND** beside the ledge (0.60 m lower): the lighthouse lantern clearly drops/clips noticeably behind or below the spire tip!
  - Update `photo_xf` origin to use the **ledge eye height** (`ledge_top + Vector3.UP * (PlayerRig.STAND_HEIGHT - 0.16)`).
- **Naresh's Stand-In Spot (`b.poi["naresh_photo_spot"]`):** ~4.2 m ahead-right of `PHOTO_SPOT` (clear of the kiosk, on the flat promenade/sand edge, with empty open space beside him so he looks like he left room for an invisible friend). Make sure `_take_photo` places `PhotoNaresh` at `naresh_photo_spot` facing the camera (and make Naresh's figure have a clear front face/eyes or cap brim facing forward so he doesn't look turned backwards!).
- **TRUE Teal Kiosk & TRUE Masted Boat** (crossing the memorial-lighthouse line at `PHOTO_SPOT` at ~45–55°):
  - **TRUE Kiosk** (`~16–18 m` NE of `PHOTO_SPOT` along `PHOTO_DIR2`): weathered teal-painted stall with **an open counter window facing the promenade** (so its warm interior bulb lights the counter naturally instead of glaring off a solid wall!), slanted pale corrugated roof, and a **crooked yellow `"CHAI / SNACKS"` signboard** mounted on the roof edge.
  - **S4 Close-up clue by TRUE Kiosk:** a **wind-knocked painted signboard** lying half-buried in the sand ~2.5 m beside the kiosk (`[E]` to read: *"SUNSET CHAI — FRESH TEA & BHAJJI. A corner of the yellow board is cracked off."* — matching the cracked/crooked look in Naresh's photo!).
  - **TRUE Masted Boat (`MastBoat`)** (`~42–46 m` NE of `PHOTO_SPOT` along `PHOTO_DIR2`, clear of `BOAT_Z = 585.0`!): weathered **blue-and-white wooden fishing boat** (shaped hull, bow, gunwale, thwarts — NOT a plain orange rectangle!), painted **`"07"`** on the bow (readable up close with `[E]` or eye: *"Boat 07 — faded blue and white, coiled blue rope in the sand."*), coiled blue rope & wooden oar beside it, stepped wooden mast (`~8.5 m` tall) with a **torn red cloth pennant** at the top that rises cleanly straight behind the TRUE kiosk's roof when viewed from `photo_ledge`!
- **2 Convincing Decoy Spots + Extra Boats (creating real detective work!):**
  - **Decoy 1 (South, around `z ≈ 735`):** a look-alike teal kiosk (`"ICE / SODA"` sign with blue trim, closed shutter) + a masted fishing boat (`"14"`, orange-and-white hull, **yellow pennant**) placed on a tempting near-alignment line (~45° NE) — from behind Decoy 1, the mast lines up with the roof, **but the lighthouse sits way off to the right of the memorial spire**!
  - **Decoy 2 (North, around `z ≈ 495`):** a look-alike teal kiosk (`"SHELLS / BALLOONS"` sign) + a masted fishing boat (`"03"`, dark green-and-white hull, **faded blue pennant**) — close to the memorial, tempting alignment, **but wrong markings, wrong pennant, and the lighthouse climbs way above the memorial spire**!
  - **Boat 4 (extra masted boat near `z ≈ 400`, plus 2–3 small unmasted fishing boats with nets/buoys scattered naturally along the sand)** — never in a rigid line, never overlapping `BOAT_Z = 585.0` or `memorial`!

### E. Memorial upgrade & Fixed Red-and-White Lighthouse
- **Memorial (`_memorial`):** keep its exact spire tip alignment (`memorial_spire`) while upgrading the silhouette: wider weathered stone stepped base, low corner bollards/plinth trim, tapered stone column with subtle relief band, pointed stone spire, and a small readable brass memorial plaque at the base (`[E]`: *"In memory of those lost to the coast."*).
- **Lighthouse (`_lighthouse`):**
  - **FIX THE SUNK RED BANDS:** at each band fraction `f` (e.g. `0.28, 0.58`), compute the tower's exact radius at the band's bottom (`f - half_h`) and top (`f + half_h`) using `lerpf(2.6, 1.7, ...)`, and add `+0.06` m to BOTH `bottom_radius` and `top_radius` so the bold red bands stand cleanly proud of the white tower and are clearly visible from 330 m away!
  - Keep the turning warm beam (`BEAM_TURN = 8.0`) clearly readable against the dusk sky (tune alpha/cone slightly if too faint, zero solid-grey cone artifact).

### F. Rolling evening surf at the waterline (S3)
- Add a clean animated surf/foam strip running along the beach waterline (`z = 320..880`, following `shore_x(z)`):
  - Gently washes ~3.5 m up and down the wet sand on an ~8 s sine cycle (soft foamy white strip following the coast contour, wet dark sand band underneath).
  - If a player on foot wades into the advancing wave edge (within the wet wash while the wave surges in, with a ~3 s per-player cooldown), trigger:
    - a brief water-splash particle burst + splash sound (`Sfx` — reuse an existing splash/water sound or add a tiny clean wav if needed),
    - a gentle nudge (~1.2 m inland, `knock` or velocity impulse without tumbling violently) + short feedback line (`"Cold wave! Your boots are soaked."`),
    - and drop a few temporary dark wet footprints behind them for ~5 seconds.

---

## 3. Verification (MUST run and inspect before committing!)
1. Compile check first: `tools/run_game.sh --headless --import` -> 0 script errors.
2. Check existing `BessiTasks` (`STORE_Z = 700`, `BOAT_Z = 585`) and `Roses` (`ROSE_CENTRE`, `photo_spot`) weren't broken or overlapped.
3. Run ONE short watched live inspection in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo` (muted, behind windows, nothing on C:, clean `--quit` at end), taking player-height screenshots into `FindingNaresh/_shots/`:
   - `j1_01_arrival_carpark.png`: arrival on south promenade beside parked van + stone bollards + sign.
   - `j1_02_radio_stall.png`: radio chai stall + Naresh's note visible/readable.
   - `j1_03_decoy1.png` & `j1_04_decoy2.png`: both look-alike kiosks & boats from player height.
   - `j1_05_ledge_view.png`: standing ON `photo_ledge` looking north-northeast showing (a) memorial spire + fixed red-banded lighthouse lamp perched on the spire tip, AND (b) true teal kiosk + boat `"07"` mast & torn red flag rising behind its roof.
   - `j1_06_ground_vs_ledge.png`: standing FLAT on the ground beside the ledge looking at memorial + lighthouse (proving height difference is visibly clear!).
   - `j1_07_clues_closeup.png`: close-up of true kiosk crooked signboard / fallen sand signboard + boat `"07"` & coiled blue rope.
   - `j1_08_surf.png`: surf strip along the waterline.
   - Plus drive the van straight at the south car park bollards for ~3 s in live mode and confirm it is physically blocked from entering the promenade!
4. **LOOK AT EVERY SINGLE SCREENSHOT YOURSELF** using `read_file`! Fix anything floating, sunk, blocking, or unreadable before finishing.
5. Commit your changes on branch `g17` in `../photo` by exact file name (`git add -- <files>`), NEVER push, NEVER touch `main/`.
6. Write a concise summary in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\photo\notes\photo\job1_result.md` listing: files changed, commit SHA, measured coordinates/POIs, bollard van-block result, surf check result, every screenshot path + what you saw, and any parked nits.
