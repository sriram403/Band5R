# Adoption part A: RESULT (builder 3, split here by the user's order)

Builder: builder 3, Claude Opus 5.5 (high), PERSONAL account. Start 21:10, end ~22:06 (PC clock, 2026-12-03). Branch
adopt; part A's work is commit `fa529ca`, and this page + the last plant's proof are the next commit. No push or merge.
Stopped by the user's order (the referee, 21:58): finish the off-map steering's plant, stop, hand over.

**Status per row (detail below):** DONE A0, A1, A2, A3, A5, A6, A8 · PARTLY A4 · NOT STARTED A7, A-close.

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
| A4 moving chase (R14) | DONE except the clip | cw_keeper_chase_moving: P2 walks off with the real stick (7.3 m), caught 2.48 s, 0 side-steps, min gap 0.51 m, LOS at the catch | keeper_no_nav (min gap 0.05 m) | r16 (final code, 21:54, lane a seg log): PASS |
| A4 target off the map (U4) | DONE | cw_keeper_off_patch: caught 11.6 m outside, goal flagged off-map, 0 s stand-still, still bound | keeper_no_offpatch (stops at the edge 7.8 s) `cw_nav__keeper_no_offpatch__1796314710.log` | `cw_nav__clean__adoptA_r12.log`; r16 |
| A4 lifetime (R17) | DONE | cw_nav_lifetime (reset, respawn, departure, scene exit all free) | nav_leak `cw_nav__nav_leak__1796313776.log` | r12, r16 |
| A4 patrol round (R15) | **PARTLY** | cw_keeper_round_time: K4 / K1 with map vs without, same start, <= 3 %: **10.47 / 10.45 s (0.2 %), 45.25 / 45.07 s (0.4 %)** | **keeper_offmap_drag PROVED 22:02**: stopped against the tower leg at 7.5 s, 1 side-step, K4 59.2 % / K1 13.5 % late `cw_navround__keeper_offmap_drag__1796315428.log`. **nav_round_wide and keeper_no_lastbit: no planted run** | `cw_navround__clean__1796315331.log` (final code) |
| A4 cw_nav plants on the final code | **PARTLY** | the cw_nav rows above | proved 21:31-21:34, BEFORE the last three keeper fixes (21:50-21:53) | r16 on the final code passes every cw_nav check |
| A5 last bit | **DONE** | cw_nav_no_path (S8 boat top refused, 0 game ms, no input) + cw_nav_lastbit (goal 0.43 m off the chimney, path ends 0.18 m short, walked straight, ARRIVED) | nav_lastbit_any (Log x13 + Boat x152, STUCK) / nav_lastbit_off (SHORT) | `nav_lastbit__clean__1796313900.log` |
| A6 engine errors | **DONE** | cw_nav_no_engine_errors (every navigation ERROR line + next line, to exit) | nav_query_early `cw_nav__nav_query_early__1796313816.log`; nav_leak | every clean nav run: 0 |
| A7 stealth line | **NOT STARTED** (UNRESOLVED) | reporting field | - | - |
| A8 side-step | **DONE** | cw_sidestep_short: 1.52 m in 1150 ms at 1.32 m/s, caught P2 1.70 s later | sidestep_full: 11.32 m at 7.07 m/s `cw_nav__sidestep_full__1796313735.log` | r12, r16 |
| A-close tower area pass | **NOT STARTED** | t_cw_* at their speeds on the final keeper code | - | - |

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
- `p_elem->_root` (self_list.h) engine errors, 9 / 8 lines at a scenario's END: seen twice (nav_clear r4; the
  keeper_no_offpatch planted run). Not reproduced, not explained, not matched by the nav engine-error check (it is not
  a navigation line). Lead: something freed while still in a list during teardown (the nav patch's free order?).
- `nav_cases.json`'s frozen S2 shell stand may no longer hold (TowerShell4 moved with A1); not run.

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
3. **A4 chase clip (R14, NOT STARTED):** record cw_nav's chase. The log line `cw chase: starts / ends at drawn frame
   %d` gives the cut. I did not find or use a recorder for a scenario (only `tools/record_walk.sh <walk>` for walks):
   check `tools/` before writing one.
4. **A-close (NOT STARTED):** the clean runs of every cw_* scene on the final keeper code, cw_round first (sight,
   ramp funnel, speed, corners are the most at risk from the steering change), then cw_jump, cw_place, cw_mist and
   the box / L8 / L9 scenes: `python tools/method/prove_cw.py <scene>` runs clean + plants; for the clean run only,
   use the scene's own play-test run. Also check `nav_cases.json` S2 (shell stand).
5. **A7 stealth (NOT STARTED):** needs a walk (part C); report each leg seen / unseen / unresolved.
- **Rules learned here:** first run after any edit WITHOUT NO_CHECK (a parse error otherwise leaves a game idle);
  planted runs overwrite the top-view shots, so look at a clean run's pictures right after it; P2's routed walks need
  `p2_pad()`.
