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
