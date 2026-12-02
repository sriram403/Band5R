# Task: PLAN test H1 "heard behind cover", Godot 4.7 vs Unreal 5.8 (planner, a fresh Claude child)

## Read-only / do-not-touch (read this first)
- You WRITE ONE FILE: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\engine_trial\round2\h1_spec.md`, then
  commit it in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev` (`git add` it by name only; other uncommitted files
  there are not yours; message ends with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`).
- Build nothing, run no game or editor, install nothing, start no other agent. Read code, notes and docs only.
- The trial folders are read-only for you: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\engine_trial\` (own git, on
  `master`; the branches `edit_godot` / `edit_ue` are evidence: never switch to or change them) and
  `Z:\FindingNaresh_engine_trial\ue_yard\` (own git, `master`). Do not read `engine_trial\edit\` (the referee's).
- Python heredocs and `sed -i` are blocked: use Edit / Write.
- Skills to load first, by name: game-dev, testing-and-verification, first-principles-solving, unreal-vfx,
  two-model-research, project-memory.
- Do NOT design the secret diagnosis fault (below): the referee (main thread) writes it later and keeps it from the
  builders and the diagnosers. Only design HOW the diagnosis is run, timed and scored.

## Why (the user, 2026-12-02 ~8:55 PM; Claude + GPT agreed in brainstorm round 3)
The engine trial picked Godot, but it tested movement only, no AI brains. The user asks where Unreal is really
stronger for building AND testing accuracy. Both models agreed Unreal's one plausible edge is its ready-made AI kit
(hearing with a location, behaviour / state trees, spot scoring, ladder links) and its AI recorders (maybe faster to
find a cause; unproven). So: the smallest test of exactly that. The user said: this is FOR THE TEST ONLY, never for
the game. Read first: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\brainstorm\2026-12-02_round3.md` and
`..._round3_gpt.md` (THE agreed shape: GPT's P5 and scoring paragraph are binding). Then the trial's
`D:\mine\Agentics\T3_Code_Works\FindingNaresh\engine_trial\report\report.md`, the old spec
`D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\engine_trial\spec.md` (its REVIEW AMENDMENTS at the end), the
yards' `HANDOVER.md` files (`engine_trial\godot_yard\HANDOVER.md`, the UE one under `Z:\FindingNaresh_engine_trial\`),
and the judge tools in `engine_trial\` (reuse them: judge, live watcher, plant prover, launchers, focus guard).

## The agreed shape (the spec makes it concrete)
1. **One question:** P1 makes a sound and slips behind cover. Does the keeper go to where the sound was and search
   there (and NOT react to a sound out of its hearing range)? Same yard as the trial, a small edit in each existing
   yard on a NEW branch from `master` (e.g. `h1_godot`, `h1_ue`). No hut, ladder, random bot, new gate.
2. **Each engine its normal way:** Unreal uses its own hearing (noise events with a location and range) and its
   choice of behaviour tree or state tree (the builder says which and why; C++ or editor scripting, say how the
   assets get made); Godot its normal way (hand-written, built-in navigation). Same numbers in both: hearing range,
   search time / spots, speeds, from one small table you write (take the game's hearing radii as a guide:
   `main\FindingNaresh\scripts\creatures\Hearing.gd`).
3. **Real inputs stay:** the bot moves P1 with the yards' existing input path (Godot raw device events, UE the game
   viewport with real device ids); NOT UE's test action-injection helper (it skips key binding + device routing).
4. **Cases (you design them, few and sharp):** at least a near sound (in range: it goes there and searches the cover
   near it), a far sound (out of range: it must not react), and a rule GPT added: after the search it chases P1's
   CURRENT spot only on a new sight or sound. Observable pass conditions only (positions / events the judge reads).
   Each case gets one planted bug its check must FAIL on (the builder writes these switches; the method's PROVED).
5. **Blind diagnosis (the "faster to find why" claim):** after both builds, the referee plants ONE secret
   equivalent fault ("wrong hearing range" kind) in each yard, unnamed, as a plain code / setting change. A FRESH
   child per engine (never a builder) gets only: the failing run, the yard, its engine's normal tools and source.
   Clock stops at a correct CAUSE WITH EVIDENCE. Equal access; the edit diff and plant name hidden. Say how the UE
   diagnoser may open the AI recorders (Visual Logger / Rewind Debugger) without a human, and count that time.
6. **Caps (spending limits, not forecasts):** 30 builder min per yard INCLUDING setup and retries; 15 min per
   engine for the diagnosis; scoring rules frozen in the spec BEFORE any clock starts. Unfinished = INCONCLUSIVE.
   UE first or Godot first: pick and say why (the last trial did UE first, Godot edit first).
7. **Scoring, each kept apart (no single total):** builder minutes to a recorded pass; cases PROVED; planted fault
   exposed by the judge (equal credit if both); diagnosis minutes to a correct cause. Reopen the big engine question
   only if UE shows a player-visible behaviour Godot misses or a verified cause found much sooner; say what "much"
   is, before the clocks. A tie or timeout: Godot stays.
8. Rules from the trial that still hold: games behind the user's windows (the focus guard), watched every few
   seconds, nothing on C:, one Claude child at a time, children on the work Claude account (Opus 5.5 high, fast mode
   off), GPT Astra 6.2 high reviews results (builds and runs nothing).

## What the spec must give
- The small numbers table; the yard edit per engine (where the sound comes from, which cover, where the keeper
  starts); a top-down text sketch of the cases.
- Per case: steps, the bot's real inputs, the pass condition, the planted bug, the picture to take.
- The builder jobs (one fresh child per engine; task file shape: job, absolute paths, rules, cap, report shape) and
  the diagnosis jobs (one fresh child per engine; what it gets, what it must not see, how it reports a cause).
- The frozen scoring rules and the "much sooner" line.
- Risks that could waste the caps (UE asset making, ~30 s game start per UE run, hearing setup) and a stop rule each.
- What H1 can NOT tell us (say it plainly), and the larger follow-up (the hut heist as a test scene in both, only if
  H1 shows a UE win) in two lines, not designed.

## Report (your last message, short)
The spec path, the commit, the cost check against the caps, anything that makes the test unfair or doubtful.
Budget: about 30 minutes.
