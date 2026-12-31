# Finding Naresh: build checklist

Pushed to GitHub with the work (since 2026-09-24, for safety).
`[x]` done and tested · `[~]` being worked on now · `[ ]` not started.
Updated live as each small step lands (sub-steps are added under an item while it is
being built and tested), so this always shows where the work is right now.

## Right now
- [ ] LAST OF ALL, once the whole game is finished (the user, Dec 30): online. Do not build or test it before. Begun work: branch `l16-online`.
- [x] Radio hill speed, 50 to about 130, Dec 22. Local g22. See jobs16/hill_speed.md.
- [x] g22 joined into main, Dec 22, local. #12 to #16 and the hill speed.
- [x] Final polish, part 1: the F1 test menu. Approved and pushed at ee7e0b2, Dec 22.
- [~] Final polish, part 2, from the start: the user plays and says what to change, the start up to the first puzzle first. notes/polish/04_from_the_start.md.
      - [~] List 1 (menu, closed roads, sky, home, van, traffic): built Dec 23, waiting for the user's play.
      - [~] List 2 (van buttons and dials, traffic, tree, loading, online menu): built Dec 23, waiting for the user's play.
      - [~] Test speed: go through every test (starts, waits, cost a step). First pass in the ledger, Dec 23.
      - [~] List 3 (lag, doors, houses, wheels, crashes, Town Fuel, nail road, tyre change): built Dec 23, waiting for the user's play.
      - [~] List 4 (35 points, up to the windmill road): built Dec 23, waiting for the user's play.
      - [~] List 5 (24 points: start, save, traffic, side roads, pick-ups, tyre, petrol, windmill place): built Dec 23, waiting for the user's play.
      - [~] List 6 (19 points: loading words, indicators, overtaking, drivers' tempers, horn, speeds, jams, shop, off the road, gears, nails, nuts, windmill): built Dec 24, waiting for the user's play.
      - [~] Racing wheel, pedals, gear stick, clutch: built and tested Dec 25 with a pretend wheel, online too; waiting for the user to set up the real wheel. Force feedback: not there, maybe later.
      - [~] Wheels and virtual sticks ignored, "Players use" in Settings: built Dec 25, waiting for the user's play.
      - [ ] The truck that cuts in and brakes: its test (`lorry`) expects the old version and fails; bring it up to date, then see whether the scene still works (Dec 25).
      - [~] Traffic alone: demo yard built Dec 25 (TrafficDemo.bat); next: the user plays it, then side roads two cars wide or the like, and find where cars drive into each other.
      - [~] Three junctions (easy, medium, hardest) in the demo: built Dec 25, waiting for the user's play. Then: one becomes the wedding.
      - [~] Jammed junctions in the game, home to windmill (3 required, optional ones, 33 variants, longer road): built Dec 25, waiting for the user's play. Then: a job for both players (their word), online, a whole drive by keys.
      - [ ] lorry_world: the truck needs longer than the 45 s the test gives it (fails on the old road too).
      - [~] Drivers that speak and react, head-on by character, calls for help, thanks: built Dec 25, waiting for the user's play. Then: bigger knot (their yes), send it online.
      - [~] Lists 13 and 14 (the opening): built Dec 28 to 30 on branch list13 (copy: join13), waiting for the user's play. Then: into main, their yes before a push.
      - [~] List 12 (van repair, P2 pouring, lost tape, keys, right-mouse gears, bonk unlock, any device either side, top/bottom view and phone, P2's waiting time): built and tested Dec 26, branch pc/2026-12-25-list12, waiting for the user's play. Open, older: easy junction by hand (t1_three), ramp shutter and steering pull, l6_jamgame needs rewriting; player 2's snow game is not sent online.
      - [x] Pull request #9 merged into main, Dec 28, after the new check (tools/regression.sh): nothing lost up to the windmill.
      - [ ] From that check: hand signs (l7_obey) and the truck driver's head (l8_looks) fail, on the old main too: game or test? l12_view's script error (line 70); l12_van's limit 7 cm too tight; three small points in the ledger.
      - [~] List 11 (roses only for saving, 21 petals, bookmark on leaving): built Dec 24, waiting for the user's play.
      - [ ] Tests: start every run on automatic gears (a gear test leaves "manual" in the lane's settings.cfg).
      - [ ] Suggested: open up some of the roadside houses (solid blocks now) so petals can hide inside; proposal first.
      - [ ] List 6, not sent online: indicators seen, mud, the jam, drivers' tempers. opening_full not run with it.
      - [ ] After List 5: win back the frame rate (was 90 fps and 1 % slow frames, now 74 and 8 %; left: the first 2 s and the last stretch of the first drive); the fast car does not always come (l5_traffic); send the switch house door, the loose wheel and the fast car online.
      - [ ] List 4, 12: the car that catches the van pulling off from the station (Traffic.PULL_OFF is false: it arrives too late).
      - [ ] Sea in the map picture shows bands; smoke puffs are coarse grey balls close up.
      - [ ] Later, whole game (design only): search rooms and buildings for coolant and cans; nails or a sharp branch puncture again.
      - [x] Horizon stutter: far places were drawn piece by piece; joined (FarJoin.gd), measured on a quiet PC, Dec 23.
      - [ ] The first 3 s of driving off still have 30-40 ms frames (physics 20-30 ms).
      - [ ] Ramp hut: the climb works (ramp_climb, 5 of 5); the old `ramp` test sets P2 down inside P1, move that spot.
      - [ ] Tyre change is not sent to the other PC in online play.
      - [ ] Everything on the screen becomes physical (goal line, hints, warnings).
      - [ ] Next, the user Dec 23: correct the old rules, test scripts and test methods (swarm allowed), while they play.
- [ ] Final polish, part 2, puzzle 1, the windmill: the user wants this puzzle CHANGED (Dec 28), after the stretch before it; how is not decided. The Dec 23 proposal is unanswered. notes/polish/03_puzzle_02_windmill.md.
      Development blocks in white, black and red from here on, red only at the focal point.
- [~] The new opening, approved Dec 28: design/OPENING_NEW.md. First the sledge and the first jam, in the gym.
- [ ] Chests from abandoned places that only Naresh opens (the user, Dec 28): design/CHESTS.md, after the opening.
- [ ] The coolant puzzle gets replaced by a new co-op puzzle (the user, Dec 28). PARKED by them, first everything before it gets polished. Two ideas: design/COOLANT_NEW.md.
- [x] Final polish, part 2, puzzle 2, the coolant (at the water works): approved Dec 23. Done as: nine fixes, round 3 (the blockage, sounds, white blocks) and round 4 (the mistake teaches the kick) built.
      notes/polish/02_puzzle_01_water_works.md. Push approved Dec 23.
      - [x] Round 3 played by the user, Dec 22: finished it, but had to ask how.
      - [x] Round 4: built and tested, see RESULTS R4 in notes/CHANGE_LEDGER.md.
      - [x] Round 4: the user's OK, Dec 23.
- [ ] Final polish, part 2: the 16 puzzles in order, texts, hints, messages, flow.
- [x] commands folder removed, archive deleted, main pushed at 5766a40, Dec 22.
- [ ] Ask the user: the one full run of the whole game.
- [x] #16 Radio mast, Call Home. Built 2be1651, approved Dec 22 ("okay all good here"). See notes/jobs16/checks.md.
- [x] #15 The Last Lamp approved Dec 22. Local 19df9df. See notes/jobs15/checks.md.
- [x] #14 Estuary bridge approved Dec 20. Local 6b899e7. See jobs14/checks.md.
- [x] #13 Salt pans approved Dec 19. Local de27f3d. See jobs13/checks.md.
- [x] #12 companion flow on g22. home12 passed rescue through departure.
- [x] User moved on after #12 walkthrough. No merge or push authorized. See jobs12/checks.md.
- [x] g22 real command gym built locally. First Go, shared list, correction,
      solo, manual and reload checked. See [handoff](handoff_village.md).
      Accepted for continuing. Leave g21 separate. No merge or publication.
- [x] #12 Crane gym accepted in ../commands. No merge or gameplay push.
- [x] #12 Workshop accepted on g22. See jobs12/checks.md.
- [x] #12 Harbour layout and blocked van route accepted.
- [x] #12 Combined operation accepted in commands. See jobs12/checks.md.
- [x] #12 Character moments accepted 6a86032. See appdata/videos/characters12.mp4.
- [x] #12 Optional basket rescue accepted 276e068. All local stages accepted.
      Await merge and push decisions. See appdata/videos/rescue12.mp4.
- [x] Minimized spectator for rendered playtests on main and g22. See TESTING_METHOD.md.
- [x] Desktop isolation verified on main and g22. See TESTING_METHOD.md before running older copies.
      See notes/handoff_village.md for existing evidence and limits.
- [x] #11 The upturned boat, g20, 2026-12-12. Approved, merged and pushed at 953c069.
      See notes/boat/job4_result.md and notes/boat/drum_release_result.md.
- [x] **#10 The store shutter / Chai for the Shutter (N1, Bessi beach): APPROVED, MERGED into `main` (`60d10cd`) and pushed (2026-12-10, Gemini 4 Neon high).**
      User watched the `01:12` unbroken clean video and play-tested (`A`), approving merge, push, cleanup, and #11 hand-off.
      Built in ~1 h 35 min across 4 fresh Neon jobs: lived-in Bessi Stores (`6.5x3.4x7.6 m`, tiled floor, bolted chain pulley,
      barred serving window, tea counter/stove/pot/cups/sink, wall recipe card, IOU note, 7 crisp labelled jars incl. Salt
      & Chilli decoys, front-labelled Battery Crate, outside `LOAD / UNPACK` bench, south car park van jump), full any-order
      chai brewing with hidden pot counts, 5 s boil / 11 s boil-over foam & sink rinse, bad-tea runaway dead-center through
      window & whistle recall, perfect chai full-height (`2.25 m`) shutter lift, solo heavy-carry partner step-along, outside
      bench unpack (6 gleaming yellow D-cells, 600 s torches, `#11` hand-off), and Q6=A mid-shut-in reload safety.
      11/11 planted-bug proofs PROVED, 8/8 Bessi regression suite PASS (`photo8_world/mech`, `roses9_world/mech`,
      `bessi_jumps`, `shutter`, `boat`, `step_jumps`), unbroken `01:12` video (`appdata/videos/shutter10_puzzle_only.mp4`);
      `../shutter` removed. Records: `notes/handoff_shutter.md`, `notes/shutter/job1..4_result.md`.
- [x] **#9 The Five Roses (Bessi beach): APPROVED, MERGED into `main` and pushed (2026-12-09, Gemini 4 Neon high).**
      User picked Neon after side-by-side A/B vs Claude Opus 5.5 (`../roses`, `g18`), watched the `01:58` unbroken video
      and play-tested (`"all good, ur pics"`). Built in ~1 h 19 min across 4 fresh Neon jobs: cleared sandy footprint
      corridor, coastal dune plaza & east steps, driftwood note, dark weathered stone & glowing crimson roses looming
      through height-stratified white sea-smoke, 5 pure-stone carvings (`windmill -> water -> ramp -> wave -> star`,
      zero text), recessed floor pressure seals & glowing stone channels, flush sky-open crimson 5th-rose bowl, upgraded
      camp (translucent wrapped spare bag with readable `"NEW Rs 1499"` tag, connected 3-leg tripod camera with blinking
      timer lamp, two mugs, red-crossed notebook, side packing duffel), fixed `DevMenu` row 9, two sand-crusted carvings,
      Mist Relay leapfrog co-op with 22 s smoke surge & wrong-order blast/whiteout, Q7 mid-puzzle reload, permanent
      Whistle (`Q / L3`), and Naresh's `"Get both of us!"` camera pose. 12/12 planted-bug proofs PROVED, 0 regressions
      (`roses,evidence,bessi_jumps` 50/50 PASS, `photo8_world,photo8_mech,shutter,boat` 28/28 PASS), unbroken `01:58`
      video (`roses_puzzle_only.mp4`), real-walk hidden camp collider bug fixed; `../roses` & `../roses_neon` removed.
      Records: `notes/handoff_roses.md`, `notes/roses_neon/job4_result.md`, `notes/roses_neon/SCORECARD.md`.
- [x] **#8 The photo (Bessi beach): APPROVED, MERGED into `main` (PR #7 `32591bd`) and pushed (2026-12-08, Gemini 4 Neon high).**
      User play-tested `"all good on puzzle 8"`, merged PR #7, local `main` synced & compile-clean, `../photo` worktree
      removed per user OK. Built in ~1 h 42 min across 5 fresh Neon jobs: lived-in ~565 m beach, south car park + bollards,
      radio stall + note, 3 look-alike kiosks + 4 masted boats + sand clues, stone ledge, fixed red-banded lighthouse,
      rolling surf, un-photobombed photo, split-screen phone UI + zoom + viewfinder + side-by-side review + gallery +
      low battery & 10 s van charger, invisible 2 s buried stone button waking Five Roses, permanent camera flash dazzle;
      10/10 planted-bug proofs PROVED, legacy `beach,photo,roses` 3/3 PASS (`125-136 fps`), unbroken `02:05` video.
      Records: `notes/handoff_photo.md`, `notes/photo/job*_result.md`.
- [~] **ONLINE CO-OP TEST (2026-12-05, branch `pc/2026-12-05-online-coop-test`, MERGED into `main` 2026-12-10 on the user's ask): built and
      measured; still waits for the user's look at the video** (`appdata/videos/net_test_lag200.avi`). Two windows on this
      PC over localhost (ENet), the host runs the game, the joiner sends controls and draws the host's snapshots.
      All three runs (fake round trip 0 / 100 / 200 ms) passed the whole script: walk, a 972 m lap with P2 riding,
      P2 drives, P2 holds the shutter while P1 walks through, shutter drops after. Measured (NetAnalyze): the van on
      P2's screen 98 / 148 / 198 ms behind (1.3 / 2.0 / 2.6 m at 48 km/h), 1.7-1.9 % uneven frames, 0 starved;
      P2's own key to moving on P2's screen 144 / 256 / 375 ms, throttle to the van moving 236 / 322 / 378 ms;
      ~33 KB/s host to joiner. The user chose Steam friend invites (GodotSteam, Spacewar 480) for later: the seam is
      `NetCoop._make_peer()`. Not done: Steam, everything outside the snapshot (sounds,
      speedometer, mirrors, Naresh, creatures, story, saves, menus). Ledger entry 2026-12-05.
  - [~] **No input delay for P2 (2026-12-05, same branch): built, checks pass at 0 / 100 ms; waits for the user's look
        at `appdata/videos/net_test_lag200_predicted.avi`.** P2's PC moves P2 at once (prediction, host corrects) on
        foot and runs the van itself while P2 drives (option a; option b measured 202 ms / wobbly at 100 ms).
        P2 forward -> moves on P2's screen 13 ms at 0 / 100 / 200 ms lag (was 144 / 256 / 375 to 10 cm, now 40);
        throttle -> van moves 104-112 ms (P1 locally 122). Corrections: 0 on foot, van under 1.2 cm. Passenger view
        unchanged. Plant-back `--nopredict` fails the checks. Parked: `notes/ONLINE_FUTURE.md`.
- [x] **NEON TRIAL: the tower walk finished by Gemini 4 Neon, merged into `main` and pushed (2026-12-05, user OK = A).**
      All 18 steps passed in one unbroken fresh 25 fps recorded take (`tower_20261204_234038_6040`, `DONE` in 573 s,
      0 contacts, 0 alerts, stealth unseen); clean menu-trimmed video `adopt/appdata/videos/tower_puzzle_only.mp4`
      (9:33) inspected end to end and approved by the user (A). 0 game-code edits, 4 fresh Neon children, ~1 h 46 min
      active wall time, 48.8 meter game min, 0 Claude asks, 0 GPT reviews; 2 unreachable patrol rows retired per user
      OK. Merged `adopt` (including `g16`) into `main` (`d36227d`), compile clean (0 errors), pushed to GitHub.
      Full scorecard: `notes/neon_trial/handoff_neon.md`, `notes/adopt/adopt_result_C.md`.
- [x] **ADOPTION JOB: pathfinding + staged resume (merged into `main` via `adopt` `d36227d`, 2026-12-05).**
      (0) **Fix-up 4 into main ON ITS OWN, DONE:** a FAIL now ends a walk's `until` wait (branch `untilfix`);
      plant `until_ignores_fail`, check `v8fix/until_fail` PROVED (clean 16 game ms to the end, planted 18.9 s;
      swapped pair NOT PROVED); ledger entry; ~1 game min (meter `extras/referee/meter_main_untilfix.log`).
      Next: (1) one plan for the rest from a fresh Claude child (work account) -> GPT Astra review -> referee ->
      builder in its own copy -> GPT + fresh Claude result reviews -> report per part.
      (1) **PLANNER STARTED ~11:58 (PC clock)**, fresh Claude Opus 5.5 high, WORK account, fast off; task
      `notes/adopt/plan_task.md` (`41a05e6`) -> `notes/adopt/adopt_spec.md`; ~45 min, no games. Next: GPT Astra
      6.2 high (work Codex, Standard) review task `notes/adopt/review_task.md` -> `adopt_review_gpt.md`.
      **SPEC DONE** (`c59273d`, `notes/adopt/adopt_spec.md`): order S -> C0 (2nd fresh tower run) -> B (resume
      fix-ups) -> A (pathfinding, the game changes) -> C (tower walk); full ~8.75 h / ~120 game min, lean ~6.25 / ~85;
      U1-U3 for the user. **GPT REVIEW IN** (`adopt_review_gpt.md`): keep both; stricter proofs; 5 fact fixes (keeper
      agent never bound to its map; stop-script cause unproven; compare tool; the staged-retry command; bake
      sources); cost 4.9-9.2 builder h / 87-142 game min, chain 7.65-11.95 h. **Applied as spec §12 REVIEW
      AMENDMENTS F1-F5, R1-R25** (`cb31a81`; disputes none). **BUILDER 1 STARTED** (S + C0 + B, test tools only;
      fresh Claude Opus 5.5 high, work, fast off; task `notes/adopt/build_S_C0_B.md`; ~2-3.3 h, ~30-45 game min,
      caps 4 h / 48 game min); meter `extras/referee/meter_adopt_b1.log`. U1-U3 asked (my picks A, A, A); needed
      before builder 2 (part A, the game changes). **The user: "ur picks" -> U1-U4 all A** (keep the faster
      keeper; full with a stop at steps 10-12; route round a ground bump, carry to POLISH; off the map the keeper
      keeps chasing). Role view agreed: part A may be built (spec §11).
      **BUILDER 1 DONE ~13:25** (1.3 h, 35.6 game min; `adopt` `34ca2e9`..`8a42121`; result
      `..\adopt\notes\adopt\adopt_result_S_C0_B.md`): S, C0, B3, B4, B5 PROVED; stopped at B's 80 % line, so B1, B2,
      R9 not started. **C0: 2 / 2 fresh runs fail at step 10** after the box snag, spots 3.25 m apart; the picture:
      crouched P2 pushes the box into P1 behind B1's fallen wall (the partner, a walk-route item for part C, not a
      bump). New tool bug found + fixed: `stop_lane.sh a` blind to lane a. Snag hook counts the floor (fix noted).
      **Next, side by side (~13:35):** (a) PORT child (`notes/adopt/port_toolfix.md`, copy `../toolfix` from main):
      `0d7f504`, `6133318`, `00a4f2e` to main, proved there; meter `meter_toolfix.log`; then the referee
      fast-forwards main + pushes. (b) BUILDER 2 (`notes/adopt/build_B_rest.md`, in `adopt`): B1, B2, R9, the snag
      verdict; caps 3 h / 40 game min; meter `meter_adopt_b2.log`. Then GPT + fresh Claude review S..B, then builder
      3 (part A).
      **PORT DONE ~13:38** (14 min, ~7.5 game min): `toolfix` `56db872`, `2638abf`, `f33dd42`, `8e105b5`; every
      clean case PASS, every plant run FAIL (case 6 planted now redone: caught); stop-check cases 2 / 4 use main's
      `gateprobe_clean` (main lacks the tower helpers `snagsmoke` needs). **Merged into main (`d539710`) and pushed.**
      Worktree `../toolfix` left in place (removing it = a delete: ask the user).
      **BUILDER 2 DONE ~14:05** (~1 h, 24.2 game min; `adopt` `d7feac8`, `cbc2d2f`; result
      `..\adopt\notes\adopt\adopt_result_B_rest.md`): B1 worn-box start, B2 compare tool (6 controls exact), R9 review
      gaps, snag verdict (floor = support; full mask), side picture not from inside a hull: all PROVED. Found + fixed
      two ghat restore gaps (the van's cap-blow count not restored; the hold kept the van cooling). Open: (1) the ghat
      walk's note step failed 1 / 4 fresh runs, no "[E]" prompt on screen, cause not traced -> **PARKED (the user,
      2026-12-04): not now; fix it only if it shows up in the user's own testing** (Polish stage list below); (2) the shot_side inside-a-hull fix reaches main with `adopt`
      (its proof needs the tower helpers main lacks; only the snag hook has shown it). **BUILDER 3 STARTED ~14:07**
      (part A, the game changes; task `notes/adopt/build_A.md`; caps 5 h / 53 game min; meter
      `meter_adopt_b3.log`). **DIED AT ONCE on the work account's 5-hour limit (reset 15:10): no commits, no runs.**
      The user (15:41): new thread -> it restarts builder 3 from the same task file (handoff LIVE STATUS 15:45).
      **New thread started; the user (change): do NOT start builder 3 yet: an update first, then DISCUSS building the
      rest; no child until the user says.** Update sent (spent ~4 h AI / ~68 game min; left: builder 3 2-3.5 h /
      25-40 game min, reviews ~45 min / 0, tower walk to the step 10-12 stop ~1-1.5 h / 25-35 then the rest + video
      ~1-1.5 h / 25-35, ghat note job ~0.5-1 h / 15-30). Waiting on the user's discussion.
      **The user (~21:05 PC clock): (1) the PERSONAL account for both the referee and the builders** (GPT stays on work: Astra
      only there); same-account risk -> a timer to the reset when it runs low. When building starts, the referee
      moves to a new thread on personal. (2) Strict vs lighter: asked whether the extra checks ever caught what the
      first didn't. Answer from the result pages + mistake log: YES, 5 times (B5 found the lane-a stop bug; the live
      compare found 2 staged-restore gaps; planting showed 3 checks that couldn't fail: snag query blind to layer 32,
      events plant invisible on one point, stop check on the planted walk); the R9 extras found nothing. Pick: strict.
      **The user: A (start part A now, strict, personal).** `build_A.md` unchanged except the account line (part A has
      no R9-like group to trim). Referee moved to a NEW thread on the personal account (~21:10); it starts builder 3.
      **BUILDER 3 STARTED (2nd try, ~21:20 PC clock)**: fresh Claude Opus 5.5 high, PERSONAL (claudeAgent), fast off;
      task `notes/adopt/build_A.md`; caps 5 h / 53 game min (stop at 4 h / 42); meter
      `extras/referee/meter_adopt_b3b.log` + a referee Monitor at 42 / 53 and on a stalled meter. Referee on the same
      account: if the window runs low, a timer to its reset (or the work account), never idle. Next when A is done:
      GPT Astra review + fresh Claude audit of S..A (task files to write), then builder 4 (part C).
      **21:48: 32.7 proc / 19.5 wall game min** (many short plant/clean runs, 2-4 games at once); two games from
      21:44 (cw_navround pid 11780, cw_nav pid 16216) still alive + near idle 5 min later: told the builder (stop by
      pid, trace it on the result page: the B3 orphan bug back?). Cap measure = proc min (stop at 42), both reported.
      Builder found + is fixing: the keeper on nav never reached its round's far corner (K3 / K4 lie past the 52 m
      map edge; it was dragged through a tower leg the map leaves out). Review task files ready (`774f573`).
      **The user (~22:00): "don't fill one subagent's context; many small subagents" + A (a fresh builder finishes the
      rest).** Builder 3 told to finish its item and hand over. **BUILDER 3 DONE ~22:06** (56 min, 44.7 proc / 28.1
      wall game min, ~10 of them two idle games after a parse error; `adopt` `fa529ca`, `46ba768`; page
      `../adopt/notes/adopt/adopt_result_A.md`): DONE A0, A1, A2, A3, A5, A6, A8; PARTLY A4; NOT STARTED A7 (goes to
      part C's walk), A-close. Three new keeper steering rules (route used up -> last bit straight; keeper off its
      map -> old steering; back on -> new route). Open: `p_elem` engine errors at teardown; S2 shell stand; tool lead
      for main = quit when a scenario never starts. **Rest split into 3 small jobs, in a row** (same copy):
      `notes/adopt/build_A_r1.md` (plants re-proved, ~8-12 game min), `build_A_r2.md` (area pass A-close, ~10-15),
      `build_A_r3.md` (chase clip + teardown error, ~6-10).
      **r1 DONE ~22:25** (20 min, 7.2 game min; `adopt` `6a1a6ee`): 6 / 6 cw_nav plants re-proved on the final code;
      the 2 round plants can't fail (fix 2 masks them; fix 1 unreached); NEW: cw_sidestep_short stalls 3 / 5 clean
      (keeper pinned on the chimney's corner; lead: state carried from the chase). Referee picks (no wait): B
      (replace, keep the old rows) + the stall first, on a bench. Order now: **r1c** (`build_A_r1c.md`, the corner pin,
      may change game code) -> **r1b** (`build_A_r1b.md`, a keeper-only round plant + a check reaching fix 1) -> r2 ->
      r3. Meter baseline before r1c: 52.2 proc.
      **r1c DONE** (~23 min, 7.4 game min; `adopt` `a2ac4b0`): cause = the keeper stopped 2 cm from the chimney with
      only the GROUND touching; from there the ground blocked 6-8 / 8 side-step directions, decided by 0.01 mm of
      position (the "chase time" lead was wrong). GAME fix: the side-step starts 3 cm off the ground (`Creature.gd
      _unstick`, shared by every creature). 5 / 5 clean; plant `sidestep_no_lift` FAILS, `sidestep_full` FAILS. Open:
      the keeper still stands 1.5 s before each side-step (referee pick: keep as is, a POLISH note; changing it = a
      design change); other creature scenes not run -> added to r2 (r2 now ~15-20 game min, cap 25).
      **r1b DONE** (~15 min, 5.3 game min; `adopt` `6a23f3d`): round repeatability measured (no-map lap 0.00 %, map
      lap <= 0.7 %, limit 3 %); plant keeper slowed 5 % on its map only FAILS (5.3 / 4.8 %), clean PASS; new last-bit
      scene (goal 0.7 m past the map's edge): clean 0.28 m in 5.7 s, `keeper_no_lastbit` 0.63 m short FAILS; reached
      state counted 28 / 480 ticks. Old rows kept, marked "not reached on the final code" (removal = the user's OK).
      r2 try 1 (2026-12-03 22:49) died at once: personal account limit (reset 2 am). **2026-12-04 13:40, the user:
      no other puzzles' scenes now (one puzzle at a time; the shared side-step change waits in the ledger for the
      milestone / polish run).** r2 trimmed to the tower scenes + the shell stand (~8-12 game min, cap 15).
      **r2 DONE** (13:38-13:56, 14.5 game min of cap 15, the 80 % stop lifted by the referee as every run was short;
      `adopt` `356ed62`): all 13 tower scenes PASS on the final keeper code, 0 failures; the S2 shell stand did not
      hold (TowerShell4 moved 0.88 m in A1) -> frozen stand updated (test data), S2 PASS. Not re-run: nav_bake /
      nav_clear / nav_lastbit (last clean before the keeper fixes; keeper-only changes since: for the reviewers).
      The `p_elem->_root` engine error seen again (end of cw_map, 3rd sighting) -> r3.
      **r3 DONE** (~19 min, ~6 game min; `adopt` `99e6f5e`): chase clip
      `adopt/appdata/videos/keeper_chase_round_chimney_r3.mp4` (3.3 s, keeper rounds the chimney's end, catches P2 at
      ~2.25 s, no pops; still a glide, block-out). The `p_elem` error reproduced 4 / 5 planted, 0 clean, first unpause
      only -> PARKED (the user's new rule: make it work first, polish later; `notes/POLISH.md` "Parked errors").
      **PART A DONE.** Next: the GPT Astra review + the fresh Claude audit of S..A in parallel (no game minutes;
      started 14:25). Part C task C1 written (`notes/adopt/build_C1.md`: route the walk + one fresh producer run;
      C2 = the step 10-12 retries, written from C1's result); C1 starts once the review findings are applied.
      **Reviews DONE (~14:50):** GPT `notes/adopt/result_SA_review_gpt.md` and the audit `result_SA_audit.md` both:
      ready for C AFTER test fixes. Referee merge: **F1** (`build_F1.md`: the held box's contacts count + no unwatched
      ticks during pictures; both reviews) then **F2** (`build_F2.md`: turning by real input, GPT 1; re-run the 4
      plants proved before r1c, the audit). Deferred: staged-comparison gaps (GPT 3: C's staged retries are speed
      only, the proof is the fresh recorded take); frame-rate verdict (GPT 7) -> POLISH parked; porting tool fixes to
      main (GPT 8) at merge. Part C cap: ~60 game min for the part (the audit: per-job caps stopped the part's cap
      binding; A used ~85 of 53). Asked the user: retire the 2 round plants that can't fail (pick A).
      **F1 DONE** (~50 min, ~10 game min; `adopt` `c63cff0`): the held box watched every tick (contact with a wall /
      the partner / a loose item, obstructed, dropped = FAIL; exact ARRIVED); pictures no longer pause measuring
      (chase 137 / 137 ticks); 3 plants FAIL, clean PASS; controls pass. Finding for C: the box scrapes the ramp's side
      ~1.2 s when carried up it (in `build_C1.md`). The "obstructed" rule's plant moved to F2 (needs real turning).
      **F2** (`build_F2.md`) started ~15:00; stopped mid-job on the personal 5-hour limit (reset 16:10; seen 16:45);
      told to carry on 16:45 with its uncommitted edits (1.5 game min so far).
      **F2 DONE** (~75 min, ~15.5 game min; `adopt` `9e32616`): test players turn only by input at a person's rate
      (plant `instant_turn` FAILS on walks, pickups, shell aim); "box obstructed" plant FAILS on the ramp carry; the 4
      stale plants FAIL; clean set passes except the carried-box clear-route check: the box brushes a barrel every
      run now (the old instant turn swung it clear) -> C1 fixes it first (a carrying route profile). P2 starts the
      chase facing away (builder's pick). Next: **C1** (`build_C1.md`), part C cap ~60 game min.
      **C1 DONE** (~50 min, 10.4 game min; `adopt` `bf5b6bd`, `1615b1e`): walk routed, carry profile (1.58 m) PROVED;
      fresh producer passes steps 1-9, FAILS step 10 (the crouched P2's box sweeps two loose shells at its new B1
      stand: test + a game question -> POLISH). Point 9 left for staged retries.
      **The user asked why so slow (~17:55); referee offered A = "make it work first" for the rest (no stop at step
      12, no new proof work except for game fixes; ~2 h, ~8 pm) / B = the old plan (~10 pm); started as A (pick).**
      Next: **C2** (`build_C2.md`, steps 10-18 staged, cap 28 game min), then C3 (the fresh recorded take + video).
      **~18:05 STOPPED by the user** ("stop whatever you're doing ... brainstorming session in a new thread"): C2
      cancelled (~7 game min, uncommitted edits left in `adopt`), games stopped. Next: the brainstorm thread, facts in
      `notes/adopt/brainstorm_time_facts.md`.
- [x] **IDEA TEST 1, Godot pathfinding at the tower chimney (2026-12-02 ~10:50 PM, new thread; the user: "A, continue
      now").** (1) GPT's review applied by the referee as REVIEW AMENDMENTS A1-A10 at the end of
      `../dev/notes/idea_tests/nav_spec.md` (dev `40e904d`; GPT's 3 code corrections checked in the code: right;
      disputes: none). (2) Own worktree `../nav1`, branch `nav1` from `g16` (Godot exes + import cache copied);
      builder task `../nav1/notes/idea_tests/build_nav1.md` (`b096e8b`): lean S1, S2, S3, S4, S8; budget ~2.8 builder
      h, 10-17 game min; checkpoint at 90 min; hard cap 3.5 h / 25 game min. (3) **Builder STARTED ~10:33 PM by the PC clock** (fresh
      Claude Opus 5.5 high, fastMode false, PERSONAL account). Game meter `extras/referee/meter_nav1.log`, watched.
      **BUILDER DONE 23:03** (~29 builder min of 2.8 h; meter 8.0 game min incl. imports, builder counts 4.4;
      `nav1` `a5ae146`, `3686762`, `44e2d95`, `f498c4d`; `../nav1/notes/idea_tests/nav_result.md`). Its verdicts:
      S1 SAME, S2 leg A SAME, S2 leg B YES (today stuck at take 2's spot, side-step; nav round the chimney's end in
      5.0 s), S3 YES 10 / 10, S4 YES (keeper: today 5.4 s + 1 side-step, nav 1.4 s), S8 PASS; no Godot limit;
      bake 15 ms; edit-to-first-input ~31 s x 3. Changes: patch-only parse, 5 cm cell height, "ready" = answers a
      query, the last <= 0.9 m walked straight when the goal is just off the mesh, S2 split in two legs. Game bugs
      seen: a tower shell inside the chimney block; the keeper's side-step at chase speed (~11 m); the tower test's
      "stamping the beach" check fails on g16 too (pre-existing); job 4's report put the step-12 stall on the wrong
      walk. Referee look: mesh hugs chimney + barrel; leg B's 20 chimney touches come from the start pose inside the
      chimney margin (the shell bug). **Reviews STARTED ~23:06:** GPT Astra 6.2 high (work Codex, Standard)
      `nav_result_review_gpt_task.md` -> `nav_result_review_gpt.md`; fresh Claude Opus 5.5 high (personal)
      `nav_result_audit_task.md` -> `nav_result_audit.md` (both in `../dev/notes/idea_tests/`, dev `3e87877`).
      **REVIEWS IN (~23:25), both agree:** test bot **PARTLY** (no stall on leg B 5 / 5, but 20+ chimney contacts:
      the start pose sits inside the margin because a shell sits inside the chimney; step 12's real cost, P1 seen on
      the same open ground, untested), keeper **YES** for the one angle tested (still P2), S1 / S2A / S3 agreed, S8
      refusal agreed (GPT: its 0.5 s timing unproven; Claude: same-tick refusal meets it), the beach-stamp failure
      pre-existing (both). Auditor extras: the bake misses every tree trunk (must fix before real use); the 31 s
      retry is the bench's setup speed, not comparable to take 2's 6:56; rules A7 / A8 broken by the result page.
      (`../dev/notes/idea_tests/nav_result_review_gpt.md`, `nav_result_audit.md`.) Lesson -> testing skill §1 +
      mistake log; idea test 2's task asks for the fixed result template. **Asked the user: adopt pathfinding for
      the bot + keeper (my pick A) once idea test 2 is done.** **The user (2026-12-03 ~00:05): A.** Adoption job
      (after idea test 2's report): fix the shell inside the chimney, bake the tree trunks (colliders on bodies at
      the world origin), keep clearance (no scraping: "arrived with contact" is a failure), keeper nav on with its own
      check + plant (`keeper_no_nav`); then the tower walk with pathfinding + resume. Plan -> GPT review -> builder. Next: idea test 2 planner
      (`../dev/notes/idea_tests/resume_plan_task.md`, fresh Claude, personal): STARTED ~11:30 PM.
      **SPEC DONE** (dev `ae7402d`, `resume_spec.md`): reuses today's save points + one block per point (puzzle
      state, held buttons, held / worn items); a 6-8 line entry per puzzle (creature home, spawn, clock stamps to
      reset, refuse rule, one warning line); S1 tower step 12, S2 tower step 10 P2 carrying, S3 moving van -> one step
      earlier, S4 ghat 14 vs old resume + 16 (pour from held pot, refused today), S5 must-refuse (P1 taken with the
      map), S6 box worn, short vs long pause; 3 planted staging mistakes; own copy `rs2`; test code only. Cost full
      ~6.25 h / ~57 game min, lean ~5.5 h / ~30 game min (planner: maybe 2-5x high). Doubts: no moving starts in
      real walks (a made-up walk ~2.5 game min), step 12 may not fail the same way twice (keeper noise), the
      creature's "dormant" resets it every frame (frozen another way), clock stamps must be reset.
      **GPT Astra review STARTED** (`resume_review_task.md` -> `resume_review_gpt.md`, dev `8f91933`).
      **REVIEW IN, applied as REVIEW AMENDMENTS R1-R6** (dev `ab22ea7`; disputes none): set S1, S3 (short), S4-16,
      S5 (simplified, on the bench), S6 once, an edited bench retry, 2 plants (missing pickup, stale stamp); cut S2,
      S4-14 re-run, map-on-pile, pause sweep; spawn FIRST then restore; no "dormant" hold (zero events during the
      hold, one action after); observe from before the first action in both arms; nearest-first fallback; matched
      timings. Budget ~4-5 builder h, 24-30 game min, report at 36, cap 45. Own worktree `../rs2` (branch `rs2`
      from `g16`), task `build_rs2.md` (`63eee04`). **Builder STARTED ~00:00** (fresh Claude Opus 5.5 high,
      personal); meter `extras/referee/meter_rs2.log`. Then GPT + fresh Claude reviews -> report per scenario.
      **PAUSED 23:43 (personal 5-hour limit, resets 00:50)** after ~16 builder min, 9.8 game min: the mechanism is
      committed (`rs2` `fcd5c3c`, bench producer all PASS); the tower producer ran and FAILED at step 10 (time limit),
      not step 12 as planned (the spec's keeper-noise doubt). **The user (~00:00): "just use this work account"** ->
      the same builder moved to the WORK account (Opus 5.5 high, fast off) and sent "carry on" with that state at
      ~00:01 (the 00:52 one-shot deleted). **BUILDER DONE ~00:26** (~1.0 builder h, 25.7 game min; `rs2` `fcd5c3c`,
      `1ea2bf9`, `82ae490`; `../rs2/notes/idea_tests/resume_result.md`). Its verdicts: S1' tower step 10 (the real
      failure, retargeted) YES, 19.7 s vs 228.5 s replay; S1 + S6 UNRESOLVED (the walk fails at step 10 every time:
      a held box snags at B1's end and is dropped, the game's designed drop, a tower-walk repair item); S3 moving van
      YES (refused, one step earlier); S4-16 ghat pour YES 20.2 s vs ~219 s; S5 map open YES (refused); S1b edited
      step YES; both plants PROVED. Test-code fix: a failure during a waiting step now ends the wait (was in `main`
      too, fixed on `rs2` only). Looks-only: ghat step-16 steam not restored. **Reviews STARTED ~00:28 (both on the
      WORK account per the user):** GPT Astra 6.2 high Standard -> `resume_result_review_gpt.md`; fresh Claude Opus
      5.5 high -> `resume_result_audit.md` (`../dev/notes/idea_tests/`). **REVIEWS IN (~00:45):** all three agree
      S4-16, S5, S1b YES and both plants PROVED; S1 + S6 UNRESOLVED. Split: S1' (step 10) builder + auditor YES
      (one run), GPT UNRESOLVED (the fresh run's fail picture was overwritten, snag lines rotated out of the game
      log); S3 builder + auditor YES, GPT UNRESOLVED (comparison picture from another fresh run). Time saved: GPT
      confirms 208.8 s to the step's wait at tower step 10; "to first input" unverified. Auditor: "fails at step 10
      every time" = ONE fresh run (job 4 take 2 got past step 10); the staged box also touched the hut wall (R4's one
      repeat not done). Fix-ups if adopted: (1) the worn-box start on the bench walk (~1-2 game min); (2) the
      compare tool: ignore total run time, read the event log (a fake "cool104" from the logger restart); (3) the
      stop script that missed a game (3 overruns); (4) the "failure ends a waiting step" fix to `main` on its own
      (a bug in `main` too); (5) keep fresh runs' fail pictures + snag lines (no overwrite). **Asked the user A / B:
      adopt "load still, then trigger" for the kinds of start shown (my pick A, fix-ups 1-5 first).** **The user
      (~00:50): "A, do this in a new thread"** -> idea tests DONE; the adoption job (pathfinding + staged resume +
      fix-ups 1-5) goes to a new thread (handoff LIVE STATUS 00:50).
- [~] **BRAINSTORM ROUND 3 (2026-12-02 ~8:40 PM, new thread): the hut heist + where UE5 is really stronger.**
      Claude's take: `notes/brainstorm/2026-12-02_round3.md` (facts checked: the trial tested no AI brains; UE 5.8
      ships Behavior Tree / State Tree, Perception with hearing, EQS, nav links, Visual Logger, Rewind Debugger, an
      input-injection test helper, Learning Agents; repeats: key + door = #1, sneak + lure = #7; proposed a
      keeper-brain bake-off in both engines, ~3 builder h). GPT Astra 6.2 high (work Codex, Standard) reviewing ->
      `..._round3_gpt.md` (task `..._round3_gpt_task.md`). Then ONE answer to the user. Build nothing.
      **The user (~8:55 PM): Q1 = A (run the small test H1 "heard behind cover" in both yards); the heist is FOR
      THE TEST ONLY, never for the game** (so Q2 is moot: it stays a test scene; built in both engines only if H1
      shows a UE win). **H1 PLAN started ~8:58 PM** (fresh Claude, work account, Opus 5.5 high): task
      `../dev/notes/engine_trial/round2/plan_task.md` (dev `b431808`) -> `h1_spec.md` -> GPT Astra review -> builders
      (UE, Godot, 30 min each) -> the referee plants a secret fault -> blind diagnosis (15 min each) -> report.
      **SPEC DONE** (dev `d6f5763`, `h1_spec.md`): a shed wall + wood stack in the yard's east, near knock 12 m /
      far 18 m vs a 15 m range, 3 check groups each with a plant, shared judge job first (<= 20 min), Godot then UE,
      UE falls back to a hand-written loop after 12 min, "much sooner" = UE <= half of Godot's diagnosis AND >= 3 min
      faster AND the recorder on the path. **Cost miss: ~3-3.5 h wall vs the ~1.5 h told to the user** (told; GPT
      asked to cut it back). Doubts: UE may not fit 30 min; a wrong-range fault is findable by reading source in
      both; 2.9 s cover margin; one sample each. **GPT Astra review STARTED** (`round2/review_task.md` ->
      `h1_review_gpt.md`, dev `7fafe3c`).
      **GPT REVIEW IN: REWORK -> applied by the referee as REVIEW AMENDMENTS R1-R7 at the end of `h1_spec.md`** (dev
      `7ca38c5`): 90 active min from 21:25 (H0 14, Godot 23, UE 23, referee fault 6, diagnoses 10 + 10, GPT 4); reuse
      the existing HUT (no new walls); UE arm must run a real Behavior / State Tree, stop at 12 min without one (no
      hand-written fallback); the secret fault = sealed (referee only, written here after both diagnoses); timeouts never win.
      (First GPT reviewer stopped on skill loading: task fixed, mistake log.) **H0 STARTED ~21:27** (work account,
      `round2/tasks/h1_H0.md`); builder tasks ready (`h1_BG.md`, `h1_BU.md`, dev `db4b470`): Godot next, then UE.
      **H0 DONE 21:37 (~13 min, 2 parts):** hut-only cover failed (the hut sits inside the round) -> referee ruling ->
      the planner's SH / ST layout frozen (`trial_geom.H1`; geometry check ALL PASS, margin 4.44 s, closest 7.28 m),
      cases + 3 plants + fixtures 8/8 + 3/3, `YARD_DIR` launcher override; trial branch `h1_judge` `741d132`.
      **B-G (Godot builder) STARTED ~21:38**, cap 23 min (work account).
      **B-G DONE 21:46 (~9 of 23 min):** H1N + H1F clean PASS, TABLE PASS, 3 / 3 plants PROVED (trial branch
      `h1_godot` `50ad6ee`; `results\godot_h1_clock.md`); hearing setup ~1.5 min; 1 retry (its own shot timing).
      Judge nit: the plan view doesn't draw SH / ST. **B-U (UE builder) STARTED ~21:48**, cap 23 min.
      **B-U DONE 22:08 (~21.6 of 23 min):** H1N + H1F clean PASS, 3 / 3 plants PROVED, Behavior Tree built in C++ at
      run time, recorder file in every run (`results\ue_h1_clock.md`); 2 retries (tree property, tree restart).
      **Referee R5 ruling: PASS** (a real tree ran its Listen task at 21:55:52, inside 12 min; first correct listen
      16 s after the mark, the rule was "stop without one", it had one). Sealed fault planted in both copies (same
      fault, same pointer quality in both handovers; failing runs Godot 22:09, UE 22:18; leak check clean).
      **D-G (Godot diagnosis):** first try on the work account died at once on its 5-hour limit (resets 11 PM;
      nothing touched, clock not started) -> **restarted ~22:25 on the personal account** (`..\diag_h1\godot\TASK.md`,
      cap 10 min); D-U after it.
      **D-G DONE 22:24:44: right cause in 28 s** (the keeper's own decision line printed the wrong loudness; no game
      run needed). **The sealed fault, now opened:** a crouched P1's knock had loudness 0.75 instead of 1.0 (range
      11.25 m < the near knock's 11.95 m), same one line in both copies. **D-U SKIPPED (referee, ~22:27):** under the
      frozen rule UE could no longer win (half of 28 s AND >= 3 min faster is impossible), so its 10 min of scarce
      usage buys nothing that changes the result; the user can ask for it (the UE copy stays sealed and ready).
      **H1 RESULT: NO UE WIN.** Both engines built it inside the cap (Godot 9 min, UE 21.6), both pass, same
      player-visible behaviour, all plants caught in both; the diagnosis race proved only that our own decision log
      makes this fault class trivial in either engine (mistake log). Per the frozen rule: **Godot stays**, the big
      engine question stays closed; the heist stays test-only and is not built. Next: back to the Godot work order
      (idea test 1 = Godot pathfinding at the tower, the lean S1-S4 + S8 plan GPT cut to ~2.8 builder h), after the
      user's OK.
      **The user (~10:35 PM): A = start idea test 1 NOW; and save the heist as a model benchmark** -> DONE:
      `D:\mine\Agentics\T3_Code_Works\FutureModelTestTasks\keeper-heard-behind-cover.md` (4 tiers: hearing in Godot,
      the same in UE, the full heist, a hidden fault) + `.GRADER.md` (Opus 5.5's times, traps, better faults) + `.KIT\`
      (start yards from the frozen commits, judge, spec), local git `8a4ce91`. **Round 3 CLOSED.** Moved to a new
      thread for idea test 1 (`notes/handoff_watchtower_build.md` top).
      **GPT IN (~8:50 PM), Claude took every change; both agree:** (1) the heist keeps the user's pick: gravel +
      silent slabs + crouch + P2's pebble (P2 chooses WHEN / WHERE to pull the search away; throwing is a game-wide
      ability, not a puzzle repeat); no leaves, no plank, no gate bolts; the exit = a two-hand gate (P2 lifts the
      bar, P1 turns the key: the way round #1's key + door). (2) Three keeper rules: waiting still must NOT always
      win (a second hiding spot where waiting gets you seen); walls don't stop hearing (no "inside = safe"); the
      bell sends the keeper to the HOOK, it chases P1's current spot only after a new sight / sound; the ladder
      window is read from seeing it climb, not a guessed 4 s. (3) Real key / stick presses stay (UE's action
      injection skips key binding + device routing: the C4 bug class). (4) Player AI deferred until the engine is
      settled; when built it never sees through walls, its catch rate describes the bot, check 1 success + 1 failure
      before 20-50 runs (20-50 x 6-10 min = 2-8 h of play). (5) NO full keeper bake-off (3-5 h); instead, if run:
      the smallest test = "P1 makes a sound and slips behind cover: does the keeper go to the sound and search
      there?" in BOTH existing yards, UE with its own hearing + tree, Godot its normal way; caps 30 builder min per
      yard + 15 min blind diagnosis of a planted wrong-hearing-range bug per engine; scoring rules frozen before
      the clocks; unfinished = inconclusive. Reopen the big engine question only if UE shows a player-visible
      behaviour Godot misses or a verified cause found much sooner. (6) Godot stays the measured pick meanwhile.
      **Asked the user:** Q1 A = run that small test (~1.5 h of usage incl. plan + review) / B = skip, stay Godot;
      Q2 A = the heist as a bench first in the chosen engine (idea test), real puzzle later with its own proposal /
      B = straight into the game as puzzle #8 now.
- [~] **BRAINSTORM 2026-12-02 (~2 PM, the user + Claude Opus 5.5): testing reset. Decided, NOT built.**
      Facts found: the game uses NO engine pathfinding (0 uses of NavigationAgent3D / NavigationRegion3D /
      NavigationServer3D in 106 scripts, ~58k lines, Godot 4.7); walk players move straight to goals (`goal_set`),
      creatures steer on their own -> the step-12 snag and the keeper stuck on the chimney are the same root cause.
      GPT live play (trial 3): ~13-18 s before its first move, several s per look, ~3-8 wall min per 45-150 s of game
      (~3-5x slower than the game), so it is NOT faster than a script; fast tier untested.
      **D1 (the user): drop "a resumed step must match a fresh run exactly".** That rule (from the speed research, so a
      resume could count as proof) is what forced per-puzzle / per-situation custom restore code (held item, crouch,
      engine on...). Resume is for FIXING speed only; the proof is the final fresh clean run (the video run).
      **D2 (the user's design): resume v2 = "load still, then trigger".** Save at every step start automatically (every
      object's position + its script variables, read generically, no per-puzzle list); on load: put everything back AT
      REST (speeds zero, held items in hands, poses), a short still pause, the bot gets into the step's start position,
      then the step starts and triggers its own action (the creature turns, the run starts). Steps that need momentum
      from the step before resume one step earlier. Est. ~1.5-2 builder h + one check on the tower and the ghat.
      Replaces the stopped `resume_all` plan draft.
      **D3 (the user): GPT is not used for real time or bug hunting now; movement = a script bot while we stay in Godot.**
      Goal now = building levels; the user play-tests. GPT live play stays parked.
      **Open (asked the user, A / B):** Q1 engine: A = trial Godot's built-in pathfinding first (walk bot + keeper, at
      the tower, ~1-1.5 h), UE5 sample only if it fails; B = a UE5 sample scene now too. Q2 order: A = pathfinding trial
      first (it settles the engine question; resume v2 in Godot would be waste if we move), then resume v2, then finish
      the tower walk + video; B = resume v2 first.
      **The user (~2:20 PM): REDO this with both models; from now on every brainstorm idea is argued by Claude + GPT
      first, then one answer** (skill `brainstorm-together` v2 §1b, pushed). Round 1: `notes/brainstorm/
      2026-12-02_round1.md` -> GPT Astra 6.2 high (work account, Standard) reviewing -> `..._round1_gpt.md`. D1-D3
      above stand as the user's own decisions; Claude's facts / picks get re-answered after the review.
      **The user (~2:30 PM): Q1 = A, Q2 = A. Moving engines is a one-time cost: don't weigh it** (if Godot's
      pathfinding fails the trial, the UE5 sample is judged on merit only). **Do NOT finish the tower walk yet.**
      **D4: IDEA TEST first:** prove each idea on a few made-up scenarios (varied, some random, some hard) and report
      per scenario what worked; only once the user agrees do we put it to real use (skill `brainstorm-together` §1c).
      Order: (1) GPT's round-1 review in -> settle the approach; (2) idea test 1 = Godot pathfinding (walk bot +
      keeper) on bench scenarios: plan by a fresh Claude child, GPT review, a fresh Claude builder, report to the user;
      (3) idea test 2 = resume "load still, then trigger" the same way; (4) the user's OK -> put to use -> then the
      tower walk + video.
      **Round 1 settled (GPT `..._round1_gpt.md`): BOTH AGREE, GPT's 4 changes taken by Claude:** (1) no engine move
      case (Unreal saves also need chosen data); (2) pathfinding fixes the ground leg only: test the keeper on its own
      (lure it round the chimney), ladders / jumps need links + a real input, a fixed "costly ground" can't tell WHEN
      to go -> a wait-for-cover rule; (3) drop the "3-5x slower" claim as a number (no same-route race measured; one
      look-to-action gap 3.5 s, 2.5-6 wall min per session) -> script bot anyway; (4) "load still" will NOT copy every
      variable generically (ResumeV1 had to special-case references, timers, hearing, runtime-built children): stage
      the step's start directly (players placed, item in hand, creature ready), no walking into place in the pause;
      can't rebuild cheaply -> start a step earlier; the 1.5-2 h estimate is premature. GPT's shortcut: the nav trial
      starts beside the real chimney; measure minutes from a route edit to the retry.
      **Idea test 1 PLAN started** (fresh Claude child, personal account): `../dev/notes/idea_tests/nav_plan_task.md`
      -> `nav_spec.md` -> GPT review -> a fresh Claude builder -> per-scenario report to the user.
      **Spec DONE** (dev `d0a1ea3`, `nav_spec.md`): bench at the real tower via the Puzzles jump (~40-60 s to the
      chimney), two baked maps (players, keeper), real-input bot, keeper on the map behind an off-by-default switch,
      every scenario also run with today's straight-line moves (must stick = the test can fail); its own copy + branch
      `nav1` from `g16`. **Cost ~5.3 builder h / ~28 game min full; lean S1-S4 + S8 ~3.8 h / ~18 game min** (the
      user was told 1-1.5 h: corrected to the user). Doubts: no MOVING cost areas in Godot (S6 cover = fixed band +
      a wait rule; first UE5 candidate if it fails), the ground bake needs ~40 lines, the map doesn't know moved boxes,
      the ramp is narrow, nav fixes only walking steps (7, 11, 12 of job 4), the cover rule reads game state.
      GPT Astra review STARTED (`nav_review_task.md` -> `nav_review_gpt.md`); asked the user: lean vs full.
      **GPT review IN** (`nav_review_gpt.md`): keep S1, S2, S3, S4, S8, narrowed to the chimney patch, ~2.8 builder h,
      10-17 game min; cut S2b, S5, S6 (a cover failure is timing, not an engine reason), S7, box cases (reported
      untested); baseline only on S2 + S4; corrections: the walk's real helper adds 3 side-steps (`LiveControl.gd`
      412-421), MoverWatch rule described wrong in the spec, step 12 entered at 6:56 not 7:52.
      **The user (~3 PM): "first test whether Godot or UE5, high priority".** Round 2 (`notes/brainstorm/
      2026-12-02_round2.md`): a head-to-head on the SAME neutral bench in both engines; GPT reviewing. UE 5.8.3 is
      installed (`Z:\app\UE5\UE_5.8`). The Godot-only tower plan is on hold until round 2 settles.
      **Round 2 settled (`..._round2_gpt.md`): BOTH AGREE, GPT's 5 changes taken:** (1) one dimensioned table for the
      same yard (no importer), matched sizes / slopes / speeds / sight / inputs; (2) three separating cases: C1 cover
      + keeper turning + lure round the chimney, C2 a box moved across the route, C3 load still with P2 holding the map
      then release; defer random pairs, ladder, crowd, no-path; (3) THE UNSEEN EDIT: a fresh builder gets the same new
      small puzzle change in each engine, timed to a recorded pass (order swapped, broken version must fail) = the
      future AI build speed; (4) caps ~6 h: 2 h per engine for yard + cases, 30 min per engine for the edit, 1 h shared;
      UE first, Godot time reserved; unfinished = untested; (5) co-op basics in both: split screen, both control sets,
      frame times + memory, two instances behind the user's windows; vehicle feel judged by the user later on the
      leader. Decision rule: required co-op behaviour + shorter repeatable puzzle-edit cycle. Licence: Godot MIT, UE 5 %
      above US$1M.
      **Engine trial PLAN started** (fresh Claude child, personal account): `../dev/notes/engine_trial/plan_task.md`
      -> `spec.md` -> GPT review -> builders (UE yard, Godot yard, then the two edits; the referee writes the edit and
      keeps it out of the repo until then).
      **C++ for UE (the user: "install it if needed"). Checked:** Visual Studio Enterprise 2026 (18.1.1) IS installed
      at `D:\Core_Apps\MVS\18\Enterprise` (package cache + shared parts on D:), MSVC 14.50.35717 present, BUT UE 5.8
      BANS 14.50.0-14.50.35722 (internal compiler errors; `Z:\app\UE5\UE_5.8\Engine\Config\Windows\Windows_SDK.json`)
      -> update VS to 18.2+ (MSVC >= 14.50.35723). The Windows SDK is MISSING (UE wants 10.0.22621, min 19041); the
      VS-installer SDK goes to C:, and **C: has only 3.4 GB free** -> use the standalone SDK installer with an install
      path on D:. Free: D: 24 GB, Z: 103 GB (UE lives on Z:; the UE yard's caches may be safer on Z:). Both installs
      need the user's click on the Windows permission prompt. Asked the user A / B. Blueprint-only UE needs neither.
      **The user: A (C++).** Installs STARTED ~3:45 PM, elevated, one script `D:\Core_Apps\_installers\
      ue_toolchain.ps1` (log `ue_toolchain.log` beside it, C: free logged at each stage): VS update in place on D:,
      then Windows SDK 10.0.22621 (`/installpath D:\Core_Apps\WindowsKits`, C++ x64 / x86 + signing tools). The
      planner was told (steer): UE yard as a C++ project, project + caches on Z: (e.g. `Z:\FindingNaresh_engine_trial\
      ue_yard`), a toolchain preflight as the UE builder's first step.
      **INSTALLS FAILED (3:46 PM), nothing installed:** the VS update (to 18.12, it would also add the Game / Unreal
      workload) stopped at its pre-check: needs 5.58 GB free on C:, C: had 3.08 GB (`%TEMP%\dd_setup_
      20261202154541.log`); only the installer's self-update ran (C: 3.39 -> 3.08 GB). The SDK refused D: (exit 1001:
      "another installation detected ... C:\Program Files (x86)\Windows Kits\10" = a 5.7 MB stub of Redist /
      UnionMetadata). Clearable caches on C: (measured): pip 1.2 GB, npm 1.0 GB, NVIDIA shader cache 2.0 GB, Temp
      1.6 GB. Even cleared, the VS update + SDK on C: would leave C: near 2 GB: risky. Planner steered: UE yard WITHOUT
      C++ (Blueprints + editor Python + MCP), C++ as an optional note. Asked the user A / B.
      **The user: A (clear the caches, retry).** C: was already at 9 GB free when looked at (freed elsewhere); cleared
      pip cache, npm cache, NVIDIA DX / GL shader caches (a few in-use files stayed), Temp older than a day (this
      session's folder kept) -> 14 GB free. Retry STARTED 3:55 PM (C: 13.0 GB): VS update, then the SDK to its default
      C: path (the C: stub forces it; the user accepted C: in A). Planner steered: C++ again with a toolchain preflight,
      fallback to no-C++. First try's log: `D:\Core_Apps\_installers\ue_toolchain_try1.log`.
      **Engine-trial SPEC DONE** (dev `6f5abff`, `../dev/notes/engine_trial/spec.md`): 6.0 builder h within the caps
      (UE yard 2.0, Godot yard 2.0, the unseen edit 0.5 + 0.5 Godot first then UE, shared judge tools + report 1.0) +
      one-time setup apart (UE <= 1.0 h, Godot <= 0.25 h); wall ~7.5-8.5 h in series. Doubts: 2 h per engine is tight
      (expect some UNTESTED rows), one edit sample each, UE bot inputs at device level unproven (setup checks it),
      frame times not like for like (defaults shown), cover rules are ours (measures pathfinding, not UE sight), yard
      chimney raised to 1.4 m, C: watch (stop UE work under 3 GB free), several UE "I think" facts checked at setup.
      GPT Astra review STARTED (`review_task.md` -> `review_gpt.md`).
      **GPT review IN** (`review_gpt.md`: 5 MUST on judging fairly: phase-aware watcher, plant proof by its named
      check, enough evidence per case incl. "unseen" = zero sight ticks, protect the edit timing, decision rule frozen
      before results; + SHOULD / NIT; UE facts checked in the 5.8 source). Applied as binding "REVIEW AMENDMENTS" at the
      end of the spec (dev `2a22f16`). **J0 (judge tools) STARTED** ~4:15 PM, fresh Claude, personal, cap 0.6 h, task
      `../dev/notes/engine_trial/tasks/J0_judge.md`; trial folder `FindingNaresh\engine_trial\` (own git). Next: J1p UE
      preflight once the installs finish (the main thread tells it), then J1 UE yard, J2 Godot yard, J3 / J4 the unseen
      edit (the referee writes it, sealed), J5 report, then GPT reviews the results.
      **Installs DONE 4:09 PM:** VS 18.12.1, MSVC 14.52.37025 (not banned; above UE's preferred list), Game / Unreal
      workload added; Windows SDK 10.0.22621 (+ 26100) in `C:\Program Files (x86)\Windows Kits\10`. C: 13.0 -> 7.44 GB
      free. VS exit 3010 = a Windows restart suggested (not done; told the user). J1p task written
      (`tasks/J1p_ue_preflight.md`); it starts when J0 ends (one Claude child at a time on the critical path).
      **J0 DONE** (~20 of 36 min; trial git `4fd04d6` in `FindingNaresh\engine_trial\`): judge, live watcher (phase /
      actor aware), plant prover, record schema, launchers (Godot, UE), focus guard / watch, CPU + C: samplers; fixtures
      56 / 56, plants 11 / 11, case level 5 / 5, watcher 13 / 13 + a live fake-game stop in 4.7 s (found + fixed a
      watcher bug). Table fixes F1-F3 (WHEN rule window, P2 crouches in C1a and C3) + open-point decisions written into
      the spec (dev `6284f5b`). Not run on a real engine yet (J1p proves `ue.ps1`). **J1p STARTED ~4:25 PM** (cap 60
      min). The unseen edit: the referee writes it just before J3, sealed.
      **J2 DONE 18:38** (setup 10 of 15 min + ~27 of 120 builder min; trial `0845eb7`): TABLE, C1a 3/3, C1b 3/3, C2,
      C3, C4 (all 6 rows at the device level) all PASS + PROVED; a Godot window never took the foreground (35/35 runs);
      5 video takes; HANDOVER `engine_trial\godot_yard\HANDOVER.md`. It widened the shared focus guard (raises the
      user's window over a new game window; additive, UE runs use it too). Judge weakness for J5: `c3.still` passed
      with nothing to check when heartbeat times were rounded -> require >= 1 heartbeat inside the hold (rerun both C3).
      **The unseen edit WRITTEN by the referee (~18:50), sealed, untracked in `engine_trial\edit\`** (change + J3 / J4
      task files; details withheld here until J4 is done). Fairness: J3 on branch `edit_godot`, J4 on `edit_ue` both
      from trial `master` (switch the trial folder back to master before J4); same model / settings (work account,
      Opus 5.5 high). **G0 STARTED ~18:45:** GPT Astra 6.2 high checks the two HANDOVERs for equal detail
      (`../dev/notes/engine_trial/tasks/G0_handover_look.md` -> `handover_look_gpt.md`); a thin one is fixed before
      its edit starts.
      **G0 IN (`handover_look_gpt.md`): UE thinner** (no editor-reopen command, abbreviated planted run, a recording
      command PowerShell rejects, where to declare setup); both: prove with explicit run folders. **All MUST fixes
      applied by the main thread** (UE `95e4ea5` on Z:, Godot trial `2411aba`). **J3 Godot edit STARTED** (timed, cap
      30 min, work account, Opus 5.5 high), launched **18:44** by the PC clock (the "~18:45 / ~18:50" times above were
      guesses, both earlier).
      **ENGINE TRIAL DONE (~19:42). G1 IN (`results_review_gpt.md`): GODOT, "supported with caveats".** MUSTs applied
      by the main thread to the report (trial `d93bc5b`): (1) the edit's stop = the recorded pass: **Godot 7:12-7:26,
      UE 10:57-11:13** (32-36 % lead; 10.5 / 14.5 = whole job); (2) M5 only partly frozen (25 % + gate fixed before; the
      denominator + warm tolerance written in J5 after the clocks; the verdict holds either way). SHOULDs: UE focus =
      hands back (meets the J1 ruling, not "never in front"); UE C4 proof = the J5 pair (re-proved 19:40). Caveats: one
      edit sample each; UE perf without Lumen / virtual shadows. **Next = the user's call (asked A / B):** A = go with
      Godot -> back to the D4 order (idea test 1 = Godot pathfinding at the tower, then idea test 2 = resume "load
      still, then trigger"); B = the deciding test first (a second unseen edit in both, ~1.5 h incl. a new referee
      change). Also open: the user's 3-min real keyboard + pad check (optional); the 2 `unreal-vfx` lessons (personal
      account); main was 42 notes commits ahead of GitHub -> **the user: A, pushed ~19:45**.
      The user asked what the second puzzle would be (before choosing A / B): proposed "the noisy gravel" (a hearing
      mechanic + costly ground, nothing like the held gate), ~1.5 h. **The user (~19:50): run it too ("the full test
      sweep"), and make the area HARDER to get through; brainstorm first.** Proposed (10 / 10 first): a gravel field
      across the whole width, scattered silent stepping stones, crouch = quiet, standing / running = heard far, the
      keeper walks to the noise and searches; P2 throws a pebble from above to draw the keeper away (both on foot);
      10 / 10 adds a dry-leaves patch and a clattering loose plank. Asked: difficulty, cap (30 vs 45 min).
      **The user (~7:55 PM): difficulty A, AND make it real gameplay: a hut heist (key inside, the keeper investigates:
      checks round the building, sweeps inside, climbs a ladder to look; player AI sneaks; alarm on taking the key;
      P1 runs to P2; both use the key on a door) + "where is UE5 stronger for building and testing accuracy
      (behaviour trees for keeper + player AI)?"** -> **moved to a NEW THREAD (the user, ~8 PM)**: brainstorm round 3,
      points word for word in `notes/brainstorm/2026-12-02_round3_points.md`; hand-over at the top of
      `notes/handoff_watchtower_build.md`.
      **J5 DONE 19:33** (23 of 36 min; `engine_trial\report\report.md`, `results\j5_measure.md`; trial `cce2538`
      `0c1c860`, UE `d52e03d`): **M5 verdict GODOT** (both pass the gate, all 5 co-op rows PROVED; edit 10.5 vs 14.5
      min = 27.6 % vs a 25 % line, thin, one sample; warm replay median 5.3 vs 35.8 s; deciding test if needed = a
      second unseen edit in both). Judge: viewport ruling applied (UE C4 PROVED), `c3.still` needs >= 1 frozen
      heartbeat (C3 reran + PROVED in both). Perf 1920x1080 split: Godot 0.73 / 3.09 ms (median / worst 1 %), 751 MB
      private; UE 6.54 / 9.14 ms, 2,615 MB, **UE without Lumen / virtual shadows** (hand-written settings) = not like
      for like; two at once: both yes (Godot ~2 ms, UE ~16 ms each). Not done: the user's 3-min real keyboard + pad
      check. **G1 STARTED ~19:35:** GPT Astra 6.2 high reviews the results (`tasks/G1_results_review.md` ->
      `results_review_gpt.md`).
      **THE UNSEEN EDIT (C5 "the held gate": P2 holds a floor plate, a gate sinks, P1 walks through; tuning value = the
      gate's close delay):** Godot J3 **10.5 min**, 2 retries (both the user opening the window to watch), warm
      change-to-replay 6.0 / 5.3 / 5.2 s (value = a script constant); UE J4 **14.5 min**, 0 retries, cold editor open
      16.2 s wall, one build 15 s, warm 35.8 / 36.0 / 35.4 s (value in an .ini, no build; ~30 s of each is the game
      start). Both DONE: C5 PASS, C2-1 PASS, plant PROVED, video each. Branches `edit_godot` / `edit_ue` kept unmerged
      as evidence; both gits back on `master`. **J5 STARTED ~19:12** (measure + report, cap 36 min, task
      `../dev/notes/engine_trial/tasks/J5_measure_report.md`); then G1 = GPT reviews the results.
      **J3 DONE 18:54** (results sealed here until J4 is done; branch `edit_godot`, `godot_edit_clock.md`). Its 2
      "focus" retries (4.5 s, 8.2 s) were **the user clicking the game window to watch it (the user, ~19:00), NOT the
      game taking the keyboard** -> no Godot focus bug; J5 / the report count those 2 retries as user-caused, not
      engine-caused (the warm sample at D 4.0 had one). **The UE yard's two (17:17, 17:25): the user thinks theirs too**
      (looked at the game while it played) -> no engine took the keyboard on its own that we know of; the UE game's
      hand-back stays (harmless). The user wants to be able to watch runs -> proposed: the focus check tells the
      user's own click / Alt+Tab from a game grab (a user look = noted, no failed run), ~15 min, in J5 -> **the user: B (no)**: they hover the taskbar
      button to watch, or accept the short reruns. Not built. The trial folder switched back to
      `master` (`2411aba`); **J4 UE edit STARTED 18:55** (timed, cap 30 min, work account, Opus 5.5 high).
      **J1 DONE 17:58** (64 of 120 builder min; `engine_trial\results\ue_yard_j1.md`, HANDOVER on Z:): TABLE, C1a 3/3,
      C1b 3/3, C2, C3 all PASS + PROVED; C4 split / cameras / TAB PASS, device rows UNTESTED -> **ruling (main thread):
      viewport level with real device ids counts as device** (spec "J1 RULINGS"; J5 relabels + reruns the proof). 4
      video takes. Incident: the UE game window took the user's keyboard twice (17:17 ~5 s, 17:25 37 s); fix = the game
      hands it back itself + one game at a time; 18 clean runs since. Judge bug fixed (a watcher stop was "not healthy",
      so STALLED plants could never prove). For the `unreal-vfx` skill (2 lessons): **the user: A (~6:15 PM) = add them
      from the PERSONAL account later** (the work account may not open the library): (1) UE's game window always grabs
      the keyboard when it first opens (no flag); only the foreground process can hand it back -> do it inside the
      game; (2) `-dumpmovie` skips in-game screenshots and runs ~2-4x slower. Source: `engine_trial\results\
      ue_clock.md` incidents.
      **J2 Godot yard STARTED ~18:08** (work account, Opus 5.5 high, task `../dev/notes/engine_trial/tasks/
      J2_godot_yard.md`; setup <= 15 min + 2 h cap -> ~20:25 at the latest). The main thread's pick: work account now
      instead of idling until the personal account resets at 7:50 PM.
      **J1 builder 1 STOPPED 17:04** (personal Claude hit its 5-hour limit, resets 7:50 PM; ~14 min in, left an
      uncommitted yard level + game code on Z:). This thread moved to the work Claude account; **J1 builder 2 STARTED
      ~17:12 on the work account** (Opus 5.5 high, carry-on note at the end of the J1 task file, ~106 min left of the
      2 h cap).
      **J1p DONE, path A (C++)** (29 of 60 min; `engine_trial\results\ue_preflight.md`): build tool takes MSVC
      14.52.37029 + SDK 22621 (warning only); cold editor open 105 s, then ~12 s; save-to-first-log 47.6 s; one-line
      rebuild 9-14 s; game beside the editor, behind the user's windows, ~74 fps; input at the game-viewport level
      (keyboard -> P1, pad -> P2, background OK; device level never reaches a background window); `-dumpmovie` works;
      no shader compile; Zen cache on Z:; C: -53 MB. Slips: the modal "map not found" box on the user's screen (Git
      Bash rewrote the map path; now PowerShell only + quoted + `-unattended -nosplash`), a loose cleanup pattern
      stopped Opera's crash-reporter helper (now exact names), the editor took the keyboard 2.5 s / 8.1 s on two
      reopens before the flags. Lessons into skills `unreal-vfx` + `testing-and-verification` (pushed).
      **J1 (UE yard) STARTED ~5 PM**, cap 2.0 h (`tasks/J1_ue_yard.md`).
- [~] **2026-12-01 ~2:15 PM: the user picked A = puzzle #7, the coast watchtower, in a NEW thread** (hand-over
      `notes/handoff_watchtower.md`): look at the built D11 version, then a proposal (hardest first, door problem,
      questions A / B) before any build. B (the fishing village) kept for later.
      **Look DONE + proposal SENT (2026-12-01):** one live run, 6 shots `FindingNaresh/_shots/test_live_cw_0*.png`;
      proposal "the keeper's round" = `design/PUZZLE_CHANGES.md` §7 (8 issues seen, repeats table, 10/10, S1-S7,
      Q1-Q10). **The user answered (2026-12-01, §7 "Round 1"): Q1 B + leaving before the pin brings it to the
      van; Q4 = one beach, the pin exactly near the lighthouse; the rest my picks. Test plan sent (§7 "How #7 will be
      tested").** Round 2-3: S2 dropped; speeds per part; the role view (§7 Round 3). **Round 4: the user said A =
      AGREED, BUILD (2026-12-01); no look pictures (polish stage).** Steps: (1) [x] plan by a fresh Claude child
      (`../dev/notes/watchtower/spec.md`, ~25 h); (2) [x] GPT Astra 6.2 high review (`review_gpt.md`: 10 MUST, 4 SHOULD,
      1 NIT; lean ~17 h); (3) [x] applied as "REVIEW AMENDMENTS" at the end of the spec, LEAN scope (my pick, told to
      the user; ledger the cost miss: 4-6 h told); (4) [~] build in 4 jobs, each a fresh Claude child from its own task
      file in `../dev/notes/watchtower/`: job 1 L0-L2 (jump, place, keeper's round) DONE (`job1_report.md`; L1 / L2
      plants not yet proved, game-minute budget ran out at 1.3 of 5.5 builder h; the sea down Beach Road accepted, my
      pick A; the hides' look on POLISH.md); job 2 STARTED 4:37 PM, stopped after ~2 min at the work account's 5-hour limit (nothing saved),
      restarted fresh at 4:50 PM on the PERSONAL account (the user: use whichever account has usage left)
      (proofs of L1-L2 first, then) L3-L5 + L7 (mist,
      beams, boxes, map drop, box your partner) DONE 5:55 PM (`job2_report.md`: all built + own tests pass; L1 12/12,
      L2 11/12, L3 4/4, L5 7/7, L7 1/1 plants proved; L4's 6 plants + the ramp window not proved; a general "both
      taken" text bug found + fixed; 59 of 75 game min). My look at its pictures: the boxed player's head pokes out of
      the box; the keeper's carried box floats (arms down) -> both into job 3. The map appears at the pile (not where
      its carrier was taken): the user: A = polish stage (on POLISH.md); job 3 STARTED 6:02 PM on the WORK account,
      **STOPPED by the user ~6:35 PM ("stop all the tasks, we'll continue later")**: step 0 committed (`5048c78`: L4
      plants 6/6, the head above the box fixed + proved, the carried box in the keeper's hands); the ramp-window plant
      and L6 onward NOT done; uncommitted job-3 work left in `../dev` (Plant.gd, Creature.gd, PlayTest.gd,
      Carryable.gd, PlayerRig.gd, CoastWatch.gd, prove_cw.py): the next job-3 child looks at that diff first (keep
      or drop) and carries on from step 0b, from `build_job3.md`. **The user: continue in a NEW thread** (hand-over
      `notes/handoff_watchtower_build.md`).
      **NEW BUILD THREAD (2026-12-01 evening):** the stopped builder's diff = the ramp-window plant + L6 (creak, gulls,
      shell) begun, unrun; kept for the next builder to review (RESUME section added to `build_job3.md`, dev `07727cb`).
      **Job 3 RESTARTED** as a fresh child on the WORK account (Claude Opus 5.5 high, Standard), from 0b on; ~4.5 h,
      ~80 game min. **Job 3 DONE** (dev `a40e6bc`, `1547a97`; `job3_report.md`): L6, L8, L9, L10 built, all clean;
      31 plants proved; open: 6 L8 rows, edges 3/6/7/9, `throw_hits_self` 1/2, ramp window uncertified (my pick: keep it
      as a measurement, told the user). My look at its pictures: binocular zoom label still over P2's controls line (maybe
      a planted-run overwrite), the walk-off shot empty, the sea mist with hard box edges across tree trunks -> all into
      job 4. **Job 4 STARTED** on the PERSONAL account (`build_job4.md`, dev `a83cec2`: fix list, open proofs + edges,
      the scoped all-systems check, walk `tower`, ONE clean recording; `tower_mistakes` walk dropped per the user's
      one-clean-video rule); ~5 h, ~120 game min. **STOPPED by the user ~1 AM 2026-12-02 ("start tomorrow on a new thread")**: job 4
      steps 0-1 committed (`77a9177`, `65ffa8d`, `e35df0b`), the walk being set up (uncommitted), recording not started;
      where to pick up: LIVE STATUS at the top of `notes/handoff_watchtower_build.md`.
      **NEW THREAD 2026-12-02:** the stopped builder's walk set-up looked at and KEPT (dev `90c7dab`, with a RESUME
      section on `build_job4.md`; its last walk try passed steps 1-4); **job 4 RESTARTED** as a fresh child on the
      PERSONAL account (Opus 5.5 high, Standard), from step 2; ~3.5 h, ~90 game min. (The work Claude account is not
      signed in on this PC right now: needs `claude auth login` before it can be the fallback.)
      **The user, 2026-12-02: ramp safe-gap = A**: `cw_ramp_window` stays a recorded measurement (safe ~67 s vs a
      9-19 s climb), "measured, uncertified", no more time on a plant. The job-4 child marks it so in the dev ledger +
      manifest (its task file says so; I check that at its report).
      **The user's idea (2026-12-02 ~1 PM): save every 2-3 min while play-testing, resume from the last save, general
      for every puzzle.** Found: job 4's walk retries all replayed from step 1 (~2 min each, ~15 min so far) because
      `scripts/dev/ResumeV1.gd` restores only the ghat's state (#6): the watchtower's keeper, mist, boxes, shells are
      not in a save point, so autoq refuses. My answer: saves already happen at every step start (more often than
      2-3 min, and at calm moments; a clock save lands mid-carry / mid-jump, the hardest to restore); the real gap is
      per-puzzle state. Proposed AFTER job 4 (asked A / B): A = each puzzle declares its own state for the save + a
      save-and-restore check at build time (general, ~3-4 builder h + GPT review); B = a loose "near enough" resume for
      fixing only, never for proofs or the video (~1-2 h).
      **~1:20 PM job 4 STOPPED at its budget: walk steps 1-11 clean, step 12 fails, 13-18 unrun, NO video**
      (`job4_report.md`). My look found a game bug: the keeper gets stuck on the chimney block (fix + check). Loop
      signal: asked the user A (make the tower walk resumable first, the general way, then finish) / B (push on fresh);
      LIVE STATUS in `notes/handoff_watchtower_build.md`.
      **The user decided (2026-12-02 ~1:40 PM): resume for EVERY walk of every puzzle, from the first run, always,
      BEFORE finishing the tower video.** Plan child STARTED (personal, Opus 5.5 high): task
      `../dev/notes/resume_all/plan_task.md` -> `spec.md` (LEAN vs FULL cost); then GPT Astra review, then a builder.
      Also asked: GPT live play for the tower (the user's parked item "when the script flow hits a problem" has now
      triggered; live play is on `livept`, unmerged). Keeper = the creature, not a player (explained).
      **~1:50 PM the user: "stop the subagent, brainstorming".** Planner STOPPED (nothing written, no game running,
      dev clean at `35278cf`). Brainstorm with the user now (`brainstorm-together`); decisions go here. Next: reviews (GPT Astra 6.2 high + a fresh Claude auditor), the video
      to the user (job 4
      (`build_job3.md`: job 2's open items first, then L6, L8-L10 + edges (creak, gulls, shell, leaving before the
      pin, the pin, sound, note)); job 4 proofs + the walk + recording; (5) results reviewed by GPT + a fresh Claude;
      (6) recorded walk, watched, sent with times. I look at each job's pictures before starting the next.
      **The user (2026-12-01): LEAN build confirmed; the video = ONE CLEAN run, no mistakes in it and no mistake
      clips** (mistakes proven by tests + pictures; the user tries them later). Put this in job 4's task file
      (overrides the amendment's "short 1x clips"). Found: the Puzzles jump puts both players
      under the tower and the van at the ramp foot inside the round (fix + its check in the build). Keyboard guard:
      this live run not measured; the first walk / recording in the build is its check.
- [x] **FIXED + MERGED + PUSHED 2026-12-01 2:05 PM (the user: A = one more try):** `tools/run_game.sh` starts
      `tools/focus_guard.ps1` before every quiet test game; it hands the keyboard back < 50 ms (was ~5 s; walks for
      good). Check `tools/method/focus_check.sh`: clean PASS, plant `focus_grab` FAIL (4.7 s). Ledger 2026-12-01. Not
      run with the guard: a walk / recording launch (first real walk = its check; if a recording looks wrong, suspect it).
- [x] **NEW THREAD STARTED 2026-12-01 1:30 PM (the user: A; hand-over `notes/handoff_focus_issue.md`): test runs take over the user's mouse and
      keyboard and sometimes pop in front of their windows; "before we didn't have this issue".** A regression of the
      rule "tests stay behind the user's windows" (`tools/run_test.sh`: off screen at x 4000, sent behind, focus
      handed back). Suspects to check first, from today's runs: the two-lane FAST gym runs (`tools/method/tscale_run.sh`),
      the v8 builder's walk runs (`tools/play_walk.sh` / `record_walk.sh`), and test key presses (`PlayTest.key` sends
      real input events?) reaching the desktop. Reproduce with one short run while typing in another window; fix; give
      it its own check.
      **Result (1:46 PM): REPRODUCED, first fix FAILED, budget spent, stopped (asked the user A / B).** Measured with
      `../dev/tools/method/focus_watch.ps1` (foreground every ~50 ms): every test launch takes the keyboard ~5 s (the
      window grabs it at creation, ~4 s before any game script runs); walks / recordings (`--refocus=0`) keep it for
      the whole walk (their hand-back searched only BELOW the bottom-sent window). No real OS input anywhere; mouse
      capture is already off in tests; no pop-in-front seen in 3 runs (suspect: the hand-back can pick another lane's
      game and lift it topmost). Fix tried on branch `focusfix` in `../dev` (WIP commit, NOT merged): minimise at Boot +
      search from the top skipping other test games -> clean check FAILED (4 s + 7 s grabs), plant `focus_grab` FAILED
      as wanted (5.1 s). Check: `tools/method/focus_check.sh [focus_grab]` (~50 s, two lanes). Next (my pick): stop the
      grab from the launcher side before the window exists (a guard started before the game that hands the keyboard
      straight back), keep the top-of-z-order hand-back; drop the minimise.
- [~] **2026-12-01 (evening): TEST SPEED BUILT + PROVED (the user: A, "test it in a gym, your top 5 checks").** Branch
      `tscale` in `../dev` (commits `30cdb2c`, `eec9431`), NOT merged. `GameClock` replaces the PC clock in the game's
      timers (+ the resume stamps); `PlayTest._ts_set(k)` = time_scale k with physics k times as often; gym `ghat` =
      the real ground, forest, ghat road and Ghat. 1x vs 2x: 5 / 5 checks SAME; 5 / 5 plants DIFFERENT (ledger
      2026-12-01). Found: k/60 s physics steps made a dropped jug jitter -> steps stay 1/60 s (no wall cost measured).
      GPT review done (`gpt_review.md`, 5 must-fix): the comparer / probe ones fixed + re-proved (`b43861f`: clean 5 / 5
      SAME, plants 5 / 5 caught); the walk ones folded into the v8 amendment. The user: A = finish v8 before the game.
      `tscale` merged into `v8` (`ec3df5c`); amendment `../dev/notes/v8/spec_tspeed.md` (per-step "tspeed", drives 1x,
      test waits / deadlines on game time, a 2x ghat walk vs the 1x one). GPT audit: 12 MUST -> brainstorm with the
      user: a 2x failure is first judged by the AI from the picture (speed or a real bug); only a speed-looking one is
      rerun at 1x, that step only, the walk goes on at 2x; a step proved speed-sensitive stays 1x; restarts run at 2x;
      no automatic replay tool (audit #6, #7, #12 dropped); the user gets ONE plain line: issue, plan, why 1x.
      **v8 BUILT (round 2, `b6abad3`; report `../dev/notes/v8/build_result.md`):** 11 / 12 rows proved (Naresh's plan row
      INCOMPLETE), both ghat walks DONE (1x recorded `../dev/appdata/videos/ghat.mp4`, 382 s, frames look right; 2x play
      run, drives 1x, every step within max(0.5 s, 3 %)); test-speed proof re-run on v8: 5 / 5 SAME, plants 5 / 5.
      Not done: point-14 re-qualification (~10 game min). GPT results audit: 10 MUST (`audit_gpt_of_result.md`), the
      third big list in a row -> the user picked A: **fix round DONE (`7724bff`, 6 / 6 fixed with checks, 17.4 game
      min; point 14 NOT re-qualified: needs a fresh 2x walk + 2 resumes, ~10 game min, later). Scope-limited GPT check:
      3 gaps -> fixed (`48348cf`, 3 / 3 with controls); GPT re-check of just those: #4 fixed, #3 not
      (0-3 m pacing escaped), #11 unproved -> fixed (`62e4b60`: best distance must improve in 10 s, plant
      `pacing_escape` caught; pad B through the live command path at 2x; 2x ghat walk DONE 20 / 20).
      **v8 MERGED into main + PUSHED (`33000f4`, 2026-12-01 1:30 PM).** Next: the mouse / pop-up issue (top item), then
      ask the user which part of the game comes next. Later: a measured step limit (3 x measured + 2 s) can fail a step that goes through the F1
      menu (menu took 10.2 game s vs 2.7 measured in a planted run): menu-jump steps need their own allowance. Later: the village creature's crate stall appeared only in the
      runs that started at 2x (3 / 3 vs 0 / 2 at 1x): a hint its pathing differs at 2x, unproven; check in the gym.**
      Was: fix round (same builder thread,
      `../dev/notes/v8/fix_task.md`, budget 18 game min, + the village patrol bug + point 14 if budget). After it: a
      GPT check limited to those 5 fixes, (the user OK'd the ghat video, 2026-12-01) merge + push, then the mouse / pop-up issue in
      a new thread, then the game. Was: A = fix the 5 that matter in use (#3 stuck rule
      forgiving pacing, #4 far creatures ignored, #7 autoq hash of inherited speeds, #9 deadlines under load, #11 seated
      drive inputs at 2x), park the proof-strength ones (#2, #5, #6, #8, #10) in the notes, merge, go to the game.
      Game bug found: VillageCreature2's patrol leg (14,26)->(6,4) runs through the net shed + fish crates
      (`FishingVillage._creatures`): route it round the shed's land side via (4,18), with a check that no patrol leg
      crosses a building (to do as a bug fix, pushed at once).
      Skills pushed (me: no technical detail to the user; questions in one marked block at the top or bottom).
- [~] **2026-12-01 (game-dev thread): building v8.** GPT credits back (the user): two-model rule, lean. Two blind specs
      running (GPT Astra 6.2 high Standard + Claude Opus 5.5 high) from `../dev/notes/v8/brief.md` -> `spec_gpt.md` /
      `spec_claude.md`; next: cross-audit, merge, one Claude builder on branch `v8` in `../dev`, one GPT check, video,
      the user's OK, merge + push. GPT children always on the Standard tier (the user).
      GPT spec in (`spec_gpt.md`: thorough, heavy: ~25 planted controls; van stays 1x at first).
- [x] **2026-12-01: trial 3's UI bugs FIXED + pushed (`uifix` -> main).** Key line + warning span the half and wrap;
      33 texts name the pad button "(E / X)"; ramp hut "crouch (C)" -> Ctrl / B. Check `hud_text`: clean 7/7 PASS;
      plants `hud_box`, `keys_kb_only` FAIL all 4 bug rows (ledger 2026-12-01).
- [ ] **PAUSED 2026-12-01 by the user ("stop this right now, we'll continue from tomorrow").** The v8 builder was
      cancelled early; its partial work is a WIP commit on `v8` in `../dev` (MoverWatch.gd + goals in PlayTest / Naresh,
      NOT compiled or tested). Tomorrow: answer the open A / B (v8 without the speed dial = my pick; B = all of it), then
      start a fresh builder from `../dev/notes/v8/build_task.md` (tell it to read the WIP commit's diff first and carry on).
- [~] **2026-12-01 (evening), the user's decision: TEST SPEED replaces the dial.** Test runs shrink the waits AND speed
      the movers by the SAME factor (cooling 10 s -> 5 s means P2's 5 s walk back -> 2.5 s), so the test checks the core
      of the game, not the fine timing; the user's own real-time play-test catches the fine bugs. Drives (and any
      handling / curve tuning) stay 1x. Dev build only. My proposal (asked, A / B): do it with ONE switch,
      `Engine.time_scale = k` per step (Godot scales every clock and every mover together, nothing scaled by hand),
      after moving the PC-clock readers (`Hearing.gd` l.29, the radiator cap window) onto the game clock; prove with
      one side-by-side (step at 1x vs 2x, same outcome); the video take at 1x. B: scale each timer and mover by hand.
- [ ] **2026-12-01: v8 BUILDER (stopped, see above)** (Claude Opus 5.5 high, branch `v8` in `../dev`, task
      `../dev/notes/v8/build_task.md`, spec `spec_merged.md`: both specs + both cross-audits applied, rulings marked; the
      speed dial deferred per pick A, its design kept in §9). Budget 25 game min, one check round, a recorded fresh ghat
      walk. Next: GPT audits the result (one check), the video to the user, the user's OK, merge + push.
- [~] **2026-12-01: asked the user** A) v8 without the speed dial now (the dial saves ~5 % on the ghat walk: Claude's
      spec, section 0), add it later for walking-heavy puzzles; B) all of v8 now. Merging the audits towards A meanwhile.
- [ ] **2026-12-01: NEXT = game dev, in a new thread** (the user: "let's move to game dev"). Order: (1) build TESTING_METHOD
      v8 (movers report progress + named blocker + screenshot looked at first; speed dial per step; creature call);
      (2) fix trial 3's 3 real UI bugs (driver prompt clipped at the split, map "E" shown to the pad player, starter
      refusal cut off; pictures in `../dev/notes/speed_research/trial3_result.md`), each with its own check;
      (3) ask the user which part of the game comes next. GPT work account is out of credits: the two-model rule for
      v8 needs the user's A / B (pick: Claude-only for this small tooling build).
- [x] **2026-12-01: live AI play PARKED (the user).** Branch `livept` in `dev` stays as it is (round 4 `40f6e8c`, no
      watched run, no more audits); trial 3 stays scored, unaudited. Come back only if the test method we designed
      together (TESTING_METHOD v8) doesn't work. New library skill `brainstorm-together` (the format of this session);
      the AI offers it when work loops or usage drains.
- [ ] **2026-12-01: test changes decided, to build first thing in the game-dev thread** (`notes/TESTING_METHOD.md` v8):
      (1) movers report progress / what they touch / path exists; stuck = no closer for ~2 s, named blocker; step
      limits only as a measured 3x safety net; (2) a speed dial per step: movers 2x, clocks normal, speed-sensitive steps
      1x (known ones set when the puzzle is built / tuned; a 2x failure replayed at 1x catches the rest); (3) no video
      shortening; (4) creature call (the user: A): it starts near the players in tests that aren't about how it finds you.
- [ ] **PARKED, for when the script flow hits a problem (the user, 2026-11-30): GPT live play vs our scripted walks.**
      Not for finding bugs (the user does that) but to see whether GPT, given a walk's steps as plain instructions,
      plays them through correctly in real time. If it does, the walks and their "stuck -> report back" flow may not
      be needed. Measure: did it follow every step, how it handles real time, and how much context it uses per walk.
      Only when the current flow causes trouble. Live play lives on `livept` in `dev` (not merged).
- [ ] **LATER, own project (the user, 2026-11-30): a model benchmark** that gives a profile per subject (what each
      model catches, misses, steady or spiky, real time, cost), pushed to GitHub. Rule written in the
      `two-model-research` skill §3.
- [~] **2026-11-27 (brainstorm thread): explained the journey + asked 5 A / B questions** (GPT credits, livept merge or
      park, "enough" testing, hearing speed-up, the 3 UI bugs) + the usage options (my pick: freeze tooling, back to
      game dev). Waiting for the user's answers; then write them here and in CLAUDE.md / AGENTS.md if a rule changes.
- [ ] **2026-11-27 ~10:40 PM: STOP tooling; a quick brainstorm with the user in a NEW thread** (the user: "it's been
      too much time spent on fine tuning the test function, it's draining all my usage"). Summary for it:
      `notes/TESTING_JOURNEY.md` (versions, what works in main, what's not merged, trial 3, cost, open questions).
      State: trial 3 scored, NOT GPT-audited (work account out of credits); round 4 on `livept` committed (`40f6e8c`,
      7 fixes + controls), its watched run / suites / report NOT done (the Claude 5-hour limit cut the builder). Nothing
      running.
- [ ] **2026-11-25 ~06:30 PM: TESTING FIRST, game dev after (the user: "finish all these testing thing first ... once
      i'm satisfied then we'll talk about game dev").** Order (the user: A): (1) live play (branch `livept` in `dev`,
      NOT merged) -> (2) trial 3 -> (3) the creature-search speed-up; later: held + engine-on save points, leftovers.
      The user's key questions: **GPT vs Claude, which is the better tester; is live AI testing good like a human?**
      - **GPT as tester, trial 1 (script tester): passed** (`speed_research/gpt_tester_trial_result.md`, in main).
      - **Live play built** (`tools/live_from_point.sh`, `notes/LIVE_PLAY.md` on `livept`): start at a save point,
        paused turns, player-only commands, sealed plant, private session folders. **Trial 2: 4 / 4 right**
        (`live_trial_result.md`: GPT caught stale_via at 39 s, Claude 56 s, no false alarm; found by playing: the fuel
        drain + bonnet marks have nothing on screen explaining them = readability notes for later; caveat: shared folder).
      - **livept audits:** 9 findings -> round 2 -> 5 -> round 3 (`b8ee002`) -> **re-audit 3 DON'T SIGN, 4 lane /
        concurrency items** (`livept_reaudit3_gpt.md`). **The user chose C:** trial 3 runs from `livept` now; round 4
        (those 4) after; merge only when GPT signs.
      - **Trial 3:** plan `trial3_plan.md`, GPT audit RUN WITH CHANGES (`trial3_plan_audit_gpt.md`: clean twins, no
        expected outcomes in briefs, sealed rubric, rows /8 lean_close-or-stale_via, /12 keeps_interest, /17 no_fix,
        12 scored + 2 realtime). Next: calibration (`trial3_calibrate_task.md`, a Claude builder, branch `trial3` from
        `livept`), then the referee seals the key + rubric, then the sessions.
      - **New thread (the user, ~06:30 PM):** trial 3 runs there.
      - **2026-11-27 (trial-3 referee thread):** calibration builder started (Claude Opus 5.5 high, branch `trial3`
        from `livept` in dev). Game meter -> `extras/referee/meter_trial3.log`. **Blind by construction (new):**
        `extras` was readable by every child (full access; trial 2's "can't read" was an instruction), so the key, the
        rubric and each finished session's report + pictures live only encrypted (`extras/referee/vault.sh`, AES,
        password held by the referee thread); the seal file is wiped right after `ready` (the game reads it once).
        Players run from an empty folder `FindingNaresh/playbox` (own T3 project), not `main` (whose CLAUDE.md points
        at this TODO), and load NO skills (`testing-and-verification` §3c now names the trial's lookalikes and a plant).
        Session table drawn at random and sealed: plain sha256 `b5940cce3f26c235317a2aaca1eee135c1904abfccfbffad8d0f777c906fec0d`.
      - **2026-11-27 ~04:55 PM: trial 3 PLAYED + SCORED (dev, branch `trial3`, `6eefb29`; `speed_research/trial3_result.md`).**
        Calibration admitted 1 of 3 rows (/12 fuel `keeps_interest`); A' = trial 2's point with `stale_via` (replication);
        /17 `no_fix` retired (live restore loses the held pot: a tool bug). GPT audit RUN WITH CHANGES -> amendment 1.
        10 sessions (8 turn + 2 realtime), blind classifier (Claude) before the key. Claude: caught the fuel bug (18 s),
        1 false alarm, A' planted no opportunity. GPT: fuel row partial (bars, not fuel), A' miss, 1 false alarm, 3 REAL
        UI bugs nobody planted. Realtime: neither can catch a ~1 s cue. Next: GPT scoring audit, then the user's answer;
        then round 4 (livept lane items). Game fixes found: clipped driver prompt at the split, map "E" for the pad,
        starter refusal cut off (all real in the pictures; to the user with game dev).
      - **~05:00 PM: GPT's scoring audit FAILED: "workspace is out of credits"** (the work account, the only one with
        GPT Astra 6.2; the personal Codex has only gpt-6-luna). Task ready: `dev/notes/speed_research/trial3_score_audit_task.md`.
        Asked the user: A refill -> GPT audits (scoring + round 4), B a fresh Claude auditor after the round-4 builder.
        Round 4 builder (Claude) running on `livept` (`livept_round4_task.md`).
- [x] **2026-11-25 03:45 PM: walked the user through how the AI tests the game** (new thread; skills learning-skill,
      me, testing-and-verification, project-memory). The user asked for it in chat, not as an app ("just explain here
      simply"), so a half-built learning page was deleted unpublished. Covered: robot players + walks, checks / frozen
      manifest / verdicts, planted bugs + MATRIX, the step-9 bench, save points + resume + auto-qualify, watching (game
      minutes, CPU), videos, who does what, step 9 start to finish, why runs look slow (30 km/h by design, filming every
      frame, Hearing.gd on the PC clock) and what "tooling" means. Asked: what to build next in the game.
- [ ] **2026-11-25 03:20 PM: NEXT = talk with the user (back, wants game dev).** Engine: Godot for now. Tooling (held
      re-proof, engine-on adapter) parked below. Open small items: two older controls need git-ignored `appdata/` in a
      clean clone (t3 `sentinel` reads `appdata/t34/`; `rv1_controls.py` needs `appdata/rv1ctl/src2`): give them tracked
      fixtures like `tools/method/fixtures/step9_walknames.json`; `make_step9_walknames.py --check` only works in `dev`
      (its R7 sources live there). The creature-search speed-up (hearing on the game clock), pick A.
- [x] **2026-11-25 03:19 PM: the step-9 hang FIXED, merged into main and pushed (`6ac0655`).** Rounds 1-3 on `step9`;
      tester (Claude) + referee blind: PASS WITH RESERVATIONS; GPT Astra 6.2: DON'T SIGN -> SIGN WITH RESERVATIONS, all
      closed. Video `dev/appdata/videos/ghat.mp4` (step 9 2:04-3:11) + `ghat_step9.mp4`. ~36 game min in all.
- [x] **2026-11-25 01:50 PM: the step-9 game hang (branch `step9` in `dev`, from main; the user: A).** Problem sometimes
      never gives up at ghat step 9 (2 of ~10 fresh producers). Bench builder Claude Opus 5.5 high (`speed_research/step9_build_task.md`):
      bench first, reproduce, plain bug -> fix + plant; design choice -> two blind specs. Then GPT Astra 6.2 audit, merge
      + push (bug fix), video of step 9. After it: the held re-proof (branch `held`, not merged; `held5_result.md`).
      Cause (bench B1, 14:01): a stale ring point (`_via_k` 3, far side of the van) kept from the van orbit; Problem
      pressed on the van's nose for good, stops_done 0, quiet 184 s (sight / hearing / breath ruled out).
      **Builder done (`speed_research/step9_build_report.md`):** plain bug, fixed (`Ghat._round_waypoint` re-checks the
      held waypoint); plant `stale_via` FAIL / clean PASS on `ghat_round_nose_bench`; hang point now gives up 68.6 s;
      fresh walk W1 step 9 PASS in 72 s (a hang-prone draw); ~9 game min. Open: `ghat_looks` whole + `prove_ghat.py
      nose` not run; design question A / B (a directed Problem's own van circling) in the report.
      **GPT as the TESTER, first try (the user: A, 2026-11-25 02:04 PM; a one-off exception to "GPT doesn't run the
      game"):** GPT Astra 6.2 high runs the after-fix tests (bench seeds, the fresh walk through step 9, the step-9
      video) and writes a verdict; the referee watches the SAME runs and writes its own verdict blind; compare. The fix's
      code audit is a separate fresh GPT child. ~0 extra game min.
      **02:16 PM: both GPT children started** (`step9_gpt_test_task.md`, budget ~25 game min: bench points incl. hang
      point 2, `prove_ghat.py nose`, a fresh recorded walk = the video; `step9_code_audit_task.md`, read-only).
      Referee's blind verdict goes in `extras/referee/step9_referee_verdict.md`.
      **02:18 PM: GPT tester blocked:** on the work account it refused (that account's own rules: no game runs, no
      skills library; `step9_gpt_test_report.md` INCOMPLETE, `12eb319`); the personal Codex has no Astra 6.2 (only
      gpt-6-luna, gpt-5.6-terra / luna). So a fresh Claude tester runs `step9_claude_test_task.md`, GPT Astra audits its
      results. **Corrected 03:35 PM:** the game-run refusal came from THIS project's `AGENTS.md` ("GPT doesn't run the
      game", the exception not yet written); the work account's file only forbids the skills library. **The user: A
      (03:35 PM): the GPT tester runs on the work account**; its task names skills to load BY NAME (GPT has them all
      via `~/.agents/skills`, the user 03:37 PM), never the library path; parked with the tooling.
      **Round 2 builder done (`step9_build_report.md` "Round 2", 0 game min):** `nose` in the gate's MATRIX (owners
      28/28, controls 27 -> 28); report + ledger corrections; ghat steps 17 / 18 really checked (own names, step 18
      `coolant > 0.99`) and `tools/live.py` refuses a walk with repeated pass names. t3 137/137, rv1 149/149, autoq
      81/81. Next: GPT Astra 6.2 re-audit; the held branch needs a fresh producer (walk file changed).
- [ ] **PARKED (the user back 2026-11-25 02:35 PM, wants game dev; referee's pick A): the held re-proof** (branch
      `held`, tip `ad07579`, not merged; `held5_result.md` + `held_build_report.md` "The referee's proof (M8)"), its two
      results audits (part 5b), and the ENGINE-ON adapter thread. Test tooling only; resume it when the user asks.
- [x] **Engine: Godot for now (the user, 2026-11-25 03:08 PM: A).** UE5 asked about; the referee's view: puzzles and the
      creature still being designed, Godot's fast AI loop + the proven test robot win now; UE5's win is the look. At the
      art stage: rebuild ONE scene (the ghat: fog, van, creature) in UE5 as a ~1-day trial, compare look + AI speed, decide.
- [ ] **Speed up the creature's search (the user asked 2026-11-25 02:09 PM; referee's pick A, after step 9 merges):**
      `Hearing.gd` line 29 reads the PC clock, not the game clock, so fast mode would hear over the wrong time. A: hearing
      on the game clock (small game-code fix, plant + GPT review), then step 9 normal vs fast side by side, several runs,
      same outcome and give-up time -> fast for steps 9 and 12 (~1.5 min saved per ghat walk). B: leave it at 1x.
- [ ] **Creatures on a nav mesh (Godot NavigationRegion3D / NavigationAgent3D), a later design job** (asked by the user
      2026-11-25; referee's pick "later", no answer yet): the game has none; creatures walk straight with a hand-made ring
      round the van. A moving van needs an obstacle or re-bake; changes every creature: two blind specs + the user's look.
- [ ] **NEXT EXPERIMENT (the user, 2026-11-24): GPT as the TESTER.** News: GPT Astra (or Sol) is strong at testing / computer use, weak at game dev. Try a GPT model running the test part (walks, watched runs, judging) while Claude still builds; compare with Claude on the same job. After the adapters (held pot, engine on).
- [x] **2026-11-24: auto-qualify resume points: MERGED into main and pushed (`a4b87b8`, the user: C)** (was branch `autoq`; `speed_research/autoq_result.md`): failed walk -> nearest resumable point qualified in 2 new games -> default REPAIR to DONE; planted bad restore -> NOT QUALIFIED -> fresh; restore check for new puzzles; found + fixed the lost-result rename race (race_bench). Controls autoq 51/51, rv1 149/149; 28.3 game min. Waiting: GPT-6.1 Sol results audit, then the user's merge A / B. Next: the held-pot and engine-on adapters.
- [x] 2026-11-17: resume v1 merged into main and pushed (`842f494`).
- [x] **2026-11-17 22:00: resume FIXED on one point** (branch `resume` in MPG_dev, `3053aa1`+notes, NOT merged: waiting on the user's A / B): ghat point 13 (step 14) qualified SAME (2 resumes, all layers), X1 / X2 DIFFERENT for their own reason, a REPAIR resume of main's walk to DONE; saving ~4.0 of ~6.4 min per repair there (estimate). `notes/speed_research/resume_fix_result.md`. Next: merge (user), then qualify points near steps 11 / 17 / 19 (17 needs a held-pot adapter), the engine-on proof.
- [x] **2026-11-17: speed research DONE** (`notes/speed_research/FINAL.md`): ~119 game min vs 225 (~1.9x) but 3 / 7 holes, 18 / 21 starting rows: did NOT pass; both models signed with reservations; `TESTING_METHOD.md` v7. Next: the user's A / B on merging the tools into main and on the skill edit; then fix resume (the user chose A).
- [~] **2026-11-10 21:30: Job A (skills compliance) nearly done; Job B (speed research) brief written. Branch `h1` in `../MPG_dev` (not merged: tools only).**
      - [x] (1) Walks resume from the last failed step BY DEFAULT: `tools/live.py --walk` (`--fresh` / `--from`), new `tools/play_walk.sh` (trial play), `tools/record_walk.sh` (resumes a failed take, joins the parts). Save points raw + the ghat's live state (the game's save rewinds mid-encounter). Proof: walk planted to fail at step 9 (mid-encounter) -> rerun with no flags resumed at step 9 and played on (`appdata/proof/resume_run*.log` in MPG_dev). Ledger: h1.
      - [x] the recorder's join proved on the ramp walk (2 takes; joins checked frame by frame). Found on the way: the ramp's wheel after a load (bug fix + `ramp_load` + plant `wheel_unlinked`, PROVED); `run_test.sh` dropped a 2nd word (now refuses). `h1` at `7923a1a`. **Merged into main and pushed (the user: A), `91b92da`. The hook is live (it fired on the next command).**
      - [x] (2) trigger tables: testing-and-verification v16 (first), project-memory v10, research v2.2, first-principles v9, game-dev v5. (3) testing skill: §3b manifest / verdicts / plants / declared setup; FINAL.md lessons. GPT plans, Claude builds: game-dev §1.6, CLAUDE.md, AGENTS.md (the user, 2026-11-10). New skill `two-model-research`. Library commit `5251657` (local, not pushed).
      - [~] (4) the compliance audit in project-memory §6; first test running: GPT Sol auditor on #6 (evidence `notes/audits/evidence_6/`, cut before the user raised resume; report -> `notes/audits/audit_6_gpt.md`). It must flag the ignored resume.
      - [x] (5) hook: `.claude/settings.json` + `tools/hooks/test_triggers.py` on `h1` (pipe-tested; live after merge + `/hooks`).
      - [ ] resume exactness (claude audit r2, from the h1 code): a restore stops the van (speed 0, engine off), `Creature._item_ms` is a stamp from the old process, non-plain fields and the creature's children aren't kept, watches restart with a fresh limit. Fix the clock stamps; add the 3-layer equality check (saved fields offline; restore == point; 3 s into the step vs the uninterrupted run) as part of the trials.
      - [x] The user (2026-11-10): **A, a joined take is fine for the final video**, the join times listed with it.
      - [~] B speed research: Stages 1-2 done (both sign `notes/speed_research/top4.md`), pilots done (~7.4 game min: uncapped 1.24x; **headless 4.96x; draw-only-at-shots 5.5x with correct shots**). Rulings R1/R1b (a GPT read leak; the 7 holes blind again + 2-3 insurance plants), R2 (score = wall-clock game minutes). **Stage 3 proper started (2026-11-10, third referee thread):** T1 + T2 build running (Claude auditor in `../MPG_speed_t1`, `trial_T1_task.md`, <= 45 qualification min, R3); GPT's T3 + T4 specs DONE (`trial_T3_spec.md` with the replay playbook ~62 fast / ~99 1x, `trial_T4_spec.md`); rulings R4 (21 plant rows), R5 (a joined take with every join SAME = clean walk); **2026-11-11: both Claude children were cut by the API rate limit overnight**; T1's work saved as WIP `45dc00f`, T1 resumed alone (0.7 of 45 min used); after T1: **the Claude auditor audits GPT's specs** (`audit_specs_claude_task.md`: keep / simplify / cut each strict piece; the user asked, 2026-11-11), GPT answers, disputes to the user; THEN the builder (T4 then T3 in `../MPG_speed_t34`, `trial_T34_build_task.md`, <= 30 min) builds the agreed version. The user: A (full plan, ETA tonight / tomorrow morning). **Skipped-rule fix (the user, 2026-11-11):** hook `tools/hooks/handoff_gate.py` blocks any build hand-off without the other model's audit (proved live); a fresh GPT compliance audit of this referee thread is running (`notes/audits/audit_speed_referee_task.md` -> `audit_speed_referee_gpt.md`); skill rows for two-model-research wait for the user's OK. Insurance plants X1-X3 designed (referee file), not yet run. Meter v2 logs WALL (R2). Then: builder builds T3/T4; replay from `speed-base` metered; 2-3 secret plants; final run; signatures. Copies: `../MPG_speed_base` (branch speed-base = 5f3e3e3 + h1 tools), `../MPG_speed_t1` (speed-t1, the pilots' tools `2e524f2`). Referee files (secret list, meter): `../MPG_referee/`. **11:35 state:** T1 QUALIFIED (suite 4.4 vs 18.7 min), GPT: accept with 3 blockers; Claude audit of GPT specs: SIGN WITH CHANGES (keep 8 / simplify 11 / cut 4, ~35 -> ~12 build h, hearing reads the wall clock); insurance plants X1, X2 proved (referee folder). Running: T1 fix round (Claude, <= 12 min), GPT answers + v2 specs. Then: disputes to the user, the builder builds v2 (gate needs `AUDITED:`), the replay. R5: the user chose A (a joined take with every join SAME = the clean walk). **12:05:** T1 fix round done (3 blockers fixed + proved; jug/places 1x; T1 used 43.7 of 45 min); GPT re-checks it; GPT answered the spec audit (20 / 24 agreed, v2 specs `trial_T3_spec_v2.md` / `trial_T4_spec_v2.md`); D2-D4 with the user (referee pick A/A/A, built as removable parts); **the builder builds v2** in `../MPG_speed_t34` (`trial_T34_v2_build_task.md`, <= 20 min, writes `REPLAY_USAGE.md` for the blind replay). **2026-11-14:** both Claude children cut by the rate limit again (11-11 ~12:30), checkpoints saved the work (T1 `c880e3d`, builder `f83221c`). Now ONE Claude child at a time: T1 round 2 finishing (~2.6 min left), then the builder resumes (4.6 of 20 used; resume note in its task file).
- [ ] **2026-11-10 NEXT THREAD (the user: go). Two jobs, in order:**
      **A. Skills compliance** (a model ignored "resume from the failed step" all of #6's walk: 10 trial plays restarted from step 1 though `LiveControl.gd` has save points + resume, documented in `notes/TESTING_METHOD.md`). Agreed fixes, the user's order: (1) the walk runner resumes from the last failed step by default (and the trial-play / record scripts use it); (2) a "when X -> do Y" trigger table at the top of each skill (testing-and-verification first); (4) a compliance audit at each milestone: a fresh model gets the skills + the run logs and marks every rule followed / broken / n.a. with evidence; write it into `project-memory`; first test: audit #6 (`notes/ROUGH_NOTES.md` 2026-11-09/10, the run folders); (3, after) a hook reminding the triggers when a walk / test / recording command runs. Also: update `testing-and-verification` with the current method (manifest + verdicts PASS/FAIL/INCOMPLETE/STALLED, planted-bug proofs via `core/Plant.gd`, declared setup = untested: play the walk with real inputs before trusting a clean run; FINAL.md's "lessons proposed" list). The user asked for these skill edits (no need to ask again); follow `D:\mine\Agentics\Skills\AGENTS.md`.
      **B. Cut the game-running time** (#6 day 2: ~3 h 45 m of 5 h was the game running: 3 full runs 59 m, 10 trial plays 52 m, single-scenario reruns 40 m, planted-bug runs 27 m, 3 takes 23 m). Two-model research like the test-method one (Claude Opus + GPT, separate threads; brief `notes/SPEED_RESEARCH.md`). Benchmark: replay #6 day 2 from `g15` `5f3e3e3` (it holds the 6 walk-found holes + the jug bug; the referee keeps the list secret) to "7 scenarios green + walk clean + video"; score = game-running minutes; target <= 1/3 of 3 h 45 m with all 7 holes found and all 27 plants still caught. Seeds: note-and-repair walks (log every break, set the promised state, go on; fix all, play once), resume from the failed step, faster than real time, only the changed scenarios while fixing and one full run at the end, jump to the moment under test, two games at once. Write the process as the skill `two-model-research` (testing research = example 1, this = example 2).
      Also open: the ramp's two older flaky steps (can in the river, leg-up miss): bench each.
- [~] **2026-11-10 20:00: #6 `g15` DONE, waiting for the user's OK on the video (take 3, `appdata/videos/ghat.mp4`, 6:41, all 21 steps, nobody taken).** Final clean run 3 PASS (124 / 124), 27 / 27 plants PROVED (FINAL.md addendum). Game fixes from the walk, each with check + plant: jug left on the road, tail lights, the net undone by a long hold, Problem stuck on its round, after the hot cap it listens 10 s (user: A), it stares so you get >= 24 s to hide, fog limits its sight to 15 m (user: A). **On OK: merge `g15` into `main`, push as sriram403.** Then: the ramp's two older flaky steps (can in the river, leg-up miss), each on a bench.
- [~] **2026-11-10 (stopped by the user at 00:05): #6 on `g15`, L6 nearly done. NEXT THREAD, in order:**
      1. Apply `notes/g15_pending/l6_final.py` (removes the stall drag: measured useless, 32 vs 36 m; window-lean plant to 2.0 m) with `python notes/g15_pending/l6_final.py`; compile.
      2. Planted-bug proofs (`notes/g15_pending/prove_ghat_2026-11-09.txt`): 18 of 21 PROVED. Left: `lean_close` (rerun group `lean` after step 1), `endless_window` NOT PROVED (with P2 never holding breath the search still ended: find why the plant didn't stop it, or what the check needs), `no_stall_drag` dropped (step 1).
      3. OPEN bug: the jug on the rack sometimes 77 m from the van (2 of ~5 `ghat_jug` runs; ROUGH_NOTES). Test bench ready: `notes/g15_pending/jugbench.txt` (apply with `patch.py` to `FindingNaresh/scripts/dev/PlayTest.gd`, run `tools/run_test.sh ghat_jug_bench`).
      4. Re-freeze (`python tools/method/freeze_ghat.py`), one final clean run `tools/method_run.sh ghat` (~20 min, all 7 must PASS).
      5. The walk: `python tools/live/make_ghat.py`, `tools/record_walk.sh ghat` (~10 min video), watch it, send with times. Two failed takes: stop and tell the user.
      6. Write the FINAL.md addendum (#6 port) + ledger proof table; the user's OK on the video; then merge `g15` into `main`, push as sriram403 (main's local note commits go with it).
- [~] **2026-11-09: #6, the ghat: AGREED, build next** (`design/PUZZLE_CHANGES.md` #6, "The user's answers (2026-11-09)", 11 points). Build in `../MPG_dev` on a new branch `g15` from `main`, in layers, each ending in a test:
      - [x] L1 the heat rule (all encounters): seen -> heat + leak until it loses interest; harder driving = hotter; breakdown before the pass; no puncture at #6. `ghat_heat` 0 failures (3 driving profiles), `van` adapted. **Two picks pending the user:** Q1 B (seen at hairpin 1: hairpin 2 leaves 170 m, too short), Q2 B (TEMP/COOL bars hidden only while one is interested). Ledger: #6 L1
      - [x] L2 Problem's looks (eyes, head, lean, sniff, give-up turn) and sounds (whine, ticking, hiss). `ghat_looks` 0 failures
      - [x] L3 the shade-net tarp, seen from inside. `ghat_net` 0 failures (two layers: dark outside, faint weave inside)
      - [x] L4 coolant: on board first, else 3 springs + steel pots; S2 hot cap; S3 hold breath; S5 Naresh's note. `ghat_places` 0 failures; `ghat_spring` passes end to end (breath both ways, the hot cap brings it back, two trips after a sloppy hide); `ghat_jug`: a test-only issue left (the jug 75 m from P1 at the rack: being measured). Design holes found and fixed on the way: ledger #6 L4
      - [x] L5 marks that stay (saved) + the end-credits turn; save mid-encounter -> before hairpin 1 (Q1). `ghat_marks` 0 failures
      - [~] L6 the test method ported to #6, checks proved; the walk + video (~20-30 min). Ported: `tools/method_run.sh ghat` (GHAT=scenarios, FIXTURE=plants), 113+ required checks (`tools/method/make_ghat_manifest.py`, `freeze_ghat.py`), work receipts, `dev/GhatWatch.gd` H1-H3, `core/Plant.gd` (21 planted bugs, off by default). `ghat_net` PASS under the method. Next: the clean run of all 7, the planted runs, the walk (`tools/live/make_ghat.py`), record, send
- [x] **2026-11-08: #6, the ghat pace notes: proposal with the user** (`design/PUZZLE_CHANGES.md` #6: no driving away; the figure "Problem" sees you and the van heats + leaks until it loses interest; breakdown, hide, coolant; the tarp see-through from inside; S1-S6, Q1-Q4). The user: port the test method to #6. Nothing built.
- [x] **2026-11-06: next is puzzle #6, the ghat pace notes: waiting for the user's play** (F1 → Puzzles → 6, sheet: `notes/TEST_PUZZLES.md` #6) and what to change. Nothing built. Then the usual: propose (hardest first), a new branch from `main` in `../MPG_dev`, build, record, their OK, push. Still to decide when #6 is built: port the test method from `g14-final` to it (~1 hour, untested on a second puzzle).
- [x] **2026-11-06 17:00: method final-2** (`g14-final` `669071c`): the 4 missing checks added; clean PASS; X1, X2, X5, X7 each FAIL by name (checks written after seeing the bugs). **`g12` merged into `main` and pushed (the user's OK).** The method itself stays on `g14-final` (test code, not merged).
- [x] **2026-11-06 16:45: the test-method research is DONE.** Final method on `g14-final` `ceb63e3` (local, not merged): `bash tools/method_run.sh ramp`. Exam: secret 3/7 caught; S1 9/10 PASS + 1 INCOMPLETE (below the 10/10 target); stuck step caught in 5.5 s; stale field -> TEST. Both auditors SIGN WITH RESERVATIONS (`notes/method_research/FINAL.md`). S7 (second puzzle) skipped by the user (cost). **Next (both auditors' advice):** add 4 checks for the misses (rewards on the bench, the refitted wheel turns, the van drives straight, a leak boils and stops the van) and prove each against its bug and the clean game (~12 min of runs). `g12` merge still waits for the user's OK.
- [~] **2026-11-06 ~15:00: Stage 4: three rounds done** (r1 blind proposals, r2 audits, r3 merged draft 16 agreed + GPT signs/holds). The user decided the 4 held points (M11 one try; M10, M6, M15 Claude's side). Build text `final_decisions.md` -> **next: an Opus builder builds `g14-final` (~1 h), referee requalifies, freeze, exam.**
- [~] **2026-11-06 14:05: Stage 3 done. g2 built (29 min) and scored**: health side strong (T4 1/1, N5 caught in 5 s, S1 10/10), not a detector (P1/P3 pass as INSTRUMENT OK), (a)/(b) INCONCLUSIVE; `g2_a0` arms missed 3/4. **Next: Stage 4, the final exam (secret set + second puzzle) and signing.**
- [~] **2026-11-06 ~13:10: GPT's turn done** (`audit_c2_gpt.md`: c2's score holds in scope; g1 CHANGED: driver and freeze rule retired, its outcome records kept; `trial_g2_spec.md`: baseline x3, 3 one-factor pairs (reset wait, steering release, input phase), swimmer pair, 59.5 min). Ruling R15 (ERROR / INCOMPLETE apart from NOT REACHED; T4, N5). **Next: the Opus builder builds g2 on `g13-trial-g2`.**
- [~] **2026-11-06 13:20: c2 scored** (S1 10/10, S2 6/7 with P6 1/3, S3 hole: a stale field read gives a silent NOT REACHED; a stuck test step unseen by c1's rig). **Next: GPT answers g1 + c2 and specs g2; an Opus builder builds g2 on `g13-trial-g2`.**
- [~] **2026-11-06 (second referee thread): research RESUMED. The user: c2 next (A); report at each stage end and keep going (A). Ruling R12 (rules not reached by the driver = NOT REACHED, coverage reported). c2 (state checks) briefed to the Claude auditor on `g13-trial-c2` from `g12` `d4a09f0`, cap ~1 h.**
- [~] **2026-11-05 (referee thread): the research PAUSED after trial g1 (the user, B: stop after g1).** Done: baseline (`ramp` 1 failure), scoreboard + rulings R1-R11, practice set P1-P7 proved, Stage 1 (14 ideas), Stage 2 (top 4 agreed in 2 rounds, `top4.md`), **c1 passed** (rig 10/10, S3 3/3, S4 4/4), **g1 failed qualification** (driver line, an impossible freeze rule). **Resume:** send g1's report to the Claude auditor, which builds **c2** (state checks) on `g13-trial-c2` from `g12`; then GPT answers g1 + c2 and specs **g2** (causal comparisons; first question: why 66.6 km/h lands or misses); then Stage 4, the final exam (the referee's secret set is outside the repo) and signing. Branches `g13-trial-c1`, `g13-trial-g1` are local; nothing merged or pushed. Full state: `notes/method_research/scoreboard.md`.
- [~] **2026-11-05: test-method research started in its own thread (Claude Work Opus + Codex Work GPT Sol, strict auditors, GPT doesn't write code). Brief, rules and process: `notes/TEST_METHOD_RESEARCH.md`; results: `notes/method_research/`. `g12` waits unmerged.**
- [~] **2026-11-05: research format (the user): no reference recording. 7 solutions from each model (14), both agree on a top 4 (2 each), tried in turn; each result and its reason goes to the other model, which may stop or change its plan. The scoreboard decides, disagreements explained. New thread not started: my suggested tweaks and the account question are with the user.**
- [~] **2026-11-05: test-method research, NOT started (the user: no new thread yet; `g12` not merged until the method exists).** Ideas from Theo's video, with the user: score methods by a shared benchmark on the ramp: passes on the working game over many runs, catches hidden planted bugs (old real ones from git), says game or test is wrong. Reference: a recording of the user's own play. A separate judge looks at the video. Not yet played by the user: a miss, a boiling engine, P2 left behind.
- [~] **2026-11-05: the user played the ramp: "the whole thing works on my playthrough"; the problem is how the tests are written (scripts that predict the future).** Plan, the user's: first agree here on what went wrong; then a new thread where two agents (GPT Sol high, Opus 5.5 high) discuss and must agree on one method for verifying complex play in the engine. Merging `g12` still needs the user's explicit OK.
- [~] **2026-11-05: the ramp jump built on `g12` (`../MPG_dev`), NOT merged,
      NOT pushed: waits for the user's look at the video
      (`appdata/videos/ramp.mp4`).** The user's picks: wheel through the
      shutter into the hut; nuts snapped, new ones in the hut's toolbox; a
      miss goes in the shallows, back to the run-up; dead control hut and
      snapped pole kept, gate/fence/carts gone; git for the benchmark folder
      (done, local). Passenger filming the jump: `notes/POLISH.md`. Gap kept
      at 14 m (the user, 2026-11-05: A). As built: `design/PUZZLE_CHANGES.md`
      "The ramp jump". Next: the user's verdict, then merge into main and
      push.
- [~] **2026-10-20: #5 the lift bridge CUT (the user).** The whole seesaw
      puzzle comes out of the game. Its full brief is saved as a model
      benchmark: `D:\mine\Agentics\FutureModelTestTasksridge-puzzle-from-naresh.md`
      (+ `.GRADER.md`, the traps; `README.md`). The build is kept on branch
      `g11`, tag `bridge-puzzle-reference` (local, never merged). In its
      place: **a ramp jump, a fun thing, not a puzzle** (speed up, jump the
      gap in the van, a tyre breaks off on landing, found in the hut at the
      far end with other things). **Next: the ramp proposal is with the
      user (A / B answers); nothing built yet.** Then: branch `g12` from
      `g11`, delete the bridge (LiftBridge, BridgeGate, carts, flap, story
      flag, DevMenu, SaveGame, StormFront, its PlayTest scenarios), build
      the ramp, test, record.
- [x] **The test window (the user, 2026-10-19): fixed, the user watched
      it ("I can see the game, and my mouse and keyboard stay with my own
      window"), pushed to main.** Cause: Godot's no-focus flag hid the
      window. Now: visible, click-through, can't take focus (the taskbar
      button shows it on top and hands focus back), placed before the world
      loads. ROUGH_NOTES 2026-10-19, ledger "test window".
- [~] **Now: #5 round 2b, a lively seesaw (agreed 2026-10-19, PUZZLE_CHANGES #5 "Round 2b"):** knife edge (one person tips it), 12 deg at rest, four blocks 300-700 kg, two-person walk over. Built on g11 (not merged, not pushed). `seesaw_live` and `bridge_mistakes` pass; hanging off the raised end (1 m) = burst tyre + back to the gate (new: a change for the user to judge). `bridge`: the crossing bot fails (not worked on, by rule). Video `appdata/videos/puzzle5.mp4` (97 s) shows 5.0-5.6; stopped after 3 recording rounds: 5.7 (a block tips it) hit a real bug, a cart on the flap ("Basis must be normalized"), fixed, not yet re-run; 5.8 (the van into the pit) not recorded. Seen in the video: a wooden pier top sticking up at the far end of the gap. Then (the user: "record the rest"): `make_puzzle5b.py` (5.0, 5.7, 5.8) -> `appdata/videos/puzzle5b.mp4`: 5.7 works (P2 put behind the 300 kg cart, it tips the bridge alone); **stopped after 3 rounds on 5.8**: creeping on at 6 km/h the van stalls nose-up where the flap meets the 12 deg leaf (seesaw_live only got on at speed, up to 32 km/h), and P2 fell in the river walking past the flap to the roadside. The near pier moved under the flap's hinge (its top stuck up). The user chose B: 12 deg kept, the flap 12 m (six planks), full width with kerbs. `seesaw_live` passes with a careful driver (throttle < 5, brake > 7 km/h): through the dip at 7 km/h, 2.5 m up the leaf. `bridge_mistakes`: all pass except the shove (the van run at a cart in the test never reaches it: 3 rounds, stopped; first round it angled into the flap's kerb and hung on it, the kerb held). Then "record the rest" (2026-10-20): the user's screenshot showed the van's back wheel in a hole at the flap's hinge: the road's points are 2.09 m apart, the last plank ended at 12.67 m, the flap was hinged at 12.0. Fixed (hinge at the measured plank end), seam probed flush. Walk runner's watcher fixed: it switched off when Naresh wasn't in the scene; now also stops on a van standing still 5 s with the throttle down (`van_stuck_report`). Live-watched run (`puzzle5c`): the van creeps over the flap and up the bridge at 6 km/h fine; **past the middle, as the bridge tips (12 -> 4.6 deg), the van nearly stops (0.4 km/h, throttle down, all wheels on the leaf, nothing ahead)**. Suspect: `_carry_van` setting the van's transform every tick fights its engine. Fixed (2026-10-20, ROUGH_NOTES): the van's carry deleted (it sank the van), turn cap 7 deg/s, the flap laid from the angle (a snap left it pointing up). `seesaw_live` passes, `seesaw_dip` (test bench, snap + swing-back) passes, `bridge_mistakes` passes but the shove (the hut part is flaky). Video `appdata/videos/puzzle5b.mp4` (2:08: the block tips it, the van creeps into the pit) sent. The shove fixed on a test bench (`shove_bench`): on the flap's slope the van stopped dead against a cart 3.47 m out while the shove only fired inside 3.1 m; now 3.7. The hut's crate step made steady (stop 1.1 m out, square to the wall): `bridge_mistakes` 0 failures twice. Video `appdata/videos/puzzle5d.mp4` (the shove) sent. **#5 round 2b: everything passes but `bridge` (the old crossing bot, not worked on). NEXT THREAD: ask the user for their OK on the videos (or their changes after playing F1 -> Puzzles -> 5); on OK merge g11 into main and push as sriram403.** Was: the user: "it didn't even seesaw" (B: nothing moved).
      State on branch `g11` (`../MPG_dev`, last commit `a2859ec`, NOT
      merged, NOT pushed): see `design/PUZZLE_CHANGES.md` #5 "Round 2" and
      ledger #5 round 2. `bridge_mistakes` passes (pit + restart, shove
      throws the van + cargo flies, drop off the raised end bursts a tyre,
      the hut: crate + leg-up, lock only inside and level, the reward).
      `bridge` passes up to the crossing; the crossing played by the
      real-input bot (`bot_cross`, PlayTest end) gets about half-way.
      **Ask the user first** what "didn't seesaw" means (the look? it
      should rock visibly with people on it? the numbers?) before more
      work; then the video (`tools/live/make_puzzle5.py` is round 1's, to
      rewrite). Don't loop on the bot (2026-10-19: 1.5 h lost).
- [~] **2026-10-07: puzzle #2 agreed** (your answers: power here, one
  shared napin, restart on a fall, one map held by one player, S1-S4; your
  three fun mechanics: head-butt, map snatch, push out of the van).
  **Building in `../MPG_dev` branch `g4`:**
  - [x] `puzzles/WindmillPower.gd` (replaces WindmillBrake): the 24 m
        windmill, the lever, the legs, the fall + restart, the ladder, the
        chest + napin, the J1 gate + fence, street lamps (S3), S2 re-slip
        (`design/PUZZLE_CHANGES.md` #2 "As built")
  - [x] Head-butt, one map / one holder, the napin, the push out
  - [x] Story, DevMenu (Puzzles → 2 starts in the van at the gate),
        SaveGame, jumps
  - [x] Tests: `windmill` (0 failures, 68 s), `windmill_fall` (0),
        `fun` (0, after the butt pops loose things up), map, story, dev,
        feedback, tower, puzzle_resets, save: 0; set:opening (5): 0
  - [x] TEST_PUZZLES #2 rewritten (+ the controls table)
  - [x] The walk `puzzle2` recorded (236 s, every step passing):
        `appdata/videos/puzzle2.mp4`, sent. Found by the walk and fixed:
        the stone footings blocked walking (sunk to 0.12 m); a butt at a
        leaning leg beside your head missed (a ball just ahead of the head
        counts too); E went to the ladder behind your partner instead of
        the map (the nearer one wins); after a fall you were put behind
        the lever's post (now the lane side); the ladder said "[?/?] Climb"
  - [x] smoke (23 scenarios) and set:puzzles (7): 0 failures
  - [x] Your ask (2026-10-07): a way to test the co-op puzzles alone. You
        chose option 1: **TAB keeps holding** (the player you leave keeps
        holding E / W; both screens say so; F1 Puzzles toggle, on by
        default). Test `solo` (0 failures), walk `solo2` recorded (92 s:
        one keyboard gets the windmill turning), `appdata/videos/solo2.mp4`.
        Sheet: "Testing alone" at the top of TEST_PUZZLES
  - [x] **Your own test of #2** (2026-10-07): five changes (butt visuals,
        legs showing each butt, the chest and its note, a power hut with a
        wire to the gate, a proper gate) + the rule "built for humans: no
        awkward placement" (PRINCIPLES 10, CLAUDE.md, AGENTS.md, memory)
  - [x] **Round 2 agreed** (all, S6-S8, + a bigger walkway; new rule:
        lived in, never programmatic)
  - [x] **Round 2 built** (`../MPG_dev` branch `g5`, merged into main,
        not pushed; `design/PUZZLE_CHANGES.md` #2 "Round 2: as built").
        Walk `puzzle2` recorded again (280 s, every step passing), sent.
        smoke 23, set:opening 5, set:puzzles 7, windmill, fall, fun, solo,
        save: 0 failures. Found on the way: a G that threw a crate also
        head-butted (the crate flew 30 m); the napin sat on the closed lid;
        the CLANG filled the butter's view. **Open:** a van can still get
        round far out (east through the trees, west over the open hill):
        your call. A butted can only goes ~0.8 m (weak; to look at)
  - [x] Your answer: woods block vans (option 1). Built: undergrowth
        between close trees (van-only, brambles and logs to see), the
        windmill's meadow fenced along the lane with a stile; your two asks
        on the way: the fall comes down on whoever is next to it, else the
        lever player; the lamp line beyond the last lamps wrecked by a storm
        (foreshadowing). gate_bypass (12 runs), windmill, fall, fun, solo,
        save, smoke, set:creatures: 0 failures. Walks puzzle2 + solo2
        recorded again, sent; merged into main (not pushed). set:driving
        stopped (you: the long sets only before a push)
  - [x] **Pushed** on your "push" (2026-10-08, main `e96c48b`)
  - [~] The full run in the background in `MPG` (log
        `appdata/full_after_push2.log`); findings go under #2 in
        `notes/CHANGE_LEDGER.md`, fixed next round
- [~] **2026-10-08: puzzle #3, the barn maze: your changes heard, my
      proposal written** (`design/PUZZLE_CHANGES.md` #3: ~50 m maze, the
      silo as the guide's tower, a flag for the walker, ~12 landmarks with
      twins, 5 pits back to the gate, snow from the middle, guiding from
      memory, jump scares, the chest with tyre / fuel / coolant; the
      weather across the journey; flagged: the push already exists).
      **Agreed** (2026-10-08: the push moves here; the snowball to the
      next optional puzzle, #4; clouds with sun at the start; snow only
      here; clear sun at the last tower; Naresh's sketch, no hay blower;
      S1-S4). Building in `../MPG_dev` branch `g6`:
      - [x] the maze: 14 x 14 cells of 3.5 m (50 m), loops, 3 m hedges,
            the arch, flag rack, back gate (behind the barn now)
      - [x] the silo: cage ladder, deck with rail, Naresh's sketch + note
      - [x] landmarks (12: tall, low, twins), painted arrows, the bell (S2)
      - [x] pits (5) -> out of the drain by the front gate, straw on view
      - [x] jump scares (5, only walking back out of a wrong turn)
      - [x] the chest: spare tyre, fuel can, coolant; the push unlocked
            (the spare goes on the van's empty mount)
      - [x] weather: cloud sky everywhere (a sky shader), far thunder, the
            maze's snow (from the middle, clears at the chest), footprints
            (S1), Naresh's text (S3)
      - [x] S4: the snow curtain over the barn, seen from the ridge
      - [x] (your add) light snow while travelling from J1; the world
            slowly whitens after the maze (terrain, trees, rocks; road
            dark); stops over the ghat, melted by the coast
      - [x] DevMenu (starts in the barn yard), Story, SaveGame, reset
      - [x] tests: maze (21 checks), weather, maze_views, fun, dev, save,
            puzzle_resets, mood, story: 0 failures. smoke: 1 (the dusk
            promenade at 91 fps with the full run alongside: rerun alone)
      - [x] sheet #3 rewritten (TEST_PUZZLES, in `g6`); ledger entry #3
      - [x] the walk `puzzle3` (13 steps, every step passing) recorded:
            `../MPG_dev/appdata/videos/puzzle3.mp4` (4 min), sent. Found by
            it and fixed: a spent use zone (the open back gate) hid the spare
            behind it; P1 too far from the arch note; P2 round the van's
            front; Puzzles 3 starts with the spare mount empty (as after the
            opening's puncture)
      - [ ] frame rate alone (after the full run in MPG ends)
      - [x] **your look at the video** (2026-10-12): round 2 wanted: bigger,
            marks for the chest and exit, the guide drives the van round to
            the exit in the snow, doors (real, fake), a kid's tune when you
            rush, scares on the way in too (corners, looking back, a
            distraction on the ground, sounds)
      - [~] **round 2 proposal written** (`design/PUZZLE_CHANGES.md` #3
            "Round 2", S9-S14). **Agreed** (2026-10-12: 18 x 18, the guide
            chooses, no child voice, doors 3/4/1, S9-S14). Building in
            `../MPG_dev` `g6`:
            - [x] 18 x 18, the bigger flat ground, the track round to the exit
            - [x] marks: the chest's lantern pole, the exit's windsock, board, lamp
            - [x] doors (real, one-way S12, fake, the loop) in the back half
            - [x] the music box (rush, S11 hint)
            - [x] scares on the way in: corners, spins, distractions, sounds;
                  S9 the follower, S10 small footprints, S13 the stumble
            - [x] Naresh's silo note: the van run, the horn (S14)
            - [x] tests maze, maze_frights, maze_van: 0 failures; walk
                  `puzzle3` (15 steps) recorded and sent. Found on the way:
                  two doors piled on one edge, a teleport counted as a spin,
                  a figure 1 m away is a blur (now >= 1.8 m or not now), the
                  fake's bricks hidden in the hedge, the push note's zone
                  hiding the spare, the van parked against the hay bales
            - [x] **your look at the video** (2026-10-12): round 3 wanted
                  (the guide sees through the snow, flags: two, hidden doors
                  take them, spares in the maze, no drop; the guide draws
                  the plan as the walker finds it)
            - [x] **round 3 agreed** (2026-10-13; plus: frights only when
                  roaming the same area, up to 3, none while progressing)
            - [x] per-player fog: the walker's blizzard, the silo sees
            - [x] flags: two from the rack, hidden gaps snag one, 4 spares
                  in the maze, the stumble only jolts
            - [x] the guide's plan: pending cells, hold E to draw, S15 cross
            - [x] frights only when lost (<= 3 per spell)
            - [x] tests maze, maze_frights, maze_r3: 0 failures; walk
                  `puzzle3` (17 steps) recorded, sent. Found by the walk: one
                  press of M / D-Down closed the plan and opened the road map
            - [x] **your look at the video**: "all good" (2026-10-13). Merged
                  `g6`, **pushed** (main `0f2f077`)
            - [x] frame rate alone: 144 fps (the cap) driving in the snow
                  and in `perf`; the 91-123 fps readings were two games
                  running at once
            - [~] the full run in the background (`appdata/full_after_push3.log`);
                  findings under #2 / #3 in `notes/CHANGE_LEDGER.md`
- [x] **2026-10-14: the full run after #3** (resumed twice, 108 scenarios):
      6 failures + 1 script error, all fixed in `../MPG_dev` branch `g7`
      (rack slot aim, the maze's curtain per player, weather / crash /
      puzzle_resets tests); frame rate alone 143-144 fps. Your yes: the
      spare is used up (no spare = no "Take the spare"; tyre test checks).
      `g7` merged, **pushed** on your OK (main `a64379e`); full run in the background (`appdata/full_after_push_g7.log`)
- [x] **2026-10-14: two more full runs read, fixes pushed at once** (your
      rule 27): g8 the run split (it always broke off at 3600 s), g9 no
      random act while Naresh holds what he was told to (he let go of the
      mast's dish), the save test's slot. main `e2c2bf0`. The next full run
      stopped by you: from now on a full run only at a milestone checkpoint
      (all puzzles tuned), each fix tested on its own (rule 26)
- [~] **2026-10-17, new thread: puzzle #5, the lift bridge**: waiting for
      your play (F1 → Puzzles → 5) and what to change. Remember: no power
      from the water works any more (the windmill already powers a way
      open). Today: the hut runs on `PowerLine` (water works turbine);
      wedge (RAISE + pull), the 30° cut-out, ride the counterweight.
      **Your ask: my improvement first. Proposal written**
      (`design/PUZZLE_CHANGES.md` #5: hand crank + loading the
      counterweight, kick-back, leg-up, S1-S4, 6 questions). Waiting for
      your answers (and your play); nothing built.
      **Then your ask: physics, much cleverer, researched.** Research done
      (sources in PUZZLE_CHANGES #5 "Round 1b"); three plans written
      (1 the seesaw, my pick; 2 tow it down with the van; 3 the snowball
      counterweight). Waiting for your pick; nothing built.
      **Agreed (2026-10-17): plan 1 alone, river A (wade out), 6/10.**
      Building in `../MPG_dev` branch `g11` (ledger #5):
      - [x] the seesaw leaf, stones, lock, barred door + hatch, dead hut,
            snapped pole, notes, hints; the leg-up; swimming / wet
      - [x] tests `bridge` (leg-up, door, lure, one at the tip, down
            gently, two stones hold it, lock, van across), `bridge_mistakes`
            (slam, rides back up, the river, a stone sinks, axle lure)
      - [x] found and fixed: tuning from where people really stand (8.7 m),
            players and stones carried by the turning leaf, heavy things
            hugged at the belly, a carried stone wedging on another
      - [x] repeat runs of `bridge` (3 of 3 after the fixes);
            `puzzle_resets` passes; sheet #5 rewritten (TEST_PUZZLES)
      - [x] walk `puzzle5` recorded (2 min 54 s, every step passing),
            sent. Found by the walk and fixed: the bridge deck's 0.4 m step
            (now ramps), a jump to the bridge split the hose, the door's
            zone caught the aim at the note, the lock's note covered its plate
      - [x] **your look at the video** (2026-10-19): round 2 wanted (a real
            seesaw the van balances across, blocks of different weights,
            the van shoving them = thrown back, the lock room on the far
            side with fuel / coolant / tyre, a hand-wound gate with the
            leg-up over the fence; bug: the lock reachable through the hatch)
      - [ ] round 2 proposal written (PUZZLE_CHANGES #5 "Round 2", S1-S4,
            4 questions); **waiting for your answers**, nothing built
- [x] **Bug (your report, 2026-10-17; fixed and pushed 2026-10-19, "The
      test window" above):** the quiet test window shows nothing when you bring it
      up (dark strip + white; screenshots inside are fine). Likely the
      no-focus / mouse-passthrough flags from `e52d8fd`. Fix, test, push.
- [x] **2026-10-17: #4 approved ("continue"), merged and pushed** (main
      `f2026b2`; on main: relay, relay_kb, snowball, bino_zoom and smoke,
      0 failures)
- [x] **2026-10-14, new thread: puzzle #4, the lookout boards** (optional,
      Ridge Track; `puzzles/LookoutRelay.gd`): **waiting for your play**
      (F1 → Puzzles → 4) and what to change. **Played; your asks: codes on
      the landmarks, scroll zoom, hardness 7-8/10. Proposal written
      (`design/PUZZLE_CHANGES.md` #4, S1-S4, 5 questions); waiting for your
      answers, nothing built.** Agreed (2026-10-14: one picture a place,
      sway, a wrong code resets the box itself, the snowball, S1-S4, the
      barn's snow made realistic). **Built in `../MPG_dev` branch `g10`:**
      pictures on six landmarks, the riddle sheet, the handle, the snowy
      sign and snowballs, zoom 2x-8x with sway, view lanes, the snow
      shower. Tests relay, relay_kb, relay_views, bino_zoom, snowball,
      puzzle_resets, maze_views, save, binoculars: 0 failures. smoke: the
      `mouse` check fails only in `MPG_dev` (main's code too; open, see
      ROUGH_NOTES). Walk `puzzle4` recorded (3 min 14 s), sent. **Next:
      your look at the video.** Also pushed at once (your report): test
      windows can't take your mouse / keyboard (main `e52d8fd`).
      Agreed already: the snowball
      goes there (old snow lying on the high ridge). Then: proposal (S1, ...)
      in `design/PUZZLE_CHANGES.md` #4, your answers, build in `../MPG_dev`
      (new branch `g10` from main), tests, walk `puzzle4` recorded, your OK,
      push. (The stale windmill round-2 sub-items that sat here were all
      done in `g5`.)
- [x] **2026-10-06: puzzle #2, the windmill: your changes heard, my
  proposal written** (`design/PUZZLE_CHANGES.md` #2: a 24 m windmill with
  four legs and one neck, the J1 power gate, the lever held to spin it up,
  sliding legs head-butted back, it falls on you if you're slow, the
  ladder unrolls, the napin in a chest at the top, the map at P2's home,
  the head-butt as the first fun mechanic; S1-S5; 5 questions).
  **Waiting for your answers; nothing built.** Your new rules written down
  (both out of the van, no repeats and I flag yours, 3+ fun mechanics,
  real consequences): PUZZLE_CHANGES, PRINCIPLES 10, CLAUDE.md,
  AGENTS.md, MASTER_PROMPT rule 25, memory
- **2026-10-06: the GitHub test is manual only now** (you: it duplicated
  the PC tests; it had been red since 2026-09-25 unnoticed). Its failures
  were all in the tests on a faster headless machine (timing by the wall
  clock, test order, no textures headless): fixed. Nothing to check in the
  new thread.
- **2026-10-05 (late): puzzle #1, the water works, approved ("great, push
  it") and pushed. Hand-over: puzzle #2, the windmill, in a new thread**
  (you start it by sending `notes/MASTER_PROMPT.md`). There: you play #2
  (F1 → Puzzles → 2), say what to change; I propose, build, record, you OK,
  push. Still open from G's start (answer when we get there): music
  (where, what feel, CC0 or made here), settings (anything beyond
  sensitivity / volumes / text speed), the .exe (download ~1 GB of export
  templates to `tools/`; only for you or on GitHub too), the final
  playthrough video (one or per milestone).
- [~] **2026-10-05, new thread: Milestone G (Finish) explained to you and its
  open questions asked** (order, music, settings, the .exe export, the final
  QA). Nothing built until we agree (rule 3).
  - [~] You chose to start with the puzzle talk (the first item of the
        polish list). Going through the 16 puzzles in journey order; each
        agreed change gets written into `notes/POLISH.md` (Puzzles)
    - [x] Your ask: one play sheet for all 16 puzzles, `notes/TEST_PUZZLES.md`
          (F1 way in, the idea, steps, what you should see). Not walked by
          me (you said not now)
    - [~] You play them one by one; we discuss each puzzle's changes
      - [ ] #2 the windmill (next, new thread)
          (`design/PUZZLE_CHANGES.md`)
      - [x] #1 the water works: your changes (split rooms, the pump house
            key on the water tower, the grey tank bursting sludge = slow
            motion, grey fills fast, valve turns gulp blue into grey) +
            S1-S4, **agreed (2026-10-05) and built** (`../MPG_dev` branch
            `g2`, merged into main, not pushed; `design/PUZZLE_CHANGES.md`
            "As built"). Tests: waterworks rewritten, set:puzzles (7) and
            smoke (23): 0 failures. Found by the walk: the old door was
            boxed in by the intake pipes (the doorway now faces the tanks);
            the standpipe's zone was too big to aim at from inside it.
            The walk `puzzle1` recorded (150 s, every step passing):
            `../MPG_dev/appdata/videos/puzzle1.mp4`. **Next: your look at
            the video** -> approved with round 2
      - [x] #1 round 2 (you, after the video): fill P2's jug at a tap on
            the blue tank instead of a jug appearing; a checklist text from
            P1 in the opening (not blocking); every instruction in
            Naresh's voice. **Agreed (your picks + S5-S7) and built**
            (`../MPG_dev` branch `g3`): the brass tap, P2's jug filled
            there, his notes (5) + the journal's notes page, the fragment
            and the leaky oil can on the bench, the self-ticking checklist,
            the opening ends when you're both in the van. Tests: waterworks,
            opening_skip (new), puzzle_resets: 0 failures. Found: a jug off
            the rack on a slope snagged and dropped (now straight to your
            hands). smoke 23, set:opening 5, set:puzzles 7: 0 failures. Walk
            `puzzle1` recorded again (163 s, every step passing).
            Approved by you ("great, push it"), pushed
      - [x] New rule (you, 2026-10-05): loose asks are shaped to fit the
            puzzle and world, proposed first, my own ideas added
            (`notes/PRINCIPLES.md` 10, CLAUDE.md, AGENTS.md, memory)
    - [x] Your two reports from #1 (2026-10-05), built in `../MPG_dev`
          branch `g1`:
      - [x] A done puzzle couldn't be replayed (the water works stayed
            full after jumping to it again). New **F1 → Puzzles** tab: all
            16, Enter resets it, sets the story, puts you there. A Story jump
            to a way-out step or before now resets those puzzles too
            (`reset()` on the water works, windmill, maze, lookout box, lift
            bridge, ghat, watchtower); the bridge row puts the power on.
            Sheet updated (every "Getting there" is the Puzzles tab).
      - [x] Valve B never slipped: it only slipped with P2 on a pad (one
            keyboard = it held, for solo testing). Now it slips for everyone.
      - [x] Tests: `puzzle_resets` (new, in Quick and Full) + waterworks,
            dev, windmill, power, bridge, maze, relay, ghat, tower: 0
            failures (one script error fixed: a picked-up reward was already
            freed); smoke 23 scenarios, 0 failures. Merged into main, not
            pushed. Next: your play of #1 again
- **2026-10-05: Milestone F approved ("all okay", from the recorded
  walkthroughs F3-F8, every decision confirmed) and pushed** (main
  `c1235d8`). New way (you, 2026-10-05): write the test sheet, then I
  play it, record it (`tools/record_walk.sh`) and send the video; you
  verify from the video. Screenshots in the sheets dropped (the videos
  replace them). Puzzle changes: almost all need a few; discussed
  together later (`notes/POLISH.md`).
- **Hand-over to a new thread (2026-10-05)**: you start it by sending
  `notes/MASTER_PROMPT.md`. Next there: Milestone G, its open questions
  discussed with you first.
- Milestones A-E: done, each part tested and approved by you, full run
  clean, **pushed** (Milestone E finished 2026-09-29, main `8c18ef3`).
- **Milestone F, the return.** Your answers to `design/RETURN.md`
  (2026-10-01): the storm road a brutal dead end; the dishes point at nearer
  return sites; the family silent; the tracker = maze, relay, flare gun,
  fragments. F split into F1-F9 below.
- F1 the storm gym: **approved by you (2026-10-01, with its 8 decisions)
  and pushed.**
- F2 (the storm on the old road, the dead end at the bridge): **approved by
  you (2026-10-01, its 5 decisions) and pushed**, with the fix from your
  test (the rain followed P2 left at J3).
- F3 the fishing village (the decoy): pushed (2026-10-01) on your "all good",
  but **not tested by you yet** (you said so after the push).
- **Working mode for the rest of F (you, 2026-10-01):** build F4-F9 with my
  recommended answers (listed as "Decisions to confirm" in
  `notes/TEST_MILESTONE_F.md`); **your test comes once F is finished, from
  F3 onwards**. New parts stay local in main (not pushed) until that test.
- F4 the salt pans, F5 the estuary bridge: built (local, `../MPG_dev` branch `f4`).
- F6 the rail tunnel: built (local).
- F7 the radio mast: built (local).
- F8 Naresh's home and the ending: built (local).
- **F9 done:** the whole return drives end to end (7.5 min of roads); the full run's 24 failures fixed and rerun clean (2026-10-02). 
- [~] **Before your test: I walk the test sheet F3-F8 blind** (you, 2026-10-02:
  you found the binoculars missing after the F3 jump; my test had given them
  in code). Real keys and pad only, nothing set in code. Then you test.
  - [x] Fixed: F1 jumps to Bessi / return steps give the binoculars; the
        flare gun's prompt says "Fire a flare"
  - [x] First blind walk of F3 (scripted, open loop): it got to "Go and
        wait there" on the jetty end; Naresh never reached it; everything
        after failed for that reason
  - [~] **New way of testing (agreed 2026-10-02):** a live control line into
        the running game (one action at a time, result + state + screenshot
        back at once), fail-fast scripted runs that keep the game open, a
        walked part saved as its regression (`notes/ROUGH_NOTES.md`)
  - [x] F3 walked live: ~10 bugs fixed (the jetty rails caught the aim,
        Naresh's way on / off the jetty, world drop points, the light-can
        trip retried, ...); the sheet's F3 steps rewritten
  - [~] **The watched run (v4, agreed 2026-10-02, `notes/TESTING_METHOD.md`)**:
        planned steps with expected outcomes, checked in parallel in the
        game, stop on the first failure, resume from that step's save point.
        F3 as `tools/live/f3.json` (made by `tools/live/make_f3.py`)
  - [x] F3-F8 each walked as a watched run, every step passing (2026-10-03).
        Game bugs they found and fixed: Naresh couldn't plan beyond ~60 m
        (walked into walls; now in stages); he wandered off / kept acting
        with creatures near as you got in the van; the tunnel gallery's
        creature went for the van through the wall; the hill filled the
        gallery's side passages (flare gun buried); the flare case wasn't
        solid; getting into the van with the flare gun dropped it on the
        road; jumps past the tunnel gave no flare gun; the F7 sheet's "tell
        him again" didn't say how. All in `notes/ROUGH_NOTES.md`.
  - [x] Before your test (2026-10-03): every walk F3-F8 back to back
        passes (24 min); the full suite's 72 world scenarios pass (the
        frame-rate checks rerun alone: 144 fps; the decoy test after the
        creature fixes; the lightning check made robust). Merged into main
        locally, **not pushed**.
  - [x] The sheet F3-F8 rewritten in plain words (2026-10-04): per step what +
        why, optional *Exactly how*, **You should see**; fallbacks after the
        steps (screenshots per step dropped 2026-10-05: the videos replace them)
  - [x] **Your test from F3 on** (done 2026-10-05 from the recorded videos: "all okay"; pushed) (2026-10-04 or later, in a new thread: send
        `notes/MASTER_PROMPT.md`), then push as sriram403, then Milestone G
    - [~] (2026-10-04, your ask) I play F3 and record it as a video for you
          to review instead (`tools/record_walk.sh f3` ->
          `../MPG_dev/appdata/videos/f3.mp4`, Godot's Movie Maker + ffmpeg).
          First try: everything up to the pour; the can caught on the van's
          side (my walk's route), fixed; recording again
    - [ ] Your two reports from your F3 play: P1 flung across the map after
          getting out to refuel (spinning, no white flash, landed by the
          coast watchtower); after an F1 jump back to F3 the creatures were
          already after the van (the jump should reset them).
          Second one **fixed** (every jump puts each creature back at its
          post, calm; the stall's creature removed). First one not
          reproduced; knocks and takes are now logged; questions to you
          (`notes/ROUGH_NOTES.md`, "Open"). **Parked (you, 2026-10-04):**
          if it happens in your own session, you tell me after closing the
          game and I read that session's log: `appdata/FindingNaresh/logs/`
          (`godot.log` = the latest session, older ones by date), look for
          `[knock]` / `[taken]` lines. Merged into main locally so your game
          has the logging
    - [x] F3-F8 recorded, every walk passing (2026-10-05), sent to you;
          F7 needed P2 beside the choke (P1 blocked the handle). Your
          review of the videos next
- Command key (Naresh): **V** / **D-pad Up**.

## Tooling
- [x] Cloud PR integration (2026-09-24): #1 headless/CI, #4 nine review fixes,
      #5 world build speed, #6 LevelBuilder split, #2 water works valve B,
      #3 design proposals; merged and pulled in dependency order
  - [x] Last complete windowed run on the #2 preview with a controller connected:
        191 passes, 0 failures; two valve B kick-backs. The automated test cannot
        judge whether they feel fun to a human player.
  - [x] #3 adds only five Markdown pages; its merge was checked. A redundant
        windowed run was stopped after 161 passes, 0 failures.
- [x] Three test levels (agreed 2026-09-24): Quick (~4.5 min, mechanics in gyms +
      a teleport check of the real map) after every change; Road check (layout
      script, seconds); Full (~35 min, long drives) only when roads change and
      before a hand-over. First step: time every scenario to see where it goes
  - [x] Log elapsed time for each scenario; baseline windowed suite: 951 s of
        scenarios, 0 failures. `journey` 488 s; `waterworks` 91 s; `lap` 69 s.
  - [x] Mechanic checks in base gym and teleport checks in the world. Quick
        passed: 265 s of scenarios (~4.5 min), 0 failures, no script errors;
        gym segment was 77 s. The world segment includes map, story, water
        works, carrying, controller, performance and save/load.
  - [x] `full` includes the gym pass, old world suite, `journey`, and `routes`;
        2010 s of scenarios (~33.5 min), 0 failures and no script errors.
  - [x] Road check: `python tools/gen/layout_check.py` completed in 2 s with
        "no problems" (2026-09-24).
  - [x] Verify Quick and Full, update README and handoff notes. Quick and Full
        each finished with 0 failures; `routes` drove all eight legs before save.
  - [x] Moved the fading control reminder to bottom right in split views;
        on-foot gym and both van seats checked in screenshots, 0 failures
- [x] Play-test runs stay off your screen (2026-09-24)
  - [x] `tools/run_test.sh`: window opens off screen (x = 4000), 1600x900
  - [x] Muted, never takes keyboard focus, never grabs the mouse
  - [x] Tested: short run while you had YouTube in front; focus stayed on your
        window, screenshots still render, 0 failures
  - [x] `SHOW=1 tools/run_test.sh ...` to watch a run on screen with sound
- [x] Test window you can click to watch (2026-09-24)
  - [x] Window moves behind your windows (centred) and focus goes back to what you
        were using; ~3 s at start-up where it is at the screen edge
  - [x] Sound on only while you have it focused
  - [x] Tested 3 runs while you were using Opera / T3 Code: 0 failures, your window
        stayed in front

## Stage 1: look-and-feel prototype
- [x] Split-screen, per-player input, first-person movement, flashlight
- [x] Drivable camper: seats, dashboard, fuel, temperature, battery
- [x] Feel pass (input, camera, cockpit, collisions, parking, recovery, sensitivity)
- [x] Automated play-test (`scripts/dev/PlayTest.gd`)
- [x] User data kept off C:
- [x] Pushed to GitHub (`main`)
- [x] `FUTURE.md` with the post-demo open-world ideas

## Milestone A: Beats 1–3 (homestead → road trip → water facility)
### A1. Journey map
- [x] Road network: several roads with junctions (replaces the single loop)
- [x] Route choice at the first junction: long scenic valley road vs steep ridge shortcut
- [x] Lake and river, with a bridge where the road crosses
- [x] Bessi valley at the far end (existing loop + Five Roses hill)
- [x] Landmarks along the way (lookout, windmill, wrecked car, signs, info boards)
- [x] Play-test: drive the whole journey by keyboard without leaving the road
  - Also: world build 5.8 s -> 1.0 s (grid-stamped terrain, height-map collision),
    meadows + wildflowers, climbable lookout tower, signs face drivers.
### A2. Hands
- [x] Pick up, carry, drop and throw objects (weighty, not floaty)
- [x] Fuel cans: carry to the van, pour into the fuel inlet
- [x] Camper storage slots for cans and supplies
  - Also: cans at the homestead garage + Last Fuel (one empty), van starts on
    26 L so the first refuel happens at Last Fuel; cargo weight raises fuel use.
### A3. Paper map
- [x] Raise and lower the map (M / D-Down on pad) on foot or in a stopped van
- [x] Hand-drawn map of terrain, roads, water and landmarks, no position marker
- [x] Shared stamps: fuel, danger, puzzle, shortcut, unexplored
- [x] Info boards reveal map sections
  - Also: map fills in as you travel (roads chunk by chunk, landmarks from
    ~130 m); printed contours show the hills; folds away if the van moves off.
### A4. Story opening
- [x] Parents' note / phone messages at the homestead (Naresh left "with a friend")
- [x] Objective line plus hold-to-show hints
- [x] Explanation of the no-checkpoint save rule before leaving home
### A5. Water facility
- [x] Overheat that makes sense on the climb to the facility
- [x] Cooling-station co-op puzzle (valves + noisy pump + pressure gauge) → coolant + fragment
- [x] Optional Memory Fragment puzzle nearby
- [x] First clues that contradict the "friend" story
  - Also: building pads (flat yards), item safety net (nothing lost under the
    ground), handbrake on an empty van, crate staircase climbing, fragments on
    both routes (dock, lookout) so a first rose is reachable.
### A6. Saving and menus
- [x] Memory Fragments → Memory Rose (3 fragments each)
- [x] Save at the parked camper's travel journal (costs 1 rose, cost shown first)
- [x] 3 save slots and a load menu; restores players, van, cargo, puzzles, map, story
- [x] Main menu (new game / load / quit) and input-assignment screen
- [x] Warn before quitting with unsaved progress
### A7. Sound and credits
- [x] CC0 sounds (footsteps, pickup, pump, pouring, doors, UI)
- [x] `CREDITS.md` for every third-party asset
### A8. Wrap-up
- [x] Play-test scenarios for everything above, all passing
- [x] README updated
- [x] Also fixed from FUTURE.md notes: #10 map zoom + nav follows your stamp,
      #11 idling fuel/heat, #14 engine-off van stays put, #15 can tips when pouring,
      #16 coolant gauge, #25 mountains off the map + world edge
- [x] Hand over for your feel verdict (approved and pushed, 2026-09-23)

## Plan (agreed 2026-09-24; details in `DESIGN.md`)
Each mechanic is built first in its own gym (test map), then greyboxed into the world.
Every milestone ends with my play-test, then your test; push only after you approve.

## Small fixes (before milestone B)
New play-test scenario `fixes` checks all of these.
- [x] ESC closes the paper map and the message box (and the journal); pauses only
      when nothing is open. Tested.
- [x] Green backdrop blobs replaced by long, hazy wooded ridges (same haze as the
      mountains, tree tops on top); view distance 1.8 -> 2.6 km so they draw fully.
      Checked in the landmark tour screenshots.
- [~] Better engine sound
  - [x] CC0 recorded engine loop (OpenGameArt, domasx2) instead of the synth
  - [x] Virtual gearbox: revs climb and drop at each shift (tested: drops counted)
  - [x] Starter chug on ignition; louder under load; tyre roar kept
  - [ ] Your ears: I can't listen, so this needs your verdict
- [x] Partner's avatar fits inside the van: seated pose, slimmer, under the roof.
      Tested with a screenshot from the passenger seat.
- [x] Pour sounds: nothing from an empty can; new glugging loop (made here, no
      samples) plays only while liquid flows. Tested both.
- [x] Wheels stop turning when the van stands still (and when the handbrake locks them).
      Tested.
- [x] Van knocks a player flying (farther the faster), tumble + dust + thud, back up
      after 1-4 s. Tested at 36 km/h: thrown 10 m, van keeps going.
- [x] Brakes: S much stronger (60 km/h to stop in ~17 m, was ~40 m). Tested.
- [x] Real handbrake (Space / pad B, driver or passenger): P lamp on the dash, holds on
      the steepest slope, van rolls when it is off (engine on or off, driver or not),
      driving off with the engine running releases it. Tested.
- [x] Nature sounds (#21): forest bed + birdsong (CC0 recordings) under the wind,
      babbling water along the river and at Mirror Lake, all quieter inside the van.
      A `liveliness` dial is ready for the story's mood curve (birds go quiet first).
      Tested: playing, water audible at the dock. Your ears needed for the mix.
- [x] Full play-test run: 171 checks, 0 failures, 144 fps driving with both views.
      (First run found the old tests parked without the handbrake, so the van
      rolled away at the water works; tests now park properly. It also found a real
      bug: with the engine off, S did not brake a van rolling backwards. Fixed.)
- [x] Your test and approval (2026-09-24: "looks good"); pushed

## Milestone B: Foundations (dev tools + the bigger world)
- [x] Mirrors (your request, 2026-09-24): two door mirrors + a rear-view mirror
  - [x] Small cameras looking back, shown flipped on the glass; only while someone
        is in the van; take turns redrawing (each ~24 times a second)
  - [x] Cost: 144 fps -> ~130 fps with both views driving (all three every frame
        was 58 fps). A "mirror quality" option can go in the settings menu later.
  - [x] Tested: all three show a picture; screenshots from the driver's seat
- [x] Nav screen swing (your request): N / pad A from either seat swings it to the
      passenger; then the driver's view cannot show its text. Tested both views.
- [x] Gym system: `--gym=<name>` loads a flat test map with a measuring grid
  - [x] `base` gym: 10 m grid, road loop + straight, 5/10/20 % slopes, cans, jug,
        crates, a wall to hide behind (`world/GymBuilder.gd`)
  - [x] `GYM=base tools/run_test.sh` runs the gym's own play-test (`t_gym`): level
        floor, slopes measured, handbrake holds on 20 %, van laps the loop. Passes.
  - [x] Found and fixed on the way: a van dropped onto a steep slope could settle a
        few cm before locking; a parked van now stays locked once frozen.
- [x] Developer menu (F1): teleport to any named place, bring / fix the van, spawn
      cans and crates, skip an objective, switch world <-> gym. Tested (`t_dev`).
  - [ ] Weather, time of day, creatures, Naresh: added when those systems exist
  - [ ] Not auto-tested: switching world <-> gym from the menu (reloads the scene)
- [x] Terrain in chunks so a ~4 x 4 km map stays fast (144 fps budget)
  - [x] 250 m tiles, full 5 m detail near, 20 m version (with skirts) past 800 m
  - [x] World size is now a setting (`--extent=4000` for load tests)
  - [x] Tested: today's world looks the same (tour + overview shots), 144 fps;
        4 km stress test: 144 fps with both views driving, world builds in 4.8 s
  - [ ] Later: faster world build (4.8 s at 4 km), trees/props split into tiles too
        (they are one big batch each today; needed once the map is 4 km)
- [x] One-page layout plan: the three homes, the way out, Bessi beach on the coast,
      the return road, the storm road, landmarks visible from afar
  - [x] Draft v1 drawn: `design/map_plan_v1.png` (made by `tools/gen/map_plan.py`)
  - [x] Approved by you ("looks good for now", 2026-09-24)
- [x] Beat chart for each route (something interesting every 2-3 min)
  - [x] Draft v1: `design/BEAT_CHART.md` (~60 min first play)
  - [x] Approved by you ("happy", 2026-09-24)
- [x] Greybox the new map (roads with real-road splits and long loops, the existing
      Milestone A landmarks moved into it)
  - [x] Layout as data: roads, hills, lakes, river, coast (checked by
        `tools/gen/layout_check.py`: grades <= 10 % (gravel 15 %), cuts and fills
        <= 9 m, gaps between roads; draws `design/greybox_layout.png`)
  - [x] Roads engineered like real ones: smoothed over 150 m and held to a grade
        limit (cut and fill), junctions at the average ground level
  - [x] World size 4 km; sea, beach and coastline (knee-deep, then a wall)
  - [x] Trees and props split into 500 m tiles, faded out by distance
  - [x] World builds in ~7 s (first try took 103 s: tree colliders fixed,
        terrain solve 8 s -> 3 s)
  - [x] Milestone A landmarks moved (homestead, windmill, lake, barn, lookout,
        wreck, Last Fuel, water works, bridge)
  - [x] New places as blocks: P2's home, town + town fuel, ghat hairpins, coast
        watchtower, Bessi beach + Five Roses, fishing village, salt pans,
        estuary bridge, rail tunnel (road runs under Tunnel Hill), radio mast,
        Naresh's home, ending watchtower
  - [x] Paper map covers 4 km (sea printed blue, 500 m scale bar, zoom to 6x);
        signs and info boards
  - [x] Found and fixed: the ground was lit as if the sun were below it (its
        triangles faced down); hills now shade properly, colours kept close
  - [x] All play-test scenarios pass on the new map (180 checks, 0 failures,
        144 fps driving with both views); overview + tour shots of every place
  - [x] Found and fixed on the way: a player could spawn inside a tree at the
        homestead; the lake sound was out of earshot of the bigger lake; fuel
        use halved to suit the bigger map (~17 km on a tank)
- [x] Play-test: drive every route, time it against the beat chart
      (`tools/run_test.sh routes`: all 8 legs driven, 16 min of pure driving at
      ~60 km/h; opening 1.8, valley 1.8, ridge 0.9, pump road 0.8, ghat + beach
      2.1, coast road 5.1, west road 2.2, tower road 1.3 min. At players' ~45
      km/h this is close to the beat chart's driving times)
- [x] Your test and approval ("tested all good", 2026-09-24); pushed

Cloud follow-ups after Milestone B: world build improved from about 7.0 s to
4.7 s headless with identical generated world data; LevelBuilder was split into
five scripts without intended gameplay changes. The controller-aware layout
test was fixed and now restores its starting layout before the pad test.

## Milestone C: The opening (split tutorial, 5-10 min)
- [x] Decisions agreed (2026-09-24, `DESIGN.md` section 8): read-only phone;
      puncture at a fixed spot (own gym); a few simple cars in town; enterable P2
      house (two rooms + shed); mother's message starts it, the letter stays as
      an extra; torch batteries from the opening
- [x] One-page design `design/OPENING.md` v1, approved (2026-09-24): phone on P /
      D-pad right, split screen as now, town cars just bump
- [~] Tyre gym: fixed puncture, pull and speed loss, spare-wheel swap, handbrake
      on a 20% drive; automated input test and tuning
  - [x] Inspect the current tyre/van and gym hooks, then write the measured
        wheel-swap sequence in the gym
  - [x] Test puncture handling and wheel swap through real input: 17 checks,
        0 failures, 33.5 s. A null-held script error found during the run was
        fixed; the clean repeat reported no script errors.
  - [x] Repaired van holds on the gym's 20% slope with the handbrake, rolls
        without it; both checks pass
  - [x] Place the fixed puncture on the opening lane after Town Fuel: a warning
        sign and nails; three-check story-gated world test passed, 0 failures
- [x] House gym: downstairs kitchen, upstairs room/window, walkable stairs,
      drawer, enclosed shed, operable doors, dead torch and carryable cells,
      half coolant jug, drum filling an empty can. Fifteen checks pass with
      real input; the upstairs window was checked by ray and screenshot.
- [x] Traffic gym: a car loops, keeps left, stops behind a parked van and
      continues after it clears; three checks pass. Four town cars are placed
      and six world checks pass. Bumps have no damage system yet.
- [x] Phone and objectives: read-only texts (P / D-pad right), mother's message
      starts the story, per-player opening objectives (P1 8 steps, P2 7), one
      shared line again after the pick-up (resumes at "drive to the windmill")
  - [x] Review pass (2026-09-25, Claude): phone redrawn as a handset with
        bubbles, sized to each view; badge moved off the rear-view mirror;
        texts arriving while it is open count as read
- [x] Split start: P1 at the homestead with 6 L, P2 in the kitchen with a dead
      torch; the opening (steps, texts, house, pump) survives save/load
- [x] Torch batteries: drawer, 10-minute drain, flicker, fit with F, saved
- [x] Fuel drum and Town Fuel pump fill cans by holding E; saved with the game
- [x] Review fixes (2026-09-25) to the earlier Milestone C work
  - [x] Controller journal: D-pad right became the phone and left pads with no
        way to open the journal (no saving). Now RB in the parked van.
  - [x] Opening started in gyms reached from the dev menu (crash on the
        missing windmill); Story now follows Boot's opening flag
  - [x] P2 no longer has to go upstairs if already out at the drive; the jug
        only fits the rack's right-hand slot, and the hints say so
  - [x] Tyre: the fitted spare looked flat until the jack came down; the flat
        wheel now drops as a real object instead of vanishing
  - [x] Nail trap redrawn: broken nail boards, small loose nails, split box,
        cones on the left verge (was 24 cm white sticks); gym uses the same
  - [x] House doors say Close when open
  - [x] Town Fuel moved from 40 m off the lane to the roadside (13 m): you
        could not reach the pump without driving across the grass
  - [x] Town cars: stop for people on foot, look ahead with a car-wide box,
        U-turn smoothly at the patrol ends (they snapped 180 degrees), and
        keep 2.4 m from the centre so a van driven down the middle can pass
        (one stopped nose to nose with it and jammed the road)
  - [x] Test helper `hold_physics` sent a fresh key press every tick (read as
        60 taps a second); it now only re-sends a dropped press
- [x] P2's side fixed after your first test (2026-09-25): a new `opening_p2`
      walks P2's whole part with real movement (no teleports), in Quick
  - [x] Stairs rebuilt: their foot was 0.25 m from the front wall, so you
        could only scramble up the side. Now along the right wall with 1.6 m
        clear at the foot, a 1.2 m landing at the top, railings round the
        stairwell and the space under the stairs closed in
  - [x] Front and shed doors open from inside (their use zone was only on
        the outside face)
  - [x] A 0.2 m lip at the top of the drive stopped you walking out of the
        front door; the slab is flush now, and the drive's cutting is wide
        enough that the grass no longer humps through the concrete
  - [x] Nails puncture the van any time during the opening; they used to
        work only after the Town Fuel refuel, so driving straight there
        missed the puncture
  - [x] Batteries sit in the pulled-out drawer (they fell at your feet) and
        holding them says "[F] Fit the batteries in your torch"; the drawer's
        spent "Drawer is open" zone no longer covers them
- [x] Opening play-test (`opening_full`, in `full`): the whole opening with the
      real controls, P2's house jobs, the drive to Town Fuel, filling and
      pouring, the roadworks puncture and full wheel swap, the turn up P2's
      drive (van checked on the slab), loading, both aboard. 27 checks, 0
      failures. Scripted with no hesitation it takes about 3.3 min (P1 184 s
      to arrive, of which 124 s driving and 16 s on the wheel; P2's house
      jobs 52 s); people reading, looking and fumbling should land it in the
      5-10 minute target. Walks between jobs are teleports counted at walking
      pace.
  - [x] Quick after all fixes: 7 segments, 238 checks, 0 failures, no script
        errors, 388 s of scenarios
- [x] Milestone C hand-over after my play-test; push only after your approval
  - [x] My play-test (above)
  - [x] Your test; fixes above; approved and pushed (2026-09-25)
- [x] Phone: texts between players, the message from Naresh's mother
- [x] P1's home (the current homestead); P2's home
- [~] P1 drives alone to P2's home and learns the van: driving, fuel, tyre
      puncture, handbrake, parking are taught. Heat, coolant and battery are
      not part of the opening yet (heat and coolant come at the water works).
- [~] P2 prepares at home: fuel can and half coolant can, torch batteries,
      journal note, paper map and a stamp. Navigating and guiding P1 over the
      phone is not built (the phone is read-only, as agreed).
- [x] Pick-up: loading P2's cans into the van

## Milestone D: The way out
- [x] Discussed the proposals with you (2026-09-25): plan as proposed; binoculars
      at the ridge lookout and Last Fuel; one brief lorry; first ghat attack always,
      once; white smoke when taken; a faint trail for the partner; the box is in;
      controls tag T / MMB / pad RT, zoom and peek RMB / pad LT
- [x] D1. Tagging gym (`--gym=tagging`, `GYM=tagging tools/run_test.sh tagging`)
  - [x] `tag` action: T, middle mouse, pad RT (triggers read as buttons past
        halfway, `InputDevice.TRIGGERS`); on foot and from the passenger seat,
        never the driver (the pad's RT is the throttle)
  - [x] Tag marker (`player/TagMarker.gd`): a pin in the tagger's colour, seen
        through walls on both screens, "P1: board 25 m  24 m" with each
        viewer's own distance (one label per viewer on the private layers);
        fades after 20 s; one per player; follows moving things
  - [x] Names: a `tag_name` meta wins, items name themselves, "the van",
        "P2", "that" (a handle), "there" (ground); from a seat the van itself
        and its handles are skipped
  - [x] Edge arrow in the view when a tag is off screen or behind you
  - [x] Gym: boards fanned out at 10, 25, 50, 100, 150 m and one at 220 m;
        reach fixed at 200 m. First screenshots: marker and text far too small
        (text unreadable) and the diamond hid a 150 m board; now a pin above
        the spot with ~17 px text, checked at 10, 25 and 150 m in split view
  - [x] `t_tagging`: 21 checks pass (key, mouse, pad, reach, one per player,
        both views, follow, arrows, driver/passenger, fade), 8.6 s
  - [x] Quick suite with the tagging gym added: 9 segments, 0 failures, no
        script errors
- [x] D2. Binoculars gym (`--gym=binoculars`)
  - [x] `items/BinocularPickup.gd`: take them (E) and keep them; saved per player
  - [x] Hold RMB / pad LT: eases to 4x in ~0.25 s, look speed / 4, a round
        two-eyepiece view (`ui/BinocularView.gd`); hands free, not the driver
  - [x] Tag reach 400 m while zoomed (200 m by eye)
  - [x] Gym: signs at 50-400 m, each with 0.6 / 0.3 / 0.15 m codes. From the
        shots: zoomed, letters of distance / 650 read; by eye distance / 170;
        split screen needs ~1.35x. Written into DESIGN.md 6.1
  - [x] `t_binoculars`: 18 checks pass first time, 14.3 s
  - [x] Split view clipped the eyepieces at the sides; they now fit
  - [x] Quick suite with the binocular gym added: 10 segments, 0 failures
- [x] D3/D4. Stealth and creature gyms (`--gym=stealth`, `--gym=creature`), in four steps
  - [x] (a) Senses and the chase. `creatures/Hearing.gd`: every sound
        (footsteps by speed, landings, thrown items) reaches creatures within
        its radius, walls or not. `creatures/Creature.gd`: sight (110 deg, rays
        to head and chest past walls, rocks, crates, the van), suspicion 0-1
        (wander / curious / search / take), turns to stare at a sound, chases at
        7 m/s only towards where it last saw you, gives up 10 s after losing
        you. `PlayerRig.sight_range()` by stance and light. Eyes and a hum
        rise with suspicion (glow halo added: at 40 m in full sun the eyes were
        invisible; still faint in daylight, re-check at dusk)
  - [x] Stealth gym: a creature on a patrol, a wall, rock, crate stack and a
        tree trunk, stakes every 5 m. `t_stealth`: 17 checks pass (30 m seen,
        40 m not; crouched 25 m not, 14 m seen; behind wall / rock hidden,
        standing up behind the rock seen; out of its view; sprint 14 m heard,
        walk 12 m not, walk 6 m heard, crouch-walk 4 m not; turns to a sound;
        taken 2.3 s after standing in view at 9 m; gives up after 10.1 s)
  - [x] Bugs found on the way: class name `Noise` clashes with Godot's own
        (renamed `Hearing`); the chase homed in on your live position unseen;
        heard sounds didn't turn its head
  - [x] (b) Taken (`creatures/Taken.gd`): white smoke, the view goes white
        and you can't move, you wake at the nearest drop point 150-400 m away
        facing back the way you came, the partner sees a faint smoke trail for
        a few seconds, both get a text naming the landmark, 2 min grace. Both
        taken (partner already out there alone) = both wake at the van, which
        now leaks 1 L/min (`Camper.fuel_leak`). Stealth gym has three drop
        posts. `t_taken`: 10 checks pass (woke 207 m away by the south post;
        both taken: both 2.8 m from the van, leak 1.0 L/min, tank draining)
  - [x] Bugs found on the way: a running take teleported P1 in the middle of
        later checks (takes can now be cancelled; tests cancel them); the
        trail's stop timer outlived a cancelled take (now a tween on the trail)
  - [x] (c) Hiding. `items/CardboardBox.gd`: E while holding it puts it over
        you (crouched, no jumping, a slit view `ui/BoxView.gd`; your partner
        sees a box); E lifts it off again. Still in it you are seen only
        within 3 m, moving 6 m; a box that moves in its view within 35 m makes
        it curious: it walks up to 4.5 m, stares, and loses interest if you
        keep still. Peeking: crouched with cover within 1.3 m in front, hold
        RMB / LT and your head rises over it (low cover) or leans 0.6 m past
        its end (tall cover); a creature then sees you as if standing; no
        binoculars while peeking. Lures: a thrown thing landing within 15 m
        makes it curious and it walks to the spot (a bouncing crate counts
        once). Crouch and peek added to the on-foot hints. Stealth gym: a box
        and two crates by the start. `t_hiding`: 22 checks pass (box at 10 m
        not noticed; that box moved: stared from 4.4 m, then gave up; moving
        in the box right in front of it: seen; peek over the rock and past
        the wall's end both seen; lure landed 6.4 m away, it walked there)
  - [x] Bugs found on the way: a crate's bounces counted as three sounds and
        sent it searching (one throw = one sound now)
  - [x] (d) The van (`vehicle/VanAttack.gd`, a child of the Camper). Noises
        they hear: engine idle 40 m / driving 60 m / revving 90 m (every
        0.5 s), doors 20 m, the tarp being pulled 20 m, and a new **horn**
        (Q / L3, driver only, 150 m, a two-note synth `NoiseLoop.Kind.HORN`).
        A creature that notices the van (its engine, headlights 40 m by day /
        80 m at dusk, driving past within 45 m, or just being within 15 m)
        circles it at 7 m for 20-40 s after it last noticed it. While one is
        within 15 m: a fuel leak (1 L/min, dripping ticks on its side) after
        2 s, the engine failing after 30 s (60% power, coughs), a puncture
        after 60 s; 5 s with nothing near and it all stops (the flat stays).
        The tarp: hold E at the roll above the spare wheel, 4 s on / 2 s off,
        only with everyone out and the engine and lights off; under it the van
        is not noticed and nobody can get in. The leak left when both players
        are taken now lasts 90 s. Creature gym: the van, a creature on a
        patrol 45 m away, two drop posts. `t_van`: 15 checks pass (idle not
        heard at 45 m, heard at 35 m; reached the van in 11.5 s; leak; engine
        failing; puncture; drove 26 m off and it all stopped; tarp refused
        with the engine on, then on, blocks the seats, no harm under it,
        interest runs out; tarp off; horn heard at 120 m)
  - [x] Bugs found on the way: the van settling on its springs at the start
        counted as "moving" and drew the creature from 45 m (now only
        horizontal speed over 1.5 m/s); horn and door sounds would have sent
        it pushing into the van's middle (it goes to the van's side now)
- [x] D5. Traffic system. `LevelLayout.TRAFFIC` is the table (road, stretch,
      cars): town 4, P2's home to J1 2, valley 2, ridge 1, none after J2;
      `world/Traffic.gd` places them and has a `density` dial (mood).
      `TrafficCar`: half speed with something 32 m ahead in its lane, stops
      at 13 m, sleeps beyond 600 m from everyone. `world/Lorry.gd`, the one
      lorry: waits in a lay-by on the lane north of P2's home, pulls out when
      the van is 25-60 m behind, crawls 70 m at 22 km/h, pulls in to the verge
      and stays. Traffic gym: a second straight for it. `t_lorry`: 5 checks
      (pulled out 60 m ahead, held the van up 12.4 s, closest 11.4 m, pulled
      in, van passed after 32 s); `t_traffic_world` checks the table
      ([6, 2, 1, 0, 0] cars on lane / valley / ridge / pump house / ghat) and
      the density dial
  - [x] Bugs found on the way: the lorry held you up 24 s and pulled out
        100 m ahead (now ~12 s, 25-60 m); the test's driver braked too late
        and touched it (now brakes by speed, like a person)
- [x] D6. Mood curve. `world/Mood.gd`: one value 1 (bright) to 0 (dark),
      eased slowly (0.012 a second) towards a target that falls as the
      players reach each place on the way out (P2's home 1.0, J1 0.95, J2
      0.85, bridge 0.78, ghat pass 0.7, coast tower 0.62, the roses 0.6) and
      never rises on the way out. Drives sky and horizon colours, fog colour
      and distance, sun energy and colour, ambient light, colour saturation,
      `Ambience.liveliness` (birds first), `Traffic.density` (all gone by 0.6)
      and the creatures' light (dusk below 0.45, night below 0.2). Saved with
      the game (and the tarp). Developer menu: mood left/right, spawn a
      creature, spawn a box, give binoculars. `t_mood`: 6 checks (1.0 -> 0.6:
      sun 1.6 -> 1.12, saturation 1.22 -> 1.03, birds 1.0 -> 0.6, lane cars
      6 -> 0; at J2 the target is 0.85 and it eases; J1 again doesn't brighten)
  - [x] Found on the way: a thrown crate was sometimes heard as a 10 m drop,
        because the contact reports the speed after the bounce; a throw's
        first landing now always counts as a throw (15 m). A tossed box
        could land between the rock and the creature and block the peek
        check (the test puts it back)
- [x] D7. Windmill brake puzzle (J1) and the valley map section reward
  - [x] `world/Ladder.gd` (E on, W/S climb, off at the top or bottom, E/jump
        lets go; hands must be empty) and `PlayerRig` climbing
  - [x] Tower: solid legs instead of a solid core, a platform under the hub
        (11.3 m) with rails, a ladder up the back
  - [x] `puzzles/WindmillBrake.gd`: snagged blade (tag follows the blade),
        brake lever, rope cut (hold E, only with the blade at the bottom and
        stopped), miller's box opens after 3 s of free spin, map of the valley
        (`MapState.reveal_valley`), story objective `windmill`
  - [x] `t_windmill` (real controls, P2 on a pad): 11 checks pass, 27 s.
        P1 climbs in 5.2 s, tags the blade from the platform; "out of reach"
        until it comes down; P2 brakes it 2 deg from the bottom; cut, spin,
        box opens, map taken, climb back down. In Quick and Full
  - [x] Bugs found on the way: the ladder had no `prompt` meta, so nobody
        could use it; the box lid swung down into the chest and eased in so
        slowly it looked shut; the map lay inside the solid chest; the
        water-works hose trigger used a fixed story index (5) that the new
        objective shifted (now by id: `Story.index_of`)
  - [x] Saved: the windmill (rope, brake, blade angle, box, map) and the
        objective by its id, so objectives added later don't shift old saves.
        `save` checks both; story/windmill/waterworks/save: 0 failures
  - [x] Quick suite: 12 segments, 382 checks, 0 failures, no script errors
- [x] D8. Water works turbine lights the power line to the bridge hut
  - [x] `puzzles/PowerLine.gd`: a turbine house where the intake pipes meet
        the river (a flywheel on the yard side, so you see it turn), poles
        in the yard and every 30 m along Pump House Road (6 lamps), wires
        with a sag. When the blue tank fills the turbine spins up and the
        lamps light one by one, 0.6 s apart (a glow halo so it reads by day);
        then the control hut's lamp, light and hum come on (`hut_powered`)
  - [x] The bridge control hut on the near bank (`_bridge_hut_and_power`):
        on stilts with a ramp to the door (the terrain can't be padded after
        it is built), an open window onto the bridge, "BRIDGE CONTROL"
  - [x] Last Fuel kiosk note: power off since the turbine stopped; the lift
        bridge runs off the same line
  - [x] Saved via the water works (`PowerLine.sync()` after a load)
  - [x] `t_power`: 7 checks (dark before; 2 of 6 lit after 1.2 s; hut
        powered 4.9 s after; turbine turning; P1 walks the ramp into the hut)
  - [x] Found on the way: the window was an opaque panel (now open), 5 lamps
        lit in 1.1 s so the wave didn't read, the first wheel faced the river
  - [x] Quick suite: 12 segments, 389 checks, 0 failures
- [x] D9. Lift bridge puzzle (levers, convex safety mirror, gear, counterweight)
  - [x] Plan: a bascule leaf stuck up at 70 deg fills the gap. Hut: RAISE /
        LOWER levers (hold E) and a safety mirror outside the window showing
        the machinery house across the road (gear, wedge, counterweight pit),
        which the hut can't see into. (1) A wedge in the gear comes out only
        while RAISE is held and the deck player holds E. (2) The counterweight
        is short a block: below 30 deg with nobody on it the leaf runs away and
        the cut-out hauls it back to 45. The counterweight rises out of its
        pit as the leaf lowers; the operator stops it level with the floor,
        the partner steps on, and it comes down and locks; barriers go
  - [x] `puzzles/LiftBridge.gd`: leaf (AnimatableBody3D, the van drives
        over it), machinery house across the road with a door from the deck,
        the gear, pinion and wedge, the counterweight in its pit (rises from
        -2.3 to +1.6 m as the leaf lowers; steppable when its top is within
        0.3 m of the floor, ~32-43 deg), the fallen block down in the pit. Hut:
        RAISE / LOWER levers, a panel readout (LEAF 42 deg / JAMMED / CUT-OUT /
        NO POWER / LOCKED), the safety mirror outside the window (a camera in
        the machinery house, drawn only with someone within 12 m of the hut,
        every other frame). Barriers and signs are their own node, taken away
        when it locks. Saved (angle, wedge, locked)
  - [x] Story: `to_bridge` -> `bridge` (lower it) -> `cross` (to J3) -> `end_d`
  - [x] `t_bridge` (P1 keyboard at the levers, P2 pad in the machinery house):
        14 checks pass, 45 s. LOWER strains while jammed; wedge refuses alone
        ("back it off"); RAISE + pull frees it; lowering alone cuts out and
        returns to 45; stopped at 41.7 deg (top -0.22 m); P2 steps on and rides
        up 2.2 m; locked, barriers gone; the van crosses in 12.6 s
  - [x] From the shots: the first mirror camera looked straight down (the gear
        was unreadable), lowered to eye height in the back corner
  - [x] Save/load: the lowered bridge comes back down with its barriers gone
        (in `save`)
- [x] D10. Ghat fog and pace notes on the swung nav; the first creature attack
  - [x] `world/Ghat.gd`: finds the hairpins from the road's own bends (2);
        fog from 150 m before the first hairpin to the pass (`Mood.fog_boost`,
        eased in: visible to ~45 m, grey)
  - [x] Pace notes on the swung nav, worked out from the bends ahead (260 m):
        "70 LEFT HAIRPIN / DON'T CUT / 170 LEFT 3", grades 1-6 by radius,
        TIGHTENS, NOW when you're in it; the driver can't see them (the
        existing private layer). The nav text now shrinks to fit the glass
  - [x] The glimpse: a passive creature 15 m out on the second hairpin, seen
        from 40 m, walks off uphill, gone after 12 s
  - [x] The first attack, always, once: with both in the van, 45 m from the
        pass, one steps out 22 m ahead and comes for the van (leak after 2 s).
        Over when it has lost interest and walked off (or the van is 90 m
        away); a text says what they do. Story: `ghat` -> `hide_van` -> `end_d`
  - [x] `t_ghat`: 15 checks (notes, driver can't see them, fog 45 m, drove
        the hairpins in 49 s with the auto-driver, glimpse, attack, leak
        1 L/min, tarp, it gave up in 25 s, leak stopped, objective moves on).
        The creature's 20-40 s of patience is shortened to 3 s in the test
  - [x] Found on the way: the glimpse fired 91 m away, invisible in the fog
        (now 40 m); the notes overflowed the nav glass (header dropped, text
        fits); a parse error in the save test hid behind a discarded run
  - [x] Quick suite: 12 segments, 414 checks, 0 failures
- [x] D11. Coast watchtower: hide on foot, stamp the beach
  - [x] `world/CoastWatch.gd`: a creature paces an oval round the tower's
        legs and the ramp's foot; it only comes out once someone is on foot
        within 130 m or the van is parked there with the engine off (the
        lesson is hiding on foot); a text says what to do. Cover between the
        road and the ramp: two rocks (gym size: top 1.2 m, you can peek over),
        a tall broken wall (lean past its end), crates; three cardboard boxes
        by the road with a "FREE BOXES" card
  - [x] Story: `to_tower` -> `tower` (up it unseen; done on the deck) ->
        `stamp_beach` (a stamp within 300 m of the beach) -> `end_d`
  - [x] `t_tower`: 12 checks (it wakes when you get out, paces 3.9 m in 3 s,
        sees you standing at 16 m, not crouched behind the rock at 13 m, sees
        you peeking over it; walked the ramp to the deck; a stamp elsewhere
        doesn't count; the beach stamp does)
  - [x] Bugs found on the way: **every lookout ramp stopped 0.14 m below the
        deck and stuck out past its edge** (you couldn't walk onto the deck;
        `climb` only checked "within 0.6 m" so it passed). Now the ramp meets
        the deck exactly; `climb` checks you stand on it. The first rocks were
        too tall to peek over (1.8 m); the road lookup for the tower picked a
        point 338 m away (`Route.nearest` only searches nearby cells)
  - [x] Quick: 423 checks, 1 failure (the ghat test expected the old last
        objective; fixed, ghat + tower rerun 0 failures). Two flaky old checks
        made tight: the lure (measured to the crate, which rolls; now to the
        spot it heard) and the binocular pickup (read the prompt before the
        gym had settled; now waits for it)
- [x] D12. Optional puzzles: barn maze (W2), lookout binocular relay (W4)
  - [x] W2 `puzzles/BarnMaze.gd`: a 6 x 6 hedge maze (3 m cells, 2.6 m
        walls, the same maze every time, 33 cells from the way in to the
        chest) on the barn's west side; one flat pad now covers barn and maze.
        A ladder up the gable to a loft balcony (5 m) overlooking it. Things
        to describe inside (a red gate, a scarecrow, a blue drum, a cart).
        Hay dust blows over the middle cells the first time someone walks in
        there (25 s). The feed chest at the far end: coolant jug and a crate
  - [x] W4 `puzzles/LookoutRelay.gd`: a supply box at the foot of the Pine
        Ridge lookout with four picture dials (E / pad X turns one); two
        boards, 1 and 2, 150 and 140 m out across the valley, each with two
        white pictures on black (circle, square, triangle, cross, ring,
        diamond). By eye they're pale dots; through the binoculars you can
        read them. Tree-free sightlines to both boards
        (`LevelLayout.relay_boards`). Inside: a full can of fuel
  - [x] Both saved (`save` checks them)
  - [x] `t_maze` (8 checks: up the loft ladder, the hedges stop you walking
        straight through, walked 33 cells, the dust, the chest) and `t_relay`
        (6 checks: both boards in sight, P2 turns the dials with pad X, it
        opens)
  - [x] Found on the way, from the shots: trees hid the first boards from
        the deck (the check's ray passed between trunks: canopies have no
        collision); at 280 m the pictures were a few pixels even zoomed
        (now 150 m, 1.6 m pictures, all one colour so only the shape tells);
        the dials read right to left from the front (now 1-4, left to right)
  - [x] Quick: 12 segments, 436 checks, 0 failures
- [x] D13. Full run J1 -> Bessi on both routes; hand-over
  - [x] Last Full (after your test's fixes): 5 failures, all from the full
        order (the menu's van 20 m away, the day already dusky for
        traffic_world / lorry / mood). Tests now set their own time of day;
        the 10 scenarios rerun in the full order: 0 failures
  - [x] `tools/run_test.sh resume` (your idea): a run that broke off carries
        on from the scenario it was in; one summary at the end
  - [x] `t_way_out` (Full only): J1 -> the coast watchtower in one drive,
        story running, both routes. Puzzles by script where the van gets to
        them (refuel at Last Fuel, the water works fix and turbine, the
        bridge); the fog, the glimpse and the first attack for real (the van
        drives on). 8 checks pass. Driving time: valley 4.3 min (J2 at 1.8,
        water works 2.5, bridge 2.7, J3 2.8, pass 3.9, tower 4.3); ridge 3.2
        min (J2 at 0.8). With the stops (windmill ~2 min, water works ~3,
        bridge ~2-3, the attack ~1, the tower ~2) about 14-15 min from J1 to
        the tower, near the beat chart's 13.5 (7:30 -> 21:00). The roads
        themselves are shorter than the chart's guesses (valley 1.8 not ~3,
        ridge 0.8 not ~1.5)
  - [x] Found: the drive stopped the story at "refuel" (the van reached Last
        Fuel without a full tank); the script now refuels there like players
  - [x] Full suite: 13 segments, 525 checks, 1 failure: the new tests left a
        pretend P2 pad plugged in, so the old `layout` check later in the
        same session saw a controller. The run loop now unplugs a test pad
        after each scenario; that order rerun and a last Quick (436 checks,
        144 fps driving) both 0 failures. All eight roads 16.0 min; the way out
        valley 4.3 / ridge 3.2 min
  - [x] Your report: F1 "skip" did nothing in the opening (it moved the
        chain underneath; the opening's own steps never changed). Now it skips
        the whole opening to "drive to the windmill" (`Story.skip()`); `dev`
        checks it; dev/map/story/windmill rerun 0 failures
  - [x] Your report: teleporting to the barn dropped you under the map (the
        teleport landed you inside the barn's walls: it used the place's
        centre). The F1 menu is rebuilt: a centred window on its own layer,
        tabs (Travel / Story / Van / Spawn / World / Gyms), mouse and keys,
        a details panel, the places named and in journey order, jump to any
        objective, the game paused while it's open. Teleports look outwards
        for somewhere to stand (floor, deck or ground with room above; not
        the sea) and face you to the place. New `teleports` test: all 42
        places put both players on their feet. (First try found the barn,
        the homestead and the far bank: inland ground is below sea level
        there and the sea check threw every spot out; now it's the sea side
        of the coast only)
  - [x] Quick: 443 checks, 0 failures
  - [x] Your test and approval (2026-09-26: windmill, maze, lookout, water
        works, bridge, ghat, watchtower; fixes above)
  - [~] Full suite, then push

## Milestone E: Bessi beach and Naresh
Design: `design/BESSI.md`, `design/NARESH.md` (proposals; their open questions
get the provisional answers in MASTER_PROMPT section 6, listed for your review
in `notes/TEST_MILESTONE_E.md`).
- [x] E1. Naresh gym (`--gym=naresh`) (approved by you, 2026-09-27): Naresh as a character (follows,
      walks, climbs into the van's back seat), the command wheel (NOT Q:
      Q / L3 is the horn since D4; pick a free key and pad button), commands
      carry / store / refuel / hold / wait / follow / work it, the state
      machine, random acts (every 3-6 min), taken when alone (creatures
      follow him); `t_naresh`
  - [x] Key agreed with you: V / D-pad Up (D-Up is the ignition only for
        the driver, who can't give jobs)
  - [x] `naresh/Naresh.gd`: walking (gravity, a 1 m A* grid round things,
        jump then give up when stuck), follow / wait / go, jobs carry, store,
        refuel (from the rack, told at the filler or on a can), hold, work,
        get in / out (the van's bench, `Camper.bench`), the refuel mistake,
        random acts (9, announced 3 s before, never in a `naresh_calm` zone),
        taken when alone (`Creature` drifts to him), shouting until fetched,
        knocked by the van, save / load (`SaveGame`)
  - [x] `world/Workable.gd` (hold / work things: shutter, lever, crank)
  - [x] Command wheel: `PlayerRig` (hold V, point, let go; tap = first job),
        `ui/CommandWheel.gd`; his lines as subtitles (`PlayerHUD`)
  - [x] The gym (`GymBuilder._naresh_gym`), F1 rows (spawn, act now, arm the
        mistake), `t_naresh` written
  - [x] `t_naresh` (about 5 min): 0 failures after fixing: stowing on the
        rack never let go (he stayed "holding" it: nobody could pick it up;
        the scripted mistake hung), a deleted target read as null (no "It's
        gone"), an announced act could stall, test slips (P1 grabbing from
        7 m, checking a line the same step). Every job by the real V key and
        mouse, D-Up on a pad, all nine random acts, the timed zone, taken
        and fetched, never taken with a player beside him, knocked by the
        van, save / load, 144 fps
  - [x] Screenshots: the speech bubble was far too big from a distance:
        now ~17 px, wrapped, above his head, hidden within 7 m (the
        subtitle says it there)
  - [x] set:gyms 21 scenarios, smoke 22, set:creatures 7: all 0 failures
  - [x] Your test sheet: `notes/TEST_MILESTONE_E.md` section E1, with 8
        "Decisions to confirm"
  - [x] Your test and approval (the 8 decisions confirmed for now)
  - [x] Full run, then push: openings and every gym 0 failures (the honk
        check once caught the van a step early: fixed); the world part
        crashed once in the graphics driver (resumed as `set:world_full`),
        then 48 scenarios with 2 test-order failures (the lorry already set
        off, a can left on the rack after the long drives): `Lorry.reset()`,
        `reset_can`; the road drive run first then met the town cars (it now
        clears the traffic itself). Rechecked: routes + both, 0 failures.
        Pushed (2026-09-27)
- [x] E2. Bessi beach greybox (the existing `_beach` / roses plaza): sand,
      sea, promenade, empty lit stalls with a radio, boats, casuarinas, the
      memorial, the lighthouse; the nav loses signal; mood to dusk
  - [x] `world/Bessi.gd`: the promenade (slabs laid on the sand), 29 warm
        lights (stalls and lamps, fading with distance), the radio stall
        (`tools/gen/radio.py` makes `audio/radio_tune.wav`, my own tune), the
        memorial moved onto the photo line with a spire, the lighthouse on
        the rocks off the north end (its height worked out so its lamp shows
        just over the spire from the photo spot), the beam turning; the
        nav's "NO SIGNAL" within 420 m of the roses (`Camper.nav_signal_lost`);
        dusk at the beach (`Mood.WAY_OUT` "beach" 0.4); F1 places
  - [x] `t_beach` (in smoke and full, `set:bessi`): 0 failures; 144 fps on
        the lit promenade at dusk, both views; screenshots looked at (the
        beam was a solid grey cone: fainter, no fog)
  - [x] smoke (23, now with the beach) + tower after the memorial move: 0
        failures; your test sheet (E2 in `notes/TEST_MILESTONE_E.md`)
  - [x] Your test and approval (2026-09-27)
  - [x] Full world run, then push (2026-09-27)
- [x] E3. The photo (W8): the phone photo held by one player (P2), the
      alignment spot (lighthouse behind the memorial spire, a mast on a
      stall roof), binoculars + tags; `t_photo`
  - [x] Built in the second copy (`../MPG_dev`, branch `e3`) while the E2
        full run went on here
  - [x] `world/Alignment.gd` (pairs that line up, 2 m), the photo gym
        (`--gym=photo`, `t_photo_gym`: 0 failures)
  - [x] The kiosk and the boat with its mast on the sand NE of the spot;
        tag names; `core/PhotoCamera.gd` takes a real snapshot with Naresh
        at the edge; it goes to P2's phone only; story steps to_beach /
        photo / end_e3; found on the spot looking along it; a load retakes
        it without resending the texts. `t_photo`: 0 failures, the photo
        looked at (Naresh first hid the kiosk: moved to the edge)
  - [x] `run_test.sh` compiles first, stops in 5 s on a script error
  - [x] Merged into main after E2's push (not pushed); smoke 23, set:bessi,
        tower: 0 failures
  - [x] Your test: approved with its 4 decisions (2026-09-27); Naresh gym
        rechecked (0 failures); pushed
- [x] E4. The smoke and the Five Roses rising; the roses open in travel order
      (windmill, water drop, bridge, wave, star); wrong order resets;
      Naresh in the fifth; `t_roses`
  - [x] Built ahead in `../MPG_dev` (branch `e4`, on top of `e3`):
        `world/Roses.gd` (sunk until the photo spot, the smoke bank off the
        sea, the rise with a rumble `tools/gen/rumble.py`, carvings built
        from exact shapes, the order puzzle, the fifth bloom down to the
        plaza), each rose its own collider, `Naresh.sit_at` /
        `stand_from_seat`, story steps roses / naresh / end_e4, saved in
        story flags. `t_roses`: 0 failures first run
  - [x] The smoke bank didn't show (the test looked away; it also died
        before the dune): longer, softer sprites; still thin (your eye)
  - [x] Merged into main after E3's push; "He stood exactly here" was
        overwritten at once by the smoke line: the smoke now waits 6 s;
        `Roses.reset()` for tests; set:bessi 4 scenarios + smoke 23: 0 failures
  - [x] Your test: approved with its decisions (2026-09-27); pushed
- [x] E5. The evidence (one set of footprints, the unrolled second sleeping
      bag with its tag, the timer camera, the notebook "we"/"I")
  - [x] `world/Evidence.gd`: the camp at the fifth rose (lantern), each thing
        a "Look at" with only what you see, one set of footprints (a trail
        from the photo spot), he packs while you look (3 seen or 2 min);
        notes can show crossed-out words (rich text, `<bb>`); story steps
        look_around / end_e5; `t_evidence` (checks no text spells it out):
        0 failures. The notebook's strike first didn't show: pencil red now
  - [x] Built in `MPG_dev` (branch `e5`), merged into main; set:bessi 5 +
        smoke 23: 0 failures
  - [x] Your test: approved with its decisions (2026-09-27, after the F1
        jump fix); pushed
- [x] E6. N1 the stall shutter (hold; the scripted early let-go) and N2 push
      the boat (work it; he pushes the wrong way first); rewards: torch
      batteries, a fuel drum
  - [x] `world/BessiTasks.gd`: the store (the shutter rolls up while its
        handle is held; the box takes two; his slip once, with you both in),
        the upturned boat over the fuel drum (three at once; he goes round
        the wrong side until told again), `items/FuelDrum.gd` (40 L, two to
        carry); `Workable` need_hands / helps / stand_fn; story steps
        batteries / drum / end_e6 and their F1 jumps. `t_shutter`, `t_boat`
  - [x] Found and fixed: a tilted boat collider wedged Naresh fast; his
        straight-line check can't see a thing he's touching, so once stuck
        he plans round on the grid; players lost their grip on a sliding
        hull, so it rocks in place and slides off at the end; the raised
        shutter poked through the roof (rolls up into the doorway now)
  - [x] Merged into main; set:bessi 8 + smoke 23 + the Naresh gym: 0 failures
  - [x] Your test: approved with its decisions (2026-09-27); pushed
- [x] E7. The storm starts, the roses sink; "my friend says we should go
      north"; save/load of all of it; the full run pass-to-storm
  - [x] `world/StormFront.gd` (the bank over the Beach Road, rain curtains,
        lightning, thunder `tools/gen/thunder.py`, mood 0.3), the roses sink,
        his line; story storm / end_e (north on the coast road with him in
        the back); `t_storm`
  - [x] Save / load of Bessi: `t_bessi_save` (its own process). Found: the
        F1 jump to the storm step didn't start the storm (off by one step)
  - [x] `t_bessi_run` (Full only): from the ghat pass to north in the storm
  - [x] Merged into main: set:bessi 9 + bessi_save + smoke 23 + the Naresh
        gym: 0 failures (one stale check in t_boat fixed)
  - [x] F1 Story jumps to Bessi steps put everyone at the step (`t_step_jumps`)
  - [x] Your test: approved with its decisions (2026-09-29)
- [x] E8. Full suite, `notes/TEST_MILESTONE_E.md`, push (2026-09-29)

## Milestone F: The return and the ending
Design: `design/RETURN.md` (decisions 2026-10-01). One part at a time, your
test before each push.
- [x] F1. Storm gym (`--gym=storm`): a flat plain, a road, a gust schedule.
      Gusts push the van 1-2 m sideways at 50 km/h, can tip it above ~45 km/h
      in a crosswind, never under 25 km/h; rain and fog (~60 m); lightning
      lights the scene; wipers and headlights help. `t_storm_gym`
  - [x] `world/Storm.gd`: gusts (rise 1.8 s, hold 1, fall 1.5; every 7-14 s;
        only the part across the van counts; push grows with speed; roll
        torque only above 25 km/h), a wet road (`Camper.set_wet`: 60% grip,
        brakes 70%), rain round each player (GPU particles, the van's body
        keeps it out of the cab), fog to ~60 m and the sky into it
        (`Mood.storm`), lightning (`Mood.flash`) and thunder, wind and rain
        sounds (`NoiseLoop.Kind.RAIN`), windsocks that lift before a gust
  - [x] Measured (full gust, hands off): 25-30 km/h leans 0.5-2 deg; 40-42
        leans ~20 deg and stays up; 45+ tips. At 50 km/h a 55/70/85% gust
        pushes it 0.25/1/5 m. First found: the van always rolled back up
        (its centre of mass is below the floor for the driving feel): past
        70 deg in a gust it gets a real van's, so it stays down; R rights it
  - [x] Wipers (automatic in the rain with the engine on, park when off)
  - [x] Found: the headlights shone backwards into the cab since stage 1
        (fixed; they light the road now)
  - [x] The gym (`--gym=storm`: windward windsocks, distance boards), F1 World
        rows (storm on/off, a gust now, lightning now)
  - [x] `t_storm_gym`: 24 checks, 0 failures; 144 fps in the storm, both views
  - [x] smoke (1 failure, also on main: the mirrors test assumed two screens,
        which a plugged-in controller used to give it; fixed) + set:gyms 22
        scenarios: 0 failures. The storm gym is in set:gyms
  - [x] Merged into main; your test sheet `notes/TEST_MILESTONE_F.md` (F1)
  - [x] Your test: approved with its decisions (2026-10-01); pushed
- [x] F2. The storm over the ghat and the Beach Road (the old way); the dead
      end at J3 (the lift bridge swung open in the wind); "My friend said
      north"; the dark end of the mood curve; creatures drift to Naresh
  - [x] `StormFront` makes the world's `Storm` (wind off the sea) with a
        zone: full within 60 m of the Beach Road (from the bank), the ghat
        road and Pump House Road J3 -> bridge, gone by 160 m (first 150/300 m
        reached the coast road north, which runs ~220 m from the Beach Road)
  - [x] The dead end: `PowerLine.storm_cut`, `LiftBridge.storm_blow` (leaf up,
        swaying, barriers back, NO POWER); a message at the bridge; Naresh's
        line ~300 m back; a jump back before the storm puts it all back
  - [x] Found from the shots: after a Bessi jump the drive back burst the
        hose and started the first ghat attack again; the jump now marks the
        way out's one-offs done
  - [x] `t_storm_road` (in set:bessi and full): 17 checks, 0 failures
  - [x] set:bessi (1 failure: the new test leaned on the storm the test
        before left on; it sets its own start now) + bridge, power, save:
        0 failures; storm + storm_road rerun in order: 0 failures
  - [x] Merged into main; test sheet F2
  - [x] Your test: approved with its decisions (2026-10-01). Found: the
        "North on the coast road" jump left you where you were (now at the
        van, pointing north); the storm followed P2 left at J3, raining and
        gusting on P1 and the van up the coast road (now per player / van;
        `t_storm_road` checks it). One unexplained report: getting out near
        the fishing village you were thrown and spun round (likely a gust
        rolling the van into you, from the same bug; watch for it). Pushed
  - [ ] Creatures drift to Naresh: moved to F3, where the return's creatures start
- [x] F3. Fishing village, R1 the decoy (fuel in the net shed, Naresh waits
      on the jetty); the scripted refuel mistake; the van dies past the village
      (design agreed 2026-10-01: `design/RETURN.md` decision 5)
  - [x] Creatures on the return (`Creature.on_return`, set by the storm):
        drawn to Naresh from 120 m, kept to 300 m, drift 0.9 m/s, go to him in
        the van too; `Creature.funnels` (the jetty: they go round by its start)
  - [x] `world/FishingVillage.gd`: the jetty (railed to the seabed, the sea
        wall's gap), the net shed (door 2.2 m, flat roof), fish-crate stairs
        with a stop at the top, the roof boat and key, two cans inside, two
        creatures, two high drop places; the fuel lamp 420 m short
  - [x] Naresh as bait (measured: the shed clear 20 s after he reaches the
        end, the first creature 10 m from him after 78 s); recalled through
        the binoculars (jobs reach 150 m zoomed)
  - [x] The mistake: "There's two!" (he stores the light can), "Leave the
        fuel to me!"; the van dies ~200 m on, a creature steps out ahead;
        pour it yourself
  - [x] Story steps village / fuel / drive_on / stalled / end_f3, F1 jumps
        (village, fuel; the mood at dusk at once), save (`t_decoy_save`)
  - [x] Found on the way: positions taken from `global_transform` before
        the world is in the scene (P1 fell through the map); Naresh waded
        round the jetty (a 0.25 m step he can't take; the deck is flush
        now); the sea wall blocked looking at the jetty (the world edge is
        on its own layer, 64: it stops bodies, not eyes); a carried can
        snagged in a 1.4 m door; P1 standing at the rack made him give up
        ("Excuse me!" now, and he picks up a snagged thing again)
  - [x] `t_decoy` 21 checks + `t_decoy_save` 5: 0 failures
  - [x] Regression: set:creatures 7, the Naresh gym, set:bessi 12, teleports,
        smoke 23: 0 failures, no script errors. Merged into main (not pushed)
  - [x] Pushed on your "all good" (2026-10-01). Found on your launch: Play.bat
        showed a grey screen after the merge (a new class unknown until an
        import); Play.bat now imports when scripts are newer
  - [ ] Your test (at the end of F, from F3 on)
- [x] F4. Salt pans, R2 red light / green light (dashes between heaps, the
      spotter calls go / tarp) (built with my recommended answers; your test
      at the end of F)
  - [x] `world/SaltPans.gd`: a gantry with a watcher (a passive `Creature`)
        whose visible gaze stares 3 s, turns, and looks out to sea 4.5 s;
        9 salt heaps (each hides the van along 10-23 m of road, measured);
        seen when moving in its gaze or within 25 deg of it in the open, or
        stopped in the open 2.5 s (not under the tarp): it climbs down and
        goes for the van; Naresh calls, right 2 in 3
  - [x] Story `salt_pans` / `end_f4`, F1 jump, `match_story` (load, jumps)
  - [x] `t_saltpans`: 0 failures. A careful (scripted spotter) crossing got
        across unseen in 75 s with 2 stops; straight across at 45 km/h is
        seen. Tuning found on the way: with the gaze only on the road a
        careful driver could hardly ever move (the look out to sea fixed
        it); the heaps' cover was narrower than the van at first
  - [ ] Regression with F5 (the creature change: a watcher at its post
        ignores Naresh)
- [x] F5. Estuary bridge, R3 the three-hand swing bridge (two cranks and a
      held brake; the tide gauge is the clock; Naresh lets go to wave)
      (built with my recommended answers; your test at the end of F)
  - [x] `puzzles/SwingBridge.gd`: the middle span (an AnimatableBody3D on
        the pier; `_road_bridge(..., swing)` leaves its gap), barriers, two
        cranks and a brake (Workables, "hold"), the sign, the tide gauge;
        story `swing` / `end_f5`, F1 jump, `match_story` (load, jumps)
  - [x] `t_swing` (P1 on E, P2 on pad X, Naresh told by V): 0 failures. One
        crank 1.6 deg/s, both 3.2; he let go at 48 deg; the van drove over;
        the red-mark current 5 deg/s. From the shots: the sign was huge
        (fixed)
- [x] F6. The rail tunnel, R4 the torch relay; the hidden flare gun (3
      flares, empties an 80 m circle); R5 push start if the battery died
      (built with my recommended answers; your test at the end of F)
  - [x] `world/RailTunnel.gd`: dark inside (`Mood.dark`), the flood gate,
        the service gallery (doors left in the tunnel wall by `_tunnel`),
        two forks with painted arrows, the winch, a creature that keeps its
        post; `items/FlareGun.gd` (fired with the throw button,
        `Creature.scare`); `Camper` bump start (`BUMP_START`)
  - [x] `t_tunnel`: 16 checks, 0 failures. Found: the gallery was 330 m
        (doors now 60 m either side of the gate); in the dark the arrows
        were still legible (no outline now)
- [x] F7. The radio mast finale: the van's battery powers it, tag the three
      targets from the top (nearer return sites, chosen by a sightline test),
      three cranks with Naresh, the dish screens, the creatures come halfway;
      the clouds break over the West Road (built with my recommended answers;
      your test at the end of F)
  - [x] Measured first: no road reaches the mast (230 m up from the coast
        road), so the power is its own pull-start generator; the sightline
        test picked the tunnel mouth (430 m), Naresh's home (1.1 km), the
        ending watchtower (2.3 km)
  - [x] `puzzles/RadioMast.gd`: platform + ladder, three dishes, cranks,
        lamps, plaque, the screen (SubViewport, every 6th frame), the
        generator (cord + choke), relay beacons (group `far_tag`: taggable at
        any distance), two creatures for the noise; Naresh's backwards crank
  - [x] `t_mast`: 0 failures; 135 fps by the screen with both views (144
        without). Found: tags reach only 200/400 m (far lights now taggable);
        the crank's standing spot was 1 m up; the labels were huge
- [x] F8. Naresh's home (mother and sister, silent), the hidden tracker
      (maze, relay, flare gun, fragments), the West Road in full sun, the
      ending watchtower's site lights, the LiveStander text, end screen
      (built with my recommended answers; your test at the end of F)
  - [x] `world/Homecoming.gd`: the arrival scene, the tracker rule
        (`all_optional`), the mood back up, the site lights from the end
        tower, the phones, the end screen (back to the title on E / A);
        story `end_f7` / `drive_home` / `the_end`, F1 jumps
  - [x] `t_home`: 0 failures (the scene 24 s; no tracker, then the tracker
        with everything done; 3 lights dark). From the shots: his "wait"
        made him say "I'll wait here" after his goodbye (gone); the site
        lights were a pixel at 2-3 km (3x bigger)
- [~] F9. Full run (Bessi -> home, timed, about 29 min), `notes/TEST_MILESTONE_F.md`, push
  - [x] `t_return_run` (Full): Bessi to home in one drive, 7.5 min of
        driving (+ ~20 min of puzzles = near the beat chart's 29). Found and
        fixed: a locked span never moved (fell in the river); the van could
        fall through the ground for ever (`Camper._safety_net`); the
        estuary bridge's deck edge was a step (ramps)
  - [x] The test sheet: how to test F3-F8 in one go, per part
  - [x] The full run (in `MPG`, merged main, not pushed), 2026-10-01 night:
        finishing; **the fixes wait for the next session** (you, 2026-10-02).
        Failures so far, all in the world segment (each passes alone, so
        most likely test order: earlier tests leave state behind):
        roof fragment / crate staircase / shed roof fragment (carry or
        climb, old checks); "one sleeping bag and two mugs" (evidence);
        decoy: "both drift to Naresh (1 of 2)", "dies 55 m up the road",
        "takes the full can off the rack", "the tank's filled"; saltpans:
        "across unseen", "on to the estuary bridge"; home: "0 dark" (the
        maze / relay left done by an earlier test). Final: 24 failures, no
        script errors; the later ones are old way-out checks after the F
        tests: way_out (both routes: the bridge didn't come down, the story
        stuck at 'cross'), save (the lifted bridge / power line), routes
        (coast road, ghat + beach road). Likely the F tests leave the storm
        (`storm_on`: the bridge blown, the power cut, gusts) and the
        return's state behind for the old tests after them. The log:
        `appdata/playtest/runs/full_2026-10-01.log`.
  - [x] Causes found (2026-10-02): the village's `shed_roof` poi overwrote
        the water works shed's (its fragment had moved to the net shed: a
        real bug; renamed `net_shed_*`); the return's state left on for the
        old tests (`_undo_return` before each); the stall's distance
        depended on what was left in the tank (now ~250 m always); the
        salt pans pattern's phase (a jump restarts it); the watchtower test
        expected 3 dark when earlier tests had done the maze / relay
  - [x] Rerun in the full order: water works + every return test + every old
        world test after them: 2 left (the road drive met the swing bridge
        and the flood gate shut: it opens them by script now; the town cars
        stood still with nobody near: the test puts someone there), then
        those rerun: 0 failures; save after the return: 0; decoy_save: 0;
        the beach alone 143 fps (its 108 was with a second game running)
  - [ ] Your test (F3 on); push after it

## Milestone G: Finish
- [ ] **Fun things to do (the user, 2026-10-20): its own development phase
      once every puzzle is polished.** Things to do for fun, not puzzles
      (like the ramp jump at the old bridge): plan a list with the user,
      propose each, build. The ramp is the first.
- [ ] The polish list (`notes/POLISH.md`): remind the user, agree the order, build it
- [ ] Full audio pass, music and ambience
- [ ] Settings menu (sensitivity, volumes, text speed)
- [ ] Windows `.exe` export
- [ ] Full playthrough QA, controller testing, save/load testing

## Polish stage (after the whole game is built and tested)
- [ ] Agree the art direction with you (realistic "RDR2-like" vs stylised)
- [ ] Show each asset (van, trees, grass, flowers, clouds, landmarks, Five Roses,
      beach...) for approval, then replace the block-outs one by one
- [ ] Lighting, sky and weather looks
- [ ] **Parked, only if it happens in the user's testing (the user, 2026-12-04):** the ghat walk's note step failed 1
      of 4 fresh test-bot runs (no "[E]" prompt on screen; seen in the adoption job, cause not traced). If the user hits
      a missing read prompt at a ghat note while playing: a check that fails on it first, then the fix.
