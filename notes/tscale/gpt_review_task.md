# GPT review: the test speed (one check round, 2026-12-01)

You are the reviewer (GPT plans and audits; you write NO game code and NO test code, and you don't run the game).
Load the skills testing-and-verification and game-dev by name first.
Work in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev` (branch `tscale`). Do not edit anything except your report.
DO-NOT-READ: `notes/speed_research/trial3_blind/`, `extras/referee/`.

## What was decided (the user, 2026-12-01: A)
Tests shrink every wait and speed every mover by ONE factor k, so the proportions hold (cooling 10 s -> 5 s means a
5 s walk back -> 2.5 s). Done with ONE switch, `Engine.time_scale = k`, with the physics ticking k times as often so
every step is still 1/60 game s. Driving steps and vehicle-handling tuning stay 1x; the user play-tests in real time
for the fine bugs. Dev build only.

## What was built (read `git diff main..tscale`)
- `scripts/core/GameClock.gd`: the game's own clock (sum of physics steps, ticked in `Boot._physics_process`, stops
  when paused). Game timers that read the PC clock now read it: `Hearing.emit` (KEEP_MS), `Camper._blow_cap` (3 s),
  `Naresh` "Excuse me!" (5 s), `Carryable._on_hit` (150 ms), `BarnMaze.curtain_thin`. The resume system's stamp ages
  follow (`ResumeV1._now`, its hearing restore, `GateObs` meta `stamp_ms`, `walkgate._stamp_now`, `LiveControl`).
  Left on the PC clock on purpose (look only, or test-only): flicker / wobble / windsocks / nav flicker / engine
  audio / boat, Naresh's speech log `t`, `VanAttack.last_honk_ms`, `StormFront.last_flash_ms`, the `free_coolant` plant.
- `GymBuilder` gym `ghat`: the world's real ground, forest seed, river, the real ghat road (same points, pins,
  grade) and the real `Ghat` node, at the world's coordinates; nothing else. The van parks at road sample 290.
- `PlayTest`: `_ts_set(k)`, `gwait`, five `ts_` scenarios (clocks, parked, holds, spring, round), each logging one
  `TSCALE <name> {json}` line of game-time measures.
- `tools/method/tscale_diff.py` (comparer with tolerances, `--check` self-test), `tools/method/tscale_run.sh`.
- Plants (`scripts/core/Plant.gd` header): pc_clock, walk_frames, stop_frames, frame_push, hold_frames.

## Results so far (logs in `notes/tscale/`)
- clean 1x vs 2x with k/60 s physics steps: 4 / 5 SAME; ts_parked DIFFERENT (a jug dropped on the 9 % grade still
  jitters 0.4 m/s at 2x). `clean_1x.out`, `clean_2x.out`, `big_2x.out`.
- 1x vs 2x with 1/60 s steps (now the default): 5 / 5 SAME, no extra wall time measured. `same_2x.out`.
- Plant proofs: `proof_<plant>.txt` (each must be DIFFERENT on its own scenario).

## Your job: find what is wrong or missing. Be strict; cite file:line for every point.
1. Any game timer or counter still on the PC clock, on render frames, or on a per-tick amount that should be per
   second, that would act differently at k = 2 or 3 (search the whole `scripts/` tree, not only the files above).
   For each: does it matter for a test step (yes / no, why)?
2. Anything in `Engine.time_scale` + raised `physics_ticks_per_second` that Godot 4.7 does NOT scale the way this
   assumes (Timers, SceneTreeTimer, Tweens, AnimationPlayer, particles, audio, `_process` vs `_physics_process`,
   `max_physics_steps_per_frame`, physics interpolation). Say which ones the game uses.
3. The five checks: is each one able to catch the risk it is named for? A risk with NO check (name the top 3 by how
   likely they are to break a ghat walk step at 2x)? Are any tolerances in `tscale_diff.py` too loose to see a real
   difference, or too tight for honest frame jitter?
4. The GameClock change to the resume system: can an old qualified point (stamps on the PC clock) be resumed by the
   new code and silently mis-aged? Is the fallback in `walkgate._stamp_now` safe?
5. The gym's realism: anything the real ghat walk has that the gym lacks and that could hide a 2x difference?

## Report
Write `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\tscale\gpt_review.md` (under ~80 lines, plain words):
numbered findings, each with severity (must fix / should fix / note), file:line, why, and the smallest fix in words.
Then reply with one line: the report path and the count of must-fix findings.
