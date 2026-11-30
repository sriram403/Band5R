# v8 build: the brief for the two blind specs (2026-12-01)

You write an IMPLEMENTATION SPEC (a plan in a file), not code. You do not edit any game or tool file and you do not
run the game. Another model writes its own spec from this same brief at the same time; do NOT read
`spec_claude.md` / `spec_gpt.md` other than your own. A fresh Claude builder will build exactly what the merged spec
says, so be concrete: file, function, what changes, why.

## What is decided (the user, 2026-12-01): do not re-argue it, make it buildable

Read `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\TESTING_METHOD.md`, section "v8" (end of file). In short:
1. **Movers report progress.** Every 0.1 s each mover (player P1 / P2, Naresh, the van, the creature) reports its
   distance to its CURRENT goal, what it is touching, and whether a path to the goal exists. No closer for ~2 s ->
   FAIL at once naming the blocker ("P1 stuck on: van's back wheel"), plus a screenshot of that moment from an angle
   that shows it, which the AI looks at FIRST (reports only support the picture). Standing still only where the step
   allows. Step time limits stay only as a safety net = 3x the time MEASURED on the first clean run, never guessed.
2. **A speed dial per step:** movers (walk, drive, creature move, Naresh) 2x; clocks (fuel, breath, storm,
   `Hearing.gd`, puzzle timers) stay normal. A speed-sensitive step (a van jump, the storm) is written 1x in the walk
   when the puzzle is built / tuned. Self-tuning backup: a step that FAILS at 2x is replayed at 1x from its save point:
   passes -> a speed-made fake, that step is marked 1x for good; fails -> a real bug.
3. No video shortening. Sped-up videos are fine.
4. **Creature call:** in a test that isn't about HOW the creature finds the players, it starts near them.

## Code to read (in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev`, branch `v8`, same as main `cfc2ce1`)

- `FindingNaresh/scripts/dev/LiveControl.gd`: the watched run. `_run_walk` (step loop, save points, `max` per step,
  default 300 s), `_watcher` (every 0.1 s: watches, van stuck 5 s with throttle down, Naresh still 6 s, give-up lines,
  taken), `_end_walk` (failure picture `walk_fail`, `end.json`, `last_fail`), `_do` (walk / drive / job commands).
- `FindingNaresh/scripts/dev/PlayTest.gd`: `walk_to` (~8131), `pad_walk_to` (~11273), `drive_until` (~8323),
  `naresh_job` (~9369), `shot` (~500), `van_stuck_report` (~4526), `wait` / `clk` / `el_ms` / `gms`.
- Movers: `scripts/player/PlayerRig.gd` (CharacterBody3D, `_plan_vel`, `move_and_slide`, slide collisions),
  `scripts/naresh/Naresh.gd`, `scripts/creatures/Creature.gd` (`SPEED` per state, `goal_now`), `scripts/vehicle/Camper.gd`
  (RigidBody van), `scripts/world/Ghat.gd` (the #6 puzzle drives Problem the creature: its own speeds / waypoints).
- Clocks to keep at 1x: find every one (fuel, breath, storm, `Hearing.gd`, the ghat's timers, anything reading
  `Time.get_ticks_msec` / `PlayTest.gms`) and say how the dial leaves them alone.
- Resume / gate: `scripts/dev/ResumeV1.gd`, `scripts/dev/GateObs.gd`, `tools/live.py`, `tools/play_walk.sh`,
  `tools/method/autoq.py`, `tools/method/walkgate.py`. A save point must restore SAME; adding a dial must not break that.
- Walks are made by `tools/live/make_<walk>.py` -> `tools/live/<walk>.json` (the ghat walk is the main one).
- Planted bugs: `scripts/core/Plant.gd`, `python tools/method/prove_ghat.py`. Change ledger `notes/CHANGE_LEDGER.md`.
- Rules for testing: `CLAUDE.md` of this project and `notes/ROUGH_NOTES.md` "Assumed -> reality -> fix" (last ~40 entries).

## Your spec must answer (numbered, each with file / function and a reason)

1. Per mover: what its "goal" is at each moment and where that comes from (the PlayTest helper's target, Naresh's
   go point / leader, `drive_until`'s stop point, the creature's `goal_now`); what when it has no goal (not judged).
2. "What it touches": how to name the blocker in words a person reads ("van's back wheel", "rock_12"), from the slide
   collisions / the van's contacts.
3. "Path exists": the game has NO navmesh. Say what is honest (e.g. a shape cast along the straight line, or the
   helper's own route) or say plainly it can't be done cheaply and drop it, with why.
4. Where the 0.1 s reports go (a file per run beside `walk.log`? fields?), the stuck rule (distance, ~2 s, the
   tolerance so a mover walking AROUND an obstacle on purpose isn't stuck), the allow-list names per step.
5. The stuck screenshot: which camera, which angle (side-on to the mover and its blocker, from where a person would
   stand), file name, and that the FAIL line and `end.json` name the picture path.
6. Step limits: where the first clean run's measured step times are stored, how 3x is applied, what happens to steps
   with no measurement yet (keep today's `max`?).
7. The speed dial: exactly how each mover goes 2x without changing any clock or what the game hears (a 2x walk must
   not count as running to `Hearing.gd`, footsteps, the creature's senses). The van: how (target speed, engine force,
   or not at all at first?) and the physics risk. Where the per-step `speed` field lives in the walk JSON, the
   default, and that at dial 1 the game is byte-for-byte the same as today (no change for real players).
8. The 2x -> 1x replay: which tool does it (`play_walk.sh` / `live.py` / autoq), from which save point, and where
   "marked 1x for good" is written so the next run and `make_<walk>.py` keep it. How it fits resume / the gate.
9. The creature call: the command, where it places the creature (distance, out of the players' view, on the
   ground), which walks may use it, and how it stays out of tests that ARE about finding the players.
10. For EACH piece: its quick check and a planted control that must FAIL with the plant and PASS clean
    (e.g. a plant that parks a rock in P1's path -> FAIL names the rock; a plant that ticks fuel by the dial -> a
    clock check fails). Name the plant, the check, where it goes in the manifest.
11. The cost: one build + ONE check round only (the user's usage is scarce). Estimate game minutes for the check
    round. Order the build so the cheapest, most certain pieces land first. Mark anything you'd cut.
12. Risks and open questions for the user, as A / B with your pick.

## Output

Write `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\v8\spec_<you>.md` (`spec_claude.md` or `spec_gpt.md`),
under ~250 lines, plain words, numbered as above. Then reply with one line: the path and your top 3 risks.
