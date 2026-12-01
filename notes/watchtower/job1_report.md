# Build job 1 (L0-L2): the builder's report (copied by the main thread, 2026-12-01)

Stopped at a clean commit: game test time passed 80 % of its budget (~39 of 40 game min, estimated; ~15 countable
from logs, the rest overwritten reruns; ~16 went on reruns of the place test while hiding the sea down the road).
~1.3 of 5.5 builder hours used. Commits on g16: `510df7e` L0, `1f5a6a5` L1, `a51fcd0` L2.

## L0, the menu jump: done
- Checks 4 / 4; plants PROVED: `jump_at_tower`, `jump_no_kit`, `jump_bright` (added).
- Lay-by world (1310.0, -55.5), local (89.7, 7.9), 90.0 m from the tower; the tower faces the van's left side.
- Mood stayed 1.0 at the lay-by, so the jump sets 0.62 (check `cw_jump_mood`).

## L1, the place: done; proofs STALE (re-prove)
- Six hides (review #3). Way B hops 16.0 / 16.8 / 15.5 m; way A 16.3 / 16.1 / 14.3 m; the walk-in stays >= 37 m from
  the round; nearest solid edge 6.2 m from the round.
- Dune ridge + bank (terrain), casuarinas capped below the deck's view, dune scrub along Beach Road, a felled lane from
  the tower to the lighthouse (a pine hid it from the deck: seen only in the picture).
- Checks 11 / 11; 11 of 12 plants PROVED against older code; `belt_tall` never proved (its cause fixed).
- Bug found: build code read global positions before the world was in the tree (every casuarina at 0,0,0 for the
  probes); fixed by reading local transforms. With that and a moved box stack, ALL L1 plants must be re-proved.
- Sea: before, 19 of 24 ground eye points saw it; after, none, except 8 lines straight down Beach Road toward Bessi
  (accepted by the main thread, the user may change it).

## L2, the keeper's round: done; plants NOT RUN
- `t_cw_round` 12 / 12, rewritten `t_tower` smoke 10 / 10.
- Loop 104.1 s; corners 7.0 s each within 0.3 m; legs 1.50 m/s; head sweep 90 deg; closest look back 89.0 deg;
  climb (P1, real keys) 9.6 s; safe window on the ramp 67.25 s (needs 11.6 s).
- The corner-sweep pictures from H2 and B1 did not show the keeper: a clear-line wait was added, not yet run.
- 11 plants have rows in `tools/method/prove_cw.py`, not run.

## Changes from the spec
- Look-up limit 24 deg, not 35 (at 35 the deck's back corners were seen 118 times a loop; lowest deck point 25.0 deg).
- The sea check ignores lines straight down Beach Road. The deck view checks the promenade's two ends.
- Never-look-back allows 1.5 deg at the end of the turn (review #5): the keeper stops 0.3 m short of each corner.
- Plants recalibrated: `fov_wide` 340 deg; `belt_tall` 32 m and full.

## For job 2
1. First: `LANE=b python tools/method/prove_cw.py cw_place cw_round`.
2. `round_reversed` probably won't fail (67 s window vs 11.6 s): calibrate.
3. The keeper's first line and story hints are still the old texts (L10).
4. The hide checks hold the keeper still by switching off its round (declared in the test).
