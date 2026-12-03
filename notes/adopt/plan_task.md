# Task: PLAN the adoption of pathfinding + staged resume (planner, a fresh Claude child)

Written by the main thread (referee), 2026-12-03. You are a fresh Claude Opus 5.5 (high), work account. You write a
SPEC only. One job, then stop.

## 0. Read-only / do-not-touch (read this first)
- You WRITE ONE FILE: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\adopt\adopt_spec.md`, then commit it
  in `main` (`git add` that file BY NAME, read `git diff --cached --stat` first; message ends with
  `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`). No push (the referee pushes), no merge, no other branch.
- Build nothing, change no game / test / tool code, run no game. Start no other agent.
- `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev` (branch `g16`) has uncommitted meter / tscale logs from another
  thread: read code there, change nothing. `nav1` and `rs2` are the idea tests' own copies: read only.
- Python heredocs, `cat >>` and `sed -i` are blocked or break: use the Write / Edit tools.
- Do not read `D:\mine\Agentics\T3_Code_Works\FindingNaresh\extras\`, `...\engine_trial\`, `...\diag_h1\`.
- Skills to load FIRST, by name (the Skill tool): game-dev, testing-and-verification, first-principles-solving,
  project-memory.

## 1. Why this exists (the user's decisions)
The co-op game (Godot 4.7; the tower puzzle #7 is being built on branch `g16`, in `...\FindingNaresh\dev`) has test
"walks": a script plays a puzzle step by step with real inputs. Two idea tests ran in their own copies and were
reviewed by GPT Astra 6.2 and a fresh Claude auditor. **The user said A to adopting BOTH for real (2026-12-03):**
1. **Godot pathfinding** (a navigation map baked round the obstacles) for the walk bot (the test's player-walking
   helper) AND the tower keeper (the creature `TowerCreature`). Copy `...\nav1`, branch `nav1`.
2. **Staged resume, "load still, then trigger"**: a failed walk retries from the failed step's saved start, staged at
   rest, then the step triggers its own action; for the start kinds shown (a held item, crouched players, the keeper on
   its round; refusals for a moving van / an open map). Copy `...\rs2`, branch `rs2`. The fresh run stays the proof.

What the reviews asked to fix before real use (your job is to plan exactly these, plus what they need):
- **Pathfinding:** (a) a tower shell sits INSIDE the chimney block (a level bug: the bot's stand is inside the map's
  margin); (b) the bake misses every scatter-tree trunk (colliders are shapes on tile bodies at the world origin, the
  bake keeps only bodies whose origin is near the patch); (c) clearance: "arrived with contact" is a FAILURE, with
  where each contact happened logged; (d) keeper nav on in the game with its own check + plant `keeper_no_nav`, and a
  chase where P2 MOVES (only a standing P2 at one angle was tested); (e) the "walk the last bit straight" rule the
  bench needed must go with it; (f) the bench's own engine errors (query before the map is ready, leaked map / region
  at exit); (g) a stealth line: a route that is exposed leaves "seen or not" unresolved, say so.
- **Staged resume fix-ups:** (1) a worn-box start, never executed once: one more step on the short bench walk ("P2
  takes a box and gets under it") gives a real point; (2) the compare tool ignores the walk-total line and compares the
  event log per step (a phantom event from the test logger's own restart must not show); (3) the stop script missed a
  game three times (a game exe name it doesn't match; "lane busy" must end the watcher with a fixed last line); (5)
  fresh runs keep their fail picture + the game-log lines that prove the failure IN THE RUN FOLDER (today one
  overwritten picture path, and the game log rotates). Also from the reviews: a stage record missing its refusal list
  must be refused, not read as empty; CPU load beside every timing.
- **Fix-up (4) is DONE:** "a FAIL ends a walk's waiting step" is in `main` (commit `88f5394`, check `v8fix/until_fail`
  PROVED). The builder's branch needs that code too (from `g16` it doesn't have it).
- **Then the tower walk with both:** step 10's held box snags at B1's end and is dropped (the game's designed drop: a
  walk-route item); "fails at step 10 every time" rests on ONE fresh run (an earlier take got past step 10). Steps 11
  (worn box) and 12 (P1 at the chimney, the keeper near) were never reached by the staged resume.

## 2. Read, in order
1. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\CLAUDE.md` (the user's rules; note: gates, one child per job,
   the change ledger, bug fixes pushed as solved, the check list grows with a plant per issue).
2. The two result pages: `...\nav1\notes\idea_tests\nav_result.md`, `...\rs2\notes\idea_tests\resume_result.md`.
3. The four reviews in `...\dev\notes\idea_tests\`: `nav_result_review_gpt.md`, `nav_result_audit.md`,
   `resume_result_review_gpt.md`, `resume_result_audit.md`.
4. The code that matters: `nav1` `FindingNaresh/scripts/dev/NavBench.gd` + the `Creature.gd` diff (`git diff
   g16..nav1`); `rs2` `scripts/dev/StageV2.gd`, the `LiveControl.gd` diff, `tools/method/stage_bench.py`,
   `stagesel.py`, `tools/live.py` diff; `g16`'s `scripts/world/LevelScatter.gd` (tree colliders), the tower
   (`CoastWatch.gd`, the tower walk `tools/live/make_tower.py`), `PlayTest.gd` `walk_to`, `LiveControl.gd` 404-421;
   `tools/method/stop_lane.sh`, `tools/play_walk.sh`.
5. `...\dev\notes\watchtower\job4_report.md` (the tower walk's history) and `...\main\notes\TESTING_METHOD.md`.
6. The mistake log at the end of `...\main\notes\ROUGH_NOTES.md` (last ~25 entries). One that bites planners: quote
   the WHOLE chain's cost (plan, review, setup, build, checks, reviews, report), not only the builder's.

## 3. What the spec must give
1. **Question every requirement first** (who asked, why): e.g. does the walk bot need nav world-wide or only at the
   puzzles that have tight spots? Does any creature besides the tower keeper need it now (the user asked for the
   keeper only)? Say what you cut and why.
2. **The parts, in build order**, each with: what changes, game code vs test code (file by file), what it could
   break, its checks (each with a planted bug that must make it FAIL, the clean run that must PASS), its cost. Parts:
   A pathfinding (a-g above), B staged resume + fix-ups 1, 2, 3, 5 (+ the two review extras), C the tower walk with
   both (including a SECOND fresh tower run before believing "fails at step 10 every time", and how steps 11 and 12
   get reached).
3. **The role view (game-dev §1.2, gate 2)** for the parts that change the GAME (the shell fix, the keeper's
   pathfinding, anything a player would notice): one section per job title (game designer, level designer, gameplay /
   AI programmer, tester, ...), each with what we'll do (2-4 plain bullets), questions with your pick and a few-word
   reason, how it's tested. Test-tool-only parts need no role view: say so.
4. **The copy:** one new worktree for the builder (suggest the name, branch from `g16`), how `nav1`, `rs2` and main's
   `88f5394` code get into it (merge / cherry-pick, expected conflicts), nothing merges into `g16` or `main` without
   the user's look (a pure test-tool bug fix may go to `main` on its own, by the push rule: name any).
5. **Cost per part** in builder hours and game minutes (1x), plus the whole chain; a lean core if the full set is big;
   checkpoints and a hard cap; what is NOT done.
6. **The result page's template** (lessons from idea test 1): per part "works? Y / N / UNRESOLVED", "arrived with
   contact" apart from "arrived", stealth resolved / unresolved, speed only with matched end points (else "not
   comparable"), CPU load beside timings, every picture named and looked at.
7. **Doubts before a single run**, honestly; and anything only the user can decide, as A / B with your pick.

## 4. Report (your last message, short)
The spec path, the commit, the cost per part (full and lean, the whole chain), and the doubts. Budget: about 45 min.
