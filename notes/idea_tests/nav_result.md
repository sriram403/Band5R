# Idea test 1: Godot's own pathfinding at the tower chimney (result)

Builder: a fresh Claude (Opus 5.5), branch `nav1`, worktree `D:\mine\Agentics\T3_Code_Works\FindingNaresh\nav1`.
**Started 2026-12-02 22:34 (PC clock), done 23:05 (~31 builder min).** Spec: `nav_spec.md` (REVIEW AMENDMENTS
A1-A10 rule). Task: `build_nav1.md`. Raw rows: `shots_nav/result.jsonl` (one JSON row per mode per case).
Pictures: `shots_nav/` (top views: cyan = the walkable map, yellow = the real pieces, red = the planned path,
green = where the body really went, crosses = start / goal).

## In one line

Godot's built-in map, baked for a 52 x 52 m patch round the tower in **15 ms**, walks P1 round the chimney on the
exact leg take 2 got stuck on (5.0 s, no stops), takes the keeper straight to P2 (1.4 s, no side-step), refuses an
unreachable goal at once, and walks 10 / 10 frozen pairs; edit to the first input is **~31 s**. Nothing hit a Godot limit.

## Checkpoint (A2; written at 23:00, ~26 builder min, well before the 90 min mark)

- The mesh: `shots_nav/bake_patch_top.png` (the whole patch) and `shots_nav/bake_chimney_top.png` (close on the
  chimney, the hut wall, the boat): the map hugs every piece with a ~0.4 m margin, gaps between pieces wider than
  0.8 m stay open, the box TowerBox2 is cut out.
- S2 attempts: 6 launches of S2 (2 before the last-bit rule and the two-leg split, 4 after); every one after the
  fixes gave the same rows (times within 0.2 s).
- Retry time (edit -> first input): 31.1 / 30.3 / 31.0 s (below).

## Verdicts

Times are game seconds from the first input. "Stuck" = the bench's own stall rule (under 0.3 m of progress in 2 game
s); "side-steps" = the keeper's own `_unstick` count. Expected = the path's length / walk speed.

| Case | What | BASELINE (today) | NAV (Godot's map) | Verdict | Pictures |
|---|---|---|---|---|---|
| Bake | patch parse + bake, a known pair | - | parse 15-22 ms, bake 15 ms, map ready in 4 frames (35-57 ms), 289 polygons; the known pair routes (end 0.08 m off) | PASS | `bake_patch_top`, `bake_chimney_top` |
| S1 | open ground, 8.9 m (positive control) | ARRIVED 2.0 s | ARRIVED 2.1 s (path 9.0 m, expected 2.1 s), 0 stuck | SAME (both pass, as a control should) | `s1_nav_top`, `s1_baseline_top` |
| S2 leg A | step 11's end -> the shell stand, 2.1 m, crouched | ARRIVED 1.0 s (0.39 m off), 0 side-steps | ARRIVED 1.7-1.8 s (0.37 m off), 0 stuck, last 0.48 m walked straight (the stand is inside the map's margin) | SAME | `s2a_nav_top`, `s2a_base_top`; before the fix `s2a_nav_stuck_side` |
| S2 leg B | the shell stand -> the throw stand, 7.9 m, crouched: **the leg take 2 stuck on** | first stuck at (1368.81, 27.76, -104.98) after 3.05 s, "against the chimney", **take 2's exact spot**; 1 side-step, then ARRIVED 7.7-7.9 s. In take 2 that side-step is what walked P1 into the open, where it was seen | ARRIVED 5.0 s (path 9.9 m round the chimney's barrel end, expected 4.8 s), **0 stuck, 0 re-plans** | **YES** | `s2b_nav_top`, `s2b_base_top`, `s2b_base_side` (P1 pressed on the chimney beside the barrel), `s2b_base_stuck_view` (P1's own view: the chimney wall) |
| S3 | 10 frozen pairs (4 across a cover, 6 random, seed 7), NAV only (A3) | - | **10 / 10 ARRIVED**, 0 stuck, 0 re-plans, 0 endpoints refused; times 2.0-4.7 s, each within 0.35 s of expected; every arrival level with the goal | YES | `s3_1_top` ... `s3_10_top` (`s3_2_top`: round the hut wall; `s3_3_top`: round the chimney; `s3_8_top`: round the ramp's end, it brushed it for 4 ticks) |
| S4 | the keeper in TAKE on P2, the chimney between them (take 2's positions) | CAUGHT 5.4 s, **1 side-step** (hit the chimney's corner, then flung ~11 m sideways), 0 hops | CAUGHT **1.4 s**, 0 side-steps, 0 hops, kept 0.5 m off the chimney | **YES** | `s4_baseline_top`, `s4_baseline_sidestep_side` (the keeper against the chimney's end, P2 beyond), `s4_nav_top` |
| S8 | goal on top of the upturned boat (on the map, but its own island) | - (A3) | NO PATH: the path ends 1.70 m short -> refused in 2 ms, 0 inputs, 0 m moved | PASS | `s8_top` |

Hand waypoints needed (spec's count, legs run only): **0** for NAV on S2 legs A and B and all of S3. Today's walk
needed one hand detour on leg B (step 11's "stand 1.8 m back" and the side-step) and still failed in take 2.

## Not tested (A1's cuts), one line each

- **S2b: UNTESTED.** Same stance and goal as S2 once crouch is held.
- **S5: UNTESTED.** The keeper and the players pass through each other under today's collision masks, so arriving tells nothing.
- **S6: UNTESTED.** A stealth failure is about WHEN the player moves, not an engine reason.
- **S7 / S7b: UNTESTED.** The ladder and the ramp are not on the failed leg.
- **S3c / S2c: UNTESTED.** A carried box and stale geometry (a box moved after the bake) are real possible misses, never priced here.
- Also not tested: a narrower body profile and low ceilings (one profile, radius 0.40, height 2.6, for both bodies);
  the whole map (one patch only); a re-bake while playing; the keeper's NAV over a long chase or with P1 moving.

## Speed

- **Bake:** parse 15.4-22 ms, bake 14.6 ms, map answering after 4 frames (35-57 ms). 289 polygons, 3196 faces.
- **Edit -> first input (3 launches):** **31.1 s, 30.3 s, 31.0 s**. Each = saving the edit, ~3.5-4 s to launch,
  the ~13 s compile check, loading the world, the jump and the bake. (A 4th launch, 52.7 s, ran `tower` first: not counted.)
  For comparison, take 2 reached step 12 at 6:56 on its recording clock.
- One whole S2 launch: ~61 s wall clock.

## Running tally (game = the scenario's own time; process = launch to exit, wall clock)

| When | What | Game s | Process s | Game min total |
|---|---|---|---|---|
| 22:43 | bake run 1 (parse took the whole map; the map query wasn't ready) | 2.7 | ~40 | 0.05 |
| 22:46 | bake run 2 (patch parse, ready-by-query, known pair PASS) | 2.6 | ~35 | 0.09 |
| 22:48 | S1 | 7.5 | ~45 | 0.21 |
| 22:49 | S2 (one leg, NAV stuck 0.51 m short) | 25.5 | ~70 | 0.64 |
| 22:51 | S2 (two legs, last-bit rule) | 21.6 | ~61 | 1.00 |
| 22:52 | S4 | 27.1 | ~65 | 1.45 |
| 22:53 | S2 (pictures at the moment) | 21.6 | ~61 | 1.81 |
| 22:54 | S3 | 39.6 | ~80 | 2.47 |
| 22:55 | S4 (side picture at the first side-step) | 27.0 | ~65 | 2.92 |
| 22:56 | S8 | 3.2 | ~35 | 2.97 |
| 22:57 | `tower` with the keeper change (switch-OFF check) | 20.5 | ~55 | 3.32 |
| 22:58 | S2 x2 (edit -> first input timing) | 43.3 | ~122 | 4.04 |
| 23:00 | `tower` on g16's exact scripts (is the FAIL old?) | 20.5 | ~55 | 4.38 |

**~4.4 game min** of scenario time (budget 10-17, cap 25), ~14 launches, ~13 process min. All at 1x, lane a.

## Changes from the spec, and why

1. **The map is parsed from a patch, not the scene.** Parsing the scene took the map-wide height map (3.3 s,
   14.8 M faces; the size filter only applies at the bake). Now: the static bodies within 20 m in a group, plus a
   height map cut to the patch. 15-22 ms.
2. **Cell height 0.05** (Godot floored the 0.35 m climb to the 0.2 m cell height and warned).
3. **"Ready" = the map answers a probe**, not the map's update counter (the counter moved while queries still
   returned nothing).
4. **The last bit off the map is walked straight** (≤ arrive + 0.5 m), else NO PATH. The S2 shell stand sits inside
   the 0.40 m margin, right against the chimney, so the planned path ended 0.51 m short; a person would just step
   up to it. (A9: the endpoint, not Godot.) S8 still refuses (1.70 m short).
5. **S2 is two legs.** Take 2's log shows P1 reached the shell stand fine (leg A); it stuck on the NEXT walk, to the
   throw stand (leg B). Both run; leg B is the real test. (`job4_report.md` had described step 12 wrongly.)
6. **S4: P2 stands still; P2's grace, hold and white-out are cleared between modes**, so both modes start the same.
7. **The stall rule is the bench's own** (0.3 m in 2 s), not the game's mover watch, so both modes are judged alike.
8. **One profile (0.40 m / 2.6 m) for both bodies**: narrower gaps and low ceilings untested.

No Godot limit hit.

## Game bugs seen (written down, not fixed)

1. **TowerShell4 is laid INSIDE the chimney's solid block** (footprint gap 0.00; its centre at chimney-local
   (0.30, -0.53, -0.48) in a 1.0 x 1.2 x 2.8 block). The walk's `_tw_shell()` picks it as the shell nearest B3's
   hide, so its stand sits against the chimney. Measured from the bench's log (the shell is hidden under the chimney's
top in the top view); the stand's spot: `s2a_nav_top` (its goal cross against the chimney).
2b. (Picture check) `s4_baseline_top`: the green trail runs from the keeper's start (white cross) to the chimney's
corner, then a long leg south out of the frame (the side-step), then back north to P2 (pink cross).
2. **The keeper's side-step runs at full TAKE speed**: ~11 m sideways in 1.6 s when it hits a corner. Picture:
   `s4_baseline_top` (the green trail's sideways leg), `s4_baseline_sidestep_side`.
3. **`tower`'s "stamping the beach: done; the nav points there" check FAILs on g16 too** (`PlayTest.gd` ~6807),
   with or without this trial's change: an old break (last PASS on record 2026-10-01).
4. Notes, not the game: `job4_report.md` said take 2 stuck reaching the shell stand; the log says it stuck on the
   next walk (to the throw stand), "7.5 m short".

## Commits on `nav1`

- `a5ae146` the bench, the keeper's opt-in switch, the frozen cases (S3 frozen before any S3 run).
- `3686762` the last-bit rule, pictures at the moment, S2 as two legs, timing lines.
- this page, the pictures, the ledger entry (the last commit).
