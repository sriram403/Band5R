# How we test, v10 (2026-12-31)

The aim: the least real time until a change is proven, with nothing false. Before: `notes/archive/TESTING_METHOD_history.md`.

## One command
`python tools/t.py l14_van l16_mirrors l16_headon:L16_ONLY=ROAD` (all it can do: `python tools/t.py`)
- Side by side, nothing drawn, as fast as the PC can. It checks the scripts first, picks each test's map, runs the longest
  first, stops a test at its first script error, tries a failure a second time ("now and then" is not a pass: look at it).
- All copies and helpers share the PC's six places; no lanes, queues or markers to set by hand. One or two tests by themselves have a seventh place. While the user plays it waits.
- `t.py old`: every old feature, start to windmill. `tools/tests.json`: that list, each test's map, what needs drawing.
- Logs: `appdata/t/<test>.log`. Verdict: the last lines, `appdata/t/result.json`.

## The order
1. **The change alone**: its tests by name. Not the whole list after every edit.
2. **Look**, when something is seen: `t.py --draw <test>` (pictures in `FindingNaresh/_shots_t<n>`), or `tools/looks.sh`.
   Stand where a player stands. Look before writing "done".
3. **`t.py old`** once, when the round is joined and before the user plays it.
4. **Before main**: `tools/regression.sh <branch>`: what fails there and not on main is broken.
5. A walk with a video only when the user is to see one: `tools/play_walk.sh`, `tools/record_walk.sh`.
6. Frame rate: `t.py --alone --draw lag`, nothing else running, old and new in the same minutes.

## A failure
1. Read its log first. Is the test or the game wrong? A number the user has since changed is updated, with the reason in the
   ledger. A check is never loosened to pass. A test for something the user has replaced is deleted and named in
   `tools/tests.json` under "retired", with the reason.
2. Two failed fixes: a bare test map, one cause at a time.
3. The fault gets a check. Rules and logic: put the fault back (`core/Plant.gd`, `t.py --plant=<name>`), see it fail, then pass.

## Writing a test: `FindingNaresh/scripts/dev/tests/<name>.gd` with `run(pt)`
Real input only: `tap(KEY_X)`, `key(k, down)`, `pad_button()`, `pad_axis()`. Helpers in PlayTest.gd: `wait()`, `physics_frames()`,
`place_player()`, `face_point()`, `look_at_point()`, `seat_p1_driver()`, `van_to()`, `check(ok, what)`, `shot(tag)`, `log_line()`.
Code may set up the start, never the thing being tested. Time in physics ticks, never the wall clock. Under a minute: a start costs
15 s, so put checks of one thing in one test, and long ones in parts by a setting. Its map goes into `tools/tests.json`.
A finished feature adds its test to "old".

## What tests can't tell
Fun, readability for a first-time player, how it sounds, how it feels. Say so and leave those to the user.
