# Job: make the radio hill faster (25 min)

User, Dec 22: "25 min, start with the step 1", then "do it in a new thread".
The 25 min start when the new thread starts work. Note the start time first.

## Goal

mast_fps reaches 110 at 1920x1080 on the hill with both players playing, and
the forest looks the same. It fails today. No solution in 25 min: stop in a
working state, report the gain and what is left.

## Measured Dec 22 (RTX 3060, isolated desktop, normal speed)

- New mast 55, then 50. Old mast (--legacy-mast) 65, one run each way.
- Probe in one run: all on 49, rain hidden 48, cloud hidden too 37, sun shadows
  off as well 31, P1 on the ground 27, both looking at the sky 128, then 226.
- Speed fell through the probe though less was drawn. Unexplained. Same view
  must be measured several times before any comparison is believed. A creature
  walking in (the power is on loud), heat or other programs are only guesses.
- About 5,480 draw calls and 7.9 million triangles in the frame. Shadows off:
  5,281 and 4.5 million. Sky: 412 and 1.6 million. GPU about 38% busy in one
  reading, so the processor side is a suspect. Not proven.

## Read from the code, nothing changed yet

- world/LevelScatter.gd _tiled: trees are already grouped, one MultiMesh per
  500 m tile and kind. So trees alone may not explain 5,480 draw calls. Count
  which nodes make them before picking a fix.
- _tiled fades each tile by itself (FADE_SELF), full mesh up to its range end.
- world/Landscape.gd: ground tiles of 250 m, coarse mesh past 800 m.
- core/Boot.gd: both cameras see 5000 m. Sun shadows 4 splits, 220 m.
- ToonMat may add an outline pass to each object. Not checked, check first.
- puzzles/RadioMast.gd has a small third camera for the desk screen, 2600 m.
  Check whether Call Home still draws it.

## Order

1. Repeat mast_fps as is, two or three times, for a steady base.
2. Find who makes the draw calls: hide one group at a time under World, print
   the count and the frame time, put it back, measure the base again.
3. Smallest fix for the largest group. Likely candidates only: a distance limit
   on small things, no outlines far off, far things joined.
4. Compare pictures from the deck, the edge seat and the ground, before and after.
5. Then mast_fps, mast_end, mast_rules and step_jumps. No full game run.

## Tools (appdata/mast16, not in git)

- bash appdata/mast16/go.sh NAME SCENARIO x
  runs one isolated, muted game. Log appdata/mast16/NAME.log, pictures in
  appdata/mast16/NAME/. Add head for no window. Frame rate runs need a window
  and nothing else running.
- fpsprobe.py and fp2.py put a temporary probe in dev/PlayTest.gd. It is out
  again. Take any probe out before the commit.

## Result, Dec 22, started 21.04 IST

- Base repeated: 56 (clean card). Measured 38 to 57 through the job.
- Trap: another thread's Unreal job used the card at 97% during one probe and
  frames took 240 ms. Check nvidia-smi for other programs before each speed
  run. It may explain the earlier unexplained drop. Not proven.
- Cause 1: not the trees. 2,706 small prop pieces (barn, fences, thickets)
  stood mostly 1.2 to 3 km off, nearly all under 2 pixels, each drawn twice.
  Fix: world/FarDetail.gd. Draw calls on the deck 5,263 to 2,013. Speed 100,
  against 38 with plant far_detail_off run straight after.
- Cause 2: about ten made-up hums filled their sound buffers in the same
  frame, a 34 ms hitch around every tenth frame. Most were out of earshot.
  Fix: audio/NoiseLoop.gd. mast_fps 132, 129, 127. With both hum plants 98,
  which fails.
- The Dummy sound driver used in tests asks for sound in big lumps, so the
  hitch may be smaller on real speakers. The work saved is the same.
- Pictures: appdata/mast16/look, deck, edge and ground, two directions each.
  Same but for one thin band of far treetops, dark blobs before, green now.
  Before, they were dark at six angles in a row. A fault of the fade band.
- Passed: mast_fps, far_detail, noise_loops, audio, binoculars, bino_zoom,
  mast_end, mast_rules, step_jumps. far_detail_off and noise_far each fail
  their own check.
- Not done: side by side speed, sound by ear, online, full run.
