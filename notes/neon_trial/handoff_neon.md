# Hand-over: finish the tower puzzle's walk (puzzle #7, the coast watchtower), the NEON TRIAL

Written by the Claude brainstorm thread, 2026-12-04 ~18:20 (PC clock), for Gemini 4 Neon (Antigravity, high).

## 0. The experiment (the user's words, 2026-12-04)
> "let's try with neon and let's see whether it can finish the puzzle we are trying to solve, let it work, it can use
> itself in the subagent to build, not you, but now it can ask you if it stuck anywhere for another opinion on how to
> build, you cannot code to build a game anymore on this exp we are doing, it can ask gpt just like u did for review
> too if needed but if it's time consuming then we can remove that too"

| Who | Role in this trial |
|---|---|
| **You, Gemini 4 Neon (main thread)** | Own the job: plan, referee, judge results, talk to the user |
| **Your builders** | Fresh Gemini 4 Neon children (`delegate_task`, provider `antigravity`, model `gemini-4-neon`, `thought_level` high, full-access), one small job each (~30-60 min), each from its own task file in `notes/neon_trial/`. Or your own native subagents if Antigravity has them. They write the game code and the test code |
| **Claude (the brainstorm thread)** | Writes NO game or test code in this trial. Ask it for a second opinion when you're stuck on HOW to build or fix something: `t3_thread_send` to thread `mcp:28a0576f-3a72-4604-8e2d-d10a167ab554` (a self-contained question: what you tried, what you saw, the options) |
| **GPT Astra 6.2 (optional)** | Reviewer only, if worth it: `delegate_task` provider `codexWork`, model `gpt-6.2-astra`, effort high, `serviceTier` `default` (Standard). It reads and reviews; it builds nothing. **If reviews cost more time than they save, drop them** (the user allowed it) and say so in your hourly report |

The project's usual rule "Claude plans and builds, GPT reviews" is suspended for this puzzle during the trial (see
`CLAUDE.md` / `AGENTS.md`, "Neon trial").

## 1. Load these skills FIRST (before reading project files)
Full paths (Antigravity sees the library through `~/.gemini/config/skills.json`; open by path if only names show):
- `D:\mine\Agentics\Skills\skills\project-memory\SKILL.md` (notes, one fresh child per job, small jobs, hourly report)
- `D:\mine\Agentics\Skills\skills\game-dev\SKILL.md` (§3 "make it work first, polish later"; built for humans)
- `D:\mine\Agentics\Skills\skills\testing-and-verification\SKILL.md` (watch every run, resume from the failed step)
- `D:\mine\Agentics\Skills\skills\first-principles-solving\SKILL.md` (core problem, delete before you add, loops)
- `D:\mine\Agentics\Skills\skills\me\SKILL.md` (how to talk to the user)
Catalog of the rest: `D:\mine\Agentics\Skills\README.md`.

## 2. Read, in this order
1. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\CLAUDE.md` (same rules as `AGENTS.md`: the user's rules)
2. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\adopt\brainstorm_time_facts.md` (**where 3 days went and
   why: read this carefully, it is the list of traps to avoid**)
3. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\notes\adopt\adopt_result_C.md` (the C1 section: the walk now,
   the step-10 failure with pictures, the saved point 9, the retry command, the leads)
4. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\adopt\build_C2.md` (the job that was cancelled; it is
   the best description of what's left; its "make it work first" mode stands, its account / model lines don't)
5. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\adopt\adopt_spec.md` §6 (part C: the tower walk) and the
   design of the puzzle: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\handoff_watchtower.md` +
   `design\PUZZLE_CHANGES.md` (section "7. The coast watchtower")
6. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\TESTING_METHOD.md` (how walks run, resume, watching)
7. The mistake log: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\ROUGH_NOTES.md`, section "Assumed ->
   reality -> fix", the last ~15 entries
Background only if needed: `notes\handoff_watchtower_build.md` (LIVE STATUS stack), `notes\TODO.md` "Right now"
(ADOPTION JOB item), the result pages `..\adopt\notes\adopt\adopt_result_*.md`.

## 3. Where things stand
- **The goal:** the tower walk (18 steps; both players on foot + the keeper creature) passes end to end, then ONE
  clean recorded video of it for the user (`tools/record_walk.sh`). That's "the puzzle finished" for this trial.
- **Steps 1-9 pass** (fresh run `tower_20261204_171608_12344`, 2026-12-04 17:16). **Step 10 fails in every run since
  before 2026-12-02.** Steps 11-18 have never run.
- **Step 10's history at the same spot** (P2 carries a box, crouched, past the tower's base):
  box snags -> box pushed into P1 -> box hits a barrel -> box sweeps two loose shells. Each time the test got more
  realistic, the same tight corner failed a new way. **The Claude thread's lead (unproven):** the corner is too
  cramped for a carried box; a real player would struggle too. The user's own rule: "a cramped space gets bigger".
  C2's leads: (b) move P2's stand off the shells, (a) P2 stands up for the carry if the cover still hides a standing
  player.
- **Where the work lives:** the copy `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt` (branch `adopt`, head
  `810661f`). Everything built in the last two days (pathfinding for keeper + test players, the staged resume, the
  routed walk) is there, NOT in main. It has uncommitted edits from the cancelled C2 job
  (`FindingNaresh/scripts/dev/StageV2.gd`, `tools/live/make_tower.py`, plus line-ending-only noise): look at the diff,
  keep what helps, otherwise `git stash` them with a message. Don't throw work away without the user's OK.
- **Point 9** (the save at step 10's start) is saved in that run: retries can resume there (staged) instead of
  replaying steps 1-9 (~8 min each).
- **Open question from the user's side:** retiring 2 old patrol checks that can no longer fail (the referee's pick A =
  retire). Removing a check needs the user's OK: ask once in your first report, A / B.

## 4. The rules that matter most here
- **Make it work first, polish later.** Fix only what BLOCKS a step. No new test machinery, no proving checks, no
  review rounds unless you change game code (then one check that fails on the bug + a clean pass). Anything else that
  looks off: one line in `notes\POLISH.md` "Parked errors", move on.
- **One puzzle at a time:** run only tower scenes and the tower walk.
- **Watch every run** while it runs (every few seconds); off plan -> stop it, look at a picture, fix.
- **Resume from the failed step**, never from step 1 (point 9 exists).
- **A failed fix 2-3 times -> a test bench** (just that corner, the box and the player), the most obvious cause first.
- **Level changes:** moving loose props or making a cramped space bigger is allowed if it looks placed by a person
  (lived in, built for humans); take a before / after picture from where a player stands and show it in your next
  report. Anything that changes HOW the puzzle plays: build your pick, tell the user in one line ("my pick, say if you
  want the other"), keep going.
- **Know the cost before a run** (game minutes); track total game minutes with
  `python D:\mine\Agentics\T3_Code_Works\FindingNaresh\extras\referee\game_meter.py <adopt root> <log>` (log under
  `...\FindingNaresh\extras\referee\meter_neon_*.log`; read the script's header for its usage first).
- **Tests stay behind the user's windows**; stop games by exact process id; nothing on C:.
- **Merging into main / pushing / deleting: ask the user first.** Commit in `adopt` by file name.
- **Talk to the user:** plain words, no technical detail (no file / function / tool names), no emoji, choices as
  A / B with your pick in one marked block. **Hourly report** (3-5 bullets: past hour -> now -> next hour -> anything
  needed). Every update opens with the time left on the current task.
- **Notes current at every step:** keep this file's LIVE STATUS (below) up to date; lessons into `ROUGH_NOTES.md`
  (assumed -> reality -> fix -> habit) the moment they happen.
- **Score the trial honestly:** keep a running tally in LIVE STATUS: real time, game minutes, children used, times
  you asked Claude / GPT and whether it helped.

## 5. Done =
Steps 1-18 pass in one fresh run, one clean recorded video watched by you (frame grid), sent to the user with times
per step and what to judge. Then report: time and game minutes spent, what you changed (test vs game vs level), what's
parked, and what you'd do differently.

# LIVE STATUS (2026-12-04 ~18:20): handed to Neon; nothing running
- Next action: load skills, read §2, look at the step-10 pictures, decide the first small job, start it.
