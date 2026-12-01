# v8 merged spec (referee: the main thread, 2026-12-01)

Built from `spec_claude.md` + `spec_gpt.md` by applying the cross-audits' exact changes (`audit_gpt_of_claude.md`,
`audit_claude_of_gpt.md`). Where the two audits disagreed, the referee's ruling and its reason are marked **RULING**.
Branch `v8` in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev` (from main `38002ec`). ONE build + ONE check round.

**Scope this round (the referee's pick A, told to the user; B = add the dial now):** the stuck rule with a named blocker
and a side picture, measured step limits, the creature call. **The speed dial (2x movers) and the 2x -> 1x replay are
DEFERRED**: on the ghat walk they save ~5 % (spec_claude §0: drives, encounters and cooling are 1x anyway); the design
for later is section 9 below, already audited. Nothing in this round changes how the game plays.

## 1. Each mover's goal (new test-only `scripts/dev/MoverWatch.gd`, RefCounted, preloaded by LiveControl)
Read-only: no planner calls, no RNG, no writes to game objects. No goal = not judged.
- **P1 / P2:** `PlayTest.goals` (`"p1"` / `"p2"` -> `{to, arrive, by, action_id}`), set when `_walk_to_raw` /
  `_pad_walk_to_raw` start, cleared on return. LiveControl's `"walk"` command keeps ONE parent action (one `action_id`)
  across its 3 sidesteps; progress is NOT reset between retries (GPT audit 1). Teleports (`place_player`, `go_to`,
  `_to_tarp_corner`, `_to_door`), holds, taps, ladders and seated players: no goal.
- **Naresh:** his final aim as he selects it after the funnel (`Naresh.gd` ~410 / 873 / 891 / 910: boarding goal, funnel
  entrance, `_path[_path_i]`, or the direct goal; an empty `_path` does NOT mean idle). SEATED, WAIT, IDLE, TAKEN, KNOCKED:
  no goal.
- **Van:** while `drive_until` runs, `PlayTest.van_goal = {road, stop_idx, ad}`, cleared before its braking loop;
  progress = along-road metres (`ad.progress`), never a straight line.
- **Creatures** (group `creature`): goal = `goal_now` with the creature's REAL stop radius for its state (0.3 / 1.5 /
  BOX_STARE 4.5 m, `Creature.gd` 33 / 511 / 539 / 557 / 571), not dormant, not scared. A director-run creature (the
  ghat's Problem) IS judged.

## 2. What it touches (`MoverWatch.touching(mover) -> String`)
- Players / Naresh / creature: `get_slide_collision(i)` after `move_and_slide`; floor hits (normal.y > 0.6) skipped;
  rank the hits that oppose the intended travel first. Names: the van (one `Hull`; wheels are ray-casts) -> the hit in
  van-local space: within 0.7 m of a wheel position "the van hull near the back-left wheel", else "the van's nose /
  back doors / left / right side"; `PlayerRig` "P1"/"P2"; "Naresh"; "the creature" (+ "Problem"); a `Carryable` its
  `item_name`; `Terrain` from the side "a slope / step in the ground (dy m)"; else node name + parent ("rock_12 in
  Thicket") + the hit position (0.1 m). The raw body / shape go beside the label.
- Van: wheel `get_contact_body()` every report; at FAIL time only, the shape query + 3 forward rays of
  `PlayTest.van_stuck_report` moved into `MoverWatch.van_detail()` WITHOUT its P2 teleport. No `_integrate_forces`, no
  contact monitor (no new van game code). No evidence -> "blocker unknown".

## 3. "Path exists": never judged, labelled for what it is
Naresh `"plan": full | part-way | none` (his planner, read only). Players / creature `"line": clear | blocked by <name>`
(4 rays as `Naresh._clear`, mask 1|8|64, excluding self and held item; reports the tested segment). Van `"road":
off-road m`. No navmesh.

## 4. Reports and the stuck rule (in `LiveControl._watcher`)
- `user://live/points/<run>/movers.jsonl`, one line per watcher sample, buffered, flushed each second, at step end and
  at the first failure: game ms, step i, per mover {goal, by, d, prog_2s, touch, line/plan/road, v}.
- **Sampling on physics ticks:** every 6 physics ticks (0.1 game s at 60 Hz), not `pt.wait(0.1)` (which ignores time
  scale, GPT audit 1).
- **Progress (one formula, Claude audit 4):** the mover's own displacement projected on the direction to its current
  goal as of the previous sample, SIGNED, summed over a sliding 2.0 game-s window. Stuck when the sum < 0.3 m, the mover
  is outside `arrive + 0.5 m`, and the goal is older than 0.5 s. A moving goal never resets the window; pacing nets ~0.
  Van: `ad.progress` up by >= 2 samples in 2 s.
- **Players under a helper (Claude audit 4, GPT audit 1):** the helper's own stall break (1.5 s / 2.0 s) and the 3
  sidesteps stay as today; when the command finally fails, MoverWatch writes the FAIL (kind `stuck`, blocker, picture)
  instead of a bare `do` FAIL. The 2 s rule judges players only when no helper owns them.
- `_failed(text, "stuck", "<mover>")`; add `"stuck"` to `walkgate.QUALIFIABLE_KINDS`.
- **Allow names:** `p1_still`, `p2_still`, `naresh_still`, `van_still`, `creature_still` (the old `naresh_still` /
  `van_still` keep their meaning), each exempting ONLY that mover, logged. Give-up, taken, watches, abort, deadlines
  stay independent of missing movers.
- The old 5 s van / 6 s Naresh rules STAY (removal needs the user's OK).

## 5. The stuck picture (looked at FIRST)
- **RULING** (GPT: render before another physics tick; Claude: render first thing in `_end_walk`): latch the mover and
  blocker transforms + the contact IN the FAIL tick; render the side picture first thing in `_end_walk`, BEFORE
  `_release()`; log how far the mover moved between the latch and the render, and label the picture "moved X m since the
  failure" if > 0.3 m. Why: a stuck mover barely moves, and the existing release / flush checks stay untouched.
- `PlayTest.shot_side(tag, mover_pos, blocker_pos) -> String`: a temporary SubViewport (1280x720, the same World3D,
  `UPDATE_ONCE`) with its own Camera3D; moves NO player. Camera at the midpoint, 4 m out sideways (6 m for the van), 1.6 m
  up, looking at the midpoint + 0.5 m; left side, else right if blocked, else 45 deg above. No blocker: side-on across
  the heading. Verify a new, decodable PNG in this run's folder. Headless: "no picture: headless".
- Files `points/<run>/stuck_<i>_<mover>.png` + the usual `test_walk_fail.png`. FAIL line: `P1 stuck on: <blocker>
  (going to <by>, X m short, no progress for 2.0 s; line <...>) picture: <abs path>`. `end.json`: `picture` (look first),
  `pictures`, `mover`, `blocker`, `mover_tail` (that mover's last 30 lines). live.py prints `LOOK FIRST: <picture>`.

## 6. Step limits from a measurement
- `_end_walk` writes `"step_ms": [[i, name, game_ms]]` to `end.json`, from step entry to completion, the last step
  included, in GAME ms (`PlayTest.gms()`, not `el_ms` = max(wall, game)).
- `tools/live.py`, after a FRESH, unplanted, DONE play-profile run (not a probe, repair, recording, autoq child):
  for steps not yet measured, write tracked `tools/live/<walk>.times.json` `{name: {hash: sha1(step json), game_s, run,
  date}}`; never overwritten; a changed step hash = unmeasured.
- **RULING (the code, `walkgate.py` 732-747: every top-level walk key is compared):** the limits travel in the command
  MESSAGE as `"limits": {name: ms}` (a sibling of `"walk"`, like `stop_after`), never inside the walk, so a new
  measurement voids no qualified point. Limit = 3 x game_s + 2 s (one stuck window, so a 1 s step isn't flaky), checked
  on game ms. Unmeasured: today's `max` (default 300 s) on `el_ms`, walk.log says `limit: unmeasured (max N s)`.
- Expect `within` deadlines stay as written.

## 7. The creature call
- `{"do": "creature_call", "dist": 15}` -> `PlayTest.creature_call(dist) -> bool`, in `INPUT_CMDS`. Allowed only in a
  walk with top-level `"creature_call": true` (set in `make_<walk>.py`); else `ok:false` (a `do` FAIL). Never the ghat.
- The nearest creature with no director, not dormant, not `keeps_post`. Deterministic candidates 12-18 m from the
  players' midpoint: out of BOTH active cameras' views with a clear line test at body height, not within
  `Landscape.ROAD_HALF + 2` of a road, a capsule clearance query, slope < 25 deg, outside both players' catch radius.
  None fits -> refuse, creature unchanged.
- **RULING** (GPT: keep its mind; Claude: reset): reset to WANDER, suspicion 0, no target, velocity 0,
  `reset_physics_interpolation()`. Why: a creature moved mid-SEARCH / TAKE keeps a stale target; the call IS the
  declared setup. walk.log: `creature call (declared setup, not proven): <name> from A to B, D m, out of view`.

## 8. Checks (frozen before any run) and the check round
New probe walk `tools/live/make_v8probe.py` -> `v8probe.json` (`"creature_call": true`), from a dev-menu jump with both
players, Naresh and the van on open ground (the builder picks it): P1 walk 15 m, P2 pad-walk 15 m, Naresh GO 15 m,
creature call + 10 s wander towards a set goal, a short drive. Plants in `Plant.gd`, rows in
`tools/method/v8_manifest.json`, proved by `tools/method/prove_v8.py` (as `prove_ghat.py`: PROVED only when the row FAILS
planted and PASSES clean). One row = one plant.

| Row | Plant | Must FAIL planted with | Clean |
|---|---|---|---|
| v8/p1 | `rock_in_path`: an impassable fixture `rock_planted` round P1's line, goal reachable beyond | kind stuck, mover P1, blocker `rock_planted`, picture in THIS run's folder and decodable, after the 3 sidesteps | PASS |
| v8/p1_scope | same + step allow `p2_still` | still FAILS for P1 (the allow doesn't exempt P1) | PASS |
| v8/p2 | `rock_in_path_p2` | P2 stuck on `rock_planted` | PASS |
| v8/naresh | `naresh_wall`: a closed pen round his GO goal | Naresh stuck on `wall_planted` (plan part-way / none logged) | PASS |
| v8/creature | `creature_wall`: a closed box round the called creature | the creature stuck on `crate_planted`, within 2.0-2.6 game s of its last progress | PASS |
| v8/van | `van_log`: a log across the drive | van stuck, blocker named or "blocker unknown" with wheel contacts | PASS |
| v8/call | `call_in_view`: the call ignores P2's view | placed spot inside P2's view -> check FAILS | on ground +-0.3 m, 12-18 m, out of both views |
| v8/call_flag | (offline) a walk without the flag | creature_call refused, creature unchanged | n/a |
| v8/limit | (offline fixture) | 4 s clean -> 14 s; failed / partial / probe run never writes times.json; unmeasured -> max; the gate's identity unchanged by a new times.json | n/a |

Check round (watch every run; stop at the first unexpected result, look at its picture first): offline rows (0 min) ->
clean v8probe (~1.2 game min) -> 6 live plants (~1 each, each stops at its FAIL) -> ONE fresh RECORDED ghat walk
(~6.3; must end DONE; measures the times; its video goes to the user) -> 2 resumes of the re-qualified ghat point 14 at
the new producer (~2.4 each; this build voids the old point). Total ~18 game min, ~12-15 wall min in two lanes + ~20 s
boot per run. Ledger entry per row in `notes/CHANGE_LEDGER.md`.

## 9. DEFERRED: the speed dial (design kept for when a walking-heavy puzzle is tested; audited)
Field `dial` (not `speed`), absent = 1. Players through `PlayerRig.slow()` (speed, accel, gravity f^2, jump f: same arc);
`gait_speed() = planar / dial` for steps, Hearing, Sfx, head bob, wet, `sight_range`; held items `max_v` / `response` x
dial (else heavy items drop past `SNAG_DISTANCE` 2.4 m); Naresh `_move` x dial; creatures WANDER without a director only;
van, ladders, seated: 1x. Every use inside `if dial != 1.0:` + `tools/method/dial_lint.py`. Set at the step start after
the gate's release check. Replay: `tools/method/dial_replay.py` after autoq, `dial_override` in the message, plays on
until every watch armed in the step is judged; PASS at 1x -> `tools/live/<walk>.dial.json` (merged by live.py and every
`make_<walk>.py`, can only lower to 1); a different failure / refusal / unclosed watch never pins. Its controls:
`ignore_dial_*`, `walk_heard_as_sprint`, `dial_snag`, `fuel_dial`, `wrong_boundary_dial`, `drop_override`, `pin_on_refusal`.
