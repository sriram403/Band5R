# F1 menu: what was tested and found, Dec 22 2026

Tested in real isolated runs on main at 5766a40. No game code changed.
Logs: appdata/menu/*.log. Pictures: appdata/menu/shots/. The temporary test
rows are out of the game, kept as appdata/menu/audit.patch (git apply it to
PlayTest.gd to run menu_rows_puzzles, _story, _travel, _tools, _gyms, _stuck,
_mess again).

Existing tests all pass: dev, puzzle_resets, teleports, step_jumps,
bessi_jumps, cw_jump, ghat_menu. They miss the faults below. puzzle_resets
never sets the story flags a real finish leaves, and step_jumps turns the new
harbour off, so it tests the old village.

## Works
- All 16 puzzle rows on a fresh game: right place, right step, on their feet.
- Coming back after finishing 1, 3, 4, 6 to 11, 13, 14, 15.
- All Van, Spawn and World rows. All 15 test maps, and back to the world.

## A. Replay faults (after finishing, pick the row again)
- #2 windmill: flags windmill_power and napin stay, story skips to choose_road.
- #5 ramp jump: flag ramp_jumped stays, story skips to "Cross the river".
- #12 fish truck: truck, crane, cargo, supported platform and rescued flag are
  not put back. Also stays when moving to other rows. Fuel is not topped up.
- #16: flares used stay used (gun handed over with flares_used 3).
- Going back: players keep binoculars at #1 to #5 (spoils #4's pick-up,
  flag taken_<tag>). Torch 120 s after #10, P2 phone 16% after #8.
- Torches and phones not refilled at #1 to #7. Torch also 0 at 8, 9, 12 to 16.
- Not put back if moved: crates #1, oil can and crates #5, HutCrate near #6,
  shells #7, fish boxes #12.

## B. Jumping at an awkward moment
- On a ladder: pulled back, the jump does not happen.
- In the crane cab: still in the crane controls at the new place.
- Taken by a creature: wakes about 280 m away from the new place.
- Under a cardboard box: still under it. In the water: still swimming.
- Story messages of the last place stay on screen after the jump.
- Map and phone stay open (minor).
- Fine: basket, bench, cart, holding a can, knocked down, Naresh anywhere.

## C. Where you land
- 9 of 51 named places put P1's nose on a wall: Homestead, barn, turbine, dead
  bridge hut, hut over the gap, memorial, rail tunnel, Naresh's home, radio
  mast. Many others face away from the thing.
- #1 P1's view is blocked by P2's head. #3 faces the road, not the maze.
  #4 lands under the deck facing away from the box.
- Bring the van here lands about 15 m off at the dock.
- Photo spot and stone ledge are the same place.

## D. Story tab, 41 rows
- 26 rows change the story but do not move you: rows 1 to 21, end_f3, end_f4,
  end_f5, end_f6, the_end. wheel moves only the van. hide_van and ghat_fix
  leave out the creature or the dry van they need.
- The fish truck row has no number and is out of line. Numbers skip 31 to 33.
- Several rows share the text "North on the coast road".
- Notes say "Naresh in the back" though he stands beside you.

## E. Words
- Puzzles 12 to 16 describe old versions. Row notes and TEST_PUZZLES.md 7 to
  13 need a check against today's game.
- Travel: 213 rows, 53 in the table, 51 exist (P2's kitchen and the net shed
  never show), about 160 raw builder names ("dish crank 2").
- Builder's words: Milestone E, W2, W4, E3, J1 to J3, "point: ...", Puzzle #2.
- "A empty can", "Naresh: spot_creature (in 3 s)". Refuel mistake row is from
  the old puzzle. Mood names out of date.
- Look is gold on dark, the user's look is black, white and red.
- The hint shown at #3 is only the general road hint. That is part 2.
