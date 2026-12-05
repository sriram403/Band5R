# Plan task: resume for every walk of every puzzle, from its first run (a fresh Claude planner)

You are a fresh Claude PLANNER. You write a plan (a spec) only: no game code, no test code, no tool edits. A GPT model
reviews your spec next, then a fresh Claude builder builds it. Write for that builder.

## Read-only / do-not-touch
- Work in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev` (branch `g16`). Never edit anything in `...\main`.
- You write ONLY `dev\notes\resume_all\spec.md` (and commit it: `git add` that file by name, message ends with
  `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`). No push, no merge.
- Leave `dev\notes\tscale\*`, `dev\meter_held_build*.log`, `dev\nextprompt.txt`, `dev\notes\focus\`,
  `dev\notes\speed_research\held5*_proof\`, `dev\notes\speed_research\trial3_blind\` alone.
- Edit files only with Write / Edit (never Python through a shell heredoc, `cat >>`, `sed -i`).

## The user's goal (2026-12-02, their words)
"This slow part, every retry starting over from step 1, should not happen. We should build the resume thing for all
[walks], from the test start, always." Earlier the same day: "save the game every 2 to 3 min while play-testing, so
when we fail we can resume from the last save; if needed we reduce this time even further; resume without any issue
and generalized well." The core: **a failed walk of ANY puzzle never replays more than a short stretch, from that
walk's very first run, with no per-puzzle hand work after the puzzle is built.**

## What is true today (check each in the code; don't trust this list blindly)
- Walks save a point at every step start (every ~15-60 s). The exact restore `FindingNaresh/scripts/dev/ResumeV1.gd`
  knows only the ghat puzzle's own state (#6). A point counts only once QUALIFIED (2 SAME receipts, `tools/method/
  autoq.py`, 2 extra games per failure); engine-on / held-item / crouch points are refused.
- Puzzle #7's walk `tower` (`tools/live/tower.json`, `tools/live/make_tower.py`, helpers `tw_*` in `PlayTest.gd`) could
  never resume: the keeper, mist, beams, boxes, shells are not in a save point. ~10 retries over two builders each
  replayed from step 1 (~8 min to reach step 12). Its steps carry boxes and crouch a lot (so "held item / crouch
  refused" matters here). Evidence: `dev\notes\watchtower\job4_report.md`.
- `tools/method/restore_check.py <walk>` lists what a restore misses for a new puzzle (a diagnostic, not a receipt).
- The user also wants GPT live play (an AI that plays the game as a player, branch `livept`, not merged) to be usable
  later; it also starts from a saved moment, so the same per-puzzle saving serves it.

## Read, in order
1. `dev\CLAUDE.md` (the user's rules). Load skills by name: testing-and-verification, first-principles-solving,
   game-dev, project-memory.
2. `dev\notes\TESTING_METHOD.md` (the resume / save point / walk sections, v7 + v8).
3. `dev\notes\speed_research\resume_fix_design.md`, `resume_fix_result.md`, `autoq_spec.md`, `autoq_result.md`, and
   the GPT audits beside them only as far as they explain why a rule exists.
4. The code: `ResumeV1.gd`, `autoq.py`, `restore_check.py`, `tools/play_walk.sh`, `tools/record_walk.sh`,
   `tools/live.py` (the resume / from-point parts), `FindingNaresh/scripts/world/CoastWatch.gd` and `Ghat.gd` (what
   puzzle state looks like), `Creature.gd` (what a creature's mind holds).
5. `dev\notes\ROUGH_NOTES.md` "Assumed -> reality -> fix": every entry about resume, restore, save points, autoq.

## What the spec must answer (plain words first, then the exact how for the builder)
1. **Each puzzle declares its own saved pieces** (one standard list per puzzle, so the restore needs no per-puzzle
   code): what goes in it (creatures' minds and goals, timers as ages, moving props, puzzle flags), and how the build
   of a NEW puzzle is forced to fill it (a check that fails when a puzzle's live state is not in its list).
2. **Held items, crouch, engine on:** can these points be restored exactly now? If yes, how; if a kind stays refused,
   the nearest usable earlier point and what it costs on the tower walk.
3. **Qualification:** is "2 SAME receipts before a point counts" still needed when every puzzle passes a build-time
   save-and-load check? Measure or reason from the evidence; give the cheapest rule that still never lets a resume
   test a different game than a fresh run.
4. **How often to save:** the user suggested every 2-3 min or less. Compare step-start saves vs timed saves (a timed
   save can land mid-carry / mid-jump) and pick, with the reason.
5. **"Near enough" resume for fixing** (the user's "load around where we were"): worth having for fix loops only,
   never for proofs or the video? Say yes / no with the reason.
6. **Default on, from the first run:** a new walk resumes from its failed step with no hand step; the tools refuse a
   walk of a puzzle whose list fails the save-and-load check (with the reason printed).
7. **The test plan:** each piece's check, planted bugs (e.g. a puzzle piece left out of the list; a timer saved as a
   time instead of an age) each PROVED failing planted and passing clean; the ghat walk must still resume as before
   (no regression); the tower walk must resume at steps 9-12 (the boxes and crouching ones).
8. **Cost:** estimate from the test list (checks x plants x runs, game minutes and builder hours), not from the
   features. Give a LEAN version (what the tower walk + the ghat need now) and the FULL version, each with its cost.

You may run the game to MEASURE (e.g. `python tools/method/restore_check.py tower`), at most ~10 game minutes, one
game at a time, watching it every few seconds. Note every "assumed -> reality" slip in `dev\notes\ROUGH_NOTES.md`.

## Budget and report
About 1 hour. Your last message: the spec's path and commit, the LEAN vs FULL cost, the 3 riskiest parts, and what you
measured vs assumed. Short and plain.
