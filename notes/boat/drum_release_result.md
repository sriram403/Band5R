# #11 fuel drum release, 12 Dec 2026

The first heave exposes the blue drum. The old boat logic pinned it every frame without a holder until heave three. Both E and G left it suspended. The drum now starts pinned as before, and pickup lets normal gravity keep working. The story still requires the third heave and fuel.

- [Before, actual controls](../../appdata/playtest/FindingNaresh/live/points/drumrelease_20261212_121559_8612/game.log) after heave one. Drop stayed at y -0.2213 and throw at -0.2049 with freeze true. The OBS samples 1.5 seconds apart match exactly. This was an observation run, with only the heave count asserted at the end.
- [Clean checks](../../appdata/method/prove_boat11/boat11_world__clean__1797058032.log) passed 8/8. Drop fell 0.67 m, throw fell 0.61 m and went 1.66 m forward. Both settled within 1 cm of ground height to displayed precision.
- [Old lock planted](../../appdata/method/prove_boat11/boat11_world__b11_freeze_release__1797058060.log) caught both failures with 0.67 and 0.69 m gaps, no other failures. Re-run from boat with `python tools/method/prove_boat11.py b11_freeze_release`. The isolated checks set up a lifted drum over open sand and use real release keys.
- [Boat mechanics](../../appdata/videos/drum_mech.log) passed 9/9, including the three heaves, roll, slipway, 34.2 L at the van and the storm. No script errors.
- An initial test turn was too sharp, so the player let go automatically. A slower turn confirmed manual E and G both failed before the fix. The first fixed run landed both, then the player got stuck going around the pry beam and mooring post. The retry aims inland. No game changes for navigation.
- The user waived further recording and frame inspection while the two final checks were running. Original videos untouched.

## Files to include

- FindingNaresh/scripts/world/BessiTasks.gd (only the repeated lock)
- FindingNaresh/scripts/core/Plant.gd (name and description)
- FindingNaresh/scripts/dev/PlayTest.gd (two checks at the end of boat11_world)
- tools/method/prove_boat11.py (one proof row)
- notes/boat/drum_release_result.md (this report)

Temporary walks and evidence stay in ignored appdata. No edits to shared carry logic, drum physics, story flags or the original walk. Parent handles ledger, handoff, merge and push.

## Final player inputs

[First heave, E drop, E pickup, G throw, G roll](../../appdata/playtest/FindingNaresh/live/points/drumland_20261212_122146_14888/game.log) passed 5/5 in 66 game seconds. Drop fell 0.93 m. Throw rose 0.17 m, then landed 1.78 m ahead and rolled over 14 m on G. No freeze, 628 inputs and none lost.

[Original route with a separate walk name](../../appdata/playtest_b/FindingNaresh/live/points/drumroute_20261212_122213_9604/game.log) passed steps 1-5. The post-heave drop and both rolls worked. The second roll registered one collision and stopped 3.48 m from the filler, failing step 6. No step 7 in this run. Stopped automatic replay per request to return promptly. No route tuning. The isolated ramp, fuel and storm checks passed. Both final walks logged the known small palm roller warning and finished roller placement. The already-running early-release take finished automatically, with no further frame review.
