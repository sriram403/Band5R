# Finding Naresh: instructions for AI models (GPT, Codex and others)

The same as `CLAUDE.md` (keep the two in step). Start with `notes/MASTER_PROMPT.md` (how to resume, the user's rules, the
architecture) and `notes/TODO.md` ("Right now"). Lessons: `notes/LESSONS.md`.

## How to work (the user's principles, `notes/PRINCIPLES.md`)

- **Background tests (2026-12-12).** Use headless tests or tools/run_game.sh on a private Windows desktop. Verify [test desktop] in rendered test logs. Stop if isolation fails. No SHOW, direct Godot windows, global input or focus hand-back. Check each working copy before launching. Rendered --playtest runs start a separate, minimized Finding Naresh spectator by default. Click its taskbar icon or use Alt+Tab to watch. Never activate it for the user. Minimize to stop requesting pictures, or close it without stopping the game. Headless and --nodraw runs have no viewer.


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
  want the other"), keep going. Stop and wait only for merges and deletes; follow the push rule below.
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
  Reuse enjoyable mechanics with fresh decisions. Flag repeated solutions and
  suggest alternatives. Keep both players involved during challenges. Allow quiet
  moments together, harmless mistakes and playful experiments. Keep at least three
  fun mechanics like the head-butt. Use game-polish when the project reaches polish.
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
- **Pushing (user, 2026-12-12).** Automatically commit and push project notes to the
  existing remote. Check all outgoing commits first. If a push would also publish code,
  builds or other unapproved work, ask first. Never force. Work-account gameplay changes
  and fixes still need push approval. This supersedes earlier automatic code-push rules.
- **Helper accounts (user, 2026-12-12).** Every helper inherits the parent account.
  Work uses work, personal uses personal. This overrides personal-first and quota
  fallback instructions. Never cross accounts without the user's explicit approval.
- **Current game roles (user, 2026-12-22).** Follow game-dev and the library model roster.
  Claude Opus 5.6 plans, builds, tests and reviews on medium. No unrequested switches.
  Preserve the one-plan approach and use a separate fresh reviewer for delegated builds.
- **Time budget first (user, 2026-12-22).** Before larger work give a finish time and why,
  from past job times. The user picks it, a shorter one or a first-principles cut. Hold it.
  Stop at the limit in a working state and report. See project-memory coordination.
- **Three gates for every new part (the
  user, 2026-12-01, `game-dev` §1.2):** (1) the proposal (10 / 10, repeats, S-ideas, questions) -> accepted -> (2) the
  role view: one section per job title (game designer, level designer, environment artist, ...), each with what we'll
  do + questions with picks + how it's tested, plus the test plan -> agreed -> (3) build. Look pictures wait for the
  polish stage unless asked. A new thread loads every skill it names BEFORE
  any work (the user, 2026-11-24). Skills: `two-model-research` §2, `project-memory` §4.
- **Every agent handover (user, 2026-12-12).** Follow project-memory section 4.
  Send FIRST, TASK, SKILLS, READ NEXT, DONE, SCOPE, NOW, STOP and KEY RULES to
  every new thread, builder, tester and reviewer. Include enabled skill paths in the
  launch message and read them in full first. Preserve the real player experience.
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

- **Now (2026-12-22): only `main/` is in use.** `dev`, `boat` and `pr8` are removed, `commands` follows. Their
  recordings and logs are in `main/appdata/archive/<folder>`. Make a second copy only when a long run needs it.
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

Nothing on C: · one part at a time, the user's test before gameplay pushes · "let's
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
