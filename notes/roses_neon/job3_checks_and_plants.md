# Job 3 — Puzzle #9 ("The Five Roses"): 12 Focused Checks + 12 Planted-Bug Proofs

## Critical Rules
- **Working directory (ALL edits, git, and tests):** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\roses_neon` (branch `g18-neon`, after Step 2 commit `8fb969f`).
- **FAIR A/B RULE:** NEVER read any `.gd` file inside `D:\mine\Agentics\T3_Code_Works\FindingNaresh\roses\`. NEVER edit or touch `..\roses` or `..\main`.
- **Nothing on C:.** All runs stay behind windows, muted, from `D:\mine\Agentics\T3_Code_Works\FindingNaresh\roses_neon`.
- **No shell heredocs or `sed -i` to patch files.** Always use `edit_file` / `write_file`.
- **Do NOT start subagents.** Do all Job 3 work yourself.
- **No scope creep:** Only add off-by-default `Plant.on("r9_...")` switches (which act ONLY in debug builds when explicitly passed `--method-fixture=...`), the two focused verification scenarios (`roses9_world` and `roses9_mech` in `PlayTest.gd`), and `tools/method/prove_roses9.py`. Do NOT alter clean-game behavior unless a check exposes a real bug!
- **Commit by exact file name** (`git add -- <files>`) with `Co-Authored-By: Gemini 4 Neon <noreply@google.com>` once all 12/12 planted-bug proofs are PROVED and regression checks pass. Do NOT push or merge.

## Reference Template (follow this exact clean pattern!)
- Read `D:\mine\Agentics\T3_Code_Works\FindingNaresh\roses_neon\tools\method\prove_photo8.py` and `FindingNaresh/scripts/dev/PlayTest.gd` around `t_photo8_world` / `t_photo8_mech` so `roses9_world`, `roses9_mech`, and `prove_roses9.py` match the exact repo style (`[test] PASS  r9_<id>:` / `[test] FAIL  r9_<id>:`, 2 parallel lanes, exact PID cleanup, zero leftover Godot processes, summary written to `appdata/method/prove_roses9.txt`).

## The 12 Checks & 12 Off-By-Default Planted Bugs (`core/Plant.gd`)

Document all 12 plants cleanly in `FindingNaresh/scripts/core/Plant.gd` under `#9, "The Five Roses" at Bessi beach`:

### Group A — `roses9_world` (5 checks, fast ~15-20 s)
1. **`r9_jump_wrong_spot`** -> check **`r9_jump_setup`**:
   - **Plant:** In `DevMenu._roses_jump()`, park van at `photo_spot` (not `bessi_van_park`) OR drop players at `photo_spot` instead of `roses_entry`.
   - **Check:** Call `dm.run("puzzle", rows["The Five Roses"])` -> verify van is parked near `bessi_van_park` (< 6 m), both players stand near `roses_entry` (< 6 m), mood <= 0.41, binoculars + full phone battery + napin given, story at `"roses"`, `photo_spot` set, and smoke roll/rise starts.
2. **`r9_corridor_blocked`** -> check **`r9_corridor_clear`**:
   - **Plant:** In `LevelScatter._in_roses_corridor()`, return `false` when `Plant.on("r9_corridor_blocked")` (and in `LevelPlaces.gd` Casuarina loop, ignore corridor skip when `Plant.on("r9_corridor_blocked")`).
   - **Check:** Verify `Evidence.print_points` runs cleanly from `naresh_photo_spot` to camp, AND run a physics capsule/sphere overlap check (`collision_mask = 1 | 8`, excluding terrain/plaza/steps/roses/players) or check `TreeColliders` & Casuarina trunks along `print_points` (every ~3rd footprint from beach edge to steps) to verify ZERO tree trunks or scatter rocks sit within 2.5 m of Naresh's footprint path! *(Verify on clean run first that ZERO false positives hit plaza/steps/terrain, and when `r9_corridor_blocked` is on, at least 1 tree/rock collider hits the corridor!)*
3. **`r9_old_bridge_order`** -> check **`r9_ramp_carving`**:
   - **Plant:** When `Plant.on("r9_old_bridge_order")`, skip adding the ramp jump-arc/ramp relief in `Roses._symbol("ramp")` (or swap `"ramp"` to `"bridge"` / add a text `Label3D` to a carving). Keep it super clean & direct: e.g. in `Roses._symbol("ramp")`, if `Plant.on("r9_old_bridge_order")`, build the old flat bridge-pier shape with no `RampSlope` / `JumpArc` nodes (or return early leaving no ramp nodes) AND check in `r9_ramp_carving` that `Roses.ORDER` contains `"ramp"` (not `"bridge"`), `Symbol_ramp` has its angled ramp & jump-arc geometry, ZERO `Label3D` children exist under any carving, AND all 5 roses have dark weathered stone stems + crimson bloom nodes + recessed floor seals + stone floor channels!
4. **`r9_fifth_rose_blob`** -> check **`r9_fifth_bowl`**:
   - **Plant:** In `Roses._bring_bloom_down()`, when `Plant.on("r9_fifth_rose_blob")`, skip retracting `Base` plinth flush / leave `naresh_seat` elevated (> 2.0 m above plaza) as in the old bug.
   - **Check:** Jump/advance to `phase == "done"` -> verify `star` plinth (`Base`) is retracted flush/low (`< 0.5 m` above plaza), `naresh_seat.y` is at ground eye height (`<= centre.y + 0.6 m`), Naresh is seated visibly at `naresh_seat`, `StemShape` collider is disabled, and the 5th bloom's petals form a low wide ground-level bowl (petal Y near ground, not overhead > 5 m).
5. **`r9_camp_packing_blocks`** -> check **`r9_camp_props`**:
   - **Plant:** In `Evidence`, when `Plant.on("r9_camp_packing_blocks")`, set Naresh's packing target right next to the notebook (< 0.8 m from `Evidence_notebook`) instead of his off-to-the-side duffel!
   - **Check:** Verify `Evidence` camp has: blue sleeping bag + **2 mugs** (used + spotless), translucent spare sleeping bag with readable `Label3D` price tag, tripod camera with 3 legs meeting right beneath the camera head + glowing red timer lamp, open notebook, warm lantern, ZERO spoiler words in `Evidence.ITEMS`, AND when Naresh goes to pack his target is `>= 3.0 m` away from `Evidence_notebook`!

### Group B — `roses9_mech` (7 checks, fast ~40-45 s)
6. **`r9_no_sand_crust`** -> check **`r9_sand_brush`**:
   - **Plant:** In `Roses`, when `Plant.on("r9_no_sand_crust")`, start with `SandCrust` hidden / already clean (no crusted carvings).
   - **Check:** Fresh risen roses have `"ramp"` and `"wave"` crusted (`ro.is_crusted(...) == true`), holding `E` for ~1.6 s brushes `"ramp"` clean (`is_crusted == false`, `rose_brushed_ramp` set), and brushing `"wave"` clean sets `rose_brushed_wave`.
7. **`r9_no_seal_req`** -> check **`r9_mist_relay`**:
   - **Plant:** In `Roses`, when `Plant.on("r9_no_seal_req")`, bypass `_player_on_seal()` (allow waking without standing on seal AND skip step-off reset!).
   - **Check:** Touching `windmill` while standing > 3.5 m OFF its seal does NOT open it (`roses_open == 0`); standing ON `windmill` seal wakes Rose 1 (`roses_open == 1`, `live_slot == windmill_k`); stepping OFF for > 0.4 s closes all roses (`roses_open == 0`) while keeping brushed carvings clean; then P1 & P2 leapfrogging seals locks Rose 1 when Rose 2 wakes!
8. **`r9_no_hold_timeout`** -> check **`r9_hold_surge`**:
   - **Plant:** In `Roses`, when `Plant.on("r9_no_hold_timeout")`, skip the 22 s hold-surge warning & pop (`hold_t` never pops the holder off).
   - **Check:** P1 stands on `windmill` seal and wakes Rose 1; verify seal enters `"warning"` past `HOLD_WARN_S` (16 s) and at `HOLD_MAX_S` (22 s) pops P1 off (`roses_open == 0`, `live_slot == -1`, brushed carvings stay clean!). *(Wait: to keep `roses9_mech` fast, wait cleanly through the real 22 s timer — it's only 22 s total! No faked timers!)*
9. **`r9_no_wrong_blast`** -> check **`r9_wrong_blast`**:
   - **Plant:** In `Roses`, when `Plant.on("r9_no_wrong_blast")`, skip knock-back and whiteout on wrong-order touch.
   - **Check:** With Rose 1 open (and `"ramp"` & `"wave"` brushed), P2 touches `star` (wrong order) -> verify `roses_open == 0`, player experiences knock-back (`knocked_t > 0` or pushed away) AND smoke whiteout (`whiteout > 0.2`), AND `"ramp"` & `"wave"` STAY brushed clean!
10. **`r9_reload_drops_brush`** -> check **`r9_mid_reload`**:
    - **Plant:** In `Roses.after_load()`, when `Plant.on("r9_reload_drops_brush")`, erase `rose_brushed_ramp` / `rose_brushed_wave` (or leave `roses_open > 0` instead of resetting to 0).
    - **Check:** Mid-puzzle save with `roses_up = true`, `roses_open = 2`, `"ramp"` & `"wave"` brushed -> `SaveGame` save & load -> verify `phase == "up"`, `roses_open == 0`, `live_slot == -1`, AND `"ramp"` & `"wave"` STAY uncrusted (`not ro.is_crusted(...)`)!
11. **`r9_no_whistle_hear`** -> check **`r9_whistle`**:
    - **Plant:** In `PlayerRig.do_whistle()`, when `Plant.on("r9_no_whistle_hear")`, skip `Hearing.emit(..., 32.0, "whistle")` and `Naresh.react_whistle()`.
    - **Check:** P1 whistles (`Q`) on foot with P2 > 12 m away and Naresh within 25 m -> verify `WhistleRipple` spawned, `Hearing` recorded `"whistle"` with radius >= 30 m, partner received directional callout, AND Naresh turned/waved/called back (`last_whistle_react_ms` updated)!
12. **`r9_no_naresh_pose`** -> check **`r9_naresh_pose`**:
    - **Plant:** In `Naresh.react_camera_pose()`, return early when `Plant.on("r9_no_naresh_pose")`.
    - **Check:** P1 snaps a photo with Naresh in frame (~5 m ahead) -> verify Naresh enters camera pose (`pose_t > 0`, `last_pose_ms` updated) and says `"Get both of us!"`!

## Execution & Verification
1. Register `"roses9_world": t_roses9_world` and `"roses9_mech": t_roses9_mech` in `PlayTest.gd`'s scenario dispatch dictionary (right next to `photo8_world` / `photo8_mech`).
2. Compile check (`.\tools\godot\Godot_v4.7.1-stable_win64_console.exe --headless --path FindingNaresh --quit`) -> **0 SCRIPT ERRORs**.
3. Run `python tools/method/prove_roses9.py` (2 lanes, watched!) -> **12 / 12 PROVED**, 0 script errors, 0 leftover Godot processes!
   - **Important:** Confirm every plant FAILS its named check AND clean run PASSES 100% of checks!
   - Also check `appdata/method/prove_roses9.txt` is clean and readable.
4. Run final clean solo regression check (no parallel lane):
   - `NO_CHECK=1 tools/run_test.sh roses,evidence,bessi_jumps` -> **0 failures**!
   - `NO_CHECK=1 tools/run_test.sh photo8_world,photo8_mech,shutter,boat` -> **0 failures**!
5. Commit by exact file name (`git add -- ...`) with `Co-Authored-By: Gemini 4 Neon <noreply@google.com>`. Do NOT push or merge.

## Report Format (return concisely when done)
- 12/12 proof table (`plant | scenario | check_id | clean | planted | verdict | wall_s`)
- Compile result (0 script errors)
- Regression results (`roses,evidence,bessi_jumps` and `photo8_world,photo8_mech,shutter,boat`)
- Commit hash on `g18-neon` and `git diff --stat`
