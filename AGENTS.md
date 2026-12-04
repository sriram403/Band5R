# Finding Naresh: instructions for AI models (GPT, Codex and others)

The same as `CLAUDE.md` (keep the two in step). Start with `notes/MASTER_PROMPT.md` (how to resume, the user's rules, the
architecture) and `notes/TODO.md` ("Right now"). Lessons: `notes/LESSONS.md`.

## How to work (the user's principles, `notes/PRINCIPLES.md`)

- **First principles, not analogy.** Break a problem down to what is actually
  true (measured, tested, in the code) and build the solution up from there.
- **Never assume a limit you haven't tested**, especially on speed and cost.
  Run the smallest experiment that answers it, then decide.
- **The algorithm, in order:** question every requirement (who asked for
  it?), delete what isn't needed, simplify, speed up the cycle, automate last.
- **Keep the machine busy and the loop short:** build in the second copy
  (`../dev`, a git worktree on its own branch) while long tests run here;
  run the quick check for a change first, the long runs last.
- **Measure, then decide.** Numbers before opinions; an unexplained result is
  a question, not a pass.
- **Own it:** test it, look at the screenshots, read the logs, write the
  lesson down at once.
- **Always record (the user, 2026-10-19): every change shown gets a
  video, unless the user says no.**
- **Never fire and forget (the user, 2026-10-20), for all testing.** Check
  every run every few seconds while it runs (step, movement, errors); off
  plan -> stop it at once, look, tell the user. Never only read the end.
- **Never wait for an answer (the user, 2026-11-10).** A design choice that comes up while
  building: build your recommended pick, note it, tell the user in a line ("my pick, say if you
  want the other"), keep going. Stop and wait only for merges and deletes; **a merge into main is pushed at once if the repo has a GitHub remote; no remote: ask first (set one up, then push)** (the user, 2026-11-17).
- **Make it work first, polish later (the user, 2026-12-04; narrows the two rules below).** Like training a big
  model to see that the task CAN be learned before shrinking it: first get the idea working at full scale. Fix now
  only what stops a feature working or fails its checks. Any other error or oddity (engine warnings, a rare flake,
  a small look issue) goes on the polish list (`notes/POLISH.md`, "Parked errors") with where it was seen, and is
  drilled into at the polish stage, if still needed. Never spend game minutes hunting a non-blocking error.
- **Fix what you see (the user, 2026-10-20).** An issue that BLOCKS the work
  is fixed then and there; never offer "record / carry on as is" as an
  option. Questions are for real choices only.
- **Debug with pictures (the user, 2026-10-20).** Stuck or wrong: take a
  shot of that moment from an angle that shows it, solve from what you see;
  logs only support it.
- **The check list grows, never fixed (the user, 2026-11-09).** Every issue
  fixed (building, a watched run, the video, the user's play) gets its own
  check that FAILS on it: plant the bug back (`core/Plant.gd`), run the clean
  game, add it to the manifest and `notes/CHANGE_LEDGER.md`. Remove a check
  only with the user's OK (FINAL.md port step 8).
- **Test bench after 2-3 failed fixes (the user, 2026-10-20).** Move the
  issue to a gym / bare scene, try causes from the most obvious (visible)
  down one by one, then bring the fix back. "Note this" = a general rule.
  Proactive: use the skills, update them yourself, tell the user in a line.
- **Record the walkthrough (the user, 2026-10-05).** Keep writing the
  test sheet; once its steps are written, play them as a watched run,
  record it (`tools/record_walk.sh <walk>` -> `appdata/videos/`), watch it,
  and send it with times and what to judge. The user verifies the video
  first instead of playing straight away.

- **Fit the world, propose first, add your own ideas (the user,
  2026-10-05).** When the user asks for "a room", "water", "wind" and so
  on, design it to belong to that puzzle and place, write it as a short
  proposal for their review, then build. Add your own ideas or
  improvements to theirs, marked as suggestions. Puzzles keep both players
  on their toes (`notes/PRINCIPLES.md` 10, `design/PUZZLE_CHANGES.md`).
- **Both out of the van, no repeats, fun mechanics (the user,
  2026-10-06).** Every stop needs both players on foot, each with a job.
  Never repeat a puzzle (how it plays or what it's for); when the user's
  ask repeats an earlier puzzle or idea, say so and suggest a way round.
  A challenge can be the thing instead of a puzzle. At least three fun
  mechanics like the head-butt. Mistakes have real consequences.
- **Built for humans (the user, 2026-10-07).** Look at every placed thing
  from where a player stands before showing it: visible, reachable, notes
  readable, nothing floating or sunk, blockers that really block (drive
  round them). Every action shows visibly that it worked.
- **Realistic, and simple to read (the user, 2026-10-14).** Everything
  in the world works and looks as it would for real: weather (snow, rain,
  sun), machines (a wrong code makes the box itself reset), tools
  (binoculars about 8x, not 12x). Nothing appears out of nowhere. Every
  message and proposal short and plain; questions as A / B.
- **Hardest idea first, then tone down (the user, 2026-10-19).** When a
  design is discussed before building, lead with the hardest, craziest
  version you can think of (the 10 / 10); the user tones it down. Proposals
  in plain words, no technical terms ("a barrier pole", not "a boom"; "a
  weight on a string", not "a plumb bob"); never hide an answer behind a
  question box.
- **Lived in, never programmatic (the user, 2026-10-07).** Built things
  look placed by a person; natural things sit as nature would leave them
  (clumps, half-sunk rocks, no rows). A cramped space gets bigger.
- **The change ledger; the full run only at a milestone checkpoint (the
  user, 2026-10-08, changed 2026-10-14).** A bug fix or a puzzle tuned:
  test that part alone, thoroughly (its own scenarios, its area set,
  smoke), never the whole game. **No full run after a push.** The full
  run is for the end of a whole milestone, e.g. once every puzzle is
  tuned and looks right to the user: one final full run then. Every change
  goes into `notes/CHANGE_LEDGER.md` as it lands (what changed, what it
  could break, which tests cover it), so whoever does that final run can
  match each failure to its change.
- **Watch the user's real time (the user, 2026-10-14).** Know what a run
  costs in minutes before starting it, and notice when work goes in a
  loop (each run finds something -> fix -> push -> another run): stop and
  tell the user instead of going round again, and offer a `brainstorm-together`
  session (A / B; the user, 2026-12-01). Same when usage drains into tooling.
- **Bug fixes are pushed as they are solved (the user, 2026-10-14).** A
  fix to a bug (from a long run, a test, the user's report) is pushed as
  soon as it is solved and its tests pass: commit, merge into `main`,
  push; no asking, no holding it for the next feature. New features and
  puzzle changes still wait for the user's look (rule 2). Every new
  session starts from a game that is clean as far as we know.

- **Claude plans and builds, GPT reviews (the user, 2026-12-01; was "GPT plans" 2026-11-10).** GPT (Codex)
  writes no game code, no game test code and **no plans or specs** (weak at planning in the Sol / Astra 6.2 era): it
  REVIEWS plans and results, and does computer use (playing / testing as a player). A fresh Claude child writes the
  plan; a fresh Claude builder builds it and reports what it had to change. (AI limit, 2026-12: re-test on newer
  models.) Skill: `game-dev` §1.6. **The GPT model (the user, 2026-11-24): GPT Astra 6.2, high** (`gpt-6.2-astra`) for every GPT role, **on the Standard tier** (`serviceTier: "default"`; Astra defaults to "priority" = Fast; Fast only when the user asks; Claude children `fastMode: false`; the user, 2026-12-01).
  **Exception, GPT as the TESTER (the user: A, 2026-11-25 02:04 PM; the experiment in `notes/TODO.md`):** a GPT child
  whose task file is a TESTER task (first: `notes/speed_research/step9_gpt_test_task.md`) RUNS the game's tests and
  walks and judges them; it still writes no game code and no test code. **Runs on the work account (the user: A,
  2026-11-25 03:35 PM)**, the only one with GPT Astra 6.2. GPT has every skill too (linked into `~/.agents/skills`):
  a GPT task file names skills to LOAD BY NAME, never the library path `D:\mine\Agentics\Skills\...` (the work
  account's file forbids reading the library folder itself). (Try 1 stopped because this exception wasn't written here
  yet and its task pointed at the library path; the personal Codex has no Astra.)
- **Neon trial (the user, 2026-12-04 ~18:15): the tower puzzle (#7) is handed to Gemini 4 Neon (Antigravity, high)**
  in its own thread: Neon referees and its own Neon children build (game + test code). **Claude writes no game or
  test code in this trial**; it only answers Neon's "how would you build / fix this" questions. GPT reviews only if
  Neon asks and it's worth the time (the user: drop it if slow). The two rules here ("Claude plans and builds",
  "One Claude plan") are suspended for #7 while the trial runs. Hand-over: `notes/neon_trial/handoff_neon.md`.
- **One Claude plan, GPT reviews it; the main thread referees (the user, 2026-12-01; replaces "both plan blind",
  2026-11-24).** A design before a build gets ONE spec from a fresh Claude child; GPT reviews it; the main thread
  merges by applying the review's exact changes (disputes to the user) and writes no spec of its own; a fresh Claude
  builder builds; the results are reviewed by GPT and a fresh Claude auditor. **Three gates for every new part (the
  user, 2026-12-01, `game-dev` §1.2):** (1) the proposal (10 / 10, repeats, S-ideas, questions) -> accepted -> (2) the
  role view: one section per job title (game designer, level designer, environment artist, ...), each with what we'll
  do + questions with picks + how it's tested, plus the test plan -> agreed -> (3) build. Look pictures wait for the
  polish stage unless asked. A new thread loads every skill it names BEFORE
  any work (the user, 2026-11-24). Skills: `two-model-research` §2, `project-memory` §4.
- **One subagent per job (the user, 2026-12-01).** Every job handed to a child (a build, a fix round, a re-check,
  an audit) is a NEW child started from its own task file in the notes (the job, absolute paths, rules, budget,
  report shape), like a thread hand-over. Never send a new job to an old child: its context grows with every job.
  Only a child whose turn failed mid-job gets a "carry on". **Small jobs (the user, 2026-12-03): a few items per
  child (~30-60 min), many children in a row, never a whole multi-hour part in one child window.** Skill:
  `project-memory` §0.
- **No technical detail to the user (the user, 2026-12-01)** unless they ask: plain words, what a thing does and
  what it costs; a break = one plain line (issue + plan). Questions and choices go in one marked block at the top
  or bottom. Skill: `me`.

## Two copies of the project

- Folders (2026-11-20): everything lives in `D:/mine/Agentics/T3_Code_Works/FindingNaresh/`: `main/` (was `MPG`), `dev/` (was `MPG_dev`), `speed_replay/`, `extras/` (referee, review logs / shots). Old notes saying `MPG` / `../MPG_dev` mean `main` / `../dev`.
- `main` (branch `main`): the long test runs, pushes.
- `dev` (branch per milestone part, e.g. `e3`): building the next part.
  It has its own `appdata/` (tests there don't touch this copy's runs) and a
  copy of `tools/godot` (not in git). Merge into `main` when the part is done.
- Two game instances at once work on this PC (measured 2026-09-27: 112 fps
  in one while the other ran the full world test). A frame-rate check that
  fails while both run is rerun alone before it is believed.
- Always check which folder a file is written to: a new file for the dev
  branch written into `main` sat outside the branch (2026-09-27).
- **Test tools (speed research, in main 2026-11-17): `notes/TESTING_METHOD.md` v7.** Ghat suite: `ROLE=final SPEED=fast tools/method_run.sh ghat` (fast + nodraw for heat / net only, two lanes); proofs: `python tools/method/prove_ghat.py <group>` (27 rows, each alone); judges `tools/method/t3_gate.py`; walks `tools/play_walk.sh` / `tools/record_walk.sh <w> --fresh` (fresh takes for acceptance); `LANE=b` a second game; `tools/method/stop_lane.sh`, `cpu_sampler.ps1` (note the CPU load beside every timing).
- **Resume v1 (the user: A, 2026-11-17): a walk resumes SAME from a QUALIFIED point.** A save point restores exactly
  (`scripts/dev/ResumeV1.gd`: bodies, vars, clocks as ages, hearing, a paused hold + final + release checks, seed-v1);
  a point counts only with 2 SAME receipts (`FROM_POINT=<run>/<i> python tools/live.py --walk <w> --from "<step>"`), and
  then a step whose ACTIONS changed resumes as REPAIR. Engine-on / held-item / crouch points stay refused. Qualified so
  far: ghat step 14 (~4 of ~6.4 min saved per repair). **Auto-qualify (2026-11-24, branch `autoq`):** nobody
  qualifies by hand: a FAILED `tools/play_walk.sh` run calls `tools/method/autoq.py` (nearest resumable point, 2 new
  games, same outcome); the default rerun resumes / REPAIRs it or starts fresh with the reason; a new puzzle:
  `python tools/method/restore_check.py <walk>`. Controls `tools/method/autoq_controls.py` (51); result
  `notes/speed_research/autoq_result.md`. Controls `python tools/method/rv1_controls.py` (118); details
  `notes/speed_research/resume_fix_result.md`. A tools or test-code change needs a new producer (identity binds them).

## The user's rules in short (details in MASTER_PROMPT section 3)

Nothing on C: · one part at a time, the user's test before each push · "let's
discuss" means discuss · notes current at every step · tests stay behind the
user's windows · lessons written at once · at the end of a milestone,
suggest a new thread, wait 3 min, then carry on (`project-memory` skill §4).

## Remember mistakes; "update the md files" (the user, 2026-10-02)

- **The mistake log.** Models don't learn while they work, so we simulate
  it: whenever what you assumed meets a different reality, write it down at
  once in `notes/ROUGH_NOTES.md`, section "Assumed -> reality -> fix": what
  you assumed, what really happened, the fix, the habit to keep. **Read that
  section before starting something similar.**
- **Learnings go in the rough notes the moment they happen** (process, code,
  game; small or big). Sorted lessons go in `notes/LESSONS.md`.
- **"Update the md files"** means: update every file below that the change
  touches, without being told which:
  - `notes/ROUGH_NOTES.md` (learnings, the mistake log)
  - `notes/LESSONS.md` (sorted lessons), `notes/TODO.md` ("Right now")
  - `notes/MASTER_PROMPT.md` (status, rules), `notes/PRINCIPLES.md` (how we work)
  - `notes/TESTING_METHOD.md` (versioned method), the current
    `notes/TEST_MILESTONE_*.md` sheet, design pages when a decision changes
  - `CLAUDE.md` and `AGENTS.md` (instructions for Claude and for GPT / other
    models: keep the two in step)
  - the user's skills library `D:\mine\Agentics\Skills` (general lessons
    only, e.g. `game-dev`, `testing-and-verification`,
    `first-principles-solving`): ask the user first, then follow that
    folder's `AGENTS.md`. It is linked into `~/.claude/skills` and
    `~/.agents/skills`, so there are no copies to update.
  - Claude's memory (`memory/`), for rules about how to work
