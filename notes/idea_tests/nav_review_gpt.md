# Review of the tower pathfinding trial

**My pick is S1, S2, S3, S4 and S8, narrowed to the ground around the real chimney.** That can answer whether Godot routes a player and a chasing keeper around static clutter. S6 can wait. A safe path through a patrol depends on when the player moves. A failure there would give us little reason to try another engine.

**Budget.** I think the narrowed trial needs about **2.8 builder hours and 10–17 game minutes for one pass**. Treat the originally quoted **90 minutes as a checkpoint**. Show the local mesh, the straight and routed chimney attempts, elapsed retry time and anything still missing. If the keeper has yet to run, its verdict is pending. The spec's full rows total 5.3 h. Its five lean rows plus report total 3.9 h and 17 game minutes, before trimming S2b. None of these are measured build times.

## Scenarios

I think the savings below are reasonable against the full estimate. Paired rows share their allowance.

| Case | Call | What can fail, and what earns the time | Builder hours saved |
|---|---|---|---:|
| S1 open | SIMPLIFY | Use a short, visibly clear leg beside B3. Both modes should arrive within the deadline. Failure isolates controls, mesh placement or timing before testing clutter. The lay-by introduces a parked van and a long approach. | Included with S2b/S8 |
| S2 chimney | KEEP | Run crouched throughout from the actual step-11 end to the actual shell stand. Freeze and log both endpoints, shell identity, nearby box and P2 placement. Pair identical setups. Record first baseline stall/contact, whether recovery eventually arrives, then physical arrival within the walk's 0.4 m tolerance with nav, no stall or hand detour. Record the side chosen. With the keeper asleep, either clear side answers traversal. An exposed route leaves stealth unresolved. | 0 |
| S2b crouch | CUT | Same stance and destination as S2 once stance is held. | 0.05 |
| S3 sample | SIMPLIFY | Keep ten short pairs in the baked patch. Freeze coordinates before running either mode. Include clutter-crossing lines and publish every result, including rejected endpoints and why. Picking only pairs the tested planner says are reachable hides missing connections. Physically check disputed pairs. A timeout, wrong level or one genuine stall is a reported miss even at 9/10. Skip ten baseline runs and the ten-picture sheet. | 0.15 |
| S4 keeper | KEEP | Compare one witnessed blocking angle first. Keep P1 away. Verify TAKE, intended target and chase goal before attributing a stall. Count every sidestep/hop and require the actual catch. Use a second angle if the baseline simply strolls through. If neither reproduces, report that. | 0.10 |
| S5 moving keeper | CUT | Crossing paths tests avoidance. Can fail on overlap, timeout or permanent waiting. These actors can pass through each other under today's masks, so arrival alone tells nothing. A timed near miss is a separate test. | 0.40 |
| S6 cover | CUT | Being spotted can fail a stealth test on a perfectly walkable route. Scoring hand-picked cover chains and predicting a head turn adds game logic. Revisit if exposure is the remaining obstacle to step 12. | 0.60 |
| S7 ladder / S7b ramp | CUT | A ladder needs interaction and a verified top exit. The ramp needs connected ground and deck surfaces. Each can fail independently. Neither is on the failed shell leg. | 0.40 together |
| S8 no route | SIMPLIFY | Use one physically isolated walkable target with a clear gap, on the same synced map. Verify start and target each lie on their intended surface. A partial path, nearest-point snap or movement toward the gap cannot count as arrival. Require zero movement input and refusal within 0.5 game seconds after the map is ready. A point inside the narrow chimney can fall within the proposed arrival tolerance. | 0.15 |
| S3c carried box / S2c moved box | CUT | Snagging the carried box and stale geometry after a move are real possible misses. Report both as untested. Neither optional case was priced. | 0 budgeted |

**Baseline rule.** Spend the paired run where a known failure is the reason to build this, S2 and S4. S1 supplies the positive control and S8 the negative. If the straight route clears the chimney, keep that result. Check the initial pose and obstruction against the original take before claiming an improvement. Never tune the baseline alone until it fails.

## Bench, controls and evidence

| Spec section | Call and reason | Additional builder hours saved, I think |
|---|---|---:|
| 1, 5. Local setup and bake | KEEP the separate branch, local jump and test-only bench. SIMPLIFY to a patch covering the chosen cases. Omit distant van and box stack. Include nearby obstacles as actually placed. Use a single conservative clearance profile for the two bodies if a ground-level route fits both (at least player width and keeper height). Say that narrower passages and low ceilings remain untested. Check a top view against the physical chimney/barrel and query a known connected pair after baking. An iteration number alone cannot show that the latest geometry is present. | 0.35 |
| 2.1. Player | KEEP real P1 look, crouch and movement, a deadline and stall evidence. One path per fixed goal, one retry on a stall. Skip P2 steering, link metadata and periodic replanning. Direct yaw can diagnose steering but earns only a partial result for real controls. A moving waypoint must not restart the stall deadline each tick. | 0.25 |
| 2.2–2.3. Keeper | KEEP the opt-in steering change, normal goal selection, existing recovery and its counters. Preserve the final goal's stopping radius separately from intermediate path points, or the creature can stop short of a corner. Check default steering with the switch off. | Included in S4 |
| 4, 6–9. Report and limits | KEEP one row per case, path over the actual ground, a side view at each meaningful stall, parse/bake time and the local edit-to-first-input wall time across three launches. Keep 1× watched runs, lane-specific outputs, ledger and no merge. Omit the full walk, resume and adoption work. | 0.05 |

**Cost check.** The estimated cuts total 2.50 h, leaving 2.80 h. If baking or chase setup consumes the checkpoint, report the measured cost and the unresolved case. A budget stop merits **INCOMPLETE**. A reproducible failure merits a UE5 comparison only after checking that the collision geometry, connected mesh, endpoint, chase state and input follower explain none of it. Carry the same minimal failing geometry, actor dimensions, endpoints and success measure into UE5. Migration cost has no bearing on that comparison.

## Code checks that change how to read the result

- **Right, with a baseline correction.** No named Godot navigation agent, region, server or AStar use turned up in dev scripts/scenes. Goal registration and straight steering are separate in `PlayTest.gd:4850`, `:12467` and `:16267`. The real walk wraps P1's straight helper in up to three alternating sidesteps in `LiveControl.gd:412–421`. Calling only the raw helper measures first obstruction. Label it accordingly.
- **Right about the chimney, incomplete about the pose.** The solid and barrel are at `CoastWatch.gd:364–369`. Step 11 accepts an area and leaves P2 and a box nearby. Step 12 requests 0.4 m arrival (`tools/live/make_tower.py:132–135`). The goal depends on the nearest surviving shell (`PlayTest.gd:8370–8394`). The nominal hide point is an approximation unless checked against recorded feet and shell positions.
- **Right about body sizes and recovery.** Player radius 0.34 m, heights 1.72/1.05 m (`PlayerRig.gd:23–24,181–186,526`). Keeper radius 0.30 m, height 2.6 m, TAKE speed 7 m/s and catch radius 1.5 m (`Creature.gd:21–25,66,164–167`). Its fourth failed recovery moves it 1.2 m back and 0.2 m up (`:798–824`). TAKE can switch to a last-seen goal and give up (`:458–465,716–728`). Log loss of pursuit separately. The keeper is on layer 32 and omits players from its mask (`:154–155`), and players omit 32 (`PlayerRig.gd:172–173`).
- **Wrong watcher rule.** The header describes an older sum. The current `MoverWatch.gd:117–155` uses displacement from an anchor, arrival margin and special handling for blocked lines and pacing. Read its existing verdict or label a new deadline separately.
- **Right about the terrain and jump.** One scaled height map uses a 5 m grid (`Landscape.gd:14,605–616`). The jump parks near a lay-by picked about 90 m from the tower (`LevelBuilder.gd:139–160`, `DevMenu.gd:974–1001`). A 1 m sampled ground patch is a reconstruction. Check actual floor contact and obstacle alignment before blaming the engine.
- **Wrong timing comparison.** Take 2 entered step 12 at **6:56** on the recording clock. **7:52** covers the entire failed take (`notes/watchtower/job4_report.md:58–73`). Report bench seconds from saved edit to first movement. Use matched wall-clock endpoints for a speedup claim. Count hand waypoints only for legs actually run. Several of the six helpers select interaction poses or dispatch controls, so six eliminated detours is unproven.

DONE + D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\idea_tests\nav_review_gpt.md
