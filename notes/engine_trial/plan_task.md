# Task: PLAN the engine trial, Godot 4.7 vs Unreal 5.8 (planner, a fresh Claude child)

## Read-only / do-not-touch (read this first)
- You WRITE ONE FILE: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\engine_trial\spec.md`, then commit it in
  `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev` (`git add` it by name only; other uncommitted files there are not
  yours; message ends with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`).
- Build nothing, run no game or editor, install nothing, start no other agent. Read code, notes and docs only.
- Python heredocs and `sed -i` are blocked: use Edit / Write.
- Skills to load first, by name: game-dev, testing-and-verification, first-principles-solving, unreal-vfx (how an AI
  drives the UE editor: MCP server, editor Python, capture quirks), project-memory.
- Do NOT design the "unseen edit" (point 3 below): the referee (main thread) writes it later and keeps it from the
  builders. Only design HOW it is run and timed.

## Why (the user, 2026-12-02; Claude + GPT agreed in two brainstorm rounds)
"We first need to test whether Godot or UE5, that's high priority." Moving the project is a one-time cost and is NOT
a factor: judge on merit. What hurt us: test bots and the creature move with no engine pathfinding and get stuck
(the watchtower chimney); resuming a test mid-walk needed endless custom restore code. Read:
`D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\brainstorm\2026-12-02_round1.md`, `..._round1_gpt.md`,
`..._round2.md`, `..._round2_gpt.md` (THE agreed shape: follow it), and the Godot-only pathfinding spec + its review
for measurements and pitfalls: `dev\notes\idea_tests\nav_spec.md`, `nav_review_gpt.md`.
Facts: UE 5.8.3 at `Z:\app\UE5\UE_5.8`; the game is Godot 4.7 (`dev\FindingNaresh`), two-player split screen
(one keyboard, or keyboard + pad).

## The agreed shape (from round 2; the spec makes it concrete)
1. **The same yard in both engines from ONE dimensioned table** (no shared importer): sloped ground, a chimney
   block, a hut, a few boxes, two openings / routes, cover spots; matching collision sizes, slopes, speeds, sight
   lines, controller inputs, starting poses. Body sizes from the game: player radius 0.34 m, height 1.72 m (crouched
   1.05 m); keeper radius 0.30 m, height 2.6 m, chase 7 m/s, catch 1.5 m (see the review for file + line). Each
   builder may tune its engine normally, same time allowance. Fresh minimal project in each engine (capsule players
   + a keeper with sight; no game code reused): say what the game's existing code would add on the Godot side.
2. **Three cases that separate the engines** (open ground folded into setup):
   - C1 cover + chase: P1 bot gets round the chimney through cover while the keeper turns (waits when it would be
     seen, arrives unseen; vary the keeper's starting gaze, ~3 runs), then the keeper is lured round the same corner
     and must catch without sticking. Both engines may use the same sight information; say how each decides WHEN to
     step into view (UE: runtime route costs; Godot: region costs / own code).
   - C2 a moved box: after the map exists, a box is moved across the preferred route; the bot takes the other
     opening (no stale map, no shoving into the box).
   - C3 "load still, then trigger": restart at a step start with P2 holding the map, both views still, then release
     the keeper's turn once; the map still works in P2's hands. Each engine's own save system (UE: chosen data is
     normal there too).
   - Deferred: random pairs, ladder, crowd avoidance, the isolated no-path test (name them as untested).
3. **The unseen edit (the future-build-speed measure):** once each yard works, a FRESH builder gets the same small
   puzzle change it has never seen (the referee writes it), and is timed from receiving it to a recorded pass after
   reopening the project; swap which engine goes first; record retries, manual help, and three warm edit-to-replay
   times. A broken version of the change must make its check fail.
4. **Co-op basics in both:** two views (split screen) and both control sets (keyboard + keyboard, keyboard + pad)
   working together; frame times + memory at equal resolution on this PC; two instances at once, running BEHIND the
   user's windows without taking the keyboard (the project rule). A headless pass can't prove the pictures.
5. **Caps (GPT's, agreed):** 2 builder h per engine for yard + C1-C3 + co-op basics, 30 min per engine for the
   unseen edit, 1 h shared for reruns and judging: ~6 h. UE first (the unknown), but the Godot time is reserved even
   if UE overruns. Setup time recorded apart from later edits. Unfinished = UNTESTED, never guessed.
6. **Decision rule:** prefer the engine that delivers the required co-op behaviour AND the shorter repeatable
   puzzle-edit cycle. If a case is unfinished or timings overlap, name the one remaining test that could change the
   pick. Later, if one engine leads: one representative tower corner in it + the user judges the van's braking and
   turning on a slope (vehicle feel is NOT settled by the yard). Licence note for the report: Godot MIT; UE 5 %
   royalty above US$1M lifetime revenue.

## What the spec must give
- The yard table (every object: size, position, rotation, collision), the cover spots, the routes, the keeper's
  round and sight cone; a top-down sketch in text.
- Per engine: where the project lives (on D:, inside `D:\mine\Agentics\T3_Code_Works\FindingNaresh\`, e.g.
  `engine_trial\ue_yard` and `engine_trial\godot_yard`; NOTHING on C: : UE's caches / derived data must be pointed to
  D: too: say how), how the builder drives it (UE: MCP server + editor Python per the `unreal-vfx` skill; whether C++
  or Blueprints, and why), how the bot sends REAL inputs (no position setting), how each case is run, watched (every
  few seconds) and judged (pass / fail / untested, a picture per case), how the test can FAIL (one planted failure per
  case).
- The builder jobs: one fresh Claude child per job (UE yard, Godot yard, UE edit, Godot edit), each with its cap and
  report shape; GPT reviews the results (it builds and runs nothing).
- The report the user gets: one row per case per engine (works / doesn't / untested + picture), the edit timings,
  the co-op basics, frame times, and the decision rule applied, in plain words.
- Risks that could waste the budget (UE editor setup / plugins / the MCP server; a minimized editor stops the
  viewport; compile times) and the stop rule for each.

## Report (your last message, short)
The spec path, the commit, the cost check against the caps, and anything that makes the trial unfair or doubtful.
Budget: about 45 minutes.
