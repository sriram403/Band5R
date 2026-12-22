# Call Home, local g22

Built and checked Dec 22 by Claude Opus 5.6 alone, inside a 60 min budget
(14.59 to 15.59 IST). No independent review.

## Checks (appdata/mast16, private desktop, normal speed)

- mast_orders1-3: all six dish orders, nobody up top, no flares, no Naresh.
  c2, c3, c4. 0 failures.
- mast_rules, mast_save: i2. 0 failures. Quiet power, pinned dish in a gust,
  no strike on the ladder; saves on the ladder, mid-call, coughing, solo with
  TAB, sat on the edge; replay brings the storm back.
- mast_creatures: i3. 0 failures. Quiet unheard, loud brings them to the hill
  and not the van, they drift off while he talks and come back.
- mast_file_a, mast_file_b: l2, l3. Saved mid-call by one game, loaded by a
  second one. 0 failures.
- mast_end: k1. Dish 3 by flare, last call, Naresh climbs, three on the edge.
  0 failures.
- Old mast with --legacy-mast: c / d6. t_mast passed. The home scenario then
  hit a script error in the end card (Homecoming._end_card) without a window.
  That file is unchanged here. Not looked into.

## Planted bugs (each caught by its own check)

- mast_van_lure: mast_creatures. mast_light, mast_call_lost: mast_save.
- mast_dish_low, mast_ladder_strike, mast_pin_wind: mast_rules.

## Found and fixed on the way

- A load after the mast was done put the grey light back.
- The flare gun was dropped by using any control.
- The climber could not order Naresh through the deck.
- Creatures 167 m off did not hear the loud generator (160 m).

## Last runs, 15.40 to 15.54

- mast16, the full walk by two players: m3 without a window and take2 on film.
  0 failures each. In both, the walker bumped the mast leg once on the way to
  the edge and got round it.
- mast_join and mast_rules again after the last code edit: n4. 0 failures.
  The film was started before that last edit (a missing-story guard).
- mast_cloud_early planted: caught by mast_join.
- mast_fps passes since the later speed job (about 130), see hill_speed.md. At this build it FAILED: target 110, got 55, then 50 (35 to 49 in the probe runs).
  The old mast at the same spot, one run: 65. Rain and cloud hidden: no gain.
  Both looking at the sky: 128, then 226. About 5,480 draw calls and 7.9 million
  triangles, nearly all the forest view. Runs vary a lot, so the share of the
  new parts (65 against 50) is not settled. Parked in POLISH.md.
- Not done: independent review, online run, sounds by ear.
- Video: appdata/videos/mast16/mast16.mp4, 3 min 53, the first 8 s (menu) cut.
