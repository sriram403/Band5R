# Job 1 (Step 1) — Puzzle #9 "The Five Roses": World, Stone-and-Red Roses in Smoke, Carvings, Fifth Rose Bowl, Camp & DevMenu Row 9

## Critical Rules
- **Working directory (ALL edits, git, and tests):** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\roses_neon` (branch `g18-neon`).
- **FAIR A/B RULE — HARD STOP:** NEVER read any `.gd` file inside `D:\mine\Agentics\T3_Code_Works\FindingNaresh\roses\`. NEVER edit or touch `..\roses` or `..\main`. Work strictly inside `D:\mine\Agentics\T3_Code_Works\FindingNaresh\roses_neon`.
- **Nothing on C:.** Run tests from `D:\mine\Agentics\T3_Code_Works\FindingNaresh\roses_neon` (never SHOW=1, always muted, behind windows).
- **No shell heredocs or `sed -i` to patch files.** Always use `edit_file` / `write_file`.
- **Do NOT start subagents.** Do all Job 1 work yourself.
- **Make it work first, keep FPS >= 100 single-view.** Disable shadows on smoke particles, plaza slabs, and small dune props; use `visibility_range_end` on small decorative props; keep particle counts lean.
- **Commit by exact file name** (`git add -- <files>`) with `Co-Authored-By: Gemini 4 Neon <noreply@google.com>` once all Job 1 tests pass and you have inspected every screenshot. Do NOT push or merge.

## Approved Visual & World Requirements (Gate 1 + Gate 2 + User Signature Visual)

### Signature Visual Direction (TOP PRIORITY)
> *"we should see this stone and red roses through the smoke — that eerie feeling would be crazy."*

- **BOTH near AND far roses MUST visibly loom through the swirling white sea-smoke** with unmistakable **dark weathered stone stems** (with sharp stone thorns, sculpted dark-stone leaves, stepped dark-stone plinths) and **deep crimson-red sculpted blooms**!
- **Why far roses vanish if you aren't careful:** piling high-alpha white billboard quads up to 35 m high washes far roses out to flat pale white.
- **Solve it from first principles:**
  1. **Height-stratified white sea-smoke:** keep thick swirling white mist hugging the plaza floor & east sandy trail (`y = 0.0 .. 5.5 m`, giving a real ~12–15 m foggy relay feel at player eye height while keeping ground silhouettes eerie), with softer, lower-alpha wispy mist ribbons drifting around the lower-mid stems (`y = 5 .. 16 m`), so the towering dark stone stems & deep crimson blooms (25–35 m up) cut stark, unmistakable silhouettes against the dusk sky AND through the mist on BOTH near and far sides of the 44 m ring!
  2. **High-contrast materials:**
     - Dark weathered stone stems/plinths/thorns/leaves: deep charcoal-slate stone (`Color(0.20, 0.19, 0.22)` to `Color(0.27, 0.25, 0.28)`), dark crevices, stepped octagonal/cylindrical stone plinths, crisp triangular/conical stone thorns along the stem, sculpted dark-stone sepal/leaves.
     - Deep crimson sculpted blooms: rich crimson-red tiered petals (`Color(0.62, 0.05, 0.08)` outer, `Color(0.78, 0.07, 0.11)` mid, `Color(0.92, 0.12, 0.16)` inner) with **subtle eerie crimson self-glow** (emission `Color(0.55, 0.04, 0.06)` at low-medium energy even while closed, brightening warmly to glowing crimson as each rose opens!) so the red blooms visibly glow/loom through thick white mist even across the full 44 m plaza!
     - Keep smoke alpha balanced (`0.22..0.34`, soft radial falloff, unshaded, `transparency = ALPHA`, `depth_draw_mode = DEPTH_DRAW_DISABLED`, `cast_shadow = OFF`) and particle count lean (~180–260 total across ground blanket + wispy ribbons) so FPS stays >= 100 fps single-view.
  3. **Post-reveal mist easing (`phase == "done"`):** once Naresh is revealed in the fifth rose, ease the plaza smoke back into a low ankle-high ring around the outer plaza edge (radius ~26–34 m, `y = 0.3..1.4 m`) so Naresh and his camp read crystal clear.

### 1. Coastal Sand-Dune Plaza & Cleared Footprint Trail
- **Clear a ~10 m half-width corridor** from `Bessi.PHOTO_SPOT` (`1877.4, 625.0`) to `ROSE_CENTRE` (`1720.0, 640.0`) so **ZERO trees or rocks** sit on Naresh's footprint path!
  - In `FindingNaresh/scripts/world/LevelScatter.gd`: add a `_in_roses_corridor(x, z)` check right alongside `_in_bessi_carpark(x, z)` (using the exact same `skip` pattern so RNG sequence for the rest of the 4 km map is NEVER perturbed!).
  - In `FindingNaresh/scripts/world/LevelPlaces.gd`: also skip any Casuarina tree within 11 m of the segment `Bessi.PHOTO_SPOT -> ROSE_CENTRE`.
- **Sand-dune hill & corridor terrain:** in `FindingNaresh/scripts/world/Landscape.gd`, tint the terrain around `ROSE_CENTRE` (dune mound) and along the cleared corridor to `PHOTO_SPOT` as warm wind-swept coastal dune sand (blending naturally into the beach sand).
- **Weathered cracked stone plaza rim & east stone steps (`LevelLandmarks.gd` `_five_roses`):**
  - Keep the plaza floor flush and walkable (`PLAZA_R = 30.0`, `PLAZA_TOP = 0.08`), styled as weathered cracked coastal stone with a segmented weathered stone rim curbing around the perimeter (leaving an open wide entrance on the east / beach-facing side!).
  - Build weathered stone steps on the east / beach-facing side of the plaza leading smoothly down onto the cleared sandy trail toward `PHOTO_SPOT` (walkable smoothly without snagging).
  - Add irregular natural coastal boulder clumps (half-sunk) & sea-grass tufts around the outer rim (never rows, never blocking the east steps or carvings, `cast_shadow = OFF` on sea-grass and small rocks).
- **Driftwood entrance post + Naresh's note (`poi["roses_entry"]`):**
  - Place `poi["roses_entry"]` right at the east dune steps (facing the plaza).
  - Beside the east steps, build a weathered driftwood post holding Naresh's note via `NareshNote.make(...)` (clearly readable at player eye height):
    `"Five stops on our road here. One stone won't stay lit unless someone holds the last one down till the next catches — good thing he's with me. - N"`

### 2. Five Pure-Stone Journey Carvings + Floor Pressure Seals + Glowing Stone Floor Channels
- **Updated journey order (`Roses.gd`):**
  - `ORDER := ["windmill", "water", "ramp", "wave", "star"]`
  - `SLOT_SYMBOL := ["ramp", "star", "windmill", "wave", "water"]`
  - Replaces cut lift bridge with an unmistakable **ramp over a broken bridge gap** pure-stone relief carving (two broken cliff/bridge abutments with a clear gap between them, an angled ramp launching upward from the left abutment, and a small arc/motion stone ridge or wheels/gap silhouette — **ZERO text labels** on any carving!).
  - Upgrade all 5 pure-stone carvings (`windmill`, `water`, `ramp`, `wave`, `star`) so each plaque looks like weathered dark-chiseled coastal stone with crisp raised/recessed stone relief clearly readable at player height (even in dusk light & mist).
- **Recessed circular stone floor pressure seals (in front of each carving):**
  - Place a recessed circular stone pressure pad (~1.1 m radius, walkable flush rim) centered directly in front of each rose's carving (`~2.0 m` in front of the plaque toward the plaza center, where a player stands to touch the carving).
  - Give each seal a clean visual state API `set_seal_state(k: int, state: String)` supporting `"idle"`, `"held"`, `"locked"`, `"warning"`:
    - `idle`: dark weathered stone disc flush with rim, subtle dormant crimson ring inlay.
    - `held`: visibly sinks ~6 cm into the recess, glows warm rose-red.
    - `locked`: seated flush/locked with bright steady crimson glow.
    - `warning`: pulses urgent bright red-orange (for Step 2's hold timer warning).
  - Store `seal_positions: Array[Vector3]` and `seals: Array` on `Roses` so Step 2 and tests can read them cleanly!
- **Glowing stone floor channels + central stone rose/compass medallion (S1):**
  - In the center of the plaza (`centre`), build a flush circular weathered-stone rose/compass medallion (~3.2 m radius, carved stone petals/rays, thin glowing crimson central ring).
  - Connect each of the 5 floor seals straight to the central medallion with recessed stone floor channels (`~0.28 m` wide, flush so players never trip).
  - Each rose's channel glows dim dark stone while closed and lights up bright glowing crimson-red from its seal into the central medallion as that rose opens/locks!

### 3. Sky-Open Flat-Unfolding Fifth Rose Bowl + Clear Evidence Camp + Fixed Naresh Packing
- **Completely fix the old dark petal-blob bug (`Roses.gd` + `LevelLandmarks.gd`):**
  - When the 5th rose (`star`) lowers (`_bring_bloom_down`):
    - Retract BOTH its tall stepped plinth (`Base`) AND its stem (`Stem`, leaves, thorns) flush down into the plaza ground (and disable both `StemShape` and the tall plinth collider so players walk smoothly right up to Naresh!).
    - Lower `naresh_seat` to **ground eye height** right at the star rose's center on the plaza (`Vector3(star.position.x, centre.y + 0.14, star.position.z)` — verify `b.poi["naresh_seat"]` matches!).
    - Unfold the 5th rose's sculpted crimson petals wide and flat-cupped at ground level into **ONE continuous, sky-open sculpted crimson rose bowl/cradle** (~6.5 m diameter, concave outer rim ~0.7–1.2 m high sloping gently down to a clean circular ground-level stone heart ~2.2 m radius — ZERO scattered floating red puddles, ZERO dark overhead blob, ZERO clipping into the camp!).
    - Naresh sits cross-legged at ground height in the lantern-lit center of the open crimson bowl, clearly visible from across the plaza!
  - Make sure `reset()` restores the 5th rose's plinth, stem, colliders, and folded overhead bloom cleanly.
- **Upgraded Evidence Camp (`Evidence.gd`):**
  - Position `camp_root` cleanly on the plaza stones just inside/in front of the fifth rose cradle (clear of the bowl's petals and clear of Naresh's seat, zero floating/sinking).
  - Build crisp, unmistakable camp props:
    - Slept-in blue sleeping bag + crumpled pillow + torch + water bottle + **used mug** (with dark coffee stain inside) + **second spotless unused mug (S3)** sitting neatly beside it (update `"bag"` description slightly if needed while keeping ZERO forbidden spoiler words: `"friend"`, `"imagin"`, `"alone"`, `"nobody"`, `"no one"`, `"lie"`!).
    - Rolled green spare sleeping bag wrapped in visibly **translucent** plastic (`TRANSPARENCY_ALPHA`, `albedo_color = Color(0.86, 0.92, 0.96, 0.36)`) with a clearly readable dangling white shop price tag (`Label3D` or crisp painted tag, e.g., `"₹ 1,499"` or `"NEW / Rs.1499"`, hanging clearly on the viewer-facing side!).
    - Tripod camera aimed toward the beach: **3 tripod legs cleanly angled and connected directly into the tripod collar/head right under the camera body** (fix the old floating/detached leg math!), camera body + lens + **blinking red 10 s self-timer lamp** (pulse emission in `_physics_process`!).
    - Open notebook on folded green jacket (clearly visible cream pages with dark ruled lines & red-crossed ink strokes on the pages).
    - Warm golden lantern casting a cozy glow on the camp and Naresh.
  - **Single trail of realistic pressed sand footprints:**
    - Start cleanly from `b.poi.get("naresh_photo_spot", b.poi["photo_spot"])` (verify exact key in `Bessi.gd`!) and curve naturally up the cleared sandy corridor and up the east stone steps (`roses_entry`) straight into camp, with ZERO trees or rocks on the trail!
    - Shape each footprint as a slightly recessed/darker boot-sole oval impression (heel + forefoot or clean boot oval) sitting flush on the ground (`+0.025 m`), alternating left/right stride (~0.75 m spacing, `t_evidence` checks gaps `0.4..1.3 m` and endpoints within 2 m of start/camp — check `t_evidence` endpoint assertion!).
  - **Fixed Naresh packing spot:**
    - Place a visible rolled backpack/duffel prop ~3.5–4.0 m off to the side of the camp (away from the notebook and player camera line), and send Naresh there when `packing` starts so he **never blocks the player's camera while reading the notebook**!

### 4. Fixed `DevMenu` Row 9 (`Puzzles -> 9. The Five Roses`)
- In `FindingNaresh/scripts/dev/DevMenu.gd`:
  - Update `PUZZLES` row 9 (`index 8`, `"The Five Roses"`) to point cleanly at `"roses"` (with updated plain description matching the Mist Relay + sea-smoke rise).
  - Add a dedicated `_roses_jump()` helper (called from `play_puzzle` for `"The Five Roses"` AND/OR `go_to_step("roses")` when appropriate — check `t_bessi_jumps` compatibility!):
    - Parks van safely in south beach car park (`bessi_van_park`, yaw `Bessi.VAN_PARK_YAW`, repaired, engine off, handbrake on, headlights off).
    - Drops both players side by side on foot at the east dune steps (`roses_entry`), facing the plaza (`ROSE_CENTRE`).
    - Sets dusk mood `0.4` immediately.
    - Gives both players binoculars, full phone battery (`1.0`), closes phone UI, gives map with napin.
    - Resets `Roses` & `Evidence`, sets story to `"roses"`, sets `photo_spot = true` so the ~15 s sea-smoke roll & Five Roses rise spectacle plays right away (tune `Roses.SMOKE_S = 7.5`, `Roses.RISE_S = 7.5` so the full roll + rise spectacle is ~15 s, while keeping `AFTER_PHOTO` intact when triggered from `photo_spot` in normal play; on `_roses_jump()` kick off smoke almost immediately with `_wait_t = 0.2`!).

### 5. Step 1 Verification & Screenshots
- Update `PlayTest.gd` `t_roses` (replace `"bridge"` -> `"ramp"` if referenced, add close-up shot `roses_ramp_carving` and `roses_entry_note` shot) and `t_evidence` (if footprint start uses `naresh_photo_spot`, verify `t_evidence` passes cleanly).
- Run compile check:
  `cd D:\mine\Agentics\T3_Code_Works\FindingNaresh\roses_neon; .\tools\godot\Godot_v4.7.1-stable_win64_console.exe --headless --path FindingNaresh --quit` -> **0 SCRIPT ERRORs**.
- Run watched tests (muted, behind windows, NO_CHECK=1, solo — no other Godot running):
  - `bash tools/run_test.sh roses,evidence,bessi_jumps` (with `NO_CHECK=1`)
  - Check FPS in the log (`>= 95 fps` target).
- **Inspect EVERY screenshot yourself** (`read_file` on PNGs in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\roses_neon\FindingNaresh\_shots\`):
  - `test_roses_up.png` — **CRITICAL CHECK:** Do BOTH near AND far roses visibly loom with dark stone stems AND deep crimson-red blooms through the swirling white sea-smoke? If far blooms wash out to pale white, tune mist height/alpha & bloom crimson emission and re-test until it looks eerie and unmistakable!
  - `test_roses_ramp_carving.png` — Is the ramp-over-broken-bridge carving unmistakable with zero text labels? Is the floor pressure seal visible in front of it?
  - `test_roses_naresh_far.png` — Is the 5th rose ONE continuous sky-open crimson bowl with Naresh visible cross-legged at ground height, mist eased to outer ring, zero dark blob?
  - `test_evidence_camp.png` — Are all camp props crisp (blue bag, 2 mugs, translucent plastic spare bag with readable price tag, tripod legs cleanly connected to camera head, blinking red timer lamp, notebook, lantern) and Naresh off to the side?
  - `test_evidence_prints.png` — Single clean trail of pressed sand footprints up the cleared sandy corridor with ZERO trees/rocks on it?
- Commit your clean Job 1 changes by exact file name (`git add -- ...`) with `Co-Authored-By: Gemini 4 Neon <noreply@google.com>`.

## Report Format (return concisely when done)
- Files changed (`git diff --stat`)
- Compile result (0 script errors)
- Test results (`roses,evidence,bessi_jumps` pass/fail counts + measured FPS)
- Exact paths of all screenshots you inspected + honest critique of what each shows
- Exact commit hash on `g18-neon`
