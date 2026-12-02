# Task: PLAN idea test 2, resume "load still, then trigger" (planner, a fresh Claude child)

Written by the main thread (referee), 2026-12-02. You are a fresh Claude Opus 5.5 (high). You write a SPEC only.

## 0. Read-only / do-not-touch (read this first)
- You WRITE ONE FILE: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\idea_tests\resume_spec.md`, then
  commit it in `dev` (`git add` that file BY NAME, read `git diff --cached --stat` first; message ends with
  `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`). No push, no merge, no other branch.
- Build nothing, change no game / test / tool code, run no game. Start no other agent.
- Leave alone in `dev`: `notes\tscale\*`, `meter_held_build*.log`, `nextprompt.txt`, `notes\focus\`,
  `notes\speed_research\held5*_proof\`, `notes\speed_research\trial3_blind\` (another thread's files).
- Python heredocs, `cat >>` and `sed -i` are blocked or break: use the Write / Edit tools.
- Do not read `D:\mine\Agentics\T3_Code_Works\FindingNaresh\extras\`, `...\engine_trial\`, `...\diag_h1\`.
- Skills to load FIRST, by name (the Skill tool): game-dev, testing-and-verification, first-principles-solving,
  project-memory.

## 1. Why this exists (the user's decisions, 2026-12-02)
The co-op game (Godot 4.7, `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\FindingNaresh`, branch `g16`) has test
"walks": a script plays a puzzle step by step with real inputs. A failed walk at the tower puzzle (#7) replayed from
step 1 every time (~10 retries, ~7 min each to get back to step 12), because today's exact restore only knows the
ghat puzzle (#6) and refuses held items, crouch and engine-on.
- **D1 (the user):** drop "a resumed step must match a fresh run exactly". Resume is for FIXING speed only; the proof
  is the final fresh clean run (the video run).
- **D2 (the user's design): "load still, then trigger".** Save at each step start; on load put everything back AT
  REST (speeds zero, held items in hands, poses), a short still pause, then the step starts and triggers its own
  action. Steps that need momentum from the step before resume one step earlier.
- **GPT's change (agreed by both models):** do NOT promise to copy every variable generically (today's restore had to
  special-case object references, player-keyed timers, hearing, creature children built at run time). Instead
  **stage the step's start directly** (players placed, the item attached to its holder and usable, the creature ready),
  no walking into place during the pause. A start that needs something the setup can't rebuild cheaply -> start a step
  earlier and play it. The "1.5-2 builder h" estimate is premature: price it from the code.
- **D4 (the user): an IDEA TEST first.** Prove it on a few made-up scenarios (varied, some hard) with a per-scenario
  report; only after the user's OK does it go into real use.
- Idea test 1 (Godot pathfinding) has just run in its own copy `...\FindingNaresh\nav1`: read
  `...\nav1\notes\idea_tests\nav_result.md` only for the bench pattern that worked (a jump + declared setup, ~31 s
  from an edit to the first input).
- Notes behind this: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\brainstorm\2026-12-02_round1.md` and
  `..._round1_gpt.md` (point 4), `main\notes\TODO.md` "Right now" (the D1-D4 item).

## 2. Read, in order
1. `...\dev\CLAUDE.md` (the user's rules).
2. `...\main\notes\TESTING_METHOD.md` (save points, resume, walks) and `...\main\CLAUDE.md` "Resume v1" lines.
3. The code: `scripts/dev/ResumeV1.gd` (what it saves and why each special case exists), the save-point taking in the
   walk runner (`tools/play_walk.sh`, `tools/live.py`, `scripts/dev/LiveControl.gd`), `tools/method/autoq.py` and
   `restore_check.py` only for what can be reused, `scripts/world/CoastWatch.gd` (the tower's state) and the ghat's.
4. The tower walk: `tools/live/make_tower.py` / `tower.json`, `...\dev\notes\watchtower\job4_report.md`.
5. The mistake log at the end of `...\main\notes\ROUGH_NOTES.md` (last ~25 entries).

## 3. What the spec must give (lean: a trial, not a product)
1. **The mechanism:** what a save point holds now and what "stage the start" needs per step (who stands where, what is
   held, crouched or not, the creature's state, the puzzle's own state); how the step's own action is released after
   the still pause; when it falls back to "start one step earlier". Name what is generic and what each puzzle must
   declare (aim: a short per-puzzle list, never hand code per step).
2. **The scenarios (4-6), each: what it tries, what should happen, the measure, the picture.** Must include:
   - the tower walk's step 12 start (P1 crouched beside the chimney, P2 nearby, keeper on its round): the case that
     cost the most;
   - a step that starts with an item held (a tower box carried, or the ghat's held pot);
   - a step whose start has momentum (a moving van or a running creature) -> it must resume one step earlier, and say so;
   - a step on the ghat (the puzzle today's restore already knows) to compare against the old resume;
   - one MUST-REFUSE case (a start it can't stage cheaply) that reports "start earlier" instead of a broken start;
   - one random / hard pick of your own.
3. **The measure the user cares about:** per scenario, does the resumed step PLAY THE SAME WAY a fresh run's step plays
   (same outcome: the action happens, the check passes or fails the same), not "bit-exact"; the seconds from a failure
   to the retry's first input vs today's replay-from-step-1; and every staged start's picture looked at.
   **The result page's template must carry (lesson from idea test 1's reviews):** per scenario "same outcome as the
   fresh run? Y / N"; "what the old failure really cost, resolved / unresolved"; a speed line only with matched end
   points, else "not comparable"; every check reads contact / side effects, not only "it got there".
4. **The proof it can fail:** at least one planted mistake in staging (e.g. the item not attached, the creature left
   mid-turn) that a scenario's check must catch.
5. **Game code vs test code**, where it lives; its own copy + branch from `g16` (e.g. `...\FindingNaresh\rs2`, branch
   `rs2`), nothing merges before the user's OK.
6. **Cost per part** (builder hours, game minutes; 1x speed), a lean core if the full set is big, and what is NOT done.
7. **Doubts before a single run**, honestly.

## 4. Report (your last message, short)
The spec path, the commit, the cost (full and lean), and anything that makes the idea doubtful before a single run.
Budget: about 45 minutes.
