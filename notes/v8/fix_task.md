# v8 fix round (Claude builder, 2026-12-01, the user's pick A): five audit items + one game bug, then stop

AUDITED: D:/mine/Agentics/T3_Code_Works/FindingNaresh/dev/notes/v8/audit_gpt_of_result.md
Same rules as `build_task.md` (read its Rules section again; one build + one check round; watch every run; don't end
a turn while a game runs: wait with one blocking until-loop; `git add` by name; never merge / push / touch main).
**Budget: 18 game minutes.** Keep `notes/v8/meter.log`.

## Fix exactly these (GPT's numbering in `audit_gpt_of_result.md`; the user picked these five, the rest are parked)
1. **#3 the stuck rule can be fooled** (MoverWatch ~145-191): pacing out and back, tiny forward nudges and a target
   shifting inside the arrival margin must not reset the 2 s window. Net displacement over the window decides, with
   a bound on resets. Controls: a stationary mover with a shifting target and pacing at a wall must FAIL; a real slow
   detour (the slope one that made you add change 5) must PASS. Re-prove v8/creature after it.
2. **#4 far creatures ignored** (MoverWatch ~49-56): watch every creature with an active goal again, wherever it is;
   a creature far from the players that gets stuck is REPORTED (named, with its picture) but, when the walk is not
   about it, reported as "elsewhere in the world" rather than failing the step (the walk goes on). The village
   creature's stuck (below) must show up that way in a run before the fix.
3. **#7 autoq compares two forms of the same walk** (autoq.py ~168-170, ~232-237): resolve the per-step speed the
   same way at both reads. Control: an unchanged walk with inherited speeds qualifies; a real speed change on an
   earlier step is refused.
4. **#9 deadlines under load** (LiveControl ~1007-1049, ~1084, ~1294-1308): start the step's timer before its needs
   wait and count that wait in the step's time; expect deadlines on game time (keep the unmeasured-max fallback and
   the wall watchdog). Control: a busy-PC simulation (a few s of wall stall) doesn't fail a step whose game time is
   fine.
5. **#11 driving inputs at 2x** (steptimes.py ~110-128, LiveControl ~129-144, ~270-275): one shared rule for both
   checks: any seated throttle / steer / brake input, short taps included, at 2x is refused; an on-foot step at 2x
   still passes. Controls for each.
6. **Game bug (the user's rule: fix what you see, every issue gets its own check):** VillageCreature2's patrol leg
   (14,26) -> (6,4) (relative to the village centre) runs straight through the net shed and its fish crates
   (`FishingVillage._creatures`): route it round the shed's land side, e.g. via (4,18), keeping it looking natural.
   New check: no creature's patrol leg in the world crosses a building or solid prop (a ray / shape cast along each
   leg at knee and chest height, the ground excluded), with a plant `shed_patrol` (the old route) that must FAIL it.
   Ledger entry.

## Then
- Re-qualify ghat point 14 (needs a fresh DONE 2x play walk + two SAME resumes) if the budget allows; else say so.
- Re-run `tools/method/tscale_run.sh` (clean) once at the end: 5 / 5 SAME.

## Report
Append a section "Fix round" to `notes/v8/build_result.md` (under ~40 lines, plain): each of the six: FIXED + proof
run / picture, or INCOMPLETE and why; point 14; the tscale re-run; the meter total. Reply with one line: commit hash,
fixed / 6, point 14 status.
