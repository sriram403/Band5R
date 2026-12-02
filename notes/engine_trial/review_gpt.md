# Engine trial review

**Keep the trial. Change the scoring before either builder starts.** The single yard, three situations, split screen, swapped edit order and reserved Godot time match round two. The main risk is that a healthy engine can lose on a bad watcher, while a broken co-op view can pass on a good log. The six hours are builder time. The spec allows another 75 minutes for setup plus review. No engine or editor was run for this review.

## Jobs and scope

Savings are estimates of builder time released *inside* the caps, not measured speedups. Rows overlap.

| Job or piece | Call | What it protects or removes | Estimated hours saved |
|---|---|---|---|
| J0 shared judge, TABLE and sight windows | SIMPLIFY | Keep one judge and fixtures for a complete run, a missing observation and each expected plant outcome. Validate sight on actual paths before scoring. A second full simulation with its own assumed nav path can give false confidence. | 0.1–0.2 |
| J1p UE preflight | SIMPLIFY | Keep an actual build, saved change visible after relaunch, background input, capture and cache checks. One working editor-control route suffices. Record setup for both engines. | 0.1–0.25 |
| J1 UE and J2 Godot yards | KEEP both | Same table, native nav, same player sizes and equal time. Prove each completed case immediately. Leaving every plant, video and handover to the last 15 minutes risks two unusable edit baselines. | 0 |
| C1a cover and C1b chase | KEEP both | A bot waiting safely and a creature finding its way round a solid corner are different results. CUT optional moving-cost showcase from the critical path. Allow either builder its normal routing within the same case cap. | up to 0.67 combined |
| C2 moved box | KEEP | The open route must change after play starts. A successful walk on a pre-blocked map answers a different question. | 0 |
| C3 held map and release | KEEP | A fresh process must restore ownership, both cameras and the single release. CUT line/node counts, which cannot price a graph against a script. | <0.1 |
| C4 controls, two views, background and two instances | KEEP | These are everyday co-op requirements. One short recorded input sequence can prove routing and camera ownership together. | 0–0.1 |
| J3 Godot and J4 UE unseen edit | KEEP both | Fresh editors, identical sealed change, reverse order, reopened pass, targeted plant and three warm samples. These measure future puzzle work. | 0 |
| J5 measurement and report | SIMPLIFY | Keep comparable settings, separate perf runs and source evidence. Skip optional renderer tuning if time runs short. | 0–0.15 |
| G1 independent review | KEEP | Review receipts against the frozen rules, including failed and unfinished runs. | 0 |

## UE claims checked against the installed 5.8 source

| Claim | Finding |
|---|---|
| Slate can receive keyboard, mouse and pad events | **Right for the interface. Background delivery unknown.** SlateApplication.h lines 251, 1699, 1711 and 1724 show the inheritance and handlers. The pad takes both platform-user and device IDs. Smoke-test the *same* pad identity through normal viewport routing. Directly choosing a player controller already bypasses device assignment, even on path A. |
| Blueprint fallback | **Action injection confirmed. Device injection unverified.** EnhancedInputSubsystemInterface.h lines 152–177 expose action and mapping injection to Blueprint. Forced raw-key helpers around line 430 are private. PlayerController.h lines 1787–1791 declare native InputKey. None of these establishes Blueprint device-level delivery. |
| Zen data path | **Key correct, effective location unknown.** BaseEngine.ini lines 2722–2723 define the section and key. ZenServerInterface.cpp line 1019 accepts an explicit `-ZenDataPath=` override. Verify the effective running server path. Watching only before and after cannot stop mid-session growth. |
| Movie frames | **Flag correct, destination assumption wrong.** LaunchEngineLoop.cpp line 4303 enables dumping. GameViewportClient.cpp lines 2281 and 2373 process frames. UnrealClient.cpp lines 281 onward builds MovieFrame names under GameScreenshotSaveDirectory. Set or discover the directory. Check moving frames and both views. Dump mode skips the normal window/UI screenshot path, so verify the visible map separately. |
| Standalone game beside editor | **Unknown on this machine and project.** A separate process does not isolate GPU, memory or disk contention. Keep the simultaneous-open smoke, close editors for comparable perf runs. |
| C++ gate | **Compiler ban correct.** Engine/Config/Windows/Windows_SDK.json lists 14.50.0 through 14.50.35722 as banned. Installation success is unverified. Let a successful UBT build with a supported SDK decide. Distinguish a timeout or a broken trial skeleton from a rejected compiler. Label any Blueprint result as that path only. |

## MUST change before building

1. **Give the watcher an expected mover and a phase.** P1 stands still throughout C1b, while P2 collects the map in C3, and throughout the perf sample. Apply a movement timeout only while that actor owes movement. Start heartbeat enforcement after readiness, use wall time through the paused hold, and link save and reload across the intentional process exit. Preserve the first diagnostic and capture the view before killing. Otherwise startup time, a legitimate hold, or a missing end record can erase the real verdict.
2. **Freeze what proves each case, including the expected negative result.** TABLE's offset deliberately produces TEST, while the proof tool accepts only FAIL. A straight keeper or stale box can correctly give STALLED. Accept each plant's specific check, actor and phase, regardless of its documented verdict class. A crash, unrelated timeout or missing run never proves it. Report proved passes, observed failures and untested variants separately. Two passes plus one unrun is not an engine failure.

   | Case | Independent observation needed |
   |---|---|
   | TABLE | Probe live solids at chimney ends and both opening edges, plus slope heights and initial facing. A correctly positioned marker can accompany a rotated or wrongly scaled collider. The offset plant must trip the chimney check. |
   | C1a | Record arrival at both covers in order, actual wait and departure at a threatened leg, passage around the chimney and arrival at G. Choose whether “unseen” means zero sight ticks or staying below the spotted threshold. Current wording allows brief sightings. For at least one frozen phase, clean waits and succeeds while no-wait crosses the agreed threshold. Validate windows including travel, turns and safety *during* waits for the three starts. |
   | C1b | Observe shout, live chase, clearance and catch for each angle. A straight-line plant must stop at the obstacle or miss the catch at a named angle. |
   | C2 | Observe candidate path through A before the move in that run, move, then path and physical crossing through B. The control alone cannot exclude a bot already heading for B in the changed run. Stale-nav plant must hit the named box/check or stall on the A approach. |
   | C3 | Pair saved/loaded records with independent observed poses, stance, held item, attachment distance, release and sweep counts. Check a still shot and a post-toggle shot showing the overlay on P2 only. Two copies of P1's view both pass pixel spread. The dropped-holder plant proves ownership only. |
   | C4 | Move/turn the two players in distinguishable ways, including simultaneous keyboard and pad use. Check the corresponding half changes and the other follows its own player. Verify the wrong-device plant against those observations. For per-controller or action injection, device routing stays untested unless real devices exercise it. Keep measured perf separate from pass/fail. |

3. **Make the judge’s evidence sufficient.** The listed heartbeat has neither the held-item observations nor camera ownership. A single frame sample per quarter second cannot yield per-frame p99. Specify authoritative per-frame aggregates/counts, event-time crossings, per-player sight maxima and paired save/load snapshots. Check screenshots against body motion and map use. Let the judge derive results from observations. Include a missing-evidence fixture that must give UNTESTED.
4. **Protect the time comparison.** Give both editors the same proved baseline prerequisites and handover detail. If either yard lacks an edit prerequisite, hold the paired timing and report it untested. Keep the sealed task and first editor’s results out of the second editor’s context. Match model/settings, access and help. Disclose different builders and the single sample. Use one external clock for save-to-first-input, observe the changed value actually taking effect after reopening, and log help/account switches. A newest asset timestamp can belong to an unrelated asset. A script hash is not a timestamp. Separate cold open, three warm samples and total edit time, including which samples fall inside the total.
5. **Freeze the decision rule before seeing results.** Use proved required behaviour as the gate. A point per case cannot override a missing co-op requirement. Compare total edit minutes and median warm replay seconds separately. The proposed five-minute overlap floor would tie even a five-second replay against a four-minute one. Specify a denominator for percentage differences and use separate tolerances appropriate to each measure. Mixed evidence, unproved rows, or a tie gets one named deciding test. Report both renderer defaults and actual internal resolution, quality settings and PC load. Performance at unequal picture quality describes these configurations only.

## SHOULD

- Use one short video per engine covering the changed route, the held map through reload and the input swap as well as the chase. Keep the unseen edit's recorded pass. If movie dumping fails, try the same background window-capture route on both engines within the cap. A still image alone leaves motion unverified.
- Keep the six-hour builder ledger visible. J0 has 24 minutes for fixtures, geometry, capture and monitoring. Reuse existing neutral tools first. Allow equal time for engine-specific tuning, and record setup work that also implemented a scored feature. Do not let the first builder's fixes reach just the second yard.
- Fix the table and case limits once for both builders. C3 allows 60 seconds to reach CS2 while the shared wait rule allows 70 seconds before departure. Require the starting phase to support the shorter deadline or use a consistent deadline.

## NIT

- Call KK “one keyboard with TAB swap” in the results. Reserve “hardware tested” for an observed physical keyboard and pad check.
- Give the later results review a distinct filename from this spec review. Report inspected footage timestamps and distinguish CPU private bytes from working set.
