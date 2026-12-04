# LIVE STATUS (2026-12-04 ~18:20 PC clock): NEON TRIAL, the tower handed to Gemini 4 Neon
- The user, in the brainstorm thread: let Gemini 4 Neon (Antigravity, high) finish the tower walk on its own, building
  with its own Neon children; Claude writes no game code in this trial, only answers Neon's questions; GPT review
  optional. Neon's live status: `notes/neon_trial/handoff_neon.md` (read that, not this stack, while the trial runs).

# LIVE STATUS (2026-12-04 ~18:05 PC clock): EVERYTHING STOPPED; NEW THREAD = BRAINSTORM "why so slow"
- The user: "stop whatever you're doing, let's talk about why it's taken so long in a brainstorming session in a new
  thread". C2 cancelled, its two games stopped; no game, no child running. Facts: `notes/adopt/brainstorm_time_facts.md`.
- Since the last status: part A done (r2, r3), reviews done, fix jobs F1 / F2 done, C1 done (steps 1-9 pass, step 10
  fails). New rules today: one puzzle at a time; make it work first, polish later (CLAUDE.md).

# LIVE STATUS (2026-12-03 ~21:20 PC clock): BUILDER 3 RUNNING (part A, personal account)
- Referee thread on personal started builder 3 from `notes/adopt/build_A.md` (Opus 5.5 high, fast off; caps 5 h / 53
  game min); meter `extras/referee/meter_adopt_b3b.log` + Monitor at 42 / 53. **Never a second builder on this live
  one.** If this thread dies: read the builder's thread first. Next: when its result page
  `../adopt/notes/adopt/adopt_result_A.md` lands, write the GPT review + Claude audit task files for S..A (shape like
  `../dev/notes/idea_tests/nav_result_review_gpt_task.md` / `nav_result_audit_task.md`), start both, then builder 4.

# LIVE STATUS (2026-12-03 21:10 PC clock): ADOPTION JOB, REFEREE ON THE PERSONAL ACCOUNT = start builder 3 now
- The user (thread "Adoption job: restart builder 3", ~21:05): (1) the PERSONAL account for BOTH the referee and every
  Claude builder (GPT stays on work Codex: Astra only there); when the personal window runs low, set a timer to its
  reset (both would stop at once). (2) Part A strict, as written (the extra checks caught 5 things today; TODO).
  (3) "A": start builder 3 now. Nothing running. `build_A.md` changed only in its account line.
- **Next action:** start ONE fresh builder 3 from `notes/adopt/build_A.md` on the PERSONAL account (Opus 5.5 high,
  fast off), game meter on `adopt` (`extras/referee/game_meter.py <adopt root> extras/referee/meter_adopt_b3b.log`) +
  a Monitor at 42 / 53 game min; then the rest exactly as the 15:45 status below says (reviews of S..A, builder 4
  part C with the stop at steps 10-12, the ghat note job). Cost so far unchanged: ~4 h AI, ~68 game min.
- Where the adoption day went (the user asked): ~2.4 h real work, ~11 h overnight pause, ~1.5 h stuck on the work
  limit (mistake log, 2026-12-03).

# LIVE STATUS (2026-12-03 15:45 PC clock): ADOPTION JOB, NEW THREAD = restart builder 3 (part A); nothing running
- Done (detail: `notes/TODO.md` "Right now", ADOPTION JOB item): fix-up 4 in main (`88f5394`); spec + GPT review
  applied (`notes/adopt/adopt_spec.md` §12); the user: U1-U4 all A (role view agreed, part A may be built);
  builder 1 (S, C0, B3, B4, B5) and builder 2 (B1, B2, R9, snag verdict) done in `../adopt` (branch `adopt`, last
  `cbc2d2f`), result pages `../adopt/notes/adopt/adopt_result_S_C0_B.md`, `adopt_result_B_rest.md`; three tool bug
  fixes ported, proved and merged into main (`d539710`, pushed). C0: step 10 fails 2 / 2, cause = P2 carries the box
  into P1 behind B1's fallen wall (a walk-route item for part C).
- **Builder 3 (part A) DIED at the start** on the WORK account's 5-hour limit (reset 15:10): no commits, no game
  runs, no code left (only builder 1/2's line-ending-only diffs + two `*.times.json` in `adopt`: leave them).
- **The user (15:45): the new thread FIRST gives the user a full update (so far / now / next, costs), THEN discusses
  building the rest with the user; no child starts before that talk.**
- **Next action (after that talk):** start a NEW builder 3 from `notes/adopt/build_A.md` (unchanged; work account per the user, Opus
  5.5 high, fast off; say the cost first: ~2-3.5 h, 25-40 game min, caps 5 h / 53), a game meter on `adopt`
  (`extras/referee/game_meter.py <adopt root> extras/referee/meter_adopt_b3b.log`) + a Monitor at 42 / 53 game min.
  Then GPT Astra review + fresh Claude audit of S..A (task files to write: like `../dev/notes/idea_tests/
  nav_result_review_gpt_task.md` / `nav_result_audit_task.md`), then builder 4 (part C, the tower walk: task file to
  write from spec §6 + R21 + the C0 finding; stop and report when steps 10-12 pass, U2), then reviews, the report.
- PARKED (the user, 2026-12-04): the ghat walk's note step failed 1 / 4 fresh runs (no "[E]" prompt), untraced: fix
  only if it happens in the user's own testing (TODO.md, Polish stage). Not a job of the adoption referee.
- Cost so far: ~4 h work-account Claude/GPT time, ~68 game min.

# LIVE STATUS (2026-12-03 ~12:00 PC clock): ADOPTION JOB RUNNING (superseded above)
- Fix-up 4 DONE and pushed (`88f5394`: a FAIL ends a walk's `until` wait; check `v8fix/until_fail` PROVED).
- Spec done + GPT review applied (spec §12, `cb31a81`). **Builder 1 RUNNING** (parts S + C0 + B: the `adopt` copy,
  a 2nd fresh tower run, the resume fix-ups; task `notes/adopt/build_S_C0_B.md`; result
  `..\adopt\notes\adopt\adopt_result_S_C0_B.md`); meter `extras/referee/meter_adopt_b1.log`. If this thread dies:
  read the builder's thread; never a second builder on a live one. Next: GPT + fresh Claude review of builder 1's
  result, bring B3 / B4 tool fixes to main, the role view + U1-U3 answers, then builder 2 (part A) from its own task.

# LIVE STATUS (2026-12-03 ~00:50): NEW THREAD = ADOPT PATHFINDING + STAGED RESUME (the user: "A, do this in a new thread")
Nothing running (no child, no game). The user said A twice: (1) adopt Godot pathfinding for the walk bot + keeper,
(2) adopt the staged resume ("load still, then trigger", `rs2` `fcd5c3c`..`82ae490`) for the kinds of start shown.
**Your job, one plan for both (gates: proposal -> role view -> build, `game-dev` §1.2; plan by a fresh Claude child,
GPT Astra reviews, you referee, a fresh Claude builder, GPT + fresh Claude review the results):**
- Pathfinding (idea test 1's reviews, `../dev/notes/idea_tests/nav_result_review_gpt.md`, `nav_result_audit.md`):
  fix the tower shell inside the chimney block; bake the tree trunks (colliders on bodies at the world origin);
  keep clearance ("arrived with contact" = a failure); keeper nav on with its own check + plant `keeper_no_nav`.
- Staged resume fix-ups (idea test 2's reviews, `resume_result_review_gpt.md`, `resume_result_audit.md`): (1) the
  worn-box start on the bench walk; (2) the compare tool ignores total run time and reads the event log; (3) the
  stop script that missed a game; (4) "a failure ends a waiting step" to `main` ON ITS OWN, at once (a bug fix:
  push rule); (5) fresh runs keep their fail pictures + the lines that prove a failure (no overwrite / rotation).
- Then the tower walk with pathfinding + staged resume (step 10's held-box snag at B1's end is a walk-route item;
  "fails at step 10 every time" rests on ONE fresh run).
Accounts: the user said use the WORK account (2026-12-03 ~00:00); say the cost (builder h, game min) before each
child; open every update with the time left; plain words, no technical detail; every step into TODO, push main.

# LIVE STATUS (2026-12-03 ~00:45): IDEA TESTS 1 + 2 DONE AND REVIEWED; nothing running
Idea test 2 verdicts (builder / GPT / Claude auditor; detail in TODO "Right now"): S4-16 held pot, S5 map open, S1b
edited step YES (all 3); both plants PROVED (all 3); S1' tower step 10 YES (builder, auditor: from one run) / GPT
UNRESOLVED (fresh pictures gone); S3 moving van YES / GPT UNRESOLVED (comparison picture from another run); S1 step
12 + S6 worn box UNRESOLVED (all). Auditor: "fails at step 10 every time" rests on ONE fresh run (job 4 take 2 got
past it). Asked the user A / B: adopt "load still, then trigger" (my pick A, with 5 fix-ups first). Next job (the
user's A, ~00:05): the pathfinding adoption (TODO), plan -> GPT review -> builder, plus the resume fix-ups if A.

# LIVE STATUS (2026-12-03 ~00:00): IDEA TEST 2 BUILDER RUNNING
Spec + amendments R1-R6 (dev `ab22ea7`), worktree `../rs2` (branch `rs2`), task `../rs2/notes/idea_tests/
build_rs2.md`; builder started ~00:00 (personal, Opus 5.5 high). Meter `extras/referee/meter_rs2.log`. If this thread
dies: read the builder's thread / `../rs2/notes/idea_tests/resume_result.md`; never a second builder on a live one.
Then: GPT Astra review + fresh Claude audit of the results (write their task files like idea test 1's
`nav_result_review_gpt_task.md` / `nav_result_audit_task.md`), then the per-scenario report to the user.
The user (~00:05): **A = adopt pathfinding for bot + keeper** after idea test 2 (adoption job in TODO).

# LIVE STATUS (2026-12-02 ~11:30 PM): IDEA TEST 1 DONE + REVIEWED; IDEA TEST 2 PLANNER RUNNING
Idea test 1: bot PARTLY, keeper YES (both reviewers; TODO "Right now" top item has the detail). Reported to the user
with A / B "adopt pathfinding". Idea test 2 planner started ~11:30 PM (personal, Opus 5.5 high):
`../dev/notes/idea_tests/resume_plan_task.md` -> `resume_spec.md`. Next: GPT Astra review of that spec -> referee
amendments -> a fresh Claude builder in its own copy -> GPT + Claude reviews -> report per scenario.

# LIVE STATUS (2026-12-02 ~10:35 PM, PC clock): IDEA TEST 1 BUILDER RUNNING
Steps 1-2 below DONE (amendments dev `40e904d`; worktree `../nav1` branch `nav1`, task `build_nav1.md` `b096e8b`).
Reviewer task files ready (dev `89f12c2`: `nav_result_review_gpt_task.md`, `nav_result_audit_task.md`).
Step 3: builder started ~10:33 PM (personal account, Opus 5.5 high, fastMode false); game meter
`extras/referee/meter_nav1.log`. If this thread dies: read the builder's thread / `../nav1/notes/idea_tests/
nav_result.md`; never start a second builder on top of a live one. Then step 4.

# LIVE STATUS (2026-12-02 ~10:45 PM): NEW THREAD = IDEA TEST 1, GODOT PATHFINDING AT THE TOWER (the user: "A, continue now")
Nothing running (no child, no game). **Round 3 + the H1 engine test are DONE: no UE win, Godot stays, engine question
closed** (TODO "Right now" top item has every number). The heist is test-only, now saved as a model benchmark
(`D:\mine\Agentics\T3_Code_Works\FutureModelTestTasks\keeper-heard-behind-cover.md`, its own local git); not built.
**Your job (TODO "Right now", 2nd item, D4 + "Order"):** idea test 1 = Godot's built-in pathfinding (walk bot + keeper)
at the real tower chimney, the LEAN set GPT kept: S1, S2, S3, S4, S8, narrowed to the chimney patch, ~2.8 builder h,
10-17 game min; S2b, S5, S6, S7 and box cases cut (report them as untested); the straight-line baseline only on S2 + S4.
1. As referee, apply GPT's review `../dev/notes/idea_tests/nav_review_gpt.md` to `../dev/notes/idea_tests/nav_spec.md`
   as a REVIEW AMENDMENTS section (its exact changes, incl. the 3 corrections: the walk helper's 3 side-steps
   `LiveControl.gd` 412-421, the MoverWatch rule, step 12 entered at 6:56). Disputes -> the user. No spec of your own.
2. Write the builder's task file (shape: `project-memory` §0: read-only lists first, absolute paths, the clock, cap,
   budget in game minutes, report shape: per scenario what worked). Own copy + branch `nav1` from `g16` per the spec
   (dev is on `g16`, a few uncommitted meter / tscale logs: leave them).
3. Start ONE fresh Claude builder (Opus 5.5 high, fast mode off; personal account first, the work account only if
   personal is out; both hit 5-hour limits today, reset 11 PM). Watch it (never fire and forget).
4. Results: GPT Astra 6.2 high (work Codex, Standard) reviews + a fresh Claude auditor; then report to the user per
   scenario, plain words (D4: idea test before real use). Then idea test 2 = resume "load still, then trigger".
Every step into TODO "Right now" at once, commit by name, push main.

# LIVE STATUS (2026-12-02 ~8 PM): NEW THREAD = BRAINSTORM ROUND 3 (the user: "let's do this in a new thread")
Nothing running (no child, no game). **The engine trial is DONE:** Godot under the frozen rule, GPT "supported with
caveats" (`../engine_trial/report/report.md`; TODO "Right now" has every number). The user then asked for a second,
HARDER unseen puzzle and turned it into a real gameplay heist + the question "where is UE5 stronger than Godot for
building AND testing accuracy (behaviour trees for keeper and player AI instead of simulated key presses)?".
**Your job:** `brainstorm-together` v2: read `notes/brainstorm/2026-12-02_round3_points.md` (the user's points word
for word + Claude's unchecked notes), check the facts (UE 5.8 at `Z:\app\UE5\UE_5.8`, the two trial yards, the
report), write the discussion file `..._round3.md`, a FRESH GPT Astra 6.2 high child (work Codex, Standard tier)
reviews it -> `..._round3_gpt.md`, then ONE answer to the user by number (where the two models stand on each point),
the 10 / 10 version of the heist first, the costs, A / B with picks. Build nothing; decisions into TODO at once,
commit, push. The trial folder: both gits on `master`; edit branches `edit_godot` / `edit_ue` kept as evidence.

# LIVE STATUS (2026-12-02 ~1:55 PM): BRAINSTORM THREAD (the user: "stop the subagent, brainstorming, in a new thread")
No child running, no game running; dev clean at `35278cf` (branch `g16`). The resume planner was STOPPED before it
wrote anything (its task file `../dev/notes/resume_all/plan_task.md` stays as a draft). **This thread is a
`brainstorm-together` session with the user, not a build:** open with one simple picture of where testing stands, then
answer the user's points by number, A / B with picks, every decision written into `notes/TODO.md` "Right now" at once.
Topics on the table (the user's, 2026-12-02):
1. **Resume for every walk of every puzzle, from the first run, always** (the user's idea: save every 2-3 min or less,
   load "around where we were"). Fact: saves happen at every step start already; the exact restore knows only the
   ghat's state, and points with a held item / crouch / engine on are refused, so the tower walk could never resume
   (~10 retries from step 1, ~8 min each to reach step 12). My view given: keep step-start saves (calm moments), add
   each puzzle's own saved pieces + a save-and-load check at build time; a "near enough" load only for fixing.
2. **GPT plays the game instead of hard-coded walk routes** (the user's parked item "when the script flow hits a
   problem", now triggered; live play tool on `livept`, unmerged). My pick given: A = both (GPT plays the tower as a
   tester; the script only for the one clean video); B = GPT plays the video run too (untested). Unanswered.
3. The tower's own state: walk steps 1-11 clean, step 12 fails (route into the chimney -> side-step into the open ->
   caught), 13-18 never run; a GAME bug: the keeper stuck on the chimney block; no video yet.
After the brainstorm: write the decisions, then the build order (one fresh child per job, Claude plans, GPT reviews).

# LIVE STATUS (2026-12-02 ~1:30 PM)
- **Job 4 (resumed child) STOPPED at its budget, walk NOT clean, no video** (dev `58f1abb`, `4954ade`, `f01e73d`;
  `job4_report.md`). Step 2 all-systems check clean (2 frame-rate misses with two games, pass alone). Walk steps 1-11
  pass with real inputs; step 12 fails; 13-18 never ran. 66.8 game min, ~1.5 builder h. Every retry replayed from step
  1 (~8 min to get back to step 12): the resume restore knows only the ghat's state.
- **My look (take 2 grid + the step-12 picture):** steps 1-11 play as planned. Found: (1) a GAME bug, not only the
  walk's: the keeper gets STUCK ON THE CHIMNEY block while going for a player (`shots_job4/
  take2_step12_keeper_stuck_chimney.png`, MoverWatch "stuck on: Chimney"): needs a fix + its own check + plant;
  (2) P1's view stares at the hut wall for ~3 min in step 10 and P2's box covers half its view: a long dull stretch in
  the video (polish list, and maybe cut step 10's wait in the video); (3) the dev menu shows for the first 3 s.
- **Loop signal:** two builders, each run finds the next route snag, steps 12-18 still unrun. Asked the user (A / B):
  A = first make the tower walk resumable (the user's idea, the general way: each puzzle lists its own saved pieces +
  a save-and-load check), then finish the walk; B = push on fresh. **The user (~1:40 PM): resume for every walk FIRST,
  always.** Planner child started (`../dev/notes/resume_all/plan_task.md`, dev `35278cf`) -> spec -> GPT Astra review
  -> builder -> then finish the tower walk (step 12 + the keeper stuck on the chimney) with resume on. Open: GPT live
  play for the tower (asked A / B).
- The ramp answer A is in the dev ledger (`484279e`).

# LIVE STATUS (2026-12-02, new thread, superseded)
- The uncommitted job-4 walk set-up was looked at and KEPT (dev `90c7dab`, RESUME section on top of `build_job4.md`).
- **Job 4 RESTARTED** as a fresh child (personal account, Opus 5.5 high, fastMode false) from step 2. When it reports:
  look at its pictures, watch the video (frame grid + the beam pass), then GPT Astra 6.2 high review (codexWork,
  serviceTier default) + a fresh Claude auditor, then the video to the user. No merge before the user's OK.
- The work Claude account (`claudeWork`) is NOT signed in on this PC (needs `claude auth login` with
  CLAUDE_CONFIG_DIR=C:\Users\srira\.claude-work): no Claude fallback if personal runs out until the user does that.
- **Open question CLOSED (the user, 2026-12-02): A.** The ramp safe-gap check stays a recorded measurement ("measured,
  uncertified"), no plant hunt. The job-4 child writes it into the dev ledger + manifest; check it in its report.

# LIVE STATUS (2026-12-02 ~1 AM, superseded by the one above)
The user stopped the work for the night ("stop it for now, I'll start tomorrow on a new thread"). Test games stopped
(verified: no Godot left).
- **Job 3 DONE** (dev `a40e6bc`, `1547a97`, report `dev/notes/watchtower/job3_report.md`). My look at its pictures ->
  fix list in job 4. The ramp window = a measurement, not a proved check (my pick A, told the user; no answer yet).
- **Job 4 STOPPED mid-walk** (personal account, task file `dev/notes/watchtower/build_job4.md`). Committed: `77a9177`
  (0c the beams' hard slabs fixed + proved; 0d `throw_hits_self` condition found, proved twice), `65ffa8d` (0a the
  binocular label is fine: the bad picture came from a planted run; 0b the walk-off pictures retaken), `e35df0b` (the 6
  L8 rows proved; edges 3/6/7/9 built, 4/4 + 4 plants proved; the mid-puzzle load goes back to the road).
  NOT done: step 2 (the scoped all-systems check) not shown in a commit; step 3 the walk `tower` was being made to run;
  step 4 the recording not started.
- **Uncommitted job-4 work in `dev`** (the stopped builder's, sound by its notes, not reviewed): `MoverWatch.gd` (a
  respawned creature's goal keyed by instance: a false stuck), `CoastWatch.gd` (shells named `TowerShell<k>` so save
  points restore them), `PlayTest.gd` (+352, walk helpers incl. `tw_lt`), `notes/ROUGH_NOTES.md` (+4 entries: read
  them), untracked `tools/live/make_tower.py`, `tools/live/tower.json`, `notes/watchtower/focus_walk*.log` (the
  keyboard check during a walk: the game held the keyboard 1 ms at most, never above the user's window: PASS as far
  as seen). `job4_report.md` has only its header.
- **Next (new thread):** a FRESH job-4 child from `build_job4.md` with a RESUME section on top (steps 0 and 1 done in
  the three commits above; review and keep / drop the uncommitted diff; carry on from step 2, then the walk at 1x (the
  walk tools refuse LT and unreviewed helpers at 2x), then ONE clean recording).
  **Accounts (the user, 2026-12-02, always): the PERSONAL account first (`claudeAgent`); the work account
  (`claudeWork`) only once personal runs out; back to personal after its reset.** (GPT Astra exists only on work.)
  Then the reviews (GPT Astra 6.2 high, Standard tier, work account + a fresh Claude auditor) and the video to the
  user. No merge before the user's OK on the video.

# Hand-over: puzzle #7, the coast watchtower: the BUILD, from job 3 on (2026-12-01, ~6:40 PM)

The design is agreed and half built. This thread carries the build to the end: job 3 (resumed), job 4 (walk +
recording), the reviews, the video for the user.

## Skills to load first
me, project-memory, game-dev, testing-and-verification, first-principles-solving, two-model-research,
brainstorm-together.

## What is true now
- Design: `design/PUZZLE_CHANGES.md` §7 (the user's answers rounds 1-4; agreed, LEAN build). The build plan:
  `../dev/notes/watchtower/spec.md` with its last section "REVIEW AMENDMENTS" (overrides the rest), the GPT review
  `../dev/notes/watchtower/review_gpt.md`.
- Built on branch `g16` in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev` (NOT merged into main):
  - job 1 (L0-L2: jump, place, keeper's round): `job1_report.md`.
  - job 2 (L3-L5 + L7: mist, beams, boxes, map drop, box your partner): `job2_report.md`.
  - job 3 step 0 committed (`5048c78`): L4 plants 6/6 proved; the head above the box fixed + proved; the carried box
    in the keeper's hands (picture check). Then **the user stopped all tasks (~6:35 PM)**.
  - **Uncommitted job-3 work sits in `../dev`** (Plant.gd, Creature.gd, PlayTest.gd, Carryable.gd, PlayerRig.gd,
    CoastWatch.gd, tools/method/prove_cw.py): probably the ramp-window plant / L6 start. Not looked at.
  - Not ours in `../dev` (leave alone): `notes/tscale/*`, `meter_held_build*.log`, `nextprompt.txt`, `notes/focus/`,
    `notes/speed_research/held5*_proof/`, `notes/speed_research/trial3_blind/`.
- The user's decisions in this build: LEAN scope; the video = ONE CLEAN run, no mistakes and no mistake clips (put it
  in job 4's task file; it overrides the amendment's "short 1x clips"); the sea down Beach Road accepted; the hides'
  look and "the map turns up at the pile" wait for the polish stage (`../dev/notes/POLISH.md`).
- **Accounts (the user, 2026-12-01): children use whichever account has usage left**, personal (`claudeAgent`) or
  work (`claudeWork`); check before every launch, one out -> the other at once (`project-memory` §0). Job 3 ran on
  work (fresh at 6:01 PM); the personal account ran job 2 (4:50-5:55 PM).

## The job, in order
1. Load the skills, read `CLAUDE.md`, this file, `notes/TODO.md` "Right now", the mistake log's last entries.
2. Look at the uncommitted job-3 diff in `../dev` (`git diff`): note in a line what it is. Then start a FRESH job-3
   child (`delegate_task`, Claude Opus 5.5, effort high, fastMode false, whichever account has usage) from
   `../dev/notes/watchtower/build_job3.md`, telling it: step 0a, 0c, 0d are done (`5048c78`); the uncommitted diff is
   the stopped builder's (keep what is sound, drop the rest, say which); carry on from 0b (ramp window), then L6, L8,
   L9, L10, edges. One child per job (never reuse one).
3. When it reports: look at its pictures yourself (from where a player stands), fix-list anything wrong into the next
   job. Then write `build_job4.md` (the remaining proofs, the walk, ONE clean recorded run at fresh start) and start it.
4. Then: results reviewed by GPT Astra 6.2 high (Standard tier, `serviceTier: "default"`, work account `codexWork`)
   and a fresh Claude auditor; the recorded walk watched by you and sent with times + what to judge. Merge into main
   only with the user's OK on the video (features wait for the user's look).
5. Update `notes/TODO.md` "Right now" after each sub-step; ledger + rough notes as things land.

## Rules that bit in this thread
- Every update opens with the time left ("~5 h left: ..."), short, plain, no emoji, no technical detail, questions in
  one marked A / B block with your pick. Build your pick, never wait (except merges and deletes).
- Say the cost of each step first; the user's usage is scarce.
- Python heredocs that write files are blocked by a guard: use Edit / Write.
