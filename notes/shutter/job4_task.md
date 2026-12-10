# Job 4 — Full Real-Input Co-op Watched Walk & Unbroken 25 fps Clean Recorded Video

**Worktree:** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter` (branch `g19`, NEVER touch `main/`!)
**Model:** Gemini 4 Neon (high), fresh subagent.
**Target time:** ~20–30 min.
**Rule reminders:** Nothing on `C:`. Never use `SHOW=1` (stay behind windows, muted). **CLEAN RUN ONLY** in the video (no deliberate mistakes — mistakes are already 11/11 proved by Job 3!). **ZERO teleports** (`place_player`) during play — real keyboard + controller inputs only! Commit by exact file names (`git add -- <files>`) with `Co-Authored-By: Gemini 4 Neon <noreply@google.com>`. Never merge or push.

## 1. Context (read these files first)
- `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter\tools\live\make_roses9.py` (exact template for walk generator, pad setup, split-screen, and clean menu jump!)
- `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter\tools\record_walk.sh` (how Movie Maker records `--fresh` 25 fps video & ffmpeg encodes MP4)
- `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter\notes\shutter\job2_result.md` & `job3_result.md` (exact POIs, timing, node names)

## 2. What to build & record in Job 4

### A. Write `tools/live/make_shutter10.py` and generate `tools/live/shutter10.json`
Design a crisp, natural, **100% real-input split-screen co-op clean walk (~1.5 to 2.5 minutes)** at **1x speed** showcasing every visual & interactive beat of Puzzle #10 ("Chai for the Shutter"):
1. **Setup / Jump (trimmed from final video):** Connect P2 gamepad (`p2_pad`), open `DevMenu -> Puzzles -> 10. The store shutter` (`menu` tab `"Puzzles"`, row `"The store shutter"`), settle `0.5 s` — both players start side-by-side on the promenade facing **Bessi Stores**, Naresh beside them, van in the south car park.
2. **Beat 1 — Arrival & Command Naresh to Hold (`V`):**
   - P1 pans briefly across the Bessi Stores facade & bolted chain pulley, walks up slightly and commands Naresh (`job` `"hold"` on `poi:store_handle`).
   - Wait until Naresh walks to the chain pulley, raises both arms gripping the brass pull ring, and lifts the shutter to crouch height (`handle.amount >= 0.99`, `~1.28 m`).
3. **Beat 2 — Both Crouch In & Quiet Shut-In:**
   - Both P1 (`CTRL` down) and P2 (`pad B` down) crouch and walk smoothly under the shutter into **Bessi Stores** (align cleanly through the doorway center `z_local = -1.35`, then stand up inside!).
   - Both look around the tiled interior & Battery Crate while waiting ~2 s for Naresh's quiet shut-in (`st.flags.has("n1_slip")` and `handle.amount <= 0.02`, shutter slams shut, Naresh moves outside the barred serving window and calls out his chai order: 2 Sugar — NOT salt! — and 1 Ginger!).
4. **Beat 3 — Split Co-op Chai Brewing (both players working in parallel!):**
   - P1 turns on torch (`F`), reads the wall **Chai Recipe Card** (`E`), then walks to the pantry shelves and adds the base recipe (**2 Water, 2 Assam Tea, 2 Milk** — pressing `E` cleanly on each jar!).
   - Meanwhile P2 checks **Naresh's IOU note** (`X`) and talks to Naresh at the barred serving window (`X`), then switches on torch (`Y`) and walks to the pantry shelves to add Naresh's order (**2 Sugar** — carefully skipping Salt! — and **1 Ginger** — skipping Chilli!).
   - *(Notice how awesome that looks in split-screen: both players moving simultaneously around the cosy shop with torches, splitting the recipe just like real couch co-op!)*
5. **Beat 4 — Boil on the Stove & Pour Cup:**
   - P1 walks to `TeaStove`, turns the stove ON (`E`) — orange flame ring glows under the pot, chai liquid gleams golden-brown, steam puffs rise!
   - Wait ~5.5 s until `tea_boil_state == "ready"` (`"The chai is steaming hot! Turn off the stove before it boils over!"`), then P1 turns the stove **OFF** (`E`) cleanly before boil-over!
   - P1 walks to `TeaCups`, presses `E` to pour a steaming ceramic `TeaCup` into hand.
6. **Beat 5 — Serve at the Barred Window & Full-Height Shutter Lift:**
   - P1 walks to `TeaWindowServe` facing Naresh through the iron bars and presses `E` to hand him the cup!
   - Watch Naresh raise the cup and sip (`1.4 s`), cheer (`"OH! Now THAT'S proper Bessi chai! Best cup all week! Stand back — I've got the shutter!"`), march to the bolted chain pulley, and haul the shutter **all the way up to full standing height (`2.25 m`, `shutter.position.y >= 2.15`)**!
7. **Beat 6 — Upright Two-Person Carry Out & Outside Loading Bench Unpack:**
   - Both P1 and P2 walk to opposite sides of the `BatteryBox` on the back stockroom pallet (facing `+X` toward the wide-open doorway), grab it (`E` and `pad X`, confirming `box.holders.size() == 2`), wait `0.35 s` to lift smoothly, then walk **together** straight out through the full-height doorway (`+X`, NO crouch needed, ZERO snag!) over to `BatteryBench` (`LOAD / UNPACK`)!
   - Unpack on `BatteryBench` (snaps crate onto bench, lid pops open showing 6 yellow D-cell batteries, both torches refill to `600.0 s`, `st.flags["batteries_got"] == true`, story advances cleanly to `"drum"` / #11, Naresh follows!).
   - Hold ~2.5 s admiring the unpacked battery crate on the bench + Naresh beside it, then finish cleanly!

### B. Verify First with `tools/play_walk.sh`, Then Record Fresh 25 fps Video!
1. Run `sh tools/play_walk.sh shutter10 --fresh` (NO `SHOW=1`, watched!) to confirm **100% PASS** with zero stalls, zero snags, zero script errors!
2. Run `sh tools/record_walk.sh shutter10 --fresh` (unbroken fresh 25 fps take at 1x speed, behind windows, muted!) to produce `appdata/videos/shutter10.mp4`.
3. Inspect the opening seconds to find the exact timestamp where the F1 menu closes and arrival begins, then trim ONLY the opening F1 menu with `ffmpeg` (`-ss <t> -c:v libx264 -crf 18 -c:a aac ...` or clean re-encode so keyframe starts exact) into `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter\appdata\videos\shutter10_puzzle_only.mp4`!
4. Generate a **full frame grid** (`ffmpeg -i appdata/videos/shutter10_puzzle_only.mp4 -vf "fps=1/4,scale=400:-1,tile=5x6" -frames:v 1 appdata/videos/shutter10_grid.jpg`, or two grids if >2 min so EVERY 4 seconds is visible!) AND **inspect EVERY SINGLE GRID IMAGE YOURSELF with `read_file`**!
   - Check: zero F1 menu frames at the start, zero visual glitches/black frames/clipping, clear Naresh chain grip, clear shut-in, clear pantry jars & recipe card, clear stove flames & steam, clear window hand-off & full-height shutter lift, smooth upright carry-out (zero dropped crate!), clear unpacked batteries on bench, and clean `#11` hand-off!
   - If ANY flaw shows up in the grid, fix it and re-record cleanly!

### C. Final Checks, Commit & Report
1. Verify `git status` and compile check (`tools/run_game.sh --headless --import`) -> 0 script errors, zero leftover Godot processes.
2. Commit `tools/live/make_shutter10.py` and `tools/live/shutter10.json` (plus any tiny polish fix if needed) in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter` (branch `g19`) by exact file name with `Co-Authored-By: Gemini 4 Neon <noreply@google.com>`.
3. Write `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter\notes\shutter\job4_result.md` with:
   - Exact video path (`D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter\appdata\videos\shutter10_puzzle_only.mp4`), duration (`MM:SS`), fps, resolution, frame grid path(s)
   - Clean `MM:SS` timestamp table for every beat of the video
   - Any issues found & fixed on the real-input walk
   - Commit hash
   and report back to the parent!
