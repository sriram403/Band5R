# How we test, v9 (2026-12-23)

The aim: the least real time until a change is proven, with nothing false.
How it got here: `notes/archive/TESTING_METHOD_history.md`.

## The order
1. **The change alone.** `tools/run_test.sh a,b` runs just those scenarios. It must
   report as many done as asked; INCOMPLETE is not a pass.
2. **Look.** `tools/looks.sh <name>` takes the pictures listed in `appdata/looks.json`
   onto one sheet. Stand where a player stands. Look before writing "done".
3. **Smoke** (`tools/run_test.sh`, about 3 minutes), plus the area set when a whole
   area changed (`set:opening / gyms / puzzles / creatures / driving / world`).
4. **Play it as a player.** A walk: planned steps with real keys and pad, each with
   what must become true. `tools/play_walk.sh <walk>` stops at the first failure.
5. **Record it.** `tools/record_walk.sh <walk> --fresh`, a new take from the start.
   Watch it (a sheet of frames, then the doubtful seconds), then send it with times.
6. **The full run** (`tools/run_test.sh full`) only at the end of a milestone, read
   against `notes/CHANGE_LEDGER.md`.

## Before main: do the old features still work?
`tools/regression.sh <branch>` (about 20 minutes with two games, `GAMES=3` when the user allows more). It names old tests
that are gone, runs the list REGRESSION in `tools/test_plan.sh` on the new version, and whatever fails once more there and
on main: only what fails twice and not on main counts as broken. The list covers the part being polished (now: start to
windmill); a finished feature adds its test. Tests that leave a player seated in the van go last in their group.
Frame rate is not judged there.

## Runs
- Started in the background, on the private desktop (`[test desktop]` in the log),
  muted. A run ends by itself when it fails or is stuck: wait for the end, then read.
- Two games at most; the second has `LANE=b` (its own data, pictures and videos,
  `appdata/videos_b`). None while the user plays, unless they say so.
- Opening, story, title and save each get a fresh game; the runner splits the list.
- A scenario leaves the world as it found it: van, weather, pause, pad.
- A broken-off run: `tools/run_test.sh resume`.
- `NO_CHECK=1` skips the compile check (40 s) when nothing changed since the last one.
  A new script class needs that check once.
- Frame rate: only on a quiet PC, or old and new version within the same minutes.
  Draw counts don't depend on the PC: check those first.

## A failure
1. Look at its picture (`_shots/test_walk_fail.png`, or the scenario's shot).
2. Ask whether the test or the game is wrong. An old number in a test that the user
   has since changed is updated, with the reason in the ledger. A check is never
   loosened to pass.
3. Two failed fixes: a bare test map, one cause at a time.
4. The fault gets a check. For rules and logic put the fault back
   (`core/Plant.gd`, `ARGS="--method-fixture=<name>"`) and see the check fail, then
   see it pass on the clean game. For looks a picture is enough.

## Writing a walk (`tools/live/make_<walk>.py` makes the .json)
- Copy `make_wwstart.py` or `make_wwclot.py`. Every expected thing has its own name.
- Walkers go in straight lines: give points round solid things. Aim at the thing's
  own node, not a guessed height.
- Arguments for a helper: "p1" or "p2" for a player, never 1 or 2.
- The checks before launch name every fault at once: fix them all, then start.
- Tests start past the menu. For the menu: `boot.show_title()`.
- Recording runs at half to nine tenths of real speed: leave the time limits slack.

## Writing a scenario (`func t_<name>()` in `dev/PlayTest.gd`)
Real input only: `tap(KEY_X)`, `key(k, down)`, `pad_button()`, `pad_axis()`. Helpers:
`wait()`, `physics_frames()`, `place_player()`, `face_point()`, `look_at_point()`,
`seat_p1_driver()`, `van_to()`, `reset_can()`, `check(ok, what)`, `shot(tag)`,
`log_line()`. Under a minute if it can be. Code may set up the start, never the
thing being tested.

## What tests can't tell
Fun, readability for a first-time player, how it sounds, how it feels. Say so and
leave those to the user.
