# Estuary bridge, local g22

GPT-6.3 Astra implemented the landing, boat, rope, orders and checks.
Both gates all A. See TEST_PUZZLES.md 14 for the local controls.

## Checks and limits

- Dec 20 appdata/bridge14/clean20.log. 25 passes, zero failures across
  estuary_rules, salt_rules and estuary_approach at normal speed, headless.
  The first uses staged angles, commands, hand input to the wheel and a
  JSON round trip through SaveGame.collect and apply in the same world.
  It covers jam, retry, manual takeover, tide, catch, replay and saved
  parking. Separate process reload and a full solo run remain unverified.
- salt_rules checks the pursuit objective on the salt exit. The approach
  stages the van on the previously verified clear road near z -1250 and
  drives 220 m in 27 s. It does not drive the entire #13 puzzle in one take.
- Dec 19 appdata/bridge14/estuary_rules.log. Four faults planted together.
  estuary_order exposed the useless catch order, estuary_rail blocked the
  landing, estuary_chain reported a taut release and broke the two pending
  order checks, estuary_catch let the parked wheel drift. Six failures.
- Dec 19 estuary_exit.log. Staged locked bridge, walked to both doors,
  boarded Naresh and crossed. No failed assertions. First recording caught
  the wrong bank opening. Fresh static recheck approved the two review fixes.
- No online or full-game run. Original swing scenario remains accessible
  with --legacy-swing. No game push, merge or cleanup authorized.

## Recorded walk, Dec 20

appdata/bridge14/take20.log, estuary14, 19 passes, 0 failed assertions.
Private 1920x1080 desktop and movie, 25 fps, gameplay at ordinary speed,
58.5 game seconds in 108.1 wall seconds. Simulated keyboard and pad.
Menu selection, jam, recovery, pull, lock, walk to both doors and drive
56 m across both ramps in one run. No placement after the puzzle jump.
On shutdown the engine reported self_list and resource errors, on POLISH.
Project settings restored. Review copy appdata/videos/bridge14/bridge14.mp4
starts 3.6 s into take20.avi. Verified 1490 frames and 59.6 s for both
streams. Reviewed samples every 3 seconds. P2 has the clearest view.
Around 9 s the hull jams, 12-19 s haul and tie, 23 s release, 35 s bolts,
36-46 s boarding and 47-59 s drive. This tests one scripted route.
