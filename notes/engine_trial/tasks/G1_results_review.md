# G1: review the engine trial's results (GPT Astra 6.2 high, a reviewer; ~20-30 min)

## Read-only / do-not-read (first)
- You REVIEW only: write only your output file below; build nothing, run no game or editor, change no other file,
  switch no git branch (read branches with `git show <branch>:<path>` / `git log <branch>`).
- Skills to load first, by name: testing-and-verification, two-model-research, first-principles-solving.

## What happened
Godot vs Unreal 5.8 head-to-head on the same neutral yard, same rules, one judge; then the same sealed small puzzle
change ("C5 the held gate") built by a fresh Claude in each engine, timed. The report says **Godot** under the frozen
decision rule (M5). Your job: is that verdict earned by the evidence, and is the comparison fair?

## Read
1. Spec + your earlier review: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\engine_trial\spec.md` (esp.
   section 7, REVIEW AMENDMENTS M1-M5, J0 TABLE FIXES, J1 RULINGS), `review_gpt.md`, `handover_look_gpt.md`.
2. The report: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\engine_trial\report\report.md` and
   `results\j5_measure.md`.
3. Evidence (trial folder `D:\mine\Agentics\T3_Code_Works\FindingNaresh\engine_trial\`): `results\ue_yard_j1.md`,
   `results\ue_clock.md`, `results\godot_clock.md`, `LEDGER.md`, `results\ue\` + `results\godot\` (verdict.json,
   proof.json, plan.png, shots, video frame grids), `judge\` (rules, fixtures, prove.py and its git history),
   both HANDOVERs (`godot_yard\HANDOVER.md`, `Z:\FindingNaresh_engine_trial\ue_yard\HANDOVER.md`), both yards' code,
   the edit: `edit\change_C5_held_gate.md`, `edit\edit_*_task.md`, branches `edit_godot` / `edit_ue` (both gits;
   `results/godot_edit_clock.md`, `results/ue_edit_clock.md`).

## Output: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\engine_trial\results_review_gpt.md`
- Per report row (the five cases, the edit, co-op basics, build cost): KEEP / DOUBT, with the evidence line.
- Fairness: same rules, same judge, equal time and help, sealing held (did either edit builder see the other's work?),
  judge changes during the trial (each fix fair to both?), the C4 viewport ruling, perf not like for like (UE without
  Lumen / virtual shadows), the tuning value in an .ini vs a script constant.
- M5 applied correctly? (tolerances and denominator stated before comparing; the 27.6 % vs 25 % edit lead; the warm
  replay gap; the named deciding test).
- MUST (changes the verdict or makes it unsupported) / SHOULD / NIT, each one line.
- Under 1.5 pages. Last message: the verdict (supported / supported with caveats / not supported) + the MUST list.
