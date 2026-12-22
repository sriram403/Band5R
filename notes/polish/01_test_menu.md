# Final polish, part 1: the teleport and test menu (F1)

User, Dec 22 2026: "we gonna polish one last time of each puzzle this should
also cover the text and messages we get the hints, the puzzle flow, nothing
major but lot of minor intricate details, let's do this the same way one thing
at a time, first thing first, we have to reword on the teleport and dev build
option we have, and make sure that everything works". Then: "when moving to
teleport let's do that in a new thread".

"reword" may mean rework or only the wording. Cover both in the proposal: the
words, what is out of date, and what is broken.

## The whole polish, in order

1. This menu. It is how the user reaches each puzzle, so it comes first.
2. Then the 16 puzzles in journey order, one at a time: texts, messages,
   hints, flow, small details. Each waits for the user's OK before the next.

## Where it is

- FindingNaresh/scripts/dev/DevMenu.gd. Tabs: Travel, Story, Puzzles, Van,
  Spawn, World, Gyms. Tables PUZZLES, PLACES, STEP_PLACES, WAY_OUT_RESETS.
- Tests: t_teleports, t_puzzle_resets, t_step_jumps, t_bessi_jumps, t_cw_jump,
  t_harbour_jump if present, all in scripts/dev/PlayTest.gd.
- The play sheet the menu points to: notes/TEST_PUZZLES.md.

## Seen by reading only, nothing run or changed yet

- Puzzles rows 13 to 16 describe the old versions. 13 says red light, green
  light (now the push cart that hides you from the wind and the watcher). 14
  says turn the span (now the boat and rope at the estuary bridge). 15 says the
  flood gate and push start (now The Last Lamp). 16 says Naresh's crank (now
  Call Home). Check each against design/PUZZLE_CHANGES.md sections 12 to 16.
- Row 12 changes its name while running ("Fish truck"), the table still has
  the old decoy. Rows 5 and 12 carry different kinds of names from the rest.
- TEST_PUZZLES.md probably describes old versions of 12 to 16 as well. Check.
- Travel texts hold builder's words: "Milestone E", "W2", "W4", "E3", "J1",
  "point: ...", and a long raw list called "All named points".
- t_puzzle_resets covers rows 1 to 7 only. Rows 8 to 16 have no check that a
  puzzle already finished is really put back to the start by the menu.
- The jump code is one long chain of special cases per puzzle. Tidy only if it
  helps something the user sees.
- The menu is gold on dark. The user's look is black, white and red, red only
  at the focal point, with a light and a dark mode. Offer it, do not assume it.

## Order of work

1. Change nothing. Run the existing menu tests. Then go through every row of
   every tab in a real run: use it on a fresh game, use it again after the
   puzzle is finished, and jump backwards and forwards between puzzles. Check
   place, facing, van, Naresh, items, light, story step, hint text, nothing left
   over. Take a picture where both players land and look at each one.
2. Give the user a short list in plain words: what is broken, what is out of
   date, what is confusing. Then a short proposal with A / B picks and a time.
   Stop for the answer.
3. After the answer: build, give every fault its own check that fails with the
   fault put back, run the menu tests, and show a short video.
