# Testing method, v1 to v8: history (moved 2026-12-23). Today's method: notes/TESTING_METHOD.md.

# How we test the game: the method, version by version

Dec 20. Estuary proof in jobs14/checks.md. Use both the exit walk and the drive. Verify Movie Maker reports 1920x1080 and restore viewport settings.

Dec 19. Local salt crossing checks and observed limitations in
jobs13/checks.md. Use a dedicated output folder for each new take.
Verify the desktop, Movie Maker dimensions and lane identities before
treating a recording as player evidence. Match both the viewport and
the window to the desktop for recording. Leave the game defaults intact.

Dec 13. home12 uses the ordinary Fish truck jump, simulated pad and
game inputs. Run tools/record_walk.sh home12 --fresh. No actor setup.
Isolated harbour_rescue now also sweeps the return aisle and checks
pending work, the tower reply and the journal after landing. Run separately
with --method-fixture=harbour_box_trap, harbour_lost_call,
harbour_forget_rescue or harbour_repeat_trap, one name per launch.

Dec 13. harbour_rescue uses the same isolated slot procedure as
harbour_save. Plant harbour_skip_basket must fail before and after
reload. The two rescue walks use naresh_taken during the rescue only.
The normal watcher still rejects capture of a human player.

Dec 13. Character checks and planted failures in jobs12/checks.md. Run harbour_wait headless in isolated MPG_DATA. Use fresh split-screen walks for seating and both views.

Dec 13. Harbour test harbour_save runs via tools/run_game.sh --headless
--fixed-fps 60 -- --playtest=harbour_save with a fresh test MPG_DATA
under commands/appdata only (writes test slot 3). Inspect for script
errors as well as the summary. The same check with --method-fixture=harbour_block_return
must fail the return sweep. Headless skips all startup window handling.

Dec 12. See jobs12/checks.md for the four local harbour walks. The old
decoy tests keep the original world via FishingVillage.use_harbour and
--legacy-decoy on named live walks. A legacy bundle cannot certify the
harbour. The normal local story and new recordings use the harbour.

Dec 12. For the first recording leave LANE unset. Literal LANE=a can leave
the recorder running despite a zero-PID stop receipt. Use LANE=b for the
second. Check the recorded frame count and actual process exit.

Viewer check, Dec 12. Run tools/test_spectator_tick.ps1 without a window. A
denied frame or missing file must not interrupt the next refresh. Keep the last
picture and never raise a dialog on the user's desktop.

**Background tests, 2026-12-12.** Use headless tests or tools/run_game.sh on a private Windows desktop. Verify [test desktop] in rendered test logs. Stop if isolation fails. No SHOW, direct Godot windows, global input or focus hand-back. Check each working copy before launching. Rendered --playtest runs start a separate, minimized Finding Naresh spectator by default. Click its taskbar icon or use Alt+Tab to watch. Never activate it for the user. Minimize to stop requesting pictures, or close it without stopping the game. Headless and --nodraw runs have no viewer.


**Current: v7 (2026-11-17: the speed research's result, signed by Claude and GPT with reservations; see the end).**
v6's "long runs after every push" was replaced by the project's milestone-only full run (CLAUDE.md, 2026-10-14).
Each version keeps what worked in the one before and names what it wasted.
The general way of thinking behind it is in the skill
`first-principles-solving` (`D:\mine\Agentics\Skills\skills\first-principles-solving\SKILL.md`).

## The core problem (in the user's words, boiled down)

The scarce thing is **real-world time until a test sheet is proven**. Tokens and
machine time are cheap next to it. So the goal is: *the least wall-clock time
from "start" to "every step of the sheet works, blind, with real input"*.

Where that time goes, broken down:
1. the game doing the steps (driving, walking: fixed, we can't speed it up much);
2. waiting for something that already failed (an open-loop run carrying on dead);
3. my thinking time between steps (each turn of mine is ~20-60 s);
4. rerunning steps that already passed, after a fix.

v1 wasted (2), v3 wastes (3), and both waste (4). The aim: only (1), plus my
time on real failures.

## v1: scripted runs, judged at the end (until 2026-10-02)

A test is one long script (`t_sheet_f3`); it runs blind; I read the log and the
screenshots when it ends.
- Good: fast when nothing breaks; repeatable (a regression).
- Waste: one early failure turns every later step red. In the F3 sheet walk
  Naresh never reached the jetty end, then 20 checks failed for that one
  reason and the walker stood on a roof for minutes. Time lost = the rest of
  the run + reading all of it.

## v2: fail-fast scripts

Stop at the first failed check, keep the game open.
- Good: no time lost after a failure.
- Waste: after the fix, the run starts again from the very start (4).

## v3: the live control line, one command at a time (2026-10-02)

The game reads a command file (`--playtest=live`, `tools/live.py`); I send one
action, read the result, the state and a screenshot, then decide the next.
- Good: closed loop: in one morning it found ~10 real bugs the scripts had
  buried (the jetty railing caught the aim, Naresh's jetty path, the drop
  points, a stack overflow, creatures frozen at the jetty mouth, the light
  can trip lost for good, ...). The game stays open between fixes.
- Waste (the user, 2026-10-02): **I check every step, even the ones that
  worked.** The game idles while I read and think after every command: a
  human tester doesn't do that. They play on and only stop when something
  doesn't happen that should have. My think time (3) became the biggest cost.

## v4: the watched run (proposed)

Play on as scripted; check everything in parallel; stop only on a failure;
fix; carry on from the failed step.

1. **A walk is planned up front as steps, each with its expected outcome.**
   A step = the actions (real keys and pad) + `expect`: what must become true,
   by when (e.g. "Naresh within 3 m of the jetty end within 40 s"). The
   positions and outcomes the next steps rely on are written in the plan,
   not found on the way. Saved as `tools/live/<sheet>.json`.
2. **The game runs the steps itself, back to back.** No waiting for me
   between steps. An expectation is a *watch*: it doesn't block; the actions
   go on (P1 climbs the crates while the watch waits for Naresh to reach the
   jetty end). A step blocks only where it `needs` an earlier watch (the
   recall needs Naresh out there).
3. **A watcher inside the game, every 0.1 s, alongside the actions**, checks:
   - the open watches (PASS with its time, or FAIL at its deadline);
   - always-on invariants: no script error; nobody in a moving state stands
     still for more than 5 s (Naresh in GO, a creature with a goal, the
     scripted walker); nobody taken unless the step allows it; a giving-up
     line ("I can't get there") is a failure.
   Each PASS / FAIL is one log line. Screenshots only on a failure (and a few
   key frames to glance at afterwards), because logs say more per second;
   pictures when a log can't tell (someone tiny far away, a visual bug).
4. **On the first FAIL: the actions stop, the world stays live**, the report
   is written (the failed watch, the state, the actors' own log lines, a
   screenshot), and the client running in the background exits, so I'm told
   at once. No polling. While the run goes, I do other work (notes, the
   next part in MPG_dev) instead of watching it.
5. **Fix, then carry on from the failed step, not the start.** At the start
   of every step the game keeps a save point (`SaveGame.collect`, the real
   save system). A test-side fix: just carry on from that step in the open
   game. A game-code fix: restart, load that step's save point
   (`SaveGame.apply`), run from that step. (Creatures' positions aren't in a
   save: a step that depends on where they are restarts from the step that
   put them there.)
6. **A walk that runs clean end to end is its regression**, as it is.

My time then goes only on failures, and a fix never costs a rerun of what
already passed.

### Settled with the user (2026-10-02)
- The core is right: wall-clock time to a proven sheet.
- On a failure: stop at the first (simpler; the parallel watches catch most).

### As built
- `dev/LiveControl.gd`: `{"walk": ..., "from": step}`, the watcher, save
  points in `user://live/points/`, the walk's lines in `user://live/walk.log`.
- `tools/live.py --walk tools/live/f3.json [--from "<step>"]`: run it in the
  background; it prints the PASS / FAIL lines as they come, aborts the run
  on a script error in the log, and exits on the result.
- A walk is generated by a small script (`tools/live/make_f3.py` ... `make_f8.py`)
  so the plan reads as steps, not as a wall of JSON. `tools/live_all.sh`
  runs every walk back to back, each in a fresh game.
- Added on the way (2026-10-03): `spawn` (a helper running alongside the
  steps: P2 on guard with the flare gun, as a second player), `call` (an
  awaited PlayTest helper: boarding, crossing the salt pans), `until`,
  `pad_down` / `pad_up`; save points also keep the creatures, what's in
  hand and Naresh's spot and leader (a game save doesn't); watches from
  before a resume point are re-armed; every step has a hard time limit;
  probes (`ray_hit`, `tag_thing`, a creature's goal in the state).
- Resume costs ~40 s (a restart) against minutes for a rerun from the
  start; plan-only fixes resume in the open game without a restart.

## v5: the recorded walkthrough (the user, 2026-10-05)

v4 proves the sheet; the user still had to play it to see what was built.
Now the watched run is also recorded, and the video is what the user
reviews first.
- Write the sheet as before (plain words, `notes/TEST_MILESTONE_<X>.md`)
  and its walk (`tools/live/make_<part>.py`).
- `tools/record_walk.sh <walk>`: Godot's Movie Maker (`--write-movie x.avi
  --fixed-fps 25`, before the `--`), the walk played in it, then ffmpeg
  to `appdata/videos/<walk>.mp4` (with sound; the game plays none through
  the speakers while recording) and `<walk>.walk.log`.
- Recording runs the game at 68-87 % of real time (Godot prints it at the
  end: "recorded in ... (84% of real-time speed)"); the walk's deadlines
  are real seconds, so leave them slack.
- Before sending: a frame grid (`ffmpeg -i x.mp4 -vf "fps=1/10,scale=400:-1,
  tile=5x6" -frames:v 1 grid.jpg`), and on a failure the seconds round it
  at 4 fps: the video shows causes the log can't (a can caught on the van,
  one player blocking the other's handle).
- Send each video as it's ready, with times for each step and what only
  the video shows (too dark, a moment told in text only).
- **Writing a walk (G, puzzle 1: five re-recordings to learn these):**
  walkers go in straight lines, so give waypoints round anything solid (the
  pump house, the tanks, the van's sides); give every point its own name
  (a reused `TAP_STAND` sent P2 to the wrong tap); aim at the thing's own
  node (`find_child('RadiatorCap')`), not a guessed height; the video is
  wall-clock shorter than the walk log's seconds (Movie Maker), so read
  times off the frame grid, not the log; with a failure, look at
  `_shots/test_walk_fail.png` and `appdata/live_run.log` ("PAD WALK
  STUCK at ...") first.
- *(v7: until a resume point is qualified SAME, acceptance takes are FRESH: see v7.)* **A failed take resumes at the failed step and the parts are joined** (`tools/record_walk.sh`, default since
  2026-11-10); the user chose this for the final video too (A, 2026-11-10): send it with every join's time
  ("joins at 0:57, 1:18") and look at the frames either side of each join first.
- Puzzle walks start from **F1 → Puzzles → N** (`{"do": "menu", "tab":
  "Puzzles", "row": "..."}`): it resets the puzzle, so a walk can be rerun
  in one game.

## Decision log
- v1 -> v2: the user saw a dead run carry on for minutes (2026-10-02).
- v2 -> v3: the user: test as a human does, closed loop (2026-10-02).
- v3 -> v4: the user: a human doesn't stop to check every step that worked;
  watch in parallel, stop only on failure, resume from there (2026-10-02).
- v4 agreed, stop-at-first-failure agreed (2026-10-02).
- v4 -> v5: the user: "do F3 and capture a video, I'll review that"
  (2026-10-04); then: keep the test sheets, and once the steps are written
  do the walkthrough, record it and place it for me to verify (2026-10-05).

## v6 (the user, 2026-10-08): the change ledger, long runs after the push

- Before the user's look at a part: its own tests, smoke, its area set.
  Never the 25-minute driving set or full.
- Each finished part: an entry in `notes/CHANGE_LEDGER.md` (what changed,
  what it could break, which tests cover it).
- On "push": push, then set:driving / full in the background in `MPG`
  while the next part is built in `../MPG_dev`. Failures are matched to a
  ledger entry, written under it, and fixed in the next round.
- At the end of the puzzle tuning: one last full run against the ledger.

## v7 (2026-11-17): the speed research (two-model research, example 2)

Benchmark: replay #6 day 2 (225 game min on the real day) from its first commit, blind, with secret holes. Result
(`notes/speed_research/replay_score.md`, `FINAL.md`): **~119 wall game min (~1.9x), but only 3 of the day's 7 holes and 18 of 21
starting plant rows**: the method did NOT pass. Both blind insurance plants (visual) were found. So v7 keeps what was proved and
marks every change **TO PROVE** until its own planted control passes. The tools live in the research copies (`speed-t34`,
`MPG_speed_replay`), not yet in `main`.

**Keep (proved in the replay)**
- **Fast + nodraw only where it matched normal speed:** heat and net (final replay 3.6x / 2.9x); looks, places, jug, spring,
  marks and the recording at normal speed (they read the PC clock or shifted when fast). Looks before marks, same run.
- **Two games at once** (two lanes, each walk and recording in a NEW game, at most two): the final suite's normal half
  (~13 min) hid the fast half and the recording. Count union and summed minutes.
- **Fail-closed judges:** a stale check list -> TEST, missing checks -> INCOMPLETE, a plant not caught -> row NOT CERTIFIED;
  never rerun until green. Exact identities, input bytes sealed before / after.
- **Picture inspection** of current bytes (rebuild the inventory right before judging): found both blind visual holes.
- **The plant matrix** with solo groups and early stop; commit after every sub-step (a rate-limit cut cost nothing).

**Change (TO PROVE, each with its planted control first)**
1. **Check the required-check list BEFORE launch** (offline, seconds; one documented file: the judge reads
   `tools/method/frozen.json`). ~15 game min were lost on two runs judged against a stale list.
2. **Bench at the second failed fix**, from the real failing pose, then one full confirmation. ~18 game min went on three
   full walks for one move until the referee steered.
3. **Prerequisites first:** a proof whose setup already failed (the jug left behind) is BLOCKED, never certified; an
   unexpected earlier failure is a discovery to name, not "the test did it" (S1 and S5 were seen and explained away).
4. **Player-time checks:** seconds from the first cue to contact at each encounter transition (finds S5 / S6 kinds);
   stowed things stay with the van (S1 kind); both players aboard before the van leaves (the take left P2 on the road and
   the walk still said DONE).
5. **A moving-camera clip at normal rate** around new surfaces (z-fighting / flicker: S2 kind); nodraw or 5-s grids can't
   clear it.
6. **Resume:** fresh takes for acceptance now. Qualify one resume point (the parked van's stale stored speed ignored, the
   engine / nav / hearing saved, the settle second lined up: the user's choice, 2026-11-17), proved SAME and a perturbed
   DIFFERENT, before any saving is counted. **DONE for ghat point 13 (2026-11-17, `speed_research/resume_fix_result.md`):**
   the rv1 restore (bit-exact bytes, local poses, clocks and frame stamps as ages, the paused hold + final + release
   checks, seed-v1, stick input flushed per tick), 2 SAME receipts, X1 / X2 DIFFERENT, REPAIR to DONE: ~4 of ~6.4 min
   saved per repair there. Each further point needs its own 2 receipts; engine-on and held-item points stay refused.
   **Automatic since 2026-11-24 (`speed_research/autoq_result.md`):** a failed walk qualifies the nearest resumable
   point itself (2 new games, SAME on every layer + the same outcome); the default rerun resumes / REPAIRs it or goes
   fresh with the reason; a new puzzle gets `restore_check.py` (a diagnostic of what the restore misses).
7. **Never tell a blind runner how many holes exist** (it stopped at the count).


## v8 (the user, 2026-12-01): movers report on themselves, a speed dial per step (DECIDED, NOT BUILT)

Why: the step limits ("within 40 s") are guessed by the AI and cost their full length on every silent failure; AI
guesses of "how long will this take" are unreliable. Engine speed-up broke on code reading the PC clock.
1. **Stuck = no progress, reported by the mover** (the user: my pick A). Every 0.1 s each mover (player, Naresh, van,
   creature) reports its distance to its current goal, what it is touching, and whether a path to the goal exists.
   No closer for ~2 s -> FAIL at once with the blocker's name ("P1 stuck on: van's back wheel"). **The screenshot stays**
   (the user, 2026-12-01): every stuck or failed step also takes a shot of that moment from an angle that shows it, and
   the AI LOOKS at it first; the reports only support the picture (CLAUDE.md "Debug with pictures"). Standing still is
   allowed only where the step says so (waiting for a door). The long step limits stay only as a safety net: 3x the
   time MEASURED on the first clean run, never guessed.
2. **REPLACED 2026-12-01 (evening) by the TEST SPEED, built and proved (the user: A):** every wait shorter AND every
   mover faster by ONE factor k, so the proportions hold (cooling 10 s -> 5 s, the 5 s walk back -> 2.5 s): one switch,
   `PlayTest._ts_set(k)` = `Engine.time_scale = k` with the physics ticking k times as often (every step still 1/60
   game s; k/60 s steps made a jug on the 9 % grade jitter). The game timers that read the PC clock moved to
   `GameClock` (the game's own clock) first. Drives and handling tuning stay 1x; the user's real-time play-test
   catches the fine-timing bugs. Proved in gym `ghat` (`tools/method/tscale_run.sh [plant scenario]`): 1x vs 2x,
   5 / 5 checks SAME, 5 / 5 plants DIFFERENT. Still to do: a per-step `"speed"` in the walks (v8 build).
   The dial below (movers only, clocks 1x) is NOT built: it broke proportions and saved ~5 %.
   OLD: **A speed dial per step, not the engine** (the user's way): movers (walk, drive, creature move) run at 2x; clocks
   (fuel, breath, storm, hearing) stay normal, so nothing reads the wrong time. A step whose puzzle cares about speed
   (a van jump, the storm) is set to 1x. **Set when the puzzle is built or tuned** (the user, 2026-12-01): whoever
   builds a puzzle knows which sections care about speed (the speed ramp vs a normal drive), so those steps are
   written as 1x in the walk from the start. **Self-tuning for the cases nobody foresaw:** a step that fails at 2x is replayed at 1x from its save point;
   passes at 1x -> a speed-made fake failure, that step is marked 1x for good; fails at 1x too -> a real bug. The AI
   sets and re-sets the dial as it goes. Videos may be sped up the same way (the user: fine).
3. No video shortening (the user: not needed).
4. **Creature call** (the user: A): in a test that isn't about HOW the creature finds the players, it starts near them,
   so nobody waits minutes for it to wander over.
