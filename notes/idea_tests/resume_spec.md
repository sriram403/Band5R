# Idea test 2: resume "load still, then trigger" (the spec)

Written 2026-12-02 by a fresh Claude (Opus 5.5), planner only, from `resume_plan_task.md`. Plan only: nothing built,
no game run. Skills loaded: game-dev, testing-and-verification, first-principles-solving, project-memory.
For review by GPT, then a fresh Claude builder. The user's decisions it serves: D1 (a resume is for FIXING speed, the
proof is the final fresh clean run), D2 (load still, then trigger), GPT's change (stage the step's start directly, no
generic "copy everything" promise), D4 (an idea test first, per-scenario report, real use only after the user's OK).

**The core, in one line:** the least wall-clock time from "I fixed step N" to "step N is being played again, the way
a fresh run would play it". Today at the tower that is ~7 min per retry (take 2 reached step 12 at 6:56); the bench
pattern from idea test 1 (a jump + declared setup) reached its first input ~31 s after an edit.

---

## 0. Facts this spec stands on (read in the code, 2026-12-02, branch `g16` in `dev`)

| Fact | Where | What it means here |
|---|---|---|
| Every step start already writes a save point `points/<run>/<i>.json` (game save raw + live parts + rv1) and `<i>.obs.json` (GateObs fields, incl. `input.@held`), immutable per run | `LiveControl.gd` 1031-1068 | No new save system: staging READS today's points; it adds a few fields |
| The game save puts van, items and players back AT REST (velocities zeroed), seats players, sets `engine_on = false`, restores story / map / Naresh, and calls `coast_watch.after_load` (a raw point never sets `cw_road`, so no road reset) | `SaveGame.gd` 163-303 | "At rest" is mostly free already |
| The live part keeps only `LIVE_GROUPS = ["ghat"]` (the ghat node's plain vars + its creature `problem`), every creature's POSITION only, the held item NAMES, Naresh's state | `LiveControl.gd` 660, 711-752, 1050-1065 | **The tower's state (CoastWatch vars, the keeper's vars, its round phase) is not in a point today** |
| The resume path refuses held items, crouch, ladders, engine on, a moving van, inputs held, recent hearing, running helpers, tweens, open watches (rv1 or not) | `walkgate.py` 450-517 | The tower's step-12 start is refused 4 ways (P1 + P2 crouched, CTRL + pad B held) before the exactness layers even run |
| Tower points also fail layer 2 on the static `Creature.funnels` (2 in a fresh world: the fishing village's + the keeper's; 1 after a restore, because nobody re-spawned the keeper) | `CoastWatch.gd` 1135-1137, `FishingVillage.gd` 245, job4 report "AUTOQ=0" | Staging spawns the keeper through the puzzle's own `spawn()`, which registers the funnel: right by construction |
| Crouch is NOT a saved state: it is `dev.held("crouch") or in_box`, i.e. the test driver holding CTRL / pad B | `PlayerRig.gd` 523-528; walk `crouch_both()` at step 9, `stand_both()` at step 14 | Staging crouch = re-press the held inputs the point's observation lists. Generic, no player code |
| `in_box` = holding a box, then `enter_box()` (drops it, wears it) | `PlayerRig.gd` 1037-1059 | In-box staging = `pick_up(box)` then `enter_box()`, in that order |
| The keeper's director keeps a GameClock stamp `_kp_last_ms`; more than 250 ms old at the next tick and it "goes back to its round at the nearest corner" (re-picks its target, prints `[cw] keeper back to its round at K<n>`) | `CoastWatch.gd` 917-939 | Any pause longer than 250 ms breaks its round unless the stamp is re-aged at release. A real trap, and the natural plant |
| `Creature.dormant = true` sets `suspicion = 0`, `state = WANDER`, `target = null` every tick | `Creature.gd` 433-442 | **The still pause must NOT use `dormant`** (it would wipe what was staged): freeze the creature with `process_mode = DISABLED` instead |
| A walking creature's speed is SET from its goal every tick (`velocity.x = v.x`, no ramp) | `Creature.gd` 790-793 | A creature walking its round can be staged at rest and loses ~1 tick on release: not momentum |
| The van's `toggle_engine()` has side effects (temp floor, sounds, refusals) | `Camper.gd` 1607-1638 | Staging sets `engine_on` from the point's van vars directly (D1 allows it) |
| Hearing: a sound is an event with an id; a listener ignores ids <= its `_heard_id`; rv1 re-ages `Hearing.recent` and restores `Hearing._next_id` | `ResumeV1.gd` 225-263 | Reuse that code as is: without `_next_id`, new sounds get old ids and the keeper never hears them |
| Every boundary in today's two walks has its movers STOPPED (drives end braked, walk helpers arrive); the only thing moving at a tower boundary is the keeper on its round (1.5 m/s, director-set) | `make_tower.py`, `ghat.json` steps | **No real walk boundary has a moving van or a running creature.** The momentum and must-refuse cases need a short made-up bench walk (D4 allows made-up scenarios) |
| Idea test 1's bench: Puzzles jump + declared setup, edit to first input 30.3-31.1 s (launch ~4 s, compile check ~13 s, world, jump) | `nav1/notes/idea_tests/nav_result.md` | The floor for a staged start is about the same ~30-40 s |

---

## 1. The mechanism

### 1.1 What a save point holds now, and what staging adds

Today (no change): the game save taken raw; `live_step`, `point_id`, `identity`; `live_puzzles` (ghat only);
`live_creatures` (positions); `live_held`; `live_naresh`; the rv1 record (bodies, van / item / player plain vars,
players' full pose, Problem's children, clock and frame ages, hearing, refs, rng seed); `<i>.obs.json` with
`input.@held`.

Staging adds ONE block, `stage`, written in the same tick as the point (test code, `StageV2.collect`):
- `puzzles`: for every DECLARED puzzle group present (1.3): its plain vars (`_snap_vars`, exists), and if its creature
  is out: the creature's plain vars, `global_transform`, `state` (already a plain var) and which property holds it.
- `inputs`: the driver's held keys / pad buttons / mouse buttons / pad axes at the point (from the same source GateObs
  reads for `input.@held`; axes added if missing: P2's LT is held across the tower's steps 5 -> 6).
- `players`: per player `crouching`, `in_box` + the box's name, `peeking`, `ladder` (name or ""), `knocked_t`,
  `is_on_floor`, speed. (Read only for the stage check and the refusal; staging gets crouch / peek from the inputs.)
- `movers`: the van's speed and `engine_on` / `parking_brake`; every carryable's speed and `sleeping`.
- `stamps`: each declared GameClock stamp as an AGE (now - stamp), like rv1's `live_clock`.
Size: a few KB. Nothing else is saved. No promise that this is "everything".

### 1.2 Staging a step (the load), in order

All test code (`scripts/dev/StageV2.gd`, called from `LiveControl._run_walk` when the run is a STAGED resume).
1. **Refusal first** (1.4). Refused -> try the point one step earlier (same producer run), at most 3 steps back;
   each step stepped back over is PLAYED normally. Nothing stageable in 3 -> fresh from step 1, with the reasons.
2. **Load:** the walk's `setup`, then `SaveGame.apply(point)` (exists: van / items / players at rest, seats, story,
   map, Naresh). Naresh's state as today (FOLLOW / WAIT / GO / IDLE only, exists).
3. **Puzzles:** for each declared group in the point: its plain vars back (`_unsnap_vars`, exists); if the point had a
   creature and none is out, call the puzzle's own spawn (declared); then the creature's plain vars, transform,
   `velocity = 0`, `reset_physics_interpolation()`, and **`process_mode = DISABLED`** (frozen, nothing reset).
   If the point had no creature and one is out (the tower's wake check may have spawned it): free it the puzzle's way
   (the tower: `reset(true)`'s creature lines; declared).
4. **Hands and boxes:** for each player: held item by name -> `pick_up`; worn box -> `pick_up(box)` then `enter_box()`.
5. **Van:** `engine_on` and `parking_brake` from the point's van vars, set directly.
6. **Inputs:** re-press every held input from `stage.inputs` through the driver's own calls (`down`, `pad_down`,
   `pad_axis`, mouse). This is what crouches P1 / P2 at the tower; the step's own actions later release them as in
   the fresh run (`stand_both()` at step 14).
7. **Clocks and sounds:** re-age the declared stamps and the creature's own `_item_ms` (now - age); hearing events
   re-aged and `Hearing._next_id` restored (rv1's `apply_clock` hearing part, reused).
8. **The still pause:** the world RUNS for 0.5 game s (physics on: items settle onto the ground, a held item hangs in
   its hands, capsules shrink to crouch), creatures frozen, no input but the held ones, the van on its brake.
   No walking into place: nobody moves by script in the pause.
9. **Stage check** (1.5) on an observation taken at the end of the pause, plus the 3 stage pictures (section 3.3).
   STAGE BAD -> the run stops before any step input, with the differences (never a "broken start" played).
10. **Release (the trigger):** stamps re-aged again (the pause aged them), the creatures' plain vars that a frozen
    node can't change are left as staged, `process_mode` back to INHERIT, the global RNG seeded with the point's
    seed (exists: seed-v1), watches the step needs re-armed (exists), and the step's own `do` list starts. The step
    triggers its own action; the creature carries on from its staged phase through its director.

Not done at the load: no exactness layers (layer 1 / 2 / 3, final / release checks), no paused hold, no 2 qualifying
games (D1). The rv1 path and autoq stay as they are for the ghat (untouched, still selectable).

### 1.3 What is generic, what a puzzle declares

**Generic (written once, ~150-250 lines):** steps 1-10 above, the generic refusals, the stage check, the pictures.

**Declared per puzzle:** a short data entry in `StageV2.gd` (test code), never code per step:

```
"coast_watch": {
  "creature": "creature",                 # the property holding its creature
  "spawn": "spawn",                       # its own spawn (director, funnel, look); no arguments
  "despawn": "stage_despawn",             # (only if a point had none and one woke up) see doubts 8
  "stamps_ms": ["_kp_last_ms", "gull_flush_ms", "gull_home_ms"],
  "refuse": ["kp_phase in ['lift', 'carry', 'leave']", "van_mode", "not pile.is_empty()",
             "not get_tree().get_nodes_in_group('tower_map').is_empty()",
             "creature != null and creature.state != Creature.State.WANDER"],
  "tells": ["[cw] keeper back to its round"],   # must NOT appear in the first 1 s after release
},
"ghat": {
  "creature": "problem",
  "spawn": "expr:_spawn_problem(road.point(hairpins[seen_hp()]), <van>)",   # what _restore_live does today
  "stamps_ms": [],                        # Problem's _item_ms is a Creature stamp (generic)
  "refuse": ["problem != null and at_stop and breath_state == 'holding'"],  # a posed lean-in mid-hold (builder confirms)
  "tells": [],
  "after": "fog_to_mood",                 # the fog only reaches the mood when it changes (_restore_live 741-746)
},
```
A new puzzle = one entry like these (~6-8 lines). What the entry can't name (object references, run-time built
nodes, lists of bodies) is either rebuilt by the puzzle's own functions (spawn) or a refusal. That is GPT's change:
stage directly, and when a start needs something the entry can't rebuild cheaply, start earlier.

### 1.4 Refusal: "start one step earlier"

Generic (from the point's own fields, offline in `tools/live.py` before any launch, and again in the game):
- **momentum:** the van faster than 0.3 m/s; a carryable faster than 0.3 m/s or not sleeping off the ground; a player
  not on the floor (jumping, falling, knocked) or faster than 0.5 m/s on foot;
- **a creature not on its plain round:** `state != WANDER` (CURIOUS / SEARCH / TAKE: it runs at up to 7 m/s and has a
  target), or `scared_t > 0`;
- **a player on a ladder** (frame stamps), **knocked / taken** (`knocked_t > 0`, the white-out), **a map open**;
- **test state:** a spawned helper running, open watches nobody can re-arm (needs re-arm exists), tweens running.
Declared: the puzzle's `refuse` expressions (1.3). Kept from today: nothing else (crouch, held items, held inputs and
engine on are now STAGED, not refused). Every refusal names its reason in the run's log and in the result.

### 1.5 The stage check (tolerant: it proves the start is the step's start, not bit-exact)

Compared, point vs the observation at the end of the pause:

| What | Rule |
|---|---|
| each player: position, yaw | 0.15 m, 3 deg |
| each player: seat, held item name, in_box + box name, crouching | exact |
| the van: position; engine_on, parking_brake | 0.15 m; exact |
| each sleeping carryable: position | 0.15 m (a box that fell over in the pause is a BAD) |
| each creature: position, body yaw, head_yaw | 0.15 m, 5 deg, 5 deg |
| each creature: state, suspicion, target | exact (suspicion 0.01) |
| declared puzzle vars, discrete (kp_phase, kp_target, gull_state, phase, ...) | exact |
| declared puzzle vars, float (kp_corner_t, gull_t, ...) | 0.05 |
| the puzzle's `tells` in the first 1 s after release | none (checked after release; a tell stops the run as STAGE BAD) |

STAGE BAD lists every difference. It is a check on the staging code, never on the game.

### 1.6 Where it lives, game code vs test code

- **Its own copy:** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\rs2`, a git worktree of the `dev` repo on a new branch
  `rs2` from `g16` (`git worktree add ..\rs2 -b rs2 g16`), its own `appdata/`, a copy of `tools/godot` (not in git).
  Nothing merges into `g16` or `main` before the user's OK. Leave `dev`'s other-thread files alone.
- **Test code only** (expected): `FindingNaresh/scripts/dev/StageV2.gd` (new), `LiveControl.gd` (collect the `stage`
  block; a staged branch of the resume path), `tools/live.py` (`--stage` / `STAGE=1`: the default resume becomes a
  staged one, plus the offline refusal and the step-back), `tools/method/stage_bench.py` (new: runs the scenarios,
  compares outcomes, writes the rows), `tools/live/make_stage_bench.py` -> `stage_bench.json` (the bench walk, 3.2).
- **Game code: none.** The plants (3.4) are test-side switches read only in `StageV2.gd` (through `Plant.on`, which
  test code already uses). If the builder finds it needs a game change (a helper on Creature or CoastWatch), it stops
  and writes it down first: a game change in a resume trial is a smell.

---

## 2. The measure (what the user cares about)

Per scenario:
1. **Same outcome as the fresh run? Y / N.** "Outcome" = (a) the step's expect names, each PASS / FAIL, in the same
   order (`walkgate.next_step` does this offline); (b) on a FAIL: the same kind (`stuck` / `do` / an expect) and, for
   a stuck, the same mover and blocker name; (c) the side-effect receipts of that step (2.1) the same; (d) the step's
   time within +-25 % or +-3 s (reported, not required). Not bit-exact, by D1.
2. **What the old failure really cost, resolved / unresolved** (the template's own line): what today's tools did at
   this start (replayed from step 1 / refused / qualified), and whether staging removes that cost here.
3. **Speed, only with matched end points:** from the retry's LAUNCH (the fix already saved; the edit's own time is
   left out of both arms) to the first input of the target step, wall seconds and game seconds. The replay arm is the
   fresh producer's own launch -> that step's first input (it IS a replay from step 1). A rv1 arm (ghat 14) adds its
   gate waits. Anything else: "not comparable".
4. **Every staged start's pictures looked at** (3.3), one line each.

### 2.1 Side-effect receipts (no check reads only "it got there")

Read from the run's own logs / event files for the step: every mover's contacts (MoverWatch's touching names,
`movers.jsonl`), stuck lines and side-steps; the keeper: `seen_now` ever non-empty, max `suspicion`, `[cw] keeper back
to its round` lines, `[cw] sound ...` lines, state changes; the tower: `box_events`, `gull_flushes`, `creaks`,
`tw_clean()` at the step end; the ghat: `events.jsonl` (pours, net, engine, breath, phase), coolant / temp change;
pickups / drops / box wear. A scenario's row lists each receipt fresh vs staged with SAME / DIFFERENT.

### 2.2 Two references before a DIFFERENT is believed (testing skill §1)

A staged outcome that differs from the fresh one is not read as staging's fault until: a second staged run is
compared with the first (free-ish, ~1 min): two staged runs that agree with each other and not with fresh = a state
staging misses (find it); staged runs that disagree with each other = real noise (then one more fresh reference if
the budget allows, else "unresolved").

---

## 3. The scenarios

All at 1x, lane a (lane b only if another copy isn't using it), each run watched (never fire and forget). One fresh
PRODUCER run per walk gives every point of that walk (points are immutable per run) and the fresh outcome of each
step it plays.

| # | Target start | What it tries | Should happen | Measure | Pictures |
|---|---|---|---|---|---|
| **S1** (the costly case) | tower step 12: P1 and P2 crouched at the chimney cover (B3), P2's box left on the ground there, the keeper on its round | the whole stage: crouch via held CTRL + pad B, the keeper spawned + placed + its round phase, the funnel, the shells, the gulls on the rail | staged at step 12 itself (no refusal); step 12 then plays as fresh on `g16` did: **FAIL, P1 stuck on the chimney on the leg to the throw stand**, and the same chain (side-step into the open, seen, taken) | outcome Y / N (stuck mover + blocker + seen); stage check; contacts; speed: launch -> step 12's first input, staged vs the producer's ~7 min | P1 view, P2 view, a high side view of B3 with both players, the box and the keeper; the same three at the producer's point |
| S1b (full only) | the same start after a route edit (job 4 Open 1: a leg round the chimney's end, then the shell) | the real use: fix, retry from the failed step | staged retry plays the edited step; a FRESH run of the edited walk is the reference | outcome vs the fresh edited run; failure -> retry first input (matched) | as S1 |
| **S2** (item held) | tower step 10: P2 HOLDS a box, both crouched at the hut wall (B1), the keeper on its round | a carried box attached and usable: P2 must walk with it, set it over itself (X) at the chimney, and the keeper walks past it ~5 m off | staged; PASS "it walked past P2's box and never knew", as fresh | outcome; keeper closest distance to the box, `seen_now`, max suspicion; box contacts on the way (the box held out in front caught walls in job 4) | P2's view with the box in hand; high side view |
| **S3** (momentum) | bench walk step 3: the van ROLLING (~25-30 km/h), cut mid-drive (3.2) | the refusal: a moving van can't be staged at rest | **refused: "van moving 7.x m/s: start earlier"**, staged at step 2 (van at rest, engine on, both in) and steps 2 -> 3 played; step 3's outcome as fresh | refusal line names the speed; outcome of step 3; the step-2 stage check (engine on staged directly) | the step-2 stage pictures (both seated, engine on) |
| **S4** (the ghat, vs the old resume) | ghat step 14 (index 13: P2 to the spring with the pot; the rv1-qualified point) AND ghat step 16 (index 15: P2 HOLDS the full pot and pours) | staging on the puzzle rv1 already knows; step 16 is a start rv1 REFUSES (held pot) | 14: staged, same outcome as fresh ("P2 holds a full pot"); 16: staged, same outcome ("the water went in", coolant up by the pot's litres) | outcome; for 14 the speed of three arms: replay (producer), rv1 resume (full only: a qualification under `rs2`'s identity first), staged; for 16 "old cost: refused -> replay" resolved / unresolved | P2 at the spring / at the bonnet with the pot in hand |
| **S5** (MUST REFUSE) | bench walk step 6: P1 was TAKEN carrying the map (white-out), the map lies on the keeper's pile | a start the entry can't rebuild cheaply (a run-time map node on the pile + P1 knocked + the keeper not on its plain round) | **refused** with all three reasons, **never a broken start**; staged at step 5 (P1 standing in the open, the keeper calm), steps 5 -> 6 played, outcome of 6 as fresh | the refusal reasons; step 6's outcome; (full only) a FORCE control: staging step 6 anyway must come out STAGE BAD (map missing on the pile / P1's state) | step-5 stage pictures |
| **S6** (my hard pick) | tower step 11: P2 WEARING the box (in_box), crouched by force of the box, P1 crouched at B1, the keeper just past P2 heading away | the hardest hand state (box worn = pick up + wear, in order) next to a creature 5-10 m off, AND whether the outcome depends on the pause length: run at a 0.3 s and a 1.0 s pause | staged both times; PASS "both at B3, P2's box left there, never seen" both times | outcome x2 (must agree with each other and fresh); P1's bump count on B1's end (job 4 saw 2: must match fresh); the keeper's tells | P2 inside the box (its own view), high side view |

Why these: S1 is where the hours went; S2 and S6 are the two hand states (carried, worn); S3 and S5 are the two
reasons to start earlier (movement, not-cheap state) and BOTH can only come from a made-up walk, because today's walks
stop every mover at every boundary; S4 is the comparison and the held pot rv1 refuses. S6 also tests the one free
parameter the design adds (the pause length).

### 3.2 The bench walk `stage_bench` (made up, ~2.5 game min)

1. F1 Puzzles -> the coast watchtower, then the walk `tower`'s declared step-1 setup (`tw_arrive_setup`: the van 150 m
   up Beach Road, both in, engine on).
2. Drive down Beach Road towards the lay-by and **cut the step when the van is ~60 m short of it, still rolling** (a
   `drive` with `until` and no stop, or `down W` + `until` distance; the builder checks the van is at >= 5 m/s at the
   boundary, in the point itself).
3. On to the lay-by, stop, engine off.
4. Both out; P1 holds the map (`M`, the map's holder P1, as the walk's step 15 shows it).
5. P1 walks out into the open towards the keeper's round (declared: the goal is a spot on the keeper's leg; no hiding).
6. `until` P1 is taken (the white-out) and the map is on the keeper's pile (`tower_map` group non-empty).
7. Wait 3 s (the boundary of step 7 is a second refused point: P1 still knocked).
Its first fresh run is the producer for S3 and S5. It is a test of the staging only, never a test of the puzzle.

### 3.3 Pictures

`StageV2` takes three pictures at the end of the pause (before release): each player's own view, and one high side
view framing both players and the creature (or the van). The producer takes the same three at the same points when
run with `STAGE_SHOTS=<step indices>` (test code, in the tick after the point). The builder looks at every pair and
writes one line each in the result (what is in hand, who crouches, where the keeper is, anything floating or sunk).
Debug-with-pictures applies: a STAGE BAD or DIFFERENT gets its own picture of the moment first.

### 3.4 The proof it can fail (planted mistakes in the STAGING, test-side switches)

| Plant | What it breaks | The check that must FAIL | Scenario | Reach (traced) |
|---|---|---|---|---|
| `stage_no_hold` | step 4 skips `pick_up`: the held item is left where the save put it | stage check "p2.held: TowerBox<n> vs null" (STAGE BAD); with the stage check off as a control (full only), the outcome: S2's "never knew" fails (P2 has nothing to wear) | S2 (and S4-16: "the water went in" fails) | every point with a held item: S2's start always has one |
| `stage_stale_stamp` | step 10 skips re-aging the declared stamps: `_kp_last_ms` is 500+ ms old at release | the tell check: `[cw] keeper back to its round` within 1 s of release (and the keeper's target changes) | S1 | always: the pause (0.5 s) is longer than the 250 ms threshold, so the tell fires on the first director tick |
| `stage_mid_turn` (full only) | step 3 leaves the keeper's body yaw as `spawn()` set it (facing K3 -> K4) | stage check "creature yaw" (> 5 deg off) | S1 or S6 | whenever the staged keeper isn't on the K3 -> K4 leg: log its leg in the point; pick the scenario whose point isn't |

Each plant is PROVED only when its named check FAILS with the plant and the same check PASSES in the clean staged run
of the same scenario. A plant whose state isn't reached (logged count 0) is "no opportunity", not a pass.

### 3.5 Result page template (`notes/idea_tests/resume_result.md`, every field required)

```
## S<n> <name>
- Target start: <walk> step <n>; staged at step <k> (<n - k> earlier); refused at: <steps, each with its reasons>
- Stage check: PASS / BAD (<differences>); tells after release: none / <lines>
- Same outcome as the fresh run? Y / N   (expects: fresh <names PASS/FAIL> | staged <...>; FAIL kind / mover / blocker)
- Side effects (fresh | staged | SAME/DIFFERENT): contacts <...> | seen / max suspicion <...> | sounds <...> |
  box / gull / creak events <...> | pickups / drops <...> | (ghat) pours, coolant <...>
- Second staged run (only if DIFFERENT): agrees with run 1? Y / N -> <state missed / noise / unresolved>
- What the old failure really cost: <today's tools here: replay from step 1 / refused / qualified>; staging: RESOLVED /
  UNRESOLVED (<why>)
- Speed (launch -> first input of step <n>): staged <wall s / game s> | replay <wall s / game s> [| rv1 <...>]
  or "not comparable: <why>"
- Pictures (looked at): <path> - <one line> ... (fresh | staged pairs)
- Game s / process s for this scenario; lane; CPU note
```
Plus a plants table (plant, check, FAIL with plant? PASS clean? PROVED / NOT), a running tally (PC clock read each
time, never estimated), and "Not tested, one line each".

---

## 4. Cost (1x, from the code; each run watched)

| Part | Builder h (est.) | Game min |
|---|---|---|
| T1 the `stage` block in the point (puzzles, inputs, players, movers, stamps); `coast_watch` + `ghat` entries | 0.5 | - |
| T2 `StageV2.gd`: load, puzzles, hands / boxes, van, inputs, clocks + hearing (reuse), pause, release | 1.75 | - |
| T3 refusal + step-back (offline in `live.py`, again in game) | 0.5 | - |
| T4 runner wiring (`--stage`, default resume staged under `STAGE=1`, rv1 untouched) | 0.5 | - |
| T5 the stage check + pictures + `stage_bench.py` (outcome + receipts compare) | 1.25 | - |
| T6 bench walk `stage_bench` | 0.25 | 2.5 (its producer) |
| Producers: tower (fresh to step 12's FAIL, `STAGE_SHOTS=9,10,11`), ghat (fresh through step 16) | - | ~7.5 + ~7 |
| S1 (+ a repeat allowance) | - | 2 |
| S2 (step 10 is ~2:47) | - | 3.5 |
| S3 + S5 (two staged runs on the bench producer) | - | 3 |
| S4: staged 14 + staged 16 | - | 3 |
| Plants `stage_no_hold`, `stage_stale_stamp` | 0.25 | 2 |
| Result page, pictures, tally | 0.5 | - |
| **Lean core total** | **~5.5 h** | **~30 game min** (~50-60 process min) |
| + S1b (edit + staged retry + a FRESH edited reference to step 13) | 0.25 | +10 |
| + S6 (two pause lengths) | 0.1 | +2.5 |
| + S4's rv1 arm (qualify step 14 under `rs2`'s identity: 2 games, then a rv1 resume) | 0.1 | +5 |
| + `stage_mid_turn`, S5's FORCE control, the stage-check-off control for `stage_no_hold` | 0.25 | +4 |
| + repeats for DIFFERENT outcomes (2.2) | - | +5 |
| **Full total** | **~6.25 h** | **~57 game min** (~1.5-2 process h) |

Calibration, honestly: idea test 1's builder finished in ~29 builder min against a 2.8 h estimate, so the hours above
may be 2-5x high. This one touches the intricate resume path of `LiveControl.gd` (1,400 lines) rather than adding a
standalone bench, so I'd expect the ratio to be smaller here. The game minutes are the firmer number. Budget cap for
the builder: the lean core's game minutes x 1.5 (45), stop and report at 80 %.

**Lean core = S1, S2, S3, S4 (staged 14 + 16, rv1 compared offline: "would it refuse?" from `walkgate.py refuse`,
speed "not comparable" without the rv1 arm), S5, plants `stage_no_hold` + `stage_stale_stamp`.**

**NOT done in this test (either version):** no exactness or "proof" from a resume (D1: the final fresh run proves);
no recorded take joined at a staged start (`record_walk.sh`'s joins); no 2x test speed; no ladders, swimming,
seated-driving starts, Naresh in a job or a ride (all refused); no change to rv1 / autoq / the ghat's qualified
points; no merge; no use on the real tower walk until the user's OK (then: finish the walk with staged retries, and
the fresh video run is the proof).

---

## 5. Doubts before a single run

1. **The real tower step-12 failure may not be the same twice even fresh.** It is a chain (stuck on the chimney ->
   side-step into the open -> seen -> taken), and "seen" depends on where the keeper is when P1 is exposed. If staged
   differs, 2.2 decides; the outcome may honestly read "unresolved: noise" there. Still the most useful case.
2. **Declared entries can miss state that only a LATER step shows.** The stage check and the outcome cover the staged
   step; a staged run that goes on to step 13, 14 ... carries any miss along, and those later outcomes are not
   certified here. By D1 that is acceptable (the fresh video run proves), but a builder must not read "steps after a
   staged start passed" as proof.
3. **The creature's other run-time state is left to rebuild itself** (its built children, eye / glow materials, the
   `seen_now` list, `_lean` / `_crouch` easing). Under D1 a few frames of easing are fine; a visible pop in the stage
   pictures is not and goes in the result.
4. **0.5 s of running pause** lets the gull / creak / mist timers in CoastWatch's own `_physics_process` run on while
   the keeper is frozen (`gull_t` advances 0.5 s). Declared float vars are re-applied only at the load; I judge that
   harmless (the gulls are on the rail at S1 / S2 / S6), but a start with the gulls in flight would drift 0.5 s. Not
   in the lean core.
5. **The held inputs come from the driver.** If the driver's flush between steps or the 2-paused-frame startup ever
   drops a held key, crouch silently doesn't happen; the stage check (crouching exact) catches it, but it would cost a
   run to find.
6. **Producers are long.** The tower producer (~7.5 min) and the ghat's (~7 min) are half the lean minutes. If the tower
   walk's step 12 has changed behaviour on `g16` since job 4 (e.g. an earlier step now fails), S1 can't be produced
   without fixing that step first: the builder stops and reports instead of fixing the walk (no walk changes in this
   test, except S1b's single route edit).
7. **The bench walk's "rolling at the boundary" and "taken with the map" are made up and may need 1-2 tries to
   produce** (a drive helper that brakes at its `until`; the keeper's take timing). Each try ~2.5 min.
8. **A point with no keeper where one wakes up during the load** (the tower's 0.5 s wake check) needs a declared
   despawn that doesn't reset the whole puzzle (`reset(true)` also restacks the boxes and clears the gulls). No lean
   scenario has such a point (the keeper is out from step 2 on); the builder declares it only if a run meets it.
9. **The ghat's `refuse` line for a posed lean-in is my reading, not a measured fact** (the builder confirms from
   `Ghat.gd` which encounter phases rebuild from plain vars). No lean scenario starts mid-encounter.
10. **The builder-hour estimate is uncertain both ways** (see the calibration line in 4). The 1.5-2 h figure from the
    brainstorm covered steps 1-10 only; the trial's checks, bench walk, producers and result are the rest.

---

## REVIEW AMENDMENTS (referee, main thread, 2026-12-02 ~11:55 PM) -- these OVERRIDE everything above

Source: GPT Astra 6.2 high's review `resume_review_gpt.md` (work Codex, Standard tier). Applied as written; no spec of
the referee's own. **Disputes: none.**

### R1. Final set (replaces section 3's list)
- **Run:** S1 (tower step 12), S3 (moving van, shortened), S4-16 (ghat: held full pot, measured transfer), S5
  (unsupported start, simplified), S6 (worn box, ONCE at the normal pause), plus **one edited retry on the short bench**
  (S1b simplified), and **two plants**.
- **Cut / reported UNTESTED:** S2 as a separate retry (its fresh step still gives evidence; "carrying a box past
  obstacles on resume" untested); S4-14 is NOT re-run (use the recorded qualified comparison and the old selector's
  actual decision; never quote an rv1 speed not measured under comparable identity; no requalifying); the map left on
  the keeper's pile (untested); S6's pause-length sweep (only to diagnose a discrepancy); the forced-unsafe-load,
  bypassed-checks and yaw plants.
- **S1b:** a real target-action edit on the short bench, reusing a pre-edit point, compared with fresh edited actions;
  the edited action must execute. Report which source edits still invalidate a point. Tower route repair is its own job.
- **S3:** a small real-input walk: stopped, seated, engine on -> accelerate -> a measured rolling boundary -> brake.
  The saved point must exceed 5 m/s, give the named refusal, actually replay the preceding actions, and match the
  stopping outcome. Seat occupants need no on-foot floor test. Check the brake state at release (the tower arrival
  setup releases it on purpose, `PlayTest.gd:8098-8112`).
- **S5:** an on-foot map-open boundary appended to the short bench. Witness the right holder and the map UI really
  open at that boundary (read UI state independently, not a JSON flag), the refusal before the target input, then the
  fall back to the preceding closed-map start, opened normally and closed with the target step.
- **S6:** verify P2 removes the box once, where it lands, the keeper's reaction; a recurring obstruction is material
  (record the bump count).

### R2. Load order and the hold (replaces 1.2 where they differ)
- **Spawn FIRST, then restore the chosen puzzle and keeper fields** (spawn writes leg, from, target and last-tick
  time and clears van encounter state; the ghat restore already spawns first, `LiveControl.gd:732-751`). Confirm the
  funnel appears once, the keeper faces the saved leg, and actually walks that leg after release
  (`CoastWatch.gd:1120-1139, 1803-1810`).
- **Not "dormant" for the hold** (it wipes suspicion, target, state, consumes hearing, still falls,
  `Creature.gd:433-442`). Disabling processing is a candidate, not proof: CoastWatch ticks creaks, gulls, van and
  wake-up every physics frame and gull time advances even on the rail (`CoastWatch.gd:1052-1086, 1668-1676`). Hold
  the consequential puzzle updates through settling; verify ZERO new gameplay events during the hold and ONE first
  action after release; restore the prior processing mode. (Drop the "gulls equal within 0.05 s" claim.)
- **The stale-stamp trap bites only when the plain-round director runs** and the age is > 250 game ms (carry, leave
  and van paths return earlier; the nearest corner can already be its target). Require the reset log line AND a
  witnessed director call, not a changed target (`CoastWatch.gd:914-941`). A stale hearing id can suppress events:
  where the step makes a relevant sound, check it is handled once.
- **At rest, really:** carryables get linear speed cleared but NOT angular (`SaveGame.gd:166-180, 237-261, 272-290`):
  check a box's up direction and that it stays supported (attached / worn / stowed items may be above the floor).
- **Held vs worn:** entering the box drops the held object before wearing it; removing it can put it back in hand
  (`PlayerRig.gd:523-528, 1037-1059`). Restore only supported CONTINUOUS controls; never replay an interaction press
  during setup; check the first real press still has its intended effect. GateObs loses the signed axis value
  (`GateObs.gd:91-105`): capture it if axes are supported.
- **Refusal facts:** hearing and a frozen van's stored speed are lifted by a valid rv1 (section 0's "rv1 or not" is
  wrong for those two). Two crouched players + CTRL + B give THREE reason strings (shared key list,
  `walkgate.py:450-517`). Store refusal facts while the producer can see live objects (Python can't evaluate a
  scene-tree expression on a saved point). An older point missing required fields is ineligible, with a reason.
  Limit participation to the active puzzle.

### R3. Selection (T3 / T4)
One opt-in path through the normal retry; one saved eligibility record, re-checked in game. **Search the compatible
earlier points nearest first** (no fixed three-step cutoff): report the distance and why each closer point failed; none
-> report the fresh fallback and the unresolved replay cost. Inspect what the OLD default actually selects (incl.
earlier qualified points, `tools/live.py:80-92`): step 16 being refused alone doesn't prove "replay from step 1".

### R4. What counts as "the same step" (section 2, sharpened)
- **Start observing before the first action in BOTH arms.** The tower's walk observer starts lazily on the first
  `tw_clean()` call (`PlayTest.gd:8130-8162`): a resume can first call it at the final expect and miss an earlier
  sighting. Record the producer's clean / dirty status at entry; collect step-local events from release to the
  terminal event. A missing observer, picture or producer = **UNRESOLVED**, never a clean zero.
- Agree the consequential observations BEFORE running. S1: P1 contacting the chimney on the throw-stand leg, any
  escape into view, the terminal reason (incl. "taken"); report the fresh chain actually seen. S4: pot ownership,
  water removed, coolant gained. Record participant, order, named obstacle; repeated samples on one contact = one
  episode.
- At the saved instant compare the keeper's position, facing, leg and target to the producer. Across runs these may
  vary (report the values): position at exposure, corner wait, exact peak suspicion, contact sample count, elapsed s.
  **Material:** crossing the seen threshold (0.3), a take, a changed blocker, hearing the decoy, a missed transfer.
- Two agreeing staged runs vs one fresh = suggests a missed state; two disagreeing staged runs = maybe a staging race;
  neither names the cause. On a difference repeat once from the SAME point, then an independent fresh reference if
  affordable; until explained, that outcome stays UNRESOLVED.
- `walkgate.next_step` compares whole log lines and can fail on elapsed time (`walkgate.py:661-683`): compare the
  named action, verdict, terminal reason and agreed side effects separately; capture the same three views without
  advancing one arm extra ticks.
- **Timing:** both arms from invoking the retry to the first target action (incl. point selection, preflight,
  fallback steps); log the first real player input if the step starts with a wait; launch separately. Report
  failure-to-input only when the failure, the edit / idle gap and the retry were actually timed. 6:56 and ~31 s use
  different end points: never compare them.

### R5. Plants and checks (3.4 / T5 / T6)
- **Two plants:** a missing pickup on S4-16, a stale stamp on S1. Each needs the named failed check, evidence the plant
  executed, and its clean counterpart; a stale-stamp plant that never reaches its director = "unproved". The two
  refused real points are negative controls, each paired with an earlier start that works.
- Keep: paired player / side views, independent observations, a per-scenario row with the concrete failed checks,
  evidence, old start, both timings and unresolved effects; position alone misses an overturned box; look at the
  pictures before judging. Branch isolation, watched runs, final fresh acceptance.

### R6. Budget and cap
**~4-5 builder h, 24-30 game min at 1x** (~14.5 for the tower + ghat producers, ~2-3 for S1 / S6, ~1-2 the pot, ~4-6
the bench incl. the edited reference, ~2 plants, the rest short repeats; a 7-min fresh repeat is extra). **Report at 36
game min; hard cap 45 game min.** Do not spend the reserve fixing the walk. Setup changes, a required point never
exists, or the hold itself changes gameplay -> report the cost and the case as UNRESOLVED.
