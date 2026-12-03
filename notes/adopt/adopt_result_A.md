# Adoption part A: RESULT

Builder: builder 3, Claude Opus 5.5 (high), PERSONAL account. Start 21:10, end 22:00 (PC clock, 2026-12-03). Branch
adopt, commit: this page's commit (one commit for part A; see `git log` on adopt).

**In short:** A0-A6 and A8 work and are checked; 11 plants PROVED by `tools/method/prove_cw.py` + A0's plant by
hand. Three new game bugs in my own keeper change were found by the round-timing check and fixed (the keeper's round
now matches the no-map round within 0.2 / 0.4 %), but their three plants have no planted run (only pre-fix runs).
NOT done: the A-close tower area pass, the chase clip (R14), A7's stealth answers (UNRESOLVED: no walk was run).
Stopped at the 80 % game-minute line.

**Caps:** game processes **41.6 proc min** (every game added up, `appdata/cpu/session_a.tsv`), **25.0 wall min with
a game running**, CPU mean 33 % / max 96 % over the session. ~10 of the 41.6 proc min were two idle games of mine
(21:44-21:50, a compile error left Boot.gd unloaded so the rig never quit; the referee saw them; stopped by exact pid
11780 / 16216; mistake log). Builder time ~50 min of 5 h.

## Checkpoints (written at the end, from the logs: I did not write them on the page as I went)
- **After A0** (21:14): the old t_tower FAIL is a stale TEST assertion (the L9 pin rule needs both players up + a
  sighting since job 3; the check stamped with P1 alone). Fixed in the test; plant `pin_old_rule` FAILS it.
- **After A1 + A2** (A2 21:33, A1 21:41): trunks in the bake PROVED; shells pushed out of every piece PROVED after
  two rounds (a lying log measured crosswise; the check sat after the planted runs' early stop).
- **After A4** (chase 21:32, off-patch 21:49, round 21:54): map RID bound, moving chase, off-patch pursuit PROVED; the
  round needed three fixes in the keeper's steering (below), then PASS 0.2 / 0.4 %.

## Running tally (game s = the game clock inside the test; cw_* run at 2x; proc min from the sampler)
| when | run | lane | game s | note |
|---|---|---|---|---|
| 21:13 / 21:14 | tower clean / pin_old_rule | a | 20.9 / 20.9 | A0 |
| 21:25 | nav_bake + nav_calib (r1) | a | 42.6 | |
| 21:26-21:29 | cw_nav r2 / r3 | b | 25.2 / 26.3 | r2: P2 0 m moved; r3 all PASS |
| 21:29-21:31 | nav_clear + nav_lastbit r4 / r5 / r6 | a | 18.3 / 18.7 / 4.7 | |
| 21:30-21:34 | prove cw_nav: clean + 5 plants | b | 26.2 + 1.6 + 15.9 + 27.0 + 26.0 + 26.5 | |
| 21:32-21:36 | prove nav_bake / nav_clear / nav_lastbit: 3 cleans + 4 plants | a | 2.8+2.8, 15.4+15.2, 4.6+9.2+4.6 | |
| 21:36-21:41 | prove cw_place x3 (clean + shell_in_chimney) | b | 33.2+4.0, 33.9+4.0, 33.9+6.9 | rounds 1-2 NOT PROVED, 3 PROVED |
| 21:38-21:54 | cw_navround r7 r8 r11 r13 r14 r15 + prove clean | a | 151.3, 151.3, 142.4, 142.4, 143.7, 136.5, 142.4 | the round fixes |
| 21:44-21:50 | 2 idle games (compile error) | a + b | 0 | ~10 proc min, wasted |
| 21:46-21:49 | cw_nav r12 + prove keeper_no_offpatch | b | 38.0 + 36.1 | |
| 21:54 | cw_nav r16 (final code) | a | 38.2 | all PASS |
| | **total** | | **~1,800 s ≈ 30 game min** | **41.6 proc min, 25.0 wall min** |

## Per item
| Item | Works? | Check(s) | Plant FAILS? (run) | Clean PASS? (run) | PROVED? |
|---|---|---|---|---|---|
| A0 old t_tower FAIL | Y (test fix) | t_tower "stamping the beach with only P1 on the deck: refused 'one up'" | pin_old_rule: FAIL "good at (1930, 570)", story to_beach (`appdata/adopt_a/a0_plant_seg.log`) | `a0_clean_seg.log`, 0 failures | Y (by hand) |
| A1 shell out of the chimney | Y | cw_shells_clear (every shell >= 0.5 m from every piece's real footprint, flat, TowerShell4 reached by the routed helper and picked up with E) | shell_in_chimney `cw_place__shell_in_chimney__1796314275` | `cw_place__clean__1796314231` (nearest TowerShell4 0.61 m from Chimney; picked up) | Y |
| A2 trunks in the bake | Y | cw_nav_trees_in (live intersect_shape inventory: 2 trunks, both profiles r + R - 0.05 clear, 8-way walkable controls) | nav_no_trees `nav_bake__nav_no_trees__1796313792` | `nav_bake__clean__1796313762` | Y |
| A2 calibration (S1 + S3 pairs) | Y | cw_nav_calib: 11 / 11 ARRIVED, 0 contacts | (no plant; a calibration) | r1 | n/a |
| A3 clearance = FAIL on contact | Y | cw_nav_clear (P1 leg A -> B chained, crouched), cw_nav_clear_p2 (P2 pad), cw_nav_carry (P2 holding TowerBox2) | nav_tight (player 0.30): ARRIVED WITH CONTACT, Chimney x8 `nav_clear__nav_tight__1796313861` | `nav_clear__clean__1796313820` | Y (cw_nav_clear); _p2 / _carry have no own plant |
| A4 map bound (F2) | Y | cw_keeper_map: agent map RID == keeper-profile map RID once ready | keeper_wrong_map `cw_nav__keeper_wrong_map__1796313673`; keeper_no_nav `..._1796313700` | `cw_nav__clean__1796313633`; final r16 | Y |
| A4 moving chase (R14) | Y | cw_keeper_chase_moving: P2 walks away with the real stick (7.3 m moved), caught 2.48 s, 0 side-steps, min gap to the chimney 0.51 m, LOS at the catch | keeper_no_nav (min gap 0.05 m) | r16: PASS | Y |
| A4 target off the map (U4) | Y | cw_keeper_off_patch: P2 walks out across the patch edge, caught 11.6 m outside, goal flagged off-map, 0 s stand-still, still bound | keeper_no_offpatch (stops at the edge 7.8 s, no catch) `cw_nav__keeper_no_offpatch__1796314710` | `cw_nav__clean__adoptA_r12`; r16 | Y |
| A4 lifetime (R17) | Y | cw_nav_lifetime: reset frees, respawn binds a new map, departure frees, removing the coast watch from the tree frees (`_exit_tree`) | nav_leak `cw_nav__nav_leak__1796313776` (also "3 RID allocations ... leaked at exit") | r12, r16 | Y |
| A4 patrol (R15) | Y (after 3 fixes) | cw_keeper_round_time: K4 / K1 arrivals with the map vs without, same start phase, <= 3 %: **10.47 / 10.45 s (0.2 %), 45.25 / 45.07 s (0.4 %)**, no-map repeat 0.00 % | nav_round_wide: NO planted run (its two tries hit my compile error). keeper_no_lastbit / keeper_offmap_drag: no planted run; the SAME behaviour failed before each fix: r8 (no arrival, "inf %"), r13 (59.2 %, a 1.5 s stop + side-step) | r15 | **N** (no planted run) |
| A5 last bit | Y | cw_nav_no_path (S8 boat top refused 0.0 game ms from before the query, no input, 0 m) + cw_nav_lastbit (a goal 0.43 m off the chimney, path ends 0.18 m short, walked straight, ARRIVED) | nav_lastbit_any (boat top: walked, Log x13 + Boat x152 contacts, STUCK) / nav_lastbit_off (SHORT 0.24 m) | `nav_lastbit__clean__1796313900` | Y |
| A6 engine errors | Y | cw_nav_no_engine_errors (synthetic, every navigation ERROR line + next line, to exit) | nav_query_early ("query ... before first map synchronization"), nav_leak ("RID allocations ... leaked at exit") | every clean nav run: 0 | Y |
| A7 stealth line | UNRESOLVED | (reporting field) | n/a | n/a | n/a |
| A8 side-step | Y | cw_sidestep_short: 1 real side-step, 1.52 m in 1150 ms at 1.32 m/s, the side-step lasted 1167 ms, caught P2 1.70 s later | sidestep_full: 11.32 m at 7.07 m/s `cw_nav__sidestep_full__1796313735` | r12, r16 | Y |
| A-close | **N** | the tower area pass (t_cw_* at their speeds) | | | not run (cap) |

Note on the cw_nav plants: they were proved at 21:31-21:34, before my last keeper changes (self off the map, re-route,
last bit; 21:50-21:53). The final code's clean run (r16) passes every cw_nav check; the plants were not re-run on it.

## Movement rows (every routed leg in a check)
| Leg | verdict | contacts | loose | last_bit m | picture |
|---|---|---|---|---|---|
| calib S1 + S3 x10 (r1) | 11 x ARRIVED | 0 | 0 | 0.00 | - |
| S2 leg A (P1, crouched) | ARRIVED 0.68 s | 0 | 0 | 0.00 | clear_p1_top |
| S2 leg B from A's real end | ARRIVED 4.88 s | 0 (planted 0.30: Chimney x8 at (1368.03, -106.62), 0.42-0.57 s) | 0 | 0.00 | clear_p1_top |
| S2 P2 pad round the chimney | ARRIVED 2.55 s | 0 | 0 | 0.00 | clear_p2_top |
| S2 P2 carrying TowerBox2 | ARRIVED 2.55 s, box held | 0 | 0 | 0.00 | clear_p2_top |
| S8 boat top | NO PATH (2.15 m short), 0.16-0.29 ms wall, 0 game ms | - | - | - | - |
| near edge (0.43 m off the chimney) | ARRIVED 0.97 s | 0 | 0 | 0.18 | lastbit_near_top |
| P1 to the shell stand | ARRIVED 0.90-1.00 s | 0 | 0 | 0.00 | test_cw_shell_closeup |
| P2 away from the keeper (chase) | ARRIVED 1.47-1.68 s (taken soon after) | 0 | 0 | 0.00 | cw_chase_* |
Same route as before: not comparable (the bench used the idea test's bake; the routes now come from the game's bake).

## Stealth (A7)
| Leg | stealth |
|---|---|
| every walk leg | **UNRESOLVED**: no walk (part C) was run; the bench legs run with the keeper dormant or in a declared chase. |

## Speed (only matched end points)
| What | start | end | with map | without | note |
|---|---|---|---|---|---|
| the keeper's round, K3 spawn heading K4 | K3, same phase | K4 / K1 arrival | 10.47 / 45.25 s | 10.45 / 45.07 s | r15, 2x test speed, ~33 % CPU; no-map repeat identical |
| everything else | | | | | not comparable |

## Pictures (looked at)
| File | what I saw | judged |
|---|---|---|
| `FindingNaresh/_shots/test_cw_shell_closeup.png` | from P1's standing height at the stand: the shell flat on the ground, clear of the chimney (left) and the barrel; the aim dot just above the shell (the first pick-up miss) | OK, readable |
| `appdata/playtest_b/FindingNaresh/nav/shots/cw_chase_top.png` | the keeper's trail (green) round the chimney's map hole, P2's start / keeper start crosses | OK |
| `FindingNaresh/_shots/test_cw_chase_chase_2.png` | 1.10 s: the keeper beside the chimney, P2 (blue) walking away on the right, the shell on the ground | OK |
| `FindingNaresh/_shots/test_cw_navround_nav_end.png` | (r8) the keeper standing on open ground near K4, nothing in its way: the stall was a map-edge margin, not an obstacle | led to fix 1 |
| `FindingNaresh/_shots/test_cw_navround_nav_stop.png` | (r13) the tower's slanted leg at the left edge; the keeper itself out of frame | led to fix 2 (with the touched-body log: StaticBody3D at 2.3 m up, normal +x) |
| `appdata/playtest/FindingNaresh/nav/shots/clear_p1_top.png` | leg B's route round the north of the chimney's hole, inside the map | OK |
| `appdata/playtest/FindingNaresh/nav/shots/bake_trunk_top.png` | from the PLANTED nav_no_trees run (shots are overwritten by the prove's planted runs): the map runs right over the trunk | the plant's bug, as intended |
| `FindingNaresh/_shots/test_cw_off_patch_end.png` | open ground only, neither the keeper nor P2 in frame (taken after the take) | **useless**: says nothing; the log is the evidence |
The chase CLIP (R14, the animator's look) was NOT recorded (cap). A frame log for cutting it is in place
(`cw chase: starts / ends at drawn frame`).

## Not tested, one line each
- The A-close tower area pass (cw_jump, cw_round, cw_mist, the box / L8 / L9 scenes): the keeper's steering changed
  inside the patch, so cw_round's sight / ramp funnel / speed / corner checks are the most at risk. **Run next.**
- The chase clip (R14).
- nav_round_wide, keeper_no_lastbit, keeper_offmap_drag: no planted run.
- The cw_nav plants on the final keeper code (proved on the code before the last three keeper fixes).
- nav_cases.json's frozen S2 shell stand: the old nav_s2 case may fail its frozen check now that TowerShell4 moved
  (not run).
- The 9 / 8 `p_elem->_root` (self_list.h) teardown errors: seen twice at a scenario's end (nav_clear r4; the
  keeper_no_offpatch planted run), not reproduced or explained.
- Frame-rate: no frame-rate check ran.

## Changes from the spec, and why
- The keeper's steering got three rules the spec did not name, each found by cw_keeper_round_time and measured:
  (1) the route used up -> the last bit straight (K4 sits 0.6 m inside the patch's edge margin: the agent held 0.54 m
  short forever); (2) the keeper itself > 1 m off its map -> its ordinary steering (K3 / K4 lie past the 52 m patch's
  edge; the agent dragged it sideways into the tower's slanted leg: a 1.5 s stop + side-step); (3) back on the map ->
  a new route (the old one began behind it: it walked 5 m back). All three are the U4 rule ("off the mapped ground ->
  the ordinary pursuit") applied to the keeper's own position and to the margin.
- cw_items_clear -> cw_shells_clear: shells only (the review's A1 SIMPLIFY).
- The shell check needed `piece_foot`: the lying logs' `size` lists their length as z, but the length runs along
  their own y (rolled cylinders); the game's push-out and the check now read it by its real axis.
- cw_keeper_off_patch and the scene-exit release are new checks (the review's A4 row asked for both).
- The routed pad helper calls `p2_pad()` itself (the stick moves only a PAD player).

## Game bugs seen
- Fixed (game, mine): the three keeper steering stalls above (r8 picture `test_cw_navround_nav_end.png`, r13
  picture `test_cw_navround_nav_stop.png` + "[test] cw navround nav: the keeper stopped on its leg at [1393.9, 27.0,
  -81.9] (7.5 s): touching @StaticBody3D@2997 ... normal [1.0, 0.0, -0.2]").
- Fixed (game, A1): TowerShell1 0 m from a Log after the first push-out (the log footprint).
- Seen, not fixed: `p_elem->_root` engine errors at two scenario ends (above).

## Mistake-log entries written (notes/ROUGH_NOTES.md, 2026-12-03 builder 3)
A0 was the test; P2's pad walk without a PAD device; the side-step window from a constant my change altered; the
last-bit search on a freed map; CLEAN= needs the `__clean__` name; the `p_elem` errors; a lying log measured
crosswise by the code and its check; a check that copies a walk's action must copy its timing; NO_CHECK=1 after an
edit (two idle games); the keeper's round 59 % late (the patch's edge).
**Ledger:** notes/CHANGE_LEDGER.md "2026-12-03 Adoption part A (GAME + test code)".

## Commits for main (pure tool bug fixes)
None separate. `prove_cw.py` only gained rows (part of this part's commit).
