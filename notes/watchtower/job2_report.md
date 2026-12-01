# Build job 2 (step 0 proofs, L3, L4, L5, L7): the builder's report

Started 2026-12-01 16:51 (a fresh Claude builder; the earlier job-2 builder stopped at a usage limit after ~2 min,
nothing committed). Branch `g16` in `dev`.

## Running tally (game minutes from each run's own "time <scenario> X s" line; wall minutes in lane b)
| When | What | Game min | Total |
|---|---|---|---|
| 16:51-17:14 | step 0: `prove_cw.py cw_place cw_round` (2 clean + 23 planted runs, lane b) | 23.0 | 23.0 |
| 17:14-17:32 | step 0 reruns: a clean cw_round (test changed) + round_reversed, head_inward, round_small, fov_wide (2 loops) | 24.7 | 47.7 |

## Step 0: job 1's proofs
- L1 (`cw_place`): clean PASS (0 errors, the 549 "!is_inside_tree" errors gone); all 12 plants PROVED, `belt_tall`
  included (it can fail now that the trees sit where they are drawn).
- L2 (`cw_round`): clean PASS; 10 of 11 plants PROVED at once. `round_reversed` came out "PROVED" on a window that was
  never measured (one loop + 25 s: no corner seen twice, window 0.0 s); the test also read the plant itself. Fixed:
  two loops always, no loop = no verdict line, no plant reads in the test; `round_reversed` now guards the corner
  order (PROVED). **cw_ramp_window has no proving plant (uncertified):** measured windows with the keeper mutated:
  reversed 67.0 s, head 60 deg in on its legs 63.0 s, front leg 12 m before the ramp's foot 31.5 s, a 340 deg field
  of view 62.75 s (clean 67.25 s, need 11.6 s). From the round's front half the ramp's own slab hides a climber, so
  the window is long by geometry, not by luck. Stopped after four tries (loop rule); next try for job 3: a
  climb-side plant (a slowed ramp).
- Step 0 cost 47.7 game minutes, not ~30: two full clean round runs (~8 game min each: two loops + two picture
  waits) and the four window tries.
- Sweep pictures: from H2 the keeper is in the picture (a small dark figure by the legs, ~40 m: the beams of L3 are
  what make it readable); from B1 the picture showed only the wall (no peek): fixed (face the cover, peek, then wait
  for a clear line from the player's own head).
