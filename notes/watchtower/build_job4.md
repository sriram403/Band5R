# RESUME (2026-12-02, main thread; read this first, it overrides "The job, in order" below)
The first job-4 builder was stopped by the user mid-walk (~1 AM). You are a FRESH builder carrying on.
- **Done, committed (do not redo):** step 0 (a-d) in `77a9177` + `65ffa8d`; step 1 (the 6 L8 rows PROVED, edges
  3/6/7/9 built, 4/4 + 4 plants PROVED, the mid-puzzle load back to the road) in `e35df0b`.
- **The stopped builder's uncommitted walk set-up: KEPT** (main thread read it; committed with this RESUME):
  `MoverWatch.gd` (a respawned creature's goal keyed by instance: fixed a false stuck), `CoastWatch.gd` (shells named
  `TowerShell<k>` so save points restore them), `PlayTest.gd` (+352: the `tw_*` walk helpers), `tools/live/make_tower.py`
  + `tools/live/tower.json` (walk `tower`), `notes/watchtower/focus_walk*.log` (keyboard watch of the first walk tries:
  the game held the keyboard 1 ms at most, never above the user's window), 4 new mistake-log entries in
  `notes/ROUGH_NOTES.md` (read them: the walk runs at 1x; `tools/live.py --gate-check` before a trial).
  None of it is proven yet: the MoverWatch change touches every walk's stuck watch, so step 2 covers it too.
- **Where the walk got to:** its last try passed steps 1-4 (drive in, stop at the lay-by, both out, the note) and was
  in step 5 (the lobster pots, binoculars) when stopped. Live log: `appdata/playtest/FindingNaresh/live/walk.log`,
  save points in `.../live/points`.
- **`job4_report.md` has only its header**: fill it (the first builder's game minutes are unknown; start the tally at 0
  and say so).
- **Carry on from step 2** (the scoped all-systems check + the ghat hearing / throw scenarios, lane b), then step 3
  (walk `tower` at 1x, resume from the failed step, never step 1; the first clean walk is also the keyboard check), then
  step 4 (ONE clean recording, `--fresh`). Budget for what is left: ~3.5 builder hours, ~90 game minutes; at 80 % stop
  at a clean commit and report.

# Build job 4 of 4: puzzle #7, the coast watchtower: the open items, the walk, ONE clean recorded run

You are a fresh Claude builder. You build exactly what the spec says; you add no ideas of your own. Anything you had to
change or could not do goes in your report.

## Read-only / do-not-touch
- Work ONLY in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev` (branch `g16`). Never edit anything in `...\main`.
- Leave `dev\notes\tscale\*`, `dev\meter_held_build*.log`, `dev\nextprompt.txt`, `dev\notes\focus\`,
  `dev\notes\speed_research\held5*_proof\`, `dev\notes\speed_research\trial3_blind\` alone (not yours; never stage them).
- No push, no merge. Commit after every sub-step, `git add` each file by name, read `git diff --cached --stat` first,
  message ends with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Do NOT change where the map falls (it falls at the pile; polish stage). The hides' look is the polish stage too.

## Read first, in order
1. Load the skills by name: game-dev, testing-and-verification, first-principles-solving, project-memory.
2. `dev\CLAUDE.md` (the user's rules; obey them: watch every run, debug with pictures, the check list grows, built for
   humans, lived in, nothing floating, nothing on C:).
3. `dev\notes\watchtower\spec.md` (sections 3, 4, 5 and the last section "REVIEW AMENDMENTS", which overrides the rest;
   scope = LEAN), `dev\notes\watchtower\review_gpt.md` ("Apply:" texts binding).
4. `dev\notes\watchtower\job3_report.md` (its "What job 4 must know" is binding) and job 2's / job 1's reports' open
   items; the last entries of `dev\notes\CHANGE_LEDGER.md` and of "Assumed -> reality -> fix" in `dev\notes\ROUGH_NOTES.md`.
5. `dev\notes\TESTING_METHOD.md` v7 + v8 (walks, resume from the failed step, save points, `record_walk.sh`).

## The user's decisions for this job (override the spec)
- **The video = ONE CLEAN run of walk `tower`, no mistakes in it, no mistake clips.** Mistakes and their consequences
  are proven by the scenarios' checks + pictures; the user tries them in their own play. So the spec's walk
  `tower_mistakes` and the amendment's "short 1x clips of each mistake" are DROPPED.
- `cw_ramp_window` stays a recorded MEASUREMENT (safe window ~67 s vs a crouch-pace climb 18.9 s), not a proved check:
  no plant could make it fail. Mark it so in the manifest / ledger ("measured, uncertified"); do not spend more on it.

## The job, in order
0. **Fix list from the main thread's look at job 3's pictures** (each: fix -> picture from where a player stands,
   LOOKED AT -> a check that fails on it where a number can catch it -> ledger):
   a. `_shots/test_cw_pin_bino.png` (22:55) still shows the binoculars' zoom label ("4x [RB X LB]") printed over P2's
      controls line. Maybe a lane-b planted run overwrote the clean picture: retake it on a clean run, look; if it still
      overlaps, the fix did not hold: fix it for real (`cw_bino_label` must fail on today's picture's layout).
   b. `_shots/test_cw_walk_off.png` shows no keeper at all: retake (it walking off into the mist, eyes fading) and look.
   c. `_shots/test_cw_gulls_flush.png`, left side: the sea mist shows as pale see-through slabs with HARD straight
      edges cutting across the tree trunks: it reads as boxes, not mist. Soften it so no straight edge shows from any
      spot a player stands (realistic, nothing programmatic). Pictures from the road, a hide and the deck.
   d. Plant `throw_hits_self` was caught in 1 of 2 planted runs: a "random" result has a condition. Find it (log the
      state of everything involved until the two cases differ), make the check reach it every time, prove it twice.
1. **Before the walk:** the 6 L8 rows not yet proved (job 3 report, L8); the edge cases 3, 6, 7, 9 of spec section 3
   (each built -> check -> plant proved FAILING planted and PASSING clean), including amendment 9's road reset (a
   mid-puzzle load puts the van and both players back at the lay-by, even if the van was driven far).
2. **The general changes job 3 made touch other puzzles** (throws pass the thrower, the binocular label, the keeper-only
   engine hearing, the event hearing steps): run the scoped short all-systems check (amendment 14) and the ghat creature
   scenarios that cover hearing / throws, lane b; any failure: fix or report.
3. **Walk `tower`** (spec section 5, with amendments 8 and 10 and job 3's notes 2-5): starts by driving in at 1x and
   STOPPING at the lay-by (engine off, no driving on); real inputs throughout; the pin on sand (e.g. world (1872, 268),
   after the binocular holder has looked at the lighthouse); the shell thrown from ~8 m closer than B3; ends back at the
   van after the keeper leaves. `tools/play_walk.sh tower` until clean; a failed step resumes from that step (the
   tools' default), never from step 1. Every `max` becomes 3x the measured time after the first clean run.
   **The first walk is also the keyboard check:** confirm (the focus watcher) that the game never took the keyboard
   from the user's window during the walk; note the result.
4. **ONE clean recorded run:** `tools/record_walk.sh tower --fresh`, 1x, only the puzzle. Watch it while it records
   (every few seconds: step, movement, errors; off plan -> stop, look). Then watch the video yourself: a frame grid
   (`fps=1/10`), frame by frame around the beam pass (step 4) for mist / beam flicker, the gulls, the pin, the
   walk-off. A take with a mistake in it is not the video: fix and re-record (resume joins allowed only at step starts,
   say where). Copy the final video into `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\appdata\videos\` with a
   clear name (`watchtower_clean_<date>.mp4`).
- Pictures: lanes share `FindingNaresh/_shots`; copy clean pictures to `dev\notes\watchtower\shots_job4\` before any
  lane-b proof runs.

## How to run (in `dev`)
- Scenarios: `tools/run_test.sh <name,name>`; live looks: `tools/run_test.sh live` + `python tools/live.py ...`; a
  second game `LANE=b`; proofs `LANE=b python tools/method/prove_cw.py <scenario>` (one per call, `CLEAN=<log>` reuse
  only while that scenario's test code is unchanged). Compile first; **never edit files a running test loads** (job 3
  slipped here once).
- Pad tests call `boot._on_joy_changed(0, true)` first; `_cw_calm` cancels every take (call the keeper first).
- **Watch every run every few seconds**; off plan -> stop it, take a picture, look.
- 2-3 failed fixes on one issue -> a bench, causes from the most obvious down. A loop with no gain -> stop and report.
- Every "assumed -> reality" slip into `dev\notes\ROUGH_NOTES.md` at once. Edit files with Edit / Write only, never
  Python through a shell heredoc, `cat >>` or `sed -i`. Keep a running tally of game minutes in your report file.

## Budget
About 5 builder hours and about 120 game minutes (the 1x walk and recording are long). At 80 % of either, stop at the
next clean commit and report. Record game minutes, wall minutes, CPU load and concurrent runs apart (amendment 14).

## Report
Write it to `dev\notes\watchtower\job4_report.md` (commit it), and give the same as your last message, short and plain:
per item done / not done, checks and plants PROVED / NOT PROVED, the walk's result (clean? which steps resumed?), the
keyboard check, the video's path and length, **a table of the video's step times (mm:ss) with what to judge at each**,
the pictures you looked at and what you saw, what you changed from the spec and why, commits, game minutes and builder
time, and anything still open.
