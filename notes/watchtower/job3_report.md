# Build job 3 (job 2's open items, L6, L8, L9, L10, edges): the builders' report

First builder: started 2026-12-01 18:01, stopped by the user after step 0 (committed `5048c78`).
Second builder (fresh Claude, this report's main part): started 21:51. Branch `g16` in `dev`. IN PROGRESS.

## Running tally (game minutes = each run's own "time <scenario> X s" line; lane a / b)
| When | Who | What | Game min | Total (2nd builder) |
|---|---|---|---|---|
| 18:02-18:16 | 1st | 0a the 6 L4 plants (lane b), 0c/0d clean cw_partner + cw_boxes, box_head_out, ramp_slow | ~13 | - |
| 21:52-22:09 | 2nd | L6: 5 clean `cw_sounds_ramp` runs (fix rounds) | 10.1 | 10.1 |
| 22:09-22:13 | 2nd | `cw_round` clean again after the creature changes (lane a) | 5.6 | 15.7 |
| 22:09-22:25 | 2nd | L6 plants, 14 rows (lane b; 2 rows cut short when I stopped the runner, rerun) | ~13.1 | 28.8 |

## 0. Job 2's open items
- **0a, 0c, 0d: done by the first builder** (`5048c78`): L4 plants 6 / 6 PROVED; the head above the box fixed
  (`cw_box_head_hidden` + `box_head_out` PROVED); the carried box in the keeper's hands (picture check).
- **0b `cw_ramp_window`: UNCERTIFIED, needs the user's OK.** The one climb-side try, `ramp_slow` (the ramp at a
  crouch's pace, 2.1 m/s), ran (first builder, 18:16): climb 18.9 s, window 67.25 s, need 22.7 s: still PASS, so
  NOT PROVED. From the round's front half the ramp's own slab hides a climber; nothing realistic shortens the window
  below ~55 s. The check is arithmetic on a measured window; it has never been seen failing on a real bug.

## L6, the creak, the gulls, the shell
(see `notes/CHANGE_LEDGER.md`, "build job 3 (second builder)")
- Kept from the stopped builder's diff: all of it (Plant names, `Creature.EVENT_STEP / EVENT_CAP`,
  `Carryable._shell_hit`, `PlayerRig` ramp_slow, the CoastWatch creak / gulls code, `t_cw_sounds_ramp`, the
  prove rows). Dropped nothing; fixed its misplaced L7 doc comment and its test slips (below).
- Bugs found and fixed: the keeper walked under the deck / ramp to the ramp's foot and stuck; at the ramp's entry
  it stood still for ever; a thrown thing hit its own thrower; a shell flew parallel to the crosshair (missed a
  partner 3 m off); a shell clicked while picked up; shells rolled / crept on the slopes (now set out frozen).
- Test slips fixed: P2 placed by the gulls flushed them during the creak check; P1 placed before the crouch took
  ("crouch far" flushed); the shell put inside the B3 cover (no pick-up); shell hits counted from before the throw.
