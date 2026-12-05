# Audit: idea test 1 results (Godot's navigation at the tower chimney)

Auditor: a fresh Claude Opus 5.5 (high), read-only, 2026-12-02. Task: `nav_result_audit_task.md`. Skills loaded first:
testing-and-verification, game-dev, first-principles-solving, project-memory. I did not read `extras\`, `engine_trial\`,
`diag_h1\` or `nav_result_review_gpt.md`.
Evidence read: `nav1` spec + amendments, builder task, `nav_result.md`, every picture in `shots_nav\` (all 25),
`shots_nav\result.jsonl` (38 rows), every run log in `nav1\appdata\playtest\runs\` (`nav_bake`, `nav_s12`, `nav_s24`,
`nav_s2348`, `nav_s2t`, `nav_s2c`, `nav_tower_g16`, `compile.log`), `git log / diff g16..nav1`, `NavBench.gd` (whole
bot, setup and cases), the `Creature.gd` diff and the code around it, `LiveControl.gd:404-421`,
`PlayTest.gd` (`walk_to`, `key`, `mouse`, `t_tower` at 6807), `LevelScatter.gd` (tree colliders), and take 2's
`dev\notes\watchtower\j4_rec10_game.log` + `job4_report.md`.

## 1. Per scenario

| Scenario | Builder's verdict | My call | Why (evidence) |
|---|---|---|---|
| Bake | PASS | **AGREE for the chimney, barrel and box; one hole in coverage** | `bake_chimney_top.png`: the map stops ~0.4-0.5 m round the chimney and the barrel, the box is cut out. Known pair 4 points, end 0.08 m off (`nav_bake.out`). Parse 15-25 ms, bake 15-24 ms, 289 polygons, every run. BUT the bake only takes StaticBody3D nodes whose ORIGIN is near the patch (`NavBench.gd:189`). The scatter trees' trunk colliders (0.5-1.0 m cylinders on layer 1) are shapes on tile bodies sitting at the world origin (`LevelScatter.gd:124, 132, 329-334, 343-350`), so they never get into the map (this part is proven by the code). A ~5 m 8-9 sided crown, the size of a scatter pine or round tree (a casuarina tops out at 4 m), stands ~1 m from the S3-4 / S8 start (`s3_4_top`, `s8_top`, `bake_patch_top` at about (1353, -107)), and there is no gap in the map under it. That trunk is PROBABLY missing from the map. No run hit it. Finding 4 |
| S1 open | SAME (both arrive) | **AGREE** | NAV ARRIVED 2.1 s, BASELINE 2.0 s, 0 stalls, nothing touched (`nav_s12.out`); `s1_nav_top`: open ground, trail on the path |
| S2 leg A | SAME | **AGREE** | Baseline 1.0 s, NAV 1.7-1.8 s in 4 runs after the fix. Both touch the chimney (min gap -0.01 baseline, 0.04 NAV). The stand is 0.48 m off the map because the shell lies inside the chimney (log: "TowerShell4 0.00 m outside the chimney's footprint"), so NAV gets there only through the bench's "walk the last bit straight" rule (`lastbit 0.48` in every row). The first NAV run stopped 0.51 m short before that rule (`s2a_nav_stuck_side`): the endpoint's fault, not Godot's. Correct call |
| S2 leg B (the leg take 2 stuck on) | **YES** | **YES for "no stall"; PARTLY as a fix for step 12** | Baseline: first stall at (1368.81, -104.98) at 3.05 s, take 2's spot to the millimetre (`j4_rec10_game.log:78`), 1 side-step, then ARRIVED 7.7-7.9 s. NAV: ARRIVED 5.0 s, 0 stalls, 0 re-plans, in all 5 runs. But: (a) **every NAV run touched the chimney 20-22 ticks, min gap -0.01 m, and the last run also hit the barrel 6 ticks (1 cm gap)** (`result.jsonl`, `nav_s2c.out`). The result page doesn't mention it. (b) The leg's start is placed by code at the stand, already touching the chimney (-0.01 m), inside the map's margin; it is not where NAV's leg A really ended. (c) `s2b_nav_top` vs `s2b_base_top`: **NAV takes the same way round as the baseline's side-step** (round the barrel end, across the same open ground), to the throw stand where take 2 actually took P1 (`[taken] P1 at (1375.925, -105.195)`, 0.43 m from the stand (1376.33, -105.31)). So the claim "the side-step is what walked P1 into the open, where it was seen" is not shown. The leg is the same either way; NAV only saves ~3 s. Whether it gets past the keeper unseen is still open (the keeper was asleep). Findings 1, 2 |
| S3 ten pairs | YES (10 / 10) | **AGREE** | Pairs come out of bake run 2 (22:46, `nav_bake.out` "S3 candidates" = the committed list), committed in `a5ae146` (22:49), unchanged after (`3686762` touched only the "about" text), run at 22:54. No filtering by the planner. 10 / 10 ARRIVED, 0 stalls, 0 re-plans, 0 rejected, all level. Each needed the last-bit rule for 0.06-0.10 m (normal snapping). Pair 8 brushed a ramp body 4 ticks (reported). Pictures `s3_*_top` match the logs: every trail is on its path |
| S4 keeper | **YES** | **AGREE (one angle, P2 standing still)** | Both modes: forced into TAKE on P2 by code (declared), state TAKE from 0.02 s until the catch (`states` in `nav_s24.out`, `nav_s2348.out`). Real catches: `[taken] P2 ... by TowerCreature` logged in both modes, both runs. Baseline: 1 side-step at 2.3 s against the chimney's end (`s4_baseline_sidestep_side`), flung ~11 m (`s4_baseline_top`), catch 5.35 s. NAV: catch 1.43 s, 0 side-steps, 0 hops, min gap 0.50 m. The physics adds up: about 10 m of path at 7.0 m/s (TAKE speed) ≈ 1.4 s, and the end 1.3-1.4 m from P2 (CATCH 1.5) on the same side, so no catch through the wall. Same result on both launches. The baseline reproduces take 2's blocking spot within ~0.5 m, but recovers (take 2's keeper was flagged "no progress 2.0 s"). Not tested: a moving P2, other angles, a long chase |
| Keeper switch OFF = no-op | (ledger: nothing changes) | **AGREE, proven by the diff** | `Creature.gd:777` `(to if nav_agent == null else _nav_dir(goal, to)).normalized() * spd` is the same as the old `to.normalized() * spd` when null; `_nav_dir` runs only when the agent is set; the two counters are only ever increased, and the game never reads them. The stop radius still uses the FINAL goal (`:770-771`, A6). The `tower` run with the change: "it walks its round of the tower's base" PASS (`nav_s2t.out`) |
| S8 no route | PASS | **AGREE** (its timing number measures nothing) | The target is on the Boat (ray hit), 0.00 m off the map; start 0.10 m off; the path ends 1.70 m short, so NO PATH, 0 inputs, W not held, moved < 0.05 m (`nav_s2348.out`). The "2 ms" is timed AFTER `path()` has already returned (`NavBench.gd:336`), so it leaves out the query itself. Still, `follow()` has no wait before the refusal: it happens in the same tick, 0 game s, which meets "within 0.5 s". The start is ~1 m from the trunk that is probably not in the map (Finding 4) |
| `tower` "stamping the beach: done; the nav points there" FAIL | old, on g16 too | **AGREE: older than nav1** | (1) The diff: the check (`PlayTest.gd:6807`) reads the story step after a map stamp. `nav1` changed only `t_nav_*` additions in PlayTest and the null-inert Creature branch, so no touched line is on that path. This settles it. (2) `nav_tower_g16.out` (23:00) fails the same check. `compile.log` (22:59) re-registers Creature + PlayTest, which fits the g16 versions being swapped in, but how they were swapped in is not recorded (no stash or reflog), so (2) alone is weak. The "last PASS 2026-10-01" claim: NOT SHOWN (I didn't trace it) |

## 2. Findings (most important first)

1. **"Fixes step 12" is not shown; only "no stall on the chimney" is.** NAV's leg B route is the same way round as the
   baseline's side-step (`s2b_nav_top` vs `s2b_base_top`), and it ends at the throw stand, where take 2 actually took P1
   (`j4_rec10_game.log:82`, 0.43 m from the stand). The result page repeats `job4_report.md`'s story ("the side-step
   walked P1 into the open, where it was seen"), but the evidence says the leg itself is that open ground. A7 asked:
   "an exposed route leaves stealth unresolved (say so)". It wasn't said. **For the user's decision:** NAV removes a
   ~3 s stall and a side-step. Whether step 12 then passes unseen depends on WHEN P1 walks (timing against the keeper),
   which nobody tested. Plan on at least one fresh `tower` take before believing step 12 is fixed.
2. **The key NAV leg scrapes the chimney (and once the barrel); the page says nothing about it.** All 5 NAV leg-B
   runs: `touched {"Chimney": 20-22}`, min gap -0.01 m. The last one also `"Barrel": 6`, barrel gap 0.01 m. The check
   (`NavBench.gd:658`) passes on "arrived, no stall", whatever the contact, so the early run marked PASS with
   `Chimney: 22` passed by design. Most likely cause (from the picture, not measured: the bench counts contacts but
   doesn't log where): the code puts P1 at the stand already touching the chimney, inside the 0.40 m margin, and the
   first part of the path runs down the chimney's face. The barrel touch comes from the bot cutting corners (it counts a
   point reached within 0.3 m) against only 6 cm of spare margin (0.40 bake radius vs the 0.34 m body). **Is scraping an
   answer?** For "does it get stuck": yes, 5 / 5 with no stall. For "does it walk round with clearance": not yet. Start
   leg B from NAV's own leg A end, log where each contact happens, and report "ARRIVED WITH CONTACT" separately.
3. **The speed comparison doesn't compare like with like (A8).** "Edit to first input ~31 s" is set beside "take 2
   reached step 12 at 6:56". The bench skips steps 1-11 by placing everyone by code, so the 31 s is the bench's setup
   speed, not something navigation gives you. A8: "a speed-up claim needs matched wall-clock endpoints". Treat it as the
   cost of a bench retry, not as time the game walk would save.
4. **The bake leaves out every scatter-tree trunk.** Its source list keeps a static body only if the body's origin is
   within 20 m of the patch (`NavBench.gd:189`). Tree trunks are shapes on tile bodies that sit at the world origin
   (`LevelScatter.gd:329-350`), so none of them get in (proven by the code). One tree, probably a pine or a round
   tree, stands ~1 m from the S3-4 / S8 start, and the picture shows no gap in the map under its crown. No run walked
   into it, so no verdict changes. But "the map hugs every piece" was only checked on the 18 bodies it took. Adopting
   navigation needs tile colliders in the bake (and the 15 ms bake time re-measured with them).
5. **Leg B's start is placed by code, not chained.** Both modes start leg B at the stand itself (-0.01 m from the
   chimney). In the real walk P1 would be where NAV's leg A stopped (0.37-0.48 m from the stand). That's fair as a
   setup (declared, and the same for both modes), but it is part of why the scrape happens, and that start was never
   tested.
6. **The keeper result is strong but narrow.** One angle, P2 standing still, TAKE forced by code, the goal never moving
   (so `_nav_dir`'s "re-plan when the goal moves > 0.5 m" never ran). The catch is real and the clearance is clean
   (0.50 m). "Fixes the keeper on the chimney" holds for this angle. A chase where P2 runs round the chimney is the
   next check that matters.
7. **The last-bit rule is in every NAV row.** Each NAV arrival appends the true goal after the map path whenever the
   path ends within arrive + 0.5 m (`NavBench.gd:337-348`): 0.06-0.10 m on S3, 0.48 m on leg A. It is honest and
   it is written down, but a game walk adopting navigation has to carry the same rule. Otherwise every stand inside an
   obstacle's margin (like this shell's, which is itself a game bug) stops 0.5 m short.
8. **Minor issues in the measurements:** S8's `refuse_ms` doesn't time the query (it starts after `path()`). Every
   run's log has an engine `ERROR: navigation map query failed ... before first map synchronization` from the bench's
   own readiness probe (`NavBench.gd:251`), plus two leaked-RID errors at exit. They're harmless, but a "no error
   lines" watcher would trip on them, and they hide real errors in the log. Query only after `map_changed`, and free
   the map and region at the end.

## 3. Rules (short compliance check)

| Rule | Mark | Evidence | If broken: cost, and one fix that makes it hard to break again |
|---|---|---|---|
| Real inputs only for the NAV bot (no `p.yaw` sets) | followed | `follow()` turns with `t.mouse` (InputEventMouseMotion) and moves with `t.key` W / Ctrl (`PlayTest.gd:393-400, 458-464`). There are no yaw writes in `follow()`. The BASELINE does set `p.yaw` (`PlayTest.gd:12516`), and that is correct: it is today's helper | - |
| Baselines use the same setup + the real side-step helper | followed | `baseline_walk` = `LiveControl.gd:412-421` (walk_to, D/A 1 s, 4 tries), minus only MoverWatch's goal bookkeeping. Same `_place_s2_scene` for both modes | - |
| S3 pairs frozen before the runs | followed | generated 22:46, committed `a5ae146` 22:49, run 22:54, unchanged in later commits | - |
| Every run watched / no fire-and-forget | followed for the outcome; the builder's polling NOT SHOWN | No run sat stuck past its point: every wait has a deadline in code (bench 15 s / 12 s, stall rule 2 s), the stuck S2-A run ended itself at 5.6 s, runs took 35-122 s, all at 0.98-1.00x. 7 of ~14 run logs survive (later runs overwrote the rest) | Keep each launch's log (name it with the time) so an audit can see every run |
| Budget / 90-min checkpoint / cap | followed | 29 builder min (22:34-23:03, matching the commit times), 4.4 game min of a 10-17 budget. The checkpoint was written at 26 min (none was due yet). It went into the final commit, not one of its own | - |
| Mistake log entries | followed | 4 entries in `nav1\notes\ROUGH_NOTES.md` (map ready by query, parse scope, a report vs the log, the endpoint inside the margin), each with a habit | - |
| Ledger entry | followed | `CHANGE_LEDGER.md` 2026-12-02 entry: what changed, could break, covered by | - |
| Pictures looked at critically | **broken in part** | The descriptions match the pictures. Missed: leg B's NAV trail starts inside the chimney's margin and takes the baseline's own route (`s2b_nav_top` / `s2b_base_top`), the contacts on the key leg, and the crown with no gap under it | Cost: the user may read "YES, round the chimney" as "step 12 fixed", and a wrong belief there costs a fresh ~7-8 min `tower` take per try (`job4_report.md` Open 5). Fix: the bench writes "ARRIVED WITH CONTACT: <body> at <spot>" by itself, and the result template asks for "same route as the baseline? Y/N" beside each picture pair |
| A7: "an exposed route leaves stealth unresolved (say so)" | **broken** | not in `nav_result.md`; the page says instead that the side-step caused the sighting | Cost: as above. Fix: a required "stealth: resolved / unresolved" field in the result template for any leg whose source run was seen |
| A8: a speed claim needs matched endpoints | **broken (mild)** | "31 s ... for comparison, take 2 reached step 12 at 6:56" | Cost: a time win that isn't one. Fix: the template's speed line takes two matched endpoints or prints "not comparable" |
| Commits by name | followed (outcome) | 4 builder commits, each holding only the intended files; the trailer is present; the worktree is clean | - |
| Compile check first | followed | `nav_compile.log` / `compile.log` before the runs | - |

## 4. The question

**"Godot's pathfinding fixes the chimney sticking": for the test bot PARTLY** (no stall on take 2's exact leg 5 / 5 and
in 10 / 10 frozen pairs. But it scrapes the chimney and once the barrel, starts from a pose set by code, goes the same
exposed way, and whether it gets past unseen is open). **For the keeper YES at the one witnessed angle** (a real catch
in 1.4 s vs 5.4 s, no side-step, 0.5 m clear; a moving target untested).
