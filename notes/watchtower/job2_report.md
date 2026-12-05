# Build job 2 (step 0 proofs, L3, L4, L5, L7): the builder's report

Started 2026-12-01 16:51, stopped 17:59 (a fresh Claude builder; the earlier job-2 builder stopped at a usage limit
after ~2 min, nothing committed). Branch `g16` in `dev`. **Stopped at 78 % of the game-minute budget** (58.8 of 75)
at a clean commit; builder time ~1.1 of ~5 h. Every layer is built and runs clean; the L4 plant proofs are the
main thing left.

## Running tally (game minutes = each run's own "time <scenario> X s" line, GameClock; lane a / b)
| When | What | Game min | Total |
|---|---|---|---|
| 16:51-17:14 | step 0: `prove_cw.py cw_place cw_round` (2 clean + 23 planted runs, lane b) | 23.0 | 23.0 |
| 17:14-17:32 | step 0 reruns: a clean cw_round (test changed) + round_reversed, head_inward, round_small, fov_wide (2 loops) | 24.7 | 47.7 |
| 17:34-17:45 | L3: 2 clean t_cw_mist, a z-fight probe, 4 planted (lane b) | 3.6 | 51.3 |
| 17:40-17:52 | L4 / L5 / L7 clean runs (3 boxes, 3 map, 3 partner; two lanes at once) | 4.4 | 55.7 |
| 17:52-17:58 | 2 more partner runs; L5 (7) + L7 (1) planted, lane b | 3.1 | 58.8 |
Logs: `appdata/method/prove_cw/` (proofs), `appdata/method/job2_runs/` (clean runs), `appdata/method/prove_cw.txt`.

## Step 0: job 1's proofs
- **L1 (`cw_place`): 12 / 12 plants PROVED** (`belt_tall` too, now that the trees sit where they are drawn); clean
  PASS, no "!is_inside_tree" errors.
- **L2 (`cw_round`): 11 / 12 rows PROVED**: spawn_any_story, keeper_blind, no_ramp_funnel, sight_body, fov_wide,
  keeper_fast, no_corner_stop, no_sweep, looks_back, sees_up, round_reversed (now on cw_round_corners).
- **cw_ramp_window: NOT PROVED (uncertified).** `round_reversed` first came out "PROVED" on a window that was never
  measured (one loop + 25 s, no corner seen twice, "0.0 s"), and the test read the plant itself (it flipped its
  expected corner order). Fixed: the test never reads a plant, two loops always, no loop = no verdict line.
  Measured windows with the keeper mutated: reversed 67.0 s, head 60 deg in on its legs 63.0 s, front leg 12 m
  before the ramp's foot 31.5 s, 340 deg field of view 62.75 s (clean 67.25 s; need 11.6 s). From the round's front
  half the ramp's own slab hides anyone on it, so the window is long by geometry. Stopped after four tries (loop
  rule). Next try for job 3: a climb-side plant (a slowed ramp: the climb longer than the window).
- **Sweep pictures:** H2 OK (the keeper mid-sweep by the legs, 59 m). B1 showed only the wall (no peek): fixed (face
  the cover, peek, then wait for a clear line from the player's own head); now the keeper is in it, 47 m off.

## L3, mist + eye beams: DONE
- Checks: cw_beams_follow_head / beams_body **PROVED**; cw_beams_no_block / beam_collide **PROVED**;
  cw_keeper_readable / beams_off **PROVED**; cw_lighthouse_mist / mist_thick **PROVED**; cw_mist_clip: a picture
  check (looked at; no plant row: see below).
- Measured: beams within 0.0 deg of the head over a 91 deg sweep; mist 1.00 at the lay-by, 0.00 at Bessi (fog end
  1188 m there); from H2 at 51 m 1976 pixels clearly brighter with the beams on, from H1 at 88 m 316; lighthouse
  through binoculars (8x) contrast 0.120 in the mist vs 0.213 clear (0.56, need 0.5).

## L4, boxes + the keeper's pile: DONE, plants NOT proved
- Clean 6 / 6: still in a box 4 m off its leg, suspicion 0.00; a box moved 20 m ahead -> it stares from 4.52 m; two
  catches: lifted, never taken, carried 15 m in 12.9 s, put down 0.14 m from the pile, back on its round after
  13.5 s (route deadline 20.8 s); while carrying, P2 10 m in front neither seen nor taken, seen again after; the
  pile by name 2 / 2, then 1 / 1 after P2 took TowerBox2 back; three boxes after catches, a reset, save + load.
- **Plants NOT run** (budget): box_seen_far, box_ignored, box_caught_takes, carry_sees, box_dropped_where_caught,
  box_spawn_new (~5 game min in lane b; rows ready in `prove_cw.py`).

## L5, the map falls on the pile: DONE
- Clean 9 / 9 (incl. the one owner value, review #9: the desk at P2's gives nothing while it lies on the pile).
- Plants **PROVED** 7 / 7: map_goes_with, drop_inside, map_text_desk, map_desk_too, map_pickup_dead, both_wake_far,
  both_text_stale. cw_map_drops_ramp has no plant of its own.
- **A game bug found in the both-taken picture and fixed** (general, not only #7): when both are taken in quick
  succession, the partner taken first was moved to the van but still told "You wake up on the ground by the pass".
  New check cw_both_texts + plant both_text_stale (PROVED).

## L7, box your partner: DONE
- Clean 2 / 2: P1 (E) boxes P2, P2 (X) lifts it off and holds it; P2 (X) boxes P1, P1 (E) lifts it off; no prompt
  onto a partner holding a shell, in a box or seated; P2 boxed by P1 stays hidden 4 m off the keeper's leg.
- Plants: box_partner_off **PROVED**; cw_box_partner_hides / box_seen_far not run (shared with L4).

## Pictures looked at (and what I saw)
- `test_cw_mist_beams_on_h2.png` vs `_off_h2`: on, a pale cone from its head shows where it looks at 51 m; off,
  nothing. At the spec's strength 0.10 there was no beam to see at all (the check had passed anyway).
- `test_cw_mist_lighthouse_on/off.png`: 8x from the deck, the white lighthouse reads in both; in the mist the sea
  is paler (thicker low down, as designed).
- `test_cw_clip_clean_grid.png` (12 consecutive 1x frames): the beam steady, no speckle; `..._zfight_grid.png`: the
  plant shows as a solid orange beam (not a flicker).
- `test_cw_box_lift.png`: the box rising in front of the keeper; `test_cw_box_pile.png`: two boxes on the ground
  by the front legs, the keeper beside them, its beam strong at close range.
- `test_cw_map_both_van.png`: both by the van (this is where the stale "by the pass" text was seen).
- `test_cw_partner_boxed.png`: P2 under the box, **but P2's head shows above it** in P1's view, 4 physics frames
  after boxing. Maybe the crouch still easing in; to check in job 3 (a later frame / the same with "get under it").
- The mist itself is faint near the tower (it shows from ~200 m): look, for the polish stage.

## Changed from the spec (why)
1. `cw_ramp_window` has no proving plant (four measured keeper mutations, above); `round_reversed` guards the corner
   order instead (its measured window was 67.0 s).
2. Beam strength 0.35, not 0.10 (invisible at 0.10, measured). Fog end 1100, height fog 0.035 (the lighthouse a
   hair too hidden at 1000 / 0.05: 0.49 vs 0.5 needed). Binoculars at the game's real max 8x.
3. cw_keeper_readable: pixels > 0.05 brighter, beams on vs off at one pose, >= 150 from H2 / >= 30 from H1 (not a
   hue count: the pale mist has that hue; review #11). From H1 the keeper is never 40-60 m off (H1 is ~80-88 m from
   the round), so H1 is checked at its real distance.
4. cw_mist_clip is a picture check only: the flicker score read 0.0234 clean, 0.0231 with the plant.
5. Box your partner reach 2.3 m, not 1.6: the held box keeps the partner 1.89-1.90 m away (measured).
6. The map "falls" at the pile from 1.4 m (review #13: no carry). **For the user:** it appears at the pile, not where
   the carrier was taken, so it can read as "out of nowhere"; a carry (spec's first version) or the keeper seen
   dropping it would explain it. My pick: leave it for the polish stage; say if you want it now.
7. Tests use the creature call (v8) to put the keeper on the leg / corner the check needs (declared in each test).

## Commits (branch g16)
`7e1ca27` step 0; `0bc155b` L3 (+ the L4 / L5 / L7 code); the last commit: L4 / L5 / L7 clean, the Taken fix, the
L5 / L7 proofs, this report.

## What job 3 must know
1. Run first: `LANE=b python tools/method/prove_cw.py box_seen_far box_ignored box_caught_takes carry_sees
   box_dropped_where_caught box_spawn_new` (~5 game min; reuse a clean log with `CLEAN=<cw_boxes__clean__...log>`
   after copying `appdata/method/job2_runs/cw_boxes_clean3.log` to that name).
2. cw_ramp_window: try a climb-side plant; if nothing realistic breaks it, ask the user to accept it uncertified.
3. Check the boxed-partner head picture (above).
4. `prove_cw.py` takes `CLEAN=<log>` now (one scenario per call); a clean log is only reusable while the scenario's
   own test code is unchanged.
5. Pad tests must call `boot._on_joy_changed(0, true)` first (no pad = P2's X goes nowhere); `_cw_calm` cancels every
   take under way (call the keeper before you take someone).
6. Still the old texts: the keeper's first line, the story hints (L10). L6, L8, L9, L10, edges, walks: not started.
