# Task: write the build plan (spec) for puzzle #7, the coast watchtower

You are a fresh Claude planner. You write ONE spec file; you build nothing, run no game, edit no game or test code.
GPT Astra 6.2 will review your spec, then a fresh Claude builder builds exactly what it says.

## Read first (absolute paths; the copy is `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev`, branch `g16`)
1. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\CLAUDE.md` (the user's rules; obey them).
2. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\design\PUZZLE_CHANGES.md` section **"## 7. The coast watchtower"**
   to the end of the file: what was seen, the 10/10, the repeats, S1-S7, Q1-Q10, Rounds 1-4. **This is the agreed
   design. Where rounds disagree, the later round wins** (S2 is dropped; Q1 = B + leaving before the pin brings the
   keeper to the van; Q4 = one beach, pin near the lighthouse; the role table in Round 3; no look pictures).
3. The built version: `FindingNaresh\scripts\world\CoastWatch.gd`, where it is placed in
   `FindingNaresh\scripts\world\LevelBuilder.gd` (search `CoastWatch.new`), `FindingNaresh\scripts\creatures\Creature.gd`,
   `Hearing.gd`, `Taken.gd`, `FindingNaresh\scripts\items\CardboardBox.gd`, `Carryable.gd`, the throw code in
   `FindingNaresh\scripts\player\PlayerRig.gd`, `FindingNaresh\scripts\map\MapState.gd` (`add_stamp`), the story
   steps `to_tower`, `tower`, `stamp_beach`, `to_beach` and `_stamp_near` in `FindingNaresh\scripts\story\Story.gd`,
   the Puzzles / story jumps for the tower in `FindingNaresh\scripts\dev\DevMenu.gd`, the ghat's heat rule (the
   creature that has seen the van heats it and leaks fuel until it loses interest: find it from
   `design/PUZZLE_CHANGES.md` §6 and the ghat code it names), and `t_tower` in `FindingNaresh\scripts\dev\PlayTest.gd`.
4. The test method: `notes\TESTING_METHOD.md` sections "v7" and "v8" (planted bugs via `core/Plant.gd`, the manifest,
   verdicts, a step's test speed 1 or 2, drives always 1x, creature call, stuck = no progress, step limits = 3x the
   measured time), and one existing walk to copy its shape: `tools\live\make_ghat.py` + `tools\live\ghat.json`.
5. `design\CREATURES.md` (sight / hearing numbers, taken = wake 150-400 m away, grace).
6. The last 30 entries of the "Assumed -> reality -> fix" section of `notes\ROUGH_NOTES.md`.
Skills to load by name first: game-dev, testing-and-verification, first-principles-solving.

## What the spec must contain (write `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\watchtower\spec.md`)
1. **Layers, in build order, each one job that ends in its own tests** (e.g. L0 the menu-jump fix; L1 the place:
   van stop, dunes hiding the sea, the hiding spots; L2 the keeper's round; L3 boxes + the pile; L4 map drop when
   taken; L5 the ramp creak, gulls, shell; L6 box-your-partner (S1); L7 leaving before the pin -> keeper to the van;
   L8 the pin near the lighthouse + map zoom if missing + keeper walks off after it; L9 sound, mist, beams, Naresh's
   note; L10 the walk + recording). Reorder if you find a better order; say why.
2. **For each layer:** exactly what the player sees and does; the behaviour in plain rules; every number with where
   it comes from (MEASURED in the code / world, CHOSEN with a reason, or TO MEASURE by the builder with how). Key
   numbers: the keeper's walk speed, corner stop time and head sweep, its view while walking ("never looks back"),
   the time it is out of sight of the ramp vs the ramp climb time (must leave a margin), hiding-spot spacing and the
   first spot's distance from arrival, the pin's allowed distance from the lighthouse (readable on the paper map:
   measure the map's metres per pixel), the creak's hearing range, the gulls' trigger distance, the van stop distance.
3. **Edge cases with the rule for each:** one player taken on the ramp with the map; both taken; a box left on the
   ramp; the keeper going for the van while someone places the pin; a pin placed then the van started; quitting /
   loading mid-puzzle (back at the road); the player who never picks up a box; Naresh absent (way out: he is not with
   you yet: check).
4. **Checks:** every rule above gets a named check AND a planted bug (name in `core/Plant.gd`) the check must fail on;
   include the eight issues seen in the look (PUZZLE_CHANGES §7 "What I saw"), the jump placement first. Mark which
   checks run in scenarios (2x where safe) and which in the walk.
5. **The walk:** steps with expected outcomes, both players on foot with real inputs (keyboard P1, pad P2), the speed
   per step from §7 Round 2's table, what each step's save point holds, and the recording plan.
6. **What could break elsewhere** (for `notes/CHANGE_LEDGER.md`): the D13 drive test (J1 to the tower), `t_tower`,
   the story steps after the tower, the nav, other creatures.
7. **Budget:** the builder's estimated hours per layer and game minutes per test run.
8. **Open questions** for the user, each with your pick (plain words), kept to real choices only.

## Rules
- Plain, short sentences. The builder adds no ideas of its own, so be exact.
- Fit the world, realistic, lived in (no rows, half-sunk rocks), built for humans (visible, reachable, nothing floating).
- Write only `dev\notes\watchtower\spec.md` (and nothing else). Commit it on `g16` (git add by name, the attribution
  line `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`); do not push, do not merge.
- Budget: about 45 minutes. If something blocks you, write it in the spec's "Open questions" and finish.

## Report (your last message, short)
The spec's path, the layer list (one line each), the numbers still marked TO MEASURE, the open questions, and the
commit id.
