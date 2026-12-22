# Build brief: F1 menu fixes (Dec 22 2026, started 21.59, all done by 22.19)

The user approved all picks, max 20 minutes for the whole job, and asked to cut
unneeded options in the menu. Main thread owns DevMenu.gd. Three builders
work beside it. HARD STOP for builders: 22.08 IST (check `date`). If short of
time, finish what works, leave the rest out cleanly, and say so.

FIRST: read D:\mine\Agentics\Skills\skills\game-dev\SKILL.md. READ NEXT: your
part of notes/polish/plan_a_replay.md or plan_b_jump.md (the plans are right in
general, check each line in the code).
Root: D:\mine\Agentics\T3_Code_Works\FindingNaresh\main

RULES: edit only the files your job names, with the edit tools (a guard blocks
sed -i and Python heredocs for file edits). Others edit other files right now.
Never touch DevMenu.gd, *.gd.uid, git, or settings. No commit, no push, no
helpers. Match the code style around you, tabs, short comments. Keep puzzles,
saves (no format change), solo TAB and online play as they are. Do not run a
rendered game. Only builder C may parse check, see below. Report under 150
words: what is in, what is left out, any surprise.

## Contract (names the menu calls, keep them exactly)
- Every reset is `reset()` on the puzzle, found by group. Harbour joins group
  "fishing_harbour".
- WindmillPower, BarnMaze, RampJump join group "menu_let_go" and have
  `let_go_all()`: stop every delayed move, fade and pull-back, move nobody.
- `CoolingStation.put_loose_back()`: crates and oil can to first places.
- `BinocularPickup.put_all_back(tree: SceneTree)`, static: pairs out again and
  the taken_ flags erased (not the players' has_binoculars, the menu does that).
- `PlayerRig.let_go_of_everything()`: plan B section 2, all eight steps.
- `PlayerRig.clear_messages()`: hides note and speech on that player's HUD.
- Plants (core/Plant.gd, use its present way): windmill_flags_stay,
  ramp_flag_stays, harbour_no_reset, mast_flares_stay, loose_stay,
  menu_no_let_go (let_go_of_everything returns at once). The menu owns
  kit_stays and menu_old_landing.

## Builder A, resets
Files: WindmillPower.gd, RampJump.gd, BarnMaze.gd, Harbour.gd (and its winch
or HarbourLife only if needed), Story.gd (BESSI_FLAGS only), Carryable.gd,
CoolingStation.gd, CoastWatch.gd, BinocularPickup.gd.
Plan A sections 1 (not the fuel lines), 2, 3, 4 (flag list), 5 (binocular
pickup part), 6. Plus plan B section 2, "Stop the three delayed moves".
Mind the save trap: from_dict must not clear story flags.

## Builder B, let go
Files: PlayerRig.gd, HarbourCrane.gd (new leave()), PlayerHUD.gd, and one new
test function `t_menu_let_go` at the END of PlayTest.gd.
Plan B section 2, player part and messages. The test: from the kept
t_menu_rows_stuck in appdata/menu/audit.patch, but with real checks: ladder,
crane, box, swim, taken (still there after 8 s), old message gone, ramp miss
then jump, bench, can. Under 90 s of game time. Jump to one place through
`dev.run("puzzle", 13)`-style calls as the kept test does.

## Builder C, replay and landing checks, play sheet
Files: PlayTest.gd (new functions at the END, before or after B's, plus
puzzle_resets), Plant.gd if it lists names, notes/TEST_PUZZLES.md.
1. `t_menu_replay`: for #2, #5, #12, #16 leave what a REAL finish leaves
   (flags, truck on the trolley, winches wound, rescued, flares 3), throw the
   loose things of #1, #5, #7, #12 13 m off, empty torches and phones, then pick
   the row: step still right after 1 s, all back, torch 600 and phone 1 except
   #8 and #10, flares 3 left. From #8 back to #4: no binoculars, pair on the
   bench. Finished windmill saved and loaded keeps both flags.
2. `t_menu_landing`: every row of the Places, Story and Puzzles lists
   (use dev._rows_for(tab index) and run each row's action): both players on
   the floor or in seats, 0.8 m free ahead of P1's eye, partner not within
   4 m in the middle 60 degrees of the view, one jpg per row (see the kept
   audit test for how). Story rows: step still the row's step after 1 s.
   Under 100 s; accept --ma-part=0|1 to run half.
3. Replace notes/TEST_PUZZLES.md with the sheet part of
   notes/polish/plan_d_sheet.md, without its New game warnings and without the
   lists of old mistakes (those stay in plan_d).
Then parse check: `tools/run_game.sh --headless --import` once, at 22.07 or
when A and B have finished, and report errors by file.
