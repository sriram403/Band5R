# The testing journey, in plain words (written 2026-11-27 for the user's "where are we" + the usage brainstorm)

## 1. Where it started, and each version since
| When | Version | What it did | Why the next one came |
|---|---|---|---|
| 2026-10 | v1 scripted walks, judged at the end | a robot plays the steps; read the result after | a dead run kept going for minutes |
| 2026-10 | v2 fail fast | stop at the first failure | every fix restarted from step 1 |
| 2026-10 | v3 live, one command at a time | found many real bugs | the model checked every step: the game sat idle while it thought |
| 2026-10 | v4 the watched run | the script plays on; a watcher checks each step in parallel; stop only on a failure | still slow to prove complex play |
| 11-05/06 | test-method research (Claude + GPT) | a frozen list of required checks, one verdict per run (PASS / FAIL / INCOMPLETE / STALLED / TEST), planted bugs that each check must catch (`core/Plant.gd`) | 124 checks, 27 planted bugs; but slow |
| 11-10..17 | speed research | fast mode where it matches normal speed, two games at once, fail-closed judges | ~1.9x faster, but did NOT pass its own bar (3 / 7 real holes found) |
| 11-17 | resume v1 | a walk resumes from a qualified save point exactly (bit-exact restore) | points had to be qualified by hand |
| 11-24 | auto-qualify | a failed walk qualifies the nearest save point itself and resumes / repairs from it | (in main) |
| 11-25 | step-9 hang fix | a real game bug (the creature never gave up) found + fixed + planted check | (in main) |
| 11-25 | GPT as a script tester (trial 1) | GPT ran the scripted tests blind and got every number right | (notes in main) |
| 11-25 | live play + trial 2 | an AI plays from a saved moment like a person (pictures + keys, paused between moves), a sealed bug | 4 / 4 right, but the scene was described to the players |
| 11-27 | trial 3 | blind by construction, 10 sessions, 2 bugs, a blind classifier | below |

## 2. What works today, in `main` (the "fully functioning" one)
- **Walks with real inputs** (`tools/play_walk.sh`, `tools/record_walk.sh` for the video): resume from the last failed
  step by default; a failed walk auto-qualifies the nearest save point and repairs from there.
- **The ghat suite** (`tools/method_run.sh ghat`): the frozen checks + one verdict per run; **27 planted-bug proofs**
  (`tools/method/prove_ghat.py`), each check seen failing on its bug.
- **Two games at once** (lane b), a CPU sampler, a game-time meter, the step-9 fix with its own check.
- **Guards** that stop known slips (heredoc patch writes, handing a build over without the other model's audit).
- Method doc: `notes/TESTING_METHOD.md` v7.

## 3. Not in main yet
- **Live play** (branch `livept` in `dev`): the launcher, player-only commands, sealed bugs, private folders.
  Round 4 (7 fixes, each with a control) is committed (`40f6e8c`); left: one watched run, the old suites re-run, the
  report, then a GPT re-audit before a merge. The GPT work account is OUT OF CREDITS.
- **Trial 3's result** (`dev/notes/speed_research/trial3_result.md`): scored, NOT yet audited by GPT (same credits).

## 4. What trial 3 found (provisional until audited)
- Claude caught the subtle new bug (fuel still dripping, 6 px in 45 s) at 18 s; GPT saw the gauges were wrong but named
  the wrong one. Each had 1 false alarm on a clean twin. GPT found 3 REAL game bugs nobody planted (prompts cut off at the
  split screen, "press E" shown to the gamepad player, the starter message cut off).
- The "creature stuck" bug didn't show: both planted players got out of the van, which changed its path. Trial 2's 4 / 4
  relied on describing the scene to the players.
- Real time doesn't work: both models missed ~1 s breath prompts (seconds per look).
- Can't, today: hear sounds, see motion (stills only), know what SHOULD happen without being told, feel.
- Only 1 of 3 planned bugs could even be calibrated; a tool bug (a held item lost on restore) blocked the third.

## 5. The cost (why the user asked to stop)
Since 2026-11-05 nearly every thread has been test tooling: two-model plans, cross-audits, re-audits (livept alone had
4 audit rounds: 9 -> 5 -> 4 findings -> round 4), blind trials with many child sessions. Each audit round finds a
smaller
hole in the same place. Today alone: ~70 game-process minutes, 10 player children, 1 calibration builder, 1 round-4
builder, 1 classifier, 3 GPT audits; the Claude 5-hour limit was hit and the GPT workspace ran out of credits.

## 6. Open questions for the user
1. GPT credits: refill the work account (GPT audits trial 3 + round 4), or skip GPT audits for test tooling?
2. Live play: merge `livept` as is after its last watched run (no more audit rounds), or park it?
3. How much testing is "enough" before going back to game dev (the user's goal)?
4. The creature-search speed-up (hearing on the game clock): still wanted, or later?
5. The 3 real UI bugs trial 3 found: fix them first thing in game dev?
