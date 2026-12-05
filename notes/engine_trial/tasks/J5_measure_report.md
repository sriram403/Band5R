# Job J5: measure + the report (a fresh Claude builder)

## Read-only / do-not-touch (read this first)
- Work in the trial folder `D:\mine\Agentics\T3_Code_Works\FindingNaresh\engine_trial\` on branch **`master`** (its own
  git; `git add` by name; messages end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`) and the UE
  project `Z:\FindingNaresh_engine_trial\ue_yard` on `master`. The edit branches `edit_godot` / `edit_ue` (both gits)
  are EVIDENCE: read them with `git show` / `git log` only; never switch to, change or merge them.
- Change nothing in `...\FindingNaresh\main` or `\dev` (read freely). Install nothing; nothing on C:
  (`tools\c_watch.ps1`). UE only through `tools\ue.ps1`, Godot only through `tools\godot.sh`. Every window behind
  the user's windows, never taking the keyboard. The user sometimes opens a game window to watch: a focus failure
  right after that is the user's look -> rerun once, note it, no fix. Watch every run (`judge\watch.py`). Python
  heredocs and `sed -i` are blocked (both earlier builders slipped once: don't). Start no other agent.
- Skills to load first, by name: testing-and-verification, game-dev, first-principles-solving, project-memory.

## Read first
1. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\engine_trial\spec.md`: section 6 (J5 row), section 7 (the
   report), the REVIEW AMENDMENTS (M5 = the decision rule, frozen), the J1 RULINGS at the end; `review_gpt.md`.
2. Results: `results\ue_yard_j1.md`, `results\ue_clock.md`, `results\godot_clock.md` (+ J2's report facts in
   `godot_yard\HANDOVER.md`), `LEDGER.md`, both HANDOVERs, `results\ue_preflight.md`.
3. The edit records (on the branches): `git show edit_godot:results/godot_edit_clock.md`,
   `git show edit_ue:results/ue_edit_clock.md`; the change itself `engine_trial\edit\change_C5_held_gate.md`.

## The job (in this order; cap **36 builder min**)
1. **Judge, two rulings / fixes** (each with a fixture that fails on the old behaviour; all fixtures stay OK):
   (a) the C4 input level "viewport" (UE, real device ids) is accepted as device (J1 RULINGS); rerun UE C4 clean + the
   `p2_reads_p1` plant -> prove. (b) `c3.still` must see >= 1 heartbeat inside the hold (J2 found it passed with
   nothing to check); rerun C3 clean (+ `--fresh` reference as each HANDOVER says) and the `save_drops_holder` plant in
   BOTH engines -> prove.
2. **C4 co-op basics, both engines back to back** (UE editor closed, nothing else of ours running, CPU load noted with
   `tools\cpu_sampler.ps1`): frame times (median / worst 1 %) and memory (private bytes and working set) at 1920x1080
   split screen; then two instances of the same engine at once behind the user's windows (yes / no + numbers). Report
   each renderer's defaults, internal resolution and quality settings as they are (no tuning).
3. **The report** `engine_trial\report\report.md`, plain words, section 7's order (1-8), pictures and videos linked by
   path. The edit (section 7.2) per engine: total minutes, split, retries (and who caused them: Godot's 2 were the
   user opening the window to watch), help, cold open, the three warm samples and their median, where the tuning value
   lives. Build cost incl. builder 1's 14 min on UE and setup minutes. Apply **M5 exactly** (state each tolerance and
   denominator before comparing; proved behaviour is the gate; mixed / tie -> name the one deciding test). Name the
   doubts: one edit sample per engine, different builders, the UE tuning value in an .ini vs Godot in a script
   constant (both are each engine's normal place), UE's ~30 s game start inside every warm sample.
4. Commit; LEDGER row (start / end / minutes).

## Report (last message)
The report path; the M5 verdict in two lines; per item above done / UNTESTED; reruns and why; C: free start / end.
