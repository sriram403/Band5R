# Adoption spec: Godot pathfinding (walk bot + tower keeper) and staged resume, then the tower walk with both

Planner: a fresh Claude Opus 5.5 (high), work account, 2026-12-03. Task: `notes/adopt/plan_task.md`. Skills loaded
first: game-dev, testing-and-verification, first-principles-solving, project-memory.
Read: the two result pages (`nav1\notes\idea_tests\nav_result.md`, `rs2\notes\idea_tests\resume_result.md`), the four
reviews (`dev\notes\idea_tests\*_result_review_gpt.md`, `*_result_audit.md`), `NavBench.gd` (bake + follower), the
`Creature.gd` diff, `StageV2.gd` / `stagesel.py` / `stage_bench.py` / `stop_lane.sh` / `play_walk.sh` (rs2),
`LevelScatter.gd` (tile colliders), `CoastWatch.gd` (shells 486-519, `spawn` 1102-1140, `reset` 1152),
`PlayTest.gd` `walk_to` / `pad_walk_to`, `LiveControl.gd` 404-421, `make_tower.py`, `job4_report.md`,
`TESTING_METHOD.md` v8, the last ~25 mistake-log entries. Merges dry-run with `git merge-tree` (no ref changed).

**Status: PROPOSED.** GPT reviews it; the referee applies the review's changes; a fresh Claude builder per part builds.

---

## 0. In one screen

| Part | What | Game code? | Builder h | Game min (1x) | Lean? |
|---|---|---|---|---|---|
| S | the new copy `adopt` (from `g16`), merges, compile, the until-fix proof | no | 0.5 | 3 | yes |
| C0 | ONE fresh `tower` run on the unchanged game (is "fails at step 10" n = 1?) + a picture at the snag | no | 0.25 (the hook; the run goes on while B is built) | 8-15 | yes |
| B | staged resume for real: worn-box bench step, compare tool, stop script, evidence in the run folder, refusal list, CPU | no (test tools) | 2.0 | 15 | yes (no CPU auto, no picture tweak) |
| A | pathfinding: shell fix, tree trunks, clearance = FAIL, keeper nav in the game, last-bit rule, engine errors, stealth line | **yes** (shell, keeper, side-step) | 3.5 | 35 | yes (no side-step fix, no S3 re-run) |
| C | the tower walk routed + staged retries until steps 10, 11, 12 pass; then 13-18 and ONE fresh recorded take | no (walk) unless a game bug shows | 2.5 | 60 | 10-12 only, no take |
| **Build total** | | | **~8.75 h** | **~120** | lean **~6.25 h / ~85** |
| **Whole chain** (plan 0.75 + GPT review 0.5 + referee merge 0.25 + build + result reviews 0.75 + report 0.25 + the user's look at the video 0.25) | | | **~11.5 h wall** | ~120 | lean **~9 h** |

Order (why): **S → (C0 runs while B is built) → B → A → C.** B first: its stop-script and evidence fixes protect every
run after it (three orphaned games in idea test 2), and two of its fixes are pure tool bug fixes that go to `main` at
once. C0 has to run on the UNCHANGED game (A changes it), so it runs at the very start, in the background, while the B
builder writes code: the machine stays busy. A before C because every game-code edit invalidates every staged point
(the `game` identity hash), so all of A's game edits land before C's first producer.

---

## 1. Question every requirement first (who asked, why; what is cut)

| # | Requirement | Who asked / why | Decision |
|---|---|---|---|
| Q1 | Walk bot routed world-wide? | nobody; the failure is in one tight spot | **Cut.** A walk's `walk` action gets an opt-in `"route": "nav"`; the map is a PATCH baked round the puzzle on the first routed walk (52 x 52 m, 15 ms measured). Only the tower walk uses it now. Every other walk (ghat, f3-f8, ...) is byte-for-byte unchanged: no regression risk there. |
| Q2 | Other creatures on nav? | the user asked for the keeper only | **Cut.** `Creature.nav_agent` stays opt-in (null = today's steering, proven by the diff); only `CoastWatch.spawn` sets it. The village creature's crate stall (ROUGH_NOTES 2026-12-01) stays a separate question. |
| Q3 | The bench's mouse-turning follower in the real walk? | the bench needed real look input to compare | **Cut.** `walk_to` / `pad_walk_to` keep their current steering (yaw set at the aim point; the audit: "correct, it is today's helper"); only the AIM changes: the next path point instead of the goal. One code path, instant turns (less corner cutting than the bench's 180 deg/s bot). `NavBench.gd` stays as the bench (re-measures), using the same bake code. |
| Q4 | Loose boxes in the map? | the bench baked TowerBox2 | **Cut.** Boxes move (P2 carries them) and the keeper must reach a player IN a box; a stale box in the map is worse than none. Static pieces, tree trunks and the ground only. Not covered: a route through a box resting on the ground (bench S2c / S3c stay untested). |
| Q5 | One map for bot and keeper? | - | **Two profiles from ONE parse**: player radius **0.45** (body 0.34: 0.11 m spare; the bench's 0.40 left 0.06 and cut corners onto the barrel), keeper radius **0.40** (body `BODY_R` 0.30). Parse once (~20 ms), bake twice (~15 ms each). |
| Q6 | P2's legs routed too? | step 10's real failure is P2's (box snag at B1's end) | **Yes**, `pad_walk_to` gets the same option. A bigger "carrying" profile only if C0's snag picture shows the box catching a PIECE (not the ground): measure first. |
| Q7 | Side-steps on a routed leg? | the old helper's D / A retries | **Off on routed legs.** A stall on a routed leg is a FAIL with its picture (v8: the mover reports). Take 2's side-step is what took P1 into the open: a retry that hides a routing error is the bug we are removing. |
| Q8 | "Arrived" = pass? | reviews (c) | **No: "arrived with contact" is a FAIL** for a routed leg, every contact logged with body, spot, game ms. Loose items (Carryable layer) are logged as `contact (loose)` and do not fail (they are not in the map by Q4). |
| Q9 | Keeper on nav changes the puzzle's feel? | the user said A to the keeper | Kept, but it is a design change players will feel (the chimney no longer "saves" a player for 5 s): **one question to the user (U1)**; the round's timing is guarded by a check. |
| Q10 | A worn-box start on the tower? | review (1) | **No:** one bench step ("P2 takes a box and gets under it") gives a real worn point in ~1 game min; the tower's step 11 then uses it only once C reaches it. |
| Q11 | Old resume (rv1 / autoq) changes? | nobody | **Untouched.** Staged stays opt-in (`STAGE=1`), tower runs keep `AUTOQ=0` (tower points never qualify for rv1: job 4). |
| Q12 | The pre-existing `t_tower` FAIL ("stamping the beach: done; the nav points there", `PlayTest.gd` ~6807, fails on g16 too) | seen by idea test 1, nobody fixed it | **In A (A0), diagnosed first**: A re-runs `tower` as a regression check, so a red check that is "old" would hide a new break. Fix what you see: test-side -> fix; game-side -> fix if one line, else report with picture. |
| Q13 | The keeper's side-step at full TAKE speed (~11 m flung in 1.6 s, idea test 1 game bug 2) | seen, not asked | **In A (A8)**, fix what you see; with nav it should rarely happen, but when it does it looks broken. Lean: cut to `POLISH.md`. |

---

## 2. The copy (part S)

- **New worktree:** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt`, branch **`adopt`** from `g16`'s current
  commit (today `0eee66b`). From `main`'s repo: `git worktree add ..\adopt -b adopt g16`. `dev`'s uncommitted meter /
  tscale logs stay in `dev` (a worktree takes commits only). Copy `tools/godot` from `dev` (not in git). Own
  `appdata/`, lane a of its own copy (it never touches `dev`'s or `main`'s runs; two games on the PC at once are fine,
  but a frame-rate check that fails while another game runs is rerun alone).
- **Merges, in order (dry-run results, `git merge-tree`):**
  1. `git merge nav1`: **clean** (nav1's base `40e904d`; the review notes nav1 "deletes" are only files g16 added
     later; a 3-way merge keeps them).
  2. `git merge rs2`: conflicts in **`notes/CHANGE_LEDGER.md`, `notes/ROUGH_NOTES.md`** only: keep BOTH sides'
     entries, date order.
  3. `git cherry-pick 88f5394` (main's until-fix with its plant): conflicts in **`FindingNaresh/scripts/dev/LiveControl.gd`**
     (the `until` loop: rs2 has its own version of the same fix) -> take MAIN's line (it carries
     `Plant.on("until_ignores_fail")`) and keep rs2's other changes round it; `notes/CHANGE_LEDGER.md` (keep both);
     `notes/TODO.md` (keep `adopt`'s, drop main's hunk: main's TODO is main's). `Plant.gd`, `prove_v8.py`,
     `v8_manifest.json`, `make_v8untilfail.py`, `v8untilfail.json` auto-merge.
- **Setup checks (~3 game min):** the compile check; `python tools/method/prove_v8.py untilfail` (must say PROVED in
  `adopt`); `python tools/method/stagesel.py` on rs2's tower producer (offline, free) prints its search; one
  `t_cw_place` run (the baseline before A).
- **Nothing merges into `g16` or `main` without the user's look**, except these pure test-tool bug fixes, each its
  own commit touching only tool files, cherry-picked to `main` by the referee and pushed as solved (CLAUDE.md "bug
  fixes are pushed as they are solved"): **B3** (`stop_lane.sh` misses a game / wrappers keep the lane; "lane busy"
  never ends a watcher) and **B4** (the fail picture and game log kept in the run folder). The builder writes them
  against files that exist in `main` (`tools/method/stop_lane.sh`, `tools/method/godot_guard.py`,
  `tools/play_walk.sh`, `tools/record_walk.sh`, `LiveControl.gd`'s fail-shot line) and says in the ledger which
  commit to cherry-pick. Expected conflict on `main`: `play_walk.sh` (rs2 added `WALK_T0`): the referee keeps main's
  lines plus the fix.
- When the user has looked: `adopt` merges into `g16` (after the tscale thread has committed its logs; the referee
  checks `git -C dev status` first), then `g16` into `main` with the tower puzzle as usual.

---

## 3. Part C0: the second fresh tower run (first, on the unchanged game)

- **Why:** "fails at step 10 every time" is ONE fresh run (both reviews). If a second fresh run gets past step 10, the
  failure is chance (keeper timing), points 10 / 11 exist at once, and C's plan changes. If it fails the same way, the
  snag is a real route problem worth fixing.
- **What:** `STAGE_SHOTS=9,10,11 AUTOQ=0 tools/play_walk.sh tower --fresh` in `adopt` right after S, on the game as
  `g16` has it (nav1's keeper switch is off, rs2's code is test-only). Plus ONE small test-side hook first (~15 min,
  test code, LiveControl): when the game prints `[carry] ... snagged`, the walk takes a side picture of the holder
  and the box in that tick (evidence at the moment; ROUGH_NOTES 2026-12-01 "render the stuck picture ... came late")
  and copies the line into the run folder.
- **Runs while the B builder writes code** (the long run here, the building beside it).
- **Cost:** ~7.5 game min if it fails at step 10 again, ~12-15 if it runs further. Watched every few seconds (step,
  movement, errors).
- **Read-out (goes into C's plan):** failed at step N (same as take 1? same spot within 1 m? same blocker?), the snag
  picture: did the box catch a PIECE (hut wall / stub end) or the GROUND (a bump)? This decides Q6 and C's step-10 fix.
- **Its points are for the record only:** A's game edits change the `game` identity, so they cannot be staged later.

---

## 4. Part B: staged resume for real (test tools only; no role view needed)

All test code (`scripts/dev/`, `tools/`). No game file changes. Every check below fails on its plant and passes clean;
plants are named switches (game-side ones in `core/Plant.gd`, tool-side ones as an env switch the proof script
sets), added to `tools/method/v8_manifest.json` / `prove_v8.py` and `notes/CHANGE_LEDGER.md`.

### B1. The worn-box start gets a real point (fix-up 1)
- **Change:** `tools/live/make_stage_bench.py` (+ the regenerated `stage_bench.json`): two steps after step 7:
  8 "P2 walks to the box stack, takes a box (X) and gets under it" (expect `p2().in_box`), 9 "P2 lifts the box off
  and sets it down" (expect `not p2().in_box and p2().held == null`). Real inputs only; the bench already sits at the
  tower (its jump).
- **Could break:** the bench's earlier steps (names before the new steps unchanged, so old points stay eligible).
- **Check `stage/worn_box`:** a fresh bench run, then a staged run from point 8 (the worn start): stage check PASS
  (`p2.in_box` true, the box over P2), step 9 SAME as fresh (compare tool). **Plant `stage_no_wear`** (the wear call in
  `StageV2.load_point` step 4 skipped): the stage check FAILS on `p2.in_box`.
- **Cost:** 0.4 h, ~3 game min (fresh ~1, staged ~0.5, plant ~0.3, plus boots).

### B2. The compare tool (fix-up 2)
- **Change:** `tools/method/stage_bench.py`: (a) drop the walk-total line ("FAILED tower in N s") from the per-step
  outcome lines; (b) read `events.jsonl` per step (the events between step i's begin and end game ms) and compare
  them (kind + values; times reported, not judged); (c) a `--points <folder>` argument so it can read another copy's
  run folders (offline controls on rs2's runs, free); (d) every result-page field it can't fill prints `MISSING`
  (audit's fix for missing fields).
- **The phantom event:** the test logger (`LiveControl._events_tick`) starts with an empty `_ev` and re-arms, so a
  staged run logged `cool104` 84 ms after release. Fix: **save `_ev` in the stage block and restore it** (exact, never
  "skip the first tick": a tolerance on a state the tool computes from is never safe by size; testing §1).
- **Checks (offline, free):** `stage/cmp_total`: S1' runs (rs2) -> step 10 SAME (today: DIFFERENT on the total line).
  **Plant (env) `CMP_TOTAL_OLD=1`** (the total line compared again) -> DIFFERENT -> the check FAILS.
  `stage/cmp_events`: S4-16 runs (rs2) -> the tool names the `cool104` difference (it must SEE it in the old runs),
  then one NEW staged ghat step-16 run in `adopt` -> events SAME. **Plant `stage_ev_fresh`** (the `_ev` restore
  skipped): the new staged run's events DIFFER -> the check FAILS. A second control: hand-delete one event line in a
  copy of a run folder -> DIFFERENT.
- **Cost:** 0.5 h, ~6 game min (a ghat producer to step 16 is ~4 game min fresh at the walk's own speeds; the staged
  retry + plant ~1 each).

### B3. The stop script and the "lane busy" end line (fix-up 3; a TOOL BUG FIX -> main)
- **First, find the cause** (it was "not traced"): bench it: start a walk, `tools/method/stop_lane.sh`, then an
  independent list (`Get-CimInstance Win32_Process -Filter "Name like 'Godot%'"` with this copy's path in the
  command line) and the lane lock's state. Suspects in order: (1) `godot_guard.py --pids` matched the console wrapper
  but not the game (a game started with `--lane=` empty), (2) the wrappers (`play_walk.sh`, `tools/live.py`) are never
  stopped, so the lock stays (ROUGH_NOTES 2026-12-03).
- **Change:** `stop_lane.sh` stops, by EXACT pid (never a command-line match-and-kill in one command; testing §5b):
  the lane's game pids AND the lane-lock owner's wrapper tree (pids from `lanelock.py`), excluding its own shell tree;
  then verifies with the independent list (real exe name `Godot_v4.7.1-stable_win64.exe`, `Name like 'Godot%'`) AND
  the lock free. `play_walk.sh` / `record_walk.sh`: every exit path prints one fixed last line
  `WALK END: <DONE|FAILED|REFUSED <why>|NOT STARTED>`; "lane busy" and a guard refusal exit within 10 s with
  `WALK END: REFUSED lane busy`.
- **Checks:** `tools/method/stop_lane_check.sh` (new): (1) start a walk, stop mid-walk -> game, wrappers gone, lock
  free; (2) a busy lane -> the second `play_walk.sh` ends within 10 s with `WALK END: REFUSED lane busy`.
  **Plants (env):** `STOP_LANE_OLD=1` (stop the game only: today's behaviour) -> check 1 FAILS (a wrapper alive / the
  lock held); `END_LINE_OFF=1` -> check 2 FAILS.
- **Cost:** 0.4 h, ~2 game min (short starts, killed early).

### B4. The evidence stays in the run folder (fix-up 5; a TOOL BUG FIX -> main)
- **Change:** on a FAIL, `LiveControl` saves the fail picture as `<run folder>/fail_<i>.png` (the old
  `_shots/test_walk_fail.png` path also kept, for old readers); `play_walk.sh` / `record_walk.sh` copy the game's
  stdout log (`appdata/live_run<sfx>.log`, rewritten each run) into the run folder as `game.log` at the end, and the
  failed step's lines (step begin -> FAIL) as `<i>.gamelog.txt`. The snag hook of C0 writes there too.
- **Check `evidence/kept`:** the planted walk `v8untilfail` (fails on purpose) -> its run folder holds a non-empty
  `fail_<i>.png` newer than the run start and a `game.log` containing the FAIL line; a SECOND failing run does not
  overwrite the first's. **Plant `EVIDENCE_OFF=1`** -> the check FAILS.
- **Cost:** 0.3 h, ~1 game min.

### B5. The two review extras
- **A stage record missing its refusal list is refused** (GPT finding 7): `stagesel.py` treats a `stage` dict without
  a `refuse` key as `refused: stage record has no refusal list`; `StageV2.load_point` refuses it too (defence: the game
  side doesn't trust the tool). **Check `stage/refuse_missing`** (offline): a copy of a real point with `refuse`
  deleted -> refused. **Plant (env) `SEL_OLD=1`** (`.get("refuse", [])`) -> eligible -> the check FAILS. 0.2 h, 0 game min.
- **CPU load beside every timing** (CLAUDE.md; "CPU not sampled" everywhere in idea test 2): `tools/live.py` starts
  `tools/method/cpu_sampler.ps1` for the run and writes mean / max CPU into `end.json` beside the walk's timings;
  `stage_bench.py` prints it beside each timing (or `MISSING`). Report-only, so no plant: say so. 0.2 h. **Lean: cut**
  (note CPU by hand).
- **The staged side picture is too far out on the tower** (rs2 "say so"): frame both players + the creature within
  25 m. 0.1 h. **Lean: cut** (`POLISH.md`).

**B totals:** full 2.0 h, ~15 game min (with boots); lean 1.5 h, ~12.

**Not done in B (reviews raised, not asked here):** the quiet hold's coverage of transient changes (GPT 3), a
time-series of the keeper's position along the saved leg (GPT 4), receipts of the old default's choice (GPT 6).
Each stays a known limit on the result page.

---

## 5. Part A: pathfinding for real

One game-code file holds the bake for both users (no copy of it in test code):
**`FindingNaresh/scripts/world/NavPatch.gd`** (new, game code): `bake(centre, half, profiles) -> {map, regions,
ready}`; parse once (static bodies whose origin is near + the scatter tile SHAPES inside + the terrain cut, NavBench's
proven patch parse), bake per profile, a `ready` signal from `NavigationServer3D.map_changed` for that map (plus the
"answers a probe" check NavBench needed), `free()` that frees every map and region RID. `NavBench.gd` (test) and the
walk helpers (test) and `CoastWatch` (game) all call it.

### A0. The old `t_tower` FAIL, diagnosed first (~20 min, ~1 game min)
Read the check (`PlayTest.gd` ~6807 on g16), run `tower` once, picture at the FAIL. Test-side -> fix + ledger. Game-side
-> a one-line fix with its plant, or a report with picture to the referee (then the check is marked "known red, old"
in the ledger so A's regression read is honest).

### A1. (a) The tower shell inside the chimney (GAME, level)
- **Change (CoastWatch.gd, shell placement 490-519):** after drawing a shell's spot, if it lies inside any solid
  piece's footprint grown by 0.6 m, push it out to that footprint's nearest edge + 0.6 m (and onto the ground there).
  **No extra random draws**, so every other placement of the puzzle stays exactly where it was (a re-draw would shift
  the rest of the sequence and move pieces other checks and the walk rely on). Same rule over all loose dressing
  placed by `_rand` (oar, fish crate, tiles): only what fails the rule moves.
- **Could break:** `_tw_shell()` (the walk) may pick a different shell as "nearest B3's hide" -> step 12's stand and
  throw change (C handles it); `cw_place` checks on dressing; `cw_shells_still`.
- **Check `cw_items_clear`** (in `t_cw_place`): every shell and loose dressing item lies ≥ 0.5 m outside every solid
  piece's footprint AND its pick-up stand is on the player map (within 0.1 m). **Plant `shell_in_chimney`** (the push
  skipped) -> FAILS on TowerShell4. Proof via `tools/method/prove_cw.py` (add the row).
- **Cost:** 0.3 h, ~2 game min (cw_place clean + plant, 2x).

### A2. (b) Tree trunks in the bake (GAME code in NavPatch, used by both)
- **Change:** besides the static bodies near the patch, NavPatch walks the scatter tile bodies (`Tile<n>`, layer 1,
  500 m tiles) whose tile overlaps the patch, reads their shape owners, keeps only shapes whose origin lies in the
  patch grown by 2 m, and adds each as geometry (its cylinder at its transform; `NavigationMeshSourceGeometryData3D.
  add_faces` of the shape's debug mesh, or a projected obstruction with `carve = false` so the agent radius applies:
  pick whichever the top view shows hugging the trunk; log which). Logs the trunk count. Re-measures parse + bake ms.
- **Could break:** bake time (budget: parse + bake ≤ 60 ms per profile, measured; today 15-22 + 15 ms); a route that
  went "through" a trunk now goes round.
- **Check `nav_trees_in`** (NavBench `bake` case, test): every scatter trunk inside the patch has NO map within
  (trunk radius + profile radius - 0.05) of its centre; the count ≥ 1 (the tree ~1 m from the S3-4 / S8 start).
  **Plant `nav_no_trees`** (tile shapes skipped) -> FAILS. Picture `bake_patch_top` re-taken, looked at.
- **Cost:** 0.5 h, ~2 game min.

### A3. (c) Clearance: "arrived with contact" is a FAIL (test, the walk helpers)
- **Change (`PlayTest.walk_to` / `pad_walk_to` when routed):** every physics tick, slide collisions with
  `normal.y < 0.7`: static bodies and the ground -> `contact`; Carryable layer -> `contact (loose)`. Each logged once
  per episode (body, start / end spot, game ms) into `<run>/<i>.contacts.jsonl` and the walk log. A routed leg that
  arrives with any `contact` ends the step: FAIL kind `contact`, "ARRIVED WITH CONTACT: Chimney x3 at (x, z), 2.1 s",
  with a side picture taken in the tick of the first contact (C0's hook). `contact (loose)` is reported only.
- **Calibrate the rule on the reference first** (testing §1, "run the judge on the reference"): NavBench S1 + S3's
  ten pairs with the 0.45 profile must give 0 `contact` (the open-ground control and the frozen pairs); if a pair
  contacts, look at its picture before touching the rule.
- **Could break:** steep terrain faces read as walls (normal.y < 0.7): S3 shows whether that happens on the tower's
  ground.
- **Check `nav_clear`:** NavBench S2 leg B with the 0.45 profile, started from leg A's REAL end (chained, not placed:
  audit finding 5) -> ARRIVED, 0 `contact`. **Plant `nav_tight`** (player profile radius 0.30, less than the body) ->
  FAIL "ARRIVED WITH CONTACT".
- **Cost:** 0.5 h, ~4 game min (S1, S3, S2 clean + plant).

### A4. (d) The keeper on nav in the game (GAME, AI)
- **Change (CoastWatch.gd `spawn` / `reset`):** at spawn, `NavPatch.bake` round the tower (keeper profile 0.40), a
  `NavigationAgent3D` child of the creature (radius 0.40, avoidance off, `path_desired_distance` 0.5), and only when
  the map is READY: `creature.nav_agent = agent` (until then null = today's straight steering, so no query ever runs
  before the map syncs). `reset()` frees the agent and `NavPatch.free()`. The `Creature.gd` change is nav1's, as is
  (null-inert, proven). The two counters (`unstick_sidesteps`, `unstick_hops`) stay for the checks.
- **Could break:** the round's timing (the stealth windows `tw_far_side_early`, `tw_passed_b3` in the walk and every
  `cw_round` check rely on it); the ramp funnel (`Creature.funnels`); `box_catch` (it must still reach a boxed player:
  boxes are NOT in the map, Q4); the frame rate (one more map; measure).
- **Checks (in `t_cw_round`, 2x unless the step is about speed):**
  - `cw_keeper_chase_moving`: P2 seen in the open by the chimney's far end (TAKE set by code: declared), then **P2
    walks away round the chimney with real stick input** (`pad_walk_to`, routed) while it chases -> caught, 0
    side-steps, 0 hops, min gap to the chimney ≥ 0.2 m, the catch on the same side (no catch through the wall).
    **Plant `keeper_no_nav`** (agent never set) -> FAILS (side-step / slower / gap). If the old steering happens not
    to hit the chimney at the chosen angle, pick the angle where it does (S4's: take 2's spot): a check is proven
    only once its plant fails.
  - `cw_keeper_round_time`: one full round K1-K4 with nav: lap time and the four corner-arrival times within 3 % of
    the same round with `keeper_no_nav` (the round runs over open ground: nav must not change it). **Plant
    `nav_round_wide`** (keeper profile radius 2.0) -> the path bends round the base, the lap moves out -> FAILS.
  - Existing: every `cw_round` / `cw_boxes` / `cw_edges` check stays green (box catch, funnel, speed).
- **Cost:** 1.0 h, ~10 game min (cw_round clean ~1.5 min at 2x, plants x2, the time pair, the cw area set below).

### A5. (e) The last bit walked straight (test, the walk helpers)
- **Change:** the routed helpers carry NavBench's rule: a path ending ≤ arrive + 0.5 m from the goal -> the last bit
  walked straight to the true goal (logged `last_bit 0.48`); further -> refused before any input: step FAIL kind
  `no_path` "NO PATH: the path ends 1.70 m short", with a top-view picture (NavBench's `top_view`).
- **Check `nav_no_path`** (NavBench S8, the boat top): refused in the same tick, 0 inputs, 0 m moved; timed from the
  QUERY (GPT: the old number started after it). **Plant `nav_lastbit_any`** (the rule applies at any distance) -> the
  bot walks at the boat -> FAILS.
- **Cost:** 0.2 h, ~1 game min.

### A6. (f) The bench's engine errors (GAME code in NavPatch + the bench)
- **Change:** no query before the map's `map_changed` (NavBench's probe loop only after it), every map / region RID
  freed at the end (`NavPatch.free()` in NavBench's `run` end, the walk's `_end_walk`, `CoastWatch.reset`).
- **Check `nav_no_engine_errors`** (test, after the run): the run's `game.log` (B4) has no `ERROR:` line naming
  navigation, a RID leak or "map query failed". **Plants `nav_query_early`** (query before sync) and **`nav_leak`**
  (skip the free) -> each FAILS.
- **Cost:** 0.3 h, ~2 game min.

### A7. (g) The stealth line (the result page; no code)
Every routed leg whose source run was SEEN gets "stealth: resolved / unresolved" on the result page. Routing removes
a stall; whether P1 is seen depends on WHEN the leg is walked against the keeper's round. Only a real walk with the
keeper awake resolves it (part C). Said once here, required as a field in section 9.

### A8. The keeper's side-step speed (GAME, AI; fix what you see)
- **Change (`Creature._unstick`):** the side-step moves at the round's walk speed (1.3 m/s), at most ~1.5 m, then
  re-aims; TAKE speed returns once free. (A person steps aside; it is not flung 11 m.)
- **Check `cw_sidestep_short`** (`t_cw_round`, with `keeper_no_nav` set as declared setup so a side-step happens):
  a side-step covers ≤ 2.0 m. **Plant `sidestep_full`** (today's speed) -> FAILS (~11 m).
- **Cost:** 0.3 h, ~2 game min. **Lean: cut** (`POLISH.md`).

### A-close
- The tower area set once after A (`t_cw_*`, 13 scenarios at their own speeds, ~10 game min, lane a, CPU noted) +
  `prove_cw.py` for the new rows. NavBench S2 (both legs, chained) + S4 re-run with trees and the 0.45 / 0.40
  profiles (~3 game min); S3 re-run in full only (lean: cut).
- **A totals:** full 3.5 h, ~35 game min; lean 2.5 h, ~25.

---

## 6. Part C: the tower walk with both

### C1. The walk routed (test, `tools/live/make_tower.py`)
- Every on-foot leg inside the tower patch gets `"route": "nav"` (steps 4-14, 17-18). The hand detours that only
  dodged pieces go (`tw_round_end` legs, "1.8 m back" stands, the van-side waypoints round the hull if the van is in
  the patch: the van is NOT in the static map, so those stay). Stands chosen for STEALTH stay (B1 / B3 hides, the
  throw stand). Step 12's stand follows the shell's new spot (A1).
- **Could break:** the stealth timing (a routed leg can be longer or shorter than the hand route).

### C2. The producer, then staged retries
1. **Fresh producer on `adopt` with A in it:** `STAGE_SHOTS=9,10,11 AUTOQ=0 tools/play_walk.sh tower --fresh`
   (~7.5-15 game min). Watched; on FAIL its evidence is in the run folder (B4).
2. **Step 10 (P2 with the box round B1's end):** the fix depends on C0's snag picture:
   - the box caught a PIECE -> a "carrying" profile for P2's routed legs (radius = 0.45 + the box's reach in front,
     measured from `hold_point`), test code;
   - the box caught the GROUND (a bump) -> not a pathfinding matter: a GAME question (should a held box catch on a
     grass bump a person would lift it over?). Report with the picture to the referee; meanwhile a route round the
     bump (test), noted as a workaround in the ledger.
   Each retry is staged from point 9 (`STAGE=1 tools/play_walk.sh tower --from "<step 10>"`, ~20 s to the first input
   + ~3.7 game min for the step: it waits ~150 s for the keeper's round). Cap: 4 retries, then the test bench rule
   (CLAUDE.md, 2-3 failed fixes -> a bench).
3. **Steps 11 and 12 are reached by the same staged run going on** once step 10 passes (the run doesn't stop at the
   target step). Its points 10 and 11 come from a staged run: **allowed as starts for further fix retries (speed),
   never as proof**; stagesel prints "producer was a staged run" as a note. Step 11 starts WORN (P2 under the box):
   B1 has proven the worn load. If step 10 cannot be fixed within the cap, steps 11-12 stay UNRESOLVED (no made-up
   point: a declared-placement bench of step 11 would prove nothing about the walk).
4. **Step 12 (P1 to the shell, the throw, the keeper near):** routed legs, the stealth line resolved here for the
   first time (seen or not, with the keeper awake).
5. **Steps 13-18** (ramp, deck, pin, walk-off, van; never run): staged retries per failing step, same cap per step.
6. **The proof: ONE fresh take, recorded:** `tools/record_walk.sh tower --fresh` (as job 4 did: the clean take is the
   clean walk; ~12-15 game min, ~18 wall min at ~70 % speed). Watched; frame grid at 1/10 fps looked at; then each
   step's `max` = 3x its measured time (`make_tower.py`). The video goes to the user with times (the user verifies
   the video first; the video shows only the puzzle, the first ~3 s of developer menu cut).
- **C totals:** full 2.5 h, ~60 game min (producer ~10, step-10 retries ~4 x 4.5, 11-12 ~8, 13-18 ~10, the take ~15);
  lean (steps 10-12 passing staged + one fresh run to step 12+, no take) 1.5 h, ~35.

---

## 7. The role view (game-dev §1.2, gate 2): only the parts the GAME sees

Game-changing parts: **A1** (the shell's spot), **A2 + A4** (the keeper walks round covers and trees), **A8** (the
side-step). Parts B, A3, A5, A6, A7, C1-C2 are test-tool-only: no role view (said here).

### Game designer
- What we'll do: the keeper goes ROUND the chimney, hut wall and trees when it chases, instead of pushing into them
  and being flung sideways; the round over open ground stays as it is.
- Q1 (to the user, U1 below): a chased player behind the chimney is caught in ~1.4 s instead of ~5.4 s. Harder than
  today. **My pick: keep it** (today's 5 s was the keeper stuck on a wall, not a design). If the user wants the cover
  to buy time, that is a separate design (the keeper loses sight round the corner and SEARCHES).
- Q2: side-step: walk pace, ~1.5 m (my pick: a person steps aside; nobody flies).
- How it's tested: `cw_keeper_chase_moving`, `cw_keeper_round_time`, `cw_sidestep_short`; the user's own play.

### Level designer
- What we'll do: no shell or loose item lies inside a solid piece; the one in the chimney moves out to its edge.
- Q3: push out vs re-roll the spot. **My pick: push out** (every other piece stays exactly where it is).
- Q4: apply to all loose dressing, not just shells. **My pick: yes** (one rule, one check).
- How it's tested: `cw_items_clear` (+ plant `shell_in_chimney`), a close-up picture of the moved shell from P1's
  stand (visible, reachable, flat on the ground).

### Environment artist
- What we'll do: nothing new is placed; the moved shell sits on the grass at the chimney's foot.
- Q5: none (look questions wait for polish).
- How it's tested: the close-up above, from a player's height.

### Gameplay / AI programmer
- What we'll do: one bake helper (`NavPatch.gd`) for the keeper and the test bot; two sizes (player 0.45, keeper
  0.40); tree trunks in; loose boxes out; the agent only switched on once its map answers; everything freed on reset.
- Q6: boxes in the keeper's map? **My pick: no** (it must reach a boxed player; boxes move).
- Q7: re-bake while playing? **My pick: no** (static pieces don't move; ~30 ms at spawn only).
- Q8: map not ready yet -> straight steering for those few frames. **My pick: yes** (no query before the map is
  ready = no engine error).
- How it's tested: `nav_trees_in`, `nav_no_engine_errors`, the frame-rate check on the tower (`cw_place`'s fps row)
  alone and with the map; parse + bake ms logged.

### Animator
- What we'll do: the keeper turns at path corners with its existing turn cap (60 deg/s); no new animation.
- Q9: none; watch the chase in the take's video for a stiff or jittery turn at the chimney's corner.
- How it's tested: the video (frame by frame round the chase, if one happens) and the side picture of the chase check.

### Tester
- What we'll do: 8 new game-side or bench checks with 9 plants in A, 7 checks with 7 plants in B (CPU is report-only: no plant, said) (section 4-5), the
  tower area set once after A, the fresh recorded take at the end; the result page in section 9's shape.
- Q10: the contact rule's tolerance. **My pick: 0 static contacts** on a routed leg, calibrated on S1 + S3 first.
- How it's tested: `prove_cw.py` (game plants), `prove_v8.py` (tool plants), each plant's FAIL + its clean PASS.

---

## 8. Costs, checkpoints, cap, not done

**Per part (builder hours / game minutes at 1x, one game on lane a unless said; CPU noted beside every timing):**

| Part | Full | Lean | Lean cuts |
|---|---|---|---|
| S setup | 0.5 h / 3 | 0.5 h / 3 | - |
| C0 fresh run | 0.25 h (hook) / 8-15 | same | - |
| B | 2.0 h / 15 | 1.5 h / 12 | CPU auto-sampler (by hand), side picture |
| A | 3.5 h / 35 | 2.5 h / 25 | A8 side-step (to POLISH), S3 full re-run |
| C | 2.5 h / 60 | 1.5 h / 35 | steps 13-18 and the recorded take (to the next watchtower job) |
| **Build** | **~8.75 h / ~120** | **~6.25 h / ~85** | |
| Chain extras | plan 0.75 + GPT review 0.5 + referee 0.25 + two result reviews 0.75 (parallel) + report 0.25 + the user's look 0.25 = **~2.75 h** | same | |
| **Whole chain** | **~11.5 h wall** | **~9 h wall** | |

**One builder per part** (CLAUDE.md "one subagent per job"): task files `build_S_C0_B.md` (S + C0 started + B),
`build_A.md`, `build_C.md`, each a fresh Claude child in `adopt`. GPT reviews the results once after A and once after
C (two reviews, not five), the Claude auditor once at the end.

**Checkpoints** (the builder writes a short line in its report and keeps going unless a cap is hit):
- after S: merges clean, `untilfail` PROVED in `adopt`.
- after C0: the n = 1 answer + the snag picture -> the referee tells the user in one line.
- after B: all B checks PROVED; B3 / B4 commits named for `main`.
- after A: all A plants PROVED, the tower area set green (or every red explained), the bake re-measured.
- the lean core's end (C steps 10-12 + a fresh run to step 12+): the referee reports to the user before 13-18.

**Hard caps:** game minutes per part = 1.5x the full number (S 5, C0 15, B 23, A 53, C 90); builder hours 1.5x. At
80 % of a cap: stop, write the report, the referee decides. Any loop (each run finds something -> fix -> run) past 3
rounds on one step: stop and tell the user, offer a `brainstorm-together` (CLAUDE.md).

**NOT done (on purpose):** nav for any other walk or creature; boxes in the map; re-bakes while playing; the bench's
mouse follower in the real walk; rv1 / autoq changes; GPT's quiet-hold, keeper-path and old-default findings (3, 4,
6); narrow gaps and low ceilings (one profile per body); a moving van in the map; a full-game run (milestone only).

---

## 9. The result page template (`adopt\notes\adopt\adopt_result.md`; one per part, same shape)

```
# Adoption part <S / C0 / B / A / C>: RESULT
Builder: <model, account>, start <PC clock>, end <PC clock>. Branch adopt, commits <hashes>.
Running tally: | when | run | lane | game s | process s | CPU mean / max | total game min |

## Per item
| Item | Works? Y / N / UNRESOLVED | Check(s) | Plant FAILS? (run, line) | Clean PASS? (run, line) | PROVED? |

## Movement rows (every routed leg in a check or the walk)
| Leg | ARRIVED / ARRIVED WITH CONTACT / STUCK / NO PATH | contacts (body x count at (x, z), game s) | loose contacts | last_bit m | same route as before? Y / N | picture |

## Stealth (every routed leg whose earlier run was SEEN)
| Leg | stealth: resolved (seen / unseen, keeper state, game s) / UNRESOLVED (why) |

## Speed (only with matched end points, else "not comparable")
| What | start point | end point | A s | B s | CPU A / B | note |

## Pictures (every one named AND looked at)
| File | what it shows (what I saw, incl. anything odd) | judged |

## Same outcome (staged vs fresh), part C only
| Step | fresh run | staged run | compare tool verdict | events same? | hand verdict + why if it differs |

## Not tested, one line each
## Changes from the spec, and why
## Game bugs seen (picture + log line), fixed or reported
## Mistake-log entries written (ROUGH_NOTES), ledger entries written (CHANGE_LEDGER)
## Commits for main (pure tool bug fixes): <hash> <what>
```

---

## 10. Doubts before a single run (honest)

1. **Pathfinding may not fix step 10.** The fresh snag touched `Terrain` (the staged one `Terrain + HutWall`): a box
   catching the GROUND is not a routing problem. C0's picture decides; if it is the ground, step 10 is a game question
   or a route workaround, and the "both" in "the tower walk with both" is really "staged resume" there.
2. **Keeper nav may shift the stealth windows.** The walk's waits read the keeper's round; the round-time check guards
   the open-ground round, but a chase or a search near covers will differ (faster), so step 12 and the box gag (step
   10's "it walks past P2's box") may behave differently.
3. **Routed P1 legs are still exposed** (the audit: NAV took the same open way as take 2's side-step). Routing removes
   the stall; being seen depends on timing. Step 12 can still fail on sight after A.
4. **The shell move changes step 12's whole leg** (`_tw_shell()` may pick another shell; the throw distance to the
   gulls changes). Expect a route change there, maybe a gull-throw retune (test-side).
5. **The contact rule may be too strict** on the tower's sloped ground (steep faces with normal.y < 0.7). S1 + S3
   calibration first; if the ground itself trips it, the rule needs the ground split out, decided from the pictures.
6. **Every game edit invalidates every staged point.** A game bug found in C (e.g. the carry snag) costs a new fresh
   producer (~7.5-15 game min) before staging works again. This is the biggest cost risk in C.
7. **Staged points from a staged run** (steps 11-12 in C) are a chain nobody has proved; used for fixing speed only,
   never as proof. Doubt it; the fresh take is the proof.
8. **The worn-box load** has zero executions today; B1 is its first. If it fails, C's step 11 retries go fresh.
9. **Tree trunks as obstructions:** whether Godot applies the agent radius the way the top view needs is not tested;
   A2 checks it on the map itself, not by eye only.
10. **Two navigation maps + an agent** in the game: per-frame sync cost not measured; the tower fps row decides.
11. **The estimate itself:** the last tower plan came to ~25 builder h against a guess of 4-6 (ROUGH_NOTES
    2026-12-01), and job 4 stopped at its budget with the walk unclean. Steps 13-18 have never run once: C's 13-18
    share is the least certain number here.
12. **The old `t_tower` red check** (A0) may be a real game break nobody has looked at since 2026-10-01; if so it
    becomes its own fix before A's regression read means anything.

---

## 11. Only the user can decide (A / B, my pick first)

- **U1. The keeper on nav catches a player behind the chimney in ~1.4 s instead of ~5.4 s (the tower gets harder).**
  **A (my pick): keep it**: realistic, today's 5 s was the keeper stuck on a wall. B: soften it: cover breaks its
  sight and it has to SEARCH round the corner first (a design change; its own proposal later).
- **U2. Full or lean.** **A (my pick): full, with the stop at the lean core's end** (steps 10-12 pass): the referee
  reports there before 13-18 and the recorded take (~2.5 h, ~35 game min more). B: lean only now; 13-18 and the take
  go to the next watchtower job.
- **U3. Step 10 if the box catches the GROUND (doubt 1):** **A (my pick): a route round the bump now (test-side,
  noted), the carry question to the polish list** with its picture. B: change the game's carry so a held box rides
  over small bumps (a game change: its own proposal and checks).

---

**THE USER'S ANSWERS (2026-12-03, "ur picks"): U1 = A (keep the faster keeper), U2 = A (full, stop and report at
steps 10-12 passing before 13-18 + the take), U3 = A (route round a ground bump now; the carry question to
`POLISH.md` with its picture), U4 = A (R22: a target off the mapped ground -> the keeper continues its ordinary
pursuit). Role view agreed with the R22 changes: part A may be built.**

## 12. REVIEW AMENDMENTS (binding; the referee, 2026-12-03, from `adopt_review_gpt.md`; disputes: none)

GPT Astra 6.2 (high) reviewed this spec against the code (`notes/adopt/adopt_review_gpt.md`). The referee applies its
changes as written. **Where this spec and the review differ, the review wins.** Every builder reads the review's
"Build and proof decisions" table: **each of its rows is the acceptance text for that part, word for word** (S, C0,
B1, B2, B3, B4, B5 eligibility, B5 CPU and framing, B review gaps, A0-A8, A-close, C1/C2). The short list below names
each change so nothing is missed; the row text is the detail.

**Fact corrections (the review checked them in the code):**
- F1 (bake, A2): the bench adds each nearby tower BOX separately (`nav1 NavBench.gd:215-234`); it does not parse
  loose bodies in general. A trunk's place = the tile body's transform composed with the shape owner's transform
  (`LevelScatter.gd:124,132,147,329-355`). The crown in the picture is a candidate trunk, not a verified one.
- F2 (A4): `NavBench.gd:791` calls `agent.set_navigation_map(map)`; parenting an agent and setting
  `creature.nav_agent` does NOT bind it. The game code must bind the keeper's agent to the keeper-profile map (check:
  map RID equality; plant: the agent on the wrong map must FAIL). The keeper is removed on two different paths
  (`CoastWatch.gd:1183-1187`, `2138-2139`): free / release the nav objects on both.
- F3 (B3): the stop script's miss is NOT proven to be the exe name: it asks the same process finder before and after
  killing (`stop_lane.sh:11-19`), and `godot_guard.py:18-46` already queries `Godot%`. Re-running that query is not
  independent verification; `play_walk.sh:26-31,56` owns a lock and calls stop on ordinary completion (killing the
  caller could lose the evidence). Find the cause first (row B3).
- F4 (B2): `stage_bench.py:36-46` matches FAILED as FAIL; `:100-139` can return SAME with missing end evidence. Use the
  step index `LiveControl.gd:1346-1355` already writes on each event; keep event order; compare payloads; timestamps
  apart. A per-step "observer done" receipt with its event count tells a lost log from zero events.
- F5 (S, C): the naked `stagesel.py` command is wrong (it needs FROM_POINT and four arguments; `tools/live.py:169-186`,
  `stagesel.py:89-92`). Staged retries run as: `STAGE=1 AUTOQ=0 FROM_POINT=<run>/<index> tools/play_walk.sh tower
  --from "<exact step name>"`; verify the printed selected point before timing.

**Changes per part (the review's row is the detail):**
- R1 S: offline positive selection against its matching producer identity + a negative changed-game case (replaces
  the naked `stagesel` line). Record actual commit ids.
- R2 C0: archive the actual snag frame, holder / box poses and every touching body ON THAT TICK (the snag prints from
  `Carryable.gd:179-181`, not through the walk runner: a late log-tail picture cannot name the surface); "mixed /
  unknown" allowed. No edits to live inputs, tools or scripts in the running copy until the evidence is sealed (so the
  B builder works on files the C0 run does not load, or waits). Report counts honestly: a second fail = "2 / 2 on the
  compared setups", never "always".
- R3 B1: the bench starts ~150 m up the road: a short separate bench with a declared start beside a real box if
  needed; P2 picks up and wears by real input; resume the following step; exact wearer / item; remove + set down by
  input; the skip-wear plant must execute and fail before release; keep the moving-van / open-map fallback cases.
- R4 B2: as F4 + the review's row (fixtures for the false total and the phantom event, restore the logger state, an
  offline dropped / changed event must read DIFFERENT, missing evidence = UNRESOLVED, no manual SAME over a missing
  receipt, a changed blocker gets one matched repeat).
- R5 B3: as F3 + the row (capture PID, creation time, checkout, lane, lock token; prove with a deliberately missed
  live child; both entry points; keep the real refusal reason and a nonzero status; an ordinary recording still
  finishes).
- R6 B4: as the row (decoded non-empty PNG, step-specific game lines, run id, both file hashes after a second failure,
  missing-picture and missing-log controls incl. the recording wrapper). Prove it on `main` before the referee
  publishes the tool fix.
- R7 B5 eligibility: both entry points; refusal before side effects / input, also for a non-empty refusal list and an
  invalid type; each guard disabled on its own; a selector-only plant proves nothing about direct loading.
- R8 B5 CPU: SIMPLIFY: the existing sampler beside each timed run (interval, mean / max, speed, end points); no speed
  claim without it; CUT new camera / sampler work.
- R9 B review gaps: KEEP the three findings the spec deferred (§8 "NOT done": quiet hold, keeper path, old default),
  on the same short runs, as the row says (+0.3-0.6 h, 2-5 game min).
- R10 A0: keep the red and an issue-specific regression proof until fixed; "one line" is no test of whether a game fix
  belongs here.
- R11 A1: SIMPLIFY to shells and their real interaction stands (rotated footprints, grounded, visible / reachable
  pick-up by input, clear of neighbours); restore TowerShell4's old spot as the plant. CUT "every loose dressing
  item" (Q4 of the role view now: shells only).
- R12 A2: an independent trunk inventory from live physics shapes with a positive count; clearance at walkable height
  for both profiles; a nearby walkable control so an empty map cannot pass.
- R13 A3: chained leg A -> B; the REAL P1 and P2 routed helpers, not only the bench follower; per-tick contacts with
  collider / shape, point, normal, tick, episode; support faces excluded by the floor-angle rule (not "named
  Terrain"); the carried / worn item by identity (holder vs own item ignored; held item vs walls, loose blockers and
  a snag / drop COUNT); clean controls: slope / ramp, a box carry, a wall-free turn; a forced grazing route that still
  arrives must FAIL with its reason and spot.
- R14 A4 chase: real P2 motion (measured displacement before the catch), a real take, clearance / line of sight at the
  catch, map RID equality (F2); `keeper_no_nav` and the wrong-map plant each FAIL for their own reason; record the
  chase clip; define what happens when the target leaves the mapped patch (role view question below), incl. reset,
  departure, scene exit.
- R15 A4 patrol: SIMPLIFY to the existing lap / corner receipts + matched nav on / off from the same starting phase;
  measure repeatability before the tolerance; a keeper-only speed / corner plant must exceed it.
- R16 A5: the S8 negative timed from BEFORE the query; a reachable near-edge case needing the straight finish from
  the real helper; plants both ways.
- R17 A6: early-query and leaked-handle plants each on their own; scan the WHOLE process output through exit; test
  reset / respawn and departure; parse once per tower lifetime, the player profile on demand.
- R18 A7: remove Q7's causal claim (both routes crossed open ground); only an awake keeper on the real leg resolves
  seen / unseen; missing observations = UNRESOLVED.
- R19 A8: keeper only, never the shared creature speed; a real side-step with onset, excursion, recovery; the plant
  restores the old speed; a zero-event trial cannot pass.
- R20 A-close: one tower area pass + one set of frozen route pairs; reuse clean receipts, no re-runs for the report.
- R21 C1 / C2: the problem legs first; keep box stands, van clearance and ramp / deck paths until a replaced leg
  serves the same interaction; deadlines set before the fresh take; no walk edits after the proof; the retry command
  as F5; prove a chained point's prefix, identity, load and fresh outcome for steps 11-12; a staged continuation
  playing THROUGH a step does not test loading that step's own start; bench after 2-3 failed fixes; the fresh
  recorded take is kept even when stopping early.
- R22 Role view: Q4 (all loose dressing) -> shells only (R11). New Game designer question: "If P2 leaves the mapped
  ground, the keeper continues its ordinary pursuit (pick) or stops at the edge?"; perception / cover rules unchanged
  either way. Owners: level designer = reachable shell + usable box stand; artist = checks from pick-up height; AI
  programmer = map binding, fallback, lifetime; animator = a real moving chase clip; tester = route clearance vs item
  snag vs detection.
- R23 Order: setup -> watched frozen C0 -> B (stop / evidence first, then stage controls) -> A -> C (real producer,
  targeted repairs, fresh recorded take). No separate full-game pass.
- R24 Cost (replaces §0 / §8's totals as the range told to the user): builder **4.9-9.2 h**, **87-142 game min**;
  with planning, reviews and report **7.65-11.95 h**. Per part (I think, the review): S + C0 0.4-0.7 h / 11-18 min,
  B 1.5-2.5 h / 16-24, A 2-3.5 h / 25-40, C 1-2.5 h / 35-60. Track elapsed and active time apart; report actual
  usage after B and after the first tower producer; never spend the high end by default. Caps stay 1.5x the spec's
  full numbers, stop at 80 %.
- R25 U2 note (the review): a lean option that drops steps 13-18 or the video does not complete the tower walk the
  user asked for; it is a stop point, not an end.
