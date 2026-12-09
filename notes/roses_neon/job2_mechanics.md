# Job 2 (Step 2) — Puzzle #9 "The Five Roses": Mist Relay Co-op, Sand-Crusted Carvings, Whistle, Naresh Camera Pose & Save/Load

## Critical Rules
- **Working directory (ALL edits, git, and tests):** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\roses_neon` (branch `g18-neon`, right after Step 1 commit `fec934d`).
- **FAIR A/B RULE — HARD STOP:** NEVER read any `.gd` file inside `D:\mine\Agentics\T3_Code_Works\FindingNaresh\roses\`. NEVER edit or touch `..\roses` or `..\main`. Work strictly inside `D:\mine\Agentics\T3_Code_Works\FindingNaresh\roses_neon`.
- **Nothing on C:.** Run tests from `D:\mine\Agentics\T3_Code_Works\FindingNaresh\roses_neon` (never SHOW=1, always muted, behind windows).
- **No shell heredocs or `sed -i` to patch files.** Always use `edit_file` / `write_file`.
- **Do NOT start subagents.** Do all Job 2 work yourself.
- **Zero regressions** to #8 (`photo8_world`, `photo8_mech`), #10 (`shutter`), #11 (`boat`), or `evidence` / `bessi_jumps`!
- **Commit by exact file name** (`git add -- <files>`) with `Co-Authored-By: Gemini 4 Neon <noreply@google.com>` once ALL tests pass and you have inspected every screenshot. Do NOT push or merge.

## Approved Step 2 Requirements (Gate 1 + Gate 2)

### 1. Procedural SFX (`tools/gen/roses_sounds.py` + `Sfx.gd`)
- Generate 3 clean, crisp CC0-free procedural WAV files into `FindingNaresh/audio/` using a small Python script `tools/gen/roses_sounds.py` (following the exact pattern of `tools/gen/photo_sounds.py`):
  - `whistle_call.wav`: bright, unmistakable two-note human-style whistle (rising/falling friendly callout, ~0.65 s).
  - `sand_brush.wav`: grainy coastal sand-scraping / brushing noise burst (~0.5 s).
  - `rose_boom.wav`: deep resonant stone boom + whooshing smoke burst (~1.1 s).
- Register `"whistle"`, `"sand_brush"`, and `"rose_boom"` in `FindingNaresh/scripts/audio/Sfx.gd` (`FAMILIES`).

### 2. Two Sand-Crusted Carvings (Q2 = A)
- Two non-first carvings (`"ramp"` and `"wave"`, constant `CRUSTED_SYMBOLS := ["ramp", "wave"]`) start packed with wind-blown coastal dune sand (`SandCrust` mesh group clinging right across the stone relief so the symbol is hidden until brushed clean!).
- **Brushing clean:**
  - Aiming at a crusted carving shows prompt `"Hold E / X to brush sand off"` (and while holding, shows clear brushing progress, e.g. `"Brushing sand... 60%"`).
  - Hold interact (`E` / `X`) for `BRUSH_S := 1.5` seconds while aimed at it (works smoothly with `keep_holding` / solo `TAB` and regular held interact; check how `PlayerRig.gd` handles hold-interact vs tap-interact or wire cleanly in `Roses._physics_process` checking `p.dev.held("interact")` while `p` aims at the crusted carving!).
  - While brushing, emit little sand-dust puffs and play `"sand_brush"` scrape SFX.
  - At `1.5 s`, remove/hide `SandCrust`, record `"rose_brushed_" + sym = true` in `Story.flags`, and play a crisp reveal confirmation.
- **Stay clean after resets (Q2 = A):**
  - Wrong-order blast, step-off reset, and 22 s smoke-surge timeout NEVER re-crust already-brushed carvings!
  - Only `Roses.reset()` (and `Story._bessi_state_for` when jumping before `"roses"`) re-crusts them.
  - Expose clean helpers `is_crusted(k: int) -> bool` and `brush_progress: Dictionary` for tests.

### 3. Step-and-Hold Mist Relay (Q1 = A, Q7 = A)
- **Must stand on the floor pressure seal to wake a rose:**
  - Define `SEAL_RADIUS := 2.35` m (horizontal distance from `seal_positions[k]` on the plaza).
  - Add a helper `_player_on_seal(k: int) -> PlayerRig` (returns the first on-foot, non-knocked player standing within `SEAL_RADIUS` of `seal_positions[k]`).
  - If a player aims at an un-crusted, un-opened carving while NOT standing on its seal, prompt says `"Stand on the stone seal"` (and pressing `E / X` tells them softly `"Step onto the stone seal in front of the carving."`).
  - If standing on its seal, prompt says `"Touch the carving"`.
- **Leapfrogging hold & lock:**
  - Track `live_slot: int = -1` (the currently held rose slot that has not yet been locked by waking the next rose), `hold_t: float = 0.0`, and `_step_off_t: float = 0.0`.
  - Waking Rose `0` (`windmill`) sets `roses_open = 1`, `live_slot = k`, `hold_t = 0.0`, `_step_off_t = 0.0`, and sets seal `k` to `"held"` (sunk + glowing rose-red), opens its bloom, and lights its stone floor channel!
  - While `live_slot >= 0` (`roses_open` in `1..4`):
    - The partner (or other player via `TAB`) walks to Rose `n`'s seal and presses `E / X` on Rose `n`'s carving:
    - If `SLOT_SYMBOL[k] == ORDER[n]`:
      - Previous `live_slot` becomes **permanently locked** (`set_seal_state(live_slot, "locked")`)!
      - If `n + 1 < 5`: `live_slot` transfers to `k`, `hold_t = 0.0`, `_step_off_t = 0.0`, `set_seal_state(k, "held")`, `roses_open = n + 1`, play `"bong"`.
      - If `n + 1 == 5` (`star`): ALL 5 roses lock immediately (`live_slot = -1`, `hold_t = 0.0`, all seals `"locked"`, `roses_open = 5`), triggering the 5th rose unfolding into the sky-open crimson bowl with Naresh!
- **Step off early:**
  - While `live_slot >= 0`: if `_player_on_seal(live_slot) == null`, accumulate `_step_off_t += delta`.
  - After grace `STEP_OFF_GRACE := 0.25` s: seal springs back up (`idle`), `roses_open = 0`, `live_slot = -1`, `hold_t = 0.0`, ALL open roses fold shut, channels dim, play stone release sound, notify players (`"The stone seal sprang up — the roses fold shut."`), and keep brushed carvings clean!
  - If a player steps back on within `0.25 s`, reset `_step_off_t = 0.0`.
- **22 s smoke-surge hold timer (Q1 = A):**
  - Constant `HOLD_MAX_S := 22.0`, `HOLD_WARN_S := 16.0` (last 6 s warning).
  - While `live_slot >= 0` and held: `hold_t += delta`.
  - When `hold_t >= HOLD_WARN_S`:
    - Seal switches to `"warning"` (urgent pulsing red-orange glow).
    - Emit boot-level white mist puffs around `seal_positions[live_slot]` and play a low rumble warning once (`_warned_hold` flag + brief player message `"The stone seal trembles — thick mist surges around your boots!"`).
  - When `hold_t >= HOLD_MAX_S`:
    - Trigger smoke surge at `seal_positions[live_slot]`: puff of white smoke + `"rose_boom"`, harmless knock-back push away from the plinth (`holder.knock(push_vec)` with modest safe impulse ~5–6 m/s outward + 2.5 m/s up) + brief whiteout (`holder.apply_flash_dazzle(1.6)` or whiteout fade), close ALL roses (`roses_open = 0`, `live_slot = -1`, `hold_t = 0.0`, seals back to `idle`), notify players (`"The smoke surges out from under the seal and throws you clear — the roses fold shut."`), brushed carvings stay clean!
- **Wrong order blast & tumble:**
  - Touching a wrong un-crusted carving (when `phase == "up"` and `SLOT_SYMBOL[k] != ORDER[n]`):
    - Deep stone BOOM (`Sfx.play3d("rose_boom", ...)` + `"bang"`), dramatic white smoke blast erupting from that plinth (`carvings[k].global_position`).
    - For every on-foot player on the plaza (within `34.0 m` of `centre`): harmless knock-back impulse away from the wrong plinth (`p.knock(out_dir * 6.5 + Vector3.UP * 2.8)`) AND brief whiteout (~2.0 s fade using `p.whiteout = 0.92` fading smoothly back to `0.0` over `2.0 s`, or a dedicated `p.apply_smoke_whiteout(2.0)` method on `PlayerRig` that decays cleanly without clobbering `Taken`!).
    - Reset `roses_open = 0`, `live_slot = -1`, `hold_t = 0.0`, all seals back to `idle`, ALL open roses slam shut; brushed carvings stay clean!
    - Clear message (`"A stone boom shakes the dune! White smoke blasts you back and the roses slam shut."`).
- **Mysterious objective & hints (`Story.gd`):**
  - Update `"roses"` objective in `Story.gd`:
    - `"text": "Wake the Five Roses"` (NO order spoiler!).
    - `"hint"`: in Naresh's voice, naming BOTH keyboard & pad keys (`E / X`, `T / RT`, `Q / L3`) without spoiling the exact order, e.g.:
      `"\"Five stops from our road here, carved in stone. Brush the sand off with E / X, stand on a stone seal to wake it, and keep it held down while your partner catches the next before the mist surges. Lost in the smoke? Tag a stone (T / RT) or whistle (Q / L3).\""`
  - Add `"rose_brushed_ramp"` and `"rose_brushed_wave"` to `Story.BESSI_FLAGS` so jumps before `"roses"` clear them cleanly!
- **Mid-puzzle save/load (Q7 = A, `SaveGame.gd` + `Roses.gd`):**
  - Add `Roses.after_load(st: Story)` (called from `SaveGame.load_slot` right next to `CoastWatch.after_load`!):
    - If `st.flags.has("roses_up")` and `int(st.flags.get("roses_open", 0)) < 5`:
      - Set `st.flags["roses_open"] = 0`, `live_slot = -1`, `hold_t = 0.0`, `_step_off_t = 0.0`, `phase = "up"`, `_set_sunk(false)`, `_pool(true)`, all seals `"idle"`, all blooms closed — **preserving** `rose_brushed_ramp` and `rose_brushed_wave` from `st.flags` and syncing `SandCrust` visibility to match!
    - Also sync `SandCrust` visibility in `Roses._physics_process` / `match_story()` whenever `roses_up` is loaded.

### 4. Permanent Fun Mechanic — The Whistle / Call-Out (S2, Q3 = A)
- **Input binding (`InputDevice.gd` + `PlayerRig.gd`):**
  - Add `"whistle": KEY_Q` to `KB_MAP` and `"whistle": JOY_BUTTON_LEFT_STICK` to `PAD_MAP` in `InputDevice.gd`.
  - In `PlayerRig.gd`, on foot (`seat == null`, `not map_open`, `not journal_open`, `not phone_open`, `knocked_t <= 0.0`, `not in_box`, `not taken`):
    - On keyboard: `dev.just_pressed("whistle")` fires immediately.
    - On gamepad: `dev.just_pressed("whistle")` fires **only when standing still** (`dev.move_vec().length() < 0.25 and Vector2(velocity.x, velocity.z).length() < 0.9`) so L3 never fights sprint!
    - Add a `whistle_cd := 0.0` (`1.6 s` cooldown) and `last_whistle_ms := -1` / `whistle_count := 0` (for tests).
- **Whistle effects (`PlayerRig.do_whistle()`):**
  1. Play `"whistle"` 3D SFX at the whistler's head (`Sfx.play3d("whistle", head_pos, 3.0, 0.04)`).
  2. Spawn an expanding translucent `WhistleRipple` 3D ring (`TorusMesh` or thin ring mesh, unshaded translucent pale cyan-white `Color(0.92, 0.96, 1.0, 0.72)`, `cast_shadow = OFF`) at head height that expands from `0.4 m` to `6.0 m` and fades to `0.0` over `1.1 s`, then frees itself cleanly.
  3. **Partner directional callout:** find the other player `q` in group `"player"`. If `q != self` and `global_position.distance_to(q.global_position) > 8.0`, compute the relative direction from `q`'s facing yaw to `self` (`ahead`, `to your left`, `to your right`, `behind you`) and distance in metres, and show a crisp note on `q` (`"Partner whistled — %s (%d m)"`)!
  4. **Naresh reaction:** if `boot.naresh` exists, is valid, not `sitting`, and within `50.0 m`: call `naresh.react_whistle(self)` (in `Naresh.gd`): Naresh turns smoothly to face the whistler, waves his right arm up & side-to-side for ~1.8 s, and calls back (`"Over here!"` / `"Right here!"` / `"I hear you!"`), setting `naresh.last_whistle_react_ms = GameClock.ms()`.
  5. **Watchtower gulls:** if `CoastWatch` is in group `"coast_watch"` and `global_position.distance_to(cw_gulls_pos) <= 55.0` (check `CoastWatch.gd`'s existing gull flush method!), trigger gull flush cleanly!
  6. **Creature hearing (Q3 = A):** `Hearing.emit(global_position, 32.0, "whistle")`.
- Update `PlayerHUD.gd` on-foot controls hint (if there is an on-foot hint string) cleanly so players know `Q / L3 whistle` when appropriate.

### 5. Naresh Camera Pose Reaction (S3)
- In `PlayerRig.gd` right when a player snaps a photo (`_snap_photo()` — right next to the existing flash dazzle check around line 1795-1810):
  - Check if `boot.naresh` exists, is valid, not `sitting`, within `16.0 m`, and in front of the camera (`cam_fwd.dot(to_naresh.normalized()) > 0.65`, roughly inside the camera frame).
  - Call `boot.naresh.react_camera_pose(self)`!
- In `Naresh.gd`, implement `react_camera_pose(photographer: PlayerRig)`:
  - Naresh turns to face `photographer`.
  - Steps/leans playfully ~0.55 m to his side (leaving an open human-sized empty space right beside him), raises/extends one arm outward toward that empty space as if draping an arm around an invisible friend, holds the pose for ~4.5 s (`pose_t = 4.5`, `last_pose_ms = GameClock.ms()`), and says **`"Get both of us!"`**!
  - Make sure the pose visually reads unmistakably in a screenshot (`test_roses_naresh_pose.png`): arm clearly stretched out to the side, torso gently leaning away from the empty spot beside him, facing the player's camera!

### 6. Step 1 Polish Tweaks (Quick & High Impact)
- **Optimize `Roses.gd` smoke FPS (`roses` >= 95-105 fps single-view):**
  - Check why `roses` averaged 79.8 fps in Step 1 (likely smoke billboard overdraw + 9 full-res PNG saves). Trim redundant overlapping large smoke quads while keeping thick ground-level coastal mist AND BOTH near & far dark stone stems + deep crimson blooms looming vividly through the swirling white smoke!
- **Crisper stone carving contrast:** bump the light weathered stone slab backing vs dark chiseled symbol relief slightly in `Roses.gd` so all 5 carvings read super crisply even with mist drifting past.

### 7. Verification & Screenshots (REQUIRED BEFORE COMMIT)
1. **Update `PlayTest.gd`:**
   - Upgrade `t_roses` to thoroughly test ALL Step 2 mechanics:
     - `roses_up` screenshot (stone & red roses looming through white sea-smoke)
     - Verify `"ramp"` and `"wave"` start sand-crusted (`ro.is_crusted(...)`), take `roses_ramp_crusted` close-up shot!
     - Hold `E` (~1.5 s) on `"ramp"` to brush clean -> verify uncrusted -> take `roses_ramp_carving` close-up shot! Also brush `"wave"` clean.
     - Test standing OFF the seal fails to wake (`"Stand on the stone seal"`), then test wrong-order touch (`star` first) -> verify stone boom, knock-back, whiteout > 0, `roses_open == 0`, AND brushed carvings (`ramp`, `wave`) STAY clean!
     - Test Mist Relay step-off reset: P1 stands on `windmill` seal and wakes Rose 1 (`roses_open == 1`, `live_slot == windmill_k`), then P1 steps off for > 0.35 s -> verify roses fold shut (`roses_open == 0`) and brushed carvings stay clean!
     - Test 22 s hold timeout warning & smoke-surge pop: P1 stands on `windmill` seal and wakes Rose 1, verify seal enters `"warning"` past 16 s and pops P1 off + closes roses at 22 s (or verify the real 22 s timer cleanly in game time — it's only 22 s!).
     - Test full 2-player Mist Relay leapfrog (`windmill -> water -> ramp -> wave -> star` with P1 & P2 alternating seals!) -> all 5 roses open & lock -> 5th rose lowers into sky-open crimson bowl with Naresh (`roses_naresh_far`) -> meet Naresh!
     - Test **Whistle (`Q`)**: P1 whistles on foot -> verify `WhistleRipple` spawned, `Hearing` emitted `"whistle"` with radius 32 m, partner directional callout when > 8 m away, and Naresh turns, waves, and calls back!
     - Test **Naresh Camera Pose**: P1 stands ~5 m in front of Naresh, opens phone camera (`P` -> camera mode) and snaps a photo with Naresh in frame -> verify Naresh says `"Get both of us!"` and holds his arm-out lean pose -> take `roses_naresh_pose` screenshot!
     - Test **Mid-puzzle Save/Load (Q7)**: save mid-puzzle with `roses_up = true`, `roses_open = 2`, `"ramp"` & `"wave"` brushed -> load save -> verify `roses_up == true`, `roses_open == 0`, `live_slot == -1`, and `"ramp"` & `"wave"` STAY brushed clean! (Restore clean state at end of `t_roses` if needed.)
   - Check `t_evidence`, `t_bessi_jumps`, `photo8_world`, `photo8_mech`, `shutter`, `boat` remain 100% green!
2. **Compile check:**
   `cd D:\mine\Agentics\T3_Code_Works\FindingNaresh\roses_neon; .\tools\godot\Godot_v4.7.1-stable_win64_console.exe --headless --path FindingNaresh --quit` -> **0 SCRIPT ERRORs**.
3. **Watched solo test runs (no other Godot running, muted, behind windows):**
   - `NO_CHECK=1 tools/run_test.sh roses,evidence,bessi_jumps` -> **0 failures**!
   - `NO_CHECK=1 tools/run_test.sh photo8_world,photo8_mech,shutter,boat` -> **0 failures**!
4. **Inspect EVERY required screenshot with `read_file`:**
   - `test_roses_up.png`
   - `test_roses_ramp_crusted.png`
   - `test_roses_ramp_carving.png`
   - `test_roses_naresh_far.png`
   - `test_evidence_camp.png`
   - `test_evidence_prints.png`
   - `test_roses_naresh_pose.png`
5. **Commit by exact file name** (`git add -- <files>`) with `Co-Authored-By: Gemini 4 Neon <noreply@google.com>`. Do NOT push or merge.

## Report Format (return concisely when done)
- Files changed (`git diff --stat main..HEAD` AND `git diff --stat main..HEAD -- FindingNaresh/scripts`)
- Compile result (0 script errors)
- Exact test pass/fail counts + measured FPS for `roses,evidence,bessi_jumps` and `photo8_world,photo8_mech,shutter,boat`
- Honest critique of all 7 inspected screenshots
- Exact commit hash on `g18-neon`
