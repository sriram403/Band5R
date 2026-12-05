# Task: PLAN idea test 1, the engine's own pathfinding (planner, a fresh Claude child)

## Read-only / do-not-touch (read this first)
- You WRITE ONE FILE: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\idea_tests\nav_spec.md`, then commit it
  in `dev` (`git add` it by name; commit message ends with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`).
- Build nothing, change no game or test code, run no game (reading code and notes is the job). Start no other agent.
- Python heredocs and `sed -i` are blocked: use the Edit / Write tools.
- Skills to load first, by name: game-dev, testing-and-verification, first-principles-solving, project-memory.

## Why this exists (the user's brainstorm, 2026-12-02; both models agreed)
The co-op game (Godot 4.7, folder `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\FindingNaresh`, branch `g16`)
uses NO engine pathfinding: no NavigationRegion3D / NavigationAgent3D / NavigationServer3D anywhere. The test walks
move players straight to hand-picked goals (`goal_set` in `scripts/dev/PlayTest.gd`), and creatures steer by their
own code. Result at the watchtower puzzle (#7): the walk's step 12 walks into the chimney, side-steps into the open
and gets caught; the keeper creature gets stuck on the same chimney (`dev/notes/watchtower/job4_report.md`; picture
`shots_job4/take2_step12_keeper_stuck_chimney.png` under dev notes). The user: "with a navmesh like UE has we wouldn't
have this issue; a bot could traverse this without getting stuck; we are doing something wrong".
**Decision:** before touching the real walk, an IDEA TEST: prove on a few made-up scenarios whether Godot's built-in
pathfinding gives us a test bot (and a keeper) that gets from A to B without sticking. The user sees a per-scenario
report and decides; only then does it go into real use. If a specific Godot limit survives the test, the same case is
tried in UE5 (the cost of moving engines is NOT a factor, the user said: judge on merit).
Notes with the decisions: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\brainstorm\2026-12-02_round1.md`
and `..._round1_gpt.md` (read both), `main\notes\TODO.md` "Right now" top item.

## What the spec must give (keep it lean: a trial, not a product)
1. **The bench:** where the scenarios run. GPT's advice (agreed): a local start beside the REAL tower chimney, not the
   whole walk from step 1. Say how it is reached in seconds (dev-menu jump / a bench scene / a save) and what is baked
   (which ground, agent radius / height / max slope / step height to fit the player and the keeper).
2. **The bot:** how a test player follows a path with REAL inputs (stick / keys toward the next path point, never a
   teleport or a position set), how it notices it isn't getting closer, and how it uses links for climbs / jumps
   (a ladder or a jump needs a real climb / jump input).
3. **The scenarios** (4-8, each: what it tries, what should happen, the measure, the picture to take):
   - S1 plain: open ground, e.g. van lay-by to the tower door.
   - S2 the hard case: the step-12 leg past the chimney.
   - S3 random: ~10 seeded random start / end pairs on walkable ground around the tower; count arrivals, stuck, time.
   - S4 the keeper lured round the same chimney corner (tested on its own: a working player route could hide it).
   - S5 a moving creature in the way: the bot goes round or waits, never walks into it.
   - S6 cover: the keeper's view as "costly ground" picks the hidden route, BUT a fixed cost can't tell WHEN to go:
     a simple wait-for-cover rule (go when the keeper looks away). GPT's point.
   - S7 a climb or jump through a link (stacked boxes / ladder at the tower, if the puzzle has one).
   - S8 must FAIL / refuse: a target with no route; the bot says "no path" fast instead of pushing into a wall.
4. **The measure the user cares about:** per scenario arrived yes / no, time, stuck events, a picture; plus "minutes
   from a route change to seeing the player try it again" (today: ~8 min to get back to step 12).
5. **What is game code vs test code:** the keeper's pathing is a GAME change (it needs its own check + a planted
   bug later if adopted); the bot is test code. Keep the trial on its own branch from `g16`; nothing merges before the
   user's OK.
6. **Cost:** builder hours and game minutes, per part. Run at 1x unless the project's speed rules allow 2x for it.
7. **What we will NOT do in this trial** (the real tower walk, the video, resume work, other puzzles).

## Facts to check in the code before writing (say what you found, with file + line)
- How the walk bot drives a player now (`goal_set`, the goal loop, how inputs are sent).
- How the keeper (watchtower creature) moves and why it can stick (its steering, obstacle handling).
- How the tower area is built (static bodies, the chimney block, ladders / boxes), so the bake will see it.
- `notes/TESTING_METHOD.md` (in main) for the rules a trial must keep (watched runs, two games at once, budgets).

## Report (your last message, short)
The spec path, the commit, the cost estimate, and anything that makes the idea doubtful before a single run.
Budget: about 45 minutes.
