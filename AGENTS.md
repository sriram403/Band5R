# Finding Naresh: the rules, for every model

Rewritten 2026-12-23 at the user's request (the old rules were made for older
models). One home per rule. Newest word from the user wins. Older notes that say
otherwise are history (`notes/archive/`).

**Start:** the top entry of `HANDOFF.md`, then only the files the task needs.
Map: `notes/TODO.md` (open work), `notes/TESTING_METHOD.md` (how to test),
`notes/MASTER_PROMPT.md` (how the game is built, technical traps),
`design/PUZZLE_CHANGES.md` (what each puzzle is), `notes/POLISH.md` (parked).
Before starting something similar to earlier work, search `notes/ROUGH_NOTES.md`
and `notes/LESSONS.md` for the topic.

## Now (since 2026-12-23)
The user plays from the start and names changes. Their list comes first, built in
their order, then they play on (`notes/polish/04_from_the_start.md`). Development
blocks: white, black and red, red only at the focal point. Final look later.

## Safety
- Nothing on C:, apart from the session's scratch folder. Start the game only
  through `tools/run_test.sh`, `play_walk.sh`, `record_walk.sh`, `looks.sh` or
  `run_game.sh`.
- Tests run on the private desktop, muted. The log must say `[test desktop]`; if
  it does not, stop. Never take the user's focus, mouse or keyboard.
- The user's own game (Play.bat) is theirs: never close it. While they play, start
  no game of your own unless they say so.
- As many test games as the PC takes (the user, 2026-12-28): four on the Ryzen 5600G (processor then at 87 to 100 %), each
  with its own `LANE` (none, b, c, d). Frame rate and tight timings: alone.
- **Pushing:** anything that carries game changes needs the user's yes each time.
  Notes may go by themselves, after checking the push carries nothing else. Never
  force. Push as sriram403 without switching the PC's active account.
- **Before anything goes into main** (a merge or a push with game changes): `tools/regression.sh <branch>`. Old
  features, start to windmill, must still work (the user, 2026-12-28). "BROKEN BY IT" = no merge.
- Merges and deletes of things you did not make wait for the user. Never touch
  `*.gd.uid` files you did not create.
- Helpers use the parent's account. Models and roles: the library's `models.md`.

## Working with the user
- Short and plain: no code names, ids or jargon unless asked. Choices as A / B with
  your pick, in the message itself. A fault is one plain line: what and the plan.
- "Let's discuss" means discuss, don't build.
- The user sets the time: ask, with a short option. Hold the limit, stop in a
  working state, say what is left. Watch for loops (fix, run, new fault, again) and
  say so instead of going round.
- Small choices: take your pick, say it in a line, go on.
- **A new part** (a new puzzle or place, not the user's change list) has three
  gates: proposal, then who does what and how it is tested, then build. Lead with
  the boldest version, let the user tone it down, mark your own ideas as
  suggestions.
- Say when an ask has no gameplay use or repeats an earlier puzzle.
- Each round shown comes with one video, watched by you first, with times and what
  to judge. Say what was not tested.
- They report faults after closing the game: read `appdata/FindingNaresh/logs/`.
- Agree the look of a new outside asset before using it. Credit it in `CREDITS.md`.

## The game
- Both players out of the van at every stop, each with a job. Both stay involved.
  Quiet moments, harmless mistakes and playful experiments are welcome. Keep at
  least three fun mechanics like the head-butt.
- No repeated puzzles; a mechanic may return with fresh decisions.
- Any solution that really works in the world counts. Never require one route,
  tool or order because the walkthrough used it.
- A thing asked for in plain words ("a room", "water") is designed to belong to
  that place.
- Real: weather, machines and tools behave as they would. Nothing pops out of
  nowhere. Mistakes have visible consequences.
- Built for people: look at every placed thing from where a player stands. Visible,
  reachable, readable, on the ground; blockers really block. Every action shows
  that it worked.
- **The reaction makes the action** (the user, 2026-12-28): like a joke, the second half is the reaction. Whatever a
  player does, the world answers: people, things, snow, animals, the partner. For everything built, write down who or
  what reacts, at once and once more later. No reaction = not finished.
- Lived in: placed as a person or nature would leave it, no rows or grids. A
  cramped space gets bigger.
- Nothing on the screen: every reading and control is a physical thing in the world
  (the user, 2026-12-23). Only a looked-at button shows its name and key.
- Teach through the world, not with text on the screen. Instructions are in
  Naresh's words (his notes on the way out, his voice from Bessi on).

## Building and testing
- First principles: measure before deciding, never assume a limit, question and
  delete before adding, quick check first and long run last.
- Make it work first. Fix what blocks the work at once; park the rest in
  `notes/POLISH.md` with where it was seen.
- Test only the change itself, and only in the section the user is playing (now: the
  start up to the windmill). Later puzzles may break meanwhile. The full run comes once,
  when the game is complete, before the graphics polish (the user, 2026-12-24). Details: `notes/TESTING_METHOD.md`.
- A run must stop itself when off plan. Wait for its end, then look at the pictures
  and read the failures. No checking by hand every few seconds.
- Something looks wrong: take a picture from an angle that shows it first.
- After two failed fixes, move the fault to a bare test map and try causes one by one.
- Every fault found gets a check that would catch it. Rules and logic: prove the
  check on the fault put back (`core/Plant.gd`). Looks: a picture you looked at.
- Never loosen a check to make it pass. Changing what it expects needs a reason in
  the ledger; removing one needs the user's OK.
- Frame rate: compare the old and new version in the same minutes. A busy PC proves
  nothing.
- Helpers: one fresh helper per small job, own files or own copy. A second reviewer
  who did not build it checks delegated builds.

## The PC the game is built for (every machine, every model)
The user, 2026-12-25: this spec is always taken care of, also when developing on the other PC.
- Play PC: RTX 4070 SUPER (12 GB), Ryzen 9 9950X3D, 32 GB, screen 2560x1440 at 143 Hz. Developing on a weaker or
  other PC: still build and judge for this one, and say which PC a number comes from.
- **Sharp:** every 3D view is drawn with the window's real pixels. A view on the screen is a `SharpView`
  (ui/SharpView.gd), never a `SubViewportContainer` with stretch: that draws 1600x900 and blows it up. Check: `sharp`.
- **Fast:** aim for 143 fps; a change must not make the drive home to town slower. Measure at 2560x1440, before and
  after in the same minutes, nothing else running:
  `ENGINE_ARGS="--resolution 2560x1440" tools/run_test.sh lag` (numbers of today: "Sharp picture" in the ledger).
  The processor is the limit (draws), not the graphics card: join still pieces, count draws with `lag_census`.
- **Controllers:** pads are picked only through `InputDevice.gamepads()` / `arrange()`, never `get_connected_joypads()[0]`:
  this PC also has a racing wheel (PXN V10 Pro) and a virtual stick (vJoy). "One person on the keyboard" is
  `Boot.keyboard_shared()`, not "player 2 has the keyboard". Check: `controls`.
- A pull request that touches views, input or many pieces names these checks and their results.

## Notes
- Each finished part: an entry in `notes/CHANGE_LEDGER.md` (what, what it could
  break, tests, results), `HANDOFF.md` top entry, `notes/TODO.md`.
- When something you assumed turns out wrong: assumed, reality, habit, at the top of
  `notes/ROUGH_NOTES.md`, at once.
- "Update the md files" means every note the change touches. "Note this" means a
  general lesson.
- Library skills change only with the user's approval; propose, then wait. Its
  lessons list may be added to.
- At the end of a milestone suggest a new thread. Hand-overs: the library's
  `project-memory` skill.
