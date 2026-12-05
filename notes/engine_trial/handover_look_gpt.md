# G0 handover review — UE thinner

The UE builder would have to look up how to reopen the editor and repair two commands during the timed edit. Both handovers also miss a limit on proving a second plant for an existing case. Line numbers below refer to each yard's HANDOVER.md. Commands were checked against source without launching either engine.

| Spec §5 item | Godot | UE |
|---|---|---|
| Open / build / run | Present · L3, 8–13, 18–22. Fresh process, no compile, watched C2 run. | Thin · L10–14, 20–22. Build and clean C2 are exact. Editor reopen is missing, planted run abbreviated, recording command fails PowerShell parsing. |
| File list | Present · L27–44 map world, actors, cases and records. | Present · L24–41 map the same parts to C++ functions and config. |
| Add a case step | Present · L47–50 cover phase, movement, inputs and declared setup. | Thin · L44 covers phase, movement and step advance. It omits where to declare setup. |
| Add a check | Present · L51–54 give event, judge rule and fixtures. Fixture command uses the wrong slash for Git Bash. | Present · L45 gives event, judge rule and fixtures. Its relative command assumes the shared trial root. |
| Add a plant | Thin · L55–56 give the switch and proof entry. | Thin · L46 gives the same. Both omit how to preserve an existing plant's proof. |
| Tuning values | Present · L58–65 give values, units and script locations. | Present · L48–54 give values, units, functions and rebuild cost. |
| Known traps | Present · L68–87 cover focus, stale runs and timing. | Present · L57–71 cover the locked DLL, focus, input limits and recording. |

**MUST edits** (exact replacement or addition)

- **UE, after L11** — Open the editor again after the build with `powershell -NoProfile -ExecutionPolicy Bypass -File "$ET\tools\ue.ps1" editor`.
- **UE, L13** — `powershell -NoProfile -ExecutionPolicy Bypass -File "$ET\tools\ue.ps1" run C2 -Plant box_off_map -GameArgs "-variant=1"`
- **UE, L22** — `powershell -NoProfile -ExecutionPolicy Bypass -File "$ET\tools\ue_record.ps1" -Case C1a -GameArgs "-t0=0" -Out results\ue\video\x.mp4`
- **UE, L44–45** — Declare positions set by code in `Yard.cpp` → `Meta()` (L221). Run fixtures with `python "$ET\judge\test_fixtures.py"`.
- **Godot, L54** — From the shared trial root in Git Bash, run `python judge/test_fixtures.py`.
- **Both, after the plant instructions** — For a second plant on the same case, insert its entry before the original in `PLANTS` so `CASE_PLANT` still selects the original. From the shared trial root, run `python judge/prove.py --clean CLEAN_DIR --planted NEW_PLANT_DIR` with the actual run folders for the new proof. Use explicit clean and original-plant folders for the original proof too, because automatic discovery groups other plant labels with clean runs (`prove.py` L31, `newest_runs`).
