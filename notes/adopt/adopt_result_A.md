# Adoption part A: RESULT (builder 3, split here by the user's order)

Builder: builder 3, Claude Opus 5.5 (high), PERSONAL account. Start 21:10, end ~22:06 (PC clock, 2026-12-03). Branch
adopt; part A's work is commit `fa529ca`, and this page + the last plant's proof are the next commit. No push or merge.
Stopped by the user's order (the referee, 21:58): finish the off-map steering's plant, stop, hand over.

**Status per row (detail below):** DONE A0, A1, A2, A3, A4 (r3: the chase clip recorded), A5, A6, A8, A-close (r2)
· NOT STARTED A7. The `p_elem->_root` engine errors: PARKED for polish (r3, the referee's order).

**Game minutes counted:** **44.7 proc min** (every game added up: 41.6 in `appdata/cpu/session_a.tsv` to 21:55 + 3.1
in `session_a2.tsv` 21:58-22:02), **28.1 wall min with a game running** (25.0 + 3.1). CPU mean 33 % / max 96 % (first
part), 43 % / 93 % (last). ~10 of the proc minutes were two idle games of mine (below). Builder time ~56 min of 5 h.
No adopt game is running now (checked 22:03: 0 Godot processes; 11780 / 16216 were stopped by exact pid at ~21:50).

## Checkpoints (from the logs; I wrote them here at the end, not on the page as I went)
- **After A0** (21:14): the old t_tower FAIL was a stale TEST assertion (the L9 pin rule needs both players up + a
  sighting since job 3; the check stamped with P1 alone). Fixed in the test; plant `pin_old_rule` FAILS it.
- **After A1 + A2** (A2 21:33, A1 21:41): trunks in the bake PROVED; shells pushed clear of every piece PROVED after
  two rounds (a lying log measured crosswise; the check sat after the planted runs' early stop).
- **After A4** (chase 21:32, off-patch 21:49, round 21:54, off-map drag plant 22:02): map bound, moving chase,
  off-patch pursuit PROVED; the round needed three keeper fixes, then PASS 0.2 / 0.4 %.

## Per row: DONE / PARTLY / NOT STARTED
| Row | Status | Check(s) | Plant FAIL (run) | Clean PASS (run) |
|---|---|---|---|---|
| A0 old t_tower FAIL | **DONE** (by hand, not a prove_cw row) | t_tower "stamping the beach with only P1 on the deck: refused 'one up'" | pin_old_rule: `appdata/adopt_a/a0_plant_seg.log` (FAIL "good at (1930, 570)") | `appdata/adopt_a/a0_clean_seg.log`, 0 failures |
| A1 shell out of the chimney | **DONE** | cw_shells_clear (every shell >= 0.5 m from every piece's real footprint, flat; TowerShell4 reached by the routed helper and picked up with E) | shell_in_chimney `cw_place__shell_in_chimney__1796314275.log` | `cw_place__clean__1796314231.log` (nearest 0.61 m, picked up) |
| A2 trunks in the bake | **DONE** | cw_nav_trees_in (2 trunks, both profiles clear, 8-way walkable controls); cw_nav_calib 11 / 11 (no plant: a calibration) | nav_no_trees `nav_bake__nav_no_trees__1796313792.log` | `nav_bake__clean__1796313762.log`; calib r1 |
| A3 clearance = FAIL on contact | **DONE** (cw_nav_clear proved; cw_nav_clear_p2 / cw_nav_carry pass clean but have no plant of their own) | cw_nav_clear, cw_nav_clear_p2 (P2 pad), cw_nav_carry (P2 holding TowerBox2) | nav_tight: ARRIVED WITH CONTACT, Chimney x8 `nav_clear__nav_tight__1796313861.log` | `nav_clear__clean__1796313820.log` |
| A4 map bound (F2) | DONE | cw_keeper_map | keeper_wrong_map `cw_nav__keeper_wrong_map__1796313673.log`; keeper_no_nav `..._1796313700.log` | `cw_nav__clean__1796313633.log` |
| A4 moving chase (R14) | **DONE (r3: clip `adopt/appdata/videos/keeper_chase_round_chimney_r3.mp4`, watched)** | cw_keeper_chase_moving: P2 walks off with the real stick (7.3 m), caught 2.48 s, 0 side-steps, min gap 0.51 m, LOS at the catch | keeper_no_nav (min gap 0.05 m) | r16 (final code, 21:54, lane a seg log): PASS |
| A4 target off the map (U4) | DONE | cw_keeper_off_patch: caught 11.6 m outside, goal flagged off-map, 0 s stand-still, still bound | keeper_no_offpatch (stops at the edge 7.8 s) `cw_nav__keeper_no_offpatch__1796314710.log` | `cw_nav__clean__adoptA_r12.log`; r16 |
| A4 lifetime (R17) | DONE | cw_nav_lifetime (reset, respawn, departure, scene exit all free) | nav_leak `cw_nav__nav_leak__1796313776.log` | r12, r16 |
| A4 patrol round (R15) | **DONE (r1b)**: a keeper-only plant past the tolerance PROVED (keeper_nav_slow, K4 5.3 % / K1 4.8 % late, FAIL; fresh clean PASS on the r1c code); fix 1 has its own check cw_keeper_last_bit PROVED by keeper_no_lastbit (r1b section). The two r1 rows stay, marked "not reached on the final code" | cw_keeper_round_time: K4 / K1 with map vs without, same start, <= 3 %: **10.47 / 10.45 s (0.2 %), 45.25 / 45.07 s (0.4 %)** | **keeper_offmap_drag PROVED 22:02**: stopped against the tower leg at 7.5 s, 1 side-step, K4 59.2 % / K1 13.5 % late `cw_navround__keeper_offmap_drag__1796315428.log`. **r1: nav_round_wide NOT PROVED (PASS 0.0 / 0.7 %), keeper_no_lastbit NOT PROVED (PASS 0.2 / 0.4 %, identical to clean)**: the final steering never reaches either plant's state on this round (r1 section) | `cw_navround__clean__1796315331.log` (final code) |
| A4 cw_nav plants on the final code | **DONE (r1, 22:11-22:14)** | the cw_nav rows above | all 6 PROVED again on the final code: keeper_wrong_map, keeper_no_nav, sidestep_full, nav_leak, nav_query_early, keeper_no_offpatch (r1 section) | fresh clean `cw_nav__clean__1796316026.log`: every cw_nav check PASS. **New: cw_sidestep_short failed as a side effect in 3 of those planted runs** (open bug below) |
| A5 last bit | **DONE** | cw_nav_no_path (S8 boat top refused, 0 game ms, no input) + cw_nav_lastbit (goal 0.43 m off the chimney, path ends 0.18 m short, walked straight, ARRIVED) | nav_lastbit_any (Log x13 + Boat x152, STUCK) / nav_lastbit_off (SHORT) | `nav_lastbit__clean__1796313900.log` |
| A6 engine errors | **DONE** | cw_nav_no_engine_errors (every navigation ERROR line + next line, to exit) | nav_query_early `cw_nav__nav_query_early__1796313816.log`; nav_leak | every clean nav run: 0 |
| A7 stealth line | **NOT STARTED** (UNRESOLVED) | reporting field | - | - |
| A8 side-step | **DONE** | cw_sidestep_short: 1.52 m in 1150 ms at 1.32 m/s, caught P2 1.70 s later | sidestep_full: 11.32 m at 7.07 m/s `cw_nav__sidestep_full__1796313735.log` | r12, r16 |
| A-close tower area pass | **DONE (r2, 2026-12-04)**: all 13 tower scenes clean on the final code (r1c + r1b), 0 FAIL; nav_cases S2 shell stand re-frozen (test data) and S2 run PASS; the nav scenes' clean receipts reused (R20) | t_cw_* + t_tower at their own speeds (2x), every prove_cw row id PASS | (plants proved before; R20: none re-run) | `appdata/method/prove_cw/<scene>__clean__r2.log` (r2 section) |

Run logs without a folder are under `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\appdata\method\prove_cw\`;
the prove summary lines are in `adopt\appdata\method\prove_cw.txt`.

## Movement rows (every routed leg in a check)
| Leg | verdict | contacts | loose | last_bit m | picture |
|---|---|---|---|---|---|
| calib S1 + S3 x10 (r1) | 11 x ARRIVED | 0 | 0 | 0.00 | - |
| S2 leg A (P1, crouched) | ARRIVED 0.68 s | 0 | 0 | 0.00 | clear_p1_top |
| S2 leg B from A's real end | ARRIVED 4.88 s | 0 (planted 0.30: Chimney x8) | 0 | 0.00 | clear_p1_top |
| S2 P2 pad round the chimney | ARRIVED 2.55 s | 0 | 0 | 0.00 | clear_p2_top |
| S2 P2 carrying TowerBox2 | ARRIVED 2.55 s, box held | 0 | 0 | 0.00 | clear_p2_top |
| S8 boat top | NO PATH (2.15 m short), 0.16-0.29 ms wall, 0 game ms | - | - | - | - |
| near edge (0.43 m off the chimney) | ARRIVED 0.97 s | 0 | 0 | 0.18 | lastbit_near_top |
| P1 to the shell stand | ARRIVED 0.90-1.00 s | 0 | 0 | 0.00 | test_cw_shell_closeup |
| P2 away from the keeper (chase) | ARRIVED 1.47-1.68 s (taken soon after) | 0 | 0 | 0.00 | cw_chase_* |
Same route as before: not comparable (the bench used the idea test's bake; the routes now come from the game's bake).

## Stealth (A7)
Every walk leg: **UNRESOLVED** (no walk was run; the bench legs run with the keeper dormant or in a declared chase).

## Speed (only matched end points)
| What | start | end | with map | without | note |
|---|---|---|---|---|---|
| keeper's round, K3 spawn heading K4 | K3, same phase | K4 / K1 arrival | 10.47 / 45.25 s | 10.45 / 45.07 s | 2x test speed, ~43 % CPU; repeat identical |
| everything else | | | | | not comparable |

## Pictures (looked at)
| File | what I saw | judged |
|---|---|---|
| `FindingNaresh/_shots/test_cw_shell_closeup.png` | the shell flat, clear of the chimney and the barrel, aim dot just above it | OK |
| `appdata/playtest_b/FindingNaresh/nav/shots/cw_chase_top.png` | the keeper's trail round the chimney's map hole | OK |
| `FindingNaresh/_shots/test_cw_chase_chase_2.png` | keeper beside the chimney, P2 walking away | OK |
| `FindingNaresh/_shots/test_cw_navround_nav_end.png` | (r8) keeper on open ground near K4, nothing in its way: a map-margin stall | led to fix 1 |
| `FindingNaresh/_shots/test_cw_navround_nav_stop.png` | (r13) the tower's slanted leg; keeper out of frame | led to fix 2 (with the touched-body log) |
| `appdata/playtest/FindingNaresh/nav/shots/clear_p1_top.png` | leg B round the chimney's hole, inside the map | OK |
| `appdata/playtest/FindingNaresh/nav/shots/bake_trunk_top.png` | from the PLANTED no-trees run (shots get overwritten): map over the trunk | the plant's bug, as intended |
| `FindingNaresh/_shots/test_cw_off_patch_end.png` | open ground, neither actor in frame | **useless**; the log is the evidence |

## Changes from the spec, and why
- The keeper's steering got three rules the spec did not name, each found by cw_keeper_round_time: (1) the route used
  up -> the last bit straight (K4 sits 0.6 m inside the patch's edge margin; the agent held 0.54 m short forever);
  (2) the keeper itself > 1 m off its map -> its ordinary steering (K3 / K4 lie past the 52 m patch's edge; the agent
  dragged it into the tower's slanted leg: a 1.5 s stop + side-step; plant keeper_offmap_drag); (3) back on the map ->
  a new route (the old one began behind it: 5 m walked back). All three are U4 applied to the keeper's own position.
- cw_items_clear -> cw_shells_clear (the review's A1 SIMPLIFY). Shell footprints via `CoastWatch.piece_foot` (lying
  logs' length runs along their own y).
- New checks the review's A4 row asked for: cw_keeper_off_patch, the scene-exit release in cw_nav_lifetime.
- The routed pad helper calls `p2_pad()` itself (the stick moves only a PAD player).

## Open bugs and leads
- **Why the 21:44 games outlived their runs (pids 11780 cw_navround, 16216 cw_nav):** mine, not the B3 stop bug.
  I ran them with NO_CHECK=1 straight after an edit that had untyped loop values (`for ang in ...`) in PlayTest.gd;
  the script failed to parse, Boot never loaded the scenario, so nothing ever told the game to quit and the rig had no
  deadline for "the scenario never started". ~10 proc min lost. **Lead / tool fix for main:** the play-test rig should
  quit (and say why) when the scenario hasn't logged its first line within N s of boot; until then, never NO_CHECK the
  first run after an edit.
- **PARKED for polish (r3, the referee's order 2026-12-04: an error that stops no feature and fails no check waits
  for polish):** `p_elem->_root` (self_list.h) engine errors, 8 lines at a scenario's END. r3 reproduced it in 4 of 5 runs
  with the keeper_no_offpatch plant (the 5th's probe cleared it first); it prints at the first UNPAUSE of the end-of-scene pad unplug (not the nav free order),
  a second pause / unpause is clean. Details in the r3 section.
- `nav_cases.json`'s frozen S2 shell stand may no longer hold (TowerShell4 moved with A1); not run.
- **FIXED in r1c (GAME change, see "r1c" below): the cause was the keeper caught on the height-map ground, not
  state carried from the chase; the 2.37 s lead was a coincidence (clean runs after the fix caught at 2.33-2.38 s and
  passed).** Original entry:
  **(r1, NEW) cw_sidestep_short stalls in 3 of 5 runs on the final code** (the keeper pinned on the chimney's corner
  for the whole 8 s: 3 side-steps, 0.00 m moved, P2 not caught, LOS false). Unplanted for this check in all 3 runs
  (nav_leak, nav_query_early, keeper_no_offpatch, 22:13-22:14); it passed in the fresh clean (22:10), r16 and all 9
  earlier runs that reached it (before the last keeper fixes). Evidence: the trails are identical to 0.01 m up to the
  chimney contact at (1370.71, -104.65); the passing runs then slide 1.2 m along the face and side-step 1.52 m, the
  failing ones stop dead. Picture `adopt/FindingNaresh/_shots/test_cw_sidestep_end.png` + top view
  `adopt/appdata/playtest/FindingNaresh/nav/shots/cw_sidestep_top.png` (both from the failing keeper_no_offpatch run,
  looked at: the keeper at the chimney's corner by the barrel, P2 on the far side). **Lead:** state carried from the
  chase scene: every failing run's chase caught P2 at 2.37 s, every passing one at 2.40-2.62 s (the same creature,
  P2 a pad player, the stick input landing on drawn frames); the scene does not reset the keeper's unstick state
  (`_detour_side`, `_stuck_*`, `_detours`) or wait for P2's take to settle the same way each time. Not fixed (my job
  was re-proving; it is either a test-carried-state bug or a game corner-pin bug: needs a bench, the referee decides).
  It also means cw_sidestep_short's clean PASS is not repeatable on the final code.

## Mistake-log and ledger entries
`notes/ROUGH_NOTES.md` (2026-12-03 builder 3): A0 was the test; P2's pad walk without a PAD device; the side-step
window from a constant; the last-bit search on a freed map; CLEAN= needs the `__clean__` name; the `p_elem` errors;
a lying log measured crosswise; a check that copies a walk's action must copy its timing; NO_CHECK=1 after an edit;
the keeper's round 59 % late. Ledger: `notes/CHANGE_LEDGER.md` "2026-12-03 Adoption part A (GAME + test code)".
Tool fixes for main: none committed separately (prove_cw.py only gained rows); the boot deadline above is proposed.

## HAND-OVER (for the next builder)
All paths under `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\`. Run every command from there. Start the CPU
sampler first (`tools/method/cpu_sampler.ps1 -Out appdata/cpu/<name>.tsv -Stop appdata/cpu/<stop> -HbB <any>`).

**Do not redo:** the A0 test fix; the shell push-out and `piece_foot`; the trunk bake; the three keeper steering fixes
in `Creature.gd _nav_dir`; the plants already PROVED above; the clean round on the final code
(`cw_navround__clean__1796315331.log`, reuse it with `CLEAN=`).

1. **A4 round plants (PARTLY):** `python tools/method/prove_cw.py nav_round_wide keeper_no_lastbit` with
   `CLEAN=appdata/method/prove_cw/cw_navround__clean__1796315331.log` (the file name must start
   `cw_navround__clean__`). ~2.4 game min / ~1.2 wall min each. Files: `scripts/creatures/Creature.gd` (`_nav_dir`,
   the plants keeper_no_lastbit / keeper_offmap_drag), `scripts/world/NavPatch.gd` (nav_round_wide),
   `scripts/dev/PlayTest.gd` (`t_cw_navround`), `scripts/core/Plant.gd`. Expect keeper_no_lastbit to FAIL with no
   K4 arrival ("inf %"), as r8 did before the fix.
2. **A4 cw_nav plants on the final code (PARTLY):** `python tools/method/prove_cw.py cw_nav` (every cw_nav row:
   keeper_wrong_map, keeper_no_nav, sidestep_full, nav_leak, nav_query_early, keeper_no_offpatch). ~0.6 game min each.
   Files: `PlayTest.gd` (`t_cw_nav`, `_cw_chase`, `_cw_off_patch`), `Creature.gd`.
3. **A4 chase clip (R14, DONE in r3):** record cw_nav's chase. The log line `cw chase: starts / ends at drawn frame
   %d` gives the cut. I did not find or use a recorder for a scenario (only `tools/record_walk.sh <walk>` for walks):
   check `tools/` before writing one.
4. **A-close (DONE in r2, section r2 below):** the clean runs of every cw_* scene on the final keeper code, cw_round first (sight,
   ramp funnel, speed, corners are the most at risk from the steering change), then cw_jump, cw_place, cw_mist and
   the box / L8 / L9 scenes: `python tools/method/prove_cw.py <scene>` runs clean + plants; for the clean run only,
   use the scene's own play-test run. Also check `nav_cases.json` S2 (shell stand).
5. **A7 stealth (NOT STARTED):** needs a walk (part C); report each leg seen / unseen / unresolved.
- **Rules learned here:** first run after any edit WITHOUT NO_CHECK (a parse error otherwise leaves a game idle);
  planted runs overwrite the top-view shots, so look at a clean run's pictures right after it; P2's routed walks need
  `p2_pad()`.

## r1 (plants re-proved on the final code)

Builder: r1 child, Claude Opus 5.5 (high), PERSONAL account. 22:05-22:25 (PC clock, 2026-12-03), ~20 min builder
time. No code changed (game or test); no NO_CHECK. CPU sampler `adopt/appdata/cpu/session_r1.tsv` (stopped 22:18,
0 Godot processes left). **Game minutes: 7.2 proc min (= 7.2 wall min with a game running), CPU mean 33 % / max 79 %.**
Commands: `CLEAN=appdata/method/prove_cw/cw_navround__clean__1796315331.log python tools/method/prove_cw.py
keeper_no_lastbit nav_round_wide`, then `python tools/method/prove_cw.py keeper_wrong_map keeper_no_nav sidestep_full
nav_leak nav_query_early keeper_no_offpatch` (a fresh clean cw_nav first). Every run watched every ~9 s.

### Item 1: the round plants (cw_navround, clean reused: `cw_navround__clean__1796315331.log`)
| Plant | Check | Result | Planted run | game min | CPU |
|---|---|---|---|---|---|
| nav_round_wide | cw_keeper_round_time | **NOT PROVED**: PASS, K4 10.45 / 10.45 s (0.0 %), K1 45.40 / 45.07 s (0.7 %) | `cw_navround__nav_round_wide__1796315759.log` | ~1.6 | 31 % mean / 79 % max (both round runs) |
| keeper_no_lastbit | cw_keeper_round_time | **NOT PROVED**: PASS, K4 10.47 s (0.2 %), K1 45.25 s (0.4 %): to the hundredth the same as the clean run | `cw_navround__keeper_no_lastbit__1796315853.log` | ~1.6 | (as above) |

**Why neither can fail (from the logs; no picture: the test shoots only when a lap misses a corner or stops):**
- The first-leg trace (every 0.5 s) of the planted nav laps falls 0.75 m per 0.5 s at 1.50 m/s from d15.97 to d0.94,
  within 0.03 m of the lap WITHOUT the map at every sample, never "finished" (F) and never "off-map goal" (O). The
  keeper walks K3 -> K4 by its ordinary steering: since fix 2 (the keeper > 1 m off its map -> ordinary steering), the
  leg runs outside the 52 m patch until it is almost at K4, so the agent's route never gets used up there.
- **keeper_no_lastbit** removes only fix 1 (route used up -> last bit straight). In r8 (before fix 2) the keeper came
  to K4 on its route, was "finished" 0.54 m short with the agent pulling it back to the map's edge point (r8 log: agent
  finished true, map gap 0.60 m). With fix 2 that state is no longer reached on this round: fix 2 masks fix 1 here. The
  plant's state ("route used up, goal not reached, keeper on its map") is not counted by any check (a plant no
  scenario reaches proves nothing). Fix 1 can still matter elsewhere (a chase target standing in a map hole's margin,
  e.g. right beside the chimney, with the keeper on its map): **untested**. A check for it needs a new scene (a chase
  to a target inside a margin), not a fix round here.
- **nav_round_wide** (profile radius 2.0): a wider margin moves the map's edge, but the keeper ignores the margin by
  design (fix 2 off the map, fix 1 at the end): the round can't change. The review (A4 patrol) predicted it: "widening
  radius on open ground may change nothing". It is a plant the final code is meant to be immune to.
- So cw_keeper_round_time **is proved able to fail** (keeper_offmap_drag, 22:02, 59 % late), but only by that one
  plant. No fix rounds spent: neither is a broken check, both are plants that miss the final code. **For the referee
  (no change made):** A) retire both rows from prove_cw (needs the user's OK: removing a planted control), or B)
  replace them with a keeper-only disturbance the review asked for (e.g. the keeper's corner wait or speed off by
  5 %), and give fix 1 its own chase-into-a-margin check. My pick: B.

### Item 2: the cw_nav plants on the final code (fresh clean `cw_nav__clean__1796316026.log`, 22:10, every check PASS)
| Plant | Check(s) | Result | Planted run | game min | CPU |
|---|---|---|---|---|---|
| (clean) | all 6 cw_nav checks | PASS (chase caught 2.40 s, min gap 0.51 m; side-step 1.52 m) | `cw_nav__clean__1796316026.log` | 0.7 | 35 % mean / 74 % max (all cw_nav runs) |
| keeper_wrong_map | cw_keeper_map | **PROVED** (FAIL; nothing else failed) | `cw_nav__keeper_wrong_map__1796316069.log` | 0.4 | |
| keeper_no_nav | cw_keeper_map, cw_keeper_chase_moving | **PROVED** (min gap 0.03 m < 0.2) | `cw_nav__keeper_no_nav__1796316094.log` | 0.5 | |
| sidestep_full | cw_sidestep_short | **PROVED** (11.32 m at 7.07 m/s, its own reason) | `cw_nav__sidestep_full__1796316126.log` | 0.6 | |
| nav_leak | cw_nav_lifetime, cw_nav_no_engine_errors | **PROVED** (4 NavRegion3D + 4 NavMap3D RIDs leaked at exit); other FAIL: cw_sidestep_short | `cw_nav__nav_leak__1796316164.log` | 0.7 | |
| nav_query_early | cw_nav_no_engine_errors | **PROVED** ("map query ... before first map synchronization"); other FAIL: cw_sidestep_short | `cw_nav__nav_query_early__1796316207.log` | 0.7 | |
| keeper_no_offpatch | cw_keeper_off_patch | **PROVED** (caught 0.0 m outside: stops at the edge); other FAIL: cw_sidestep_short | `cw_nav__keeper_no_offpatch__1796316248.log` | 0.7 | |

Game min per run = wall time with that game alive (the prove line's seconds incl. boot). Summary lines in
`adopt/appdata/method/prove_cw.txt` (22:07-22:14).

**New, not caused by any plant: cw_sidestep_short failed in 3 of those runs** (pinned on the chimney's corner, 3
side-steps of 0.00 m). Full evidence and lead under "Open bugs and leads". Not fixed, not chased further (a bench job;
it would cost more game minutes than this job had left, and a fix to game code would void the clean runs).

### Not tested / not done in r1
- No picture of the two round plants (the scenario doesn't shoot on a passing lap); the logs are the evidence.
- The cw_sidestep_short stall: no rerun, no bench, cause not found.
- Fix 1 (the keeper's last bit) has no check that reaches it on the final code.
- Items 3-5 of the hand-over (chase clip, A-close, A7 stealth): not in this job.

## r1c (side-step corner pin)

Builder: r1c child, Claude Opus 5.5 (high), PERSONAL account. ~22:17-22:40 (PC clock, 2026-12-03), **~23 min builder
time**. Task `main/notes/adopt/build_A_r1c.md`. CPU sampler `adopt/appdata/cpu/session_r1c.tsv` (22:22:49-22:34:42,
stopped; 0 Godot processes left, checked). **Game minutes: 7.4 proc min (= 7.4 wall min with a game running, never
two at once), CPU mean 48 % / max 91 %.** Every run watched every 7-8 s (step, contact, errors); the first run after
each edit kept the compile check (NO_CHECK only on clean runs 2-5, after run 1 compiled the same code).

**Verdict: a GAME bug, not a test bug.** The keeper's capsule gets caught on the height-map GROUND beside the
chimney; no side-step can move it. Carried state from the chase was a coincidence.

### The bench and what split pass from pin
`t_cw_sidestep_bench` (new, test code): cw_nav's setup, then the chase + side-step pair N times in one game, every
tick at the chimney contact logged (pose to 0.01 mm, commanded and real velocity, every slide contact: collider path,
normal, point, depth; `_detour_side`, `_detour_t`, `_detours`, `_stuck_t`, the goal, seen P2) and an 8-direction
test-move probe (10 cm moves, as it stands and lifted 5 mm / 2 cm) at the stuck moment.

| Run | rounds | result | log |
|---|---|---|---|
| bench 1 | 5 | 5 / 5 pinned during the side-step window (rounds 3-4 counted "recovered" only by the 0.5 m re-aim rule) | `adopt/appdata/method/r1c_bench1.log` |
| bench 2 | 2 | round 0 PASS (1 side-step, 1.52 m), round 1 PINNED (3 side-steps, 0.00 m) | `.../r1c_bench2.log` |
| bench 3 (probe) | 3 | 3 / 3 pinned | `.../r1c_bench3.log` |

What the numbers say (bench 2, a pass and a pin in one game):
- **Both rounds stop at the same spot**, (1370.786, 27.7489, -104.8101/-104.8102), 2 cm short of the chimney's
  footprint, at tick 51-52, commanded (-6.9, 0, -1.0) m/s, real velocity 0. **Not one contact with the chimney**:
  6 contacts per tick, all `/root/Main/World/Terrain#0`, normal (0.010, 1.000, 0.024) (flat floor), depth 0.0001 m,
  right under the keeper's feet. In the PASS round too: its side-step only came after the same 1.5 s stall.
- **Side parity is not the condition:** pass round: first side-step to side -1, direction (-0.5, 0, 1.2): moved. Pin
  round: first side-step side +1 (-0.2, 0, -1.3): 0 m; its SECOND side-step, side -1, the very direction (-0.5, 0, 1.2)
  that freed the pass round, from the same spot to 0.1 mm: also 0 m. Bench 1's round 0 pinned with the pass round's
  starting side (+1).
- **Catch time is not the condition:** pins after catches of 2.37, 2.47, 2.55, 2.83, 2.87, 3.05, 3.07 s; after the fix,
  clean passes after catches of 2.33, 2.35, 2.38 s (r1's "fail" band).
- **The probe (bench 3, 6 probes at the stuck pose):** as it stands, the ground blocks 6, 8, 8, 8, 7, 7 of 8 directions
  at zero travel (safe fraction 0.00, normal (0.01, 1.00, 0.02)); the free ones differ between rounds whose poses differ
  by 0.01 mm. **Lifted 5 mm or 2 cm: all 8 directions free, in every probe.** The pose's x / z modulo 5 m are 0.786 /
  0.190 (if the height map's lines fall on multiples of 5 m, which I did not check, that is 0.19 m from a cell edge,
  inside the capsule's 0.3 m radius: a seam snag; not proven).
- **Cause:** Godot physics (GodotPhysics3D, the terrain is one HeightMapShape3D scaled x5) catches the keeper's capsule
  on the ground at that pose; which ways it can still move depends on sub-millimetre pose, so it looked random. A
  real-play bug: any creature stood still on such a spot (every Creature side-steps through `_unstick`) stays stuck
  until the 4th try's hop (~12 s).

### The fix (GAME change, said loudly) and its plant
- `Creature.gd _unstick`: **a side-step starts 3 cm up** (`SNAG_LIFT = 0.03`, only when on the floor; the floor snap
  sets it down within the tick). One line + a constant. Measured basis: 5 mm frees every direction; 3 cm is margin.
- Plant **`sidestep_no_lift`** (Plant.gd, read in `_unstick`): no lift. Row added to `prove_cw.py` -> cw_sidestep_short.
- Test code: the bench scenario and the trace / probe (off unless the bench sets `_cw_trace`).

### Proof on the final code
| Run | cw_sidestep_short | other cw_nav checks | log |
|---|---|---|---|
| clean 1 (prove_cw) | PASS, 1 side-step, 1.52 m at 1.32 m/s, caught P2 1.70 s after | all PASS (incl. engine errors) | `adopt/appdata/method/prove_cw/cw_nav__clean__1796317192.log` |
| clean 2 | PASS (same numbers; chase caught 2.33 s) | 5 PASS, 0 FAIL, 0 ERROR lines | `.../cw_nav__clean__r1c_2.log` |
| clean 3 | PASS (chase 2.35 s) | 5 PASS, 0 FAIL, 0 ERROR | `.../cw_nav__clean__r1c_3.log` |
| clean 4 | PASS (chase 2.38 s) | 5 PASS, 0 FAIL, 0 ERROR | `.../cw_nav__clean__r1c_4.log` |
| clean 5 | PASS (chase 2.33 s) | 5 PASS, 0 FAIL, 0 ERROR | `.../cw_nav__clean__r1c_5.log` |
| **plant sidestep_no_lift** | **FAIL** (3 side-steps, 0.00 m: the original pin) | no other FAIL | `.../cw_nav__sidestep_no_lift__1796317274.log` (PROVED) |
| **plant sidestep_full** | **FAIL** (flung, its own reason) | no other FAIL | `.../cw_nav__sidestep_full__1796317236.log` (PROVED) |

**5 / 5 clean in a row; both plants PROVED** (`adopt/appdata/method/prove_cw.txt`, 22:31). Game min per run: clean 1
+ 2 plants 2.0 (44 + 38 + 42 s wall); clean 2-5 ~0.6 each; benches 1.3 / 1.1 / 1.2 (incl. the compile checks).

### Pictures (looked at)
| File | what I saw | judged |
|---|---|---|
| `adopt/FindingNaresh/_shots/test_cw_sidestep_end.png` (r1's pin, looked at first) | keeper at the chimney's barrel corner, P2 beyond | the bug |
| `adopt/appdata/playtest/FindingNaresh/nav/shots/cw_sidestep_top.png` (r1's pin) | trail ends at the chimney's corner | the bug |
| same top view, overwritten by clean 5 | trail reaches the corner, steps round the barrel end, on to P2 | OK |
| `adopt/FindingNaresh/_shots/test_cw_sidestep_end.png`, clean 5 | keeper beside P2 past the chimney, feet on the ground, nothing floating | OK |

### Not tested / open
- **The 1.5 s stall before the side-step is still there** (pass rounds too): the ground snag holds the keeper until
  `_unstick` fires. A lift the moment "commanded > 0, real 0, only floor contacts" would remove it, but then the keeper
  would slide on round the chimney with no side-step, and cw_sidestep_short (which needs a side-step) would have to
  change what it measures. Not done: the referee's call. It also means take 2's original corner side-step may have been
  this same ground snag, not the chimney.
- Other creatures' scenes with side-steps (the ghat's creature, cw_round, the gyms) not run on the lift: the area pass.
- No engine-level fix (Jolt physics, a trimesh terrain, a smaller cell) tried: out of scope for a small job.
- The bench's "recovered" rule (closer to P2 by 0.5 m after the side-step) can call a pinned round "OK" (bench 1
  rounds 3-4); the real check also needs excursion and a side-step, so it is not fooled; the bench line is.

## r1b (round plant + last-bit check)

Builder: r1b child, Claude Opus 5.5 (high), PERSONAL account. Task `main/notes/adopt/build_A_r1b.md` (the referee's
pick B on r1's finding). **22:37-22:52 (PC clock, 2026-12-03), ~15 min builder time.** CPU sampler
`adopt/appdata/cpu/session_r1b.tsv` (22:40:45-22:47:31, stopped; 0 Godot processes left, checked). **Game minutes:
5.3 (6 games, one at a time, 316 s wall with a game alive incl. boot), CPU mean 39 % / max 68 % while a game ran.**
Every run watched every 7-8 s (step, arrivals, errors); every run kept the compile check (no NO_CHECK).

### Item 1: a keeper-only round plant past the tolerance (cw_keeper_round_time)
**Repeatability first** (the five round logs on disk, the check's own numbers, same start phase):

| Run | K4 nav / off / off again | K1 nav / off / off again | nav vs off | off vs off again |
|---|---|---|---|---|
| r1 clean (pre-r1c code) `cw_navround__clean__1796315331.log` | 10.47 / 10.45 / 10.45 s | 45.25 / 45.07 / 45.07 s | 0.2 / 0.4 % | 0.00 % |
| **r1b fresh clean (r1c code)** `cw_navround__clean__1796318051.log` | 10.47 / 10.45 / 10.45 s | 45.25 / 45.07 / 45.07 s | 0.2 / 0.4 % | 0.00 % |
| r1 nav_round_wide (immune) | 10.45 / 10.45 / 10.45 s | 45.40 / 45.07 / 45.07 s | 0.0 / 0.7 % | 0.00 % |
| r1 keeper_no_lastbit (not reached) | 10.47 / 10.45 / 10.45 s | 45.25 / 45.07 / 45.07 s | 0.2 / 0.4 % | 0.00 % |

- The lap without the map is bit-for-bit repeatable (10.45 / 45.07 s in 8 laps over 4 games, 0.00 %); the lap with
  the map lands 0.0-0.7 % off it (worst K1 0.7 %). **The 3 % tolerance sits 2.3 points above the worst clean lap;** a
  plant must move the nav lap more than 3 % to count (the review: "must exceed the threshold").
- Why a plant on BOTH laps can't work: the check compares the nav lap with the off lap, so a slower keeper in both
  cancels out. The plant must act only while the map is bound.
- **Plant `keeper_nav_slow`** (`Creature.gd _move`, one plant-guarded line): `spd *= 0.95` while `nav_agent != null`.
  Only the keeper ever has an agent (CoastWatch binds it), so no other creature changes; the shared speed table is not
  touched. It models the bug class the check exists for: the map-bound steering costing the round time.

| Run | cw_keeper_round_time | log |
|---|---|---|
| clean (fresh, r1c code) | **PASS** (K4 0.2 %, K1 0.4 %) | `cw_navround__clean__1796318051.log` (94 s wall) |
| **keeper_nav_slow** | **FAIL: K4 nav 11.00 / off 10.45 s (5.3 %), K1 47.23 / 45.07 s (4.8 %)**: **PROVED**, no other FAIL | `cw_navround__keeper_nav_slow__1796318145.log` (95 s wall) |

Margin: the plant shows 5.3 % against a 3 % bound and a 0.7 % clean worst. A 4 % slow-down would sit near the edge
(about 3.5-4 % on the clock, as the corner wait at K4 dilutes K1); not tried.

### Item 2: a check that reaches fix 1 (route used up -> the last bit straight): new scene `cw_lastbit`
**Where:** NOT beside the chimney (the task's example), by the numbers: a hole's margin is the keeper's profile
radius 0.40 m, its body 0.30 m, and a walk stops 0.30 m from its goal. A goal the body can reach beside a wall is at
most 0.40 - 0.30 = 0.10 m inside the margin, under the 0.30 m stop: the keeper "arrives" there with or without the last
bit (not measured in a game; arithmetic from `NavPatch.KEEPER_R`, `Creature.BODY_R`, `_move`'s stop). A chase can't show
it either (`CATCH` 1.5 m takes P2 from the map's edge). The real case is r8's: a walk goal past the **patch's edge**
(K4 sat 0.6 m beyond it), under `NAV_OFF` 1.0 m so it is not flagged off the map. So the scene does that.

`t_cw_lastbit` (PlayTest.gd), declared setup (never claimed as proven): the Puzzles jump, a fresh spawn, wait for the
agent bound; a line out of the patch towards the lay-by picked by rays (clear at 0.4 / 1.2 m, +-0.45 m side); the map's
edge on it found with the map's own nearest point; the goal 0.85 m past that edge (accepted when its map gap is
0.55-0.95 m); the keeper placed 8 m inside the edge, on its map (gap < 0.2 m), passive, its director replaced by that
one goal at its round's speed (1.5 m/s). Then only the game's steering. Per tick: distance to the goal, agent finished,
goal flagged off the map, the keeper's own map gap; **the plant's state counted**: route finished + goal > 0.35 m + the
keeper on its map (gap <= 1.0). Check: reached (<= 0.35 m) within walk / speed + 1.5 s, ends <= 0.35 m, the state
counted > 0, the goal not flagged off the map. A hold of 4 s in that state ends the run early.

| Run | goal past the edge | result | held-state ticks | log |
|---|---|---|---|---|
| run 1 clean (goal 0.6 m out, bound 0.4 m) | 0.47 m | PASS, reached 0.29 m in 5.52 s | 20 | `cw_lastbit__clean__1796317845.log` |
| run 1 plant | 0.47 m | **PASS (wrongly)**: held at 0.42-0.44 m, one side-step from the jitter, crept to 0.40 m by 9.3 s, inside the loose 0.4 m bound | 277 | `cw_lastbit__keeper_no_lastbit@lastbit__1796317875.log` |
| **run 2 clean** (goal 0.85 m out, bound 0.35 m + a due time) | 0.66 m | **PASS**: reached 0.28 m in 5.73 s (due 7.40), ended 0.40 m off its map, not flagged | 28 | `cw_lastbit__clean__1796317975.log` (30 s wall) |
| **run 2 keeper_no_lastbit** | 0.66 m | **FAIL**: never reached, held 0.59-0.63 m short, 0.04 m off its map, 4 s in the state: **PROVED**, no other FAIL | 480 | `cw_lastbit__keeper_no_lastbit@lastbit__1796318005.log` (34 s wall) |

So the state the plant breaks is reached in both runs (28 ticks clean: the route used up, then the last bit; 480 ticks
planted: stuck in it). Run 1's lesson is in the mistake log. The prove script gained the row alias
`keeper_no_lastbit@lastbit` (`prove_cw.py`: `<plant>@<tag>` runs plant `<plant>` on another row), so the old row stays.

### Rows in `tools/method/prove_cw.py` now
| Row | Scene | Check | Status |
|---|---|---|---|
| keeper_offmap_drag | cw_navround | cw_keeper_round_time | PROVED (builder 3, 22:02) |
| **keeper_nav_slow** (new) | cw_navround | cw_keeper_round_time | **PROVED** (r1b, 22:47) |
| **keeper_no_lastbit@lastbit** (new) | cw_lastbit | cw_keeper_last_bit | **PROVED** (r1b, 22:43) |
| nav_round_wide | cw_navround | cw_keeper_round_time | not reached on the final code (r1), kept (removing needs the user's OK) |
| keeper_no_lastbit | cw_navround | cw_keeper_round_time | not reached on the final code (r1), kept; the same plant is proved on its own scene above |

### Pictures (looked at)
| File | what I saw | judged |
|---|---|---|
| `adopt/FindingNaresh/_shots/test_cw_lastbit_end.png` (run 2 plant) | the keeper upright on open grass, feet on the ground, trees far behind, nothing between it and the goal | OK: the hold is on open ground, not a blocker |
The round runs took no picture (the scene shoots only when a lap stops or misses a corner).

### Not tested / open
- The clean `cw_lastbit` picture was overwritten by the planted run (same file name); the clean trace (reached 0.28 m)
  is the evidence.
- The chimney-margin case was reasoned, not run (above).
- One clean run of each scene only (the round: identical to r1's clean to 0.01 s; cw_lastbit: two cleans, 5.52 / 5.73
  s with different goals). The A-close area pass and the chase clip are still open (hand-over items 3-5).

## r2 (tower area pass, A-close)

Builder: r2 child, Claude Opus 5.5 (high), PERSONAL account. Task `main/notes/adopt/build_A_r2.md`. **13:38-13:56 (PC
clock, 2026-12-04), ~18 min builder time.** No game or test code changed; one test-data edit (S2 below). CPU sampler
`adopt/appdata/cpu/session_r2.tsv` (13:42:38-13:51:21, stopped; 0 Godot processes left, checked 13:51:21). **Game
minutes: 14.5 (every game added up, sampler: interval x Godot processes, the first run's compile check included), 8.5
wall min with a game running, two lanes; CPU mean 55 % / max 91 % while a game ran.** The referee lifted the 80 % stop
at 13:49 (cap 15 kept); I stopped both queues at 12.5 min and started the last two scenes one at a time against the cap.
Every run watched every ~3 s (its last check line, the raw tail, errors) plus a log watcher on FAIL / SCRIPT ERROR /
ERROR / the failures line. The first run (cw_round) kept the compile check; the rest `NO_CHECK=1` on the same code.

### Per scene: one clean run each, final keeper code (r1c lift + r1b plant lines), lanes a + b
| Scene | Verdict | checks PASS / FAIL | wall s (game) | CPU mean / max | lane | log (`adopt/appdata/method/prove_cw/`) |
|---|---|---|---|---|---|---|
| **cw_round** (first) | **PASS** | 11 / 0: sight (seen at once, sight from the head), ramp funnel (both sides, max 0.35 m off the middle), speed 1.50 m/s, corners 9 stops 7.0 s each within 0.3 m, sweep, never back, deck unseen, blind behind, ramp window | 199 (incl. ~10 s compile) | 54 / 91 % | a | `cw_round__clean__r2.log` |
| cw_jump | PASS | 4 / 0 | 29 | 61 / 91 % | b | `cw_jump__clean__r2.log` |
| cw_place | PASS | 11 / 0 (cw_shells_clear incl.: TowerShell4 picked up from its stand) | 39 | 68 / 91 % | b | `cw_place__clean__r2.log` |
| cw_mist | PASS | 6 / 0 | 45 | 50 / 73 % | b | `cw_mist__clean__r2.log` |
| cw_boxes (L4) | PASS | 6 / 0 | 52 | 62 / 76 % | b | `cw_boxes__clean__r2.log` |
| cw_partner (L7) | PASS | 3 / 0 | 40 | 66 / 88 % | b | `cw_partner__clean__r2.log` |
| cw_leave (L8) | PASS | 10 / 0 | 197 | 58 / 88 % | a | `cw_leave__clean__r2.log` |
| cw_pin (L9) | PASS | 15 / 0 | 58 | 59 / 87 % | a | `cw_pin__clean__r2.log` |
| cw_edges | PASS | 4 / 0 | 35 | 54 / 70 % | b | `cw_edges__clean__r2.log` |
| cw_texts (L10) | PASS | 3 / 0 | 23 | 54 / 73 % | b | `cw_texts__clean__r2.log` |
| cw_sounds_ramp (L6) | PASS | 11 / 0 | 75 | 62 / 88 % | b | `cw_sounds_ramp__clean__r2.log` |
| cw_map (L5) | PASS | 8 / 0 (8 `p_elem->_root` engine ERROR lines after `[rig] end`, see below) | 31 | 52 / 73 % | b | `cw_map__clean__r2.log` |
| tower (t_tower, the old scene; A0's fix) | PASS | 10 / 0 | 41 | 46 / 73 % | a | `tower__clean__r2.log` |
| nav_s2 (the S2 check below) | PASS | 2 / 0 | 41 | 52 / 70 % | b | `nav_s2__clean__r2.log` |

- **Completeness:** every check id that a `prove_cw.py` row names for these 12 cw scenes logged PASS in its r2 run
  (cw_round 11, cw_place 11, cw_leave 10, cw_pin 10, cw_sounds_ramp 10, cw_map 7, cw_boxes 6, cw_mist 6, cw_jump 4,
  cw_edges 4, cw_texts 3, cw_partner 2; script: every row id vs the log's PASS lines). 0 SCRIPT ERROR in all 14 runs.
- Two games ran at once for most of the pass (CPU above); every check is a PASS, so nothing needed a rerun alone.
- **Reused clean receipts (R20, not re-run):** cw_nav (r1c clean 1-5, `cw_nav__clean__r1c_2..5.log` +
  `cw_nav__clean__1796317192.log`), cw_navround (`cw_navround__clean__1796318051.log`, r1b, on the r1c code),
  cw_lastbit (`cw_lastbit__clean__1796317975.log`, r1b). These are the final keeper code. **nav_bake / nav_clear /
  nav_lastbit:** last clean receipts are builder 3's (21:3x, before the keeper fixes and r1c's lift); not re-run. They
  move the players (routed helpers) and the bake, not the keeper; the later changes are in `Creature.gd` only. Reasoned,
  not run on the final code.
- **Plants:** none re-run (R20; all proved before on these scenes).

### nav_cases.json S2 (the frozen shell stand): did NOT hold -> re-frozen (test data only)
- Frozen `s2.shell_stand` was (1368.66, 27.77, -105.72) from idea test 1. A1 pushes TowerShell4 0.88 m out of the
  chimney ((1369.29, -105.22) -> (1368.43, -105.07)), so the game's own `tw_shell_stand()` is now (1367.79, 27.77,
  -105.56) (builder 3's `nav_clear__clean__1796313820.log` line 72): 0.88 m off. NavBench `_case_s2` refuses past
  0.05 m ("the shell stand matches the frozen one"), so S2 could not run.
- **Fix (test data, `adopt/notes/idea_tests/nav_cases.json`):** `shell_stand` -> [1367.79, 27.77, -105.56]; the old
  value kept as `shell_stand_was`, the `shell` note says where A1 moved it. No other S2 field changed (P1 / P2 / box,
  leg B's throw stand come from the game).
- **Proof:** `nav_s2__clean__r2.log`: the stand matched (no refusal), S2A NAV ARRIVED 1.3 s (0.38 m, 0 stalls,
  touched nothing), S2B NAV ARRIVED 5.0 s (path 10.4 m round the chimney, 0 stalls, min gap 0.41 m, touched nothing),
  both PASS. (The BASELINE leg B still sticks on the chimney first, 3.05 s, gap 0.01 m: the idea test's old helper, as
  intended.)

### Pictures (looked at)
| File | what I saw | judged |
|---|---|---|
| `adopt/FindingNaresh/_shots/test_cw_round_sweep_from_b1.png` | from behind B1, peeking: the keeper small and dark between the tower legs, mid-sweep | OK |
| `adopt/FindingNaresh/_shots/test_cw_shell_closeup.png` (cw_place) | the shell flat on the ground clear of the chimney and the barrel, "[E] Pick up shell" | OK |
| `adopt/appdata/playtest_b/FindingNaresh/nav/shots/s2b_nav_top.png` | S2 leg B from the new stand round the chimney's map hole to the throw stand; trail on the route, inside the map | OK |
| `adopt/FindingNaresh/_shots/test_tower_peek.png` | peeking round the wall: the keeper's glowing eyes at the cover's edge, the tower beyond, the hint card readable | OK |

### Not tested / open
- **`p_elem->_root` (self_list.h) engine errors, 8 lines after cw_map's `[rig] end`** (teardown; no check failed).
  Builder 3's open lead (seen twice before); now a third time, in a scene with no nav plant. Still unexplained.
- A `[Physics interpolation] Interpolated Camera3D triggered from outside physics process` WARNING for the van's mirror
  camera in cw_leave while the van is moved ("possibly benign", engine text); no check affected. Not chased.
- nav_bake / nav_clear / nav_lastbit not re-run (above). The A4 chase clip and A7 stealth: not in this job.
- Every scene ran once (R20: one clean pass); a PASS means the checked parts held on this run.

## r3 (chase clip, teardown error)

Builder: r3 child, Claude Opus 5.5 (high), PERSONAL account. Task `main/notes/adopt/build_A_r3.md`. **13:53-14:12 (PC
clock, 2026-12-04), ~19 min builder time.** CPU sampler `adopt/appdata/cpu/session_r3.tsv` (13:55:22-14:08:48,
stopped; 0 Godot processes left, checked). **Game minutes: ~6.0** (5.8 on the sampler + ~0.2 for the last compile check
after it stopped), one game at a time, **CPU mean 42 % / max 94 %** while a game ran. Every run watched (a log watcher
on PASS / FAIL / SCRIPT ERROR / the error line, plus a tail every few s); every run after an edit kept the compile check.
Mid-job the referee passed on the user's new rule (2026-12-04): an error that stops no feature and fails no check is
PARKED for polish. So item 2 stopped there, and its probe code and the check / plant I had added are reverted.

### Item 1: the chase clip (R14, the animator's role): DONE
- **Clip:** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\appdata\videos\keeper_chase_round_chimney_r3.mp4`
  (1600x900, 25 fps, 83 frames = 3.3 s, no sound).
- **Recorder:** no new tool. `tools/run_test.sh` already takes engine arguments (`ENGINE_ARGS`), so Godot's Movie Maker
  recorded cw_nav (the same `--write-movie ... --fixed-fps 25` and 1600x900 as `tools/record_walk.sh`), at 1x
  (`ARGS=--test-speed=1`): `ENGINE_ARGS="--write-movie <abs>/appdata/videos/r3_chase_raw.avi --fixed-fps 25"
  ARGS="--test-speed=1" tools/run_test.sh cw_nav`. Every check PASSED in that run (chase caught in 2.25 s, min gap
  0.51 m, 0 side-steps). Cut with ffmpeg from the log's `cw chase: starts at drawn frame 84` / `ends at drawn frame
  140`, + 1 s held on the catch: movie frames 84-166 (the movie frame matched the drawn frame within ~2 frames, checked
  on the frame where the camera switches). Raw .avi deleted.
- **Test code (one change, `PlayTest._cw_chase`):** while a movie is recorded (`_recording()`), P1's half of the screen
  (P1 is parked 60 m away) shows a watcher's camera 7 m up and ~9 m to the side (the first side with a clear ray),
  panning with the keeper / P2 midpoint; it holds 1 s after the catch, then gives P1's camera back. Off in every normal
  run (the clean cw_nav at 14:08 ran this code: 6 / 6 PASS).
- **What I saw (frame grids, every 0.32 s, then every 2nd frame through the turn; looked at as a player):**
  - 0.0 s: left, from above and to the side: the fallen chimney (red block), P2 (blue) beside it, the keeper (dark
    post, eye beam lit) beyond it. Right: P2's own view, the chimney in front.
  - 0.3-1.5 s: P2 walks off towards the boat. The keeper comes round the chimney's END (it does not cut through or
    scrape it) and heads straight for P2. The camera pans smoothly.
  - 1.5-2.25 s: the keeper closes on P2 by the boat. The catch is at ~2.25 s, and P2's half fades to white (taken)
    from ~2.4 s. The left half holds on the two of them for the last second.
  - Frame by frame (0.08 s steps) through the turn, the keeper moves evenly from frame to frame: no jumps, no pops, no
    snapping round the corner. It reads clearly as chasing P2 round the chimney.
  - **Not good / for polish:** the keeper is still a block-out (a dark post with no legs or walk cycle), so it glides;
    that's the model, not the steering. P1's tutorial card covers the top ~10 % of the left half. The eye beam points
    over P2 towards the boat rather than at P2 (seen from above; not measured).
  - The 0.7 m gaps every 4th point in the logged trail are the test's own side pictures: each takes 2 drawn frames, so
    ~5 physics ticks go unlogged. The video has no jump there.

### Item 2: the `p_elem->_root` engine errors: reproduced, located, PARKED for polish (the referee's order)
| Run | how | `p_elem` lines | where |
|---|---|---|---|
| recording (clean cw_nav, Movie Maker) | clean | 0 | - |
| rep 1 | plant keeper_no_offpatch | **8** | at the end-of-scene pad unplug: after "unpause", before "done" |
| rep 2 | the same + pause probe (bound, bound again, nav released, 1x) | **8** | first unpause only; the 2nd cycle (agent still bound), the nav-released one and the 1x one: 0 |
| rep 3 | the same, the first cycle with every physics object kept running | **8** | the first cycle still: **not the physics objects** |
| rep 4 | the same, the whole tree kept running, one node class paused per cycle | **0** in every cycle and at the end | the holding itself cleared the state silently |
| prove (14:08) | clean cw_nav, then the plant | clean 0 / plant **8** | the plant's end |

- **Reproduced with the plant in 4 of my 5 planted runs (rep 1-3 + the prove run; rep 4's probe cleared the state
  before any unpause could show it), 6 / 7 counting the 2 older planted runs; 0 in every clean cw_nav** (this recording, the 14:08 clean, r1c's 5 cleans, 22 older cw_nav logs: errors only in the 2 planted ones).
  The other sightings: r2's cw_map clean (8) and builder 3's nav_clear r4 (9, its log no longer on disk).
- **Where:** `add (self_list.h:46)` means an item was added to an engine list it was already in. It prints at the first
  UNPAUSE of the end-of-scene pad unplug (`PlayTest._unplug_test_pad`: the pad out pauses the game, then it is
  unpaused), **not at the nav free** (the old lead: the patch is freed later, at exit). A second pause / unpause in the
  same state is clean, so it is a one-time leftover state, cleared at the first unpause. It is not the physics objects
  (rep 3). Which node type holds the leftover is not found.
- **Why the engine-error check missed it:** `prove_cw.py nav_engine_errors` matches only navigation words (navigation,
  NavMap, map query, RIDs leaked...); this line names none. (A pattern for it caught all 6 logs with it and passed every
  clean cw_nav, offline. **Reverted with the row**, by the referee's order: no new check / plant now.)
- **Does it stop anything?** No check failed with it except the plant's own; the game carries on. A real player
  unplugging a pad (or pausing) in the same state would hit the same pause path: not tried.
- **Reverted:** the probe code, the unplug marker lines, the pattern and the row `keeper_no_offpatch@engine` (its
  PROVED line stays in `appdata/method/prove_cw.txt` 14:08; the row is no longer in `prove_cw.py`).
- Logs: `adopt/appdata/r3_rep1.log` ... `r3_rep4.log`, `r3_rec_run.log`, `r3_prove.log`;
  `appdata/method/prove_cw/cw_nav__clean__1796373401.log` (clean) and `cw_nav__keeper_no_offpatch@engine__1796373448.log`.

### Not tested / open
- The clip shows the chase from one side only (P2's own view is the other half); no view from the keeper's height.
- **Found on the way: the recorded run ends with "52 ObjectDB instances leaked at exit" + "6 resources still in use"**
  (Movie Maker's exit; the clean non-recorded runs don't have it). Under the existing engine-error rule a recorded run
  would therefore FAIL `cw_nav_no_engine_errors`. Not chased; recording only.
- r2's cw_map clean receipt carries the 8 errors (parked with the rest).

## F1 (held-item contacts, no unwatched ticks)

Task `main/notes/adopt/build_F1.md` (GPT finding 2 + audit fixes 1 and 2). Test code only, tower scenes only.

### What changed (file + function)
- `PlayTest.nav_walk_to`: the leg's loop only steers now; observation moved to a per-physics-tick callback; exact
  verdicts: `ARRIVED` / `ARRIVED WITH HELD CONTACT` / `ARRIVED HELD OBSTRUCTED` / `ARRIVED WITH CONTACT` /
  `ARRIVED WITH LOOSE CONTACT` / `ARRIVED UNWATCHED` / `ITEM LOST` (stops the leg that tick) / STUCK / SHORT / TIMEOUT.
  Logs ticks observed / elapsed, episodes, hold gap, support ticks per body.
- `PlayTest._nav_obs_tick` (new): connected to `physics_frame`, so it runs while the loop awaits anything. It reads the
  player's slides, the HELD item and WORN box (`_nav_item_contacts`), item loss, and obstruction (> 0.9 m from the hold
  point AND not closing in by 1 cm a tick, 15 ticks).
- `PlayTest._nav_item_contacts` (new): a shape query of the item's own shapes (margin 3 cm, holders and item
  excluded). For each body, its own rest contact gives the point and normal. Floor-angle faces count as support (logged,
  never a fail). Kinds: contact / partner / loose.
- `PlayTest._nav_ep` (new): episodes keyed (src, body, shape). An episode not touched in a tick closes, so a
  re-contact is a NEW episode. The first non-loose contact asks for a picture, rendered in the background.
- `PlayTest.shot_side_bg` (new): starts `shot_side` without awaiting it (`_bg_shots` counts the ones in flight).
- `PlayTest._cw_chase`: its 8 side pictures go through `shot_side_bg` (no pause); logs ticks observed / elapsed and
  waits for the pictures after the loop. `_cw_chase_walk` keeps P2's leg ticks.
- `PlayTest.t_cw_nav`: new check `cw_chase_every_tick`; planted `observe_skip_on_shot` runs end there.
- `PlayTest.t_cw_place` (shell stand): `== "ARRIVED"` instead of `begins_with("ARRIVED")`.
- `PlayTest.t_nav_held` + `NavBench._case_held` (+ `_brush_line`, `_slope_leg`, `_ramp_leg`, `_hand`, `_tower_box`,
  `_ticks_eq`), new scene `nav_held`. Every leg goes through `LiveControl._do({"do": "walk", "route": "nav"})`, the
  entry a walk step uses. Checks: `cw_nav_held_brush`, `cw_nav_held_loose`, `cw_nav_held_repeat`, `cw_nav_held_clean`,
  `cw_nav_every_tick`.
- `LiveControl._do` "walk" route nav: the reply carries held bodies, episodes by body, item lost, obstructed, hold gap,
  support, ticks [observed, elapsed]. `ok` was already exact ARRIVED.
- `core/Plant.gd`: `box_contact_ignored`, `observe_skip_on_shot` (documented; both act in test code only).
- `tools/method/prove_cw.py`: rows `box_contact_ignored` (nav_held), `observe_skip_on_shot` (nav_held),
  `observe_skip_on_shot@chase` (cw_nav).

### Proofs (prove_cw, each plant alone; logs in `appdata/method/prove_cw/`)
| Plant | Check | Planted | Clean | Why it failed |
|---|---|---|---|---|
| box_contact_ignored | cw_nav_held_brush | FAIL `nav_held__box_contact_ignored__1796375104` | PASS `nav_held__clean__1796375063` | the box's chimney contact never counted (the old observer) |
| observe_skip_on_shot | cw_nav_every_tick | FAIL `nav_held__observe_skip_on_shot__1796375145` (brush 99 / 102 ticks) | PASS same clean | the first-contact picture paused the observer 3 ticks |
| observe_skip_on_shot@chase | cw_chase_every_tick | FAIL `cw_nav__observe_skip_on_shot@chase__1796375311` (68 / 143 ticks) | PASS `cw_nav__clean__1796375266` (137 / 137, 8 pictures) | the chase pictures awaited in the loop: half the chase unwatched, as the review measured |
| nav_tight (chimney proof, kept) | cw_nav_clear | FAIL `nav_clear__nav_tight__1796375465` | PASS `nav_clear__clean__1796375424` | the 0.30 profile grazes the chimney |
| shell_in_chimney (exact ARRIVED now) | cw_shells_clear | FAIL `cw_place__shell_in_chimney__1796375394` | PASS `cw_place__clean__1796375351` (the stand walk: exact ARRIVED) | - |

These logs were taken before the last two test edits (the obstruction rule's "not closing" condition and breaking the
live controller's reference loop). Those edits touch neither plant's lines. Final clean receipt on the final code:
`nav_clear+nav_held__clean__f1_final.log`, every check PASS (cw_nav_clear, cw_nav_clear_p2, cw_nav_carry, the five
nav_held checks), and no leak line.

### The controls (all through the live entry; final clean run)
- **Box-only brush** (P2 carrying, 0.70 m off the fallen chimney's face, the chimney on P2's right): `ARRIVED WITH HELD
  CONTACT`, ok false. The box hits the chimney's end (tick 21), then rides along its top (57 support ticks: left out by
  the floor-angle rule, logged). The player had 0 contacts. Ticks 102 / 102. Picture `_shots/test_navwalk_contact_live_
  walk_to_[1372.3,_27.7,_-103.7].png` (looked at: box against the chimney's end, P2 clear).
- **Loose blocker** (P1 on S1's open line, TowerBox1 on it): `ARRIVED WITH LOOSE CONTACT`, ok false, 3 episodes.
- **Repeat contact** (same leg): 3 separate episodes with TowerBox1 (ticks 54, 98, 131: pushed ahead, caught up with,
  pushed again). One leg serves both controls.
- **Clean carry + turn + slope:** P2 starts turned 70 deg off and carries up the steepest clear ground line in the patch
  (0.92 m up over 9 m). Result: exact `ARRIVED`, 0 box contacts, item kept, hold gap max 1.20 m (the swing after the
  instant turn). Ticks 128 / 128. The end picture shows P2's view filled by the held box (weak as a picture).
- **The tower's ramp was tried first as the clean leg and is NOT clean (a real finding for C):** carried from beside the
  ramp's foot onto it (60 deg turn, 2.3 m up), the box scrapes the ramp body `@StaticBody3D@2997` (shape 7). The normal
  is 54 deg from up, so not support. Two episodes, ticks 67-86 and 94-147; the box is hidden inside the ramp's side in
  the first-contact picture. The box is held 0.42 m right and is 0.95 m wide, so its right edge sits ~0.9 m out, at
  the edge of the 1.8 m ramp. Kept in `nav_held` as a logged FINDING line (not a check).
- **cw_nav_carry** (the old clean control round the chimney) still PASSES with the box observed: 0 contacts, 153 / 153
  ticks. But its hold gap reaches **2.14 m** after the test's instant ~180 deg turn (the game lets go at 2.4 m). That
  turn is F2's job (turning by input).
- **The chase:** P2's routed leg 93 / 93 ticks; the chase 137 / 137 with 8 pictures. Caught in 2.28 s, min gap 0.51 m
  (now measured on every tick; the old 0.51 was measured on about half).

### Game minutes, CPU
- Runs (game process wall): nav_held x5 (~45-58 s each, the last one together with nav_clear), prove nav_held 3 x 41 s,
  prove cw_nav 45 + 32 s, prove cw_place 43 + 30 s, prove nav_clear 41 + 40 s: **~10 game min** (cap 15). One game at
  a time, adopt lane a only.
- CPU: not sampled during the runs (my miss). Idle right after: 1-11 %.
- Builder time ~50 min.

### Changes from the task and why
- The clean "ramp" control is a ground slope (0.92 m over 9 m, the steepest clear line in the patch). The tower's ramp
  scrapes the box (finding above). My pick; the other option is to make the ramp leg clean by design in C.
- "Obstructed" = more than 0.9 m from the hold point and not closing in, for 15 ticks. The first version (0.9 m for 6
  ticks, then 15) flagged the clean s2 carry: the box was swinging round after the instant turn and touched nothing.
  **This rule has no planted control of its own** (the job's two plants don't cover it): not proved able to fail.
- The loose-blocker and repeat-contact controls are one leg (3 episodes on the same box). The worn box is observed by
  the same query, but no leg wears one: not exercised.
- A fail found on the way and fixed: the new scene's own `LiveControl.new()` leaked 10 objects at exit (its ResumeV1 /
  StageV2 hold it back), which failed `cw_nav_no_engine_errors`. The scene now breaks the loop. `PlayTest` line ~5455
  makes a LiveControl the same way: not a tower scene, not touched.

### Parked (not hunted)
- The held box riding on top of a piece counts as "support" under the floor-angle rule (57 ticks on the chimney top in
  the brush leg). The task keeps that rule; the brush still fails on its first side contact.
- The instant-turn swing (2.14 m, near the 2.4 m snag) on cw_nav_carry: F2.

## F2 (turning by input, stale plants)

Task `main/notes/adopt/build_F2.md` (GPT finding 1, the audit's "re-run" item, F1's unplanted obstruction rule). Test
code only, tower scenes only. Evidence folder: `appdata/adopt_f2/` (run logs, chain outputs, CPU samples).

### What changed (file + function)
- `PlayTest.look_turn_step` (new): one tick of turning a player by ITS OWN look input. Keyboard player: mouse moves
  (one at a time, the next once the last has landed, <= 3 deg each). Pad player: the right stick (rate = error x 10 /s,
  capped at 180 deg/s and at the stick's real top rate, 2.9 rad/s; dead zone and squared response inverted). Plant
  `instant_turn`: the old direct yaw / pitch write.
- `PlayTest._turn_watch` / `_turn_obs` / `_turn_summary` (new): a per-tick watch of the yaw. Every change must be
  explained by input in flight. A mouse landing must equal the oldest moves in flight, summed in order (they can land
  one per drawn frame). The stick must be held, or let go within 3 drawn frames, and the change must stay within its
  rate over the last drawn frame. No tick may turn more than max(9 deg, 180 deg/s x the last frame's time x 1.25).
- `PlayTest.look_at_input` (new): look at a point by input, watched (the shell aim, the box pickup).
- `PlayTest.look_input_release` (new): lets go of the stick after a turn.
- `PlayTest.nav_walk_to`: steering by `look_turn_step` (was: yaw written every tick). W / the left stick held only while
  the aim is within 35 deg (`WALK_CONE`); a sharp turn is made standing. The stall clock pauses while turning in
  place. Each leg runs the turn watch and returns `turn`; new verdict `ARRIVED TURNED BY CODE`. Its log line says
  "turned by input".
- `PlayTest._nav_obs_tick`: runs the turn watch each tick. The obstruction rule is skipped under plant
  `box_obstruct_ignored`.
- `PlayTest._cw_shells_check` (cw_place): the aim at the shell is now `look_at_input` (was: `look_at_point` twice).
  New check `cw_shell_aim_input`. The planted path now also runs for `instant_turn`.
- `PlayTest._cw_chase` (cw_nav): declared setup: P2 starts facing its way out (the first point of its routed path,
  set by code before the keeper wakes). The walk itself turns by the stick.
- `LiveControl._do`: "walk" route nav replies with `turn`. "look" with `"by": "input"` (opt-in) uses `look_at_input`
  and fails the step on a turn not from input.
- `NavBench._hand`: the box is set upright on the ground 1.3 m in front of the player (declared). The player looks at it
  by its own stick / mouse and presses interact (pad X / E). It returns whether the box is in the hands. The same
  helper now serves `cw_nav_carry` (`_case_clear`), which used to put the box in P2's hands in code.
- `NavBench._case_held`: P2 on the pad from the start. Leg 4 (the tower ramp carry, F1's logged finding) is now the
  obstruction control, `cw_nav_held_obstruct`. New check `cw_nav_turn_input` covers 4 legs + 3 pickups.
  `cw_nav_every_tick` now covers 4 legs.
- `core/Plant.gd`: `instant_turn`, `box_obstruct_ignored` (documented).
- `tools/method/prove_cw.py`: rows `instant_turn` (nav_held), `instant_turn@shell` (cw_place), `box_obstruct_ignored`
  (nav_held).

### The turn check and the obstruction plant (prove_cw; logs in `appdata/method/prove_cw/`)
| Plant | Check | Planted | Clean | Why it failed |
|---|---|---|---|---|
| instant_turn | cw_nav_turn_input | FAIL `nav_held__instant_turn__1796383069` | PASS `nav_held__clean__f2_r3` | 0 inputs sent and every turn unexplained: brush 101, clean carry 69.5 deg in ONE tick. The clean carry fails too (box lag 1.01 m against 0.30 m by input) |
| instant_turn@shell | cw_shell_aim_input | FAIL `cw_place__instant_turn@shell__1796383664` | PASS `cw_place__clean__1796383620` | the shell aim written, not moused; cw_shells_clear fails too (the stand walk TURNED BY CODE) |
| box_obstruct_ignored | cw_nav_held_obstruct | FAIL `nav_held__box_obstruct_ignored__1796383116` | PASS `nav_held__clean__f2_r3` | the box caught on the ramp's side, never flagged |

`nav_held__clean__f2_r3` was taken before the last watch fix: mouse landings matched move by move, the stick limit
scaled by frame time. That fix only widens what counts as explained. The planted runs send no input at all, so they
fail either way. The final clean on the final code is `appdata/adopt_f2/chain2_seg_1.log` (nav_held part): every
nav_held check PASSES, including cw_nav_turn_input (4 legs, 3 pickups, 0 turns not from input).

Clean numbers, final code:
- **Clean carry:** the 70 deg turn takes 39 stick moves, at most 4.9 deg a tick. The box lags 0.30 m at most, against
  1.20 m with the instant turn.
- **Pickups:** 3 / 3 by the pad's X, after a look-down by stick (about 0.5 s each).
- **Ramp carry:** the box is held back on the ramp's side, 1.22 to 1.84 m from the hands, flagged OBSTRUCTED. This
  held in 5 / 5 clean runs.

### The re-run controls (on the new turning, once, clean)
- **A3 chain** (`cw_nav_clear`, P1 crouched, mouse): leg A ARRIVED (160 deg turned by 56 mouse moves), leg B ARRIVED
  in 7.28 s (328 deg, 118 moves), 0 contacts, 0 turns not from input. Run: `appdata/adopt_f2/nav_clear_clean2.log`.
  The first try (`chain2_seg_1.log`) was STUCK at 1.52 s on leg B: the stall rule counted a standing 132 deg turn.
  It now pauses while turning in place.
- **P2's routed pad leg** (`cw_nav_clear_p2`): ARRIVED, 154 deg by stick, 0 contacts.
- **cw_nav_carry: FAILS, a real result.** P2's box brushes the **Barrel** for 25 ticks (tick 140, at (1369.4, 28.2,
  -104.4)), the same spot in both runs. P2's body never touches anything. The picture
  `_shots/test_navwalk_contact_s2_P2_carry.png` shows the box pressed against the barrel beside the chimney, P2 clear
  (looked at). With the old instant turn the box swung 2.14 m out and missed the barrel by luck. The player's map
  routes the BODY (radius 0.45). The box is held 0.42 m to the right and is 0.95 m wide, so it reaches ~0.9 m out on
  that side. **Lead for C:** a carry leg needs a box-wide route (a carry profile, or a goal set wider of clutter on the
  box's side). The ramp scrape is the same kind of finding.
- **A5 near-edge finish** (`cw_nav_lastbit`): ARRIVED, last bit 0.18 m, 0 contacts. `cw_nav_no_path`: refused in its
  own tick. Both PASS (`chain2_seg_1.log`).
- **Shell stand** (cw_place clean `1796383620`): the routed walk is exact ARRIVED, every turn by mouse (228 deg, 77
  moves). The aim at the shell is by mouse (19 moves, 683 ms), then picked up with E. The picture `_shots/test_cw_shell_
  closeup.png` (looked at): the shell under the crosshair, "[E] Pick up shell", the chimney clear on the left.
- **The moving chase** (cw_nav clean `1796383543`): P2 walks off by stick, 6.95 m. The walk is exact ARRIVED, and the
  keeper catches P2 in 2.37 s, min gap 0.51 m, line of sight true. Every chase check PASSES. The first try on the new
  turning (clean `1796383241`) started P2 facing the keeper: the ~180 deg stick turn (~1.1 s at the pad's real top
  rate) let the keeper catch it after 2.1 m. That still passed the check, but it was no longer a moving chase. Hence
  the declared facing-out start.

### The stale plants (the audit's item 4), one run each
| Plant | Checks | Planted (FAIL) | Clean |
|---|---|---|---|
| keeper_wrong_map | cw_keeper_map | `cw_nav__keeper_wrong_map__1796383288` | `cw_nav__clean__1796383241` |
| keeper_no_nav | cw_keeper_map, cw_keeper_chase_moving | `cw_nav__keeper_no_nav__1796383315`; again on the facing-out chase `cw_nav__keeper_no_nav__1796383587` (gap 0.02 m) | `1796383241`; `1796383543` |
| nav_leak | cw_nav_lifetime, cw_nav_no_engine_errors | `cw_nav__nav_leak__1796383352` | `cw_nav__clean__1796383241` |
| nav_query_early | cw_nav_no_engine_errors | `cw_nav__nav_query_early__1796383399` | `cw_nav__clean__1796383241` |

All PROVED, with no other FAILs. A fresh clean was run (not reused), because this job's test code changed the chase.
`nav_round_wide` / `keeper_no_lastbit`: not run, not removed (the user's OK is pending).

### Game minutes, CPU
- **Runs (process wall, one game at a time, adopt lane a):**
  - nav_held x3: 1.2-1.3 min each
  - chain 1: nav_held plants 46 + 47 s; cw_place clean + plant ~60 s; cw_nav clean + 4 plants ~3.4 min; its last step
    stopped by exact pid after ~20 s
  - chain 2: cw_nav 44 + 33 s; cw_place 44 + 30 s; nav_clear + nav_lastbit + nav_held 1.7 min
  - nav_clear 0.75 min
  - **~15.5 game min** (cap 18). The referee's meter on adopt is the real number.
- **CPU** (`appdata/adopt_f2/cpu*.tsv`, a sample every 1.5 s): mean 20 % (runs 1-2) and 35 % (runs 3 on), peaks
  82-85 % at compile / load. At most 1 game.
- Builder time ~75 min of work (one usage-limit stop in between).

### Changes from the task and why
- **The obstruction control is the tower's ramp carry, not a new leg.** A scatter trunk was tried first (run 2): the
  trunks are thick and round (r 0.48 / 0.57), the box slid off, 0.57 m at most. The ramp side held the box back in
  every run. It is also the real case C meets at step 10.
- **The stall rule pauses while turning in place.** With turning by input, a standing 130-330 deg turn takes 1-2 s.
- **The chase starts P2 facing out** (declared). Turning by the stick ate the chase's first second.
- **"look" by input is opt-in** (`"by": "input"`), so other puzzles' walks are untouched. C's tower walk should use it.

### Not tested
- A worn box on a routed leg (as in F1).
- The mouse path at very low frame rates (the cap scales with the frame time; not stressed).
- Mouse vs stick sensitivity other than 1.0.
- `look` by input from the live walk file (no tower walk step uses it yet).

### Parked (not hunted)
- The hint card covers the top of P1's view in the shell close-up (already parked).
