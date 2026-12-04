# Audit: adoption parts S, C0, B and A (incl. r1, r1c, r1b, r2, r3)

Auditor: a fresh Claude Opus 5.5 (high), PERSONAL account, 2026-12-04. Task `notes/adopt/audit_SA_task.md`. Skills
loaded first: testing-and-verification, game-dev, first-principles-solving, project-memory. Read-only: no game run, no
file changed except this one. The GPT review was not read.

**What I checked myself (not the builders' summaries):** the full `g16..adopt` diff of `Creature.gd`, `CoastWatch.gd`,
the routed helper `PlayTest.nav_walk_to`, `t_cw_nav` / `_cw_chase`, NavBench's `_case_clear` and trunk check, the live
walk's `route: nav` branch (`LiveControl.gd:421`), `NavPatch.gd`'s plants and lifetime; `appdata/method/prove_cw.txt`
(all 30 lines); the r1c clean / plant logs, the r1b round and last-bit logs, the A0 logs, the last clean cw_nav log
(`cw_nav__clean__1796373401.log`); the chase clip (two frame grids, as a player); pictures `test_cw_shell_closeup`,
`cw_chase_top`, `bake_patch_top`, `s2b_nav_top`, `test_cw_lastbit_end`, C0's `snag_9_1_b`; the mistake log and ledger
entries; the `stage_worn` walk. **Taken from the pages with spot checks only:** the B rows (tool files exist; B3 / B4 /
lane-a fix are merged and proved on main: main `d539710`, `8fdf421`).

## 1. Per row

| Row | Builder's claim | My call | Why (evidence) |
|---|---|---|---|
| S | merges, compile, untilfail PROVED, selector pos / neg | **MET** | result S_C0_B "Per item"; commit ids listed (34ca2e9 ... d2b58a9) |
| C0 | 2 / 2 failed at step 10, spot + blocker differ, "mixed / unknown" | **MET** | `snag_9_1_b.png` looked at: crouched P2's box pressed into P1 against B1's fallen wall, a shell at the box's foot; json of that tick; counts reported as "2 / 2 on the compared setups" |
| B1 worn | staged worn, plant fails before input | **PARTLY** | `stage_worn.json`: pick-up and wear by pad X (real), lift off X; plant `stage_no_wear` STAGE BAD before step 4. NOT SHOWN: the review's "preserve moving-van / open-map fallback cases" |
| B2 total / events | fixtures, controls, receipts, 3 plants | **MET** (page) | B_rest rows; controls dropped / changed = DIFFERENT, lost / no receipt = UNRESOLVED; two real restore gaps found and planted |
| B3 stop / end | PROVED, ported to main | **MET** | B3 plants with times; main `d539710` "proved on main's code" |
| B4 evidence | PROVED, ported to main | **MET** | as B3; `fail_1.png` of v8untilfail is the run's own |
| B5 eligibility | both entry points, refusal before setup | **MET** (page) | offline + live, `stage_refuse_old` live FAIL |
| B5 CPU and framing | CPU via sampler; framing CUT | **PARTLY** | CPU beside every run: yes. The row says SIMPLIFY "crop / frame the relevant actors in required evidence shots"; builder 1 cut it, builder 2's `point_3_side.png` is still "far out, the scene small" |
| B review gaps (R9) | all PROVED on the worn bench | **MET** (page) | hold every tick, keeper path (plant 2.0 m), old-default receipt; keeper path only on an idle keeper (said) |
| A0 old t_tower | stale test, fixed, `pin_old_rule` fails it | **MET** | `a0_plant_seg.log` FAIL "good at (1930, 570)" / `a0_clean_seg.log` 0 failures; r2 `tower__clean__r2.log` 10 PASS. Not a prove_cw row (nit) |
| A1 shell | pushed out, plant = old spot, picked up by E | **MET** | diff: deterministic push, no `_rand` call; `cw_shells_clear` proved 21:41 (two NOT PROVED rounds first, causes logged); close-up from P1's stand: shell flat, clear of chimney and barrel, "[E] Pick up shell" |
| A2 trunks | 2 trunks, both profiles, controls | **MET** | trunk inventory is a live `intersect_shape` query on Tile bodies (independent of NavPatch's parse), count 2 = NavPatch's 2; `nav_no_trees` PROVED. The only top view on disk is the PLANTED one (clean one overwritten) |
| A3 clearance | `cw_nav_clear` proved; P2 + carry pass clean | **PARTLY** | real helper = the one the live walk calls (`LiveControl.gd:421` -> `nav_walk_to`); floor-angle rule, collider / shape / point / normal / tick / episodes: yes; `nav_tight` FAIL "Chimney x8" with spots. GAPS: the held item's own contacts are never read (only a drop, `item_lost`), loose contacts never fail, no ramp control shown (finding 1) |
| A4 map bound (F2) | RID equality, wrong-map plant | **MET** | `CoastWatch._nav_tick` binds `set_navigation_map(keeper map)`; check reads the agent's map; `keeper_wrong_map` PROVED 21:31 and 22:11 |
| A4 moving chase (R14) | 7.3 m moved, caught 2.45 s, gap 0.51, LOS | **PARTLY** | real take (the creature's `took` signal), real stick, plant `keeper_no_nav` gap 0.03. But the gap / LOS loop skips the ticks of its own side pictures: the logged trail jumps 1.75, 2.2, 2.7, 2.6 m (of ~13.7 m) at the shots (finding 2) |
| A4 off-patch, lifetime | PROVED | **MET** | reset, respawn, departure ("departure" and "gone" paths both call `nav_release`), scene exit via `_exit_tree`; `keeper_no_offpatch` and `nav_leak` PROVED |
| A4 chase clip | recorded, watched | **MET** | clip looked at as a player: the keeper comes round the chimney's FAR end (the chimney between it and the camera), no pops; P2 walks off to the boat; catch ~2.25 s, P2's half whites out. Seen too: block-out post glides; its eye beam points past P2 at the boat; P1's hint card covers the top. One angle only |
| A4 patrol (R15) | repeatability 0.00 %, tol 3 %, `keeper_nav_slow` 5.3 % | **MET, weak** | logs confirm 0.2 / 0.4 % clean, 5.3 / 4.8 % planted. But since fix 2 the K3 -> K4 leg runs OFF the map (ordinary steering), and the plant slows the keeper whenever bound, on or off its map: the check sees a slowdown, not routing (finding 5). Two dead rows kept (correct: removal needs the user) |
| A5 last bit | S8 refused 0 game ms; near edge walked straight | **MET** | timer reset just before the query, after the map wait (`nav_walk_to`); both plants PROVED 21:36; keeper's own last bit has its scene `cw_lastbit` (r1b: 28 / 480 state ticks, PROVED) |
| A6 engine errors | early query + leak, each alone | **MET** | both PROVED alone; parse once per tower lifetime, player profile on demand (`nav_patch()` / `profile`). The scan matches navigation words only (missed `p_elem`: parked) |
| A7 stealth | NOT STARTED (UNRESOLVED) | **MET for A** | page says UNRESOLVED for every leg (no awake keeper watched a real leg); Q7's claim not repeated. Resolving it is C's |
| A8 side-step | 1.52 m at 1.32 m/s; r1c lift; 5 / 5 | **MET** | keeper-only speed (`sidestep_speed` set only in `spawn`); 5 clean logs each "1 side-step, 1.52 m"; `sidestep_no_lift` "3 side-steps, 0.00 m"; `sidestep_full` 11.32 m. The lift itself is shared (finding 3) |
| A-close | 13 / 13 scenes PASS, S2 re-frozen | **MET** | r2 logs named; receipts reused (R20). nav_bake / nav_clear / nav_lastbit cleans predate the keeper fixes (player-side only; reasoned, fine) |
| "Keeper change a no-op with its switch off" | null agent = today's steering | **NOT MET since r1c** | from the diff: with `nav_agent == null` and `sidestep_speed == -1`, `_move` and the side-step speed are as before; but `_unstick` now lifts EVERY creature 3 cm at each side-step (`if is_on_floor() and not Plant.on("sidestep_no_lift")`), and `sidestep_log` grows forever on every creature |

## 2. Findings (most important first)

1. **The routed leg never counts the HELD item's contacts.** `nav_walk_to` reads only the player body's slide
   collisions and skips the held item (`col in own`); the box's own scrapes on walls or the partner are invisible unless
   the box drops (`item_lost`). Loose contacts never fail either. The review's A3 row asked for both. **Why it matters
   now:** C's first problem leg is step 10, P2 CARRYING the box round B1, and C0's snag was the box jammed against P1
   by the wall. **Smallest fix (test code, ~30 min, no game minutes beyond one plant pair):** each tick, add the held
   item's touching bodies (SnagWatch already queries them) to the leg's episodes, holder excluded; a carry leg that
   scrapes = ARRIVED WITH CONTACT; plant: the carry leg with the player radius only.
2. **The chase's clearance and line of sight are sampled with holes.** `_cw_chase` takes up to 8 side pictures INSIDE
   its per-tick loop; the world runs on while each renders. In the last clean run the keeper's trail jumps 1.75, 2.2,
   2.7 and 2.6 m at those moments (of ~13.7 m), so "min gap 0.51 m" was measured on roughly half the path, and the
   catch can fall inside a picture. The plant still fails (gap 0.03), so the check CAN fail; the clean PASS is the weak
   side. **Fix:** measure gap / LOS from a separate per-tick callback that never awaits, log "ticks observed / ticks",
   and take the pictures from the trail afterwards.
3. **r1c's lift is a shared GAME change.** Every creature's side-step now starts 3 cm up. Correctly ledgered and
   correctly not run on other puzzles (the user's one-puzzle rule), but the milestone run must include the ghat
   creature's and any gym's side-step scenes by name. **Lead for C:** r1c found that Godot catches a capsule on the
   scaled height-map ground at sub-millimetre poses; C0's take 1 snag was "the ground only". C's step-10 diagnosis
   should run r1c's 8-direction test-move probe (as it stands / lifted) on P2 and the box before any route work.
4. **Some plants were last proved before later game edits.** After r1c only `sidestep_full`, `sidestep_no_lift` and
   (r3, 14:08) `keeper_no_offpatch` were re-run. `keeper_no_nav`'s reason (gap near 0, then side-steps) goes through
   the changed `_unstick`. NOT SHOWN, low risk. **Fix:** one `prove_cw.py` cw_nav pass (~4 game min) at C's start or at
   the milestone.
5. **The round check barely touches routing.** Since fix 2 the keeper's K3 -> K4 leg runs off its map on ordinary
   steering (r1's trace: within 0.03 m of the lap without the map). `keeper_nav_slow` acts whenever the agent is bound,
   so it proves the check sees a 5 % slowdown, not that routing on the round is right. Fine for "the map must not change
   the round"; say so on the page. The two dead `cw_navround` rows print NOT PROVED in every future proof: **ask the
   user** A) retire both (my pick: the last-bit plant has its own proved scene) / B) keep.
6. **Clean pictures were overwritten by planted runs before anyone looked.** The only `bake_trunk_top` / `bake_patch_top`
   on disk is the `nav_no_trees` run (map over the trunks); the clean last-bit picture too. The trunk-in-map claim rests
   on the log alone. **Fix (tool):** prove_cw names each run's pictures with its plant / clean tag.
7. **The part caps stopped binding.** A used ~85 game-process min over six children (builder 3 44.7, r1 7.2, r1c 7.4,
   r1b 5.3, r2 14.5, r3 6.0; ~62 wall min with a game running) against A's cap of 53 and the review's 25-40; B used
   ~48 (23.7 + 24.2) against 16-24. Each small job got a fresh cap. Builder time stayed inside (A ~2.5 h). Not a builder
   break (the referee granted each), but the user's "watch the real time" rule needs the PART's running total. **Fix:**
   every task file states the part's minutes so far and what is left of the part cap.
8. **The `p_elem->_root` error is parked correctly, not proven harmless.** No check fails on it; it prints at the
   first UNPAUSE of a pause path, and C's staged holds pause and unpause the world. If it shows in a walk, log the step
   beside it; it becomes blocking only if a step's outcome changes with it.
9. **Builder 3's checkpoints were written at the end**, and two games sat idle 5+ min until the referee's meter saw
   them (~10 game min). Builder 3's proposed tool fix (the rig quits when the scenario logs nothing N s after boot) is
   still not built; the rule "first run after an edit without NO_CHECK" is a note, not a guard.
10. **Nits:** A0's proof is not a prove_cw row (add `pin_old_rule@tower`); `sidestep_log` grows without bound on every
    creature (cap it or clear it on reset); three walk files in `adopt` differ only by CRLF from the make scripts
    (identity hashes the steps, so harmless).

## 3. The rules (B)

| Rule | Call | Evidence | Cost, and one fix that makes it hard to break |
|---|---|---|---|
| Every run watched | **Broken (3 times)** | builder 3: two games (pids 11780 / 16216) idle 5+ min, found by the referee's meter; builder 1: the planted B5 run played its step ~1.3 min until stopped from outside; builder 2: an orphaned walk held lane b (its own check caught it). r1-r3: watched every 3-9 s (pages) | ~10 + 1.4 game min. **Fix:** the rig's boot deadline (no scenario line within N s of boot -> quit with the reason) |
| Failed walk resumed from the failed step | **Followed / n.a.** | the ghat producers had to be fresh (test-code fixes change the identity); part A ran scenarios, not walks | - |
| Budget, checkpoints, caps (80 % stop) | **Broken, small** | builder 1 stopped at 85 % of B (the run past the line was already started); builder 3 wrote checkpoints at the end, not as it went; builder 3 stopped at the referee's order at 41.6 / 42; r2's stop lifted by the referee (not a break) | ~1.3 game min. **Fix:** a task-file line "write each checkpoint line on the page the moment it is reached"; the part total (finding 7) |
| 2-3 failed fixes -> a bench | **Followed** | r1c: a bench scene, 10 rounds, a probe; builder 3: three keeper fixes, each a different cause found by trace + picture (at the limit, not past it) | - |
| Mistake log and ledger as things happened | **Followed** (timing not shown for builder 3) | ROUGH_NOTES has an entry for every slip I found (heredocs, main, NO_CHECK, lying log, masked plants, lead from position); ledger entries per part incl. "could break: any creature's side-step" | - |
| Pictures looked at | **Partly** | most cited pictures described honestly (incl. "useless" off-patch shot, the inside-the-hull shot); clean trunk / last-bit pictures overwritten before being looked at (finding 6) | **Fix:** per-run picture names |
| Commits by name | **Followed** (as far as shown) | each commit's files are part-scoped; working tree clean except CRLF-only walk files | - |
| Nothing touched outside `adopt` | **Broken once** | builder 1 ran `stop_lane.sh` and probes in MAIN (12:32, 12:50) and deleted main's `cmd.json` (ROUGH_NOTES, logged) | a false finding, ~5 builder min. **Fix:** the stop / walk tools refuse when the working folder is not the copy named in an env var the task sets (e.g. `COPY_ROOT`) |
| No heredocs / `sed -i` | **Broken (builder 1)** | three empty `python - <<` heredocs, one hung prompt (logged) | minutes. The hook exists; it did not catch empty heredocs: extend it |
| First run after an edit without NO_CHECK | **Followed after it was written** | r1, r1c, r1b, r2, r3 pages; broken once by builder 3 before the rule | see "Every run watched" |
| CPU beside every timing; speed only with matched end points | **Followed** | every page's tally; the only speed claim is the matched round | - |

## 4. Ready for part C?

**YES AFTER** two small test fixes before step 10 (the held item's contacts counted on a routed leg; the chase gap
measured every tick) and one ~4 game-min cw_nav plant re-run on the final code (or at the milestone).
