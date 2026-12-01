# Finding Naresh v8 · implementation spec · GPT

## 1. Who is trying to get where?

In LiveControl._run_walk, give each walk its own motion observer. Owners publish intent where they already choose movement. Read it without calling the AI, route planner, random generator or steering function a second time. Emit an idle/absent row even when there is nothing to judge.

| Mover | Owner and current goal |
|---|---|
| P1 / P2 | PlayTest.walk_to / pad_walk_to register the actor, target and arrival radius around their raw helpers, including calls nested inside door and tarp helpers. round_van publishes each corner in order. LiveControl._do keeps one parent action through retries. A timed directional input has a heading and intended travel, no invented destination. Seated riders belong to the van. A look, interaction or wait has no travel goal. |
| Naresh | Naresh._walk_to receives the actual destination for GO, FOLLOW and job subphases. Sample the final aim after funnel recursion and selection of _path[_path_i]. Keep the ultimate target/leader identity, radius, partial-path flag and current leg. PlayTest.naresh_job selects a wheel command, and its cursor point need not be where Naresh must walk. Record idle/work when the state requests zero travel. |
| Van | PlayTest.drive_until uses AutoDriver.idx along its Route and stop_idx. Measure continuous along-road metres left, using the current segment and the van's projection onto it. Also store the next steering point. For a predicate stop, report the predicate label and road progress until done.call() succeeds. Release the travel goal before braking/parking. For manual throttle use signed displacement along the intended direction and keep the existing throttle check. |
| Creatures, including Problem | Creature._move publishes final goal_now after director and funnel changes, its stop radius and the heading actually requested after _unstick. Ghat's director supplies come, circle (_round_via or current stop) and leave targets. Watch/listen/posed stops, passive early returns and arrival clear travel intent. Report each creature separately. A rotating search or orbit target uses forward/angular progress, since its distance can stay constant during normal movement. |

Scope intents to walk generation, mover instance and action. Clear on return, abort, seat change, despawn or replacement. A helper that explicitly requests travel with a missing mover or invalid destination fails its action. Never silently convert that error into permitted idle.

## 2. Which thing is in the way?

PlayerRig._walk, Naresh._move and Creature._move expose slide hit body, collider shape index, position and normal from the actual movement tick. For Camper, enable a small contact budget only in an observed test, read collider object/shape and world contact point/normal in _integrate_forces. Keep floor/support contacts separately. Rank blocking contacts by opposition to intended travel and persistence across the window. Cache a few recent ticks so a 10 Hz sample can see intermittent hits.

Resolve shape owner on the hit object, then authored label, named collision node, or stable scene-relative path. For a van wheel use an identified wheel shape, otherwise say “van body near left rear wheel” only when the measured contact is actually in that region. Include the raw body/shape alongside the label. Wheel suspension touching road alone cannot identify a side impact. No evidence yields “blocker unknown”.

## 3. How much of the path can we see?

Sample existing Route, Naresh's complete/partial plan or Ghat's waypoint, with source and extent. A planned route says where to try walking. For a current straight leg, use a bounded horizontal sweep of the mover's collision envelope in the physics tick, excluding self, passengers and held items and distinguishing the supporting floor. Report inspected metres and first hit. Use “next segment clear”, “next segment blocked”, “partial route” or “unknown”. Never infer global reachability or fail on a cast alone. Cut a new navmesh or global search.

## 4. Reporting and stopping

LiveControl._watcher samples every 0.1 game seconds. Write buffered JSON lines into points/<run>/motion.jsonl next to the run evidence. Include run, step ID/index, action, physics frame/time, mover ID, presence/state, intent, ultimate/current goal, position, distance or projected metres, arrival radius, touches, path evidence, dial, exemption and time since progress. Flush on step end and first failure. Print a single summary on failure to walk.log.

Use active physics ticks. For a fixed leg, advance the best distance only after cumulative gain of 0.10 m (initial bench value). For a moving leader or avoidance heading, credit the mover's own displacement projected toward the previous sample's intended direction. For a route use along-road progress. A genuine leg completion advances the window. Changing target coordinates, planner jitter, reversing repeatedly or resetting a helper must not buy another two seconds. Keep a second high-water mark along a detour/route so pacing back and forth cannot renew credit forever. Validate on clean corner, orbit, pursuit and slow movement. Idle has an explicit reason. A directed mover outside arrival with no qualifying progress for 2.0 active seconds fails on the next sample.

Extend step allow with p1_still, p2_still, van_still, naresh_still, creature_still:<stable role>. Apply only to the named actor in that step and log the exemption. Keep give-up, taken, open watch, abort, input cancellation and deadline checks independent of missing actors. Route the raw helpers' 1.5/2 s early breaks through the shared decision during watched runs so an unlabelled helper failure cannot win the race. Keep legacy behavior outside watched runs.

## 5. Failure picture

LiveControl._failed latches the first frame, mover/contact transforms, normal, step/action and shot path immediately and closes the existing input gate. Capture from that moment before awaiting a blocked helper or _end_walk cleanup. For stuck failures, render a separate diagnostic camera in the same World3D, at about eye height, looking across the direction of travel at the mover and contact. Try both sides for clearance/visible subjects and fit the frame to the pair. Render one frame with physics held, restore pause/render state and release inputs using the current flush/held-input checks. Keep ordinary split-screen shot as context. For other failed checks frame the affected actor/object if known, else preserve the players' view.

Use points/<run>/fail_<index>_<actor>.png. Have PlayTest.shot or its shared capture routine verify the PNG write. Keep the run-specific path in the FAIL line, end.json and client reply. Headless/render failure records missing-picture evidence explicitly and leaves the original failure intact. Judge opens the picture first and confirms the visible contact or records “angle inconclusive”.

## 6. Measured step limits

At the existing step_from boundary and successful completion in LiveControl._run_walk record elapsed ms by pt.el_ms, plus wall and physics elapsed separately. Take limits from a frozen snapshot for this run. Stage times until a fresh, unplanted, uninterrupted DONE walk completes with all watches closed. tools/live.py then publishes first-clean timings under appdata/method/v8/times per walk, profile, effective speed, game/tool identity and authored step/prefix hash. Use atomic first-writer publication across lanes. Exclude probes, repairs, failed walks, stopped runs and recordings from play-profile training.

With a matching timing apply 3 × measured elapsed, rounded up to a watcher sample (minimum one sample). Without one use existing step.max or 300 s and label it “unmeasured”. Record applied limits and their provenance in run metadata for identical replays. Leave action deadlines and puzzle expectations in place. Invalidating a baseline costs no extra calibration run.

## 7. Per-step speed

Put numeric speed (1 or 2 only) beside name/max/allow in generated steps. Effective default 2 for a watched v8 walk, 1 in ordinary gameplay and outside the walk. Keep 1 in authored steps involving a jump, storm, timed warning, concealment, window visit or other reaction-time measurement. Audit make_ghat.py at encounter boundaries, including concurrent helpers. Reuse the same resolved walk in recording and trial play. Preserve every frame of the resulting take.

- LiveControl._run_walk sets the effective dial immediately before the first action, after the boundary save/restore checks. Reset on every exit/error. Store the boundary's prior dial and any carried observer state that affects future failure timing (or explicitly reset that state on both fresh and resumed step entry). No dial use during setup, restore or held input release unless restored state requires it.
- PlayerRig._walk and Naresh._move retain normal _plan_vel, acceleration, shove, gravity, jump and input. At 2 scale only the horizontal voluntary velocity delivered to move_and_slide. Keep post-slide semantic movement for consumers: in the plain-walk case divide achieved planar velocity by 2; with independent shove preserve its unscaled contribution, or pin forced/shove actions to 1. Feed semantic velocity to footstep phase, threshold, SFX, wet/drip logic, head motion and any creature sensor that reads player speed. Keep event origin at actual position. Different positions can change who sees/hears an otherwise identical step. Tests that depend on that spacing use 1.
- Creature._move scales final horizontal movement once after director/avoidance selects v. Include explicitly moving retreat branches in _physics_process; idle branches stay idle. Ghat's director already supplies speed to Creature. Keep Ghat._run_problem, turn caps, timers, suspicion and hearing unchanged.
- Van proposal: initially keep physical driving steps explicitly at 1. Camper uses VehicleBody3D suspension, grip, braking and speed-dependent fuel. Doubling engine force cannot guarantee double speed. If ordinary straight-road cruise is included, change only AutoDriver's cruise target in drive_until, never multiply forces or fake pose. Preserve approach/braking targets and caps. Enable only after measured speed gain, road adherence, safe stop, unchanged fuel formula and engine sound checks. Report effective 1 for van until this passes.
- At 1 take original arithmetic path. Audit all reads of velocity and the dial. No changes to Engine.time_scale, FPS, physics tick rate, delta, PlayTest.wait/clk/el_ms/gms or Time.get_ticks_msec. This also preserves wall/frame users in Boot, Hearing, Carryable, Naresh, PlayerRig, Camper, EngineAudio, VanAttack, Ghat, Storm/StormFront, BessiTasks, BarnMaze, WindmillPower, LevelBuilder/Scatter, ResumeV1 and GateObs. Compare rates under matching conditions: fuel includes distance/load plus idle and leak per second, breath and warnings have their own timers. Equal total fuel after journeys of different duration is the wrong oracle.

## 8. One diagnostic replay

play_walk.sh coordinates after ordinary FAIL at effective 2. Retain lane token, original run ID/end/last_fail and merged walk snapshot. Reuse autoq.py for qualification at the original speed with existing distinct-process receipts. Prefer exact failed-step point. If nearest qualified point is earlier, replay unchanged prefix under walkgate's existing later-step repair rules; otherwise take a fresh identical prefix or report INCOMPLETE with cost/reason. Never force engine-on, held or other refused boundaries.

tools/live.py materializes a private copy of that producer walk with exactly the failed step changed to speed 1. walkgate.classify_walk/repair_check allow this single field in the existing REPAIR rules. Bind resolved defaults, timings, seed, profile and effective prefix in identity/receipts. ResumeV1.restore and GateObs.observe check the old boundary at hold/final/release before switching speed. Different new actions produce REPAIR, never SAME. No recursive autoq/speed diagnosis, baseline writes or last_fail replacement by children.

Use stop_after only if the step's expected results, including deferred watches, were actually judged. Existing STOPPED alone proves nothing. If needed run on until those watches close. Original check fails again at 1 => report real bug with both pictures. Different failure, refused start, earlier failure, missing evidence or unresolved watch => inconclusive. Step and its watches pass => write a persistent speed-1 override with both run IDs, stable walk/step name and authored semantic hash. Keep original failure visible; acceptance still needs a clean run.

Use tracked per-walk tools/live/<walk>.speed.json separate from generated JSON; common resolution in every make_<walk>.py and live.py for direct JSON callers, including record_walk.sh. Apply idempotently, preserve authored 1, ignore stale entries with reason. Under a per-walk lock merge and atomically replace one entry. Never update from a plant, probe, QA fixture or an obsolete authored snapshot. Diagnostics exercise the same write path against an isolated fixture table.

## 9. Creature call

LiveControl._do accepts creature_call with a stable existing creature role, only in an explicitly registered fixture/walk whose purpose is interaction after arrival (e.g. marks inspection). Validate allowed walk + step + role before launching and again in the command. Forbid it in sensing/search, warning, approach, reaction-time, blind player and fresh full ghat acceptance runs. Refuse ambiguous/missing actors.

At setup choose deterministic ground candidates 12–18 m from the encounter player(s), behind cover or outside both active player cameras including split views. Check a walkable ground hit, clearance for the actual body, away from van/trigger seams, above ground, outside immediate catch radius of both players. Re-check visibility including body height. With no valid spot refuse and leave the creature where it was. Place only the existing creature, reset interpolation and stale movement intent. Preserve AI state, suspicion, timers, hearing and puzzle phase. Log before/after and chosen bounds. No synthetic sight, noise or guaranteed target.

## 10. Frozen checks for the builder

Add a v8 manifest in tools/method, alongside existing ghat proof machinery. Use Plant.gd for game-side faults, fixture mutations for reader/gate faults. Reuse prove_ghat.py's exact check-ID and invocation matching. Each row requires independently verified exposure, clean PASS and exact planted FAIL. Each actor variant below gets its own ID. Record evidence in notes/CHANGE_LEDGER.md.

| Check ID | Clean observation | Plant or fixture |
|---|---|---|
| v8/progress/{p1,p2,naresh,van,problem} | Directed actor finishes; wall inserted in its reachable path stops it in 2.0–2.2 game s with named blocker; other actors still report | rock_<actor> parks named rock_12, expect that actor's travel check to fail |
| v8/contact | Named contact matches shape/position in side view; floor-only case gives no side blocker | wrong_contact labels the floor as the wheel |
| v8/leg | Van corner, Naresh detour, moving leader and orbit complete; blocked forward sweep reports only checked extent | final_goal_only or path_always_clear |
| v8/scope | Waiting under named exception is allowed; parallel unexempt actor still fails; missing Naresh leaves deadline armed | allow_everyone / skip_if_absent |
| v8/picture | Decode PNG for this invocation, subject and blocker visible, input released; open image first | stale_shot substitutes prior run path |
| v8/limit | Offline replay of measured 4 s gives 12 s; different profile uses fallback; failed/partial run cannot publish | learn_failed or multiplier_one |
| v8/dial/{p1,p2,naresh,creature,director} | Equal flat distance takes roughly half the steady-state ticks at 2; normal and 1 traces identical | ignore_dial_<actor> or twice_directed |
| v8/clocks and v8/sound | Equal-input/equal-tick paired traces of fuel rates, breath, storm, puzzle phase clocks, hearing expiry, step count/radius and sensory state at controlled range | fuel_dial, timer_dial, walk_heard_as_sprint (separate exact failing rows) |
| v8/van | At pinned 1 speed, same drive/stop trace as reference | force_dial doubles engine force on this route |
| v8/replay | 2-only obstacle fails then clears at 1; pin survives regeneration. Common fault fails both; refusal or different failure never pins | drop_override / pin_on_refusal / speed_as_same |
| v8/restore | New producer and two distinct SAME receipts at reference ghat point, including end-of-step outcome; repair changes only selected step | wrong_boundary_dial produces DIFFERENT |
| v8/call | Valid fixture starts grounded, clear, unseen by both; forbidden walk refuses with identical before/after | call_in_view_p2 / call_bypasses_purpose |

## 11. One build, one check round

Build in order: run records and measured limits; motion owners and named failures; picture; authorized creature call; movement dial and speed-sensitive annotations; replay and override persistence. Freeze exact checks before running them. Cut global pathfinding, van force tuning, movie edits and new dashboards. Reuse one short test walk and tracked offline fixtures; stop a plant run at its expected first failure.

Budget estimate, not a measurement: offline parsers/gate controls cost zero game minutes; ~3–5 active minutes for short clean/plant benches, ~6.4 for the fresh ghat producer (historical reference), ~2 × 2.4 for two same-point resumes if played to the end, ~1–2 for the targeted repair, roughly 15–19 active minutes total. Track process/wall minutes, boot time and CPU separately. Use the fresh recorded run as evidence when its profile matches its receipts; otherwise capture the short bench video within the round. Watch every few seconds. Stop on first unexpected result, inspect its picture and report incomplete rows. No whole-game suite or automatic second build round.

## 12. Decisions for the referee

- A keep van drives at 1 initially / B include higher cruise targets on ordinary roads. Pick A. Suspension, braking and fuel make van speed the riskiest gain.
- A use measured progress toward the active leg / B use distance to the final destination. Pick A. Arc and corner fixtures must prove it can detect a true stall while the destination moves.
- A qualify then repair, with a fresh-prefix fallback / B leave the case inconclusive when the exact point is refused. Pick A within the stated budget. A mismatched restore can otherwise create a permanent false pin.
